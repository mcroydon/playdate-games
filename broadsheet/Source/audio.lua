-- Procedural Letterpress Foley & Crank Roller Audio-Haptics for BROADSHEET

Audio = {
    enabled = true,
    initialized = false,
    rollerAccum = 0,
}

local snd = nil
local synths = {}
local channels = {}

function Audio.init()
    if Audio.initialized then return end
    if not playdate or not playdate.sound then return end
    snd = playdate.sound

    -- 1. Metallic Lead-Type Clink & Roller Ratchet
    synths.metal = snd.synth.new(snd.kWaveTriangle)
    synths.metal:setADSR(0.001, 0.032, 0.0, 0.02)
    synths.metal:setVolume(0.28)

    -- 2. Press Carriage Bell / Coin Chime
    synths.bell = snd.synth.new(snd.kWaveSine)
    synths.bell:setADSR(0.004, 0.28, 0.08, 0.40)
    synths.bell:setVolume(0.32)

    synths.bell2 = snd.synth.new(snd.kWaveTriangle)
    synths.bell2:setADSR(0.01, 0.24, 0.05, 0.35)
    synths.bell2:setVolume(0.22)

    -- 3. Heavy Wooden Cellar Door Knock & Lid Thud
    channels.thud = snd.channel.new()
    synths.thudSub = snd.synth.new(snd.kWaveSine)
    synths.thudSub:setADSR(0.005, 0.14, 0.0, 0.10)
    synths.thudSub:setVolume(0.55)

    synths.thudNoise = snd.synth.new(snd.kWaveNoise)
    synths.thudNoise:setADSR(0.002, 0.08, 0.0, 0.06)
    synths.thudNoise:setVolume(0.38)

    local lp = snd.twopolefilter.new(snd.kFilterLowPass)
    lp:setFrequency(320)
    channels.thud:addSource(synths.thudSub)
    channels.thud:addSource(synths.thudNoise)
    channels.thud:addEffect(lp)

    Audio.initialized = true
end

function Audio.setEnabled(flag)
    Audio.enabled = flag
end

function Audio.playCursor()
    if not Audio.enabled or not Audio.initialized then return end
    synths.metal:playNote(520, 0.14, 0.014)
end

function Audio.processEvents(events)
    if not Audio.enabled or not Audio.initialized or not events then return end
    for _, ev in ipairs(events) do
        if ev.type == "type_stamp" then
            synths.metal:playNote(740, 0.30, 0.03)
            synths.thudSub:playNote(135, 0.28, 0.06)
        elseif ev.type == "type_remove" then
            synths.metal:playNote(460, 0.22, 0.025)
        elseif ev.type == "roller_tick" then
            local d = (ev.data and ev.data.delta) or 0
            local z = (ev.data and ev.data.zone) or "CRISP"
            Audio.rollerAccum = Audio.rollerAccum + math.abs(d)
            if Audio.rollerAccum >= 16 then
                Audio.rollerAccum = Audio.rollerAccum % 16
                local pitch = (z == "CRISP") and 440 or ((z == "BLOT") and 220 or 820)
                synths.metal:playNote(pitch + math.random(-12, 12), 0.22, 0.016)
            end
        elseif ev.type == "sheet_done" then
            synths.bell:playNote(1046.5, 0.34, 0.26) -- C6 press carriage bell!
        elseif ev.type == "inspector_knock" then
            synths.thudSub:playNote(78, 0.58, 0.14)
            synths.thudNoise:playNote(160, 0.42, 0.08)
        elseif ev.type == "hide_shut" then
            synths.thudSub:playNote(110, 0.40, 0.12)
            synths.metal:playNote(320, 0.26, 0.04)
        elseif ev.type == "all_clear" then
            synths.bell:playNote(587.33, 0.26, 0.20)
        elseif ev.type == "inspector_caught" or ev.type == "gameover" then
            synths.thudSub:playNote(65, 0.60, 0.45)
            synths.bell2:playNote(146.83, 0.36, 0.40)
        elseif ev.type == "edition_success" or ev.type == "buy_upgrade" or ev.type == "victory" then
            synths.bell:playNote(659.25, 0.34, 0.28)
            synths.bell2:playNote(987.77, 0.26, 0.38)
        elseif ev.type == "press_start" then
            synths.thudSub:playNote(120, 0.34, 0.10)
            synths.metal:playNote(600, 0.26, 0.04)
        elseif ev.type == "deny" then
            synths.thudSub:playNote(150, 0.26, 0.08)
        end
    end
end

return Audio
