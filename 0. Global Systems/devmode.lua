-- ==============================================================================
-- CMO GLOBAL SYSTEMS — DEV MODE HARNESS & CLEAN-START ORCHESTRATOR v9
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Purpose:
--   Automates test-run hygiene whenever launching a scenario from T=0 in Dev Mode:
--     1. Sets master DevMode debug flags (NSAP_DEV_MODE / MAD_DEV_MODE / etc.).
--     2. Cleans leftover state, spawned ambient units, held flight decks, and
--        dynamic OMG missions/RPs from an earlier dirty editor save.
--     3. Immediately re-seeds fresh T=0 NSAP traffic & DWE weather baseline.
--     4. Prints a unified status snapshot into LuaHistory.
--
-- Recommended Editor Wiring (Dev Testing Only — Delete or Disable for Release):
--   * Event Name : "DEVMODE Clean Start"
--   * Trigger    : Time = <Scenario Start + 1 second> (e.g. 05/10/2028 15:30:01)
--   * Repeatable : FALSE (must be one-shot so mid-scenario saves never reset!)
--   * Action     : Load/paste devmode.lua
--
-- Pre-Release Workshop Check:
--   Run DEVMODE.PreReleaseClean() in the Lua Console, delete/disable the
--   "DEVMODE Clean Start" event (or set Enabled = false), then save .scen.
-- ==============================================================================

local M = {}
M.VERSION = "v9"

local DEVMODE_CONFIG = {
    Enabled                 = true,  -- Master kill switch (set false or delete event for release)
    RequireDevModeKey       = false, -- If true, only auto-runs when NSAP_DEV_MODE == "true" already
    AutoCleanAndReseedOnRun = true,  -- Run CleanAndReseed() automatically when executed
    ClearMessageLog         = true,  -- Clears in-game message log (Lua equivalent of Ctrl+M)
    ResetLossesAndScore     = true,  -- Clears any leftover test losses/expenditures and side scores
    PrintStatusSnapshot     = true,  -- Dump NSAP / DWE / OMG / MAD status after clean-start
    TrackedSides            = { "Spain", "Algeria", "Morocco", "Neutral", "Nature" },
}

local DEV_FLAG_KEYS = {
    "NSAP_DEV_MODE",
    "DWE_DEV_MODE",
    "OMG_DEV_MODE",
    "MAD_DEV_MODE",
    "ESC_DEV_MODE",
    "ET_DEV_MODE",
    "LOL_DEV_MODE",
    "OT_DEV_MODE",
}

local EXTRA_DEV_KEYS = {
    "FALKL_DEV_MODE",
    "CONVOY28_DEV_MODE",
}

local function SafeClearKVS(key)
    pcall(ScenEdit_SetKeyValue, key, "")
end

local function IsFlagTrue(key)
    local ok, val = pcall(ScenEdit_GetKeyValue, key)
    if not ok or val == nil then return false end
    local s = tostring(val):lower()
    return (s == "true" or s == "1" or s == "yes")
end

local function CleanupNSAPFallback()
    local removed = 0
    local okR, raw = pcall(ScenEdit_GetKeyValue, "NSAP_SIMP_STATE")
    if okR and type(raw) == "string" and raw ~= "" then
        local seen = {}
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
    print("[DEVMODE " .. M.VERSION .. "] NSAP fallback cleared (" .. tostring(removed) .. " unit(s)).")
end

local function CleanupOMGFallback()
    local deletedMsns = 0
    for _, sideName in ipairs(DEVMODE_CONFIG.TrackedSides) do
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
                        pcall(ScenEdit_DeleteReferencePoint, {
                            side = sideName,
                            name = string.format("%s_RP%d", mName, i),
                        })
                    end
                end
            end
        end
        SafeClearKVS("OMG_STATE_" .. sideName)
    end
    print("[DEVMODE " .. M.VERSION .. "] OMG fallback cleared (" .. tostring(deletedMsns) .. " mission(s)).")
end

function M.SetDevFlags(enabled)
    local val = enabled and "true" or ""
    for _, k in ipairs(DEV_FLAG_KEYS) do
        pcall(ScenEdit_SetKeyValue, k, val)
    end
    if not enabled then
        for _, k in ipairs(EXTRA_DEV_KEYS) do
            SafeClearKVS(k)
        end
    end
    print("[DEVMODE " .. M.VERSION .. "] DevMode flags = " .. (enabled and "true" or "CLEARED"))
end

function M.CleanAll()
    if NSAP and NSAP.Cleanup then
        NSAP.Cleanup()
    else
        CleanupNSAPFallback()
    end

    if DWE and DWE.Reset then
        DWE.Reset()
    else
        SafeClearKVS("DWE_STATE")
        SafeClearKVS("DWE_HELD_AC")
        print("[DEVMODE " .. M.VERSION .. "] DWE fallback KVS cleared.")
    end

    if OMG and OMG.Cleanup then
        OMG.Cleanup()
    else
        CleanupOMGFallback()
    end

    if MAD and MAD.Reset then
        MAD.Reset()
    else
        for _, sideName in ipairs(DEVMODE_CONFIG.TrackedSides) do
            SafeClearKVS("MAD_STATE_" .. sideName)
        end
        print("[DEVMODE " .. M.VERSION .. "] MAD fallback KVS cleared.")
    end

    local esc = _G["ESC"]
    if esc and esc.Reset then
        esc.Reset()
    else
        SafeClearKVS("ESC_STATE")
        print("[DEVMODE " .. M.VERSION .. "] ESC fallback KVS cleared.")
    end

    local et = _G["ET"]
    if et and et.Reset then
        et.Reset()
    else
        SafeClearKVS("ET_STATE")
        print("[DEVMODE " .. M.VERSION .. "] ET fallback KVS cleared.")
    end

    local lol = _G["LOL"]
    if lol and lol.Reset then
        lol.Reset()
    else
        SafeClearKVS("LOL_STATE")
        SafeClearKVS("OBJ_LOG_CEUTA")
        SafeClearKVS("OBJ_LOG_MELILLA")
        SafeClearKVS("OBJ_LOG_L61_UNREP")
        print("[DEVMODE " .. M.VERSION .. "] LOL fallback KVS cleared.")
    end

    local ot = _G["OT"]
    if ot and ot.Reset then
        ot.Reset()
    else
        SafeClearKVS("OT_BASELINE_EDT")
        print("[DEVMODE " .. M.VERSION .. "] OT fallback KVS cleared.")
    end

    SafeClearKVS("EGS_LOSS_LOG")
    print("[DEVMODE " .. M.VERSION .. "] EGS_LOSS_LOG cleared.")
end

local function ResetScenarioLogAndStats()
    if DEVMODE_CONFIG.ResetLossesAndScore then
        local okS, scen = pcall(VP_GetScenario)
        if okS and scen ~= nil then
            pcall(function() scen:ResetLossExp() end)
            pcall(function() scen:ResetScore() end)
        end
        print("[DEVMODE " .. M.VERSION .. "] Scenario losses/expenditures & scores reset.")
    end
    if DEVMODE_CONFIG.ClearMessageLog then
        pcall(Tool_ResetMessageLog, true)
    end
end

function M.ReseedBaseline()
    if NSAP and NSAP.Init then
        NSAP.Init()
    end
    if DWE and DWE.Init then
        DWE.Init()
    end
    if MAD and MAD.Init then
        MAD.Init()
    end
    local esc = _G["ESC"]
    if esc and esc.Init then
        esc.Init()
    end
    local et = _G["ET"]
    if et and et.Init then
        et.Init()
    end
    local lol = _G["LOL"]
    if lol and lol.Init then
        lol.Init()
    end
    local ot = _G["OT"]
    if ot and ot.Init then
        ot.Init()
    end
    print("[DEVMODE " .. M.VERSION .. "] Fresh T=0 baseline re-seeded.")
end

function M.StatusAll()
    if NSAP and NSAP.Status then NSAP.Status() end
    if DWE and DWE.Status then DWE.Status() end
    if OMG and OMG.Status then OMG.Status() end
    if MAD and MAD.Status then MAD.Status() end
    local esc = _G["ESC"]
    if esc and esc.Status then esc.Status() end
    local et = _G["ET"]
    if et and et.Status then et.Status() end
    local lol = _G["LOL"]
    if lol and lol.Status then lol.Status() end
    local ot = _G["OT"]
    if ot and ot.Status then ot.Status() end
end

function M.CleanAndReseed()
    print("=================================================================")
    print("[DEVMODE " .. M.VERSION .. "] RUNNING AUTOMATED CLEAN-START SEQUENCE")
    print("=================================================================")
    M.SetDevFlags(true)
    M.CleanAll()
    M.ReseedBaseline()
    ResetScenarioLogAndStats()
    if DEVMODE_CONFIG.PrintStatusSnapshot then
        M.StatusAll()
    end
    print("[DEVMODE " .. M.VERSION .. "] Clean-start ready.")
end

function M.PreReleaseClean()
    print("=================================================================")
    print("[DEVMODE " .. M.VERSION .. "] RUNNING PRE-RELEASE WORKSHOP CLEANUP")
    print("=================================================================")
    M.CleanAll()
    M.SetDevFlags(false)
    ResetScenarioLogAndStats()
    print("[DEVMODE " .. M.VERSION .. "] Clean Workshop state ready (NOT re-seeded).")
    print("[DEVMODE " .. M.VERSION .. "] Disable/delete 'DEVMODE Clean Start' event, then save .scen!")
    print("=================================================================")
end

DEVMODE = M

if DEVMODE_CONFIG.Enabled and DEVMODE_CONFIG.AutoCleanAndReseedOnRun and not _G["DEVMODE_NO_AUTORUN"] then
    if not DEVMODE_CONFIG.RequireDevModeKey or IsFlagTrue("NSAP_DEV_MODE") then
        M.CleanAndReseed()
    else
        print("[DEVMODE " .. M.VERSION .. "] Skipped auto-clean (NSAP_DEV_MODE is not 'true').")
    end
end

