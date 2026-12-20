-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) — SPAIN NPC UNIT & GROUP QUERY v2
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- One-shot CMO Lua Console helper to inspect all units, groups, bases,
-- embarked/hosted units, and airborne flights on side "Spain NPC" before the
-- T+85m transfer. Change TARGET_SIDE below to inspect any other side.
-- ==============================================================================

local TARGET_SIDE = "Spain NPC"

local function Safe(obj, field, fallback)
    if obj == nil then return fallback end
    local ok, v = pcall(function() return obj[field] end)
    if ok and v ~= nil and v ~= "" then return v end
    return fallback
end

local function CountHosted(u, expectedSide)
    local ac, bt, crossSide = 0, 0, 0
    local seen = {}
    for _, fld in ipairs({ "hostedUnits", "embarkedUnits" }) do
        local c = Safe(u, fld, nil)
        if type(c) == "table" then
            local aList = c.Aircraft or c.aircraft
            local bList = c.Boats or c.boats
            if type(aList) == "table" then ac = math.max(ac, #aList) end
            if type(bList) == "table" then bt = math.max(bt, #bList) end
            if expectedSide then
                for _, list in ipairs({ aList, bList }) do
                    if type(list) == "table" then
                        for _, cg in ipairs(list) do
                            if type(cg) == "string" and not seen[cg] then
                                seen[cg] = true
                                local okC, cu = pcall(ScenEdit_GetUnit, { guid = cg })
                                if okC and cu ~= nil and tostring(Safe(cu, "side", "")) ~= expectedSide then
                                    crossSide = crossSide + 1
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return ac, bt, crossSide
end

local function UnitsByDomain(sideObj, domain)
    local ok, res = pcall(function() return sideObj:unitsBy(domain) end)
    if ok and type(res) == "table" then return res end
    return {}
end

local function PrintGrouped(title, items)
    print("\n--- " .. title .. " (" .. #items .. ") ---")
    local groups, stand = {}, {}
    local gOrder = {}
    for _, it in ipairs(items) do
        if it.group ~= "" then
            if not groups[it.group] then
                groups[it.group] = {}
                table.insert(gOrder, it.group)
            end
            table.insert(groups[it.group], it)
        else
            table.insert(stand, it)
        end
    end
    table.sort(gOrder)
    for _, gName in ipairs(gOrder) do
        print("  GROUP '" .. gName .. "' (" .. #groups[gName] .. "):")
        for _, it in ipairs(groups[gName]) do
            print("    - " .. it.line)
        end
    end
    if #stand > 0 then
        print("  STANDALONE (" .. #stand .. "):")
        for _, it in ipairs(stand) do
            print("    - " .. it.line)
        end
    end
end

local okS, sideObj = pcall(VP_GetSide, { side = TARGET_SIDE })
if not okS or sideObj == nil then
    print("[QUERY] Side '" .. TARGET_SIDE .. "' not found.")
    return
end

local facs  = UnitsByDomain(sideObj, "Facility")
local ships = UnitsByDomain(sideObj, "Ship")
local subs  = UnitsByDomain(sideObj, "Submarine")
local airs  = UnitsByDomain(sideObj, "Aircraft")

print("==============================================================================")
print(string.format("[QUERY] Side='%s' | Facilities=%d | Ships=%d | Subs=%d | Aircraft=%d",
    TARGET_SIDE, #facs, #ships, #subs, #airs))
print("==============================================================================")

local shipRows, subRows, facRows = {}, {}, {}
local totalCrossSideChildren = 0
for _, d in ipairs(ships) do
    local okU, u = pcall(ScenEdit_GetUnit, { guid = d.guid })
    if okU and u ~= nil and Safe(u, "hostFacility", nil) == nil then
        local g = Safe(u, "group", nil)
        local m = Safe(u, "mission", nil)
        local ac, bt, xSide = CountHosted(u, TARGET_SIDE)
        totalCrossSideChildren = totalCrossSideChildren + xSide
        local xWarn = (xSide > 0) and string.format(" [WRONG_SIDE=%d]", xSide) or ""
        table.insert(shipRows, {
            group = g and tostring(Safe(g, "name", "")) or "",
            line  = string.format("%s [DBID %s] | ac=%d, boats=%d | msn='%s'%s",
                tostring(Safe(u, "name", d.name)), tostring(Safe(u, "dbid", "?")), ac, bt,
                m and tostring(Safe(m, "name", "")) or "", xWarn),
        })
    end
end

for _, d in ipairs(subs) do
    local okU, u = pcall(ScenEdit_GetUnit, { guid = d.guid })
    if okU and u ~= nil and Safe(u, "hostFacility", nil) == nil then
        local g = Safe(u, "group", nil)
        local m = Safe(u, "mission", nil)
        table.insert(subRows, {
            group = g and tostring(Safe(g, "name", "")) or "",
            line  = string.format("%s [DBID %s] | msn='%s'",
                tostring(Safe(u, "name", d.name)), tostring(Safe(u, "dbid", "?")),
                m and tostring(Safe(m, "name", "")) or ""),
        })
    end
end

for _, d in ipairs(facs) do
    local okU, u = pcall(ScenEdit_GetUnit, { guid = d.guid })
    if okU and u ~= nil then
        local g = Safe(u, "group", nil)
        local ac, _, xSide = CountHosted(u, TARGET_SIDE)
        totalCrossSideChildren = totalCrossSideChildren + xSide
        local xWarn = (xSide > 0) and string.format(" [WRONG_SIDE=%d]", xSide) or ""
        table.insert(facRows, {
            group = g and tostring(Safe(g, "name", "")) or "",
            line  = string.format("%s [DBID %s] | ac=%d%s",
                tostring(Safe(u, "name", d.name)), tostring(Safe(u, "dbid", "?")), ac, xWarn),
        })
    end
end

PrintGrouped("SHIPS (UNHOSTED)", shipRows)
PrintGrouped("SUBMARINES (UNHOSTED)", subRows)
PrintGrouped("FACILITIES / AIRBASES", facRows)

local airborne, parkedByHost, hostOrder = {}, {}, {}
for _, d in ipairs(airs) do
    local okU, u = pcall(ScenEdit_GetUnit, { guid = d.guid })
    if okU and u ~= nil then
        local h = Safe(u, "hostFacility", nil)
        local b = Safe(u, "base", nil)
        local bName = b and tostring(Safe(b, "name", "?")) or "none"
        if h == nil then
            local m = Safe(u, "mission", nil)
            local g = Safe(u, "group", nil)
            table.insert(airborne, string.format("%s | grp='%s' | base='%s' | msn='%s' | cond=%s",
                tostring(Safe(u, "name", d.name)),
                g and tostring(Safe(g, "name", "")) or "",
                bName,
                m and tostring(Safe(m, "name", "")) or "",
                tostring(Safe(u, "condition", "?"))))
        else
            -- Use u.base.name (real Ship/Airbase unit), NOT u.hostFacility.name (internal Hangar component)
            if not parkedByHost[bName] then
                parkedByHost[bName] = 0
                table.insert(hostOrder, bName)
            end
            parkedByHost[bName] = parkedByHost[bName] + 1
        end
    end
end

table.sort(hostOrder)
print("\n--- AIRCRAFT: AIRBORNE (" .. #airborne .. ") ---")
for _, line in ipairs(airborne) do print("  - " .. line) end
print("\n--- AIRCRAFT: PARKED / HOSTED BY BASE (" .. #hostOrder .. " hosts) ---")
for _, hName in ipairs(hostOrder) do
    print(string.format("  - %-36s : %d", hName, parkedByHost[hName]))
end
if totalCrossSideChildren > 0 then
    print(string.format(
        "\n[WARNING] %d nested hosted unit(s) inside '%s' still belong to a DIFFERENT side! Run sync-spain-npc-nested.lua in Edit Mode.",
        totalCrossSideChildren, TARGET_SIDE))
end
print("==============================================================================")
