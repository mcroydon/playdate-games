-- Underwater Directional Hydrophone View
-- Silent 360-degree listening dish rotated with the Crank.
-- Live 1-bit Oscilloscope, Signal Classifier, Stereo Pan, and Chart Bearing Logger.

HydrophoneView = {}

local DIAL_CX = 104
local DIAL_CY = 112
local DIAL_R = 78

function HydrophoneView.handleInput(voyage, crankChange, isDocked, btnControls)
    local hy = voyage.sector.hydrophone

    -- Crank sweeps the underwater hydrophone dish smoothly 360 deg
    if not isDocked and math.abs(crankChange) > 0.05 then
        hy.dishAngle = MathUtil.wrapAngle(hy.dishAngle + crankChange * 0.9)
        Audio.onCrankMove(crankChange, "HYDROPHONE")
    end

    -- Crank-free sweep: Left/Right in Btn Controls mode, or Up/Down when crank is docked
    if btnControls then
        if playdate.buttonIsPressed(playdate.kButtonRight) then
            hy.dishAngle = MathUtil.wrapAngle(hy.dishAngle + 2.6)
        elseif playdate.buttonIsPressed(playdate.kButtonLeft) then
            hy.dishAngle = MathUtil.wrapAngle(hy.dishAngle - 2.6)
        end
    elseif isDocked then
        if playdate.buttonIsPressed(playdate.kButtonUp) then
            hy.dishAngle = MathUtil.wrapAngle(hy.dishAngle + 2.2)
        elseif playdate.buttonIsPressed(playdate.kButtonDown) then
            hy.dishAngle = MathUtil.wrapAngle(hy.dishAngle - 2.2)
        end
    end

    -- Press B to scribe this bearing onto the Sea Chart!
    if playdate.buttonJustPressed(playdate.kButtonB) then
        World.logHydrophoneBearing(voyage)
    end
end

function HydrophoneView.draw(voyage)
    local gfx = playdate.graphics
    local sec = voyage.sector
    local ship = voyage.ship
    local hy = sec.hydrophone

    -- 1. Left Panel: 360-Degree Brass Azimuth Dish
    UIGfx.drawBrassPanel(2, 2, 204, 216, true)
    UIGfx.drawHeaderBar(5, 5, 198, 17, "HYDROPHONE ARRAY")

    -- Outer Brass Ring
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(2)
    gfx.drawCircleAtPoint(DIAL_CX, DIAL_CY, DIAL_R)
    gfx.setLineWidth(1)
    gfx.drawCircleAtPoint(DIAL_CX, DIAL_CY, DIAL_R - 4)
    gfx.drawCircleAtPoint(DIAL_CX, DIAL_CY, DIAL_R * 0.5)

    -- Degree ticks & Cardinal labels
    for deg = 0, 345, 15 do
        local vx, vy = MathUtil.bearingToVec(deg)
        local rIn = (deg % 90 == 0) and (DIAL_R - 10) or (DIAL_R - 6)
        gfx.drawLine(DIAL_CX + vx * rIn, DIAL_CY + vy * rIn, DIAL_CX + vx * (DIAL_R - 4), DIAL_CY + vy * (DIAL_R - 4))
    end
    UIGfx.drawLabelBox("N", DIAL_CX, DIAL_CY - DIAL_R - 4, kTextAlignment.center)
    UIGfx.drawLabelBox("S", DIAL_CX, DIAL_CY + DIAL_R - 4, kTextAlignment.center)
    UIGfx.drawLabelBox("W", DIAL_CX - DIAL_R - 2, DIAL_CY - 4, kTextAlignment.center)
    UIGfx.drawLabelBox("E", DIAL_CX + DIAL_R + 2, DIAL_CY - 4, kTextAlignment.center)

    -- Listening Cone Wedge (dithered fan along dishAngle +/- 22 deg)
    local leftX, leftY = MathUtil.bearingToVec(hy.dishAngle - 22)
    local rightX, rightY = MathUtil.bearingToVec(hy.dishAngle + 22)
    local midX, midY = MathUtil.bearingToVec(hy.dishAngle)

    gfx.setDitherPattern(0.55, gfx.image.kDitherTypeBayer4x4)
    gfx.fillTriangle(
        DIAL_CX, DIAL_CY,
        DIAL_CX + leftX * (DIAL_R - 6), DIAL_CY + leftY * (DIAL_R - 6),
        DIAL_CX + rightX * (DIAL_R - 6), DIAL_CY + rightY * (DIAL_R - 6)
    )
    gfx.setColor(gfx.kColorBlack)

    -- Bold Dish Center Aiming Line
    gfx.setLineWidth(2)
    gfx.drawLine(DIAL_CX, DIAL_CY, DIAL_CX + midX * (DIAL_R - 5), DIAL_CY + midY * (DIAL_R - 5))
    gfx.setLineWidth(1)

    -- Tiny Bow Reference Tick showing ship's current heading
    local bowX, bowY = MathUtil.bearingToVec(ship.heading)
    gfx.fillCircleAtPoint(DIAL_CX + bowX * (DIAL_R - 14), DIAL_CY + bowY * (DIAL_R - 14), 3)

    -- Center ship dot
    UIGfx.drawShipGlyph(DIAL_CX, DIAL_CY, ship.heading, 6)

    -- Azimuth numeric badge at bottom of dial panel
    UIGfx.useMonoFont()
    local azStr = string.format("AZIMUTH: %03d %s", math.floor(hy.dishAngle + 0.5) % 360, MathUtil.bearingToCompassText(hy.dishAngle))
    gfx.drawTextAligned(azStr, DIAL_CX, 199, kTextAlignment.center)

    -- 2. Right Panel: Live 1-Bit Oscilloscope & Signal Analysis
    local rx = 208
    local rw = 190
    UIGfx.drawBrassPanel(rx, 2, rw, 216, true)
    UIGfx.drawHeaderBar(rx + 3, 5, rw - 6, 17, "ACOUSTIC SCOPE")

    -- Dark Oscilloscope Window
    local sx = rx + 8
    local sy = 28
    local sw = rw - 16
    local sh = 74
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(sx, sy, sw, sh)

    -- Subtle center baseline in white
    local midYScope = sy + sh * 0.5
    gfx.setColor(gfx.kColorWhite)
    gfx.setDitherPattern(0.5, gfx.image.kDitherTypeBayer4x4)
    gfx.drawLine(sx + 2, midYScope, sx + sw - 2, midYScope)
    gfx.setColor(gfx.kColorWhite)

    -- Procedural Live Waveform tailored to dominant underwater source!
    local str = hy.dominantStrength or 0
    local kind = hy.dominantKind or "STATIC"
    local t = voyage.time
    local prevX, prevY

    for px = 0, sw - 4, 3 do
        local u = px / sw
        local amp = 0
        if str < 0.07 then
            amp = math.sin(u * 40 + t * 18) * 1.6
        elseif kind == "BEACON" then
            -- Deep steady majestic lighthouse horn sine
            amp = math.sin(u * 14 - t * 6.5) * (6 + str * 24)
        elseif kind == "WRECK" then
            -- Resonant metallic bell overtone
            local env = 0.5 + 0.5 * math.sin(t * 4.8)
            amp = (math.sin(u * 32 - t * 12) * 0.7 + math.sin(u * 68 + t * 9) * 0.3) * (5 + str * 24 * env)
        elseif kind == "LEVIATHAN" then
            -- Sharp eerie double-spike heartbeat pulse
            local phase = (u * 2.0 - t * 1.1) % 1.0
            local spike = (phase < 0.12) and math.sin((phase / 0.12) * math.pi) or ((phase > 0.20 and phase < 0.30) and -0.7 * math.sin(((phase - 0.20) / 0.10) * math.pi) or 0)
            amp = spike * (10 + str * 26) + math.sin(u * 18 + t * 4) * 2
        else
            -- REEF: jagged breaking surf noise
            local pseudo = math.sin(px * 12.9898 + t * 31.4) * 43758.5453
            local n = (pseudo - math.floor(pseudo)) * 2 - 1
            amp = n * (5 + str * 23)
        end

        local curX = sx + 2 + px
        local curY = MathUtil.clamp(midYScope + amp, sy + 4, sy + sh - 4)
        if prevX then
            gfx.drawLine(prevX, prevY, curX, curY)
        end
        prevX, prevY = curX, curY
    end

    -- Classification Readout (strictly fits within 190px right panel)
    UIGfx.useMonoFont()
    gfx.setColor(gfx.kColorBlack)
    local kindDesc = "OPEN WATER"
    if str >= 0.08 then
        if kind == "BEACON" then kindDesc = "LIGHTHOUSE"
        elseif kind == "WRECK" then kindDesc = "BELL / WRECK"
        elseif kind == "LEVIATHAN" then kindDesc = "LEVIATHAN!!"
        elseif kind == "REEF" then kindDesc = "REEF SURF"
        end
    end

    gfx.drawText("SIG:", rx + 10, 107)
    gfx.drawTextAligned(kindDesc, rx + rw - 10, 107, kTextAlignment.right)

    -- Signal Strength Bar
    UIGfx.drawGauge(rx + 10, 125, rw - 20, 9, "GAIN", math.floor(str * 100), 100)

    -- Stereo Pan Balance Indicator (< L  |  R >)
    local panY = 155
    gfx.drawText("L", rx + 10, panY - 3)
    gfx.drawText("R", rx + rw - 18, panY - 3)
    gfx.drawLine(rx + 24, panY + 4, rx + rw - 24, panY + 4)
    local panCenter = rx + rw * 0.5
    gfx.drawLine(panCenter, panY, panCenter, panY + 8)
    local dotX = panCenter + (hy.dominantPan or 0) * ((rw - 56) * 0.5)
    gfx.fillCircleAtPoint(dotX, panY + 4, 4)

    -- Bearing Log CTA Box
    gfx.drawRect(rx + 8, 171, rw - 16, 38)
    gfx.drawTextAligned("[B] LOG BEARING", rx + rw * 0.5, 176, kTextAlignment.center)
    gfx.drawTextAligned("CHARTED: " .. tostring(#sec.bearings) .. "/8", rx + rw * 0.5, 192, kTextAlignment.center)
end

return HydrophoneView
