-- Core Optical Alignment, Resonance Math & Case Progression Engine for INTERFERENCE

import "cases"

Game = {}

function Game.clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

function Game.wrapAngle(deg)
    local a = deg % 360
    if a < 0 then a = a + 360 end
    return a
end

function Game.angleDiff(a, b)
    local d = (b - a + 180) % 360 - 180
    if d < -180 then d = d + 180 end
    return d
end

function Game.newCaseState(caseIdxOrDef)
    local idx, def
    if type(caseIdxOrDef) == "table" then
        def = caseIdxOrDef
        idx = def.dailySeed or 9999
    else
        idx = Game.clamp(caseIdxOrDef or 1, 1, #Cases.DATA)
        def = Cases.DATA[idx]
    end
    local st = {
        caseIdx = idx,
        def = def,
        layerIdx = 1,
        time = 0,
        plateX = 0,
        plateY = 0,
        plateAngle = 0,
        resonance = 0, -- 0..1 optical convergence quality!
        inLockZone = false,
        clampedClues = {},
        verdictReady = false,
        solved = false,
        wrongGuesses = 0,
        statusMsg = "",
        statusTimer = 0,
        events = {},
    }
    Game.loadLayer(st, 1)
    return st
end

function Game.pushEvent(st, evType, data)
    table.insert(st.events, { type = evType, data = data })
end

function Game.consumeEvents(st)
    local evs = st.events
    st.events = {}
    return evs
end

function Game.setStatus(st, msg, dur)
    st.statusMsg = msg
    st.statusTimer = dur or 2.5
end

function Game.loadLayer(st, layerIdx)
    st.layerIdx = layerIdx
    local ly = st.def.layers[layerIdx]
    st.plateX = ly.startX
    st.plateY = ly.startY
    st.plateAngle = ly.startAngle
    Game.recomputeResonance(st)
    Game.setStatus(st, ly.name, 3.0)
end

-- Compute exact optical alignment proximity (0 = pure noise, 1 = razor-sharp lock!)
function Game.recomputeResonance(st)
    local ly = st.def.layers[st.layerIdx]
    if not ly then return end

    local dx = st.plateX - ly.targetX
    local dy = st.plateY - ly.targetY
    local posErr = math.sqrt(dx * dx + dy * dy)
    local angErr = ly.needsAngle and math.abs(Game.angleDiff(st.plateAngle, ly.targetAngle)) or 0

    local posScore = Game.clamp(1.0 - posErr / 36.0, 0, 1)
    local angScore = ly.needsAngle and Game.clamp(1.0 - angErr / 75.0, 0, 1) or 1.0

    -- Non-linear optical snap curve so focus feels crisp right near alignment
    st.resonance = (posScore * angScore) ^ 1.35
    st.inLockZone = (posErr <= ly.tolPos) and (angErr <= ly.tolAngle)
end

-- Move / rotate the movable optical transparency plate
function Game.update(st, dt, moveX, moveY, crankDelta, isDocked)
    if st.verdictReady or st.solved then return end
    st.time = st.time + dt
    if st.statusTimer > 0 then
        st.statusTimer = math.max(0, st.statusTimer - dt)
    end

    local ly = st.def.layers[st.layerIdx]
    -- Automatic Vernier Fine-Tuning: gear down smoothly near focus for surgical optical alignment!
    local vernier = 1.0
    if st.resonance > 0.65 then
        local t = Game.clamp((st.resonance - 0.65) / 0.35, 0, 1)
        vernier = 1.0 - t * 0.60 -- 1.0x cruising -> 0.40x vernier micro-adjustment
    end
    local slideSpeed = 38.0 * vernier
    local crankScale = 0.65 * vernier

    if math.abs(moveX or 0) > 0.05 or math.abs(moveY or 0) > 0.05 then
        st.plateX = Game.clamp(st.plateX + (moveX or 0) * slideSpeed * dt, -28, 28)
        st.plateY = Game.clamp(st.plateY + (moveY or 0) * slideSpeed * dt, -24, 24)
    end

    if ly.needsAngle and (not isDocked) and math.abs(crankDelta or 0) > 0.05 then
        st.plateAngle = Game.wrapAngle(st.plateAngle + crankDelta * crankScale)
        Game.pushEvent(st, "crank_tick", { delta = crankDelta, res = st.resonance })
    end

    local wasLocked = st.inLockZone
    Game.recomputeResonance(st)
    if st.inLockZone and not wasLocked then
        Game.pushEvent(st, "focus_ping")
    end
end

-- Clamp / Stamp current optical plate via [B]
function Game.clampPlate(st)
    if st.verdictReady or st.solved then return false end
    local ly = st.def.layers[st.layerIdx]

    if st.inLockZone then
        -- Snap cleanly to exact optical lock and archive clue
        st.plateX = ly.targetX
        st.plateY = ly.targetY
        st.plateAngle = ly.targetAngle
        st.resonance = 1.0
        table.insert(st.clampedClues, ly.clueText)
        Game.pushEvent(st, "clamp_lock")

        if st.layerIdx < #st.def.layers then
            Game.loadLayer(st, st.layerIdx + 1)
        else
            st.verdictReady = true
            Game.setStatus(st, "ALL PLATES DECODED! FILE VERDICT.", 3.0)
        end
        return true
    else
        Game.setStatus(st, "OUT OF FOCUS - ALIGN PLATES!", 2.0)
        Game.pushEvent(st, "clamp_miss")
        return false
    end
end

-- Submit Detective Case Verdict
function Game.submitVerdict(st, choiceIdx)
    if not st.verdictReady or st.solved then return false end
    if choiceIdx == st.def.answerIdx then
        st.solved = true
        Game.pushEvent(st, "case_solved")
        return true
    else
        st.wrongGuesses = st.wrongGuesses + 1
        Game.pushEvent(st, "clamp_miss")
        return false
    end
end

return Game
