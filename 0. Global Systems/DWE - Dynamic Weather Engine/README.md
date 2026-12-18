# Dynamic Weather Engine (`DWE` — KISS Portable Edition `v1`)

Lightweight, single-file, scenario-agnostic weather system ported from the Falklands `weather-engine2.lua` (`v14`) with verified CMO Lua API behavior, zero external dependencies, and Steam Workshop portability.

## Features
- **Works Out of the Box (`Global` Only) or Multi-Zone:** `DWE_CONFIG.Global` drives CMO's global weather (`ScenEdit_SetWeather`) everywhere outside any Custom Environment Zones (unless `EngineSyncZone` pins global weather to a specific zone). Regional `Zones` support `1..N` user-defined areas via native CMO **Custom Environment Zones** (which override CMO's weather inside their polygon) and/or lat/lon boxes.
- **Storm Fronts:** Configurable `%` storm probability, tick duration, and gale/storm weather bounds.
- **Tactical Flight Deck Limits:** Temporarily holds embarked manned aircraft above Sea State 5 (`SS >= 6`) and shipborne UAVs above Sea State 7 (`SS >= 8`), then clears DWE holds when seas calm (never affects airborne aircraft).
- **METOC Dispatch:** Sends a clean HTML weather bulletin via `ScenEdit_SpecialMessage` (or optional modal dialog / Special Action).
- **Save/Load Safe:** Stores all weather state and flight deck holds in CMO's Key-Value Store (`DWE_STATE`, `DWE_HELD_AC`) without `load()`.

---

## CMO Editor Setup (2 Events + Optional Special Action)

### 1. Initialize Event (`Scenario is Loaded`, Repeatable)
- Paste the entire contents of `dwe-engine.lua` into the Lua Script Action (required for Steam Workshop portability).
- On a fresh start, `DWE.Init()` seeds baseline weather cleanly. On loading a saved game, it reloads functions and zone caches without advancing the weather tick or popping messages.

### 2. Weather Tick Event (`Regular Time: 6 Hours` or `12 Hours`, Repeatable)
Set `DWE_CONFIG.TickIntervalHours` in `dwe-engine.lua` to match this trigger interval, then use:
```lua
if DWE and DWE.Run then DWE.Run() end
```

### 3. Optional Special Action (`METOC Weather Forecast`)
Allow the player to inspect the current weather bulletin on demand:
```lua
if DWE and DWE.ShowBulletin then DWE.ShowBulletin() end
```

---

## Console Commands
- `DWE.Status()` — Prints current tick and temperature/rain/cloud/sea-state for every zone.
- `DWE.Run()` — Manually advances one weather cycle.
- `DWE.ShowBulletin()` — Opens the modal HTML METOC report on demand.
- `DWE.SetDevMode(true)` — Enables verbose DWE console logging via `DWE_DEV_MODE` (if `DWE_DEV_MODE` isn't explicitly set, DWE also honors `DEV_MODE` or `NSAP_DEV_MODE` so one scenario debug toggle enables weather change logs).
- `DWE.RefreshZones()` — Re-scans CMO Editor zones.
- `DWE.Reset()` — Clears KVS weather state and flight deck holds (run once before final `.scen` publish save if you tested in Edit mode).
