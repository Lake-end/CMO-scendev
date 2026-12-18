-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) — SYNC NESTED HOSTED UNITS TO SPAIN NPC v1
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Why this exists:
--   When you move a Ship, Submarine, or Airbase from "Spain" to "Spain NPC" in
--   the CMO Scenario Editor, CMO leaves embarked aircraft, docked RHIBs/LCMs,
--   and docked ROVs still owned by "Spain"!
--
-- Usage (Run ONCE in Edit Mode after splitting units to "Spain NPC"):
--   1. Run this script in the CMO Lua Console.
--   2. Run query-spain-npc-units.lua (v2) to verify "Spain NPC" now owns all
--      embarked aircraft, boats, and ROVs with 0 cross-side mismatches.
--   3. SAVE your .scen file!
-- ==============================================================================

local TARGET_SIDE = "Spain NPC"

local function Safe(obj, field, fallback)
    if obj == nil then return fallback end
    local ok, v = pcall(function() return obj[field] end)
    if ok and v ~= nil and v ~= "" then return v end
    return fallback
end

local function CollectHostGuids(sideObj)
    local guids, seen = {}, {}
    for _, domain in ipairs({ "Facility", "Ship", "Submarine" }) do
        local okD, list = pcall(function() return sideObj:unitsBy(domain) end)
        if okD and type(list) == "table" then
            for _, item in ipairs(list) do
                if type(item) == "table" and type(item.guid) == "string" and not seen[item.guid] then
                    seen[item.guid] = true
                    table.insert(guids, item.guid)
                end
            end
        end
    end
    return guids
end

local function RunSync()
    local okS, sideObj = pcall(VP_GetSide, { side = TARGET_SIDE })
    if not okS or sideObj == nil then
        print("[SYNC NESTED v1] ERROR: Side '" .. TARGET_SIDE .. "' not found.")
        return
    end

    -- Collect hosted children recursively via BFS so multi-level hosts are caught too
    local queue = {}
    local visitedHosts = {}
    local childRecords = {}
    local seenChildren = {}

    for _, g in ipairs(CollectHostGuids(sideObj)) do
        table.insert(queue, g)
    end

    local function pushChild(childGuid, parentGuid)
        if type(childGuid) ~= "string" or childGuid == "" then return end
        if not seenChildren[childGuid] then
            seenChildren[childGuid] = true
            table.insert(childRecords, { guid = childGuid, parentGuid = parentGuid })
        end
        if not visitedHosts[childGuid] then
            table.insert(queue, childGuid)
        end
    end

    local idx = 1
    while idx <= #queue do
        local hostGuid = queue[idx]
        idx = idx + 1
        if not visitedHosts[hostGuid] then
            visitedHosts[hostGuid] = true
            local okU, u = pcall(ScenEdit_GetUnit, { guid = hostGuid })
            if okU and u ~= nil then
                for _, fld in ipairs({ "hostedUnits", "embarkedUnits" }) do
                    local c = Safe(u, fld, nil)
                    if type(c) == "table" then
                        for _, subKey in ipairs({ "Aircraft", "Boats", "aircraft", "boats" }) do
                            local sub = c[subKey]
                            if type(sub) == "table" then
                                for _, cg in ipairs(sub) do pushChild(cg, hostGuid) end
                            end
                        end
                        for _, entry in ipairs(c) do
                            if type(entry) == "string" then
                                pushChild(entry, hostGuid)
                            elseif type(entry) == "table" and entry.guid then
                                pushChild(entry.guid, hostGuid)
                            end
                        end
                    end
                end
            end
        end
    end

    local counts = { Aircraft = 0, Ship = 0, Submarine = 0, Other = 0, AlreadySynced = 0, ReHosted = 0, Failed = 0 }
    for _, ch in ipairs(childRecords) do
        local okC, cu = pcall(ScenEdit_GetUnit, { guid = ch.guid })
        if okC and cu ~= nil then
            local curSide = tostring(Safe(cu, "side", ""))
            local ctype   = tostring(Safe(cu, "type", ""))
            local cname   = tostring(Safe(cu, "name", ch.guid))
            if curSide == TARGET_SIDE then
                counts.AlreadySynced = counts.AlreadySynced + 1
            else
                local ok1, res1 = pcall(ScenEdit_SetUnitSide, {
                    side    = curSide,
                    guid    = ch.guid,
                    newside = TARGET_SIDE,
                })
                if not (ok1 and res1) then
                    pcall(ScenEdit_SetUnitSide, {
                        side     = curSide,
                        unitname = cname,
                        newside  = TARGET_SIDE,
                    })
                end
                local okAfter, cuAfter = pcall(ScenEdit_GetUnit, { guid = ch.guid })
                if okAfter and cuAfter ~= nil and tostring(Safe(cuAfter, "side", "")) == TARGET_SIDE then
                    if counts[ctype] ~= nil then
                        counts[ctype] = counts[ctype] + 1
                    else
                        counts.Other = counts.Other + 1
                    end
                    if Safe(cuAfter, "hostFacility", nil) == nil then
                        local okH = pcall(ScenEdit_HostUnitToParent, {
                            HostedUnitNameOrID   = ch.guid,
                            SelectedHostNameOrID = ch.parentGuid,
                        })
                        if okH then counts.ReHosted = counts.ReHosted + 1 end
                    end
                else
                    counts.Failed = counts.Failed + 1
                    print("[SYNC NESTED v1] WARNING: Failed to sync nested unit '" .. cname .. "' from '" .. curSide .. "'")
                end
            end
        end
    end

    print("==============================================================================")
    print(string.format("[SYNC NESTED v1] Synced nested children to '%s': Aircraft=%d | Boats=%d | Subs/ROVs=%d | Other=%d",
        TARGET_SIDE, counts.Aircraft, counts.Ship, counts.Submarine, counts.Other))
    print(string.format("  AlreadySynced=%d | ReHosted=%d | Failed=%d (Total scanned=%d)",
        counts.AlreadySynced, counts.ReHosted, counts.Failed, #childRecords))
    print("==============================================================================")
end

RunSync()
