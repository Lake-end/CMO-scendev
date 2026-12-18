-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) — NEUTRAL SEA & AIR PROVISIONER (NSAP)
-- SCRIPT 1: ONE-SHOT CIVIL AIRFIELD GATEWAY PROVISIONER v4
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Authoritative Theater: Western Mediterranean, Iberia, Maghreb & Atlantic
-- Purpose:
--   Spawns 20 single-unit civil airfields (DBID 430 / 1592, 3201-4000m runways)
--   under side "Neutral" across Iberia, the Maghreb, Europe, North America,
--   and the Eastern Mediterranean around the Operation Alborán conflict zone.
--   Coastal airports are placed safely inland and clear of all military airbases
--   (Spain, Algeria, Morocco). When Neutral No-Navigation Zones are drawn in the
--   CMO Editor, civilian aircraft spawned by nsap-engine.lua automatically
--   route around restricted conflict airspaces between these hubs.
--
-- Instructions:
--   Execute ONCE in the CMO Lua Console in Scenario Edit mode (idempotent).
-- ==============================================================================

local NEUTRAL_SIDE = "Neutral"

-- DBID 430  : Single-Unit Airfield (2x 3201-4000m Runways)
-- DBID 1592 : Single-Unit Airfield (1x 3201-4000m Runway)
local GATEWAY_AIRFIELDS = {
    -- North (Europe / Iberia / Balearics — 11 Hubs)
    {
        name = "Madrid-Barajas Airport",
        icao = "LEMD",
        dbid = 430,
        lat  = 40.4983,
        lon  = -3.5676,
        role = "Central Iberian Primary Trunk Hub"
    },
    {
        name = "Barcelona-El Prat Airport",
        icao = "LEBL",
        dbid = 430,
        lat  = 41.3200,
        lon  = 2.0600,
        role = "Catalan / Balearic Med Gateway"
    },
    {
        name = "Valencia Airport",
        icao = "LEVC",
        dbid = 1592,
        lat  = 39.4893,
        lon  = -0.4816,
        role = "Spanish Levante Regional Hub"
    },
    {
        name = "Palma de Mallorca Airport",
        icao = "LEPA",
        dbid = 430,
        lat  = 39.5650,
        lon  = 2.7550,
        role = "Balearic Western Med Hub"
    },
    {
        name = "Lisbon Humberto Delgado Airport",
        icao = "LPPT",
        dbid = 1592,
        lat  = 38.7742,
        lon  = -9.1342,
        role = "Portuguese Atlantic Trunk Hub"
    },
    {
        name = "Faro Airport",
        icao = "LPFR",
        dbid = 1592,
        lat  = 37.0450,
        lon  = -7.9700,
        role = "Algarve / Gulf of Cadiz Gateway"
    },
    {
        name = "Seville San Pablo Airport",
        icao = "LEZL",
        dbid = 1592,
        lat  = 37.4180,
        lon  = -5.8931,
        role = "Andalusian Civil Air Hub (Clear of Moron AB)"
    },
    {
        name = "Marseille Provence Airport",
        icao = "LFML",
        dbid = 430,
        lat  = 43.4650,
        lon  = 5.2500,
        role = "Southern France Med Gateway"
    },
    {
        name = "Rome Fiumicino Airport",
        icao = "LIRF",
        dbid = 430,
        lat  = 41.8400,
        lon  = 12.3000,
        role = "Italian Tyrrhenian Trunk Hub"
    },
    {
        name = "London Heathrow Airport",
        icao = "EGLL",
        dbid = 430,
        lat  = 51.4700,
        lon  = -0.4543,
        role = "Northern European Trunk Origin"
    },
    {
        name = "Paris Charles de Gaulle Airport",
        icao = "LFPG",
        dbid = 430,
        lat  = 49.0097,
        lon  = 2.5479,
        role = "Western European Continental Hub"
    },

    -- South (Canaries / Central Med — 3 Hubs; Moroccan interior hubs omitted for No-Fly Zone)
    {
        name = "Tenerife South Airport",
        icao = "GCTS",
        dbid = 430,
        lat  = 28.0800,
        lon  = -16.5750,
        role = "Canary Islands Hub (Clear of Ala 46 Gando AB)"
    },
    {
        name = "Tunis-Carthage Airport",
        icao = "DTTA",
        dbid = 1592,
        lat  = 36.8650,
        lon  = 10.2150,
        role = "Eastern Maghreb / Sicily Narrows Gateway"
    },
    {
        name = "Malta International Airport",
        icao = "LMML",
        dbid = 1592,
        lat  = 35.8575,
        lon  = 14.4775,
        role = "Central Mediterranean Corridor Terminus"
    },

    -- International Long-Haul Gateways (Europe, North America, Eastern Med — 6 Hubs)
    {
        name = "Frankfurt Airport",
        icao = "EDDF",
        dbid = 430,
        lat  = 50.0379,
        lon  = 8.5622,
        role = "Central European Continental Hub"
    },
    {
        name = "Amsterdam Schiphol Airport",
        icao = "EHAM",
        dbid = 430,
        lat  = 52.3105,
        lon  = 4.7683,
        role = "Northern European Continental Hub"
    },
    {
        name = "New York JFK Intl Airport",
        icao = "KJFK",
        dbid = 430,
        lat  = 40.6413,
        lon  = -73.7781,
        role = "North American / North Atlantic Trunk Hub"
    },
    {
        name = "Miami International Airport",
        icao = "KMIA",
        dbid = 430,
        lat  = 25.7959,
        lon  = -80.2870,
        role = "North American / Caribbean-Iberia Trunk Hub"
    },
    {
        name = "Istanbul Airport",
        icao = "LTFM",
        dbid = 430,
        lat  = 41.2753,
        lon  = 28.7519,
        role = "Eastern Med / Eurasia Hub"
    },
    {
        name = "Cairo International Airport",
        icao = "HECA",
        dbid = 430,
        lat  = 30.1219,
        lon  = 31.4056,
        role = "Northeast Africa / Middle East Hub"
    }
}

local function IndexNeutralFacilities(sideName)
    local byName = {}
    local sideObj = VP_GetSide({ side = sideName })
    if not sideObj or not sideObj.unitsBy then return byName end

    local list = nil
    local ok, res = pcall(function() return sideObj:unitsBy("Facility", nil, nil) end)
    if ok and type(res) == "table" then
        list = res
    else
        local ok1, res1 = pcall(function() return sideObj:unitsBy("Facility") end)
        if ok1 and type(res1) == "table" then list = res1 end
    end

    if list then
        for _, desc in ipairs(list) do
            if desc.name then
                byName[desc.name:lower()] = desc
            end
        end
    end
    return byName
end

local function InitAirfields()
    print("==============================================================================")
    print("[NSAP-EDT] Initializing 20 Civil Gateway Airfields for Entre dos Tierras...")
    print("==============================================================================")

    -- 1. Ensure Neutral side exists
    local sideOk = false
    local sides = VP_GetSides() or {}
    for _, s in ipairs(sides) do
        local sideName = type(s) == "table" and s.name or tostring(s)
        if sideName == NEUTRAL_SIDE then
            sideOk = true
            break
        end
    end

    if not sideOk then
        print("[NSAP-EDT] Creating missing side '" .. NEUTRAL_SIDE .. "'...")
        local okAdd = pcall(function() ScenEdit_AddSide({ name = NEUTRAL_SIDE }) end)
        if not okAdd then
            pcall(function() ScenEdit_AddSide({ side = NEUTRAL_SIDE }) end)
        end
    end

    -- 2. Configure Neutral side blind & non-communicating for zero LOS CPU cost
    pcall(function()
        ScenEdit_SetSideOptions({
            side            = NEUTRAL_SIDE,
            isblind         = true,
            IsCommunicating = false
        })
    end)

    -- 3. Spawn gateway airfields via cached Neutral unit index
    local existingByName = IndexNeutralFacilities(NEUTRAL_SIDE)
    local createdCount = 0
    local existingCount = 0
    local failedCount = 0

    for _, f in ipairs(GATEWAY_AIRFIELDS) do
        local match = existingByName[f.name:lower()]
        if match and match.guid then
            print(string.format("[NSAP-EDT] SKIP (exists): %s (%s) [%s]", f.name, f.icao, match.guid))
            existingCount = existingCount + 1
            pcall(ScenEdit_SetKeyValue, "NSAP_HUB_" .. f.icao, match.guid)
        else
            local okU, u = pcall(ScenEdit_AddUnit, {
                side           = NEUTRAL_SIDE,
                type           = "Facility",
                dbid           = f.dbid,
                name           = f.name,
                latitude       = f.lat,
                longitude      = f.lon,
                autodetectable = false
            })

            if okU and u and u.guid then
                print(string.format("[NSAP-EDT] Created: %s (%s) at %.4f, %.4f [DBID %d]",
                    f.name, f.icao, f.lat, f.lon, f.dbid))
                createdCount = createdCount + 1
                pcall(ScenEdit_SetKeyValue, "NSAP_HUB_" .. f.icao, u.guid)
            else
                print(string.format("[NSAP-EDT] ERROR creating airfield: %s (%s)", f.name, f.icao))
                failedCount = failedCount + 1
            end
        end
    end

    print("------------------------------------------------------------------------------")
    print(string.format("[NSAP-EDT] Complete: created=%d, existing=%d, failed=%d",
        createdCount, existingCount, failedCount))
    print("==============================================================================")
end

InitAirfields()
