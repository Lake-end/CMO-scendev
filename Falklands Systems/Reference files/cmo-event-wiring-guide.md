# CMO Event Engine Wiring Guide — Falklands 2027

A master implementation guide and checklist for setting up all scenario **Events**, **Triggers**, **Conditions**, **Actions**, **Special Actions**, **Reference Points**, and **Sides** in the Command: Modern Operations (CMO) Event Manager.

---

## 1. Theater Prerequisites & Scenario Entities

Before configuring events, ensure the following sides, reference points, and installations exist in the scenario file (`.scen`):

### 1.1 Sides Configuration

| Side Name | Type | Awareness / Comms | Purpose |
| :--- | :--- | :--- | :--- |
| **`UK`** | Friendly (Human Player) | Default | Royal Navy Task Force, RAF, and Allied ground/amphibious units |
| **`Argentina`** | Hostile (Computer AI) | Default | FAA, ARA, Argentine garrison forces, coastal defenses |
| **`Neutral`** | Neutral | `isblind = true`<br>`IsCommunicating = false` | Civil airliners, merchant shipping, supply vessels, covert Trojans |
| **`Nature`** | Neutral | `isblind = true`<br>`IsCommunicating = false` | Marine mammals (whales), fish schools, false sonar transients |
| **`Suspect`** | Unfriendly / Hostile | Default | Unmasked Trojan commercial vessels intercepted by UK forces |
| **`GCE_logic`** | Neutral (Computer AI) | `isblind = true` | Internal helper side hosting the 100 NM ISR reference polygon and zone geometry |

> **Automation:** Side posture and blind/comm flags for `Neutral` and `Nature` are automatically enforced by [nsap-init-script.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/NSAP/nsap-init-script.lua).

---

### 1.2 Scenario Staging Reference Points (UK Side)

Used by the **Carrier Task Force Selector (CTFS)** to spawn purchased naval groups:

| Reference Point | Designation | Deployed Task Group / Units |
| :--- | :--- | :--- |
| **`FLEET_SPAWN1`** | Carrier Strike Group (CSG) | `HMS Queen Elizabeth`, `HMS St Albans`, `HMS Daring`, `RFA Tideforce` |
| **`FLEET_SPAWN2`** | Amphibious Assault Group | `RFA Lyme Bay` + embarked 1x Chinook H-47, 4x Puma UAV, RM elements |
| **`FLEET_SPAWN3`** | Support & Sealift Logistics | `MV Hurst Point`, `MV Canberra`, chartered STUFT sealift |
| **`FLEET_SPAWN4`** | Forward Submarine / Screen | `Astute-class` SSNs, forward ASW screen |
| **`FLEET_SPAWN5`** | Merchant Logistic Convoy | Additional auxiliary supply ships and bulk logistics |
| **`FLEET_FALKLANDS`** | Forward Falklands Patrol | `HMS Medway` OPV + embarked 2x Peregrine UAVs |
| **`BASE_ASCENSION`** | Ascension Island Staging | Staging coordinates for forward-deployed aircraft |

---

### 1.3 UK Mainland Airbase Facilities (Side: UK)

Physical airbases referenced by GUID in CTFS for direct airframe assignments:

| Airbase Name | Exact GUID | Native Stationed Types |
| :--- | :--- | :--- |
| **RAF Lossiemouth** | `W8V2DT-0HNODCG173JA6` | P-8A Poseidon MRA.1 |
| **RAF Coningsby** | `W8V2DT-0HNODCG173JB4` | Typhoon FGR.4 (Mainland Air Defense) |
| **RAF Marham** | `W8V2DT-0HNODCG173JC2` | Protector RG.1 MALE UAV |
| **RAF Brize Norton** | `W8V2DT-0HNODCG173J98` | Voyager KC.3, C-17 Globemaster III, Atlas C.1 |

---

### 1.4 Civil Gateway Airfields (Side: Neutral)

Spawned once via [spawn-civil-airfields.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/NSAP/spawn-civil-airfields.lua) (DBID 430 / 1592):

| Hub ID | Airport Name | ICAO | Coordinates | GUID |
| :--- | :--- | :--- | :--- | :--- |
| `AIR_EGLL` | London Heathrow Airport | `EGLL` | 51.47° N, 0.45° W | `W8V2DT-0HNOQRB7UH1M5` |
| `AIR_LEMD` | Madrid-Barajas Airport | `LEMD` | 40.50° N, 3.57° W | `W8V2DT-0HNOQRB7UH1MV` |
| `AIR_LPPT` | Lisbon Humberto Delgado Airport | `LPPT` | 38.77° N, 9.13° W | `W8V2DT-0HNOQRB7UH1NP` |
| `AIR_GOOY` | Dakar Blaise Diagne Airport | `GOOY` | 14.67° N, 17.07° W | `W8V2DT-0HNOQRB7UH1OI` |
| `AIR_GVAC` | Sal Amílcar Cabral Airport | `GVAC` | 16.74° N, 22.95° W | `W8V2DT-0HNOQRB7UH1PB` |
| `AIR_SBRF` | Recife Guararapes Airport | `SBRF` | 8.13° S, 34.92° W | `W8V2DT-0HNOQRB7UH1Q4` |
| `AIR_SBGL` | Rio de Janeiro Galeão Airport | `SBGL` | 22.81° S, 43.25° W | `W8V2DT-0HNOQRB7UH1QT` |
| `AIR_SAEZ` | Buenos Aires Ezeiza Airport | `SAEZ` | 34.82° S, 58.54° W | `W8V2DT-0HNOQRB7UH1RN` |
| `AIR_SUMU` | Montevideo Carrasco Airport | `SUMU` | 34.84° S, 56.03° W | `W8V2DT-0HNOQRB7UH1SH` |
| `AIR_SCEL` | Santiago Arturo Merino Benítez | `SCEL` | 33.39° S, 70.79° W | `W8V2DT-0HNOQRB7UH1TA` |

---

### 1.5 Ground Control Engine (GCE) Reference Points

1. **11 Strategic Zone Polygons:**
   - Names: `ZONE_SAN_CARLOS`, `ZONE_BLUFF_COVE`, `ZONE_GOOSE_GREEN`, `ZONE_MT_KENT`, `ZONE_FALKLAND_SOUND`, `ZONE_PORT_HOWARD`, `ZONE_FOX_BAY`, `ZONE_TEAL_INLET`, `ZONE_PEBBLE_ISLAND`, `ZONE_STANLEY`, `ZONE_PLEASANT`.
   - **Boundary RPs:** At least 3 points per zone named `ZONE_<NAME>_1`, `ZONE_<NAME>_2`, etc.  
     *(CRITICAL: Do NOT include `[CTRL` in boundary RP names!)*
2. **Dynamic UI Label RPs:**
   - 1 locked RP placed in the center of each zone named: `ZONE_<NAME> [CTRL: 0%]`.
   - The engine dynamically updates this label every hour (e.g., `ZONE_SAN_CARLOS [CTRL: 45%] - UK BEACHHEAD (CAS, NGFS)`).
3. **Global ISR Zone (`GCE_logic` Side):**
   - 100 NM outer ring named `ZONE_FALKLANDS_ISR_1`, `ZONE_FALKLANDS_ISR_2`, etc.

---

### 1.6 Argentine Submarine Patrol Missions (Side: Argentina)

Pre-created in the CMO Mission Editor for side `Argentina`. Submarines spawned via CTFS (`ApplyArgentineBoons`) are automatically assigned to these missions:

| Mission Name | Assigned Submarine Asset | Escalation Trigger | Patrol Focus / Role |
| :--- | :--- | :--- | :--- |
| **`SUB PATROL 1`** | `ARA Santa Cruz (Type 209)` | **0 pts** (Baseline Force) | Standing peacetime ASW/ASuW patrol grid north of the islands |
| **`SUB PATROL 2`** | `ARA Salta (Type 209)` | **70 pts** (+350 hrs delay) | Forward interdiction grid northeast of East Falkland |
| **`SUB PATROL 3`** | `ARA San Luis (Type 209)` | **75 pts** (+375 hrs delay) | Secondary ambush sector guarding western/southern approaches |

---

## 2. Master CMO Event Wiring Matrix

Configure each event in the CMO Event Manager (`Editor -> Event Manager`):

| # | Event Name | Trigger Type | Trigger Settings | Repeatable | Condition | Action (Script Target) |
| :- | :--- | :--- | :--- | :-: | :--- | :--- |
| **01** | `EVT_INIT_Scenario` | `Time` | `00:00:01` | **No** | None | Master Init Script (GCE, REE, NSAP) |
| **02** | `EVT_CTFS_Open_Dialog` | `Time` | `00:00:02` | **No** | None | [CTFS/core.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/CTFS/core.lua) (`CTFS.OpenDialog()`) |
| **03** | `EVT_NSAP_Master_Ticker` | `Regular Time` | Every **15 min** (or 30m) | **Yes** | None | [NSAP/nsap-engine.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/NSAP/nsap-engine.lua) |
| **04** | `EVT_DWE_Master_Ticker` | `Regular Time` | Every **6 hrs** (or 12h) | **Yes** | None | [DWE/weather-engine2.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/DWE/weather-engine2.lua) |
| **05** | `EVT_GCE_Unit_Consumption`| `Regular Time` | Every **15 to 30 min** | **Yes** | `COND_Carrier_Approaches` | [GCE/consumption.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/GCE/consumption.lua) |
| **06** | `EVT_GCE_Core_Loop` | `Regular Time` | Every **1 hour** | **Yes** | `COND_Carrier_Approaches` | [GCE/core-engine-loop.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/GCE/core-engine-loop.lua) |
| **07** | `EVT_GCE_AI_Director` | `Regular Time` | Every **6 to 12 hrs** | **Yes** | `COND_Carrier_Approaches` | [GCE/ai-director.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/GCE/ai-director.lua) |
| **08** | `EVT_GCE_Counter_Offensive`| `Regular Time`| Every **12 to 24 hrs** | **Yes** | `COND_Carrier_Approaches` | [GCE/counter-offensive.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/GCE/counter-offensive.lua) |
| **09** | `EVT_REE_Master_Ticker` | `Time` | Set to first event time | **Yes** | None | [REE/master-ticker.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/REE/master-ticker.lua) (Self-chaining) |
| **10** | `EVT_UK_Loss_Tracker` | `Unit is Destroyed` | Target Filter: Side `UK` | **Yes** | None | [GCE/uk-loss-tracker.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/GCE/uk-loss-tracker.lua) |

---

## 3. Detailed Event Setup & Action Code Blocks

### Event 01: `EVT_INIT_Scenario` (Scenario Start / Setup)
* **Trigger:** Native `Time` Trigger at `00:00:01` (or `Scenario is Loaded`).
* **Repeatable:** `false`
* **Condition:** None
* **Action (Lua Script):**
```lua
-- Development Mode Loader (Or paste inline for release)
local gceInit = ScenEdit_RunScript("Development\\Global\\Falklands Systems\\GCE\\gce-init-script.lua")
local reeInit = ScenEdit_RunScript("Development\\Global\\Falklands Systems\\REE\\ree-init-script.lua")
local nsapInit = ScenEdit_RunScript("Development\\Global\\Falklands Systems\\NSAP\\nsap-init-script.lua")

if gceInit and reeInit and nsapInit then
    print("[INIT] All Falklands 2027 engine initializers executed successfully.")
else
    print("[INIT WARNING] One or more initializer scripts failed to load via ScenEdit_RunScript.")
end
```

---

### Event 02: `EVT_CTFS_Open_Dialog` (Carrier Task Force Selector UI)
* **Trigger:** Native `Time` Trigger at `00:00:02`.
* **Repeatable:** `false`
* **Condition:** None
* **Action (Lua Script):**
```lua
local candidates = {
    "Development\\Global\\Falklands Systems\\CTFS\\core.lua",
    "Global\\Falklands Systems\\CTFS\\core.lua",
    "Falklands Systems\\CTFS\\core.lua",
    "CTFS\\core.lua"
}
local loaded = false
for _, path in ipairs(candidates) do
    if ScenEdit_RunScript(path) then
        loaded = true
        break
    end
end
if not loaded and ScenEdit_UseAttachment then
    loaded = pcall(ScenEdit_UseAttachment, "core.lua")
end

if CTFS and CTFS.OpenDialog then
    CTFS.OpenDialog()
else
    ScenEdit_MsgBox("CTFS Error: Could not load core.lua via ScenEdit_RunScript or Attachment.", 1)
end
```

---

### Event 03: `EVT_NSAP_Master_Ticker` (Civil Traffic & Shipping Engine)
* **Trigger:** `Regular Time` Trigger
  * Interval: `00:15:00` (15 minutes) or `00:30:00` (30 minutes)
* **Repeatable:** `true`
* **Condition:** None
* **Action (Lua Script):**
```lua
if NSAP and NSAP.Run then
    NSAP.Run()
else
    local candidates = {
        "Development\\Global\\Falklands Systems\\NSAP\\nsap-engine.lua",
        "Global\\Falklands Systems\\NSAP\\nsap-engine.lua",
        "Falklands Systems\\NSAP\\nsap-engine.lua"
    }
    for _, path in ipairs(candidates) do
        if ScenEdit_RunScript(path) then break end
    end
end
```

---

### Event 04: `EVT_DWE_Master_Ticker` (Dynamic Weather Engine)
* **Trigger:** `Regular Time` Trigger
  * Interval: `06:00:00` (every 6 hours) or `12:00:00` (every 12 hours)
* **Repeatable:** `true`
* **Condition:** None
* **Action (Lua Script):**
```lua
local candidates = {
    "Development\\Global\\Falklands Systems\\DWE\\weather-engine2.lua",
    "Global\\Falklands Systems\\DWE\\weather-engine2.lua",
    "DWE\\weather-engine2.lua"
}
for _, path in ipairs(candidates) do
    if ScenEdit_RunScript(path) then break end
end
```

---

### Event 05: `EVT_GCE_Unit_Consumption` (Ground Unit Ingestion into CP)
* **Trigger:** `Regular Time` Trigger
  * Interval: `00:15:00` (15 minutes) or `00:30:00` (30 minutes)
* **Repeatable:** `true`
* **Condition:** `COND_Carrier_Approaches` (Lua Script Condition):
  ```lua
  return ScenEdit_GetKeyValue("UK_CARRIER_ARRIVES_FALKLAND_APPROACHES") == "true"
  ```
  *(Prevents processing while fleet is in transit or staging at Ascension).*
* **Action (Lua Script):**
```lua
local candidates = {
    "Development\\Global\\Falklands Systems\\GCE\\consumption.lua",
    "Global\\Falklands Systems\\GCE\\consumption.lua",
    "GCE\\consumption.lua"
}
for _, path in ipairs(candidates) do
    if ScenEdit_RunScript(path) then break end
end
```

---

### Event 06: `EVT_GCE_Core_Loop` (Hourly Tug-of-War Combat Engine)
* **Trigger:** `Regular Time` Trigger
  * Interval: `01:00:00` (every 1 in-game hour)
* **Repeatable:** `true`
* **Condition:** `COND_Carrier_Approaches` (Lua Script Condition):
  ```lua
  return ScenEdit_GetKeyValue("UK_CARRIER_ARRIVES_FALKLAND_APPROACHES") == "true"
  ```
  *(Prevents hourly tug-of-war shifts before UK forces arrive).*
* **Action (Lua Script):**
```lua
local candidates = {
    "Development\\Global\\Falklands Systems\\GCE\\core-engine-loop.lua",
    "Global\\Falklands Systems\\GCE\\core-engine-loop.lua",
    "GCE\\core-engine-loop.lua"
}
for _, path in ipairs(candidates) do
    if ScenEdit_RunScript(path) then break end
end
```

---

### Event 07: `EVT_GCE_AI_Director` (Argentine Supply Flights & Reserves)
* **Trigger:** `Regular Time` Trigger
  * Interval: `06:00:00` or `12:00:00` (every 6 or 12 hours)
* **Repeatable:** `true`
* **Condition:** `COND_Carrier_Approaches` (Lua Script Condition):
  ```lua
  return ScenEdit_GetKeyValue("UK_CARRIER_ARRIVES_FALKLAND_APPROACHES") == "true"
  ```
  *(Prevents Argentine supply flights from accumulating thousands of bonus points during the 2–3 week transit).*
* **Action (Lua Script):**
```lua
local candidates = {
    "Development\\Global\\Falklands Systems\\GCE\\ai-director.lua",
    "Global\\Falklands Systems\\GCE\\ai-director.lua",
    "GCE\\ai-director.lua"
}
for _, path in ipairs(candidates) do
    if ScenEdit_RunScript(path) then break end
end
```

---

### Event 08: `EVT_GCE_Counter_Offensive` (Argentine AI Counter-Offensive)
* **Trigger:** `Regular Time` Trigger
  * Interval: `12:00:00` or `24:00:00` (every 12 to 24 hours)
* **Repeatable:** `true`
* **Condition:** `COND_Carrier_Approaches` (Lua Script Condition):
  ```lua
  return ScenEdit_GetKeyValue("UK_CARRIER_ARRIVES_FALKLAND_APPROACHES") == "true"
  ```
  *(Ensures counter-attacks only evaluate once the combat phase begins).*
* **Action (Lua Script):**
```lua
local candidates = {
    "Development\\Global\\Falklands Systems\\GCE\\counter-offensive.lua",
    "Global\\Falklands Systems\\GCE\\counter-offensive.lua",
    "GCE\\counter-offensive.lua"
}
for _, path in ipairs(candidates) do
    if ScenEdit_RunScript(path) then break end
end
```

---

### Event 09: `EVT_REE_Master_Ticker` (Random Event Engine - Self-Chaining)
* **Trigger:** Native `Time` Trigger named `T_REE_Master_Ticker`
  * Initial Trigger Time: Set to scenario start timestamp $+ 6$ to $12$ hours (e.g. `2027-12-26 12:00:00`).
* **Repeatable:** `true`
* **Condition:** None
* **Action (Lua Script):**
```lua
local candidates = {
    "Development\\Global\\Falklands Systems\\REE\\master-ticker.lua",
    "Global\\Falklands Systems\\REE\\master-ticker.lua",
    "REE\\master-ticker.lua"
}
for _, path in ipairs(candidates) do
    if ScenEdit_RunScript(path) then break end
end
```
> **Self-Chaining Architecture:** REE does **not** poll continuously. Each time it fires, `master-ticker.lua` computes the exact second for the next event and updates `T_REE_Master_Ticker` dynamically, consuming 0.00% CPU in between events.

---

### Event 10: `EVT_UK_Loss_Tracker` (UK Political Casualty Score)
* **Trigger:** Native `Unit is Destroyed` Trigger
  * Target Filter: `Side = UK` (leave Unit Type unfiltered to track ships, subs, and aircraft).
* **Repeatable:** `true`
* **Condition:** None
* **Action (Lua Script):**
```lua
local candidates = {
    "Development\\Global\\Falklands Systems\\GCE\\uk-loss-tracker.lua",
    "Global\\Falklands Systems\\GCE\\uk-loss-tracker.lua",
    "GCE\\uk-loss-tracker.lua"
}
for _, path in ipairs(candidates) do
    if ScenEdit_RunScript(path) then break end
end
```

---

### Event 11: `EVT_OT_Opening_Directive` (Objective Tracker Initialization & Opening SITREP)
* **Trigger:** Native `Regular Time` Trigger named `T_OT_Opening_Directive`
  * Interval / Initial Fire: `00:05:00` (5 minutes post scenario start / immediately post-CTFS).
* **Repeatable:** `false` (fires once to register Special Action and open opening briefing modal)
* **Condition:** None
* **Action (Lua Script):**
```lua
local candidates = {
    "Development\\Global\\Falklands Systems\\OT\\core.lua",
    "Global\\Falklands Systems\\OT\\core.lua",
    "OT\\core.lua"
}
local loaded = false
for _, path in ipairs(candidates) do
    if ScenEdit_RunScript(path) then
        loaded = true
        break
    end
end

if loaded and OT then
    OT.RegisterSpecialAction()
    OT.OpenUI()
end
```

---

### Event 12: `EVT_OT_Hourly_Evaluator` (Objective Tracker Autonomous Evaluation & State Sync)
* **Trigger:** Native `Regular Time` Trigger named `T_OT_Hourly_Evaluator`
  * Interval: `01:00:00` (every 1 in-game hour).
* **Repeatable:** `true`
* **Condition:** None
* **Action (Lua Script):**
```lua
local candidates = {
    "Development\\Global\\Falklands Systems\\OT\\core.lua",
    "Global\\Falklands Systems\\OT\\core.lua",
    "OT\\core.lua"
}
local loaded = false
for _, path in ipairs(candidates) do
    if ScenEdit_RunScript(path) then
        loaded = true
        break
    end
end

if loaded and OT then
    OT.EvaluateAll()
end
```

---

## 4. Campaign Milestone Events (REE Tiers & NSAP Progression)

To unlock progressive REE story tiers and escalate NSAP Trojan operations as the fleet sails south, configure the following area-entry milestone events:

### Milestone 1A: Carrier Arrival at Ascension (Unlocks REE Tier 1)
* **Event Name:** `EVT_MILESTONE_Ascension_Arrival`
* **Trigger:** `Unit Enters Area`
  * Target: Unit `HMS Queen Elizabeth` (or any combatant of Side `UK`)
  * Area: Bounding box surrounding Ascension Island (`AREA_ASCENSION_BOX`)
* **Repeatable:** `false`
* **Condition:** None
* **Action (Lua Script):**
```lua
ScenEdit_SetKeyValue("UK_CARRIER_ARRIVES_ASCENSION", "true")
print("[CAMPAIGN PROGRESSION] Milestone reached: Task Force flagship arrived at Ascension Island. REE Tier 1 unlocked.")
```

---

### Milestone 1B: Bay-Class Amphibious Group Arrival at Ascension
* **Event Name:** `EVT_MILESTONE_BayClass_Ascension_Arrival`
* **Trigger:** `Unit Enters Area`
  * Target: Unit `RFA Lyme Bay` (Amphibious Assault Group)
  * Area: Bounding box surrounding Ascension Island (`AREA_ASCENSION_BOX`)
* **Repeatable:** `false`
* **Condition:** None
* **Action (Lua Script):**
```lua
ScenEdit_SetKeyValue("UK_BAYCLASS_ARRIVES_ASCENSION", "true")
print("[CAMPAIGN PROGRESSION] Milestone reached: Amphibious echelon (RFA Lyme Bay) arrived at Ascension Island. Embarkation & staging ready.")
```

---

### Milestone 2: Falklands Approaches ~600 NM (Unlocks REE Tier 2)
* **Event Name:** `EVT_MILESTONE_Falklands_Approaches`
* **Trigger:** `Unit Enters Area`
  * Target: Unit `HMS Queen Elizabeth` (or Side `UK`)
  * Area: 600 NM radius boundary around the Falklands (`AREA_FALKLANDS_600NM`)
* **Repeatable:** `false`
* **Condition:** None
* **Action (Lua Script):**
```lua
ScenEdit_SetKeyValue("UK_CARRIER_ARRIVES_FALKLAND_APPROACHES", "true")
print("[CAMPAIGN PROGRESSION] Milestone reached: Task Force entered Falklands Approaches (~600 NM). REE Tier 2 unlocked.")
```

---

### Milestone 3: Outer Falklands Perimeter (Unlocks REE Tier 3)
* **Event Name:** `EVT_MILESTONE_Greater_Falklands_Perimeter`
* **Trigger:** `Unit Enters Area` (or `Unit is Detected`)
  * Target: Side `UK`
  * Area: ~250 NM boundary around Falklands (`AREA_GREATER_FALKLANDS`)
* **Repeatable:** `false`
* **Condition:** None
* **Action (Lua Script):**
```lua
ScenEdit_SetKeyValue("UK_UNITS_SPOTTED_GREATER_FALKLANDS_ZONE", "true")
print("[CAMPAIGN PROGRESSION] Milestone reached: UK units entered Greater Falklands Zone. REE Tier 3 unlocked.")
```

---

### Milestone 4: Falklands Vicinity / Amphibious Landings (Unlocks REE Tier 4)
* **Event Name:** `EVT_MILESTONE_Vicinity_Falklands`
* **Trigger:** `Unit Enters Area`
  * Target: Side `UK`
  * Area: Coastal Falklands waters (`AREA_FALKLANDS_COASTAL`)
* **Repeatable:** `false`
* **Condition:** None
* **Action (Lua Script):**
```lua
ScenEdit_SetKeyValue("UK_UNITS_SPOTTED_VICINITY_FALKLANDS", "true")
print("[CAMPAIGN PROGRESSION] Milestone reached: UK units in immediate Falklands vicinity. REE Tier 4 unlocked.")
```

---

## 5. Player Special Actions (In-Game Menu Items)

Special Actions allow players to open interactive dashboards from the CMO top menu (`Actions -> Special Actions`):

### Special Action 1: On-Demand GCE Strategic SITREP
Register this once by pasting into the Scenario Editor Lua Console:
```lua
ScenEdit_SetSpecialAction({
    ActionName   = "GCE_ViewSITREP",
    text         = "GCE: View Strategic SITREP Dashboard",
    ScriptText   = [[
        local candidates = {
            "Development\\Global\\Falklands Systems\\GCE\\sitrep-generator.lua",
            "Global\\Falklands Systems\\GCE\\sitrep-generator.lua",
            "GCE\\sitrep-generator.lua"
        }
        for _, path in ipairs(candidates) do
            if ScenEdit_RunScript(path) then break end
        end
        if GCE_GenerateSITREP then GCE_GenerateSITREP() end
    ]],
    isRepeatable = true,
    isContainer  = false
})
```

---

### Special Action 2: DWE Tactical Weather Dispatch (Optional On-Demand METOC)
```lua
ScenEdit_SetSpecialAction({
    ActionName   = "DWE_ViewWeatherReport",
    text         = "METOC: View Theater Weather Bulletin",
    ScriptText   = [[
        local candidates = {
            "Development\\Global\\Falklands Systems\\DWE\\weather-engine2.lua",
            "Global\\Falklands Systems\\DWE\\weather-engine2.lua",
            "DWE\\weather-engine2.lua"
        }
        for _, path in ipairs(candidates) do
            if ScenEdit_RunScript(path) then break end
        end
    ]],
    isRepeatable = true,
    isContainer  = false
})
```

---

### Special Action 3: Objective Tracker C2 Directives & Logistics HUD
Allows the player to open the full modal operational directive dashboard on-demand at any time from the top menu (`Actions -> Special Actions`). Registered automatically by `EVT_OT_Opening_Directive` or manually via:
```lua
ScenEdit_SetSpecialAction({
    ActionName   = "OT_ViewDirectives",
    text         = "📋 Objective Tracker (C2 SITREP)",
    ScriptText   = [[
        local candidates = {
            "Development\\Global\\Falklands Systems\\OT\\core.lua",
            "Global\\Falklands Systems\\OT\\core.lua",
            "OT\\core.lua"
        }
        for _, path in ipairs(candidates) do
            if ScenEdit_RunScript(path) then break end
        end
        if OT and OT.OpenUI then OT.OpenUI() end
    ]],
    isRepeatable = true,
    isContainer  = false
})
```

---

## 6. Development vs Release Mode Deployment Checklist

Follow this workflow to transition from active development to final release:

### Phase A: Active Development & Testing (Current State)
* [x] Event Actions use `ScenEdit_RunScript("Development\\...")` to hot-reload edits from VS Code immediately.
* [x] `FALKL_DEV_MODE = "true"` is set in the Key-Value store to enable detailed telemetry for GCE, DWE, REE, and NSAP.
* [x] CTFS uses `CTFS.OpenDialog()` to freeze simulation time during initial fleet setup.

### Phase B: Final Release Packaging (Before Steam Workshop / Community Distribution)
1. **Inline Script Pasting:**
   - For each event action, replace the `ScenEdit_RunScript` loader with the complete contents of the `.lua` file pasted directly into the Action text box.
   - This eliminates all external file dependencies on the player's computer.
2. **Deactivate Developer Mode:**
   - Execute in the Editor Lua Console before final `.scen` save:
     ```lua
     ScenEdit_SetKeyValue("FALKL_DEV_MODE", "false")
     ScenEdit_SetKeyValue("REE_DEV_FORCE_EVENT_HOURLY", "false")
     ScenEdit_SetKeyValue("REE_DEV_FORCE_SEQUENTIAL", "false")
     ```
3. **Verify Neutral Airfields & Reference Points:**
   - Run a scenario check to confirm all 10 gateway airfields exist under `Neutral` side, and all 11 GCE UI labels (`ZONE_<NAME> [CTRL: 0%]`) are locked in place.
