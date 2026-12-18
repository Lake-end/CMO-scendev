# JEF Missions — "The Grey War" Campaign (Autumn 2028)

Unified development workspace for four linked UK / Joint Expeditionary Force (JEF) scenarios in **Command: Modern Operations (CMO)**, built inside a single shared project folder (`CMO-DEV\JEF missions`).

Rather than developing each mission in isolation, all four scenarios share a common suite of modular global subsystems while keeping their individual tactical scopes distinct. Cross-scenario continuity and persistent force/infrastructure states will be tracked using the new **CMO Campaign Engine** (currently under development and untested).

- **Source Design Document:** *The british (JEF) scenarios* — [Local Copy](Reference%20files/The%20british%20%28JEF%29%20scenarios.md) | [Google Docs](https://docs.google.com/document/d/1FMhaOPO-77sv9uv-WXNxDZ2hJrklZ6wcSsvJ2g2KE_s/edit)
- **Strategic & Doctrine References:**
  - *IISS — Gauging the Gap: The Greenland–Iceland–United Kingdom Gap* — [Local PDF](Reference%20files/gauging-the-gap_the-greenlandicelandunited-kingdom-gap_a-strategic-assessment.pdf) | [Online PDF](https://www.iiss.org/globalassets/media-library---content--migration/files/research-papers/2022/05/gauging-the-gap_the-greenlandicelandunited-kingdom-gap_a-strategic-assessment.pdf)
  - *World War 3.0: Lessons from 2030* (The Air & Space Power Association, May 2026) — [Local PDF](Reference%20files/World-War-3-Lessons-from-Tomorrow.pdf) | [Online PDF](https://airspacepower.com/wp-content/uploads/2026/05/World-War-3-Lessons-from-Tomorrow.pdf)
  - *UK Air and Space Power in a More Dangerous World — 10 Perspectives* (The Air & Space Power Association) — [Local PDF](Reference%20files/UK%20Air%20and%20Space%20Power%20in%20a%20More%20Dangerous%20World%20-%2010%20Perspectives.pdf) | [Online PDF](https://airspacepower.com/wp-content/uploads/UK%20Air%20and%20Space%20Power%20in%20a%20More%20Dangerous%20World%20-%2010%20Perspectives.pdf)

---

## 1. Campaign Background — "The Grey War" (Autumn 2028)

All four scenarios take place in a hypothetical **Autumn 2028** escalation timeline following the US departure from NATO:

- **Rearmament & Accelerated Procurement:** Both Europe/NATO and Russia have heavily funneled resources into rearmament. Accelerated NATO defense programs bring some ships, submarines, aircraft, and weapons originally expected in 2029–2030 into operational service by late 2028. Russia has replaced substantial losses from Ukraine and completed selected military procurement despite EU sanctions, backed by support from China, North Korea, and Iran (among smaller states).
- **The Grey War (Pre-War Hybrid Phase):** War is preceded by a prolonged hybrid campaign aimed at weakening a US-less NATO and EU—seabed cable sabotage, shadow fleet operations, cyber attacks, weaponized migration crises, political polarization, and sabotage of EU infrastructure and companies.
- **Concurrent War-Outbreak Theater Events:**
  - **Finland:** The Finnish Defence Forces have executed full dispersal according to war plans—aircraft operating out of forest highway FARPs, with naval and army units dispersed from bases. Russia opens with massive drone, ballistic missile, and cruise missile salvos, followed by air strikes destroying all main Finnish airbases.
  - **Sweden / Gotland:** Russian forces attack Gotland and destroy Visby airport. Sweden suffers heavy aircraft and ship losses defending the island, but repulses the landing force for now.
  - **North Atlantic:** Russia attacks a Canadian-led multinational military convoy transporting a Canadian heavy brigade to Germany.
  - **Baltics:** Constant drone attacks accompany Russian armored spearheads pushing across the borders; stopping them will require considerable effort and losses.

---

## 2. Shared Subsystems & Campaign Persistence

This project leverages modular engines from `..\0. Global Systems\` alongside the in-development cloud campaign backend:

| Subsystem | Role in JEF Missions | Workspace Path | Status |
| :--- | :--- | :--- | :--- |
| **EGS** *(End Game Summary)* | Scenario-end scoreboard, losses, and objective report modal | [EGS - End Game Summary](../0.%20Global%20Systems/EGS%20-%20End%20Game%20Summary/README.md) | Ready |
| **MAD** *(MANAGER Air Defence)* | AI IADS/GBAD EMCON, SAM ambushes, hidden sites, C2/logistics sustainment (key for Scenario 4) | [MAD - MANAGER Air Defence](../0.%20Global%20Systems/MAD%20-%20MANAGER%20Air%20Defence/README.md) | Ready |
| **NSAP** *(Neutral Sea & Air Provisioner)* | Dynamic civil air traffic, merchant shipping, biologics, and Trojan/shadow-fleet escalation | [NSAP - Neutral Sea Air Provisioner](../0.%20Global%20Systems/NSAP%20-%20Neutral%20Sea%20Air%20Provisioner/README.md) | Ready |
| **OMG** *(Opponent Mission Generator)* | AI mission replenishment and dynamic opponent tasking | [OMG - Opponent Mission Generator](../0.%20Global%20Systems/OMG%20-%20Opponent%20Mission%20Generator/README.md) | Ready |
| **OT** *(Objective Tracker)* | On-demand in-scenario player objectives HUD | [OT - Objective Tracker](../0.%20Global%20Systems/OT%20-%20Objective%20Tracker/README.md) | Ready |
| **DWE** *(Dynamic Weather Engine)* | Multi-zone weather, CMO sea-state sync, and flight-deck limits | [DWE - Dynamic Weather Engine](../0.%20Global%20Systems/DWE%20-%20Dynamic%20Weather%20Engine/) | **Pending Decoupling** — target folder is empty; source in [Falklands DWE](../Falklands%20Systems/DWE/weather-engine2.lua) still needs Falklands-decoupling/generalization (matching NSAP) |
| **CMO Campaign Engine** | Cross-scenario state persistence (unit attrition, damage, `CAMP_*` flags) via Firebase + WebView2 | [CLOUD-CAMPAIGN-DESIGN.md](../../CMO%20campaign-engine/CLOUD-CAMPAIGN-DESIGN.md) | **In Development / Untested** — to be piloted across these 4 linked scenarios |

---

## 3. The 4 Linked Scenarios

### Scenario 1: *Shadow of the Cable*
- **Reference Document:** [01-shadow-of-the-cable-reference.md](Reference%20files/01-shadow-of-the-cable-reference.md)
- **ORBAT:** [01-shadow-of-the-cable/ORBAT.md](01-shadow-of-the-cable/ORBAT.md)
- **Premise:** Hybrid war phase in the North Sea. Russian GUGI assets seek to compromise seabed cables and gas pipelines while a *Yasen-M* class submarine attempts to sneak into the Atlantic as a prelude to later strikes. Meanwhile, 3 suspicious cargo ships (disguised drone motherships destined for later attacks on the British Isles) transit westward toward the Atlantic/US approaches.
- **Objectives:**
  - **Russia:** Compromise seabed cables and pipelines; slip the *Yasen-M* through the GIUK Gap.
  - **Player:** Detect and track the submarine; detect and prevent damage to cables and pipelines.
- **Key Concepts:**
  - Limited available resources.
  - Focus on detection, tracking, and attribution rather than open kinetic action.
- **Primary Subsystems:** `NSAP` (civil shipping, shadow/Trojan vessels, biologics), `DWE`, `OT`, `EGS`, `OMG`, `CMO Campaign Engine`.
- **Campaign Continuity:**
  - Whether the *Yasen-M* makes it through the GIUK Gap.
  - Whether seabed cables/pipelines are damaged.

---

### Scenario 2: *Breaking Through the Gap*
- **Reference Document:** [02-breaking-through-the-gap-reference.md](Reference%20files/02-breaking-through-the-gap-reference.md)
- **ORBAT:** [02-breaking-through-the-gap/ORBAT.md](02-breaking-through-the-gap/ORBAT.md)
- **Premise:** A modern take on classic GIUK Gap scenarios, echoing *Bismarck*'s WWII breakout. Russia applies divide-and-conquer strategy to tie down major European naval assets in the Atlantic so they cannot reinforce the beleaguered Baltics, Finland, and Sweden. A Russian Surface Action Group (SAG) and submarines break out toward the North Atlantic while an attack on Keflavik takes place simultaneously with the attack on the British Isles *(open design question: whether Keflavik and the UK strike remain separate scenarios)*.
- **Objectives:**
  - **Russia:** Cripple Keflavik; destroy radar stations in Iceland and the Faroes plus the SIGINT station on the North Sea island; break out into the Atlantic with submarines and the SAG.
  - **Player:** Earn points by tracking and destroying submarines and damaging the SAG. Narratively, the player lacks sufficient forces to fully destroy the SAG or stop all submarines, setting up follow-on North Atlantic action.
- **Key Concepts:**
  - Player does not have enough assets to kill or defend everything; the SAG and some submarines are expected to reach the Atlantic.
  - A *Queen Elizabeth*-class aircraft carrier is operating in the High North when war begins with only a limited "peacetime" escort and reduced air wing; exposed, it must execute a fighting retreat toward the British Isles and land-based air cover.
  - **Standing NATO Maritime Group 1 (`SNMG1`)** plays an active role in contesting the GIUK Gap.
- **Primary Subsystems:** `NSAP`, `DWE`, `OMG`, `OT`, `EGS`, `CMO Campaign Engine`.
- **Campaign Continuity:**
  - Number of Russian submarines that break through into the Atlantic.
  - Damage sustained by the QE Carrier Strike Group (CSG).
  - Damage sustained by the Russian SAG.
  - Destruction of Keflavik and the regional radar/SIGINT sites (intended to always occur).

---

### Scenario 3: *Battle for Britain*
- **Reference Document:** [03-battle-for-britain-reference.md](Reference%20files/03-battle-for-britain-reference.md)
- **ORBAT:** [03-battle-for-britain/ORBAT.md](03-battle-for-britain/ORBAT.md)
- **Premise:** A modern take on the Battle of Britain—a short, intense defense lasting a few hours against mass drone swarms (launched from disguised civilian transport/motherships positioned to the north, west, and possibly the English Channel) combined with cruise missiles (and possibly ballistic missiles) from submarines and bombers approaching from the north. By attacking from unexpected western and northern axes and concealed merchant shipping, Russia bypasses the NATO buffer states the UK relied on.
- **Key Targets:**
  - **Military:** *Vanguard*-class submarine facilities, naval forces docked on piers, airfields, EW radars, and air defenses.
  - **Civilian:** Important power facilities and other critical national infrastructure *(to be further defined)*.
- **Key Concepts:**
  - Unprepared UK defenses facing no pre-warning and meager GBAD, forcing heavy reliance on the RAF and **every available asset** (Royal Navy ships, Army helicopters, etc.) to down drones and cruise missiles.
  - **Target Prioritization:** The player cannot intercept everything and must choose which targets to defend and which leakers to accept; different targets carry weighted point penalties (requires a defined target priority list).
  - After weathering the initial multi-hour barrage, the player may counter-strike nearby disguised drone motherships and conduct shadow fleet seizures.
- **Primary Subsystems:** `NSAP` (civil air/sea & disguised drone motherships), `DWE`, `OMG`, `OT`, `EGS`, `CMO Campaign Engine`.
- **Campaign Continuity:**
  - UK air/naval/GBAD losses.
  - Damage to critical UK military bases and infrastructure.

---

### Scenario 4: *North of the Bear Gap*
- **Reference Document:** [04-north-of-the-bear-gap-reference.md](Reference%20files/04-north-of-the-bear-gap-reference.md)
- **ORBAT:** [04-north-of-the-bear-gap/ORBAT.md](04-north-of-the-bear-gap/ORBAT.md)
- **Premise:** Longer-war NATO/JEF counter-offensive taking place **days after war breaks out (not immediately)**, pushing back into the Norwegian Sea to relieve pressure on the Nordics. The multi-day interval sets up the CSG's counter-stroke: the player must reinforce air squadrons, replenish munitions and fuel, and relieve escorts—directly reflecting the state of the CSG from Scenario 2. The Kola Peninsula and Bastion are heavily defended; **strikes against Kola/Bastion strategic targets are strictly forbidden** due to fear of nuclear escalation.
- **Objectives:**
  - **Russia:** Defend Kola and the Bastion; sink the NATO/JEF CSG.
  - **Player:** Push the CSG into the Norwegian Sea, sustain CAPs over Northern Norway, and conduct strike operations against nearby S-400 sites and ballistic missile launchers.
- **Key Concepts:**
  - Combined air and sea campaign featuring the reinforced CSG and Norwegian Air Force.
  - Integrated Bastion & Kola A2/AD managed with the **MAD** subsystem.
  - Strict Rules of Engagement prohibiting strikes on strategic Kola/Bastion targets.
- **Primary Subsystems:** `MAD` (Bastion/Kola IADS), `OMG`, `NSAP`, `DWE`, `OT`, `EGS`, `CMO Campaign Engine`.
- **Campaign Continuity:**
  - Fate of the CSG.
  - Fate of critical Russian A2/AD targets.
  - CSG and Norwegian Air Force losses.

---

## 4. Cross-Scenario Continuity Matrix

| Source Scenario | Tracked Outcome / State | Downstream Impact | Planned Tracking Mechanism |
| :--- | :--- | :--- | :--- |
| **1. Shadow of the Cable** | *Yasen-M* GIUK transit outcome | Submarine threat/positioning in Scenarios 2–3 | `CAMP_*` flag / unit state in Campaign Engine |
| **1. Shadow of the Cable** | Seabed cable & pipeline damage | Communications/infrastructure penalties in later missions | `CAMP_*` flag in Campaign Engine |
| **2. Breaking Through the Gap** | Number of subs reaching the Atlantic | Threat density in follow-on North Atlantic / UK missions | `CAMP_*` count / unit snapshot |
| **2. Breaking Through the Gap** | QE CSG & Russian SAG damage | CSG reinforcement, escort relief, and ship availability in Scenario 4 | Unit survival, DP, ammo/fuel, component damage |
| **2. Breaking Through the Gap** | Keflavik & Iceland/Faroes/North Sea radar destruction | Baseline northern situational awareness loss (expected outcome) | `CAMP_*` state / Scenario 3–4 setup |
| **3. Battle for Britain** | UK losses & critical base damage | Available RAF/RN assets, basing, and sortie generation in Scenario 4 | `CAMP_*` flags & unit/facility snapshots |
| **4. North of the Bear Gap** | CSG fate, A2/AD attrition, CSG/Norway losses | Campaign conclusion / AAR & theater outcome | Final Campaign Engine AAR snapshot & `EGS` |

---

## 5. Initial Development Roadmap

- [ ] **Decouple DWE:** Refactor [weather-engine2.lua](../Falklands%20Systems/DWE/weather-engine2.lua) out of `Falklands Systems` into [DWE - Dynamic Weather Engine](../0.%20Global%20Systems/DWE%20-%20Dynamic%20Weather%20Engine/) as a scenario-agnostic global subsystem (matching `NSAP`, `MAD`, `OMG`, `OT`, `EGS`).
- [x] **Define Folder & Scenario Convention:** Created per-scenario subfolders (`01-shadow-of-the-cable\`, `02-breaking-through-the-gap\`, `03-battle-for-britain\`, `04-north-of-the-bear-gap\`) with initial `ORBAT.md` files.
- [ ] **Pilot CMO Campaign Engine:** Define the `CAMP_*` key schema and persistent unit/facility groups in [cloud-campaign-core.lua](../../CMO%20campaign-engine/cloud-campaign-core.lua) and run end-to-end tests.
- [ ] **Scenario 3 Target Priority List & Civilian Targets:** Finalize UK military/civilian target list and point-penalty weights for *Battle for Britain*.
- [ ] **Scenario 2 Scope Decision:** Confirm whether the Keflavik strike stays integrated in *Breaking Through the Gap* or spins into a separate concurrent mission.

---

## 6. Key Reference Takeaways (ASPA Publications)

Both downloaded [The Air & Space Power Association (ASPA)](https://airspacepower.com/) publications in `Reference files/` closely mirror the setting and force-design challenges of these four JEF scenarios:

### *World War 3.0: Lessons from 2030* (May 2026)
- **Hybrid & Subsea Initiation (Scenario 1 relevance):** Depicts simultaneous pre-war escalation via cyber/physical attacks on UK data centres, Russian submersible sabotage of North Atlantic subsea data cables off the Scilly Isles, co-orbital ASAT GPS timing disruption (*Burevestnik*), and ambiguous Tu-95 Bear airspace probes where peacetime QRA ROEs prevent engagement.
- **High North & Faroes–Iceland Gap (Scenarios 2 & 4 relevance):**
  - *Steadfast Defender*-style multinational CSG (`HMS Prince of Wales`, Type 45, Type 26, Norwegian/German/Dutch escorts) pulled back westward when 4 *Severodvinsk*/*Yasen-M* SSNs go missing and Murmansk *Zircon* preparations (~1,000 km envelope) shift the risk calculus.
  - UK/Allied ISR & ASW architecture: RAF `P-8A Poseidon` (Lossiemouth & Aldergrove FOB), Norwegian/German P-8s, marinised `MQ-9B Protector` dispensing sonobuoys, `E-7A Wedgetail` (<5 airframes) + NATO `E-3A`, `Rivet Joint`, new `ME-11B HADES` (`UK-US HADES` stand-off ISR/ELINT with air-launched effects), dual-capable boom/hose `Voyager` tankers, `A400M Atlas` Arctic FARP logistics, and stratospheric HAPS/balloons—highlighting severe tanker, crew, and sonobuoy scarcity.
  - RAF **Agile Combat Employment (ACE):** Typhoons dispersing to Scandinavian road strips/FOBs cross-serviced by Swedish, Finnish, and Norwegian crews, plus dual-use UK airfields (e.g., Doncaster Sheffield) for tankers/transports.
- **Multi-Axis UK Attack & *Battle for Britain* (Scenario 3 relevance):**
  - Models a *Yasen-M* that slipped the GIUK blockade firing SS-N-33 `Zircon` and `Kalibr` at UK south-coast naval bases, GCHQ, and C2 nodes, synchronized with ~60 stealthy one-way attack drones launched from a disguised Russian "shadow fleet" supertanker in the SW approaches and 80–100 `Kh-101`/`Kalibr` missiles from LRA bombers to the north (plus covert containerised drone launches against commercial airfields).
  - Illustrates UK air defense mechanics under **Digital Targeting Web (DTW)** (`HMS Dragon` Type 45 Sampson radar + `MQ-9B` cueing Typhoons armed with `APKWS` rockets, `Meteor`, and SRAAMs), `E-7` managing a rear "Bomb Squad" leaker-intercept CAP, and why scarce Type 45 / Patriot / `Sky Sabre` leave most UK targets reliant on passive hardening or interception out to sea.
- **Offensive Counter-Air / DEAD & Escalation (Scenario 4 relevance):** `F-35A` (`SPEAR 3` swarms) paired with `StormShroud` EW Autonomous Collaborative Platforms, UK-EW-modified `MALD` decoys, Typhoon E-scan radar ESM, and `HADES`/`Rivet Joint` BDA against S-500—alongside strict nuclear escalation constraints.

### *UK Air and Space Power in a More Dangerous World — 10 Perspectives*
- **Force Sizing & Stamina:** Notes the RAF is ~1/3 its Cold War size (7 Typhoon squadrons stretched across QRA and overseas commitments) with lean spares, munitions stockpiles, and concentrated Main Operating Bases vulnerable to a surprise blow.
- **UK Homeland IAMD Reality:** Highlights that the UK is most exposed to long-range air-launched cruise missiles from the North and drone swarms rather than short-range rockets; current UK IAMD (`Typhoon`, `Type 45`, `Sky Sabre`, deployable radars, space missile-warning) cannot protect every site—reinforcing Scenario 3's target-prioritization mechanic.
- **Space & Electromagnetic Dependence:** Emphasizes PNT/SATCOM/ISR fragility against ASAT/cyber/EW disruption and the necessity of electronic warfare, redundancy, and reversionary/autonomous C2.
