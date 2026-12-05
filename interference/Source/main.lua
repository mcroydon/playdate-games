-- INTERFERENCE — 1-Bit Optical Cryptography & Moire Detective for Panic Playdate
-- 15 Cases across 3 Investigation Lines (Harbor Ring, Ministry Mole, Astral Cipher)

import "CoreLibs/graphics"
import "CoreLibs/timer"

import "cases"
import "game"
import "audio"
import "optical"

local gfx <const> = playdate.graphics

-- States: TITLE, DOSSIER, MANUAL, DECODE, VERDICT, CLOSED
local state = "TITLE"
local returnState = "TITLE"

local caseState = nil
local currentCaseIdx = 1
local dailyCaseDef = nil
local dossierLineIdx = 1 -- 1..3 Investigation Lines, 4 = DAILY INTERCEPT
local dossierSlotIdx = 1
local verdictCursor = 1
local wrongTimer = 0
local manualScrollY = 0
local animTime = 0
local lastTimeMs = 0
local btnRotateActive = false

local saveData = {
    solvedMap = {},   -- { ["A-1"] = true, ... }
    lastLineIdx = 1,
    lastSlotIdx = 1,
    lastDailyDate = "",
    dailySolvedCount = 0,
    btnInput = false, -- Crank-free accessibility toggle: [A] toggles D-Pad Slide vs Rotate
    soundEnabled = true,
}

local function refreshDailyCase()
    local dateTbl = playdate.getTime and playdate.getTime() or nil
    dailyCaseDef = Cases.buildDailyCase(dateTbl)
end

local function loadSave()
    local d = playdate.datastore.read("interference_save")
    if d then
        if type(d.solvedMap) == "table" then
            saveData.solvedMap = d.solvedMap
        elseif d.solvedCount and d.solvedCount > 0 then
            -- Migrate legacy v1.0.0 linear progress cleanly into Line A
            for i = 1, math.min(d.solvedCount, 5) do
                saveData.solvedMap[Cases.DATA[i].id] = true
            end
        end
        saveData.lastLineIdx = Game.clamp(d.lastLineIdx or 1, 1, 4)
        saveData.lastSlotIdx = Game.clamp(d.lastSlotIdx or 1, 1, 5)
        saveData.lastDailyDate = d.lastDailyDate or ""
        saveData.dailySolvedCount = d.dailySolvedCount or 0
        if d.btnInput ~= nil then saveData.btnInput = d.btnInput end
        if d.soundEnabled ~= nil then saveData.soundEnabled = d.soundEnabled end
    end
    dossierLineIdx = saveData.lastLineIdx
    dossierSlotIdx = saveData.lastSlotIdx
end

local function writeSave()
    saveData.lastLineIdx = dossierLineIdx
    saveData.lastSlotIdx = dossierSlotIdx
    playdate.datastore.write(saveData, "interference_save")
end

local function pickDefaultSlotForLine(lineIdx)
    local line = Cases.getLine(lineIdx)
    for s = 1, #line.caseIndices do
        local def = Cases.DATA[line.caseIndices[s]]
        if Cases.isCaseUnlocked(def, saveData.solvedMap) and not saveData.solvedMap[def.id] then
            return s
        end
    end
    return 1
end

local function openDossier(lineIdx)
    refreshDailyCase()
    if lineIdx then
        dossierLineIdx = Game.clamp(lineIdx, 1, 4)
        if dossierLineIdx <= 3 then
            dossierSlotIdx = pickDefaultSlotForLine(dossierLineIdx)
        end
    end
    state = "DOSSIER"
end

local function startDailyCase()
    refreshDailyCase()
    currentCaseIdx = 0
    caseState = Game.newCaseState(dailyCaseDef)
    dossierLineIdx = 4
    verdictCursor = 1
    wrongTimer = 0
    btnRotateActive = false
    Optical.bakedKey = nil
    state = "DECODE"
end

local function startCase(idx)
    currentCaseIdx = Game.clamp(idx, 1, #Cases.DATA)
    caseState = Game.newCaseState(currentCaseIdx)
    dossierLineIdx = caseState.def.lineIdx
    dossierSlotIdx = caseState.def.slotIdx
    verdictCursor = 1
    wrongTimer = 0
    btnRotateActive = false
    Optical.bakedKey = nil
    state = "DECODE"
end

local function openManual()
    if state ~= "MANUAL" then
        returnState = state
        manualScrollY = 0
        state = "MANUAL"
    end
end

-- Max 3 Playdate System Menu items
local function setupSystemMenu()
    local menu = playdate.getSystemMenu()
    menu:addMenuItem("Dossiers", function()
        openDossier(dossierLineIdx)
    end)
    menu:addOptionsMenuItem("Input", { "Crank", "Buttons" }, saveData.btnInput and "Buttons" or "Crank", function(choice)
        saveData.btnInput = (choice == "Buttons")
        btnRotateActive = false
        writeSave()
    end)
    menu:addMenuItem("Manual", function()
        openManual()
    end)
end

local function init()
    playdate.display.setRefreshRate(40)
    Optical.initFonts()
    loadSave()
    refreshDailyCase()
    Audio.init()
    Audio.setEnabled(saveData.soundEnabled)
    setupSystemMenu()
    lastTimeMs = playdate.getCurrentTimeMilliseconds()
end

init()

function playdate.update()
    local nowMs = playdate.getCurrentTimeMilliseconds()
    local dt = Game.clamp((nowMs - lastTimeMs) / 1000.0, 0.001, 0.08)
    lastTimeMs = nowMs
    animTime = animTime + dt

    local reduceFlash = playdate.getReduceFlashing and playdate.getReduceFlashing() or false
    local crankDelta = playdate.getCrankChange()
    local isDocked = playdate.isCrankDocked()

    gfx.clear(gfx.kColorWhite)
    playdate.display.setInverted(false)
    playdate.display.setOffset(0, 0)

    if state == "TITLE" then
        Optical.drawTitle(reduceFlash and 0 or animTime, Cases.countSolvedTotal(saveData.solvedMap))
        if playdate.buttonJustPressed(playdate.kButtonA) then
            openDossier(dossierLineIdx)
            Audio.playCursor()
        elseif playdate.buttonJustPressed(playdate.kButtonB) then
            openManual()
        end

    elseif state == "DOSSIER" then
        if playdate.buttonJustPressed(playdate.kButtonRight) then
            dossierLineIdx = (dossierLineIdx < 4) and (dossierLineIdx + 1) or 1
            if dossierLineIdx <= 3 then dossierSlotIdx = pickDefaultSlotForLine(dossierLineIdx) end
            Audio.playCursor()
        elseif playdate.buttonJustPressed(playdate.kButtonLeft) then
            dossierLineIdx = (dossierLineIdx > 1) and (dossierLineIdx - 1) or 4
            if dossierLineIdx <= 3 then dossierSlotIdx = pickDefaultSlotForLine(dossierLineIdx) end
            Audio.playCursor()
        elseif dossierLineIdx <= 3 and playdate.buttonJustPressed(playdate.kButtonDown) then
            local line = Cases.getLine(dossierLineIdx)
            dossierSlotIdx = (dossierSlotIdx < #line.caseIndices) and (dossierSlotIdx + 1) or 1
            Audio.playCursor()
        elseif dossierLineIdx <= 3 and playdate.buttonJustPressed(playdate.kButtonUp) then
            local line = Cases.getLine(dossierLineIdx)
            dossierSlotIdx = (dossierSlotIdx > 1) and (dossierSlotIdx - 1) or #line.caseIndices
            Audio.playCursor()
        elseif playdate.buttonJustPressed(playdate.kButtonA) then
            if dossierLineIdx == 4 then
                writeSave()
                Audio.playCursor()
                startDailyCase()
            else
                local line = Cases.getLine(dossierLineIdx)
                local cIdx = line.caseIndices[dossierSlotIdx]
                local def = Cases.DATA[cIdx]
                if Cases.isCaseUnlocked(def, saveData.solvedMap) then
                    writeSave()
                    Audio.playCursor()
                    startCase(cIdx)
                else
                    Audio.processEvents({ { type = "clamp_miss" } })
                end
            end
        elseif playdate.buttonJustPressed(playdate.kButtonB) then
            state = "TITLE"
        end
        Optical.drawDossier(dossierLineIdx, dossierSlotIdx, saveData.solvedMap, dailyCaseDef, saveData)

    elseif state == "MANUAL" then
        local maxS = Optical.getManualMaxScroll()
        if playdate.buttonIsPressed(playdate.kButtonDown) then
            manualScrollY = Game.clamp(manualScrollY + 175 * dt, 0, maxS)
        elseif playdate.buttonIsPressed(playdate.kButtonUp) then
            manualScrollY = Game.clamp(manualScrollY - 175 * dt, 0, maxS)
        end
        if not isDocked and math.abs(crankDelta) > 0.1 then
            manualScrollY = Game.clamp(manualScrollY + crankDelta * 0.9, 0, maxS)
        end
        Optical.drawManual(manualScrollY)
        if playdate.buttonJustPressed(playdate.kButtonA) or playdate.buttonJustPressed(playdate.kButtonB) then
            state = returnState
        end

    elseif state == "DECODE" and caseState then
        local mx, my = 0, 0
        local effCrank = crankDelta
        local effDocked = isDocked

        if saveData.btnInput then
            if playdate.buttonJustPressed(playdate.kButtonA) then
                btnRotateActive = not btnRotateActive
                Audio.playCursor()
            end
            if btnRotateActive then
                if playdate.buttonIsPressed(playdate.kButtonRight) or playdate.buttonIsPressed(playdate.kButtonDown) then
                    effCrank = effCrank + 2.8
                    effDocked = false
                elseif playdate.buttonIsPressed(playdate.kButtonLeft) or playdate.buttonIsPressed(playdate.kButtonUp) then
                    effCrank = effCrank - 2.8
                    effDocked = false
                end
            else
                if playdate.buttonIsPressed(playdate.kButtonLeft) then mx = mx - 1 end
                if playdate.buttonIsPressed(playdate.kButtonRight) then mx = mx + 1 end
                if playdate.buttonIsPressed(playdate.kButtonUp) then my = my - 1 end
                if playdate.buttonIsPressed(playdate.kButtonDown) then my = my + 1 end
            end
        else
            if playdate.buttonIsPressed(playdate.kButtonLeft) then mx = mx - 1 end
            if playdate.buttonIsPressed(playdate.kButtonRight) then mx = mx + 1 end
            if playdate.buttonIsPressed(playdate.kButtonUp) then my = my - 1 end
            if playdate.buttonIsPressed(playdate.kButtonDown) then my = my + 1 end
        end

        Game.update(caseState, dt, mx, my, effCrank, effDocked)

        -- Clamp plate via [B]
        if playdate.buttonJustPressed(playdate.kButtonB) then
            Game.clampPlate(caseState)
        end

        Audio.processEvents(Game.consumeEvents(caseState))
        Optical.drawBench(caseState, reduceFlash, saveData.btnInput and btnRotateActive)

        if caseState.verdictReady then
            verdictCursor = 1
            state = "VERDICT"
        end

    elseif state == "VERDICT" and caseState then
        if wrongTimer > 0 then wrongTimer = math.max(0, wrongTimer - dt) end
        Optical.drawVerdict(caseState, verdictCursor, wrongTimer > 0)

        if playdate.buttonJustPressed(playdate.kButtonUp) then
            verdictCursor = (verdictCursor > 1) and (verdictCursor - 1) or #caseState.def.choices
            Audio.playCursor()
        elseif playdate.buttonJustPressed(playdate.kButtonDown) then
            verdictCursor = (verdictCursor < #caseState.def.choices) and (verdictCursor + 1) or 1
            Audio.playCursor()
        elseif playdate.buttonJustPressed(playdate.kButtonA) then
            local ok = Game.submitVerdict(caseState, verdictCursor)
            Audio.processEvents(Game.consumeEvents(caseState))
            if ok then
                if caseState.def.isDaily then
                    if saveData.lastDailyDate ~= caseState.def.dateStr then
                        saveData.lastDailyDate = caseState.def.dateStr
                        saveData.dailySolvedCount = (saveData.dailySolvedCount or 0) + 1
                    end
                else
                    saveData.solvedMap[caseState.def.id] = true
                end
                writeSave()
                state = "CLOSED"
            else
                wrongTimer = 1.6
            end
        end

    elseif state == "CLOSED" and caseState then
        local nextIdx = (not caseState.def.isDaily) and Cases.getNextCaseInLine(currentCaseIdx) or nil
        local allSolved = (Cases.countSolvedTotal(saveData.solvedMap) >= #Cases.DATA)
        Optical.drawCaseClosed(caseState, nextIdx, allSolved)
        if playdate.buttonJustPressed(playdate.kButtonA) then
            if nextIdx then
                startCase(nextIdx)
            else
                openDossier(dossierLineIdx)
            end
        elseif playdate.buttonJustPressed(playdate.kButtonB) then
            if nextIdx then
                openDossier(dossierLineIdx)
            else
                state = "TITLE"
            end
        end
    end

    playdate.timer.updateTimers()
end
