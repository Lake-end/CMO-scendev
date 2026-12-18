-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) - ALGERIAN NATIONAL NAVY (ANP) INITIALIZATION
-- SCRIPT: NAVAL BASES (COMPOSITE), SURFACE SHIPS, SUBMARINES, AIRWINGS & BOATS v3
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Authoritative Source: ORBAT.md (End-2028 Scenario ORBAT) & DB3K v519
--
-- Features:
--   1. Idempotent: Safe to re-run; skips existing base groups, facilities, ships,
--      submarines, and hosted airwings/boats by exact unit/group name.
--   2. Composite (Non-Single-Unit, Destroyable) Naval Bases:
--        - Mers El Kébir (with Sub Pens), Algiers, Jijel (Djen Djen), Annaba
--        - Offshore water piers, dry docks & cranes; inland HQ/comms/ammo/fuel
--   3. Standalone Ships & Submarines (NO ship groups / fleets created):
--        - 8x Kilo SSKs (4x Pr.636M, 2x Pr.636.3, 2x Pr.877EKM) offshore
--        - 2x MEKO A-200AN, 2x Pr.20382 Tiger (Pr.20385 proxy), 3x C28A, 3x Type 056A
--        - 3x Koni II, 3x Nanuchka II, 3x Djebel Chenoua, 9x Osa II, 1x LPD Kalaat Béni Abbès
--        - Embarked helicopters (Lynx Mk300, AW.139) & landing craft/RHIBs (LCM-6, LCVP, RHIB)
-- ==============================================================================

local SIDE = "Algeria"

-- ==============================================================================
-- FACILITY TEMPLATES (DB3K v519 Verified)
-- ==============================================================================
local SUB_HQ_WATER_PARTS = {
    { role = "Pier-XL", dbid = 4121, name = "Pier (Extra Large 200-500m)",        count = 4 },
    { role = "Pier-VL", dbid = 4120, name = "Pier (Very Large 45.1-200m)",        count = 6 },
    { role = "Pier-L",  dbid = 4119, name = "Pier (Large 25.1-45m)",              count = 4 },
    { role = "SubPens", dbid = 4226, name = "Submarine Pens (4x Very Large Pier)", count = 2 },
    { role = "Dock-XL", dbid = 4225, name = "Dry Dock (Extra Large)",              count = 1 },
    { role = "Dock-VL", dbid = 4702, name = "Dry Dock (Very Large)",               count = 1 },
    { role = "Crane",   dbid = 4228, name = "Port Crane",                          count = 2 },
}

local STD_WATER_PARTS = {
    { role = "Pier-XL", dbid = 4121, name = "Pier (Extra Large 200-500m)", count = 4 },
    { role = "Pier-VL", dbid = 4120, name = "Pier (Very Large 45.1-200m)", count = 4 },
    { role = "Pier-L",  dbid = 4119, name = "Pier (Large 25.1-45m)",       count = 4 },
    { role = "Dock-XL", dbid = 4225, name = "Dry Dock (Extra Large)",       count = 1 },
    { role = "Dock-VL", dbid = 4702, name = "Dry Dock (Very Large)",        count = 1 },
    { role = "Crane",   dbid = 4228, name = "Port Crane",                   count = 2 },
}

local SMALL_WATER_PARTS = {
    { role = "Pier-XL", dbid = 4121, name = "Pier (Extra Large 200-500m)", count = 1 },
    { role = "Pier-VL", dbid = 4120, name = "Pier (Very Large 45.1-200m)", count = 3 },
    { role = "Pier-L",  dbid = 4119, name = "Pier (Large 25.1-45m)",       count = 4 },
    { role = "Crane",   dbid = 4228, name = "Port Crane",                   count = 1 },
}

local STD_LAND_PARTS = {
    { role = "HQ",      dbid = 2419, name = "Military Base (HQ & Barracks)",        count = 1 },
    { role = "CmdPost", dbid = 3730, name = "Naval Command Post",                   count = 1 },
    { role = "Comms",   dbid = 615,  name = "Building (Communication Hub)",         count = 1 },
    { role = "AmmoUG",  dbid = 325,  name = "Ammo Bunker (Underground Ordnance)",   count = 2 },
    { role = "AmmoSfc", dbid = 322,  name = "Ammo Bunker (Surface Depot)",          count = 2 },
    { role = "DieselB", dbid = 952,  name = "Diesel Bunker (750k Liter Tank)",      count = 2 },
    { role = "DieselT", dbid = 76,   name = "Diesel (750k Liter Tank)",             count = 2 },
    { role = "AvGasUG", dbid = 942,  name = "AvGas (750k Liter Underground Tank)",  count = 1 },
}

local SMALL_LAND_PARTS = {
    { role = "HQ",      dbid = 2419, name = "Naval Station (HQ & Barracks)",        count = 1 },
    { role = "Comms",   dbid = 615,  name = "Building (Communication Hub)",         count = 1 },
    { role = "AmmoSfc", dbid = 322,  name = "Ammo Bunker (Surface Depot)",          count = 2 },
    { role = "DieselT", dbid = 76,   name = "Diesel (750k Liter Tank)",             count = 2 },
}

-- ==============================================================================
-- COMPOSITE NAVAL BASES (4 Bases)
-- ==============================================================================
local NAVAL_BASES = {
    {
        name = "Mers El Kébir Naval Base",
        waterLat = 35.7520, waterLon = -0.6800,
        landLat  = 35.7020, landLon  = -0.7150,
        waterParts = SUB_HQ_WATER_PARTS,
        landParts  = STD_LAND_PARTS,
    },
    {
        name = "Algiers Naval Base",
        waterLat = 36.7920, waterLon = 3.0950,
        landLat  = 36.7620, landLon  = 3.0350,
        waterParts = STD_WATER_PARTS,
        landParts  = STD_LAND_PARTS,
    },
    {
        name = "Jijel Naval Base (Djen Djen)",
        waterLat = 36.8480, waterLon = 5.9000,
        landLat  = 36.7980, landLon  = 5.8820,
        waterParts = STD_WATER_PARTS,
        landParts  = SMALL_LAND_PARTS,
    },
    {
        name = "Annaba Naval Station",
        waterLat = 36.9220, waterLon = 7.8050,
        landLat  = 36.8900, landLon  = 7.7420,
        waterParts = SMALL_WATER_PARTS,
        landParts  = SMALL_LAND_PARTS,
    },
}

-- ==============================================================================
-- SHIPS & SUBMARINES (37 Hulls Total — Standalone, Un-grouped)
-- ==============================================================================
local SHIPS = {
    -- 1. Project 636M / 636.3 / 877EKM Kilo-class SSKs (8 hulls)
    { name = "021 Messali el Hadj",  type = "Submarine", dbid = 517, lat = 35.9200, lon = -0.7500, heading = 315, depth = 40, prof = 4 },
    { name = "022 Akram Pacha",      type = "Submarine", dbid = 517, lat = 35.9800, lon = -1.1500, heading = 300, depth = 40, prof = 4 },
    { name = "031 El Ouarsenis",     type = "Submarine", dbid = 517, lat = 36.3500, lon = -0.1000, heading = 270, depth = 40, prof = 4 },
    { name = "032 El Hoggar",        type = "Submarine", dbid = 517, lat = 36.7800, lon =  1.3500, heading = 290, depth = 40, prof = 4 },
    { name = "033 Tassili",          type = "Submarine", dbid = 771, lat = 36.9800, lon =  2.8500, heading = 310, depth = 40, prof = 4 },
    { name = "034 Aurès",            type = "Submarine", dbid = 771, lat = 36.0800, lon = -1.5500, heading = 275, depth = 40, prof = 4 },
    { name = "012 Rais Hadj Mubarek",type = "Submarine", dbid = 148, lat = 35.8600, lon = -0.6200, heading = 330, depth = 40, prof = 3 },
    { name = "013 El Hadj Slimane",  type = "Submarine", dbid = 148, lat = 37.0200, lon =  4.1000, heading = 340, depth = 40, prof = 3 },

    -- 2. MEKO A-200AN Frigates (2 hulls)
    {
        name = "910 Erradii",
        type = "Ship", dbid = 3020, lat = 35.8800, lon = -0.8800, heading = 310, prof = 4,
        aircraft = { { dbid = 4537, loadoutid = 23027, count = 1, prefix = "910 Lynx" } },
        boats    = { { dbid = 2315, type = "Ship", count = 2, prefix = "910 RHIB" } },
    },
    {
        name = "911 El Moudamir",
        type = "Ship", dbid = 3020, lat = 35.9800, lon = -0.5200, heading = 320, prof = 4,
        aircraft = { { dbid = 4537, loadoutid = 23027, count = 1, prefix = "911 Lynx" } },
        boats    = { { dbid = 2315, type = "Ship", count = 2, prefix = "911 RHIB" } },
    },

    -- 3. Project 20382 Tiger Corvettes (2 hulls, Pr.20385 Gremyashchy DBID 2812 proxy)
    {
        name = "950 El Kebir (Pr.20382)",
        type = "Ship", dbid = 2812, lat = 35.9800, lon = -0.4000, heading = 300, prof = 4,
        aircraft = { { dbid = 4537, loadoutid = 23027, count = 1, prefix = "950 Lynx" } },
    },
    {
        name = "951 El Djazair (Pr.20382)",
        type = "Ship", dbid = 2812, lat = 35.8400, lon = -0.9800, heading = 290, prof = 4,
        aircraft = { { dbid = 4537, loadoutid = 23027, count = 1, prefix = "951 Lynx" } },
    },

    -- 4. C28A Adhafer Heavy Corvettes (3 hulls)
    {
        name = "920 Adhafer",
        type = "Ship", dbid = 2976, lat = 36.9000, lon = 3.0500, heading = 350, prof = 3,
        aircraft = { { dbid = 4537, loadoutid = 23028, count = 1, prefix = "920 Lynx" } },
        boats    = { { dbid = 2315, type = "Ship", count = 1, prefix = "920 RHIB" } },
    },
    {
        name = "921 El Fatih",
        type = "Ship", dbid = 2976, lat = 35.8500, lon = -0.7800, heading = 315, prof = 3,
        aircraft = { { dbid = 4537, loadoutid = 23028, count = 1, prefix = "921 Lynx" } },
        boats    = { { dbid = 2315, type = "Ship", count = 1, prefix = "921 RHIB" } },
    },
    {
        name = "922 Ezzadjer",
        type = "Ship", dbid = 2976, lat = 36.9400, lon = 5.8800, heading = 340, prof = 3,
        aircraft = { { dbid = 4537, loadoutid = 23028, count = 1, prefix = "922 Lynx" } },
        boats    = { { dbid = 2315, type = "Ship", count = 1, prefix = "922 RHIB" } },
    },

    -- 5. Type 056A Corvettes (3 hulls)
    {
        name = "940 El Mutasadi",
        type = "Ship", dbid = 4977, lat = 36.9200, lon = 5.9500, heading = 345, prof = 3,
        aircraft = { { dbid = 4538, loadoutid = 23031, count = 1, prefix = "940 Lynx" } },
        boats    = { { dbid = 2315, type = "Ship", count = 1, prefix = "940 RHIB" } },
    },
    {
        name = "941 El Mouncif",
        type = "Ship", dbid = 4977, lat = 36.9500, lon = 3.1800, heading = 355, prof = 3,
        aircraft = { { dbid = 4538, loadoutid = 23031, count = 1, prefix = "941 Lynx" } },
        boats    = { { dbid = 2315, type = "Ship", count = 1, prefix = "941 RHIB" } },
    },
    {
        name = "942 El Moutawakil",
        type = "Ship", dbid = 4977, lat = 35.8800, lon = -1.1000, heading = 295, prof = 3,
        aircraft = { { dbid = 4538, loadoutid = 23031, count = 1, prefix = "942 Lynx" } },
        boats    = { { dbid = 2315, type = "Ship", count = 1, prefix = "942 RHIB" } },
    },

    -- 6. Koni II Frigates (3 hulls)
    { name = "901 Mourad Rais",  type = "Ship", dbid = 1410, lat = 35.9000, lon = -0.6800, heading = 310, prof = 3 },
    { name = "902 Rais Kellich", type = "Ship", dbid = 1410, lat = 35.9200, lon = -0.5800, heading = 320, prof = 3 },
    { name = "903 Rais Korfou",  type = "Ship", dbid = 1410, lat = 36.9300, lon =  3.1200, heading = 350, prof = 3 },

    -- 7. Nanuchka II Corvettes (3 hulls)
    { name = "801 Rais Hamidou", type = "Ship", dbid = 1412, lat = 35.9100, lon = -0.8400, heading = 305, prof = 3 },
    { name = "802 Salah Rais",   type = "Ship", dbid = 1412, lat = 36.9300, lon =  2.9800, heading = 335, prof = 3 },
    { name = "803 Rais Ali",     type = "Ship", dbid = 1412, lat = 37.0300, lon =  7.8800, heading = 350, prof = 3 },

    -- 8. Djebel Chenoua Corvettes (3 hulls)
    {
        name = "351 Djebel Chenoua",
        type = "Ship", dbid = 3099, lat = 35.8800, lon = -0.7400, heading = 315, prof = 3,
        boats = { { dbid = 2315, type = "Ship", count = 1, prefix = "351 RHIB" } },
    },
    {
        name = "352 El Chihab",
        type = "Ship", dbid = 3099, lat = 36.9100, lon = 3.1600, heading = 350, prof = 3,
        boats = { { dbid = 2315, type = "Ship", count = 1, prefix = "352 RHIB" } },
    },
    {
        name = "353 El Kirch",
        type = "Ship", dbid = 3099, lat = 36.9000, lon = 5.8400, heading = 335, prof = 3,
        boats = { { dbid = 2315, type = "Ship", count = 1, prefix = "353 RHIB" } },
    },

    -- 9. Osa II Missile Boats (9 hulls)
    { name = "644 Osa II", type = "Ship", dbid = 3029, lat = 35.2200, lon = -1.8800, heading = 330, prof = 3 },
    { name = "645 Osa II", type = "Ship", dbid = 3029, lat = 35.4200, lon = -1.4200, heading = 320, prof = 3 },
    { name = "646 Osa II", type = "Ship", dbid = 3029, lat = 35.8600, lon = -0.6400, heading = 340, prof = 3 },
    { name = "647 Osa II", type = "Ship", dbid = 3029, lat = 35.9600, lon = -0.4800, heading = 345, prof = 3 },
    { name = "648 Osa II", type = "Ship", dbid = 3029, lat = 35.9600, lon = -0.2400, heading = 330, prof = 3 },
    { name = "649 Osa II", type = "Ship", dbid = 3029, lat = 36.9000, lon =  3.0400, heading = 355, prof = 3 },
    { name = "650 Osa II", type = "Ship", dbid = 3029, lat = 36.9200, lon =  3.2200, heading = 355, prof = 3 },
    { name = "651 Osa II", type = "Ship", dbid = 3029, lat = 36.9500, lon =  5.7800, heading = 340, prof = 3 },
    { name = "652 Osa II", type = "Ship", dbid = 3029, lat = 37.0400, lon =  7.7800, heading = 350, prof = 3 },

    -- 10. Amphibious Command Ship / LPD (1 hull)
    {
        name = "474 Kalaat Béni Abbès",
        type = "Ship", dbid = 2843, lat = 36.9300, lon = 3.1000, heading = 345, prof = 4,
        aircraft = {
            { dbid = 4537, loadoutid = 23027, count = 2, prefix = "474 Lynx" },
            { dbid = 8026, loadoutid = 20297, count = 1, prefix = "474 AW139" },
        },
        boats = {
            { dbid = 2845, type = "Ship", count = 3, prefix = "474 LCM-6" },
            { dbid = 2844, type = "Ship", count = 3, prefix = "474 LCVP" },
        },
    },
}

-- ==============================================================================
-- HELPERS (Idempotent, CMO_Intellisense-Clean)
-- ==============================================================================
local COMPACT_OFFSETS = {
    {  0.0000,  0.0000 }, {  0.0012,  0.0015 }, { -0.0012,  0.0015 },
    {  0.0012, -0.0015 }, { -0.0012, -0.0015 }, {  0.0024,  0.0000 },
    { -0.0024,  0.0000 }, {  0.0000,  0.0030 }, {  0.0000, -0.0030 },
    {  0.0024,  0.0030 }, { -0.0024,  0.0030 }, {  0.0024, -0.0030 },
    { -0.0024, -0.0030 }, {  0.0036,  0.0015 }, { -0.0036,  0.0015 },
    {  0.0036, -0.0015 }, { -0.0036, -0.0015 }, {  0.0012,  0.0045 },
    { -0.0012,  0.0045 }, {  0.0012, -0.0045 }, { -0.0012, -0.0045 },
    {  0.0048,  0.0000 }, { -0.0048,  0.0000 }, {  0.0036,  0.0035 },
}

local function EnsureSide(sideName)
    local ok, sideObj = pcall(VP_GetSide, { side = sideName })
    if not ok or sideObj == nil then
        ScenEdit_AddSide({ name = sideName })
    end
end

local function BuildExistingIndex(sideName)
    local existing = {}
    local ok, sideObj = pcall(VP_GetSide, { side = sideName })
    if not ok or sideObj == nil then return existing end

    local function indexList(cat)
        local list = {}
        local okList, res = pcall(function() return sideObj:unitsBy(cat) end)
        if okList and type(res) == "table" then list = res end
        for _, u in ipairs(list) do
            if u.name then existing[u.name] = u.guid end
        end
    end

    indexList("Group")
    indexList("Facility")
    indexList("Ship")
    indexList("Submarine")
    indexList("Aircraft")
    return existing
end

local function SpawnCompositeParts(baseName, parts, anchorLat, anchorLon, offsetStartIdx, existing, createdCount)
    local idx = offsetStartIdx
    local localCreated = 0
    for _, part in ipairs(parts) do
        local qty = part.count or 1
        for i = 1, qty do
            local unitName = (qty == 1)
                and string.format("%s — %s", baseName, part.name)
                or  string.format("%s — %s #%d", baseName, part.name, i)
            if not existing[unitName] then
                idx = idx + 1
                local off = COMPACT_OFFSETS[((idx - 1) % #COMPACT_OFFSETS) + 1]
                local u = ScenEdit_AddUnit({
                    side = SIDE,
                    type = "Facility",
                    name = unitName,
                    dbid = part.dbid,
                    latitude  = anchorLat + off[1],
                    longitude = anchorLon + off[2],
                    heading = 0,
                    proficiency = 3,
                })
                if u ~= nil then
                    ScenEdit_SetUnit({ guid = u.guid, group = baseName })
                    existing[unitName] = u.guid
                    localCreated = localCreated + 1
                end
            else
                idx = idx + 1
            end
        end
    end
    return idx, createdCount + localCreated
end

local function HostSubUnit(hostUnit, hostLat, hostLon, spec, idx, existing)
    local uName = string.format("%s #%d", spec.prefix, idx)
    if existing[uName] then return false end

    local payload = {
        side = SIDE,
        type = spec.type,
        name = uName,
        dbid = spec.dbid,
        base = hostUnit.guid,
        proficiency = hostUnit.proficiency or 3,
    }
    if spec.loadoutid then payload.loadoutid = spec.loadoutid end

    local u = ScenEdit_AddUnit(payload)
    if u ~= nil then
        existing[uName] = u.guid
        return true
    end

    local fallback = {
        side = SIDE,
        type = spec.type,
        name = uName,
        dbid = spec.dbid,
        latitude = hostLat,
        longitude = hostLon,
        heading = 0,
        proficiency = 3,
    }
    if spec.type == "Submarine" then fallback.depth = 0 end
    if spec.loadoutid then fallback.loadoutid = spec.loadoutid end

    local raw = ScenEdit_AddUnit(fallback)
    if raw ~= nil then
        local hosted = ScenEdit_HostUnitToParent({
            HostedUnitNameOrID = raw.guid,
            SelectedHostNameOrID = hostUnit.guid,
        })
        if hosted then
            existing[uName] = raw.guid
            return true
        else
            ScenEdit_DeleteUnit({ guid = raw.guid })
        end
    end
    return false
end

-- ==============================================================================
-- EXECUTION
-- ==============================================================================
EnsureSide(SIDE)
local existing = BuildExistingIndex(SIDE)

local basesBuilt, facCreated, shipsCreated, subsCreated, airCreated, boatsCreated = 0, 0, 0, 0, 0, 0

for _, baseDef in ipairs(NAVAL_BASES) do
    local before = facCreated
    local wIdx = 0
    wIdx, facCreated = SpawnCompositeParts(baseDef.name, baseDef.waterParts, baseDef.waterLat, baseDef.waterLon, wIdx, existing, facCreated)
    local _lIdx
    _lIdx, facCreated = SpawnCompositeParts(baseDef.name, baseDef.landParts,  baseDef.landLat,  baseDef.landLon,  0,    existing, facCreated)
    if facCreated > before then basesBuilt = basesBuilt + 1 end
end

for _, shipDef in ipairs(SHIPS) do
    local hostUnit = nil
    if existing[shipDef.name] then
        local ok, fetched = pcall(ScenEdit_GetUnit, { guid = existing[shipDef.name] })
        if ok then hostUnit = fetched end
    else
        local addTable = {
            side = SIDE,
            type = shipDef.type,
            name = shipDef.name,
            dbid = shipDef.dbid,
            latitude  = shipDef.lat,
            longitude = shipDef.lon,
            heading   = shipDef.heading or 0,
            proficiency = shipDef.prof or 3,
        }
        if shipDef.type == "Submarine" and shipDef.depth then
            addTable.depth = shipDef.depth
        end
        hostUnit = ScenEdit_AddUnit(addTable)
        if hostUnit ~= nil then
            existing[shipDef.name] = hostUnit.guid
            if shipDef.type == "Submarine" then
                subsCreated = subsCreated + 1
            else
                shipsCreated = shipsCreated + 1
            end
        end
    end

    if hostUnit ~= nil then
        if shipDef.aircraft then
            for _, acSpec in ipairs(shipDef.aircraft) do
                for i = 1, acSpec.count do
                    local spec = { type = "Aircraft", dbid = acSpec.dbid, loadoutid = acSpec.loadoutid, prefix = acSpec.prefix }
                    if HostSubUnit(hostUnit, shipDef.lat, shipDef.lon, spec, i, existing) then
                        airCreated = airCreated + 1
                    end
                end
            end
        end

        if shipDef.boats then
            for _, btSpec in ipairs(shipDef.boats) do
                for i = 1, btSpec.count do
                    if HostSubUnit(hostUnit, shipDef.lat, shipDef.lon, btSpec, i, existing) then
                        boatsCreated = boatsCreated + 1
                    end
                end
            end
        end
    end
end

print(string.format(
    "[ALGERIA NAVY INIT v3] Bases touched: %d (%d facilities) | Ships: %d | Subs: %d | Embarked Aircraft: %d | Boats/Craft: %d",
    basesBuilt, facCreated, shipsCreated, subsCreated, airCreated, boatsCreated
))
