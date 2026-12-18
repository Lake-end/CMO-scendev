# Objective Tracker (OT) — Setup & User Guide

A lightweight, **single-script**, scenario-portable **Operational Objectives HUD** for **Command: Modern Operations (CMO)**. Designed using a strict **KISS** architecture with zero background tickers and zero coupling to other Falklands subsystems (`CTFS`, `GCE`, `DWE`, `NSAP`, or `REE`).

---

## 1. Folder Structure

```text
Falklands Systems/
└── OT/
    ├── design-document.md   -- KISS v2 architectural specification
    ├── ot-tracker.lua       -- Single self-contained script (config + KVS reader + embedded HTML UI)
    ├── ot_ui.html           -- Standalone browser preview template (mirrored inside ot-tracker.lua)
    └── README.md            -- Setup & usage guide (this file)
```

---

## 2. CMO Scenario Setup

### Step 1: On-Demand Player Special Action (Primary Trigger)
Register a repeatable Special Action in the CMO Event Manager / Lua Console so the player can inspect active, pending, completed, and failed objectives at any time:

- **During Active Development (`FALKL_DEV_MODE = "true"`):**
  ```lua
  ScenEdit_SetSpecialAction({
      ActionName   = "OT_ViewObjectives",
      text         = "OT: View Operational Objectives",
      ScriptText   = [[
          OT_NO_AUTORUN = true
          if ScenEdit_GetKeyValue("FALKL_DEV_MODE") ~= "false" then
              local candidates = {
                  "Development\\Global\\Falklands Systems\\OT\\ot-tracker.lua",
                  "Global\\Falklands Systems\\OT\\ot-tracker.lua",
                  "Falklands Systems\\OT\\ot-tracker.lua"
              }
              for _, path in ipairs(candidates) do
                  if ScenEdit_RunScript(path) then break end
              end
          end
          OT_NO_AUTORUN = false
          if OT and OT.Open then
              OT.Open()
          end
      ]],
      isRepeatable = true,
      isContainer  = false
  })
  ```
- **For Final Steam Workshop Release Packaging:** Replace the Special Action `ScriptText` with the **entire contents of [ot-tracker.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/OT/ot-tracker.lua) pasted inline**, and set `FALKL_DEV_MODE` to `"false"`. Zero external files are required on the subscriber's PC.

### Step 2: Optional Time Trigger (Scenario Start / Milestone Popups) *(No Code Changes Required)*
To automatically open the Objective Tracker at scenario start (e.g., 5 minutes in) or after a campaign milestone, create a CMO Event with a `Time` or `Regular Time` trigger pointing to `ot-tracker.lua` (dev: `ScenEdit_RunScript(...)`; release: inline paste). Because `OT_NO_AUTORUN` is unset by default, running the script automatically calls `OT.Open()`.

---

## 3. Display Mode (`modeless` vs. `modal`)

Configured in `OT_CONFIG.DisplayMode` at the top of [ot-tracker.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/OT/ot-tracker.lua):

- **`DisplayMode = "modeless"` *(Default)*:** Uses `ScenEdit_SpecialMessage(playerSide, htmlPayload)`. The simulation clock keeps running, the window can be **dragged onto a second monitor**, and the snapshot stays saved in CMO's Message Log.
  > **Note on CMO Popups:** `ScenEdit_SpecialMessage` pops up as a separate floating window when CMO's `Game Options -> Message Log -> Special Messages` is configured to display in a window; otherwise CMO writes it into the Message Log panel.
- **`DisplayMode = "modal"`:** Uses `UI_CallAdvancedHTMLDialog`. Always forces a centered blocking dialog (pausing the clock until the player clicks `Close`). Switchable in one line anytime.

---

## 4. Shared KVS Objectives Workflow (`EGS/objectives-kvs.md`)

OT polls the **exact same Key-Value Store keys** as End Game Summary (`EGS`) so you never maintain two objective lists:

1. Document each objective's KVS key, group, title, and short description in [EGS/objectives-kvs.md](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/EGS/objectives-kvs.md), and mirror those entries into `OT_CONFIG.Objectives` at the top of `ot-tracker.lua`.
2. In your own CMO Scenario Editor events, update the key with one line of Lua:
   ```lua
   ScenEdit_SetKeyValue("OBJ_EXAMPLE", "ACTIVE")
   ScenEdit_SetKeyValue("OBJ_EXAMPLE", "PARTIAL | Short note shown under objective")
   ScenEdit_SetKeyValue("OBJ_EXAMPLE", "SUCCESS")
   ```
   **Supported Statuses:**
   - `ACTIVE` / `IN_PROGRESS` → Cyan **ACTIVE** badge *(also reveals `hidden = true` objectives)*
   - `SUCCESS` / `COMPLETED` / `TRUE` / `1` → Green **COMPLETED** badge
   - `PARTIAL` → Amber **PARTIAL** badge
   - `FAILED` / `FAIL` / `FALSE` / `0` → Red **FAILED** badge
   - `HIDDEN` / `LOCKED` *(or empty when `hidden = true`)* → Hidden from player until activated *(revealed with `[DEV: HIDDEN]` when `FALKL_DEV_MODE = "true"`)*
   - *(unset / empty when `hidden ~= true`)* → Slate **PENDING** badge

---

## 5. Quick Preview & Steam Workshop Testing

- **In CMO Lua Console (Mock Preview showing every state):**
  ```lua
  OT_NO_AUTORUN = true
  ScenEdit_RunScript("Development\\Global\\Falklands Systems\\OT\\ot-tracker.lua")
  OT_NO_AUTORUN = false
  OT.PreviewMock()           -- Modeless preview (uses DisplayMode)
  -- OT.PreviewMock("modal") -- Force centered modal preview
  ```
- **In Any Desktop Browser:** Double-click [ot_ui.html](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/OT/ot_ui.html) to inspect styling, filter pills, and collapsible groups immediately with its built-in mock dataset.
- **Simulate Steam Workshop End-User Mode:**
  ```lua
  ScenEdit_SetKeyValue("FALKL_DEV_MODE", "false")
  ```
  When `"false"`, `ot-tracker.lua` strictly ignores all `Development\` paths, forces embedded `OT.HTML_TEMPLATE`, hides `hidden` objectives, and strips `[DEV]` KVS key tags.

---

## 6. Porting to Any Other CMO Scenario

Copy `ot-tracker.lua` into your scenario and edit only the `OT_CONFIG` table at the top:
- Update `SuperTitle`, `CampaignTitle`, `TaskForceName`, `PlayerSide`, and `DisplayMode`.
- Set `ShowRoyalNavyBranding = false` for non-UK scenarios to swap the Royal Navy header bar/crest/flag for a neutral cyan naval crest.
- Populate `Objectives` with your scenario's KVS keys.
