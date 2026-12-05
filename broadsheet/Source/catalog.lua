-- Story Lead Blocks, 5-Night Campaign Quotas & Press-Room Upgrades for BROADSHEET

Catalog = {}

Catalog.NIGHTS = {
    {
        index = 1,
        roman = "I",
        title = "THE CURFEW",
        bannedTag = "CURFEW",
        quota = 95,
        copies = 2,
        knockChance = 0.25,
    },
    {
        index = 2,
        roman = "II",
        title = "THE DOCK STRIKE",
        bannedTag = "DOCKS",
        quota = 145,
        copies = 3,
        knockChance = 0.45,
    },
    {
        index = 3,
        roman = "III",
        title = "THE BLACKOUT",
        bannedTag = "POWER",
        quota = 195,
        copies = 3,
        knockChance = 0.65,
    },
    {
        index = 4,
        roman = "IV",
        title = "THE INFORMANT",
        bannedTag = "MAYOR",
        quota = 245,
        copies = 3,
        knockChance = 0.80,
    },
    {
        index = 5,
        roman = "V",
        title = "THE DAWN SPECIAL",
        bannedTag = "CENSOR",
        quota = 310,
        copies = 4,
        knockChance = 0.95,
    },
}

-- Lead Type Story Blocks
-- kind: TRUTH, WOODCUT, DECOY, GOSSIP, CRYPTO
-- w, h: size on 4x4 iron chase grid
Catalog.BLOCKS = {
    -- Headlines (2x1)
    { id = "h_curfew",  title = "CURFEW BROKEN",  short = "CURFEW!",  kind = "TRUTH",   tag = "CURFEW", w = 2, h = 1, readers = 34, heat = 3, art = "lines" },
    { id = "h_docks",   title = "DOCKS SHUT!",    short = "DOCKS!",   kind = "TRUTH",   tag = "DOCKS",  w = 2, h = 1, readers = 36, heat = 3, art = "lines" },
    { id = "h_power",   title = "GRID SABOTAGE",  short = "BLACKOUT", kind = "TRUTH",   tag = "POWER",  w = 2, h = 1, readers = 38, heat = 3, art = "lines" },
    { id = "h_mayor",   title = "MAYOR BRIBED",   short = "BRIBERY!", kind = "TRUTH",   tag = "MAYOR",  w = 2, h = 1, readers = 42, heat = 4, art = "lines" },
    { id = "h_censor",  title = "CENSOR FALLS!",  short = "REVOLT!",  kind = "TRUTH",   tag = "CENSOR", w = 2, h = 1, readers = 46, heat = 4, art = "lines" },
    { id = "h_bread",   title = "MILL SHORTAGE",  short = "BREAD!",   kind = "TRUTH",   tag = "CITY",   w = 2, h = 1, readers = 30, heat = 2, art = "lines" },

    -- Woodcut Engravings (2x2) - huge synergy booster next to TRUTH!
    { id = "w_crane",   title = "HARBOR CRANE",   short = "HARBOR",   kind = "WOODCUT", tag = "DOCKS",  w = 2, h = 2, readers = 32, heat = 1, art = "crane" },
    { id = "w_tower",   title = "CLOCK TOWER",    short = "TOWER",    kind = "WOODCUT", tag = "CURFEW", w = 2, h = 2, readers = 30, heat = 1, art = "tower" },
    { id = "w_hat",     title = "THE TOP HAT",    short = "SATIRE",   kind = "WOODCUT", tag = "MAYOR",  w = 2, h = 2, readers = 36, heat = 2, art = "hat" },
    { id = "w_moth",    title = "VELVET MOTH",    short = "MOTH",     kind = "WOODCUT", tag = "CENSOR", w = 2, h = 2, readers = 38, heat = 2, art = "moth" },

    -- Tall Columns (1x2)
    { id = "c_rumor",   title = "SALON WHISPERS", short = "RUMOR",    kind = "GOSSIP",  tag = "CITY",   w = 1, h = 2, readers = 24, heat = 1, art = "col" },
    { id = "c_society", title = "OPERA SCANDAL",  short = "OPERA",    kind = "GOSSIP",  tag = "MAYOR",  w = 1, h = 2, readers = 26, heat = 1, art = "col" },
    { id = "c_union",   title = "NIGHT BALLOT",   short = "VOTE",     kind = "TRUTH",   tag = "DOCKS",  w = 1, h = 2, readers = 30, heat = 2, art = "col" },
    { id = "c_wires",   title = "DARK CABLES",    short = "WIRES",    kind = "TRUTH",   tag = "POWER",  w = 1, h = 2, readers = 32, heat = 2, art = "col" },

    -- Compact 1x1 Decoys (Camouflage adjacent TRUTH blocks: -2 Heat!)
    { id = "d_tea",     title = "EARL TEA AD",    short = "TEA",      kind = "DECOY",   tag = "SAFE",   w = 1, h = 1, readers = 10, heat = 0, art = "cup" },
    { id = "d_fog",     title = "FOG FORECAST",   short = "FOG",      kind = "DECOY",   tag = "SAFE",   w = 1, h = 1, readers = 12, heat = 0, art = "cloud" },
    { id = "d_cat",     title = "LOST TABBY",     short = "CAT",      kind = "DECOY",   tag = "SAFE",   w = 1, h = 1, readers = 10, heat = 0, art = "cat" },

    -- Compact 1x1 Rebel Ciphers (Huge bonus on outer margins, 0 Heat!)
    { id = "x_code",    title = "DOCK CIPHER",    short = "CODE",     kind = "CRYPTO",  tag = "SAFE",   w = 1, h = 1, readers = 14, heat = 0, art = "cipher" },
    { id = "x_map",     title = "TUNNEL KEY",     short = "KEY",      kind = "CRYPTO",  tag = "SAFE",   w = 1, h = 1, readers = 16, heat = 0, art = "cipher" },

    -- Compact 1x1 Gossip Snippets
    { id = "g_tip",     title = "ALLEY TIP",      short = "TIP",      kind = "GOSSIP",  tag = "CITY",   w = 1, h = 1, readers = 16, heat = 1, art = "tip" },
}

Catalog.UPGRADES = {
    {
        id = "velvet_roller",
        name = "VELVET ROLLER",
        cost = 40,
        desc = "Wider crisp-ink crank speed zone.",
    },
    {
        id = "false_floor",
        name = "FALSE FLOOR",
        cost = 45,
        desc = "More time to hide from Inspector.",
    },
    {
        id = "bone_ink",
        name = "BONE-BLACK INK",
        cost = 55,
        desc = "+20% readership on crisp prints.",
    },
    {
        id = "iron_baffle",
        name = "MUFFLED PRESS",
        cost = 50,
        desc = "-2 total Censor Heat every night.",
    },
    {
        id = "extra_tray",
        name = "SMUGGLED TYPE",
        cost = 45,
        desc = "+2 extra lead blocks in your tray.",
    },
}

Catalog.ENDLESS_TITLES = {
    "MARTIAL LAW",
    "THE RED PRESS",
    "MIDNIGHT WIRE",
    "SHADOW EDITION",
    "THE BARRICADES",
    "PEOPLE'S VOICE",
}

Catalog.ENDLESS_TAGS = { "CURFEW", "DOCKS", "POWER", "MAYOR", "CENSOR" }

function Catalog.getNight(nightIdx)
    if nightIdx <= #Catalog.NIGHTS then
        return Catalog.NIGHTS[nightIdx]
    end
    local extra = nightIdx - #Catalog.NIGHTS
    local tIdx = ((extra - 1) % #Catalog.ENDLESS_TITLES) + 1
    local tagIdx = ((extra - 1) % #Catalog.ENDLESS_TAGS) + 1
    return {
        index = nightIdx,
        roman = "E" .. extra,
        title = Catalog.ENDLESS_TITLES[tIdx],
        bannedTag = Catalog.ENDLESS_TAGS[tagIdx],
        quota = 310 + extra * 38,
        copies = (extra >= 3) and 5 or 4,
        knockChance = 0.96,
        isEndless = true,
    }
end

return Catalog
