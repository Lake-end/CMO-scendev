# Scenario 3 ORBAT: *Battle for Britain*

> **Scenario Start:** October 10, 2028 (`DB3K v520`, simultaneous with / immediately following war outbreak)  
> **Theater:** UK Homeland, SW Approaches, North Sea, Irish Sea & English Channel  
> **Sides:** `UK` (Player), `Russia` (Red Strike & Disguised Drone Motherships), `Neutral` (`NSAP` Civil Air & Shipping), `UNKNOWN3` (`NSAP` Hostile Trojan Vessels)  
> **Reference Document:** [03-battle-for-britain-reference.md](../Reference%20files/03-battle-for-britain-reference.md)

This document defines the working **Order of Battle** and **Target Priority List** for Scenario 3 (*Battle for Britain*) using verified **`DB3K v520`** database IDs. Emerging/custom platforms are marked `proxy`.

---

## Strategic Posture & Force Context

* **United Kingdom (`UK`):** Short-duration (a few hours), high-intensity homeland air and missile defense under surprise attack from unexpected **western, northern, and Channel** axes—bypassing continental NATO buffer states. UK GBAD is meager; RAF fighters, RN warships (at sea and docked), and Army/RN helicopters must all contribute. Because interception capacity is insufficient to stop every missile and drone (`leakers` are inevitable), the player must triage defense according to the weighted **Target Priority List**, then launch Phase 2 counter-strikes/seizures against nearby disguised drone motherships.
* **Russia (`Russia`):** Synchronized Time-on-Target saturation combining ~120–180+ slow stealthy OWA drones from the **3 disguised motherships** (carried forward from Scenario 1), `Kalibr` + `Zircon` missiles from escaped *Yasen-M* submarine(s) (timed ~112 minutes after drone release), and 80–100 `Kh-101` cruise missiles launched by Northern LRA bombers.

---

## 1. United Kingdom (`UK` — All Available Homeland Assets)

| Domain | Platform / Unit | Role | Qty | Bases / Deployment | Key Weapons / Sensors / Notes | DB3K v520 DBID |
| :--- | :--- | :--- | :---: | :--- | :--- | :--- |
| **RAF Fighters** | **Typhoon FGR.4** (`P3Ec, APKWS II`) | Primary C-UAS & Cruise Missile Interceptor | **12** | `RAF Lossiemouth` (6), SW Dispersed FOB (4), `RAF Coningsby` (2) | Loadout: **14x APKWS II** rockets (cheap mass drone kills) + **6x AAMs** (Meteor/ASRAAM for Kalibr/Kh-101) + PIRATE IRST + LITENING | `8272` |
| **RAF Fighters** | **Typhoon FGR.4** (`P4E / ECRS AESA`) | High-End Radar Interceptor | **8** | `RAF Lossiemouth` (4), SW Dispersed FOB (4) | ~1/3 fleet accelerated ECRS AESA radar upgrade; pairs with `8272` in 2-ships to spot stealthy drones/ALCMs | `7093` |
| **RAF Fighters** | **F-35B Lightning II** (`GBU-53` / `AIM-120D`) | Short-Notice Scramble / Phase 2 Mothership Strike | **4–6** | `RAF Marham` | Remaining non-embarked / non-deployed home airframes; AMRAAM/ASRAAM + anti-surface PGMs for Phase 2 | `8268` / `4947` |
| **AEW&C** | **Wedgetail AEW.1 (`E-7A`)** | Raid Battle Management & "Bomb Squad" Control | **1–2** | Northern Scotland Orbit (`Lossiemouth`) | Coordinates dispersed Northern LRA raid intercepts & rear leaker CAP ("Bomb Squad") | `4941` |
| **Tankers** | **Voyager KC.3** (`Boom` / Standard) | Persistent Intercept Cycling ("British Bulldog") | **4–6** | `RAF Brize Norton` / `Doncaster Sheffield` | Critical enabler allowing Typhoons to engage cruise missiles offshore then refuel to hit slower drone waves | `8072` / `4276` |
| **ISR / Maritime** | **Poseidon MRA.1 (`P-8A`)** & **MQ-9B Protector** | Offshore Cueing & Phase 2 Mothership Hunt | **4** | `Lossiemouth` / `Waddington` | 2x `P-8A` (`4940`) + 2x `MQ-9B` (`8282`/`8036`) feeding Digital Targeting Web (`DTW`) | `4940`, `8282`/`8036` |
| **RN (At Sea)** | **Type 45 Batch 2** (`HMS Dragon`) | Forward Atlantic Picket & Hypersonic Defense | **1** | SW Approaches / Celtic Sea | SAMPSON radar feeds DTW Fighter Areas of Responsibility; Sea Viper (Aster 30/15) + CAMM = **only naval `Zircon` defense** | `5238` |
| **RN (Coastal/Pier)** | **Type 45 Batch 1**, **Type 23**, **Type 31** | Docked / Coastal Point Air Defense | **2–3** | `Portsmouth` / `Devonport` / `Clyde` | Warships alongside on piers or in coastal waters contribute Sea Viper / Sea Ceptor against inbound ALCMs/drones | `5239`, `4131`, `3271` |
| **RN (OPV / Seizure)** | **River-class Batch 2 OPV** (`HMS Forth`) | Phase 2 Shadow-Fleet Interdiction / Boarding | **2** | English Channel / SW Approaches | Dispatched after barrage ends to seize/shadow suspected motherships | `2805` |
| **Army / RN Helos** | **Apache AH.Mk.2**, **Wildcat HMA.2**, **Merlin HM.2** | Improvised Drone Hunters & Phase 2 Strike | **16** | Southern/Eastern Army Air Corps & RN Air Stations | 6x `AH-64E` (`4842`, Hellfire/30mm vs. slow drones), 6x `Wildcat` (`4221`, Martlet/gun), 4x `Merlin HM.2` (`3336`) | `4842`, `4221`, `3336` |
| **GBAD** | **Sky Sabre** (`Land Ceptor`) | Medium-Range Area SAM | **2–3 bty** | Key Tier 1 Nodes (`Portsmouth`/`Brize Norton`/`Faslane`) | Very thin homeland GBAD (`3269`); protects only a tiny fraction of UK sites | `3269` |
| **GBAD (SHORAD)** | **Starstreak II** (`Stormer` & `LML`) | Point Defense (Army / RAF Regt) | **4–6 plt** | Selected Airfields / Naval Piers / C2 | Last-ditch defense against leakers (`1722` Stormer, `1720` LML) | `1722`, `1720` |
| **EW Radars** | **UK Air Surveillance Chain** | Early Warning & Ground Picture | **4–6** | `RAF Boulmer` / Coastal (`Type 101`, `TPS-77`, `Fylingdales`) | `Type 101` (`778`), `AN/TPS-77` (`3734`), `Fylingdales BMEWS III` (`1027`) | `778`, `3734`, `1027` |

---

## 2. UK Target Priority List (Player Triage Matrix)

Because UK defenses cannot stop every inbound weapon, Scenario 3 scores target losses using weighted penalty tiers (`[User Doc]`):

| Priority Tier | Target Category | Specific Scenario Targets | DB3K v520 / Facility Notes | Suggested Penalty Weight |
| :---: | :--- | :--- | :--- | :---: |
| **Tier 1 (Critical)** | **Nuclear Deterrent & Fleet Piers** | `HMNB Clyde / Faslane` (*Vanguard* SSBN facilities & docked `S 28` `632`), docked RN warships at `HMNB Portsmouth` & `HMNB Devonport` | Sub pens, piers, docked frigates/destroyers | **Very High** (`-150` to `-250` pts each) |
| **Tier 1 (Critical)** | **Strategic C2 & Intelligence** | `Northwood HQ`, `RAF High Wycombe` bunker, `GCHQ Cheltenham` | Hardened C2/comms bunkers | **High** (`-100` to `-150` pts each) |
| **Tier 1 (Critical)** | **Combat Air MOBs** | `RAF Lossiemouth`, `RAF Coningsby`, `RAF Marham` (hangars, HASs, flightlines, fuel) | Directly drives Scenario 4 sortie carryover | **High** (`-100` pts per major facility) |
| **Tier 2 (Important)** | **Tanker/ISR Hubs, EW Radars & GBAD** | `RAF Brize Norton`, `RAF Waddington`, `Doncaster Sheffield`, `RAF Boulmer`, `Fylingdales`, `Sky Sabre` sites | Erodes air picture & tanker sustainment | **Medium-High** (`-50` to `-80` pts each) |
| **Tier 3 (Civil CNI)** | **Power Grid, Data & Transport** | National Grid substations / power plants, Slough data centres, SW cable landings, `Manchester`/`Stansted`/`Luton` airports *(to be finalized)* | Political & economic shock penalties | **Moderate** (`-20` to `-40` pts each) |

---

## 3. Russian Federation (`Russia`) & Hostile Motherships (`UNKNOWN3`)

| Domain | Platform / Unit | Role | Qty | Launch Sector | Key Weapons / Payload / Notes | DB3K v520 DBID |
| :--- | :--- | :--- | :---: | :--- | :--- | :--- |
| **Trojan Motherships** | **3 Disguised Drone Motherships** *(from S1)* | Mass OWA Drone Launchers | **3** | SW Approaches (1), North of Scotland (1), Channel/North Sea (1) | Commercial tankers/container ships (`275`/`2027`/`2028` via `NSAP`, or `UXV Combatant` `4828` `proxy` for live launch) launching ~40–60 stealthy drones each (`Geran-2`/`Geran-3` `4712`/`4517` munitions/proxy) | `275`/`2027`/`2028` *(or `4828` proxy)* + `4712`/`4517` |
| **Subsurface** | **Kazan** (`Project 08851 Yasen-M`) | Sub-Launched Cruise & Hypersonic Salvo | **1–2** *(from S1/S2)* | West / NW Atlantic Approaches | Fires `3M14 Kalibr` + `3M22 Zircon` **+112 min after drone launch** for synchronized Time-on-Target at South Coast bases, GCHQ & C2; dives to evade post-launch | `729` |
| **Long-Range Aviation** | **Tu-95MSM Bear H** & **Tu-160M Blackjack** | Northern Dispersed ALCM Barrage | **10–12** | Norwegian Sea → North of Scotland | 8x `Tu-95MSM` (`7023`) + 2–4x `Tu-160M` (`7021`) launching **80–100 `Kh-101`** stealth cruise missiles on widely dispersed low-altitude tracks | `7023`, `7021` |
| **Optional Surprise Variant** | **Covert Domestic Container Launchers** | Zero-Warning Pop-Up Drone Strike | **0–3** | Pre-positioned near UK Airports / Power Nodes | Optional ASPA Ch. 4 twist: 3 containers x 40 fast (`200 mph`) pre-programmed drones (`4712`/`4517`) | `4712` / `4517` *(proxy)* |

---

## 4. Campaign Engine & Subsystem Sync Notes

* **Reads from Scenarios 1 & 2:** `CAMP_S1_MOTHERSHIPS_ID_COUNT` (determines whether Blue gets early pre-warning cues on any of the 3 motherships), `CAMP_S1_YASEN_STATUS`, and `CAMP_S2_SUBS_ESCAPED`.
* **`NSAP`:** Manages civil airliner emergency clearances/groundings and merchant traffic concealing the 3 motherships (`UNKNOWN3` hostile transition when drones launch or boarding/inspection occurs).
* **`DWE`:** Sea state & low cloud/mist affect `PIRATE`/`LITENING` visual acquisition and helicopter drone-hunting.
* **Continuity Outputs Written (`CAMP_S3_*` + Unit/Facility Snapshots):**
  * `CAMP_S3_UK_AIR_LOSSES`, `CAMP_S3_UK_NAVAL_LOSSES` (feeds Scenario 4 available RAF/RN force pool).
  * `CAMP_S3_BASE_DAMAGE` (state of `Faslane`, `Portsmouth`, `Devonport`, `Lossiemouth`, `Brize Norton`).
  * `CAMP_S3_MOTHERSHIPS_DESTROYED` (`"0"`..`"3"` — Phase 2 counter-strike outcome).
