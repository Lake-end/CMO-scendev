-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) - ROYAL MOROCCAN NAVY INITIALIZATION
-- SCRIPT: NAVAL BASES (COMPOSITE), SURFACE SHIPS, AIRWINGS & BOATS v3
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
--      and hosted airwings/boats by exact unit/group name.
--   2. Composite (Non-Single-Unit, Destroyable) Naval Bases:
--        - 1st Naval Base (Ksar Sghir), 2nd Naval Base (Casablanca), Nador Station
--        - Offshore water piers, dry docks & cranes; inland HQ/comms/ammo/fuel
--   3. Standalone Ships (NO ship groups / fleets created; 0 submarines):
--        - 1x FREMM (F-701 Mohammed VI), 3x SIGMA (F-613..F-615), 1x Avante 1800 OPV
--        - 2x Floréal, 1x Descubierta, 3x OPV-70, 4x OPV-64, 2x Osprey 55, 3x Rodman 101
--        - Embarked helicopters (Bell 412EPI, AS.565MA Panther) & RHIBs
--        - Optional Oct 12-13 Kalibr strike crippling damage on F-615 SIGMA
-- ==============================================================================

local SIDE = "Morocco"

-- Set to false if you want F-615 Allal Ben Abdellah spawned undamaged with embarked helo
local APPLY_OCT12_ATTRITION = true

-- ==============================================================================
-- FACILITY TEMPLATES (DB3K v519 Verified)
-- ==============================================================================
local STD_WATER_PARTS = {
    { role = "Pier-XL", dbid = 4121, name = "Pier (Extra Large 200-500m)", count = 3 },
    { role = "Pier-VL", dbid = 4120, name = "Pier (Very Large 45.1-200m)", count = 5 },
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
    { role = "AmmoSfc", dbid = 322,  name = "Ammo Bunker (Surface Depot)",          count = 1 },
    { role = "DieselT", dbid = 76,   name = "Diesel (750k Liter Tank)",             count = 2 },
}

-- ==============================================================================
-- COMPOSITE NAVAL BASES (3 Bases)
-- ==============================================================================
local NAVAL_BASES = {
    {
        name = "1st Naval Base (Ksar Sghir)",
        waterLat = 35.8700, waterLon = -5.5650,
        landLat  = 35.8150, landLon  = -5.5620,
        waterParts = STD_WATER_PARTS,
        landParts  = STD_LAND_PARTS,
    },
    {
        name = "2nd Naval Base (Casablanca)",
        waterLat = 33.6350, waterLon = -7.6300,
        landLat  = 33.5840, landLon  = -7.5900,
        waterParts = STD_WATER_PARTS,
        landParts  = STD_LAND_PARTS,
    },
    {
        name = "Nador Naval Station",
        waterLat = 35.2800, waterLon = -2.8600,
        landLat  = 35.2450, landLon  = -2.9550,
        waterParts = SMALL_WATER_PARTS,
        landParts  = SMALL_LAND_PARTS,
    },
}

-- ==============================================================================
-- SHIPS (20 Hulls Total — Standalone, Un-grouped; 0 Submarines)
-- ==============================================================================
local SHIPS = {
    -- 1. Flagship FREMM Aquitaine-class (1 hull)
    {
        name = "F-701 Mohammed VI",
        type = "Ship", dbid = 2368, lat = 35.9300, lon = -5.6800, heading = 45, prof = 4,
        aircraft = {
            { dbid = 8338, loadoutid = 36630, count = 1, prefix = "F701 Bell 412EPI" },
            { dbid = 3150, loadoutid = 16702, count = 1, prefix = "F701 Panther" },
        },
        boats = {
            { dbid = 2315, type = "Ship", count = 2, prefix = "F701 RHIB" },
        },
    },

    -- 2. SIGMA Light Frigates (3 hulls; F-615 crippled in Oct 12-13 Kalibr strike)
    {
        name = "F-613 Tarik Ben Ziyad",
        type = "Ship", dbid = 2366, lat = 33.7200, lon = -7.7500, heading = 315, prof = 3,
        aircraft = { { dbid = 3150, loadoutid = 16702, count = 1, prefix = "F613 Panther" } },
    },
    {
        name = "F-614 Sultan Moulay Ismail",
        type = "Ship", dbid = 2365, lat = 35.9550, lon = -5.5800, heading = 60, prof = 3,
        aircraft = { { dbid = 3150, loadoutid = 16702, count = 1, prefix = "F614 Panther" } },
    },
    {
        name = "F-615 Allal Ben Abdellah",
        type = "Ship", dbid = 2365, lat = 35.9200, lon = -5.5800, heading = 0, prof = 3,
        oct12Damage = true,
        aircraft = { { dbid = 3150, loadoutid = 16702, count = 1, prefix = "F615 Panther" } },
    },

    -- 3. Avante 1800 OPV (1 hull)
    {
        name = "P-350 Avante 1800",
        type = "Ship", dbid = 4432, lat = 33.6800, lon = -7.7000, heading = 320, prof = 3,
        aircraft = { { dbid = 3150, loadoutid = 16702, count = 1, prefix = "P350 Panther" } },
        boats    = { { dbid = 2315, type = "Ship", count = 2, prefix = "P350 RHIB" } },
    },

    -- 4. Floréal-class Frigates (2 hulls)
    {
        name = "F-611 Mohammed V",
        type = "Ship", dbid = 2363, lat = 33.7500, lon = -7.6800, heading = 330, prof = 3,
        aircraft = { { dbid = 3150, loadoutid = 16702, count = 1, prefix = "F611 Panther" } },
    },
    {
        name = "F-612 Hassan II",
        type = "Ship", dbid = 2363, lat = 35.3400, lon = -2.6500, heading = 60, prof = 3,
        aircraft = { { dbid = 3150, loadoutid = 16702, count = 1, prefix = "F612 Panther" } },
    },

    -- 5. Descubierta-class Corvette (1 hull)
    {
        name = "F-501 Lt-Col Errahmani",
        type = "Ship", dbid = 2558, lat = 35.3000, lon = -2.7200, heading = 75, prof = 3,
    },

    -- 6. OPV-70 Patrol Vessels (3 hulls)
    { name = "P-341 Bir Anzarane", type = "Ship", dbid = 2561, lat = 33.6600, lon = -7.7800, heading = 300, prof = 3 },
    { name = "P-342 LV Rabhi",       type = "Ship", dbid = 2561, lat = 35.8400, lon = -6.0500, heading = 285, prof = 3 },
    { name = "P-343 Errachiq",       type = "Ship", dbid = 2561, lat = 30.4800, lon = -9.8000, heading = 270, prof = 3 },

    -- 7. OPV-64 Patrol Vessels (4 hulls)
    { name = "P-318 Raïs Bargach",   type = "Ship", dbid = 2560, lat = 33.7000, lon = -7.8200, heading = 310, prof = 3 },
    { name = "P-319 Raïs Britel",    type = "Ship", dbid = 2560, lat = 35.9500, lon = -5.7800, heading = 20,  prof = 3 },
    { name = "P-320 Raïs Charkaoui", type = "Ship", dbid = 2560, lat = 35.3100, lon = -2.7400, heading = 80,  prof = 3 },
    { name = "P-321 Raïs Maaninou",  type = "Ship", dbid = 2560, lat = 35.2000, lon = -2.2800, heading = 45,  prof = 3 },

    -- 8. Osprey 55 Patrol Craft (2 hulls)
    { name = "P-308 El Hahiq",       type = "Ship", dbid = 2562, lat = 33.6500, lon = -7.7600, heading = 290, prof = 3 },
    { name = "P-309 El Tawfiq",      type = "Ship", dbid = 2562, lat = 30.4200, lon = -9.7600, heading = 260, prof = 3 },

    -- 9. Rodman 101 Coastal Patrol Craft (3 hulls)
    {
        name = "P-130 Rodman 101",
        type = "Ship", dbid = 4029, lat = 35.9500, lon = -5.2200, heading = 50, prof = 3,
        boats = { { dbid = 2315, type = "Ship", count = 1, prefix = "P130 RHIB" } },
    },
    {
        name = "P-131 Rodman 101",
        type = "Ship", dbid = 4029, lat = 35.3000, lon = -2.7800, heading = 70, prof = 3,
        boats = { { dbid = 2315, type = "Ship", count = 1, prefix = "P131 RHIB" } },
    },
    {
        name = "P-132 Rodman 101",
        type = "Ship", dbid = 4029, lat = 35.9300, lon = -5.9200, heading = 340, prof = 3,
        boats = { { dbid = 2315, type = "Ship", count = 1, prefix = "P132 RHIB" } },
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

local basesBuilt, facCreated, shipsCreated, airCreated, boatsCreated = 0, 0, 0, 0, 0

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
        hostUnit = ScenEdit_AddUnit({
            side = SIDE,
            type = shipDef.type,
            name = shipDef.name,
            dbid = shipDef.dbid,
            latitude  = shipDef.lat,
            longitude = shipDef.lon,
            heading   = shipDef.heading or 0,
            proficiency = shipDef.prof or 3,
        })
        if hostUnit ~= nil then
            existing[shipDef.name] = hostUnit.guid
            shipsCreated = shipsCreated + 1
        end
    end

    if hostUnit ~= nil then
        local skipAir = (shipDef.oct12Damage and APPLY_OCT12_ATTRITION)
        if shipDef.aircraft and not skipAir then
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

        if shipDef.oct12Damage and APPLY_OCT12_ATTRITION then
            pcall(ScenEdit_SetUnitDamage, { guid = hostUnit.guid, dp = 240, fires = 1 })
        end
    end
end

print(string.format(
    "[MOROCCO NAVY INIT v3] Bases touched: %d (%d facilities) | Ships: %d | Embarked Helicopters: %d | RHIBs: %d",
    basesBuilt, facCreated, shipsCreated, airCreated, boatsCreated
))
