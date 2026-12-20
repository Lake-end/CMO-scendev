-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) — OPERATION ALBORAN
-- SCRIPT: ONE-SHOT IADS COMMAND & LOGISTICS NODES INITIALIZER (ALGERIA & MOROCCO) v1
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Sides: "Algeria" (24 units) & "Morocco" (15 units) -> 39 facilities total
-- Scope: Hardened Two-Node IADS Infrastructure + Layered Point-Defense SAMs
--   * Command Centers (autodetectable = true):
--       DBID 5   - Bunker (Large C3M, 1200 DP, Penetrators / Heavy Precision)
--   * Logistics Hubs (autodetectable = true):
--       DBID 322 - Ammo Bunker (Surface, 1600 DP, Hardened Ordnance Storage)
--   * Defending SAMs (autodetectable = false):
--       Algeria : Buk-M3 [2276], Buk-M2E [3138], Pantsir-SM [4130],
--                 Tor-M2KM [4834], Pantsir-S1E [3141]
--       Morocco : VL MICA [4334], Sky Dragon 50 [3186], Tunguska-M1 [786],
--                 Chaparral [2238]
--
-- Usage:
--   Execute ONCE in the CMO Lua Console in Scenario Edit mode.
--   Script is idempotent: existing facilities with matching names are skipped.
--   Pairs directly with mad-engine.lua (v6+).
-- ==============================================================================

local SIDE_TABLES = {
    {
        side = "Algeria",
        facilities = {
            -- ------------------------------------------------------------------
            -- Command Centers (4x Hardened C3M Bunkers, DBID 5)
            -- ------------------------------------------------------------------
            { category = "C2 Bunker",      name = "DAT Western Sector Command Bunker #1 (Oran / 2nd MR)",           dbid = 5,    lat = 35.6100, lon = -0.6200, autodetectable = true },
            { category = "C2 Bunker SAM",  name = "Buk-M3 Plt #5 (Oran DAT C2)",                                    dbid = 2276, lat = 35.6160, lon = -0.6120, autodetectable = false },
            { category = "C2 Bunker SAM",  name = "Pantsir-SM Plt #9 (Oran DAT C2)",                                dbid = 4130, lat = 35.6040, lon = -0.6280, autodetectable = false },

            { category = "C2 Bunker",      name = "DAT Western Frontier C2 Bunker #2 (Tlemcen)",                    dbid = 5,    lat = 34.8850, lon = -1.3150, autodetectable = true },
            { category = "C2 Bunker SAM",  name = "Buk-M2E Plt #5 (Tlemcen DAT C2)",                                dbid = 3138, lat = 34.8910, lon = -1.3070, autodetectable = false },
            { category = "C2 Bunker SAM",  name = "Tor-M2KM Plt #5 (Tlemcen DAT C2)",                               dbid = 4834, lat = 34.8790, lon = -1.3230, autodetectable = false },

            { category = "C2 Bunker",      name = "DAT National Air Defense Command Bunker #3 (Réghaïa / Algiers)", dbid = 5,    lat = 36.6900, lon =  3.3100, autodetectable = true },
            { category = "C2 Bunker SAM",  name = "Buk-M3 Plt #6 (Réghaïa DAT HQ)",                                 dbid = 2276, lat = 36.6960, lon =  3.3180, autodetectable = false },
            { category = "C2 Bunker SAM",  name = "Pantsir-SM Plt #10 (Réghaïa DAT HQ)",                            dbid = 4130, lat = 36.6840, lon =  3.3020, autodetectable = false },

            { category = "C2 Bunker",      name = "DAT Southern Sector Command Bunker #4 (Béchar / 3rd MR)",        dbid = 5,    lat = 31.6400, lon = -2.1900, autodetectable = true },
            { category = "C2 Bunker SAM",  name = "Buk-M2E Plt #6 (Béchar DAT C2)",                                 dbid = 3138, lat = 31.6460, lon = -2.1820, autodetectable = false },
            { category = "C2 Bunker SAM",  name = "Pantsir-S1E Plt #5 (Béchar DAT C2)",                             dbid = 3141, lat = 31.6340, lon = -2.1980, autodetectable = false },

            -- ------------------------------------------------------------------
            -- Logistics Hubs (4x Hardened SAM Ordnance Depots, DBID 322)
            -- ------------------------------------------------------------------
            { category = "Logistics Hub",  name = "DAT Western Missile Depot #1 (Sidi Bel Abbès)",                  dbid = 322,  lat = 35.1750, lon = -0.6100, autodetectable = true },
            { category = "Log Hub SAM",    name = "Buk-M3 Plt #7 (Sidi Bel Abbès Depot)",                           dbid = 2276, lat = 35.1810, lon = -0.6020, autodetectable = false },
            { category = "Log Hub SAM",    name = "Tor-M2KM Plt #6 (Sidi Bel Abbès Depot)",                         dbid = 4834, lat = 35.1690, lon = -0.6180, autodetectable = false },

            { category = "Logistics Hub",  name = "DAT Northwest Ordnance Complex #2 (Mascara)",                    dbid = 322,  lat = 35.3950, lon =  0.1450, autodetectable = true },
            { category = "Log Hub SAM",    name = "Buk-M2E Plt #7 (Mascara Depot)",                                 dbid = 3138, lat = 35.4010, lon =  0.1530, autodetectable = false },
            { category = "Log Hub SAM",    name = "Pantsir-SM Plt #11 (Mascara Depot)",                             dbid = 4130, lat = 35.3890, lon =  0.1370, autodetectable = false },

            { category = "Logistics Hub",  name = "DAT Central SAM Logistics Complex #3 (Blida / Algiers)",         dbid = 322,  lat = 36.4700, lon =  2.8100, autodetectable = true },
            { category = "Log Hub SAM",    name = "Buk-M3 Plt #8 (Blida Logistics Hub)",                            dbid = 2276, lat = 36.4760, lon =  2.8180, autodetectable = false },
            { category = "Log Hub SAM",    name = "Pantsir-SM Plt #12 (Blida Logistics Hub)",                       dbid = 4130, lat = 36.4640, lon =  2.8020, autodetectable = false },

            { category = "Logistics Hub",  name = "DAT Interior Missile Reserve Depot #4 (Ain Oussera)",            dbid = 322,  lat = 35.4800, lon =  2.9100, autodetectable = true },
            { category = "Log Hub SAM",    name = "Buk-M2E Plt #8 (Ain Oussera Depot)",                             dbid = 3138, lat = 35.4860, lon =  2.9180, autodetectable = false },
            { category = "Log Hub SAM",    name = "Tor-M2KM Plt #7 (Ain Oussera Depot)",                            dbid = 4834, lat = 35.4740, lon =  2.9020, autodetectable = false },
        },
    },
    {
        side = "Morocco",
        facilities = {
            -- ------------------------------------------------------------------
            -- Command Centers (3x Hardened C3M Bunkers, DBID 5)
            -- ------------------------------------------------------------------
            { category = "C2 Bunker",      name = "RMAF National Air Defense C2 Bunker #1 (Rabat / Salé)",          dbid = 5,    lat = 34.0450, lon = -6.7300, autodetectable = true },
            { category = "C2 Bunker SAM",  name = "VL MICA Plt #5 (Rabat AD C2)",                                   dbid = 4334, lat = 34.0510, lon = -6.7220, autodetectable = false },
            { category = "C2 Bunker SAM",  name = "Tunguska-M1 Plt #7 (Rabat AD C2)",                               dbid = 786,  lat = 34.0390, lon = -6.7380, autodetectable = false },

            { category = "C2 Bunker",      name = "RMAF Eastern Sector AD C2 Bunker #2 (Taza / Guercif)",           dbid = 5,    lat = 34.2300, lon = -3.3650, autodetectable = true },
            { category = "C2 Bunker SAM",  name = "Sky Dragon 50 Bty #3 (Guercif AD C2)",                           dbid = 3186, lat = 34.2360, lon = -3.3570, autodetectable = false },
            { category = "C2 Bunker SAM",  name = "Tunguska-M1 Plt #8 (Guercif AD C2)",                             dbid = 786,  lat = 34.2240, lon = -3.3730, autodetectable = false },

            { category = "C2 Bunker",      name = "RMAF Central Sector AD C2 Bunker #3 (Meknes / Fez)",             dbid = 5,    lat = 33.9150, lon = -5.2800, autodetectable = true },
            { category = "C2 Bunker SAM",  name = "VL MICA Plt #6 (Meknes-Fez AD C2)",                              dbid = 4334, lat = 33.9210, lon = -5.2720, autodetectable = false },
            { category = "C2 Bunker SAM",  name = "Chaparral Plt #7 (Meknes-Fez AD C2)",                            dbid = 2238, lat = 33.9090, lon = -5.2880, autodetectable = false },

            -- ------------------------------------------------------------------
            -- Logistics Hubs (2x Hardened SAM Ordnance Depots, DBID 322)
            -- ------------------------------------------------------------------
            { category = "Logistics Hub",  name = "RMAF Central SAM Ordnance Depot #1 (Khemisset)",                 dbid = 322,  lat = 33.8250, lon = -6.0650, autodetectable = true },
            { category = "Log Hub SAM",    name = "Sky Dragon 50 Bty #4 (Khemisset Depot)",                         dbid = 3186, lat = 33.8310, lon = -6.0570, autodetectable = false },
            { category = "Log Hub SAM",    name = "Tunguska-M1 Plt #9 (Khemisset Depot)",                           dbid = 786,  lat = 33.8190, lon = -6.0730, autodetectable = false },

            { category = "Logistics Hub",  name = "RMAF Southern Air Defense Logistics Depot #2 (Ben Guerir)",      dbid = 322,  lat = 32.1650, lon = -7.8900, autodetectable = true },
            { category = "Log Hub SAM",    name = "VL MICA Plt #7 (Ben Guerir AD Depot)",                           dbid = 4334, lat = 32.1710, lon = -7.8820, autodetectable = false },
            { category = "Log Hub SAM",    name = "Chaparral Plt #8 (Ben Guerir AD Depot)",                         dbid = 2238, lat = 32.1590, lon = -7.8980, autodetectable = false },
        },
    },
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
    print("[IADS NODES] Creating missing side '" .. sideName .. "'...")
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
        for _, desc in ipairs(list) do
            if desc.name then
                byName[desc.name:lower()] = desc.guid or true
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
    print("[ENTRE DOS TIERRAS] Initializing IADS C2 Bunkers, Logistics Depots & SAMs")
    print("==============================================================================")

    local grandCreated, grandSkipped, grandFailed, grandDefined = 0, 0, 0, 0

    for _, entry in ipairs(SIDE_TABLES) do
        local sideName = entry.side
        local facilities = entry.facilities or {}
        EnsureSide(sideName)
        local existing = IndexExistingFacilities(sideName)

        local created, skipped, failed = 0, 0, 0
        local catCounts, catOrder = {}, {}

        print(string.format("\n--- Side: %s (%d planned) ---", sideName, #facilities))

        for _, fac in ipairs(facilities) do
            if not catCounts[fac.category] then
                catCounts[fac.category] = { created = 0, skipped = 0, failed = 0 }
                table.insert(catOrder, fac.category)
            end

            if existing[fac.name:lower()] then
                print(string.format("[IADS NODES:%s] SKIP (already exists): %s", sideName, fac.name))
                skipped = skipped + 1
                catCounts[fac.category].skipped = catCounts[fac.category].skipped + 1
            else
                local okFac, unit = pcall(function()
                    return ScenEdit_AddUnit({
                        side           = sideName,
                        type           = "Facility",
                        dbid           = fac.dbid,
                        name           = fac.name,
                        latitude       = fac.lat,
                        longitude      = fac.lon,
                        autodetectable = (fac.autodetectable == true),
                    })
                end)

                if okFac and unit and unit.guid then
                    created = created + 1
                    catCounts[fac.category].created = catCounts[fac.category].created + 1
                    existing[fac.name:lower()] = unit.guid
                    print(string.format("[IADS NODES:%s] Created [%s]: %s (DBID %d, AutoDet=%s) at %.4f, %.4f -> %s",
                        sideName, fac.category, fac.name, fac.dbid, tostring(fac.autodetectable == true),
                        fac.lat, fac.lon, unit.guid))
                else
                    failed = failed + 1
                    catCounts[fac.category].failed = catCounts[fac.category].failed + 1
                    print(string.format("[IADS NODES:%s] ERROR spawning '%s' (DBID %d at %.4f, %.4f): %s",
                        sideName, fac.name, fac.dbid, fac.lat, fac.lon, tostring(unit)))
                end
            end
        end

        print("------------------------------------------------------------------------------")
        for _, cat in ipairs(catOrder) do
            local c = catCounts[cat]
            print(string.format("[IADS NODES:%s]   %-16s -> created=%d, skipped=%d, failed=%d",
                sideName, cat, c.created, c.skipped, c.failed))
        end
        print(string.format("[IADS NODES:%s] Side Total: created=%d, skipped=%d, failed=%d (Defined=%d)",
            sideName, created, skipped, failed, #facilities))

        grandCreated = grandCreated + created
        grandSkipped = grandSkipped + skipped
        grandFailed  = grandFailed + failed
        grandDefined = grandDefined + #facilities
    end

    print("\n==============================================================================")
    print(string.format("[IADS NODES] GRAND TOTAL: created=%d, skipped=%d, failed=%d (Defined=%d)",
        grandCreated, grandSkipped, grandFailed, grandDefined))
    print("==============================================================================")
end

RunInit()
