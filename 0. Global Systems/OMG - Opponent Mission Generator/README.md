# OMG — Opponent Mission Generator (`v1`)

Portable, KISS-architecture Lua engine for automating one or more AI sides in **Command: Modern Operations (CMO)**.

## Files
- [omg-engine.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/OMG%20-%20Opponent%20Mission%20Generator/omg-engine.lua) (`v1`) — Single self-contained engine + `OMG_CONFIG` table (works inline in Steam Workshop scenarios with zero disk I/O).
- [design-document.md](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/OMG%20-%20Opponent%20Mission%20Generator/design-document.md) — Architecture specification, role selection rules, and engine guardrails.

## Minimal 2-Event CMO Editor Setup

1. **Event 1 — `E_OMG_Init`**
   - **Trigger:** `Scenario is Loaded` *(Repeatable = true)*
   - **Action:**
     - During local scenario editing:
       ```lua
       ScenEdit_RunScript("Development\\CMO-DEV\\0. Global Systems\\OMG - Opponent Mission Generator\\omg-engine.lua")
       ```
     - Before publishing / Steam Workshop release: paste the full contents of `omg-engine.lua` inline into the Event Action.
2. **Event 2 — `E_OMG_Tick`**
   - **Trigger:** `Regular Time` → **`15 Minutes`** *(Repeatable = true)*
   - **Action:**
     ```lua
     if OMG and OMG.Tick then OMG.Tick() end
     ```

## Wiring Your Scenario Missions

1. Draw your starting CAP, AEW, Tanker, MPA, and Naval Patrol boxes in the CMO Scenario Editor as normal.
2. Run `1. Generic Scripts/query-scen-units.lua` in the Lua Console to get your exact mission names, protected unit names, and any uncatalogued DBIDs.
3. Update `OMG_CONFIG.Sides[<SideName>]` inside `omg-engine.lua`:
   - `StandingMissions`: List your CAP/AEW/Tanker/Patrol mission names with `minUnits`, `targetUnits`, and `roles` so casualties are automatically refilled.
   - `RecyclableMissions`: List any scripted opening strike/sweep waves whose parked survivors should rejoin the idle pool once their wave finishes (strike missions with `0` targets are also recycled automatically when `AutoRecycleEmptyStrikes = true`).
   - `ProtectedUnits` / `ProtectedMissions`: Reserve hulls or scripted events OMG should never touch (e.g., damaged `F-615 Allal Ben Abdellah` in *Entre dos Tierras*).

## Lua Console Testing & Diagnostics

- `OMG.Status()` — Prints each side's idle pool breakdown by role and active `OMG_*` dynamic missions without modifying anything.
- `OMG.Tick()` — Immediately runs one 15-minute evaluation cycle across all enabled sides.
- `OMG.SetDevMode(true)` — Enables verbose tasking logs (`OMG_DEV_MODE`).
- `OMG.Cleanup()` — Deletes all dynamic `OMG_*` missions, `OMG_*_RP*` reference points, and resets OMG KVS cooldown state.
