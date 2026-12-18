# MAD — Manager: Air Defence (`v1`)

Portable, KISS-architecture Lua engine for managing AI Ground-Based Air Defence (GBAD) networks in **Command: Modern Operations (CMO)** with realistic EMCON discipline, SAM ambushes, clutter-hidden pop-up SHORAD/MRAD sites, and C2/logistics-gated sustainment.

## Files
- [mad-engine.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/MAD%20-%20MANAGER%20Air%20Defence/mad-engine.lua) (`v1`) — Single self-contained engine + `MAD_CONFIG` table (works inline in Steam Workshop scenarios with zero disk I/O).
- [design-document.md](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/MAD%20-%20MANAGER%20Air%20Defence/design-document.md) (`v2`) — Architecture specification, 3-state ambush lifecycle, two-node C2/logistics model, and CMO engine guardrails.

## Minimal 2-Event CMO Editor Setup

1. **Event 1 — `E_MAD_Init`**
   - **Trigger:** `Scenario is Loaded` *(Repeatable = true)*
   - **Action:**
     - During local scenario editing:
       ```lua
       ScenEdit_RunScript("Development\\CMO-DEV\\0. Global Systems\\MAD - MANAGER Air Defence\\mad-engine.lua")
       ```
     - Before publishing / Steam Workshop release: paste the full contents of `mad-engine.lua` inline into the Event Action.
2. **Event 2 — `E_MAD_Tick`**
   - **Trigger:** `Regular Time` → **`30 Seconds`** *(Repeatable = true)*
   - **Action:**
     ```lua
     if MAD and MAD.Tick then MAD.Tick() end
     ```

## Wiring Your Scenario IADS (`MAD_CONFIG`)

1. Enable your AI side (`Enabled = true`) inside `MAD_CONFIG.Sides[<SideName>]`.
2. Add your **2 infrastructure target types**:
   - `CommandCenters`: HQ/Sector C2 sites (`name`, optional `sector`). Losing all C2 in a sector drops its EW radars into uncoordinated `AUTONOMOUS_BLINK` and shrinks ambush SAM range to local self-defense.
   - `LogisticsHubs`: Supply depots (`name`). At least 1 alive hub (`< 50%` damage) is required for replacements and rearming.
3. Populate `Sectors` (`ewRadars`), `AmbushSites` (dark SAM batteries), `ReservePools`, and any clutter-hidden `HiddenSites` (coordinates + DB3K Facility `dbid` — omit these from the map so AESA SAR cannot pre-spot them).
4. **No `dbid` or backup coordinates needed for map-placed units:** `MAD.Init()` automatically caches their `dbid` and `(lat, lon)` at scenario start and places 5-hour attrition replacements on a `2–5 NM` dry-land offset.

## Lua Console Testing & Diagnostics

- `MAD.Status()` — Prints C2/Logistics health, active/standby EW radars per sector, Ambush SAM states, unspawned hidden sites, and pending 5h replacement / 2h rearming queues.
- `MAD.Tick()` — Immediately evaluates one cycle.
- `MAD.TriggerHiddenSite(sideName, siteId)` — Optional direct call from a native `Unit Enters Area` trigger.
- `MAD.SetDevMode(true)` — Enables verbose state-transition logs (`MAD_DEV_MODE`).
- `MAD.Reset()` — Clears saved `MAD_STATE_*` KVS state and re-initializes from `MAD_CONFIG`.
