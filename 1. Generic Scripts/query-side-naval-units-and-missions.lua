-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================

local side = "Algeria"
local s = VP_GetSide({ side = side })
print("=== " .. side .. " MISSIONS ===")
local okM, msns = pcall(ScenEdit_GetMissions, side)
if okM and type(msns) == "table" then
  for i, m in ipairs(msns) do
    local ul = m.unitlist
    local cnt = (type(ul) == "table") and #ul or 0
    print(string.format("[%d] '%s' | type=%s | units=%d", i, tostring(m.name), tostring(m.type), cnt))
  end
end

local function dumpDomain(dom)
  print("=== " .. side .. " " .. dom:upper() .. "S ===")
  local okU, list = pcall(function() return s:unitsBy(dom, nil, nil) end)
  if not okU or type(list) ~= "table" then return end
  local byGroup, solo = {}, {}
  for _, d in ipairs(list) do
    local ok, u = pcall(ScenEdit_GetUnit, { guid = d.guid })
    if ok and u and u.hostFacility == nil then
      local gName = ""
      pcall(function() if u.group then gName = tostring(u.group.name or "") end end)
      local mName = ""
      pcall(function() if u.mission then mName = tostring(u.mission.name or "") end end)
      local line = string.format("%s [DBID %s] (msn='%s')", tostring(u.name), tostring(u.dbid), mName)
      if gName ~= "" then
        byGroup[gName] = byGroup[gName] or {}
        table.insert(byGroup[gName], line)
      else
        table.insert(solo, line)
      end
    end
  end
  for g, items in pairs(byGroup) do
    print("GROUP '" .. g .. "' (" .. tostring(#items) .. "):")
    for _, it in ipairs(items) do print("  - " .. it) end
  end
  if #solo > 0 then
    print("STANDALONE (" .. tostring(#solo) .. "):")
    for _, it in ipairs(solo) do print("  - " .. it) end
  end
end

dumpDomain("Ship")
dumpDomain("Submarine")