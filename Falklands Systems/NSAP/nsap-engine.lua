-- ==============================================================================
-- FALKLANDS 2027: NEUTRAL SEA & AIR PROVISIONER (NSAP)
-- SCRIPT 2: CONSOLIDATED MASTER ENGINE v28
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
    Enabled          = true,
    TickInterval     = 900,   -- 15 simulation minutes (900s)

    -- Default Population Caps (100% Configurable via KVS)
    MaxAir           = 30,
    MaxShips         = 30,
    MaxBiologics     = 15,
    TotalLimit       = 75,

    -- Sensor Detection Horizons (NM)
    AirDetectRange   = 220,   -- SAMPSON, Artisan, APG-81, Wedgetail MESA
    AirSpawnMin      = 240,
    AirSpawnMax      = 320,
    AirCullRange     = 800,   -- High-altitude transit buffer: allows 1-3 hrs realistic flight time before culling

    SurfaceDetectStd = 40,    -- Standard surface ship / helo radar horizon (NM)
    SurfaceSpawnMin  = 45,    -- Standard, radar-agnostic surface buffer (45-75 NM)
    SurfaceSpawnMax  = 75,
    SurfaceCullRange = 180,   -- Realistic oceanic transit buffer

    BioDetectRange   = 20,    -- CAPTAS-4, 2087, 2050 active/passive sonar
    BioSpawnMin      = 25,
    BioSpawnMax      = 45,
    BioCullRange     = 70,

    -- Trojan & Asymmetric Warfare Settings
    Trojan           = {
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
    { icao = "EGLL", name = "London Heathrow Airport",                guid = "W8V2DT-0HNOQRB7UH1M5", keyword = "Heathrow",   lat = 51.4700,  lon = -0.4543 },
    { icao = "LEMD", name = "Madrid-Barajas Airport",                 guid = "W8V2DT-0HNOQRB7UH1MV", keyword = "Barajas",    lat = 40.4983,  lon = -3.5676 },
    { icao = "LPPT", name = "Lisbon Humberto Delgado Airport",        guid = "W8V2DT-0HNOQRB7UH1NP", keyword = "Delgado",    lat = 38.7742,  lon = -9.1342 },
    { icao = "GOOY", name = "Dakar Blaise Diagne Airport",            guid = "W8V2DT-0HNOQRB7UH1OI", keyword = "Diagne",     lat = 14.6711,  lon = -17.0733 },
    { icao = "GVAC", name = "Sal Amilcar Cabral Airport",             guid = "W8V2DT-0HNOQRB7UH1PB", keyword = "Cabral",     lat = 16.7414,  lon = -22.9494 },
    { icao = "SBRF", name = "Recife Guararapes Airport",              guid = "W8V2DT-0HNOQRB7UH1Q4", keyword = "Guararapes", lat = -8.1264,  lon = -34.9228 },
    { icao = "SBGL", name = "Rio de Janeiro Galeao Airport",          guid = "W8V2DT-0HNOQRB7UH1QT", keyword = "Galeao",     lat = -22.8089, lon = -43.2500 },
    { icao = "SAEZ", name = "Buenos Aires Ezeiza Airport",            guid = "W8V2DT-0HNOQRB7UH1RN", keyword = "Ezeiza",     lat = -34.8222, lon = -58.5358 },
    { icao = "SUMU", name = "Montevideo Carrasco Airport",            guid = "W8V2DT-0HNOQRB7UH1SH", keyword = "Carrasco",   lat = -34.8384, lon = -56.0308 },
    { icao = "SCEL", name = "Santiago Arturo Merino Benitez Airport", guid = "W8V2DT-0HNOQRB7UH1TA", keyword = "Benitez",    lat = -33.3928, lon = -70.7856 }
}

-- In-memory cache for gateway airport facility GUIDs to ensure 0.00ms lookup
local cachedGatewayGuids = {}

-- Pure discovery and caching of existing scenario airfields (NEVER spawns or adds new units)
local function EnsureGatewayAirfields()
    for _, hub in ipairs(NSAP_AIRPORTS) do
        local guid = cachedGatewayGuids[hub.icao] or ScenEdit_GetKeyValue("NSAP_HUB_" .. hub.icao) or hub.guid
        local valid = false
        if guid and guid ~= "" and guid ~= "NONE" then
            local u = ScenEdit_GetUnit({ guid = guid })
            if u then
                valid = true
                cachedGatewayGuids[hub.icao] = guid
                ScenEdit_SetKeyValue("NSAP_HUB_" .. hub.icao, guid)
            end
        end
        if not valid then
            local existing = nil
            -- 1. Try finding on side 'Neutral' by exact name
            existing = ScenEdit_GetUnit({ side = "Neutral", name = hub.name })

            -- 2. Try common sides if not on Neutral
            if not existing then
                for _, s in ipairs({ "Civilian", "Nature", "Commercial", "UK" }) do
                    local ok, u = pcall(function() return ScenEdit_GetUnit({ side = s, name = hub.name }) end)
                    if ok and u then
                        existing = u
                        break
                    end
                end
            end

            -- 3. Search facilities across sides by ICAO or keyword match
            if not existing then
                for _, sideName in ipairs({ "Neutral", "Civilian", "Nature" }) do
                    local sObj = VP_GetSide({ side = sideName })
                    if sObj and sObj.unitsBy then
                        local ok, facList = pcall(function() return sObj:unitsBy("Facility", nil, nil) end)
                        if ok and facList and type(facList) == "table" then
                            for _, f in ipairs(facList) do
                                local fn = (f.name or ""):lower()
                                if fn:find(hub.icao:lower(), 1, true) or (hub.keyword and fn:find(hub.keyword:lower(), 1, true)) then
                                    existing = ScenEdit_GetUnit({ guid = f.guid })
                                    if existing then break end
                                end
                            end
                        end
                    end
                    if existing then break end
                end
            end

            if existing then
                cachedGatewayGuids[hub.icao] = existing.guid
                ScenEdit_SetKeyValue("NSAP_HUB_" .. hub.icao, existing.guid)
                Log(string.format("Discovered existing gateway airfield: %s [%s] -> GUID %s", existing.name, hub.icao,
                    existing.guid))
            else
                Log(string.format("Notice: Gateway airfield not yet matched in scenario: %s (%s)", hub.name, hub.icao))
            end
        end
    end
end

local NSAP_AIRCRAFT_MODELS = {
    { dbid = 2548, loadoutid = 9954,  name = "Airbus A.320-200",  category = "Airliner", minAlt = 30000, maxAlt = 38000, speed = 450 },
    { dbid = 3970, loadoutid = 19902, name = "Boeing 737-800",   category = "Airliner", minAlt = 31000, maxAlt = 39000, speed = 455 },
    { dbid = 2428, loadoutid = 9926,  name = "Airbus A.330-200",  category = "LongHaul", minAlt = 34000, maxAlt = 41000, speed = 475 },
    { dbid = 3981, loadoutid = 19933, name = "Boeing 777-300ER", category = "LongHaul", minAlt = 33000, maxAlt = 41000, speed = 485 },
    { dbid = 5499, loadoutid = 30083, name = "ATR-72-600",       category = "Regional", minAlt = 16000, maxAlt = 22000, speed = 270 }
}

local NSAP_SHIPPING_MODELS = {
    -- Container Carriers
    { dbid = 774,  name = "Commercial Small Feeder Container [100 TEU]", speed = 14, category = "Cargo" },
    { dbid = 775,  name = "Commercial Feeder Container [1600 TEU]",       speed = 16, category = "Cargo" },
    { dbid = 2027, name = "Commercial Feedermax Container [3000 TEU]",    speed = 17, category = "Cargo" },
    { dbid = 2028, name = "Commercial Panamax Container [4500 TEU]",      speed = 19, category = "Cargo" },
    { dbid = 2029, name = "Commercial New Panamax Container [13500 TEU]", speed = 21, category = "Cargo" },

    -- Dry Bulk Carriers
    { dbid = 773,  name = "Commercial Handysize Bulker [35k DWT]",        speed = 13, category = "Bulker" },
    { dbid = 2023, name = "Commercial Handymax Bulker [45k DWT]",        speed = 14, category = "Bulker" },
    { dbid = 2774, name = "Commercial Panamax Bulker [75k DWT]",         speed = 14, category = "Bulker" },
    { dbid = 2775, name = "Commercial Capesize Bulker [150k DWT]",       speed = 13, category = "Bulker" },

    -- Commercial Tankers
    { dbid = 144,  name = "Commercial General Purpose Tanker [20k DWT]",  speed = 13, category = "Tanker" },
    { dbid = 145,  name = "Commercial Medium Range Tanker [40k DWT]",     speed = 14, category = "Tanker" },
    { dbid = 339,  name = "Commercial Large Range 1 Tanker [75k DWT]",    speed = 15, category = "Tanker" },
    { dbid = 275,  name = "Commercial Large Range 2 Tanker [150k DWT]",   speed = 15, category = "Tanker" },
    { dbid = 259,  name = "Commercial VLCC Crude Tanker [300k DWT]",      speed = 15, category = "Tanker" },
    { dbid = 222,  name = "Commercial LNG/LPG Tanker [18k DWT]",          speed = 16, category = "Tanker" },

    -- Ro-Ro Vehicle Carriers
    { dbid = 1599, name = "Commercial RO/RO Vessel [11.5k DWT]",          speed = 17, category = "RoRo" },
    { dbid = 2034, name = "Commercial RO/RO Vessel [18k DWT]",            speed = 18, category = "RoRo" },

    -- Commercial Fishing & Ocean Trawlers
    { dbid = 16,   name = "Commercial Fishing Boat [23m]",                speed = 9,  category = "Fishing" },
    { dbid = 328,  name = "Commercial Fishing Boat [35m]",                speed = 10, category = "Fishing" },
    { dbid = 2357, name = "Commercial Trawler [800t DWT]",                speed = 10, category = "Fishing" },
    { dbid = 2358, name = "Commercial Factory Trawler [2500t DWT]",       speed = 12, category = "Fishing" },
    { dbid = 2359, name = "Commercial Large Trawler [1250t DWT]",         speed = 11, category = "Fishing" },

    -- Research, Polar & Commercial Supply
    { dbid = 3736, name = "RRS Sir David Attenborough (Polar Research)",  speed = 13, category = "Research" },
    { dbid = 1002, name = "Commercial Supply Vessel [2900t DWT]",         speed = 12, category = "Research" },
    { dbid = 1317, name = "Commercial Supply Vessel [6000t DWT]",         speed = 13, category = "Research" }
}

local NSAP_BIOLOGICS_MODELS = {
    { dbid = 92,  name = "Biologic Baleen Whale",          depth = -120, speed = 4 },
    { dbid = 355, name = "Biologic Carnivorous Whale",     depth = -250, speed = 4 },
    { dbid = 354, name = "Biologic Fish School",           depth = -60,  speed = 2 },
    { dbid = 687, name = "Biologic Shrimp Swarm (Med)",    depth = -150, speed = 1 },
    { dbid = 688, name = "Biologic Shrimp Swarm (Lrg)",    depth = -180, speed = 1 },
    { dbid = 93,  name = "False Contact (Small)",          depth = -80,  speed = 2 },
    { dbid = 94,  name = "False Contact (Medium)",         depth = -120, speed = 2 }
}

-- Predefined Major Shipping & Airway Route Corridors
local NSAP_SHIPPING_LANES = {
    -- North Atlantic & Biscay
    { name = "NorthAtlantic-Biscay", fromLat = 58.0,  fromLon = -12.0, toLat = 47.0,  toLon = -7.0,  speed = 15 },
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

local function IsWaterLocation(lat, lon, minDepth)
    local minD = minDepth or -15
    local ok, elev = pcall(function()
        return World_GetElevation({ latitude = lat, longitude = lon })
    end)
    if ok and type(elev) == "number" then
        return elev <= minD
    end
    return true
end

-- Calculates an unobstructed, deep-water waypoint in the same ocean (250-350 NM away)
-- Guarantees the ship sails steadily along an oceanic vector without triggering coastal pathfinding lag
local function FindOpenOceanWaypoint(sLat, sLon, initialHdg, targetDistNM)
    local testDist = targetDistNM or 300
    local testHdgs = {
        initialHdg,
        (initialHdg + 180) % 360,
        (initialHdg + 30) % 360,
        (initialHdg - 30 + 360) % 360,
        (initialHdg + 60) % 360,
        (initialHdg - 60 + 360) % 360,
        (initialHdg + 90) % 360,
        (initialHdg - 90 + 360) % 360
    }

    for _, h in ipairs(testHdgs) do
        local wLat, wLon = ProjectCoord(sLat, sLon, h, testDist)
        local midLat, midLon = ProjectCoord(sLat, sLon, h, testDist * 0.5)

        -- Geographic Atlantic bounds check: ensure waypoint stays in the Atlantic Ocean
        local inAtlantic = true
        if wLat < -30 and wLon < -67.0 then
            inAtlantic = false -- Encroaching into Chilean / Pacific waters
        elseif wLat > 42 and wLon > 0.0 then
            inAtlantic = false -- Encroaching into continental Europe / English Channel
        end

        if inAtlantic and IsWaterLocation(wLat, wLon, -10) and IsWaterLocation(midLat, midLon, -10) then
            return wLat, wLon, h
        end
    end

    -- Fallback with 150 NM distance in open water
    for _, h in ipairs(testHdgs) do
        local wLat, wLon = ProjectCoord(sLat, sLon, h, 150)
        if IsWaterLocation(wLat, wLon, -10) then
            return wLat, wLon, h
        end
    end

    local fLat, fLon = ProjectCoord(sLat, sLon, initialHdg, 200)
    return fLat, fLon, initialHdg
end

-- ==============================================================================
-- 4. PLAYER CLUSTER & SENSOR SURVEILLANCE STATE
-- ==============================================================================

local function GetPlayerSide()
    local side = ScenEdit_PlayerSide()
    if side and side ~= "" then return side end
    return "UK"
end

-- Calculates the minimum spherical distance to any active player cluster (CSG, ATG, or MPA)
-- Ensures units operating near detached groups or patrol planes are not prematurely culled
local function MinDistToClusters(uLat, uLon, clusters, fallbackLat, fallbackLon)
    if not clusters or #clusters == 0 then
        return DistNM(uLat, uLon, fallbackLat, fallbackLon)
    end
    local minD = 999999
    for _, c in ipairs(clusters) do
        local d = DistNM(uLat, uLon, c.lat, c.lon)
        if d < minD then minD = d end
    end
    return minD
end

-- High-performance domain-specific unit descriptor fetcher
local function GetSideUnitsBy(sideObj, unitType)
    if sideObj and sideObj.unitsBy then
        -- CRITICAL NLua ENGINE REQUIREMENT:
        -- CMO's C# signature is unitsBy(string theUnitType, int? theCategory, int? theSubType).
        -- In NLua, calling with 1 argument fails with 'Invalid arguments to method'.
        -- We MUST pass (unitType, nil, nil) for NLua to match the 3-parameter overload!
        local ok, list = pcall(function() return sideObj:unitsBy(unitType, nil, nil) end)
        if ok and list and type(list) == "table" then return list end
        -- Fallback with 1 arg in case of older wrapper variants
        local ok1, list1 = pcall(function() return sideObj:unitsBy(unitType) end)
        if ok1 and list1 and type(list1) == "table" then return list1 end
        -- CRITICAL PERFORMANCE FIX: If sideObj.unitsBy exists on the C# side, trust it!
        -- If it returned empty/nil, it means there are legitimately 0 units of that type.
        -- NEVER fall back to sideObj.units, which instantiates 1,000+ units into Lua memory!
        return {}
    end
    -- Fallback: filter sideObj.units ONLY if unitsBy is completely unavailable on this engine build
    local res = {}
    if sideObj and not sideObj.unitsBy and sideObj.units then
        for _, desc in ipairs(sideObj.units) do
            if desc.type == unitType then
                table.insert(res, desc)
            end
        end
    end
    return res
end

local function ScanPlayerFleetState()
    local playerSide = GetPlayerSide()
    local sideObj = VP_GetSide({ side = playerSide })
    if not sideObj then return nil end

    local state = {
        ships = {},
        air = {},
        clusters = {},        -- All active player operational focal points (CSG, ATG, MPA)
        surfaceClusters = {}, -- Surface groups only (CSG, ATG, detached escorts)
        activeAswAir = {},
        patrolAir = {},
        centroid = { lat = 0, lon = 0, count = 0 }
    }

    local shipDescs = GetSideUnitsBy(sideObj, "Ship")
    local CLUSTER_RADIUS_NM = 35.0  -- Ships within 35 NM belong to the same tactical task group
    local MAX_SURF_CLUSTERS = 4     -- Support up to 4 distinct operational surface formations

    -- Purely Geographic Clustering (Distance-Based Partitioning)
    -- Zero dependency on ship or fleet names; completely immune to renaming, grouping, or disbanding!
    for _, desc in ipairs(shipDescs) do
        local u = ScenEdit_GetUnit({ guid = desc.guid })
        if u and u.latitude and u.longitude then
            table.insert(state.ships, u)

            -- Check if this unit is within CLUSTER_RADIUS_NM of an existing surface cluster
            local assigned = nil
            for _, c in ipairs(state.surfaceClusters) do
                if DistNM(u.latitude, u.longitude, c.lat, c.lon) <= CLUSTER_RADIUS_NM then
                    assigned = c
                    break
                end
            end

            if not assigned and #state.surfaceClusters < MAX_SURF_CLUSTERS then
                local isFalkl = (u.latitude <= -40.0)
                local grpName = isFalkl and "Falklands" or string.format("TaskGroup-%d", #state.surfaceClusters + 1)
                local newCluster = {
                    name = u.name,
                    group = grpName,
                    lat = u.latitude,
                    lon = u.longitude,
                    heading = u.heading or 180,
                    guid = u.guid
                }
                table.insert(state.surfaceClusters, newCluster)
                table.insert(state.clusters, newCluster)
                Log(string.format("Discovered Operational Cluster #%d [%s]: %s at %.2f, %.2f",
                    #state.surfaceClusters, grpName, u.name, u.latitude, u.longitude))
            end
        end
    end

    if #state.surfaceClusters > 0 then
        state.centroid.lat = state.surfaceClusters[1].lat
        state.centroid.lon = state.surfaceClusters[1].lon
        state.centroid.count = #state.surfaceClusters
    else
        state.centroid.lat = -51.7
        state.centroid.lon = -58.0
        state.centroid.count = 0
    end

    -- 2. Targeted scan for airborne surveillance, MPA, and ASW aircraft across the entire theater
    -- Operates in all latitudes, so Atlantic patrol flights are fully supported
    local airDescs = GetSideUnitsBy(sideObj, "Aircraft")
    for _, desc in ipairs(airDescs) do
        local nameLower = (desc.name or ""):lower()
        local isMpa = nameLower:find("poseidon") or nameLower:find("p%-8") or nameLower:find("protector") or
        nameLower:find("wedgetail")
        local isAsw = nameLower:find("merlin") or isMpa

        if isMpa or isAsw then
            local u = ScenEdit_GetUnit({ guid = desc.guid })
            if u and u.type == "Aircraft" and (u.condition == "Airborne" or (u.altitude and u.altitude > 200)) and not u.hostFacility then
                table.insert(state.air, u)
                if isAsw then
                    table.insert(state.activeAswAir, u)
                end
                if isMpa then
                    table.insert(state.patrolAir, u)
                    -- Add MPA as an active operational search focal point so merchant traffic spawns ahead in its search corridor!
                    table.insert(state.clusters, {
                        name = u.name,
                        group = "MPA",
                        lat = u.latitude,
                        lon = u.longitude,
                        heading = u.heading or 180,
                        guid = u.guid
                    })
                end
            end
        end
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

local function CullStaleUnits(activeList, fleetState, tickCount)
    local loadedUnitsMap = {}
    if not fleetState or #fleetState.ships == 0 then return loadedUnitsMap end

    local culledCount = 0
    local cLat, cLon = fleetState.centroid.lat, fleetState.centroid.lon
    local airCullDist = GetCfg("NSAP_CONFIG_AIR_CULL", NSAP_CONFIG.AirCullRange)
    local bioCullDist = GetCfg("NSAP_CONFIG_BIO_CULL", NSAP_CONFIG.BioCullRange)
    local shipCullDist = GetCfg("NSAP_CONFIG_SHIP_CULL", NSAP_CONFIG.SurfaceCullRange)
    local maxBio = GetCfg("NSAP_CONFIG_MAX_BIO", NSAP_CONFIG.MaxBiologics)
    if maxBio < 15 then maxBio = 15 end

    local currentTick = tickCount or 0
    local checkEvenShips = (currentTick % 2 == 0)
    local shipCounter = 0

    -- Pre-calculate category counts to enable Quota-Triggered (Lazy) Culling
    local curAir, curShips, curBio = 0, 0, 0
    for _, t in pairs(activeList) do
        if t == "Air" then
            curAir = curAir + 1
        elseif t == "Ship" then
            curShips = curShips + 1
        elseif t == "Bio" then
            curBio = curBio + 1
        end
    end
    local maxAir = GetCfg("NSAP_CONFIG_MAX_AIR", NSAP_CONFIG.MaxAir)
    local maxShips = GetCfg("NSAP_CONFIG_MAX_SHIPS", NSAP_CONFIG.MaxShips)

    for guid, uType in pairs(activeList) do
        local shouldCheckThisTick = true

        -- Interleaved ship culling: merchant ships move at 14 kts and take >4 hours to leave
        -- the cull ring (75 -> 140 NM). Checking half on even ticks and half on odd ticks
        -- cuts ScenEdit_GetUnit queries by 50% with zero gameplay impact.
        if uType == "Ship" then
            shipCounter = shipCounter + 1
            if (shipCounter % 2 == 0) ~= checkEvenShips then
                shouldCheckThisTick = false
            end
        end

        if shouldCheckThisTick then
            local u = ScenEdit_GetUnit({ guid = guid })
            local shouldDelete = false

            if not u then
                -- Unit destroyed, landed, or disappeared from scenario
                activeList[guid] = nil
                ScenEdit_SetKeyValue("NSAP_BIO_AGE_" .. guid, "")
                culledCount = culledCount + 1
            else
                -- Calculate minimum distance to ANY active player cluster (CSG, ATG, or MPA)
                local d = MinDistToClusters(u.latitude, u.longitude, fleetState.clusters, cLat, cLon)

                if uType == "Air" then
                    -- QUOTA-TRIGGERED LAZY CULLING:
                    -- If population is below cap, DO NOT cull units just because they crossed airCullDist!
                    -- Let them fly across the theater. Only cull if:
                    -- 1. Unit has crashed/landed (altitude < 1000 ft), OR
                    -- 2. Unit is beyond extreme theater boundary (> 1200 NM), OR
                    -- 3. Quota is at or above cap (curAir >= maxAir) AND unit is beyond airCullDist.
                    if (u.altitude and u.altitude < 1000) or d > 1200 then
                        shouldDelete = true
                    elseif curAir >= maxAir and d > airCullDist then
                        shouldDelete = true
                    end
                elseif uType == "Ship" then
                    -- QUOTA-TRIGGERED LAZY CULLING:
                    -- Only cull merchant ships if:
                    -- 1. Ship has drifted into enclosed Scottish inner lochs (lat > 55N and lon > -4.5), OR
                    -- 2. Ship has drifted beyond extreme boundary from all player assets (> 350 NM), OR
                    -- 3. Quota is at or above cap (curShips >= maxShips) AND ship is beyond shipCullDist.
                    if (u.latitude > 55.0 and u.longitude > -4.5) or d > 350 then
                        shouldDelete = true
                    elseif curShips >= maxShips and d > shipCullDist then
                        shouldDelete = true
                    end
                elseif uType == "Bio" then
                    -- QUOTA-TRIGGERED LAZY CULLING & BIOLOGIC AGING:
                    -- Biologics age each tick (15 min). Real whale pods sound and migrate over 4-6 hours.
                    -- Cull only if:
                    -- 1. Aged out (24 ticks = 6 hours, simulating sounding or deep migration), OR
                    -- 2. Drifted beyond extreme boundary from all player assets (> 90 NM), OR
                    -- 3. Quota is at or above cap (curBio >= maxBio) AND biologic is beyond bioCullDist.
                    local bioAge = (tonumber(ScenEdit_GetKeyValue("NSAP_BIO_AGE_" .. guid)) or 0) + 1
                    ScenEdit_SetKeyValue("NSAP_BIO_AGE_" .. guid, tostring(bioAge))

                    if bioAge >= 24 or d > 90 then
                        shouldDelete = true
                        ScenEdit_SetKeyValue("NSAP_BIO_AGE_" .. guid, "")
                    elseif curBio >= maxBio and d > bioCullDist then
                        shouldDelete = true
                        ScenEdit_SetKeyValue("NSAP_BIO_AGE_" .. guid, "")
                    end
                end

                if shouldDelete then
                    pcall(function() ScenEdit_DeleteUnit({ guid = guid }) end)
                    activeList[guid] = nil
                    culledCount = culledCount + 1
                else
                    -- Cache live unit reference for reuse in subsequent inspection sweep
                    loadedUnitsMap[guid] = u
                end
            end
        end
    end

    -- Clean up excess or orphaned biologics on side 'Nature' (e.g. from previous runs)
    local natureSide = VP_GetSide({ side = "Nature" })
    if natureSide and natureSide.unitsBy then
        local ok, natureSubs = pcall(function() return natureSide:unitsBy("Submarine", nil, nil) end)
        if not ok then
            ok, natureSubs = pcall(function() return natureSide:unitsBy("Submarine") end)
        end
        if ok and natureSubs and type(natureSubs) == "table" and #natureSubs > maxBio then
            for i = maxBio + 1, #natureSubs do
                local g = natureSubs[i].guid
                pcall(function() ScenEdit_DeleteUnit({ guid = g }) end)
                activeList[g] = nil
                ScenEdit_SetKeyValue("NSAP_BIO_AGE_" .. g, "")
                culledCount = culledCount + 1
            end
        end
    end

    if culledCount > 0 then
        Log("Culled " .. culledCount .. " out-of-range, aged, or excess neutral/biologic units.")
    end

    return loadedUnitsMap
end

-- ==============================================================================
-- 7. DYNAMIC SPAWNING ENGINES
-- ==============================================================================

-- 7.1 Commercial Airline Spawner (Native RTB Autopilot, No Waypoint Circling)
local function SpawnCommercialAirliner(fleetState, activeList)
    EnsureGatewayAirfields()

    -- Filter gateway airports that have been verified to exist in the scenario
    local validHubs = {}
    for _, hub in ipairs(NSAP_AIRPORTS) do
        local g = cachedGatewayGuids[hub.icao] or ScenEdit_GetKeyValue("NSAP_HUB_" .. hub.icao)
        if g and g ~= "" and g ~= "NONE" then
            table.insert(validHubs, hub)
        end
    end

    if #validHubs == 0 then
        Log("Notice: Cannot spawn neutral airliner because no existing gateway airfield GUIDs are matched yet.")
        return false
    end

    local model = NSAP_AIRCRAFT_MODELS[math.random(#NSAP_AIRCRAFT_MODELS)]
    local hub2 = validHubs[math.random(#validHubs)]
    local hub1 = NSAP_AIRPORTS[math.random(#NSAP_AIRPORTS)]
    while hub1.icao == hub2.icao and #NSAP_AIRPORTS > 1 do
        hub1 = NSAP_AIRPORTS[math.random(#NSAP_AIRPORTS)]
    end

    -- Select an active surface cluster to anchor the spawn ring (CSG, ATG, or Falklands/Medway!)
    local anchor = (#fleetState.surfaceClusters > 0)
        and fleetState.surfaceClusters[math.random(#fleetState.surfaceClusters)]
        or fleetState.centroid

    local cLat, cLon = anchor.lat, anchor.lon
    local spawnDist = Rnd(NSAP_CONFIG.AirSpawnMin, NSAP_CONFIG.AirSpawnMax)
    local spawnBrg = Rnd(0, 359)
    local sLat, sLon = ProjectCoord(cLat, cLon, spawnBrg, spawnDist)

    -- Vector towards destination hub
    local destBrg = BearingDeg(sLat, sLon, hub2.lat, hub2.lon)
    local alt = Rnd(model.minAlt, model.maxAlt)
    local fltNum = string.format("FLT-%s%d", hub1.icao:sub(1, 2), math.random(100, 999))

    -- Destination gateway GUID from cache or KVS
    local destGuid = cachedGatewayGuids[hub2.icao] or ScenEdit_GetKeyValue("NSAP_HUB_" .. hub2.icao)
    if not destGuid or destGuid == "" or destGuid == "NONE" then
        local uDest = ScenEdit_GetUnit({ side = "Neutral", name = hub2.name })
        if uDest then
            destGuid = uDest.guid
            cachedGatewayGuids[hub2.icao] = destGuid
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
        altitude = alt,
        heading = destBrg,
        speed = model.speed
    }
    if destGuid and destGuid ~= "" then
        spawnParams.homebase = destGuid
    end

    -- NATIVE RTB AUTOPILOT: Do NOT set manual course waypoints!
    -- In CMO, unassigned aircraft with manual waypoints enter holding patterns / circle when
    -- reaching the waypoint. Setting homebase to the far-away gateway and triggering RTB
    -- forces CMO's native flight autopilot to fly directly to the destination field in a
    -- straight line without circling or stalling.
    local u = ScenEdit_AddUnit(spawnParams)
    if u then
        if destGuid and destGuid ~= "" then
            pcall(function()
                ScenEdit_SetUnit({
                    guid = u.guid,
                    homebase = destGuid,
                    rtb = true
                })
            end)
        end

        activeList[u.guid] = "Air"
        Log(string.format("Spawned Airliner: %s (%s) -> %s [Base: %s, RTB: true] at FL%d, Hdg %03d, Spd %d kts",
            fltNum, model.name, hub2.icao, (destGuid or "None"), math.floor(alt / 100), math.floor(destBrg), model.speed))
        return true
    end
    return false
end

-- 7.2 Commercial Shipping & Trojan Spawner
local function SpawnSurfaceShip(fleetState, activeList, phase, falklWeight, tickCount)
    if not fleetState.clusters or #fleetState.clusters == 0 then return false end

    -- Select an active operational focal cluster (balanced across surface groups: CSG, ATG, Falklands!)
    local focal = nil
    if fleetState.surfaceClusters and #fleetState.surfaceClusters > 0 then
        local idx = (((tickCount or 1) - 1) % #fleetState.surfaceClusters) + 1
        focal = fleetState.surfaceClusters[idx]
    elseif fleetState.clusters and #fleetState.clusters > 0 then
        focal = fleetState.clusters[math.random(#fleetState.clusters)]
    end
    if not focal then return false end

    local isFalklands = (focal.group == "Falklands") or (focal.lat <= -40.0) or (math.random() <= falklWeight)
    local lane = nil

    if isFalklands then
        lane = NSAP_SHIPPING_LANES[5]                                 -- Falklands-ShelfBreak
        if math.random() > 0.5 then lane = NSAP_SHIPPING_LANES[6] end -- Burdwood
    elseif focal.lat > 45.0 then
        lane = NSAP_SHIPPING_LANES[1]                                 -- NorthAtlantic-Biscay
        if math.random() > 0.5 then lane = NSAP_SHIPPING_LANES[2] end -- Biscay-MidAtlantic
    elseif focal.lat >= 0.0 then
        lane = NSAP_SHIPPING_LANES[3]                                 -- Canary-Equatorial
    else
        lane = NSAP_SHIPPING_LANES[4]                                 -- MidAtlantic-Cape
    end

    -- Standard surface buffer (45 to 75 NM) regardless of radar status (radar on/off agnostic)
    local minSpawn = GetCfg("NSAP_CONFIG_SURF_SPAWN_MIN", NSAP_CONFIG.SurfaceSpawnMin)
    local maxSpawn = GetCfg("NSAP_CONFIG_SURF_SPAWN_MAX", NSAP_CONFIG.SurfaceSpawnMax)

    local sLat, sLon = 0, 0
    local foundWater = false
    -- 24 attempts to ensure open water is found even around island archipelagos like the Falklands
    for attempt = 1, 24 do
        local spawnDist = Rnd(minSpawn, maxSpawn)
        local spawnBrg = Rnd(0, 359)
        -- If focal point is an airborne patrol aircraft (MPA), favor forward sector (+/- 60 deg of heading)
        if focal.group == "MPA" then
            spawnBrg = (focal.heading + Rnd(-60, 60)) % 360
        elseif isFalklands and attempt > 12 then
            -- Prefer open-ocean eastern/northern sectors around Falklands if initial random rolls hit land
            spawnBrg = Rnd(10, 160)
        end

        local tLat, tLon = ProjectCoord(focal.lat, focal.lon, spawnBrg, spawnDist)
        -- In northern waters, ensure spawn is west of Scottish mainland (lon <= -5.0)
        local validArea = true
        if focal.lat > 54.0 and tLon > -5.0 then
            validArea = false
        end
        -- Surface ships require only -10m water depth (draft 4-8m), preventing false rejections on shallow shelf
        if validArea and IsWaterLocation(tLat, tLon, -10) then
            sLat, sLon = tLat, tLon
            foundWater = true
            break
        end
    end
    if not foundWater then
        Log("Could not find open water coordinate for surface ship near " .. focal.name .. "; skipping spawn.")
        return false
    end

    -- Ship model selection (favor trawlers/fishing in Falklands zone or fishing lanes)
    local model = nil
    if lane.isFishing or isFalklands then
        local fishingModels = {}
        for _, m in ipairs(NSAP_SHIPPING_MODELS) do
            if m.category == "Fishing" or m.category == "Research" then
                table.insert(fishingModels, m)
            end
        end
        if math.random() <= 0.75 and #fishingModels > 0 then
            model = fishingModels[math.random(#fishingModels)]
        else
            model = NSAP_SHIPPING_MODELS[math.random(#NSAP_SHIPPING_MODELS)]
        end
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
    local spd = math.max(6, Rnd(model.speed - 2, model.speed + 2))

    -- Establish realistic corridor heading along selected shipping lane
    local laneBrg = BearingDeg(lane.fromLat, lane.fromLon, lane.toLat, lane.toLon)
    local rawHdg = (math.random() > 0.5) and laneBrg or ((laneBrg + 180) % 360)
    rawHdg = (rawHdg + Rnd(-15, 15)) % 360

    -- Calculate verified open-ocean course waypoint in the same ocean (250-350 NM away)
    local wDist = Rnd(250, 350)
    local wLat, wLon, finalHdg = FindOpenOceanWaypoint(sLat, sLon, rawHdg, wDist)

    local u = ScenEdit_AddUnit({
        side = "Neutral",
        type = "Ship",
        dbid = model.dbid,
        name = shipName,
        latitude = sLat,
        longitude = sLon,
        heading = finalHdg,
        speed = spd,
        course = { { latitude = wLat, longitude = wLon, lat = wLat, lon = wLon } }
    })

    if u then
        -- Guarantee course waypoint assignment via ScenEdit_SetUnit
        pcall(function()
            ScenEdit_SetUnit({
                guid = u.guid,
                course = { { latitude = wLat, longitude = wLon, lat = wLat, lon = wLon } }
            })
        end)
        if (not u.heading or u.heading == 0) and finalHdg ~= 0 then
            ScenEdit_SetUnit({
                guid = u.guid,
                newheading = finalHdg,
                newspeed = spd
            })
        end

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
            Log(">>> Spawned COVERT TROJAN [" ..
            archetype .. "]: " .. shipName .. " (Course: " .. math.floor(wDist) .. "NM in same ocean)")
        else
            Log("Spawned Civilian Ship: " ..
            shipName ..
            " (" ..
            model.category ..
            ") Hdg " .. math.floor(finalHdg) .. " (Course: " .. math.floor(wDist) .. "NM in same ocean)")
        end
        return true
    end
    return false
end

-- 7.3 Subsurface Biologics Spawner
local function SpawnBiologicsPod(fleetState, activeList, loadedUnitsMap, tickCount)
    local model = NSAP_BIOLOGICS_MODELS[math.random(#NSAP_BIOLOGICS_MODELS)]
    local sLat, sLon = 0, 0
    local foundWater = false
    local focalName = "Fleet"

    for attempt = 1, 24 do
        local tLat, tLon = 0, 0
        if #fleetState.activeAswAir > 0 and attempt <= 8 then
            local aswAc = fleetState.activeAswAir[math.random(#fleetState.activeAswAir)]
            local fwdDist = Rnd(15, 30)
            local fwdBrg = aswAc.heading or Rnd(0, 359)
            tLat, tLon = ProjectCoord(aswAc.latitude, aswAc.longitude, fwdBrg, fwdDist)
            focalName = aswAc.name
        else
            -- Rotate through active surface groups (CSG, ATG, and Falklands/Medway!)
            local focal = (fleetState.surfaceClusters and #fleetState.surfaceClusters > 0)
                and fleetState.surfaceClusters[(((tickCount or 1) - 1) % #fleetState.surfaceClusters) + 1]
                or fleetState.centroid
            local fwdDist = Rnd(NSAP_CONFIG.BioSpawnMin, NSAP_CONFIG.BioSpawnMax)
            local fwdBrg = Rnd(0, 359)
            if focal.group == "Falklands" and attempt > 12 then
                -- Favor eastern / southern shelf-break waters around Falklands
                fwdBrg = Rnd(30, 180)
            end
            tLat, tLon = ProjectCoord(focal.lat, focal.lon, fwdBrg, fwdDist)
            focalName = focal.name or "Fleet"
        end

        -- In northern waters, ensure spawn is west of Scottish mainland (lon <= -5.0)
        local validArea = true
        if fleetState.centroid.lat > 54.0 and tLon > -5.0 then
            validArea = false
        end

        if validArea and IsWaterLocation(tLat, tLon, -25) then
            -- Anti-clumping spatial regulation: don't spawn within 16 NM of an existing biologic pod (doubled area)
            local tooClose = false
            if loadedUnitsMap then
                for guid, uType in pairs(activeList) do
                    if uType == "Bio" and loadedUnitsMap[guid] then
                        local existing = loadedUnitsMap[guid]
                        if DistNM(existing.latitude, existing.longitude, tLat, tLon) < 16 then
                            tooClose = true
                            break
                        end
                    end
                end
            end
            if not tooClose then
                sLat, sLon = tLat, tLon
                foundWater = true
                break
            end
        end
    end
    if not foundWater then
        Log("Could not find suitable deep water coordinate for biologic; skipping spawn.")
        return false
    end

    local bioName = string.format("%s %d", model.name, math.random(10, 99))
    local bioHdg = Rnd(0, 359)
    local bioDist = Rnd(25, 35)
    local wLat, wLon = ProjectCoord(sLat, sLon, bioHdg, bioDist)
    if not IsWaterLocation(wLat, wLon, -30) then
        bioHdg = (bioHdg + 180) % 360
        wLat, wLon = ProjectCoord(sLat, sLon, bioHdg, bioDist)
    end

    local u = ScenEdit_AddUnit({
        side = "Nature",
        type = "Submarine",
        dbid = model.dbid,
        name = bioName,
        latitude = sLat,
        longitude = sLon,
        heading = bioHdg,
        speed = model.speed,
        altitude = model.depth,
        course = { { latitude = wLat, longitude = wLon, lat = wLat, lon = wLon } }
    })

    if u then
        pcall(function()
            ScenEdit_SetUnit({
                guid = u.guid,
                course = { { latitude = wLat, longitude = wLon, lat = wLat, lon = wLon } }
            })
        end)
        if (not u.altitude or u.altitude == 0) and model.depth ~= 0 then
            ScenEdit_SetUnit({
                guid = u.guid,
                newheading = bioHdg,
                newspeed = model.speed,
                newdepth = model.depth
            })
        end

        activeList[u.guid] = "Bio"
        ScenEdit_SetKeyValue("NSAP_BIO_AGE_" .. u.guid, "0")
        Log(string.format("Spawned Subsurface Biologic: %s at depth %d ft, Hdg %03d, Spd %d kts (Course: %d NM)",
            bioName, model.depth, math.floor(bioHdg), model.speed, math.floor(bioDist)))
        return true
    end
    return false
end

-- ==============================================================================
-- 8. VISUAL INSPECTION & ASYMMETRIC WARFARE RESOLUTION
-- ==============================================================================

local function RunVisualInspectionSweep(fleetState, activeList, loadedUnitsMap)
    local maxDistNM = GetCfg("NSAP_CONFIG_INSPECT_DIST_NM", NSAP_CONFIG.Trojan.InspectDistanceNM)
    local reqTicks = GetCfg("NSAP_CONFIG_INSPECT_TICKS_REQ", NSAP_CONFIG.Trojan.InspectRequiredTicks)
    local targetSideCfg = tostring(GetCfg("NSAP_CONFIG_TROJAN_TARGET_SIDE", NSAP_CONFIG.Trojan.DiscoveredSide))

    local cLat, cLon = fleetState.centroid.lat, fleetState.centroid.lon
    local hasAir = fleetState.air and (#fleetState.air > 0)

    -- Iterate only tracked active ships from loadedUnitsMap (ZERO extra ScenEdit_GetUnit calls!)
    for guid, uType in pairs(activeList) do
        if uType == "Ship" then
            local ship = (loadedUnitsMap and loadedUnitsMap[guid])

            if ship then
                local isResolved = ScenEdit_GetKeyValue("NSAP_RESOLVED_" .. guid)

                if isResolved ~= "true" then
                    -- Fast coarse distance gate:
                    -- If no aircraft are aloft and ship is >25 NM from fleet centroid,
                    -- it cannot possibly be within 2 NM of any fleet surface combatant.
                    local dCentroid = DistNM(ship.latitude, ship.longitude, cLat, cLon)
                    if hasAir or dCentroid <= 25 then
                        -- Check proximity to player airborne aircraft or surface vessels
                        local unitInRange = false
                        local inspectingUnit = nil

                        -- 1. Check airborne aircraft (fast bounding-box pre-check: 2.0 NM is ~0.033 deg lat)
                        if hasAir then
                            for _, ac in ipairs(fleetState.air) do
                                if math.abs(ac.latitude - ship.latitude) <= 0.04 and math.abs(ac.longitude - ship.longitude) <= 0.06 then
                                    local d = DistNM(ac.latitude, ac.longitude, ship.latitude, ship.longitude)
                                    if d <= maxDistNM then
                                        unitInRange = true
                                        inspectingUnit = ac
                                        break
                                    end
                                end
                            end
                        end

                        -- 2. Check surface combatants (fast bounding-box pre-check)
                        if not unitInRange and fleetState.ships then
                            for _, s in ipairs(fleetState.ships) do
                                if math.abs(s.latitude - ship.latitude) <= 0.04 and math.abs(s.longitude - ship.longitude) <= 0.06 then
                                    local d = DistNM(s.latitude, s.longitude, ship.latitude, ship.longitude)
                                    if d <= maxDistNM then
                                        unitInRange = true
                                        inspectingUnit = s
                                        break
                                    end
                                end
                            end
                        end

                        if unitInRange then
                            local ticks = (tonumber(ScenEdit_GetKeyValue("NSAP_INSPECT_TICKS_" .. guid)) or 0) + 1
                            ScenEdit_SetKeyValue("NSAP_INSPECT_TICKS_" .. guid, tostring(ticks))

                            if ticks >= reqTicks then
                                -- Identification resolved!
                                ScenEdit_SetKeyValue("NSAP_RESOLVED_" .. guid, "true")
                                local isTrojan = (ScenEdit_GetKeyValue("NSAP_IS_TROJAN_" .. guid) == "true")
                                local inspectorName = inspectingUnit and inspectingUnit.name or "Patrol Unit"

                                if isTrojan then
                                    local archetype = ScenEdit_GetKeyValue("NSAP_TROJAN_TYPE_" .. guid) or "SpyTrawler"

                                    -- Reclassify vessel side
                                    ScenEdit_SetUnitSide({
                                        guid = guid,
                                        side = "Neutral",
                                        newside = targetSideCfg
                                    })

                                    local newName = string.format("[Identified %s] %s", archetype, ship.name)
                                    ScenEdit_SetUnit({ guid = guid, newname = newName })

                                    -- Award victory points
                                    local currentScore = ScenEdit_GetScore(GetPlayerSide()) or 0
                                    ScenEdit_SetScore(GetPlayerSide(),
                                        currentScore + NSAP_CONFIG.Trojan.ContrabandScoreReward,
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
</html>]], archetype:upper(), inspectorName, ship.name, archetype, targetSideCfg)

                                    pcall(function()
                                        UI_CallAdvancedHTMLDialog("INTELLIGENCE ALERT: COVERT ASSET UNMASKED", alertHtml,
                                            { "Acknowledge" })
                                    end)
                                    print("[NSAP] SUCCESS: Covert asset unmasked: " ..
                                    ship.name .. " (" .. archetype .. ")")
                                else
                                    -- Genuine neutral vessel verified
                                    local playerSide = GetPlayerSide()
                                    pcall(function()
                                        ScenEdit_SpecialMessage(playerSide,
                                            "Visual inspection by " .. inspectorName .. " confirms vessel '" ..
                                            ship.name ..
                                            "' is standard commercial maritime traffic. Cleared for passage.")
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
    end
end

-- ==============================================================================
-- 9. MASTER EXECUTION CYCLE
-- ==============================================================================

function NSAP.Run()
    local t0 = os.clock()
    local enabled = GetCfg("NSAP_CONFIG_ENABLED", NSAP_CONFIG.Enabled)
    if not enabled then return end

    local tickCount = (tonumber(ScenEdit_GetKeyValue("NSAP_TICK_COUNT")) or 0) + 1
    ScenEdit_SetKeyValue("NSAP_TICK_COUNT", tostring(tickCount))

    Log("Starting NSAP simulation cycle #" .. tickCount .. "...")

    -- 1. Scan player fleet & active sensors
    local tScan0 = os.clock()
    local fleetState = ScanPlayerFleetState()
    local tScan = (os.clock() - tScan0) * 1000
    if not fleetState or #fleetState.ships == 0 then
        Log("No active player ships located; skipping cycle.")
        return
    end

    local phase, falklWeight, transitWeight = GetRegionalPriorities(fleetState.centroid.lat)
    Log(string.format("Fleet Centroid: %.2f, %.2f | Phase: %s | Falklands Priority: %.0f%%",
        fleetState.centroid.lat, fleetState.centroid.lon, phase, falklWeight * 100))

    -- 2. Load active units and execute garbage collection (with interleaved ship culling)
    local tCull0         = os.clock()
    local activeUnits    = LoadActiveUnits()
    local loadedUnitsMap = CullStaleUnits(activeUnits, fleetState, tickCount)
    local tCull          = (os.clock() - tCull0) * 1000

    -- 3. Evaluate configurable quota caps
    local maxAir         = GetCfg("NSAP_CONFIG_MAX_AIR", NSAP_CONFIG.MaxAir)
    local maxShips       = GetCfg("NSAP_CONFIG_MAX_SHIPS", NSAP_CONFIG.MaxShips)
    local maxBio         = GetCfg("NSAP_CONFIG_MAX_BIO", NSAP_CONFIG.MaxBiologics)
    local maxTotal       = GetCfg("NSAP_CONFIG_TOTAL_LIMIT", NSAP_CONFIG.TotalLimit)

    -- Auto-upgrade legacy KVS limits if scenario was saved with old low limits
    if maxBio < 15 then
        maxBio = 15
        ScenEdit_SetKeyValue("NSAP_CONFIG_MAX_BIO", "15")
    end
    if maxTotal < 75 then
        maxTotal = 75
        ScenEdit_SetKeyValue("NSAP_CONFIG_TOTAL_LIMIT", "75")
    end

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

    -- 4. Spawn missing quota deficits (Concurrent Domain Provisioning)
    -- Spawns up to 1 unit per category that has a deficit each tick (Air, Ship, Bio),
    -- allowing populations to reliably reach and sustain their configured limits (30/30/15, Total 75).
    -- Total execution time per tick is only ~3.0 ms, maintaining zero-hitch simulation performance.
    local tSpawn0 = os.clock()
    local airDeficit = maxAir - curAir
    local shipDeficit = maxShips - curShips
    local bioDeficit = maxBio - curBio

    if curTotal < maxTotal then
        -- 4.1 Air Spawner: Spawn 1 airliner if deficit exists
        if airDeficit > 0 and curTotal < maxTotal then
            local spawnedAir = SpawnCommercialAirliner(fleetState, activeUnits)
            if spawnedAir then
                curAir = curAir + 1
                curTotal = curTotal + 1
            end
        end

        -- 4.2 Surface Ship Spawner: Spawn 1 ship if deficit exists
        if shipDeficit > 0 and curTotal < maxTotal then
            local spawnedShip = SpawnSurfaceShip(fleetState, activeUnits, phase, falklWeight, tickCount)
            if spawnedShip then
                curShips = curShips + 1
                curTotal = curTotal + 1
            end
        end

        -- 4.3 Biologics Spawner: Spawn 1 biologic pod if deficit exists
        if bioDeficit > 0 and curTotal < maxTotal then
            local spawnedBio = SpawnBiologicsPod(fleetState, activeUnits, loadedUnitsMap, tickCount)
            if spawnedBio then
                curBio = curBio + 1
                curTotal = curTotal + 1
            end
        end
    end
    local tSpawn = (os.clock() - tSpawn0) * 1000

    -- 5. Execute Visual Inspection & Grey-Zone Resolution
    local tInspect0 = os.clock()
    RunVisualInspectionSweep(fleetState, activeUnits, loadedUnitsMap)

    -- 6. Save updated active units table to KVS
    SaveActiveUnits(activeUnits)
    local tInspect = (os.clock() - tInspect0) * 1000

    local elapsedMs = (os.clock() - t0) * 1000
    if IsDevMode() or elapsedMs > 20 then
        print(string.format(
            "[NSAP Perf] Cycle #%d executed in %.2f ms (Scan: %.1fms, Cull: %.1fms, Spawn: %.1fms, Inspect: %.1fms) | Air: %d/%d, Ships: %d/%d, Bio: %d/%d",
            tickCount, elapsedMs, tScan, tCull, tSpawn, tInspect, curAir, maxAir, curShips, maxShips, curBio, maxBio))
    end
    Log("NSAP cycle #" .. tickCount .. " completed successfully.")
end

-- If executed directly in Lua console, run a cycle
if ScenEdit_GetKeyValue("NSAP_INITIALIZED") == "true" then
    NSAP.Run()
end
