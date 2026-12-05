-- Math & Nautical Bearing Utilities for Dead Reckoning
-- Bearing convention: 0 deg = North (-Y), 90 deg = East (+X), 180 deg = South (+Y), 270 deg = West (-X)

MathUtil = {}

function MathUtil.clamp(val, minVal, maxVal)
    if val < minVal then return minVal end
    if val > maxVal then return maxVal end
    return val
end

function MathUtil.lerp(a, b, t)
    return a + (b - a) * t
end

function MathUtil.wrapAngle(deg)
    local a = deg % 360
    if a < 0 then a = a + 360 end
    return a
end

-- Shortest signed angular difference from a to b in [-180, 180]
function MathUtil.angleDiff(a, b)
    local d = (b - a + 180) % 360 - 180
    if d < -180 then d = d + 360 end
    return d
end

-- Unit vector from nautical bearing (degrees)
function MathUtil.bearingToVec(deg)
    local r = math.rad(deg)
    return math.sin(r), -math.cos(r)
end

-- Nautical bearing (0..360) from delta vector (dx, dy)
function MathUtil.vecToBearing(dx, dy)
    if dx == 0 and dy == 0 then return 0 end
    return MathUtil.wrapAngle(math.deg(math.atan(dx, -dy)))
end

function MathUtil.dist(x1, y1, x2, y2)
    local dx = x2 - x1
    local dy = y2 - y1
    return math.sqrt(dx * dx + dy * dy)
end

function MathUtil.distSq(x1, y1, x2, y2)
    local dx = x2 - x1
    local dy = y2 - y1
    return dx * dx + dy * dy
end

function MathUtil.bearingToCompassText(deg)
    local dirs = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }
    local idx = math.floor(((MathUtil.wrapAngle(deg) + 22.5) % 360) / 45) + 1
    return dirs[idx]
end

-- Deterministic LCG PRNG so voyages can be seeded and replayed
function MathUtil.newRNG(seed)
    local state = math.floor(math.abs(seed or 1337)) % 2147483647
    if state == 0 then state = 1337 end
    local rng = {}

    function rng:nextFloat()
        state = (state * 48271) % 2147483647
        return state / 2147483647
    end

    function rng:range(minVal, maxVal)
        return minVal + (maxVal - minVal) * self:nextFloat()
    end

    function rng:int(minVal, maxVal)
        return math.floor(self:range(minVal, maxVal + 0.9999))
    end

    function rng:pick(list)
        return list[self:int(1, #list)]
    end

    return rng
end

return MathUtil
