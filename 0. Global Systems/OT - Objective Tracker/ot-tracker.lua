-- ==============================================================================
-- FALKLANDS 2027: OBJECTIVE TRACKER (OT) v2
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
OT = OT or {}
OT.VERSION = "v1"

-- ==============================================================================
-- PORTABLE SCENARIO CONFIGURATION (Edit this block when porting to new scenes)
-- ==============================================================================
local OT_CONFIG = {
    SuperTitle            = "PERMANENT JOINT HEADQUARTERS // OPERATIONAL DIRECTIVES",
    CampaignTitle         = "OPERATION RECORPORATE — FALKLANDS 2027",
    TaskForceName         = "TASK FORCE 317",
    ShowRoyalNavyBranding = true,          -- Set false for generic/non-UK scenarios
    PlayerSide            = "UK",          -- Leave "" to auto-detect via ScenEdit_PlayerSide()
    DisplayMode           = "modeless",    -- "modeless" (ScenEdit_SpecialMessage) or "modal" (UI_CallAdvancedHTMLDialog)
    Objectives            = {
        -- Mirror entries from Falklands Systems/EGS/objectives-kvs.md here:
        -- { key = "OBJ_EXAMPLE_1", group = "Phase 1: Approach", title = "Example: Establish Sea Control", description = "Clear enemy naval threats in the approach corridor", hidden = false },
    }
}

OT.Config = OT_CONFIG

local function IsDevMode()
    local val = ScenEdit_GetKeyValue("FALKL_DEV_MODE")
    if val == "false" or val == "0" or val == "FALSE" then
        return false
    end
    return true
end

-- ==============================================================================
-- EMBEDDED PURE-LUA JSON SERIALIZER (Tyler Neylon - Public Domain)
-- Zero external dependencies; CMO sandbox safe (no rawget/rawset/rawequal).
-- ==============================================================================
local JSON = {}

function JSON.kind_of(obj)
    if type(obj) ~= 'table' then return type(obj) end
    local i = 1
    for _ in pairs(obj) do
        if obj[i] ~= nil then i = i + 1 else return 'table' end
    end
    if i == 1 then return 'table' else return 'array' end
end

function JSON.escape_str(s)
    s = tostring(s or "")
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
    if kind == 'array' then
        if as_key then error('JSON Error: Cannot encode array as key.') end
        s[#s + 1] = '['
        for i, val in ipairs(obj) do
            if i > 1 then s[#s + 1] = ',' end
            s[#s + 1] = JSON.stringify(val)
        end
        s[#s + 1] = ']'
    elseif kind == 'table' then
        if as_key then error('JSON Error: Cannot encode table as key.') end
        s[#s + 1] = '{'
        for k, v in pairs(obj) do
            if #s > 1 then s[#s + 1] = ',' end
            s[#s + 1] = JSON.stringify(tostring(k), true)
            s[#s + 1] = ':'
            s[#s + 1] = JSON.stringify(v)
        end
        s[#s + 1] = '}'
    elseif kind == 'string' then
        return '"' .. JSON.escape_str(obj) .. '"'
    elseif kind == 'number' then
        if as_key then return '"' .. tostring(obj) .. '"' end
        return tostring(obj)
    elseif kind == 'boolean' then
        return tostring(obj)
    elseif kind == 'nil' then
        return 'null'
    else
        return '"' .. JSON.escape_str(tostring(obj)) .. '"'
    end
    return table.concat(s)
end

-- ==============================================================================
-- HTML & FILE UTILITIES (AI-html-lua-reference & FALKL_DEV_MODE Gate)
-- ==============================================================================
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

local function Trim(s)
    return tostring(s or ""):match("^%s*(.-)%s*$")
end

-- Local Development Paths are STRICTLY gated behind IsDevMode().
-- When FALKL_DEV_MODE = "false", Development\ paths are omitted to test Steam Workshop parity.
local function ReadLocalFile(filename)
    if not io or not io.open then return nil end

    local isDev = IsDevMode()
    local scenFolder = _scenariofolder_ or ""
    if scenFolder ~= "" and not scenFolder:match("[\\/]$") then
        scenFolder = scenFolder .. "\\"
    end
    local scriptFolder = _scriptfolder_ or ""
    if scriptFolder ~= "" and not scriptFolder:match("[\\/]$") then
        scriptFolder = scriptFolder .. "\\"
    end

    local candidates = {}
    if scenFolder ~= "" then
        table.insert(candidates, scenFolder .. "Attachments\\OT\\" .. filename)
        table.insert(candidates, scenFolder .. "Attachments\\" .. filename)
    end
    if isDev then
        if scriptFolder ~= "" then table.insert(candidates, scriptFolder .. filename) end
        if scenFolder ~= "" then table.insert(candidates, scenFolder .. filename) end
        table.insert(candidates, "Development\\Global\\Falklands Systems\\OT\\" .. filename)
        table.insert(candidates, "Global\\Falklands Systems\\OT\\" .. filename)
        table.insert(candidates, "Falklands Systems\\OT\\" .. filename)
        table.insert(candidates, "OT\\" .. filename)
        table.insert(candidates, filename)
    end

    for _, path in ipairs(candidates) do
        local f = io.open(path, "rb")
        if f then
            local content = f:read("*all")
            f:close()
            if content and #content > 100 then
                return content
            end
        end
    end
    return nil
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
    return "LIVE KVS SNAPSHOT"
end

-- ==============================================================================
-- KVS POLLING & STATUS PARSER (Shared EGS/objectives-kvs.md Protocol)
-- ==============================================================================
local function ParseObjectiveState(obj, devMode)
    local rawVal = ScenEdit_GetKeyValue(obj.key) or ""
    local statusPart, notePart = rawVal:match("^([^|]+)|(.*)$")
    if not statusPart then
        statusPart = rawVal
        notePart = ""
    end
    statusPart = Trim(statusPart)
    notePart = Trim(notePart)

    local up = statusPart:upper()
    local status = "pending"
    local badge = "PENDING"

    if up == "ACTIVE" or up == "IN_PROGRESS" then
        status = "active"
        badge = "ACTIVE"
    elseif up == "SUCCESS" or up == "COMPLETED" or up == "COMPLETE" or up == "WIN" or up == "TRUE" or up == "1" then
        status = "completed"
        badge = "COMPLETED"
    elseif up == "FAILED" or up == "FAIL" or up == "LOST" or up == "FALSE" or up == "0" then
        status = "failed"
        badge = "FAILED"
    elseif up == "PARTIAL" then
        status = "partial"
        badge = "PARTIAL"
    elseif up == "HIDDEN" or up == "LOCKED" or (up == "" and obj.hidden == true) then
        status = "hidden"
        badge = "DEV: HIDDEN"
    elseif up ~= "" then
        status = "custom"
        badge = statusPart
    end

    if status == "hidden" and not devMode then
        return nil
    end

    return {
        key = obj.key,
        group = obj.group or "General Objectives",
        title = obj.title or obj.key,
        description = obj.description or "",
        status = status,
        badge = badge,
        note = notePart
    }
end

function OT.CollectData()
    local cfg = OT_CONFIG
    local devMode = IsDevMode()

    local playerSideName = cfg.PlayerSide
    if not playerSideName or playerSideName == "" then
        local okP, p = pcall(ScenEdit_PlayerSide)
        playerSideName = (okP and p and p ~= "") and p or "UK"
    end

    local objectives = {}
    local counts = {
        total = 0,
        active = 0,
        completed = 0,
        partial = 0,
        failed = 0,
        pending = 0,
        hidden = 0
    }

    for _, obj in ipairs(cfg.Objectives or {}) do
        if obj and obj.key then
            local entry = ParseObjectiveState(obj, devMode)
            if entry then
                table.insert(objectives, entry)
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
    end

    return {
        superTitle = cfg.SuperTitle or "OPERATIONAL DIRECTIVES",
        campaignTitle = cfg.CampaignTitle or "CAMPAIGN OBJECTIVES",
        taskForceName = cfg.TaskForceName or "",
        showRoyalNavyBranding = (cfg.ShowRoyalNavyBranding ~= false),
        playerSide = playerSideName,
        timestamp = BuildTimestampLabel(),
        devMode = devMode,
        counts = counts,
        objectives = objectives
    }
end

-- ==============================================================================
-- HTML BUILDER & DISPLAY DISPATCH
-- ==============================================================================
local function BuildHTMLPayload(data)
    local rawHtml = ReadLocalFile("ot_ui.html") or OT.HTML_TEMPLATE
    if not rawHtml or rawHtml == "" then
        return nil, "OT HTML template missing."
    end

    local jsonStr = JSON.stringify(data)
    local safeAttr = EscapeHtmlAttr(jsonStr)
    local escapedTemplate = EscapePercentsButKeep_s(rawHtml)
    local formattedHtml = string.format(escapedTemplate, safeAttr)

    if data.devMode then
        print(string.format("[OT DEV] Payload ready: %d bytes | Total: %d | Active: %d | Completed: %d | Failed: %d | Hidden: %d",
            #formattedHtml,
            tonumber(data.counts.total) or 0,
            tonumber(data.counts.active) or 0,
            tonumber(data.counts.completed) or 0,
            tonumber(data.counts.failed) or 0,
            tonumber(data.counts.hidden) or 0))
    end

    return formattedHtml, nil
end

local function DisplayHTML(title, htmlPayload, displayMode, playerSide)
    local mode = tostring(displayMode or OT_CONFIG.DisplayMode or "modeless"):lower()
    if mode == "modal" then
        UI_CallAdvancedHTMLDialog(title, htmlPayload, { "Close" })
        return true
    end

    local targetSide = playerSide or OT_CONFIG.PlayerSide or ""
    if targetSide == "" then
        local okP, p = pcall(ScenEdit_PlayerSide)
        targetSide = (okP and p and p ~= "") and p or "UK"
    end

    local ok = pcall(ScenEdit_SpecialMessage, targetSide, htmlPayload)
    if not ok then
        ok = pcall(ScenEdit_SpecialMessage, "playerside", htmlPayload)
    end
    return ok
end

function OT.Open(displayMode)
    local data = OT.CollectData()
    local htmlPayload, err = BuildHTMLPayload(data)
    if not htmlPayload then
        ScenEdit_MsgBox("OT Error: " .. tostring(err), 1)
        return false
    end
    return DisplayHTML("OT: Operational Objectives", htmlPayload, displayMode, data.playerSide)
end

function OT.PreviewMock(displayMode)
    local mockData = {
        superTitle = OT_CONFIG.SuperTitle or "OPERATIONAL DIRECTIVES",
        campaignTitle = OT_CONFIG.CampaignTitle or "CAMPAIGN OBJECTIVES",
        taskForceName = OT_CONFIG.TaskForceName or "TASK FORCE 317",
        showRoyalNavyBranding = (OT_CONFIG.ShowRoyalNavyBranding ~= false),
        playerSide = (OT_CONFIG.PlayerSide ~= "" and OT_CONFIG.PlayerSide) or "UK",
        timestamp = BuildTimestampLabel() .. " (MOCK PREVIEW)",
        devMode = true,
        counts = { total = 8, active = 2, completed = 2, partial = 1, failed = 1, pending = 1, hidden = 1 },
        objectives = {
            { key = "OBJ_ASCENSION_STAGE", group = "Phase 1: Atlantic Staging", title = "Assemble Task Force at Ascension Island", description = "Rendezvous CSG and amphibious shipping at Wideawake / Clarence Bay.", status = "completed", badge = "COMPLETED", note = "CSG & Lyme Bay staged on schedule" },
            { key = "OBJ_TANKER_TRACKS", group = "Phase 1: Atlantic Staging", title = "Maintain South Atlantic AAR Corridors", description = "Keep Voyager tanker orbits online along the transit route.", status = "active", badge = "ACTIVE", note = "2x Voyager KC.3 airborne" },
            { key = "OBJ_ESCORT_PRESERVE", group = "Phase 1: Atlantic Staging", title = "Preserve Surface Escort Screen", description = "Complete theater transit without losing major combatants.", status = "failed", badge = "FAILED", note = "HMS Daring sunk during air attack" },
            { key = "OBJ_TEZ_CLEARANCE", group = "Phase 2: Approaches & Sea Control", title = "Establish Sea & Subsurface Control", description = "Neutralize Argentine SSK patrol axes in the northern approaches.", status = "partial", badge = "PARTIAL", note = "1 of 2 Type 209 submarines confirmed sunk" },
            { key = "OBJ_SAN_CARLOS", group = "Phase 2: Approaches & Sea Control", title = "Establish San Carlos Beachhead", description = "Clear coastal batteries and land 3 Commando Brigade.", status = "active", badge = "ACTIVE", note = "" },
            { key = "OBJ_MPA_SEAD", group = "Phase 3: Island Liberation", title = "Suppress Mount Pleasant IADS", description = "Destroy long-range SAM and early-warning radar sites.", status = "pending", badge = "PENDING", note = "" },
            { key = "OBJ_STANLEY_LIB", group = "Phase 3: Island Liberation", title = "Liberate Port Stanley", description = "Secure capital sector to force garrison surrender.", status = "completed", badge = "COMPLETED", note = "Stanley garrison capitulated" },
            { key = "OBJ_HIDDEN_STRIKE", group = "Phase 3: Island Liberation", title = "Neutralize Mainland Tanker Threat", description = "Triggered dynamically if enemy KC-135R flights support Exocet raids.", status = "hidden", badge = "DEV: HIDDEN", note = "Hidden until event triggers" }
        }
    }

    local htmlPayload, err = BuildHTMLPayload(mockData)
    if not htmlPayload then
        ScenEdit_MsgBox("OT Mock Error: " .. tostring(err), 1)
        return false
    end
    return DisplayHTML("OT MOCK PREVIEW — Operational Objectives", htmlPayload, displayMode, mockData.playerSide)
end

-- ==============================================================================
-- EMBEDDED ZERO-DEPENDENCY HTML TEMPLATE (Synchronized with ot_ui.html)
-- ==============================================================================
OT.HTML_TEMPLATE = [==[<!DOCTYPE html>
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
            --cyan-glow: rgba(0, 210, 255, 0.28);
            --amber: #ffb703;
            --red: #ff3344;
            --green: #00e676;
            --rn-gold: #d4af37;
        }

        * {
            box-sizing: border-box;
            margin: 0;
            padding: 0;
        }

        body {
            font-family: 'Segoe UI', -apple-system, BlinkMacSystemFont, Tahoma, Geneva, Verdana, sans-serif;
            background-color: var(--bg-base);
            color: var(--text-primary);
            padding: 14px;
            overflow-x: hidden;
            line-height: 1.4;
        }

        .container {
            width: 100%;
            max-width: 1080px;
            margin: 0 auto;
        }

        /* Top Command Banner */
        .header-banner {
            background: linear-gradient(180deg, rgba(16, 24, 40, 0.97) 0%, rgba(10, 15, 26, 0.97) 100%);
            border: 1px solid var(--border-bright);
            border-radius: 10px;
            padding: 14px 18px;
            margin-bottom: 12px;
            box-shadow: 0 10px 30px rgba(0, 0, 0, 0.72), inset 0 1px 0 rgba(255, 255, 255, 0.08);
            position: relative;
            overflow: hidden;
        }

        .header-banner.rn-accent::before {
            content: "";
            position: absolute;
            top: 0;
            left: 0;
            right: 0;
            height: 3px;
            background: linear-gradient(90deg, #00247d 0%, #00247d 35%, #ffffff 35%, #ffffff 65%, #c8102e 65%, #c8102e 100%);
        }

        .banner-top {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 14px;
        }

        .crest-wrap {
            display: flex;
            align-items: center;
            flex-shrink: 0;
        }

        .crest-svg {
            filter: drop-shadow(0 0 8px rgba(212, 175, 55, 0.35));
        }

        .flag-svg {
            box-shadow: 0 2px 10px rgba(0, 0, 0, 0.5);
            border-radius: 4px;
        }

        .title-center {
            text-align: center;
            flex: 1;
            min-width: 0;
        }

        .super-title {
            font-size: 0.68em;
            letter-spacing: 2px;
            color: var(--rn-gold);
            font-weight: 700;
            text-transform: uppercase;
            margin-bottom: 2px;
        }

        .main-heading {
            font-size: 1.45em;
            font-weight: 800;
            letter-spacing: 2.5px;
            color: #ffffff;
            text-transform: uppercase;
            text-shadow: 0 0 14px var(--cyan-glow);
        }

        .taskforce-sub {
            font-size: 0.88em;
            font-weight: 700;
            letter-spacing: 1.3px;
            color: var(--cyan);
            text-transform: uppercase;
            margin-top: 2px;
        }

        .campaign-meta {
            font-size: 0.74em;
            color: var(--text-muted);
            letter-spacing: 1px;
            text-transform: uppercase;
            margin-top: 3px;
        }

        .right-wrap {
            display: flex;
            flex-direction: column;
            align-items: flex-end;
            gap: 6px;
            flex-shrink: 0;
        }

        .dev-badge {
            display: none;
            font-size: 0.66em;
            font-weight: 800;
            letter-spacing: 1px;
            text-transform: uppercase;
            padding: 2px 8px;
            border-radius: 4px;
            background: rgba(212, 175, 55, 0.16);
            color: var(--rn-gold);
            border: 1px solid rgba(212, 175, 55, 0.5);
        }

        .dev-badge.visible {
            display: inline-block;
        }

        /* Filter & Group Controls Toolbar */
        .toolbar {
            display: flex;
            align-items: center;
            justify-content: space-between;
            flex-wrap: wrap;
            gap: 8px;
            background: var(--bg-panel);
            border: 1px solid var(--border-subtle);
            border-radius: 8px;
            padding: 9px 12px;
            margin-bottom: 12px;
        }

        .filter-pills {
            display: flex;
            flex-wrap: wrap;
            gap: 6px;
        }

        .filter-pill {
            appearance: none;
            border: 1px solid var(--border-bright);
            background: rgba(8, 12, 22, 0.82);
            color: var(--text-muted);
            border-radius: 5px;
            padding: 5px 10px;
            font-size: 0.72em;
            font-weight: 700;
            letter-spacing: 0.8px;
            text-transform: uppercase;
            cursor: pointer;
            display: inline-flex;
            align-items: center;
            gap: 6px;
            transition: border-color 0.15s ease, color 0.15s ease, background 0.15s ease;
        }

        .filter-pill:hover {
            border-color: var(--cyan);
            color: var(--text-primary);
        }

        .filter-pill .count {
            font-family: Consolas, monospace;
            font-size: 0.95em;
            padding: 0 5px;
            border-radius: 3px;
            background: rgba(255, 255, 255, 0.08);
            color: var(--text-primary);
        }

        .filter-pill.is-selected {
            background: rgba(0, 210, 255, 0.16);
            border-color: var(--cyan);
            color: var(--cyan);
        }

        .filter-pill.f-active.is-selected {
            background: rgba(0, 210, 255, 0.16);
            border-color: var(--cyan);
            color: var(--cyan);
        }

        .filter-pill.f-completed.is-selected {
            background: rgba(0, 230, 118, 0.15);
            border-color: var(--green);
            color: var(--green);
        }

        .filter-pill.f-partial.is-selected {
            background: rgba(255, 183, 3, 0.15);
            border-color: var(--amber);
            color: var(--amber);
        }

        .filter-pill.f-failed.is-selected {
            background: rgba(255, 51, 68, 0.15);
            border-color: var(--red);
            color: var(--red);
        }

        .filter-pill.f-hidden.is-selected {
            background: rgba(212, 175, 55, 0.16);
            border-color: var(--rn-gold);
            color: var(--rn-gold);
        }

        .group-actions {
            display: flex;
            gap: 6px;
        }

        .action-btn {
            appearance: none;
            border: 1px solid var(--border-bright);
            background: rgba(8, 12, 22, 0.85);
            color: var(--text-muted);
            border-radius: 5px;
            padding: 5px 9px;
            font-size: 0.7em;
            font-weight: 700;
            letter-spacing: 0.6px;
            text-transform: uppercase;
            cursor: pointer;
        }

        .action-btn:hover {
            border-color: var(--cyan);
            color: var(--text-primary);
        }

        /* Collapsible Group Boxes */
        .groups-stack {
            display: flex;
            flex-direction: column;
            gap: 10px;
        }

        details.group-box {
            background: var(--bg-panel);
            border: 1px solid var(--border-subtle);
            border-radius: 8px;
            overflow: hidden;
        }

        details.group-box > summary {
            list-style: none;
            cursor: pointer;
            padding: 10px 14px;
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 12px;
            background: linear-gradient(90deg, rgba(18, 26, 45, 0.95) 0%, rgba(13, 19, 34, 0.95) 100%);
            user-select: none;
        }

        details.group-box > summary::-webkit-details-marker {
            display: none;
        }

        details.group-box[open] > summary {
            border-bottom: 1px solid var(--border-subtle);
        }

        .summary-left {
            display: flex;
            align-items: center;
            gap: 9px;
            min-width: 0;
        }

        .summary-chevron {
            color: var(--cyan);
            font-size: 0.8em;
            transition: transform 0.15s ease;
            display: inline-block;
        }

        details.group-box[open] .summary-chevron {
            transform: rotate(90deg);
        }

        .summary-title {
            font-size: 0.86em;
            font-weight: 800;
            letter-spacing: 1.4px;
            text-transform: uppercase;
            color: #ffffff;
        }

        .summary-meta {
            font-size: 0.72em;
            font-weight: 700;
            color: var(--text-muted);
            letter-spacing: 0.7px;
            text-transform: uppercase;
            white-space: nowrap;
        }

        .group-body {
            padding: 10px 12px;
            display: flex;
            flex-direction: column;
            gap: 7px;
        }

        /* Objective Cards */
        .obj-card {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 14px;
            background: var(--bg-card);
            border: 1px solid var(--border-subtle);
            border-left: 4px solid var(--text-dim);
            border-radius: 6px;
            padding: 9px 13px;
            transition: border-color 0.15s ease, background 0.15s ease;
        }

        .obj-card:hover {
            background: var(--bg-card-hover);
            border-color: var(--border-bright);
        }

        .obj-card.active {
            border-left-color: var(--cyan);
        }

        .obj-card.completed {
            border-left-color: var(--green);
        }

        .obj-card.partial {
            border-left-color: var(--amber);
        }

        .obj-card.failed {
            border-left-color: var(--red);
        }

        .obj-card.pending {
            border-left-color: var(--text-dim);
        }

        .obj-card.hidden {
            border-left-color: var(--rn-gold);
            border-style: dashed;
            border-left-style: solid;
            opacity: 0.85;
        }

        .obj-card.custom {
            border-left-color: var(--cyan);
        }

        .obj-main {
            flex: 1;
            min-width: 0;
        }

        .obj-title-row {
            display: flex;
            align-items: center;
            flex-wrap: wrap;
            gap: 8px;
        }

        .obj-title {
            font-size: 0.92em;
            font-weight: 700;
            color: var(--text-primary);
        }

        .dev-key-tag {
            font-family: Consolas, monospace;
            font-size: 0.68em;
            color: var(--rn-gold);
            background: rgba(212, 175, 55, 0.1);
            border: 1px solid rgba(212, 175, 55, 0.3);
            padding: 1px 6px;
            border-radius: 3px;
        }

        .obj-desc {
            font-size: 0.78em;
            color: var(--text-muted);
            margin-top: 2px;
        }

        .obj-note {
            font-size: 0.75em;
            color: var(--cyan);
            margin-top: 4px;
            font-style: italic;
        }

        .status-pill {
            font-size: 0.68em;
            font-weight: 800;
            letter-spacing: 0.9px;
            text-transform: uppercase;
            padding: 4px 10px;
            border-radius: 4px;
            border: 1px solid transparent;
            white-space: nowrap;
            flex-shrink: 0;
        }

        .status-pill.active {
            color: var(--cyan);
            background: rgba(0, 210, 255, 0.13);
            border-color: rgba(0, 210, 255, 0.45);
        }

        .status-pill.completed {
            color: var(--green);
            background: rgba(0, 230, 118, 0.13);
            border-color: rgba(0, 230, 118, 0.45);
        }

        .status-pill.partial {
            color: var(--amber);
            background: rgba(255, 183, 3, 0.14);
            border-color: rgba(255, 183, 3, 0.45);
        }

        .status-pill.failed {
            color: var(--red);
            background: rgba(255, 51, 68, 0.14);
            border-color: rgba(255, 51, 68, 0.45);
        }

        .status-pill.pending {
            color: var(--text-muted);
            background: rgba(84, 101, 126, 0.16);
            border-color: rgba(84, 101, 126, 0.4);
        }

        .status-pill.hidden {
            color: var(--rn-gold);
            background: rgba(212, 175, 55, 0.14);
            border-color: rgba(212, 175, 55, 0.45);
        }

        .status-pill.custom {
            color: var(--cyan);
            background: rgba(0, 210, 255, 0.12);
            border-color: rgba(0, 210, 255, 0.4);
        }

        .empty-state {
            background: var(--bg-panel);
            border: 1px dashed var(--border-bright);
            border-radius: 8px;
            padding: 22px 16px;
            text-align: center;
            color: var(--text-muted);
            font-size: 0.84em;
        }

        .footer-bar {
            text-align: center;
            font-size: 0.68em;
            letter-spacing: 1.4px;
            text-transform: uppercase;
            color: var(--text-dim);
            padding: 12px 0 2px;
        }

        @media (max-width: 640px) {
            body {
                padding: 10px;
            }

            .banner-top {
                flex-direction: column;
                text-align: center;
            }

            .right-wrap {
                align-items: center;
            }

            .obj-card {
                flex-direction: column;
                align-items: flex-start;
                gap: 8px;
            }
        }
    </style>
</head>

<body>
    <!-- Bridge 1 Injection Slot (Preserved by EscapePercentsButKeep_s) -->
    <input type="hidden" id="model_data" value="%s">

    <div class="container">
        <div class="header-banner rn-accent" id="banner-card">
            <div class="banner-top">
                <div class="crest-wrap" id="left-crest"></div>
                <div class="title-center">
                    <div class="super-title" id="ui-super-title">PERMANENT JOINT HEADQUARTERS // OPERATIONAL DIRECTIVES</div>
                    <div class="main-heading">OPERATIONAL OBJECTIVES</div>
                    <div class="taskforce-sub" id="ui-tf-campaign">TASK FORCE 317</div>
                    <div class="campaign-meta" id="ui-timestamp">SITUATION REPORT</div>
                </div>
                <div class="right-wrap">
                    <div id="right-flag"></div>
                    <span class="dev-badge" id="ui-dev-badge">DEV MODE</span>
                </div>
            </div>
        </div>

        <div class="toolbar">
            <div class="filter-pills" id="ui-filters"></div>
            <div class="group-actions">
                <button type="button" class="action-btn" id="btn-expand-all">Expand All</button>
                <button type="button" class="action-btn" id="btn-collapse-all">Collapse All</button>
            </div>
        </div>

        <div class="groups-stack" id="ui-groups"></div>

        <div class="footer-bar" id="ui-footer">
            OT OBJECTIVE TRACKER // LIVE KVS STATUS SNAPSHOT
        </div>
    </div>

    <script>
        function escHtml(str) {
            return String(str == null ? '' : str)
                .replace(/&/g, '&amp;')
                .replace(/</g, '&lt;')
                .replace(/>/g, '&gt;')
                .replace(/"/g, '&quot;')
                .replace(/'/g, '&#39;');
        }

        const EMBLEMS = {
            rnCrest: `<svg class="crest-svg" viewBox="0 0 44 44" width="40" height="40">
                <circle cx="22" cy="22" r="20" fill="#091122" stroke="#d4af37" stroke-width="1.6"/>
                <circle cx="22" cy="22" r="17" fill="none" stroke="rgba(212,175,55,0.4)" stroke-dasharray="2 2" stroke-width="0.8"/>
                <path d="M14 13 L17 9 L22 12 L27 9 L30 13 Z" fill="#d4af37"/>
                <circle cx="22" cy="14" r="2.2" stroke="#d4af37" stroke-width="1.6" fill="none"/>
                <path d="M22 14 L22 33 M17 18 L27 18 M15 29 C18 35 26 35 29 29" stroke="#d4af37" stroke-width="2" stroke-linecap="round" fill="none"/>
            </svg>`,
            genericCrest: `<svg class="crest-svg" viewBox="0 0 44 44" width="40" height="40">
                <circle cx="22" cy="22" r="20" fill="#091122" stroke="#00d2ff" stroke-width="1.6"/>
                <polygon points="22,6 26,16 37,16 28,23 31,34 22,27 13,34 16,23 7,16 18,16" fill="rgba(0,210,255,0.22)" stroke="#00d2ff" stroke-width="1.4"/>
            </svg>`,
            unionFlag: `<svg class="flag-svg" viewBox="0 0 60 36" width="46" height="28">
                <clipPath id="uf-clip"><rect width="60" height="36" rx="4"/></clipPath>
                <g clip-path="url(#uf-clip)">
                    <rect width="60" height="36" fill="#00247d"/>
                    <path d="M0 0 L60 36 M60 0 L0 36" stroke="#ffffff" stroke-width="6"/>
                    <path d="M0 0 L60 36 M60 0 L0 36" stroke="#c8102e" stroke-width="3"/>
                    <path d="M30 0 L30 36 M0 18 L60 18" stroke="#ffffff" stroke-width="10"/>
                    <path d="M30 0 L30 36 M0 18 L60 18" stroke="#c8102e" stroke-width="6"/>
                </g>
                <rect width="60" height="36" rx="4" fill="none" stroke="rgba(212,175,55,0.6)" stroke-width="1.2"/>
            </svg>`
        };

        const BROWSER_MOCK = {
            superTitle: 'PERMANENT JOINT HEADQUARTERS // OPERATIONAL DIRECTIVES',
            campaignTitle: 'OPERATION RECORPORATE \u2014 FALKLANDS 2027',
            taskForceName: 'TASK FORCE 317',
            showRoyalNavyBranding: true,
            playerSide: 'UK',
            timestamp: '02 JAN 2028 // 14:30Z (BROWSER PREVIEW)',
            devMode: true,
            counts: { total: 8, active: 2, completed: 2, partial: 1, failed: 1, pending: 1, hidden: 1 },
            objectives: [
                { key: 'OBJ_ASCENSION_STAGE', group: 'Phase 1: Atlantic Staging', title: 'Assemble Task Force at Ascension Island', description: 'Rendezvous CSG and amphibious shipping at Wideawake / Clarence Bay.', status: 'completed', badge: 'COMPLETED', note: 'CSG & Lyme Bay staged on schedule' },
                { key: 'OBJ_TANKER_TRACKS', group: 'Phase 1: Atlantic Staging', title: 'Maintain South Atlantic AAR Corridors', description: 'Keep Voyager tanker orbits online along the transit route.', status: 'active', badge: 'ACTIVE', note: '2x Voyager KC.3 airborne' },
                { key: 'OBJ_ESCORT_PRESERVE', group: 'Phase 1: Atlantic Staging', title: 'Preserve Surface Escort Screen', description: 'Complete theater transit without losing major combatants.', status: 'failed', badge: 'FAILED', note: 'HMS Daring sunk during air attack' },
                { key: 'OBJ_TEZ_CLEARANCE', group: 'Phase 2: Approaches & Sea Control', title: 'Establish Sea & Subsurface Control', description: 'Neutralize Argentine SSK patrol axes in the northern approaches.', status: 'partial', badge: 'PARTIAL', note: '1 of 2 Type 209 submarines confirmed sunk' },
                { key: 'OBJ_SAN_CARLOS', group: 'Phase 2: Approaches & Sea Control', title: 'Establish San Carlos Beachhead', description: 'Clear coastal batteries and land 3 Commando Brigade.', status: 'active', badge: 'ACTIVE', note: '' },
                { key: 'OBJ_MPA_SEAD', group: 'Phase 3: Island Liberation', title: 'Suppress Mount Pleasant IADS', description: 'Destroy long-range SAM and early-warning radar sites.', status: 'pending', badge: 'PENDING', note: '' },
                { key: 'OBJ_STANLEY_LIB', group: 'Phase 3: Island Liberation', title: 'Liberate Port Stanley', description: 'Secure capital sector to force garrison surrender.', status: 'completed', badge: 'COMPLETED', note: 'Stanley garrison capitulated' },
                { key: 'OBJ_HIDDEN_STRIKE', group: 'Phase 3: Island Liberation', title: 'Neutralize Mainland Tanker Threat', description: 'Triggered dynamically if enemy KC-135R flights support Exocet raids.', status: 'hidden', badge: 'DEV: HIDDEN', note: 'Hidden until event triggers' }
            ]
        };

        function loadModel() {
            const input = document.getElementById('model_data');
            const raw = input ? String(input.value || '').trim() : '';
            if (!raw || raw === '%s') {
                return BROWSER_MOCK;
            }
            try {
                return JSON.parse(raw);
            } catch (e) {
                return BROWSER_MOCK;
            }
        }

        let activeFilter = 'all';
        let modelData = loadModel();

        function renderHeader(m) {
            const isRN = (m.showRoyalNavyBranding !== false);
            const banner = document.getElementById('banner-card');
            if (!isRN) banner.classList.remove('rn-accent');

            document.getElementById('left-crest').innerHTML = isRN ? EMBLEMS.rnCrest : EMBLEMS.genericCrest;
            document.getElementById('right-flag').innerHTML = isRN ? EMBLEMS.unionFlag : '';
            document.getElementById('ui-super-title').textContent = m.superTitle || 'OPERATIONAL DIRECTIVES';

            const subParts = [m.taskForceName, m.campaignTitle].filter(Boolean);
            document.getElementById('ui-tf-campaign').textContent = subParts.join('  |  ') || 'TASK FORCE';
            document.getElementById('ui-timestamp').textContent = m.timestamp || 'LIVE SNAPSHOT';

            const devBadge = document.getElementById('ui-dev-badge');
            if (m.devMode) {
                devBadge.classList.add('visible');
            } else {
                devBadge.classList.remove('visible');
            }

            if (m.playerSide) {
                document.getElementById('ui-footer').textContent =
                    `OT OBJECTIVE TRACKER // SIDE: ${String(m.playerSide).toUpperCase()} // KVS LIVE SNAPSHOT`;
            }
        }

        function computeCounts(objs) {
            const c = { total: objs.length, active: 0, completed: 0, partial: 0, failed: 0, pending: 0, hidden: 0 };
            objs.forEach(o => {
                const st = (o.status || 'pending').toLowerCase();
                if (st === 'active' || st === 'custom') c.active++;
                else if (st === 'completed') c.completed++;
                else if (st === 'partial') c.partial++;
                else if (st === 'failed') c.failed++;
                else if (st === 'hidden') c.hidden++;
                else c.pending++;
            });
            return c;
        }

        function renderFilters(m) {
            const objs = Array.isArray(m.objectives) ? m.objectives : [];
            const c = m.counts || computeCounts(objs);

            const defs = [
                { id: 'all', label: 'All', count: c.total, cls: '' },
                { id: 'active', label: 'Active', count: c.active, cls: 'f-active' },
                { id: 'completed', label: 'Completed', count: c.completed, cls: 'f-completed' },
                { id: 'partial', label: 'Partial', count: c.partial, cls: 'f-partial' },
                { id: 'failed', label: 'Failed', count: c.failed, cls: 'f-failed' },
                { id: 'pending', label: 'Pending', count: c.pending, cls: '' }
            ];

            if (m.devMode && c.hidden > 0) {
                defs.push({ id: 'hidden', label: 'Dev: Hidden', count: c.hidden, cls: 'f-hidden' });
            }

            const container = document.getElementById('ui-filters');
            container.innerHTML = defs.map(d => {
                const sel = activeFilter === d.id ? 'is-selected' : '';
                return `<button type="button" class="filter-pill ${d.cls} ${sel}" data-filter="${d.id}">${escHtml(d.label)} <span class="count">${d.count}</span></button>`;
            }).join('');

            container.querySelectorAll('.filter-pill').forEach(btn => {
                btn.addEventListener('click', () => {
                    activeFilter = btn.getAttribute('data-filter') || 'all';
                    renderFilters(modelData);
                    renderGroups(modelData);
                });
            });
        }

        function matchesFilter(obj, filterId) {
            if (filterId === 'all') return true;
            const st = (obj.status || 'pending').toLowerCase();
            if (filterId === 'active') return (st === 'active' || st === 'custom');
            return st === filterId;
        }

        function renderGroups(m) {
            const objs = Array.isArray(m.objectives) ? m.objectives : [];
            const root = document.getElementById('ui-groups');

            if (objs.length === 0) {
                root.innerHTML = `<div class="empty-state">No objectives configured in <strong>OT_CONFIG.Objectives</strong>. Add objective entries matching <strong>EGS/objectives-kvs.md</strong>.</div>`;
                return;
            }

            const filtered = objs.filter(o => matchesFilter(o, activeFilter));
            if (filtered.length === 0) {
                root.innerHTML = `<div class="empty-state">No objectives match filter: <strong>${escHtml(activeFilter.toUpperCase())}</strong>.</div>`;
                return;
            }

            const groupOrder = [];
            const groupMap = {};
            filtered.forEach(o => {
                const gName = (o.group && String(o.group).trim() !== '') ? String(o.group).trim() : 'General Objectives';
                if (!groupMap[gName]) {
                    groupMap[gName] = [];
                    groupOrder.push(gName);
                }
                groupMap[gName].push(o);
            });

            root.innerHTML = groupOrder.map(gName => {
                const items = groupMap[gName];
                const actCount = items.filter(x => x.status === 'active' || x.status === 'custom').length;
                const doneCount = items.filter(x => x.status === 'completed').length;
                const metaParts = [];
                if (actCount > 0) metaParts.push(`${actCount} ACTIVE`);
                metaParts.push(`${doneCount}/${items.length} COMPLETED`);

                const cardsHtml = items.map(o => {
                    const st = (o.status || 'pending').toLowerCase();
                    const keyHtml = m.devMode ? `<span class="dev-key-tag">${escHtml(o.key || '')}</span>` : '';
                    const descHtml = o.description ? `<div class="obj-desc">${escHtml(o.description)}</div>` : '';
                    const noteHtml = o.note ? `<div class="obj-note">Note: ${escHtml(o.note)}</div>` : '';
                    return `
                        <div class="obj-card ${escHtml(st)}">
                            <div class="obj-main">
                                <div class="obj-title-row">
                                    <span class="obj-title">${escHtml(o.title || o.key || 'Objective')}</span>
                                    ${keyHtml}
                                </div>
                                ${descHtml}
                                ${noteHtml}
                            </div>
                            <span class="status-pill ${escHtml(st)}">${escHtml(o.badge || 'PENDING')}</span>
                        </div>
                    `;
                }).join('');

                return `
                    <details class="group-box" open>
                        <summary>
                            <div class="summary-left">
                                <span class="summary-chevron">&#9658;</span>
                                <span class="summary-title">${escHtml(gName)}</span>
                            </div>
                            <span class="summary-meta">${escHtml(metaParts.join(' \u2022 '))}</span>
                        </summary>
                        <div class="group-body">${cardsHtml}</div>
                    </details>
                `;
            }).join('');
        }

        document.getElementById('btn-expand-all').addEventListener('click', () => {
            document.querySelectorAll('details.group-box').forEach(d => { d.open = true; });
        });

        document.getElementById('btn-collapse-all').addEventListener('click', () => {
            document.querySelectorAll('details.group-box').forEach(d => { d.open = false; });
        });

        renderHeader(modelData);
        renderFilters(modelData);
        renderGroups(modelData);
    </script>
</body>

</html>]==]

-- ==============================================================================
-- AUTO-EXECUTION GUARD (Allows loading via Special Action with OT_NO_AUTORUN)
-- ==============================================================================
if not _G["OT_NO_AUTORUN"] then
    OT.Open()
end

return OT
