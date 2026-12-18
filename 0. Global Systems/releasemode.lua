-- ==============================================================================
-- CMO GLOBAL SYSTEMS — RELEASE MODE CLEAN-START ORCHESTRATOR v5
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Purpose:
--   Zero-touch Steam Workshop release mirror of devmode.lua. Automatically
--   guarantees players start from a pristine T=0 baseline with zero DevMode
--   logging or leftover editor-test state—no manual Console commands needed!
--     1. Strips DevMode flags (NSAP_DEV_MODE / DWE_DEV_MODE / OMG_DEV_MODE /
--        MAD_DEV_MODE / legacy flags) FIRST so cleanup & re-seed run silently.
--     2. Cleans leftover state, ambient units, held flight decks, EGS loss
--        logs, and dynamic OMG missions/RPs saved during scenario authoring.
--     3. Immediately re-seeds fresh T=0 NSAP traffic & DWE weather baseline.
--
-- IMPORTANT — Editor Event Wiring (Do NOT use "Scenario is Loaded"!):
--   * Why NOT "Scenario is Loaded"? Because that fires on mid-game save reloads
--     (which would wipe a player's active traffic/missions) AND can run before
--     other "Scenario is Loaded" subsystem init events finish.
--   * Instead, toggle between your two one-shot T+1s events:
--       - EVT_DevMode     (devmode.lua)     -> Enabled when testing; Disabled for release
--       - EVT_ReleaseMode (releasemode.lua) -> Disabled when testing; Enabled & pasted INLINE for release
--     Trigger    : Time = <Scenario Start + 1 second> (e.g. 05/10/2028 15:30:01)
--     Repeatable : FALSE (runs once at T=1s for a new game, never on save reloads)
-- ==============================================================================

local M = {}
M.VERSION = "v5"

local RELEASEMODE_CONFIG = {
    Enabled             = true,
    ClearMessageLog     = true, -- Clears in-game message log (Lua equivalent of Ctrl+M)
    ResetLossesAndScore = true, -- Clears any leftover test losses/expenditures and side scores
    TrackedSides        = { "Spain", "Algeria", "Morocco", "Neutral", "Nature" },
}

local ALL_DEV_FLAG_KEYS = {
    "NSAP_DEV_MODE",
    "DWE_DEV_MODE",
    "OMG_DEV_MODE",
    "MAD_DEV_MODE",
    "ESC_DEV_MODE",
    "FALKL_DEV_MODE",
    "CONVOY28_DEV_MODE",
}

local function SafeClearKVS(key)
    pcall(ScenEdit_SetKeyValue, key, "")
end

local function StripDevFlags()
    for _, k in ipairs(ALL_DEV_FLAG_KEYS) do
        SafeClearKVS(k)
    end
end

local function CleanupNSAPFallback()
    local okR, raw = pcall(ScenEdit_GetKeyValue, "NSAP_SIMP_STATE")
    if okR and type(raw) == "string" and raw ~= "" then
        local seen = {}
        for guid in raw:gmatch('%["([^"]+)"%]') do
            if not seen[guid] and guid:find("-", 1, true) then
                seen[guid] = true
                pcall(ScenEdit_DeleteUnit, { guid = guid })
            end
        end
    end
    SafeClearKVS("NSAP_SIMP_STATE")
    SafeClearKVS("NSAP_ACTIVE_UNITS")
    SafeClearKVS("NSAP_AIR_COUNT")
    SafeClearKVS("NSAP_SHIP_COUNT")
    SafeClearKVS("NSAP_BIO_COUNT")
end

local function CleanupOMGFallback()
    for _, sideName in ipairs(RELEASEMODE_CONFIG.TrackedSides) do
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
                    pcall(ScenEdit_DeleteMission, sideName, mName)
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
end

function M.Run()
    -- 1. Strip DevMode flags FIRST so Cleanup/Init run quietly without dev debug logs
    StripDevFlags()

    -- 2. Clean all leftover dev-test state, spawned units, flight deck holds, and OMG dynamic missions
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
    end

    if OMG and OMG.Cleanup then
        OMG.Cleanup()
    else
        CleanupOMGFallback()
    end

    if MAD and MAD.Reset then
        MAD.Reset()
    else
        for _, sideName in ipairs(RELEASEMODE_CONFIG.TrackedSides) do
            SafeClearKVS("MAD_STATE_" .. sideName)
        end
    end

    local esc = _G["ESC"]
    if esc and esc.Reset then
        esc.Reset()
    else
        SafeClearKVS("ESC_STATE")
    end

    SafeClearKVS("EGS_LOSS_LOG")

    -- 3. Re-seed fresh T=0 baseline silently for players
    if NSAP and NSAP.Init then NSAP.Init() end
    if DWE and DWE.Init then DWE.Init() end
    if MAD and MAD.Init then MAD.Init() end
    if esc and esc.Init then esc.Init() end

    -- 4. Reset any leftover test losses/scores and clear the in-game message log last
    if RELEASEMODE_CONFIG.ResetLossesAndScore then
        local okS, scen = pcall(VP_GetScenario)
        if okS and scen ~= nil then
            pcall(function() scen:ResetLossExp() end)
            pcall(function() scen:ResetScore() end)
        end
    end
    if RELEASEMODE_CONFIG.ClearMessageLog then
        pcall(Tool_ResetMessageLog, true)
    end
end

RELEASEMODE = M

if RELEASEMODE_CONFIG.Enabled and not _G["RELEASEMODE_NO_AUTORUN"] then
    M.Run()
end
