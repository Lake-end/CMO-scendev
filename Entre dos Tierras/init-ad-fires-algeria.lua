-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) — OPERATION ALBORAN
-- SCRIPT: ONE-SHOT AD, COASTAL & FIRES INITIALIZER — ALGERIA v2
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Side: "Algeria"
-- Scope: End-2028 Russian-Accelerated IADS, Coastal AShM, Iskander-E, Geran-2,
--        Heavy MLRS & Strategic EW/Jamming (111 facilities total):
--   - 8x S-400 Triumf Battalions (2x SA-21a/b w/ 40N6 [1937], 6x SA-21a [3142])
--   - 8x S-300PMU-2 Favorit Battalions (DBID 2027)
--   - 4x HQ-9B / FD-2000 Battalions (DBID 4387)
--   - 3x S-350 Vityaz Anti-Cruise-Missile Battalions (DBID 2089)
--   - 24x Medium/Point Air Defense Platoons (4x Buk-M3 [2276], 4x Buk-M2E [3138],
--         8x Pantsir-SM [4130], 4x Pantsir-S1E [3141], 4x Tor-M2KM [4834])
--   - 8x CM-302 (YJ-12B) Coastal Anti-Ship Missile Battalions (DBID 4835)
--   - 14x 9K720 Iskander-E Battalions = 56 TELs (DBID 2555)
--   - 6x Geran-2 (Shahed-136) Loitering Drone Batteries = 90 Drones (DBID 4712)
--   - 20x Heavy MLRS Batteries = 120 Launchers (8x BM-30 Smerch [2831],
--         8x SR-5 [4427], 4x TOS-1A [4912])
--   - 16x Strategic EW / Jamming & IADS Radar Sites (3x Krasukha-4 [2483],
--         2x Murmansk-BN [4205], 2x Rezonans-NE [3320], 3x Nebo SVU [3593],
--         2x Big Bird C [2028], 2x Snow Drift [3139], 2x Mys-M1E [3064])
--
-- Coastal batteries & radars are pulled ~1.5-2.5 NM inland so CMO never rejects
-- placement over water.
--
-- Usage:
--   Execute ONCE in the CMO Lua Console in Scenario Edit mode.
--   Script is idempotent: existing facilities with matching names are skipped.
-- ==============================================================================

local SIDE_NAME = "Algeria"

local FACILITIES = {
    -- --------------------------------------------------------------------------
    -- S-400 Triumf (8 Battalions: 2x 1937 w/ 40N6 + 6x 3142)
    -- --------------------------------------------------------------------------
    { category = "S-400 Triumf",      name = "S-400 Bn #1 (Oran / Mers El Kébir West)", dbid = 1937, lat = 35.6750, lon = -0.8200 },
    { category = "S-400 Triumf",      name = "S-400 Bn #2 (Tlemcen / Western Belt)",    dbid = 1937, lat = 34.9400, lon = -1.3600 },
    { category = "S-400 Triumf",      name = "S-400 Bn #3 (Oran East / Arzew)",         dbid = 3142, lat = 35.7550, lon = -0.3500 },
    { category = "S-400 Triumf",      name = "S-400 Bn #4 (Mostaganem / Alboran)",      dbid = 3142, lat = 35.9100, lon =  0.1300 },
    { category = "S-400 Triumf",      name = "S-400 Bn #5 (Algiers West / Boufarik)",   dbid = 3142, lat = 36.5650, lon =  2.8400 },
    { category = "S-400 Triumf",      name = "S-400 Bn #6 (Algiers East / Réghaïa)",    dbid = 3142, lat = 36.7050, lon =  3.3450 },
    { category = "S-400 Triumf",      name = "S-400 Bn #7 (Tindouf)",                   dbid = 3142, lat = 27.7200, lon = -8.1400 },
    { category = "S-400 Triumf",      name = "S-400 Bn #8 (Béchar)",                    dbid = 3142, lat = 31.6600, lon = -2.2300 },

    -- --------------------------------------------------------------------------
    -- S-300PMU-2 Favorit (8 Battalions, DBID 2027)
    -- --------------------------------------------------------------------------
    { category = "S-300PMU-2",        name = "S-300PMU-2 Bn #1 (Oran / Tafraoui)",      dbid = 2027, lat = 35.5650, lon = -0.5100 },
    { category = "S-300PMU-2",        name = "S-300PMU-2 Bn #2 (Sidi Bel Abbès)",       dbid = 2027, lat = 35.1900, lon = -0.6300 },
    { category = "S-300PMU-2",        name = "S-300PMU-2 Bn #3 (Ghazaouet / Maghnia)",    dbid = 2027, lat = 34.9500, lon = -1.7200 },
    { category = "S-300PMU-2",        name = "S-300PMU-2 Bn #4 (Oum El Bouaghi AB)",    dbid = 2027, lat = 35.8900, lon =  7.2500 },
    { category = "S-300PMU-2",        name = "S-300PMU-2 Bn #5 (Ain Oussera AB)",       dbid = 2027, lat = 35.5450, lon =  2.8600 },
    { category = "S-300PMU-2",        name = "S-300PMU-2 Bn #6 (Laghouat AB)",          dbid = 2027, lat = 33.7800, lon =  2.9100 },
    { category = "S-300PMU-2",        name = "S-300PMU-2 Bn #7 (Algiers / Blida)",       dbid = 2027, lat = 36.4900, lon =  2.8300 },
    { category = "S-300PMU-2",        name = "S-300PMU-2 Bn #8 (Jijel / Eastern Coast)", dbid = 2027, lat = 36.7650, lon =  5.8300 },

    -- --------------------------------------------------------------------------
    -- HQ-9B / FD-2000 (4 Battalions, DBID 4387)
    -- --------------------------------------------------------------------------
    { category = "HQ-9B / FD-2000",   name = "HQ-9B Bn #1 (Mecheria AB)",               dbid = 4387, lat = 33.5500, lon = -0.2300 },
    { category = "HQ-9B / FD-2000",   name = "HQ-9B Bn #2 (Béchar West)",               dbid = 4387, lat = 31.6100, lon = -2.3100 },
    { category = "HQ-9B / FD-2000",   name = "HQ-9B Bn #3 (Tindouf North)",             dbid = 4387, lat = 27.7400, lon = -8.2100 },
    { category = "HQ-9B / FD-2000",   name = "HQ-9B Bn #4 (Ouargla AB)",                dbid = 4387, lat = 31.9400, lon =  5.3900 },

    -- --------------------------------------------------------------------------
    -- S-350 Vityaz Anti-Cruise-Missile SAM (3 Battalions, DBID 2089)
    -- --------------------------------------------------------------------------
    { category = "S-350 Vityaz",      name = "S-350 Vityaz Bn #1 (Mers El Kébir)",      dbid = 2089, lat = 35.6850, lon = -0.7350 },
    { category = "S-350 Vityaz",      name = "S-350 Vityaz Bn #2 (Bousfer / Oran)",     dbid = 2089, lat = 35.6950, lon = -0.6400 },
    { category = "S-350 Vityaz",      name = "S-350 Vityaz Bn #3 (Algiers Naval Base)", dbid = 2089, lat = 36.7200, lon =  3.0600 },

    -- --------------------------------------------------------------------------
    -- Medium / Point Defense: Buk-M3, Buk-M2E, Pantsir-SM, Pantsir-S1E, Tor-M2KM (24 Units)
    -- --------------------------------------------------------------------------
    { category = "Medium/Point AD",   name = "Buk-M3 Plt #1 (Oran / Bousfer)",          dbid = 2276, lat = 35.6920, lon = -0.7850 },
    { category = "Medium/Point AD",   name = "Buk-M3 Plt #2 (Tlemcen)",                 dbid = 2276, lat = 34.9250, lon = -1.3900 },
    { category = "Medium/Point AD",   name = "Buk-M3 Plt #3 (Maghnia)",                 dbid = 2276, lat = 34.8650, lon = -1.7350 },
    { category = "Medium/Point AD",   name = "Buk-M3 Plt #4 (Algiers)",                 dbid = 2276, lat = 36.6800, lon =  3.1200 },

    { category = "Medium/Point AD",   name = "Buk-M2E Plt #1 (Mecheria)",               dbid = 3138, lat = 33.5200, lon = -0.2700 },
    { category = "Medium/Point AD",   name = "Buk-M2E Plt #2 (Béchar)",                 dbid = 3138, lat = 31.6250, lon = -2.2400 },
    { category = "Medium/Point AD",   name = "Buk-M2E Plt #3 (Oum El Bouaghi)",         dbid = 3138, lat = 35.8600, lon =  7.2900 },
    { category = "Medium/Point AD",   name = "Buk-M2E Plt #4 (Laghouat)",               dbid = 3138, lat = 33.7500, lon =  2.9450 },

    { category = "Medium/Point AD",   name = "Pantsir-SM Plt #1 (Mers El Kébir)",       dbid = 4130, lat = 35.6800, lon = -0.7450 },
    { category = "Medium/Point AD",   name = "Pantsir-SM Plt #2 (Bousfer AB)",          dbid = 4130, lat = 35.7020, lon = -0.8120 },
    { category = "Medium/Point AD",   name = "Pantsir-SM Plt #3 (Oran East / Arzew)",   dbid = 4130, lat = 35.7480, lon = -0.3650 },
    { category = "Medium/Point AD",   name = "Pantsir-SM Plt #4 (Tlemcen)",             dbid = 4130, lat = 34.9350, lon = -1.3450 },
    { category = "Medium/Point AD",   name = "Pantsir-SM Plt #5 (Beni Saf)",            dbid = 4130, lat = 35.2680, lon = -1.3650 },
    { category = "Medium/Point AD",   name = "Pantsir-SM Plt #6 (Ghazaouet)",           dbid = 4130, lat = 35.0620, lon = -1.8450 },
    { category = "Medium/Point AD",   name = "Pantsir-SM Plt #7 (Algiers West)",        dbid = 4130, lat = 36.5720, lon =  2.8550 },
    { category = "Medium/Point AD",   name = "Pantsir-SM Plt #8 (Algiers East)",        dbid = 4130, lat = 36.7120, lon =  3.3300 },

    { category = "Medium/Point AD",   name = "Pantsir-S1E Plt #1 (Ain Oussera AB)",     dbid = 3141, lat = 35.5150, lon =  2.8900 },
    { category = "Medium/Point AD",   name = "Pantsir-S1E Plt #2 (Oum El Bouaghi AB)",  dbid = 3141, lat = 35.8820, lon =  7.2550 },
    { category = "Medium/Point AD",   name = "Pantsir-S1E Plt #3 (Tindouf AB)",         dbid = 3141, lat = 27.6900, lon = -8.1550 },
    { category = "Medium/Point AD",   name = "Pantsir-S1E Plt #4 (Béchar AB)",          dbid = 3141, lat = 31.6520, lon = -2.2800 },

    { category = "Medium/Point AD",   name = "Tor-M2KM Plt #1 (Tafraoui AB)",           dbid = 4834, lat = 35.5320, lon = -0.5450 },
    { category = "Medium/Point AD",   name = "Tor-M2KM Plt #2 (Laghouat AB)",           dbid = 4834, lat = 33.7720, lon =  2.9120 },
    { category = "Medium/Point AD",   name = "Tor-M2KM Plt #3 (Mecheria AB)",           dbid = 4834, lat = 33.5420, lon = -0.2380 },
    { category = "Medium/Point AD",   name = "Tor-M2KM Plt #4 (Boufarik AB)",           dbid = 4834, lat = 36.5420, lon =  2.8920 },

    -- --------------------------------------------------------------------------
    -- Coastal Anti-Ship Missile Batteries (8x CM-302 / YJ-12B, DBID 4835)
    -- --------------------------------------------------------------------------
    { category = "Coastal AShM",      name = "CM-302 (YJ-12B) Coastal Bn #1 (Oran / Bousfer)",  dbid = 4835, lat = 35.6900, lon = -0.8400 },
    { category = "Coastal AShM",      name = "CM-302 (YJ-12B) Coastal Bn #2 (Beni Saf)",        dbid = 4835, lat = 35.2750, lon = -1.3750 },
    { category = "Coastal AShM",      name = "CM-302 (YJ-12B) Coastal Bn #3 (Ghazaouet)",       dbid = 4835, lat = 35.0700, lon = -1.8550 },
    { category = "Coastal AShM",      name = "CM-302 (YJ-12B) Coastal Bn #4 (Algiers West)",    dbid = 4835, lat = 36.7300, lon =  2.9100 },
    { category = "Coastal AShM",      name = "CM-302 (YJ-12B) Coastal Bn #5 (Oran / Arzew)",    dbid = 4835, lat = 35.8100, lon = -0.3200 },
    { category = "Coastal AShM",      name = "CM-302 (YJ-12B) Coastal Bn #6 (Beni Saf East)",   dbid = 4835, lat = 35.3200, lon = -1.2400 },
    { category = "Coastal AShM",      name = "CM-302 (YJ-12B) Coastal Bn #7 (Ghazaouet East)",  dbid = 4835, lat = 35.1200, lon = -1.6800 },
    { category = "Coastal AShM",      name = "CM-302 (YJ-12B) Coastal Bn #8 (Algiers East)",    dbid = 4835, lat = 36.7450, lon =  3.4500 },

    -- --------------------------------------------------------------------------
    -- 9K720 Iskander-E (14 Battalions x 4 TELs = 56 TELs, DBID 2555)
    -- --------------------------------------------------------------------------
    { category = "Iskander-E TBM",    name = "Iskander-E Bn #1 (Béchar North)",         dbid = 2555, lat = 31.6800, lon = -2.2000 },
    { category = "Iskander-E TBM",    name = "Iskander-E Bn #2 (Béchar West)",          dbid = 2555, lat = 31.5900, lon = -2.3500 },
    { category = "Iskander-E TBM",    name = "Iskander-E Bn #3 (Béchar Northwest)",     dbid = 2555, lat = 31.7200, lon = -2.3200 },
    { category = "Iskander-E TBM",    name = "Iskander-E Bn #4 (Béchar South)",         dbid = 2555, lat = 31.5500, lon = -2.1800 },
    { category = "Iskander-E TBM",    name = "Iskander-E Bn #5 (Tindouf East)",         dbid = 2555, lat = 27.7600, lon = -8.1200 },
    { category = "Iskander-E TBM",    name = "Iskander-E Bn #6 (Tindouf West)",         dbid = 2555, lat = 27.6600, lon = -8.2400 },
    { category = "Iskander-E TBM",    name = "Iskander-E Bn #7 (Tindouf North)",        dbid = 2555, lat = 27.8000, lon = -8.2200 },
    { category = "Iskander-E TBM",    name = "Iskander-E Bn #8 (Tindouf South)",        dbid = 2555, lat = 27.6200, lon = -8.1000 },
    { category = "Iskander-E TBM",    name = "Iskander-E Bn #9 (Tlemcen)",              dbid = 2555, lat = 34.9100, lon = -1.5200 },
    { category = "Iskander-E TBM",    name = "Iskander-E Bn #10 (Maghnia)",             dbid = 2555, lat = 34.8400, lon = -1.6500 },
    { category = "Iskander-E TBM",    name = "Iskander-E Bn #11 (Tlemcen North)",       dbid = 2555, lat = 34.9800, lon = -1.4400 },
    { category = "Iskander-E TBM",    name = "Iskander-E Bn #12 (Oran South)",          dbid = 2555, lat = 35.4200, lon = -0.6800 },
    { category = "Iskander-E TBM",    name = "Iskander-E Bn #13 (Sidi Bel Abbès)",      dbid = 2555, lat = 35.3500, lon = -0.5500 },
    { category = "Iskander-E TBM",    name = "Iskander-E Bn #14 (Oran West)",           dbid = 2555, lat = 35.4800, lon = -0.7800 },

    -- --------------------------------------------------------------------------
    -- Geran-2 Saturation Drone Batteries (6 Batteries = 90 Drones, DBID 4712)
    -- --------------------------------------------------------------------------
    { category = "Geran-2 Drones",    name = "Geran-2 Bty #1 (Oran / Ain Temouchent)",  dbid = 4712, lat = 35.4500, lon = -0.8800 },
    { category = "Geran-2 Drones",    name = "Geran-2 Bty #2 (Tlemcen / Sebdou)",       dbid = 4712, lat = 35.0200, lon = -1.5800 },
    { category = "Geran-2 Drones",    name = "Geran-2 Bty #3 (Mecheria)",               dbid = 4712, lat = 33.4800, lon = -0.3400 },
    { category = "Geran-2 Drones",    name = "Geran-2 Bty #4 (Naâma)",                  dbid = 4712, lat = 33.2800, lon = -0.3000 },
    { category = "Geran-2 Drones",    name = "Geran-2 Bty #5 (Béchar)",                 dbid = 4712, lat = 31.5800, lon = -2.4200 },
    { category = "Geran-2 Drones",    name = "Geran-2 Bty #6 (Tindouf)",                dbid = 4712, lat = 27.7500, lon = -8.2800 },

    -- --------------------------------------------------------------------------
    -- Heavy MLRS (20 Batteries x 6 Launchers = 120 Launchers)
    -- --------------------------------------------------------------------------
    { category = "Heavy MLRS",        name = "BM-30 Smerch Bty #1 (Maghnia North)",     dbid = 2831, lat = 34.8900, lon = -1.7000 },
    { category = "Heavy MLRS",        name = "BM-30 Smerch Bty #2 (Maghnia South)",     dbid = 2831, lat = 34.7800, lon = -1.7200 },
    { category = "Heavy MLRS",        name = "BM-30 Smerch Bty #3 (Tlemcen West)",      dbid = 2831, lat = 34.8600, lon = -1.5600 },
    { category = "Heavy MLRS",        name = "BM-30 Smerch Bty #4 (Naâma North)",       dbid = 2831, lat = 33.3400, lon = -0.3800 },
    { category = "Heavy MLRS",        name = "BM-30 Smerch Bty #5 (Mecheria West)",     dbid = 2831, lat = 33.5100, lon = -0.4500 },
    { category = "Heavy MLRS",        name = "BM-30 Smerch Bty #6 (Béchar North)",      dbid = 2831, lat = 31.7400, lon = -2.1600 },
    { category = "Heavy MLRS",        name = "BM-30 Smerch Bty #7 (Béchar South)",      dbid = 2831, lat = 31.5200, lon = -2.2900 },
    { category = "Heavy MLRS",        name = "BM-30 Smerch Bty #8 (Tindouf)",           dbid = 2831, lat = 27.6800, lon = -8.1900 },

    { category = "Heavy MLRS",        name = "SR-5 MLRS Bty #1 (Maghnia)",              dbid = 4427, lat = 34.8300, lon = -1.7400 },
    { category = "Heavy MLRS",        name = "SR-5 MLRS Bty #2 (El Aricha)",            dbid = 4427, lat = 34.2500, lon = -1.2800 },
    { category = "Heavy MLRS",        name = "SR-5 MLRS Bty #3 (Tlemcen South)",        dbid = 4427, lat = 34.7100, lon = -1.4900 },
    { category = "Heavy MLRS",        name = "SR-5 MLRS Bty #4 (Béchar East)",          dbid = 4427, lat = 31.6300, lon = -2.1400 },
    { category = "Heavy MLRS",        name = "SR-5 MLRS Bty #5 (Béchar West)",          dbid = 4427, lat = 31.6400, lon = -2.3800 },
    { category = "Heavy MLRS",        name = "SR-5 MLRS Bty #6 (Beni Ounif)",           dbid = 4427, lat = 32.0400, lon = -1.2600 },
    { category = "Heavy MLRS",        name = "SR-5 MLRS Bty #7 (Tindouf North)",        dbid = 4427, lat = 27.7900, lon = -8.1600 },
    { category = "Heavy MLRS",        name = "SR-5 MLRS Bty #8 (Tindouf West)",         dbid = 4427, lat = 27.6400, lon = -8.2900 },

    { category = "Heavy MLRS",        name = "TOS-1A Bty #1 (Maghnia Border)",          dbid = 4912, lat = 34.8100, lon = -1.7600 },
    { category = "Heavy MLRS",        name = "TOS-1A Bty #2 (Marsat Ben M'Hidi)",       dbid = 4912, lat = 35.0200, lon = -2.1200 },
    { category = "Heavy MLRS",        name = "TOS-1A Bty #3 (Beni Ounif Border)",       dbid = 4912, lat = 32.0600, lon = -1.2200 },
    { category = "Heavy MLRS",        name = "TOS-1A Bty #4 (Kenadsa / Béchar)",        dbid = 4912, lat = 31.5600, lon = -2.4100 },

    -- --------------------------------------------------------------------------
    -- Strategic EW / Jamming & Long-Range IADS Radars (16 Sites)
    -- --------------------------------------------------------------------------
    { category = "EW / Jamming",      name = "Krasukha-4 EW #1 (Oran)",                 dbid = 2483, lat = 35.6600, lon = -0.7700 },
    { category = "EW / Jamming",      name = "Krasukha-4 EW #2 (Tlemcen)",              dbid = 2483, lat = 34.9100, lon = -1.3700 },
    { category = "EW / Jamming",      name = "Krasukha-4 EW #3 (Algiers)",              dbid = 2483, lat = 36.5800, lon =  2.8600 },
    { category = "EW / Jamming",      name = "Murmansk-BN EW #1 (Sidi Bel Abbès)",      dbid = 4205, lat = 35.2200, lon = -0.6600 },
    { category = "EW / Jamming",      name = "Murmansk-BN EW #2 (Béchar)",              dbid = 4205, lat = 31.6700, lon = -2.2800 },

    { category = "IADS & Coastal Radar", name = "Rezonans-NE OTH #1 (Oran Highlands)",    dbid = 3320, lat = 35.5100, lon = -0.4500 },
    { category = "IADS & Coastal Radar", name = "Rezonans-NE OTH #2 (Algiers Highlands)", dbid = 3320, lat = 36.4400, lon =  2.9500 },
    { category = "IADS & Coastal Radar", name = "Nebo SVU Radar #1 (Oran)",               dbid = 3593, lat = 35.6800, lon = -0.6900 },
    { category = "IADS & Coastal Radar", name = "Nebo SVU Radar #2 (Tlemcen)",            dbid = 3593, lat = 34.9600, lon = -1.4000 },
    { category = "IADS & Coastal Radar", name = "Nebo SVU Radar #3 (Tindouf)",            dbid = 3593, lat = 27.7100, lon = -8.1900 },
    { category = "IADS & Coastal Radar", name = "Big Bird C Radar #1 (Oran)",             dbid = 2028, lat = 35.6400, lon = -0.7200 },
    { category = "IADS & Coastal Radar", name = "Big Bird C Radar #2 (Algiers)",          dbid = 2028, lat = 36.6400, lon =  3.0900 },
    { category = "IADS & Coastal Radar", name = "Snow Drift Radar #1 (Oran)",             dbid = 3139, lat = 35.6880, lon = -0.7900 },
    { category = "IADS & Coastal Radar", name = "Snow Drift Radar #2 (Tlemcen)",          dbid = 3139, lat = 34.9200, lon = -1.3800 },
    { category = "IADS & Coastal Radar", name = "Mys-M1E Coastal Radar #1 (Oran)",        dbid = 3064, lat = 35.6950, lon = -0.8250 },
    { category = "IADS & Coastal Radar", name = "Mys-M1E Coastal Radar #2 (Beni Saf)",    dbid = 3064, lat = 35.2800, lon = -1.3650 },
}

-- ------------------------------------------------------------------------------
-- Helpers
-- ------------------------------------------------------------------------------
local function EnsureSide(sideName)
    local sides = VP_GetSides() or {}
    for _, s in ipairs(sides) do
        local name = type(s) == "table" and s.name or tostring(s)
        if name == sideName then
            return true
        end
    end
    print("[ALGERIA AD/FIRES] Creating missing side '" .. sideName .. "'...")
    local ok = pcall(function()
        ScenEdit_AddSide({ name = sideName })
    end)
    if not ok then
        pcall(function()
            ScenEdit_AddSide({ side = sideName })
        end)
    end
    return true
end

local function IndexExistingFacilities(sideName)
    local byName = {}
    local sideObj = VP_GetSide({ side = sideName })
    if not sideObj then return byName end

    local list = nil
    if sideObj.unitsBy then
        local ok, res = pcall(function() return sideObj:unitsBy("Facility") end)
        if ok and type(res) == "table" then list = res end
    end
    if not list and sideObj.units then
        list = {}
        for _, u in ipairs(sideObj.units) do
            if type(u) == "table" and u.name then
                table.insert(list, u)
            end
        end
    end
    if list then
        for _, desc in ipairs(list) do
            if desc.name then
                byName[desc.name:lower()] = desc.guid or true
            end
        end
    end
    return byName
end

-- ------------------------------------------------------------------------------
-- Main Execution
-- ------------------------------------------------------------------------------
local function RunInit()
    print("==============================================================================")
    print("[ENTRE DOS TIERRAS] Initializing AD, Coastal & Fires for Side: " .. SIDE_NAME)
    print("==============================================================================")

    EnsureSide(SIDE_NAME)
    local existing = IndexExistingFacilities(SIDE_NAME)

    local created = 0
    local skipped = 0
    local failed = 0
    local catCounts = {}
    local catOrder = {}

    for _, fac in ipairs(FACILITIES) do
        if not catCounts[fac.category] then
            catCounts[fac.category] = { created = 0, skipped = 0, failed = 0 }
            table.insert(catOrder, fac.category)
        end

        if existing[fac.name:lower()] then
            print(string.format("[ALGERIA AD/FIRES] SKIP (already exists): %s", fac.name))
            skipped = skipped + 1
            catCounts[fac.category].skipped = catCounts[fac.category].skipped + 1
        else
            local okFac, unit = pcall(function()
                return ScenEdit_AddUnit({
                    side = SIDE_NAME,
                    type = "Facility",
                    dbid = fac.dbid,
                    name = fac.name,
                    latitude = fac.lat,
                    longitude = fac.lon
                })
            end)

            if okFac and unit and unit.guid then
                created = created + 1
                catCounts[fac.category].created = catCounts[fac.category].created + 1
                existing[fac.name:lower()] = unit.guid
                print(string.format("[ALGERIA AD/FIRES] Created [%s]: %s (DBID %d) at %.4f, %.4f -> %s",
                    fac.category, fac.name, fac.dbid, fac.lat, fac.lon, unit.guid))
            else
                failed = failed + 1
                catCounts[fac.category].failed = catCounts[fac.category].failed + 1
                print(string.format("[ALGERIA AD/FIRES] ERROR spawning '%s' (DBID %d at %.4f, %.4f): %s",
                    fac.name, fac.dbid, fac.lat, fac.lon, tostring(unit)))
            end
        end
    end

    print("------------------------------------------------------------------------------")
    for _, cat in ipairs(catOrder) do
        local c = catCounts[cat]
        print(string.format("[ALGERIA AD/FIRES]   %-22s -> created=%d, skipped=%d, failed=%d",
            cat, c.created, c.skipped, c.failed))
    end
    print(string.format("[ALGERIA AD/FIRES] Total Complete: created=%d, skipped=%d, failed=%d (Defined=%d)",
        created, skipped, failed, #FACILITIES))
    print("==============================================================================")
end

RunInit()
