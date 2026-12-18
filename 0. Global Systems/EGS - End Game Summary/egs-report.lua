-- ==============================================================================
-- FALKLANDS 2027: END GAME SUMMARY (EGS) v5
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
EGS = EGS or {}

-- ==============================================================================
-- PORTABLE SCENARIO CONFIGURATION (Edit this block when porting to new scenes)
-- ==============================================================================
local EGS_CONFIG = {
    SuperTitle            = "MINISTRY OF DEFENCE // CAMPAIGN DEBRIEF",
    CampaignTitle         = "OPERATION RECORPORATE — FALKLANDS 2027",
    TaskForceName         = "TASK FORCE 317",
    TheaterTagsLeft       = { "ASCENSION ISLAND", "SOUTH ATLANTIC", "SAN CARLOS", "FALKLAND SOUND" },
    TheaterTagsRight      = { "MOUNT PLEASANT", "PORT STANLEY", "GOOSE GREEN", "TEAL INLET" },
    ShowRoyalNavyBranding = true,          -- Set false for generic/non-UK scenarios
    PlayerSide            = "UK",          -- Leave "" to auto-detect via ScenEdit_PlayerSide()
    EnemySides            = { "Argentina" },
    VictoryScoreThreshold = 500,           -- score >= threshold => VICTORY; < threshold => DEFEAT
    ShowEndScenarioButton = true,          -- true on Scenario End event; false keeps dialog view-only
    Objectives            = {
        -- Mirror entries from Falklands Systems/EGS/objectives-kvs.md here:
        -- { key = "OBJ_EXAMPLE_1", title = "Example: Establish Sea Control", description = "Clear enemy naval threats in the approach corridor" },
    }
}

EGS.Config = EGS_CONFIG

local function IsDevMode()
    local val = ScenEdit_GetKeyValue("FALKL_DEV_MODE")
    if val == "false" or val == "0" or val == "FALSE" then
        return false
    end
    return true
end

-- ==============================================================================
-- EMBEDDED PURE-LUA JSON SERIALIZER (Tyler Neylon - Public Domain)
-- Zero external dependencies; CMO sandbox safe (no rawget/rawset/rawequal).
-- ==============================================================================
local JSON = {}

function JSON.kind_of(obj)
    if type(obj) ~= 'table' then return type(obj) end
    local i = 1
    for _ in pairs(obj) do
        if obj[i] ~= nil then i = i + 1 else return 'table' end
    end
    if i == 1 then return 'table' else return 'array' end
end

function JSON.escape_str(s)
    s = tostring(s or "")
    local in_char  = { '\\', '"', '/', '\b', '\f', '\n', '\r', '\t' }
    local out_char = { '\\', '"', '/', 'b', 'f', 'n', 'r', 't' }
    for i, c in ipairs(in_char) do
        s = s:gsub(c, '\\' .. out_char[i])
    end
    -- Strip stray ASCII control chars (< 32)
    s = s:gsub("[%c]", " ")
    return s
end

function JSON.stringify(obj, as_key)
    local s = {}
    local kind = JSON.kind_of(obj)
    if kind == 'array' then
        if as_key then error('JSON Error: Cannot encode array as key.') end
        s[#s + 1] = '['
        for i, val in ipairs(obj) do
            if i > 1 then s[#s + 1] = ',' end
            s[#s + 1] = JSON.stringify(val)
        end
        s[#s + 1] = ']'
    elseif kind == 'table' then
        if as_key then error('JSON Error: Cannot encode table as key.') end
        s[#s + 1] = '{'
        for k, v in pairs(obj) do
            if #s > 1 then s[#s + 1] = ',' end
            s[#s + 1] = JSON.stringify(tostring(k), true)
            s[#s + 1] = ':'
            s[#s + 1] = JSON.stringify(v)
        end
        s[#s + 1] = '}'
    elseif kind == 'string' then
        return '"' .. JSON.escape_str(obj) .. '"'
    elseif kind == 'number' then
        if as_key then return '"' .. tostring(obj) .. '"' end
        return tostring(obj)
    elseif kind == 'boolean' then
        return tostring(obj)
    elseif kind == 'nil' then
        return 'null'
    else
        return '"' .. JSON.escape_str(tostring(obj)) .. '"'
    end
    return table.concat(s)
end

-- ==============================================================================
-- HTML PAYLOAD UTILITIES (AI-html-lua-reference & CTFS Pattern)
-- ==============================================================================
local function EscapePercentsButKeep_s(str)
    str = string.gsub(str, 'value="%%s"', 'value="__FMT_S__"', 1)
    str = string.gsub(str, "%%", "%%%%")
    str = string.gsub(str, 'value="__FMT_S__"', 'value="%%s"', 1)
    return str
end

local function EscapeHtmlAttr(str)
    str = tostring(str or "")
    str = str:gsub("&", "&amp;")
    str = str:gsub('"', "&quot;")
    str = str:gsub("<", "&lt;")
    str = str:gsub(">", "&gt;")
    return str
end

local function ReadLocalFile(filename)
    if not io or not io.open then return nil end

    local scenFolder = _scenariofolder_ or ""
    if scenFolder ~= "" and not scenFolder:match("[\\/]$") then
        scenFolder = scenFolder .. "\\"
    end
    local scriptFolder = _scriptfolder_ or ""
    if scriptFolder ~= "" and not scriptFolder:match("[\\/]$") then
        scriptFolder = scriptFolder .. "\\"
    end

    local candidates = {}
    if scriptFolder ~= "" then table.insert(candidates, scriptFolder .. filename) end
    if scenFolder ~= "" then
        table.insert(candidates, scenFolder .. filename)
        table.insert(candidates, scenFolder .. "Attachments\\" .. filename)
    end
    table.insert(candidates, "Development\\Global\\Falklands Systems\\EGS\\" .. filename)
    table.insert(candidates, "Global\\Falklands Systems\\EGS\\" .. filename)
    table.insert(candidates, "Falklands Systems\\EGS\\" .. filename)
    table.insert(candidates, filename)

    for _, path in ipairs(candidates) do
        local f = io.open(path, "rb")
        if f then
            local content = f:read("*all")
            f:close()
            if content and #content > 100 then
                return content
            end
        end
    end
    return nil
end

-- ==============================================================================
-- STRING, DATE & NORMALIZATION HELPERS
-- ==============================================================================
local function Trim(s)
    return tostring(s or ""):match("^%s*(.-)%s*$")
end

local function SplitDelimited(str, delim)
    local out = {}
    if not str or str == "" then return out end
    local startIdx = 1
    local dLen = #delim
    while true do
        local foundIdx = string.find(str, delim, startIdx, true)
        if not foundIdx then
            table.insert(out, string.sub(str, startIdx))
            break
        end
        table.insert(out, string.sub(str, startIdx, foundIdx - 1))
        startIdx = foundIdx + dLen
    end
    return out
end

local function NormalizeEntryType(rawType)
    if type(rawType) == "string" then
        local low = rawType:lower()
        if low:find("sub", 1, true) then return "Submarine" end
        if low:find("ship", 1, true) or low:find("surface", 1, true) then return "Ship" end
        if low:find("air", 1, true) then return "Aircraft" end
        if low:find("fac", 1, true) or low:find("ground", 1, true) then return "Facility" end
        if low:find("weap", 1, true) or low:find("missile", 1, true) or low:find("mine", 1, true) then return "Weapon" end
        return rawType
    end
    local n = tonumber(rawType)
    if n == 0 then return "Aircraft" end
    if n == 1 then return "Ship" end
    if n == 2 then return "Submarine" end
    if n == 3 then return "Facility" end
    if n == 4 then return "Weapon" end
    return tostring(rawType or "Other")
end

local MONTHS_UP = { "JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC" }

local function FormatEpochDate(epoch)
    if not epoch then return nil end
    local ok, t = pcall(os.date, "!*t", epoch)
    if ok and type(t) == "table" and t.year and t.month and t.day then
        local mName = MONTHS_UP[t.month] or tostring(t.month)
        return string.format("%02d %s %04d", t.day, mName, t.year)
    end
    return nil
end

local function ParseStartEpoch(rawStart)
    if type(rawStart) == "number" then return rawStart end
    local s = Trim(rawStart)
    if s == "" then return nil end

    -- ISO: YYYY-MM-DD HH:MM:SS
    local y, m, d, hh, mm, ss = s:match("^(%d%d%d%d)[%-/](%d%d?)[%-/](%d%d?)%s+(%d%d?):(%d%d):?(%d*)")
    if not y then
        -- DMY: DD.MM.YYYY HH:MM:SS or DD/MM/YYYY HH:MM:SS
        d, m, y, hh, mm, ss = s:match("^(%d%d?)[%./%-](%d%d?)[%./%-](%d%d%d%d)%s+(%d%d?):(%d%d):?(%d*)")
        local nm0, nd0 = tonumber(m), tonumber(d)
        if y and nm0 and nd0 and nm0 > 12 and nd0 <= 12 then
            -- Handle US MDY fallback
            d, m = m, d
        end
    end
    if not y then
        y, m, d = s:match("^(%d%d%d%d)[%-/](%d%d?)[%-/](%d%d?)$")
        hh, mm, ss = 0, 0, 0
    end
    local ny, nm, nd = tonumber(y), tonumber(m), tonumber(d)
    if ny and nm and nd then
        local ok, epoch = pcall(os.time, {
            year  = math.floor(ny),
            month = math.floor(nm),
            day   = math.floor(nd),
            hour  = math.floor(tonumber(hh) or 0),
            min   = math.floor(tonumber(mm) or 0),
            sec   = math.floor(tonumber(ss) or 0),
            isdst = false
        })
        if ok and epoch then
            -- Adjust local os.time() interpretation to UTC epoch
            local okU, utcTbl = pcall(os.date, "!*t", epoch)
            if okU and type(utcTbl) == "table" then
                utcTbl.isdst = false
                local okL, localOfUtc = pcall(os.time, utcTbl)
                if okL and localOfUtc then
                    epoch = epoch + (epoch - localOfUtc)
                end
            end
            return epoch
        end
    end
    return nil
end

local function BuildCampaignTimeInfo()
    local scen = nil
    pcall(function() scen = VP_GetScenario() end)

    local curEpoch = nil
    pcall(function() curEpoch = tonumber(ScenEdit_CurrentTime()) end)

    local startRaw = scen and (scen.StartTime or scen["StartTime"]) or nil
    local startEpoch = ParseStartEpoch(startRaw)

    local startLabel = FormatEpochDate(startEpoch) or (startRaw and tostring(startRaw) or nil)
    local endLabel = FormatEpochDate(curEpoch)

    local dateSpan = "CAMPAIGN RECORD"
    if startLabel and endLabel then
        dateSpan = startLabel .. " — " .. endLabel
    elseif endLabel then
        dateSpan = "ENDED " .. endLabel
    elseif startLabel then
        dateSpan = "STARTED " .. startLabel
    end

    local durationText = ""
    if startEpoch and curEpoch and curEpoch >= startEpoch then
        local diffSec = curEpoch - startEpoch
        local totalHours = math.floor(diffSec / 3600)
        local days = math.floor(totalHours / 24)
        local hours = totalHours % 24
        durationText = string.format("%dd %02dh Elapsed", days, hours)
    elseif scen and scen.Duration and tostring(scen.Duration) ~= "" then
        durationText = "Scenario Duration: " .. tostring(scen.Duration)
    end

    return dateSpan, durationText, (scen and scen.Title or nil)
end

-- ==============================================================================
-- DATA COLLECTION: LOSSES, EXPENDITURES, TASK FORCE BDA & OBJECTIVES
-- ==============================================================================
local function ParseLossLog()
    local raw = ScenEdit_GetKeyValue("EGS_LOSS_LOG") or ""
    local bySide = {}
    if raw == "" then return bySide end

    -- Primary record separator is ";;" (also supports legacy "\n" defensively)
    local normalized = raw:gsub("\r\n", ";;"):gsub("\n", ";;")
    for _, rec in ipairs(SplitDelimited(normalized, ";;")) do
        rec = Trim(rec)
        if rec ~= "" then
            local parts = SplitDelimited(rec, "|")
            local side = Trim(parts[1] or "")
            local uType = NormalizeEntryType(Trim(parts[2] or ""))
            local uName = Trim(parts[3] or "")
            local uClass = Trim(parts[4] or "")
            if side ~= "" and uName ~= "" then
                local sideKey = side:lower()
                bySide[sideKey] = bySide[sideKey] or {
                    namedVessels = {},
                    classCounts = {},
                    typeCounts = { Ship = 0, Submarine = 0, Aircraft = 0, Facility = 0 }
                }
                local bucket = bySide[sideKey]
                bucket.typeCounts[uType] = (bucket.typeCounts[uType] or 0) + 1

                if uType == "Ship" or uType == "Submarine" then
                    table.insert(bucket.namedVessels, {
                        name = uName,
                        classname = (uClass ~= "" and uClass or uType),
                        type = uType
                    })
                end

                local clsKeyName = (uClass ~= "" and uClass or uName)
                local clsId = uType .. "::" .. clsKeyName:lower()
                if not bucket.classCounts[clsId] then
                    bucket.classCounts[clsId] = { name = clsKeyName, type = uType, count = 0 }
                end
                bucket.classCounts[clsId].count = bucket.classCounts[clsId].count + 1
            end
        end
    end

    return bySide
end

local function CollectNativeSideLosses(sideName)
    local result = {
        entries = {},
        typeCounts = { Ship = 0, Submarine = 0, Aircraft = 0, Facility = 0 }
    }
    if not sideName or sideName == "" then return result end

    local ok, sideObj = pcall(VP_GetSide, { side = sideName })
    if not ok or not sideObj then return result end

    local okL, rawLosses = pcall(function() return sideObj.losses end)
    if not okL or type(rawLosses) ~= "table" then return result end

    for _, item in ipairs(rawLosses) do
        if item ~= nil then
            local qty, uType, uName, dbid = 0, "Other", "Unknown", 0
            pcall(function()
                qty = tonumber(item.number) or 0
                uType = NormalizeEntryType(item.type)
                uName = tostring(item.name or "Unknown")
                dbid = tonumber(item.dbid) or 0
            end)
            if qty > 0 and uType ~= "Weapon" then
                table.insert(result.entries, {
                    name = uName,
                    type = uType,
                    dbid = dbid,
                    count = qty
                })
                result.typeCounts[uType] = (result.typeCounts[uType] or 0) + qty
            end
        end
    end

    return result
end

local function MergeSideLosses(sideNames, logBySide)
    local namedVessels = {}
    local classMap = {}
    local totals = { Ship = 0, Submarine = 0, Aircraft = 0, Facility = 0 }

    for _, sideName in ipairs(sideNames) do
        local native = CollectNativeSideLosses(sideName)
        local logData = logBySide[tostring(sideName):lower()]

        local logShipSubByClass = {}
        local logShipCount = 0
        local logSubCount = 0

        if logData then
            for _, v in ipairs(logData.namedVessels) do
                table.insert(namedVessels, v)
                local k = v.type .. "::" .. v.classname:lower()
                logShipSubByClass[k] = (logShipSubByClass[k] or 0) + 1
                if v.type == "Ship" then
                    logShipCount = logShipCount + 1
                elseif v.type == "Submarine" then
                    logSubCount = logSubCount + 1
                end
            end
        end

        -- Use max(native, log) per domain so neither source double-counts
        totals.Ship = totals.Ship + math.max(native.typeCounts.Ship or 0, logShipCount)
        totals.Submarine = totals.Submarine + math.max(native.typeCounts.Submarine or 0, logSubCount)
        totals.Aircraft = totals.Aircraft + math.max(native.typeCounts.Aircraft or 0, logData and (logData.typeCounts.Aircraft or 0) or 0)
        totals.Facility = totals.Facility + math.max(native.typeCounts.Facility or 0, logData and (logData.typeCounts.Facility or 0) or 0)

        local seenNativeTypes = {}
        for _, nItem in ipairs(native.entries) do
            seenNativeTypes[nItem.type] = true
            local remainCount = nItem.count

            -- Deduct Ship/Submarine counts already represented individually in namedVessels
            if nItem.type == "Ship" or nItem.type == "Submarine" then
                local k = nItem.type .. "::" .. nItem.name:lower()
                if logShipSubByClass[k] and logShipSubByClass[k] > 0 then
                    local deduct = math.min(remainCount, logShipSubByClass[k])
                    remainCount = remainCount - deduct
                    logShipSubByClass[k] = logShipSubByClass[k] - deduct
                elseif (nItem.type == "Ship" and logShipCount >= (native.typeCounts.Ship or 0))
                    or (nItem.type == "Submarine" and logSubCount >= (native.typeCounts.Submarine or 0)) then
                    -- Classname string differed slightly from EGS_LOSS_LOG, but all hulls are already listed by name
                    remainCount = 0
                end
            end

            if remainCount > 0 then
                local cid = nItem.type .. "::" .. nItem.name:lower()
                if not classMap[cid] then
                    classMap[cid] = { name = nItem.name, type = nItem.type, count = 0 }
                end
                classMap[cid].count = classMap[cid].count + remainCount
            end
        end

        -- Fallback: if native side.losses had 0 entries for Aircraft/Facility, pull from EGS_LOSS_LOG if logged
        if logData then
            for _, cEntry in pairs(logData.classCounts) do
                if (cEntry.type ~= "Ship" and cEntry.type ~= "Submarine") and not seenNativeTypes[cEntry.type] then
                    local cid = cEntry.type .. "::" .. cEntry.name:lower()
                    if not classMap[cid] then
                        classMap[cid] = { name = cEntry.name, type = cEntry.type, count = 0 }
                    end
                    classMap[cid].count = classMap[cid].count + cEntry.count
                end
            end
        end
    end

    local classList = {}
    for _, entry in pairs(classMap) do
        table.insert(classList, entry)
    end
    table.sort(classList, function(a, b)
        if a.count ~= b.count then return a.count > b.count end
        return a.name < b.name
    end)

    return namedVessels, classList, totals
end

local function ClassifyExpenditure(name)
    local low = tostring(name or ""):lower()
    if low:find("camm", 1, true) or low:find("aster", 1, true) or low:find("sea ceptor", 1, true)
        or low:find("sea viper", 1, true) or low:find("rim%-") or low:find("sam", 1, true)
        or low:find("phalanx", 1, true) or low:find("20mm", 1, true) or low:find("30mm", 1, true)
        or low:find("ram", 1, true) then
        return "SAM"
    end
    if low:find("meteor", 1, true) or low:find("amraam", 1, true) or low:find("aim%-")
        or low:find("asraam", 1, true) or low:find("sidewinder", 1, true) then
        return "AAM"
    end
    if low:find("tomahawk", 1, true) or low:find("nsm", 1, true) or low:find("exocet", 1, true)
        or low:find("harpoon", 1, true) or low:find("sea venom", 1, true) or low:find("storm shadow", 1, true) then
        return "CRUISE"
    end
    if low:find("sting ray", 1, true) or low:find("spearfish", 1, true) or low:find("mk46", 1, true)
        or low:find("mk54", 1, true) or low:find("torpedo", 1, true) or low:find("sonobuoy", 1, true)
        or low:find("ssq", 1, true) or low:find("difar", 1, true) or low:find("dicass", 1, true) then
        return "ASW"
    end
    if low:find("chaff", 1, true) or low:find("flare", 1, true) or low:find("nulka", 1, true)
        or low:find("decoy", 1, true) or low:find("siren", 1, true) or low:find("sea gnat", 1, true) then
        return "CM"
    end
    if low:find("paveway", 1, true) or low:find("spear", 1, true) or low:find("brimstone", 1, true)
        or low:find("martlet", 1, true) or low:find("gbu", 1, true) or low:find("jdam", 1, true)
        or low:find("mk82", 1, true) or low:find("mk83", 1, true) or low:find("mk84", 1, true)
        or low:find("maverick", 1, true) or low:find("114mm", 1, true) or low:find("4.5", 1, true) then
        return "STRIKE"
    end
    return "ORD"
end

local function CollectExpenditures(sideName)
    local out = {}
    if not sideName or sideName == "" then return out end

    local ok, sideObj = pcall(VP_GetSide, { side = sideName })
    if not ok or not sideObj then return out end

    local okE, rawExp = pcall(function() return sideObj.expenditures end)
    if not okE or type(rawExp) ~= "table" then return out end

    for _, item in ipairs(rawExp) do
        if item ~= nil then
            local qty, iName, dbid = 0, "Unknown Ordnance", 0
            pcall(function()
                qty = tonumber(item.number) or 0
                iName = tostring(item.name or "Unknown Ordnance")
                dbid = tonumber(item.dbid) or 0
            end)
            if qty > 0 then
                table.insert(out, {
                    category = ClassifyExpenditure(iName),
                    name = iName,
                    dbid = dbid,
                    count = qty
                })
            end
        end
    end

    table.sort(out, function(a, b)
        if a.count ~= b.count then return a.count > b.count end
        return a.name < b.name
    end)

    return out
end

local function GetVesselSortWeight(u)
    local sub = tostring(u.subtype or ""):lower()
    local nm = (tostring(u.name or "") .. " " .. tostring(u.classname or "")):lower()
    local base = 50
    if sub == "carrier" or sub == "cv" or sub == "cvn" or nm:find("queen elizabeth", 1, true) or nm:find("carrier", 1, true) then
        base = 10
    elseif sub == "ddg" or sub:find("destroyer", 1, true) or nm:find("type 45", 1, true) then
        base = 20
    elseif sub == "ffg" or sub:find("frigate", 1, true) or nm:find("type 23", 1, true) or nm:find("type 26", 1, true) or nm:find("type 31", 1, true) then
        base = 30
    elseif u.type == "Submarine" or sub:find("sub", 1, true) then
        base = 40
    elseif sub == "amphibious" or sub == "lhd" or sub == "lpd" or sub == "lsd" or nm:find("bay", 1, true) then
        base = 45
    elseif sub == "auxiliary" then
        base = 60
    end
    if u.status == "SUNK" then
        base = base + 100
    end
    return base
end

local function CollectTaskForceUnits(playerSideName, friendlyNamedLosses, friendlyClassLosses)
    local surfaceUnits = {}
    local airGroups = {}
    local liveVesselNames = {}

    local okSide, sideObj = pcall(VP_GetSide, { side = playerSideName })
    if okSide and sideObj then
        -- 1. Ships & Submarines (always use 3-arg sideObj:unitsBy(type, nil, nil))
        for _, domain in ipairs({ "Ship", "Submarine" }) do
            local descs = nil
            if sideObj.unitsBy then
                local okU, list = pcall(function() return sideObj:unitsBy(domain, nil, nil) end)
                if okU and type(list) == "table" then
                    descs = list
                else
                    descs = {}
                end
            else
                descs = {}
            end

            for _, desc in ipairs(descs) do
                if desc and desc.guid then
                    local okUnit, u = pcall(ScenEdit_GetUnit, { guid = desc.guid })
                    if okUnit and u then
                        local dmgPct = 0
                        local hasFires = false
                        local hasFlood = false
                        if u.damage ~= nil then
                            pcall(function()
                                local dpn = tonumber(u.damage.dp_percent_now)
                                if dpn then
                                    dmgPct = math.floor(dpn + 0.5)
                                else
                                    local dp = tonumber(u.damage.dp) or 0
                                    local startdp = tonumber(u.damage.startdp) or 0
                                    if startdp > 0 and dp > 0 then
                                        dmgPct = math.floor((dp / startdp) * 100 + 0.5)
                                    end
                                end
                                if dmgPct < 0 then dmgPct = 0 end
                                if dmgPct > 100 then dmgPct = 100 end

                                local fStr = tostring(u.damage.fires or "NoFire")
                                local flStr = tostring(u.damage.flood or "NoFlooding")
                                hasFires = (fStr ~= "" and fStr ~= "NoFire" and fStr ~= "false" and fStr ~= "0")
                                hasFlood = (flStr ~= "" and flStr ~= "NoFlooding" and flStr ~= "false" and flStr ~= "0")
                            end)
                        end

                        local profStr = nil
                        if u.proficiency and tostring(u.proficiency) ~= "" then
                            profStr = tostring(u.proficiency)
                        end

                        local uName = tostring(u.name or desc.name or "Unknown Vessel")
                        liveVesselNames[uName:lower()] = true

                        table.insert(surfaceUnits, {
                            name = uName,
                            classname = tostring(u.classname or domain),
                            type = domain,
                            subtype = tostring(u.subtype or ""),
                            proficiency = profStr,
                            status = (dmgPct > 0 and "DAMAGED" or "INTACT"),
                            damagePct = dmgPct,
                            fires = hasFires,
                            flood = hasFlood
                        })
                    end
                end
            end
        end

        -- 2. Aircraft grouped by classname
        local airDescs = {}
        if sideObj.unitsBy then
            local okA, listA = pcall(function() return sideObj:unitsBy("Aircraft", nil, nil) end)
            if okA and type(listA) == "table" then airDescs = listA end
        end

        local airLossByClass = {}
        for _, lItem in ipairs(friendlyClassLosses or {}) do
            if lItem.type == "Aircraft" then
                airLossByClass[lItem.name:lower()] = (airLossByClass[lItem.name:lower()] or 0) + (tonumber(lItem.count) or 0)
            end
        end

        local airMap = {}
        for _, desc in ipairs(airDescs) do
            if desc and desc.guid then
                local okAc, ac = pcall(ScenEdit_GetUnit, { guid = desc.guid })
                if okAc and ac then
                    local cls = tostring(ac.classname or ac.name or "Aircraft")
                    local key = cls:lower()
                    if not airMap[key] then
                        airMap[key] = {
                            classname = cls,
                            count = 0,
                            lost = airLossByClass[key] or 0,
                            bases = {},
                            type = "Aircraft",
                            subtype = tostring(ac.subtype or "")
                        }
                    end
                    local grp = airMap[key]
                    grp.count = grp.count + 1

                    local bName = nil
                    if ac.base ~= nil then
                        local okB, valB = pcall(function() return ac.base.name end)
                        if okB and valB then bName = tostring(valB) end
                    end
                    if (not bName or bName == "") and ac.hostFacility ~= nil then
                        local okH, valH = pcall(function() return ac.hostFacility.name end)
                        if okH and valH then bName = tostring(valH) end
                    end
                    if bName and bName ~= "" then
                        grp.bases[bName] = true
                    end
                end
            end
        end

        for _, grp in pairs(airMap) do
            local baseList = {}
            for bName, _ in pairs(grp.bases) do
                table.insert(baseList, bName)
            end
            table.sort(baseList)
            local baseLabel = "Task Force Aviation"
            if #baseList == 1 then
                baseLabel = baseList[1]
            elseif #baseList == 2 then
                baseLabel = baseList[1] .. " / " .. baseList[2]
            elseif #baseList > 2 then
                baseLabel = baseList[1] .. " + " .. tostring(#baseList - 1) .. " Bases"
            end
            table.insert(airGroups, {
                classname = grp.classname,
                count = grp.count,
                lost = grp.lost,
                base = baseLabel,
                type = "Aircraft",
                subtype = grp.subtype
            })
        end
    end

    -- Append sunk ships/submarines logged in EGS_LOSS_LOG
    for _, lostShip in ipairs(friendlyNamedLosses or {}) do
        if not liveVesselNames[lostShip.name:lower()] then
            table.insert(surfaceUnits, {
                name = lostShip.name,
                classname = lostShip.classname,
                type = lostShip.type,
                subtype = "",
                status = "SUNK",
                damagePct = 100
            })
        end
    end

    table.sort(surfaceUnits, function(a, b)
        local wa, wb = GetVesselSortWeight(a), GetVesselSortWeight(b)
        if wa ~= wb then return wa < wb end
        return a.name < b.name
    end)

    table.sort(airGroups, function(a, b)
        if a.count ~= b.count then return a.count > b.count end
        return a.classname < b.classname
    end)

    return surfaceUnits, airGroups
end

local function CollectObjectives(cfgObjectives)
    local out = {}
    local completedCount = 0

    for _, obj in ipairs(cfgObjectives or {}) do
        local rawVal = ScenEdit_GetKeyValue(obj.key) or ""
        local statusPart, notePart = rawVal:match("^([^|]+)|(.*)$")
        if not statusPart then
            statusPart = rawVal
            notePart = ""
        end
        statusPart = Trim(statusPart)
        notePart = Trim(notePart)

        local up = statusPart:upper()
        local status = "pending"
        local badge = "NOT COMPLETED"

        if up == "SUCCESS" or up == "COMPLETED" or up == "COMPLETE" or up == "WIN" or up == "TRUE" or up == "1" then
            status = "completed"
            badge = "COMPLETED"
            completedCount = completedCount + 1
        elseif up == "FAILED" or up == "FAIL" or up == "LOST" or up == "FALSE" or up == "0" then
            status = "failed"
            badge = "FAILED"
        elseif up == "PARTIAL" then
            status = "partial"
            badge = "PARTIAL"
        elseif up ~= "" then
            status = "custom"
            badge = statusPart
        end

        table.insert(out, {
            key = obj.key,
            title = obj.title or obj.key,
            description = obj.description or "",
            status = status,
            badge = badge,
            note = notePart
        })
    end

    return out, completedCount
end

-- ==============================================================================
-- SNAPSHOT BUILDER & DIALOG RENDERING
-- ==============================================================================
function EGS.CollectData()
    local cfg = EGS_CONFIG
    local playerSideName = cfg.PlayerSide
    if not playerSideName or playerSideName == "" then
        local okP, p = pcall(ScenEdit_PlayerSide)
        playerSideName = (okP and p and p ~= "") and p or "UK"
    end

    ---@type number
    local score = 0
    local okSc, sc = pcall(ScenEdit_GetScore, playerSideName)
    local numSc = okSc and tonumber(sc) or nil
    if numSc then score = numSc end

    local threshold = tonumber(cfg.VictoryScoreThreshold) or 0
    local isVictory = (score >= threshold)

    local dateSpan, durationText, scenTitle = BuildCampaignTimeInfo()
    local logBySide = ParseLossLog()

    local enemyNamed, enemyClass, enemyTotals = MergeSideLosses(cfg.EnemySides or {}, logBySide)
    local friendlyNamed, friendlyClass, friendlyTotals = MergeSideLosses({ playerSideName }, logBySide)

    local expenditures = CollectExpenditures(playerSideName)
    local surfaceUnits, airGroups = CollectTaskForceUnits(playerSideName, friendlyNamed, friendlyClass)
    local objectives, objDone = CollectObjectives(cfg.Objectives)

    local enemyLabel = "ENEMY"
    if cfg.EnemySides and #cfg.EnemySides == 1 then
        enemyLabel = tostring(cfg.EnemySides[1]):upper()
    end

    local campaignTitle = cfg.CampaignTitle
    if (not campaignTitle or campaignTitle == "") and scenTitle then
        campaignTitle = tostring(scenTitle):upper()
    end

    return {
        superTitle = cfg.SuperTitle or "CAMPAIGN DEBRIEF",
        campaignTitle = campaignTitle or "CAMPAIGN SUMMARY",
        taskForceName = cfg.TaskForceName or "",
        dateSpan = dateSpan,
        durationText = durationText,
        showRoyalNavyBranding = (cfg.ShowRoyalNavyBranding ~= false),
        playerSide = playerSideName,
        enemyLabel = enemyLabel,
        score = score,
        victoryThreshold = threshold,
        isVictory = isVictory,
        outcomeLabel = isVictory and "VICTORY" or "DEFEAT",
        theaterTagsLeft = cfg.TheaterTagsLeft or {},
        theaterTagsRight = cfg.TheaterTagsRight or {},
        counters = {
            objectivesCompleted = objDone,
            objectivesTotal = #objectives,
            shipsSunk = enemyTotals.Ship or 0,
            subsSunk = enemyTotals.Submarine or 0,
            aircraftDown = enemyTotals.Aircraft or 0,
            facilitiesDestroyed = enemyTotals.Facility or 0,
            friendlyShipsLost = friendlyTotals.Ship or 0,
            friendlySubsLost = friendlyTotals.Submarine or 0
        },
        objectives = objectives,
        surfaceUnits = surfaceUnits,
        airGroups = airGroups,
        expenditures = expenditures,
        enemyNamedLosses = enemyNamed,
        enemyClassLosses = enemyClass,
        friendlyNamedLosses = friendlyNamed,
        friendlyClassLosses = friendlyClass
    }
end

local function BuildHTMLPayload(data)
    local rawHtml = ReadLocalFile("egs_ui.html") or EGS.HTML_TEMPLATE
    if not rawHtml or rawHtml == "" then
        return nil, "EGS HTML template missing."
    end

    local jsonStr = JSON.stringify(data)
    local safeAttr = EscapeHtmlAttr(jsonStr)
    local escapedTemplate = EscapePercentsButKeep_s(rawHtml)
    local formattedHtml = string.format(escapedTemplate, safeAttr)

    if IsDevMode() then
        print(string.format("[EGS DEV] Payload ready: %d bytes | Score: %d (%s) | Surface: %d | AirGroups: %d | Expenditures: %d",
            #formattedHtml, tonumber(data.score) or 0, tostring(data.outcomeLabel),
            #(data.surfaceUnits or {}), #(data.airGroups or {}), #(data.expenditures or {})))
    end

    return formattedHtml, nil
end

function EGS.OpenReport(allowEndScenario)
    if allowEndScenario == nil then
        allowEndScenario = (EGS_CONFIG.ShowEndScenarioButton == true)
    end

    local data = EGS.CollectData()
    local htmlPayload, err = BuildHTMLPayload(data)
    if not htmlPayload then
        ScenEdit_MsgBox("EGS Error: " .. tostring(err), 1)
        return false
    end

    local title = "CAMPAIGN SCOREBOARD — " .. tostring(data.outcomeLabel or "DEBRIEF")
    local buttons = allowEndScenario and { "Close & End Scenario", "Return to Map" } or { "Close" }

    -- CRITICAL CMO SEQUENCING: Show modal dialog BEFORE calling ScenEdit_EndScenario()
    local res = UI_CallAdvancedHTMLDialog(title, htmlPayload, buttons)

    if allowEndScenario and res and res["pressed"] then
        local pressed = tostring(res["pressed"]):gsub("^'", ""):gsub("'$", "")
        if pressed == "Close & End Scenario" then
            ScenEdit_EndScenario()
            return true
        end
    end
    return false
end

function EGS.PreviewMock(mode)
    local isDefeat = (tostring(mode or ""):upper() == "DEFEAT")
    local mockData = {
        superTitle = EGS_CONFIG.SuperTitle,
        campaignTitle = EGS_CONFIG.CampaignTitle,
        taskForceName = EGS_CONFIG.TaskForceName,
        dateSpan = "26 DEC 2027 — 18 JAN 2028",
        durationText = "23d 06h Elapsed (MOCK PREVIEW)",
        showRoyalNavyBranding = (EGS_CONFIG.ShowRoyalNavyBranding ~= false),
        playerSide = EGS_CONFIG.PlayerSide ~= "" and EGS_CONFIG.PlayerSide or "UK",
        enemyLabel = "ARGENTINA",
        score = isDefeat and 180 or 685,
        victoryThreshold = EGS_CONFIG.VictoryScoreThreshold or 500,
        isVictory = (not isDefeat),
        outcomeLabel = isDefeat and "DEFEAT" or "VICTORY",
        theaterTagsLeft = EGS_CONFIG.TheaterTagsLeft,
        theaterTagsRight = EGS_CONFIG.TheaterTagsRight,
        counters = {
            objectivesCompleted = isDefeat and 1 or 4,
            objectivesTotal = 5,
            shipsSunk = isDefeat and 2 or 6,
            subsSunk = isDefeat and 0 or 2,
            aircraftDown = isDefeat and 11 or 28,
            facilitiesDestroyed = isDefeat and 3 or 14
        },
        objectives = {
            { key = "OBJ_ASCENSION", title = "Midway Staging at Ascension Island", description = "Assemble Task Force 317 and embark amphibious stores", status = "completed", badge = "COMPLETED", note = "Arrived 04 Jan 2028" },
            { key = "OBJ_SEA_CONTROL", title = "Establish Sea & Subsurface Control", description = "Neutralize Argentine naval and SSK threats in the Falklands AoO", status = isDefeat and "failed" or "completed", badge = isDefeat and "FAILED" or "COMPLETED", note = isDefeat and "Subsurface threat remained active" or "Both Type 209 submarines neutralized" },
            { key = "OBJ_STANLEY", title = "Liberate Port Stanley & Mount Pleasant", description = "Secure key strategic sectors on East Falkland", status = isDefeat and "pending" or "completed", badge = isDefeat and "NOT COMPLETED" or "COMPLETED", note = "" },
            { key = "OBJ_CONSOLIDATION", title = "Mount Pleasant Consolidation Airlift", description = "Ferry 6x Typhoon FGR.4 and C-17 radar/SAM batteries", status = isDefeat and "pending" or "partial", badge = isDefeat and "NOT COMPLETED" or "PARTIAL", note = isDefeat and "" or "6x Typhoons staged; 1 C-17 sortie pending" },
            { key = "OBJ_ZERO_ESCORTS", title = "Preserve Escort Screen Intact", description = "Complete campaign without losing any surface warship", status = "failed", badge = "FAILED", note = "HMS Daring lost to Exocet saturation strike" }
        },
        surfaceUnits = {
            { name = "HMS Queen Elizabeth", classname = "Queen Elizabeth [CVF]", type = "Ship", subtype = "Carrier", proficiency = "Veteran", status = isDefeat and "DAMAGED" or "INTACT", damagePct = isDefeat and 64 or 0, fires = isDefeat },
            { name = "HMS St Albans", classname = "Type 23 Duke [Batch 3]", type = "Ship", subtype = "Frigate", proficiency = "Veteran", status = "DAMAGED", damagePct = 18, flood = true },
            { name = "HMS Glasgow", classname = "Type 26 City", type = "Ship", subtype = "Frigate", proficiency = "Regular", status = "INTACT", damagePct = 0 },
            { name = "HMS Anson", classname = "Astute [SSN]", type = "Submarine", subtype = "Submarine", proficiency = "Elite", status = "INTACT", damagePct = 0 },
            { name = "RFA Lyme Bay", classname = "Bay [LSD(A)]", type = "Ship", subtype = "Amphibious", proficiency = "Regular", status = "INTACT", damagePct = 0 },
            { name = "RFA Tideforce", classname = "Tide [AOR]", type = "Ship", subtype = "Tanker", proficiency = "Regular", status = "INTACT", damagePct = 0 },
            { name = "HMS Daring", classname = "Type 45 Daring [Batch 2]", type = "Ship", subtype = "Destroyer", status = "SUNK", damagePct = 100 }
        },
        airGroups = {
            { classname = "F-35B Lightning II", count = 10, lost = 2, base = "HMS Queen Elizabeth", type = "Aircraft", subtype = "Fighter" },
            { classname = "Typhoon FGR.4", count = 6, lost = 0, base = "RAF Mount Pleasant", type = "Aircraft", subtype = "Fighter" },
            { classname = "Merlin HM.2", count = 4, lost = 1, base = "HMS Queen Elizabeth / Type 23", type = "Aircraft", subtype = "Helicopter" },
            { classname = "Merlin ASaC.5 Crowsnest", count = 2, lost = 0, base = "HMS Queen Elizabeth", type = "Aircraft", subtype = "Helicopter" },
            { classname = "Wildcat HMA.2", count = 3, lost = 0, base = "RFA Tideforce + 2 Bases", type = "Aircraft", subtype = "Helicopter" },
            { classname = "P-8A Poseidon MRA.1", count = 2, lost = 0, base = "RAF Lossiemouth", type = "Aircraft", subtype = "Maritime_PatrolAircraft" },
            { classname = "E-7A Wedgetail AEW.1", count = 1, lost = 0, base = "RAF Brize Norton", type = "Aircraft", subtype = "Airborne_Early_Warning" },
            { classname = "Protector RG.1 UAV", count = 2, lost = 1, base = "RAF Marham", type = "Aircraft", subtype = "UAV" }
        },
        expenditures = {
            { category = "ASW", name = "AN/SSQ-53F DIFAR Sonobuoy", count = 94 },
            { category = "SAM", name = "CAMM [Sea Ceptor]", count = 68 },
            { category = "SAM", name = "Aster 30 PAAMS", count = 44 },
            { category = "AAM", name = "MBDA Meteor BVRAAM", count = 32 },
            { category = "STRIKE", name = "Paveway IV [500lb LGB/INS]", count = 28 },
            { category = "CM", name = "DLH Nulka Active Decoy", count = 22 },
            { category = "STRIKE", name = "SPEAR 3", count = 18 },
            { category = "CRUISE", name = "UGM-109E Tomahawk Blk IV", count = 12 },
            { category = "ASW", name = "Sting Ray Mod 1 LWT", count = 6 }
        },
        enemyNamedLosses = {
            { name = "ARA Almirante Brown", classname = "MEKO 360H2", type = "Ship" },
            { name = "ARA Heroina", classname = "MEKO 360H2", type = "Ship" },
            { name = "ARA Salta", classname = "Type 209-1200", type = "Submarine" },
            { name = "ARA San Luis", classname = "Type 209-1200", type = "Submarine" }
        },
        enemyClassLosses = {
            { name = "F-16AM Fighting Falcon MLU", type = "Aircraft", count = 16 },
            { name = "A-4AR Fightinghawk", type = "Aircraft", count = 10 },
            { name = "P-3B Orion", type = "Aircraft", count = 2 },
            { name = "MEKO 140A16 Espora", type = "Ship", count = 4 },
            { name = "SPYDER-MR SAM Battery", type = "Facility", count = 3 },
            { name = "SSM Bty [MM.40 Exocet]", type = "Facility", count = 5 }
        },
        friendlyNamedLosses = {
            { name = "HMS Daring", classname = "Type 45 Daring [Batch 2]", type = "Ship" }
        },
        friendlyClassLosses = {
            { name = "F-35B Lightning II", type = "Aircraft", count = 2 },
            { name = "Merlin HM.2", type = "Aircraft", count = 1 },
            { name = "Protector RG.1 UAV", type = "Aircraft", count = 1 }
        }
    }

    local htmlPayload, err = BuildHTMLPayload(mockData)
    if not htmlPayload then
        ScenEdit_MsgBox("EGS Mock Error: " .. tostring(err), 1)
        return false
    end

    UI_CallAdvancedHTMLDialog("EGS MOCK PREVIEW — " .. mockData.outcomeLabel, htmlPayload, { "Close Preview" })
    return true
end

-- ==============================================================================
-- EMBEDDED ZERO-DEPENDENCY HTML TEMPLATE (Synchronized with egs_ui.html)
-- ==============================================================================
EGS.HTML_TEMPLATE = [==[<!DOCTYPE html>
<html lang="en">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>EGS: Campaign Scoreboard</title>
    <style>
        :root {
            --bg-base: #070a12;
            --bg-panel: #0d1322;
            --bg-card: #121a2d;
            --bg-card-hover: #18233c;
            --bg-row: rgba(8, 12, 22, 0.72);
            --border-subtle: #1c273e;
            --border-bright: #293a5c;
            --text-primary: #f0f4f8;
            --text-muted: #8899b0;
            --text-dim: #54657e;
            --cyan: #00d2ff;
            --cyan-glow: rgba(0, 210, 255, 0.35);
            --amber: #ffb703;
            --amber-glow: rgba(255, 183, 3, 0.35);
            --red: #ff3344;
            --red-glow: rgba(255, 51, 68, 0.4);
            --green: #00e676;
            --green-glow: rgba(0, 230, 118, 0.28);
            --rn-gold: #d4af37;
            --rn-gold-glow: rgba(212, 175, 55, 0.35);
        }

        * {
            box-sizing: border-box;
            margin: 0;
            padding: 0;
        }

        body {
            font-family: 'Segoe UI', -apple-system, BlinkMacSystemFont, Tahoma, Geneva, Verdana, sans-serif;
            background-color: var(--bg-base);
            color: var(--text-primary);
            padding: 14px;
            overflow-x: hidden;
            line-height: 1.4;
        }

        .container {
            width: 100%;
            max-width: 1120px;
            margin: 0 auto;
        }

        /* Top Scoreboard Header Card */
        .scoreboard-banner {
            background: linear-gradient(180deg, rgba(16, 24, 40, 0.97) 0%, rgba(10, 15, 26, 0.97) 100%);
            border: 1px solid var(--border-bright);
            border-radius: 10px;
            padding: 16px 18px 14px;
            margin-bottom: 14px;
            box-shadow: 0 10px 35px rgba(0, 0, 0, 0.72), inset 0 1px 0 rgba(255, 255, 255, 0.08);
            position: relative;
            overflow: hidden;
        }

        .scoreboard-banner.rn-accent::before {
            content: "";
            position: absolute;
            top: 0;
            left: 0;
            right: 0;
            height: 3px;
            background: linear-gradient(90deg, #00247d 0%, #00247d 35%, #ffffff 35%, #ffffff 65%, #c8102e 65%, #c8102e 100%);
        }

        .banner-top {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 14px;
            padding-bottom: 14px;
            border-bottom: 1px solid rgba(255, 255, 255, 0.08);
        }

        .crest-wrap {
            display: flex;
            align-items: center;
            gap: 10px;
            flex-shrink: 0;
        }

        .crest-svg {
            filter: drop-shadow(0 0 8px rgba(212, 175, 55, 0.35));
        }

        .flag-svg {
            box-shadow: 0 2px 10px rgba(0, 0, 0, 0.5);
            border-radius: 4px;
        }

        .title-center {
            text-align: center;
            flex: 1;
            min-width: 0;
        }

        .super-title {
            font-size: 0.68em;
            letter-spacing: 2px;
            color: var(--rn-gold);
            font-weight: 700;
            text-transform: uppercase;
            margin-bottom: 2px;
        }

        .main-heading {
            font-size: 1.55em;
            font-weight: 800;
            letter-spacing: 3px;
            color: #ffffff;
            text-transform: uppercase;
            text-shadow: 0 0 14px rgba(0, 210, 255, 0.25);
        }

        .taskforce-sub {
            font-size: 0.92em;
            font-weight: 700;
            letter-spacing: 1.4px;
            color: var(--cyan);
            text-transform: uppercase;
            margin-top: 2px;
        }

        .campaign-meta {
            font-size: 0.78em;
            color: var(--text-muted);
            letter-spacing: 1px;
            text-transform: uppercase;
            margin-top: 3px;
        }

        .outcome-wrap {
            display: flex;
            flex-direction: column;
            align-items: flex-end;
            gap: 6px;
            flex-shrink: 0;
        }

        .outcome-badge {
            padding: 5px 14px;
            border-radius: 5px;
            font-size: 0.85em;
            font-weight: 800;
            letter-spacing: 2px;
            text-transform: uppercase;
            border: 1px solid transparent;
        }

        .outcome-badge.victory {
            background: rgba(0, 230, 118, 0.14);
            color: var(--green);
            border-color: rgba(0, 230, 118, 0.55);
            box-shadow: 0 0 16px var(--green-glow);
        }

        .outcome-badge.defeat {
            background: rgba(255, 51, 68, 0.14);
            color: var(--red);
            border-color: rgba(255, 51, 68, 0.55);
            box-shadow: 0 0 16px var(--red-glow);
        }

        .score-pill {
            font-size: 0.76em;
            font-weight: 700;
            color: var(--text-primary);
            background: rgba(8, 12, 22, 0.85);
            border: 1px solid var(--border-bright);
            border-radius: 4px;
            padding: 3px 9px;
            letter-spacing: 0.8px;
        }

        .score-pill span {
            color: var(--rn-gold);
        }

        /* Headline Tally Strip (Sea Power Silhouette Banner) */
        .tally-strip {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 12px;
            padding-top: 14px;
        }

        .theater-col {
            display: flex;
            flex-direction: column;
            gap: 3px;
            min-width: 110px;
            max-width: 155px;
            font-size: 0.67em;
            font-weight: 700;
            letter-spacing: 1.1px;
            text-transform: uppercase;
            color: var(--text-muted);
        }

        .theater-col.left {
            text-align: left;
        }

        .theater-col.right {
            text-align: right;
        }

        .theater-tag {
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
            padding: 1px 0;
        }

        .counters-grid {
            flex: 1;
            display: grid;
            grid-template-columns: repeat(5, minmax(76px, 1fr));
            gap: 8px;
        }

        .counter-tile {
            background: var(--bg-row);
            border: 1px solid var(--border-subtle);
            border-radius: 7px;
            padding: 8px 6px;
            text-align: center;
            display: flex;
            flex-direction: column;
            align-items: center;
            justify-content: space-between;
            gap: 4px;
        }

        .counter-label {
            font-size: 0.65em;
            font-weight: 700;
            letter-spacing: 1px;
            text-transform: uppercase;
            color: var(--text-muted);
        }

        .counter-icon {
            color: var(--cyan);
            height: 28px;
            display: flex;
            align-items: center;
            justify-content: center;
        }

        .counter-icon.gold {
            color: var(--rn-gold);
        }

        .counter-value {
            font-size: 1.25em;
            font-weight: 800;
            color: #ffffff;
            text-shadow: 0 0 10px rgba(0, 210, 255, 0.25);
        }

        /* Collapsible Sections (<details>) */
        details.section-box {
            background: var(--bg-panel);
            border: 1px solid var(--border-bright);
            border-radius: 8px;
            margin-bottom: 12px;
            box-shadow: 0 4px 18px rgba(0, 0, 0, 0.45);
            overflow: hidden;
        }

        details.section-box > summary {
            list-style: none;
            cursor: pointer;
            padding: 11px 16px;
            background: linear-gradient(90deg, rgba(18, 26, 45, 0.96) 0%, rgba(13, 19, 34, 0.96) 100%);
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 10px;
            user-select: none;
            transition: background 0.15s ease;
        }

        details.section-box > summary::-webkit-details-marker {
            display: none;
        }

        details.section-box > summary:hover {
            background: var(--bg-card-hover);
        }

        details.section-box[open] > summary {
            border-bottom: 1px solid var(--border-subtle);
        }

        .summary-left {
            display: flex;
            align-items: center;
            gap: 10px;
        }

        .summary-chevron {
            color: var(--cyan);
            font-size: 0.85em;
            transition: transform 0.15s ease;
            display: inline-block;
            width: 12px;
            text-align: center;
        }

        details.section-box[open] .summary-chevron {
            transform: rotate(90deg);
        }

        .summary-title {
            font-size: 0.88em;
            font-weight: 800;
            letter-spacing: 1.4px;
            text-transform: uppercase;
            color: var(--text-primary);
        }

        .summary-meta {
            font-size: 0.74em;
            font-weight: 700;
            letter-spacing: 0.8px;
            color: var(--cyan);
            background: rgba(0, 210, 255, 0.1);
            border: 1px solid rgba(0, 210, 255, 0.25);
            border-radius: 4px;
            padding: 2px 8px;
            text-transform: uppercase;
        }

        .section-body {
            padding: 14px 16px;
        }

        /* Objectives List */
        .objectives-list {
            display: flex;
            flex-direction: column;
            gap: 8px;
        }

        .obj-row {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 12px;
            background: var(--bg-card);
            border: 1px solid var(--border-subtle);
            border-radius: 6px;
            padding: 9px 12px;
        }

        .obj-main {
            flex: 1;
            min-width: 0;
        }

        .obj-title {
            font-size: 0.9em;
            font-weight: 700;
            color: var(--text-primary);
        }

        .obj-desc {
            font-size: 0.78em;
            color: var(--text-muted);
            margin-top: 2px;
        }

        .obj-note {
            font-size: 0.76em;
            color: var(--cyan);
            font-style: italic;
            margin-top: 3px;
        }

        .status-badge {
            padding: 3px 9px;
            border-radius: 4px;
            font-size: 0.72em;
            font-weight: 800;
            letter-spacing: 0.9px;
            text-transform: uppercase;
            white-space: nowrap;
            border: 1px solid transparent;
        }

        .badge-completed {
            background: rgba(0, 230, 118, 0.13);
            color: var(--green);
            border-color: rgba(0, 230, 118, 0.45);
        }

        .badge-partial {
            background: rgba(255, 183, 3, 0.14);
            color: var(--amber);
            border-color: rgba(255, 183, 3, 0.45);
        }

        .badge-failed {
            background: rgba(255, 51, 68, 0.14);
            color: var(--red);
            border-color: rgba(255, 51, 68, 0.45);
        }

        .badge-pending {
            background: rgba(136, 153, 176, 0.12);
            color: var(--text-muted);
            border-color: rgba(136, 153, 176, 0.3);
        }

        .badge-custom {
            background: rgba(0, 210, 255, 0.12);
            color: var(--cyan);
            border-color: rgba(0, 210, 255, 0.4);
        }

        /* Two-Column Sea Power Task Force Grid */
        .tf-columns {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 16px;
        }

        .tf-col {
            display: flex;
            flex-direction: column;
            gap: 8px;
        }

        .tf-col-header {
            display: flex;
            align-items: center;
            justify-content: space-between;
            font-size: 0.76em;
            font-weight: 800;
            letter-spacing: 1.3px;
            text-transform: uppercase;
            color: var(--rn-gold);
            padding-bottom: 6px;
            border-bottom: 1px solid rgba(212, 175, 55, 0.35);
        }

        .tf-unit-card {
            background: var(--bg-card);
            border: 1px solid var(--border-subtle);
            border-radius: 6px;
            padding: 8px 11px;
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 10px;
        }

        .tf-unit-card.sunk {
            background: rgba(255, 51, 68, 0.06);
            border-color: rgba(255, 51, 68, 0.35);
            opacity: 0.85;
        }

        .tf-unit-card.damaged {
            border-color: rgba(255, 183, 3, 0.4);
        }

        .tf-unit-info {
            flex: 1;
            min-width: 0;
        }

        .tf-unit-name {
            font-size: 0.88em;
            font-weight: 700;
            color: var(--text-primary);
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
        }

        .tf-unit-card.sunk .tf-unit-name {
            color: #ff8a93;
        }

        .tf-unit-class {
            font-size: 0.74em;
            color: var(--text-muted);
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
        }

        .tf-unit-badges {
            display: flex;
            flex-wrap: wrap;
            align-items: center;
            gap: 5px;
            margin-top: 4px;
        }

        .mini-pill {
            font-size: 0.66em;
            font-weight: 700;
            letter-spacing: 0.6px;
            text-transform: uppercase;
            padding: 1px 6px;
            border-radius: 3px;
            border: 1px solid var(--border-bright);
            background: rgba(8, 12, 22, 0.7);
            color: var(--text-muted);
        }

        .mini-pill.intact {
            color: var(--green);
            border-color: rgba(0, 230, 118, 0.35);
            background: rgba(0, 230, 118, 0.08);
        }

        .mini-pill.damaged {
            color: var(--amber);
            border-color: rgba(255, 183, 3, 0.45);
            background: rgba(255, 183, 3, 0.1);
        }

        .mini-pill.sunk {
            color: var(--red);
            border-color: rgba(255, 51, 68, 0.5);
            background: rgba(255, 51, 68, 0.14);
        }

        .mini-pill.prof {
            color: var(--rn-gold);
            border-color: rgba(212, 175, 55, 0.35);
            background: rgba(212, 175, 55, 0.08);
        }

        .mini-pill.qty {
            color: var(--cyan);
            border-color: rgba(0, 210, 255, 0.4);
            background: rgba(0, 210, 255, 0.1);
        }

        .tf-silhouette {
            width: 78px;
            height: 38px;
            flex-shrink: 0;
            color: var(--cyan);
            display: flex;
            align-items: center;
            justify-content: center;
        }

        .tf-unit-card.sunk .tf-silhouette {
            color: var(--red);
        }

        .tf-unit-card.damaged .tf-silhouette {
            color: var(--amber);
        }

        .tf-silhouette svg {
            width: 76px;
            height: 36px;
        }

        /* Expenditures Table */
        .exp-summary {
            display: flex;
            flex-wrap: wrap;
            gap: 8px;
            margin-bottom: 10px;
        }

        .exp-list {
            display: flex;
            flex-direction: column;
            gap: 6px;
        }

        .exp-row {
            display: grid;
            grid-template-columns: 64px 1fr 110px 56px;
            align-items: center;
            gap: 10px;
            background: var(--bg-card);
            border: 1px solid var(--border-subtle);
            border-radius: 5px;
            padding: 7px 10px;
            font-size: 0.82em;
        }

        .exp-cat {
            text-align: center;
            font-size: 0.72em;
            font-weight: 800;
            letter-spacing: 0.8px;
            padding: 2px 5px;
            border-radius: 3px;
            background: rgba(0, 210, 255, 0.12);
            color: var(--cyan);
            border: 1px solid rgba(0, 210, 255, 0.3);
        }

        .exp-name {
            font-weight: 600;
            color: var(--text-primary);
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .exp-bar-track {
            height: 6px;
            background: rgba(255, 255, 255, 0.06);
            border-radius: 3px;
            overflow: hidden;
        }

        .exp-bar-fill {
            height: 100%;
            background: linear-gradient(90deg, #0077b6, var(--cyan));
            border-radius: 3px;
        }

        .exp-qty {
            text-align: right;
            font-weight: 800;
            color: #ffffff;
        }

        /* Losses Breakdown */
        .losses-grid {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 16px;
        }

        .loss-col {
            background: var(--bg-card);
            border: 1px solid var(--border-subtle);
            border-radius: 6px;
            padding: 10px 12px;
        }

        .loss-col-title {
            font-size: 0.76em;
            font-weight: 800;
            letter-spacing: 1.2px;
            text-transform: uppercase;
            padding-bottom: 6px;
            margin-bottom: 8px;
            border-bottom: 1px solid var(--border-subtle);
        }

        .loss-col-title.enemy {
            color: var(--green);
        }

        .loss-col-title.friendly {
            color: var(--red);
        }

        .loss-item {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 8px;
            padding: 5px 0;
            border-bottom: 1px solid rgba(255, 255, 255, 0.04);
            font-size: 0.82em;
        }

        .loss-item:last-child {
            border-bottom: none;
        }

        .loss-item-sub {
            font-size: 0.85em;
            color: var(--text-muted);
        }

        .empty-note {
            font-size: 0.82em;
            color: var(--text-muted);
            font-style: italic;
            padding: 6px 2px;
        }

        .footer-bar {
            text-align: center;
            font-size: 0.68em;
            letter-spacing: 1.5px;
            text-transform: uppercase;
            color: var(--text-dim);
            padding: 6px 0 2px;
        }

        @media (max-width: 720px) {
            body {
                padding: 10px;
            }

            .banner-top {
                flex-direction: column;
                text-align: center;
            }

            .outcome-wrap {
                align-items: center;
            }

            .tally-strip {
                flex-direction: column;
            }

            .theater-col {
                flex-direction: row;
                flex-wrap: wrap;
                justify-content: center;
                max-width: none;
                gap: 6px 12px;
            }

            .counters-grid {
                width: 100%;
                grid-template-columns: repeat(auto-fit, minmax(92px, 1fr));
            }

            .tf-columns,
            .losses-grid {
                grid-template-columns: 1fr;
            }

            .exp-row {
                grid-template-columns: 56px 1fr 52px;
            }

            .exp-bar-track {
                display: none;
            }
        }
    </style>
</head>

<body>
    <!-- Bridge 1 Injection Slot (Preserved by EscapePercentsButKeep_s) -->
    <input type="hidden" id="model_data" value="%s">
    <input type="hidden" id="egs_confirmed" name="egs_confirmed" value="true">

    <div class="container">
        <!-- Top Scoreboard Banner -->
        <div class="scoreboard-banner rn-accent" id="banner-card">
            <div class="banner-top">
                <div class="crest-wrap" id="left-crest"></div>
                <div class="title-center">
                    <div class="super-title" id="ui-super-title">MINISTRY OF DEFENCE // CAMPAIGN DEBRIEF</div>
                    <div class="main-heading">CAMPAIGN SCOREBOARD</div>
                    <div class="taskforce-sub" id="ui-tf-campaign">TASK FORCE 317</div>
                    <div class="campaign-meta" id="ui-dates">CAMPAIGN RECORD</div>
                </div>
                <div class="outcome-wrap">
                    <div id="right-flag"></div>
                    <div class="outcome-badge victory" id="ui-outcome">VICTORY</div>
                    <div class="score-pill" id="ui-score">SCORE: <span>0</span></div>
                </div>
            </div>

            <!-- Sea Power Headline Silhouette Counters -->
            <div class="tally-strip">
                <div class="theater-col left" id="ui-theater-left"></div>
                <div class="counters-grid" id="ui-counters"></div>
                <div class="theater-col right" id="ui-theater-right"></div>
            </div>
        </div>

        <!-- Section 1: Mission Objectives -->
        <details class="section-box" open>
            <summary>
                <div class="summary-left">
                    <span class="summary-chevron">&#9658;</span>
                    <span class="summary-title">Mission Objectives</span>
                </div>
                <span class="summary-meta" id="meta-objectives">0 / 0 COMPLETED</span>
            </summary>
            <div class="section-body">
                <div class="objectives-list" id="ui-objectives"></div>
            </div>
        </details>

        <!-- Section 2: Task Force Units -->
        <details class="section-box" open>
            <summary>
                <div class="summary-left">
                    <span class="summary-chevron">&#9658;</span>
                    <span class="summary-title">Task Force Units</span>
                </div>
                <span class="summary-meta" id="meta-tf">0 SURFACE &bull; 0 AIR</span>
            </summary>
            <div class="section-body">
                <div class="tf-columns">
                    <div class="tf-col">
                        <div class="tf-col-header">
                            <span>Surface / Subsurface Units</span>
                            <span id="count-surface">0</span>
                        </div>
                        <div id="ui-surface-list" class="tf-col"></div>
                    </div>
                    <div class="tf-col">
                        <div class="tf-col-header">
                            <span>Attached Air Units &amp; Squadrons</span>
                            <span id="count-air">0</span>
                        </div>
                        <div id="ui-air-list" class="tf-col"></div>
                    </div>
                </div>
            </div>
        </details>

        <!-- Section 3: Ordnance & Munitions Expended -->
        <details class="section-box">
            <summary>
                <div class="summary-left">
                    <span class="summary-chevron">&#9658;</span>
                    <span class="summary-title">Ordnance &amp; Munitions Expended</span>
                </div>
                <span class="summary-meta" id="meta-exp">0 TOTAL EXPENDED</span>
            </summary>
            <div class="section-body">
                <div class="exp-summary" id="ui-exp-summary"></div>
                <div class="exp-list" id="ui-exp-list"></div>
            </div>
        </details>

        <!-- Section 4: Combat Losses Breakdown -->
        <details class="section-box">
            <summary>
                <div class="summary-left">
                    <span class="summary-chevron">&#9658;</span>
                    <span class="summary-title">Combat Losses Breakdown</span>
                </div>
                <span class="summary-meta" id="meta-losses">ENEMY 0 &bull; FRIENDLY 0</span>
            </summary>
            <div class="section-body">
                <div class="losses-grid">
                    <div class="loss-col">
                        <div class="loss-col-title enemy" id="title-enemy-losses">Enemy Losses (Player Kills)</div>
                        <div id="ui-enemy-losses"></div>
                    </div>
                    <div class="loss-col">
                        <div class="loss-col-title friendly" id="title-friendly-losses">Friendly Losses</div>
                        <div id="ui-friendly-losses"></div>
                    </div>
                </div>
            </div>
        </details>

        <div class="footer-bar" id="ui-footer">
            EGS CAMPAIGN SCOREBOARD // STANDALONE DEBRIEF SYSTEM
        </div>
    </div>

    <script>
        function escHtml(str) {
            return String(str == null ? '' : str)
                .replace(/&/g, '&amp;')
                .replace(/</g, '&lt;')
                .replace(/>/g, '&gt;')
                .replace(/"/g, '&quot;')
                .replace(/'/g, '&#39;');
        }

        // Royal Navy & Generic Naval Emblems
        const EMBLEMS = {
            rnCrest: `<svg class="crest-svg" viewBox="0 0 44 44" width="42" height="42">
                <circle cx="22" cy="22" r="20" fill="#091122" stroke="#d4af37" stroke-width="1.6"/>
                <circle cx="22" cy="22" r="17" fill="none" stroke="rgba(212,175,55,0.4)" stroke-dasharray="2 2" stroke-width="0.8"/>
                <path d="M14 13 L17 9 L22 12 L27 9 L30 13 Z" fill="#d4af37"/>
                <circle cx="22" cy="14" r="2.2" stroke="#d4af37" stroke-width="1.6" fill="none"/>
                <path d="M22 14 L22 33 M17 18 L27 18 M15 29 C18 35 26 35 29 29" stroke="#d4af37" stroke-width="2" stroke-linecap="round" fill="none"/>
                <path d="M19 19 Q25 21 21 27" stroke="rgba(212,175,55,0.7)" stroke-width="1" fill="none"/>
            </svg>`,
            genericCrest: `<svg class="crest-svg" viewBox="0 0 44 44" width="42" height="42">
                <circle cx="22" cy="22" r="20" fill="#091122" stroke="#00d2ff" stroke-width="1.6"/>
                <polygon points="22,6 26,16 37,16 28,23 31,34 22,27 13,34 16,23 7,16 18,16" fill="rgba(0,210,255,0.22)" stroke="#00d2ff" stroke-width="1.4"/>
            </svg>`,
            unionFlag: `<svg class="flag-svg" viewBox="0 0 60 36" width="50" height="30">
                <clipPath id="uf-clip"><rect width="60" height="36" rx="4"/></clipPath>
                <g clip-path="url(#uf-clip)">
                    <rect width="60" height="36" fill="#00247d"/>
                    <path d="M0 0 L60 36 M60 0 L0 36" stroke="#ffffff" stroke-width="6"/>
                    <path d="M0 0 L60 36 M60 0 L0 36" stroke="#c8102e" stroke-width="3"/>
                    <path d="M30 0 L30 36 M0 18 L60 18" stroke="#ffffff" stroke-width="10"/>
                    <path d="M30 0 L30 36 M0 18 L60 18" stroke="#c8102e" stroke-width="6"/>
                </g>
                <rect width="60" height="36" rx="4" fill="none" stroke="rgba(212,175,55,0.6)" stroke-width="1.2"/>
            </svg>`
        };

        // Headline Silhouette Counters (Sea Power Tribute)
        const COUNTER_ICONS = {
            objectives: `<svg viewBox="0 0 36 24" width="32" height="22" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><circle cx="18" cy="12" r="9" fill="currentColor" fill-opacity="0.14"/><path d="M13 12l3.5 3.5L23 9"/></svg>`,
            shipSunk: `<svg viewBox="0 0 40 24" width="38" height="22" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"><g transform="rotate(-14 20 14)"><path d="M5 15 L9 18 L32 18 L35 14 L27 13 L9 13 Z" fill="currentColor" fill-opacity="0.22"/><path d="M16 13 L18 8 L22 8 L23 13"/><line x1="20" y1="8" x2="20" y2="5"/></g><path d="M2 20 Q10 18 20 20 T38 20" stroke-opacity="0.7"/></svg>`,
            subSunk: `<svg viewBox="0 0 40 24" width="38" height="22" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"><g transform="rotate(14 20 13)"><path d="M6 13 C6 10 10 9 18 9 L30 9 C33 9 34 11 34 12 C34 14 33 15 30 15 L18 15 C10 15 6 14 6 13 Z" fill="currentColor" fill-opacity="0.22"/><path d="M14 9 L15 5 L19 5 L20 9"/></g><path d="M2 20 Q10 18 20 20 T38 20" stroke-opacity="0.7"/></svg>`,
            airDown: `<svg viewBox="0 0 40 24" width="38" height="22" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"><g transform="rotate(28 20 11)"><path d="M6 12 L27 12 L33 9 L33 12 L28 14 L12 14 Z" fill="currentColor" fill-opacity="0.22"/><path d="M16 12 L13 6 L17 6 L22 12"/></g><path d="M11 5 L7 3 M15 8 L10 7" stroke-dasharray="2 2" stroke-opacity="0.75"/></svg>`,
            facility: `<svg viewBox="0 0 40 24" width="38" height="22" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"><path d="M6 20 L34 20 M10 20 L10 12 L18 12 L18 20 M22 20 L25 9 L28 20" fill="currentColor" fill-opacity="0.18"/><path d="M23 7 Q26 4 29 7 M21 5 Q26 1 31 5" stroke-opacity="0.7"/></svg>`
        };

        // RN CIC Tactical HUD Vector Unit Silhouettes
        const UNIT_SVGS = {
            carrier: `<svg viewBox="0 0 80 38" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9 L3 3 L9 3 M71 3 L77 3 L77 9 M3 29 L3 35 L9 35 M71 35 L77 35 L77 29" stroke-width="1.1" stroke-opacity="0.48"/><line x1="6" y1="28.5" x2="54" y2="28.5" stroke-width="0.7" stroke-opacity="0.35" stroke-dasharray="2 2"/><path d="M8 17 L18 19.5 L70 19.5 L72 22 L67 27 L13 27 L9 22 Z" fill="currentColor" fill-opacity="0.2" stroke-width="1.2"/><path d="M24 19.5 L25.5 13.5 L31 13.5 L32 19.5 M45 19.5 L46.5 12.5 L53 12.5 L54.5 19.5" fill="currentColor" fill-opacity="0.35" stroke-width="1"/><line x1="49.8" y1="12.5" x2="49.8" y2="7.5" stroke-width="1"/><path d="M12 23 L66 23" stroke-width="0.7" stroke-opacity="0.6" stroke-dasharray="3 2"/><text x="73" y="33.5" text-anchor="end" fill="currentColor" stroke="none" font-family="Consolas, monospace" font-size="6.8" font-weight="800">CVF</text></svg>`,
            destroyer: `<svg viewBox="0 0 80 38" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9 L3 3 L9 3 M71 3 L77 3 L77 9 M3 29 L3 35 L9 35 M71 35 L77 35 L77 29" stroke-width="1.1" stroke-opacity="0.48"/><line x1="6" y1="28.5" x2="54" y2="28.5" stroke-width="0.7" stroke-opacity="0.35" stroke-dasharray="2 2"/><path d="M9 22 L14 27 L67 27 L70 22 L59 21 L55 18 L45 18 L42 11.5 L37 11.5 L35 18 L25 18 L23 20 L15 21 Z" fill="currentColor" fill-opacity="0.22" stroke-width="1.2"/><circle cx="39.5" cy="7.5" r="2.2" fill="currentColor" fill-opacity="0.5" stroke-width="1"/><path d="M35 4.8 A6.5 6.5 0 0 1 44 4.8 M33 3 A9 9 0 0 1 46 3" stroke-width="0.8" stroke-opacity="0.7"/><text x="73" y="33.5" text-anchor="end" fill="currentColor" stroke="none" font-family="Consolas, monospace" font-size="6.8" font-weight="800">DDG</text></svg>`,
            frigate: `<svg viewBox="0 0 80 38" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9 L3 3 L9 3 M71 3 L77 3 L77 9 M3 29 L3 35 L9 35 M71 35 L77 35 L77 29" stroke-width="1.1" stroke-opacity="0.48"/><line x1="6" y1="28.5" x2="54" y2="28.5" stroke-width="0.7" stroke-opacity="0.35" stroke-dasharray="2 2"/><path d="M9 22.5 L14 27 L68 27 L71 23 L59 21.5 L53 18 L43 18 L40 13.5 L36 13.5 L34 18 L24 18.5 L17 21 Z" fill="currentColor" fill-opacity="0.22" stroke-width="1.2"/><line x1="38" y1="13.5" x2="38" y2="7.5" stroke-width="1.1"/><rect x="36" y="7" width="4" height="1.8" fill="currentColor" fill-opacity="0.5" stroke-width="0.8"/><path d="M27 14.5 L27 10.5 M25.5 11.5 L28.5 11.5" stroke-width="1"/><text x="73" y="33.5" text-anchor="end" fill="currentColor" stroke="none" font-family="Consolas, monospace" font-size="6.8" font-weight="800">FFG</text></svg>`,
            submarine: `<svg viewBox="0 0 80 38" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9 L3 3 L9 3 M71 3 L77 3 L77 9 M3 29 L3 35 L9 35 M71 35 L77 35 L77 29" stroke-width="1.1" stroke-opacity="0.48"/><path d="M11 20 C11 16.5 17 15 27 15 L58 15.5 C65 15.8 68 18 69 20 C68 22 65 24 58 24.5 L27 24.5 C17 24.5 11 23.5 11 20 Z" fill="currentColor" fill-opacity="0.22" stroke-width="1.2"/><path d="M25 15 L27 9.5 L34 9.5 L35.5 15 Z" fill="currentColor" fill-opacity="0.4" stroke-width="1"/><line x1="29.5" y1="9.5" x2="29.5" y2="6" stroke-width="1"/><path d="M62 15.5 L65 12 M62 24.5 L65 28" stroke-width="1.1"/><path d="M8.5 17 A5 5 0 0 0 8.5 23 M6 15 A8 8 0 0 0 6 25" stroke-width="0.8" stroke-opacity="0.65"/><text x="73" y="33.5" text-anchor="end" fill="currentColor" stroke="none" font-family="Consolas, monospace" font-size="6.8" font-weight="800">SSN</text></svg>`,
            amphibious: `<svg viewBox="0 0 80 38" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9 L3 3 L9 3 M71 3 L77 3 L77 9 M3 29 L3 35 L9 35 M71 35 L77 35 L77 29" stroke-width="1.1" stroke-opacity="0.48"/><line x1="6" y1="28.5" x2="54" y2="28.5" stroke-width="0.7" stroke-opacity="0.35" stroke-dasharray="2 2"/><path d="M9 20 L13 27 L68 27 L71 22 L68 19 L40 19 L37 12.5 L21 12.5 L18 19 L11 19 Z" fill="currentColor" fill-opacity="0.22" stroke-width="1.2"/><path d="M25 12.5 L26 8.5 L29.5 8.5 L30.5 12.5 M44 19 L46 12.5 L49.5 16 M53 19 L55 13 L58 16.5" stroke-width="1"/><line x1="40" y1="19" x2="68" y2="19" stroke-width="0.8" stroke-dasharray="2 2"/><text x="73" y="33.5" text-anchor="end" fill="currentColor" stroke="none" font-family="Consolas, monospace" font-size="6.8" font-weight="800">LSD</text></svg>`,
            tanker: `<svg viewBox="0 0 80 38" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9 L3 3 L9 3 M71 3 L77 3 L77 9 M3 29 L3 35 L9 35 M71 35 L77 35 L77 29" stroke-width="1.1" stroke-opacity="0.48"/><line x1="6" y1="28.5" x2="54" y2="28.5" stroke-width="0.7" stroke-opacity="0.35" stroke-dasharray="2 2"/><path d="M9 21 L13 27 L67 27 L70 22.5 L67 20 L57 20 L55 12.5 L47 12.5 L44 20 L14 20 L11 18 Z" fill="currentColor" fill-opacity="0.22" stroke-width="1.2"/><path d="M22 20 L22 11 M25 20 L25 11 M34 20 L34 11 M37 20 L37 11 M21 12 L38 12" stroke-width="1"/><text x="73" y="33.5" text-anchor="end" fill="currentColor" stroke="none" font-family="Consolas, monospace" font-size="6.8" font-weight="800">AOR</text></svg>`,
            sealift: `<svg viewBox="0 0 80 38" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9 L3 3 L9 3 M71 3 L77 3 L77 9 M3 29 L3 35 L9 35 M71 35 L77 35 L77 29" stroke-width="1.1" stroke-opacity="0.48"/><line x1="6" y1="28.5" x2="50" y2="28.5" stroke-width="0.7" stroke-opacity="0.35" stroke-dasharray="2 2"/><path d="M9 18 L13 27 L67 27 L70 21.5 L67 15 L55 15 L55 19 L14 19 Z" fill="currentColor" fill-opacity="0.22" stroke-width="1.2"/><path d="M56 15 L56 10.5 L63 10.5 L63 15" fill="currentColor" fill-opacity="0.4" stroke-width="1"/><rect x="19" y="15.5" width="9" height="3.5" stroke-width="0.9"/><rect x="30" y="15.5" width="9" height="3.5" stroke-width="0.9"/><rect x="41" y="15.5" width="9" height="3.5" stroke-width="0.9"/><line x1="13" y1="22.5" x2="65" y2="22.5" stroke-width="0.8" stroke-dasharray="3 2"/><text x="73" y="33.5" text-anchor="end" fill="currentColor" stroke="none" font-family="Consolas, monospace" font-size="6.8" font-weight="800">RORO</text></svg>`,
            fighter: `<svg viewBox="0 0 80 38" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9 L3 3 L9 3 M71 3 L77 3 L77 9 M3 29 L3 35 L9 35 M71 35 L77 35 L77 29" stroke-width="1.1" stroke-opacity="0.48"/><path d="M40 4 L43 10 L56 18.5 L56 22 L43.5 21 L49 27.5 L47.5 29.5 L42 27.5 L40 29.5 L38 27.5 L32.5 29.5 L31 27.5 L36.5 21 L24 22 L24 18.5 L37 10 Z" fill="currentColor" fill-opacity="0.22" stroke-width="1.2"/><line x1="40" y1="6" x2="40" y2="27" stroke-width="0.7" stroke-opacity="0.5"/><line x1="27" y1="19.5" x2="34" y2="19.5" stroke-width="0.7" stroke-opacity="0.5"/><line x1="46" y1="19.5" x2="53" y2="19.5" stroke-width="0.7" stroke-opacity="0.5"/><text x="73" y="33.5" text-anchor="end" fill="currentColor" stroke="none" font-family="Consolas, monospace" font-size="6.8" font-weight="800">FTR</text></svg>`,
            helo_asw: `<svg viewBox="0 0 80 38" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9 L3 3 L9 3 M71 3 L77 3 L77 9 M3 29 L3 35 L9 35 M71 35 L77 35 L77 29" stroke-width="1.1" stroke-opacity="0.48"/><path d="M16 19.5 C16 15.5 21 14 29 14 L44 14 L48 16.5 L62 17 L66 11 L68 11 L66.5 18.5 L62 19.5 L47 21 L43 23.5 L21 23.5 C17 23.5 16 21.5 16 19.5 Z" fill="currentColor" fill-opacity="0.22" stroke-width="1.2"/><line x1="33" y1="14" x2="33" y2="9.5" stroke-width="1.2"/><line x1="11" y1="9.5" x2="55" y2="9.5" stroke-width="1.4"/><circle cx="37" cy="29.5" r="1.5" fill="currentColor"/><path d="M33 27.5 A6 6 0 0 0 41 27.5 M30 29 A10 10 0 0 0 44 29" stroke-width="0.8" stroke-opacity="0.65"/><text x="73" y="33.5" text-anchor="end" fill="currentColor" stroke="none" font-family="Consolas, monospace" font-size="6.8" font-weight="800">ASW</text></svg>`,
            helo_attack: `<svg viewBox="0 0 80 38" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9 L3 3 L9 3 M71 3 L77 3 L77 9 M3 29 L3 35 L9 35 M71 35 L77 35 L77 29" stroke-width="1.1" stroke-opacity="0.48"/><path d="M14 21 L18 18 L24 15.5 L35 15.5 L43 17.5 L64 18.5 L68 12.5 L70 12.5 L68 20 L64 21 L43 22 L37 23.5 L18 23 Z" fill="currentColor" fill-opacity="0.22" stroke-width="1.2"/><line x1="34" y1="15.5" x2="34" y2="7" stroke-width="1.2"/><rect x="31" y="5" width="6" height="2.6" rx="1" fill="currentColor" fill-opacity="0.55" stroke-width="0.9"/><line x1="11" y1="10" x2="56" y2="10" stroke-width="1.4"/><line x1="25" y1="23.5" x2="23" y2="27.5" stroke-width="1"/><path d="M8 20 L13 18.5 M8 22.5 L13 22" stroke-width="0.8" stroke-opacity="0.65"/><text x="73" y="33.5" text-anchor="end" fill="currentColor" stroke="none" font-family="Consolas, monospace" font-size="6.8" font-weight="800">ATK</text></svg>`,
            helo_tandem: `<svg viewBox="0 0 80 38" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9 L3 3 L9 3 M71 3 L77 3 L77 9 M3 29 L3 35 L9 35 M71 35 L77 35 L77 29" stroke-width="1.1" stroke-opacity="0.48"/><path d="M18 20 C18 16 21 15 26 15 L52 15 C57 15 61 17 61 21 L57 24 L21 24 Z" fill="currentColor" fill-opacity="0.22" stroke-width="1.2"/><path d="M23 15 L23 10" stroke-width="1.2"/><line x1="8" y1="10" x2="38" y2="10" stroke-width="1.4"/><path d="M55 15.5 L55 8" stroke-width="1.2"/><line x1="40" y1="8" x2="70" y2="8" stroke-width="1.4"/><line x1="25" y1="22" x2="52" y2="22" stroke-width="0.8" stroke-opacity="0.55"/><line x1="24" y1="24" x2="24" y2="27" stroke-width="1.1"/><line x1="53" y1="24" x2="53" y2="27" stroke-width="1.1"/><text x="73" y="33.5" text-anchor="end" fill="currentColor" stroke="none" font-family="Consolas, monospace" font-size="6.8" font-weight="800">HVY</text></svg>`,
            helo_aew: `<svg viewBox="0 0 80 38" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9 L3 3 L9 3 M71 3 L77 3 L77 9 M3 29 L3 35 L9 35 M71 35 L77 35 L77 29" stroke-width="1.1" stroke-opacity="0.48"/><path d="M16 18.5 C16 14.5 21 13 29 13 L44 13 L48 15.5 L62 16 L66 10 L68 10 L66.5 17.5 L62 18.5 L47 20 L43 22 L21 22 C17 22 16 20.5 16 18.5 Z" fill="currentColor" fill-opacity="0.22" stroke-width="1.2"/><line x1="33" y1="13" x2="33" y2="8.5" stroke-width="1.2"/><line x1="11" y1="8.5" x2="55" y2="8.5" stroke-width="1.4"/><circle cx="24" cy="24" r="3.6" fill="currentColor" fill-opacity="0.45" stroke-width="1"/><path d="M19 29 A7 7 0 0 0 29 29 M16 31.5 A11 11 0 0 0 32 31.5" stroke-width="0.8" stroke-opacity="0.65"/><text x="73" y="33.5" text-anchor="end" fill="currentColor" stroke="none" font-family="Consolas, monospace" font-size="6.8" font-weight="800">AEW</text></svg>`,
            plane_aew: `<svg viewBox="0 0 80 38" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9 L3 3 L9 3 M71 3 L77 3 L77 9 M3 29 L3 35 L9 35 M71 35 L77 35 L77 29" stroke-width="1.1" stroke-opacity="0.48"/><path d="M10 21 C10 19 15 18 22 18 L57 18 L64 9 L68 9 L64.5 18 L69 19.5 L63 21.5 L21 21.5 C15 21.5 10 21.8 10 21 Z" fill="currentColor" fill-opacity="0.22" stroke-width="1.2"/><rect x="36" y="12" width="16" height="2.2" fill="currentColor" fill-opacity="0.55" stroke-width="0.9"/><line x1="40" y1="14.2" x2="40" y2="18" stroke-width="1.2"/><line x1="48" y1="14.2" x2="48" y2="18" stroke-width="1.2"/><path d="M38 9 A9 9 0 0 1 50 9 M35 6.5 A13 13 0 0 1 53 6.5" stroke-width="0.8" stroke-opacity="0.68"/><text x="73" y="33.5" text-anchor="end" fill="currentColor" stroke="none" font-family="Consolas, monospace" font-size="6.8" font-weight="800">AEW</text></svg>`,
            plane_elint: `<svg viewBox="0 0 80 38" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9 L3 3 L9 3 M71 3 L77 3 L77 9 M3 29 L3 35 L9 35 M71 35 L77 35 L77 29" stroke-width="1.1" stroke-opacity="0.48"/><path d="M12 20 C10 20 10 18 13 17.5 L20 17 L57 17 L64 8.5 L68 8.5 L64.5 17 L69 18.5 L63 20.5 L20 20.5 C16 21.5 13 21.5 12 20 Z" fill="currentColor" fill-opacity="0.22" stroke-width="1.2"/><path d="M22 20.5 C24 22.5 31 22.5 34 20.5" fill="currentColor" fill-opacity="0.4" stroke-width="1"/><line x1="35" y1="17" x2="35" y2="13.5" stroke-width="1"/><line x1="45" y1="17" x2="45" y2="14" stroke-width="1"/><line x1="39" y1="20.5" x2="39" y2="24" stroke-width="1"/><line x1="48" y1="20.5" x2="48" y2="23.5" stroke-width="1"/><path d="M25 25.5 A7 7 0 0 0 33 25.5 M22 28 A11 11 0 0 0 36 28" stroke-width="0.8" stroke-opacity="0.65"/><text x="73" y="33.5" text-anchor="end" fill="currentColor" stroke="none" font-family="Consolas, monospace" font-size="6.8" font-weight="800">ISR</text></svg>`,
            plane_mpa: `<svg viewBox="0 0 80 38" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9 L3 3 L9 3 M71 3 L77 3 L77 9 M3 29 L3 35 L9 35 M71 35 L77 35 L77 29" stroke-width="1.1" stroke-opacity="0.48"/><path d="M10 20 C10 18 15 17 22 17 L57 17 L64 8.5 L68 8.5 L64.5 17 L73 18.5 L64.5 20 L60 20.8 L21 20.8 C15 20.8 10 21 10 20 Z" fill="currentColor" fill-opacity="0.22" stroke-width="1.2"/><path d="M33 20.8 L41 26 L45.5 26 L40 20.8 Z" fill="currentColor" fill-opacity="0.4" stroke-width="0.9"/><line x1="65" y1="18.5" x2="74" y2="18.5" stroke-width="1"/><path d="M27 25 A6 6 0 0 0 34 25 M24 27.5 A10 10 0 0 0 37 27.5" stroke-width="0.8" stroke-opacity="0.6"/><text x="73" y="33.5" text-anchor="end" fill="currentColor" stroke="none" font-family="Consolas, monospace" font-size="6.8" font-weight="800">MPA</text></svg>`,
            plane_tanker: `<svg viewBox="0 0 80 38" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9 L3 3 L9 3 M71 3 L77 3 L77 9 M3 29 L3 35 L9 35 M71 35 L77 35 L77 29" stroke-width="1.1" stroke-opacity="0.48"/><path d="M10 19 C10 17 15 16 23 16 L56 16 L63 7.5 L67 7.5 L63.5 16 L68 17.5 L62 19.5 L22 19.5 C15 19.5 10 19.8 10 19 Z" fill="currentColor" fill-opacity="0.22" stroke-width="1.2"/><path d="M33 19.5 L39 24.5 L43 24.5 L38 19.5 Z" fill="currentColor" fill-opacity="0.4" stroke-width="0.9"/><line x1="49" y1="19.5" x2="62" y2="25.5" stroke-width="1.1" stroke-dasharray="2 1.5"/><path d="M62 24 L65 25.5 L62 27 Z" fill="currentColor" fill-opacity="0.5" stroke-width="0.9"/><text x="73" y="33.5" text-anchor="end" fill="currentColor" stroke="none" font-family="Consolas, monospace" font-size="6.8" font-weight="800">AAR</text></svg>`,
            plane_transport: `<svg viewBox="0 0 80 38" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9 L3 3 L9 3 M71 3 L77 3 L77 9 M3 29 L3 35 L9 35 M71 35 L77 35 L77 29" stroke-width="1.1" stroke-opacity="0.48"/><path d="M10 19 C10 15.5 15 14.5 23 14.5 L55 14.5 L61 6.5 L65 6.5 L61 15.5 L56 21.5 L21 21.5 C15 21.5 10 20.8 10 19 Z" fill="currentColor" fill-opacity="0.22" stroke-width="1.2"/><line x1="57" y1="6.5" x2="68" y2="6.5" stroke-width="1.6"/><path d="M31 14.5 L38 14.5 L41 19 L34 19 Z" fill="currentColor" fill-opacity="0.35" stroke-width="0.8"/><line x1="48" y1="17" x2="58" y2="19.5" stroke-width="0.8" stroke-dasharray="2 1.5"/><text x="73" y="33.5" text-anchor="end" fill="currentColor" stroke="none" font-family="Consolas, monospace" font-size="6.8" font-weight="800">LOG</text></svg>`,
            uav_drone: `<svg viewBox="0 0 80 38" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9 L3 3 L9 3 M71 3 L77 3 L77 9 M3 29 L3 35 L9 35 M71 35 L77 35 L77 29" stroke-width="1.1" stroke-opacity="0.48"/><path d="M40 5 L42 15 L71 16.5 L71 18.5 L41.5 18 L41.5 25 L47 29.5 L45.5 31 L40 27.5 L34.5 31 L33 29.5 L38.5 25 L38.5 18 L9 18.5 L9 16.5 L38 15 Z" fill="currentColor" fill-opacity="0.22" stroke-width="1.2"/><circle cx="40" cy="8.5" r="1.4" fill="currentColor"/><path d="M36 5.5 A5 5 0 0 1 44 5.5" stroke-width="0.8" stroke-opacity="0.65"/><text x="73" y="33.5" text-anchor="end" fill="currentColor" stroke="none" font-family="Consolas, monospace" font-size="6.8" font-weight="800">UAV</text></svg>`
        };

        function getUnitSvg(unit) {
            const name = ((unit.name || '') + ' ' + (unit.classname || '')).toLowerCase();
            const sub = (unit.subtype || '').toLowerCase();
            const type = (unit.type || '').toLowerCase();

            if (type === 'submarine' || sub.includes('sub') || name.includes('astute') || name.includes('trafalgar') || name.includes('type 209')) {
                return UNIT_SVGS.submarine;
            }
            if (type === 'aircraft') {
                if (sub.includes('uav') || name.includes('uav') || name.includes('protector') || name.includes('peregrine') || name.includes('mojave') || name.includes('puma') || name.includes('malloy') || name.includes('proteus') || name.includes('scaneagle') || name.includes('drone')) {
                    return UNIT_SVGS.uav_drone;
                }
                if (name.includes('apache') || sub.includes('attack_helo') || sub.includes('attack helicopter')) {
                    return UNIT_SVGS.helo_attack;
                }
                if (name.includes('chinook') || name.includes('ch-47') || name.includes('mh-47')) {
                    return UNIT_SVGS.helo_tandem;
                }
                if (name.includes('crowsnest') || name.includes('asac')) {
                    return UNIT_SVGS.helo_aew;
                }
                if (name.includes('merlin') || name.includes('wildcat') || name.includes('seahawk') || sub.includes('helo') || sub.includes('helicopter') || sub.includes('utility')) {
                    return UNIT_SVGS.helo_asw;
                }
                if (name.includes('wedgetail') || name.includes('e-7') || name.includes('e-3') || name.includes('e-2') || sub.includes('early_warning') || sub.includes('aew')) {
                    return UNIT_SVGS.plane_aew;
                }
                if (name.includes('rivet') || name.includes('rc-135') || sub.includes('elint') || sub.includes('sigint')) {
                    return UNIT_SVGS.plane_elint;
                }
                if (name.includes('poseidon') || name.includes('p-8') || name.includes('p-3') || name.includes('orion') || sub.includes('patrol')) {
                    return UNIT_SVGS.plane_mpa;
                }
                if (name.includes('voyager') || name.includes('kc-') || sub.includes('tanker')) {
                    return UNIT_SVGS.plane_tanker;
                }
                if (name.includes('globemaster') || name.includes('c-17') || name.includes('a400m') || name.includes('atlas') || name.includes('c-130') || sub.includes('transport')) {
                    return UNIT_SVGS.plane_transport;
                }
                return UNIT_SVGS.fighter;
            }

            // Surface Ships
            if (sub === 'carrier' || sub === 'cv' || sub === 'cvn' || name.includes('queen elizabeth') || name.includes('prince of wales') || name.includes('carrier')) {
                return UNIT_SVGS.carrier;
            }
            if (sub === 'ddg' || sub.includes('destroyer') || name.includes('type 45') || name.includes('daring') || name.includes('dauntless') || name.includes('diamond') || name.includes('dragon') || name.includes('defender') || name.includes('duncan')) {
                return UNIT_SVGS.destroyer;
            }
            if (sub === 'amphibious' || sub === 'lhd' || sub === 'lpd' || sub === 'lsd' || name.includes('bay') || name.includes('albion') || name.includes('bulwark')) {
                return UNIT_SVGS.amphibious;
            }
            if (name.includes('tide') || name.includes('wave') || name.includes('fort victoria') || name.includes('tanker') || sub.includes('oiler')) {
                return UNIT_SVGS.tanker;
            }
            if (sub === 'auxiliary' || name.includes('point') || name.includes('canberra') || name.includes('liner') || name.includes('ro-ro') || name.includes('stuft') || name.includes('mv ')) {
                return UNIT_SVGS.sealift;
            }
            return UNIT_SVGS.frigate;
        }

        function getMockModel() {
            return {
                superTitle: "MINISTRY OF DEFENCE // CAMPAIGN DEBRIEF",
                campaignTitle: "OPERATION RECORPORATE — FALKLANDS 2027",
                taskForceName: "TASK FORCE 317",
                dateSpan: "26 DEC 2027 — 18 JAN 2028",
                durationText: "23d 06h Elapsed",
                showRoyalNavyBranding: true,
                playerSide: "UK",
                enemyLabel: "ARGENTINA",
                score: 685,
                victoryThreshold: 500,
                isVictory: true,
                outcomeLabel: "VICTORY",
                theaterTagsLeft: ["ASCENSION ISLAND", "SOUTH ATLANTIC", "SAN CARLOS", "FALKLAND SOUND"],
                theaterTagsRight: ["MOUNT PLEASANT", "PORT STANLEY", "GOOSE GREEN", "TEAL INLET"],
                counters: {
                    objectivesCompleted: 4,
                    objectivesTotal: 5,
                    shipsSunk: 6,
                    subsSunk: 2,
                    aircraftDown: 28,
                    facilitiesDestroyed: 14
                },
                objectives: [
                    { key: "OBJ_ASCENSION", title: "Midway Staging at Ascension Island", description: "Assemble Task Force 317 and embark amphibious stores", status: "completed", badge: "COMPLETED", note: "Arrived 04 Jan 2028" },
                    { key: "OBJ_SEA_CONTROL", title: "Establish Sea & Subsurface Control", description: "Neutralize Argentine naval and SSK threats in the Falklands AoO", status: "completed", badge: "COMPLETED", note: "Both Type 209 submarines neutralized" },
                    { key: "OBJ_STANLEY", title: "Liberate Port Stanley & Mount Pleasant", description: "Secure key strategic sectors on East Falkland", status: "completed", badge: "COMPLETED", note: "" },
                    { key: "OBJ_CONSOLIDATION", title: "Mount Pleasant Consolidation Airlift", description: "Ferry 6x Typhoon FGR.4 and C-17 radar/SAM batteries", status: "partial", badge: "PARTIAL", note: "6x Typhoons staged; 1 C-17 sortie pending" },
                    { key: "OBJ_ZERO_ESCORTS", title: "Preserve Escort Screen Intact", description: "Complete campaign without losing any surface warship", status: "failed", badge: "FAILED", note: "HMS Daring lost to Exocet saturation strike" }
                ],
                surfaceUnits: [
                    { name: "HMS Queen Elizabeth", classname: "Queen Elizabeth [CVF]", type: "Ship", subtype: "Carrier", proficiency: "Veteran", status: "INTACT", damagePct: 0 },
                    { name: "HMS St Albans", classname: "Type 23 Duke [Batch 3]", type: "Ship", subtype: "Frigate", proficiency: "Veteran", status: "DAMAGED", damagePct: 18, fires: false, flood: true },
                    { name: "HMS Glasgow", classname: "Type 26 City", type: "Ship", subtype: "Frigate", proficiency: "Regular", status: "INTACT", damagePct: 0 },
                    { name: "HMS Anson", classname: "Astute [SSN]", type: "Submarine", subtype: "Submarine", proficiency: "Elite", status: "INTACT", damagePct: 0 },
                    { name: "RFA Lyme Bay", classname: "Bay [LSD(A)]", type: "Ship", subtype: "Amphibious", proficiency: "Regular", status: "INTACT", damagePct: 0 },
                    { name: "RFA Tideforce", classname: "Tide [AOR]", type: "Ship", subtype: "Tanker", proficiency: "Regular", status: "INTACT", damagePct: 0 },
                    { name: "HMS Daring", classname: "Type 45 Daring [Batch 2]", type: "Ship", subtype: "Destroyer", status: "SUNK", damagePct: 100 }
                ],
                airGroups: [
                    { classname: "F-35B Lightning II", count: 10, lost: 2, base: "HMS Queen Elizabeth", type: "Aircraft", subtype: "Fighter" },
                    { classname: "Typhoon FGR.4", count: 6, lost: 0, base: "RAF Mount Pleasant", type: "Aircraft", subtype: "Fighter" },
                    { classname: "Merlin HM.2", count: 4, lost: 1, base: "QE / Frigates", type: "Aircraft", subtype: "Helicopter" },
                    { classname: "Merlin ASaC.5 Crowsnest", count: 2, lost: 0, base: "HMS Queen Elizabeth", type: "Aircraft", subtype: "Helicopter" },
                    { classname: "Wildcat HMA.2", count: 3, lost: 0, base: "Tideforce / Escorts", type: "Aircraft", subtype: "Helicopter" },
                    { classname: "P-8A Poseidon MRA.1", count: 2, lost: 0, base: "RAF Lossiemouth", type: "Aircraft", subtype: "Maritime_PatrolAircraft" },
                    { classname: "E-7A Wedgetail AEW.1", count: 1, lost: 0, base: "RAF Brize Norton", type: "Aircraft", subtype: "Airborne_Early_Warning" },
                    { classname: "Protector RG.1 UAV", count: 2, lost: 1, base: "RAF Marham", type: "Aircraft", subtype: "UAV" }
                ],
                expenditures: [
                    { category: "SAM", name: "CAMM [Sea Ceptor]", count: 68 },
                    { category: "SAM", name: "Aster 30 PAAMS", count: 44 },
                    { category: "AAM", name: "MBDA Meteor BVRAAM", count: 32 },
                    { category: "STRIKE", name: "Paveway IV [500lb LGB/INS]", count: 28 },
                    { category: "STRIKE", name: "SPEAR 3", count: 18 },
                    { category: "ASW", name: "AN/SSQ-53F DIFAR Sonobuoy", count: 94 },
                    { category: "CRUISE", name: "UGM-109E Tomahawk Blk IV", count: 12 },
                    { category: "ASW", name: "Sting Ray Mod 1 LWT", count: 6 },
                    { category: "CM", name: "DLH Nulka Active Decoy", count: 22 }
                ],
                enemyNamedLosses: [
                    { name: "ARA Almirante Brown", classname: "MEKO 360H2", type: "Ship" },
                    { name: "ARA Heroina", classname: "MEKO 360H2", type: "Ship" },
                    { name: "ARA Salta", classname: "Type 209-1200", type: "Submarine" },
                    { name: "ARA San Luis", classname: "Type 209-1200", type: "Submarine" }
                ],
                enemyClassLosses: [
                    { name: "F-16AM Fighting Falcon MLU", type: "Aircraft", count: 16 },
                    { name: "A-4AR Fightinghawk", type: "Aircraft", count: 10 },
                    { name: "P-3B Orion", type: "Aircraft", count: 2 },
                    { name: "MEKO 140A16 Espora", type: "Ship", count: 4 },
                    { name: "SPYDER-MR SAM Battery", type: "Facility", count: 3 },
                    { name: "SSM Bty [MM.40 Exocet]", type: "Facility", count: 5 }
                ],
                friendlyNamedLosses: [
                    { name: "HMS Daring", classname: "Type 45 Daring [Batch 2]", type: "Ship" }
                ],
                friendlyClassLosses: [
                    { name: "F-35B Lightning II", type: "Aircraft", count: 2 },
                    { name: "Merlin HM.2", type: "Aircraft", count: 1 },
                    { name: "Protector RG.1 UAV", type: "Aircraft", count: 1 }
                ]
            };
        }

        function loadModel() {
            const el = document.getElementById('model_data');
            if (el && el.value && el.value !== '%s' && el.value.trim().length > 5) {
                try {
                    return JSON.parse(el.value);
                } catch (e1) {
                    try {
                        const decoded = el.value
                            .replace(/&quot;/g, '"')
                            .replace(/&lt;/g, '<')
                            .replace(/&gt;/g, '>')
                            .replace(/&amp;/g, '&');
                        return JSON.parse(decoded);
                    } catch (e2) {
                        console.error('EGS JSON parse error:', e2);
                    }
                }
            }
            return getMockModel();
        }

        function renderScoreboard(m) {
            const banner = document.getElementById('banner-card');
            if (m.showRoyalNavyBranding === false) {
                banner.classList.remove('rn-accent');
                document.getElementById('left-crest').innerHTML = EMBLEMS.genericCrest;
                document.getElementById('right-flag').innerHTML = '';
            } else {
                banner.classList.add('rn-accent');
                document.getElementById('left-crest').innerHTML = EMBLEMS.rnCrest;
                document.getElementById('right-flag').innerHTML = EMBLEMS.unionFlag;
            }

            document.getElementById('ui-super-title').textContent = m.superTitle || 'CAMPAIGN DEBRIEF';
            document.getElementById('ui-tf-campaign').textContent =
                (m.taskForceName ? m.taskForceName + '  //  ' : '') + (m.campaignTitle || 'CAMPAIGN SUMMARY');

            const metaParts = [];
            if (m.dateSpan) metaParts.push(m.dateSpan);
            if (m.durationText) metaParts.push(m.durationText);
            document.getElementById('ui-dates').textContent = metaParts.join('  |  ') || 'OPERATIONAL RECORD';

            const outcomeEl = document.getElementById('ui-outcome');
            outcomeEl.textContent = m.outcomeLabel || (m.isVictory ? 'VICTORY' : 'DEFEAT');
            outcomeEl.className = 'outcome-badge ' + (m.isVictory ? 'victory' : 'defeat');

            const scoreEl = document.getElementById('ui-score');
            if (m.victoryThreshold != null && Number(m.victoryThreshold) > 0) {
                scoreEl.innerHTML = 'SCORE: <span>' + escHtml(m.score) + '</span> / ' + escHtml(m.victoryThreshold);
            } else {
                scoreEl.innerHTML = 'SCORE: <span>' + escHtml(m.score) + '</span>';
            }

            // Theater tags
            const renderTags = (id, tags) => {
                const container = document.getElementById(id);
                if (!Array.isArray(tags) || tags.length === 0) {
                    container.style.display = 'none';
                    return;
                }
                container.style.display = 'flex';
                container.innerHTML = tags.map(t => `<div class="theater-tag">${escHtml(t)}</div>`).join('');
            };
            renderTags('ui-theater-left', m.theaterTagsLeft);
            renderTags('ui-theater-right', m.theaterTagsRight);

            // Headline counters
            const c = m.counters || {};
            const tiles = [
                { label: 'Objectives', icon: COUNTER_ICONS.objectives, gold: true, val: `${c.objectivesCompleted || 0}/${c.objectivesTotal || 0}` },
                { label: 'Ships Sunk', icon: COUNTER_ICONS.shipSunk, val: c.shipsSunk || 0 },
                { label: 'Subs Sunk', icon: COUNTER_ICONS.subSunk, val: c.subsSunk || 0 },
                { label: 'Aircraft Down', icon: COUNTER_ICONS.airDown, val: c.aircraftDown || 0 },
                { label: 'Facilities', icon: COUNTER_ICONS.facility, val: c.facilitiesDestroyed || 0 }
            ];
            document.getElementById('ui-counters').innerHTML = tiles.map(t => `
                <div class="counter-tile">
                    <div class="counter-label">${escHtml(t.label)}</div>
                    <div class="counter-icon${t.gold ? ' gold' : ''}">${t.icon}</div>
                    <div class="counter-value">${escHtml(t.val)}</div>
                </div>
            `).join('');

            // Section 1: Objectives
            const objs = Array.isArray(m.objectives) ? m.objectives : [];
            document.getElementById('meta-objectives').textContent =
                `${c.objectivesCompleted || 0} / ${objs.length} COMPLETED`;

            const objContainer = document.getElementById('ui-objectives');
            if (objs.length === 0) {
                objContainer.innerHTML = '<div class="empty-note">No mission objectives configured in EGS_CONFIG.Objectives.</div>';
            } else {
                const badgeClassMap = {
                    completed: 'badge-completed',
                    partial: 'badge-partial',
                    failed: 'badge-failed',
                    pending: 'badge-pending',
                    custom: 'badge-custom'
                };
                objContainer.innerHTML = objs.map(o => {
                    const cls = badgeClassMap[o.status] || 'badge-pending';
                    return `
                        <div class="obj-row">
                            <div class="obj-main">
                                <div class="obj-title">${escHtml(o.title || o.key)}</div>
                                ${o.description ? `<div class="obj-desc">${escHtml(o.description)}</div>` : ''}
                                ${o.note ? `<div class="obj-note">${escHtml(o.note)}</div>` : ''}
                            </div>
                            <span class="status-badge ${cls}">${escHtml(o.badge || 'NOT COMPLETED')}</span>
                        </div>
                    `;
                }).join('');
            }

            // Section 2: Task Force Units
            const surf = Array.isArray(m.surfaceUnits) ? m.surfaceUnits : [];
            const air = Array.isArray(m.airGroups) ? m.airGroups : [];
            const totalAirFrames = air.reduce((sum, g) => sum + (Number(g.count) || 0), 0);

            document.getElementById('count-surface').textContent = String(surf.length);
            document.getElementById('count-air').textContent = `${totalAirFrames} (${air.length} Types)`;
            document.getElementById('meta-tf').textContent = `${surf.length} SURFACE/SUB • ${totalAirFrames} AIR`;

            const surfEl = document.getElementById('ui-surface-list');
            if (surf.length === 0) {
                surfEl.innerHTML = '<div class="empty-note">No surface or submarine units recorded.</div>';
            } else {
                surfEl.innerHTML = surf.map(u => {
                    const isSunk = (u.status || '').toUpperCase() === 'SUNK';
                    const dmgPct = Math.round(Number(u.damagePct) || 0);
                    const isDamaged = !isSunk && dmgPct > 0;
                    const cardCls = isSunk ? ' sunk' : (isDamaged ? ' damaged' : '');
                    let statusPill = '<span class="mini-pill intact">INTACT</span>';
                    if (isSunk) {
                        statusPill = '<span class="mini-pill sunk">SUNK</span>';
                    } else if (isDamaged) {
                        statusPill = `<span class="mini-pill damaged">DAMAGED ${dmgPct}%</span>`;
                    }
                    const firePill = (!isSunk && u.fires) ? '<span class="mini-pill sunk">FIRES</span>' : '';
                    const floodPill = (!isSunk && u.flood) ? '<span class="mini-pill damaged">FLOODING</span>' : '';
                    const profPill = u.proficiency ? `<span class="mini-pill prof">${escHtml(u.proficiency)}</span>` : '';

                    return `
                        <div class="tf-unit-card${cardCls}">
                            <div class="tf-unit-info">
                                <div class="tf-unit-name" title="${escHtml(u.name)}">${escHtml(u.name)}</div>
                                <div class="tf-unit-class">${escHtml(u.classname || u.type || '')}</div>
                                <div class="tf-unit-badges">
                                    ${statusPill}${firePill}${floodPill}${profPill}
                                </div>
                            </div>
                            <div class="tf-silhouette">${getUnitSvg(u)}</div>
                        </div>
                    `;
                }).join('');
            }

            const airEl = document.getElementById('ui-air-list');
            if (air.length === 0) {
                airEl.innerHTML = '<div class="empty-note">No attached air units recorded.</div>';
            } else {
                airEl.innerHTML = air.map(g => {
                    const lost = Number(g.lost) || 0;
                    const lostBadge = lost > 0 ? `<span class="mini-pill sunk">-${lost} LOST</span>` : '';
                    return `
                        <div class="tf-unit-card">
                            <div class="tf-unit-info">
                                <div class="tf-unit-name" title="${escHtml(g.classname)}">${escHtml(g.classname)}</div>
                                <div class="tf-unit-class">${escHtml(g.base || 'Task Force Aviation')}</div>
                                <div class="tf-unit-badges">
                                    <span class="mini-pill qty">x${escHtml(g.count)} ACTIVE</span>
                                    ${lostBadge}
                                </div>
                            </div>
                            <div class="tf-silhouette">${getUnitSvg(g)}</div>
                        </div>
                    `;
                }).join('');
            }

            // Section 3: Ordnance & Munitions Expended
            const exps = Array.isArray(m.expenditures) ? m.expenditures : [];
            const totalExp = exps.reduce((s, e) => s + (Number(e.count) || 0), 0);
            document.getElementById('meta-exp').textContent = `${totalExp} TOTAL EXPENDED`;

            const expSummary = document.getElementById('ui-exp-summary');
            const expList = document.getElementById('ui-exp-list');
            if (exps.length === 0) {
                expSummary.innerHTML = '';
                expList.innerHTML = '<div class="empty-note">No ordnance or countermeasures expended.</div>';
            } else {
                const catTotals = {};
                let maxQty = 1;
                exps.forEach(e => {
                    const q = Number(e.count) || 0;
                    if (q > maxQty) maxQty = q;
                    const cat = e.category || 'ORD';
                    catTotals[cat] = (catTotals[cat] || 0) + q;
                });
                expSummary.innerHTML = Object.keys(catTotals).map(cat =>
                    `<span class="mini-pill qty">${escHtml(cat)}: ${escHtml(catTotals[cat])}</span>`
                ).join('');
                expList.innerHTML = exps.map(e => {
                    const q = Number(e.count) || 0;
                    const pct = Math.max(4, Math.round((q / maxQty) * 100));
                    return `
                        <div class="exp-row">
                            <span class="exp-cat">${escHtml(e.category || 'ORD')}</span>
                            <span class="exp-name" title="${escHtml(e.name)}">${escHtml(e.name)}</span>
                            <div class="exp-bar-track"><div class="exp-bar-fill" style="width:${pct}%"></div></div>
                            <span class="exp-qty">${escHtml(q)}</span>
                        </div>
                    `;
                }).join('');
            }

            // Section 4: Combat Losses Breakdown
            const enNamed = Array.isArray(m.enemyNamedLosses) ? m.enemyNamedLosses : [];
            const enClass = Array.isArray(m.enemyClassLosses) ? m.enemyClassLosses : [];
            const frNamed = Array.isArray(m.friendlyNamedLosses) ? m.friendlyNamedLosses : [];
            const frClass = Array.isArray(m.friendlyClassLosses) ? m.friendlyClassLosses : [];

            const totalEnLosses = enNamed.length + enClass.reduce((s, i) => s + (Number(i.count) || 0), 0);
            const totalFrLosses = frNamed.length + frClass.reduce((s, i) => s + (Number(i.count) || 0), 0);
            document.getElementById('meta-losses').textContent = `ENEMY ${totalEnLosses} • FRIENDLY ${totalFrLosses}`;

            if (m.enemyLabel) {
                document.getElementById('title-enemy-losses').textContent = `${m.enemyLabel} Losses (Player Kills)`;
            }
            if (m.playerSide) {
                document.getElementById('title-friendly-losses').textContent = `${m.playerSide} Friendly Losses`;
            }

            const renderLossCol = (elId, named, classes) => {
                const el = document.getElementById(elId);
                if (named.length === 0 && classes.length === 0) {
                    el.innerHTML = '<div class="empty-note">No losses recorded.</div>';
                    return;
                }
                let html = '';
                named.forEach(n => {
                    html += `
                        <div class="loss-item">
                            <div>
                                <div><strong>${escHtml(n.name)}</strong></div>
                                <div class="loss-item-sub">${escHtml(n.classname || n.type || '')}</div>
                            </div>
                            <span class="mini-pill sunk">SUNK</span>
                        </div>
                    `;
                });
                classes.forEach(cItem => {
                    html += `
                        <div class="loss-item">
                            <div>
                                <div>${escHtml(cItem.name)}</div>
                                <div class="loss-item-sub">${escHtml(cItem.type || '')}</div>
                            </div>
                            <span class="mini-pill">${escHtml(cItem.count)}x</span>
                        </div>
                    `;
                });
                el.innerHTML = html;
            };

            renderLossCol('ui-enemy-losses', enNamed, enClass);
            renderLossCol('ui-friendly-losses', frNamed, frClass);
        }

        renderScoreboard(loadModel());
    </script>
</body>

</html>]==]

-- ==============================================================================
-- AUTO-EXECUTION GUARD (Allows loading via Special Action with EGS_NO_AUTORUN)
-- ==============================================================================
if not _G["EGS_NO_AUTORUN"] then
    EGS.OpenReport(EGS_CONFIG.ShowEndScenarioButton)
end

return EGS
