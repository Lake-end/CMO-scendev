# Scenario 2 ORBAT: *Breaking Through the Gap*

> **Scenario Start:** October 10, 2028, 08:00 UTC (`DB3K v520`, war outbreak at 08:12 UTC)  
> **Theater:** High North, Norwegian Sea, Iceland–Faroes–UK (GIUK) Gap & Denmark Strait  
> **Sides:** `UK / JEF / NATO` (Player), `Russia` (Red Northern Fleet & LRA), `Neutral` / `Nature` (`NSAP`)  
> **Reference Document:** [02-breaking-through-the-gap-reference.md](../Reference%20files/02-breaking-through-the-gap-reference.md)

This document defines the working **Order of Battle** for Scenario 2 (*Breaking Through the Gap*) using verified **`DB3K v520`** database IDs. Emerging late-2028 platforms without an exact native DB3K entry are marked `proxy`.

---

## Strategic Posture & Force Context

* **UK / JEF / European NATO (`UK / JEF / NATO`):** War begins while the US has exited NATO and Russia launches simultaneous shocks against Finland, Sweden (Gotland), the Baltics, and a Canadian Atlantic convoy. To fix European navies in the Atlantic, Russia launches a *Bismarck*-style SAG + submarine breakout through the GIUK Gap alongside stand-off strikes on Keflavik, Iceland/Faroes radars, and a North Sea SIGINT station.
  * **Exposed High North QE CSG:** `HMS Queen Elizabeth` starts dangerously far north off Norway with only a peacetime escort and a **reduced embarked air wing** (most `F-35B`s dispersed ashore for ACE). It must execute a fighting retreat southwest toward UK air cover.
  * **`SNMG1` in the GIUK Gap:** Standing NATO Maritime Group 1 (`SNMG1`, composed of European NATO destroyers/frigates) provides the forward multinational screening/delaying force in the Gap.
  * **Resource Reality:** Player lacks enough assets to save Keflavik/radars, sink the entire SAG, or stop all submarines.
* **Russia (`Russia`):** Northern Fleet commits a high-profile SAG flagship group + 5–7 tactical submarines (adjusted by Scenario 1 *Yasen-M* continuity) + LRA raids to blind northern sensors and force open the Atlantic corridor.

---

## 1. UK / JEF / European NATO (`UK / JEF / NATO`)

### 1A. Exposed High North Carrier Strike Group (QE CSG)

| Domain | Platform / Unit | Role | Qty | Starting Area | Key Weapons / Sensors / Notes | DB3K v520 DBID |
| :--- | :--- | :--- | :---: | :--- | :--- | :--- |
| **Carrier** | **HMS Queen Elizabeth** (`R 08`) | STOVL Fleet Carrier (Flagship) | **1** | Norwegian Sea (Exposed High North) | Must fight back toward Scottish air cover; hosts reduced peacetime air wing below | `1008` |
| **Escort (AAW)** | **Type 45 Batch 2** (`HMS Dragon` / *Daring*) | Fleet Air Defence Destroyer | **1** | QE CSG Screen | Sampson + Sea Viper/CAMM + NSM; primary CSG defense vs. *Zircon* / *Kinzhal* / LRA | `5238` |
| **Escort (ASW)** | **Type 26 City-class** (`HMS Glasgow`) | Specialist ASW Frigate | **1** | QE CSG Screen | CAPTAS-4 VDS/towed sonar, Sea Ceptor | `2514` |
| **Escort (ASW)** | **Type 23 Duke-class** (NSM Upgrade) | ASW Frigate | **1** | QE CSG Screen | Type 2087 towed array, Sea Ceptor, NSM | `4131` |
| **Logistics** | **Tide-class MARS AOR** (`RFA Tidespring`) | Fast Fleet Tanker | **1** | QE CSG Train | Supports CSG high-speed southwest sprint | `2581` |
| **Subsurface** | **Astute-class SSN** (`HMS Astute`) | Direct Support SSN | **1** | Ahead of QE CSG | Spearfish, Tomahawk (if authorized); forward ASW/ASuW screen | `725` |
| **Embarked Air** | **F-35B Lightning II** (`Block 4` / `GBU-53`) | Fleet DCA (Reduced Peacetime Wing) | **8–10** | Embarked on `HMS Queen Elizabeth` | Remainder of air wing dispersed ashore under ACE; Meteor / AIM-120D / AMRAAM-focused DCA | `6968` / `8268` |
| **Embarked Helos** | **Merlin HM.2** & **Merlin ASaC.5** | Embarked ASW & Crowsnest AEW | **6** | Embarked on CSG Ships | 4x `Merlin HM.2` ASW (`3336`) + 2x `Merlin ASaC.5 Crowsnest` (`4110`) | `3336` (x4), `4110` (x2) |

### 1B. Standing NATO Maritime Group 1 (`SNMG1` — Forward GIUK Flotilla)

| Nation | Platform / Unit | Role | Qty | Deployment | Key Weapons / Sensors / Notes | DB3K v520 DBID |
| :--- | :--- | :--- | :---: | :--- | :--- | :--- |
| **Netherlands** | **De Zeven Provinciën-class** (Mod Refit) | AAW / BMD Frigate (`SNMG1` Flagship) | **1** | Iceland–Faroes Gap | SMART-L / APAR BMD capability, SM-2 / ESSM, NSM; +1x `NH90 NFH` (`656`) | `4339` |
| **Denmark** | **Iver Huitfeldt-class** (`F 361`) | Area AAW Frigate | **1** | Faroes–Scotland / Gap Screen | APAR, SM-2, ESSM, NSM; +1x `MH-60R` (`6682`) | `5235` |
| **Denmark** | **Absalon-class** (`F 341`, Reclassified ASW) | ASW Frigate | **1** | Denmark Strait / Gap Screen | Towed-array upgrade, NSM, +1x `MH-60R` (`6682`) | `4357` |
| **Norway** | **Fridtjof Nansen-class** (`F 310`) | Aegis Multi-Role / ASW Frigate | **1** | Eastern GIUK / Norwegian Sea | SPY-1F, ESSM, NSM, Sting Ray; +1x `MH-60R` (`6683`) | `1875` |
| **Germany** | **F124 Sachsen** (or **F123B Brandenburg MLU**) | AAW / ASW Frigate | **1** | GIUK Screen | SMART-L / APAR + SM-2 (`4510`) or ASW-focused `F123B` (`4441`) + `NH90 Sea Tiger` (`5641`) | `4510` / `4441` |
| **France** *(opt.)* | **Aquitaine-class FREMM ASW** (`D 650`) | Specialist ASW Frigate | **0–1** | Western GIUK Approaches | CAPTAS-4, MU90, Aster 15/30, Exocet Blk IIIC; +1x `NH90 Caiman Marine` (`4229`) | `4887` |
| **Denmark (Local)** | **Thetis-class Patrol Vessel** (`F 357`) | Greenland / Faroes Patrol | **1–2** | Greenland / Faroes Littoral | Limited warfighting; fishery/radar picket + `MH-60R` (`6682`) | `5211` |

### 1C. GIUK Barrier Air, ISR & Doomed Northern Sensor Nodes

| Domain | Platform / Facility | Role | Qty | Bases / Locations | Key Weapons / Sensors / Notes | DB3K v520 DBID |
| :--- | :--- | :--- | :---: | :--- | :--- | :--- |
| **MPA** | **Poseidon MRA.1 / P-8A** (UK, NOR, GER) | Theatre ASW & ASuW | **8** | `Keflavik` (2, exposed at start), `Lossiemouth` (3), `Aldergrove` (1), `Evenes` (2 NOR) | Must divert Keflavik airframes if they survive opening salvo; Harpoon, Mk54, sonobuoys | `4940` (UK), `4709` (NOR), `5097` (GER) |
| **Uncrewed ASW** | **MQ-9B Protector RG.1 / SeaGuardian** | Sonobuoy Barrier & Surface ISR | **4** | `RAF Waddington` / GIUK Orbits | Extends Atlantic Bastion sonobuoy fields (`8036` ASW payload `proxy`) | `8282` / `8036` *(proxy)* |
| **AEW&C** | **Wedgetail AEW.1 (`E-7A`)** & **NATO `E-3A`** | Airborne Battle Management | **4** | `Lossiemouth` / Geilenkirchen → GIUK Orbits | 2x UK `E-7A` (`4941`) + 2x NATO `E-3A` (`1626`); critical to marshal retreating CSG | `4941` (x2), `1626` (x2) |
| **Strategic ISR** | **RC-135W Rivet Joint** & **ME-11B HADES** | SIGINT / ELINT / MMTI | **2** | `RAF Waddington` | 1x `Rivet Joint` (`5834`) + 1x `HADES` (`8404` `proxy`); tracks SAG & sub comms after radars fall | `5834`, `8404` *(proxy)* |
| **Tankers** | **Voyager KC.3 [Boom Refueling]** | Dual Boom/Hose Tanker | **5** | `RAF Brize Norton` / `Doncaster Sheffield` | Severe bottleneck servicing Typhoon, P-8A, E-7A, Rivet Joint, and F-35B simultaneously | `8072` |
| **Fighters** | **Typhoon FGR.4** (`P3Ec` / `P4E`) | Southern Umbrella DCA & Strike | **14** | `RAF Lossiemouth` / Northern Scotland | Covers CSG's final retreat corridor + anti-shipping/anti-LRA intercept (`8272` / `7093`) | `8272`, `7093` |
| **Fixed Sites (Doomed)** | **NAS Keflavik**, **Iceland/Faroes Radars**, **North Sea SIGINT** | Northern Air/Sea Warning Nodes | **6+** | Keflavik (4x `AN/FPS-117(V)5`), Faroes (`AN/TPS-77`/`TPY-4`), North Sea Island SIGINT | **Intended to be destroyed** by Russia's opening missile salvo (`956`, `1451`/`4811`, `4611`/`153`) | `956`, `1451`/`4811`, `4611`/`153` |

---

## 2. Russian Federation (`Russia` — Northern Fleet & LRA)

| Domain | Platform / Unit | Role | Qty | Starting Corridor / Base | Key Weapons / Sensors / Notes | DB3K v520 DBID |
| :--- | :--- | :--- | :---: | :--- | :--- | :--- |
| **SAG Flagship** | **Admiral Nakhimov** or **Petr Velikiy** (*Kirov*-class CGN) | Breakout Heavy Cruiser (*Bismarck* Role) | **1** | Norwegian Sea → Denmark Strait / GIUK | Refitted `Orlan` w/ `Zircon`, `Kalibr`, `Oniks`, S-300FM/Poliment-Redut; high-value magnet for NATO forces | `2732` / `3017` |
| **SAG Escorts** | **Admiral Sergey Gorshkov** (`Pr. 2235.0`) | Guided-Missile Frigate | **2** | SAG Screen | `Zircon` hypersonic SSMs, `Kalibr`, `Oniks`, `Poliment-Redut`; heavy punch against CSG & `SNMG1` | `3580` |
| **SAG Escort** | **Marshal Shaposhnikov** (`Udaloy I Upgrade`) | ASW / Strike Destroyer | **1** | SAG Screen | Upgraded w/ `Kalibr`/`Uran` + strong ASW sonar suite | `3207` |
| **SAG Logistics** | **Akademik Pashin** (`Pr. 23130`) | Fleet Replenishment Tanker | **1** | SAG Train | Sustains SAG transit into the North Atlantic | `2605` |
| **Subsurface (SSGN)** | **Kazan** (`Project 08851 Yasen-M`) | Breakout Cruise-Missile Sub | **2** *(+1 if S1 escaped)* | Denmark Strait & Iceland–Faroes Gap | `Zircon` + `Kalibr` + heavy torpedoes; if Scenario 1 boat escaped untracked, spawns further south | `729` |
| **Subsurface (SSN)** | **Akula II** (`Pr. 971M`) & **Sierra II** (`Pr. 945A`) | Hunter-Killer / Barrier Escort | **3** | GIUK Corridors | 2x `Akula II [Kalibr]` (`748`) + 1x `Sierra II` (`267`) screening SAG & hunting CSG/`SNMG1` | `748` (x2), `267` (x1) |
| **Subsurface (SSK)** | **Improved Kilo II** (`Pr. 636.3`) | Quiet Chokepoint Ambush | **1–2** | Faroes–Iceland / Shetland Narrows | Exceptionally quiet battery patrol in chokepoint approaches | `771` |
| **Aviation (LRA)** | **Tu-22M-3M Backfire C** & **Tu-95MSM Bear H** | Anti-Ship & Land-Attack Raid | **20** | Kola Airbases (`Olenegorsk`) | 12–14x `Tu-22M-3M` (`Kh-32` / `Kh-22` vs. CSG & `SNMG1`) + 6x `Tu-95MSM` (`Kh-101` vs. Keflavik/radars) | `7022`, `7023` |
| **Aviation (Strike/Recon)** | **MiG-31K [Kinzhal]**, **Tu-142MZ**, **Il-78M** | Hypersonic ASBM, Maritime Recon & Tankers | **10** | Kola Airbases | 4x `MiG-31K` (`4801`), 2–4x `Tu-142MZ` (`770`), 4x `Il-78M` (`2687`) | `4801`, `770`, `2687` |

---

## 3. Campaign Engine & Subsystem Sync Notes

* **Reads from Scenario 1:** `CAMP_S1_YASEN_STATUS` (determines whether an extra *Yasen-M* starts already south/mid-Gap) and `CAMP_S1_CABLES_DAMAGED`.
* **`NSAP` / `DWE` / `OMG`:** `DWE` enforces North Atlantic storm fronts and flight-deck limits; `NSAP` seeds remaining transatlantic shipping and biologic acoustic clutter; `OMG` drives Red LRA waves, SAG transit, and submarine breakout patrols.
* **Continuity Outputs Written (`CAMP_S2_*` + Unit Snapshots):**
  * `CAMP_S2_SUBS_ESCAPED`: Exact count of Russian submarines reaching the Atlantic breakout zone.
  * `CAMP_S2_CSG_STATUS` + unit snapshots for `HMS Queen Elizabeth`, CSG escorts, and `SNMG1` warships (survival, hull DP, component tiers, ammo, fuel) for Scenario 4 reconstitution & escort relief.
  * `CAMP_S2_SAG_DAMAGE` + surviving Russian SAG hull snapshots.
  * `CAMP_S2_KEFLAVIK_DESTROYED`, `CAMP_S2_RADARS_DESTROYED` (`"true"`).
