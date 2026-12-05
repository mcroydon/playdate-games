-- BOLO - 50 FPS Centrifugal Tether-Whip Arcade for Playdate
import "CoreLibs/graphics"
import "game"
import "audio"
import "render"

local pd = playdate

local state = nil
local lastTime = nil

local function savePrefs()
    if not pd or not pd.datastore then return end
    pd.datastore.write({
        bestScore = state.bestScore,
        bestWave = state.bestWave,
        dailyBestScore = state.dailyBestScore,
        dailyBestWave = state.dailyBestWave,
        dailyBestDate = state.dailyBestDate,
        spinMode = state.spinMode,
        audioEnabled = state.audioEnabled,
    })
end

local function loadPrefs()
    if not pd or not pd.datastore then return {} end
    return pd.datastore.read() or {}
end

local function setupSystemMenu()
    local menu = pd.getSystemMenu()
    menu:removeAllMenuItems()
    -- Max 3 System Menu items (Playdate OS limit)
    menu:addOptionsMenuItem("Spin", { "Crank", "Auto" }, (state.spinMode == "auto") and "Auto" or "Crank", function(val)
        state.spinMode = (val == "Auto") and "auto" or "crank"
        savePrefs()
    end)
    menu:addCheckmarkMenuItem("Audio", state.audioEnabled, function(flag)
        state.audioEnabled = flag
        savePrefs()
    end)
    menu:addMenuItem("Manual", function()
        if state.mode ~= "MANUAL" then
            state.prevMode = state.mode
            state.mode = "MANUAL"
            state.manualScroll = 0
        end
    end)
end

local function init()
    pd.display.setRefreshRate(50)
    local prefs = loadPrefs()
    local dateTbl = pd.getTime and pd.getTime() or nil
    state = Bolo.new({
        bestScore = prefs.bestScore or 0,
        bestWave = prefs.bestWave or 1,
        dailyBestScore = prefs.dailyBestScore or 0,
        dailyBestWave = prefs.dailyBestWave or 0,
        dailyBestDate = prefs.dailyBestDate or "",
        dateTable = dateTbl,
        spinMode = prefs.spinMode or "crank",
        audioEnabled = (prefs.audioEnabled ~= false),
        reduceFlashing = pd.getReduceFlashing and pd.getReduceFlashing() or false,
        seed = pd.getSecondsSinceEpoch and select(1, pd.getSecondsSinceEpoch()) or 4219,
    })
    Audio.init()
    Render.init()
    setupSystemMenu()
    lastTime = pd.getCurrentTimeMilliseconds()
end

init()

function pd.update()
    local now = pd.getCurrentTimeMilliseconds()
    local dt = (now - lastTime) / 1000
    lastTime = now
    if dt <= 0 or dt > 0.1 then dt = 1 / 50 end

    state.reduceFlashing = pd.getReduceFlashing and pd.getReduceFlashing() or false
    local crankDelta = pd.getCrankChange()

    if state.mode == "TITLE" then
        Bolo.step(state, dt, {})
        if pd.buttonJustPressed(pd.kButtonLeft) or pd.buttonJustPressed(pd.kButtonRight) then
            state.titleSelect = (state.titleSelect == "DAILY") and "ARCADE" or "DAILY"
        elseif pd.buttonJustPressed(pd.kButtonA) then
            local dateTbl = pd.getTime and pd.getTime() or nil
            Bolo.startRun(state, nil, state.titleSelect == "DAILY", dateTbl)
        elseif pd.buttonJustPressed(pd.kButtonB) then
            state.prevMode = "TITLE"
            state.mode = "MANUAL"
            state.manualScroll = 0
        end
    elseif state.mode == "MANUAL" then
        local scrollDelta = crankDelta * 0.9
        if pd.buttonIsPressed(pd.kButtonDown) then scrollDelta = scrollDelta + 160 * dt end
        if pd.buttonIsPressed(pd.kButtonUp) then scrollDelta = scrollDelta - 160 * dt end
        state.manualScroll = math.max(0, math.min(Render.MANUAL_MAX_SCROLL, state.manualScroll + scrollDelta))
        if pd.buttonJustPressed(pd.kButtonB) or pd.buttonJustPressed(pd.kButtonA) then
            state.mode = state.prevMode or "TITLE"
        end
    elseif state.mode == "GAMEOVER" then
        if pd.buttonJustPressed(pd.kButtonA) then
            local dateTbl = pd.getTime and pd.getTime() or nil
            Bolo.startRun(state, nil, state.isDaily, dateTbl)
        elseif pd.buttonJustPressed(pd.kButtonB) then
            state.mode = "TITLE"
        end
    elseif state.mode == "PLAYING" then
        local mx, my = 0, 0
        if pd.buttonIsPressed(pd.kButtonLeft) then mx = mx - 1 end
        if pd.buttonIsPressed(pd.kButtonRight) then mx = mx + 1 end
        if pd.buttonIsPressed(pd.kButtonUp) then my = my - 1 end
        if pd.buttonIsPressed(pd.kButtonDown) then my = my + 1 end

        local prevBest = state.isDaily and state.dailyBestScore or state.bestScore
        Bolo.step(state, dt, {
            moveX = mx,
            moveY = my,
            crankDelta = crankDelta,
            holdCatch = pd.buttonIsPressed(pd.kButtonB),
            parryPressed = pd.buttonJustPressed(pd.kButtonA),
        })
        Audio.updateSpinAudio(state)
        Audio.handleEvents(state)

        local curBest = state.isDaily and state.dailyBestScore or state.bestScore
        if state.mode == "GAMEOVER" or curBest > prevBest then
            savePrefs()
        end
    end

    Render.draw(state)
end

function pd.gameWillTerminate()
    savePrefs()
end

function pd.deviceWillSleep()
    savePrefs()
end
