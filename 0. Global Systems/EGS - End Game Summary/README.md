# End Game Summary (EGS) — Setup & User Guide

A lightweight, **single-script**, scenario-portable **Campaign Scoreboard** for **Command: Modern Operations (CMO)**. Designed using a strict **KISS** architecture with zero coupling to other Falklands subsystems (CTFS, GCE, DWE, NSAP, or REE).

---

## 1. Folder Structure

```text
Falklands Systems/
└── EGS/
    ├── design-document.md   -- KISS architectural specification
    ├── objectives-kvs.md    -- Registry where you document your Objective KVS keys
    ├── egs-report.lua       -- Single self-contained script (config + collector + embedded HTML UI)
    ├── egs_ui.html          -- Standalone HTML/SVG preview template (mirrored inside egs-report.lua)
    └── README.md            -- Setup & usage guide (this file)
```

---

## 2. CMO Scenario Setup

### Step 1: Scenario End Event (Required)
Create your Scenario End event in the CMO Event Manager (e.g., `EVT_EGS_End_Scenario`) using your desired victory/end trigger (`Time`, `Score`, `Area`, or called from a Lua script).

- **During Active Development (Lua Script Action):**
  ```lua
  local candidates = {
      "Development\\Global\\Falklands Systems\\EGS\\egs-report.lua",
      "Global\\Falklands Systems\\EGS\\egs-report.lua",
      "Falklands Systems\\EGS\\egs-report.lua"
  }
  for _, path in ipairs(candidates) do
      if ScenEdit_RunScript(path) then break end
  end
  ```
- **For Final Release Packaging:** Paste the entire contents of [egs-report.lua](file:///home/petrij/CMO/dev/CMO-scendev/Falklands%20Systems/EGS/egs-report.lua) inline into the Event Action.
- **Safe Termination:** `egs-report.lua` automatically opens the modal Campaign Scoreboard **before** ending the scenario. Clicking **`Close & End Scenario`** calls `ScenEdit_EndScenario()`; clicking **`Return to Map`** (or `[X]`) keeps the scenario open for map inspection.

---

### Step 2: Named Sunk Ships & Submarines (`EVT_EGS_Loss_Logger`) *(Optional)*
CMO's native `side.losses` aggregates casualties by DB3000 class (e.g., `1x Type 45 Daring`) without individual hull names. To show sunk ships by exact hull name (`HMS Daring [SUNK]`, `ARA Salta`) on the Scoreboard:

1. In CMO **Event Manager**, create a **Repeatable** event named `EVT_EGS_Loss_Logger`.
2. Add two **`Unit is Destroyed`** triggers:
   - Side: `UK` (Target Type: `Ship` / `Submarine`, or unfiltered)
   - Side: `Argentina` (Target Type: `Ship` / `Submarine`, or unfiltered)
3. Set **Action (`Lua Script`)** to:
   ```lua
   local u = ScenEdit_UnitX()
   if u and (u.type == "Ship" or u.type == "Submarine") then
       local function clean(s) return tostring(s or ""):gsub("[|;\r\n]", " ") end
       local entry = table.concat({ clean(u.side), clean(u.type), clean(u.name), clean(u.classname) }, "|")
       local prev = ScenEdit_GetKeyValue("EGS_LOSS_LOG") or ""
       ScenEdit_SetKeyValue("EGS_LOSS_LOG", prev == "" and entry or (prev .. ";;" .. entry))
   end
   ```

*(If you omit this event in another scenario, `egs-report.lua` still works cleanly using CMO's native `side.losses`.)*

---

### Step 3: On-Demand Mid-Game Scoreboard (`Special Action`) *(Optional)*
Allow players (or playtesters) to check live progress at any time without ending the scenario:

```lua
ScenEdit_SetSpecialAction({
    ActionName   = "EGS_ViewScoreboard",
    text         = "EGS: View Campaign Scoreboard",
    ScriptText   = [[
        EGS_NO_AUTORUN = true
        local candidates = {
            "Development\\Global\\Falklands Systems\\EGS\\egs-report.lua",
            "Global\\Falklands Systems\\EGS\\egs-report.lua",
            "Falklands Systems\\EGS\\egs-report.lua"
        }
        for _, path in ipairs(candidates) do
            if ScenEdit_RunScript(path) then break end
        end
        EGS_NO_AUTORUN = false
        if EGS and EGS.OpenReport then
            EGS.OpenReport(false)
        end
    ]],
    isRepeatable = true,
    isContainer  = false
})
```

---

## 3. Documenting & Wiring Mission Objectives

1. List each mission objective's KVS key, title, and short description in [objectives-kvs.md](file:///home/petrij/CMO/dev/CMO-scendev/Falklands%20Systems/EGS/objectives-kvs.md), and mirror those entries into `EGS_CONFIG.Objectives` at the top of [egs-report.lua](file:///home/petrij/CMO/dev/CMO-scendev/Falklands%20Systems/EGS/egs-report.lua).
2. In your own CMO Objective Events, write the outcome to that key:
   ```lua
   ScenEdit_SetKeyValue("OBJ_EXAMPLE", "SUCCESS")
   -- Optional detail after a pipe:
   ScenEdit_SetKeyValue("OBJ_EXAMPLE", "PARTIAL | Short note shown under objective")
   ```
   Supported statuses: `SUCCESS` / `COMPLETED`, `FAILED`, `PARTIAL`, or empty (`NOT COMPLETED`).

---

## 4. Quick Visual Preview & Testing

- **In CMO Lua Console (Mock Victory / Defeat Preview):**
  ```lua
  EGS_NO_AUTORUN = true
  ScenEdit_RunScript("Development\\Global\\Falklands Systems\\EGS\\egs-report.lua")
  EGS_NO_AUTORUN = false
  EGS.PreviewMock()          -- Victory mock preview
  -- EGS.PreviewMock("DEFEAT") -- Defeat mock preview
  ```
- **In Any Desktop Browser:** Double-click [egs_ui.html](file:///home/petrij/CMO/dev/CMO-scendev/Falklands%20Systems/EGS/egs_ui.html) to inspect the layout immediately using its built-in mock dataset.

---

## 5. Porting to Any Other CMO Scenario

Copy `egs-report.lua` into your scenario and edit only the `EGS_CONFIG` table at the top:
- Change `CampaignTitle`, `TaskForceName`, `TheaterTagsLeft`, `TheaterTagsRight`, `PlayerSide`, `EnemySides`, and `VictoryScoreThreshold`.
- Set `ShowRoyalNavyBranding = false` for non-UK scenarios to swap the RN tri-color bar / Union Flag / anchor crest for a neutral naval star crest.
- Populate `Objectives` with your scenario's KVS keys.
