-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) — OPERATION ALBORAN
-- SCRIPT: ONE-SHOT AIRBASE & AIRCRAFT INITIALIZER — MOROCCO v2
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Side: "Morocco"
-- Mode: Multi-Unit Airfields built from individual targetable Facility parts
--       (Runways, Runway-Grade Taxiways, Access Points, HAS, Hangars, Tarmacs,
--       Control Tower, Ammo Bunkers, AvGas Tanks) bound into named groups.
-- Coastal airfields (Kenitra, Laayoune) are pulled ~0.5-1.5 NM inland with
-- compact facility offsets (<= +/-0.004 deg lat, +/-0.005 deg lon).
--
-- Pre-Scenario Attrition Toggle:
--   APPLY_OCT12_ATTRITION = true  -> Spawns surviving Oct 14 OOB (~10 F-16s
--                                    lost/damaged + heavy UCAV attrition in
--                                    the Oct 12-13 Algerian opening strikes).
--   APPLY_OCT12_ATTRITION = false -> Spawns full peacetime End-2028 OOB.
--
-- Usage:
--   Execute ONCE in the CMO Lua Console in Scenario Edit mode.
--   Script is idempotent: existing bases/groups with matching names are skipped.
-- ==============================================================================

local SIDE_NAME = "Morocco"
local APPLY_OCT12_ATTRITION = true

-- Verified DB3K v519 Facility Part DBIDs:
--   35   = Runway (3200m)
--   757  = Runway (4000m)
--   1422 = Runway-Grade Taxiway (3200m)
--   353  = Runway Access Point (Very Large Aircraft)
--   306  = Runway Access Point (Large Aircraft)
--   52   = A/C Hardened Aircraft Shelter (4x Large Aircraft)
--   92   = A/C Hangar (2x Very Large Aircraft)
--   227  = A/C Hangar (4x Medium Aircraft)
--   103  = A/C Tarmac Space (4x Very Large Aircraft)
--   190  = A/C Tarmac Space (4x Medium Aircraft)
--   181  = A/C Tarmac Space (4x Small Aircraft)
--   3    = Building (Control Tower)
--   325  = Ammo Bunker (Underground)
--   322  = Ammo Bunker (Surface)
--   942  = AvGas (750k Liter Underground Tank)
--   453  = AvGas (400k Liter Tank)

local PART_LABELS = {
    [35]   = "Runway (3200m)",
    [757]  = "Runway (4000m)",
    [1422] = "Runway-Grade Taxiway",
    [353]  = "Access Point (VLA)",
    [306]  = "Access Point (Large)",
    [52]   = "HAS (4x Large)",
    [92]   = "Hangar (2x VLA)",
    [227]  = "Hangar (4x Medium)",
    [103]  = "Tarmac (4x VLA)",
    [190]  = "Tarmac (4x Medium)",
    [181]  = "Tarmac (4x Small)",
    [3]    = "Control Tower",
    [325]  = "Ammo Bunker (UG)",
    [322]  = "Ammo Bunker (Surface)",
    [942]  = "AvGas (750kL UG)",
    [453]  = "AvGas (400kL Tank)",
}

-- Compact offset grid around base centroid (all within +/-0.0040 lat, +/-0.0050 lon)
local COMPACT_OFFSETS = {
    { 0.0000, 0.0000 }, { 0.0012, 0.0000 }, { -0.0012, 0.0000 }, { 0.0000, 0.0015 },
    { 0.0000, -0.0015 }, { 0.0012, 0.0015 }, { 0.0012, -0.0015 }, { -0.0012, 0.0015 },
    { -0.0012, -0.0015 }, { 0.0024, 0.0000 }, { -0.0024, 0.0000 }, { 0.0000, 0.0030 },
    { 0.0000,  -0.0030 }, { 0.0024, 0.0015 }, { 0.0024, -0.0015 }, { -0.0024, 0.0015 },
    { -0.0024, -0.0015 }, { 0.0012, 0.0030 }, { 0.0012, -0.0030 }, { -0.0012, 0.0030 },
    { -0.0012, -0.0030 }, { 0.0024, 0.0030 }, { 0.0024, -0.0030 }, { -0.0024, 0.0030 },
    { -0.0024, -0.0030 }, { 0.0036, 0.0000 }, { -0.0036, 0.0000 }, { 0.0000, 0.0045 },
    { 0.0000,  -0.0045 }, { 0.0036, 0.0015 }, { 0.0036, -0.0015 }, { -0.0036, 0.0015 },
    { -0.0036, -0.0015 }, { 0.0012, 0.0045 }, { 0.0012, -0.0045 }, { -0.0012, 0.0045 },
    { -0.0012, -0.0045 }, { 0.0036, 0.0030 }, { 0.0036, -0.0030 }, { -0.0036, 0.0030 },
    { -0.0036, -0.0030 },
}

local AIRBASES = {
    {
        name = "Ben Guerir AB (6th Air Base)",
        lat = 32.1317,
        lon = -7.9108,
        parts = {
            { dbid = 757, qty = 1 }, { dbid = 1422, qty = 1 }, { dbid = 353, qty = 3 },
            { dbid = 52,  qty = 4 }, { dbid = 227, qty = 4 }, { dbid = 190, qty = 3 }, { dbid = 181, qty = 3 },
            { dbid = 3, qty = 1 }, { dbid = 325, qty = 2 }, { dbid = 322, qty = 1 }, { dbid = 942, qty = 2 },
        },
        aircraft = {
            -- F-16V Blk 72 (12 post-attrition / 16 pre-war: 10 new-build + 6 MLU)
            { dbid = 4913, loadoutid = 16709, qty = 6, qty_full = 8, prefix = "6th BA F-16V",             role = "Heavy CAP (AIM-120C-7)" },
            { dbid = 4913, loadoutid = 27695, qty = 4, qty_full = 4, prefix = "6th BA F-16V",             role = "SEAD (HARM)" },
            { dbid = 4913, loadoutid = 36224, qty = 2, qty_full = 4, prefix = "6th BA F-16V",             role = "ASuW (Harpoon II)" },
            -- F-16CJ Blk 52+ (11 post-attrition / 17 pre-war)
            { dbid = 8116, loadoutid = 16709, qty = 5, qty_full = 7, prefix = "6th BA F-16C",             role = "Heavy CAP (AIM-120C-7)" },
            { dbid = 8116, loadoutid = 27695, qty = 2, qty_full = 4, prefix = "6th BA F-16C",             role = "SEAD (HARM)" },
            { dbid = 8116, loadoutid = 36224, qty = 2, qty_full = 3, prefix = "6th BA F-16C",             role = "ASuW (Harpoon II)" },
            { dbid = 8116, loadoutid = 36220, qty = 2, qty_full = 3, prefix = "6th BA F-16C",             role = "Strike (GBU-31 JDAM)" },
            -- UCAVs (8 post-attrition / 12 pre-war)
            { dbid = 5402, loadoutid = 25740, qty = 4, qty_full = 6, prefix = "Ben Guerir TB2",           role = "UCAV (MAM-L)" },
            { dbid = 7993, loadoutid = 27952, qty = 2, qty_full = 4, prefix = "Ben Guerir Akinci",        role = "UCAV (MAM-L)" },
            { dbid = 7616, loadoutid = 26100, qty = 2, qty_full = 2, prefix = "Ben Guerir Wing Loong II", role = "UCAV (AKD-10)" },
        }
    },
    {
        name = "Sidi Slimane AB (5th Air Base)",
        lat = 34.2383,
        lon = -6.0449,
        parts = {
            { dbid = 35, qty = 1 }, { dbid = 1422, qty = 1 }, { dbid = 306, qty = 2 },
            { dbid = 52, qty = 3 }, { dbid = 227, qty = 3 }, { dbid = 190, qty = 2 },
            { dbid = 3, qty = 1 }, { dbid = 325, qty = 2 }, { dbid = 322, qty = 1 }, { dbid = 942, qty = 2 }, { dbid = 453, qty = 1 },
        },
        aircraft = {
            -- 22x Mirage F.1EM IV ASTRAC
            { dbid = 3153, loadoutid = 16732, qty = 10, prefix = "5th BA Mirage F1", role = "CAP (MICA EM)" },
            { dbid = 3153, loadoutid = 16746, qty = 8,  prefix = "5th BA Mirage F1", role = "Strike (AASM Hammer)" },
            { dbid = 3153, loadoutid = 32031, qty = 4,  prefix = "5th BA Mirage F1", role = "ASuW (AM.39 Exocet)" },
        }
    },
    {
        name = "Meknes-Bassatine AB (2nd Air Base)",
        lat = 33.8789,
        lon = -5.5237,
        parts = {
            { dbid = 35, qty = 1 }, { dbid = 306, qty = 2 },
            { dbid = 52, qty = 2 }, { dbid = 227, qty = 3 }, { dbid = 190, qty = 2 },
            { dbid = 3, qty = 1 }, { dbid = 325, qty = 2 }, { dbid = 322, qty = 1 }, { dbid = 942, qty = 2 }, { dbid = 453, qty = 1 },
        },
        aircraft = {
            -- 18x F-5E Tiger III
            { dbid = 8118, loadoutid = 36217, qty = 10, prefix = "2nd BA F-5E", role = "CAP (Derby + Python 5)" },
            { dbid = 8118, loadoutid = 36218, qty = 8,  prefix = "2nd BA F-5E", role = "Strike (Delilah-AL)" },
        }
    },
    {
        name = "Kenitra AB (3rd Air Base)",
        lat = 34.2920,
        lon = -6.5650, -- Pulled ~1.5 NM east/inland from 34.2971, -6.5968 away from Atlantic/Sebou
        parts = {
            { dbid = 35, qty = 1 }, { dbid = 353, qty = 2 },
            { dbid = 92, qty = 2 }, { dbid = 103, qty = 2 },
            { dbid = 3, qty = 1 }, { dbid = 325, qty = 2 }, { dbid = 322, qty = 1 }, { dbid = 942, qty = 2 }, { dbid = 453, qty = 2 },
        },
        aircraft = {
            { dbid = 2955, loadoutid = 15776, qty = 2, prefix = "3rd BA G550 SEMA", role = "ELINT/ISR" },
            { dbid = 3680, loadoutid = 18284, qty = 2, prefix = "3rd BA KC-130H",   role = "Tanker (Wing Drogue)" },
        }
    },
    {
        name = "Oujda Angads AB",
        lat = 34.7872,
        lon = -1.9240,
        parts = {
            { dbid = 35,  qty = 1 }, { dbid = 306, qty = 2 },
            { dbid = 227, qty = 5 }, { dbid = 190, qty = 4 }, { dbid = 181, qty = 3 },
            { dbid = 3, qty = 1 }, { dbid = 325, qty = 2 }, { dbid = 322, qty = 1 }, { dbid = 942, qty = 2 },
        },
        aircraft = {
            -- 24x AH-64E Apache Guardian
            { dbid = 7061, loadoutid = 15222, qty = 24, prefix = "Oujda AH-64E", role = "Anti-Armor (Hellfire II + Stinger)" },
            -- UCAVs (8 post-attrition / 12 pre-war)
            { dbid = 5402, loadoutid = 25740, qty = 4,  qty_full = 6,            prefix = "Oujda TB2",                       role = "UCAV (MAM-L)" },
            { dbid = 7993, loadoutid = 27952, qty = 2,  qty_full = 4,            prefix = "Oujda Akinci",                    role = "UCAV (MAM-L)" },
            { dbid = 7616, loadoutid = 26100, qty = 2,  qty_full = 2,            prefix = "Oujda Wing Loong II",             role = "UCAV (AKD-10)" },
        }
    },
    {
        name = "Laayoune AB (Hassan I)",
        lat = 27.1511,
        lon = -13.2100, -- Nudged ~0.5 NM east/inland from 27.1511, -13.2224
        parts = {
            { dbid = 35,  qty = 1 }, { dbid = 306, qty = 2 },
            { dbid = 227, qty = 2 }, { dbid = 181, qty = 3 },
            { dbid = 3, qty = 1 }, { dbid = 325, qty = 2 }, { dbid = 322, qty = 1 }, { dbid = 942, qty = 2 }, { dbid = 453, qty = 1 },
        },
        aircraft = {
            { dbid = 5402, loadoutid = 25740, qty = 6, prefix = "Laayoune TB2",           role = "UCAV (MAM-L)" },
            { dbid = 7993, loadoutid = 27952, qty = 2, prefix = "Laayoune Akinci",        role = "UCAV (MAM-L)" },
            { dbid = 7616, loadoutid = 26100, qty = 2, prefix = "Laayoune Wing Loong II", role = "UCAV (AKD-10)" },
            { dbid = 6228, loadoutid = 9044,  qty = 2, prefix = "Laayoune Heron",         role = "Area Surveillance" },
        }
    }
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
    print("[MOROCCO INIT] Creating missing side '" .. sideName .. "'...")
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

local function IndexExistingBasesAndGroups(sideName)
    local found = {}
    local sideObj = VP_GetSide({ side = sideName })
    if not sideObj then return found end

    if sideObj.unitsBy then
        local okGrp, grpList = pcall(function() return sideObj:unitsBy("Group") end)
        if okGrp and type(grpList) == "table" then
            for _, g in ipairs(grpList) do
                if g.name then
                    found[g.name:lower()] = g.guid or true
                end
            end
        end
    end

    local facList = nil
    if sideObj.unitsBy then
        local ok, res = pcall(function() return sideObj:unitsBy("Facility") end)
        if ok and type(res) == "table" then facList = res end
    end
    if not facList and sideObj.units then
        facList = {}
        for _, u in ipairs(sideObj.units) do
            if type(u) == "table" and u.name then
                table.insert(facList, u)
            end
        end
    end
    if facList then
        for _, desc in ipairs(facList) do
            if desc.name then
                found[desc.name:lower()] = desc.guid or true
                local basePrefix = desc.name:match("^(.-) %- ")
                if basePrefix then
                    found[basePrefix:lower()] = desc.guid or true
                end
            end
        end
    end
    return found
end

local function SpawnMultiUnitAirbase(baseDef)
    local createdFacGuids = {}
    local partIdx = 0
    local facFailed = 0

    for _, partSpec in ipairs(baseDef.parts) do
        local label = PART_LABELS[partSpec.dbid] or ("Facility " .. tostring(partSpec.dbid))
        for n = 1, partSpec.qty do
            partIdx = partIdx + 1
            local off = COMPACT_OFFSETS[((partIdx - 1) % #COMPACT_OFFSETS) + 1]
            local pLat = baseDef.lat + off[1]
            local pLon = baseDef.lon + off[2]
            local facName = string.format("%s - %s #%d", baseDef.name, label, n)

            local okFac, fac = pcall(function()
                return ScenEdit_AddUnit({
                    side = SIDE_NAME,
                    type = "Facility",
                    dbid = partSpec.dbid,
                    name = facName,
                    latitude = pLat,
                    longitude = pLon
                })
            end)

            if okFac and fac and fac.guid then
                table.insert(createdFacGuids, fac.guid)
            else
                facFailed = facFailed + 1
                print(string.format("[MOROCCO INIT]   ERROR spawning facility '%s' (DBID %d at %.4f, %.4f): %s",
                    facName, partSpec.dbid, pLat, pLon, tostring(fac)))
            end
        end
    end

    if #createdFacGuids == 0 then
        return nil, 0, facFailed
    end

    for _, fGuid in ipairs(createdFacGuids) do
        pcall(function()
            ScenEdit_SetUnit({ guid = fGuid, group = baseDef.name })
        end)
    end

    local firstUnit = ScenEdit_GetUnit({ guid = createdFacGuids[1] })
    local hostId = (firstUnit and firstUnit.group and firstUnit.group.guid) or baseDef.name
    return hostId, #createdFacGuids, facFailed
end

-- ------------------------------------------------------------------------------
-- Main Execution
-- ------------------------------------------------------------------------------
local function RunInit()
    print("==============================================================================")
    print("[ENTRE DOS TIERRAS] Initializing Airbases & Aircraft for Side: " .. SIDE_NAME)
    print("[MOROCCO INIT] Pre-scenario Oct 12-13 attrition mode: " .. tostring(APPLY_OCT12_ATTRITION))
    print("==============================================================================")

    EnsureSide(SIDE_NAME)
    local existing = IndexExistingBasesAndGroups(SIDE_NAME)

    local basesCreated = 0
    local basesSkipped = 0
    local basesFailed = 0
    local facilitiesCreated = 0
    local facilitiesFailed = 0
    local aircraftCreated = 0
    local aircraftFailed = 0

    for _, baseDef in ipairs(AIRBASES) do
        if existing[baseDef.name:lower()] then
            print(string.format("[MOROCCO INIT] SKIP (already exists): %s", baseDef.name))
            basesSkipped = basesSkipped + 1
        else
            local hostId, facOk, facErr = SpawnMultiUnitAirbase(baseDef)
            facilitiesCreated = facilitiesCreated + facOk
            facilitiesFailed = facilitiesFailed + facErr

            if not hostId then
                print(string.format("[MOROCCO INIT] ERROR: Failed to construct airbase group '%s'", baseDef.name))
                basesFailed = basesFailed + 1
            else
                basesCreated = basesCreated + 1
                print(string.format("[MOROCCO INIT] Created multi-unit base: %s (%d facilities) -> host %s",
                    baseDef.name, facOk, tostring(hostId)))

                local seqByPrefix = {}
                local baseAcCount = 0
                for _, entry in ipairs(baseDef.aircraft) do
                    local count = APPLY_OCT12_ATTRITION and entry.qty or (entry.qty_full or entry.qty)
                    seqByPrefix[entry.prefix] = seqByPrefix[entry.prefix] or 0
                    for _ = 1, count do
                        seqByPrefix[entry.prefix] = seqByPrefix[entry.prefix] + 1
                        local acName = string.format("%s #%d", entry.prefix, seqByPrefix[entry.prefix])
                        local okAc, acUnit = pcall(function()
                            return ScenEdit_AddUnit({
                                side = SIDE_NAME,
                                type = "Aircraft",
                                name = acName,
                                dbid = entry.dbid,
                                loadoutid = entry.loadoutid,
                                base = hostId
                            })
                        end)
                        if okAc and acUnit then
                            aircraftCreated = aircraftCreated + 1
                            baseAcCount = baseAcCount + 1
                        else
                            aircraftFailed = aircraftFailed + 1
                            print(string.format("[MOROCCO INIT]   ERROR spawning %s (DBID %d, Loadout %d) at %s: %s",
                                acName, entry.dbid, entry.loadoutid, baseDef.name, tostring(acUnit)))
                        end
                    end
                end
                print(string.format("[MOROCCO INIT]   -> Populated %d aircraft at %s", baseAcCount, baseDef.name))
            end
        end
    end

    print("------------------------------------------------------------------------------")
    print(string.format(
        "[MOROCCO INIT] Complete: Bases created=%d, skipped=%d, failed=%d | Facilities created=%d, failed=%d | Aircraft created=%d, failed=%d",
        basesCreated, basesSkipped, basesFailed, facilitiesCreated, facilitiesFailed, aircraftCreated, aircraftFailed))
    print("==============================================================================")
end

RunInit()
