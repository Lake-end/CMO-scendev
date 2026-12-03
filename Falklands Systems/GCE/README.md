# Ground Control Engine (GCE) — Falklands 2027

An abstracted, logistics- and combat-power-based ground control engine designed for **Command: Modern Operations (CMO)**. 

The GCE replaces micromanagement of ground sub-units with a strategic tug-of-war system. Players deploy physical combat groups into coastal or inland zones, where they are consumed into numerical **Combat Power (CP)**. The engine continuously evaluates local air cover, naval gunfire support, situational awareness, and supply tethers to dynamically shift zone control percentages, update map labels, flip base facilities, and trigger AI counter-offensives.

---

## 1. Directory & File Structure

All GCE files are organized within your scenario project structure as follows:

```text
Falklands Systems/
└── GCE/
    ├── gce-init-script.lua            -- Script 1: Key-Value store baseline initialization
    ├── consumption.lua                -- Script 2: Ground unit ingestion and CP conversion
    ├── core-engine-loop.lua           -- Script 3: Hourly combat math, tether checks & base handovers
    ├── sitrep-generator.lua           -- Script 4: On-demand HTML theater overview window
    ├── ai-director.lua                -- Script 5A: Argentine AI Director (mainland supply & reserves)
    ├── counter-offensive.lua          -- Script 5B: Argentine AI Counter-Offensive (physical threat spawns)
    └── uk-loss-tracker.lua            -- Script 6: Global political loss score & defeat fail-state
```

> **Design Principle:** Every script is **self-contained** with zero external file dependencies or global variable requirements outside CMO's persistent Key-Value (`ScenEdit_SetKeyValue` / `ScenEdit_GetKeyValue`) store. This ensures 100% immunity to save/load memory wipes.

---

## 2. Strategic Mechanics & Operational Flow

```text
┌─────────────────────────┐
│  Physical Unit Deployment│  (Marines / Armor / Artillery land in Zone)
└────────────┬────────────┘
             │
             ▼
┌─────────────────────────┐
│ Consumption Infiltration │  (Script 2 converts unit into CP points & deletes map object)
└────────────┬────────────┘
             │
             ▼
┌─────────────────────────┐
│ Core Engine Loop (1 hr) │  (Script 3 applies CAS, NGFS, ISR, Morale & Supply Tether)
└────────────┬────────────┘
             │
             ├──────────────────────────┐
             ▼                          ▼
┌─────────────────────────┐  ┌─────────────────────────┐
│ Tug-of-War Shift (CP%)  │  │ Strategic Capture (85%) │ (Base & embarked assets flip side)
└────────────┬────────────┘  └─────────────────────────┘
             │
             ▼
┌─────────────────────────┐
│ ARG AI Counter-Attack   │  (Script 5 injects ARG power & spawns strike/SAM threats)
└────────────┬────────────┘
             │
             ▼
┌─────────────────────────┐
│ Victory / Defeat Checks │  (Script 3 Win Check / Script 6 Political Loss Score)
└─────────────────────────┘
```

### Key Operational Rules

* **Logistics & Consumption:** Ground facilities (e.g., Royal Marine Companies, Gun Batteries) entering a zone polygon are absorbed into the zone's persistent CP pool and deleted from the tactical map to preserve game performance.
* **Supply Tether (24-Hour Grace Period):** To push past 20% control into a beachhead breakout (<50% control), an Amphibious or Auxiliary ship must operate within the zone's polygon. Resting a ship in the zone grants **24 hours of supply grace**. If unsupplied when the timer expires, ground forces suffer a **90% combat effectiveness penalty**.
* **Dynamic Modifiers:**
  * **Close Air Support (CAS):** +25% CP bonus when Attack/Fighter aircraft or Utility/Naval Utility helicopters operate inside the zone polygon.
  * **Naval Gunfire Support (NGFS):** +15% CP bonus when surface combatants (FFG/DDG) are present inside the coastal zone polygon.
  * **Global ISR (`ZONE_FALKLANDS_ISR`):** +25% global CP bonus when AEW (Wedgetail), MPA (Poseidon), or UAV assets operate within 100 NM of the islands.
* **Argentine AI Counter-Offensive:** Evaluates daily (25% chance per cycle). Launches a counter-push against any zone with >50% UK control. Injects +150 ARG CP (plus bonuses for spawned units), drops UK control by 10%, resets secured status, and physically spawns:
  * **Dynamic Sector Reserves (CTFS Boons):** Draws available Spike ER ATGM teams, RBS 70 NG MANPADS, 40mm Bofors SPAAGs, and 155mm M109A5 SP howitzers from the zone's reserve pool.
  * **Baseline Ambush Air Defense:** Deploys a local garrison MANPADS section if no reserve MANPADS remain.
  * **Coastal SSM Interdiction:** 1x Coastal SSM (MM.40 Blk II Exocet) Battery (if coastal zone).
  * **QRA CAS Bomb Raid:** 1x Mainland A-4AR Strike Flight inbound from the west, dynamically assigned to a zone air-to-ground patrol mission.

---

## 3. Map & Reference Point Setup Requirements

The GCE relies on strict Reference Point (RP) naming conventions to detect boundaries and update dynamic UI labels on the main map:

1. **Zone Polygons:** Each zone requires at least 3 outer RPs named using the prefix format `ZONE_NAME_1`, `ZONE_NAME_2`, etc. (e.g., `ZONE_SAN_CARLOS_1`). Do **NOT** include `[CTRL` in boundary RP names.
2. **Dynamic UI Label RP:** Place a single, locked RP near the center of each strategic zone named exactly:  
   `ZONE_NAME [CTRL: 0%]` *(e.g., `ZONE_SAN_CARLOS [CTRL: 0%]`)*.  
   The engine automatically renames this RP every hour with current control status and active modifiers (e.g., `ZONE_SAN_CARLOS [CTRL: 42%] - UK BEACHHEAD (CAS, NGFS)`).
3. **Global ISR Zone:** Create a 100 NM outer boundary surrounding the theater named `ZONE_FALKLANDS_ISR_1`, `ZONE_FALKLANDS_ISR_2`, etc.

### Strategic Zone Identifiers (11 Primary Zones)
* `ZONE_SAN_CARLOS`
* `ZONE_BLUFF_COVE`
* `ZONE_GOOSE_GREEN`
* `ZONE_MT_KENT`
* `ZONE_FALKLAND_SOUND`
* `ZONE_PORT_HOWARD`
* `ZONE_FOX_BAY`
* `ZONE_TEAL_INLET`
* `ZONE_PEBBLE_ISLAND`
* `ZONE_STANLEY`
* `ZONE_PLEASANT`

---

## 4. CMO Event Engine Integration & Wiring Table

Configure the following triggers, actions, and frequencies inside the CMO Event Editor UI:

| Script Name | Filename | Location | Event Trigger Type | Frequency / Condition | Target Side |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Script 1: Master Init** | `gce-init-script.lua` | `GCE/` | Time Trigger | `00:00:01` (Scenario Start) | Global |
| **Script 2: Consumption** | `consumption.lua` | `GCE/` | Regular Time Trigger | Every **15 - 30 Minutes**<br>Condition: `COND_Carrier_Approaches` | `UK` |
| **Script 3: Core Engine Loop** | `core-engine-loop.lua` | `GCE/` | Regular Time Trigger | Every **1 Hour**<br>Condition: `COND_Carrier_Approaches` | `UK` / `Argentina` |
| **Script 4: HTML SITREP** | `sitrep-generator.lua` | `GCE/` | Special Action / Time | On-Demand (Menu) / Every **6 Hours** | `UK` |
| **Script 5A: AI Director** | `ai-director.lua` | `GCE/` | Regular Time Trigger | Every **6 - 12 Hours**<br>Condition: `COND_Carrier_Approaches` | `Argentina` |
| **Script 5B: AI Counter-Attack**| `counter-offensive.lua`| `GCE/` | Regular Time Trigger | Every **12 - 24 Hours**<br>Condition: `COND_Carrier_Approaches` | `Argentina` |
| **Script 6: UK Loss Tracker** | `uk-loss-tracker.lua` | `GCE/` | Unit Destroyed Trigger | Target Filter: Side = `UK` | `UK` |

### Setting Up the On-Demand SITREP Special Action
To allow the player to open the HTML SITREP via the top menu at any time, execute this line once in the Scenario Editor Lua Console:

```lua
ScenEdit_SetSpecialAction({
    ActionName = "GCE_ViewSITREP",
    text = "GCE: View Strategic SITREP",
    ScriptText = [[
        ScenEdit_RunScript("Development\\Global\\Falklands Systems\\GCE\\sitrep-generator.lua")
        if GCE_GenerateSITREP then GCE_GenerateSITREP() end
    ]],
    isRepeatable = true,
    isContainer = false
})
```

---

## 5. Script Breakdown & Database ID Configuration

### Database ID Configuration (`Script 5B: counter-offensive.lua`)
Threat spawns use verified DB3000 v519 database IDs:

```lua
local DBID_ARG_MANPADS = 3913 -- SAM Plt (RBS 70 NG MANPADS x 3)
local DBID_ARG_SSM     = 1677 -- SSM Bty (MM.40 Blk II Exocet)
local DBID_ARG_SPIKE   = 3507 -- ATGM Plt (Rafael Spike ER x 2)
local DBID_ARG_AAA     = 3613 -- AAA Section (40mm Bofors SPAAG x 2)
local DBID_ARG_ARTY    = 408  -- Arty Bty (155mm/39 M109A5 SP Howitzer)
local DBID_ARG_STRIKE  = 73   -- A-4AR Fightinghawk
local DBID_ARG_LOADOUT = 117  -- Mk82 LDGP, Long-Range (4x 500lb Bombs)
```

### Fail-State Thresholds (`Script 6: uk-loss-tracker.lua`)
Located in `Falklands Systems/GCE/uk-loss-tracker.lua`. The UK political collapse threshold is set to **250 points**:
* **Aircraft Carrier (CV/CVN):** +150 pts
* **Amphibious Assault (LHD/LPD):** +100 pts
* **Submarine (SSN):** +75 pts
* **Surface Combatant (DDG/FFG):** +50 pts
* **Auxiliary Supply Ship:** +40 pts
* **ISR Aircraft (AEW/MPA):** +30 pts
* **F-35 Fighter:** +20 pts
* **UAV / Drone:** +2 pts

---

## 6. Campaign Victory Condition

Victory is checked automatically at the end of every Core Engine Loop cycle (`Script 3`). Strategic Victory is declared when:
1. `ZONE_STANLEY` is **SECURED** (>=85% control).
2. `ZONE_PLEASANT` is **SECURED** (>=85% control).
3. At least **8 out of 11** total strategic zones are **SECURED**.