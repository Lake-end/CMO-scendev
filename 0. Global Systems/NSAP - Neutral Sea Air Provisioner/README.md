# Neutral Sea & Air Provisioner (NSAP) — Convoy 2028

A high-performance dynamic simulation engine for **Command: Modern Operations (CMO)** that provisions, manages, and recycles realistic commercial air traffic, international merchant shipping, marine biologics, and covert asymmetric "Trojan" assets across the **Convoy 2028** theater (**Halifax, Canada → North Atlantic → English Channel / North Sea → Bremerhaven, Germany**, plus **GIUK / Norwegian Sea** approaches).

Rather than front-loading hundreds of static neutral units at scenario start—which severely degrades engine performance—NSAP operates as an automated background system. It dynamically clusters NATO surface task groups and airborne MPA/ASW patrols, spawns ambient traffic outside radar/sonar horizons along real northern shipping and aviation corridors, and silently recycles out-of-range units.

---

## 1. Directory & File Structure

```text
Global/Convoy28/NSAP/
├── README.md                 -- System overview, setup guide & KVS reference
├── design-document.md        -- Technical specification, lane geometry & escalation matrix
├── spawn-civil-airfields.lua -- One-shot civil airport gateway provisioner (25 hubs) [v1]
├── nsap-init-script.lua      -- Scenario initialization script (sides, blind flags, KVS) [v1]
├── nsap-engine.lua           -- Consolidated master simulation engine [v2]
└── query-nato-units.lua      -- Diagnostic Lua Console query for NATO unit & aircraft audit [v2]
```

> **Performance Design Principle:** Sides `Neutral` and `Nature` run with `isblind = true` and `IsCommunicating = false`. Gateway discovery runs **once** per session via `sideObj:unitsBy("Facility", nil, nil)` (zero scenario-wide `ScenEdit_GetUnit({ name = ... })` database scans), a **Per-GUID DBID/Classname Role Cache** bypasses parked tactical fighters/tankers/transports in `0.00 ms`, ship culling is interleaved across ticks, biologic TTL ages are serialized inline inside `NSAP_ACTIVE_UNITS`, and narrow-sea waypoints use 4-point water verification to prevent coastal navmesh lag.

---

## 2. Sides & Trojan Escalation Architecture

| Side | Role | Sensor Posture | Notes |
| :--- | :--- | :--- | :--- |
| **`NATO`** | Player Side | Standard | Escorts, chartered convoy ships, MPA/AEW, ASW helos |
| **`Neutral`** | Civil Air & Shipping | `isblind = true`, non-comm | Hosts 25 gateway airfields, airliners, merchantmen, initial Trojans |
| **`Nature`** | Marine Biologics | `isblind = true`, non-comm | Already present in scenario; hosts whales/fish/false acoustic contacts |
| **`UNKNOWN1`** | Escalation Stage 1 | Designer-preserved | Shown as **Neutral** to player |
| **`UNKNOWN2`** | Escalation Stage 2 | Designer-preserved | Shown as **Unfriendly** (`SpyTrawler`, `ShadowTanker`, `HarassmentVessel` on inspection) |
| **`UNKNOWN3`** | Escalation Stage 3 | Designer-preserved | Shown as **Hostile** (`DroneCarrier` on inspection, or escalated via API) |
| **`Russia`** | Adversary Side | Standard | Full hostile combatant forces |

> `nsap-init-script.lua` never overwrites `isblind` or posture settings on `UNKNOWN1`, `UNKNOWN2`, or `UNKNOWN3`—only `Neutral` and `Nature` are forced blind.

### Escalation API
Other Convoy 2028 scripts can escalate or inspect tracked Trojan vessels directly:
- `NSAP.EscalateTrojan(guid, targetSide, reason)` — Moves a vessel cleanly from its current side to `"UNKNOWN1"`, `"UNKNOWN2"`, `"UNKNOWN3"`, or `"Russia"`, updating `NSAP_TROJAN_STAGE_<guid>`.
- `NSAP.GetActiveTrojans()` — Returns a list of active Trojan tables `{ guid, name, side, archetype, stage }`.
- `NSAP.RefreshGateways()` — Re-runs one-shot gateway discovery if new `Neutral` airfields are added mid-scenario.

---

## 3. Civil Airfields, Shipping Corridors & Biologics

### 3.1 Civil Gateway Airfields (`spawn-civil-airfields.lua` v1)
Spawns 25 single-unit civil airfields (DBID `430` / `1592`) under side `Neutral`:
- **North America & North Atlantic (16 North hubs):** `CYHZ` (Halifax), `CYYT` (St. John's), `KBOS` (Boston), `KJFK` (New York JFK), `CYYZ` (Toronto), `BIKF` (Keflavik), `EINN` (Shannon), `LPPD` (Ponta Delgada), `EGLL` (London Heathrow), `LFPG` (Paris CDG), `EHAM` (Amsterdam Schiphol), `EDDH` (Hamburg), `EDDF` (Frankfurt), `ENGM` (Oslo), `ENBR` (Bergen), `ENTC` (Tromso).
- **Southern Europe, West Africa & South America (9 South hubs for long-haul variety):** `LEMD` (Madrid), `LPPT` (Lisbon), `GOOY` (Dakar), `GVAC` (Sal), `SBRF` (Recife), `SBGL` (Rio de Janeiro), `SAEZ` (Buenos Aires), `SUMU` (Montevideo), `SCEL` (Santiago).

Airliners select **North** destinations 80% of the time and **South** destinations 20% of the time, assign the **destination airfield** as `homebase` with `rtb = true`, and use no manual `course` waypoints so CMO never forces 180° bingo turnarounds or holding orbits.

### 3.2 Northern Theater Shipping Lanes (12 Corridors)
* **Western Atlantic:** `Halifax-GrandBanks`, `GrandBanks-Fishing` (fishing/research bias)
* **Mid-Atlantic:** `NAT-Main-West`, `NAT-Main-East`
* **English Channel:** `WesternApproaches-Channel`, `EnglishChannel-Dover`
* **North Sea:** `NorthSea-GermanBight`, `NorthSea-Skagerrak`, `NorthSea-UK-Norway` (offshore/supply bias)
* **Norwegian Sea & GIUK:** `NAT-Northern-GIUK`, `NorwegianSea-Coastal`, `NorwegianSea-Arctic` (fishing bias)

In confined seas (`Channel`, `NorthSea`, and Nova Scotia coastal waters), `FindOpenWaterWaypoint` projects shorter **80–120 NM** water-verified legs (checking 25%, 50%, 75%, and 100% points via `World_GetElevation`) so merchant ships never plot routes across land.

### 3.3 Bathymetry-Clamped Marine Biologics
Subsurface biologics (`Nature`) clamp their depth safely above the local seabed (`seabedFt + 35 ft`, capped at `-30 ft`) so contacts in the shallower North Sea, English Channel, and Grand Banks never ground.

---

## 4. CMO Setup & Deployment Guide

### Step 1: Provision Civil Gateway Airfields (One-Shot in Editor)
1. Open your scenario in the **CMO Scenario Editor**.
2. Open the **Lua Script Console**, load [`spawn-civil-airfields.lua`](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Convoy28/NSAP/spawn-civil-airfields.lua), and click **Run**.

### Step 2: Audit NATO Unit & Aircraft Roles (Optional / Recommended for New Additions)
1. Run [`query-nato-units.lua`](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Convoy28/NSAP/query-nato-units.lua) (`v2`) in the **Lua Script Console** (`TARGET_SIDE = "NATO"` or `"NATO-NPC"`).
2. All 41+ `NATO` and `NATO-NPC` aircraft DBIDs are pre-mapped in `NSAP_AIRCRAFT_DBID_ROLES` inside [`nsap-engine.lua`](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Convoy28/NSAP/nsap-engine.lua). If you add new aircraft classes later, check the **Aircraft NSAP Role Audit Summary** for any `[UNMAPPED]` DBIDs.

### Step 3: Initialize NSAP Subsystem (Scenario Start)
1. Create an Event `A_NSAP_Init` with Trigger `Scenario is Loaded` (or Time `00:00:01`).
2. Paste or load [`nsap-init-script.lua`](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Convoy28/NSAP/nsap-init-script.lua).

### Step 4: Schedule Master Simulation Engine (15-Minute Ticker)
Create repeatable Event `A_NSAP_Master_Ticker` on a **15-Minute** Regular Time trigger with the in-memory runner:

```lua
if NSAP and NSAP.Run then
    NSAP.Run()
else
    local candidates = {
        "Development\\Global\\Convoy28\\NSAP\\nsap-engine.lua",
        "Global\\Convoy28\\NSAP\\nsap-engine.lua",
        "Convoy28\\NSAP\\nsap-engine.lua",
        "NSAP\\nsap-engine.lua"
    }
    for _, path in ipairs(candidates) do
        if ScenEdit_RunScript(path) then break end
    end
end
```

---

## 5. Runtime Key-Value Store Reference

| KeyValue | Default | Description |
| :--- | :--- | :--- |
| `NSAP_CONFIG_ENABLED` | `"true"` | Master enable/disable switch |
| `NSAP_CONFIG_MAX_AIR` | `"30"` | Max concurrent neutral aircraft |
| `NSAP_CONFIG_MAX_SHIPS` | `"30"` | Max concurrent neutral/Trojan surface ships |
| `NSAP_CONFIG_MAX_BIO` | `"15"` | Max concurrent subsurface biologics (`Nature`) |
| `NSAP_CONFIG_TOTAL_LIMIT` | `"75"` | Global cap across all NSAP units |
| `NSAP_CONFIG_MAX_SPAWNS_PER_TICK` | `"3"` | Max units spawned per 15m tick (`1` for ultra-lean mode, `3` for full concurrent fill) |
| `NSAP_CONFIG_TROJAN_ENABLED` | `"true"` | Enable/disable covert Trojan ships |
| `NSAP_CONFIG_TROJAN_PROB` | `"0.05"` | Trojan spawn chance in open Mid-Atlantic |
| `NSAP_CONFIG_TROJAN_COASTAL_PROB` | `"0.08"` | Trojan spawn chance in Western Atlantic / North Sea |
| `NSAP_CONFIG_TROJAN_CHOKEPOINT_PROB` | `"0.12"` | Trojan spawn chance in English Channel / GIUK / Norwegian Sea |
| `NSAP_CONFIG_TROJAN_INITIAL_SIDE` | `"Neutral"` | Side where Trojans initially spawn (`"Neutral"` or `"UNKNOWN1"`) |
| `NSAP_CONFIG_TROJAN_NEUTRAL_SIDE` | `"UNKNOWN1"` | Neutral-posture escalation side |
| `NSAP_CONFIG_TROJAN_UNFRIENDLY_SIDE` | `"UNKNOWN2"` | Unfriendly-posture escalation side |
| `NSAP_CONFIG_TROJAN_HOSTILE_SIDE` | `"UNKNOWN3"` | Hostile-posture escalation side |
| `NSAP_CONFIG_TROJAN_ADVERSARY_SIDE` | `"Russia"` | Adversary side name |
| `NSAP_CONFIG_INSPECT_DIST_NM` | `"2.0"` | Visual inspection range (NM) |
| `NSAP_CONFIG_INSPECT_TICKS_REQ` | `"1"` | Required inspection passes to resolve contact |
| `CONVOY28_DEV_MODE` | `"false"` | Enables verbose `[NSAP]` / `[NSAP Perf]` console logging when `"true"` |
