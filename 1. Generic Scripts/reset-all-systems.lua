-- ==============================================================================
-- CMO GLOBAL SYSTEMS — SCENARIO DEVELOPMENT UTILITIES
-- SCRIPT: RESET ALL SUBSYSTEMS & PRE-RUN / PRE-RELEASE CLEANUP v1
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Purpose:
--   Resets all active global subsystems (NSAP, DWE, OMG, MAD, EGS) back to a
--   clean T=0 baseline before starting a fresh test run or saving the final
--   .scen file for Steam Workshop release.
--
-- Usage:
--   1. Leave CLEAR_DEV_MODE = false during development/testing so NSAP_DEV_MODE
--      stays enabled across clean runs; set CLEAR_DEV_MODE = true right before
--      your final Steam Workshop release save.
--   2. Run via CMO Lua Console (paste directly or ScenEdit_RunScript(...)).
-- ==============================================================================

-- Set true ONLY before final public release save to strip DevMode KVS flags:
local CLEAR_DEV_MODE = false

local TRACKED_SIDES = { "Spain", "Algeria", "Morocco", "Neutral", "Nature" }

local function SafeClearKVS(key)
    pcall(ScenEdit_SetKeyValue, key, "")
end

local function CleanupNSAPFallback()
    local removed = 0
    local okR, raw = pcall(ScenEdit_GetKeyValue, "NSAP_SIMP_STATE")
    if okR and type(raw) == "string" and raw ~= "" then
        local seen = {}
        -- Match GUID keys inside serialized KVS tables (e.g. ["GUID"] or 6+ char hyphenated GUIDs)
        for guid in raw:gmatch('%["([^"]+)"%]') do
            if not seen[guid] and guid:find("-", 1, true) then
                seen[guid] = true
                if pcall(ScenEdit_DeleteUnit, { guid = guid }) then
                    removed = removed + 1
                end
            end
        end
    end
    SafeClearKVS("NSAP_SIMP_STATE")
    SafeClearKVS("NSAP_ACTIVE_UNITS")
    SafeClearKVS("NSAP_AIR_COUNT")
    SafeClearKVS("NSAP_SHIP_COUNT")
    SafeClearKVS("NSAP_BIO_COUNT")
    print("[RESET] NSAP fallback cleared (deleted " .. tostring(removed) .. " unit(s)).")
end

local function CleanupOMGFallback()
    local deletedMsns = 0
    for _, sideName in ipairs(TRACKED_SIDES) do
        local okM, missions = pcall(ScenEdit_GetMissions, sideName)
        if okM and type(missions) == "table" then
            for _, m in ipairs(missions) do
                local mName = nil
                pcall(function() mName = m.name end)
                if type(mName) == "string" and mName:sub(1, 4) == "OMG_" then
                    local ulist = nil
                    pcall(function() ulist = m.unitlist end)
                    if type(ulist) == "table" then
                        for _, uGuid in ipairs(ulist) do
                            pcall(ScenEdit_AssignUnitToMission, uGuid, nil)
                        end
                    end
                    if pcall(ScenEdit_DeleteMission, sideName, mName) then
                        deletedMsns = deletedMsns + 1
                    end
                    for i = 1, 4 do
                        pcall(ScenEdit_DeleteReferencePoint, { side = sideName, name = string.format("%s_RP%d", mName, i) })
                    end
                end
            end
        end
        SafeClearKVS("OMG_STATE_" .. sideName)
    end
    print("[RESET] OMG fallback cleared (deleted " .. tostring(deletedMsns) .. " OMG_* mission(s)).")
end

-- 1. NSAP
if NSAP and NSAP.Cleanup then
    NSAP.Cleanup()
else
    CleanupNSAPFallback()
end

-- 2. DWE
if DWE and DWE.Reset then
    DWE.Reset()
else
    SafeClearKVS("DWE_STATE")
    SafeClearKVS("DWE_HELD_AC")
    print("[RESET] DWE fallback KVS cleared.")
end

-- 3. OMG
if OMG and OMG.Cleanup then
    OMG.Cleanup()
else
    CleanupOMGFallback()
end

-- 4. MAD
if MAD and MAD.Reset then
    MAD.Reset()
else
    for _, sideName in ipairs(TRACKED_SIDES) do
        SafeClearKVS("MAD_STATE_" .. sideName)
    end
    print("[RESET] MAD fallback KVS cleared.")
end

-- 5. EGS Loss Log
SafeClearKVS("EGS_LOSS_LOG")
print("[RESET] EGS_LOSS_LOG cleared.")

-- 6. Optional DevMode Strip (Pre-Release Only)
if CLEAR_DEV_MODE then
    local devKeys = {
        "NSAP_DEV_MODE", "DWE_DEV_MODE", "OMG_DEV_MODE", "MAD_DEV_MODE",
        "FALKL_DEV_MODE", "CONVOY28_DEV_MODE",
    }
    for _, k in ipairs(devKeys) do
        SafeClearKVS(k)
    end
    print("[RESET] DevMode KVS keys stripped for release.")
else
    local okD, devVal = pcall(ScenEdit_GetKeyValue, "NSAP_DEV_MODE")
    print("[RESET] NSAP_DEV_MODE preserved (" .. tostring(okD and devVal or "unset") .. ").")
end

print("=================================================================")
print("[RESET v1] Clean baseline ready. You can save the .scen now.")
print("=================================================================")
