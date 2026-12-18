# Shared Mission Objectives Key-Value Manifest (OT & EGS)

Use this file as the **single source of truth** for each scenario objective's **Key-Value Store (KVS) Key**, grouping, and description. Both **Objective Tracker (`OT/ot-tracker.lua`, mid-game)** and **End Game Summary (`EGS/egs-report.lua`, end-game)** poll these exact keys.

## How to Use in CMO Events

In your CMO Event Action when an objective activates, succeeds, fails, or is partially met, set its KVS key with one line of Lua:

```lua
ScenEdit_SetKeyValue("OBJ_EXAMPLE_KEY", "ACTIVE")
ScenEdit_SetKeyValue("OBJ_EXAMPLE_KEY", "SUCCESS")
-- Optional note after a pipe character:
ScenEdit_SetKeyValue("OBJ_EXAMPLE_KEY", "PARTIAL | Short explanation shown in OT & scoreboard")
```

**Supported Status Values (Shared across OT & EGS):**
- `ACTIVE` / `IN_PROGRESS` → Cyan **ACTIVE** badge in OT (rendered as active/custom if still unresolved in EGS)
- `SUCCESS` / `COMPLETED` / `COMPLETE` / `WIN` / `TRUE` / `1` → Green **COMPLETED** badge in OT & EGS
- `PARTIAL` → Amber **PARTIAL** badge in OT & EGS
- `FAILED` / `FAIL` / `FALSE` / `0` → Red **FAILED** badge in OT & EGS
- `HIDDEN` / `LOCKED` → Hidden in OT until activated (unless `FALKL_DEV_MODE = "true"`, which reveals it with `[DEV: HIDDEN]`)
- *(unset / empty)* → Muted Slate **PENDING** in OT (or hidden when configured with `hidden = true`); **NOT COMPLETED** in EGS

---

## Scenario Objectives Registry

*(Replace the two example rows below with your actual mission/objective KVS keys as you add their CMO Events, then mirror them into `OT_CONFIG.Objectives` and `EGS_CONFIG.Objectives`.)*

| KVS Key | Group *(OT)* | Display Title | Short Description | Initially Hidden *(OT)* | Expected Values |
| :--- | :--- | :--- | :--- | :---: | :--- |
| `OBJ_EXAMPLE_1` *(Example)* | Phase 1: Approach | Example: Establish Sea Control | Clear enemy naval threats in the approach corridor | `false` | `ACTIVE` / `SUCCESS` / `FAILED` |
| `OBJ_EXAMPLE_2` *(Example)* | Phase 2: Consolidation | Example: Garrison Mount Pleasant | Ferry 6 Typhoons and airlift radar/SAM batteries to Mount Pleasant | `true` | `ACTIVE` / `SUCCESS` / `PARTIAL` / `FAILED` |
