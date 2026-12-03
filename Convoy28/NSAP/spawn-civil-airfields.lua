-- ==============================================================================
-- CONVOY 2028: NEUTRAL SEA & AIR PROVISIONER (NSAP)
-- SCRIPT: ONE-SHOT CIVIL AIRFIELD GATEWAY PROVISIONER v1
-- ==============================================================================
-- USAGE AND BORROWING:
-- If you utilize this engine or its core functions in your own public scenario,
-- I would highly appreciate a small credit to the original author and scenario
-- in your scenario description. Thank you and enjoy the game!
-- ==============================================================================
-- Purpose:
-- Spawns 25 single-unit civil airfields (3-4km runways, DBID 430 / 1592) under
-- side "Neutral" across North America, North Atlantic, Northern/Western Europe,
-- West Africa, and South America.
-- These gateways anchor civilian air traffic with authentic home bases and
-- destinations, preventing CMO aircraft pathfinding and recovery anomalies.
--
-- Instructions:
-- Execute this script ONCE in the CMO Lua Console in Scenario Edit mode.
-- ==============================================================================

local NEUTRAL_SIDE = "Neutral"

-- Airfield Gateway Definitions (3201 - 4000m Runways)
-- DBID 430: Single-Unit Airfield (2x 3201-4000m Runways)
-- DBID 1592: Single-Unit Airfield (1x 3201-4000m Runway)
local GATEWAY_AIRFIELDS = {
    -- North America & North Atlantic Western Gateways
    {
        name = "Halifax Stanfield Intl Airport",
        icao = "CYHZ",
        keyword = "Halifax",
        dbid = 1592,
        lat = 44.8808,
        lon = -63.5086,
        role = "Canadian Atlantic Convoy Origin Gateway"
    },
    {
        name = "St. John's Intl Airport",
        icao = "CYYT",
        keyword = "John",
        dbid = 1592,
        lat = 47.6186,
        lon = -52.7519,
        role = "Grand Banks Oceanic Staging Hub"
    },
    {
        name = "Boston Logan Intl Airport",
        icao = "KBOS",
        keyword = "Logan",
        dbid = 430,
        lat = 42.3656,
        lon = -71.0096,
        role = "US Northeast Transatlantic Hub"
    },
    {
        name = "New York JFK Intl Airport",
        icao = "KJFK",
        keyword = "JFK",
        dbid = 430,
        lat = 40.6413,
        lon = -73.7781,
        role = "North American Primary Trunk Hub"
    },
    {
        name = "Toronto Pearson Intl Airport",
        icao = "CYYZ",
        keyword = "Pearson",
        dbid = 430,
        lat = 43.6777,
        lon = -79.6248,
        role = "Canadian Continental Hub"
    },
    -- Mid-Atlantic & Northern / Western European Gateways
    {
        name = "Keflavik Intl Airport",
        icao = "BIKF",
        keyword = "Keflavik",
        dbid = 1592,
        lat = 63.9850,
        lon = -22.6056,
        role = "GIUK Gap Oceanic Transit Hub"
    },
    {
        name = "Shannon Airport",
        icao = "EINN",
        keyword = "Shannon",
        dbid = 1592,
        lat = 52.7020,
        lon = -8.9248,
        role = "Eastern Atlantic Approaches Gateway"
    },
    {
        name = "Ponta Delgada Airport",
        icao = "LPPD",
        keyword = "Delgada",
        dbid = 1592,
        lat = 37.7412,
        lon = -25.6979,
        role = "Azores Mid-Atlantic Waypoint Hub"
    },
    {
        name = "London Heathrow Airport",
        icao = "EGLL",
        keyword = "Heathrow",
        dbid = 430,
        lat = 51.4700,
        lon = -0.4543,
        role = "UK Primary Transatlantic Hub"
    },
    {
        name = "Paris Charles de Gaulle Airport",
        icao = "LFPG",
        keyword = "Gaulle",
        dbid = 430,
        lat = 49.0097,
        lon = 2.5479,
        role = "Western European Channel Hub"
    },
    {
        name = "Amsterdam Schiphol Airport",
        icao = "EHAM",
        keyword = "Schiphol",
        dbid = 430,
        lat = 52.3105,
        lon = 4.7683,
        role = "North Sea Southern Gateway"
    },
    {
        name = "Hamburg Airport",
        icao = "EDDH",
        keyword = "Hamburg",
        dbid = 1592,
        lat = 53.6304,
        lon = 9.9882,
        role = "German Bight / Bremerhaven Terminus Hub"
    },
    {
        name = "Frankfurt Airport",
        icao = "EDDF",
        keyword = "Frankfurt",
        dbid = 430,
        lat = 50.0379,
        lon = 8.5622,
        role = "Central European Continental Hub"
    },
    {
        name = "Oslo Gardermoen Airport",
        icao = "ENGM",
        keyword = "Gardermoen",
        dbid = 430,
        lat = 60.1939,
        lon = 11.1004,
        role = "Scandinavian Southern Hub"
    },
    {
        name = "Bergen Flesland Airport",
        icao = "ENBR",
        keyword = "Bergen",
        dbid = 1592,
        lat = 60.2934,
        lon = 5.2181,
        role = "North Sea / Norwegian Coast Gateway"
    },
    {
        name = "Tromso Langnes Airport",
        icao = "ENTC",
        keyword = "Tromso",
        dbid = 1592,
        lat = 69.6833,
        lon = 18.9189,
        role = "Norwegian Sea / High North Hub"
    },
    -- Southern Europe, West Africa & South America Gateways (Long-Haul Variety)
    {
        name = "Madrid-Barajas Airport",
        icao = "LEMD",
        keyword = "Barajas",
        dbid = 430,
        lat = 40.4983,
        lon = -3.5676,
        role = "Iberian Mid Origin/Terminus"
    },
    {
        name = "Lisbon Humberto Delgado Airport",
        icao = "LPPT",
        keyword = "Delgado",
        dbid = 1592,
        lat = 38.7742,
        lon = -9.1342,
        role = "South Atlantic Oceanic Gateway"
    },
    {
        name = "Dakar Blaise Diagne Airport",
        icao = "GOOY",
        keyword = "Diagne",
        dbid = 1592,
        lat = 14.6711,
        lon = -17.0733,
        role = "West African Staging/Transit Hub"
    },
    {
        name = "Sal Amilcar Cabral Airport",
        icao = "GVAC",
        keyword = "Cabral",
        dbid = 1592,
        lat = 16.7414,
        lon = -22.9494,
        role = "Cape Verde Oceanic Waypoint Hub"
    },
    {
        name = "Recife Guararapes Airport",
        icao = "SBRF",
        keyword = "Guararapes",
        dbid = 1592,
        lat = -8.1264,
        lon = -34.9228,
        role = "South American Northern Gateway"
    },
    {
        name = "Rio de Janeiro Galeao Airport",
        icao = "SBGL",
        keyword = "Galeao",
        dbid = 430,
        lat = -22.8089,
        lon = -43.2500,
        role = "South Atlantic Trunk Hub"
    },
    {
        name = "Buenos Aires Ezeiza Airport",
        icao = "SAEZ",
        keyword = "Ezeiza",
        dbid = 430,
        lat = -34.8222,
        lon = -58.5358,
        role = "South American Southern Hub"
    },
    {
        name = "Montevideo Carrasco Airport",
        icao = "SUMU",
        keyword = "Carrasco",
        dbid = 1592,
        lat = -34.8384,
        lon = -56.0308,
        role = "River Plate Regional Hub"
    },
    {
        name = "Santiago Arturo Merino Benitez Airport",
        icao = "SCEL",
        keyword = "Benitez",
        dbid = 430,
        lat = -33.3928,
        lon = -70.7856,
        role = "Pacific/Trans-Andean Trunk Hub"
    }
}

local function GetNeutralFacilities()
    local sideObj = VP_GetSide({ side = NEUTRAL_SIDE })
    if not sideObj then return {} end

    if sideObj.unitsBy then
        local ok, list = pcall(function() return sideObj:unitsBy("Facility", nil, nil) end)
        if ok and type(list) == "table" then return list end
        local ok1, list1 = pcall(function() return sideObj:unitsBy("Facility") end)
        if ok1 and type(list1) == "table" then return list1 end
        return {}
    end

    local res = {}
    if sideObj.units then
        for _, desc in ipairs(sideObj.units) do
            if desc.type == "Facility" then
                table.insert(res, desc)
            end
        end
    end
    return res
end

local function InitAirfields()
    print("==============================================================================")
    print("[NSAP] Initializing Civil Gateway Airfields for Convoy 2028...")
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
        print("[NSAP] Creating missing side '" .. NEUTRAL_SIDE .. "'...")
        pcall(function()
            ScenEdit_AddSide({ side = NEUTRAL_SIDE })
        end)
    end

    -- 2. Configure side Neutral options: Blind & non-communicating
    pcall(function()
        ScenEdit_SetSideOptions({
            side = NEUTRAL_SIDE,
            isblind = true,
            IsCommunicating = false
        })
    end)

    -- 3. Index existing Neutral facilities once in memory (avoids O(N) scenario-wide ScenEdit_GetUnit scans)
    local existingFacs = GetNeutralFacilities()
    local byExactName = {}
    for _, desc in ipairs(existingFacs) do
        if desc.name then
            byExactName[desc.name:lower()] = desc
        end
    end

    -- 4. Spawn missing gateway airfields
    local createdCount = 0
    local existingCount = 0

    for _, f in ipairs(GATEWAY_AIRFIELDS) do
        local matched = byExactName[f.name:lower()]
        if not matched then
            local icaoLow = f.icao:lower()
            local kwLow = f.keyword and f.keyword:lower() or nil
            for _, desc in ipairs(existingFacs) do
                local fn = (desc.name or ""):lower()
                if fn:find(icaoLow, 1, true) or (kwLow and fn:find(kwLow, 1, true)) then
                    matched = desc
                    break
                end
            end
        end

        if matched and matched.guid then
            print(string.format("[NSAP] Airfield already exists: %s (%s) -> %s", matched.name or f.name, f.icao, matched.guid))
            existingCount = existingCount + 1
            ScenEdit_SetKeyValue("NSAP_HUB_" .. f.icao, matched.guid)
        else
            local u = ScenEdit_AddUnit({
                side = NEUTRAL_SIDE,
                type = "Facility",
                dbid = f.dbid,
                name = f.name,
                latitude = f.lat,
                longitude = f.lon
            })

            if u then
                print(string.format("[NSAP] Created: %s (%s) at %.2f, %.2f [DBID %d]", f.name, f.icao, f.lat, f.lon, f.dbid))
                createdCount = createdCount + 1
                ScenEdit_SetKeyValue("NSAP_HUB_" .. f.icao, u.guid)
            else
                print(string.format("[NSAP] ERROR: Failed to create airfield: %s (%s)", f.name, f.icao))
            end
        end
    end

    print("------------------------------------------------------------------------------")
    print(string.format("[NSAP] Gateway Provisioning Complete: %d created, %d already present (Total: %d).",
        createdCount, existingCount, createdCount + existingCount))
    print("==============================================================================")
end

InitAirfields()
