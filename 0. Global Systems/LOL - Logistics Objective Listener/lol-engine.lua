-- ==============================================================================
-- CMO GLOBAL SYSTEMS — LOGISTICS OBJECTIVE LISTENER (LOL) v3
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
--   Portable, table-driven logistics & cargo delivery engine. Handles:
--     1. Detecting abstract cargo deliveries across 3 modes:
--          * "base_cargo"  : Required containers arrive inside target airbase/host cargo bay.
--          * "ship_unrep"  : Required containers carried aboard an AOR close within maxRangeNm
--                            of a recipient warship (e.g. A-15 Cantabria -> L-61 Juan Carlos I).
--          * "zone_unload" : Required containers are unloaded onto the map within radiusNm of
--                            (targetLat, targetLon) or inside any targetUnits cargo bay.
--     2. Consuming the delivered abstract ISO 10ft proxy containers (leaving real units intact).
--     3. Injecting real weapon reloads into destination aviation magazines (1185/1375/1371/etc.).
--     4. Writing KVS completion flags for OT (e.g. OBJ_LOG_CEUTA = "COMPLETED|...").
--     5. Dispatching styled HTML LOGISTICS / UNREP completion messages.
--     6. Optional cargo provisioning helper: LOL.ProvisionHost(hostName, items, hostGuid).
--
-- Editor Wiring (Standard 2-Event Inline Convention):
--   * Event 1 ("LOL init", Trigger: "Scenario is Loaded", Repeatable = TRUE):
--       Paste this full script inline (registers LOL global and calls LOL.Init()).
--   * Event 2 ("LOL tick", Trigger: "Regular Time: 3 Minutes" or "2 Minutes", Repeatable = TRUE):
--       if LOL and LOL.Tick then LOL.Tick() end
--   * Reset automatically handled by devmode.lua (v9+) & releasemode.lua (v8+).
-- ==============================================================================

local M = {}
M.VERSION = "v3"

-- ==============================================================================
-- 1. PORTABLE LOGISTICS CONFIGURATION (Pre-configured for Entre dos Tierras 2028)
-- ==============================================================================
local LOL_CONFIG = {
    Enabled          = true,
    PlayerSide       = "Spain",
    SearchSides      = { "Spain", "Spain NPC" },
    DevModeKey       = "LOL_DEV_MODE", -- Also respects DEV_MODE and NSAP_DEV_MODE
    VerboseLog       = false,
    StateKey         = "LOL_STATE",
    CheckIntervalSec = 180,            -- Minimum sim seconds between full cargo scans

    -- Verified DB3K v519 aviation/carrier/AOR magazine DBIDs
    AvMagDbids = {
        [1185] = true, -- Airfield / Ammo Bunker Munitions (10,000)
        [1375] = true, -- Carrier Magazine (10,000)
        [1302] = true, -- Helicopter Magazine (10,000)
        [342]  = true, -- Helicopter Magazine (10,000)
        [1371] = true, -- AOR Munitions (10,000)
        [1504] = true, -- Helicopter Magazine (10,000)
        [1612] = true, -- Helicopter Magazine (2,500)
        [212]  = true, -- Helicopter Magazine (10,000)
    },

    Deliveries = {
        -- 1. Ala 15 EF-18M forward rebasing (optimization — NOT an OT objective)
        {
            id          = "ALA15_EF18M_REBASE",
            mode        = "base_cargo",
            label       = "Ala 15 EF-18M Forward Detachment",
            kvsFlag     = nil,
            targetUnits = { "San Javier AB (Cartagena)", "Morón AB (Ala 11)" },
            requiredContainers = {
                "ISO 10ft: Ala 15 EF-18M Ground Crew & GSE",
                "ISO 10ft: Ala 15 EF-18M Spares & Avionics",
                "ISO 10ft: Ala 15 EF-18M Ordnance #1 (HARM / Taurus)",
                "ISO 10ft: Ala 15 EF-18M Ordnance #2 (AMRAAM / IRIS-T)",
                "ISO 10ft: Ala 15 EF-18M Ordnance #3 (GBU / Maverick)",
            },
            rewardMagazines = {
                { dbid = 489,  qty = 12, label = "Taurus KEPD 350P ALCM" },
                { dbid = 650,  qty = 20, label = "AGM-88B HARM" },
                { dbid = 1840, qty = 12, label = "AGM-84D Harpoon IC" },
                { dbid = 718,  qty = 48, label = "AIM-120C-7 AMRAAM" },
                { dbid = 1129, qty = 60, label = "AIM-2000A IRIS-T" },
                { dbid = 2257, qty = 36, label = "GBU-48/B Paveway II GPS/LGB" },
                { dbid = 1924, qty = 36, label = "GBU-16B/B Paveway II LGB" },
                { dbid = 466,  qty = 16, label = "GBU-24/B BPG-2000 Penetrator" },
                { dbid = 1765, qty = 20, label = "AGM-65G Maverick IR" },
                { dbid = 1522, qty = 48, label = "330 USG Drop Tank (Hornet)" },
                { dbid = 803,  qty = 12, label = "Litening II FLIR/Laser Pod" },
            },
            messageTitle   = "LOGISTICS UPDATE &mdash; ALA 15 EF-18M FORWARD DETACHMENT READY",
            messageSubject = "FORWARD ARMAMENT &amp; MAINTENANCE ESTABLISHED",
            messageBody    = "All five <B>Ala 15 EF-18M</B> ISO 10ft containers (ground crew, GSE, spares, and ordnance) have arrived at <B>%TARGET%</B>. Forward EF-18M combat reload magazines (Taurus, HARM, Harpoon, AMRAAM, IRIS-T, GBUs, Maverick, tanks &amp; pods) are now stocked and operational.",
            messageFooter  = "MOPS LOGISTICS // SECRET // REL ESP",
        },

        -- 2. Ala 12 EF-18M forward rebasing (optimization — NOT an OT objective)
        {
            id          = "ALA12_EF18M_REBASE",
            mode        = "base_cargo",
            label       = "Ala 12 EF-18M Forward Detachment",
            kvsFlag     = nil,
            targetUnits = { "San Javier AB (Cartagena)", "Morón AB (Ala 11)" },
            requiredContainers = {
                "ISO 10ft: Ala 12 EF-18M Ground Crew & GSE",
                "ISO 10ft: Ala 12 EF-18M Spares & Avionics",
                "ISO 10ft: Ala 12 EF-18M Ordnance #1 (HARM / Taurus)",
                "ISO 10ft: Ala 12 EF-18M Ordnance #2 (AMRAAM / IRIS-T)",
                "ISO 10ft: Ala 12 EF-18M Ordnance #3 (GBU / Maverick)",
            },
            rewardMagazines = {
                { dbid = 489,  qty = 12, label = "Taurus KEPD 350P ALCM" },
                { dbid = 650,  qty = 20, label = "AGM-88B HARM" },
                { dbid = 1840, qty = 12, label = "AGM-84D Harpoon IC" },
                { dbid = 718,  qty = 48, label = "AIM-120C-7 AMRAAM" },
                { dbid = 1129, qty = 60, label = "AIM-2000A IRIS-T" },
                { dbid = 2257, qty = 36, label = "GBU-48/B Paveway II GPS/LGB" },
                { dbid = 1924, qty = 36, label = "GBU-16B/B Paveway II LGB" },
                { dbid = 466,  qty = 16, label = "GBU-24/B BPG-2000 Penetrator" },
                { dbid = 1765, qty = 20, label = "AGM-65G Maverick IR" },
                { dbid = 1522, qty = 48, label = "330 USG Drop Tank (Hornet)" },
                { dbid = 803,  qty = 12, label = "Litening II FLIR/Laser Pod" },
            },
            messageTitle   = "LOGISTICS UPDATE &mdash; ALA 12 EF-18M FORWARD DETACHMENT READY",
            messageSubject = "FORWARD ARMAMENT &amp; MAINTENANCE ESTABLISHED",
            messageBody    = "All five <B>Ala 12 EF-18M</B> ISO 10ft containers (ground crew, GSE, spares, and ordnance) have arrived at <B>%TARGET%</B>. Forward EF-18M combat reload magazines (Taurus, HARM, Harpoon, AMRAAM, IRIS-T, GBUs, Maverick, tanks &amp; pods) are now stocked and operational.",
            messageFooter  = "MOPS LOGISTICS // SECRET // REL ESP",
        },

        -- 3. L-61 Juan Carlos I F-35B UNREP (OT Objective: OBJ_LOG_L61_UNREP)
        {
            id            = "L61_F35B_UNREP",
            mode          = "ship_unrep",
            label         = "L-61 Juan Carlos I F-35B UNREP",
            kvsFlag       = "OBJ_LOG_L61_UNREP",
            kvsNote       = "F-35B UNREP completed",
            carrierUnits  = { "A-15 Cantabria", "A-14 Patiño" },
            recipientUnit = "L-61 Juan Carlos I",
            maxRangeNm    = 2.0,
            requiredContainers = {
                "ISO 10ft: L-61 F-35B Spares & ALIS Support",
                "ISO 10ft: L-61 F-35B Ordnance #1 (AIM-120D)",
                "ISO 10ft: L-61 F-35B Ordnance #2 (AIM-9X / GAU-22)",
                "ISO 10ft: L-61 F-35B Ordnance #3 (AGM-88G AARGM-ER)",
                "ISO 10ft: L-61 F-35B Ordnance #4 (GBU-53 SDB-II)",
                "ISO 10ft: L-61 F-35B Ordnance #5 (GBU-32 / GBU-12 / GBU-49)",
                "ISO 10ft: 9ª Escuadrilla F-35B Flight-Deck Crew & Maintainers",
                "ISO 10ft: 9ª Escuadrilla F-35B Avionics & LiftFan Spares",
                "ISO 10ft: 9ª Escuadrilla Deck GSE, Weapon Carts & Tools",
                "ISO 10ft: L-61 Aviation Consumables & LO Stealth Coatings",
            },
            rewardMagazines = {
                { dbid = 51,   qty = 32, label = "AIM-120D AMRAAM" },
                { dbid = 945,  qty = 24, label = "AIM-9X Sidewinder" },
                { dbid = 2780, qty = 16, label = "AIM-9X-2 Sidewinder Blk II" },
                { dbid = 3588, qty = 16, label = "AGM-88G AARGM-ER" },
                { dbid = 2855, qty = 48, label = "GBU-53/B StormBreaker SDB-II" },
                { dbid = 72,   qty = 20, label = "GBU-32(V)2/B JDAM (Mk83)" },
                { dbid = 1906, qty = 24, label = "GBU-12D/B Paveway II LGB" },
                { dbid = 2061, qty = 24, label = "GBU-49/B Paveway II GPS/LGB" },
                { dbid = 1718, qty = 40, label = "25mm GAU-22/A Gun Pod Bursts" },
            },
            messageTitle   = "UNREP COMPLETE &mdash; L-61 JUAN CARLOS I RESUPPLIED",
            messageSubject = "9&ordf; ESCUADRILLA F-35B ORDNANCE &amp; SUPPORT TRANSFERRED AT SEA",
            messageBody    = "Underway replenishment between <B>%CARRIER%</B> and <B>L-61 Juan Carlos I</B> is complete. All ten F-35B / 9&ordf; Escuadrilla support and ordnance containers have been transferred aboard, replenishing AIM-120D, AIM-9X, AGM-88G AARGM-ER, GBU-53 SDB-II, GBU-32/12/49, and 25mm GAU-22/A magazines.",
            messageFooter  = "LA FLOTA // UNREP COMPLETE // REL ESP",
        },

        -- 4. Ceuta Reinforcement & Resupply (OT Objective: OBJ_LOG_CEUTA)
        {
            id          = "CEUTA_REINFORCE",
            mode        = "zone_unload",
            label       = "Reinforce & Resupply Ceuta",
            kvsFlag     = "OBJ_LOG_CEUTA",
            kvsNote     = "Ceuta reinforced & resupplied",
            targetLat   = 35.8894,
            targetLon   = -5.3213,
            radiusNm    = 6.0,
            targetUnits = {},
            requiredContainers = {
                "ISO 10ft: Ceuta Garrison Supplies #1",
                "ISO 10ft: Ceuta Garrison Supplies #2",
                "ISO 10ft: Ceuta Civilian Relief Supplies #3",
                "ISO 10ft: Ceuta Civilian Food & Bottled Water",
                "ISO 10ft: Ceuta Field Hospital & Medical Tents",
                "ISO 10ft: Ceuta Diesel Generators & Grid Spares",
                "ISO 10ft: Ceuta Fortification Hesco Barriers & Engineering Gear",
                "ISO 10ft: Ceuta Small-Arms, ATGM & Mortar Ammunition",
                "ISO 10ft: Ceuta Mistral III Reload Canisters & Radar Spares",
                "ISO 10ft: Ceuta Civil Defense Shelters & Comms Equipment",
            },
            messageTitle   = "LOGISTICS COMPLETE &mdash; CEUTA REINFORCED &amp; RESUPPLIED",
            messageSubject = "GARRISON &amp; CIVILIAN RELIEF SUPPLIES DELIVERED TO CEUTA",
            messageBody    = "All ten <B>Ceuta</B> supply containers have been landed ashore alongside deployed BRIMAR and air-defense reinforcements. The exclave garrison is now fully provisioned and its air-defense posture is reinforced.",
            messageFooter  = "MOPS LOGISTICS // OBJECTIVE COMPLETED // REL ESP",
        },

        -- 5. Melilla Reinforcement & Resupply (OT Objective: OBJ_LOG_MELILLA)
        {
            id          = "MELILLA_REINFORCE",
            mode        = "zone_unload",
            label       = "Reinforce & Resupply Melilla",
            kvsFlag     = "OBJ_LOG_MELILLA",
            kvsNote     = "Melilla reinforced & resupplied",
            targetLat   = 35.2923,
            targetLon   = -2.9381,
            radiusNm    = 6.0,
            targetUnits = { "Melilla Forward Airfield" },
            requiredContainers = {
                "ISO 10ft: Melilla Garrison Supplies #1",
                "ISO 10ft: Melilla Garrison Supplies #2",
                "ISO 10ft: Melilla Civilian Relief Supplies #3",
                "ISO 10ft: Melilla Civilian Food & Bottled Water",
                "ISO 10ft: Melilla Field Hospital & Medical Tents",
                "ISO 10ft: Melilla Diesel Generators & Desalination Spares",
                "ISO 10ft: Melilla Fortification Hesco Barriers & Engineering Gear",
                "ISO 10ft: Melilla Small-Arms, ATGM & Mortar Ammunition",
                "ISO 10ft: Melilla NASAMS II & Mistral III Reload Canisters",
                "ISO 10ft: Melilla Civil Defense Shelters & Comms Equipment",
            },
            messageTitle   = "LOGISTICS COMPLETE &mdash; MELILLA REINFORCED &amp; RESUPPLIED",
            messageSubject = "GARRISON &amp; CIVILIAN RELIEF SUPPLIES DELIVERED TO MELILLA",
            messageBody    = "All ten <B>Melilla</B> supply containers have been landed ashore alongside deployed Army, Mistral III, and NASAMS II reinforcements. Melilla's garrison and civil population are now resupplied.",
            messageFooter  = "MOPS LOGISTICS // OBJECTIVE COMPLETED // REL ESP",
        },
    },
}

M.Config = LOL_CONFIG

-- ==============================================================================
-- 2. SANDBOX-SAFE HELPERS & KVS PERSISTENCE (Zero rawget/load/multi-arg print)
-- ==============================================================================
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
    local own = ParseBoolKey(LOL_CONFIG.DevModeKey)
    if own ~= nil then return own end
    local shared = ParseBoolKey("DEV_MODE")
    if shared ~= nil then return shared end
    return ParseBoolKey("NSAP_DEV_MODE") == true
end

local function Log(msg, isImportant)
    if isImportant or LOL_CONFIG.VerboseLog or IsDevMode() then
        print("[LOL " .. M.VERSION .. "] " .. tostring(msg))
    end
end

local function NowEpoch()
    local ok, t = pcall(ScenEdit_CurrentTime)
    if ok and type(t) == "number" then return t end
    return 0
end

local function ResolvePlayerSide()
    if LOL_CONFIG.PlayerSide and LOL_CONFIG.PlayerSide ~= "" then
        return LOL_CONFIG.PlayerSide
    end
    local okP, p = pcall(ScenEdit_PlayerSide)
    if okP and type(p) == "string" and p ~= "" then
        return p
    end
    return "playerside"
end

local function LoadState()
    local state = { done = {} }
    local ok, raw = pcall(ScenEdit_GetKeyValue, LOL_CONFIG.StateKey)
    if ok and type(raw) == "string" and raw ~= "" then
        for line in string.gmatch(raw, "([^\n]+)") do
            local id = line:match("^DONE|(.+)$")
            if id and id ~= "" then
                state.done[id] = true
            end
        end
    end
    return state
end

local function SaveState(state)
    local lines = {}
    local ids = {}
    for id, isDone in pairs((state and state.done) or {}) do
        if isDone then table.insert(ids, id) end
    end
    table.sort(ids)
    for _, id in ipairs(ids) do
        table.insert(lines, "DONE|" .. tostring(id))
    end
    pcall(ScenEdit_SetKeyValue, LOL_CONFIG.StateKey, table.concat(lines, "\n"))
end

local RUNTIME = {
    ready     = false,
    state     = nil,
    lastCheck = 0,
    allDone   = false,
    guidCache = {},
}

-- Pre-index requiredContainers -> lookup set once at load time (zero per-tick table allocs)
local WANTED_BY_ID = {}
for _, deliv in ipairs(LOL_CONFIG.Deliveries or {}) do
    if deliv and deliv.id then
        local set = {}
        for _, n in ipairs(deliv.requiredContainers or {}) do
            set[n] = true
        end
        WANTED_BY_ID[deliv.id] = set
    end
end

local function FindUnit(unitName, unitGuid)
    if type(unitGuid) == "string" and unitGuid ~= "" then
        local okG, u = pcall(ScenEdit_GetUnit, { guid = unitGuid })
        if okG and u ~= nil then
            if unitName and unitName ~= "" then RUNTIME.guidCache[unitName] = u.guid end
            return u, tostring(SafeField(u, "side", ""))
        end
    end
    local cached = unitName and RUNTIME.guidCache[unitName] or nil
    if cached then
        local okC, u = pcall(ScenEdit_GetUnit, { guid = cached })
        if okC and u ~= nil then
            return u, tostring(SafeField(u, "side", ""))
        end
        RUNTIME.guidCache[unitName] = nil
    end
    for _, sideName in ipairs(LOL_CONFIG.SearchSides or { ResolvePlayerSide() }) do
        local ok, u = pcall(ScenEdit_GetUnit, { side = sideName, name = unitName })
        if ok and u ~= nil then
            if unitName and unitName ~= "" then RUNTIME.guidCache[unitName] = u.guid end
            return u, sideName
        end
    end
    return nil, nil
end

-- Snapshots a unit's cargo bay into { [cargoName] = cargoGuid } (at most once per host per tick).
-- Reads actual items from u.cargo[i].cargo (NEVER iterate u.cargo directly!)
local function GetCargoIndex(u, tickCtx)
    local ug = u.guid
    if tickCtx and tickCtx.cargoByGuid[ug] ~= nil then
        local cached = tickCtx.cargoByGuid[ug]
        return cached ~= false and cached or nil
    end
    local idx = {}
    local okC, wrapper = pcall(function() return u.cargo end)
    if not okC or type(wrapper) ~= "table" then
        if tickCtx then tickCtx.cargoByGuid[ug] = false end
        return nil
    end
    local any = false
    for _, hostEntry in ipairs(wrapper) do
        local list = (type(hostEntry) == "table" and hostEntry.cargo) or nil
        if type(list) == "table" then
            for _, item in ipairs(list) do
                local name = tostring(item.name or "")
                local guid = tostring(item.guid or "")
                if name ~= "" and guid ~= "" and idx[name] == nil then
                    idx[name] = guid
                    any = true
                end
            end
        end
    end
    local result = any and idx or nil
    if tickCtx then tickCtx.cargoByGuid[ug] = result or false end
    return result
end

local function FindCargoMatches(u, wantedSet, tickCtx)
    local idx = GetCargoIndex(u, tickCtx)
    if not idx then return {}, 0 end
    local matched = {}
    local uniqueCount = 0
    for name in pairs(wantedSet) do
        local g = idx[name]
        if g then
            matched[name] = g
            uniqueCount = uniqueCount + 1
        end
    end
    return matched, uniqueCount
end

-- Lazily indexes player-side Facility descriptors once per tick for all zone_unload checks.
local function GetPlayerFacilityIndex(tickCtx)
    if tickCtx and tickCtx.playerFacByName ~= nil then
        return tickCtx.playerFacByName
    end
    local byName = {}
    local sideName = ResolvePlayerSide()
    local okS, sideObj = pcall(VP_GetSide, { side = sideName })
    if okS and sideObj ~= nil then
        local okL, list = pcall(function() return sideObj:unitsBy("Facility") end)
        if okL and type(list) == "table" then
            for _, desc in ipairs(list) do
                local dName = tostring(desc.name or "")
                if dName ~= "" then
                    local bucket = byName[dName]
                    if not bucket then
                        bucket = {}
                        byName[dName] = bucket
                    end
                    table.insert(bucket, desc.guid)
                end
            end
        end
    end
    if tickCtx then tickCtx.playerFacByName = byName end
    return byName
end

local function DeleteCargoByGuids(u, guidMap)
    local deleted = 0
    for _, guid in pairs(guidMap or {}) do
        local ok = pcall(function() return u:deleteUnitCargo(guid) end)
        if ok then deleted = deleted + 1 end
    end
    return deleted
end

local function FindAviationMagGuid(u)
    local mags = SafeField(u, "magazines", nil)
    if type(mags) ~= "table" then return nil end
    for _, m in ipairs(mags) do
        local mDbid = tonumber(SafeField(m, "mag_dbid", 0)) or 0
        if LOL_CONFIG.AvMagDbids[mDbid] then
            local mGuid = SafeField(m, "mag_guid", nil)
            if type(mGuid) == "string" and mGuid ~= "" then
                return mGuid
            end
        end
    end
    return nil
end

local function InjectMagazines(u, items)
    if not items or #items == 0 then return 0, 0 end
    local magGuid = FindAviationMagGuid(u)
    local added, failed = 0, 0
    for _, item in ipairs(items) do
        local opts = {
            guid     = u.guid,
            wpn_dbid = item.dbid,
            number   = item.qty,
            max_cap  = math.max(10000, (tonumber(item.qty) or 0) * 4),
        }
        if magGuid then opts.mag_guid = magGuid end
        local ok, res = pcall(ScenEdit_AddWeaponToUnitMagazine, opts)
        if ok and res ~= nil then
            added = added + 1
        else
            failed = failed + 1
            Log("WARNING: Failed to inject wpn_dbid=" .. tostring(item.dbid) .. " into '" .. tostring(SafeField(u, "name", "?")) .. "'", true)
        end
    end
    return added, failed
end

local function BuildLogisticsHtml(title, subject, bodyHtml, footer)
    local out = {
        '<DIV style="FONT-SIZE: 16px; MAX-WIDTH: 760px; BORDER-TOP: #7f8c8d 1px solid; FONT-FAMILY: \'Segoe UI\', Arial, sans-serif; BORDER-RIGHT: #7f8c8d 1px solid; BACKGROUND: #2f3640; BORDER-BOTTOM: #7f8c8d 1px solid; COLOR: #dcdde1; PADDING: 22px; BORDER-LEFT: #00e676 6px solid; LINE-HEIGHT: 1.6">',
        '<DIV style="MARGIN-BOTTOM: 18px; BORDER-BOTTOM: #00e676 2px solid; PADDING-BOTTOM: 12px">',
        '<H1 style="FONT-SIZE: 22px; TEXT-TRANSFORM: uppercase; COLOR: #00e676; MARGIN: 0px; LETTER-SPACING: 1px">' .. tostring(title) .. '</H1>',
    }
    if subject and subject ~= "" then
        table.insert(out, '<P style="FONT-SIZE: 16px; COLOR: #a4b0be; FONT-STYLE: italic; MARGIN: 4px 0px 0px">' .. tostring(subject) .. '</P>')
    end
    table.insert(out, '</DIV>')
    table.insert(out, '<P style="FONT-SIZE: 16.5px; MARGIN: 0px">' .. tostring(bodyHtml) .. '</P>')
    if footer and footer ~= "" then
        table.insert(out, '<DIV style="FONT-SIZE: 14px; MARGIN-TOP: 20px; FONT-WEIGHT: bold; COLOR: #00e676; TEXT-ALIGN: right">' .. tostring(footer) .. '</DIV>')
    end
    table.insert(out, '</DIV>')
    return table.concat(out, "\n")
end

local function DispatchMessage(deliv, targetName, carrierName)
    if not deliv.messageTitle or deliv.messageTitle == "" then return end
    local body = tostring(deliv.messageBody or "")
    body = body:gsub("%%TARGET%%", tostring(targetName or ""))
    body = body:gsub("%%CARRIER%%", tostring(carrierName or ""))
    local html = BuildLogisticsHtml(deliv.messageTitle, deliv.messageSubject, body, deliv.messageFooter)
    local ok = pcall(ScenEdit_SpecialMessage, ResolvePlayerSide(), html)
    if not ok then
        Log("WARNING: ScenEdit_SpecialMessage failed for delivery '" .. tostring(deliv.id) .. "'", true)
    end
end

-- ==============================================================================
-- 3. DELIVERY EVALUATORS (Shared per-tick caches + range-first short-circuit)
-- ==============================================================================

local function RefreshAllDone()
    local done = (RUNTIME.state and RUNTIME.state.done) or {}
    for _, deliv in ipairs(LOL_CONFIG.Deliveries or {}) do
        if deliv and deliv.id and not done[deliv.id] then
            RUNTIME.allDone = false
            return
        end
    end
    RUNTIME.allDone = true
end

local function FinalizeDelivery(deliv, targetName, carrierName, rewardUnit)
    local state = RUNTIME.state
    state.done[deliv.id] = true
    SaveState(state)
    RefreshAllDone()

    local added, failed = 0, 0
    if rewardUnit and deliv.rewardMagazines and #deliv.rewardMagazines > 0 then
        added, failed = InjectMagazines(rewardUnit, deliv.rewardMagazines)
    end

    if deliv.kvsFlag and deliv.kvsFlag ~= "" then
        local val = "COMPLETED"
        if deliv.kvsNote and deliv.kvsNote ~= "" then
            val = val .. "|" .. tostring(deliv.kvsNote)
        end
        pcall(ScenEdit_SetKeyValue, deliv.kvsFlag, val)
    end

    DispatchMessage(deliv, targetName, carrierName)
    Log(string.format("DELIVERY COMPLETED: '%s' -> target='%s' carrier='%s' | magsAdded=%d failed=%d | kvs=%s",
        tostring(deliv.id), tostring(targetName or ""), tostring(carrierName or ""),
        added, failed, tostring(deliv.kvsFlag or "none")), true)
    return true
end

local function CheckBaseCargo(deliv, tickCtx)
    local req = deliv.requiredContainers or {}
    local wanted = WANTED_BY_ID[deliv.id]
    if #req == 0 or not wanted then return false end
    for _, tName in ipairs(deliv.targetUnits or {}) do
        local u = FindUnit(tName)
        if u then
            local matched, count = FindCargoMatches(u, wanted, tickCtx)
            if count >= #req then
                DeleteCargoByGuids(u, matched)
                if tickCtx then tickCtx.cargoByGuid[u.guid] = nil end
                return FinalizeDelivery(deliv, tName, "", u)
            end
        end
    end
    return false
end

local function CheckShipUnrep(deliv, tickCtx)
    local req = deliv.requiredContainers or {}
    local wanted = WANTED_BY_ID[deliv.id]
    if #req == 0 or not wanted then return false end
    local recip = FindUnit(deliv.recipientUnit)
    if not recip then return false end
    local maxRange = tonumber(deliv.maxRangeNm) or 2.0

    for _, cName in ipairs(deliv.carrierUnits or {}) do
        local carrier = FindUnit(cName)
        if carrier then
            -- Range-first short-circuit: skip cargo inspection until AOR is actually alongside!
            local okR, distNm = pcall(Tool_Range, carrier.guid, recip.guid)
            if okR and type(distNm) == "number" and distNm <= maxRange then
                local matched, count = FindCargoMatches(carrier, wanted, tickCtx)
                if count >= #req then
                    DeleteCargoByGuids(carrier, matched)
                    if tickCtx then tickCtx.cargoByGuid[carrier.guid] = nil end
                    return FinalizeDelivery(deliv, deliv.recipientUnit, cName, recip)
                end
            end
        end
    end
    return false
end

local function CheckZoneUnload(deliv, tickCtx)
    local req = deliv.requiredContainers or {}
    local wanted = WANTED_BY_ID[deliv.id]
    if #req == 0 or not wanted then return false end

    local foundUnitGuids = {}   -- live unloaded Facility proxies to delete
    local foundCargoHits = {}   -- { host = u, guid = cargoGuid } inside targetUnits
    local seenNames = {}
    local uniqueCount = 0

    -- A) Check live unloaded player-side ground units within radiusNm (single shared scan per tick)
    local targetLat = tonumber(deliv.targetLat)
    local targetLon = tonumber(deliv.targetLon)
    local radiusNm  = tonumber(deliv.radiusNm) or 6.0
    if targetLat and targetLon then
        local facIndex = GetPlayerFacilityIndex(tickCtx)
        for name in pairs(wanted) do
            if not seenNames[name] then
                local guids = facIndex[name]
                if guids then
                    for _, g in ipairs(guids) do
                        local okR, distNm = pcall(Tool_Range, g, { latitude = targetLat, longitude = targetLon })
                        if okR and type(distNm) == "number" and distNm <= radiusNm then
                            seenNames[name] = true
                            uniqueCount = uniqueCount + 1
                            table.insert(foundUnitGuids, g)
                            break
                        end
                    end
                end
            end
        end
    end

    -- B) Also check cargo bays of optional targetUnits (e.g. Melilla Forward Airfield)
    if uniqueCount < #req then
        for _, tName in ipairs(deliv.targetUnits or {}) do
            local u = FindUnit(tName)
            if u then
                local matched = FindCargoMatches(u, wanted, tickCtx)
                for cName, cGuid in pairs(matched) do
                    if not seenNames[cName] then
                        seenNames[cName] = true
                        uniqueCount = uniqueCount + 1
                        table.insert(foundCargoHits, { host = u, guid = cGuid })
                    end
                end
            end
        end
    end

    if uniqueCount < #req then
        return false
    end

    -- Consume only the abstract supply container proxies; real units remain on map!
    for _, ug in ipairs(foundUnitGuids) do
        pcall(ScenEdit_DeleteUnit, { guid = ug })
    end
    for _, hit in ipairs(foundCargoHits) do
        pcall(function() return hit.host:deleteUnitCargo(hit.guid) end)
        if tickCtx then tickCtx.cargoByGuid[hit.host.guid] = nil end
    end

    return FinalizeDelivery(deliv, deliv.label, "", nil)
end

-- ==============================================================================
-- 4. PUBLIC API & OPTIONAL PROVISIONING HELPER
-- ==============================================================================
function M.Init()
    if not LOL_CONFIG.Enabled then return end
    RUNTIME.state     = LoadState()
    RUNTIME.ready     = true
    RUNTIME.lastCheck = 0
    RUNTIME.guidCache = {}
    RefreshAllDone()
    Log(string.format("Initialized %s (%d delivery rules).", M.VERSION, #(LOL_CONFIG.Deliveries or {})), true)
end

function M.Tick()
    if not LOL_CONFIG.Enabled then return end
    if not RUNTIME.ready then M.Init() end
    if RUNTIME.allDone then return end

    local now = NowEpoch()
    local interval = tonumber(LOL_CONFIG.CheckIntervalSec) or 180
    if RUNTIME.lastCheck > 0 and (now - RUNTIME.lastCheck) < interval then
        return
    end
    RUNTIME.lastCheck = now

    local tickCtx = { cargoByGuid = {}, playerFacByName = nil }
    local done = RUNTIME.state.done
    for _, deliv in ipairs(LOL_CONFIG.Deliveries or {}) do
        if deliv and deliv.id and not done[deliv.id] then
            if deliv.mode == "base_cargo" then
                CheckBaseCargo(deliv, tickCtx)
            elseif deliv.mode == "ship_unrep" then
                CheckShipUnrep(deliv, tickCtx)
            elseif deliv.mode == "zone_unload" then
                CheckZoneUnload(deliv, tickCtx)
            end
        end
    end
end

function M.ForceComplete(deliveryId)
    if not RUNTIME.ready then M.Init() end
    for _, deliv in ipairs(LOL_CONFIG.Deliveries or {}) do
        if deliv.id == deliveryId then
            local rewardUnit = nil
            local targetLabel = deliv.label
            if deliv.mode == "ship_unrep" then
                rewardUnit = FindUnit(deliv.recipientUnit)
                targetLabel = deliv.recipientUnit
            elseif deliv.mode == "base_cargo" and deliv.targetUnits and deliv.targetUnits[1] then
                rewardUnit = FindUnit(deliv.targetUnits[1])
                targetLabel = deliv.targetUnits[1]
            end
            return FinalizeDelivery(deliv, targetLabel, "DEV_FORCE", rewardUnit)
        end
    end
    Log("ForceComplete: unknown delivery id '" .. tostring(deliveryId) .. "'", true)
    return false
end

-- Reusable helper for spawning cargo on a host unit in future scenarios.
function M.ProvisionHost(hostName, items, hostGuid)
    local u = FindUnit(hostName, hostGuid)
    if not u then
        Log("ProvisionHost: host not found '" .. tostring(hostName) .. "'", true)
        return 0, #(items or {})
    end
    local created, failed = 0, 0
    for _, spec in ipairs(items or {}) do
        local qty = tonumber(spec.count) or 1
        for _ = 1, qty do
            local ok = false
            if spec.type == 1 then
                local okU, resU = pcall(ScenEdit_UpdateUnitCargo, {
                    guid  = u.guid,
                    mode  = "add_cargo",
                    cargo = { { 1, spec.dbid } },
                })
                ok = okU and (resU ~= nil)
            else
                local okC, resC = pcall(function()
                    return u:createUnitCargo(spec.type, spec.dbid, spec.name)
                end)
                ok = okC and (resC ~= nil)
            end
            if ok then created = created + 1 else failed = failed + 1 end
        end
    end
    return created, failed
end

function M.Reset()
    pcall(ScenEdit_SetKeyValue, LOL_CONFIG.StateKey, "")
    for _, deliv in ipairs(LOL_CONFIG.Deliveries or {}) do
        if deliv.kvsFlag and deliv.kvsFlag ~= "" then
            pcall(ScenEdit_SetKeyValue, deliv.kvsFlag, "")
        end
    end
    RUNTIME.ready     = false
    RUNTIME.state     = nil
    RUNTIME.lastCheck = 0
    RUNTIME.allDone   = false
    RUNTIME.guidCache = {}
    Log("Reset logistics listener state (" .. LOL_CONFIG.StateKey .. " & objective flags cleared).", true)
end

function M.SetDevMode(enabled)
    pcall(ScenEdit_SetKeyValue, LOL_CONFIG.DevModeKey, enabled and "true" or "false")
    print("[LOL " .. M.VERSION .. "] DevMode = " .. tostring(enabled and true or false))
end

function M.Status()
    local state = RUNTIME.ready and RUNTIME.state or LoadState()
    print("=================================================================")
    print(string.format("[LOL %s] Enabled=%s | AllDone=%s | Deliveries=%d",
        M.VERSION, tostring(LOL_CONFIG.Enabled), tostring(RUNTIME.allDone), #(LOL_CONFIG.Deliveries or {})))
    for _, deliv in ipairs(LOL_CONFIG.Deliveries or {}) do
        local mark = (deliv.id and state.done[deliv.id]) and "DONE" or "WAIT"
        print(string.format("  [%s] %-22s | %-11s | %s",
            mark, tostring(deliv.id), tostring(deliv.mode), tostring(deliv.label or "")))
    end
    print("=================================================================")
end

LOL = M

if LOL_CONFIG.Enabled then
    M.Init()
end
