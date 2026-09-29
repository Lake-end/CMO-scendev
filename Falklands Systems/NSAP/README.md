# Neutral Sea & Air Provisioner (NSAP) — Falklands 2027

A high-performance dynamic simulation engine for **Command: Modern Operations (CMO)** that provisions, manages, and recycles realistic commercial air traffic, international merchant shipping, marine biologics, and covert asymmetric "Trojan" assets across a 7,000+ NM theater.

Rather than front-loading hundreds of static neutral units at scenario start—which severely degrades engine performance—NSAP operates as an automated background system. It continuously calculates the player's fleet centroid, evaluates airborne sensor envelopes (e.g., E-7A Wedgetail, P-8A Poseidon, and Protector UAVs), dynamically spawns traffic just outside detection horizons with authentic destination vectors, and silently recycles units that drift beyond operational range.

---

## 1. Directory & File Structure

All NSAP system files are organized within the scenario workspace as follows:

```text
Global/Falklands Systems/
└── NSAP/
    ├── README.md                      -- System overview, architectural guide & deployment reference
    ├── design-document.md             -- Deep technical specification, radar formulas & grey-zone matrix
    ├── spawn-civil-airfields.lua       -- One-shot civil airport gateway provisioner (10 regional hubs) (v2)
    ├── nsap-init-script.lua           -- Scenario initialization script (side config, blind side, KVS seeding) (v7)
    └── nsap-engine.lua                -- Consolidated master simulation engine (v27)
```

> **Design Principle:** NSAP enforces zero "thin-air" spawning. Every aircraft and vessel enters the simulation in an unobservable buffer ring outside radar/sonar detection horizons. Furthermore, side `Neutral` is configured with `isblind = true` and `IsCommunicating = false`, eliminating sensor LOS polling overhead from civilian hulls and preserving ultra-fast simulation time compression (15x / 1-minute time jumps).

---

## 2. Core Architecture & Strategic Mechanics

```text
┌─────────────────────────────────────────────────────────────┐
│                   NSAP MASTER TICKER (15 min)               │
└──────────────────────────────┬──────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────┐
│ 1. FLEET SENSOR SCAN & CENTROID TRACKING                    │
│    - Compute UK fleet centroid (ships, subs, auxiliaries)   │
│    - Detect active long-range AEW/MPA/UAV maritime radars   │
│    - Detect active dipping sonars (Merlin) & sonobuoy lines │
└──────────────────────────────┬──────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────┐
│ 2. GARBAGE COLLECTION & CULLING                             │
│    - Cull neutral air/sea/bio units outside despawn rings   │
│    - Remove landed, splashed, or destroyed entities         │
└──────────────────────────────┬──────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────┐
│ 3. REGIONAL ZONE PRIORITY & POPULATION QUOTAS               │
│    - Falklands AO (< 600 NM): 75% traffic / heavy fishing   │
│    - Transit / Ascension: 25% traffic / oceanic trunk lines │
│    - Verify caps: Air <= 50, Ships <= 50, Bio <= 25         │
└──────────────────────────────┬──────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────┐
│ 4. DUAL-RING DYNAMIC SPAWNING                               │
│    - Commercial Air: Gateway-to-Gateway flight levels       │
│      * Base = Destination Hub (prevents bingo fuel RTB 180°)│
│    - Merchant Shipping: Realistic oceanic shipping lanes    │
│    - Subsurface Biologics: Spawns ahead of active sonars    │
│    - Covert Trojans: 5-25% roll based on campaign zone      │
└──────────────────────────────┬──────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────┐
│ 5. GREY-ZONE VISUAL INSPECTION & BOARDING ENGINE            │
│    - Player aircraft/helo/escort closes within 2.0 NM       │
│    - Dwell for 90s -> Unmasks Trojan -> Side 'Suspect'     │
│    - Modal Intelligence Dispatch & GCE Score Updates        │
└─────────────────────────────────────────────────────────────┘
```

### Key Operational Rules

* **Dual-Ring Spawning & Despawning:** Units are spawned inside a ring between detection range ($R_\text{detect}$) and cull range ($R_\text{cull}$). Units drifting past $R_\text{cull}$ are silently deleted via `ScenEdit_DeleteUnit`.
* **Sensor-Adaptive Radar Buffers:**
  * *Standard Surface Radar (Type 45 / Type 23 / Helos):* Buffer ring is **75–110 NM** (cull at 140 NM).
  * *Extended Maritime Radar (Wedgetail MESA / Poseidon APY-10 / Protector Seaspray):* Buffer ring dynamically expands to **220–280 NM** (cull at 340 NM).
* **Destination Homebase Engine Fix:** Dynamic aircraft assign their **destination airfield** as their `homebase` (using both `base` and `homebase` properties). If an airliner or ferry flight crosses bingo fuel before despawning, CMO's native RTB AI commands it *forward* toward its destination rather than executing an abrupt 180° turnaround back to its departure point.
* **Forward Airborne ASW Biologics:** Marine mammals (Blue Whales, Sperm Whales, Humpbacks, false biological acoustic contacts) are spawned 25–35 NM ahead of active Merlin HM2 dipping sonars and P-8A Poseidon sonobuoy lines, injecting realistic false alarms into player ASW screening.
* **Regional Zone Prioritization:** When the fleet is in open-ocean transit or staging at Ascension, civilian density is kept light (20–25%) to preserve CPU bandwidth. As the fleet approaches within 600 NM of the Falklands, 75% of the quota focuses into the Falklands Shelf Break and Burdwood Bank conservation zones to model dense South Atlantic squid-jigger and trawler fleets.

---

## 3. Civil Airfields & Route Corridors

### 3.1 Civil Gateway Airfield Registry
Spawned once via [`spawn-civil-airfields.lua`](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/NSAP/spawn-civil-airfields.lua) under side `Neutral` (Single-Unit Airfields, DBID 430 / 1592):

| Hub ID | Airport Name | ICAO | Coordinates | Operational Role |
| :--- | :--- | :--- | :--- | :--- |
| `AIR_EGLL` | London Heathrow Airport | `EGLL` | 51.47° N, 0.45° W | European Northern Origin/Terminus |
| `AIR_LEMD` | Madrid-Barajas Airport | `LEMD` | 40.50° N, 3.57° W | European Mid Origin/Terminus |
| `AIR_LPPT` | Lisbon Humberto Delgado Airport | `LPPT` | 38.77° N, 9.13° W | Atlantic Oceanic Gateway |
| `AIR_GOOY` | Dakar Blaise Diagne Airport | `GOOY` | 14.67° N, 17.07° W | West African Staging/Transit Hub |
| `AIR_GVAC` | Sal Amílcar Cabral Airport | `GVAC` | 16.74° N, 22.95° W | Mid-Atlantic Oceanic Waypoint Hub |
| `AIR_SBRF` | Recife Guararapes Airport | `SBRF` | 8.13° S, 34.92° W | South American Northern Gateway |
| `AIR_SBGL` | Rio de Janeiro Galeão Airport | `SBGL` | 22.81° S, 43.25° W | South Atlantic Trunk Hub |
| `AIR_SAEZ` | Buenos Aires Ezeiza Airport | `SAEZ` | 34.82° S, 58.54° W | Argentine Commercial Hub |
| `AIR_SUMU` | Montevideo Carrasco Airport | `SUMU` | 34.84° S, 56.03° W | River Plate Regional Hub |
| `AIR_SCEL` | Santiago Arturo Merino Benítez | `SCEL` | 33.39° S, 70.79° W | Pacific/Trans-Andean Trunk Hub |

### 3.2 Commercial Aircraft Catalog
* **Airbus A.320-200** (DBID 2548, Loadout 9954) — Short/Medium Haul, FL300–FL380, 450 kts.
* **Boeing 737-800** (DBID 3970, Loadout 19902) — Short/Medium Haul, FL310–FL390, 455 kts.
* **Airbus A.330-200** (DBID 2428, Loadout 9926) — Transoceanic Widebody, FL340–FL410, 475 kts.
* **Boeing 777-300ER** (DBID 3981, Loadout 19933) — Transoceanic Heavy, FL330–FL410, 485 kts.
* **ATR-72-600** (DBID 5499, Loadout 30083) — Regional Turboprop, FL160–FL220, 270 kts.

### 3.3 Maritime Shipping Corridors & Biologics Catalog
* **Shipping Corridors:**
  * *Biscay-MidAtlantic:* 47°N 7°W $\rightarrow$ 28°N 20°W (15 kts, container/tanker traffic).
  * *Canary-Equatorial:* 28°N 16°W $\rightarrow$ 2°N 24°W (14 kts, bulkers/reefers).
  * *MidAtlantic-Cape:* 4°S 14°W $\rightarrow$ 25°S 8°W (16 kts, trunk transit).
  * *Falklands-ShelfBreak:* 48°S 58°W $\rightarrow$ 53.5°S 56.5°W (9 kts, heavy fishing trawlers).
  * *Burdwood-SouthOcean:* 54°S 60°W $\rightarrow$ 51°S 54°W (8 kts, squid jiggers/research).
  * *Plate-Patagonia:* 36°S 55°W $\rightarrow$ 49°S 63°W (13 kts, coastal cargo).
* **Civilian Maritime Vessels (DB3000 v519):**
  * *Container Vessels:* Small Feeder (DBID 774), Feeder (DBID 775), Feedermax (DBID 2027), Panamax (DBID 2028), New Panamax (DBID 2029).
  * *Dry Bulk Carriers:* Handysize (DBID 773), Handymax (DBID 2023), Panamax (DBID 2774), Capesize (DBID 2775).
  * *Tankers:* GP Tanker (DBID 144), MR Tanker (DBID 145), LR1 (DBID 339), LR2 (DBID 275), VLCC Crude (DBID 259), LNG/LPG (DBID 222).
  * *Ro-Ro & Ferries:* RO/RO 11.5kt (DBID 1599), RO/RO 18kt (DBID 2034).
  * *Fishing & Trawlers:* Fishing Boat 23m (DBID 16), Fishing Boat 35m (DBID 328), Trawler 800t (DBID 2357), Factory Trawler 2500t (DBID 2358), Large Trawler 1250t (DBID 2359).
  * *Research & Supply:* RRS Sir David Attenborough (DBID 3736), Supply Vessel 2900t (DBID 1002), Supply Vessel 6000t (DBID 1317).
* **Marine Biologics (Side: `Nature`):**
  * Baleen Whale (DBID 92, depth -120 ft), Carnivorous Whale (DBID 355, depth -250 ft), Fish School (DBID 354, depth -60 ft), Shrimp Swarm Medium (DBID 687, depth -150 ft), Shrimp Swarm Large (DBID 688, depth -180 ft), False Contact Small (DBID 93, depth -80 ft), False Contact Medium (DBID 94, depth -120 ft).

---

## 4. Asymmetric Grey-Zone & "Trojan" Operations

To recreate authentic modern naval friction, a configurable percentage (5–25%) of civilian vessels are secretly covert Argentine intelligence, logistics, or harassment assets:

```text
┌──────────────────────────────────────────────────────────┐
│                   TROJAN ARCHETYPES                      │
├──────────────────────┬───────────────────────────────────┤
│ Spy Trawler          │ Covert SIGINT/ESM tracking vessel │
│ Drone Carrier        │ Improvised commercial UAV mother  │
│ Supply Runner        │ Clandestine garrison fuel/ammo    │
│ Harassment Boat      │ Disruptive bow-crossing maneuver  │
└──────────────────────┴───────────────────────────────────┘
```

### Visual Inspection & Boarding Resolution
1. **Initial Posture:** Trojan vessels spawn under side `Neutral` and emit civilian AIS/transponder data.
2. **Identification Procedure:** The player must dispatch an aircraft (Wildcat, Merlin, F-35B, UAV) or surface escort to close within **2.0 NM** and maintain visual contact for **6 consecutive ticks (90 seconds dwell)**.
3. **Unmasking:** Once inspected:
   * Vessel posture changes to side **`Suspect`** (or **`Argentina`** via KVS configuration).
   * Displays an interactive **Intelligence Alert Modal** (`UI_CallAdvancedHTMLDialog`) with tactical imagery and details.
   * If a **Supply Runner** is intercepted, Argentine Ground Combat Element (GCE) power in West Falkland is penalized by **-50 points** (`ZCTRL_WESTFALKL_ARG_PWR`).
   * Awards **+5 Victory Points** for lawful contraband interception.
4. **Rules of Engagement (ROE) Discipline:** Engaging unverified neutral commercial vessels inflicts severe ROE score penalties (-35 points), forcing the player to practice strict target verification.

---

## 5. CMO Setup & Deployment Guide

NSAP is designed for zero-friction integration into Command: Modern Operations:

### Step 1: Provision Civil Gateway Airfields (One-Shot in Editor)
1. Open scenario in the **CMO Scenario Editor**.
2. Open the **Lua Script Console**.
3. Load or paste the contents of [`spawn-civil-airfields.lua`](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/NSAP/spawn-civil-airfields.lua) and click **Run**.
4. Confirm console logs show 10 single-unit facilities created under side `Neutral`.

### Step 2: Initialize NSAP Subsystem (Scenario Start)
1. In the **Event Manager**, create an Event named `A_NSAP_Init`.
2. Assign a Trigger: `Scenario is Loaded` (or Time trigger at `00:00:01`).
3. Set Action: Lua Script, pasting the contents of [`nsap-init-script.lua`](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/NSAP/nsap-init-script.lua).
4. Sets side options for `Neutral` and `Nature` (`isblind = true`, `IsCommunicating = false`) and seeds default KVS limits.

### Step 3: Schedule Master Simulation Engine (Periodic Ticker)
1. In the **Event Manager**, create an Event named `A_NSAP_Master_Ticker`.
2. Set **`IsRepeatable = true`**.
3. Assign a **Regular Time Trigger** with an interval of **15 Minutes (900 seconds)** or **30 Minutes (1800 seconds)** *(note: CMO's GUI dropdown presets jump from 5m directly to 15m; 30m is also ideal for slow merchant traffic)*.
4. Set Action: Lua Script executing:
```lua
-- High-Performance In-Memory Execution:
-- Executes pre-compiled NSAP.Run() directly from memory without reading from disk
-- or re-compiling 900+ lines of Lua every tick, reducing tick execution to <0.1 ms.
if NSAP and NSAP.Run then
    NSAP.Run()
else
    local candidates = {
        "Development\\Global\\Falklands Systems\\NSAP\\nsap-engine.lua",
        "Global\\Falklands Systems\\NSAP\\nsap-engine.lua",
        "Falklands Systems\\NSAP\\nsap-engine.lua",
        "NSAP\\nsap-engine.lua"
    }
    local loaded = false
    for _, path in ipairs(candidates) do
        if ScenEdit_RunScript(path) then
            loaded = true
            break
        end
    end
    if not loaded and ScenEdit_UseAttachment then
        pcall(ScenEdit_UseAttachment, "nsap-engine.lua")
    end
end
```

---

## 6. Runtime Configuration & Key-Value Store Reference

All population caps, sensor buffers, and Trojan probabilities can be overridden live during gameplay without editing code by modifying scenario Key-Values:

### Population Caps & Tuning

| KeyValue | Default | Description |
| :--- | :--- | :--- |
| `NSAP_CONFIG_MAX_AIR` | `30` | Maximum simultaneous neutral aircraft in theater |
| `NSAP_CONFIG_MAX_SHIPS` | `30` | Maximum simultaneous neutral/merchant ships |
| `NSAP_CONFIG_MAX_BIO` | `3` | Maximum simultaneous subsurface biologics (prevents sonar choking) |
| `NSAP_CONFIG_TOTAL_LIMIT` | `63` | Hard global ceiling across all neutral units |
| `NSAP_CONFIG_AIR_CULL` | `420` | Despawn distance (NM) for aircraft from fleet centroid |
| `NSAP_CONFIG_BIO_CULL` | `45` | Despawn distance (NM) for marine biologics from fleet |

### Trojan & Asymmetric Warfare Settings

| KeyValue | Default | Description |
| :--- | :--- | :--- |
| `NSAP_CONFIG_TROJAN_ENABLED` | `"true"` | Enables/disables covert Trojan generation |
| `NSAP_CONFIG_TROJAN_PROB` | `0.05` | Baseline Trojan spawn probability |
| `NSAP_CONFIG_TROJAN_PROB_TRANSIT` | `0.05` | Trojan probability in North/Mid Atlantic transit |
| `NSAP_CONFIG_TROJAN_PROB_ASCENSION` | `0.10` | Trojan probability near Ascension Island staging |
| `NSAP_CONFIG_TROJAN_PROB_FALKL` | `0.25` | Trojan probability in Falklands Area of Operations |
| `NSAP_CONFIG_TROJAN_TARGET_SIDE` | `"Suspect"` | Side to assign unmasked vessels (`"Suspect"` or `"Argentina"`) |
| `NSAP_CONFIG_INSPECT_DIST_NM` | `2.0` | Maximum range (NM) for aircraft flyby or ship boarding |
| `NSAP_CONFIG_INSPECT_TICKS_REQ` | `1` | Inspection passes required to resolve suspect vessel identity |

### Runtime State & Diagnostics

| KeyValue | Format | Description |
| :--- | :--- | :--- |
| `NSAP_ACTIVE_UNITS` | `guid1:Air;guid2:Ship;...` | Serialized manifest of currently tracked NSAP entities |
| `NSAP_AIR_COUNT` | Integer string | Current active civilian aircraft count |
| `NSAP_SHIP_COUNT` | Integer string | Current active civilian vessel count |
| `NSAP_BIO_COUNT` | Integer string | Current active marine biologics count |
| `NSAP_HUB_<ICAO>` | GUID string | Airfield facility GUID cached for gateway ICAO |
| `NSAP_IS_TROJAN_<GUID>` | `"true"` | Flags unit as a covert grey-zone asset |
| `NSAP_TROJAN_TYPE_<GUID>` | Archetype string | `SpyTrawler`, `DroneCarrier`, `SupplyRunner`, `HarassmentBoat` |
| `NSAP_INSPECT_TICKS_<GUID>` | Integer string | Inspection passes completed for specific vessel |
| `FALKL_DEV_MODE` | `"true"` / `"false"` | Global developer mode flag; enables verbose logging when true |