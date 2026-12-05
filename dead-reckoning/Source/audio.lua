-- Procedural Maritime Synth Audio & Crank Audio-Haptics for Dead Reckoning
-- Uses pure Playdate SDK synths, channels, and two-pole filters (zero external WAV assets needed)

Audio = {
    enabled = true,
    initialized = false,
    hydroTimer = 0,
    crankAccum = 0,
}

local snd = nil
local synths = {}
local channels = {}

function Audio.init()
    if Audio.initialized then return end
    if not playdate or not playdate.sound then return end
    snd = playdate.sound

    -- 1. Mechanical Crank Click (Audio Haptics)
    synths.click = snd.synth.new(snd.kWaveTriangle)
    synths.click:setADSR(0.001, 0.018, 0.0, 0.01)
    synths.click:setVolume(0.28)

    -- 2. Brass Foghorn (dual detuned oscillators through warm low-pass filter)
    channels.horn = snd.channel.new()
    synths.hornA = snd.synth.new(snd.kWaveSawtooth)
    synths.hornA:setADSR(0.18, 0.45, 0.72, 1.10)
    synths.hornA:setVolume(0.32)

    synths.hornB = snd.synth.new(snd.kWaveTriangle)
    synths.hornB:setADSR(0.22, 0.40, 0.78, 1.25)
    synths.hornB:setVolume(0.36)

    local hornFilter = snd.twopolefilter.new(snd.kFilterLowPass)
    hornFilter:setFrequency(340)
    hornFilter:setResonance(0.35)
    channels.horn:addSource(synths.hornA)
    channels.horn:addSource(synths.hornB)
    channels.horn:addEffect(hornFilter)

    -- 3. Hydrophone Panned Channel (stereo-panned underwater signals)
    channels.hydro = snd.channel.new()
    synths.hydroTone = snd.synth.new(snd.kWaveSine)
    synths.hydroTone:setADSR(0.03, 0.25, 0.15, 0.35)
    synths.hydroTone:setVolume(0.30)

    synths.hydroNoise = snd.synth.new(snd.kWaveNoise)
    synths.hydroNoise:setADSR(0.05, 0.22, 0.10, 0.25)
    synths.hydroNoise:setVolume(0.22)

    local hydroFilter = snd.twopolefilter.new(snd.kFilterBandPass)
    hydroFilter:setFrequency(520)
    hydroFilter:setResonance(0.45)
    channels.hydro:addSource(synths.hydroTone)
    channels.hydro:addSource(synths.hydroNoise)
    channels.hydro:addEffect(hydroFilter)
    synths.hydroFilter = hydroFilter

    -- 4. UI / Brass Chime / Sextant Shutter
    synths.chime = snd.synth.new(snd.kWaveSine)
    synths.chime:setADSR(0.005, 0.22, 0.08, 0.35)
    synths.chime:setVolume(0.34)

    synths.chime2 = snd.synth.new(snd.kWaveTriangle)
    synths.chime2:setADSR(0.01, 0.28, 0.05, 0.40)
    synths.chime2:setVolume(0.24)

    -- 5. Hull Impact / Flare Noise Burst
    channels.fx = snd.channel.new()
    synths.fxNoise = snd.synth.new(snd.kWaveNoise)
    synths.fxNoise:setADSR(0.005, 0.35, 0.0, 0.25)
    synths.fxNoise:setVolume(0.45)

    synths.fxSub = snd.synth.new(snd.kWaveSine)
    synths.fxSub:setADSR(0.01, 0.45, 0.0, 0.35)
    synths.fxSub:setVolume(0.50)

    local fxFilter = snd.twopolefilter.new(snd.kFilterLowPass)
    fxFilter:setFrequency(460)
    channels.fx:addSource(synths.fxNoise)
    channels.fx:addSource(synths.fxSub)
    channels.fx:addEffect(fxFilter)
    synths.fxFilter = fxFilter

    Audio.initialized = true
end

function Audio.setEnabled(flag)
    Audio.enabled = flag
end

-- Crisp mechanical crank tick gated by degree intervals
function Audio.onCrankMove(change, station)
    if not Audio.enabled or not Audio.initialized then return end
    Audio.crankAccum = Audio.crankAccum + math.abs(change)
    local step = 14
    local pitch = 280
    if station == "SEXTANT" then
        step = 9
        pitch = 880
    elseif station == "HYDROPHONE" then
        step = 11
        pitch = 560
    end
    if Audio.crankAccum >= step then
        Audio.crankAccum = Audio.crankAccum % step
        synths.click:playNote(pitch + math.random(-15, 15), 0.22, 0.015)
    end
end

function Audio.playSwitchStation()
    if not Audio.enabled or not Audio.initialized then return end
    synths.click:playNote(460, 0.25, 0.02)
end

function Audio.playTelegraphClick(level)
    if not Audio.enabled or not Audio.initialized then return end
    local freqs = { 210, 310, 410, 520 }
    synths.chime:playNote(freqs[level] or 320, 0.26, 0.06)
end

function Audio.playDockSnap(docked)
    if not Audio.enabled or not Audio.initialized then return end
    synths.click:playNote(docked and 640 or 480, 0.30, 0.025)
end

function Audio.playFoghorn()
    if not Audio.enabled or not Audio.initialized then return end
    synths.hornA:playNote(116.54, 0.36, 0.72) -- Bb2
    synths.hornB:playNote(155.56, 0.34, 0.78) -- Eb3 (haunting fourth)
end

function Audio.playFlare()
    if not Audio.enabled or not Audio.initialized then return end
    synths.fxFilter:setFrequency(1800)
    synths.fxNoise:playNote(880, 0.38, 0.45)
    synths.chime:playNote(784, 0.28, 0.20)
end

function Audio.playEchoPing(kind)
    if not Audio.enabled or not Audio.initialized then return end
    if kind == "BEACON" then
        synths.chime:playNote(523.25, 0.32, 0.28)
    elseif kind == "WRECK" then
        synths.chime2:playNote(659.25, 0.28, 0.22)
    elseif kind == "LEVIATHAN" then
        synths.fxSub:playNote(58, 0.46, 0.55)
    else
        synths.click:playNote(320, 0.20, 0.04)
    end
end

function Audio.playSextantResult(kind)
    if not Audio.enabled or not Audio.initialized then return end
    if kind == "PERFECT" then
        synths.chime:playNote(587.33, 0.34, 0.28) -- D5
        synths.chime2:playNote(880.00, 0.26, 0.36) -- A5
    elseif kind == "FAIR" then
        synths.chime:playNote(493.88, 0.26, 0.20)
    else
        synths.fxSub:playNote(140, 0.25, 0.12)
    end
end

function Audio.playImpact(isLeviathan)
    if not Audio.enabled or not Audio.initialized then return end
    synths.fxFilter:setFrequency(isLeviathan and 260 or 540)
    synths.fxNoise:playNote(isLeviathan and 120 or 260, 0.52, 0.42)
    synths.fxSub:playNote(isLeviathan and 48 or 76, 0.58, 0.55)
end

function Audio.playFanfare()
    if not Audio.enabled or not Audio.initialized then return end
    synths.chime:playNote(523.25, 0.35, 0.35)
    synths.chime2:playNote(659.25, 0.30, 0.50)
end

-- Live rhythmic panned underwater soundscape while using Hydrophone
function Audio.updateHydrophone(dt, hy, isActive)
    if not Audio.enabled or not Audio.initialized or not isActive then return end

    Audio.hydroTimer = Audio.hydroTimer - dt
    if Audio.hydroTimer > 0 then return end

    local str = hy.dominantStrength or 0
    local kind = hy.dominantKind or "STATIC"
    local pan = hy.dominantPan or 0
    channels.hydro:setPan(pan)

    if str < 0.08 then
        -- Quiet underwater static floor
        Audio.hydroTimer = 0.45
        synths.hydroFilter:setFrequency(320)
        synths.hydroNoise:playNote(220, 0.05, 0.20)
        return
    end

    local vol = MathUtil.clamp(0.10 + str * 0.42, 0.10, 0.52)

    if kind == "BEACON" then
        Audio.hydroTimer = 0.72
        synths.hydroFilter:setFrequency(340)
        synths.hydroTone:playNote(196, vol, 0.35)
    elseif kind == "WRECK" then
        Audio.hydroTimer = 0.48
        synths.hydroFilter:setFrequency(980)
        synths.hydroTone:playNote(784, vol * 0.85, 0.16)
    elseif kind == "LEVIATHAN" then
        Audio.hydroTimer = 0.62
        synths.hydroFilter:setFrequency(140)
        synths.hydroTone:playNote(64, vol * 1.1, 0.36)
    elseif kind == "REEF" then
        Audio.hydroTimer = 0.30
        synths.hydroFilter:setFrequency(640)
        synths.hydroNoise:playNote(400, vol * 0.8, 0.22)
    end
end

function Audio.processEvents(events)
    if not events then return end
    for _, ev in ipairs(events) do
        if ev.type == "foghorn" then
            Audio.playFoghorn()
        elseif ev.type == "flare" then
            Audio.playFlare()
        elseif ev.type == "echo_ping" then
            Audio.playEchoPing(ev.data and ev.data.kind)
        elseif ev.type == "sextant_perfect" then
            Audio.playSextantResult("PERFECT")
        elseif ev.type == "sextant_fair" then
            Audio.playSextantResult("FAIR")
        elseif ev.type == "sextant_miss" then
            Audio.playSextantResult("MISS")
        elseif ev.type == "bearing_log" then
            Audio.playSextantResult("FAIR")
        elseif ev.type == "hull_hit" then
            Audio.playImpact(false)
        elseif ev.type == "leviathan_hit" then
            Audio.playImpact(true)
        elseif ev.type == "port_reached" or ev.type == "victory" or ev.type == "salvage_done" then
            Audio.playFanfare()
        elseif ev.type == "ui_deny" then
            Audio.playSextantResult("MISS")
        end
    end
end

return Audio
