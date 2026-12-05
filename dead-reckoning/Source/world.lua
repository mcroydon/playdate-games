-- Core Simulation, Sector Generation, Dead-Reckoning Drift & Acoustic Model

import "math_util"

World = {}

World.TELEGRAPH = {
    { id = 0, name = "STOP", speed = 0,  coalRate = 0.05, noise = 0.00 },
    { id = 1, name = "SLOW", speed = 12, coalRate = 0.28, noise = 0.20 },
    { id = 2, name = "HALF", speed = 22, coalRate = 0.58, noise = 0.55 },
    { id = 3, name = "FULL", speed = 34, coalRate = 1.05, noise = 1.00 },
}

World.SECTORS = {
    {
        index = 1,
        name = "THE SHOALS OF ASH",
        beaconName = "ASHHEAD LIGHT",
        goalDist = 440,
        reefCount = 18,
        wreckCount = 4,
        currentSpeed = 3.2,
        swellAmp = 0.55,
        swellFreq = 0.85,
        leviathanSpeed = 16,
        leviathanSensitivity = 0.85,
    },
    {
        index = 2,
        name = "BELL-BUOY STRAITS",
        beaconName = "IRONBELL LIGHT",
        goalDist = 560,
        reefCount = 26,
        wreckCount = 5,
        currentSpeed = 5.4,
        swellAmp = 0.80,
        swellFreq = 1.15,
        leviathanSpeed = 20,
        leviathanSensitivity = 1.10,
    },
    {
        index = 3,
        name = "THE PALE ABYSS",
        beaconName = "THE OUTER SPIRE",
        goalDist = 680,
        reefCount = 34,
        wreckCount = 5,
        currentSpeed = 7.4,
        swellAmp = 1.05,
        swellFreq = 1.45,
        leviathanSpeed = 24,
        leviathanSensitivity = 1.35,
    },
}

World.UPGRADES = {
    {
        id = "vernier",
        name = "PRECISION VERNIER",
        desc = "Wider sextant lock & tighter fix.",
    },
    {
        id = "boiler",
        name = "BAFFLED BOILER",
        desc = "-25% coal burn & quieter engines.",
    },
    {
        id = "hydrophone",
        name = "DEEP HYDROPHONE",
        desc = "+35% listening range & clear lock.",
    },
    {
        id = "prow",
        name = "IRONCLAD PROW",
        desc = "+25 max hull & less reef damage.",
    },
    {
        id = "flares",
        name = "PHOSPHOR RACK",
        desc = "+2 flares & longer fog lighting.",
    },
}

local WRECK_TITLES = {
    "DERELICT COLLIER",
    "DRIFTING BELL-BUOY",
    "SUNKEN MAIL PACKET",
    "ICEBOUND WHALER",
    "FLOATING LIGHTSHIP",
    "ABANDONED TRAWLER",
}

local WRECK_FLAVOR = {
    "A rusted iron hull groans in the swell.",
    "A brass bell clangs through the mist.",
    "Oil slicks shimmer near cedar crates.",
    "A dim lantern flickers on the foremast.",
    "Coal barrels bob against the gunwale.",
}

World.ENDLESS_SECTORS = {
    { name = "THE IRON MAELSTROM", beaconName = "NORTHWATCH LIGHT" },
    { name = "BLACKWATER SOUND",   beaconName = "CAPE RIME LIGHT" },
    { name = "THE DRIFTING ICE",   beaconName = "FROSTSPIRE LIGHT" },
    { name = "PHANTOM REACH",      beaconName = "LANTERN REEF" },
    { name = "THE GALE TRENCH",    beaconName = "STORMKEEP LIGHT" },
    { name = "SEA OF GLASS",       beaconName = "FAR HORIZON" },
}

World.DAILY_MODS = {
    { id = "gale",      name = "GALE DRIFT",     desc = "1.45x ocean current & heavy swell" },
    { id = "leviathan", name = "STALKER SEA",    desc = "Faster, sharper-eared Leviathan" },
    { id = "low_coal",  name = "COAL RATION",    desc = "Depart with 75 coal - steam smart" },
    { id = "wrecks",    name = "DERELICT TIDE",  desc = "Extra salvage wrecks in the fog" },
}

World.PORT_REFITS = {
    { id = "refit_hull",   name = "DRY-DOCK PATCH",    desc = "Restore ship Hull to 100%.",     consumable = true },
    { id = "refit_coal",   name = "ANTHRACITE BUNKERS", desc = "Fill ship Coal bunkers to 100%.", consumable = true },
    { id = "refit_flares", name = "SIGNAL CRATE",      desc = "Restock Signal Flares to max.",   consumable = true },
}

function World.getDailyInfo(dateTable)
    local t = dateTable or { year = 2026, month = 12, day = 5 }
    local y, m, d = t.year or 2026, t.month or 1, t.day or 1
    local seed = y * 10000 + m * 100 + d
    local dateStr = string.format("%04d-%02d-%02d", y, m, d)
    local modIdx = ((seed % #World.DAILY_MODS) + 1)
    return {
        seed = seed,
        dateStr = dateStr,
        mod = World.DAILY_MODS[modIdx],
    }
end

function World.getSectorConfig(sectorIndex, dailyInfo)
    if dailyInfo then
        local mod = dailyInfo.mod
        return {
            index = 1,
            name = "DAILY: " .. dailyInfo.dateStr,
            beaconName = "DAILY BEACON",
            goalDist = 580,
            reefCount = 28,
            wreckCount = (mod.id == "wrecks") and 9 or 5,
            currentSpeed = (mod.id == "gale") and 8.2 or 5.6,
            swellAmp = (mod.id == "gale") and 1.15 or 0.85,
            swellFreq = (mod.id == "gale") and 1.35 or 1.15,
            leviathanSpeed = (mod.id == "leviathan") and 26 or 20,
            leviathanSensitivity = (mod.id == "leviathan") and 1.45 or 1.10,
        }
    end
    if sectorIndex <= #World.SECTORS then
        return World.SECTORS[sectorIndex]
    end
    local extra = sectorIndex - #World.SECTORS
    local meta = World.ENDLESS_SECTORS[((extra - 1) % #World.ENDLESS_SECTORS) + 1]
    return {
        index = sectorIndex,
        name = meta.name,
        beaconName = meta.beaconName,
        goalDist = math.min(920, 680 + extra * 55),
        reefCount = math.min(48, 34 + extra * 3),
        wreckCount = 6,
        currentSpeed = math.min(11.0, 7.4 + extra * 0.7),
        swellAmp = math.min(1.25, 1.05 + extra * 0.04),
        swellFreq = math.min(1.75, 1.45 + extra * 0.06),
        leviathanSpeed = math.min(31, 24 + extra * 1.4),
        leviathanSensitivity = math.min(1.70, 1.35 + extra * 0.07),
    }
end

function World.newVoyage(seed, opts)
    opts = opts or {}
    local mode = opts.mode or "CAMPAIGN" -- "CAMPAIGN", "ENDLESS", "DAILY"
    local dailyInfo = nil
    local actualSeed = seed or math.random(1000, 99999)
    if mode == "DAILY" then
        dailyInfo = World.getDailyInfo(opts.dateTable)
        actualSeed = dailyInfo.seed
    end
    local startCoal = (dailyInfo and dailyInfo.mod.id == "low_coal") and 75 or 100
    local voyage = {
        seed = actualSeed,
        mode = mode,
        dailyInfo = dailyInfo,
        sectorIndex = 1,
        time = 0,
        milesSailed = 0,
        fixesTaken = 0,
        wrecksSalvaged = 0,
        hornBlasts = 0,
        flaresFired = 0,
        upgrades = {},
        ship = {
            hull = 100,
            maxHull = 100,
            coal = startCoal,
            maxCoal = 100,
            flares = 3,
            maxFlares = 5,
            trueX = 0,
            trueY = 0,
            estX = 0,
            estY = 0,
            heading = 0,
            telegraph = 1, -- index into World.TELEGRAPH (1 = STOP)
            uncertainty = 8,
            invulnTimer = 0,
            helmLocked = false,
        },
        sector = nil,
        events = {}, -- ephemeral event queue for audio/screen feedback
        statusMsg = "CRANK HELM TO STEER. LEFT/RIGHT FOR TOOLS.",
        statusTimer = 6.0,
        screenShake = 0,
        invertFlash = 0,
        activeEncounter = nil,
        portReached = false,
        gameOverReason = nil,
        victory = false,
    }

    World.loadSector(voyage, 1)
    return voyage
end

function World.enterEndless(voyage)
    voyage.mode = "ENDLESS"
    voyage.victory = false
    voyage.gameOverReason = nil
    voyage.portReached = true
    local ship = voyage.ship
    ship.hull = math.min(ship.maxHull, ship.hull + 30)
    ship.coal = math.min(ship.maxCoal, ship.coal + 40)
    ship.flares = math.min(ship.maxFlares, ship.flares + 1)
end

function World.pushEvent(voyage, eventType, data)
    table.insert(voyage.events, { type = eventType, data = data })
end

function World.consumeEvents(voyage)
    local evs = voyage.events
    voyage.events = {}
    return evs
end

function World.setStatus(voyage, text, duration)
    voyage.statusMsg = text
    voyage.statusTimer = duration or 3.5
end

function World.hasUpgrade(voyage, id)
    return voyage.upgrades[id] == true
end

function World.applyUpgrade(voyage, id)
    local ship = voyage.ship
    if id == "refit_hull" then
        ship.hull = ship.maxHull
        return
    elseif id == "refit_coal" then
        ship.coal = ship.maxCoal
        return
    elseif id == "refit_flares" then
        ship.flares = ship.maxFlares
        return
    end
    voyage.upgrades[id] = true
    if id == "prow" then
        ship.maxHull = ship.maxHull + 25
        ship.hull = math.min(ship.maxHull, ship.hull + 25)
    elseif id == "flares" then
        ship.maxFlares = ship.maxFlares + 2
        ship.flares = math.min(ship.maxFlares, ship.flares + 2)
    end
end

function World.getAvailableUpgrades(voyage)
    local pool = {}
    for _, u in ipairs(World.UPGRADES) do
        if not voyage.upgrades[u.id] then
            table.insert(pool, u)
        end
    end
    local out = {}
    local rng = MathUtil.newRNG(voyage.seed + voyage.sectorIndex * 777)
    while #out < 3 and #pool > 0 do
        local idx = rng:int(1, #pool)
        table.insert(out, table.remove(pool, idx))
    end
    -- Fill remaining slots in Endless Open Sea with repeatable port refits!
    for _, r in ipairs(World.PORT_REFITS) do
        if #out >= 3 then break end
        table.insert(out, r)
    end
    return out
end

function World.loadSector(voyage, sectorIndex)
    local cfg = World.getSectorConfig(sectorIndex, voyage.dailyInfo)
    local rng = MathUtil.newRNG(voyage.seed + sectorIndex * 4099)

    voyage.sectorIndex = sectorIndex
    voyage.portReached = false
    voyage.activeEncounter = nil

    -- Reset ship coordinates for this leg
    local ship = voyage.ship
    ship.trueX = 0
    ship.trueY = 0
    ship.estX = 0
    ship.estY = 0
    ship.uncertainty = 6
    ship.telegraph = 1 -- STOP at leg departure
    ship.invulnTimer = 0

    -- Choose lighthouse bearing (predominantly northward with mystery offset)
    local goalAngle = MathUtil.wrapAngle(rng:range(-62, 62))
    local gx, gy = MathUtil.bearingToVec(goalAngle)
    local lighthouse = {
        x = gx * cfg.goalDist,
        y = gy * cfg.goalDist,
        radius = 28,
        name = cfg.beaconName,
        charted = false,
        knownBearing = nil,
        pulsePhase = 0,
    }
    ship.heading = MathUtil.wrapAngle(goalAngle + rng:range(-25, 25))

    -- Ocean current vector (drifts subtly over time in later sectors)
    local currAngle = rng:range(0, 360)
    local cx, cy = MathUtil.bearingToVec(currAngle)

    -- Generate reefs (keep safe clearance from start & lighthouse)
    local reefs = {}
    local attempts = 0
    while #reefs < cfg.reefCount and attempts < 500 do
        attempts = attempts + 1
        -- Distribute along and around corridor to lighthouse
        local t = rng:range(0.14, 1.08)
        local perpAngle = MathUtil.wrapAngle(goalAngle + 90)
        local px, py = MathUtil.bearingToVec(perpAngle)
        local spread = rng:range(-260, 260)
        local rx = gx * (cfg.goalDist * t) + px * spread
        local ry = gy * (cfg.goalDist * t) + py * spread
        local rad = rng:range(16, 30)

        local ok = MathUtil.dist(0, 0, rx, ry) > (rad + 68)
            and MathUtil.dist(lighthouse.x, lighthouse.y, rx, ry) > (rad + 64)

        if ok then
            for _, other in ipairs(reefs) do
                if MathUtil.dist(other.x, other.y, rx, ry) < (other.radius + rad + 26) then
                    ok = false
                    break
                end
            end
        end

        if ok then
            -- Precompute jagged 1-bit polygon offsets so each reef has unique silhouette
            local verts = {}
            local sides = rng:int(6, 9)
            for i = 1, sides do
                local a = (i - 1) * (360 / sides)
                local jitter = rng:range(0.72, 1.15)
                table.insert(verts, { angle = a, r = rad * jitter })
            end
            table.insert(reefs, {
                x = rx,
                y = ry,
                radius = rad,
                verts = verts,
                charted = false,
                echoAlpha = 0,
            })
        end
    end

    -- Generate derelict wrecks / bell buoys
    local wrecks = {}
    attempts = 0
    while #wrecks < cfg.wreckCount and attempts < 300 do
        attempts = attempts + 1
        local t = rng:range(0.20, 0.88)
        local perpAngle = MathUtil.wrapAngle(goalAngle + 90)
        local px, py = MathUtil.bearingToVec(perpAngle)
        local spread = rng:range(-200, 200)
        local wx = gx * (cfg.goalDist * t) + px * spread
        local wy = gy * (cfg.goalDist * t) + py * spread

        local ok = MathUtil.dist(0, 0, wx, wy) > 85
            and MathUtil.dist(lighthouse.x, lighthouse.y, wx, wy) > 80

        if ok then
            for _, r in ipairs(reefs) do
                if MathUtil.dist(r.x, r.y, wx, wy) < (r.radius + 32) then
                    ok = false
                    break
                end
            end
        end
        if ok then
            for _, w in ipairs(wrecks) do
                if MathUtil.dist(w.x, w.y, wx, wy) < 95 then
                    ok = false
                    break
                end
            end
        end

        if ok then
            table.insert(wrecks, {
                x = wx,
                y = wy,
                radius = 18,
                title = rng:pick(WRECK_TITLES),
                flavor = rng:pick(WRECK_FLAVOR),
                charted = false,
                salvaged = false,
                echoAlpha = 0,
                bellPhase = rng:range(0, 6.28),
            })
        end
    end

    -- Spawn patrolling Leviathan off to the flank mid-sector
    local levSide = rng:nextFloat() < 0.5 and -1 or 1
    local perpX, perpY = MathUtil.bearingToVec(MathUtil.wrapAngle(goalAngle + 90 * levSide))
    local levStartX = gx * (cfg.goalDist * 0.52) + perpX * rng:range(120, 175)
    local levStartY = gy * (cfg.goalDist * 0.52) + perpY * rng:range(120, 175)

    local leviathan = {
        x = levStartX,
        y = levStartY,
        homeX = levStartX,
        homeY = levStartY,
        patrolAngle = rng:range(0, 360),
        state = "PATROL", -- PATROL, STALKING, FLEEING
        alertness = 0,    -- 0..100
        targetX = levStartX,
        targetY = levStartY,
        fleeTimer = 0,
        strikeCooldown = 0,
        pulsePhase = 0,
        echoAlpha = 0,
        speed = cfg.leviathanSpeed,
        sensitivity = cfg.leviathanSensitivity,
    }

    voyage.sector = {
        cfg = cfg,
        lighthouse = lighthouse,
        reefs = reefs,
        wrecks = wrecks,
        leviathan = leviathan,
        currentAngle = currAngle,
        currentSpeed = cfg.currentSpeed,
        currentX = cx * cfg.currentSpeed,
        currentY = cy * cfg.currentSpeed,
        trail = { { x = 0, y = 0 } },
        trailTimer = 0,
        bearings = {},        -- logged hydrophone bearing lines { x, y, angle, label, kind }
        echoRings = {},       -- expanding foghorn waves { x, y, radius, maxRadius }
        echoBlips = {},       -- transient foghorn return arcs { x, y, kind, timer, maxTimer }
        driftFlash = nil,     -- { fromX, fromY, toX, toY, timer } shown after sextant fix
        flareTimer = 0,
        flareMaxTimer = 5.5,
        swellTime = 0,
        sextant = {
            starAngle = rng:range(18, 62),    -- degrees above horizon
            mirrorAngle = rng:range(2, 16),   -- player-controlled via crank (0..75)
            bubblePos = 0,                    -- -1..1 (0 = dead center level)
            trimOffset = 0,                   -- D-pad manual trim when accel disabled
            lockQuality = 0,                  -- 0..1 live readiness indicator
            cooldown = 0,
            lastResult = nil,
            lastResultTimer = 0,
        },
        hydrophone = {
            dishAngle = ship.heading,
            activeSignal = 0,
            dominantKind = "STATIC",
            dominantStrength = 0,
            dominantPan = 0,
            dominantDist = 9999,
            signals = {},
        },
    }

    World.setStatus(voyage, "SECTOR " .. sectorIndex .. ": " .. cfg.name, 4.5)
end

-- Helper: Roll next celestial star target after a sextant sight
function World.rollNextStar(voyage)
    local sec = voyage.sector
    local rng = MathUtil.newRNG(math.floor(voyage.time * 1000) + voyage.fixesTaken * 313 + voyage.seed)
    sec.sextant.starAngle = rng:range(20, 62)
    sec.sextant.mirrorAngle = MathUtil.clamp(sec.sextant.starAngle + rng:range(-28, 28), 4, 70)
    if math.abs(sec.sextant.mirrorAngle - sec.sextant.starAngle) < 12 then
        sec.sextant.mirrorAngle = MathUtil.clamp(sec.sextant.starAngle - 20, 4, 70)
    end
end

-- Fire Foghorn: reveals nearby echoes, alerts Leviathan
function World.soundFoghorn(voyage)
    local sec = voyage.sector
    local ship = voyage.ship
    voyage.hornBlasts = voyage.hornBlasts + 1

    table.insert(sec.echoRings, {
        x = ship.estX,
        y = ship.estY,
        trueX = ship.trueX,
        trueY = ship.trueY,
        radius = 8,
        maxRadius = 225,
        hitSet = {},
    })

    -- Alert Leviathan strongly
    local lev = sec.leviathan
    local dLev = MathUtil.dist(ship.trueX, ship.trueY, lev.x, lev.y)
    if dLev < 380 and lev.state ~= "FLEEING" then
        local gain = (1 - dLev / 380) * 65 * lev.sensitivity
        lev.alertness = MathUtil.clamp(lev.alertness + gain, 0, 100)
        lev.targetX = ship.trueX
        lev.targetY = ship.trueY
        if lev.alertness >= 40 then
            lev.state = "STALKING"
        end
    end

    World.pushEvent(voyage, "foghorn", { leviathanDist = dLev })
    World.setStatus(voyage, "FOGHORN ECHOING...", 2.0)
end

-- Fire Signal Flare: burns fog away briefly & repels nearby Leviathan
function World.fireFlare(voyage)
    local ship = voyage.ship
    local sec = voyage.sector
    if ship.flares <= 0 then
        World.setStatus(voyage, "NO FLARES REMAINING!", 2.2)
        World.pushEvent(voyage, "ui_deny")
        return false
    end

    ship.flares = ship.flares - 1
    voyage.flaresFired = voyage.flaresFired + 1
    sec.flareMaxTimer = World.hasUpgrade(voyage, "flares") and 8.0 or 5.5
    sec.flareTimer = sec.flareMaxTimer
    voyage.invertFlash = 0.14

    local lev = sec.leviathan
    local dLev = MathUtil.dist(ship.trueX, ship.trueY, lev.x, lev.y)
    if dLev < 210 then
        lev.state = "FLEEING"
        lev.fleeTimer = 13.0
        lev.alertness = 0
        World.setStatus(voyage, "FLARE STARTLED THE LEVIATHAN!", 3.2)
    else
        World.setStatus(voyage, "FLARE ALOFT — FOG LIFTING!", 2.8)
    end

    World.pushEvent(voyage, "flare")
    return true
end

-- Attempt a Brass Sextant sighting
function World.takeSextantSight(voyage)
    local sec = voyage.sector
    local sx = sec.sextant
    local ship = voyage.ship

    if sx.cooldown > 0 then return nil end

    local angleErr = math.abs(sx.mirrorAngle - sx.starAngle)
    local bubbleErr = math.abs(sx.bubblePos)

    local angleTolPerfect = World.hasUpgrade(voyage, "vernier") and 3.4 or 2.3
    local bubbleTolPerfect = World.hasUpgrade(voyage, "vernier") and 0.30 or 0.22
    local angleTolFair = angleTolPerfect * 2.3
    local bubbleTolFair = bubbleTolPerfect * 2.1

    local oldEstX, oldEstY = ship.estX, ship.estY
    local result

    if angleErr <= angleTolPerfect and bubbleErr <= bubbleTolPerfect then
        -- Clean celestial fix!
        ship.estX = ship.trueX
        ship.estY = ship.trueY
        ship.uncertainty = World.hasUpgrade(voyage, "vernier") and 3 or 5
        voyage.fixesTaken = voyage.fixesTaken + 1
        result = "PERFECT"

        -- Record lighthouse bearing estimate from true position
        local lh = sec.lighthouse
        lh.knownBearing = MathUtil.vecToBearing(lh.x - ship.trueX, lh.y - ship.trueY)

        sec.driftFlash = {
            fromX = oldEstX,
            fromY = oldEstY,
            toX = ship.estX,
            toY = ship.estY,
            timer = 4.5,
        }
        table.insert(sec.trail, { x = ship.estX, y = ship.estY })
        World.setStatus(voyage, string.format("CLEAN FIX! BEACON BRG %03d DEG", math.floor(lh.knownBearing + 0.5)), 4.0)
        World.pushEvent(voyage, "sextant_perfect")
        World.rollNextStar(voyage)
    elseif angleErr <= angleTolFair and bubbleErr <= bubbleTolFair then
        -- Fair fix
        ship.estX = MathUtil.lerp(ship.estX, ship.trueX, 0.72)
        ship.estY = MathUtil.lerp(ship.estY, ship.trueY, 0.72)
        ship.uncertainty = math.max(8, ship.uncertainty * 0.42)
        voyage.fixesTaken = voyage.fixesTaken + 1
        result = "FAIR"

        sec.driftFlash = {
            fromX = oldEstX,
            fromY = oldEstY,
            toX = ship.estX,
            toY = ship.estY,
            timer = 3.2,
        }
        World.setStatus(voyage, "ROUGH FIX — DRIFT NARROWED", 3.0)
        World.pushEvent(voyage, "sextant_fair")
        World.rollNextStar(voyage)
    else
        result = "MISS"
        World.setStatus(voyage, "OFF HORIZON — LEVEL BUBBLE & STAR", 2.5)
        World.pushEvent(voyage, "sextant_miss")
    end

    sx.cooldown = 0.75
    sx.lastResult = result
    sx.lastResultTimer = 2.0
    return result
end

-- Log current Hydrophone bearing line onto the sea chart
function World.logHydrophoneBearing(voyage)
    local sec = voyage.sector
    local ship = voyage.ship
    local hy = sec.hydrophone

    local label = hy.dominantKind
    if hy.dominantStrength < 0.16 then
        label = "MARK"
    end

    table.insert(sec.bearings, {
        x = ship.estX,
        y = ship.estY,
        angle = hy.dishAngle,
        kind = label,
    })

    -- Keep chart tidy (last 8 bearings)
    if #sec.bearings > 8 then
        table.remove(sec.bearings, 1)
    end

    World.setStatus(voyage, string.format("LOGGED %s BRG %03d", label, math.floor(hy.dishAngle + 0.5)), 2.5)
    World.pushEvent(voyage, "bearing_log")
end

-- Resolve Salvage Encounter Choice
function World.resolveEncounter(voyage, choiceIdx)
    local enc = voyage.activeEncounter
    if not enc then return end

    local ship = voyage.ship
    local wreck = enc.wreck
    wreck.salvaged = true
    voyage.wrecksSalvaged = voyage.wrecksSalvaged + 1

    if choiceIdx == 1 then
        -- Strip Boiler: Coal
        local gain = 32
        ship.coal = math.min(ship.maxCoal, ship.coal + gain)
        World.setStatus(voyage, "+" .. gain .. " COAL SALVAGED", 3.2)
        -- Clanging metal slightly raises Leviathan interest
        voyage.sector.leviathan.alertness = math.min(100, voyage.sector.leviathan.alertness + 18)
    elseif choiceIdx == 2 then
        -- Patch Hull: Timber
        local gain = 30
        ship.hull = math.min(ship.maxHull, ship.hull + gain)
        World.setStatus(voyage, "+" .. gain .. " HULL REPAIRED", 3.2)
    else
        -- Brass Locker: Flare + Lighthouse Bearing Chart Note
        ship.flares = math.min(ship.maxFlares, ship.flares + 1)
        ship.coal = math.min(ship.maxCoal, ship.coal + 12)
        local lh = voyage.sector.lighthouse
        lh.knownBearing = MathUtil.vecToBearing(lh.x - ship.trueX, lh.y - ship.trueY)
        World.setStatus(voyage, "+1 FLARE & BEACON LOGBOOK!", 3.5)
    end

    voyage.activeEncounter = nil
    World.pushEvent(voyage, "salvage_done")
end

-- Evaluate Hydrophone acoustic field at current dish angle
function World.updateHydrophone(voyage, dt)
    local sec = voyage.sector
    local ship = voyage.ship
    local hy = sec.hydrophone

    local rangeMult = World.hasUpgrade(voyage, "hydrophone") and 1.35 or 1.0
    local dishAngle = hy.dishAngle

    local signals = {}
    local bestStrength = 0
    local bestKind = "STATIC"
    local bestPan = 0
    local bestDist = 9999

    local function considerSource(kind, sx, sy, maxRange, coneWidth, modAmp)
        local dx = sx - ship.trueX
        local dy = sy - ship.trueY
        local d = math.sqrt(dx * dx + dy * dy)
        local effRange = maxRange * rangeMult
        if d > effRange then return end

        local brg = MathUtil.vecToBearing(dx, dy)
        local diff = MathUtil.angleDiff(dishAngle, brg)
        local absDiff = math.abs(diff)

        -- Directional gain cone
        local dirGain = math.max(0, 1 - (absDiff / coneWidth))
        dirGain = dirGain * dirGain
        local distGain = math.max(0, 1 - (d / effRange))
        local strength = dirGain * (0.25 + 0.75 * distGain) * (modAmp or 1.0)

        -- Pan relative to where the dish is pointed (-1 left, +1 right)
        local pan = MathUtil.clamp(diff / 55, -1, 1)

        if strength > 0.04 then
            table.insert(signals, {
                kind = kind,
                strength = strength,
                pan = pan,
                dist = d,
                bearing = brg,
            })
            if strength > bestStrength then
                bestStrength = strength
                bestKind = kind
                bestPan = pan
                bestDist = d
            end
        end
    end

    -- 1. Lighthouse (audible across almost entire sector!)
    local lh = sec.lighthouse
    lh.pulsePhase = (lh.pulsePhase + dt * 1.1) % (math.pi * 2)
    local lhPulse = 0.55 + 0.45 * math.max(0, math.sin(lh.pulsePhase))
    considerSource("BEACON", lh.x, lh.y, 760, 34, lhPulse)

    -- 2. Leviathan (heartbeat / groan)
    local lev = sec.leviathan
    lev.pulsePhase = (lev.pulsePhase + dt * (lev.state == "STALKING" and 3.6 or 1.8)) % (math.pi * 2)
    local levPulse = 0.45 + 0.55 * (math.max(0, math.sin(lev.pulsePhase)) ^ 3)
    considerSource("LEVIATHAN", lev.x, lev.y, 330, 44, levPulse * (lev.state == "STALKING" and 1.15 or 0.9))

    -- 3. Unsalvaged Wrecks / Bell Buoys
    for _, w in ipairs(sec.wrecks) do
        if not w.salvaged then
            w.bellPhase = (w.bellPhase + dt * 2.4) % (math.pi * 2)
            local bellPulse = 0.5 + 0.5 * math.abs(math.sin(w.bellPhase))
            considerSource("WRECK", w.x, w.y, 290, 36, bellPulse)
        end
    end

    -- 4. Reefs (breaking surf)
    for _, r in ipairs(sec.reefs) do
        considerSource("REEF", r.x, r.y, 210, 42, 0.85)
    end

    hy.signals = signals
    hy.dominantStrength = bestStrength
    hy.dominantKind = bestKind
    hy.dominantPan = bestPan
    hy.dominantDist = bestDist
end

-- Main per-frame simulation update
function World.update(voyage, dt, accelX, accelY, useTilt)
    if voyage.activeEncounter or voyage.portReached or voyage.gameOverReason or voyage.victory then
        return
    end

    local sec = voyage.sector
    local ship = voyage.ship
    local cfg = sec.cfg

    voyage.time = voyage.time + dt
    sec.swellTime = sec.swellTime + dt

    if voyage.statusTimer > 0 then
        voyage.statusTimer = math.max(0, voyage.statusTimer - dt)
    end
    if voyage.screenShake > 0 then
        voyage.screenShake = math.max(0, voyage.screenShake - dt * 14)
    end
    if voyage.invertFlash > 0 then
        voyage.invertFlash = math.max(0, voyage.invertFlash - dt)
    end
    if ship.invulnTimer > 0 then
        ship.invulnTimer = math.max(0, ship.invulnTimer - dt)
    end
    if sec.flareTimer > 0 then
        sec.flareTimer = math.max(0, sec.flareTimer - dt)
    end
    if sec.driftFlash then
        sec.driftFlash.timer = sec.driftFlash.timer - dt
        if sec.driftFlash.timer <= 0 then sec.driftFlash = nil end
    end

    -- Slowly shift currents in Sector 2 & 3
    if voyage.sectorIndex >= 2 then
        sec.currentAngle = MathUtil.wrapAngle(sec.currentAngle + dt * (voyage.sectorIndex == 3 and 2.6 or 1.3))
        local cx, cy = MathUtil.bearingToVec(sec.currentAngle)
        sec.currentX = cx * sec.currentSpeed
        sec.currentY = cy * sec.currentSpeed
    end

    -- Ship movement & coal consumption
    local tel = World.TELEGRAPH[ship.telegraph]
    local coalMult = World.hasUpgrade(voyage, "boiler") and 0.75 or 1.0
    local noiseMult = World.hasUpgrade(voyage, "boiler") and 0.70 or 1.0

    local effSpeed = tel.speed
    if ship.coal <= 0 then
        effSpeed = 0
        ship.telegraph = 1
    else
        ship.coal = math.max(0, ship.coal - tel.coalRate * coalMult * dt)
    end

    local hx, hy = MathUtil.bearingToVec(ship.heading)
    -- Estimated position moves ONLY by commanded heading & speed (true dead reckoning!)
    ship.estX = ship.estX + hx * effSpeed * dt
    ship.estY = ship.estY + hy * effSpeed * dt

    -- True position ALSO experiences hidden ocean current drift!
    ship.trueX = ship.trueX + (hx * effSpeed + sec.currentX) * dt
    ship.trueY = ship.trueY + (hy * effSpeed + sec.currentY) * dt

    voyage.milesSailed = voyage.milesSailed + (effSpeed * dt) * 0.05

    -- Uncertainty radius grows with actual drift + small compass error
    local driftGrowth = sec.currentSpeed * 0.85 + effSpeed * 0.035
    ship.uncertainty = MathUtil.clamp(ship.uncertainty + driftGrowth * dt, 3, 130)

    -- Record chalk wake breadcrumbs
    sec.trailTimer = sec.trailTimer + dt
    if sec.trailTimer >= 0.75 and effSpeed > 0 then
        sec.trailTimer = 0
        table.insert(sec.trail, { x = ship.estX, y = ship.estY })
        if #sec.trail > 50 then
            table.remove(sec.trail, 1)
        end
    end

    -- Fog visibility radius (auto-charts objects close to hull or under flare)
    local visRadius = sec.flareTimer > 0 and 165 or 46

    -- Check reefs (sighting & collision)
    for _, r in ipairs(sec.reefs) do
        local d = MathUtil.dist(ship.trueX, ship.trueY, r.x, r.y)
        if d <= visRadius + r.radius then
            r.charted = true
        end
        if d < (r.radius + 7) and ship.invulnTimer <= 0 then
            local dmg = World.hasUpgrade(voyage, "prow") and 14 or 22
            ship.hull = math.max(0, ship.hull - dmg)
            ship.invulnTimer = 2.0
            voyage.screenShake = 7
            voyage.invertFlash = 0.12
            -- Push hull away from reef center
            local pushBrg = MathUtil.vecToBearing(ship.trueX - r.x, ship.trueY - r.y)
            local px, py = MathUtil.bearingToVec(pushBrg)
            ship.trueX = r.x + px * (r.radius + 11)
            ship.trueY = r.y + py * (r.radius + 11)
            r.charted = true
            World.setStatus(voyage, "REEF SCRAPE! -" .. dmg .. " HULL", 3.2)
            World.pushEvent(voyage, "hull_hit", { dmg = dmg })
        end
    end

    -- Check wrecks / bell-buoys (sighting & salvage trigger)
    for _, w in ipairs(sec.wrecks) do
        local d = MathUtil.dist(ship.trueX, ship.trueY, w.x, w.y)
        if d <= visRadius + w.radius then
            w.charted = true
        end
        if not w.salvaged and d < (w.radius + 12) then
            w.charted = true
            ship.telegraph = 1 -- All stop for salvage
            voyage.activeEncounter = { wreck = w }
            World.pushEvent(voyage, "encounter_open")
            return
        end
    end

    -- Check lighthouse arrival (Sector Goal!)
    local lh = sec.lighthouse
    local dLh = MathUtil.dist(ship.trueX, ship.trueY, lh.x, lh.y)
    if dLh <= visRadius + 65 then
        lh.charted = true
    end
    if dLh <= lh.radius + 14 then
        lh.charted = true
        if voyage.mode == "DAILY" or (voyage.mode == "CAMPAIGN" and voyage.sectorIndex >= #World.SECTORS) then
            voyage.victory = true
            World.pushEvent(voyage, "victory")
        else
            voyage.portReached = true
            World.pushEvent(voyage, "port_reached")
        end
        return
    end

    -- Update Foghorn echo rings
    for i = #sec.echoRings, 1, -1 do
        local ring = sec.echoRings[i]
        ring.radius = ring.radius + dt * 135

        -- Check hits against reefs, wrecks, lighthouse, leviathan
        local function testEcho(idKey, objX, objY, kind, objRef)
            if ring.hitSet[idKey] then return end
            local d = MathUtil.dist(ring.trueX, ring.trueY, objX, objY)
            if d <= ring.radius and d >= 10 then
                ring.hitSet[idKey] = true
                -- Echo blip appears at offset relative to estimated ship position!
                local relX = objX - ring.trueX
                local relY = objY - ring.trueY
                table.insert(sec.echoBlips, {
                    x = ring.x + relX,
                    y = ring.y + relY,
                    kind = kind,
                    timer = 6.0,
                    maxTimer = 6.0,
                })
                if objRef and kind ~= "LEVIATHAN" then
                    objRef.charted = true
                end
                World.pushEvent(voyage, "echo_ping", { kind = kind })
            end
        end

        for idx, r in ipairs(sec.reefs) do
            testEcho("r" .. idx, r.x, r.y, "REEF", r)
        end
        for idx, w in ipairs(sec.wrecks) do
            if not w.salvaged then
                testEcho("w" .. idx, w.x, w.y, "WRECK", w)
            end
        end
        testEcho("lh", lh.x, lh.y, "BEACON", lh)
        testEcho("lev", sec.leviathan.x, sec.leviathan.y, "LEVIATHAN", nil)

        if ring.radius >= ring.maxRadius then
            table.remove(sec.echoRings, i)
        end
    end

    for i = #sec.echoBlips, 1, -1 do
        sec.echoBlips[i].timer = sec.echoBlips[i].timer - dt
        if sec.echoBlips[i].timer <= 0 then
            table.remove(sec.echoBlips, i)
        end
    end

    -- Update Leviathan AI
    local lev = sec.leviathan
    if lev.strikeCooldown > 0 then
        lev.strikeCooldown = math.max(0, lev.strikeCooldown - dt)
    end

    local dLev = MathUtil.dist(ship.trueX, ship.trueY, lev.x, lev.y)
    local shipNoise = tel.noise * noiseMult

    if lev.state == "FLEEING" then
        lev.fleeTimer = lev.fleeTimer - dt
        local awayBrg = MathUtil.vecToBearing(lev.x - ship.trueX, lev.y - ship.trueY)
        local ax, ay = MathUtil.bearingToVec(awayBrg)
        lev.x = lev.x + ax * (lev.speed * 1.4) * dt
        lev.y = lev.y + ay * (lev.speed * 1.4) * dt
        if lev.fleeTimer <= 0 then
            lev.state = "PATROL"
            lev.homeX = lev.x
            lev.homeY = lev.y
        end
    else
        -- Acoustic detection from engines
        if dLev < 290 and shipNoise > 0.1 then
            local hear = (1 - dLev / 290) * shipNoise * 26 * lev.sensitivity
            lev.alertness = MathUtil.clamp(lev.alertness + hear * dt, 0, 100)
            if lev.alertness >= 35 then
                lev.state = "STALKING"
                lev.targetX = ship.trueX
                lev.targetY = ship.trueY
            end
        else
            -- Running quiet lets the beast lose interest
            local decay = (tel.id == 0) and 14 or 5
            lev.alertness = math.max(0, lev.alertness - decay * dt)
            if lev.alertness < 15 then
                lev.state = "PATROL"
            end
        end

        if lev.state == "STALKING" then
            if shipNoise > 0.15 or dLev < 90 then
                lev.targetX = ship.trueX
                lev.targetY = ship.trueY
            end
            local tDist = MathUtil.dist(lev.x, lev.y, lev.targetX, lev.targetY)
            if tDist > 8 then
                local brg = MathUtil.vecToBearing(lev.targetX - lev.x, lev.targetY - lev.y)
                local vx, vy = MathUtil.bearingToVec(brg)
                lev.x = lev.x + vx * lev.speed * dt
                lev.y = lev.y + vy * lev.speed * dt
            end
        else
            -- Gentle elliptical patrol
            lev.patrolAngle = MathUtil.wrapAngle(lev.patrolAngle + dt * 16)
            local px, py = MathUtil.bearingToVec(lev.patrolAngle)
            local gx = lev.homeX + px * 75
            local gy = lev.homeY + py * 75
            local brg = MathUtil.vecToBearing(gx - lev.x, gy - lev.y)
            local vx, vy = MathUtil.bearingToVec(brg)
            lev.x = lev.x + vx * (lev.speed * 0.55) * dt
            lev.y = lev.y + vy * (lev.speed * 0.55) * dt
        end

        -- Leviathan strike!
        if dLev < 23 and lev.strikeCooldown <= 0 and ship.invulnTimer <= 0 then
            local dmg = 30
            ship.hull = math.max(0, ship.hull - dmg)
            ship.invulnTimer = 2.5
            lev.strikeCooldown = 11.0
            lev.state = "FLEEING"
            lev.fleeTimer = 6.5
            voyage.screenShake = 11
            voyage.invertFlash = 0.22
            World.setStatus(voyage, "LEVIATHAN STRIKE! -" .. dmg .. " HULL!", 3.8)
            World.pushEvent(voyage, "leviathan_hit", { dmg = dmg })
        end
    end

    -- Update Sextant bubble & readiness
    local sx = sec.sextant
    if sx.cooldown > 0 then sx.cooldown = math.max(0, sx.cooldown - dt) end
    if sx.lastResultTimer > 0 then sx.lastResultTimer = math.max(0, sx.lastResultTimer - dt) end

    local oceanRoll = math.sin(sec.swellTime * cfg.swellFreq) * cfg.swellAmp * 0.65
        + math.sin(sec.swellTime * cfg.swellFreq * 2.13 + 1.2) * cfg.swellAmp * 0.25

    if useTilt and accelX ~= nil then
        -- Physical Playdate tilt counters ocean roll!
        sx.bubblePos = MathUtil.clamp(oceanRoll + accelX * 1.45, -1.0, 1.0)
    else
        -- Manual trim counters ocean roll
        sx.bubblePos = MathUtil.clamp(oceanRoll + sx.trimOffset, -1.0, 1.0)
    end

    local angleProx = MathUtil.clamp(1 - math.abs(sx.mirrorAngle - sx.starAngle) / 14, 0, 1)
    local bubbleProx = MathUtil.clamp(1 - math.abs(sx.bubblePos) / 0.55, 0, 1)
    sx.lockQuality = angleProx * bubbleProx

    -- Update Hydrophone acoustics
    World.updateHydrophone(voyage, dt)

    -- Check loss conditions
    if ship.hull <= 0 then
        voyage.gameOverReason = "HULL BREACHED — CLAIMED BY THE FOG"
        World.pushEvent(voyage, "gameover")
    elseif ship.coal <= 0 and MathUtil.dist(ship.trueX, ship.trueY, lh.x, lh.y) > 45 then
        voyage.gameOverReason = "BOILERS COLD — ADRIFT IN THE WHITEOUT"
        World.pushEvent(voyage, "gameover")
    end
end

function World.computeScore(voyage)
    local base = voyage.sectorIndex * 500
    if voyage.victory then base = base + 1500 end
    local fixPts = voyage.fixesTaken * 120
    local wreckPts = voyage.wrecksSalvaged * 180
    local hullPts = math.floor(voyage.ship.hull * 5)
    local coalPts = math.floor(voyage.ship.coal * 4)
    return base + fixPts + wreckPts + hullPts + coalPts
end

return World
