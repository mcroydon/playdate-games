-- Standalone Lua 5.4 Test Suite & Headless Playdate Smoke-Render Verifier
-- Run from dead-reckoning/ via: lua tests/run_tests.lua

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

local function assertNear(actual, expected, eps, msg)
    if math.abs(actual - expected) <= (eps or 0.01) then
        passed = passed + 1
    else
        failed = failed + 1
        print(string.format("FAIL: %s (expected %.4f, got %.4f)", tostring(msg), expected, actual))
    end
end

-- Playdate `import` shim for standalone Lua execution
local loadedImports = {}
function import(modName)
    if loadedImports[modName] then return end
    loadedImports[modName] = true
    if modName:sub(1, 9) == "CoreLibs/" then
        return
    end
    local path = "Source/" .. modName .. ".lua"
    local chunk, err = loadfile(path)
    if not chunk then
        error("Failed to import " .. path .. ": " .. tostring(err))
    end
    chunk()
end

-- Load core simulation modules
import "math_util"
import "world"

print("=== 1. Nautical Bearing & Angle Math ===")
do
    local nx, ny = MathUtil.bearingToVec(0)
    assertNear(nx, 0, 1e-4, "North X")
    assertNear(ny, -1, 1e-4, "North Y")

    local ex, ey = MathUtil.bearingToVec(90)
    assertNear(ex, 1, 1e-4, "East X")
    assertNear(ey, 0, 1e-4, "East Y")

    assertNear(MathUtil.vecToBearing(0, -1), 0, 1e-4, "Vec->North")
    assertNear(MathUtil.vecToBearing(1, 0), 90, 1e-4, "Vec->East")
    assertNear(MathUtil.vecToBearing(0, 1), 180, 1e-4, "Vec->South")
    assertNear(MathUtil.vecToBearing(-1, 0), 270, 1e-4, "Vec->West")
    assertNear(MathUtil.angleDiff(350, 10), 20, 1e-4, "Wrap angleDiff CW")
    assertNear(MathUtil.angleDiff(10, 350), -20, 1e-4, "Wrap angleDiff CCW")
    assertTrue(MathUtil.bearingToCompassText(44) == "NE", "44 deg = NE")
end

print("=== 2. Deterministic Seeded Sector Generation ===")
do
    local v1 = World.newVoyage(4242)
    local v2 = World.newVoyage(4242)
    assertNear(v1.sector.lighthouse.x, v2.sector.lighthouse.x, 1e-4, "Seeded lighthouse X deterministic")
    assertNear(v1.sector.lighthouse.y, v2.sector.lighthouse.y, 1e-4, "Seeded lighthouse Y deterministic")
    assertTrue(#v1.sector.reefs >= 10, "Sector 1 spawns reefs")
    assertTrue(#v1.sector.wrecks >= 2, "Sector 1 spawns wrecks")

    -- Verify safe spawn clearance for all reefs across all 3 sectors
    for s = 1, 3 do
        World.loadSector(v1, s)
        for _, r in ipairs(v1.sector.reefs) do
            local dStart = MathUtil.dist(0, 0, r.x, r.y)
            assertTrue(dStart > r.radius + 50, "Sector " .. s .. " reef clear of spawn")
        end
    end
end

print("=== 3. Dead-Reckoning Drift & Sextant Fix ===")
do
    local v = World.newVoyage(777)
    v.ship.telegraph = 3 -- HALF steam
    v.ship.heading = 0

    for _ = 1, 40 do
        World.update(v, 0.1, 0, 0, false)
    end

    local driftDist = MathUtil.dist(v.ship.trueX, v.ship.trueY, v.ship.estX, v.ship.estY)
    assertTrue(driftDist > 5.0, "Ocean current creates real true-vs-estimated drift")
    assertTrue(v.ship.uncertainty > 10.0, "Uncertainty ring expands during voyage")

    -- Botched sight first
    v.sector.sextant.mirrorAngle = v.sector.sextant.starAngle + 25
    v.sector.sextant.bubblePos = 0.8
    local missRes = World.takeSextantSight(v)
    assertTrue(missRes == "MISS", "Off-horizon sight misses")

    -- Perfect sight
    v.sector.sextant.cooldown = 0
    v.sector.sextant.mirrorAngle = v.sector.sextant.starAngle
    v.sector.sextant.bubblePos = 0.0
    local perfRes = World.takeSextantSight(v)
    assertTrue(perfRes == "PERFECT", "Aligned sight locks PERFECT")
    assertNear(v.ship.estX, v.ship.trueX, 1e-3, "Perfect fix snaps estX to trueX")
    assertNear(v.ship.estY, v.ship.trueY, 1e-3, "Perfect fix snaps estY to trueY")
    assertTrue(v.ship.uncertainty <= 6, "Perfect fix collapses uncertainty")
    assertTrue(v.sector.lighthouse.knownBearing ~= nil, "Perfect fix logs lighthouse bearing")
end

print("=== 4. Hydrophone Directional Acoustics & Bearing Logging ===")
do
    local v = World.newVoyage(9001)
    local lh = v.sector.lighthouse
    local trueBrg = MathUtil.vecToBearing(lh.x - v.ship.trueX, lh.y - v.ship.trueY)

    -- Point straight at lighthouse (ensure pulse is non-zero)
    lh.pulsePhase = 1.2
    v.sector.hydrophone.dishAngle = trueBrg
    World.updateHydrophone(v, 0.01)
    assertTrue(v.sector.hydrophone.dominantStrength > 0.15, "Hydrophone detects lighthouse when aimed")
    assertNear(v.sector.hydrophone.dominantPan, 0, 0.15, "Hydrophone pan near 0 when aimed straight")

    -- Log 10 bearings -> caps neatly at 8
    for _ = 1, 10 do
        World.logHydrophoneBearing(v)
    end
    assertTrue(#v.sector.bearings == 8, "Logged bearings capped at 8")
end

print("=== 5. Foghorn Echoes, Leviathan Aggro & Flare Repulsion ===")
do
    local v = World.newVoyage(31415)
    local lev = v.sector.leviathan
    -- Place Leviathan nearby to test acoustic aggro & flare
    lev.x = v.ship.trueX + 110
    lev.y = v.ship.trueY
    lev.alertness = 0
    lev.state = "PATROL"

    World.soundFoghorn(v)
    assertTrue(#v.sector.echoRings == 1, "Foghorn spawns echo ring")
    assertTrue(lev.alertness > 30, "Foghorn raises nearby Leviathan alertness")

    -- Advance echo ring to sweep past Leviathan
    for _ = 1, 20 do
        World.update(v, 0.1, 0, 0, false)
    end
    assertTrue(#v.sector.echoBlips >= 1, "Foghorn generates echo blips")

    -- Fire flare -> should startle Leviathan into FLEEING
    local fired = World.fireFlare(v)
    assertTrue(fired == true, "Signal flare fires successfully")
    assertTrue(lev.state == "FLEEING", "Flare repels nearby Leviathan")
    assertTrue(v.sector.flareTimer > 4.0, "Flare illuminates fog")
end

print("=== 6. Salvage Encounters, Upgrades & Victory Progression ===")
do
    local v = World.newVoyage(2026)
    v.ship.coal = 40
    v.ship.hull = 50
    local w = v.sector.wrecks[1]
    v.ship.trueX = w.x
    v.ship.trueY = w.y
    World.update(v, 0.05, 0, 0, false)
    assertTrue(v.activeEncounter ~= nil, "Approaching wreck triggers salvage encounter")

    World.resolveEncounter(v, 1) -- Strip boiler (+32 coal)
    assertTrue(v.activeEncounter == nil, "Encounter closes after choice")
    assertTrue(v.ship.coal >= 70, "Salvage adds coal")
    assertTrue(w.salvaged == true, "Wreck marked salvaged")

    World.applyUpgrade(v, "prow")
    assertTrue(v.ship.maxHull == 125, "Ironclad Prow increases max hull")

    -- Arrive at Sector 3 Lighthouse -> Victory
    World.loadSector(v, 3)
    v.ship.trueX = v.sector.lighthouse.x
    v.ship.trueY = v.sector.lighthouse.y
    World.update(v, 0.05, 0, 0, false)
    assertTrue(v.victory == true, "Reaching Sector 3 lighthouse wins expedition")
    assertTrue(World.computeScore(v) > 2000, "Victory score computed cleanly")
end

print("=== 7. Headless Playdate UI & Main Loop Smoke Test ===")
do
    local noop = function() end
    local mockSynth = {
        setADSR = noop, setVolume = noop, playNote = noop,
    }
    local mockFilter = {
        setFrequency = noop, setResonance = noop,
    }
    local mockChannel = {
        addSource = noop, addEffect = noop, setPan = noop,
    }
    local mockMenu = {
        addCheckmarkMenuItem = noop, addMenuItem = noop, addOptionsMenuItem = noop,
    }

    kTextAlignment = { left = 0, center = 1, right = 2 }
    playdate = {
        kButtonA = 1, kButtonB = 2, kButtonUp = 3, kButtonDown = 4, kButtonLeft = 5, kButtonRight = 6,
        graphics = {
            kColorBlack = 0, kColorWhite = 1,
            kDrawModeCopy = 0, kDrawModeFillWhite = 1,
            image = { kDitherTypeBayer4x4 = 1, kDitherTypeDiagonalLine = 2 },
            clear = noop, setColor = noop, setLineWidth = noop,
            drawRect = noop, fillRect = noop, drawRoundRect = noop, fillRoundRect = noop,
            drawCircleAtPoint = noop, fillCircleAtPoint = noop,
            drawLine = noop, drawTriangle = noop, fillTriangle = noop,
            drawPolygon = noop, fillPolygon = noop,
            drawText = noop, drawTextAligned = noop,
            getTextSize = function(s) return #tostring(s) * 7, 14 end,
            setImageDrawMode = noop, setDitherPattern = noop,
            setClipRect = noop, clearClipRect = noop,
        },
        sound = {
            kWaveTriangle = 1, kWaveSawtooth = 2, kWaveSine = 3, kWaveNoise = 4,
            kFilterLowPass = 1, kFilterBandPass = 2,
            synth = { new = function() return mockSynth end },
            channel = { new = function() return mockChannel end },
            twopolefilter = { new = function() return mockFilter end },
        },
        display = {
            setRefreshRate = noop, setOffset = noop, setInverted = noop,
        },
        datastore = {
            read = function() return nil end,
            write = noop,
        },
        timer = { updateTimers = noop },
        getSystemMenu = function() return mockMenu end,
        getSecondsSinceEpoch = function() return 1700000000 end,
        getCurrentTimeMilliseconds = (function()
            local ms = 1000
            return function() ms = ms + 25; return ms end
        end)(),
        startAccelerometer = noop, stopAccelerometer = noop,
        accelerometerIsRunning = function() return false end,
        readAccelerometer = function() return 0, 0, 1 end,
        getCrankChange = function() return 4.0, 4.0 end,
        isCrankDocked = function() return false end,
        buttonJustPressed = function() return false end,
        buttonIsPressed = function() return false end,
    }

    -- Import main.lua and all views to verify zero runtime/draw errors
    import "main"
    assertTrue(type(playdate.update) == "function", "main.lua defines playdate.update")

    -- Smoke-draw every view & overlay directly
    local v = World.newVoyage(1234)
    BridgeView.draw(v)
    SextantView.draw(v, false)
    SextantView.draw(v, true)
    HydrophoneView.draw(v)
    UIGfx.drawBottomRibbon("BRIDGE", "TEST", 1.0)
    UIGfx.drawBottomRibbon("SEXTANT", "", 0)
    OverlayView.drawTitle(2.5, 1800, 1, "DAILY", World.getDailyInfo({ year = 2026, month = 12, day = 5 }), { dailyBestDate = "2026-12-05", dailyBestScore = 2200 })
    OverlayView.drawTitle(2.5, 1800, 1, "ENDLESS", nil, { bestEndlessSector = 5 })
    OverlayView.drawFieldGuide()
    v.activeEncounter = { wreck = v.sector.wrecks[1] }
    OverlayView.drawEncounter(v, 2)
    OverlayView.drawPort(v, World.getAvailableUpgrades(v), 1)
    OverlayView.drawEndScreen(v, true, 1800)
    OverlayView.drawEndScreen(v, false, 1800)

    -- Test Endless Open Sea scaling, repeatable port refits & Daily Fog Chart determinism
    local ev = World.newVoyage(555, { mode = "ENDLESS" })
    World.loadSector(ev, 5)
    assertTrue(ev.sector.cfg.index == 5 and ev.sector.cfg.goalDist > 680, "Endless Sector 5 scales distance cleanly")
    for _, u in ipairs(World.UPGRADES) do ev.upgrades[u.id] = true end
    local refits = World.getAvailableUpgrades(ev)
    assertTrue(#refits == 3 and refits[1].consumable == true, "Endless port fills slots with repeatable refits")
    ev.ship.hull = 40
    World.applyUpgrade(ev, "refit_hull")
    assertTrue(ev.ship.hull == ev.ship.maxHull, "Dry-dock patch restores full hull")

    local dv1 = World.newVoyage(nil, { mode = "DAILY", dateTable = { year = 2026, month = 12, day = 5 } })
    local dv2 = World.newVoyage(nil, { mode = "DAILY", dateTable = { year = 2026, month = 12, day = 5 } })
    assertTrue(dv1.seed == dv2.seed and dv1.dailyInfo.dateStr == "2026-12-05", "Daily Fog Chart deterministic per date")
    assertTrue(dv1.sector.lighthouse.x == dv2.sector.lighthouse.x, "Daily Fog Chart generates identical lighthouse coords")

    -- Run several live update ticks through main loop
    for _ = 1, 5 do
        playdate.update()
    end
    passed = passed + 1
end

print(string.format("\nRESULTS: %d passed, %d failed", passed, failed))
if failed > 0 then
    os.exit(1)
end
