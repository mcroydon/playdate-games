-- Core 50 FPS Centrifugal Tether-Whip Physics & Wave Engine for BOLO
-- Pure Lua (zero Playdate SDK dependencies) for deterministic unit testing.

Bolo = {}

Bolo.ARENA_X = 4
Bolo.ARENA_Y = 4
Bolo.ARENA_W = 308
Bolo.ARENA_H = 232
Bolo.ARENA_CX = Bolo.ARENA_X + Bolo.ARENA_W / 2
Bolo.ARENA_CY = Bolo.ARENA_Y + Bolo.ARENA_H / 2

Bolo.PLAYER_RADIUS = 8
Bolo.PLAYER_SPEED = 88
Bolo.TETHER_MIN = 28
Bolo.TETHER_MAX = 58
Bolo.CATCH_RADIUS = 38
Bolo.PARRY_RADIUS = 72
Bolo.PARRY_COOLDOWN = 0.60

Bolo.DAILY_MODS = {
    { id = "overclock", name = "OVERCLOCK",    desc = "1.25x spin & fast foes" },
    { id = "snipers",   name = "SNIPER STORM", desc = "Heavy sniper fire - parry!" },
    { id = "boss_rush", name = "BOSS RUSH",    desc = "Reactor Boss every 2 waves" },
    { id = "glass",     name = "GLASS HULL",   desc = "2 Hull, +50% score boost" },
    { id = "orb_surge", name = "ORB SURGE",    desc = "Extra plasma orbs on field" },
}

function Bolo.getDailyInfo(dateTable)
    local t = dateTable or { year = 2026, month = 12, day = 5 }
    local y = t.year or 2026
    local m = t.month or 1
    local d = t.day or 1
    local seed = y * 10000 + m * 100 + d
    local dateStr = string.format("%04d-%02d-%02d", y, m, d)
    local modIdx = ((seed % #Bolo.DAILY_MODS) + 1)
    return {
        seed = seed,
        dateStr = dateStr,
        mod = Bolo.DAILY_MODS[modIdx],
    }
end

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function normAngleDeg(a)
    a = a % 360
    if a < 0 then a = a + 360 end
    return a
end

local function angleDiffDeg(a, b)
    local d = ((a - b + 180) % 360) - 180
    return d
end

local function distSq(x1, y1, x2, y2)
    local dx = x2 - x1
    local dy = y2 - y1
    return dx * dx + dy * dy
end

-- Deterministic LCG for reproducible waves & tests
local function newRng(seed)
    local s = (seed or 1337) % 2147483647
    if s <= 0 then s = 1337 end
    local r = { state = s }
    function r:next()
        self.state = (self.state * 48271) % 2147483647
        return self.state / 2147483647
    end
    function r:range(lo, hi)
        return lo + self:next() * (hi - lo)
    end
    function r:int(lo, hi)
        return math.floor(self:range(lo, hi + 0.9999))
    end
    return r
end

function Bolo.new(opts)
    opts = opts or {}
    local g = {
        mode = "TITLE",       -- "TITLE", "PLAYING", "MANUAL", "GAMEOVER"
        prevMode = "TITLE",
        spinMode = opts.spinMode or "crank", -- "crank" or "auto"
        audioEnabled = (opts.audioEnabled ~= false),
        reduceFlashing = opts.reduceFlashing or false,

        bestScore = opts.bestScore or 0,
        bestWave = opts.bestWave or 1,
        dailyBestScore = opts.dailyBestScore or 0,
        dailyBestWave = opts.dailyBestWave or 0,
        dailyBestDate = opts.dailyBestDate or "",
        todayInfo = Bolo.getDailyInfo(opts.dateTable),
        titleSelect = "ARCADE", -- "ARCADE" or "DAILY"
        isDaily = false,
        dailyMod = nil,
        rng = newRng(opts.seed or 4219),

        time = 0,
        manualScroll = 0,
        events = {},

        -- Run state
        score = 0,
        wave = 1,
        combo = 1,
        comboTimer = 0,
        killsInWave = 0,
        waveQuota = 6,
        waveBannerTimer = 0,
        waveBannerText = "",
        spawnTimer = 0.6,
        orbTimer = 0.5,

        -- Juice timers
        hitStop = 0,
        shakeTimer = 0,
        shakeMag = 0,
        invertFlash = 0,

        -- Player & Tether
        px = Bolo.ARENA_CX,
        py = Bolo.ARENA_CY + 30,
        hull = 3,
        maxHull = 3,
        invulnTimer = 0,

        tetherAngle = -90,    -- degrees
        tetherLen = Bolo.TETHER_MIN,
        spinVel = 0,          -- deg/s
        lastSpinDir = 1,      -- +1 CW, -1 CCW
        autoSpinSpeed = 200,
        autoSpinHold = 0,
        peakSpinDir = 0,
        peakSpinTimer = 0,
        reverseAccum = 0,

        catching = false,
        latched = nil,        -- { kind = "orb"|"bolt", color = 1, caughtTime = 0 }
        tipX = Bolo.ARENA_CX,
        tipY = Bolo.ARENA_CY + 30 - Bolo.TETHER_MIN,

        parryTimer = 0,
        parryCooldown = 0,

        -- Entities
        orbs = {},            -- drifting friendly plasma orbs
        shots = {},           -- launched player kinetic payloads
        enemies = {},         -- Seekers, Cruisers, Snipers
        bolts = {},           -- enemy projectiles (catchable & parryable!)
        boss = nil,           -- Reactor Core Boss (Waves 3, 6, 9...)
        particles = {},
        popups = {},
    }
    Bolo.updateTip(g)
    return g
end

function Bolo.pushEvent(g, kind, payload)
    g.events[#g.events + 1] = { kind = kind, data = payload }
end

function Bolo.drainEvents(g)
    local out = g.events
    g.events = {}
    return out
end

function Bolo.updateTip(g)
    local rad = math.rad(g.tetherAngle)
    g.tipX = g.px + math.cos(rad) * g.tetherLen
    g.tipY = g.py + math.sin(rad) * g.tetherLen
end

function Bolo.getChargeInfo(g)
    local speed = math.abs(g.spinVel)
    local ratio = clamp(speed / 540, 0, 1)
    local tier = 1
    local label = "NORM"
    if ratio >= 0.80 then
        tier = 3
        label = "MAX!"
    elseif ratio >= 0.42 then
        tier = 2
        label = "CHRG"
    end
    return ratio, tier, label
end

-- Exact physical launch tangent unit vector at current tether angle & spin direction
function Bolo.getTangentVector(g)
    local dir = g.lastSpinDir
    if math.abs(g.spinVel) >= 15 then
        dir = (g.spinVel >= 0) and 1 or -1
    end
    local rad = math.rad(g.tetherAngle) + dir * (math.pi / 2)
    return math.cos(rad), math.sin(rad), dir
end

function Bolo.addParticles(g, x, y, count, speedMin, speedMax, life)
    for _ = 1, count do
        if #g.particles >= 56 then break end
        local a = g.rng:range(0, math.pi * 2)
        local spd = g.rng:range(speedMin or 40, speedMax or 140)
        g.particles[#g.particles + 1] = {
            x = x, y = y,
            vx = math.cos(a) * spd,
            vy = math.sin(a) * spd,
            life = life or g.rng:range(0.18, 0.38),
            maxLife = life or 0.35,
            size = (g.rng:next() < 0.4) and 3 or 2,
        }
    end
end

function Bolo.addPopup(g, x, y, text)
    if #g.popups >= 10 then table.remove(g.popups, 1) end
    g.popups[#g.popups + 1] = {
        x = clamp(x, Bolo.ARENA_X + 24, Bolo.ARENA_X + Bolo.ARENA_W - 28),
        y = clamp(y, Bolo.ARENA_Y + 14, Bolo.ARENA_Y + Bolo.ARENA_H - 12),
        text = text,
        life = 0.72,
    }
end

function Bolo.triggerShake(g, mag, duration)
    if g.reduceFlashing then return end
    if mag >= g.shakeMag then
        g.shakeMag = mag
        g.shakeTimer = math.max(g.shakeTimer, duration or 0.14)
    end
end

function Bolo.spawnOrb(g, x, y)
    if #g.orbs >= 4 then return end
    local ox = x or g.rng:range(Bolo.ARENA_X + 26, Bolo.ARENA_X + Bolo.ARENA_W - 26)
    local oy = y or g.rng:range(Bolo.ARENA_Y + 26, Bolo.ARENA_Y + Bolo.ARENA_H - 26)
    -- Keep off boss center if boss active
    if g.boss and distSq(ox, oy, g.boss.x, g.boss.y) < 56 * 56 then
        ox = Bolo.ARENA_X + ((ox < Bolo.ARENA_CX) and 36 or (Bolo.ARENA_W - 36))
    end
    local a = g.rng:range(0, math.pi * 2)
    local spd = g.rng:range(16, 30)
    g.orbs[#g.orbs + 1] = {
        x = ox, y = oy,
        vx = math.cos(a) * spd,
        vy = math.sin(a) * spd,
        r = 6,
        pulse = g.rng:range(0, 6.28),
    }
end

function Bolo.setupWave(g, waveNum)
    g.wave = waveNum
    g.killsInWave = 0
    g.enemies = {}
    g.bolts = {}
    g.boss = nil

    local bossEvery = (g.isDaily and g.dailyMod and g.dailyMod.id == "boss_rush") and 2 or 3
    if waveNum % bossEvery == 0 then
        -- REACTOR CORE BOSS WAVE
        local hp = 6 + math.floor(waveNum * 1.2)
        g.boss = {
            x = Bolo.ARENA_CX,
            y = Bolo.ARENA_CY - 8,
            r = 22,
            shieldR = 38,
            hp = hp,
            maxHp = hp,
            shieldAngle = 0,
            shieldSpeed = 48 + waveNum * 4, -- deg/s
            fireTimer = 1.4,
            hitFlash = 0,
            phase = 1,
        }
        g.waveQuota = 1
        g.waveBannerText = "WAVE " .. waveNum .. " - REACTOR CORE"
        g.waveBannerTimer = 2.0
        -- Ensure player isn't sitting on top of the reactor
        if distSq(g.px, g.py, g.boss.x, g.boss.y) < 62 * 62 then
            g.py = Bolo.ARENA_Y + Bolo.ARENA_H - 36
            g.px = Bolo.ARENA_CX
        end
        Bolo.pushEvent(g, "boss_spawn", { wave = waveNum })
    else
        g.waveQuota = 5 + waveNum * 2
        g.waveBannerText = "WAVE " .. waveNum
        g.waveBannerTimer = 1.6
        Bolo.pushEvent(g, "wave_start", { wave = waveNum })
    end

    -- Ensure at least 2 plasma orbs are ready on wave start
    while #g.orbs < 2 do
        Bolo.spawnOrb(g)
    end
    g.spawnTimer = 0.75
end

function Bolo.startRun(g, seed, isDaily, dateTable)
    g.isDaily = (isDaily == true)
    if g.isDaily then
        local info = Bolo.getDailyInfo(dateTable or g.todayInfo and nil)
        if dateTable then
            g.todayInfo = info
        else
            info = g.todayInfo or Bolo.getDailyInfo()
        end
        g.dailyMod = info.mod
        g.rng = newRng(info.seed)
        if g.dailyBestDate ~= info.dateStr then
            g.dailyBestDate = info.dateStr
            g.dailyBestScore = 0
            g.dailyBestWave = 0
        end
    else
        g.dailyMod = nil
        if seed then g.rng = newRng(seed) end
    end

    g.mode = "PLAYING"
    g.score = 0
    g.wave = 1
    g.combo = 1
    g.comboTimer = 0
    g.hitStop = 0
    g.shakeTimer = 0
    g.shakeMag = 0
    g.invertFlash = 0

    g.px = Bolo.ARENA_CX
    g.py = Bolo.ARENA_CY + 28
    g.maxHull = (g.isDaily and g.dailyMod and g.dailyMod.id == "glass") and 2 or 3
    g.hull = g.maxHull
    g.invulnTimer = 0

    g.tetherAngle = -90
    g.tetherLen = Bolo.TETHER_MIN
    g.spinVel = 0
    g.lastSpinDir = 1
    g.autoSpinSpeed = 200
    g.autoSpinHold = 0
    g.peakSpinDir = 0
    g.peakSpinTimer = 0
    g.reverseAccum = 0

    g.catching = false
    g.latched = nil
    g.parryTimer = 0
    g.parryCooldown = 0

    g.orbs = {}
    g.shots = {}
    g.enemies = {}
    g.bolts = {}
    g.boss = nil
    g.particles = {}
    g.popups = {}

    Bolo.updateTip(g)
    Bolo.setupWave(g, 1)
    Bolo.pushEvent(g, "start", {})
end

function Bolo.addScore(g, basePts, x, y)
    local mult = (g.isDaily and g.dailyMod and g.dailyMod.id == "glass") and 1.5 or 1.0
    local gained = math.floor(basePts * g.combo * mult + 0.5)
    g.score = g.score + gained
    if g.isDaily then
        if g.score > g.dailyBestScore then g.dailyBestScore = g.score end
        if g.wave > g.dailyBestWave then g.dailyBestWave = g.wave end
    else
        if g.score > g.bestScore then g.bestScore = g.score end
        if g.wave > g.bestWave then g.bestWave = g.wave end
    end
    g.combo = math.min(8, g.combo + 1)
    g.comboTimer = 4.2
    if x and y then
        Bolo.addPopup(g, x, y, "+" .. gained)
    end
end

function Bolo.spawnEnemy(g)
    local side = g.rng:int(1, 4)
    local x, y
    local pad = 12
    if side == 1 then
        x = g.rng:range(Bolo.ARENA_X + pad, Bolo.ARENA_X + Bolo.ARENA_W - pad)
        y = Bolo.ARENA_Y + pad
    elseif side == 2 then
        x = g.rng:range(Bolo.ARENA_X + pad, Bolo.ARENA_X + Bolo.ARENA_W - pad)
        y = Bolo.ARENA_Y + Bolo.ARENA_H - pad
    elseif side == 3 then
        x = Bolo.ARENA_X + pad
        y = g.rng:range(Bolo.ARENA_Y + pad, Bolo.ARENA_Y + Bolo.ARENA_H - pad)
    else
        x = Bolo.ARENA_X + Bolo.ARENA_W - pad
        y = g.rng:range(Bolo.ARENA_Y + pad, Bolo.ARENA_Y + Bolo.ARENA_H - pad)
    end
    -- Don't spawn right on player
    if distSq(x, y, g.px, g.py) < 64 * 64 then
        x = (g.px < Bolo.ARENA_CX) and (Bolo.ARENA_X + Bolo.ARENA_W - pad) or (Bolo.ARENA_X + pad)
    end

    local roll = g.rng:next()
    local kind = "seeker"
    local isSniperStorm = (g.isDaily and g.dailyMod and g.dailyMod.id == "snipers")
    if isSniperStorm and roll > 0.45 then
        kind = "sniper"
    elseif g.wave >= 2 and roll > 0.68 then
        kind = "sniper"
    elseif g.wave >= 2 and roll > 0.42 then
        kind = "cruiser"
    end
    local spdBoost = (g.isDaily and g.dailyMod and g.dailyMod.id == "overclock") and 1.15 or 1.0

    if kind == "seeker" then
        g.enemies[#g.enemies + 1] = {
            kind = "seeker",
            x = x, y = y, vx = 0, vy = 0,
            r = 8, hp = 1, maxHp = 1, armored = false,
            speed = (40 + math.min(28, g.wave * 3.5)) * spdBoost,
            angle = 0, hitFlash = 0, points = 100,
        }
    elseif kind == "cruiser" then
        g.enemies[#g.enemies + 1] = {
            kind = "cruiser",
            x = x, y = y, vx = 0, vy = 0,
            r = 11, hp = 2, maxHp = 2, armored = true,
            speed = (24 + math.min(18, g.wave * 2)) * spdBoost,
            angle = 0, hitFlash = 0, points = 250,
        }
    else
        -- Sniper turret anchors slightly inside border
        x = clamp(x, Bolo.ARENA_X + 20, Bolo.ARENA_X + Bolo.ARENA_W - 20)
        y = clamp(y, Bolo.ARENA_Y + 20, Bolo.ARENA_Y + Bolo.ARENA_H - 20)
        g.enemies[#g.enemies + 1] = {
            kind = "sniper",
            x = x, y = y, vx = 0, vy = 0,
            r = 9, hp = 1, maxHp = 1, armored = false,
            speed = 12,
            fireTimer = g.rng:range(1.1, 1.9),
            angle = 0, hitFlash = 0, points = 180,
        }
    end
end

function Bolo.triggerParry(g)
    if g.parryCooldown > 0 then return false end
    g.parryTimer = 0.26
    g.parryCooldown = Bolo.PARRY_COOLDOWN
    local reflected = 0

    for i = #g.bolts, 1, -1 do
        local b = g.bolts[i]
        if distSq(b.x, b.y, g.px, g.py) <= Bolo.PARRY_RADIUS * Bolo.PARRY_RADIUS then
            -- Turn enemy bolt into a CHARGED friendly slingshot heading back at sender/nearest foe
            local tx, ty = -b.vx, -b.vy
            local mag = math.sqrt(tx * tx + ty * ty)
            if mag < 1 then tx, ty, mag = 1, 0, 1 end
            tx, ty = tx / mag, ty / mag

            -- Aim assist slightly toward boss or nearest enemy
            local target = g.boss
            local bestD = 999999
            if not target then
                for _, e in ipairs(g.enemies) do
                    local d = distSq(b.x, b.y, e.x, e.y)
                    if d < bestD then bestD = d; target = e end
                end
            end
            if target then
                local dx, dy = target.x - b.x, target.y - b.y
                local dm = math.sqrt(dx * dx + dy * dy)
                if dm > 1 then tx, ty = dx / dm, dy / dm end
            end

            g.shots[#g.shots + 1] = {
                x = b.x, y = b.y,
                vx = tx * 360, vy = ty * 360,
                r = 7, dmg = 2, pierce = 2, armorBreak = true,
                tier = 2, life = 1.6, hitIds = {},
            }
            Bolo.addParticles(g, b.x, b.y, 6, 60, 140, 0.22)
            table.remove(g.bolts, i)
            reflected = reflected + 1
        end
    end

    -- Knock back nearby seekers
    for _, e in ipairs(g.enemies) do
        local dx, dy = e.x - g.px, e.y - g.py
        local d2 = dx * dx + dy * dy
        if d2 > 1 and d2 <= Bolo.PARRY_RADIUS * Bolo.PARRY_RADIUS then
            local d = math.sqrt(d2)
            e.x = clamp(e.x + (dx / d) * 24, Bolo.ARENA_X + 10, Bolo.ARENA_X + Bolo.ARENA_W - 10)
            e.y = clamp(e.y + (dy / d) * 24, Bolo.ARENA_Y + 10, Bolo.ARENA_Y + Bolo.ARENA_H - 10)
        end
    end

    if reflected > 0 then
        Bolo.addScore(g, 150 * reflected, g.px, g.py - 16)
        Bolo.addPopup(g, g.px, g.py - 28, "PARRY!")
        g.hitStop = 0.03
        Bolo.triggerShake(g, 3, 0.12)
        Bolo.pushEvent(g, "parry_hit", { count = reflected })
    else
        Bolo.pushEvent(g, "parry", {})
    end
    return true
end

function Bolo.releasePayload(g)
    if not g.latched then return false end
    local ratio, tier = Bolo.getChargeInfo(g)
    local vx, vy = Bolo.getTangentVector(g)
    local spd = 250 + ratio * 195
    local dmg = (tier == 3) and 3 or ((tier == 2) and 2 or 1)
    local pierce = (tier == 3) and 99 or ((tier == 2) and 3 or 1)
    local radius = (tier == 3) and 9 or ((tier == 2) and 7 or 6)

    g.shots[#g.shots + 1] = {
        x = g.tipX,
        y = g.tipY,
        vx = vx * spd,
        vy = vy * spd,
        r = radius,
        dmg = dmg,
        pierce = pierce,
        armorBreak = (tier >= 2),
        tier = tier,
        life = 1.5,
        hitIds = {},
    }
    Bolo.addParticles(g, g.tipX, g.tipY, 4 + tier * 2, 40, 110, 0.20)
    Bolo.pushEvent(g, "slingshot", { tier = tier, ratio = ratio })
    g.latched = nil
    g.autoSpinHold = 0
    return true
end

function Bolo.damagePlayer(g)
    if g.invulnTimer > 0 or g.mode ~= "PLAYING" then return end
    g.hull = g.hull - 1
    g.combo = 1
    g.comboTimer = 0
    g.invulnTimer = 1.4
    g.hitStop = 0.05
    Bolo.triggerShake(g, 5, 0.22)
    Bolo.addParticles(g, g.px, g.py, 14, 50, 160, 0.35)
    Bolo.pushEvent(g, "player_hit", { hull = g.hull })

    if g.hull <= 0 then
        g.mode = "GAMEOVER"
        if g.isDaily then
            if g.score > g.dailyBestScore then g.dailyBestScore = g.score end
            if g.wave > g.dailyBestWave then g.dailyBestWave = g.wave end
        else
            if g.score > g.bestScore then g.bestScore = g.score end
            if g.wave > g.bestWave then g.bestWave = g.wave end
        end
        Bolo.pushEvent(g, "gameover", { score = g.score, wave = g.wave, isDaily = g.isDaily })
    end
end

local function isShieldBlocking(boss, hitAngleDeg)
    -- 3 shield arcs of 56 deg each, spaced 120 deg apart
    for k = 0, 2 do
        local center = normAngleDeg(boss.shieldAngle + k * 120)
        if math.abs(angleDiffDeg(hitAngleDeg, center)) <= 28 then
            return true
        end
    end
    return false
end

function Bolo.step(g, dt, input)
    dt = math.min(dt or (1 / 50), 0.05)
    input = input or {}
    g.time = g.time + dt

    if g.mode ~= "PLAYING" then
        -- Gentle title screen background orbit animation
        g.tetherAngle = normAngleDeg(g.tetherAngle + 115 * dt)
        return
    end

    if g.hitStop > 0 then
        g.hitStop = g.hitStop - dt
        if g.hitStop > 0 then return end
    end

    if g.shakeTimer > 0 then
        g.shakeTimer = math.max(0, g.shakeTimer - dt)
        if g.shakeTimer == 0 then g.shakeMag = 0 end
    end
    if g.invertFlash > 0 then g.invertFlash = math.max(0, g.invertFlash - dt) end
    if g.invulnTimer > 0 then g.invulnTimer = math.max(0, g.invulnTimer - dt) end
    if g.parryTimer > 0 then g.parryTimer = math.max(0, g.parryTimer - dt) end
    if g.parryCooldown > 0 then g.parryCooldown = math.max(0, g.parryCooldown - dt) end
    if g.waveBannerTimer > 0 then g.waveBannerTimer = math.max(0, g.waveBannerTimer - dt) end
    if g.comboTimer > 0 then
        g.comboTimer = g.comboTimer - dt
        if g.comboTimer <= 0 then g.combo = 1 end
    end

    -- 1. Player micro-dodge movement
    local mx = input.moveX or 0
    local my = input.moveY or 0
    if mx ~= 0 and my ~= 0 then
        mx = mx * 0.7071
        my = my * 0.7071
    end
    g.px = clamp(g.px + mx * Bolo.PLAYER_SPEED * dt, Bolo.ARENA_X + 12, Bolo.ARENA_X + Bolo.ARENA_W - 12)
    g.py = clamp(g.py + my * Bolo.PLAYER_SPEED * dt, Bolo.ARENA_Y + 12, Bolo.ARENA_Y + Bolo.ARENA_H - 12)

    -- Push player outside boss shield if boss present
    if g.boss then
        local dx, dy = g.px - g.boss.x, g.py - g.boss.y
        local d = math.sqrt(dx * dx + dy * dy)
        local minD = g.boss.shieldR + Bolo.PLAYER_RADIUS + 4
        if d < minD then
            if d < 0.01 then dx, dy, d = 0, 1, 1 end
            g.px = clamp(g.boss.x + (dx / d) * minD, Bolo.ARENA_X + 12, Bolo.ARENA_X + Bolo.ARENA_W - 12)
            g.py = clamp(g.boss.y + (dy / d) * minD, Bolo.ARENA_Y + 12, Bolo.ARENA_Y + Bolo.ARENA_H - 12)
        end
    end

    -- 2. Centrifugal Tether Rotation & Yo-Yo Parry detection
    local crankDelta = input.crankDelta or 0
    if g.spinMode == "auto" then
        if g.latched then
            g.autoSpinHold = g.autoSpinHold + dt
            g.autoSpinSpeed = clamp(240 + g.autoSpinHold * 350, 240, 560)
        else
            g.autoSpinHold = 0
            g.autoSpinSpeed = 205
        end
        local delta = g.autoSpinSpeed * dt * g.lastSpinDir
        -- Allow crank nudge even in auto mode if user spins it
        if math.abs(crankDelta) > 0.5 then
            delta = crankDelta * 1.4
            g.lastSpinDir = (crankDelta >= 0) and 1 or -1
        end
        g.tetherAngle = normAngleDeg(g.tetherAngle + delta)
        g.spinVel = delta / dt
        if input.parryPressed then
            Bolo.triggerParry(g)
        end
    else
        -- Crank mode: 1.55x gearing gives crisp centrifugal whip on hardware
        local gear = (g.isDaily and g.dailyMod and g.dailyMod.id == "overclock") and 1.90 or 1.55
        local scaledDelta = crankDelta * gear
        if math.abs(scaledDelta) > 0.05 then
            g.tetherAngle = normAngleDeg(g.tetherAngle + scaledDelta)
            local instVel = scaledDelta / dt
            g.spinVel = g.spinVel + (instVel - g.spinVel) * clamp(dt * 12, 0, 1)
            local curDir = (scaledDelta >= 0) and 1 or -1
            g.lastSpinDir = curDir

            -- Track strong spin for reverse-crank Yo-Yo Parry
            if math.abs(g.spinVel) >= 180 and (g.peakSpinDir == 0 or g.peakSpinDir == curDir) then
                g.peakSpinDir = curDir
                g.peakSpinTimer = 0.22
                g.reverseAccum = 0
            elseif g.peakSpinDir ~= 0 and curDir == -g.peakSpinDir and g.peakSpinTimer > 0 then
                g.reverseAccum = g.reverseAccum + math.abs(crankDelta)
                if g.reverseAccum >= 14 then
                    Bolo.triggerParry(g)
                    g.peakSpinDir = 0
                    g.reverseAccum = 0
                end
            end
        else
            -- Smooth centrifugal momentum decay
            g.spinVel = g.spinVel * math.exp(-3.0 * dt)
            if math.abs(g.spinVel) < 4 then g.spinVel = 0 end
        end

        if g.peakSpinTimer > 0 then
            g.peakSpinTimer = g.peakSpinTimer - dt
            if g.peakSpinTimer <= 0 then
                g.peakSpinDir = 0
                g.reverseAccum = 0
            end
        end

        -- Also allow tapping A as an accessible parry trigger without chording
        if input.parryPressed then
            Bolo.triggerParry(g)
        end
    end

    -- Centrifugal stretch of tether length
    local ratio, tier = Bolo.getChargeInfo(g)
    local targetLen = Bolo.TETHER_MIN + ratio * (Bolo.TETHER_MAX - Bolo.TETHER_MIN)
    g.tetherLen = g.tetherLen + (targetLen - g.tetherLen) * clamp(dt * 11, 0, 1)
    Bolo.updateTip(g)

    -- 3. Catch (Hold B) & Slingshot (Release B)
    local holdCatch = input.holdCatch or false
    if holdCatch then
        g.catching = true
        if not g.latched then
            -- Try catching Plasma Orbs first
            for i = #g.orbs, 1, -1 do
                local o = g.orbs[i]
                if distSq(o.x, o.y, g.tipX, g.tipY) <= Bolo.CATCH_RADIUS * Bolo.CATCH_RADIUS then
                    g.latched = { kind = "orb" }
                    g.autoSpinHold = 0
                    table.remove(g.orbs, i)
                    Bolo.addParticles(g, g.tipX, g.tipY, 6, 30, 80, 0.18)
                    Bolo.pushEvent(g, "catch", { kind = "orb" })
                    break
                end
            end
        end
        if not g.latched then
            -- Try catching incoming Enemy Bolts mid-flight!
            for i = #g.bolts, 1, -1 do
                local b = g.bolts[i]
                if distSq(b.x, b.y, g.tipX, g.tipY) <= Bolo.CATCH_RADIUS * Bolo.CATCH_RADIUS then
                    g.latched = { kind = "bolt" }
                    g.autoSpinHold = 0.25 -- bonus pre-charge for bold bolt catch!
                    table.remove(g.bolts, i)
                    Bolo.addPopup(g, g.tipX, g.tipY - 8, "SNAG!")
                    Bolo.addParticles(g, g.tipX, g.tipY, 8, 40, 100, 0.20)
                    Bolo.pushEvent(g, "catch", { kind = "bolt" })
                    break
                end
            end
        end
    else
        if g.catching and g.latched then
            Bolo.releasePayload(g)
        end
        g.catching = false
    end

    -- Active SUPER-charged tethered payload can melee-clip Seekers!
    if g.latched and tier == 3 then
        for i = #g.enemies, 1, -1 do
            local e = g.enemies[i]
            if not e.armored and distSq(e.x, e.y, g.tipX, g.tipY) <= (e.r + 9) * (e.r + 9) then
                Bolo.addScore(g, e.points, e.x, e.y)
                Bolo.addParticles(g, e.x, e.y, 10, 50, 150, 0.28)
                g.killsInWave = g.killsInWave + 1
                g.hitStop = 0.025
                Bolo.triggerShake(g, 2, 0.08)
                Bolo.pushEvent(g, "enemy_kill", { kind = e.kind })
                table.remove(g.enemies, i)
            end
        end
    end

    -- 4. Update drifting Plasma Orbs & maintain minimum orb supply
    g.orbTimer = g.orbTimer - dt
    local isOrbSurge = (g.isDaily and g.dailyMod and g.dailyMod.id == "orb_surge")
    local minOrbs = isOrbSurge and 3 or 2
    local maxOrbs = isOrbSurge and 4 or 3
    if (#g.orbs + (g.latched and 1 or 0)) < minOrbs and g.orbTimer <= 0 then
        Bolo.spawnOrb(g)
        g.orbTimer = isOrbSurge and 0.9 or 1.3
    elseif #g.orbs < maxOrbs and g.orbTimer <= 0 then
        Bolo.spawnOrb(g)
        g.orbTimer = isOrbSurge and 2.2 or 3.2
    end
    for _, o in ipairs(g.orbs) do
        o.pulse = o.pulse + dt * 5
        o.x = o.x + o.vx * dt
        o.y = o.y + o.vy * dt
        if o.x < Bolo.ARENA_X + 10 or o.x > Bolo.ARENA_X + Bolo.ARENA_W - 10 then
            o.vx = -o.vx
            o.x = clamp(o.x, Bolo.ARENA_X + 10, Bolo.ARENA_X + Bolo.ARENA_W - 10)
        end
        if o.y < Bolo.ARENA_Y + 10 or o.y > Bolo.ARENA_Y + Bolo.ARENA_H - 10 then
            o.vy = -o.vy
            o.y = clamp(o.y, Bolo.ARENA_Y + 10, Bolo.ARENA_Y + Bolo.ARENA_H - 10)
        end
    end

    -- 5. Update Launched Kinetic Shots
    for i = #g.shots, 1, -1 do
        local s = g.shots[i]
        s.x = s.x + s.vx * dt
        s.y = s.y + s.vy * dt
        s.life = s.life - dt

        local dead = (s.life <= 0)
            or (s.x < Bolo.ARENA_X - 8 or s.x > Bolo.ARENA_X + Bolo.ARENA_W + 8)
            or (s.y < Bolo.ARENA_Y - 8 or s.y > Bolo.ARENA_Y + Bolo.ARENA_H + 8)

        -- Check Boss collision
        if not dead and g.boss then
            local b = g.boss
            local dx, dy = s.x - b.x, s.y - b.y
            local d = math.sqrt(dx * dx + dy * dy)
            local hitAngle = normAngleDeg(math.deg(math.atan(dy, dx)))
            -- Outer shield arc check
            if d <= b.shieldR + s.r and d >= b.r + 2 and not s.hitIds["boss_shield"] then
                if isShieldBlocking(b, hitAngle) then
                    -- Ricochet off shield!
                    local nx, ny = dx / math.max(d, 0.1), dy / math.max(d, 0.1)
                    local dot = s.vx * nx + s.vy * ny
                    if dot < 0 then
                        s.vx = s.vx - 2 * dot * nx
                        s.vy = s.vy - 2 * dot * ny
                    end
                    s.hitIds["boss_shield"] = true
                    s.life = math.min(s.life, 0.25)
                    Bolo.addParticles(g, s.x, s.y, 6, 50, 120, 0.18)
                    Bolo.pushEvent(g, "armor_clink", {})
                end
            end
            -- Reactor Core direct hit!
            if d <= b.r + s.r and not s.hitIds["boss_core"] then
                s.hitIds["boss_core"] = true
                b.hp = b.hp - s.dmg
                b.hitFlash = 0.14
                g.hitStop = 0.04
                Bolo.triggerShake(g, 4, 0.15)
                Bolo.addParticles(g, s.x, s.y, 12, 60, 160, 0.30)
                Bolo.pushEvent(g, "boss_hit", { hp = b.hp, dmg = s.dmg })
                dead = true
                if b.hp <= 0 then
                    Bolo.addScore(g, 1000, b.x, b.y)
                    Bolo.addParticles(g, b.x, b.y, 28, 70, 200, 0.55)
                    if not g.reduceFlashing then g.invertFlash = 0.18 end
                    Bolo.triggerShake(g, 6, 0.30)
                    g.boss = nil
                    g.killsInWave = g.waveQuota
                    if g.hull < g.maxHull then
                        g.hull = g.hull + 1
                        Bolo.addPopup(g, g.px, g.py - 18, "+1 HULL")
                    end
                    Bolo.pushEvent(g, "boss_kill", { wave = g.wave })
                end
            end
        end

        -- Check Enemy collisions
        if not dead then
            for j = #g.enemies, 1, -1 do
                local e = g.enemies[j]
                if not s.hitIds[e] and distSq(s.x, s.y, e.x, e.y) <= (s.r + e.r) * (s.r + e.r) then
                    s.hitIds[e] = true
                    if e.armored and not s.armorBreak then
                        -- Uncharged shot bounces off armored Cruiser!
                        Bolo.addParticles(g, s.x, s.y, 6, 40, 100, 0.18)
                        Bolo.addPopup(g, e.x, e.y - 12, "ARMOR!")
                        Bolo.pushEvent(g, "armor_clink", {})
                        dead = true
                        break
                    else
                        e.hp = e.hp - s.dmg
                        e.hitFlash = 0.12
                        s.pierce = s.pierce - 1
                        if e.hp <= 0 then
                            Bolo.addScore(g, e.points, e.x, e.y)
                            Bolo.addParticles(g, e.x, e.y, 10, 50, 150, 0.30)
                            g.killsInWave = g.killsInWave + 1
                            g.hitStop = 0.03
                            Bolo.triggerShake(g, (s.tier >= 2) and 3 or 2, 0.10)
                            Bolo.pushEvent(g, "enemy_kill", { kind = e.kind, tier = s.tier })
                            table.remove(g.enemies, j)
                        else
                            Bolo.addParticles(g, s.x, s.y, 6, 40, 110, 0.20)
                            Bolo.pushEvent(g, "enemy_hit", { kind = e.kind })
                        end
                        if s.pierce <= 0 then
                            dead = true
                            break
                        end
                    end
                end
            end
        end

        if dead then table.remove(g.shots, i) end
    end

    -- 6. Spawn & Update Enemies / Boss
    if g.boss then
        local b = g.boss
        if b.hitFlash > 0 then b.hitFlash = math.max(0, b.hitFlash - dt) end
        local speedMult = (b.hp <= b.maxHp / 2) and 1.45 or 1.0
        b.shieldAngle = normAngleDeg(b.shieldAngle + b.shieldSpeed * speedMult * dt)
        b.fireTimer = b.fireTimer - dt
        if b.fireTimer <= 0 then
            b.fireTimer = (b.hp <= b.maxHp / 2) and 1.45 or 1.95
            -- Fire 4 radial catchable bolts from open shield gaps
            for k = 0, 3 do
                local a = math.rad(b.shieldAngle + 60 + k * 90)
                g.bolts[#g.bolts + 1] = {
                    x = b.x + math.cos(a) * (b.r + 6),
                    y = b.y + math.sin(a) * (b.r + 6),
                    vx = math.cos(a) * 92,
                    vy = math.sin(a) * 92,
                    r = 4,
                    life = 4.0,
                }
            end
            Bolo.pushEvent(g, "bolt_fire", { boss = true })
        end
    else
        -- Regular wave spawning
        local remainingToSpawn = g.waveQuota - g.killsInWave - #g.enemies
        local maxConcurrent = math.min(7, 3 + math.floor(g.wave * 0.8))
        g.spawnTimer = g.spawnTimer - dt
        if remainingToSpawn > 0 and #g.enemies < maxConcurrent and g.spawnTimer <= 0 then
            Bolo.spawnEnemy(g)
            g.spawnTimer = math.max(0.55, 1.45 - g.wave * 0.08)
        end
    end

    for i = #g.enemies, 1, -1 do
        local e = g.enemies[i]
        if e.hitFlash > 0 then e.hitFlash = math.max(0, e.hitFlash - dt) end
        local dx, dy = g.px - e.x, g.py - e.y
        local d = math.sqrt(dx * dx + dy * dy)
        e.angle = math.atan(dy, dx)

        if e.kind == "seeker" or e.kind == "cruiser" then
            if d > 1 then
                e.x = e.x + (dx / d) * e.speed * dt
                e.y = e.y + (dy / d) * e.speed * dt
            end
        elseif e.kind == "sniper" then
            -- Drift gently around perimeter distance
            if d > 120 then
                e.x = e.x + (dx / d) * e.speed * dt
                e.y = e.y + (dy / d) * e.speed * dt
            end
            e.fireTimer = e.fireTimer - dt
            if e.fireTimer <= 0 then
                e.fireTimer = math.max(1.5, 2.6 - g.wave * 0.08)
                if d > 1 then
                    g.bolts[#g.bolts + 1] = {
                        x = e.x, y = e.y,
                        vx = (dx / d) * 102,
                        vy = (dy / d) * 102,
                        r = 4,
                        life = 4.0,
                    }
                    Bolo.pushEvent(g, "bolt_fire", { boss = false })
                end
            end
        end

        e.x = clamp(e.x, Bolo.ARENA_X + 10, Bolo.ARENA_X + Bolo.ARENA_W - 10)
        e.y = clamp(e.y, Bolo.ARENA_Y + 10, Bolo.ARENA_Y + Bolo.ARENA_H - 10)

        -- Player collision
        if distSq(e.x, e.y, g.px, g.py) <= (e.r + Bolo.PLAYER_RADIUS - 1) ^ 2 then
            Bolo.damagePlayer(g)
            if e.kind == "seeker" then
                table.remove(g.enemies, i)
            end
        end
    end

    -- 7. Update Enemy Bolts
    for i = #g.bolts, 1, -1 do
        local b = g.bolts[i]
        b.x = b.x + b.vx * dt
        b.y = b.y + b.vy * dt
        b.life = b.life - dt
        local out = (b.life <= 0)
            or (b.x < Bolo.ARENA_X - 4 or b.x > Bolo.ARENA_X + Bolo.ARENA_W + 4)
            or (b.y < Bolo.ARENA_Y - 4 or b.y > Bolo.ARENA_Y + Bolo.ARENA_H + 4)
        if not out and distSq(b.x, b.y, g.px, g.py) <= (b.r + Bolo.PLAYER_RADIUS - 1) ^ 2 then
            Bolo.damagePlayer(g)
            out = true
        end
        if out then table.remove(g.bolts, i) end
    end

    -- 8. Wave completion check
    if g.mode == "PLAYING" and not g.boss and g.killsInWave >= g.waveQuota and #g.enemies == 0 then
        Bolo.setupWave(g, g.wave + 1)
    end

    -- 9. Particles & Popups
    for i = #g.particles, 1, -1 do
        local p = g.particles[i]
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        p.vx = p.vx * 0.92
        p.vy = p.vy * 0.92
        p.life = p.life - dt
        if p.life <= 0 then table.remove(g.particles, i) end
    end
    for i = #g.popups, 1, -1 do
        local p = g.popups[i]
        p.y = p.y - 18 * dt
        p.life = p.life - dt
        if p.life <= 0 then table.remove(g.popups, i) end
    end
end

return Bolo
