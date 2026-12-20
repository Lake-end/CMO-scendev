-- ==============================================================================
-- NEUTRAL SEA & AIR PROVISIONER — SIMPLIFIED (STATIC THEATER EDITION)
-- ENGINE & PORTABLE CONFIGURATION v19
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Target Environment : Command: Modern Operations (CMO) Build v1.06+ / DB3K v519+
-- Design Philosophy  : KISS — Single self-contained script, zero player scanning,
--                      zero Trojans, 100% zone-driven & Steam Workshop portable.
--
-- How It Works:
--   1. Zone "NSAP" (Side: "Neutral"):
--      - Any tracked Neutral ship or aircraft that leaves "NSAP" AFTER having
--        entered it (`enteredZone == true`) is automatically despawned.
--      - Neutral aircraft spawn directly at cruise altitude (36,000 ft / regional
--        FL) over a departure Neutral airfield and fly RTB to another airfield.
--      - Neutral ships spawn 2-6 NM offshore near real-world Ports in config
--        (no map port units needed) and sail to another port; CMO's Neutral
--        No-Navigation Zones route traffic around restricted areas automatically.
--   2. Zone "NSAP BIO" (Side: "Nature"):
--      - Spawns bathymetry-clamped marine biologics inside deep water of "NSAP BIO".
--      - Despawns each biologic pod strictly 1 hour (3600s) after spawn so fresh
--        contacts rotate continuously.
--
-- Editor Wiring (Only 2 Events Required):
--   * Event 1 ("Scenario is Loaded", Repeatable): Load/paste nsap-engine.lua
--   * Event 2 ("Regular Time: 15 Minutes", Repeatable):
--       if NSAP and NSAP.Run then NSAP.Run() end
-- ==============================================================================

NSAP = NSAP or {}
NSAP.VERSION = "v19"

-- ==============================================================================
-- 1. PORTABLE CONFIGURATION (Edit per scenario)
-- ==============================================================================
local NSAP_CONFIG = {
    Enabled          = true,
    DevModeKey       = "NSAP_DEV_MODE",
    NeutralSide      = "Neutral",
    NatureSide       = "Nature",
    MainZoneName     = "NSAP",     -- Standard Zone on side "Neutral"
    BioZoneName      = "NSAP BIO", -- Standard Zone on side "Nature"
    NoFlyZoneName    = "NFZ",      -- Optional No-Nav/Standard Zone on side "Neutral" (avoids air spawns inside NFZ)

    -- Population Caps & Cycle Budgets (also overridable via KVS NSAP_CONFIG_*)
    MaxAir           = 30,
    MaxShips         = 40,
    MaxBiologics     = 6,
    TotalLimit       = 100,
    MaxSpawnsPerTick = 20,

    -- Optional T=0 One-Time Mid-Route Seed (only runs once on fresh scenario start)
    SeedOnInit       = true,
    SeedAir          = 14,
    SeedShips        = 28,
    SeedBio          = 3,

    -- Lifetimes & Arrival Thresholds
    BioLifetimeSec   = 3600,  -- 1 hour fixed biologic lifetime
    MaxUnitAgeSec    = 21600, -- 6 hour safety TTL in case a ship/plane stalls outside zone
    PortArrivalNM    = 4.0,   -- Despawn ship when arriving within 4 NM of destination port
    StuckAirNM       = 15.0,  -- Despawn airborne aircraft that move < 15 NM over StuckAirMinSec (NFZ orbit loop)
    StuckAirMinSec   = 1700,  -- ~30 min (2x 15-min ticks) before despawning a circling aircraft
    StoppedShipMinSec = 850,  -- ~30 min total (2 consecutive 15-min ticks at <= 0.5 kts) before despawning a stopped ship

    -- Data-Only Real-World Offshore Port Coordinates (No Map Facility Units Needed)
    -- Leave Ports = {} in any scenario to fall back to random water inside "NSAP".
    -- Default list covers Western Med, Gulf of Cadiz, Atlantic Approaches, Iberia & Maghreb:
    Ports            = {
        { name = "Brest (Western France)",   lat = 48.28, lon = -4.95 },
        { name = "Algeciras / Gibraltar",    lat = 36.08, lon = -5.40 },
        { name = "Casablanca",               lat = 33.66, lon = -7.65 },
        { name = "Agadir",                   lat = 30.42, lon = -9.72 },
        { name = "Las Palmas (Gran Canaria)", lat = 28.16, lon = -15.30 },
        { name = "Nouakchott (Mauritania)",  lat = 18.00, lon = -16.25 },
        { name = "Cadiz",                    lat = 36.55, lon = -6.42 },
        { name = "Lisbon",                   lat = 38.62, lon = -9.45 },
        { name = "Malaga",                   lat = 36.66, lon = -4.38 },
        { name = "Cartagena",                lat = 37.54, lon = -0.96 },
        { name = "Valencia",                 lat = 39.44, lon = -0.24 },
        { name = "Barcelona",                lat = 41.30, lon = 2.22 },
        { name = "Palma de Mallorca",        lat = 39.50, lon = 2.60 },
        { name = "Marseille",                lat = 43.25, lon = 5.28 },
        { name = "Algiers",                  lat = 36.82, lon = 3.12 },
        { name = "Tunis",                    lat = 36.84, lon = 10.42 },
        { name = "Malta Valletta",           lat = 35.88, lon = 14.58 },
    },
}

-- ==============================================================================
-- 2. STATIC DB3K v519 ASSET CATALOGS
-- ==============================================================================
local NSAP_AIRCRAFT_MODELS = {
    { dbid = 2548, loadoutid = 9954,  name = "Airbus A.320-200", minAltFt = 34000, maxAltFt = 38000, speed = 450 },
    { dbid = 3970, loadoutid = 19902, name = "Boeing 737-800",   minAltFt = 34000, maxAltFt = 38000, speed = 455 },
    { dbid = 2428, loadoutid = 9926,  name = "Airbus A.330-200", minAltFt = 36000, maxAltFt = 40000, speed = 475 },
    { dbid = 3981, loadoutid = 19933, name = "Boeing 777-300ER", minAltFt = 36000, maxAltFt = 40000, speed = 485 },
    { dbid = 5499, loadoutid = 30083, name = "ATR-72-600",       minAltFt = 18000, maxAltFt = 22000, speed = 270 },
}

local NSAP_SHIPPING_MODELS = {
    { dbid = 774,  name = "Commercial Small Feeder Container [100 TEU]",  speed = 14 },
    { dbid = 775,  name = "Commercial Feeder Container [1600 TEU]",       speed = 16 },
    { dbid = 2027, name = "Commercial Feedermax Container [3000 TEU]",    speed = 17 },
    { dbid = 2028, name = "Commercial Panamax Container [4500 TEU]",      speed = 19 },
    { dbid = 2029, name = "Commercial New Panamax Container [13500 TEU]", speed = 21 },
    { dbid = 773,  name = "Commercial Handysize Bulker [35k DWT]",        speed = 13 },
    { dbid = 2023, name = "Commercial Handymax Bulker [45k DWT]",         speed = 14 },
    { dbid = 2774, name = "Commercial Panamax Bulker [75k DWT]",          speed = 14 },
    { dbid = 2775, name = "Commercial Capesize Bulker [150k DWT]",        speed = 13 },
    { dbid = 144,  name = "Commercial General Purpose Tanker [20k DWT]",  speed = 13 },
    { dbid = 145,  name = "Commercial Medium Range Tanker [40k DWT]",     speed = 14 },
    { dbid = 339,  name = "Commercial Large Range 1 Tanker [75k DWT]",    speed = 15 },
    { dbid = 275,  name = "Commercial Large Range 2 Tanker [150k DWT]",   speed = 15 },
    { dbid = 259,  name = "Commercial VLCC Crude Tanker [300k DWT]",      speed = 15 },
    { dbid = 222,  name = "Commercial LNG/LPG Tanker [18k DWT]",          speed = 16 },
    { dbid = 1599, name = "Commercial RO/RO Vessel [11.5k DWT]",          speed = 17 },
    { dbid = 2034, name = "Commercial RO/RO Vessel [18k DWT]",            speed = 18 },
    { dbid = 16,   name = "Commercial Fishing Boat [23m]",                speed = 9 },
    { dbid = 328,  name = "Commercial Fishing Boat [35m]",                speed = 10 },
    { dbid = 2357, name = "Commercial Trawler [800t DWT]",                speed = 10 },
    { dbid = 2358, name = "Commercial Factory Trawler [2500t DWT]",       speed = 12 },
    { dbid = 2359, name = "Commercial Large Trawler [1250t DWT]",         speed = 11 },
    { dbid = 1002, name = "Commercial Supply Vessel [2900t DWT]",         speed = 12 },
    { dbid = 1317, name = "Commercial Supply Vessel [6000t DWT]",         speed = 13 },
}

local NSAP_BIOLOGICS_MODELS = {
    { dbid = 92,  name = "Biologic Baleen Whale",       depth = -120, speed = 4 },
    { dbid = 355, name = "Biologic Carnivorous Whale",  depth = -250, speed = 4 },
    { dbid = 354, name = "Biologic Fish School",        depth = -60,  speed = 2 },
    { dbid = 687, name = "Biologic Shrimp Swarm (Med)", depth = -150, speed = 1 },
    { dbid = 688, name = "Biologic Shrimp Swarm (Lrg)", depth = -180, speed = 1 },
    { dbid = 93,  name = "False Contact (Small)",       depth = -80,  speed = 2 },
    { dbid = 94,  name = "False Contact (Medium)",      depth = -120, speed = 2 },
}

-- ==============================================================================
-- 3. SANDBOX-SAFE HELPERS, GEOMETRY & POLYGON ENGINE
-- ==============================================================================
local FT_TO_M = 0.3048

local function SafeField(obj, fieldName, fallback)
    if obj == nil then return fallback end
    local ok, val = pcall(function() return obj[fieldName] end)
    if ok and val ~= nil and val ~= "" then
        return val
    end
    return fallback
end

local atan2 = SafeField(math, "atan2", nil) or math.atan

local function NowSec()
    local ok, t = pcall(ScenEdit_CurrentTime)
    if ok and type(t) == "number" then return t end
    return 0
end

local function IsDevMode()
    local ok, val = pcall(ScenEdit_GetKeyValue, NSAP_CONFIG.DevModeKey)
    if not ok or val == nil then return false end
    local s = tostring(val):lower()
    return (s == "true" or s == "1" or s == "yes")
end

local function Log(msg, isImportant)
    if isImportant or IsDevMode() then
        print("[NSAP " .. NSAP.VERSION .. "] " .. tostring(msg))
    end
end

local function GetCfg(key, defaultVal)
    local ok, v = pcall(ScenEdit_GetKeyValue, key)
    if ok and v and v ~= "" then
        local num = tonumber(v)
        if num and type(defaultVal) == "number" then return num end
        if (v == "true" or v == "TRUE") and type(defaultVal) == "boolean" then return true end
        if (v == "false" or v == "FALSE") and type(defaultVal) == "boolean" then return false end
        if type(defaultVal) == "string" then return v end
        if num then return num end
    end
    return defaultVal
end

local function Rnd(minVal, maxVal)
    if maxVal <= minVal then return minVal end
    return minVal + math.random() * (maxVal - minVal)
end

local function DistNM(lat1, lon1, lat2, lon2)
    if not (lat1 and lon1 and lat2 and lon2) then return 999999 end
    local dLat = math.rad(lat2 - lat1)
    local dLon = math.rad(lon2 - lon1)
    local a = math.sin(dLat / 2) ^ 2 + math.cos(math.rad(lat1)) * math.cos(math.rad(lat2)) * math.sin(dLon / 2) ^ 2
    if a > 1 then a = 1 elseif a < 0 then a = 0 end
    return 3440.065 * (2 * atan2(math.sqrt(a), math.sqrt(1 - a)))
end

local function BearingDeg(lat1, lon1, lat2, lon2)
    local phi1, phi2 = math.rad(lat1), math.rad(lat2)
    local dLon = math.rad(lon2 - lon1)
    local y = math.sin(dLon) * math.cos(phi2)
    local x = math.cos(phi1) * math.sin(phi2) - math.sin(phi1) * math.cos(phi2) * math.cos(dLon)
    return (math.deg(atan2(y, x)) + 360) % 360
end

local function ProjectCoord(lat, lon, brgDeg, distNM)
    local rDist = distNM / 3440.065
    local rBrg = math.rad(brgDeg)
    local rLat = math.rad(lat)
    local rLon = math.rad(lon)
    local lat2 = math.asin(math.sin(rLat) * math.cos(rDist) + math.cos(rLat) * math.sin(rDist) * math.cos(rBrg))
    local lon2 = rLon + atan2(
        math.sin(rBrg) * math.sin(rDist) * math.cos(rLat),
        math.cos(rDist) - math.sin(rLat) * math.sin(lat2)
    )
    return math.deg(lat2), (math.deg(lon2) + 540) % 360 - 180
end

local function GetWaterElevation(lat, lon)
    local ok, elev = pcall(World_GetElevation, { latitude = lat, longitude = lon })
    if ok and type(elev) == "number" then return elev end
    return nil
end

local function IsWaterLocation(lat, lon, minDepth)
    local minD = minDepth or -12
    local elev = GetWaterElevation(lat, lon)
    if elev ~= nil then return elev <= minD end
    return true
end

local function GetSideUnitsBy(sideObj, domain)
    if not sideObj or not sideObj.unitsBy then return {} end
    local ok, res = pcall(function() return sideObj:unitsBy(domain, nil, nil) end)
    if ok and type(res) == "table" then return res end
    local ok1, res1 = pcall(function() return sideObj:unitsBy(domain) end)
    if ok1 and type(res1) == "table" then return res1 end
    return {}
end

local function EnsureSide(sideName)
    local sideOk = false
    local okS, sides = pcall(VP_GetSides)
    if okS and type(sides) == "table" then
        for _, s in ipairs(sides) do
            if SafeField(s, "name", tostring(s)) == sideName then
                sideOk = true
                break
            end
        end
    end
    if not sideOk then
        local okA = pcall(ScenEdit_AddSide, { name = sideName })
        if not okA then pcall(ScenEdit_AddSide, { side = sideName }) end
    end
    pcall(ScenEdit_SetSideOptions, { side = sideName, isblind = true, IsCommunicating = false })
end

-- ==============================================================================
-- 4. ZONE POLYGON & AIRFIELD CACHES (No ScenEdit_IsUnitInZone Quirks)
-- ==============================================================================
local ZONE_CACHE = { main = nil, bio = nil, nfz = nil }
local AIRFIELDS_CACHE = {}
local LAST_POS = {}
local STOPPED_SINCE = {}

local function FindZonePolygon(sideName, zoneName)
    local okS, sideObj = pcall(VP_GetSide, { side = sideName })
    if not okS or not sideObj then return nil end

    local zoneKinds = {
        { prop = "standardzones",          getter = "getstandardzone" },
        { prop = "exclusionzones",         getter = "getexclusionzone" },
        { prop = "customenvironmentzones", getter = "getcustomenvironmentzone" },
        { prop = "nonavzones",             getter = "getnonavzone" },
    }

    local targetLower = tostring(zoneName or ""):match("^%s*(.-)%s*$"):lower()
    local targetZone = nil
    local stubGuid = nil
    local matchedKind = nil
    for _, kind in ipairs(zoneKinds) do
        local list = SafeField(sideObj, kind.prop, nil)
        if type(list) == "table" then
            for _, z in ipairs(list) do
                local zDesc = tostring(SafeField(z, "description", "")):match("^%s*(.-)%s*$"):lower()
                local zName = tostring(SafeField(z, "name", "")):match("^%s*(.-)%s*$"):lower()
                if zDesc == targetLower or zName == targetLower then
                    -- sideObj.standardzones etc. return lightweight stub descriptors with area=nil;
                    -- hydrate the full CMO__Zone object via sideObj:get*zone(z.guid).
                    -- NOTE: NLua CLR methods have type(obj.method) == "userdata", NOT "function".
                    matchedKind = kind.prop
                    local stubArea = SafeField(z, "area", nil)
                    if type(stubArea) == "table" and #stubArea >= 3 then
                        targetZone = z
                    else
                        stubGuid = SafeField(z, "guid", nil)
                        local getter = kind.getter
                        if SafeField(sideObj, getter, nil) ~= nil then
                            if stubGuid then
                                local okZ, fullZ = pcall(function() return sideObj[getter](sideObj, stubGuid) end)
                                if okZ and fullZ ~= nil then targetZone = fullZ end
                            end
                            if not targetZone then
                                local okZ, fullZ = pcall(function() return sideObj[getter](sideObj, zoneName) end)
                                if okZ and fullZ ~= nil then targetZone = fullZ end
                            end
                        end
                        if not targetZone then targetZone = z end
                    end
                    break
                end
            end
        end
        if targetZone then break end
    end
    if not targetZone then
        for _, kind in ipairs(zoneKinds) do
            local getter = kind.getter
            if SafeField(sideObj, getter, nil) ~= nil then
                local okZ, zObj = pcall(function() return sideObj[getter](sideObj, zoneName) end)
                if okZ and zObj ~= nil then
                    matchedKind = kind.getter
                    targetZone = zObj
                    break
                end
            end
        end
    end
    if not targetZone then return nil end

    -- Index side's Reference Points once via sideObj.rps
    local rpByGuid, rpByName = {}, {}
    local rps = SafeField(sideObj, "rps", nil)
    if type(rps) == "table" then
        for _, rp in ipairs(rps) do
            local g = SafeField(rp, "guid", nil)
            local n = SafeField(rp, "name", nil)
            if g then rpByGuid[g] = rp end
            if n then rpByName[n] = rp end
        end
    end

    local area = SafeField(targetZone, "area", nil) or SafeField(targetZone, "Area", nil)
    if area == nil then
        Log(string.format("Zone '%s' (%s) hydrated (%s, guid=%s) had area=nil (type=%s)",
            tostring(zoneName), tostring(sideName), tostring(matchedKind), tostring(stubGuid), type(targetZone)), false)
        return nil
    end

    local verts = {}
    local minLat, maxLat, minLon, maxLon = 90, -90, 180, -180
    local okLoop, errLoop = pcall(function()
        for _, ref in ipairs(area) do
            local rp = nil
            local rType = type(ref)
            if rType == "table" or rType == "userdata" then
                local lat = tonumber(SafeField(ref, "latitude", nil))
                local lon = tonumber(SafeField(ref, "longitude", nil))
                if lat and lon then
                    rp = ref
                else
                    local rg = SafeField(ref, "guid", nil)
                    local rn = SafeField(ref, "name", nil)
                    rp = (rg and rpByGuid[rg]) or (rn and rpByName[rn])
                    if not rp and rg then
                        local okR, rObj = pcall(ScenEdit_GetReferencePoint, { side = sideName, guid = rg })
                        if okR and rObj then rp = rObj end
                    end
                    if not rp and rn then
                        local okR, rObj = pcall(ScenEdit_GetReferencePoint, { side = sideName, name = rn })
                        if okR and rObj then rp = rObj end
                    end
                end
            else
                local key = tostring(ref)
                rp = rpByGuid[key] or rpByName[key]
                if not rp then
                    local okR, rObj = pcall(ScenEdit_GetReferencePoint, { side = sideName, name = key })
                    if okR and rObj then
                        rp = rObj
                    else
                        local okG, gObj = pcall(ScenEdit_GetReferencePoint, { side = sideName, guid = key })
                        if okG and gObj then rp = gObj end
                    end
                end
            end
            if rp then
                local lat = tonumber(SafeField(rp, "latitude", nil))
                local lon = tonumber(SafeField(rp, "longitude", nil))
                if lat and lon then
                    table.insert(verts, { lat = lat, lon = lon })
                    if lat < minLat then minLat = lat end
                    if lat > maxLat then maxLat = lat end
                    if lon < minLon then minLon = lon end
                    if lon > maxLon then maxLon = lon end
                end
            end
        end
    end)
    if not okLoop then
        Log("Zone area parse notice (" .. tostring(zoneName) .. "): " .. tostring(errLoop), true)
    end

    if #verts < 3 then
        Log(string.format("Zone '%s' (%s) yielded only %d verts (stubGuid=%s, areaType=%s)",
            tostring(zoneName), tostring(sideName), #verts, tostring(stubGuid), type(area)), false)
        return nil
    end
    Log(string.format("Loaded zone '%s' (%s): %d pts | lat [%.2f..%.2f] lon [%.2f..%.2f]",
        tostring(zoneName), tostring(sideName), #verts, minLat, maxLat, minLon, maxLon), false)
    return { verts = verts, minLat = minLat, maxLat = maxLat, minLon = minLon, maxLon = maxLon }
end

local function IsPointInPolygon(lat, lon, poly)
    if not poly or not lat or not lon then return true end
    if lat < poly.minLat or lat > poly.maxLat or lon < poly.minLon or lon > poly.maxLon then
        return false
    end
    local inside = false
    local v = poly.verts
    local n = #v
    local j = n
    for i = 1, n do
        local yi, xi = v[i].lat, v[i].lon
        local yj, xj = v[j].lat, v[j].lon
        local intersect = ((yi > lat) ~= (yj > lat))
            and (lon < (xj - xi) * (lat - yi) / ((yj - yi) ~= 0 and (yj - yi) or 1e-12) + xi)
        if intersect then inside = not inside end
        j = i
    end
    return inside
end

local function IsInNoFlyZone(lat, lon)
    return (ZONE_CACHE.nfz ~= nil) and IsPointInPolygon(lat, lon, ZONE_CACHE.nfz)
end

local function RefreshZonesAndAirfields()
    ZONE_CACHE.main = FindZonePolygon(NSAP_CONFIG.NeutralSide, NSAP_CONFIG.MainZoneName)
    ZONE_CACHE.bio  = FindZonePolygon(NSAP_CONFIG.NatureSide, NSAP_CONFIG.BioZoneName)
        or FindZonePolygon(NSAP_CONFIG.NeutralSide, NSAP_CONFIG.BioZoneName)
    ZONE_CACHE.nfz  = (NSAP_CONFIG.NoFlyZoneName and NSAP_CONFIG.NoFlyZoneName ~= "")
        and FindZonePolygon(NSAP_CONFIG.NeutralSide, NSAP_CONFIG.NoFlyZoneName) or nil

    AIRFIELDS_CACHE = {}
    local okN, nObj = pcall(VP_GetSide, { side = NSAP_CONFIG.NeutralSide })
    if okN and nObj then
        for _, desc in ipairs(GetSideUnitsBy(nObj, "Facility")) do
            local okU, u = pcall(ScenEdit_GetUnit, { guid = desc.guid })
            if okU and u and u.latitude and u.longitude then
                table.insert(AIRFIELDS_CACHE, {
                    guid = u.guid,
                    name = SafeField(u, "name", desc.guid),
                    lat  = u.latitude,
                    lon  = u.longitude,
                })
            end
        end
    end

    if not ZONE_CACHE.main then
        Log("WARNING: Zone '" .. NSAP_CONFIG.MainZoneName .. "' not found on side '" .. NSAP_CONFIG.NeutralSide .. "'.",
            true)
    end
    if not ZONE_CACHE.bio then
        Log(
            "NOTICE: Zone '" ..
            NSAP_CONFIG.BioZoneName ..
            "' not found on side '" .. NSAP_CONFIG.NatureSide .. "' (biologics paused until created).", true)
    end
    Log(string.format("Cached Neutral airfields=%d | NSAP zone=%s | NSAP BIO zone=%s | NFZ=%s",
        #AIRFIELDS_CACHE,
        ZONE_CACHE.main and ("OK (" .. #ZONE_CACHE.main.verts .. " pts)") or "MISSING",
        ZONE_CACHE.bio and ("OK (" .. #ZONE_CACHE.bio.verts .. " pts)") or "MISSING",
        ZONE_CACHE.nfz and ("OK (" .. #ZONE_CACHE.nfz.verts .. " pts)") or "NONE"), false)
end

-- ==============================================================================
-- 5. KVS PERSISTENCE (Zero-load() Pure Delimiter Serializer)
-- ==============================================================================
local STATE_KEY = "NSAP_SIMP_STATE"

local function SerializeTable(tbl)
    local parts = {
        string.format("H|%d|%s", tbl.tick or 0, (tbl.seeded == true) and "1" or "0")
    }
    for guid, rec in pairs(tbl.units or {}) do
        local safeGuid = tostring(guid):gsub("[|;]", "")
        table.insert(parts, string.format("%s|%s|%.0f|%s|%.4f|%.4f",
            safeGuid, tostring(rec.t), rec.s or 0, (rec.ez == true) and "1" or "0", rec.dl or 0, rec.dn or 0))
    end
    return table.concat(parts, ";")
end

local function LoadState()
    local state = { tick = 0, seeded = false, units = {} }
    local ok, raw = pcall(ScenEdit_GetKeyValue, STATE_KEY)
    if not ok or type(raw) ~= "string" or raw == "" then
        return state
    end

    if raw:sub(1, 2) == "H|" then
        for token in raw:gmatch("([^;]+)") do
            local tStr, sStr = token:match("^H|(%d+)|([01])$")
            if tStr then
                state.tick = tonumber(tStr) or 0
                state.seeded = (sStr == "1")
            else
                local g, typ, sp, ez, dl, dn = token:match("^([^|]+)|([^|]+)|([^|]+)|([01])|([^|]+)|([^|]+)$")
                if g and typ then
                    state.units[g] = {
                        t  = typ,
                        s  = tonumber(sp) or 0,
                        ez = (ez == "1"),
                        dl = tonumber(dl) or 0,
                        dn = tonumber(dn) or 0,
                    }
                end
            end
        end
    else
        -- Legacy v1-v4 KVS migration (allows NSAP.Cleanup() to clean v4 units seamlessly)
        local tStr, sStr = raw:match("^%{tick=(%d+),seeded=(%a+)")
        if tStr then
            state.tick = tonumber(tStr) or 0
            state.seeded = (sStr == "true")
        end
        for g, typ, sp, ez, dl, dn in raw:gmatch('%["([^"]+)"%]=%{t="([^"]+)",s=([^,]+),ez=([^,]+),dl=([^,]+),dn=([^}]+)%}') do
            state.units[g] = {
                t  = typ,
                s  = tonumber(sp) or 0,
                ez = (ez == "true"),
                dl = tonumber(dl) or 0,
                dn = tonumber(dn) or 0,
            }
        end
    end
    return state
end

local function SaveState(state)
    pcall(ScenEdit_SetKeyValue, STATE_KEY, SerializeTable(state))
end

-- ==============================================================================
-- 6. LIFECYCLE CULLING & GARBAGE COLLECTION
-- ==============================================================================
local function CleanupAndCull(state, now)
    local mainPoly = ZONE_CACHE.main
    local bioLife = NSAP_CONFIG.BioLifetimeSec or 3600
    local maxAge = NSAP_CONFIG.MaxUnitAgeSec or 21600
    local portArr = NSAP_CONFIG.PortArrivalNM or 8.0
    local stuckAirNM = NSAP_CONFIG.StuckAirNM or 15.0
    local stuckAirSec = NSAP_CONFIG.StuckAirMinSec or 1700
    local stoppedShipSec = NSAP_CONFIG.StoppedShipMinSec or 850
    local counts = { Air = 0, Ship = 0, Bio = 0 }
    local culled = 0
    local dbgAirIn, dbgAirOutWait = 0, 0

    for guid, rec in pairs(state.units) do
        local okU, u = pcall(ScenEdit_GetUnit, { guid = guid })
        if not okU or u == nil then
            state.units[guid] = nil
            LAST_POS[guid] = nil
            STOPPED_SINCE[guid] = nil
        else
            local deleteIt = false
            local reason = nil
            local age = now - (rec.s or now)

            if rec.t == "Bio" then
                if age >= bioLife then
                    deleteIt = true
                    reason = "BIO_1H"
                end
            else
                -- Air or Ship: track enteredZone; despawn once it enters then leaves "NSAP"
                local lat = tonumber(SafeField(u, "latitude", nil))
                local lon = tonumber(SafeField(u, "longitude", nil))
                if mainPoly and lat and lon then
                    local inside = IsPointInPolygon(lat, lon, mainPoly)
                    if inside then
                        rec.ez = true
                        if rec.t == "Air" then dbgAirIn = dbgAirIn + 1 end
                    elseif rec.ez then
                        deleteIt = true
                        reason = "EXIT_ZONE"
                    elseif rec.t == "Air" then
                        dbgAirOutWait = dbgAirOutWait + 1
                    end
                end

                if not deleteIt then
                    if rec.t == "Air" then
                        local hostFac = SafeField(u, "hostFacility", nil)
                        local isOp = SafeField(u, "isOperating", nil)
                        local spd = tonumber(SafeField(u, "speed", 999)) or 999
                        local cond = tostring(SafeField(u, "condition", "")):lower()
                        local isGroundCond = (cond == "parked" or cond == "ready" or cond == "readying"
                            or cond == "refuelling" or cond == "maintenance"
                            or cond:find("taxi", 1, true) ~= nil
                            or cond:find("elevator", 1, true) ~= nil)
                        local isLanded = (hostFac ~= nil) or (isOp == false) or (spd <= 30 and isGroundCond)
                        if isLanded then
                            deleteIt = true
                            reason = "LANDED"
                        elseif age >= maxAge then
                            deleteIt = true
                            reason = "MAX_AGE"
                        elseif lat and lon then
                            local prev = LAST_POS[guid]
                            if prev and (now - prev.t) >= stuckAirSec then
                                if DistNM(lat, lon, prev.lat, prev.lon) < stuckAirNM then
                                    deleteIt = true
                                    reason = "STUCK_ORBIT"
                                else
                                    LAST_POS[guid] = { lat = lat, lon = lon, t = now }
                                end
                            elseif not prev then
                                LAST_POS[guid] = { lat = lat, lon = lon, t = now }
                            end
                        end
                    elseif rec.t == "Ship" then
                        local spd = tonumber(SafeField(u, "speed", 0)) or 0
                        if rec.dl and rec.dl ~= 0 and lat and lon and DistNM(lat, lon, rec.dl, rec.dn) <= portArr then
                            deleteIt = true
                            reason = "PORT_ARRIVAL"
                        elseif age >= maxAge then
                            deleteIt = true
                            reason = "MAX_AGE"
                        elseif age >= 120 and spd <= 0.5 then
                            local firstStop = STOPPED_SINCE[guid]
                            if firstStop and (now - firstStop) >= stoppedShipSec then
                                deleteIt = true
                                reason = "STOPPED"
                            elseif not firstStop then
                                STOPPED_SINCE[guid] = now
                            end
                        else
                            STOPPED_SINCE[guid] = nil
                        end
                    end
                end
            end

            if deleteIt then
                local uName = tostring(SafeField(u, "name", guid))
                pcall(ScenEdit_DeleteUnit, { guid = guid })
                state.units[guid] = nil
                LAST_POS[guid] = nil
                STOPPED_SINCE[guid] = nil
                culled = culled + 1
                Log(string.format("Despawned %s: %s (%s)", rec.t, uName, tostring(reason or "UNKNOWN")), false)
            else
                counts[rec.t] = (counts[rec.t] or 0) + 1
            end
        end
    end

    if culled > 0 then
        Log("Despawned " .. culled .. " exited/completed/expired unit(s).", false)
    end
    Log(string.format("Zone check: Air inZone=%d, incomingOutZone=%d | Ships=%d | Bio=%d | culled=%d",
        dbgAirIn, dbgAirOutWait, counts.Ship, counts.Bio, culled), false)
    return counts
end

-- ==============================================================================
-- 7. SPAWNERS (Departure Airfield Cruise, Near-Port Shipping, In-Zone Bio)
-- ==============================================================================
local function PickTwoDifferent(list)
    if #list < 2 then return list[1], list[1] end
    local i = math.random(#list)
    local j = math.random(#list - 1)
    if j >= i then j = j + 1 end
    return list[i], list[j]
end

local function PickAirlinerForDistance(distNM)
    if distNM > 1800 then
        return (math.random() <= 0.5) and NSAP_AIRCRAFT_MODELS[3] or NSAP_AIRCRAFT_MODELS[4]
    elseif distNM > 500 then
        return NSAP_AIRCRAFT_MODELS[math.random(1, 4)]
    end
    return NSAP_AIRCRAFT_MODELS[math.random(#NSAP_AIRCRAFT_MODELS)]
end

local function FindZoneSegment(lat1, lon1, lat2, lon2, poly)
    if not poly then return 0.20, 0.70 end
    local firstIn, lastIn = nil, nil
    for step = 0, 100 do
        local frac = step / 100.0
        local lat = lat1 + (lat2 - lat1) * frac
        local lon = lon1 + (lon2 - lon1) * frac
        if IsPointInPolygon(lat, lon, poly) then
            if not firstIn then firstIn = frac end
            lastIn = frac
        end
    end
    return firstIn, lastIn
end

local function SpawnAirliner(state, now, isSeedMidRoute)
    if #AIRFIELDS_CACHE < 2 then return false end

    local mainPoly = ZONE_CACHE.main
    local dep, dest, entryFrac, exitFrac

    for _ = 1, 40 do
        local cDep, cDest = PickTwoDifferent(AIRFIELDS_CACHE)
        if DistNM(cDep.lat, cDep.lon, cDest.lat, cDest.lon) >= 120 then
            local fIn, lIn = FindZoneSegment(cDep.lat, cDep.lon, cDest.lat, cDest.lon, mainPoly)
            if fIn ~= nil and lIn ~= nil then
                dep, dest, entryFrac, exitFrac = cDep, cDest, fIn, lIn
                if (not mainPoly) or (lIn > fIn) then
                    break
                end
            end
        end
    end

    if not dep or not dest then
        if mainPoly then return false end
        dep, dest = PickTwoDifferent(AIRFIELDS_CACHE)
        entryFrac, exitFrac = 0.20, 0.70
    end

    local sLat, sLon = dep.lat, dep.lon
    if mainPoly then
        if not entryFrac then return false end
        if isSeedMidRoute then
            local spanEnd = entryFrac + math.max(0.0, (exitFrac or entryFrac) - entryFrac) * 0.75
            local placed = false
            for _ = 1, 12 do
                local seedFrac = Rnd(entryFrac, spanEnd)
                local cLat = dep.lat + (dest.lat - dep.lat) * seedFrac
                local cLon = dep.lon + (dest.lon - dep.lon) * seedFrac
                if not IsInNoFlyZone(cLat, cLon) then
                    sLat, sLon = cLat, cLon
                    placed = true
                    break
                end
            end
            if not placed then return false end
        elseif entryFrac > 0 then
            local zCenterLat = (mainPoly.minLat + mainPoly.maxLat) * 0.5
            local zCenterLon = (mainPoly.minLon + mainPoly.maxLon) * 0.5
            local depDist = DistNM(dep.lat, dep.lon, zCenterLat, zCenterLon)
            if depDist > 350 then
                -- Distant intercontinental hub: spawn 30-60 NM upstream of zone entry so it enters NSAP promptly
                local eLat = dep.lat + (dest.lat - dep.lat) * entryFrac
                local eLon = dep.lon + (dest.lon - dep.lon) * entryFrac
                local backBrg = BearingDeg(eLat, eLon, dep.lat, dep.lon)
                sLat, sLon = ProjectCoord(eLat, eLon, backBrg, Rnd(30, 60))
            end
        end
    elseif isSeedMidRoute then
        local frac = Rnd(0.20, 0.70)
        sLat = dep.lat + (dest.lat - dep.lat) * frac
        sLon = dep.lon + (dest.lon - dep.lon) * frac
    end

    if IsInNoFlyZone(sLat, sLon) then
        return false
    end

    local legDist = DistNM(sLat, sLon, dest.lat, dest.lon)
    local model = PickAirlinerForDistance(legDist)
    local altM = math.floor(Rnd(model.minAltFt, model.maxAltFt) * FT_TO_M)
    local hdg = BearingDeg(sLat, sLon, dest.lat, dest.lon)
    local fltName = string.format("CIV-%d", math.random(1000, 9999))

    local okU, u = pcall(ScenEdit_AddUnit, {
        side           = NSAP_CONFIG.NeutralSide,
        type           = "Aircraft",
        dbid           = model.dbid,
        loadoutid      = model.loadoutid,
        name           = fltName,
        latitude       = sLat,
        longitude      = sLon,
        altitude       = altM,
        heading        = hdg,
        speed          = model.speed,
        autodetectable = false,
    })

    if okU and u then
        pcall(ScenEdit_SetUnit, { guid = u.guid, base = dest.guid })
        pcall(ScenEdit_SetUnit, { guid = u.guid, rtb = true })
        local startsIn = false
        if ZONE_CACHE.main then
            startsIn = IsPointInPolygon(sLat, sLon, ZONE_CACHE.main)
        end
        local assignedBase = dest.name
        if IsDevMode() then
            local okR, ru = pcall(ScenEdit_GetUnit, { guid = u.guid })
            if okR and ru then
                local bObj = SafeField(ru, "base", nil)
                if bObj ~= nil then
                    assignedBase = tostring(SafeField(bObj, "name", dest.name))
                else
                    assignedBase = "NONE!"
                end
            end
        end
        state.units[u.guid] = { t = "Air", s = now, ez = startsIn, dl = dest.lat, dn = dest.lon }
        LAST_POS[u.guid] = { lat = sLat, lon = sLon, t = now }
        Log(string.format("Spawned %s (%s) %s -> %s (base=%s, FL%d, inZone=%s)",
            fltName, model.name, dep.name, dest.name, tostring(assignedBase), math.floor((altM / FT_TO_M) / 100), tostring(startsIn)), false)
        return true
    end
    return false
end

local function FindDeepWaterNear(lat, lon, minNM, maxNM)
    for _ = 1, 24 do
        local pLat, pLon = ProjectCoord(lat, lon, Rnd(0, 359), Rnd(minNM, maxNM))
        if IsWaterLocation(pLat, pLon, -12) then
            return pLat, pLon
        end
    end
    return nil, nil
end

local function FindRandomWaterInPolygon(poly, minDepth)
    if not poly then return nil, nil end
    for _ = 1, 32 do
        local lat = Rnd(poly.minLat, poly.maxLat)
        local lon = Rnd(poly.minLon, poly.maxLon)
        if IsPointInPolygon(lat, lon, poly) and IsWaterLocation(lat, lon, minDepth or -12) then
            return lat, lon
        end
    end
    return nil, nil
end

local function SpawnShip(state, now, isSeedMidRoute)
    local ports = NSAP_CONFIG.Ports or {}
    local sLat, sLon, destLat, destLon, destName

    if #ports >= 2 then
        local portA, portB = PickTwoDifferent(ports)
        for _ = 1, 4 do
            if DistNM(portA.lat, portA.lon, portB.lat, portB.lon) >= 35 then break end
            portA, portB = PickTwoDifferent(ports)
        end

        destLat, destLon = FindDeepWaterNear(portB.lat, portB.lon, 2.0, 5.0)
        if not (destLat and destLon) then destLat, destLon = portB.lat, portB.lon end
        destName = portB.name

        if isSeedMidRoute then
            local frac = Rnd(0.20, 0.70)
            local mLat = portA.lat + (destLat - portA.lat) * frac
            local mLon = portA.lon + (destLon - portA.lon) * frac
            sLat, sLon = FindDeepWaterNear(mLat, mLon, 0, 10.0)
        end
        if not sLat then
            sLat, sLon = FindDeepWaterNear(portA.lat, portA.lon, 2.0, 5.5)
        end
    end

    -- Fallback: random deep water inside "NSAP" polygon if Ports table empty or blocked
    if not (sLat and sLon) and ZONE_CACHE.main then
        sLat, sLon = FindRandomWaterInPolygon(ZONE_CACHE.main, -12)
        destLat, destLon = FindRandomWaterInPolygon(ZONE_CACHE.main, -12)
        destName = "NSAP Open Sea"
    end
    if not (sLat and sLon and destLat and destLon) then return false end

    local model = NSAP_SHIPPING_MODELS[math.random(#NSAP_SHIPPING_MODELS)]
    local shipName = string.format("%s %d", model.name, math.random(100, 999))
    local spd = math.max(6, Rnd(model.speed - 2, model.speed + 2))
    local hdg = BearingDeg(sLat, sLon, destLat, destLon)

    local okU, u = pcall(ScenEdit_AddUnit, {
        side           = NSAP_CONFIG.NeutralSide,
        type           = "Ship",
        dbid           = model.dbid,
        name           = shipName,
        latitude       = sLat,
        longitude      = sLon,
        heading        = hdg,
        speed          = spd,
        autodetectable = false,
        course         = { { latitude = destLat, longitude = destLon } },
    })

    if okU and u then
        pcall(ScenEdit_SetUnit, { guid = u.guid, course = { { latitude = destLat, longitude = destLon } } })
        local startsIn = false
        if ZONE_CACHE.main then
            startsIn = IsPointInPolygon(sLat, sLon, ZONE_CACHE.main)
        end
        state.units[u.guid] = { t = "Ship", s = now, ez = startsIn, dl = destLat, dn = destLon }
        Log(string.format("Spawned Ship: %s -> %s (inZone=%s)", shipName, tostring(destName), tostring(startsIn)), false)
        return true
    end
    return false
end

local function SpawnBiologic(state, now)
    local bioPoly = ZONE_CACHE.bio
    if not bioPoly then return false end

    local sLat, sLon = FindRandomWaterInPolygon(bioPoly, -20)
    if not (sLat and sLon) then return false end

    local model = NSAP_BIOLOGICS_MODELS[math.random(#NSAP_BIOLOGICS_MODELS)]
    local seabed = GetWaterElevation(sLat, sLon) or -500
    local maxSafeDepth = math.max(12, math.floor(math.abs(seabed) * 0.7))
    local depth = math.min(math.abs(model.depth), maxSafeDepth)

    local hdg = Rnd(0, 359)
    local wLat, wLon = ProjectCoord(sLat, sLon, hdg, Rnd(8, 18))
    if not IsWaterLocation(wLat, wLon, -15) then
        wLat, wLon = sLat, sLon
    end

    local bName = string.format("%s Pod-%d", model.name, math.random(10, 99))
    local okU, u = pcall(ScenEdit_AddUnit, {
        side           = NSAP_CONFIG.NatureSide,
        type           = "Submarine",
        dbid           = model.dbid,
        name           = bName,
        latitude       = sLat,
        longitude      = sLon,
        depth          = depth,
        heading        = hdg,
        speed          = model.speed,
        autodetectable = false,
        course         = { { latitude = wLat, longitude = wLon } },
    })

    if okU and u then
        state.units[u.guid] = { t = "Bio", s = now, ez = true, dl = 0, dn = 0 }
        Log("Spawned Biologic: " .. bName .. " (1h TTL)", false)
        return true
    end
    return false
end

-- ==============================================================================
-- 8. PUBLIC API & MASTER CYCLE
-- ==============================================================================
function NSAP.RefreshZonesAndAirfields()
    RefreshZonesAndAirfields()
end

function NSAP.SetDevMode(enabled)
    local val = enabled and "true" or "false"
    pcall(ScenEdit_SetKeyValue, NSAP_CONFIG.DevModeKey, val)
    print("[NSAP " .. NSAP.VERSION .. "] DevMode = " .. val)
end

function NSAP.Status()
    local state = LoadState()
    local counts = { Air = 0, Ship = 0, Bio = 0 }
    for _, rec in pairs(state.units) do
        counts[rec.t] = (counts[rec.t] or 0) + 1
    end
    print("=================================================================")
    print(string.format("[NSAP %s] Tick=%d | Air=%d/%d | Ships=%d/%d | Bio=%d/%d",
        NSAP.VERSION, state.tick or 0,
        counts.Air, GetCfg("NSAP_CONFIG_MAX_AIR", NSAP_CONFIG.MaxAir),
        counts.Ship, GetCfg("NSAP_CONFIG_MAX_SHIPS", NSAP_CONFIG.MaxShips),
        counts.Bio, GetCfg("NSAP_CONFIG_MAX_BIO", NSAP_CONFIG.MaxBiologics)))
    print(string.format("  Airfields=%d | NSAP zone=%s | NSAP BIO zone=%s | NFZ=%s | Ports=%d",
        #AIRFIELDS_CACHE,
        ZONE_CACHE.main and ("OK (" .. #ZONE_CACHE.main.verts .. " pts)") or "MISSING",
        ZONE_CACHE.bio and ("OK (" .. #ZONE_CACHE.bio.verts .. " pts)") or "MISSING",
        ZONE_CACHE.nfz and ("OK (" .. #ZONE_CACHE.nfz.verts .. " pts)") or "NONE",
        #(NSAP_CONFIG.Ports or {})))
    print("=================================================================")
end

function NSAP.Cleanup()
    local state = LoadState()
    local removed = 0
    for guid, _ in pairs(state.units) do
        if pcall(ScenEdit_DeleteUnit, { guid = guid }) then
            removed = removed + 1
        end
    end
    LAST_POS = {}
    STOPPED_SINCE = {}
    SaveState({ tick = 0, seeded = false, units = {} })
    print("[NSAP " .. NSAP.VERSION .. "] Cleaned up " .. tostring(removed) .. " unit(s).")
end

function NSAP.Init()
    EnsureSide(NSAP_CONFIG.NeutralSide)
    EnsureSide(NSAP_CONFIG.NatureSide)
    RefreshZonesAndAirfields()

    local state = LoadState()
    if NSAP_CONFIG.SeedOnInit and not state.seeded then
        local now       = NowSec()
        local maxAir    = tonumber(GetCfg("NSAP_CONFIG_MAX_AIR", NSAP_CONFIG.MaxAir)) or NSAP_CONFIG.MaxAir
        local maxShips  = tonumber(GetCfg("NSAP_CONFIG_MAX_SHIPS", NSAP_CONFIG.MaxShips)) or NSAP_CONFIG.MaxShips
        local maxBio    = tonumber(GetCfg("NSAP_CONFIG_MAX_BIO", NSAP_CONFIG.MaxBiologics)) or NSAP_CONFIG.MaxBiologics
        local seedAir   = math.min(NSAP_CONFIG.SeedAir or 0, maxAir)
        local seedShips = math.min(NSAP_CONFIG.SeedShips or 0, maxShips)
        local seedBio   = math.min(NSAP_CONFIG.SeedBio or 0, maxBio)
        for _ = 1, seedAir do SpawnAirliner(state, now, true) end
        for _ = 1, seedShips do SpawnShip(state, now, true) end
        for _ = 1, seedBio do SpawnBiologic(state, now) end
        state.seeded = true
        SaveState(state)
        Log("Initial T=0 traffic seeded.", true)
    end
end

function NSAP.Run()
    if not GetCfg("NSAP_CONFIG_ENABLED", NSAP_CONFIG.Enabled) then return end
    if not ZONE_CACHE.main or #AIRFIELDS_CACHE == 0 then
        RefreshZonesAndAirfields()
    end

    local now      = NowSec()
    local state    = LoadState()
    state.tick     = (state.tick or 0) + 1

    local counts   = CleanupAndCull(state, now)

    local maxAir   = GetCfg("NSAP_CONFIG_MAX_AIR", NSAP_CONFIG.MaxAir)
    local maxShips = GetCfg("NSAP_CONFIG_MAX_SHIPS", NSAP_CONFIG.MaxShips)
    local maxBio   = GetCfg("NSAP_CONFIG_MAX_BIO", NSAP_CONFIG.MaxBiologics)
    local maxTotal = GetCfg("NSAP_CONFIG_TOTAL_LIMIT", NSAP_CONFIG.TotalLimit)
    local maxSpawn = GetCfg("NSAP_CONFIG_MAX_SPAWNS_PER_TICK", NSAP_CONFIG.MaxSpawnsPerTick)

    local total    = counts.Air + counts.Ship + counts.Bio
    local spawned  = 0
    local domains  = {}
    if counts.Air < maxAir then table.insert(domains, "Air") end
    if counts.Ship < maxShips then table.insert(domains, "Ship") end
    if counts.Bio < maxBio and ZONE_CACHE.bio then table.insert(domains, "Bio") end

    if total < maxTotal and #domains > 0 then
        local idx = ((state.tick - 1) % #domains) + 1
        local tries = 0
        local maxTries = math.max(maxSpawn * 3, #domains * 3)
        while spawned < maxSpawn and total < maxTotal and #domains > 0 and tries < maxTries do
            if idx > #domains then idx = 1 end
            local dom = domains[idx]
            tries = tries + 1
            local ok = false
            local domFull = false

            if dom == "Air" then
                if counts.Air < maxAir then
                    ok = SpawnAirliner(state, now, false)
                    if ok then counts.Air = counts.Air + 1 end
                end
                domFull = (counts.Air >= maxAir)
            elseif dom == "Ship" then
                if counts.Ship < maxShips then
                    ok = SpawnShip(state, now, false)
                    if ok then counts.Ship = counts.Ship + 1 end
                end
                domFull = (counts.Ship >= maxShips)
            elseif dom == "Bio" then
                if counts.Bio < maxBio then
                    ok = SpawnBiologic(state, now)
                    if ok then counts.Bio = counts.Bio + 1 end
                end
                domFull = (counts.Bio >= maxBio)
            end

            if ok then
                total = total + 1
                spawned = spawned + 1
            end

            if domFull then
                table.remove(domains, idx)
            else
                idx = idx + 1
            end
        end
    end

    SaveState(state)
    Log(string.format("Tick #%d: Air=%d/%d Ships=%d/%d Bio=%d/%d (+%d)",
        state.tick, counts.Air, maxAir, counts.Ship, maxShips, counts.Bio, maxBio, spawned), false)
end

-- Auto-initialize when loaded via "Scenario is Loaded" or Console
NSAP.Init()
