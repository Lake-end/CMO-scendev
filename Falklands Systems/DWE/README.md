# Dynamic Weather Engine (DWE) Manual

## 1. Overview & Architecture

The **Dynamic Weather Engine (DWE)** is a lightweight, scenario-agnostic simulation system for **Command: Modern Operations (CMO)**.

### Key Capabilities:
1. **Single-Script Architecture:** Everything lives inside [weather-engine2.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/DWE/weather-engine2.lua) (or `weather-engine.lua`). No multiple companion scripts or complicated event networks.
2. **Zero-Setup Initialization:** Automatically detects its first execution cycle, seeds initial persistent variables, and continues without needing a separate initialization event.
3. **Fully Dynamic Multi-Zone Weather:**
   - Define **0 to N arbitrary zones**.
   - Customize zone names, IDs, descriptions, and weather boundaries.
   - Boundaries can be defined by **Scenario Zone Names** (e.g. `cmoZone = "Falklands TEZ"`) or **Lat/Lon bounding boxes**. No reference points required!
   - Global fallback weather for any region outside defined zones.
4. **CMO Engine Synchronization:**
   - Automatically synchronizes CMO's native `ScenEdit_SetWeather()` to match either a designated focal zone (e.g. `"falklands"`) or the real-time position of the player's flagship (e.g. `"HMS Queen Elizabeth"`).
5. **State-Preserving Flight Deck Limitations:**
   - Grounds shipborne aircraft when local sea state exceeds operational limits (Sea State &ge; 6 for manned aircraft, &ge; 8 for UAVs).
   - Unlike legacy scripts that permanently broke re-arming schedules by setting 1440 min delays, DWE tracks held aircraft via `DWE_HELD_AC_<GUID>` and **instantly restores ready status to 0 minutes** the moment seas calm.
6. **METOC Tactical Dispatch:**
   - Outputs a clean, styled HTML operational weather report displaying the status of all operational corridors and standing fleet orders.

---

## 2. In-Game CMO Setup (Single Event)

To run DWE in any scenario, create **only one event** in the CMO Event Manager:

### Event: `DWE_Master_Ticker`
- **Trigger:** `Regular Time`
  - Interval: `06:00:00` (every 6 hours) or `12:00:00` (every 12 hours).
- **Condition:** None (leave blank).
- **Action:** `Lua Script`
  - Development / Testing:
    ```lua
    ScenEdit_RunScript("Development\\Global\\Falklands Systems\\DWE\\weather-engine2.lua")
    ```
  - Final Release:
    Paste the entire contents of [weather-engine2.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/DWE/weather-engine2.lua) directly inline into the Event Action.

---

## 3. Configuration Guide ("Big Lines")

The top of [weather-engine.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/DWE/weather-engine.lua) contains the `DWE_CONFIG` table:

### Master Engine Settings
```lua
PlayerSide = "UK",                    -- Player side receiving bulletins & deck limits (auto-detects)
ZoneSide = "GCE_logic",               -- Side where weather zones are defined (hidden from player)
TickIntervalHours = 6,                -- Matches your CMO Regular Time trigger interval
EngineSyncZone = "falklands",         -- Zone ID that drives ScenEdit_SetWeather()
                                      -- (Set to nil or "" to let weather follow FlagshipUnit)
FlagshipUnit = "HMS Queen Elizabeth", -- Flagship to track if EngineSyncZone is dynamic
EnforceFlightDeckLimits = true,       -- Restrict flight ops during high sea states
MannedFlightSeaStateMax = 5,          -- SS >= 6 grounds manned helos / jets
UAVFlightSeaStateMax = 7,             -- SS >= 8 grounds UAVs
ShowModalDialog = true,               -- Display guaranteed modal pop-up window
SendSpecialMessage = false,           -- Set true if you also want report mirrored to message log
```

### Adding, Modifying, or Removing Zones
The `Zones` table accepts any number of zones. You can have 0 zones (pure global), 1 zone, 4 zones, or 10 zones:

```lua
Zones = {
    {
        id = "zone_name_id",
        name = "Display Name",
        description = "Brief operational description",
        -- Option A: Scenario Zone Name (Direct CMO Zone wrapper - no RPs needed!)
        cmoZone = "Falklands TEZ",
        -- Option B: Lat/Lon Bounding Box (Fast fallback for broad ocean corridors)
        latMin = -58.0, latMax = -48.0, lonMin = -65.0, lonMax = -54.0,
        -- Weather Parameters
        temp = { min = 18, max = 26 },
        clouds = { min = 0.2, max = 0.6 },
        rain = { min = 0, max = 10 },
        seaState = { min = 2, max = 5 },
        driftChance = 40,
        -- Optional Storm Mechanics:
        stormChance = 20,              -- % chance of storm front developing
        stormDurationTicks = { 2, 4 }, -- Duration in ticks
        stormWeather = {
            temp = { min = 15, max = 18 },
            clouds = { min = 0.9, max = 1.0 },
            rain = { min = 30, max = 70 },
            seaState = { min = 7, max = 9 }
        }
    }
}
```

---

## 4. Key-Value Store Reference

All persistent variables used by DWE are serialized directly into `.scen` scenario saves:

| Key | Format | Description |
| :--- | :--- | :--- |
| `DWE_INITIALIZED` | `"true"` | Signals first run completion. |
| `DWE_TICK_COUNT` | Integer | Counter tracking total elapsed weather cycles. |
| `DWE_Z_<ID>_TEMP` | Integer | Ambient temperature in °C. |
| `DWE_Z_<ID>_RAIN` | Integer | Precipitation rate in mm/hr. |
| `DWE_Z_<ID>_CLOUDS` | Float | Cloud cover fraction (0.0 to 1.0). |
| `DWE_Z_<ID>_SEASTATE` | Integer | Sea state (0 to 9). |
| `DWE_Z_<ID>_STORM_REMAINING`| Integer | Active storm duration remaining in ticks. |
| `DWE_Z_<ID>_IN_STORM` | Boolean | Whether an active storm is currently raging. |
| `DWE_HELD_AC_<GUID>` | `"true"` \| `""` | Aircraft grounded by weather. Cleared when seas abate. |
