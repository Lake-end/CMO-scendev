# Entre Dos Tierras (2028) — Scenario Master Design Document

> **Operation Name:** *Operation Alborán*  
> **Scenario Start:** October 5, 2028, 15:30 UTC (`DB3K v519+` / CMO Build `v1.06+`)  
> **Theater:** Strait of Gibraltar, Alboran Sea, Ceuta, Melilla, Chafarinas Islands & Algerian–Moroccan Frontier  
> **Playable Side:** `Spain` (Player) | **Co-Belligerent AI:** `Morocco` | **Red AI:** `Algeria` | **Ambient:** `Neutral`, `Nature`  
> **Format:** Single unified CMO scenario (with Steam Workshop single-`.scen` inline script packaging)

---

## 1. Purpose of This Document
This master design document is the single source of truth for building, wiring, and finishing ***Entre Dos Tierras (2028)*** in Command: Modern Operations. It ties together:
- The geopolitical backstory and unified 3-phase narrative arc from [Entre dos tierras premise.pdf](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/Entre%20dos%20tierras%20premise.pdf)
- The authoritative late-2028 forces in [ORBAT.md](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/ORBAT.md)
- Open scenario notes in [TODO.md](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/TODO.md)
- All **Global Systems** (`NSAP`, `OMG`, `MAD`, `OT`, `EGS`, and optional `DWE`) and how they integrate via CMO Events without overlapping or coupling.

---

## 2. Geopolitical Premise & Narrative Arc

### 2.1 Road to War & Live Escalation Arc (Late 2026 – Oct 5, 2028)
1. **Late 2026 — Guardrails Snap:** Following Russia's Oct 30, 2026 UNSC veto, the 35-year UN **MINURSO** peacekeeping mission expires on Oct 31, prompting the Algeria-backed **Polisario Front** to mobilize. Weeks later (Nov 29, 2026), Spain's coalition government pivots away from Rabat on Western Sahara while drawing closer to Washington (accelerating bilateral US FMS/EDA deliveries to Spain even as Washington pulls back from NATO European policing).
2. **2027–2028 — Russian Shadow Enablement:** Moscow avoids overt military intervention (which would trigger NATO Article 5) and instead accelerates deliveries of **Su-57E**, **Su-34ME**, **S-400/S-350**, **Kalibr/Iskander** munitions, and **2 fast-tracked Project 636.3 Kilo submarines** (armed with longer-range non-export Russian Kalibrs), plus feeds satellite/SIGINT maritime cueing to Algeria to lock NATO European forces down in the Mediterranean ahead of a Northern/Baltic crisis.
3. **Oct 3, 2028 — Border Flare-Up & Subsea Incident (Morocco vs. Algeria):** Border tensions along the frontier escalate into limited kinetic air clashes as Algerian and Moroccan CAPs trade long-range BVR missiles, while Moroccan frigate *F-615 Allal Ben Abdellah* suffers severe underwater damage from an unknown source (suspected subsea UUV/mine attack; limping into Ksar Sghir). Algeria declares a unilateral **Maritime Exclusion Zone (MEZ)** across the southern Alboran Sea.
4. **Oct 5, 2028, 15:30 UTC (`T+0`) — Scenario Start (Peacetime Neutrality):** NATO Article 5 does not cover Ceuta/Melilla; the US is tied down in the Indo-Pacific. Spain begins strictly neutral, escorting RO/RO `A-06 Ysabel` (`F-85 Navarra`, `P-47 Intrépido`) toward Melilla while `F-110` frigates, Canary Islands BAMs, and MPAs fly routine patrols.
5. **Oct 5, 2028, 15:35–16:55 UTC — Automated Escalation (`scen-escalation.lua` `v8`):**
   - `15:35–15:57 UTC` (`T+5m..T+27m`): Staggered Algerian/Moroccan artillery fire controls shift `WCS(Land) → Tight` and `ALG HQ-9B STRIKE` activates; at **`15:53 UTC` (`T+23m`)**, a suspected Algerian subsea UUV strikes *SPS Navarra* inside the MEZ near Melilla (27 killed, 43 wounded).
   - `16:03 UTC` (`T+33m`, `FRAGO 01`): Madrid authorizes MEZ self-defense for `P-47 Intrépido` & `F-85 Navarra` and orders `A-06 Ysabel` to turn back toward Almería.
   - `16:12–16:15 UTC` (`T+42m..T+45m`): Algeria turns Hostile toward Spain and enables initial naval/base strikes.
   - `16:47–16:55 UTC` (`T+77m..T+85m`, `FRAGO 02` & `FRAGO 03`): De facto state of war exists between Spain and Algeria (`Spain → Morocco = Friendly`, `Morocco → Spain = Neutral` unintegrated co-belligerent), and full Spanish mobilization transfers all `"Spain NPC"` naval Task Forces (`GCE Dédalo`, `TG 410.1`, FLOSUB, MCM) and Air & Space Force wings (`Morón`, `Albacete`, `Torrejón`, `Zaragoza`, `Talavera`, `Gando`) to player control.

### 2.2 Unified Single-Scenario Gameplay Phases
Rather than splitting into three separate `.scen` files, *Entre Dos Tierras* combines the full arc into **one continuous scenario**:
1. **Opening Clash & Strait Control:** Lift/contest Algeria's Alboran MEZ, protect *SPS Navarra* / shipping convoys, and deconflict airspace with unintegrated Moroccan AI sorties.
2. **Silent Strait (ASW & Kalibr Defense):** Hunt Algerian Project 636M / 636.3 / 877EKM Kilo submarines in acoustic littoral clutter while intercepting submarine/land Kalibr & Iskander-E salvos against Melilla, Rota, Cartagena, and bases.
3. **Maghreb Attrition & Munitions Clock:** Penetrate or degrade Algeria's blinking/ambush IADS (`MAD`) while managing finite European BVR/standoff/SAM magazines (no US resupply).

---

## 3. Sides, Postures, Editor Zones & Special Unit States

### 3.1 Five-Side Posture & Awareness Architecture

| Side | Role | Posture vs `Spain` | Posture vs `Morocco` | Posture vs `Algeria` | Special CMO Engine Rules |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **`Spain`** | **Player** | — | Friendly *(Unintegrated)* | Hostile | No shared radar/Link-16 picture from `Morocco` (prevent blue-on-blue IFF leaks / NATO juggernaut sharing) |
| **`Morocco`** | Co-Belligerent AI | Friendly *(Unintegrated)* | — | Hostile | Blind to `Spain`'s sensor picture; automated by `OMG` (+ optional `MAD`) |
| **`Algeria`** | Red AI | Hostile | Hostile | — | Primary threat; automated by `OMG` (air/sea/fires) + `MAD` (IADS/EW/ambush/logistics) |
| **`Neutral`** | Civilian Air & Sea | Neutral | Neutral | Neutral | `isblind = true`, `IsCommunicating = false` (`NSAP`); must **never** violate IFF trivially (clutter screen) |
| **`Nature`** | Marine Biologics | Neutral | Neutral | Neutral | `isblind = true`, `IsCommunicating = false` (`NSAP`); ASW false sonar contacts in Alboran/Strait |

### 3.2 Editor Zones Inventory

| Side | Zone Name | Zone Type | Purpose & Lifecycle |
| :--- | :--- | :--- | :--- |
| **`Neutral`** | `NSAP` | Standard Zone | Defines active theater boundary for Neutral commercial airliners & merchant ships (despawns units after entering then leaving `"NSAP"`). |
| **`Neutral`** | `NFZ` | No-Navigation Zone | Keeps Neutral airliners out of conflict airspace; `nsap-engine.lua` `v14+` also prevents spawning airliners inside `"NFZ"`. |
| **`Neutral`** | `MEZ` | No-Navigation Zone | Keeps Neutral shipping clear of the contested Alboran maritime exclusion area (Alboran African ports excluded from `Ports`). |
| **`Nature`** | `NSAP BIO` | Standard Zone | Defines sea polygon where marine biologics spawn and rotate every 60 minutes. |
| **`Nature`** | `CEZ_SPAIN`, `CEZ_MED`, `CEZ_ALGMOR` | Custom Environment Zones | Dynamic mid-October regional weather polygons driven by `DWE` (mainland Spain, Alboran/Western Med, Maghreb). |
| **`Morocco`** | *(Anti-S-400 NFZ)* | No-Navigation Zone | Prevents Moroccan AI aircraft from flying blindly into Algerian S-400 umbrellas; **lifted via handcrafted event** at an appropriate escalation point ([TODO.md](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/TODO.md)). |
| **`Algeria`** | *(Anti-Spain NFZ)* | No-Navigation Zone | Restrains Algerian air/strike units from hitting Spanish targets before the escalation trigger; **lifted via handcrafted event** ([TODO.md](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/TODO.md)). |

### 3.3 Scripted Starting Conditions & Special Units (Oct 5, 15:30 UTC)
* **Spain:**
  * *SPS Navarra* (`F-85`, DBID `2065`): Spawns undamaged at `T=0` (`APPLY_OCT14_NAVARRA_DAMAGE = false` in `init-navy-spain.lua` `v5`) and takes the suspected Algerian subsea UUV strike dynamically at **`T+23m` (`15:53 UTC`)** via [scen-escalation.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/scen-escalation.lua), before `F-85 Navarra`, `P-47 Intrépido`, and Army RO/RO `A-06 Ysabel` are ordered at `T+33m` (`16:03 UTC`) to turn back toward Almería.
  * *Shore/Sea F-35B & MH-60R Check:* Both `init-airbases-spain.lua` and `init-navy-spain.lua` place F-35Bs/MH-60Rs — verify final allocation ashore at Rota vs embarked aboard *Juan Carlos I* (`L-61`) and frigates so total force matches `ORBAT.md`.
* **Morocco (`APPLY_OCT12_ATTRITION = true` script flag):**
  * Absorbed Oct 3 kinetic flare-up / opening attrition: ~10 F-16s lost (`23` surviving of `33`: 12 Blk 72 + 11 Blk 52+), `8` UCAVs lost (`28` surviving of `36+`), and `1` eastern **Barak MX** battery attrited at Oujda (`3` of `4` active).
  * `F-615 Allal Ben Abdellah` (`2365`): Crippled (`dp=240, fires=1`) in the Oct 3 suspected subsea/UUV attack, limping into Ksar Sghir — marked **protected** in `OMG` (`ProtectedUnits`).
  * `MOR STRAIT FFG GROUP` (*Mohammed VI* + 2 SIGMAs): Holding position at western edge of Strait.
  * `MOR FF GROUP` (`F-501 Lt-Col Errahmani`, `F-612 Hassan II`): Scripted transit from `NCOAST` to Casablanca to join `MOR WCOAST` — marked **protected** in `OMG` (`ProtectedUnits`).
  * `F-611`: Stationary outside Casablanca.
* **Algeria (`TODO.md` + `ORBAT.md`):**
  * **6 Project 636/636.3 + 2 Project 877EKM = 8 Kilos** at/operating out of Mers El Kébir.
  * Per `TODO.md`, explicitly highlight in the **Player / Algeria Intel Brief** that the **2 Russian-fast-tracked Improved Project 636.3 Kilos** carry **non-export long-range Russian Kalibr** missiles, whereas the older Kilos carry shorter-range **export Kalibrs**.

---

## 4. Subsystems Inventory & Architecture (`0. Global Systems`)

All subsystems follow the workspace **KISS Architecture**: each engine is a **single self-contained Lua file** with zero external disk dependencies at runtime (`ScenEdit_RunScript` is only for local authoring; **for Steam Workshop release, each active script must be pasted inline into a CMO Event**), zero cross-subsystem imports, and explicit KVS persistence.

| Code | Full Name | Location & Version | Status in *Entre Dos Tierras* | Purpose in Scenario |
| :--- | :--- | :--- | :--- | :--- |
| **`NSAP`** | **Neutral Sea & Air Provisioner** *(Simplified Static-Theater Edition)* | [nsap-engine.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/NSAP%20-%20Neutral%20Sea%20Air%20Provisioner%20simplified/nsap-engine.lua) (`v17`)<br>[spawn-civil-airfields-edt.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/spawn-civil-airfields-edt.lua) (`v4`) | **Implemented & Tuned** *(Active)* | Populates `"NSAP"` with Neutral commercial flights across 20 international/regional hubs (`MaxAir=30`, T=0 seed `14`), `"NSAP"` shipping across 17 Med/Atlantic ports (`MaxShips=40`, T=0 seed `28`), and `"NSAP BIO"` biologics on `Nature` (`MaxBiologics=20`, 1h TTL). Includes `"NFZ"` spawn guard & 30-min stuck-orbit/stopped cleanup. *(Do NOT use the older `NSAP - Neutral Sea Air Provisioner` convoy folder.)* |
| **`OMG`** | **Opponent Mission Generator** | [omg-engine.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/OMG%20-%20Opponent%20Mission%20Generator/omg-engine.lua) (`v12`) | **Wired & Ready** *(`Morocco` + `Algeria` standing & reactive missions)* | Automates `Morocco` (9 standing missions) and `Algeria` (16 standing missions, 2 subs per `ALG SUB PATROL 1`–`4`) AI air, naval, submarine, UCAV, NOE attack-helo (`30m AGL TF`), and coastal AShM/rocket missions on a 15-min tick. Keeps idle grouped naval Task Forces (`ALG FAC TF1`–`TF4`, `ALG TF3`) intact, normalizes `ContactType` domains, enforces per-airframe UCAV/helo combat radii (`TB2` 70 NM, `AH-64E` 150 NM), recycles empty strikes, logs full target/distance/unit telemetry, auto-recalls (`rtb = true`) stalled/orbiting dynamic strikes, and reacts within AI fog-of-war to `NAVAL_TF`, `HVA_AIR`, `GROUND_STRIKE`, and `SUB_CONTACT`. |
| **`ESC`** | **Scenario Escalation & Timeline Scheduler** | [scen-escalation.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/scen-escalation.lua) (`v17`) | **Ready (`21` Stages, `O(1)` Cached Tick)** | Single pre-sorted table-driven timeline (`ESC_STATE`, `O(1)` single-timestamp idle tick + auto-idle after final stage) enabling staggered strikes (`ALG HQ-9B STRIKE`, `ALG BASE STRIKE 1`), switching staggered artillery `WCS(Land)` and naval `WCS(Surface)` from Hold (`2`) to Tight (`1`), dynamic `T+23m` subsea UUV damage on `F-85 Navarra`, FLASH/FRAGO/INTEL HTML dispatches (`Navarra`/`A-06 Ysabel` Almería extraction, escalation advisories, de facto war, FRAGO 03 force TOA, Algerian OOB INTEL), asymmetric `Spain` ↔ `Morocco` co-belligerent posture (`F` vs `N`), event-driven `Algeria -> Spain` Hostile flip, and the **`T+85m` `"Spain NPC"` → `"Spain"` full naval/air force transfer**. |
| **`MAD`** | **Manager: Air Defence** | [mad-engine.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/MAD%20-%20MANAGER%20Air%20Defence/mad-engine.lua) (`v2`) | **Engine Ready; Config Disabled** *(`Enabled = false` template)* | Prevents unrealistic CMO GBAD slaughter on `Algeria` (and optionally `Morocco`): (1) Sector EW radar blinking with C2-loss `AUTONOMOUS_BLINK` fallback; (2) Stay-in-place SAM ambushes (`DORMANT` -> `HOT` -> `COOLDOWN`); (3) Clutter-hidden pop-up SHORAD/MRAD sites; (4) Fixed 5h dry-land-offset SAM replacement & 2h unlimited rearming gated by `CommandCenters` and `LogisticsHubs`. |
| **`OT`** | **Objective Tracker** | [ot-tracker.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/OT%20-%20Objective%20Tracker/ot-tracker.lua) (`v2`) | **Engine Ready; Scenario Config Pending** *(Currently holds Falklands defaults)* | On-demand HTML Special Action HUD (`"OT: Operational Objectives"`) for `Spain`. Polls shared KVS `OBJ_*` keys (`ACTIVE`, `PARTIAL`, `SUCCESS`, `FAILED`) so players can track primary/secondary objectives live mid-mission without a background ticker. |
| **`EGS`** | **End Game Summary** | [egs-report.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/EGS%20-%20End%20Game%20Summary/egs-report.lua) (`v5`) | **Engine Ready; Scenario Config Pending** *(Currently holds Falklands defaults)* | Campaign Debrief HTML scoreboard triggered at Scenario End (or via Special Action). Compiles score, victory status, shared `OBJ_*` completion, live remaining OOB/munitions, and ship/sub/air losses logged by the `EGS_LOSS_LOG` event. |
| **`DWE`** | **Dynamic Weather Engine** *(KISS Portable Edition)* | [dwe-engine.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/DWE%20-%20Dynamic%20Weather%20Engine/dwe-engine.lua) (`v4`)<br>[README.md](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/DWE%20-%20Dynamic%20Weather%20Engine/README.md) | **Configured; Event Wiring Pending** | Portable `Global` (Atlantic/approaches) + 3 Custom Environment Zones (`CEZ_SPAIN`, `CEZ_MED`, `CEZ_ALGMOR` on `Nature`), storm fronts, tactical shipborne flight-deck sea-state limits, and HTML METOC bulletins. Ready to wire into CMO Events (`Scenario Loaded` + `6h` tick). |

### 4.1 Subsystem Architecture & Independence Diagram

```mermaid
flowchart TD
    CMO["CMO Event Engine (Triggers & Special Actions)"]
    KVS["CMO Key-Value Store (Save-Persistent State)"]

    CMO -->|"Scenario Loaded + 15m Tick"| NSAP["NSAP Simplified v17 (Neutral Air/Sea + Nature Bio)"]
    CMO -->|"Scenario Loaded + 15m Tick"| OMG["OMG v12 (Algeria & Morocco Air/Naval/Fires AI)"]
    CMO -->|"Scenario Loaded + 30s Tick"| MAD["MAD v2 (Algeria & Morocco IADS/EW/Ambush/Logistics)"]
    CMO -->|"Scenario Loaded + 1m Tick"| ESC["ESC v8 (Escalation Timeline, O(1) Tick, TOA Transfer & FLASH/FRAGO)"]
    CMO -->|"Special Action (On-Demand)"| OT["OT v2 (Spain Objectives HUD)"]
    CMO -->|"Unit Destroyed + Scenario End / Special Action"| EGS["EGS v5 (Debrief Scoreboard & Loss Log)"]
    CMO -->|"Handcrafted Triggers"| NARR["Narrative & Escalation Events (NFZ Lifts, Intel, Penalties)"]

    NARR -->|"ScenEdit_SetKeyValue OBJ_*"| KVS
    KVS -->|"Reads OBJ_* Keys"| OT
    KVS -->|"Reads OBJ_* + EGS_LOSS_LOG"| EGS
    NSAP --- KVS
    OMG --- KVS
    MAD --- KVS
```

### 4.2 Master CMO Event Wiring Matrix

| CMO Event Name | Trigger Type & Cadence | Repeatable | Lua Action (Target for Release Build) | Subsystem |
| :--- | :--- | :---: | :--- | :--- |
| `EVT_NSAP_Init` | `Scenario is Loaded` | Yes | Paste entire `NSAP Simplified/nsap-engine.lua` inline (runs `NSAP.Init()`; skips T=0 seed automatically when reloading saves via KVS `seeded=1`) | **NSAP** |
| `EVT_NSAP_Tick` | `Regular Time: 15 Minutes` | Yes | `if NSAP and NSAP.Run then NSAP.Run() end` | **NSAP** |
| `EVT_OMG_Init` | `Scenario is Loaded` | Yes | Paste entire `OMG/omg-engine.lua` inline | **OMG** |
| `EVT_OMG_Tick` | `Regular Time: 15 Minutes` | Yes | `if OMG and OMG.Tick then OMG.Tick() end` | **OMG** |
| `EVT_ESC_Init` | `Scenario is Loaded` | Yes | Paste `Entre dos Tierras/scen-escalation.lua` inline | **ESC** |
| `EVT_ESC_Tick` | `Regular Time: 1 Minute` | Yes | `if ESC and ESC.Tick then ESC.Tick() end` | **ESC** |
| `EVT_MAD_Init` | `Scenario is Loaded` | Yes | Paste entire `MAD/mad-engine.lua` inline | **MAD** |
| `EVT_MAD_Tick` | `Regular Time: 30 Seconds` | Yes | `if MAD and MAD.Tick then MAD.Tick() end` | **MAD** |
| `EVT_EGS_Loss_Logger` | `Unit is Destroyed` (`Spain`, `Algeria`, `Morocco`) | Yes | Append destroyed unit/side/category to KVS key `EGS_LOSS_LOG` (see `EGS/README.md`) | **EGS** |
| `SA_OT_Objectives` | Special Action (`Spain`) | Yes | Paste `OT/ot-tracker.lua` inline (with scenario `OT_CONFIG`) | **OT** |
| `SA_EGS_Debrief` | Special Action (`Spain`, optional) & Scenario End Event | Yes / No | Paste `EGS/egs-report.lua` inline (with `EGS_NO_AUTORUN = true` + `EGS.OpenReport(false)` for SA, or auto-open on Scenario End) | **EGS** |

---

## 5. Scenario Configuration Needed Per Subsystem

### 5.1 NSAP (`NSAP - Neutral Sea Air Provisioner simplified`) — **Ready**
* **Current Tuned Settings (`v17`):** `MaxAir = 30`, `MaxShips = 40`, `MaxBiologics = 20`, `TotalLimit = 100`, `MaxSpawnsPerTick = 20`, `SeedAir = 14`, `SeedShips = 28`, `SeedBio = 8`, `BioLifetimeSec = 3600`, `MaxUnitAgeSec = 21600` (6h), `PortArrivalNM = 4.0`, `NoFlyZoneName = "NFZ"`, `StuckAirNM = 15.0`, `StuckAirMinSec = 1700`, `StoppedShipMinSec = 850`.
* **Airfields (`20` hubs):** Deployed via [spawn-civil-airfields-edt.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/spawn-civil-airfields-edt.lua) `v4` (`GOOY`, `SBGL`, `SKBO`, `OMDB`, `FAOR`, `Casablanca`, `Marrakesh`, `Agadir` removed). Remember to delete those removed Neutral map airfields in the Editor if any exist from an earlier build.
* **Ports (`17` hubs):** Covers Iberia, Gulf of Cadiz, Western/Central Med, Brest (Western France), Las Palmas (Gran Canaria), and Nouakchott (Mauritania), with North African Alboran Sea ports (`Tangier Med`, `Oran`) excluded due to `MEZ`.
* **Dev-Mode & Release-Mode Toggle:** Create two matching one-shot `Time` events (`05/10/2028 15:30:01` / `T+1s`, `Repeatable = false`) so switching between dev tests and Steam Workshop releases requires zero manual console commands:
  * **`EVT_DevMode`** ([devmode.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/devmode.lua) `v6`) — **Enabled** while testing (sets DevMode flags, cleans dirty state, re-seeds T=0, prints `StatusAll()`).
  * **`EVT_ReleaseMode`** ([releasemode.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/releasemode.lua) `v5`, pasted inline for release) — **Enabled** for Workshop publish while `EVT_DevMode` is disabled/deleted (strips DevMode flags silently, cleans dirty state, re-seeds fresh player T=0 baseline).

### 5.2 OMG (`OMG - Opponent Mission Generator`) — **Ready (`v12`)**
* **`Morocco` (Configured in `v5`, preserved):**
  * Standing missions: `MOR NCAP`, `MOR MCAP`, `MOR SCAP`, `MOR INTERCEPT`, `MOR ELINT`, `MOR REF`, `MOR NCOAST`, `MOR WCOAST`, `MOR STRAIT`.
  * Protected units: `F-615 Allal Ben Abdellah`, `F-501 Lt-Col Errahmani`, `F-612 Hassan II`.
* **`Algeria` (Configured in `v7`–`v12`):**
  * Standing missions (16): `ALG TAFRAOUTE CAP`, `ALG STRAIT CAP`, `ALG GUERCIF CAP`, `ALG ALGIERS CAP`, `ALG JIJEL CAP`, `ALG MERZOUGA CAP`, `ALG INTERCEPT`, `ALG SEAD PATROL`, `ALG STRAIT SEAD PATROL`, `ALG ELINT`, `ALG REF`, `ALG SUB PATROL 1`–`4` (2 Kilos per patrol; all 8 assigned), and `ALG ALBOREAN SEA PATROL` (matches exact Editor mission spelling).
  * Protected units (`ALG TF ALGER`): `474 Kalaat Béni Abbès` (`[2843]`), `921 El Fatih` (`[2976]`), `901 Mourad Rais` (`[1410]`); `033 Tassili` and `034 Aurès` remain commented in `ProtectedUnits` if needed later for scripted Kalibr launches.
  * Reactive, NOE, Telemetry & Recall Polish (`v10`–`v12`): Normalized `CMO__Contact.type` strings (`Fixed Facility`, `AirBase`, `Naval Base`, `Mobile`, `Surface`, `Subsurface`, `Air`) in `CollectUncoveredHostileContacts` (filtering out in-flight weapons and prioritizing mobile ground targets), routed homogeneous attack-helo packages (`AH-64E`, `Mi-28NE`, `Mi-24`) as **30m AGL terrain-following (`Patrol`, `land`)** boxes, added explicit UCAV/helo `maxRangeNM` caps (`TB2` `70 NM`, `AH-64E` `150 NM`, `Mi-28NE`/`Mi-24` `120 NM`, `Akinci` `750 NM`, `CH-5` `650 NM`, `Wing Loong II` `600 NM`, `Orion-E` `500 NM`, `CH-4B` `450 NM`), upgraded `RunProactiveWaves` to iterate surface/land contacts for reachable packages, enriched launch logs with target name/type/distance/units, added stalled-parked (`StalledParkedMin = 45`) & stalled-orbit (`StalledOrbitTicks = 2`, `< 8 NM`) `rtb = true` auto-recall for dynamic Strikes, and reset `state.serial = 0` on `OMG.Cleanup()`.
  * Naval catalog & Task Force cohesion: Added `[1410]` Pr.1159T Koni II and `[2843]` *Kalaat Béni Abbès*, enabled `SURFACE_PATROL` across Algerian surface combatants, raised `Reactions.NAVAL_TF.surfaceMaxRangeNM` to `180`, and added `idleByGroup` drafting in `BuildSideInventory` / `DraftUnitsForRole` so un-tasked groups (`ALG FAC TF1`–`TF4`, `ALG TF3`) deploy together as intact Task Forces.

### 5.3 MAD (`MAD - Manager: Air Defence`) — **Config Wiring Needed**
* Currently `Sides["Algeria"].Enabled = false` with example placeholder unit names; `Morocco` is not yet populated.
* **Action Needed:**
  1. Choose **Command Centers** (`CommandCenters` — e.g., Oran/2nd MR IADS C2, Algiers SOC) and **Logistics Hubs** (`LogisticsHubs` — e.g., Bousfer AD Depot, Algiers AD Logistics Hub) from the units spawned by `init-ad-fires-algeria.lua` (or add dedicated named C2/Depot facilities).
  2. Wire `Sectors` (sector EW radars to blink on timers), `AmbushSites` (e.g., S-400 `1937`/`3142`, S-300PMU-2 `2027`, S-350 `2089`, HQ-9B `4387`, Buk-M3 `2276` operating in `DORMANT`/`HOT`/`COOLDOWN`), and `PopUpSites` (clutter-hidden `Pantsir` / `Tor` around coastal/border avenues).
  3. Decide whether `Morocco` also needs lightweight `MAD` management (`FD-2000B`, `Barak MX`, `VL MICA`, `GM 403`) or if standard CMO EMCON + `OMG` suffices for Morocco.

### 5.4 OT & EGS (`OT - Objective Tracker` & `EGS - End Game Summary`) — **Localization & Objectives Pending**
Both scripts currently contain Falklands 2027 config strings (`UK`, `TASK FORCE 317`, `OPERATION RECORPORATE`) and empty/example objective manifests:
* Rebrand `OT_CONFIG` and `EGS_CONFIG` (`SuperTitle = "ESTADO MAYOR DE LA DEFENSA // OPERACIÓN ALBORÁN"`, `CampaignTitle = "ENTRE DOS TIERRAS — OPERACIÓN ALBORÁN (2028)"`, `PlayerSide = "Spain"`, `EnemySides = { "Algeria" }`, `ShowRoyalNavyBranding = false`).
* Define a **shared `OBJ_*` KVS manifest** polled by both `OT` and `EGS` (and create the corresponding CMO scoring/status events).

---

## 6. Handcrafted Events & Draft Objectives (`OT` + `EGS`)

### 6.1 Mandatory Handcrafted Narrative Events
1. **Morocco Anti-S-400 NFZ Lift (`TODO.md`):** Time trigger or condition (e.g., once western Algerian S-400 batteries in Sector West are degraded/destroyed or at H+X hours) calls `ScenEdit_SetZone("Morocco", 0, { description = "...", isactive = false })`.
2. **Algeria Anti-Spain NFZ Lift (`TODO.md`):** Escalation trigger (e.g., H+1–H+3h, or first Spanish strike/entry east of Melilla longitude, or *SPS Navarra* towing safety clearance) deactivates Algeria's anti-Spain NFZ so Algerian raids, Su-57Es, and Kalibr salvos open up against Melilla/Chafarinas/Spanish task groups.
3. **Medgaz Pipeline Shutoff & Political/Fuel Shock (Optional Flavor Event):** Special message to `Spain` announcing Algiers cutting off the Beni Saf–Almería subsea gas line.
4. **Blue-on-Blue / Neutral Incident Penalties:** `Unit is Destroyed` / `Unit is Damaged` triggers on `Morocco` (caused by `Spain`) and `Neutral` (caused by `Spain`) to enforce strict IFF & deconfliction rules.

### 6.2 Draft Objectives & Scoring Manifest (For `OT` & `EGS`)

| KVS Key | Type | Title | Completion / Trigger Logic |
| :--- | :--- | :--- | :--- |
| `OBJ_LIFT_MEZ` | Primary | **Break the Alboran Exclusion Zone** | Sink/neutralize Algerian surface raiders (`MEKO A-200`, `Pr.20382`, `C28A`, `Type 056A`, missile boats) contesting the Alboran Sea & keep Melilla sea lane open. |
| `OBJ_HUNT_KILOS` | Primary | **Neutralize the Kilo Threat** | Sink or force mission-kill on Algerian Project `636.3` / `636M` / `877EKM` submarines operating in the Alboran Sea / Strait approaches. |
| `OBJ_DEFEND_ENCLAVES` | Primary | **Defend Ceuta, Melilla & Chafarinas** | Maintain integrity of Spanish enclave airbases, ports, Patriot/NASAMS batteries, and radar outposts against Kalibr, Iskander-E, and Geran-2 salvos. |
| `OBJ_DEGRADE_WEST_IADS` | Secondary | **Degrade Western Sector A2/AD & Coastal Batteries** | Destroy Algerian Sector West S-400 / S-300 / C2 / CM-302 (`YJ-12B`) coastal batteries west of Oran / Mers El Kébir. |
| `OBJ_PROTECT_CAPITAL` | Constraint | **Preserve Flagships & AEGIS Escorts** | Zero loss of *Juan Carlos I* (`L-61`), *F-100* / *F-110* frigates, and bring *SPS Navarra* (`F-85`) safely into Málaga/Rota. |
| `OBJ_IFF_DISCIPLINE` | Constraint | **Avoid Friendly & Civilian Casualties** | Zero destruction of unintegrated `Morocco` units or `Neutral` commercial airliners/shipping. |

---

## 7. Authoring Init Scripts & Scenario Initialization Ledger

All one-shot authoring scripts live in [Entre dos Tierras/](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras) and are run **once in Scenario Edit mode** (not loaded at player runtime):

| Script | Version | Side | Scope & Status |
| :--- | :---: | :---: | :--- |
| [init-airbases-spain.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/init-airbases-spain.lua) | `v5` | `Spain` | Single-unit airfields & **252** aircraft synced to `ORBAT.md` (84 Eurofighters, 60 EF-18M Hornets, 3 A330-200 MRTT, 18 A400M, P-8A, C295W, MQ-9A/B, FAMET, reserve AV-8B+). |
| [init-munitions-spain.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/init-munitions-spain.lua) | `v4` | `Spain` | Munitions, drop tanks, targeting/recce pods & buddy stores across 10 airbases and 18 aviation-capable ships. |
| [init-navy-spain.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/init-navy-spain.lua) | `v5` | `Spain` | Composite naval bases (Rota, Ferrol, Cartagena, Melilla), **34** ships/S-80 subs (`P-47 Intrépido`, `P-48 Temerario`) + embarked aircraft/boats (`APPLY_OCT14_NAVARRA_DAMAGE = false`; damage now injected at `T+23m` by `ESC`). |
| [init-ad-fires-spain.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/init-ad-fires-spain.lua) | `v2` | `Spain` | **44** facilities (Patriot PAC-3 MSE, NASAMS III, 2 Hawk PIP III, SHORAD/C-UAS, EW radars, HIMARS, NSM CDS). |
| [init-airbases-algeria.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/init-airbases-algeria.lua) | `v2` | `Algeria` | Multi-unit airfields + aircraft (Su-30MKA, Su-35S, Su-57E, Su-34ME, MiG-29M, Su-24MK2, Il-78/Il-20M, UCAVs, helos). |
| [init-munitions-algeria.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/init-munitions-algeria.lua) | `v2` | `Algeria` | Aviation weapons, pods, tanks & buddy stores across 10 airbases and 11 ships. |
| [init-navy-algeria.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/init-navy-algeria.lua) | `v3` | `Algeria` | Composite naval bases (Mers El Kébir w/ sub pens, Algiers, Jijel, Annaba), **37** ships & 8 Kilos + embarked helos/craft. *(Verify `TODO.md` non-export long-range Kalibr loadout on the 2 Pr. 636.3 Kilos.)* |
| [init-ad-fires-algeria.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/init-ad-fires-algeria.lua) | `v2` | `Algeria` | **111** facilities (8 CM-302/YJ-12B coastal AShM, S-400, S-300PMU-2, HQ-9B, S-350, Buk/Pantsir/Tor, EW/jammers, Iskander-E, MLRS, Geran-2). |
| [init-airbases-morocco.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/init-airbases-morocco.lua) | `v2` | `Morocco` | Multi-unit airfields + aircraft with `APPLY_OCT12_ATTRITION = true` pre-scenario attrition toggle (`Oct 3` losses). |
| [init-munitions-morocco.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/init-munitions-morocco.lua) | `v2` | `Morocco` | Aviation weapons, conformal/drop tanks & pods across 5 airbases + *Mohammed VI*. |
| [init-navy-morocco.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/init-navy-morocco.lua) | `v3` | `Morocco` | Composite bases (Ksar Sghir, Casablanca, Nador), **20** ships + *F-615* `Oct 3` subsea/UUV damage toggle. |
| [init-ad-fires-morocco.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/init-ad-fires-morocco.lua) | `v4` | `Morocco` | Barak MX (3/4 active), FD-2000B, VL MICA, Sky Dragon 50, Tunguska/SHORAD, HIMARS, PULS, PHL-03 + 20 Eastern/Southern Iskander target facilities (Errachidia, Boudnib, Figuig, Tendrara, Guelmim, Assa-Zag, Mahbes, Zag). |
| [add-morocco-east-targets.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/add-morocco-east-targets.lua) | `v2` | `Morocco` | Standalone idempotent one-shot helper spawning all 8 Eastern/Southern Moroccan strategic Iskander target sites (20 facilities, 0 aircraft/radars). |
| [spawn-civil-airfields-edt.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/spawn-civil-airfields-edt.lua) | `v4` | `Neutral` | **20** civil gateway airfields (`GOOY`, `SBGL`, `SKBO`, `OMDB`, `FAOR`, `Casablanca`, `Marrakesh`, `Agadir` omitted). |

---

## 8. Master Build & Integration Checklist

### Completed
- [x] Geopolitical backstory & unified 3-phase arc defined (`Entre dos tierras premise.pdf`).
- [x] Authoritative late-2028 ORBAT synced across airbases, navies, munitions, and AD/fires init scripts (`ORBAT.md`).
- [x] Simplified **NSAP** (`v17`) deployed & verified with `"NSAP"`, `"NFZ"`, `"MEZ"`, `"NSAP BIO"`, 20 airfields (`v4`), and 17 shipping ports.
- [x] **OMG (`v12`)** configured and wired for `Morocco`'s 9 standing missions, `Algeria`'s 16 standing missions (including 2 Kilos per `ALG SUB PATROL 1`–`4`), protected `ALG TF ALGER`, group-aware naval Task Force drafting, `ContactType` normalization, 30m AGL NOE attack-helo patrols, UCAV/helo combat-radius caps, rich launch telemetry, and stalled-orbit RTB recall.
- [x] **Escalation Timeline Scheduler ([scen-escalation.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/scen-escalation.lua) `v17`)** updated with pre-sorted stages, `O(1)` cached idle ticks (auto-idle once final stage completes), T+5 to T+162 staggered missions, `WCS(Land)`/`WCS(Surface)` Hold→Tight doctrine switches, dynamic `T+23m` subsea UUV damage injection on `F-85 Navarra`, `T+33m` `A-06 Ysabel`/`P-47 Intrépido` Almería turnback FRAGO, 3 escalation INTEL advisories, `T+85m` `"Spain NPC"` → `"Spain"` full multi-domain force transfer (`u.base` host preservation + nested children) + FRAGO 03 (`TG 410.1`, `Gando AB`), asymmetric `Spain` ↔ `Morocco` co-belligerent posture, and event-driven `Algeria -> Spain` Hostile trigger (plus automatic `ESC_STATE` reset in `devmode.lua` `v6` / `releasemode.lua` `v5`).
- [x] **Initial Scenario Briefing ([scenario-briefing.html](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/Entre%20dos%20Tierras/scenario-briefing.html)):** Self-contained HTML briefing (`Oct 5, 2028, 15:30Z`) with embedded AOO, Spanish Bases, and Long-Range SAM SVG maps, Algeria vs. Morocco & *La Flota* charts, and 2 base64 naval illustrations — strictly pre-war peacetime orders with zero spoilers.

### Remaining Work
- [ ] **MAD Config (`Algeria` & optional `Morocco`):** Populate `CommandCenters`, `LogisticsHubs`, `Sectors`, `AmbushSites`, and `PopUpSites` in [mad-engine.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/MAD%20-%20MANAGER%20Air%20Defence/mad-engine.lua), enable, and wire the `30s` tick event.
- [ ] **NFZ Lift Triggers (`TODO.md`):** Build the handcrafted CMO events lifting Morocco's anti-S-400 NFZ and Algeria's anti-Spain NFZ at the chosen scenario beats.
- [ ] **Check Improved Kilo Kalibr Loadout (`TODO.md`):** Confirm the 2 Russian-fast-tracked Pr. 636.3 Kilos have the longer-range non-export Kalibr variant and document that intelligence warning in the Spain/Algeria briefing.
- [ ] **Ground Forces & Enclaves:** Spawn Ceuta/Melilla armored garrisons + RACTA 4 coastal 155mm artillery, Algerian 2nd/3rd MR mechanized spearheads, and Moroccan Oujda armor/artillery (if desired on the map).
- [ ] **OT & EGS Customization:** Rebrand [ot-tracker.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/OT%20-%20Objective%20Tracker/ot-tracker.lua) and [egs-report.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/EGS%20-%20End%20Game%20Summary/egs-report.lua) from Falklands defaults to *Entre Dos Tierras*, wire `OBJ_*` scoring events + `EVT_EGS_Loss_Logger`, and create Special Actions.
- [x] **Portable DWE Engine (`v4`):** Ported & configured in [dwe-engine.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/DWE%20-%20Dynamic%20Weather%20Engine/dwe-engine.lua) for `Global` + `CEZ_SPAIN`, `CEZ_MED`, and `CEZ_ALGMOR` on `Nature` — just wire the `Scenario is Loaded` + `6h` `DWE.Run()` events in CMO Editor (and run `DWE.Reset()` alongside `NSAP.Cleanup()` before release save).
- [ ] **Final Release Packaging:** Inline all active subsystem scripts (`NSAP`, `OMG`, `ESC`, `MAD`, `OT`, `EGS`, `DWE`, and `EVT_ReleaseMode` [releasemode.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/releasemode.lua)) inside Scenario Events (zero external `ScenEdit_RunScript` paths), verify `Spain` ↔ `Morocco` blind posture, disable/delete `EVT_DevMode` ([devmode.lua](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/CMO-DEV/0.%20Global%20Systems/devmode.lua)), and enable `EVT_ReleaseMode` (`Time = 15:30:01`, `Repeatable = false`) before saving the `.scen`.
