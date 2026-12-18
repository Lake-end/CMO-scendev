# Scenario 4 ORBAT: *North of the Bear Gap*

> **Scenario Start:** Mid-October 2028 (`DB3K v520`, **days after war outbreak—not immediately**)  
> **Theater:** Norwegian Sea, Northern Norway (`Evenes` / `Bodø` / `Bardufoss`), Bear Gap & Kola Approaches  
> **Sides:** `UK / JEF / Norway` (Player), `Russia` (Red Northern Fleet, Kola Aviation & `MAD` IADS), `Neutral` / `Nature` (`NSAP`)  
> **Reference Document:** [04-north-of-the-bear-gap-reference.md](../Reference%20files/04-north-of-the-bear-gap-reference.md)

This document defines the working **Order of Battle** for Scenario 4 (*North of the Bear Gap*) using verified **`DB3K v520`** database IDs. Emerging late-2028 platforms without an exact native DB3K entry are marked `proxy`.

---

## Strategic Posture & Force Context

* **UK / JEF / Norway (`UK / JEF / Norway`):** Days after the opening GIUK and UK homeland shocks, NATO/JEF launches a maritime and air counter-offensive into the Norwegian Sea to relieve pressure on Finland, Sweden, and the Nordics. Because of the multi-day interval, the player starts by **reconstituting the CSG (squadrons, munitions, fuel) and relieving battle-damaged escorts**—importing exact surviving hulls, DP damage, and losses from Scenario 2 (*Breaking Through the Gap*, including `SNMG1`) and Scenario 3 (*Battle for Britain*).
* **Russian Federation (`Russia`):** Kola Peninsula and the layered Bastion Defence are heavily fortified behind an integrated A2/AD network managed by the **`MAD` (MANAGER Air Defence)** subsystem (`S-400`, `Bastion-P`, `Iskander-M`, point-defense SAMs, and EW). Russia seeks to defend the Bastion/Kola and sink the advancing CSG.
* **Strict Nuclear Escalation Red Line:** **Strikes against strategic Kola/Bastion targets are strictly forbidden** (see Section 3 Forbidden Sanctuary Table). Only tactical A2/AD (`S-400`, `Iskander-M`, `Bastion-P`) and Northern Fleet tactical forces may be engaged.

---

## 1. UK / JEF / Norway (`UK / JEF / Norway`)

### 1A. Reconstituted Carrier Strike Group & Allied Escort Relief *(Baseline Modified by S2/S3 Campaign Engine)*

| Domain | Platform / Unit | Role | Qty | Deployment / Relief Pool | Key Weapons / Sensors / Notes | DB3K v520 DBID |
| :--- | :--- | :--- | :---: | :--- | :--- | :--- |
| **Carrier** | **HMS Queen Elizabeth** (`R 08`) | Strike Carrier (CSG Flagship) | **1** | Norwegian Sea *(carries S2 DP/repair state)* | Fires/flooding cleared during multi-day interval; re-armed & air wing reinforced up to 18–24 jets | `1008` |
| **Escorts (AAW)** | **Type 45 Batch 2 / Batch 1** (`Dragon` / `Daring`) | Fleet AAW / BMD Destroyer | **2** | CSG Screen / Escort Relief Pool | Sea Viper (Aster 30/15), CAMM, NSM; critical vs. `Zircon`, `Bastion-P` & `Kinzhal` | `5238`, `5239` |
| **Escorts (ASW)** | **Type 26 City** (`Glasgow`) & **Type 23 Duke** | Specialist ASW Frigates | **2–3** | CSG Screen / Escort Relief Pool | CAPTAS-4 / Type 2087 towed array, Sea Ceptor, NSM; drawn from surviving UK pool | `2514`, `4131` |
| **Allied Relief** | **De Zeven Provinciën** (NLD) / **Iver Huitfeldt** (DNK) | Allied AAW / BMD Escort | **1–2** | `SNMG1` / Relief Group | `4339` (SMART-L BMD, SM-2/ESSM) &/or `5235` (SM-2/SM-6/NSM); subject to S2 survival | `4339`, `5235` |
| **Allied Relief** | **Fridtjof Nansen** (NOR) & **Aquitaine FREMM** (FRA) | Allied ASW Escorts | **2** | Norwegian Sea / Relief Group | `1875` (NOR Aegis/Sting Ray/NSM) + `4887` (FRA CAPTAS-4/Aster/MU90) | `1875`, `4887` |
| **Logistics** | **Tide-class AOR**, **RFA Fort Victoria**, **Karel Doorman** | Fleet Replenishment & Rearming | **2–3** | Rear Sustainment / Underway Replenishment | `2581` (`Tidespring`), `406` (`Fort Victoria` stores/munitions), `3887` (NLD JSS) | `2581`, `406`, `3887` |
| **Subsurface** | **Astute-class SSN** (UK) & **Ula / Type 212CD** (NOR) | Forward ASW & Bastion Perimeter Screen | **3** | Bear Gap / Norwegian Sea Screen | 2x `Astute` (`725`) + 1x NOR `Ula` (`303`) or accelerated `Type 212CD` (`741`) | `725`, `303` / `741` |
| **Embarked Air** | **F-35B Lightning II** (`Block 4, Meteor, SPEAR` / `GBU-53`) | Strike, DEAD & Fleet DCA | **18–24** | Embarked on `HMS Queen Elizabeth` | Reinforced via `Voyager` AAR from UK/ACE pools; `SPEAR 3` swarms vs. S-400 & `Meteor`/`AIM-120D` DCA | `6968`, `8268` |
| **Embarked Helos** | **Merlin HM.2** & **Merlin ASaC.5** | Shipborne ASW & AEW | **8–10** | Embarked across CSG & Escorts | `3336` (`Merlin HM.2`) + `4110` (`Crowsnest`) + allied `MH-60R`/`NH90` (`6683`/`656`/`4229`) | `3336`, `4110`, `6683` |

### 1B. Norwegian Air Force, RAF ACE / DEAD Package & Arctic Sustainment

| Domain | Platform / Unit | Role | Qty | Bases / Dispersal Strips | Key Weapons / Sensors / Notes | DB3K v520 DBID |
| :--- | :--- | :--- | :---: | :--- | :--- | :--- |
| **NOR Fighters** | **F-35A Lightning II [C8]** | Northern Norway DCA & Strike/DEAD | **24–30** | `Evenes` / `Bodø` / Dispersed Road Strips | `JSM`, `AIM-120C-8`/`D`, PGMs; backbone of sustained Northern Norway CAPs & tactical strikes | `3326` |
| **RAF ACE Fighters** | **Typhoon FGR.4** (`P4E ECRS` & `P3Ec`) | Scandinavian Road-Strip CAP & E-Scan ESM | **12–16** | Dispersed Scandinavian Strips / `Lossiemouth` | Cross-serviced by NOR/SWE/FIN crews; flies DCA, E-scan radar ESM jamming, and launches EW-`MALD` decoys | `7093`, `8272` |
| **RAF DEAD** *(opt.)* | **F-35A Lightning II** (`Meteor` / `Spear EW`) | Deep Tactical SEAD/DEAD (`Ch. 9` Blueprint) | **0–8** | UK / Forward Scandinavian Base | Optional accelerated UK `F-35A` flight firing `SPEAR 3` / `SPEAR EW` salvos against `S-400` radars | `5869` / `5868` |
| **EW ACP** | **StormShroud EW ACP** | Expendable Autonomous EW Jammer | **6–12** | Forward Launch Teams (Norway) | Supports `F-35` DEAD packages *(no native DBID; use low-RCS decoy/EW drone `proxy` or `MALD-J` carrier)* | `5868` *(Spear EW payload proxy)* |
| **MPA / ASW** | **P-8A Poseidon** (NOR & UK) & **MQ-9B Protector** | Bear Gap ASW & Surface Search | **6** | `Evenes` (NOR x3), `Lossiemouth` (UK x2–3), `Waddington` (`MQ-9B` x2) | `4709` (NOR P-8A), `4940` (UK P-8A), `8282`/`8036` (`MQ-9B` sonobuoy barrier) | `4709`, `4940`, `8282`/`8036` |
| **AEW & ISR** | **Wedgetail AEW.1**, **Rivet Joint**, **ME-11B HADES** | High-Latitude Battle Mgmt & ELINT BDA | **6** | `Lossiemouth` / `Waddington` → Norwegian Sea | 2–3x `E-7A` (`4941`), 2x `Rivet Joint` (`5834`), 1–2x `HADES` (`8404` `proxy`); confirms `MAD` SAM kills vs. EMCON | `4941`, `5834`, `8404` *(proxy)* |
| **AAR & Mobility** | **Voyager KC.3 [Boom]** & **A.400M Atlas** | Strategic AAR & Arctic FARP Logistics | **10–12** | `Brize Norton` / `Doncaster Sheffield` → Norway | 6x `Voyager` (`8072`) + 4–6x `A400M` (`1420`) running fuel/munitions into austere Norwegian strips | `8072`, `1420` |
| **Littoral / Army** | **Apache AH.Mk.2 [AH-64E]**, **Merlin HC.4**, **Wildcat** | Arctic FARP / EABO Littoral Support | **12** | Austere Norwegian FARPs / Littoral Ships | 6x winterised `AH-64E` (`4842`), 4x `Merlin HC.4` (`4273`), 2x `Wildcat HMA.2` (`6786`) | `4842`, `4273`, `6786` |
| **NOR GBAD/EW** | **NASAMS III**, **AN/TPY-4**, **GLOBUS II** | Northern Base Defense & Space/Air Radar | **6+** | `Evenes`, `Bardufoss`, `Vardø` | `3374`/`3376` (`NASAMS III` AMRAAM-ER), `4289` (`AN/TPY-4`), `755` (`GLOBUS II` Vardø) | `3374`, `3376`, `4289`, `755` |

---

## 2. Russian Federation (`Russia` — Kola `MAD` IADS, Northern Fleet & Aviation)

### 2A. Tactical A2/AD & Strike Forces *(Authorized Targets — Managed by `MAD` & `OMG`)*

| Domain | Platform / Unit | Role | Qty | Deployment | Key Weapons / Sensors / Notes | DB3K v520 DBID |
| :--- | :--- | :--- | :---: | :--- | :--- | :--- |
| **IADS (`MAD`)** | **S-400 Triumf (`SA-21a/b`)** | Long-Range Area SAM | **3–4 bn** | Pechenga, Murmansk Outer Ring, Kola Approaches | `MAD`-controlled EMCON, blink & ambush states (`5511` / `1937`, 8x TELs each) | `5511` / `1937` |
| **IADS (`MAD`)** | **Pantsir-SM / S1 (`SA-22`)** & **Tor-M2KM (`SA-15e`)** | Point-Defense / Pop-Up SHORAD | **8 plt** | Colocated w/ `S-400`, C2, Logistics & Coastal Sites | 4x `Pantsir-SM/S1` (`4130`/`1934`) + 4x `Tor-M2KM` (`2162`); intercepts `SPEAR 3` salvos | `4130`, `1934`, `2162` |
| **IADS (`MAD`)** | **55Zh6UME Nebo-UME**, **Krasukha-4**, **Murmansk-BN** | Early Warning & Heavy EW Jamming | **5** | Kola Ridge & Coastal Heights | `3869` (`Nebo-UME`), `2483` (`Krasukha-4`), `4205` (`Murmansk-BN`) | `3869`, `2483`, `4205` |
| **Coastal ASuW** | **K-300P Bastion-P (`SSC-5`) [Zircon / Oniks]** | Mobile Coastal Anti-Ship Battery | **3–4 plt** | Rybachy Peninsula / Kola Coast | Fires `Zircon` (`4810`) & `Oniks` (`1894`) salvos against advancing CSG | `4810`, `1894` |
| **Ballistic Fires** | **9K720 Iskander-M (`SS-26`)** | Mobile Tactical Ballistic Missile | **2–3 bn** | Pechenga / Kola Firing Areas | `5167` (`Iskander-1000`) / `2556` (`Penetrator`) targeting `Evenes`, `Bardufoss` & Norwegian FARPs | `5167`, `2556` |
| **Bastion Surface** | **Marshal Ustinov**, **Admiral Gorshkov**, **Udaloy**, **Steregushchiy** | Bastion Sea-Control & Surviving SAG | **5–6** | Bear Gap / Barents Perimeter | `3189` (`Atlant`), `3580` (`Gorshkov`), `3207`/`38` (`Udaloy`), `2814`/`2812` (`Steregushchiy`/`Gremyashchy`) *(adjusted by S2 damage)* | `3189`, `3580`, `3207`, `2812` |
| **Bastion Subs** | **Yasen-M**, **Akula II**, **Improved Kilo II**, **Lada** | Tactical Bastion ASW / Anti-CSG Screen | **4–5** | Bear Gap & Barents Approaches | `729` (`Yasen-M`), `748` (`Akula II`), `771` (`Kilo II`), `780` (`Lada`) | `729`, `748`, `771`, `780` |
| **Kola Air (`OMG`)** | **MiG-31BM**, **Su-35S**, **Su-30SM2**, **Su-34M** | Bastion CAP & Tactical Strike | **52** | `Monchegorsk`, `Kilpyavr`, `Severomorsk-1/-3` | 12x `MiG-31BM` (`3963`), 16x `Su-35S` (`8443`), 12x `Su-30SM2` (`6210`), 12x `Su-34M` (`7117`) | `3963`, `8443`, `6210`, `7117` |
| **LRA / ASBM / Support** | **Tu-22M-3M**, **MiG-31K [Kinzhal]**, **A-50U**, **Il-38N**, **Il-78M** | Anti-CSG Strike, AEW, MPA & Tankers | **24** | `Olenegorsk`, `Severomorsk-1` | 12x `Tu-22M-3M` (`7022`), 4x `MiG-31K` (`4801`), 2x `A-50U` (`3461`), 4x `Il-38N` (`1851`), 2–4x `Il-78M` (`2687`) | `7022`, `4801`, `3461`, `1851`, `2687` |

---

## 3. FORBIDDEN STRATEGIC SANCTUARY *(Strict Nuclear Escalation Red Line)*

> **ROE Warning:** Striking any unit or facility inside the designated Kola Strategic Sanctuary Zone triggers immediate nuclear escalation penalties / mission failure (`[User Doc]`, `[IISS GIUK 2022, p. 35]`).

| Protected Asset Class | Representative Units / Facilities | Purpose in Scenario | DB3K v520 DBID |
| :--- | :--- | :--- | :--- |
| **Strategic Deterrent SSBNs** | **Borey-A (`Pr. 955A`)** & **Borey (`Pr. 955`)** | Patrolling inner Barents Bastion; strictly off-limits to ASW attack | `652`, `136` |
| **Special Strategic Sub** | **Belgorod (`Pr. 09852`)** | Poseidon strategic second-strike carrier held in inner Bastion | `647` |
| **Strategic Bases & C2** | **Gadzhiyevo / Severomorsk SSBN Pens**, Nuclear Warhead Depots, Strategic Early Warning & **S-500 Prometheus** (`5902`, if guarding strategic enclave) | Excluded via hard No-Strike Zone (`MAD` strategic sanctuary boundary) | `5902` *(if placed in strategic zone)* |

---

## 4. Campaign Engine & Subsystem Sync Notes

* **Reads from Scenarios 2 & 3:** Imports `CAMP_S2_CSG_STATUS` (QE CSG & `SNMG1` surviving hulls, DP, ammo/fuel, component damage), `CAMP_S2_SAG_DAMAGE`, `CAMP_S3_UK_AIR_LOSSES`, `CAMP_S3_UK_NAVAL_LOSSES`, and `CAMP_S3_BASE_DAMAGE`. Applies multi-day inter-mission recovery (clearing fires/flooding, partial component repair, squadron/escort relief).
* **`MAD` + `OMG` + `DWE` + `NSAP`:** `MAD` governs all tactical Kola IADS sites; `OMG` runs Kola CAP/anti-CSG waves; `DWE` drives severe Arctic Sea State ≥ 6 deck restrictions and cloud ceilings; `NSAP` seeds remaining northern biologics and sparse Arctic traffic.
* **Continuity Outputs Written (`CAMP_S4_*`):** `CAMP_S4_CSG_FATE`, `CAMP_S4_A2AD_DESTROYED`, `CAMP_S4_BLUE_LOSSES`, and `CAMP_S4_ESCALATION_VIOLATION` (`"false"` | `"true"`).
