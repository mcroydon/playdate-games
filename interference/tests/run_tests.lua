-- Standalone Lua 5.4 Test Suite for INTERFERENCE (15 Cases across 3 Investigation Lines)

local passed, failed = 0, 0
local function assertTrue(cond, msg)
    if cond then passed = passed + 1
    else failed = failed + 1; print("FAIL: " .. tostring(msg)) end
end

local loaded = {}
function import(modName)
    if loaded[modName] then return end
    loaded[modName] = true
    if modName:sub(1, 9) == "CoreLibs/" then return end
    local chunk, err = loadfile("Source/" .. modName .. ".lua")
    if not chunk then error("Import failed: " .. tostring(err)) end
    chunk()
end

import "cases"
import "game"

print("=== 1. All 15 Cases & 3 Investigation Lines Invariants ===")
do
    assertTrue(#Cases.LINES == 3, "Exactly 3 Investigation Lines")
    assertTrue(#Cases.DATA == 15, "Exactly 15 handcrafted espionage cases")
    for lIdx, line in ipairs(Cases.LINES) do
        assertTrue(#line.caseIndices == 5, "Line " .. line.id .. " has 5 cases")
    end

    for idx = 1, #Cases.DATA do
        local st = Game.newCaseState(idx)
        local def = st.def
        assertTrue(#def.layers >= 2, "Case " .. def.id .. " has >= 2 optical layers")
        assertTrue(st.inLockZone == false, "Case " .. def.id .. " starts scrambled")
        assertTrue(def.answerIdx >= 1 and def.answerIdx <= #def.choices, "Case " .. def.id .. " valid answerIdx")
        assertTrue(#def.question <= 32, "Case " .. def.id .. " question fits single bold line (" .. #def.question .. ")")
        for _, ly in ipairs(def.layers) do
            assertTrue(Cases.GLYPHS[ly.glyph] ~= nil, "Case " .. def.id .. " glyph exists: " .. tostring(ly.glyph))
            assertTrue(#ly.clueText <= 10, "Case " .. def.id .. " clueText fits optical plate: " .. ly.clueText)
        end
    end
end

print("=== 2. Independent Investigation Line Unlocking ===")
do
    local solved = {}
    -- Case 1 of ALL 3 lines unlocked immediately!
    assertTrue(Cases.isCaseUnlocked(Cases.DATA[1], solved) == true, "Line A Case 1 unlocked from start")
    assertTrue(Cases.isCaseUnlocked(Cases.DATA[6], solved) == true, "Line B Case 1 unlocked from start")
    assertTrue(Cases.isCaseUnlocked(Cases.DATA[11], solved) == true, "Line C Case 1 unlocked from start")
    assertTrue(Cases.isCaseUnlocked(Cases.DATA[7], solved) == false, "Line B Case 2 locked until B-1 solved")

    -- Solving B-1 unlocks B-2 without requiring Line A
    solved["B-1"] = true
    assertTrue(Cases.isCaseUnlocked(Cases.DATA[7], solved) == true, "Solving B-1 unlocks B-2")
    assertTrue(Cases.isCaseUnlocked(Cases.DATA[2], solved) == false, "A-2 still locked")
    assertTrue(Cases.countSolvedInLine(2, solved) == 1, "Line B solved count = 1")
    assertTrue(Cases.countSolvedTotal(solved) == 1, "Total solved count = 1")
    assertTrue(Cases.getNextCaseInLine(5) == nil, "Line A Case 5 ends line cleanly")
    assertTrue(Cases.getNextCaseInLine(11) == 12, "Line C Case 1 advances to Case 12 (C-2)")
end

print("=== 3. Plate Alignment, Clamping & Verdict Flow ===")
do
    local st = Game.newCaseState(11) -- Astral Cipher C-1
    assertTrue(Game.clampPlate(st) == false, "Rejects clamping when out of focus")

    local ly1 = st.def.layers[1]
    st.plateX, st.plateY, st.plateAngle = ly1.targetX, ly1.targetY, ly1.targetAngle
    Game.recomputeResonance(st)
    assertTrue(st.inLockZone == true and st.resonance >= 0.99, "C-1 Layer 1 locks cleanly at target")
    assertTrue(Game.clampPlate(st) == true, "Clamping Layer 1 advances to Layer 2")
    assertTrue(st.layerIdx == 2 and #st.clampedClues == 1, "Clue 1 archived")

    local ly2 = st.def.layers[2]
    st.plateX, st.plateY, st.plateAngle = ly2.targetX, ly2.targetY, ly2.targetAngle
    Game.recomputeResonance(st)
    assertTrue(Game.clampPlate(st) == true, "Clamping final layer opens verdict")
    assertTrue(st.verdictReady == true, "Verdict ready after all plates clamped")

    local wrongChoice = (st.def.answerIdx == 1) and 2 or 1
    assertTrue(Game.submitVerdict(st, wrongChoice) == false and st.wrongGuesses == 1, "Wrong verdict tracked")
    assertTrue(Game.submitVerdict(st, st.def.answerIdx) == true and st.solved == true, "Correct verdict closes case")

    -- Verify tightened optical tolerances & Vernier fine-tuning near focus
    local stV = Game.newCaseState(1) -- A-1 Plate A (XOR, tolPos = 2.2)
    local lyA = stV.def.layers[1]
    stV.plateX = lyA.targetX + 3.2
    stV.plateY = lyA.targetY
    Game.recomputeResonance(stV)
    assertTrue(stV.inLockZone == false, "3.2px off does NOT prematurely lock")

    -- Compare slide speed far from focus vs near focus (Vernier fine-tuning!)
    local stFar = Game.newCaseState(1)
    local xFar0 = stFar.plateX
    Game.update(stFar, 0.1, 1, 0, 0, false)
    local deltaFar = math.abs(stFar.plateX - xFar0)

    local xNear0 = stV.plateX
    Game.update(stV, 0.1, -1, 0, 0, false)
    local deltaNear = math.abs(stV.plateX - xNear0)
    assertTrue(deltaNear < deltaFar * 0.65, "Vernier fine-tuning slows slide speed near focus")
end

print("=== 3b. Daily Intercept Determinism & Full 3-Plate Solve ===")
do
    local d1 = Cases.buildDailyCase({ year = 2026, month = 12, day = 5 })
    local d2 = Cases.buildDailyCase({ year = 2026, month = 12, day = 5 })
    local d3 = Cases.buildDailyCase({ year = 2026, month = 12, day = 6 })
    assertTrue(d1.isDaily == true and d1.dateStr == "2026-12-05", "Daily case metadata valid")
    assertTrue(d1.dailySeed == d2.dailySeed and d1.question == d2.question and d1.answerIdx == d2.answerIdx, "Same calendar date produces identical daily cipher")
    assertTrue(d1.dailySeed ~= d3.dailySeed, "Different dates produce distinct daily seeds")
    assertTrue(#d1.layers == 3 and #d1.question <= 32, "Daily case has 3 optical layers & crisp question length")

    local st = Game.newCaseState(d1)
    assertTrue(st.inLockZone == false, "Daily case starts scrambled")
    for k = 1, 3 do
        local ly = st.def.layers[k]
        st.plateX, st.plateY, st.plateAngle = ly.targetX, ly.targetY, ly.targetAngle
        Game.recomputeResonance(st)
        assertTrue(Game.clampPlate(st) == true, "Daily plate " .. k .. " clamps cleanly")
    end
    assertTrue(st.verdictReady == true, "Daily verdict opens after 3 plates")
    assertTrue(Game.submitVerdict(st, st.def.answerIdx) == true, "Daily verdict solves cleanly")
end

print("=== 4. Headless Playdate Renderer, Case Cabinet & Main Smoke Test ===")
do
    local menuCount = 0
    local noop = function() end
    local mockObj = setmetatable({}, { __index = function() return noop end })
    kTextAlignment = { left = 0, center = 1, right = 2 }
    playdate = {
        kButtonA = 1, kButtonB = 2, kButtonUp = 3, kButtonDown = 4, kButtonLeft = 5, kButtonRight = 6,
        graphics = {
            kColorBlack = 0, kColorWhite = 1,
            kDrawModeCopy = 0, kDrawModeFillWhite = 1, kDrawModeXOR = 2,
            image = { new = function() return mockObj end },
            font = { new = function() return mockObj end },
            setFont = noop, clear = noop, setColor = noop, setLineWidth = noop,
            drawRect = noop, fillRect = noop, drawCircleAtPoint = noop, drawLine = noop,
            drawText = noop, drawTextAligned = noop, setImageDrawMode = noop,
            setClipRect = noop, clearClipRect = noop, pushContext = noop, popContext = noop,
        },
        sound = {
            kWaveTriangle = 1, kWaveSine = 2, kWaveNoise = 3,
            synth = { new = function() return mockObj end },
        },
        display = { setRefreshRate = noop, setOffset = noop, setInverted = noop },
        datastore = { read = function() return nil end, write = noop },
        timer = { updateTimers = noop },
        getSystemMenu = function()
            return {
                addMenuItem = function() menuCount = menuCount + 1 end,
                addOptionsMenuItem = function() menuCount = menuCount + 1 end,
                addCheckmarkMenuItem = function() menuCount = menuCount + 1 end,
            }
        end,
        getReduceFlashing = function() return false end,
        getCurrentTimeMilliseconds = (function() local ms = 1000 return function() ms = ms + 25; return ms end end)(),
        getCrankChange = function() return 0, 0 end,
        isCrankDocked = function() return false end,
        buttonJustPressed = function() return false end,
        buttonIsPressed = function() return false end,
    }

    import "main"
    assertTrue(type(playdate.update) == "function", "main.lua defines playdate.update")
    assertTrue(menuCount <= 3 and menuCount >= 1, "System menu stays within 3-item cap (" .. menuCount .. ")")

    local solved = { ["A-1"] = true, ["A-2"] = true, ["C-1"] = true }
    local dc = Cases.buildDailyCase({ year = 2026, month = 12, day = 5 })
    Optical.drawTitle(1.0, 3)
    Optical.drawDossier(1, 3, solved, dc, { lastDailyDate = "", dailySolvedCount = 0 })
    Optical.drawDossier(4, 1, solved, dc, { lastDailyDate = "2026-12-05", dailySolvedCount = 2 })
    Optical.drawManual(40)
    local st = Game.newCaseState(dc)
    Optical.drawBench(st, false, false)
    st.clampedClues = { "PIER 07", "CODE 819", "SAT-14" }
    Optical.drawVerdict(st, 2, false)
    Optical.drawCaseClosed(st, nil, false)
    for _ = 1, 5 do playdate.update() end
    passed = passed + 1
end

print(string.format("\nRESULTS: %d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
