-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) - SPANISH ARMED FORCES AVIATION MUNITIONS & STORES
-- SCRIPT: AIRBASE & SHIPBOARD AVIATION MAGAZINE PROVISIONING v4
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Authoritative Source: ORBAT.md (End-2028) & DB3K v519 Loadout Requirements
--
-- Features:
--   1. Idempotent: Computes (targetQty - existingQty) across each unit's aviation
--      magazines and adds only the missing delta. Safe to re-run repeatedly.
--   2. Complete Loadout Coverage: Includes all required A2A missiles, standoff
--      PGMs/AShMs, bombs, rockets, gun rounds, torpedoes, sonobuoys, drop/ferry
--      tanks, targeting/FLIR/recon/EW pods, buddy refueling stores, & troop/cargo.
--   3. Strict Aviation Magazine Filtering: Targets only verified aviation mags
--      (1185 Munitions, 1375 Carrier, 1302/342 Helo, 1371 AOR) — never deck mounts.
--   4. Note: Melilla Forward Airfield (0 aircraft) and BAMs P-45..P-48 (Skeldar-only
--      with 0 weapon loadouts) have no aviation munitions to stock.
-- ==============================================================================

local SIDE = "Spain"

-- Verified DB3K v519 Aviation Magazine DBIDs (>= 2500 capacity)
local AV_MAG_DBIDS = {
    [1185] = true, -- Airfield / Ammo Bunker Munitions (10,000)
    [1375] = true, -- Carrier Magazine (10,000)
    [1302] = true, -- Helicopter Magazine (10,000)
    [342]  = true, -- Helicopter Magazine (10,000)
    [1371] = true, -- AOR Munitions (10,000)
    [1504] = true, -- Helicopter Magazine (10,000)
    [1612] = true, -- Helicopter Magazine (2,500)
    [212]  = true, -- Helicopter Magazine (10,000)
}

-- ==============================================================================
-- TARGETS & END-2028 REALISTIC STOCKPILES (DB3K v519 DataWeapon IDs)
-- ==============================================================================
local STOCKPILES = {
    -- --------------------------------------------------------------------------
    -- AIRBASES (10 Single-Unit Airfields with Aircraft)
    -- --------------------------------------------------------------------------
    {
        name = "Morón AB (Ala 11)",
        kind = "Airbase",
        -- 36x Typhoon (10x 3804, 7x 3805, 15x 3229, 4x 3629), 2x P-8A, 3x CN-235MPA, 4x MQ-9B SeaGuardian
        items = {
            -- Eurofighter Typhoon A2A (Meteor for 19x T2/T2B; AIM-120C-5 for 17x T1/T1B)
            { dbid = 961,  qty = 76,  label = "Meteor BVRAAM" },
            { dbid = 718,  qty = 120, label = "AIM-120C-7 AMRAAM" },
            { dbid = 897,  qty = 72,  label = "AIM-120C-5 AMRAAM P3I.2" },
            { dbid = 1129, qty = 130, label = "AIM-2000A IRIS-T" },
            -- Eurofighter Typhoon A2G
            { dbid = 2257, qty = 60,  label = "GBU-48/B Paveway II GPS/LGB" },
            { dbid = 1924, qty = 60,  label = "GBU-16B/B Paveway II LGB" },
            { dbid = 466,  qty = 24,  label = "GBU-24/B BPG-2000 Penetrator" },
            { dbid = 1920, qty = 24,  label = "GBU-10E/B Paveway II LGB" },
            { dbid = 1814, qty = 120, label = "Mk82 500lb LDGP" },
            { dbid = 1925, qty = 80,  label = "Mk83 1000lb LDGP" },
            -- Eurofighter Required Stores & Pods
            { dbid = 963,  qty = 136, label = "1000L Drop Tank (Typhoon)" },
            { dbid = 1293, qty = 36,  label = "Litening III/EF FLIR/Laser Pod" },
            -- P-8A + MQ-9B SeaGuardian + CN-235MPA ASW / ASuW
            { dbid = 902,  qty = 24,  label = "Mk54 LHT Mod 0 Torpedo" },
            { dbid = 3255, qty = 12,  label = "Mk54 HAAWC Mod 0" },
            { dbid = 1647, qty = 12,  label = "Mk46 NEARTIP Mod 5 Torpedo" },
            { dbid = 1840, qty = 12,  label = "AGM-84D Harpoon IC" },
            { dbid = 2378, qty = 8,   label = "AGM-158C LRASM" },
            { dbid = 452,  qty = 8,   label = "AGM-84K SLAM-ER ATA" },
            { dbid = 3825, qty = 6,   label = "AN/ALE-55 FOTD Towed Decoy" },
            { dbid = 2496, qty = 600, label = "AN/SSQ-53F DIFAR Sonobuoy" },
            { dbid = 2482, qty = 300, label = "AN/SSQ-62E DICASS Sonobuoy" },
            { dbid = 1939, qty = 160, label = "AN/SSQ-77B VLAD Sonobuoy" },
            { dbid = 2475, qty = 40,  label = "AN/SSQ-36 BT Sonobuoy" },
            { dbid = 2478, qty = 400, label = "AN/SSQ-53E DIFAR Sonobuoy" },
            { dbid = 2481, qty = 160, label = "AN/SSQ-62D DICASS Sonobuoy" },
        },
    },
    {
        name = "Albacete AB (Ala 14)",
        kind = "Airbase",
        -- 32x Eurofighter Typhoon (16x 3229, 2x 3629, 10x 5507, 4x 5508)
        items = {
            { dbid = 961,  qty = 100, label = "Meteor BVRAAM" },
            { dbid = 718,  qty = 110, label = "AIM-120C-7 AMRAAM" },
            { dbid = 1129, qty = 120, label = "AIM-2000A IRIS-T" },
            { dbid = 3925, qty = 24,  label = "Marte ER AShM" },
            { dbid = 2257, qty = 60,  label = "GBU-48/B Paveway II GPS/LGB" },
            { dbid = 1924, qty = 60,  label = "GBU-16B/B Paveway II LGB" },
            { dbid = 466,  qty = 24,  label = "GBU-24/B BPG-2000 Penetrator" },
            { dbid = 1920, qty = 24,  label = "GBU-10E/B Paveway II LGB" },
            { dbid = 1814, qty = 120, label = "Mk82 500lb LDGP" },
            { dbid = 1925, qty = 80,  label = "Mk83 1000lb LDGP" },
            { dbid = 963,  qty = 120, label = "1000L Drop Tank (Typhoon)" },
            { dbid = 1293, qty = 32,  label = "Litening III/EF FLIR/Laser Pod" },
        },
    },
    {
        name = "Torrejón AB (Ala 12 / 45 Grupo)",
        kind = "Airbase",
        -- 30x EF-18M Hornet (7029), 3x A330-200 MRTT (1850)
        items = {
            -- EF-18M Standoff / SEAD / ASuW / A2A
            { dbid = 489,  qty = 16,  label = "Taurus KEPD 350P ALCM" },
            { dbid = 650,  qty = 24,  label = "AGM-88B HARM" },
            { dbid = 1840, qty = 16,  label = "AGM-84D Harpoon IC" },
            { dbid = 718,  qty = 80,  label = "AIM-120C-7 AMRAAM" },
            { dbid = 446,  qty = 40,  label = "AIM-120B AMRAAM" },
            { dbid = 1129, qty = 110, label = "AIM-2000A IRIS-T" },
            -- EF-18M Tactical A2G
            { dbid = 2257, qty = 60,  label = "GBU-48/B Paveway II GPS/LGB" },
            { dbid = 1924, qty = 60,  label = "GBU-16B/B Paveway II LGB" },
            { dbid = 466,  qty = 24,  label = "GBU-24/B BPG-2000 Penetrator" },
            { dbid = 1920, qty = 24,  label = "GBU-10E/B Paveway II LGB" },
            { dbid = 1765, qty = 32,  label = "AGM-65G Maverick IR" },
            { dbid = 1814, qty = 120, label = "Mk82 500lb LDGP" },
            { dbid = 1839, qty = 40,  label = "Mk84 2000lb LDGP" },
            { dbid = 1498, qty = 36,  label = "Mk20 Rockeye II Cluster" },
            -- EF-18M Required Tanks & Pods (Ala 12)
            { dbid = 1522, qty = 120, label = "330 USG Drop Tank (Hornet)" },
            { dbid = 803,  qty = 30,  label = "Litening II FLIR/Laser Pod" },
            { dbid = 1200, qty = 8,   label = "RECCELITE IR Recon Pod" },
            -- A330-200 MRTT Transport Stores
            { dbid = 2189, qty = 6,   label = "Cargo (No Drop, 45t)" },
            { dbid = 2589, qty = 6,   label = "Cargo (No Drop, 20t)" },
            { dbid = 2612, qty = 6,   label = "Cargo (No Drop, 10t)" },
            { dbid = 2624, qty = 600, label = "Passengers (A330)" },
        },
    },
    {
        name = "Zaragoza AB (Ala 15 / Ala 31)",
        kind = "Airbase",
        -- 30x EF-18M Hornet (7029), 18x A400M Atlas (1419)
        items = {
            -- EF-18M Standoff / SEAD / ASuW / A2A
            { dbid = 489,  qty = 16,  label = "Taurus KEPD 350P ALCM" },
            { dbid = 650,  qty = 24,  label = "AGM-88B HARM" },
            { dbid = 1840, qty = 16,  label = "AGM-84D Harpoon IC" },
            { dbid = 718,  qty = 80,  label = "AIM-120C-7 AMRAAM" },
            { dbid = 446,  qty = 40,  label = "AIM-120B AMRAAM" },
            { dbid = 1129, qty = 110, label = "AIM-2000A IRIS-T" },
            -- EF-18M Tactical A2G
            { dbid = 2257, qty = 60,  label = "GBU-48/B Paveway II GPS/LGB" },
            { dbid = 1924, qty = 60,  label = "GBU-16B/B Paveway II LGB" },
            { dbid = 466,  qty = 24,  label = "GBU-24/B BPG-2000 Penetrator" },
            { dbid = 1920, qty = 24,  label = "GBU-10E/B Paveway II LGB" },
            { dbid = 1765, qty = 32,  label = "AGM-65G Maverick IR" },
            { dbid = 1814, qty = 120, label = "Mk82 500lb LDGP" },
            { dbid = 1839, qty = 40,  label = "Mk84 2000lb LDGP" },
            { dbid = 1498, qty = 36,  label = "Mk20 Rockeye II Cluster" },
            -- EF-18M Required Tanks & Pods (Ala 15)
            { dbid = 1522, qty = 120, label = "330 USG Drop Tank (Hornet)" },
            { dbid = 803,  qty = 30,  label = "Litening II FLIR/Laser Pod" },
            { dbid = 1200, qty = 8,   label = "RECCELITE IR Recon Pod" },
            -- A400M Tanker / Airlift Stores
            { dbid = 1891, qty = 18,  label = "Generic Buddy Store (A400M Pods)" },
            { dbid = 696,  qty = 600, label = "Paratroopers" },
            { dbid = 2587, qty = 12,  label = "Cargo (No Drop, 37t)" },
            { dbid = 2588, qty = 18,  label = "Cargo (No Drop, 30t)" },
            { dbid = 2589, qty = 18,  label = "Cargo (No Drop, 20t)" },
            { dbid = 2595, qty = 12,  label = "Cargo (Air Drop, 20t)" },
            { dbid = 2856, qty = 12,  label = "Cargo (Air Drop, 25t)" },
        },
    },
    {
        name = "Gando AB (Ala 46)",
        kind = "Airbase",
        -- 16x Eurofighter Typhoon T3A (14x 3229, 2x 3629)
        items = {
            { dbid = 961,  qty = 48,  label = "Meteor BVRAAM" },
            { dbid = 718,  qty = 52,  label = "AIM-120C-7 AMRAAM" },
            { dbid = 1129, qty = 60,  label = "AIM-2000A IRIS-T" },
            { dbid = 2257, qty = 36,  label = "GBU-48/B Paveway II GPS/LGB" },
            { dbid = 1924, qty = 36,  label = "GBU-16B/B Paveway II LGB" },
            { dbid = 466,  qty = 16,  label = "GBU-24/B BPG-2000 Penetrator" },
            { dbid = 1920, qty = 16,  label = "GBU-10E/B Paveway II LGB" },
            { dbid = 1814, qty = 80,  label = "Mk82 500lb LDGP" },
            { dbid = 1925, qty = 48,  label = "Mk83 1000lb LDGP" },
            { dbid = 963,  qty = 64,  label = "1000L Drop Tank (Typhoon)" },
            { dbid = 1293, qty = 16,  label = "Litening III/EF FLIR/Laser Pod" },
        },
    },
    {
        name = "NAS Rota",
        kind = "Airbase",
        -- 2x P-8A, 12x F-35B, 6x AV-8B+ Reserve, 16x MH-60R
        items = {
            -- F-35B Munitions
            { dbid = 51,   qty = 60,  label = "AIM-120D AMRAAM" },
            { dbid = 945,  qty = 36,  label = "AIM-9X Sidewinder" },
            { dbid = 2780, qty = 24,  label = "AIM-9X-2 Sidewinder Blk II" },
            { dbid = 2855, qty = 120, label = "GBU-53/B StormBreaker SDB-II" },
            { dbid = 3588, qty = 24,  label = "AGM-88G AARGM-ER" },
            { dbid = 72,   qty = 36,  label = "GBU-32(V)2/B JDAM (Mk83)" },
            { dbid = 1906, qty = 48,  label = "GBU-12D/B Paveway II LGB" },
            { dbid = 2061, qty = 48,  label = "GBU-49/B Paveway II GPS/LGB" },
            { dbid = 1718, qty = 84,  label = "25mm GAU-22/A Gun Pod Bursts" },
            -- AV-8B+ Harrier II+ Reserve Munitions, Pods & Tanks
            { dbid = 446,  qty = 16,  label = "AIM-120B AMRAAM" },
            { dbid = 464,  qty = 24,  label = "AIM-9JULI Sidewinder" },
            { dbid = 1721, qty = 24,  label = "GBU-38(V)2/B JDAM" },
            { dbid = 1875, qty = 16,  label = "AGM-65E Maverick Laser" },
            { dbid = 1874, qty = 16,  label = "AGM-65F Maverick IR" },
            { dbid = 1814, qty = 48,  label = "Mk82 500lb LDGP" },
            { dbid = 1925, qty = 24,  label = "Mk83 1000lb LDGP" },
            { dbid = 1498, qty = 16,  label = "Mk20 Rockeye II Cluster" },
            { dbid = 1522, qty = 18,  label = "330 USG Drop Tank (Harrier)" },
            { dbid = 771,  qty = 6,   label = "AN/AAQ-28(V)1 Litening II Pod" },
            { dbid = 1783, qty = 6,   label = "AN/ALQ-164 DECM Pod" },
            -- P-8A + MH-60R ASW / ASuW / Utility
            { dbid = 902,  qty = 20,  label = "Mk54 LHT Mod 0 Torpedo" },
            { dbid = 3255, qty = 10,  label = "Mk54 HAAWC Mod 0" },
            { dbid = 1840, qty = 8,   label = "AGM-84D Harpoon IC" },
            { dbid = 3825, qty = 4,   label = "AN/ALE-55 FOTD Towed Decoy" },
            { dbid = 1158, qty = 40,  label = "Mk46 NEARTIP Mod 5A(S)" },
            { dbid = 617,  qty = 96,  label = "AGM-114M Hellfire II" },
            { dbid = 2597, qty = 140, label = "AGR-19A APKWS II 70mm Rocket" },
            { dbid = 202,  qty = 32,  label = "120 USG Drop Tank (MH-60R)" },
            { dbid = 2496, qty = 600, label = "AN/SSQ-53F DIFAR Sonobuoy" },
            { dbid = 2482, qty = 300, label = "AN/SSQ-62E DICASS Sonobuoy" },
            { dbid = 1939, qty = 160, label = "AN/SSQ-77B VLAD Sonobuoy" },
            { dbid = 801,  qty = 60,  label = "Troopers (MH-60R)" },
            { dbid = 752,  qty = 12,  label = "Cargo (Air Drop, 2t)" },
            { dbid = 2559, qty = 12,  label = "Cargo (Air Drop, 3t)" },
        },
    },
    {
        name = "San Javier AB (Cartagena)",
        kind = "Airbase",
        -- 3x CN-235MPA Persuader
        items = {
            { dbid = 1647, qty = 18,  label = "Mk46 NEARTIP Mod 5 Torpedo" },
            { dbid = 2478, qty = 600, label = "AN/SSQ-53E DIFAR Sonobuoy" },
            { dbid = 2481, qty = 240, label = "AN/SSQ-62D DICASS Sonobuoy" },
        },
    },
    {
        name = "Talavera la Real AB (Ala 23)",
        kind = "Airbase",
        -- 4x MQ-9B SkyGuardian
        items = {
            { dbid = 2736, qty = 64, label = "AGM-114R Hellfire II" },
            { dbid = 93,   qty = 24, label = "GBU-38(V)1/B JDAM (Mk82)" },
            { dbid = 2260, qty = 24, label = "GBU-54(V)2/B LJDAM (Mk82)" },
            { dbid = 1906, qty = 24, label = "GBU-12D/B Paveway II LGB" },
        },
    },
    {
        name = "Almagro Heliport (FAMET BHELA I)",
        kind = "Airbase",
        -- 18x HA-28 Tigre HAD-E
        items = {
            { dbid = 546,  qty = 160, label = "Spike ER ATGM" },
            { dbid = 3116, qty = 56,  label = "Mistral 2 ATAM" },
            { dbid = 1929, qty = 960, label = "HYDRA 70mm Rocket" },
            { dbid = 3115, qty = 36,  label = "367L Ferry Tank (Tigre)" },
        },
    },
    {
        name = "Colmenar Viejo Heliport (FAMET BHELTRA V)",
        kind = "Airbase",
        -- 17x CH-47F Chinook
        items = {
            { dbid = 801,  qty = 600, label = "Troopers (Chinook)" },
            { dbid = 2121, qty = 24,  label = "Cargo (Air Drop, 4t)" },
            { dbid = 2620, qty = 24,  label = "Cargo (Air Drop, 10t)" },
        },
    },

    -- --------------------------------------------------------------------------
    -- SHIPS WITH ARMED / ASW / LIFT AIRCRAFT (18 Hulls)
    -- (BAMs P-45..P-48 carry only unarmed Skeldar V-200 UAVs and are omitted)
    -- --------------------------------------------------------------------------
    {
        name = "L-61 Juan Carlos I",
        kind = "Ship",
        -- 12x F-35B, 2x MH-60R, 2x NH90 TTH
        items = {
            { dbid = 51,   qty = 40,  label = "AIM-120D AMRAAM" },
            { dbid = 945,  qty = 24,  label = "AIM-9X Sidewinder" },
            { dbid = 2780, qty = 16,  label = "AIM-9X-2 Sidewinder Blk II" },
            { dbid = 2855, qty = 64,  label = "GBU-53/B StormBreaker SDB-II" },
            { dbid = 3588, qty = 16,  label = "AGM-88G AARGM-ER" },
            { dbid = 72,   qty = 24,  label = "GBU-32(V)2/B JDAM (Mk83)" },
            { dbid = 1906, qty = 32,  label = "GBU-12D/B Paveway II LGB" },
            { dbid = 2061, qty = 32,  label = "GBU-49/B Paveway II GPS/LGB" },
            { dbid = 1718, qty = 56,  label = "25mm GAU-22/A Gun Pod Bursts" },
            { dbid = 1158, qty = 12,  label = "Mk46 NEARTIP Mod 5A(S)" },
            { dbid = 617,  qty = 32,  label = "AGM-114M Hellfire II" },
            { dbid = 2597, qty = 56,  label = "AGR-19A APKWS II 70mm Rocket" },
            { dbid = 2496, qty = 128, label = "AN/SSQ-53F DIFAR Sonobuoy" },
            { dbid = 2482, qty = 64,  label = "AN/SSQ-62E DICASS Sonobuoy" },
            { dbid = 202,  qty = 4,   label = "120 USG Drop Tank (MH-60R)" },
            { dbid = 801,  qty = 120, label = "Troopers" },
            { dbid = 2121, qty = 6,   label = "Cargo (Air Drop, 4t)" },
            { dbid = 2558, qty = 6,   label = "Cargo (Air Drop, 2.5t)" },
            { dbid = 752,  qty = 4,   label = "Cargo (Air Drop, 2t)" },
            { dbid = 2559, qty = 4,   label = "Cargo (Air Drop, 3t)" },
        },
    },
    {
        name = "L-51 Galicia",
        kind = "Ship",
        -- 2x NH90 TTH, 1x SH-60F
        items = {
            { dbid = 801,  qty = 100, label = "Troopers" },
            { dbid = 2121, qty = 6,   label = "Cargo (Air Drop, 4t)" },
            { dbid = 2558, qty = 6,   label = "Cargo (Air Drop, 2.5t)" },
            { dbid = 202,  qty = 4,   label = "120 USG Drop Tank (SH-60F)" },
            { dbid = 752,  qty = 4,   label = "Cargo (Air Drop, 2t)" },
            { dbid = 2559, qty = 4,   label = "Cargo (Air Drop, 3t)" },
        },
    },
    {
        name = "L-52 Castilla",
        kind = "Ship",
        -- 2x NH90 TTH, 1x SH-60F
        items = {
            { dbid = 801,  qty = 100, label = "Troopers" },
            { dbid = 2121, qty = 6,   label = "Cargo (Air Drop, 4t)" },
            { dbid = 2558, qty = 6,   label = "Cargo (Air Drop, 2.5t)" },
            { dbid = 202,  qty = 4,   label = "120 USG Drop Tank (SH-60F)" },
            { dbid = 752,  qty = 4,   label = "Cargo (Air Drop, 2t)" },
            { dbid = 2559, qty = 4,   label = "Cargo (Air Drop, 3t)" },
        },
    },
    {
        name = "A-14 Patiño",
        kind = "Ship",
        -- 2x SH-60F Ocean Hawk
        items = {
            { dbid = 202,  qty = 4, label = "120 USG Drop Tank (SH-60F)" },
            { dbid = 752,  qty = 6, label = "Cargo (Air Drop, 2t)" },
            { dbid = 2559, qty = 6, label = "Cargo (Air Drop, 3t)" },
        },
    },
    {
        name = "A-15 Cantabria",
        kind = "Ship",
        -- 2x SH-60F Ocean Hawk
        items = {
            { dbid = 202,  qty = 4, label = "120 USG Drop Tank (SH-60F)" },
            { dbid = 752,  qty = 6, label = "Cargo (Air Drop, 2t)" },
            { dbid = 2559, qty = 6, label = "Cargo (Air Drop, 3t)" },
        },
    },
}

-- 12 Frigates each embarking 1x MH-60R Seahawk
local MH60R_FRIGATE_ITEMS = {
    { dbid = 1158, qty = 8,  label = "Mk46 NEARTIP Mod 5A(S)" },
    { dbid = 617,  qty = 16, label = "AGM-114M Hellfire II" },
    { dbid = 2597, qty = 28, label = "AGR-19A APKWS II 70mm Rocket" },
    { dbid = 2496, qty = 80, label = "AN/SSQ-53F DIFAR Sonobuoy" },
    { dbid = 2482, qty = 40, label = "AN/SSQ-62E DICASS Sonobuoy" },
    { dbid = 202,  qty = 2,  label = "120 USG Drop Tank (MH-60R)" },
    { dbid = 801,  qty = 12, label = "Troopers" },
    { dbid = 752,  qty = 2,  label = "Cargo (Air Drop, 2t)" },
    { dbid = 2559, qty = 2,  label = "Cargo (Air Drop, 3t)" },
}

for _, shipName in ipairs({
    "F-101 Álvaro de Bazán",
    "F-102 Almirante Juan de Borbón",
    "F-103 Blas de Lezo",
    "F-104 Méndez Núñez",
    "F-105 Cristóbal Colón",
    "F-111 Bonifaz",
    "F-112 Roger de Lauria",
    "F-81 Santa María",
    "F-82 Victoria",
    "F-83 Numancia",
    "F-86 Canarias",
    "F-85 Navarra",
}) do
    table.insert(STOCKPILES, { name = shipName, kind = "Ship", items = MH60R_FRIGATE_ITEMS })
end

-- 4 BAMs each embarking 1x AB.212 ASW
local AB212_BAM_ITEMS = {
    { dbid = 1647, qty = 4, label = "Mk46 NEARTIP Mod 5 Torpedo" },
}

for _, bamName in ipairs({
    "P-41 Meteoro",
    "P-42 Rayo",
    "P-43 Relámpago",
    "P-44 Tornado",
}) do
    table.insert(STOCKPILES, { name = bamName, kind = "Ship", items = AB212_BAM_ITEMS })
end

-- ==============================================================================
-- HELPERS (Idempotent, CMO_Intellisense-Clean)
-- ==============================================================================
---@param tbl any
---@param key string
local function SafeField(tbl, key)
    if tbl == nil then return nil end
    local ok, val = pcall(function() return tbl[key] end)
    if ok then return val end
    return nil
end

local function CollectAviationMagsForUnit(unitObj, outList)
    if unitObj == nil then return end
    local mags = unitObj.magazines or {}
    for _, m in ipairs(mags) do
        local mDbid = tonumber(m.mag_dbid)
        local mGuid = SafeField(m, "mag_guid") or SafeField(m, "mag_GUID")
        if mDbid and AV_MAG_DBIDS[mDbid] and mGuid then
            table.insert(outList, {
                unitGuid = unitObj.guid,
                magGuid = mGuid,
                magObj = m,
            })
        end
    end
end

local function ResolveTargetMags(sideName, targetName)
    local result = {}
    local ok, u = pcall(ScenEdit_GetUnit, { side = sideName, name = targetName })
    if ok and u ~= nil then
        CollectAviationMagsForUnit(u, result)
        local memberGuids = SafeField(u, "unitlist") or (u.group and SafeField(u.group, "unitlist"))
        if type(memberGuids) == "table" and #result == 0 then
            for _, g in ipairs(memberGuids) do
                local okM, mu = pcall(ScenEdit_GetUnit, { guid = g })
                if okM and mu ~= nil then CollectAviationMagsForUnit(mu, result) end
            end
        end
    end

    if #result == 0 then
        local okS, sideObj = pcall(VP_GetSide, { side = sideName })
        if okS and sideObj ~= nil then
            local list = {}
            local okL, res = pcall(function() return sideObj:unitsBy("Facility") end)
            if okL and type(res) == "table" then list = res end
            for _, item in ipairs(list) do
                local okU, fu = pcall(ScenEdit_GetUnit, { guid = item.guid })
                if okU and fu ~= nil and fu.group and fu.group.name == targetName then
                    CollectAviationMagsForUnit(fu, result)
                end
            end
        end
    end
    return result
end

local function GetExistingWeaponCount(magList, wpnDbid)
    local total = 0
    local perMag = {}
    for idx, magInfo in ipairs(magList) do
        local c = 0
        local wl = magInfo.magObj.mag_weapons or {}
        for _, w in ipairs(wl) do
            if tonumber(w.wpn_dbid) == wpnDbid then
                c = c + (tonumber(w.wpn_current) or 0)
            end
        end
        perMag[idx] = c
        total = total + c
    end
    return total, perMag
end

-- ==============================================================================
-- EXECUTION
-- ==============================================================================
local targetsProvisioned, targetsMissing, addedUnits = 0, 0, 0

for _, target in ipairs(STOCKPILES) do
    local magList = ResolveTargetMags(SIDE, target.name)
    if #magList == 0 then
        targetsMissing = targetsMissing + 1
        print(string.format("[SPAIN MUNITIONS WARNING] No aviation magazine found for '%s'", target.name))
    else
        targetsProvisioned = targetsProvisioned + 1
        local nMags = #magList
        for _, item in ipairs(target.items) do
            local existingQty, perMag = GetExistingWeaponCount(magList, item.dbid)
            local delta = item.qty - existingQty
            if delta > 0 then
                local baseShare = math.floor(delta / nMags)
                local rem = delta % nMags
                for i, magInfo in ipairs(magList) do
                    local share = baseShare + (i <= rem and 1 or 0)
                    if share > 0 then
                        local okAdd = pcall(ScenEdit_AddWeaponToUnitMagazine, {
                            side = SIDE,
                            guid = magInfo.unitGuid,
                            mag_guid = magInfo.magGuid,
                            wpn_dbid = item.dbid,
                            number = share,
                            max_cap = math.max((perMag[i] or 0) + share, 100),
                        })
                        if okAdd then addedUnits = addedUnits + share end
                    end
                end
            end
        end
    end
end

print(string.format(
    "[SPAIN MUNITIONS INIT v2] Targets stocked: %d | Missing: %d | Munition/store items added: %d",
    targetsProvisioned, targetsMissing, addedUnits
))
