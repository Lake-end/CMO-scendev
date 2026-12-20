-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) — SPANISH LOGISTICS & CARGO PROVISIONING v5
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Target Environment : Command: Modern Operations (CMO) Build v1.10+ / DB3K v519+
-- Authoritative Notes: CMO-DEV/9. Reference Files/cmo-engine-mechanics-reference.md §35.9
--
-- Purpose:
--   Idempotent one-shot Editor setup script that populates Spanish airbases and
--   amphibious/logistics vessels with named narrative ISO 10ft containers and
--   real deployable ground/GBAD units. Safe to re-run repeatedly (skips items
--   already present in each unit's cargo bay).
--
-- Why type=2 / dbid=326 for ISO 10ft Containers?
--   In CMO Cargo 2.0 Lua API, type=4 (DataContainer / ISO 10ft Container) ignores
--   createUnitCargo's customname arg, has a read-only .name property, and cannot
--   nest cargo items via Lua. Using DataGroundUnit type=2 / dbid=326 (Generic
--   Pickup Truck: 5.0t, 7.87 m², 1 crew) preserves custom narrative names in the
--   Cargo UI with an authentic ~10ft ISO footprint (fits 7x per A.400M Atlas
--   37t/70m²/24-crew load and up to 12x on A-15 Cantabria's 12-crew cargo cap).
--
-- Usage (CMO Lua Console):
--   ScenEdit_RunScript("Development/CMO-DEV/Entre dos Tierras/init-logistics-spain.lua")
-- ==============================================================================

local SEARCH_SIDES = { "Spain", "Spain NPC" }

-- Proxy DBID for narrative ISO 10ft containers (DataGroundUnit: 5.0t, 7.87 m², 1 crew)
local ISO_PROXY_TYPE = 2
local ISO_PROXY_DBID = 326

-- ==============================================================================
-- CARGO MANIFEST (Edit names, counts, or hosts here before re-running)
-- ==============================================================================
local MANIFEST = {
    -- 1. Zaragoza AB (Ala 15 EF-18M forward rebasing package via A.400M Atlas)
    {
        host  = "Zaragoza AB (Ala 15 / Ala 31)",
        items = {
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ala 15 EF-18M Ground Crew & GSE" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ala 15 EF-18M Spares & Avionics" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ala 15 EF-18M Ordnance #1 (HARM / Taurus)" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ala 15 EF-18M Ordnance #2 (AMRAAM / IRIS-T)" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ala 15 EF-18M Ordnance #3 (GBU / Maverick)" },
        },
    },

    -- 2. Torrejón AB (Ala 12 EF-18M forward rebasing package via A.400M Atlas)
    {
        host  = "Torrejón AB (Ala 12 / 45 Grupo)",
        items = {
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ala 12 EF-18M Ground Crew & GSE" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ala 12 EF-18M Spares & Avionics" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ala 12 EF-18M Ordnance #1 (HARM / Taurus)" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ala 12 EF-18M Ordnance #2 (AMRAAM / IRIS-T)" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ala 12 EF-18M Ordnance #3 (GBU / Maverick)" },
        },
    },

    -- 3. Base Naval de Rota — Military Base (HQ & Barracks)
    -- Player manually loads these onto A-15 Cantabria in Rota -> UNREP to L-61 Juan Carlos I.
    -- Fits cleanly within Cantabria's 12-crew cargo cap (10/12 slots used, single trip).
    {
        host  = "Base Naval de Rota — Military Base (HQ & Barracks)",
        guid  = "W8V2DT-0HNQKFU2ECISO",
        items = {
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: L-61 F-35B Spares & ALIS Support" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: L-61 F-35B Ordnance #1 (AIM-120D)" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: L-61 F-35B Ordnance #2 (AIM-9X / GAU-22)" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: L-61 F-35B Ordnance #3 (AGM-88G AARGM-ER)" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: L-61 F-35B Ordnance #4 (GBU-53 SDB-II)" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: L-61 F-35B Ordnance #5 (GBU-32 / GBU-12 / GBU-49)" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: 9ª Escuadrilla F-35B Flight-Deck Crew & Maintainers" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: 9ª Escuadrilla F-35B Avionics & LiftFan Spares" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: 9ª Escuadrilla Deck GSE, Weapon Carts & Tools" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: L-61 Aviation Consumables & LO Stealth Coatings" },
        },
    },

    -- 4. L-52 Castilla (Ceuta Reinforcement Force — real deployable units + 10 supply containers)
    {
        host  = "L-52 Castilla",
        items = {
            { type = 3, dbid = 2211, count = 2, name = "BRIMAR Mech Inf Plt (BMR-600 APC x 4)" },
            { type = 3, dbid = 3523, count = 2, name = "Ceuta SAM Plt (Mistral III MANPADS x 3)" },
            { type = 1, dbid = 2884, count = 4, name = "Infantry Section [7.62mm MG/AT]" },
            { type = 1, dbid = 3674, count = 2, name = "Mistral III ATLAS" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ceuta Garrison Supplies #1" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ceuta Garrison Supplies #2" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ceuta Civilian Relief Supplies #3" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ceuta Civilian Food & Bottled Water" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ceuta Field Hospital & Medical Tents" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ceuta Diesel Generators & Grid Spares" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ceuta Fortification Hesco Barriers & Engineering Gear" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ceuta Small-Arms, ATGM & Mortar Ammunition" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ceuta Mistral III Reload Canisters & Radar Spares" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Ceuta Civil Defense Shelters & Comms Equipment" },
        },
    },

    -- 5. A-06 Ysabel (Melilla Reinforcement Force — real deployable units + NASAMS II + 10 supply containers)
    {
        host  = "A-06 Ysabel (army BTL RO/RO)",
        items = {
            { type = 3, dbid = 2211, count = 2, name = "ET Mech Inf Plt (BMR-600 APC x 4)" },
            { type = 3, dbid = 3523, count = 2, name = "Melilla SAM Plt (Mistral III MANPADS x 3)" },
            { type = 3, dbid = 653,  count = 1, name = "Melilla SAM Plt/2 (NASAMS II)" },
            { type = 1, dbid = 2884, count = 4, name = "Infantry Section [7.62mm MG/AT]" },
            { type = 1, dbid = 3674, count = 2, name = "Mistral III ATLAS" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Melilla Garrison Supplies #1" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Melilla Garrison Supplies #2" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Melilla Civilian Relief Supplies #3" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Melilla Civilian Food & Bottled Water" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Melilla Field Hospital & Medical Tents" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Melilla Diesel Generators & Desalination Spares" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Melilla Fortification Hesco Barriers & Engineering Gear" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Melilla Small-Arms, ATGM & Mortar Ammunition" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Melilla NASAMS II & Mistral III Reload Canisters" },
            { type = ISO_PROXY_TYPE, dbid = ISO_PROXY_DBID, count = 1, name = "ISO 10ft: Melilla Civil Defense Shelters & Comms Equipment" },
        },
    },
}

-- ==============================================================================
-- HELPERS (Verified CMO Cargo 2.0 quirks — single-arg print, safe wrappers)
-- ==============================================================================
local function FindUnit(unitName, unitGuid)
    if type(unitGuid) == "string" and unitGuid ~= "" then
        local okG, u = pcall(ScenEdit_GetUnit, { guid = unitGuid })
        if okG and u ~= nil then
            return u, tostring(u.side or "")
        end
    end
    for _, sideName in ipairs(SEARCH_SIDES) do
        local ok, u = pcall(ScenEdit_GetUnit, { side = sideName, name = unitName })
        if ok and u ~= nil then
            return u, sideName
        end
    end
    return nil, nil
end

-- Reads actual cargo items from u.cargo[1].cargo (NOT u.cargo directly!)
local function SnapshotCargoCounts(u)
    local byName = {}
    local byMountDbid = {}
    local okC, wrapper = pcall(function() return u.cargo end)
    if not okC or type(wrapper) ~= "table" then
        return byName, byMountDbid
    end
    for _, hostEntry in ipairs(wrapper) do
        local list = (type(hostEntry) == "table" and hostEntry.cargo) or nil
        if type(list) == "table" then
            for _, item in ipairs(list) do
                local itemName = tostring(item.name or "")
                local itemDbid = tonumber(item.dbid) or 0
                local itemQty  = tonumber(item.quantity) or 1
                if itemName ~= "" then
                    byName[itemName] = (byName[itemName] or 0) + itemQty
                end
                -- Count any entry with itemDbid > 0 (CMO u.cargo[1].cargo omits item.type on Mount entries)
                if itemDbid > 0 then
                    byMountDbid[itemDbid] = (byMountDbid[itemDbid] or 0) + itemQty
                end
            end
        end
    end
    return byName, byMountDbid
end

local function AddCargoItem(u, spec)
    if spec.type == 1 then
        -- DataMount: ScenEdit_UpdateUnitCargo cleanly sets quantity & ignores customname
        local ok, res = pcall(ScenEdit_UpdateUnitCargo, {
            guid  = u.guid,
            mode  = "add_cargo",
            cargo = { { 1, spec.dbid } },
        })
        return ok and res ~= nil, ok and "" or tostring(res)
    else
        -- DataGroundUnit (type=2) / DataFacility (type=3): honors customname
        local ok, res = pcall(function()
            return u:createUnitCargo(spec.type, spec.dbid, spec.name)
        end)
        return ok and res ~= nil, ok and "" or tostring(res)
    end
end

-- ==============================================================================
-- EXECUTION
-- ==============================================================================
print("==============================================================================")
print("[LOGISTICS SPAIN v5] Provisioning ISO 10ft Containers & Real Cargo Units")
print("==============================================================================")

local grandCreated, grandSkipped, grandFailed = 0, 0, 0

for _, group in ipairs(MANIFEST) do
    local u, sideName = FindUnit(group.host, group.guid)
    if not u then
        print(string.format("[LOGISTICS v5] ERROR: Host unit NOT FOUND -> '%s'", tostring(group.host)))
        grandFailed = grandFailed + #group.items
    else
        print(string.format("\n--- Host: %s (side=%s, guid=%s) ---", group.host, tostring(sideName), tostring(u.guid)))
        local byName, byMountDbid = SnapshotCargoCounts(u)
        local cCreated, cSkipped, cFailed = 0, 0, 0

        for _, spec in ipairs(group.items) do
            local targetQty = tonumber(spec.count) or 1
            local existing = 0
            if spec.type == 1 then
                existing = byMountDbid[spec.dbid] or 0
            else
                existing = byName[spec.name] or 0
            end

            local delta = math.max(0, targetQty - existing)
            if delta == 0 then
                cSkipped = cSkipped + targetQty
                print(string.format("  [SKIP]    %-56s (have %d/%d)", tostring(spec.name), existing, targetQty))
            else
                if existing > 0 then
                    cSkipped = cSkipped + existing
                end
                local addedThisSpec = 0
                for i = 1, delta do
                    local ok, err = AddCargoItem(u, spec)
                    if ok then
                        cCreated = cCreated + 1
                        addedThisSpec = addedThisSpec + 1
                        if spec.type == 1 then
                            byMountDbid[spec.dbid] = (byMountDbid[spec.dbid] or 0) + 1
                        else
                            byName[spec.name] = (byName[spec.name] or 0) + 1
                        end
                    else
                        cFailed = cFailed + 1
                        print(string.format("  [FAIL]    %s (type=%d dbid=%d): %s",
                            tostring(spec.name), spec.type, spec.dbid, tostring(err)))
                    end
                end
                if addedThisSpec > 0 then
                    print(string.format("  [ADDED]   %-56s (+%d, target=%d)", tostring(spec.name), addedThisSpec, targetQty))
                end
            end
        end

        grandCreated = grandCreated + cCreated
        grandSkipped = grandSkipped + cSkipped
        grandFailed  = grandFailed  + cFailed
        print(string.format("  -> Host summary: created=%d, skipped=%d, failed=%d", cCreated, cSkipped, cFailed))
    end
end

print("\n==============================================================================")
print(string.format("[LOGISTICS v5] GRAND TOTAL: created=%d, skipped=%d, failed=%d",
    grandCreated, grandSkipped, grandFailed))
print("==============================================================================")
