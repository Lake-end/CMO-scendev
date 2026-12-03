-- ==============================================================================
-- CONVOY 2028: NEUTRAL SEA & AIR PROVISIONER (NSAP)
-- SCRIPT 1: MASTER INITIALIZATION & KVS SEEDING v1
-- ==============================================================================
-- USAGE AND BORROWING:
-- If you utilize this engine or its core functions in your own public scenario,
-- I would highly appreciate a small credit to the original author and scenario
-- in your scenario description. Thank you and enjoy the game!
-- ==============================================================================
-- PURPOSE:
-- Seeds the CMO Key-Value Store (KVS) with baseline tracking variables, side
-- blind optimizations, Trojan escalation side mappings, and configurable limits
-- for NSAP in the Convoy 2028 (Halifax -> Bremerhaven) theater.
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
LogInit("Initializing Convoy 2028 NSAP Subsystem...")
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
local function EnsureSide(sideName, applyBlind)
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

    if applyBlind then
        pcall(function()
            ScenEdit_SetSideOptions({
                side = sideName,
                isblind = true,
                IsCommunicating = false
            })
        end)
    end
end

-- Neutral and Nature are kept blind and non-communicating to eliminate ~95% of LOS CPU cost.
-- UNKNOWN1 (Neutral), UNKNOWN2 (Unfriendly), UNKNOWN3 (Hostile) are created only if missing;
-- existing designer postures and awareness settings on UNKNOWN1/2/3 are preserved untouched.
EnsureSide("Neutral", true)
EnsureSide("Nature", true)
EnsureSide("UNKNOWN1", false)
EnsureSide("UNKNOWN2", false)
EnsureSide("UNKNOWN3", false)

-- 3. Initialize User-Configurable Quota Limits & Throttling
SafeInitKey("NSAP_CONFIG_MAX_AIR", "30")
SafeInitKey("NSAP_CONFIG_MAX_SHIPS", "30")
SafeInitKey("NSAP_CONFIG_MAX_BIO", "15")
SafeInitKey("NSAP_CONFIG_TOTAL_LIMIT", "75")
SafeInitKey("NSAP_CONFIG_MAX_SPAWNS_PER_TICK", "3")

-- 4. Initialize User-Configurable Trojan & Escalation Parameters
SafeInitKey("NSAP_CONFIG_TROJAN_ENABLED", "true")
SafeInitKey("NSAP_CONFIG_TROJAN_PROB", "0.05")
SafeInitKey("NSAP_CONFIG_TROJAN_CHOKEPOINT_PROB", "0.12")
SafeInitKey("NSAP_CONFIG_TROJAN_COASTAL_PROB", "0.08")
SafeInitKey("NSAP_CONFIG_TROJAN_INITIAL_SIDE", "Neutral")
SafeInitKey("NSAP_CONFIG_TROJAN_NEUTRAL_SIDE", "UNKNOWN1")
SafeInitKey("NSAP_CONFIG_TROJAN_UNFRIENDLY_SIDE", "UNKNOWN2")
SafeInitKey("NSAP_CONFIG_TROJAN_HOSTILE_SIDE", "UNKNOWN3")
SafeInitKey("NSAP_CONFIG_TROJAN_ADVERSARY_SIDE", "Russia")
SafeInitKey("NSAP_CONFIG_TROJAN_AUTO_ESCALATE", "false")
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
SafeInitKey("NSAP_TROJAN_DISCOVERED", "0")
SafeInitKey("NSAP_ACTIVE_UNITS", "")

LogInit("Configured Population Caps: Air <= " .. ScenEdit_GetKeyValue("NSAP_CONFIG_MAX_AIR") ..
    ", Ships <= " .. ScenEdit_GetKeyValue("NSAP_CONFIG_MAX_SHIPS") ..
    ", Biologics <= " .. ScenEdit_GetKeyValue("NSAP_CONFIG_MAX_BIO") ..
    " (Global Cap: " .. ScenEdit_GetKeyValue("NSAP_CONFIG_TOTAL_LIMIT") ..
    ", Max Spawns/Tick: " .. ScenEdit_GetKeyValue("NSAP_CONFIG_MAX_SPAWNS_PER_TICK") .. ")")

LogInit("Trojan Engine Active: " .. ScenEdit_GetKeyValue("NSAP_CONFIG_TROJAN_ENABLED") ..
    " (Open Atlantic: " .. ScenEdit_GetKeyValue("NSAP_CONFIG_TROJAN_PROB") ..
    ", Coastal: " .. ScenEdit_GetKeyValue("NSAP_CONFIG_TROJAN_COASTAL_PROB") ..
    ", Chokepoints: " .. ScenEdit_GetKeyValue("NSAP_CONFIG_TROJAN_CHOKEPOINT_PROB") .. ")")

LogInit("Trojan Escalation Sides: Initial=" .. ScenEdit_GetKeyValue("NSAP_CONFIG_TROJAN_INITIAL_SIDE") ..
    " | Neutral=" .. ScenEdit_GetKeyValue("NSAP_CONFIG_TROJAN_NEUTRAL_SIDE") ..
    " | Unfriendly=" .. ScenEdit_GetKeyValue("NSAP_CONFIG_TROJAN_UNFRIENDLY_SIDE") ..
    " | Hostile=" .. ScenEdit_GetKeyValue("NSAP_CONFIG_TROJAN_HOSTILE_SIDE") ..
    " | Adversary=" .. ScenEdit_GetKeyValue("NSAP_CONFIG_TROJAN_ADVERSARY_SIDE"))

LogInit("Convoy 2028 NSAP Initialization successfully completed.")
LogInit("==================================================")
