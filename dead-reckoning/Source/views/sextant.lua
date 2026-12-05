-- Brass Sextant Eyepiece View
-- Align reflected celestial star onto the rolling sea horizon with the Crank
-- while steadying the spirit-level bubble (Accelerometer Tilt or Up/Down Trim).
-- Press B or Dock the Crank to snap a celestial fix!

SextantView = {}

local LENS_CX = 132
local LENS_CY = 110
local LENS_R = 88

function SextantView.handleInput(voyage, crankChange, isDocked, justDocked, useTilt, btnControls)
    local sx = voyage.sector.sextant

    -- Crank drives the brass vernier micrometer mirror
    if not isDocked and math.abs(crankChange) > 0.05 then
        sx.mirrorAngle = MathUtil.clamp(sx.mirrorAngle + crankChange * 0.22, 0, 75)
        Audio.onCrankMove(crankChange, "SEXTANT")
    end

    -- Crank-free accessibility mirror control (Left/Right in Btn Controls mode)
    if btnControls then
        if playdate.buttonIsPressed(playdate.kButtonRight) then
            sx.mirrorAngle = MathUtil.clamp(sx.mirrorAngle + 0.9, 0, 75)
        elseif playdate.buttonIsPressed(playdate.kButtonLeft) then
            sx.mirrorAngle = MathUtil.clamp(sx.mirrorAngle - 0.9, 0, 75)
        end
    end

    -- Manual Up/Down trim when Accelerometer Tilt is off (or fine trim even with tilt)
    if not useTilt then
        if playdate.buttonIsPressed(playdate.kButtonUp) then
            sx.trimOffset = MathUtil.clamp(sx.trimOffset + 0.045, -1.0, 1.0)
        elseif playdate.buttonIsPressed(playdate.kButtonDown) then
            sx.trimOffset = MathUtil.clamp(sx.trimOffset - 0.045, -1.0, 1.0)
        else
            -- Gentle return spring toward neutral trim
            sx.trimOffset = sx.trimOffset * 0.96
        end
    end

    -- Snap Fix via B button OR physically clicking the Crank into its magnetic dock!
    if playdate.buttonJustPressed(playdate.kButtonB) or justDocked then
        World.takeSextantSight(voyage)
    end
end

function SextantView.draw(voyage, useTilt)
    local gfx = playdate.graphics
    local sec = voyage.sector
    local sx = sec.sextant
    local ship = voyage.ship

    -- Dark instrument housing background
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 0, 248, 220)

    -- Subtle etched corner screws on eyepiece housing
    gfx.setColor(gfx.kColorWhite)
    gfx.drawCircleAtPoint(14, 14, 4)
    gfx.drawCircleAtPoint(234, 14, 4)
    gfx.drawCircleAtPoint(14, 204, 4)
    gfx.drawCircleAtPoint(234, 204, 4)

    -- Outer Brass Eyepiece Bezel
    gfx.setColor(gfx.kColorWhite)
    gfx.fillCircleAtPoint(LENS_CX, LENS_CY, LENS_R + 7)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(2)
    gfx.drawCircleAtPoint(LENS_CX, LENS_CY, LENS_R + 7)
    gfx.drawCircleAtPoint(LENS_CX, LENS_CY, LENS_R + 2)
    gfx.setLineWidth(1)

    -- Vernier ticks around outer brass ring
    for deg = 0, 350, 10 do
        local vx, vy = MathUtil.bearingToVec(deg)
        local r1 = (deg % 30 == 0) and (LENS_R + 2) or (LENS_R + 4)
        gfx.drawLine(LENS_CX + vx * r1, LENS_CY + vy * r1, LENS_CX + vx * (LENS_R + 7), LENS_CY + vy * (LENS_R + 7))
    end

    -- Interior of Circular Lens
    gfx.setColor(gfx.kColorWhite)
    gfx.fillCircleAtPoint(LENS_CX, LENS_CY, LENS_R)

    -- Draw inside lens bounds
    local horizonY = LENS_CY + math.floor(sx.bubblePos * 16)
    local tiltSlope = sx.bubblePos * 0.22

    -- Sea below horizon (delicate stippled water clipped inside circle via scanline spans)
    gfx.setColor(gfx.kColorBlack)
    gfx.setDitherPattern(0.72, gfx.image.kDitherTypeBayer4x4)
    for dy = -LENS_R + 2, LENS_R - 2 do
        local py = LENS_CY + dy
        if py >= horizonY then
            local halfSpan = math.floor(math.sqrt(math.max(0, LENS_R * LENS_R - dy * dy)))
            local leftX = LENS_CX - halfSpan + 1
            local rightX = LENS_CX + halfSpan - 1
            gfx.drawLine(leftX, py, rightX, py)
        end
    end
    gfx.setColor(gfx.kColorBlack)

    -- Animated wave horizon line
    local prevX, prevY
    for dx = -LENS_R + 4, LENS_R - 4, 6 do
        local px = LENS_CX + dx
        local maxDy = math.sqrt(math.max(0, LENS_R * LENS_R - dx * dx)) - 2
        local wave = math.sin(sec.swellTime * 3.2 + dx * 0.09) * 2.2
        local wy = horizonY + dx * tiltSlope + wave
        wy = MathUtil.clamp(wy, LENS_CY - maxDy, LENS_CY + maxDy)
        if prevX then
            gfx.setLineWidth(2)
            gfx.drawLine(prevX, prevY, px, wy)
            gfx.setLineWidth(1)
        end
        prevX, prevY = px, wy
    end

    -- Fine optical reticle crosshairs
    gfx.setDitherPattern(0.5, gfx.image.kDitherTypeBayer4x4)
    gfx.drawLine(LENS_CX, LENS_CY - LENS_R + 6, LENS_CX, LENS_CY + LENS_R - 6)
    gfx.drawLine(LENS_CX - LENS_R + 6, LENS_CY, LENS_CX + LENS_R - 6, LENS_CY)
    gfx.setColor(gfx.kColorBlack)

    -- Reflected Star position: when mirrorAngle == starAngle, star sits right ON horizonY!
    local angleDelta = sx.starAngle - sx.mirrorAngle -- positive = star still above horizon
    local starY = horizonY - angleDelta * 2.6
    starY = MathUtil.clamp(starY, LENS_CY - LENS_R + 12, LENS_CY + LENS_R - 12)

    -- Draw Celestial Star / Beacon Glint (bright 8-point nautical star)
    local starX = LENS_CX
    gfx.setColor(gfx.kColorWhite)
    gfx.fillCircleAtPoint(starX, starY, 8)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawLine(starX - 9, starY, starX + 9, starY)
    gfx.drawLine(starX, starY - 9, starX, starY + 9)
    gfx.drawLine(starX - 5, starY - 5, starX + 5, starY + 5)
    gfx.drawLine(starX + 5, starY - 5, starX - 5, starY + 5)
    gfx.fillCircleAtPoint(starX, starY, 3)

    -- Lock Reticle Brackets when close to perfect sight!
    if sx.lockQuality > 0.72 then
        local r = (sx.lockQuality > 0.88) and 11 or 15
        gfx.setLineWidth(2)
        -- 4 corner target ticks around star
        gfx.drawLine(starX - r, starY - r, starX - r + 4, starY - r)
        gfx.drawLine(starX - r, starY - r, starX - r, starY - r + 4)
        gfx.drawLine(starX + r, starY - r, starX + r - 4, starY - r)
        gfx.drawLine(starX + r, starY - r, starX + r, starY - r + 4)
        gfx.drawLine(starX - r, starY + r, starX - r + 4, starY + r)
        gfx.drawLine(starX - r, starY + r, starX - r, starY + r - 4)
        gfx.drawLine(starX + r, starY + r, starX + r - 4, starY + r)
        gfx.drawLine(starX + r, starY + r, starX + r, starY + r - 4)
        gfx.setLineWidth(1)
    end

    -- Spirit-Level Bubble Vial (mounted at bottom of lens)
    local vialW = 96
    local vialH = 14
    local vialX = LENS_CX - vialW * 0.5
    local vialY = LENS_CY + 52
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRoundRect(vialX, vialY, vialW, vialH, 6)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRoundRect(vialX, vialY, vialW, vialH, 6)
    -- Center level marks
    gfx.drawLine(LENS_CX - 9, vialY, LENS_CX - 9, vialY + vialH)
    gfx.drawLine(LENS_CX + 9, vialY, LENS_CX + 9, vialY + vialH)
    -- Bubble bead
    local bubbleX = LENS_CX + sx.bubblePos * (vialW * 0.42)
    local isLevel = math.abs(sx.bubblePos) < 0.23
    if isLevel then
        gfx.fillCircleAtPoint(bubbleX, vialY + vialH * 0.5, 5)
    else
        gfx.drawCircleAtPoint(bubbleX, vialY + vialH * 0.5, 5)
        gfx.drawCircleAtPoint(bubbleX, vialY + vialH * 0.5, 3)
    end

    -- Re-draw crisp inner bezel ring to clean any stray marks
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(2)
    gfx.drawCircleAtPoint(LENS_CX, LENS_CY, LENS_R)
    gfx.setLineWidth(1)

    -- 2. Right Brass Vernier Readout Panel
    UIGfx.useMonoFont()
    local px = 250
    local pw = 148
    UIGfx.drawBrassPanel(px, 2, pw, 216, true)
    UIGfx.drawHeaderBar(px + 3, 5, pw - 6, 17, "BRASS SEXTANT")

    -- Vernier Angle Readout
    gfx.drawText("ARC:", px + 10, 28)
    gfx.drawTextAligned(string.format("%4.1f DEG", sx.mirrorAngle), px + pw - 10, 28, kTextAlignment.right)

    -- Horizontal Vernier Scale Bar
    local barX = px + 10
    local barY = 46
    local barW = pw - 20
    local barH = 10
    gfx.drawRect(barX, barY, barW, barH)
    local ratio = sx.mirrorAngle / 75
    gfx.fillRect(barX + 2, barY + 2, math.floor((barW - 4) * ratio), barH - 4)

    -- Drift Uncertainty readout
    gfx.drawText("DRIFT:", px + 10, 64)
    gfx.drawTextAligned(string.format("+/-%d", math.floor(ship.uncertainty)), px + pw - 10, 64, kTextAlignment.right)

    -- Alignment Readiness Meter
    UIGfx.drawGauge(px + 10, 84, pw - 20, 10, "ALIGN", math.floor(sx.lockQuality * 100), 100)

    -- Feedback Banner OR Controls Guide (strictly <= 15 chars inside 148px panel)
    if sx.lastResultTimer > 0 and sx.lastResult then
        gfx.fillRect(px + 8, 122, pw - 16, 28)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        local msg = sx.lastResult == "PERFECT" and "CLEAN FIX!" or (sx.lastResult == "FAIR" and "ROUGH FIX" or "OFF HORIZON")
        gfx.drawTextAligned(msg, px + pw * 0.5, 130, kTextAlignment.center)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
    else
        gfx.drawLine(px + 8, 120, px + pw - 8, 120)
        gfx.drawTextAligned("1.CRANK STAR DN", px + pw * 0.5, 127, kTextAlignment.center)
        if useTilt then
            gfx.drawTextAligned("2.TILT TO LEVEL", px + pw * 0.5, 144, kTextAlignment.center)
        else
            gfx.drawTextAligned("2.UP/DN: LEVEL", px + pw * 0.5, 144, kTextAlignment.center)
        end
    end

    -- Snap Fix CTA Box
    gfx.drawRect(px + 8, 168, pw - 16, 40)
    gfx.drawTextAligned("[B] OR DOCK", px + pw * 0.5, 174, kTextAlignment.center)
    gfx.drawTextAligned("CRANK = FIX", px + pw * 0.5, 190, kTextAlignment.center)
end

return SextantView
