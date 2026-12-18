-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) - ROYAL MOROCCAN AIR FORCE & NAVY MUNITIONS & STORES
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
--      each composite airbase group (3x 10,000-cap bunkers = 30,000) or shipboard
--      aviation magazine, and adds only the missing delta.
--   2. Complete Loadout Coverage: Includes F-16V/CJ, Mirage F.1EM IV, F-5E Tiger III,
--      AH-64E, TB2/Akinci/Wing Loong II, and Bell 412EPI munitions PLUS every
--      required conformal/drop tank, Sniper XR, LANTIRN, Litening II, Damocles,
--      AN/AWW-13 datalink, DB-110 recon, PAJ-FA DECM, and Phimat chaff pod.
--   3. Note: Kenitra AB (G550/KC-130H) and the 6 ships embarking only unarmed
--      AS.565MA Panther utility helicopters have 0 weapon loadouts and are omitted.
-- ==============================================================================

local SIDE = "Morocco"

-- Verified DB3K v519 Aviation Magazine DBIDs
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
    -- COMPOSITE AIRBASES (5 Combat Airbases)
    -- --------------------------------------------------------------------------
    {
        name = "Ben Guerir AB (6th Air Base)",
        kind = "Airbase",
        -- 12x F-16V Blk 70/72, 11x F-16CJ Blk 52+, 4x TB2, 2x Akinci, 2x Wing Loong II
        items = {
            -- F-16 A2A Missiles
            { dbid = 718,  qty = 120, label = "AIM-120C-7 AMRAAM" },
            { dbid = 897,  qty = 24,  label = "AIM-120C-5 AMRAAM" },
            { dbid = 945,  qty = 80,  label = "AIM-9X Sidewinder" },
            { dbid = 457,  qty = 24,  label = "Derby BVRAAM" },
            { dbid = 516,  qty = 24,  label = "Python 5" },
            -- F-16 Standoff / SEAD / ASuW / Strike
            { dbid = 650,  qty = 32,  label = "AGM-88B HARM" },
            { dbid = 816,  qty = 18,  label = "AGM-84L Harpoon II" },
            { dbid = 452,  qty = 12,  label = "AGM-84K SLAM-ER ATA" },
            { dbid = 826,  qty = 20,  label = "AGM-154C JSOW" },
            { dbid = 554,  qty = 36,  label = "GBU-31(V)1/B JDAM (Mk84)" },
            { dbid = 870,  qty = 24,  label = "GBU-31(V)3/B JDAM (BLU-109)" },
            { dbid = 1906, qty = 96,  label = "GBU-12D/B Paveway II LGB" },
            { dbid = 2061, qty = 64,  label = "GBU-49/B Paveway II GPS/LGB" },
            { dbid = 1876, qty = 48,  label = "AGM-65D Maverick IR" },
            { dbid = 1814, qty = 120, label = "Mk82 500lb LDGP" },
            { dbid = 1839, qty = 40,  label = "Mk84 2000lb LDGP" },
            -- F-16 Required Conformal Tanks, Drop Tanks & Pods
            { dbid = 817,  qty = 64,  label = "500 USG Conformal Tank (F-16)" },
            { dbid = 1763, qty = 96,  label = "370 USG Drop Tank (F-16)" },
            { dbid = 1523, qty = 48,  label = "300 USG Drop Tank (F-16)" },
            { dbid = 459,  qty = 32,  label = "AN/AAQ-33 Sniper XR Pod" },
            { dbid = 977,  qty = 28,  label = "AN/AAQ-13 LANTIRN Nav/TFR Pod" },
            { dbid = 571,  qty = 12,  label = "AN/AWW-13 Datalink Pod" },
            { dbid = 2766, qty = 6,   label = "DB-110 IR Recon Pod" },
            -- UCAV Munitions & Pods (TB2, Akinci, Wing Loong II)
            { dbid = 3497, qty = 64,  label = "MAM-L Smart Micro Munition" },
            { dbid = 3757, qty = 32,  label = "MAM-C Smart Micro Munition" },
            { dbid = 4287, qty = 24,  label = "Tolun SDB" },
            { dbid = 3732, qty = 16,  label = "GBU-TEBER [Mk82]" },
            { dbid = 3170, qty = 8,   label = "SOM-A ALCM (Akinci)" },
            { dbid = 3760, qty = 4,   label = "Generic OECM Pod [Advanced]" },
            { dbid = 3761, qty = 4,   label = "Generic ESM Pod [Advanced]" },
            { dbid = 2125, qty = 24,  label = "AKD-10 ATGM" },
            { dbid = 3487, qty = 20,  label = "LJ-7 Blue Arrow ATGM" },
        },
    },
    {
        name = "Sidi Slimane AB (5th Air Base)",
        kind = "Airbase",
        -- 22x Mirage F.1EM IV ASTRAC
        items = {
            { dbid = 1872, qty = 56,  label = "MICA EM BVRAAM" },
            { dbid = 242,  qty = 64,  label = "R.550 Magic 2 Mk2" },
            { dbid = 1879, qty = 12,  label = "R.550 Magic 1" },
            { dbid = 2596, qty = 64,  label = "SBU-64 AASM/M Hammer (GPS+SALH)" },
            { dbid = 478,  qty = 48,  label = "SBU-38 AASM/D Hammer (GPS)" },
            { dbid = 240,  qty = 16,  label = "AM.39 Exocet Blk I" },
            { dbid = 205,  qty = 12,  label = "ARMAT ARM" },
            { dbid = 1508, qty = 120, label = "T.25 250kg GPB" },
            { dbid = 163,  qty = 432, label = "SNEB 68mm Rocket" },
            -- Required Tanks & Pods
            { dbid = 1536, qty = 88,  label = "1200L Drop Tank (Mirage F1)" },
            { dbid = 1528, qty = 16,  label = "2200L Drop Tank (Mirage F1)" },
            { dbid = 479,  qty = 22,  label = "Damocles LDP Pod" },
            { dbid = 2765, qty = 24,  label = "PAJ-FA DECM Pod" },
            { dbid = 1779, qty = 24,  label = "Phimat Chaff Pod" },
        },
    },
    {
        name = "Meknes-Bassatine AB (2nd Air Base)",
        kind = "Airbase",
        -- 18x F-5E Tiger III
        items = {
            { dbid = 457,  qty = 48,  label = "Derby BVRAAM" },
            { dbid = 516,  qty = 64,  label = "Python 5" },
            { dbid = 2407, qty = 24,  label = "Delilah-AL ALCM" },
            { dbid = 1876, qty = 32,  label = "AGM-65D Maverick IR" },
            { dbid = 1814, qty = 96,  label = "Mk82 500lb LDGP" },
            { dbid = 1925, qty = 48,  label = "Mk83 1000lb LDGP" },
            { dbid = 1929, qty = 456, label = "HYDRA 70mm Rocket" },
            -- Required Tanks & Pods
            { dbid = 2607, qty = 72,  label = "275 USG Drop Tank (F-5E)" },
            { dbid = 771,  qty = 18,  label = "AN/AAQ-28(V)1 Litening II Pod" },
        },
    },
    {
        name = "Oujda Angads AB",
        kind = "Airbase",
        -- 24x AH-64E Apache Guardian, 4x TB2, 2x Akinci, 2x Wing Loong II
        items = {
            { dbid = 2736, qty = 240, label = "AGM-114R Hellfire II" },
            { dbid = 683,  qty = 96,  label = "AGM-114K Hellfire II" },
            { dbid = 966,  qty = 48,  label = "AGM-114L Longbow Hellfire" },
            { dbid = 733,  qty = 48,  label = "AIM-92E Stinger ATAS" },
            { dbid = 2597, qty = 280, label = "AGR-19A APKWS II 70mm Rocket" },
            { dbid = 1929, qty = 760, label = "HYDRA 70mm Rocket" },
            { dbid = 142,  qty = 48,  label = "230 USG Drop Tank (AH-64E)" },
            -- UCAV Munitions & Pods
            { dbid = 3497, qty = 64,  label = "MAM-L Smart Micro Munition" },
            { dbid = 3757, qty = 32,  label = "MAM-C Smart Micro Munition" },
            { dbid = 4287, qty = 24,  label = "Tolun SDB" },
            { dbid = 3732, qty = 16,  label = "GBU-TEBER [Mk82]" },
            { dbid = 1906, qty = 24,  label = "GBU-12D/B Paveway II LGB" },
            { dbid = 3170, qty = 6,   label = "SOM-A ALCM (Akinci)" },
            { dbid = 3760, qty = 4,   label = "Generic OECM Pod [Advanced]" },
            { dbid = 3761, qty = 4,   label = "Generic ESM Pod [Advanced]" },
            { dbid = 2125, qty = 24,  label = "AKD-10 ATGM" },
            { dbid = 3487, qty = 20,  label = "LJ-7 Blue Arrow ATGM" },
        },
    },
    {
        name = "Laayoune AB (Hassan I)",
        kind = "Airbase",
        -- 6x TB2, 2x Akinci, 2x Wing Loong II, 2x Heron UAV
        items = {
            { dbid = 3497, qty = 64, label = "MAM-L Smart Micro Munition" },
            { dbid = 3757, qty = 32, label = "MAM-C Smart Micro Munition" },
            { dbid = 4287, qty = 16, label = "Tolun SDB" },
            { dbid = 3732, qty = 12, label = "GBU-TEBER [Mk82]" },
            { dbid = 1906, qty = 16, label = "GBU-12D/B Paveway II LGB" },
            { dbid = 3170, qty = 4,  label = "SOM-A ALCM (Akinci)" },
            { dbid = 3760, qty = 2,  label = "Generic OECM Pod [Advanced]" },
            { dbid = 3761, qty = 2,  label = "Generic ESM Pod [Advanced]" },
            { dbid = 2125, qty = 24, label = "AKD-10 ATGM" },
            { dbid = 3487, qty = 20, label = "LJ-7 Blue Arrow ATGM" },
        },
    },

    -- --------------------------------------------------------------------------
    -- SHIPS WITH ARMED AIRCRAFT (1 Hull)
    -- (SIGMAs, Floréals, and Avante 1800 embark only unarmed AS.565MA Panthers)
    -- --------------------------------------------------------------------------
    {
        name = "F-701 Mohammed VI",
        kind = "Ship",
        -- 1x Bell 412EPI Sentinel ASW, 1x AS.565MA Panther
        items = {
            { dbid = 1450, qty = 8, label = "MU-90 Impact Torpedo" },
        },
    },
}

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
        print(string.format("[MOROCCO MUNITIONS WARNING] No aviation magazine found for '%s'", target.name))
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
    "[MOROCCO MUNITIONS INIT v2] Targets stocked: %d | Missing: %d | Munition/store items added: %d",
    targetsProvisioned, targetsMissing, addedUnits
))
