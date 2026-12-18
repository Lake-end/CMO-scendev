## Before splitting Spanish units to "Spain NPC"

c
>> -- ==============================================================================
-- ENTRE DOS TIERRAS (2028) — SPAIN NPC UNIT & GROUP QUERY v1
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

local TARGET_SIDE = "Spain"

local function Safe(obj, field, fallback)
    if obj == nil then return fallback end
    local ok, v = pcall(function() return obj[field] end)
    if ok and v ~= nil and v ~= "" then return v end
    return fallback
end

local function CountHosted(u)
    local ac, bt = 0, 0
    for _, fld in ipairs({ "hostedUnits", "embarkedUnits" }) do
        local c = Safe(u, fld, nil)
        if type(c) == "table" then
            local aList = c.Aircraft or c.aircraft
            local bList = c.Boats or c.boats
            if type(aList) == "table" then ac = math.max(ac, #aList) end
            if type(bList) == "table" then bt = math.max(bt, #bList) end
        end
    end
    return ac, bt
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
for _, d in ipairs(ships) do
    local okU, u = pcall(ScenEdit_GetUnit, { guid = d.guid })
    if okU and u ~= nil and Safe(u, "hostFacility", nil) == nil then
        local g = Safe(u, "group", nil)
        local m = Safe(u, "mission", nil)
        local ac, bt = CountHosted(u)
        table.insert(shipRows, {
            group = g and tostring(Safe(g, "name", "")) or "",
            line  = string.format("%s [DBID %s] | ac=%d, boats=%d | msn='%s'",
                tostring(Safe(u, "name", d.name)), tostring(Safe(u, "dbid", "?")), ac, bt,
                m and tostring(Safe(m, "name", "")) or ""),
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
        local ac, _ = CountHosted(u)
        table.insert(facRows, {
            group = g and tostring(Safe(g, "name", "")) or "",
            line  = string.format("%s [DBID %s] | ac=%d",
                tostring(Safe(u, "name", d.name)), tostring(Safe(u, "dbid", "?")), ac),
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
            local hName = tostring(Safe(h, "name", bName))
            if not parkedByHost[hName] then
                parkedByHost[hName] = 0
                table.insert(hostOrder, hName)
            end
            parkedByHost[hName] = parkedByHost[hName] + 1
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
print("==============================================================================")

==============================================================================
[QUERY] Side='Spain' | Facilities=156 | Ships=62 | Subs=15 | Aircraft=263
==============================================================================

--- SHIPS (UNHOSTED) (30) ---
  GROUP 'Agrupación MCM "Cartagena"' (3):
    - P-46 Furor [DBID 2364] | ac=1, boats=2 | msn=''
    - M-32 Sella [DBID 2466] | ac=0, boats=2 | msn=''
    - M-31 Segura [DBID 2466] | ac=0, boats=2 | msn=''
  GROUP 'Agrupación MCM "Estrecho"' (4):
    - P-48 Temerario [DBID 2364] | ac=1, boats=2 | msn=''
    - M-35 Duero [DBID 2466] | ac=0, boats=2 | msn=''
    - M-33 Tambre [DBID 2466] | ac=0, boats=2 | msn=''
    - M-36 Tajo [DBID 2466] | ac=0, boats=2 | msn=''
  GROUP 'GCE Dédalo' (5):
    - L-61 Juan Carlos I [DBID 5227] | ac=16, boats=7 | msn=''
    - A-15 Cantabria [DBID 2463] | ac=2, boats=0 | msn=''
    - F-86 Canarias [DBID 4871] | ac=1, boats=1 | msn=''
    - L-52 Castilla [DBID 1402] | ac=3, boats=4 | msn=''
    - F-101 Álvaro de Bazán [DBID 4380] | ac=1, boats=0 | msn=''
  GROUP 'TG 410.1' (3):
    - F-105 Cristóbal Colón [DBID 4381] | ac=1, boats=0 | msn=''
    - F-83 Numancia [DBID 1400] | ac=1, boats=1 | msn=''
    - F-81 Santa María [DBID 1400] | ac=1, boats=1 | msn=''
  STANDALONE (15):
    - F-82 Victoria [DBID 1400] | ac=1, boats=1 | msn=''
    - P-44 Tornado [DBID 2364] | ac=1, boats=2 | msn=''
    - F-85 Navarra [DBID 2065] | ac=0, boats=1 | msn=''
    - P-45 Audaz [DBID 2364] | ac=1, boats=2 | msn=''
    - F-102 Almirante Juan de Borbón [DBID 4380] | ac=1, boats=0 | msn=''
    - A-14 Patiño [DBID 1476] | ac=2, boats=0 | msn=''
    - P-47 Intrépido [DBID 2364] | ac=1, boats=2 | msn=''
    - M-34 Turia [DBID 2466] | ac=0, boats=2 | msn=''
    - P-43 Relámpago [DBID 2364] | ac=1, boats=2 | msn=''
    - F-111 Bonifaz [DBID 3864] | ac=2, boats=0 | msn=''
    - P-42 Rayo [DBID 2364] | ac=1, boats=2 | msn=''
    - P-41 Meteoro [DBID 2364] | ac=1, boats=2 | msn=''
    - F-112 Roger de Lauria [DBID 3864] | ac=2, boats=0 | msn=''
    - A-06 Ysabel (army BTL RO/RO) [DBID 3921] | ac=0, boats=0 | msn=''
    - F-103 Blas de Lezo [DBID 4380] | ac=1, boats=0 | msn=''

--- SUBMARINES (UNHOSTED) (3) ---
  STANDALONE (3):
    - S-83 Cosme García [DBID 785] | msn=''
    - S-82 Narciso Monturiol [DBID 497] | msn=''
    - S-81 Isaac Peral [DBID 497] | msn=''

--- FACILITIES / AIRBASES (156) ---
  GROUP 'Albacete AB (Ala 14)' (2):
    - Mistral III Plt #9 (Albacete AB) [DBID 3523] | ac=0
    - Albacete AB (Ala 14) [DBID 1592] | ac=32
  GROUP 'Arsenal de Cartagena' (28):
    - Arsenal de Cartagena — Pier (Extra Large 200-500m) #1 [DBID 4121] | ac=0
    - Arsenal de Cartagena — Pier (Large 25.1-45m) #3 [DBID 4119] | ac=0
    - Arsenal de Cartagena — Pier (Extra Large 200-500m) #3 [DBID 4121] | ac=0
    - Arsenal de Cartagena — Diesel (750k Liter Tank) #2 [DBID 76] | ac=0
    - Arsenal de Cartagena — Port Crane #2 [DBID 4228] | ac=0
    - Arsenal de Cartagena — Diesel Bunker (750k Liter Tank) #2 [DBID 952] | ac=0
    - Arsenal de Cartagena — Pier (Large 25.1-45m) #1 [DBID 4119] | ac=0
    - Arsenal de Cartagena — Ammo Bunker (Underground Ordnance) #2 [DBID 325] | ac=0
    - Arsenal de Cartagena — Submarine Pens (4x Very Large Pier) [DBID 4226] | ac=0
    - Arsenal de Cartagena — Pier (Very Large 45.1-200m) #2 [DBID 4120] | ac=0
    - Arsenal de Cartagena — Ammo Bunker (Surface Depot) #2 [DBID 322] | ac=0
    - Arsenal de Cartagena — Port Crane #1 [DBID 4228] | ac=0
    - Arsenal de Cartagena — Pier (Very Large 45.1-200m) #4 [DBID 4120] | ac=0
    - Arsenal de Cartagena — Military Base (HQ & Barracks) [DBID 2419] | ac=0
    - Arsenal de Cartagena — Building (Communication Hub) [DBID 615] | ac=0
    - Arsenal de Cartagena — Naval Command Post [DBID 3730] | ac=0
    - Arsenal de Cartagena — Pier (Large 25.1-45m) #2 [DBID 4119] | ac=0
    - Arsenal de Cartagena — Pier (Extra Large 200-500m) #2 [DBID 4121] | ac=0
    - Arsenal de Cartagena — Diesel (750k Liter Tank) #1 [DBID 76] | ac=0
    - Arsenal de Cartagena — Diesel Bunker (750k Liter Tank) #1 [DBID 952] | ac=0
    - Arsenal de Cartagena — Pier (Very Large 45.1-200m) #5 [DBID 4120] | ac=0
    - Arsenal de Cartagena — Ammo Bunker (Underground Ordnance) #1 [DBID 325] | ac=0
    - Arsenal de Cartagena — Pier (Large 25.1-45m) #4 [DBID 4119] | ac=0
    - Arsenal de Cartagena — Pier (Very Large 45.1-200m) #1 [DBID 4120] | ac=0
    - Arsenal de Cartagena — AvGas (750k Liter Underground Tank) [DBID 942] | ac=0
    - Arsenal de Cartagena — Ammo Bunker (Surface Depot) #1 [DBID 322] | ac=0
    - Arsenal de Cartagena — Dry Dock (Very Large) [DBID 4702] | ac=0
    - Arsenal de Cartagena — Pier (Very Large 45.1-200m) #3 [DBID 4120] | ac=0
  GROUP 'Arsenal de Ferrol' (28):
    - Arsenal de Ferrol — Pier (Extra Large 200-500m) #1 [DBID 4121] | ac=0
    - Arsenal de Ferrol — Diesel Bunker (750k Liter Tank) #1 [DBID 952] | ac=0
    - Arsenal de Ferrol — Pier (Very Large 45.1-200m) #4 [DBID 4120] | ac=0
    - Arsenal de Ferrol — Diesel (750k Liter Tank) #1 [DBID 76] | ac=0
    - Arsenal de Ferrol — Pier (Large 25.1-45m) #2 [DBID 4119] | ac=0
    - Arsenal de Ferrol — AvGas (750k Liter Underground Tank) [DBID 942] | ac=0
    - Arsenal de Ferrol — Ammo Bunker (Underground Ordnance) #1 [DBID 325] | ac=0
    - Arsenal de Ferrol — Pier (Large 25.1-45m) #4 [DBID 4119] | ac=0
    - Arsenal de Ferrol — Pier (Extra Large 200-500m) #2 [DBID 4121] | ac=0
    - Arsenal de Ferrol — Ammo Bunker (Surface Depot) #2 [DBID 322] | ac=0
    - Arsenal de Ferrol — Port Crane #1 [DBID 4228] | ac=0
    - Arsenal de Ferrol — Pier (Very Large 45.1-200m) #3 [DBID 4120] | ac=0
    - Arsenal de Ferrol — Ammo Bunker (Underground Ordnance) #2 [DBID 325] | ac=0
    - Arsenal de Ferrol — Dry Dock (Extra Large) [DBID 4225] | ac=0
    - Arsenal de Ferrol — Pier (Extra Large 200-500m) #4 [DBID 4121] | ac=0
    - Arsenal de Ferrol — Port Crane #2 [DBID 4228] | ac=0
    - Arsenal de Ferrol — Diesel Bunker (750k Liter Tank) #2 [DBID 952] | ac=0
    - Arsenal de Ferrol — Pier (Large 25.1-45m) #1 [DBID 4119] | ac=0
    - Arsenal de Ferrol — Diesel (750k Liter Tank) #2 [DBID 76] | ac=0
    - Arsenal de Ferrol — Pier (Large 25.1-45m) #3 [DBID 4119] | ac=0
    - Arsenal de Ferrol — Pier (Very Large 45.1-200m) #1 [DBID 4120] | ac=0
    - Arsenal de Ferrol — Military Base (HQ & Barracks) [DBID 2419] | ac=0
    - Arsenal de Ferrol — Ammo Bunker (Surface Depot) #1 [DBID 322] | ac=0
    - Arsenal de Ferrol — Dry Dock (Very Large) [DBID 4702] | ac=0
    - Arsenal de Ferrol — Pier (Very Large 45.1-200m) #2 [DBID 4120] | ac=0
    - Arsenal de Ferrol — Naval Command Post [DBID 3730] | ac=0
    - Arsenal de Ferrol — Building (Communication Hub) [DBID 615] | ac=0
    - Arsenal de Ferrol — Pier (Extra Large 200-500m) #3 [DBID 4121] | ac=0
  GROUP 'Base Naval de Rota' (32):
    - Base Naval de Rota — Pier (Extra Large 200-500m) #1 [DBID 4121] | ac=0
    - Base Naval de Rota — Naval Command Post [DBID 3730] | ac=0
    - Base Naval de Rota — Pier (Large 25.1-45m) #2 [DBID 4119] | ac=0
    - Base Naval de Rota — Pier (Extra Large 200-500m) #6 [DBID 4121] | ac=0
    - Base Naval de Rota — Diesel (750k Liter Tank) #1 [DBID 76] | ac=0
    - Base Naval de Rota — Building (Communication Hub) [DBID 615] | ac=0
    - Base Naval de Rota — Dry Dock (Very Large) [DBID 4702] | ac=0
    - Base Naval de Rota — Pier (Very Large 45.1-200m) #4 [DBID 4120] | ac=0
    - Base Naval de Rota — Pier (Extra Large 200-500m) #2 [DBID 4121] | ac=0
    - Base Naval de Rota — Ammo Bunker (Surface Depot) #1 [DBID 322] | ac=0
    - Base Naval de Rota — Pier (Very Large 45.1-200m) #6 [DBID 4120] | ac=0
    - Base Naval de Rota — Pier (Extra Large 200-500m) #4 [DBID 4121] | ac=0
    - Base Naval de Rota — Diesel Bunker (750k Liter Tank) #1 [DBID 952] | ac=0
    - Base Naval de Rota — Pier (Large 25.1-45m) #3 [DBID 4119] | ac=0
    - Base Naval de Rota — Pier (Very Large 45.1-200m) #1 [DBID 4120] | ac=0
    - Base Naval de Rota — Diesel (750k Liter Tank) #2 [DBID 76] | ac=0
    - Base Naval de Rota — Port Crane #2 [DBID 4228] | ac=0
    - Base Naval de Rota — Military Base (HQ & Barracks) [DBID 2419] | ac=0
    - Base Naval de Rota — Pier (Large 25.1-45m) #1 [DBID 4119] | ac=0
    - Base Naval de Rota — Pier (Extra Large 200-500m) #5 [DBID 4121] | ac=0
    - Base Naval de Rota — Diesel Bunker (750k Liter Tank) #2 [DBID 952] | ac=0
    - Base Naval de Rota — Dry Dock (Extra Large) [DBID 4225] | ac=0
    - Base Naval de Rota — Pier (Very Large 45.1-200m) #3 [DBID 4120] | ac=0
    - Base Naval de Rota — Ammo Bunker (Underground Ordnance) #2 [DBID 325] | ac=0
    - Base Naval de Rota — Port Crane #1 [DBID 4228] | ac=0
    - Base Naval de Rota — Pier (Very Large 45.1-200m) #5 [DBID 4120] | ac=0
    - Base Naval de Rota — Pier (Extra Large 200-500m) #3 [DBID 4121] | ac=0
    - Base Naval de Rota — Ammo Bunker (Surface Depot) #2 [DBID 322] | ac=0
    - Base Naval de Rota — Pier (Large 25.1-45m) #4 [DBID 4119] | ac=0
    - Base Naval de Rota — Pier (Very Large 45.1-200m) #2 [DBID 4120] | ac=0
    - Base Naval de Rota — AvGas (750k Liter Underground Tank) [DBID 942] | ac=0
    - Base Naval de Rota — Ammo Bunker (Underground Ordnance) #1 [DBID 325] | ac=0
  GROUP 'Estación Naval de Melilla' (13):
    - Estación Naval de Melilla — Pier (Extra Large 200-500m) [DBID 4121] | ac=0
    - Estación Naval de Melilla — Pier (Large 25.1-45m) #3 [DBID 4119] | ac=0
    - Estación Naval de Melilla — Pier (Very Large 45.1-200m) #2 [DBID 4120] | ac=0
    - Estación Naval de Melilla — Diesel (750k Liter Tank) #1 [DBID 76] | ac=0
    - Estación Naval de Melilla — Pier (Large 25.1-45m) #2 [DBID 4119] | ac=0
    - Estación Naval de Melilla — Pier (Very Large 45.1-200m) #3 [DBID 4120] | ac=0
    - Estación Naval de Melilla — Naval Station (HQ & Barracks) [DBID 2419] | ac=0
    - Estación Naval de Melilla — Port Crane [DBID 4228] | ac=0
    - Estación Naval de Melilla — Pier (Very Large 45.1-200m) #1 [DBID 4120] | ac=0
    - Estación Naval de Melilla — Diesel (750k Liter Tank) #2 [DBID 76] | ac=0
    - Estación Naval de Melilla — Building (Communication Hub) [DBID 615] | ac=0
    - Estación Naval de Melilla — Pier (Large 25.1-45m) #1 [DBID 4119] | ac=0
    - Estación Naval de Melilla — Ammo Bunker (Surface Depot) [DBID 322] | ac=0
  GROUP 'Gando AB (Ala 46)' (3):
    - Gando AB (Ala 46) [DBID 430] | ac=16
    - NASAMS III Bty #6 (Gando / Las Palmas) [DBID 3374] | ac=0
    - Mistral III Plt #10 (Gando AB) [DBID 3523] | ac=0
  GROUP 'Morón AB (Ala 11)' (4):
    - Patriot Bty #5 (Morón AB) [DBID 4103] | ac=0
    - Mistral III Plt #6 (Morón AB) [DBID 3523] | ac=0
    - Morón AB (Ala 11) [DBID 430] | ac=45
    - C-UAS Sec #3 (Morón AB) [DBID 5604] | ac=0
  GROUP 'San Javier AB (Cartagena)' (2):
    - Mistral III Plt #8 (San Javier AB) [DBID 3523] | ac=0
    - San Javier AB (Cartagena) [DBID 1592] | ac=3
  GROUP 'Torrejón AB (Ala 12 / 45 Grupo)' (2):
    - Torrejón AB (Ala 12 / 45 Grupo) [DBID 1995] | ac=33
    - NASAMS III Bty #4 (Madrid / Torrejón) [DBID 3374] | ac=0
  STANDALONE (42):
    - C-UAS Sec #2 (Ceuta) [DBID 5604] | ac=0
    - Almagro Heliport (FAMET BHELA I) [DBID 1957] | ac=18
    - C-UAS Sec #4 (NAS Rota) [DBID 5604] | ac=0
    - Skydor 35mm Sec #4 (Cartagena) [DBID 4375] | ac=0
    - Mistral III Plt #2 (Melilla South) [DBID 3523] | ac=0
    - NASAMS III Bty #1 (Melilla) [DBID 3374] | ac=0
    - EVA 13 Radar (Sierra Espuña) [DBID 1872] | ac=0
    - EVA 11 Radar (Alcalá de los Gazules) [DBID 1872] | ac=0
    - HIMARS Bty #2 (Almería — GMLRS) [DBID 4647] | ac=0
    - Coastal Surface Radar #2 (Almería) [DBID 1110] | ac=0
    - NASAMS III Bty #3 (Cartagena) [DBID 3374] | ac=0
    - MIM-23 Hawk PIP III Bty #2 (Strait / San Roque) [DBID 805] | ac=0
    - Mistral III Plt #7 (Cartagena) [DBID 3523] | ac=0
    - Skydor 35mm Sec #3 (NAS Rota) [DBID 4375] | ac=0
    - HIMARS Bty #3 (Melilla — GMLRS) [DBID 4647] | ac=0
    - HIMARS Bty #1 (Strait / Algeciras — PrSM) [DBID 4175] | ac=0
    - Colmenar Viejo Heliport (FAMET BHELTRA V) [DBID 1957] | ac=17
    - Patriot Bty #6 (Almería) [DBID 4103] | ac=0
    - NASAMS III Bty #2 (Ceuta) [DBID 3374] | ac=0
    - NSM CDS Bty #4 (Melilla) [DBID 4855] | ac=0
    - Skydor 35mm Sec #2 (Ceuta) [DBID 4375] | ac=0
    - Mistral III Plt #1 (Melilla North) [DBID 3523] | ac=0
    - NAS Rota [DBID 430] | ac=4
    - NSM CDS Bty #2 (Strait / San Roque) [DBID 4855] | ac=0
    - Patriot Bty #4 (Cartagena) [DBID 4103] | ac=0
    - Melilla Forward Airfield [DBID 1593] | ac=0
    - NSM CDS Bty #1 (Strait / Tarifa) [DBID 4855] | ac=0
    - Patriot Bty #3 (NAS Rota) [DBID 4103] | ac=0
    - NASAMS III Bty #5 (NAS Rota) [DBID 3374] | ac=0
    - Mistral III Plt #5 (NAS Rota) [DBID 3523] | ac=0
    - Mistral III Plt #4 (Ceuta South) [DBID 3523] | ac=0
    - NSM CDS Bty #3 (Almería) [DBID 4855] | ac=0
    - Coastal Surface Radar #1 (Strait / Tarifa) [DBID 1110] | ac=0
    - Talavera la Real AB (Ala 23) [DBID 1592] | ac=4
    - EVA 9 Radar (Motril / Alboran) [DBID 1872] | ac=0
    - Patriot Bty #2 (Melilla) [DBID 4103] | ac=0
    - Zaragoza AB (Ala 15 / Ala 31) [DBID 430] | ac=48
    - Patriot Bty #1 (Strait / Tarifa) [DBID 4103] | ac=0
    - MIM-23 Hawk PIP III Bty #1 (Seville / RAAA 74) [DBID 805] | ac=0
    - Mistral III Plt #3 (Ceuta West) [DBID 3523] | ac=0
    - C-UAS Sec #1 (Melilla) [DBID 5604] | ac=0
    - Skydor 35mm Sec #1 (Melilla) [DBID 4375] | ac=0

--- AIRCRAFT: AIRBORNE (0) ---

--- AIRCRAFT: PARKED / HOSTED BY BASE (8 hosts) ---
  - Hangar (12x Medium Aircraft (12.1-18m)) : 12
  - Hangar (1x Medium Aircraft (12.1-18m)) : 12
  - Hangar (2x Medium Aircraft (12.1-18m)) : 8
  - Hangar (3x Large Aircraft (18.1-26m)) : 4
  - Hangar (8x Large Aircraft (18.1-26m)) : 35
  - Hangar (8x Very Large Aircraft (26.1-75m)) : 185
  - Open Parking (4x Large Aircraft (18.1-26m)) : 3
  - Open Parking (6x Medium Aircraft (12.1-18m)) : 4
==============================================================================


## Side "Spain" units after the split
==============================================================================
[QUERY] Side='Spain' | Facilities=144 | Ships=41 | Subs=12 | Aircraft=263
==============================================================================

--- SHIPS (UNHOSTED) (9) ---
  STANDALONE (9):
    - P-44 Tornado [DBID 2364] | ac=1, boats=2 | msn=''
    - F-85 Navarra [DBID 2065] | ac=0, boats=1 | msn=''
    - P-47 Intrépido [DBID 2364] | ac=1, boats=2 | msn=''
    - P-43 Relámpago [DBID 2364] | ac=1, boats=2 | msn=''
    - F-111 Bonifaz [DBID 3864] | ac=2, boats=0 | msn=''
    - P-42 Rayo [DBID 2364] | ac=1, boats=2 | msn=''
    - P-41 Meteoro [DBID 2364] | ac=1, boats=2 | msn=''
    - F-112 Roger de Lauria [DBID 3864] | ac=2, boats=0 | msn=''
    - A-06 Ysabel (army BTL RO/RO) [DBID 3921] | ac=0, boats=0 | msn=''

--- SUBMARINES (UNHOSTED) (0) ---

--- FACILITIES / AIRBASES (144) ---
  GROUP 'Arsenal de Cartagena' (28):
    - Arsenal de Cartagena — Pier (Extra Large 200-500m) #1 [DBID 4121] | ac=0
    - Arsenal de Cartagena — Pier (Large 25.1-45m) #3 [DBID 4119] | ac=0
    - Arsenal de Cartagena — Pier (Extra Large 200-500m) #3 [DBID 4121] | ac=0
    - Arsenal de Cartagena — Diesel (750k Liter Tank) #2 [DBID 76] | ac=0
    - Arsenal de Cartagena — Port Crane #2 [DBID 4228] | ac=0
    - Arsenal de Cartagena — Diesel Bunker (750k Liter Tank) #2 [DBID 952] | ac=0
    - Arsenal de Cartagena — Pier (Large 25.1-45m) #1 [DBID 4119] | ac=0
    - Arsenal de Cartagena — Ammo Bunker (Underground Ordnance) #2 [DBID 325] | ac=0
    - Arsenal de Cartagena — Submarine Pens (4x Very Large Pier) [DBID 4226] | ac=0
    - Arsenal de Cartagena — Pier (Very Large 45.1-200m) #2 [DBID 4120] | ac=0
    - Arsenal de Cartagena — Ammo Bunker (Surface Depot) #2 [DBID 322] | ac=0
    - Arsenal de Cartagena — Port Crane #1 [DBID 4228] | ac=0
    - Arsenal de Cartagena — Pier (Very Large 45.1-200m) #4 [DBID 4120] | ac=0
    - Arsenal de Cartagena — Military Base (HQ & Barracks) [DBID 2419] | ac=0
    - Arsenal de Cartagena — Building (Communication Hub) [DBID 615] | ac=0
    - Arsenal de Cartagena — Naval Command Post [DBID 3730] | ac=0
    - Arsenal de Cartagena — Pier (Large 25.1-45m) #2 [DBID 4119] | ac=0
    - Arsenal de Cartagena — Pier (Extra Large 200-500m) #2 [DBID 4121] | ac=0
    - Arsenal de Cartagena — Diesel (750k Liter Tank) #1 [DBID 76] | ac=0
    - Arsenal de Cartagena — Diesel Bunker (750k Liter Tank) #1 [DBID 952] | ac=0
    - Arsenal de Cartagena — Pier (Very Large 45.1-200m) #5 [DBID 4120] | ac=0
    - Arsenal de Cartagena — Ammo Bunker (Underground Ordnance) #1 [DBID 325] | ac=0
    - Arsenal de Cartagena — Pier (Large 25.1-45m) #4 [DBID 4119] | ac=0
    - Arsenal de Cartagena — Pier (Very Large 45.1-200m) #1 [DBID 4120] | ac=0
    - Arsenal de Cartagena — AvGas (750k Liter Underground Tank) [DBID 942] | ac=0
    - Arsenal de Cartagena — Ammo Bunker (Surface Depot) #1 [DBID 322] | ac=0
    - Arsenal de Cartagena — Dry Dock (Very Large) [DBID 4702] | ac=0
    - Arsenal de Cartagena — Pier (Very Large 45.1-200m) #3 [DBID 4120] | ac=0
  GROUP 'Arsenal de Ferrol' (28):
    - Arsenal de Ferrol — Pier (Extra Large 200-500m) #1 [DBID 4121] | ac=0
    - Arsenal de Ferrol — Diesel Bunker (750k Liter Tank) #1 [DBID 952] | ac=0
    - Arsenal de Ferrol — Pier (Very Large 45.1-200m) #4 [DBID 4120] | ac=0
    - Arsenal de Ferrol — Diesel (750k Liter Tank) #1 [DBID 76] | ac=0
    - Arsenal de Ferrol — Pier (Large 25.1-45m) #2 [DBID 4119] | ac=0
    - Arsenal de Ferrol — AvGas (750k Liter Underground Tank) [DBID 942] | ac=0
    - Arsenal de Ferrol — Ammo Bunker (Underground Ordnance) #1 [DBID 325] | ac=0
    - Arsenal de Ferrol — Pier (Large 25.1-45m) #4 [DBID 4119] | ac=0
    - Arsenal de Ferrol — Pier (Extra Large 200-500m) #2 [DBID 4121] | ac=0
    - Arsenal de Ferrol — Ammo Bunker (Surface Depot) #2 [DBID 322] | ac=0
    - Arsenal de Ferrol — Port Crane #1 [DBID 4228] | ac=0
    - Arsenal de Ferrol — Pier (Very Large 45.1-200m) #3 [DBID 4120] | ac=0
    - Arsenal de Ferrol — Ammo Bunker (Underground Ordnance) #2 [DBID 325] | ac=0
    - Arsenal de Ferrol — Dry Dock (Extra Large) [DBID 4225] | ac=0
    - Arsenal de Ferrol — Pier (Extra Large 200-500m) #4 [DBID 4121] | ac=0
    - Arsenal de Ferrol — Port Crane #2 [DBID 4228] | ac=0
    - Arsenal de Ferrol — Diesel Bunker (750k Liter Tank) #2 [DBID 952] | ac=0
    - Arsenal de Ferrol — Pier (Large 25.1-45m) #1 [DBID 4119] | ac=0
    - Arsenal de Ferrol — Diesel (750k Liter Tank) #2 [DBID 76] | ac=0
    - Arsenal de Ferrol — Pier (Large 25.1-45m) #3 [DBID 4119] | ac=0
    - Arsenal de Ferrol — Pier (Very Large 45.1-200m) #1 [DBID 4120] | ac=0
    - Arsenal de Ferrol — Military Base (HQ & Barracks) [DBID 2419] | ac=0
    - Arsenal de Ferrol — Ammo Bunker (Surface Depot) #1 [DBID 322] | ac=0
    - Arsenal de Ferrol — Dry Dock (Very Large) [DBID 4702] | ac=0
    - Arsenal de Ferrol — Pier (Very Large 45.1-200m) #2 [DBID 4120] | ac=0
    - Arsenal de Ferrol — Naval Command Post [DBID 3730] | ac=0
    - Arsenal de Ferrol — Building (Communication Hub) [DBID 615] | ac=0
    - Arsenal de Ferrol — Pier (Extra Large 200-500m) #3 [DBID 4121] | ac=0
  GROUP 'Base Naval de Rota' (32):
    - Base Naval de Rota — Pier (Extra Large 200-500m) #1 [DBID 4121] | ac=0
    - Base Naval de Rota — Naval Command Post [DBID 3730] | ac=0
    - Base Naval de Rota — Pier (Large 25.1-45m) #2 [DBID 4119] | ac=0
    - Base Naval de Rota — Pier (Extra Large 200-500m) #6 [DBID 4121] | ac=0
    - Base Naval de Rota — Diesel (750k Liter Tank) #1 [DBID 76] | ac=0
    - Base Naval de Rota — Building (Communication Hub) [DBID 615] | ac=0
    - Base Naval de Rota — Dry Dock (Very Large) [DBID 4702] | ac=0
    - Base Naval de Rota — Pier (Very Large 45.1-200m) #4 [DBID 4120] | ac=0
    - Base Naval de Rota — Pier (Extra Large 200-500m) #2 [DBID 4121] | ac=0
    - Base Naval de Rota — Ammo Bunker (Surface Depot) #1 [DBID 322] | ac=0
    - Base Naval de Rota — Pier (Very Large 45.1-200m) #6 [DBID 4120] | ac=0
    - Base Naval de Rota — Pier (Extra Large 200-500m) #4 [DBID 4121] | ac=0
    - Base Naval de Rota — Diesel Bunker (750k Liter Tank) #1 [DBID 952] | ac=0
    - Base Naval de Rota — Pier (Large 25.1-45m) #3 [DBID 4119] | ac=0
    - Base Naval de Rota — Pier (Very Large 45.1-200m) #1 [DBID 4120] | ac=0
    - Base Naval de Rota — Diesel (750k Liter Tank) #2 [DBID 76] | ac=0
    - Base Naval de Rota — Port Crane #2 [DBID 4228] | ac=0
    - Base Naval de Rota — Military Base (HQ & Barracks) [DBID 2419] | ac=0
    - Base Naval de Rota — Pier (Large 25.1-45m) #1 [DBID 4119] | ac=0
    - Base Naval de Rota — Pier (Extra Large 200-500m) #5 [DBID 4121] | ac=0
    - Base Naval de Rota — Diesel Bunker (750k Liter Tank) #2 [DBID 952] | ac=0
    - Base Naval de Rota — Dry Dock (Extra Large) [DBID 4225] | ac=0
    - Base Naval de Rota — Pier (Very Large 45.1-200m) #3 [DBID 4120] | ac=0
    - Base Naval de Rota — Ammo Bunker (Underground Ordnance) #2 [DBID 325] | ac=0
    - Base Naval de Rota — Port Crane #1 [DBID 4228] | ac=0
    - Base Naval de Rota — Pier (Very Large 45.1-200m) #5 [DBID 4120] | ac=0
    - Base Naval de Rota — Pier (Extra Large 200-500m) #3 [DBID 4121] | ac=0
    - Base Naval de Rota — Ammo Bunker (Surface Depot) #2 [DBID 322] | ac=0
    - Base Naval de Rota — Pier (Large 25.1-45m) #4 [DBID 4119] | ac=0
    - Base Naval de Rota — Pier (Very Large 45.1-200m) #2 [DBID 4120] | ac=0
    - Base Naval de Rota — AvGas (750k Liter Underground Tank) [DBID 942] | ac=0
    - Base Naval de Rota — Ammo Bunker (Underground Ordnance) #1 [DBID 325] | ac=0
  GROUP 'Estación Naval de Melilla' (13):
    - Estación Naval de Melilla — Pier (Extra Large 200-500m) [DBID 4121] | ac=0
    - Estación Naval de Melilla — Pier (Large 25.1-45m) #3 [DBID 4119] | ac=0
    - Estación Naval de Melilla — Pier (Very Large 45.1-200m) #2 [DBID 4120] | ac=0
    - Estación Naval de Melilla — Diesel (750k Liter Tank) #1 [DBID 76] | ac=0
    - Estación Naval de Melilla — Pier (Large 25.1-45m) #2 [DBID 4119] | ac=0
    - Estación Naval de Melilla — Pier (Very Large 45.1-200m) #3 [DBID 4120] | ac=0
    - Estación Naval de Melilla — Naval Station (HQ & Barracks) [DBID 2419] | ac=0
    - Estación Naval de Melilla — Port Crane [DBID 4228] | ac=0
    - Estación Naval de Melilla — Pier (Very Large 45.1-200m) #1 [DBID 4120] | ac=0
    - Estación Naval de Melilla — Diesel (750k Liter Tank) #2 [DBID 76] | ac=0
    - Estación Naval de Melilla — Building (Communication Hub) [DBID 615] | ac=0
    - Estación Naval de Melilla — Pier (Large 25.1-45m) #1 [DBID 4119] | ac=0
    - Estación Naval de Melilla — Ammo Bunker (Surface Depot) [DBID 322] | ac=0
  GROUP 'Gando AB (Ala 46)' (3):
    - Gando AB (Ala 46) [DBID 430] | ac=16
    - NASAMS III Bty #6 (Gando / Las Palmas) [DBID 3374] | ac=0
    - Mistral III Plt #10 (Gando AB) [DBID 3523] | ac=0
  GROUP 'San Javier AB (Cartagena)' (2):
    - Mistral III Plt #8 (San Javier AB) [DBID 3523] | ac=0
    - San Javier AB (Cartagena) [DBID 1592] | ac=3
  STANDALONE (38):
    - C-UAS Sec #2 (Ceuta) [DBID 5604] | ac=0
    - C-UAS Sec #4 (NAS Rota) [DBID 5604] | ac=0
    - Skydor 35mm Sec #4 (Cartagena) [DBID 4375] | ac=0
    - Mistral III Plt #2 (Melilla South) [DBID 3523] | ac=0
    - NASAMS III Bty #1 (Melilla) [DBID 3374] | ac=0
    - EVA 13 Radar (Sierra Espuña) [DBID 1872] | ac=0
    - EVA 11 Radar (Alcalá de los Gazules) [DBID 1872] | ac=0
    - HIMARS Bty #2 (Almería — GMLRS) [DBID 4647] | ac=0
    - Coastal Surface Radar #2 (Almería) [DBID 1110] | ac=0
    - NASAMS III Bty #3 (Cartagena) [DBID 3374] | ac=0
    - MIM-23 Hawk PIP III Bty #2 (Strait / San Roque) [DBID 805] | ac=0
    - Mistral III Plt #7 (Cartagena) [DBID 3523] | ac=0
    - Skydor 35mm Sec #3 (NAS Rota) [DBID 4375] | ac=0
    - HIMARS Bty #3 (Melilla — GMLRS) [DBID 4647] | ac=0
    - HIMARS Bty #1 (Strait / Algeciras — PrSM) [DBID 4175] | ac=0
    - Patriot Bty #6 (Almería) [DBID 4103] | ac=0
    - NASAMS III Bty #2 (Ceuta) [DBID 3374] | ac=0
    - NSM CDS Bty #4 (Melilla) [DBID 4855] | ac=0
    - Skydor 35mm Sec #2 (Ceuta) [DBID 4375] | ac=0
    - Mistral III Plt #1 (Melilla North) [DBID 3523] | ac=0
    - NAS Rota [DBID 430] | ac=4
    - NSM CDS Bty #2 (Strait / San Roque) [DBID 4855] | ac=0
    - Patriot Bty #4 (Cartagena) [DBID 4103] | ac=0
    - Melilla Forward Airfield [DBID 1593] | ac=0
    - NSM CDS Bty #1 (Strait / Tarifa) [DBID 4855] | ac=0
    - Patriot Bty #3 (NAS Rota) [DBID 4103] | ac=0
    - NASAMS III Bty #5 (NAS Rota) [DBID 3374] | ac=0
    - Mistral III Plt #5 (NAS Rota) [DBID 3523] | ac=0
    - Mistral III Plt #4 (Ceuta South) [DBID 3523] | ac=0
    - NSM CDS Bty #3 (Almería) [DBID 4855] | ac=0
    - Coastal Surface Radar #1 (Strait / Tarifa) [DBID 1110] | ac=0
    - EVA 9 Radar (Motril / Alboran) [DBID 1872] | ac=0
    - Patriot Bty #2 (Melilla) [DBID 4103] | ac=0
    - Patriot Bty #1 (Strait / Tarifa) [DBID 4103] | ac=0
    - MIM-23 Hawk PIP III Bty #1 (Seville / RAAA 74) [DBID 805] | ac=0
    - Mistral III Plt #3 (Ceuta West) [DBID 3523] | ac=0
    - C-UAS Sec #1 (Melilla) [DBID 5604] | ac=0
    - Skydor 35mm Sec #1 (Melilla) [DBID 4375] | ac=0

--- AIRCRAFT: AIRBORNE (0) ---

--- AIRCRAFT: PARKED / HOSTED BY BASE (8 hosts) ---
  - Hangar (12x Medium Aircraft (12.1-18m)) : 12
  - Hangar (1x Medium Aircraft (12.1-18m)) : 12
  - Hangar (2x Medium Aircraft (12.1-18m)) : 8
  - Hangar (3x Large Aircraft (18.1-26m)) : 4
  - Hangar (8x Large Aircraft (18.1-26m)) : 35
  - Hangar (8x Very Large Aircraft (26.1-75m)) : 185
  - Open Parking (4x Large Aircraft (18.1-26m)) : 3
  - Open Parking (6x Medium Aircraft (12.1-18m)) : 4
==============================================================================

## Side "Spain NPC" units after the split
==============================================================================
[QUERY] Side='Spain NPC' | Facilities=12 | Ships=21 | Subs=3 | Aircraft=0
==============================================================================

--- SHIPS (UNHOSTED) (21) ---
  GROUP 'Agrupación MCM "Cartagena"' (3):
    - P-46 Furor [DBID 2364] | ac=1, boats=2 | msn=''
    - M-32 Sella [DBID 2466] | ac=0, boats=2 | msn=''
    - M-31 Segura [DBID 2466] | ac=0, boats=2 | msn=''
  GROUP 'Agrupación MCM "Estrecho"' (4):
    - M-35 Duero [DBID 2466] | ac=0, boats=2 | msn=''
    - M-33 Tambre [DBID 2466] | ac=0, boats=2 | msn=''
    - M-36 Tajo [DBID 2466] | ac=0, boats=2 | msn=''
    - P-48 Temerario [DBID 2364] | ac=1, boats=2 | msn=''
  GROUP 'GCE Dédalo' (5):
    - A-15 Cantabria [DBID 2463] | ac=2, boats=0 | msn=''
    - L-61 Juan Carlos I [DBID 5227] | ac=16, boats=7 | msn=''
    - F-86 Canarias [DBID 4871] | ac=1, boats=1 | msn=''
    - L-52 Castilla [DBID 1402] | ac=3, boats=4 | msn=''
    - F-101 Álvaro de Bazán [DBID 4380] | ac=1, boats=0 | msn=''
  GROUP 'TG 410.1' (3):
    - F-83 Numancia [DBID 1400] | ac=1, boats=1 | msn=''
    - F-81 Santa María [DBID 1400] | ac=1, boats=1 | msn=''
    - F-105 Cristóbal Colón [DBID 4381] | ac=1, boats=0 | msn=''
  STANDALONE (6):
    - F-102 Almirante Juan de Borbón [DBID 4380] | ac=1, boats=0 | msn=''
    - F-82 Victoria [DBID 1400] | ac=1, boats=1 | msn=''
    - F-103 Blas de Lezo [DBID 4380] | ac=1, boats=0 | msn=''
    - A-14 Patiño [DBID 1476] | ac=2, boats=0 | msn=''
    - M-34 Turia [DBID 2466] | ac=0, boats=2 | msn=''
    - P-45 Audaz [DBID 2364] | ac=1, boats=2 | msn=''

--- SUBMARINES (UNHOSTED) (3) ---
  STANDALONE (3):
    - S-83 Cosme García [DBID 785] | msn=''
    - S-82 Narciso Monturiol [DBID 497] | msn=''
    - S-81 Isaac Peral [DBID 497] | msn=''

--- FACILITIES / AIRBASES (12) ---
  GROUP 'Albacete AB (Ala 14)' (2):
    - Mistral III Plt #9 (Albacete AB) [DBID 3523] | ac=0
    - Albacete AB (Ala 14) [DBID 1592] | ac=32
  GROUP 'Morón AB (Ala 11)' (4):
    - Patriot Bty #5 (Morón AB) [DBID 4103] | ac=0
    - Mistral III Plt #6 (Morón AB) [DBID 3523] | ac=0
    - Morón AB (Ala 11) [DBID 430] | ac=45
    - C-UAS Sec #3 (Morón AB) [DBID 5604] | ac=0
  GROUP 'Torrejón AB (Ala 12 / 45 Grupo)' (2):
    - Torrejón AB (Ala 12 / 45 Grupo) [DBID 1995] | ac=33
    - NASAMS III Bty #4 (Madrid / Torrejón) [DBID 3374] | ac=0
  STANDALONE (4):
    - Talavera la Real AB (Ala 23) [DBID 1592] | ac=4
    - Almagro Heliport (FAMET BHELA I) [DBID 1957] | ac=18
    - Zaragoza AB (Ala 15 / Ala 31) [DBID 430] | ac=48
    - Colmenar Viejo Heliport (FAMET BHELTRA V) [DBID 1957] | ac=17

--- AIRCRAFT: AIRBORNE (0) ---

--- AIRCRAFT: PARKED / HOSTED BY BASE (0 hosts) ---
==============================================================================1
