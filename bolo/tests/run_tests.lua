-- Pure Lua & Headless Playdate Unit Tests for BOLO
local passed, failed = 0, 0

local function assertTrue(cond, msg)
    if cond then
        passed = passed + 1
    else
        failed = failed + 1
        print("FAIL: " .. tostring(msg))
    end
end

local function assertNear(a, b, eps, msg)
    assertTrue(math.abs(a - b) <= (eps or 0.01), string.format("%s (got %.4f, expected %.4f)", msg, a, b))
end

-- Simple Playdate import shim
local imported = {}
function import(mod)
    if imported[mod] then return end
    imported[mod] = true
    if mod == "CoreLibs/graphics" then return end
    local chunk, err = loadfile("Source/" .. mod .. ".lua")
    if not chunk then error("Import failed: " .. tostring(err)) end
    chunk()
end

import "game"

print("=== 1. Centrifugal Physics & Exact Tangent Math ===")
do
    local g = Bolo.new({ seed = 100 })
    Bolo.startRun(g, 100)
    g.tetherAngle = 0
    g.spinVel = 400
    g.lastSpinDir = 1
    local vx, vy, dir = Bolo.getTangentVector(g)
    assertTrue(dir == 1, "CW spin direction +1")
    assertNear(vx, 0, 0.001, "Tangent at 0 deg CW has vx=0")
    assertNear(vy, 1, 0.001, "Tangent at 0 deg CW has vy=+1")

    g.spinVel = -400
    g.lastSpinDir = -1
    local vx2, vy2, dir2 = Bolo.getTangentVector(g)
    assertTrue(dir2 == -1, "CCW spin direction -1")
    assertNear(vx2, 0, 0.001, "Tangent at 0 deg CCW has vx=0")
    assertNear(vy2, -1, 0.001, "Tangent at 0 deg CCW has vy=-1")

    -- Whip crank rapidly and confirm tether stretches + reaches SUPER tier
    local startLen = g.tetherLen
    for _ = 1, 25 do
        Bolo.step(g, 1 / 50, { crankDelta = 10 })
    end
    local ratio, tier = Bolo.getChargeInfo(g)
    assertTrue(g.tetherLen > startLen + 15, "Centrifugal force stretches tether radius")
    assertTrue(tier == 3 and ratio >= 0.80, "Fast cranking reaches SUPER charge tier")
end

print("=== 2. Catch, Tangent Slingshot, Armor Break & Parry ===")
do
    local g = Bolo.new({ seed = 200 })
    Bolo.startRun(g, 200)
    g.orbs = { { x = g.tipX + 4, y = g.tipY, vx = 0, vy = 0, r = 6, pulse = 0 } }

    -- Hold B to snag nearby plasma orb
    Bolo.step(g, 1 / 50, { holdCatch = true })
    assertTrue(g.latched ~= nil and g.latched.kind == "orb", "Holding B catches nearby plasma orb")
    assertTrue(#g.orbs == 0, "Caught orb removed from arena")

    -- Release B to fire along tangent
    Bolo.step(g, 1 / 50, { holdCatch = false })
    assertTrue(g.latched == nil, "Releasing B detaches payload")
    assertTrue(#g.shots == 1, "Releasing B spawns slingshot shot")

    -- Armor bounce vs Charged armor break
    g.shots = { { x = 100, y = 100, vx = 300, vy = 0, r = 6, dmg = 1, pierce = 1, armorBreak = false, tier = 1, life = 1, hitIds = {} } }
    g.enemies = { { kind = "cruiser", x = 110, y = 100, vx = 0, vy = 0, r = 11, hp = 2, maxHp = 2, armored = true, speed = 0, angle = 0, hitFlash = 0, points = 250 } }
    Bolo.step(g, 1 / 50, {})
    assertTrue(#g.enemies == 1 and g.enemies[1].hp == 2, "Uncharged shot bounces off armored Cruiser")

    g.shots = { { x = 100, y = 100, vx = 350, vy = 0, r = 7, dmg = 2, pierce = 3, armorBreak = true, tier = 2, life = 1, hitIds = {} } }
    Bolo.step(g, 1 / 50, {})
    assertTrue(#g.enemies == 0, "Charged slingshot shatters armored Cruiser")

    -- Reverse-crank Yo-Yo Parry reflects nearby enemy bolt
    g.bolts = { { x = g.px + 25, y = g.py, vx = -90, vy = 0, r = 4, life = 3 } }
    g.shots = {}
    g.parryCooldown = 0
    -- Spin forward then reverse sharply
    for _ = 1, 8 do
        Bolo.step(g, 1 / 50, { crankDelta = 6 })
    end
    Bolo.step(g, 1 / 50, { crankDelta = -18 })
    assertTrue(g.parryTimer > 0, "Reverse-crank triggers Yo-Yo Parry shockwave")
    assertTrue(#g.bolts == 0 and #g.shots == 1, "Parry reflects enemy bolt into friendly charged shot")
end

print("=== 3. Reactor Core Boss, Auto-Spin & ReduceFlashing ===")
do
    local g = Bolo.new({ seed = 300, spinMode = "auto", reduceFlashing = true })
    Bolo.startRun(g, 300)
    Bolo.setupWave(g, 3)
    assertTrue(g.boss ~= nil, "Wave 3 spawns Reactor Core Boss")

    -- Test crank-free Auto-Spin charging while holding B
    g.latched = { kind = "orb" }
    for _ = 1, 50 do
        Bolo.step(g, 1 / 50, { holdCatch = true, crankDelta = 0 })
    end
    local _, autoTier = Bolo.getChargeInfo(g)
    assertTrue(autoTier >= 2, "Crank-free Auto spin charges payload to CHARGED/SUPER")

    -- Shoot through shield gap (shieldAngle=0 => arcs at 0,120,240; gap at 60 deg)
    g.boss.shieldAngle = 0
    g.boss.hp = 2
    g.hull = 2
    local gapRad = math.rad(60)
    g.shots = { {
        x = g.boss.x + math.cos(gapRad) * 26,
        y = g.boss.y + math.sin(gapRad) * 26,
        vx = -math.cos(gapRad) * 320,
        vy = -math.sin(gapRad) * 320,
        r = 8, dmg = 3, pierce = 99, armorBreak = true, tier = 3, life = 1, hitIds = {},
    } }
    Bolo.step(g, 1 / 50, {})
    assertTrue(g.boss == nil, "Payload through shield gap destroys Reactor Core Boss")
    assertTrue(g.hull == 3, "Defeating Boss restores +1 hull")
    assertTrue(g.invertFlash == 0 and g.shakeTimer == 0, "reduceFlashing suppresses invertFlash and screen shake")
end

print("=== 3b. Daily Reactor Challenge Determinism & Modifiers ===")
do
    local d1 = Bolo.getDailyInfo({ year = 2026, month = 12, day = 5 })
    local d2 = Bolo.getDailyInfo({ year = 2026, month = 12, day = 5 })
    local d3 = Bolo.getDailyInfo({ year = 2026, month = 12, day = 6 })
    assertTrue(d1.seed == d2.seed and d1.dateStr == "2026-12-05", "Same calendar date produces identical daily seed")
    assertTrue(d1.seed ~= d3.seed, "Different calendar dates produce distinct daily seeds")

    -- Test BOSS RUSH daily modifier (seed % 5 == 2 -> index 3 = boss_rush)
    local gRush = Bolo.new({ dateTable = { year = 2026, month = 12, day = 2 } })
    Bolo.startRun(gRush, nil, true, { year = 2026, month = 12, day = 2 })
    assertTrue(gRush.isDaily == true and gRush.dailyMod.id == "boss_rush", "Daily mod deterministic (BOSS RUSH)")
    Bolo.setupWave(gRush, 2)
    assertTrue(gRush.boss ~= nil, "BOSS RUSH spawns Reactor Core Boss on Wave 2")

    -- Test GLASS HULL daily modifier (seed % 5 == 3 -> index 4 = glass)
    local gGlass = Bolo.new({ dateTable = { year = 2026, month = 12, day = 3 } })
    Bolo.startRun(gGlass, nil, true, { year = 2026, month = 12, day = 3 })
    assertTrue(gGlass.dailyMod.id == "glass" and gGlass.maxHull == 2 and gGlass.hull == 2, "GLASS HULL sets 2 max hull")
    Bolo.addScore(gGlass, 100)
    assertTrue(gGlass.score == 150 and gGlass.dailyBestScore == 150, "GLASS HULL grants +50% daily score boost")
end

print("=== 4. Headless Playdate Renderer, Audio & Main Smoke Test ===")
do
    local menuCount = 0
    local noop = function() end
    local mockFont = { drawText = noop }
    local mockSynth = { setADSR = noop, setVolume = noop, playNote = noop }
    playdate = {
        kButtonA = 1, kButtonB = 2, kButtonUp = 3, kButtonDown = 4, kButtonLeft = 5, kButtonRight = 6,
        display = { setRefreshRate = noop, setInverted = noop },
        getCurrentTimeMilliseconds = function() return 1000 end,
        getSecondsSinceEpoch = function() return 4219, 0 end,
        getReduceFlashing = function() return false end,
        getCrankChange = function() return 4 end,
        buttonJustPressed = function() return false end,
        buttonIsPressed = function() return false end,
        datastore = { read = function() return {} end, write = noop },
        getSystemMenu = function()
            return {
                removeAllMenuItems = function() menuCount = 0 end,
                addMenuItem = function() menuCount = menuCount + 1 end,
                addCheckmarkMenuItem = function() menuCount = menuCount + 1 end,
                addOptionsMenuItem = function() menuCount = menuCount + 1 end,
            }
        end,
        sound = {
            kWaveTriangle = 1, kWaveSawtooth = 2, kWaveSine = 3, kWaveNoise = 4,
            synth = { new = function() return mockSynth end },
        },
        graphics = {
            kColorWhite = 0, kColorBlack = 1,
            kDrawModeCopy = 0, kDrawModeFillWhite = 1,
            image = { kDitherTypeBayer4x4 = 1, kDitherTypeBayer8x8 = 2 },
            font = { new = function() return mockFont end },
            setFont = noop, clear = noop, setColor = noop, setLineWidth = noop,
            setDitherPattern = noop, setImageDrawMode = noop,
            setDrawOffset = noop, setClipRect = noop, clearClipRect = noop,
            drawRect = noop, fillRect = noop, drawLine = noop, drawPixel = noop,
            drawCircleAtPoint = noop, fillCircleAtPoint = noop,
            drawPolygon = noop, fillPolygon = noop, fillTriangle = noop,
            drawText = noop, getTextSize = function(t) return #tostring(t) * 8, 14 end,
        },
    }

    imported = {}
    import "main"
    assertTrue(menuCount <= 3 and menuCount >= 1, "System menu item count within Playdate 3-item cap (" .. menuCount .. ")")

    -- Render all modes cleanly
    local g = Bolo.new({ seed = 400 })
    Render.init()
    Render.draw(g) -- TITLE
    g.mode = "MANUAL"; g.manualScroll = 40; Render.draw(g)
    Bolo.startRun(g, 400)
    Bolo.setupWave(g, 3) -- Boss wave
    g.latched = { kind = "orb" }; g.spinVel = 500
    Render.draw(g)
    g.mode = "GAMEOVER"; Render.draw(g)
    playdate.update()
    assertTrue(true, "All modes rendered without runtime error")
end

print(string.format("\nRESULTS: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
