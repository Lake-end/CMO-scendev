-- ==============================================================================
-- CONVOY 2028: NATO SIDE UNIT INVENTORY QUERY v2
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- PURPOSE:
-- Fast, one-shot diagnostic script for the CMO Lua Console.
-- Scans the target side ("NATO" by default, or change TARGET_SIDE to "NATO-NPC")
-- using native sideObj:unitsBy(...) (zero full-side wrapper storms) and prints:
--   1. Domain totals (Ship, Aircraft, Submarine, Facility)
--   2. Grouped unit classes, DBIDs, counts, and sample unit names
--   3. Aircraft airborne vs hosted counts and loadout info
--   4. Exact NSAP v2 role classification audit (DBID map + keyword fallback)
--
-- USAGE:
-- Run ONCE in the CMO Lua Console to inspect all unit names/classes and verify
-- NSAP's DBID role mapping and fallback keywords.
-- ==============================================================================

local TARGET_SIDE = "NATO"
local INCLUDE_FACILITIES = false -- Set true if you also want base/ground facility classes listed

-- Exact DBID role map synchronized with nsap-engine.lua v2
local NSAP_AIRCRAFT_DBID_ROLES = {
    -- MPA_ASW: Long-range maritime patrol + airborne ASW
    [6779] = "MPA_ASW", -- P-8A Poseidon (Canada)
    [4709] = "MPA_ASW", -- P-8A Poseidon (Norway)
    [5097] = "MPA_ASW", -- P-8A Poseidon (Germany)
    [4940] = "MPA_ASW", -- Poseidon MRA.1 [P-8A] (UK)
    [4249] = "MPA_ASW", -- BR.1150 Atlantique 2
    [4834] = "MPA_ASW", -- P-3C Orion CUP+

    -- MPA: Long-range AEW & maritime ISR MALE UAVs
    [1626] = "MPA", -- E-3A Sentry
    [4941] = "MPA", -- E-7A Wedgetail [AEW Mk1]
    [4110] = "MPA", -- Merlin ASaC.5 [Crowsnest]
    [5897] = "MPA", -- MQ-9B Guardian UAV
    [5211] = "MPA", -- European MALE RPAS

    -- ASW: Shipboard ASW helicopters
    [2779] = "ASW", -- CH-148 Cyclone [H-92]
    [3336] = "ASW", -- Merlin HM.2
    [7294] = "ASW", -- NH90 NFH [SH-90A]
    [656]  = "ASW", -- NH90 NFH
    [4229] = "ASW", -- NH90 NFH [Caiman Marine]
    [652]  = "ASW", -- NH90 NFH [Caiman Marine]
    [5641] = "ASW", -- NH90 NFH [Sea Tiger]
    [509]  = "ASW", -- Lynx Mk95
    [6682] = "ASW", -- MH-60R Seahawk
    [6994] = "ASW", -- MH-60R Seahawk
    [6478] = "ASW", -- MH-60R Seahawk
    [6786] = "ASW", -- Wildcat HMA.2 [AW.159]

    -- RECON: Shipboard recon UAVs & naval utility/SAR helicopters (visual Trojan inspection)
    [3445] = "RECON", -- Camcopter S-100 UAV
    [6688] = "RECON", -- Camcopter S-100 [Peregrine] UAV
    [5817] = "RECON", -- Camcopter S-100 UAV
    [7379] = "RECON", -- Camcopter S-100 UAV
    [5392] = "RECON", -- ScanEagle UAV
    [7047] = "RECON", -- ScanEagle UAV
    [3349] = "RECON", -- ScanEagle UAV
    [4818] = "RECON", -- ScanEagle UAV
    [5978] = "RECON", -- Skeldar V-200 UAV [Sea Falcon]
    [5563] = "RECON", -- VSR700
    [5540] = "RECON", -- H160M Guepard
    [1884] = "RECON", -- SA.365F1 Dauphin 2
    [654]  = "RECON", -- NH90 NTH [Sea Lion]

    -- IGNORE: Land/carrier tactical fighters, aerial tankers, heavy transports, attack helos
    [5181] = "IGNORE", -- Airbus A.330-200 MRTT [CC-330 Husky]
    [4708] = "IGNORE", -- Airbus A.330-200 MRTT [MFF]
    [3859] = "IGNORE", -- C-17A Globemaster III [CC-177]
    [359]  = "IGNORE", -- EC.665 Tigre HAD
    [5213] = "IGNORE", -- Eurofighter Typhoon [EF2000]
    [7090] = "IGNORE", -- Typhoon FGR.4
    [4222] = "IGNORE", -- F-35A Lightning II
    [6968] = "IGNORE", -- F-35B Lightning II
    [5657] = "IGNORE"  -- F/A-18A Hornet [CF-188A]
}

-- Fallback keyword filters (used only if a DBID is not in NSAP_AIRCRAFT_DBID_ROLES)
local NSAP_MPA_KEYWORDS = {
    "poseidon", "p-8", "aurora", "cp-140", "atlantique", "atl2", "orion", "p-3",
    "wedgetail", "e-7", "sentry", "e-3", "globaleye", "triton", "mq-4",
    "reaper", "mq-9", "guardian", "protector", "male rpas", "crowsnest", "asac.5",
    "king air", "dash 8", "c-295", "cn-235"
}

local NSAP_ASW_KEYWORDS = {
    "cyclone", "ch-148", "seahawk", "mh-60", "sh-60", "nh90 nfh", "sh-90",
    "sea tiger", "merlin hm", "aw101", "aw-101", "lynx", "wildcat", "sea king",
    "caiman", "asw"
}

local NSAP_RECON_KEYWORDS = {
    "camcopter", "s-100", "peregrine", "scaneagle", "skeldar", "sea falcon",
    "vsr700", "guepard", "h160", "dauphin", "sea lion", "nh90 nth", "uav", "rpas"
}

local function GetUnitsByDomain(sideObj, unitType)
    if sideObj and sideObj.unitsBy then
        local ok, list = pcall(function() return sideObj:unitsBy(unitType, nil, nil) end)
        if ok and type(list) == "table" then return list end
        local ok1, list1 = pcall(function() return sideObj:unitsBy(unitType) end)
        if ok1 and type(list1) == "table" then return list1 end
        return {}
    end
    local res = {}
    if sideObj and sideObj.units then
        for _, desc in ipairs(sideObj.units) do
            if desc.type == unitType then
                table.insert(res, desc)
            end
        end
    end
    return res
end

local function MatchKeywords(textLower, keywords)
    local hits = {}
    for _, kw in ipairs(keywords) do
        if textLower:find(kw, 1, true) then
            table.insert(hits, kw)
        end
    end
    return hits
end

local function ClassifyGroupRole(dbid, classname, samples)
    local exactRole = NSAP_AIRCRAFT_DBID_ROLES[dbid]
    if exactRole then
        return exactRole, "DBID -> " .. exactRole
    end

    local combinedText = (classname .. " " .. table.concat(samples, " ")):lower()
    local mpaHits = MatchKeywords(combinedText, NSAP_MPA_KEYWORDS)
    local aswHits = MatchKeywords(combinedText, NSAP_ASW_KEYWORDS)
    local reconHits = MatchKeywords(combinedText, NSAP_RECON_KEYWORDS)

    local isSubHunterMpa = combinedText:find("poseidon", 1, true) or combinedText:find("p-8", 1, true) or
        combinedText:find("atlantique", 1, true) or combinedText:find("atl2", 1, true) or
        combinedText:find("orion", 1, true) or combinedText:find("p-3", 1, true) or
        combinedText:find("aurora", 1, true) or combinedText:find("cp-140", 1, true)

    if (#mpaHits > 0 and #aswHits > 0) or isSubHunterMpa then
        return "MPA_ASW", "FALLBACK -> MPA_ASW"
    elseif #mpaHits > 0 then
        return "MPA", "FALLBACK -> MPA"
    elseif #aswHits > 0 then
        return "ASW", "FALLBACK -> ASW"
    elseif #reconHits > 0 then
        return "RECON", "FALLBACK -> RECON"
    end
    return nil, "UNMAPPED"
end

local function SafeField(obj, fieldName, fallback)
    local ok, val = pcall(function() return obj[fieldName] end)
    if ok and val ~= nil and val ~= "" then
        return val
    end
    return fallback
end

local function InspectDomain(sideObj, domainName)
    local descs = GetUnitsByDomain(sideObj, domainName)
    print(string.format("\n--- %s (%d units) ---", domainName:upper(), #descs))
    if #descs == 0 then return {}, 0 end

    local groups = {}
    local order = {}

    for _, desc in ipairs(descs) do
        local u = ScenEdit_GetUnit({ guid = desc.guid })
        if u then
            local cls = tostring(SafeField(u, "classname", SafeField(u, "name", "Unknown")))
            local dbid = tonumber(SafeField(u, "dbid", 0)) or 0
            local key = string.format("%s|%d", cls, dbid)

            if not groups[key] then
                groups[key] = {
                    classname = cls,
                    dbid = dbid,
                    category = tostring(SafeField(u, "category", "?")),
                    subtype = tostring(SafeField(u, "subtype", "?")),
                    count = 0,
                    airborne = 0,
                    hosted = 0,
                    samples = {},
                    loadouts = {}
                }
                table.insert(order, key)
            end

            local g = groups[key]
            g.count = g.count + 1
            if #g.samples < 3 then
                table.insert(g.samples, tostring(u.name or desc.name or "?"))
            end

            if domainName == "Aircraft" then
                local hosted = SafeField(u, "hostFacility", nil)
                local cond = tostring(SafeField(u, "condition", ""))
                local alt = tonumber(SafeField(u, "altitude", 0)) or 0
                if not hosted and (cond == "Airborne" or alt > 200) then
                    g.airborne = g.airborne + 1
                else
                    g.hosted = g.hosted + 1
                end

                local okLo, lo = pcall(function() return ScenEdit_GetLoadout({ unitname = u.guid }) end)
                if okLo and type(lo) == "table" and lo.dbid then
                    local loLabel = string.format("%s (ID:%s)", tostring(lo.name or "Loadout"), tostring(lo.dbid))
                    g.loadouts[loLabel] = (g.loadouts[loLabel] or 0) + 1
                end
            end
        end
    end

    table.sort(order, function(a, b) return groups[a].classname < groups[b].classname end)

    for _, key in ipairs(order) do
        local g = groups[key]
        local sampleStr = table.concat(g.samples, ", ")
        if g.count > #g.samples then
            sampleStr = sampleStr .. string.format(" (+%d more)", g.count - #g.samples)
        end

        if domainName == "Aircraft" then
            local _, roleTag = ClassifyGroupRole(g.dbid, g.classname, g.samples)
            local loParts = {}
            for loName, loCnt in pairs(g.loadouts) do
                table.insert(loParts, string.format("%s x%d", loName, loCnt))
            end
            table.sort(loParts)
            local loStr = (#loParts > 0) and (" | Loadouts: " .. table.concat(loParts, "; ")) or ""

            print(string.format("  x%-3d | DBID %-5d | %-34s | Air:%d Host:%d | [%s] | Ex: %s%s",
                g.count, g.dbid, g.classname, g.airborne, g.hosted, roleTag, sampleStr, loStr))
        else
            print(string.format("  x%-3d | DBID %-5d | %-34s | Cat:%s Sub:%s | Ex: %s",
                g.count, g.dbid, g.classname, g.category, g.subtype, sampleStr))
        end
    end

    return groups, #descs
end

local function RunNatoInventoryQuery()
    print("==============================================================================")
    print(string.format("[NSAP Query v2] Inspecting Side '%s' Unit Inventory (Convoy 2028)...", TARGET_SIDE))
    print("==============================================================================")

    local sideObj = VP_GetSide({ side = TARGET_SIDE })
    if not sideObj then
        print(string.format("[NSAP Query v2] ERROR: Side '%s' not found in current scenario.", TARGET_SIDE))
        return
    end

    local ships = GetUnitsByDomain(sideObj, "Ship")
    local air = GetUnitsByDomain(sideObj, "Aircraft")
    local subs = GetUnitsByDomain(sideObj, "Submarine")
    local facs = GetUnitsByDomain(sideObj, "Facility")

    print(string.format("Domain Totals -> Ships: %d | Aircraft: %d | Submarines: %d | Facilities: %d",
        #ships, #air, #subs, #facs))

    InspectDomain(sideObj, "Ship")
    InspectDomain(sideObj, "Submarine")
    local airGroups = InspectDomain(sideObj, "Aircraft")

    if INCLUDE_FACILITIES then
        InspectDomain(sideObj, "Facility")
    end

    -- Print concise copy-paste summary of DBID mapping & unmapped classes
    if airGroups and next(airGroups) ~= nil then
        local unmapped = {}
        local fallbackMapped = {}
        local allNames = {}
        for _, g in pairs(airGroups) do
            table.insert(allNames, string.format("%s (x%d, DBID %d)", g.classname, g.count, g.dbid))
            local _, roleTag = ClassifyGroupRole(g.dbid, g.classname, g.samples)
            if roleTag == "UNMAPPED" then
                table.insert(unmapped, string.format("%s (DBID %d) [%s]", g.classname, g.dbid, table.concat(g.samples, ", ")))
            elseif roleTag:sub(1, 8) == "FALLBACK" then
                table.insert(fallbackMapped, string.format("%s (DBID %d) -> %s", g.classname, g.dbid, roleTag))
            end
        end
        table.sort(allNames)
        table.sort(unmapped)
        table.sort(fallbackMapped)

        print("\n--- AIRCRAFT NSAP ROLE AUDIT SUMMARY ---")
        print("All Aircraft Classes (" .. #allNames .. "): " .. table.concat(allNames, "; "))
        if #fallbackMapped > 0 then
            print("Matched via keyword fallback (consider adding DBIDs to NSAP_AIRCRAFT_DBID_ROLES):")
            for _, fName in ipairs(fallbackMapped) do
                print("  - " .. fName)
            end
        end
        if #unmapped > 0 then
            print("UNMAPPED classes (will default to IGNORE in NSAP until added):")
            for _, uName in ipairs(unmapped) do
                print("  - " .. uName)
            end
        else
            print("All aircraft classes mapped cleanly (0 unmapped).")
        end
    end

    print("\n==============================================================================")
    print("[NSAP Query v2] Completed.")
    print("==============================================================================")
end

RunNatoInventoryQuery()
