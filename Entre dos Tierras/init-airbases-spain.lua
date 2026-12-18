-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) — OPERATION ALBORAN
-- SCRIPT: ONE-SHOT AIRBASE & AIRCRAFT INITIALIZER — SPAIN v5
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Side: "Spain"
-- Mode: Single-Unit Airfields (DBIDs 430, 1592, 1593, 1957, 1995) to minimize
--       scenario unit count on the Spanish side.
-- Coastal airfields (Gando, NAS Rota, San Javier, Melilla) are pulled ~1-1.5 NM
-- inland from shoreline coordinates so CMO never rejects placement over water.
--
-- Usage:
--   Execute ONCE in the CMO Lua Console in Scenario Edit mode.
--   Script is idempotent: existing bases with matching names are skipped.
-- ==============================================================================

local SIDE_NAME = "Spain"

-- Note on C295W MPA Persuader:
--   In DB3K v519, Spain's C-295MSA (DBID 6778) only carries a "Maritime Patrol"
--   loadout without ASW torpedoes or sonobuoys. To represent the ORBAT's 6x
--   C295W MPA (Persuader) with sonobuoys & lightweight torpedoes, DBID 754
--   (CN-235MPA Persuader [Meltem II], Loadout 2801) is used.

local AIRBASES = {
    {
        name = "Morón AB (Ala 11)",
        dbid = 430, -- Single-Unit Airfield (2x 3201-4000m Runways)
        lat = 37.1732,
        lon = -5.6049,
        aircraft = {
            -- 111 Escuadrón (20): 3x T1 (3804), 15x T2 (3229), 2x T2B Twin-Seater (3629)
            { dbid = 3804, loadoutid = 19163, qty = 3,  prefix = "111 Esc Typhoon T1",       role = "Point Defense / PGM Strike (GBU-48)" },
            { dbid = 3229, loadoutid = 17301, qty = 10, prefix = "111 Esc Typhoon T2",       role = "Heavy CAP (Meteor)" },
            { dbid = 3229, loadoutid = 17303, qty = 5,  prefix = "111 Esc Typhoon T2",       role = "Standard CAP (Meteor)" },
            { dbid = 3629, loadoutid = 17303, qty = 2,  prefix = "111 Esc Typhoon T2B",      role = "Standard CAP (Meteor, Twin-Seater)" },
            -- 113 Escuadrón (16, OCU / Reserve Combat): 7x T1 (3804), 7x T1B (3805), 2x T2B (3629)
            { dbid = 3804, loadoutid = 13970, qty = 4,  prefix = "113 Esc Typhoon T1",       role = "Heavy CAP / Cruise Intercept (AIM-120C-5)" },
            { dbid = 3804, loadoutid = 19163, qty = 3,  prefix = "113 Esc Typhoon T1",       role = "A2G Strike (GBU-48)" },
            { dbid = 3805, loadoutid = 5801,  qty = 4,  prefix = "113 Esc Typhoon T1B",      role = "Standard CAP / Intercept (AIM-120C-5, Twin-Seater)" },
            { dbid = 3805, loadoutid = 19162, qty = 3,  prefix = "113 Esc Typhoon T1B",      role = "A2G Strike (GBU-16, Twin-Seater)" },
            { dbid = 3629, loadoutid = 17303, qty = 2,  prefix = "113 Esc Typhoon T2B",      role = "Standard CAP (Meteor, Twin-Seater)" },
            -- 2x P-8A Poseidon (US Fast-Track)
            { dbid = 5759, loadoutid = 28503, qty = 2,  prefix = "Morón P-8A",              role = "ASW/ASuW (Harpoon + Mk54)" },
            -- 3x C295W MPA Persuader
            { dbid = 754,  loadoutid = 2801,  qty = 3,  prefix = "Morón C295W MPA",         role = "ASW (Mk46 + Sonobuoys)" },
            -- 4x MQ-9B SeaGuardian (Armed / ASW Maritime)
            { dbid = 8036, loadoutid = 31010, qty = 4,  prefix = "Morón MQ-9B SeaGuardian", role = "ASW/Maritime (Mk54 + Sonobuoys)" },
        }
    },
    {
        name = "Albacete AB (Ala 14)",
        dbid = 1592, -- Single-Unit Airfield (1x 3201-4000m Runway)
        lat = 38.9509,
        lon = -1.8679,
        aircraft = {
            -- 141 Escuadrón (18): 16x T2/T3A (3229), 2x T2/T3AB Twin-Seater (3629)
            { dbid = 3229, loadoutid = 17301, qty = 10, prefix = "141 Esc Typhoon T2/T3A",   role = "Heavy CAP (Meteor)" },
            { dbid = 3229, loadoutid = 19174, qty = 6,  prefix = "141 Esc Typhoon T2/T3A",   role = "Standoff/PGM Strike (GBU-24 + Meteor)" },
            { dbid = 3629, loadoutid = 17301, qty = 2,  prefix = "141 Esc Typhoon T2/T3AB",  role = "Heavy CAP (Meteor, Twin-Seater)" },
            -- 142 Escuadrón (14, Halcón I AESA): 10x T4 (5507), 4x T4B Twin-Seater (5508)
            { dbid = 5507, loadoutid = 17301, qty = 8,  prefix = "142 Esc Typhoon T4 Halcón",  role = "AESA Counter-Stealth Sweep (Meteor)" },
            { dbid = 5507, loadoutid = 30991, qty = 2,  prefix = "142 Esc Typhoon T4 Halcón",  role = "AESA Heavy CAP (Meteor + AIM-120C-7)" },
            { dbid = 5508, loadoutid = 17301, qty = 4,  prefix = "142 Esc Typhoon T4B Halcón", role = "AESA Counter-Stealth Sweep (Meteor, Twin-Seater)" },
        }
    },
    {
        name = "Torrejón AB (Ala 12 / 45 Grupo)",
        dbid = 1995, -- Single-Unit Airfield (1x 4000m+ Runway)
        lat = 40.4889,
        lon = -3.4379,
        aircraft = {
            -- 30x EF-18M Hornet
            { dbid = 7029, loadoutid = 17337, qty = 10, prefix = "Ala 12 EF-18M",      role = "Standoff Strike (Taurus)" },
            { dbid = 7029, loadoutid = 4670,  qty = 8,  prefix = "Ala 12 EF-18M",      role = "SEAD (HARM)" },
            { dbid = 7029, loadoutid = 4665,  qty = 6,  prefix = "Ala 12 EF-18M",      role = "ASuW (Harpoon)" },
            { dbid = 7029, loadoutid = 33415, qty = 6,  prefix = "Ala 12 EF-18M",      role = "CAP (AIM-120C-7)" },
            -- 3x A330-200 MRTT (hose-and-drogue only, no boom hardware; uses DBID 1850 / 10561)
            { dbid = 1850, loadoutid = 10561, qty = 3,  prefix = "45 Grupo A330 MRTT", role = "Tanker (Wing Drogue Only)" },
        }
    },
    {
        name = "Zaragoza AB (Ala 15 / Ala 31)",
        dbid = 430, -- Single-Unit Airfield (2x 3201-4000m Runways)
        lat = 41.6675,
        lon = -1.0330,
        aircraft = {
            -- 30x EF-18M Hornet
            { dbid = 7029, loadoutid = 17337, qty = 8,  prefix = "Ala 15 EF-18M",       role = "Standoff Strike (Taurus)" },
            { dbid = 7029, loadoutid = 4670,  qty = 8,  prefix = "Ala 15 EF-18M",       role = "SEAD (HARM)" },
            { dbid = 7029, loadoutid = 4665,  qty = 8,  prefix = "Ala 15 EF-18M",       role = "ASuW (Harpoon)" },
            { dbid = 7029, loadoutid = 33415, qty = 6,  prefix = "Ala 15 EF-18M",       role = "CAP (AIM-120C-7)" },
            -- 18x A400M Atlas
            { dbid = 1419, loadoutid = 17339, qty = 6,  prefix = "Ala 31 A400M Tanker", role = "Tanker (2x Buddy Stores)" },
            { dbid = 1419, loadoutid = 13793, qty = 12, prefix = "Ala 31 A400M",        role = "Airlift (30t Cargo)" },
        }
    },
    {
        name = "Gando AB (Ala 46)",
        dbid = 430,     -- Single-Unit Airfield (2x 3201-4000m Runways)
        lat = 27.9319,
        lon = -15.4150, -- Pulled ~1.5 NM inland (west) on Gran Canaria from shoreline
        aircraft = {
            -- 462 Escuadrón (16): 14x T3A (3229), 2x T3AB Twin-Seater (3629)
            { dbid = 3229, loadoutid = 17301, qty = 8,  prefix = "462 Esc Typhoon T3A",      role = "Canaries QRA / Heavy CAP (Meteor)" },
            { dbid = 3229, loadoutid = 17303, qty = 4,  prefix = "462 Esc Typhoon T3A",      role = "Standard CAP (Meteor)" },
            { dbid = 3229, loadoutid = 19171, qty = 2,  prefix = "462 Esc Typhoon T3A",      role = "Strike (GBU-48 + Meteor)" },
            { dbid = 3629, loadoutid = 17303, qty = 2,  prefix = "462 Esc Typhoon T3AB",     role = "Standard CAP (Meteor, Twin-Seater)" },
        }
    },
    {
        name = "NAS Rota",
        dbid = 430,    -- Single-Unit Airfield (2x 3201-4000m Runways)
        lat = 36.6700,
        lon = -6.3100, -- Pulled ~1.5 NM NE inland away from Bay of Cádiz
        aircraft = {
            -- 2x P-8A Poseidon
            { dbid = 5759, loadoutid = 28495, qty = 2,  prefix = "Rota P-8A",             role = "ASW (Mk54 + Sonobuoys)" },
            -- 12x F-35B Lightning II (staged for Juan Carlos I)
            { dbid = 7508, loadoutid = 10064, qty = 6,  prefix = "9a Esc F-35B",          role = "STOVL CAP (AIM-120D)" },
            { dbid = 7508, loadoutid = 18064, qty = 4,  prefix = "9a Esc F-35B",          role = "STOVL Strike (SDB-II)" },
            { dbid = 7508, loadoutid = 30281, qty = 2,  prefix = "9a Esc F-35B",          role = "STOVL DEAD (AARGM-ER)" },
            -- 6x AV-8B+ Harrier II Plus (Reserve)
            { dbid = 836,  loadoutid = 3,     qty = 6,  prefix = "Rota AV-8B+ (Reserve)", role = "Reserve [Available]" },
            -- 16x MH-60R Seahawk (staged for F-100 / F-110 decks)
            { dbid = 6994, loadoutid = 13419, qty = 12, prefix = "FLOAN MH-60R",          role = "ASW (Mk46 + Sonobuoys)" },
            { dbid = 6994, loadoutid = 6959,  qty = 4,  prefix = "FLOAN MH-60R",          role = "ASuW (Hellfire Heavy)" },
        }
    },
    {
        name = "San Javier AB (Cartagena)",
        dbid = 1592,   -- Single-Unit Airfield (1x 3201-4000m Runway)
        lat = 37.7880,
        lon = -0.8420, -- Pulled ~1.5 NM WNW inland away from Mar Menor
        aircraft = {
            -- 3x C295W MPA Persuader
            { dbid = 754, loadoutid = 2801, qty = 3, prefix = "San Javier C295W MPA", role = "ASW (Mk46 + Sonobuoys)" },
        }
    },
    {
        name = "Talavera la Real AB (Ala 23)",
        dbid = 1592, -- Single-Unit Airfield (1x 3201-4000m Runway)
        lat = 38.8850,
        lon = -6.8197,
        aircraft = {
            -- 4x MQ-9B SkyGuardian (Armed)
            { dbid = 7625, loadoutid = 34937, qty = 4, prefix = "Ala 23 MQ-9B", role = "Armed ISR/Strike (Hellfire + GBU-38)" },
        }
    },
    {
        name = "Almagro Heliport (FAMET BHELA I)",
        dbid = 1957, -- Single-Unit Airfield (Heliport)
        lat = 38.9517,
        lon = -3.7392,
        aircraft = {
            -- 18x HA-28 Tigre HAD-E
            { dbid = 3928, loadoutid = 19730, qty = 18, prefix = "BHELA I Tigre HAD-E", role = "Anti-Armor (Spike ER + Mistral)" },
        }
    },
    {
        name = "Colmenar Viejo Heliport (FAMET BHELTRA V)",
        dbid = 1957, -- Single-Unit Airfield (Heliport)
        lat = 40.6978,
        lon = -3.7656,
        aircraft = {
            -- 17x CH-47F Chinook
            { dbid = 5556, loadoutid = 25607, qty = 17, prefix = "BHELTRA V CH-47F", role = "Heavy Lift (33x Troops)" },
        }
    },
    {
        name = "Melilla Forward Airfield",
        dbid = 1593,   -- Single-Unit Airfield (1x 1401-2000m Runway)
        lat = 35.2760,
        lon = -2.9620, -- Pulled ~1.1 NM west/inland from Melilla coastline
        aircraft = {
            -- Empty forward staging / resupply strip
        }
    }
}

-- ------------------------------------------------------------------------------
-- Helpers
-- ------------------------------------------------------------------------------
local function EnsureSide(sideName)
    local sides = VP_GetSides() or {}
    for _, s in ipairs(sides) do
        local name = type(s) == "table" and s.name or tostring(s)
        if name == sideName then
            return true
        end
    end
    print("[SPAIN INIT] Creating missing side '" .. sideName .. "'...")
    local ok = pcall(function()
        ScenEdit_AddSide({ name = sideName })
    end)
    if not ok then
        pcall(function()
            ScenEdit_AddSide({ side = sideName })
        end)
    end
    return true
end

local function IndexExistingFacilities(sideName)
    local byName = {}
    local sideObj = VP_GetSide({ side = sideName })
    if not sideObj then return byName end

    local list = nil
    if sideObj.unitsBy then
        local ok, res = pcall(function() return sideObj:unitsBy("Facility") end)
        if ok and type(res) == "table" then list = res end
    end
    if not list and sideObj.units then
        list = {}
        for _, u in ipairs(sideObj.units) do
            if type(u) == "table" and u.name then
                table.insert(list, u)
            end
        end
    end
    if list then
        for _, u in ipairs(list) do
            if u.name then
                byName[u.name:lower()] = u
            end
        end
    end
    return byName
end

-- ------------------------------------------------------------------------------
-- Main Execution
-- ------------------------------------------------------------------------------
local function RunInit()
    print("==============================================================================")
    print("[ENTRE DOS TIERRAS] Initializing Airbases & Aircraft for Side: " .. SIDE_NAME)
    print("==============================================================================")

    EnsureSide(SIDE_NAME)
    local existing = IndexExistingFacilities(SIDE_NAME)

    local basesCreated = 0
    local basesSkipped = 0
    local basesFailed = 0
    local aircraftCreated = 0
    local aircraftFailed = 0

    for _, baseDef in ipairs(AIRBASES) do
        local match = existing[baseDef.name:lower()]
        if match and match.guid then
            print(string.format("[SPAIN INIT] SKIP (already exists): %s [%s]", baseDef.name, match.guid))
            basesSkipped = basesSkipped + 1
        else
            local okBase, baseUnit = pcall(function()
                return ScenEdit_AddUnit({
                    side = SIDE_NAME,
                    type = "Facility",
                    dbid = baseDef.dbid,
                    name = baseDef.name,
                    latitude = baseDef.lat,
                    longitude = baseDef.lon
                })
            end)

            if not okBase or not baseUnit or not baseUnit.guid then
                print(string.format("[SPAIN INIT] ERROR creating airbase '%s' (DBID %d at %.4f, %.4f): %s",
                    baseDef.name, baseDef.dbid, baseDef.lat, baseDef.lon, tostring(baseUnit)))
                basesFailed = basesFailed + 1
            else
                basesCreated = basesCreated + 1
                print(string.format("[SPAIN INIT] Created base: %s (DBID %d) at %.4f, %.4f -> %s",
                    baseDef.name, baseDef.dbid, baseDef.lat, baseDef.lon, baseUnit.guid))

                local seqByPrefix = {}
                local baseAcCount = 0
                for _, entry in ipairs(baseDef.aircraft) do
                    seqByPrefix[entry.prefix] = seqByPrefix[entry.prefix] or 0
                    for _ = 1, entry.qty do
                        seqByPrefix[entry.prefix] = seqByPrefix[entry.prefix] + 1
                        local acName = string.format("%s #%d", entry.prefix, seqByPrefix[entry.prefix])
                        local okAc, acUnit = pcall(function()
                            return ScenEdit_AddUnit({
                                side = SIDE_NAME,
                                type = "Aircraft",
                                name = acName,
                                dbid = entry.dbid,
                                loadoutid = entry.loadoutid,
                                base = baseUnit.guid
                            })
                        end)
                        if okAc and acUnit then
                            aircraftCreated = aircraftCreated + 1
                            baseAcCount = baseAcCount + 1
                        else
                            aircraftFailed = aircraftFailed + 1
                            print(string.format("[SPAIN INIT]   ERROR spawning %s (DBID %d, Loadout %d) at %s: %s",
                                acName, entry.dbid, entry.loadoutid, baseDef.name, tostring(acUnit)))
                        end
                    end
                end
                print(string.format("[SPAIN INIT]   -> Populated %d aircraft at %s", baseAcCount, baseDef.name))
            end
        end
    end

    print("------------------------------------------------------------------------------")
    print(string.format(
        "[SPAIN INIT] Complete: Bases created=%d, skipped=%d, failed=%d | Aircraft created=%d, failed=%d",
        basesCreated, basesSkipped, basesFailed, aircraftCreated, aircraftFailed))
    print("==============================================================================")
end

RunInit()
