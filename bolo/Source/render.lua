-- 1-Bit Brutalist Reactor Renderer & Large-Type UI for BOLO (400x240 @ 50 FPS)

Render = {}

local gfx = playdate and playdate.graphics

local fontMono = nil
local fontMed = nil
local fontBold = nil
local fontBig = nil

function Render.init()
    if not gfx then return end
    fontMono = gfx.font.new("fonts/Roobert-9-Mono-Condensed")
    fontMed = gfx.font.new("fonts/Roobert-11-Medium")
    fontBold = gfx.font.new("fonts/Roobert-11-Bold")
    fontBig = gfx.font.new("fonts/Roobert-20-Medium")
    if fontMono then gfx.setFont(fontMono) end
end

local function setFont(f)
    if f then gfx.setFont(f) end
end

local function drawCentered(text, cx, y, f)
    setFont(f)
    local w = gfx.getTextSize(text)
    gfx.drawText(text, math.floor(cx - w / 2), math.floor(y))
end

local function drawPolyRing(cx, cy, r, sides, rotRad, fill)
    local pts = {}
    for i = 0, sides - 1 do
        local a = rotRad + (i / sides) * math.pi * 2
        pts[#pts + 1] = cx + math.cos(a) * r
        pts[#pts + 1] = cy + math.sin(a) * r
    end
    if fill then
        gfx.fillPolygon(table.unpack(pts))
    else
        gfx.drawPolygon(table.unpack(pts))
    end
end

local function drawDashedLine(x1, y1, x2, y2, dashLen, gapLen)
    local dx, dy = x2 - x1, y2 - y1
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist < 1 then return end
    local ux, uy = dx / dist, dy / dist
    local pos = 0
    while pos < dist do
        local e = math.min(dist, pos + dashLen)
        gfx.drawLine(x1 + ux * pos, y1 + uy * pos, x1 + ux * e, y1 + uy * e)
        pos = pos + dashLen + gapLen
    end
end

function Render.drawTitle(g)
    gfx.clear(gfx.kColorWhite)

    -- Subtle brutalist corner brackets
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(2)
    gfx.drawRect(8, 8, 384, 224)
    gfx.setLineWidth(1)
    gfx.drawRect(12, 12, 376, 216)

    -- Animated centrifugal tether emblem on the right side
    local cx, cy = 320, 108
    gfx.setDitherPattern(0.75, gfx.image.kDitherTypeBayer8x8)
    gfx.drawCircleAtPoint(cx, cy, 50)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawCircleAtPoint(cx, cy, 36)
    -- Player drone center
    gfx.fillCircleAtPoint(cx, cy, 8)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillCircleAtPoint(cx, cy, 3)
    gfx.setColor(gfx.kColorBlack)
    -- Spinning tether + blazing orb + tangent aim line
    local rad = math.rad(g.tetherAngle)
    local tx = cx + math.cos(rad) * 36
    local ty = cy + math.sin(rad) * 36
    gfx.setLineWidth(2)
    gfx.drawLine(cx, cy, tx, ty)
    gfx.fillCircleAtPoint(tx, ty, 7)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillCircleAtPoint(tx, ty, 3)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(1)
    -- Tangent vector preview
    local trad = rad + math.pi / 2
    drawDashedLine(tx, ty, tx + math.cos(trad) * 34, ty + math.sin(trad) * 34, 4, 3)

    -- Title & Tagline on the left
    setFont(fontBig)
    gfx.drawText("BOLO", 26, 26)
    gfx.fillRect(26, 58, 214, 3)

    setFont(fontBold)
    gfx.drawText("TETHER-WHIP ARCADE", 26, 68)

    setFont(fontMono)
    gfx.drawText("CRANK  Spin tether", 26, 94)
    gfx.drawText("HOLD B Catch orb / bolt", 26, 108)
    gfx.drawText("REL B  Slingshot tangent", 26, 122)
    gfx.drawText("REV    Yo-Yo Parry pulse", 26, 136)

    -- Mode selector strip (ARCADE vs DAILY)
    local isDailySel = (g.titleSelect == "DAILY")
    local info = g.todayInfo or Bolo.getDailyInfo()
    gfx.fillRect(26, 154, 224, 18)
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    setFont(fontMono)
    local modeTxt = isDailySel and ("< DAILY: " .. info.mod.name .. " >") or "< MODE: ARCADE >"
    drawCentered(modeTxt, 138, 157, fontMono)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)

    -- Best record / Daily info line
    setFont(fontMono)
    if isDailySel then
        local db = (g.dailyBestDate == info.dateStr) and g.dailyBestScore or 0
        gfx.drawText(string.format("%s  BEST:%06d", info.dateStr, db), 26, 178)
    elseif g.bestScore > 0 then
        gfx.drawText(string.format("BEST %06d   WAVE %d", g.bestScore, g.bestWave), 26, 178)
    else
        gfx.drawText("DAILY: " .. info.dateStr .. " READY", 26, 178)
    end

    -- Bottom prompt bar
    gfx.fillRect(16, 200, 368, 22)
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    drawCentered("A: LAUNCH  |  L/R: MODE  |  B: MANUAL", 200, 204, fontMono)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)
end

local MANUAL_LINES = {
    { bold = true, text = "1. CATCH & SLINGSHOT" },
    { text = "Hold B to open the magnetic catch ring" },
    { text = "on your tether tip. Sweep over drifting" },
    { text = "Plasma Orbs or enemy bolts to snag them." },
    { text = "Release B to fire along the dashed tangent!" },
    { text = "" },
    { bold = true, text = "2. CENTRIFUGAL CHARGE" },
    { text = "Whip the Crank faster to stretch your" },
    { text = "tether and charge payloads:" },
    { text = "- NORM: 1 dmg (bounces off armor)" },
    { text = "- CHRG: 2 dmg, pierces 3, breaks armor" },
    { text = "- SUPER: 3 dmg, full pierce + melee clip" },
    { text = "" },
    { bold = true, text = "3. REVERSE-CRANK YO-YO PARRY" },
    { text = "Reverse crank spin sharply (or tap A)" },
    { text = "to emit a Parry Shockwave that reflects" },
    { text = "nearby enemy bolts back as charged shots!" },
    { text = "" },
    { bold = true, text = "4. ENEMIES & REACTOR BOSS" },
    { text = "- Seekers: fast homing triangles." },
    { text = "- Cruisers: armored hexes (need CHRG)." },
    { text = "- Snipers: fire catchable square bolts." },
    { text = "- Boss (Every 3 waves): fire payloads" },
    { text = "  through the rotating shield gaps!" },
    { text = "" },
    { bold = true, text = "5. DAILY REACTOR CHALLENGES" },
    { text = "Press Left/Right on Title to pick DAILY." },
    { text = "Every calendar day generates a shared" },
    { text = "wave seed with 1 of 5 rotating modifiers:" },
    { text = "Overclock, Sniper Storm, Boss Rush," },
    { text = "Glass Hull, or Orb Surge." },
    { text = "" },
    { bold = true, text = "6. CRANK-FREE ACCESSIBILITY" },
    { text = "Open System Menu -> Spin: Auto to" },
    { text = "orbit & charge automatically with B," },
    { text = "and tap A for Yo-Yo Parry." },
}

Render.MANUAL_MAX_SCROLL = math.max(0, (#MANUAL_LINES * 18) - 166)

function Render.drawManual(g)
    gfx.clear(gfx.kColorWhite)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 0, 400, 28)
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    drawCentered("BOLO - TETHER PILOT MANUAL", 200, 6, fontBold)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)

    -- Scrollable body clipped cleanly between y=32..210
    gfx.setClipRect(10, 32, 372, 178)
    local y = 36 - math.floor(g.manualScroll)
    for _, line in ipairs(MANUAL_LINES) do
        if y >= 14 and y <= 214 then
            setFont(line.bold and fontBold or fontMed)
            gfx.drawText(line.text, 14, y)
        end
        y = y + 18
    end
    gfx.clearClipRect()

    -- Scrollbar on right
    local barX, barY, barH = 388, 34, 172
    gfx.drawRect(barX, barY, 6, barH)
    if Render.MANUAL_MAX_SCROLL > 0 then
        local ratio = g.manualScroll / Render.MANUAL_MAX_SCROLL
        local thumbH = 36
        local thumbY = barY + math.floor(ratio * (barH - thumbH))
        gfx.fillRect(barX + 1, thumbY, 4, thumbH)
    end

    -- Footer
    gfx.drawLine(0, 214, 400, 214)
    drawCentered("UP/DOWN OR CRANK: SCROLL   |   B: BACK", 200, 220, fontMono)
end

function Render.drawGameOver(g)
    gfx.clear(gfx.kColorWhite)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(3)
    gfx.drawRect(10, 10, 380, 220)
    gfx.setLineWidth(1)

    drawCentered(g.isDaily and "DAILY RUN ENDED" or "REACTOR BREACHED", 200, 24, fontBig)
    gfx.fillRect(60, 58, 280, 2)

    drawCentered(string.format("FINAL SCORE: %06d", g.score), 200, 74, fontBold)
    drawCentered(string.format("WAVE REACHED: %d", g.wave), 200, 98, fontMed)
    if g.isDaily and g.todayInfo then
        drawCentered(g.todayInfo.dateStr .. " - " .. g.todayInfo.mod.name, 200, 122, fontMono)
        drawCentered(string.format("DAILY BEST: %06d (W%d)", g.dailyBestScore, g.dailyBestWave), 200, 142, fontMed)
    else
        drawCentered(string.format("BEST RECORD: %06d  (WAVE %d)", g.bestScore, g.bestWave), 200, 130, fontMed)
    end

    gfx.fillRect(50, 176, 300, 30)
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    drawCentered("PRESS A: RELAUNCH   |   B: TITLE", 200, 184, fontMono)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)
end

local function drawHUD(g)
    local hx = 316
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(hx, 4, 80, 232)

    -- Header plate
    gfx.fillRect(hx, 4, 80, 20)
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    drawCentered(g.isDaily and "DAILY" or "BOLO", hx + 40, 7, fontMono)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)

    setFont(fontMono)
    -- Score
    gfx.drawText("SCORE", hx + 6, 30)
    gfx.drawText(string.format("%06d", g.score), hx + 6, 44)
    gfx.drawLine(hx + 4, 62, hx + 76, 62)

    -- Wave & Progress
    gfx.drawText("WAVE " .. g.wave, hx + 6, 68)
    if g.boss then
        gfx.drawText("BOSS HP", hx + 6, 82)
        gfx.drawRect(hx + 6, 97, 68, 8)
        local bw = math.floor(64 * math.max(0, g.boss.hp / g.boss.maxHp))
        gfx.fillRect(hx + 8, 99, bw, 4)
    else
        local left = math.max(0, g.waveQuota - g.killsInWave)
        gfx.drawText("FOES:" .. left, hx + 6, 82)
    end
    gfx.drawLine(hx + 4, 111, hx + 76, 111)

    -- Combo
    gfx.drawText("COMBO", hx + 6, 117)
    if g.combo > 1 then
        gfx.fillRect(hx + 6, 131, 34, 16)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        gfx.drawText("x" .. g.combo, hx + 12, 133)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
    else
        gfx.drawText("x1", hx + 10, 133)
    end
    gfx.drawLine(hx + 4, 152, hx + 76, 152)

    -- Centrifugal Spin Charge Meter
    local ratio, tier, label = Bolo.getChargeInfo(g)
    gfx.drawText("SPN:" .. label, hx + 6, 158)
    gfx.drawRect(hx + 6, 174, 68, 10)
    local fw = math.floor(64 * ratio)
    if fw > 0 then
        if tier == 3 then
            gfx.fillRect(hx + 8, 176, fw, 6)
        elseif tier == 2 then
            gfx.setDitherPattern(0.25, gfx.image.kDitherTypeBayer4x4)
            gfx.fillRect(hx + 8, 176, fw, 6)
            gfx.setColor(gfx.kColorBlack)
        else
            gfx.setDitherPattern(0.55, gfx.image.kDitherTypeBayer4x4)
            gfx.fillRect(hx + 8, 176, fw, 6)
            gfx.setColor(gfx.kColorBlack)
        end
    end
    gfx.drawLine(hx + 4, 190, hx + 76, 190)

    -- Hull Pips
    gfx.drawText("HULL", hx + 6, 196)
    for i = 1, g.maxHull do
        local px = hx + 8 + (i - 1) * 22
        if i <= g.hull then
            gfx.fillRect(px, 212, 16, 14)
        else
            gfx.drawRect(px, 212, 16, 14)
        end
    end
end

function Render.drawPlaying(g)
    gfx.clear(gfx.kColorWhite)

    -- Screen shake offset (disabled automatically when reduceFlashing is active)
    local ox, oy = 0, 0
    if g.shakeTimer > 0 and not g.reduceFlashing then
        ox = math.floor(math.sin(g.time * 90) * g.shakeMag)
        oy = math.floor(math.cos(g.time * 75) * g.shakeMag)
    end

    gfx.setDrawOffset(ox, oy)
    gfx.setClipRect(Bolo.ARENA_X, Bolo.ARENA_Y, Bolo.ARENA_W, Bolo.ARENA_H)

    -- Subtle brutalist reactor grid floor
    gfx.setColor(gfx.kColorBlack)
    for gx = Bolo.ARENA_X + 38, Bolo.ARENA_X + Bolo.ARENA_W - 10, 38 do
        for gy = Bolo.ARENA_Y + 38, Bolo.ARENA_Y + Bolo.ARENA_H - 10, 38 do
            gfx.drawPixel(gx, gy)
            gfx.drawPixel(gx + 1, gy)
        end
    end

    -- Parry Shockwave Ring
    if g.parryTimer > 0 then
        local prog = 1 - (g.parryTimer / 0.26)
        local r = 14 + prog * Bolo.PARRY_RADIUS
        gfx.setLineWidth(3)
        gfx.drawCircleAtPoint(g.px, g.py, r)
        gfx.setLineWidth(1)
        gfx.drawCircleAtPoint(g.px, g.py, math.max(4, r - 8))
    end

    -- Drifting Plasma Orbs (ammo)
    for _, o in ipairs(g.orbs) do
        local pr = o.r + math.sin(o.pulse) * 1.2
        gfx.setLineWidth(1)
        gfx.drawCircleAtPoint(o.x, o.y, pr + 2)
        gfx.fillCircleAtPoint(o.x, o.y, 4)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(o.x, o.y, 1.5)
        gfx.setColor(gfx.kColorBlack)
    end

    -- Reactor Core Boss
    if g.boss then
        local b = g.boss
        -- 3 Rotating Shield Arcs
        gfx.setLineWidth(4)
        for k = 0, 2 do
            local center = b.shieldAngle + k * 120
            local a1 = center - 28
            local a2 = center + 28
            -- Draw thick segmented arc
            local segs = 7
            for s = 0, segs - 1 do
                local t0 = math.rad(a1 + (a2 - a1) * (s / segs))
                local t1 = math.rad(a1 + (a2 - a1) * ((s + 1) / segs))
                gfx.drawLine(
                    b.x + math.cos(t0) * b.shieldR, b.y + math.sin(t0) * b.shieldR,
                    b.x + math.cos(t1) * b.shieldR, b.y + math.sin(t1) * b.shieldR
                )
            end
        end
        gfx.setLineWidth(2)
        if b.hitFlash > 0 then
            drawPolyRing(b.x, b.y, b.r, 8, math.rad(-b.shieldAngle * 0.5), false)
        else
            drawPolyRing(b.x, b.y, b.r, 8, math.rad(-b.shieldAngle * 0.5), true)
            gfx.setColor(gfx.kColorWhite)
            gfx.fillCircleAtPoint(b.x, b.y, 9)
            gfx.setColor(gfx.kColorBlack)
            gfx.fillCircleAtPoint(b.x, b.y, 4)
        end
        gfx.setLineWidth(1)
    end

    -- Enemies
    for _, e in ipairs(g.enemies) do
        if e.kind == "seeker" then
            -- Sharp directional triangle
            local a = e.angle
            local x1, y1 = e.x + math.cos(a) * 10, e.y + math.sin(a) * 10
            local x2, y2 = e.x + math.cos(a + 2.4) * 8, e.y + math.sin(a + 2.4) * 8
            local x3, y3 = e.x + math.cos(a - 2.4) * 8, e.y + math.sin(a - 2.4) * 8
            gfx.fillTriangle(x1, y1, x2, y2, x3, y3)
        elseif e.kind == "cruiser" then
            -- Heavy armored double-hexagon
            gfx.setLineWidth(2)
            drawPolyRing(e.x, e.y, e.r, 6, e.angle, e.hitFlash <= 0)
            gfx.setColor(gfx.kColorWhite)
            drawPolyRing(e.x, e.y, e.r - 4, 6, e.angle, false)
            gfx.setColor(gfx.kColorBlack)
            gfx.setLineWidth(1)
        elseif e.kind == "sniper" then
            -- Perimeter diamond turret
            drawPolyRing(e.x, e.y, e.r, 4, math.pi / 4 + e.angle * 0.2, false)
            gfx.fillCircleAtPoint(e.x, e.y, 4)
            -- Aiming sight tick when about to fire
            if e.fireTimer < 0.45 then
                drawDashedLine(e.x, e.y, e.x + math.cos(e.angle) * 26, e.y + math.sin(e.angle) * 26, 3, 3)
            end
        end
    end

    -- Enemy Bolts (bright high-contrast spinning diamonds)
    for _, b in ipairs(g.bolts) do
        gfx.fillRect(b.x - 4, b.y - 4, 8, 8)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(b.x - 2, b.y - 2, 4, 4)
        gfx.setColor(gfx.kColorBlack)
    end

    -- Launched Kinetic Slingshot Payloads
    for _, s in ipairs(g.shots) do
        -- Motion trail
        gfx.setLineWidth(s.tier >= 3 and 3 or 2)
        gfx.drawLine(s.x, s.y, s.x - s.vx * 0.045, s.y - s.vy * 0.045)
        gfx.fillCircleAtPoint(s.x, s.y, s.r)
        if s.tier >= 2 then
            gfx.setColor(gfx.kColorWhite)
            gfx.fillCircleAtPoint(s.x, s.y, math.max(2, s.r - 3))
            gfx.setColor(gfx.kColorBlack)
        end
        gfx.setLineWidth(1)
    end

    -- Player Tether, Grapple Tip & Tangent Launch Preview
    local _, tier = Bolo.getChargeInfo(g)
    gfx.setLineWidth(tier >= 2 and 2 or 1)
    gfx.drawLine(g.px, g.py, g.tipX, g.tipY)
    gfx.setLineWidth(1)

    if g.catching and not g.latched then
        -- Active magnetic catch ring
        gfx.setDitherPattern(0.5, gfx.image.kDitherTypeBayer4x4)
        gfx.drawCircleAtPoint(g.tipX, g.tipY, Bolo.CATCH_RADIUS)
        gfx.setColor(gfx.kColorBlack)
        gfx.drawCircleAtPoint(g.tipX, g.tipY, 6)
    elseif g.latched then
        -- Latched payload + crisp TANGENT LAUNCH LINE
        local vx, vy = Bolo.getTangentVector(g)
        local aimLen = 42 + tier * 20
        drawDashedLine(g.tipX, g.tipY, g.tipX + vx * aimLen, g.tipY + vy * aimLen, 5, 4)

        local pr = 6 + tier
        gfx.fillCircleAtPoint(g.tipX, g.tipY, pr)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(g.tipX, g.tipY, math.max(2, pr - 3))
        gfx.setColor(gfx.kColorBlack)
        if tier == 3 then
            gfx.drawCircleAtPoint(g.tipX, g.tipY, pr + 3)
        end
    else
        -- Idle grapple claw
        gfx.fillCircleAtPoint(g.tipX, g.tipY, 4)
    end

    -- Player Drone (blinks gently while invulnerable, solid if reduceFlashing)
    local showPlayer = true
    if g.invulnTimer > 0 and not g.reduceFlashing then
        showPlayer = (math.floor(g.time * 16) % 2 == 0)
    end
    if showPlayer then
        gfx.fillCircleAtPoint(g.px, g.py, Bolo.PLAYER_RADIUS)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(g.px, g.py, 4)
        gfx.setColor(gfx.kColorBlack)
        gfx.fillCircleAtPoint(g.px, g.py, 2)
    end

    -- Particles & Score Popups
    for _, p in ipairs(g.particles) do
        gfx.fillRect(p.x - 1, p.y - 1, p.size, p.size)
    end
    setFont(fontMono)
    for _, p in ipairs(g.popups) do
        gfx.drawText(p.text, math.floor(p.x - 16), math.floor(p.y))
    end

    -- Wave Banner
    if g.waveBannerTimer > 0 then
        local bw = 204
        local bx = Bolo.ARENA_CX - bw / 2
        local by = Bolo.ARENA_Y + 14
        gfx.fillRect(bx, by, bw, 22)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        drawCentered(g.waveBannerText, Bolo.ARENA_CX, by + 4, fontMono)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
    end

    gfx.clearClipRect()
    gfx.setDrawOffset(0, 0)

    -- Crisp Arena Frame & HUD
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(2)
    gfx.drawRect(Bolo.ARENA_X, Bolo.ARENA_Y, Bolo.ARENA_W, Bolo.ARENA_H)
    gfx.setLineWidth(1)
    drawHUD(g)

    -- Boss-kill crisp invert flash (strictly gated by reduceFlashing)
    if playdate and playdate.display and playdate.display.setInverted then
        playdate.display.setInverted((g.invertFlash > 0) and (not g.reduceFlashing))
    end
end

function Render.draw(g)
    if not gfx then return end
    if g.mode == "TITLE" then
        Render.drawTitle(g)
    elseif g.mode == "MANUAL" then
        Render.drawManual(g)
    elseif g.mode == "GAMEOVER" then
        Render.drawGameOver(g)
    else
        Render.drawPlaying(g)
    end
end

return Render
