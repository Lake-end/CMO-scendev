# OT: Objective Tracker
## System Design Document (KISS Architecture v2)

**Subsystem:** Objective Tracker (OT)  
**Location:** `Falklands Systems/OT/`  
**Target Environment:** Command: Modern Operations (CMO) Build v1.06+ / DB3000 v519+  
**Design Philosophy:** **KISS** — Single self-contained script, zero background tickers, zero cross-subsystem coupling, 100% scenario-portable.

---

## 1. Overview & Core Principles

The **Objective Tracker (OT)** gives the player a clean, scannable in-game overview of their active, pending, completed, partial, and failed mission objectives across a large CMO scenario. Modeled directly on the [EGS KISS Architecture](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/EGS/design-document.md), OT contains **no hardcoded game-state evaluators**, **no hourly background loops**, and **no external disk-file companion**.

### Core Principles
1. **Single Self-Contained Script (`ot-tracker.lua`):** Runs only when opened (via Special Action or optional Time Trigger). **No init script and no recurring ticker are required.**
2. **Author-Defined Objectives in Editor (`ScenEdit_SetKeyValue`):** You define every mission, trigger, and evaluator manually in the CMO Scenario Editor, and have those events set simple Key-Value Store (KVS) states. OT's sole job is to read those KVS keys via `ScenEdit_GetKeyValue` and present them cleanly.
3. **Shared KVS Protocol with EGS:** Polls the exact same keys and format documented in [EGS/objectives-kvs.md](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/EGS/objectives-kvs.md), so one CMO Event update drives both mid-game tracking (OT) and the end-game scoreboard (EGS).
4. **Zero External Companion / Workshop Safe:** Standard CMO player mode sets `io = nil` inside the Lua sandbox, making disk-exported companion dashboards non-viable for Steam Workshop subscribers. OT uses CMO's built-in WebView2 UI exclusively, with `OT.HTML_TEMPLATE` embedded directly inside `ot-tracker.lua`.
5. **100% Scenario Portable:** Copy `ot-tracker.lua` into any scenario and edit only `OT_CONFIG` at the top. Zero coupling to CTFS, GCE, DWE, NSAP, or REE.

---

## 2. Portable Configuration (`OT_CONFIG`)

Everything scenario-specific resides in one configuration table at the top of `ot-tracker.lua`:

```lua
local OT_CONFIG = {
    SuperTitle            = "PERMANENT JOINT HEADQUARTERS // OPERATIONAL DIRECTIVES",
    CampaignTitle         = "OPERATION RECORPORATE — FALKLANDS 2027",
    TaskForceName         = "TASK FORCE 317",
    ShowRoyalNavyBranding = true,          -- Set false for generic/non-UK scenarios
    PlayerSide            = "UK",          -- Leave "" to auto-detect via ScenEdit_PlayerSide()
    DisplayMode           = "modeless",    -- "modeless" (ScenEdit_SpecialMessage) or "modal" (UI_CallAdvancedHTMLDialog)
    Objectives            = {
        -- Mirror entries from Falklands Systems/EGS/objectives-kvs.md here:
        -- { key = "OBJ_EXAMPLE_1", group = "Phase 1: Approach", title = "Example: Establish Sea Control", description = "Clear enemy naval threats in the approach corridor", hidden = false },
    }
}
```

---

## 3. Shared 1-Key-Per-Objective KVS Protocol

OT reads one KVS key per entry in `OT_CONFIG.Objectives` (documented in [EGS/objectives-kvs.md](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/EGS/objectives-kvs.md)). Optional explanatory notes may be appended after a pipe character (`|`).

```lua
ScenEdit_SetKeyValue("OBJ_EXAMPLE_1", "ACTIVE")
ScenEdit_SetKeyValue("OBJ_EXAMPLE_1", "PARTIAL | 2 of 3 coastal batteries neutralized")
ScenEdit_SetKeyValue("OBJ_EXAMPLE_1", "SUCCESS")
```

| KVS Value (Case-Insensitive) | OT Status | Rendered Badge | Color | Hidden Mode Behavior |
| :--- | :--- | :--- | :--- | :--- |
| `"ACTIVE"`, `"IN_PROGRESS"` | `active` | `ACTIVE` | Cyan (`#00d2ff`) | Revealed even if `hidden = true` |
| `"SUCCESS"`, `"COMPLETED"`, `"COMPLETE"`, `"WIN"`, `"TRUE"`, `"1"` | `completed` | `COMPLETED` | Emerald (`#00e676`) | Revealed |
| `"PARTIAL"` | `partial` | `PARTIAL` | Amber (`#ffb703`) | Revealed |
| `"FAILED"`, `"FAIL"`, `"LOST"`, `"FALSE"`, `"0"` | `failed` | `FAILED` | Crimson (`#ff3344`) | Revealed |
| `"HIDDEN"`, `"LOCKED"` | `hidden` | `DEV: HIDDEN` *(dev only)* | Muted (`#54657e`) | Hidden from player |
| `""` (empty / unset) when `hidden = true` | `hidden` | `DEV: HIDDEN` *(dev only)* | Muted (`#54657e`) | Hidden from player until KVS changes |
| `""` (empty / unset) when `hidden ~= true` | `pending` | `PENDING` | Slate (`#8899b0`) | Visible as pending |
| Any other text | `custom` | `<custom text>` | Cyan (`#00d2ff`) | Revealed |

**No Progress Bars (KISS):** Status badges plus optional short `| note` text convey all tactical information cleanly without bespoke progress-bar parsing or synthetic counters.

---

## 4. UI Presentation & Layout

### 4.1 Modeless Default + 1-Line Modal Switch
- **`DisplayMode = "modeless"` (Default):** Calls `ScenEdit_SpecialMessage(playerSide, htmlPayload)`. The window does **not** pause the clock, can be **dragged onto a second monitor**, and stays archived in CMO's Message Log.
  > **CMO Player Setting Note:** `ScenEdit_SpecialMessage` opens as a floating pop-up window when CMO's `Game Options -> Message Log -> Special Messages` is set to pop up in window; otherwise CMO writes it to the scrolling Message Log panel. Setting `DisplayMode = "modal"` switches in 1 line to `UI_CallAdvancedHTMLDialog`, which always forces a centered modal popup (while pausing the clock).

### 4.2 Visual Layout
Uses the Royal Navy dark tactical styling from `CTFS/ctfs_ui.html` and `EGS/egs_ui.html` (`#070a12` / `#0d1322` / `#121a2d`, `#00d2ff` cyan, `#d4af37` RN gold, `#00e676` green, `#ffb703` amber, `#ff3344` red, tri-color header accent, inline RN anchor crest + Union Flag SVGs):

```text
+======================================================================================+
| [=== RN TRI-COLOR BAR ===]   PJHQ NORTHWOOD // OPERATIONAL DIRECTIVES                |
|  [RN CREST]               OPERATIONAL OBJECTIVES                      [FLAG SVG]     |
|                 TASK FORCE 317  |  OPERATION RECORPORATE  |  26 DEC 2027 // 12:00Z   |
+--------------------------------------------------------------------------------------+
| [ALL 12] [ACTIVE 3] [COMPLETED 4] [PARTIAL 1] [FAILED 1] [PENDING 3]  [Expand][Coll] |
+======================================================================================+
|  v  PHASE 1: ATLANTIC STAGING & LOGISTICS                        [1 ACTIVE • 2/3]    |
|  +--------------------------------------------------------------------------------+  |
|  |  | Sail Task Force to Ascension          [ACTIVE]                             |  |
|  |    Navigate CSG south to Ascension anchorage                                   |  |
|  |    Note: ETA 18h out                                                           |  |
|  +--------------------------------------------------------------------------------+  |
|  |  | Establish Atlantic Tanker Tracks      [COMPLETED]                          |  |
|  +--------------------------------------------------------------------------------+  |
+======================================================================================+
```

- **Status Filter Toolbar:** Filter pills with live counts (`ALL`, `ACTIVE`, `COMPLETED`, `PARTIAL`, `FAILED`, `PENDING`, plus `HIDDEN` when `FALKL_DEV_MODE` is active and hidden objectives exist), paired with `Expand All` / `Collapse All`.
- **Collapsible Group Sections (`<details open>`):** Groups objectives by `obj.group` in configured order, displaying per-group active and completion tallies.
- **Hidden-Until-Active Objectives:** Items configured with `hidden = true` remain invisible to the player until a scenario event sets their KVS key to `ACTIVE` (or another revealed status), avoiding Phase 2–4 spoilers on Day 1.
- **100% Offline:** Zero external `<script>` or `<link>` references; works identically in `ScenEdit_SpecialMessage`, `UI_CallAdvancedHTMLDialog`, and desktop browser preview.

---

## 5. Debug & Mock Preview (`FALKL_DEV_MODE`)

| Setting | Behavior |
| :--- | :--- |
| `FALKL_DEV_MODE = "true"` *(Dev)* | • `ReadLocalFile("ot_ui.html")` permits loading `Development\Global\Falklands Systems\OT\ot_ui.html` for instant HTML/CSS edits.<br>• Hidden objectives (`hidden = true` / `"HIDDEN"`) remain visible in the UI with a `[DEV: HIDDEN]` badge.<br>• Each card displays its exact monospace KVS key (`OBJ_...`) and a `[DEV MODE]` header pill for live debugging. |
| `FALKL_DEV_MODE = "false"` *(Release / Workshop Test)* | • Strictly bypasses all `Development\...` paths and renders 100% from embedded `OT.HTML_TEMPLATE`.<br>• Hides all `hidden` objectives completely from cards and counters.<br>• Omits all KVS key debug badges so you see the exact Steam Workshop player view. |

- **`OT.PreviewMock(displayMode)`:** Renders a multi-group mock dataset showcasing every objective state (`ACTIVE`, `COMPLETED`, `PARTIAL`, `FAILED`, `PENDING`, and `HIDDEN` in dev mode) for instant visual testing from the CMO Lua Console.

---

## 6. File Layout & CMO Wiring

```text
Falklands Systems/
└── OT/
    ├── design-document.md   -- This KISS v2 specification
    ├── ot-tracker.lua       -- Single self-contained script (config + KVS reader + embedded HTML UI)
    ├── ot_ui.html           -- Standalone browser preview template (mirrored inside ot-tracker.lua)
    └── README.md            -- Setup, Special Action, and release packaging guide
```

- **Primary Trigger (Special Action):** Player clicks `OT: Operational Objectives` at any time (`OT.Open()`).
- **Optional Time Trigger:** Point a CMO Event (`Time` / `Regular Time`) to the exact same `ot-tracker.lua` script to display objectives automatically at scenario start or campaign milestones — zero code changes required.
- **Release Packaging:** Paste `ot-tracker.lua` inline into the Special Action (and optional Time Trigger) and set `FALKL_DEV_MODE = "false"`.
