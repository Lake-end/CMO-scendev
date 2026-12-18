# EGS: End Game Summary
## System Design Document (KISS Architecture v2)

**Subsystem:** End Game Summary (EGS)  
**Location:** `Falklands Systems/EGS/`  
**Target Environment:** Command: Modern Operations (CMO) Build v1.06+ / DB3000 v519+  
**Design Philosophy:** **KISS** — Single self-contained script, zero cross-subsystem coupling, 100% scenario-portable.

---

## 1. Overview & Core Principles

The **End Game Summary (EGS)** renders a modernized, *Sea Power*-inspired **Campaign Scoreboard** modal dialog when a CMO scenario concludes (or on demand mid-game). It is built to drop cleanly into **any** CMO scenario without requiring CTFS, GCE, DWE, NSAP, or REE.

### Core Principles
1. **Single-Script Execution:** Runs once on the Scenario End event (or on demand via Special Action). **No init script is required.** An optional 7-line `Unit is Destroyed` event (`EGS_LOSS_LOG`) can be wired if you want individual sunk ship names (`HMS Daring [SUNK]`, `ARA Salta`) and a cross-check/fallback alongside native `side.losses`.
2. **Two Data Sources Only:**
   - **Native CMO Lua API:** `VP_GetSide`, `.losses`, `.expenditures`, `:unitsBy("Ship"/"Submarine"/"Aircraft", nil, nil)`, `ScenEdit_GetUnit`, `ScenEdit_GetScore`, `VP_GetScenario`, and `ScenEdit_CurrentTime`.
   - **Scenario Key-Value Store (`ScenEdit_GetKeyValue`):** Reads one KVS key per user-defined mission objective (documented in [objectives-kvs.md](file:///home/petrij/CMO/dev/CMO-scendev/Falklands%20Systems/EGS/objectives-kvs.md)), plus the optional `EGS_LOSS_LOG` string if wired.
3. **Simple Victory / Defeat Outcome:** Compares `ScenEdit_GetScore(EGS_CONFIG.PlayerSide)` against a single configurable `VictoryScoreThreshold` (`>= threshold` → `VICTORY`, `< threshold` → `DEFEAT`).
4. **CTFS Coding & Visual Pattern:** Reuses [CTFS/core.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/CTFS/core.lua) HTML-in-Lua mechanics (embedded pure-Lua JSON, `EscapePercentsButKeep_s`, embedded `EGS.HTML_TEMPLATE`, `UI_CallAdvancedHTMLDialog` before `ScenEdit_EndScenario()`, `[X]` closure safety) and the Royal Navy dark tactical styling of [CTFS/ctfs_ui.html](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/CTFS/ctfs_ui.html) (`#070a12` / `#0d1322` / `#121a2d`, `#00d2ff` cyan, `#d4af37` gold, `#00e676` green, `#ff3344` red, `#ffb703` amber, tri-color header trim, RN crest + Union Flag inline SVGs, and `UNIT_SVGS` silhouettes).

---

## 2. Portable Configuration (`EGS_CONFIG`)

Everything scenario-specific lives in a single config table at the top of `egs-report.lua`, making portability between scenarios a copy-and-edit of one block:

```lua
local EGS_CONFIG = {
    CampaignTitle         = "OPERATION RECORPORATE — FALKLANDS 2027",
    TaskForceName         = "TASK FORCE 317",
    TheaterTagsLeft       = { "ASCENSION ISLAND", "SOUTH ATLANTIC", "SAN CARLOS", "FALKLAND SOUND" },
    TheaterTagsRight      = { "MOUNT PLEASANT", "PORT STANLEY", "GOOSE GREEN", "TEAL INLET" },
    PlayerSide            = "UK",
    EnemySides            = { "Argentina" },
    VictoryScoreThreshold = 500,   -- score >= threshold => VICTORY; else DEFEAT
    ShowEndScenarioButton = true,  -- true on Scenario End event; false on Special Action preview
    Objectives = {
        -- Mirrored from Falklands Systems/EGS/objectives-kvs.md
        -- { key = "OBJ_EXAMPLE", title = "Example Objective", description = "Short summary" },
    }
}
```

---

## 3. Data Collection (Native CMO API + Simple KVS Objectives)

### 3.1 Native CMO API Queries (Executed Live at Debrief Time)

| Report Section | CMO Lua API Source | Extracted Fields & Logic |
| :--- | :--- | :--- |
| **Outcome & Score** | `ScenEdit_GetScore(PlayerSide)` | Compare against `VictoryScoreThreshold` (`VICTORY` vs `DEFEAT`); display raw side score alongside threshold. |
| **Campaign Dates** | `VP_GetScenario().StartTime` & `ScenEdit_CurrentTime()` | Format start and current/end Zulu timestamps (e.g., `DEC 2027 – JAN 2028`) plus elapsed days/hours. |
| **Enemy Headline Counters** | `VP_GetSide({ side = enemy }).losses` | Sum `entry.number` across `EnemySides` into **Ships Sunk**, **Submarines Sunk**, **Aircraft Shot Down**, and **Facilities Destroyed** (with defensive string/enum `type` normalization per [cmo-engine-mechanics-reference.md](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/Reference%20files/cmo-engine-mechanics-reference.md) §28). |
| **Combat Losses Breakdown** | `VP_GetSide({ side = s }).losses` | Aggregate losses by DB3000 class (`{ name, type, dbid, number }`) for Enemy Sides vs. Player Side. |
| **Ordnance Expended** | `VP_GetSide({ side = PlayerSide }).expenditures` | List every expended weapon, munition, decoy, and sonobuoy (`{ name, type, dbid, number }`), sorted descending by quantity. |
| **Task Force Ships & Subs** | `playerSide:unitsBy("Ship", nil, nil)` & `("Submarine", nil, nil)` | Fetch `ScenEdit_GetUnit({ guid = u.guid })` for each live hull: display name, `classname`, proficiency, live damage (`INTACT` or `DAMAGED XX%`), and matched `UNIT_SVGS` silhouette. |
| **Attached Air Squadrons** | `playerSide:unitsBy("Aircraft", nil, nil)` | Group surviving aircraft by `classname` / host base (e.g., `F-35B Lightning II x12`, `Merlin HM.2 x4`) with matched `UNIT_SVGS` aircraft/helo/UAV silhouette. |

> **Sandbox & Safety Rules:** Always pass 3 arguments to `sideObj:unitsBy(type, nil, nil)` (never fall back to `sideObj.units` on `{}`), guard all `side.losses` / `side.expenditures` / `ScenEdit_GetUnit` calls with `pcall`, and avoid `rawget`/`rawset`/`rawequal`.

### 3.2 Simple 1-Key-Per-Objective KVS Protocol

When defining missions/objectives in CMO Events, the scenario author writes a single Key-Value entry per objective using `ScenEdit_SetKeyValue` and documents that key in [objectives-kvs.md](file:///home/petrij/CMO/dev/CMO-scendev/Falklands%20Systems/EGS/objectives-kvs.md):

```lua
-- Example CMO Event Action on objective completion or failure:
ScenEdit_SetKeyValue("OBJ_STANLEY", "SUCCESS")
-- Optional short note appended after a pipe character:
ScenEdit_SetKeyValue("OBJ_ASCENSION_RESTOW", "PARTIAL | Hasty 48h reorganization used")
```

EGS parses each key listed in `EGS_CONFIG.Objectives` at report time:

| KVS Value (Case-Insensitive) | Rendered Status Badge | Badge Color |
| :--- | :--- | :--- |
| `"SUCCESS"`, `"COMPLETED"`, `"COMPLETE"`, `"WIN"`, `"TRUE"`, `"1"` | `COMPLETED` | Emerald (`#00e676`) |
| `"FAILED"`, `"FAIL"`, `"LOST"`, `"FALSE"`, `"0"` | `FAILED` | Crimson (`#ff3344`) |
| `"PARTIAL"` | `PARTIAL` | Amber (`#ffb703`) |
| `""` (empty / unset) | `NOT COMPLETED` | Muted Slate (`#8899b0`) |
| Any other text (or text after `\|`) | Custom badge / Note text | Cyan (`#00d2ff`) |

### 3.3 Optional Named Loss Log (`EGS_LOSS_LOG`)

Because CMO's native `side.losses` aggregates by DB3000 class (`1x Type 45 Daring`) rather than individual hull names, you can optionally wire a single repeatable `Unit is Destroyed` event (`EVT_EGS_Loss_Logger`, filtered to sides `UK` and `Argentina`) running this 7-line inline Lua action for units with meaningful individual names (**Ships and Submarines**, ~1 KB across a full campaign):

```lua
local u = ScenEdit_UnitX()
if u and (u.type == "Ship" or u.type == "Submarine") then
    local function clean(s) return tostring(s or ""):gsub("[|;\r\n]", " ") end
    local entry = table.concat({ clean(u.side), clean(u.type), clean(u.name), clean(u.classname) }, "|")
    local prev = ScenEdit_GetKeyValue("EGS_LOSS_LOG") or ""
    ScenEdit_SetKeyValue("EGS_LOSS_LOG", prev == "" and entry or (prev .. ";;" .. entry))
end
```

- **Storage Format:** Appends `side|type|name|classname` records separated by `;;` into a single-line KVS string (immune to XML `\r\n` save/load normalization, sanitizes delimiters, and logs only Ships & Submarines so high-volume aircraft, buildings, and weapon clutter never bloat the key). Native `side.losses` supplies Aircraft and Facility totals.
- **How `egs-report.lua` Consumes It:**
  - **Ships & Submarines:** Rendered individually by hull name (`HMS Daring [SUNK]` in Task Force Units; named enemy kills such as `ARA Salta` in Combat Losses Breakdown).
  - **Aircraft & Facilities (including Ground Forces):** Sourced from native `side.losses` grouped by `classname` (`14x F-16AM`, `3x SPYDER-SR`); `egs-report.lua` also gracefully parses any `Aircraft`/`Facility` rows if an author chooses to log them in `EGS_LOSS_LOG`.
  - **Graceful Fallback:** If `EGS_LOSS_LOG` is empty/unwired, `egs-report.lua` falls back seamlessly to native `side.losses` class totals; conversely, if `side.losses` returns empty on a given CMO build, `EGS_LOSS_LOG` acts as a backup naval ledger.

---

## 4. Modernized *Sea Power* Scoreboard UI (Collapsible Layout)

The layout directly adapts the *Sea Power* Scoreboard structure into CTFS's dark Royal Navy tactical aesthetic, using native HTML `<details>` / `<summary>` collapsible sections so the dialog fits cleanly in CMO's `569×405` default window and opens cleanly when maximized.

```text
+======================================================================================+
| [=== RN TRI-COLOR BAR ===]     MINISTRY OF DEFENCE // CAMPAIGN DEBRIEF               |
|  [RN CREST]               CAMPAIGN SCOREBOARD  —  VICTORY / DEFEAT        [FLAG SVG] |
|                 TASK FORCE 317  |  OPERATION RECORPORATE  |  SCORE: 640 / 500        |
|                              DEC 2027 - JAN 2028 (22d 14h)                           |
+--------------------------------------------------------------------------------------+
|  ASCENSION ISLAND   | [SHIP SVG] | [SUB SVG] | [AIR SVG] | [FAC SVG] | MOUNT PLEASANT|
|  SOUTH ATLANTIC     | SHIPS SUNK | SUBS SUNK | AIR DOWN  | FAC DESTR | PORT STANLEY  |
|  SAN CARLOS         |     12     |     2     |    48     |    19     | GOOSE GREEN   |
+======================================================================================+
|  v  MISSION OBJECTIVES (4 / 6 Completed)                        [Details: Open]      |
|  +--------------------------------------------------------------------------------+  |
|  | [COMPLETED] Liberate Stanley               | Stanley garrison secured          |  |
|  | [FAILED]    Preserve Escort Group          | Lost 2 frigates during approaches |  |
|  +--------------------------------------------------------------------------------+  |
|                                                                                      |
|  v  TASK FORCE UNITS                                            [Details: Open]      |
|  +--------------------------------------+-----------------------------------------+  |
|  | SURFACE / SUBSURFACE UNITS (N)       | ATTACHED AIR UNITS & SQUADRONS (N)      |  |
|  | [SVG] HMS Queen Elizabeth   [INTACT] | [SVG] F-35B Lightning II x10  [QE]      |  |
|  | [SVG] HMS St Albans    [DAMAGED 18%] | [SVG] Merlin HM.2 x4          [QE/T23]  |  |
|  | [SVG] HMS Daring              [SUNK] | *(Sunk ships shown if EGS_LOSS_LOG set)*|  |
|  +--------------------------------------+-----------------------------------------+  |
|                                                                                      |
|  >  ORDNANCE & MUNITIONS EXPENDED (248 Total Items)             [Collapsed]          |
|  >  COMBAT LOSSES BREAKDOWN (Enemy vs. Friendly)                [Collapsed]          |
+--------------------------------------------------------------------------------------+
|                         [ Close & End Scenario ]  [ Return to Map ]                  |
+======================================================================================+
```

### Collapsible Sections Specification
1. **Mission Objectives** (`open` by default): Lists every objective configured in `EGS_CONFIG.Objectives` with its title, short description, optional `| note`, and color-coded status pill.
2. **Task Force Units** (`open` by default): Two-column *Sea Power*-style grid using inline `UNIT_SVGS` silhouettes:
   - **Left Column — Surface / Subsurface Units (`N`):** Ship/submarine name, `classname`, crew proficiency (if exposed), and hull condition badge (`INTACT`, `DAMAGED XX%`, or `SUNK` when `EGS_LOSS_LOG` is present).
   - **Right Column — Attached Air Units (`N`):** Grouped by aircraft type/host with unit count (`xN`) and airframe silhouette.
3. **Ordnance & Munitions Expended** (collapsed by default): Sorted table/bars from `playerSide.expenditures` showing exact weapon/countermeasure/sonobuoy counts.
4. **Combat Losses Breakdown** (collapsed by default): Two-column comparison of Enemy Losses vs. Friendly Losses. Named ships/submarines (`ARA Salta`, `HMS Daring`) are listed individually when `EGS_LOSS_LOG` is wired, while aircraft, ground forces, and facilities are grouped by DB3000 class (falling back cleanly to native `side.losses`).

### WebView2 & Safe Termination Rules
- **100% Offline-Proof:** Zero external CDN `<script>` or `<link>` references; all CSS, SVGs, and `<details>` toggles run natively inside WebView2 (~40–80 KB payload, well below the 2 MB `NavigateToString` limit).
- **Safe `string.format` Escaping:** Process `EGS.HTML_TEMPLATE` through `EscapePercentsButKeep_s` (from `CTFS/core.lua`) before injecting the JSON payload.
- **Modal Before Termination:** Always call `UI_CallAdvancedHTMLDialog` **before** `ScenEdit_EndScenario()`. Only invoke `ScenEdit_EndScenario()` when `ShowEndScenarioButton == true` **and** the player confirms `"Close & End Scenario"` (handling titlebar `[X]` closure safely via `return_table["pressed"]` so accidental `[X]` or `"Return to Map"` leaves the map inspectable).

---

## 5. File Layout, CMO Wiring & Implementation Plan

### 5.1 Directory Structure

```text
Falklands Systems/
└── EGS/
    ├── design-document.md   -- This KISS specification
    ├── objectives-kvs.md    -- User-maintained manifest of Objective KVS keys & descriptions
    ├── egs-report.lua       -- Single self-contained script (config + collector + HTML UI + mock preview)
    └── egs_ui.html          -- Optional standalone browser preview template (mirrored into egs-report.lua)
```

### 5.2 CMO Event Engine Wiring
- **Scenario End Event:** Triggered by your campaign end condition (`Time` / `Score` / `Area` / script call). Action runs `egs-report.lua` (`ScenEdit_RunScript("Development\\Global\\Falklands Systems\\EGS\\egs-report.lua")` during dev, or pasted inline for release) with `EGS.OpenReport(true)`.
- **Optional Loss Logger (`EVT_EGS_Loss_Logger`):** Single repeatable Event using `Unit is Destroyed` triggers for Side `UK` and Side `Argentina` (Target Type: `Ship` / `Submarine`, or unfiltered with Lua filtering), executing the 7-line `EGS_LOSS_LOG` inline Lua snippet in §3.3.
- **Optional Special Action (`"EGS: View Scoreboard"`):** Calls `EGS.OpenReport(false)` so the player (or author) can inspect live progress mid-scenario without triggering `ScenEdit_EndScenario()`.
- **Developer Mode (`FALKL_DEV_MODE == "true"`):** Exposes `EGS.PreviewMock()` to render the dialog immediately using sample Falklands data for fast UI verification.

### 5.3 Implementation Plan (2 Steps)
1. **Step 1 — API Probe & Core Script (`egs-report.lua` + `egs_ui.html`):** Run a quick CMO Lua Console check on `side.losses` / `side.expenditures` / `unit.damage`, then implement `egs-report.lua` with embedded HTML/SVG scoreboard UI, `EGS_LOSS_LOG` parser + `side.losses` fallback, and `EGS.PreviewMock()`.
2. **Step 2 — Objectives Sync & Event Wiring:** Populate `EGS_CONFIG.Objectives` from the user's [objectives-kvs.md](file:///home/petrij/CMO/dev/CMO-scendev/Falklands%20Systems/EGS/objectives-kvs.md), verify in CMO via `EGS.PreviewMock()`, `EVT_EGS_Loss_Logger`, and live Scenario End test, and document wiring in [cmo-event-wiring-guide.md](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/Reference%20files/cmo-event-wiring-guide.md).
