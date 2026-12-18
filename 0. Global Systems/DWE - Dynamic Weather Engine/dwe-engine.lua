-- ==============================================================================
-- DYNAMIC WEATHER ENGINE (DWE) — KISS PORTABLE EDITION
-- ENGINE & PORTABLE CONFIGURATION v7
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Target Environment : Command: Modern Operations (CMO) Build v1.06+ / DB3K v519+
-- Design Philosophy  : KISS — Single self-contained script, zero cross-subsystem
--                      coupling, zero external file dependencies at runtime,
--                      100% Steam Workshop & scenario-portable.
--
-- Features:
--   1. Scenario-Agnostic: Works out of the box with Global weather alone
--      (0 zones) OR 1..N regional weather zones via lat/lon boxes and/or
--      CMO Custom Environment / Standard / No-Nav / Exclusion zones.
--   2. Safe NLua Zone Hydration: Hydrates native CMO zones via get*zone(guid)
--      and injects dynamic weather into Custom Environment Zones (.weatherprofile).
--   3. Storm Front Mechanics: Optional per-zone/global gale & storm fronts with
--      configurable probability, duration, and storm weather bounds.
--   4. Tactical Flight Deck Limits: Grounds embarked/shipborne manned aircraft
--      and UAVs when local Sea State exceeds thresholds, and clears DWE holds
--      when seas calm (uses hostFacility/isOperating checks so airborne jets are
--      never affected).
--   5. METOC Weather Dispatch: Clean scenario-branded HTML weather SITREP via
--      ScenEdit_SpecialMessage and/or modal UI_CallAdvancedHTMLDialog.
--   6. Single-Key KVS Persistence: Zero load(), zero side.units loops, safe
--      across save/load reloads.
--
-- Editor Wiring (Only 2 Events Required):
--   * Event 1 ("Scenario is Loaded", Repeatable): Load/paste dwe-engine.lua
--   * Event 2 ("Regular Time: 6 Hours" [or 12 Hours], Repeatable):
--       if DWE and DWE.Run then DWE.Run() end
--   * Optional Special Action ("METOC Weather Forecast"):
--       if DWE and DWE.ShowBulletin then DWE.ShowBulletin() end
-- ==============================================================================

DWE = DWE or {}
DWE.VERSION = "v7"

-- ==============================================================================
-- 1. PORTABLE CONFIGURATION (Edit this section per scenario)
-- ==============================================================================
local DWE_CONFIG = {
    Enabled                 = true,
    DevModeKey              = "DWE_DEV_MODE", -- Checks DWE_DEV_MODE, then falls back to DEV_MODE / NSAP_DEV_MODE
    PlayerSide              = "Spain",        -- Explicit side locks METOC dispatches & deck limits to that side only (prevents pop-ups when testing on Nature); leave "" to auto-detect via ScenEdit_PlayerSide()
    ZoneSide                = "Nature",       -- Side hosting Custom Environment Zones (or "" to scan all sides)
    TickIntervalHours       = 6,              -- Must match your CMO Regular Time event interval (hours)

    -- CMO Global Engine Weather Sync (ScenEdit_SetWeather)
    -- Leave EngineSyncZone = "" so DWE_CONFIG.Global drives CMO's world weather everywhere
    -- outside Custom Environment Zones. Set EngineSyncZone = "<zone id or name>" to pin
    -- global ScenEdit_SetWeather() to one of your DWE_CONFIG.Zones instead.
    EngineSyncZone          = "",

    -- Tactical Flight Deck Launch Limits
    EnforceFlightDeckLimits = true, -- Ground shipborne aircraft when local Sea State exceeds limits
    MannedFlightSeaStateMax = 5,    -- SS >= 6 grounds manned shipborne aircraft/helicopters
    UAVFlightSeaStateMax    = 7,    -- SS >= 8 grounds shipborne UAVs

    -- METOC Bulletin Output
    SendSpecialMessage      = true, -- Non-intrusive Special Message log entry on each tick
    ShowModalDialog         = false, -- Set true to pause & pop a modal HTML dialog each tick
    BulletinTitle           = "METOC COMMAND — METEOROLOGICAL DISPATCH",

    -- GLOBAL BASELINE WEATHER (Used everywhere outside CEZs — Atlantic, Gulf of Cadiz, Canaries)
    Global                  = {
        id                 = "global",
        name               = "Atlantic & Approaches (Global)",
        temp               = { min = 16, max = 22 },  -- Mid-Oct mild Atlantic air
        clouds             = { min = 0.2, max = 0.7 }, -- Variable Atlantic cloud decks
        rain               = { min = 0, max = 14 },   -- Occasional showers
        seaState           = { min = 2, max = 5 },    -- Atlantic swell (SS 2-5)
        driftChance        = 55,
        stormChance        = 10,                      -- Occasional autumn Atlantic frontal gale (~34%/day at 6h ticks)
        stormDurationTicks = { 1, 3 },
        stormWeather       = {
            temp     = { min = 13, max = 18 },
            clouds   = { min = 0.8, max = 1.0 },
            rain     = { min = 18, max = 42 },
            seaState = { min = 6, max = 8 },
        },
    },

    -- REGIONAL CUSTOM ENVIRONMENT ZONES (Mid-October Western Med & Iberia/Maghreb)
    -- Evaluated in order; native CMO Custom Environment Zones override Global inside their polygons.
    Zones                   = {
        {
            id                 = "spain",
            name               = "Iberian Peninsula (Spain)",
            cmoZone            = "CEZ_SPAIN",
            temp               = { min = 12, max = 21 },
            clouds             = { min = 0.1, max = 0.7 },
            rain               = { min = 0, max = 12 },
            seaState           = { min = 1, max = 3 },
            driftChance        = 50,
            stormChance        = 8,
            stormDurationTicks = { 1, 2 },
            stormWeather       = {
                temp     = { min = 9, max = 15 },
                clouds   = { min = 0.8, max = 1.0 },
                rain     = { min = 16, max = 38 },
                seaState = { min = 3, max = 5 },
            },
        },
        {
            id                 = "med",
            name               = "Alboran Sea & Western Med",
            cmoZone            = "CEZ_MED",
            temp               = { min = 17, max = 23 },
            clouds             = { min = 0.1, max = 0.6 },
            rain               = { min = 0, max = 10 },
            seaState           = { min = 1, max = 4 },
            driftChance        = 55,
            stormChance        = 10, -- Mediterranean autumn squall / gale (~34%/day at 6h ticks)
            stormDurationTicks = { 1, 3 },
            stormWeather       = {
                temp     = { min = 14, max = 19 },
                clouds   = { min = 0.7, max = 1.0 },
                rain     = { min = 15, max = 36 },
                seaState = { min = 5, max = 7 },
            },
        },
        {
            id                 = "algmor",
            name               = "Maghreb (Morocco & Algeria)",
            cmoZone            = "CEZ_ALGMOR",
            temp               = { min = 18, max = 27 },
            clouds             = { min = 0.0, max = 0.4 },
            rain               = { min = 0, max = 6 },
            seaState           = { min = 1, max = 3 },
            driftChance        = 45,
            stormChance        = 5,
            stormDurationTicks = { 1, 2 },
            stormWeather       = {
                temp     = { min = 15, max = 21 },
                clouds   = { min = 0.6, max = 0.9 },
                rain     = { min = 10, max = 26 },
                seaState = { min = 3, max = 5 },
            },
        },
    },
}

-- ==============================================================================
-- 2. SANDBOX-SAFE HELPERS & GEOMETRY
-- ==============================================================================
local STATE_KEY   = "DWE_STATE"
local HELD_KEY    = "DWE_HELD_AC"
local ZONE_CACHE  = {} -- [zoneId] = { obj = CMO__Zone, poly = { verts, minLat..maxLon } }

local function SafeField(obj, fieldName, fallback)
    if obj == nil then return fallback end
    local ok, val = pcall(function() return obj[fieldName] end)
    if ok and val ~= nil and val ~= "" then
        return val
    end
    return fallback
end

local function ParseBoolKey(key)
    local ok, val = pcall(ScenEdit_GetKeyValue, key)
    if not ok or val == nil or val == "" then return nil end
    local s = tostring(val):lower()
    if s == "true" or s == "1" or s == "yes" then return true end
    if s == "false" or s == "0" or s == "no" then return false end
    return nil
end

local function IsDevMode()
    local own = ParseBoolKey(DWE_CONFIG.DevModeKey)
    if own ~= nil then return own end
    local shared = ParseBoolKey("DEV_MODE")
    if shared ~= nil then return shared end
    return ParseBoolKey("NSAP_DEV_MODE") == true
end

local function Log(msg, isImportant)
    if isImportant or IsDevMode() then
        print("[DWE " .. DWE.VERSION .. "] " .. tostring(msg))
    end
end

local function Clamp(val, minVal, maxVal)
    if val < minVal then return minVal end
    if val > maxVal then return maxVal end
    return val
end

local function Round1(val)
    return math.floor(val * 10 + 0.5) / 10
end

local function GetCfg(key, defaultVal)
    local ok, v = pcall(ScenEdit_GetKeyValue, key)
    if ok and v and v ~= "" then
        if type(defaultVal) == "boolean" then
            local lv = tostring(v):lower()
            if lv == "true" or lv == "1" then return true end
            if lv == "false" or lv == "0" then return false end
        elseif type(defaultVal) == "number" then
            local num = tonumber(v)
            if num then return num end
        elseif type(defaultVal) == "string" then
            return tostring(v)
        end
    end
    return defaultVal
end

local function GetPlayerSide()
    local cfgSide = DWE_CONFIG.PlayerSide
    if cfgSide and cfgSide ~= "" and cfgSide:upper() ~= "AUTO" then
        return cfgSide
    end
    local ok, pSide = pcall(ScenEdit_PlayerSide)
    if ok and pSide and pSide ~= "" and pSide ~= "Unknown" then
        return tostring(pSide)
    end
    return nil
end

local function GetSideUnitsBy(sideObj, domain)
    if not sideObj or not sideObj.unitsBy then return {} end
    local ok3, res3 = pcall(function() return sideObj:unitsBy(domain, nil, nil) end)
    if ok3 and type(res3) == "table" then return res3 end
    local ok1, res1 = pcall(function() return sideObj:unitsBy(domain) end)
    if ok1 and type(res1) == "table" then return res1 end
    return {}
end

local function GetWeatherBounds(zone)
    local tMin = (zone.temp and zone.temp.min) or 10
    local tMax = (zone.temp and zone.temp.max) or 25
    local cMin = Clamp((zone.clouds and zone.clouds.min) or 0.0, 0.0, 1.0)
    local cMax = Clamp((zone.clouds and zone.clouds.max) or 1.0, cMin, 1.0)
    local rMin = Clamp((zone.rain and zone.rain.min) or 0, 0, 50)
    local rMax = Clamp((zone.rain and zone.rain.max) or 50, rMin, 50)
    local sMin = Clamp(math.floor((zone.seaState and zone.seaState.min) or 0), 0, 9)
    local sMax = Clamp(math.floor((zone.seaState and zone.seaState.max) or 9), sMin, 9)
    return {
        temp     = { min = tMin, max = math.max(tMin, tMax) },
        clouds   = { min = cMin, max = cMax },
        rain     = { min = rMin, max = rMax },
        seaState = { min = sMin, max = sMax },
    }
end

-- ==============================================================================
-- 3. NATIVE CMO ZONE HYDRATION & POLYGON CACHE
-- ==============================================================================
local ZONE_KINDS = {
    { prop = "customenvironmentzones", getter = "getcustomenvironmentzone" },
    { prop = "standardzones",          getter = "getstandardzone" },
    { prop = "exclusionzones",         getter = "getexclusionzone" },
    { prop = "nonavzones",             getter = "getnonavzone" },
}

local function ExtractZonePolygon(sideObj, sideName, zoneObj)
    if zoneObj == nil then return nil end
    local area = SafeField(zoneObj, "area", nil) or SafeField(zoneObj, "Area", nil)
    if area == nil then return nil end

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

    local verts = {}
    local minLat, maxLat, minLon, maxLon = 90, -90, 180, -180
    pcall(function()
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

    if #verts < 3 then return nil end
    return { verts = verts, minLat = minLat, maxLat = maxLat, minLon = minLon, maxLon = maxLon }
end

local function FindCMOZoneOnSide(sideName, zoneIdentifier)
    if not sideName or sideName == "" then return nil, nil end
    local okS, sideObj = pcall(VP_GetSide, { side = sideName })
    if not okS or not sideObj then return nil, nil end

    local targetLower = tostring(zoneIdentifier):match("^%s*(.-)%s*$"):lower()
    for _, kind in ipairs(ZONE_KINDS) do
        local list = SafeField(sideObj, kind.prop, nil)
        if type(list) == "table" then
            for _, stub in ipairs(list) do
                local zDesc = tostring(SafeField(stub, "description", "")):match("^%s*(.-)%s*$"):lower()
                local zName = tostring(SafeField(stub, "name", "")):match("^%s*(.-)%s*$"):lower()
                local zGuid = SafeField(stub, "guid", nil)
                if zDesc == targetLower or zName == targetLower or (zGuid and tostring(zGuid):lower() == targetLower) then
                    local fullZone = stub
                    -- Hydrate lightweight stubs using sideObj:get*zone(guid); NLua CLR methods have type == "userdata"
                    if SafeField(sideObj, kind.getter, nil) ~= nil then
                        if zGuid then
                            local okZ, hz = pcall(function() return sideObj[kind.getter](sideObj, zGuid) end)
                            if okZ and hz ~= nil then fullZone = hz end
                        end
                        if fullZone == stub then
                            local okZ, hz = pcall(function() return sideObj[kind.getter](sideObj, zoneIdentifier) end)
                            if okZ and hz ~= nil then fullZone = hz end
                        end
                    end
                    return fullZone, ExtractZonePolygon(sideObj, sideName, fullZone)
                end
            end
        end
    end

    -- Direct getter fallback (supports name/description on getexclusionzone/getnonavzone)
    for _, kind in ipairs(ZONE_KINDS) do
        if SafeField(sideObj, kind.getter, nil) ~= nil then
            local okZ, hz = pcall(function() return sideObj[kind.getter](sideObj, zoneIdentifier) end)
            if okZ and hz ~= nil then
                return hz, ExtractZonePolygon(sideObj, sideName, hz)
            end
        end
    end

    return nil, nil
end

local function FindCMOZone(zoneIdentifier)
    if not zoneIdentifier or zoneIdentifier == "" then return nil, nil end

    local tried = {}
    local function trySide(sName)
        if not sName or sName == "" or tried[sName] then return nil, nil end
        tried[sName] = true
        return FindCMOZoneOnSide(sName, zoneIdentifier)
    end

    local zObj, poly = trySide(DWE_CONFIG.ZoneSide)
    if zObj then return zObj, poly end

    zObj, poly = trySide(GetPlayerSide())
    if zObj then return zObj, poly end

    local okSides, allSides = pcall(VP_GetSides)
    if okSides and type(allSides) == "table" then
        for _, s in ipairs(allSides) do
            local sName = SafeField(s, "name", tostring(s))
            zObj, poly = trySide(sName)
            if zObj then return zObj, poly end
        end
    end
    return nil, nil
end

local function IsPointInPolygon(lat, lon, poly)
    if not poly or not lat or not lon then return false end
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
        local denom = (yj - yi) ~= 0 and (yj - yi) or 1e-12
        if ((yi > lat) ~= (yj > lat)) and (lon < (xj - xi) * (lat - yi) / denom + xi) then
            inside = not inside
        end
        j = i
    end
    return inside
end

local function RefreshZoneCache()
    ZONE_CACHE = {}
    for _, zone in ipairs(DWE_CONFIG.Zones or {}) do
        if zone.cmoZone and zone.cmoZone ~= "" then
            local zObj, poly = FindCMOZone(zone.cmoZone)
            ZONE_CACHE[zone.id] = { obj = zObj, poly = poly }
            if zObj then
                Log(string.format("Cached CMO zone '%s' for '%s' (%d pts).",
                    zone.cmoZone, zone.id, poly and #poly.verts or 0), false)
            else
                Log(string.format("Notice: CMO zone '%s' for '%s' not found; using lat/lon bounds if defined.",
                    zone.cmoZone, zone.id), false)
            end
        end
    end
end

local function GetUnitZone(unit)
    local lat = tonumber(SafeField(unit, "latitude", nil))
    local lon = tonumber(SafeField(unit, "longitude", nil))
    if not (lat and lon) then
        return DWE_CONFIG.Global
    end

    for _, zone in ipairs(DWE_CONFIG.Zones or {}) do
        local cached = ZONE_CACHE[zone.id]
        if cached and cached.poly and IsPointInPolygon(lat, lon, cached.poly) then
            return zone
        end
        if zone.latMin and zone.latMax and zone.lonMin and zone.lonMax then
            if lat >= zone.latMin and lat <= zone.latMax and lon >= zone.lonMin and lon <= zone.lonMax then
                return zone
            end
        end
    end

    return DWE_CONFIG.Global
end

-- ==============================================================================
-- 4. SINGLE-KEY KVS PERSISTENCE (Zero-load() Pure Delimiter Serializer)
-- ==============================================================================
local function SanitizeId(s)
    return (tostring(s or ""):gsub("[|;]", "_"))
end

local function SeedZoneState(zone)
    local b = GetWeatherBounds(zone)
    return {
        temp     = math.floor((b.temp.min + b.temp.max) * 0.5 + 0.5),
        rain     = math.floor((b.rain.min + b.rain.max) * 0.5 + 0.5),
        clouds   = Round1((b.clouds.min + b.clouds.max) * 0.5),
        seaState = math.floor((b.seaState.min + b.seaState.max) * 0.5 + 0.5),
        stormRem = 0,
        inStorm  = false,
    }
end

local function SerializeState(state)
    local parts = { string.format("H|%d", state.tick or 0) }
    for zId, zs in pairs(state.zones or {}) do
        table.insert(parts, string.format("%s|%.0f|%.0f|%.1f|%d|%d|%s",
            SanitizeId(zId),
            zs.temp or 15,
            zs.rain or 0,
            zs.clouds or 0.3,
            math.floor(zs.seaState or 2),
            math.floor(zs.stormRem or 0),
            zs.inStorm and "1" or "0"))
    end
    return table.concat(parts, ";")
end

local function LoadState()
    local state = { tick = 0, zones = {} }
    local ok, raw = pcall(ScenEdit_GetKeyValue, STATE_KEY)
    if ok and type(raw) == "string" and raw ~= "" then
        for token in raw:gmatch("([^;]+)") do
            local tStr = token:match("^H|(%d+)$")
            if tStr then
                state.tick = tonumber(tStr) or 0
            else
                local id, t, r, c, ss, sr, ins = token:match("^([^|]+)|([^|]+)|([^|]+)|([^|]+)|([^|]+)|([^|]+)|([01])$")
                if id then
                    state.zones[id] = {
                        temp     = tonumber(t) or 15,
                        rain     = Clamp(tonumber(r) or 0, 0, 50),
                        clouds   = Clamp(tonumber(c) or 0.3, 0.0, 1.0),
                        seaState = Clamp(math.floor(tonumber(ss) or 2), 0, 9),
                        stormRem = math.max(0, math.floor(tonumber(sr) or 0)),
                        inStorm  = (ins == "1"),
                    }
                end
            end
        end
    end
    return state
end

local function SaveState(state)
    pcall(ScenEdit_SetKeyValue, STATE_KEY, SerializeState(state))
end

local function LoadHeldSet()
    local set = {}
    local ok, raw = pcall(ScenEdit_GetKeyValue, HELD_KEY)
    if ok and type(raw) == "string" and raw ~= "" then
        for guid in raw:gmatch("([^;]+)") do
            if guid ~= "" then set[guid] = true end
        end
    end
    return set
end

local function SaveHeldSet(set)
    local parts = {}
    for guid, flag in pairs(set or {}) do
        if flag then
            local clean = tostring(guid):gsub(";", "")
            table.insert(parts, clean)
        end
    end
    pcall(ScenEdit_SetKeyValue, HELD_KEY, table.concat(parts, ";"))
end

-- ==============================================================================
-- 5. WEATHER DRIFT, STORM FRONTS & CMO SYNC
-- ==============================================================================
local function ApplyCMOZoneWeather(zone, zs)
    if not (zone.cmoZone and zone.cmoZone ~= "") then return end
    local cached = ZONE_CACHE[zone.id]
    if not cached or not cached.obj then return end
    local okW, errW = pcall(function()
        cached.obj.weatherprofile = {
            temp       = math.floor(zs.temp),
            rainfall   = Clamp(math.floor(zs.rain), 0, 50),
            undercloud = Clamp(zs.clouds, 0.0, 1.0),
            seastate   = Clamp(math.floor(zs.seaState), 0, 9),
        }
    end)
    if okW then
        Log(string.format("Applied zone '%s' (.weatherprofile): Temp=%dC | Rain=%dmm/h | Clouds=%.1f | SS=%d",
            tostring(zone.cmoZone), math.floor(zs.temp), Clamp(math.floor(zs.rain), 0, 50),
            Clamp(zs.clouds, 0.0, 1.0), Clamp(math.floor(zs.seaState), 0, 9)), false)
    else
        Log(string.format("WARNING: Failed writing .weatherprofile on '%s': %s", tostring(zone.cmoZone), tostring(errW)), true)
    end
end

local function EnsureZoneState(state, zone)
    local zs = state.zones[zone.id]
    if not zs then
        zs = SeedZoneState(zone)
        state.zones[zone.id] = zs
    end
    return zs
end

local function UpdateZoneWeather(state, zone)
    local zs = EnsureZoneState(state, zone)
    local oldTemp = zs.temp
    local oldRain = zs.rain
    local oldClouds = zs.clouds
    local oldSS = zs.seaState
    local oldStorm = (zs.inStorm == true)
    local inStorm = false

    if zone.stormChance and zone.stormChance > 0 and zone.stormWeather then
        if zs.stormRem > 0 then
            zs.stormRem = zs.stormRem - 1
            inStorm = true
            Log(string.format("Zone '%s' storm active (%d tick(s) remaining).", zone.name, zs.stormRem), false)
        elseif math.random(1, 100) <= zone.stormChance then
            local dMin = (zone.stormDurationTicks and zone.stormDurationTicks[1]) or 1
            local dMax = (zone.stormDurationTicks and zone.stormDurationTicks[2]) or math.max(dMin, 2)
            local dur = math.random(dMin, math.max(dMin, dMax))
            zs.stormRem = math.max(0, dur - 1)
            inStorm = true
            Log(string.format("GALE WARNING: Storm front in '%s' (%d tick duration).", zone.name, dur), false)
        end
    end

    local profile = (inStorm and zone.stormWeather) and zone.stormWeather or zone
    local b = GetWeatherBounds(profile)
    local driftChance = zone.driftChance or 50

    if inStorm or math.random(1, 100) <= driftChance then
        zs.temp = math.floor(Clamp(zs.temp + math.random(-1, 1), b.temp.min, b.temp.max))
        zs.clouds = Clamp(Round1(zs.clouds + math.random(-1, 1) * 0.1), b.clouds.min, b.clouds.max)
        zs.rain = math.floor(Clamp(zs.rain + math.random(-5, 5), b.rain.min, b.rain.max))
        if zs.clouds < 0.3 then zs.rain = 0 end
        zs.seaState = Clamp(math.floor(zs.seaState + math.random(-1, 1)), b.seaState.min, b.seaState.max)
    end

    zs.inStorm = inStorm
    local stormTag = ""
    if inStorm and not oldStorm then stormTag = " [STORM START]"
    elseif not inStorm and oldStorm then stormTag = " [STORM END]"
    elseif inStorm then stormTag = " [STORM]" end

    local changed = (zs.temp ~= oldTemp) or (zs.rain ~= oldRain)
        or (zs.clouds ~= oldClouds) or (zs.seaState ~= oldSS) or (inStorm ~= oldStorm)
    if changed then
        Log(string.format("Weather changed [%s]: Temp %d->%dC | Rain %d->%dmm/h | Cloud %.1f->%.1f | SS %d->%d%s",
            tostring(zone.name), math.floor(oldTemp), math.floor(zs.temp),
            math.floor(oldRain), math.floor(zs.rain), oldClouds, zs.clouds,
            math.floor(oldSS), math.floor(zs.seaState), stormTag), false)
    else
        Log(string.format("Weather steady [%s]: %dC | %dmm/h | %.1f cloud | SS %d%s",
            tostring(zone.name), math.floor(zs.temp), math.floor(zs.rain),
            zs.clouds, math.floor(zs.seaState), stormTag), false)
    end

    ApplyCMOZoneWeather(zone, zs)
    return zs
end

local function ResolveSyncWeather(zoneStates)
    local syncWeather = zoneStates["global"]
    local syncName = DWE_CONFIG.Global.name

    local syncTarget = DWE_CONFIG.EngineSyncZone
    if syncTarget and syncTarget ~= "" then
        local targetLower = tostring(syncTarget):lower()
        for _, zone in ipairs(DWE_CONFIG.Zones or {}) do
            if tostring(zone.id):lower() == targetLower or tostring(zone.name):lower() == targetLower then
                syncWeather = zoneStates[zone.id] or syncWeather
                syncName = zone.name
                return syncWeather, syncName
            end
        end
    end

    return syncWeather, syncName
end

local function PushEngineWeather(syncWeather, syncName)
    if not syncWeather then return end
    local temp = math.floor(syncWeather.temp)
    local rain = Clamp(math.floor(syncWeather.rain), 0, 50)
    local clouds = Clamp(syncWeather.clouds, 0.0, 1.0)
    local seaState = Clamp(math.floor(syncWeather.seaState), 0, 9)

    pcall(ScenEdit_SetWeather, temp, rain, clouds, seaState)
    Log(string.format("CMO Weather Sync [%s]: Temp=%dC | Rain=%dmm/h | Clouds=%.1f | SS=%d",
        tostring(syncName), temp, rain, clouds, seaState), false)
end

-- ==============================================================================
-- 6. TACTICAL FLIGHT DECK LAUNCH LIMITS (Manned & Shipborne UAVs)
-- ==============================================================================
local function CollectShipEmbarkedAirGuids(ship)
    local out, seen = {}, {}
    local function addGuid(g)
        if type(g) == "string" and #g > 8 and not seen[g] then
            seen[g] = true
            table.insert(out, g)
        end
    end

    local embarked = SafeField(ship, "embarkedUnits", nil)
    if type(embarked) == "table" then
        local airList = SafeField(embarked, "Aircraft", nil) or SafeField(embarked, "aircraft", nil)
        if type(airList) == "table" then
            for k, v in pairs(airList) do
                if type(v) == "table" then addGuid(SafeField(v, "guid", nil))
                else addGuid(v); addGuid(k) end
            end
        end
    end

    if #out == 0 then
        local assigned = SafeField(ship, "assignedUnits", nil)
        if type(assigned) == "table" then
            local airList = SafeField(assigned, "Aircraft", nil) or SafeField(assigned, "aircraft", nil)
            if type(airList) == "table" then
                for k, v in pairs(airList) do
                    if type(v) == "table" then addGuid(SafeField(v, "guid", nil))
                    else addGuid(v); addGuid(k) end
                end
            end
        end
    end
    return out
end

local function EnforceFlightDeckLimits(zoneStates)
    if not DWE_CONFIG.EnforceFlightDeckLimits then return end
    local playerSide = GetPlayerSide()
    if not playerSide then return end

    local okS, sideObj = pcall(VP_GetSide, { side = playerSide })
    if not okS or not sideObj then return end

    local heldSet = LoadHeldSet()
    local nextHeld = {}
    local groundedCount, restoredCount = 0, 0
    local holdMinutes = math.max(30, math.floor((DWE_CONFIG.TickIntervalHours or 6) * 60))

    for _, desc in ipairs(GetSideUnitsBy(sideObj, "Ship")) do
        local okSh, ship = pcall(ScenEdit_GetUnit, { guid = desc.guid })
        if okSh and ship then
            local acGuids = CollectShipEmbarkedAirGuids(ship)
            if #acGuids > 0 then
                local zone = GetUnitZone(ship)
                local zs = zoneStates[zone.id] or zoneStates["global"]
                local localSS = zs and zs.seaState or 2

                for _, acGuid in ipairs(acGuids) do
                    local okAc, ac = pcall(ScenEdit_GetUnit, { guid = acGuid })
                    if okAc and ac then
                        -- Only restrict aircraft physically hosted on the ship (never airborne units)
                        local hostFac = SafeField(ac, "hostFacility", nil)
                        local isOp = SafeField(ac, "isOperating", nil)
                        if hostFac ~= nil or isOp == false then
                            local classStr = tostring(SafeField(ac, "classname", "") or SafeField(ac, "name", "")):upper()
                            local isUAV = (classStr:find("UAV", 1, true) ~= nil
                                or classStr:find("UAS", 1, true) ~= nil
                                or classStr:find("SKELDAR", 1, true) ~= nil
                                or classStr:find("FIRES", 1, true) ~= nil)
                            local maxSS = isUAV and (DWE_CONFIG.UAVFlightSeaStateMax or 7)
                                or (DWE_CONFIG.MannedFlightSeaStateMax or 5)
                            local wasHeld = heldSet[acGuid] == true

                            if localSS > maxSS then
                                local rtV = tonumber(SafeField(ac, "readytime_v", nil))
                                local rtS = tostring(SafeField(ac, "readytime", ""))
                                local condS = tostring(SafeField(ac, "condition", "")):lower()
                                local isReady = (rtV ~= nil and rtV <= 0)
                                    or (rtS == "0" or rtS == "00:00:00" or rtS == "ready")
                                    or (condS == "ready")
                                if isReady or wasHeld then
                                    pcall(ScenEdit_SetUnit, { guid = acGuid, TimeToReady_Minutes = holdMinutes })
                                    nextHeld[acGuid] = true
                                    groundedCount = groundedCount + 1
                                end
                            elseif wasHeld then
                                pcall(ScenEdit_SetUnit, { guid = acGuid, TimeToReady_Minutes = 0 })
                                restoredCount = restoredCount + 1
                            end
                        end
                    end
                end
            end
        end
    end

    SaveHeldSet(nextHeld)
    if groundedCount > 0 or restoredCount > 0 then
        Log(string.format("Flight Deck Ops: %d held by sea state, %d cleared.", groundedCount, restoredCount), false)
    end
end

-- ==============================================================================
-- 7. METOC HTML DISPATCH BULLETIN
-- ==============================================================================
local function GetSeaStateDescriptor(ss)
    if ss <= 1 then return "Calm / Rippled"
    elseif ss == 2 then return "Smooth Wavelets (0.5m)"
    elseif ss == 3 then return "Slight Seas (1.0m)"
    elseif ss == 4 then return "Moderate Swell (2.0m)"
    elseif ss == 5 then return "Rough Seas (3.0m)"
    elseif ss == 6 then return "Very Rough (4.0m)"
    elseif ss == 7 then return "High Seas (6.0m)"
    elseif ss == 8 then return "Very High / Gale (9.0m)"
    else return "Violent Storm (11m+)"
    end
end

local function BuildBulletinHTML(tickCount, zoneStates)
    local scenarioHour = math.max(0, tickCount) * (DWE_CONFIG.TickIntervalHours or 6)
    local scenarioDay = math.floor(scenarioHour / 24) + 1

    local timeStr = nil
    pcall(function()
        local curTime = ScenEdit_CurrentTime()
        if curTime and curTime > 0 then
            timeStr = os.date("!%H:%MZ", curTime)
        end
    end)
    if not timeStr or timeStr == "" then
        timeStr = string.format("T+%02dH ZULU", scenarioHour)
    end

    local displayList = {}
    for _, z in ipairs(DWE_CONFIG.Zones or {}) do
        table.insert(displayList, z)
    end
    table.insert(displayList, DWE_CONFIG.Global)

    local rows = {}
    for _, zone in ipairs(displayList) do
        local zs = zoneStates[zone.id]
        if zs then
            local badge = "<span style='color:#00e676; font-weight:bold;'>OPS NORMAL</span>"
            if zs.seaState >= (DWE_CONFIG.UAVFlightSeaStateMax or 7) + 1 then
                badge = "<span style='color:#ff5252; font-weight:bold;'>ALL DECK OPS CEASED</span>"
            elseif zs.seaState >= (DWE_CONFIG.MannedFlightSeaStateMax or 5) + 1 then
                badge = "<span style='color:#ffab00; font-weight:bold;'>MANNED OPS SUSPENDED</span>"
            elseif zs.seaState >= (DWE_CONFIG.MannedFlightSeaStateMax or 5) then
                badge = "<span style='color:#ffd740; font-weight:bold;'>MARGINAL / SWELL</span>"
            end

            local ssColor = "#00e676"
            if zs.seaState >= 7 then ssColor = "#ff5252"
            elseif zs.seaState >= 5 then ssColor = "#ffab00" end

            local stormNotice = zs.inStorm and " <b style='color:#ff5252;'>[STORM FRONT]</b>" or ""
            table.insert(rows, string.format([[
                <tr style='border-bottom: 1px solid #334155;'>
                    <td style='padding: 8px 10px; font-weight: bold; color: #f1f5f9;'>%s%s</td>
                    <td style='padding: 8px 10px; text-align: center; color: %s; font-weight: bold;'>SS %d (%s)</td>
                    <td style='padding: 8px 10px; text-align: center;'>%d &deg;C</td>
                    <td style='padding: 8px 10px; text-align: center;'>%d mm/h</td>
                    <td style='padding: 8px 10px; text-align: center;'>%d %%</td>
                    <td style='padding: 8px 10px; text-align: right;'>%s</td>
                </tr>
            ]], tostring(zone.name), stormNotice, ssColor, zs.seaState,
                GetSeaStateDescriptor(zs.seaState), math.floor(zs.temp), math.floor(zs.rain),
                math.floor(zs.clouds * 100), badge))
        end
    end

    local titleText = tostring(DWE_CONFIG.BulletinTitle or "METOC COMMAND — METEOROLOGICAL DISPATCH")
    return string.format([[
<div style='background: #0f172a; color: #e2e8f0; font-family: "Segoe UI", Arial, sans-serif; padding: 18px; border-radius: 8px; border: 1px solid #334155; line-height: 1.5; max-width: 900px;'>
    <div style='display: flex; justify-content: space-between; align-items: center; border-bottom: 2px solid #38bdf8; padding-bottom: 10px; margin-bottom: 15px;'>
        <div style='font-size: 17px; font-weight: bold; color: #ffffff; letter-spacing: 0.5px;'>%s</div>
        <div style='font-size: 13px; font-weight: bold; color: #94a3b8;'>DAY %d &bull; %s</div>
    </div>
    <table style='width: 100%%; border-collapse: collapse; font-size: 13px; margin-bottom: 14px;'>
        <thead>
            <tr style='background: #1e293b; color: #94a3b8; text-transform: uppercase; font-size: 11px;'>
                <th style='padding: 8px 10px; text-align: left;'>Zone</th>
                <th style='padding: 8px 10px; text-align: center;'>Sea State</th>
                <th style='padding: 8px 10px; text-align: center;'>Temp</th>
                <th style='padding: 8px 10px; text-align: center;'>Precip</th>
                <th style='padding: 8px 10px; text-align: center;'>Cloud</th>
                <th style='padding: 8px 10px; text-align: right;'>Deck Status</th>
            </tr>
        </thead>
        <tbody>%s</tbody>
    </table>
    <div style='background: #1e293b; border-left: 4px solid #38bdf8; padding: 9px 12px; font-size: 12px; color: #cbd5e1;'>
        <b style='color: #38bdf8;'>FLIGHT DECK LIMITS:</b> Shipborne manned ops suspend at Sea State &gt; %d; UAV ops suspend at Sea State &gt; %d.
    </div>
</div>
    ]], titleText, scenarioDay, timeStr, table.concat(rows, ""),
        DWE_CONFIG.MannedFlightSeaStateMax or 5, DWE_CONFIG.UAVFlightSeaStateMax or 7)
end

local function DispatchBulletin(tickCount, zoneStates, forceModal)
    if not forceModal and not DWE_CONFIG.ShowModalDialog and not DWE_CONFIG.SendSpecialMessage then
        return
    end
    local html = BuildBulletinHTML(tickCount, zoneStates)
    local title = tostring(DWE_CONFIG.BulletinTitle or "METOC COMMAND — METEOROLOGICAL DISPATCH")

    if forceModal or DWE_CONFIG.ShowModalDialog then
        pcall(function()
            UI_CallAdvancedHTMLDialog(title, html, { "Acknowledge" })
        end)
    end
    if not forceModal and DWE_CONFIG.SendSpecialMessage then
        local cfgSide = DWE_CONFIG.PlayerSide
        local isExplicit = (type(cfgSide) == "string" and cfgSide ~= "" and cfgSide:upper() ~= "AUTO")
        local playerSide = GetPlayerSide()
        local ok = false
        if playerSide then
            ok = pcall(ScenEdit_SpecialMessage, playerSide, html)
        end
        if not ok and not isExplicit then
            pcall(ScenEdit_SpecialMessage, "playerside", html)
        end
    end
end

-- ==============================================================================
-- 8. PUBLIC API & MASTER LIFECYCLE
-- ==============================================================================
function DWE.SetDevMode(enabled)
    local val = enabled and "true" or "false"
    pcall(ScenEdit_SetKeyValue, DWE_CONFIG.DevModeKey, val)
    print("[DWE " .. DWE.VERSION .. "] DevMode = " .. val)
end

function DWE.RefreshZones()
    RefreshZoneCache()
end

function DWE.Status()
    local state = LoadState()
    EnsureZoneState(state, DWE_CONFIG.Global)
    for _, z in ipairs(DWE_CONFIG.Zones or {}) do
        EnsureZoneState(state, z)
    end
    print("=================================================================")
    print(string.format("[DWE %s] Tick=%d | Enabled=%s | Zones=%d | DeckLimits=%s",
        DWE.VERSION, state.tick or 0, tostring(GetCfg("DWE_CONFIG_ENABLED", DWE_CONFIG.Enabled)),
        #(DWE_CONFIG.Zones or {}), tostring(DWE_CONFIG.EnforceFlightDeckLimits)))
    local all = { DWE_CONFIG.Global }
    for _, z in ipairs(DWE_CONFIG.Zones or {}) do table.insert(all, z) end
    for _, z in ipairs(all) do
        local zs = state.zones[z.id]
        if zs then
            print(string.format("  - %s (%s): %dC | %dmm/h | %.1f cloud | SS %d%s",
                tostring(z.name), tostring(z.id), math.floor(zs.temp), math.floor(zs.rain),
                zs.clouds, math.floor(zs.seaState), zs.inStorm and " [STORM]" or ""))
        end
    end
    print("=================================================================")
end

function DWE.Reset()
    pcall(ScenEdit_SetKeyValue, STATE_KEY, "")
    pcall(ScenEdit_SetKeyValue, HELD_KEY, "")
    print("[DWE " .. DWE.VERSION .. "] Reset KVS state and flight deck holds.")
end

function DWE.Init()
    RefreshZoneCache()
    local state = LoadState()
    local changed = false
    if not state.zones[DWE_CONFIG.Global.id] then
        EnsureZoneState(state, DWE_CONFIG.Global)
        changed = true
    end
    for _, zone in ipairs(DWE_CONFIG.Zones or {}) do
        if not state.zones[zone.id] then
            EnsureZoneState(state, zone)
            changed = true
        end
    end
    if changed then
        SaveState(state)
        local syncWeather, syncName = ResolveSyncWeather(state.zones)
        PushEngineWeather(syncWeather, syncName)
        for _, zone in ipairs(DWE_CONFIG.Zones or {}) do
            ApplyCMOZoneWeather(zone, state.zones[zone.id])
        end
        Log("Initialized baseline weather state.", true)
    end
end

function DWE.ShowBulletin()
    local state = LoadState()
    EnsureZoneState(state, DWE_CONFIG.Global)
    for _, z in ipairs(DWE_CONFIG.Zones or {}) do EnsureZoneState(state, z) end
    DispatchBulletin(state.tick or 0, state.zones, true)
end

function DWE.Run()
    if not GetCfg("DWE_CONFIG_ENABLED", DWE_CONFIG.Enabled) then return end
    if #(DWE_CONFIG.Zones or {}) > 0 and next(ZONE_CACHE) == nil then
        RefreshZoneCache()
    end

    local state = LoadState()
    state.tick = (state.tick or 0) + 1

    UpdateZoneWeather(state, DWE_CONFIG.Global)
    for _, zone in ipairs(DWE_CONFIG.Zones or {}) do
        UpdateZoneWeather(state, zone)
    end

    SaveState(state)

    local syncWeather, syncName = ResolveSyncWeather(state.zones)
    PushEngineWeather(syncWeather, syncName)

    local okDeck, errDeck = pcall(EnforceFlightDeckLimits, state.zones)
    if not okDeck then
        Log("Flight deck warning: " .. tostring(errDeck), true)
    end

    local okMsg, errMsg = pcall(DispatchBulletin, state.tick, state.zones, false)
    if not okMsg then
        Log("Bulletin warning: " .. tostring(errMsg), true)
    end
    Log(string.format("Tick #%d complete.", state.tick), false)
end

-- Auto-initialize when loaded via "Scenario is Loaded" or Console
DWE.Init()
