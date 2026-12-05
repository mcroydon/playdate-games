-- 15 Handcrafted Espionage Optical Cryptography & Moire Cases for INTERFERENCE
-- Organized into 3 distinct Investigation Lines (5 cases per line):
--   Line A: HARBOR RING    (Maritime Smuggling & Signal Corps)
--   Line B: MINISTRY MOLE  (Internal Counter-Intelligence & Vaults)
--   Line C: ASTRAL CIPHER  (High-Altitude Observatory & Shortwave Optics)

Cases = {}

Cases.LINES = {
    {
        id = "A",
        name = "HARBOR RING",
        subtitle = "Maritime smuggling & dockside signal corps",
        caseIndices = { 1, 2, 3, 4, 5 },
    },
    {
        id = "B",
        name = "MINISTRY MOLE",
        subtitle = "Internal vaults, forged seals & darkroom film",
        caseIndices = { 6, 7, 8, 9, 10 },
    },
    {
        id = "C",
        name = "ASTRAL CIPHER",
        subtitle = "Observatory plates, numbers radio & sat-optics",
        caseIndices = { 11, 12, 13, 14, 15 },
    },
}

-- 12 Crisp 1-bit secret clue glyphs drawn on a 20x7 macro-pixel grid
-- '#' = black secret ink pixel, '.' = background
Cases.GLYPHS = {
    KEY = {
        "....................",
        "....####............",
        "...#....#...........",
        "...#....###########.",
        "...#....#......#..#.",
        "....####.......#..#.",
        "....................",
    },
    CLOCK = {
        ".......######.......",
        ".....##..#...##.....",
        "....#....#.....#....",
        "....#....####..#....",
        "....#..........#....",
        ".....##......##.....",
        ".......######.......",
    },
    MOTH = {
        "....#..........#....",
        "..####........####..",
        ".######..##..######.",
        ".##..####..####..##.",
        "..#####.####.#####..",
        "....###..##..###....",
        ".....##......##.....",
    },
    CROWN = {
        "....................",
        "...#.....##.....#...",
        "...##...####...##...",
        "...###.######.###...",
        "...##############...",
        "...##############...",
        "....................",
    },
    SHIP = {
        ".........##.........",
        "........####........",
        ".......######.......",
        "......########......",
        "...##############...",
        "....############....",
        ".....##########.....",
    },
    EYE = {
        "......########......",
        "...###........###...",
        "..#.....####.....#..",
        ".#.....######.....#.",
        "..#.....####.....#..",
        "...###........###...",
        "......########......",
    },
    ANCHOR = {
        "........####........",
        ".........##.........",
        ".....##########.....",
        ".........##.........",
        "..#......##......#..",
        "...###...##...###...",
        ".....##########.....",
    },
    SEAL = {
        "......########......",
        "....############....",
        "...###..####..###...",
        "...##..######..##...",
        "...###..####..###...",
        "....############....",
        ".....##......##.....",
    },
    SAFE = {
        "...##############...",
        "...#............#...",
        "...#....####....#...",
        "...#...##..##...#...",
        "...#....####....#...",
        "...#............#...",
        "...##############...",
    },
    STAR = {
        ".........##.........",
        "........####........",
        "..################..",
        ".....##########.....",
        "......########......",
        "....####....####....",
        "...##..........##...",
    },
    TOWER = {
        ".........##.........",
        ".....#..####..#.....",
        "....#....##....#....",
        "........####........",
        ".......##..##.......",
        "......########......",
        ".....##......##.....",
    },
    SAT = {
        "..####........####..",
        "..####..####..####..",
        "..####.######.####..",
        ".......######.......",
        "........####........",
        ".........##.........",
        ".......#....#.......",
    },
}

-- Each case includes:
--   id ("A-1".."C-5"), lineIdx (1..3), slotIdx (1..5), roman, title, briefing
--   layers: 2 or 3 optical plates ("XOR", "MOIRE", "SLIT")
--   question (<= 30 chars for crisp Roobert-11-Bold fit), choices (3), answerIdx (1..3)
Cases.DATA = {
    -- =========================================================================
    -- LINE A: HARBOR RING (Cases 1..5)
    -- =========================================================================
    {
        id = "A-1", lineIdx = 1, slotIdx = 1, roman = "A-1",
        title = "THE PIER DROP",
        briefing = "Intercepted harbor microfilm. Align both plates to expose the drop.",
        layers = {
            {
                name = "PLATE A: DROP ITEM", mode = "XOR",
                clueText = "BRASS KEY", glyph = "KEY",
                targetX = 12, targetY = -8, targetAngle = 0,
                startX = -18, startY = 14, startAngle = 0,
                tolPos = 2.2, tolAngle = 3.5, needsAngle = false,
            },
            {
                name = "PLATE B: RENDEZVOUS", mode = "MOIRE",
                clueText = "PIER 04", glyph = "SHIP",
                targetX = 0, targetY = 0, targetAngle = 135,
                startX = 0, startY = 0, startAngle = 20,
                tolPos = 3.0, tolAngle = 3.5, needsAngle = true,
            },
        },
        question = "WHERE IS THE BRASS KEY HIDDEN?",
        choices = { "PIER 04", "NORTH TOWER", "RAIL YARD" },
        answerIdx = 1,
    },
    {
        id = "A-2", lineIdx = 1, slotIdx = 2, roman = "A-2",
        title = "MIDNIGHT CHIME",
        briefing = "A courier's glass slide carries two ciphered sheets. Decode hour & signal.",
        layers = {
            {
                name = "PLATE A: THE HOUR", mode = "XOR",
                clueText = "03:00 AM", glyph = "CLOCK",
                targetX = -14, targetY = 10, targetAngle = 0,
                startX = 16, startY = -12, startAngle = 0,
                tolPos = 2.2, tolAngle = 3.5, needsAngle = false,
            },
            {
                name = "PLATE B: CALLSIGN", mode = "SLIT",
                clueText = "MOTH SIG", glyph = "MOTH",
                targetX = 0, targetY = 0, targetAngle = 220,
                startX = 0, startY = 0, startAngle = 65,
                tolPos = 3.0, tolAngle = 3.2, needsAngle = true,
            },
        },
        question = "WHO SIGNALS AT 03:00 AM?",
        choices = { "IRON BELL", "VELVET MOTH", "PALE CROWN" },
        answerIdx = 2,
    },
    {
        id = "A-3", lineIdx = 1, slotIdx = 3, roman = "A-3",
        title = "GHOST FREIGHTER",
        briefing = "Smugglers hid a vessel registry inside a rotating barrier-grid card.",
        layers = {
            {
                name = "PLATE A: VESSEL", mode = "SLIT",
                clueText = "SS VELA", glyph = "SHIP",
                targetX = 10, targetY = -14, targetAngle = 160,
                startX = -16, startY = 10, startAngle = 310,
                tolPos = 1.9, tolAngle = 3.0, needsAngle = true,
            },
            {
                name = "PLATE B: CARGO", mode = "XOR",
                clueText = "LENS BOX", glyph = "EYE",
                targetX = -16, targetY = 14, targetAngle = 45,
                startX = 16, startY = -10, startAngle = 210,
                tolPos = 2.0, tolAngle = 3.2, needsAngle = true,
            },
        },
        question = "WHICH VESSEL HAS LENS BOX?",
        choices = { "SS VELA", "SS ALBATROSS", "SS ORION" },
        answerIdx = 1,
    },
    {
        id = "A-4", lineIdx = 1, slotIdx = 4, roman = "A-4",
        title = "FOGHORN LEDGER",
        briefing = "Three sea-stained plates pulled from a lighthouse lantern box.",
        layers = {
            {
                name = "PLATE A: MARKER", mode = "XOR",
                clueText = "BUOY 07", glyph = "ANCHOR",
                targetX = -14, targetY = -12, targetAngle = 80,
                startX = 16, startY = 12, startAngle = 240,
                tolPos = 1.9, tolAngle = 3.0, needsAngle = true,
            },
            {
                name = "PLATE B: SIGNAL", mode = "MOIRE",
                clueText = "RED FLARE", glyph = "STAR",
                targetX = 16, targetY = 8, targetAngle = 250,
                startX = -14, startY = -14, startAngle = 75,
                tolPos = 1.9, tolAngle = 3.0, needsAngle = true,
            },
            {
                name = "PLATE C: CONTACT", mode = "SLIT",
                clueText = "CAPTAIN", glyph = "SHIP",
                targetX = -10, targetY = 14, targetAngle = 15,
                startX = 14, startY = -12, startAngle = 190,
                tolPos = 1.8, tolAngle = 2.8, needsAngle = true,
            },
        },
        question = "WHAT SIGNALS THE CAPTAIN?",
        choices = { "WHITE BELL", "RED FLARE", "GREEN LAMP" },
        answerIdx = 2,
    },
    {
        id = "A-5", lineIdx = 1, slotIdx = 5, roman = "A-5",
        title = "DOCK 09 ESCAPE",
        briefing = "Harbor Ring finale. Triple-layer visual crypto exposing the mastermind.",
        layers = {
            {
                name = "PLATE A: IDENTITY", mode = "XOR",
                clueText = "ARCHIVIST", glyph = "MOTH",
                targetX = 18, targetY = -16, targetAngle = 215,
                startX = -18, startY = 16, startAngle = 35,
                tolPos = 1.6, tolAngle = 2.6, needsAngle = true,
            },
            {
                name = "PLATE B: CIPHER", mode = "MOIRE",
                clueText = "RING IX", glyph = "CROWN",
                targetX = -14, targetY = 16, targetAngle = 35,
                startX = 16, startY = -16, startAngle = 195,
                tolPos = 1.6, tolAngle = 2.6, needsAngle = true,
            },
            {
                name = "PLATE C: ESCAPE", mode = "SLIT",
                clueText = "DOCK 09", glyph = "ANCHOR",
                targetX = 12, targetY = 14, targetAngle = 290,
                startX = -16, startY = -12, startAngle = 95,
                tolPos = 1.6, tolAngle = 2.6, needsAngle = true,
            },
        },
        question = "WHO FLEES FROM DOCK 09?",
        choices = { "THE HARBORMASTER", "THE CENSOR", "THE ARCHIVIST" },
        answerIdx = 3,
    },

    -- =========================================================================
    -- LINE B: MINISTRY MOLE (Cases 6..10)
    -- =========================================================================
    {
        id = "B-1", lineIdx = 2, slotIdx = 1, roman = "B-1",
        title = "THE DOUBLE AGENT",
        briefing = "Dual-axis Ministry cipher! Slide X/Y and rotate the crank to expose the mole.",
        layers = {
            {
                name = "PLATE A: EMBLEM", mode = "XOR",
                clueText = "THE CROWN", glyph = "CROWN",
                targetX = 16, targetY = 12, targetAngle = 90,
                startX = -12, startY = -14, startAngle = 15,
                tolPos = 2.2, tolAngle = 3.5, needsAngle = true,
            },
            {
                name = "PLATE B: VAULT CODE", mode = "MOIRE",
                clueText = "CODE 741", glyph = "SAFE",
                targetX = -10, targetY = -8, targetAngle = 270,
                startX = 14, startY = 12, startAngle = 180,
                tolPos = 2.0, tolAngle = 3.2, needsAngle = true,
            },
        },
        question = "THE CROWN'S VAULT CODE?",
        choices = { "CODE 319", "CODE 502", "CODE 741" },
        answerIdx = 3,
    },
    {
        id = "B-2", lineIdx = 2, slotIdx = 2, roman = "B-2",
        title = "THE ARCHIVE KEY",
        briefing = "Three-plate optical lock guarding the Ministry's shadow ledger.",
        layers = {
            {
                name = "PLATE A: WING", mode = "XOR",
                clueText = "WEST BAY", glyph = "KEY",
                targetX = -18, targetY = -12, targetAngle = 120,
                startX = 14, startY = 14, startAngle = 280,
                tolPos = 1.9, tolAngle = 3.0, needsAngle = true,
            },
            {
                name = "PLATE B: GUARD", mode = "MOIRE",
                clueText = "NOON SHIFT", glyph = "CLOCK",
                targetX = 14, targetY = 10, targetAngle = 305,
                startX = -14, startY = -14, startAngle = 110,
                tolPos = 1.9, tolAngle = 3.0, needsAngle = true,
            },
            {
                name = "PLATE C: SEAL", mode = "SLIT",
                clueText = "WATCHER", glyph = "EYE",
                targetX = -8, targetY = 16, targetAngle = 60,
                startX = 18, startY = -12, startAngle = 240,
                tolPos = 1.8, tolAngle = 2.8, needsAngle = true,
            },
        },
        question = "WHEN IS WEST BAY GUARDED?",
        choices = { "DAWN SHIFT", "NOON SHIFT", "DUSK SHIFT" },
        answerIdx = 2,
    },
    {
        id = "B-3", lineIdx = 2, slotIdx = 3, roman = "B-3",
        title = "FORGED SEAL",
        briefing = "Someone stamped fake clearance passes inside the Bureau basement.",
        layers = {
            {
                name = "PLATE A: TOOL", mode = "MOIRE",
                clueText = "WAX DIE", glyph = "SEAL",
                targetX = 12, targetY = -10, targetAngle = 195,
                startX = -16, startY = 14, startAngle = 30,
                tolPos = 1.9, tolAngle = 3.0, needsAngle = true,
            },
            {
                name = "PLATE B: STUDIO", mode = "XOR",
                clueText = "ROOM 14", glyph = "KEY",
                targetX = -14, targetY = 12, targetAngle = 55,
                startX = 16, startY = -14, startAngle = 235,
                tolPos = 1.9, tolAngle = 3.0, needsAngle = true,
            },
            {
                name = "PLATE C: FORGER", mode = "SLIT",
                clueText = "CLERK K", glyph = "MOTH",
                targetX = 14, targetY = 12, targetAngle = 325,
                startX = -14, startY = -10, startAngle = 140,
                tolPos = 1.8, tolAngle = 2.8, needsAngle = true,
            },
        },
        question = "WHERE IS THE FORGED WAX DIE?",
        choices = { "ROOM 14", "HALL 02", "VAULT B" },
        answerIdx = 1,
    },
    {
        id = "B-4", lineIdx = 2, slotIdx = 4, roman = "B-4",
        title = "DARKROOM FILM",
        briefing = "Unexposed glass negatives seized from the third-floor photo lab.",
        layers = {
            {
                name = "PLATE A: EVIDENCE", mode = "SLIT",
                clueText = "NEGATIVE", glyph = "EYE",
                targetX = -16, targetY = -8, targetAngle = 145,
                startX = 14, startY = 14, startAngle = 315,
                tolPos = 1.9, tolAngle = 3.0, needsAngle = true,
            },
            {
                name = "PLATE B: STASH", mode = "XOR",
                clueText = "CABINET 3", glyph = "SAFE",
                targetX = 16, targetY = -14, targetAngle = 260,
                startX = -16, startY = 12, startAngle = 80,
                tolPos = 1.9, tolAngle = 3.0, needsAngle = true,
            },
            {
                name = "PLATE C: SUSPECT", mode = "MOIRE",
                clueText = "DEPUTY", glyph = "SEAL",
                targetX = -12, targetY = 16, targetAngle = 25,
                startX = 16, startY = -14, startAngle = 200,
                tolPos = 1.6, tolAngle = 2.6, needsAngle = true,
            },
        },
        question = "WHO HID THE FILM IN CABINET 3?",
        choices = { "THE AUDITOR", "THE DEPUTY", "THE ENVOY" },
        answerIdx = 2,
    },
    {
        id = "B-5", lineIdx = 2, slotIdx = 5, roman = "B-5",
        title = "THE CENSOR'S SAFE",
        briefing = "Ministry Mole finale. Crack the triple optical tumblers to unmask the head.",
        layers = {
            {
                name = "PLATE A: VAULT", mode = "XOR",
                clueText = "SAFE 08", glyph = "SAFE",
                targetX = 18, targetY = 14, targetAngle = 310,
                startX = -16, startY = -16, startAngle = 125,
                tolPos = 1.6, tolAngle = 2.6, needsAngle = true,
            },
            {
                name = "PLATE B: CIPHER", mode = "MOIRE",
                clueText = "PASS 904", glyph = "KEY",
                targetX = -16, targetY = -14, targetAngle = 115,
                startX = 18, startY = 14, startAngle = 295,
                tolPos = 1.6, tolAngle = 2.6, needsAngle = true,
            },
            {
                name = "PLATE C: MOLE", mode = "SLIT",
                clueText = "DIRECTOR", glyph = "CROWN",
                targetX = 10, targetY = -16, targetAngle = 230,
                startX = -16, startY = 14, startAngle = 45,
                tolPos = 1.6, tolAngle = 2.6, needsAngle = true,
            },
        },
        question = "SAFE 08 PASSCODE & OWNER?",
        choices = { "PASS 409 - CLERK", "PASS 904 - ENVOY", "PASS 904 - DIRECTOR" },
        answerIdx = 3,
    },

    -- =========================================================================
    -- LINE C: ASTRAL CIPHER (Cases 11..15)
    -- =========================================================================
    {
        id = "C-1", lineIdx = 3, slotIdx = 1, roman = "C-1",
        title = "TRANSIT PLATE",
        briefing = "Star-chart glass plate from the ridge observatory hides a calibration tag.",
        layers = {
            {
                name = "PLATE A: SECTOR", mode = "MOIRE",
                clueText = "ORION IV", glyph = "STAR",
                targetX = 0, targetY = 0, targetAngle = 165,
                startX = 0, startY = 0, startAngle = 25,
                tolPos = 3.0, tolAngle = 3.5, needsAngle = true,
            },
            {
                name = "PLATE B: OPTIC", mode = "XOR",
                clueText = "LENS 22", glyph = "EYE",
                targetX = -14, targetY = 12, targetAngle = 0,
                startX = 16, startY = -12, startAngle = 0,
                tolPos = 2.2, tolAngle = 3.5, needsAngle = false,
            },
        },
        question = "WHICH OPTIC TRACKS ORION IV?",
        choices = { "LENS 22", "LENS 08", "LENS 44" },
        answerIdx = 1,
    },
    {
        id = "C-2", lineIdx = 3, slotIdx = 2, roman = "C-2",
        title = "NUMBERS STATION",
        briefing = "Shortwave bursts encoded onto a triple-layer spectrograph slide.",
        layers = {
            {
                name = "PLATE A: BAND", mode = "SLIT",
                clueText = "7.42 MHZ", glyph = "TOWER",
                targetX = 14, targetY = -10, targetAngle = 205,
                startX = -14, startY = 12, startAngle = 40,
                tolPos = 1.9, tolAngle = 3.0, needsAngle = true,
            },
            {
                name = "PLATE B: DISH", mode = "MOIRE",
                clueText = "NORTH DOME", glyph = "STAR",
                targetX = -12, targetY = 14, targetAngle = 75,
                startX = 16, startY = -10, startAngle = 250,
                tolPos = 1.9, tolAngle = 3.0, needsAngle = true,
            },
            {
                name = "PLATE C: CALLSIGN", mode = "XOR",
                clueText = "ECHO 6", glyph = "SAT",
                targetX = 12, targetY = 12, targetAngle = 315,
                startX = -16, startY = -14, startAngle = 135,
                tolPos = 1.9, tolAngle = 3.0, needsAngle = true,
            },
        },
        question = "ECHO 6 BROADCAST FREQUENCY?",
        choices = { "5.18 MHZ", "7.42 MHZ", "9.90 MHZ" },
        answerIdx = 2,
    },
    {
        id = "C-3", lineIdx = 3, slotIdx = 3, roman = "C-3",
        title = "PRISM RELAY",
        briefing = "An alpine heliograph relay is bouncing encrypted bursts down the valley.",
        layers = {
            {
                name = "PLATE A: RELAY", mode = "XOR",
                clueText = "MIRROR B", glyph = "STAR",
                targetX = -16, targetY = 10, targetAngle = 110,
                startX = 14, startY = -14, startAngle = 285,
                tolPos = 1.9, tolAngle = 3.0, needsAngle = true,
            },
            {
                name = "PLATE B: RIDGE", mode = "SLIT",
                clueText = "PEAK 11", glyph = "TOWER",
                targetX = 14, targetY = -14, targetAngle = 275,
                startX = -14, startY = 12, startAngle = 90,
                tolPos = 1.8, tolAngle = 2.8, needsAngle = true,
            },
            {
                name = "PLATE C: PAYLOAD", mode = "MOIRE",
                clueText = "BEACON", glyph = "SAT",
                targetX = -10, targetY = -14, targetAngle = 40,
                startX = 16, startY = 12, startAngle = 220,
                tolPos = 1.8, tolAngle = 2.8, needsAngle = true,
            },
        },
        question = "WHERE IS MIRROR B'S BEACON?",
        choices = { "RIDGE 04", "VALLEY 9", "PEAK 11" },
        answerIdx = 3,
    },
    {
        id = "C-4", lineIdx = 3, slotIdx = 4, roman = "C-4",
        title = "ECLIPSE DROP",
        briefing = "A dead-drop timed to solar totality inside the southern observatory vault.",
        layers = {
            {
                name = "PLATE A: WINDOW", mode = "MOIRE",
                clueText = "UMBRA 02", glyph = "CLOCK",
                targetX = 16, targetY = 12, targetAngle = 150,
                startX = -16, startY = -12, startAngle = 330,
                tolPos = 1.6, tolAngle = 2.6, needsAngle = true,
            },
            {
                name = "PLATE B: CACHE", mode = "SLIT",
                clueText = "VAULT S", glyph = "SAFE",
                targetX = -14, targetY = -14, targetAngle = 295,
                startX = 16, startY = 14, startAngle = 115,
                tolPos = 1.6, tolAngle = 2.6, needsAngle = true,
            },
            {
                name = "PLATE C: ITEM", mode = "XOR",
                clueText = "PRISM KEY", glyph = "KEY",
                targetX = 12, targetY = -16, targetAngle = 70,
                startX = -16, startY = 14, startAngle = 245,
                tolPos = 1.6, tolAngle = 2.6, needsAngle = true,
            },
        },
        question = "WHAT UNLOCKS DURING UMBRA 02?",
        choices = { "VAULT S PRISM KEY", "NORTH DOME SEAL", "MIRROR B LENS" },
        answerIdx = 1,
    },
    {
        id = "C-5", lineIdx = 3, slotIdx = 5, roman = "C-5",
        title = "THE ORBITAL LENS",
        briefing = "Astral Cipher finale. Precision vernier lock to silence the rogue relay.",
        layers = {
            {
                name = "PLATE A: TARGET", mode = "XOR",
                clueText = "SAT-09", glyph = "SAT",
                targetX = -18, targetY = 14, targetAngle = 240,
                startX = 16, startY = -16, startAngle = 55,
                tolPos = 1.5, tolAngle = 2.5, needsAngle = true,
            },
            {
                name = "PLATE B: VECTOR", mode = "MOIRE",
                clueText = "AZIMUTH", glyph = "STAR",
                targetX = 16, targetY = -14, targetAngle = 85,
                startX = -18, startY = 14, startAngle = 265,
                tolPos = 1.5, tolAngle = 2.5, needsAngle = true,
            },
            {
                name = "PLATE C: COMMAND", mode = "SLIT",
                clueText = "SHUTDOWN", glyph = "TOWER",
                targetX = -12, targetY = -16, targetAngle = 340,
                startX = 16, startY = 16, startAngle = 155,
                tolPos = 1.5, tolAngle = 2.5, needsAngle = true,
            },
        },
        question = "FINAL ORDER FOR SAT-09?",
        choices = { "BOOST AZIMUTH", "AZIMUTH SHUTDOWN", "ORION HANDOFF" },
        answerIdx = 2,
    },
}

function Cases.getLine(lineIdx)
    return Cases.LINES[lineIdx] or Cases.LINES[1]
end

function Cases.isCaseUnlocked(caseDef, solvedMap)
    if not caseDef then return false end
    -- Slot 1 of EVERY Investigation Line is open immediately so players can explore any line!
    if caseDef.slotIdx <= 1 then return true end
    local line = Cases.LINES[caseDef.lineIdx]
    if not line then return true end
    local prevIdx = line.caseIndices[caseDef.slotIdx - 1]
    local prevDef = prevIdx and Cases.DATA[prevIdx]
    if not prevDef then return true end
    return solvedMap and (solvedMap[prevDef.id] == true)
end

function Cases.countSolvedInLine(lineIdx, solvedMap)
    local line = Cases.LINES[lineIdx]
    if not line or not solvedMap then return 0 end
    local n = 0
    for _, idx in ipairs(line.caseIndices) do
        local def = Cases.DATA[idx]
        if def and solvedMap[def.id] then n = n + 1 end
    end
    return n
end

function Cases.countSolvedTotal(solvedMap)
    if not solvedMap then return 0 end
    local n = 0
    for _, def in ipairs(Cases.DATA) do
        if solvedMap[def.id] then n = n + 1 end
    end
    return n
end

function Cases.getNextCaseInLine(caseIdx)
    local def = Cases.DATA[caseIdx]
    if not def then return nil end
    local line = Cases.LINES[def.lineIdx]
    if not line then return nil end
    return line.caseIndices[def.slotIdx + 1]
end

-- Procedural Daily Intercept Generator (deterministic per calendar date YYYY-MM-DD!)
local DAILY_PLACES = {
    { text = "PIER 07",  glyph = "ANCHOR" },
    { text = "VAULT 09", glyph = "SAFE" },
    { text = "DOME 04",  glyph = "STAR" },
    { text = "TOWER 12", glyph = "TOWER" },
    { text = "DOCK 11",  glyph = "SHIP" },
    { text = "ROOM 19",  glyph = "KEY" },
    { text = "BUOY 03",  glyph = "ANCHOR" },
    { text = "PEAK 08",  glyph = "TOWER" },
}
local DAILY_CODES = {
    { text = "04:00 AM", glyph = "CLOCK" },
    { text = "CODE 819", glyph = "SAFE" },
    { text = "7.88 MHZ", glyph = "TOWER" },
    { text = "PASS 307", glyph = "KEY" },
    { text = "RING XII", glyph = "CROWN" },
    { text = "UMBRA 05", glyph = "STAR" },
    { text = "02:30 AM", glyph = "CLOCK" },
    { text = "CODE 624", glyph = "SEAL" },
}
local DAILY_TARGETS = {
    { text = "MOTH KEY", glyph = "MOTH" },
    { text = "SAT-14",   glyph = "SAT" },
    { text = "IRON BOX", glyph = "SAFE" },
    { text = "PRISM IX", glyph = "STAR" },
    { text = "SS LARK",  glyph = "SHIP" },
    { text = "WATCHER",  glyph = "EYE" },
    { text = "WAX SEAL", glyph = "SEAL" },
    { text = "THE CROWN", glyph = "CROWN" },
}

function Cases.buildDailyCase(dateTable)
    local t = dateTable or { year = 2026, month = 12, day = 5 }
    local y, m, d = t.year or 2026, t.month or 1, t.day or 1
    local seed = y * 10000 + m * 100 + d
    local dateStr = string.format("%04d-%02d-%02d", y, m, d)

    local s = (seed * 7919) % 2147483647
    if s <= 0 then s = 7919 end
    local function nextInt(lo, hi)
        s = (s * 48271) % 2147483647
        return lo + (s % (hi - lo + 1))
    end

    local pIdx = nextInt(1, #DAILY_PLACES)
    local cIdx = nextInt(1, #DAILY_CODES)
    local tIdx = nextInt(1, #DAILY_TARGETS)
    local place = DAILY_PLACES[pIdx]
    local code = DAILY_CODES[cIdx]
    local target = DAILY_TARGETS[tIdx]

    -- Shuffle 3 optical modes (XOR, MOIRE, SLIT) deterministically
    local modes = { "XOR", "MOIRE", "SLIT" }
    for i = 3, 2, -1 do
        local j = nextInt(1, i)
        modes[i], modes[j] = modes[j], modes[i]
    end

    local function makeLayer(name, mode, item)
        local tx = nextInt(-18, 18)
        local ty = nextInt(-14, 14)
        local ta = nextInt(0, 35) * 10
        local sx = (tx >= 0) and nextInt(-18, -10) or nextInt(10, 18)
        local sy = (ty >= 0) and nextInt(-14, -8) or nextInt(8, 14)
        local sa = (ta + nextInt(110, 250)) % 360
        return {
            name = name,
            mode = mode,
            clueText = item.text,
            glyph = item.glyph,
            targetX = tx, targetY = ty, targetAngle = ta,
            startX = sx, startY = sy, startAngle = sa,
            tolPos = 1.9, tolAngle = 3.0, needsAngle = true,
        }
    end

    -- Build 3-choice deduction verdict with 2 distinct decoys
    local askCode = (nextInt(0, 1) == 1)
    local pool = askCode and DAILY_CODES or DAILY_TARGETS
    local correctIdxInPool = askCode and cIdx or tIdx
    local decoy1 = ((correctIdxInPool) % #pool) + 1
    local decoy2 = ((correctIdxInPool + 2) % #pool) + 1
    local choices = { pool[correctIdxInPool].text, pool[decoy1].text, pool[decoy2].text }
    local ansIdx = nextInt(1, 3)
    choices[1], choices[ansIdx] = choices[ansIdx], choices[1]

    local question = askCode
        and ("CIPHER FOR " .. place.text .. "?")
        or ("TARGET AT " .. place.text .. "?")

    return {
        id = "DAILY-" .. dateStr,
        isDaily = true,
        dailySeed = seed,
        dateStr = dateStr,
        lineIdx = 0,
        slotIdx = 1,
        roman = "DAILY",
        title = "INTERCEPT " .. dateStr,
        briefing = "Daily 3-plate optical intercept generated for " .. dateStr .. ".",
        layers = {
            makeLayer("PLATE A: SITE", modes[1], place),
            makeLayer("PLATE B: CIPHER", modes[2], code),
            makeLayer("PLATE C: TARGET", modes[3], target),
        },
        question = question,
        choices = choices,
        answerIdx = ansIdx,
    }
end

return Cases
