-- Phase 1 View: 4x4 Iron Letterpress Chase & Lead Type Tray

TypesetView = {
    curX = 1,       -- 1..4 on chase
    curY = 1,       -- 1..4 on chase, 5 = [LOCK & PRINT] lever!
    trayIdx = 1,
    crankAccum = 0,
}

local CHASE_X = 4
local CHASE_Y = 4
local CHASE_W = 216
local CHASE_H = 212
local GRID_X = 12
local GRID_Y = 26
local CELL_W = 50
local CELL_H = 40

function TypesetView.reset()
    TypesetView.curX = 1
    TypesetView.curY = 1
    TypesetView.trayIdx = 1
    TypesetView.crankAccum = 0
end

local function clampTrayIdx(run)
    if #run.tray == 0 then
        TypesetView.trayIdx = 1
    elseif TypesetView.trayIdx > #run.tray then
        TypesetView.trayIdx = 1
    elseif TypesetView.trayIdx < 1 then
        TypesetView.trayIdx = #run.tray
    end
end

-- Returns true if user pressed [LOCK & PRINT] to start Phase 2!
function TypesetView.handleInput(run, crankDelta, isDocked)
    clampTrayIdx(run)

    -- Smooth Crank scrolling through the Lead Type Tray
    if not isDocked and #run.tray > 1 and math.abs(crankDelta) > 0.1 then
        TypesetView.crankAccum = TypesetView.crankAccum + crankDelta
        if TypesetView.crankAccum >= 32 then
            TypesetView.crankAccum = 0
            TypesetView.trayIdx = (TypesetView.trayIdx % #run.tray) + 1
            Audio.playCursor()
        elseif TypesetView.crankAccum <= -32 then
            TypesetView.crankAccum = 0
            TypesetView.trayIdx = (TypesetView.trayIdx > 1) and (TypesetView.trayIdx - 1) or #run.tray
            Audio.playCursor()
        end
    end

    -- D-Pad navigation across 4x4 Chase + Row 5 [LOCK & PRINT]
    if playdate.buttonJustPressed(playdate.kButtonLeft) then
        if TypesetView.curY <= 4 then
            TypesetView.curX = (TypesetView.curX > 1) and (TypesetView.curX - 1) or 4
            Audio.playCursor()
        end
    elseif playdate.buttonJustPressed(playdate.kButtonRight) then
        if TypesetView.curY <= 4 then
            TypesetView.curX = (TypesetView.curX < 4) and (TypesetView.curX + 1) or 1
            Audio.playCursor()
        end
    elseif playdate.buttonJustPressed(playdate.kButtonUp) then
        TypesetView.curY = (TypesetView.curY > 1) and (TypesetView.curY - 1) or 5
        Audio.playCursor()
    elseif playdate.buttonJustPressed(playdate.kButtonDown) then
        TypesetView.curY = (TypesetView.curY < 5) and (TypesetView.curY + 1) or 1
        Audio.playCursor()
    end

    -- [A] Stamps block onto chase OR activates [LOCK & PRINT] on Row 5
    if playdate.buttonJustPressed(playdate.kButtonA) then
        if TypesetView.curY == 5 then
            return Game.startPressRun(run)
        elseif #run.tray > 0 then
            Game.placeBlock(run, TypesetView.trayIdx, TypesetView.curX, TypesetView.curY)
            clampTrayIdx(run)
        end
    end

    -- [B] Removes placed block under cursor, OR cycles Tray block on empty cell!
    if playdate.buttonJustPressed(playdate.kButtonB) then
        if TypesetView.curY <= 4 and run.chase.grid[TypesetView.curY][TypesetView.curX] ~= nil then
            Game.removeBlockAt(run, TypesetView.curX, TypesetView.curY)
            TypesetView.trayIdx = 1
        elseif #run.tray > 1 then
            TypesetView.trayIdx = (TypesetView.trayIdx % #run.tray) + 1
            Audio.playCursor()
        end
    end

    return false
end

function TypesetView.draw(run)
    local gfx = playdate.graphics
    clampTrayIdx(run)

    -- 1. Left Panel: 4x4 Iron Letterpress Chase
    UIGfx.drawPanel(CHASE_X, CHASE_Y, CHASE_W, CHASE_H)
    UIGfx.drawHeader(CHASE_X + 3, CHASE_Y + 3, CHASE_W - 6, 17, "THE VELVET MOTH")

    -- Draw 4x4 empty grid cells
    gfx.setDitherPattern(0.65, gfx.image.kDitherTypeBayer4x4)
    for r = 1, 4 do
        for c = 1, 4 do
            local cx = GRID_X + (c - 1) * CELL_W
            local cy = GRID_Y + (r - 1) * CELL_H
            gfx.drawRect(cx, cy, CELL_W, CELL_H)
        end
    end
    gfx.setColor(gfx.kColorBlack)

    -- Draw placed Lead Blocks
    for _, item in ipairs(run.chase.placed) do
        local bx = GRID_X + (item.gx - 1) * CELL_W
        local by = GRID_Y + (item.gy - 1) * CELL_H
        local bw = item.block.w * CELL_W
        local bh = item.block.h * CELL_H
        UIGfx.drawNewsBlock(bx, by, bw, bh, item.block, item.block.tag == run.night.bannedTag)
    end

    -- Draw Active Placement Cursor / Footprint Preview (if on rows 1..4)
    local selBlock = run.tray[TypesetView.trayIdx]
    if TypesetView.curY <= 4 then
        local gw = selBlock and selBlock.w or 1
        local gh = selBlock and selBlock.h or 1
        local px = GRID_X + (TypesetView.curX - 1) * CELL_W
        local py = GRID_Y + (TypesetView.curY - 1) * CELL_H
        local pw = math.min(gw, 5 - TypesetView.curX) * CELL_W
        local ph = math.min(gh, 5 - TypesetView.curY) * CELL_H

        local fits = selBlock and Game.canPlace(run, selBlock, TypesetView.curX, TypesetView.curY)
        gfx.setLineWidth(3)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawRect(px, py, pw, ph)
        gfx.setLineWidth(1)
        if selBlock and not fits then
            -- Subtle X when blocked or occupied
            gfx.drawLine(px + 4, py + 4, px + pw - 4, py + ph - 4)
            gfx.drawLine(px + pw - 4, py + 4, px + 4, py + ph - 4)
        end
    end

    -- Row 5: [ LOCK & PRINT ] Button right below 4x4 grid!
    local btnX = GRID_X
    local btnY = GRID_Y + 4 * CELL_H + 5
    local btnW = 4 * CELL_W
    local btnH = 21
    local canPrint = #run.chase.placed >= 1
    if TypesetView.curY == 5 then
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(btnX, btnY, btnW, btnH)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        gfx.drawTextAligned("> LOCK & PRINT PRESS <", btnX + btnW * 0.5, btnY + 4, kTextAlignment.center)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
    else
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(btnX, btnY, btnW, btnH)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawRect(btnX, btnY, btnW, btnH)
        local txt = canPrint and "DOWN -> LOCK & PRINT" or "PLACE BLOCKS TO PRINT"
        gfx.drawTextAligned(txt, btnX + btnW * 0.5, btnY + 4, kTextAlignment.center)
    end

    -- 2. Right Panel: Night Info, Lead Type Tray & Live Synergy Forecast (w = 174)
    local rx = 222
    local rw = 174
    UIGfx.drawPanel(rx, 4, rw, 212)
    UIGfx.drawHeader(rx + 3, 7, rw - 6, 17, "NIGHT " .. run.night.roman .. " TYPESET")

    UIGfx.useMono()
    -- Censor Ban Alert Strip
    gfx.drawTextAligned("BAN: " .. run.night.bannedTag .. " (2x!)", rx + rw * 0.5, 28, kTextAlignment.center)
    gfx.drawLine(rx + 8, 44, rx + rw - 8, 44)

    -- Selected Lead Block Inspector (y = 48..122)
    if selBlock then
        gfx.drawTextAligned(string.format("TRAY %d/%d (%dx%d)", TypesetView.trayIdx, #run.tray, selBlock.w, selBlock.h), rx + rw * 0.5, 48, kTextAlignment.center)
        gfx.fillRect(rx + 8, 64, rw - 16, 16)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        gfx.drawTextAligned(selBlock.title, rx + rw * 0.5, 65, kTextAlignment.center)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)

        local isBan = (selBlock.tag == run.night.bannedTag)
        gfx.drawText(selBlock.kind, rx + 10, 84)
        gfx.drawTextAligned(isBan and "BANNED!" or selBlock.tag, rx + rw - 10, 84, kTextAlignment.right)

        gfx.drawText("RDR:" .. selBlock.readers, rx + 10, 100)
        gfx.drawTextAligned("HEAT:" .. selBlock.heat, rx + rw - 10, 100, kTextAlignment.right)
    else
        gfx.drawTextAligned("TRAY EMPTY!", rx + rw * 0.5, 72, kTextAlignment.center)
        gfx.drawTextAligned("GO DOWN TO PRINT", rx + rw * 0.5, 92, kTextAlignment.center)
    end

    gfx.drawLine(rx + 8, 118, rx + rw - 8, 118)

    -- Live Edition Forecast & Synergies (y = 122..210)
    local ev = run.eval
    local qStr = string.format("RDR: %d / %d", ev.totalReaders, run.night.quota)
    gfx.drawTextAligned(qStr, rx + rw * 0.5, 123, kTextAlignment.center)

    -- Quota progress bar
    local barX = rx + 10
    local barW = rw - 20
    gfx.drawRect(barX, 140, barW, 9)
    local ratio = math.min(1, ev.totalReaders / math.max(1, run.night.quota))
    if ratio > 0 then
        gfx.fillRect(barX + 2, 142, math.floor((barW - 4) * ratio), 5)
    end

    -- Heat & Suspicion row
    gfx.drawText("HEAT:" .. ev.totalHeat, rx + 10, 154)
    gfx.drawTextAligned("SUSP:" .. run.suspicion .. "%", rx + rw - 10, 154, kTextAlignment.right)

    -- Active Synergy Notes & Coins (promoted to crisp 14px mono!)
    gfx.drawLine(rx + 8, 172, rx + rw - 8, 172)
    UIGfx.useMono()
    if #ev.notes > 0 then
        local line1 = ev.notes[1] or ""
        if ev.notes[2] and (#line1 + #ev.notes[2] + 1) <= 19 then
            line1 = line1 .. " " .. ev.notes[2]
        end
        gfx.drawTextAligned(line1, rx + rw * 0.5, 177, kTextAlignment.center)
    else
        gfx.drawTextAligned("ART+TRUTH = +25", rx + rw * 0.5, 177, kTextAlignment.center)
    end
    gfx.drawTextAligned("COINS: " .. run.coins, rx + rw * 0.5, 195, kTextAlignment.center)

    -- Bottom Controls Ribbon
    UIGfx.drawBottomBar("A:STAMP  B:PULL/NEXT  CRANK:TRAY")
end

return TypesetView
