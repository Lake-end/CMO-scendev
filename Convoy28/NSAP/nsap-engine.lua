-- ==============================================================================
-- CONVOY 2028: NEUTRAL SEA & AIR PROVISIONER (NSAP)
-- SCRIPT 2: CONSOLIDATED MASTER ENGINE v2
-- ==============================================================================
-- USAGE AND BORROWING:
-- If you utilize this engine or its core functions in your own public scenario,
-- I would highly appreciate a small credit to the original author and scenario
-- in your scenario description. Thank you and enjoy the game!
-- ==============================================================================
-- Single-file, self-contained dynamic simulation engine that provisions and
-- recycles commercial air traffic, international shipping, marine biologics,
-- and covert asymmetric "Trojan" assets across the Convoy 2028 theater
-- (Halifax -> North Atlantic -> English Channel / North Sea -> Bremerhaven,
-- plus GIUK / Norwegian Sea approaches).
--
-- Features:
-- 1. Dual-Ring Spawning & Despawning: Spawns outside radar/sonar detection horizons
--    with realistic inbound/corridor vectors; culls units out of tactical range.
-- 2. Zero-DB-Scan Gateway Discovery: Scans side 'Neutral' facilities once via
--    unitsBy("Facility", nil, nil) and caches GUIDs in RAM + KVS.
-- 3. Northern Theater Lanes & 4-Point Water Leg Validation: Covers Western Atlantic,
--    Mid-Atlantic, English Channel, North Sea, and Norwegian Sea without navmesh lag.
-- 4. Bathymetry-Clamped Subsurface Biologics: Clamps whale/pod depth to local seabed
--    elevation in shallower shelf waters and tracks TTL age inline in KVS.
-- 5. Tiered Trojan Escalation: Supports UNKNOWN1 (Neutral), UNKNOWN2 (Unfriendly),
--    UNKNOWN3 (Hostile), and Russia via visual inspection or NSAP.EscalateTrojan().
-- 6. High-Latitude Safe Inspection Sweep: Cosine-safe lon pre-filter for 40N-72N,
--    multi-cluster coarse gate, and in-memory resolved/metadata caches.
-- 7. Per-GUID DBID/Classname Aircraft Role Cache & Submarine Clustering:
--    Classifies NATO & transferred NATO-NPC aircraft once per GUID by DBID/classname
--    (immune to callsigns) and skips parked tactical/tanker jets in 0.00ms.
-- ==============================================================================

NSAP = {}

-- ==============================================================================
-- 1. CONFIGURATION & RUNTIME OVERRIDE ARCHITECTURE
-- ==============================================================================

local NSAP_CONFIG = {
    -- Master Switch & Execution Timing
    Enabled          = true,
    TickInterval     = 900, -- 15 simulation minutes (900s)

    -- Default Population Caps & Spawn Throttling (100% Configurable via KVS)
    MaxAir           = 30,
    MaxShips         = 30,
    MaxBiologics     = 15,
    TotalLimit       = 75,
    MaxSpawnsPerTick = 3, -- Up to 3 (1 Air + 1 Ship + 1 Bio); set 1 in KVS for ultra-lean mode

    -- Sensor Detection Horizons (NM)
    AirDetectRange   = 220,
    AirSpawnMin      = 240,
    AirSpawnMax      = 320,
    AirCullRange     = 800,

    SurfaceDetectStd = 40,
    SurfaceSpawnMin  = 45,
    SurfaceSpawnMax  = 75,
    SurfaceCullRange = 180,

    BioDetectRange   = 20,
    BioSpawnMin      = 25,
    BioSpawnMax      = 45,
    BioCullRange     = 70,

    -- Trojan & Asymmetric Escalation Settings
    Trojan           = {
        Enabled               = true,
        BaseProbability       = 0.05, -- Open Mid-Atlantic
        CoastalProbability    = 0.08, -- Western Atlantic / North Sea
        ChokepointProbability = 0.12, -- English Channel / GIUK / Norwegian Sea
        InitialSide           = "Neutral",
        NeutralTrojanSide     = "UNKNOWN1",
        UnfriendlySide        = "UNKNOWN2",
        HostileSide           = "UNKNOWN3",
        AdversarySide         = "Russia",
        AutoEscalate          = false,
        InspectDistanceNM     = 2.0,
        InspectRequiredTicks  = 1,
        ContrabandScoreReward = 5,
        RoeViolationPenalty   = 35
    }
}

-- Exact DBID role lookup covering NATO and transferable NATO-NPC aircraft classes.
-- Units are classified ONCE per GUID (immune to callsign naming) and cached in RAM.
local NSAP_AIRCRAFT_DBID_ROLES = {
    -- MPA_ASW: Long-range maritime patrol + airborne ASW
    [6779] = "MPA_ASW", -- P-8A Poseidon (Canada)
    [4709] = "MPA_ASW", -- P-8A Poseidon (Norway)
    [5097] = "MPA_ASW", -- P-8A Poseidon (Germany)
    [4940] = "MPA_ASW", -- Poseidon MRA.1 [P-8A] (UK)
    [4249] = "MPA_ASW", -- BR.1150 Atlantique 2
    [4834] = "MPA_ASW", -- P-3C Orion CUP+

    -- MPA: Long-range AEW & maritime ISR MALE UAVs
    [1626] = "MPA", -- E-3A Sentry
    [4941] = "MPA", -- E-7A Wedgetail [AEW Mk1]
    [4110] = "MPA", -- Merlin ASaC.5 [Crowsnest]
    [5897] = "MPA", -- MQ-9B Guardian UAV
    [5211] = "MPA", -- European MALE RPAS

    -- ASW: Shipboard ASW helicopters
    [2779] = "ASW", -- CH-148 Cyclone [H-92]
    [3336] = "ASW", -- Merlin HM.2
    [7294] = "ASW", -- NH90 NFH [SH-90A]
    [656]  = "ASW", -- NH90 NFH
    [4229] = "ASW", -- NH90 NFH [Caiman Marine]
    [652]  = "ASW", -- NH90 NFH [Caiman Marine]
    [5641] = "ASW", -- NH90 NFH [Sea Tiger]
    [509]  = "ASW", -- Lynx Mk95
    [6682] = "ASW", -- MH-60R Seahawk
    [6994] = "ASW", -- MH-60R Seahawk
    [6478] = "ASW", -- MH-60R Seahawk
    [6786] = "ASW", -- Wildcat HMA.2 [AW.159]

    -- RECON: Shipboard recon UAVs & naval utility/SAR helicopters (visual Trojan inspection)
    [3445] = "RECON", -- Camcopter S-100 UAV
    [6688] = "RECON", -- Camcopter S-100 [Peregrine] UAV
    [5817] = "RECON", -- Camcopter S-100 UAV
    [7379] = "RECON", -- Camcopter S-100 UAV
    [5392] = "RECON", -- ScanEagle UAV
    [7047] = "RECON", -- ScanEagle UAV
    [3349] = "RECON", -- ScanEagle UAV
    [4818] = "RECON", -- ScanEagle UAV
    [5978] = "RECON", -- Skeldar V-200 UAV [Sea Falcon]
    [5563] = "RECON", -- VSR700
    [5540] = "RECON", -- H160M Guepard
    [1884] = "RECON", -- SA.365F1 Dauphin 2
    [654]  = "RECON", -- NH90 NTH [Sea Lion]

    -- IGNORE: Land/carrier tactical fighters, aerial tankers, heavy transports, attack helos
    [5181] = "IGNORE", -- Airbus A.330-200 MRTT [CC-330 Husky]
    [4708] = "IGNORE", -- Airbus A.330-200 MRTT [MFF]
    [3859] = "IGNORE", -- C-17A Globemaster III [CC-177]
    [359]  = "IGNORE", -- EC.665 Tigre HAD
    [5213] = "IGNORE", -- Eurofighter Typhoon [EF2000]
    [7090] = "IGNORE", -- Typhoon FGR.4
    [4222] = "IGNORE", -- F-35A Lightning II
    [6968] = "IGNORE", -- F-35B Lightning II
    [5657] = "IGNORE"  -- F/A-18A Hornet [CF-188A]
}

-- Fallback keyword filters (used only if an aircraft DBID is not in NSAP_AIRCRAFT_DBID_ROLES).
-- Run query-nato-units.lua v2 in the CMO Lua Console to verify any newly added aircraft DBIDs.
local NSAP_MPA_KEYWORDS = {
    "poseidon", "p-8", "aurora", "cp-140", "atlantique", "atl2", "orion", "p-3",
    "wedgetail", "e-7", "sentry", "e-3", "globaleye", "triton", "mq-4",
    "reaper", "mq-9", "guardian", "protector", "male rpas", "crowsnest", "asac.5",
    "king air", "dash 8", "c-295", "cn-235"
}

local NSAP_ASW_KEYWORDS = {
    "cyclone", "ch-148", "seahawk", "mh-60", "sh-60", "nh90 nfh", "sh-90",
    "sea tiger", "merlin hm", "aw101", "aw-101", "lynx", "wildcat", "sea king",
    "caiman", "asw"
}

local NSAP_RECON_KEYWORDS = {
    "camcopter", "s-100", "peregrine", "scaneagle", "skeldar", "sea falcon",
    "vsr700", "guepard", "h160", "dauphin", "sea lion", "nh90 nth", "uav", "rpas"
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
    local dev = ScenEdit_GetKeyValue("CONVOY28_DEV_MODE")
    if dev == "" or dev == nil then
        dev = ScenEdit_GetKeyValue("NSAP_DEV_MODE")
    end
    return (dev == "true" or dev == "TRUE")
end

local function Log(msg)
    if IsDevMode() then
        print("[NSAP] " .. msg)
    end
end

local function MatchesAnyKeyword(strLower, keywords)
    for _, kw in ipairs(keywords) do
        if strLower:find(kw, 1, true) then
            return true
        end
    end
    return false
end

-- Classifies a player aircraft into MPA_ASW, MPA, ASW, RECON, or IGNORE.
-- Uses exact DBID lookup first (immune to callsigns), then classname+name keyword fallback.
local function ClassifyAircraftRole(u)
    if not u then return "IGNORE" end
    local dbid = tonumber(u.dbid)
    if dbid and NSAP_AIRCRAFT_DBID_ROLES[dbid] then
        return NSAP_AIRCRAFT_DBID_ROLES[dbid]
    end

    local text = ((u.classname or "") .. " " .. (u.name or "")):lower()
    local isMpa = MatchesAnyKeyword(text, NSAP_MPA_KEYWORDS)
    local isAsw = MatchesAnyKeyword(text, NSAP_ASW_KEYWORDS)
    local isRecon = MatchesAnyKeyword(text, NSAP_RECON_KEYWORDS)

    local isSubHunterMpa = text:find("poseidon", 1, true) or text:find("p-8", 1, true) or
        text:find("atlantique", 1, true) or text:find("atl2", 1, true) or
        text:find("orion", 1, true) or text:find("p-3", 1, true) or
        text:find("aurora", 1, true) or text:find("cp-140", 1, true)

    if (isMpa and isAsw) or isSubHunterMpa then
        return "MPA_ASW"
    elseif isMpa then
        return "MPA"
    elseif isAsw then
        return "ASW"
    elseif isRecon then
        return "RECON"
    end
    return "IGNORE"
end

-- ==============================================================================
-- 2. STATIC ASSET & CORRIDOR CATALOGS
-- ==============================================================================

local NSAP_AIRPORTS = {
    -- North America & North Atlantic Gateways (region = "North")
    { icao = "CYHZ", name = "Halifax Stanfield Intl Airport",         keyword = "Halifax",    region = "North", lat = 44.8808,  lon = -63.5086 },
    { icao = "CYYT", name = "St. John's Intl Airport",                keyword = "John",       region = "North", lat = 47.6186,  lon = -52.7519 },
    { icao = "KBOS", name = "Boston Logan Intl Airport",              keyword = "Logan",      region = "North", lat = 42.3656,  lon = -71.0096 },
    { icao = "KJFK", name = "New York JFK Intl Airport",              keyword = "JFK",        region = "North", lat = 40.6413,  lon = -73.7781 },
    { icao = "CYYZ", name = "Toronto Pearson Intl Airport",           keyword = "Pearson",    region = "North", lat = 43.6777,  lon = -79.6248 },
    { icao = "BIKF", name = "Keflavik Intl Airport",                  keyword = "Keflavik",   region = "North", lat = 63.9850,  lon = -22.6056 },
    { icao = "EINN", name = "Shannon Airport",                        keyword = "Shannon",    region = "North", lat = 52.7020,  lon = -8.9248 },
    { icao = "LPPD", name = "Ponta Delgada Airport",                  keyword = "Delgada",    region = "North", lat = 37.7412,  lon = -25.6979 },
    { icao = "EGLL", name = "London Heathrow Airport",                keyword = "Heathrow",   region = "North", lat = 51.4700,  lon = -0.4543 },
    { icao = "LFPG", name = "Paris Charles de Gaulle Airport",        keyword = "Gaulle",     region = "North", lat = 49.0097,  lon = 2.5479 },
    { icao = "EHAM", name = "Amsterdam Schiphol Airport",             keyword = "Schiphol",   region = "North", lat = 52.3105,  lon = 4.7683 },
    { icao = "EDDH", name = "Hamburg Airport",                        keyword = "Hamburg",    region = "North", lat = 53.6304,  lon = 9.9882 },
    { icao = "EDDF", name = "Frankfurt Airport",                      keyword = "Frankfurt",  region = "North", lat = 50.0379,  lon = 8.5622 },
    { icao = "ENGM", name = "Oslo Gardermoen Airport",                keyword = "Gardermoen", region = "North", lat = 60.1939,  lon = 11.1004 },
    { icao = "ENBR", name = "Bergen Flesland Airport",                keyword = "Bergen",     region = "North", lat = 60.2934,  lon = 5.2181 },
    { icao = "ENTC", name = "Tromso Langnes Airport",                 keyword = "Tromso",     region = "North", lat = 69.6833,  lon = 18.9189 },

    -- Southern Europe, West Africa & South America Gateways (region = "South", long-haul variety)
    { icao = "LEMD", name = "Madrid-Barajas Airport",                 keyword = "Barajas",    region = "South", lat = 40.4983,  lon = -3.5676 },
    { icao = "LPPT", name = "Lisbon Humberto Delgado Airport",        keyword = "Delgado",    region = "South", lat = 38.7742,  lon = -9.1342 },
    { icao = "GOOY", name = "Dakar Blaise Diagne Airport",            keyword = "Diagne",     region = "South", lat = 14.6711,  lon = -17.0733 },
    { icao = "GVAC", name = "Sal Amilcar Cabral Airport",             keyword = "Cabral",     region = "South", lat = 16.7414,  lon = -22.9494 },
    { icao = "SBRF", name = "Recife Guararapes Airport",              keyword = "Guararapes", region = "South", lat = -8.1264,  lon = -34.9228 },
    { icao = "SBGL", name = "Rio de Janeiro Galeao Airport",          keyword = "Galeao",     region = "South", lat = -22.8089, lon = -43.2500 },
    { icao = "SAEZ", name = "Buenos Aires Ezeiza Airport",            keyword = "Ezeiza",     region = "South", lat = -34.8222, lon = -58.5358 },
    { icao = "SUMU", name = "Montevideo Carrasco Airport",            keyword = "Carrasco",   region = "South", lat = -34.8384, lon = -56.0308 },
    { icao = "SCEL", name = "Santiago Arturo Merino Benitez Airport", keyword = "Benitez",    region = "South", lat = -33.3928, lon = -70.7856 }
}

local NSAP_AIRCRAFT_MODELS = {
    { dbid = 2548, loadoutid = 9954,  name = "Airbus A.320-200", category = "Airliner", minAlt = 30000, maxAlt = 38000, speed = 450 },
    { dbid = 3970, loadoutid = 19902, name = "Boeing 737-800",   category = "Airliner", minAlt = 31000, maxAlt = 39000, speed = 455 },
    { dbid = 2428, loadoutid = 9926,  name = "Airbus A.330-200", category = "LongHaul", minAlt = 34000, maxAlt = 41000, speed = 475 },
    { dbid = 3981, loadoutid = 19933, name = "Boeing 777-300ER", category = "LongHaul", minAlt = 33000, maxAlt = 41000, speed = 485 },
    { dbid = 5499, loadoutid = 30083, name = "ATR-72-600",       category = "Regional", minAlt = 16000, maxAlt = 22000, speed = 270 }
}

local NSAP_SHIPPING_MODELS = {
    -- Container Carriers
    { dbid = 774,  name = "Commercial Small Feeder Container [100 TEU]",  speed = 14, category = "Cargo" },
    { dbid = 775,  name = "Commercial Feeder Container [1600 TEU]",       speed = 16, category = "Cargo" },
    { dbid = 2027, name = "Commercial Feedermax Container [3000 TEU]",    speed = 17, category = "Cargo" },
    { dbid = 2028, name = "Commercial Panamax Container [4500 TEU]",      speed = 19, category = "Cargo" },
    { dbid = 2029, name = "Commercial New Panamax Container [13500 TEU]", speed = 21, category = "Cargo" },

    -- Dry Bulk Carriers
    { dbid = 773,  name = "Commercial Handysize Bulker [35k DWT]",        speed = 13, category = "Bulker" },
    { dbid = 2023, name = "Commercial Handymax Bulker [45k DWT]",         speed = 14, category = "Bulker" },
    { dbid = 2774, name = "Commercial Panamax Bulker [75k DWT]",          speed = 14, category = "Bulker" },
    { dbid = 2775, name = "Commercial Capesize Bulker [150k DWT]",        speed = 13, category = "Bulker" },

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

    -- Research, Offshore & Commercial Supply
    { dbid = 3736, name = "RRS Sir David Attenborough (Polar Research)",  speed = 13, category = "Research" },
    { dbid = 1002, name = "Commercial Supply Vessel [2900t DWT]",         speed = 12, category = "Research" },
    { dbid = 1317, name = "Commercial Supply Vessel [6000t DWT]",         speed = 13, category = "Research" }
}

local NSAP_BIOLOGICS_MODELS = {
    { dbid = 92,  name = "Biologic Baleen Whale",       depth = -120, speed = 4 },
    { dbid = 355, name = "Biologic Carnivorous Whale",  depth = -250, speed = 4 },
    { dbid = 354, name = "Biologic Fish School",        depth = -60,  speed = 2 },
    { dbid = 687, name = "Biologic Shrimp Swarm (Med)", depth = -150, speed = 1 },
    { dbid = 688, name = "Biologic Shrimp Swarm (Lrg)", depth = -180, speed = 1 },
    { dbid = 93,  name = "False Contact (Small)",       depth = -80,  speed = 2 },
    { dbid = 94,  name = "False Contact (Medium)",      depth = -120, speed = 2 }
}

-- Northern Theater Shipping Corridors (North Atlantic, English Channel, North Sea, Norwegian Sea)
local NSAP_SHIPPING_LANES = {
    { name = "Halifax-GrandBanks",        zone = "WesternAtlantic", fromLat = 44.2, fromLon = -63.0, toLat = 45.5, toLon = -49.0, speed = 15 },
    { name = "GrandBanks-Fishing",        zone = "WesternAtlantic", fromLat = 43.5, fromLon = -52.5, toLat = 47.5, toLon = -47.0, speed = 9,  isFishing = true },
    { name = "NAT-Main-West",             zone = "MidAtlantic",     fromLat = 45.5, fromLon = -49.0, toLat = 49.5, toLon = -30.0, speed = 17 },
    { name = "NAT-Main-East",             zone = "MidAtlantic",     fromLat = 49.5, fromLon = -30.0, toLat = 49.5, toLon = -10.0, speed = 17 },
    { name = "NAT-Northern-GIUK",         zone = "NorwegianSea",    fromLat = 53.0, fromLon = -40.0, toLat = 60.5, toLon = -12.0, speed = 15 },
    { name = "WesternApproaches-Channel", zone = "Channel",         fromLat = 49.3, fromLon = -9.5,  toLat = 50.2, toLon = -1.5,  speed = 16 },
    { name = "EnglishChannel-Dover",      zone = "Channel",         fromLat = 50.2, fromLon = -1.5,  toLat = 51.4, toLon = 2.0,   speed = 15 },
    { name = "NorthSea-GermanBight",      zone = "NorthSea",        fromLat = 51.8, fromLon = 2.5,   toLat = 54.0, toLon = 7.8,   speed = 15 },
    { name = "NorthSea-Skagerrak",        zone = "NorthSea",        fromLat = 54.0, fromLon = 5.0,   toLat = 57.8, toLon = 9.5,   speed = 15 },
    { name = "NorthSea-UK-Norway",        zone = "NorthSea",        fromLat = 55.0, fromLon = 0.5,   toLat = 60.5, toLon = 4.0,   speed = 13, isOffshore = true },
    { name = "NorwegianSea-Coastal",      zone = "NorwegianSea",    fromLat = 61.0, fromLon = 4.2,   toLat = 68.5, toLon = 13.5,  speed = 13 },
    { name = "NorwegianSea-Arctic",       zone = "NorwegianSea",    fromLat = 63.5, fromLon = 2.0,   toLat = 71.0, toLon = 18.0,  speed = 13, isFishing = true }
}

-- ==============================================================================
-- 3. UTILITY, CACHE & GEOMETRY FUNCTIONS
-- ==============================================================================

---@diagnostic disable-next-line: deprecated
local atan2 = math.atan2 or math.atan

-- Module-level caches to prevent repeated KVS reads and O(N) scenario scans
local cachedGatewayGuids = {}
local validNorthHubs = {}
local validSouthHubs = {}
local validAllHubs = {}
local gatewaysScanned = false

local resolvedCache = {}
local trojanMetaCache = {}
local aircraftRoleCache = {}

local function DistNM(lat1, lon1, lat2, lon2)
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

local function GetWaterElevation(lat, lon)
    local ok, elev = pcall(function()
        return World_GetElevation({ latitude = lat, longitude = lon })
    end)
    if ok and type(elev) == "number" then
        return elev
    end
    return nil
end

local function IsWaterLocation(lat, lon, minDepth)
    local minD = minDepth or -12
    local elev = GetWaterElevation(lat, lon)
    if elev ~= nil then
        return elev <= minD
    end
    return true
end

local function GetTheaterZone(lat, lon)
    if lon < -45.0 then
        return "WesternAtlantic"
    elseif lat >= 60.5 or (lat >= 58.0 and lon < 2.0) then
        return "NorwegianSea"
    elseif lat >= 51.2 and lat < 60.5 and lon >= -2.5 and lon <= 10.5 then
        return "NorthSea"
    elseif lat >= 47.0 and lat < 52.0 and lon >= -12.0 and lon < 2.0 then
        return "Channel"
    end
    return "MidAtlantic"
end

local function IsConfinedSea(zone, lon)
    return (zone == "NorthSea" or zone == "Channel" or (zone == "WesternAtlantic" and lon < -58.0))
end

-- Calculates an unobstructed, straight water-only waypoint along the sea corridor.
-- Tests 4 intermediate points (25%, 50%, 75%, 100%) so vessels never trigger coastal
-- navmesh pathfinding across Britain, France, Netherlands, Denmark, Norway, or Nova Scotia.
local function FindOpenWaterWaypoint(sLat, sLon, initialHdg, isConfined)
    local distTiers = isConfined and { Rnd(80, 120), 45, 25 } or { Rnd(220, 300), 120, 60 }
    local hdgOffsets = { 0, 180, 30, -30, 60, -60, 90, -90, 120, -120 }

    for _, testDist in ipairs(distTiers) do
        for _, offset in ipairs(hdgOffsets) do
            local h            = (initialHdg + offset + 360) % 360
            local p1Lat, p1Lon = ProjectCoord(sLat, sLon, h, testDist * 0.25)
            local p2Lat, p2Lon = ProjectCoord(sLat, sLon, h, testDist * 0.50)
            local p3Lat, p3Lon = ProjectCoord(sLat, sLon, h, testDist * 0.75)
            local wLat, wLon   = ProjectCoord(sLat, sLon, h, testDist)

            if IsWaterLocation(p1Lat, p1Lon, -12) and
                IsWaterLocation(p2Lat, p2Lon, -12) and
                IsWaterLocation(p3Lat, p3Lon, -12) and
                IsWaterLocation(wLat, wLon, -12) then
                return wLat, wLon, h, testDist
            end
        end
    end

    local fallbackDist = isConfined and 20 or 80
    local fLat, fLon = ProjectCoord(sLat, sLon, initialHdg, fallbackDist)
    return fLat, fLon, initialHdg, fallbackDist
end

-- ==============================================================================
-- 4. HIGH-PERFORMANCE SIDE & GATEWAY QUERIES
-- ==============================================================================

-- High-performance domain-specific unit descriptor fetcher.
-- Always calls unitsBy(type, nil, nil) to satisfy NLua's 3-parameter C# overload.
local function GetSideUnitsBy(sideObj, unitType)
    if sideObj and sideObj.unitsBy then
        local ok, list = pcall(function() return sideObj:unitsBy(unitType, nil, nil) end)
        if ok and list and type(list) == "table" then return list end
        local ok1, list1 = pcall(function() return sideObj:unitsBy(unitType) end)
        if ok1 and list1 and type(list1) == "table" then return list1 end
        return {}
    end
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

-- Zero-DB-Scan Gateway Discovery: runs at most ONCE per session (or via NSAP.RefreshGateways)
-- using a single sideObj:unitsBy("Facility", nil, nil) call on Neutral.
local function EnsureGatewayAirfields(forceRefresh)
    if gatewaysScanned and not forceRefresh then return end

    cachedGatewayGuids = {}
    validNorthHubs = {}
    validSouthHubs = {}
    validAllHubs = {}

    local neutralObj = VP_GetSide({ side = "Neutral" })
    local facDescs = neutralObj and GetSideUnitsBy(neutralObj, "Facility") or {}
    local byExactName = {}
    for _, desc in ipairs(facDescs) do
        if desc.name then
            byExactName[desc.name:lower()] = desc
        end
    end

    for _, hub in ipairs(NSAP_AIRPORTS) do
        local matchedGuid = nil

        -- 1. Check KVS first (verify existence via O(1) guid lookup only if stored)
        local kvsGuid = ScenEdit_GetKeyValue("NSAP_HUB_" .. hub.icao)
        if kvsGuid and kvsGuid ~= "" and kvsGuid ~= "NONE" then
            local u = ScenEdit_GetUnit({ guid = kvsGuid })
            if u then
                matchedGuid = kvsGuid
            end
        end

        -- 2. Match against in-memory Neutral facility descriptors (no scenario-wide name scan)
        if not matchedGuid then
            local m = byExactName[hub.name:lower()]
            if not m then
                local icaoLow = hub.icao:lower()
                local kwLow = hub.keyword and hub.keyword:lower() or nil
                for _, desc in ipairs(facDescs) do
                    local fn = (desc.name or ""):lower()
                    if fn:find(icaoLow, 1, true) or (kwLow and fn:find(kwLow, 1, true)) then
                        m = desc
                        break
                    end
                end
            end
            if m and m.guid then
                matchedGuid = m.guid
            end
        end

        if matchedGuid then
            cachedGatewayGuids[hub.icao] = matchedGuid
            ScenEdit_SetKeyValue("NSAP_HUB_" .. hub.icao, matchedGuid)
            table.insert(validAllHubs, hub)
            if hub.region == "North" then
                table.insert(validNorthHubs, hub)
            else
                table.insert(validSouthHubs, hub)
            end
            Log(string.format("Cached gateway airfield: %s [%s] -> %s", hub.name, hub.icao, matchedGuid))
        end
    end

    gatewaysScanned = true
    Log(string.format("Gateway discovery complete: %d North, %d South (%d total active hubs).",
        #validNorthHubs, #validSouthHubs, #validAllHubs))
end

-- ==============================================================================
-- 5. PLAYER CLUSTER & SENSOR SURVEILLANCE STATE
-- ==============================================================================

local function GetPlayerSide()
    local side = ScenEdit_PlayerSide()
    if side and side ~= "" then return side end
    return "NATO"
end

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

local function ScanPlayerFleetState()
    local playerSide = GetPlayerSide()
    local sideObj = VP_GetSide({ side = playerSide })
    if not sideObj then return nil end

    local state = {
        ships = {},
        air = {},
        clusters = {},
        surfaceClusters = {},
        activeAswAir = {},
        patrolAir = {},
        centroid = { lat = 47.5, lon = -35.0, count = 0 }
    }

    local shipDescs = GetSideUnitsBy(sideObj, "Ship")
    local CLUSTER_RADIUS_NM = 35.0
    local MAX_SURF_CLUSTERS = 6

    for _, desc in ipairs(shipDescs) do
        local u = ScenEdit_GetUnit({ guid = desc.guid })
        if u and u.latitude and u.longitude then
            table.insert(state.ships, u)

            local assigned = nil
            for _, c in ipairs(state.surfaceClusters) do
                if DistNM(u.latitude, u.longitude, c.lat, c.lon) <= CLUSTER_RADIUS_NM then
                    assigned = c
                    break
                end
            end

            if not assigned and #state.surfaceClusters < MAX_SURF_CLUSTERS then
                local idx = #state.surfaceClusters + 1
                local grpName = (idx == 1) and "ConvoyGroup-1" or string.format("TaskGroup-%d", idx)
                local newCluster = {
                    name = u.name,
                    group = grpName,
                    lat = u.latitude,
                    lon = u.longitude,
                    heading = u.heading or 90,
                    guid = u.guid
                }
                table.insert(state.surfaceClusters, newCluster)
                table.insert(state.clusters, newCluster)
                Log(string.format("Discovered Operational Cluster #%d [%s]: %s at %.2f, %.2f",
                    idx, grpName, u.name, u.latitude, u.longitude))
            end
        end
    end

    -- Include forward-deployed player submarines (e.g., S 119 Astute once transferred from NATO-NPC)
    -- as ambient shipping/biologic focal clusters, without adding to state.ships (no surface boarding).
    local subDescs = GetSideUnitsBy(sideObj, "Submarine")
    for _, desc in ipairs(subDescs) do
        local u = ScenEdit_GetUnit({ guid = desc.guid })
        if u and u.latitude and u.longitude then
            local assigned = nil
            for _, c in ipairs(state.surfaceClusters) do
                if DistNM(u.latitude, u.longitude, c.lat, c.lon) <= CLUSTER_RADIUS_NM then
                    assigned = c
                    break
                end
            end

            if not assigned and #state.surfaceClusters < MAX_SURF_CLUSTERS then
                local idx = #state.surfaceClusters + 1
                local grpName = string.format("Submarine-%d", idx)
                local newCluster = {
                    name = u.name,
                    group = grpName,
                    lat = u.latitude,
                    lon = u.longitude,
                    heading = u.heading or 90,
                    guid = u.guid
                }
                table.insert(state.surfaceClusters, newCluster)
                table.insert(state.clusters, newCluster)
                Log(string.format("Discovered Submarine Cluster #%d [%s]: %s at %.2f, %.2f",
                    idx, grpName, u.name, u.latitude, u.longitude))
            end
        end
    end

    if #state.surfaceClusters > 0 then
        state.centroid.lat = state.surfaceClusters[1].lat
        state.centroid.lon = state.surfaceClusters[1].lon
        state.centroid.count = #state.surfaceClusters
    end

    -- Per-GUID DBID/Classname role-cached airborne scan:
    -- Immune to unit callsign naming (e.g. MASTADON #1, MANATEE 1, AJAX #1) while skipping
    -- all cached IGNORE tactical/tanker/transport jets with zero ScenEdit_GetUnit calls.
    local airDescs = GetSideUnitsBy(sideObj, "Aircraft")
    local seenAirGuids = {}
    for _, desc in ipairs(airDescs) do
        seenAirGuids[desc.guid] = true
        local role = aircraftRoleCache[desc.guid]

        if role ~= "IGNORE" then
            local u = ScenEdit_GetUnit({ guid = desc.guid })
            if u then
                if not role then
                    role = ClassifyAircraftRole(u)
                    aircraftRoleCache[desc.guid] = role
                end

                if role ~= "IGNORE" and u.type == "Aircraft" and (u.condition == "Airborne" or (u.altitude and u.altitude > 200)) and not u.hostFacility then
                    table.insert(state.air, u)
                    if role == "MPA_ASW" or role == "ASW" then
                        table.insert(state.activeAswAir, u)
                    end
                    if role == "MPA_ASW" or role == "MPA" then
                        table.insert(state.patrolAir, u)
                        table.insert(state.clusters, {
                            name = u.name,
                            group = "MPA",
                            lat = u.latitude,
                            lon = u.longitude,
                            heading = u.heading or 90,
                            guid = u.guid
                        })
                    end
                end
            end
        end
    end

    for g in pairs(aircraftRoleCache) do
        if not seenAirGuids[g] then
            aircraftRoleCache[g] = nil
        end
    end

    return state
end

local function GetRegionalPriorities(lat, lon)
    local zone = GetTheaterZone(lat, lon)
    local trojanProb = GetCfg("NSAP_CONFIG_TROJAN_PROB", NSAP_CONFIG.Trojan.BaseProbability)

    if zone == "Channel" or zone == "NorwegianSea" then
        trojanProb = GetCfg("NSAP_CONFIG_TROJAN_CHOKEPOINT_PROB", NSAP_CONFIG.Trojan.ChokepointProbability)
    elseif zone == "WesternAtlantic" or zone == "NorthSea" then
        trojanProb = GetCfg("NSAP_CONFIG_TROJAN_COASTAL_PROB", NSAP_CONFIG.Trojan.CoastalProbability)
    end

    return zone, trojanProb
end

-- ==============================================================================
-- 6. ACTIVE UNIT TRACKING & SERIALIZATION (INLINE BIO AGE)
-- ==============================================================================

local function LoadActiveUnits()
    local raw = ScenEdit_GetKeyValue("NSAP_ACTIVE_UNITS")
    local list = {}
    local bioAges = {}
    if raw and raw ~= "" then
        for entry in raw:gmatch("([^;]+)") do
            local guid, uType, ageStr = entry:match("^([^:]+):([^:]+):?(.*)$")
            if guid and uType then
                list[guid] = uType
                if uType == "Bio" then
                    bioAges[guid] = tonumber(ageStr) or 0
                end
            end
        end
    end
    return list, bioAges
end

local function SaveActiveUnits(list, bioAges)
    local buf = {}
    local airCount, shipCount, bioCount = 0, 0, 0
    for guid, uType in pairs(list) do
        if uType == "Air" then
            airCount = airCount + 1
            table.insert(buf, guid .. ":Air")
        elseif uType == "Ship" then
            shipCount = shipCount + 1
            table.insert(buf, guid .. ":Ship")
        elseif uType == "Bio" then
            bioCount = bioCount + 1
            local age = (bioAges and bioAges[guid]) or 0
            table.insert(buf, guid .. ":Bio:" .. tostring(age))
        end
    end
    ScenEdit_SetKeyValue("NSAP_ACTIVE_UNITS", table.concat(buf, ";"))
    ScenEdit_SetKeyValue("NSAP_AIR_COUNT", tostring(airCount))
    ScenEdit_SetKeyValue("NSAP_SHIP_COUNT", tostring(shipCount))
    ScenEdit_SetKeyValue("NSAP_BIO_COUNT", tostring(bioCount))
end

local function CleanupShipTracking(guid)
    resolvedCache[guid] = nil
    trojanMetaCache[guid] = nil
    ScenEdit_SetKeyValue("NSAP_IS_TROJAN_" .. guid, "")
    ScenEdit_SetKeyValue("NSAP_TROJAN_TYPE_" .. guid, "")
    ScenEdit_SetKeyValue("NSAP_TROJAN_STAGE_" .. guid, "")
    ScenEdit_SetKeyValue("NSAP_RESOLVED_" .. guid, "")
    ScenEdit_SetKeyValue("NSAP_INSPECT_TICKS_" .. guid, "")
end

-- ==============================================================================
-- 7. GARBAGE COLLECTION & INTERLEAVED CULLING
-- ==============================================================================

local function CullStaleUnits(activeList, bioAges, fleetState, tickCount)
    local loadedUnitsMap = {}
    if not fleetState or #fleetState.ships == 0 then return loadedUnitsMap end

    local culledCount = 0
    local cLat, cLon = fleetState.centroid.lat, fleetState.centroid.lon
    local airCullDist = GetCfg("NSAP_CONFIG_AIR_CULL", NSAP_CONFIG.AirCullRange)
    local bioCullDist = GetCfg("NSAP_CONFIG_BIO_CULL", NSAP_CONFIG.BioCullRange)
    local shipCullDist = GetCfg("NSAP_CONFIG_SHIP_CULL", NSAP_CONFIG.SurfaceCullRange)
    local maxAir = GetCfg("NSAP_CONFIG_MAX_AIR", NSAP_CONFIG.MaxAir)
    local maxShips = GetCfg("NSAP_CONFIG_MAX_SHIPS", NSAP_CONFIG.MaxShips)
    local maxBio = GetCfg("NSAP_CONFIG_MAX_BIO", NSAP_CONFIG.MaxBiologics)

    local currentTick = tickCount or 0
    local checkEvenShips = (currentTick % 2 == 0)
    local shipCounter = 0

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

    for guid, uType in pairs(activeList) do
        local shouldCheckThisTick = true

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
                activeList[guid] = nil
                if uType == "Bio" then
                    bioAges[guid] = nil
                elseif uType == "Ship" then
                    CleanupShipTracking(guid)
                end
                culledCount = culledCount + 1
            else
                local d = MinDistToClusters(u.latitude, u.longitude, fleetState.clusters, cLat, cLon)

                if uType == "Air" then
                    if (u.altitude and u.altitude < 1000) or d > 1200 then
                        shouldDelete = true
                    elseif curAir >= maxAir and d > airCullDist then
                        shouldDelete = true
                    end
                elseif uType == "Ship" then
                    if d > 350 then
                        shouldDelete = true
                    elseif curShips >= maxShips and d > shipCullDist then
                        shouldDelete = true
                    end
                elseif uType == "Bio" then
                    local bioAge = (bioAges[guid] or 0) + 1
                    bioAges[guid] = bioAge

                    if bioAge >= 24 or d > 90 then
                        shouldDelete = true
                    elseif curBio >= maxBio and d > bioCullDist then
                        shouldDelete = true
                    end
                end

                if shouldDelete then
                    pcall(function() ScenEdit_DeleteUnit({ guid = guid }) end)
                    activeList[guid] = nil
                    if uType == "Bio" then
                        bioAges[guid] = nil
                    elseif uType == "Ship" then
                        CleanupShipTracking(guid)
                    end
                    culledCount = culledCount + 1
                else
                    loadedUnitsMap[guid] = u
                end
            end
        end
    end

    -- Clean up excess or orphaned biologics on side 'Nature'
    local natureSide = VP_GetSide({ side = "Nature" })
    if natureSide then
        local natureSubs = GetSideUnitsBy(natureSide, "Submarine")
        if #natureSubs > maxBio then
            for i = maxBio + 1, #natureSubs do
                local g = natureSubs[i].guid
                pcall(function() ScenEdit_DeleteUnit({ guid = g }) end)
                activeList[g] = nil
                bioAges[g] = nil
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
-- 8. DYNAMIC SPAWNING ENGINES
-- ==============================================================================

-- 8.1 Commercial Airline Spawner (Native RTB Autopilot, No Waypoint Circling)
local function SpawnCommercialAirliner(fleetState, activeList)
    EnsureGatewayAirfields(false)

    if #validAllHubs == 0 then
        Log("Notice: Cannot spawn neutral airliner because no gateway airfield GUIDs are present on side Neutral.")
        return false
    end

    local anchor = (#fleetState.surfaceClusters > 0)
        and fleetState.surfaceClusters[math.random(#fleetState.surfaceClusters)]
        or fleetState.centroid

    local cLat, cLon = anchor.lat, anchor.lon
    local spawnDist = Rnd(NSAP_CONFIG.AirSpawnMin, NSAP_CONFIG.AirSpawnMax)
    local spawnBrg = Rnd(0, 359)
    local sLat, sLon = ProjectCoord(cLat, cLon, spawnBrg, spawnDist)

    -- 80% North Atlantic / Northern European hubs, 20% South Atlantic / African hubs for variety
    local hubPool = validAllHubs
    if #validNorthHubs > 0 and #validSouthHubs > 0 then
        hubPool = (math.random() <= 0.80) and validNorthHubs or validSouthHubs
    elseif #validNorthHubs > 0 then
        hubPool = validNorthHubs
    elseif #validSouthHubs > 0 then
        hubPool = validSouthHubs
    end

    -- Prefer destination >= 200 NM away so airliners do not immediately land/cull
    local hub2 = hubPool[math.random(#hubPool)]
    for _ = 1, 5 do
        local cand = hubPool[math.random(#hubPool)]
        if DistNM(sLat, sLon, cand.lat, cand.lon) >= 200 then
            hub2 = cand
            break
        end
    end

    local hub1 = NSAP_AIRPORTS[math.random(#NSAP_AIRPORTS)]
    if hub1.icao == hub2.icao and #NSAP_AIRPORTS > 1 then
        hub1 = NSAP_AIRPORTS[math.random(#NSAP_AIRPORTS)]
    end

    -- Bias toward LongHaul widebodies in open mid-Atlantic; full mix near coasts
    local model
    if sLon < -12.0 and sLon > -50.0 and math.random() <= 0.70 then
        model = (math.random() <= 0.5) and NSAP_AIRCRAFT_MODELS[3] or NSAP_AIRCRAFT_MODELS[4]
    else
        model = NSAP_AIRCRAFT_MODELS[math.random(#NSAP_AIRCRAFT_MODELS)]
    end

    local destBrg = BearingDeg(sLat, sLon, hub2.lat, hub2.lon)
    local alt = Rnd(model.minAlt, model.maxAlt)
    local fltNum = string.format("FLT-%s%d", hub1.icao:sub(1, 2), math.random(100, 999))
    local destGuid = cachedGatewayGuids[hub2.icao]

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
        Log(string.format("Spawned Airliner: %s (%s) -> %s [RTB] at FL%d, Hdg %03d",
            fltNum, model.name, hub2.icao, math.floor(alt / 100), math.floor(destBrg)))
        return true
    end
    return false
end

-- 8.2 Commercial Shipping & Trojan Spawner
local function SpawnSurfaceShip(fleetState, activeList, tickCount)
    if not fleetState.clusters or #fleetState.clusters == 0 then return false end

    local focal = nil
    if fleetState.surfaceClusters and #fleetState.surfaceClusters > 0 then
        local idx = (((tickCount or 1) - 1) % #fleetState.surfaceClusters) + 1
        focal = fleetState.surfaceClusters[idx]
    else
        focal = fleetState.clusters[math.random(#fleetState.clusters)]
    end
    if not focal then return false end

    local focalZone, trojanProb = GetRegionalPriorities(focal.lat, focal.lon)

    -- Filter shipping lanes matching focal theater zone
    local zoneLanes = {}
    for _, l in ipairs(NSAP_SHIPPING_LANES) do
        if l.zone == focalZone then
            table.insert(zoneLanes, l)
        end
    end
    local lane = (#zoneLanes > 0)
        and zoneLanes[math.random(#zoneLanes)]
        or NSAP_SHIPPING_LANES[math.random(#NSAP_SHIPPING_LANES)]

    local minSpawn = GetCfg("NSAP_CONFIG_SURF_SPAWN_MIN", NSAP_CONFIG.SurfaceSpawnMin)
    local maxSpawn = GetCfg("NSAP_CONFIG_SURF_SPAWN_MAX", NSAP_CONFIG.SurfaceSpawnMax)

    local sLat, sLon = 0, 0
    local foundWater = false
    for _ = 1, 24 do
        local spawnDist = Rnd(minSpawn, maxSpawn)
        local spawnBrg = Rnd(0, 359)
        if focal.group == "MPA" then
            spawnBrg = (focal.heading + Rnd(-60, 60)) % 360
        end

        local tLat, tLon = ProjectCoord(focal.lat, focal.lon, spawnBrg, spawnDist)
        if IsWaterLocation(tLat, tLon, -10) then
            sLat, sLon = tLat, tLon
            foundWater = true
            break
        end
    end
    if not foundWater then
        Log("Could not find open water coordinate for surface ship near " .. focal.name .. "; skipping spawn.")
        return false
    end

    -- Select vessel model (favor fishing/offshore supply in fishing/offshore lanes)
    local model = nil
    if lane.isFishing or lane.isOffshore then
        local specModels = {}
        for _, m in ipairs(NSAP_SHIPPING_MODELS) do
            if m.category == "Fishing" or m.category == "Research" then
                table.insert(specModels, m)
            end
        end
        if math.random() <= 0.70 and #specModels > 0 then
            model = specModels[math.random(#specModels)]
        else
            model = NSAP_SHIPPING_MODELS[math.random(#NSAP_SHIPPING_MODELS)]
        end
    else
        model = NSAP_SHIPPING_MODELS[math.random(#NSAP_SHIPPING_MODELS)]
    end

    local trojanEnabled = GetCfg("NSAP_CONFIG_TROJAN_ENABLED", NSAP_CONFIG.Trojan.Enabled)
    local isTrojan = (trojanEnabled and (math.random() <= trojanProb))
    local initialSide = isTrojan
        and tostring(GetCfg("NSAP_CONFIG_TROJAN_INITIAL_SIDE", NSAP_CONFIG.Trojan.InitialSide))
        or "Neutral"

    local shipName = string.format("%s %d", model.name, math.random(100, 999))
    local spd = math.max(6, Rnd(model.speed - 2, model.speed + 2))

    local laneBrg = BearingDeg(lane.fromLat, lane.fromLon, lane.toLat, lane.toLon)
    local rawHdg = (math.random() > 0.5) and laneBrg or ((laneBrg + 180) % 360)
    rawHdg = (rawHdg + Rnd(-15, 15)) % 360

    local spawnZone = GetTheaterZone(sLat, sLon)
    local isConfined = IsConfinedSea(spawnZone, sLon)
    local wLat, wLon, finalHdg, wDist = FindOpenWaterWaypoint(sLat, sLon, rawHdg, isConfined)

    local u = ScenEdit_AddUnit({
        side = initialSide,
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
        if not u.course or #u.course == 0 then
            pcall(function()
                ScenEdit_SetUnit({
                    guid = u.guid,
                    course = { { latitude = wLat, longitude = wLon, lat = wLat, lon = wLon } }
                })
            end)
        end
        if (not u.heading or u.heading == 0) and finalHdg ~= 0 then
            ScenEdit_SetUnit({
                guid = u.guid,
                newheading = finalHdg,
                newspeed = spd
            })
        end

        activeList[u.guid] = "Ship"

        if isTrojan then
            local roll = math.random()
            local archetype = "SpyTrawler"
            if roll >= 0.80 then
                archetype = "DroneCarrier"
            elseif roll >= 0.60 then
                archetype = "HarassmentVessel"
            elseif roll >= 0.35 then
                archetype = "ShadowTanker"
            end

            trojanMetaCache[u.guid] = { isTrojan = true, archetype = archetype, stage = initialSide }
            ScenEdit_SetKeyValue("NSAP_IS_TROJAN_" .. u.guid, "true")
            ScenEdit_SetKeyValue("NSAP_TROJAN_TYPE_" .. u.guid, archetype)
            ScenEdit_SetKeyValue("NSAP_TROJAN_STAGE_" .. u.guid, initialSide)
            Log(string.format(">>> Spawned COVERT TROJAN [%s] on %s: %s (Leg: %d NM, Zone: %s)",
                archetype, initialSide, shipName, math.floor(wDist), spawnZone))
        else
            trojanMetaCache[u.guid] = { isTrojan = false }
            Log(string.format("Spawned Civilian Ship: %s (%s) Hdg %03d (Leg: %d NM, Zone: %s)",
                shipName, model.category, math.floor(finalHdg), math.floor(wDist), spawnZone))
        end
        return true
    end
    return false
end

-- 8.3 Subsurface Biologics Spawner (Bathymetry-Clamped)
local function SpawnBiologicsPod(fleetState, activeList, bioAges, loadedUnitsMap, tickCount)
    local model = NSAP_BIOLOGICS_MODELS[math.random(#NSAP_BIOLOGICS_MODELS)]
    local sLat, sLon = 0, 0
    local foundWater = false

    for attempt = 1, 24 do
        local tLat, tLon = 0, 0
        if #fleetState.activeAswAir > 0 and attempt <= 8 then
            local aswAc = fleetState.activeAswAir[math.random(#fleetState.activeAswAir)]
            local fwdDist = Rnd(15, 30)
            local fwdBrg = aswAc.heading or Rnd(0, 359)
            tLat, tLon = ProjectCoord(aswAc.latitude, aswAc.longitude, fwdBrg, fwdDist)
        else
            local focal = (fleetState.surfaceClusters and #fleetState.surfaceClusters > 0)
                and fleetState.surfaceClusters[(((tickCount or 1) - 1) % #fleetState.surfaceClusters) + 1]
                or fleetState.centroid
            local fwdDist = Rnd(NSAP_CONFIG.BioSpawnMin, NSAP_CONFIG.BioSpawnMax)
            local fwdBrg = Rnd(0, 359)
            tLat, tLon = ProjectCoord(focal.lat, focal.lon, fwdBrg, fwdDist)
        end

        if IsWaterLocation(tLat, tLon, -20) then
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
        Log("Could not find suitable water coordinate for biologic; skipping spawn.")
        return false
    end

    -- Clamp pod depth safely above local seabed in shallow shelf waters (North Sea / Channel / Grand Banks)
    local actualDepth = model.depth
    local elevM = GetWaterElevation(sLat, sLon)
    if elevM and elevM < 0 then
        local seabedFt = elevM * 3.28084
        if actualDepth < seabedFt + 35 then
            actualDepth = math.min(-30, math.floor(seabedFt + 35))
        end
    end

    local bioName = string.format("%s %d", model.name, math.random(10, 99))
    local bioHdg = Rnd(0, 359)
    local bioDist = Rnd(20, 35)
    local wLat, wLon = ProjectCoord(sLat, sLon, bioHdg, bioDist)
    if not IsWaterLocation(wLat, wLon, -20) then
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
        altitude = actualDepth,
        course = { { latitude = wLat, longitude = wLon, lat = wLat, lon = wLon } }
    })

    if u then
        if not u.course or #u.course == 0 then
            pcall(function()
                ScenEdit_SetUnit({
                    guid = u.guid,
                    course = { { latitude = wLat, longitude = wLon, lat = wLat, lon = wLon } }
                })
            end)
        end
        if (not u.altitude or u.altitude == 0) and actualDepth ~= 0 then
            ScenEdit_SetUnit({
                guid = u.guid,
                newheading = bioHdg,
                newspeed = model.speed,
                newdepth = actualDepth
            })
        end

        activeList[u.guid] = "Bio"
        bioAges[u.guid] = 0
        Log(string.format("Spawned Subsurface Biologic: %s at depth %d ft, Hdg %03d, Spd %d kts",
            bioName, actualDepth, math.floor(bioHdg), model.speed))
        return true
    end
    return false
end

-- ==============================================================================
-- 9. VISUAL INSPECTION & TIERED TROJAN ESCALATION
-- ==============================================================================

local function GetTrojanMetadata(guid)
    if trojanMetaCache[guid] ~= nil then
        return trojanMetaCache[guid]
    end
    local isT = (ScenEdit_GetKeyValue("NSAP_IS_TROJAN_" .. guid) == "true")
    if isT then
        local arch = ScenEdit_GetKeyValue("NSAP_TROJAN_TYPE_" .. guid)
        if not arch or arch == "" then arch = "SpyTrawler" end
        local stg = ScenEdit_GetKeyValue("NSAP_TROJAN_STAGE_" .. guid)
        if not stg or stg == "" then stg = "Neutral" end
        trojanMetaCache[guid] = { isTrojan = true, archetype = arch, stage = stg }
    else
        trojanMetaCache[guid] = { isTrojan = false }
    end
    return trojanMetaCache[guid]
end

local function RunVisualInspectionSweep(fleetState, activeList, loadedUnitsMap)
    local maxDistNM = GetCfg("NSAP_CONFIG_INSPECT_DIST_NM", NSAP_CONFIG.Trojan.InspectDistanceNM)
    local reqTicks = GetCfg("NSAP_CONFIG_INSPECT_TICKS_REQ", NSAP_CONFIG.Trojan.InspectRequiredTicks)
    local unfriendlySide = tostring(GetCfg("NSAP_CONFIG_TROJAN_UNFRIENDLY_SIDE", NSAP_CONFIG.Trojan.UnfriendlySide))
    local hostileSide = tostring(GetCfg("NSAP_CONFIG_TROJAN_HOSTILE_SIDE", NSAP_CONFIG.Trojan.HostileSide))

    local cLat, cLon = fleetState.centroid.lat, fleetState.centroid.lon
    local hasAir = fleetState.air and (#fleetState.air > 0)

    -- High-latitude safe bounding box tolerances (valid up to 75N in Norwegian Sea)
    local dLatMax = maxDistNM / 45.0
    local dLonMax = maxDistNM / 15.0

    for guid, uType in pairs(activeList) do
        if uType == "Ship" then
            local ship = loadedUnitsMap and loadedUnitsMap[guid]
            if ship then
                local isResolved = resolvedCache[guid]
                if isResolved == nil then
                    isResolved = (ScenEdit_GetKeyValue("NSAP_RESOLVED_" .. guid) == "true")
                    resolvedCache[guid] = isResolved
                end

                if not isResolved then
                    local dCluster = MinDistToClusters(ship.latitude, ship.longitude, fleetState.surfaceClusters, cLat,
                        cLon)
                    if hasAir or dCluster <= 40 then
                        local unitInRange = false
                        local inspectingUnit = nil

                        if hasAir then
                            for _, ac in ipairs(fleetState.air) do
                                if math.abs(ac.latitude - ship.latitude) <= dLatMax and math.abs(ac.longitude - ship.longitude) <= dLonMax then
                                    if DistNM(ac.latitude, ac.longitude, ship.latitude, ship.longitude) <= maxDistNM then
                                        unitInRange = true
                                        inspectingUnit = ac
                                        break
                                    end
                                end
                            end
                        end

                        if not unitInRange and fleetState.ships then
                            for _, s in ipairs(fleetState.ships) do
                                if math.abs(s.latitude - ship.latitude) <= dLatMax and math.abs(s.longitude - ship.longitude) <= dLonMax then
                                    if DistNM(s.latitude, s.longitude, ship.latitude, ship.longitude) <= maxDistNM then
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
                                resolvedCache[guid] = true
                                ScenEdit_SetKeyValue("NSAP_RESOLVED_" .. guid, "true")

                                local meta = GetTrojanMetadata(guid)
                                local inspectorName = inspectingUnit and inspectingUnit.name or "NATO Patrol Unit"

                                if meta.isTrojan then
                                    local archetype = meta.archetype or "SpyTrawler"
                                    local targetSide = (archetype == "DroneCarrier") and hostileSide or unfriendlySide
                                    local postureLabel = (targetSide == hostileSide) and "Hostile" or "Unfriendly"
                                    local currentSide = ship.side or "Neutral"

                                    if currentSide ~= targetSide then
                                        pcall(function()
                                            ScenEdit_SetUnitSide({
                                                guid = guid,
                                                side = currentSide,
                                                newside = targetSide
                                            })
                                        end)
                                    end

                                    meta.stage = targetSide
                                    ScenEdit_SetKeyValue("NSAP_TROJAN_STAGE_" .. guid, targetSide)

                                    local newName = string.format("[Identified %s] %s", archetype, ship.name)
                                    pcall(function()
                                        ScenEdit_SetUnit({ guid = guid, newname = newName })
                                    end)

                                    local discCount = (tonumber(ScenEdit_GetKeyValue("NSAP_TROJAN_DISCOVERED")) or 0) + 1
                                    ScenEdit_SetKeyValue("NSAP_TROJAN_DISCOVERED", tostring(discCount))

                                    local playerSide = GetPlayerSide()
                                    local currentScore = ScenEdit_GetScore(playerSide) or 0
                                    ScenEdit_SetScore(playerSide,
                                        currentScore + NSAP_CONFIG.Trojan.ContrabandScoreReward,
                                        "Covert Russian Vessel Intercepted: " .. ship.name)

                                    local alertHtml = string.format([[
<!DOCTYPE html>
<html>
<head><style>body{background:#0d1117;color:#c9d1d9;font-family:Consolas,monospace;padding:15px;}</style></head>
<body>
<h2 style="color:#f85149;">NATO MARITIME INTELLIGENCE ALERT</h2>
<h4 style="color:#d29922;">COVERT ASSET UNCOVERED: %s</h4>
<p>Close visual inspection by <b>%s</b> confirms vessel <b>%s</b> is operating in support of Russian maritime intelligence or shadow-fleet operations.</p>
<p><b>Classification:</b> %s<br><b>New Contact Posture:</b> %s [%s]. Handle in accordance with NATO Rules of Engagement.</p>
</body>
</html>]], archetype:upper(), inspectorName, ship.name, archetype, targetSide, postureLabel)

                                    pcall(function()
                                        UI_CallAdvancedHTMLDialog("INTELLIGENCE ALERT: COVERT ASSET UNMASKED", alertHtml,
                                            { "Acknowledge" })
                                    end)
                                    print(string.format("[NSAP] SUCCESS: Covert asset unmasked: %s (%s -> %s [%s])",
                                        ship.name, archetype, targetSide, postureLabel))
                                else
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
-- 10. PUBLIC ESCALATION & INTEGRATION API
-- ==============================================================================

-- Escalate or move any unit cleanly between Neutral / UNKNOWN1 / UNKNOWN2 / UNKNOWN3 / Russia
function NSAP.EscalateTrojan(guid, targetSide, reason)
    if not guid or guid == "" or not targetSide or targetSide == "" then return false end
    local u = ScenEdit_GetUnit({ guid = guid })
    if not u then return false end

    local currentSide = u.side or "Neutral"
    if currentSide ~= targetSide then
        local ok = pcall(function()
            ScenEdit_SetUnitSide({
                guid = guid,
                side = currentSide,
                newside = targetSide
            })
        end)
        if not ok then return false end
    end

    local meta = GetTrojanMetadata(guid)
    meta.isTrojan = true
    meta.stage = targetSide
    trojanMetaCache[guid] = meta

    ScenEdit_SetKeyValue("NSAP_IS_TROJAN_" .. guid, "true")
    ScenEdit_SetKeyValue("NSAP_TROJAN_STAGE_" .. guid, targetSide)
    Log(string.format("Escalated %s (%s -> %s)%s", u.name or guid, currentSide, targetSide,
        reason and (" | Reason: " .. tostring(reason)) or ""))
    return true
end

function NSAP.GetActiveTrojans()
    local activeUnits = LoadActiveUnits()
    local res = {}
    for guid, uType in pairs(activeUnits) do
        if uType == "Ship" then
            local meta = GetTrojanMetadata(guid)
            if meta.isTrojan then
                local u = ScenEdit_GetUnit({ guid = guid })
                if u then
                    table.insert(res, {
                        guid = guid,
                        name = u.name,
                        side = u.side,
                        archetype = meta.archetype or "SpyTrawler",
                        stage = meta.stage or u.side
                    })
                end
            end
        end
    end
    return res
end

function NSAP.RefreshGateways()
    EnsureGatewayAirfields(true)
end

-- ==============================================================================
-- 11. MASTER EXECUTION CYCLE
-- ==============================================================================
---@diagnostic disable-next-line: duplicate-set-field
function NSAP.Run()
    local t0 = os.clock()
    local enabled = GetCfg("NSAP_CONFIG_ENABLED", NSAP_CONFIG.Enabled)
    if not enabled then return end

    local tickCount = (tonumber(ScenEdit_GetKeyValue("NSAP_TICK_COUNT")) or 0) + 1
    ScenEdit_SetKeyValue("NSAP_TICK_COUNT", tostring(tickCount))

    Log("Starting Convoy 2028 NSAP simulation cycle #" .. tickCount .. "...")

    -- 1. Scan player fleet & airborne MPA/ASW assets
    local tScan0 = os.clock()
    local fleetState = ScanPlayerFleetState()
    local tScan = (os.clock() - tScan0) * 1000
    if not fleetState or #fleetState.ships == 0 then
        Log("No active NATO ships located; skipping cycle.")
        return
    end

    local zone, trojanProb = GetRegionalPriorities(fleetState.centroid.lat, fleetState.centroid.lon)
    Log(string.format("Fleet Centroid: %.2f, %.2f | Zone: %s | Trojan Prob: %.0f%%",
        fleetState.centroid.lat, fleetState.centroid.lon, zone, trojanProb * 100))

    -- 2. Load active units and execute garbage collection (with interleaved ship culling)
    local tCull0                             = os.clock()
    local activeUnits, bioAges               = LoadActiveUnits()
    local loadedUnitsMap                     = CullStaleUnits(activeUnits, bioAges, fleetState, tickCount)
    local tCull                              = (os.clock() - tCull0) * 1000

    -- 3. Evaluate configurable quota caps
    local maxAir                             = GetCfg("NSAP_CONFIG_MAX_AIR", NSAP_CONFIG.MaxAir)
    local maxShips                           = GetCfg("NSAP_CONFIG_MAX_SHIPS", NSAP_CONFIG.MaxShips)
    local maxBio                             = GetCfg("NSAP_CONFIG_MAX_BIO", NSAP_CONFIG.MaxBiologics)
    local maxTotal                           = GetCfg("NSAP_CONFIG_TOTAL_LIMIT", NSAP_CONFIG.TotalLimit)
    local maxSpawnsPerTick                   = GetCfg("NSAP_CONFIG_MAX_SPAWNS_PER_TICK", NSAP_CONFIG.MaxSpawnsPerTick)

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

    -- 4. Spawn missing quota deficits (respecting configurable MaxSpawnsPerTick)
    local tSpawn0 = os.clock()
    local spawnsThisTick = 0
    if curTotal < maxTotal and maxSpawnsPerTick > 0 then
        local candidates = {}
        if curAir < maxAir then table.insert(candidates, "Air") end
        if curShips < maxShips then table.insert(candidates, "Ship") end
        if curBio < maxBio then table.insert(candidates, "Bio") end

        if #candidates > 0 then
            -- Rotate starting domain by tickCount so even MaxSpawnsPerTick < 3 stays fair across domains
            local startIdx = ((tickCount - 1) % #candidates) + 1
            for offset = 0, #candidates - 1 do
                if curTotal >= maxTotal or spawnsThisTick >= maxSpawnsPerTick then break end
                local domain = candidates[((startIdx + offset - 1) % #candidates) + 1]
                local okSpawn = false
                if domain == "Air" then
                    okSpawn = SpawnCommercialAirliner(fleetState, activeUnits)
                    if okSpawn then curAir = curAir + 1 end
                elseif domain == "Ship" then
                    okSpawn = SpawnSurfaceShip(fleetState, activeUnits, tickCount)
                    if okSpawn then curShips = curShips + 1 end
                elseif domain == "Bio" then
                    okSpawn = SpawnBiologicsPod(fleetState, activeUnits, bioAges, loadedUnitsMap, tickCount)
                    if okSpawn then curBio = curBio + 1 end
                end
                if okSpawn then
                    curTotal = curTotal + 1
                    spawnsThisTick = spawnsThisTick + 1
                end
            end
        end
    end
    local tSpawn = (os.clock() - tSpawn0) * 1000

    -- 5. Execute Visual Inspection & Trojan Escalation Sweep
    local tInspect0 = os.clock()
    RunVisualInspectionSweep(fleetState, activeUnits, loadedUnitsMap)

    -- 6. Save updated active units & inline biologic ages to KVS
    SaveActiveUnits(activeUnits, bioAges)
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
