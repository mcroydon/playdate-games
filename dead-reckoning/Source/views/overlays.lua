-- Overlays: Title Screen, Field Guide, Salvage Encounters, Port Refit, Victory & Lost at Sea

OverlayView = {}

-- 1. Animated 1-Bit Nautical Title Screen
function OverlayView.drawTitle(animTime, bestScore, voyagesWon, titleMode, dailyInfo, saveData)
    local gfx = playdate.graphics

    -- Crisp dark stormy sky backdrop in upper half, stippled fog horizon below
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 0, 400, 152)

    -- Rotating Lighthouse Beam sweeping from upper-right tower!
    local towerX, towerY = 342, 108
    local sweep = math.sin(animTime * 0.9) * 28 - 82
    local bx1, by1 = MathUtil.bearingToVec(sweep - 7)
    local bx2, by2 = MathUtil.bearingToVec(sweep + 7)
    gfx.setColor(gfx.kColorWhite)
    gfx.setDitherPattern(0.35, gfx.image.kDitherTypeBayer4x4)
    gfx.fillTriangle(
        towerX, towerY - 36,
        towerX + bx1 * 340, (towerY - 36) + by1 * 340,
        towerX + bx2 * 340, (towerY - 36) + by2 * 340
    )
    gfx.setColor(gfx.kColorWhite)

    -- Silhouette Lighthouse on rocky headland
    gfx.fillPolygon(towerX - 10, towerY + 26, towerX - 5, towerY - 32, towerX + 5, towerY - 32, towerX + 10, towerY + 26)
    gfx.fillRect(towerX - 8, towerY - 36, 16, 5)
    gfx.fillCircleAtPoint(towerX, towerY - 40, 5)

    -- Animated 1-bit rolling ocean below y=132
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(0, 146, 400, 94)
    gfx.setColor(gfx.kColorBlack)
    for layer = 0, 3 do
        local baseY = 136 + layer * 18
        local prevX, prevY
        for x = 0, 400, 10 do
            local y = baseY + math.sin(x * 0.035 + animTime * (1.8 + layer * 0.4) + layer) * (4 + layer)
            if prevX then
                gfx.setLineWidth(layer == 0 and 2 or 1)
                gfx.drawLine(prevX, prevY, x, y)
            end
            prevX, prevY = x, y
        end
    end
    gfx.setLineWidth(1)

    -- Spinning Brass Compass Emblem on Left
    UIGfx.drawCompassRose(58, 72, 34, MathUtil.wrapAngle(animTime * 18), false)

    -- Crisp Title Plaque
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(102, 24, 214, 60)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(102, 24, 214, 60)
    gfx.drawRect(105, 27, 208, 54)
    UIGfx.useTitleFont()
    gfx.drawTextAligned("DEAD RECKONING", 209, 36, kTextAlignment.center)
    UIGfx.useMonoFont()
    gfx.drawTextAligned("FOG-SEA SEXTANT VOYAGE", 209, 60, kTextAlignment.center)

    -- Bottom Action Card (with Campaign / Endless / Daily Mode Selector!)
    UIGfx.drawBrassPanel(26, 162, 348, 70, true)
    UIGfx.useMonoFont()
    local m = titleMode or "CAMPAIGN"
    local dInfo = dailyInfo or World.getDailyInfo()
    local modeLabel = "< VOYAGE (3 SECTORS) >"
    if m == "ENDLESS" then
        modeLabel = "< ENDLESS OPEN SEA >"
    elseif m == "DAILY" then
        modeLabel = "< DAILY: " .. dInfo.mod.name .. " >"
    end
    gfx.drawTextAligned("[A] SAIL: " .. modeLabel, 200, 170, kTextAlignment.center)
    gfx.drawTextAligned("L/R: MODE   |   [B] FIELD GUIDE", 200, 189, kTextAlignment.center)

    if m == "DAILY" then
        local db = (saveData and saveData.dailyBestDate == dInfo.dateStr) and (saveData.dailyBestScore or 0) or 0
        gfx.drawTextAligned(string.format("%s  |  DAILY BEST: %d", dInfo.dateStr, db), 200, 208, kTextAlignment.center)
    elseif m == "ENDLESS" then
        local bs = (saveData and saveData.bestEndlessSector) or 0
        local txt = (bs > 0) and string.format("BEST ENDLESS: SECTOR %d", bs) or "INFINITE FOG SECTORS & REFITS"
        gfx.drawTextAligned(txt, 200, 208, kTextAlignment.center)
    elseif (bestScore or 0) > 0 then
        gfx.drawTextAligned(
            string.format("BEST LOG: %d PTS | WINS: %d", bestScore, voyagesWon or 0),
            200, 208, kTextAlignment.center
        )
    else
        gfx.drawTextAligned("NO GPS. ONLY BRASS, CHALK & SOUND.", 200, 208, kTextAlignment.center)
    end
end

-- 2. Large-Type Scrollable Captain's Field Guide (Roobert-11 Medium/Bold; Up/Down + Crank scroll!)
local GUIDE_LINES = {
    { kind = "head", text = "STATIONS" },
    { kind = "body", text = "Left / Right switches between" },
    { kind = "body", text = "Sextant, Bridge & Hydrophone." },
    { kind = "gap" },

    { kind = "head", text = "THE BRIDGE & CHART" },
    { kind = "body", text = "Crank steers your brass helm." },
    { kind = "body", text = "Dock Crank locks your heading." },
    { kind = "body", text = "Up / Down sets steam speed." },
    { kind = "body", text = "[B] Foghorn echoes reefs, but" },
    { kind = "body", text = "    alerts deep Leviathans!" },
    { kind = "body", text = "[A] Flare lifts fog & scares" },
    { kind = "body", text = "    stalking Leviathans away." },
    { kind = "gap" },

    { kind = "head", text = "BRASS SEXTANT" },
    { kind = "body", text = "Ocean currents push you off" },
    { kind = "body", text = "course so your chart drifts." },
    { kind = "body", text = "Crank the star onto the sea," },
    { kind = "body", text = "level the bubble (Up/Dn or" },
    { kind = "body", text = "Tilt), then press [B] or Dock" },
    { kind = "body", text = "Crank to snap a true fix!" },
    { kind = "gap" },

    { kind = "head", text = "HYDROPHONE" },
    { kind = "body", text = "Silent 360 listening (0 coal," },
    { kind = "body", text = "0 noise). Sweep with Crank." },
    { kind = "body", text = "Press [B] to scribe a dashed" },
    { kind = "body", text = "bearing line onto your chart." },
    { kind = "gap" },

    { kind = "head", text = "ENDLESS & DAILY CHARTS" },
    { kind = "body", text = "Press Left/Right on Title to pick" },
    { kind = "body", text = "Campaign, Endless Open Sea (Sec 4+)," },
    { kind = "body", text = "or today's shared Daily Fog Chart." },
    { kind = "gap" },

    { kind = "head", text = "ACCESSIBILITY" },
    { kind = "body", text = "Open System Menu -> Input for" },
    { kind = "body", text = "Crank, Buttons (crank-free)," },
    { kind = "body", text = "or Tilt Horizon mode." },
}

local GUIDE_VIEW_Y = 33
local GUIDE_VIEW_H = 168

function OverlayView.getGuideMaxScroll()
    local totalH = 6
    for _, item in ipairs(GUIDE_LINES) do
        if item.kind == "head" then
            totalH = totalH + 22
        elseif item.kind == "gap" then
            totalH = totalH + 10
        else
            totalH = totalH + 20
        end
    end
    return math.max(0, totalH - GUIDE_VIEW_H)
end

function OverlayView.drawFieldGuide(scrollY)
    local gfx = playdate.graphics
    local maxScroll = OverlayView.getGuideMaxScroll()
    local sy = MathUtil.clamp(scrollY or 0, 0, maxScroll)

    UIGfx.drawBrassPanel(6, 4, 388, 232, true)

    -- Bold Large Header Bar
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(9, 7, 382, 24)
    UIGfx.useBodyBoldFont()
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    gfx.drawTextAligned("CAPTAIN'S MANUAL", 200, 10, kTextAlignment.center)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)

    -- Scrollable Content Viewport (clipped cleanly between header & footer!)
    gfx.setClipRect(14, GUIDE_VIEW_Y, 354, GUIDE_VIEW_H)
    local curY = GUIDE_VIEW_Y + 4 - math.floor(sy)

    for _, item in ipairs(GUIDE_LINES) do
        if item.kind == "head" then
            if curY > GUIDE_VIEW_Y - 26 and curY < GUIDE_VIEW_Y + GUIDE_VIEW_H + 4 then
                UIGfx.useBodyBoldFont()
                gfx.setColor(gfx.kColorBlack)
                gfx.drawText(item.text, 18, curY)
                gfx.drawLine(18, curY + 18, 356, curY + 18)
            end
            curY = curY + 22
        elseif item.kind == "gap" then
            curY = curY + 10
        else
            if curY > GUIDE_VIEW_Y - 24 and curY < GUIDE_VIEW_Y + GUIDE_VIEW_H + 4 then
                UIGfx.useBodyFont()
                gfx.setColor(gfx.kColorBlack)
                gfx.drawText(item.text, 18, curY)
            end
            curY = curY + 20
        end
    end
    gfx.clearClipRect()

    -- Crisp Brass Scrollbar on right inner edge (x = 374..383)
    local trackX = 374
    local trackY = GUIDE_VIEW_Y + 2
    local trackH = GUIDE_VIEW_H - 4
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(trackX, trackY, 9, trackH)
    if maxScroll > 0 then
        local contentH = maxScroll + GUIDE_VIEW_H
        local thumbH = math.max(22, math.floor((GUIDE_VIEW_H / contentH) * (trackH - 4)))
        local thumbY = trackY + 2 + math.floor((sy / maxScroll) * (trackH - 4 - thumbH))
        gfx.fillRect(trackX + 2, thumbY, 5, thumbH)
    else
        gfx.fillRect(trackX + 2, trackY + 2, 5, trackH - 4)
    end

    -- Fixed Footer Bar
    gfx.drawLine(14, 204, 386, 204)
    UIGfx.useMonoFont()
    gfx.drawTextAligned("UP/DN OR CRANK: SCROLL   [A]/[B]: CLOSE", 200, 212, kTextAlignment.center)
end

-- 3. Salvage Encounter Modal (Derelict Wreck / Bell-Buoy)
local ENCOUNTER_OPTIONS = {
    { label = "STRIP THE BOILER",   effect = "+32 Coal (Noisy)" },
    { label = "PATCH HULL TIMBER",  effect = "+30 Hull Integrity" },
    { label = "CRACK BRASS LOCKER", effect = "+1 Flare, +12 Coal, Beacon Brg" },
}

function OverlayView.drawEncounter(voyage, selectedIdx)
    local gfx = playdate.graphics
    local enc = voyage.activeEncounter
    if not enc then return end
    UIGfx.useMonoFont()

    -- Dither-dim background
    gfx.setDitherPattern(0.5, gfx.image.kDitherTypeBayer4x4)
    gfx.fillRect(0, 0, 400, 240)
    gfx.setColor(gfx.kColorBlack)

    UIGfx.drawBrassPanel(22, 16, 356, 208, true)
    UIGfx.drawHeaderBar(25, 19, 350, 18, "SALVAGE: " .. enc.wreck.title)

    gfx.drawTextAligned(enc.wreck.flavor, 200, 44, kTextAlignment.center)
    gfx.drawLine(34, 63, 366, 63)

    for i, opt in ipairs(ENCOUNTER_OPTIONS) do
        local ry = 71 + (i - 1) * 42
        if i == selectedIdx then
            gfx.fillRect(34, ry, 332, 36)
            gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
            gfx.drawText("> " .. opt.label, 42, ry + 3)
            gfx.drawText("  " .. opt.effect, 42, ry + 19)
            gfx.setImageDrawMode(gfx.kDrawModeCopy)
        else
            gfx.drawRect(34, ry, 332, 36)
            gfx.drawText("  " .. opt.label, 42, ry + 3)
            gfx.drawText("  " .. opt.effect, 42, ry + 19)
        end
    end

    gfx.drawTextAligned("UP/DN: CHOOSE   [A]: SALVAGE", 200, 202, kTextAlignment.center)
end

-- 4. Lighthouse Port Refit Screen (Between Sectors)
function OverlayView.drawPort(voyage, upgrades, selectedIdx)
    local gfx = playdate.graphics
    local nextCfg = World.getSectorConfig(voyage.sectorIndex + 1, nil)
    UIGfx.useMonoFont()

    UIGfx.drawBrassPanel(12, 8, 376, 224, true)
    UIGfx.drawHeaderBar(15, 11, 370, 18, "SAFE HARBOR: " .. voyage.sector.lighthouse.name)

    gfx.drawTextAligned("RESUPPLIED: +25 HULL, +35 COAL, +1 FLARE", 200, 35, kTextAlignment.center)
    if nextCfg then
        gfx.drawTextAligned("NEXT LEG: " .. nextCfg.name, 200, 51, kTextAlignment.center)
    end
    gfx.drawLine(24, 68, 376, 68)
    gfx.drawTextAligned("SELECT ONE BRASS INSTRUMENT REFIT:", 200, 73, kTextAlignment.center)

    for i, up in ipairs(upgrades) do
        local ry = 92 + (i - 1) * 38
        if i == selectedIdx then
            gfx.fillRect(24, ry, 352, 34)
            gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
            gfx.drawText("> " .. up.name, 32, ry + 2)
            gfx.drawText("  " .. up.desc, 32, ry + 17)
            gfx.setImageDrawMode(gfx.kDrawModeCopy)
        else
            gfx.drawRect(24, ry, 352, 34)
            gfx.drawText("  " .. up.name, 32, ry + 2)
            gfx.drawText("  " .. up.desc, 32, ry + 17)
        end
    end

    gfx.drawTextAligned("UP/DN: SELECT   [A]: FIT & DEPART", 200, 211, kTextAlignment.center)
end

-- 5. Big, High-Legibility Victory / Lost at Sea Captain's Log
function OverlayView.drawEndScreen(voyage, isVictory, bestScore)
    local gfx = playdate.graphics
    local score = World.computeScore(voyage)

    UIGfx.drawBrassPanel(8, 6, 384, 228, true)

    -- Giant 20pt Bold Display Header!
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(11, 9, 378, 36)
    UIGfx.useLargeFont()
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    local title = isVictory and (voyage.mode == "DAILY" and "DAILY CHART CLEARED" or "VOYAGE COMPLETE") or "LOST AT SEA"
    gfx.drawTextAligned(title, 200, 14, kTextAlignment.center)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)

    -- Bold Subtitle Cause / Epitaph
    UIGfx.useBodyBoldFont()
    local sub
    if isVictory and voyage.mode == "DAILY" and voyage.dailyInfo then
        sub = voyage.dailyInfo.dateStr .. " - " .. voyage.dailyInfo.mod.name
    elseif isVictory then
        sub = "The SS Albatross reached Outer Spire!"
    else
        sub = (voyage.gameOverReason == "BOILERS COLD — ADRIFT IN THE WHITEOUT" and "Boilers cold - adrift in the fog."
            or "Hull breached - claimed by the fog.")
    end
    gfx.drawTextAligned(sub, 200, 52, kTextAlignment.center)
    gfx.drawLine(20, 74, 380, 74)

    -- Large 2-Column Captain's Log Stats (Roobert-11 Bold/Medium)
    local leftK, leftV = 22, 188
    local rightK, rightV = 212, 378

    local function pairRow(y, k1, v1, k2, v2)
        UIGfx.useBodyBoldFont()
        gfx.drawText(k1, leftK, y)
        gfx.drawText(k2, rightK, y)
        UIGfx.useBodyFont()
        gfx.drawTextAligned(tostring(v1), leftV, y, kTextAlignment.right)
        gfx.drawTextAligned(tostring(v2), rightV, y, kTextAlignment.right)
    end

    local secStr = (voyage.mode == "ENDLESS") and ("SEC " .. voyage.sectorIndex)
        or ((voyage.mode == "DAILY") and "DAILY" or (voyage.sectorIndex .. "/" .. #World.SECTORS))
    pairRow(82,  "SECTOR", secStr,               "MILES",  string.format("%.1f", voyage.milesSailed))
    pairRow(108, "FIXES",  voyage.fixesTaken,    "WRECKS", voyage.wrecksSalvaged)
    pairRow(134, "SCORE",  score,                "BEST",   math.max(score, bestScore or 0))

    UIGfx.useBodyBoldFont()
    local seedTxt = (voyage.mode == "DAILY" and voyage.dailyInfo)
        and ("DAILY CHART: " .. voyage.dailyInfo.dateStr)
        or ("CHART SEED: #" .. tostring(voyage.seed))
    gfx.drawTextAligned(seedTxt, 200, 162, kTextAlignment.center)

    gfx.drawLine(20, 188, 380, 188)
    UIGfx.useBodyBoldFont()
    local foot = (isVictory and voyage.mode == "CAMPAIGN")
        and "[A] ENDLESS SEA   [B] TITLE"
        or "[A] NEW VOYAGE   [B] TITLE"
    gfx.drawTextAligned(foot, 200, 198, kTextAlignment.center)
    UIGfx.useMonoFont()
end

return OverlayView
