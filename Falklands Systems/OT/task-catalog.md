# Objective Tracker (OT): Master Task Catalog & Specification

This document serves as the authoritative definition and reference catalog for all **17 campaign tasks and operational directives** managed by the **Objective Tracker (OT)** across the 4 chronological phases of *Falklands 2027*.

---

## 1. Architecture Overview: How Tasks Work

Every task in the Objective Tracker is:
1. **Registered in Lua:** Stored in `OT.Tasks` inside [`OT/core.lua`](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Falklands%20Systems/OT/core.lua).
2. **Evaluated Dynamically:** Each task contains an autonomous `evaluator` function that inspects the simulation state every hour (or on-demand). **Zero manual Scenario Editor event triggers are needed per task.**
3. **Cross-System Integration:** Evaluators dynamically query data across:
   * **GCE (Ground Control Engine):** `ZCTRL_<ZONE>_CTRL_PCT` and `ZCTRL_<ZONE>_SECURED`.
   * **Loss Tracker:** `GCE_LOSS_SCORE_UK` political casualty threshold.
   * **NSAP (Neutral Shipping & Air):** `NSAP_TROJANS_RESOLVED` inspection states.
   * **REE (Random Event Engine):** Event tier flags and defense states.
   * **CMO Tactical Kernel:** Physical unit coordinates (e.g. *HMS Queen Elizabeth*, *RFA Lyme Bay*), unit destruction flags (e.g. Argentine radar, coastal SSMs).
   * **Logistics KVS:** Explicit commodity stockpile counters (`OT_LOG_ASCENSION_*`).

---

## 2. Master Task Catalog Table

| Task ID | Code | Phase | Category | Title | Location / Coords | Evaluator Mechanism / Target |
| :--- | :--- | :---: | :--- | :--- | :--- | :--- |
| `P1_SAIL_ASCENSION` | `OP-ASC-01` | **1** | STRATEGIC | Sail Task Force to Ascension Island | Ascension Island (`-7.97, -14.39`) | Proximity check: `HMS Queen Elizabeth` within 60 NM of Ascension or `UK_CARRIER_ARRIVES_ASCENSION == "true"`. |
| `P1_AIRFIELD_EXPAND` | `LOG-ASC-02` | **1** | LOGISTICS | Wideawake Airfield Expansion | Wideawake Airfield (`-7.97, -14.39`) | Multi-commodity: 5,000t fuel (50%) + 6 workshops (30%) + 1 field hospital (20%). |
| `P1_BARGE_LIGHTERAGE` | `LOG-ASC-03` | **1** | LOGISTICS | Deploy Clarence Bay Lighterage | Clarence Bay (`-7.92, -14.41`) | Target: 4x Mexeflote / LCVP craft deployed (`OT_LOG_ASCENSION_BARGES >= 4`). |
| `P1_STUFT_BUNKERING` | `LOG-ASC-04` | **1** | LOGISTICS | Fleet Bunkering from STUFT Tankers | Ascension Staging Box (`-7.90, -14.40`) | Target: 6 capital warships refueled (`OT_LOG_ASCENSION_BUNKERED_SHIPS >= 6`). |
| `P1_TROOP_CROSSDECK` | `LOG-ASC-05` | **1** | LOGISTICS | Strategic Troop Cross-Decking | Clarence Bay / LSDAs (`-7.93, -14.41`) | Target: 1,200 infantry airlifted & embarked on Bay-class LSDAs (`OT_LOG_ASCENSION_TROOPS_EMBARKED >= 1200`). |
| `P1_AAR_TRACKS` | `AIR-AAR-01` | **1** | OPERATIONAL | Establish Atlantic Tanker Tracks | Central Atlantic (`0.00, -20.00`) | Evaluates airborne RAF Voyager KC.3 tankers on station or `OT_AAR_TRACKS_ONLINE == "true"`. |
| `P1_ISR_COVERAGE` | `ISR-ATL-01` | **1** | ASW / RECON | Maintain Ocean Surveillance & MPA | Atlantic Corridors (`-15.00, -25.00`) | Continuous RAF P-8A Poseidon / RC-135W barrier coverage (`OT_ISR_COVERAGE_ONLINE == "true"`). |
| `P1_DEFEND_STAGING` | `DEF-ASC-01` | **1** | TACTICAL | Defend Ascension Staging Hub | Ascension 50 NM Ring (`-7.97, -14.39`) | Defense perimeter secured against REE Tier 1 covert probes (`OT_ASCENSION_DEFENSE_SECURED == "true"`). |
| `P2_TRANSIT_SOUTH` | `OP-FLK-01` | **2** | STRATEGIC | South Atlantic Transit to TEZ | South Atlantic Track (`-35.00, -45.00`) | Task Force latitude progression: `Latitude <= -45.0` (TEZ boundary). |
| `P2_ASW_SCREEN` | `ASW-FLK-02` | **2** | ASW / RECON | Neutralize Argentine Submarine Threat | North/East Approaches (`-49.50, -58.00`) | Target: 2x Argentine Type 209 SSKs sunk/neutralized (`OT_ARG_SSK_KILLS >= 2`). |
| `P2_UNMASK_TROJANS` | `NSAP-TRJ-01` | **2** | TACTICAL | Unmask & Intercept Covert Trawlers | Maritime Approaches (`-50.00, -55.00`) | NSAP Trojan matrix: Board/inspect at least 2 suspect shadow trawlers (`NSAP_TROJANS_RESOLVED >= 2`). |
| `P2_STAGING_BOX_EAST`| `OP-STG-02` | **2** | OPERATIONAL | Establish Carrier Staging Box East | 150 NM East of Falklands (`-51.50, -54.00`)| Carrier flagship position verified inside box `[-50 to -53 Lat, -56 to -52 Lon]`. |
| `P3_SEAD_COASTAL` | `SEAD-CST-01` | **3** | TACTICAL | Suppress Coastal Missile Batteries | Fanning Head (`-51.46, -59.13`) | Engine verification: Destruction of Argentine Exocet / Sea Breaker shore battery. |
| `P3_BEACHHEAD_LANDING`| `AMP-LND-01` | **3** | STRATEGIC | Establish San Carlos Beachhead | San Carlos Water (`-51.52, -59.03`) | GCE zone check: `ZCTRL_ZONE_SAN_CARLOS_CTRL_PCT >= 50%`. |
| `P4_NEUTRALIZE_IADS` | `SEAD-STR-02` | **4** | TACTICAL | Neutralize Strategic Patriot PAC-2 | Mount Pleasant Airport (`-51.82, -58.44`) | Engine verification: Destruction of ARG Patriot PAC-2 battery + AN/TPS-77 radar. |
| `P4_LIBERATE_PLEASANT`| `OP-MPA-01` | **4** | STRATEGIC | Liberate Mount Pleasant Airfield | Zone Mount Pleasant (`-51.82, -58.44`) | GCE zone check: `ZCTRL_ZONE_PLEASANT_SECURED == "TRUE"` or control >= 85%. |
| `P4_LIBERATE_STANLEY` | `OP-STY-01` | **4** | STRATEGIC | Liberate Stanley Capital & Port | Zone Stanley (`-51.69, -57.85`) | GCE zone check: `ZCTRL_ZONE_STANLEY_SECURED == "TRUE"` or control >= 85%. |

---

## 3. Detailed Phase Breakdown & Operational Descriptions

### Phase 1: Atlantic Staging & Ascension Logistics Hub (Days 1–7 / Hours 0–168)
*The critical fulcrum of the campaign. The task force must sail 3,800 NM south from the UK to Ascension Island, establish airbridges, unpack essential logistics commodities, and cross-deck troops before pushing into hostile waters.*

#### 1. `P1_SAIL_ASCENSION` — Sail Task Force to Ascension Island
* **Code:** `OP-ASC-01` | **Category:** Strategic
* **Description:** Navigate the Carrier Strike Group (*HMS Queen Elizabeth*) and auxiliary amphibious groups 3,800 NM south to Ascension Island staging anchorage.
* **Evaluator Logic:** Queries `ScenEdit_GetUnit({side="UK", name="HMS Queen Elizabeth"})`. Computes distance to Ascension (`-7.9697, -14.3938`). When distance $\le$ 60 NM, sets `UK_CARRIER_ARRIVES_ASCENSION = "true"` and marks 100% complete.

#### 2. `P1_AIRFIELD_EXPAND` — Wideawake Airfield Expansion & Support Infrastructure
* **Code:** `LOG-ASC-02` | **Category:** Ascension Logistics
* **Description:** Establish expeditionary airfield support: bulk aviation kerosene pumping (5,000 tons target), mobile aircraft maintenance workshops (6 units), and field hospital medical facilities (Role 2/3).
* **Evaluator Logic:** Reads `OT_LOG_ASCENSION_FUEL` (50% weight), `OT_LOG_ASCENSION_SHELTERS` (30% weight), and `OT_LOG_ASCENSION_MED` (20% weight). Reaches 100% when all 3 targets are met.

#### 3. `P1_BARGE_LIGHTERAGE` — Deploy Clarence Bay Lighterage & Mexeflote Barges
* **Code:** `LOG-ASC-03` | **Category:** Ascension Logistics
* **Description:** Deploy 4x Mexeflote powered rafts and amphibious LCVPs from Bay-class transports to establish shallow-water cargo shuttles from deep-water anchorages to shore.
* **Evaluator Logic:** Reads `OT_LOG_ASCENSION_BARGES`. Progress = `barges / 4`.

#### 4. `P1_STUFT_BUNKERING` — Complete Fleet Bunkering from STUFT Tankers
* **Code:** `LOG-ASC-04` | **Category:** Ascension Logistics
* **Description:** Replenish carrier strike group, destroyers, and amphibious auxiliaries from commercial STUFT tankers (*MV Leander Fisher*, *Fure Vanguard*) and RFA fleet oilers before departing south.
* **Evaluator Logic:** Reads `OT_LOG_ASCENSION_BUNKERED_SHIPS`. Progress = `ships / 6`.

#### 5. `P1_TROOP_CROSSDECK` — Strategic Troop Air-to-Sea Cross-Decking
* **Code:** `LOG-ASC-05` | **Category:** Ascension Logistics
* **Description:** Airlift Royal Marines, Paras, and combat personnel via RAF Voyager/C-17 to Wideawake, then cross-deck and embark them onto Bay-class assault ships (*RFA Lyme Bay*) for combat landings.
* **Evaluator Logic:** Reads `OT_LOG_ASCENSION_TROOPS_EMBARKED`. Progress = `troops / 1200`.

#### 6. `P1_AAR_TRACKS` — Establish Atlantic Tanker Refueling Tracks
* **Code:** `AIR-AAR-01` | **Category:** Operational
* **Description:** Maintain continuous airborne air-to-air refueling (AAR) tracks using RAF Voyager KC.3 tankers to support transatlantic transport and maritime patrol flights.
* **Evaluator Logic:** Scans UK airborne aircraft for active Voyager units or checks flag `OT_AAR_TRACKS_ONLINE == "true"`.

#### 7. `P1_ISR_COVERAGE` — Maintain Ocean Surveillance & MPA Screening
* **Code:** `ISR-ATL-01` | **Category:** ASW & Recon
* **Description:** Maintain continuous maritime patrol and ELINT coverage using RAF Poseidon MRA.1 and RC-135W Rivet Joint to sanitize the transit lane of hostile surface/subsurface shadowers.
* **Evaluator Logic:** Checks flag `OT_ISR_COVERAGE_ONLINE == "true"`.

#### 8. `P1_DEFEND_STAGING` — Defend Ascension Island Anchorage & Facilities
* **Code:** `DEF-ASC-01` | **Category:** Tactical
* **Description:** Screen Ascension Island against Argentine covert trawlers, loitering drone strikes, and diesel-electric submarine probes (REE Tier 1 events).
* **Evaluator Logic:** Checks flag `OT_ASCENSION_DEFENSE_SECURED == "true"`.

---

### Phase 2: South Atlantic Transit & Chokepoint Defense (Days 7–14 / Hours 168–336)
*Navigating the 3,400 NM corridor from Ascension into the South Atlantic. Protecting high-value assets against Argentine submarine ambushes, asymmetric spy trawlers, and establishing carrier flight operating boxes.*

#### 9. `P2_TRANSIT_SOUTH` — South Atlantic Transit to Falklands Exclusion Zone
* **Code:** `OP-FLK-01` | **Category:** Strategic
* **Description:** Navigate the fully replenished Task Force south from Ascension Island into the Total Exclusion Zone (TEZ).
* **Evaluator Logic:** Checks latitude of *HMS Queen Elizabeth*. Reaches 50% at latitude $-25.0^\circ$, 100% when passing $-45.0^\circ$ south.

#### 10. `P2_ASW_SCREEN` — Neutralize Argentine Submarine Intercept Axes
* **Code:** `ASW-FLK-02` | **Category:** ASW & Recon
* **Description:** Sanitize approach corridors against Argentine Type 209 submarines (*ARA Salta*, *ARA San Luis*) using Merlin HM.2 dipping sonar and Poseidon sonobuoy barriers.
* **Evaluator Logic:** Reads `OT_ARG_SSK_KILLS`. Reaches 100% upon 2 submarine kills.

#### 11. `P2_UNMASK_TROJANS` — Identify & Neutralize Covert Asymmetric Trawlers
* **Code:** `NSAP-TRJ-01` | **Category:** Tactical
* **Description:** Intercept, inspect, and neutralize Argentine covert spy trawlers and drone motherships masquerading as neutral shipping (NSAP Trojan Matrix).
* **Evaluator Logic:** Reads `NSAP_TROJANS_RESOLVED` from the NSAP inspection engine. Reaches 100% after 2 confirmed resolutions.

#### 12. `P2_STAGING_BOX_EAST` — Establish Forward Carrier Staging Box East
* **Code:** `OP-STG-02` | **Category:** Operational
* **Description:** Establish operating box 150 NM East of East Falkland outside land-based Exocet envelope to launch offensive air strikes and CAP.
* **Evaluator Logic:** Verifies *HMS Queen Elizabeth* is within coordinates: Latitude `[-50.0, -53.0]`, Longitude `[-56.0, -52.0]`.

---

### Phase 3: Amphibious Assault & D-Day Landings (Days 14–17 / Hours 336–408)
*The dangerous littoral insertion. Neutralizing lethal shore-based anti-ship missiles and putting troops ashore in San Carlos Water.*

#### 13. `P3_SEAD_COASTAL` — Suppress Argentine Coastal Defense Batteries
* **Code:** `SEAD-CST-01` | **Category:** Tactical
* **Description:** Destroy or neutralize Argentine MM.40 Exocet and IAI Sea Breaker coastal missile batteries interdicting landing bay approaches.
* **Evaluator Logic:** Checks status of Argentine coastal missile units via `ScenEdit_GetUnit`. Completes when batteries are destroyed.

#### 14. `P3_BEACHHEAD_LANDING` — Establish San Carlos Amphibious Beachhead
* **Code:** `AMP-LND-01` | **Category:** Strategic
* **Description:** Insert Royal Marines and Army combat teams into San Carlos Water. Establish at least 50% GCE territorial control.
* **Evaluator Logic:** Reads `ZCTRL_ZONE_SAN_CARLOS_CTRL_PCT` from the Ground Control Engine. Completes when UK control $\ge$ 50%.

---

### Phase 4: Island Liberation & Strategic Consolidation (Days 17–21 / Hours 408–500)
*The final decisive phase. Suppressing the Argentine strategic IADS umbrella, liberating Mount Pleasant Airfield to open direct airlift flights, and securing Stanley to force surrender.*

#### 15. `P4_NEUTRALIZE_IADS` — Neutralize Strategic Air Defense Umbrella (Patriot PAC-2)
* **Code:** `SEAD-STR-02` | **Category:** Tactical
* **Description:** Destroy the Argentine MIM-104 Patriot PAC-2 battery and AN/TPS-77 3D radar to restore British air superiority over East Falkland.
* **Evaluator Logic:** Verifies destruction of `ARG Patriot Battery` and `ARG TPS-77 Radar`. 50% per kill, 100% when both are neutralized.

#### 16. `P4_LIBERATE_PLEASANT` — Liberate Mount Pleasant Airfield
* **Code:** `OP-MPA-01` | **Category:** Strategic
* **Description:** Advance ground combat power to secure Mount Pleasant Airfield (85%+ control) to capture the runway and establish direct RAF strategic air transport.
* **Evaluator Logic:** Reads `ZCTRL_ZONE_PLEASANT_SECURED` or `ZCTRL_ZONE_PLEASANT_CTRL_PCT >= 85`.

#### 17. `P4_LIBERATE_STANLEY` — Liberate Stanley Capital & Naval Port
* **Code:** `OP-STY-01` | **Category:** Strategic
* **Description:** Capture and secure the capital city of Stanley (85%+ control) to force the surrender of the Argentine garrison and conclude theater operations.
* **Evaluator Logic:** Reads `ZCTRL_ZONE_STANLEY_SECURED` or `ZCTRL_ZONE_STANLEY_CTRL_PCT >= 85`.

---

## 4. Lua API for Dynamic In-Game Integration

Other scenario scripts (e.g. `REE`, `GCE`, custom triggers) can directly interact with the Objective Tracker:

```lua
-- Add a dynamic mission or tactical crisis during play:
OT.AddTask({
    id = "CRISIS_ASW_CONTACT",
    phase = 2,
    category = "ASW / RECON",
    code = "EMERG-01",
    title = "Classify Unidentified Sonar Transient",
    desc = "A high-speed acoustic signature was detected 12 NM south of the CSG.",
    maxProgress = 1,
    progressUnit = "Contact",
    evaluator = function()
        return ScenEdit_GetKeyValue("REE_EVENT_USED_EVT_08") == "true", 1
    end
})

-- Manually complete a task:
OT.CompleteTask("P1_DEFEND_STAGING")

-- Increment an Ascension logistics commodity counter:
OT.AddLogisticsCommodity("FUEL", 1000)      -- Adds 1,000 tonnes of fuel
OT.AddLogisticsCommodity("SHELTERS", 2)     -- Adds 2 maintenance workshops
OT.AddLogisticsCommodity("BARGES", 1)       -- Adds 1 lighterage barge
OT.AddLogisticsCommodity("BUNKERED", 1)     -- Registers 1 capital ship refueled
OT.AddLogisticsCommodity("TROOPS", 300)     -- Registers 300 troops embarked
```
