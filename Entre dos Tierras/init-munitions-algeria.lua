-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) - ALGERIAN AAF & ANP AVIATION MUNITIONS & STORES
-- SCRIPT: AIRBASE & SHIPBOARD AVIATION MAGAZINE PROVISIONING v2
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Authoritative Source: ORBAT.md (End-2028) & DB3K v519 Loadout Requirements
--
-- Features:
--   1. Idempotent: Computes (targetQty - existingQty) across all Ammo Bunkers at
--      each composite airbase group (3x 10,000-cap bunkers = 30,000) or each ship's
--      aviation magazine, and adds only the missing delta.
--   2. Complete Loadout Coverage: Includes all required Russian/Chinese A2A
--      missiles, SEAD/ASuW/strike missiles, UMPK/UMPB/KAB/FAB bombs, UCAV munitions,
--      ferry/drop tanks, Damocles/T220/APK-9/SAP-14/L-080/L-086/BKR-3 pods, & buddy.
--   3. Strict Aviation Magazine Filtering: Excludes 1298 Yu-7 [External Tubes] on
--      C28A/Type 056A corvettes and all deck mounts/decoys.
--   4. Note: Boufarik AB (Il-78 Midas / Il-20M Coot A) has 0 weapon loadouts.
-- ==============================================================================

local SIDE = "Algeria"

-- Verified DB3K v519 Aviation Magazine DBIDs (excludes 1298 Yu-7 Tubes!)
local AV_MAG_DBIDS = {
    [1185] = true, -- Ammo Bunker Munitions (10,000 each x3 = 30,000/base)
    [1375] = true, -- Carrier Magazine (10,000)
    [1302] = true, -- Helicopter Magazine (10,000)
    [342]  = true, -- Helicopter Magazine (10,000)
    [1371] = true, -- Munitions (10,000)
    [1504] = true, -- Helicopter Magazine (10,000)
    [1612] = true, -- Helicopter Magazine (2,500)
    [212]  = true, -- Helicopter Magazine (10,000)
}

-- ==============================================================================
-- TARGETS & END-2028 REALISTIC STOCKPILES (DB3K v519 DataWeapon IDs)
-- ==============================================================================
local STOCKPILES = {
    -- --------------------------------------------------------------------------
    -- COMPOSITE AIRBASES (10 Combat Airbases)
    -- --------------------------------------------------------------------------
    {
        name = "Bousfer AB (Oran)",
        kind = "Airbase",
        -- 18x Su-30MKA, 12x Su-35S, 24x MiG-29M2, 6x Wing Loong II, 6x Orion-E
        items = {
            -- A2A Missiles
            { dbid = 273,  qty = 140, label = "AA-12 Adder A [R-77]" },
            { dbid = 2056, qty = 84,  label = "AA-12 Adder B [R-77-1]" },
            { dbid = 2048, qty = 48,  label = "AA-10 Alamo C [R-27ER1]" },
            { dbid = 1899, qty = 24,  label = "AA-10 Alamo C [R-27ER]" },
            { dbid = 1101, qty = 24,  label = "AA-10 Alamo D [R-27ET]" },
            { dbid = 1901, qty = 48,  label = "AA-10 Alamo A [R-27R]" },
            { dbid = 2003, qty = 72,  label = "AA-11 Archer [R-73M1]" },
            { dbid = 2053, qty = 72,  label = "AA-11 Archer [R-73M]" },
            { dbid = 1896, qty = 96,  label = "AA-11 Archer [R-73]" },
            -- Strike / SEAD / ASuW
            { dbid = 1309, qty = 36,  label = "AS-17 Krypton A [Kh-31A]" },
            { dbid = 1308, qty = 36,  label = "AS-17 Krypton B [Kh-31AD]" },
            { dbid = 1307, qty = 32,  label = "AS-17 Krypton D [Kh-31PD ARM]" },
            { dbid = 276,  qty = 24,  label = "AS-17 Krypton C [Kh-31P ARM]" },
            { dbid = 3125, qty = 16,  label = "AS-11 Kilter [Kh-58UShK ARM]" },
            { dbid = 984,  qty = 24,  label = "AS-18 Kazoo A [Kh-59M]" },
            { dbid = 3129, qty = 24,  label = "AS-22 [Kh-38MAE]" },
            { dbid = 219,  qty = 48,  label = "AS-14 Kedge [Kh-29T]" },
            { dbid = 640,  qty = 64,  label = "KAB-500Kr TV/EO" },
            { dbid = 3579, qty = 48,  label = "KAB-250S-E GLONASS" },
            { dbid = 49,   qty = 12,  label = "KAB-1500L-Pr Penetrator" },
            { dbid = 1578, qty = 96,  label = "FAB-500M-54 GPB" },
            { dbid = 48,   qty = 64,  label = "FAB-500M-62 GPB" },
            { dbid = 1025, qty = 640, label = "S-8KO 80mm Rocket" },
            -- Required Pods, Tanks & Buddy Refueling Stores
            { dbid = 479,  qty = 18,  label = "Damocles LDP Pod" },
            { dbid = 1024, qty = 18,  label = "APK-9 Datalink Pod" },
            { dbid = 2840, qty = 12,  label = "SAP-14 OECM Pod" },
            { dbid = 3510, qty = 36,  label = "T220 FLIR/IRST Pod" },
            { dbid = 1524, qty = 24,  label = "3000L Drop Tank" },
            { dbid = 1531, qty = 24,  label = "2000L Drop Tank" },
            { dbid = 1534, qty = 36,  label = "1500L Drop Tank" },
            { dbid = 1554, qty = 96,  label = "1150L Drop Tank" },
            { dbid = 1891, qty = 12,  label = "Generic Buddy Store" },
            -- UCAV Munitions (Wing Loong II & Orion-E)
            { dbid = 2125, qty = 48,  label = "AKD-10 ATGM" },
            { dbid = 3487, qty = 40,  label = "LJ-7 Blue Arrow ATGM" },
            { dbid = 4739, qty = 36,  label = "AT-14 Spriggan [Kh-BPLA]" },
            { dbid = 4740, qty = 24,  label = "KAB-50L LGB" },
            { dbid = 4741, qty = 24,  label = "UPAB-50S Glide Bomb" },
            { dbid = 3962, qty = 24,  label = "KAB-20L LGB" },
            { dbid = 3963, qty = 24,  label = "KAB-20S GLONASS" },
            { dbid = 644,  qty = 32,  label = "OFAB-100-120 Frag" },
        },
    },
    {
        name = "Tafraoui AB (Oran South)",
        kind = "Airbase",
        -- 14x Mi-28NE, 10x Mi-24MKIII, 6x CH-5, 6x Orion-E
        items = {
            { dbid = 1241, qty = 180, label = "AT-9 Spiral-2 [Ataka-V]" },
            { dbid = 1025, qty = 960, label = "S-8KO 80mm Rocket" },
            { dbid = 572,  qty = 80,  label = "ZT-3 Ingwe ATGM" },
            { dbid = 1927, qty = 640, label = "S-5K 57mm Rocket" },
            { dbid = 2594, qty = 10,  label = "1250L Ferry Tank (Mi-24)" },
            { dbid = 801,  qty = 80,  label = "Troopers (Mi-24)" },
            { dbid = 3225, qty = 48,  label = "AR-1 ATGM (CH-5)" },
            { dbid = 3464, qty = 48,  label = "AR-2 ATGM (CH-5)" },
            { dbid = 3491, qty = 16,  label = "FT-7 SDB (CH-5)" },
            { dbid = 4739, qty = 36,  label = "AT-14 Spriggan [Kh-BPLA]" },
            { dbid = 4740, qty = 24,  label = "KAB-50L LGB" },
            { dbid = 4741, qty = 24,  label = "UPAB-50S Glide Bomb" },
            { dbid = 3962, qty = 24,  label = "KAB-20L LGB" },
            { dbid = 3963, qty = 24,  label = "KAB-20S GLONASS" },
            { dbid = 644,  qty = 24,  label = "OFAB-100-120 Frag" },
        },
    },
    {
        name = "Oum El Bouaghi AB (Ain Beida)",
        kind = "Airbase",
        -- 18x Su-30MKA, 12x Su-35S, 8x Su-57 Felon
        items = {
            -- A2A (incl. R-37M & R-77M for Su-57)
            { dbid = 273,  qty = 96,  label = "AA-12 Adder A [R-77]" },
            { dbid = 2056, qty = 84,  label = "AA-12 Adder B [R-77-1]" },
            { dbid = 3126, qty = 32,  label = "AA-12 Adder C [R-77M]" },
            { dbid = 915,  qty = 16,  label = "AA-13 Arrow [R-37M]" },
            { dbid = 3128, qty = 24,  label = "AA-11 Archer [R-74M2]" },
            { dbid = 2048, qty = 48,  label = "AA-10 Alamo C [R-27ER1]" },
            { dbid = 1899, qty = 24,  label = "AA-10 Alamo C [R-27ER]" },
            { dbid = 1101, qty = 24,  label = "AA-10 Alamo D [R-27ET]" },
            { dbid = 2003, qty = 72,  label = "AA-11 Archer [R-73M1]" },
            { dbid = 2053, qty = 72,  label = "AA-11 Archer [R-73M]" },
            { dbid = 1896, qty = 24,  label = "AA-11 Archer [R-73]" },
            -- Strike / SEAD / ASuW
            { dbid = 1309, qty = 36,  label = "AS-17 Krypton A [Kh-31A]" },
            { dbid = 1307, qty = 28,  label = "AS-17 Krypton D [Kh-31PD ARM]" },
            { dbid = 276,  qty = 24,  label = "AS-17 Krypton C [Kh-31P ARM]" },
            { dbid = 3125, qty = 20,  label = "AS-11 Kilter [Kh-58UShK ARM]" },
            { dbid = 984,  qty = 32,  label = "AS-18 Kazoo A [Kh-59M]" },
            { dbid = 3132, qty = 16,  label = "AS-22 [Kh-38MKE]" },
            { dbid = 3086, qty = 16,  label = "PBK-500U SPBE-K" },
            { dbid = 3087, qty = 16,  label = "PBK-500U Unitary" },
            { dbid = 219,  qty = 36,  label = "AS-14 Kedge [Kh-29T]" },
            { dbid = 640,  qty = 64,  label = "KAB-500Kr TV/EO" },
            { dbid = 3579, qty = 48,  label = "KAB-250S-E GLONASS" },
            { dbid = 49,   qty = 12,  label = "KAB-1500L-Pr Penetrator" },
            { dbid = 1578, qty = 64,  label = "FAB-500M-54 GPB" },
            -- Required Pods & Tanks
            { dbid = 479,  qty = 18,  label = "Damocles LDP Pod" },
            { dbid = 1024, qty = 18,  label = "APK-9 Datalink Pod" },
            { dbid = 2840, qty = 12,  label = "SAP-14 OECM Pod" },
            { dbid = 3510, qty = 12,  label = "T220 FLIR/IRST Pod" },
            { dbid = 1524, qty = 24,  label = "3000L Drop Tank" },
            { dbid = 1531, qty = 40,  label = "2000L Drop Tank" },
        },
    },
    {
        name = "Ain Oussera AB",
        kind = "Airbase",
        -- 6x Su-57 Felon, 8x Su-34ME Fullback
        items = {
            { dbid = 3126, qty = 24, label = "AA-12 Adder C [R-77M]" },
            { dbid = 915,  qty = 12, label = "AA-13 Arrow [R-37M]" },
            { dbid = 3128, qty = 18, label = "AA-11 Archer [R-74M2]" },
            { dbid = 1896, qty = 32, label = "AA-11 Archer [R-73]" },
            { dbid = 1901, qty = 24, label = "AA-10 Alamo A [R-27R]" },
            { dbid = 978,  qty = 28, label = "AS-20 Kayak [Kh-35U]" },
            { dbid = 984,  qty = 28, label = "AS-18 Kazoo A [Kh-59M]" },
            { dbid = 276,  qty = 24, label = "AS-17 Krypton C [Kh-31P ARM]" },
            { dbid = 3125, qty = 12, label = "AS-11 Kilter [Kh-58UShK ARM]" },
            { dbid = 3132, qty = 24, label = "AS-22 [Kh-38MKE]" },
            { dbid = 3130, qty = 16, label = "AS-22 [Kh-38MLE]" },
            { dbid = 4277, qty = 64, label = "UMPK FAB-500M-62 Glide Bomb" },
            { dbid = 4278, qty = 64, label = "UMPK FAB-250M-62 Glide Bomb" },
            { dbid = 4384, qty = 32, label = "UMPK RBK-500-Sh Glide Bomb" },
            { dbid = 4721, qty = 32, label = "UMPB D-30SN 250kg Glide Bomb" },
            { dbid = 3340, qty = 32, label = "KAB-500S GLONASS" },
            { dbid = 3086, qty = 24, label = "PBK-500U SPBE-K" },
            { dbid = 3087, qty = 24, label = "PBK-500U Unitary" },
            -- Required Pods & Tanks
            { dbid = 1024, qty = 12, label = "APK-9 Datalink Pod" },
            { dbid = 2840, qty = 8,  label = "SAP-14 OECM Pod" },
            { dbid = 3944, qty = 4,  label = "UKR-OE IR/TV Recon Pod" },
            { dbid = 3945, qty = 4,  label = "UKR-RT ESM Recon Pod" },
            { dbid = 3946, qty = 4,  label = "Pika-M SLAR Recon Pod" },
            { dbid = 1524, qty = 24, label = "3000L Drop Tank" },
            { dbid = 1531, qty = 16, label = "2000L Drop Tank" },
        },
    },
    {
        name = "Ouargla AB",
        kind = "Airbase",
        -- 18x Su-30MKA
        items = {
            { dbid = 273,  qty = 84,  label = "AA-12 Adder A [R-77]" },
            { dbid = 2048, qty = 48,  label = "AA-10 Alamo C [R-27ER1]" },
            { dbid = 2003, qty = 72,  label = "AA-11 Archer [R-73M1]" },
            { dbid = 2053, qty = 36,  label = "AA-11 Archer [R-73M]" },
            { dbid = 1309, qty = 24,  label = "AS-17 Krypton A [Kh-31A]" },
            { dbid = 984,  qty = 24,  label = "AS-18 Kazoo A [Kh-59M]" },
            { dbid = 219,  qty = 36,  label = "AS-14 Kedge [Kh-29T]" },
            { dbid = 640,  qty = 48,  label = "KAB-500Kr TV/EO" },
            { dbid = 1578, qty = 64,  label = "FAB-500M-54 GPB" },
            { dbid = 1025, qty = 480, label = "S-8KO 80mm Rocket" },
            { dbid = 479,  qty = 18,  label = "Damocles LDP Pod" },
            { dbid = 1024, qty = 18,  label = "APK-9 Datalink Pod" },
        },
    },
    {
        name = "Tindouf AB",
        kind = "Airbase",
        -- 18x Su-30MKA, 8x Wing Loong II, 4x CH-5, 4x Orion-E
        items = {
            { dbid = 273,  qty = 84,  label = "AA-12 Adder A [R-77]" },
            { dbid = 2048, qty = 48,  label = "AA-10 Alamo C [R-27ER1]" },
            { dbid = 2003, qty = 72,  label = "AA-11 Archer [R-73M1]" },
            { dbid = 2053, qty = 36,  label = "AA-11 Archer [R-73M]" },
            { dbid = 1309, qty = 24,  label = "AS-17 Krypton A [Kh-31A]" },
            { dbid = 984,  qty = 24,  label = "AS-18 Kazoo A [Kh-59M]" },
            { dbid = 219,  qty = 36,  label = "AS-14 Kedge [Kh-29T]" },
            { dbid = 640,  qty = 48,  label = "KAB-500Kr TV/EO" },
            { dbid = 1578, qty = 64,  label = "FAB-500M-54 GPB" },
            { dbid = 1025, qty = 480, label = "S-8KO 80mm Rocket" },
            { dbid = 479,  qty = 18,  label = "Damocles LDP Pod" },
            { dbid = 1024, qty = 18,  label = "APK-9 Datalink Pod" },
            -- UCAVs
            { dbid = 2125, qty = 64,  label = "AKD-10 ATGM" },
            { dbid = 3487, qty = 48,  label = "LJ-7 Blue Arrow ATGM" },
            { dbid = 3225, qty = 32,  label = "AR-1 ATGM (CH-5)" },
            { dbid = 3464, qty = 32,  label = "AR-2 ATGM (CH-5)" },
            { dbid = 3491, qty = 12,  label = "FT-7 SDB (CH-5)" },
            { dbid = 4739, qty = 24,  label = "AT-14 Spriggan [Kh-BPLA]" },
            { dbid = 4740, qty = 16,  label = "KAB-50L LGB" },
            { dbid = 4741, qty = 16,  label = "UPAB-50S Glide Bomb" },
            { dbid = 3962, qty = 16,  label = "KAB-20L LGB" },
            { dbid = 3963, qty = 16,  label = "KAB-20S GLONASS" },
            { dbid = 644,  qty = 24,  label = "OFAB-100-120 Frag" },
        },
    },
    {
        name = "Béchar AB (Boudghene Ben Ali Lotfi)",
        kind = "Airbase",
        -- 14x Mi-28NE, 10x Mi-24MKIII, 6x Wing Loong II, 6x CH-4B, 4x Orion-E
        items = {
            { dbid = 1241, qty = 180, label = "AT-9 Spiral-2 [Ataka-V]" },
            { dbid = 1025, qty = 960, label = "S-8KO 80mm Rocket" },
            { dbid = 572,  qty = 80,  label = "ZT-3 Ingwe ATGM" },
            { dbid = 1927, qty = 640, label = "S-5K 57mm Rocket" },
            { dbid = 2594, qty = 10,  label = "1250L Ferry Tank (Mi-24)" },
            { dbid = 801,  qty = 80,  label = "Troopers (Mi-24)" },
            { dbid = 2125, qty = 48,  label = "AKD-10 ATGM" },
            { dbid = 3487, qty = 40,  label = "LJ-7 Blue Arrow ATGM" },
            { dbid = 3225, qty = 32,  label = "AR-1 ATGM (CH-4B)" },
            { dbid = 3464, qty = 48,  label = "AR-2 ATGM (CH-4B)" },
            { dbid = 3481, qty = 16,  label = "LS-6-50 Guided Bomb" },
            { dbid = 4739, qty = 24,  label = "AT-14 Spriggan [Kh-BPLA]" },
            { dbid = 4740, qty = 16,  label = "KAB-50L LGB" },
            { dbid = 4741, qty = 16,  label = "UPAB-50S Glide Bomb" },
            { dbid = 3962, qty = 16,  label = "KAB-20L LGB" },
            { dbid = 3963, qty = 16,  label = "KAB-20S GLONASS" },
            { dbid = 644,  qty = 24,  label = "OFAB-100-120 Frag" },
        },
    },
    {
        name = "Biskra AB",
        kind = "Airbase",
        -- 14x Mi-28NE, 10x Mi-24MKIII
        items = {
            { dbid = 1241, qty = 180, label = "AT-9 Spiral-2 [Ataka-V]" },
            { dbid = 1025, qty = 960, label = "S-8KO 80mm Rocket" },
            { dbid = 572,  qty = 80,  label = "ZT-3 Ingwe ATGM" },
            { dbid = 1927, qty = 640, label = "S-5K 57mm Rocket" },
            { dbid = 2594, qty = 10,  label = "1250L Ferry Tank (Mi-24)" },
            { dbid = 801,  qty = 80,  label = "Troopers (Mi-24)" },
        },
    },
}

-- Laghouat AB & Mecheria AB share identical Su-34ME + Su-24M2 tactical strike suite
local STRIKE_BASE_ITEMS = {
    { dbid = 1896, qty = 64, label = "AA-11 Archer [R-73]" },
    { dbid = 1901, qty = 24, label = "AA-10 Alamo A [R-27R]" },
    { dbid = 978,  qty = 24, label = "AS-20 Kayak [Kh-35U]" },
    { dbid = 984,  qty = 36, label = "AS-18 Kazoo A [Kh-59M]" },
    { dbid = 276,  qty = 48, label = "AS-17 Krypton C [Kh-31P ARM]" },
    { dbid = 1751, qty = 16, label = "AS-11 Kilter [Kh-58 ARM]" },
    { dbid = 1736, qty = 24, label = "AS-12 Kegler [Kh-25MP ARM]" },
    { dbid = 3132, qty = 24, label = "AS-22 [Kh-38MKE]" },
    { dbid = 3130, qty = 16, label = "AS-22 [Kh-38MLE]" },
    { dbid = 219,  qty = 32, label = "AS-14 Kedge [Kh-29T]" },
    { dbid = 2193, qty = 24, label = "AS-14 Kedge [Kh-29L]" },
    { dbid = 4277, qty = 80, label = "UMPK FAB-500M-62 Glide Bomb" },
    { dbid = 4278, qty = 80, label = "UMPK FAB-250M-62 Glide Bomb" },
    { dbid = 4384, qty = 40, label = "UMPK RBK-500-Sh Glide Bomb" },
    { dbid = 4721, qty = 40, label = "UMPB D-30SN 250kg Glide Bomb" },
    { dbid = 640,  qty = 48, label = "KAB-500Kr TV/EO" },
    { dbid = 1035, qty = 48, label = "KAB-500L LGB" },
    { dbid = 3340, qty = 32, label = "KAB-500S GLONASS" },
    { dbid = 49,   qty = 16, label = "KAB-1500L-Pr Penetrator" },
    { dbid = 3086, qty = 24, label = "PBK-500U SPBE-K" },
    { dbid = 3087, qty = 24, label = "PBK-500U Unitary" },
    { dbid = 48,   qty = 96, label = "FAB-500M-62 GPB" },
    -- Required Pods & Drop Tanks
    { dbid = 1024, qty = 24, label = "APK-9 Datalink Pod" },
    { dbid = 2027, qty = 16, label = "L-080 Fantasmagoria-A SEAD Pod" },
    { dbid = 2029, qty = 12, label = "L-086 Viyuga SEAD Pod" },
    { dbid = 2840, qty = 8,  label = "SAP-14 OECM Pod" },
    { dbid = 3944, qty = 4,  label = "UKR-OE IR/TV Recon Pod" },
    { dbid = 3945, qty = 4,  label = "UKR-RT ESM Recon Pod" },
    { dbid = 3946, qty = 4,  label = "Pika-M SLAR Recon Pod" },
    { dbid = 1524, qty = 64, label = "3000L Drop Tank" },
}

table.insert(STOCKPILES, { name = "Laghouat AB", kind = "Airbase", items = STRIKE_BASE_ITEMS })
table.insert(STOCKPILES, { name = "Mecheria AB", kind = "Airbase", items = STRIKE_BASE_ITEMS })

-- --------------------------------------------------------------------------
-- SHIPS WITH AIRCRAFT (11 Hulls)
-- --------------------------------------------------------------------------
local LYNX_MK140_SHIP_ITEMS = {
    { dbid = 1450, qty = 6,  label = "MU-90 Impact Torpedo" },
    { dbid = 465,  qty = 16, label = "ZT-6 Mokopa ASuW/ATGM" },
    { dbid = 2549, qty = 32, label = "SSQ-963D CAMBS VI Sonobuoy" },
    { dbid = 207,  qty = 2,  label = "685L Ferry Tank (Lynx)" },
}

for _, shipName in ipairs({
    "910 Erradii",
    "911 El Moudamir",
    "950 El Kebir (Pr.20382)",
    "951 El Djazair (Pr.20382)",
    "920 Adhafer",
    "921 El Fatih",
    "922 Ezzadjer",
}) do
    table.insert(STOCKPILES, { name = shipName, kind = "Ship", items = LYNX_MK140_SHIP_ITEMS })
end

local LYNX_MK130_SHIP_ITEMS = {
    { dbid = 1450, qty = 6,  label = "MU-90 Impact Torpedo" },
    { dbid = 2549, qty = 32, label = "SSQ-963D CAMBS VI Sonobuoy" },
    { dbid = 207,  qty = 2,  label = "685L Ferry Tank (Lynx)" },
}

for _, shipName in ipairs({
    "940 El Mutasadi",
    "941 El Mouncif",
    "942 El Moutawakil",
}) do
    table.insert(STOCKPILES, { name = shipName, kind = "Ship", items = LYNX_MK130_SHIP_ITEMS })
end

table.insert(STOCKPILES, {
    name = "474 Kalaat Béni Abbès",
    kind = "Ship",
    -- 2x Lynx Mk300 [Mk140], 1x AW.139
    items = {
        { dbid = 1450, qty = 12, label = "MU-90 Impact Torpedo" },
        { dbid = 465,  qty = 32, label = "ZT-6 Mokopa ASuW/ATGM" },
        { dbid = 2549, qty = 64, label = "SSQ-963D CAMBS VI Sonobuoy" },
        { dbid = 207,  qty = 4,  label = "685L Ferry Tank (Lynx/AW.139)" },
        { dbid = 801,  qty = 80, label = "Troopers (AW.139)" },
        { dbid = 2557, qty = 8,  label = "Cargo (Air Drop, 0.5t)" },
    },
})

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
        print(string.format("[ALGERIA MUNITIONS WARNING] No aviation magazine found for '%s'", target.name))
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
    "[ALGERIA MUNITIONS INIT v2] Targets stocked: %d | Missing: %d | Munition/store items added: %d",
    targetsProvisioned, targetsMissing, addedUnits
))
