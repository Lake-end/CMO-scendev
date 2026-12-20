## TODO and NOTES

### Open
- **Scoring & Victory/Defeat Triggers (Editor + Lua):**
  - Minus points for Spanish asset losses (ships, aircraft, etc.); positive points for accomplishing objectives / destroying key Algerian A2/AD targets.
  - Thresholds: **`<= 0`** (catastrophic losses → immediate `ScenEdit_EndScenario()` → Mission Failure) and **`>= 67`** (ceasefire/victory → `ScenEdit_EndScenario()` → Mission Success). Between `0` and `67`, scenario continues until clock runs out (Failure) or a limit is breached.
  - **4 A2/AD Pillars** to guide scoring & player tasking:
    1. Western LR SAM belt (`S-400` / `S-300PMU-2` / `HQ-9B`)
    2. DAT C2 Bunkers & Missile Logistics Depots
    3. Coastal SSM batteries (`CM-302`) + Alboran naval/submarine sea-denial forces
    4. Strategic EW emitters (`Krasukha-4` / `Murmansk-BN`) & optional forward airbase suppression (`Bousfer` / `Tafraoui`) if extra points are needed
- **Endgame Ceasefire Message (`scen-end-message.lua`):** Update `SUCCESS_HTML` to explicitly include Algeria suing for / requesting maritime ceasefire & peace negotiations when objectives and score threshold (`>= 67`) are met.

-objectives for player to complete
--Atrit Alg Navy 
--Atrit Alg Airforce
--Neutralize the A2/AD
---Command Centers
---Logistic Hubs
---LR SAM sites
---Coastal batteries
---EW sites

-Add logistics for player, Zaragoza AB has bunch of cargo planes player can use to eg. move aircraft munitions, personel etc. to AB further south which allows him to rebase his planes closer to AOO. Also there could couple logistic related missions via ships/helicopter/LPD that requires player to transport something (supplies, troops, weapon systems like GBAD or anti-ship missile batteries to Melilla/Ceuta). Not too many logistic missions, but few that actually help player to win (like planes closer to action and more friendly SAMs close to Algeria).


-Change to points limits: points start from zero, -20 is immediate loss, 67 is immediate victory. This is to accomodate the loss of the convoy ships before player has had chance to do anything to earn points.
