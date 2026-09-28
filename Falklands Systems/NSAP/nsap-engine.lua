-- ==============================================================================
-- FALKLANDS 2027: NEUTRAL SEA & AIR PROVISIONER (NSAP)
-- SCRIPT 2: CONSOLIDATED MASTER ENGINE v7
-- ==============================================================================
-- USAGE AND BORROWING:
-- If you utilize this engine or its core functions in your own public scenario,
-- I would highly appreciate a small credit to the original author and scenario
-- in your scenario description. Thank you and enjoy the game!
-- ==============================================================================
-- Single-file, self-contained dynamic simulation engine that provisions and
-- recycles commercial air traffic, international shipping, marine biologics,
-- and covert asymmetric "Trojan" assets across the Falklands 2027 theater.
--
-- Features:
-- 1. Dual-Ring Spawning & Despawning: Spawns outside radar/sonar detection horizons
--    with realistic inbound vectors; culls units that drift out of tactical range.
-- 2. Sensor-Adaptive Surface Buffers: Dynamically widens spawn buffers when long-range
--    maritime radars (E-7A Wedgetail, P-8A Poseidon, Protector UAV) are airborne.
-- 3. Forward Airborne ASW Biologics: Spawns biological false contacts ahead of
--    active Merlin HM2 dipping sonars and P-8A Poseidon sonobuoy barriers.
-- 4. Regional Zone Prioritization: 60-75% budget allocated to Falklands AO, while
--    maintaining sparse, lightweight traffic on open-ocean Atlantic transit routes.
-- 5. Fully Configurable Limits & Trojans: In-code configuration tables + runtime
--    Key-Value store overrides for hardware scaling and playstyle presets.
-- 6. Asymmetric Grey-Zone Operations: Covert Argentine assets (Spy Trawlers, Drone
--    Motherships, Supply Runners, Harassment Boats) dynamically unmasked via visual
--    inspection or boarding, transitioning to side 'Suspect' or 'Argentina'.
-- 7. Destination Homebase Assignment: Commercial air traffic assigns destination airport
--    as homebase, guaranteeing planes do not execute 180-degree turnarounds on bingo fuel.
-- ==============================================================================

NSAP = {}

-- ==============================================================================
-- 1. CONFIGURATION & RUNTIME OVERRIDE ARCHITECTURE
-- ==============================================================================

local NSAP_CONFIG = {
    -- Master Switch & Execution Timing
    Enabled            = true,
    TickInterval       = 900,   -- 15 simulation minutes (900s)

    -- Default Population Caps (100% Configurable via KVS)
    MaxAir             = 50,
    MaxShips           = 50,
    MaxBiologics       = 25,
    TotalLimit         = 125,

    -- Sensor Detection Horizons (NM)
    AirDetectRange     = 220,   -- SAMPSON, Artisan, APG-81, Wedgetail MESA
    AirSpawnMin        = 260,
    AirSpawnMax        = 350,
    AirCullRange       = 420,

    SurfaceDetectStd   = 50,   -- Standard surface ship / helo radar horizon
    SurfaceSpawnMinStd = 75,
    SurfaceSpawnMaxStd = 110,
    SurfaceCullStd     = 140,

    SurfaceDetectExt   = 180,   -- Wedgetail MESA surface / Poseidon APY-10 / UAV Seaspray
    SurfaceSpawnMinExt = 220,
    SurfaceSpawnMaxExt = 280,
    SurfaceCullExt     = 340,

    BioDetectRange     = 20,   -- CAPTAS-4, 2087, 2050 active/passive sonar
    BioSpawnMin        = 25,
    BioSpawnMax        = 35,
    BioCullRange       = 45,

    -- Trojan & Asymmetric Warfare Settings
    Trojan             = {
        Enabled               = true,
        BaseProbability       = 0.05,
        TransitProbability    = 0.05,
        AscensionProbability  = 0.10,
        FalklandsProbability  = 0.25,
        DiscoveredSide        = "Suspect",
        HostileSide           = "Argentina",
        InspectDistanceNM     = 2.0,
        InspectRequiredTicks  = 1, -- Single visual inspection / boarding pass within 2.0 NM (every 15m tick)
        ContrabandScoreReward = 5,
        GcePenaltyPoints      = 50,
        RoeViolationPenalty   = 35
    }
}

-- Safe accessor for runtime KVS overrides
---@generic T
---@param key string
---@param defaultVal T
---@return T
local function GetCfg(key, defaultVal)
    local v = ScenEdit_GetKeyValue(key)
    if v and v ~= "" then
        local num = tonumber(v)
        if num and type(defaultVal) == "number" then return num end
        if (v == "true" or v == "TRUE") and type(defaultVal) == "boolean" then return true end
        if (v == "false" or v == "FALSE") and type(defaultVal) == "boolean" then return false end
        if type(defaultVal) == "string" then return v end
        if num then return num end
    end
    return defaultVal
end

local function IsDevMode()
    local dev = ScenEdit_GetKeyValue("FALKL_DEV_MODE")
    return (dev == "true" or dev == "TRUE")
end

local function Log(msg)
    if IsDevMode() then
        print("[NSAP] " .. msg)
    end
end

-- ==============================================================================
-- 2. STATIC ASSET & CORRIDOR CATALOGS
-- ==============================================================================

local NSAP_AIRPORTS = {
    { icao = "EGLL", name = "London Heathrow Airport",                lat = 51.4700,  lon = -0.4543 },
    { icao = "LEMD", name = "Madrid-Barajas Airport",                 lat = 40.4983,  lon = -3.5676 },
    { icao = "LPPT", name = "Lisbon Humberto Delgado Airport",        lat = 38.7742,  lon = -9.1342 },
    { icao = "GOOY", name = "Dakar Blaise Diagne Airport",            lat = 14.6711,  lon = -17.0733 },
    { icao = "GVAC", name = "Sal Amilcar Cabral Airport",             lat = 16.7414,  lon = -22.9494 },
    { icao = "SBRF", name = "Recife Guararapes Airport",              lat = -8.1264,  lon = -34.9228 },
    { icao = "SBGL", name = "Rio de Janeiro Galeao Airport",          lat = -22.8089, lon = -43.2500 },
    { icao = "SAEZ", name = "Buenos Aires Ezeiza Airport",            lat = -34.8222, lon = -58.5358 },
    { icao = "SUMU", name = "Montevideo Carrasco Airport",            lat = -34.8384, lon = -56.0308 },
    { icao = "SCEL", name = "Santiago Arturo Merino Benitez Airport", lat = -33.3928, lon = -70.7856 }
}

local NSAP_AIRCRAFT_MODELS = {
    { dbid = 3971, loadoutid = 19905, name = "Airbus A320-200",  category = "Airliner", minAlt = 30000, maxAlt = 38000, speed = 450 },
    { dbid = 2549, loadoutid = 9952,  name = "Boeing 737-800",   category = "Airliner", minAlt = 31000, maxAlt = 39000, speed = 455 },
    { dbid = 3977, loadoutid = 19922, name = "Airbus A330-200",  category = "LongHaul", minAlt = 34000, maxAlt = 41000, speed = 475 },
    { dbid = 3974, loadoutid = 19913, name = "Boeing 777-300ER", category = "LongHaul", minAlt = 33000, maxAlt = 41000, speed = 485 },
    { dbid = 2428, loadoutid = 9926,  name = "ATR-72-600",       category = "Regional", minAlt = 16000, maxAlt = 22000, speed = 270 }
}

local NSAP_SHIPPING_MODELS = {
    -- Merchant Freight & Tankers
    { dbid = 488, name = "Feeder Container",       speed = 14, category = "Cargo" },
    { dbid = 489, name = "Feedermax Container",    speed = 16, category = "Cargo" },
    { dbid = 490, name = "Panamax Container",      speed = 18, category = "Cargo" },
    { dbid = 491, name = "Bulk Carrier",           speed = 12, category = "Bulker" },
    { dbid = 492, name = "Crude Oil Tanker",       speed = 13, category = "Tanker" },
    { dbid = 493, name = "Chemical Tanker",        speed = 14, category = "Tanker" },
    { dbid = 496, name = "Ro-Ro Vehicle Carrier",  speed = 17, category = "RoRo" },
    -- Fishing & Research
    { dbid = 494, name = "Ocean Fishing Trawler",  speed = 9,  category = "Fishing" },
    { dbid = 495, name = "Research / Survey Ship", speed = 11, category = "Research" }
}

local NSAP_BIOLOGICS_MODELS = {
    { dbid = 354, name = "Blue Whale",               depth = -120, speed = 4 },
    { dbid = 92,  name = "Sperm Whale Pod",          depth = -250, speed = 3 },
    { dbid = 688, name = "Humpback Whale",           depth = -80,  speed = 5 },
    { dbid = 687, name = "Fin Whale Pod",            depth = -150, speed = 4 },
    { dbid = 355, name = "False Biological Contact", depth = -60,  speed = 2 }
}

-- Predefined Major Shipping & Airway Route Corridors
local NSAP_SHIPPING_LANES = {
    -- North Atlantic & Biscay
    { name = "Biscay-MidAtlantic",   fromLat = 47.0,  fromLon = -7.0,  toLat = 28.0,  toLon = -20.0, speed = 15 },
    -- Canary & Dakar Equatorial
    { name = "Canary-Equatorial",    fromLat = 28.0,  fromLon = -16.0, toLat = 2.0,   toLon = -24.0, speed = 14 },
    -- Ascension Mid-Atlantic Route
    { name = "MidAtlantic-Cape",     fromLat = -4.0,  fromLon = -14.0, toLat = -25.0, toLon = -8.0,  speed = 16 },
    -- South Atlantic / Falklands Outer Conservation Zone (Heavy Fishing)
    { name = "Falklands-ShelfBreak", fromLat = -48.0, fromLon = -58.0, toLat = -53.5, toLon = -56.5, speed = 9, isFishing = true },
    { name = "Burdwood-SouthOcean",  fromLat = -54.0, fromLon = -60.0, toLat = -51.0, toLon = -54.0, speed = 8, isFishing = true },
    -- River Plate / Argentine Coastal Traffic
    { name = "Plate-Patagonia",      fromLat = -36.0, fromLon = -55.0, toLat = -49.0, toLon = -63.0, speed = 13 }
}

-- ==============================================================================
-- 3. UTILITY & GEOMETRY FUNCTIONS
-- ==============================================================================

---@diagnostic disable-next-line: deprecated
local atan2 = math.atan2 or math.atan

local function DistNM(lat1, lon1, lat2, lon2)
    -- Fast spherical distance calculation in NM
    local dLat = math.rad(lat2 - lat1)
    local dLon = math.rad(lon2 - lon1)
    local a = math.sin(dLat / 2) ^ 2 + math.cos(math.rad(lat1)) * math.cos(math.rad(lat2)) * math.sin(dLon / 2) ^ 2
    local c = 2 * atan2(math.sqrt(a), math.sqrt(1 - a))
    return 3440.065 * c
end

local function BearingDeg(lat1, lon1, lat2, lon2)
    local phi1, phi2 = math.rad(lat1), math.rad(lat2)
    local deltaLambda = math.rad(lon2 - lon1)
    local y = math.sin(deltaLambda) * math.cos(phi2)
    local x = math.cos(phi1) * math.sin(phi2) - math.sin(phi1) * math.cos(phi2) * math.cos(deltaLambda)
    local theta = atan2(y, x)
    return (math.deg(theta) + 360) % 360
end

local function ProjectCoord(lat, lon, brgDeg, distNM)
    local rDist = distNM / 3440.065
    local rBrg = math.rad(brgDeg)
    local rLat = math.rad(lat)
    local rLon = math.rad(lon)

    local lat2 = math.asin(math.sin(rLat) * math.cos(rDist) + math.cos(rLat) * math.sin(rDist) * math.cos(rBrg))
    local lon2 = rLon +
    atan2(math.sin(rBrg) * math.sin(rDist) * math.cos(rLat), math.cos(rDist) - math.sin(rLat) * math.sin(lat2))
    return math.deg(lat2), (math.deg(lon2) + 540) % 360 - 180
end

local function Rnd(minVal, maxVal)
    return minVal + math.random() * (maxVal - minVal)
end

-- ==============================================================================
-- 4. PLAYER CLUSTER & SENSOR SURVEILLANCE STATE
-- ==============================================================================

local function GetPlayerSide()
    local side = ScenEdit_PlayerSide()
    if side and side ~= "" then return side end
    return "UK"
end

local function ScanPlayerFleetState()
    local playerSide = GetPlayerSide()
    local sideObj = VP_GetSide({ side = playerSide })
    if not sideObj or not sideObj.units then return nil end

    local state = {
        ships = {},
        air = {},
        hasExtRadar = false,
        activeAswAir = {},
        centroid = { lat = 0, lon = 0, count = 0 }
    }

    local sumLat, sumLon = 0, 0

    for _, desc in ipairs(sideObj.units) do
        local u = ScenEdit_GetUnit({ guid = desc.guid })
        if u then
            if u.type == "Ship" or u.type == "Submarine" then
                table.insert(state.ships, u)
                sumLat = sumLat + u.latitude
                sumLon = sumLon + u.longitude
                state.centroid.count = state.centroid.count + 1
            elseif u.type == "Aircraft" and (u.condition == "Airborne" or (u.altitude and u.altitude > 50) or u["airborne"]) then
                table.insert(state.air, u)
                -- Check for high-altitude long-range surface search radars
                -- (Wedgetail MESA, Poseidon APY-10, Protector UAV)
                local name = u.name:lower()
                if name:find("wedgetail") or name:find("poseidon") or name:find("protector") or name:find("p%-8") then
                    state.hasExtRadar = true
                end
                -- Check for active airborne ASW platforms (Merlin HM2, Poseidon)
                if name:find("merlin") or name:find("poseidon") or name:find("p%-8") then
                    table.insert(state.activeAswAir, u)
                end
            end
        end
    end

    if state.centroid.count > 0 then
        state.centroid.lat = sumLat / state.centroid.count
        state.centroid.lon = sumLon / state.centroid.count
    end

    return state
end

-- Determine campaign phase and zone prioritization based on fleet latitude
local function GetRegionalPriorities(fleetLat)
    -- Default transit phase
    local phase = "Transit"
    local falklWeight = 0.15
    local transitWeight = 0.70

    if fleetLat <= -40.0 then
        -- Fleet is in or approaching Falklands Area of Operations (< 600 NM)
        phase = "FalklandsAO"
        falklWeight = 0.75
        transitWeight = 0.25
    elseif fleetLat <= -2.0 and fleetLat >= -15.0 then
        -- Fleet is in Ascension Island theater
        phase = "Ascension"
        falklWeight = 0.20
        transitWeight = 0.50
    end

    return phase, falklWeight, transitWeight
end

-- ==============================================================================
-- 5. ACTIVE UNIT TRACKING & SERIALIZATION (KVS)
-- ==============================================================================

local function LoadActiveUnits()
    local raw = ScenEdit_GetKeyValue("NSAP_ACTIVE_UNITS")
    local list = {}
    if raw and raw ~= "" then
        for guid, uType in raw:gmatch("([^:;]+):([^:;]+)") do
            list[guid] = uType
        end
    end
    return list
end

local function SaveActiveUnits(list)
    local buf = {}
    local airCount, shipCount, bioCount = 0, 0, 0
    for guid, uType in pairs(list) do
        table.insert(buf, guid .. ":" .. uType)
        if uType == "Air" then
            airCount = airCount + 1
        elseif uType == "Ship" then
            shipCount = shipCount + 1
        elseif uType == "Bio" then
            bioCount = bioCount + 1
        end
    end
    ScenEdit_SetKeyValue("NSAP_ACTIVE_UNITS", table.concat(buf, ";"))
    ScenEdit_SetKeyValue("NSAP_AIR_COUNT", tostring(airCount))
    ScenEdit_SetKeyValue("NSAP_SHIP_COUNT", tostring(shipCount))
    ScenEdit_SetKeyValue("NSAP_BIO_COUNT", tostring(bioCount))
end

-- ==============================================================================
-- 6. GARBAGE COLLECTION & CULLING
-- ==============================================================================

local function CullStaleUnits(activeList, fleetState)
    if not fleetState or #fleetState.ships == 0 then return end

    local culledCount = 0
    local cLat, cLon = fleetState.centroid.lat, fleetState.centroid.lon

    for guid, uType in pairs(activeList) do
        local u = ScenEdit_GetUnit({ guid = guid })
        local shouldDelete = false

        if not u then
            -- Unit destroyed, landed, or disappeared from scenario
            activeList[guid] = nil
            culledCount = culledCount + 1
        else
            -- Calculate distance to fleet centroid
            local d = DistNM(u.latitude, u.longitude, cLat, cLon)

            if uType == "Air" then
                local cullDist = GetCfg("NSAP_CONFIG_AIR_CULL", NSAP_CONFIG.AirCullRange)
                if d > cullDist or (u.altitude and u.altitude < 1000) then
                    shouldDelete = true
                end
            elseif uType == "Ship" then
                local cullDist = fleetState.hasExtRadar and NSAP_CONFIG.SurfaceCullExt or NSAP_CONFIG.SurfaceCullStd
                if d > cullDist then
                    shouldDelete = true
                end
            elseif uType == "Bio" then
                local cullDist = GetCfg("NSAP_CONFIG_BIO_CULL", NSAP_CONFIG.BioCullRange)
                if d > cullDist then
                    shouldDelete = true
                end
            end

            if shouldDelete then
                pcall(function() ScenEdit_DeleteUnit({ guid = guid }) end)
                activeList[guid] = nil
                culledCount = culledCount + 1
            end
        end
    end

    if culledCount > 0 then
        Log("Culled " .. culledCount .. " out-of-range or landed neutral units.")
    end
end

-- ==============================================================================
-- 7. DYNAMIC SPAWNING ENGINES
-- ==============================================================================

-- 7.1 Commercial Airline Spawner
local function SpawnCommercialAirliner(fleetState, activeList)
    local model = NSAP_AIRCRAFT_MODELS[math.random(#NSAP_AIRCRAFT_MODELS)]
    local hub1 = NSAP_AIRPORTS[math.random(#NSAP_AIRPORTS)]
    local hub2 = NSAP_AIRPORTS[math.random(#NSAP_AIRPORTS)]
    while hub2.icao == hub1.icao do
        hub2 = NSAP_AIRPORTS[math.random(#NSAP_AIRPORTS)]
    end

    -- Project spawn position in the buffer ring relative to fleet centroid
    local cLat, cLon = fleetState.centroid.lat, fleetState.centroid.lon
    local spawnDist = Rnd(NSAP_CONFIG.AirSpawnMin, NSAP_CONFIG.AirSpawnMax)
    local spawnBrg = Rnd(0, 359)
    local sLat, sLon = ProjectCoord(cLat, cLon, spawnBrg, spawnDist)

    -- Vector towards destination hub
    local destBrg = BearingDeg(sLat, sLon, hub2.lat, hub2.lon)
    local alt = Rnd(model.minAlt, model.maxAlt)
    local fltNum = string.format("FLT-%s%d", hub1.icao:sub(1, 2), math.random(100, 999))

    -- CRITICAL CMO ENGINE FIX: Set homebase to DESTINATION hub (hub2), NOT origin.
    -- If the aircraft ever hits bingo fuel before being despawned/culled, CMO's native
    -- RTB behavior vectors it forward toward its destination rather than doing an
    -- abrupt 180-degree turnaround back to its departure point!
    local destGuid = ScenEdit_GetKeyValue("NSAP_HUB_" .. hub2.icao)
    if not destGuid or destGuid == "" then
        -- Fallback: attempt lookup by airfield facility name if KVS key was unseeded
        local f = ScenEdit_GetUnit({ side = "Neutral", name = hub2.name })
        if f then
            destGuid = f.guid
            ScenEdit_SetKeyValue("NSAP_HUB_" .. hub2.icao, destGuid)
        end
    end

    local spawnParams = {
        side = "Neutral",
        type = "Aircraft",
        dbid = model.dbid,
        loadoutid = model.loadoutid,
        name = fltNum,
        latitude = sLat,
        longitude = sLon,
        altitude = alt
    }
    if destGuid and destGuid ~= "" then
        spawnParams.base = destGuid
        spawnParams.homebase = destGuid
    end

    local u = ScenEdit_AddUnit(spawnParams)
    if u then
        local updateParams = {
            guid = u.guid,
            newheading = destBrg,
            newspeed = model.speed
        }
        if destGuid and destGuid ~= "" then
            updateParams.base = destGuid
        end
        ScenEdit_SetUnit(updateParams)

        -- Compute waypoint toward destination
        local wDist = math.min(800, DistNM(sLat, sLon, hub2.lat, hub2.lon))
        local wLat, wLon = ProjectCoord(sLat, sLon, destBrg, wDist)
        pcall(function()
            ScenEdit_SetUnit({
                guid = u.guid,
                course = { { lat = wLat, lon = wLon } }
            })
        end)

        activeList[u.guid] = "Air"
        Log("Spawned Airliner: " ..
        fltNum ..
        " (" ..
        model.name .. ") -> " .. hub2.icao .. " [Base: " .. (destGuid or "None") .. "] at FL" .. math.floor(alt / 100))
        return true
    end
    return false
end

-- 7.2 Commercial Shipping & Trojan Spawner
local function SpawnSurfaceShip(fleetState, activeList, phase, falklWeight)
    local isFalklands = (math.random() <= falklWeight)
    local lane = nil

    if isFalklands then
        lane = NSAP_SHIPPING_LANES[4] -- Falklands-ShelfBreak or Burdwood
        if math.random() > 0.5 then lane = NSAP_SHIPPING_LANES[5] end
    else
        lane = NSAP_SHIPPING_LANES[math.random(1, 3)]
    end

    -- Determine surface detection buffer
    local minSpawn = fleetState.hasExtRadar and NSAP_CONFIG.SurfaceSpawnMinExt or NSAP_CONFIG.SurfaceSpawnMinStd
    local maxSpawn = fleetState.hasExtRadar and NSAP_CONFIG.SurfaceSpawnMaxExt or NSAP_CONFIG.SurfaceSpawnMaxStd

    local cLat, cLon = fleetState.centroid.lat, fleetState.centroid.lon
    local spawnDist = Rnd(minSpawn, maxSpawn)
    local spawnBrg = Rnd(0, 359)
    local sLat, sLon = ProjectCoord(cLat, cLon, spawnBrg, spawnDist)

    -- Ship model selection (favor trawlers in Falklands zone)
    local model = nil
    if lane.isFishing or isFalklands then
        model = NSAP_SHIPPING_MODELS[8] -- Ocean Fishing Trawler
        if math.random() > 0.7 then model = NSAP_SHIPPING_MODELS[math.random(#NSAP_SHIPPING_MODELS)] end
    else
        model = NSAP_SHIPPING_MODELS[math.random(#NSAP_SHIPPING_MODELS)]
    end

    -- Check Trojan covert probability
    local trojanEnabled = GetCfg("NSAP_CONFIG_TROJAN_ENABLED", NSAP_CONFIG.Trojan.Enabled)
    local trojanProb = GetCfg("NSAP_CONFIG_TROJAN_PROB", NSAP_CONFIG.Trojan.BaseProbability)
    if isFalklands then
        trojanProb = GetCfg("NSAP_CONFIG_TROJAN_FALKL_PROB", NSAP_CONFIG.Trojan.FalklandsProbability)
    end

    local isTrojan = (trojanEnabled and (math.random() <= trojanProb))
    local shipName = string.format("%s %d", model.name, math.random(100, 999))

    local u = ScenEdit_AddUnit({
        side = "Neutral",
        type = "Ship",
        dbid = model.dbid,
        name = shipName,
        latitude = sLat,
        longitude = sLon
    })

    if u then
        -- Vector across or through fleet path
        local hdg = Rnd(0, 359)
        local spd = Rnd(model.speed - 2, model.speed + 2)
        ScenEdit_SetUnit({
            guid = u.guid,
            newheading = hdg,
            newspeed = math.max(6, spd)
        })

        -- Multi-waypoint navigation route
        local w1Lat, w1Lon = ProjectCoord(sLat, sLon, hdg, 60)
        local w2Lat, w2Lon = ProjectCoord(w1Lat, w1Lon, (hdg + Rnd(-25, 25)) % 360, 80)
        pcall(function()
            ScenEdit_SetUnit({
                guid = u.guid,
                course = {
                    { lat = w1Lat, lon = w1Lon },
                    { lat = w2Lat, lon = w2Lon }
                }
            })
        end)

        activeList[u.guid] = "Ship"

        -- Tag covert Trojan metadata in KVS
        if isTrojan then
            ScenEdit_SetKeyValue("NSAP_IS_TROJAN_" .. u.guid, "true")
            local roll = math.random()
            local archetype = "SpyTrawler"
            if roll < 0.20 then
                archetype = "DroneCarrier"
            elseif roll < 0.50 then
                archetype = "SupplyRunner"
            elseif roll < 0.75 then
                archetype = "HarassmentBoat"
            end

            ScenEdit_SetKeyValue("NSAP_TROJAN_TYPE_" .. u.guid, archetype)
            Log(">>> Spawned COVERT TROJAN [" .. archetype .. "]: " .. shipName)
        else
            Log("Spawned Civilian Ship: " .. shipName .. " (" .. model.category .. ")")
        end
        return true
    end
    return false
end

-- 7.3 Subsurface Biologics Spawner
local function SpawnBiologicsPod(fleetState, activeList)
    local model = NSAP_BIOLOGICS_MODELS[math.random(#NSAP_BIOLOGICS_MODELS)]
    local sLat, sLon = 0, 0

    -- Prioritize spawning ahead of active airborne ASW assets (Merlin/Poseidon)
    if #fleetState.activeAswAir > 0 then
        local aswAc = fleetState.activeAswAir[math.random(#fleetState.activeAswAir)]
        local fwdDist = Rnd(15, 25)
        local fwdBrg = aswAc.heading or Rnd(0, 359)
        sLat, sLon = ProjectCoord(aswAc.latitude, aswAc.longitude, fwdBrg, fwdDist)
    else
        -- Spawn in deep water 25-35 NM ahead of surface combatant screen
        local cLat, cLon = fleetState.centroid.lat, fleetState.centroid.lon
        local fwdDist = Rnd(NSAP_CONFIG.BioSpawnMin, NSAP_CONFIG.BioSpawnMax)
        local fwdBrg = Rnd(0, 359)
        sLat, sLon = ProjectCoord(cLat, cLon, fwdBrg, fwdDist)
    end

    local bioName = string.format("%s %d", model.name, math.random(10, 99))
    local u = ScenEdit_AddUnit({
        side = "Nature",
        type = "Submarine",
        dbid = model.dbid,
        name = bioName,
        latitude = sLat,
        longitude = sLon
    })

    if u then
        ScenEdit_SetUnit({
            guid = u.guid,
            newheading = Rnd(0, 359),
            newspeed = model.speed,
            newdepth = model.depth
        })

        activeList[u.guid] = "Bio"
        Log("Spawned Subsurface Biologic: " .. bioName .. " at depth " .. model.depth .. " ft")
        return true
    end
    return false
end

-- ==============================================================================
-- 8. VISUAL INSPECTION & ASYMMETRIC WARFARE RESOLUTION
-- ==============================================================================

local function RunVisualInspectionSweep(fleetState)
    local maxDistNM = GetCfg("NSAP_CONFIG_INSPECT_DIST_NM", NSAP_CONFIG.Trojan.InspectDistanceNM)
    local reqTicks = GetCfg("NSAP_CONFIG_INSPECT_TICKS_REQ", NSAP_CONFIG.Trojan.InspectRequiredTicks)

    local neutralSide = VP_GetSide({ side = "Neutral" })
    if not neutralSide or not neutralSide.units then return end

    for _, desc in ipairs(neutralSide.units) do
        local ship = ScenEdit_GetUnit({ guid = desc.guid })
        if ship and ship.type == "Ship" then
            local isResolved = ScenEdit_GetKeyValue("NSAP_RESOLVED_" .. ship.guid)

            if isResolved ~= "true" then
                -- Check proximity to player airborne aircraft or surface vessels
                local unitInRange = false
                local inspectingUnit = nil

                for _, ac in ipairs(fleetState.air) do
                    local d = DistNM(ac.latitude, ac.longitude, ship.latitude, ship.longitude)
                    if d <= maxDistNM then
                        unitInRange = true
                        inspectingUnit = ac
                        break
                    end
                end

                if not unitInRange and fleetState.ships then
                    for _, s in ipairs(fleetState.ships) do
                        local d = DistNM(s.latitude, s.longitude, ship.latitude, ship.longitude)
                        if d <= maxDistNM then
                            unitInRange = true
                            inspectingUnit = s
                            break
                        end
                    end
                end

                if unitInRange then
                    local ticks = tonumber(ScenEdit_GetKeyValue("NSAP_INSPECT_TICKS_" .. ship.guid)) or 0
                    ticks = ticks + 1
                    ScenEdit_SetKeyValue("NSAP_INSPECT_TICKS_" .. ship.guid, tostring(ticks))

                    if ticks >= reqTicks then
                        -- Identification resolved!
                        ScenEdit_SetKeyValue("NSAP_RESOLVED_" .. ship.guid, "true")
                        local isTrojan = (ScenEdit_GetKeyValue("NSAP_IS_TROJAN_" .. ship.guid) == "true")
                        local inspectorName = inspectingUnit and inspectingUnit.name or "Patrol Unit"

                        if isTrojan then
                            local archetype = ScenEdit_GetKeyValue("NSAP_TROJAN_TYPE_" .. ship.guid) or "SpyTrawler"
                            ---@type string
                            local targetSide = tostring(GetCfg("NSAP_CONFIG_TROJAN_TARGET_SIDE", NSAP_CONFIG.Trojan.DiscoveredSide))

                            -- Reclassify vessel side
                            ScenEdit_SetUnitSide({
                                guid = ship.guid,
                                side = "Neutral",
                                newside = targetSide
                            })

                            local newName = string.format("[Identified %s] %s", archetype, ship.name)
                            ScenEdit_SetUnit({ guid = ship.guid, newname = newName })

                            -- Award victory points
                            local currentScore = ScenEdit_GetScore(GetPlayerSide()) or 0
                            ScenEdit_SetScore(GetPlayerSide(), currentScore + NSAP_CONFIG.Trojan.ContrabandScoreReward,
                                "Covert Vessel Intercepted: " .. ship.name)

                            -- Deduct GCE Argentine CP if supply runner
                            if archetype == "SupplyRunner" then
                                local gceVal = tonumber(ScenEdit_GetKeyValue("ZCTRL_WESTFALKL_ARG_PWR")) or 150
                                ScenEdit_SetKeyValue("ZCTRL_WESTFALKL_ARG_PWR",
                                    tostring(math.max(10, gceVal - NSAP_CONFIG.Trojan.GcePenaltyPoints)))
                            end

                            -- Dispatch Intelligence Alert
                            local alertHtml = string.format([[
<!DOCTYPE html>
<html>
<head><style>body{background:#0d1117;color:#c9d1d9;font-family:Consolas,monospace;padding:15px;}</style></head>
<body>
<h2 style="color:#f85149;">OPERATIONAL INTELLIGENCE ALERT</h2>
<h4 style="color:#d29922;">COVERT ASSET UNCOVERED: %s</h4>
<p>Visual inspection conducted by <b>%s</b> confirms vessel <b>%s</b> is acting in direct support of Argentine operations.</p>
<p><b>Classification:</b> %s<br><b>Disposition:</b> Reclassified to [%s]. Cleared for boarding or engagement in accordance with Rules of Engagement.</p>
</body>
</html>]], archetype:upper(), inspectorName, ship.name, archetype, targetSide)

                            pcall(function()
                                UI_CallAdvancedHTMLDialog("INTELLIGENCE ALERT: COVERT ASSET UNMASKED", alertHtml,
                                    { "Acknowledge" })
                            end)
                            print("[NSAP] SUCCESS: Covert asset unmasked: " .. ship.name .. " (" .. archetype .. ")")
                        else
                            -- Genuine neutral vessel verified
                            local playerSide = GetPlayerSide()
                            pcall(function()
                                ScenEdit_SpecialMessage(playerSide,
                                    "Visual inspection by " .. inspectorName .. " confirms vessel '" ..
                                    ship.name .. "' is standard commercial maritime traffic. Cleared for passage.")
                            end)
                            Log("Visual inspection verified genuine civilian: " .. ship.name)
                        end
                    else
                        Log("Inspecting vessel " .. ship.name .. " - Progress: " .. ticks .. "/" .. reqTicks)
                    end
                end
            end
        end
    end
end

-- ==============================================================================
-- 9. MASTER EXECUTION CYCLE
-- ==============================================================================

function NSAP.Run()
    local enabled = GetCfg("NSAP_CONFIG_ENABLED", NSAP_CONFIG.Enabled)
    if not enabled then return end

    Log("Starting NSAP simulation cycle...")

    -- 1. Scan player fleet & active sensors
    local fleetState = ScanPlayerFleetState()
    if not fleetState or #fleetState.ships == 0 then
        Log("No active player ships located; skipping cycle.")
        return
    end

    local phase, falklWeight, transitWeight = GetRegionalPriorities(fleetState.centroid.lat)
    Log(string.format("Fleet Centroid: %.2f, %.2f | Phase: %s | Falklands Priority: %.0f%%",
        fleetState.centroid.lat, fleetState.centroid.lon, phase, falklWeight * 100))

    -- 2. Load active units and execute garbage collection
    local activeUnits = LoadActiveUnits()
    CullStaleUnits(activeUnits, fleetState)

    -- 3. Evaluate configurable quota caps
    local maxAir                             = GetCfg("NSAP_CONFIG_MAX_AIR", NSAP_CONFIG.MaxAir)
    local maxShips                           = GetCfg("NSAP_CONFIG_MAX_SHIPS", NSAP_CONFIG.MaxShips)
    local maxBio                             = GetCfg("NSAP_CONFIG_MAX_BIO", NSAP_CONFIG.MaxBiologics)
    local maxTotal                           = GetCfg("NSAP_CONFIG_TOTAL_LIMIT", NSAP_CONFIG.TotalLimit)

    -- Count active categories
    local curAir, curShips, curBio, curTotal = 0, 0, 0, 0
    for _, uType in pairs(activeUnits) do
        curTotal = curTotal + 1
        if uType == "Air" then
            curAir = curAir + 1
        elseif uType == "Ship" then
            curShips = curShips + 1
        elseif uType == "Bio" then
            curBio = curBio + 1
        end
    end

    Log(string.format("Current Population: Air %d/%d, Ships %d/%d, Biologics %d/%d (Total %d/%d)",
        curAir, maxAir, curShips, maxShips, curBio, maxBio, curTotal, maxTotal))

    -- 4. Spawn missing quota deficits (up to 3 units per tick to prevent spikes)
    local spawnedThisTick = 0

    -- Commercial Air Spawning
    if curAir < maxAir and curTotal < maxTotal and spawnedThisTick < 3 then
        if SpawnCommercialAirliner(fleetState, activeUnits) then
            curAir = curAir + 1
            curTotal = curTotal + 1
            spawnedThisTick = spawnedThisTick + 1
        end
    end

    -- Commercial Shipping & Trojan Spawning
    if curShips < maxShips and curTotal < maxTotal and spawnedThisTick < 3 then
        if SpawnSurfaceShip(fleetState, activeUnits, phase, falklWeight) then
            curShips = curShips + 1
            curTotal = curTotal + 1
            spawnedThisTick = spawnedThisTick + 1
        end
    end

    -- Subsurface Biologics Spawning
    if curBio < maxBio and curTotal < maxTotal and spawnedThisTick < 3 then
        if SpawnBiologicsPod(fleetState, activeUnits) then
            curBio = curBio + 1
            curTotal = curTotal + 1
            spawnedThisTick = spawnedThisTick + 1
        end
    end

    -- 5. Execute Visual Inspection & Grey-Zone Resolution
    RunVisualInspectionSweep(fleetState)

    -- 6. Save updated active units table to KVS
    SaveActiveUnits(activeUnits)

    local tickCount = (tonumber(ScenEdit_GetKeyValue("NSAP_TICK_COUNT")) or 0) + 1
    ScenEdit_SetKeyValue("NSAP_TICK_COUNT", tostring(tickCount))
    Log("NSAP cycle #" .. tickCount .. " completed successfully.")
end

-- If executed directly in Lua console, run a cycle
if ScenEdit_GetKeyValue("NSAP_INITIALIZED") == "true" then
    NSAP.Run()
end
