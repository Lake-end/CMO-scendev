# NSAP: Neutral Sea & Air Provisioner — Convoy 2028
## Master System Design Document

**Subsystem:** Neutral Sea and Air Provisioner (NSAP)  
**Location:** `Global/Convoy28/NSAP/`  
**Target Environment:** Command: Modern Operations (CMO)  
**Measurement Units:** Nautical Miles (NM), Knots (kts), Feet (ft)  

---

## 1. Executive Summary & Operational Vision

**Convoy 2028** depicts a high-stakes transatlantic reinforcement convoy transporting a Canadian heavy brigade in chartered commercial vessels from **Halifax, Nova Scotia** to **Bremerhaven, Germany**, escorted by a light multinational **NATO** task group against **Russian** naval, submarine, air, and grey-zone threats.

The North Atlantic, English Channel, North Sea, and Norwegian Sea are among the busiest maritime and aviation corridors on Earth. Static placement of hundreds of neutral contacts would degrade CMO frame rates and save sizes. **NSAP** dynamically provisions, steers, inspects, escalates, and recycles commercial aircraft, merchant shipping, subsurface biologics, and covert Russian-aligned "Trojan" vessels around active NATO task groups and patrols.

### 1.1 Core Design Objectives
1. **Dynamic Lifecycle over Static Population:** Maintain realistic traffic density (`MaxAir = 30`, `MaxShips = 30`, `MaxBiologics = 15`, `TotalLimit = 75`) strictly inside operational relevance rings around NATO ships and airborne MPAs.
2. **Zero "Thin-Air" Spawning:** Aircraft spawn 240–320 NM out; surface vessels spawn 45–75 NM out (or forward in MPA search cones); biologics spawn 25–45 NM out (or 15–30 NM ahead of ASW aircraft).
3. **Zero-Stutter Performance Engineering:**
   - Sides `Neutral` and `Nature` operate with `isblind = true, IsCommunicating = false`.
   - Gateway airfields are discovered **once** per session using `sideObj:unitsBy("Facility", nil, nil)`—eliminating scenario-wide `ScenEdit_GetUnit({ name = ... })` database scans.
   - Surface ship culling is modulo-interleaved across even/odd ticks (`50%` fewer `ScenEdit_GetUnit` queries).
   - Biologic TTL age is serialized inline (`guid:Bio:age` in `NSAP_ACTIVE_UNITS`), eliminating 30+ per-tick KVS lookups.
   - Ship inspection state and Trojan metadata are cached in RAM (`resolvedCache`, `trojanMetaCache`) and cleaned up on cull.
   - Narrow-sea waypoints use 4-point water validation (`World_GetElevation`) to prevent coastal navmesh freezes.
4. **Tiered Trojan Escalation (`UNKNOWN1` / `UNKNOWN2` / `UNKNOWN3` / `Russia`):** Covert vessels spawn stealthily on `Neutral` (or `UNKNOWN1` via KVS), unmask under close NATO inspection to `UNKNOWN2` (Unfriendly) or `UNKNOWN3` (Hostile), and expose `NSAP.EscalateTrojan()` for scripted escalation.

---

## 2. Theater Zones, Shipping Lanes & Waypoint Geometry

### 2.1 Theater Zone Classification (`GetTheaterZone`)
NSAP partitions the northern operating theater into five geographic zones:

| Zone | Bounds | Sea Type | Trojan Prob | Typical Traffic |
| :--- | :--- | :--- | :--- | :--- |
| **`WesternAtlantic`** | `lon < -45.0` | Confined near Halifax (`lon < -58.0`), open on Grand Banks | `8%` | Halifax–Grand Banks cargo, Grand Banks fishing trawlers |
| **`MidAtlantic`** | Open North Atlantic | Open Ocean | `5%` | Panamax containers, VLCC tankers, bulkers on Great Circle NAT lanes |
| **`Channel`** | `47N–52N`, `12W–2E` | Confined Sea | `12%` | Western Approaches & Dover Strait Ro-Ro, feeders, coastal shipping |
| **`NorthSea`** | `51.2N–60.5N`, `2.5W–10.5E` | Confined Sea | `12%` / `8%` | German Bight (Bremerhaven), Skagerrak, offshore rig supply vessels |
| **`NorwegianSea`** | `lat >= 60.5N` or (`lat >= 58N` & `lon < 2E`) | Open Ocean | `12%` | GIUK transit, Norwegian coastal cargo, Arctic trawlers |

### 2.2 Narrow-Sea 4-Point Waypoint Validation (`FindOpenWaterWaypoint`)
In confined northern waters (English Channel, North Sea, Nova Scotia approaches), projecting a 300 NM course leg can cross Great Britain, France, the Netherlands, Denmark, or Nova Scotia—causing CMO's naval pathfinder to stall.
- For **confined seas**, NSAP tests shorter leg tiers (`80–120 NM`, fallback `45 NM`, `25 NM`).
- For **open ocean**, NSAP tests `220–300 NM` (fallback `120 NM`, `60 NM`).
- Every candidate leg tests **4 points** (`25%`, `50%`, `75%`, `100%`) for navigable depth (`<= -12m`) across heading offsets `{ 0, 180, ±30, ±60, ±90, ±120 }`, guaranteeing straight water-only courses with `<0.1 ms` pathfinder cost.

### 2.3 High-Latitude Inspection Bounding Box
At `60°N–70°N` (North Sea / Norwegian Sea), longitude degrees narrow significantly (`1° lon ≈ 30 NM` at `60°N`, `20.5 NM` at `70°N`). `RunVisualInspectionSweep` uses latitude-safe tolerances (`dLat <= maxDistNM / 45.0`, `dLon <= maxDistNM / 15.0`) before running spherical `DistNM()`, guaranteeing valid visual inspection at all northern latitudes while keeping `O(N*M)` trig overhead near zero.

---

## 3. Civil Aviation & Gateway Airfields

### 3.1 25 Gateway Hubs (`spawn-civil-airfields.lua` v1)
- **16 North Hubs:** `CYHZ` (Halifax), `CYYT` (St. John's), `KBOS` (Boston), `KJFK` (New York JFK), `CYYZ` (Toronto), `BIKF` (Keflavik), `EINN` (Shannon), `LPPD` (Ponta Delgada), `EGLL` (London Heathrow), `LFPG` (Paris CDG), `EHAM` (Amsterdam Schiphol), `EDDH` (Hamburg), `EDDF` (Frankfurt), `ENGM` (Oslo), `ENBR` (Bergen), `ENTC` (Tromso).
- **9 South Hubs (long-haul variety):** `LEMD` (Madrid), `LPPT` (Lisbon), `GOOY` (Dakar), `GVAC` (Sal), `SBRF` (Recife), `SBGL` (Rio de Janeiro), `SAEZ` (Buenos Aires), `SUMU` (Montevideo), `SCEL` (Santiago).

Airliners spawn 240–320 NM from a NATO surface cluster, pick a North destination 80% of the time (South 20%), bias toward `LongHaul` widebodies (A330-200, B777-300ER) over the mid-Atlantic, and set `homebase = destGuid, rtb = true` without manual `course` waypoints so CMO flies them straight to their destination.

---

## 4. Subsurface Biologics & Bathymetry Safety

Biologics spawn on side `Nature` ahead of airborne NATO ASW aircraft (15–30 NM) or around NATO surface clusters (25–45 NM), with 16 NM inter-pod anti-clumping and a 24-tick (6-hour) TTL stored inline in `NSAP_ACTIVE_UNITS` (`guid:Bio:age`).

Because North Sea, English Channel, and Grand Banks shelf depths can be shallower than a deep-ocean whale's default `-250 ft` depth, `SpawnBiologicsPod` queries `World_GetElevation` at the spawn coordinate and clamps depth to at least `35 ft` above the seabed (capped at `-30 ft`).

---

## 5. Trojan Grey-Zone Matrix & Escalation Flow

```text
[ Spawn: Neutral (or UNKNOWN1) ]
               |
   NATO Aircraft / Escort <= 2.0 NM (1 tick)
               |
       +-------+-------+
       |               |
[ Genuine Civil ]   [ Covert Russian-Aligned Trojan ]
  Cleared msg          |
                       +--> SpyTrawler / ShadowTanker / HarassmentVessel -> UNKNOWN2 (Unfriendly)
                       |
                       +--> DroneCarrier -------------------------------> UNKNOWN3 (Hostile)
                       |
               [ Optional Scripted Escalation via NSAP.EscalateTrojan() ]
                       |
                       +--> UNKNOWN2 -> UNKNOWN3 -> Russia
```

### 5.1 Public API
```lua
-- Escalate any unit to UNKNOWN1 / UNKNOWN2 / UNKNOWN3 / Russia
NSAP.EscalateTrojan(unitGuid, "UNKNOWN3", "Launched hostile FPV/recon drones")

-- Query all active Trojan vessels currently tracked by NSAP
local trojans = NSAP.GetActiveTrojans()
for _, t in ipairs(trojans) do
    print(t.guid, t.name, t.side, t.archetype, t.stage)
end

-- Re-scan Neutral facilities if airfields were added mid-scenario
NSAP.RefreshGateways()
```

---

## 6. NATO Aircraft Role Cache & Submarine Clustering (`nsap-engine.lua` v2 / `query-nato-units.lua` v2)

In CMO, `sideObj:unitsBy("Aircraft", nil, nil)` returns unit **callsigns** (e.g., `MASTADON #1`, `MANATEE 1`, `AJAX #1`) rather than platform class names. Filtering solely on `desc.name` keywords misses shipboard ASW helicopters and UAVs.

To support **100% of `NATO` and transferable `NATO-NPC` units** while maintaining zero-stutter performance:
- **`NSAP_AIRCRAFT_DBID_ROLES` + Per-GUID Cache (`aircraftRoleCache`)**: On first sight, each player aircraft GUID is classified once by exact `u.dbid` (with `(u.classname .. " " .. u.name):lower()` keyword fallback) into one of five roles:
  - **`MPA_ASW`** (`P-8A Poseidon`, `BR.1150 Atlantique 2`, `P-3C Orion CUP+`): Registers forward `MPA` search cluster, airborne ASW biologic seeding, and visual Trojan inspection.
  - **`MPA`** (`E-3A Sentry`, `E-7A Wedgetail`, `Merlin ASaC.5 [Crowsnest]`, `MQ-9B Guardian`, `European MALE RPAS`): Registers forward `MPA` search cluster and visual Trojan inspection.
  - **`ASW`** (`CH-148 Cyclone`, `Merlin HM.2`, `NH90 NFH`/`SH-90A`/`Caiman`/`Sea Tiger`, `Lynx Mk95`, `MH-60R Seahawk`, `Wildcat HMA.2`): Registers airborne ASW biologic seeding and visual Trojan inspection.
  - **`RECON`** (`Camcopter S-100`/`Peregrine`, `ScanEagle`, `Skeldar V-200`, `VSR700`, `H160M Guepard`, `SA.365F1 Dauphin 2`, `NH90 NTH [Sea Lion]`): Registers airborne visual Trojan inspection (`<= 2.0 NM`).
  - **`IGNORE`** (`F-35A`, `F-35B`, `Eurofighter Typhoon`/`FGR.4`, `CF-188A`, `A330 MRTT`, `CC-177`, `EC.665 Tigre HAD`): Cached once and skipped with **zero** `ScenEdit_GetUnit` calls on all subsequent ticks (`0.00 ms`).
- **Multi-Group Surface & Submarine Clustering**: Supports up to `MAX_SURF_CLUSTERS = 6` to cover the Halifax convoy plus transferred `NATO-NPC` escorts/carrier groups, and includes a lightweight `GetSideUnitsBy(sideObj, "Submarine")` pass so forward-deployed submarines (e.g., `S 119 Astute`) receive ambient shipping and biologic contacts without triggering surface boarding alerts.

Run [`query-nato-units.lua`](file:///d:/SteamLibrary/steamapps/common/Command%20-%20Modern%20Operations/Lua/Development/Global/Convoy28/NSAP/query-nato-units.lua) (`v2`) in the CMO Lua Console (`TARGET_SIDE = "NATO"` or `"NATO-NPC"`) to audit all ship/sub/aircraft classes, DBIDs, loadouts, and exact NSAP role mappings.
