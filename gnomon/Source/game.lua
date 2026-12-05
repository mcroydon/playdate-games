-- Core Simulation Engine for GNOMON (Sundial Shadow-Stealth)
-- Tight tactical tuning: blistering sunlight, Shard-powered Lunar Eclipse,
-- Solar Braziers (light-wells that pierce shadow), and alert-chasing Sun-Sentinels.

import "shadow_math"
import "levels"

Game = {}

local PLAYER_SPEED = 84
local PLAYER_RADIUS = 6
local UMBRA_DRAIN_RATE = 195     -- ~0.51s max tolerance in blistering sunlight (no brute-force sprinting!)
local UMBRA_RECOVER_RATE = 56    -- deliberate shade recovery
local ECLIPSE_DURATION = 1.45    -- crisp tactical burst (~120px dash), fueled ONLY by Moon Shards!

local function cloneArray(src)
    local out = {}
    for i, item in ipairs(src or {}) do
        local copy = {}
        for k, v in pairs(item) do
            copy[k] = v
        end
        out[i] = copy
    end
    return out
end

function Game.newLevelState(levelIdxOrDef)
    local idx, def
    if type(levelIdxOrDef) == "table" then
        def = levelIdxOrDef
        idx = def.floorIdx or 1
    else
        idx = ShadowMath.clamp(levelIdxOrDef or 1, 1, #Levels.DATA)
        def = Levels.DATA[idx]
    end

    local sentinels = {}
    for i, s in ipairs(def.sentinels or {}) do
        local wps = {}
        for j, wp in ipairs(s.waypoints) do
            wps[j] = { x = wp.x, y = wp.y }
        end
        local nextIdx = (#wps >= 2) and 2 or 1
        local initAngle = ShadowMath.wrapAngle(math.deg(math.atan(wps[nextIdx].x - s.x, -(wps[nextIdx].y - s.y))))
        sentinels[i] = {
            x = s.x,
            y = s.y,
            r = s.r or 8,
            height = s.height or 44,
            speed = s.speed or 44,
            visionRange = s.visionRange or 98,
            visionHalfAngle = s.visionHalfAngle or 30,
            waypoints = wps,
            wpIndex = nextIdx,
            facing = initAngle,
            inShade = false,
            alert = 0, -- 0..100
            investigateX = nil,
            investigateY = nil,
            investigateTimer = 0,
        }
    end

    local seals = {}
    for i, sl in ipairs(def.seals or {}) do
        seals[i] = { x = sl.x, y = sl.y, collected = false }
    end

    local shards = {}
    for i, sh in ipairs(def.shards or {}) do
        shards[i] = { x = sh.x, y = sh.y, collected = false }
    end

    local gates = cloneArray(def.gates)
    for _, g in ipairs(gates) do
        g.isOpen = ShadowMath.angleInArc(def.startSun, g.openStart, g.openEnd)
    end

    local braziers = cloneArray(def.braziers)

    local st = {
        levelIdx = idx,
        def = def,
        time = 0,
        sunAngle = def.startSun,
        sunLocked = false,
        eclipseTimer = 0,
        eclipseEnergy = def.startEclipse or 0, -- Shard-powered! No free passive recharge
        eclipseUsed = false,
        screenShake = 0,
        player = {
            x = def.spawn.x,
            y = def.spawn.y,
            r = PLAYER_RADIUS,
            vx = 0,
            vy = 0,
            facingX = 1,
            facingY = 0,
            umbra = 100,
            minUmbra = 100,
            inShadow = true,
            trail = {},
            trailTimer = 0,
            sizzleTimer = 0,
        },
        casters = cloneArray(def.casters),
        braziers = braziers,
        seals = seals,
        sealsCollected = 0,
        shards = shards,
        gates = gates,
        sentinels = sentinels,
        goal = { x = def.goal.x, y = def.goal.y, r = def.goal.r or 15 },
        goalOpen = (#seals == 0),
        events = {},
        cleared = false,
        failed = false,
        failReason = nil,
    }

    st.player.inShadow = Game.isPointInShadow(st, st.player.x, st.player.y, false)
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

function Game.getSolidObstacles(st)
    local obs = {}
    for _, c in ipairs(st.casters) do
        obs[#obs + 1] = c
    end
    for _, g in ipairs(st.gates) do
        if not g.isOpen then
            obs[#obs + 1] = g
        end
    end
    -- Solar Brazier pedestals are solid tiny center plinths
    for _, b in ipairs(st.braziers) do
        obs[#obs + 1] = { kind = "circle", x = b.x, y = b.y, r = 6, solid = true }
    end
    return obs
end

-- Exact analytic point-in-shadow test across braziers, monoliths, gates, sentinels & shrine
function Game.isPointInShadow(st, px, py, ignoreSentinels)
    -- Lunar Eclipse snuffs both sunlight AND Solar Braziers briefly!
    if st.eclipseTimer > 0 then
        return true
    end

    -- Shrine Goal Alcove is always a sacred dark shelter
    local g = st.goal
    if ShadowMath.distSq(px, py, g.x, g.y) <= (g.r + 2) * (g.r + 2) then
        return true
    end

    -- Solar Braziers burn away cast shadows inside their light-well radius!
    for _, b in ipairs(st.braziers) do
        if ShadowMath.distSq(px, py, b.x, b.y) <= (b.lightR * b.lightR) then
            return false
        end
    end

    local sdx, sdy = ShadowMath.shadowDir(st.sunAngle)

    for _, c in ipairs(st.casters) do
        if ShadowMath.isPointInCasterShadow(px, py, c, sdx, sdy) then
            return true
        end
    end

    for _, gate in ipairs(st.gates) do
        if not gate.isOpen and ShadowMath.isPointInCasterShadow(px, py, gate, sdx, sdy) then
            return true
        end
    end

    if not ignoreSentinels then
        for _, s in ipairs(st.sentinels) do
            local sCaster = { kind = "circle", x = s.x, y = s.y, r = s.r, height = s.height }
            if ShadowMath.isPointInCasterShadow(px, py, sCaster, sdx, sdy) then
                return true
            end
        end
    end

    return false
end

-- Trigger Lunar Eclipse ([B] button) — requires 100% charge from Moon Shard!
function Game.triggerEclipse(st)
    if st.eclipseTimer > 0 then return false end
    if st.eclipseEnergy < 99.5 then
        Game.pushEvent(st, "deny")
        return false
    end
    st.eclipseEnergy = 0
    st.eclipseTimer = ECLIPSE_DURATION
    st.eclipseUsed = true
    st.screenShake = 4
    Game.pushEvent(st, "eclipse_start")
    return true
end

function Game.update(st, dt, moveX, moveY, crankDelta, crankDocked)
    if st.cleared or st.failed then return end

    st.time = st.time + dt
    st.sunLocked = crankDocked or false

    if st.screenShake > 0 then
        st.screenShake = math.max(0, st.screenShake - dt * 16)
    end

    -- 1. Rotate Sun via Playdate Crank (unless docked / Solar Lock)
    if not st.sunLocked and math.abs(crankDelta or 0) > 0.01 then
        st.sunAngle = ShadowMath.wrapAngle(st.sunAngle + crankDelta * 0.85)
    end

    -- 2. Update Lunar Eclipse timer (no free passive recharge!)
    local wasEclipse = st.eclipseTimer > 0
    if st.eclipseTimer > 0 then
        st.eclipseTimer = math.max(0, st.eclipseTimer - dt)
        if st.eclipseTimer == 0 and wasEclipse then
            Game.pushEvent(st, "eclipse_end")
        end
    end

    -- 3. Update Solar-Arc Gates
    for _, gate in ipairs(st.gates) do
        local nowOpen = ShadowMath.angleInArc(st.sunAngle, gate.openStart, gate.openEnd)
        if nowOpen ~= gate.isOpen then
            gate.isOpen = nowOpen
            Game.pushEvent(st, nowOpen and "gate_open" or "gate_close")
        end
    end

    -- 4. Move Player & Resolve Collisions
    local p = st.player
    local mLen = math.sqrt(moveX * moveX + moveY * moveY)
    if mLen > 1 then
        moveX = moveX / mLen
        moveY = moveY / mLen
    end

    p.vx = moveX * PLAYER_SPEED
    p.vy = moveY * PLAYER_SPEED
    if mLen > 0.1 then
        p.facingX = moveX
        p.facingY = moveY
    end

    p.x = p.x + p.vx * dt
    p.y = p.y + p.vy * dt

    p.x = ShadowMath.clamp(p.x, Levels.COURT_X + p.r + 1, Levels.COURT_X + Levels.COURT_W - p.r - 1)
    p.y = ShadowMath.clamp(p.y, Levels.COURT_Y + p.r + 1, Levels.COURT_Y + Levels.COURT_H - p.r - 1)

    local solids = Game.getSolidObstacles(st)
    for _, ob in ipairs(solids) do
        if ob.kind == "circle" then
            p.x, p.y = ShadowMath.resolveCircleCircle(p.x, p.y, p.r, ob.x, ob.y, ob.r)
        else
            p.x, p.y = ShadowMath.resolveCircleRect(p.x, p.y, p.r, ob.x, ob.y, ob.w, ob.h)
        end
    end

    -- Footstep scarf trail
    p.trailTimer = p.trailTimer + dt
    if mLen > 0.1 and p.trailTimer >= 0.08 then
        p.trailTimer = 0
        table.insert(p.trail, { x = p.x, y = p.y, life = 0.40 })
        if #p.trail > 7 then table.remove(p.trail, 1) end
    end
    for i = #p.trail, 1, -1 do
        p.trail[i].life = p.trail[i].life - dt
        if p.trail[i].life <= 0 then table.remove(p.trail, i) end
    end

    -- 5. Evaluate Shadow vs Blistering Sunlight Exposure
    p.inShadow = Game.isPointInShadow(st, p.x, p.y, false)

    if p.inShadow then
        p.umbra = math.min(100, p.umbra + UMBRA_RECOVER_RATE * dt)
        p.sizzleTimer = 0
    else
        p.umbra = math.max(0, p.umbra - UMBRA_DRAIN_RATE * dt)
        if p.umbra < p.minUmbra then p.minUmbra = p.umbra end
        p.sizzleTimer = p.sizzleTimer - dt
        if p.sizzleTimer <= 0 then
            p.sizzleTimer = 0.11
            Game.pushEvent(st, "sun_burn")
        end
        if p.umbra <= 0 then
            st.failed = true
            st.failReason = "CONSUMED BY SUNLIGHT"
            st.screenShake = 8
            Game.pushEvent(st, "fail")
            return
        end
    end

    -- 6. Collect Sun-Seals & Moon Shards
    for _, sl in ipairs(st.seals) do
        if not sl.collected and ShadowMath.distSq(p.x, p.y, sl.x, sl.y) <= (p.r + 9) * (p.r + 9) then
            sl.collected = true
            st.sealsCollected = st.sealsCollected + 1
            Game.pushEvent(st, "seal_get")
            if st.sealsCollected >= #st.seals then
                st.goalOpen = true
                Game.pushEvent(st, "shrine_open")
            end
        end
    end

    for _, sh in ipairs(st.shards) do
        if not sh.collected and ShadowMath.distSq(p.x, p.y, sh.x, sh.y) <= (p.r + 9) * (p.r + 9) then
            sh.collected = true
            st.eclipseEnergy = 100
            p.umbra = math.min(100, p.umbra + 40)
            Game.pushEvent(st, "shard_get")
        end
    end

    -- 7. Update Patrolling & Investigating Sun-Sentinels
    for _, s in ipairs(st.sentinels) do
        s.inShade = Game.isPointInShadow(st, s.x, s.y, true)

        if st.eclipseTimer <= 0 then
            local effRange = s.inShade and (s.visionRange * 0.42) or s.visionRange
            local distToPlayer = ShadowMath.dist(s.x, s.y, p.x, p.y)

            local spotted = false
            if distToPlayer < (s.r + p.r + 2) then
                spotted = true
            elseif distToPlayer <= effRange then
                local brgToPlayer = ShadowMath.wrapAngle(math.deg(math.atan(p.x - s.x, -(p.y - s.y))))
                local diff = math.abs(ShadowMath.angleDiff(s.facing, brgToPlayer))
                if diff <= s.visionHalfAngle then
                    if (not p.inShadow or distToPlayer < 34)
                        and ShadowMath.hasLineOfSight(s.x, s.y, p.x, p.y, solids)
                    then
                        spotted = true
                    end
                end
            end

            if spotted then
                local rate = (not p.inShadow or distToPlayer < 24) and 380 or 175
                s.alert = math.min(100, s.alert + rate * dt)
                s.investigateX = p.x
                s.investigateY = p.y
                s.investigateTimer = 2.0
                if s.alert >= 100 then
                    st.failed = true
                    st.failReason = "SEEN BY A SUN-SENTINEL"
                    st.screenShake = 8
                    Game.pushEvent(st, "sentinel_catch")
                    return
                end
            else
                s.alert = math.max(0, s.alert - 45 * dt)
                if s.investigateTimer > 0 then
                    s.investigateTimer = math.max(0, s.investigateTimer - dt)
                end
            end

            -- Movement: surge toward last glimpsed spot if alerted, otherwise patrol waypoints!
            if s.investigateTimer > 0 and s.alert >= 25 and s.investigateX then
                local dx = s.investigateX - s.x
                local dy = s.investigateY - s.y
                local d = math.sqrt(dx * dx + dy * dy)
                if d > 4 then
                    local nx = s.x + (dx / d) * math.min(d, s.speed * 1.35 * dt)
                    local ny = s.y + (dy / d) * math.min(d, s.speed * 1.35 * dt)
                    -- Don't walk through solid walls while chasing
                    for _, ob in ipairs(solids) do
                        if ob.kind == "circle" then
                            nx, ny = ShadowMath.resolveCircleCircle(nx, ny, s.r, ob.x, ob.y, ob.r)
                        else
                            nx, ny = ShadowMath.resolveCircleRect(nx, ny, s.r, ob.x, ob.y, ob.w, ob.h)
                        end
                    end
                    s.x, s.y = nx, ny
                    s.facing = ShadowMath.wrapAngle(math.deg(math.atan(dx, -dy)))
                end
            else
                local wp = s.waypoints[s.wpIndex]
                if wp then
                    local dx = wp.x - s.x
                    local dy = wp.y - s.y
                    local d = math.sqrt(dx * dx + dy * dy)
                    if d < 3 then
                        s.wpIndex = (s.wpIndex % #s.waypoints) + 1
                    else
                        local step = math.min(d, s.speed * dt)
                        s.x = s.x + (dx / d) * step
                        s.y = s.y + (dy / d) * step
                        s.facing = ShadowMath.wrapAngle(math.deg(math.atan(dx, -dy)))
                    end
                end
            end
        end
    end

    -- 8. Check Shrine Gate Completion!
    if st.goalOpen then
        local g = st.goal
        if ShadowMath.distSq(p.x, p.y, g.x, g.y) <= (g.r + p.r - 2) * (g.r + p.r - 2) then
            st.cleared = true
            Game.pushEvent(st, "level_clear")
        end
    end
end

return Game
