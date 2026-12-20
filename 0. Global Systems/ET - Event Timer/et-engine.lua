-- ==============================================================================
-- CMO GLOBAL SYSTEMS — EVENT TIMER (ET) STARTER TEMPLATE v1
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Target Environment : Command: Modern Operations (CMO) Build v1.06+ / DB3K v519+
-- Purpose:
--   Single portable, table-driven event & timeline scheduler replacing dozens of
--   manual Editor time triggers. Tracks elapsed scenario time in minutes, fires
--   each stage strictly once (save/reload safe via KVS key ET_STATE), and runs
--   optional periodic conditional triggers even after all timed stages complete.
--
-- Supported Stage & Conditional Actions:
--   * missions         : Enable/disable premade Editor missions
--   * missionTransfers : Move units from one mission to another (optionally toggle both)
--   * doctrines        : Mission / Side / Unit doctrine overrides (ScenEdit_SetDoctrine)
--   * wraOverrides     : Weapon Release Authorization overrides (ScenEdit_SetDoctrineWRA)
--   * manualSalvos     : Round-robin weapon allocation across a mission's targetlist
--   * directFires      : Directed contact/BOL salvo from a shooter unit to a target unit
--   * postures         : Side posture transitions (ScenEdit_SetSidePosture)
--   * zones            : No-Nav (type=0) / Exclusion (type=1) zone toggles
--   * damages          : Dynamic hull/fire/flood/engine/component damage injections
--   * sideTransfers    : Full side-to-side force transfer (hosts, embarked, groups)
--   * message          : Styled FLASH / FRAGO / INTEL Special Messages (or raw html)
--   * specialActions   : Register repeatable player Special Actions (e.g. re-open briefing)
--   * onFire(min)      : Optional custom Lua callback hook
--
-- Editor Wiring (Standard 2-Event Inline Convention):
--   * Event 1 ("ET init", Trigger: "Scenario is Loaded", Repeatable = TRUE):
--       Paste this full script inline (registers ET global and calls ET.Init()).
--   * Event 2 ("ET tick", Trigger: "Regular Time: 1 Minute", Repeatable = TRUE):
--       if ET and ET.Tick then ET.Tick() end
--   * Reset automatically handled by devmode.lua (v8+) & releasemode.lua (v7+).
-- ==============================================================================

local M = {}
M.VERSION = "v1"

-- ==============================================================================
-- 1. PORTABLE TIMELINE CONFIGURATION (Edit this block per scenario)
-- ==============================================================================
local ET_CONFIG = {
    Enabled    = true,
    PlayerSide = "",            -- Leave "" to auto-detect via ScenEdit_PlayerSide()
    DevModeKey = "ET_DEV_MODE", -- Also respects DEV_MODE and NSAP_DEV_MODE
    VerboseLog = false,         -- Set true for full stage action logs even outside DevMode
    StateKey   = "ET_STATE",

    -- Timed stages (sorted automatically by atMinutes; each id fires strictly once)
    Stages = {
        -- {
        --     id        = "T010_OPENING_STRIKE",
        --     atMinutes = 10,
        --     label     = "Enable opening strike & shift posture",
        --     missions  = {
        --         { side = "Red", name = "RED STRIKE 1", active = true },
        --     },
        --     doctrines = {
        --         { side = "Red", mission = "RED STRIKE 1", settings = { weapon_control_status_surface = 1 } },
        --     },
        --     postures  = {
        --         { from = "Blue", to = "Red", posture = "U" },
        --     },
        --     zones     = {
        --         { side = "Blue", name = "RESTRICTED_ZONE", zoneType = 0, active = false },
        --     },
        --     message   = {
        --         side     = "Blue", -- Optional; defaults to ET_CONFIG.PlayerSide / ScenEdit_PlayerSide()
        --         style    = "FRAGO", -- "FLASH" | "FRAGO" | "INTEL" (or pass raw html = "...")
        --         title    = "FRAGO 01 &mdash; OPENING ORDERS",
        --         subject  = "SUBJECT: UPDATED RULES OF ENGAGEMENT",
        --         sections = {
        --             {
        --                 heading    = "1. SITUATION",
        --                 paragraphs = { "Hostile units have entered the exclusion zone." },
        --                 bullets    = { "<B>Action:</B> Maintain defensive posture." },
        --             },
        --         },
        --         roe      = "<B>ROE:</B> Weapons tight until fired upon.",
        --         footer   = "HQ // SECRET",
        --     },
        --     specialActions = {
        --         {
        --             side            = "Blue",
        --             name            = "FRAGO 01 - Briefing",
        --             description     = "Re-open FRAGO 01 briefing.",
        --             repeatable      = true,
        --             useStageMessage = true,
        --         },
        --     },
        --     onFire    = function(elapsedMin)
        --         -- Optional custom Lua callback
        --     end,
        -- },
        --
        -- {
        --     id            = "T060_REINFORCEMENTS",
        --     atMinutes     = 60,
        --     label         = "Transfer reserve forces & inject scripted ship damage",
        --     sideTransfers = {
        --         { from = "Blue Reserve", to = "Blue" },
        --     },
        --     missionTransfers = {
        --         { side = "Red", from = "RED PATROL", to = "RED STRIKE", activateTarget = true, deactivateSource = true },
        --     },
        --     damages = {
        --         {
        --             side              = "Blue",
        --             unitname          = "DDG-101 Example",
        --             dp                = 200,
        --             fires             = 2,
        --             engineDamage      = "Light",
        --             componentPatterns = {
        --                 { pattern = "radar", level = "Destroyed" },
        --             },
        --         },
        --     },
        -- },
    },

    -- Event-driven one-shot conditionals evaluated inside ET.Tick() (even after all Stages finish).
    -- Supports every action field that Stages support (missions, postures, zones, message, onFire, etc.).
    Conditionals = {
        -- {
        --     id               = "COND_KEY_SHIP_LOST",
        --     label            = "FLASH alert if escort is lost after T+10m",
        --     afterStageId     = "T010_OPENING_STRIKE", -- Optional prerequisite stage id
        --     checkIntervalSec = 60,                    -- Optional throttle in sim seconds (default 0 = every tick)
        --     check            = function(elapsedMin)
        --         local ok, u = pcall(ScenEdit_GetUnit, { side = "Blue", name = "DDG-101 Example" })
        --         return (not ok) or (u == nil)
        --     end,
        --     message          = {
        --         style   = "FLASH",
        --         title   = "*** FLASH ***",
        --         subject = "ESCORT LOST",
        --         sections = {
        --             { heading = "1. REPORT", paragraphs = { "DDG-101 Example has been sunk." } },
        --         },
        --     },
        -- },
    },
}

-- ==============================================================================
-- 2. SANDBOX-SAFE HELPERS & KVS PERSISTENCE
-- ==============================================================================
local function IsObject(v)
    local t = type(v)
    return t == "table" or t == "userdata"
end

local function SafeField(obj, fieldName, fallback)
    if obj == nil then return fallback end
    local ok, val = pcall(function() return obj[fieldName] end)
    if ok and val ~= nil and val ~= "" then
        return val
    end
    return fallback
end

local function ResolvePlayerSide()
    if ET_CONFIG.PlayerSide and ET_CONFIG.PlayerSide ~= "" then
        return ET_CONFIG.PlayerSide
    end
    local okP, p = pcall(ScenEdit_PlayerSide)
    if okP and type(p) == "string" and p ~= "" then
        return p
    end
    return "playerside"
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
    local own = ParseBoolKey(ET_CONFIG.DevModeKey)
    if own ~= nil then return own end
    local shared = ParseBoolKey("DEV_MODE")
    if shared ~= nil then return shared end
    return ParseBoolKey("NSAP_DEV_MODE") == true
end

local function Log(msg, isImportant)
    if isImportant or ET_CONFIG.VerboseLog or IsDevMode() then
        print("[ET " .. M.VERSION .. "] " .. tostring(msg))
    end
end

local function NowEpoch()
    local ok, t = pcall(ScenEdit_CurrentTime)
    if ok and type(t) == "number" then return t end
    return 0
end

local function SplitStr(str, sep)
    local out = {}
    if not str or str == "" then return out end
    local pat = string.format("([^%s]+)", sep)
    for token in string.gmatch(str, pat) do
        table.insert(out, token)
    end
    return out
end

local function LoadState()
    local state = {
        startEpoch = nil,
        fired      = {},
    }
    local ok, raw = pcall(ScenEdit_GetKeyValue, ET_CONFIG.StateKey)
    if ok and type(raw) == "string" and raw ~= "" then
        for _, line in ipairs(SplitStr(raw, "\n")) do
            local cols = SplitStr(line, "|")
            if cols[1] == "START" and cols[2] then
                local num = tonumber(cols[2])
                if num and num > 0 then state.startEpoch = num end
            elseif cols[1] == "FIRED" and cols[2] then
                state.fired[cols[2]] = true
            end
        end
    end
    return state
end

local function SaveState(state)
    local lines = {}
    if state.startEpoch and state.startEpoch > 0 then
        table.insert(lines, string.format("START|%d", math.floor(state.startEpoch)))
    end
    local firedIds = {}
    for stageId, wasFired in pairs(state.fired or {}) do
        if wasFired then table.insert(firedIds, stageId) end
    end
    table.sort(firedIds)
    for _, stageId in ipairs(firedIds) do
        table.insert(lines, "FIRED|" .. tostring(stageId))
    end
    pcall(ScenEdit_SetKeyValue, ET_CONFIG.StateKey, table.concat(lines, "\n"))
end

local function ResolveStartEpoch(state)
    local now = NowEpoch()
    local okS, scen = pcall(VP_GetScenario)
    if okS and scen ~= nil then
        local stNum = tonumber(SafeField(scen, "StartTimeNum", nil))
        if stNum and stNum > 0 and now > 0 and math.abs(now - stNum) < (365 * 86400) then
            state.startEpoch = stNum
            return stNum
        end
    end
    if state.startEpoch and state.startEpoch > 0 then
        return state.startEpoch
    end
    state.startEpoch = now
    return now
end

-- ==============================================================================
-- 3. HTML MESSAGE FORMATTER (FLASH / FRAGO / INTEL or raw HTML)
-- ==============================================================================
local function BuildHtmlMessage(spec)
    if type(spec) == "string" then return spec end
    if type(spec) ~= "table" then return "" end
    if type(spec.html) == "string" and spec.html ~= "" then return spec.html end

    local style = tostring(spec.style or "FRAGO"):upper()
    local out = {}

    if style == "FLASH" then
        table.insert(out,
            '<DIV style="FONT-SIZE: 16px; MAX-WIDTH: 800px; BORDER-TOP: #c0392b 1px solid; FONT-FAMILY: \'Segoe UI\', Arial, sans-serif; BORDER-RIGHT: #c0392b 1px solid; BACKGROUND: #1a1a1a; BORDER-BOTTOM: #c0392b 1px solid; COLOR: #ffffff; PADDING-BOTTOM: 25px; PADDING-TOP: 25px; PADDING-LEFT: 25px; BORDER-LEFT: #ff0000 8px solid; LINE-HEIGHT: 1.6; PADDING-RIGHT: 25px">')
        table.insert(out,
            '<DIV style="MARGIN-BOTTOM: 25px; BORDER-BOTTOM: #ff0000 2px solid; PADDING-BOTTOM: 15px; TEXT-ALIGN: center">')
        table.insert(out,
            '<H1 style="FONT-SIZE: 28px; TEXT-TRANSFORM: uppercase; FONT-WEIGHT: bold; COLOR: #ff0000; MARGIN: 0px; LETTER-SPACING: 2px">'
            .. tostring(spec.title or "*** FLASH FLASH FLASH ***") .. '</H1>')
        if spec.kicker then
            table.insert(out,
                '<P style="FONT-SIZE: 20px; COLOR: #ff4d4d; FONT-STYLE: italic; MARGIN: 5px 0px 0px">'
                .. tostring(spec.kicker) .. '</P>')
        end
        table.insert(out, '</DIV>')
        if spec.from then table.insert(out, '<P style="FONT-SIZE: 14px"><B>FROM:</B> ' .. tostring(spec.from) .. '</P>') end
        if spec.to then table.insert(out, '<P style="FONT-SIZE: 14px"><B>TO:</B> ' .. tostring(spec.to) .. '</P>') end
        if spec.subject then
            table.insert(out, '<P style="FONT-SIZE: 14px"><B>SUBJECT:</B> ' .. tostring(spec.subject) .. '</P>')
        end
        table.insert(out,
            '<HR style="BORDER-TOP: #ff0000 1px solid; BORDER-RIGHT: 0px; BORDER-BOTTOM: 0px; BORDER-LEFT: 0px; MARGIN: 20px 0px">')

        for _, sec in ipairs(spec.sections or {}) do
            if sec.heading then
                table.insert(out,
                    '<H2 style="FONT-SIZE: 20px; TEXT-TRANSFORM: uppercase; COLOR: #ff0000">'
                    .. tostring(sec.heading) .. '</H2>')
            end
            for _, p in ipairs(sec.paragraphs or {}) do
                table.insert(out, '<P style="FONT-SIZE: 17px">' .. tostring(p) .. '</P>')
            end
            if type(sec.bullets) == "table" and #sec.bullets > 0 then
                table.insert(out, '<UL style="FONT-SIZE: 17px; MARGIN-TOP: 0px; PADDING-LEFT: 25px">')
                for _, b in ipairs(sec.bullets) do
                    table.insert(out, '<LI style="MARGIN-BOTTOM: 8px">' .. tostring(b) .. '</LI>')
                end
                table.insert(out, '</UL>')
            end
        end

        if spec.callout then
            table.insert(out,
                '<DIV style="MARGIN-BOTTOM: 20px; BORDER-TOP: #ff0000 1px solid; BORDER-RIGHT: #ff0000 1px solid; BACKGROUND: #7f0000; BORDER-BOTTOM: #ff0000 1px solid; PADDING-BOTTOM: 15px; PADDING-TOP: 15px; PADDING-LEFT: 15px; BORDER-LEFT: #ff0000 1px solid; PADDING-RIGHT: 15px; border-radius: 4px">')
            table.insert(out,
                '<P style="FONT-SIZE: 17px; FONT-WEIGHT: bold; TEXT-ALIGN: center; MARGIN: 0px">'
                .. tostring(spec.callout) .. '</P></DIV>')
        end
        if spec.footer then
            table.insert(out,
                '<DIV style="FONT-SIZE: 16px; MARGIN-TOP: 30px; FONT-WEIGHT: bold; COLOR: #ff0000; TEXT-ALIGN: right">'
                .. tostring(spec.footer) .. '</DIV>')
        end
        table.insert(out, '</DIV>')
        return table.concat(out, "\n")
    end

    -- FRAGO / INTEL slate-dark card
    local isIntel = (style == "INTEL")
    local accent  = spec.accentColor or (isIntel and "#f39c12" or "#c0392b")
    local hColor  = spec.headingColor or (isIntel and "#f39c12" or "#e74c3c")

    table.insert(out,
        string.format(
            '<DIV style="FONT-SIZE: 16px; MAX-WIDTH: 800px; BORDER-TOP: #7f8c8d 1px solid; FONT-FAMILY: \'Segoe UI\', Arial, sans-serif; BORDER-RIGHT: #7f8c8d 1px solid; BACKGROUND: #2f3640; BORDER-BOTTOM: #7f8c8d 1px solid; COLOR: #dcdde1; PADDING-BOTTOM: 25px; PADDING-TOP: 25px; PADDING-LEFT: 25px; BORDER-LEFT: %s 6px solid; LINE-HEIGHT: 1.6; PADDING-RIGHT: 25px">',
            accent))
    table.insert(out,
        string.format('<DIV style="MARGIN-BOTTOM: 25px; BORDER-BOTTOM: %s 2px solid; PADDING-BOTTOM: 15px">', accent))
    table.insert(out,
        string.format(
            '<H1 style="FONT-SIZE: 24px; TEXT-TRANSFORM: uppercase; COLOR: %s; MARGIN: 0px; LETTER-SPACING: 1px">%s</H1>',
            hColor, tostring(spec.title or "OPERATIONAL DISPATCH")))
    if spec.subject then
        table.insert(out,
            '<P style="FONT-SIZE: 18px; COLOR: #a4b0be; FONT-STYLE: italic; MARGIN: 5px 0px 0px">'
            .. tostring(spec.subject) .. '</P>')
    end
    table.insert(out, '</DIV>')

    if type(spec.summaryParagraphs) == "table" and #spec.summaryParagraphs > 0 then
        table.insert(out,
            string.format(
                '<DIV style="MARGIN-BOTTOM: 25px; BACKGROUND: #353b48; COLOR: #bdc3c7; PADDING-BOTTOM: 20px; PADDING-TOP: 20px; PADDING-LEFT: 20px; BORDER-LEFT: %s 4px solid; PADDING-RIGHT: 20px; border-radius: 4px">',
                hColor))
        if spec.summaryHeading then
            table.insert(out,
                string.format(
                    '<H3 style="FONT-SIZE: 20px; TEXT-TRANSFORM: uppercase; COLOR: %s; MARGIN: 0px 0px 10px">%s</H3>',
                    hColor, tostring(spec.summaryHeading)))
        end
        for idx, p in ipairs(spec.summaryParagraphs) do
            local mb = (idx < #spec.summaryParagraphs) and "0px 0px 10px" or "0px"
            table.insert(out, string.format('<P style="FONT-SIZE: 17px; MARGIN: %s">%s</P>', mb, tostring(p)))
        end
        table.insert(out, '</DIV>')
    end

    for _, sec in ipairs(spec.sections or {}) do
        if sec.heading then
            table.insert(out,
                string.format(
                    '<H2 style="FONT-SIZE: 20px; BORDER-BOTTOM: #57606f 1px solid; TEXT-TRANSFORM: uppercase; COLOR: %s; PADDING-BOTTOM: 8px">%s</H2>',
                    tostring(spec.headingColor or "#f39c12"), tostring(sec.heading)))
        end
        for _, p in ipairs(sec.paragraphs or {}) do
            table.insert(out, '<P style="FONT-SIZE: 17px; MARGIN-BOTTOM: 10px">' .. tostring(p) .. '</P>')
        end
        if type(sec.bullets) == "table" and #sec.bullets > 0 then
            table.insert(out, '<UL style="FONT-SIZE: 17px; MARGIN-TOP: 0px; PADDING-LEFT: 25px">')
            for _, b in ipairs(sec.bullets) do
                table.insert(out, '<LI style="MARGIN-BOTTOM: 10px">' .. tostring(b) .. '</LI>')
            end
            table.insert(out, '</UL>')
        end
    end

    if spec.note then
        local noteBg = tostring(spec.noteBg or "#353b48")
        local noteBorder = tostring(spec.noteBorder or "#f39c12")
        local noteColor = spec.noteColor and ("COLOR: " .. tostring(spec.noteColor) .. "; ") or ""
        table.insert(out,
            string.format(
                '<P style="FONT-SIZE: 17px; BACKGROUND: %s; %sPADDING-BOTTOM: 15px; PADDING-TOP: 15px; PADDING-LEFT: 15px; BORDER-LEFT: %s 4px solid; PADDING-RIGHT: 15px; border-radius: 4px">%s</P>',
                noteBg, noteColor, noteBorder, tostring(spec.note)))
    end

    if spec.roe then
        table.insert(out,
            '<P style="FONT-SIZE: 17px; BACKGROUND: #c23616; COLOR: #f5f6fa; PADDING-BOTTOM: 15px; PADDING-TOP: 15px; PADDING-LEFT: 15px; BORDER-LEFT: #e84118 4px solid; PADDING-RIGHT: 15px; border-radius: 4px">'
            .. tostring(spec.roe) .. '</P>')
    end
    if spec.footer then
        table.insert(out,
            string.format(
                '<DIV style="FONT-SIZE: 16px; MARGIN-TOP: 30px; FONT-WEIGHT: bold; COLOR: %s; TEXT-ALIGN: right">%s</DIV>',
                hColor, tostring(spec.footer)))
    end
    table.insert(out, '</DIV>')
    return table.concat(out, "\n")
end

-- ==============================================================================
-- 4. STAGE ACTION EXECUTORS
-- ==============================================================================
local function ApplyMissionToggle(mSpec)
    local side = mSpec.side or ResolvePlayerSide()
    local name = mSpec.name
    local wantActive = (mSpec.active ~= false)
    local okGet, mObj = pcall(ScenEdit_GetMission, side, name)
    if not okGet or mObj == nil then
        Log(string.format("WARNING: Mission '%s' not found on side '%s' (skipping toggle).",
            tostring(name), tostring(side)), true)
        return false
    end
    local okSet = pcall(ScenEdit_SetMission, side, name, { isactive = wantActive })
    if okSet then
        Log(string.format("Mission '%s' (%s) -> isactive=%s", tostring(name), tostring(side), tostring(wantActive)),
            false)
    else
        Log(string.format("WARNING: Failed to set Mission '%s' (%s).", tostring(name), tostring(side)), true)
    end
    return okSet
end

local function ApplyMissionTransfer(mtSpec)
    if type(mtSpec) ~= "table" then return false end
    local sideName = mtSpec.side or ResolvePlayerSide()
    local fromName = mtSpec.from
    local toName   = mtSpec.to
    if not fromName or fromName == "" or not toName or toName == "" then return false end

    local okFrom, fromObj = pcall(ScenEdit_GetMission, sideName, fromName)
    local okTo, toObj     = pcall(ScenEdit_GetMission, sideName, toName)
    if not okFrom or fromObj == nil then
        Log(string.format("WARNING: Source mission '%s' not found on side '%s' (skipping transfer).",
            tostring(fromName), tostring(sideName)), true)
        return false
    end
    if not okTo or toObj == nil then
        Log(string.format("WARNING: Target mission '%s' not found on side '%s' (skipping transfer).",
            tostring(toName), tostring(sideName)), true)
        return false
    end

    if mtSpec.activateTarget ~= false then
        pcall(ScenEdit_SetMission, sideName, toName, { isactive = true })
    end

    local guids = {}
    local ulist = SafeField(fromObj, "unitlist", nil)
    if type(ulist) == "table" then
        for _, entry in ipairs(ulist) do
            if type(entry) == "string" and entry ~= "" then
                table.insert(guids, entry)
            elseif IsObject(entry) then
                local g = SafeField(entry, "guid", nil)
                if type(g) == "string" and g ~= "" then
                    table.insert(guids, g)
                end
            end
        end
    end

    local moved = 0
    for _, g in ipairs(guids) do
        local okU, u = pcall(ScenEdit_GetUnit, { guid = g })
        if okU and u ~= nil then
            local okAssign = pcall(ScenEdit_AssignUnitToMission, g, toName)
            if okAssign then
                moved = moved + 1
            else
                Log(string.format("WARNING: Failed to assign '%s' (%s) to '%s'.",
                    tostring(SafeField(u, "name", g)), tostring(sideName), tostring(toName)), true)
            end
        end
    end

    if mtSpec.deactivateSource then
        pcall(ScenEdit_SetMission, sideName, fromName, { isactive = false })
    end

    Log(string.format("Mission transfer '%s' -> '%s' (%s): moved %d unit(s).",
        tostring(fromName), tostring(toName), tostring(sideName), moved), true)
    return true
end

local function ApplyPostureChange(pSpec)
    local ok = pcall(ScenEdit_SetSidePosture, pSpec.from, pSpec.to, pSpec.posture)
    if ok then
        Log(string.format("Posture %s -> %s set to '%s'",
            tostring(pSpec.from), tostring(pSpec.to), tostring(pSpec.posture)), false)
    else
        Log(string.format("WARNING: Failed ScenEdit_SetSidePosture(%s -> %s = %s)",
            tostring(pSpec.from), tostring(pSpec.to), tostring(pSpec.posture)), true)
    end
    return ok
end

local function ApplyZoneToggle(zSpec)
    local sideName = zSpec.side or ResolvePlayerSide()
    local zoneName = zSpec.name
    local zoneType = zSpec.zoneType or 0
    local wantActive = (zSpec.active ~= false)
    local hydrated = false

    local okS, sideObj = pcall(VP_GetSide, { side = sideName })
    if okS and sideObj ~= nil then
        local stubList = (zoneType == 1) and SafeField(sideObj, "exclusionzones", nil)
            or SafeField(sideObj, "nonavzones", nil)
        if type(stubList) == "table" then
            for _, stub in ipairs(stubList) do
                if SafeField(stub, "description", "") == zoneName then
                    local okZ, fullZone = pcall(function()
                        if zoneType == 1 then
                            return sideObj:getexclusionzone(stub.guid)
                        else
                            return sideObj:getnonavzone(stub.guid)
                        end
                    end)
                    if okZ and fullZone ~= nil then
                        local okWrite = pcall(function() fullZone.isactive = wantActive end)
                        if okWrite then hydrated = true end
                    end
                end
            end
        end
    end

    if not hydrated then
        local okFallback = pcall(ScenEdit_SetZone, sideName, zoneType, {
            description = zoneName,
            isActive    = wantActive,
        })
        hydrated = okFallback
    end

    if hydrated then
        Log(string.format("Zone '%s' (%s, type=%d) -> isactive=%s",
            tostring(zoneName), tostring(sideName), zoneType, tostring(wantActive)), false)
    else
        Log(string.format("WARNING: Zone '%s' not found/updated on side '%s'.",
            tostring(zoneName), tostring(sideName)), true)
    end
    return hydrated
end

local function ApplyUnitDamage(dSpec)
    local sideName = dSpec.side or ResolvePlayerSide()
    local unitName = dSpec.unitname or dSpec.name
    if not unitName or unitName == "" then return false end

    local okU, u = pcall(ScenEdit_GetUnit, { side = sideName, name = unitName })
    if not okU or u == nil then
        Log(string.format("WARNING: Unit '%s' not found on side '%s' (skipping damage).",
            tostring(unitName), tostring(sideName)), true)
        return false
    end

    local compList = {}
    local seenGuids = {}
    local function pushComp(idOrName, lvl)
        if type(idOrName) ~= "string" or idOrName == "" or seenGuids[idOrName] then return end
        seenGuids[idOrName] = true
        table.insert(compList, { idOrName, lvl })
    end

    if type(dSpec.components) == "table" then
        for _, entry in ipairs(dSpec.components) do
            table.insert(compList, entry)
            if type(entry) == "table" and type(entry[1]) == "string" then
                seenGuids[entry[1]] = true
            end
        end
    end

    local comps = SafeField(u, "components", nil)

    if type(dSpec.engineDamage) == "string" and dSpec.engineDamage ~= "" then
        local matchedEngine = false
        if type(comps) == "table" then
            for _, c in ipairs(comps) do
                if type(c) == "table" then
                    local cType = string.lower(tostring(SafeField(c, "comp_type", "")))
                    local cGuid = SafeField(c, "comp_guid", nil)
                    if cType == "engine" and type(cGuid) == "string" and cGuid ~= "" then
                        pushComp(cGuid, dSpec.engineDamage)
                        matchedEngine = true
                    end
                end
            end
            if not matchedEngine then
                for _, c in ipairs(comps) do
                    if type(c) == "table" then
                        local cName = string.lower(tostring(SafeField(c, "comp_name", "")))
                        local cGuid = SafeField(c, "comp_guid", nil)
                        if type(cGuid) == "string" and cGuid ~= "" and (
                                string.find(cName, "turbine", 1, true)
                                or string.find(cName, "propulsion", 1, true)
                                or string.find(cName, "engine", 1, true)
                            ) then
                            pushComp(cGuid, dSpec.engineDamage)
                            matchedEngine = true
                        end
                    end
                end
            end
        end
        if not matchedEngine then
            pushComp("engine", dSpec.engineDamage)
        end
    end

    if type(dSpec.componentPatterns) == "table" and type(comps) == "table" then
        for _, patSpec in ipairs(dSpec.componentPatterns) do
            local pat = string.lower(tostring(patSpec.pattern or ""))
            local lvl = tostring(patSpec.level or "Medium")
            if pat ~= "" then
                for _, c in ipairs(comps) do
                    if type(c) == "table" then
                        local cName = string.lower(tostring(SafeField(c, "comp_name", "")))
                        local cGuid = SafeField(c, "comp_guid", nil)
                        if type(cGuid) == "string" and cGuid ~= "" and string.find(cName, pat, 1, true) then
                            pushComp(cGuid, lvl)
                        end
                    end
                end
            end
        end
    end

    -- Split hull/fire damage and component damage into two calls so CMO never
    -- silently ignores hull dp when components are passed in the same table.
    local okHull = true
    local hasHull = (dSpec.dp ~= nil) or (dSpec.fires ~= nil) or (dSpec.flood ~= nil and dSpec.flood > 0)
    if hasHull then
        local hullOpts = { guid = u.guid }
        if dSpec.dp ~= nil then hullOpts.dp = dSpec.dp end
        if dSpec.fires ~= nil then hullOpts.fires = dSpec.fires end
        if dSpec.flood ~= nil and dSpec.flood > 0 then hullOpts.flood = dSpec.flood end
        okHull = pcall(ScenEdit_SetUnitDamage, hullOpts)
    end

    local okComp = true
    if #compList > 0 then
        okComp = pcall(ScenEdit_SetUnitDamage, { guid = u.guid, components = compList })
    end

    local okAll = okHull and okComp
    if okAll then
        Log(string.format("Applied damage to '%s' (%s): dp=%s, fires=%s, flood=%s, engine=%s, components=%d",
            tostring(unitName), tostring(sideName),
            tostring(dSpec.dp), tostring(dSpec.fires), tostring(dSpec.flood),
            tostring(dSpec.engineDamage), #compList), false)
    else
        Log(string.format("WARNING: Partial/failed ScenEdit_SetUnitDamage on '%s' (%s) (hull=%s, comp=%s).",
            tostring(unitName), tostring(sideName), tostring(okHull), tostring(okComp)), true)
    end
    return okAll
end

local function ApplyDoctrineChange(docSpec)
    if type(docSpec) ~= "table" or type(docSpec.settings) ~= "table" then return false end
    local sideName = docSpec.side or ResolvePlayerSide()

    if docSpec.mission then
        local okGet, mObj = pcall(ScenEdit_GetMission, sideName, docSpec.mission)
        if not okGet or mObj == nil then
            Log(string.format("WARNING: Mission '%s' not found on side '%s' (skipping doctrine update).",
                tostring(docSpec.mission), tostring(sideName)), true)
            return false
        end
    end

    local selector = {}
    if docSpec.side then selector.side = docSpec.side end
    if docSpec.mission then selector.mission = docSpec.mission end
    if docSpec.unitname then selector.unitname = docSpec.unitname end
    if docSpec.guid then selector.guid = docSpec.guid end

    local okDoc = pcall(ScenEdit_SetDoctrine, selector, docSpec.settings)
    local targetLabel = docSpec.mission or docSpec.unitname or docSpec.guid or docSpec.side or "?"
    if okDoc then
        local kv = {}
        for k, v in pairs(docSpec.settings) do
            table.insert(kv, string.format("%s=%s", tostring(k), tostring(v)))
        end
        table.sort(kv)
        Log(string.format("Doctrine '%s' (%s) -> %s",
            tostring(targetLabel), tostring(sideName), table.concat(kv, ", ")), false)
    else
        Log(string.format("WARNING: Failed ScenEdit_SetDoctrine on '%s' (%s).",
            tostring(targetLabel), tostring(sideName)), true)
    end
    return okDoc
end

local function ApplyWraOverride(wSpec)
    if type(wSpec) ~= "table" or type(wSpec.wra) ~= "table" then return false end
    local sideName = wSpec.side or ResolvePlayerSide()

    if wSpec.mission then
        local okGet, mObj = pcall(ScenEdit_GetMission, sideName, wSpec.mission)
        if not okGet or mObj == nil then
            Log(string.format("WARNING: Mission '%s' not found on side '%s' (skipping WRA update).",
                tostring(wSpec.mission), tostring(sideName)), true)
            return false
        end
    end

    local weaponIds    = wSpec.weaponDbids or (wSpec.weapon_dbid and { wSpec.weapon_dbid } or {})
    local targetTypes  = wSpec.targetTypes or (wSpec.target_type and { wSpec.target_type } or {})
    local total, okCnt = 0, 0

    for _, wDbid in ipairs(weaponIds) do
        for _, tType in ipairs(targetTypes) do
            total = total + 1
            local sel = {
                side        = sideName,
                weapon_dbid = wDbid,
                target_type = tType,
            }
            if wSpec.mission then sel.mission = wSpec.mission end
            if wSpec.unitname then sel.unitname = wSpec.unitname end
            if wSpec.guid then sel.guid = wSpec.guid end

            local okW, resW = pcall(ScenEdit_SetDoctrineWRA, sel, wSpec.wra)
            if okW and resW ~= nil then
                okCnt = okCnt + 1
            end
        end
    end

    local targetLabel = wSpec.mission or wSpec.unitname or wSpec.guid or wSpec.side or "?"
    Log(string.format("WRA '%s' (%s): applied %d/%d rule(s)",
        tostring(targetLabel), tostring(sideName), okCnt, total), false)
    return okCnt > 0
end

local function ApplyManualSalvo(sSpec)
    if type(sSpec) ~= "table" or not sSpec.mission or sSpec.mission == "" then return false end
    local sideName = sSpec.side or ResolvePlayerSide()
    local okM, mObj = pcall(ScenEdit_GetMission, sideName, sSpec.mission)
    if not okM or mObj == nil then
        Log(string.format("WARNING: Mission '%s' not found on side '%s' (skipping manual salvo).",
            tostring(sSpec.mission), tostring(sideName)), true)
        return false
    end

    local allowed = {}
    for _, id in ipairs(sSpec.weaponDbids or (sSpec.weapon_dbid and { sSpec.weapon_dbid } or {})) do
        local num = tonumber(id)
        if num then allowed[num] = true end
    end
    if next(allowed) == nil then return false end

    local byContactGuid = {}
    local byActualUnit = {}
    local okC, rawContacts = pcall(ScenEdit_GetContacts, sideName)
    if okC and type(rawContacts) == "table" then
        for _, c in ipairs(rawContacts) do
            local cg = SafeField(c, "guid", nil)
            local au = SafeField(c, "actualunitid", nil)
            if type(cg) == "string" and cg ~= "" then
                byContactGuid[cg] = c
            end
            if type(au) == "string" and au ~= "" then
                byActualUnit[au] = c
            end
        end
    end

    local targets = {}
    local tlist = SafeField(mObj, "targetlist", nil)
    if type(tlist) == "table" then
        for _, entry in ipairs(tlist) do
            local tGuid = (type(entry) == "string") and entry or (IsObject(entry) and SafeField(entry, "guid", nil))
            if type(tGuid) == "string" and tGuid ~= "" then
                local cObj = byContactGuid[tGuid] or byActualUnit[tGuid]
                if cObj ~= nil then
                    table.insert(targets, { contactGuid = tostring(SafeField(cObj, "guid", tGuid)) })
                else
                    local okTU, tu = pcall(ScenEdit_GetUnit, { guid = tGuid })
                    if okTU and tu ~= nil then
                        local lat = tonumber(SafeField(tu, "latitude", nil))
                        local lon = tonumber(SafeField(tu, "longitude", nil))
                        if lat and lon then
                            table.insert(targets, { lat = lat, lon = lon })
                        end
                    end
                end
            end
        end
    end

    if #targets == 0 then
        Log(string.format("WARNING: Manual salvo '%s' (%s) found 0 resolvable targets.",
            tostring(sSpec.mission), tostring(sideName)), true)
        return false
    end

    local totalAllocated = 0
    local rrTargetCursor = 0
    local ulist = SafeField(mObj, "unitlist", nil)
    if type(ulist) == "table" then
        for _, entry in ipairs(ulist) do
            local uGuid = (type(entry) == "string") and entry or (IsObject(entry) and SafeField(entry, "guid", nil))
            if type(uGuid) == "string" and uGuid ~= "" then
                local okU, u = pcall(ScenEdit_GetUnit, { guid = uGuid })
                if okU and u ~= nil then
                    local buckets = {}
                    local bucketOrder = {}
                    local mounts = SafeField(u, "mounts", nil)
                    if type(mounts) == "table" then
                        for _, mnt in ipairs(mounts) do
                            local mDbid = tonumber(SafeField(mnt, "mount_dbid", SafeField(mnt, "dbid", 0))) or 0
                            local mWpns = SafeField(mnt, "mount_weapons", nil)
                            if type(mWpns) == "table" then
                                for _, w in ipairs(mWpns) do
                                    local wDbid = tonumber(SafeField(w, "wpn_dbid", 0)) or 0
                                    local qtyNow = tonumber(SafeField(w, "wpn_current", 0)) or 0
                                    if allowed[wDbid] and qtyNow > 0 then
                                        local bKey = string.format("%d:%d", mDbid, wDbid)
                                        if not buckets[bKey] then
                                            buckets[bKey] = { mDbid = mDbid, wDbid = wDbid, qty = 0 }
                                            table.insert(bucketOrder, bKey)
                                        end
                                        buckets[bKey].qty = buckets[bKey].qty + qtyNow
                                    end
                                end
                            end
                        end
                    end

                    local unitAlloc = 0
                    for _, bKey in ipairs(bucketOrder) do
                        local b = buckets[bKey]
                        local perTarget = {}
                        for tIdx = 1, #targets do perTarget[tIdx] = 0 end
                        for _ = 1, b.qty do
                            rrTargetCursor = (rrTargetCursor % #targets) + 1
                            perTarget[rrTargetCursor] = perTarget[rrTargetCursor] + 1
                        end

                        for tIdx, allocQty in ipairs(perTarget) do
                            if allocQty > 0 then
                                local tgt = targets[tIdx]
                                local okAtk = false
                                if tgt.contactGuid then
                                    local opts = { mode = "1", weapon = b.wDbid, qty = allocQty }
                                    if b.mDbid > 0 then opts.mount = b.mDbid end
                                    local okCall, resCall = pcall(ScenEdit_AttackContact, u.guid, tgt.contactGuid, opts)
                                    okAtk = okCall and (resCall ~= false)
                                elseif tgt.lat and tgt.lon then
                                    local opts = {
                                        mode      = "2",
                                        latitude  = tgt.lat,
                                        longitude = tgt.lon,
                                        weapon    = b.wDbid,
                                        qty       = allocQty,
                                    }
                                    if b.mDbid > 0 then opts.mount = b.mDbid end
                                    local okCall, resCall = pcall(ScenEdit_AttackContact, u.guid, "BOL", opts)
                                    okAtk = okCall and (resCall ~= false)
                                end
                                if okAtk then
                                    unitAlloc = unitAlloc + allocQty
                                    totalAllocated = totalAllocated + allocQty
                                end
                            end
                        end
                    end

                    Log(string.format("Manual salvo '%s': %s -> allocated %d missile(s) across %d target(s)",
                        tostring(sSpec.mission), tostring(SafeField(u, "name", uGuid)), unitAlloc, #targets), true)
                end
            end
        end
    end

    return totalAllocated > 0
end

local function ApplyDirectFire(fSpec)
    if type(fSpec) ~= "table" then return false end
    local sideName = fSpec.side or ResolvePlayerSide()

    local okU, u = false, nil
    if type(fSpec.shooterGuid) == "string" and fSpec.shooterGuid ~= "" then
        okU, u = pcall(ScenEdit_GetUnit, { guid = fSpec.shooterGuid })
    end
    if (not okU or u == nil) and type(fSpec.shooterName) == "string" and fSpec.shooterName ~= "" then
        okU, u = pcall(ScenEdit_GetUnit, { side = sideName, name = fSpec.shooterName })
    end
    if not okU or u == nil then
        Log(string.format("WARNING: Direct fire shooter '%s' (%s) not found.",
            tostring(fSpec.shooterName or fSpec.shooterGuid or "?"), tostring(sideName)), true)
        return false
    end

    local okTU, tu = false, nil
    if type(fSpec.targetGuid) == "string" and fSpec.targetGuid ~= "" then
        okTU, tu = pcall(ScenEdit_GetUnit, { guid = fSpec.targetGuid })
    end
    if (not okTU or tu == nil) and type(fSpec.targetName) == "string" and fSpec.targetName ~= "" then
        okTU, tu = pcall(ScenEdit_GetUnit, { side = fSpec.targetSide or "", name = fSpec.targetName })
    end
    if not okTU or tu == nil then
        Log(string.format("Direct fire (%s): target '%s' not found / already destroyed (skipping).",
            tostring(sideName), tostring(fSpec.targetName or fSpec.targetGuid or "?")), true)
        return false
    end

    local tActualGuid = tostring(SafeField(tu, "guid", fSpec.targetGuid or ""))
    local tLat = tonumber(SafeField(tu, "latitude", nil))
    local tLon = tonumber(SafeField(tu, "longitude", nil))

    local contactGuid = nil
    local okC, rawContacts = pcall(ScenEdit_GetContacts, sideName)
    if okC and type(rawContacts) == "table" then
        for _, c in ipairs(rawContacts) do
            local cg = SafeField(c, "guid", nil)
            local au = SafeField(c, "actualunitid", nil)
            if (au and tostring(au) == tActualGuid)
                or (cg and (tostring(cg) == tActualGuid or tostring(cg) == tostring(fSpec.targetGuid or "")))
            then
                contactGuid = tostring(cg)
                break
            end
        end
    end

    local allowed = nil
    if type(fSpec.weaponDbids) == "table" and #fSpec.weaponDbids > 0 then
        allowed = {}
        for _, id in ipairs(fSpec.weaponDbids) do
            local num = tonumber(id)
            if num then allowed[num] = true end
        end
    end

    local buckets = {}
    local bucketList = {}
    local mounts = SafeField(u, "mounts", nil)
    if type(mounts) == "table" then
        for _, mnt in ipairs(mounts) do
            local mDbid = tonumber(SafeField(mnt, "mount_dbid", SafeField(mnt, "dbid", 0))) or 0
            local mWpns = SafeField(mnt, "mount_weapons", nil)
            if type(mWpns) == "table" then
                for _, w in ipairs(mWpns) do
                    local wDbid = tonumber(SafeField(w, "wpn_dbid", 0)) or 0
                    local qtyNow = tonumber(SafeField(w, "wpn_current", 0)) or 0
                    if wDbid > 0 and qtyNow > 0 and (allowed == nil or allowed[wDbid]) then
                        local bKey = string.format("%d:%d", mDbid, wDbid)
                        if not buckets[bKey] then
                            buckets[bKey] = { mDbid = mDbid, wDbid = wDbid, qty = 0 }
                            table.insert(bucketList, buckets[bKey])
                        end
                        buckets[bKey].qty = buckets[bKey].qty + qtyNow
                    end
                end
            end
        end
    end

    table.sort(bucketList, function(a, b) return a.qty > b.qty end)

    local requestedQty = tonumber(fSpec.qty) or 24
    local remaining = requestedQty
    local totalAllocated = 0
    local modeUsed = "none"
    local lastWpnDbid = nil

    for _, b in ipairs(bucketList) do
        if remaining <= 0 then break end
        local fireQty = math.min(b.qty, remaining)
        if fireQty > 0 then
            local okAtk = false
            if contactGuid then
                local opts = { mode = "1", weapon = b.wDbid, qty = fireQty }
                if b.mDbid > 0 then opts.mount = b.mDbid end
                local okCall, resCall = pcall(ScenEdit_AttackContact, u.guid, contactGuid, opts)
                if okCall and resCall == true then
                    okAtk = true
                    modeUsed = "contact"
                    lastWpnDbid = b.wDbid
                end
            end
            if (not okAtk) and tLat and tLon then
                local opts = {
                    mode      = "2",
                    latitude  = tLat,
                    longitude = tLon,
                    weapon    = b.wDbid,
                    qty       = fireQty,
                }
                if b.mDbid > 0 then opts.mount = b.mDbid end
                local okCall, resCall = pcall(ScenEdit_AttackContact, u.guid, "BOL", opts)
                if okCall and resCall == true then
                    okAtk = true
                    modeUsed = "BOL"
                    lastWpnDbid = b.wDbid
                end
            end
            if okAtk then
                totalAllocated = totalAllocated + fireQty
                remaining = remaining - fireQty
            end
        end
    end

    Log(string.format("Direct fire (%s): '%s' -> '%s' allocated %d/%d round(s) [mode=%s, contact=%s, wpn=%s]",
        tostring(sideName),
        tostring(SafeField(u, "name", fSpec.shooterName or "?")),
        tostring(SafeField(tu, "name", fSpec.targetName or "?")),
        totalAllocated, requestedQty, modeUsed,
        contactGuid and "yes" or "no",
        tostring(lastWpnDbid or "none")), true)
    return totalAllocated > 0
end

local function CollectSideGuids(sideObj)
    local guids = {}
    local seen = {}
    local function pushGuid(g)
        if type(g) == "string" and g ~= "" and not seen[g] then
            seen[g] = true
            table.insert(guids, g)
        end
    end

    for _, domain in ipairs({ "Facility", "Ship", "Submarine", "Aircraft" }) do
        local okD, list = pcall(function() return sideObj:unitsBy(domain) end)
        if okD and type(list) == "table" then
            for _, item in ipairs(list) do
                if type(item) == "table" then pushGuid(item.guid) end
            end
        end
    end

    local rawUnits = SafeField(sideObj, "units", nil)
    if type(rawUnits) == "table" then
        for _, item in ipairs(rawUnits) do
            if type(item) == "table" then pushGuid(item.guid) end
        end
        for _, bucket in pairs(rawUnits) do
            if type(bucket) == "table" then
                if bucket.guid then
                    pushGuid(bucket.guid)
                else
                    for _, item in ipairs(bucket) do
                        if type(item) == "table" then pushGuid(item.guid) end
                    end
                end
            end
        end
    end
    return guids
end

local function TransferUnitGuid(guid, fromSide, toSide)
    local okU, u = pcall(ScenEdit_GetUnit, { guid = guid })
    if not okU or u == nil then return false end
    local curSide = tostring(SafeField(u, "side", fromSide))
    if curSide == toSide then
        return true
    end
    local ok1, res1 = pcall(ScenEdit_SetUnitSide, { side = curSide, guid = guid, newside = toSide })
    if not (ok1 and res1) then
        pcall(ScenEdit_SetUnitSide, {
            side     = curSide,
            unitname = tostring(SafeField(u, "name", guid)),
            newside  = toSide,
        })
    end
    local okCheck, uAfter = pcall(ScenEdit_GetUnit, { guid = guid })
    return (okCheck and uAfter ~= nil and tostring(SafeField(uAfter, "side", "")) == toSide)
end

local function ApplySideTransfer(tSpec)
    if type(tSpec) ~= "table" then return false end
    local fromSide = tSpec.from or tSpec.side
    local toSide   = tSpec.to or tSpec.newside or ResolvePlayerSide()
    if not fromSide or not toSide or fromSide == "" or toSide == "" then return false end

    local okF, fromObj = pcall(VP_GetSide, { side = fromSide })
    local okT, toObj   = pcall(VP_GetSide, { side = toSide })
    if not okF or fromObj == nil or not okT or toObj == nil then
        Log(string.format("WARNING: Side transfer '%s' -> '%s' skipped (missing side).",
            tostring(fromSide), tostring(toSide)), true)
        return false
    end

    -- Phase 1: Snapshot all units, groups, bases, and nested hosted/embarked children
    local initialGuids = CollectSideGuids(fromObj)
    local records      = {}
    local byGuid       = {}
    local queue        = {}

    local function enqueueChild(childGuid, parentGuid)
        if type(childGuid) ~= "string" or childGuid == "" then return end
        local existing = byGuid[childGuid]
        if existing then
            existing.isHosted = true
            if not existing.parentGuid or existing.parentGuid == "" then
                existing.parentGuid = parentGuid
            end
            return
        end
        table.insert(queue, { guid = childGuid, parentGuid = parentGuid, fromParent = true })
    end

    local function inspectChildren(u, parentGuid)
        for _, field in ipairs({ "hostedUnits", "embarkedUnits" }) do
            local container = SafeField(u, field, nil)
            if type(container) == "table" then
                for _, subKey in ipairs({ "Aircraft", "Boats", "aircraft", "boats" }) do
                    local subList = container[subKey]
                    if type(subList) == "table" then
                        for _, childGuid in ipairs(subList) do
                            enqueueChild(childGuid, parentGuid)
                        end
                    end
                end
                for _, entry in ipairs(container) do
                    if type(entry) == "string" then
                        enqueueChild(entry, parentGuid)
                    elseif type(entry) == "table" and entry.guid then
                        enqueueChild(entry.guid, parentGuid)
                    end
                end
            end
        end
    end

    for _, g in ipairs(initialGuids) do
        table.insert(queue, { guid = g })
    end

    local idx = 1
    while idx <= #queue do
        local item = queue[idx]
        idx = idx + 1
        if not byGuid[item.guid] then
            local okU, u = pcall(ScenEdit_GetUnit, { guid = item.guid })
            if okU and u ~= nil then
                local utype = tostring(SafeField(u, "type", ""))
                if utype ~= "Group" then
                    local gObj = SafeField(u, "group", nil)
                    local bObj = SafeField(u, "base", nil)
                    local hObj = SafeField(u, "hostFacility", nil)
                    local gName = (gObj ~= nil) and tostring(SafeField(gObj, "name", "")) or ""
                    local gLead = (gObj ~= nil) and (tostring(SafeField(gObj, "lead", "")) == tostring(item.guid)) or
                        false
                    local bGuid = (bObj ~= nil) and tostring(SafeField(bObj, "guid", "")) or nil
                    local rec = {
                        guid        = tostring(u.guid),
                        name        = tostring(SafeField(u, "name", item.guid)),
                        utype       = utype,
                        groupName   = gName,
                        isGroupLead = gLead,
                        isHosted    = (hObj ~= nil) or (item.fromParent == true),
                        parentGuid  = (bGuid and bGuid ~= "") and bGuid or item.parentGuid,
                    }
                    byGuid[rec.guid] = rec
                    table.insert(records, rec)
                    inspectChildren(u, rec.guid)
                end
            end
        end
    end

    -- Phase 2 & 3: Transfer host platforms first (Facility -> Ship -> Submarine), then Aircraft & others
    local counts = { Facility = 0, Ship = 0, Submarine = 0, Aircraft = 0, Other = 0 }
    local function countMoved(utype)
        if counts[utype] ~= nil then
            counts[utype] = counts[utype] + 1
        else
            counts.Other = counts.Other + 1
        end
    end

    for _, phaseType in ipairs({ "Facility", "Ship", "Submarine" }) do
        for _, rec in ipairs(records) do
            if rec.utype == phaseType then
                if TransferUnitGuid(rec.guid, fromSide, toSide) then
                    countMoved(rec.utype)
                end
            end
        end
    end

    for _, rec in ipairs(records) do
        if rec.utype ~= "Facility" and rec.utype ~= "Ship" and rec.utype ~= "Submarine" then
            if TransferUnitGuid(rec.guid, fromSide, toSide) then
                countMoved(rec.utype)
            end
        end
    end

    -- Phase 4: Re-host any dislodged embarked/hosted units & restore home bases (for airborne flights)
    local reHosted = 0
    for _, rec in ipairs(records) do
        local okU, u = pcall(ScenEdit_GetUnit, { guid = rec.guid })
        if okU and u ~= nil then
            if rec.isHosted and rec.parentGuid and rec.parentGuid ~= "" and SafeField(u, "hostFacility", nil) == nil then
                local okH = pcall(ScenEdit_HostUnitToParent, {
                    HostedUnitNameOrID   = rec.guid,
                    SelectedHostNameOrID = rec.parentGuid,
                })
                if okH then reHosted = reHosted + 1 end
            elseif (not rec.isHosted) and rec.parentGuid and rec.parentGuid ~= "" and SafeField(u, "base", nil) == nil then
                pcall(ScenEdit_SetUnit, { guid = rec.guid, base = rec.parentGuid })
            end
        end
    end

    -- Phase 5: Rebuild groups (naval Task Forces, composite bases, airborne flights)
    local groupsMap = {}
    local groupOrder = {}
    for _, rec in ipairs(records) do
        if rec.groupName ~= "" and not rec.isHosted then
            if not groupsMap[rec.groupName] then
                groupsMap[rec.groupName] = {}
                table.insert(groupOrder, rec.groupName)
            end
            table.insert(groupsMap[rec.groupName], rec)
        end
    end

    local groupsRestored = 0
    for _, gName in ipairs(groupOrder) do
        local members = groupsMap[gName]
        table.sort(members, function(a, b)
            if a.isGroupLead ~= b.isGroupLead then return a.isGroupLead end
            return a.name < b.name
        end)
        local restoredAny = false
        for _, m in ipairs(members) do
            local okG = pcall(ScenEdit_SetUnit, { guid = m.guid, group = gName })
            if okG then restoredAny = true end
        end
        if restoredAny then groupsRestored = groupsRestored + 1 end
    end

    -- Phase 6: Final sweep for any stragglers still on fromSide
    local stragglers = 0
    local okF2, fromObjAfter = pcall(VP_GetSide, { side = fromSide })
    if okF2 and fromObjAfter ~= nil then
        for _, g in ipairs(CollectSideGuids(fromObjAfter)) do
            if not byGuid[g] then
                local okU, u = pcall(ScenEdit_GetUnit, { guid = g })
                if okU and u ~= nil and tostring(SafeField(u, "type", "")) ~= "Group" then
                    if TransferUnitGuid(g, fromSide, toSide) then
                        stragglers = stragglers + 1
                    end
                end
            end
        end
    end

    Log(string.format(
        "Transferred '%s' -> '%s': Facilities=%d, Ships=%d, Subs=%d, Aircraft=%d, Other=%d | ReHosted=%d, Groups=%d, Stragglers=%d",
        fromSide, toSide, counts.Facility, counts.Ship, counts.Submarine, counts.Aircraft, counts.Other,
        reHosted, groupsRestored, stragglers), true)
    return true
end

local function ApplySpecialAction(saSpec, stage)
    if type(saSpec) ~= "table" or not saSpec.name or saSpec.name == "" then return false end
    local sideName   = saSpec.side or ResolvePlayerSide()
    local actionName = tostring(saSpec.name)
    local desc       = tostring(saSpec.description or actionName)
    local isRep      = (saSpec.repeatable ~= false)
    local scriptText = saSpec.scriptText

    if (not scriptText or scriptText == "") and saSpec.useStageMessage and stage and stage.message then
        local html        = BuildHtmlMessage(stage.message)
        local safeStageId = tostring(stage.id or ""):gsub("\\", "\\\\"):gsub('"', '\\"')
        local safeSide    = tostring(sideName):gsub("\\", "\\\\"):gsub('"', '\\"')
        scriptText        = string.format(
            'if ET and ET.PreviewMessage then\n'
            .. '    ET.PreviewMessage("%s")\n'
            .. 'else\n'
            .. '    ScenEdit_SpecialMessage("%s", [==[\n%s\n]==])\n'
            .. 'end',
            safeStageId, safeSide, html)
    end
    if not scriptText or scriptText == "" then
        Log(string.format("WARNING: Special Action '%s' (%s) has no ScriptText.", actionName, tostring(sideName)), true)
        return false
    end

    local okGet, existing = pcall(ScenEdit_GetSpecialAction, {
        side           = sideName,
        ActionNameOrID = actionName,
    })

    local okSave = false
    if okGet and existing ~= nil then
        okSave = pcall(ScenEdit_SetSpecialAction, {
            side           = sideName,
            ActionNameOrID = actionName,
            description    = desc,
            isActive       = true,
            isRepeatable   = isRep,
            ScriptText     = scriptText,
        })
    else
        local okAdd, added = pcall(ScenEdit_AddSpecialAction, {
            side           = sideName,
            ActionNameOrID = actionName,
            description    = desc,
            isActive       = true,
            isRepeatable   = isRep,
            ScriptText     = scriptText,
        })
        okSave = okAdd and (added ~= nil)
    end

    if okSave then
        Log(string.format("Special Action '%s' (%s, repeatable=%s) registered.",
            actionName, tostring(sideName), tostring(isRep)), false)
    else
        Log(string.format("WARNING: Failed to register Special Action '%s' (%s).",
            actionName, tostring(sideName)), true)
    end
    return okSave
end

local function ExecuteStage(stage, elapsedMin)
    Log(string.format("FIRING '%s' (T+%dm, elapsed=%.1fm): %s",
        tostring(stage.id), tonumber(stage.atMinutes) or 0, elapsedMin or 0, tostring(stage.label or "")), true)

    for _, dSpec in ipairs(stage.damages or {}) do
        ApplyUnitDamage(dSpec)
    end
    for _, tSpec in ipairs(stage.sideTransfers or {}) do
        ApplySideTransfer(tSpec)
    end
    for _, mSpec in ipairs(stage.missions or {}) do
        ApplyMissionToggle(mSpec)
    end
    for _, mtSpec in ipairs(stage.missionTransfers or {}) do
        ApplyMissionTransfer(mtSpec)
    end
    for _, docSpec in ipairs(stage.doctrines or {}) do
        ApplyDoctrineChange(docSpec)
    end
    for _, wSpec in ipairs(stage.wraOverrides or {}) do
        ApplyWraOverride(wSpec)
    end
    for _, sSpec in ipairs(stage.manualSalvos or {}) do
        ApplyManualSalvo(sSpec)
    end
    for _, fSpec in ipairs(stage.directFires or {}) do
        ApplyDirectFire(fSpec)
    end
    for _, pSpec in ipairs(stage.postures or {}) do
        ApplyPostureChange(pSpec)
    end
    for _, zSpec in ipairs(stage.zones or {}) do
        ApplyZoneToggle(zSpec)
    end
    if stage.message then
        local targetSide = (type(stage.message) == "table" and stage.message.side) or ResolvePlayerSide()
        local loc = (type(stage.message) == "table") and stage.message.location or nil
        if loc == nil and type(stage.message) == "table" and type(stage.message.locationUnit) == "table" then
            local lu = stage.message.locationUnit
            local okU, u = pcall(ScenEdit_GetUnit, {
                side = lu.side or targetSide,
                name = lu.name or lu.unitname,
            })
            if okU and u ~= nil then
                local lat = tonumber(SafeField(u, "latitude", nil))
                local lon = tonumber(SafeField(u, "longitude", nil))
                if lat and lon then
                    loc = { latitude = lat, longitude = lon }
                end
            end
        end
        local html = BuildHtmlMessage(stage.message)
        local okMsg = pcall(ScenEdit_SpecialMessage, targetSide, html, loc)
        if not okMsg then
            Log("WARNING: ScenEdit_SpecialMessage failed for '" .. tostring(stage.id) .. "'", true)
        end
    end
    for _, saSpec in ipairs(stage.specialActions or {}) do
        ApplySpecialAction(saSpec, stage)
    end
    if type(stage.onFire) == "function" then
        local okCb, err = pcall(stage.onFire, elapsedMin)
        if not okCb then
            Log("WARNING: onFire error (" .. tostring(stage.id) .. "): " .. tostring(err), true)
        end
    end
end

-- ==============================================================================
-- 5. PRE-SORTED STAGE CACHE & PUBLIC API (O(1) Idle Tick)
-- ==============================================================================
local ORDERED_STAGES = {}
do
    local indexed = {}
    for idx, st in ipairs(ET_CONFIG.Stages or {}) do
        table.insert(indexed, { idx = idx, stage = st })
    end
    table.sort(indexed, function(a, b)
        local ta = tonumber(a.stage.atMinutes) or 0
        local tb = tonumber(b.stage.atMinutes) or 0
        if ta ~= tb then return ta < tb end
        return a.idx < b.idx
    end)
    for i, item in ipairs(indexed) do
        ORDERED_STAGES[i] = item.stage
    end
end

local RUNTIME = {
    ready            = false,
    state            = nil,
    startEpoch       = 0,
    nextIdx          = 1,
    nextTriggerEpoch = 0,
    allDone          = false,
    lastCondCheck    = {},
}

local function RefreshNextPending()
    local fired = (RUNTIME.state and RUNTIME.state.fired) or {}
    for i = 1, #ORDERED_STAGES do
        local st = ORDERED_STAGES[i]
        if st.id and not fired[st.id] then
            RUNTIME.nextIdx = i
            RUNTIME.nextTriggerEpoch = RUNTIME.startEpoch + (tonumber(st.atMinutes) or 0) * 60
            RUNTIME.allDone = false
            return
        end
    end
    RUNTIME.nextIdx = #ORDERED_STAGES + 1
    RUNTIME.nextTriggerEpoch = 0
    RUNTIME.allDone = true
end

local function CheckConditionals(now, elapsedMin)
    local conds = ET_CONFIG.Conditionals or {}
    if #conds == 0 or not RUNTIME.state then return false end
    local fired = RUNTIME.state.fired
    local firedAny = false

    for _, cond in ipairs(conds) do
        if cond and cond.id and not fired[cond.id] and type(cond.check) == "function" then
            local prereqOk = (not cond.afterStageId) or (fired[cond.afterStageId] == true)
            if prereqOk then
                local interval = tonumber(cond.checkIntervalSec) or 0
                local lastChk = tonumber(RUNTIME.lastCondCheck[cond.id]) or 0
                if interval <= 0 or lastChk == 0 or (now - lastChk) >= interval then
                    RUNTIME.lastCondCheck[cond.id] = now
                    local okChk, triggered = pcall(cond.check, elapsedMin)
                    if okChk and triggered == true then
                        fired[cond.id] = true
                        firedAny = true
                        ExecuteStage(cond, elapsedMin)
                    elseif not okChk then
                        Log("WARNING: Conditional check error (" .. tostring(cond.id) .. "): " .. tostring(triggered), true)
                    end
                end
            end
        end
    end

    if firedAny and RUNTIME.ready then
        SaveState(RUNTIME.state)
    end
    return firedAny
end

local function FindEntryById(entryId)
    for _, st in ipairs(ORDERED_STAGES) do
        if st.id == entryId then return st end
    end
    for _, cond in ipairs(ET_CONFIG.Conditionals or {}) do
        if cond.id == entryId then return cond end
    end
    return nil
end

function M.Init()
    if not ET_CONFIG.Enabled then return end
    local state = LoadState()
    local startEpoch = ResolveStartEpoch(state)
    SaveState(state)

    RUNTIME.state         = state
    RUNTIME.startEpoch    = startEpoch
    RUNTIME.ready         = true
    RUNTIME.lastCondCheck = {}
    RefreshNextPending()

    Log(string.format("Initialized %s (%d stages, %d conditionals).",
        M.VERSION, #ORDERED_STAGES, #(ET_CONFIG.Conditionals or {})), true)
end

function M.Tick()
    if not ET_CONFIG.Enabled then return end
    if not RUNTIME.ready then M.Init() end

    local now = NowEpoch()
    local elapsedMin = math.max(0, (now - RUNTIME.startEpoch) / 60)

    CheckConditionals(now, elapsedMin)

    if RUNTIME.allDone then return end
    if now < RUNTIME.nextTriggerEpoch then return end

    local fired = RUNTIME.state.fired
    local firedAny = false

    for i = RUNTIME.nextIdx, #ORDERED_STAGES do
        local st = ORDERED_STAGES[i]
        local triggerMin = tonumber(st.atMinutes) or 0
        if elapsedMin < triggerMin then
            break
        end
        if st.id and not fired[st.id] then
            fired[st.id] = true
            firedAny = true
            ExecuteStage(st, elapsedMin)
        end
    end

    if firedAny and RUNTIME.ready then
        SaveState(RUNTIME.state)
        RefreshNextPending()
    end
end

function M.ForceStage(stageId)
    if not RUNTIME.ready then M.Init() end
    local elapsedMin = math.max(0, (NowEpoch() - RUNTIME.startEpoch) / 60)
    local st = FindEntryById(stageId)
    if st then
        RUNTIME.state.fired[st.id] = true
        ExecuteStage(st, elapsedMin)
        SaveState(RUNTIME.state)
        RefreshNextPending()
        return true
    end
    Log("ForceStage: unknown id '" .. tostring(stageId) .. "'", true)
    return false
end

function M.PreviewMessage(stageId)
    local st = FindEntryById(stageId)
    if not st then
        Log("PreviewMessage: unknown id '" .. tostring(stageId) .. "'", true)
        return false
    end
    if not st.message then
        Log("PreviewMessage: '" .. tostring(stageId) .. "' has no message.", true)
        return false
    end
    local targetSide = (type(st.message) == "table" and st.message.side) or ResolvePlayerSide()
    local html = BuildHtmlMessage(st.message)
    local okMsg = pcall(ScenEdit_SpecialMessage, targetSide, html)
    Log("PreviewMessage('" .. tostring(stageId) .. "') -> " .. tostring(okMsg) .. " (" .. tostring(#html) .. " chars)",
        true)
    return okMsg
end

function M.TransferSide(fromSide, toSide)
    return ApplySideTransfer({ from = fromSide, to = toSide or ResolvePlayerSide() })
end

function M.Reset()
    pcall(ScenEdit_SetKeyValue, ET_CONFIG.StateKey, "")
    local function removeActions(list)
        for _, entry in ipairs(list or {}) do
            for _, saSpec in ipairs(entry.specialActions or {}) do
                pcall(ScenEdit_SetSpecialAction, {
                    side           = saSpec.side or ResolvePlayerSide(),
                    ActionNameOrID = saSpec.name,
                    mode           = "remove",
                })
            end
        end
    end
    removeActions(ORDERED_STAGES)
    removeActions(ET_CONFIG.Conditionals)

    RUNTIME.ready            = false
    RUNTIME.state            = nil
    RUNTIME.startEpoch       = 0
    RUNTIME.nextIdx          = 1
    RUNTIME.nextTriggerEpoch = 0
    RUNTIME.allDone          = false
    RUNTIME.lastCondCheck    = {}
    Log("Reset event timer state (" .. ET_CONFIG.StateKey .. " cleared).", true)
end

function M.SetDevMode(enabled)
    pcall(ScenEdit_SetKeyValue, ET_CONFIG.DevModeKey, enabled and "true" or "false")
    print("[ET " .. M.VERSION .. "] DevMode = " .. tostring(enabled and true or false))
end

function M.Status()
    local state = RUNTIME.ready and RUNTIME.state or LoadState()
    local startEpoch = RUNTIME.ready and RUNTIME.startEpoch or (state.startEpoch or ResolveStartEpoch(state))
    local elapsedMin = math.max(0, (NowEpoch() - startEpoch) / 60)
    local nextInfo = "ALL_DONE"
    if RUNTIME.ready and not RUNTIME.allDone and ORDERED_STAGES[RUNTIME.nextIdx] then
        local nxt = ORDERED_STAGES[RUNTIME.nextIdx]
        nextInfo = string.format("%s @ T+%dm", tostring(nxt.id), tonumber(nxt.atMinutes) or 0)
    elseif not RUNTIME.ready then
        nextInfo = "UNINITIALIZED"
    end
    print("=================================================================")
    print(string.format("[ET %s] Enabled=%s | Elapsed=%.1f min | Stages=%d | Conds=%d | Next=%s",
        M.VERSION, tostring(ET_CONFIG.Enabled), elapsedMin, #ORDERED_STAGES, #(ET_CONFIG.Conditionals or {}), nextInfo))
    for _, st in ipairs(ORDERED_STAGES) do
        local mark = (st.id and state.fired[st.id]) and "DONE" or "WAIT"
        print(string.format("  [%s] T+%3dm | %-28s | %s",
            mark, tonumber(st.atMinutes) or 0, tostring(st.id), tostring(st.label or "")))
    end
    for _, cond in ipairs(ET_CONFIG.Conditionals or {}) do
        local mark = (cond.id and state.fired[cond.id]) and "DONE" or "ARMED"
        print(string.format("  [%s] COND   | %-28s | %s",
            mark, tostring(cond.id), tostring(cond.label or "")))
    end
    print("=================================================================")
end

ET = M

if ET_CONFIG.Enabled then
    M.Init()
end
