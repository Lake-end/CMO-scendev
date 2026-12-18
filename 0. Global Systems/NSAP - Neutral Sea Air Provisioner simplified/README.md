# NSAP — Simplified Static-Theater Edition (`v1`)

Lightweight, self-contained Neutral civilian air/sea + Nature biologic generator for static theater CMO scenarios (no player-fleet scanning, no Trojans).

## Active Files
- [nsap-engine.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/NSAP%20-%20Neutral%20Sea%20Air%20Provisioner%20simplified/nsap-engine.lua) (`v1`) — Single self-contained script (`NSAP_CONFIG` + engine). Auto-initializes when loaded.
- [design-document.md](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/NSAP%20-%20Neutral%20Sea%20Air%20Provisioner%20simplified/design-document.md) — Simplified zone-driven lifecycle rules.

*(Note: `nsap-init-script.lua` from the full Convoy28 copy is **not needed** in this simplified edition.)*

## Scenario Editor Setup
1. **Create 2 Standard Zones:**
   - **`NSAP`** on side **`Neutral`** covering your generous theater boundary (ships & aircraft despawn once they enter and later exit it).
   - **`NSAP BIO`** on side **`Nature`** covering open-sea areas for marine biologics (rotated every 1 hour).
2. *(Optional)* Draw **No-Navigation Zones** for side **`Neutral`** over restricted combat boxes—CMO automatically routes civil traffic around them.
3. Add **Neutral Airfields** (for example via [spawn-civil-airfields-edt.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/spawn-civil-airfields-edt.lua)) and edit `NSAP_CONFIG.Ports` in `nsap-engine.lua` if adapting to another map.
4. Wire **2 Events**:
   - **`Scenario is Loaded`** (Repeatable): Paste/load `nsap-engine.lua`.
   - **`Regular Time: 15 Minutes`** (Repeatable): `if NSAP and NSAP.Run then NSAP.Run() end`.

## Console Commands
- `NSAP.Status()` — Prints active Air/Ship/Bio counts, discovered airfields, ports, and zone status.
- `NSAP.Run()` — Runs one immediate spawn/cull tick.
- `NSAP.RefreshZonesAndAirfields()` — Re-reads `"NSAP"`, `"NSAP BIO"`, and Neutral airfields after editing RPs/bases.
- `NSAP.SetDevMode(true)` — Enables verbose spawn/despawn logs (`NSAP_DEV_MODE`).
- `NSAP.Cleanup()` — Deletes all NSAP-tracked units and resets KVS state.
