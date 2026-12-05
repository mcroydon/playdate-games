-- Procedural Sundial & Shadow-Stealth Synth Audio for GNOMON

Audio = {
    enabled = true,
    initialized = false,
    crankAccum = 0,
}

local snd = nil
local synths = {}
local channels = {}

function Audio.init()
    if Audio.initialized then return end
    if not playdate or not playdate.sound then return end
    snd = playdate.sound

    -- 1. Sundial brass/stone crank detent click
    synths.tick = snd.synth.new(snd.kWaveTriangle)
    synths.tick:setADSR(0.001, 0.016, 0.0, 0.01)
    synths.tick:setVolume(0.24)

    -- 2. Solar burn sizzle (high-pass crackling noise)
    channels.sizzle = snd.channel.new()
    synths.sizzle = snd.synth.new(snd.kWaveNoise)
    synths.sizzle:setADSR(0.004, 0.09, 0.0, 0.05)
    synths.sizzle:setVolume(0.26)
    local hp = snd.twopolefilter.new(snd.kFilterHighPass)
    hp:setFrequency(2400)
    hp:setResonance(0.3)
    channels.sizzle:addSource(synths.sizzle)
    channels.sizzle:addEffect(hp)

    -- 3. Harmonic Chimes (Seals, Shards, Shrine, Clear)
    synths.chimeA = snd.synth.new(snd.kWaveSine)
    synths.chimeA:setADSR(0.005, 0.28, 0.10, 0.40)
    synths.chimeA:setVolume(0.32)

    synths.chimeB = snd.synth.new(snd.kWaveTriangle)
    synths.chimeB:setADSR(0.01, 0.35, 0.08, 0.45)
    synths.chimeB:setVolume(0.24)

    -- 4. Eclipse Gong & Stone Gate Rumble
    channels.low = snd.channel.new()
    synths.gongA = snd.synth.new(snd.kWaveTriangle)
    synths.gongA:setADSR(0.02, 0.65, 0.25, 0.90)
    synths.gongA:setVolume(0.38)

    synths.gongB = snd.synth.new(snd.kWaveSawtooth)
    synths.gongB:setADSR(0.02, 0.50, 0.15, 0.70)
    synths.gongB:setVolume(0.24)

    local lp = snd.twopolefilter.new(snd.kFilterLowPass)
    lp:setFrequency(440)
    channels.low:addSource(synths.gongA)
    channels.low:addSource(synths.gongB)
    channels.low:addEffect(lp)

    Audio.initialized = true
end

function Audio.setEnabled(flag)
    Audio.enabled = flag
end

function Audio.onCrankMove(change)
    if not Audio.enabled or not Audio.initialized then return end
    Audio.crankAccum = Audio.crankAccum + math.abs(change)
    if Audio.crankAccum >= 12 then
        Audio.crankAccum = Audio.crankAccum % 12
        synths.tick:playNote(510 + math.random(-20, 20), 0.20, 0.014)
    end
end

function Audio.playDock(docked)
    if not Audio.enabled or not Audio.initialized then return end
    synths.tick:playNote(docked and 700 or 420, 0.26, 0.022)
end

function Audio.processEvents(events)
    if not Audio.enabled or not Audio.initialized or not events then return end
    for _, ev in ipairs(events) do
        if ev.type == "sun_burn" then
            synths.sizzle:playNote(1800 + math.random(-200, 200), 0.24, 0.08)
        elseif ev.type == "seal_get" then
            synths.chimeA:playNote(587.33, 0.34, 0.24) -- D5
            synths.chimeB:playNote(880.00, 0.24, 0.32) -- A5
        elseif ev.type == "shard_get" then
            synths.chimeA:playNote(783.99, 0.30, 0.22) -- G5
            synths.chimeB:playNote(1046.5, 0.22, 0.30) -- C6
        elseif ev.type == "shrine_open" then
            synths.chimeA:playNote(523.25, 0.34, 0.36)
            synths.chimeB:playNote(659.25, 0.28, 0.44)
        elseif ev.type == "gate_open" then
            synths.gongA:playNote(174.61, 0.30, 0.22)
        elseif ev.type == "gate_close" then
            synths.gongA:playNote(130.81, 0.26, 0.18)
        elseif ev.type == "eclipse_start" then
            synths.gongA:playNote(130.81, 0.40, 0.80) -- C3
            synths.gongB:playNote(196.00, 0.26, 0.70) -- G3
        elseif ev.type == "eclipse_end" then
            synths.chimeA:playNote(392.00, 0.22, 0.20)
        elseif ev.type == "level_clear" then
            synths.chimeA:playNote(659.25, 0.36, 0.40)
            synths.chimeB:playNote(987.77, 0.30, 0.55)
        elseif ev.type == "sentinel_catch" or ev.type == "fail" then
            synths.gongB:playNote(92.50, 0.44, 0.55)
            synths.gongA:playNote(110.0, 0.38, 0.45)
        elseif ev.type == "deny" then
            synths.tick:playNote(180, 0.25, 0.05)
        end
    end
end

return Audio
