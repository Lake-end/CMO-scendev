-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) — OPERATION ALBORAN
-- SCRIPT: ONE-SHOT AD, COASTAL & FIRES INITIALIZER — SPAIN v2
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Side: "Spain"
-- Scope: End-2028 Air Defense, Coastal Defense, National EW Radars & Long-Range
--        Fires (44 facilities total):
--   - 6x Patriot PAC-3 MSE Batteries (DBID 4103)
--   - 6x NASAMS III Batteries w/ AMRAAM-ER (DBID 3374)
--   - 2x MIM-23 Hawk PIP III Batteries (DBID 805; RAAA 74 remaining after 4 donated to Ukraine)
--   - 18x SHORAD & C-UAS (10x Mistral III Plt [3523], 4x 35mm Skydor [4375],
--         4x Merop C-UAS [5604])
--   - 3x M142 HIMARS Batteries = 18 Launchers (1x PrSM [4175], 2x GMLRS [4647])
--   - 4x NSM Coastal Defense System Batteries (DBID 4855)
--   - 5x EW & Coastal Surveillance Radars (3x S-763 Lanza 3D [1872],
--         2x RAN-10S Pluto SIR [1110])
--
-- Coastal batteries & radars are placed ~1.2-5 NM inland so CMO never rejects
-- placement over water.
--
-- Usage:
--   Execute ONCE in the CMO Lua Console in Scenario Edit mode.
--   Script is idempotent: existing facilities with matching names are skipped.
-- ==============================================================================

local SIDE_NAME = "Spain"

local FACILITIES = {
    -- --------------------------------------------------------------------------
    -- Patriot PAC-3 MSE (6 Batteries, DBID 4103)
    -- --------------------------------------------------------------------------
    { category = "Patriot PAC-3 MSE", name = "Patriot Bty #1 (Strait / Tarifa)",      dbid = 4103, lat = 36.0450, lon = -5.5850 },
    { category = "Patriot PAC-3 MSE", name = "Patriot Bty #2 (Melilla)",              dbid = 4103, lat = 35.2840, lon = -2.9620 },
    { category = "Patriot PAC-3 MSE", name = "Patriot Bty #3 (NAS Rota)",             dbid = 4103, lat = 36.6850, lon = -6.2950 },
    { category = "Patriot PAC-3 MSE", name = "Patriot Bty #4 (Cartagena)",            dbid = 4103, lat = 37.6550, lon = -0.9950 },
    { category = "Patriot PAC-3 MSE", name = "Patriot Bty #5 (Morón AB)",             dbid = 4103, lat = 37.1600, lon = -5.5850 },
    { category = "Patriot PAC-3 MSE", name = "Patriot Bty #6 (Almería)",              dbid = 4103, lat = 36.8850, lon = -2.4450 },

    -- --------------------------------------------------------------------------
    -- NASAMS III w/ AMRAAM-ER (6 Batteries, DBID 3374)
    -- --------------------------------------------------------------------------
    { category = "NASAMS III",        name = "NASAMS III Bty #1 (Melilla)",           dbid = 3374, lat = 35.2740, lon = -2.9600 },
    { category = "NASAMS III",        name = "NASAMS III Bty #2 (Ceuta)",             dbid = 3374, lat = 35.8900, lon = -5.3520 },
    { category = "NASAMS III",        name = "NASAMS III Bty #3 (Cartagena)",         dbid = 3374, lat = 37.6480, lon = -0.9600 },
    { category = "NASAMS III",        name = "NASAMS III Bty #4 (Madrid / Torrejón)", dbid = 3374, lat = 40.4750, lon = -3.4200 },
    { category = "NASAMS III",        name = "NASAMS III Bty #5 (NAS Rota)",          dbid = 3374, lat = 36.6780, lon = -6.3200 },
    { category = "NASAMS III",        name = "NASAMS III Bty #6 (Gando / Las Palmas)",dbid = 3374, lat = 27.9450, lon = -15.4250 },

    -- --------------------------------------------------------------------------
    -- MIM-23 Hawk PIP III (2 Active Batteries, DBID 805 — RAAA 74)
    -- --------------------------------------------------------------------------
    { category = "MIM-23 Hawk PIP III", name = "MIM-23 Hawk PIP III Bty #1 (Seville / RAAA 74)", dbid = 805, lat = 37.2700, lon = -5.9200 },
    { category = "MIM-23 Hawk PIP III", name = "MIM-23 Hawk PIP III Bty #2 (Strait / San Roque)", dbid = 805, lat = 36.2450, lon = -5.4200 },

    -- --------------------------------------------------------------------------
    -- SHORAD & C-UAS (18 Units: 10x Mistral III, 4x 35mm Skydor, 4x C-UAS)
    -- --------------------------------------------------------------------------
    { category = "SHORAD & C-UAS",    name = "Mistral III Plt #1 (Melilla North)",    dbid = 3523, lat = 35.2910, lon = -2.9610 },
    { category = "SHORAD & C-UAS",    name = "Mistral III Plt #2 (Melilla South)",    dbid = 3523, lat = 35.2710, lon = -2.9610 },
    { category = "SHORAD & C-UAS",    name = "Mistral III Plt #3 (Ceuta West)",       dbid = 3523, lat = 35.8930, lon = -5.3560 },
    { category = "SHORAD & C-UAS",    name = "Mistral III Plt #4 (Ceuta South)",      dbid = 3523, lat = 35.8860, lon = -5.3490 },
    { category = "SHORAD & C-UAS",    name = "Mistral III Plt #5 (NAS Rota)",         dbid = 3523, lat = 36.6720, lon = -6.3020 },
    { category = "SHORAD & C-UAS",    name = "Mistral III Plt #6 (Morón AB)",         dbid = 3523, lat = 37.1810, lon = -5.6120 },
    { category = "SHORAD & C-UAS",    name = "Mistral III Plt #7 (Cartagena)",        dbid = 3523, lat = 37.6420, lon = -0.9850 },
    { category = "SHORAD & C-UAS",    name = "Mistral III Plt #8 (San Javier AB)",    dbid = 3523, lat = 37.7920, lon = -0.8480 },
    { category = "SHORAD & C-UAS",    name = "Mistral III Plt #9 (Albacete AB)",      dbid = 3523, lat = 38.9580, lon = -1.8750 },
    { category = "SHORAD & C-UAS",    name = "Mistral III Plt #10 (Gando AB)",        dbid = 3523, lat = 27.9360, lon = -15.4200 },

    { category = "SHORAD & C-UAS",    name = "Skydor 35mm Sec #1 (Melilla)",          dbid = 4375, lat = 35.2820, lon = -2.9580 },
    { category = "SHORAD & C-UAS",    name = "Skydor 35mm Sec #2 (Ceuta)",            dbid = 4375, lat = 35.8890, lon = -5.3460 },
    { category = "SHORAD & C-UAS",    name = "Skydor 35mm Sec #3 (NAS Rota)",         dbid = 4375, lat = 36.6660, lon = -6.3180 },
    { category = "SHORAD & C-UAS",    name = "Skydor 35mm Sec #4 (Cartagena)",        dbid = 4375, lat = 37.6510, lon = -1.0080 },

    { category = "SHORAD & C-UAS",    name = "C-UAS Sec #1 (Melilla)",                dbid = 5604, lat = 35.2780, lon = -2.9640 },
    { category = "SHORAD & C-UAS",    name = "C-UAS Sec #2 (Ceuta)",                  dbid = 5604, lat = 35.8940, lon = -5.3500 },
    { category = "SHORAD & C-UAS",    name = "C-UAS Sec #3 (Morón AB)",               dbid = 5604, lat = 37.1680, lon = -5.5950 },
    { category = "SHORAD & C-UAS",    name = "C-UAS Sec #4 (NAS Rota)",               dbid = 5604, lat = 36.6760, lon = -6.3050 },

    -- --------------------------------------------------------------------------
    -- M142 HIMARS (3 Batteries x 6 Launchers = 18 Launchers)
    -- --------------------------------------------------------------------------
    { category = "M142 HIMARS",       name = "HIMARS Bty #1 (Strait / Algeciras — PrSM)", dbid = 4175, lat = 36.1550, lon = -5.5000 },
    { category = "M142 HIMARS",       name = "HIMARS Bty #2 (Almería — GMLRS)",           dbid = 4647, lat = 36.9100, lon = -2.4100 },
    { category = "M142 HIMARS",       name = "HIMARS Bty #3 (Melilla — GMLRS)",           dbid = 4647, lat = 35.2800, lon = -2.9650 },

    -- --------------------------------------------------------------------------
    -- NSM Coastal Defense System (4 Batteries, DBID 4855)
    -- --------------------------------------------------------------------------
    { category = "NSM Coastal CDS",   name = "NSM CDS Bty #1 (Strait / Tarifa)",      dbid = 4855, lat = 36.0400, lon = -5.6200 },
    { category = "NSM Coastal CDS",   name = "NSM CDS Bty #2 (Strait / San Roque)",   dbid = 4855, lat = 36.2250, lon = -5.3900 },
    { category = "NSM Coastal CDS",   name = "NSM CDS Bty #3 (Almería)",              dbid = 4855, lat = 36.8750, lon = -2.4750 },
    { category = "NSM Coastal CDS",   name = "NSM CDS Bty #4 (Melilla)",              dbid = 4855, lat = 35.2880, lon = -2.9600 },

    -- --------------------------------------------------------------------------
    -- National EW & Coastal Surveillance Radars (5 Sites)
    -- --------------------------------------------------------------------------
    { category = "EW & Coastal Radar", name = "EVA 11 Radar (Alcalá de los Gazules)", dbid = 1872, lat = 36.4620, lon = -5.7240 },
    { category = "EW & Coastal Radar", name = "EVA 9 Radar (Motril / Alboran)",       dbid = 1872, lat = 36.8200, lon = -3.5200 },
    { category = "EW & Coastal Radar", name = "EVA 13 Radar (Sierra Espuña)",         dbid = 1872, lat = 37.8600, lon = -1.5650 },
    { category = "EW & Coastal Radar", name = "Coastal Surface Radar #1 (Strait / Tarifa)", dbid = 1110, lat = 36.0480, lon = -5.6050 },
    { category = "EW & Coastal Radar", name = "Coastal Surface Radar #2 (Almería)",   dbid = 1110, lat = 36.8780, lon = -2.4600 },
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
    print("[SPAIN AD/FIRES] Creating missing side '" .. sideName .. "'...")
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
    print("==============================================================================")

    EnsureSide(SIDE_NAME)
    local existing = IndexExistingFacilities(SIDE_NAME)

    local created = 0
    local skipped = 0
    local failed = 0
    local catCounts = {}
    local catOrder = {}

    for _, fac in ipairs(FACILITIES) do
        if not catCounts[fac.category] then
            catCounts[fac.category] = { created = 0, skipped = 0, failed = 0 }
            table.insert(catOrder, fac.category)
        end

        if existing[fac.name:lower()] then
            print(string.format("[SPAIN AD/FIRES] SKIP (already exists): %s", fac.name))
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
                created = created + 1
                catCounts[fac.category].created = catCounts[fac.category].created + 1
                existing[fac.name:lower()] = unit.guid
                print(string.format("[SPAIN AD/FIRES] Created [%s]: %s (DBID %d) at %.4f, %.4f -> %s",
                    fac.category, fac.name, fac.dbid, fac.lat, fac.lon, unit.guid))
            else
                failed = failed + 1
                catCounts[fac.category].failed = catCounts[fac.category].failed + 1
                print(string.format("[SPAIN AD/FIRES] ERROR spawning '%s' (DBID %d at %.4f, %.4f): %s",
                    fac.name, fac.dbid, fac.lat, fac.lon, tostring(unit)))
            end
        end
    end

    print("------------------------------------------------------------------------------")
    for _, cat in ipairs(catOrder) do
        local c = catCounts[cat]
        print(string.format("[SPAIN AD/FIRES]   %-22s -> created=%d, skipped=%d, failed=%d",
            cat, c.created, c.skipped, c.failed))
    end
    print(string.format("[SPAIN AD/FIRES] Total Complete: created=%d, skipped=%d, failed=%d (Defined=%d)",
        created, skipped, failed, #FACILITIES))
    print("==============================================================================")
end

RunInit()
