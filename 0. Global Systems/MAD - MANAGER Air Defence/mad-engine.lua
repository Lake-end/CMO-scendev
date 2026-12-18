-- ==============================================================================
-- MAD: MANAGER — AIR DEFENCE (KISS ARCHITECTURE)
-- ENGINE & PORTABLE CONFIGURATION v2
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Target Environment : Command: Modern Operations (CMO) Build v1.06+ / DB3K v519+
-- Design Philosophy  : KISS — Single self-contained script, 1 lightweight
--                      30-second native ticker with internal tiering and
--                      zero-lag caching, zero cross-subsystem coupling,
--                      100% Steam Workshop & scenario-portable.
--
-- Features:
--   1. Multi-Side Support (e.g. Algeria & Morocco in Entre dos Tierras).
--   2. Pillar 1 (Coordinated IADS Radar Blinking): Sector EW radars rotate on
--      randomized timers with instant dead-radar failover. If Sector C2 is
--      destroyed, surviving radars fall back to uncoordinated AUTONOMOUS_BLINK.
--   3. Pillar 2 (Stay-in-Place SAM Ambushes): Batteries stay Radar=Passive &
--      WCS=Hold until hostile aircraft enter NEZ/ambush range, snap HOT for an
--      engagement window, then go dark in place (no buggy ground movement).
--   4. Pillar 3 (Clutter-Hidden Pop-Up SAMs): Concealed SHORAD/MRAD sites exist
--      only in config until hostile aircraft enter pop-up range, then spawn via
--      ScenEdit_AddUnit and join the permanent stay-in-place ambush lifecycle.
--   5. Pillar 4 (Two-Node Sustainment): Destroyed SAMs/EW radars respawn via a
--      fixed 5-hour timer at an automatic 2-5 NM dry-land offset while >= 1
--      Logistics Hub and ReservePool remain. Low-ammo SAMs rearm on a fixed
--      2-hour unlimited timer while >= 1 Logistics Hub lives.
--
-- Editor Wiring:
--   * Event 1 ("Scenario is Loaded", Repeatable): Load/paste mad-engine.lua
--   * Event 2 ("Regular Time: 30 Seconds", Repeatable):
--       if MAD and MAD.Tick then MAD.Tick() end
-- ==============================================================================

MAD = MAD or {}
MAD.VERSION = "v2"

-- ==============================================================================
-- 1. PORTABLE CONFIGURATION (Edit this section per scenario)
-- ==============================================================================
local MAD_CONFIG = {
    TickIntervalSec             = 30,             -- Match native CMO Regular Time trigger (30s recommended)
    RotationCheckSec            = 300,            -- Sector radar blinking & C2 audit cadence (5 min)
    SustainmentCheckSec         = 900,            -- Logistics, 5h replacements & 2h rearming cadence (15 min)
    DevModeKey                  = "MAD_DEV_MODE", -- Toggle via MAD.SetDevMode(true)
    VerboseLog                  = false,          -- Always print event logs even outside DevMode
    DefaultReplaceDelayMin      = 300,            -- Fixed 5-hour replacement timer (minutes)
    DefaultResupplyDelayMin     = 120,            -- Fixed 2-hour rearming timer (minutes)
    DefaultResupplyThresholdPct = 0.25,           -- Queue rearming when primary SAM ammo <= 25%
    ReplaceOffsetMinNM          = 2.0,            -- Min NM dry-land offset from destroyed site
    ReplaceOffsetMaxNM          = 5.0,            -- Max NM dry-land offset from destroyed site
    MaxContactAgeSec            = 600,            -- Ignore air contacts older than 10 minutes
    MaxNodeDamagePct            = 50,             -- C2 / Logistics Hub considered offline above 50% damage
    DefaultEngageWindowSec      = 90,             -- How long an ambush SAM radiates/engages once triggered
    DefaultCooldownSec          = 360,            -- How long an ambush SAM stays dark after firing (6 min)

    -- Configure one entry per AI side you want MAD to manage.
    -- Leave Sides empty or set Enabled = false until unit names/DBIDs match your scenario.
    Sides = {
        ["Algeria"] = {
            Enabled = false, -- Set true once unit names match your scenario

            -- Infrastructure Target Type 1: Command Centers (C2)
            -- Destroying all C2 nodes in a sector forces AUTONOMOUS_BLINK & short local ambush wake.
            CommandCenters = {
                -- { name = "Algiers IADS SOC", sector = "CENTER" },
                -- { name = "Oran Sector C2",   sector = "WEST" },
            },

            -- Infrastructure Target Type 2: Logistics Hubs
            -- At least 1 alive hub (< MaxNodeDamagePct) is required for 5h replacements & 2h rearming.
            LogisticsHubs = {
                -- { name = "Bousfer AD Logistics Depot" },
            },

            -- Finite attrition reserve counts consumed by 5-hour replacements
            ReservePools = {
                S300_RESERVE = 1,
                BUK_RESERVE  = 2,
                TOR_RESERVE  = 2,
                EW_RESERVE   = 2,
            },

            -- Sector EW radar rotation groups
            Sectors = {
                -- {
                --     id               = "WEST",
                --     activeEWCount    = 1,
                --     rotateMinMinutes = 12,
                --     rotateMaxMinutes = 25,
                --     ewRadars         = {
                --         { unitName = "Oran EW #1",    replacementPool = "EW_RESERVE" },
                --         { unitName = "Tlemcen EW #2", replacementPool = "EW_RESERVE" },
                --     },
                -- },
            },

            -- Map-placed SAM batteries held dark in ambush posture until triggered
            AmbushSites = {
                -- {
                --     id               = "ORAN_BUK",
                --     unitName         = "Oran SA-17 Buk-M2E Bn",
                --     sector           = "WEST",
                --     ambushRangeNM    = 22,    -- Cue range via IADS contacts when sector C2 alive
                --     localWakeRangeNM = 12,    -- Short self-defense cue range if sector C2 dead
                --     minAltFt         = 300,
                --     maxAltFt         = 60000,
                --     engageWindowSec  = 90,
                --     cooldownSec      = 360,
                --     ignoreWeapons    = true,  -- Ignore missile/decoy tracks when classified
                --     replacementPool  = "BUK_RESERVE",
                -- },
            },

            -- Clutter-hidden small/medium SAMs (not placed on editor map; spawn when triggered, stay permanently)
            HiddenSites = {
                -- {
                --     id              = "ORAN_TOR_POPUP_1",
                --     name            = "Concealed Tor-M2E #1",
                --     dbid            = 0,     -- Exact DB3K Facility DBID
                --     lat             = 35.720,
                --     lon             = -0.540,
                --     sector          = "WEST",
                --     cueMode         = "LOCAL_PROXIMITY", -- "LOCAL_PROXIMITY" or "SIDE_CONTACTS"
                --     triggerRangeNM  = 9,
                --     minAltFt        = 100,
                --     maxAltFt        = 25000,
                --     engageWindowSec = 90,
                --     cooldownSec     = 300,
                --     replacementPool = "TOR_RESERVE",
                -- },
            },
        },

        ["Morocco"] = {
            Enabled        = false,
            CommandCenters = {},
            LogisticsHubs  = {},
            ReservePools   = {},
            Sectors        = {},
            AmbushSites    = {},
            HiddenSites    = {},
        },
    },
}

-- ==============================================================================
-- 2. PURE LUA 5.4 / CMO SANDBOX HELPERS
-- ==============================================================================
local M_TO_FT = 3.28084

local function SafeField(obj, fieldName, fallback)
    if obj == nil then return fallback end
    local ok, val = pcall(function() return obj[fieldName] end)
    if ok and val ~= nil and val ~= "" then
        return val
    end
    return fallback
end

local atan2 = SafeField(math, "atan2", nil) or math.atan

local function Now()
    local ok, t = pcall(ScenEdit_CurrentTime)
    if ok and type(t) == "number" then return t end
    return 0
end

local function IsDevMode()
    local ok, val = pcall(ScenEdit_GetKeyValue, MAD_CONFIG.DevModeKey)
    if not ok or val == nil then return false end
    local s = tostring(val):lower()
    return (s == "true" or s == "1" or s == "yes")
end

local function Log(msg, isImportant)
    if isImportant or MAD_CONFIG.VerboseLog or IsDevMode() then
        print("[MAD " .. MAD.VERSION .. "] " .. tostring(msg))
    end
end

local function RandRange(minVal, maxVal)
    if maxVal <= minVal then return minVal end
    return minVal + math.random() * (maxVal - minVal)
end

local function RandInt(minVal, maxVal)
    if maxVal <= minVal then return minVal end
    return math.random(minVal, maxVal)
end

local function DistNM(lat1, lon1, lat2, lon2)
    if not (lat1 and lon1 and lat2 and lon2) then return 999999 end
    local rLat1, rLon1 = math.rad(lat1), math.rad(lon1)
    local rLat2, rLon2 = math.rad(lat2), math.rad(lon2)
    local dLat = rLat2 - rLat1
    local dLon = rLon2 - rLon1
    local a = math.sin(dLat / 2) ^ 2 + math.cos(rLat1) * math.cos(rLat2) * (math.sin(dLon / 2) ^ 2)
    if a > 1 then a = 1 elseif a < 0 then a = 0 end
    local c = 2 * atan2(math.sqrt(a), math.sqrt(1 - a))
    return 3440.065 * c
end

local function DestinationPoint(latDeg, lonDeg, bearingDeg, distNM)
    local R = 3440.065
    local brg = math.rad(bearingDeg)
    local lat1 = math.rad(latDeg)
    local lon1 = math.rad(lonDeg)
    local angDist = distNM / R
    local lat2 = math.asin(math.sin(lat1) * math.cos(angDist) + math.cos(lat1) * math.sin(angDist) * math.cos(brg))
    local lon2 = lon1 + atan2(
        math.sin(brg) * math.sin(angDist) * math.cos(lat1),
        math.cos(angDist) - math.sin(lat1) * math.sin(lat2)
    )
    local degLat = math.deg(lat2)
    local degLon = math.deg(lon2)
    if degLon > 180 then degLon = degLon - 360 end
    if degLon < -180 then degLon = degLon + 360 end
    return degLat, degLon
end

local function FindDryLandOffset(origLat, origLon, minNM, maxNM)
    if not (origLat and origLon) then return origLat, origLon end
    for _ = 1, 16 do
        local brg = RandRange(0, 360)
        local dist = RandRange(minNM, maxNM)
        local lat, lon = DestinationPoint(origLat, origLon, brg, dist)
        local ok, elev = pcall(World_GetElevation, { latitude = lat, longitude = lon })
        if ok and type(elev) == "number" and elev > 0 then
            return lat, lon
        end
    end
    return origLat, origLon
end

local function GetDamagePercent(u)
    local dmg = SafeField(u, "damage", nil)
    if type(dmg) ~= "table" then return 0 end
    local pctNow = tonumber(SafeField(dmg, "dp_percent_now", nil))
    if pctNow then return pctNow end
    local startdp = tonumber(SafeField(dmg, "startdp", nil) or SafeField(dmg, "startDp", 0)) or 0
    local dp = tonumber(SafeField(dmg, "dp", 0)) or 0
    if startdp <= 0 then return 0 end
    return (dp / startdp) * 100
end

local function IsNodeOperational(guid, maxDmgPct)
    if not guid or guid == "" then return false end
    local ok, u = pcall(ScenEdit_GetUnit, { guid = guid })
    if not ok or u == nil then return false end
    return GetDamagePercent(u) < (maxDmgPct or MAD_CONFIG.MaxNodeDamagePct)
end

local function HasOperationalRadar(u)
    if u == nil then return false end
    local sensors = SafeField(u, "sensors", nil)
    if type(sensors) ~= "table" or #sensors == 0 then
        return true -- Fail safe if wrapper hides sensors
    end
    local sawAnyRadar = false
    for _, s in ipairs(sensors) do
        local sType = tonumber(SafeField(s, "sensor_type", 0)) or 0
        local sName = tostring(SafeField(s, "sensor_name", "")):lower()
        local isRadar = (sType == 2001) or (string.find(sName, "radar", 1, true) ~= nil)
        if isRadar then
            sawAnyRadar = true
            local status = tostring(SafeField(s, "sensor_status", "Operational"))
            if status ~= "Destroyed" then
                return true
            end
        end
    end
    return not sawAnyRadar
end

local function GetSideUnitsBy(sideObj, domain)
    if not sideObj then return {} end
    if sideObj.unitsBy then
        local ok, res = pcall(function() return sideObj:unitsBy(domain, nil, nil) end)
        if ok and type(res) == "table" then return res end
        local ok2, res2 = pcall(function() return sideObj:unitsBy(domain) end)
        if ok2 and type(res2) == "table" then return res2 end
    end
    return {}
end

local function SafeGetUnitByGuidOrName(sideName, guid, unitName)
    if guid and guid ~= "" then
        local ok, u = pcall(ScenEdit_GetUnit, { guid = guid })
        if ok and u ~= nil then return u end
    end
    if unitName and unitName ~= "" then
        local ok, u = pcall(ScenEdit_GetUnit, { side = sideName, unitname = unitName })
        if ok and u ~= nil then return u end
    end
    return nil
end

-- ==============================================================================
-- 3. KVS STATE PERSISTENCE (Save/Load Resilient, Pure Lua Serializer)
-- ==============================================================================
local function SerializeValue(val, depth)
    if depth > 12 then return "nil" end
    local t = type(val)
    if t == "nil" then
        return "nil"
    elseif t == "boolean" or t == "number" then
        return tostring(val)
    elseif t == "string" then
        return string.format("%q", val)
    elseif t == "table" then
        local parts = {}
        local isArray = true
        local maxIdx = 0
        for k, _ in pairs(val) do
            if type(k) ~= "number" or k < 1 or math.floor(k) ~= k then
                isArray = false
                break
            end
            if k > maxIdx then maxIdx = k end
        end
        if isArray and maxIdx == #val then
            for i = 1, #val do
                table.insert(parts, SerializeValue(val[i], depth + 1))
            end
        else
            for k, v in pairs(val) do
                local keyStr
                if type(k) == "number" then
                    keyStr = "[" .. tostring(k) .. "]"
                else
                    keyStr = "[" .. string.format("%q", tostring(k)) .. "]"
                end
                local valStr = SerializeValue(v, depth + 1)
                if valStr ~= "nil" then
                    table.insert(parts, keyStr .. "=" .. valStr)
                end
            end
        end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    return "nil"
end

local function DeserializeValue(str)
    local pos = 1
    local len = #str

    local function skipWs()
        while pos <= len do
            local c = str:sub(pos, pos)
            if c == " " or c == "\t" or c == "\r" or c == "\n" then
                pos = pos + 1
            else
                break
            end
        end
    end

    local parseValue

    local function parseString()
        pos = pos + 1 -- skip opening quote
        local buf = {}
        while pos <= len do
            local c = str:sub(pos, pos)
            if c == '"' then
                pos = pos + 1
                return table.concat(buf)
            elseif c == "\\" then
                pos = pos + 1
                local esc = str:sub(pos, pos)
                if esc == "n" or esc == "\n" then table.insert(buf, "\n"); pos = pos + 1
                elseif esc == "r" then table.insert(buf, "\r"); pos = pos + 1
                elseif esc == "t" then table.insert(buf, "\t"); pos = pos + 1
                elseif esc == "\\" or esc == '"' or esc == "'" then table.insert(buf, esc); pos = pos + 1
                elseif esc:match("%d") then
                    local digits = str:match("^(%d%d?%d?)", pos)
                    table.insert(buf, string.char(tonumber(digits) or 32))
                    pos = pos + #digits
                else
                    table.insert(buf, esc); pos = pos + 1
                end
            else
                table.insert(buf, c)
                pos = pos + 1
            end
        end
        return table.concat(buf)
    end

    local function parseTable()
        pos = pos + 1 -- skip '{'
        local tbl = {}
        local arrIdx = 1
        while pos <= len do
            skipWs()
            local c = str:sub(pos, pos)
            if c == "}" then
                pos = pos + 1
                return tbl
            elseif c == "[" then
                pos = pos + 1
                skipWs()
                local k = parseValue()
                skipWs()
                if str:sub(pos, pos) == "]" then pos = pos + 1 end
                skipWs()
                if str:sub(pos, pos) == "=" then pos = pos + 1 end
                local v = parseValue()
                if k ~= nil then tbl[k] = v end
            else
                tbl[arrIdx] = parseValue()
                arrIdx = arrIdx + 1
            end
            skipWs()
            local sep = str:sub(pos, pos)
            if sep == "," or sep == ";" then pos = pos + 1 end
        end
        return tbl
    end

    parseValue = function()
        skipWs()
        if pos > len then return nil end
        local c = str:sub(pos, pos)
        if c == "{" then
            return parseTable()
        elseif c == '"' then
            return parseString()
        elseif str:sub(pos, pos + 3) == "true" then
            pos = pos + 4
            return true
        elseif str:sub(pos, pos + 4) == "false" then
            pos = pos + 5
            return false
        elseif str:sub(pos, pos + 2) == "nil" then
            pos = pos + 3
            return nil
        else
            local numStr = str:match("^%-?%d+%.?%d*[eE][%+%-]?%d+", pos) or str:match("^%-?%d+%.?%d*", pos)
            if numStr and numStr ~= "" then
                pos = pos + #numStr
                return tonumber(numStr)
            end
        end
        return nil
    end

    return parseValue()
end

local function StateKey(sideName)
    return "MAD_STATE_" .. tostring(sideName)
end

local function LoadSideState(sideName)
    local ok, raw = pcall(ScenEdit_GetKeyValue, StateKey(sideName))
    if not ok or type(raw) ~= "string" or raw == "" then return nil end
    local okParse, tbl = pcall(DeserializeValue, raw)
    if okParse and type(tbl) == "table" then
        return tbl
    end
    Log("Failed to parse KVS for " .. sideName, true)
    return nil
end

local function SaveSideState(sideName, state)
    local payload = SerializeValue(state, 0)
    pcall(ScenEdit_SetKeyValue, StateKey(sideName), payload)
end

-- ==============================================================================
-- 4. EMCON & DOCTRINE CONTROL (Dirty-Flagged)
-- ==============================================================================
local function ApplyRadarEMCON(guid, activeBool, rec)
    if not guid or guid == "" then return false end
    local target = activeBool and "ACTIVE" or "PASSIVE"
    if rec and rec.lastEmcon == target then
        return false
    end
    local modeStr = activeBool and "Radar=Active" or "Radar=Passive"
    local ok = pcall(ScenEdit_SetEMCON, "Unit", guid, modeStr)
    if ok and rec then
        rec.lastEmcon = target
    end
    return ok
end

local function ApplyAmbushMode(sideName, guid, isHot, rec)
    if not guid or guid == "" then return false end
    local target = isHot and "HOT" or "PASSIVE"
    if rec and rec.lastEmcon == target then
        return false
    end
    local emconStr = isHot and "Radar=Active" or "Radar=Passive"
    local okEmcon = pcall(ScenEdit_SetEMCON, "Unit", guid, emconStr)
    local wcsAir = isHot and 0 or 2 -- 0=Free, 2=Hold
    local ignoreEmcon = isHot and true or false
    local okDoc = pcall(ScenEdit_SetDoctrine, { side = sideName, guid = guid }, {
        weapon_control_status_air     = wcsAir,
        ignore_emcon_while_under_attack = ignoreEmcon,
    })
    if okEmcon and okDoc and rec then
        rec.lastEmcon = target
    end
    return okEmcon and okDoc
end

-- ==============================================================================
-- 5. RUNTIME STATE BUILDER & HYDRATION (MAD.Init)
-- ==============================================================================
MAD._runtime = MAD._runtime or {
    states       = {},
    hostileCache = {},
    dirty        = {},
}

local function BuildFreshSideState(sideName, sideCfg, now)
    local state = {
        version             = MAD.VERSION,
        lastRotationCheck   = now,
        lastSustainmentCheck = now,
        nationalC2Alive     = true,
        sectorC2Alive       = {},
        aliveLogHubs        = 0,
        wasLogCollapsed     = false,
        reserves            = {},
        c2Nodes             = {},
        logHubs             = {},
        sectors             = {},
        ambush              = {},
        hidden              = {},
    }

    -- Copy finite reserve pools
    for k, v in pairs(sideCfg.ReservePools or {}) do
        state.reserves[k] = tonumber(v) or 0
    end

    -- Resolve Command Centers
    for idx, nodeCfg in ipairs(sideCfg.CommandCenters or {}) do
        local u = SafeGetUnitByGuidOrName(sideName, nodeCfg.guid, nodeCfg.name)
        table.insert(state.c2Nodes, {
            id     = nodeCfg.id or ("C2_" .. idx),
            name   = nodeCfg.name,
            sector = nodeCfg.sector,
            guid   = u and u.guid or (nodeCfg.guid or ""),
        })
    end

    -- Resolve Logistics Hubs
    for idx, hubCfg in ipairs(sideCfg.LogisticsHubs or {}) do
        local u = SafeGetUnitByGuidOrName(sideName, hubCfg.guid, hubCfg.name)
        table.insert(state.logHubs, {
            id   = hubCfg.id or ("HUB_" .. idx),
            name = hubCfg.name,
            guid = u and u.guid or (hubCfg.guid or ""),
        })
    end

    -- Resolve Sectors & EW Radars (auto-cache dbid & original lat/lon)
    for sIdx, secCfg in ipairs(sideCfg.Sectors or {}) do
        local secId = secCfg.id or ("SECTOR_" .. sIdx)
        local secState = {
            id               = secId,
            activeEWCount    = secCfg.activeEWCount or 1,
            rotateMinMinutes = secCfg.rotateMinMinutes or 12,
            rotateMaxMinutes = secCfg.rotateMaxMinutes or 25,
            nextRotateAt     = now + RandRange(secCfg.rotateMinMinutes or 12, secCfg.rotateMaxMinutes or 25) * 60,
            ewRadars         = {},
        }
        for rIdx, rCfg in ipairs(secCfg.ewRadars or {}) do
            local rObj = (type(rCfg) == "table") and rCfg or { unitName = tostring(rCfg) }
            local u = SafeGetUnitByGuidOrName(sideName, rObj.guid, rObj.unitName)
            table.insert(secState.ewRadars, {
                id              = rObj.id or (secId .. "_EW_" .. rIdx),
                origName        = rObj.unitName or (u and u.name or ""),
                guid            = u and u.guid or (rObj.guid or ""),
                dbid            = u and SafeField(u, "dbid", rObj.dbid or 0) or (rObj.dbid or 0),
                origLat         = u and SafeField(u, "latitude", nil) or nil,
                origLon         = u and SafeField(u, "longitude", nil) or nil,
                gen             = 0,
                active          = false,
                autoNextToggleAt = 0,
                lastEmcon       = nil,
                replacementPool = rObj.replacementPool,
                replaceDueAt    = nil,
                dead            = (u == nil),
            })
        end
        state.sectors[secId] = secState
        state.sectorC2Alive[secId] = true
    end

    -- Resolve Map-Placed Ambush SAMs
    for aIdx, aCfg in ipairs(sideCfg.AmbushSites or {}) do
        local u = SafeGetUnitByGuidOrName(sideName, aCfg.guid, aCfg.unitName)
        local rec = {
            id               = aCfg.id or ("AMBUSH_" .. aIdx),
            origName         = aCfg.unitName or (u and u.name or ""),
            guid             = u and u.guid or (aCfg.guid or ""),
            dbid             = u and SafeField(u, "dbid", aCfg.dbid or 0) or (aCfg.dbid or 0),
            origLat          = u and SafeField(u, "latitude", nil) or nil,
            origLon          = u and SafeField(u, "longitude", nil) or nil,
            gen              = 0,
            sector           = aCfg.sector,
            ambushRangeNM    = aCfg.ambushRangeNM or 25,
            localWakeRangeNM = aCfg.localWakeRangeNM or 12,
            minAltFt         = aCfg.minAltFt or 0,
            maxAltFt         = aCfg.maxAltFt or 100000,
            engageWindowSec  = aCfg.engageWindowSec or MAD_CONFIG.DefaultEngageWindowSec,
            cooldownSec      = aCfg.cooldownSec or MAD_CONFIG.DefaultCooldownSec,
            ignoreWeapons    = (aCfg.ignoreWeapons ~= false),
            requireC2        = (aCfg.requireC2 == true),
            replacementPool  = aCfg.replacementPool,
            status           = "DORMANT",
            stateEnteredAt   = now,
            cooldownUntil    = 0,
            lastEmcon        = nil,
            replaceDueAt     = nil,
            resupplyDueAt    = nil,
            dead             = (u == nil),
        }
        if u ~= nil then
            ApplyAmbushMode(sideName, u.guid, false, rec)
        end
        table.insert(state.ambush, rec)
    end

    -- Copy Data-Only Clutter-Hidden Pop-Up SAMs
    for hIdx, hCfg in ipairs(sideCfg.HiddenSites or {}) do
        table.insert(state.hidden, {
            id              = hCfg.id or ("HIDDEN_" .. hIdx),
            name            = hCfg.name or ("Concealed SAM #" .. hIdx),
            dbid            = hCfg.dbid or 0,
            lat             = hCfg.lat,
            lon             = hCfg.lon,
            sector          = hCfg.sector,
            cueMode         = hCfg.cueMode or "LOCAL_PROXIMITY",
            triggerRangeNM  = hCfg.triggerRangeNM or 10,
            minAltFt        = hCfg.minAltFt or 0,
            maxAltFt        = hCfg.maxAltFt or 35000,
            engageWindowSec = hCfg.engageWindowSec or MAD_CONFIG.DefaultEngageWindowSec,
            cooldownSec     = hCfg.cooldownSec or MAD_CONFIG.DefaultCooldownSec,
            ignoreWeapons   = (hCfg.ignoreWeapons ~= false),
            replacementPool = hCfg.replacementPool,
            spawned         = false,
        })
    end

    return state
end

local function RefreshHostileSidesCache(sideName)
    local hostiles = {}
    local ok, allSides = pcall(VP_GetSides)
    if ok and type(allSides) == "table" then
        for _, sObj in ipairs(allSides) do
            local otherName = SafeField(sObj, "name", nil)
            if otherName and otherName ~= sideName then
                local okP, posture = pcall(ScenEdit_GetSidePosture, sideName, otherName)
                if okP and posture == "H" then
                    table.insert(hostiles, otherName)
                end
            end
        end
    end
    MAD._runtime.hostileCache[sideName] = hostiles
    return hostiles
end

-- ==============================================================================
-- 6. C2 & LOGISTICS AUDITS + RADAR ROTATION (PASS 2 HELPER)
-- ==============================================================================
local function AuditC2(sideName, sideCfg, state)
    local maxDmg = sideCfg.MaxNodeDamagePct or MAD_CONFIG.MaxNodeDamagePct
    local sectorAlive = {}
    local sectorDefined = {}
    local anyC2Alive = false
    local totalNodes = #state.c2Nodes

    for _, node in ipairs(state.c2Nodes) do
        if node.sector then
            sectorDefined[node.sector] = true
        end
        if IsNodeOperational(node.guid, maxDmg) then
            anyC2Alive = true
            if node.sector then
                sectorAlive[node.sector] = true
            end
        end
    end

    state.nationalC2Alive = (totalNodes == 0) or anyC2Alive
    for secId, _ in pairs(state.sectors) do
        if sectorDefined[secId] then
            state.sectorC2Alive[secId] = (sectorAlive[secId] == true)
        else
            -- Sectors without explicit sector C2 depend on national C2
            state.sectorC2Alive[secId] = state.nationalC2Alive
        end
    end
end

local function AuditLogistics(sideCfg, state)
    local maxDmg = sideCfg.MaxNodeDamagePct or MAD_CONFIG.MaxNodeDamagePct
    local hubs = state.logHubs or {}
    if #hubs == 0 then
        state.aliveLogHubs = 0
        return
    end
    local alive = 0
    for _, hub in ipairs(hubs) do
        if IsNodeOperational(hub.guid, maxDmg) then
            alive = alive + 1
        end
    end
    state.aliveLogHubs = alive
    if alive == 0 and not state.wasLogCollapsed then
        state.wasLogCollapsed = true
        Log("All Logistics Hubs destroyed/offline — replacements & rearming halted.", true)
    elseif alive > 0 and state.wasLogCollapsed then
        state.wasLogCollapsed = false
        Log("Logistics Hub operational again — sustainment resumed.", true)
    end
end

local function EnforceSectorRadarSchedule(sideName, secState, c2Alive, now, forceRotate)
    local operational = {}
    local currentActiveCount = 0

    for _, r in ipairs(secState.ewRadars) do
        if not r.dead then
            local u = SafeGetUnitByGuidOrName(sideName, r.guid, nil)
            if u == nil or not HasOperationalRadar(u) then
                if u == nil then
                    r.dead = true
                    Log(sideName .. " EW Radar lost: " .. tostring(r.origName), false)
                else
                    -- Sensor destroyed but chassis intact: force passive & do not count as usable EW
                    ApplyRadarEMCON(r.guid, false, r)
                end
                r.active = false
            else
                table.insert(operational, r)
                if r.active then
                    currentActiveCount = currentActiveCount + 1
                end
            end
        end
    end

    if #operational == 0 then return true end

    if not c2Alive then
        -- C2 Lost Fallback: uncoordinated per-radar AUTONOMOUS_BLINK
        for _, r in ipairs(operational) do
            if (r.autoNextToggleAt or 0) <= now then
                r.active = not r.active
                local durMin = r.active and RandInt(5, 12) or RandInt(10, 25)
                r.autoNextToggleAt = now + durMin * 60
                ApplyRadarEMCON(r.guid, r.active, r)
                Log(sideName .. " [" .. secState.id .. "] C2-LOST AUTONOMOUS_BLINK: "
                    .. r.origName .. " -> " .. (r.active and "ACTIVE" or "PASSIVE"), false)
            else
                ApplyRadarEMCON(r.guid, r.active, r)
            end
        end
        return true
    end

    -- Coordinated Rotation Mode (C2 Alive)
    local targetActive = math.min(secState.activeEWCount or 1, #operational)
    local needsRotation = forceRotate or (now >= (secState.nextRotateAt or 0))
    local needsFailover = (currentActiveCount < targetActive)

    if needsRotation then
        -- Shift duty: prefer currently standby radars first so coverage rotates cleanly
        local standby, prevActive = {}, {}
        for _, r in ipairs(operational) do
            if r.active then table.insert(prevActive, r) else table.insert(standby, r) end
        end

        local chosen = {}
        -- Shuffle standby
        for i = #standby, 2, -1 do
            local j = math.random(i)
            standby[i], standby[j] = standby[j], standby[i]
        end
        for _, r in ipairs(standby) do
            if #chosen < targetActive then chosen[r] = true; table.insert(chosen, r) end
        end
        if #chosen < targetActive then
            for _, r in ipairs(prevActive) do
                if #chosen < targetActive then chosen[r] = true; table.insert(chosen, r) end
            end
        end

        for _, r in ipairs(operational) do
            r.active = (chosen[r] == true)
            ApplyRadarEMCON(r.guid, r.active, r)
        end

        local nextMin = RandRange(secState.rotateMinMinutes or 12, secState.rotateMaxMinutes or 25)
        secState.nextRotateAt = now + nextMin * 60
        Log(sideName .. " [" .. secState.id .. "] IADS rotated (" .. tostring(#chosen) .. " active, next in "
            .. string.format("%.1f", nextMin) .. "m).", false)
    elseif needsFailover then
        -- Activate standby radars immediately to cover destroyed duty radar
        local standby = {}
        for _, r in ipairs(operational) do
            if not r.active then table.insert(standby, r) end
        end
        for i = #standby, 2, -1 do
            local j = math.random(i)
            standby[i], standby[j] = standby[j], standby[i]
        end
        local needed = targetActive - currentActiveCount
        for i = 1, math.min(needed, #standby) do
            standby[i].active = true
            ApplyRadarEMCON(standby[i].guid, true, standby[i])
            Log(sideName .. " [" .. secState.id .. "] EW failover activated: " .. standby[i].origName, false)
        end
    else
        -- Ensure dirty-flag consistency
        for _, r in ipairs(operational) do
            ApplyRadarEMCON(r.guid, r.active, r)
        end
    end
    return true
end

-- ==============================================================================
-- 7. HIDDEN POP-UP SPAWNING & AMBUSH PROMOTION
-- ==============================================================================
local function SpawnHiddenSite(sideName, hRec, state, now)
    if hRec.spawned then return false end
    if not hRec.dbid or hRec.dbid <= 0 then
        Log(sideName .. " HiddenSite " .. tostring(hRec.id) .. " skipped: invalid dbid=0.", true)
        hRec.spawned = true
        return false
    end

    local ok, u = pcall(ScenEdit_AddUnit, {
        side           = sideName,
        type           = "Facility",
        name           = hRec.name,
        dbid           = hRec.dbid,
        latitude       = hRec.lat,
        longitude      = hRec.lon,
        autodetectable = false,
    })
    hRec.spawned = true
    if not ok or u == nil then
        Log(sideName .. " HiddenSite spawn failed for " .. tostring(hRec.name), true)
        return false
    end

    -- Stay permanently on map and immediately join stay-in-place Ambush lifecycle in HOT state
    local ambushRec = {
        id               = hRec.id,
        origName         = hRec.name,
        guid             = u.guid,
        dbid             = hRec.dbid,
        origLat          = hRec.lat,
        origLon          = hRec.lon,
        gen              = 0,
        sector           = hRec.sector,
        ambushRangeNM    = hRec.triggerRangeNM or 10,
        localWakeRangeNM = hRec.triggerRangeNM or 10,
        minAltFt         = hRec.minAltFt or 0,
        maxAltFt         = hRec.maxAltFt or 35000,
        engageWindowSec  = hRec.engageWindowSec or MAD_CONFIG.DefaultEngageWindowSec,
        cooldownSec      = hRec.cooldownSec or MAD_CONFIG.DefaultCooldownSec,
        ignoreWeapons    = hRec.ignoreWeapons,
        requireC2        = false,
        replacementPool  = hRec.replacementPool,
        status           = "HOT",
        stateEnteredAt   = now,
        cooldownUntil    = 0,
        lastEmcon        = nil,
        replaceDueAt     = nil,
        resupplyDueAt    = nil,
        dead             = false,
    }
    ApplyAmbushMode(sideName, u.guid, true, ambushRec)
    table.insert(state.ambush, ambushRec)
    Log(sideName .. " POP-UP AMBUSH REVEALED: " .. hRec.name .. " -> HOT!", true)
    return true
end

-- ==============================================================================
-- 8. PASS 1: ZERO-LAG 30-SECOND TACTICAL PASS
-- ==============================================================================
local function IsContactValidAirThreat(c, now, maxAgeSec, ignoreWeapons)
    if SafeField(c, "posture", nil) ~= "H" then return false end
    local cType = tostring(SafeField(c, "type", ""))
    if cType ~= "Aircraft" and cType ~= "Air" then return false end
    local age = tonumber(SafeField(c, "age", 0)) or 0
    if age > maxAgeSec then return false end
    if ignoreWeapons then
        local desc = tostring(SafeField(c, "type_description", "")):lower()
        if string.find(desc, "missile", 1, true) or string.find(desc, "decoy", 1, true) or string.find(desc, "mald", 1, true) then
            return false
        end
    end
    return true
end

local function CollectHostileAirborneAircraft(sideName, minLat, maxLat, minLon, maxLon)
    local hostiles = MAD._runtime.hostileCache[sideName] or RefreshHostileSidesCache(sideName)
    local out = {}
    for _, hSide in ipairs(hostiles) do
        local okS, sObj = pcall(VP_GetSide, { side = hSide })
        if okS and sObj then
            local acList = GetSideUnitsBy(sObj, "Aircraft")
            for _, desc in ipairs(acList) do
                local okU, u = pcall(ScenEdit_GetUnit, { guid = desc.guid })
                if okU and u then
                    local cond = tostring(SafeField(u, "condition", ""))
                    local altM = tonumber(SafeField(u, "altitude", 0)) or 0
                    if cond == "Airborne" or altM > 15 then
                        local lat = tonumber(SafeField(u, "latitude", nil))
                        local lon = tonumber(SafeField(u, "longitude", nil))
                        if lat and lon and lat >= minLat and lat <= maxLat and lon >= minLon and lon <= maxLon then
                            table.insert(out, {
                                lat   = lat,
                                lon   = lon,
                                altFt = altM * M_TO_FT,
                            })
                        end
                    end
                end
            end
        end
    end
    return out
end

local function MatchAnyTrackInEnvelope(tracks, siteLat, siteLon, rangeNM, minAltFt, maxAltFt)
    if not (siteLat and siteLon) or #tracks == 0 then return false end
    local degLat = (rangeNM / 60.0) + 0.05
    local degLon = degLat * 1.65
    for _, trk in ipairs(tracks) do
        if math.abs(trk.lat - siteLat) <= degLat and math.abs(trk.lon - siteLon) <= degLon then
            if trk.altFt >= minAltFt and trk.altFt <= maxAltFt then
                if DistNM(siteLat, siteLon, trk.lat, trk.lon) <= rangeNM then
                    return true
                end
            end
        end
    end
    return false
end

local function RunTacticalPass(sideName, sideCfg, state, now)
    local changed = false
    local maxAge = MAD_CONFIG.MaxContactAgeSec or 600

    -- Single CMO contact query per AI side (zero ScenEdit_GetUnit overhead)
    local okC, rawContacts = pcall(ScenEdit_GetContacts, sideName)
    local allAirContacts = {}
    local nonWpnAirContacts = {}
    if okC and type(rawContacts) == "table" then
        for _, c in ipairs(rawContacts) do
            if IsContactValidAirThreat(c, now, maxAge, false) then
                local lat = tonumber(SafeField(c, "latitude", nil))
                local lon = tonumber(SafeField(c, "longitude", nil))
                if lat and lon then
                    local altFt = (tonumber(SafeField(c, "altitude", 0)) or 0) * M_TO_FT
                    local entry = { lat = lat, lon = lon, altFt = altFt }
                    table.insert(allAirContacts, entry)
                    if IsContactValidAirThreat(c, now, maxAge, true) then
                        table.insert(nonWpnAirContacts, entry)
                    end
                end
            end
        end
    end

    -- Step Ambush SAM 3-state machine (DORMANT -> HOT -> COOLDOWN -> DORMANT)
    for _, rec in ipairs(state.ambush) do
        if not rec.dead then
            if rec.status == "HOT" then
                if now >= (rec.stateEnteredAt or 0) + (rec.engageWindowSec or 90) then
                    local u = SafeGetUnitByGuidOrName(sideName, rec.guid, nil)
                    if u == nil then
                        rec.dead = true
                        changed = true
                        Log(sideName .. " Ambush SAM destroyed while HOT: " .. tostring(rec.origName), false)
                    else
                        rec.status = "COOLDOWN"
                        rec.stateEnteredAt = now
                        rec.cooldownUntil = now + (rec.cooldownSec or 360)
                        ApplyAmbushMode(sideName, rec.guid, false, rec)
                        changed = true
                        Log(sideName .. " Ambush SAM -> COOLDOWN (Radar OFF): " .. tostring(rec.origName), false)
                    end
                end
            elseif rec.status == "COOLDOWN" then
                if now >= (rec.cooldownUntil or 0) then
                    rec.status = "DORMANT"
                    rec.stateEnteredAt = now
                    changed = true
                end
            elseif rec.status == "DORMANT" then
                local c2Alive = rec.sector and (state.sectorC2Alive[rec.sector] ~= false) or state.nationalC2Alive
                local canEngage = c2Alive or (not rec.requireC2)
                if canEngage then
                    local effRange = c2Alive and (rec.ambushRangeNM or 25) or (rec.localWakeRangeNM or 12)
                    local pool = rec.ignoreWeapons and nonWpnAirContacts or allAirContacts
                    if MatchAnyTrackInEnvelope(pool, rec.origLat, rec.origLon, effRange, rec.minAltFt or 0, rec.maxAltFt or 100000) then
                        local u = SafeGetUnitByGuidOrName(sideName, rec.guid, nil)
                        if u == nil then
                            rec.dead = true
                            changed = true
                        else
                            rec.status = "HOT"
                            rec.stateEnteredAt = now
                            ApplyAmbushMode(sideName, rec.guid, true, rec)
                            changed = true
                            Log(sideName .. " AMBUSH TRIGGERED (" .. (c2Alive and "IADS" or "LOCAL") .. "): "
                                .. tostring(rec.origName) .. " -> HOT!", false)
                        end
                    end
                end
            end
        end
    end

    -- Check unspawned Clutter-Hidden Pop-Up SAMs
    local minLat, maxLat, minLon, maxLon = 90, -90, 180, -180
    local hasProxHidden = false
    local hasAnyUnspawned = false
    for _, hRec in ipairs(state.hidden) do
        if not hRec.spawned then
            hasAnyUnspawned = true
            if (hRec.cueMode or "LOCAL_PROXIMITY") == "LOCAL_PROXIMITY" and hRec.lat and hRec.lon then
                hasProxHidden = true
                local padLat = ((hRec.triggerRangeNM or 10) / 60.0) + 0.1
                local padLon = padLat * 1.65
                if hRec.lat - padLat < minLat then minLat = hRec.lat - padLat end
                if hRec.lat + padLat > maxLat then maxLat = hRec.lat + padLat end
                if hRec.lon - padLon < minLon then minLon = hRec.lon - padLon end
                if hRec.lon + padLon > maxLon then maxLon = hRec.lon + padLon end
            end
        end
    end

    if hasAnyUnspawned then
        local proxAir = nil
        if hasProxHidden then
            proxAir = CollectHostileAirborneAircraft(sideName, minLat, maxLat, minLon, maxLon)
        end
        for _, hRec in ipairs(state.hidden) do
            if not hRec.spawned then
                local tracks
                if (hRec.cueMode or "LOCAL_PROXIMITY") == "LOCAL_PROXIMITY" then
                    tracks = proxAir or {}
                else
                    tracks = hRec.ignoreWeapons and nonWpnAirContacts or allAirContacts
                end
                if MatchAnyTrackInEnvelope(tracks, hRec.lat, hRec.lon, hRec.triggerRangeNM or 10, hRec.minAltFt or 0, hRec.maxAltFt or 35000) then
                    if SpawnHiddenSite(sideName, hRec, state, now) then
                        changed = true
                    end
                end
            end
        end
    end

    return changed
end

-- ==============================================================================
-- 9. PASS 2: IADS RADAR BLINKING (5-MIN CADENCE)
-- ==============================================================================
local function RunRotationPass(sideName, sideCfg, state, now)
    AuditC2(sideName, sideCfg, state)
    for secId, secState in pairs(state.sectors) do
        local c2Alive = (state.sectorC2Alive[secId] ~= false)
        EnforceSectorRadarSchedule(sideName, secState, c2Alive, now, false)
    end
    state.lastRotationCheck = now
end

-- ==============================================================================
-- 10. PASS 3: LOGISTICS, 5-HOUR REPLACEMENTS & 2-HOUR REARMING (15-MIN CADENCE)
-- ==============================================================================
local function ComputeUnitSAMAmmo(u)
    local mounts = SafeField(u, "mounts", nil)
    if type(mounts) ~= "table" then return 0, 0, {} end
    local totalCur, totalMax = 0, 0
    local reloadList = {}

    for _, m in ipairs(mounts) do
        local mStatus = tostring(SafeField(m, "mount_status", "Operational"))
        local mGuid = SafeField(m, "mount_guid", nil)
        local weapons = SafeField(m, "mount_weapons", nil)
        if mStatus ~= "Destroyed" and mGuid and type(weapons) == "table" then
            for _, w in ipairs(weapons) do
                local wType = tonumber(SafeField(w, "wpn_type", 0)) or 0
                local wDbid = SafeField(w, "wpn_dbid", nil)
                local wCur  = tonumber(SafeField(w, "wpn_current", 0)) or 0
                local wMax  = tonumber(SafeField(w, "wpn_maxcap", nil) or SafeField(w, "wpn_default", 0)) or 0
                -- Focus on guided SAM weapons (wpn_type == 2001) or low-count missile tubes (<= 64)
                if wDbid and wMax > 0 and (wType == 2001 or wMax <= 64) then
                    totalCur = totalCur + wCur
                    totalMax = totalMax + wMax
                    if wCur < wMax then
                        table.insert(reloadList, {
                            mount_guid = mGuid,
                            wpn_dbid   = wDbid,
                            missing    = wMax - wCur,
                        })
                    end
                end
            end
        end
    end

    return totalCur, totalMax, reloadList
end

local function TrySpawnReplacement(sideName, rec, state, now)
    local poolKey = rec.replacementPool
    if not poolKey then return false end
    local avail = state.reserves[poolKey] or 0
    if avail <= 0 then
        rec.replaceDueAt = nil
        return false
    end
    if not rec.dbid or rec.dbid <= 0 or not rec.origLat or not rec.origLon then
        rec.replaceDueAt = nil
        return false
    end

    local lat, lon = FindDryLandOffset(
        rec.origLat,
        rec.origLon,
        MAD_CONFIG.ReplaceOffsetMinNM or 2.0,
        MAD_CONFIG.ReplaceOffsetMaxNM or 5.0
    )
    local nextGen = (rec.gen or 0) + 1
    local newName = rec.origName .. " (Rep #" .. nextGen .. ")"

    local ok, u = pcall(ScenEdit_AddUnit, {
        side           = sideName,
        type           = "Facility",
        name           = newName,
        dbid           = rec.dbid,
        latitude       = lat,
        longitude      = lon,
        autodetectable = false,
    })
    if not ok or u == nil then
        Log(sideName .. " replacement spawn failed for " .. tostring(newName), true)
        return false
    end

    state.reserves[poolKey] = avail - 1
    rec.guid          = u.guid
    rec.gen           = nextGen
    rec.dead          = false
    rec.replaceDueAt  = nil
    rec.resupplyDueAt = nil
    rec.lastEmcon     = nil
    rec.status        = "DORMANT"
    rec.stateEnteredAt = now
    rec.cooldownUntil = 0

    Log(sideName .. " 5h REPLACEMENT DEPLOYED: " .. newName .. " (pool " .. poolKey .. " left=" .. tostring(state.reserves[poolKey]) .. ").", true)
    return true
end

local function HandleAttritionQueue(sideName, rec, state, now, replaceDelaySec, isAmbush)
    -- Verify alive state if not yet marked dead
    if not rec.dead then
        local u = SafeGetUnitByGuidOrName(sideName, rec.guid, nil)
        if u == nil then
            rec.dead = true
            rec.resupplyDueAt = nil
        end
    end
    if not rec.dead then return end

    if not rec.replacementPool or (state.reserves[rec.replacementPool] or 0) <= 0 then
        return
    end
    if state.aliveLogHubs <= 0 then
        return
    end

    if not rec.replaceDueAt then
        rec.replaceDueAt = now + replaceDelaySec
        Log(sideName .. " queued 5h replacement for " .. tostring(rec.origName) .. ".", false)
    elseif now >= rec.replaceDueAt then
        if TrySpawnReplacement(sideName, rec, state, now) then
            if isAmbush then
                ApplyAmbushMode(sideName, rec.guid, false, rec)
            else
                rec.active = false
                ApplyRadarEMCON(rec.guid, false, rec)
            end
        end
    end
end

local function RunSustainmentPass(sideName, sideCfg, state, now)
    AuditLogistics(sideCfg, state)

    local replaceDelaySec = (MAD_CONFIG.DefaultReplaceDelayMin or 300) * 60
    local resupplyDelaySec = (MAD_CONFIG.DefaultResupplyDelayMin or 120) * 60
    local threshPct = MAD_CONFIG.DefaultResupplyThresholdPct or 0.25

    -- 1. Check EW Radars for 5h Attrition Replacements
    for _, secState in pairs(state.sectors) do
        for _, r in ipairs(secState.ewRadars) do
            HandleAttritionQueue(sideName, r, state, now, replaceDelaySec, false)
        end
    end

    -- 2. Check Ambush SAMs (including promoted HiddenSites) for 5h Replacement & 2h Unlimited Rearming
    for _, rec in ipairs(state.ambush) do
        HandleAttritionQueue(sideName, rec, state, now, replaceDelaySec, true)

        if not rec.dead and state.aliveLogHubs > 0 and rec.status ~= "HOT" then
            local u = SafeGetUnitByGuidOrName(sideName, rec.guid, nil)
            if u == nil then
                rec.dead = true
                rec.resupplyDueAt = nil
            else
                local cur, maxCap, reloadList = ComputeUnitSAMAmmo(u)
                if maxCap > 0 then
                    if rec.resupplyDueAt then
                        if now >= rec.resupplyDueAt then
                            local added = 0
                            for _, item in ipairs(reloadList) do
                                local okR = pcall(ScenEdit_AddReloadsToUnit, {
                                    side       = sideName,
                                    guid       = rec.guid,
                                    mount_guid = item.mount_guid,
                                    wpn_dbid   = item.wpn_dbid,
                                    number     = item.missing,
                                })
                                if okR then added = added + item.missing end
                            end
                            rec.resupplyDueAt = nil
                            Log(sideName .. " 2h REARMING COMPLETE: " .. tostring(rec.origName) .. " (+" .. tostring(added) .. " missiles).", true)
                        end
                    elseif (cur / maxCap) <= threshPct and #reloadList > 0 then
                        rec.resupplyDueAt = now + resupplyDelaySec
                        Log(sideName .. " queued 2h rearming for low-ammo SAM: " .. tostring(rec.origName)
                            .. " (" .. tostring(cur) .. "/" .. tostring(maxCap) .. ").", false)
                    end
                end
            end
        end
    end

    state.lastSustainmentCheck = now
end

-- ==============================================================================
-- 11. PUBLIC API & CONSOLE DIAGNOSTICS
-- ==============================================================================
function MAD.Init()
    local now = Now()
    MAD._runtime.states = {}
    MAD._runtime.hostileCache = {}

    for sideName, sideCfg in pairs(MAD_CONFIG.Sides or {}) do
        if sideCfg.Enabled then
            local loaded = LoadSideState(sideName)
            local state
            if loaded and loaded.version == MAD.VERSION then
                state = loaded
                Log("Restored KVS state for side: " .. sideName, false)
            else
                state = BuildFreshSideState(sideName, sideCfg, now)
                Log("Initialized fresh state for side: " .. sideName, true)
            end
            AuditC2(sideName, sideCfg, state)
            AuditLogistics(sideCfg, state)
            for secId, secState in pairs(state.sectors) do
                EnforceSectorRadarSchedule(sideName, secState, (state.sectorC2Alive[secId] ~= false), now, not (loaded and loaded.version == MAD.VERSION))
            end
            MAD._runtime.states[sideName] = state
            RefreshHostileSidesCache(sideName)
            SaveSideState(sideName, state)
        end
    end
end

function MAD.Tick()
    local now = Now()
    local rotSec = MAD_CONFIG.RotationCheckSec or 300
    local susSec = MAD_CONFIG.SustainmentCheckSec or 900

    for sideName, sideCfg in pairs(MAD_CONFIG.Sides or {}) do
        if sideCfg.Enabled then
            local state = MAD._runtime.states[sideName]
            if not state then
                MAD.Init()
                state = MAD._runtime.states[sideName]
            end
            if state then
                local dirty = RunTacticalPass(sideName, sideCfg, state, now)

                if (now - (state.lastRotationCheck or 0)) >= rotSec then
                    RunRotationPass(sideName, sideCfg, state, now)
                    dirty = true
                end

                if (now - (state.lastSustainmentCheck or 0)) >= susSec then
                    RunSustainmentPass(sideName, sideCfg, state, now)
                    dirty = true
                end

                if dirty then
                    SaveSideState(sideName, state)
                end
            end
        end
    end
end

-- Optional direct hook for native CMO "Unit Enters Area" triggers
function MAD.TriggerHiddenSite(sideName, siteId)
    local state = MAD._runtime.states[sideName]
    if not state then return false end
    local now = Now()
    for _, hRec in ipairs(state.hidden) do
        if hRec.id == siteId and not hRec.spawned then
            local ok = SpawnHiddenSite(sideName, hRec, state, now)
            if ok then SaveSideState(sideName, state) end
            return ok
        end
    end
    return false
end

function MAD.SetDevMode(enabled)
    local val = enabled and "true" or "false"
    pcall(ScenEdit_SetKeyValue, MAD_CONFIG.DevModeKey, val)
    print("[MAD " .. MAD.VERSION .. "] DevMode = " .. val)
end

function MAD.Reset()
    for sideName, _ in pairs(MAD_CONFIG.Sides or {}) do
        pcall(ScenEdit_SetKeyValue, StateKey(sideName), "")
    end
    MAD._runtime.states = {}
    MAD.Init()
    print("[MAD " .. MAD.VERSION .. "] State cleared and re-initialized.")
end

function MAD.Status()
    print("=================================================================")
    print("[MAD " .. MAD.VERSION .. "] STATUS REPORT (Time=" .. tostring(Now()) .. ")")
    for sideName, sideCfg in pairs(MAD_CONFIG.Sides or {}) do
        local state = MAD._runtime.states[sideName]
        if not sideCfg.Enabled then
            print("  Side '" .. sideName .. "': DISABLED")
        elseif not state then
            print("  Side '" .. sideName .. "': NOT INITIALIZED")
        else
            print(string.format("  Side '%s': NatC2=%s | AliveLogHubs=%d/%d",
                sideName, tostring(state.nationalC2Alive), state.aliveLogHubs or 0, #(state.logHubs or {})))
            for secId, secState in pairs(state.sectors) do
                local aliveR, activeR = 0, 0
                for _, r in ipairs(secState.ewRadars) do
                    if not r.dead then
                        aliveR = aliveR + 1
                        if r.active then activeR = activeR + 1 end
                    end
                end
                print(string.format("    Sector %-10s C2=%s | EW=%d/%d active (%d alive)",
                    secId, tostring(state.sectorC2Alive[secId]), activeR, secState.activeEWCount or 1, aliveR))
            end
            local counts = { DORMANT = 0, HOT = 0, COOLDOWN = 0, DEAD = 0, REP_Q = 0, REARM_Q = 0 }
            for _, a in ipairs(state.ambush) do
                if a.dead then
                    counts.DEAD = counts.DEAD + 1
                else
                    counts[a.status] = (counts[a.status] or 0) + 1
                end
                if a.replaceDueAt then counts.REP_Q = counts.REP_Q + 1 end
                if a.resupplyDueAt then counts.REARM_Q = counts.REARM_Q + 1 end
            end
            local unspawnedH = 0
            for _, h in ipairs(state.hidden) do
                if not h.spawned then unspawnedH = unspawnedH + 1 end
            end
            print(string.format("    Ambush SAMs: DORMANT=%d HOT=%d COOLDOWN=%d DEAD=%d | HiddenUnspawned=%d",
                counts.DORMANT, counts.HOT, counts.COOLDOWN, counts.DEAD, unspawnedH))
            print(string.format("    Queues: Pending5hReplace=%d | Pending2hRearm=%d",
                counts.REP_Q, counts.REARM_Q))
        end
    end
    print("=================================================================")
end

-- Auto-initialize when loaded via "Scenario is Loaded" or Console
MAD.Init()
