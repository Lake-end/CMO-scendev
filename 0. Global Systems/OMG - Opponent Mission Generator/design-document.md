# OMG: Opponent Mission Generator
## System Design Document (KISS Architecture v1)

**Subsystem:** Opponent Mission Generator (OMG)  
**Location:** `CMO-DEV/0. Global Systems/OMG - Opponent Mission Generator/`  
**Target Environment:** Command: Modern Operations (CMO) Build v1.06+ / DB3000 v519+  
**Design Philosophy:** **KISS** — Single self-contained script, one lightweight 15-minute native ticker, zero cross-subsystem coupling, 100% scenario-portable, multi-side capable.

---

## 1. Overview & Core Principles

The **Opponent Mission Generator (OMG)** acts as an operational mission-tasking officer for one or more AI sides (for example, automating both **`Algeria`** and **`Morocco`** independently in *Entre dos Tierras*). Rather than replacing CMO's built-in flight planners, air-to-air intercept logic, or Weapons Release Authority (WRA), OMG creates and maintains **native CMO Missions** (`CAP`, `Support`, `Air Strike`, `Naval Strike`, `Land Strike`, `ASW Patrol`) and assigns/re-tasks units into them as missions complete, losses accumulate, or new contacts are detected.

### Core Principles
1. **Single Self-Contained Script (`omg-engine.lua`):** Configuration (`OMG_CONFIG`) and engine logic live in one portable Lua file. Pasting it inline into two native CMO events makes any scenario 100% Steam Workshop–ready with zero disk or `io` dependencies.
2. **One Lightweight 15-Minute Native Ticker:** Runs on CMO's native `15 Minutes` Regular Time preset (`900 s`), executing once per configured AI side in milliseconds via `sideObj:unitsBy(...)`. Zero 1-second/1-minute polling, zero `sideObj.units` loops, zero frame stutters.
3. **Zero Cheating — Strict Fog-of-War & Turnaround Fidelity:**
   - **Detection:** Reacts **only** to contacts visible on that AI side's own `ScenEdit_GetContacts(side)` list that meet minimum `classificationlevel` and freshness gates. It never peeks at player unit truth data.
   - **Time-to-Ready (TTR):** When changing an aircraft's loadout, OMG calls `ScenEdit_SetLoadout({ UnitName = u.guid, LoadoutID = lid, IgnoreMagazines = false })` **without** forcing `TimeToReady_Minutes = 0`. Aircraft naturally serve their full DB3000 rearm/turnaround countdown before launching.
   - **Magazine Respect:** Setting `IgnoreMagazines = false` prevents phantom reloads — if an airbase or ship magazine runs out of Tauruses, `R-37M`s, or `KAB-500`s, the loadout swap fails safely and OMG falls back to standard bombs/missiles.
4. **Attrition Resilience (No Stalled Sortie Generation):** Missions are never permanently married to pre-assigned Day-1 squadrons or ships. If a primary interceptor squadron or forward frigate is destroyed, OMG automatically pulls replacements from the wider idle pool across all airbases, decks, and ground batteries.
5. **Initial Missions First, Dynamic Pool Second:** Authors build their scripted opening-hour strikes, CAPs, and patrols in the CMO Scenario Editor as usual. Once those initial missions run out of targets or complete their wave, OMG recycles landed/idle assets into standing mission backfills, reactive strikes, and follow-on waves.

---

## 2. High-Level Architecture & 15-Minute Tick Pipeline

OMG treats CMO as the tactical execution engine and operates strictly at the **mission assignment layer**:

```text
  [Native 15-Min Trigger]
            |
            v
  for each side in OMG_CONFIG.Sides:
   +-----------------------------------------------------------------------+
   | 1. GC & RECYCLE POOL                                                  |
   |    - Delete expired/empty OMG_* dynamic missions & OMG_RP_* points    |
   |    - Unassign landed aircraft from exhausted RecyclableMissions       |
   +-----------------------------------------------------------------------+
            |
            v
   +-----------------------------------------------------------------------+
   | 2. INVENTORY & IDLE POOL INDEX (sideObj:unitsBy per domain)           |
   |    - Scan Aircraft, Ship, Submarine, Facility (skip ProtectedUnits)   |
   |    - Read u.mission, u.readytime, u.loadoutdbid, base/host            |
   |    - Bucket unassigned ("Idle") units by Role + Base + Readiness      |
   +-----------------------------------------------------------------------+
            |
            v
   +-----------------------------------------------------------------------+
   | 3. PILLAR 1: STANDING MISSION BACKFILL (Attrition Replacement)        |
   |    - Check author's CAP / AEW / Tanker / Naval Patrol / ASW missions  |
   |    - If assigned count < MinUnits: pull Ready -> Readying -> Rearm    |
   +-----------------------------------------------------------------------+
            |
            v
   +-----------------------------------------------------------------------+
   | 4. PILLAR 2: CONTACT-DRIVEN REACTIVE TASKING (ScenEdit_GetContacts)   |
   |    - Hostile NAVAL_TF    -> Air ASuW Strike + In-Range Ship/AShM fire |
   |    - Hostile HVA_AIR     -> Long-Range BVR HVA-Hunter Sweep/Intercept |
   |    - Hostile GROUND_TGT  -> UCAV / Arty-SSM / Tactical Strike Mission |
   |    - Hostile SUB_CONTACT -> Localized 4-RP Temporary ASW Patrol Box   |
   +-----------------------------------------------------------------------+
            |
            v
   +-----------------------------------------------------------------------+
   | 5. PILLAR 3: PROACTIVE FOLLOW-ON WAVES (Optional Fallback Targets)    |
   |    - If idle STRIKE / UCAV / ARTY_SSM >= MinPackageSize & off cooldown|
   |    - Launch coordinated strike against configured StrategicTargets    |
   +-----------------------------------------------------------------------+
```

### Detailed Pipeline Behavior

#### Stage 1 — Garbage Collection & Mission Pool Recycling
Before counting idle assets, OMG cleans up stale state on each side:
1. **Expire Finished `OMG_*` Dynamic Missions:** If a mission named `OMG_<SIDE>_*` has no remaining valid/alive targets (for Strike missions), zero assigned units remaining, or exceeded its `MaxLifetimeMinutes`, OMG unassigns any surviving aircraft (returning them RTB if airborne, or straight to Idle if parked), deletes the mission via `ScenEdit_DeleteMission(side, mName)`, and deletes any temporary `OMG_RP_<SIDE>_*` reference points owned by it.
2. **Recycle Completed Author Initial Missions:** Any author mission listed in `sideCfg.RecyclableMissions` (or matching `RecycleWhenEmptyTargets = true` for `Strike` missions with 0 targets left) is inspected:
   - Any unit assigned to that mission that is **parked/landed** (`u.base ~= nil` and `u.condition ~= "Airborne"`) is unassigned via `ScenEdit_AssignUnitToMission(u.guid, nil)`, placing it cleanly into the **Idle Pool** for OMG to re-task.
   - Airborne aircraft still RTB'ing or finishing an attack run are left untouched until they land.

#### Stage 2 — Force Inventory & Role Classification
Using fast native `sideObj:unitsBy(domain, nil, nil)` calls (Section 6), OMG builds an in-memory snapshot per side:
- **Protected Exclusions:** Units inside `ProtectedMissions` (e.g., `"Royal Flight"`, `"Scripted Ambush"`) or `ProtectedUnits` (e.g., reserve hulls or crippled port ships like *F-615*) are never touched.
- **Role Tagging (DBID First, Category/Loadout Fallback):** Every aircraft, combatant ship, submarine, and ground fire unit (`SSM`, `AShM`, `MLRS`, `UCAV`, `Artillery`) resolves to one or more roles via `OMG_CONFIG.RoleCatalog`:
  - **Air:** `CAP`, `HVA_HUNTER`, `ASUW`, `SEAD`, `STRIKE`, `AEW`, `TANKER`, `ASW`, `UCAV`
  - **Naval:** `SURFACE_ASUW`, `SURFACE_AAW`, `SUB_PATROL`
  - **Ground:** `COASTAL_ASUW`, `ARTY_SSM` (e.g., *Iskander-E*, *HIMARS/PULS*, *WS-2D*, *CM-302 / YJ-12B*, *Geran-2* swarms)

#### Stage 3 — Pillar 1: Standing Mission Backfill
Each side defines a table of `StandingMissions` (created in the Scenario Editor with exact Reference Point zones, EMCON, WRA, and tanker doctrines). Every 15 minutes OMG counts live assigned units on each standing mission:
- **Attrition Trigger:** If `liveAssigned < rule.minUnits`, OMG computes `needed = rule.targetUnits - liveAssigned` and drafts replacements from the Idle Pool matching `rule.roles`.
- **Example (*Entre dos Tierras*):** If Spain destroys 4 Algerian `Su-30MKA`s on `Oran Sector CAP`, the next tick notices the mission fell below `minUnits = 4` and automatically pulls idle `MiG-29M2`s or `Su-35S`s from Bousfer / Oum El Bouaghi (rearming them to an A2A CAP loadout if needed).

#### Stage 4 — Pillar 2: Contact-Driven Reactive Tasking
OMG queries `ScenEdit_GetContacts(side)` and filters strictly by:
- `posture == "H"` (Hostile) — ignores Neutral civil air/shipping (`NSAP` safe!).
- `age <= sideCfg.MaxContactAgeSec` (default `900 s` = 15 min) so OMG doesn't launch strikes on hours-old ghost contacts.
- `classificationlevel >= rule.minClassLevel` (or ESM identification match).

| Detected Threat Class | Contact Matching Heuristic | OMG Response |
| :--- | :--- | :--- |
| **`NAVAL_TF`** (Surface Task Force / High-Value Warship) | `c.type == "Ship"` and (`classificationlevel >= 3` or combatant DBID/type; optional cluster >= 2 ships within 20 NM or capital/AEGIS ship) | **1.** Creates `OMG_<SIDE>_NAVAL_<ID>` (`Strike`, `type = "sea"`): assigns `minPackageSize`+ ASuW jets (e.g., `Su-30MKA Kh-31A`, `Su-34ME Kh-35U`, `Mirage F.1EM AM.39`) + optional SEAD/CAP escort.<br>**2.** Checks idle/patrolling `SURFACE_ASUW` ships and `COASTAL_ASUW` batteries (`YJ-12B`) within weapon max range (`DistNM <= batteryRangeNM`) and assigns the naval contact as a target on their strike/engagements (`ScenEdit_AssignUnitAsTarget`). |
| **`HVA_AIR`** (AEW, MPA, Tanker, ELINT) | `c.type == "Aircraft"` and DBID/name/subtype matches HVA keyword/DBID table (`E-3`, `P-8A`, `A330 MRTT`, `KC-130`, `A400M`, `CN-235`, `MQ-9B`) at `classificationlevel >= 2` (ESM or radar) | Creates `OMG_<SIDE>_HVAHUNT_<ID>` (`Patrol`, `type = "aaw"` or localized intercept box around projected track, plus `ScenEdit_AssignUnitToMission`) assigning `2`–`4` idle `HVA_HUNTER` / `CAP` fighters with long-range BVR loadouts (`Su-57E`/`R-37M`, `Su-35S`/`R-77-1`, `F-16V`/`AIM-120C-7`). |
| **`GROUND_STRIKE`** (SAM Sites, Radars, Armor, Airfields) | `c.type == "Facility"` (hostile emitter, SAM, coastal battery, armor, or forward strip) | Checks idle `ARTY_SSM` / `Geran` / `Iskander-E` / `HIMARS` / `PULS` within range first (cheapest zero-aircrew fire), or assigns `UCAV` (`Wing Loong II`, `Orion-E`, `TB2`, `Akinci`) / tactical `STRIKE` package with `minPackageSize` against the contact. |
| **`SUB_CONTACT`** (Submarine / Periscope / Acoustic Hit) | `c.type == "Submarine"` and `classificationlevel >= 2` | Creates a temporary 4-RP box (12 NM radius around contact datum) + `OMG_<SIDE>_ASW_<ID>` (`Patrol`, `type = "asw"`) and assigns 1–2 idle ASW helicopters (`Lynx Mk300`, `Bell 412EPI`) or patrol aircraft. |

#### Stage 5 — Pillar 3: Proactive Follow-On Waves (Anti-Stall)
If a side still has idle `STRIKE`, `UCAV`, or `ARTY_SSM` forces after Pillars 1 & 2, and its wave cooldown has expired, OMG selects the highest-priority alive/known contact (or pre-configured `StrategicTargetZones` like forward airfields/ports/radars) and dispatches a coordinated package (`>= minPackageSize`) rather than letting unused airpower sit parked for the rest of the war.

---

## 3. Realistic Loadout Swapping, TTR & Magazine Rules

To satisfy realistic logistics and turnaround times without micromanaging individual aircraft loadouts by hand:

```text
  Need role ROLE (e.g. "ASUW") for N aircraft:
   |
   +--> Priority 1: Parked & Ready (readytime == 0) AND current loadout already matches ROLE
   |       -> Assign immediately! Launches right away.
   |
   +--> Priority 2: Parked & Readying (readytime > 0) AND current loadout already matches ROLE
   |       -> Assign now! CMO naturally holds takeoff until existing TTR hits 0.
   |
   +--> Priority 3: Parked & Idle with DIFFERENT loadout (only if rule.allowRearm == true)
           -> Iterate rule.fallbackLoadouts[ac.dbid] in priority order:
              Call ScenEdit_SetLoadout({
                  UnitName = ac.guid,
                  LoadoutID = lid,
                  IgnoreMagazines = false   -- Respect base/ship magazine stock!
                  -- Omit TimeToReady_Minutes -> CMO enforces DB3000 turnaround time!
              })
           -> First loadout that succeeds (ammo + pods + drop tanks in mag) is kept;
              aircraft enters realistic DB3000 readying countdown and launches when ready.
```

### Why This Works Cleanly in CMO
- **No Cheating:** Because `TimeToReady_Minutes` is **omitted**, CMO assigns the database turnaround time (`3–6 hours` for heavy fighter ordnance swaps, `30–60 min` for quick A2A).
- **No Phantom Missiles:** Because `IgnoreMagazines = false`, once `Bousfer AB` shoots its last `Kh-31AD` or `Gando`-style heavy munitions, `ScenEdit_SetLoadout` returns `false`, and OMG automatically drops down the ordered list to `KAB-500Kr`, `FAB-500`, or `CAP (R-77)` — leveraging every store provisioned by `init-munitions-*.lua`.
- **Same-Base Grouping Bonus:** For Strike/HVA Hunter packages, OMG prefers pulling all `minPackageSize` jets from the **same airbase** (and matching range radius if configured) so flight elements form up cleanly without flying cross-country to join up.

---

## 4. Portable Configuration Schema (`OMG_CONFIG`)

Everything scenario-specific lives in a single `OMG_CONFIG` table at the top of `omg-engine.lua`:

```lua
local OMG_CONFIG = {
    TickIntervalMinutes = 15,
    DevModeKey          = "OMG_DEV_MODE", -- Logs detailed pool/tasking summary if "true"

    -- Shared aircraft / ship / ground role & ordered loadout preferences by DB3K DBID
    RoleCatalog = {
        -- Algeria Combat Air & Maritime Roles (DB3K v519)
        [3206] = { -- Su-30MKA Flanker G
            roles = { "CAP", "HVA_HUNTER", "ASUW", "STRIKE" },
            loadouts = {
                CAP        = { 17171, 17172 },             -- R-77 / R-27ER1 CAP
                HVA_HUNTER = { 17171 },
                ASUW       = { 17180, 17182 },             -- Kh-31A / Kh-59M
                STRIKE     = { 17182 },
            },
        },
        [7629] = { -- Su-35S Flanker M
            roles = { "CAP", "HVA_HUNTER", "SEAD" },
            loadouts = { CAP = { 11076 }, HVA_HUNTER = { 11076 }, SEAD = { 21755 } },
        },
        [7656] = { -- Su-57E Felon
            roles = { "HVA_HUNTER", "CAP", "STRIKE" },
            loadouts = { HVA_HUNTER = { 1779, 1770 }, CAP = { 1770, 1779 }, STRIKE = { 33309 } },
        },
        [4868] = { -- MiG-29M2 Fulcrum E
            roles = { "CAP", "ASUW", "SEAD" },
            loadouts = { CAP = { 26627 }, ASUW = { 28380 } },
        },
        [8174] = { -- Su-34ME Fullback
            roles = { "ASUW", "STRIKE", "SEAD" },
            loadouts = { ASUW = { 27105 }, STRIKE = { 27104, 32886 }, SEAD = { 27102 } },
        },
        -- Morocco Combat Air Roles (DB3K v519)
        [4913] = { -- F-16V Blk 70/72
            roles = { "CAP", "HVA_HUNTER", "ASUW", "SEAD", "STRIKE" },
            loadouts = { CAP = { 16709 }, HVA_HUNTER = { 16709 }, ASUW = { 36224 }, SEAD = { 27695 }, STRIKE = { 36220 } },
        },
        [8116] = { -- F-16CJ Blk 52+
            roles = { "CAP", "SEAD", "ASUW", "STRIKE" },
            loadouts = { CAP = { 16709 }, SEAD = { 27695 }, ASUW = { 36224 }, STRIKE = { 36220 } },
        },
        [3153] = { -- Mirage F.1EM IV ASTRAC
            roles = { "CAP", "ASUW", "STRIKE" },
            loadouts = { CAP = { 16732 }, ASUW = { 32031 }, STRIKE = { 16746 } },
        },
    },

    -- Per-Side Independent Automation Profiles
    Sides = {
        ["Algeria"] = {
            Enabled = true,
            RecyclableMissions = { "DZ_Day1_Oran_Opening_Strike", "DZ_Day1_Melilla_EW_Strike" },
            ProtectedMissions  = { "DZ_Reserve_Hold" },
            ProtectedUnits     = {},
            MaxConcurrentDynamicMissions = 5,
            MaxContactAgeSec             = 900,

            StandingMissions = {
                { mission = "DZ_CAP_West_Alboran",   roles = { "CAP" },        minUnits = 4, targetUnits = 6, allowRearm = true, maxRangeNM = 350 },
                { mission = "DZ_CAP_Algiers_East",   roles = { "CAP" },        minUnits = 2, targetUnits = 4, allowRearm = true, maxRangeNM = 450 },
                { mission = "DZ_Support_Il78_Tanker",roles = { "TANKER" },     minUnits = 1, targetUnits = 2, allowRearm = false },
                { mission = "DZ_Patrol_Kilo_West",   roles = { "SUB_PATROL" }, minUnits = 2, targetUnits = 3, allowRearm = false },
            },

            Reactions = {
                NAVAL_TF = {
                    enabled = true, minPackageSize = 4, maxPackageSize = 8,
                    seadEscortCount = 2, cooldownMinutes = 60, maxDistanceNM = 450,
                    commitInRangeSurfaceUnits = true, commitInRangeCoastalBatteries = true,
                    coastalBatteryRangeNM = 155, -- CM-302 / YJ-12B
                },
                HVA_AIR = {
                    enabled = true, minPackageSize = 2, maxPackageSize = 4,
                    cooldownMinutes = 45, maxDistanceNM = 500, patrolRadiusNM = 25,
                },
                GROUND_STRIKE = {
                    enabled = true, minPackageSize = 2, maxPackageSize = 6,
                    cooldownMinutes = 60, preferArtilleryAndUCAV = true,
                },
                SUB_CONTACT = {
                    enabled = true, minPackageSize = 1, maxPackageSize = 2,
                    cooldownMinutes = 45, searchRadiusNM = 12,
                },
            },
        },

        ["Morocco"] = {
            Enabled = true,
            RecyclableMissions = { "MA_Day1_Oujda_Artillery_Barrage" },
            ProtectedMissions  = {},
            ProtectedUnits     = { "F-615 Allal Ben Abdellah" }, -- Crippled in Oct 12 strike
            MaxConcurrentDynamicMissions = 3,
            MaxContactAgeSec             = 900,
            StandingMissions = {
                { mission = "MA_CAP_Strait_North", roles = { "CAP" }, minUnits = 4, targetUnits = 4, allowRearm = true },
                { mission = "MA_AEW_G550_Orbit",   roles = { "AEW" }, minUnits = 1, targetUnits = 1, allowRearm = false },
            },
            Reactions = {
                NAVAL_TF      = { enabled = true, minPackageSize = 2, maxPackageSize = 4, cooldownMinutes = 60, commitInRangeSurfaceUnits = true },
                HVA_AIR       = { enabled = true, minPackageSize = 2, maxPackageSize = 2, cooldownMinutes = 45, patrolRadiusNM = 20 },
                GROUND_STRIKE = { enabled = true, minPackageSize = 2, maxPackageSize = 4, cooldownMinutes = 60, preferArtilleryAndUCAV = true },
                SUB_CONTACT   = { enabled = true, minPackageSize = 1, maxPackageSize = 2, cooldownMinutes = 45, searchRadiusNM = 12 },
            },
        },
    },
}
```

---

## 5. Dynamic Mission Lifecycle, Anti-Spam Rules & Save/Load Safety

1. **Deterministic Naming & Zero-Loss Rehydration:**
   - Every mission spawned by OMG uses `OMG_<SIDE>_<KIND>_<SERIAL>` (e.g. `OMG_DZ_NAVAL_03`, `OMG_MA_HVAHUNT_02`).
   - Any temporary 4-RP bounding box created for an `HVA_AIR` intercept or `SUB_CONTACT` ASW sweep uses `OMG_RP_<SIDE>_<SERIAL>_1..4`.
   - Metadata (`createdEpoch`, `kind`, `targetGuid`, `rpNames`) is persisted in the CMO Key-Value Store (`OMG_STATE_<SIDE>`) so saving and reloading mid-scenario restores all cooldowns and GC cleanup cleanly.
2. **Deduplication Against Existing Attacks:**
   - Before reacting to a contact `c`, OMG checks whether `c.guid` (or any contact within `15 NM` for grouped naval TFs / SAM sites) is **already** assigned as a target on any active author mission or `OMG_*` dynamic mission — eliminating duplicate simultaneous strikes against the same ship or radar.
3. **Cooldown & Package Thresholds (`minPackageSize`):**
   - Prevents single-aircraft drip-feed into integrated air defense (e.g. an Algerian Naval Strike will not launch 1 lone `Su-30MKA`; it waits until at least `minPackageSize = 4` ASuW-capable aircraft are ready/readying at a reachable base, unless `MinReadyNow` is met).
   - Enforces `cooldownMinutes` per threat category per side so an opponent never blows its entire cruise-missile stockpile in the first 30 minutes.
4. **Native Flight/Doctrine Delegation:**
   - Newly created dynamic missions inherit sensible defaults via `ScenEdit_SetMission(...)` (e.g., `OneTimeOnly = true` or `FlightSize = 2`, `TankerUsage = 1` if standing tankers exist on that side, `Escort` boolean when SEAD jets are attached via `ScenEdit_AssignUnitToMission(u.guid, mName, true)`).

---

## 6. CMO Engine Guardrails & Verified Lua API Matrix

| Operation | Verified CMO API | Engine Guardrail / Note |
| :--- | :--- | :--- |
| **List Side Units** | `sideObj:unitsBy("Aircraft", nil, nil)` | Always pass 3 arguments (or wrap with fallback per Reference §27.12); fetch full wrapper via `ScenEdit_GetUnit({ guid = d.guid })`. |
| **Read Fields Safely** | `SafeField(obj, key, fallback)` | **Never call `rawget(...)`** — `rawget` is `nil` in CMO's stripped sandbox (§33.3). Use `pcall(function() return obj[key] end)`. |
| **Check Aircraft TTR** | `u.readytime` & `u.condition` | `u.timetoready` does **not** exist (§21.4). Ready iff `readytime == 0` / `"0"` / `"00:00:00"` / `nil` or `condition == "Ready"`. |
| **Poll Fog-of-War Contacts** | `ScenEdit_GetContacts(sideName)` | Returns `CMO__Contact` list for that side only; inspect `c.guid`, `c.actualunitid` (only for deduplication, never to bypass classification), `c.type`, `c.classificationlevel`, `c.posture`, `c.age`, `c.latitude`, `c.longitude`. |
| **Manage Dynamic Missions** | `ScenEdit_AddMission`, `ScenEdit_SetMission`, `ScenEdit_DeleteMission`, `ScenEdit_GetMissions` | Check existing mission before adding; unassign all units (`ScenEdit_AssignUnitToMission(guid, nil)`) before deleting any `OMG_*` mission to avoid zombie group/mission links. |
| **Assign Units & Targets** | `ScenEdit_AssignUnitToMission(uGuid, mName, isEscort)`, `ScenEdit_AssignUnitAsTarget(targetGuids, mName)` | Assign targets using contact GUIDs (`c.guid`) for reactive strikes; use `isEscort = true` for attached SEAD/CAP sweep flights. |
| **Rearm Without Cheating** | `ScenEdit_SetLoadout({ UnitName = guid, LoadoutID = lid, IgnoreMagazines = false })` | Omit `TimeToReady_Minutes` so DB3000 turnaround time and airbase/ship magazines are strictly respected. |
| **Temporary Patrol Boxes** | `ScenEdit_AddReferencePoint`, `ScenEdit_DeleteReferencePoint` | Always clean up `OMG_RP_*` points when deleting dynamic `Patrol` / `ASW` missions. |
| **Ticker Execution Pattern** | `if OMG and OMG.Tick then OMG.Tick() end` | Keep full script loaded in memory on `Scenario is Loaded` so the 15-minute trigger runs instantly without recompiling Lua every tick (§27.8). |

---

## 7. File Layout, CMO Editor Wiring & Implementation Roadmap

### Folder Structure
```text
CMO-DEV/0. Global Systems/OMG - Opponent Mission Generator/
├── design-document.md                -- This KISS v1 System Design Document
├── omg-engine.lua                    -- Self-contained portable engine + OMG_CONFIG (Phase 1–3)
├── presets/
│   └── entre-dos-tierras.lua         -- Exact DB3K v519 config for Algeria & Morocco (optional drop-in)
└── README.md                         -- Step-by-step Event Manager wiring & console test commands
```

### Minimal 2-Event CMO Editor Wiring
1. **Event 1 — `E_OMG_Init` (`Scenario is Loaded`, Repeatable = `true`):**
   - Loads/executes `omg-engine.lua` (pasted inline for release/Workshop, or `ScenEdit_RunScript(...)` during development) so global `OMG` initializes and immediately survives save/load.
2. **Event 2 — `E_OMG_Tick` (`Regular Time: 15 Minutes`, Repeatable = `true`):**
   - Action script: `if OMG and OMG.Tick then OMG.Tick() end`

### Phased Build Plan
- **Phase 1 — Core Engine, Recycling & Standing Backfill:**
  - Implement `SafeField`, `unitsBy` indexing, `RecyclableMissions` idle-pool unassignment, `RoleCatalog` lookup, realistic `ScenEdit_SetLoadout` (TTR + magazine fidelity), and Pillar 1 standing mission replenishment.
- **Phase 2 — Reactive Mission Engine (Pillar 2):**
  - Implement contact clustering & deduplication, `NAVAL_TF` air strike + in-range ship/coastal battery targeting, `HVA_AIR` BVR hunter sweep creation, `GROUND_STRIKE` artillery/UCAV/strike dispatch, `SUB_CONTACT` ASW box generation, and `OMG_*` mission/RP garbage collection.
- **Phase 3 — Proactive Waves, KVS Rehydration & *Entre dos Tierras* Tuning:**
  - Implement Pillar 3 follow-on waves, KVS cooldown persistence across save/load, *Entre dos Tierras* config tuned against live `query-scen-units.lua` exports for `Algeria` and `Morocco`, and a dev console command (`OMG.Status()`) printing idle pools, active `OMG_*` missions, and cooldown timers.
