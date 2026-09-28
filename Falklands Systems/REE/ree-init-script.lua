-- ==============================================================================
-- FALKLANDS 2027: RANDOM EVENT ENGINE (REE)
-- SCRIPT 1: MASTER INITIALIZATION & KVS SEEDING v10
-- ==============================================================================
-- USAGE AND BORROWING:
-- If you utilize this engine or its core functions in your own public scenario,
-- I would highly appreciate a small credit to the original author and scenario
-- in your scenario description. Thank you and enjoy the game!
-- ==============================================================================
-- PURPOSE:
-- Seeds the CMO Key-Value Store (KVS) with baseline tracking variables for the
-- dynamic month-long Falklands 2027 Random Event Engine.
--
-- INTEGRATION IN CMO SCENARIO EDITOR:
-- 1. Trigger: 'Time' trigger set to 1 second after scenario start (or 'Scenario Loaded').
-- 2. Action: Lua Script Action (paste this entire block).
-- 3. Condition: None required.
-- ==============================================================================

local function LogInit(msg)
    print("[REE Init] " .. msg)
end

LogInit("==================================================")
LogInit("Initializing Falklands 2027 Random Event Engine...")
LogInit("==================================================")

-- 1. CONFIGURABLE SCENARIO PARAMETERS
local DEFAULT_SCENARIO_DAYS = 30 -- Standard month-long campaign (configurable)
local currentMaxDays = ScenEdit_GetKeyValue("REE_CONFIG_MAX_DAYS")
if currentMaxDays == "" or currentMaxDays == nil then
    ScenEdit_SetKeyValue("REE_CONFIG_MAX_DAYS", tostring(DEFAULT_SCENARIO_DAYS))
    LogInit("Configured Scenario Duration: " ..
        DEFAULT_SCENARIO_DAYS .. " days (" .. (DEFAULT_SCENARIO_DAYS * 24) .. " hours)")
else
    LogInit("Existing Scenario Duration preserved: " .. currentMaxDays .. " days")
end

-- 2. INITIALIZE TRACKING VARIABLES (Safe: do not wipe if already running mid-scenario)
local function SafeInitKey(key, defaultVal)
    local existing = ScenEdit_GetKeyValue(key)
    if existing == "" or existing == nil then
        ScenEdit_SetKeyValue(key, tostring(defaultVal))
        return tostring(defaultVal)
    end
    return existing
end

-- 1.1 GLOBAL DEVELOPER MODE (Default: true for testing; set to "false" manually for release)
SafeInitKey("FALKL_DEV_MODE", "true")
SafeInitKey("REE_DEV_FORCE_EVENT_HOURLY", "false") -- Set to "true" to test all events every hour
SafeInitKey("REE_DEV_FORCE_SEQUENTIAL", "false")   -- Set to "true" to test all events sequentially (EVT_01 -> EVT_29)
LogInit("Global Developer Mode (FALKL_DEV_MODE): " .. ScenEdit_GetKeyValue("FALKL_DEV_MODE"))

SafeInitKey("REE_INITIALIZED", "true")
SafeInitKey("REE_SCENARIO_HOUR", "0")
SafeInitKey("REE_TRIGGER_NAME", "REE-trigger")
SafeInitKey("REE_EVENT_NAME", "REE master ticker")
SafeInitKey("REE_NEXT_EVENT_TIME", "<first trigger pending>")
SafeInitKey("REE_EXECUTED_EVENTS", "")

LogInit("Event Engine Architecture: Self-Chaining Native Time Trigger ('" ..
    ScenEdit_GetKeyValue("REE_TRIGGER_NAME") .. "')")

-- Initial baseline arming of REE-trigger (arms for ~12-16 hours from scenario start;
-- if player later executes a CTFS mobilization delay, CTFS will re-arm it relative to actual departure)
pcall(function()
    local curEpoch = ScenEdit_CurrentTime()
    if curEpoch and curEpoch > 0 then
        local trigName = ScenEdit_GetKeyValue("REE_TRIGGER_NAME") or "REE-trigger"
        local evtName = ScenEdit_GetKeyValue("REE_EVENT_NAME") or "REE master ticker"
        local delaySeconds = math.random(10, 18) * 3600 + math.random(0, 59) * 60 + math.random(0, 59)
        ---@type string
        local initialTimeStr = tostring(os.date("!%Y-%m-%d %H:%M:%S", curEpoch + delaySeconds))

        ScenEdit_SetTrigger({
            mode = "update",
            type = "Time",
            name = trigName,
            description = trigName,
            time = initialTimeStr
        })
        ScenEdit_SetEvent(evtName, {
            mode = "update",
            isActive = true,
            isRepeatable = true
        })
        ScenEdit_SetKeyValue("REE_NEXT_EVENT_TIME", initialTimeStr)
        ScenEdit_SetKeyValue("REE_NEXT_EVENT_EPOCH", tostring(curEpoch + delaySeconds))
        ScenEdit_SetKeyValue("REE_SCENARIO_START_EPOCH", tostring(curEpoch))
        LogInit(string.format("Initial trigger armed on '%s' for %s Zulu (in %.1f hrs).",
            trigName, initialTimeStr, delaySeconds / 3600))
    end
end)

LogInit("Falklands 2027 Random Event Engine successfully initialized.")
