-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) - SPANISH NAVY (ARMADA ESPAÑOLA) INITIALIZATION
-- SCRIPT: NAVAL BASES (COMPOSITE), SURFACE SHIPS, SUBMARINES, AIRWINGS & BOATS v5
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
--        - Base Naval de Rota, Arsenal de Ferrol, Arsenal de Cartagena, Puerto de Melilla
--        - Offshore water piers, dry docks, submarine pens (Cartagena), & cranes
--        - Inland HQ/command posts, comms hubs, underground/surface ammo, fuel tanks
--   3. Standalone Ships & Submarines (NO ship groups / fleets created):
--        - Ships/subs spawned individually 5-18 NM offshore in open water
--        - Embarked airwings (F-35B, MH-60R, SH-60F, NH90, AB.212, Skeldar V-200)
--        - Embarked boats/ROVs (LCM-1E, RHIB 7m, Pluto Plus ROV)
--        - Optional Oct 14, 04:15 UTC Chafarinas Incident damage on F-85 Navarra
-- ==============================================================================

local SIDE = "Spain"

-- Damage is now applied dynamically at T+23m by scen-escalation.lua; keep false at T=0
local APPLY_OCT14_NAVARRA_DAMAGE = false

-- ==============================================================================
-- FACILITY TEMPLATES (DB3K v519 Verified)
-- ==============================================================================
local STD_WATER_PARTS = {
    { role = "Pier-XL", dbid = 4121, name = "Pier (Extra Large 200-500m)", count = 4 },
    { role = "Pier-VL", dbid = 4120, name = "Pier (Very Large 45.1-200m)", count = 4 },
    { role = "Pier-L",  dbid = 4119, name = "Pier (Large 25.1-45m)",       count = 4 },
    { role = "Dock-XL", dbid = 4225, name = "Dry Dock (Extra Large)",       count = 1 },
    { role = "Dock-VL", dbid = 4702, name = "Dry Dock (Very Large)",        count = 1 },
    { role = "Crane",   dbid = 4228, name = "Port Crane",                   count = 2 },
}

local ROTA_WATER_PARTS = {
    { role = "Pier-XL", dbid = 4121, name = "Pier (Extra Large 200-500m)", count = 6 },
    { role = "Pier-VL", dbid = 4120, name = "Pier (Very Large 45.1-200m)", count = 6 },
    { role = "Pier-L",  dbid = 4119, name = "Pier (Large 25.1-45m)",       count = 4 },
    { role = "Dock-XL", dbid = 4225, name = "Dry Dock (Extra Large)",       count = 1 },
    { role = "Dock-VL", dbid = 4702, name = "Dry Dock (Very Large)",        count = 1 },
    { role = "Crane",   dbid = 4228, name = "Port Crane",                   count = 2 },
}

local SUB_WATER_PARTS = {
    { role = "Pier-XL", dbid = 4121, name = "Pier (Extra Large 200-500m)",        count = 3 },
    { role = "Pier-VL", dbid = 4120, name = "Pier (Very Large 45.1-200m)",        count = 5 },
    { role = "Pier-L",  dbid = 4119, name = "Pier (Large 25.1-45m)",              count = 4 },
    { role = "SubPens", dbid = 4226, name = "Submarine Pens (4x Very Large Pier)", count = 1 },
    { role = "Dock-VL", dbid = 4702, name = "Dry Dock (Very Large)",               count = 1 },
    { role = "Crane",   dbid = 4228, name = "Port Crane",                          count = 2 },
}

local SMALL_WATER_PARTS = {
    { role = "Pier-XL", dbid = 4121, name = "Pier (Extra Large 200-500m)", count = 1 },
    { role = "Pier-VL", dbid = 4120, name = "Pier (Very Large 45.1-200m)", count = 3 },
    { role = "Pier-L",  dbid = 4119, name = "Pier (Large 25.1-45m)",       count = 3 },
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
-- COMPOSITE NAVAL BASES (4 Bases)
-- ==============================================================================
local NAVAL_BASES = {
    {
        name = "Base Naval de Rota",
        waterLat = 36.6070, waterLon = -6.3220,
        landLat  = 36.6480, landLon  = -6.3600,
        waterParts = ROTA_WATER_PARTS,
        landParts  = STD_LAND_PARTS,
    },
    {
        name = "Arsenal de Ferrol",
        waterLat = 43.4650, waterLon = -8.3850,
        landLat  = 43.5020, landLon  = -8.2200,
        waterParts = STD_WATER_PARTS,
        landParts  = STD_LAND_PARTS,
    },
    {
        name = "Arsenal de Cartagena",
        waterLat = 37.5450, waterLon = -0.9800,
        landLat  = 37.6200, landLon  = -0.9950,
        waterParts = SUB_WATER_PARTS,
        landParts  = STD_LAND_PARTS,
    },
    {
        name = "Estación Naval de Melilla",
        waterLat = 35.2960, waterLon = -2.9120,
        landLat  = 35.2920, landLon  = -2.9580,
        waterParts = SMALL_WATER_PARTS,
        landParts  = SMALL_LAND_PARTS,
    },
}

-- ==============================================================================
-- SHIPS & SUBMARINES (34 Hulls Total — Standalone, Un-grouped)
-- ==============================================================================
local SHIPS = {
    -- 1. Amphibious / Power Projection (3 hulls)
    {
        name = "L-61 Juan Carlos I",
        type = "Ship", dbid = 5227, lat = 36.3800, lon = -6.5800, heading = 135, prof = 4,
        aircraft = {
            { dbid = 7508, loadoutid = 10064, count = 6, prefix = "9ª Escuadrilla F-35B AAW" },
            { dbid = 7508, loadoutid = 18064, count = 4, prefix = "9ª Escuadrilla F-35B Strike" },
            { dbid = 7508, loadoutid = 30281, count = 2, prefix = "9ª Escuadrilla F-35B SEAD" },
            { dbid = 6994, loadoutid = 13419, count = 2, prefix = "L61 MH-60R" },
            { dbid = 2357, loadoutid = 9290,  count = 2, prefix = "L61 NH90" },
        },
        boats = {
            { dbid = 2147, type = "Ship", count = 4, prefix = "L61 LCM-1E" },
            { dbid = 2315, type = "Ship", count = 3, prefix = "L61 RHIB" },
        },
    },
    {
        name = "L-51 Galicia",
        type = "Ship", dbid = 831, lat = 36.4400, lon = -6.5400, heading = 140, prof = 4,
        aircraft = {
            { dbid = 2357, loadoutid = 9290,  count = 2, prefix = "L51 NH90" },
            { dbid = 5888, loadoutid = 15410, count = 1, prefix = "L51 SH-60F" },
        },
        boats = {
            { dbid = 2147, type = "Ship", count = 4, prefix = "L51 LCM-1E" },
        },
    },
    {
        name = "L-52 Castilla",
        type = "Ship", dbid = 1402, lat = 36.4600, lon = -6.6000, heading = 140, prof = 4,
        aircraft = {
            { dbid = 2357, loadoutid = 9290,  count = 2, prefix = "L52 NH90" },
            { dbid = 5888, loadoutid = 15410, count = 1, prefix = "L52 SH-60F" },
        },
        boats = {
            { dbid = 2147, type = "Ship", count = 4, prefix = "L52 LCM-1E" },
        },
    },

    -- 2. F-100 Álvaro de Bazán AEGIS Frigates (5 hulls)
    {
        name = "F-101 Álvaro de Bazán",
        type = "Ship", dbid = 4380, lat = 36.1200, lon = -4.6500, heading = 110, prof = 4,
        aircraft = { { dbid = 6994, loadoutid = 13419, count = 1, prefix = "F101 MH-60R" } },
    },
    {
        name = "F-102 Almirante Juan de Borbón",
        type = "Ship", dbid = 4380, lat = 36.0200, lon = -4.2000, heading = 115, prof = 4,
        aircraft = { { dbid = 6994, loadoutid = 13419, count = 1, prefix = "F102 MH-60R" } },
    },
    {
        name = "F-103 Blas de Lezo",
        type = "Ship", dbid = 4380, lat = 36.2200, lon = -5.0500, heading = 95, prof = 4,
        aircraft = { { dbid = 6994, loadoutid = 13419, count = 1, prefix = "F103 MH-60R" } },
    },
    {
        name = "F-104 Méndez Núñez",
        type = "Ship", dbid = 4380, lat = 43.5500, lon = -8.5200, heading = 240, prof = 4,
        aircraft = { { dbid = 6994, loadoutid = 13419, count = 1, prefix = "F104 MH-60R" } },
    },
    {
        name = "F-105 Cristóbal Colón",
        type = "Ship", dbid = 4381, lat = 36.3200, lon = -6.6600, heading = 145, prof = 4,
        aircraft = { { dbid = 6994, loadoutid = 13419, count = 1, prefix = "F105 MH-60R" } },
    },

    -- 3. F-110 Bonifaz Multi-Mission Frigates (2 hulls)
    {
        name = "F-111 Bonifaz",
        type = "Ship", dbid = 3864, lat = 36.4000, lon = -6.4800, heading = 135, prof = 4,
        aircraft = {
            { dbid = 6994, loadoutid = 13419, count = 1, prefix = "F111 MH-60R" },
            { dbid = 8037, loadoutid = 30440, count = 1, prefix = "F111 Skeldar" },
        },
    },
    {
        name = "F-112 Roger de Lauria",
        type = "Ship", dbid = 3864, lat = 43.5200, lon = -8.4600, heading = 230, prof = 4,
        aircraft = {
            { dbid = 6994, loadoutid = 13419, count = 1, prefix = "F112 MH-60R" },
            { dbid = 8037, loadoutid = 30440, count = 1, prefix = "F112 Skeldar" },
        },
    },

    -- 4. F-80 Santa María Frigates (5 hulls; F-85 Navarra damaged Oct 14)
    {
        name = "F-81 Santa María",
        type = "Ship", dbid = 1400, lat = 36.4900, lon = -6.4200, heading = 160, prof = 3,
        aircraft = { { dbid = 6994, loadoutid = 13419, count = 1, prefix = "F81 MH-60R" } },
        boats    = { { dbid = 2315, type = "Ship", count = 1, prefix = "F81 RHIB" } },
    },
    {
        name = "F-82 Victoria",
        type = "Ship", dbid = 1400, lat = 36.5100, lon = -6.4600, heading = 165, prof = 3,
        aircraft = { { dbid = 6994, loadoutid = 13419, count = 1, prefix = "F82 MH-60R" } },
        boats    = { { dbid = 2315, type = "Ship", count = 1, prefix = "F82 RHIB" } },
    },
    {
        name = "F-83 Numancia",
        type = "Ship", dbid = 1400, lat = 35.9500, lon = -6.1000, heading = 100, prof = 3,
        aircraft = { { dbid = 6994, loadoutid = 13419, count = 1, prefix = "F83 MH-60R" } },
        boats    = { { dbid = 2315, type = "Ship", count = 1, prefix = "F83 RHIB" } },
    },
    {
        name = "F-86 Canarias",
        type = "Ship", dbid = 4871, lat = 36.0800, lon = -4.9000, heading = 105, prof = 3,
        aircraft = { { dbid = 6994, loadoutid = 13419, count = 1, prefix = "F86 MH-60R" } },
        boats    = { { dbid = 2315, type = "Ship", count = 1, prefix = "F86 RHIB" } },
    },
    {
        name = "F-85 Navarra",
        type = "Ship", dbid = 2065, lat = 35.3400, lon = -2.5500, heading = 290, prof = 3,
        oct14Damage = true,
        aircraft = { { dbid = 6994, loadoutid = 13419, count = 1, prefix = "F85 MH-60R" } },
        boats    = { { dbid = 2315, type = "Ship", count = 1, prefix = "F85 RHIB" } },
    },

    -- 5. S-80 Plus Submarines (3 hulls)
    { name = "S-81 Isaac Peral",       type = "Submarine", dbid = 497, lat = 37.4200, lon = -0.8200, heading = 180, depth = 40, prof = 4 },
    { name = "S-82 Narciso Monturiol", type = "Submarine", dbid = 497, lat = 36.5500, lon = -1.8500, heading = 210, depth = 40, prof = 4 },
    { name = "S-83 Cosme García",      type = "Submarine", dbid = 785, lat = 36.1800, lon = -3.5500, heading = 250, depth = 40, prof = 4 },

    -- 6. Meteoro-class BAM Offshore Patrol Vessels (8 hulls)
    {
        name = "P-41 Meteoro",
        type = "Ship", dbid = 2364, lat = 36.5300, lon = -6.4200, heading = 190, prof = 3,
        aircraft = { { dbid = 1319, loadoutid = 15317, count = 1, prefix = "P41 AB212" } },
        boats    = { { dbid = 2315, type = "Ship", count = 2, prefix = "P41 RHIB" } },
    },
    {
        name = "P-42 Rayo",
        type = "Ship", dbid = 2364, lat = 36.5500, lon = -6.4400, heading = 200, prof = 3,
        aircraft = { { dbid = 1319, loadoutid = 15317, count = 1, prefix = "P42 AB212" } },
        boats    = { { dbid = 2315, type = "Ship", count = 2, prefix = "P42 RHIB" } },
    },
    {
        name = "P-43 Relámpago",
        type = "Ship", dbid = 2364, lat = 36.0400, lon = -5.2000, heading = 120, prof = 3,
        aircraft = { { dbid = 1319, loadoutid = 15317, count = 1, prefix = "P43 AB212" } },
        boats    = { { dbid = 2315, type = "Ship", count = 2, prefix = "P43 RHIB" } },
    },
    {
        name = "P-44 Tornado",
        type = "Ship", dbid = 2364, lat = 35.9600, lon = -5.1200, heading = 110, prof = 3,
        aircraft = { { dbid = 1319, loadoutid = 15317, count = 1, prefix = "P44 AB212" } },
        boats    = { { dbid = 2315, type = "Ship", count = 2, prefix = "P44 RHIB" } },
    },
    {
        name = "P-45 Audaz",
        type = "Ship", dbid = 2364, lat = 37.4600, lon = -0.9200, heading = 175, prof = 3,
        aircraft = { { dbid = 8037, loadoutid = 30440, count = 1, prefix = "P45 Skeldar" } },
        boats    = { { dbid = 2315, type = "Ship", count = 2, prefix = "P45 RHIB" } },
    },
    {
        name = "P-46 Furor",
        type = "Ship", dbid = 2364, lat = 37.4400, lon = -1.0400, heading = 185, prof = 3,
        aircraft = { { dbid = 8037, loadoutid = 30440, count = 1, prefix = "P46 Skeldar" } },
        boats    = { { dbid = 2315, type = "Ship", count = 2, prefix = "P46 RHIB" } },
    },
    {
        name = "P-47 Intrépido",
        type = "Ship", dbid = 2364, lat = 35.3300, lon = -2.8400, heading = 85, prof = 3,
        aircraft = { { dbid = 8037, loadoutid = 30440, count = 1, prefix = "P47 Skeldar" } },
        boats    = { { dbid = 2315, type = "Ship", count = 2, prefix = "P47 RHIB" } },
    },
    {
        name = "P-48 Temerario",
        type = "Ship", dbid = 2364, lat = 35.3600, lon = -2.7600, heading = 95, prof = 3,
        aircraft = { { dbid = 8037, loadoutid = 30440, count = 1, prefix = "P48 Skeldar" } },
        boats    = { { dbid = 2315, type = "Ship", count = 2, prefix = "P48 RHIB" } },
    },

    -- 7. Segura-class MCMVs (6 hulls, each hosting 2x Pluto Plus ROV)
    { name = "M-31 Segura", type = "Ship", dbid = 2466, lat = 37.4800, lon = -0.9600, heading = 160, prof = 3, boats = { { dbid = 481, type = "Submarine", count = 2, prefix = "M31 Pluto ROV" } } },
    { name = "M-32 Sella",  type = "Ship", dbid = 2466, lat = 37.4700, lon = -0.9000, heading = 160, prof = 3, boats = { { dbid = 481, type = "Submarine", count = 2, prefix = "M32 Pluto ROV" } } },
    { name = "M-33 Tambre", type = "Ship", dbid = 2466, lat = 37.4600, lon = -0.8600, heading = 160, prof = 3, boats = { { dbid = 481, type = "Submarine", count = 2, prefix = "M33 Pluto ROV" } } },
    { name = "M-34 Turia",  type = "Ship", dbid = 2466, lat = 37.4500, lon = -0.8200, heading = 160, prof = 3, boats = { { dbid = 481, type = "Submarine", count = 2, prefix = "M34 Pluto ROV" } } },
    { name = "M-35 Duero",  type = "Ship", dbid = 2466, lat = 37.4400, lon = -0.7800, heading = 160, prof = 3, boats = { { dbid = 481, type = "Submarine", count = 2, prefix = "M35 Pluto ROV" } } },
    { name = "M-36 Tajo",   type = "Ship", dbid = 2466, lat = 37.4300, lon = -0.7400, heading = 160, prof = 3, boats = { { dbid = 481, type = "Submarine", count = 2, prefix = "M36 Pluto ROV" } } },

    -- 8. Fleet Logistics AORs (2 hulls)
    {
        name = "A-14 Patiño",
        type = "Ship", dbid = 1476, lat = 36.4200, lon = -6.6200, heading = 140, prof = 3,
        aircraft = { { dbid = 5888, loadoutid = 13647, count = 2, prefix = "A14 SH-60F" } },
    },
    {
        name = "A-15 Cantabria",
        type = "Ship", dbid = 2463, lat = 37.3800, lon = -0.8800, heading = 200, prof = 3,
        aircraft = { { dbid = 5888, loadoutid = 13647, count = 2, prefix = "A15 SH-60F" } },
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

    -- Fallback: spawn beside host and explicitly dock via ScenEdit_HostUnitToParent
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
        local skipAir = (shipDef.oct14Damage and APPLY_OCT14_NAVARRA_DAMAGE)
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

        if shipDef.oct14Damage and APPLY_OCT14_NAVARRA_DAMAGE then
            pcall(ScenEdit_SetUnitDamage, { guid = hostUnit.guid, dp = 420, fires = 1 })
        end
    end
end

print(string.format(
    "[SPAIN NAVY INIT v5] Bases touched: %d (%d facilities) | Ships: %d | Subs: %d | Embarked Aircraft: %d | Boats/ROVs: %d",
    basesBuilt, facCreated, shipsCreated, subsCreated, airCreated, boatsCreated
))
