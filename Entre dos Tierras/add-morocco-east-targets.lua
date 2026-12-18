-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) — OPERATION ALBORAN
-- SCRIPT: ONE-SHOT EASTERN & SOUTHERN MOROCCO TARGETS INITIALIZER v2
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Side: "Morocco"
-- Purpose:
--   Standalone idempotent one-shot script to spawn the 8 low-unit-count
--   Eastern & Southern Moroccan strategic Iskander target complexes (20 static
--   facilities total, 0 aircraft/radars) directly into an existing scenario
--   without re-running the full Moroccan initializer suite.
--   (These same 20 targets are also included in init-ad-fires-morocco.lua v4+.)
--
-- Targets (20 total facilities across 8 named groups):
--   Eastern (Béchar sector):
--     1. Errachidia — Moulay Ali Cherif Airfield & Army Base (3 units)
--     2. Boudnib — Eastern Garrison & Supply Depot (3 units)
--     3. Figuig — Border Garrison & Oasis Hub (2 units)
--     4. Tendrara — Gas Field & GME Pipeline Tie-In (2 units)
--   Southern (Tindouf sector):
--     5. Guelmim — Air Base (GMAG) & Southern HQ (3 units)
--     6. Assa-Zag — Armored & Artillery Logistics Hub (3 units)
--     7. Mahbes — Berm Sector HQ & Forward Landing Strip (2 units)
--     8. Zag — Forward Supply Base & Road Junction (2 units)
--
-- Usage:
--   Execute ONCE in the CMO Lua Console in Scenario Edit mode.
--   Safe to re-run: existing facilities with matching names are skipped.
-- ==============================================================================

local SIDE_NAME = "Morocco"

local TARGET_FACILITIES = {
    -- 1. Errachidia (Moulay Ali Cherif Airfield & Army Base) — 31.95°N, 4.40°W
    { category = "Errachidia", group = "Errachidia Airfield & Army Base", name = "Errachidia Airfield (GMFK)",                  dbid = 1877, lat = 31.9472, lon = -4.3983 },
    { category = "Errachidia", group = "Errachidia Airfield & Army Base", name = "Errachidia Army Base (Draa-Tafilalet HQ)",    dbid = 2419, lat = 31.9520, lon = -4.4050 },
    { category = "Errachidia", group = "Errachidia Airfield & Army Base", name = "Errachidia Forward Ammo Bunker",              dbid = 322,  lat = 31.9540, lon = -4.4010 },

    -- 2. Boudnib (Eastern Garrison & Supply Depot) — 31.94°N, 3.60°W
    { category = "Boudnib",    group = "Boudnib Eastern Garrison & Depot", name = "Boudnib Eastern Garrison",                   dbid = 2419, lat = 31.9400, lon = -3.6000 },
    { category = "Boudnib",    group = "Boudnib Eastern Garrison & Depot", name = "Boudnib Forward Ammo Depot",                 dbid = 322,  lat = 31.9425, lon = -3.5960 },
    { category = "Boudnib",    group = "Boudnib Eastern Garrison & Depot", name = "Boudnib Forward Fuel Depot",                 dbid = 76,   lat = 31.9375, lon = -3.5960 },

    -- 3. Figuig (Border Garrison & Oasis Hub) — 32.11°N, 1.23°W
    { category = "Figuig",     group = "Figuig Border Garrison",           name = "Figuig Border Garrison",                     dbid = 2419, lat = 32.1100, lon = -1.2300 },
    { category = "Figuig",     group = "Figuig Border Garrison",           name = "Figuig Frontier Guard & Observation Post",   dbid = 617,  lat = 32.1120, lon = -1.2240 },

    -- 4. Tendrara (Gas Field & GME Pipeline Tie-In) — 33.05°N, 2.00°W
    { category = "Tendrara",   group = "Tendrara Gas Field & Pipeline",    name = "Tendrara Gas Processing Plant",              dbid = 149,  lat = 33.0500, lon = -2.0000 },
    { category = "Tendrara",   group = "Tendrara Gas Field & Pipeline",    name = "Tendrara GME Pipeline Tie-In",               dbid = 603,  lat = 33.0540, lon = -1.9950 },

    -- 5. Guelmim (Air Base GMAG & Southern HQ) — 29.03°N, 10.05°W
    { category = "Guelmim",    group = "Guelmim Air Base & Southern HQ",   name = "Guelmim Air Base (GMAG)",                   dbid = 1877, lat = 29.0267, lon = -10.0504 },
    { category = "Guelmim",    group = "Guelmim Air Base & Southern HQ",   name = "Guelmim Southern Zone HQ (C3M)",            dbid = 100,  lat = 29.0320, lon = -10.0560 },
    { category = "Guelmim",    group = "Guelmim Air Base & Southern HQ",   name = "Guelmim Southern Logistics Base",           dbid = 2419, lat = 29.0340, lon = -10.0450 },

    -- 6. Assa-Zag (Armored & Artillery Logistics Hub) — 28.61°N, 9.43°W
    { category = "Assa-Zag",   group = "Assa-Zag Logistics Hub",           name = "Assa-Zag Rear Garrison",                    dbid = 2419, lat = 28.6100, lon = -9.4300 },
    { category = "Assa-Zag",   group = "Assa-Zag Logistics Hub",           name = "Assa-Zag Artillery Ammo Depot",             dbid = 322,  lat = 28.6130, lon = -9.4250 },
    { category = "Assa-Zag",   group = "Assa-Zag Logistics Hub",           name = "Assa-Zag Armored Fuel Depot",               dbid = 76,   lat = 28.6070, lon = -9.4250 },

    -- 7. Mahbes (Berm HQ & Landing Strip) — 27.42°N, 9.05°W
    { category = "Mahbes",     group = "Mahbes Berm Base & Airstrip",      name = "Mahbes Berm Sector HQ",                     dbid = 2419, lat = 27.4240, lon = -9.0440 },
    { category = "Mahbes",     group = "Mahbes Berm Base & Airstrip",      name = "Mahbes Forward Landing Strip",              dbid = 1593, lat = 27.4160, lon = -9.0580 },

    -- 8. Zag (Forward Base & Road Junction) — 28.02°N, 9.29°W
    { category = "Zag",        group = "Zag Forward Base & Junction",      name = "Zag Forward Supply Base",                   dbid = 2419, lat = 28.0200, lon = -9.2900 },
    { category = "Zag",        group = "Zag Forward Base & Junction",      name = "Zag Military Road Junction Post",           dbid = 617,  lat = 28.0160, lon = -9.2860 },
}

-- ------------------------------------------------------------------------------
-- Helpers
-- ------------------------------------------------------------------------------
local function IndexExistingFacilities(sideName)
    local byName = {}
    local okS, sideObj = pcall(VP_GetSide, { side = sideName })
    if not okS or not sideObj then return byName end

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
local function RunAddTargets()
    print("==============================================================================")
    print("[MOROCCO TARGETS v2] Spawning Eastern & Southern Iskander targets for Side: " .. SIDE_NAME)
    print("==============================================================================")

    local okSide, sideObj = pcall(VP_GetSide, { side = SIDE_NAME })
    if not okSide or not sideObj then
        print("[MOROCCO TARGETS v2] ERROR: Side '" .. SIDE_NAME .. "' does not exist in scenario.")
        return
    end

    local existing = IndexExistingFacilities(SIDE_NAME)
    local created = 0
    local skipped = 0
    local failed  = 0

    for _, fac in ipairs(TARGET_FACILITIES) do
        if existing[fac.name:lower()] then
            print(string.format("[MOROCCO TARGETS v2] SKIP (already exists): %s", fac.name))
            skipped = skipped + 1
        else
            local okFac, unit = pcall(function()
                return ScenEdit_AddUnit({
                    side      = SIDE_NAME,
                    type      = "Facility",
                    dbid      = fac.dbid,
                    name      = fac.name,
                    latitude  = fac.lat,
                    longitude = fac.lon,
                })
            end)

            if okFac and unit and unit.guid then
                if fac.group then
                    pcall(function()
                        ScenEdit_SetUnit({ guid = unit.guid, group = fac.group })
                    end)
                end
                created = created + 1
                existing[fac.name:lower()] = unit.guid
                print(string.format("[MOROCCO TARGETS v2] Created [%s -> %s]: %s (DBID %d) at %.4f, %.4f -> %s",
                    fac.category, tostring(fac.group or "-"), fac.name, fac.dbid, fac.lat, fac.lon, unit.guid))
            else
                failed = failed + 1
                print(string.format("[MOROCCO TARGETS v2] ERROR spawning '%s' (DBID %d at %.4f, %.4f): %s",
                    fac.name, fac.dbid, fac.lat, fac.lon, tostring(unit)))
            end
        end
    end

    print("------------------------------------------------------------------------------")
    print(string.format("[MOROCCO TARGETS v2] Complete: created=%d, skipped=%d, failed=%d (Total=%d)",
        created, skipped, failed, #TARGET_FACILITIES))
    print("==============================================================================")
end

RunAddTargets()
