-- Procedural Playdate Synth Audio for BOLO
-- Tactile centrifugal spin ticks, magnetic grapple snap, railgun slingshot, parry ring, and boss gong.

Audio = {}

local snd = playdate and playdate.sound

function Audio.init()
    if not snd then return end
    Audio.tickSynth = snd.synth.new(snd.kWaveTriangle)
    Audio.tickSynth:setADSR(0.001, 0.025, 0.0, 0.01)
    Audio.tickSynth:setVolume(0.22)

    Audio.fxSynth = snd.synth.new(snd.kWaveSawtooth)
    Audio.fxSynth:setADSR(0.003, 0.09, 0.1, 0.06)
    Audio.fxSynth:setVolume(0.32)

    Audio.bellSynth = snd.synth.new(snd.kWaveSine)
    Audio.bellSynth:setADSR(0.004, 0.14, 0.15, 0.12)
    Audio.bellSynth:setVolume(0.35)

    Audio.noiseSynth = snd.synth.new(snd.kWaveNoise)
    Audio.noiseSynth:setADSR(0.002, 0.08, 0.0, 0.04)
    Audio.noiseSynth:setVolume(0.28)

    Audio.lastAngleStep = 0
end

function Audio.updateSpinAudio(g)
    if not snd or not g.audioEnabled or g.mode ~= "PLAYING" then return end
    local speed = math.abs(g.spinVel)
    if speed < 140 then return end
    local step = math.floor(g.tetherAngle / 45)
    if step ~= Audio.lastAngleStep then
        Audio.lastAngleStep = step
        local ratio = math.min(1, speed / 540)
        local pitch = 240 + ratio * 620
        if g.latched then pitch = pitch + 180 end
        Audio.tickSynth:playNote(pitch, 0.25 + ratio * 0.25, 0.025)
    end
end

function Audio.handleEvents(g)
    local events = Bolo.drainEvents(g)
    if not snd or not g.audioEnabled then return end
    for _, ev in ipairs(events) do
        local k = ev.kind
        local d = ev.data or {}
        if k == "catch" then
            Audio.bellSynth:playNote(d.kind == "bolt" and 880 or 660, 0.5, 0.07)
        elseif k == "slingshot" then
            local tier = d.tier or 1
            local freq = (tier == 3) and 740 or ((tier == 2) and 520 or 360)
            Audio.fxSynth:playNote(freq, 0.45, 0.09)
            if tier >= 2 then
                Audio.noiseSynth:playNote(220, 0.3, 0.06)
            end
        elseif k == "enemy_kill" then
            Audio.noiseSynth:playNote(180, 0.4, 0.08)
            Audio.bellSynth:playNote(523, 0.4, 0.08)
        elseif k == "enemy_hit" then
            Audio.fxSynth:playNote(310, 0.35, 0.05)
        elseif k == "armor_clink" then
            Audio.bellSynth:playNote(1180, 0.4, 0.05)
        elseif k == "parry" then
            Audio.bellSynth:playNote(440, 0.3, 0.06)
        elseif k == "parry_hit" then
            Audio.bellSynth:playNote(988, 0.6, 0.14)
        elseif k == "boss_hit" then
            Audio.noiseSynth:playNote(120, 0.5, 0.12)
            Audio.fxSynth:playNote(165, 0.5, 0.12)
        elseif k == "boss_kill" then
            Audio.noiseSynth:playNote(90, 0.65, 0.24)
            Audio.bellSynth:playNote(587, 0.6, 0.25)
        elseif k == "boss_spawn" then
            Audio.fxSynth:playNote(110, 0.5, 0.24)
        elseif k == "wave_start" then
            Audio.bellSynth:playNote(440, 0.4, 0.10)
        elseif k == "player_hit" then
            Audio.noiseSynth:playNote(100, 0.6, 0.18)
            Audio.fxSynth:playNote(98, 0.55, 0.18)
        elseif k == "gameover" then
            Audio.fxSynth:playNote(82, 0.55, 0.32)
        end
    end
end

return Audio
