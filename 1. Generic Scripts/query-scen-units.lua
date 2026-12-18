-- ==============================================================================
-- ENTRE DOS TIERRAS (2028): COMPREHENSIVE SCENARIO UNIT & MISSION INVENTORY v5
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- PURPOSE:
--   All-sides scenario inventory exporter for the CMO Lua Console.
--   Prints structured, script-ready details for every side (unit names, GUIDs,
--   DBIDs, classes, base assignments, aircraft loadouts, damage state, missions,
--   groups, reference points, and side posture matrix) so automated mission and
--   event scripts can reference exact unit names/GUIDs without guesswork.
--
-- USAGE:
--   Run once in the CMO Lua Console. Adjust flags below as needed.
-- ==============================================================================

local TARGET_SIDES = {}                -- Empty {} = ALL sides via VP_GetSides(); or e.g. {"Spain", "Algeria"}
local SHOW_INDIVIDUAL_AIRCRAFT = false -- false = grouped by Base -> Class+Loadout+Mission with ALL Names [GUIDs]; true = 1 line per aircraft
local SHOW_GROUPED_FACILITIES = false  -- false = Groups + ungrouped standalone facilities only (skips 200+ composite base sub-parts)
local SHOW_HOSTED_BOATS = true         -- true = also list hosted RHIBs/LCMs/ROVs individually with GUIDs; false = inline ship summary only
local SHOW_MISSIONS_AND_RPS = true     -- true = list existing missions and reference points per side

-- ==============================================================================
-- SANDBOX-SAFE HELPERS (CMO_Intellisense-Clean, Zero rawget)
-- ==============================================================================
local function IsObject(v)
    local t = type(v)
    return t == "table" or t == "userdata"
end

---@param obj any
---@param fieldName string
---@param fallback any
local function SafeField(obj, fieldName, fallback)
    if obj == nil then return fallback end
    local ok, val = pcall(function() return obj[fieldName] end)
    if ok and val ~= nil and val ~= "" then
        return val
    end
    return fallback
end

local function GetUnitsByDomain(sideObj, unitType)
    local list = {}
    if sideObj == nil then return list end
    local ok, res = pcall(function() return sideObj:unitsBy(unitType) end)
    if ok and type(res) == "table" then
        list = res
    end
    return list
end

local function ResolveSidesList()
    local names = {}
    if #TARGET_SIDES > 0 then
        for _, sName in ipairs(TARGET_SIDES) do
            table.insert(names, tostring(sName))
        end
        return names
    end
    local ok, rawSides = pcall(VP_GetSides)
    if ok and type(rawSides) == "table" then
        for _, s in ipairs(rawSides) do
            local sName = IsObject(s) and SafeField(s, "name", nil) or tostring(s)
            if sName and sName ~= "" then
                table.insert(names, tostring(sName))
            end
        end
    end
    table.sort(names)
    return names
end

local function FormatCoords(u)
    local lat = tonumber(SafeField(u, "latitude", nil))
    local lon = tonumber(SafeField(u, "longitude", nil))
    if lat and lon then
        return string.format("%.4f, %.4f", lat, lon)
    end
    return "?, ?"
end

local function GetDamagePercentStr(u)
    local dmg = SafeField(u, "damage", nil)
    if not IsObject(dmg) then return "0%" end
    local startdp = tonumber(SafeField(dmg, "startdp", 0)) or 0
    local curdp = tonumber(SafeField(dmg, "dp", startdp)) or startdp
    if startdp <= 0 then return "0%" end
    local pct = math.floor(((startdp - curdp) / startdp) * 100 + 0.5)
    if pct < 0 then pct = 0 end
    if pct > 100 then pct = 100 end
    return string.format("%d%%", pct)
end

local function GetMissionName(u)
    local m = SafeField(u, "mission", nil)
    if IsObject(m) then
        return tostring(SafeField(m, "name", "-"))
    end
    return "-"
end

local function GetGroupName(u)
    local g = SafeField(u, "group", nil)
    if IsObject(g) then
        return tostring(SafeField(g, "name", "-"))
    elseif type(g) == "string" and g ~= "" then
        return g
    end
    return "-"
end

-- Resolves hosting base name cleanly:
--   - Airborne / Unbased -> "(Airborne / Unbased)"
--   - Hosted on Facility inside a Group (e.g. composite airbase hangar) -> Group name (e.g. "Bousfer AB (Oran)")
--   - Hosted on Single-Unit Airfield or Ship -> Base unit's own name (never fleet group name for ships)
local function ResolveBaseInfo(u)
    local b = SafeField(u, "base", nil)
    if b == nil then
        local hf = SafeField(u, "hostFacility", nil)
        if hf ~= nil then b = hf end
    end
    if b == nil then
        return "(Airborne / Unbased)", "?, ?", "-"
    end
    local bType = tostring(SafeField(b, "type", ""))
    if bType == "Facility" then
        local bg = SafeField(b, "group", nil)
        if IsObject(bg) then
            local bgName = SafeField(bg, "name", nil)
            if bgName then
                return tostring(bgName), FormatCoords(bg), tostring(SafeField(bg, "guid", "-"))
            end
        end
    end
    return tostring(SafeField(b, "name", "Unknown Base")), FormatCoords(b), tostring(SafeField(b, "guid", "-"))
end

local function ResolveLoadoutLabel(u)
    local loId = tonumber(SafeField(u, "loadoutdbid", 0)) or 0
    local loName = "Unknown Loadout"
    local okLo, lo = pcall(function() return ScenEdit_GetLoadout({ unitname = u.guid }) end)
    if okLo and IsObject(lo) then
        local dbidVal = tonumber(SafeField(lo, "dbid", loId))
        if dbidVal then loId = dbidVal end
        loName = tostring(SafeField(lo, "name", loName))
    end
    return string.format("%s (ID:%d)", loName, loId)
end

local function NaturalCompare(a, b)
    local pa, na = a:match("^(.-)#(%d+)$")
    local pb, nb = b:match("^(.-)#(%d+)$")
    if pa and pb and pa == pb then
        return tonumber(na) < tonumber(nb)
    end
    return a < b
end

-- ==============================================================================
-- POSTURE MATRIX & SIDE INSPECTION
-- ==============================================================================
local function PrintPostureMatrix(sideNames)
    if #sideNames < 2 then return end
    print("\n--- SIDE POSTURE MATRIX ---")
    for _, sA in ipairs(sideNames) do
        local parts = {}
        for _, sB in ipairs(sideNames) do
            if sA ~= sB then
                local ok, pos = pcall(ScenEdit_GetSidePosture, sA, sB)
                local pStr = (ok and pos) and tostring(pos) or "?"
                table.insert(parts, string.format("%s=%s", sB, pStr))
            end
        end
        print(string.format("  %-12s -> %s", sA, table.concat(parts, " | ")))
    end
end

local function InspectSide(sideName)
    local okS, sideObj = pcall(VP_GetSide, { side = sideName })
    if not okS or sideObj == nil then
        print(string.format("\n[SIDE '%s'] ERROR: Side not found.", sideName))
        return
    end

    local grpDescs = GetUnitsByDomain(sideObj, "Group")
    local shipDescs = GetUnitsByDomain(sideObj, "Ship")
    local subDescs = GetUnitsByDomain(sideObj, "Submarine")
    local airDescs = GetUnitsByDomain(sideObj, "Aircraft")
    local facDescs = GetUnitsByDomain(sideObj, "Facility")

    local missionsTbl = {}
    local rawMissions = SafeField(sideObj, "missions", {})
    if type(rawMissions) == "table" then
        for _, m in ipairs(rawMissions) do table.insert(missionsTbl, m) end
    end

    local rpTbl = {}
    local okRP, rawRPs = pcall(ScenEdit_GetReferencePoints, { side = sideName })
    if okRP and type(rawRPs) == "table" then
        rpTbl = rawRPs
    end

    -- Pre-fetch Ship & Submarine wrappers so we can classify deployed vs hosted craft
    local deployedNaval = {}
    local hostedBoatsByHostGuid = {}
    local hostedCraftCount = 0
    local hostedBoatRecords = {}

    local function collectVessel(desc, domainLabel)
        local okU, u = pcall(ScenEdit_GetUnit, { guid = desc.guid })
        if not okU or u == nil then return end
        local parentBase = SafeField(u, "base", nil)
        if parentBase ~= nil then
            hostedCraftCount = hostedCraftCount + 1
            local hostGuid = tostring(SafeField(parentBase, "guid", ""))
            local cls = tostring(SafeField(u, "classname", SafeField(u, "name", "?")))
            if hostGuid ~= "" then
                hostedBoatsByHostGuid[hostGuid] = hostedBoatsByHostGuid[hostGuid] or {}
                hostedBoatsByHostGuid[hostGuid][cls] = (hostedBoatsByHostGuid[hostGuid][cls] or 0) + 1
            end
            table.insert(hostedBoatRecords,
                { u = u, domain = domainLabel, hostName = tostring(SafeField(parentBase, "name", "?")) })
        else
            table.insert(deployedNaval, { u = u, domain = domainLabel })
        end
    end

    for _, d in ipairs(shipDescs) do collectVessel(d, "Ship") end
    for _, d in ipairs(subDescs) do collectVessel(d, "Sub") end

    -- Pre-fetch Facility wrappers so we know standalone vs grouped + aircraft counts
    local standaloneFacs = {}
    local groupedFacs = {}
    for _, d in ipairs(facDescs) do
        local okU, u = pcall(ScenEdit_GetUnit, { guid = d.guid })
        if okU and u ~= nil then
            local gName = GetGroupName(u)
            if gName ~= "-" then
                table.insert(groupedFacs, { u = u, grp = gName })
            else
                table.insert(standaloneFacs, u)
            end
        end
    end

    -- Pre-fetch Aircraft wrappers & index hosted aircraft count per host name
    local airRecords = {}
    local airborneCount, hostedAirCount = 0, 0
    local airCountByBaseName = {}
    for _, d in ipairs(airDescs) do
        local okU, u = pcall(ScenEdit_GetUnit, { guid = d.guid })
        if okU and u ~= nil then
            local baseName, baseCoords, baseGuid = ResolveBaseInfo(u)
            local cond = tostring(SafeField(u, "condition", "?"))
            local isHosted = (SafeField(u, "base", nil) ~= nil or SafeField(u, "hostFacility", nil) ~= nil)
            if isHosted then hostedAirCount = hostedAirCount + 1 else airborneCount = airborneCount + 1 end
            airCountByBaseName[baseName] = (airCountByBaseName[baseName] or 0) + 1
            table.insert(airRecords, {
                name = tostring(SafeField(u, "name", d.name or "?")),
                guid = tostring(u.guid),
                dbid = tonumber(SafeField(u, "dbid", 0)) or 0,
                classname = tostring(SafeField(u, "classname", "?")),
                baseName = baseName,
                baseCoords = baseCoords,
                baseGuid = baseGuid,
                loadout = ResolveLoadoutLabel(u),
                cond = cond,
                isHosted = isHosted,
                mission = GetMissionName(u),
            })
        end
    end

    print("\n==============================================================================")
    print(string.format("SIDE: %s | GUID: %s", sideName, tostring(SafeField(sideObj, "guid", "?"))))
    print(string.format(
        "Totals -> Groups: %d | Ships: %d | Subs: %d (Hosted Boats/ROVs: %d) | Aircraft: %d (Airborne: %d, Hosted: %d) | Facilities: %d (%d standalone, %d grouped) | Missions: %d | RPs: %d",
        #grpDescs, #shipDescs, #subDescs, hostedCraftCount, #airDescs, airborneCount, hostedAirCount,
        #facDescs, #standaloneFacs, #groupedFacs, #missionsTbl, #rpTbl
    ))
    print("==============================================================================")

    -- 1. Missions & Reference Points
    if SHOW_MISSIONS_AND_RPS then
        print(string.format("\n  [MISSIONS (%d)]", #missionsTbl))
        if #missionsTbl == 0 then
            print("    (none)")
        else
            table.sort(missionsTbl, function(a, b)
                return tostring(SafeField(a, "name", "")) < tostring(SafeField(b, "name", ""))
            end)
            for _, m in ipairs(missionsTbl) do
                local mUnits = SafeField(m, "unitlist", {})
                local uCnt = type(mUnits) == "table" and #mUnits or 0
                print(string.format("    %-32s | GUID: %s | Type: %-10s | Active: %-5s | Units: %d",
                    tostring(SafeField(m, "name", "?")),
                    tostring(SafeField(m, "guid", "?")),
                    tostring(SafeField(m, "type", "?")),
                    tostring(SafeField(m, "isactive", "?")),
                    uCnt))
            end
        end

        print(string.format("\n  [REFERENCE POINTS (%d)]", #rpTbl))
        if #rpTbl == 0 then
            print("    (none)")
        else
            table.sort(rpTbl, function(a, b)
                return tostring(SafeField(a, "name", "")) < tostring(SafeField(b, "name", ""))
            end)
            local limit = math.min(#rpTbl, 40)
            for i = 1, limit do
                local rp = rpTbl[i]
                print(string.format("    %-28s | GUID: %s | (%s)",
                    tostring(SafeField(rp, "name", "?")),
                    tostring(SafeField(rp, "guid", "?")),
                    FormatCoords(rp)))
            end
            if #rpTbl > limit then
                print(string.format("    ... (%d more reference points omitted)", #rpTbl - limit))
            end
        end
    end

    -- 2. Groups (Composite Airbases / Naval Bases / Ship Groups)
    if #grpDescs > 0 then
        print(string.format("\n  [GROUPS (%d)]", #grpDescs))
        local grpRows = {}
        for _, d in ipairs(grpDescs) do
            local okU, g = pcall(ScenEdit_GetUnit, { guid = d.guid })
            if okU and g ~= nil then
                local gName = tostring(SafeField(g, "name", d.name or "?"))
                local ulist = SafeField(g, "unitlist", {})
                local memCnt = type(ulist) == "table" and #ulist or 0
                table.insert(grpRows, {
                    name = gName,
                    guid = tostring(g.guid),
                    members = memCnt,
                    coords = FormatCoords(g),
                    mission = GetMissionName(g),
                    air = airCountByBaseName[gName] or 0,
                })
            end
        end
        table.sort(grpRows, function(a, b) return a.name < b.name end)
        for _, r in ipairs(grpRows) do
            print(string.format("    %-36s | GUID: %s | Members: %-3d | Air: %-3d | (%s) | Mission: %s",
                r.name, r.guid, r.members, r.air, r.coords, r.mission))
        end
    end

    -- 3. Ships & Submarines (Deployed Units + Inline Boats/Air Summary)
    if #deployedNaval > 0 then
        print(string.format("\n  [SHIPS & SUBMARINES (%d deployed, %d hosted craft)]", #deployedNaval, hostedCraftCount))
        table.sort(deployedNaval, function(a, b)
            if a.domain ~= b.domain then return a.domain < b.domain end
            return tostring(SafeField(a.u, "name", "")) < tostring(SafeField(b.u, "name", ""))
        end)
        for _, rec in ipairs(deployedNaval) do
            local u = rec.u
            local uName = tostring(SafeField(u, "name", "?"))
            local uGuid = tostring(u.guid)
            local boatParts = {}
            if hostedBoatsByHostGuid[uGuid] then
                for bCls, bCnt in pairs(hostedBoatsByHostGuid[uGuid]) do
                    table.insert(boatParts, string.format("%dx %s", bCnt, bCls))
                end
                table.sort(boatParts)
            end
            local boatStr = (#boatParts > 0) and table.concat(boatParts, ", ") or "-"
            local airCnt = airCountByBaseName[uName] or 0
            print(string.format(
                "    [%-4s] %-28s | GUID: %s | DBID: %-4d | %-34s | Grp: %-14s | (%s) | Dmg: %-4s | Air: %-2d | Boats: %-20s | Mission: %s",
                rec.domain, uName, uGuid, tonumber(SafeField(u, "dbid", 0)) or 0,
                tostring(SafeField(u, "classname", "?")),
                GetGroupName(u), FormatCoords(u), GetDamagePercentStr(u),
                airCnt, boatStr, GetMissionName(u)))
        end
    end

    if SHOW_HOSTED_BOATS and #hostedBoatRecords > 0 then
        print(string.format("\n  [HOSTED BOATS / ROVs (%d)]", #hostedBoatRecords))
        table.sort(hostedBoatRecords, function(a, b)
            return NaturalCompare(tostring(SafeField(a.u, "name", "")), tostring(SafeField(b.u, "name", "")))
        end)
        for _, hb in ipairs(hostedBoatRecords) do
            local u = hb.u
            print(string.format("    [%-4s] %-28s | GUID: %s | DBID: %-4d | %-26s | Host: %s",
                hb.domain, tostring(SafeField(u, "name", "?")), tostring(u.guid),
                tonumber(SafeField(u, "dbid", 0)) or 0,
                tostring(SafeField(u, "classname", "?")), hb.hostName))
        end
    end

    -- 4. Aircraft (Grouped by Base -> Class + Loadout + Mission, or Flat List)
    if #airRecords > 0 then
        print(string.format("\n  [AIRCRAFT (%d total: %d Airborne, %d Hosted)]", #airRecords, airborneCount,
            hostedAirCount))
        if SHOW_INDIVIDUAL_AIRCRAFT then
            table.sort(airRecords, function(a, b)
                if a.baseName ~= b.baseName then return a.baseName < b.baseName end
                return NaturalCompare(a.name, b.name)
            end)
            for _, a in ipairs(airRecords) do
                print(string.format(
                    "    %-30s | GUID: %s | DBID: %-4d | %-30s | Base: %-26s | Loadout: %-46s | Cond: %-10s | Mission: %s",
                    a.name, a.guid, a.dbid, a.classname, a.baseName, a.loadout, a.cond, a.mission))
            end
        else
            local byBase = {}
            local baseOrder = {}
            for _, a in ipairs(airRecords) do
                if not byBase[a.baseName] then
                    byBase[a.baseName] = { coords = a.baseCoords, guid = a.baseGuid, buckets = {}, bucketOrder = {}, total = 0 }
                    table.insert(baseOrder, a.baseName)
                end
                local bEntry = byBase[a.baseName]
                bEntry.total = bEntry.total + 1
                local bKey = string.format("%s|%d|%s|%s", a.classname, a.dbid, a.loadout, a.mission)
                if not bEntry.buckets[bKey] then
                    bEntry.buckets[bKey] = {
                        classname = a.classname,
                        dbid = a.dbid,
                        loadout = a.loadout,
                        mission = a.mission,
                        airborne = 0,
                        hosted = 0,
                        units = {},
                    }
                    table.insert(bEntry.bucketOrder, bKey)
                end
                local bk = bEntry.buckets[bKey]
                if a.isHosted then bk.hosted = bk.hosted + 1 else bk.airborne = bk.airborne + 1 end
                table.insert(bk.units, { name = a.name, guid = a.guid })
            end

            table.sort(baseOrder)
            for _, bName in ipairs(baseOrder) do
                local bEntry = byBase[bName]
                print(string.format("\n    BASE: %s | GUID: %s | (%s) — %d aircraft", bName, bEntry.guid, bEntry.coords,
                    bEntry.total))
                table.sort(bEntry.bucketOrder)
                for _, bKey in ipairs(bEntry.bucketOrder) do
                    local bk = bEntry.buckets[bKey]
                    table.sort(bk.units, function(x, y) return NaturalCompare(x.name, y.name) end)
                    local unitParts = {}
                    for _, uInfo in ipairs(bk.units) do
                        table.insert(unitParts, string.format("%s [%s]", uInfo.name, uInfo.guid))
                    end
                    print(string.format(
                        "      x%-2d | DBID %-4d | %-34s | Loadout: %-48s | Air:%d Host:%d | Mission: %s",
                        #bk.units, bk.dbid, bk.classname, bk.loadout, bk.airborne, bk.hosted, bk.mission))
                    print("           Units: " .. table.concat(unitParts, ", "))
                end
            end
        end
    end

    -- 5. Standalone Facilities (Single-Unit Airfields, SAMs, SSMs, Coastal Batteries, Radars, Ground)
    if #standaloneFacs > 0 then
        print(string.format("\n  [STANDALONE FACILITIES (%d)]", #standaloneFacs))
        table.sort(standaloneFacs, function(a, b)
            local ca = tostring(SafeField(a, "category", "?"))
            local cb = tostring(SafeField(b, "category", "?"))
            if ca ~= cb then return ca < cb end
            return tostring(SafeField(a, "name", "")) < tostring(SafeField(b, "name", ""))
        end)
        for _, f in ipairs(standaloneFacs) do
            local fName = tostring(SafeField(f, "name", "?"))
            local airStr = (airCountByBaseName[fName] and airCountByBaseName[fName] > 0)
                and string.format(" | Air: %d", airCountByBaseName[fName])
                or ""
            print(string.format(
                "    %-36s | GUID: %s | DBID: %-4d | %-36s | Cat: %-16s | (%s) | Dmg: %-4s | Mission: %s%s",
                fName, tostring(f.guid), tonumber(SafeField(f, "dbid", 0)) or 0,
                tostring(SafeField(f, "classname", "?")),
                tostring(SafeField(f, "category", "?")),
                FormatCoords(f), GetDamagePercentStr(f), GetMissionName(f), airStr))
        end
    end

    if SHOW_GROUPED_FACILITIES and #groupedFacs > 0 then
        print(string.format("\n  [GROUPED FACILITIES (%d)]", #groupedFacs))
        table.sort(groupedFacs, function(a, b)
            if a.grp ~= b.grp then return a.grp < b.grp end
            return tostring(SafeField(a.u, "name", "")) < tostring(SafeField(b.u, "name", ""))
        end)
        for _, gf in ipairs(groupedFacs) do
            local f = gf.u
            print(string.format("    [%s] %-36s | GUID: %s | DBID: %-4d | (%s)",
                gf.grp, tostring(SafeField(f, "name", "?")), tostring(f.guid),
                tonumber(SafeField(f, "dbid", 0)) or 0, FormatCoords(f)))
        end
    end
end

-- ==============================================================================
-- EXECUTION
-- ==============================================================================
local sideNames = ResolveSidesList()

print("==============================================================================")
print(string.format("[QUERY-SCEN-UNITS v5] Scanning %d side(s): %s", #sideNames, table.concat(sideNames, ", ")))
print("==============================================================================")

PrintPostureMatrix(sideNames)

for _, sideName in ipairs(sideNames) do
    InspectSide(sideName)
end

print("\n==============================================================================")
print("[QUERY-SCEN-UNITS v5] Complete.")
print("==============================================================================")
