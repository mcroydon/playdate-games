-- Reusable 1-Bit Etched Nautical & Brass UI Drawing Primitives

UIGfx = {
    fontMono = nil,
    fontTiny = nil,
    fontBody = nil,
    fontBodyBold = nil,
    fontLarge = nil,
    fontTitle = nil,
}

local function getGfx()
    return playdate.graphics
end

function UIGfx.initFonts()
    local gfx = getGfx()
    if gfx.font and gfx.font.new then
        UIGfx.fontMono = gfx.font.new("fonts/Roobert-9-Mono-Condensed")
        UIGfx.fontTiny = gfx.font.new("fonts/font-rains-1x")
        UIGfx.fontBody = gfx.font.new("fonts/Roobert-11-Medium")
        UIGfx.fontBodyBold = gfx.font.new("fonts/Roobert-11-Bold")
        UIGfx.fontLarge = gfx.font.new("fonts/Roobert-20-Medium")
    end
    if gfx.getSystemFont then
        UIGfx.fontTitle = gfx.getSystemFont(gfx.font and gfx.font.kVariantBold or nil)
    end
    if UIGfx.fontMono and gfx.setFont then
        gfx.setFont(UIGfx.fontMono)
    end
end

function UIGfx.useMonoFont()
    local gfx = getGfx()
    if UIGfx.fontMono and gfx.setFont then
        gfx.setFont(UIGfx.fontMono)
    end
end

function UIGfx.useTinyFont()
    local gfx = getGfx()
    if UIGfx.fontTiny and gfx.setFont then
        gfx.setFont(UIGfx.fontTiny)
    end
end

function UIGfx.useBodyFont()
    local gfx = getGfx()
    local f = UIGfx.fontBody or UIGfx.fontMono
    if f and gfx.setFont then gfx.setFont(f) end
end

function UIGfx.useBodyBoldFont()
    local gfx = getGfx()
    local f = UIGfx.fontBodyBold or UIGfx.fontTitle or UIGfx.fontMono
    if f and gfx.setFont then gfx.setFont(f) end
end

function UIGfx.useLargeFont()
    local gfx = getGfx()
    local f = UIGfx.fontLarge or UIGfx.fontTitle or UIGfx.fontMono
    if f and gfx.setFont then gfx.setFont(f) end
end

function UIGfx.useTitleFont()
    local gfx = getGfx()
    if UIGfx.fontTitle and gfx.setFont then
        gfx.setFont(UIGfx.fontTitle)
    end
end

-- Etched double-bordered brass panel with corner rivets
function UIGfx.drawBrassPanel(x, y, w, h, fillWhite)
    local gfx = getGfx()
    if fillWhite ~= false then
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(x, y, w, h)
    end
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(1)
    gfx.drawRect(x, y, w, h)
    if w >= 12 and h >= 12 then
        gfx.drawRect(x + 2, y + 2, w - 4, h - 4)
        -- Corner rivets
        gfx.fillRect(x + 4, y + 4, 2, 2)
        gfx.fillRect(x + w - 6, y + 4, 2, 2)
        gfx.fillRect(x + 4, y + h - 6, 2, 2)
        gfx.fillRect(x + w - 6, y + h - 6, 2, 2)
    end
end

-- Crisp inverted black bar with white mono text
function UIGfx.drawHeaderBar(x, y, w, h, text)
    local gfx = getGfx()
    UIGfx.useMonoFont()
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(x, y, w, h)
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    local textY = y + math.floor((h - 14) * 0.5) + 1
    gfx.drawTextAligned(text, x + w * 0.5, textY, kTextAlignment.center)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)
end

-- Compact tiny-font label with white backing box so it never clashes with chart lines
function UIGfx.drawLabelBox(text, x, y, align)
    local gfx = getGfx()
    UIGfx.useTinyFont()
    local tw, th = gfx.getTextSize(text)
    local bx = x
    if align == kTextAlignment.center then
        bx = x - tw * 0.5
    elseif align == kTextAlignment.right then
        bx = x - tw
    end
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(bx - 2, y - 1, tw + 4, th + 2)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawText(text, bx, y)
    UIGfx.useMonoFont()
end

-- Dashed line for chalk wake, bearings, and drift vectors
function UIGfx.drawDashedLine(x1, y1, x2, y2, dashLen, gapLen)
    local gfx = getGfx()
    dashLen = dashLen or 5
    gapLen = gapLen or 4
    local dx = x2 - x1
    local dy = y2 - y1
    local total = math.sqrt(dx * dx + dy * dy)
    if total < 1 then return end
    local ux, uy = dx / total, dy / total
    local dist = 0
    while dist < total do
        local dEnd = math.min(dist + dashLen, total)
        gfx.drawLine(
            x1 + ux * dist, y1 + uy * dist,
            x1 + ux * dEnd, y1 + uy * dEnd
        )
        dist = dEnd + gapLen
    end
end

-- Dashed circle for Uncertainty Ring & echo pulses
function UIGfx.drawDashedCircle(cx, cy, r, segments)
    local gfx = getGfx()
    if r < 2 then return end
    segments = segments or math.max(12, math.floor(r * 0.7))
    local step = (math.pi * 2) / segments
    for i = 0, segments - 1 do
        local a1 = i * step
        local a2 = a1 + step * 0.55
        gfx.drawLine(
            cx + math.cos(a1) * r, cy + math.sin(a1) * r,
            cx + math.cos(a2) * r, cy + math.sin(a2) * r
        )
    end
end

-- Compact brass horizontal gauge with Bayer fill
function UIGfx.drawGauge(x, y, w, h, label, value, maxVal)
    local gfx = getGfx()
    local ratio = MathUtil.clamp((value or 0) / math.max(1, maxVal or 100), 0, 1)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawText(label, x, y - 1)
    local valStr = tostring(math.ceil(value))
    gfx.drawTextAligned(valStr, x + w, y - 1, kTextAlignment.right)

    local barY = y + 14
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(x, barY, w, h)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(x, barY, w, h)

    local fillW = math.floor((w - 4) * ratio)
    if fillW > 0 then
        if ratio < 0.25 then
            gfx.setDitherPattern(0.25, gfx.image.kDitherTypeBayer4x4)
        else
            gfx.setColor(gfx.kColorBlack)
        end
        gfx.fillRect(x + 2, barY + 2, fillW, h - 4)
        gfx.setColor(gfx.kColorBlack)
    end
end

-- Rotating Brass Compass Rose
function UIGfx.drawCompassRose(cx, cy, r, headingDeg, locked)
    local gfx = getGfx()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillCircleAtPoint(cx, cy, r)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(2)
    gfx.drawCircleAtPoint(cx, cy, r)
    gfx.setLineWidth(1)
    gfx.drawCircleAtPoint(cx, cy, r - 3)

    -- Degree ticks
    for deg = 0, 345, 15 do
        local vx, vy = MathUtil.bearingToVec(deg)
        local inner = (deg % 90 == 0) and (r - 8) or ((deg % 45 == 0) and (r - 6) or (r - 4))
        gfx.drawLine(cx + vx * inner, cy + vy * inner, cx + vx * (r - 3), cy + vy * (r - 3))
    end

    -- North marker triangle at top
    gfx.fillTriangle(cx, cy - r + 1, cx - 3, cy - r - 3, cx + 3, cy - r - 3)

    -- Heading pointer needle
    local hx, hy = MathUtil.bearingToVec(headingDeg)
    local px, py = -hy, hx -- perpendicular
    local tipX, tipY = cx + hx * (r - 7), cy + hy * (r - 7)
    local tailX, tailY = cx - hx * (r * 0.45), cy - hy * (r * 0.45)

    -- Solid north/bow half of needle
    gfx.fillTriangle(tipX, tipY, cx + px * 4, cy + py * 4, cx - px * 4, cy - py * 4)
    -- Hollow stern half
    gfx.drawTriangle(tailX, tailY, cx + px * 3, cy + py * 3, cx - px * 3, cy - py * 3)

    -- Center brass pin
    gfx.setColor(gfx.kColorWhite)
    gfx.fillCircleAtPoint(cx, cy, 2)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawCircleAtPoint(cx, cy, 2)

    if locked then
        UIGfx.useTinyFont()
        gfx.fillRect(cx - 18, cy + r - 10, 36, 11)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        gfx.drawTextAligned("LOCK", cx, cy + r - 8, kTextAlignment.center)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
        UIGfx.useMonoFont()
    end
end

-- Triangular cutter glyph rotated to ship heading
function UIGfx.drawShipGlyph(cx, cy, headingDeg, size)
    local gfx = getGfx()
    size = size or 7
    local fx, fy = MathUtil.bearingToVec(headingDeg)
    local rx, ry = -fy, fx

    local bowX, bowY = cx + fx * size, cy + fy * size
    local portX, portY = cx - fx * (size * 0.7) - rx * (size * 0.65), cy - fy * (size * 0.7) - ry * (size * 0.65)
    local stbdX, stbdY = cx - fx * (size * 0.7) + rx * (size * 0.65), cy - fy * (size * 0.7) + ry * (size * 0.65)

    gfx.setColor(gfx.kColorWhite)
    gfx.fillTriangle(bowX, bowY, portX, portY, stbdX, stbdY)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(2)
    gfx.drawTriangle(bowX, bowY, portX, portY, stbdX, stbdY)
    gfx.setLineWidth(1)
end

-- Bottom Station Navigation Bar / Status Ticker (y = 220..240)
function UIGfx.drawBottomRibbon(activeStation, statusMsg, statusTimer)
    local gfx = getGfx()
    UIGfx.useMonoFont()
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 220, 400, 20)

    if statusTimer and statusTimer > 0 and statusMsg and statusMsg ~= "" then
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        gfx.drawTextAligned(statusMsg, 200, 224, kTextAlignment.center)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
        return
    end

    local tabs = {
        { id = "SEXTANT",    label = "SEXTANT",    x = 70 },
        { id = "BRIDGE",     label = "BRIDGE",     x = 200 },
        { id = "HYDROPHONE", label = "HYDROPHONE", x = 328 },
    }
    for _, tab in ipairs(tabs) do
        if tab.id == activeStation then
            gfx.setColor(gfx.kColorWhite)
            gfx.fillRoundRect(tab.x - 54, 222, 108, 16, 2)
            gfx.setColor(gfx.kColorBlack)
            gfx.drawTextAligned("[" .. tab.label .. "]", tab.x, 224, kTextAlignment.center)
        else
            gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
            gfx.drawTextAligned(tab.label, tab.x, 224, kTextAlignment.center)
            gfx.setImageDrawMode(gfx.kDrawModeCopy)
        end
    end

    -- Subtle left/right arrows
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    gfx.drawText("<", 5, 224)
    gfx.drawText(">", 387, 224)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)
end

return UIGfx
