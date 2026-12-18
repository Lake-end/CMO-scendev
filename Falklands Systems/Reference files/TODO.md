# Falklands 2027: Master Scenario Development Roadmap & TODO

This document translates the player experience vision outlined in [Scenario-gameplay-skeleton.md](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/Reference%20files/Scenario-gameplay-skeleton.md), the strategic design in [Design document.md](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/Reference%20files/Design%20document.md), and historical/technical references into an exhaustive systems, scripting, event, and database roadmap.

---

## System Status Overview

| Subsystem | Folder / Component | Status | Description |
| :--- | :--- | :--- | :--- |
| **CTFS** | `Falklands Systems/CTFS/` | **Complete (v20)** | Task Force Selector modal UI, point economy (1 pt = 5h), fleet spawning at `FLEET_SPAWN1-5`, escalation matrix, RN CIC Tactical HUD icons. |
| **DWE** | `Falklands Systems/DWE/` | **Complete (v13)** | Dynamic weather zones, sea state deck limits (SS $\ge$ 6), native engine sync, HTML METOC SITREPs. |
| **REE** | `Falklands Systems/REE/` | **Complete (v17)** | 30-event randomized narrative and operational engine, verified DB3000 v519 threat/distress/false-contact DBIDs, decoupled casualty resolution, media embeds. |
| **GCE** | `Falklands Systems/GCE/` | **Complete (v7 / v6)** | 11 ground zones, NLua 3-arg `unitsBy` pre-filter (<0.05 ms when 0 troops deployed), hourly math loop, supply tether, combat multipliers (CAS/NGFS/ISR), AI counter-offensive with authentic Exocet coastal battery (DBID 1677) and A-4AR bomb strikes. |
| **Loss Tracker** | `Falklands Systems/GCE/` | **Complete (v5)** | Tracks UK asset loss score against the 250-point political withdrawal fail-state threshold. |
| **NSAP** | `Falklands Systems/NSAP/` | **Complete (v28)** | Neutral Sea & Air Provisioner: verified DB3000 v519 civilian shipping hulls (container/bulker/tanker/RoRo/trawlers/research), commercial airliners & passenger loadouts, marine biologics, native RTB autopilot (no waypoint circling), confirmed scenario gateway GUIDs, pure geographic distance-based fleet clustering (name/disband agnostic), forward MPA reconnaissance shipping, concurrent domain quota spawning (30/30/15, total 75). |
| **Event Wiring Guide** | `Reference files/` | **Complete** | Master wiring guide for all 10 scenario events, triggers, milestone unlocks, and special actions in [cmo-event-wiring-guide.md](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/Reference%20files/cmo-event-wiring-guide.md). |
| **Briefings & Intel** | `Reference files/` | **Pending** | Opening OPORD, Intel Briefing, Post-CTFS Orders, Ascension Orders, 600 NM Approach Update. |
| **Logistics & Airbridge**| New subsystem | **Pending** | UK-to-Ascension strategic airbridge (C-17/A400M), ferry flights, cargo depot, UNREP fuel alerts. |
| **Ascension Staging** | New events/logic | **Pending** | Proximity triggers, 2–4 day hasty refit/restow, garrison surrender announcement, local defense. |
| **Threat AI & IADS** | New subsystem | **Pending** | Argentine mainland strike coordinator, CAP rotations, radar blinking, satellite passes, SSK ambushes. |
| **Mine Warfare** | New subsystem | **Pending** | Bay-class USV minesweeper mothership operations, MDM-5 minefield neutralization at landing bays. |
| **Campaign Summary** | `Falklands Systems/EGS/` | **Complete (v2)** | End Game Summary (EGS): standalone *Sea Power*-inspired Campaign Scoreboard (`egs-report.lua`), RN CIC Tactical HUD unit silhouettes, shared KVS objectives, optional `EGS_LOSS_LOG`. |
| **Objective Tracker** | `Falklands Systems/OT/` | **Complete (KISS v1)** | Single-script KVS Objectives HUD (`ot-tracker.lua`) sharing keys with `EGS/objectives-kvs.md`: modeless Special Action default (`ScenEdit_SpecialMessage`) + modal option, collapsible groups, status filters, hidden-until-active, `OT.PreviewMock()`, 100% scenario-portable. |

| **System portability** | New subsystem requirement | **Pending** | All subsystems should be easily portable to other scenarios with minimal changes. No major refactor is currently required, but keep in mind when developing new systems.|

---

## 1. Scenario Setup, Physical Map & Baseline State

- [ ] **1.1 Mount Pleasant & Stanley Initial Physical State**
  - [ ] Add bomb crater runway facility damage to Mount Pleasant Airport (neutralizing runway usage).
  - [ ] Spawn destroyed UK Sky Sabre launchers, Giraffe radars, and wrecked Typhoon aircraft on aprons/dispersals to visually portray the surprise asymmetric drone strike.
  - [ ] Configure Argentine occupying ground units across Stanley and Mount Pleasant.
- [ ] **1.2 In-Theatre Shadowing Unit (`HMS Medway`)**
  - [ ] Position River-class Batch 2 OPV `HMS Medway` offshore Falklands at scenario start.
  - [ ] Apply restrictive ROE (`Weapons Hold`, passive radar, high standoff) and doctrine to shadow Argentine movements without provoking engagement.
- [ ] **1.3 Argentine Surface & Merchant Traffic Clutter**
  - [ ] Populate shipping lanes and fishing zones around East and West Falkland with civilian merchantmen, trawlers, and container vessels to create realistic radar and sonar clutter.
  - [ ] Embed armed Argentine naval vessels (MEKO 360 destroyers, MEKO 140 corvettes, FACs) within the shipping noise to require active player classification.
- [ ] **1.4 UK Mainland & Ascension Base Infrastructure**
  - [ ] Configure RAF Brize Norton (mainland UK) with C-17A Globemaster III and A400M Atlas transport squadrons, plus Voyagers (tankers).
  - [ ] Configure RAF Coningsby / Lossiemouth with Typhoon FGR4 detachments.
  - [ ] Configure Wideawake Airfield (Ascension Island) facilities: runway, fuel bunkering, basic maintenance revetments, parking spaces, and communications relays.

---

## 2. Narrative, Briefings & Player Orders Suite

- [ ] **2.1 Initial Operational Order (OPORD) Briefing Window**
  - [ ] Build introductory modal HTML dialog (`UI_CallAdvancedHTMLDialog`) opening on scenario load prior to or alongside CTFS.
  - [ ] Detail the Boxing Day 2027 surprise attack: merchant-launched swarm drones, runway cratering, loss of the RAF detachment, and MoD emergency deployment orders.
- [ ] **2.2 Strategic Intelligence Briefing Window (`Intel-briefing.md`)**
  - [ ] Create interactive military dossier detailing Argentine diplomatic alignment and foreign military acquisitions:
    - [ ] South Korea: Type 209-1200 modernizations, KM-SAM Block I (Cheongung).
    - [ ] Israel: Second-hand PAC-2 Patriot batteries, Gabriel V anti-ship missiles.
    - [ ] United States: NASAMS II medium-range SAM batteries.
    - [ ] Greece: Upgraded HAWK XXI air defense batteries.
    - [ ] Denmark / Regional: F-16AM/BM Fighting Falcons armed with AIM-120 AMRAAM.
  - [ ] Detail Argentine commercial satellite imaging partnerships providing over-the-horizon reconnaissance.
- [ ] **2.3 Post-CTFS Departure Orders Window**
  - [ ] Create modal order dispatch triggered immediately after CTFS fleet launch:
    - [ ] Instruct player to construct logical surface groups (CSG at best speed, Amphibious/Auxiliary logistics group with escort screen).
    - [ ] Direct purchased SSNs (e.g., *Astute*) to proceed directly to the Falklands operational area at high sprint speed.
    - [ ] Instruct main task group to navigate 3,800 NM south to Ascension Island for staging.
    - [ ] Direct the initiation of the UK-to-Ascension strategic airbridge.
- [ ] **2.4 Ascension Arrival Staging & Fall of Falklands Briefing**
  - [ ] Modal dispatch triggered when the fleet reaches Ascension:
    - [ ] Official news release and MoD dispatch confirming the unconditional surrender of the isolated British military garrison in Stanley.
    - [ ] Staging orders: fuel bunkering, cross-decking of cargo, combat loading of amphibious forces.
- [ ] **2.5 Falklands Approaches Operational Update (~600 NM Out)**
  - [ ] Operational dispatch initiating the combat phase:
    - [ ] ROE transitions to `Weapons Free` against confirmed Argentine military targets.
    - [ ] Activates mandatory 6-hour GCE SITREP event stream.
    - [ ] Authorizes long-range ISR flights (Wedgetail, Rivet Joint, Poseidon, Protector).

---

## 3. Logistics, Strategic Transit & UNREP Monitoring

- [ ] **3.1 Strategic Airbridge Engine (`UK -> Ascension`)**
  - [ ] Create automated logistics tracking script between RAF Brize Norton and Ascension Island.
  - [ ] **C-17A Globemaster Flights**:
    - [ ] Track delivery of heavy ammunition, F-35B carrier spare parts, aircraft maintenance gear, airfield ground support equipment, and field medical units.
  - [ ] **A400M Atlas Flights**:
    - [ ] Track delivery of palletized rations, small arms/mortar ammunition, water purification units, light tactical vehicles (Jackal, Coyote, quad bikes), and Container Delivery System (CDS) airdrop pallets.
  - [ ] **Ascension Inventory Accumulator**:
    - [ ] Store delivered cargo quantities in the Scenario Key-Value store (`ASCENSION_AMMO_TONS`, `ASCENSION_PARTS_READY`, `ASCENSION_VEHICLES`).
- [ ] **3.2 Typhoon Ferry Flight Script**
  - [ ] Implement ferry flight mission profile for 4–6 Typhoon FGR4s from UK to Ascension.
  - [ ] Integrate Voyager MRTT tanker tracks for mid-air refueling along the Atlantic transit corridor.
- [ ] **3.3 UNREP Proactive Fuel Warning System**
  - [ ] Create periodic fuel monitoring loop checking UK surface combatants and escorts.
  - [ ] Raise high-visibility operational warnings when any combatant's propulsion fuel drops below 35% and 20%, prompting player to maneuver near RFA Tide-class/Wave-class tankers to initiate UNREP.
  - [ ] Penalize dead-in-the-water or fuel-exhausted combatants with vulnerability flags in REE.

---

## 4. Ascension Island Mid-Way Staging Operations

- [ ] **4.1 Arrival Detection & Staging Triggers**
  - [ ] Define polygon reference point zone `AREA_ASCENSION_BOX` around Wideawake Airfield and anchorages.
  - [ ] Trigger carrier arrival milestone (`UK_CARRIER_ARRIVES_ASCENSION = "true"`) when flagship `HMS Queen Elizabeth` enters zone.
  - [ ] Trigger amphibious arrival milestone (`UK_BAYCLASS_ARRIVES_ASCENSION = "true"`) when `RFA Lyme Bay` enters zone.
- [ ] **4.2 Ascension Staging & Combat Reorganization Delay**
  - [ ] Implement interactive Staging Dialog offering choices:
    - [ ] *Hasty Reorganization (48 hours)*: Minimal turnaround, partial stores restow, small GCE supply penalty.
    - [ ] *Full Combat Stow & Embarkation (96 hours)*: Complete redistribution of ammunition, landing craft combat-loaded, troops fully embarked, full GCE supply bonuses unlocked.
  - [ ] Advance scenario clock (`ScenEdit_SetTime`) by the chosen staging interval upon confirmation.
- [ ] **4.3 Ascension Defense & Asymmetric Counter-Threats**
  - [ ] Script Argentine covert/asymmetric harassment events while fleet is staged at Ascension:
    - [ ] Commercial vessel launching improvised loitering munitions / suicide UAVs towards anchored ships or Wideawake fuel tanks.
    - [ ] Suspected submarine contact reported off English Bay requiring active ASW helo screening.
  - [ ] Require player to maintain local CAP (Typhoon) and ASW patrol (Merlin HM2) during staging.

###### Logitics goals for the player
* When each milestone is achieved (carrier leaves Ascension towards Falkands, arrives in Falkands AOO, when transport arrive to Ascension etc. these can be used to give either points or strenthten the opposition)
* When enough logistics mass is achieved on Ascension to deploy the TF and keep it sustained
* 

---

## 5. Theatre Intelligence, Surveillance & Argentine Reconnaissance

- [ ] **5.1 Commercial Satellite Surveillance Engine**
  - [ ] Model periodic Argentine commercial SAR / optical satellite overflights (e.g., every 8–12 hours).
  - [ ] When a satellite passes over the UK Task Force, calculate detection probability based on fleet EMCON (radar emissions), fleet size, and cloud cover from DWE.
  - [ ] On successful detection, update Argentine AI strike coordinator with UK fleet position coordinates.
- [ ] **5.2 Maritime Patrol Aircraft (MPA) Reconnaissance**
  - [ ] Implement Argentine P-3C Orion and Beechcraft Super King Air 200 maritime surveillance tracks.
  - [ ] Program aggressive standoff radar sweeps and sonobuoy drops in expected UK approach corridors.
- [ ] **5.3 UK High-Value ISR Platform Integrations**
  - [ ] Link physical flight time of E-7A Wedgetail (AEW&C), RC-135W Rivet Joint (SIGINT), P-8A Poseidon (MPA), and Protector RG1 (MALE UAV) within `ZONE_FALKLANDS_ISR` directly to GCE bonus multipliers.
  - [ ] SIGINT emitter identification: RC-135 flights reveal exact locations and DBIDs of Argentine radar batteries on the islands.
  - [ ] Insert special forces teams on the Islands with submarines (new CMO version now supports submarine cargo operations)

---

## 6. Argentine Threat AI, IADS & Combat Execution

- [ ] **6.1 Argentine Air Force (FAA) Mainland Strike Coordinator**
  - [ ] Configure mainland airbases: Rio Gallegos, Rio Grande, Comodoro Rivadavia.
  - [ ] Build dynamic strike coordinator script:
    - [ ] **F-16AM Block 20**: Configured for high-altitude BVR sweeps (AIM-120C) and precision standoff strikes with glide bombs / Maverick.
    - [ ] **A-4AR Fightinghawk**: Low-level maritime strike profiles with anti-ship missiles and iron bombs.
    - [ ] **Super Etendard / Modernized Attack Craft**: Anti-ship cruise missile launches (AM.39 Exocet, Gabriel V).
  - [ ] Implement squadron fatigue/rotation logic to prevent Argentine AI from expending all aircraft in a single uncoordinated wave.
- [ ] **6.2 AI Defense Gap Exploitation Logic**
  - [ ] Script monitor that evaluates UK fleet air defense posture:
    - [ ] Checks whether Type 45 SAM radar (Sampson) is emitting or silent.
    - [ ] Checks whether UK F-35B CAP is currently airborne within 80 NM of the task force.
  - [ ] If UK air defenses are down, absent, or refueling, Argentine AI immediately launches low-altitude dash strikes.
- [ ] **6.3 Interception of UK ISR Assets**
  - [ ] Script long-range Argentine F-16 intercept scrambles if unescorted UK ISR platforms (Wedgetail, Rivet Joint, P-8) venture within 150 NM of mainland bases or 80 NM of the islands without fighter escort.
- [ ] **6.4 Argentine Integrated Air Defense System (IADS) Radar Blinking**
  - [ ] Deploy Argentine SAM batteries: PAC-2 Patriot, KM-SAM Block I, NASAMS II, HAWK XXI, and Skyguard/Oerlikon around Stanley and Mount Pleasant.
  - [ ] Implement emission control (EMCON) script:
    - [ ] Radars stay passive/silent until UK strike aircraft enter the weapon engagement zone (WEZ).
    - [ ] Radars blink off and reposition if anti-radiation missiles (ARMs) or AGM-88/SPEAR-EW are detected in flight.
- [ ] **6.5 Mobile Shore-Based Anti-Ship Missile (SSM) Batteries**
  - [ ] Deploy camouflaged truck-mounted Exocet / Gabriel V batteries along the coastlines of East and West Falkland.
  - [ ] Script ambush triggers that fire only when UK capital ships approach within 25 NM of shore, then relocate to secondary hides.
- [ ] **6.6 Argentine Diesel Submarine (SSK) Patrol Logic**
  - [ ] Deploy Argentine Type 209-1200 SSKs in shallow-water choke points: Falkland Sound, San Carlos Water, and northern approaches.
  - [ ] Program creeping speeds (2–4 knots) and silent battery-drive logic to minimize acoustic detection by Type 23 frigate CAPTAS-4 towed arrays.

---

## 7. Amphibious Warfare & Mine Clearance Operations

- [ ] **7.1 Seeding Argentine Coastal Minefields**
  - [ ] Place MDM-5 and moored bottom minefields in historical landing bays: San Carlos Bay, Teal Inlet, Bluff Cove, and Berkeley Sound.
  - [ ] Configure mine density based on the Argentine Escalation Matrix from CTFS.
- [ ] **7.2 Bay-Class Mothership & Unmanned Mine Sweeper (USV) Mechanics**
  - [ ] Designate Bay-class auxiliary (e.g., `RFA Lyme Bay` or `Mounts Bay`) as the MCMV mothership.
  - [ ] Implement deployment script spawning autonomous minehunting USVs (e.g., RN ARCIMS / SWEEP systems).
  - [ ] Create search and sweep patrol patterns for USVs across designated landing polygons.
- [ ] **7.3 Mine Clearance Verification & Beachhead Activation**
  - [ ] Script mine detonation/neutralization counter per zone.
  - [ ] Once mine threat is reduced below threshold, mark the landing beach as `BEACHHEAD GREEN`.
  - [ ] Emit notification dispatch allowing amphibious assault ships (LPD / Bay-class) to safely close within 3 NM of shore without striking mines.
- [ ] **7.4 Amphibious Landings & Infiltration**
  - [ ] Escort amphibious assault ships close to shore to launch landing craft (LCVP, LCU) and helicopter air-assault waves.
  - [ ] Offload Royal Marines, vehicles, and ammunition, triggering physical map deletion and high-volume CP injection into the GCE coastal zone.

---

## 8. Ground Control Engine (GCE) Integration & Physical Linkages

- [ ] **8.1 Scenario Reference Point Polygon Setup**
  - [ ] Define the 11 physical GCE zone polygons in the scenario editor: San Carlos, Bluff Cove, Goose Green, Mt Kent, Falkland Sound, Port Howard, Fox Bay, Teal Inlet, Pebble Island, Stanley, Mount Pleasant.
  - [ ] Create dynamic text label reference points for each zone to display real-time control percentages (`[Zone: 65% UK]`).
- [ ] **8.2 Physical Strike Linkage to GCE Combat Power**
  - [ ] Script trigger: When player destroys physical Argentine command bunkers, communication towers, or ammo depots on the map, inflict direct CP penalties (-50 to -150 CP) on the defending Argentine force in that zone.
  - [ ] Script trigger: Destroying Argentine shore batteries reduces Argentine defensive fire multipliers.
- [ ] **8.3 Supply Tether Physical Enforcers**
  - [ ] Ensure presence of an amphibious ship or fleet replenishment vessel within 15 NM of the coastal zone maintains the 24-hour supply tether timer (`GCE_TETHER_<ZONE>`).
  - [ ] Display visual warnings if the supply ship withdraws or is sunk.
- [ ] **8.4 Base Handover (85% Threshold) Verification**
  - [ ] Verify dynamic flipping of Mount Pleasant and Stanley airfield facilities and surviving equipment to UK ownership once UK control reaches 85%.

---

## 9. Endgame Operations & "Sea Power" Interactive Summary

- [ ] **9.1 Strategic Victory Condition Verification**
  - [ ] Verify victory trigger when Mount Pleasant, Stanley, and at least 6 minor zones are secured simultaneously, and remaining Argentine naval/air assets are neutralized.
- [ ] **9.2 Post-Liberation Ferry & Consolidation Missions**
  - [ ] Upon base handover of Mount Pleasant:
    - [ ] Display modal orders to ferry 6 RAF Typhoon fighters from Ascension to Mount Pleasant.
    - [ ] Dispatch C-17 flights to transport replacement air defense radar systems and Land Ceptor / Sky Sabre SAM batteries to secure the islands against future threats.
- [ ] **9.3 Global Campaign Telemetry Collector**
  - [ ] Create background telemetry accumulator tracking statistics across the entire campaign:
    - [ ] Total campaign duration (days/hours) and departure delay chosen in CTFS.
    - [ ] Total weapon expenditure ledger (Aster 30, Aster 15, Sea Ceptor, Spear 3, Meteor, Paveway IV, Brimstone, Exocet, Tomahawk).
    - [ ] Complete loss manifest: UK ships/aircraft lost vs Argentine ships/submarines sunk and aircraft shot down.
    - [ ] Air combat statistics: F-35B and Typhoon air-to-air kills vs Argentine F-16 and A-4 losses.
    - [ ] Ground war timeline: Dates each zone was secured, casualty ratios, CAS sorties flown, NGFS rounds fired.
    - [ ] Logistics summary: Tonnage of fuel, ammunition, and stores transferred via UNREP and airbridge.
- [ ] **9.4 Interactive HTML Campaign Summary Dialog (*Sea Power* Style)**
  - [ ] Build a rich, militarized HTML/CSS modal dialog (`UI_CallAdvancedHTMLDialog`) inspired by *Sea Power: Pacific Strike 85*:
    - [ ] Visual campaign evaluation badge: *Decisive Strategic Victory*, *Pyrrhic Liberation*, *Marginal Victory*.
    - [ ] Interactive tabs: Strategic Overview, Naval Losses, Air Battle Ledger, Ground Liberation Map, Logistics & Expenditures.
    - [ ] Dynamic charts and stat cards comparing UK vs Argentine forces.
    - [ ] Final narrative SITREP detailing the geopolitical aftermath of the 2027 Falklands War.

---

## 10. Pre-Release Packaging, Testing & Optimization

- [ ] **10.1 Automated Subsystem Validation**
  - [ ] Maintain and run NLua-based test runners verifying syntax and runtime compilation of all scripts.
  - [ ] Execute stress tests on GCE math loop, DWE weather shifts, and REE event queues.
- [ ] **10.2 Pre-Release Packaging Sweep**
  - [ ] Replace all `ScenEdit_RunScript` disk loader calls in CMO Event Actions with the complete, inline Lua script text.
  - [ ] Set `FALKL_DEV_MODE = "false"` in the scenario Key-Value store to disable debug telemetry and force-event flags.
  - [ ] Validate zero-dependency execution on a clean CMO installation without external file references.
- [ ] **10.3 Version Header & Reference Maintenance**
  - [ ] Ensure all modified and new Lua scripts carry standard version headers (`v1 -> v2`).
  - [ ] Document all newly discovered CMO engine quirks, DBIDs, and GUIDs in the appropriate reference files under `Reference files/`.

## 11. Refactoring of all systems

- All remaining systems should be made por across scenarios, regardless of the scenario's core theme or setting. System should be parametrized.
- EGS, NSAP and OT have already been moved under CMO-DEV/0. Global Systems folder
