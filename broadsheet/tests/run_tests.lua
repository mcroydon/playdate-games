-- Standalone Lua 5.4 Test Suite for BROADSHEET
-- Run from broadsheet/ via: lua tests/run_tests.lua

local passed = 0
local failed = 0

local function assertTrue(cond, msg)
    if cond then
        passed = passed + 1
    else
        failed = failed + 1
        print("FAIL: " .. tostring(msg))
    end
end

local loaded = {}
function import(modName)
    if loaded[modName] then return end
    loaded[modName] = true
    if modName:sub(1, 9) == "CoreLibs/" then return end
    local path = "Source/" .. modName .. ".lua"
    local chunk, err = loadfile(path)
    if not chunk then error("Failed to import " .. path .. ": " .. tostring(err)) end
    chunk()
end

import "catalog"
import "game"

print("=== 1. 4x4 Chase Placement, Bounds & Removal ===")
do
    local run = Game.newRun(1234)
    assertTrue(#run.tray >= 7, "Night 1 deals balanced lead tray")

    -- Replace tray with deterministic test blocks
    run.tray = {
        { id = "t1", title = "CURFEW BROKEN", short = "CURFEW", kind = "TRUTH",   tag = "CURFEW", w = 2, h = 1, readers = 30, heat = 3, art = "lines" },
        { id = "w1", title = "CLOCK TOWER",   short = "TOWER",  kind = "WOODCUT", tag = "CITY",   w = 2, h = 2, readers = 30, heat = 1, art = "tower" },
        { id = "d1", title = "TEA AD",        short = "TEA",    kind = "DECOY",   tag = "SAFE",   w = 1, h = 1, readers = 10, heat = 0, art = "cup" },
        { id = "x1", title = "DOCK CIPHER",   short = "CODE",   kind = "CRYPTO",  tag = "SAFE",   w = 1, h = 1, readers = 14, heat = 0, art = "cipher" },
    }

    -- Out of bounds 2x1 at col 4
    assertTrue(not Game.canPlace(run, run.tray[1], 4, 1), "Rejects out-of-bounds placement")
    -- Stamp 2x1 TRUTH at (1,1)
    assertTrue(Game.placeBlock(run, 1, 1, 1), "Stamps TRUTH at (1,1)")
    -- Reject overlapping 2x2 WOODCUT at (2,1)
    assertTrue(not Game.canPlace(run, run.tray[1], 2, 1), "Rejects overlapping block")
    -- Stamp 2x2 WOODCUT at (1,2) -> adjacent to TRUTH!
    assertTrue(Game.placeBlock(run, 1, 1, 2), "Stamps WOODCUT adjacent to TRUTH")
    -- Stamp 1x1 DECOY at (3,1) -> adjacent to TRUTH (camouflages -2 heat!)
    assertTrue(Game.placeBlock(run, 1, 3, 1), "Stamps DECOY adjacent to TRUTH")
    -- Stamp 1x1 CRYPTO at (4,4) -> on outer margin (+20 readers!)
    assertTrue(Game.placeBlock(run, 1, 4, 4), "Stamps CRYPTO on outer margin")

    local ev = run.eval
    -- Base = 30 + 30 + 10 + 14 = 84
    -- Synergies: Banned Scoop (+30), Woodcut+Truth (+25), Crypto Margin (+20) = +75 -> total 159!
    assertTrue(ev.baseReaders == 84, "Base readership exact (84)")
    assertTrue(ev.synergyReaders == 75, "Synergy readership exact (75)")
    assertTrue(ev.totalReaders == 159, "Total readership exact (159)")
    -- Heat: Truth (3 + 2 banned - 2 camo = 3) + Woodcut (1) = 4
    assertTrue(ev.totalHeat == 4, "Camouflage reduces banned Truth heat cleanly (4)")

    -- Remove block at (4,4) -> returns to tray cleanly
    assertTrue(Game.removeBlockAt(run, 4, 4), "Removes placed block cleanly")
    assertTrue(#run.tray == 1 and #run.chase.placed == 3, "Tray & placed count updated after removal")
end

print("=== 2. Crank-Rolled Press Run Ink Saturation & Inspector Stealth ===")
do
    local run = Game.newRun(555)
    -- Stamp 3 blocks from tray
    Game.placeBlock(run, 1, 1, 1)
    Game.placeBlock(run, 1, 1, 2)
    Game.placeBlock(run, 1, 3, 1)

    assertTrue(Game.startPressRun(run), "Starts press run cleanly")
    local pr = run.press
    -- Force inspector knock on copy 1 at 40%
    pr.inspector.scheduledCopy = 1
    pr.inspector.scheduledAt = 0.40

    -- Roll steadily at 240 deg/sec (sweet spot CRISP!) until inspector knocks
    for _ = 1, 25 do
        Game.updatePressRun(run, 0.05, 12, false) -- 240 deg/sec
        if pr.inspector.state == "KNOCKING" then break end
    end
    assertTrue(pr.inspector.state == "KNOCKING", "Inspector knocks mid-press")
    assertTrue(pr.slices[3] == "CRISP", "Steady crank stamps CRISP ink slices")

    -- Reverse crank to hide!
    Game.updatePressRun(run, 0.05, -12, false)
    assertTrue(pr.inspector.state == "HIDDEN", "Reverse-cranking shuts false floor lid")
    assertTrue(pr.inspector.dodgedCount == 1, "Dodged count increments")

    -- Wait for Inspector footsteps to pass
    for _ = 1, 40 do
        Game.updatePressRun(run, 0.05, 0, true)
    end
    assertTrue(pr.inspector.state == "CLEARED", "Inspector leaves after hiding")

    -- Finish all copies at steady speed (also verify crank-free btnRoll & btnHide!)
    local r2 = Game.newRun(999)
    Game.placeBlock(r2, 1, 1, 1)
    Game.startPressRun(r2)
    r2.press.inspector.scheduledCopy = 1
    r2.press.inspector.scheduledAt = 0.25
    for _ = 1, 30 do
        Game.updatePressRun(r2, 0.05, 0, true, true, false) -- crank docked, holding [A]!
        if r2.press.inspector.state == "KNOCKING" then break end
    end
    assertTrue(r2.press.inspector.state == "KNOCKING", "Button roller advances sheet cleanly")
    Game.updatePressRun(r2, 0.05, 0, false, false, true) -- press [B] to hide!
    assertTrue(r2.press.inspector.state == "HIDDEN", "Button [B] hides from Inspector cleanly")

    for _ = 1, 120 do
        if pr.done then break end
        Game.updatePressRun(run, 0.05, 12, false)
    end
    assertTrue(pr.done == true, "Press run completes all copies")
    assertTrue(run.lastReport ~= nil, "Morning edition tally generated")
    assertTrue(run.lastReport.grade == "S" or run.lastReport.grade == "A", "Steady crisp cranking earns S/A grade")
end

print("=== 3. Shop Upgrades, Endless Edition & Bribe ===")
do
    local run = Game.newRun(888)
    run.coins = 100
    run.shopItems = { Catalog.UPGRADES[1], Catalog.UPGRADES[2] }
    assertTrue(Game.buyUpgrade(run, 1), "Buys Velvet Roller upgrade")
    assertTrue(Game.hasUpgrade(run, "velvet_roller"), "Upgrade recorded on run")
    assertTrue(run.coins == 60, "Coins deducted accurately")

    -- Test Endless Edition transition & escalating nights
    run.suspicion = 60
    Game.enterEndless(run)
    assertTrue(run.endlessMode == true and run.nightIdx == 6, "Enters Endless Edition at Night 6")
    assertTrue(run.night.roman == "E1" and run.night.quota == 348, "Endless Night E1 has scaled quota")
    assertTrue(run.suspicion == 45, "Endless transition grants -15% victory breather")

    local n8 = Catalog.getNight(8)
    assertTrue(n8.roman == "E3" and n8.copies == 5, "Endless Night E3 scales to 5 copies")

    -- Test repeatable Bribe Constable in Endless shop
    for _, u in ipairs(Catalog.UPGRADES) do run.upgrades[u.id] = true end
    run.coins = 100
    Game.placeBlock(run, 1, 1, 1)
    Game.startPressRun(run)
    run.press.sheetScores = { 1.0, 1.0, 1.0, 1.0 }
    run.eval.totalReaders = 400
    Game.finalizeNightEdition(run)
    assertTrue(run.victory == false and run.gameOverReason == nil, "Endless Edition continues past Night 5+")
    assertTrue(#run.shopItems == 1 and run.shopItems[1].id == "bribe_constable", "Offers repeatable Bribe Constable")
    local preSusp = run.suspicion
    assertTrue(Game.buyUpgrade(run, 1), "Buys Bribe Constable consumable")
    assertTrue(run.suspicion == math.max(0, preSusp - 22), "Bribe reduces suspicion by 22%")
end

print("=== 4. Headless Playdate Views & Main Smoke Test ===")
do
    local noop = function() end
    local mockObj = setmetatable({}, { __index = function() return noop end })
    kTextAlignment = { left = 0, center = 1, right = 2 }
    playdate = {
        kButtonA = 1, kButtonB = 2, kButtonUp = 3, kButtonDown = 4, kButtonLeft = 5, kButtonRight = 6,
        graphics = {
            kColorBlack = 0, kColorWhite = 1,
            kDrawModeCopy = 0, kDrawModeFillWhite = 1,
            image = { kDitherTypeBayer4x4 = 1 },
            font = { new = function() return mockObj end, kVariantBold = 1 },
            getSystemFont = function() return mockObj end,
            setFont = noop, clear = noop, setColor = noop, setLineWidth = noop,
            drawRect = noop, fillRect = noop, drawCircleAtPoint = noop, fillCircleAtPoint = noop,
            drawLine = noop, fillTriangle = noop, drawTriangle = noop,
            fillPolygon = noop, drawPolygon = noop, drawText = noop, drawTextAligned = noop,
            setImageDrawMode = noop, setDitherPattern = noop, setClipRect = noop, clearClipRect = noop,
        },
        sound = {
            kWaveTriangle = 1, kWaveSine = 2, kWaveNoise = 3,
            kFilterLowPass = 1,
            synth = { new = function() return mockObj end },
            channel = { new = function() return mockObj end },
            twopolefilter = { new = function() return mockObj end },
        },
        display = { setRefreshRate = noop, setOffset = noop, setInverted = noop },
        datastore = { read = function() return nil end, write = noop },
        timer = { updateTimers = noop },
        getSystemMenu = function() return mockObj end,
        getSecondsSinceEpoch = function() return 1700000000 end,
        getCurrentTimeMilliseconds = (function() local ms = 1000 return function() ms = ms + 25; return ms end end)(),
        getCrankChange = function() return 0, 0 end,
        isCrankDocked = function() return false end,
        buttonJustPressed = function() return false end,
        buttonIsPressed = function() return false end,
    }

    import "main"
    assertTrue(type(playdate.update) == "function", "main.lua defines playdate.update")

    local r = Game.newRun(4242)
    Game.placeBlock(r, 1, 1, 1)
    Game.placeBlock(r, 1, 1, 2)
    Game.placeBlock(r, 1, 3, 1)
    TypesetView.draw(r)
    Game.startPressRun(r)
    r.press.progress = 0.55
    r.press.slices[1] = "BLOT"
    r.press.slices[5] = "CRISP"
    r.press.slices[10] = "SKIP"
    PressView.draw(r, 1.0)
    r.press.inspector.state = "KNOCKING"
    PressView.draw(r, 1.0)
    r.press.inspector.state = "HIDDEN"
    PressView.draw(r, 1.0)
    Game.finalizeNightEdition(r)
    OverlayView.drawTitle(1.5, 920, 1)
    OverlayView.drawGuide()
    OverlayView.drawShop(r, 1)
    OverlayView.drawEndScreen(r, true, 920)
    OverlayView.drawEndScreen(r, false, 920)
    for _ = 1, 5 do playdate.update() end
    passed = passed + 1
end

print(string.format("\nRESULTS: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
