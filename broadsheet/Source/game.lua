-- Core Simulation for BROADSHEET: 4x4 Chase Synergies, Ink-Roller Physics, Inspector Stealth & Shop

import "catalog"

Game = {}

Game.GRID_SIZE = 4
Game.SLICE_COUNT = 24

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function newRNG(seed)
    local state = math.floor(math.abs(seed or 2026)) % 2147483647
    if state == 0 then state = 2026 end
    local r = {}
    function r:nextFloat()
        state = (state * 48271) % 2147483647
        return state / 2147483647
    end
    function r:range(lo, hi)
        return lo + (hi - lo) * self:nextFloat()
    end
    function r:int(lo, hi)
        return math.floor(lo + (hi - lo + 0.9999) * self:nextFloat())
    end
    function r:pick(list)
        return list[self:int(1, #list)]
    end
    return r
end

local function cloneBlock(b)
    local out = {}
    for k, v in pairs(b) do out[k] = v end
    return out
end

function Game.newRun(seed, endlessMode)
    local run = {
        seed = seed or math.random(1000, 99999),
        endlessMode = endlessMode == true,
        nightIdx = 1,
        coins = 25,
        suspicion = 0, -- 0..100 (100 = Raided!)
        totalReaders = 0,
        editionsPrinted = 0,
        upgrades = {},
        events = {},
        -- Current Night state
        night = nil,
        tray = {},
        chase = nil,
        eval = nil,
        press = nil,
        lastReport = nil,
        shopItems = {},
        gameOverReason = nil,
        victory = false,
        screenShake = 0,
    }

    Game.startNight(run, 1)
    return run
end

function Game.enterEndless(run)
    run.endlessMode = true
    run.victory = false
    run.gameOverReason = nil
    run.suspicion = math.max(0, run.suspicion - 15)
    Game.startNight(run, #Catalog.NIGHTS + 1)
end

function Game.hasUpgrade(run, id)
    return run.upgrades[id] == true
end

function Game.pushEvent(run, evType, data)
    table.insert(run.events, { type = evType, data = data })
end

function Game.consumeEvents(run)
    local evs = run.events
    run.events = {}
    return evs
end

-- Build a balanced, engaging Lead Type Tray for the current night
function Game.startNight(run, nightIdx)
    run.nightIdx = nightIdx
    run.night = Catalog.getNight(nightIdx)
    run.lastReport = nil

    local rng = newRNG(run.seed + nightIdx * 3571)
    local tray = {}

    local function findBlocks(pred)
        local list = {}
        for _, b in ipairs(Catalog.BLOCKS) do
            if pred(b) then list[#list + 1] = b end
        end
        return list
    end

    -- 1. Guarantee 1 Banned-Tag Story (high risk / 2x reward)
    local bannedPool = findBlocks(function(b) return b.tag == run.night.bannedTag end)
    if #bannedPool > 0 then
        tray[#tray + 1] = cloneBlock(rng:pick(bannedPool))
    end

    -- 2. Guarantee 1 Woodcut Engraving (2x2)
    local woodPool = findBlocks(function(b) return b.kind == "WOODCUT" end)
    tray[#tray + 1] = cloneBlock(rng:pick(woodPool))

    -- 3. Guarantee 1 Truth story
    local truthPool = findBlocks(function(b) return b.kind == "TRUTH" and b.tag ~= run.night.bannedTag end)
    tray[#tray + 1] = cloneBlock(rng:pick(truthPool))

    -- 4. Guarantee 2 Decoys (for camouflage synergies!)
    local decoyPool = findBlocks(function(b) return b.kind == "DECOY" end)
    tray[#tray + 1] = cloneBlock(rng:pick(decoyPool))
    tray[#tray + 1] = cloneBlock(rng:pick(decoyPool))

    -- 5. Guarantee 1 Rebel Cipher (edge margin synergy)
    local cryptoPool = findBlocks(function(b) return b.kind == "CRYPTO" end)
    tray[#tray + 1] = cloneBlock(rng:pick(cryptoPool))

    -- 6. Guarantee 2 Gossip / Columns
    local gossipPool = findBlocks(function(b) return b.kind == "GOSSIP" end)
    tray[#tray + 1] = cloneBlock(rng:pick(gossipPool))
    tray[#tray + 1] = cloneBlock(rng:pick(gossipPool))

    -- Extra blocks if Smuggled Type upgrade owned
    local extraCount = Game.hasUpgrade(run, "extra_tray") and 2 or 0
    for _ = 1, extraCount do
        tray[#tray + 1] = cloneBlock(rng:pick(Catalog.BLOCKS))
    end

    run.tray = tray
    run.chase = {
        grid = {
            { nil, nil, nil, nil },
            { nil, nil, nil, nil },
            { nil, nil, nil, nil },
            { nil, nil, nil, nil },
        },
        placed = {}, -- array of { block, gx, gy }
    }
    run.eval = Game.evaluateChase(run)
end

-- Check if `block` fits on the 4x4 chase at (gx, gy) (1-indexed)
function Game.canPlace(run, block, gx, gy)
    if not block then return false end
    if gx < 1 or gy < 1 then return false end
    if (gx + block.w - 1) > Game.GRID_SIZE or (gy + block.h - 1) > Game.GRID_SIZE then
        return false
    end
    for r = gy, gy + block.h - 1 do
        for c = gx, gx + block.w - 1 do
            if run.chase.grid[r][c] ~= nil then
                return false
            end
        end
    end
    return true
end

-- Stamp block from tray[trayIdx] onto chase at (gx, gy)
function Game.placeBlock(run, trayIdx, gx, gy)
    local block = run.tray[trayIdx]
    if not Game.canPlace(run, block, gx, gy) then
        Game.pushEvent(run, "deny")
        return false
    end

    table.remove(run.tray, trayIdx)
    local entry = { block = block, gx = gx, gy = gy }
    table.insert(run.chase.placed, entry)
    local placedIdx = #run.chase.placed

    for r = gy, gy + block.h - 1 do
        for c = gx, gx + block.w - 1 do
            run.chase.grid[r][c] = placedIdx
        end
    end

    run.eval = Game.evaluateChase(run)
    Game.pushEvent(run, "type_stamp")
    return true
end

-- Remove placed block occupying (gx, gy) back into tray
function Game.removeBlockAt(run, gx, gy)
    if gx < 1 or gx > Game.GRID_SIZE or gy < 1 or gy > Game.GRID_SIZE then
        return false
    end
    local idx = run.chase.grid[gy][gx]
    if not idx then return false end

    local entry = table.remove(run.chase.placed, idx)
    table.insert(run.tray, 1, entry.block)

    -- Rebuild grid indices cleanly
    for r = 1, Game.GRID_SIZE do
        for c = 1, Game.GRID_SIZE do
            run.chase.grid[r][c] = nil
        end
    end
    for i, item in ipairs(run.chase.placed) do
        for r = item.gy, item.gy + item.block.h - 1 do
            for c = item.gx, item.gx + item.block.w - 1 do
                run.chase.grid[r][c] = i
            end
        end
    end

    run.eval = Game.evaluateChase(run)
    Game.pushEvent(run, "type_remove")
    return true
end

-- Helper: test if two placed entries share any orthogonal border
local function areAdjacent(a, b)
    for r1 = a.gy, a.gy + a.block.h - 1 do
        for c1 = a.gx, a.gx + a.block.w - 1 do
            for r2 = b.gy, b.gy + b.block.h - 1 do
                for c2 = b.gx, b.gx + b.block.w - 1 do
                    if math.abs(r1 - r2) + math.abs(c1 - c2) == 1 then
                        return true
                    end
                end
            end
        end
    end
    return false
end

-- Evaluate Readership, Censor Heat & Spatial Adjacency Synergies on the 4x4 Chase
function Game.evaluateChase(run)
    local placed = run.chase.placed
    local bannedTag = run.night.bannedTag

    local baseReaders = 0
    local synergyReaders = 0
    local totalHeat = 0
    local notes = {}

    local woodcutPairs = 0
    local camoCount = 0
    local cryptoMargin = 0
    local scandalCount = 0
    local bannedCount = 0

    for i, item in ipairs(placed) do
        local b = item.block
        local rAdd = b.readers
        local hAdd = b.heat

        -- Banned Topic Scoop: 2x Base Readership, +2 Heat!
        local isBanned = (b.tag == bannedTag)
        if isBanned then
            synergyReaders = synergyReaders + b.readers
            hAdd = hAdd + 2
            bannedCount = bannedCount + 1
        end

        -- Check neighbors
        local hasDecoyNeighbor = false
        local hasGossipNeighbor = false
        for j, other in ipairs(placed) do
            if i ~= j and areAdjacent(item, other) then
                if b.kind == "WOODCUT" and other.block.kind == "TRUTH" then
                    synergyReaders = synergyReaders + 25
                    woodcutPairs = woodcutPairs + 1
                elseif b.kind == "TRUTH" and other.block.kind == "DECOY" then
                    hasDecoyNeighbor = true
                elseif b.kind == "GOSSIP" and other.block.kind == "GOSSIP" then
                    hasGossipNeighbor = true
                end
            end
        end

        -- Camouflage reduces Truth block heat by 2
        if hasDecoyNeighbor then
            hAdd = math.max(0, hAdd - 2)
            camoCount = camoCount + 1
        end

        -- Scandal Chain: adjacent Gossip blocks boost each other
        if hasGossipNeighbor then
            synergyReaders = synergyReaders + 15
            scandalCount = scandalCount + 1
        end

        -- Rebel Margin Cipher: CRYPTO touching outer rim of broadsheet
        if b.kind == "CRYPTO" then
            local onEdge = (item.gx == 1 or item.gy == 1 or (item.gx + b.w - 1) == Game.GRID_SIZE or (item.gy + b.h - 1) == Game.GRID_SIZE)
            if onEdge then
                synergyReaders = synergyReaders + 20
                cryptoMargin = cryptoMargin + 1
            end
        end

        baseReaders = baseReaders + rAdd
        totalHeat = totalHeat + hAdd
    end

    if Game.hasUpgrade(run, "iron_baffle") then
        totalHeat = math.max(0, totalHeat - 2)
    end

    if bannedCount > 0 then notes[#notes + 1] = "SCOOP x2" end
    if woodcutPairs > 0 then notes[#notes + 1] = "ART+" .. (woodcutPairs * 25) end
    if camoCount > 0 then notes[#notes + 1] = "CAMO-" .. (camoCount * 2) .. "H" end
    if cryptoMargin > 0 then notes[#notes + 1] = "CODE+" .. (cryptoMargin * 20) end
    if scandalCount > 0 then notes[#notes + 1] = "SCANDAL" end

    return {
        baseReaders = baseReaders,
        synergyReaders = synergyReaders,
        totalReaders = baseReaders + synergyReaders,
        totalHeat = totalHeat,
        notes = notes,
    }
end

-- Begin Phase 2: Crank-Rolled Press Run
function Game.startPressRun(run)
    if #run.chase.placed < 1 then
        Game.pushEvent(run, "deny")
        return false
    end
    run.eval = Game.evaluateChase(run)

    local rng = newRNG(run.seed + run.nightIdx * 919 + #run.chase.placed * 17)
    local copies = run.night.copies
    local willKnock = (run.eval.totalHeat >= 4) and (rng:nextFloat() <= clamp(run.night.knockChance + run.eval.totalHeat * 0.04, 0.2, 0.98))
    local knockCopy = willKnock and rng:int(1, copies) or -1
    local knockAt = rng:range(0.32, 0.68)

    local slices = {}
    for i = 1, Game.SLICE_COUNT do slices[i] = nil end

    run.press = {
        copyIdx = 1,
        totalCopies = copies,
        progress = 0.0,     -- 0..1 across current sheet
        slices = slices,
        smoothSpeed = 0.0,  -- deg/sec
        zone = "IDLE",      -- IDLE, BLOT, CRISP, SKIP
        crispMin = Game.hasUpgrade(run, "velvet_roller") and 70 or 110,
        crispMax = Game.hasUpgrade(run, "velvet_roller") and 490 or 390,
        sheetScores = {},
        inspector = {
            scheduledCopy = knockCopy,
            scheduledAt = knockAt,
            state = "QUIET", -- QUIET, KNOCKING, HIDDEN, CAUGHT, CLEARED
            timer = 0,
            knockPulse = 0,
            caughtCount = 0,
            dodgedCount = 0,
        },
        sheetPause = 0,
        done = false,
        lastFeedback = "CRANK CLOCKWISE TO INK SHEET",
    }

    Game.pushEvent(run, "press_start")
    return true
end

local function scoreCurrentSheet(slices)
    local total = 0
    local count = 0
    for i = 1, Game.SLICE_COUNT do
        local s = slices[i]
        if s == "CRISP" then total = total + 1.0
        elseif s == "BLOT" then total = total + 0.55
        elseif s == "SKIP" then total = total + 0.45
        else total = total + 0.50 end
        count = count + 1
    end
    return total / math.max(1, count)
end

-- Step Phase 2 Press Run (crankDelta in degrees, isDocked bool, optional crank-free btnRoll & btnHide)
function Game.updatePressRun(run, dt, crankDelta, isDocked, btnRoll, btnHide)
    local pr = run.press
    if not pr or pr.done then return end

    if run.screenShake > 0 then
        run.screenShake = math.max(0, run.screenShake - dt * 16)
    end

    if pr.sheetPause > 0 then
        pr.sheetPause = math.max(0, pr.sheetPause - dt)
        return
    end

    local insp = pr.inspector

    -- 1. Inspector Knock Logic
    if insp.state == "QUIET" and pr.copyIdx == insp.scheduledCopy and pr.progress >= insp.scheduledAt then
        insp.state = "KNOCKING"
        insp.timer = Game.hasUpgrade(run, "false_floor") and 3.4 or 2.5
        insp.knockPulse = 0
        run.screenShake = 5
        pr.lastFeedback = "! INSPECTOR! REVERSE/DOCK/[B] !"
        Game.pushEvent(run, "inspector_knock")
    elseif insp.state == "KNOCKING" then
        insp.timer = insp.timer - dt
        insp.knockPulse = insp.knockPulse + dt
        if insp.knockPulse >= 0.55 then
            insp.knockPulse = 0
            run.screenShake = 4
            Game.pushEvent(run, "inspector_knock")
        end
        -- Player hides by reverse-cranking, docking crank, OR pressing [B] (crank-free)!
        if isDocked or btnHide or (crankDelta or 0) < -7.0 then
            insp.state = "HIDDEN"
            insp.timer = 1.65
            insp.dodgedCount = insp.dodgedCount + 1
            pr.lastFeedback = "LID SHUT... FOOTSTEPS PASSING..."
            Game.pushEvent(run, "hide_shut")
            return
        elseif insp.timer <= 0 then
            -- Caught printing!
            insp.state = "CLEARED"
            insp.caughtCount = insp.caughtCount + 1
            run.screenShake = 9
            pr.lastFeedback = "CAUGHT! +22 SUSPICION!"
            Game.pushEvent(run, "inspector_caught")
        end
    elseif insp.state == "HIDDEN" then
        insp.timer = insp.timer - dt
        if insp.timer <= 0 then
            insp.state = "CLEARED"
            pr.lastFeedback = "ALL CLEAR! FINISH PRESSING"
            Game.pushEvent(run, "all_clear")
        end
        return
    end

    -- Crank-free accessibility ink roller: [A] drives roller steadily at 230 deg/sec!
    local effDelta = crankDelta or 0
    local allowRoll = not isDocked
    if btnRoll then
        effDelta = 230.0 * dt
        allowRoll = true
    end

    -- 2. Crank-Rolled Ink Saturation Physics
    local rawSpeed = math.max(0, effDelta) / math.max(0.005, dt)
    pr.smoothSpeed = pr.smoothSpeed * 0.72 + rawSpeed * 0.28

    if allowRoll and effDelta > 0.2 then
        local prevSlice = math.floor(pr.progress * Game.SLICE_COUNT)
        -- ~400 deg of clockwise crank completes 1 sheet
        pr.progress = clamp(pr.progress + effDelta / 400.0, 0, 1.0)
        local curSlice = math.floor(pr.progress * Game.SLICE_COUNT)

        -- Classify ink quality by crank velocity
        if pr.smoothSpeed < pr.crispMin then
            pr.zone = "BLOT"
            pr.lastFeedback = "TOO SLOW - INK BLOTTING!"
        elseif pr.smoothSpeed > pr.crispMax then
            pr.zone = "SKIP"
            pr.lastFeedback = "TOO FAST - FAINT SKIP!"
        else
            pr.zone = "CRISP"
            pr.lastFeedback = "STEADY - CRISP COLLECTOR INK!"
        end

        for s = math.max(1, prevSlice + 1), math.min(Game.SLICE_COUNT, curSlice) do
            pr.slices[s] = pr.zone
        end

        Game.pushEvent(run, "roller_tick", { delta = effDelta, zone = pr.zone })

        -- Completed current sheet!
        if pr.progress >= 1.0 then
            local q = scoreCurrentSheet(pr.slices)
            table.insert(pr.sheetScores, q)
            Game.pushEvent(run, "sheet_done")

            if pr.copyIdx >= pr.totalCopies then
                pr.done = true
                Game.finalizeNightEdition(run)
            else
                pr.copyIdx = pr.copyIdx + 1
                pr.progress = 0.0
                for i = 1, Game.SLICE_COUNT do pr.slices[i] = nil end
                pr.sheetPause = 0.45
                pr.lastFeedback = "SHEET READY! ROLL COPY " .. pr.copyIdx .. "/" .. pr.totalCopies
            end
        end
    else
        pr.zone = "IDLE"
    end
end

-- Phase 3: Compute Morning Edition Tally, Coins, Suspicion & Shop Offerings
function Game.finalizeNightEdition(run)
    local pr = run.press
    local sumQ = 0
    for _, q in ipairs(pr.sheetScores) do sumQ = sumQ + q end
    local avgQ = (#pr.sheetScores > 0) and (sumQ / #pr.sheetScores) or 0.75

    -- Map avgQ [0.45..1.0] -> qualityMult [0.70..1.40] (+0.20 with Bone-Black Ink)
    local qualityMult = 0.50 + avgQ * 0.90
    if Game.hasUpgrade(run, "bone_ink") and avgQ >= 0.78 then
        qualityMult = qualityMult + 0.20
    end

    local finalReaders = math.floor(run.eval.totalReaders * qualityMult + 0.5)
    local metQuota = (finalReaders >= run.night.quota)
    local heatSusp = math.max(0, run.eval.totalHeat * 4 - 4)
    local caughtSusp = pr.inspector.caughtCount * 22
    local suspGain = heatSusp + caughtSusp

    run.suspicion = clamp(run.suspicion + suspGain, 0, 100)
    run.totalReaders = run.totalReaders + finalReaders
    run.editionsPrinted = run.editionsPrinted + 1

    local coinsEarned = math.floor(finalReaders * 0.30) + (metQuota and 18 or 0)
    run.coins = run.coins + coinsEarned

    local grade = "C"
    if avgQ >= 0.90 then grade = "S"
    elseif avgQ >= 0.78 then grade = "A"
    elseif avgQ >= 0.65 then grade = "B" end

    run.lastReport = {
        baseAndSyn = run.eval.totalReaders,
        avgQuality = avgQ,
        qualityMult = qualityMult,
        grade = grade,
        finalReaders = finalReaders,
        quota = run.night.quota,
        metQuota = metQuota,
        suspGain = suspGain,
        coinsEarned = coinsEarned,
        dodgedInspector = pr.inspector.dodgedCount > 0,
        caughtInspector = pr.inspector.caughtCount > 0,
    }

    -- Build Shop offerings (up to 3 unowned upgrades, plus repeatable Bribe in Endless Edition)
    run.shopItems = {}
    for _, u in ipairs(Catalog.UPGRADES) do
        if not run.upgrades[u.id] then
            table.insert(run.shopItems, u)
            if #run.shopItems >= 3 then break end
        end
    end
    if (run.endlessMode or run.nightIdx >= #Catalog.NIGHTS) and run.suspicion > 0 and #run.shopItems < 3 then
        table.insert(run.shopItems, {
            id = "bribe_constable",
            name = "BRIBE CONSTABLE",
            cost = 55,
            desc = "Hush money: -22% Censor Suspicion.",
            consumable = true,
        })
    end

    if run.suspicion >= 100 then
        run.gameOverReason = "CELLAR RAIDED BY THE CENSOR!"
        Game.pushEvent(run, "gameover")
    elseif not metQuota then
        run.gameOverReason = "MISSED READERSHIP QUOTA!"
        Game.pushEvent(run, "gameover")
    elseif (not run.endlessMode) and run.nightIdx >= #Catalog.NIGHTS then
        run.victory = true
        Game.pushEvent(run, "victory")
    else
        Game.pushEvent(run, "edition_success")
    end
end

function Game.buyUpgrade(run, shopIdx)
    local item = run.shopItems[shopIdx]
    if not item then return false end
    if (not item.consumable) and run.upgrades[item.id] then return false end
    if run.coins < item.cost then
        Game.pushEvent(run, "deny")
        return false
    end
    run.coins = run.coins - item.cost
    if item.consumable then
        if item.id == "bribe_constable" then
            run.suspicion = math.max(0, run.suspicion - 22)
        end
    else
        run.upgrades[item.id] = true
    end
    table.remove(run.shopItems, shopIdx)
    Game.pushEvent(run, "buy_upgrade")
    return true
end

return Game
