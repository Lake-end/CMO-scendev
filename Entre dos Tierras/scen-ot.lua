-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) — OBJECTIVE TRACKER (OT) v7
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Target Environment : Command: Modern Operations (CMO) Build v1.06+ / DB3K v519+
-- Design Philosophy  : 100% self-contained, zero external files, zero tick CPU
--                      overhead (runs strictly on-demand when player clicks the
--                      Special Action). Fog-of-war safe: unknown target pools
--                      (LR SAMs, coastal SSMs, EW jammers) NEVER leak exact totals
--                      of remaining hidden/reserve sites.
--
-- Editor Wiring (Standard subsystem inline convention):
--   * Event ("Scenario is Loaded", Repeatable = Yes):
--       Name: "OT init"
--       Action: paste this full script inline (registers OT global and silently
--       captures T=0 baselines; never opens UI on load).
--   * Special Action (Side: "Spain", Active: Yes, Repeatable: Yes):
--       Name: "Operational Objectives (MOPS)"
--       Action: if OT and OT.Open then OT.Open() end
-- ==============================================================================

local M = {}
M.VERSION = "v7"

-- ==============================================================================
-- 1. PORTABLE SCENARIO CONFIGURATION (Tune numbers/lists here as scoring evolves)
-- ==============================================================================
local OT_CONFIG = {
    SuperTitle          = "ESTADO MAYOR DE LA DEFENSA (EMAD) // MOPS MADRID",
    CampaignTitle       = "OPERACIÓN ALBORÁN — ENTRE DOS TIERRAS (2028)",
    TaskForceName       = "LA FLOTA & EJÉRCITO DEL AIRE",
    PlayerSide          = "Spain",
    EnemySide           = "Algeria",
    DisplayMode         = "modeless", -- "modeless" (ScenEdit_SpecialMessage) or "modal" (UI_CallAdvancedHTMLDialog)
    EnableCategories    = false,      -- true = always show categories, false = flat list, "auto" = when #objectives >= CategoryThreshold
    CategoryThreshold   = 10,         -- Used when EnableCategories == "auto"
    ShowDescriptions    = false,      -- Toggle subtitle descriptions inside objective cards
    ShowDevKeys         = false,      -- Toggle raw OBJ_* key tags in DevMode
    BaselineKey         = "OT_BASELINE_EDT",
    DevModeKeys         = { "OT_DEV_MODE", "ESC_DEV_MODE" },
    VictoryScore        = 67,
    DefeatScore         = 0,

    -- Melilla convoy protection check
    ConvoyShips         = {
        { name = "F-85 Navarra",                 aliases = {} },
        { name = "A-06 Ysabel (army BTL RO/RO)", aliases = { "A-06 Ysabel" } },
    },

    -- Pillar 1: Western LR SAM Belt (UNKNOWN pool to player -> showTotal = false!)
    -- Counts destroyed OR radar-blinded (zero operational radar sensors).
    WesternLrSams       = {
        required  = 7,
        showTotal = false,
        units     = {
            "S-400 Bn #1 (Oran / Mers El Kébir West)",
            "S-400 Bn #2 (Tlemcen / Western Belt)",
            "S-400 Bn #3 (Oran East / Arzew)",
            "S-400 Bn #4 (Mostaganem / Alboran)",
            "S-400 Bn #8 (Béchar)",
            "S-300PMU-2 Bn #1 (Oran / Tafraoui)",
            "S-300PMU-2 Bn #2 (Sidi Bel Abbès)",
            "S-300PMU-2 Bn #3 (Ghazaouet / Maghnia)",
            "HQ-9B Bn #1 (Mecheria AB)",
            "HQ-9B Bn #2 (Béchar West)",
        },
    },

    -- Pillar 2a: DAT C2 Bunkers (AUTO-DETECTABLE / KNOWN -> showTotal = true!)
    DatC2Bunkers        = {
        required  = 2,
        showTotal = true,
        units     = {
            "DAT Western Sector Command Bunker #1 (Oran / 2nd MR)",
            "DAT Western Frontier C2 Bunker #2 (Tlemcen)",
            "DAT National Air Defense Command Bunker #3 (Réghaïa / Algiers)",
            "DAT Southern Sector Command Bunker #4 (Béchar / 3rd MR)",
        },
    },

    -- Pillar 2b: DAT Logistics Depots (AUTO-DETECTABLE / KNOWN -> showTotal = true!)
    DatLogDepots        = {
        required  = 2,
        showTotal = true,
        units     = {
            "DAT Western Missile Depot #1 (Sidi Bel Abbès)",
            "DAT Northwest Ordnance Complex #2 (Mascara)",
            "DAT Central SAM Logistics Complex #3 (Blida / Algiers)",
            "DAT Interior Missile Reserve Depot #4 (Ain Oussera)",
        },
    },

    -- Pillar 3a: Coastal SSM Batteries (UNKNOWN pool to player -> showTotal = false!)
    CoastalSsmBatteries = {
        required  = 5,
        showTotal = false,
        units     = {
            "CM-302 (YJ-12B) Coastal Bn #1 (Oran / Bousfer)",
            "CM-302 (YJ-12B) Coastal Bn #2 (Beni Saf)",
            "CM-302 (YJ-12B) Coastal Bn #3 (Ghazaouet)",
            "CM-302 (YJ-12B) Coastal Bn #4 (Algiers West)",
            "CM-302 (YJ-12B) Coastal Bn #5 (Oran / Arzew)",
            "CM-302 (YJ-12B) Coastal Bn #6 (Beni Saf East)",
            "CM-302 (YJ-12B) Coastal Bn #7 (Ghazaouet East)",
            "CM-302 (YJ-12B) Coastal Bn #8 (Algiers East)",
        },
    },

    -- Pillar 3b: Algerian Naval, Subsurface & Air Attrition Quotas (explicit quotas -> X/Y)
    AlgerianNavyQuota   = { requiredShips = 8 },
    AlgerianSubQuota    = { requiredSubs = 3 },
    AlgerianAirQuota    = { requiredAir = 30 },

    -- Pillar 4: Strategic EW Jammers (UNKNOWN pool to player -> showTotal = false!)
    StrategicEwJammers  = {
        required  = 2,
        showTotal = false,
        units     = {
            "Krasukha-4 EW #1 (Oran)",
            "Krasukha-4 EW #2 (Tlemcen)",
            "Krasukha-4 EW #3 (Algiers)",
            "Murmansk-BN EW #1 (Sidi Bel Abbès)",
            "Murmansk-BN EW #2 (Béchar)",
        },
    },
}

M.Config = OT_CONFIG

-- ==============================================================================
-- 2. SANDBOX-SAFE HELPERS & JSON SERIALIZER (Zero rawget/load/multi-arg print)
-- ==============================================================================
local function SafeField(obj, fieldName, fallback)
    if obj == nil then return fallback end
    local ok, val = pcall(function() return obj[fieldName] end)
    if ok and val ~= nil and val ~= "" then
        return val
    end
    return fallback
end

local function Trim(s)
    return tostring(s or ""):match("^%s*(.-)%s*$")
end

local function IsDevMode()
    for _, key in ipairs(OT_CONFIG.DevModeKeys or {}) do
        local ok, val = pcall(ScenEdit_GetKeyValue, key)
        if ok and val ~= nil then
            local s = tostring(val):lower()
            if s == "true" or s == "1" or s == "yes" then
                return true
            end
        end
    end
    return false
end

local JSON = {}

function JSON.kind_of(obj)
    if type(obj) ~= "table" then return type(obj) end
    local i = 1
    for _ in pairs(obj) do
        if obj[i] ~= nil then i = i + 1 else return "table" end
    end
    if i == 1 then return "table" else return "array" end
end

function JSON.escape_str(s)
    s              = tostring(s or "")
    local in_char  = { '\\', '"', '/', '\b', '\f', '\n', '\r', '\t' }
    local out_char = { '\\', '"', '/', 'b', 'f', 'n', 'r', 't' }
    for i, c in ipairs(in_char) do
        s = s:gsub(c, '\\' .. out_char[i])
    end
    s = s:gsub("[%c]", " ")
    return s
end

function JSON.stringify(obj, as_key)
    local s = {}
    local kind = JSON.kind_of(obj)
    if kind == "array" then
        if as_key then error("JSON Error: Cannot encode array as key.") end
        s[#s + 1] = "["
        for i, val in ipairs(obj) do
            if i > 1 then s[#s + 1] = "," end
            s[#s + 1] = JSON.stringify(val)
        end
        s[#s + 1] = "]"
    elseif kind == "table" then
        if as_key then error("JSON Error: Cannot encode table as key.") end
        s[#s + 1] = "{"
        for k, v in pairs(obj) do
            if #s > 1 then s[#s + 1] = "," end
            s[#s + 1] = JSON.stringify(tostring(k), true)
            s[#s + 1] = ":"
            s[#s + 1] = JSON.stringify(v)
        end
        s[#s + 1] = "}"
    elseif kind == "string" then
        return '"' .. JSON.escape_str(obj) .. '"'
    elseif kind == "number" then
        if as_key then return '"' .. tostring(obj) .. '"' end
        return tostring(obj)
    elseif kind == "boolean" then
        return tostring(obj)
    elseif kind == "nil" then
        return "null"
    else
        return '"' .. JSON.escape_str(tostring(obj)) .. '"'
    end
    return table.concat(s)
end

local function EscapePercentsButKeep_s(str)
    str = string.gsub(str, 'value="%%s"', 'value="__FMT_S__"', 1)
    str = string.gsub(str, "%%", "%%%%")
    str = string.gsub(str, 'value="__FMT_S__"', 'value="%%s"', 1)
    return str
end

local function EscapeHtmlAttr(str)
    str = tostring(str or "")
    str = str:gsub("&", "&amp;")
    str = str:gsub('"', "&quot;")
    str = str:gsub("<", "&lt;")
    str = str:gsub(">", "&gt;")
    return str
end

local MONTHS_UP = { "JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC" }

local function BuildTimestampLabel()
    local curEpoch = nil
    pcall(function() curEpoch = tonumber(ScenEdit_CurrentTime()) end)
    if curEpoch then
        local ok, t = pcall(os.date, "!*t", curEpoch)
        if ok and type(t) == "table" and t.year and t.month and t.day then
            local mName = MONTHS_UP[t.month] or tostring(t.month)
            return string.format("%02d %s %04d // %02d:%02dZ", t.day, mName, t.year, t.hour or 0, t.min or 0)
        end
    end
    return "LIVE SNAPSHOT"
end

-- ==============================================================================
-- 3. LIVE OBJECTIVE EVALUATORS & FOG-OF-WAR-SAFE COUNTERS
-- ==============================================================================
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

local function UnitExistsWithAliases(sideName, spec)
    local names = { spec.name }
    if type(spec.aliases) == "table" then
        for _, a in ipairs(spec.aliases) do
            table.insert(names, a)
        end
    end
    for _, n in ipairs(names) do
        local okU, u = pcall(ScenEdit_GetUnit, { side = sideName, name = n })
        if okU and u ~= nil then
            return true
        end
    end
    return false
end

local function CountNeutralizedUnits(sideName, unitList, countBlindedAsDown)
    local total = #(unitList or {})
    local destroyed = 0
    local blinded = 0
    for _, uName in ipairs(unitList or {}) do
        local okU, u = pcall(ScenEdit_GetUnit, { side = sideName, name = uName })
        if not okU or u == nil then
            destroyed = destroyed + 1
        elseif countBlindedAsDown and not HasOperationalRadar(u) then
            blinded = blinded + 1
        end
    end
    return (destroyed + blinded), total, destroyed, blinded
end

local function CountLiveUnitsByDomain(sideName, domain)
    local okS, sideObj = pcall(VP_GetSide, { side = sideName })
    if not okS or sideObj == nil then return 0 end
    local okL, list = pcall(function() return sideObj:unitsBy(domain) end)
    if not okL or type(list) ~= "table" then return 0 end
    if domain == "Aircraft" then
        return #list
    end
    local count = 0
    for _, desc in ipairs(list) do
        local okU, u = pcall(ScenEdit_GetUnit, { guid = desc.guid })
        if okU and u ~= nil then
            if SafeField(u, "hostFacility", nil) == nil and SafeField(u, "base", nil) == nil then
                count = count + 1
            end
        end
    end
    return count
end

local function LoadBaseline()
    local okR, raw = pcall(ScenEdit_GetKeyValue, OT_CONFIG.BaselineKey)
    if okR and type(raw) == "string" and raw ~= "" then
        local sh, sb, ar = raw:match("^(%d+)|(%d+)|(%d+)$")
        if sh and sb and ar then
            return { ships = tonumber(sh) or 0, subs = tonumber(sb) or 0, air = tonumber(ar) or 0 }
        end
    end
    return nil
end

function M.CaptureBaseline(force)
    if not force then
        local existing = LoadBaseline()
        if existing then return existing end
    end
    local ships = CountLiveUnitsByDomain(OT_CONFIG.EnemySide, "Ship")
    local subs  = CountLiveUnitsByDomain(OT_CONFIG.EnemySide, "Submarine")
    local air   = CountLiveUnitsByDomain(OT_CONFIG.EnemySide, "Aircraft")
    pcall(ScenEdit_SetKeyValue, OT_CONFIG.BaselineKey, string.format("%d|%d|%d", ships, subs, air))
    return { ships = ships, subs = subs, air = air }
end

function M.Init()
    M.CaptureBaseline(false)
end

function M.Reset()
    pcall(ScenEdit_SetKeyValue, OT_CONFIG.BaselineKey, "")
    print("[OT " .. M.VERSION .. "] Baseline cleared (" .. OT_CONFIG.BaselineKey .. ").")
end

local function ParseKvsOverride(key)
    local okR, rawVal = pcall(ScenEdit_GetKeyValue, key)
    if not okR or type(rawVal) ~= "string" or Trim(rawVal) == "" then
        return nil
    end
    local statusPart, notePart = rawVal:match("^([^|]+)|(.*)$")
    if not statusPart then
        statusPart = rawVal
        notePart = ""
    end
    statusPart = Trim(statusPart)
    notePart = Trim(notePart)
    local up = statusPart:upper()
    local status, badge = "active", statusPart
    if up == "ACTIVE" or up == "IN_PROGRESS" then
        status, badge = "active", "ACTIVE"
    elseif up == "SUCCESS" or up == "COMPLETED" or up == "COMPLETE" or up == "WIN" or up == "TRUE" or up == "1" then
        status, badge = "completed", "COMPLETED"
    elseif up == "FAILED" or up == "FAIL" or up == "LOST" or up == "FALSE" or up == "0" then
        status, badge = "failed", "FAILED"
    elseif up == "PARTIAL" then
        status, badge = "partial", "PARTIAL"
    elseif up == "PENDING" then
        status, badge = "pending", "PENDING"
    elseif up == "HIDDEN" or up == "LOCKED" then
        status, badge = "hidden", "DEV: HIDDEN"
    end
    return { status = status, badge = badge, note = notePart }
end

local function BuildCountStatus(neutralized, required, totalKnown, showTotal, detailSuffix)
    local status = "active"
    local badge  = "INCOMPLETE"
    if neutralized >= required then
        status = "completed"
        badge  = "COMPLETED"
    elseif neutralized > 0 then
        status = "partial"
        badge  = "INCOMPLETE"
    end
    local countText
    if showTotal then
        countText = string.format("%d/%d", neutralized, totalKnown)
    else
        countText = tostring(neutralized)
    end
    local note = countText .. " neutralized"
    if detailSuffix and detailSuffix ~= "" then
        note = note .. " (" .. detailSuffix .. ")"
    end
    return status, badge, note
end

local function MakeObjectiveCard(key, group, title, description, status, badge, note)
    local ov = ParseKvsOverride(key)
    if ov then
        return {
            key         = key,
            group       = group,
            title       = title,
            description = description,
            status      = ov.status,
            badge       = ov.badge,
            note        = ov.note,
        }
    end
    return {
        key         = key,
        group       = group,
        title       = title,
        description = description,
        status      = status,
        badge       = badge,
        note        = note,
    }
end

function M.CollectData()
    local cfg = OT_CONFIG
    local devMode = IsDevMode()
    local baseline = M.CaptureBaseline(false) or { ships = 0, subs = 0, air = 0 }

    -- Current Spain score vs thresholds
    local okSc, curScore = pcall(ScenEdit_GetScore, cfg.PlayerSide)
    curScore = (okSc and tonumber(curScore)) or 0

    local objectives = {}

    -- Group 1: Campaign Score & Force Protection
    local scoreStatus, scoreBadge = "active", string.format("%d / %d PTS", curScore, cfg.VictoryScore)
    if curScore >= cfg.VictoryScore then
        scoreStatus, scoreBadge = "completed", "VICTORY REACHED"
    elseif curScore < cfg.DefeatScore then
        scoreStatus, scoreBadge = "failed", "DEFEAT THRESHOLD"
    end
    table.insert(objectives, MakeObjectiveCard(
        "OBJ_SCORE_STATUS",
        "Operational Mandate & Force Protection",
        "Campaign Score & Ceasefire Leverage",
        string.format(
            "Reach %d+ points to force Algiers to negotiate a maritime ceasefire. Dropping below %d ends the scenario in failure.",
            cfg.VictoryScore, cfg.DefeatScore),
        scoreStatus,
        scoreBadge,
        string.format("Current score: %d pts", curScore)
    ))

    local convoyAlive = 0
    local convoyTotal = #(cfg.ConvoyShips or {})
    local lostNames = {}
    for _, sp in ipairs(cfg.ConvoyShips or {}) do
        if UnitExistsWithAliases(cfg.PlayerSide, sp) then
            convoyAlive = convoyAlive + 1
        else
            table.insert(lostNames, sp.name)
        end
    end
    local cvStatus, cvBadge, cvNote
    if convoyAlive == convoyTotal then
        cvStatus, cvBadge, cvNote = "active", "INCOMPLETE",
            string.format("%d/%d vessels afloat", convoyAlive, convoyTotal)
    elseif convoyAlive > 0 then
        cvStatus, cvBadge, cvNote = "partial", "DAMAGED",
            string.format("%d/%d afloat — lost: %s", convoyAlive, convoyTotal, table.concat(lostNames, ", "))
    else
        cvStatus, cvBadge, cvNote = "failed", "LOST", "Both F-85 Navarra and A-06 Ysabel confirmed sunk"
    end
    table.insert(objectives, MakeObjectiveCard(
        "OBJ_MELILLA_CONVOY",
        "Operational Mandate & Force Protection",
        "Extract Melilla Convoy (F-85 Navarra & A-06 Ysabel)",
        "Safeguard surviving convoy vessels clear of the Alboran MEZ toward Almería.",
        cvStatus, cvBadge, cvNote
    ))

    -- Group 2: Pillar 1 — Western Long-Range SAM Belt (UNKNOWN pool -> no total shown!)
    local samDown, samTotal, samDes, samBld = CountNeutralizedUnits(cfg.EnemySide, cfg.WesternLrSams.units, true)
    local samStatus, samBadge, samNote = BuildCountStatus(
        samDown, cfg.WesternLrSams.required, samTotal, cfg.WesternLrSams.showTotal, nil
    )
    if samDown >= cfg.WesternLrSams.required then
        samNote = samNote .. " — western SAM belt degraded"
    end
    table.insert(objectives, MakeObjectiveCard(
        "OBJ_PILLAR1_LRSAM",
        "Pillar 1: Western Long-Range SAM Belt",
        "Long-Range SAMs Neutralized (S-400 / S-300 / HQ-9B)",
        "Suppress Algeria's western long-range SAM umbrella by destroying launchers or blinding engagement radars. Total remaining sites unknown.",
        samStatus, samBadge, samNote
    ))

    -- Group 3: Pillar 2 — DAT C2 & Missile Logistics (KNOWN / auto-detectable -> X/Y shown!)
    local c2Down, c2Total = CountNeutralizedUnits(cfg.EnemySide, cfg.DatC2Bunkers.units, false)
    local c2Status, c2Badge, c2Note = BuildCountStatus(
        c2Down, cfg.DatC2Bunkers.required, c2Total, cfg.DatC2Bunkers.showTotal, nil
    )
    table.insert(objectives, MakeObjectiveCard(
        "OBJ_PILLAR2_C2",
        "Pillar 2: DAT Command & Logistics Infrastructure",
        "DAT Air Defense C2 Bunkers Destroyed",
        "Hardened underground bunkers coordinate radar rotation and silent ambush cueing.",
        c2Status, c2Badge, c2Note
    ))

    local logDown, logTotal = CountNeutralizedUnits(cfg.EnemySide, cfg.DatLogDepots.units, false)
    local logStatus, logBadge, logNote = BuildCountStatus(
        logDown, cfg.DatLogDepots.required, logTotal, cfg.DatLogDepots.showTotal, nil
    )
    table.insert(objectives, MakeObjectiveCard(
        "OBJ_PILLAR2_LOG",
        "Pillar 2: DAT Command & Logistics Infrastructure",
        "DAT Missile Logistics Depots Destroyed",
        "Surface depots sustain SAM reloads and replacement batteries across Algeria.",
        logStatus, logBadge, logNote
    ))

    -- Group 4: Pillar 3 — Coastal SSM & Maritime Sea Denial
    local ssmDown, ssmTotal = CountNeutralizedUnits(cfg.EnemySide, cfg.CoastalSsmBatteries.units, false)
    local ssmStatus, ssmBadge, ssmNote = BuildCountStatus(
        ssmDown, cfg.CoastalSsmBatteries.required, ssmTotal, cfg.CoastalSsmBatteries.showTotal, nil
    )
    table.insert(objectives, MakeObjectiveCard(
        "OBJ_PILLAR3_SSM",
        "Pillar 3: Coastal AShM & Maritime Sea Denial",
        "Coastal Anti-Ship Missile Batteries Destroyed",
        "Eliminate mobile CM-302 coastal batteries threatening Alboran sea lanes. Exact remaining battery count unknown.",
        ssmStatus, ssmBadge, ssmNote
    ))

    local curShips = CountLiveUnitsByDomain(cfg.EnemySide, "Ship")
    local shipsSunk = math.max(0, (baseline.ships or curShips) - curShips)
    local reqShips = (cfg.AlgerianNavyQuota and cfg.AlgerianNavyQuota.requiredShips) or 8
    local shpStatus, shpBadge = BuildCountStatus(shipsSunk, reqShips, reqShips, true, nil)
    local shpNote = string.format("%d/%d sunk", shipsSunk, reqShips)
    table.insert(objectives, MakeObjectiveCard(
        "OBJ_PILLAR3_NAVY",
        "Pillar 3: Coastal AShM & Maritime Sea Denial",
        "Algerian Navy Surface Ships Sunk",
        "Degrade Algerian surface sea-denial forces contesting the Alboran MEZ.",
        shpStatus, shpBadge, shpNote
    ))

    local curSubs = CountLiveUnitsByDomain(cfg.EnemySide, "Submarine")
    local subsSunk = math.max(0, (baseline.subs or curSubs) - curSubs)
    local reqSubs = (cfg.AlgerianSubQuota and cfg.AlgerianSubQuota.requiredSubs) or 3
    local subStatus, subBadge = BuildCountStatus(subsSunk, reqSubs, reqSubs, true, nil)
    local subNote = string.format("%d/%d sunk", subsSunk, reqSubs)
    table.insert(objectives, MakeObjectiveCard(
        "OBJ_PILLAR3_SUBS",
        "Pillar 3: Coastal AShM & Maritime Sea Denial",
        "Algerian Submarines Sunk",
        "Hunt Kilo-class submarines threatening Spanish escorts and shipping.",
        subStatus, subBadge, subNote
    ))

    -- Group 5: Pillar 4 — Air Superiority & Electronic Warfare
    local curAir = CountLiveUnitsByDomain(cfg.EnemySide, "Aircraft")
    local airLost = math.max(0, (baseline.air or curAir) - curAir)
    local reqAir = (cfg.AlgerianAirQuota and cfg.AlgerianAirQuota.requiredAir) or 30
    local airStatus, airBadge = BuildCountStatus(airLost, reqAir, reqAir, true, nil)
    local airNote = string.format("%d/%d destroyed", airLost, reqAir)
    table.insert(objectives, MakeObjectiveCard(
        "OBJ_PILLAR4_AIR",
        "Pillar 4: Air Superiority & Electronic Warfare",
        "Algerian Military Aircraft Destroyed",
        "Attrit Algerian Air Force fighters, strikers, and support aircraft in the air or on the ground.",
        airStatus, airBadge, airNote
    ))

    local ewDown, ewTotal = CountNeutralizedUnits(cfg.EnemySide, cfg.StrategicEwJammers.units, false)
    local ewStatus, ewBadge, ewNote = BuildCountStatus(
        ewDown, cfg.StrategicEwJammers.required, ewTotal, cfg.StrategicEwJammers.showTotal, nil
    )
    table.insert(objectives, MakeObjectiveCard(
        "OBJ_PILLAR4_EW",
        "Pillar 4: Air Superiority & Electronic Warfare",
        "Strategic EW Jammers Destroyed (Krasukha-4 / Murmansk-BN)",
        "Optional high-value emitters degrading radar and communications across the theater. Exact total unknown.",
        ewStatus, ewBadge, ewNote
    ))

    -- Logistics & Sustainment Objectives (driven automatically by LOL via KVS flags)
    table.insert(objectives, MakeObjectiveCard(
        "OBJ_LOG_CEUTA",
        "Logistics & Sustainment",
        "Reinforce & Resupply Ceuta",
        "Deliver BRIMAR reinforcements, GBAD, and supply containers to Ceuta.",
        "active", "INCOMPLETE", "Awaiting landing & supplies"
    ))
    table.insert(objectives, MakeObjectiveCard(
        "OBJ_LOG_MELILLA",
        "Logistics & Sustainment",
        "Reinforce & Resupply Melilla",
        "Escort and deliver Army reinforcements, NASAMS II/Mistral, and supply containers to Melilla.",
        "active", "INCOMPLETE", "Awaiting landing & supplies"
    ))
    table.insert(objectives, MakeObjectiveCard(
        "OBJ_LOG_L61_UNREP",
        "Logistics & Sustainment",
        "Resupply L-61 Juan Carlos I (F-35B UNREP)",
        "Load the 9ª Escuadrilla / F-35B containers from Rota onto an AOR and replenish L-61 at sea.",
        "active", "INCOMPLETE", "Awaiting AOR replenishment"
    ))

    local counts = { total = 0, active = 0, completed = 0, partial = 0, incomplete = 0, failed = 0, pending = 0, hidden = 0 }
    local visibleObjectives = {}
    for _, entry in ipairs(objectives) do
        if entry.status ~= "hidden" or devMode then
            table.insert(visibleObjectives, entry)
            counts.total = counts.total + 1
            if entry.status == "active" or entry.status == "custom" then
                counts.active = counts.active + 1
            elseif entry.status == "completed" then
                counts.completed = counts.completed + 1
            elseif entry.status == "partial" then
                counts.partial = counts.partial + 1
            elseif entry.status == "failed" then
                counts.failed = counts.failed + 1
            elseif entry.status == "hidden" then
                counts.hidden = counts.hidden + 1
            else
                counts.pending = counts.pending + 1
            end
        end
    end
    counts.incomplete = counts.active + counts.partial

    local useCategories = false
    if cfg.EnableCategories == true then
        useCategories = true
    elseif cfg.EnableCategories == "auto" then
        useCategories = (#visibleObjectives >= (tonumber(cfg.CategoryThreshold) or 10))
    end

    return {
        superTitle       = cfg.SuperTitle,
        campaignTitle    = cfg.CampaignTitle,
        taskForceName    = cfg.TaskForceName,
        playerSide       = cfg.PlayerSide,
        timestamp        = BuildTimestampLabel(),
        devMode          = devMode,
        useCategories    = useCategories,
        showDescriptions = (cfg.ShowDescriptions == true),
        showDevKeys      = (cfg.ShowDevKeys == true),
        counts           = counts,
        objectives       = visibleObjectives,
    }
end

-- ==============================================================================
-- 4. HTML PAYLOAD BUILDER & DISPLAY
-- ==============================================================================
local function BuildHTMLPayload(data)
    local jsonStr = JSON.stringify(data)
    local safeAttr = EscapeHtmlAttr(jsonStr)
    local escapedTemplate = EscapePercentsButKeep_s(M.HTML_TEMPLATE)
    return string.format(escapedTemplate, safeAttr)
end

local function DisplayHTML(title, htmlPayload, displayMode, playerSide)
    local mode = tostring(displayMode or OT_CONFIG.DisplayMode or "modeless"):lower()
    if mode == "modal" then
        UI_CallAdvancedHTMLDialog(title, htmlPayload, { "Close" })
        return true
    end
    local targetSide = (playerSide and playerSide ~= "") and playerSide or OT_CONFIG.PlayerSide
    return pcall(ScenEdit_SpecialMessage, targetSide, htmlPayload)
end

function M.Open(displayMode)
    local data = M.CollectData()
    local htmlPayload = BuildHTMLPayload(data)
    return DisplayHTML("OT: Operational Objectives", htmlPayload, displayMode, data.playerSide)
end

function M.Status()
    local data = M.CollectData()
    print("=================================================================")
    print(string.format("[OT %s] %s | Total=%d | Completed=%d | Incomplete=%d | Failed=%d",
        M.VERSION, tostring(data.timestamp), data.counts.total, data.counts.completed,
        data.counts.incomplete, data.counts.failed))
    for _, o in ipairs(data.objectives or {}) do
        print(string.format("  [%-11s] %-52s | %s", tostring(o.badge), tostring(o.title), tostring(o.note)))
    end
    print("=================================================================")
end

-- ==============================================================================
-- 5. EMBEDDED ZERO-DEPENDENCY HTML TEMPLATE (Spanish EMAD/MOPS Dark Theme)
-- ==============================================================================
M.HTML_TEMPLATE = [==[<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>OT: Operational Objectives</title>
    <style>
        :root {
            --bg-base: #070a12;
            --bg-panel: #0d1322;
            --bg-card: #121a2d;
            --bg-card-hover: #18233c;
            --border-subtle: #1c273e;
            --border-bright: #293a5c;
            --text-primary: #f0f4f8;
            --text-muted: #8899b0;
            --text-dim: #54657e;
            --cyan: #00d2ff;
            --cyan-glow: rgba(0, 210, 255, 0.25);
            --amber: #ffb703;
            --red: #ff3344;
            --green: #00e676;
            --es-gold: #f1bf00;
            --es-red: #aa151b;
        }
        * { box-sizing: border-box; margin: 0; padding: 0; }
        body {
            font-family: 'Segoe UI', -apple-system, BlinkMacSystemFont, Tahoma, Geneva, Verdana, sans-serif;
            background-color: var(--bg-base);
            color: var(--text-primary);
            padding: 14px;
            overflow-x: hidden;
            line-height: 1.4;
        }
        .container { width: 100%; max-width: 1040px; margin: 0 auto; }
        .header-banner {
            background: linear-gradient(180deg, rgba(16, 24, 40, 0.97) 0%, rgba(10, 15, 26, 0.97) 100%);
            border: 1px solid var(--border-bright);
            border-radius: 10px;
            padding: 14px 18px;
            margin-bottom: 12px;
            box-shadow: 0 10px 30px rgba(0, 0, 0, 0.72);
            position: relative;
            overflow: hidden;
        }
        .header-banner::before {
            content: "";
            position: absolute;
            top: 0; left: 0; right: 0; height: 4px;
            background: linear-gradient(90deg, #aa151b 0%, #aa151b 25%, #f1bf00 25%, #f1bf00 75%, #aa151b 75%, #aa151b 100%);
        }
        .banner-top { display: flex; align-items: center; justify-content: center; position: relative; }
        .title-center { text-align: center; flex: 1; min-width: 0; }
        .main-heading { font-size: 1.45em; font-weight: 800; letter-spacing: 2.5px; color: #ffffff; text-transform: uppercase; text-shadow: 0 0 14px var(--cyan-glow); }
        .dev-badge {
            display: none; position: absolute; right: 0; top: 50%; transform: translateY(-50%);
            font-size: 0.66em; font-weight: 800; letter-spacing: 1px; text-transform: uppercase;
            padding: 2px 8px; border-radius: 4px; background: rgba(241, 191, 0, 0.16); color: var(--es-gold);
            border: 1px solid rgba(241, 191, 0, 0.5);
        }
        .dev-badge.visible { display: inline-block; }
        .toolbar {
            display: flex; align-items: center; justify-content: space-between; flex-wrap: wrap; gap: 8px;
            background: var(--bg-panel); border: 1px solid var(--border-subtle); border-radius: 8px;
            padding: 9px 12px; margin-bottom: 12px;
        }
        .filter-pills { display: flex; flex-wrap: wrap; gap: 6px; }
        .filter-pill {
            appearance: none; border: 1px solid var(--border-bright); background: rgba(8, 12, 22, 0.82);
            color: var(--text-muted); border-radius: 5px; padding: 5px 10px; font-size: 0.72em;
            font-weight: 700; letter-spacing: 0.8px; text-transform: uppercase; cursor: pointer;
            display: inline-flex; align-items: center; gap: 6px;
        }
        .filter-pill .count { font-family: Consolas, monospace; padding: 0 5px; border-radius: 3px; background: rgba(255,255,255,0.08); color: var(--text-primary); }
        .filter-pill.is-selected { background: rgba(0, 210, 255, 0.16); border-color: var(--cyan); color: var(--cyan); }
        .filter-pill.f-completed.is-selected { background: rgba(0, 230, 118, 0.15); border-color: var(--green); color: var(--green); }
        .filter-pill.f-partial.is-selected { background: rgba(255, 183, 3, 0.15); border-color: var(--amber); color: var(--amber); }
        .filter-pill.f-failed.is-selected { background: rgba(255, 51, 68, 0.15); border-color: var(--red); color: var(--red); }
        .group-actions { display: flex; gap: 6px; }
        .action-btn {
            appearance: none; border: 1px solid var(--border-bright); background: rgba(8, 12, 22, 0.85);
            color: var(--text-muted); border-radius: 5px; padding: 5px 9px; font-size: 0.7em;
            font-weight: 700; letter-spacing: 0.6px; text-transform: uppercase; cursor: pointer;
        }
        .action-btn:hover { border-color: var(--cyan); color: var(--text-primary); }
        .groups-stack { display: flex; flex-direction: column; gap: 10px; }
        .flat-list { display: flex; flex-direction: column; gap: 7px; }
        details.group-box { background: var(--bg-panel); border: 1px solid var(--border-subtle); border-radius: 8px; overflow: hidden; }
        details.group-box > summary {
            list-style: none; cursor: pointer; padding: 10px 14px; display: flex;
            align-items: center; justify-content: space-between; gap: 12px;
            background: linear-gradient(90deg, rgba(18, 26, 45, 0.95) 0%, rgba(13, 19, 34, 0.95) 100%);
        }
        details.group-box > summary::-webkit-details-marker { display: none; }
        details.group-box[open] > summary { border-bottom: 1px solid var(--border-subtle); }
        .summary-left { display: flex; align-items: center; gap: 9px; }
        .summary-chevron { color: var(--es-gold); font-size: 0.8em; transition: transform 0.15s ease; }
        details.group-box[open] .summary-chevron { transform: rotate(90deg); }
        .summary-title { font-size: 0.86em; font-weight: 800; letter-spacing: 1.4px; text-transform: uppercase; color: #ffffff; }
        .summary-meta { font-size: 0.72em; font-weight: 700; color: var(--text-muted); letter-spacing: 0.7px; text-transform: uppercase; }
        .group-body { padding: 10px 12px; display: flex; flex-direction: column; gap: 7px; }
        .obj-card {
            display: flex; align-items: center; justify-content: space-between; gap: 14px;
            background: var(--bg-card); border: 1px solid var(--border-subtle); border-left: 4px solid var(--text-dim);
            border-radius: 6px; padding: 9px 13px;
        }
        .obj-card:hover { background: var(--bg-card-hover); border-color: var(--border-bright); }
        .obj-card.active { border-left-color: var(--cyan); }
        .obj-card.completed { border-left-color: var(--green); }
        .obj-card.partial { border-left-color: var(--amber); }
        .obj-card.failed { border-left-color: var(--red); }
        .obj-main { flex: 1; min-width: 0; }
        .obj-title-row { display: flex; align-items: center; flex-wrap: wrap; gap: 8px; }
        .obj-title { font-size: 0.92em; font-weight: 700; color: var(--text-primary); }
        .dev-key-tag { font-family: Consolas, monospace; font-size: 0.68em; color: var(--es-gold); background: rgba(241,191,0,0.1); border: 1px solid rgba(241,191,0,0.3); padding: 1px 6px; border-radius: 3px; }
        .obj-desc { font-size: 0.78em; color: var(--text-muted); margin-top: 2px; }
        .obj-note { font-size: 0.76em; color: var(--cyan); margin-top: 4px; font-weight: 600; }
        .status-pill {
            font-size: 0.68em; font-weight: 800; letter-spacing: 0.9px; text-transform: uppercase;
            padding: 4px 10px; border-radius: 4px; border: 1px solid transparent; white-space: nowrap; flex-shrink: 0;
        }
        .status-pill.active { color: var(--cyan); background: rgba(0,210,255,0.13); border-color: rgba(0,210,255,0.45); }
        .status-pill.completed { color: var(--green); background: rgba(0,230,118,0.13); border-color: rgba(0,230,118,0.45); }
        .status-pill.partial { color: var(--amber); background: rgba(255,183,3,0.14); border-color: rgba(255,183,3,0.45); }
        .status-pill.failed { color: var(--red); background: rgba(255,51,68,0.14); border-color: rgba(255,51,68,0.45); }
        .status-pill.pending { color: var(--text-muted); background: rgba(84,101,126,0.16); border-color: rgba(84,101,126,0.4); }
        .empty-state { background: var(--bg-panel); border: 1px dashed var(--border-bright); border-radius: 8px; padding: 20px; text-align: center; color: var(--text-muted); font-size: 0.84em; }
        .footer-bar { text-align: center; font-size: 0.68em; letter-spacing: 1.4px; text-transform: uppercase; color: var(--text-dim); padding: 12px 0 2px; }
    </style>
</head>
<body>
    <input type="hidden" id="model_data" value="%s">
    <div class="container">
        <div class="header-banner">
            <div class="banner-top">
                <div class="title-center">
                    <div class="main-heading">OPERATIONAL OBJECTIVES</div>
                </div>
                <span class="dev-badge" id="ui-dev-badge">DEV MODE</span>
            </div>
        </div>
        <div class="toolbar">
            <div class="filter-pills" id="ui-filters"></div>
            <div class="group-actions" id="ui-group-actions">
                <button type="button" class="action-btn" id="btn-expand-all">Expand All</button>
                <button type="button" class="action-btn" id="btn-collapse-all">Collapse All</button>
            </div>
        </div>
        <div class="groups-stack" id="ui-groups"></div>
        <div class="footer-bar" id="ui-footer">EMAD / MOPS // LIVE SNAPSHOT</div>
    </div>
    <script>
        function escHtml(s) {
            return String(s == null ? '' : s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;').replace(/'/g, '&#39;');
        }
        function loadModel() {
            const el = document.getElementById('model_data');
            const raw = el ? String(el.value || '').trim() : '';
            if (!raw || raw === '%s') return { superTitle: 'MOPS MADRID', campaignTitle: 'ENTRE DOS TIERRAS (2028)', counts: { total: 0, active: 0, completed: 0, partial: 0, failed: 0, pending: 0 }, objectives: [] };
            try { return JSON.parse(raw); } catch (e) { return { objectives: [] }; }
        }
        let activeFilter = 'all';
        const modelData = loadModel();
        function renderHeader(m) {
            const badge = document.getElementById('ui-dev-badge');
            if (m.devMode) badge.classList.add('visible'); else badge.classList.remove('visible');
            const actions = document.getElementById('ui-group-actions');
            if (actions) actions.style.display = m.useCategories ? '' : 'none';
            if (m.playerSide) document.getElementById('ui-footer').textContent = `OT OBJECTIVE TRACKER // SIDE: ${String(m.playerSide).toUpperCase()} // LIVE SNAPSHOT`;
        }
        function renderFilters(m) {
            const c = m.counts || { total: 0, active: 0, completed: 0, partial: 0, incomplete: 0, failed: 0, pending: 0 };
            const incCount = (c.incomplete != null) ? c.incomplete : ((c.active || 0) + (c.partial || 0));
            const defs = [
                { id: 'all', label: 'All', count: c.total || 0, cls: '' },
                { id: 'completed', label: 'Completed', count: c.completed || 0, cls: 'f-completed' },
                { id: 'incomplete', label: 'Incomplete', count: incCount, cls: '' },
                { id: 'failed', label: 'Failed', count: c.failed || 0, cls: 'f-failed' }
            ];
            const el = document.getElementById('ui-filters');
            el.innerHTML = defs.map(d => `<button type="button" class="filter-pill ${d.cls} ${activeFilter === d.id ? 'is-selected' : ''}" data-filter="${d.id}">${escHtml(d.label)} <span class="count">${d.count}</span></button>`).join('');
            el.querySelectorAll('.filter-pill').forEach(btn => {
                btn.addEventListener('click', () => {
                    activeFilter = btn.getAttribute('data-filter') || 'all';
                    renderFilters(modelData);
                    renderGroups(modelData);
                });
            });
        }
        function matchesFilter(o, f) {
            if (f === 'all') return true;
            const st = (o.status || 'pending').toLowerCase();
            if (f === 'incomplete') return st === 'active' || st === 'partial' || st === 'custom' || st === 'pending';
            return st === f;
        }
        function buildCard(o, m) {
            const st = (o.status || 'pending').toLowerCase();
            const keyTag = (m.devMode && m.showDevKeys) ? `<span class="dev-key-tag">${escHtml(o.key || '')}</span>` : '';
            const desc = (m.showDescriptions && o.description) ? `<div class="obj-desc">${escHtml(o.description)}</div>` : '';
            const note = o.note ? `<div class="obj-note">${escHtml(o.note)}</div>` : '';
            return `<div class="obj-card ${escHtml(st)}"><div class="obj-main"><div class="obj-title-row"><span class="obj-title">${escHtml(o.title)}</span>${keyTag}</div>${desc}${note}</div><span class="status-pill ${escHtml(st)}">${escHtml(o.badge || 'INCOMPLETE')}</span></div>`;
        }
        function renderGroups(m) {
            const root = document.getElementById('ui-groups');
            const filtered = (m.objectives || []).filter(o => matchesFilter(o, activeFilter));
            if (filtered.length === 0) {
                root.innerHTML = `<div class="empty-state">No objectives match filter: <strong>${escHtml(activeFilter.toUpperCase())}</strong>.</div>`;
                return;
            }
            if (!m.useCategories) {
                root.innerHTML = `<div class="flat-list">${filtered.map(o => buildCard(o, m)).join('')}</div>`;
                return;
            }
            const order = [], map = {};
            filtered.forEach(o => {
                const g = o.group || 'General';
                if (!map[g]) { map[g] = []; order.push(g); }
                map[g].push(o);
            });
            root.innerHTML = order.map(g => {
                const items = map[g];
                const done = items.filter(x => x.status === 'completed').length;
                const cards = items.map(o => buildCard(o, m)).join('');
                return `<details class="group-box" open><summary><div class="summary-left"><span class="summary-chevron">&#9658;</span><span class="summary-title">${escHtml(g)}</span></div><span class="summary-meta">${done}/${items.length} COMPLETED</span></summary><div class="group-body">${cards}</div></details>`;
            }).join('');
        }
        document.getElementById('btn-expand-all').addEventListener('click', () => document.querySelectorAll('details.group-box').forEach(d => { d.open = true; }));
        document.getElementById('btn-collapse-all').addEventListener('click', () => document.querySelectorAll('details.group-box').forEach(d => { d.open = false; }));
        renderHeader(modelData);
        renderFilters(modelData);
        renderGroups(modelData);
    </script>
</body>
</html>]==]

-- ==============================================================================
-- 6. INITIALIZATION (Standard subsystem init — never auto-opens UI on load)
-- ==============================================================================
OT = M
M.Init()

return M
