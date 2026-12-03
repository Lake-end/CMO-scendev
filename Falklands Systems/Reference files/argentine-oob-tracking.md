# ARGENTINE ORDER OF BATTLE (OOB) TRACKING & ALLOCATION LEDGER
## Falklands 2027 / 2028 Scenario Architecture
**Path:** `Falklands Systems/Reference files/argentine-oob-tracking.md`  
**Purpose:** Living inventory of all Argentine Armed Forces (FAA, ARA, EA) committed to the scenario across Baseline setup, the CTFS Escalation Matrix, and the Ground Control Engine (GCE), highlighting remaining unallocated assets for scenario development.

---

## 1. Executive Allocation Ledgers (By Domain)

### 1.1 Naval & Coastal Warfare Ledger (Armada de la República Argentina - ARA / COAN)

| Category / Asset | DBID | Total Scenario Pool | Currently Committed | System Owner & Phase | Remaining Unallocated |
| :--- | :---: | :---: | :---: | :--- | :---: |
| **Submarines (Type 209-1200 / Chang Bogo)** | Submarine #671 | **3** | **3** | Baseline (1) + CTFS 70/75 pts (2) | **0** *(Fully Allocated)* |
| **MEKO 360H2 Destroyers (Mod: Sea Breaker + C-Dome + SeaRAM)** | Ship #3 / #263 | **3** | **0** | *None (Reserve - Puerto Belgrano)* | **3** *(100% Available)* |
| **MEKO 140A16 Corvettes (Mod: Harpoon II + 2x SeaRAM)** | Ship #4 / #1136 | **6** | **0** | *None (Reserve - Puerto Belgrano)* | **6** *(100% Available)* |
| **Bouchard-Class OPVs (Mod: Containerized Sea Breaker + C-Dome)** | Ship #3533 / #3734 | **4** | **0** | *None (Reserve - Mainland Patrol)* | **4** *(100% Available)* |
| **Intrépida-Class Fast Attack Craft (Mod: Gabriel V SSM)** | Ship #23 / #1216 | **2** | **2** | CTFS 5 pts (South Falkland Sound / `FAC PATROL`) | **0** *(Fully Allocated)* |
| **Baradero-Class Fast Patrol Craft (Mod: Spike-ER Mounts)** | Ship #743 / #565 | **4** | **0** | *None (Reserve - Inshore Patrol)* | **4** *(100% Available)* |
| **Fleet Replenishment Oiler ARA Patagonia (Mod: 2x SeaRAM)** | Ship #3665 | **1** | **0** | *None (Reserve - Underway Support)* | **1** *(100% Available)* |
| **Cargo Transport / Drone Carrier ARA Canal Beagle (Long-Range UAVs)** | Ship #2704 | **1** | **1** | CTFS 25 pts (50 NM S of Sealion / `BEAGLE PATROL`) | **0** *(Fully Allocated)* |
| **Coastal SSM (MM.40 Blk II/III Exocet)** | Facility #4532 / #1677 | **4 Batteries** | **1 + Dynamic** | CTFS 30 pts (Fanning Head) + GCE Ambushes | **2 Batteries** |
| **Coastal SSM (IAI Sea Breaker / Blue Spear)** | Facility #3416 | **10 Batteries** | **3 Batteries** | CTFS 35 pts (Sealion Island, Pebble Island, Mount Low) | **7 Batteries** *(Available)* |
| **Naval Bottom Mines (MDM-5)** | Weapon #3406 | **90 Mines** | **45 Baseline (+45 Esc)** | Baseline (45 across 3 chokes) + Triggers 40/65/85 pts | **0** *(Fully Allocated)* |
| **Super Étendard M (COAN Naval Strike)** | Aircraft #1828 / #3925 | **4 - 6** | **0** | *None (Reserve - BAN Rio Grande, Loadout #3558 Exocet)* | **4 - 6** *(Unallocated ASuW)* |
| **Long-Range Maritime Patrol (P-3B Orion)** | Aircraft #4357 | **4** | **0** | *None (Reserve - Ocean Surveillance, Loadout #5397 ASW)* | **4** *(Unallocated MPA)* |
| **Tactical Maritime Recon (TC-12B Huron)** | Aircraft #7260 | **4** | **1 (Dynamic)** | REE `EVT_22` (Shadowing Task Force, Loadout #33878) | **3** *(Unallocated ISR)* |

---

### 1.2 Air & Strategic Air Defense Ledger (Fuerza Aérea Argentina - FAA & IADS)

| Category / Asset | DBID | Total Scenario Pool | Currently Committed | System Owner & Phase | Remaining Unallocated |
| :--- | :---: | :---: | :---: | :--- | :---: |
| **F-16AM/BM Falcon MLU (Multirole Fighter)** | Aircraft #7227 | **24** | **14** | Baseline (8x MPA) + CTFS 20 pts (2x CAP) + CTFS 80 pts (4x Strike) | **10** *(Mainland Reserves)* |
| **A-4AR Fightinghawk (Strike / CAS)** | Aircraft #73 | **12 - 16** | *Dynamic* | GCE Script 5 (Loadout #1493 Strike / #117 QRA) | **~10 - 14** *(Available for Strike)* |
| **Light Attack / COIN (IA-58 Pucará / EMB-312)** | Aircraft #142 / #6100 | **12** | **4** | Baseline (4x MPA, Pucará #24857 / Tucano #32145) | **8** *(Mainland Reserves)* |
| **Tactical Utility Helos (Bell 412EP)** | Aircraft #2225 / #4964 | **8** | **4** | Baseline (4x MPA, Loadout #1212 Cargo) | **4** *(Available)* |
| **Combat Transport Helos (UH-1H Huey II)** | Aircraft #6309 / #8341 | **8** | **4** | Baseline (4x MPA, Loadout #28475 Cargo) | **4** *(Available)* |
| **Search-and-Rescue (SAR) Airframes** | Aircraft #2225 / #4964 | **4** | **2** | Baseline (2x MPA SAR Duty, Loadout #1254) | **2** *(Mainland SAR)* |
| **Strategic Tankers (KC-135R Stratotanker)** | Aircraft #3949 / #1692 | **2** | **0** | *None (Reserve - Loadout #19805 Boom & Drogue)* | **2** *(100% Available)* |
| **Tactical Tankers (KC-130H Hercules)** | Aircraft #474 | **2** | **0** | *None (Reserve - Probe-and-Drogue Refueling)*| **2** *(100% Available)* |
| **Electronic Recon / SIGINT (Learjet 35A/S)** | Aircraft #2168 | **2** | **0** | *None (Reserve - Loadout #3350 Surveillance)* | **2** *(100% Available)* |
| **Patriot PAC-2 "Yahalom" SAM Battery (ex-Israel)** | Facility #1023 / #479 | **1 Battery** (6 Lnchr) | **1 Battery** | Baseline (Mount Pleasant Airport IADS Core) | **0** *(Fully Deployed)* |
| **HAWK XXI SAM Battery (ex-Greece, MIM-23B/K)** | Facility #789 / #790 | **7 Batteries** | **5 Batteries** | Baseline (MPA, Stanley, Port Howard, Rio Gallegos, Rio Grande) | **2 Batteries** *(Reserve)* |
| **AN/TPS-77 3D Long-Range Air Search Radar** | Facility #1349 | **1 Radar** (250 NM) | **1 Radar** | Baseline (Mount Pleasant Early Warning) | **0** *(Fully Deployed)* |
| **SPYDER-MR SAM Battery (Derby-ER)** | Facility #4037 | **2 Batteries** | **2 Batteries** | CTFS 45 pts (Goose Green) + CTFS 60 pts (Stanley Tumbledown) | **0** *(Fully Allocated)* |
| **SPYDER-SR SAM Battery (Python-5 / Derby)** | Facility #3010 | **2 Batteries** | **1 Battery** | CTFS 10 pts (Stanley Canopus) | **1 Battery** |

---

### 1.3 Land Warfare & Ground Combat Ledger (Ejército Argentino - EA & IMARA)

| Category / Asset | DBID | Total Scenario Pool | Currently Committed | System Owner & Phase | Remaining Unallocated |
| :--- | :---: | :---: | :---: | :--- | :---: |
| **155mm/39 M109A5 SP Howitzers** | Facility #408 / #2929 | **76 Guns** (~12 Bty) | **9 Guns (Dynamic)** | CTFS 90 pts (3x guns per inland zone reserve pool) | **67 Guns** *(Reserve Regiment)* |
| **Stryker 8x8 Armored Vehicles (ICV/MGS/MC/ATGM)**| Facility #81/#89/#91/#93 | **207 Vehicles** | **0** | *None (Reserve - Mechanized Brigade)* | **207 Vehicles** *(100% Available)* |
| **Rafael Spike ER ATGM Launchers** | Facility #3507 / Wpn #1814 | **20 Launchers** | **16 Teams (Dynamic)**| CTFS 45 pts (2x teams per coastal zone reserve pool) | **4 Launchers** *(Tactical Reserve)* |
| **UH-60L Black Hawk (Air Assault / Helo Transport)**| Aircraft #260 | **4** | **0** | *None (Reserve - Special Forces / QRF)* | **4** *(100% Available)* |
| **RBS 70 NG MANPADS (Laser VSHORAD)** | Facility #3913 | **30+ Teams** | **25 Teams (11 Dyn + 14 Static)** | CTFS 55 pts (11x dynamic reserves) + CTFS 95 pts (14x static sites) | **5+ Teams** |
| **40mm/70 Bofors AAA / SPAAG** | Facility #3613 / #916 | **24 - 30 Guns** | **22 Guns (Dynamic)** | CTFS 55 pts (2x guns per zone reserve pool across 11 zones) | **2 - 8 Guns** |
| **35mm Oerlikon GDF Twin AAA / Skyguard** | Facility #1871 | **4 - 8 Sections** | **0** | *None (Reserve - Airfield Point Defense)* | **4 - 8 Sections** |
| **Abstract Island Garrison (GCE Combat Power)** | Abstract CP System | **~5,400 Baseline CP**| **~5,400 CP** | GCE Core Engine (11 Island Zones) + Dynamic | **0** *(Fully Deployed)* |

---

### 1.4 Multi-System Commitment Breakdown (By Engine)

Whenever ANY system in the scenario spawns or commits Argentine forces, it must be tallied here:

| Engine / System | Script File | Trigger / Condition | Units Committed to Battle | DBID / Details |
| :--- | :--- | :--- | :--- | :--- |
| **CTFS** | `CTFS/core.lua` | 0 pts (Baseline Day 0) | 1x Submarine (`ARA Santa Cruz`) | DBID 671, `SUB PATROL 1` |
| **CTFS** | `CTFS/core.lua` | 0 pts (Baseline Day 0) | 45x MDM-5 Naval Bottom Mines | DBID 3406 (15x San Carlos, 15x Berkeley Sound, 15x Salvador/Teal Inlet) |
| **CTFS** | `CTFS/core.lua` | 0 pts (Baseline Day 0) | 1x Patriot PAC-2 "Yahalom" SAM Battery | DBID 1023 / 479 (6 Launchers, 24 PAC-2 GEM+ missiles), Mount Pleasant |
| **CTFS** | `CTFS/core.lua` | 0 pts (Baseline Day 0) | 1x AN/TPS-77 3D Long-Range Radar | DBID 1349 (250 NM AESA Early Warning), Mount Pleasant |
| **CTFS** | `CTFS/core.lua` | 0 pts (Baseline Day 0) | 5x HAWK XXI SAM Batteries | DBID 789 / 790 (Mount Pleasant, Stanley, Port Howard, Rio Gallegos, Rio Grande) |
| **CTFS** | `CTFS/core.lua` | 0 pts (Baseline Day 0) | 8x F-16AM/BM Falcon MLU | DBID 7227, Mount Pleasant Forward Fighter Squadron |
| **CTFS** | `CTFS/core.lua` | 0 pts (Baseline Day 0) | 4x IA-58 Pucará / EMB-312 Tucano | DBID 142 / 1830, Mount Pleasant Light Attack / COIN Flight |
| **CTFS** | `CTFS/core.lua` | 0 pts (Baseline Day 0) | 4x Bell 412EP Utility Helicopters | DBID 2225 / 4964, Mount Pleasant Tactical Helo Flight |
| **CTFS** | `CTFS/core.lua` | 0 pts (Baseline Day 0) | 4x UH-1H Huey II Transport Helicopters | DBID 6309 / 8341, Mount Pleasant Transport Helo Flight |
| **CTFS** | `CTFS/core.lua` | 0 pts (Baseline Day 0) | 2x Search-and-Rescue (SAR) Airframes | Mount Pleasant Offshore SAR Readiness |
| **CTFS** | `CTFS/core.lua` | 5 pts delay | 2x Intrépida-Class FAC (Gabriel V) | Ship 23 / 1216, South Falkland Sound (`FAC PATROL`) |
| **CTFS** | `CTFS/core.lua` | 10 pts delay | 1x SPYDER-SR SAM Battery | DBID 3010, Stanley Canopus |
| **CTFS** | `CTFS/core.lua` | 20 pts delay | 2x F-16AM Falcon MLU (CAP) | DBID 7227 / Loadout 33847 (A2A), Mount Pleasant |
| **CTFS** | `CTFS/core.lua` | 25 pts delay | 1x Drone Carrier (ARA *Canal Beagle*) | Ship 2704, 50 NM S of Sealion Island (`BEAGLE PATROL`) |
| **CTFS** | `CTFS/core.lua` | 30 pts delay | 1x Coastal Exocet SSM Battery | DBID 4532 (MM.40 Blk III), Fanning Head |
| **CTFS** | `CTFS/core.lua` | 35 pts delay | 3x Coastal Sea Breaker SSM Batteries | DBID 3416 (Sealion Island, Pebble Island, Mount Low) |
| **CTFS** | `CTFS/core.lua` | 40 pts delay | 15x MDM-5 Naval Bottom Mines | DBID 3406, Cow Bay & Volunteer Bay approaches (2.0 NM radius) |
| **CTFS** | `CTFS/core.lua` | 45 pts delay | 1x SPYDER-MR SAM Battery | DBID 4037, Goose Green Isthmus |
| **CTFS** | `CTFS/core.lua` | 45 pts delay | 16x Spike ER Anti-Armor Teams (Dynamic)| DBID 3507, 2x teams per coastal zone reserve pool (8 zones) |
| **CTFS** | `CTFS/core.lua` | 50 pts delay | Side Proficiency Upgrade | Argentina Side -> **Veteran** |
| **CTFS** | `CTFS/core.lua` | 55 pts delay | 11x RBS 70 NG MANPADS Sections (Dynamic)| DBID 3913, 1x section per zone reserve pool (11 zones) |
| **CTFS** | `CTFS/core.lua` | 55 pts delay | 22x 40mm Bofors AAA / SPAAG (Dynamic) | DBID 3613 / 916, 2x guns per zone reserve pool (11 zones) |
| **CTFS** | `CTFS/core.lua` | 60 pts delay | 1x SPYDER-MR SAM Battery | DBID 4037, Stanley Tumbledown |
| **CTFS** | `CTFS/core.lua` | 65 pts delay | 15x MDM-5 Naval Bottom Mines | DBID 3406, Fox Bay & Port Howard entrances (2.0 NM radius) |
| **CTFS** | `CTFS/core.lua` | 70 pts delay | 1x Submarine (`ARA Salta`) | DBID 671, `SUB PATROL 2` |
| **CTFS** | `CTFS/core.lua` | 75 pts delay | 1x Submarine (`ARA San Luis`) | DBID 671, `SUB PATROL 3` |
| **CTFS** | `CTFS/core.lua` | 80 pts delay | 4x F-16AM Falcon MLU (Strike) | DBID 7227 / Loadout 33848 (A2G), Mount Pleasant Airport (`ARG F-16AM Strike Flight #1 - #4`) |
| **CTFS** | `CTFS/core.lua` | 85 pts delay | 15x MDM-5 Naval Bottom Mines | DBID 3406, Both ends of Falkland Sound (2.0 NM radius) |
| **CTFS** | `CTFS/core.lua` | 90 pts delay | 9x 155mm M109A5 SP Howitzers (Dynamic) | DBID 408, 3x guns per inland zone reserve pool (3 zones) |
| **CTFS** | `CTFS/core.lua` | 95 pts delay | 14x RBS 70 NG MANPADS Sections (Static)| DBID 3913, 2x sections at 7 key sites (Stanley, MPA, GG, etc.) |
| **CTFS** | `CTFS/core.lua` | 99 pts delay | Side Proficiency Upgrade | Argentina Side -> **Ace** |
| **GCE** | `GCE/counter-offensive.lua` | UK Zone Control > 50% | Dynamic Pop-Up MANPADS Platoons | DBID 3913 (RBS 70 NG x 3) in contested zone |
| **GCE** | `GCE/counter-offensive.lua` | UK Zone Control > 50% | Dynamic Pop-Up Coastal SSM Battery | DBID 1677 (MM.40 Blk II) if zone is coastal |
| **GCE** | `GCE/counter-offensive.lua` | UK Zone Control > 50% | Dynamic QRA Air Raid (A-4AR) | DBID 73 / Loadout 117 (Mk82 Bombs), 100 NM west |
| **GCE** | `GCE/core-engine-loop.lua` | Hourly Combat Loop | Abstract Ground Forces (~5,400 CP) | Distributed across 11 island zones |
| **REE** | `REE/master-ticker.lua` | `EVT_18` (Tier 1 ASW) | 1x Submarine Contact (50% chance) | DBID 671 (Shadowing diesel-electric submarine) |
| **REE** | `REE/master-ticker.lua` | `EVT_18` (Tier 1 Drone) | Mission Activation | Activates `"Ascension Drone Attack"` mission |
| **REE** | `REE/master-ticker.lua` | `EVT_22` (Tier 2 Recon) | 1x Maritime Surveillance Aircraft | DBID 7260 (TC-12B / B-200 Cormoran), Loadout 33878 |
| **NSAP** | `NSAP/nsap-engine.lua` | Trojan Unmasked / Armed | Covert Spy Trawler / Mothership | Flipped from `Neutral` -> `Suspect` / `Argentina` |

---

## 2. Naval & Maritime Forces (Armada de la República Argentina - ARA / COAN / COFS)

### 2.1 Subsurface Fleet (Comando de la Fuerza de Submarinos - COFS)
Argentina operates a modernized diesel-electric submarine force in the late-2020s (DB3000 v519: `Chang Bogo Type 209-1200`, DBID `#671`).

*   **Total Scenario Budget:** 3 Submarines.
*   **Committed Forces (3 of 3):**
    1.  **`ARA Santa Cruz (Type 209)` (DBID 671):**
        *   **Allocation:** Baseline Standing Patrol (0+ pts delay, Day 0).
        *   **Coordinates:** `CTFS.COORDS.SubPatrol1` (`-49.2500, -57.5000`) — Open ocean north of East Falkland.
        *   **Assigned Mission:** **`SUB PATROL 1`**.
    2.  **`ARA Salta (Type 209)` (DBID 671):**
        *   **Allocation:** Escalation Phase 3 (70+ pts / +350 hrs delay).
        *   **Coordinates:** `CTFS.COORDS.SubPatrol2` (`-49.8000, -55.2000`) — Northeast Atlantic intercept axis.
        *   **Assigned Mission:** **`SUB PATROL 2`**.
    3.  **`ARA San Luis (Type 209)` (DBID 671):**
        *   **Allocation:** Escalation Phase 3 (75+ pts / +375 hrs delay).
        *   **Coordinates:** `CTFS.COORDS.SubPatrol3` (`-50.5000, -59.5000`) — Western / Falkland Sound choke approach.
        *   **Assigned Mission:** **`SUB PATROL 3`**.
*   **Remaining Unallocated:** **0 Submarines**. (Submarine threat generation is fully committed).

> **REE Transit Anomaly (`EVT_18`):** In `REE/master-ticker.lua`, event `EVT_18` simulates an acoustic transient detection during the Task Force's transit. If triggered and rolled as hostile (50% chance), it spawns a submerged contact. To prevent hull duplication with CTFS `ARA Salta`, this contact is treated as an elusive shadowing transient rather than an unbudgeted 4th operational submarine hull.

---

### 2.2 Surface Fleet Combatants & OPVs (Flota de Mar)
*Argentine surface combatants are currently held in mainland waters and ports (Puerto Belgrano, Mar del Plata, Ushuaia), featuring comprehensive Israeli and US weapon system modernizations.*

*   **MEKO 360H2 Destroyers (Ship #3 / #263 / #264) — Multi-Mission Modernization:**
    *   *Units:* ARA *Almirante Brown* (D 10), ARA *La Argentina* (D 11), ARA *Sarandí* (D 13).
    *   *Weapons Modernization:*
        *   **Anti-Ship (ASuW):** MM.40 Exocet box launchers replaced by **IAI Sea Breaker** 5th-generation autonomous precision strike missiles (300 km / 160 NM standoff range, multi-spectral IIR/AI seeker, Weapon `#4327`).
        *   **Air Defense (AAW):** Legacy Albatros / Aspide SAM launcher replaced by a **Rafael C-Dome** Vertical Launch System (navalized Iron Dome / Tamir interceptors, Weapon `#3739`, Mount `#3291`).
        *   **Close-In Defense (CIWS):** Upgraded with an 11-cell **Mk15 Mod 31 SeaRAM** autonomous launcher system (Weapon `#623` / `#4634`) providing autonomous terminal defense against supersonic and sea-skimming anti-ship missiles.
    *   *Committed:* **0**.
    *   *Unallocated:* **3 Hulls (100% Available)**.
*   **MEKO 140A16 Corvettes (Ship #4 / #1136) — ASuW & Point Defense Modernization:**
    *   *Units:* ARA *Espora* (P 41), ARA *Rosales* (P 42), ARA *Spiro* (P 43), ARA *Parker* (P 44), ARA *Robinson* (P 45), ARA *Gómez Roca* (P 46).
    *   *Weapons Modernization:*
        *   **Anti-Ship (ASuW):** SSM launchers refitted with **RGM-84L Harpoon Block II** missiles (GPS/inertial guidance + active radar, coastal and littoral land-attack capable, Weapon `#589`).
        *   **Air Defense (AAW):** Air defense fully managed by **two Mk15 SeaRAM** systems (dual forward/aft or beam coverage, 11-cell RAM Block 2 missiles with autonomous FLIR/radar guidance, Weapon `#623` / `#2559`).
    *   *Committed:* **0**.
    *   *Unallocated:* **6 Hulls (100% Available)**.
*   **Bouchard-Class Offshore Patrol Vessels (Gowind 1000, Ship #3533 / #3734) — Modular Deck Containers:**
    *   *Units:* ARA *Bouchard* (P 51), ARA *Piedrabuena* (P 52), ARA *Almirante Storni* (P 53), ARA *Contraalmirante Cordero* (P 54).
    *   *Modular Containerized Upgrades:* Two standard ISO shipping containers dropped onto the aft deck/flight apron:
        *   **Container 1 (ASuW Strike):** Containerized quad **IAI Sea Breaker** launcher module (stand-off anti-ship strike up to 300 km).
        *   **Container 2 (Air Defense):** Containerized **Rafael C-Dome** modular firing unit (MFU) providing local area air defense and drone/missile interception.
    *   *Committed:* **0**.
    *   *Unallocated:* **4 Hulls (100% Available)**.

### 2.2.1 Littoral Patrol & Fast Attack Craft (Área Naval Austral / Ushuaia)
*   **Intrépida-Class Fast Attack Craft (TNC-45, Ship #23 / #1216):**
    *   *Units:* ARA *Intrépida* (P 85), ARA *Indómita* (P 86).
    *   *Weapons Modernization:* Exocet MM.38 launchers removed and replaced by **Gabriel V** advanced sea-skimming anti-ship missiles (active radar + optical seeker, 200+ km range, electronic counter-countermeasures, Weapon `#3648`).
    *   *Committed:* **2 Hulls (CTFS 5 pts Delay)** deployed to southern entrance of Falkland Sound on active patrol mission **`FAC PATROL`**.
    *   *Unallocated:* **0 Hulls (100% Fully Committed)**.
*   **Baradero-Class Fast Patrol Craft (Dabur-Class, Ship #743 / #565):**
    *   *Units:* ARA *Baradero* (P 61), ARA *Barranqueras* (P 62), ARA *Clorinda* (P 63), ARA *Concepción del Uruguay* (P 64).
    *   *Weapons Modernization:* Refitted with **Rafael Spike-ER** naval pedestal mounts (8 km precision electro-optical fire-and-forget/NLOS missile system, Weapon `#546` / `#1814` / `#2376`) for precision interdiction of landing craft, RHIBs, and coastal outposts.
    *   *Committed:* **0**.
    *   *Unallocated:* **4 Hulls (100% Available)**.

### 2.2.2 Fleet Auxiliaries & Drone Mothership
*   **Fleet Replenishment Oiler ARA *Patagonia* (B 1, Durance-Class, Ship #3665):**
    *   *Role:* Underway replenishment of fuel, ordnance, and aviation provisions for ARA surface action groups.
    *   *Defensive Modernization:* Outfitted with **two Mk15 SeaRAM** close-in weapon systems for autonomous self-defense against anti-ship missiles and drone swarms.
    *   *Committed:* **0**.
    *   *Unallocated:* **1 Hull (100% Available)**.
*   **Cargo Transport / Drone Carrier ARA *Canal Beagle* (B 3, Costa Sur-Class, Ship #2704):**
    *   *Role:* Converted cargo transport modified into a covert **long-range drone mothership / launch platform**.
    *   *Operational Profile:* Configured with pneumatic catapults / RATO rails on cargo deck hatches to launch long-range reconnaissance UAVs and loitering munitions toward the Falklands Approaches and UK carrier task force axes.
    *   *Committed:* **1 Hull (CTFS 25 pts Delay)** deployed 50 NM south of Sea Lion Island (`-53.1500, -59.0000`) on standing patrol mission **`BEAGLE PATROL`**.
    *   *Unallocated:* **0 Hulls (100% Fully Committed)**.

> **Design Note:** Surface combatants (MEKO destroyers and corvettes) are currently retained in mainland ports (Puerto Belgrano) to avoid early British SSN interdiction, while the *Canal Beagle* drone carrier and *Intrépida* FACs are committed forward via CTFS delay triggers.

---

### 2.3 Coastal Anti-Ship Missiles (ASuW Batteries)
*Truck-mounted land-based Exocet and Sea Breaker coastal defense launchers guarding critical naval chokepoints.*

*   **Coastal Exocet SSM Battery (MM.40 Blk III, DBID #4532 / #1677):**
    *   *Committed (Static):* 1 Battery deployed at Fanning Head (`-51.4653, -59.1361`) at 30+ pts to interdict the northern entrance of Falkland Sound.
    *   *Committed (Dynamic):* Pop-up ambush batteries spawned by GCE `counter-offensive.lua` when UK forces contest coastal zones.
    *   *Unallocated:* **2 Batteries** (Potential candidates: Cape Pembroke near Stanley, or Fox Bay overlooking Falkland Sound South).
*   **Coastal SSM Battery: IAI Sea Breaker / Blue Spear (5th-Gen Autonomous ASuW, DBID #3416):**
    *   *Technology Profile:* 5th-generation autonomous precision strike missile system (300 km / 160 NM standoff range, advanced multi-spectral IIR/AI seeker, sea-skimming, immune to electronic countermeasures).
    *   *Total Pool:* **10 Batteries**.
    *   *Committed (CTFS 35 pts Delay - 3 Batteries):*
        *   **Sea Lion Island (`-52.4874, -59.8213`):** Interdicting southern maritime approaches.
        *   **Pebble Island (`-51.3299, -60.1439`):** Interdicting northwestern littoral approaches.
        *   **Mount Low (`-51.9339, -57.8009`):** Overlooking eastern approaches to Berkeley Sound and Port William.
    *   *Unallocated:* **7 Batteries (100% Available for mainland coastal defense or further island fortresses)**.

---

### 2.4 Naval Mine Warfare
*Offensive and defensive bottom minefields laid in littoral approaches, choke points, and sound entrances.*

*   **MDM-5 Naval Bottom Mines (DBID #3406):**
    *   *Total Force Pool:* **90 Mines**.
    *   *Committed Baseline (45 Mines / Day 0):*
        *   **San Carlos & Falkland Sound Approaches:** 15x Mines in a 2.0 NM radius covering western amphibious approaches.
        *   **Berkeley Sound Entrance:** 15x Mines in a 2.0 NM radius covering eastern approaches to Green Patch.
        *   **Salvador & Teal Inlet Strait:** 15x Mines in a 2.0 NM radius covering northern maritime inlets.
    *   *Committed via Escalation (45 Mines):*
        *   **40 pts delay (+200 hrs):** 15x Mines laid across Cow Bay & Volunteer Bay approaches.
        *   **65 pts delay (+325 hrs):** 15x Mines laid across Fox Bay and Port Howard entrances.
        *   **85 pts delay (+425 hrs):** 15x Mines laid across both northern and southern ends of Falkland Sound.
    *   *Remaining Unallocated:* **0 Mines (100% Fully Allocated)**.

---

### 2.5 Naval Aviation (Comando de Aviación Naval - COAN)
*   **Super Étendard M (COAN Strike, DBID #1828 / #3925):**
    *   *Total Force Pool:* 4 - 6 Airframes (Escuadrilla Aeronaval de Caza y Ataque).
    *   *Committed Forces:* **0 Airframes** *(None currently deployed or scripted)*.
    *   *Remaining Unallocated:* **4 - 6 Airframes (100% Available)**.
    *   *Recommended Use:* High-threat Anti-Surface Warfare (ASuW) strike packages launching from Base Aeronaval Almirante Quijada (Rio Grande) with AM.39 Exocet Blk II (Loadout `#3558`) when UK surface combatants are detected.
*   **P-3B Orion TAC/NAV MOD (Long-Range Maritime Patrol & ASW, DBID #4357):**
    *   *Total Pool:* 4 airframes (ex-Royal Norwegian Air Force).
    *   *Committed:* **0**.
    *   *Unallocated:* **4 airframes** for wide-area ocean surveillance, shadowing the UK Task Force, or ASW prosecution (Loadout `#5397` ASW / `#15287` Surveillance).
*   **TC-12B Huron / B-200 Cormoran (Maritime Surveillance & Tactical Recon, DBID #7260):**
    *   *Total Pool:* 4 airframes (Escuadrilla Aeronaval de Vigilancia Marítima).
    *   *Committed (Dynamic):* 1 airframe spawned dynamically by REE `master-ticker.lua` (`EVT_22` with loadout `#33878`) tracking the UK Carrier Task Group 140 NM to the south.
    *   *Unallocated:* **3 airframes** available for mainland coastal surveillance.

---

## 3. Air & Strategic Air Defense Forces (Fuerza Aérea Argentina - FAA & IADS)

### 3.1 F-16AM/BM Falcon MLU (Fuerza Aérea Argentina)
*Acquired in the mid-2020s, featuring modernized radar, Link-16 datalink, and AIM-120 AMRAAM / AIM-9X capabilities (DBID `#7227`).*

*   **Total Force Pool:** 24 Airframes (1 Squadron / 2 Flights).
*   **Committed Airframes (14 of 24):**
    *   **8x F-16AM/BM (Baseline Forward Squadron):**
        *   **Allocation:** Baseline Force (0 pts / Day 0).
        *   **Stationed:** Mount Pleasant Airport (`-51.8220, -58.4460`).
        *   **Role:** Primary forward air defense, QRA scrambles, and air superiority umbrella over the islands.
    *   **2x F-16AM (Air-to-Air CAP):**
        *   **Allocation:** Escalation Phase 1 (20+ pts / +100 hrs delay).
        *   **Names:** `ARG F-16AM CAP #1`, `ARG F-16AM CAP #2`.
        *   **Stationed:** Mount Pleasant Airport (`-51.8220, -58.4460`).
        *   **Loadout:** DBID `#33847` (AIM-120 AMRAAM + AIM-9 Sidewinder, Long-Range CAP).
    *   **4x F-16AM (Forward Strike Flight):**
        *   **Allocation:** Escalation Phase 4 (80+ pts / +400 hrs delay).
        *   **Names:** `ARG F-16AM Strike Flight #1` through `#4`.
        *   **Stationed:** Mount Pleasant Airport (`-51.8220, -58.4460`).
        *   **Loadout:** DBID `#33848` (Precision Air-to-Ground / Stand-off Strike).
*   **Remaining Unallocated:** **10 Airframes**.
    *   *Recommended Use:* Continental CAP rotations over BAM Río Gallegos / BAN Río Grande, or stand-by Anti-Surface Strike packages targeted at the UK Carrier Strike Group.

---

### 3.2 A-4AR Fightinghawk (Fuerza Aérea Argentina)
*Modernized attack aircraft equipped with ARG-1 radar (APG-66 derivative) for maritime strike and CAS (DBID `#73`).*

*   **Total Force Pool:** ~12 - 16 Operational Airframes.
*   **Committed Forces:**
    *   **Tactical QRA Air Raids:** Dynamically spawned via `GCE/counter-offensive.lua` when the UK achieves >50% control in a tactical sector.
        *   **Unit Name:** `Raid Flight <random>` (DBID `#73`).
        *   **Loadouts:** DBID `#1493` (Mk83 LDGP + Mk82 LDGP, Long-Range Strike) or DBID `#117` (4x 500lb Mk82 LDGP iron bombs, Low-Level Strike).
*   **Remaining Unallocated:** **~10 - 14 Airframes**.
    *   *Recommended Use:* Low-level naval strike sorties or standoff strikes against UK amphibious transports (RFA *Lyme Bay*, STUFT merchants).

---

### 3.3 Strategic & Tactical Aerial Refueling & Support Aviation
*   **KC-135R Stratotanker (Strategic Dual-System Tankers, DBID #3949 / #1692):** 2 airframes.
    *   *Committed:* **0**.
    *   *Unallocated:* **2 airframes** equipped with Loadout `#19805` (Wing Drogue & Centerline Boom). Dual-capable: centerline flying boom refuels FAA F-16AM fighters, while wingtip hose-and-drogues refuel COAN Super Étendards and FAA A-4AR Fightinghawks on the same mission.
*   **KC-130H Hercules (Tactical Tankers, DBID #474):** 2 airframes.
    *   *Committed:* **0**.
    *   *Unallocated:* **2 airframes** for probe-and-drogue refueling extending A-4AR and Super Étendard strike aircraft range.
*   **Learjet 35A/S (SIGINT / Photo Recon, DBID #2168):** 2 airframes.
    *   *Committed:* **0**.
    *   *Unallocated:* **2 airframes** equipped with Loadout `#3350` (Maritime Surveillance / Photo Recon / ELINT).

---

### 3.4 Long-Range Strategic Air Defense: MIM-104 Patriot (PAC-2 "Yahalom", Ex-Israel) & AN/TPS-77 Radar
*Acquired from Israeli Air Force (IAF) reserves, the MIM-104 "Yahalom" (Diamond) represents an upgraded PAC-2 GEM+ system delivering high-altitude ballistic, cruise missile, and air-breathing threat intercept capabilities.*

*   **SAM Battery: MIM-104 Patriot [PAC-2 "Yahalom" / GEM+] (DBID #1023 / #479):**
    *   *System Configuration:* 1 Full Battery comprising 6x M901 Launching Stations (24x ready-to-fire PAC-2 GEM+ missiles), Engagement Control Station (ECS), and AN/MPQ-53/65 phased-array radar.
    *   *Total Pool:* **1 Battery**.
    *   *Committed:* **1 Battery (Baseline Day 0)**. Deployed at Mount Pleasant Airport (`-51.8220, -58.4460`) establishing a 70 NM high-altitude anti-air dome over East Falkland.
    *   *Remaining Unallocated:* **0 Batteries (100% Deployed)**.
*   **Radar: AN/TPS-77 3D Long-Range Air Search Radar (DBID #1349, Ex-Greece):**
    *   *Total Pool:* 1 Radar Station (Transportable L-band Active Electronically Scanned Array, 250 NM instrumented detection range).
    *   *Committed:* **1 Radar (Baseline Day 0)**. Emplaced at Mount Pleasant providing long-range early warning against incoming RAF Storm Shadow and F-35B stealth strike packages.
    *   *Remaining Unallocated:* **0 Radars (100% Deployed)**.

---

### 3.5 Medium-Range Theater Air Defense: HAWK XXI SAM Batteries (Ex-Greece Acquisition)
*Modernized HAWK XXI (I-HAWK Phase III/XXI) surface-to-air missile systems acquired second-hand from the Hellenic Armed Forces to establish a dense, layered theater air defense network.*

*   **HAWK XXI SAM Batteries (MIM-23B / MIM-23K, DBID #789 / #790 / #2237):**
    *   *Technology Profile:* Upgraded HAWK XXI standard integrating modern digital Fire Distribution Centers (FDC), 3D phased-array radar tracking (MPQ-64 Sentinel derivative), High-Mobility Electro-Optical Sensors (HEOS), and MIM-23K/L blast-fragmentation missiles specifically optimized for low-altitude cruise missiles, fast jets, and precision-guided munitions (45 km / 25 NM effective engagement envelope).
    *   *Total Pool:* **7 Batteries** (~21 triple-rail M192 launchers, 63+ ready missiles + reloads).
    *   *Committed (5 Batteries / Baseline Day 0):* 
        *   **Mount Pleasant Airport:** 1x Battery defending the runway and logistics hub.
        *   **Stanley:** 1x Battery defending the capital and harbor approaches.
        *   **Port Howard:** 1x Battery controlling the northern Falkland Sound choke.
        *   **BAM Río Gallegos:** 1x Battery defending the primary FAA mainland strike base.
        *   **BAN Río Grande:** 1x Battery defending the COAN naval aviation base.
    *   *Remaining Unallocated:* **2 Batteries (Available for mainland defense reserves or Goose Green/Fox Bay)**.

---

### 3.6 Theater & Point Air Defense (SPYDER SAM Systems)
*Modernized Integrated Air Defense System (IADS) deployed to fortify the islands against British air superiority.*

*   **SPYDER-SR SAM Battery (Python-5 / Derby, DBID #3010):**
    *   *Committed (1):* Escalation 10+ pts at Stanley Canopus (`-51.6894, -57.7833`).
    *   *Unallocated:* **1 Battery** (Available for Mount Pleasant defense).
*   **SPYDER-MR SAM Battery (Extended Range Derby, DBID #4037):**
    *   *Committed (2):* 
        *   **CTFS 45 pts:** Goose Green isthmus (`-51.8280, -58.9720`).
        *   **CTFS 60 pts:** Stanley Tumbledown (`-51.6969, -57.9631`).
    *   *Unallocated:* **0 Batteries (100% Fully Committed)**.

---

### 3.7 Mount Pleasant Forward Air Wing (Light Attack, Helicopters & SAR)
*Tactical aviation element based at Mount Pleasant Airport (Baseline Day 0) to provide close air support, tactical air assault, medevac, and combat search-and-rescue.*

*   **IA-58 Pucará Fénix / EMB-312 Tucano (Light Attack / COIN, DBID #142 / #6100):**
    *   *Total Pool:* **12 Airframes**.
    *   *Committed:* **4 Airframes (Baseline Day 0)** forward deployed at Mount Pleasant for armed reconnaissance, border patrol, forward air control, and low-altitude CAS.
        *   *Pucará Loadout:* DBID `#24857` (125kg GPB, HYDRA 70mm Rockets, Hi-Lo-Hi Strike).
        *   *Tucano Loadout:* DBID `#32145` (7.62mm Gun Pods).
    *   *Unallocated:* **8 Airframes** (Mainland reserve).
*   **Bell 412EP Utility Helicopters (DBID #2225 / #4964):**
    *   *Total Pool:* **8 Airframes**.
    *   *Committed:* **4 Airframes (Baseline Day 0)** at Mount Pleasant for rapid tactical movement of reconnaissance teams, airmobile mortars, and casualty evacuation (Loadout `#1212` Cargo, 1.5 tons / `#1254` SAR).
    *   *Unallocated:* **4 Airframes**.
*   **UH-1H Huey II Transport Helicopters (DBID #6309 / #8341):**
    *   *Total Pool:* **8 Airframes**.
    *   *Committed:* **4 Airframes (Baseline Day 0)** at Mount Pleasant for squad-level tactical air assault and heavy supply lifting (Loadout `#28475` Cargo, 1.5 tons).
    *   *Unallocated:* **4 Airframes**.
*   **Search-and-Rescue (SAR) Airframes (Bell 412EP, DBID #2225):**
    *   *Total Pool:* **4 Airframes**.
    *   *Committed:* **2 Airframes (Baseline Day 0)** on 24/7 alert at Mount Pleasant for downed pilot extraction and maritime rescue across the Falklands coastal waters (Loadout `#1254` Search And Rescue).
    *   *Unallocated:* **2 Airframes**.

---

## 4. Land Warfare & Ground Maneuver Forces (Ejército Argentino - EA & IMARA)

### 4.1 Heavy Self-Propelled Artillery (EA Artillery Regiment)
*Major indirect fire assets in the scenario pool ready for tactical placement or GCE integration.*

*   **155mm/39 M109A5 Self-Propelled Howitzers (DBID #408 Vehicle / #2929 Battery):**
    *   *Total Pool:* **76 Guns** (~12 batteries of 6 howitzers each, plus 4 reserve pieces).
    *   *Committed:* **9 Guns (Dynamic Reserve - CTFS 90 pts Delay)** allocated into the GCE reserve pool (3 guns per inland sector: `ZONE_MT_KENT`, `ZONE_GOOSE_GREEN`, `ZONE_PLEASANT`).
    *   *Unallocated:* **67 Guns (Tactical Mainland Reserve Regiment)**.
    *   *Tactical Role:* Long-range indirect fire support (up to 30 km with rocket-assisted projectiles). Capable of devastating British beachheads and providing heavy counter-battery fires against Royal Artillery L118 light guns.

---

### 4.2 Mechanized Armor Brigade (Stryker 8x8 Family)
*Full mechanized maneuver force for high-speed mobility across island roads and terrain.*

*   **Stryker 8x8 Armored Combat Vehicle Family (DBID #81 / #89 / #91 / #93):**
    *   *Total Pool:* **207 Vehicles** (Full Mechanized Infantry Brigade equivalent):
        *   **M1126 Stryker ICV** (Infantry Carrier Vehicle, DBID `#81`, Platoon `#1899`): Troop transport carrying mechanized infantry squads.
        *   **M1128 Stryker MGS** (Mobile Gun System 105mm, DBID `#89`): Direct-fire bunker-busting and light armor destruction.
        *   **M1129 Stryker MC** (120mm Mortar Carrier, DBID `#91`): High-angle battalion mortar support.
        *   **M1134 Stryker ATGM** (TOW-2B Anti-Tank Guided Missile, DBID `#93`): Long-range anti-armor overwatch.
    *   *Committed:* **0**.
    *   *Unallocated:* **207 Vehicles (100% Available)**.
    *   *Tactical Role:* High-speed wheeled mobility across the Darwin-Goose Green isthmus and the Stanley-Mount Pleasant roadway corridor, capable of rapid counter-attacks against British airmobile insertions.

---

### 4.3 Tactical Anti-Armor Guided Missiles
*   **Rafael Spike ER Anti-Tank Guided Missiles (DBID #3507 Platoon / #1814 Weapon):**
    *   *Total Pool:* **20 Launchers / Teams** (8 km range, fiber-optic / RF datalink, non-line-of-sight and fire-and-forget capabilities).
    *   *Committed:* **16 Launchers (Dynamic Reserve - CTFS 45 pts Delay)** allocated into the GCE reserve pool (2 launchers per coastal zone across 8 coastal sectors: San Carlos, Bluff Cove, Falkland Sound, Port Howard, Fox Bay, Teal Inlet, Pebble Island, Stanley).
    *   *Unallocated:* **4 Launchers (Tactical Island Reserve)**.
    *   *Tactical Role:* Concealed in rocky outcrops along Mt Kent, Two Sisters, and Mt Harriet to engage British armor, landing craft, and utility helicopters at extreme standoff ranges.

---

### 4.4 Tactical Air Assault & Transport Helicopters
*   **UH-60L Black Hawk (Tactical Transport & Air Assault Helos, DBID #260 / #2952):**
    *   *Total Pool:* **4 airframes** (Ejército Argentino / Aviación de Ejército).
    *   *Committed:* **0**.
    *   *Unallocated:* **4 airframes (100% Available)**.
    *   *Tactical Role:* Rapid tactical insertion of special forces, casualty evacuation, or airmobile mortar/Spike teams between Mount Pleasant and the front lines.

---

### 4.5 Tactical Air Defense / VSHORAD & AAA
*   **RBS 70 NG MANPADS (Laser-Beam Riding VSHORAD, DBID #3913):**
    *   *Total Pool:* **30+ Sections / Teams**.
    *   *Committed:* **25 Sections**:
        *   **11 Sections (Dynamic Reserve - CTFS 55 pts Delay):** 1 section per zone reserve pool across all 11 zones.
        *   **14 Sections (Static Point Defense - CTFS 95 pts Delay):** 2 sections each at Stanley Port, Mount Stanley, Stanley Airport, Goose Green, Port Howard, Fox Bay, and Fitzroy.
    *   *Unallocated:* **5+ Sections** for pre-placement in key mountain valleys.
*   **40mm/70 Bofors AAA / SPAAG (DBID #3613 / #916):**
    *   *Total Pool:* **24 - 30 Guns**.
    *   *Committed:* **22 Guns (Dynamic Reserve - CTFS 55 pts Delay)** allocated into the GCE reserve pool (2 guns per zone across all 11 zones).
    *   *Unallocated:* **2 - 8 Guns (Tactical Reserve)**.
*   **35mm Oerlikon GDF Twin Cannons / Skyguard Radar (DBID #1871):**
    *   *Committed:* **0**.
    *   *Unallocated:* **4 - 8 Sections** for point defense around Stanley Airfield and Mount Pleasant runways.

---

### 4.6 Island Ground Garrison & GCE Combat Power
*In the Ground Control Engine (GCE), physical troops dropped on the island are converted into abstract Combat Power (CP).*

*   **Initial Baseline Garrison CP (~5,400 CP distributed across 11 strategic zones):**
    *   `ZONE_STANLEY`: 1,200 CP (Capital stronghold, entrenched brigade)
    *   `ZONE_PLEASANT`: 1,000 CP (Major airbase defense)
    *   `ZONE_GOOSE_GREEN`: 600 CP (Central isthmus garrison)
    *   `ZONE_FOX_BAY`: 500 CP (West Falkland garrison)
    *   `ZONE_PORT_HOWARD`: 500 CP (West Falkland garrison)
    *   `ZONE_MT_KENT`: 400 CP (High-ground radar and observation)
    *   `ZONE_SAN_CARLOS`: 300 CP (Initial coastal screening force)
    *   `ZONE_BLUFF_COVE`: 300 CP (East Falkland southern approach)
    *   `ZONE_TEAL_INLET`: 200 CP (Secondary settlement)
    *   `ZONE_PEBBLE_ISLAND`: 200 CP (Airstrip and surveillance outpost)
    *   `ZONE_FALKLAND_SOUND`: 200 CP (Littoral observation)
*   **Dynamic Ground Reinforcements:**
    *   *Counter-Attack Injections:* +150 ARG CP injected dynamically into a contested zone whenever GCE Script 5 triggers.
    *   *Side Proficiency Upgrades:*
        *   `50 pts`: Entire Argentine side upgraded to **Veteran**.
        *   `99 pts`: Entire Argentine side upgraded to **Ace**.

---

## 5. Allocation Action Checklist for Scenario Builder

When designing new events or populating mainland airbases and uncommitted reserves, refer to this remaining unallocated pool:

- [ ] **Mainland Airbase Population:** Place remaining 10x F-16AMs, 4-6x Super Étendards, 2x KC-135R tankers, and 2x KC-130H tankers at BAM Río Gallegos and BAN Río Grande.
- [ ] **Modernized Surface Action Group Sortie:** Pre-stage or script an optional high-threat sortie for modernized MEKO 360 destroyers (IAI Sea Breaker + C-Dome + SeaRAM), MEKO 140 corvettes (Harpoon Block II + 2x SeaRAM), and Bouchard OPVs (modular Sea Breaker + C-Dome containers).
- [ ] **Littoral Ambush Reserves:** Deploy the 4x *Baradero*-class patrol craft (Spike-ER) to ambush British landing craft in Sound or Bay approaches.
- [ ] **Fleet Replenishment Support (ARA Patagonia):** Emplace or script underway refueling routes for *Patagonia* protected by dual Mk15 SeaRAM systems.
- [ ] **Remaining Coastal Sea Breakers:** Position remaining 7x IAI Sea Breaker batteries across mainland coast (Rio Grande, Rio Gallegos) or additional island promontories.
- [ ] **Mechanized Brigade Maneuver (Strykers & Remaining M109s):** Deploy the 207x Strykers and remaining 67x M109 howitzers in mainland tactical reserves or pre-position for a second wave.
- [ ] **Tactical Helo Mobility (UH-60L):** Base the 4x UH-60L Black Hawks at Mount Pleasant or Goose Green for rapid reaction team deployments.
- [ ] **Maritime Shadowing:** Create a P-3C Orion maritime surveillance patrol covering the 200 NM perimeter around the Falklands.
