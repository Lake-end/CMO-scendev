-- ==============================================================================
-- FALKLANDS 2027: NEUTRAL SEA & AIR PROVISIONER (NSAP)
-- SCRIPT 1: MASTER INITIALIZATION & KVS SEEDING v7
-- ==============================================================================
-- USAGE AND BORROWING:
-- If you utilize this engine or its core functions in your own public scenario,
-- I would highly appreciate a small credit to the original author and scenario
-- in your scenario description. Thank you and enjoy the game!
-- ==============================================================================
-- PURPOSE:
-- Seeds the CMO Key-Value Store (KVS) with baseline tracking variables, side
-- blind optimizations, and configurable limits for NSAP.
--
-- INTEGRATION IN CMO SCENARIO EDITOR:
-- 1. Trigger: 'Time' trigger set to 1-2 seconds after scenario start (or 'Scenario Loaded').
-- 2. Action: Lua Script Action (load this script or paste inline).
-- 3. Condition: None required.
-- ==============================================================================

local function LogInit(msg)
    print("[NSAP Init] " .. msg)
end

LogInit("==================================================")
LogInit("Initializing Neutral Sea & Air Provisioner (NSAP)...")
LogInit("==================================================")

-- 1. Helper function for safe KVS initialization
local function SafeInitKey(key, defaultVal)
    local existing = ScenEdit_GetKeyValue(key)
    if existing == "" or existing == nil then
        ScenEdit_SetKeyValue(key, tostring(defaultVal))
        return tostring(defaultVal)
    end
    return existing
end

-- 2. Ensure Required Sides Exist and Configure Performance Options
local function EnsureSide(sideName, isBlind)
    local sideOk = false
    local sides = VP_GetSides() or {}
    for _, s in ipairs(sides) do
        local name = type(s) == "table" and s.name or tostring(s)
        if name == sideName then
            sideOk = true
            break
        end
    end

    if not sideOk then
        LogInit("Creating missing side '" .. sideName .. "'...")
        pcall(function()
            ScenEdit_AddSide({ side = sideName })
        end)
    end

    if isBlind then
        pcall(function()
            ScenEdit_SetSideOptions({
                side = sideName,
                isblind = true,
                IsCommunicating = false
            })
        end)
    end
end

EnsureSide("Neutral", true)
EnsureSide("Nature", true)
EnsureSide("Suspect", false)

-- 3. Initialize User-Configurable Quota Limits (30 Air, 30 Ships, 15 Biologics, Total 75)
SafeInitKey("NSAP_CONFIG_MAX_AIR", "30")
SafeInitKey("NSAP_CONFIG_MAX_SHIPS", "30")
SafeInitKey("NSAP_CONFIG_MAX_BIO", "15")
SafeInitKey("NSAP_CONFIG_TOTAL_LIMIT", "75")

-- Auto-upgrade legacy KVS values if running inside an existing scenario save
local curBio = tonumber(ScenEdit_GetKeyValue("NSAP_CONFIG_MAX_BIO")) or 0
if curBio < 15 then
    ScenEdit_SetKeyValue("NSAP_CONFIG_MAX_BIO", "15")
end
local curTotal = tonumber(ScenEdit_GetKeyValue("NSAP_CONFIG_TOTAL_LIMIT")) or 0
if curTotal < 75 then
    ScenEdit_SetKeyValue("NSAP_CONFIG_TOTAL_LIMIT", "75")
end

-- 4. Initialize User-Configurable Trojan & Asymmetric Warfare Parameters
SafeInitKey("NSAP_CONFIG_TROJAN_ENABLED", "true")
SafeInitKey("NSAP_CONFIG_TROJAN_PROB", "0.15")
SafeInitKey("NSAP_CONFIG_TROJAN_FALKL_PROB", "0.25")
SafeInitKey("NSAP_CONFIG_TROJAN_TARGET_SIDE", "Suspect")
SafeInitKey("NSAP_CONFIG_INSPECT_DIST_NM", "2.0")
SafeInitKey("NSAP_CONFIG_INSPECT_TICKS_REQ", "1")
SafeInitKey("NSAP_CONFIG_ROE_PENALTY", "35")

-- 5. Initialize Live Population Counters & State
SafeInitKey("NSAP_INITIALIZED", "true")
SafeInitKey("NSAP_TICK_COUNT", "0")
SafeInitKey("NSAP_AIR_COUNT", "0")
SafeInitKey("NSAP_SHIP_COUNT", "0")
SafeInitKey("NSAP_BIO_COUNT", "0")
SafeInitKey("NSAP_TOTAL_SPAWNED", "0")
SafeInitKey("NSAP_SUSPECT_DISCOVERED", "0")
SafeInitKey("NSAP_ACTIVE_UNITS", "")

LogInit("Configured Population Caps: Air <= " .. ScenEdit_GetKeyValue("NSAP_CONFIG_MAX_AIR") ..
    ", Ships <= " .. ScenEdit_GetKeyValue("NSAP_CONFIG_MAX_SHIPS") ..
    ", Biologics <= " .. ScenEdit_GetKeyValue("NSAP_CONFIG_MAX_BIO") ..
    " (Global Cap: " .. ScenEdit_GetKeyValue("NSAP_CONFIG_TOTAL_LIMIT") .. ")")

LogInit("Trojan Engine Active: " .. ScenEdit_GetKeyValue("NSAP_CONFIG_TROJAN_ENABLED") ..
    " (Base Prob: " .. ScenEdit_GetKeyValue("NSAP_CONFIG_TROJAN_PROB") ..
    ", Falklands AO Prob: " .. ScenEdit_GetKeyValue("NSAP_CONFIG_TROJAN_FALKL_PROB") .. ")")

LogInit("NSAP Initialization successfully completed.")
LogInit("==================================================")
