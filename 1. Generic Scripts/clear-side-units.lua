-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) — SCENARIO DEVELOPMENT UTILITIES
-- SCRIPT: ONE-SHOT CLEAR ALL UNITS FOR SIDE UTILITY v3
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Purpose:
--   Silently deletes ALL units (Aircraft, intact Groups with their members,
--   Ships, Submarines, Satellites, Facilities, and any remaining non-group
--   units) belonging to TARGET_SIDE using ScenEdit_DeleteUnit without
--   triggering kill/scoring/loss events.
--
-- Important Engine Note (Build 1900.24):
--   Intact "Group" objects MUST be deleted (with includeMembers = true) BEFORE
--   deleting individual member Facilities/Ships, and VP_GetSide must be
--   re-fetched at the start of every pass. Deleting all member facilities first
--   leaves emptied/zombie Group objects whose deletion can CTD Command_Core.
--
-- Usage:
--   1. Set TARGET_SIDE below (e.g., "Spain", "Algeria", "Morocco").
--   2. Optionally set DRY_RUN = true to preview unit counts before deleting.
--   3. Execute in the CMO Lua Console in Scenario Edit mode.
-- ==============================================================================

-- ------------------------------------------------------------------------------
-- Configuration
-- ------------------------------------------------------------------------------
local TARGET_SIDE = "Spain" -- Change to "Spain", "Algeria", "Morocco", etc.
local DRY_RUN = false       -- Set true to preview counts without deleting

-- Ordered deletion passes:
--   1. Aircraft first (clears hosted aircraft from bases and ships)
--   2. Intact Groups second (atomically deletes multi-unit airbases & task groups)
--   3. Remaining standalone Ships, Submarines, Satellites, and Facilities
local DELETE_ORDER = {
    { unitType = "Aircraft",  includeMembers = false },
    { unitType = "Group",     includeMembers = true  },
    { unitType = "Ship",      includeMembers = false },
    { unitType = "Submarine", includeMembers = false },
    { unitType = "Satellite", includeMembers = false },
    { unitType = "Facility",  includeMembers = false },
}

-- ------------------------------------------------------------------------------
-- Helpers
-- ------------------------------------------------------------------------------
local function SafeDeleteUnit(guid, includeMembers)
    if not guid then return false end
    local ok, res = pcall(function()
        if includeMembers then
            return ScenEdit_DeleteUnit({ guid = guid }, true)
        else
            return ScenEdit_DeleteUnit({ guid = guid })
        end
    end)
    if ok and res ~= false then
        return true
    end
    return false
end

local function ClearSideUnits()
    print("==============================================================================")
    print(string.format("[CLEAR SIDE] Target Side: '%s' | Dry Run: %s", TARGET_SIDE, tostring(DRY_RUN)))
    print("==============================================================================")

    local sideOk, initialSide = pcall(function()
        return VP_GetSide({ side = TARGET_SIDE })
    end)
    if not sideOk or not initialSide then
        print(string.format("[CLEAR SIDE] Side '%s' not found in scenario. Nothing to clear.", TARGET_SIDE))
        print("==============================================================================")
        return
    end

    local totalDeleted = 0
    local totalFailed = 0
    local totalPreview = 0

    -- Ordered passes: always re-fetch VP_GetSide so sideObj is never stale
    for _, pass in ipairs(DELETE_ORDER) do
        local unitType = pass.unitType
        local okSide, sideObj = pcall(function()
            return VP_GetSide({ side = TARGET_SIDE })
        end)

        local list = {}
        if okSide and sideObj and sideObj.unitsBy then
            local okList, resList = pcall(function()
                return sideObj:unitsBy(unitType)
            end)
            if okList and type(resList) == "table" then
                list = resList
            end
        end

        local countType = #list
        if countType > 0 then
            if DRY_RUN then
                print(string.format("[CLEAR SIDE]   [DRY RUN] %-10s: %d units would be deleted", unitType, countType))
                totalPreview = totalPreview + countType
            else
                local delCount = 0
                local failCount = 0
                for _, u in ipairs(list) do
                    if type(u) == "table" and u.guid then
                        if SafeDeleteUnit(u.guid, pass.includeMembers) then
                            delCount = delCount + 1
                        else
                            failCount = failCount + 1
                            print(string.format("[CLEAR SIDE]   WARN: Could not delete %s '%s' (%s)",
                                unitType, tostring(u.name), tostring(u.guid)))
                        end
                    end
                end
                totalDeleted = totalDeleted + delCount
                totalFailed = totalFailed + failCount
                print(string.format("[CLEAR SIDE]   %-10s: deleted=%d, failed=%d", unitType, delCount, failCount))
            end
        else
            print(string.format("[CLEAR SIDE]   %-10s: 0 units", unitType))
        end
    end

    -- Final catch-all sweep for any remaining non-group units (never delete zombie groups)
    if not DRY_RUN then
        local okRef, refreshed = pcall(function()
            return VP_GetSide({ side = TARGET_SIDE })
        end)
        if okRef and refreshed and type(refreshed.units) == "table" and #refreshed.units > 0 then
            local sweepList = {}
            for _, u in ipairs(refreshed.units) do
                if type(u) == "table" and u.guid then
                    table.insert(sweepList, u)
                end
            end

            local sweepDel = 0
            local sweepFail = 0
            for _, u in ipairs(sweepList) do
                local okGet, uObj = pcall(function()
                    return ScenEdit_GetUnit({ guid = u.guid })
                end)
                if okGet and uObj and uObj.type ~= "Group" then
                    if SafeDeleteUnit(u.guid, false) then
                        sweepDel = sweepDel + 1
                    else
                        sweepFail = sweepFail + 1
                        print(string.format("[CLEAR SIDE]   WARN (sweep): Could not delete '%s' (%s)",
                            tostring(u.name), tostring(u.guid)))
                    end
                end
            end
            totalDeleted = totalDeleted + sweepDel
            totalFailed = totalFailed + sweepFail
            if sweepDel > 0 or sweepFail > 0 then
                print(string.format("[CLEAR SIDE]   %-10s: deleted=%d, failed=%d", "Catch-All", sweepDel, sweepFail))
            end
        end
    end

    -- Re-check remaining units on side
    local remaining = 0
    local okFinal, finalSide = pcall(function()
        return VP_GetSide({ side = TARGET_SIDE })
    end)
    if okFinal and finalSide and type(finalSide.units) == "table" then
        remaining = #finalSide.units
    end

    print("------------------------------------------------------------------------------")
    if DRY_RUN then
        print(string.format("[CLEAR SIDE] Dry Run Complete for '%s': %d typed units matched (%d total on side).",
            TARGET_SIDE, totalPreview, remaining))
    else
        print(string.format("[CLEAR SIDE] Complete for '%s': deleted=%d, failed=%d, remaining=%d",
            TARGET_SIDE, totalDeleted, totalFailed, remaining))
    end
    print("==============================================================================")
end

ClearSideUnits()
