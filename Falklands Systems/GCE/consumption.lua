-- ==============================================================================
-- FALKLANDS 2027: ABSTRACTED GROUND CONTROL ENGINE (GCE)
-- SCRIPT 2: CONSUMPTION INFILTRATION SCRIPT (SELF-CONTAINED) v7
-- ==============================================================================
-- USAGE AND BORROWING:
-- If you utilize this engine or its core functions in your own public scenario,
-- I would highly appreciate a small credit to the original author and scenario
-- in your scenario description. Thank you and enjoy the game!
-- ==============================================================================
-- README & IMPLEMENTATION GUIDE
--
-- PURPOSE:
-- Scans designated strategic zones for newly arrived friendly ground units,
-- converts those units into numerical "Combat Power" points, saves those points
-- to the Key-Value (KV) store, and deletes the physical units from the map.
--
-- CMO EVENT ENGINE INTEGRATION:
-- 1. Trigger: 'Regular Time' trigger set to evaluate every 15 or 30 minutes, or
--    'Unit Remains in Area' for instant processing.
-- 2. Action: Lua Script Action (paste this entire block).
-- 3. Condition: "Scenario Has Started" (prevents editor accidents).
--
-- MAP & REFERENCE POINT (RP) REQUIREMENTS:
-- - Boundary RPs MUST be named sequentially using the zone name as a prefix
--   (e.g., "ZONE_SAN_CARLOS_1", "ZONE_SAN_CARLOS_2").
-- - Do NOT include the word "[CTRL" in your boundary RP names.
--
-- API USAGE NOTES:
-- - Utilizes the Side wrapper method `unitsInArea({Area})` which returns a
--   table of unit descriptors, optionally filtered.
-- - Extracts the `.guid` property from each descriptor to fetch the actual
--   unit wrapper via `ScenEdit_GetUnit`.
-- ==============================================================================

local GCE_Zones = {
    "ZONE_SAN_CARLOS",
    "ZONE_BLUFF_COVE",
    "ZONE_GOOSE_GREEN",
    "ZONE_MT_KENT",
    "ZONE_FALKLAND_SOUND",
    "ZONE_PORT_HOWARD",
    "ZONE_FOX_BAY",
    "ZONE_TEAL_INLET",
    "ZONE_PEBBLE_ISLAND",
    "ZONE_STANLEY",
    "ZONE_PLEASANT"
}

local GCE_UnitPowerMapping = {
    -- UK Forces
    ["Royal Marine Strike Team"]      = 30,
    ["Royal Marine Commando Coy"]     = 120,
    ["SAS Troop"]                     = 80,
    ["SBS Troop"]                     = 80,
    ["Pathfinder Platoon"]            = 70,
    ["Parachute Regiment Coy"]        = 110,
    ["Gurkha Rifles Coy"]             = 110,
    ["L118 Light Gun Battery"]        = 100,
    ["Exactor (Spike NLOS) Battery"]  = 150,
    ["Javelin ATGM Section"]          = 40,
    ["Starstreak HVM Troop"]          = 50,
    ["Combat Engineer Troop"]         = 60,

    -- ARG Forces
    ["Comandos Anfibios Group"]       = 80,
    ["Buzos Tacticos"]                = 80,
    ["IMARA Marine Coy"]              = 110,
    ["FDR Paratrooper Coy"]           = 100,
    ["Mechanized Infantry Coy (TAM)"] = 130,
    ["Motorized Infantry Coy"]        = 90,
    ["Conscript Platoon"]             = 20,
    ["Oto Melara 105mm Battery"]      = 80,
    ["CITEDEF 155mm Battery"]         = 120,
    ["RBS-70 MANPADS Section"]        = 40,
    ["Exocet Coastal Battery"]        = 150
}

local function IsDevMode()
    local val = ScenEdit_GetKeyValue("FALKL_DEV_MODE")
    if val == "false" or val == "0" or val == "FALSE" then
        return false
    end
    return true
end

function GCE_ConsumeForces()
    local logMessages = {}
    local devMode = IsDevMode()
    local ukSide = VP_GetSide({ side = "UK" })

    -- GUARD CLAUSE: Safely abort if the UK side doesn't exist
    if ukSide == nil then
        print("GCE Error: Side 'UK' not found. Cannot run consumption.")
        return
    end

    -- 1. FAST DESCRIPTOR PRE-FILTER:
    -- Query lightweight unit descriptors on side UK without fetching heavy C# unit wrappers.
    -- If no consumable ground combat units are present on the map, EXIT IMMEDIATELY.
    -- This saves 11,000 polygon raycasts and 330+ ScenEdit_GetUnit calls on static airport/city buildings every 15 minutes!
    local facDescs = nil
    if ukSide.unitsBy then
        local ok, list = pcall(function() return ukSide:unitsBy("Facility", nil, nil) end)
        if ok and list and type(list) == "table" then facDescs = list end
        if not facDescs then
            local ok1, list1 = pcall(function() return ukSide:unitsBy("Facility") end)
            if ok1 and list1 and type(list1) == "table" then facDescs = list1 end
        end
        -- If unitsBy exists on the C# engine wrapper, NEVER fall back to ukSide.units!
        if not facDescs then facDescs = {} end
    end
    if not facDescs then facDescs = ukSide.units or {} end

    local candidateUnits = {}
    for _, desc in ipairs(facDescs) do
        local dName = desc.name or ""
        for mapName, pointValue in pairs(GCE_UnitPowerMapping) do
            if string.find(dName, mapName, 1, true) then
                table.insert(candidateUnits, { guid = desc.guid, name = dName, power = pointValue })
                break
            end
        end
    end

    -- If no consumable ground troops exist anywhere on side UK, exit in 0.05ms!
    if #candidateUnits == 0 then
        if devMode then
            print("[GCE CONSUMPTION DEBUG] No consumable ground combat units deployed on map; skipping zone scans.")
        end
        return
    end

    local candLookup = {}
    for _, c in ipairs(candidateUnits) do
        candLookup[c.guid] = c
    end

    local allUK_RPs = ukSide.rps or ScenEdit_GetReferencePoints({ side = "UK" }) or {}
    local totalUnitsInfiltrated = 0

    if devMode then
        print(string.format("[GCE CONSUMPTION DEBUG] Found %d candidate ground units; evaluating zone polygons...", #candidateUnits))
    end

    for _, zoneName in ipairs(GCE_Zones) do
        local zonePolygon = {}

        -- Safely check if rps exists before attempting to iterate over it
        for _, rp in ipairs(allUK_RPs) do
            if string.find(rp.name, zoneName, 1, true) and not string.find(rp.name, "%[CTRL") then
                table.insert(zonePolygon, rp.name)
            end
        end

        if #zonePolygon >= 3 then
            local unitsInZone = ukSide:unitsInArea({ Area = zonePolygon })

            if unitsInZone ~= nil then
                local zonePointsAdded = 0
                local unitsConsumedList = {}

                for _, u_descriptor in ipairs(unitsInZone) do
                    local cand = candLookup[u_descriptor.guid]
                    if cand then
                        -- Only fetch full unit wrapper for confirmed candidate units!
                        local unit = ScenEdit_GetUnit({ guid = cand.guid })

                        if unit ~= nil and unit.type == 'Facility' then
                            local currentPower = tonumber(ScenEdit_GetKeyValue("ZCTRL_" .. zoneName .. "_UK_PWR")) or 0
                            ScenEdit_SetKeyValue("ZCTRL_" .. zoneName .. "_UK_PWR", currentPower + cand.power)

                            zonePointsAdded = zonePointsAdded + cand.power
                            totalUnitsInfiltrated = totalUnitsInfiltrated + 1
                            table.insert(unitsConsumedList, cand.name)

                            if devMode then
                                print(string.format("  [+] INFILTRATED: %s | Zone: %s | Value: +%d PWR | New Total: %d PWR (Unit Deleted from Map)",
                                    cand.name, zoneName, cand.power, currentPower + cand.power))
                            end

                            ScenEdit_DeleteUnit({ guid = unit.guid })
                            candLookup[cand.guid] = nil -- Mark consumed
                        end
                    end
                end

                if zonePointsAdded > 0 then
                    local msg = string.format(
                        "[LOGISTICS NET] Deployment successful at %s. +%d Combat Power.\nUnits Integrated:\n- %s",
                        zoneName, zonePointsAdded, table.concat(unitsConsumedList, "\n- "))
                    table.insert(logMessages, msg)
                end
            end
        end
    end

    if devMode then
        print(string.format("[GCE CONSUMPTION DEBUG] Scan completed. Infiltrated %d units into tactical reserves.", totalUnitsInfiltrated))
    end

    if #logMessages > 0 then
        local finalLog = table.concat(logMessages, "\n\n")
        ScenEdit_SpecialMessage("UK", finalLog)
    end
end

GCE_ConsumeForces()

