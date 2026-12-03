# EGS: Mission Objectives Key-Value Manifest

Use this file to document each scenario objective's **Key-Value Store (KVS) Key** and short description. When updating `EGS_CONFIG.Objectives` inside `egs-report.lua`, entries are read directly from this table.

## How to Use in CMO Events

In your CMO Event Action when an objective succeeds, fails, or is partially met, set its KVS key with one line of Lua:

```lua
ScenEdit_SetKeyValue("OBJ_EXAMPLE_KEY", "SUCCESS")
-- Optional note after a pipe character:
ScenEdit_SetKeyValue("OBJ_EXAMPLE_KEY", "PARTIAL | Short explanation shown in scoreboard")
```

**Supported Status Values:**
- `SUCCESS` / `COMPLETED` / `TRUE` / `1` → Green **COMPLETED** badge
- `FAILED` / `FAIL` / `FALSE` / `0` → Red **FAILED** badge
- `PARTIAL` → Amber **PARTIAL** badge
- *(unset / empty)* → Grey **NOT COMPLETED** badge

---

## Scenario Objectives Registry

*(Replace the two example rows below with your actual mission/objective KVS keys as you add their CMO Events.)*

| KVS Key | Display Title | Short Description | Expected Values |
| :--- | :--- | :--- | :--- |
| `OBJ_EXAMPLE_1` *(Example)* | Example: Establish Sea Control | Clear enemy naval threats in the approach corridor | `SUCCESS` / `FAILED` |
| `OBJ_EXAMPLE_2` *(Example)* | Example: Garrison Mount Pleasant | Ferry 6 Typhoons and airlift radar/SAM batteries to Mount Pleasant | `SUCCESS` / `PARTIAL` / `FAILED` |
