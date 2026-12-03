# Objective Tracker (OT) — Tactical Directive & Logistics HUD
**Subsystem:** Objective Tracker (OT)  
**Location:** `Global/Falklands Systems/OT/`  
**Engine:** `OT/core.lua` (v1)  
**UI Interface:** `OT/ot_ui.html` (In-Game Modal) & `OT/companion.html` (External Companion)  

---

## 1. Overview & System Purpose

The **Objective Tracker (OT)** provides the player with an authoritative Command & Control (C2) tactical directive dashboard throughout the 21-day campaign. Spanning the entire 8,000 NM operational theater—from the UK to Ascension Island, down through the Mid-Atlantic transit, and into the amphibious assault on the Falklands—the OT organizes all strategic, operational, logistical, and tactical missions into a unified military HUD.

### Key Architectural Features:
* **4-Phase Campaign Progression:** Automatically reveals and transitions objectives across 4 chronological operational phases.
* **Deep Ascension Island Logistics Engine:** Tracks multi-commodity staging milestones:
  * Bulk Aviation Kerosene (5,000t target)
  * Mobile Maintenance Workshops & Shelters (6 units)
  * Role 2/3 Field Hospital Medical Facility (1 unit)
  * Clarence Bay Lighterage (4x Mexeflote / LCVP barges)
  * Fleet Bunkering (6x capital warships replenished from STUFT tankers)
  * Strategic Troop Air-to-Sea Cross-Decking (1,200 infantry embarked onto Bay-class LSDAs)
* **Smart Autonomous Evaluators:** Automatically checks GCE zone control percentages, target unit elimination (SEAD/FACs), fleet coordinates, and logistics counters. **Eliminates the need for dozens of manual Scenario Editor triggers.**
* **Dual-Interface Execution:**
  * **In-Game Modal Dialog:** Registered as a player **Special Action** (`Special Actions -> 📋 Objective Tracker (C2 SITREP)`). Pauses the game clock for calm operational review.
  * **Second-Screen Live Companion:** Standalone browser page (`OT/companion.html`) that can stay open on a secondary monitor or tablet, auto-polling `ot_state.js` every 3 seconds while CMO simulation runs uninterrupted!

---

## 2. File Organization

```
Global/Falklands Systems/OT/
├── README.md               -- System overview & setup guide (this file)
├── design-document.md      -- Full architectural design and technical specifications
├── task-catalog.md         -- Master catalog defining all 17 campaign tasks and evaluators
├── core.lua                -- Master Lua backend engine, objective registry, and auto-evaluators (v4)
├── ot_ui.html              -- In-game responsive HTML template for UI_CallAdvancedHTMLDialog
├── companion.html          -- Standalone persistent browser companion for secondary monitors
└── ot_state.js             -- Live serialized state exported by core.lua for the companion
```

---

## 3. Scenario Integration & Event Wiring

The Objective Tracker requires only **two simple CMO events**. Because paths like `"Development\\Global\\Falklands Systems\\..."` exist **only on the scenario developer's machine**, you must use the appropriate mode below depending on whether you are actively editing or preparing the `.scen` file for Steam Workshop distribution:

---

### Mode A: Active Development (Hot-Reloading from Disk)
*Use this during active scenario creation and testing so external code changes take effect immediately without copy-pasting.*

#### Event 1: Initial Opening Directive (`EVT_OT_Opening_Directive`)
* **Trigger:** `Regular Time` set to **5 minutes** (or immediately post-CTFS).
* **Repeatable:** `false`
* **Action (Lua Script):**
```lua
if ScenEdit_RunScript("Development\\Global\\Falklands Systems\\OT\\core.lua") then
    OT.RegisterSpecialAction()
    OT.OpenUI()
end
```

#### Event 2: Hourly Evaluation & State Synchronization (`EVT_OT_Hourly_Evaluator`)
* **Trigger:** `Regular Time` set to **1 in-game hour**.
* **Repeatable:** `true`
* **Action (Lua Script):**
```lua
if ScenEdit_RunScript("Development\\Global\\Falklands Systems\\OT\\core.lua") then
    OT.EvaluateAll()
end
```

---

### Mode B: Steam Workshop / Public Release (Zero-Dependency Inlining)
*MANDATORY FOR STEAM WORKSHOP: End-users who download the scenario will NOT have your local `Development\` directory. To guarantee the scenario runs out-of-the-box on any computer:*

#### Event 1: Initial Opening Directive (`EVT_OT_Opening_Directive`)
* **Trigger:** `Regular Time` set to **5 minutes**.
* **Repeatable:** `false`
* **Action (Lua Script):**
  1. Open `OT/core.lua`.
  2. Copy the **entire contents** of `OT/core.lua`.
  3. Paste it directly into the Event Action's Lua script box.
  4. At the very bottom of the pasted code, ensure it calls:
```lua
OT.RegisterSpecialAction()
OT.OpenUI()
```
  > [!TIP]
  > **Zero-Dependency Modal UI:** `OT/core.lua` contains the complete `OT.HTML_TEMPLATE` embedded directly as an internal multiline string. When pasted inline, the in-game modal HUD renders seamlessly from memory via `UI_CallAdvancedHTMLDialog` without requiring any external `.html` files on the player's system!

#### Event 2: Hourly Evaluation (`EVT_OT_Hourly_Evaluator`)
* **Trigger:** `Regular Time` set to **1 in-game hour**.
* **Repeatable:** `true`
* **Action (Lua Script):**
```lua
if OT and OT.EvaluateAll then
    OT.EvaluateAll()
end
```

#### Multi-Candidate Fallback Loader (Alternative for Modular Scenarios)
If distributing scripts via scenario folder or attachments rather than full inlining:
```lua
local candidates = {
    "Development\\Global\\Falklands Systems\\OT\\core.lua",
    "Global\\Falklands Systems\\OT\\core.lua",
    "OT\\core.lua"
}
local loaded = false
for _, path in ipairs(candidates) do
    if ScenEdit_RunScript(path) then loaded = true break end
end
if not loaded and ScenEdit_UseAttachment then
    loaded = pcall(ScenEdit_UseAttachment, "core.lua")
end
if loaded and OT then
    OT.EvaluateAll()
end
```

---

## 4. Key-Value Store Reference

| Key-Value Name | Value Type | Description / Role |
| :--- | :---: | :--- |
| `UK_CARRIER_ARRIVES_ASCENSION` | Boolean String (`"true"`) | Flag indicating flagship *HMS Queen Elizabeth* reached Ascension Island. |
| `OT_LOG_ASCENSION_FUEL` | Number String | Accumulated bulk aviation fuel at Ascension (target: 5,000t). |
| `OT_LOG_ASCENSION_SHELTERS` | Number String | Mobile aircraft maintenance workshops deployed (target: 6 units). |
| `OT_LOG_ASCENSION_MED` | Number String | Field hospital medical facility operational (target: 1 unit). |
| `OT_LOG_ASCENSION_BARGES` | Number String | Mexeflote / LCVP lighterage barges deployed in Clarence Bay (target: 4). |
| `OT_LOG_ASCENSION_BUNKERED_SHIPS` | Number String | Fleet capital ships bunkered from STUFT tankers at Ascension (target: 6). |
| `OT_LOG_ASCENSION_TROOPS_EMBARKED` | Number String | Troops airlifted and cross-decked onto Bay-class ships (target: 1,200). |
| `OT_CAMPAIGN_PROGRESS_PCT` | Number String (0-100) | Overall theater completion percentage. |
| `OT_STATUS_<TASK_ID>` | String (`"COMPLETED"`) | Persistent completion state for individual tasks. |

---

## 5. Developer & Companion Usage

### In-Game Usage:
1. Hit `[F4]` or select `Special Actions -> 📋 Objective Tracker (C2 SITREP)` from the top menu at any time.
2. The game clock will pause automatically while you review campaign directives, logistics meters, and coordinates.
3. Click `"Acknowledge & Return to Operations"` to dismiss the modal and immediately resume the simulation.

### Dual-Monitor Second-Screen Usage:
1. Open `Development/Global/Falklands Systems/OT/companion.html` in Google Chrome, Microsoft Edge, or Firefox.
2. Drag the browser window to your secondary display.
3. The companion will automatically poll `ot_state.js` every 3 seconds, updating task progress bars, completion badges, and stats live as you play in CMO!

---

## 6. Steam Workshop Zero-Dependency Release Verification Checklist

Before publishing the final `.scen` scenario file to the Steam Workshop or Matrix Games forum:

1. **Verify In-Game Modal Renders Completely Offline:**
   - The in-game C2 HUD utilizes `UI_CallAdvancedHTMLDialog` with an embedded fallback template (`OT.HTML_TEMPLATE`) inside `OT/core.lua`.
   - Even if the player does not have `ot_ui.html` on disk, the in-game dialog displays 100% of styling, badges, progress bars, and operational directives.
2. **Inline Packaging into `.scen` File:**
   - In CMO Event Manager, open `EVT_OT_Opening_Directive`.
   - Replace the `ScenEdit_RunScript(...)` loader line with the full pasted text of `OT/core.lua` (with `OT.RegisterSpecialAction()` and `OT.OpenUI()` at the bottom).
   - In `EVT_OT_Hourly_Evaluator`, verify it only calls `if OT and OT.EvaluateAll then OT.EvaluateAll() end`.
3. **Special Action Resilience:**
   - The Special Action `📋 Objective Tracker (C2 SITREP)` registered by `OT.RegisterSpecialAction()` does **not** hardcode a single disk path. It checks `if OT and OT.OpenUI then OT.OpenUI() end` first, ensuring players who save, reload, or pause can access their directives without missing file errors.
4. **Silent Companion Export Fallback:**
   - `OT.ExportCompanionState()` safely attempts to write `ot_state.js`. If running in a locked-down end-user Steam environment without the `Development\` folder, `io.open` fails silently without throwing any Lua errors or interrupting gameplay.

