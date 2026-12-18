-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) — OPERATION ALBORAN
-- SCRIPT: ONE-SHOT AD, COASTAL & FIRES INITIALIZER — MOROCCO v4
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Side: "Morocco"
-- Scope: End-2028 Moroccan Air Defense, EW Radars, Long-Range Rocket/Missile
--        Artillery & Eastern/Southern Strategic Targets (65 facilities total /
--        64 active with Oct 12-13 attrition):
--   - 4x Barak MX Batteries (DBID 4079 Barak 8 w/ EL/M-2084 MMR; Oujda eastern
--        battery skipped when APPLY_OCT12_ATTRITION = true)
--   - 4x FD-2000B / HQ-9BE Battalions (DBID 3637)
--   - 4x VL MICA Platoons (DBID 4334) + 2x Sky Dragon 50 Batteries (DBID 3186)
--   - 14x SHORAD Facilities (6x Tunguska-M1 [786], 2x Dog Ear [1261],
--         6x Chaparral [2238])
--   - 2x M142 HIMARS Batteries = 12 Launchers (DBID 4647)
--   - 6x PULS Rocket Artillery Platoons = 18 Launchers (DBID 3196 EXTRA)
--   - 6x PHL-03 / AR2 MLRS Batteries = 36 Launchers (DBID 4380)
--   - 3x GM 403 Ground Master EW Radars (DBID 2182)
--   - 10x Eastern Strategic Target Facilities (Errachidia, Boudnib, Figuig,
--         Tendrara)
--   - 10x Southern Strategic Target Facilities (Guelmim, Assa-Zag, Mahbes, Zag)
--
-- Pre-Scenario Attrition Toggle:
--   APPLY_OCT12_ATTRITION = true  -> Skips the eastern Oujda Barak MX battery
--                                    degraded in the Oct 12-13 Algerian strikes.
--   APPLY_OCT12_ATTRITION = false -> Spawns full peacetime End-2028 OOB.
--
-- Coastal sites (Ksar Sghir, Rabat, Casablanca, Nador, Kenitra, Laayoune) are
-- positioned inland to prevent CMO water placement rejections.
--
-- Usage:
--   Execute ONCE in the CMO Lua Console in Scenario Edit mode.
--   Script is idempotent: existing facilities with matching names are skipped.
-- ==============================================================================

local SIDE_NAME = "Morocco"
local APPLY_OCT12_ATTRITION = true

local FACILITIES = {
    -- --------------------------------------------------------------------------
    -- Barak MX (4 Batteries: 3 Active on Oct 14, DBID 4079)
    -- --------------------------------------------------------------------------
    { category = "Barak MX",         name = "Barak MX Bty #1 (Rabat)",                  dbid = 4079, lat = 33.9950, lon = -6.7800 },
    { category = "Barak MX",         name = "Barak MX Bty #2 (Ben Guerir AB)",          dbid = 4079, lat = 32.1450, lon = -7.8900 },
    { category = "Barak MX",         name = "Barak MX Bty #3 (Ksar Sghir / Strait)",    dbid = 4079, lat = 35.8100, lon = -5.5600 },
    { category = "Barak MX",         name = "Barak MX Bty #4 (Oujda — Eastern Border)", dbid = 4079, lat = 34.7700, lon = -1.9450, skipOnAttrition = true },

    -- --------------------------------------------------------------------------
    -- FD-2000B / HQ-9BE (4 Battalions, DBID 3637)
    -- --------------------------------------------------------------------------
    { category = "FD-2000B",         name = "FD-2000B Bn #1 (Kenitra / Rabat North)",   dbid = 3637, lat = 34.2800, lon = -6.5400 },
    { category = "FD-2000B",         name = "FD-2000B Bn #2 (Sidi Slimane AB)",         dbid = 3637, lat = 34.2500, lon = -6.0200 },
    { category = "FD-2000B",         name = "FD-2000B Bn #3 (Meknes AB)",               dbid = 3637, lat = 33.8900, lon = -5.5000 },
    { category = "FD-2000B",         name = "FD-2000B Bn #4 (Nador / Taza Corridor)",   dbid = 3637, lat = 35.0900, lon = -2.9700 },

    -- --------------------------------------------------------------------------
    -- VL MICA (4 Platoons, DBID 4334) & Sky Dragon 50 (2 Batteries, DBID 3186)
    -- --------------------------------------------------------------------------
    { category = "VL MICA & Sky Dragon", name = "VL MICA Plt #1 (Ksar Sghir Naval Base)", dbid = 4334, lat = 35.8150, lon = -5.5350 },
    { category = "VL MICA & Sky Dragon", name = "VL MICA Plt #2 (Ben Guerir AB)",         dbid = 4334, lat = 32.1200, lon = -7.9300 },
    { category = "VL MICA & Sky Dragon", name = "VL MICA Plt #3 (Sidi Slimane AB)",       dbid = 4334, lat = 34.2250, lon = -6.0650 },
    { category = "VL MICA & Sky Dragon", name = "VL MICA Plt #4 (Meknes AB)",             dbid = 4334, lat = 33.8650, lon = -5.5450 },
    { category = "VL MICA & Sky Dragon", name = "Sky Dragon 50 Bty #1 (Oujda)",           dbid = 3186, lat = 34.7600, lon = -1.9000 },
    { category = "VL MICA & Sky Dragon", name = "Sky Dragon 50 Bty #2 (Casablanca)",      dbid = 3186, lat = 33.5200, lon = -7.5600 },

    -- --------------------------------------------------------------------------
    -- SHORAD (6x Tunguska-M1 [786], 2x Dog Ear [1261], 6x Chaparral [2238])
    -- --------------------------------------------------------------------------
    { category = "SHORAD",           name = "Tunguska-M1 Plt #1 (Oujda North)",         dbid = 786,  lat = 34.7950, lon = -1.9100 },
    { category = "SHORAD",           name = "Tunguska-M1 Plt #2 (Oujda South)",         dbid = 786,  lat = 34.6750, lon = -1.9250 },
    { category = "SHORAD",           name = "Tunguska-M1 Plt #3 (Nador)",               dbid = 786,  lat = 35.1100, lon = -2.9600 },
    { category = "SHORAD",           name = "Tunguska-M1 Plt #4 (Meknes AB)",           dbid = 786,  lat = 33.8720, lon = -5.5320 },
    { category = "SHORAD",           name = "Tunguska-M1 Plt #5 (Sidi Slimane AB)",     dbid = 786,  lat = 34.2320, lon = -6.0550 },
    { category = "SHORAD",           name = "Tunguska-M1 Plt #6 (Ben Guerir AB)",       dbid = 786,  lat = 32.1380, lon = -7.9220 },

    { category = "SHORAD",           name = "Dog Ear Radar #1 (Oujda)",                 dbid = 1261, lat = 34.7500, lon = -1.9300 },
    { category = "SHORAD",           name = "Dog Ear Radar #2 (Nador)",                 dbid = 1261, lat = 35.1000, lon = -2.9500 },

    { category = "SHORAD",           name = "Chaparral Plt #1 (Ksar Sghir)",            dbid = 2238, lat = 35.8180, lon = -5.5500 },
    { category = "SHORAD",           name = "Chaparral Plt #2 (Kenitra AB)",            dbid = 2238, lat = 34.2980, lon = -6.5580 },
    { category = "SHORAD",           name = "Chaparral Plt #3 (Casablanca)",            dbid = 2238, lat = 33.5100, lon = -7.5750 },
    { category = "SHORAD",           name = "Chaparral Plt #4 (Oujda)",                 dbid = 2238, lat = 34.7800, lon = -1.9350 },
    { category = "SHORAD",           name = "Chaparral Plt #5 (Laayoune AB)",           dbid = 2238, lat = 27.1580, lon = -13.2000 },
    { category = "SHORAD",           name = "Chaparral Plt #6 (Ben Guerir AB)",         dbid = 2238, lat = 32.1260, lon = -7.9020 },

    -- --------------------------------------------------------------------------
    -- M142 HIMARS (2 Batteries x 6 Launchers = 12 Launchers, DBID 4647)
    -- --------------------------------------------------------------------------
    { category = "M142 HIMARS",      name = "HIMARS Bty #1 (Oujda / Eastern Border)",   dbid = 4647, lat = 34.6800, lon = -2.0100 },
    { category = "M142 HIMARS",      name = "HIMARS Bty #2 (Mahbes / Southern Front)",  dbid = 4647, lat = 27.4200, lon = -9.0500 },

    -- --------------------------------------------------------------------------
    -- PULS Rocket Artillery (6 Platoons x 3 Launchers = 18 Launchers, DBID 3196)
    -- --------------------------------------------------------------------------
    { category = "PULS MLRS",        name = "PULS Plt #1 (Oujda North)",                dbid = 3196, lat = 34.8100, lon = -1.9800 },
    { category = "PULS MLRS",        name = "PULS Plt #2 (Oujda South)",                dbid = 3196, lat = 34.6200, lon = -1.9600 },
    { category = "PULS MLRS",        name = "PULS Plt #3 (Bouarfa / Figuig North)",     dbid = 3196, lat = 32.5400, lon = -1.9700 },
    { category = "PULS MLRS",        name = "PULS Plt #4 (Bouarfa / Figuig South)",     dbid = 3196, lat = 32.4900, lon = -1.9400 },
    { category = "PULS MLRS",        name = "PULS Plt #5 (Mahbes)",                     dbid = 3196, lat = 27.4400, lon = -9.0800 },
    { category = "PULS MLRS",        name = "PULS Plt #6 (Smara)",                      dbid = 3196, lat = 26.7400, lon = -11.6700 },

    -- --------------------------------------------------------------------------
    -- PHL-03 / AR2 MLRS (6 Batteries x 6 Launchers = 36 Launchers, DBID 4380)
    -- --------------------------------------------------------------------------
    { category = "PHL-03 MLRS",      name = "PHL-03 Bty #1 (Oujda East)",               dbid = 4380, lat = 34.7100, lon = -1.9800 },
    { category = "PHL-03 MLRS",      name = "PHL-03 Bty #2 (Oujda West)",               dbid = 4380, lat = 34.6600, lon = -2.0600 },
    { category = "PHL-03 MLRS",      name = "PHL-03 Bty #3 (Bouarfa)",                  dbid = 4380, lat = 32.5200, lon = -2.0100 },
    { category = "PHL-03 MLRS",      name = "PHL-03 Bty #4 (Figuig Sector)",            dbid = 4380, lat = 32.1400, lon = -1.3200 },
    { category = "PHL-03 MLRS",      name = "PHL-03 Bty #5 (Mahbes)",                   dbid = 4380, lat = 27.3900, lon = -9.0200 },
    { category = "PHL-03 MLRS",      name = "PHL-03 Bty #6 (Laayoune)",                 dbid = 4380, lat = 27.1400, lon = -13.1800 },

    -- --------------------------------------------------------------------------
    -- National EW Radars (3x GM 403 Ground Master, DBID 2182)
    -- --------------------------------------------------------------------------
    { category = "EW Radar",         name = "GM 403 Radar #1 (Northern / Tetouan)",     dbid = 2182, lat = 35.6200, lon = -5.4200 },
    { category = "EW Radar",         name = "GM 403 Radar #2 (Eastern / Taourirt)",     dbid = 2182, lat = 34.4100, lon = -2.8900 },
    { category = "EW Radar",         name = "GM 403 Radar #3 (Central / Ben Guerir)",   dbid = 2182, lat = 32.1600, lon = -7.8800 },

    -- --------------------------------------------------------------------------
    -- Eastern & Southern Strategic Targets (10 facilities across 4 low-unit sites)
    -- --------------------------------------------------------------------------
    -- 1. Errachidia (Moulay Ali Cherif Airfield & Army Base) — 31.95°N, 4.40°W
    { category = "Eastern Targets", group = "Errachidia Airfield & Army Base",  name = "Errachidia Airfield (GMFK)",                dbid = 1877, lat = 31.9472, lon = -4.3983 },
    { category = "Eastern Targets", group = "Errachidia Airfield & Army Base",  name = "Errachidia Army Base (Draa-Tafilalet HQ)",  dbid = 2419, lat = 31.9520, lon = -4.4050 },
    { category = "Eastern Targets", group = "Errachidia Airfield & Army Base",  name = "Errachidia Forward Ammo Bunker",            dbid = 322,  lat = 31.9540, lon = -4.4010 },
    -- 2. Boudnib (Eastern Garrison & Supply Depot) — 31.94°N, 3.60°W
    { category = "Eastern Targets", group = "Boudnib Eastern Garrison & Depot", name = "Boudnib Eastern Garrison",                  dbid = 2419, lat = 31.9400, lon = -3.6000 },
    { category = "Eastern Targets", group = "Boudnib Eastern Garrison & Depot", name = "Boudnib Forward Ammo Depot",                dbid = 322,  lat = 31.9425, lon = -3.5960 },
    { category = "Eastern Targets", group = "Boudnib Eastern Garrison & Depot", name = "Boudnib Forward Fuel Depot",                dbid = 76,   lat = 31.9375, lon = -3.5960 },
    -- 3. Figuig (Border Garrison & Oasis Hub) — 32.11°N, 1.23°W
    { category = "Eastern Targets", group = "Figuig Border Garrison",           name = "Figuig Border Garrison",                    dbid = 2419, lat = 32.1100, lon = -1.2300 },
    { category = "Eastern Targets", group = "Figuig Border Garrison",           name = "Figuig Frontier Guard & Observation Post",  dbid = 617,  lat = 32.1120, lon = -1.2240 },
    -- 4. Tendrara (Gas Field & GME Pipeline Tie-In) — 33.05°N, 2.00°W
    { category = "Eastern Targets", group = "Tendrara Gas Field & Pipeline",    name = "Tendrara Gas Processing Plant",             dbid = 149,  lat = 33.0500, lon = -2.0000 },
    { category = "Eastern Targets", group = "Tendrara Gas Field & Pipeline",    name = "Tendrara GME Pipeline Tie-In",              dbid = 603,  lat = 33.0540, lon = -1.9950 },

    -- --------------------------------------------------------------------------
    -- Southern Strategic Targets (10 facilities across 4 low-unit sites)
    -- --------------------------------------------------------------------------
    -- 5. Guelmim (Air Base GMAG & Southern HQ) — 29.03°N, 10.05°W
    { category = "Southern Targets", group = "Guelmim Air Base & Southern HQ",  name = "Guelmim Air Base (GMAG)",                 dbid = 1877, lat = 29.0267, lon = -10.0504 },
    { category = "Southern Targets", group = "Guelmim Air Base & Southern HQ",  name = "Guelmim Southern Zone HQ (C3M)",          dbid = 100,  lat = 29.0320, lon = -10.0560 },
    { category = "Southern Targets", group = "Guelmim Air Base & Southern HQ",  name = "Guelmim Southern Logistics Base",         dbid = 2419, lat = 29.0340, lon = -10.0450 },
    -- 6. Assa-Zag (Armored & Artillery Logistics Hub) — 28.61°N, 9.43°W
    { category = "Southern Targets", group = "Assa-Zag Logistics Hub",          name = "Assa-Zag Rear Garrison",                  dbid = 2419, lat = 28.6100, lon = -9.4300 },
    { category = "Southern Targets", group = "Assa-Zag Logistics Hub",          name = "Assa-Zag Artillery Ammo Depot",           dbid = 322,  lat = 28.6130, lon = -9.4250 },
    { category = "Southern Targets", group = "Assa-Zag Logistics Hub",          name = "Assa-Zag Armored Fuel Depot",             dbid = 76,   lat = 28.6070, lon = -9.4250 },
    -- 7. Mahbes (Berm HQ & Landing Strip) — 27.42°N, 9.05°W
    { category = "Southern Targets", group = "Mahbes Berm Base & Airstrip",     name = "Mahbes Berm Sector HQ",                   dbid = 2419, lat = 27.4240, lon = -9.0440 },
    { category = "Southern Targets", group = "Mahbes Berm Base & Airstrip",     name = "Mahbes Forward Landing Strip",            dbid = 1593, lat = 27.4160, lon = -9.0580 },
    -- 8. Zag (Forward Base & Road Junction) — 28.02°N, 9.29°W
    { category = "Southern Targets", group = "Zag Forward Base & Junction",     name = "Zag Forward Supply Base",                 dbid = 2419, lat = 28.0200, lon = -9.2900 },
    { category = "Southern Targets", group = "Zag Forward Base & Junction",     name = "Zag Military Road Junction Post",         dbid = 617,  lat = 28.0160, lon = -9.2860 },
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
    print("[MOROCCO AD/FIRES] Creating missing side '" .. sideName .. "'...")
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
    print("[ENTRE DOS TIERRAS] Initializing AD, Coastal & Fires for Side: " .. SIDE_NAME)
    print("[MOROCCO AD/FIRES] Pre-scenario Oct 12-13 attrition mode: " .. tostring(APPLY_OCT12_ATTRITION))
    print("==============================================================================")

    EnsureSide(SIDE_NAME)
    local existing = IndexExistingFacilities(SIDE_NAME)

    local created = 0
    local skipped = 0
    local attrited = 0
    local failed = 0
    local catCounts = {}
    local catOrder = {}

    for _, fac in ipairs(FACILITIES) do
        if not catCounts[fac.category] then
            catCounts[fac.category] = { created = 0, skipped = 0, attrited = 0, failed = 0 }
            table.insert(catOrder, fac.category)
        end

        if APPLY_OCT12_ATTRITION and fac.skipOnAttrition then
            print(string.format("[MOROCCO AD/FIRES] ATTRITED (Oct 12-13 strikes): %s", fac.name))
            attrited = attrited + 1
            catCounts[fac.category].attrited = catCounts[fac.category].attrited + 1
        elseif existing[fac.name:lower()] then
            print(string.format("[MOROCCO AD/FIRES] SKIP (already exists): %s", fac.name))
            skipped = skipped + 1
            catCounts[fac.category].skipped = catCounts[fac.category].skipped + 1
        else
            local okFac, unit = pcall(function()
                return ScenEdit_AddUnit({
                    side = SIDE_NAME,
                    type = "Facility",
                    dbid = fac.dbid,
                    name = fac.name,
                    latitude = fac.lat,
                    longitude = fac.lon
                })
            end)

            if okFac and unit and unit.guid then
                if fac.group then
                    pcall(function()
                        ScenEdit_SetUnit({ guid = unit.guid, group = fac.group })
                    end)
                end
                created = created + 1
                catCounts[fac.category].created = catCounts[fac.category].created + 1
                existing[fac.name:lower()] = unit.guid
                print(string.format("[MOROCCO AD/FIRES] Created [%s]: %s (DBID %d) at %.4f, %.4f -> %s",
                    fac.category, fac.name, fac.dbid, fac.lat, fac.lon, unit.guid))
            else
                failed = failed + 1
                catCounts[fac.category].failed = catCounts[fac.category].failed + 1
                print(string.format("[MOROCCO AD/FIRES] ERROR spawning '%s' (DBID %d at %.4f, %.4f): %s",
                    fac.name, fac.dbid, fac.lat, fac.lon, tostring(unit)))
            end
        end
    end

    print("------------------------------------------------------------------------------")
    for _, cat in ipairs(catOrder) do
        local c = catCounts[cat]
        print(string.format("[MOROCCO AD/FIRES]   %-22s -> created=%d, skipped=%d, attrited=%d, failed=%d",
            cat, c.created, c.skipped, c.attrited, c.failed))
    end
    print(string.format("[MOROCCO AD/FIRES] Total Complete: created=%d, skipped=%d, attrited=%d, failed=%d (Defined=%d)",
        created, skipped, attrited, failed, #FACILITIES))
    print("==============================================================================")
end

RunInit()
