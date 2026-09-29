# NSAP: Neutral Sea & Air Provisioner
## Master System Design Document

**Subsystem:** Neutral Sea and Air Provisioner (NSAP)  
**Location:** `Falklands Systems/NSAP/`  
**Target Environment:** Command: Modern Operations (CMO)  
**Measurement Units:** Nautical Miles (NM), Knots (kts), Feet (ft)  

---

## 1. Executive Summary & Operational Vision

In realistic naval expeditionary warfare, combatants do not operate in a sterile ocean. The South Atlantic transit corridor—stretching over 7,000 NM from the United Kingdom past Ascension Island to the Falkland Islands—is crossed by international commercial flight paths, major mercantile shipping routes, and extensive international fishing grounds.

The **Neutral Sea and Air Provisioner (NSAP)** is a high-performance, background simulation engine that provides a living, dynamic maritime and air environment across the entire campaign theater. 

### 1.1 Core Design Objectives
1. **Dynamic Lifecycle over Static Population:** Rather than statically placing hundreds of neutral units at scenario start—which severely degrades CMO tick rates and simulation performance—NSAP dynamically provisions and recycles neutral units in real time relative to the player's operational presence.
2. **Elimination of "Thin-Air" Spawning:** Spawning units within radar line-of-sight destroys tactical immersion. NSAP implements a dual-ring buffer model, generating aircraft, surface ships, and biologics *outside* maximum sensor detection envelopes with realistic vector courses toward or across traffic corridors.
3. **Strict Performance Quota Management:** Imposes hard ceilings on concurrent active units ($\le 50$ aircraft, $\le 50$ surface ships, $\le 25$ subsurface biologics) and neutralizes engine overhead by running the `Neutral` and `Nature` sides in sensor-blind mode (`isblind = true`).
4. **Authentic Civil Aviation & "Home Base" Anchoring:** Resolves CMO aircraft pathfinding and recovery anomalies by establishing designated civilian airfield gateway hubs across Europe, West Africa, and South America with realistic cruising altitudes, speeds, and routes.
5. **Acoustic Clutter (Subsurface Biologics):** Populates localized pods of marine mammals (whales, biologics) in front of Royal Navy sonar screens to test Merlin HM2 and Type 23 CAPTAS-4 crews with false contacts.
6. **Grey-Zone & Asymmetric Threat Matrix ("Trojan" Neutrals):** Simulates Argentine irregular warfare—covert SIGINT spy trawlers, loitering drone motherships, covert supply runners, and harassment fishing vessels—that start under the `Neutral` flag and dynamically transition to `Suspect` or `Argentina` upon visual inspection, boarding, or hostile action.

---

## 2. Dynamic Bubble Architecture & Sensor-Aware Buffers

### 2.1 The Spatial Challenge
The Falklands 2027 theater encompasses an immense operational area:
- **UK Approaches to Ascension Island:** ~3,800 NM across the North/Mid Atlantic.
- **Ascension Island to the Falklands:** ~3,400 NM through the South Atlantic and Roaring Forties.
- **Falklands Area of Operations (AO):** 300–600 NM radial combat zone.

Placing static traffic across this entire 7,000+ NM expanse would require 500–1,000+ active units, grinding the CMO engine to single-digit frames and ballooning save files.

```
                          [ Out-of-Bounds / Cull Perimeter ] (R > R_cull)
                                        |
                 +---------------------------------------------+
                 |       Ingress Spawning Ring                 |
                 |       (R_detect < Distance <= R_spawn)      |
                 |                                             |
                 |     +---------------------------------+     |
                 |     |   Player Sensor Horizon Bubble  |     |
                 |     |   (Distance <= R_detect)        |     |
                 |     |                                 |     |
                 |     |              [UK]               |     |
                 |     |          Fleet Cluster          |     |
                 |     |                                 |     |
                 |     +---------------------------------+     |
                 |                                             |
                 |  ==> Spawn Vector Points Inward/Across ==>  |
                 +---------------------------------------------+
```

### 2.2 Dual-Ring Spawning & Despawning Mechanics

NSAP evaluates player asset positions and dynamically projects a multi-domain buffer around moving fleet clusters, active air corridors, and forward airborne sensors:

| Domain | Sensor / Platform Type | Detection Horizon ($R_{detect}$) | Spawning Buffer ($R_{spawn}$) | Despawn / Cull Radius ($R_{cull}$) | Spawning Logic & Vector |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Commercial Air** | Long-Range Air Surveillance<br>*(SAMPSON, Artisan 997, APG-81, Wedgetail MESA)* | **220 NM** | **260 – 350 NM** | **> 400 NM** *(or upon landing)* | Ingress from international air corridor toward destination airport at cruise FL (FL280–FL410). |
| **Surface Vessels (Standard)** | Surface Ships & Naval Helos<br>*(Radar horizon / Seaspray / Blue Kestrel)* | **40 – 60 NM** | **75 – 110 NM** | **> 140 NM** | Ingress along international shipping lane or fishing patrol course at 10–18 kts. |
| **Surface Vessels (Extended)** | Long-Range Airborne Maritime Radar<br>*(E-7A Wedgetail MESA, P-8A APY-10, MALE UAVs)* | **150 – 200 NM** | **220 – 280 NM** | **> 340 NM** | Ingress buffer automatically expands outward when airborne surface search radars are active. |
| **Subsurface Biologics (Shipboard)**| Surface Hull & Towed Array Sonars<br>*(CAPTAS-4, 2087, 2050)* | **15 – 22 NM** | **25 – 35 NM** | **> 45 NM** | Localized drift (depth 50–350 ft, speed 2–5 kts) across the fleet's projected advance path. |
| **Subsurface Biologics (Airborne ASW)**| Forward Airborne ASW Platforms<br>*(Merlin HM2 dipping sonar, P-8A sonobuoy fields)* | **8 – 15 NM**<br>*(local buoy/dip)* | **15 – 25 NM**<br>*(forward of aircraft)* | **> 35 NM** | Spawned directly in active search sectors 50–150+ NM ahead of fleet to test acoustic classification. |

### 2.3 Mathematical Spawning Ingress & Sensor-Aware Rules

#### 2.3.1 Dynamic Detection Envelope ($R_{detect}$)
To guarantee that a newly generated unit does not pop up on a radar scope:
$$\text{Distance}(\text{NewUnit}, \text{AnyFriendlySensor}) > R_{detect}$$
$$\text{Distance}(\text{NewUnit}, \text{TargetNodeCentroid}) \le R_{spawn}$$

- **Sensor-Adaptive Surface Buffer:** The spawning engine dynamically queries active player sensors. If an E-7A Wedgetail, P-8A Poseidon, or long-range maritime UAV is airborne with surface radar active, $R_{detect}$ for surface units automatically increases from 50 NM to 180 NM, pushing the spawning buffer outward to 220–280 NM. This prevents ships from appearing inside high-altitude radar coverage.
- **Inbound Vector Angle:** The unit is spawned with an initial course vector $\theta_{course}$ directed toward or across the fleet/sensor movement corridor, ensuring that over the next 30–90 minutes of scenario time, the contact naturally crosses the horizon and is detected organically.

#### 2.3.2 Forward Airborne ASW Biologics Spawning
Helicopters (Merlin HM2 dipping FLASH sonar) and maritime patrol aircraft (P-8A Poseidon deploying sonobuoy barriers) routinely operate 50–150+ NM away from surface combatants:
- NSAP continuously tracks the position of active UK airborne ASW platforms.
- When an aircraft is on an active ASW mission or deploying sonobuoys in deep water, NSAP generates 1–2 biological contacts (whales/false returns) 15–25 NM ahead of the aircraft's search track.
- This forces aircrews to deploy active/passive buoys and dipping sonar to positively classify biological doppler returns before expending high-value weapons (Sting Ray lightweight torpedoes).

---

## 3. Performance Budget, Optimization & Regional Prioritization

To ensure zero gameplay lag and protect high-speed simulation time acceleration (e.g. 15x / 1 min time jumps during ocean transit):

### 3.1 Strict Quota Ceilings & User Configurable Limits

NSAP enforces hard scenario-wide caps tracked in both memory and the Scenario Key-Value store. The baseline limits are:

$$\text{ActiveAirUnits} \le 50$$
$$\text{ActiveSurfaceShips} \le 50$$
$$\text{ActiveBiologics} \le 25$$
$$\text{Total NSAP Active Population} \le 125$$

If a category reaches its quota ceiling, spawning for that domain is deferred until older units depart or are culled.

#### Fully Configurable Architecture
All unit caps and execution parameters are **100% configurable** without modifying the core simulation engine:
1. **Lua Configuration Table (`NSAP_CONFIG`):**
   ```lua
   local NSAP_CONFIG = {
       MaxAir = 50,          -- Maximum concurrent neutral aircraft
       MaxShips = 50,        -- Maximum concurrent neutral surface vessels
       MaxBiologics = 25,    -- Maximum concurrent nature biologics
       TotalLimit = 125,     -- Global cap across all domains
       TickInterval = 900,   -- Master ticker interval in seconds (15 min)
       TrojanProbability = 0.15  -- Chance an eligible vessel is a covert asset
   }
   ```
2. **Runtime Key-Value Store Overrides:**
   The engine checks for runtime string overrides in the scenario Key-Value store (`ScenEdit_GetKeyValue`), allowing playtesters, mission designers, or players on different hardware tiers to scale density on the fly:
   - `NSAP_CONFIG_MAX_AIR` (overrides `MaxAir`)
   - `NSAP_CONFIG_MAX_SHIPS` (overrides `MaxShips`)
   - `NSAP_CONFIG_MAX_BIO` (overrides `MaxBiologics`)
   - `NSAP_CONFIG_TOTAL_LIMIT` (overrides `TotalLimit`)
   ```lua
   -- Dynamic fallback pattern:
   local maxAir = tonumber(ScenEdit_GetKeyValue("NSAP_CONFIG_MAX_AIR")) or NSAP_CONFIG.MaxAir
   ```
3. **Preset Scalability Profiles:**
   - **Lean / Fast Warp Profile:** 25 Air / 25 Ships / 15 Biologics (Total 65) — Optimized for lower-spec PCs or ultra-fast time acceleration.
   - **Balanced Profile (Default):** 50 Air / 50 Ships / 25 Biologics (Total 125) — Standard realistic density.
   - **Cinematic / High-End Profile:** 75 Air / 75 Ships / 40 Biologics (Total 190) — Maximum clutter and complexity for high-end systems.

### 3.2 Regional Quota Prioritization

To prevent wasting precious CPU resources on empty stretches of open ocean while maximizing tactical realism where it matters most, NSAP divides the theater into two prioritized operational zones:

#### Priority 1: Falklands Operational Zone (The Combat & Intelligence Crucible)
* **Design Philosophy:** Maximum realism, high contact density, rich tactical ambiguity.
* **Environmental Features:**
  - Massive international fishing fleets (squid jiggers, trawlers, and factory reefers along the 200 NM Falkland Outer Conservation Zone boundary).
  - Argentine coastal shipping and regional traffic between the mainland and the islands.
  - Asymmetric grey-zone assets: covert AGI spy trawlers, loitering drone motherships, and clandestine supply runners.
  - Abundant marine mammal populations along the Burdwood Bank and continental shelf breaks.
* **Quota Allocation:** **60% to 75% of total scenario budget** (~30–35 ships, ~25–30 aircraft, ~15–18 biologics) when player forces are within or approaching the Falklands theater.

#### Priority 2: Logistical Sea & Air Routes (UK $\rightarrow$ Ascension $\rightarrow$ Falklands Transit Corridors)
* **Design Philosophy:** Atmospheric background noise, immersion, and sensor awareness without blowing the unit budget.
* **Environmental Features:**
  - High-altitude commercial airliners passing overhead along NAT/SAT international airways.
  - Occasional container ships, bulkers, or crude tankers passing near the radar horizon along international Atlantic trade lanes.
  - Sporadic lone whale pods drifting in the deep ocean basin.
* **Quota Allocation:** **25% to 40% of total scenario budget** (~10–15 ships, ~10–15 aircraft, ~5–8 biologics) during open-ocean transit legs.
* **Performance Benefit:** By keeping open-ocean transit traffic lean and purposeful, players can run high time acceleration (15x / 1 min time skips) through the 7,000 NM voyage with zero stutter or engine degradation.

### 3.3 Dynamic Campaign Phase Allocation Matrix

NSAP dynamically shifts quota distribution based on scenario progression and fleet location:

| Campaign Phase | Primary Player Focus | Falklands AO Budget | Transit Corridor Budget | Ascension Hub Budget |
| :--- | :--- | :--- | :--- | :--- |
| **Phase 1: Atlantic Transit (UK $\rightarrow$ Ascension)** | UK / Mid-Atlantic Transit | 10% *(Baseline anchor traffic)* | **70%** *(Airbridge & shipping lanes)* | 20% *(Local island traffic)* |
| **Phase 2: Ascension Staging** | Mid-Way Fleet Staging | 15% *(Background intelligence)* | 45% *(Ongoing air/sea bridge)* | **40%** *(Local harbor & anchorages)* |
| **Phase 3: Falklands Approaches (<600 NM)** | Approaching Combat Theater | **65%** *(Intensive fishing & surveillance)* | 25% *(Sustained logistics bridge)* | 10% *(Wideawake airhead)* |
| **Phase 4: Battle for the Islands (<300 NM)** | Amphibious Assault & Landings | **80%** *(Dense jiggers, grey-zone, ASW)*| 15% *(Essential logistics flights)* | 5% *(Dormant staging)* |

### 3.4 Side Optimization: Blind & Non-Communicating
In CMO, the primary computational cost of units stems from sensor evaluation loops (each unit checking line-of-sight against all other units on the map).
- **Side `Neutral` Configuration:**
  ```lua
  ScenEdit_SetSideOptions({
      side = "Neutral",
      isblind = true,
      IsCommunicating = false
  })
  ```
  Setting `isblind = true` disables radar/visual processing *originating* from neutral units. Neutral airliners and tankers do not scan the world for contacts, reducing their CPU footprint by ~95%.
- **Side `Nature` Configuration:**
  Biologics are hosted on side `Nature`, which is permanently non-sensing, passive, and free of AI event handling.

### 3.5 Throttled Master Ticker Loop
NSAP does not run on high-frequency 1-second ticks. The master management cycle runs on a **15-minute simulation interval** (`NSAP_TICK_INTERVAL = 900`), performing maintenance in batched stages:
1. Garbage collection & distance culling.
2. Centroid recalculation.
3. Quota deficit evaluation (weighted by regional priority).
4. Corridor and buffer spawning.

---

## 4. Focal Anchor Nodes & Regional Traffic Corridors

Rather than scattering units randomly across open water, NSAP anchors traffic to operational nodes and real-world corridors:

```
[UK Western Approaches / Biscay]
               |
               v   (Europe - South America Air/Sea Lane)
        [Canary / Dakar Gateway]
               |
               v   (Mid-Atlantic Equatorial Corridor)
        [Ascension Island Focal Hub]
               |
               v   (South Atlantic Roaring Forties)
        [Falklands Maritime & Conservation Zone] <---> [Argentine EEZ / Plate Estuary]
```

### 4.1 Node 1: Dynamic Player Fleet Clusters
NSAP dynamically computes the centroid coordinates of active UK naval forces:
- **Cluster Alpha:** Carrier Strike Group (CSG: *Queen Elizabeth*, Type 45, Type 23, RFA).
- **Cluster Bravo:** Amphibious / Logistics Task Group (Bay-class, Point-class, STUFT).
- **Cluster Charlie:** Independent Forward Submarine (e.g., *Astute* sprint track).

### 4.2 Node 2: Fixed Geographic Choke Points
1. **UK Western Approaches & English Channel:** High-density commercial container traffic, cross-channel ferries, short-haul European turboprops and airliners.
2. **Ascension Island Staging Area (Wideawake Airfield):** Local air transit, supply shipping, occasional merchant transit on the Europe–Cape route.
3. **Falklands Maritime Zone & Burdwood Bank:** High-density commercial fishing grounds (squid jiggers, trawlers, reefers) and Argentine coastal traffic.

### 4.3 Node 3: International Airway & Shipping Corridors
* **Airway Corridors (NAT / SAT Routes):**
  - High-altitude commercial routes connecting Western Europe (London, Madrid, Lisbon) to South America (Recife, Rio de Janeiro, Buenos Aires, Santiago).
  - Cruising altitudes: FL280 to FL410 (28,000–41,000 ft). Speeds: 440–490 kts.
* **Maritime Shipping Corridors:**
  - North Atlantic & Equatorial Lanes: Tankers and bulk carriers plying between the English Channel and the South Atlantic.
  - Cape Horn / River Plate Traffic: Container ships and grain bulkers transiting east of Argentina and the Falkland Outer Conservation Zone.

---

## 5. Civil Aviation Architecture & "Home Base" Engineering

### 5.1 The "No Home Base" & Bingo Fuel Engine Anomalies
In CMO, spawning an aircraft without a valid `homebase` property or assigning an invalid air facility results in severe engine bugs:
- Aircraft AI executes erratic landing attempts at nearest military runways (e.g. airliners attempting to land on HMS *Queen Elizabeth* or Ascension's military strip).
- **The Bingo Fuel 180° Turnaround Trap:** If an aircraft's `homebase` is assigned to its departure origin, CMO's native fuel-management AI will force the aircraft to execute an abrupt, immersion-breaking 180° turnaround the instant it reaches bingo fuel.
- **The Destination Homebase Solution:** By assigning the **destination airfield** as the aircraft's `homebase`, any bingo fuel state triggers an RTB vector directed *forward* toward the destination gateway, keeping the aircraft on its realistic transit course until it lands or is culled outside sensor range.

### 5.2 Civil Airfield Registry
NSAP resolves this by anchoring all neutral flights between predefined real-world civil airfield facilities:

| Hub ID | City / Airport Name | ICAO | Coordinates | Operational Role |
| :--- | :--- | :--- | :--- | :--- |
| `AIR_EGLL` | London Heathrow, UK | EGLL | 51.47° N, 0.45° W | European Northern Origin/Terminus |
| `AIR_LEMD` | Madrid-Barajas, Spain | LEMD | 40.49° N, 3.56° W | European Mid Origin/Terminus |
| `AIR_LPPT` | Lisbon Humberto Delgado, Portugal | LPPT | 38.77° N, 9.13° W | Atlantic Oceanic Gateway |
| `AIR_GOOY` | Dakar Blaise Diagne, Senegal | GOOY | 14.67° N, 17.07° W | West African Staging/Transit Hub |
| `AIR_GVAC` | Amílcar Cabral, Sal, Cape Verde | GVAC | 16.74° N, 22.95° W | Mid-Atlantic Oceanic Waypoint Hub |
| `AIR_SBRF` | Recife Guararapes, Brazil | SBRF | 8.12° S, 34.92° W | South American Northern Gateway |
| `AIR_SBGL` | Rio de Janeiro Galeão, Brazil | SBGL | 22.81° S, 43.25° W | South Atlantic Trunk Hub |
| `AIR_SAEZ` | Buenos Aires Ezeiza, Argentina | SAEZ | 34.82° S, 58.53° W | Argentine Commercial Hub |
| `AIR_SUMU` | Montevideo Carrasco, Uruguay | SUMU | 34.83° S, 56.03° W | River Plate Regional Hub |
| `AIR_SCEL` | Santiago Arturo Merino Benítez, Chile | SCEL | 33.39° S, 70.79° W | Pacific/Trans-Andean Trunk Hub |

### 5.3 Commercial Aircraft Catalog & Loadout Signatures

```lua
NSAP_AIRCRAFT_CATALOG = {
    { dbid = 2548, loadoutid = 9954,  name = "Airbus A.320-200",  type = "Airliner", minAlt = 30000, maxAlt = 38000, speed = 450 },
    { dbid = 3970, loadoutid = 19902, name = "Boeing 737-800",    type = "Airliner", minAlt = 31000, maxAlt = 39000, speed = 455 },
    { dbid = 2428, loadoutid = 9926,  name = "Airbus A.330-200",  type = "LongHaul", minAlt = 34000, maxAlt = 41000, speed = 475 },
    { dbid = 3981, loadoutid = 19933, name = "Boeing 777-300ER", type = "LongHaul", minAlt = 33000, maxAlt = 41000, speed = 485 },
    { dbid = 5499, loadoutid = 30083, name = "ATR-72-600",       type = "Regional", minAlt = 16000, maxAlt = 22000, speed = 270 }
}
```

Every spawned flight is provisioned with:
1. `homebase`: Destination airfield facility GUID (guarantees forward progress upon bingo fuel).
2. `altitude`: Cruising altitude matching commercial RVSM flight levels (FL280–FL410).
3. `course`: Waypoint course leading toward the destination gateway.

---

## 6. Commercial Maritime Traffic & Subsurface Biologics

### 6.1 Commercial Shipping Catalog
To reflect actual Atlantic maritime commerce, shipping is divided into functional categories using authentic DB3000 v519 civilian hulls:

```lua
NSAP_SHIPPING_CATALOG = {
    -- Container Carriers
    { dbid = 774,  name = "Commercial Small Feeder Container [100 TEU]", speed = 14, category = "Cargo" },
    { dbid = 775,  name = "Commercial Feeder Container [1600 TEU]",       speed = 16, category = "Cargo" },
    { dbid = 2027, name = "Commercial Feedermax Container [3000 TEU]",    speed = 17, category = "Cargo" },
    { dbid = 2028, name = "Commercial Panamax Container [4500 TEU]",      speed = 19, category = "Cargo" },
    { dbid = 2029, name = "Commercial New Panamax Container [13500 TEU]", speed = 21, category = "Cargo" },

    -- Dry Bulk Carriers
    { dbid = 773,  name = "Commercial Handysize Bulker [35k DWT]",        speed = 13, category = "Bulker" },
    { dbid = 2023, name = "Commercial Handymax Bulker [45k DWT]",        speed = 14, category = "Bulker" },
    { dbid = 2774, name = "Commercial Panamax Bulker [75k DWT]",         speed = 14, category = "Bulker" },
    { dbid = 2775, name = "Commercial Capesize Bulker [150k DWT]",       speed = 13, category = "Bulker" },

    -- Commercial Tankers
    { dbid = 144,  name = "Commercial General Purpose Tanker [20k DWT]",  speed = 13, category = "Tanker" },
    { dbid = 145,  name = "Commercial Medium Range Tanker [40k DWT]",     speed = 14, category = "Tanker" },
    { dbid = 339,  name = "Commercial Large Range 1 Tanker [75k DWT]",    speed = 15, category = "Tanker" },
    { dbid = 275,  name = "Commercial Large Range 2 Tanker [150k DWT]",   speed = 15, category = "Tanker" },
    { dbid = 259,  name = "Commercial VLCC Crude Tanker [300k DWT]",      speed = 15, category = "Tanker" },
    { dbid = 222,  name = "Commercial LNG/LPG Tanker [18k DWT]",          speed = 16, category = "Tanker" },

    -- Ro-Ro Vehicle Carriers
    { dbid = 1599, name = "Commercial RO/RO Vessel [11.5k DWT]",          speed = 17, category = "RoRo" },
    { dbid = 2034, name = "Commercial RO/RO Vessel [18k DWT]",            speed = 18, category = "RoRo" },

    -- Commercial Fishing & Ocean Trawlers
    { dbid = 16,   name = "Commercial Fishing Boat [23m]",                speed = 9,  category = "Fishing" },
    { dbid = 328,  name = "Commercial Fishing Boat [35m]",                speed = 10, category = "Fishing" },
    { dbid = 2357, name = "Commercial Trawler [800t DWT]",                speed = 10, category = "Fishing" },
    { dbid = 2358, name = "Commercial Factory Trawler [2500t DWT]",       speed = 12, category = "Fishing" },
    { dbid = 2359, name = "Commercial Large Trawler [1250t DWT]",         speed = 11, category = "Fishing" },

    -- Research, Polar & Commercial Supply
    { dbid = 3736, name = "RRS Sir David Attenborough (Polar Research)",  speed = 13, category = "Research" },
    { dbid = 1002, name = "Commercial Supply Vessel [2900t DWT]",         speed = 12, category = "Research" },
    { dbid = 1317, name = "Commercial Supply Vessel [6000t DWT]",         speed = 13, category = "Research" }
}
```

### 6.2 Subsurface Biologics Catalog
Deep-ocean biological contacts are hosted on side `Nature` and deployed directly within the sonar detection zones of UK surface combatants:

```lua
NSAP_BIOLOGICS_CATALOG = {
    { dbid = 92,  name = "Biologic Baleen Whale",          depth = -120, speed = 4 },
    { dbid = 355, name = "Biologic Carnivorous Whale",     depth = -250, speed = 4 },
    { dbid = 354, name = "Biologic Fish School",           depth = -60,  speed = 2 },
    { dbid = 687, name = "Biologic Shrimp Swarm (Med)",    depth = -150, speed = 1 },
    { dbid = 688, name = "Biologic Shrimp Swarm (Lrg)",    depth = -180, speed = 1 },
    { dbid = 93,  name = "False Contact (Small)",          depth = -80,  speed = 2 },
    { dbid = 94,  name = "False Contact (Medium)",         depth = -120, speed = 2 }
}
```

Biologics generate transient acoustic doppler signatures, forcing the player to deploy dipping sonar (Merlin HM2) or expend active sonobuoys to confirm target classification before firing expensive torpedoes (Sting Ray).

---

## 7. The Grey-Zone & Asymmetric Threat Matrix ("Trojan" Neutrals)

A pivotal operational reality of the 2027 conflict is Argentina's reliance on asymmetric, grey-zone operations. Argentine intelligence exploits the dense screen of neutral vessels to mask covert activities.

```
       [ Commercial Fishing / Merchant Fleet ] (Side: Neutral)
                         |
      +------------------+------------------+
      |                                     |
[ Genuine Neutral ]             [ Covert Argentine Asset ]
  (Passes peacefully)            • AGI Spy Trawler (ESM snooper)
                                 • Drone Mothership (Containerized UAVs)
                                 • Covert Supply Runner (Troops/Munitions)
                                 • Harassment Swarm (Array fouling)
                                            |
                                            v
                     [ Investigation / Hostile Action Event ]
                                            |
                                            v
                       ScenEdit_SetUnitSide("Suspect" / "Argentina")
```

### 7.1 Covert Archetypes & Threat Roles

| Archetype | Apparent Hull | Covert Mission | Tactical Impact on Player | Discovery Mechanism |
| :--- | :--- | :--- | :--- | :--- |
| **AGI Spy Trawler** | Ocean Trawler (DBID 494) | Passive electronic eavesdropping & radar sniffing. | Silently reports UK Task Force position to Argentine mainland strike command. | Visual flyby reveals military radomes/antennas; anomalous slow shadowing course. |
| **Drone Mothership** | Panamax / RoRo (DBID 490/496) | Covert containerized loitering munition launcher. | Launches suicide UAVs / recon drones against UK ships or Ascension fuel tanks. | Close visual boarding; or caught launching drones (immediate hostile flip). |
| **Covert Supply Runner** | Feeder Cargo (DBID 488) | Smuggling MANPADS, ammunition, and rations to West Falkland. | Injects +50 to +100 CP directly into Argentine defending ground zones. | Interception inside coastal exclusion zone; boarding search reveals contraband. |
| **Harassment Fishermen** | Fishing Boats (DBID 494) | Aggressive erratic maneuvers near Task Force escorts. | Attempts to foul Type 23 CAPTAS-4 towed sonar arrays or block amphibious lanes. | Surface warning shots, RIB boarding, or physical standoff enforcement. |
| **Civilian Air Shadow** | Charter Jet (DBID 2428) | High-altitude visual/radar tracking of UK fleet. | Provides targeting updates for mainland anti-ship missile strikes. | Intercepted by F-35B CAP; fails authentication on radio guard frequencies. |

### 7.2 Proximity Inspection & Reclassification Pipeline
To prevent the player from indiscriminately firing on neutral vessels (violating ROE and incurring severe political penalty scores), discovery is governed by a multi-stage inspection mechanic:

```lua
-- Stage 1: Continuous Proximity Polling (Every 15-30s when aircraft within 2 NM)
local dist = Tool_Range(airUnit.guid, shipUnit.guid)
if dist <= 2.0 then
    local ticks = tonumber(ScenEdit_GetKeyValue("NSAP_INSPECT_TICKS_" .. shipUnit.guid)) or 0
    ticks = ticks + 1
    ScenEdit_SetKeyValue("NSAP_INSPECT_TICKS_" .. shipUnit.guid, tostring(ticks))
    
    -- Stage 2: Verification Threshold (e.g. 6 ticks = 90 seconds of sustained visual tracking)
    if ticks >= 6 and not ScenEdit_GetKeyValue("NSAP_RESOLVED_" .. shipUnit.guid) then
        ScenEdit_SetKeyValue("NSAP_RESOLVED_" .. shipUnit.guid, "true")
        NSAP.ResolveInspection(airUnit, shipUnit)
    end
end
```

### 7.3 Dynamic Side Reclassification
When an asset is confirmed as hostile or illicit:
```lua
-- Dynamically reassign side without destroying unit state
ScenEdit_SetUnitSide({
    guid = shipUnit.guid,
    side = "Neutral",
    newside = "Suspect"  -- or "Argentina" if armed/hostile
})

-- Reclassify contact name and alert commander
ScenEdit_SetUnit({ guid = shipUnit.guid, newname = "AGI Spy Trawler [Confirmed]" })
UI_CallAdvancedHTMLDialog("INTELLIGENCE ALERT: COVERT VESSEL IDENTIFIED", alertHtml, { "Acknowledge" })
```

### 7.4 Fully Configurable Trojan Engine & Parameter Reference

To support diverse scenario balancing, playtesting, and distinct gameplay modes (e.g., pure civil background traffic vs. intense asymmetric warfare), the entire Trojan / grey-zone module is **100% user-configurable** via in-code configuration tables and runtime Key-Value store overrides.

#### 7.4.1 Configuration Schema (`NSAP_CONFIG.Trojan`)
```lua
NSAP_CONFIG.Trojan = {
    -- Master Toggle
    Enabled = true,                     -- Master switch: set false to disable all covert Trojan generation
    
    -- Probabilities & Regional Scaling
    BaseProbability = 0.15,            -- Baseline chance (15%) an eligible unit is covert
    TransitProbability = 0.05,         -- Sparse chance (5%) during Atlantic open-ocean transit
    AscensionProbability = 0.10,       -- Moderate chance (10%) around Ascension Island
    FalklandsProbability = 0.25,       -- High chance (25%) inside Falklands AO (<600 NM)
    EscalationMultiplier = true,       -- Scale probability dynamically with CTFS departure delay points
    
    -- Archetype Weight Distribution (Must sum to 1.0)
    ArchetypeWeights = {
        SpyTrawler     = 0.35,         -- 35% chance: Passive ESM snooper / fleet tracking
        DroneCarrier   = 0.15,         -- 15% chance: Loitering munition / drone mothership
        SupplyRunner   = 0.25,         -- 25% chance: Contraband / military supplies to West Falkland
        HarassmentBoat = 0.20,         -- 20% chance: Aggressive swarming / towed array fouling
        AirShadow      = 0.05          -- 5% chance: High-altitude covert charter tracking
    },
    
    -- Archetype Enable/Disable Mask
    AllowedArchetypes = {
        SpyTrawler     = true,
        DroneCarrier   = true,
        SupplyRunner   = true,
        HarassmentBoat = true,
        AirShadow      = true
    },
    
    -- Inspection & Discovery Parameters
    InspectDistanceNM    = 2.0,        -- Maximum slant range (NM) for aircraft flyby or ship boarding
    InspectRequiredTicks = 1,          -- Required inspection passes within 2.0 NM (every 15m master tick)
    InspectTickInterval  = 900,        -- Master ticker interval in seconds (15 min)
    
    -- Dynamic Reclassification Targets
    DiscoveredSide = "Suspect",        -- Target side upon visual inspection / contraband discovery
    HostileSide    = "Argentina",      -- Target side upon direct attack or weapon launch
    
    -- Gameplay Impacts & Scoring
    ContrabandScoreReward  = 5,        -- Victory points awarded for intercepting a covert asset
    GceSupplyPenaltyPoints = 50,       -- Argentine CP deducted on West Falkland per interdicted runner
    RoeViolationPenalty    = 35        -- UK Loss Tracker penalty score for sinking an unverified neutral
}
```

#### 7.4.2 Runtime Key-Value Store Overrides
All critical Trojan parameters can be adjusted dynamically in the Scenario Key-Value store (`ScenEdit_SetKeyValue`), allowing instant tuning without editing code:

| Key Name | Data Type | Default | Description & Runtime Usage |
| :--- | :--- | :--- | :--- |
| `NSAP_CONFIG_TROJAN_ENABLED` | String boolean | `"true"` | Set `"false"` to disable all covert Trojan generation (pure neutral traffic). |
| `NSAP_CONFIG_TROJAN_PROB` | Float string | `"0.15"` | Override baseline Trojan generation probability (0.0 to 1.0). |
| `NSAP_CONFIG_TROJAN_FALKL_PROB` | Float string | `"0.25"` | Override Trojan generation probability in the Falklands theater. |
| `NSAP_CONFIG_TROJAN_TARGET_SIDE` | Text string | `"Suspect"` | Name of side to which discovered covert assets are transferred. |
| `NSAP_CONFIG_INSPECT_DIST_NM` | Float string | `"2.0"` | Slant range limit (NM) for helicopter / aircraft visual passes. |
| `NSAP_CONFIG_INSPECT_TICKS_REQ` | Integer string | `"6"` | Required dwell ticks to complete visual inspection. |
| `NSAP_CONFIG_ROE_PENALTY` | Integer string | `"35"` | Penalty points assessed on UK Loss Tracker for sinking unverified neutrals. |

#### 7.4.3 Designer Presets & Playstyle Profiles
- **Pure Ambience / Civilian Only (`NSAP_CONFIG_TROJAN_ENABLED = "false"`):** Completely deactivates grey-zone operations. Every spawned ship and aircraft is 100% innocent civil traffic. Ideal for peaceful logistics simulations or initial navigation tests.
- **Balanced Realism (Default):** Standard 15% base / 25% Falklands probability with a balanced mix of spy trawlers, supply runners, and occasional drone motherships.
- **Asymmetric Swarm Nightmare:** High-threat profile (`NSAP_CONFIG_TROJAN_PROB = "0.40"`, `HarassmentBoat = 0.40`, `DroneCarrier = 0.30`) modeling intense irregular warfare with heavy civilian screening and frequent drone ambushes.

---

## 8. Master Ticker Algorithm & Lifecycle Engine

The core NSAP engine runs on a central scheduling loop (`core-engine.lua`) executing five distinct operational stages:

```mermaid
graph TD
    A[NSAP Master Ticker Tick] --> B[Phase 1: Garbage Collection & Culling]
    B --> C[Phase 2: Centroid & Fleet Node Computation]
    C --> D[Phase 3: Sensor Envelope & Detection Bubble Projection]
    D --> E[Phase 4: Quota Deficit Evaluation & Buffer Spawning]
    E --> F[Phase 5: Proximity Inspection & Grey-Zone State Evaluation]
```

### 8.1 Phase-by-Phase Execution Flow

1. **Phase 1: Garbage Collection & Culling**
   - Iterate through active units registered in `NSAP_ACTIVE_UNITS`.
   - Calculate distance $d$ to all active UK fleet clusters.
   - If $d > R_{cull}$ or unit has reached destination / landed at airport:
     - Safely delete unit via `ScenEdit_DeleteUnit({guid=u.guid})`.
     - Remove from tracking table and decrement category quota counter.

2. **Phase 2: Fleet Centroid Calculation**
   - Query coordinates of UK capital ships (`HMS Queen Elizabeth`, `RFA Lyme Bay`, flagship).
   - Compute moving bounding box and movement vector.

3. **Phase 3: Sensor Horizon & Ingress Buffer Projection**
   - Query all airborne and surface player assets with active radar emitters:
     - If surface combatants only: $R_{detect}^{surf} = 50\text{ NM}$, $R_{spawn}^{surf} = 75\text{--}110\text{ NM}$.
     - If airborne surface search radars active (E-7A Wedgetail, P-8A Poseidon, Protector UAV): $R_{detect}^{surf}$ expands dynamically to $180\text{ NM}$, and $R_{spawn}^{surf}$ expands to $220\text{--}280\text{ NM}$.
     - Air radar horizon for long-range early warning (Type 45 SAMPSON, Wedgetail MESA): $R_{detect}^{air} = 220\text{ NM}$, $R_{spawn}^{air} = 260\text{--}350\text{ NM}$.

4. **Phase 4: Regional Quota Deficit Evaluation & Buffer Spawning**
   - Evaluate current campaign phase and fleet location to determine regional quota caps (Falklands AO vs Transit Corridors).
   - If Falklands AO active (<600 NM): Direct 65–80% of unit deficit to Falkland Outer Conservation Zone, Cape Horn shipping lanes, and shelf-break fishing fleets.
   - If Transit Phase active: Direct 60–70% of unit deficit to Atlantic airbridge corridors and Europe–Cape sea lanes with lean density to conserve simulation speed.
   - **Airborne ASW Biologics Check:** Check for active Merlin HM2 dipping sonar operations or P-8A sonobuoy missions operating forward of the fleet; spawn 1–2 false biological contacts 15–25 NM ahead of aircraft patrol tracks.
   - Spawn new units outside $R_{detect}$ along designated airways/routes with inbound/crossing velocity vectors.

5. **Phase 5: Grey-Zone Inspection Evaluation**
   - Check distance of all airborne UK helicopters/aircraft to registered `Neutral` surface vessels.
   - Accumulate inspection ticks.
   - Trigger identification dispatches and side-switching when criteria are met.

---

## 9. Key-Value Store Persistence Schema

All NSAP state variables are serialized into CMO's native Key-Value store to ensure complete save/load immunity:

| Key Name | Data Type | Default | Description & Function |
| :--- | :--- | :--- | :--- |
| `NSAP_INITIALIZED` | String boolean | `"false"` | `"true"` once NSAP init script completes. |
| `NSAP_CONFIG_MAX_AIR` | Integer string | `"50"` | User-configurable ceiling override for active neutral aircraft. |
| `NSAP_CONFIG_MAX_SHIPS` | Integer string | `"50"` | User-configurable ceiling override for active neutral surface vessels. |
| `NSAP_CONFIG_MAX_BIO` | Integer string | `"25"` | User-configurable ceiling override for active nature biologics. |
| `NSAP_CONFIG_TOTAL_LIMIT` | Integer string | `"125"` | User-configurable global hard cap override across all domains. |
| `NSAP_CONFIG_TROJAN_ENABLED` | String boolean | `"true"` | Master switch: set `"false"` to disable all covert Trojan generation. |
| `NSAP_CONFIG_TROJAN_PROB` | Float string | `"0.15"` | Baseline Trojan generation probability override (0.0 to 1.0). |
| `NSAP_CONFIG_TROJAN_FALKL_PROB`| Float string | `"0.25"` | Falklands AO Trojan generation probability override (0.0 to 1.0). |
| `NSAP_CONFIG_TROJAN_TARGET_SIDE`| Text string | `"Suspect"` | Name of side to which discovered covert assets are transferred. |
| `NSAP_CONFIG_INSPECT_DIST_NM` | Float string | `"2.0"` | Slant range limit (NM) for aircraft visual inspection passes. |
| `NSAP_CONFIG_INSPECT_TICKS_REQ` | Integer string | `"6"` | Required dwell ticks to complete visual identification. |
| `NSAP_CONFIG_ROE_PENALTY` | Integer string | `"35"` | UK Loss Tracker penalty score assessed for sinking unverified neutrals. |
| `NSAP_AIR_COUNT` | Integer string | `"0"` | Current number of active neutral aircraft. |
| `NSAP_SHIP_COUNT` | Integer string | `"0"` | Current number of active neutral surface vessels. |
| `NSAP_BIO_COUNT` | Integer string | `"0"` | Current number of active nature biologics. |
| `NSAP_TOTAL_SPAWNED` | Integer string | `"0"` | Cumulative counter of all units spawned across campaign. |
| `NSAP_SUSPECT_DISCOVERED` | Integer string | `"0"` | Number of covert Argentine assets uncovered. |
| `NSAP_INSPECT_TICKS_<GUID>`| Integer string | `"0"` | Cumulative inspection ticks for specific vessel. |
| `NSAP_RESOLVED_<GUID>` | String boolean | `"false"` | Flag set to `"true"` once vessel has been inspected. |
| `NSAP_TROJAN_PROBABILITY` | Float string | `"0.15"` | Probability (0.0 to 1.0) that a spawned ship is a covert asset. |

---

## 10. Integration with Other Falklands Systems

```
                     +---------------------------------------+
                     |                 NSAP                  |
                     |   Neutral Sea & Air Provisioner       |
                     +---------------------------------------+
                       |                 |                 |
         +-------------+                 |                 +-------------+
         v                               v                               v
+------------------+           +-------------------+           +-------------------+
|       DWE        |           |        REE        |           |        GCE        |
| Dynamic Weather  |           |   Random Events   |           |  Ground Control   |
+------------------+           +-------------------+           +-------------------+
| High sea states  |           | Fires events for  |           | Intercepting      |
| ground civilian  |           | rogue vessels,    |           | supply trawlers   |
| traffic & helo   |           | shadow tankers,   |           | reduces Argentine |
| inspections.     |           | & array fouls.    |           | island CP points. |
+------------------+           +-------------------+           +-------------------+
```

1. **Integration with DWE (Dynamic Weather Engine):**
   - In heavy sea states (Sea State $\ge 6$), small fishing trawlers suspend operations or heave-to.
   - Heavy rain and overcast reduce visual identification range from 2.0 NM to 0.8 NM.
2. **Integration with REE (Random Event Engine):**
   - Seamlessly links with events such as:
     - `EVT_01: Suspicious Trawler / Shadow Vessel`
     - `EVT_08: Fishing Trawler Fouls Towed Array`
     - `EVT_10: Suspected Shadow Fleet Tanker Intercept`
3. **Integration with GCE (Ground Control Engine):**
   - Successfully boarding and neutralizing an Argentine covert supply runner removes +50 to +100 Argentine Combat Power from West Falkland zones.
4. **Integration with UK Loss Tracker:**
   - Firing upon an unconfirmed `Neutral` vessel incurs an immediate severe Political Penalty (+35 points) on the UK Loss Tracker, pushing the player closer to the 250-point withdrawal fail-state.

---

## 11. Final Implemented Architecture & Verification Status

The NSAP subsystem is fully implemented, verified, and consolidated within `Falklands Systems/NSAP/`:

```text
Falklands Systems/NSAP/
├── README.md                 # System overview, operational guide & KVS reference
├── design-document.md        # Master system design document (this document)
├── spawn-civil-airfields.lua # One-shot civil airport gateway provisioner (10 regional hubs) [v2]
├── nsap-init-script.lua      # Scenario initialization script (side config, blind side, KVS seeding) [v2]
└── nsap-engine.lua           # Consolidated master simulation engine [v6]
```

### Implementation & Verification Status: COMPLETE
1. **Civil Airfield Gateway Provisioner (`spawn-civil-airfields.lua` v2):** Complete. Spawns 10 real-world civil airfields across Europe, Africa, and South America under side `Neutral` and caches GUIDs into `NSAP_HUB_<ICAO>`.
2. **Subsystem Initializer (`nsap-init-script.lua` v2):** Complete. Sets side `Neutral` and `Nature` to `isblind = true`, `IsCommunicating = false`, and seeds default population caps.
3. **Consolidated Master Engine (`nsap-engine.lua` v5):** Complete. Implements fleet centroid tracking, sensor-adaptive surface buffers (220–280 NM when AEW/MPA/UAV are active), forward airborne ASW biologics, regional zone budget priority (75% in Falklands AO), destination homebase assignment (preventing 180° bingo fuel turnarounds), and visual inspection Trojan unmasking with HTML alerts and GCE power penalties.
4. **Harness Verification:** Verified via C# NLua simulation runner (`TestNSAP.exe`); all cycles pass cleanly with 0 errors.
