# Argentine Escalation and Boons - Falklands 2027

## 1. Core Concept
For every 5 hours (1 point) the UK delays their Task Force launch, Argentina gains additional time to fortify, deploy, receive international shipments, and mobilize reserves.
Max delay is 500 hours (approx. 21 days / 100 points).

### Tactical Deployment Types:
1. **Immediate Tactical Deployments:** Units spawned directly on the map at fixed coordinates or assigned to active standing patrol missions.
2. **Dynamic Sector Reserves:** Units not spawned immediately on map, but placed into the **GCE Zone Reserve Pool**. When British ground forces contest or land in a zone, the GCE AI Director / Counter-Offensive engine draws from this pool to spawn responsive ambushes, counter-battery fire, and local point defense.

---

## 2. Executive Escalation Matrix (At-a-Glance)

| Threshold | Delay (Hrs) | Escalation Asset / Strategic Event | Deployment Type | Primary Location / Operational Role |
| :---: | :---: | :--- | :---: | :--- |
| **0 pts** | **0 hrs** | 1x Type 209 Sub (`ARA Santa Cruz`), 45x Mines, Patriot PAC-2, TPS-77 Radar, 5x HAWK XXI, MPA Air Wing | **Immediate** | North Falkland Sound / Chokepoints / Mount Pleasant / Stanley / Port Howard |
| **5 pts** | **+25 hrs** | 2x Intrépida-Class FAC (Gabriel V SSM) | **Immediate** | South Falkland Sound (`FAC PATROL`) |
| **10 pts** | **+50 hrs** | 1x SPYDER-SR SAM Battery | **Immediate** | Stanley Canopus (`-51.6894, -57.7833`) |
| **20 pts** | **+100 hrs** | 2x F-16AM Falcon MLU (CAP) | **Immediate** | Mount Pleasant Airport (`ARG F-16AM CAP #1`, `#2`) |
| **25 pts** | **+125 hrs** | 1x Converted Drone Carrier ARA *Canal Beagle* | **Immediate** | 50 NM South of Sea Lion Island (`BEAGLE PATROL`) |
| **30 pts** | **+150 hrs** | 1x Coastal SSM Battery (MM.40 Blk III Exocet) | **Immediate** | Fanning Head (`-51.4653, -59.1361`) |
| **35 pts** | **+175 hrs** | 3x Coastal SSM Batteries (IAI Sea Breaker 5th-Gen) | **Immediate** | Sea Lion Island, Pebble Island, Mount Low |
| **40 pts** | **+200 hrs** | 15x MDM-5 Naval Bottom Mines | **Immediate** | Cow Bay & Volunteer Bay approaches |
| **45 pts** | **+225 hrs** | 1x SPYDER-MR SAM Battery<br>16x Spike ER ATGM Teams | **Immediate**<br>**Dynamic Reserve** | Goose Green Isthmus<br>**2x Teams into Reserve Pool of each Coastal Zone (8 sectors)** |
| **50 pts** | **+250 hrs** | Argentine Side Proficiency Upgrade -> **Veteran** | **Side-wide** | Whole Argentine side upgraded from Regular to Veteran |
| **55** pts | **+275 hrs** | 11x RBS 70 NG MANPADS Sections<br>22x 40mm Bofors SPAAG Guns | **Dynamic Reserve**<br>**Dynamic Reserve** | **1x Section into Reserve Pool of every Zone (11 sectors)**<br>**2x Guns into Reserve Pool of every Zone (11 sectors)** |
| **60 pts** | **+300 hrs** | 1x SPYDER-MR SAM Battery (Derby-ER) | **Immediate** | Stanley Tumbledown (`-51.6969, -57.9631`) |
| **65 pts** | **+325 hrs** | 15x MDM-5 Naval Bottom Mines | **Immediate** | Fox Bay & Port Howard entrances (West Falkland) |
| **70 pts** | **+350 hrs** | 1x Type 209 Submarine (`ARA Salta`) | **Immediate** | Northeast Atlantic Intercept Axis (`SUB PATROL 2`) |
| **75 pts** | **+375 hrs** | 1x Type 209 Submarine (`ARA San Luis`) | **Immediate** | Falkland Sound Western Choke Approach (`SUB PATROL 3`) |
| **80 pts** | **+400 hrs** | 4x F-16AM Strike Flight (Precision A2G) | **Immediate** | Mount Pleasant Airport (`ARG F-16AM Strike Flight #1 - #4`) |
| **85 pts** | **+425 hrs** | 15x MDM-5 Naval Bottom Mines | **Immediate** | Falkland Sound Northern & Southern choke exits |
| **90 pts** | **+450 hrs** | 9x 155mm M109A5 SP Howitzers | **Dynamic Reserve** | **3x Guns into Reserve Pool of each Inland Zone (3 sectors)** |
| **95 pts** | **+475 hrs** | 14x RBS 70 NG MANPADS Sections (Static Rings) | **Immediate** | 2x Sections each at 7 key strategic sites |
| **99 pts** | **+495 hrs** | Argentine Side Proficiency Upgrade -> **Ace** | **Side-wide** | Whole Argentine side upgraded from Veteran to Ace |

### 2.1 Player-Facing Threat Matrix Mapping (CTFS Interface)
In the CTFS interface, specific escalation steps are generalized into operational intelligence pills to preserve tactical fog-of-war while alerting the player to increasing enemy capabilities:

| UI Threshold | Player Display Label | Intelligence / Operational Scope | Covered Escalation Steps |
| :---: | :--- | :--- | :--- |
| **10 pts** | `[Littoral & Air Defence ++]` | Littoral attack craft sortie + point air defense dome | Covers 5–10 pts: FACs + SPYDER-SR |
| **25 pts** | `[Air Defence & Asymmetrical Threat ++]` | Combat air patrols reinforced + covert drone mothership active | Covers 20–25 pts: F-16 CAP + ARA *Canal Beagle* |
| **35 pts** | `[Coastal defences ++]` | Anti-ship missile batteries covering maritime approaches | Covers 30–35 pts: Exocet & 3x Sea Breaker |
| **45 pts** | `[Air & Coastal defences ++]` | Amphibious landing mine barriers, medium SAM & coastal anti-armor ambushes | Covers 40–45 pts: Minefields + SPYDER-MR + Spike ER |
| **50 pts** | `[Side bonus ++]` | Argentine forces wartime mobilization & combat proficiency surge | Covers 50 pts: Side-wide proficiency surge (Veteran) |
| **60 pts** | `[Air defence ++]` | Layered air defense network & hardened radar-guided SAM coverage | Covers 55–60 pts: RBS 70 / Bofors reserves + SPYDER-MR Tumbledown |
| **75 pts** | `[Coastal defences ++]` | Littoral mine chokes & subsurface wolfpack interception sorties | Covers 65–75 pts: Minefields + Salta & San Luis wolfpack |
| **85 pts** | `[Reinforced defences ++]` | Sound chokepoint mine belts + forward-deployed fighter-bomber strike packages | Covers 80–85 pts: Sound mine choke + 4x F-16s more deployed to Mount Pleasant |
| **95 pts** | `[Support capabilities ++]` | Heavy artillery counter-battery reserves + multi-tier facility MANPADS rings | Covers 90–95 pts: M109 SP howitzers + 14x MANPADS rings |
| **99 pts** | `[Argentina Armed Forces readiness ++]` | National full wartime mobilization and peak combat readiness | Covers 99 pts: Side-wide proficiency maximum (Ace) |

---

## 3. Threshold Escalations & Force Allocations (Detailed Breakdown)

### Phase 0: Baseline Forces — Player Sails Without Delays (0 pts / Day 0)
*Forces pre-deployed and standing watch at scenario start:*

*   **Subsurface Fleet (COFS):**
    *   **1x Type 209-1200 Submarine (`ARA Santa Cruz`, DBID #671):** Active standing patrol north of East Falkland, assigned to mission **`SUB PATROL 1`**.
*   **Defensive Littoral Minefields (45x MDM-5 Bottom Mines, DBID #3406):**
    *   **San Carlos & Falkland Sound Approaches:** 15x MDM-5 Mines (2.0 NM radius) blocking western amphibious entry chokepoints.
    *   **Berkeley Sound Entrance:** 15x MDM-5 Mines (2.0 NM radius) blocking eastern approaches to Green Patch.
    *   **Salvador & Teal Inlet Strait:** 15x MDM-5 Mines (2.0 NM radius) blocking northern inlet water access.
*   **Strategic Air Defense & Early Warning Umbrella:**
    *   **1x MIM-104 Patriot [PAC-2 "Yahalom"] Battery (DBID #1023 / #479):** Deployed to Mount Pleasant Airport to establish a 70 NM high-altitude ballistic and cruise-missile defense dome over East Falkland.
    *   **1x AN/TPS-77 3D Long-Range Air Search Radar (DBID #1349):** Emplaced at Mount Pleasant providing 250 NM early-warning radar coverage against incoming RAF/RN strike packages.
*   **Medium-Range Theater Air Defense (HAWK XXI SAM Batteries, DBID #789 / #790):**
    *   *Airbase Defense:* Batteries deployed to protect active operational airbases (Mount Pleasant Airport, BAM Río Gallegos, BAN Río Grande).
    *   *Island Key Strongholds:* 1x Battery deployed to Stanley; 1x Battery deployed to Port Howard.
*   **Mount Pleasant Forward Air Wing (FAA & Aviación de Ejército):**
    *   **8x F-16AM/BM Falcon MLU (DBID #7227):** Primary air superiority and quick-reaction interceptors.
    *   **4x IA-58 Pucará Fénix / EMB-312 Tucano (DBID #142 / #1830):** Armed reconnaissance, forward air control, and low-altitude COIN strike.
    *   **4x Bell 412EP Utility Helicopters (DBID #2225 / #4964):** Rapid personnel transport, tactical insertion, and medevac.
    *   **4x UH-1H Huey II Transport Helicopters (DBID #6309 / #8341):** Troop transport and combat logistics support.
    *   **2x Search-and-Rescue (SAR) Airframes:** Dedicated offshore/combat search and rescue cover.
*   **Static Ground Garrisons & Radar Posts:**
    *   Remaining baseline island garrisons (entrenched infantry, coastal observation posts, fixed radar stations, airbase facilities) are pre-placed on map in the Scenario Editor.

---

### Phase 1: Early Warnings (0 - 25 points / 0 - 5 Days)
*Initial littoral screening, point air defense alerts, and mothership staging.*

*   **Trigger 5 pts (+25 hrs):**
    *   **2x Intrépida-Class Fast Attack Craft (Mod: Gabriel V, Ship #23 / #1216):**
        *   *Deployment:* Deployed near the southern entrance to Falkland Sound.
        *   *Mission:* Assigned to active surface patrol mission **`FAC PATROL`**.
*   **Trigger 10 pts (+50 hrs):** 
    *   **1x SPYDER-SR SAM Battery (DBID #3010):** Deployed to Stanley Canopus (`-51.6894, -57.7833`) for point defense of Stanley Harbor.
*   **Trigger 20 pts (+100 hrs):** 
    *   **2x F-16AM Falcon MLU Fighters (DBID #7227):** Forward deployed to Mount Pleasant on combat air patrol (`ARG F-16AM CAP #1`, `CAP #2`, A2A Loadout `#33847`).
*   **Trigger 25 pts (+125 hrs):**
    *   **Drone Mothership ARA *Canal Beagle* (B 3, Costa Sur-Class, Ship #2704):**
        *   *Deployment:* Deployed 50 NM south of Sea Lion Island (`-53.1500, -59.0000`).
        *   *Mission:* Assigned to standing standoff drone patrol **`BEAGLE PATROL`**, equipped with long-range reconnaissance UAVs and loitering munitions.

---

### Phase 2: Entrenchment (26 - 50 points / 5 - 10 Days)
*Littoral missile belts, anti-armor barriers, and side-wide proficiency surge.*

*   **Trigger 30 pts (+150 hrs):** 
    *   **1x Coastal SSM Battery (MM.40 Blk III Exocet, DBID #4532):** Deployed at Fanning Head (`-51.4653, -59.1361`) covering the northern entrance of Falkland Sound.
*   **Trigger 35 pts (+175 hrs):**
    *   **3x Coastal SSM Batteries (IAI Sea Breaker 5th-Gen, DBID #3416):**
        *   *Battery 1:* Sea Lion Island (`-52.4874, -59.8213`) — Interdicting southern maritime approaches.
        *   *Battery 2:* Pebble Island (`-51.3299, -60.1439`) — Interdicting northwestern littoral approaches.
        *   *Battery 3:* Mount Low (`-51.9339, -57.8009`) — Overlooking eastern approaches to Berkeley Sound and Port William.
*   **Trigger 40 pts (+200 hrs):** 
    *   **15x MDM-5 Naval Bottom Mines (DBID #3406):** Laid across Cow Bay and Volunteer Bay approaches (2.0 NM radius) north of Stanley.
*   **Trigger 45 pts (+225 hrs):** 
    *   **1x SPYDER-MR SAM Battery (DBID #4037):** Deployed to Goose Green isthmus (`-51.8280, -58.9720`).
    *   **Spike ER Anti-Armor Teams (Dynamic Reserve, DBID #3507):** Allocated **2x Spike ER teams** into the reserve pool of each coastal zone (16 teams across 8 coastal sectors).
*   **Trigger 50 pts (+250 hrs):** 
    *   **Side Proficiency Upgrade:** Entire Argentine side upgraded from Regular -> **Veteran**.

---

### Phase 3: Regional Support (51 - 75 points / 10 - 16 Days)
*Layered MANPADS ambushes, medium SAM rings, and multi-axis submarine wolfpacks.*

*   **Trigger 55 pts (+275 hrs):** 
    *   **RBS 70 NG MANPADS (Dynamic Reserve, DBID #3913):** Allocated **1x Section** into the reserve pool of every zone (11 sections island-wide).
    *   **40mm Bofors AAA / SPAAG (Dynamic Reserve, DBID #3613 / #916):** Allocated **2x 40mm Bofors guns** into the reserve pool of every zone (22 guns island-wide).
*   **Trigger 60 pts (+300 hrs):** 
    *   **1x SPYDER-MR SAM Battery (DBID #4037):** Operational at Stanley Tumbledown (`-51.6969, -57.9631`) with Derby-ER missiles.
*   **Trigger 65 pts (+325 hrs):** 
    *   **15x MDM-5 Naval Bottom Mines (DBID #3406):** Laid across Fox Bay and Port Howard entrances (2.0 NM radius) in West Falkland.
*   **Trigger 70 pts (+350 hrs):** 
    *   **1x Type 209-1200 Submarine (`ARA Salta`, DBID #671):** Sorties to northeast Atlantic intercept axis on mission **`SUB PATROL 2`**.
*   **Trigger 75 pts (+375 hrs):** 
    *   **1x Type 209-1200 Submarine (`ARA San Luis`, DBID #671):** Sorties to western / Falkland Sound choke approach on mission **`SUB PATROL 3`**.

---

### Phase 4: Maximum Readiness (76 - 100 points / 16 - 21 Days)
*The window closes; Argentina is at full wartime readiness with stand-off strikes and hardened rings.*

*   **Trigger 80 pts (+400 hrs):** 
    *   **4x F-16AM Strike Flight (DBID #7227):** Forward deployed to Mount Pleasant Airport (`ARG F-16AM Strike Flight #1 - #4`, Loadout `#33848`).
*   **Trigger 85 pts (+425 hrs):** 
    *   **15x MDM-5 Naval Bottom Mines (DBID #3406):** Laid across both northern and southern ends of Falkland Sound (2.0 NM radius).
*   **Trigger 90 pts (+450 hrs):** 
    *   **155mm M109A5 Self-Propelled Artillery (Dynamic Reserve, DBID #408):** Allocated **3x 155mm howitzers** into the reserve pool of each inland zone (9 guns across central sectors).
*   **Trigger 95 pts (+475 hrs):** 
    *   **14x RBS 70 NG MANPADS Sections (DBID #3913):** Static point-defense hardening emplacing **2x Sections each** at:
        *   Stanley Port, Mount Stanley, Stanley Airport, Goose Green, Port Howard, Fox Bay, and Fitzroy.
*   **Trigger 99 pts (+495 hrs):** 
    *   **Side Proficiency Upgrade:** Entire Argentine side upgraded from Veteran -> **Ace**.

---

## 4. Dynamic Scripting & Engine Architecture Notes

### How Dynamic Reserves Operate in the Game Engine:
1. **CTFS Boon Phase:** When a delay trigger fires (e.g., 45, 55, or 90 pts), the engine records the allocated reserves via Key-Values:
   - `GCE_RES_<ZONE>_SPIKE`
   - `GCE_RES_<ZONE>_MANPADS`
   - `GCE_RES_<ZONE>_AAA`
   - `GCE_RES_<ZONE>_ARTY`
2. **GCE Trigger Phase:** When British units enter or contest a zone (or when `GCE/counter-offensive.lua` evaluates a counter-attack):
   - The engine checks the zone's dynamic reserve pool.
   - If reserves exist, the physical facility is spawned in an ambush or defilade position within the zone polygon, and the reserve count is decremented.
   - This prevents map clutter while guaranteeing dynamic, responsive tactical ambushes tailored to the player's actual landing sites.

### Mission & Facility Validation:
*   **Submarine Patrols:** Missions `SUB PATROL 1`, `SUB PATROL 2`, `SUB PATROL 3` must exist in the Scenario Editor.
*   **Naval Patrols:** Missions `FAC PATROL` and `BEAGLE PATROL` must exist in the Scenario Editor.
*   **Minefield Clusters:** Spawned using 2.0 NM randomized radial scatter around choke reference coordinates.