-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) — OPERATION ALBORAN
-- SCRIPT: ONE-SHOT AIRBASE & AIRCRAFT INITIALIZER — ALGERIA v2
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Side: "Algeria"
-- Mode: Multi-Unit Airfields built from individual targetable Facility parts
--       (Runways, Runway-Grade Taxiways, Access Points, HAS, Hangars, Tarmacs,
--       Control Tower, Ammo Bunkers, AvGas Tanks) bound into named groups.
-- Coastal airfields (Bousfer) are pulled ~1.5 NM inland with compact facility
-- offsets (<= +/-0.004 deg lat, +/-0.005 deg lon) to prevent water placement errors.
--
-- Usage:
--   Execute ONCE in the CMO Lua Console in Scenario Edit mode.
--   Script is idempotent: existing bases/groups with matching names are skipped.
-- ==============================================================================

local SIDE_NAME = "Algeria"

-- Verified DB3K v519 Facility Part DBIDs:
--   35   = Runway (3200m)
--   757  = Runway (4000m)
--   1422 = Runway-Grade Taxiway (3200m)
--   353  = Runway Access Point (Very Large Aircraft)
--   306  = Runway Access Point (Large Aircraft)
--   52   = A/C Hardened Aircraft Shelter (4x Large Aircraft)
--   9    = A/C Hangar (4x Large Aircraft)
--   92   = A/C Hangar (2x Very Large Aircraft)
--   198  = A/C Hangar (4x Very Large Aircraft)
--   227  = A/C Hangar (4x Medium Aircraft)
--   103  = A/C Tarmac Space (4x Very Large Aircraft)
--   186  = A/C Tarmac Space (4x Large Aircraft)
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
    [9]    = "Hangar (4x Large)",
    [92]   = "Hangar (2x VLA)",
    [198]  = "Hangar (4x VLA)",
    [227]  = "Hangar (4x Medium)",
    [103]  = "Tarmac (4x VLA)",
    [186]  = "Tarmac (4x Large)",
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
    { -0.0036, -0.0030 }, { 0.0024, 0.0045 }, { 0.0024, -0.0045 }, { -0.0024, 0.0045 },
    { -0.0024, -0.0045 },
}

local AIRBASES = {
    {
        name = "Bousfer AB (Oran)",
        lat = 35.7060,
        lon = -0.7980, -- Pulled ~1.5 NM S-SE inland from coast (35.7316, -0.8047)
        parts = {
            { dbid = 35, qty = 2 }, { dbid = 1422, qty = 1 }, { dbid = 353, qty = 3 },
            { dbid = 92, qty = 1 }, { dbid = 103, qty = 1 },
            { dbid = 52,  qty = 6 }, { dbid = 9, qty = 4 }, { dbid = 186, qty = 4 },
            { dbid = 227, qty = 4 }, { dbid = 190, qty = 2 },
            { dbid = 3, qty = 1 }, { dbid = 325, qty = 2 }, { dbid = 322, qty = 1 }, { dbid = 942, qty = 2 },
        },
        aircraft = {
            -- 18x Su-30MKA
            { dbid = 3206, loadoutid = 17171, qty = 10, prefix = "Bousfer Su-30MKA",      role = "CAP (R-77)" },
            { dbid = 3206, loadoutid = 17180, qty = 6,  prefix = "Bousfer Su-30MKA",      role = "ASuW (Kh-31A)" },
            { dbid = 3206, loadoutid = 17182, qty = 2,  prefix = "Bousfer Su-30MKA",      role = "Strike (Kh-59M)" },
            -- 12x Su-35S
            { dbid = 7629, loadoutid = 11076, qty = 10, prefix = "Bousfer Su-35S",        role = "CAP (R-77-1)" },
            { dbid = 7629, loadoutid = 21755, qty = 2,  prefix = "Bousfer Su-35S",        role = "SEAD (Kh-31PD)" },
            -- 24x MiG-29M2 (DBID 4868 export MiG-29M2 with R-77 & Kh-31AD)
            { dbid = 4868, loadoutid = 26627, qty = 16, prefix = "Bousfer MiG-29M2",      role = "CAP (R-77)" },
            { dbid = 4868, loadoutid = 28380, qty = 8,  prefix = "Bousfer MiG-29M2",      role = "Maritime Strike (Kh-31AD)" },
            -- 1x Il-20M Coot A
            { dbid = 2178, loadoutid = 8042,  qty = 1,  prefix = "Bousfer Il-20M",        role = "ELINT Recon" },
            -- 12x UCAVs (6x Wing Loong II + 6x Orion-E)
            { dbid = 6780, loadoutid = 26100, qty = 6,  prefix = "Bousfer Wing Loong II", role = "UCAV (AKD-10)" },
            { dbid = 8324, loadoutid = 36309, qty = 6,  prefix = "Bousfer Orion-E",       role = "UCAV (AT-14 Kh-BPLA)" },
        }
    },
    {
        name = "Tafraoui AB (Oran South)",
        lat = 35.5407,
        lon = -0.5315,
        parts = {
            { dbid = 35,  qty = 1 }, { dbid = 306, qty = 2 },
            { dbid = 227, qty = 5 }, { dbid = 190, qty = 4 }, { dbid = 181, qty = 3 },
            { dbid = 3, qty = 1 }, { dbid = 325, qty = 2 }, { dbid = 322, qty = 1 }, { dbid = 942, qty = 2 },
        },
        aircraft = {
            { dbid = 4583, loadoutid = 23235, qty = 14, prefix = "Tafraoui Mi-28NE",    role = "Attack Helo (AT-9 Spiral-2)" },
            { dbid = 1657, loadoutid = 6089,  qty = 10, prefix = "Tafraoui Mi-24MKIII", role = "Attack Helo (Ingwe)" },
            { dbid = 7617, loadoutid = 25725, qty = 6,  prefix = "Tafraoui CH-5",       role = "UCAV (AR-1/AR-2)" },
            { dbid = 8324, loadoutid = 36309, qty = 6,  prefix = "Tafraoui Orion-E",    role = "UCAV (AT-14 Kh-BPLA)" },
        }
    },
    {
        name = "Oum El Bouaghi AB (Ain Beida)",
        lat = 35.8733,
        lon = 7.2693,
        parts = {
            { dbid = 35, qty = 2 }, { dbid = 1422, qty = 1 }, { dbid = 353, qty = 3 },
            { dbid = 52, qty = 8 }, { dbid = 9, qty = 3 }, { dbid = 186, qty = 2 },
            { dbid = 3, qty = 1 }, { dbid = 325, qty = 2 }, { dbid = 322, qty = 1 }, { dbid = 942, qty = 2 },
        },
        aircraft = {
            -- 18x Su-30MKA
            { dbid = 3206, loadoutid = 17171, qty = 12, prefix = "Oum El Bouaghi Su-30MKA", role = "CAP (R-77)" },
            { dbid = 3206, loadoutid = 17180, qty = 6,  prefix = "Oum El Bouaghi Su-30MKA", role = "ASuW (Kh-31A)" },
            -- 12x Su-35S
            { dbid = 7629, loadoutid = 11076, qty = 10, prefix = "Oum El Bouaghi Su-35S",   role = "CAP (R-77-1)" },
            { dbid = 7629, loadoutid = 21755, qty = 2,  prefix = "Oum El Bouaghi Su-35S",   role = "SEAD (Kh-31PD)" },
            -- 8x Su-57E Felon
            { dbid = 7656, loadoutid = 1779,  qty = 4,  prefix = "Oum El Bouaghi Su-57E",   role = "Long-Range CAP (R-37M)" },
            { dbid = 7656, loadoutid = 1770,  qty = 4,  prefix = "Oum El Bouaghi Su-57E",   role = "Stealth CAP (R-77M)" },
        }
    },
    {
        name = "Ain Oussera AB",
        lat = 35.5254,
        lon = 2.8787,
        parts = {
            { dbid = 35, qty = 1 }, { dbid = 306, qty = 2 },
            { dbid = 52, qty = 4 }, { dbid = 9, qty = 2 }, { dbid = 186, qty = 1 },
            { dbid = 3, qty = 1 }, { dbid = 325, qty = 2 }, { dbid = 322, qty = 1 }, { dbid = 942, qty = 2 },
        },
        aircraft = {
            -- 6x Su-57E Felon
            { dbid = 7656, loadoutid = 1770,  qty = 4, prefix = "Ain Oussera Su-57E",  role = "Stealth CAP (R-77M)" },
            { dbid = 7656, loadoutid = 33309, qty = 2, prefix = "Ain Oussera Su-57E",  role = "Stealth Strike (Kh-59M)" },
            -- 8x Su-34ME Fullback
            { dbid = 8174, loadoutid = 27105, qty = 4, prefix = "Ain Oussera Su-34ME", role = "Maritime Strike (Kh-35U)" },
            { dbid = 8174, loadoutid = 27104, qty = 4, prefix = "Ain Oussera Su-34ME", role = "Standoff Strike (Kh-59M)" },
        }
    },
    {
        name = "Laghouat AB",
        lat = 33.7654,
        lon = 2.9281,
        parts = {
            { dbid = 35, qty = 2 }, { dbid = 353, qty = 2 },
            { dbid = 52, qty = 5 }, { dbid = 9, qty = 3 }, { dbid = 186, qty = 2 },
            { dbid = 3, qty = 1 }, { dbid = 325, qty = 2 }, { dbid = 322, qty = 1 }, { dbid = 942, qty = 2 },
        },
        aircraft = {
            -- 8x Su-34ME Fullback
            { dbid = 8174, loadoutid = 27105, qty = 4,  prefix = "Laghouat Su-34ME",  role = "Maritime Strike (Kh-35U)" },
            { dbid = 8174, loadoutid = 32886, qty = 4,  prefix = "Laghouat Su-34ME",  role = "UMPK Glide Bomb (Long-Range)" },
            -- 16x Su-24MK2 (DBID 600 Fencer D with Kh-31P/Kh-59M)
            { dbid = 600,  loadoutid = 1319,  qty = 10, prefix = "Laghouat Su-24MK2", role = "SEAD (Kh-31P ARM)" },
            { dbid = 600,  loadoutid = 1338,  qty = 6,  prefix = "Laghouat Su-24MK2", role = "Strike (Kh-59M)" },
        }
    },
    {
        name = "Mecheria AB",
        lat = 33.5339,
        lon = -0.2513,
        parts = {
            { dbid = 35, qty = 1 }, { dbid = 1422, qty = 1 }, { dbid = 306, qty = 2 },
            { dbid = 52, qty = 5 }, { dbid = 9, qty = 2 }, { dbid = 186, qty = 2 },
            { dbid = 3, qty = 1 }, { dbid = 325, qty = 2 }, { dbid = 322, qty = 1 }, { dbid = 942, qty = 2 },
        },
        aircraft = {
            -- 8x Su-34ME Fullback
            { dbid = 8174, loadoutid = 27102, qty = 4, prefix = "Mecheria Su-34ME",  role = "SEAD (Kh-31P)" },
            { dbid = 8174, loadoutid = 32886, qty = 4, prefix = "Mecheria Su-34ME",  role = "UMPK Glide Bomb (Long-Range)" },
            -- 14x Su-24MK2
            { dbid = 600,  loadoutid = 1319,  qty = 8, prefix = "Mecheria Su-24MK2", role = "SEAD (Kh-31P ARM)" },
            { dbid = 600,  loadoutid = 1338,  qty = 6, prefix = "Mecheria Su-24MK2", role = "Strike (Kh-59M)" },
        }
    },
    {
        name = "Boufarik AB",
        lat = 36.5509,
        lon = 2.8777,
        parts = {
            { dbid = 757, qty = 2 }, { dbid = 353, qty = 3 },
            { dbid = 198, qty = 2 }, { dbid = 103, qty = 2 },
            { dbid = 3, qty = 1 }, { dbid = 325, qty = 2 }, { dbid = 942, qty = 2 }, { dbid = 453, qty = 2 },
        },
        aircraft = {
            { dbid = 1656, loadoutid = 14795, qty = 6, prefix = "Boufarik Il-78 Midas", role = "Aerial Refueling Tanker" },
            { dbid = 2178, loadoutid = 8042,  qty = 1, prefix = "Boufarik Il-20M",      role = "ELINT Recon" },
        }
    },
    {
        name = "Ouargla AB",
        lat = 31.9196,
        lon = 5.4105,
        parts = {
            { dbid = 35, qty = 1 }, { dbid = 306, qty = 2 },
            { dbid = 52, qty = 4 }, { dbid = 9, qty = 2 }, { dbid = 186, qty = 2 },
            { dbid = 3, qty = 1 }, { dbid = 325, qty = 2 }, { dbid = 322, qty = 1 }, { dbid = 942, qty = 2 },
        },
        aircraft = {
            { dbid = 3206, loadoutid = 17171, qty = 12, prefix = "Ouargla Su-30MKA", role = "CAP (R-77)" },
            { dbid = 3206, loadoutid = 17182, qty = 6,  prefix = "Ouargla Su-30MKA", role = "Strike (Kh-59M)" },
        }
    },
    {
        name = "Tindouf AB",
        lat = 27.7019,
        lon = -8.1701,
        parts = {
            { dbid = 35, qty = 2 }, { dbid = 353, qty = 2 },
            { dbid = 52, qty = 4 }, { dbid = 9, qty = 2 }, { dbid = 186, qty = 2 }, { dbid = 181, qty = 4 },
            { dbid = 3, qty = 1 }, { dbid = 325, qty = 2 }, { dbid = 322, qty = 1 }, { dbid = 942, qty = 2 },
        },
        aircraft = {
            { dbid = 3206, loadoutid = 17171, qty = 12, prefix = "Tindouf Su-30MKA",      role = "CAP (R-77)" },
            { dbid = 3206, loadoutid = 17182, qty = 6,  prefix = "Tindouf Su-30MKA",      role = "Strike (Kh-59M)" },
            { dbid = 6780, loadoutid = 26100, qty = 8,  prefix = "Tindouf Wing Loong II", role = "UCAV (AKD-10)" },
            { dbid = 7617, loadoutid = 25725, qty = 4,  prefix = "Tindouf CH-5",          role = "UCAV (AR-1/AR-2)" },
            { dbid = 8324, loadoutid = 36309, qty = 4,  prefix = "Tindouf Orion-E",       role = "UCAV (AT-14 Kh-BPLA)" },
        }
    },
    {
        name = "Béchar AB (Boudghene Ben Ali Lotfi)",
        lat = 31.6406,
        lon = -2.2654,
        parts = {
            { dbid = 35,  qty = 1 }, { dbid = 306, qty = 2 },
            { dbid = 227, qty = 5 }, { dbid = 190, qty = 4 }, { dbid = 181, qty = 4 },
            { dbid = 3, qty = 1 }, { dbid = 325, qty = 2 }, { dbid = 322, qty = 1 }, { dbid = 942, qty = 2 },
        },
        aircraft = {
            { dbid = 4583, loadoutid = 23235, qty = 14, prefix = "Bechar Mi-28NE",       role = "Attack Helo (AT-9 Spiral-2)" },
            { dbid = 1657, loadoutid = 6089,  qty = 10, prefix = "Bechar Mi-24MKIII",    role = "Attack Helo (Ingwe)" },
            { dbid = 6780, loadoutid = 26100, qty = 6,  prefix = "Bechar Wing Loong II", role = "UCAV (AKD-10)" },
            { dbid = 4786, loadoutid = 26061, qty = 6,  prefix = "Bechar CH-4B",         role = "UCAV (AR-1/LS-6)" },
            { dbid = 8324, loadoutid = 36309, qty = 4,  prefix = "Bechar Orion-E",       role = "UCAV (AT-14 Kh-BPLA)" },
        }
    },
    {
        name = "Biskra AB",
        lat = 34.8007,
        lon = 5.7385,
        parts = {
            { dbid = 35,  qty = 1 }, { dbid = 306, qty = 2 },
            { dbid = 227, qty = 5 }, { dbid = 190, qty = 3 },
            { dbid = 3, qty = 1 }, { dbid = 325, qty = 2 }, { dbid = 322, qty = 1 }, { dbid = 942, qty = 2 },
        },
        aircraft = {
            { dbid = 4583, loadoutid = 23235, qty = 14, prefix = "Biskra Mi-28NE",    role = "Attack Helo (AT-9 Spiral-2)" },
            { dbid = 1657, loadoutid = 6089,  qty = 10, prefix = "Biskra Mi-24MKIII", role = "Attack Helo (Ingwe)" },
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
    print("[ALGERIA INIT] Creating missing side '" .. sideName .. "'...")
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
                print(string.format("[ALGERIA INIT]   ERROR spawning facility '%s' (DBID %d at %.4f, %.4f): %s",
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
            print(string.format("[ALGERIA INIT] SKIP (already exists): %s", baseDef.name))
            basesSkipped = basesSkipped + 1
        else
            local hostId, facOk, facErr = SpawnMultiUnitAirbase(baseDef)
            facilitiesCreated = facilitiesCreated + facOk
            facilitiesFailed = facilitiesFailed + facErr

            if not hostId then
                print(string.format("[ALGERIA INIT] ERROR: Failed to construct airbase group '%s'", baseDef.name))
                basesFailed = basesFailed + 1
            else
                basesCreated = basesCreated + 1
                print(string.format("[ALGERIA INIT] Created multi-unit base: %s (%d facilities) -> host %s",
                    baseDef.name, facOk, tostring(hostId)))

                local seqByPrefix = {}
                local baseAcCount = 0
                for _, entry in ipairs(baseDef.aircraft) do
                    seqByPrefix[entry.prefix] = seqByPrefix[entry.prefix] or 0
                    for _ = 1, entry.qty do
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
                            print(string.format("[ALGERIA INIT]   ERROR spawning %s (DBID %d, Loadout %d) at %s: %s",
                                acName, entry.dbid, entry.loadoutid, baseDef.name, tostring(acUnit)))
                        end
                    end
                end
                print(string.format("[ALGERIA INIT]   -> Populated %d aircraft at %s", baseAcCount, baseDef.name))
            end
        end
    end

    print("------------------------------------------------------------------------------")
    print(string.format(
        "[ALGERIA INIT] Complete: Bases created=%d, skipped=%d, failed=%d | Facilities created=%d, failed=%d | Aircraft created=%d, failed=%d",
        basesCreated, basesSkipped, basesFailed, facilitiesCreated, facilitiesFailed, aircraftCreated, aircraftFailed))
    print("==============================================================================")
end

RunInit()
