# MAD: Manager — Air Defence
## System Design Document (KISS Architecture v2)

**Subsystem:** Manager: Air Defence (MAD)  
**Location:** `CMO-DEV/0. Global Systems/MAD - MANAGER Air Defence/`  
**Target Environment:** Command: Modern Operations (CMO) Build v1.06+ / DB3000 v519+  
**Design Philosophy:** **KISS** — Single self-contained script (`mad-engine.lua`), one lightweight `30 Seconds` native ticker (with tiered internal cadence and zero-lag caching), zero cross-subsystem coupling, 100% Steam Workshop & scenario-portable, multi-side capable.

---

## 1. Overview & Core Principles

Stock CMO Ground-Based Air Defence (GBAD) exhibits four classic tactical weaknesses that make SEAD/DEAD campaigns overly predictable:
1. **Always-Hot Emitters:** Radars radiate continuously, letting the player map every EW and SAM battery in minutes via ELINT/ESM and destroy them with standoff weapons.
2. **Passive Deaf Sites:** Manually forcing sites `Passive` keeps them hidden, but without active IADS cueing they never wake up to fire when enemy jets enter their engagement envelope.
3. **Zero Operational Sustainment:** Destroyed launchers and Winchester batteries stay dead/empty forever, regardless of intact Command Centers (C2) and Logistics Hubs behind the front.
4. **Unrealistic AESA Ground Detection:** Modern airborne radars (e.g., F-35 SAR/GMTI) spot dark, stationary small/medium SAMs parked in forests, valleys, or urban clutter from extreme standoff ranges, ruining short-range SAM ambushes.

**MAD** solves all four with one lightweight IADS manager script—without hijacking CMO's native missile kinematics, guidance, or targeting logic, and **without relying on buggy ground unit movement/pathfinding**.

### Core Principles
1. **Single Self-Contained Script (`mad-engine.lua`):** Configuration (`MAD_CONFIG`) and engine logic live in one portable Lua file. Pasting it into two native CMO events makes any scenario 100% Steam Workshop–ready with zero external disk or `io` dependencies.
2. **Zero-Lag 30-Second Tiered Ticker:** One `30 Seconds` Regular Time trigger drives an ultra-fast bounding-box tactical ambush/pop-up check, while internal elapsed-time gates throttle IADS radar blinking (`RotationCheckSec = 300s`) and C2/logistics sustainment (`SustainmentCheckSec = 900s`).
   - Zero `sideObj.units` or `sideObj.groups` loops.
   - All facility GUIDs, DBIDs, and coordinates are cached once at `MAD.Init()`.
   - Dirty-flag EMCON/Doctrine writes ensure `ScenEdit_SetEMCON` and `ScenEdit_SetDoctrine` fire **only** on state transitions.
3. **Multi-Side Capable:** Independently manages multiple AI air-defence networks (for example, both **`Algeria`** and **`Morocco`** in *Entre dos Tierras*), each with its own sectors, C2 nodes, logistics hubs, and reserve pools.
4. **Simple Two-Node Operational Counter-Play:** Only **2 infrastructure target types** exist—**Command Centers (C2)** (coordinate sector blinking & long-range ambush cueing) and **Logistics Hubs** (enable fixed-timer attrition replacements and missile rearming).
5. **Save/Load Safe Persistence:** All duty-radar timers, ambush states, hidden-site spawn flags, reserve counts, and pending replacement/rearming timers persist in CMO's Key-Value Store (`MAD_STATE_<SIDE>`).

---

## 2. Alternating Radar Schedules: Lua Script vs. CMO Missions vs. Intermittent Emissions

| Approach | How It Works | Pros | Cons | Verdict |
| :--- | :--- | :--- | :--- | :--- |
| **Alternating CMO Missions** | Multiple overlapping dummy missions per radar with staggered activation windows. | Visual in Mission Editor. | Clutters Mission Editor; rigid schedules; **no automatic failover** if the duty radar dies; **no C2 dependency**. | **Avoid** — High editor bloat, brittle in combat. |
| **CMO Native Intermittent Emissions** (`ScenEdit_SetUnitIntermittentEmissionConfig`) | Configures CMO's built-in on/off emission timers per unit. | Native engine timing. | **Uncoordinated** across a sector (all radars can go dark or hot simultaneously); no C2 dependency; quirkier API field names. | **Not Needed** — Lua handles autonomous fallback cleanly too. |
| **Lua Sector EMCON Rotation** (`ScenEdit_SetEMCON` + `ScenEdit_SetDoctrine`) | Groups EW radars into **Sectors**, holds `activeEWCount` alive radars active on randomized timers, keeps others `Radar=Passive`, and falls back to `AUTONOMOUS_BLINK` if Sector C2 is lost. | **Zero mission clutter**; guaranteed sector coverage; instant **dead-radar failover**; clean **C2 degradation**; one unified table. | Requires MAD's 5-min rotation pass. | **Selected (Primary)** — Simplest KISS architecture with full IADS failover & C2 realism. |

---

## 3. High-Level Architecture & Tiered Tick Pipeline

MAD uses **one native `30 Seconds` Regular Time trigger** calling `MAD.Tick()`, gating heavier passes internally via `ScenEdit_CurrentTime()`:

```text
  [Native 30s Regular Time Trigger] --> MAD.Tick()
             |
             +--> [PASS 1: FAST TACTICAL] (Every 30s, < 1 ms per side)
             |     - Single ScenEdit_GetContacts(side) call (already holds lat/lon/alt)
             |     - Step Ambush SAM 3-state machine: DORMANT -> HOT -> COOLDOWN -> DORMANT
             |     - If unspawned LOCAL_PROXIMITY HiddenSites remain: bounding-box check
             |       against hostile airborne unitsBy("Aircraft") -> spawn via AddUnit (stays permanently)
             |     - Dirty-flag guard: EMCON / Doctrine called ONLY on state changes
             |
             +--> [PASS 2: IADS RADAR BLINKING] (Every RotationCheckSec = 300s / 5 min)
             |     - Audit CommandCenters health -> update sector C2 status
             |     - C2 Alive: keep activeEWCount alive radars hot, rotate on timer, instant failover
             |     - C2 Dead : AUTONOMOUS_BLINK (each radar toggles ON/OFF independently with gaps)
             |
             +--> [PASS 3: SUSTAINMENT & REPLACEMENTS] (Every SustainmentCheckSec = 900s / 15 min)
                   - Audit LogisticsHubs health (>= 1 alive required)
                   - Enqueue & spawn 5-hour (300 min) attrition replacements at 2-5 NM dry-land offset
                   - Enqueue & complete 2-hour (120 min) unlimited mount reloads (<= 25% ammo)
```

---

## 4. The Four MAD Operational Pillars

### Pillar 1 — Coordinated IADS Radar Blinking (Sectors)

Each AI side groups its EW radars into named **Sectors** (e.g., `WEST`, `CENTER`).
- **Coordinated Mode (Sector C2 Alive):** MAD keeps `activeEWCount` operational radars emitting while holding the rest `Radar=Passive`. After a randomized window (`rotateMinMinutes`–`rotateMaxMinutes`), duty shifts cleanly to standby radars.
- **Instant Dead-Radar Failover:** If an active duty radar is destroyed or loses all radar sensors (`sensor_status == "Destroyed"`), MAD immediately promotes a standby radar in that sector.
- **C2-Loss Fallback (`AUTONOMOUS_BLINK`):** If all `CommandCenters` assigned to a sector are destroyed/disabled (`damage >= MaxNodeDamagePct`), each surviving sector EW radar falls back to independent, uncoordinated blinking (`5–12 min` ON / `10–25 min` OFF rolled independently per radar), creating realistic blind spots and uncoordinated gaps.

---

### Pillar 2 — Stay-in-Place SAM Ambushes

Because CMO ground unit pathfinding is unreliable and costly, MAD avoids ground movement completely and instead relies on tight **EMCON ambush discipline + radar shutdown cooldowns**:

```text
   +--------------------------------------------------------------------+
   |                                                                    |
   v                                                                    |
[DORMANT] --(Trigger met & alive)--> [HOT] --(engageWindowSec elapsed)--> [COOLDOWN]
 - Radar = Passive                    - Radar = Active                     - Radar = Passive
 - WCS Air = Hold (2)                 - WCS Air = Free (0)                 - WCS Air = Hold (2)
 - ignore_emcon_under_attack=false    - ignore_emcon_under_attack=true     - ignore_emcon_under_attack=false
                                        (fires salvo for ~90s)               (hides dark in place for cooldownSec)
```

#### Cueing Modes
1. **IADS-Cued Ambush (Default when Sector C2 is alive):**
   - Watches own side's `ScenEdit_GetContacts(side)` (fed by blinking EW radars, passive ESM, or friendly AEW).
   - Snaps `HOT` when a hostile `Aircraft` contact enters `ambushRangeNM` (typically 40%–65% max SAM range) within `[minAltFt, maxAltFt]`.
   - Optional `ignoreWeapons = true` prevents wasting a SAM ambush reveal on decoys/standoff weapons when classified.
2. **Local Self-Defense Wake (Fallback when Sector C2 is dead, or `requireC2 = false`):**
   - Uses tight `localWakeRangeNM` (e.g., `10–15 NM`) modeling local visual/RWR/spotter cueing.

---

### Pillar 3 — Clutter-Hidden "Pop-Up" Small & Medium SAMs

Selected SHORAD/MRAD ambush batteries (`Pantsir`, `Tor-M2E`, `Buk-M2E`, `VL MICA`, etc.) are omitted from the editor map at start and stored purely as data entries in `HiddenSites`:
- **Invisible Until Triggered:** Because no unit exists in CMO's entity table, player F-35s/drones cannot detect them via unrealistic standoff SAR/GMTI.
- **Zero-Lag Proximity / Contact Trigger:**
  - When `cueMode = "LOCAL_PROXIMITY"`, MAD checks airborne hostile aircraft (`unitsBy("Aircraft")`, pre-filtered by a single combined theater bounding box) **only while at least one unspawned `LOCAL_PROXIMITY` site still exists**. Once all hidden sites have revealed, zero hostile-side scans run on the 30-second tick.
  - Scenario authors may also call `MAD.TriggerHiddenSite(side, id)` directly from a native `Unit Enters Area` event.
- **Permanent Reveal + Ambush Lifecycle (Fair Compromise):**
  - When triggered, MAD spawns the unit via `ScenEdit_AddUnit(..., autodetectable = false)`, immediately places it `HOT` (`Radar=Active`, `WCS=Free`) for `engageWindowSec`, and transfers it permanently into the regular stay-in-place `AmbushSites` table (`COOLDOWN` → `DORMANT`).
  - Once revealed, the unit **stays on the map** (never mysteriously vanishes while the player hunts it), shuts its radar off after firing to complicate BDA/SEAD, and qualifies for 5-hour attrition replacement (if `replacementPool` is set) and 2-hour rearming.

---

### Pillar 4 — Two-Node Sustainment: 5-Hour Replacements & 2-Hour Rearming

To keep scenario setup effortless, MAD tracks only **2 infrastructure target types** per side:
1. **`CommandCenters` (C2):** Destroying them breaks sector radar coordination (`AUTONOMOUS_BLINK`) and long-range ambush cueing.
2. **`LogisticsHubs`:** Destroying all hubs halts all attrition replacements and missile rearming (existing pending timers pause/abort until no hubs remain—or permanently if all hubs are gone).

#### 1. Fixed 5-Hour Attrition Replacements (`ReplaceDelayMin = 300`)
- At `MAD.Init()`, MAD automatically captures and caches `dbid` and original `(lat, lon)` for every map-placed EW radar and Ambush SAM (so you never have to write `dbid` or backup coordinates by hand).
- On the 15-minute `PASS 3` audit, if a tracked EW radar or SAM is destroyed, `>= 1` `LogisticsHub` is operational (`damage < MaxNodeDamagePct`), and `ReservePools[poolKey] > 0`:
  1. MAD starts a fixed **5-hour (`18000 s`) countdown**.
  2. When ready (provided `>= 1` `LogisticsHub` is still operational), MAD automatically finds a dry-land offset coordinate **`2.0–5.0 NM`** away from the original position via `World_GetElevation({ latitude, longitude }) > 0` (up to 16 candidates, fallback to original coords).
  3. Spawns the replacement via `ScenEdit_AddUnit(..., autodetectable = false)`, decrements `ReservePools[poolKey]`, and enrolls the new GUID cleanly.

#### 2. Fixed 2-Hour Unlimited Rearming (`ResupplyDelayMin = 120`)
- On the 15-minute `PASS 3` audit, for each alive tracked SAM not currently `HOT`:
  1. MAD inspects `u.mounts` (`mount_weapons`: `wpn_current` vs `wpn_maxcap` / `wpn_default`).
  2. If remaining primary SAM ammo is `<= ResupplyThresholdPct` (default `25%`) and `>= 1` `LogisticsHub` is operational, MAD starts a fixed **2-hour (`7200 s`) countdown** (no resupply credit cap).
  3. On completion (if both the SAM and `>= 1` `LogisticsHub` are alive), MAD refills each non-destroyed mount via `ScenEdit_AddReloadsToUnit({ side = side, guid = u.guid, mount_guid = m.mount_guid, wpn_dbid = w.wpn_dbid, number = missing })`.

---

## 5. Portable Configuration Schema (`MAD_CONFIG`)

Everything scenario-specific lives in one readable table at the top of `mad-engine.lua`:

```lua
local MAD_CONFIG = {
    TickIntervalSec            = 30,             -- Match native CMO Regular Time trigger (30 Seconds)
    RotationCheckSec           = 300,            -- Sector radar blinking & C2 audit (5 min)
    SustainmentCheckSec        = 900,            -- Logistics, 5h replacements & 2h rearming (15 min)
    DefaultReplaceDelayMin     = 300,            -- Fixed 5-hour replacement timer
    DefaultResupplyDelayMin    = 120,            -- Fixed 2-hour rearming timer
    DefaultResupplyThresholdPct = 0.25,          -- Trigger rearming at <= 25% SAM ammo left
    ReplaceOffsetMinNM         = 2.0,            -- Minimum dry-land offset from destroyed site
    ReplaceOffsetMaxNM         = 5.0,            -- Maximum dry-land offset from destroyed site
    MaxContactAgeSec           = 600,            -- Ignore stale air contacts older than 10 min
    MaxNodeDamagePct           = 50,             -- C2 / Logistics Hub offline above 50% damage

    Sides = {
        ["Algeria"] = {
            Enabled = true,
            CommandCenters = {
                { name = "Algiers IADS SOC", sector = "CENTER" },
                { name = "Oran Sector C2",   sector = "WEST" },
            },
            LogisticsHubs = {
                { name = "Bousfer AD Logistics Depot" },
            },
            ReservePools = {
                S300_RESERVE = 1,
                BUK_RESERVE  = 2,
                TOR_RESERVE  = 2,
                EW_RESERVE   = 2,
            },
            Sectors = {
                {
                    id               = "WEST",
                    activeEWCount    = 1,
                    rotateMinMinutes = 12,
                    rotateMaxMinutes = 25,
                    ewRadars         = {
                        { unitName = "Oran EW #1",    replacementPool = "EW_RESERVE" },
                        { unitName = "Tlemcen EW #2", replacementPool = "EW_RESERVE" },
                    },
                },
            },
            AmbushSites = {
                {
                    id               = "ORAN_BUK",
                    unitName         = "Oran SA-17 Buk-M2E Bn",
                    sector           = "WEST",
                    ambushRangeNM    = 22,
                    localWakeRangeNM = 12,
                    minAltFt         = 300,
                    maxAltFt         = 60000,
                    engageWindowSec  = 90,
                    cooldownSec      = 360,
                    replacementPool  = "BUK_RESERVE",
                },
            },
            HiddenSites = {
                {
                    id              = "ORAN_TOR_POPUP_1",
                    name            = "Concealed Tor-M2E #1",
                    dbid            = 0, -- Exact DB3K Facility DBID
                    lat             = 35.720,
                    lon             = -0.540,
                    sector          = "WEST",
                    cueMode         = "LOCAL_PROXIMITY", -- or "SIDE_CONTACTS"
                    triggerRangeNM  = 9,
                    engageWindowSec = 90,
                    cooldownSec     = 300,
                    replacementPool = "TOR_RESERVE",
                },
            },
        },
    },
}
```

---

## 6. Verified CMO Engine Guardrails

1. **Override EMCON Cleanly:** Call `ScenEdit_SetEMCON("Unit", guid, "Radar=Passive")` / `"Radar=Active"` **without** `Inherit;` so side defaults do not override MAD.
2. **Prevent Dormant Self-Activation:** Set `weapon_control_status_air = 2` (`Hold`) and `ignore_emcon_while_under_attack = false` whenever dormant/cooling down; set `0` (`Free`) and `true` when `HOT`.
3. **Dry-Land Offsets:** Always test `World_GetElevation({ latitude = lat, longitude = lon }) > 0` before spawning replacement batteries.
4. **Safe Mount Reloading:** Always iterate `u.mounts` and pass explicit `mount_guid` + `wpn_dbid` + missing count to `ScenEdit_AddReloadsToUnit`, skipping mounts with `mount_status == "Destroyed"`.
5. **Fast Scanning (`unitsBy`):** Use `sideObj:unitsBy("Aircraft", nil, nil)` (3-arg with 1-arg fallback); never touch `sideObj.units` or `sideObj.groups`.
6. **Pure Lua 5.4 Sandbox Compliance:** No `io`, no `rawget` (`SafeField` via `pcall`), `ScenEdit_CurrentTime()` instead of `os.time`, and `SafeField(math, "atan2", nil) or math.atan`.

---

## 7. Scenario Editor Setup (Zero External Files)

| Event Name | Trigger | Action (Lua Script) | Notes |
| :--- | :--- | :--- | :--- |
| **`E_MAD_Init`** | `Scenario is Loaded` *(Repeatable)* | Paste full `mad-engine.lua` (or `ScenEdit_RunScript(...)` during local editing) | Auto-calls `MAD.Init()`, restores KVS timers on Save/Load. |
| **`E_MAD_Tick`** | `Regular Time` → **`30 Seconds`** *(Repeatable)* | `if MAD and MAD.Tick then MAD.Tick() end` | Runs 30s tactical pass every tick; 5m & 15m passes gate internally. |
