-- Phase 2 View: Live Crank-Rolled Ink Press Bed & Speedometer Gauge
-- Visually reveals your actual composed 1-bit broadsheet slice-by-slice as you crank,
-- showing real ink blots (too slow), razor-sharp print (crisp), or faint skips (too fast)!

PressView = {}

local BED_X = 4
local BED_Y = 4
local BED_W = 266
local BED_H = 212

local SHEET_X = 14
local SHEET_Y = 14
local SHEET_W = 244
local SHEET_H = 192

function PressView.draw(run, animTime, reduceFlash)
    local gfx = playdate.graphics
    local pr = run.press
    if not pr then return end
    local insp = pr.inspector

    -- 1. Left Press Bed Frame
    UIGfx.drawPanel(BED_X, BED_Y, BED_W, BED_H)

    -- Draw subtle press bed guide rails
    gfx.setColor(gfx.kColorBlack)
    gfx.drawLine(BED_X + 6, BED_Y + 9, BED_X + BED_W - 6, BED_Y + 9)
    gfx.drawLine(BED_X + 6, BED_Y + BED_H - 9, BED_X + BED_W - 6, BED_Y + BED_H - 9)

    if insp.state == "HIDDEN" then
        -- Heavy wooden False-Bottom Floorboards slammed over the press!
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(SHEET_X, SHEET_Y, SHEET_W, SHEET_H)
        gfx.setColor(gfx.kColorBlack)
        for plankY = SHEET_Y, SHEET_Y + SHEET_H - 16, 24 do
            gfx.drawRect(SHEET_X, plankY, SHEET_W, 24)
            gfx.setDitherPattern(0.75, gfx.image.kDitherTypeBayer4x4)
            gfx.fillRect(SHEET_X + 2, plankY + 2, SHEET_W - 4, 20)
            gfx.setColor(gfx.kColorBlack)
            gfx.fillCircleAtPoint(SHEET_X + 8, plankY + 12, 2)
            gfx.fillCircleAtPoint(SHEET_X + SHEET_W - 8, plankY + 12, 2)
        end
        -- Crisp concealment plaque
        UIGfx.drawPanel(SHEET_X + 26, SHEET_Y + 62, SHEET_W - 52, 64)
        UIGfx.useMono()
        gfx.drawTextAligned("FALSE FLOOR SHUT", SHEET_X + SHEET_W * 0.5, SHEET_Y + 75, kTextAlignment.center)
        gfx.drawTextAligned("FOOTSTEPS PASSING...", SHEET_X + SHEET_W * 0.5, SHEET_Y + 97, kTextAlignment.center)
    else
        -- Blank unprinted newsprint sheet outline
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(SHEET_X, SHEET_Y, SHEET_W, SHEET_H)
        gfx.setDitherPattern(0.80, gfx.image.kDitherTypeBayer4x4)
        gfx.drawRect(SHEET_X, SHEET_Y, SHEET_W, SHEET_H)
        gfx.setColor(gfx.kColorBlack)

        -- Roller X position sweeps left -> right across SHEET_W
        local rollerX = SHEET_X + math.floor(pr.progress * SHEET_W)

        -- Draw the freshly printed portion of YOUR actual composed Broadsheet!
        if rollerX > SHEET_X + 2 then
            gfx.setClipRect(SHEET_X, SHEET_Y, rollerX - SHEET_X, SHEET_H)
            UIGfx.drawBroadsheet(SHEET_X, SHEET_Y, SHEET_W, SHEET_H, run)

            -- Apply real per-slice 1-bit ink quality overlays (BLOT = dark smudge, SKIP = faint wash)
            local sliceW = SHEET_W / Game.SLICE_COUNT
            for i = 1, Game.SLICE_COUNT do
                local q = pr.slices[i]
                local sx = SHEET_X + math.floor((i - 1) * sliceW)
                local sw = math.ceil(sliceW)
                if q == "BLOT" then
                    gfx.setColor(gfx.kColorBlack)
                    gfx.setDitherPattern(0.42, gfx.image.kDitherTypeBayer4x4)
                    gfx.fillRect(sx, SHEET_Y, sw, SHEET_H)
                elseif q == "SKIP" then
                    gfx.setColor(gfx.kColorWhite)
                    gfx.setDitherPattern(0.38, gfx.image.kDitherTypeBayer4x4)
                    gfx.fillRect(sx, SHEET_Y, sw, SHEET_H)
                end
            end
            gfx.setColor(gfx.kColorBlack)
            gfx.clearClipRect()
        else
            -- Faint blank paper hint before cranking starts
            UIGfx.useMono()
            gfx.drawTextAligned("TURN CRANK OR HOLD [A]", SHEET_X + SHEET_W * 0.5, SHEET_Y + 86, kTextAlignment.center)
            gfx.drawTextAligned("TO ROLL INK ONTO SHEET", SHEET_X + SHEET_W * 0.5, SHEET_Y + 104, kTextAlignment.center)
        end

        -- Draw Heavy Vertical Brass/Iron Ink Roller Cylinder right at rollerX!
        local rx = math.max(SHEET_X, math.min(SHEET_X + SHEET_W - 10, rollerX - 5))
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(rx, SHEET_Y - 4, 12, SHEET_H + 8)
        gfx.setColor(gfx.kColorWhite)
        -- Rotating specular groove lines on roller cylinder
        local grooveOff = math.floor((pr.progress * 36) % 6)
        gfx.drawLine(rx + 2 + (grooveOff % 3), SHEET_Y - 2, rx + 2 + (grooveOff % 3), SHEET_Y + SHEET_H + 2)
        gfx.drawLine(rx + 8, SHEET_Y - 2, rx + 8, SHEET_Y + SHEET_H + 2)
        gfx.setColor(gfx.kColorBlack)
        -- Top & Bottom brass axle caps
        gfx.fillRect(rx - 2, SHEET_Y - 7, 16, 4)
        gfx.fillRect(rx - 2, SHEET_Y + SHEET_H + 3, 16, 4)

        -- Inspector Knock Alert Banner (steady high-contrast in Reduce Flashing; safe 2 Hz pulse otherwise!)
        if insp.state == "KNOCKING" then
            local darkStyle = reduceFlash or (math.floor((animTime or 0) * 2) % 2 == 0)
            local bx = SHEET_X + 10
            local by = SHEET_Y + 64
            local bw = SHEET_W - 20
            local bh = 58
            if darkStyle then
                gfx.setColor(gfx.kColorBlack)
                gfx.fillRect(bx, by, bw, bh)
                gfx.setColor(gfx.kColorWhite)
                gfx.drawRect(bx + 2, by + 2, bw - 4, bh - 4)
                gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
            else
                UIGfx.drawPanel(bx, by, bw, bh)
            end
            UIGfx.useMono()
            gfx.drawTextAligned("! INSPECTOR KNOCKING !", bx + bw * 0.5, by + 11, kTextAlignment.center)
            gfx.drawTextAligned("REVERSE / DOCK / [B]", bx + bw * 0.5, by + 31, kTextAlignment.center)
            gfx.setImageDrawMode(gfx.kDrawModeCopy)
        end
    end

    -- 2. Right Panel: Vertical Ink Speedometer & Copy Counter (w = 124)
    local px = 272
    local pw = 124
    UIGfx.drawPanel(px, 4, pw, 212)
    UIGfx.drawHeader(px + 3, 7, pw - 6, 17, "PRESS RUN")

    UIGfx.useMono()
    gfx.drawTextAligned(string.format("COPY %d OF %d", pr.copyIdx, pr.totalCopies), px + pw * 0.5, 29, kTextAlignment.center)

    -- Vertical Ink Speed Gauge (y = 50..154, h = 104)
    local gx = px + 15
    local gy = 50
    local gw = 22
    local gh = 104
    local maxSpd = 600

    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(gx, gy, gw, gh)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(gx, gy, gw, gh)

    -- Highlight the Crisp Ink Sweet-Spot band inside gauge!
    local yTopCrisp = gy + math.floor(gh * (1 - math.min(1, pr.crispMax / maxSpd)))
    local yBotCrisp = gy + math.floor(gh * (1 - math.min(1, pr.crispMin / maxSpd)))
    gfx.setDitherPattern(0.55, gfx.image.kDitherTypeBayer4x4)
    gfx.fillRect(gx + 2, yTopCrisp, gw - 4, math.max(4, yBotCrisp - yTopCrisp))
    gfx.setColor(gfx.kColorBlack)
    gfx.drawLine(gx, yTopCrisp, gx + gw, yTopCrisp)
    gfx.drawLine(gx, yBotCrisp, gx + gw, yBotCrisp)

    -- Zone Labels promoted to crisp 14px mono for effortless unlit readability!
    UIGfx.useMono()
    gfx.drawText("SKIP", gx + gw + 8, gy + 1)
    gfx.drawText("CRISP", gx + gw + 8, math.floor((yTopCrisp + yBotCrisp) * 0.5) - 6)
    gfx.drawText("BLOT", gx + gw + 8, gy + gh - 14)

    -- Live Sliding Speed Pointer Triangle!
    local normSpd = math.min(1, pr.smoothSpeed / maxSpd)
    local needleY = gy + math.floor(gh * (1 - normSpd))
    gfx.setColor(gfx.kColorBlack)
    gfx.fillTriangle(gx - 2, needleY, gx - 9, needleY - 5, gx - 9, needleY + 5)
    gfx.setLineWidth(2)
    gfx.drawLine(gx + 1, needleY, gx + gw - 1, needleY)
    gfx.setLineWidth(1)

    -- Live Zone Status Box
    UIGfx.useMono()
    local statusText = "TURN CRANK"
    if pr.zone == "CRISP" then statusText = "CRISP INK!"
    elseif pr.zone == "BLOT" then statusText = "BLOTTING!"
    elseif pr.zone == "SKIP" then statusText = "SKIPPING!" end

    if pr.zone == "CRISP" then
        gfx.fillRect(px + 8, 162, pw - 16, 18)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        gfx.drawTextAligned(statusText, px + pw * 0.5, 164, kTextAlignment.center)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
    else
        gfx.drawRect(px + 8, 162, pw - 16, 18)
        gfx.drawTextAligned(statusText, px + pw * 0.5, 164, kTextAlignment.center)
    end

    -- Progress percent readout
    gfx.drawTextAligned(string.format("INK: %3d%%", math.floor(pr.progress * 100)), px + pw * 0.5, 189, kTextAlignment.center)

    -- Bottom Feedback Ribbon
    UIGfx.drawBottomBar(pr.lastFeedback)
end

return PressView
