-- ============================================================
-- NAPC TACON TRANSFER: FINNISH HORNETS TO SACC
-- ============================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================

local msg = "Swedish air commander via Nordic Air Power Command (NAPC) is requesting that six HävLLv31 F-18C Hornets
from Tampere-Pirkkala are placed under tactical control (TACON) of Swedish Air Component Commander (SACC).\n\nTasking is
to close the air corridor from St. Petersburg to Gotland via the Gulf of Finland due to escalation on the Baltic
Sea.\n\n(Gameplay note: This decision will affect other missions in the campaign.\n\n Will you grant the request?)"

local response = ScenEdit_MsgBox(msg, 1)

-- CMO returns the string "OK" for button 1
if response == "OK" then
-- Set Key value store for the decision
ScenEdit_SetKeyValue("TGW-FAF-Hornets-Loaned","yes")

local units = {
"HävLLv31 BLACK GROUSE #1",
"HävLLv31 BLACK GROUSE #2",
"HävLLv31 BLACK GROUSE #3",
"HävLLv31 BLACK GROUSE #4",
"HävLLv31 BLACK GROUSE #5",
"HävLLv31 BLACK GROUSE #6"
}

for _, name in ipairs(units) do
ScenEdit_DeleteUnit({side="NATO", unitname=name})
end

print("LOG: TACON Transfer complete. 6x Hornets removed from Finnish ORBAT.")
else
print("LOG: TACON Transfer declined by player.")
-- Set Key value store for the decision
ScenEdit_SetKeyValue("TGW-FAF-Hornets-Loaned","no", true)
end