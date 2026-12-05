-- Real 1-Bit Visual Cryptography (XOR), Rotational Moire & Barrier-Grid Renderer for INTERFERENCE

Optical = {
    fontMono = nil,
    fontBody = nil,
    fontBodyBold = nil,
    fontLarge = nil,
    plateA = nil,
    plateB = nil,
    bakedKey = nil,
}

local PLATE_W = 220
local PLATE_H = 188
local VIEW_X = 8
local VIEW_Y = 24

local function getGfx()
    return playdate.graphics
end

function Optical.initFonts()
    local gfx = getGfx()
    if gfx.font and gfx.font.new then
        Optical.fontMono = gfx.font.new("fonts/Roobert-9-Mono-Condensed")
        Optical.fontBody = gfx.font.new("fonts/Roobert-11-Medium")
        Optical.fontBodyBold = gfx.font.new("fonts/Roobert-11-Bold")
        Optical.fontLarge = gfx.font.new("fonts/Roobert-20-Medium")
    end
    if Optical.fontMono and gfx.setFont then
        gfx.setFont(Optical.fontMono)
    end
end

local function useMono()
    local gfx = getGfx()
    if Optical.fontMono and gfx.setFont then gfx.setFont(Optical.fontMono) end
end
local function useBody()
    local gfx = getGfx()
    local f = Optical.fontBody or Optical.fontMono
    if f and gfx.setFont then gfx.setFont(f) end
end
local function useBodyBold()
    local gfx = getGfx()
    local f = Optical.fontBodyBold or Optical.fontMono
    if f and gfx.setFont then gfx.setFont(f) end
end
local function useLarge()
    local gfx = getGfx()
    local f = Optical.fontLarge or Optical.fontBodyBold or Optical.fontMono
    if f and gfx.setFont then gfx.setFont(f) end
end

local function drawPanel(x, y, w, h)
    local gfx = getGfx()
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(x, y, w, h)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRect(x, y, w, h)
    gfx.drawRect(x + 2, y + 2, w - 4, h - 4)
end

local function drawHeader(x, y, w, h, text)
    local gfx = getGfx()
    useMono()
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(x, y, w, h)
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    gfx.drawTextAligned(text, x + w * 0.5, y + math.floor((h - 14) * 0.5) + 1, kTextAlignment.center)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)
end

-- Draw the crisp secret clue (symbol glyph + bold secret text) onto the currently pushed mask image
local function drawSecretMask(ly)
    local gfx = getGfx()
    gfx.setColor(gfx.kColorBlack)

    -- Thick optical border frame around revealed clue
    gfx.setLineWidth(4)
    gfx.drawRect(14, 14, PLATE_W - 28, PLATE_H - 28)
    gfx.setLineWidth(1)

    -- Draw symbol glyph from Cases.GLYPHS
    local rows = ly.glyph and Cases.GLYPHS[ly.glyph]
    if rows then
        local cell = 7
        local cols = #rows[1]
        local gw = cols * cell
        local ox = math.floor((PLATE_W - gw) * 0.5)
        local oy = 28
        for r = 1, #rows do
            local rowStr = rows[r]
            for c = 1, cols do
                if rowStr:sub(c, c) == "#" then
                    gfx.fillRect(ox + (c - 1) * cell, oy + (r - 1) * cell, cell, cell)
                end
            end
        end
    end

    -- Bold large revealed text clue at bottom of optical plate!
    useLarge()
    gfx.drawTextAligned(ly.clueText, PLATE_W * 0.5, PLATE_H - 54, kTextAlignment.center)
    useMono()
end

-- Pre-bake TRUE 1-bit Visual Cryptography / Moire / Barrier-Grid share images for the current layer!
function Optical.ensurePlatesBaked(st, reduceFlash)
    local gfx = getGfx()
    if not gfx.image or not gfx.image.new then return end

    local key = string.format("%d_%d_%s", st.caseIdx, st.layerIdx, reduceFlash and "rf" or "std")
    if Optical.bakedKey == key and Optical.plateA and Optical.plateB then return end

    local ly = st.def.layers[st.layerIdx]
    local secret = gfx.image.new(PLATE_W, PLATE_H, gfx.kColorWhite)
    gfx.pushContext(secret)
    drawSecretMask(ly)
    gfx.popContext()

    local plateA = gfx.image.new(PLATE_W, PLATE_H, gfx.kColorWhite)
    local plateB = gfx.image.new(PLATE_W, PLATE_H, gfx.kColorWhite)

    -- Deterministic PRNG for noise share
    local seed = st.caseIdx * 1009 + st.layerIdx * 317
    local function nextBit()
        seed = (seed * 48271) % 2147483647
        return (seed % 2) == 0
    end

    if ly.mode == "XOR" then
        -- True Naor-Shamir style 1-bit visual crypto using 4x4 (or 6x6 in Reduce Flashing) macro-cells!
        local cell = reduceFlash and 6 or 4
        gfx.pushContext(plateA)
        gfx.setColor(gfx.kColorBlack)
        for y = 0, PLATE_H - 1, cell do
            for x = 0, PLATE_W - 1, cell do
                if nextBit() then
                    gfx.fillRect(x, y, cell, cell)
                end
            end
        end
        gfx.popContext()

        -- Plate B = Plate A XOR Secret! When aligned with kDrawModeXOR, PlateA XOR PlateB == Secret!
        gfx.pushContext(plateB)
        plateA:draw(0, 0)
        gfx.setImageDrawMode(gfx.kDrawModeXOR)
        secret:draw(0, 0)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
        gfx.popContext()

    elseif ly.mode == "MOIRE" then
        -- Physical parallel interference grating (rotating Plate B creates real sweeping moire fringes!)
        local step = reduceFlash and 8 or 6
        local thick = reduceFlash and 4 or 3
        gfx.pushContext(plateA)
        gfx.setColor(gfx.kColorBlack)
        for x = -PLATE_H, PLATE_W + PLATE_H, step do
            gfx.fillRect(x, 0, thick, PLATE_H)
        end
        gfx.popContext()

        gfx.pushContext(plateB)
        plateA:draw(0, 0)
        gfx.setImageDrawMode(gfx.kDrawModeXOR)
        secret:draw(0, 0)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
        gfx.popContext()

    else
        -- Mode "SLIT": Barrier-Grid interlaced optical grating
        local step = reduceFlash and 8 or 6
        gfx.pushContext(plateA)
        gfx.setColor(gfx.kColorBlack)
        for y = 0, PLATE_H - 1, step do
            gfx.fillRect(0, y, PLATE_W, step // 2)
        end
        gfx.popContext()

        gfx.pushContext(plateB)
        plateA:draw(0, 0)
        gfx.setImageDrawMode(gfx.kDrawModeXOR)
        secret:draw(0, 0)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
        gfx.popContext()
    end

    Optical.plateA = plateA
    Optical.plateB = plateB
    Optical.bakedKey = key
end

-- Render Active Optical Decoding Bench
function Optical.drawBench(st, reduceFlash, btnRotateMode)
    local gfx = getGfx()
    local ly = st.def.layers[st.layerIdx]
    Optical.ensurePlatesBaked(st, reduceFlash)

    -- 1. Left Panel: Optical Lightbox Stage (x = 4..234, y = 4..216)
    drawPanel(4, 4, 230, 212)
    drawHeader(7, 7, 224, 16, ly.name)

    -- Clip strictly to optical lightbox aperture
    gfx.setClipRect(VIEW_X, VIEW_Y, PLATE_W, PLATE_H)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(VIEW_X, VIEW_Y, PLATE_W, PLATE_H)

    if Optical.plateA and Optical.plateB then
        -- Draw Fixed Base Plate A
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
        Optical.plateA:draw(VIEW_X, VIEW_Y)

        -- Draw Movable Transparency Plate B with TRUE 1-BIT XOR INTERFERENCE!
        local rawDx = st.plateX - ly.targetX
        local rawDy = st.plateY - ly.targetY
        local dAng = ly.needsAngle and Game.angleDiff(ly.targetAngle, st.plateAngle) or 0
        local dx = math.floor(rawDx + 0.5)
        local dy = math.floor(rawDy + 0.5)

        -- Sub-pixel optical deadband only (<= 1.1 px & <= 1.1 deg) so static & fringes dissolve organically!
        if math.abs(rawDx) <= 1.1 and math.abs(rawDy) <= 1.1 and math.abs(dAng) <= 1.1 then
            dx, dy, dAng = 0, 0, 0
        elseif reduceFlash then
            dx = math.floor(dx * 0.5) * 2
            dy = math.floor(dy * 0.5) * 2
        end

        gfx.setImageDrawMode(gfx.kDrawModeXOR)
        if math.abs(dAng) < 0.8 then
            Optical.plateB:draw(VIEW_X + dx, VIEW_Y + dy)
        else
            Optical.plateB:drawRotated(VIEW_X + PLATE_W * 0.5 + dx, VIEW_Y + PLATE_H * 0.5 + dy, dAng)
        end
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
    end

    -- Subtle optical registration crosshairs in corners
    gfx.setColor(gfx.kColorBlack)
    if st.inLockZone then
        gfx.setLineWidth(3)
        gfx.drawRect(VIEW_X + 2, VIEW_Y + 2, PLATE_W - 4, PLATE_H - 4)
        gfx.setLineWidth(1)
    end

    gfx.clearClipRect()

    -- 2. Right Panel: Brass Optical Vernier & Case Readout (x = 238..396, w = 158)
    local rx = 238
    local rw = 158
    drawPanel(rx, 4, rw, 212)
    drawHeader(rx + 3, 7, rw - 6, 16, "CASE " .. st.def.roman .. " OPTICS")

    useMono()
    -- Mode & Layer Progress
    local modeLabel = (ly.mode == "XOR") and "CRYPTO XOR" or ((ly.mode == "MOIRE") and "MOIRE LENS" or "SLIT GRID")
    gfx.drawTextAligned(string.format("PLATE %d/%d", st.layerIdx, #st.def.layers), rx + rw * 0.5, 27, kTextAlignment.center)
    gfx.drawTextAligned(modeLabel, rx + rw * 0.5, 42, kTextAlignment.center)
    gfx.drawLine(rx + 8, 58, rx + rw - 8, 58)

    -- Live Micrometer Coordinates (X, Y, ANG)
    gfx.drawText(string.format("X:%+03d  Y:%+03d", math.floor(st.plateX), math.floor(st.plateY)), rx + 10, 64)
    if ly.needsAngle then
        local angTag = btnRotateMode and "ROT:" or "ANG:"
        gfx.drawText(string.format("%s %03d DEG", angTag, math.floor(st.plateAngle + 0.5) % 360), rx + 10, 81)
    else
        gfx.drawText("ANG: LOCKED", rx + 10, 81)
    end

    -- Live Optical Resonance / Focus Gauge
    local pct = math.floor(st.resonance * 100)
    gfx.drawText("FOCUS", rx + 10, 102)
    gfx.drawTextAligned(pct .. "%", rx + rw - 10, 102, kTextAlignment.right)
    gfx.drawRect(rx + 10, 118, rw - 20, 11)
    local fillW = math.floor((rw - 24) * st.resonance)
    if fillW > 0 then
        gfx.fillRect(rx + 12, 120, fillW, 7)
    end

    -- Clamped Clues Log
    gfx.drawLine(rx + 8, 136, rx + rw - 8, 136)
    if #st.clampedClues > 0 then
        gfx.drawTextAligned("CLUE: " .. st.clampedClues[#st.clampedClues], rx + rw * 0.5, 141, kTextAlignment.center)
    else
        local hint = btnRotateMode and "[A]:SLIDE/ROT" or (ly.needsAngle and "D-PAD + CRANK" or "D-PAD TO SLIDE")
        gfx.drawTextAligned(hint, rx + rw * 0.5, 141, kTextAlignment.center)
    end

    -- Clamp / Lock Action Box
    if st.inLockZone then
        gfx.fillRect(rx + 8, 162, rw - 16, 44)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        gfx.drawTextAligned("FOCUS LOCKED!", rx + rw * 0.5, 168, kTextAlignment.center)
        gfx.drawTextAligned("PRESS [B]: CLAMP", rx + rw * 0.5, 186, kTextAlignment.center)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
    else
        gfx.drawRect(rx + 8, 162, rw - 16, 44)
        gfx.drawTextAligned("ALIGN STATIC", rx + rw * 0.5, 168, kTextAlignment.center)
        gfx.drawTextAligned("PRESS [B]: CLAMP", rx + rw * 0.5, 186, kTextAlignment.center)
    end

    -- Bottom Status Bar
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 220, 400, 20)
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    local barTxt = (st.statusTimer > 0 and st.statusMsg ~= "") and st.statusMsg or "SLIDE & CRANK UNTIL HIDDEN CLUE SNAPS CLEAR"
    gfx.drawTextAligned(barTxt, 200, 224, kTextAlignment.center)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)
end

-- Case Verdict Modal (Choose deduction based on decoded 1-bit clues!)
function Optical.drawVerdict(st, cursorIdx, wrongFlash)
    local gfx = getGfx()
    drawPanel(10, 8, 380, 224)

    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(13, 11, 374, 24)
    useBodyBold()
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    gfx.drawTextAligned("CASE " .. st.def.roman .. " - FILE VERDICT", 200, 14, kTextAlignment.center)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)

    -- Show all decoded clues clearly!
    useMono()
    local clueSummary = "CLUES: " .. table.concat(st.clampedClues, "  |  ")
    gfx.drawTextAligned(clueSummary, 200, 41, kTextAlignment.center)
    gfx.drawLine(20, 57, 380, 57)

    useBodyBold()
    gfx.drawTextAligned(st.def.question, 200, 62, kTextAlignment.center)

    for i, ch in ipairs(st.def.choices) do
        local ry = 92 + (i - 1) * 35
        if i == cursorIdx then
            gfx.fillRect(28, ry, 344, 30)
            gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
            gfx.drawTextAligned("> " .. ch .. " <", 200, ry + 5, kTextAlignment.center)
            gfx.setImageDrawMode(gfx.kDrawModeCopy)
        else
            gfx.drawRect(28, ry, 344, 30)
            gfx.drawTextAligned(ch, 200, ry + 5, kTextAlignment.center)
        end
    end

    useMono()
    local foot = wrongFlash and "INCORRECT - CHECK YOUR CLUES!" or "UP/DN: SELECT    [A]: SUBMIT VERDICT"
    gfx.drawTextAligned(foot, 200, 207, kTextAlignment.center)
end

-- Animated 1-Bit Moire Title Screen
function Optical.drawTitle(animTime, solvedCount)
    local gfx = getGfx()
    gfx.clear(gfx.kColorWhite)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(2)
    gfx.drawRect(4, 4, 392, 232)
    gfx.setLineWidth(1)

    -- Live concentric moire rings interference art!
    local ox = math.floor(math.sin(animTime * 1.1) * 26)
    local oy = math.floor(math.cos(animTime * 0.8) * 14)
    gfx.setClipRect(6, 6, 388, 228)
    for r = 16, 176, 10 do
        gfx.drawCircleAtPoint(120, 118, r)
        gfx.drawCircleAtPoint(280 + ox, 118 + oy, r)
    end
    gfx.clearClipRect()

    -- Crisp Title Plaque
    drawPanel(54, 24, 292, 72)
    useLarge()
    gfx.drawTextAligned("INTERFERENCE", 200, 34, kTextAlignment.center)
    useMono()
    gfx.drawTextAligned("1-BIT OPTICAL CRYPTOGRAPHY", 200, 72, kTextAlignment.center)

    -- Action Box
    drawPanel(50, 146, 300, 78)
    useBodyBold()
    gfx.drawTextAligned("[A] DOSSIERS & DAILY", 200, 155, kTextAlignment.center)
    useBody()
    gfx.drawTextAligned("[B] OPTICS MANUAL", 200, 179, kTextAlignment.center)
    useMono()
    gfx.drawTextAligned(string.format("CASES CLOSED: %d / %d", solvedCount or 0, #Cases.DATA), 200, 204, kTextAlignment.center)
end

-- Multi-Line Investigation Dossier Cabinet (3 Lines x 5 Cases + 4th DAILY INTERCEPT Tab!)
function Optical.drawDossier(lineIdx, slotIdx, solvedMap, dailyCase, dailyStats)
    local gfx = getGfx()
    gfx.clear(gfx.kColorWhite)
    drawPanel(4, 4, 392, 232)

    -- 4 Tabs across top (3 Investigation Lines + Daily Intercept!)
    local tabW = 92
    for i = 1, 4 do
        local tx = 10 + (i - 1) * (tabW + 4)
        local lbl
        if i <= 3 then
            local shortNames = { "A:HRBR", "B:MOLE", "C:ASTR" }
            lbl = string.format("%s %d/5", shortNames[i], Cases.countSolvedInLine(i, solvedMap))
        else
            local solvedToday = dailyStats and dailyCase and (dailyStats.lastDailyDate == dailyCase.dateStr)
            lbl = solvedToday and "DAILY [X]" or "DAILY [!]"
        end
        useMono()
        if i == lineIdx then
            gfx.setColor(gfx.kColorBlack)
            gfx.fillRect(tx, 8, tabW, 20)
            gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
            gfx.drawTextAligned(lbl, tx + tabW * 0.5, 11, kTextAlignment.center)
            gfx.setImageDrawMode(gfx.kDrawModeCopy)
        else
            gfx.setColor(gfx.kColorBlack)
            gfx.drawRect(tx, 8, tabW, 20)
            gfx.drawTextAligned(lbl, tx + tabW * 0.5, 11, kTextAlignment.center)
        end
    end

    if lineIdx == 4 then
        -- DAILY INTERCEPT DISPATCH PANEL
        local dc = dailyCase or Cases.buildDailyCase()
        local solvedToday = dailyStats and (dailyStats.lastDailyDate == dc.dateStr)
        local totalDailies = (dailyStats and dailyStats.dailySolvedCount) or 0

        useBodyBold()
        gfx.drawTextAligned("DAILY INTERCEPT: " .. dc.dateStr, 200, 34, kTextAlignment.center)
        useMono()
        gfx.drawTextAligned("Shared procedural 3-plate optical cipher", 200, 54, kTextAlignment.center)
        gfx.drawLine(12, 70, 388, 70)

        gfx.drawRect(22, 80, 356, 76)
        useMono()
        gfx.drawText("DATE CODE:   " .. dc.dateStr, 36, 88)
        gfx.drawText("PLATES:      3 (XOR + MOIRE + SLIT)", 36, 105)
        gfx.drawText("STATUS:      " .. (solvedToday and "SOLVED TODAY!" or "UNSOLVED - ACTIVE"), 36, 122)
        gfx.drawText("DAILIES WON: " .. tostring(totalDailies), 36, 139)

        -- Big highlighted launch bar
        gfx.fillRect(22, 168, 356, 30)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        useBodyBold()
        local act = solvedToday and "[A] REPLAY DAILY INTERCEPT" or "[A] DECODE DAILY INTERCEPT"
        gfx.drawTextAligned(act, 200, 174, kTextAlignment.center)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
    else
        -- Active Investigation Line Header & Subtitle
        local line = Cases.getLine(lineIdx)
        useBodyBold()
        gfx.drawTextAligned("LINE " .. line.id .. ": " .. line.name, 200, 32, kTextAlignment.center)
        useMono()
        gfx.drawTextAligned(line.subtitle, 200, 52, kTextAlignment.center)
        gfx.drawLine(12, 68, 388, 68)

        -- 5 Case Rows for this Investigation Line (y = 73..203)
        for s = 1, #line.caseIndices do
            local cIdx = line.caseIndices[s]
            local def = Cases.DATA[cIdx]
            local ry = 73 + (s - 1) * 26
            local solved = solvedMap and solvedMap[def.id]
            local unlocked = Cases.isCaseUnlocked(def, solvedMap)
            local selected = (s == slotIdx)

            local statusTag = solved and "SOLVED" or (unlocked and (#def.layers .. " PLATES") or "LOCKED")
            local badge = solved and "[X]" or (unlocked and "[ ]" or "[-]")
            local leftTxt = string.format("%s %s  %s", badge, def.id, def.title)

            useMono()
            if selected then
                gfx.setColor(gfx.kColorBlack)
                gfx.fillRect(12, ry, 376, 22)
                gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
                gfx.drawText(leftTxt, 18, ry + 4)
                gfx.drawTextAligned(statusTag, 382, ry + 4, kTextAlignment.right)
                gfx.setImageDrawMode(gfx.kDrawModeCopy)
            else
                gfx.setColor(gfx.kColorBlack)
                gfx.drawRect(12, ry, 376, 22)
                gfx.drawText(leftTxt, 18, ry + 4)
                gfx.drawTextAligned(statusTag, 382, ry + 4, kTextAlignment.right)
            end
        end
    end

    -- Footer Bar
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(8, 211, 384, 21)
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    useMono()
    gfx.drawTextAligned("L/R: TAB  UP/DN: CASE  [A]: OPEN  [B]: BACK", 200, 215, kTextAlignment.center)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)
end

-- Scrollable Large-Type Optics Manual (Roobert-11 Bold/Medium)
local MANUAL_LINES = {
    { kind = "head", text = "OPTICAL CRYPTOGRAPHY" },
    { kind = "body", text = "Each microfilm plate hides a" },
    { kind = "body", text = "secret clue inside real 1-bit" },
    { kind = "body", text = "visual crypto or moire noise." },
    { kind = "gap" },

    { kind = "head", text = "HOW TO DECODE" },
    { kind = "body", text = "Slide the top plate with D-Pad." },
    { kind = "body", text = "Rotate the lens with the Crank." },
    { kind = "body", text = "Watch the static collapse into" },
    { kind = "body", text = "a crisp symbol & code word!" },
    { kind = "gap" },

    { kind = "head", text = "CLAMP & VERDICT" },
    { kind = "body", text = "When FOCUS locks, press [B] to" },
    { kind = "body", text = "clamp the plate into your file." },
    { kind = "body", text = "After all plates lock, use the" },
    { kind = "body", text = "decoded clues to file a verdict." },
    { kind = "gap" },

    { kind = "head", text = "LINES & DAILY INTERCEPT" },
    { kind = "body", text = "Pick any of 3 Investigation Lines" },
    { kind = "body", text = "in the Case Cabinet, or open the" },
    { kind = "body", text = "DAILY tab for a fresh 3-plate" },
    { kind = "body", text = "shared cipher every calendar day." },
    { kind = "gap" },

    { kind = "head", text = "ACCESSIBILITY" },
    { kind = "body", text = "Menu -> Input: Buttons lets [A]" },
    { kind = "body", text = "toggle D-Pad between Slide and" },
    { kind = "body", text = "Rotate (zero crank required)." },
}

function Optical.getManualMaxScroll()
    local h = 6
    for _, l in ipairs(MANUAL_LINES) do
        h = h + ((l.kind == "head") and 22 or ((l.kind == "gap") and 10 or 20))
    end
    return math.max(0, h - 168)
end

function Optical.drawManual(scrollY)
    local gfx = getGfx()
    local maxS = Optical.getManualMaxScroll()
    local sy = Game.clamp(scrollY or 0, 0, maxS)

    drawPanel(6, 4, 388, 232)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(9, 7, 382, 24)
    useBodyBold()
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    gfx.drawTextAligned("OPTICS MANUAL", 200, 10, kTextAlignment.center)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)

    gfx.setClipRect(14, 33, 354, 168)
    local cy = 37 - math.floor(sy)
    for _, l in ipairs(MANUAL_LINES) do
        if l.kind == "head" then
            useBodyBold()
            gfx.drawText(l.text, 18, cy)
            gfx.drawLine(18, cy + 18, 356, cy + 18)
            cy = cy + 22
        elseif l.kind == "gap" then
            cy = cy + 10
        else
            useBody()
            gfx.drawText(l.text, 18, cy)
            cy = cy + 20
        end
    end
    gfx.clearClipRect()

    -- Scrollbar
    gfx.drawRect(374, 35, 9, 164)
    if maxS > 0 then
        local th = math.max(22, math.floor((168 / (maxS + 168)) * 160))
        local ty = 37 + math.floor((sy / maxS) * (160 - th))
        gfx.fillRect(376, ty, 5, th)
    end

    gfx.drawLine(14, 204, 386, 204)
    useMono()
    gfx.drawTextAligned("UP/DN OR CRANK: SCROLL   [A]/[B]: CLOSE", 200, 212, kTextAlignment.center)
end

function Optical.drawCaseClosed(st, nextCaseIdx, allSolved)
    local gfx = getGfx()
    drawPanel(12, 12, 376, 216)

    local banner
    local lineLabel
    if st.def.isDaily then
        banner = "DAILY INTERCEPT CLOSED"
        lineLabel = "DAILY CIPHER: " .. (st.def.dateStr or "")
    else
        local line = Cases.getLine(st.def.lineIdx)
        lineLabel = "INVESTIGATION LINE: " .. line.name
        banner = "CASE " .. st.def.id .. " CLOSED"
        if allSolved then
            banner = "ALL 15 CASES SOLVED"
        elseif not nextCaseIdx then
            banner = line.name .. " DONE"
        end
    end

    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(15, 15, 370, 36)
    useLarge()
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    gfx.drawTextAligned(banner, 200, 20, kTextAlignment.center)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)

    useBodyBold()
    local subTitle = st.def.isDaily and st.def.title or (st.def.id .. " - " .. st.def.title)
    gfx.drawTextAligned(subTitle, 200, 62, kTextAlignment.center)
    gfx.drawLine(24, 86, 376, 86)

    useMono()
    gfx.drawTextAligned("DECODED: " .. table.concat(st.clampedClues, " / "), 200, 99, kTextAlignment.center)
    useBody()
    gfx.drawTextAligned(string.format("TIME: %.1f SEC   ERRORS: %d", st.time, st.wrongGuesses), 200, 124, kTextAlignment.center)
    useMono()
    gfx.drawTextAligned(lineLabel, 200, 152, kTextAlignment.center)

    gfx.drawLine(24, 174, 376, 174)
    useBodyBold()
    local nextTxt = nextCaseIdx and "[A] NEXT CASE   [B] DOSSIERS" or "[A] CASE CABINET   [B] TITLE"
    gfx.drawTextAligned(nextTxt, 200, 188, kTextAlignment.center)
    useMono()
end

return Optical
