-- 1-Bit Architectural Shadow Renderer & Brass Sundial HUD for GNOMON

Render = {
    fontMono = nil,
    fontTiny = nil,
    fontTitle = nil,
}

local function getGfx()
    return playdate.graphics
end

function Render.initFonts()
    local gfx = getGfx()
    if gfx.font and gfx.font.new then
        Render.fontMono = gfx.font.new("fonts/Roobert-9-Mono-Condensed")
        Render.fontTiny = gfx.font.new("fonts/font-rains-1x")
    end
    if gfx.getSystemFont then
        Render.fontTitle = gfx.getSystemFont(gfx.font and gfx.font.kVariantBold or nil)
    end
    if Render.fontMono and gfx.setFont then
        gfx.setFont(Render.fontMono)
    end
end

local function useMono()
    local gfx = getGfx()
    if Render.fontMono and gfx.setFont then gfx.setFont(Render.fontMono) end
end

local function useTiny()
    local gfx = getGfx()
    if Render.fontTiny and gfx.setFont then gfx.setFont(Render.fontTiny) end
end

local function useTitle()
    local gfx = getGfx()
    if Render.fontTitle and gfx.setFont then gfx.setFont(Render.fontTitle) end
end

local function drawPanel(x, y, w, h)
    local gfx = getGfx()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(x, y, w, h)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(x, y, w, h)
    gfx.drawRect(x + 2, y + 2, w - 4, h - 4)
end

local function drawHeader(x, y, w, h, text)
    local gfx = getGfx()
    useMono()
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(x, y, w, h)
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    gfx.drawTextAligned(text, x + w * 0.5, y + math.floor((h - 14) * 0.5) + 1, kTextAlignment.center)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)
end

-- Draw cast shadow of a single caster (rect or circle) in solid pure black
local function drawCasterShadow(caster, sdx, sdy)
    local gfx = getGfx()
    local h = caster.height or 0
    if h <= 0 then return end
    local vx = sdx * h
    local vy = sdy * h

    gfx.setColor(gfx.kColorBlack)
    if caster.kind == "circle" then
        local quad = ShadowMath.extrudeCircleQuad(caster.x, caster.y, caster.r, vx, vy)
        if quad then
            gfx.fillPolygon(table.unpack(quad))
        end
        gfx.fillCircleAtPoint(caster.x + vx, caster.y + vy, caster.r)
        gfx.fillCircleAtPoint(caster.x, caster.y, caster.r)
    else
        local poly = ShadowMath.extrudeRectPolygon(caster.x, caster.y, caster.w, caster.h, vx, vy)
        gfx.fillPolygon(table.unpack(poly))
    end
end

-- Draw elevated architectural rooftop (white with crisp black outline & bevel hatch)
local function drawCasterTop(caster)
    local gfx = getGfx()
    if caster.kind == "circle" then
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(caster.x, caster.y, caster.r)
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(2)
        gfx.drawCircleAtPoint(caster.x, caster.y, caster.r)
        gfx.setLineWidth(1)
        if caster.r >= 9 then
            gfx.drawCircleAtPoint(caster.x, caster.y, caster.r - 4)
        end
        gfx.fillCircleAtPoint(caster.x, caster.y, 2)
    else
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(caster.x, caster.y, caster.w, caster.h)
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(2)
        gfx.drawRect(caster.x, caster.y, caster.w, caster.h)
        gfx.setLineWidth(1)
        -- Crisp inner architectural bevel
        if caster.w >= 12 and caster.h >= 12 then
            gfx.drawRect(caster.x + 3, caster.y + 3, caster.w - 6, caster.h - 6)
            gfx.drawLine(caster.x + 3, caster.y + 3, caster.x + caster.w - 3, caster.y + caster.h - 3)
        end
    end
end

-- Draw Sentinel vision cone (clipped softly via dither wedge)
local function drawSentinelCone(s, eclipseActive)
    if eclipseActive then return end
    local gfx = getGfx()
    local range = s.inShade and (s.visionRange * 0.42) or s.visionRange
    local a1 = math.rad(s.facing - s.visionHalfAngle)
    local a2 = math.rad(s.facing + s.visionHalfAngle)
    local x1 = s.x + math.sin(a1) * range
    local y1 = s.y - math.cos(a1) * range
    local x2 = s.x + math.sin(a2) * range
    local y2 = s.y - math.cos(a2) * range

    gfx.setColor(gfx.kColorBlack)
    gfx.setDitherPattern(s.alert > 5 and 0.40 or 0.72, gfx.image.kDitherTypeBayer4x4)
    gfx.fillTriangle(s.x, s.y, x1, y1, x2, y2)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawLine(s.x, s.y, x1, y1)
    gfx.drawLine(s.x, s.y, x2, y2)
end

-- Draw Right-Side Vertical Brass Sundial Instrument Bar (x = 316..398, w = 82)
local function drawSundialHUD(st, sunModeActive)
    local gfx = getGfx()
    local hx = 316
    local hw = 82
    drawPanel(hx, 4, hw, 232)
    drawHeader(hx + 3, 7, hw - 6, 17, sunModeActive and "SUN MODE" or "SUNDIAL")

    -- Brass Sundial Rose
    local cx = hx + hw * 0.5
    local cy = 59
    local r = 27

    gfx.setColor(gfx.kColorWhite)
    gfx.fillCircleAtPoint(cx, cy, r)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(1)
    gfx.drawCircleAtPoint(cx, cy, r)
    gfx.drawCircleAtPoint(cx, cy, r - 4)

    -- 12-hour sundial ticks
    for deg = 0, 330, 30 do
        local dx, dy = ShadowMath.sunDir(deg)
        local rIn = (deg % 90 == 0) and (r - 7) or (r - 5)
        gfx.drawLine(cx + dx * rIn, cy + dy * rIn, cx + dx * r, cy + dy * r)
    end

    -- Draw Solar Gate opening arcs directly on the brass Sundial rim!
    for _, g in ipairs(st.gates) do
        local aStart = g.openStart
        local aEnd = g.openEnd
        local span = (aEnd - aStart) % 360
        if span == 0 then span = 360 end
        gfx.setLineWidth(3)
        local steps = math.max(8, math.floor(span / 8))
        local px, py
        for i = 0, steps do
            local deg = ShadowMath.wrapAngle(aStart + (span * i / steps))
            local dx, dy = ShadowMath.sunDir(deg)
            local rx, ry = cx + dx * (r - 2), cy + dy * (r - 2)
            if px then gfx.drawLine(px, py, rx, ry) end
            px, py = rx, ry
        end
        gfx.setLineWidth(1)
    end

    -- Central Gnomon Shadow Needle (points along shadowDir)
    local sdx, sdy = ShadowMath.shadowDir(st.sunAngle)
    gfx.setLineWidth(2)
    gfx.drawLine(cx, cy, cx + sdx * (r - 7), cy + sdy * (r - 7))
    gfx.setLineWidth(1)

    -- Orbiting Sun Glyph on rim
    local ux, uy = ShadowMath.sunDir(st.sunAngle)
    local sunX, sunY = cx + ux * (r - 2), cy + uy * (r - 2)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillCircleAtPoint(sunX, sunY, 5)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawCircleAtPoint(sunX, sunY, 5)
    gfx.fillCircleAtPoint(sunX, sunY, 2)

    -- Center gnomon pin
    gfx.fillCircleAtPoint(cx, cy, 3)

    -- Numeric Sun Angle / Lock Status
    useMono()
    if st.sunLocked then
        gfx.fillRect(hx + 10, 91, hw - 20, 15)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        gfx.drawTextAligned("LOCKED", cx, 92, kTextAlignment.center)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
    else
        gfx.drawTextAligned(string.format("%03d DEG", math.floor(st.sunAngle + 0.5) % 360), cx, 92, kTextAlignment.center)
    end

    -- Umbra Stability Bar
    local barX = hx + 7
    local barW = hw - 14
    gfx.drawTextAligned("UMBRA", cx, 111, kTextAlignment.center)
    gfx.drawRect(barX, 126, barW, 10)
    local umbW = math.floor((barW - 4) * (st.player.umbra / 100))
    if umbW > 0 then
        gfx.fillRect(barX + 2, 128, umbW, 6)
    end

    -- Eclipse Charge Bar (Shard-powered!)
    local eclLabel = (st.eclipseTimer > 0) and "ECLIPSE!" or ((st.eclipseEnergy >= 99.5) and "B:ECLIPSE" or "SHARD->B")
    gfx.drawTextAligned(eclLabel, cx, 142, kTextAlignment.center)
    gfx.drawRect(barX, 157, barW, 10)
    local eclRatio = (st.eclipseTimer > 0) and (st.eclipseTimer / 1.45) or (st.eclipseEnergy / 100)
    local eclW = math.floor((barW - 4) * ShadowMath.clamp(eclRatio, 0, 1))
    if eclW > 0 then
        if st.eclipseEnergy < 99.5 and st.eclipseTimer <= 0 then
            gfx.setDitherPattern(0.45, gfx.image.kDitherTypeBayer4x4)
        end
        gfx.fillRect(barX + 2, 159, eclW, 6)
        gfx.setColor(gfx.kColorBlack)
    end

    -- Seals / Shrine Status
    gfx.drawLine(hx + 7, 175, hx + hw - 7, 175)
    if st.goalOpen then
        gfx.fillRect(hx + 7, 180, hw - 14, 16)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        gfx.drawTextAligned("SHRINE!", cx, 182, kTextAlignment.center)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
    else
        gfx.drawTextAligned(string.format("SEAL %d/%d", st.sealsCollected, #st.seals), cx, 181, kTextAlignment.center)
    end

    -- Level Roman & Timer
    gfx.drawLine(hx + 7, 202, hx + hw - 7, 202)
    gfx.drawTextAligned("LVL " .. st.def.roman, cx, 205, kTextAlignment.center)
    useTiny()
    local secs = math.floor(st.time)
    gfx.drawTextAligned(string.format("%02d:%02d", secs // 60, secs % 60), cx, 222, kTextAlignment.center)
    useMono()
end

-- Main Courtyard Scene Renderer
function Render.drawGame(st, reduceFlash, sunModeActive)
    local gfx = getGfx()
    local cx, cy, cw, ch = Levels.COURT_X, Levels.COURT_Y, Levels.COURT_W, Levels.COURT_H

    -- Outer Courtyard Frame
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(cx, cy, cw, ch)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(2)
    gfx.drawRect(cx, cy, cw, ch)
    gfx.setLineWidth(1)

    -- Clip all shadow & world rendering cleanly inside courtyard
    gfx.setClipRect(cx + 1, cy + 1, cw - 2, ch - 2)

    -- Subtle sunlit flagstone markers
    for fx = cx + 24, cx + cw - 12, 28 do
        for fy = cy + 24, cy + ch - 12, 28 do
            gfx.drawPixel(fx, fy)
        end
    end

    local sdx, sdy = ShadowMath.shadowDir(st.sunAngle)

    -- LAYER 1: Cast Shadows (Pure Solid Black)
    -- Sacred Shrine Sanctuary shade
    gfx.setColor(gfx.kColorBlack)
    gfx.fillCircleAtPoint(st.goal.x, st.goal.y, st.goal.r + 2)

    for _, c in ipairs(st.casters) do
        drawCasterShadow(c, sdx, sdy)
    end
    for _, g in ipairs(st.gates) do
        if not g.isOpen then
            drawCasterShadow(g, sdx, sdy)
        end
    end
    for _, s in ipairs(st.sentinels) do
        drawCasterShadow({ kind = "circle", x = s.x, y = s.y, r = s.r, height = s.height }, sdx, sdy)
    end

    -- LAYER 1B: Solar Braziers punch pure-white light-wells right through cast black shadows!
    local eclipseActive = st.eclipseTimer > 0
    for _, b in ipairs(st.braziers or {}) do
        if not eclipseActive then
            -- Pure white radiance circle burns away cast shadow underneath!
            gfx.setColor(gfx.kColorWhite)
            gfx.fillCircleAtPoint(b.x, b.y, b.lightR)
            -- Crisp dashed solar perimeter ring
            gfx.setColor(gfx.kColorBlack)
            local segs = 18
            local rot = reduceFlash and 0 or (st.time * 0.4)
            for i = 0, segs - 1 do
                local a1 = rot + (i / segs) * math.pi * 2
                local a2 = a1 + (0.45 / segs) * math.pi * 2
                gfx.drawLine(
                    b.x + math.cos(a1) * b.lightR, b.y + math.sin(a1) * b.lightR,
                    b.x + math.cos(a2) * b.lightR, b.y + math.sin(a2) * b.lightR
                )
            end
            -- Radiant sun-spokes around altar pedestal
            for deg = 0, 315, 45 do
                local r = math.rad(deg)
                gfx.drawLine(b.x + math.cos(r) * 7, b.y + math.sin(r) * 7, b.x + math.cos(r) * 11, b.y + math.sin(r) * 11)
            end
        end
        -- Solid center brazier pedestal
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(b.x, b.y, 6)
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(2)
        gfx.drawCircleAtPoint(b.x, b.y, 6)
        gfx.setLineWidth(1)
        if not eclipseActive then
            gfx.fillCircleAtPoint(b.x, b.y, 2)
        end
    end

    -- LAYER 2: Sentinel Vision Cones
    for _, s in ipairs(st.sentinels) do
        drawSentinelCone(s, eclipseActive)
    end

    -- LAYER 3: Solid Stone Rooftops & Solar Gates
    for _, c in ipairs(st.casters) do
        drawCasterTop(c)
    end

    for _, g in ipairs(st.gates) do
        if g.isOpen then
            -- Retracted open gate threshold ticks
            gfx.setColor(gfx.kColorBlack)
            gfx.drawRect(g.x, g.y, g.w, 4)
            gfx.drawRect(g.x, g.y + g.h - 4, g.w, 4)
            gfx.setDitherPattern(0.5, gfx.image.kDitherTypeBayer4x4)
            gfx.drawLine(g.x + g.w * 0.5, g.y + 4, g.x + g.w * 0.5, g.y + g.h - 4)
            gfx.setColor(gfx.kColorBlack)
        else
            -- Locked stone solar barrier with X-hatch
            gfx.setColor(gfx.kColorWhite)
            gfx.fillRect(g.x, g.y, g.w, g.h)
            gfx.setColor(gfx.kColorBlack)
            gfx.setLineWidth(2)
            gfx.drawRect(g.x, g.y, g.w, g.h)
            gfx.setLineWidth(1)
            gfx.drawLine(g.x, g.y, g.x + g.w, g.y + g.h)
            gfx.drawLine(g.x + g.w, g.y, g.x, g.y + g.h)
        end
    end

    -- LAYER 4: Shrine Goal Portal
    local g = st.goal
    if st.goalOpen then
        local pulseR = g.r - 3 + math.sin(st.time * 6) * 2
        gfx.setColor(gfx.kColorWhite)
        gfx.setLineWidth(2)
        gfx.drawCircleAtPoint(g.x, g.y, pulseR)
        gfx.setLineWidth(1)
        gfx.drawCircleAtPoint(g.x, g.y, 4)
        -- Radiant star cross
        gfx.drawLine(g.x - 8, g.y, g.x + 8, g.y)
        gfx.drawLine(g.x, g.y - 8, g.x, g.y + 8)
    else
        -- Locked Shrine emblem (crisp white keyhole inside dark sanctuary)
        gfx.setColor(gfx.kColorWhite)
        gfx.drawCircleAtPoint(g.x, g.y, g.r - 3)
        gfx.fillCircleAtPoint(g.x, g.y - 2, 3)
        gfx.fillTriangle(g.x, g.y - 1, g.x - 3, g.y + 6, g.x + 3, g.y + 6)
    end

    -- LAYER 5: Sun-Seals & Moon Shards
    for _, sl in ipairs(st.seals) do
        if not sl.collected then
            local bob = math.sin(st.time * 4.5 + sl.x) * 1.5
            local sx, sy = sl.x, sl.y + bob
            gfx.setColor(gfx.kColorWhite)
            gfx.fillPolygon(sx, sy - 8, sx + 8, sy, sx, sy + 8, sx - 8, sy)
            gfx.setColor(gfx.kColorBlack)
            gfx.setLineWidth(2)
            gfx.drawPolygon(sx, sy - 8, sx + 8, sy, sx, sy + 8, sx - 8, sy)
            gfx.setLineWidth(1)
            gfx.fillCircleAtPoint(sx, sy, 2)
        end
    end

    for _, sh in ipairs(st.shards) do
        if not sh.collected then
            local sx, sy = sh.x, sh.y
            gfx.setColor(gfx.kColorWhite)
            gfx.fillCircleAtPoint(sx, sy, 6)
            gfx.setColor(gfx.kColorBlack)
            gfx.drawCircleAtPoint(sx, sy, 6)
            gfx.fillCircleAtPoint(sx + 2, sy - 1, 4)
        end
    end

    -- LAYER 6: Sun-Sentinels
    for _, s in ipairs(st.sentinels) do
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(s.x, s.y, s.r)
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(2)
        gfx.drawCircleAtPoint(s.x, s.y, s.r)
        gfx.setLineWidth(1)
        -- Facing eye pip
        local fx, fy = ShadowMath.sunDir(s.facing)
        gfx.fillCircleAtPoint(s.x + fx * 4, s.y + fy * 4, 2)
        -- Alert or Shaded indicator above head
        if s.alert > 5 then
            useTiny()
            gfx.setColor(gfx.kColorWhite)
            gfx.fillRect(s.x - 5, s.y - 19, 10, 10)
            gfx.setColor(gfx.kColorBlack)
            gfx.drawRect(s.x - 5, s.y - 19, 10, 10)
            gfx.drawTextAligned("!", s.x, s.y - 17, kTextAlignment.center)
            useMono()
        elseif s.inShade and not eclipseActive then
            -- Tiny shaded halo dot
            gfx.setColor(gfx.kColorWhite)
            gfx.drawCircleAtPoint(s.x, s.y, s.r + 3)
        end
    end

    -- LAYER 7: Umbra Courier (Player)
    local p = st.player
    -- Scarf trail dots
    for _, tr in ipairs(p.trail) do
        gfx.setColor(p.inShadow and gfx.kColorWhite or gfx.kColorBlack)
        gfx.fillCircleAtPoint(tr.x, tr.y, math.max(1, math.floor(tr.life * 4)))
    end

    if p.inShadow then
        -- Crisp glowing white courier silhouette inside black shadow!
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(p.x, p.y, p.r)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawCircleAtPoint(p.x, p.y, p.r)
        -- Eye dot pointing in movement direction
        gfx.fillCircleAtPoint(p.x + p.facingX * 2.5, p.y + p.facingY * 2.5, 1.5)
    else
        -- Burning in blistering sunlight: steady bold burn ring in Reduce Flashing (gentle 2Hz otherwise)
        gfx.setColor(gfx.kColorBlack)
        gfx.fillCircleAtPoint(p.x, p.y, p.r)
        if reduceFlash or (math.floor(st.time * 2) % 2 == 0) then
            gfx.setLineWidth(2)
            gfx.drawCircleAtPoint(p.x, p.y, p.r + 3)
            gfx.setLineWidth(1)
            gfx.drawLine(p.x - 9, p.y - 9, p.x - 6, p.y - 6)
            gfx.drawLine(p.x + 9, p.y - 9, p.x + 6, p.y - 6)
            gfx.drawLine(p.x - 9, p.y + 9, p.x - 6, p.y + 6)
            gfx.drawLine(p.x + 9, p.y + 9, p.x + 6, p.y + 6)
        end
    end

    -- Non-inverting Lunar Eclipse Indicator when Reduce Flashing is enabled!
    if reduceFlash and st.eclipseTimer > 0 then
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(4)
        gfx.drawRect(cx + 3, cy + 3, cw - 6, ch - 6)
        gfx.setLineWidth(1)
        useMono()
        gfx.fillRect(cx + 76, cy + 6, 156, 18)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        gfx.drawTextAligned("MOONLIGHT SAFE", cx + cw * 0.5, cy + 8, kTextAlignment.center)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
    end

    -- Intro Courtyard Banner (promoted both lines to readable 14px mono!)
    if st.time < 3.6 then
        useMono()
        local bannerW = 264
        local bx = cx + (cw - bannerW) * 0.5
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(bx, cy + 6, bannerW, 38)
        gfx.setColor(gfx.kColorWhite)
        gfx.drawRect(bx + 2, cy + 8, bannerW - 4, 34)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        gfx.drawTextAligned(st.def.roman .. ". " .. st.def.name, bx + bannerW * 0.5, cy + 10, kTextAlignment.center)
        gfx.drawTextAligned(st.def.hint, bx + bannerW * 0.5, cy + 25, kTextAlignment.center)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
    end

    gfx.clearClipRect()

    -- Draw Right-Side Brass Sundial HUD
    drawSundialHUD(st, sunModeActive)
end

-- Title Screen with Live Rotating Obelisk Shadow!
function Render.drawTitle(animTime, unlockedLevel, totalClears, titleMode, dailyDateStr, saveData)
    local gfx = getGfx()
    gfx.clear(gfx.kColorWhite)

    -- Subtle courtyard border
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(2)
    gfx.drawRect(4, 4, 392, 232)
    gfx.setLineWidth(1)

    -- Live orbiting sun casting dramatic sweeping shadow from central obelisk!
    local sunAngle = ShadowMath.wrapAngle(animTime * 28)
    local sdx, sdy = ShadowMath.shadowDir(sunAngle)
    local obelisk = { kind = "rect", x = 304, y = 76, w = 26, h = 26, height = 138 }
    local col1 = { kind = "circle", x = 76, y = 112, r = 14, height = 96 }
    local col2 = { kind = "circle", x = 342, y = 166, r = 12, height = 84 }

    gfx.setClipRect(6, 6, 388, 228)
    drawCasterShadow(obelisk, sdx, sdy)
    drawCasterShadow(col1, sdx, sdy)
    drawCasterShadow(col2, sdx, sdy)
    drawCasterTop(obelisk)
    drawCasterTop(col1)
    drawCasterTop(col2)
    gfx.clearClipRect()

    -- Title Plaque
    drawPanel(72, 24, 256, 62)
    useTitle()
    gfx.drawTextAligned("G N O M O N", 200, 36, kTextAlignment.center)
    useMono()
    gfx.drawTextAligned("SUNDIAL SHADOW-STEALTH", 200, 62, kTextAlignment.center)

    -- Action Box (Campaign / Endless Gauntlet / Daily Sundial selector!)
    drawPanel(32, 150, 336, 76)
    useMono()
    local m = titleMode or "CAMPAIGN"
    local modeLabel
    local subLine
    if m == "ENDLESS" then
        modeLabel = "< ENDLESS GAUNTLET >"
        local bestE = (saveData and saveData.bestEndless) or 0
        subLine = (bestE > 0) and ("BEST STREAK: " .. bestE .. " COURTS") or "INFINITE SHADOW COURTYARDS"
    elseif m == "DAILY" then
        local dStr = dailyDateStr or "2026-12-05"
        modeLabel = "< DAILY: " .. dStr .. " >"
        local wonToday = saveData and (saveData.lastDailyDate == dStr)
        subLine = wonToday
            and string.format("SOLVED TODAY! (%.1fs | %d WON)", saveData.dailyBestTime or 0, saveData.dailyClears or 1)
            or ("DAILY SUNDIAL  |  WON: " .. tostring((saveData and saveData.dailyClears) or 0))
    else
        modeLabel = (unlockedLevel and unlockedLevel > 1)
            and ("< CAMPAIGN (COURT " .. Levels.DATA[unlockedLevel].roman .. ") >")
            or "< CAMPAIGN (8 COURTS) >"
        subLine = "CRANK = SUN  |  WHITE = BURN"
    end
    gfx.drawTextAligned("[A] PLAY: " .. modeLabel, 200, 159, kTextAlignment.center)
    gfx.drawTextAligned("L/R: MODE   |   [B] GUIDE", 200, 178, kTextAlignment.center)
    gfx.drawTextAligned(subLine, 200, 199, kTextAlignment.center)
end

-- Concise 1-Page Field Guide (every line <= 44 chars @ 8px)
function Render.drawGuide()
    local gfx = getGfx()
    useMono()
    drawPanel(12, 8, 376, 224)
    drawHeader(15, 11, 370, 18, "GNOMON - SUNDIAL MANUAL")

    local y = 32
    gfx.drawText("D-PAD: Glide through black cast shadows.", 22, y); y = y + 16
    gfx.drawText("CRANK: Orbit Sun 360 to swing shadows!", 22, y); y = y + 16
    gfx.drawText("CRANK-FREE: Menu->Sun:Btn Toggle, [A]", 22, y); y = y + 14
    gfx.drawText("  switches D-Pad between Move & Sun.", 22, y); y = y + 17

    gfx.drawText("[B] ECLIPSE: Moon Shards charge it!", 22, y); y = y + 14
    gfx.drawText("  Briefly snuffs Braziers & Sentinels.", 22, y); y = y + 17

    gfx.drawText("SOLAR BRAZIERS: White circles burn", 22, y); y = y + 14
    gfx.drawText("  away shade - route around or Eclipse!", 22, y); y = y + 17

    gfx.drawText("GATES & GUARDS: Align Sundial arc;", 22, y); y = y + 14
    gfx.drawText("  shade Sentinels to halve their sight.", 22, y)

    gfx.drawLine(22, 204, 378, 204)
    gfx.drawTextAligned("PRESS [A] OR [B] TO CLOSE", 200, 210, kTextAlignment.center)
end

-- Courtyard Cleared Modal
function Render.drawClear(st)
    local gfx = getGfx()
    useMono()
    gfx.setDitherPattern(0.5, gfx.image.kDitherTypeBayer4x4)
    gfx.fillRect(0, 0, 400, 240)
    gfx.setColor(gfx.kColorBlack)

    drawPanel(52, 46, 296, 148)
    local clearHdr = st.def.isDaily and "DAILY SUNDIAL CLEARED!"
        or (st.def.isEndless and ("GAUNTLET " .. st.def.roman .. " CLEARED!") or ("COURTYARD " .. st.def.roman .. " CLEARED!"))
    drawHeader(55, 49, 290, 18, clearHdr)

    gfx.drawTextAligned(st.def.name, 200, 75, kTextAlignment.center)
    gfx.drawTextAligned(string.format("TIME: %.1f SEC", st.time), 200, 95, kTextAlignment.center)
    local badge = (st.player.minUmbra >= 98 and not st.eclipseUsed)
        and "RANK: PURE SHADE MASTER"
        or ((st.player.minUmbra >= 98) and "RANK: UNSCORCHED" or ("SEALS: " .. tostring(st.sealsCollected) .. "/" .. tostring(#st.seals)))
    gfx.drawTextAligned(badge, 200, 115, kTextAlignment.center)

    gfx.drawLine(66, 146, 334, 146)
    local nextLabel = st.def.isDaily and "[A] RETURN TO TITLE"
        or ((st.def.isEndless or st.levelIdx < #Levels.DATA) and "[A] NEXT COURTYARD" or "[A] FINAL SUMMARY")
    gfx.drawTextAligned(nextLabel, 200, 155, kTextAlignment.center)
    gfx.drawTextAligned("[B] REPLAY COURTYARD", 200, 172, kTextAlignment.center)
end

-- Failed / Caught Modal (Instant Retry!)
function Render.drawFailed(st)
    local gfx = getGfx()
    useMono()
    gfx.setDitherPattern(0.5, gfx.image.kDitherTypeBayer4x4)
    gfx.fillRect(0, 0, 400, 240)
    gfx.setColor(gfx.kColorBlack)

    drawPanel(58, 58, 284, 124)
    drawHeader(61, 61, 278, 18, "UMBRA EXPOSED")

    gfx.drawTextAligned(st.failReason or "CONSUMED BY SUNLIGHT", 200, 92, kTextAlignment.center)
    gfx.drawLine(72, 118, 328, 118)
    gfx.drawTextAligned("[A] RETRY COURTYARD", 200, 130, kTextAlignment.center)
    gfx.drawTextAligned("[B] TITLE SCREEN", 200, 150, kTextAlignment.center)
end

-- Full 8-Courtyard Campaign Victory Screen
function Render.drawVictory(totalTime)
    local gfx = getGfx()
    useMono()
    drawPanel(28, 24, 344, 192)
    drawHeader(31, 27, 338, 18, "SOLSTICE SANCTUM REACHED!")

    gfx.drawTextAligned("All eight courtyards crossed in shade.", 200, 60, kTextAlignment.center)
    gfx.drawTextAligned("The final sun-letter is sealed.", 200, 80, kTextAlignment.center)
    gfx.drawLine(46, 108, 354, 108)
    gfx.drawTextAligned(string.format("EXPEDITION TIME: %.1f SEC", totalTime or 0), 200, 124, kTextAlignment.center)
    gfx.drawLine(46, 152, 354, 152)
    gfx.drawTextAligned("[A] ENTER ENDLESS GAUNTLET", 200, 168, kTextAlignment.center)
    gfx.drawTextAligned("[B] RETURN TO TITLE", 200, 188, kTextAlignment.center)
end

return Render
