-- Exact 2D Extruded Shadow Geometry & Collision Math for GNOMON
-- Sun azimuth convention: 0 deg = North (top), 90 deg = East (right), 180 = South, 270 = West.
-- Shadows cast directly OPPOSITE the sun vector.

ShadowMath = {}

function ShadowMath.clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

function ShadowMath.wrapAngle(deg)
    local a = deg % 360
    if a < 0 then a = a + 360 end
    return a
end

function ShadowMath.angleDiff(a, b)
    local d = (b - a + 180) % 360 - 180
    if d < -180 then d = d + 180 end
    return d
end

-- Check if angle `deg` lies within arc [startDeg, endDeg] (handles 360 wrap)
function ShadowMath.angleInArc(deg, startDeg, endDeg)
    local a = ShadowMath.wrapAngle(deg)
    local s = ShadowMath.wrapAngle(startDeg)
    local e = ShadowMath.wrapAngle(endDeg)
    if s <= e then
        return a >= s and a <= e
    else
        return a >= s or a <= e
    end
end

-- Shadow cast unit vector for a given sun azimuth (points opposite the sun)
function ShadowMath.shadowDir(sunAngleDeg)
    local r = math.rad(sunAngleDeg)
    -- Sun direction is (sin r, -cos r); shadow points opposite: (-sin r, cos r)
    return -math.sin(r), math.cos(r)
end

-- Sun icon direction on sundial (points toward sun)
function ShadowMath.sunDir(sunAngleDeg)
    local r = math.rad(sunAngleDeg)
    return math.sin(r), -math.cos(r)
end

function ShadowMath.distSq(x1, y1, x2, y2)
    local dx = x2 - x1
    local dy = y2 - y1
    return dx * dx + dy * dy
end

function ShadowMath.dist(x1, y1, x2, y2)
    return math.sqrt(ShadowMath.distSq(x1, y1, x2, y2))
end

-- Distance squared from point (px, py) to line segment (ax, ay)-(bx, by)
function ShadowMath.pointToSegmentDistSq(px, py, ax, ay, bx, by)
    local abx = bx - ax
    local aby = by - ay
    local lenSq = abx * abx + aby * aby
    if lenSq < 1e-6 then
        return ShadowMath.distSq(px, py, ax, ay)
    end
    local t = ((px - ax) * abx + (py - ay) * aby) / lenSq
    t = ShadowMath.clamp(t, 0, 1)
    local cx = ax + abx * t
    local cy = ay + aby * t
    return ShadowMath.distSq(px, py, cx, cy)
end

-- Compute the 6-vertex convex polygon of a rectangle extruded by (vx, vy).
-- Returns flat array {x1, y1, x2, y2, ...} in consistent winding order for gfx.fillPolygon.
function ShadowMath.extrudeRectPolygon(x, y, w, h, vx, vy)
    local x2 = x + w
    local y2 = y + h
    if math.abs(vx) < 0.01 and math.abs(vy) < 0.01 then
        return { x, y, x2, y, x2, y2, x, y2 }
    end

    if vx >= 0 and vy >= 0 then
        -- Shadow goes SE
        return {
            x, y2,
            x, y,
            x2, y,
            x2 + vx, y + vy,
            x2 + vx, y2 + vy,
            x + vx, y2 + vy,
        }
    elseif vx < 0 and vy >= 0 then
        -- Shadow goes SW
        return {
            x, y,
            x2, y,
            x2, y2,
            x2 + vx, y2 + vy,
            x + vx, y2 + vy,
            x + vx, y + vy,
        }
    elseif vx < 0 and vy < 0 then
        -- Shadow goes NW
        return {
            x2, y,
            x2, y2,
            x, y2,
            x + vx, y2 + vy,
            x + vx, y + vy,
            x2 + vx, y + vy,
        }
    else
        -- Shadow goes NE (vx >= 0 and vy < 0)
        return {
            x2, y2,
            x, y2,
            x, y,
            x + vx, y + vy,
            x2 + vx, y + vy,
            x2 + vx, y2 + vy,
        }
    end
end

-- Exact point-in-convex-polygon test (works for both CW and CCW polygons)
function ShadowMath.pointInConvexPoly(px, py, poly)
    local n = #poly // 2
    if n < 3 then return false end
    local sign = 0
    for i = 0, n - 1 do
        local x1 = poly[i * 2 + 1]
        local y1 = poly[i * 2 + 2]
        local j = (i + 1) % n
        local x2 = poly[j * 2 + 1]
        local y2 = poly[j * 2 + 2]
        local cross = (x2 - x1) * (py - y1) - (y2 - y1) * (px - x1)
        if math.abs(cross) > 1e-5 then
            if sign == 0 then
                sign = cross > 0 and 1 or -1
            elseif (cross > 0 and sign < 0) or (cross < 0 and sign > 0) then
                return false
            end
        end
    end
    return true
end

-- Compute 4-vertex quad connecting a circle at (cx, cy, r) to (cx+vx, cy+vy, r)
function ShadowMath.extrudeCircleQuad(cx, cy, r, vx, vy)
    local len = math.sqrt(vx * vx + vy * vy)
    if len < 0.01 then return nil end
    local nx = -vy / len * r
    local ny = vx / len * r
    return {
        cx + nx, cy + ny,
        cx - nx, cy - ny,
        cx + vx - nx, cy + vy - ny,
        cx + vx + nx, cy + vy + ny,
    }
end

-- Exact point-in-shadow test for a single caster (rect or circle)
function ShadowMath.isPointInCasterShadow(px, py, caster, sdx, sdy)
    local h = caster.height or 0
    if h <= 0 then return false end
    local vx = sdx * h
    local vy = sdy * h

    if caster.kind == "circle" then
        local dSq = ShadowMath.pointToSegmentDistSq(px, py, caster.x, caster.y, caster.x + vx, caster.y + vy)
        local r = caster.r + 1.0 -- generous 1px edge grace for crisp feel
        return dSq <= r * r
    else
        local poly = ShadowMath.extrudeRectPolygon(caster.x, caster.y, caster.w, caster.h, vx, vy)
        return ShadowMath.pointInConvexPoly(px, py, poly)
    end
end

-- Resolve circle (px, py, pr) collision against solid AABB (rx, ry, rw, rh)
function ShadowMath.resolveCircleRect(px, py, pr, rx, ry, rw, rh)
    local closestX = ShadowMath.clamp(px, rx, rx + rw)
    local closestY = ShadowMath.clamp(py, ry, ry + rh)
    local dx = px - closestX
    local dy = py - closestY
    local dSq = dx * dx + dy * dy
    if dSq < pr * pr then
        local d = math.sqrt(dSq)
        if d > 1e-4 then
            local push = pr - d
            return px + (dx / d) * push, py + (dy / d) * push, true
        else
            -- Center inside rect: push out along nearest edge
            local left = math.abs(px - rx)
            local right = math.abs((rx + rw) - px)
            local top = math.abs(py - ry)
            local bot = math.abs((ry + rh) - py)
            local m = math.min(left, right, top, bot)
            if m == left then return rx - pr, py, true
            elseif m == right then return rx + rw + pr, py, true
            elseif m == top then return px, ry - pr, true
            else return px, ry + rh + pr, true end
        end
    end
    return px, py, false
end

-- Resolve circle (px, py, pr) collision against solid circle (cx, cy, cr)
function ShadowMath.resolveCircleCircle(px, py, pr, cx, cy, cr)
    local dx = px - cx
    local dy = py - cy
    local minD = pr + cr
    local dSq = dx * dx + dy * dy
    if dSq < minD * minD then
        local d = math.sqrt(dSq)
        if d > 1e-4 then
            local push = minD - d
            return px + (dx / d) * push, py + (dy / d) * push, true
        else
            return px + minD, py, true
        end
    end
    return px, py, false
end

-- Line of sight check against solid rectangles/circles (for Sentinel vision cones!)
function ShadowMath.hasLineOfSight(ax, ay, bx, by, obstacles)
    for _, ob in ipairs(obstacles) do
        if ob.solid ~= false then
            if ob.kind == "circle" then
                local dSq = ShadowMath.pointToSegmentDistSq(ob.x, ob.y, ax, ay, bx, by)
                if dSq < (ob.r - 1) * (ob.r - 1) then
                    return false
                end
            else
                -- Sample-free slab ray-AABB check
                local dx = bx - ax
                local dy = by - ay
                local tmin, tmax = 0.0, 1.0
                if math.abs(dx) < 1e-6 then
                    if ax < ob.x or ax > ob.x + ob.w then goto continue_ob end
                else
                    local tx1 = (ob.x - ax) / dx
                    local tx2 = (ob.x + ob.w - ax) / dx
                    if tx1 > tx2 then tx1, tx2 = tx2, tx1 end
                    tmin = math.max(tmin, tx1)
                    tmax = math.min(tmax, tx2)
                end
                if math.abs(dy) < 1e-6 then
                    if ay < ob.y or ay > ob.y + ob.h then goto continue_ob end
                else
                    local ty1 = (ob.y - ay) / dy
                    local ty2 = (ob.y + ob.h - ay) / dy
                    if ty1 > ty2 then ty1, ty2 = ty2, ty1 end
                    tmin = math.max(tmin, ty1)
                    tmax = math.min(tmax, ty2)
                end
                if tmin <= tmax and tmax >= 0 and tmin <= 1 then
                    return false
                end
            end
        end
        ::continue_ob::
    end
    return true
end

return ShadowMath
