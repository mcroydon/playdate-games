-- Shared 1-Bit Newsprint Typography, Woodcut Engravings & Broadsheet Renderer

UIGfx = {
    fontMono = nil,
    fontTiny = nil,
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
    end
    if gfx.getSystemFont then
        UIGfx.fontTitle = gfx.getSystemFont(gfx.font and gfx.font.kVariantBold or nil)
    end
    if UIGfx.fontMono and gfx.setFont then
        gfx.setFont(UIGfx.fontMono)
    end
end

function UIGfx.useMono()
    local gfx = getGfx()
    if UIGfx.fontMono and gfx.setFont then gfx.setFont(UIGfx.fontMono) end
end

function UIGfx.useTiny()
    local gfx = getGfx()
    if UIGfx.fontTiny and gfx.setFont then gfx.setFont(UIGfx.fontTiny) end
end

function UIGfx.useTitle()
    local gfx = getGfx()
    if UIGfx.fontTitle and gfx.setFont then gfx.setFont(UIGfx.fontTitle) end
end

function UIGfx.drawPanel(x, y, w, h)
    local gfx = getGfx()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(x, y, w, h)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(x, y, w, h)
    gfx.drawRect(x + 2, y + 2, w - 4, h - 4)
end

function UIGfx.drawHeader(x, y, w, h, text)
    local gfx = getGfx()
    UIGfx.useMono()
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(x, y, w, h)
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    gfx.drawTextAligned(text, x + w * 0.5, y + math.floor((h - 14) * 0.5) + 1, kTextAlignment.center)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)
end

function UIGfx.drawBottomBar(text)
    local gfx = getGfx()
    UIGfx.useMono()
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 220, 400, 20)
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    gfx.drawTextAligned(text, 200, 224, kTextAlignment.center)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)
end

-- Procedural 1-Bit Mini Woodcut Illustrations inside Newspaper Blocks!
function UIGfx.drawWoodcutArt(art, x, y, w, h)
    local gfx = getGfx()
    local cx = x + w * 0.5
    local cy = y + h * 0.5
    gfx.setColor(gfx.kColorBlack)

    if art == "moth" then
        -- Velvet Moth woodcut emblem
        gfx.fillPolygon(cx, cy - 8, cx - 22, cy - 12, cx - 16, cy + 6, cx, cy + 4)
        gfx.fillPolygon(cx, cy - 8, cx + 22, cy - 12, cx + 16, cy + 6, cx, cy + 4)
        gfx.fillPolygon(cx, cy + 2, cx - 14, cy + 14, cx - 4, cy + 14)
        gfx.fillPolygon(cx, cy + 2, cx + 14, cy + 14, cx + 4, cy + 14)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(cx - 12, cy - 4, 3)
        gfx.fillCircleAtPoint(cx + 12, cy - 4, 3)
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(cx - 2, cy - 10, 4, 22)
        gfx.drawLine(cx - 2, cy - 10, cx - 6, cy - 15)
        gfx.drawLine(cx + 2, cy - 10, cx + 6, cy - 15)
    elseif art == "crane" then
        -- Harbor crane silhouette + waves
        gfx.fillRect(x + 8, y + h - 10, w - 16, 4)
        gfx.setLineWidth(2)
        gfx.drawLine(x + 14, y + h - 10, x + 22, y + 8)
        gfx.drawLine(x + 22, y + 8, x + w - 12, y + 12)
        gfx.setLineWidth(1)
        gfx.drawLine(x + w - 16, y + 12, x + w - 16, y + 26)
        gfx.fillRect(x + w - 22, y + 26, 12, 9)
        gfx.drawLine(x + 6, y + h - 3, x + w - 6, y + h - 3)
    elseif art == "tower" then
        -- Clock tower silhouette
        gfx.fillRect(cx - 10, y + 14, 20, h - 18)
        gfx.fillTriangle(cx, y + 3, cx - 12, y + 15, cx + 12, y + 15)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(cx, y + 24, 6)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawLine(cx, y + 24, cx, y + 20)
        gfx.drawLine(cx, y + 24, cx + 4, y + 25)
    elseif art == "hat" then
        -- Satirical Mayor Top Hat
        gfx.fillRect(cx - 20, cy + 6, 40, 4)
        gfx.fillRect(cx - 13, cy - 14, 26, 20)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(cx - 13, cy + 1, 26, 3)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawCircleAtPoint(cx + 12, cy + 16, 5)
        gfx.drawLine(cx + 17, cy + 16, cx + 20, cy + 24)
    elseif art == "cup" then
        -- Decoy Teacup Ad
        gfx.drawRect(cx - 8, cy - 1, 14, 10)
        gfx.drawCircleAtPoint(cx + 7, cy + 4, 3)
        gfx.drawLine(cx - 10, cy + 10, cx + 9, cy + 10)
        gfx.drawLine(cx - 4, cy - 4, cx - 3, cy - 8)
        gfx.drawLine(cx + 1, cy - 4, cx + 2, cy - 8)
    elseif art == "cloud" then
        -- Weather Fog Decoy
        gfx.fillCircleAtPoint(cx - 6, cy + 2, 5)
        gfx.fillCircleAtPoint(cx + 1, cy - 1, 6)
        gfx.fillCircleAtPoint(cx + 7, cy + 2, 5)
        gfx.drawLine(cx - 10, cy + 10, cx + 10, cy + 10)
    elseif art == "cat" then
        -- Lost Tabby Cat Ad
        gfx.drawCircleAtPoint(cx, cy + 2, 7)
        gfx.drawTriangle(cx - 6, cy - 3, cx - 7, cy - 9, cx - 2, cy - 5)
        gfx.drawTriangle(cx + 6, cy - 3, cx + 7, cy - 9, cx + 2, cy - 5)
        gfx.fillCircleAtPoint(cx - 2, cy + 1, 1)
        gfx.fillCircleAtPoint(cx + 2, cy + 1, 1)
    elseif art == "cipher" then
        -- Rebel Margin Cipher Dots & Bars
        for row = 0, 2 do
            local ry = y + 6 + row * 6
            gfx.fillRect(x + 6, ry, (row == 1) and 14 or 8, 3)
            gfx.fillCircleAtPoint(x + w - 9, ry + 1, 2)
        end
    else
        -- Classic multi-line newsprint lead columns
        local lineY = y + 4
        while lineY < y + h - 4 do
            local len = ((lineY % 9 == 0) and (w - 16) or (w - 10))
            if len > 4 then
                gfx.drawLine(x + 5, lineY, x + 5 + len, lineY)
            end
            lineY = lineY + 4
        end
    end
end

-- Draw a single newspaper block cleanly at (x, y, w, h)
function UIGfx.drawNewsBlock(x, y, w, h, block, isBanned)
    local gfx = getGfx()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(x + 1, y + 1, w - 2, h - 2)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(x + 1, y + 1, w - 2, h - 2)

    -- Top tiny headline bar (solid black for TRUTH/WOODCUT, white-bordered for DECOY/CRYPTO/GOSSIP)
    local headH = 11
    if block.kind == "TRUTH" or block.kind == "WOODCUT" then
        gfx.fillRect(x + 2, y + 2, w - 4, headH)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    else
        gfx.drawLine(x + 2, y + 2 + headH, x + w - 2, y + 2 + headH)
    end

    UIGfx.useTiny()
    local label = block.short
    local maxChars = math.max(3, math.floor((w - 8) / 8))
    if #label > maxChars then
        label = label:sub(1, maxChars)
    end
    gfx.drawTextAligned(label, x + w * 0.5, y + 4, kTextAlignment.center)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)

    -- Art / Newsprint lines inside body area
    local bodyY = y + headH + 3
    local bodyH = h - headH - 5
    if bodyH >= 12 then
        UIGfx.drawWoodcutArt(block.art, x + 2, bodyY, w - 4, bodyH)
    end

    -- Banned scoop star badge in bottom-right corner
    if isBanned then
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(x + w - 11, y + h - 11, 9, 9)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        gfx.drawText("!", x + w - 9, y + h - 10)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
    end

    UIGfx.useMono()
end

-- Draw the full composed Broadsheet front page inside (x, y, w, h)
function UIGfx.drawBroadsheet(x, y, w, h, run)
    local gfx = getGfx()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(x, y, w, h)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(x, y, w, h)

    -- Ornate Masthead: THE VELVET MOTH
    local mastH = 26
    UIGfx.useMono()
    gfx.drawTextAligned("THE VELVET MOTH", x + w * 0.5, y + 3, kTextAlignment.center)
    gfx.drawLine(x + 4, y + 17, x + w - 4, y + 17)
    UIGfx.useTiny()
    gfx.drawTextAligned("EDITION " .. run.night.roman .. " - " .. run.night.title, x + w * 0.5, y + 19, kTextAlignment.center)
    gfx.drawLine(x + 4, y + mastH + 1, x + w - 4, y + mastH + 1)

    -- 4x4 grid area inside the broadsheet
    local gx0 = x + 4
    local gy0 = y + mastH + 4
    local cellW = math.floor((w - 8) / Game.GRID_SIZE)
    local cellH = math.floor((h - mastH - 8) / Game.GRID_SIZE)

    for _, item in ipairs(run.chase.placed) do
        local bx = gx0 + (item.gx - 1) * cellW
        local by = gy0 + (item.gy - 1) * cellH
        local bw = item.block.w * cellW
        local bh = item.block.h * cellH
        local isBanned = (item.block.tag == run.night.bannedTag)
        UIGfx.drawNewsBlock(bx, by, bw, bh, item.block, isBanned)
    end
    UIGfx.useMono()
end

return UIGfx
