# Falklands 2027: Objective Tracker (OT) System Design Document
**Subsystem:** Objective Tracker & C2 Command Directive (OT)  
**Location:** `Global/Falklands Systems/OT/`  
**Version:** 1.0  
**Target Platform:** Command: Modern Operations (CMO) Lua Engine & HTML/WebView2  

---

## 1. Executive Summary & Purpose

The **Objective Tracker (OT)** serves as the player's primary Command & Control (C2) operational directive HUD throughout the 21-day campaign. Spanning an 8,000 NM logistics tail from the United Kingdom to Ascension Island and down to the Falkland Islands, the player must orchestrate strategic airlifts, fleet bunkerings, amphibious cross-decking, maritime chokepoint interdictions, and combined-arms landings.

Without a centralized C2 interface, the sheer scale of tasks across multiple theaters (Ascension logistics, Mid-Atlantic transit, ASW defense, carrier flight ops, and ground combat) risks overwhelming the player. The Objective Tracker solves this by providing:
1. **Clear Hierarchical Structure:** Divides the 500-hour war into 4 distinct operational campaign phases.
2. **Deep Ascension Island Logistics Engine:** Tracks specific logistical milestones (aviation fuel, maintenance workshops, expeditionary shelters, lighterage barges, STUFT tanker bunkering, and troop air-to-sea cross-decking) rather than generic tonnage.
3. **Smart Autonomous Evaluators:** Programmatically verifies task completion via engine inspection (GCE zone control, unit status, fleet coordinates, cargo counters), completely eliminating the need for dozens of manual CMO Scenario Editor event triggers.
4. **Dual-Interface Bridge:**
   - **Primary In-Game Modal:** Instant, clock-pausing C2 briefing dialog invoked via **CMO Special Action** (`[F4]` or top menu) for stress-free tactical review.
   - **Live Second-Screen Companion:** Standalone browser dashboard (`companion.html`) that can stay open on a secondary monitor, auto-updating via disk state exports while the CMO simulation runs.

---

## 2. Campaign Phase Architecture

The campaign objectives are organized into 4 logical, chronological operational phases:

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                               CAMPAIGN PROGRESSION PHASES                              │
├────────────────────┬────────────────────┬───────────────────────┬──────────────────────┤
│      PHASE 1       │      PHASE 2       │        PHASE 3        │       PHASE 4        │
│ UK -> ASCENSION    │ SOUTH TRANSIT      │ AMPHIBIOUS ASSAULT    │ LIBERATION & SEAD    │
│ Days 1 - 7         │ Days 7 - 14        │ Days 14 - 17          │ Days 17 - 21         │
│ (0 - 168 hrs)      │ (168 - 336 hrs)    │ (336 - 408 hrs)       │ (408 - 500 hrs)      │
├────────────────────┼────────────────────┼───────────────────────┼──────────────────────┤
│ • Task Force sail  │ • 3,400 NM transit │ • Mine clearance      │ • Land on Stanley    │
│ • Airbridge ops    │ • SSK wolfpack ASW │ • Exocet/SeaBreaker   │ • Neutralize PAC-2   │
│ • Airfield expand  │ • Trojan trawlers  │   SEAD suppression    │ • Capture Pleasant   │
│ • Barge lighterage │ • AAR refueling    │ • San Carlos landing  │ • Direct airbridge   │
│ • Troop embark     │ • Staging box East │ • GCE Beachhead 50%+  │ • Theater Victory    │
└────────────────────┴────────────────────┴───────────────────────┴──────────────────────┘
```

---

## 3. Deep Logistics: Ascension Island Staging Dilemmas

Ascension Island (Wideawake Airfield & Clarence Bay) is the critical fulcrum of the campaign. In 1982, Wideawake became the busiest airfield on Earth, handling hundreds of flights per day while ships anchored offshore in heavy Atlantic swells.

In Falklands 2027, the Objective Tracker models five distinct operational logistics challenges at Ascension:

### 3.1 Airfield Infrastructure & Engineering (`OT_LOG_AIRFIELD`)
*Wideawake Airfield possesses a single long runway with limited ramp space, no permanent hangars for carrier aircraft, and modest fuel tank farms.*
*   **Aviation Kerosene & Bulk Pumping:** Flying in fuel bladder systems and transfer pumps via C-17 to support continuous RAF MPA (Poseidon) and AAR (Voyager) flight rotations.
*   **Maintenance Shelters & Mobile Workshops:** Deploying expeditionary maintenance tents, engine test stands, and avionics test benches for forward-deployed aircraft.
*   **Field Hospital / Medical Facilities:** Transporting Role 2/3 expeditionary medical units and surgical shelters to receive combat casualties from the front.
*   **Troop Bivouacs:** Establishing field encampments to house transit personnel awaiting ship embarkation.

### 3.2 Port Lighterage & Anchorage Logistics (`OT_LOG_LIGHTERAGE`)
*Ascension lacks deep-water docks. Warships and auxiliary transports cannot tie up alongside the rocky jetty at Clarence Bay.*
*   **Mexeflote & Barge Operations:** Ferrying motorized Mexeflote powered rafts, LCVPs, and logistics workboats carried on Bay-class and Point-class transports.
*   **Offshore-to-Shore Shuttles:** Transferring heavy ammunition containers, palletized field rations, and artillery ammunition from anchored cargo ships to the beach.

### 3.3 Fleet Bunkering & STUFT Tanker Logistics (`OT_LOG_BUNKERING`)
*A modern task force consumes thousands of tons of marine diesel and aviation fuel daily.*
*   **STUFT Commercial Tankers:** Cycling commercial charter tankers (e.g., MV *Leander Fisher*, *Fure Vanguard*) into the Ascension holding box to replenish RFA fleet oilers (`RFA Tidespring`, `Patagonia`).
*   **Anchor Bunkering:** Running replenishment-at-anchor lines to top off the carrier strike group, destroyers, and amphibious ships before their 3,400 NM push into the combat zone.

### 3.4 Strategic Air-to-Sea Troop Cross-Decking (`OT_LOG_TROOPS`)
*Royal Marines, Army units (Paras), and Special Forces are flown rapidly from the UK to Ascension via RAF Voyager and Globemaster transports.*
*   **Wideawake Arrival:** Transporting infantry battalions to Ascension.
*   **Amphibious Cross-Decking:** Moving troops from Wideawake to Clarence Bay, lightering them aboard **Bay-class amphibious ships (LSDAs)** and Point-class ro-ros.
*   **Combat Stowage & Readiness:** Reorganizing cargo, combat gear, and vehicles so troops can assault straight onto hostile beaches upon arrival in the Falklands.

---

## 4. Smart Autonomous Evaluators (Zero-Manual-Setup Engine)

To save the scenario author from creating dozens of manual event triggers, the Objective Tracker engine executes an internal evaluation pass (`OT.EvaluateAll()`) that dynamically calculates objective progress:

```lua
-- Conceptual Evaluator Architecture in Lua
function OT.EvaluateAll()
    for taskId, task in pairs(OT.Tasks) do
        if task.status == "ACTIVE" then
            local completed, progress = task.evaluator()
            if completed then
                OT.CompleteTask(taskId)
            elseif progress then
                task.progress = progress
            end
        end
    end
end
```

### Evaluator Types:
1. **GCE Zone Controller Evaluator:**
   Reads `ZCTRL_<ZONE>_CTRL_PCT` and `ZCTRL_<ZONE>_SECURED`. Automatically updates territorial conquest tasks (e.g. San Carlos landing, Stanley liberation).
2. **Target Elimination Evaluator:**
   Scans enemy units via `ScenEdit_GetUnit({side="Argentina", name=...})` or category queries. Automatically tracks SEAD destruction of Patriot PAC-2, AN/TPS-77 radar, and coastal missile batteries.
3. **Proximity & Bounding Box Evaluator:**
   Calculates coordinates of key flagships (`HMS Queen Elizabeth`, `RFA Lyme Bay`) against target reference point polygons (`AREA_ASCENSION_BOX`, `STAGING_BOX_EAST`).
4. **Logistics Stockpile Evaluator:**
   Sums commodity values stored in global Key-Values (`ASCENSION_FUEL_DELIVERED`, `ASCENSION_BARGES_READY`, `ASCENSION_TROOPS_EMBARKED`).
5. **Random Event Hook (REE Integration):**
   Exposes 1-line APIs (`OT.AddTask()`, `OT.CompleteTask()`) callable directly from `REE/master-ticker.lua` when storyline emergencies or ASW probes occur.

---

## 5. Dual-Interface Bridge & User Experience

```
                               ┌───────────────────────────────────────────────┐
                               │           OBJECTIVE TRACKER CORE              │
                               │               (OT/core.lua)                   │
                               └───────┬───────────────────────────────┬───────┘
                                       │                               │
                       [CMO SPECIAL ACTION]             [DISK EXPORT: ot_state.js]
                                       │                               │
                                       ▼                               ▼
                      ┌─────────────────────────────────┐   ┌─────────────────────────────────┐
                      │    IN-GAME MODAL DIALOG (C2)    │   │   SECOND-SCREEN COMPANION HUD   │
                      │  UI_CallAdvancedHTMLDialog()    │   │        (companion.html)         │
                      │ • Pauses game clock             │   │ • Uninterrupted simulation      │
                      │ • Full interactive task list    │   │ • Live auto-refresh (every 4s)  │
                      │ • Displays companion tip        │   │ • Ideal for dual-monitor setups │
                      └─────────────────────────────────┘   └─────────────────────────────────┘
```

### 5.1 In-Game Modal View (`UI_CallAdvancedHTMLDialog`)
- **Invocation:**
  1. **Automated Opening:** Pops up automatically 5 minutes into the scenario (or immediately following CTFS task force selection) as the formal Admiralty Opening Directive.
  2. **Player On-Demand:** Always accessible from the CMO top menu under `Special Actions -> 📋 Tactical Objectives & Tasking (SITREP)`.
- **Clock Management:** Pauses the simulation clock so the commander can review orders, read intelligence notes, and evaluate logistics without being pressured by real-time incoming attacks.
- **Companion Tip:** Displays a subtle notification bar at the bottom:
  `"💡 DUAL-MONITOR TIP: Open 'OT/companion.html' in your browser for a live auto-updating second-screen HUD."`

### 5.2 Second-Screen Live Companion (`companion.html`)
- **Self-Contained Browser Page:** Built with Vanilla HTML5/CSS3/JavaScript.
- **State Ingestion:** Polls a local JavaScript file `ot_state.js` generated and exported by `OT/core.lua`.
- **Zero-CORS Issue:** Uses dynamic `<script>` tag injection or local storage ingestion to bypass browser `file://` CORS restrictions cleanly.
- **Live Visuals:** Features animated status pulses, progress bars, sound chimes on task completion (toggleable), and dark military aesthetic.

---

## 6. System File Organization

```
Global/Falklands Systems/OT/
├── README.md               -- System overview & scenario designer integration guide
├── design-document.md      -- Full architectural design and technical specifications (this file)
├── core.lua                -- Master Lua backend engine, objective registry, and auto-evaluators
├── ot_ui.html              -- In-game responsive HTML template for UI_CallAdvancedHTMLDialog
├── companion.html          -- Standalone persistent browser companion for secondary monitors
└── ot_state.js             -- Live serialized state exported by core.lua for the companion
```
