-- GNOMON — Sundial Shadow-Stealth for Panic Playdate
-- Modes: 8-Courtyard Campaign, Endless Shadow Gauntlet, and Daily Sundial

import "CoreLibs/graphics"
import "CoreLibs/timer"

import "shadow_math"
import "levels"
import "game"
import "audio"
import "render"

local gfx <const> = playdate.graphics

-- States: TITLE, GUIDE, PLAYING, CLEAR, FAILED, VICTORY
local state = "TITLE"
local returnState = "TITLE"

local TITLE_MODES = { "CAMPAIGN", "ENDLESS", "DAILY" }
local titleModeIdx = 1

local activeMode = "CAMPAIGN" -- "CAMPAIGN", "ENDLESS", "DAILY"
local levelState = nil
local currentLevelIdx = 1
local endlessFloor = 1
local endlessSeedBase = 1001
local currentDailyDef = nil
local totalRunTime = 0
local animTime = 0
local lastTimeMs = 0

local saveData = {
    unlockedLevel = 1,
    totalClears = 0,
    bestEndless = 0,
    lastDailyDate = "",
    dailyBestTime = 0,
    dailyClears = 0,
    btnSunMode = false, -- Crank-free accessibility toggle: [A] switches D-Pad between Move & Sun
    soundEnabled = true,
}

local sunAimActive = false -- Used when btnSunMode is true

local function refreshDailyCourtyard()
    local dateTbl = playdate.getTime and playdate.getTime() or nil
    currentDailyDef = Levels.buildDailyCourtyard(dateTbl)
end

local function loadSave()
    local d = playdate.datastore.read("gnomon_save")
    if d then
        saveData.unlockedLevel = ShadowMath.clamp(d.unlockedLevel or 1, 1, #Levels.DATA)
        saveData.totalClears = d.totalClears or 0
        saveData.bestEndless = d.bestEndless or 0
        saveData.lastDailyDate = d.lastDailyDate or ""
        saveData.dailyBestTime = d.dailyBestTime or 0
        saveData.dailyClears = d.dailyClears or 0
        if d.btnSunMode ~= nil then saveData.btnSunMode = d.btnSunMode end
        if d.soundEnabled ~= nil then saveData.soundEnabled = d.soundEnabled end
    end
end

local function writeSave()
    playdate.datastore.write(saveData, "gnomon_save")
end

local function startLevel(idx)
    activeMode = "CAMPAIGN"
    currentLevelIdx = ShadowMath.clamp(idx, 1, #Levels.DATA)
    levelState = Game.newLevelState(currentLevelIdx)
    sunAimActive = false
    state = "PLAYING"
end

local function startEndlessFloor(floorIdx, resetSeed)
    activeMode = "ENDLESS"
    endlessFloor = math.max(1, floorIdx or 1)
    if resetSeed then
        endlessSeedBase = playdate.getSecondsSinceEpoch and select(1, playdate.getSecondsSinceEpoch()) or 4099
    end
    local def = Levels.generateProcedural(endlessSeedBase + endlessFloor * 997, endlessFloor, { isDaily = false })
    levelState = Game.newLevelState(def)
    sunAimActive = false
    state = "PLAYING"
end

local function startDaily()
    activeMode = "DAILY"
    refreshDailyCourtyard()
    levelState = Game.newLevelState(currentDailyDef)
    sunAimActive = false
    state = "PLAYING"
end

local function restartActiveCourtyard()
    if activeMode == "ENDLESS" then
        startEndlessFloor(endlessFloor, false)
    elseif activeMode == "DAILY" then
        startDaily()
    else
        startLevel(currentLevelIdx)
    end
end

local function openGuide()
    if state ~= "GUIDE" then
        returnState = state
        state = "GUIDE"
    end
end

-- Playdate System Menu allows max 3 custom items
local function setupSystemMenu()
    local menu = playdate.getSystemMenu()
    local romanOpts = {}
    for i, lv in ipairs(Levels.DATA) do
        romanOpts[i] = lv.roman
    end
    menu:addOptionsMenuItem("Court", romanOpts, romanOpts[saveData.unlockedLevel] or "I", function(choice)
        for i, lv in ipairs(Levels.DATA) do
            if lv.roman == choice then
                startLevel(i)
                break
            end
        end
    end)
    menu:addOptionsMenuItem("Sun", { "Crank", "Btn Toggle" }, saveData.btnSunMode and "Btn Toggle" or "Crank", function(choice)
        saveData.btnSunMode = (choice == "Btn Toggle")
        sunAimActive = false
        writeSave()
    end)
    menu:addMenuItem("Restart", function()
        if levelState then
            restartActiveCourtyard()
        else
            openGuide()
        end
    end)
end

function playdate.crankDocked()
    Audio.playDock(true)
end

function playdate.crankUndocked()
    Audio.playDock(false)
end

local function init()
    playdate.display.setRefreshRate(45)
    Render.initFonts()
    loadSave()
    refreshDailyCourtyard()
    Audio.init()
    Audio.setEnabled(saveData.soundEnabled)
    setupSystemMenu()
    lastTimeMs = playdate.getCurrentTimeMilliseconds()
end

init()

function playdate.update()
    local nowMs = playdate.getCurrentTimeMilliseconds()
    local dt = ShadowMath.clamp((nowMs - lastTimeMs) / 1000.0, 0.001, 0.08)
    lastTimeMs = nowMs
    animTime = animTime + dt

    gfx.clear(gfx.kColorWhite)

    if state == "TITLE" then
        playdate.display.setOffset(0, 0)
        playdate.display.setInverted(false)
        local dStr = currentDailyDef and currentDailyDef.dateStr or "2026-12-05"
        Render.drawTitle(animTime, saveData.unlockedLevel, saveData.totalClears, TITLE_MODES[titleModeIdx], dStr, saveData)
        if playdate.buttonJustPressed(playdate.kButtonRight) then
            titleModeIdx = (titleModeIdx % #TITLE_MODES) + 1
            Audio.playDock(true)
        elseif playdate.buttonJustPressed(playdate.kButtonLeft) then
            titleModeIdx = (titleModeIdx > 1) and (titleModeIdx - 1) or #TITLE_MODES
            Audio.playDock(false)
        elseif playdate.buttonJustPressed(playdate.kButtonA) then
            totalRunTime = 0
            local m = TITLE_MODES[titleModeIdx]
            if m == "ENDLESS" then
                startEndlessFloor(1, true)
            elseif m == "DAILY" then
                startDaily()
            else
                startLevel(saveData.unlockedLevel)
            end
        elseif playdate.buttonJustPressed(playdate.kButtonB) then
            openGuide()
        end

    elseif state == "GUIDE" then
        playdate.display.setOffset(0, 0)
        playdate.display.setInverted(false)
        Render.drawGuide()
        if playdate.buttonJustPressed(playdate.kButtonA) or playdate.buttonJustPressed(playdate.kButtonB) then
            state = returnState
        end

    elseif state == "PLAYING" and levelState then
        local reduceFlash = playdate.getReduceFlashing and playdate.getReduceFlashing() or false
        local crankDelta = playdate.getCrankChange()
        local isDocked = playdate.isCrankDocked()

        -- Read D-pad movement or Crank-Free Sun Rotation
        local mx, my = 0, 0
        if saveData.btnSunMode then
            if playdate.buttonJustPressed(playdate.kButtonA) then
                sunAimActive = not sunAimActive
                Audio.playDock(sunAimActive)
            end
            if sunAimActive then
                if playdate.buttonIsPressed(playdate.kButtonRight) or playdate.buttonIsPressed(playdate.kButtonDown) then
                    crankDelta = crankDelta + 3.4
                    isDocked = false
                elseif playdate.buttonIsPressed(playdate.kButtonLeft) or playdate.buttonIsPressed(playdate.kButtonUp) then
                    crankDelta = crankDelta - 3.4
                    isDocked = false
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
            if playdate.buttonIsPressed(playdate.kButtonA) then
                crankDelta = crankDelta + 3.0
                isDocked = false
            end
        end

        if not isDocked and math.abs(crankDelta) > 0.1 then
            Audio.onCrankMove(crankDelta)
        end

        if playdate.buttonJustPressed(playdate.kButtonB) then
            Game.triggerEclipse(levelState)
        end

        Game.update(levelState, dt, mx, my, crankDelta, isDocked)
        Audio.processEvents(Game.consumeEvents(levelState))

        if (not reduceFlash) and levelState.screenShake > 0.2 then
            local mag = math.floor(levelState.screenShake)
            playdate.display.setOffset(math.random(-mag, mag), math.random(-mag, mag))
        else
            playdate.display.setOffset(0, 0)
        end
        playdate.display.setInverted((not reduceFlash) and levelState.eclipseTimer > 0)

        Render.drawGame(levelState, reduceFlash, saveData.btnSunMode and sunAimActive)

        if levelState.cleared then
            totalRunTime = totalRunTime + levelState.time
            if activeMode == "ENDLESS" then
                if endlessFloor > saveData.bestEndless then
                    saveData.bestEndless = endlessFloor
                end
            elseif activeMode == "DAILY" and levelState.def.dateStr then
                local dStr = levelState.def.dateStr
                if saveData.lastDailyDate ~= dStr then
                    saveData.lastDailyDate = dStr
                    saveData.dailyClears = (saveData.dailyClears or 0) + 1
                    saveData.dailyBestTime = levelState.time
                elseif (saveData.dailyBestTime or 0) == 0 or levelState.time < saveData.dailyBestTime then
                    saveData.dailyBestTime = levelState.time
                end
            else
                if currentLevelIdx >= saveData.unlockedLevel and currentLevelIdx < #Levels.DATA then
                    saveData.unlockedLevel = currentLevelIdx + 1
                end
                if currentLevelIdx == #Levels.DATA then
                    saveData.totalClears = saveData.totalClears + 1
                end
            end
            writeSave()
            state = "CLEAR"
        elseif levelState.failed then
            state = "FAILED"
        end

    elseif state == "CLEAR" and levelState then
        playdate.display.setOffset(0, 0)
        playdate.display.setInverted(false)
        Render.drawGame(levelState)
        Render.drawClear(levelState)
        if playdate.buttonJustPressed(playdate.kButtonA) then
            if activeMode == "ENDLESS" then
                startEndlessFloor(endlessFloor + 1, false)
            elseif activeMode == "DAILY" then
                refreshDailyCourtyard()
                state = "TITLE"
            elseif currentLevelIdx < #Levels.DATA then
                startLevel(currentLevelIdx + 1)
            else
                state = "VICTORY"
            end
        elseif playdate.buttonJustPressed(playdate.kButtonB) then
            restartActiveCourtyard()
        end

    elseif state == "FAILED" and levelState then
        playdate.display.setOffset(0, 0)
        playdate.display.setInverted(false)
        Render.drawGame(levelState)
        Render.drawFailed(levelState)
        if playdate.buttonJustPressed(playdate.kButtonA) then
            restartActiveCourtyard()
        elseif playdate.buttonJustPressed(playdate.kButtonB) then
            refreshDailyCourtyard()
            state = "TITLE"
        end

    elseif state == "VICTORY" then
        playdate.display.setOffset(0, 0)
        playdate.display.setInverted(false)
        Render.drawVictory(totalRunTime)
        if playdate.buttonJustPressed(playdate.kButtonA) then
            startEndlessFloor(1, true)
        elseif playdate.buttonJustPressed(playdate.kButtonB) then
            refreshDailyCourtyard()
            state = "TITLE"
        end
    end

    playdate.timer.updateTimers()
end
