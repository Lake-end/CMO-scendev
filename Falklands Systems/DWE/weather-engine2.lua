-- ==============================================================================
-- FALKLANDS 2027: DYNAMIC WEATHER ENGINE (DWE)
-- SCRIPT: MASTER WEATHER & TACTICAL DECK ENGINE v14
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Single-file, self-contained, scenario-agnostic Dynamic Weather Engine for CMO.
--
-- Features:
-- 1. Arbitrary 0 to N configurable weather zones (names, areas, boundaries).
-- 2. Area definitions support CMO Zone names directly (e.g. cmoZone = "Falklands TEZ")
--    and/or simple Lat/Lon bounds. No tedious RP lists needed!
-- 3. Side Separation: Weather zones can be defined under hidden logic sides (e.g.
--    ZoneSide = "GCE_logic") so reference points and zones are invisible to players.
-- 4. Auto-detecting PlayerSide: delivers METOC bulletins and evaluates flight decks
--    on player fleet ("UK" / ScenEdit_PlayerSide()).
-- 5. Dynamic CMO engine sync: sets ScenEdit_SetWeather() based on primary focus
--    zone or follows player's Flagship location. Also injects dynamic weather
--    directly into native CMO zone.weatherprofile!
-- 6. Tactical Flight Deck Limits: grounds aircraft on ship decks during heavy seas
--    (SS >= 6 for manned, SS >= 8 for UAV), with state preservation (restores
--    ready aircraft instantly to 0 min when seas calm).
-- 7. Self-initializing: runs from a single Regular Time event (e.g. every 6h/12h).
-- 8. High-visibility Royal Navy / METOC operational HTML SITREP dispatch.
-- ==============================================================================

local DWE_CONFIG = {
    -- Master Engine Settings
    PlayerSide = "UK",                    -- Human player side (receives METOC bulletins & deck evaluations)
    ZoneSide = "GCE_logic",               -- Side where weather zones are defined (keeps them hidden from player)
    TickIntervalHours = 12,               -- Duration of each tick in hours (matches CMO event interval)
    EngineSyncZone = "falklands",         -- Zone ID that drives CMO's physical ScenEdit_SetWeather()(Set to nil or "" to dynamically follow FlagshipUnit)
    FlagshipUnit = "HMS Queen Elizabeth", -- Unit to track if EngineSyncZone is dynamic

    -- Tactical Flight Deck Limits
    EnforceFlightDeckLimits = true, -- Apply deck launch restrictions based on local sea state
    MannedFlightSeaStateMax = 5,    -- SS >= 6 grounds manned fixed-wing / helicopters
    UAVFlightSeaStateMax = 7,       -- SS >= 8 grounds UAVs

    -- METOC SITREP Output
    ShowModalDialog = true,        -- Display modal pop-up window to player (UI_CallAdvancedHTMLDialog)
    SendSpecialMessage = false,    -- Disabled to prevent duplicate popups (mirroring to ScenEdit_SpecialMessage)

    -- GLOBAL BASELINE WEATHER (Applies worldwide outside any defined zones)
    Global = {
        id = "global",
        name = "Global Baseline Ocean",
        temp = { min = 15, max = 22 },
        clouds = { min = 0.2, max = 0.6 },
        rain = { min = 0, max = 5 },
        seaState = { min = 2, max = 4 },
        driftChance = 40, -- % chance for conditions to drift each tick
    },

    -- CONFIGURABLE REGIONAL WEATHER ZONES (0 to N zones supported!)
    -- Add, remove, or modify zones as needed for any scenario.
    -- Area can be specified by:
    --   - cmoZone = "Zone Name" (Direct CMO Zone wrapper name - no RPs needed!)
    --   - latMin, latMax, lonMin, lonMax (Fast, zero-setup bounding box)
    Zones = {
        {
            id = "europe",
            name = "UK & Northwest Europe",
            description = "Winter conditions across UK staging bases and coastal waters",
            latMin = 48.0,
            latMax = 62.0,
            lonMin = -12.0,
            lonMax = 8.0,
            temp = { min = 0, max = 6 },
            clouds = { min = 0.7, max = 1.0 },
            rain = { min = 0, max = 10 },
            seaState = { min = 2, max = 4 },
            driftChance = 35,
        },
        {
            id = "north_atlantic",
            name = "North Atlantic Transit",
            description = "Sub-polar corridor; heavy swells, freezing winds, and gales",
            latMin = 25.0,
            latMax = 48.0,
            lonMin = -50.0,
            lonMax = -12.0,
            temp = { min = 4, max = 12 },
            clouds = { min = 0.5, max = 0.9 },
            rain = { min = 5, max = 25 },
            seaState = { min = 4, max = 7 },
            driftChance = 50,
        },
        {
            id = "south_atlantic",
            name = "South Atlantic Transit",
            description = "Tropical & Subtropical calm waters (Austral Summer transit)",
            latMin = -35.0,
            latMax = 25.0,
            lonMin = -40.0,
            lonMax = 15.0,
            temp = { min = 20, max = 28 },
            clouds = { min = 0.1, max = 0.4 },
            rain = { min = 0, max = 5 },
            seaState = { min = 1, max = 3 },
            driftChance = 30,
        },
        {
            id = "falklands",
            name = "Falklands AO (TEZ)",
            description = "Dynamic Sub-Antarctic maritime zone; rapid pressure drops and storms",
            cmoZone = "Falklands TEZ",                                      -- Simply name the CMO zone! No RP typing needed!
            latMin = -58.0,
            latMax = -48.0,
            lonMin = -65.0,
            lonMax = -54.0,                                                 -- Fallback coords
            temp = { min = 3, max = 11 },
            clouds = { min = 0.3, max = 0.95 },
            rain = { min = 0, max = 30 },
            seaState = { min = 2, max = 6 },
            driftChance = 60,
            -- Storm front simulation
            stormChance = 25,              -- % chance to spin up a major storm if currently calm
            stormDurationTicks = { 2, 4 }, -- Storm lasts 2 to 4 ticks (12 to 24 hours at 6h interval)
            stormWeather = {
                temp = { min = 1, max = 5 },
                clouds = { min = 0.9, max = 1.0 },
                rain = { min = 30, max = 65 },
                seaState = { min = 7, max = 9 }
            }
        }
    }
}

-- ==============================================================================
-- CORE ENGINE IMPLEMENTATION
-- ==============================================================================

local DWE = {}

--- Clamp a number between min and max
function DWE.Clamp(val, minVal, maxVal)
    if val < minVal then return minVal end
    if val > maxVal then return maxVal end
    return val
end

--- Resolve the active player side dynamically (falls back to DWE_CONFIG.PlayerSide)
function DWE.GetPlayerSide()
    local ok, pSide = pcall(ScenEdit_PlayerSide)
    if ok and pSide and pSide ~= "" and pSide ~= "Unknown" then
        return pSide
    end
    if DWE_CONFIG.PlayerSide and DWE_CONFIG.PlayerSide ~= "" and DWE_CONFIG.PlayerSide ~= "AUTO" then
        return DWE_CONFIG.PlayerSide
    end
    return "UK"
end

--- Safely retrieve a native CMO Zone wrapper (Custom Environment Zone, Standard, Exclusion, NonNav)
--- Automatically searches ZoneSide (e.g. GCE_logic), PlayerSide (UK), or any side present in the scenario.
function DWE.GetCMOZone(preferredSide, zoneIdentifier)
    if not zoneIdentifier or zoneIdentifier == "" then return nil end

    local function scanSide(sName)
        if not sName or sName == "" then return nil end
        local okSide, side = pcall(VP_GetSide, { side = sName })
        if not okSide or not side then return nil end

        local zoneLists = {
            side.customenvironmentzones,
            side.standardzones,
            side.exclusionzones,
            side.nonavzones
        }
        for _, zList in ipairs(zoneLists) do
            if zList then
                for _, z in ipairs(zList) do
                    if z then
                        local okN, zName = pcall(function() return z["name"] end)
                        if z.description == zoneIdentifier or z.guid == zoneIdentifier or (okN and zName == zoneIdentifier) then
                            return z
                        end
                    end
                end
            end
        end
        return nil
    end

    -- 1. Check preferred side if supplied
    if preferredSide then
        local z = scanSide(preferredSide)
        if z then return z end
    end

    -- 2. Check GCE_logic and PlayerSide
    local z = scanSide(DWE_CONFIG.ZoneSide) or scanSide(DWE.GetPlayerSide())
    if z then return z end

    -- 3. Search all scenario sides
    local okSides, allSides = pcall(VP_GetSides)
    if okSides and allSides then
        for _, s in ipairs(allSides) do
            local sName = type(s) == "table" and (s.name or s) or tostring(s)
            local found = scanSide(sName)
            if found then return found end
        end
    end

    -- 4. Fallback: check runtime _G["ScenEdit_GetZone"] without rawget (stripped in CMO)
    local getZoneFn = _G["ScenEdit_GetZone"]
    if type(getZoneFn) == "function" then
        local targetSide = preferredSide or DWE_CONFIG.ZoneSide or DWE.GetPlayerSide()
        local okZ, res = pcall(getZoneFn, targetSide, zoneIdentifier)
        if okZ and res then return res end
    end

    return nil
end

--- Determine which zone a unit is physically located in
function DWE.GetUnitZone(unit)
    if not unit or not unit.latitude or not unit.longitude then
        return DWE_CONFIG.Global
    end

    local lat = unit.latitude
    local lon = unit.longitude

    -- Check configured zones in order
    for _, zone in ipairs(DWE_CONFIG.Zones) do
        -- 1. Check named CMO Zone if defined (uses native CMO zone name)
        if zone.cmoZone and zone.cmoZone ~= "" then
            local zObj = DWE.GetCMOZone(DWE_CONFIG.ZoneSide, zone.cmoZone)
            if zObj and zObj.area then
                local uSideName = unit.side or DWE.GetPlayerSide()
                local okSide, side = pcall(VP_GetSide, { side = uSideName })
                if okSide and side and side.unitsInArea then
                    local inZone = false
                    pcall(function()
                        local areaUnits = side:unitsInArea({ Area = zObj.area })
                        if areaUnits then
                            for _, uDesc in ipairs(areaUnits) do
                                if uDesc.guid == unit.guid then
                                    inZone = true
                                    break
                                end
                            end
                        end
                    end)
                    if inZone then return zone end
                end
            end
        end

        -- 2. Check Lat/Lon bounding box if defined (fastest & zero external calls)
        if zone.latMin and zone.latMax and zone.lonMin and zone.lonMax then
            if lat >= zone.latMin and lat <= zone.latMax and lon >= zone.lonMin and lon <= zone.lonMax then
                return zone
            end
        end
    end

    -- Default fallback
    return DWE_CONFIG.Global
end

--- Initialize or retrieve persistent weather state for a zone
function DWE.GetZoneState(zone)
    local prefix = "DWE_Z_" .. zone.id .. "_"
    local temp = tonumber(ScenEdit_GetKeyValue(prefix .. "TEMP"))
    local rain = tonumber(ScenEdit_GetKeyValue(prefix .. "RAIN"))
    local clouds = tonumber(ScenEdit_GetKeyValue(prefix .. "CLOUDS"))
    local seaState = tonumber(ScenEdit_GetKeyValue(prefix .. "SEASTATE"))
    local stormRemaining = tonumber(ScenEdit_GetKeyValue(prefix .. "STORM_REMAINING")) or 0

    -- If uninitialized, seed with midpoint values
    if not temp or not seaState then
        temp = math.floor((zone.temp.min + zone.temp.max) / 2)
        rain = math.floor((zone.rain.min + zone.rain.max) / 2)
        clouds = math.floor(((zone.clouds.min + zone.clouds.max) / 2) * 10) / 10
        seaState = math.floor((zone.seaState.min + zone.seaState.max) / 2)
        stormRemaining = 0

        ScenEdit_SetKeyValue(prefix .. "TEMP", tostring(temp))
        ScenEdit_SetKeyValue(prefix .. "RAIN", tostring(rain))
        ScenEdit_SetKeyValue(prefix .. "CLOUDS", tostring(clouds))
        ScenEdit_SetKeyValue(prefix .. "SEASTATE", tostring(seaState))
        ScenEdit_SetKeyValue(prefix .. "STORM_REMAINING", tostring(stormRemaining))
    end

    return {
        temp = temp,
        rain = rain,
        clouds = clouds,
        seaState = seaState,
        stormRemaining = stormRemaining
    }
end

--- Update and drift weather state for a zone
function DWE.UpdateZoneWeather(zone)
    local state = DWE.GetZoneState(zone)
    local prefix = "DWE_Z_" .. zone.id .. "_"

    -- Handle storm front mechanics if supported by zone
    local inStorm = false
    if zone.stormChance and zone.stormWeather then
        if state.stormRemaining > 0 then
            state.stormRemaining = state.stormRemaining - 1
            inStorm = true
            print(string.format("[DWE] Zone '%s' is in an active storm front (%d ticks remaining).", zone.name,
                state.stormRemaining))
        else
            -- Roll for new storm
            if math.random(1, 100) <= zone.stormChance then
                local dur = math.random(zone.stormDurationTicks[1], zone.stormDurationTicks[2])
                state.stormRemaining = dur - 1
                inStorm = true
                print(string.format("[DWE] GALE WARNING: Major storm spun up in Zone '%s'! Duration: %d ticks.",
                    zone.name, dur))
            end
        end
    end

    -- Determine target profile
    local profile = inStorm and zone.stormWeather or zone

    -- Apply weather drift
    local driftChance = zone.driftChance or 50
    if inStorm or math.random(1, 100) <= driftChance then
        -- Temperature drift
        local tempDelta = math.random(-1, 1)
        state.temp = DWE.Clamp(state.temp + tempDelta, profile.temp.min, profile.temp.max)

        -- Cloud cover drift (0.1 increments)
        local cloudDelta = (math.random(-1, 1)) / 10
        state.clouds = DWE.Clamp(math.floor((state.clouds + cloudDelta) * 10) / 10, profile.clouds.min,
            profile.clouds.max)

        -- Rainfall drift
        local rainDelta = math.random(-5, 5)
        state.rain = DWE.Clamp(state.rain + rainDelta, profile.rain.min, profile.rain.max)
        if state.clouds < 0.3 then state.rain = 0 end -- Clear skies = no rain

        -- Sea state drift
        local seaDelta = math.random(-1, 1)
        state.seaState = DWE.Clamp(state.seaState + seaDelta, profile.seaState.min, profile.seaState.max)
    end

    -- Persist updated state
    ScenEdit_SetKeyValue(prefix .. "TEMP", tostring(state.temp))
    ScenEdit_SetKeyValue(prefix .. "RAIN", tostring(state.rain))
    ScenEdit_SetKeyValue(prefix .. "CLOUDS", tostring(state.clouds))
    ScenEdit_SetKeyValue(prefix .. "SEASTATE", tostring(state.seaState))
    ScenEdit_SetKeyValue(prefix .. "STORM_REMAINING", tostring(state.stormRemaining))
    ScenEdit_SetKeyValue(prefix .. "IN_STORM", inStorm and "true" or "false")

    -- If zone is linked to a native CMO Zone, inject dynamic weather into zone.weatherprofile
    if zone.cmoZone and zone.cmoZone ~= "" then
        pcall(function()
            local zObj = DWE.GetCMOZone(DWE_CONFIG.ZoneSide, zone.cmoZone)
            if zObj then
                zObj.weatherprofile = {
                    temp = state.temp,
                    rainfall = state.rain,
                    undercloud = state.clouds,
                    seastate = state.seaState
                }
            end
        end)
    end

    state.inStorm = inStorm
    return state
end

--- Beaufort / Sea State Descriptor
function DWE.GetSeaStateDescriptor(ss)
    if ss <= 1 then
        return "Calm / Rippled"
    elseif ss == 2 then
        return "Smooth Wavelets (0.5m)"
    elseif ss == 3 then
        return "Slight Seas (1.0m)"
    elseif ss == 4 then
        return "Moderate Swell (2.0m)"
    elseif ss == 5 then
        return "Rough Seas (3.0m)"
    elseif ss == 6 then
        return "Very Rough (4.0m)"
    elseif ss == 7 then
        return "High Seas (6.0m)"
    elseif ss == 8 then
        return "Very High / Gale (9.0m)"
    else
        return "Phenomenal / Violent Storm (11m+)"
    end
end

--- Enforce tactical deck launch restrictions on ships with aircraft
function DWE.EnforceFlightDeckLimits(zoneStates)
    if not DWE_CONFIG.EnforceFlightDeckLimits then return end

    local playerSide = DWE.GetPlayerSide()
    local okSide, sideInfo = pcall(VP_GetSide, { side = playerSide })
    if not okSide or not sideInfo or not sideInfo.units then return end

    local groundedCount = 0
    local restoredCount = 0

    for _, u_desc in ipairs(sideInfo.units) do
        local okShip, ship = pcall(ScenEdit_GetUnit, { guid = u_desc.guid })
        if okShip and ship and ship.type == "Ship" and ship.assignedUnits and ship.assignedUnits.Aircraft then
            pcall(function()
                -- Determine ship's current zone and sea state
                local zone = DWE.GetUnitZone(ship)
                local zState = zoneStates[zone.id] or zoneStates["global"]
                local localSeaState = zState and zState.seaState or 2

                for k, v in pairs(ship.assignedUnits.Aircraft) do
                    local ac_guid = (type(v) == "string" and #v > 8) and v or ((type(k) == "string" and #k > 8) and k or nil)
                    if type(v) == "table" and v.guid then ac_guid = v.guid end

                    if ac_guid then
                        local okAc, ac = pcall(ScenEdit_GetUnit, { guid = ac_guid })
                        if okAc and ac then
                            local classStr = tostring(ac.classname or ac.name or ""):upper()
                            local typeStr = tostring(ac.type or ""):upper()
                            local isUAV = (classStr:find("UAV") ~= nil or typeStr:find("UAV") ~= nil)
                            local maxSafeSS = isUAV and DWE_CONFIG.UAVFlightSeaStateMax or DWE_CONFIG.MannedFlightSeaStateMax
                            local heldKey = "DWE_HELD_AC_" .. tostring(ac.guid or ac_guid)
                            local wasHeld = (ScenEdit_GetKeyValue(heldKey) == "true")

                            -- SEAS EXCEED SAFE FLIGHT LIMITS
                            if localSeaState > maxSafeSS then
                                -- Check readiness safely without type crash
                                local rtStr = tostring(ac.readytime or "0")
                                local condStr = tostring(ac.condition or "")
                                local isReady = (rtStr == "0" or rtStr == "00:00:00" or rtStr == "" or condStr == "Ready")

                                if isReady or wasHeld then
                                    local holdMinutes = DWE_CONFIG.TickIntervalHours * 60
                                    ScenEdit_SetUnit({ guid = ac.guid, timetoready_minutes = holdMinutes })
                                    ScenEdit_SetKeyValue(heldKey, "true")
                                    groundedCount = groundedCount + 1
                                end
                            else
                                -- SEAS ARE SAFE: RESTORE READY STATUS IF PREVIOUSLY HELD BY DWE
                                if wasHeld then
                                    ScenEdit_SetUnit({ guid = ac.guid, timetoready_minutes = 0 })
                                    ScenEdit_SetKeyValue(heldKey, "")
                                    restoredCount = restoredCount + 1
                                    print(string.format("[DWE] Sea State calmed to %d in Zone '%s'. Cleared flight hold for: %s",
                                        localSeaState, zone.name, tostring(ac.name or ac.guid)))
                                end
                            end
                        end
                    end
                end
            end)
        end
    end

    if groundedCount > 0 or restoredCount > 0 then
        print(string.format("[DWE] Flight Deck Operations: %d aircraft held by weather, %d aircraft restored to ready.",
            groundedCount, restoredCount))
    end
end

--- Deliver HTML METOC Weather Bulletin to Player
function DWE.SendSITREP(zoneStates)
    if not DWE_CONFIG.ShowModalDialog and not DWE_CONFIG.SendSpecialMessage then return end

    local tick = tonumber(ScenEdit_GetKeyValue("DWE_TICK_COUNT")) or 1
    local scenarioHour = tick * DWE_CONFIG.TickIntervalHours
    local scenarioDay = math.floor(scenarioHour / 24) + 1

    -- In-game Zulu time formatting (e.g. "18:00Z" or fallback "T+12H ZULU")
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

    -- Build HTML Table rows for each configured operational zone
    local zoneRows = ""
    for _, zone in ipairs(DWE_CONFIG.Zones) do
        local zs = zoneStates[zone.id]
        if zs then
            -- Status Badge
            local badgeHtml = "<span style='color:#00e676; font-weight:bold;'>OPS NORMAL</span>"
            if zs.seaState >= 8 then
                badgeHtml = "<span style='color:#ff5252; font-weight:bold;'>ALL DECK OPS CEASED</span>"
            elseif zs.seaState >= 6 then
                badgeHtml = "<span style='color:#ffab00; font-weight:bold;'>MANNED OPS SUSPENDED</span>"
            elseif zs.seaState >= 5 then
                badgeHtml = "<span style='color:#ffd740; font-weight:bold;'>MARGINAL / HEAVY SWELL</span>"
            end

            -- Sea state color
            local ssColor = "#00e676"
            if zs.seaState >= 7 then
                ssColor = "#ff5252"
            elseif zs.seaState >= 5 then
                ssColor = "#ffab00"
            end

            local stormNotice = zs.inStorm and " <b style='color:#ff5252;'>[STORM FRONT ACTIVE]</b>" or ""

            zoneRows = zoneRows .. string.format([[
                <tr style='border-bottom: 1px solid #334155;'>
                    <td style='padding: 8px 10px; font-weight: bold; color: #f1f5f9;'>%s%s</td>
                    <td style='padding: 8px 10px; text-align: center; color: %s; font-weight: bold;'>SS %d (%s)</td>
                    <td style='padding: 8px 10px; text-align: center;'>%d &deg;C</td>
                    <td style='padding: 8px 10px; text-align: center;'>%d mm/h</td>
                    <td style='padding: 8px 10px; text-align: center;'>%d %%</td>
                    <td style='padding: 8px 10px; text-align: right;'>%s</td>
                </tr>
            ]], zone.name, stormNotice, ssColor, zs.seaState, DWE.GetSeaStateDescriptor(zs.seaState), zs.temp, zs.rain,
                math.floor(zs.clouds * 100), badgeHtml)
        end
    end

    local html = string.format([[
<div style='background: #0f172a; color: #e2e8f0; font-family: "Segoe UI", Arial, sans-serif; padding: 18px; border-radius: 8px; border: 1px solid #334155; line-height: 1.5; max-width: 900px;'>
    <div style='display: flex; justify-content: space-between; align-items: center; border-bottom: 2px solid #38bdf8; padding-bottom: 10px; margin-bottom: 15px;'>
        <div>
            <div style='font-size: 18px; font-weight: bold; color: #ffffff; letter-spacing: 0.5px;'>ROYAL NAVY METOC COMMAND &bull; METEOROLOGICAL DISPATCH</div>
        </div>
        <div style='text-align: right;'>
            <div style='font-size: 13px; font-weight: bold; color: #94a3b8;'>CAMPAIGN DAY %d &bull; %s</div>
        </div>
    </div>

    <table style='width: 100%%; border-collapse: collapse; font-size: 13px; margin-bottom: 16px;'>
        <thead>
            <tr style='background: #1e293b; color: #94a3b8; text-transform: uppercase; font-size: 11px; letter-spacing: 0.5px;'>
                <th style='padding: 8px 10px; text-align: left;'>Operational Zone</th>
                <th style='padding: 8px 10px; text-align: center;'>Sea State / Swell</th>
                <th style='padding: 8px 10px; text-align: center;'>Temp</th>
                <th style='padding: 8px 10px; text-align: center;'>Precip</th>
                <th style='padding: 8px 10px; text-align: center;'>Cloud Cover</th>
                <th style='padding: 8px 10px; text-align: right;'>Flight Deck Status</th>
            </tr>
        </thead>
        <tbody>
            %s
        </tbody>
    </table>

    <div style='background: #1e293b; border-left: 4px solid #38bdf8; padding: 10px 14px; font-size: 12px; color: #cbd5e1;'>
        <b style='color: #38bdf8;'>AIR OPERATIONS SAFETY MARGINS:</b> Naval flight decks operate under strict sea-keeping doctrine.
        Manned rotorcraft/STOVL operations are suspended when Sea State &ge; 6. Shipborne UAV recovery/launch is suspended at Sea State &ge; 8.
        Surface transit speed caps apply to escorts during severe storm swells.
    </div>
</div>
    ]], scenarioDay, timeStr, zoneRows)

    -- 1. Display guaranteed modal pop-up window to player (pauses clock, requires Acknowledge click)
    if DWE_CONFIG.ShowModalDialog then
        pcall(function()
            UI_CallAdvancedHTMLDialog("ROYAL NAVY METOC COMMAND • METEOROLOGICAL DISPATCH", html, { "Acknowledge" })
        end)
    end

    -- 2. Optional: Concurrently archive report into the in-game Message Log stream (disabled by default to avoid duplicates)
    if DWE_CONFIG.SendSpecialMessage then
        local playerSide = DWE.GetPlayerSide()
        local ok = pcall(ScenEdit_SpecialMessage, playerSide, html)
        if not ok then
            pcall(ScenEdit_SpecialMessage, "playerside", html)
        end
    end

    print("[DWE] METOC SITREP bulletin dispatched to player.")
end

-- ==============================================================================
-- MASTER TICKER ENTRY POINT
-- ==============================================================================

function DWE.Run()
    print("[DWE] Starting Dynamic Weather Engine execution cycle...")

    -- 1. Advance tick counter
    local tickCount = (tonumber(ScenEdit_GetKeyValue("DWE_TICK_COUNT")) or 0) + 1
    ScenEdit_SetKeyValue("DWE_TICK_COUNT", tostring(tickCount))
    ScenEdit_SetKeyValue("DWE_INITIALIZED", "true")

    -- 2. Update weather for Global Baseline
    local zoneStates = {}
    zoneStates["global"] = DWE.UpdateZoneWeather(DWE_CONFIG.Global)

    -- 3. Update weather for all configured Regional Zones
    for _, zone in ipairs(DWE_CONFIG.Zones) do
        zoneStates[zone.id] = DWE.UpdateZoneWeather(zone)
    end

    -- 4. Determine which zone drives CMO's physical ScenEdit_SetWeather()
    local syncWeather = zoneStates["global"]
    local syncZoneName = DWE_CONFIG.Global.name

    if DWE_CONFIG.EngineSyncZone and DWE_CONFIG.EngineSyncZone ~= "" then
        -- Find specified zone
        for _, zone in ipairs(DWE_CONFIG.Zones) do
            if zone.id == DWE_CONFIG.EngineSyncZone or zone.name == DWE_CONFIG.EngineSyncZone then
                syncWeather = zoneStates[zone.id]
                syncZoneName = zone.name
                break
            end
        end
    elseif DWE_CONFIG.FlagshipUnit and DWE_CONFIG.FlagshipUnit ~= "" then
        -- Dynamically match Flagship's current position
        local flagship = ScenEdit_GetUnit({ name = DWE_CONFIG.FlagshipUnit })
        if flagship then
            local fZone = DWE.GetUnitZone(flagship)
            syncWeather = zoneStates[fZone.id] or zoneStates["global"]
            syncZoneName = fZone.name
            print(string.format("[DWE] Flagship '%s' located in Zone '%s'. Synchronizing CMO engine weather.",
                flagship.name, fZone.name))
        end
    end

    -- 5. Synchronize CMO Engine Weather
    if syncWeather then
        ScenEdit_SetWeather(
            math.floor(syncWeather.temp),
            math.floor(syncWeather.rain),
            syncWeather.clouds,
            syncWeather.seaState
        )
        print(string.format(
            "[DWE] Set CMO Engine Weather -> Zone: %s | Temp: %d C | Rain: %d mm | Clouds: %.1f | Sea State: %d",
            syncZoneName, math.floor(syncWeather.temp), math.floor(syncWeather.rain), syncWeather.clouds,
            syncWeather.seaState))
    end

    -- 6. Apply Tactical Flight Deck Launch Limits
    local okDeck, errDeck = pcall(function() DWE.EnforceFlightDeckLimits(zoneStates) end)
    if not okDeck then
        print(string.format("[DWE] Warning in EnforceFlightDeckLimits: %s", tostring(errDeck)))
    end

    -- 7. Transmit METOC Weather SITREP
    local okSitrep, errSitrep = pcall(function() DWE.SendSITREP(zoneStates) end)
    if not okSitrep then
        print(string.format("[DWE] Warning in SendSITREP: %s", tostring(errSitrep)))
    end

    print("[DWE] Dynamic Weather Engine cycle completed successfully.")
end

-- Execute Engine Cycle
DWE.Run()
