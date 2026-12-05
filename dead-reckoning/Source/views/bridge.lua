-- Bridge & Etched Sea Chart View
-- Left: 238x216 Chalk Sea Chart centered on Estimated Ship Position
-- Right: 158x216 Brass Bridge Console (Compass, Telegraph, Hull/Coal/Flares, Threat Needle)

BridgeView = {}

local CHART_X = 2
local CHART_Y = 2
local CHART_W = 238
local CHART_H = 216
local CHART_CX = CHART_X + CHART_W * 0.5
local CHART_CY = CHART_Y + CHART_H * 0.5
local CHART_SCALE = 0.52 -- pixels per world unit

function BridgeView.handleInput(voyage, crankChange, isDocked, btnControls)
    local ship = voyage.ship
    ship.helmLocked = isDocked and not btnControls

    -- Crank steers the brass ship helm unless docked (Helm Lock)
    if not isDocked and math.abs(crankChange) > 0.05 then
        ship.heading = MathUtil.wrapAngle(ship.heading + crankChange * 0.85)
        Audio.onCrankMove(crankChange, "BRIDGE")
    end

    -- Crank-free accessibility steering (Left/Right steers helm in Btn Controls mode)
    if btnControls then
        if playdate.buttonIsPressed(playdate.kButtonLeft) then
            ship.heading = MathUtil.wrapAngle(ship.heading - 2.6)
        elseif playdate.buttonIsPressed(playdate.kButtonRight) then
            ship.heading = MathUtil.wrapAngle(ship.heading + 2.6)
        end
    end

    -- Up / Down adjusts Engine Telegraph
    if playdate.buttonJustPressed(playdate.kButtonUp) then
        if ship.telegraph < #World.TELEGRAPH then
            ship.telegraph = ship.telegraph + 1
            Audio.playTelegraphClick(ship.telegraph)
        end
    elseif playdate.buttonJustPressed(playdate.kButtonDown) then
        if ship.telegraph > 1 then
            ship.telegraph = ship.telegraph - 1
            Audio.playTelegraphClick(ship.telegraph)
        end
    end

    -- B sounds the Brass Foghorn (accessible to left thumb while cranking!)
    if playdate.buttonJustPressed(playdate.kButtonB) then
        World.soundFoghorn(voyage)
    end

    -- A fires a Signal Flare (in default mode; in Btn Controls mode A cycles stations & System Menu fires flare)
    if not btnControls and playdate.buttonJustPressed(playdate.kButtonA) then
        World.fireFlare(voyage)
    end
end

local function worldToChart(wx, wy, centerX, centerY, snapEven)
    local sx = CHART_CX + (wx - centerX) * CHART_SCALE
    local sy = CHART_CY + (wy - centerY) * CHART_SCALE
    if snapEven then
        sx = math.floor(sx * 0.5) * 2
        sy = math.floor(sy * 0.5) * 2
    end
    return sx, sy
end

function BridgeView.draw(voyage, reduceFlash, btnControls)
    local gfx = playdate.graphics
    local sec = voyage.sector
    local ship = voyage.ship

    -- 1. Draw Etched Sea Chart Frame
    UIGfx.drawBrassPanel(CHART_X, CHART_Y, CHART_W, CHART_H, true)

    -- Clip strictly to interior of chart
    gfx.setClipRect(CHART_X + 3, CHART_Y + 3, CHART_W - 6, CHART_H - 6)

    -- Subtle nautical latitude/longitude grid anchored to world coordinates
    local gridWorldStep = 80
    local offX = -(ship.estX % gridWorldStep) * CHART_SCALE
    local offY = -(ship.estY % gridWorldStep) * CHART_SCALE
    if reduceFlash then
        offX = math.floor(offX * 0.5) * 2
        offY = math.floor(offY * 0.5) * 2
    end
    gfx.setDitherPattern(0.75, gfx.image.kDitherTypeBayer4x4)
    for gx = CHART_CX + offX - 240, CHART_CX + offX + 240, gridWorldStep * CHART_SCALE do
        gfx.drawLine(gx, CHART_Y + 3, gx, CHART_Y + CHART_H - 3)
    end
    for gy = CHART_CY + offY - 240, CHART_CY + offY + 240, gridWorldStep * CHART_SCALE do
        gfx.drawLine(CHART_X + 3, gy, CHART_X + CHART_W - 3, gy)
    end
    gfx.setColor(gfx.kColorBlack)

    -- Draw Flare illumination ring if active
    if sec.flareTimer > 0 then
        local fr = 165 * CHART_SCALE
        gfx.setDitherPattern(0.5, gfx.image.kDitherTypeDiagonalLine)
        gfx.drawCircleAtPoint(CHART_CX, CHART_CY, fr)
        gfx.setColor(gfx.kColorBlack)
    end

    -- Draw Logged Hydrophone Bearing Lines
    for _, b in ipairs(sec.bearings) do
        local bx, by = worldToChart(b.x, b.y, ship.estX, ship.estY)
        local vx, vy = MathUtil.bearingToVec(b.angle)
        UIGfx.drawDashedLine(bx, by, bx + vx * 240, by + vy * 240, 3, 5)
        -- Tiny origin dot
        gfx.fillCircleAtPoint(bx, by, 2)
    end

    -- Draw Known Lighthouse Bearing Guide (etched after Sextant fix or logbook)
    local lh = sec.lighthouse
    if lh.knownBearing and not lh.charted then
        local vx, vy = MathUtil.bearingToVec(lh.knownBearing)
        local ex = CHART_CX + vx * 96
        local ey = CHART_CY + vy * 96
        -- Edge chevron pointing toward Sector Lighthouse
        gfx.fillCircleAtPoint(ex, ey, 3)
        gfx.drawLine(ex, ey, ex - vx * 9, ey - vy * 9)
        UIGfx.drawLabelBox("LT", ex + 4, ey - 6)
    end

    -- Draw Charted Reefs (stippled rocky polygons; crisp hatch/2px snap in Reduce Flashing)
    for _, r in ipairs(sec.reefs) do
        if r.charted then
            local rx, ry = worldToChart(r.x, r.y, ship.estX, ship.estY, reduceFlash)
            if rx > CHART_X - 30 and rx < CHART_X + CHART_W + 30 and ry > CHART_Y - 30 and ry < CHART_Y + CHART_H + 30 then
                local pts = {}
                for _, v in ipairs(r.verts) do
                    local vx, vy = MathUtil.bearingToVec(v.angle)
                    table.insert(pts, rx + vx * v.r * CHART_SCALE)
                    table.insert(pts, ry + vy * v.r * CHART_SCALE)
                end
                if reduceFlash then
                    gfx.setColor(gfx.kColorWhite)
                    gfx.fillPolygon(table.unpack(pts))
                    gfx.setColor(gfx.kColorBlack)
                    gfx.setLineWidth(2)
                    gfx.drawPolygon(table.unpack(pts))
                    gfx.setLineWidth(1)
                    gfx.drawLine(rx - 4, ry - 4, rx + 4, ry + 4)
                    gfx.drawLine(rx + 4, ry - 4, rx - 4, ry + 4)
                else
                    gfx.setDitherPattern(0.35, gfx.image.kDitherTypeBayer4x4)
                    gfx.fillPolygon(table.unpack(pts))
                    gfx.setColor(gfx.kColorBlack)
                    gfx.drawPolygon(table.unpack(pts))
                end
            end
        end
    end

    -- Draw Charted Wrecks / Bell Buoys
    for _, w in ipairs(sec.wrecks) do
        if w.charted then
            local wx, wy = worldToChart(w.x, w.y, ship.estX, ship.estY)
            if wx > CHART_X - 20 and wx < CHART_X + CHART_W + 20 and wy > CHART_Y - 20 and wy < CHART_Y + CHART_H + 20 then
                if w.salvaged then
                    gfx.drawLine(wx - 4, wy - 4, wx + 4, wy + 4)
                    gfx.drawLine(wx + 4, wy - 4, wx - 4, wy + 4)
                else
                    -- Diamond bell-buoy glyph
                    gfx.setColor(gfx.kColorWhite)
                    gfx.fillPolygon(wx, wy - 6, wx + 6, wy, wx, wy + 6, wx - 6, wy)
                    gfx.setColor(gfx.kColorBlack)
                    gfx.drawPolygon(wx, wy - 6, wx + 6, wy, wx, wy + 6, wx - 6, wy)
                    gfx.fillCircleAtPoint(wx, wy, 2)
                end
            end
        end
    end

    -- Draw Charted Lighthouse (Sector Exit!)
    if lh.charted then
        local lx, ly = worldToChart(lh.x, lh.y, ship.estX, ship.estY)
        -- Rotating lighthouse beam
        local beamAngle = MathUtil.wrapAngle(voyage.time * 55)
        local bx, by = MathUtil.bearingToVec(beamAngle)
        gfx.drawLine(lx, ly, lx + bx * 26, ly + by * 26)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(lx, ly, 8)
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(2)
        gfx.drawCircleAtPoint(lx, ly, 8)
        gfx.setLineWidth(1)
        gfx.fillCircleAtPoint(lx, ly, 3)
        UIGfx.drawLabelBox("LIGHT", lx, ly + 10, kTextAlignment.center)
    end

    -- Draw Chalk Dead-Reckoning Wake Trail
    if #sec.trail >= 2 then
        for i = 2, #sec.trail do
            local x1, y1 = worldToChart(sec.trail[i - 1].x, sec.trail[i - 1].y, ship.estX, ship.estY)
            local x2, y2 = worldToChart(sec.trail[i].x, sec.trail[i].y, ship.estX, ship.estY)
            gfx.drawLine(x1, y1, x2, y2)
        end
    end

    -- Draw Post-Fix Drift Correction Vector
    if sec.driftFlash then
        local fx, fy = worldToChart(sec.driftFlash.fromX, sec.driftFlash.fromY, ship.estX, ship.estY)
        local tx, ty = worldToChart(sec.driftFlash.toX, sec.driftFlash.toY, ship.estX, ship.estY)
        UIGfx.drawDashedLine(fx, fy, tx, ty, 3, 2)
        gfx.drawCircleAtPoint(fx, fy, 3)
    end

    -- Draw Expanding Foghorn Echo Rings
    for _, ring in ipairs(sec.echoRings) do
        local rx, ry = worldToChart(ring.x, ring.y, ship.estX, ship.estY)
        UIGfx.drawDashedCircle(rx, ry, ring.radius * CHART_SCALE, 20)
    end

    -- Draw Transient Foghorn Echo Blips
    for _, blip in ipairs(sec.echoBlips) do
        local bx, by = worldToChart(blip.x, blip.y, ship.estX, ship.estY, reduceFlash)
        if blip.kind == "LEVIATHAN" then
            -- Steady bold warning X in Reduce Flashing; gentle 2 Hz pulse otherwise
            local show = reduceFlash or (math.floor(voyage.time * 2) % 2 == 0)
            if show then
                gfx.setLineWidth(2)
                gfx.drawCircleAtPoint(bx, by, 7)
                gfx.drawLine(bx - 5, by - 5, bx + 5, by + 5)
                gfx.drawLine(bx + 5, by - 5, bx - 5, by + 5)
                gfx.setLineWidth(1)
            end
        elseif blip.kind == "BEACON" then
            gfx.drawCircleAtPoint(bx, by, 7)
            gfx.drawCircleAtPoint(bx, by, 4)
        elseif blip.kind == "WRECK" then
            gfx.drawRect(bx - 4, by - 4, 8, 8)
        else
            gfx.fillCircleAtPoint(bx, by, 3)
        end
    end

    -- Draw Drift Uncertainty Circle around Estimated Ship Position
    local uncR = MathUtil.clamp(ship.uncertainty * CHART_SCALE, 5, 76)
    UIGfx.drawDashedCircle(CHART_CX, CHART_CY, uncR, math.max(12, math.floor(uncR * 0.6)))

    -- Short forward course vector
    local hx, hy = MathUtil.bearingToVec(ship.heading)
    UIGfx.drawDashedLine(CHART_CX, CHART_CY, CHART_CX + hx * 26, CHART_CY + hy * 26, 3, 3)

    -- Ship Glyph (always at chart center = estimated position)
    UIGfx.drawShipGlyph(CHART_CX, CHART_CY, ship.heading, 7)

    -- Chart corner legend (promoted DRIFT readout to readable 14px mono!)
    UIGfx.drawLabelBox("N", CHART_X + 7, CHART_Y + 6)
    UIGfx.useMonoFont()
    local driftStr = string.format("DRIFT:%d", math.floor(ship.uncertainty))
    local dw = #driftStr * 8 + 6
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(CHART_X + CHART_W - dw - 5, CHART_Y + 5, dw, 15)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(CHART_X + CHART_W - dw - 5, CHART_Y + 5, dw, 15)
    gfx.drawTextAligned(driftStr, CHART_X + CHART_W - 8, CHART_Y + 6, kTextAlignment.right)

    -- Unclip
    gfx.clearClipRect()

    -- 2. Draw Right-Side Brass Bridge Console
    UIGfx.useMonoFont()
    local cx = 242
    local cw = 156
    UIGfx.drawBrassPanel(cx, 2, cw, 216, true)
    UIGfx.drawHeaderBar(cx + 3, 5, cw - 6, 17, "SEC " .. voyage.sectorIndex .. " BRIDGE")

    -- Brass Compass Rose (top left of console)
    local compX = cx + 42
    local compY = 58
    UIGfx.drawCompassRose(compX, compY, 29, ship.heading, ship.helmLocked)

    local hdgStr = string.format("%03d %s", math.floor(ship.heading + 0.5) % 360, MathUtil.bearingToCompassText(ship.heading))
    gfx.drawTextAligned(hdgStr, compX, 92, kTextAlignment.center)

    -- Engine Telegraph Box (top right of console)
    local tx = cx + 82
    local ty = 26
    local tw = 68
    local th = 79
    gfx.drawRect(tx, ty, tw, th)
    gfx.drawTextAligned("STEAM", tx + tw * 0.5, ty + 2, kTextAlignment.center)
    for i = #World.TELEGRAPH, 1, -1 do
        local tItem = World.TELEGRAPH[i]
        local rowY = ty + 17 + (#World.TELEGRAPH - i) * 15
        if i == ship.telegraph then
            gfx.fillRect(tx + 3, rowY, tw - 6, 14)
            gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
            gfx.drawTextAligned(tItem.name, tx + tw * 0.5, rowY + 1, kTextAlignment.center)
            gfx.setImageDrawMode(gfx.kDrawModeCopy)
        else
            gfx.drawTextAligned(tItem.name, tx + tw * 0.5, rowY + 1, kTextAlignment.center)
        end
    end

    -- Gauges: HULL & COAL
    UIGfx.drawGauge(cx + 8, 111, cw - 16, 10, "HULL", ship.hull, ship.maxHull)
    UIGfx.drawGauge(cx + 8, 139, cw - 16, 10, "COAL", ship.coal, ship.maxCoal)

    -- Flares & Leviathan Acoustic Threat Indicator
    gfx.drawText("FLARES", cx + 8, 168)
    for i = 1, ship.maxFlares do
        local fx = cx + 64 + (i - 1) * 15
        if i <= ship.flares then
            gfx.fillRect(fx, 169, 10, 11)
        else
            gfx.drawRect(fx, 169, 10, 11)
        end
    end

    -- Acoustic Warning / Controls Footer inside Console
    local lev = sec.leviathan
    local dLev = MathUtil.dist(ship.trueX, ship.trueY, lev.x, lev.y)
    if lev.state == "STALKING" and dLev < 170 then
        local invertAlert = (not reduceFlash) and (math.floor(voyage.time * 2) % 2 == 0)
        if invertAlert or reduceFlash then
            gfx.fillRect(cx + 6, 188, cw - 12, 22)
            gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
            gfx.drawTextAligned("! DEEP STALKER !", cx + cw * 0.5, 193, kTextAlignment.center)
            gfx.setImageDrawMode(gfx.kDrawModeCopy)
        else
            gfx.drawRect(cx + 6, 188, cw - 12, 22)
            gfx.drawTextAligned("CUT STEAM/FLARE", cx + cw * 0.5, 193, kTextAlignment.center)
        end
    else
        gfx.drawLine(cx + 6, 188, cx + cw - 6, 188)
        local ctrlTxt = btnControls and "B:HORN  A:TOOL" or "B:HORN  A:FLARE"
        gfx.drawTextAligned(ctrlTxt, cx + cw * 0.5, 194, kTextAlignment.center)
    end
end

return BridgeView
