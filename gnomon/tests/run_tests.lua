-- Standalone Lua 5.4 Test Suite for GNOMON
-- Run from gnomon/ via: lua tests/run_tests.lua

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

import "shadow_math"
import "levels"
import "game"

print("=== 1. Extruded Shadow Geometry & Arc Math ===")
do
    -- Arc wrap around North (315..45)
    assertTrue(ShadowMath.angleInArc(0, 315, 45), "0 deg inside 315..45")
    assertTrue(ShadowMath.angleInArc(350, 315, 45), "350 deg inside 315..45")
    assertTrue(ShadowMath.angleInArc(30, 315, 45), "30 deg inside 315..45")
    assertTrue(not ShadowMath.angleInArc(180, 315, 45), "180 deg outside 315..45")

    -- Rect monolith casting shadow West when Sun is East (90 deg)
    local pillar = { kind = "rect", x = 100, y = 100, w = 20, h = 20, height = 60 }
    local sdx, sdy = ShadowMath.shadowDir(90) -- (-1, 0)
    assertTrue(ShadowMath.isPointInCasterShadow(70, 110, pillar, sdx, sdy), "Point West of pillar is shaded when Sun=East")
    assertTrue(not ShadowMath.isPointInCasterShadow(150, 110, pillar, sdx, sdy), "Point East of pillar is sunlit when Sun=East")

    -- All 4 quadrants rect extrusion test
    for _, sunA in ipairs({ 45, 135, 225, 315 }) do
        local dx, dy = ShadowMath.shadowDir(sunA)
        local testX = 110 + dx * 40
        local testY = 110 + dy * 40
        assertTrue(ShadowMath.isPointInCasterShadow(testX, testY, pillar, dx, dy), "Quadrant shadow hit sun=" .. sunA)
    end

    -- Circle column capsule shadow
    local col = { kind = "circle", x = 150, y = 150, r = 12, height = 70 }
    local cdx, cdy = ShadowMath.shadowDir(180) -- shadow casts North (0, -1)
    assertTrue(ShadowMath.isPointInCasterShadow(150, 100, col, cdx, cdy), "Point North of column shaded when Sun=South")
    assertTrue(not ShadowMath.isPointInCasterShadow(150, 190, col, cdx, cdy), "Point South of column sunlit when Sun=South")
end

print("=== 2. All 8 Courtyards Spawn Safety & Invariants ===")
do
    assertTrue(#Levels.DATA == 8, "Exactly 8 handcrafted courtyards")
    for idx = 1, #Levels.DATA do
        local st = Game.newLevelState(idx)
        assertTrue(st.player.inShadow == true, "Courtyard " .. st.def.roman .. " spawn MUST start safely in shadow!")

        -- Ensure spawn isn't embedded inside any solid obstacle
        local solids = Game.getSolidObstacles(st)
        for j = 1, #solids do
            local ob = solids[j]
            local hit
            if ob.kind == "circle" then
                local _, _, h = ShadowMath.resolveCircleCircle(st.player.x, st.player.y, st.player.r, ob.x, ob.y, ob.r)
                hit = h
            else
                local _, _, h = ShadowMath.resolveCircleRect(st.player.x, st.player.y, st.player.r, ob.x, ob.y, ob.w, ob.h)
                hit = h
            end
            assertTrue(not hit, "Courtyard " .. st.def.roman .. " spawn clear of solid obstacle")
        end
    end
end

print("=== 3. Sun Cranking, Sunlight Burn & Shade Recovery ===")
do
    local st = Game.newLevelState(1)
    -- Crank sun 180 degrees so spawn shadow flips away to the East -> spawn is now in blinding sun!
    Game.update(st, 0.05, 0, 0, 180 / 0.85, false)
    assertTrue(st.player.inShadow == false, "Cranking sun away exposes player to sunlight")

    -- Without Moon Shard, Eclipse starts at 0% and cannot fire!
    assertTrue(st.eclipseEnergy == 0, "Eclipse starts empty (Shard-fueled)")
    assertTrue(Game.triggerEclipse(st) == false, "Eclipse cannot fire without Moon Shard")

    local umbraBefore = st.player.umbra
    for _ = 1, 5 do
        Game.update(st, 0.05, 0, 0, 0, false)
    end
    assertTrue(st.player.umbra < umbraBefore - 30, "Blistering sunlight drains Umbra rapidly")

    -- Grant Moon Shard energy -> Lunar Eclipse triggers and makes sunlit courtyard safe!
    st.eclipseEnergy = 100
    local ok = Game.triggerEclipse(st)
    assertTrue(ok == true, "Lunar Eclipse triggers when charged by Moon Shard")
    Game.update(st, 0.1, 0, 0, 0, false)
    assertTrue(st.player.inShadow == true, "Eclipse makes sunlit courtyard safe")

    -- Verify Solar Brazier burns away cast shadows (Court II has center Brazier!)
    local st2 = Game.newLevelState(2)
    local b = st2.braziers[1]
    assertTrue(not Game.isPointInShadow(st2, b.x + 12, b.y, false), "Solar Brazier pierces cast shadow")
    st2.eclipseTimer = 1.0
    assertTrue(Game.isPointInShadow(st2, b.x + 12, b.y, false), "Lunar Eclipse snuffs Solar Brazier")
end

print("=== 4. Solar-Arc Gates, Seals, Sentinels & Level Clear ===")
do
    -- Court IV has a Noon Solar Gate (135..225)
    local st4 = Game.newLevelState(4)
    assertTrue(st4.gates[1].isOpen == false, "Court IV Noon gate starts closed at Sun=90")
    st4.sunAngle = 180
    Game.update(st4, 0.05, 0, 0, 0, false)
    assertTrue(st4.gates[1].isOpen == true, "Court IV Noon gate opens at Sun=180")

    -- Collect all seals in Court I and enter Shrine
    local st1 = Game.newLevelState(1)
    assertTrue(st1.goalOpen == false, "Shrine locked while seals remain")
    for _, sl in ipairs(st1.seals) do
        st1.player.x = sl.x
        st1.player.y = sl.y
        st1.player.umbra = 100
        Game.update(st1, 0.02, 0, 0, 0, false)
    end
    assertTrue(st1.sealsCollected == #st1.seals and st1.goalOpen == true, "Collecting all seals opens Shrine")

    st1.player.x = st1.goal.x
    st1.player.y = st1.goal.y
    Game.update(st1, 0.05, 0, 0, 0, false)
    assertTrue(st1.cleared == true, "Entering open Shrine clears courtyard")

    -- Court III Sentinel shading test
    local st3 = Game.newLevelState(3)
    local sent = st3.sentinels[1]
    -- Place player directly in front of sentinel in daylight -> alert spikes
    st3.sunAngle = 270 -- shadows cast East, keep player sunlit in front of sentinel
    sent.x = 180; sent.y = 120; sent.facing = 180 -- facing South
    st3.player.x = 180; st3.player.y = 160
    Game.update(st3, 0.1, 0, 0, 0, false)
    assertTrue(sent.alert > 0, "Sentinel spots exposed sunlit courier in vision cone")
end

print("=== 5. Headless Playdate Renderer & Main Smoke Test ===")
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
            drawLine = noop, drawPixel = noop, fillTriangle = noop, drawTriangle = noop,
            fillPolygon = noop, drawPolygon = noop, drawText = noop, drawTextAligned = noop,
            setImageDrawMode = noop, setDitherPattern = noop, setClipRect = noop, clearClipRect = noop,
        },
        sound = {
            kWaveTriangle = 1, kWaveSawtooth = 2, kWaveSine = 3, kWaveNoise = 4,
            kFilterLowPass = 1, kFilterHighPass = 2,
            synth = { new = function() return mockObj end },
            channel = { new = function() return mockObj end },
            twopolefilter = { new = function() return mockObj end },
        },
        display = { setRefreshRate = noop, setOffset = noop, setInverted = noop },
        datastore = { read = function() return nil end, write = noop },
        timer = { updateTimers = noop },
        getSystemMenu = function() return mockObj end,
        getCurrentTimeMilliseconds = (function() local ms = 1000 return function() ms = ms + 22; return ms end end)(),
        getCrankChange = function() return 2.0, 2.0 end,
        isCrankDocked = function() return false end,
        buttonJustPressed = function() return false end,
        buttonIsPressed = function() return false end,
    }

    import "main"
    assertTrue(type(playdate.update) == "function", "main.lua defines playdate.update")
    for idx = 1, #Levels.DATA do
        local st = Game.newLevelState(idx)
        Render.drawGame(st)
    end
    -- Test 15 procedural Endless Gauntlet floors & Daily Sundial determinism + spawn shade safety!
    for f = 1, 15 do
        local pDef = Levels.generateProcedural(5000 + f * 997, f, { isDaily = false })
        local pst = Game.newLevelState(pDef)
        assertTrue(pst.player.inShadow == true, "Procedural Endless floor E" .. f .. " spawn starts safely in shadow")
        assertTrue(#pst.seals >= 2, "Procedural Endless floor E" .. f .. " has >= 2 seals")
    end
    local d1 = Levels.buildDailyCourtyard({ year = 2026, month = 12, day = 5 })
    local d2 = Levels.buildDailyCourtyard({ year = 2026, month = 12, day = 5 })
    local d3 = Levels.buildDailyCourtyard({ year = 2026, month = 12, day = 6 })
    assertTrue(d1.isDaily == true and d1.dateStr == "2026-12-05", "Daily Sundial metadata valid")
    assertTrue(d1.spawn.y == d2.spawn.y and d1.goal.y == d2.goal.y, "Daily Sundial deterministic for same date")
    assertTrue(d1.procSeed ~= d3.procSeed, "Different dates generate distinct Daily Sundial seeds")
    local dst = Game.newLevelState(d1)
    assertTrue(dst.player.inShadow == true, "Daily Sundial spawn starts safely in shadow")

    Render.drawTitle(1.5, 2, 0, "ENDLESS", "2026-12-05", { bestEndless = 7 })
    Render.drawTitle(1.5, 2, 0, "DAILY", "2026-12-05", { lastDailyDate = "2026-12-05", dailyBestTime = 24.3, dailyClears = 2 })
    Render.drawGame(dst)
    Render.drawClear(dst)
    Render.drawGuide()
    local st1 = Game.newLevelState(1)
    Render.drawClear(st1)
    Render.drawFailed(st1)
    Render.drawVictory(142.5)
    for _ = 1, 5 do playdate.update() end
    passed = passed + 1
end

print(string.format("\nRESULTS: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
