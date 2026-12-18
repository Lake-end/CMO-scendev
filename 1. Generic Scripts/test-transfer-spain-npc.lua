-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) — CONSOLE TEST: SPAIN NPC -> SPAIN TRANSFER v1
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Purpose:
--   Standalone paste-ready CMO Lua Console test harness executing the exact
--   6-phase ApplySideTransfer() engine from scen-escalation.lua (v8).
--   Prints full BEFORE and AFTER domain/group/hosted inventories for both
--   "Spain" and "Spain NPC" so you can verify every nested aircraft, boat, ROV,
--   naval task group, and airborne flight survives cleanly.
--
-- IMPORTANT:
--   Do NOT save the .scen after running this test! Reload your saved .scen
--   once you confirm "Spain NPC" reaches 0/0/0/0 and "Spain" matches pre-split.
-- ==============================================================================

local FROM_SIDE = "Spain NPC"
local TO_SIDE   = "Spain"

local function SafeField(obj, fieldName, fallback)
    if obj == nil then return fallback end
    local ok, val = pcall(function() return obj[fieldName] end)
    if ok and val ~= nil and val ~= "" then return val end
    return fallback
end

local function CollectSideGuids(sideObj)
    local guids = {}
    local seen = {}
    local function pushGuid(g)
        if type(g) == "string" and g ~= "" and not seen[g] then
            seen[g] = true
            table.insert(guids, g)
        end
    end

    for _, domain in ipairs({ "Facility", "Ship", "Submarine", "Aircraft" }) do
        local okD, list = pcall(function() return sideObj:unitsBy(domain) end)
        if okD and type(list) == "table" then
            for _, item in ipairs(list) do
                if type(item) == "table" then pushGuid(item.guid) end
            end
        end
    end

    local rawUnits = SafeField(sideObj, "units", nil)
    if type(rawUnits) == "table" then
        for _, item in ipairs(rawUnits) do
            if type(item) == "table" then pushGuid(item.guid) end
        end
        for _, bucket in pairs(rawUnits) do
            if type(bucket) == "table" then
                if bucket.guid then
                    pushGuid(bucket.guid)
                else
                    for _, item in ipairs(bucket) do
                        if type(item) == "table" then pushGuid(item.guid) end
                    end
                end
            end
        end
    end
    return guids
end

local function SummarizeSide(sideName)
    local okS, sObj = pcall(VP_GetSide, { side = sideName })
    if not okS or sObj == nil then
        print("  [SUMMARY] Side '" .. sideName .. "' not found.")
        return
    end
    local counts = { Facility = 0, Ship = 0, Submarine = 0, Aircraft = 0 }
    for d in pairs(counts) do
        local okD, list = pcall(function() return sObj:unitsBy(d) end)
        counts[d] = (okD and type(list) == "table") and #list or 0
    end
    print(string.format("  Side='%s' | Facilities=%d | Ships=%d | Subs=%d | Aircraft=%d",
        sideName, counts.Facility, counts.Ship, counts.Submarine, counts.Aircraft))

    local groups = {}
    local gOrder = {}
    for _, g in ipairs(CollectSideGuids(sObj)) do
        local okU, u = pcall(ScenEdit_GetUnit, { guid = g })
        if okU and u ~= nil and SafeField(u, "hostFacility", nil) == nil then
            local grp = SafeField(u, "group", nil)
            local gName = grp and tostring(SafeField(grp, "name", "")) or ""
            if gName ~= "" then
                if not groups[gName] then
                    groups[gName] = 0
                    table.insert(gOrder, gName)
                end
                groups[gName] = groups[gName] + 1
            end
        end
    end
    table.sort(gOrder)
    if #gOrder > 0 then
        local parts = {}
        for _, gName in ipairs(gOrder) do
            table.insert(parts, string.format("%s (%d)", gName, groups[gName]))
        end
        print("    Groups [" .. #gOrder .. "]: " .. table.concat(parts, ", "))
    end
end

local function TransferUnitGuid(guid, fromSide, toSide)
    local okU, u = pcall(ScenEdit_GetUnit, { guid = guid })
    if not okU or u == nil then return false end
    local curSide = tostring(SafeField(u, "side", fromSide))
    if curSide == toSide then
        return true
    end
    local ok1, res1 = pcall(ScenEdit_SetUnitSide, { side = curSide, guid = guid, newside = toSide })
    if not (ok1 and res1) then
        pcall(ScenEdit_SetUnitSide, {
            side     = curSide,
            unitname = tostring(SafeField(u, "name", guid)),
            newside  = toSide,
        })
    end
    local okCheck, uAfter = pcall(ScenEdit_GetUnit, { guid = guid })
    return (okCheck and uAfter ~= nil and tostring(SafeField(uAfter, "side", "")) == toSide)
end

local function RunTransferTest(fromSide, toSide)
    print("==============================================================================")
    print(string.format("[TRANSFER TEST] %s -> %s", fromSide, toSide))
    print("==============================================================================")
    print("BEFORE:")
    SummarizeSide(fromSide)
    SummarizeSide(toSide)

    local okF, fromObj = pcall(VP_GetSide, { side = fromSide })
    local okT, toObj   = pcall(VP_GetSide, { side = toSide })
    if not okF or fromObj == nil or not okT or toObj == nil then
        print("[TRANSFER TEST] ERROR: Missing side.")
        return
    end

    -- Phase 1: Snapshot all units, groups, bases, and nested hosted/embarked children
    local initialGuids = CollectSideGuids(fromObj)
    local records = {}
    local byGuid  = {}
    local queue   = {}

    local function enqueueChild(childGuid, parentGuid)
        if type(childGuid) ~= "string" or childGuid == "" then return end
        local existing = byGuid[childGuid]
        if existing then
            existing.isHosted = true
            if not existing.parentGuid or existing.parentGuid == "" then
                existing.parentGuid = parentGuid
            end
            return
        end
        table.insert(queue, { guid = childGuid, parentGuid = parentGuid, fromParent = true })
    end

    local function inspectChildren(u, parentGuid)
        for _, field in ipairs({ "hostedUnits", "embarkedUnits" }) do
            local container = SafeField(u, field, nil)
            if type(container) == "table" then
                for _, subKey in ipairs({ "Aircraft", "Boats", "aircraft", "boats" }) do
                    local subList = container[subKey]
                    if type(subList) == "table" then
                        for _, childGuid in ipairs(subList) do
                            enqueueChild(childGuid, parentGuid)
                        end
                    end
                end
                for _, entry in ipairs(container) do
                    if type(entry) == "string" then
                        enqueueChild(entry, parentGuid)
                    elseif type(entry) == "table" and entry.guid then
                        enqueueChild(entry.guid, parentGuid)
                    end
                end
            end
        end
    end

    for _, g in ipairs(initialGuids) do
        table.insert(queue, { guid = g })
    end

    local idx = 1
    while idx <= #queue do
        local item = queue[idx]
        idx = idx + 1
        if not byGuid[item.guid] then
            local okU, u = pcall(ScenEdit_GetUnit, { guid = item.guid })
            if okU and u ~= nil then
                local utype = tostring(SafeField(u, "type", ""))
                if utype ~= "Group" then
                    local gObj = SafeField(u, "group", nil)
                    local bObj = SafeField(u, "base", nil)
                    local hObj = SafeField(u, "hostFacility", nil)
                    local gName = (gObj ~= nil) and tostring(SafeField(gObj, "name", "")) or ""
                    local gLead = (gObj ~= nil) and (tostring(SafeField(gObj, "lead", "")) == tostring(item.guid)) or false
                    local bGuid = (bObj ~= nil) and tostring(SafeField(bObj, "guid", "")) or nil
                    local rec = {
                        guid        = tostring(u.guid),
                        name        = tostring(SafeField(u, "name", item.guid)),
                        utype       = utype,
                        groupName   = gName,
                        isGroupLead = gLead,
                        isHosted    = (hObj ~= nil) or (item.fromParent == true),
                        parentGuid  = (bGuid and bGuid ~= "") and bGuid or item.parentGuid,
                    }
                    byGuid[rec.guid] = rec
                    table.insert(records, rec)
                    inspectChildren(u, rec.guid)
                end
            end
        end
    end

    -- Phase 2 & 3: Transfer host platforms first (Facility -> Ship -> Submarine), then Aircraft & others
    local counts = { Facility = 0, Ship = 0, Submarine = 0, Aircraft = 0, Other = 0 }
    local function countMoved(utype)
        if counts[utype] ~= nil then
            counts[utype] = counts[utype] + 1
        else
            counts.Other = counts.Other + 1
        end
    end

    for _, phaseType in ipairs({ "Facility", "Ship", "Submarine" }) do
        for _, rec in ipairs(records) do
            if rec.utype == phaseType then
                if TransferUnitGuid(rec.guid, fromSide, toSide) then
                    countMoved(rec.utype)
                end
            end
        end
    end

    for _, rec in ipairs(records) do
        if rec.utype ~= "Facility" and rec.utype ~= "Ship" and rec.utype ~= "Submarine" then
            if TransferUnitGuid(rec.guid, fromSide, toSide) then
                countMoved(rec.utype)
            end
        end
    end

    -- Phase 4: Re-host any dislodged embarked/hosted units & restore home bases (for airborne flights)
    local reHosted = 0
    local baseRestored = 0
    for _, rec in ipairs(records) do
        local okU, u = pcall(ScenEdit_GetUnit, { guid = rec.guid })
        if okU and u ~= nil then
            if rec.isHosted and rec.parentGuid and rec.parentGuid ~= "" and SafeField(u, "hostFacility", nil) == nil then
                local okH = pcall(ScenEdit_HostUnitToParent, {
                    HostedUnitNameOrID   = rec.guid,
                    SelectedHostNameOrID = rec.parentGuid,
                })
                if okH then reHosted = reHosted + 1 end
            elseif (not rec.isHosted) and rec.parentGuid and rec.parentGuid ~= "" and SafeField(u, "base", nil) == nil then
                local okB = pcall(ScenEdit_SetUnit, { guid = rec.guid, base = rec.parentGuid })
                if okB then baseRestored = baseRestored + 1 end
            end
        end
    end

    -- Phase 5: Rebuild groups (naval Task Forces, composite bases, airborne flights)
    local groupsMap = {}
    local groupOrder = {}
    for _, rec in ipairs(records) do
        if rec.groupName ~= "" and not rec.isHosted then
            if not groupsMap[rec.groupName] then
                groupsMap[rec.groupName] = {}
                table.insert(groupOrder, rec.groupName)
            end
            table.insert(groupsMap[rec.groupName], rec)
        end
    end

    local groupsRestored = 0
    for _, gName in ipairs(groupOrder) do
        local members = groupsMap[gName]
        table.sort(members, function(a, b)
            if a.isGroupLead ~= b.isGroupLead then return a.isGroupLead end
            return a.name < b.name
        end)
        local restoredAny = false
        for _, m in ipairs(members) do
            local okG = pcall(ScenEdit_SetUnit, { guid = m.guid, group = gName })
            if okG then restoredAny = true end
        end
        if restoredAny then groupsRestored = groupsRestored + 1 end
    end

    -- Phase 6: Final sweep for any stragglers still on fromSide
    local stragglers = 0
    local okF2, fromObjAfter = pcall(VP_GetSide, { side = fromSide })
    if okF2 and fromObjAfter ~= nil then
        for _, g in ipairs(CollectSideGuids(fromObjAfter)) do
            if not byGuid[g] then
                local okU, u = pcall(ScenEdit_GetUnit, { guid = g })
                if okU and u ~= nil and tostring(SafeField(u, "type", "")) ~= "Group" then
                    if TransferUnitGuid(g, fromSide, toSide) then
                        stragglers = stragglers + 1
                    end
                end
            end
        end
    end

    print(string.format(
        "\nTRANSFER RESULT: Facilities=%d, Ships=%d, Subs=%d, Aircraft=%d, Other=%d | ReHosted=%d, BaseRestored=%d, Groups=%d, Stragglers=%d",
        counts.Facility, counts.Ship, counts.Submarine, counts.Aircraft, counts.Other,
        reHosted, baseRestored, groupsRestored, stragglers))

    print("\nAFTER:")
    SummarizeSide(fromSide)
    SummarizeSide(toSide)
    print("==============================================================================")
    print("REMINDER: Do NOT save .scen after this test — reload your pre-test .scen!")
    print("==============================================================================")
end

RunTransferTest(FROM_SIDE, TO_SIDE)
