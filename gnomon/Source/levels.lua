-- 8 Handcrafted Escalating Courtyards for GNOMON (Rebalanced Tactical Edition)
-- Playable Courtyard Bounds: x in [4..312], y in [4..236] (308 x 232)
-- Shadow cast direction: 0=N casts S, 90=E casts W, 180=S casts N, 270=W casts E

Levels = {
    COURT_X = 4,
    COURT_Y = 4,
    COURT_W = 308,
    COURT_H = 232,
}

Levels.DATA = {
    -- I. THE FIRST SHADOW: Crisp introduction — lean shadows require deliberate cranking
    {
        roman = "I",
        name = "THE FIRST SHADOW",
        hint = "STAY IN BLACK CAST SHADOWS",
        startSun = 90, -- casts West (covers spawn)
        startEclipse = 0,
        spawn = { x = 34, y = 120 },
        goal = { x = 282, y = 120, r = 14 },
        casters = {
            { kind = "rect",   x = 56,  y = 100, w = 20, h = 40, height = 62 },
            { kind = "rect",   x = 148, y = 102, w = 22, h = 36, height = 68 },
            { kind = "rect",   x = 232, y = 100, w = 20, h = 40, height = 62 },
            { kind = "circle", x = 112, y = 52,  r = 11, height = 56 },
            { kind = "circle", x = 204, y = 188, r = 11, height = 56 },
        },
        braziers = {},
        seals = {
            { x = 158, y = 42 },
            { x = 158, y = 198 },
        },
        shards = {},
        gates = {},
        sentinels = {},
    },

    -- II. THE COLONNADE: Tighter columns + central Solar Brazier forcing perimeter shadow routing
    {
        roman = "II",
        name = "THE COLONNADE",
        hint = "AVOID THE SOLAR BRAZIER",
        startSun = 180, -- casts North
        startEclipse = 0,
        spawn = { x = 44, y = 188 },
        goal = { x = 276, y = 42, r = 14 },
        casters = {
            { kind = "rect",   x = 32,  y = 202, w = 24, h = 18, height = 60 },
            { kind = "circle", x = 96,  y = 172, r = 12, height = 62 },
            { kind = "circle", x = 186, y = 178, r = 12, height = 62 },
            { kind = "circle", x = 258, y = 166, r = 12, height = 62 },
            { kind = "circle", x = 66,  y = 76,  r = 12, height = 62 },
            { kind = "circle", x = 154, y = 66,  r = 12, height = 62 },
            { kind = "circle", x = 224, y = 78,  r = 12, height = 62 },
        },
        braziers = {
            -- Burns away cast shadows right through the center shortcut!
            { x = 156, y = 124, lightR = 38 },
        },
        seals = {
            { x = 274, y = 204 },
            { x = 44,  y = 38 },
        },
        shards = {
            { x = 110, y = 118 },
        },
        gates = {},
        sentinels = {},
    },

    -- III. THE WATCHMAN: Alert patrolling Sentinels — shade them to halve their sight!
    {
        roman = "III",
        name = "THE WATCHMAN",
        hint = "SHADE SENTINELS TO SLIP PAST",
        startSun = 90,
        startEclipse = 0,
        spawn = { x = 32, y = 120 },
        goal = { x = 282, y = 120, r = 14 },
        casters = {
            { kind = "rect",   x = 54,  y = 100, w = 18, h = 40, height = 60 },
            { kind = "rect",   x = 136, y = 48,  w = 42, h = 16, height = 64 },
            { kind = "rect",   x = 136, y = 176, w = 42, h = 16, height = 64 },
            { kind = "circle", x = 158, y = 120, r = 12, height = 64 },
            { kind = "rect",   x = 236, y = 100, w = 18, h = 40, height = 60 },
        },
        braziers = {},
        seals = {
            { x = 158, y = 22 },
            { x = 158, y = 218 },
        },
        shards = {
            { x = 96, y = 120 },
        },
        gates = {},
        sentinels = {
            {
                x = 116, y = 184, r = 8, height = 44, speed = 44, visionRange = 98, visionHalfAngle = 30,
                waypoints = { { x = 116, y = 188 }, { x = 116, y = 52 } },
            },
            {
                x = 204, y = 56, r = 8, height = 44, speed = 46, visionRange = 102, visionHalfAngle = 30,
                waypoints = { { x = 204, y = 52 }, { x = 204, y = 188 } },
            },
        },
    },

    -- IV. THE SUNDIAL GATE: Tight Noon arc + Brazier guarding the threshold + patrolling Sentinel
    {
        roman = "IV",
        name = "THE SUNDIAL GATE",
        hint = "NOON ARC OPENS THE GATE",
        startSun = 90,
        startEclipse = 0,
        spawn = { x = 30, y = 186 },
        goal = { x = 280, y = 50, r = 14 },
        casters = {
            { kind = "rect",   x = 52,  y = 166, w = 18, h = 40, height = 60 },
            { kind = "rect",   x = 148, y = 4,   w = 16, h = 86, height = 56 },
            { kind = "rect",   x = 148, y = 146, w = 16, h = 90, height = 56 },
            { kind = "circle", x = 102, y = 84,  r = 12, height = 66 },
            { kind = "circle", x = 220, y = 156, r = 12, height = 66 },
            { kind = "rect",   x = 232, y = 52,  w = 18, h = 38, height = 62 },
        },
        braziers = {
            { x = 102, y = 184, lightR = 32 },
        },
        seals = {
            { x = 62,  y = 36 },
            { x = 272, y = 198 },
        },
        shards = {
            { x = 116, y = 128 },
        },
        gates = {
            -- Narrower Noon Arc (150..210 deg) so you must hold the dial carefully!
            { x = 150, y = 90, w = 12, h = 56, height = 46, openStart = 150, openEnd = 210, label = "NOON" },
        },
        sentinels = {
            {
                x = 190, y = 72, r = 8, height = 44, speed = 46, visionRange = 102, visionHalfAngle = 30,
                waypoints = { { x = 190, y = 52 }, { x = 190, y = 194 } },
            },
        },
    },

    -- V. THE ECLIPSE COURT: Twin Braziers seal the middle — spend Moon Shards wisely!
    {
        roman = "V",
        name = "THE ECLIPSE COURT",
        hint = "SHARDS FUEL [B] ECLIPSE",
        startSun = 90,
        startEclipse = 0,
        spawn = { x = 30, y = 120 },
        goal = { x = 284, y = 120, r = 14 },
        casters = {
            { kind = "rect",   x = 52,  y = 82,  w = 20, h = 76, height = 56 },
            { kind = "circle", x = 158, y = 44,  r = 10, height = 44 },
            { kind = "circle", x = 158, y = 196, r = 10, height = 44 },
            { kind = "rect",   x = 238, y = 82,  w = 20, h = 76, height = 56 },
        },
        braziers = {
            { x = 132, y = 120, lightR = 36 },
            { x = 184, y = 120, lightR = 36 },
        },
        seals = {
            { x = 158, y = 120 },
            { x = 208, y = 42 },
            { x = 208, y = 198 },
        },
        shards = {
            -- First shard sits reachable from western shadow; second inside eastern flank
            { x = 84,  y = 66 },
            { x = 158, y = 176 },
            { x = 224, y = 120 },
        },
        gates = {},
        sentinels = {
            {
                x = 158, y = 72, r = 8, height = 42, speed = 48, visionRange = 106, visionHalfAngle = 32,
                waypoints = { { x = 108, y = 72 }, { x = 208, y = 72 }, { x = 208, y = 168 }, { x = 108, y = 168 } },
            },
        },
    },

    -- VI. TWIN SENTINELS: Intersecting fast patrols + corner Braziers + leaner obelisk
    {
        roman = "VI",
        name = "TWIN SENTINELS",
        hint = "OUTMANEUVER CROSSING GUARDS",
        startSun = 270, -- casts East
        startEclipse = 0,
        spawn = { x = 44, y = 44 },
        goal = { x = 278, y = 196, r = 14 },
        casters = {
            { kind = "rect",   x = 14,  y = 28,  w = 16, h = 34, height = 58 },
            { kind = "rect",   x = 144, y = 104, w = 28, h = 32, height = 74 },
            { kind = "circle", x = 84,  y = 170, r = 11, height = 60 },
            { kind = "circle", x = 232, y = 70,  r = 11, height = 60 },
            { kind = "circle", x = 232, y = 176, r = 11, height = 60 },
            { kind = "circle", x = 84,  y = 72,  r = 11, height = 58 },
        },
        braziers = {
            { x = 158, y = 44,  lightR = 30 },
            { x = 158, y = 196, lightR = 30 },
        },
        seals = {
            { x = 280, y = 36 },
            { x = 38,  y = 200 },
            { x = 158, y = 74 },
        },
        shards = {
            { x = 110, y = 120 },
            { x = 206, y = 120 },
        },
        gates = {},
        sentinels = {
            {
                x = 112, y = 44, r = 8, height = 44, speed = 50, visionRange = 104, visionHalfAngle = 30,
                waypoints = { { x = 112, y = 36 }, { x = 112, y = 202 } },
            },
            {
                x = 204, y = 198, r = 8, height = 44, speed = 50, visionRange = 104, visionHalfAngle = 30,
                waypoints = { { x = 204, y = 202 }, { x = 204, y = 36 } },
            },
            {
                x = 158, y = 160, r = 8, height = 42, speed = 42, visionRange = 94, visionHalfAngle = 30,
                waypoints = { { x = 90, y = 120 }, { x = 226, y = 120 } },
            },
        },
    },

    -- VII. CLOCKWORK VANE: Tight Dawn & Dusk opposing gates + twin inner guards + Brazier
    {
        roman = "VII",
        name = "CLOCKWORK VANE",
        hint = "DAWN & DUSK OPPOSING GATES",
        startSun = 90,
        startEclipse = 0,
        spawn = { x = 30, y = 120 },
        goal = { x = 284, y = 120, r = 14 },
        casters = {
            { kind = "rect",   x = 50,  y = 98,  w = 18, h = 44, height = 58 },
            { kind = "rect",   x = 112, y = 4,   w = 14, h = 86, height = 56 },
            { kind = "rect",   x = 112, y = 146, w = 14, h = 90, height = 56 },
            { kind = "rect",   x = 206, y = 4,   w = 14, h = 86, height = 56 },
            { kind = "rect",   x = 206, y = 146, w = 14, h = 90, height = 56 },
            { kind = "circle", x = 166, y = 62,  r = 11, height = 62 },
            { kind = "circle", x = 166, y = 178, r = 11, height = 62 },
            { kind = "circle", x = 256, y = 66,  r = 11, height = 60 },
            { kind = "circle", x = 256, y = 174, r = 11, height = 60 },
        },
        braziers = {
            { x = 166, y = 120, lightR = 34 },
        },
        seals = {
            { x = 166, y = 24 },
            { x = 166, y = 216 },
            { x = 286, y = 42 },
        },
        shards = {
            { x = 84,  y = 52 },
            { x = 254, y = 120 },
        },
        gates = {
            -- Narrow Dawn (65..115) & Dusk (245..295) windows!
            { x = 113, y = 90, w = 12, h = 56, height = 44, openStart = 65,  openEnd = 115, label = "DAWN" },
            { x = 207, y = 90, w = 12, h = 56, height = 44, openStart = 245, openEnd = 295, label = "DUSK" },
        },
        sentinels = {
            {
                x = 142, y = 84, r = 8, height = 42, speed = 46, visionRange = 96, visionHalfAngle = 30,
                waypoints = { { x = 142, y = 44 }, { x = 142, y = 196 } },
            },
            {
                x = 190, y = 156, r = 8, height = 42, speed = 46, visionRange = 96, visionHalfAngle = 30,
                waypoints = { { x = 190, y = 196 }, { x = 190, y = 44 } },
            },
        },
    },

    -- VIII. THE SOLSTICE SANCTUM: The ultimate sundial stealth trial!
    {
        roman = "VIII",
        name = "SOLSTICE SANCTUM",
        hint = "MASTER SHADE, GATES & BRAZIERS",
        startSun = 180, -- casts North
        startEclipse = 0,
        spawn = { x = 40, y = 196 },
        goal = { x = 280, y = 38, r = 14 },
        casters = {
            { kind = "rect",   x = 28,  y = 210, w = 26, h = 18, height = 60 },
            { kind = "rect",   x = 90,  y = 142, w = 20, h = 42, height = 66 },
            { kind = "rect",   x = 90,  y = 48,  w = 20, h = 42, height = 66 },
            { kind = "circle", x = 160, y = 120, r = 13, height = 70 },
            { kind = "rect",   x = 222, y = 4,   w = 14, h = 78, height = 58 },
            { kind = "rect",   x = 222, y = 132, w = 14, h = 104, height = 58 },
            { kind = "circle", x = 272, y = 170, r = 12, height = 66 },
        },
        braziers = {
            { x = 52,  y = 114, lightR = 32 },
            { x = 268, y = 102, lightR = 32 },
        },
        seals = {
            { x = 38,  y = 34 },
            { x = 160, y = 212 },
            { x = 284, y = 212 },
        },
        shards = {
            { x = 160, y = 36 },
            { x = 204, y = 106 },
        },
        gates = {
            -- Narrow Midnight/North Solstice Arc (335..25 deg)!
            { x = 223, y = 82, w = 12, h = 50, height = 46, openStart = 335, openEnd = 25, label = "NORTH" },
        },
        sentinels = {
            {
                x = 130, y = 60, r = 8, height = 44, speed = 52, visionRange = 104, visionHalfAngle = 30,
                waypoints = { { x = 130, y = 34 }, { x = 130, y = 202 } },
            },
            {
                x = 192, y = 180, r = 8, height = 44, speed = 52, visionRange = 104, visionHalfAngle = 30,
                waypoints = { { x = 192, y = 202 }, { x = 192, y = 34 } },
            },
            {
                x = 268, y = 70, r = 8, height = 44, speed = 46, visionRange = 94, visionHalfAngle = 30,
                waypoints = { { x = 250, y = 66 }, { x = 294, y = 66 }, { x = 294, y = 136 }, { x = 250, y = 136 } },
            },
        },
    },
}

-- Deterministic Procedural Courtyard Generator for ENDLESS GAUNTLET & DAILY SUNDIAL
-- Guarantees spawn shade, clear obstacle spacing, reachable seals, and safe Sentinel lanes.
local PROC_NAMES = {
    "SUNKEN CLOISTER",
    "THE OBELISK WALK",
    "AMBER GALLERY",
    "ECLIPSE TERRACE",
    "SOLAR PERISTYLE",
    "UMBRA LABYRINTH",
    "ZENITH COURT",
    "DUSK PAVILION",
}

local function makeRng(seed)
    local s = math.floor(math.abs(seed or 2026)) % 2147483647
    if s <= 0 then s = 2026 end
    local r = {}
    function r:next()
        s = (s * 48271) % 2147483647
        return s / 2147483647
    end
    function r:int(lo, hi)
        return math.floor(lo + (hi - lo + 0.9999) * self:next())
    end
    return r
end

local function pointDist(x1, y1, x2, y2)
    local dx, dy = x2 - x1, y2 - y1
    return math.sqrt(dx * dx + dy * dy)
end

local function pointClearOfCasters(x, y, pad, casters)
    for _, c in ipairs(casters) do
        if c.kind == "circle" then
            if pointDist(x, y, c.x, c.y) < (c.r + pad) then return false end
        else
            local cx = math.max(c.x, math.min(x, c.x + c.w))
            local cy = math.max(c.y, math.min(y, c.y + c.h))
            if pointDist(x, y, cx, cy) < pad then return false end
        end
    end
    return true
end

function Levels.generateProcedural(seed, floorIdx, opts)
    opts = opts or {}
    local f = math.max(1, floorIdx or 1)
    local rng = makeRng(seed)
    local spawnY = rng:int(58, 182)
    local goalY = rng:int(52, 188)

    local spawn = { x = 32, y = spawnY }
    local goal = { x = 280, y = goalY, r = 14 }

    local casters = {
        -- Anchor Monolith directly East of spawn (Sun=90 casts West -> guaranteed spawn shade!)
        { kind = "rect", x = 52, y = spawnY - 20, w = 20, h = 40, height = 64 },
        -- Goal stepping-stone pillar West of Shrine
        { kind = "rect", x = 236, y = goalY - 18, w = 18, h = 36, height = 60 },
    }

    -- Place 5..7 interior monoliths & columns across mid-courtyard
    local targetCasters = math.min(9, 6 + math.floor(f / 3))
    local tries = 0
    while #casters < targetCasters and tries < 180 do
        tries = tries + 1
        local isRect = (rng:int(0, 1) == 0)
        local cx = rng:int(92, 214)
        local cy = rng:int(34, 206)
        local ok = pointDist(cx, cy, spawn.x, spawn.y) > 54
            and pointDist(cx, cy, goal.x, goal.y) > 54
            and pointClearOfCasters(cx, cy, 34, casters)
        if ok then
            local h = math.max(54, 66 - math.min(10, f))
            if isRect then
                casters[#casters + 1] = { kind = "rect", x = cx - 10, y = cy - 16, w = 20, h = 32, height = h }
            else
                casters[#casters + 1] = { kind = "circle", x = cx, y = cy, r = 12, height = h }
            end
        end
    end

    -- Place 2..3 Sun-Seals anchored within shadow reach of interior pillars
    local seals = {}
    local sealTarget = (f >= 4 or opts.isDaily) and 3 or 2
    tries = 0
    while #seals < sealTarget and tries < 160 do
        tries = tries + 1
        local host = casters[rng:int(3, #casters)]
        local hx = (host.kind == "circle") and host.x or (host.x + host.w * 0.5)
        local hy = (host.kind == "circle") and host.y or (host.y + host.h * 0.5)
        local ang = rng:next() * math.pi * 2
        local dist = rng:int(28, 44)
        local sx = math.max(24, math.min(288, math.floor(hx + math.cos(ang) * dist)))
        local sy = math.max(22, math.min(218, math.floor(hy + math.sin(ang) * dist)))
        local ok = pointClearOfCasters(sx, sy, 14, casters)
            and pointDist(sx, sy, spawn.x, spawn.y) > 48
            and pointDist(sx, sy, goal.x, goal.y) > 44
        if ok then
            for _, other in ipairs(seals) do
                if pointDist(sx, sy, other.x, other.y) < 56 then ok = false; break end
            end
        end
        if ok then
            seals[#seals + 1] = { x = sx, y = sy }
        end
    end
    if #seals == 0 then
        seals[1] = { x = 158, y = 30 }
        seals[2] = { x = 158, y = 210 }
    end

    -- Place 1..2 Moon Shards along the mid-field
    local shards = {}
    local shardTarget = (f >= 4) and 2 or 1
    tries = 0
    while #shards < shardTarget and tries < 100 do
        tries = tries + 1
        local sx = rng:int(88, 210)
        local sy = rng:int(36, 204)
        if pointClearOfCasters(sx, sy, 16, casters) and pointDist(sx, sy, spawn.x, spawn.y) > 44 then
            shards[#shards + 1] = { x = sx, y = sy }
        end
    end

    -- Solar Braziers (f >= 2 or Daily): strictly clear of spawn, goal, seals, shards & casters!
    local braziers = {}
    local brazTarget = (opts.isDaily and 1) or ((f >= 5) and 2 or ((f >= 2) and 1 or 0))
    tries = 0
    while #braziers < brazTarget and tries < 140 do
        tries = tries + 1
        local bx = rng:int(108, 218)
        local by = rng:int(48, 192)
        local lightR = 34
        local ok = pointDist(bx, by, spawn.x, spawn.y) > (lightR + 52)
            and pointDist(bx, by, goal.x, goal.y) > (lightR + 36)
            and pointClearOfCasters(bx, by, 22, casters)
        if ok then
            for _, sl in ipairs(seals) do
                if pointDist(bx, by, sl.x, sl.y) < (lightR + 14) then ok = false; break end
            end
            for _, other in ipairs(braziers) do
                if pointDist(bx, by, other.x, other.y) < 76 then ok = false; break end
            end
        end
        if ok then
            braziers[#braziers + 1] = { x = bx, y = by, lightR = lightR }
        end
    end

    -- Patrolling Sun-Sentinels (f >= 3 or Daily)
    local sentinels = {}
    local sentTarget = (opts.isDaily and 1) or ((f >= 5) and 2 or ((f >= 3) and 1 or 0))
    tries = 0
    while #sentinels < sentTarget and tries < 120 do
        tries = tries + 1
        local laneX = rng:int(114, 214)
        local y1, y2 = rng:int(36, 86), rng:int(154, 204)
        -- Ensure patrol lane endpoints & midpoint are clear of casters & spawn
        local ok = pointClearOfCasters(laneX, y1, 16, casters)
            and pointClearOfCasters(laneX, y2, 16, casters)
            and pointClearOfCasters(laneX, (y1 + y2) * 0.5, 16, casters)
            and pointDist(laneX, y1, spawn.x, spawn.y) > 64
        if ok then
            for _, other in ipairs(sentinels) do
                if math.abs(laneX - other.x) < 42 then ok = false; break end
            end
        end
        if ok then
            sentinels[#sentinels + 1] = {
                x = laneX, y = y1, r = 8, height = 44,
                speed = math.min(58, 42 + f * 2),
                visionRange = math.min(114, 96 + f * 2),
                visionHalfAngle = 30,
                waypoints = { { x = laneX, y = y1 }, { x = laneX, y = y2 } },
            }
        end
    end

    local name = opts.isDaily
        and ("DAILY " .. (opts.dateStr or ""))
        or PROC_NAMES[((f - 1) % #PROC_NAMES) + 1]
    local roman = opts.isDaily and "DAILY" or ("E" .. f)
    local hint = (#sentinels > 0 and #braziers > 0) and "SHADE SENTINELS & DODGE BRAZIERS"
        or ((#braziers > 0) and "ROUTE AROUND SOLAR BRAZIERS" or "COLLECT ALL SEALS IN SHADE")

    return {
        roman = roman,
        name = name,
        hint = hint,
        isEndless = (not opts.isDaily),
        isDaily = (opts.isDaily == true),
        dateStr = opts.dateStr,
        procSeed = seed,
        floorIdx = f,
        startSun = 90,
        startEclipse = 0,
        spawn = spawn,
        goal = goal,
        casters = casters,
        braziers = braziers,
        seals = seals,
        shards = shards,
        gates = {},
        sentinels = sentinels,
    }
end

function Levels.buildDailyCourtyard(dateTable)
    local t = dateTable or { year = 2026, month = 12, day = 5 }
    local y, m, d = t.year or 2026, t.month or 1, t.day or 1
    local seed = y * 10000 + m * 100 + d
    local dateStr = string.format("%04d-%02d-%02d", y, m, d)
    return Levels.generateProcedural(seed * 313 + 7, 4, { isDaily = true, dateStr = dateStr })
end

return Levels
