-- BROADSHEET — Clandestine 1-Bit Letterpress Sim for Panic Playdate

import "CoreLibs/graphics"
import "CoreLibs/timer"

import "catalog"
import "game"
import "audio"
import "ui_gfx"
import "views/typeset"
import "views/press"
import "views/overlays"

local gfx <const> = playdate.graphics

-- States: TITLE, GUIDE, TYPESET, PRESS, SHOP, GAMEOVER, VICTORY
local state = "TITLE"
local returnState = "TITLE"

local run = nil
local shopCursor = 1
local animTime = 0
local lastTimeMs = 0
local preNightSuspicion = 0
local preNightCoins = 25
local titleEndlessSelected = false

local saveData = {
    bestReaders = 0,
    bestEndlessNight = 0,
    wins = 0,
    soundEnabled = true,
}

local function loadSave()
    local d = playdate.datastore.read("broadsheet_save")
    if d then
        saveData.bestReaders = d.bestReaders or 0
        saveData.bestEndlessNight = d.bestEndlessNight or 0
        saveData.wins = d.wins or 0
        if d.soundEnabled ~= nil then saveData.soundEnabled = d.soundEnabled end
    end
end

local function writeSave()
    playdate.datastore.write(saveData, "broadsheet_save")
end

local function beginNewRun(endlessMode)
    math.randomseed(playdate.getSecondsSinceEpoch())
    run = Game.newRun(nil, endlessMode)
    preNightSuspicion = 0
    preNightCoins = run.coins
    TypesetView.reset()
    shopCursor = 1
    state = "TYPESET"
end

local function continueIntoEndless()
    preNightSuspicion = math.max(0, run.suspicion - 15)
    preNightCoins = run.coins
    Game.enterEndless(run)
    TypesetView.reset()
    shopCursor = 1
    state = "TYPESET"
end

local function beginNextNight(nightIdx)
    preNightSuspicion = run.suspicion
    preNightCoins = run.coins
    Game.startNight(run, nightIdx)
    TypesetView.reset()
    shopCursor = 1
    state = "TYPESET"
end

local function retryCurrentNight()
    run.suspicion = math.min(75, preNightSuspicion)
    run.coins = preNightCoins
    run.gameOverReason = nil
    run.victory = false
    Game.startNight(run, run.nightIdx)
    TypesetView.reset()
    state = "TYPESET"
end

local function openGuide()
    if state ~= "GUIDE" then
        returnState = state
        state = "GUIDE"
    end
end

local function setupSystemMenu()
    local menu = playdate.getSystemMenu()
    menu:addMenuItem("Manual", function()
        openGuide()
    end)
    menu:addMenuItem("New Run", function()
        beginNewRun()
    end)
    menu:addCheckmarkMenuItem("Audio", saveData.soundEnabled, function(val)
        saveData.soundEnabled = val
        Audio.setEnabled(val)
        writeSave()
    end)
end

local function init()
    playdate.display.setRefreshRate(40)
    UIGfx.initFonts()
    loadSave()
    Audio.init()
    Audio.setEnabled(saveData.soundEnabled)
    setupSystemMenu()
    lastTimeMs = playdate.getCurrentTimeMilliseconds()
end

init()

function playdate.update()
    local nowMs = playdate.getCurrentTimeMilliseconds()
    local dt = math.max(0.001, math.min(0.08, (nowMs - lastTimeMs) / 1000.0))
    lastTimeMs = nowMs
    animTime = animTime + dt

    gfx.clear(gfx.kColorWhite)
    playdate.display.setInverted(false)

    if state == "TITLE" then
        playdate.display.setOffset(0, 0)
        OverlayView.drawTitle(animTime, saveData.bestReaders, saveData.wins, titleEndlessSelected, saveData.bestEndlessNight)
        if playdate.buttonJustPressed(playdate.kButtonLeft) or playdate.buttonJustPressed(playdate.kButtonRight) then
            titleEndlessSelected = not titleEndlessSelected
            Audio.playCursor()
        elseif playdate.buttonJustPressed(playdate.kButtonA) then
            beginNewRun(titleEndlessSelected)
        elseif playdate.buttonJustPressed(playdate.kButtonB) then
            openGuide()
        end

    elseif state == "GUIDE" then
        playdate.display.setOffset(0, 0)
        OverlayView.drawGuide()
        if playdate.buttonJustPressed(playdate.kButtonA) or playdate.buttonJustPressed(playdate.kButtonB) then
            state = returnState
        end

    elseif state == "TYPESET" and run then
        playdate.display.setOffset(0, 0)
        local crankDelta = playdate.getCrankChange()
        local isDocked = playdate.isCrankDocked()

        local startedPress = TypesetView.handleInput(run, crankDelta, isDocked)
        Audio.processEvents(Game.consumeEvents(run))

        if startedPress then
            state = "PRESS"
        else
            TypesetView.draw(run)
        end

    elseif state == "PRESS" and run then
        local reduceFlash = playdate.getReduceFlashing and playdate.getReduceFlashing() or false
        local crankDelta = playdate.getCrankChange()
        local isDocked = playdate.isCrankDocked()
        local btnRoll = playdate.buttonIsPressed(playdate.kButtonA)
        local btnHide = playdate.buttonJustPressed(playdate.kButtonB)

        Game.updatePressRun(run, dt, crankDelta, isDocked, btnRoll, btnHide)
        Audio.processEvents(Game.consumeEvents(run))

        if (not reduceFlash) and run.screenShake > 0.2 then
            local m = math.floor(run.screenShake)
            playdate.display.setOffset(math.random(-m, m), math.random(-m, m))
        else
            playdate.display.setOffset(0, 0)
        end

        PressView.draw(run, animTime, reduceFlash)

        if run.press and run.press.done then
            if run.totalReaders > saveData.bestReaders then
                saveData.bestReaders = run.totalReaders
            end
            if run.endlessMode and (not run.gameOverReason) and run.nightIdx > saveData.bestEndlessNight then
                saveData.bestEndlessNight = run.nightIdx
            end
            if run.victory then
                saveData.wins = saveData.wins + 1
                writeSave()
                state = "VICTORY"
            elseif run.gameOverReason then
                writeSave()
                state = "GAMEOVER"
            else
                writeSave()
                shopCursor = 1
                state = "SHOP"
            end
        end

    elseif state == "SHOP" and run then
        playdate.display.setOffset(0, 0)
        OverlayView.drawShop(run, shopCursor)

        if #run.shopItems > 0 then
            if playdate.buttonJustPressed(playdate.kButtonUp) then
                shopCursor = (shopCursor > 1) and (shopCursor - 1) or #run.shopItems
                Audio.playCursor()
            elseif playdate.buttonJustPressed(playdate.kButtonDown) then
                shopCursor = (shopCursor < #run.shopItems) and (shopCursor + 1) or 1
                Audio.playCursor()
            elseif playdate.buttonJustPressed(playdate.kButtonA) then
                Game.buyUpgrade(run, shopCursor)
                Audio.processEvents(Game.consumeEvents(run))
                if shopCursor > #run.shopItems then
                    shopCursor = math.max(1, #run.shopItems)
                end
            end
        end

        if playdate.buttonJustPressed(playdate.kButtonB) then
            beginNextNight(run.nightIdx + 1)
        end

    elseif (state == "GAMEOVER" or state == "VICTORY") and run then
        playdate.display.setOffset(0, 0)
        OverlayView.drawEndScreen(run, state == "VICTORY", saveData.bestReaders, saveData.bestEndlessNight)

        if state == "VICTORY" then
            if playdate.buttonJustPressed(playdate.kButtonA) then
                continueIntoEndless()
            elseif playdate.buttonJustPressed(playdate.kButtonB) then
                state = "TITLE"
            end
        else
            if playdate.buttonJustPressed(playdate.kButtonA) then
                retryCurrentNight()
            elseif playdate.buttonJustPressed(playdate.kButtonB) then
                beginNewRun(run.endlessMode)
            end
        end
    end

    playdate.timer.updateTimers()
end
