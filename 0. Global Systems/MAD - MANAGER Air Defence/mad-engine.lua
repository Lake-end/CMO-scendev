-- ==============================================================================
-- MAD: MANAGER — AIR DEFENCE (KISS ARCHITECTURE)
-- ENGINE & PORTABLE CONFIGURATION v11
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Target Environment : Command: Modern Operations (CMO) Build v1.06+ / DB3K v519+
-- Design Philosophy  : KISS — Single self-contained script, 1 lightweight
--                      30-second native ticker with internal tiering and
--                      zero-lag caching, zero cross-subsystem coupling,
--                      100% Steam Workshop & scenario-portable.
--
-- Features:
--   1. Multi-Side Support (e.g. Algeria & Morocco in Entre dos Tierras).
--   2. Pillar 1 (Coordinated IADS Radar Blinking): Sector EW radars rotate on
--      randomized timers with instant dead-radar failover. If Sector C2 is
--      destroyed, surviving radars fall back to uncoordinated AUTONOMOUS_BLINK.
--      If all EW radars in a sector are lost, 1 surviving long-range SAM
--      assumes EW_FALLBACK search rotation (demoted automatically if EW recovers).
--   3. Pillar 2 (Stay-in-Place SAM Ambushes): Batteries stay Radar=Passive &
--      WCS=Hold until hostile aircraft enter NEZ/ambush range, snap HOT for an
--      engagement window, then go dark in place (no buggy ground movement).
--   4. Pillar 3 (Clutter-Hidden Pop-Up SAMs): Concealed SHORAD/MRAD sites exist
--      only in config until hostile aircraft enter pop-up range (or dynamically
--      spawn ahead of hostile aircraft inside sovereign TerritoryPolygon via
--      DynamicHiddenPools), then spawn via ScenEdit_AddUnit and join the
--      permanent stay-in-place ambush lifecycle.
--   5. Pillar 4 (Two-Node Sustainment): Destroyed SAMs/EW radars respawn via a
--      fixed 5-hour timer at an automatic 2-5 NM dry-land offset while >= 1
--      Logistics Hub and ReservePool remain. Low-ammo SAMs rearm on a fixed
--      2-hour unlimited timer while >= 1 Logistics Hub lives.
--   6. Pillar 5 (Ground EW Jamming): Radar jammers (e.g. Krasukha-4) stay
--      OECM=Passive until threats enter sector/trigger range, then burst OECM
--      for a timed window before going silent; strategic HF/comms jammers
--      (e.g. Murmansk-BN) rotate on randomized duty cycles via ScenEdit_SetEMCON.
--
-- Editor Wiring:
--   * Event 1 ("Scenario is Loaded", Repeatable): Load/paste mad-engine.lua
--   * Event 2 ("Regular Time: 30 Seconds", Repeatable):
--       if MAD and MAD.Tick then MAD.Tick() end
-- ==============================================================================

MAD = MAD or {}
MAD.VERSION = "v11"

-- ==============================================================================
-- 1. PORTABLE CONFIGURATION (Edit this section per scenario)
-- ==============================================================================
local MAD_CONFIG = {
    TickIntervalSec             = 30,             -- Match native CMO Regular Time trigger (30s recommended)
    RotationCheckSec            = 300,            -- Sector radar blinking & C2 audit cadence (5 min)
    SustainmentCheckSec         = 900,            -- Logistics, 5h replacements & 2h rearming cadence (15 min)
    DevModeKey                  = "MAD_DEV_MODE", -- Toggle via MAD.SetDevMode(true)
    VerboseLog                  = false,          -- Always print event logs even outside DevMode
    DefaultReplaceDelayMin      = 300,            -- Fixed 5-hour replacement timer (minutes)
    DefaultResupplyDelayMin     = 120,            -- Fixed 2-hour rearming timer (minutes)
    DefaultResupplyThresholdPct = 0.25,           -- Queue rearming when primary SAM ammo <= 25%
    ReplaceOffsetMinNM          = 2.0,            -- Min NM dry-land offset from destroyed site
    ReplaceOffsetMaxNM          = 5.0,            -- Max NM dry-land offset from destroyed site
    MaxContactAgeSec            = 600,            -- Ignore air contacts older than 10 minutes
    MaxNodeDamagePct            = 50,             -- C2 / Logistics Hub considered offline above 50% damage
    DefaultEngageWindowSec      = 90,             -- How long an ambush SAM radiates/engages once triggered
    DefaultCooldownSec          = 360,            -- How long an ambush SAM stays dark after firing (6 min)
    DynamicHiddenGlobalMinSec   = 120,            -- Min seconds (2m) global pacing between ANY dynamic pop-up spawns
    DynamicHiddenGlobalMaxSec   = 300,            -- Max seconds (5m) global pacing between ANY dynamic pop-up spawns

    -- Configure one entry per AI side you want MAD to manage.
    -- Leave Sides empty or set Enabled = false until unit names/DBIDs match your scenario.
    Sides = {
        ["Algeria"] = {
            Enabled = true,

            -- Infrastructure Target Type 1: Command Centers (C2) (empty = sector C2 treated alive)
            CommandCenters = {
                { id = "ALG_C2_WEST_1", name = "DAT Western Sector Command Bunker #1 (Oran / 2nd MR)",           sector = "WEST" },
                { id = "ALG_C2_WEST_2", name = "DAT Western Frontier C2 Bunker #2 (Tlemcen)",                    sector = "WEST" },
                { id = "ALG_C2_CTR_1",  name = "DAT National Air Defense Command Bunker #3 (Réghaïa / Algiers)", sector = "CENTER" },
                { id = "ALG_C2_STH_1",  name = "DAT Southern Sector Command Bunker #4 (Béchar / 3rd MR)",        sector = "SOUTH" },
            },

            -- Infrastructure Target Type 2: Logistics Hubs (empty = no scripted respawns)
            LogisticsHubs = {
                { id = "ALG_LOG_1", name = "DAT Western Missile Depot #1 (Sidi Bel Abbès)" },
                { id = "ALG_LOG_2", name = "DAT Northwest Ordnance Complex #2 (Mascara)" },
                { id = "ALG_LOG_3", name = "DAT Central SAM Logistics Complex #3 (Blida / Algiers)" },
                { id = "ALG_LOG_4", name = "DAT Interior Missile Reserve Depot #4 (Ain Oussera)" },
            },

            -- Finite attrition reserve counts (doubled for Algeria to force targeting of C2/Logistics enablers)
            ReservePools = {
                EW_RADAR  = 6,
                SAM_LONG  = 4,
                SAM_MED   = 8,
                SAM_SHORT = 8,
            },

            -- Sector EW radar rotation groups (coastal Mys-M1E radars stay always active)
            Sectors = {
                {
                    id               = "WEST",
                    activeEWCount    = 2,
                    rotateMinMinutes = 12,
                    rotateMaxMinutes = 22,
                    ewRadars         = {
                        { unitName = "Rezonans-NE OTH #1 (Oran Highlands)", replacementPool = "EW_RADAR" },
                        { unitName = "Nebo SVU Radar #1 (Oran)",            replacementPool = "EW_RADAR" },
                        { unitName = "Nebo SVU Radar #2 (Tlemcen)",         replacementPool = "EW_RADAR" },
                        { unitName = "Big Bird C Radar #1 (Oran)",          replacementPool = "EW_RADAR" },
                        { unitName = "Snow Drift Radar #1 (Oran)",          replacementPool = "EW_RADAR" },
                        { unitName = "Snow Drift Radar #2 (Tlemcen)",       replacementPool = "EW_RADAR" },
                    },
                },
                {
                    id               = "CENTER",
                    activeEWCount    = 1,
                    rotateMinMinutes = 15,
                    rotateMaxMinutes = 25,
                    ewRadars         = {
                        { unitName = "Rezonans-NE OTH #2 (Algiers Highlands)", replacementPool = "EW_RADAR" },
                        { unitName = "Big Bird C Radar #2 (Algiers)",          replacementPool = "EW_RADAR" },
                    },
                },
                {
                    id               = "SOUTH",
                    activeEWCount    = 1,
                    rotateMinMinutes = 15,
                    rotateMaxMinutes = 25,
                    ewRadars         = {
                        { unitName = "Nebo SVU Radar #3 (Tindouf)", replacementPool = "EW_RADAR" },
                    },
                },
            },

            -- Map-placed SAM batteries held dark in ambush posture until triggered
            -- (Frontier, capital, and airbase guard SAMs + coastal/SHORAD defense stay always-active)
            AmbushSites = {
                { id = "ALG_S400_3",  unitName = "S-400 Bn #3 (Oran East / Arzew)",       sector = "WEST",   ambushRangeNM = 85, localWakeRangeNM = 40, minAltFt = 500, maxAltFt = 100000, engageWindowSec = 120, cooldownSec = 300, ignoreWeapons = true,  replacementPool = "SAM_LONG" },
                { id = "ALG_S400_4",  unitName = "S-400 Bn #4 (Mostaganem / Alboran)",    sector = "WEST",   ambushRangeNM = 85, localWakeRangeNM = 40, minAltFt = 500, maxAltFt = 100000, engageWindowSec = 120, cooldownSec = 300, ignoreWeapons = true,  replacementPool = "SAM_LONG" },
                { id = "ALG_S400_6",  unitName = "S-400 Bn #6 (Algiers East / Réghaïa)",  sector = "CENTER", ambushRangeNM = 85, localWakeRangeNM = 40, minAltFt = 500, maxAltFt = 100000, engageWindowSec = 120, cooldownSec = 300, ignoreWeapons = true,  replacementPool = "SAM_LONG" },
                { id = "ALG_S300_2",  unitName = "S-300PMU-2 Bn #2 (Sidi Bel Abbès)",     sector = "WEST",   ambushRangeNM = 65, localWakeRangeNM = 30, minAltFt = 300, maxAltFt = 90000,  engageWindowSec = 120, cooldownSec = 300, ignoreWeapons = true,  replacementPool = "SAM_LONG" },
                { id = "ALG_S300_7",  unitName = "S-300PMU-2 Bn #7 (Algiers / Blida)",     sector = "CENTER", ambushRangeNM = 65, localWakeRangeNM = 30, minAltFt = 300, maxAltFt = 90000,  engageWindowSec = 120, cooldownSec = 300, ignoreWeapons = true,  replacementPool = "SAM_LONG" },
                { id = "ALG_S300_8",  unitName = "S-300PMU-2 Bn #8 (Jijel / Eastern Coast)", sector = "CENTER", ambushRangeNM = 65, localWakeRangeNM = 30, minAltFt = 300, maxAltFt = 90000, engageWindowSec = 120, cooldownSec = 300, ignoreWeapons = true,  replacementPool = "SAM_LONG" },
                { id = "ALG_HQ9B_1",  unitName = "HQ-9B Bn #1 (Mecheria AB)",             sector = "WEST",   ambushRangeNM = 65, localWakeRangeNM = 30, minAltFt = 300, maxAltFt = 90000,  engageWindowSec = 120, cooldownSec = 300, ignoreWeapons = true,  replacementPool = "SAM_LONG" },
                { id = "ALG_BUK3_1",  unitName = "Buk-M3 Plt #1 (Oran / Bousfer)",        sector = "WEST",   ambushRangeNM = 26, localWakeRangeNM = 14, minAltFt = 100, maxAltFt = 65000,  engageWindowSec = 90,  cooldownSec = 300, ignoreWeapons = true,  replacementPool = "SAM_MED" },
                { id = "ALG_BUK3_2",  unitName = "Buk-M3 Plt #2 (Tlemcen)",               sector = "WEST",   ambushRangeNM = 26, localWakeRangeNM = 14, minAltFt = 100, maxAltFt = 65000,  engageWindowSec = 90,  cooldownSec = 300, ignoreWeapons = true,  replacementPool = "SAM_MED" },
                { id = "ALG_BUK3_4",  unitName = "Buk-M3 Plt #4 (Algiers)",               sector = "CENTER", ambushRangeNM = 26, localWakeRangeNM = 14, minAltFt = 100, maxAltFt = 65000,  engageWindowSec = 90,  cooldownSec = 300, ignoreWeapons = true,  replacementPool = "SAM_MED" },
                { id = "ALG_BUK2_1",  unitName = "Buk-M2E Plt #1 (Mecheria)",             sector = "WEST",   ambushRangeNM = 26, localWakeRangeNM = 14, minAltFt = 100, maxAltFt = 65000,  engageWindowSec = 90,  cooldownSec = 300, ignoreWeapons = true,  replacementPool = "SAM_MED" },
                { id = "ALG_BUK2_2",  unitName = "Buk-M2E Plt #2 (Béchar)",               sector = "SOUTH",  ambushRangeNM = 26, localWakeRangeNM = 14, minAltFt = 100, maxAltFt = 65000,  engageWindowSec = 90,  cooldownSec = 300, ignoreWeapons = true,  replacementPool = "SAM_MED" },
                { id = "ALG_BUK2_3",  unitName = "Buk-M2E Plt #3 (Oum El Bouaghi)",       sector = "CENTER", ambushRangeNM = 26, localWakeRangeNM = 14, minAltFt = 100, maxAltFt = 65000,  engageWindowSec = 90,  cooldownSec = 300, ignoreWeapons = true,  replacementPool = "SAM_MED" },
                { id = "ALG_BUK2_4",  unitName = "Buk-M2E Plt #4 (Laghouat)",             sector = "SOUTH",  ambushRangeNM = 26, localWakeRangeNM = 14, minAltFt = 100, maxAltFt = 65000,  engageWindowSec = 90,  cooldownSec = 300, ignoreWeapons = true,  replacementPool = "SAM_MED" },
                { id = "ALG_TOR_1",   unitName = "Tor-M2KM Plt #1 (Tafraoui AB)",         sector = "WEST",   ambushRangeNM = 10, localWakeRangeNM = 8,  minAltFt = 50,  maxAltFt = 35000,  engageWindowSec = 90,  cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_SHORT" },
                { id = "ALG_TOR_4",   unitName = "Tor-M2KM Plt #4 (Boufarik AB)",         sector = "CENTER", ambushRangeNM = 10, localWakeRangeNM = 8,  minAltFt = 50,  maxAltFt = 35000,  engageWindowSec = 90,  cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_SHORT" },
                -- Dedicated C2 Bunker & Logistics Depot Medium-Range Defenders (engageWeapons=false so incoming SEAD/standoff ordnance is engaged)
                { id = "ALG_BUK3_5",  unitName = "Buk-M3 Plt #5 (Oran DAT C2)",           sector = "WEST",   ambushRangeNM = 26, localWakeRangeNM = 14, minAltFt = 100, maxAltFt = 65000,  engageWindowSec = 90,  cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_MED" },
                { id = "ALG_BUK2_5",  unitName = "Buk-M2E Plt #5 (Tlemcen DAT C2)",       sector = "WEST",   ambushRangeNM = 26, localWakeRangeNM = 14, minAltFt = 100, maxAltFt = 65000,  engageWindowSec = 90,  cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_MED" },
                { id = "ALG_BUK3_6",  unitName = "Buk-M3 Plt #6 (Réghaïa DAT HQ)",        sector = "CENTER", ambushRangeNM = 26, localWakeRangeNM = 14, minAltFt = 100, maxAltFt = 65000,  engageWindowSec = 90,  cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_MED" },
                { id = "ALG_BUK2_6",  unitName = "Buk-M2E Plt #6 (Béchar DAT C2)",        sector = "SOUTH",  ambushRangeNM = 26, localWakeRangeNM = 14, minAltFt = 100, maxAltFt = 65000,  engageWindowSec = 90,  cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_MED" },
                { id = "ALG_BUK3_7",  unitName = "Buk-M3 Plt #7 (Sidi Bel Abbès Depot)",  sector = "WEST",   ambushRangeNM = 26, localWakeRangeNM = 14, minAltFt = 100, maxAltFt = 65000,  engageWindowSec = 90,  cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_MED" },
                { id = "ALG_BUK2_7",  unitName = "Buk-M2E Plt #7 (Mascara Depot)",        sector = "WEST",   ambushRangeNM = 26, localWakeRangeNM = 14, minAltFt = 100, maxAltFt = 65000,  engageWindowSec = 90,  cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_MED" },
                { id = "ALG_BUK3_8",  unitName = "Buk-M3 Plt #8 (Blida Logistics Hub)",   sector = "CENTER", ambushRangeNM = 26, localWakeRangeNM = 14, minAltFt = 100, maxAltFt = 65000,  engageWindowSec = 90,  cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_MED" },
                { id = "ALG_BUK2_8",  unitName = "Buk-M2E Plt #8 (Ain Oussera Depot)",    sector = "CENTER", ambushRangeNM = 26, localWakeRangeNM = 14, minAltFt = 100, maxAltFt = 65000,  engageWindowSec = 90,  cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_MED" },
            },

            -- Threat-triggered ground radar jammers (OECM=Passive until hostile air threats enter triggerRangeNM)
            JammerSites = {
                { id = "ALG_KRAS_1", unitName = "Krasukha-4 EW #1 (Oran)",    sector = "WEST",   triggerRangeNM = 140, minAltFt = 100, maxAltFt = 100000, burstWindowSec = 420, cooldownSec = 360, ignoreWeapons = true },
                { id = "ALG_KRAS_2", unitName = "Krasukha-4 EW #2 (Tlemcen)", sector = "WEST",   triggerRangeNM = 130, minAltFt = 100, maxAltFt = 100000, burstWindowSec = 420, cooldownSec = 360, ignoreWeapons = true },
                { id = "ALG_KRAS_3", unitName = "Krasukha-4 EW #3 (Algiers)", sector = "CENTER", triggerRangeNM = 140, minAltFt = 100, maxAltFt = 100000, burstWindowSec = 420, cooldownSec = 360, ignoreWeapons = true },
            },

            -- Rotating strategic HF/comms jammer duty groups
            JammerRotations = {
                {
                    id               = "STRATEGIC_HF",
                    activeCount      = 1,
                    rotateMinMinutes = 15,
                    rotateMaxMinutes = 25,
                    jammers          = {
                        { unitName = "Murmansk-BN EW #1 (Sidi Bel Abbès)" },
                        { unitName = "Murmansk-BN EW #2 (Béchar)" },
                    },
                },
            },

            -- Baseline always-active radars (coastal surveillance, terminal ABM/SHORAD, frontier SAMs)
            AlwaysActiveRadars = {
                -- Coastal surveillance
                { unitName = "Mys-M1E Coastal Radar #1 (Oran)",          replacementPool = "EW_RADAR" },
                { unitName = "Mys-M1E Coastal Radar #2 (Beni Saf)",      replacementPool = "EW_RADAR" },
                -- Terminal ABM (S-350 Vityaz)
                { unitName = "S-350 Vityaz Bn #1 (Mers El Kébir)",       replacementPool = "SAM_LONG" },
                { unitName = "S-350 Vityaz Bn #2 (Bousfer / Oran)",      replacementPool = "SAM_LONG" },
                { unitName = "S-350 Vityaz Bn #3 (Algiers Naval Base)",  replacementPool = "SAM_LONG" },
                -- Frontier & interior/airbase long/medium baseline SAMs
                { unitName = "S-400 Bn #1 (Oran / Mers El Kébir West)",  replacementPool = "SAM_LONG" },
                { unitName = "S-400 Bn #2 (Tlemcen / Western Belt)",     replacementPool = "SAM_LONG" },
                { unitName = "S-400 Bn #5 (Algiers West / Boufarik)",    replacementPool = "SAM_LONG" },
                { unitName = "S-400 Bn #7 (Tindouf)",                    replacementPool = "SAM_LONG" },
                { unitName = "S-400 Bn #8 (Béchar)",                     replacementPool = "SAM_LONG" },
                { unitName = "S-300PMU-2 Bn #1 (Oran / Tafraoui)",       replacementPool = "SAM_LONG" },
                { unitName = "S-300PMU-2 Bn #3 (Ghazaouet / Maghnia)",   replacementPool = "SAM_LONG" },
                { unitName = "S-300PMU-2 Bn #4 (Oum El Bouaghi AB)",     replacementPool = "SAM_LONG" },
                { unitName = "S-300PMU-2 Bn #5 (Ain Oussera AB)",        replacementPool = "SAM_LONG" },
                { unitName = "S-300PMU-2 Bn #6 (Laghouat AB)",           replacementPool = "SAM_LONG" },
                { unitName = "HQ-9B Bn #2 (Béchar West)",                replacementPool = "SAM_LONG" },
                { unitName = "HQ-9B Bn #3 (Tindouf North)",              replacementPool = "SAM_LONG" },
                { unitName = "HQ-9B Bn #4 (Ouargla AB)",                 replacementPool = "SAM_LONG" },
                { unitName = "Buk-M3 Plt #3 (Maghnia)",                  replacementPool = "SAM_MED" },
                -- Point-defense SHORAD shield (including 2x Maghnia Pantsir-SM & C2/Depot inner-ring SHORAD)
                { unitName = "Pantsir-SM Plt #1 (Mers El Kébir)",        replacementPool = "SAM_SHORT" },
                { unitName = "Pantsir-SM Plt #2 (Bousfer AB)",           replacementPool = "SAM_SHORT" },
                { unitName = "Pantsir-SM Plt #3 (Oran East / Arzew)",    replacementPool = "SAM_SHORT" },
                { unitName = "Pantsir-SM Plt #4 (Tlemcen)",              replacementPool = "SAM_SHORT" },
                { unitName = "Pantsir-SM Plt #5 (Beni Saf)",             replacementPool = "SAM_SHORT" },
                { unitName = "Pantsir-SM Plt #6 (Ghazaouet)",            replacementPool = "SAM_SHORT" },
                { unitName = "Pantsir-SM Plt #7 (Algiers West)",         replacementPool = "SAM_SHORT" },
                { unitName = "Pantsir-SM Plt #8 (Algiers East)",         replacementPool = "SAM_SHORT" },
                { unitName = "Pantsir-SM Plt #1 (Maghnia)",              replacementPool = "SAM_SHORT" },
                { unitName = "Pantsir-SM Plt #2 (Maghnia)",              replacementPool = "SAM_SHORT" },
                { unitName = "Pantsir-S1E Plt #1 (Ain Oussera AB)",      replacementPool = "SAM_SHORT" },
                { unitName = "Pantsir-S1E Plt #2 (Oum El Bouaghi AB)",   replacementPool = "SAM_SHORT" },
                { unitName = "Pantsir-S1E Plt #3 (Tindouf AB)",          replacementPool = "SAM_SHORT" },
                { unitName = "Pantsir-S1E Plt #4 (Béchar AB)",           replacementPool = "SAM_SHORT" },
                { unitName = "Tor-M2KM Plt #2 (Laghouat AB)",            replacementPool = "SAM_SHORT" },
                { unitName = "Tor-M2KM Plt #3 (Mecheria AB)",            replacementPool = "SAM_SHORT" },
                -- Dedicated C2 Bunker & Logistics Depot Point-Defense SHORAD
                { unitName = "Pantsir-SM Plt #9 (Oran DAT C2)",          replacementPool = "SAM_SHORT" },
                { unitName = "Tor-M2KM Plt #5 (Tlemcen DAT C2)",         replacementPool = "SAM_SHORT" },
                { unitName = "Pantsir-SM Plt #10 (Réghaïa DAT HQ)",      replacementPool = "SAM_SHORT" },
                { unitName = "Pantsir-S1E Plt #5 (Béchar DAT C2)",       replacementPool = "SAM_SHORT" },
                { unitName = "Tor-M2KM Plt #6 (Sidi Bel Abbès Depot)",   replacementPool = "SAM_SHORT" },
                { unitName = "Pantsir-SM Plt #11 (Mascara Depot)",       replacementPool = "SAM_SHORT" },
                { unitName = "Pantsir-SM Plt #12 (Blida Logistics Hub)", replacementPool = "SAM_SHORT" },
                { unitName = "Tor-M2KM Plt #7 (Ain Oussera Depot)",      replacementPool = "SAM_SHORT" },
            },

            HiddenSites = {},

            -- Sovereign land territory boundary (17-vertex clockwise polygon) for DynamicHiddenPools
            TerritoryPolygon = {
                { 35.12, -2.18 }, { 34.80, -1.78 }, { 34.20, -1.65 }, { 32.90, -1.35 },
                { 32.25, -1.15 }, { 32.05, -1.20 }, { 31.50, -2.60 }, { 29.80, -5.20 },
                { 28.00, -8.65 }, { 27.20, -8.65 }, { 27.20,  8.50 }, { 36.95,  8.60 },
                { 37.05,  5.00 }, { 36.85,  2.80 }, { 36.15,  0.10 }, { 35.80, -0.85 },
                { 35.30, -1.55 },
            },

            -- Dynamic Forward-Projection Pop-Up Ambush Pools (spawned on-demand inside TerritoryPolygon ahead of Spanish flights)
            DynamicHiddenPools = {
                {
                    id                = "MANPADS",
                    namePrefix        = "DAT Concealed SAEK MANPADS",
                    dbid              = 4670, -- SAM Sec (CH-SA-8 [SAEK] MANPADS x 3)
                    count             = 12,
                    triggerSides      = { "Spain" },
                    minAltFt          = 50,
                    maxAltFt          = 12000,
                    projectMinNM      = 1.0,
                    projectMaxNM      = 2.6,
                    minInlandNM       = 0,
                    allowOffshoreSearch = false,
                    minSpacingNM      = 6.0,
                    spawnCooldownSec  = 90,
                    ambushRangeNM     = 3,
                    localWakeRangeNM  = 3,
                    engageWindowSec   = 120,
                    ambushCooldownSec = 180,
                    ignoreWeapons     = true,
                },
                {
                    id                = "PANTSIR",
                    namePrefix        = "DAT Concealed Pantsir-SM",
                    dbid              = 4130, -- SAM Plt (SA-22 Greyhound [Pantsir-SM])
                    count             = 6,
                    triggerSides      = { "Spain" },
                    minAltFt          = 50,
                    maxAltFt          = 55000,
                    projectMinNM      = 5.0,
                    projectMaxNM      = 13.0,
                    minInlandNM       = 3.0,
                    allowOffshoreSearch = true,
                    minSpacingNM      = 14.0,
                    spawnCooldownSec  = 180,
                    ambushRangeNM     = 16,
                    localWakeRangeNM  = 12,
                    engageWindowSec   = 90,
                    ambushCooldownSec = 240,
                    ignoreWeapons     = false,
                },
                {
                    id                = "BUK",
                    namePrefix        = "DAT Concealed Buk-M3",
                    dbid              = 2276, -- SAM Plt (SA-27 Grizzly [9K317M Buk-M3])
                    count             = 3,
                    triggerSides      = { "Spain" },
                    minAltFt          = 100,
                    maxAltFt          = 65000,
                    projectMinNM      = 12.0,
                    projectMaxNM      = 22.0,
                    minInlandNM       = 8.0,
                    allowOffshoreSearch = true,
                    minSpacingNM      = 24.0,
                    spawnCooldownSec  = 300,
                    ambushRangeNM     = 28,
                    localWakeRangeNM  = 16,
                    engageWindowSec   = 105,
                    ambushCooldownSec = 300,
                    ignoreWeapons     = true,
                },
                {
                    id                = "LR_SAM",
                    namePrefix        = "DAT Concealed S-300PMU-2",
                    dbid              = 2027, -- SAM Bn (SA-20b Gargoyle [S-300PMU-2 Favorit])
                    count             = 1,
                    triggerSides      = { "Spain" },
                    minAltFt          = 300,
                    maxAltFt          = 85000,
                    projectMinNM      = 22.0,
                    projectMaxNM      = 40.0,
                    minInlandNM       = 16.0,
                    allowOffshoreSearch = true,
                    minSpacingNM      = 30.0,
                    spawnCooldownSec  = 600,
                    ambushRangeNM     = 70,
                    localWakeRangeNM  = 35,
                    engageWindowSec   = 120,
                    ambushCooldownSec = 300,
                    ignoreWeapons     = true,
                },
            },
        },

        ["Morocco"] = {
            Enabled         = true,
            CommandCenters  = {
                { id = "MOR_C2_NAT_1", name = "RMAF National Air Defense C2 Bunker #1 (Rabat / Salé)", sector = "NATIONAL" },
                { id = "MOR_C2_NAT_2", name = "RMAF Eastern Sector AD C2 Bunker #2 (Taza / Guercif)", sector = "NATIONAL" },
                { id = "MOR_C2_NAT_3", name = "RMAF Central Sector AD C2 Bunker #3 (Meknes / Fez)",   sector = "NATIONAL" },
            },
            LogisticsHubs   = {
                { id = "MOR_LOG_1", name = "RMAF Central SAM Ordnance Depot #1 (Khemisset)" },
                { id = "MOR_LOG_2", name = "RMAF Southern Air Defense Logistics Depot #2 (Ben Guerir)" },
            },
            ReservePools    = {
                EW_RADAR  = 1,
                SAM_LONG  = 1,
                SAM_MED   = 2,
                SAM_SHORT = 3,
            },
            Sectors         = {
                {
                    id               = "NATIONAL",
                    activeEWCount    = 2,
                    rotateMinMinutes = 15,
                    rotateMaxMinutes = 25,
                    ewRadars         = {
                        { unitName = "GM 403 Radar #1 (Northern / Tetouan)",   replacementPool = "EW_RADAR" },
                        { unitName = "GM 403 Radar #2 (Eastern / Taourirt)",   replacementPool = "EW_RADAR" },
                        { unitName = "GM 403 Radar #3 (Central / Ben Guerir)", replacementPool = "EW_RADAR" },
                    },
                },
            },
            AmbushSites     = {
                { id = "MOR_MICA_1", unitName = "VL MICA Plt #1 (Ksar Sghir Naval Base)", sector = "NATIONAL", ambushRangeNM = 14, localWakeRangeNM = 10, minAltFt = 50,  maxAltFt = 45000, engageWindowSec = 90, cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_MED" },
                { id = "MOR_MICA_2", unitName = "VL MICA Plt #2 (Ben Guerir AB)",         sector = "NATIONAL", ambushRangeNM = 14, localWakeRangeNM = 10, minAltFt = 50,  maxAltFt = 45000, engageWindowSec = 90, cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_MED" },
                { id = "MOR_MICA_3", unitName = "VL MICA Plt #3 (Sidi Slimane AB)",       sector = "NATIONAL", ambushRangeNM = 14, localWakeRangeNM = 10, minAltFt = 50,  maxAltFt = 45000, engageWindowSec = 90, cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_MED" },
                { id = "MOR_MICA_4", unitName = "VL MICA Plt #4 (Meknes AB)",             sector = "NATIONAL", ambushRangeNM = 14, localWakeRangeNM = 10, minAltFt = 50,  maxAltFt = 45000, engageWindowSec = 90, cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_MED" },
                { id = "MOR_SKYD_2", unitName = "Sky Dragon 50 Bty #2 (Casablanca)",      sector = "NATIONAL", ambushRangeNM = 26, localWakeRangeNM = 16, minAltFt = 100, maxAltFt = 65000, engageWindowSec = 90, cooldownSec = 300, ignoreWeapons = true,  replacementPool = "SAM_MED" },
                -- Dedicated C2 Bunker & Logistics Depot Medium-Range Defenders
                { id = "MOR_MICA_5", unitName = "VL MICA Plt #5 (Rabat AD C2)",           sector = "NATIONAL", ambushRangeNM = 16, localWakeRangeNM = 10, minAltFt = 50,  maxAltFt = 45000, engageWindowSec = 90, cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_MED" },
                { id = "MOR_SKYD_3", unitName = "Sky Dragon 50 Bty #3 (Guercif AD C2)",   sector = "NATIONAL", ambushRangeNM = 26, localWakeRangeNM = 16, minAltFt = 100, maxAltFt = 65000, engageWindowSec = 90, cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_MED" },
                { id = "MOR_MICA_6", unitName = "VL MICA Plt #6 (Meknes-Fez AD C2)",      sector = "NATIONAL", ambushRangeNM = 16, localWakeRangeNM = 10, minAltFt = 50,  maxAltFt = 45000, engageWindowSec = 90, cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_MED" },
                { id = "MOR_SKYD_4", unitName = "Sky Dragon 50 Bty #4 (Khemisset Depot)", sector = "NATIONAL", ambushRangeNM = 26, localWakeRangeNM = 16, minAltFt = 100, maxAltFt = 65000, engageWindowSec = 90, cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_MED" },
                { id = "MOR_MICA_7", unitName = "VL MICA Plt #7 (Ben Guerir AD Depot)",   sector = "NATIONAL", ambushRangeNM = 16, localWakeRangeNM = 10, minAltFt = 50,  maxAltFt = 45000, engageWindowSec = 90, cooldownSec = 240, ignoreWeapons = false, replacementPool = "SAM_MED" },
            },
            AlwaysActiveRadars = {
                { unitName = "FD-2000B Bn #1 (Kenitra / Rabat North)",  replacementPool = "SAM_LONG" },
                { unitName = "FD-2000B Bn #2 (Sidi Slimane AB)",        replacementPool = "SAM_LONG" },
                { unitName = "FD-2000B Bn #3 (Meknes AB)",              replacementPool = "SAM_LONG" },
                { unitName = "FD-2000B Bn #4 (Nador / Taza Corridor)",  replacementPool = "SAM_LONG" },
                { unitName = "Barak MX Bty #1 (Rabat)",                 replacementPool = "SAM_MED" },
                { unitName = "Barak MX Bty #2 (Ben Guerir AB)",         replacementPool = "SAM_MED" },
                { unitName = "Barak MX Bty #3 (Ksar Sghir / Strait)",   replacementPool = "SAM_MED" },
                { unitName = "Sky Dragon 50 Bty #1 (Oujda)",            replacementPool = "SAM_MED" },
                { unitName = "Dog Ear Radar #1 (Oujda)",                replacementPool = "EW_RADAR" },
                { unitName = "Dog Ear Radar #2 (Nador)",                replacementPool = "EW_RADAR" },
                { unitName = "Tunguska-M1 Plt #1 (Oujda North)",        replacementPool = "SAM_SHORT" },
                { unitName = "Tunguska-M1 Plt #2 (Oujda South)",        replacementPool = "SAM_SHORT" },
                { unitName = "Tunguska-M1 Plt #3 (Nador)",              replacementPool = "SAM_SHORT" },
                { unitName = "Tunguska-M1 Plt #4 (Meknes AB)",          replacementPool = "SAM_SHORT" },
                { unitName = "Tunguska-M1 Plt #5 (Sidi Slimane AB)",    replacementPool = "SAM_SHORT" },
                { unitName = "Tunguska-M1 Plt #6 (Ben Guerir AB)",      replacementPool = "SAM_SHORT" },
                { unitName = "Chaparral Plt #1 (Ksar Sghir)",           replacementPool = "SAM_SHORT" },
                { unitName = "Chaparral Plt #2 (Kenitra AB)",           replacementPool = "SAM_SHORT" },
                { unitName = "Chaparral Plt #3 (Casablanca)",           replacementPool = "SAM_SHORT" },
                { unitName = "Chaparral Plt #4 (Oujda)",                replacementPool = "SAM_SHORT" },
                { unitName = "Chaparral Plt #5 (Laayoune AB)",          replacementPool = "SAM_SHORT" },
                { unitName = "Chaparral Plt #6 (Ben Guerir AB)",        replacementPool = "SAM_SHORT" },
                -- Dedicated C2 Bunker & Logistics Depot Point-Defense SHORAD
                { unitName = "Tunguska-M1 Plt #7 (Rabat AD C2)",        replacementPool = "SAM_SHORT" },
                { unitName = "Tunguska-M1 Plt #8 (Guercif AD C2)",      replacementPool = "SAM_SHORT" },
                { unitName = "Chaparral Plt #7 (Meknes-Fez AD C2)",     replacementPool = "SAM_SHORT" },
                { unitName = "Tunguska-M1 Plt #9 (Khemisset Depot)",    replacementPool = "SAM_SHORT" },
                { unitName = "Chaparral Plt #8 (Ben Guerir AD Depot)",  replacementPool = "SAM_SHORT" },
            },
            JammerSites        = {},
            JammerRotations    = {},
            HiddenSites        = {},
            DynamicHiddenPools = {},
        },
    },
}

-- ==============================================================================
-- 2. PURE LUA 5.4 / CMO SANDBOX HELPERS
-- ==============================================================================
local M_TO_FT = 3.28084

local function SafeField(obj, fieldName, fallback)
    if obj == nil then return fallback end
    local ok, val = pcall(function() return obj[fieldName] end)
    if ok and val ~= nil and val ~= "" then
        return val
    end
    return fallback
end

local atan2 = SafeField(math, "atan2", nil) or math.atan

local function Now()
    local ok, t = pcall(ScenEdit_CurrentTime)
    if ok and type(t) == "number" then return t end
    return 0
end

local function IsDevMode()
    local ok, val = pcall(ScenEdit_GetKeyValue, MAD_CONFIG.DevModeKey)
    if not ok or val == nil then return false end
    local s = tostring(val):lower()
    return (s == "true" or s == "1" or s == "yes")
end

local function Log(msg, isImportant)
    if isImportant or MAD_CONFIG.VerboseLog or IsDevMode() then
        print("[MAD " .. MAD.VERSION .. "] " .. tostring(msg))
    end
end

local function RandRange(minVal, maxVal)
    if maxVal <= minVal then return minVal end
    return minVal + math.random() * (maxVal - minVal)
end

local function RandInt(minVal, maxVal)
    if maxVal <= minVal then return minVal end
    return math.random(minVal, maxVal)
end

local function DistNM(lat1, lon1, lat2, lon2)
    if not (lat1 and lon1 and lat2 and lon2) then return 999999 end
    local rLat1, rLon1 = math.rad(lat1), math.rad(lon1)
    local rLat2, rLon2 = math.rad(lat2), math.rad(lon2)
    local dLat = rLat2 - rLat1
    local dLon = rLon2 - rLon1
    local a = math.sin(dLat / 2) ^ 2 + math.cos(rLat1) * math.cos(rLat2) * (math.sin(dLon / 2) ^ 2)
    if a > 1 then a = 1 elseif a < 0 then a = 0 end
    local c = 2 * atan2(math.sqrt(a), math.sqrt(1 - a))
    return 3440.065 * c
end

local function DestinationPoint(latDeg, lonDeg, bearingDeg, distNM)
    local R = 3440.065
    local brg = math.rad(bearingDeg)
    local lat1 = math.rad(latDeg)
    local lon1 = math.rad(lonDeg)
    local angDist = distNM / R
    local lat2 = math.asin(math.sin(lat1) * math.cos(angDist) + math.cos(lat1) * math.sin(angDist) * math.cos(brg))
    local lon2 = lon1 + atan2(
        math.sin(brg) * math.sin(angDist) * math.cos(lat1),
        math.cos(angDist) - math.sin(lat1) * math.sin(lat2)
    )
    local degLat = math.deg(lat2)
    local degLon = math.deg(lon2)
    if degLon > 180 then degLon = degLon - 360 end
    if degLon < -180 then degLon = degLon + 360 end
    return degLat, degLon
end

local function FindDryLandOffset(origLat, origLon, minNM, maxNM)
    if not (origLat and origLon) then return origLat, origLon end
    for _ = 1, 16 do
        local brg = RandRange(0, 360)
        local dist = RandRange(minNM, maxNM)
        local lat, lon = DestinationPoint(origLat, origLon, brg, dist)
        local ok, elev = pcall(World_GetElevation, { latitude = lat, longitude = lon })
        if ok and type(elev) == "number" and elev > 0 then
            return lat, lon
        end
    end
    return origLat, origLon
end

local function PointInPolygon(lat, lon, poly)
    if type(poly) ~= "table" or #poly < 3 then return true end
    local inside = false
    local j = #poly
    for i = 1, #poly do
        local yi, xi = poly[i][1], poly[i][2]
        local yj, xj = poly[j][1], poly[j][2]
        local intersect = ((yi > lat) ~= (yj > lat))
            and (lon < ((xj - xi) * (lat - yi)) / ((yj - yi) ~= 0 and (yj - yi) or 1e-12) + xi)
        if intersect then
            inside = not inside
        end
        j = i
    end
    return inside
end

local function ComputePolygonBBox(poly, padNM)
    if type(poly) ~= "table" or #poly == 0 then
        return -90, 90, -180, 180
    end
    local minLat, maxLat, minLon, maxLon = 90, -90, 180, -180
    for _, v in ipairs(poly) do
        local lat, lon = v[1], v[2]
        if lat < minLat then minLat = lat end
        if lat > maxLat then maxLat = lat end
        if lon < minLon then minLon = lon end
        if lon > maxLon then maxLon = lon end
    end
    local padLat = (padNM or 0) / 60.0 + 0.1
    local padLon = padLat * 1.65
    return minLat - padLat, maxLat + padLat, minLon - padLon, maxLon + padLon
end

local function IsValidTerritoryPoint(lat, lon, poly, minInlandNM)
    if type(poly) == "table" and #poly >= 3 and not PointInPolygon(lat, lon, poly) then
        return false
    end
    local ok, elev = pcall(World_GetElevation, { latitude = lat, longitude = lon })
    if not (ok and type(elev) == "number" and elev > 0) then
        return false
    end
    local inland = tonumber(minInlandNM) or 0
    if inland > 0 then
        for _, brg in ipairs({ 0, 315, 270, 45 }) do
            local iLat, iLon = DestinationPoint(lat, lon, brg, inland)
            if type(poly) == "table" and #poly >= 3 and not PointInPolygon(iLat, iLon, poly) then
                return false
            end
            local okI, elevI = pcall(World_GetElevation, { latitude = iLat, longitude = iLon })
            if not (okI and type(elevI) == "number" and elevI > 0) then
                return false
            end
        end
    end
    return true
end

local function GetDamagePercent(u)
    local dmg = SafeField(u, "damage", nil)
    if type(dmg) ~= "table" then return 0 end
    local pctNow = tonumber(SafeField(dmg, "dp_percent_now", nil))
    if pctNow then return pctNow end
    local startdp = tonumber(SafeField(dmg, "startdp", nil) or SafeField(dmg, "startDp", 0)) or 0
    local dp = tonumber(SafeField(dmg, "dp", 0)) or 0
    if startdp <= 0 then return 0 end
    return (dp / startdp) * 100
end

local function IsNodeOperational(guid, maxDmgPct)
    if not guid or guid == "" then return false end
    local ok, u = pcall(ScenEdit_GetUnit, { guid = guid })
    if not ok or u == nil then return false end
    return GetDamagePercent(u) < (maxDmgPct or MAD_CONFIG.MaxNodeDamagePct)
end

local function HasOperationalRadar(u)
    if u == nil then return false end
    local sensors = SafeField(u, "sensors", nil)
    if type(sensors) ~= "table" or #sensors == 0 then
        return true -- Fail safe if wrapper hides sensors
    end
    local sawAnyRadar = false
    for _, s in ipairs(sensors) do
        local sType = tonumber(SafeField(s, "sensor_type", 0)) or 0
        local sName = tostring(SafeField(s, "sensor_name", "")):lower()
        local isRadar = (sType == 2001) or (string.find(sName, "radar", 1, true) ~= nil)
        if isRadar then
            sawAnyRadar = true
            local status = tostring(SafeField(s, "sensor_status", "Operational"))
            if status ~= "Destroyed" then
                return true
            end
        end
    end
    return not sawAnyRadar
end

local function GetSideUnitsBy(sideObj, domain)
    if not sideObj then return {} end
    if sideObj.unitsBy then
        local ok, res = pcall(function() return sideObj:unitsBy(domain, nil, nil) end)
        if ok and type(res) == "table" then return res end
        local ok2, res2 = pcall(function() return sideObj:unitsBy(domain) end)
        if ok2 and type(res2) == "table" then return res2 end
    end
    return {}
end

local function SafeGetUnitByGuidOrName(sideName, guid, unitName)
    if guid and guid ~= "" then
        local ok, u = pcall(ScenEdit_GetUnit, { guid = guid })
        if ok and u ~= nil then return u end
    end
    if unitName and unitName ~= "" then
        local ok, u = pcall(ScenEdit_GetUnit, { side = sideName, unitname = unitName })
        if ok and u ~= nil then return u end
    end
    return nil
end

-- ==============================================================================
-- 3. KVS STATE PERSISTENCE (Save/Load Resilient, Pure Lua Serializer)
-- ==============================================================================
local function SerializeValue(val, depth)
    if depth > 12 then return "nil" end
    local t = type(val)
    if t == "nil" then
        return "nil"
    elseif t == "boolean" or t == "number" then
        return tostring(val)
    elseif t == "string" then
        return string.format("%q", val)
    elseif t == "table" then
        local parts = {}
        local isArray = true
        local maxIdx = 0
        for k, _ in pairs(val) do
            if type(k) ~= "number" or k < 1 or math.floor(k) ~= k then
                isArray = false
                break
            end
            if k > maxIdx then maxIdx = k end
        end
        if isArray and maxIdx == #val then
            for i = 1, #val do
                table.insert(parts, SerializeValue(val[i], depth + 1))
            end
        else
            for k, v in pairs(val) do
                local keyStr
                if type(k) == "number" then
                    keyStr = "[" .. tostring(k) .. "]"
                else
                    keyStr = "[" .. string.format("%q", tostring(k)) .. "]"
                end
                local valStr = SerializeValue(v, depth + 1)
                if valStr ~= "nil" then
                    table.insert(parts, keyStr .. "=" .. valStr)
                end
            end
        end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    return "nil"
end

local function DeserializeValue(str)
    local pos = 1
    local len = #str

    local function skipWs()
        while pos <= len do
            local c = str:sub(pos, pos)
            if c == " " or c == "\t" or c == "\r" or c == "\n" then
                pos = pos + 1
            else
                break
            end
        end
    end

    local parseValue

    local function parseString()
        pos = pos + 1 -- skip opening quote
        local buf = {}
        while pos <= len do
            local c = str:sub(pos, pos)
            if c == '"' then
                pos = pos + 1
                return table.concat(buf)
            elseif c == "\\" then
                pos = pos + 1
                local esc = str:sub(pos, pos)
                if esc == "n" or esc == "\n" then table.insert(buf, "\n"); pos = pos + 1
                elseif esc == "r" then table.insert(buf, "\r"); pos = pos + 1
                elseif esc == "t" then table.insert(buf, "\t"); pos = pos + 1
                elseif esc == "\\" or esc == '"' or esc == "'" then table.insert(buf, esc); pos = pos + 1
                elseif esc:match("%d") then
                    local digits = str:match("^(%d%d?%d?)", pos)
                    table.insert(buf, string.char(tonumber(digits) or 32))
                    pos = pos + #digits
                else
                    table.insert(buf, esc); pos = pos + 1
                end
            else
                table.insert(buf, c)
                pos = pos + 1
            end
        end
        return table.concat(buf)
    end

    local function parseTable()
        pos = pos + 1 -- skip '{'
        local tbl = {}
        local arrIdx = 1
        while pos <= len do
            skipWs()
            local c = str:sub(pos, pos)
            if c == "}" then
                pos = pos + 1
                return tbl
            elseif c == "[" then
                pos = pos + 1
                skipWs()
                local k = parseValue()
                skipWs()
                if str:sub(pos, pos) == "]" then pos = pos + 1 end
                skipWs()
                if str:sub(pos, pos) == "=" then pos = pos + 1 end
                local v = parseValue()
                if k ~= nil then tbl[k] = v end
            else
                tbl[arrIdx] = parseValue()
                arrIdx = arrIdx + 1
            end
            skipWs()
            local sep = str:sub(pos, pos)
            if sep == "," or sep == ";" then pos = pos + 1 end
        end
        return tbl
    end

    parseValue = function()
        skipWs()
        if pos > len then return nil end
        local c = str:sub(pos, pos)
        if c == "{" then
            return parseTable()
        elseif c == '"' then
            return parseString()
        elseif str:sub(pos, pos + 3) == "true" then
            pos = pos + 4
            return true
        elseif str:sub(pos, pos + 4) == "false" then
            pos = pos + 5
            return false
        elseif str:sub(pos, pos + 2) == "nil" then
            pos = pos + 3
            return nil
        else
            local numStr = str:match("^%-?%d+%.?%d*[eE][%+%-]?%d+", pos) or str:match("^%-?%d+%.?%d*", pos)
            if numStr and numStr ~= "" then
                pos = pos + #numStr
                return tonumber(numStr)
            end
        end
        return nil
    end

    return parseValue()
end

local function StateKey(sideName)
    return "MAD_STATE_" .. tostring(sideName)
end

local function LoadSideState(sideName)
    local ok, raw = pcall(ScenEdit_GetKeyValue, StateKey(sideName))
    if not ok or type(raw) ~= "string" or raw == "" then return nil end
    local okParse, tbl = pcall(DeserializeValue, raw)
    if okParse and type(tbl) == "table" then
        return tbl
    end
    Log("Failed to parse KVS for " .. sideName, true)
    return nil
end

local function SaveSideState(sideName, state)
    local payload = SerializeValue(state, 0)
    pcall(ScenEdit_SetKeyValue, StateKey(sideName), payload)
end

-- ==============================================================================
-- 4. EMCON & DOCTRINE CONTROL (Dirty-Flagged)
-- ==============================================================================
local function ApplyRadarEMCON(guid, activeBool, rec)
    if not guid or guid == "" then return false end
    local target = activeBool and "ACTIVE" or "PASSIVE"
    if rec and rec.lastEmcon == target then
        return false
    end
    local modeStr = activeBool and "Radar=Active" or "Radar=Passive"
    local ok = pcall(ScenEdit_SetEMCON, "Unit", guid, modeStr)
    if ok and rec then
        rec.lastEmcon = target
    end
    return ok
end

local function ApplyOecmEMCON(guid, activeBool, rec)
    if not guid or guid == "" then return false end
    local target = activeBool and "ACTIVE" or "PASSIVE"
    if rec and rec.lastOecm == target then
        return false
    end
    local modeStr = activeBool and "OECM=Active" or "OECM=Passive"
    local ok = pcall(ScenEdit_SetEMCON, "Unit", guid, modeStr)
    if ok and rec then
        rec.lastOecm = target
    end
    return ok
end

local function ApplyAmbushMode(sideName, guid, isHot, rec)
    if not guid or guid == "" then return false end
    local target = isHot and "HOT" or "PASSIVE"
    if rec and rec.lastEmcon == target then
        return false
    end
    local emconStr = isHot and "Radar=Active" or "Radar=Passive"
    local okEmcon = pcall(ScenEdit_SetEMCON, "Unit", guid, emconStr)
    local wcsAir = isHot and 0 or 2 -- 0=Free, 2=Hold
    local ignoreEmcon = isHot and true or false
    local okDoc = pcall(ScenEdit_SetDoctrine, { side = sideName, guid = guid }, {
        weapon_control_status_air     = wcsAir,
        ignore_emcon_while_under_attack = ignoreEmcon,
    })
    if okEmcon and okDoc and rec then
        rec.lastEmcon = target
    end
    return okEmcon and okDoc
end

-- ==============================================================================
-- 5. RUNTIME STATE BUILDER & HYDRATION (MAD.Init)
-- ==============================================================================
MAD._runtime = MAD._runtime or {
    states       = {},
    hostileCache = {},
    dirty        = {},
}

local function BuildFreshSideState(sideName, sideCfg, now)
    local state = {
        version             = MAD.VERSION,
        lastRotationCheck   = now,
        lastSustainmentCheck = now,
        nationalC2Alive     = true,
        sectorC2Alive       = {},
        aliveLogHubs        = 0,
        wasLogCollapsed     = false,
        reserves            = {},
        c2Nodes             = {},
        logHubs             = {},
        sectors             = {},
        ambush              = {},
        alwaysActive        = {},
        jammers             = {},
        jammerGroups              = {},
        hidden                    = {},
        dynamicHidden             = {},
        dynamicHiddenNextSpawnAt  = 0,
    }

    -- Copy finite reserve pools
    for k, v in pairs(sideCfg.ReservePools or {}) do
        state.reserves[k] = tonumber(v) or 0
    end

    -- Resolve Command Centers
    for idx, nodeCfg in ipairs(sideCfg.CommandCenters or {}) do
        local u = SafeGetUnitByGuidOrName(sideName, nodeCfg.guid, nodeCfg.name)
        table.insert(state.c2Nodes, {
            id     = nodeCfg.id or ("C2_" .. idx),
            name   = nodeCfg.name,
            sector = nodeCfg.sector,
            guid   = u and u.guid or (nodeCfg.guid or ""),
        })
    end

    -- Resolve Logistics Hubs
    for idx, hubCfg in ipairs(sideCfg.LogisticsHubs or {}) do
        local u = SafeGetUnitByGuidOrName(sideName, hubCfg.guid, hubCfg.name)
        table.insert(state.logHubs, {
            id   = hubCfg.id or ("HUB_" .. idx),
            name = hubCfg.name,
            guid = u and u.guid or (hubCfg.guid or ""),
        })
    end

    -- Resolve Sectors & EW Radars (auto-cache dbid & original lat/lon)
    for sIdx, secCfg in ipairs(sideCfg.Sectors or {}) do
        local secId = secCfg.id or ("SECTOR_" .. sIdx)
        local secState = {
            id               = secId,
            activeEWCount    = secCfg.activeEWCount or 1,
            rotateMinMinutes = secCfg.rotateMinMinutes or 12,
            rotateMaxMinutes = secCfg.rotateMaxMinutes or 25,
            nextRotateAt     = now + RandRange(secCfg.rotateMinMinutes or 12, secCfg.rotateMaxMinutes or 25) * 60,
            ewRadars         = {},
        }
        for rIdx, rCfg in ipairs(secCfg.ewRadars or {}) do
            local rObj = (type(rCfg) == "table") and rCfg or { unitName = tostring(rCfg) }
            local u = SafeGetUnitByGuidOrName(sideName, rObj.guid, rObj.unitName)
            table.insert(secState.ewRadars, {
                id              = rObj.id or (secId .. "_EW_" .. rIdx),
                origName        = rObj.unitName or (u and u.name or ""),
                guid            = u and u.guid or (rObj.guid or ""),
                dbid            = u and SafeField(u, "dbid", rObj.dbid or 0) or (rObj.dbid or 0),
                origLat         = u and SafeField(u, "latitude", nil) or nil,
                origLon         = u and SafeField(u, "longitude", nil) or nil,
                gen             = 0,
                active          = false,
                autoNextToggleAt = 0,
                lastEmcon       = nil,
                replacementPool = rObj.replacementPool,
                replaceDueAt    = nil,
                dead            = (u == nil),
            })
        end
        state.sectors[secId] = secState
        state.sectorC2Alive[secId] = true
    end

    -- Resolve Map-Placed Ambush SAMs
    for aIdx, aCfg in ipairs(sideCfg.AmbushSites or {}) do
        local u = SafeGetUnitByGuidOrName(sideName, aCfg.guid, aCfg.unitName)
        local rec = {
            id               = aCfg.id or ("AMBUSH_" .. aIdx),
            origName         = aCfg.unitName or (u and u.name or ""),
            guid             = u and u.guid or (aCfg.guid or ""),
            dbid             = u and SafeField(u, "dbid", aCfg.dbid or 0) or (aCfg.dbid or 0),
            origLat          = u and SafeField(u, "latitude", nil) or nil,
            origLon          = u and SafeField(u, "longitude", nil) or nil,
            gen              = 0,
            sector           = aCfg.sector,
            ambushRangeNM    = aCfg.ambushRangeNM or 25,
            localWakeRangeNM = aCfg.localWakeRangeNM or 12,
            minAltFt         = aCfg.minAltFt or 0,
            maxAltFt         = aCfg.maxAltFt or 100000,
            engageWindowSec  = aCfg.engageWindowSec or MAD_CONFIG.DefaultEngageWindowSec,
            cooldownSec      = aCfg.cooldownSec or MAD_CONFIG.DefaultCooldownSec,
            ignoreWeapons    = (aCfg.ignoreWeapons ~= false),
            requireC2        = (aCfg.requireC2 == true),
            replacementPool  = aCfg.replacementPool,
            status           = "DORMANT",
            stateEnteredAt   = now,
            cooldownUntil    = 0,
            lastEmcon        = nil,
            replaceDueAt     = nil,
            resupplyDueAt    = nil,
            dead             = (u == nil),
        }
        if u ~= nil then
            ApplyAmbushMode(sideName, u.guid, false, rec)
        end
        table.insert(state.ambush, rec)
    end

    -- Copy Data-Only Clutter-Hidden Pop-Up SAMs
    for hIdx, hCfg in ipairs(sideCfg.HiddenSites or {}) do
        table.insert(state.hidden, {
            id              = hCfg.id or ("HIDDEN_" .. hIdx),
            name            = hCfg.name or ("Concealed SAM #" .. hIdx),
            dbid            = hCfg.dbid or 0,
            lat             = hCfg.lat,
            lon             = hCfg.lon,
            sector          = hCfg.sector,
            cueMode         = hCfg.cueMode or "LOCAL_PROXIMITY",
            triggerRangeNM  = hCfg.triggerRangeNM or 10,
            minAltFt        = hCfg.minAltFt or 0,
            maxAltFt        = hCfg.maxAltFt or 35000,
            engageWindowSec = hCfg.engageWindowSec or MAD_CONFIG.DefaultEngageWindowSec,
            cooldownSec     = hCfg.cooldownSec or MAD_CONFIG.DefaultCooldownSec,
            ignoreWeapons   = (hCfg.ignoreWeapons ~= false),
            replacementPool = hCfg.replacementPool,
            spawned         = false,
        })
    end

    -- Resolve Threat-Triggered Ground Radar Jammers (start OECM=Passive)
    for jIdx, jCfg in ipairs(sideCfg.JammerSites or {}) do
        local u = SafeGetUnitByGuidOrName(sideName, jCfg.guid, jCfg.unitName)
        local rec = {
            id             = jCfg.id or ("JAMMER_" .. jIdx),
            origName       = jCfg.unitName or (u and u.name or ""),
            guid           = u and u.guid or (jCfg.guid or ""),
            origLat        = u and SafeField(u, "latitude", nil) or nil,
            origLon        = u and SafeField(u, "longitude", nil) or nil,
            sector         = jCfg.sector,
            triggerRangeNM = jCfg.triggerRangeNM or 130,
            minAltFt       = jCfg.minAltFt or 100,
            maxAltFt       = jCfg.maxAltFt or 100000,
            burstWindowSec = jCfg.burstWindowSec or 420,
            cooldownSec    = jCfg.cooldownSec or 360,
            ignoreWeapons  = (jCfg.ignoreWeapons ~= false),
            status         = "DORMANT",
            stateEnteredAt = now,
            cooldownUntil  = 0,
            lastOecm       = nil,
            dead           = (u == nil),
        }
        if u ~= nil then
            ApplyOecmEMCON(u.guid, false, rec)
        end
        table.insert(state.jammers, rec)
    end

    -- Resolve Rotating Ground EW/Comms Jammer Duty Groups
    for gIdx, gCfg in ipairs(sideCfg.JammerRotations or {}) do
        local grpId = gCfg.id or ("JAMGRP_" .. gIdx)
        local grpState = {
            id               = grpId,
            activeCount      = gCfg.activeCount or 1,
            rotateMinMinutes = gCfg.rotateMinMinutes or 15,
            rotateMaxMinutes = gCfg.rotateMaxMinutes or 25,
            nextRotateAt     = now + RandRange(gCfg.rotateMinMinutes or 15, gCfg.rotateMaxMinutes or 25) * 60,
            jammers          = {},
        }
        for kIdx, kCfg in ipairs(gCfg.jammers or {}) do
            local kObj = (type(kCfg) == "table") and kCfg or { unitName = tostring(kCfg) }
            local u = SafeGetUnitByGuidOrName(sideName, kObj.guid, kObj.unitName)
            local jRec = {
                id       = kObj.id or (grpId .. "_J_" .. kIdx),
                origName = kObj.unitName or (u and u.name or ""),
                guid     = u and u.guid or (kObj.guid or ""),
                active   = false,
                lastOecm = nil,
                dead     = (u == nil),
            }
            if u ~= nil then
                ApplyOecmEMCON(u.guid, false, jRec)
            end
            table.insert(grpState.jammers, jRec)
        end
        table.insert(state.jammerGroups, grpState)
    end

    -- Resolve Baseline Always-Active Radars (force Radar=Active immediately + sustainment metadata)
    for rIdx, aCfg in ipairs(sideCfg.AlwaysActiveRadars or {}) do
        local aObj = (type(aCfg) == "table") and aCfg or { unitName = tostring(aCfg) }
        local u = SafeGetUnitByGuidOrName(sideName, aObj.guid, aObj.unitName)
        local rec = {
            id              = aObj.id or ("ALWAYS_" .. rIdx),
            origName        = aObj.unitName or (u and u.name or ""),
            guid            = u and u.guid or (aObj.guid or ""),
            dbid            = u and SafeField(u, "dbid", aObj.dbid or 0) or (aObj.dbid or 0),
            origLat         = u and SafeField(u, "latitude", nil) or nil,
            origLon         = u and SafeField(u, "longitude", nil) or nil,
            gen             = 0,
            replacementPool = aObj.replacementPool,
            replaceDueAt    = nil,
            resupplyDueAt   = nil,
            lastEmcon       = nil,
            dead            = (u == nil),
        }
        if u ~= nil then
            ApplyRadarEMCON(u.guid, true, rec)
        end
        table.insert(state.alwaysActive, rec)
    end

    -- Copy Dynamic Forward-Projection Pop-Up Ambush Pools
    for pIdx, pCfg in ipairs(sideCfg.DynamicHiddenPools or {}) do
        table.insert(state.dynamicHidden, {
            id            = pCfg.id or ("DYN_" .. tostring(pIdx)),
            total         = pCfg.count or 0,
            remaining     = pCfg.count or 0,
            spawnedCount  = 0,
            cooldownUntil = 0,
            spawnedCoords = {},
        })
    end

    return state
end

local function RefreshHostileSidesCache(sideName)
    local hostiles = {}
    local ok, allSides = pcall(VP_GetSides)
    if ok and type(allSides) == "table" then
        for _, sObj in ipairs(allSides) do
            local otherName = SafeField(sObj, "name", nil)
            if otherName and otherName ~= sideName then
                local okP, posture = pcall(ScenEdit_GetSidePosture, sideName, otherName)
                if okP and posture == "H" then
                    table.insert(hostiles, otherName)
                end
            end
        end
    end
    MAD._runtime.hostileCache[sideName] = hostiles
    return hostiles
end

-- ==============================================================================
-- 6. C2 & LOGISTICS AUDITS + RADAR ROTATION (PASS 2 HELPER)
-- ==============================================================================
local function AuditC2(sideName, sideCfg, state)
    local maxDmg = sideCfg.MaxNodeDamagePct or MAD_CONFIG.MaxNodeDamagePct
    local sectorAlive = {}
    local sectorDefined = {}
    local anyC2Alive = false
    local totalNodes = #state.c2Nodes

    for _, node in ipairs(state.c2Nodes) do
        if node.sector then
            sectorDefined[node.sector] = true
        end
        if IsNodeOperational(node.guid, maxDmg) then
            anyC2Alive = true
            if node.sector then
                sectorAlive[node.sector] = true
            end
        end
    end

    state.nationalC2Alive = (totalNodes == 0) or anyC2Alive
    for secId, _ in pairs(state.sectors) do
        if sectorDefined[secId] then
            state.sectorC2Alive[secId] = (sectorAlive[secId] == true)
        else
            -- Sectors without explicit sector C2 depend on national C2
            state.sectorC2Alive[secId] = state.nationalC2Alive
        end
    end
end

local function AuditLogistics(sideCfg, state)
    local maxDmg = sideCfg.MaxNodeDamagePct or MAD_CONFIG.MaxNodeDamagePct
    local hubs = state.logHubs or {}
    if #hubs == 0 then
        state.aliveLogHubs = 0
        return
    end
    local alive = 0
    for _, hub in ipairs(hubs) do
        if IsNodeOperational(hub.guid, maxDmg) then
            alive = alive + 1
        end
    end
    state.aliveLogHubs = alive
    if alive == 0 and not state.wasLogCollapsed then
        state.wasLogCollapsed = true
        Log("All Logistics Hubs destroyed/offline — replacements & rearming halted.", true)
    elseif alive > 0 and state.wasLogCollapsed then
        state.wasLogCollapsed = false
        Log("Logistics Hub operational again — sustainment resumed.", true)
    end
end

local function RotateStandbyDutyGroup(operational, targetActive, applyFn)
    local standby, prevActive = {}, {}
    for _, rec in ipairs(operational) do
        if rec.active then table.insert(prevActive, rec) else table.insert(standby, rec) end
    end
    for i = #standby, 2, -1 do
        local j = math.random(i)
        standby[i], standby[j] = standby[j], standby[i]
    end
    local chosen = {}
    local chosenCount = 0
    for _, rec in ipairs(standby) do
        if chosenCount < targetActive then
            chosen[rec] = true
            chosenCount = chosenCount + 1
        end
    end
    if chosenCount < targetActive then
        for _, rec in ipairs(prevActive) do
            if chosenCount < targetActive then
                chosen[rec] = true
                chosenCount = chosenCount + 1
            end
        end
    end
    for _, rec in ipairs(operational) do
        rec.active = (chosen[rec] == true)
        applyFn(rec.guid, rec.active, rec)
    end
    return chosenCount
end

local function EnforceSectorRadarSchedule(sideName, secState, c2Alive, now, forceRotate)
    local operational = {}
    local currentActiveCount = 0

    for _, r in ipairs(secState.ewRadars) do
        if not r.dead then
            local u = SafeGetUnitByGuidOrName(sideName, r.guid, nil)
            if u == nil or not HasOperationalRadar(u) then
                if u == nil then
                    r.dead = true
                    Log(sideName .. " EW Radar lost: " .. tostring(r.origName), false)
                else
                    -- Sensor destroyed but chassis intact: force passive & do not count as usable EW
                    ApplyRadarEMCON(r.guid, false, r)
                end
                r.active = false
            else
                table.insert(operational, r)
                if r.active then
                    currentActiveCount = currentActiveCount + 1
                end
            end
        end
    end

    secState.operationalEWCount = #operational
    if #operational == 0 then return true end

    if not c2Alive then
        -- C2 Lost Fallback: uncoordinated per-radar AUTONOMOUS_BLINK
        for _, r in ipairs(operational) do
            if (r.autoNextToggleAt or 0) <= now then
                r.active = not r.active
                local durMin = r.active and RandInt(5, 12) or RandInt(10, 25)
                r.autoNextToggleAt = now + durMin * 60
                ApplyRadarEMCON(r.guid, r.active, r)
                Log(sideName .. " [" .. secState.id .. "] C2-LOST AUTONOMOUS_BLINK: "
                    .. r.origName .. " -> " .. (r.active and "ACTIVE" or "PASSIVE"), false)
            else
                ApplyRadarEMCON(r.guid, r.active, r)
            end
        end
        return true
    end

    -- Coordinated Rotation Mode (C2 Alive)
    local targetActive = math.min(secState.activeEWCount or 1, #operational)
    local needsRotation = forceRotate or (now >= (secState.nextRotateAt or 0))
    local needsFailover = (currentActiveCount < targetActive)

    if needsRotation then
        local chosenCount = RotateStandbyDutyGroup(operational, targetActive, ApplyRadarEMCON)
        local nextMin = RandRange(secState.rotateMinMinutes or 12, secState.rotateMaxMinutes or 25)
        secState.nextRotateAt = now + nextMin * 60
        Log(sideName .. " [" .. secState.id .. "] IADS rotated (" .. tostring(chosenCount) .. " active, next in "
            .. string.format("%.1f", nextMin) .. "m).", false)
    elseif needsFailover then
        -- Activate standby radars immediately to cover destroyed duty radar
        local standby = {}
        for _, r in ipairs(operational) do
            if not r.active then table.insert(standby, r) end
        end
        for i = #standby, 2, -1 do
            local j = math.random(i)
            standby[i], standby[j] = standby[j], standby[i]
        end
        local needed = targetActive - currentActiveCount
        for i = 1, math.min(needed, #standby) do
            standby[i].active = true
            ApplyRadarEMCON(standby[i].guid, true, standby[i])
            Log(sideName .. " [" .. secState.id .. "] EW failover activated: " .. standby[i].origName, false)
        end
    else
        -- Ensure dirty-flag consistency
        for _, r in ipairs(operational) do
            ApplyRadarEMCON(r.guid, r.active, r)
        end
    end
    return true
end

local function EnforceJammerRotationSchedule(sideName, grpState, now, forceRotate)
    local operational = {}
    local currentActiveCount = 0

    for _, jRec in ipairs(grpState.jammers or {}) do
        if not jRec.dead then
            local u = SafeGetUnitByGuidOrName(sideName, jRec.guid, nil)
            if u == nil then
                jRec.dead = true
                jRec.active = false
                Log(sideName .. " Rotating EW Jammer lost: " .. tostring(jRec.origName), false)
            else
                table.insert(operational, jRec)
                if jRec.active then
                    currentActiveCount = currentActiveCount + 1
                end
            end
        end
    end

    if #operational == 0 then return true end

    local targetActive = math.min(grpState.activeCount or 1, #operational)
    local needsRotation = forceRotate or (now >= (grpState.nextRotateAt or 0))
    local needsFailover = (currentActiveCount < targetActive)

    if needsRotation then
        local chosenCount = RotateStandbyDutyGroup(operational, targetActive, ApplyOecmEMCON)
        local nextMin = RandRange(grpState.rotateMinMinutes or 15, grpState.rotateMaxMinutes or 25)
        grpState.nextRotateAt = now + nextMin * 60
        Log(sideName .. " [" .. grpState.id .. "] EW jammer duty rotated (" .. tostring(chosenCount) .. " OECM active, next in "
            .. string.format("%.1f", nextMin) .. "m).", false)
    elseif needsFailover then
        local standby = {}
        for _, jRec in ipairs(operational) do
            if not jRec.active then table.insert(standby, jRec) end
        end
        for i = #standby, 2, -1 do
            local j = math.random(i)
            standby[i], standby[j] = standby[j], standby[i]
        end
        local needed = targetActive - currentActiveCount
        for i = 1, math.min(needed, #standby) do
            standby[i].active = true
            ApplyOecmEMCON(standby[i].guid, true, standby[i])
            Log(sideName .. " [" .. grpState.id .. "] EW jammer failover activated: " .. standby[i].origName, false)
        end
    else
        for _, jRec in ipairs(operational) do
            ApplyOecmEMCON(jRec.guid, jRec.active, jRec)
        end
    end
    return true
end

local function EnforceAlwaysActiveRadars(sideName, state)
    for _, rec in ipairs(state.alwaysActive or {}) do
        if not rec.dead then
            local u = SafeGetUnitByGuidOrName(sideName, rec.guid, nil)
            if u == nil then
                rec.dead = true
                Log(sideName .. " Always-Active Radar/SAM lost: " .. tostring(rec.origName), false)
            else
                ApplyRadarEMCON(rec.guid, true, rec)
            end
        end
    end
end

local function EnforceZeroEwSamFallback(sideName, secState, state, now)
    local secId = secState.id
    local ewAlive = secState.operationalEWCount or 0

    local sectorSams = {}
    local currentFallback = nil
    for _, rec in ipairs(state.ambush or {}) do
        if rec.sector == secId then
            table.insert(sectorSams, rec)
            if rec.status == "EW_FALLBACK" then
                currentFallback = rec
            end
        end
    end

    if ewAlive > 0 then
        for _, rec in ipairs(sectorSams) do
            if rec.status == "EW_FALLBACK" then
                rec.status = "DORMANT"
                rec.stateEnteredAt = now
                if not rec.dead then
                    local u = SafeGetUnitByGuidOrName(sideName, rec.guid, nil)
                    if u ~= nil then
                        ApplyAmbushMode(sideName, rec.guid, false, rec)
                    else
                        rec.dead = true
                    end
                end
                Log(sideName .. " [" .. secId .. "] EW radar restored (" .. tostring(ewAlive)
                    .. " online): demoting SAM '" .. tostring(rec.origName) .. "' from EW_FALLBACK -> DORMANT.", false)
            end
        end
        secState.samFallbackNextRotateAt = nil
        return
    end

    -- Zero operational EW radars remain in this sector: validate any active fallback first
    if currentFallback ~= nil then
        local uCur = SafeGetUnitByGuidOrName(sideName, currentFallback.guid, nil)
        if uCur == nil or not HasOperationalRadar(uCur) then
            if uCur == nil then
                currentFallback.dead = true
            else
                ApplyAmbushMode(sideName, currentFallback.guid, false, currentFallback)
            end
            currentFallback.status = "DORMANT"
            currentFallback.stateEnteredAt = now
            Log(sideName .. " [" .. secId .. "] EW_FALLBACK SAM unavailable: '"
                .. tostring(currentFallback.origName) .. "', selecting replacement.", false)
            currentFallback = nil
        end
    end

    -- Gather alive radar-capable SAM candidates in this sector & find longest-range tier
    local eligible = {}
    local maxRange = -1
    for _, rec in ipairs(sectorSams) do
        if not rec.dead then
            local u = SafeGetUnitByGuidOrName(sideName, rec.guid, nil)
            if u == nil then
                rec.dead = true
            elseif HasOperationalRadar(u) then
                local rNM = rec.ambushRangeNM or 0
                if rNM > maxRange then maxRange = rNM end
                table.insert(eligible, rec)
            end
        end
    end

    if #eligible == 0 then
        secState.samFallbackNextRotateAt = nil
        return
    end

    local tierThreshold = maxRange - 15
    local topTier = {}
    for _, rec in ipairs(eligible) do
        if (rec.ambushRangeNM or 0) >= tierThreshold then
            table.insert(topTier, rec)
        end
    end

    local curBelowTopTier = (currentFallback ~= nil) and ((currentFallback.ambushRangeNM or 0) < tierThreshold)
    local timerExpired = (now >= (secState.samFallbackNextRotateAt or 0))
    local needsSelect = (currentFallback == nil) or curBelowTopTier or (timerExpired and #topTier > 1)

    if not needsSelect and currentFallback ~= nil then
        ApplyAmbushMode(sideName, currentFallback.guid, true, currentFallback)
        return
    end

    -- Prefer idle (DORMANT/COOLDOWN) candidates other than currentFallback; avoid disrupting an active HOT site if alternatives exist
    local pool = {}
    for _, rec in ipairs(topTier) do
        if rec ~= currentFallback and rec.status ~= "HOT" then
            table.insert(pool, rec)
        end
    end
    if #pool == 0 then
        for _, rec in ipairs(topTier) do
            if rec ~= currentFallback then
                table.insert(pool, rec)
            end
        end
    end
    if #pool == 0 and currentFallback ~= nil and not curBelowTopTier then
        -- Only 1 top-tier candidate exists and it is already EW_FALLBACK
        local durMin = RandRange(12, 18)
        secState.samFallbackNextRotateAt = now + durMin * 60
        ApplyAmbushMode(sideName, currentFallback.guid, true, currentFallback)
        return
    end
    if #pool == 0 then
        pool = topTier
    end

    local chosen = pool[math.random(#pool)]
    if chosen.status == "HOT" and currentFallback == nil then
        -- Already radiating as HOT; wait until next pass rather than cutting its engagement timer
        return
    end

    if currentFallback ~= nil and currentFallback ~= chosen then
        currentFallback.status = "DORMANT"
        currentFallback.stateEnteredAt = now
        ApplyAmbushMode(sideName, currentFallback.guid, false, currentFallback)
    end

    chosen.status = "EW_FALLBACK"
    chosen.stateEnteredAt = now
    ApplyAmbushMode(sideName, chosen.guid, true, chosen)

    local durMin = RandRange(12, 18)
    secState.samFallbackNextRotateAt = now + durMin * 60
    Log(sideName .. " [" .. secId .. "] ZERO EW RADARS -> SAM EW_FALLBACK: '"
        .. tostring(chosen.origName) .. "' searching (next rotate in "
        .. string.format("%.1f", durMin) .. "m).", true)
end

-- ==============================================================================
-- 7. HIDDEN POP-UP SPAWNING & AMBUSH PROMOTION
-- ==============================================================================
local function SpawnHiddenSite(sideName, hRec, state, now)
    if hRec.spawned then return false end
    if not hRec.dbid or hRec.dbid <= 0 then
        Log(sideName .. " HiddenSite " .. tostring(hRec.id) .. " skipped: invalid dbid=0.", true)
        hRec.spawned = true
        return false
    end

    local ok, u = pcall(ScenEdit_AddUnit, {
        side           = sideName,
        type           = "Facility",
        name           = hRec.name,
        dbid           = hRec.dbid,
        latitude       = hRec.lat,
        longitude      = hRec.lon,
        autodetectable = false,
    })
    hRec.spawned = true
    if not ok or u == nil then
        Log(sideName .. " HiddenSite spawn failed for " .. tostring(hRec.name), true)
        return false
    end

    -- Stay permanently on map and immediately join stay-in-place Ambush lifecycle in HOT state
    local ambushRec = {
        id               = hRec.id,
        origName         = hRec.name,
        guid             = u.guid,
        dbid             = hRec.dbid,
        origLat          = hRec.lat,
        origLon          = hRec.lon,
        gen              = 0,
        sector           = hRec.sector,
        ambushRangeNM    = hRec.triggerRangeNM or 10,
        localWakeRangeNM = hRec.triggerRangeNM or 10,
        minAltFt         = hRec.minAltFt or 0,
        maxAltFt         = hRec.maxAltFt or 35000,
        engageWindowSec  = hRec.engageWindowSec or MAD_CONFIG.DefaultEngageWindowSec,
        cooldownSec      = hRec.cooldownSec or MAD_CONFIG.DefaultCooldownSec,
        ignoreWeapons    = hRec.ignoreWeapons,
        requireC2        = false,
        replacementPool  = hRec.replacementPool,
        status           = "HOT",
        stateEnteredAt   = now,
        cooldownUntil    = 0,
        lastEmcon        = nil,
        replaceDueAt     = nil,
        resupplyDueAt    = nil,
        dead             = false,
    }
    ApplyAmbushMode(sideName, u.guid, true, ambushRec)
    table.insert(state.ambush, ambushRec)
    Log(sideName .. " POP-UP AMBUSH REVEALED: " .. hRec.name .. " -> HOT!", true)
    return true
end

local function InferSectorForCoords(sideCfg, lat, lon)
    local sectors = sideCfg.Sectors or {}
    if #sectors == 0 then return nil end
    local hasWest, hasCenter, hasSouth = false, false, false
    for _, sec in ipairs(sectors) do
        if sec.id == "WEST" then hasWest = true
        elseif sec.id == "CENTER" then hasCenter = true
        elseif sec.id == "SOUTH" then hasSouth = true end
    end
    if hasWest and hasCenter then
        if hasSouth and lat < 32.5 then return "SOUTH" end
        if lon < 1.0 then return "WEST" end
        return "CENTER"
    end
    return sectors[1].id
end

local function CollectDynamicTriggerAircraft(sideName, targetSides, minLat, maxLat, minLon, maxLon)
    local out = {}
    for _, tSide in ipairs(targetSides) do
        local okP, posture = pcall(ScenEdit_GetSidePosture, sideName, tSide)
        if okP and posture == "H" then
            local okS, sObj = pcall(VP_GetSide, { side = tSide })
            if okS and sObj then
                local acList = GetSideUnitsBy(sObj, "Aircraft")
                for _, desc in ipairs(acList) do
                    local okU, u = pcall(ScenEdit_GetUnit, { guid = desc.guid })
                    if okU and u then
                        local cond = tostring(SafeField(u, "condition", ""))
                        local altM = tonumber(SafeField(u, "altitude", 0)) or 0
                        if cond == "Airborne" or altM > 15 then
                            local lat = tonumber(SafeField(u, "latitude", nil))
                            local lon = tonumber(SafeField(u, "longitude", nil))
                            if lat and lon and lat >= minLat and lat <= maxLat and lon >= minLon and lon <= maxLon then
                                local hdg = tonumber(SafeField(u, "heading", 150)) or 150
                                table.insert(out, {
                                    side    = tSide,
                                    lat     = lat,
                                    lon     = lon,
                                    altFt   = altM * M_TO_FT,
                                    heading = hdg,
                                })
                            end
                        end
                    end
                end
            end
        end
    end
    return out
end

local function FindDynamicAmbushPoint(ac, pCfg, pState, poly)
    local hdg = ac.heading or 150
    local bearings = {
        (hdg + RandRange(-12, 12)) % 360,
        (hdg + 22) % 360,
        (hdg - 22) % 360,
    }
    if pCfg.allowOffshoreSearch then
        table.insert(bearings, (hdg + 45) % 360)
        table.insert(bearings, (hdg - 45) % 360)
        table.insert(bearings, (hdg + 75) % 360)
        table.insert(bearings, (hdg - 75) % 360)
        table.insert(bearings, 170) -- South-southeast inland fallback for offshore coastal flights
    end

    local minSpacing = tonumber(pCfg.minSpacingNM) or 0
    for _, brg in ipairs(bearings) do
        local dist = RandRange(pCfg.projectMinNM or 2.0, pCfg.projectMaxNM or 5.0)
        local cLat, cLon = DestinationPoint(ac.lat, ac.lon, brg, dist)
        if IsValidTerritoryPoint(cLat, cLon, poly, pCfg.minInlandNM) then
            local tooClose = false
            if minSpacing > 0 then
                for _, prev in ipairs(pState.spawnedCoords or {}) do
                    if DistNM(cLat, cLon, prev[1], prev[2]) < minSpacing then
                        tooClose = true
                        break
                    end
                end
            end
            if not tooClose then
                return cLat, cLon
            end
        end
    end
    return nil, nil
end

local function SpawnDynamicHiddenUnit(sideName, sideCfg, pCfg, pState, lat, lon, state, now)
    if not pCfg.dbid or pCfg.dbid <= 0 then return false end
    local nextNum = (pState.spawnedCount or 0) + 1
    local unitName = (pCfg.namePrefix or pCfg.id or "DAT Concealed SAM") .. " #" .. tostring(nextNum)

    local ok, u = pcall(ScenEdit_AddUnit, {
        side           = sideName,
        type           = "Facility",
        name           = unitName,
        dbid           = pCfg.dbid,
        latitude       = lat,
        longitude      = lon,
        autodetectable = false,
    })
    if not ok or u == nil then
        Log(sideName .. " [DYNAMIC POP-UP] spawn failed for " .. tostring(unitName), true)
        return false
    end

    pState.remaining = math.max(0, (pState.remaining or 1) - 1)
    pState.spawnedCount = nextNum
    pState.cooldownUntil = now + (pCfg.spawnCooldownSec or 120)
    pState.spawnedCoords = pState.spawnedCoords or {}
    table.insert(pState.spawnedCoords, { lat, lon })

    local sector = InferSectorForCoords(sideCfg, lat, lon)
    local ambushRec = {
        id               = tostring(pState.id) .. "_" .. tostring(nextNum),
        origName         = unitName,
        guid             = u.guid,
        dbid             = pCfg.dbid,
        origLat          = lat,
        origLon          = lon,
        gen              = 0,
        sector           = sector,
        ambushRangeNM    = pCfg.ambushRangeNM or 15,
        localWakeRangeNM = pCfg.localWakeRangeNM or 10,
        minAltFt         = pCfg.minAltFt or 0,
        maxAltFt         = pCfg.maxAltFt or 85000,
        engageWindowSec  = pCfg.engageWindowSec or MAD_CONFIG.DefaultEngageWindowSec,
        cooldownSec      = pCfg.ambushCooldownSec or MAD_CONFIG.DefaultCooldownSec,
        ignoreWeapons    = (pCfg.ignoreWeapons ~= false),
        requireC2        = false,
        replacementPool  = nil,
        status           = "HOT",
        stateEnteredAt   = now,
        cooldownUntil    = 0,
        lastEmcon        = nil,
        replaceDueAt     = nil,
        resupplyDueAt    = nil,
        dead             = false,
    }
    ApplyAmbushMode(sideName, u.guid, true, ambushRec)
    table.insert(state.ambush, ambushRec)
    Log(string.format("%s [DYNAMIC POP-UP %s]: '%s' spawned at %.4f, %.4f -> HOT! (%d left in pool)",
        sideName, tostring(pState.id), unitName, lat, lon, pState.remaining), true)
    return true
end

local function ProcessDynamicHiddenPools(sideName, sideCfg, state, now)
    local poolCfgs = sideCfg.DynamicHiddenPools or {}
    if #poolCfgs == 0 then return false end
    if now < (state.dynamicHiddenNextSpawnAt or 0) then
        return false
    end

    local dynById = {}
    for _, pState in ipairs(state.dynamicHidden or {}) do
        dynById[pState.id] = pState
    end

    local readyPools = {}
    local maxProjNM = 0
    local sideSet, targetSides = {}, {}
    for pIdx, pCfg in ipairs(poolCfgs) do
        local pid = pCfg.id or ("DYN_" .. tostring(pIdx))
        local pState = dynById[pid]
        if pState and (pState.remaining or 0) > 0 and now >= (pState.cooldownUntil or 0) then
            table.insert(readyPools, { cfg = pCfg, state = pState })
            if (pCfg.projectMaxNM or 0) > maxProjNM then
                maxProjNM = pCfg.projectMaxNM or 0
            end
            local tList = (type(pCfg.triggerSides) == "table" and #pCfg.triggerSides > 0)
                and pCfg.triggerSides
                or (MAD._runtime.hostileCache[sideName] or RefreshHostileSidesCache(sideName))
            for _, tSide in ipairs(tList) do
                if not sideSet[tSide] then
                    sideSet[tSide] = true
                    table.insert(targetSides, tSide)
                end
            end
        end
    end

    if #readyPools == 0 or #targetSides == 0 then
        return false
    end

    -- Shuffle ready pools so multi-tier matches do not always trigger the same SAM tier first
    for i = #readyPools, 2, -1 do
        local j = math.random(i)
        readyPools[i], readyPools[j] = readyPools[j], readyPools[i]
    end

    local minLat, maxLat, minLon, maxLon = ComputePolygonBBox(sideCfg.TerritoryPolygon, maxProjNM + 5)
    local acList = CollectDynamicTriggerAircraft(sideName, targetSides, minLat, maxLat, minLon, maxLon)
    if #acList == 0 then
        return false
    end

    -- Shuffle aircraft so one lead fighter does not soak every pool deterministically
    for i = #acList, 2, -1 do
        local j = math.random(i)
        acList[i], acList[j] = acList[j], acList[i]
    end

    local poly = sideCfg.TerritoryPolygon
    for _, entry in ipairs(readyPools) do
        local pCfg, pState = entry.cfg, entry.state
        local allowedSides = nil
        if type(pCfg.triggerSides) == "table" and #pCfg.triggerSides > 0 then
            allowedSides = {}
            for _, ts in ipairs(pCfg.triggerSides) do allowedSides[ts] = true end
        end
        for _, ac in ipairs(acList) do
            if (not allowedSides or allowedSides[ac.side])
                and ac.altFt >= (pCfg.minAltFt or 0)
                and ac.altFt <= (pCfg.maxAltFt or 100000)
            then
                local sLat, sLon = FindDynamicAmbushPoint(ac, pCfg, pState, poly)
                if sLat and sLon then
                    if SpawnDynamicHiddenUnit(sideName, sideCfg, pCfg, pState, sLat, sLon, state, now) then
                        local gMin = sideCfg.DynamicHiddenGlobalMinSec or MAD_CONFIG.DynamicHiddenGlobalMinSec or 120
                        local gMax = sideCfg.DynamicHiddenGlobalMaxSec or MAD_CONFIG.DynamicHiddenGlobalMaxSec or 300
                        local waitSec = RandRange(gMin, gMax)
                        state.dynamicHiddenNextSpawnAt = now + waitSec
                        Log(string.format("%s [DYNAMIC POP-UP] Global pacing cooldown set: %.1fm.",
                            sideName, waitSec / 60.0), false)
                        return true
                    end
                    break -- Stop attempting this pool this tick if spawn failed
                end
            end
        end
    end

    return false
end

-- ==============================================================================
-- 8. PASS 1: ZERO-LAG 30-SECOND TACTICAL PASS
-- ==============================================================================
local function ClassifyAirThreatContact(c, maxAgeSec)
    local ok, entry, isNonWeapon = pcall(function()
        if c.posture ~= "H" then return nil, false end
        local cType = tostring(c.type or ""):lower()
        local typed = tonumber(c.typed) or -1
        local isAir = (cType == "aircraft" or cType == "air" or typed == 0)
        local isWeapon = (cType == "weapon" or cType == "missile" or typed == 1)
        if not isAir and not isWeapon then return nil, false end
        local age = tonumber(c.age) or 0
        if age > maxAgeSec then return nil, false end
        local lat = tonumber(c.latitude)
        local lon = tonumber(c.longitude)
        if not (lat and lon) then return nil, false end
        local altFt = (tonumber(c.altitude) or 0) * M_TO_FT
        local nonWpn = false
        if isAir then
            local desc = tostring(c.type_description or ""):lower()
            if not (string.find(desc, "missile", 1, true)
                or string.find(desc, "decoy", 1, true)
                or string.find(desc, "mald", 1, true))
            then
                nonWpn = true
            end
        end
        return { lat = lat, lon = lon, altFt = altFt }, nonWpn
    end)
    if ok and entry ~= nil then
        return entry, isNonWeapon
    end
    return nil, false
end

local function CollectHostileAirborneAircraft(sideName, minLat, maxLat, minLon, maxLon)
    local hostiles = MAD._runtime.hostileCache[sideName] or RefreshHostileSidesCache(sideName)
    local out = {}
    for _, hSide in ipairs(hostiles) do
        local okS, sObj = pcall(VP_GetSide, { side = hSide })
        if okS and sObj then
            local acList = GetSideUnitsBy(sObj, "Aircraft")
            for _, desc in ipairs(acList) do
                local okU, u = pcall(ScenEdit_GetUnit, { guid = desc.guid })
                if okU and u then
                    local cond = tostring(SafeField(u, "condition", ""))
                    local altM = tonumber(SafeField(u, "altitude", 0)) or 0
                    if cond == "Airborne" or altM > 15 then
                        local lat = tonumber(SafeField(u, "latitude", nil))
                        local lon = tonumber(SafeField(u, "longitude", nil))
                        if lat and lon and lat >= minLat and lat <= maxLat and lon >= minLon and lon <= maxLon then
                            table.insert(out, {
                                lat   = lat,
                                lon   = lon,
                                altFt = altM * M_TO_FT,
                            })
                        end
                    end
                end
            end
        end
    end
    return out
end

local function MatchAnyTrackInEnvelope(tracks, siteLat, siteLon, rangeNM, minAltFt, maxAltFt)
    if not (siteLat and siteLon) or #tracks == 0 then return false end
    local degLat = (rangeNM / 60.0) + 0.05
    local degLon = degLat * 1.65
    for _, trk in ipairs(tracks) do
        if math.abs(trk.lat - siteLat) <= degLat and math.abs(trk.lon - siteLon) <= degLon then
            if trk.altFt >= minAltFt and trk.altFt <= maxAltFt then
                if DistNM(siteLat, siteLon, trk.lat, trk.lon) <= rangeNM then
                    return true
                end
            end
        end
    end
    return false
end

local function RunTacticalPass(sideName, sideCfg, state, now)
    local changed = false
    local maxAge = MAD_CONFIG.MaxContactAgeSec or 600

    -- Only query & scan CMO contacts when at least one DORMANT ambush/jammer or IADS-cued hidden site needs them
    local needContacts = false
    for _, rec in ipairs(state.ambush) do
        if not rec.dead and rec.status == "DORMANT" then
            needContacts = true
            break
        end
    end
    if not needContacts then
        for _, rec in ipairs(state.jammers or {}) do
            if not rec.dead and rec.status == "DORMANT" then
                needContacts = true
                break
            end
        end
    end
    if not needContacts then
        for _, hRec in ipairs(state.hidden) do
            if not hRec.spawned and (hRec.cueMode or "LOCAL_PROXIMITY") ~= "LOCAL_PROXIMITY" then
                needContacts = true
                break
            end
        end
    end

    -- Single-pass contact scan (zero per-field SafeField closures)
    local allAirContacts = {}
    local nonWpnAirContacts = {}
    if needContacts then
        local okC, rawContacts = pcall(ScenEdit_GetContacts, sideName)
        if okC and type(rawContacts) == "table" then
            for _, c in ipairs(rawContacts) do
                local entry, isNonWeapon = ClassifyAirThreatContact(c, maxAge)
                if entry ~= nil then
                    table.insert(allAirContacts, entry)
                    if isNonWeapon then
                        table.insert(nonWpnAirContacts, entry)
                    end
                end
            end
        end
    end

    -- Step Ambush SAM 3-state machine (DORMANT -> HOT -> COOLDOWN -> DORMANT)
    for _, rec in ipairs(state.ambush) do
        if not rec.dead then
            if rec.status == "HOT" then
                if now >= (rec.stateEnteredAt or 0) + (rec.engageWindowSec or 90) then
                    local u = SafeGetUnitByGuidOrName(sideName, rec.guid, nil)
                    if u == nil then
                        rec.dead = true
                        changed = true
                        Log(sideName .. " Ambush SAM destroyed while HOT: " .. tostring(rec.origName), false)
                    else
                        rec.status = "COOLDOWN"
                        rec.stateEnteredAt = now
                        rec.cooldownUntil = now + (rec.cooldownSec or 360)
                        ApplyAmbushMode(sideName, rec.guid, false, rec)
                        changed = true
                        Log(sideName .. " Ambush SAM -> COOLDOWN (Radar OFF): " .. tostring(rec.origName), false)
                    end
                end
            elseif rec.status == "COOLDOWN" then
                if now >= (rec.cooldownUntil or 0) then
                    rec.status = "DORMANT"
                    rec.stateEnteredAt = now
                    changed = true
                end
            elseif rec.status == "DORMANT" then
                local c2Alive = rec.sector and (state.sectorC2Alive[rec.sector] ~= false) or state.nationalC2Alive
                local canEngage = c2Alive or (not rec.requireC2)
                if canEngage then
                    local effRange = c2Alive and (rec.ambushRangeNM or 25) or (rec.localWakeRangeNM or 12)
                    local pool = rec.ignoreWeapons and nonWpnAirContacts or allAirContacts
                    if MatchAnyTrackInEnvelope(pool, rec.origLat, rec.origLon, effRange, rec.minAltFt or 0, rec.maxAltFt or 100000) then
                        local u = SafeGetUnitByGuidOrName(sideName, rec.guid, nil)
                        if u == nil then
                            rec.dead = true
                            changed = true
                        else
                            rec.status = "HOT"
                            rec.stateEnteredAt = now
                            ApplyAmbushMode(sideName, rec.guid, true, rec)
                            changed = true
                            Log(sideName .. " AMBUSH TRIGGERED (" .. (c2Alive and "IADS" or "LOCAL") .. "): "
                                .. tostring(rec.origName) .. " -> HOT!", false)
                        end
                    end
                end
            end
        end
    end

    -- Step Threat-Triggered Ground Radar Jammers (DORMANT -> ACTIVE -> COOLDOWN -> DORMANT)
    for _, rec in ipairs(state.jammers or {}) do
        if not rec.dead then
            if rec.status == "ACTIVE" then
                if now >= (rec.stateEnteredAt or 0) + (rec.burstWindowSec or 420) then
                    local u = SafeGetUnitByGuidOrName(sideName, rec.guid, nil)
                    if u == nil then
                        rec.dead = true
                        changed = true
                        Log(sideName .. " EW Jammer destroyed while ACTIVE: " .. tostring(rec.origName), false)
                    else
                        rec.status = "COOLDOWN"
                        rec.stateEnteredAt = now
                        rec.cooldownUntil = now + (rec.cooldownSec or 360)
                        ApplyOecmEMCON(rec.guid, false, rec)
                        changed = true
                        Log(sideName .. " EW Jammer -> COOLDOWN (OECM OFF): " .. tostring(rec.origName), false)
                    end
                end
            elseif rec.status == "COOLDOWN" then
                if now >= (rec.cooldownUntil or 0) then
                    rec.status = "DORMANT"
                    rec.stateEnteredAt = now
                    changed = true
                end
            elseif rec.status == "DORMANT" then
                local pool = rec.ignoreWeapons and nonWpnAirContacts or allAirContacts
                if MatchAnyTrackInEnvelope(pool, rec.origLat, rec.origLon, rec.triggerRangeNM or 130, rec.minAltFt or 100, rec.maxAltFt or 100000) then
                    local u = SafeGetUnitByGuidOrName(sideName, rec.guid, nil)
                    if u == nil then
                        rec.dead = true
                        changed = true
                    else
                        rec.status = "ACTIVE"
                        rec.stateEnteredAt = now
                        ApplyOecmEMCON(rec.guid, true, rec)
                        changed = true
                        Log(sideName .. " EW JAMMER TRIGGERED (OECM ACTIVE): " .. tostring(rec.origName), false)
                    end
                end
            end
        end
    end

    -- Check unspawned Clutter-Hidden Pop-Up SAMs
    local minLat, maxLat, minLon, maxLon = 90, -90, 180, -180
    local hasProxHidden = false
    local hasAnyUnspawned = false
    for _, hRec in ipairs(state.hidden) do
        if not hRec.spawned then
            hasAnyUnspawned = true
            if (hRec.cueMode or "LOCAL_PROXIMITY") == "LOCAL_PROXIMITY" and hRec.lat and hRec.lon then
                hasProxHidden = true
                local padLat = ((hRec.triggerRangeNM or 10) / 60.0) + 0.1
                local padLon = padLat * 1.65
                if hRec.lat - padLat < minLat then minLat = hRec.lat - padLat end
                if hRec.lat + padLat > maxLat then maxLat = hRec.lat + padLat end
                if hRec.lon - padLon < minLon then minLon = hRec.lon - padLon end
                if hRec.lon + padLon > maxLon then maxLon = hRec.lon + padLon end
            end
        end
    end

    if hasAnyUnspawned then
        local proxAir = nil
        if hasProxHidden then
            proxAir = CollectHostileAirborneAircraft(sideName, minLat, maxLat, minLon, maxLon)
        end
        for _, hRec in ipairs(state.hidden) do
            if not hRec.spawned then
                local tracks
                if (hRec.cueMode or "LOCAL_PROXIMITY") == "LOCAL_PROXIMITY" then
                    tracks = proxAir or {}
                else
                    tracks = hRec.ignoreWeapons and nonWpnAirContacts or allAirContacts
                end
                if MatchAnyTrackInEnvelope(tracks, hRec.lat, hRec.lon, hRec.triggerRangeNM or 10, hRec.minAltFt or 0, hRec.maxAltFt or 35000) then
                    if SpawnHiddenSite(sideName, hRec, state, now) then
                        changed = true
                    end
                end
            end
        end
    end

    if ProcessDynamicHiddenPools(sideName, sideCfg, state, now) then
        changed = true
    end

    return changed
end

-- ==============================================================================
-- 9. PASS 2: IADS RADAR BLINKING (5-MIN CADENCE)
-- ==============================================================================
local function RunRotationPass(sideName, sideCfg, state, now)
    RefreshHostileSidesCache(sideName)
    AuditC2(sideName, sideCfg, state)
    for secId, secState in pairs(state.sectors) do
        local c2Alive = (state.sectorC2Alive[secId] ~= false)
        EnforceSectorRadarSchedule(sideName, secState, c2Alive, now, false)
        EnforceZeroEwSamFallback(sideName, secState, state, now)
    end
    for _, grpState in ipairs(state.jammerGroups or {}) do
        EnforceJammerRotationSchedule(sideName, grpState, now, false)
    end
    EnforceAlwaysActiveRadars(sideName, state)
    state.lastRotationCheck = now
end

-- ==============================================================================
-- 10. PASS 3: LOGISTICS, 5-HOUR REPLACEMENTS & 2-HOUR REARMING (15-MIN CADENCE)
-- ==============================================================================
local function ComputeUnitSAMAmmo(u)
    local mounts = SafeField(u, "mounts", nil)
    if type(mounts) ~= "table" then return 0, 0, {} end
    local totalCur, totalMax = 0, 0
    local reloadList = {}

    for _, m in ipairs(mounts) do
        local mStatus = tostring(SafeField(m, "mount_status", "Operational"))
        local mGuid = SafeField(m, "mount_guid", nil)
        local weapons = SafeField(m, "mount_weapons", nil)
        if mStatus ~= "Destroyed" and mGuid and type(weapons) == "table" then
            for _, w in ipairs(weapons) do
                local wType = tonumber(SafeField(w, "wpn_type", 0)) or 0
                local wDbid = SafeField(w, "wpn_dbid", nil)
                local wCur  = tonumber(SafeField(w, "wpn_current", 0)) or 0
                local wMax  = tonumber(SafeField(w, "wpn_maxcap", nil) or SafeField(w, "wpn_default", 0)) or 0
                -- Focus on guided SAM weapons (wpn_type == 2001) or low-count missile tubes (<= 64)
                if wDbid and wMax > 0 and (wType == 2001 or wMax <= 64) then
                    totalCur = totalCur + wCur
                    totalMax = totalMax + wMax
                    if wCur < wMax then
                        table.insert(reloadList, {
                            mount_guid = mGuid,
                            wpn_dbid   = wDbid,
                            missing    = wMax - wCur,
                        })
                    end
                end
            end
        end
    end

    return totalCur, totalMax, reloadList
end

local function TrySpawnReplacement(sideName, rec, state, now)
    local poolKey = rec.replacementPool
    if not poolKey then return false end
    local avail = state.reserves[poolKey] or 0
    if avail <= 0 then
        rec.replaceDueAt = nil
        return false
    end
    if not rec.dbid or rec.dbid <= 0 or not rec.origLat or not rec.origLon then
        rec.replaceDueAt = nil
        return false
    end

    local lat, lon = FindDryLandOffset(
        rec.origLat,
        rec.origLon,
        MAD_CONFIG.ReplaceOffsetMinNM or 2.0,
        MAD_CONFIG.ReplaceOffsetMaxNM or 5.0
    )
    local nextGen = (rec.gen or 0) + 1
    local newName = rec.origName .. " (Rep #" .. nextGen .. ")"

    local ok, u = pcall(ScenEdit_AddUnit, {
        side           = sideName,
        type           = "Facility",
        name           = newName,
        dbid           = rec.dbid,
        latitude       = lat,
        longitude      = lon,
        autodetectable = false,
    })
    if not ok or u == nil then
        Log(sideName .. " replacement spawn failed for " .. tostring(newName), true)
        return false
    end

    state.reserves[poolKey] = avail - 1
    rec.guid          = u.guid
    rec.gen           = nextGen
    rec.dead          = false
    rec.replaceDueAt  = nil
    rec.resupplyDueAt = nil
    rec.lastEmcon     = nil
    rec.status        = "DORMANT"
    rec.stateEnteredAt = now
    rec.cooldownUntil = 0

    Log(sideName .. " 5h REPLACEMENT DEPLOYED: " .. newName .. " (pool " .. poolKey .. " left=" .. tostring(state.reserves[poolKey]) .. ").", true)
    return true
end

local function HandleAttritionQueue(sideName, rec, state, now, replaceDelaySec, unitMode)
    -- Verify alive state if not yet marked dead and return unit handle to avoid re-fetching
    local u = nil
    if not rec.dead then
        u = SafeGetUnitByGuidOrName(sideName, rec.guid, nil)
        if u == nil then
            rec.dead = true
            rec.resupplyDueAt = nil
        else
            return u
        end
    end

    if not rec.replacementPool or (state.reserves[rec.replacementPool] or 0) <= 0 then
        return nil
    end
    if state.aliveLogHubs <= 0 then
        return nil
    end

    if not rec.replaceDueAt then
        rec.replaceDueAt = now + replaceDelaySec
        Log(sideName .. " queued 5h replacement for " .. tostring(rec.origName) .. ".", false)
    elseif now >= rec.replaceDueAt then
        if TrySpawnReplacement(sideName, rec, state, now) then
            if unitMode == "AMBUSH" then
                ApplyAmbushMode(sideName, rec.guid, false, rec)
            elseif unitMode == "ALWAYS_ACTIVE" then
                ApplyRadarEMCON(rec.guid, true, rec)
            else
                rec.active = false
                ApplyRadarEMCON(rec.guid, false, rec)
            end
        end
    end
    return nil
end

local function CheckSamRearm(sideName, rec, u, state, now, resupplyDelaySec, threshPct)
    if u == nil then
        u = SafeGetUnitByGuidOrName(sideName, rec.guid, nil)
    end
    if u == nil then
        rec.dead = true
        rec.resupplyDueAt = nil
        return
    end
    local cur, maxCap, reloadList = ComputeUnitSAMAmmo(u)
    if maxCap <= 0 then return end
    if rec.resupplyDueAt then
        if now >= rec.resupplyDueAt then
            local added = 0
            for _, item in ipairs(reloadList) do
                local okR = pcall(ScenEdit_AddReloadsToUnit, {
                    side       = sideName,
                    guid       = rec.guid,
                    mount_guid = item.mount_guid,
                    wpn_dbid   = item.wpn_dbid,
                    number     = item.missing,
                })
                if okR then added = added + item.missing end
            end
            rec.resupplyDueAt = nil
            Log(sideName .. " 2h REARMING COMPLETE: " .. tostring(rec.origName) .. " (+" .. tostring(added) .. " missiles).", true)
        end
    elseif (cur / maxCap) <= threshPct and #reloadList > 0 then
        rec.resupplyDueAt = now + resupplyDelaySec
        Log(sideName .. " queued 2h rearming for low-ammo SAM: " .. tostring(rec.origName)
            .. " (" .. tostring(cur) .. "/" .. tostring(maxCap) .. ").", false)
    end
end

local function RunSustainmentPass(sideName, sideCfg, state, now)
    AuditLogistics(sideCfg, state)

    local replaceDelaySec = (MAD_CONFIG.DefaultReplaceDelayMin or 300) * 60
    local resupplyDelaySec = (MAD_CONFIG.DefaultResupplyDelayMin or 120) * 60
    local threshPct = MAD_CONFIG.DefaultResupplyThresholdPct or 0.25

    -- 1. Check EW Radars for 5h Attrition Replacements
    for _, secState in pairs(state.sectors) do
        for _, r in ipairs(secState.ewRadars) do
            HandleAttritionQueue(sideName, r, state, now, replaceDelaySec, "EW")
        end
    end

    -- 2. Check Ambush SAMs (including promoted HiddenSites) for 5h Replacement & 2h Unlimited Rearming
    for _, rec in ipairs(state.ambush) do
        local u = HandleAttritionQueue(sideName, rec, state, now, replaceDelaySec, "AMBUSH")

        if not rec.dead and state.aliveLogHubs > 0 and rec.status ~= "HOT" and rec.status ~= "EW_FALLBACK" then
            CheckSamRearm(sideName, rec, u, state, now, resupplyDelaySec, threshPct)
        end
    end

    -- 3. Check Always-Active SAMs & Coastal Radars for 5h Replacement & 2h Unlimited Rearming
    for _, rec in ipairs(state.alwaysActive or {}) do
        local u = HandleAttritionQueue(sideName, rec, state, now, replaceDelaySec, "ALWAYS_ACTIVE")

        if not rec.dead and state.aliveLogHubs > 0 then
            CheckSamRearm(sideName, rec, u, state, now, resupplyDelaySec, threshPct)
        end
    end

    state.lastSustainmentCheck = now
end

-- ==============================================================================
-- 11. PUBLIC API & CONSOLE DIAGNOSTICS
-- ==============================================================================
function MAD.Init()
    local now = Now()
    MAD._runtime.states = {}
    MAD._runtime.hostileCache = {}

    for sideName, sideCfg in pairs(MAD_CONFIG.Sides or {}) do
        if sideCfg.Enabled then
            local loaded = LoadSideState(sideName)
            local state
            if loaded and loaded.version == MAD.VERSION then
                state = loaded
                Log("Restored KVS state for side: " .. sideName, false)
            else
                state = BuildFreshSideState(sideName, sideCfg, now)
                Log("Initialized fresh state for side: " .. sideName, true)
            end
            AuditC2(sideName, sideCfg, state)
            AuditLogistics(sideCfg, state)
            for secId, secState in pairs(state.sectors) do
                EnforceSectorRadarSchedule(sideName, secState, (state.sectorC2Alive[secId] ~= false), now, not (loaded and loaded.version == MAD.VERSION))
            end
            for _, grpState in ipairs(state.jammerGroups or {}) do
                EnforceJammerRotationSchedule(sideName, grpState, now, not (loaded and loaded.version == MAD.VERSION))
            end
            EnforceAlwaysActiveRadars(sideName, state)
            MAD._runtime.states[sideName] = state
            RefreshHostileSidesCache(sideName)
            SaveSideState(sideName, state)
        end
    end
end

function MAD.Tick()
    local now = Now()
    local rotSec = MAD_CONFIG.RotationCheckSec or 300
    local susSec = MAD_CONFIG.SustainmentCheckSec or 900

    for sideName, sideCfg in pairs(MAD_CONFIG.Sides or {}) do
        if sideCfg.Enabled then
            local state = MAD._runtime.states[sideName]
            if not state then
                MAD.Init()
                state = MAD._runtime.states[sideName]
            end
            if state then
                local dirty = RunTacticalPass(sideName, sideCfg, state, now)

                if (now - (state.lastRotationCheck or 0)) >= rotSec then
                    RunRotationPass(sideName, sideCfg, state, now)
                    dirty = true
                end

                if (now - (state.lastSustainmentCheck or 0)) >= susSec then
                    RunSustainmentPass(sideName, sideCfg, state, now)
                    dirty = true
                end

                if dirty then
                    SaveSideState(sideName, state)
                end
            end
        end
    end
end

-- Optional direct hook for native CMO "Unit Enters Area" triggers
function MAD.TriggerHiddenSite(sideName, siteId)
    local state = MAD._runtime.states[sideName]
    if not state then return false end
    local now = Now()
    for _, hRec in ipairs(state.hidden) do
        if hRec.id == siteId and not hRec.spawned then
            local ok = SpawnHiddenSite(sideName, hRec, state, now)
            if ok then SaveSideState(sideName, state) end
            return ok
        end
    end
    return false
end

function MAD.SetDevMode(enabled)
    local val = enabled and "true" or "false"
    pcall(ScenEdit_SetKeyValue, MAD_CONFIG.DevModeKey, val)
    print("[MAD " .. MAD.VERSION .. "] DevMode = " .. val)
end

function MAD.Reset()
    for sideName, _ in pairs(MAD_CONFIG.Sides or {}) do
        pcall(ScenEdit_SetKeyValue, StateKey(sideName), "")
    end
    MAD._runtime.states = {}
    MAD.Init()
    print("[MAD " .. MAD.VERSION .. "] State cleared and re-initialized.")
end

function MAD.Status()
    print("=================================================================")
    print("[MAD " .. MAD.VERSION .. "] STATUS REPORT (Time=" .. tostring(Now()) .. ")")
    for sideName, sideCfg in pairs(MAD_CONFIG.Sides or {}) do
        local state = MAD._runtime.states[sideName]
        if not sideCfg.Enabled then
            print("  Side '" .. sideName .. "': DISABLED")
        elseif not state then
            print("  Side '" .. sideName .. "': NOT INITIALIZED")
        else
            print(string.format("  Side '%s': NatC2=%s | AliveLogHubs=%d/%d",
                sideName, tostring(state.nationalC2Alive), state.aliveLogHubs or 0, #(state.logHubs or {})))
            local counts = { DORMANT = 0, HOT = 0, COOLDOWN = 0, EW_FALLBACK = 0, DEAD = 0, REP_Q = 0, REARM_Q = 0 }
            for secId, secState in pairs(state.sectors) do
                local aliveR, activeR = 0, 0
                for _, r in ipairs(secState.ewRadars) do
                    if r.replaceDueAt then counts.REP_Q = counts.REP_Q + 1 end
                    if not r.dead then
                        aliveR = aliveR + 1
                        if r.active then activeR = activeR + 1 end
                    end
                end
                print(string.format("    Sector %-10s C2=%s | EW=%d/%d active (%d alive)",
                    secId, tostring(state.sectorC2Alive[secId]), activeR, secState.activeEWCount or 1, aliveR))
            end
            for _, a in ipairs(state.ambush) do
                if a.dead then
                    counts.DEAD = counts.DEAD + 1
                else
                    counts[a.status] = (counts[a.status] or 0) + 1
                end
                if a.replaceDueAt then counts.REP_Q = counts.REP_Q + 1 end
                if a.resupplyDueAt then counts.REARM_Q = counts.REARM_Q + 1 end
            end
            local unspawnedH = 0
            for _, h in ipairs(state.hidden) do
                if not h.spawned then unspawnedH = unspawnedH + 1 end
            end
            print(string.format("    Ambush SAMs: DORMANT=%d HOT=%d COOLDOWN=%d EW_FALLBACK=%d DEAD=%d | HiddenUnspawned=%d",
                counts.DORMANT, counts.HOT, counts.COOLDOWN, counts.EW_FALLBACK, counts.DEAD, unspawnedH))
            if #(state.jammers or {}) > 0 then
                local jCounts = { DORMANT = 0, ACTIVE = 0, COOLDOWN = 0, DEAD = 0 }
                for _, j in ipairs(state.jammers) do
                    if j.dead then jCounts.DEAD = jCounts.DEAD + 1
                    else jCounts[j.status] = (jCounts[j.status] or 0) + 1 end
                end
                print(string.format("    EW Jammers (Burst): DORMANT=%d ACTIVE=%d COOLDOWN=%d DEAD=%d",
                    jCounts.DORMANT, jCounts.ACTIVE, jCounts.COOLDOWN, jCounts.DEAD))
            end
            for _, grpState in ipairs(state.jammerGroups or {}) do
                local aliveJ, activeJ = 0, 0
                for _, j in ipairs(grpState.jammers or {}) do
                    if not j.dead then
                        aliveJ = aliveJ + 1
                        if j.active then activeJ = activeJ + 1 end
                    end
                end
                print(string.format("    EW JammerGrp %-12s OECM=%d/%d active (%d alive)",
                    grpState.id, activeJ, grpState.activeCount or 1, aliveJ))
            end
            if #(state.alwaysActive or {}) > 0 then
                local aliveA = 0
                for _, rec in ipairs(state.alwaysActive) do
                    if rec.replaceDueAt then counts.REP_Q = counts.REP_Q + 1 end
                    if rec.resupplyDueAt then counts.REARM_Q = counts.REARM_Q + 1 end
                    if not rec.dead then aliveA = aliveA + 1 end
                end
                print(string.format("    Always-Active Radars/SAMs: %d/%d alive", aliveA, #state.alwaysActive))
            end
            local resKeys, resParts = {}, {}
            for k in pairs(state.reserves or {}) do table.insert(resKeys, k) end
            table.sort(resKeys)
            for _, k in ipairs(resKeys) do
                table.insert(resParts, string.format("%s=%d", k, state.reserves[k]))
            end
            print(string.format("    Queues: Pending5hReplace=%d | Pending2hRearm=%d | Reserves: %s",
                counts.REP_Q, counts.REARM_Q, (#resParts > 0 and table.concat(resParts, ", ") or "none")))
            if #(state.dynamicHidden or {}) > 0 then
                local dynParts = {}
                for _, pState in ipairs(state.dynamicHidden) do
                    table.insert(dynParts, string.format("%s=%d/%d",
                        tostring(pState.id), pState.remaining or 0, pState.total or 0))
                end
                local waitLeftSec = (state.dynamicHiddenNextSpawnAt or 0) - Now()
                local paceStr = (waitLeftSec > 0) and string.format("%.1fm", waitLeftSec / 60.0) or "ready"
                print("    DynamicHidden: " .. table.concat(dynParts, ", ") .. " | GlobalPacing=" .. paceStr)
            end
        end
    end
    print("=================================================================")
end

-- Auto-initialize when loaded via "Scenario is Loaded" or Console
MAD.Init()
