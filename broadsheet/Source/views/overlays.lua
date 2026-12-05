-- Overlays: Title Screen, Printer's Manual, Morning Edition Tally & Upgrade Shop, Victory / Raided

OverlayView = {}

-- 1. Animated 1-Bit Letterpress Title Screen
function OverlayView.drawTitle(animTime, bestReaders, wins, endlessSelected, bestEndless)
    local gfx = playdate.graphics
    gfx.clear(gfx.kColorWhite)

    -- Broadsheet newspaper border
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(2)
    gfx.drawRect(4, 4, 392, 232)
    gfx.setLineWidth(1)
    gfx.drawRect(8, 8, 384, 224)

    -- Ornate Vintage Broadsheet Masthead
    UIGfx.useTitle()
    gfx.drawTextAligned("BROADSHEET", 200, 18, kTextAlignment.center)
    UIGfx.useMono()
    gfx.drawLine(18, 42, 382, 42)
    gfx.drawTextAligned("THE VELVET MOTH  -  CLANDESTINE PRESS", 200, 46, kTextAlignment.center)
    gfx.drawLine(18, 63, 382, 63)

    -- Left column: Velvet Moth woodcut engraving + live rolling ink bar!
    gfx.drawRect(22, 72, 114, 78)
    UIGfx.drawWoodcutArt("moth", 24, 76, 110, 70)
    -- Animated mini roller sweeping across woodcut
    local rx = 24 + math.floor(((math.sin(animTime * 1.4) + 1) * 0.5) * 102)
    gfx.fillRect(rx, 70, 6, 82)

    -- Right column: Vintage Front-Page Blurb
    UIGfx.useMono()
    gfx.drawText("EXTRA! EXTRA!", 150, 76)
    gfx.drawLine(150, 92, 376, 92)
    gfx.drawText("TYPESET ILLICIT LEADS.", 150, 98)
    gfx.drawText("CRANK STEADY CRISP INK.", 150, 114)
    gfx.drawText("DODGE THE CENSOR'S RAID.", 150, 130)

    -- Bottom Action Box (with Campaign vs Endless Edition selector!)
    UIGfx.drawPanel(28, 156, 344, 68)
    UIGfx.useMono()
    local modeStr = endlessSelected and "< ENDLESS EDITION >" or "< CAMPAIGN (5 NIGHTS) >"
    gfx.drawTextAligned("[A] PRINT: " .. modeStr, 200, 164, kTextAlignment.center)
    gfx.drawTextAligned("L/R: MODE   |   [B] MANUAL", 200, 182, kTextAlignment.center)
    if (bestReaders or 0) > 0 or (bestEndless or 0) > 0 then
        local eStr = ((bestEndless or 0) > 0) and (" | ENDLESS:N" .. bestEndless) or (" | WINS:" .. (wins or 0))
        gfx.drawTextAligned(string.format("BEST:%d RDR%s", bestReaders or 0, eStr), 200, 202, kTextAlignment.center)
    else
        gfx.drawTextAligned("5 NIGHTS + ENDLESS EDITION", 200, 202, kTextAlignment.center)
    end
end

-- 2. Printer's Manual (1-Page Quick Reference, <= 44 chars/line)
function OverlayView.drawGuide()
    local gfx = playdate.graphics
    UIGfx.useMono()
    UIGfx.drawPanel(10, 6, 380, 228)
    UIGfx.drawHeader(13, 9, 374, 18, "PRINTER'S MANUAL")

    local y = 33
    gfx.drawText("1. TYPESET CHASE (4x4 GRID):", 20, y); y = y + 16
    gfx.drawText("  D-Pad moves. Crank or [B] cycles tray.", 20, y); y = y + 15
    gfx.drawText("  [A] stamps block. [B] pulls placed.", 20, y); y = y + 15
    gfx.drawText("  WOODCUT+TRUTH=+25  DECOY+TRUTH=-2 HEAT", 20, y); y = y + 15
    gfx.drawText("  CRYPTO ON EDGE=+20  BANNED TAG=2x RDR!", 20, y); y = y + 20

    gfx.drawText("2. PRESS RUN (CRANK OR [A]):", 20, y); y = y + 16
    gfx.drawText("  Crank in CRISP band (or hold [A]!).", 20, y); y = y + 15
    gfx.drawText("  Too slow = BLOT. Too fast = SKIP.", 20, y); y = y + 20

    gfx.drawText("3. INSPECTOR KNOCKS:", 20, y); y = y + 16
    gfx.drawText("  Reverse-crank, Dock, or press [B]!", 20, y)

    gfx.drawLine(20, 206, 380, 206)
    gfx.drawTextAligned("PRESS [A] OR [B] TO CLOSE", 200, 212, kTextAlignment.center)
end

-- 3. Phase 3: Morning Edition Tally & Press-Room Upgrade Shop
function OverlayView.drawShop(run, cursorIdx)
    local gfx = playdate.graphics
    local rep = run.lastReport
    if not rep then return end

    UIGfx.useMono()
    UIGfx.drawPanel(8, 6, 384, 228)
    UIGfx.drawHeader(11, 9, 378, 18, "EDITION " .. run.night.roman .. " PUBLISHED! GRADE: " .. rep.grade)

    -- Top Edition Tally (2 clean columns)
    gfx.drawText(string.format("READERS: %d / %d", rep.finalReaders, rep.quota), 20, 32)
    gfx.drawTextAligned(string.format("PRINT: x%.2f", rep.qualityMult), 380, 32, kTextAlignment.right)

    gfx.drawText(string.format("COINS: %d (+%d)", run.coins, rep.coinsEarned), 20, 49)
    gfx.drawTextAligned(string.format("SUSP: %d%% (+%d)", run.suspicion, rep.suspGain), 380, 49, kTextAlignment.right)

    gfx.drawLine(18, 68, 382, 68)
    gfx.drawTextAligned("CELLAR SHOP  (UP/DN: SELECT  A: BUY)", 200, 72, kTextAlignment.center)

    -- Shop Upgrade Rows (up to 3)
    if #run.shopItems == 0 then
        gfx.drawTextAligned("ALL PRESS UPGRADES INSTALLED!", 200, 126, kTextAlignment.center)
    else
        for i, item in ipairs(run.shopItems) do
            local ry = 90 + (i - 1) * 36
            local canAfford = run.coins >= item.cost
            if i == cursorIdx then
                gfx.fillRect(18, ry, 364, 32)
                gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
                gfx.drawText("> " .. item.name, 26, ry + 2)
                gfx.drawTextAligned(item.cost .. "c", 374, ry + 2, kTextAlignment.right)
                gfx.drawText("  " .. item.desc, 26, ry + 16)
                gfx.setImageDrawMode(gfx.kDrawModeCopy)
            else
                gfx.drawRect(18, ry, 364, 32)
                gfx.drawText("  " .. item.name, 26, ry + 2)
                gfx.drawTextAligned((canAfford and "" or "LOW ") .. item.cost .. "c", 374, ry + 2, kTextAlignment.right)
                gfx.drawText("  " .. item.desc, 26, ry + 16)
            end
        end
    end

    -- Bottom Proceed Prompt
    gfx.drawLine(18, 202, 382, 202)
    local nextNight = Catalog.getNight(run.nightIdx + 1)
    local nextTxt = "[B] BEGIN NIGHT " .. nextNight.roman .. ": " .. nextNight.title
    gfx.drawTextAligned(nextTxt, 200, 209, kTextAlignment.center)
end

-- 4. Victory / Raided / Quota Missed End Screen
function OverlayView.drawEndScreen(run, isVictory, bestReaders, bestEndless)
    local gfx = playdate.graphics
    UIGfx.useMono()
    UIGfx.drawPanel(16, 12, 368, 216)

    local hdr = isVictory and "THE DAWN SPECIAL - CENSOR FALLS!" or (run.endlessMode and "ENDLESS EDITION HALTED!" or "PRESS SHUT DOWN!")
    UIGfx.drawHeader(19, 15, 362, 18, hdr)

    if isVictory then
        gfx.drawTextAligned("The city wakes to THE VELVET MOTH!", 200, 42, kTextAlignment.center)
    else
        gfx.drawTextAligned(run.gameOverReason or "SILENCED BY THE CENSOR", 200, 42, kTextAlignment.center)
    end

    gfx.drawLine(30, 62, 370, 62)

    local y = 70
    local function row(k, v)
        gfx.drawText(k, 36, y)
        gfx.drawTextAligned(tostring(v), 364, y, kTextAlignment.right)
        y = y + 19
    end

    local nightVal = run.endlessMode and ("NIGHT " .. run.nightIdx .. " (" .. run.night.roman .. ")") or (run.night.roman .. " / V")
    row("NIGHT REACHED:", nightVal)
    row("TOTAL READERS:", run.totalReaders)
    if run.endlessMode then
        row("BEST ENDLESS:", "NIGHT " .. math.max(run.nightIdx, bestEndless or 0))
    else
        row("BEST RUN:", math.max(run.totalReaders, bestReaders or 0))
    end
    row("FINAL SUSPICION:", run.suspicion .. "%")
    if run.lastReport then
        row("LAST EDITION:", run.lastReport.finalReaders .. " / " .. run.lastReport.quota .. " (GRD " .. run.lastReport.grade .. ")")
    end

    gfx.drawLine(30, 178, 370, 178)
    if isVictory then
        gfx.drawTextAligned("[A] ENDLESS EDITION   [B] TITLE", 200, 192, kTextAlignment.center)
    else
        gfx.drawTextAligned("[A] RETRY " .. run.night.roman .. "   [B] NEW RUN", 200, 192, kTextAlignment.center)
    end
end

return OverlayView
