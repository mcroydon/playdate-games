-- Dead Reckoning — Main Entry Point for Panic Playdate (Lua SDK)

import "CoreLibs/graphics"
import "CoreLibs/timer"

import "math_util"
import "world"
import "audio"
import "ui_gfx"
import "views/bridge"
import "views/sextant"
import "views/hydrophone"
import "views/overlays"

local gfx <const> = playdate.graphics

-- Game States: TITLE, GUIDE, PLAYING, ENCOUNTER, PORT, GAMEOVER, VICTORY
local state = "TITLE"
local returnState = "TITLE"

-- Stations (Left <-> Center <-> Right): SEXTANT <-> BRIDGE <-> HYDROPHONE
local STATIONS = { "SEXTANT", "BRIDGE", "HYDROPHONE" }
local stationIdx = 2 -- Start on BRIDGE

local voyage = nil
local animTime = 0
local lastTimeMs = 0

-- Persistent Captain's Log stats
local TITLE_MODES = { "CAMPAIGN", "ENDLESS", "DAILY" }
local titleModeIdx = 1
local todayDailyInfo = nil

local saveData = {
    bestScore = 0,
    bestEndlessSector = 0,
    dailyBestScore = 0,
    dailyBestDate = "",
    voyagesWon = 0,
    useTilt = false,     -- Default off for smooth Simulator play; toggleable in System Menu!
    btnControls = false, -- Crank-free accessibility mode: Left/Right = virtual crank, A = cycle tool
    soundEnabled = true,
}

-- Menu selection cursors
local encounterCursor = 1
local portUpgrades = {}
local portCursor = 1
local guideScrollY = 0

-- Smoothed Accelerometer state
local smoothAccelX = 0
local smoothAccelY = 0
local justDockedCrank = false

local function refreshDailyInfo()
    local dateTbl = playdate.getTime and playdate.getTime() or nil
    todayDailyInfo = World.getDailyInfo(dateTbl)
end

local function loadPersistence()
    local data = playdate.datastore.read("dead_reckoning_log")
    if data then
        saveData.bestScore = data.bestScore or 0
        saveData.bestEndlessSector = data.bestEndlessSector or 0
        saveData.dailyBestScore = data.dailyBestScore or 0
        saveData.dailyBestDate = data.dailyBestDate or ""
        saveData.voyagesWon = data.voyagesWon or 0
        if data.useTilt ~= nil then saveData.useTilt = data.useTilt end
        if data.btnControls ~= nil then saveData.btnControls = data.btnControls end
        if data.soundEnabled ~= nil then saveData.soundEnabled = data.soundEnabled end
    end
end

local function savePersistence()
    playdate.datastore.write(saveData, "dead_reckoning_log")
end

local function applyTiltSetting(enabled)
    saveData.useTilt = enabled
    if enabled then
        playdate.startAccelerometer()
    else
        playdate.stopAccelerometer()
    end
    savePersistence()
end

local function startNewVoyage(customSeed, mode)
    math.randomseed(playdate.getSecondsSinceEpoch())
    refreshDailyInfo()
    local dateTbl = playdate.getTime and playdate.getTime() or nil
    voyage = World.newVoyage(customSeed, { mode = mode or TITLE_MODES[titleModeIdx], dateTable = dateTbl })
    stationIdx = 2 -- Bridge
    encounterCursor = 1
    portCursor = 1
    state = "PLAYING"
    Audio.playFanfare()
end

local function openFieldGuide()
    if state ~= "GUIDE" then
        returnState = state
        guideScrollY = 0
        state = "GUIDE"
    end
end

local lastBridgeBTime = -10

local function setupSystemMenu()
    local menu = playdate.getSystemMenu()
    local initMode = saveData.btnControls and "Buttons" or (saveData.useTilt and "Tilt" or "Crank")
    menu:addOptionsMenuItem("Input", { "Crank", "Buttons", "Tilt" }, initMode, function(choice)
        if choice == "Buttons" then
            saveData.btnControls = true
            applyTiltSetting(false)
        elseif choice == "Tilt" then
            saveData.btnControls = false
            applyTiltSetting(true)
        else
            saveData.btnControls = false
            applyTiltSetting(false)
        end
        savePersistence()
    end)
    menu:addCheckmarkMenuItem("Audio", saveData.soundEnabled, function(val)
        saveData.soundEnabled = val
        Audio.setEnabled(val)
        savePersistence()
    end)
    menu:addMenuItem("Guide", function()
        openFieldGuide()
    end)
end

-- Crank magnetic dock callbacks
function playdate.crankDocked()
    justDockedCrank = true
    Audio.playDockSnap(true)
end

function playdate.crankUndocked()
    Audio.playDockSnap(false)
end

-- Bootstrap
local function init()
    playdate.display.setRefreshRate(40)
    UIGfx.initFonts()
    loadPersistence()
    refreshDailyInfo()
    Audio.init()
    Audio.setEnabled(saveData.soundEnabled)
    if saveData.useTilt then
        playdate.startAccelerometer()
    end
    setupSystemMenu()
    lastTimeMs = playdate.getCurrentTimeMilliseconds()
end

init()

function playdate.update()
    local nowMs = playdate.getCurrentTimeMilliseconds()
    local dt = MathUtil.clamp((nowMs - lastTimeMs) / 1000.0, 0.001, 0.1)
    lastTimeMs = nowMs
    animTime = animTime + dt

    local reduceFlash = playdate.getReduceFlashing and playdate.getReduceFlashing() or false

    -- Read & low-pass smooth hardware accelerometer when active (flip X in Upside Down mode!)
    if saveData.useTilt and playdate.accelerometerIsRunning() then
        local ax, ay = playdate.readAccelerometer()
        if ax and ay then
            if playdate.getFlipped and playdate.getFlipped() then
                ax = -ax
                ay = -ay
            end
            smoothAccelX = MathUtil.lerp(smoothAccelX, ax, 0.18)
            smoothAccelY = MathUtil.lerp(smoothAccelY, ay, 0.18)
        end
    end

    local crankChange = playdate.getCrankChange()
    local isDocked = playdate.isCrankDocked()

    -- Clear display & reset effects
    gfx.clear(gfx.kColorWhite)

    if state == "TITLE" then
        playdate.display.setOffset(0, 0)
        playdate.display.setInverted(false)
        OverlayView.drawTitle(animTime, saveData.bestScore, saveData.voyagesWon, TITLE_MODES[titleModeIdx], todayDailyInfo, saveData)
        if playdate.buttonJustPressed(playdate.kButtonRight) then
            titleModeIdx = (titleModeIdx % #TITLE_MODES) + 1
            Audio.playSwitchStation()
        elseif playdate.buttonJustPressed(playdate.kButtonLeft) then
            titleModeIdx = (titleModeIdx > 1) and (titleModeIdx - 1) or #TITLE_MODES
            Audio.playSwitchStation()
        elseif playdate.buttonJustPressed(playdate.kButtonA) then
            startNewVoyage(nil, TITLE_MODES[titleModeIdx])
        elseif playdate.buttonJustPressed(playdate.kButtonB) then
            openFieldGuide()
        end

    elseif state == "GUIDE" then
        playdate.display.setOffset(0, 0)
        playdate.display.setInverted(false)

        local maxScroll = OverlayView.getGuideMaxScroll()
        -- Smooth scroll via Up / Down D-pad
        if playdate.buttonIsPressed(playdate.kButtonDown) then
            guideScrollY = MathUtil.clamp(guideScrollY + 175 * dt, 0, maxScroll)
        elseif playdate.buttonIsPressed(playdate.kButtonUp) then
            guideScrollY = MathUtil.clamp(guideScrollY - 175 * dt, 0, maxScroll)
        end
        -- Smooth scroll via Playdate Crank (clockwise = scroll down!)
        if not isDocked and math.abs(crankChange) > 0.1 then
            guideScrollY = MathUtil.clamp(guideScrollY + crankChange * 0.9, 0, maxScroll)
            Audio.onCrankMove(crankChange, "BRIDGE")
        end

        OverlayView.drawFieldGuide(guideScrollY)
        if playdate.buttonJustPressed(playdate.kButtonA) or playdate.buttonJustPressed(playdate.kButtonB) then
            state = returnState
        end

    elseif state == "PLAYING" and voyage then
        -- Switch Instrument Stations via Left/Right (default) OR [A] (Btn Controls mode)
        if saveData.btnControls then
            if playdate.buttonJustPressed(playdate.kButtonA) then
                stationIdx = (stationIdx % #STATIONS) + 1
                Audio.playSwitchStation()
            end
        else
            if playdate.buttonJustPressed(playdate.kButtonLeft) then
                if stationIdx > 1 then
                    stationIdx = stationIdx - 1
                    Audio.playSwitchStation()
                end
            elseif playdate.buttonJustPressed(playdate.kButtonRight) then
                if stationIdx < #STATIONS then
                    stationIdx = stationIdx + 1
                    Audio.playSwitchStation()
                end
            end
        end

        local activeStation = STATIONS[stationIdx]

        -- Route Station Inputs
        if activeStation == "BRIDGE" then
            -- In Btn Controls mode, quick double-tap [B] fires a Signal Flare!
            if saveData.btnControls and playdate.buttonJustPressed(playdate.kButtonB) then
                if (animTime - lastBridgeBTime) <= 0.40 then
                    World.fireFlare(voyage)
                    lastBridgeBTime = -10
                else
                    lastBridgeBTime = animTime
                    BridgeView.handleInput(voyage, crankChange, isDocked, saveData.btnControls)
                end
            else
                BridgeView.handleInput(voyage, crankChange, isDocked, saveData.btnControls)
            end
        elseif activeStation == "SEXTANT" then
            SextantView.handleInput(voyage, crankChange, isDocked, justDockedCrank, saveData.useTilt, saveData.btnControls)
        elseif activeStation == "HYDROPHONE" then
            HydrophoneView.handleInput(voyage, crankChange, isDocked, saveData.btnControls)
        end

        -- Step World Simulation
        World.update(voyage, dt, smoothAccelX, smoothAccelY, saveData.useTilt)

        -- Drive Procedural Audio & Event SFX
        Audio.processEvents(World.consumeEvents(voyage))
        Audio.updateHydrophone(dt, voyage.sector.hydrophone, activeStation == "HYDROPHONE")

        -- Screen Shake & 1-Bit Dramatic Inversion Flash (honors Reduce Flashing!)
        if (not reduceFlash) and voyage.screenShake > 0.2 then
            local mag = math.floor(voyage.screenShake)
            playdate.display.setOffset(math.random(-mag, mag), math.random(-mag, mag))
        else
            playdate.display.setOffset(0, 0)
        end
        playdate.display.setInverted((not reduceFlash) and voyage.invertFlash > 0)

        -- Render Active Instrument View + Bottom Station Ribbon
        if activeStation == "BRIDGE" then
            BridgeView.draw(voyage, reduceFlash, saveData.btnControls)
        elseif activeStation == "SEXTANT" then
            SextantView.draw(voyage, saveData.useTilt)
        elseif activeStation == "HYDROPHONE" then
            HydrophoneView.draw(voyage)
        end
        UIGfx.drawBottomRibbon(activeStation, voyage.statusMsg, voyage.statusTimer)

        -- Check State Transitions triggered by simulation
        if voyage.activeEncounter then
            encounterCursor = 1
            state = "ENCOUNTER"
        elseif voyage.portReached then
            -- Resupply at Lighthouse Port
            local ship = voyage.ship
            ship.hull = math.min(ship.maxHull, ship.hull + 25)
            ship.coal = math.min(ship.maxCoal, ship.coal + 35)
            ship.flares = math.min(ship.maxFlares, ship.flares + 1)
            if voyage.mode == "ENDLESS" and voyage.sectorIndex > saveData.bestEndlessSector then
                saveData.bestEndlessSector = voyage.sectorIndex
                savePersistence()
            end
            portUpgrades = World.getAvailableUpgrades(voyage)
            portCursor = 1
            state = "PORT"
        elseif voyage.victory then
            local score = World.computeScore(voyage)
            if voyage.mode == "DAILY" and voyage.dailyInfo then
                if saveData.dailyBestDate ~= voyage.dailyInfo.dateStr or score > saveData.dailyBestScore then
                    saveData.dailyBestDate = voyage.dailyInfo.dateStr
                    saveData.dailyBestScore = score
                end
            else
                if score > saveData.bestScore then saveData.bestScore = score end
                saveData.voyagesWon = saveData.voyagesWon + 1
            end
            savePersistence()
            state = "VICTORY"
        elseif voyage.gameOverReason then
            local score = World.computeScore(voyage)
            if voyage.mode == "DAILY" and voyage.dailyInfo then
                if saveData.dailyBestDate ~= voyage.dailyInfo.dateStr or score > saveData.dailyBestScore then
                    saveData.dailyBestDate = voyage.dailyInfo.dateStr
                    saveData.dailyBestScore = score
                end
            else
                if score > saveData.bestScore then saveData.bestScore = score end
                if voyage.mode == "ENDLESS" and voyage.sectorIndex > saveData.bestEndlessSector then
                    saveData.bestEndlessSector = voyage.sectorIndex
                end
            end
            savePersistence()
            state = "GAMEOVER"
        end

    elseif state == "ENCOUNTER" and voyage then
        playdate.display.setOffset(0, 0)
        playdate.display.setInverted(false)
        BridgeView.draw(voyage)
        OverlayView.drawEncounter(voyage, encounterCursor)

        if playdate.buttonJustPressed(playdate.kButtonUp) then
            encounterCursor = (encounterCursor > 1) and (encounterCursor - 1) or 3
            Audio.playSwitchStation()
        elseif playdate.buttonJustPressed(playdate.kButtonDown) then
            encounterCursor = (encounterCursor < 3) and (encounterCursor + 1) or 1
            Audio.playSwitchStation()
        elseif playdate.buttonJustPressed(playdate.kButtonA) then
            World.resolveEncounter(voyage, encounterCursor)
            Audio.processEvents(World.consumeEvents(voyage))
            state = "PLAYING"
        end

    elseif state == "PORT" and voyage then
        playdate.display.setOffset(0, 0)
        playdate.display.setInverted(false)
        OverlayView.drawPort(voyage, portUpgrades, portCursor)

        if playdate.buttonJustPressed(playdate.kButtonUp) and #portUpgrades > 0 then
            portCursor = (portCursor > 1) and (portCursor - 1) or #portUpgrades
            Audio.playSwitchStation()
        elseif playdate.buttonJustPressed(playdate.kButtonDown) and #portUpgrades > 0 then
            portCursor = (portCursor < #portUpgrades) and (portCursor + 1) or 1
            Audio.playSwitchStation()
        elseif playdate.buttonJustPressed(playdate.kButtonA) then
            if portUpgrades[portCursor] then
                World.applyUpgrade(voyage, portUpgrades[portCursor].id)
            end
            World.loadSector(voyage, voyage.sectorIndex + 1)
            stationIdx = 2
            state = "PLAYING"
            Audio.playFanfare()
        end

    elseif (state == "GAMEOVER" or state == "VICTORY") and voyage then
        playdate.display.setOffset(0, 0)
        playdate.display.setInverted(false)
        local bestDisplay = (voyage.mode == "DAILY") and saveData.dailyBestScore or saveData.bestScore
        OverlayView.drawEndScreen(voyage, state == "VICTORY", bestDisplay)

        if state == "VICTORY" and voyage.mode == "CAMPAIGN" then
            if playdate.buttonJustPressed(playdate.kButtonA) then
                World.enterEndless(voyage)
                portUpgrades = World.getAvailableUpgrades(voyage)
                portCursor = 1
                state = "PORT"
            elseif playdate.buttonJustPressed(playdate.kButtonB) then
                refreshDailyInfo()
                state = "TITLE"
            end
        else
            if playdate.buttonJustPressed(playdate.kButtonA) then
                startNewVoyage(nil, voyage.mode)
            elseif playdate.buttonJustPressed(playdate.kButtonB) then
                refreshDailyInfo()
                state = "TITLE"
            end
        end
    end

    -- Clear single-frame dock edge flag
    justDockedCrank = false
    playdate.timer.updateTimers()
end
