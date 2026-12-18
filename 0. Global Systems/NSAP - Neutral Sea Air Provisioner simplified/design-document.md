# NSAP — Neutral Sea & Air Provisioner (Simplified Static-Theater Edition)
## System Design Document (KISS Architecture v1)

**Subsystem:** Neutral Sea & Air Provisioner — Simplified (`NSAP`)  
**Location:** `CMO-DEV/0. Global Systems/NSAP - Neutral Sea Air Provisioner simplified/`  
**Target Environment:** Command: Modern Operations (CMO) Build v1.06+ / DB3000 v519+  
**Design Philosophy:** **KISS** — Single self-contained `nsap-engine.lua`, zero player-fleet scanning, zero Trojans, 100% zone-driven despawning.

---

## 1. Purpose & Differences vs. Convoy28 NSAP

In static theater scenarios (where the conflict stays inside a fixed regional map rather than moving across an ocean), full NSAP's fleet clustering, horizon rings, and Trojan escalation state machines are unnecessary overhead.

This simplified edition removes ~65% of the codebase:
- **Zero player-side unit scanning** and **zero Trojan / `UNKNOWN1–3` inspection sweeps**.
- **Two Editor-drawn Standard Zones govern everything:**
  - **`"NSAP"`** *(Side: `Neutral`)*: Generous bounding polygon around the theater. Tracked neutral ships & aircraft despawn automatically once they cross back out of `"NSAP"` (guarded by an `enteredZone` flag), land, arrive at port, or hit safety TTL.
  - **`"NSAP BIO"`** *(Side: `Nature`)*: Water polygon where whales/fish/false sonar contacts spawn and rotate cleanly on a **fixed 1-hour (`3600s`) lifetime**.
- **Automatic Neutral No-Navigation Zone Compliance:** You draw any military exclusion / no-fly polygons as `No-Navigation Zones` for side `Neutral` in the CMO Editor—CMO's native routing steers airliners and cargo ships around them automatically.

---

## 2. Spawning & Lifecycle Rules

| Domain | Side | Spawn Rule | Despawn Rule |
| :--- | :--- | :--- | :--- |
| **Civilian Air** (`A320`, `737-800`, `A330`, `777`, `ATR-72`) | `Neutral` *(blind)* | Auto-discovers all `Neutral` airfields via `unitsBy("Facility")`. Spawns directly at cruise altitude (`~36,000 ft` for jets, `~20,000 ft` for turboprops) over departure airfield, flying `rtb = true` to a different hub. | Exits `"NSAP"` **after** `enteredZone == true`, or lands (`condition ~= "Airborne"`), or hits 6h TTL. |
| **Merchant Ships** (24 DB3K classes) | `Neutral` *(blind)* | Reads data-only `NSAP_CONFIG.Ports` coordinates (zero map port units). Spawns `2–5.5 NM` offshore of Port A (`World_GetElevation <= -12`) sailing to Port B. *(Falls back to random deep water inside `"NSAP"` if `Ports = {}`.)* | Arrives within `8 NM` of Port B, or exits `"NSAP"` **after** `enteredZone == true`, or hits 6h TTL. |
| **Biologics** (7 whale / fish / false-contact models) | `Nature` *(blind)* | Spawns at random deep water (`<= -20m`, depth clamped to 70% seabed) inside `"NSAP BIO"`. | Fixed **1-hour (`3600s`)** elapsed timer. |

*Optional T=0 Seeding (`SeedOnInit = true`):* Seeds `6` airliners, `8` ships partway along routes, and `4` biologics once on fresh scenario start so the theater is not empty at `T=0`; every subsequent spawn starts strictly over departure airfields, near ports, or inside `"NSAP BIO"`.

---

## 3. Minimal 2-Event Editor Setup

No separate init script is required:
1. **`E_NSAP_Init`** (`Scenario is Loaded`, Repeatable): Paste/load `nsap-engine.lua` (auto-calls `NSAP.Init()`).
2. **`E_NSAP_Tick`** (`Regular Time: 15 Minutes`, Repeatable): `if NSAP and NSAP.Run then NSAP.Run() end`.
