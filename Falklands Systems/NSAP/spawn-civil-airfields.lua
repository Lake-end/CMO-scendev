-- ==============================================================================
-- FALKLANDS 2027: NEUTRAL SEA & AIR PROVISIONER (NSAP)
-- SCRIPT: ONE-SHOT CIVIL AIRFIELD GATEWAY PROVISIONER v2
-- ==============================================================================
-- USAGE AND BORROWING:
-- If you utilize this engine or its core functions in your own public scenario,
-- I would highly appreciate a small credit to the original author and scenario
-- in your scenario description. Thank you and enjoy the game!
-- ==============================================================================
-- Purpose:
-- Spawns 10 single-unit civil airfields (3-4km runways, DBID 430 / 1592) under
-- side "Neutral" across Western Europe, West Africa, and South America.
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
    {
        name = "London Heathrow Airport",
        icao = "EGLL",
        dbid = 430,
        lat = 51.4700,
        lon = -0.4543,
        role = "European Northern Origin/Terminus"
    },
    {
        name = "Madrid-Barajas Airport",
        icao = "LEMD",
        dbid = 430,
        lat = 40.4983,
        lon = -3.5676,
        role = "European Mid Origin/Terminus"
    },
    {
        name = "Lisbon Humberto Delgado Airport",
        icao = "LPPT",
        dbid = 1592,
        lat = 38.7742,
        lon = -9.1342,
        role = "Atlantic Oceanic Gateway"
    },
    {
        name = "Dakar Blaise Diagne Airport",
        icao = "GOOY",
        dbid = 1592,
        lat = 14.6711,
        lon = -17.0733,
        role = "West African Staging/Transit Hub"
    },
    {
        name = "Sal Amilcar Cabral Airport",
        icao = "GVAC",
        dbid = 1592,
        lat = 16.7414,
        lon = -22.9494,
        role = "Mid-Atlantic Oceanic Waypoint Hub"
    },
    {
        name = "Recife Guararapes Airport",
        icao = "SBRF",
        dbid = 1592,
        lat = -8.1264,
        lon = -34.9228,
        role = "South American Northern Gateway"
    },
    {
        name = "Rio de Janeiro Galeao Airport",
        icao = "SBGL",
        dbid = 430,
        lat = -22.8089,
        lon = -43.2500,
        role = "South Atlantic Trunk Hub"
    },
    {
        name = "Buenos Aires Ezeiza Airport",
        icao = "SAEZ",
        dbid = 430,
        lat = -34.8222,
        lon = -58.5358,
        role = "Argentine Commercial Hub"
    },
    {
        name = "Montevideo Carrasco Airport",
        icao = "SUMU",
        dbid = 1592,
        lat = -34.8384,
        lon = -56.0308,
        role = "River Plate Regional Hub"
    },
    {
        name = "Santiago Arturo Merino Benitez Airport",
        icao = "SCEL",
        dbid = 430,
        lat = -33.3928,
        lon = -70.7856,
        role = "Pacific/Trans-Andean Trunk Hub"
    }
}

local function InitAirfields()
    print("==============================================================================")
    print("[NSAP] Initializing Civil Gateway Airfields for Scenario...")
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

    -- 3. Spawn gateway airfields
    local createdCount = 0
    local existingCount = 0

    for _, f in ipairs(GATEWAY_AIRFIELDS) do
        local existing = ScenEdit_GetUnit({ side = NEUTRAL_SIDE, name = f.name })
        if existing then
            print(string.format("[NSAP] Airfield already exists: %s (%s)", f.name, f.icao))
            existingCount = existingCount + 1
            ScenEdit_SetKeyValue("NSAP_HUB_" .. f.icao, existing.guid)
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
    print(string.format("[NSAP] Gateway Provisioning Complete: %d created, %d already present.", createdCount, existingCount))
    print("==============================================================================")
end

InitAirfields()
