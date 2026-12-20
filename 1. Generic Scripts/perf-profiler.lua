-- ==============================================================================
-- CMO PERFORMANCE PROFILER & SUBSYSTEM BENCHMARK HARNESS v1
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Target Environment : Command: Modern Operations (CMO) Build v1.06+ (Commercial & Pro)
-- Design Philosophy  : 100% Portable, Read-Only/Non-Invasive, Sandbox-Safe.
--                      Zero edits needed to existing subsystem scripts!
--
-- PURPOSE:
--   CMO's Lua API does not expose internal Pulse Time (ms) directly, nor can
--   commercial CMO auto-run back-to-back sessions unattended. Instead, this script
--   automates BOTH halves of performance measurement in LuaHistory logs:
--     1. Direct Lua CPU Cost (ms/call, max ms, total ms) via idempotent timing
--        wrappers around each active subsystem's Tick/Run functions (os.clock).
--     2. Indirect Simulation Load (Real-World Wall Seconds per 10 In-Game Min
--        + Sim-to-Real Ratio + Unit Counts) via an automatic RegularTime
--        heartbeat triggered in CMO and logged using os.time() / os.date().
--
-- WORKS IN ANY SCENARIO:
--   * Zero-subsystem vanilla scenarios  -> PERF.Start("NONE", 60) logs pure baseline speed
--   * Known CMO-DEV frameworks          -> auto-detects MAD, OMG, NSAP, ESC, DWE, CTFS, GCE, REE, OT, EGS
--   * Unknown / third-party Lua events  -> auto-buckets unrecognized repeatable Lua events under "OTHER_LUA"
--
-- QUICK-START WORKFLOW (CMO Lua Console — Editor or Player Mode):
--   1. Paste/run this script once after scenario load -> prints PERF.Scan() inventory.
--   2. To benchmark one configuration (reload clean .scen before each run!):
--        PERF.Start("NONE", 60)       -- Vanilla baseline (all subsystem & OTHER_LUA events OFF) for 60 sim-min
--        PERF.Start("MAD", 60)        -- Only MAD enabled for 60 sim-min
--        PERF.Start("OMG", 60)        -- Only OMG enabled for 60 sim-min
--        PERF.Start("NSAP", 60)       -- Only NSAP enabled for 60 sim-min
--        PERF.Start("ESC", 60)        -- Only ESC enabled for 60 sim-min
--        PERF.Start("DWE", 60)        -- Only DWE enabled for 60 sim-min
--        PERF.Start("OTHER_LUA", 60)  -- Only unrecognized Lua events enabled
--        PERF.Start({"MAD", "OMG"}, 60) -- Custom combination
--        PERF.Start("ALL", 60)        -- All systems enabled
--      Optional 3rd arg: PERF.Start("MAD", 60, true) auto-ends the scenario at T+60m.
--   3. Press Play (e.g. max Flame / 15x-max compression). Every 5 sim-min, a line
--      is printed automatically to Logs\LuaHistory_YYYY-MM-DD.txt.
--   4. At target duration (or anytime via PERF.Report()), a full summary prints.
--   5. Call PERF.Cleanup() to remove the temporary heartbeat & restore event states.
-- ==============================================================================

PERF = PERF or {}
PERF.VERSION = "v1"

-- ==============================================================================
-- 1. PORTABLE CONFIGURATION (Edit or extend per scenario)
-- ==============================================================================
local PERF_CONFIG = {
    -- RegularTime Interval enum from CMO__Constants.EventTimeInterval:
    --   3 = 30s | 4 = 1m | 5 = 5m (recommended) | 6 = 15m | 7 = 30m | 8 = 1h
    HeartbeatIntervalCode = 5,
    HeartbeatEventName    = "EVT_PERF_HEARTBEAT",
    HeartbeatTriggerName  = "TRG_PERF_HEARTBEAT",
    HeartbeatActionName   = "ACT_PERF_HEARTBEAT",

    DefaultDurationMin    = 60,    -- Sim-minutes before auto-printing final summary (0 = unlimited)
    DefaultAutoEnd        = false, -- true = call ScenEdit_EndScenario() when DurationMin is reached
    CountUnitsEachSample  = true,  -- Count Facility/Ship/Submarine/Aircraft/Weapon per heartbeat
    MaxCpuCallFloorSec    = 0,     -- Set >0 (e.g. 0.005) to print immediate warning if any Lua tick spikes above threshold

    -- Lifecycle / utility events that MUST NEVER be disabled by PERF.Start()
    -- (Scenario Load, Scenario End, DevMode, ReleaseMode, and our own Heartbeat)
    IgnoreEventPatterns   = {
        "evt_perf_",
        "devmode",
        "releasemode",
        "scenario.*load",
        "scenario.*end",
        "scen%-end",
        "end%-message",
    },

    -- Known / Custom Subsystems:
    --   id             : Unique short key used in PERF.Start("<id>")
    --   globalName     : Global Lua table name in _G (optional nil if pure event script)
    --   hooks          : Function names inside _G[globalName] to wrap with CPU timing
    --   eventPatterns  : Case-insensitive Lua patterns matched against Event Description
    --   scriptPatterns : Case-insensitive Lua patterns matched against Action ScriptText
    --
    -- To add a custom subsystem in another scenario, append an entry or call:
    --   PERF.Register("MYMOD", "MYMOD", {"Tick"}, {"mymod"}, {"mymod%.tick"})
    Subsystems = {
        { id = "MAD",  globalName = "MAD",  hooks = { "Tick" },                   eventPatterns = { "mad" },          scriptPatterns = { "mad%.tick", "mad%." } },
        { id = "OMG",  globalName = "OMG",  hooks = { "Tick" },                   eventPatterns = { "omg" },          scriptPatterns = { "omg%.tick", "omg%." } },
        { id = "NSAP", globalName = "NSAP", hooks = { "Run", "Tick", "Update" },  eventPatterns = { "nsap" },         scriptPatterns = { "nsap%." } },
        { id = "ESC",  globalName = "ESC",  hooks = { "Tick" },                   eventPatterns = { "esc", "escal" }, scriptPatterns = { "esc%.tick", "esc%." } },
        { id = "DWE",  globalName = "DWE",  hooks = { "Run", "Tick" },            eventPatterns = { "dwe", "weather" }, scriptPatterns = { "dwe%." } },
        { id = "CTFS", globalName = "CTFS", hooks = { "Tick", "Run" },            eventPatterns = { "ctfs" },         scriptPatterns = { "ctfs%." } },
        { id = "GCE",  globalName = "GCE",  hooks = { "Tick", "Run" },            eventPatterns = { "gce" },          scriptPatterns = { "gce%." } },
        { id = "REE",  globalName = "REE",  hooks = { "Tick", "Run" },            eventPatterns = { "ree" },          scriptPatterns = { "ree%." } },
        { id = "OT",   globalName = "OT",   hooks = { "Tick", "Run", "Check" },   eventPatterns = { "^ot[_%s]", "objective" }, scriptPatterns = { "ot%." } },
        { id = "EGS",  globalName = "EGS",  hooks = { "Tick", "Run" },            eventPatterns = { "egs" },          scriptPatterns = { "egs%." } },
    },
}

-- ==============================================================================
-- 2. SANDBOX-SAFE HELPERS (Lua 5.4, Zero rawget/load, Userdata-Safe, 1-arg print)
-- ==============================================================================
PERF._state    = PERF._state    or {}
PERF._origFns  = PERF._origFns  or {} -- Keyed by "<subId>.<fnName>" -> original function
PERF._wrapped  = PERF._wrapped  or {} -- Weak-free map of wrapper function -> true

local function Log(msg)
    print("[PERF " .. PERF.VERSION .. "] " .. tostring(msg))
end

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

local function SimNow()
    local ok, t = pcall(ScenEdit_CurrentTime)
    if ok and type(t) == "number" then return t end
    return 0
end

local function WallNow()
    if type(os) == "table" and type(os.time) == "function" then
        local ok, t = pcall(os.time)
        if ok and type(t) == "number" then return t end
    end
    return nil
end

local function WallClockStr()
    if type(os) == "table" and type(os.date) == "function" then
        local ok, s = pcall(os.date, "%H:%M:%S")
        if ok and type(s) == "string" then return s end
    end
    return "--:--:--"
end

local function CpuNow()
    if type(os) == "table" and type(os.clock) == "function" then
        local ok, c = pcall(os.clock)
        if ok and type(c) == "number" then return c end
    end
    return nil
end

local function MatchesAnyPattern(str, patterns)
    if type(str) ~= "string" or str == "" then return false end
    local lower = str:lower()
    for _, pat in ipairs(patterns or {}) do
        if string.find(lower, pat) then
            return true
        end
    end
    return false
end

local function ExtractTriggerType(trigEntry)
    if not IsObject(trigEntry) then return "" end
    local t = SafeField(trigEntry, "Type", nil)
    if type(t) == "string" and t ~= "" then return t end
    if type(trigEntry) == "table" then
        for k, v in pairs(trigEntry) do
            if type(k) == "string" and k ~= "xml" and k ~= "mode" and IsObject(v) then
                return k
            end
        end
    end
    return ""
end

local function ExtractActionInfo(actEntry)
    if not IsObject(actEntry) then return "", "", "" end
    local aType = SafeField(actEntry, "Type", nil)
    if type(aType) == "string" and aType ~= "" then
        return aType, tostring(SafeField(actEntry, "Description", "")), tostring(SafeField(actEntry, "ScriptText", ""))
    end
    if type(actEntry) == "table" then
        for k, v in pairs(actEntry) do
            if type(k) == "string" and k ~= "xml" and k ~= "mode" and IsObject(v) then
                return k, tostring(SafeField(v, "Description", "")), tostring(SafeField(v, "ScriptText", ""))
            end
        end
    end
    return "", "", ""
end

local function IsLifecycleOnlyEvent(triggers)
    if not IsObject(triggers) then return false end
    local count, lifecycle = 0, 0
    for _, tr in ipairs(triggers) do
        count = count + 1
        local tType = ExtractTriggerType(tr):lower()
        if tType == "scenloaded" or tType == "scenended" then
            lifecycle = lifecycle + 1
        end
    end
    return count > 0 and count == lifecycle
end

local function GetScenarioMeta()
    local ok, scen = pcall(VP_GetScenario)
    if not ok or scen == nil then return "Unknown", 0 end
    local title = tostring(SafeField(scen, "Title", "Scenario"))
    local startNum = tonumber(SafeField(scen, "StartTimeNum", 0)) or 0
    return title, startNum
end

local function CollectUnitCounts()
    local totals = { total = 0, Aircraft = 0, Ship = 0, Submarine = 0, Facility = 0, Weapon = 0 }
    local okSides, sides = pcall(VP_GetSides)
    if not okSides or type(sides) ~= "table" then return totals end
    for _, sObj in ipairs(sides) do
        if IsObject(sObj) and sObj.unitsBy then
            for _, dom in ipairs({ "Aircraft", "Ship", "Submarine", "Facility", "Weapon" }) do
                local okD, list = pcall(function() return sObj:unitsBy(dom, nil, nil) end)
                local n = (okD and type(list) == "table") and #list or 0
                totals[dom] = totals[dom] + n
                totals.total = totals.total + n
            end
        end
    end
    return totals
end

-- ==============================================================================
-- 3. DISCOVERY & CLASSIFICATION (PERF.Register, PERF.Scan)
-- ==============================================================================
function PERF.Register(id, globalName, hooks, eventPatterns, scriptPatterns)
    if type(id) ~= "string" or id == "" then
        Log("PERF.Register: invalid id.")
        return false
    end
    for _, sub in ipairs(PERF_CONFIG.Subsystems) do
        if sub.id == id then
            sub.globalName     = globalName
            sub.hooks          = hooks or sub.hooks or {}
            sub.eventPatterns  = eventPatterns or sub.eventPatterns or {}
            sub.scriptPatterns = scriptPatterns or sub.scriptPatterns or {}
            PERF.Scan(true)
            return true
        end
    end
    table.insert(PERF_CONFIG.Subsystems, {
        id             = id,
        globalName     = globalName,
        hooks          = hooks or { "Tick", "Run" },
        eventPatterns  = eventPatterns or { id:lower() },
        scriptPatterns = scriptPatterns or { id:lower() .. "%." },
    })
    PERF.Scan(true)
    return true
end

local function ClassifyEvent(desc, triggers, actions)
    if MatchesAnyPattern(desc, PERF_CONFIG.IgnoreEventPatterns) then
        return nil, "IGNORED_PATTERN"
    end
    if IsLifecycleOnlyEvent(triggers) then
        return nil, "LIFECYCLE_ONLY"
    end

    local hasLuaAction = false
    local combinedScripts = {}
    if IsObject(actions) then
        for _, act in ipairs(actions) do
            local aType, aDesc, aScript = ExtractActionInfo(act)
            if aType:lower() == "luascript" or aScript ~= "" then
                hasLuaAction = true
            end
            if aDesc ~= "" then table.insert(combinedScripts, aDesc) end
            if aScript ~= "" then table.insert(combinedScripts, aScript) end
        end
    end
    local scriptBlob = table.concat(combinedScripts, "\n")

    for _, sub in ipairs(PERF_CONFIG.Subsystems) do
        if MatchesAnyPattern(desc, sub.eventPatterns) or MatchesAnyPattern(scriptBlob, sub.scriptPatterns) then
            return sub.id, "SUBSYSTEM"
        end
    end

    if hasLuaAction then
        return "OTHER_LUA", "UNKNOWN_LUA"
    end
    return nil, "NON_LUA"
end

function PERF.Scan(quiet)
    local st = PERF._state
    st.origActive = st.origActive or {} -- Preserve original isActive across re-scans
    st.eventsBySub = {}
    st.allManagedEvents = {}
    st.globalsFound = {}

    for _, sub in ipairs(PERF_CONFIG.Subsystems) do
        st.eventsBySub[sub.id] = {}
        local gTbl = sub.globalName and _G[sub.globalName] or nil
        if type(gTbl) == "table" then
            st.globalsFound[sub.id] = gTbl
        end
    end
    st.eventsBySub["OTHER_LUA"] = {}

    local okEv, rawEvents = pcall(ScenEdit_GetEvents, 0)
    local skippedLifecycle, skippedNonLua = 0, 0
    if okEv and type(rawEvents) == "table" then
        for _, ev in ipairs(rawEvents) do
            local details = SafeField(ev, "details", nil) or ev
            local desc = tostring(SafeField(details, "description", SafeField(details, "name", "")))
            local guid = tostring(SafeField(ev, "guid", SafeField(details, "guid", "")))
            local isActive = SafeField(ev, "isActive", SafeField(details, "isActive", false)) == true
            local triggers = SafeField(ev, "triggers", SafeField(details, "triggers", nil))
            local actions  = SafeField(ev, "actions",  SafeField(details, "actions",  nil))

            local cat, reason = ClassifyEvent(desc, triggers, actions)
            if cat then
                local sel = (guid ~= "") and guid or desc
                if st.origActive[sel] == nil then
                    st.origActive[sel] = isActive
                end
                local rec = {
                    sel        = sel,
                    guid       = guid,
                    desc       = desc,
                    category   = cat,
                    origActive = st.origActive[sel],
                    curActive  = isActive,
                }
                table.insert(st.eventsBySub[cat], rec)
                table.insert(st.allManagedEvents, rec)
            elseif reason == "LIFECYCLE_ONLY" then
                skippedLifecycle = skippedLifecycle + 1
            elseif reason == "NON_LUA" then
                skippedNonLua = skippedNonLua + 1
            end
        end
    end

    if not quiet then
        Log("==================== SCENARIO DISCOVERY ====================")
        local detectedCount = 0
        for _, sub in ipairs(PERF_CONFIG.Subsystems) do
            local gTbl = st.globalsFound[sub.id]
            local evList = st.eventsBySub[sub.id] or {}
            if gTbl ~= nil or #evList > 0 then
                detectedCount = detectedCount + 1
                local evNames = {}
                for _, er in ipairs(evList) do
                    table.insert(evNames, string.format("%s (%s)", er.desc, er.curActive and "ON" or "OFF"))
                end
                local ver = gTbl and tostring(SafeField(gTbl, "VERSION", "?")) or "none"
                Log(string.format("  %-6s | Global=%-5s | Events=%d [%s]",
                    sub.id, (gTbl and ver or "none"), #evList, (#evNames > 0 and table.concat(evNames, ", ") or "-")))
            end
        end
        local otherList = st.eventsBySub["OTHER_LUA"] or {}
        if #otherList > 0 then
            detectedCount = detectedCount + 1
            local oNames = {}
            for _, er in ipairs(otherList) do
                table.insert(oNames, string.format("%s (%s)", er.desc, er.curActive and "ON" or "OFF"))
            end
            Log(string.format("  %-6s | Events=%d [%s]", "OTHER_LUA", #otherList, table.concat(oNames, ", ")))
        end
        if detectedCount == 0 then
            Log("  No scripting subsystems detected (pure scenario mode). Use PERF.Start(\"NONE\", 60) for baseline timing.")
        end
        Log(string.format("  Clock Support -> os.time=%s | os.clock=%s | Skipped: Lifecycle=%d, Non-Lua=%d",
            tostring(WallNow() ~= nil), tostring(CpuNow() ~= nil), skippedLifecycle, skippedNonLua))
        Log("============================================================")
    end
    return st
end

-- ==============================================================================
-- 4. CPU FUNCTION HOOK TIMING (Idempotent)
-- ==============================================================================
local function ResetHookStats()
    local st = PERF._state
    st.fnStats = {}
    st.fnOrder = {}
end

local function RecordFnCall(statKey, elapsedMs)
    local st = PERF._state
    st.fnStats = st.fnStats or {}
    st.fnOrder = st.fnOrder or {}
    local rec = st.fnStats[statKey]
    if not rec then
        rec = { calls = 0, totalMs = 0, maxMs = 0, minMs = nil, lastCalls = 0, lastTotalMs = 0 }
        st.fnStats[statKey] = rec
        table.insert(st.fnOrder, statKey)
    end
    rec.calls = rec.calls + 1
    if elapsedMs then
        rec.totalMs = rec.totalMs + elapsedMs
        if elapsedMs > rec.maxMs then rec.maxMs = elapsedMs end
        if rec.minMs == nil or elapsedMs < rec.minMs then rec.minMs = elapsedMs end
        local threshMs = (PERF_CONFIG.MaxCpuCallFloorSec or 0) * 1000.0
        if threshMs > 0 and elapsedMs >= threshMs then
            Log(string.format("SPIKE: %s took %.2f ms", statKey, elapsedMs))
        end
    end
end

function PERF.InstallHooks()
    local st = PERF._state
    if not st.globalsFound then PERF.Scan(true) end
    local wrappedCount = 0

    for _, sub in ipairs(PERF_CONFIG.Subsystems) do
        local gTbl = st.globalsFound[sub.id]
        if type(gTbl) == "table" then
            for _, fnName in ipairs(sub.hooks or {}) do
                local curFn = gTbl[fnName]
                if type(curFn) == "function" then
                    local statKey = sub.id .. "." .. fnName
                    if not PERF._wrapped[curFn] then
                        PERF._origFns[statKey] = curFn
                        local origFn = curFn
                        local wrapper = function(...)
                            local t0 = CpuNow()
                            local r1, r2, r3, r4 = origFn(...)
                            local t1 = CpuNow()
                            local ms = (t0 and t1) and ((t1 - t0) * 1000.0) or nil
                            RecordFnCall(statKey, ms)
                            return r1, r2, r3, r4
                        end
                        PERF._wrapped[wrapper] = true
                        gTbl[fnName] = wrapper
                    end
                    wrappedCount = wrappedCount + 1
                end
            end
        end
    end
    return wrappedCount
end

function PERF.UninstallHooks()
    local st = PERF._state
    for _, sub in ipairs(PERF_CONFIG.Subsystems) do
        local gTbl = (st.globalsFound and st.globalsFound[sub.id]) or (sub.globalName and _G[sub.globalName])
        if type(gTbl) == "table" then
            for _, fnName in ipairs(sub.hooks or {}) do
                local statKey = sub.id .. "." .. fnName
                local orig = PERF._origFns[statKey]
                if type(orig) == "function" and PERF._wrapped[gTbl[fnName]] then
                    gTbl[fnName] = orig
                end
            end
        end
    end
end

-- ==============================================================================
-- 5. HEARTBEAT EVENT MANAGEMENT & EVENT TOGGLING
-- ==============================================================================
local function RemoveHeartbeatArtifacts()
    local evN  = PERF_CONFIG.HeartbeatEventName
    local trN  = PERF_CONFIG.HeartbeatTriggerName
    local actN = PERF_CONFIG.HeartbeatActionName
    pcall(ScenEdit_SetEventTrigger, evN, { mode = "remove", description = trN })
    pcall(ScenEdit_SetEventAction,  evN, { mode = "remove", description = actN })
    pcall(ScenEdit_SetEvent,        evN, { mode = "remove" })
    pcall(ScenEdit_SetTrigger,      { mode = "remove", Description = trN })
    pcall(ScenEdit_SetAction,       { mode = "remove", Description = actN })
end

local function InstallHeartbeatEvent()
    RemoveHeartbeatArtifacts()
    local evN  = PERF_CONFIG.HeartbeatEventName
    local trN  = PERF_CONFIG.HeartbeatTriggerName
    local actN = PERF_CONFIG.HeartbeatActionName

    local okT = pcall(ScenEdit_SetTrigger, {
        mode        = "add",
        Description = trN,
        Type        = "RegularTime",
        Interval    = PERF_CONFIG.HeartbeatIntervalCode or 5,
    })
    local okA = pcall(ScenEdit_SetAction, {
        mode        = "add",
        Description = actN,
        Type        = "LuaScript",
        ScriptText  = "if PERF and PERF.Sample then PERF.Sample() end",
    })
    local okE = pcall(ScenEdit_SetEvent, evN, {
        mode         = "add",
        Description  = evN,
        isRepeatable = true,
        isActive     = true,
        isShown      = false,
    })
    local okLT = pcall(ScenEdit_SetEventTrigger, evN, { mode = "add", description = trN })
    local okLA = pcall(ScenEdit_SetEventAction,  evN, { mode = "add", description = actN })
    return okT and okA and okE and okLT and okLA
end

local function ApplyModeToEvents(modeSpec)
    local st = PERF._state
    local wantSet = {}
    local modeLabel

    if modeSpec == nil or (type(modeSpec) == "string" and modeSpec:upper() == "ALL") then
        modeLabel = "ALL"
        for _, sub in ipairs(PERF_CONFIG.Subsystems) do wantSet[sub.id] = true end
        wantSet["OTHER_LUA"] = true
    elseif type(modeSpec) == "string" and (modeSpec:upper() == "NONE" or modeSpec:upper() == "BASELINE") then
        modeLabel = "NONE (BASELINE)"
    elseif type(modeSpec) == "string" then
        local key = modeSpec:upper()
        wantSet[key] = true
        modeLabel = key .. "_ONLY"
    elseif type(modeSpec) == "table" then
        local names = {}
        for _, item in ipairs(modeSpec) do
            local key = tostring(item):upper()
            wantSet[key] = true
            table.insert(names, key)
        end
        modeLabel = (#names > 0) and table.concat(names, "+") or "NONE (BASELINE)"
    else
        modeLabel = "ALL"
    end

    local enabledList, disabledList = {}, {}
    for _, rec in ipairs(st.allManagedEvents or {}) do
        local want = (wantSet[rec.category] == true)
        local ok = pcall(ScenEdit_SetEvent, rec.sel, { isActive = want })
        if ok then
            rec.curActive = want
            if want then table.insert(enabledList, rec.desc)
            else table.insert(disabledList, rec.desc) end
        end
    end

    return modeLabel, enabledList, disabledList
end

function PERF.ToggleEvent(namePattern, activeBool)
    local pat = tostring(namePattern or ""):lower()
    if pat == "" then return 0 end
    if not PERF._state.allManagedEvents then PERF.Scan(true) end
    local touched = 0
    for _, rec in ipairs(PERF._state.allManagedEvents or {}) do
        if rec.desc:lower():find(pat, 1, false) then
            local ok = pcall(ScenEdit_SetEvent, rec.sel, { isActive = (activeBool == true) })
            if ok then
                rec.curActive = (activeBool == true)
                touched = touched + 1
                Log(string.format("Event '%s' -> isActive=%s", rec.desc, tostring(activeBool == true)))
            end
        end
    end
    return touched
end

function PERF.RestoreEvents()
    local st = PERF._state
    local restored = 0
    for _, rec in ipairs(st.allManagedEvents or {}) do
        local ok = pcall(ScenEdit_SetEvent, rec.sel, { isActive = rec.origActive })
        if ok then
            rec.curActive = rec.origActive
            restored = restored + 1
        end
    end
    Log(string.format("Restored original isActive state on %d event(s).", restored))
    return restored
end

function PERF.Cleanup()
    RemoveHeartbeatArtifacts()
    PERF.UninstallHooks()
    PERF.RestoreEvents()
    if PERF._state.run then
        PERF._state.run.finished = true
    end
    Log("Cleanup complete (temporary heartbeat removed, hooks unwrapped, original event states restored).")
end

-- ==============================================================================
-- 6. BENCHMARK EXECUTION, SAMPLING & REPORTING
-- ==============================================================================
function PERF.Start(mode, durationMin, autoEnd)
    PERF.Scan(true)
    ResetHookStats()
    local hooked = PERF.InstallHooks()
    local modeLabel, enabledList, disabledList = ApplyModeToEvents(mode)
    local hbOk = InstallHeartbeatEvent()

    local simT  = SimNow()
    local wallT = WallNow()
    local scenTitle, startTimeNum = GetScenarioMeta()
    local dur = tonumber(durationMin)
    if dur == nil then dur = PERF_CONFIG.DefaultDurationMin end
    local endFlag = (autoEnd == true) or (autoEnd == nil and PERF_CONFIG.DefaultAutoEnd == true)

    local unitSnap = PERF_CONFIG.CountUnitsEachSample and CollectUnitCounts() or nil

    PERF._state.run = {
        active       = true,
        finished     = false,
        modeLabel    = modeLabel,
        durationMin  = dur,
        autoEnd      = endFlag,
        scenTitle    = scenTitle,
        startNumBase = startTimeNum,
        startSimSec  = simT,
        lastSimSec   = simT,
        startWallSec = wallT,
        lastWallSec  = wallT,
        sampleCount  = 0,
        peakUnits    = unitSnap and unitSnap.total or 0,
        lastUnits    = unitSnap,
    }

    Log("============================================================")
    Log(string.format("BENCHMARK ARMED | Mode=%s | Scenario='%s'", modeLabel, scenTitle))
    Log(string.format("  Start Wall=%s | Start Sim=%d | Duration=%s | AutoEnd=%s | Heartbeat=%s",
        WallClockStr(), simT, (dur > 0 and (tostring(dur) .. " sim-min") or "unlimited"),
        tostring(endFlag), tostring(hbOk)))
    Log(string.format("  Lua Hooks=%d | Events Enabled (%d): %s",
        hooked, #enabledList, (#enabledList > 0 and table.concat(enabledList, ", ") or "none")))
    if #disabledList > 0 then
        Log(string.format("  Events Disabled (%d): %s", #disabledList, table.concat(disabledList, ", ")))
    end
    if unitSnap then
        Log(string.format("  Initial Units: %d (Air=%d Ship=%d Sub=%d Fac=%d Wpn=%d)",
            unitSnap.total, unitSnap.Aircraft, unitSnap.Ship, unitSnap.Submarine, unitSnap.Facility, unitSnap.Weapon))
    end
    Log("  Press PLAY (max time compression) — samples log automatically every heartbeat.")
    Log("============================================================")
end

function PERF.Sample()
    local st = PERF._state
    local run = st.run
    if not run or not run.active or run.finished then return end

    local simT  = SimNow()
    local wallT = WallNow()
    run.sampleCount = run.sampleCount + 1

    local dSimSec  = math.max(0, simT - (run.lastSimSec or simT))
    local totSimSec = math.max(0, simT - (run.startSimSec or simT))
    local dSimMin  = dSimSec / 60.0
    local totSimMin = totSimSec / 60.0

    local dWallSec, totWallSec = 0, 0
    if wallT and run.lastWallSec then dWallSec = math.max(0, wallT - run.lastWallSec) end
    if wallT and run.startWallSec then totWallSec = math.max(0, wallT - run.startWallSec) end

    local instRatio  = (dWallSec > 0) and (dSimSec / dWallSec) or 0
    local cumRatio   = (totWallSec > 0) and (totSimSec / totWallSec) or 0
    local secPer10m  = (dSimMin > 0) and (dWallSec * (10.0 / dSimMin)) or 0

    local unitStr = ""
    if PERF_CONFIG.CountUnitsEachSample then
        local uc = CollectUnitCounts()
        run.lastUnits = uc
        if uc.total > (run.peakUnits or 0) then run.peakUnits = uc.total end
        unitStr = string.format(" | Units: %d (Air=%d Ship=%d Sub=%d Fac=%d Wpn=%d)",
            uc.total, uc.Aircraft, uc.Ship, uc.Submarine, uc.Facility, uc.Weapon)
    end

    local luaParts = {}
    for _, key in ipairs(st.fnOrder or {}) do
        local rec = st.fnStats[key]
        if rec then
            local dc = rec.calls - (rec.lastCalls or 0)
            local dt = rec.totalMs - (rec.lastTotalMs or 0)
            rec.lastCalls = rec.calls
            rec.lastTotalMs = rec.totalMs
            if dc > 0 then
                table.insert(luaParts, string.format("%s:%dx/%.2fms", key, dc, dt))
            end
        end
    end
    local luaStr = (#luaParts > 0) and (" | LuaΔ: " .. table.concat(luaParts, ", ")) or ""

    Log(string.format(
        "%s | %-15s | +%.0fm sim in %ds wall (%.1fx, %.1fs/10m) | Cum: +%.0fm in %ds (%.1fx)%s%s",
        WallClockStr(), run.modeLabel, dSimMin, dWallSec, instRatio, secPer10m,
        totSimMin, totWallSec, cumRatio, unitStr, luaStr))

    run.lastSimSec  = simT
    run.lastWallSec = wallT

    if (run.durationMin or 0) > 0 and totSimMin >= run.durationMin then
        run.finished = true
        PERF.Report()
        RemoveHeartbeatArtifacts()
        if run.autoEnd then
            Log("Target duration reached -> calling ScenEdit_EndScenario().")
            pcall(ScenEdit_EndScenario)
        end
    end
end

function PERF.Report()
    local st = PERF._state
    local run = st.run
    if not run then
        Log("No active or completed PERF.Start() run to report.")
        return
    end

    local simT      = SimNow()
    local wallT     = WallNow()
    local totSimSec = math.max(0, simT - (run.startSimSec or simT))
    local totSimMin = totSimSec / 60.0
    local totWall   = (wallT and run.startWallSec) and math.max(0, wallT - run.startWallSec) or 0
    local avgRatio  = (totWall > 0) and (totSimSec / totWall) or 0
    local secPer10m = (totSimMin > 0) and (totWall * (10.0 / totSimMin)) or 0

    Log("==================== BENCHMARK SUMMARY =====================")
    Log(string.format("  Scenario          : %s", tostring(run.scenTitle)))
    Log(string.format("  Mode              : %s", tostring(run.modeLabel)))
    Log(string.format("  Sim Elapsed       : %.1f min (%d s) across %d sample(s)",
        totSimMin, totSimSec, run.sampleCount or 0))
    Log(string.format("  Wall-Clock Time   : %d s (avg speed %.1fx | %.2f wall-sec per 10 sim-min)",
        totWall, avgRatio, secPer10m))
    if run.lastUnits then
        local uc = run.lastUnits
        Log(string.format("  Units (End/Peak)  : %d / %d (Air=%d Ship=%d Sub=%d Fac=%d Wpn=%d)",
            uc.total, run.peakUnits or uc.total, uc.Aircraft, uc.Ship, uc.Submarine, uc.Facility, uc.Weapon))
    end

    local hasFns = false
    for _, key in ipairs(st.fnOrder or {}) do
        local rec = st.fnStats[key]
        if rec and rec.calls > 0 then
            if not hasFns then
                Log("  Lua Hook Timings (Direct CPU Overhead):")
                hasFns = true
            end
            local avgMs = (rec.totalMs > 0) and (rec.totalMs / rec.calls) or 0
            Log(string.format("    %-14s -> calls=%-4d | avg=%.3f ms | max=%.3f ms | total=%.2f ms",
                key, rec.calls, avgMs, rec.maxMs or 0, rec.totalMs or 0))
        end
    end
    if not hasFns then
        Log("  Lua Hook Timings  : 0 hooked calls recorded.")
    end
    Log("============================================================")
end

-- Auto-discover scenario state when loaded in Console
PERF.Scan(false)
Log("Ready! Examples: PERF.Start(\"NONE\", 60) | PERF.Start(\"MAD\", 60) | PERF.Start(\"ALL\", 60) | PERF.Report() | PERF.Cleanup()")
