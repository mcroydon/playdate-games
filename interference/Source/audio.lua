-- Procedural Optical Micrometer & Harmonic Resonance Synth Audio for INTERFERENCE

Audio = {
    enabled = true,
    initialized = false,
    crankAccum = 0,
}

local snd = nil
local synths = {}

function Audio.init()
    if Audio.initialized then return end
    if not playdate or not playdate.sound then return end
    snd = playdate.sound

    -- Crisp vernier glass-lens detent click (pitch rises with optical resonance!)
    synths.tick = snd.synth.new(snd.kWaveTriangle)
    synths.tick:setADSR(0.001, 0.016, 0.0, 0.01)
    synths.tick:setVolume(0.24)

    -- Harmonic focus chime / lock chord
    synths.chimeA = snd.synth.new(snd.kWaveSine)
    synths.chimeA:setADSR(0.005, 0.28, 0.08, 0.36)
    synths.chimeA:setVolume(0.32)

    synths.chimeB = snd.synth.new(snd.kWaveTriangle)
    synths.chimeB:setADSR(0.01, 0.34, 0.06, 0.42)
    synths.chimeB:setVolume(0.24)

    -- Mechanical plate clamp snap
    synths.clamp = snd.synth.new(snd.kWaveNoise)
    synths.clamp:setADSR(0.002, 0.05, 0.0, 0.03)
    synths.clamp:setVolume(0.26)

    Audio.initialized = true
end

function Audio.setEnabled(flag)
    Audio.enabled = flag
end

function Audio.playCursor()
    if not Audio.enabled or not Audio.initialized then return end
    synths.tick:playNote(520, 0.16, 0.014)
end

function Audio.processEvents(events)
    if not Audio.enabled or not Audio.initialized or not events then return end
    for _, ev in ipairs(events) do
        if ev.type == "crank_tick" then
            local d = (ev.data and ev.data.delta) or 0
            local res = (ev.data and ev.data.res) or 0
            Audio.crankAccum = Audio.crankAccum + math.abs(d)
            if Audio.crankAccum >= 10 then
                Audio.crankAccum = Audio.crankAccum % 10
                -- Subtle harmonic pitch rises smoothly as you approach optical lock!
                local freq = 340 + res * 540
                synths.tick:playNote(freq, 0.20, 0.014)
            end
        elseif ev.type == "focus_ping" then
            synths.chimeA:playNote(880, 0.24, 0.16)
        elseif ev.type == "clamp_lock" then
            synths.clamp:playNote(500, 0.26, 0.04)
            synths.chimeA:playNote(523.25, 0.34, 0.28)
            synths.chimeB:playNote(783.99, 0.26, 0.36)
        elseif ev.type == "clamp_miss" then
            synths.chimeB:playNote(155, 0.28, 0.14)
        elseif ev.type == "case_solved" then
            synths.chimeA:playNote(587.33, 0.36, 0.36)
            synths.chimeB:playNote(880.00, 0.30, 0.50)
        end
    end
end

return Audio
