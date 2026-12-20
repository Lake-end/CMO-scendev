-- ==============================================================================
-- -- OMG: OPPONENT MISSION GENERATOR (KISS ARCHITECTURE)
-- ENGINE & PORTABLE CONFIGURATION v19
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Target Environment : Command: Modern Operations (CMO) Build v1.06+ / DB3K v519+
-- Design Philosophy  : KISS — Single self-contained script, 1 lightweight
--                      15-minute native ticker, zero cross-subsystem coupling,
--                      100% Steam Workshop & scenario-portable.
--
-- Features:
--   1. Multi-Side Support (e.g. Algeria & Morocco in Entre dos Tierras).
--   2. Pillar 1 (Attrition Backfill): Monitors standing CAP/AEW/Tanker/Patrol
--      missions drawn in the Scenario Editor and refills losses automatically.
--   3. Pool Recycling: Reclaims parked aircraft after one-shot/opening strikes
--      finish so sortie generation never stalls.
--   4. Pillar 2 (Contact-Driven Reactions): Detects hostile NAVAL_TF, HVA_AIR,
--      GROUND_STRIKE, and SUB_CONTACT targets strictly within AI fog-of-war
--      and tasks air packages, ships, submarines, UCAVs, and coastal/SSM units.
--   5. Pillar 3 (Proactive Follow-On Waves): Optional wave tasking for remaining
--      idle strike/UCAV/SSM pools against contacts or fallback targets.
--   6. Realistic Readiness & Magazines: Respects DB3K turnaround times (never
--      cheats Ready times) and enforces IgnoreMagazines = false with graceful
--      loadout fallbacks when rare missiles run out.
--
-- Editor Wiring:
--   * Event 1 ("Scenario is Loaded", Repeatable): Load/paste omg-engine.lua
--   * Event 2 ("Regular Time: 15 Minutes", Repeatable):
--       if OMG and OMG.Tick then OMG.Tick() end
-- ==============================================================================

OMG = OMG or {}
OMG.VERSION = "v19"

-- ==============================================================================
-- 1. PORTABLE CONFIGURATION (Edit this section per scenario)
-- ==============================================================================
local OMG_CONFIG = {
    TickIntervalMinutes          = 15,
    DevModeKey                   = "OMG_DEV_MODE", -- Set "true" via OMG.SetDevMode(true) for detailed logs
    VerboseLog                   = false,          -- Always log summary lines even outside DevMode
    DefaultMaxContactAgeSec      = 900,            -- Ignore stale contacts older than 15 minutes
    DefaultMaxMissionLifetimeMin = 180,            -- Recycle dynamic missions after 3h if targetless/idle
    DefaultHardExpiryMin         = 360,            -- Force-clean dynamic missions after 6h max
    DefaultTargetClusterRadiusNM = 18,             -- Merge nearby contacts within 18 NM into 1 strike
    UcavMaxRangeNM               = 180,            -- Cap tactical ATGM UCAV strikes to realistic range
    MaxDamagePercentToTask       = 50,             -- Never draft heavily damaged hulls (>50% DP lost)
    HeloNoeAltitudeM             = 30,             -- Nap-of-the-earth transit/station/attack altitude (m AGL) for attack helos
    HeloNoeBoxRadiusNM           = 10,             -- Land patrol box radius (NM) around target for attack helo NOE hunting
    UcavPatrolBoxRadiusNM        = 14,             -- Land patrol box radius (NM) around target for fixed-wing UCAV hunter-killer searches
    StalledParkedMin             = 45,             -- Retire dynamic Strike if all assigned aircraft stay parked ready >= 45m
    StalledOrbitTicks            = 2,              -- Consecutive 15m ticks of < StalledOrbitRadiusNM movement before RTB recall
    StalledOrbitRadiusNM         = 8,              -- Minimum net displacement (NM) per 15m tick for airborne Strike flights

    -- High-Value Airborne Asset keywords/DBIDs triggering HVA_AIR intercepts
    HVAKeywords                  = {
        "e-3", "e-7", "sentry", "wedgetail", "aew", "p-8", "poseidon",
        "cn-235", "c-295", "c295", "persuader", "mrtt", "a.330", "a330",
        "kc-130", "a.400m", "a400m", "il-78", "il-20", "g550", "mq-9",
        "seaguardian", "globaleye", "awacs", "tanker", "reccelite", "elint"
    },
    HVADbids                     = {
        [5759] = true, -- P-8A Poseidon (Spain)
        [754]  = true, -- CN-235MPA Persuader (Spain)
        [1850] = true, -- A.330-200 MRTT (Spain)
        [1419] = true, -- A.400M Atlas (Spain)
        [8036] = true, -- MQ-9B SeaGuardian (Spain)
        [7625] = true, -- MQ-9B SkyGuardian (Spain)
        [1656] = true, -- Il-78 Midas (Algeria)
        [2178] = true, -- Il-20M Coot A (Algeria)
        [2955] = true, -- G550 SEMA (Morocco)
        [3680] = true, -- KC-130H (Morocco)
    },

    -- Role & Ordered Fallback Loadout Definitions by DB3K v519 DBID
    -- (Unregistered DBIDs fall back cleanly to domain/category/loadout inference)
    RoleCatalog                  = {
        -- --------------------- ALGERIA AIRCRAFT -------------------------------
        [3206] = { -- Su-30MKA Flanker G
            roles = { "CAP", "HVA_HUNTER", "ASUW", "STRIKE" },
            loadouts = {
                CAP        = { 17171, 17172 }, -- R-77 / R-27ER1 CAP
                HVA_HUNTER = { 17171, 17172 },
                ASUW       = { 17180, 17182 }, -- Kh-31A -> Kh-59M
                STRIKE     = { 17182, 17180 }, -- Kh-59M
            },
        },
        [7629] = { -- Su-35S Flanker M
            roles = { "CAP", "HVA_HUNTER", "SEAD" },
            loadouts = {
                CAP        = { 11076 }, -- R-77-1
                HVA_HUNTER = { 11076 },
                SEAD       = { 21755 }, -- Kh-31PD ARM
            },
        },
        [7656] = { -- Su-57 Felon
            roles = { "HVA_HUNTER", "CAP", "STRIKE", "SEAD" },
            loadouts = {
                HVA_HUNTER = { 1779, 1770 }, -- R-37M -> R-77M
                CAP        = { 1770, 1779 }, -- R-77M -> R-37M
                STRIKE     = { 33309 },      -- Kh-59M
                SEAD       = { 1779 },       -- Escort with R-37M/R-77M if tasked
            },
        },
        [4868] = { -- MiG-29M2 Fulcrum E
            roles = { "CAP", "ASUW" },
            loadouts = {
                CAP        = { 26627 },
                HVA_HUNTER = { 26627 },
                ASUW       = { 28380 }, -- Kh-31AD
            },
        },
        [8174] = { -- Su-34ME Fullback
            roles = { "ASUW", "STRIKE", "SEAD" },
            loadouts = {
                ASUW   = { 27105, 27104 },        -- Kh-35U -> Kh-59M
                STRIKE = { 27104, 32886, 27105 }, -- Kh-59M -> UMPK FAB-500 -> Kh-35U
                SEAD   = { 27102 },               -- Kh-31P ARM
            },
        },
        [600]  = { -- Su-24M2 Fencer D
            roles = { "SEAD", "STRIKE" },
            loadouts = {
                SEAD   = { 1319 }, -- Kh-31P ARM
                STRIKE = { 1338 }, -- Kh-59M
            },
        },
        [4583] = { roles = { "UCAV" }, isAttackHelo = true, maxRangeNM = 120, loadouts = { UCAV = { 23235 } } }, -- Mi-28NE
        [1657] = { roles = { "UCAV" }, isAttackHelo = true, maxRangeNM = 120, loadouts = { UCAV = { 6089 } } },  -- Mi-24 Super Hind MkIII
        [6780] = { roles = { "UCAV" }, isUcav = true, maxRangeNM = 180, loadouts = { UCAV = { 26100 } } },       -- Wing Loong II (DZ)
        [7617] = { roles = { "UCAV" }, isUcav = true, maxRangeNM = 150, loadouts = { UCAV = { 25725 } } },       -- CH-5 Rainbow
        [4786] = { roles = { "UCAV" }, isUcav = true, maxRangeNM = 150, loadouts = { UCAV = { 26061 } } },       -- CH-4B Rainbow
        [8324] = { roles = { "UCAV" }, isUcav = true, maxRangeNM = 150, loadouts = { UCAV = { 36309 } } },       -- Orion-E
        [1656] = { roles = { "TANKER" }, loadouts = { TANKER = { 14795 } } },                           -- Il-78 Midas
        [2178] = { roles = { "AEW" }, loadouts = { AEW = { 8042 } } },                                  -- Il-20M Coot A
        [4537] = { roles = { "ASW" }, loadouts = { ASW = { 23027, 23028 } } },                          -- Lynx Mk300 [Mk140]
        [4538] = { roles = { "ASW" }, loadouts = { ASW = { 23031 } } },                                 -- Lynx Mk300 [Mk130]

        -- --------------------- MOROCCO AIRCRAFT -------------------------------
        [4913] = { -- F-16V Blk 70/72
            roles = { "CAP", "HVA_HUNTER", "ASUW", "SEAD", "STRIKE" },
            loadouts = {
                CAP        = { 16709 },
                HVA_HUNTER = { 16709 },
                ASUW       = { 36224 },        -- AGM-84L Harpoon II
                SEAD       = { 27695 },        -- AGM-88B HARM
                STRIKE     = { 36220, 16721 }, -- GBU-31 JDAM -> GBU-49/B GPS/LGB
            },
        },
        [8116] = { -- F-16CJ Blk 52+
            roles = { "CAP", "HVA_HUNTER", "SEAD", "ASUW", "STRIKE" },
            loadouts = {
                CAP        = { 16709 },
                HVA_HUNTER = { 16709 },
                SEAD       = { 27695 }, -- AGM-88B HARM
                ASUW       = { 36224 }, -- AGM-84L Harpoon II
                STRIKE     = { 36220 }, -- GBU-31 JDAM
            },
        },
        [3153] = { -- Mirage F.1EM IV ASTRAC
            roles = { "CAP", "ASUW", "STRIKE" },
            loadouts = {
                CAP    = { 16732 }, -- MICA EM
                ASUW   = { 32031 }, -- AM.39 Exocet
                STRIKE = { 16746 }, -- AASM Hammer
            },
        },
        [8118] = { -- F-5E Tiger III
            roles = { "CAP", "STRIKE" },
            loadouts = {
                CAP    = { 36217 }, -- Derby + Python 5
                STRIKE = { 36218 }, -- Delilah-AL
            },
        },
        [7061] = { roles = { "UCAV" }, isAttackHelo = true, maxRangeNM = 150, loadouts = { UCAV = { 15222 } } }, -- AH-64E
        [5402] = { roles = { "UCAV" }, isUcav = true, maxRangeNM = 70,  loadouts = { UCAV = { 25740 } } },       -- Bayraktar TB2 (LOS C-band datalink)
        [7993] = { roles = { "UCAV" }, isUcav = true, maxRangeNM = 180, loadouts = { UCAV = { 27952 } } },       -- Bayraktar Akinci
        [7616] = { roles = { "UCAV" }, isUcav = true, maxRangeNM = 180, loadouts = { UCAV = { 26100 } } },       -- Wing Loong II (MA)
        [2955] = { roles = { "AEW" }, loadouts = { AEW = { 15776 } } },                                 -- G550 SEMA
        [3680] = { roles = { "TANKER" }, loadouts = { TANKER = { 18284 } } },                           -- KC-130H
        [8338] = { roles = { "ASW" }, loadouts = { ASW = { 36630 } } },                                 -- Bell 412EPI ASW

        -- --------------------- NAVAL HULLS (ASuW / Sub Patrol) ----------------
        [3020] = { roles = { "SURFACE_ASUW", "SURFACE_PATROL", "ASW" }, maxRangeNM = 180 }, -- MEKO A-200AN (RBS-15 Mk3)
        [2812] = { roles = { "SURFACE_ASUW", "SURFACE_PATROL" }, maxRangeNM = 180 },        -- Pr.20382 Tigr (Kh-35U)
        [2976] = { roles = { "SURFACE_ASUW", "SURFACE_PATROL" }, maxRangeNM = 150 },        -- C28A Adhafer (C-802A)
        [4977] = { roles = { "SURFACE_ASUW", "SURFACE_PATROL" }, maxRangeNM = 150 },        -- Type 056A El Moutasadi (YJ-83)
        [1410] = { roles = { "SURFACE_ASUW", "SURFACE_PATROL" }, maxRangeNM = 180 },        -- Pr.1159T Koni II (Mourad Rais)
        [2843] = { roles = { "SURFACE_PATROL" }, maxRangeNM = 180 },                        -- Kalaat Beni Abbes LPD (ALG TF ALGER)
        [1412] = { roles = { "SURFACE_ASUW", "SURFACE_PATROL" }, maxRangeNM = 90 },         -- Pr.1234E Nanuchka II
        [3099] = { roles = { "SURFACE_ASUW", "SURFACE_PATROL" }, maxRangeNM = 95 },         -- Djebel Chenoua (C-802)
        [3029] = { roles = { "SURFACE_ASUW", "SURFACE_PATROL" }, maxRangeNM = 45 },         -- Pr.205ER Osa II (P-15U)
        [517]  = { roles = { "SUB_PATROL" }, maxRangeNM = 250 },                            -- Kilo Pr.636M
        [771]  = { roles = { "SUB_PATROL" }, maxRangeNM = 250 },                            -- Kilo Pr.636.3
        [148]  = { roles = { "SUB_PATROL" }, maxRangeNM = 150 },                            -- Kilo Pr.877EKM
        [2368] = { roles = { "SURFACE_ASUW", "ASW" }, maxRangeNM = 95 },                    -- FREMM Mohammed VI
        [2366] = { roles = { "SURFACE_ASUW" }, maxRangeNM = 95 },                           -- SIGMA 10513
        [2365] = { roles = { "SURFACE_ASUW" }, maxRangeNM = 95 },                           -- SIGMA 9813
        [2363] = { roles = { "SURFACE_PATROL", "SURFACE_ASUW" }, maxRangeNM = 25 },         -- Floreal
        [2558] = { roles = { "SURFACE_PATROL", "SURFACE_ASUW" }, maxRangeNM = 25 },         -- Descubierta
        [4432] = { roles = { "SURFACE_PATROL", "SURFACE_ASUW" }, maxRangeNM = 30 },         -- Avante 1800
        [2561] = { roles = { "SURFACE_PATROL" }, maxRangeNM = 15 },                         -- OPV-70
        [2560] = { roles = { "SURFACE_PATROL" }, maxRangeNM = 15 },                         -- OPV-64
        [2562] = { roles = { "SURFACE_PATROL" }, maxRangeNM = 15 },                         -- Osprey 55
        [4029] = { roles = { "SURFACE_PATROL" }, maxRangeNM = 10 },                         -- Rodman 101

        -- --------------------- GROUND / COASTAL FIRE BATTERIES ----------------
        [4835] = { roles = { "COASTAL_ASUW" }, maxRangeNM = 155 }, -- CM-302 (YJ-12B)
    },

    -- Per-Side Independent Automation Profiles
    Sides                        = {
        ["Algeria"] = {
            Enabled                      = true,
            -- Mission names created in CMO Editor whose parked aircraft OMG may reclaim after wave completion
            RecyclableMissions           = {
                -- TODO: Add handcrafted opening-wave Editor strike mission names here so surviving parked jets return to OMG's pool
                -- "ALG OPENING STRIKE 1",
            },
            AutoRecycleEmptyStrikes      = true, -- Automatically reclaim parked aircraft from Strike missions with 0 targets
            ProtectedMissions            = {     -- Missions OMG will never drain or modify (escalation-managed)
                "ALG HQ-9B STRIKE",
                "ALG BASE STRIKE 1",
                "ALG ART STRIKE 1",
                "ALG ART STRIKE 2",
                "ALG ART STRIKE 3",
                "ALG NAVAL STRIKE 1",
                "ALG NAVAL STRIKE 2",
                "ALG NAVAL STRIKE 3",
                "ALG SUB STRIKE 1",
                "ALG SUB STRIKE 2",
                "ALG SUB STRIKE 3",
                "ALG SUB STRIKE 4",
            },
            ProtectedUnits               = {
                "474 Kalaat Béni Abbès", -- ALG TF ALGER amphibious flagship moored off Algiers
                "921 El Fatih",          -- ALG TF ALGER C28A escort
                "901 Mourad Rais",       -- ALG TF ALGER Koni II escort
                -- Uncomment below if reserving the fast-tracked Pr.636.3 Kalibr boats for scripted strikes only:
                -- "033 Tassili",
                -- "034 Aurès",
            },
            MaxConcurrentDynamicMissions = 5,
            MaxContactAgeSec             = 900,

            -- Standing Missions (created by author in CMO Editor; OMG refills losses automatically)
            StandingMissions             = {
                -- Air CAP & Intercept
                { mission = "ALG TAFRAOUTE CAP",      roles = { "CAP", "HVA_HUNTER" },            minUnits = 4,  targetUnits = 6,  allowRearm = true },
                { mission = "ALG STRAIT CAP",         roles = { "CAP", "HVA_HUNTER" },            minUnits = 4,  targetUnits = 6,  allowRearm = true },
                { mission = "ALG GUERCIF CAP",        roles = { "CAP" },                          minUnits = 4,  targetUnits = 6,  allowRearm = true },
                { mission = "ALG ALGIERS CAP",        roles = { "CAP" },                          minUnits = 4,  targetUnits = 6,  allowRearm = true },
                { mission = "ALG JIJEL CAP",          roles = { "CAP" },                          minUnits = 4,  targetUnits = 6,  allowRearm = true },
                { mission = "ALG MERZOUGA CAP",       roles = { "CAP" },                          minUnits = 4,  targetUnits = 6,  allowRearm = true },
                { mission = "ALG INTERCEPT",          roles = { "CAP", "HVA_HUNTER" },            minUnits = 16, targetUnits = 26, allowRearm = true },
                -- SEAD & Enablers
                { mission = "ALG SEAD PATROL",        roles = { "SEAD" },                         minUnits = 6,  targetUnits = 10, allowRearm = true },
                { mission = "ALG STRAIT SEAD PATROL", roles = { "SEAD" },                         minUnits = 8,  targetUnits = 12, allowRearm = true },
                { mission = "ALG ELINT",              roles = { "AEW" },                          minUnits = 1,  targetUnits = 2,  allowRearm = false },
                { mission = "ALG REF",                roles = { "TANKER" },                       minUnits = 4,  targetUnits = 6,  allowRearm = false },
                -- Submarines & Surface Task Forces (matches Editor mission spelling verbatim)
                { mission = "ALG SUB PATROL 1",       roles = { "SUB_PATROL" },                   minUnits = 1,  targetUnits = 2,  allowRearm = false, maxRangeNM = 250 },
                { mission = "ALG SUB PATROL 2",       roles = { "SUB_PATROL" },                   minUnits = 1,  targetUnits = 2,  allowRearm = false, maxRangeNM = 250 },
                { mission = "ALG SUB PATROL 3",       roles = { "SUB_PATROL" },                   minUnits = 1,  targetUnits = 2,  allowRearm = false, maxRangeNM = 250 },
                { mission = "ALG SUB PATROL 4",       roles = { "SUB_PATROL" },                   minUnits = 1,  targetUnits = 2,  allowRearm = false, maxRangeNM = 250 },
                { mission = "ALG ALBOREAN SEA PATROL", roles = { "SURFACE_PATROL", "SURFACE_ASUW" }, minUnits = 6, targetUnits = 8, allowRearm = false, maxRangeNM = 250 },
            },

            -- Reactive Strikes & Intercepts driven by detected hostile contacts
            Reactions                    = {
                NAVAL_TF = {
                    enabled                       = true,
                    minClassLevel                 = 2,
                    minPackageSize                = 4,
                    maxPackageSize                = 8,
                    allowRearm                    = true,
                    seadEscortCount               = 2,
                    cooldownMinutes               = 60,
                    maxDistanceNM                 = 450,
                    commitInRangeSurfaceUnits     = true,
                    commitInRangeCoastalBatteries = true,
                    surfaceMaxRangeNM             = 180,
                    coastalBatteryRangeNM         = 155,
                },
                HVA_AIR = {
                    enabled         = true,
                    minClassLevel   = 2,
                    minPackageSize  = 2,
                    maxPackageSize  = 4,
                    allowRearm      = true,
                    cooldownMinutes = 45,
                    maxDistanceNM   = 500,
                },
                GROUND_STRIKE = {
                    enabled                = true,
                    minClassLevel          = 2,
                    minPackageSize         = 2,
                    maxPackageSize         = 6,
                    allowRearm             = true,
                    cooldownMinutes        = 60,
                    maxDistanceNM          = 350,
                    preferArtilleryAndUCAV = true,
                    artilleryMaxRangeNM    = 180, -- Iskander-E / WS-2D / BM-30
                },
                SUB_CONTACT = {
                    enabled         = true,
                    minClassLevel   = 2,
                    minPackageSize  = 1,
                    maxPackageSize  = 2,
                    allowRearm      = false,
                    cooldownMinutes = 45,
                    maxDistanceNM   = 200,
                    searchRadiusNM  = 12,
                },
            },

            -- Pillar 3: Follow-on waves when idle strike/UCAV pools remain unassigned
            ProactiveWaves               = {
                enabled         = true,
                cooldownMinutes = 90,
                minPackageSize  = 4,
                maxPackageSize  = 6,
                maxDistanceNM   = 500,
                allowRearm      = true,
                roles           = { "UCAV", "STRIKE" },
                fallbackTargets = {
                    -- TODO: Optional static target unit names or GUIDs for follow-on harassment waves when no live uncovered contacts exist
                    -- "Target Unit Name or GUID",
                },
            },
        },

        ["Morocco"] = {
            Enabled                      = true,
            RecyclableMissions           = {
                -- TODO: Add handcrafted opening-wave Editor strike mission names here so surviving parked jets return to OMG's pool
                -- "MOR OPENING STRIKE 1",
            },
            AutoRecycleEmptyStrikes      = true,
            ProtectedMissions            = { -- Escalation-managed missions (never drain)
                "MOR ART STRIKE 1",
                "MOR ART STRIKE 2",
                "MOR ART STRIKE 3",
                "MOR NAVAL STRIKE 1",
                "MOR NAVAL STRIKE 2",
                "MOR NAVAL STRIKE 3",
                "MOR APACHE PATROL",
            },
            ProtectedUnits               = {
                "F-615 Allal Ben Abdellah", -- Crippled in Oct 12-13 Kalibr strike, limping into Ksar Sghir
                "F-501 Lt-Col Errahmani",   -- MOR FF GROUP: scripted transit from NCOAST to Casablanca
                "F-612 Hassan II",          -- MOR FF GROUP: scripted transit from NCOAST to Casablanca
            },
            MaxConcurrentDynamicMissions = 3,
            MaxContactAgeSec             = 900,
            StandingMissions             = {
                { mission = "MOR NCAP",      roles = { "CAP", "HVA_HUNTER" }, minUnits = 4, targetUnits = 6, allowRearm = true },
                { mission = "MOR MCAP",      roles = { "CAP" },               minUnits = 4, targetUnits = 6, allowRearm = true },
                { mission = "MOR SCAP",      roles = { "CAP" },               minUnits = 2, targetUnits = 4, allowRearm = true },
                { mission = "MOR INTERCEPT", roles = { "CAP", "HVA_HUNTER" }, minUnits = 4, targetUnits = 6, allowRearm = true },
                { mission = "MOR ELINT",     roles = { "AEW" },               minUnits = 1, targetUnits = 2, allowRearm = false },
                { mission = "MOR REF",       roles = { "TANKER" },            minUnits = 1, targetUnits = 2, allowRearm = false },
                { mission = "MOR NCOAST",    roles = { "SURFACE_PATROL" },    minUnits = 2, targetUnits = 3, allowRearm = false, maxRangeNM = 180 },
                { mission = "MOR WCOAST",    roles = { "SURFACE_PATROL" },    minUnits = 3, targetUnits = 4, allowRearm = false, maxRangeNM = 200 },
                { mission = "MOR STRAIT",    roles = { "SURFACE_PATROL" },    minUnits = 2, targetUnits = 3, allowRearm = false, maxRangeNM = 120 },
            },

            Reactions                    = {
                NAVAL_TF = {
                    enabled                       = true,
                    minClassLevel                 = 2,
                    minPackageSize                = 2,
                    maxPackageSize                = 4,
                    allowRearm                    = true,
                    seadEscortCount               = 0,
                    cooldownMinutes               = 60,
                    maxDistanceNM                 = 350,
                    commitInRangeSurfaceUnits     = true,
                    commitInRangeCoastalBatteries = false,
                    surfaceMaxRangeNM             = 95,
                    coastalBatteryRangeNM         = 0,
                },
                HVA_AIR = {
                    enabled         = true,
                    minClassLevel   = 2,
                    minPackageSize  = 2,
                    maxPackageSize  = 2,
                    allowRearm      = true,
                    cooldownMinutes = 45,
                    maxDistanceNM   = 400,
                },
                GROUND_STRIKE = {
                    enabled                = true,
                    minClassLevel          = 2,
                    minPackageSize         = 2,
                    maxPackageSize         = 4,
                    allowRearm             = true,
                    cooldownMinutes        = 60,
                    maxDistanceNM          = 300,
                    preferArtilleryAndUCAV = true,
                    artilleryMaxRangeNM    = 160, -- HIMARS / PULS
                },
                SUB_CONTACT = {
                    enabled         = true,
                    minClassLevel   = 2,
                    minPackageSize  = 1,
                    maxPackageSize  = 2,
                    allowRearm      = false,
                    cooldownMinutes = 45,
                    maxDistanceNM   = 150,
                    searchRadiusNM  = 12,
                },
            },

            ProactiveWaves               = {
                enabled         = true,
                cooldownMinutes = 90,
                minPackageSize  = 2,
                maxPackageSize  = 4,
                maxDistanceNM   = 450,
                allowRearm      = true,
                roles           = { "UCAV", "STRIKE" },
                fallbackTargets = {
                    -- TODO: Optional static target unit names or GUIDs for follow-on harassment waves when no live uncovered contacts exist
                    -- "Target Unit Name or GUID",
                },
            },
        },
    },
}

-- ==============================================================================
-- 2. SANDBOX-SAFE HELPERS & GEOMETRY
-- ==============================================================================
---@param obj any
---@param fieldName string
---@param fallback any
local function SafeField(obj, fieldName, fallback)
    if obj == nil then return fallback end
    local ok, val = pcall(function() return obj[fieldName] end)
    if ok and val ~= nil and val ~= "" then
        return val
    end
    return fallback
end

local function ParseBoolKey(key)
    local ok, val = pcall(ScenEdit_GetKeyValue, key)
    if not ok or val == nil or val == "" then return nil end
    local s = tostring(val):lower()
    if s == "true" or s == "1" or s == "yes" then return true end
    if s == "false" or s == "0" or s == "no" then return false end
    return nil
end

local function IsDevMode()
    local own = ParseBoolKey(OMG_CONFIG.DevModeKey)
    if own ~= nil then return own end
    local shared = ParseBoolKey("DEV_MODE")
    if shared ~= nil then return shared end
    return ParseBoolKey("NSAP_DEV_MODE") == true
end

local function Log(msg, isImportant)
    if isImportant or OMG_CONFIG.VerboseLog or IsDevMode() then
        print("[OMG " .. OMG.VERSION .. "] " .. tostring(msg))
    end
end

local function SafeUnitsBy(sideObj, domain)
    local list = {}
    if sideObj == nil then return list end
    local ok3, res3 = pcall(function() return sideObj:unitsBy(domain, nil, nil) end)
    if ok3 and type(res3) == "table" then return res3 end
    local ok1, res1 = pcall(function() return sideObj:unitsBy(domain) end)
    if ok1 and type(res1) == "table" then list = res1 end
    return list
end

local function NowEpoch()
    return tonumber(ScenEdit_CurrentTime()) or 0
end

local atan2 = SafeField(math, "atan2", nil) or math.atan

local function DistNM(lat1, lon1, lat2, lon2)
    if not (lat1 and lon1 and lat2 and lon2) then return 99999 end
    local rLat1, rLon1 = math.rad(lat1), math.rad(lon1)
    local rLat2, rLon2 = math.rad(lat2), math.rad(lon2)
    local dLat = rLat2 - rLat1
    local dLon = rLon2 - rLon1
    local a = math.sin(dLat / 2) ^ 2 + math.cos(rLat1) * math.cos(rLat2) * (math.sin(dLon / 2) ^ 2)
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
    return math.deg(lat2), math.deg(lon2)
end

local function TableToSet(tbl)
    local s = {}
    if type(tbl) == "table" then
        for _, v in ipairs(tbl) do s[tostring(v)] = true end
    end
    return s
end

local function SanitizeTag(str)
    local cleaned = tostring(str or "SIDE"):upper():gsub("[^A-Z0-9]", "")
    if #cleaned > 6 then cleaned = cleaned:sub(1, 6) end
    if cleaned == "" then cleaned = "SIDE" end
    return cleaned
end

local function IsHVADetected(c)
    local dbid = tonumber(SafeField(c, "actualunitdbid", 0)) or 0
    if dbid > 0 and OMG_CONFIG.HVADbids[dbid] then return true end
    local text = (tostring(SafeField(c, "name", "")) .. " " .. tostring(SafeField(c, "type_description", ""))):lower()
    for _, kw in ipairs(OMG_CONFIG.HVAKeywords) do
        if text:find(kw, 1, true) then return true end
    end
    return false
end

local function IsAircraftReadyNow(u)
    local cond = tostring(SafeField(u, "condition", "")):lower()
    local rtV = tonumber(SafeField(u, "readytime_v", nil))
    local rt = tostring(SafeField(u, "readytime", "")):lower()
    return (cond == "ready" or (rtV ~= nil and rtV <= 0) or rt == "0" or rt == "00:00:00" or rt == "ready")
end

local function IsAircraftParked(u)
    local host = SafeField(u, "hostFacility", nil)
    local isOp = SafeField(u, "isOperating", nil)
    if host == nil and isOp ~= false then return false end
    local cond = tostring(SafeField(u, "condition", "")):lower()
    local state = tostring(SafeField(u, "unitstate", "")):lower()
    if cond == "airborne" or cond == "maintenance" then return false end
    if state == "inflight" or state == "rtb" or state == "takingoff" then return false end
    return true
end

local function GetDamagePercent(u)
    local dmg = SafeField(u, "damage", nil)
    if type(dmg) ~= "table" then return 0 end
    local pctNow = tonumber(SafeField(dmg, "dp_percent_now", nil))
    if pctNow then return pctNow end
    local startdp = tonumber(SafeField(dmg, "startdp", 0)) or 0
    local dp = tonumber(SafeField(dmg, "dp", 0)) or 0
    if startdp <= 0 then return 0 end
    return (dp / startdp) * 100
end

local function FormatPackageSummary(pkg)
    if type(pkg) ~= "table" or #pkg == 0 then return "0 units" end
    local byBase = {}
    local order = {}
    local names = {}
    for _, rec in ipairs(pkg) do
        local bName = (rec.baseName and rec.baseName ~= "") and rec.baseName or "?"
        if not byBase[bName] then
            byBase[bName] = 0
            table.insert(order, bName)
        end
        byBase[bName] = byBase[bName] + 1
        if #names < 6 then
            table.insert(names, tostring(rec.name or "?"))
        end
    end
    local grpParts = {}
    for _, bName in ipairs(order) do
        table.insert(grpParts, string.format("%dx @ %s", byBase[bName], bName))
    end
    local summary = table.concat(grpParts, ", ")
    if IsDevMode() and #names > 0 then
        local suffix = (#pkg > 6) and ", ..." or ""
        summary = summary .. " [" .. table.concat(names, ", ") .. suffix .. "]"
    end
    return summary
end

local function LeadDistanceStr(pkg, tLat, tLon)
    if type(pkg) ~= "table" or #pkg == 0 or not (tLat and tLon) then return "? NM" end
    local r = pkg[1]
    if r and r.lat and r.lon then
        return string.format("~%.0f NM", DistNM(r.lat, r.lon, tLat, tLon))
    end
    return "? NM"
end

-- ==============================================================================
-- 3. KVS STATE PERSISTENCE (Save/Load Resilient)
-- ==============================================================================
local function SplitStr(str, sep)
    local out = {}
    if not str or str == "" then return out end
    local pat = string.format("([^%s]+)", sep)
    for token in string.gmatch(str, pat) do
        table.insert(out, token)
    end
    return out
end

local function LoadSideState(sideName)
    local state = {
        serial = 0,
        cooldowns = {},
        missions = {}, -- [missionName] = { name=..., kind=..., createdEpoch=..., rpNames={...} }
    }
    local raw = ScenEdit_GetKeyValue("OMG_STATE_" .. sideName)
    if type(raw) == "string" and raw ~= "" then
        local parts = SplitStr(raw, "\n")
        for _, line in ipairs(parts) do
            local cols = SplitStr(line, "|")
            if cols[1] == "SER" then
                state.serial = tonumber(cols[2]) or 0
            elseif cols[1] == "CD" and cols[2] then
                state.cooldowns[cols[2]] = tonumber(cols[3]) or 0
            elseif cols[1] == "MSN" and cols[2] then
                local rps = (cols[5] and cols[5] ~= "-") and SplitStr(cols[5], ",") or {}
                state.missions[cols[2]] = {
                    name         = cols[2],
                    kind         = cols[3] or "UNKNOWN",
                    createdEpoch = tonumber(cols[4]) or 0,
                    rpNames      = rps,
                    lastLat      = tonumber(cols[6]),
                    lastLon      = tonumber(cols[7]),
                    stallTicks   = tonumber(cols[8]) or 0,
                }
            end
        end
    end

    -- Reconcile with live scenario missions prefixed OMG_<SIDE>_
    local prefix = "OMG_" .. SanitizeTag(sideName) .. "_"
    local okM, liveMissions = pcall(ScenEdit_GetMissions, sideName)
    if okM and type(liveMissions) == "table" then
        local liveMap = {}
        for _, m in ipairs(liveMissions) do
            local mName = tostring(SafeField(m, "name", ""))
            liveMap[mName] = true
            if mName:sub(1, #prefix) == prefix and not state.missions[mName] then
                state.missions[mName] = {
                    name         = mName,
                    kind         = "REHYDRATED",
                    createdEpoch = NowEpoch(),
                    rpNames      = {},
                }
            end
        end
        for mName, _ in pairs(state.missions) do
            if not liveMap[mName] then
                state.missions[mName] = nil
            end
        end
    end
    return state
end

local function SaveSideState(sideName, state)
    local lines = { "SER|" .. tostring(state.serial or 0) }
    for kind, epoch in pairs(state.cooldowns or {}) do
        table.insert(lines, string.format("CD|%s|%d", tostring(kind), math.floor(tonumber(epoch) or 0)))
    end
    for mName, mInfo in pairs(state.missions or {}) do
        local rpStr = (#(mInfo.rpNames or {}) > 0) and table.concat(mInfo.rpNames, ",") or "-"
        local latStr = mInfo.lastLat and string.format("%.4f", mInfo.lastLat) or "-"
        local lonStr = mInfo.lastLon and string.format("%.4f", mInfo.lastLon) or "-"
        table.insert(lines, string.format(
            "MSN|%s|%s|%d|%s|%s|%s|%d",
            mName,
            tostring(mInfo.kind or "UNK"),
            math.floor(tonumber(mInfo.createdEpoch) or 0),
            rpStr,
            latStr,
            lonStr,
            math.floor(tonumber(mInfo.stallTicks) or 0)
        ))
    end
    ScenEdit_SetKeyValue("OMG_STATE_" .. sideName, table.concat(lines, "\n"))
end

-- ==============================================================================
-- 4. UNIT CLASSIFICATION & FALLBACK ROLE INFERENCE
-- ==============================================================================
local function InferFallbackRoles(domain, u)
    local cls = (tostring(SafeField(u, "classname", "")) .. " " .. tostring(SafeField(u, "category", "")) .. " " .. tostring(SafeField(u, "subtype", "")))
        :lower()
    if domain == "Aircraft" then
        if cls:find("tanker", 1, true) or cls:find("mrtt", 1, true) or cls:find("kc-", 1, true) or cls:find("il-78", 1, true) then
            return { "TANKER" }
        elseif cls:find("aew", 1, true) or cls:find("awacs", 1, true) or cls:find("elint", 1, true) then
            return { "AEW" }
        elseif cls:find("asw", 1, true) or cls:find("mpa", 1, true) or cls:find("seahawk", 1, true) or cls:find("lynx", 1, true) then
            return { "ASW" }
        elseif cls:find("ucav", 1, true) or cls:find("uav", 1, true) or cls:find("tb2", 1, true) or cls:find("akinci", 1, true) or cls:find("orion", 1, true) or cls:find("wing loong", 1, true) then
            return { "UCAV" }
        elseif cls:find("fighter", 1, true) or cls:find("interceptor", 1, true) or cls:find("multirole", 1, true) then
            return { "CAP", "STRIKE" }
        elseif cls:find("attack", 1, true) or cls:find("strike", 1, true) or cls:find("bomber", 1, true) then
            return { "STRIKE", "SEAD" }
        end
    elseif domain == "Ship" then
        if cls:find("frigate", 1, true) or cls:find("destroyer", 1, true) or cls:find("corvette", 1, true) or cls:find("missile", 1, true) then
            return { "SURFACE_ASUW" }
        end
    elseif domain == "Submarine" then
        if cls:find("ssk", 1, true) or cls:find("ssn", 1, true) or cls:find("attack", 1, true) then
            return { "SUB_PATROL" }
        end
    elseif domain == "Facility" then
        if cls:find("coastal", 1, true) or cls:find("ashm", 1, true) or cls:find("bastion", 1, true) or cls:find("yj-", 1, true) or cls:find("nsm", 1, true) then
            return { "COASTAL_ASUW" }
        elseif cls:find("iskander", 1, true) or cls:find("himars", 1, true) or cls:find("puls", 1, true) or cls:find("mlrs", 1, true) or cls:find("ssm", 1, true) or cls:find("geran", 1, true) or cls:find("smerch", 1, true) or cls:find("ws-", 1, true) then
            return { "ARTY_SSM" }
        end
    end
    return {}
end

local function ResolveUnitRoles(domain, u)
    local dbid = tonumber(SafeField(u, "dbid", 0)) or 0
    local cat = OMG_CONFIG.RoleCatalog[dbid]
    if cat and type(cat.roles) == "table" then
        return cat.roles, cat
    end
    return InferFallbackRoles(domain, u), nil
end

-- ==============================================================================
-- 5. MISSION CLEANUP & POOL RECYCLING
-- ==============================================================================
local function DeleteDynamicMission(sideName, mName, mInfo, state)
    local okM, mObj = pcall(ScenEdit_GetMission, sideName, mName)
    if okM and mObj ~= nil then
        local ulist = SafeField(mObj, "unitlist", {})
        if type(ulist) == "table" then
            for _, uGuid in ipairs(ulist) do
                pcall(ScenEdit_AssignUnitToMission, uGuid, nil)
            end
        end
        pcall(ScenEdit_DeleteMission, sideName, mName)
    end
    if mInfo and type(mInfo.rpNames) == "table" then
        for _, rpName in ipairs(mInfo.rpNames) do
            if rpName ~= "-" and rpName ~= "" then
                pcall(ScenEdit_DeleteReferencePoint, { side = sideName, name = rpName })
            end
        end
    end
    state.missions[mName] = nil
end

local function CleanupAndRecycle(sideName, sideCfg, state)
    local now = NowEpoch()
    local maxLifeSec = (OMG_CONFIG.DefaultMaxMissionLifetimeMin or 180) * 60
    local hardLifeSec = (OMG_CONFIG.DefaultHardExpiryMin or 360) * 60
    local recyclableSet = TableToSet(sideCfg.RecyclableMissions)
    local protectedSet = TableToSet(sideCfg.ProtectedMissions)
    local standingSet = {}
    for _, rule in ipairs(sideCfg.StandingMissions or {}) do
        if rule.mission then standingSet[rule.mission] = true end
    end

    local okM, missions = pcall(ScenEdit_GetMissions, sideName)
    if not okM or type(missions) ~= "table" then return end

    for _, m in ipairs(missions) do
        local mName = tostring(SafeField(m, "name", ""))
        local ulist = SafeField(m, "unitlist", {})
        local tlist = SafeField(m, "targetlist", {})
        local mTypeS = tostring(SafeField(m, "typeS", SafeField(m, "type", ""))):lower()
        local sm = SafeField(m, "strikemission", nil)
        local isStrike = (mTypeS == "strike" or sm ~= nil)
        local st = tostring(SafeField(m, "subtype", SafeField(sm, "type", ""))):lower()
        local isAirIntercept = (st == "air" or st == "0" or st:find("intercept", 1, true) ~= nil or mName:lower():find("intercept", 1, true) ~= nil)
        local nUnits = (type(ulist) == "table") and #ulist or 0
        local nTargets = (type(tlist) == "table") and #tlist or 0

        local dynInfo = state.missions[mName]
        if dynInfo ~= nil then
            local ageSec = math.max(0, now - (dynInfo.createdEpoch or now))
            local airborneAircraft = {}
            local parkedAircraft = {}
            local readyParkedGuids = {}
            local readyParkedCount = 0

            if type(ulist) == "table" then
                for _, uGuid in ipairs(ulist) do
                    local okU, u = pcall(ScenEdit_GetUnit, { guid = uGuid })
                    if okU and u ~= nil and tostring(SafeField(u, "type", "")) == "Aircraft" then
                        if IsAircraftParked(u) then
                            table.insert(parkedAircraft, uGuid)
                            if IsAircraftReadyNow(u) then
                                readyParkedCount = readyParkedCount + 1
                                table.insert(readyParkedGuids, uGuid)
                            end
                        else
                            table.insert(airborneAircraft, {
                                guid  = uGuid,
                                name  = tostring(SafeField(u, "name", uGuid)),
                                lat   = tonumber(SafeField(u, "latitude", nil)),
                                lon   = tonumber(SafeField(u, "longitude", nil)),
                                state = tostring(SafeField(u, "unitstate", "")):lower(),
                            })
                        end
                    end
                end
            end

            local shouldRetire = false
            local forceRtb = false
            local retireReason = nil

            if ageSec >= hardLifeSec then
                shouldRetire = true
                retireReason = "HARD_EXPIRY"
            elseif nUnits == 0 then
                shouldRetire = true
                retireReason = "EMPTY"
            elseif isStrike and nTargets == 0 then
                shouldRetire = true
                retireReason = "NO_TARGETS"
            elseif ageSec >= maxLifeSec then
                shouldRetire = true
                retireReason = "MAX_LIFETIME"
            elseif isStrike then
                if ageSec >= (OMG_CONFIG.StalledParkedMin or 45) * 60
                    and #airborneAircraft == 0 and readyParkedCount > 0
                then
                    shouldRetire = true
                    retireReason = "STALLED_PARKED"
                elseif #airborneAircraft > 0 then
                    -- Release any ready aircraft still stuck on the ground after StalledParkedMin
                    -- (e.g. mixed-base strike flightplan error) without aborting airborne wingmen
                    if ageSec >= (OMG_CONFIG.StalledParkedMin or 45) * 60 and #readyParkedGuids > 0 then
                        local released = 0
                        for _, pGuid in ipairs(readyParkedGuids) do
                            if pcall(ScenEdit_AssignUnitToMission, pGuid, nil) then
                                released = released + 1
                            end
                        end
                        if released > 0 then
                            Log(string.format("%s: Released %d stalled parked aircraft from active '%s' back to Idle Pool",
                                sideName, released, mName), true)
                        end
                    end
                    local lead = airborneAircraft[1]
                    if lead.lat and lead.lon then
                        local movedNM = nil
                        if dynInfo.lastLat and dynInfo.lastLon then
                            movedNM = DistNM(dynInfo.lastLat, dynInfo.lastLon, lead.lat, lead.lon)
                            if movedNM < (OMG_CONFIG.StalledOrbitRadiusNM or 8) then
                                dynInfo.stallTicks = (dynInfo.stallTicks or 0) + 1
                            else
                                dynInfo.stallTicks = 0
                            end
                        end
                        dynInfo.lastLat = lead.lat
                        dynInfo.lastLon = lead.lon
                        if (dynInfo.stallTicks or 0) >= (OMG_CONFIG.StalledOrbitTicks or 2) then
                            shouldRetire = true
                            forceRtb = true
                            retireReason = string.format("STALLED_ORBIT (%.1f NM over %d ticks)",
                                movedNM or 0, dynInfo.stallTicks)
                        end
                    end
                end
            end

            if shouldRetire then
                if #airborneAircraft > 0 and ageSec < hardLifeSec then
                    -- Deactivate mission and unassign already-parked units back to Idle Pool
                    pcall(ScenEdit_SetMission, sideName, mName, { isactive = false })
                    for _, pGuid in ipairs(parkedAircraft) do
                        pcall(ScenEdit_AssignUnitToMission, pGuid, nil)
                    end
                    if forceRtb or ageSec >= maxLifeSec then
                        local recalled = 0
                        for _, ac in ipairs(airborneAircraft) do
                            if ac.state ~= "rtb" then
                                local okRtb = pcall(ScenEdit_SetUnit, { guid = ac.guid, rtb = true })
                                if okRtb then recalled = recalled + 1 end
                            end
                        end
                        if recalled > 0 then
                            Log(string.format("%s: Recalling '%s' (%s) — ordered %d aircraft RTB",
                                sideName, mName, tostring(retireReason or "EXPIRED"), recalled), true)
                        end
                    end
                else
                    DeleteDynamicMission(sideName, mName, dynInfo, state)
                    Log(string.format("%s: Cleaned up finished mission '%s'%s",
                        sideName, mName, retireReason and (" [" .. retireReason .. "]") or ""), false)
                end
            end
        elseif not protectedSet[mName] and not standingSet[mName] then
            -- Recycle completed author initial/opening missions back into the Idle Pool
            local shouldRecycle = recyclableSet[mName] or
                (sideCfg.AutoRecycleEmptyStrikes and isStrike and (not isAirIntercept) and nTargets == 0)
            if shouldRecycle and type(ulist) == "table" and nUnits > 0 then
                for _, uGuid in ipairs(ulist) do
                    local okU, u = pcall(ScenEdit_GetUnit, { guid = uGuid })
                    if okU and u ~= nil and tostring(SafeField(u, "type", "")) == "Aircraft" and IsAircraftParked(u) then
                        local okUn = pcall(ScenEdit_AssignUnitToMission, uGuid, nil)
                        if okUn then
                            Log(string.format("%s: Recycled '%s' from '%s' to Idle Pool",
                                sideName, tostring(SafeField(u, "name", uGuid)), mName), false)
                        end
                    end
                end
            end
        end
    end
end

-- ==============================================================================
-- 6. FORCE INVENTORY & REALISTIC UNIT DRAFTING
-- ==============================================================================
local function BuildSideInventory(sideName, sideObj, sideCfg)
    local inv = {
        idleByRole     = {},
        idleByGroup    = {}, -- [groupName] = { record, ... } for intact naval Task Force cohesion
        assignedCount  = {}, -- [missionName] = count
        coveredTargets = {}, -- [targetGuid] = true
        coveredPoints  = {}, -- { lat=..., lon=... }
        protectedUnits = TableToSet(sideCfg.ProtectedUnits),
        protectedMsns  = TableToSet(sideCfg.ProtectedMissions),
        hasTankers     = false,
        allActiveMsns  = {},
    }

    local okM, missions = pcall(ScenEdit_GetMissions, sideName)
    if okM and type(missions) == "table" then
        for _, m in ipairs(missions) do
            local mName = tostring(SafeField(m, "name", ""))
            inv.allActiveMsns[mName] = m
            inv.assignedCount[mName] = 0
            local tlist = SafeField(m, "targetlist", {})
            if type(tlist) == "table" then
                for _, tGuid in ipairs(tlist) do
                    inv.coveredTargets[tostring(tGuid)] = true
                end
            end
            local mLower = mName:lower()
            if tostring(SafeField(m, "typeS", "")):lower() == "support" and (mLower:find("tanker", 1, true) or mLower:find("ref", 1, true)) then
                local ul = SafeField(m, "unitlist", {})
                if type(ul) == "table" and #ul > 0 then inv.hasTankers = true end
            end
        end
    end

    local function registerIdle(u, domain, roles, catEntry)
        local baseObj = SafeField(u, "base", nil) or SafeField(u, "hostFacility", nil)
        local baseName = baseObj and tostring(SafeField(baseObj, "name", "")) or tostring(SafeField(u, "name", ""))
        local groupObj = (domain == "Ship") and SafeField(u, "group", nil) or nil
        local groupName = (groupObj ~= nil) and tostring(SafeField(groupObj, "name", "")) or ""
        local record = {
            u         = u,
            guid      = tostring(u.guid),
            name      = tostring(SafeField(u, "name", "?")),
            dbid      = tonumber(SafeField(u, "dbid", 0)) or 0,
            domain    = domain,
            groupName = groupName,
            lat       = tonumber(SafeField(u, "latitude", nil)),
            lon       = tonumber(SafeField(u, "longitude", nil)),
            baseName  = baseName,
            loadoutId = tonumber(SafeField(u, "loadoutdbid", 0)) or 0,
            isReady   = (domain == "Aircraft") and IsAircraftReadyNow(u) or true,
            catEntry  = catEntry,
            drafted   = false,
        }
        for _, role in ipairs(roles) do
            inv.idleByRole[role] = inv.idleByRole[role] or {}
            table.insert(inv.idleByRole[role], record)
        end
        if domain == "Ship" and groupName ~= "" then
            inv.idleByGroup[groupName] = inv.idleByGroup[groupName] or {}
            table.insert(inv.idleByGroup[groupName], record)
        end
    end

    for _, domain in ipairs({ "Aircraft", "Ship", "Submarine", "Facility" }) do
        local descs = SafeUnitsBy(sideObj, domain)
        for _, desc in ipairs(descs) do
            local okU, u = pcall(ScenEdit_GetUnit, { guid = desc.guid })
            if okU and u ~= nil then
                local uName = tostring(SafeField(u, "name", desc.name or ""))
                local mObj = SafeField(u, "mission", nil)
                local mName = (mObj ~= nil) and tostring(SafeField(mObj, "name", "")) or ""

                if mName ~= "" then
                    inv.assignedCount[mName] = (inv.assignedCount[mName] or 0) + 1
                elseif not inv.protectedUnits[uName] and GetDamagePercent(u) < OMG_CONFIG.MaxDamagePercentToTask then
                    -- Ignore hosted small boats/ROVs/non-combat buildings
                    local canTask = true
                    if domain == "Aircraft" then
                        canTask = IsAircraftParked(u)
                    elseif domain == "Ship" or domain == "Submarine" then
                        canTask = (SafeField(u, "hostFacility", nil) == nil)
                            and (SafeField(u, "isOperating", true) ~= false)
                    end
                    if canTask then
                        local roles, catEntry = ResolveUnitRoles(domain, u)
                        if #roles > 0 then
                            registerIdle(u, domain, roles, catEntry)
                        end
                    end
                end
            end
        end
    end
    return inv
end

local function LoadoutMatchesRole(rec, role)
    if rec.domain ~= "Aircraft" then return true end
    local cat = rec.catEntry
    if not cat or not cat.loadouts or not cat.loadouts[role] then
        -- Unregistered fallback: already-ready aircraft with weapons can serve
        return (rec.loadoutId ~= 0 and rec.loadoutId ~= 3 and rec.loadoutId ~= 4)
    end
    for _, lid in ipairs(cat.loadouts[role]) do
        if rec.loadoutId == lid then return true end
    end
    return false
end

local function TrySwapToRoleLoadout(rec, role)
    if rec.domain ~= "Aircraft" then return true end
    local cat = rec.catEntry
    if not cat or not cat.loadouts or not cat.loadouts[role] then return false end
    for _, lid in ipairs(cat.loadouts[role]) do
        local ok, changed = pcall(ScenEdit_SetLoadout, {
            unitname        = rec.guid,
            LoadoutID       = lid,
            IgnoreMagazines = false,
            -- Intentionally omit TimeToReady_Minutes so CMO enforces realistic DB3K TTR
        })
        if ok and changed then
            rec.loadoutId = lid
            rec.isReady = false
            return true
        end
    end
    return false
end

local function IsUcavRecord(rec)
    if rec == nil then return false end
    if rec.catEntry ~= nil and (rec.catEntry.isUcav == true or rec.catEntry.isAttackHelo == true) then
        return true
    end
    local n = tostring(rec.name or ""):lower()
    return (n:find("ucav", 1, true) ~= nil or n:find("orion", 1, true) ~= nil
        or n:find("wing loong", 1, true) ~= nil or n:find("akinci", 1, true) ~= nil
        or n:find("tb2", 1, true) ~= nil or n:find("ch-4", 1, true) ~= nil or n:find("ch-5", 1, true) ~= nil)
end

-- Drafts between minPkg and maxPkg idle units for a role, strictly respecting readiness priority:
--   1. Parked Ready (readytime == 0) with matching loadout
--   2. Parked Readying with matching loadout (will launch once TTR reaches 0)
--   3. Parked Idle with different loadout (if allowRearm = true and mag has stores)
local function DraftUnitsForRole(inv, rolesList, minPkg, maxPkg, allowRearm, targetLat, targetLon, maxRangeNM,
                                 preferSameBase)
    local candidates = {}
    local seenGuid = {}

    for _, role in ipairs(rolesList) do
        for _, rec in ipairs(inv.idleByRole[role] or {}) do
            if not rec.drafted and not seenGuid[rec.guid] then
                seenGuid[rec.guid] = true
                local dNM = (targetLat and targetLon) and DistNM(rec.lat, rec.lon, targetLat, targetLon) or 0
                local effMaxRange = maxRangeNM
                if role == "UCAV" or IsUcavRecord(rec) then
                    effMaxRange = math.min(effMaxRange or 99999, OMG_CONFIG.UcavMaxRangeNM or 180)
                end
                local unitMaxRange = (rec.catEntry and rec.catEntry.maxRangeNM) or effMaxRange or 99999
                if (not effMaxRange or dNM <= effMaxRange) and dNM <= unitMaxRange then
                    local tier = nil
                    if LoadoutMatchesRole(rec, role) then
                        tier = rec.isReady and 1 or 2
                    elseif allowRearm and rec.catEntry and rec.catEntry.loadouts and rec.catEntry.loadouts[role] then
                        tier = 3
                    end
                    if tier then
                        table.insert(candidates, { rec = rec, role = role, tier = tier, dist = dNM })
                    end
                end
            end
        end
    end

    if #candidates < minPkg then return {} end

    -- Sort by: readiness tier (1 -> 2 -> 3), then distance ascending
    table.sort(candidates, function(a, b)
        if a.tier ~= b.tier then return a.tier < b.tier end
        if a.dist ~= b.dist then return a.dist < b.dist end
        return a.rec.name < b.rec.name
    end)

    -- If preferSameBase is true, check if a single airbase holds >= minPkg ready/readying/rearmable jets
    local ordered = candidates
    if preferSameBase and maxPkg > 1 then
        local byBase = {}
        for _, c in ipairs(candidates) do
            byBase[c.rec.baseName] = byBase[c.rec.baseName] or {}
            table.insert(byBase[c.rec.baseName], c)
        end
        local bestBase, bestList = nil, nil
        for bName, bList in pairs(byBase) do
            if #bList >= minPkg and (not bestList or #bList > #bestList) then
                bestBase, bestList = bName, bList
            end
        end
        if bestBase and bestList then
            local remainder = {}
            for _, c in ipairs(candidates) do
                if c.rec.baseName ~= bestBase then table.insert(remainder, c) end
            end
            ordered = {}
            for _, c in ipairs(bestList) do table.insert(ordered, c) end
            for _, c in ipairs(remainder) do table.insert(ordered, c) end
        end
    end

    local drafted = {}
    for _, cand in ipairs(ordered) do
        if #drafted >= maxPkg then break end
        if not cand.rec.drafted then
            if cand.rec.domain == "Ship" and cand.rec.groupName ~= ""
                and inv.idleByGroup and inv.idleByGroup[cand.rec.groupName]
            then
                -- Draft all idle ships in the Task Force together so naval groups are never split across missions
                for _, gRec in ipairs(inv.idleByGroup[cand.rec.groupName]) do
                    if not gRec.drafted then
                        gRec.drafted = true
                        table.insert(drafted, gRec)
                    end
                end
            else
                local ok = true
                if cand.tier == 3 then
                    ok = TrySwapToRoleLoadout(cand.rec, cand.role)
                end
                if ok then
                    cand.rec.drafted = true
                    table.insert(drafted, cand.rec)
                end
            end
        end
    end

    if #drafted < minPkg then
        for _, rec in ipairs(drafted) do rec.drafted = false end
        return {}
    end
    return drafted
end

-- ==============================================================================
-- 7. PILLAR 1: STANDING MISSION BACKFILL
-- ==============================================================================
local function RunStandingBackfill(sideName, sideCfg, inv)
    for _, rule in ipairs(sideCfg.StandingMissions or {}) do
        local mName = rule.mission
        if mName and inv.allActiveMsns[mName] ~= nil then
            local mObj = inv.allActiveMsns[mName]
            local curCount = inv.assignedCount[mName] or 0
            local minUnits = rule.minUnits or 1
            local targetUnits = rule.targetUnits or minUnits
            if curCount < minUnits then
                local needed = math.max(1, targetUnits - curCount)
                local mLat = tonumber(SafeField(mObj, "latitude", nil))
                local mLon = tonumber(SafeField(mObj, "longitude", nil))
                local drafted = DraftUnitsForRole(
                    inv, rule.roles or { "CAP" }, 1, needed,
                    (rule.allowRearm ~= false), mLat, mLon, rule.maxRangeNM, false
                )
                for _, rec in ipairs(drafted) do
                    local okA = pcall(ScenEdit_AssignUnitToMission, rec.guid, mName)
                    if okA then
                        inv.assignedCount[mName] = (inv.assignedCount[mName] or 0) + 1
                    end
                end
                if #drafted > 0 then
                    Log(string.format("%s: Backfilled +%d unit(s) into '%s' (now %d/%d)",
                        sideName, #drafted, mName, inv.assignedCount[mName], targetUnits), true)
                end
            end
        elseif mName then
            Log(string.format("%s: Standing mission '%s' not found in scenario (skipping)", sideName, mName), false)
        end
    end
end

-- ==============================================================================
-- 8. PILLAR 2: CONTACT-DRIVEN REACTIVE TASKING
-- ==============================================================================
-- Normalize CMO__Contact.type (ContactType strings like "Fixed Facility", "AirBase", "Surface",
-- "Subsurface", "Mobile") and numeric typed enum into OMG's internal domain buckets.
local function NormalizeContactCategory(rawType, typed)
    local s = tostring(rawType or ""):lower()
    if s ~= "" then
        if s:find("weapon", 1, true) or s:find("missile", 1, true)
            or s:find("torpedo", 1, true) or s:find("rocket", 1, true)
        then
            return "Weapon"
        elseif s:find("facility", 1, true) or s:find("mobile", 1, true)
            or s:find("land", 1, true) or s:find("base", 1, true)
            or s:find("airfield", 1, true) or s:find("installation", 1, true)
        then
            return "Facility"
        elseif s:find("subsurface", 1, true) or s:find("submarine", 1, true) then
            return "Submarine"
        elseif s:find("surface", 1, true) or s:find("ship", 1, true) then
            return "Ship"
        elseif s:find("air", 1, true) then
            return "Aircraft"
        end
    end

    local code = tonumber(typed)
    if code == 0 then return "Aircraft"
    elseif code == 1 then return "Weapon"
    elseif code == 2 then return "Ship"
    elseif code == 3 then return "Submarine"
    elseif code == 7 or code == 8 or code == 19 or code == 20 then return "Facility"
    end
    return "Unknown"
end

local function CollectUncoveredHostileContacts(sideName, maxAgeSec, inv)
    local okC, rawContacts = pcall(ScenEdit_GetContacts, sideName)
    if not okC or type(rawContacts) ~= "table" then return {} end

    local valid = {}
    for _, c in ipairs(rawContacts) do
        local posture = tostring(SafeField(c, "posture", ""))
        local age = tonumber(SafeField(c, "age", 99999)) or 99999
        local cGuid = tostring(SafeField(c, "guid", ""))
        local lat = tonumber(SafeField(c, "latitude", nil))
        local lon = tonumber(SafeField(c, "longitude", nil))
        local rawType = tostring(SafeField(c, "type", ""))
        local typed = tonumber(SafeField(c, "typed", -1))
        local normType = NormalizeContactCategory(rawType, typed)
        if posture == "H" and age <= maxAgeSec and cGuid ~= "" and lat and lon
            and normType ~= "Weapon" and not inv.coveredTargets[cGuid]
        then
            local cName = tostring(SafeField(c, "name", cGuid))
            local rawL  = rawType:lower()
            local nameL = cName:lower()
            local isBaseTarget = (typed == 19 or typed == 20)
                or (rawL:find("airbase", 1, true) ~= nil)
                or (rawL:find("naval base", 1, true) ~= nil)
                or (rawL:find("airfield", 1, true) ~= nil)
                or (nameL:find(" ab", 1, true) ~= nil)
                or (nameL:find("air base", 1, true) ~= nil)
                or (nameL:find("airfield", 1, true) ~= nil)
                or (nameL:find("naval base", 1, true) ~= nil)
                or (nameL:find("naval station", 1, true) ~= nil)
            local isSamOrRadar = (not isBaseTarget) and (
                rawL:find("radar", 1, true) ~= nil
                or rawL:find("sam", 1, true) ~= nil
                or nameL:find("sam", 1, true) ~= nil
                or nameL:find("radar", 1, true) ~= nil
                or nameL:find("s-300", 1, true) ~= nil
                or nameL:find("s-400", 1, true) ~= nil
                or nameL:find("s-350", 1, true) ~= nil
                or nameL:find("patriot", 1, true) ~= nil
                or nameL:find("hq-9", 1, true) ~= nil
                or nameL:find("hq-16", 1, true) ~= nil
                or nameL:find("buk", 1, true) ~= nil
                or nameL:find("pantsir", 1, true) ~= nil
                or nameL:find("tor-", 1, true) ~= nil
                or nameL:find("barak", 1, true) ~= nil
                or nameL:find("mica", 1, true) ~= nil
                or nameL:find("sky dragon", 1, true) ~= nil
                or nameL:find("hawk", 1, true) ~= nil
                or nameL:find("tunguska", 1, true) ~= nil
                or nameL:find("chaparral", 1, true) ~= nil
                or nameL:find("sa-", 1, true) ~= nil
            )
            table.insert(valid, {
                c              = c,
                guid           = cGuid,
                name           = cName,
                ctype          = normType,
                rawType        = rawType,
                isMobileGround = (rawL:find("mobile", 1, true) ~= nil),
                isBaseTarget   = isBaseTarget,
                isSamOrRadar   = isSamOrRadar,
                classLvl       = tonumber(SafeField(c, "classificationlevel", 0)) or 0,
                lat            = lat,
                lon            = lon,
                isHVA          = IsHVADetected(c),
            })
        end
    end
    return valid
end

local function ClusterContacts(contacts, radiusNM)
    local clusters = {}
    local used = {}
    for i, c in ipairs(contacts) do
        if not used[i] then
            used[i] = true
            local cl = { anchor = c, items = { c }, guids = { c.guid } }
            for j = i + 1, #contacts do
                if not used[j] and DistNM(c.lat, c.lon, contacts[j].lat, contacts[j].lon) <= radiusNM then
                    used[j] = true
                    table.insert(cl.items, contacts[j])
                    table.insert(cl.guids, contacts[j].guid)
                end
            end
            table.insert(clusters, cl)
        end
    end
    return clusters
end

local function CountDynamicMissions(state)
    local n = 0
    for _ in pairs(state.missions or {}) do n = n + 1 end
    return n
end

local function NextMissionName(sideName, state, tag)
    state.serial = (state.serial or 0) + 1
    return string.format("OMG_%s_%s_%02d", SanitizeTag(sideName), tag, state.serial)
end

local function IsOffCooldown(state, key, cooldownMin, now)
    local last = state.cooldowns[key] or 0
    return (now - last) >= ((cooldownMin or 30) * 60)
end

local function CreateStrikeAndAssign(sideName, state, inv, mName, kind, strikeSubtype, targetGuids, strikers, escorts)
    local okAdd, m = pcall(ScenEdit_AddMission, sideName, mName, "Strike", { type = strikeSubtype })
    if not okAdd or m == nil then return false end

    local opts = {
        StrikeOneTimeOnly   = true,
        StrikePreplan       = true,
        StrikeUseFlightSize = false,
        StrikeMax           = math.max(2, #strikers),
    }
    if inv.hasTankers then opts.TankerUsage = 0 end
    pcall(ScenEdit_SetMission, sideName, mName, opts)
    pcall(ScenEdit_AssignUnitAsTarget, targetGuids, mName)

    for _, rec in ipairs(strikers) do
        pcall(ScenEdit_AssignUnitToMission, rec.guid, mName, false)
    end
    for _, rec in ipairs(escorts or {}) do
        pcall(ScenEdit_AssignUnitToMission, rec.guid, mName, true)
    end

    for _, g in ipairs(targetGuids) do inv.coveredTargets[g] = true end
    state.missions[mName] = { name = mName, kind = kind, createdEpoch = NowEpoch(), rpNames = {} }
    return true
end

local function CreateBoxRPs(sideName, prefix, lat, lon, radiusNM)
    local rpNames = {}
    local bearings = { 315, 45, 135, 225 }
    for idx, brg in ipairs(bearings) do
        local rLat, rLon = DestinationPoint(lat, lon, brg, radiusNM)
        local rpName = string.format("%s_RP%d", prefix, idx)
        local okRP = pcall(ScenEdit_AddReferencePoint, {
            side        = sideName,
            name        = rpName,
            latitude    = rLat,
            longitude   = rLon,
            highlighted = false,
        })
        if okRP then table.insert(rpNames, rpName) end
    end
    return rpNames
end

local function IsAttackHeloRecord(rec)
    return rec ~= nil and rec.catEntry ~= nil and rec.catEntry.isAttackHelo == true
end

-- Keep attack helicopter flights homogeneous so we only apply NOE terrain-following to helos
local function SplitHeloPackage(drafted)
    local helos, others = {}, {}
    for _, rec in ipairs(drafted) do
        if IsAttackHeloRecord(rec) then
            table.insert(helos, rec)
        else
            table.insert(others, rec)
        end
    end
    if #helos == 0 then return false, drafted end
    if #others == 0 then return true, drafted end
    if #helos >= 2 then
        for _, r in ipairs(others) do r.drafted = false end
        return true, helos
    end
    for _, r in ipairs(helos) do r.drafted = false end
    return false, others
end

local function CreateNoeHeloPatrolAndAssign(sideName, state, inv, mName, kind, tLat, tLon, helos, targetGuids)
    local rpNames = CreateBoxRPs(sideName, mName, tLat, tLon, OMG_CONFIG.HeloNoeBoxRadiusNM or 10)
    if #rpNames < 4 then
        for _, rpName in ipairs(rpNames) do
            pcall(ScenEdit_DeleteReferencePoint, { side = sideName, name = rpName })
        end
        return false
    end

    local okM, m = pcall(ScenEdit_AddMission, sideName, mName, "Patrol", { type = "land", zone = rpNames })
    if not okM or m == nil then
        for _, rpName in ipairs(rpNames) do
            pcall(ScenEdit_DeleteReferencePoint, { side = sideName, name = rpName })
        end
        return false
    end

    local noeAlt = OMG_CONFIG.HeloNoeAltitudeM or 30
    pcall(ScenEdit_SetMission, sideName, mName, {
        OneThirdRule                    = false,
        CheckOPA                        = false,
        CheckWWR                        = true,
        UseFlightSize                   = false,
        PatrolZone                      = rpNames,
        TransitAltitudeAircraft         = noeAlt,
        TransitTerrainFollowingAircraft = true,
        StationAltitudeAircraft         = noeAlt,
        StationTerrainFollowingAircraft = true,
        AttackAltitudeAircraft          = noeAlt,
        AttackTerrainFollowingAircraft  = true,
    })

    for _, rec in ipairs(helos) do
        pcall(ScenEdit_AssignUnitToMission, rec.guid, mName)
    end
    for _, g in ipairs(targetGuids or {}) do inv.coveredTargets[g] = true end
    state.missions[mName] = { name = mName, kind = kind, createdEpoch = NowEpoch(), rpNames = rpNames }
    return true
end

local function IsFixedWingUcavPackage(pkg)
    if type(pkg) ~= "table" or #pkg == 0 then return false end
    for _, rec in ipairs(pkg) do
        if not IsUcavRecord(rec) or IsAttackHeloRecord(rec) then
            return false
        end
    end
    return true
end

local function CreateUcavLandPatrolAndAssign(sideName, state, inv, mName, kind, tLat, tLon, ucavs, targetGuids)
    local radiusNM = OMG_CONFIG.UcavPatrolBoxRadiusNM or 14
    local rpNames = CreateBoxRPs(sideName, mName, tLat, tLon, radiusNM)
    if #rpNames < 3 then return false end

    local okM, mObj = pcall(ScenEdit_AddMission, sideName, mName, "Patrol", { type = "Land" })
    if not okM or mObj == nil then
        for _, rpN in ipairs(rpNames) do
            pcall(ScenEdit_DeleteReferencePoint, { side = sideName, name = rpN })
        end
        return false
    end

    pcall(ScenEdit_SetMission, sideName, mName, {
        OneThirdRule  = false,
        CheckOPA      = false,
        CheckWWR      = true,
        UseFlightSize = false,
        PatrolZone    = rpNames,
    })

    pcall(ScenEdit_SetDoctrine, { side = sideName, mission = mName }, {
        weapon_control_status_land    = 0, -- Weapons Free against land targets inside/in WWR of box
        weapon_control_status_surface = 1, -- Tight
        weapon_control_status_air     = 2, -- Hold (non-fighter UCAVs)
    })

    for _, rec in ipairs(ucavs) do
        pcall(ScenEdit_AssignUnitToMission, rec.guid, mName)
    end
    for _, g in ipairs(targetGuids or {}) do inv.coveredTargets[g] = true end
    state.missions[mName] = { name = mName, kind = kind, createdEpoch = NowEpoch(), rpNames = rpNames }
    return true
end

local function RunReactiveTasking(sideName, sideCfg, inv, state)
    local now = NowEpoch()
    local maxDyn = sideCfg.MaxConcurrentDynamicMissions or 4
    if CountDynamicMissions(state) >= maxDyn then return end

    local contacts = CollectUncoveredHostileContacts(sideName,
        sideCfg.MaxContactAgeSec or OMG_CONFIG.DefaultMaxContactAgeSec, inv)
    if #contacts == 0 then return end

    local rx = sideCfg.Reactions or {}

    -- 1. NAVAL_TF (Hostile Warships / Task Force)
    local navRule = rx.NAVAL_TF
    if navRule and navRule.enabled and IsOffCooldown(state, "NAVAL_TF", navRule.cooldownMinutes, now) then
        local navContacts = {}
        for _, c in ipairs(contacts) do
            if c.ctype == "Ship" and c.classLvl >= (navRule.minClassLevel or 2) then
                table.insert(navContacts, c)
            end
        end
        if #navContacts > 0 then
            local clusters = ClusterContacts(navContacts, OMG_CONFIG.DefaultTargetClusterRadiusNM)
            table.sort(clusters, function(a, b) return #a.items > #b.items end)
            local cl = clusters[1]

            -- Draft air ASuW package (+ optional SEAD escort)
            local strikers = DraftUnitsForRole(
                inv, { "ASUW", "STRIKE" }, navRule.minPackageSize or 2, navRule.maxPackageSize or 6,
                (navRule.allowRearm ~= false), cl.anchor.lat, cl.anchor.lon, navRule.maxDistanceNM, true
            )
            local spawnedAny = false
            if #strikers > 0 and CountDynamicMissions(state) < maxDyn then
                local escorts = {}
                if (navRule.seadEscortCount or 0) > 0 then
                    escorts = DraftUnitsForRole(
                        inv, { "SEAD" }, 1, navRule.seadEscortCount,
                        (navRule.allowRearm ~= false), cl.anchor.lat, cl.anchor.lon, navRule.maxDistanceNM, false
                    )
                end
                local mName = NextMissionName(sideName, state, "NAVAL")
                if CreateStrikeAndAssign(sideName, state, inv, mName, "NAVAL_TF", "sea", cl.guids, strikers, escorts) then
                    spawnedAny = true
                    Log(string.format("%s: NAVAL_TF reaction '%s' launched (%s, %d SEAD vs sea target '%s' [%d tgt, %s])",
                        sideName, mName, FormatPackageSummary(strikers), #escorts,
                        tostring(cl.anchor.name or "?"), #cl.guids,
                        LeadDistanceStr(strikers, cl.anchor.lat, cl.anchor.lon)), true)
                end
            end

            -- Also commit in-range idle surface combatants & coastal AShM batteries
            local fireUnits = {}
            if navRule.commitInRangeSurfaceUnits and CountDynamicMissions(state) < maxDyn then
                for _, rec in ipairs(DraftUnitsForRole(inv, { "SURFACE_ASUW" }, 1, 4, false, cl.anchor.lat, cl.anchor.lon, navRule.surfaceMaxRangeNM or 120, false)) do
                    table.insert(fireUnits, rec)
                end
            end
            if navRule.commitInRangeCoastalBatteries and CountDynamicMissions(state) < maxDyn then
                for _, rec in ipairs(DraftUnitsForRole(inv, { "COASTAL_ASUW" }, 1, 4, false, cl.anchor.lat, cl.anchor.lon, navRule.coastalBatteryRangeNM or 155, false)) do
                    table.insert(fireUnits, rec)
                end
            end
            if #fireUnits > 0 and CountDynamicMissions(state) < maxDyn then
                local fName = NextMissionName(sideName, state, "NAVALFIRE")
                if CreateStrikeAndAssign(sideName, state, inv, fName, "NAVAL_TF", "sea", cl.guids, fireUnits, {}) then
                    spawnedAny = true
                    Log(string.format("%s: In-range Naval/Coastal strike '%s' assigned (%s vs sea target '%s' [%d tgt, %s])",
                        sideName, fName, FormatPackageSummary(fireUnits),
                        tostring(cl.anchor.name or "?"), #cl.guids,
                        LeadDistanceStr(fireUnits, cl.anchor.lat, cl.anchor.lon)), true)
                end
            end

            if spawnedAny then state.cooldowns["NAVAL_TF"] = now end
        end
    end

    -- 2. HVA_AIR (Detected Enemy AEW, MPA, Tankers, ELINT)
    local hvaRule = rx.HVA_AIR
    if hvaRule and hvaRule.enabled and CountDynamicMissions(state) < maxDyn and IsOffCooldown(state, "HVA_AIR", hvaRule.cooldownMinutes, now) then
        local hvaTargets = {}
        for _, c in ipairs(contacts) do
            if c.ctype == "Aircraft" and c.classLvl >= (hvaRule.minClassLevel or 2) and c.isHVA and not inv.coveredTargets[c.guid] then
                table.insert(hvaTargets, c)
            end
        end
        if #hvaTargets > 0 then
            local cl = ClusterContacts(hvaTargets, 30)[1]
            local hunters = DraftUnitsForRole(
                inv, { "HVA_HUNTER", "CAP" }, hvaRule.minPackageSize or 2, hvaRule.maxPackageSize or 4,
                (hvaRule.allowRearm ~= false), cl.anchor.lat, cl.anchor.lon, hvaRule.maxDistanceNM, true
            )
            if #hunters > 0 then
                local mName = NextMissionName(sideName, state, "HVA")
                if CreateStrikeAndAssign(sideName, state, inv, mName, "HVA_AIR", "air", cl.guids, hunters, {}) then
                    state.cooldowns["HVA_AIR"] = now
                    Log(string.format("%s: HVA_AIR intercept '%s' launched (%s vs air target '%s', %s)",
                        sideName, mName, FormatPackageSummary(hunters),
                        tostring(cl.anchor.name or "?"),
                        LeadDistanceStr(hunters, cl.anchor.lat, cl.anchor.lon)), true)
                end
            end
        end
    end

    -- 3. GROUND_STRIKE (Detected Enemy SAMs, Radars, Armor, Bases)
    local gndRule = rx.GROUND_STRIKE
    if gndRule and gndRule.enabled and CountDynamicMissions(state) < maxDyn and IsOffCooldown(state, "GROUND_STRIKE", gndRule.cooldownMinutes, now) then
        local gndContacts = {}
        for _, c in ipairs(contacts) do
            if c.ctype == "Facility" and c.classLvl >= (gndRule.minClassLevel or 2) and not inv.coveredTargets[c.guid] then
                table.insert(gndContacts, c)
            end
        end
        if #gndContacts > 0 then
            table.sort(gndContacts, function(a, b)
                if a.isMobileGround ~= b.isMobileGround then
                    return a.isMobileGround
                end
                return a.classLvl > b.classLvl
            end)
            local cl = ClusterContacts(gndContacts, OMG_CONFIG.DefaultTargetClusterRadiusNM)[1]
            local drafted = {}
            if gndRule.preferArtilleryAndUCAV then
                drafted = DraftUnitsForRole(inv, { "ARTY_SSM" }, 1, gndRule.maxPackageSize or 4, false, cl.anchor.lat,
                    cl.anchor.lon, gndRule.artilleryMaxRangeNM or 180, false)
                if #drafted == 0 and not cl.anchor.isBaseTarget then
                    drafted = DraftUnitsForRole(inv, { "UCAV" }, gndRule.minPackageSize or 2, gndRule.maxPackageSize or 4,
                        true, cl.anchor.lat, cl.anchor.lon, gndRule.maxDistanceNM, true)
                end
            end
            if #drafted == 0 then
                local strikeRoles = cl.anchor.isSamOrRadar and { "STRIKE", "SEAD" } or { "STRIKE" }
                drafted = DraftUnitsForRole(inv, strikeRoles, gndRule.minPackageSize or 2,
                    gndRule.maxPackageSize or 6, (gndRule.allowRearm ~= false), cl.anchor.lat, cl.anchor.lon,
                    gndRule.maxDistanceNM, true)
            end
            if #drafted > 0 then
                local useNoe, finalPkg = SplitHeloPackage(drafted)
                local mName = NextMissionName(sideName, state, "LAND")
                if useNoe and cl.anchor.lat and cl.anchor.lon then
                    if CreateNoeHeloPatrolAndAssign(sideName, state, inv, mName, "GROUND_STRIKE",
                            cl.anchor.lat, cl.anchor.lon, finalPkg, cl.guids)
                    then
                        state.cooldowns["GROUND_STRIKE"] = now
                        Log(string.format("%s: GROUND_STRIKE NOE land patrol '%s' tasked (%s, %dm AGL TF vs land target '%s', %s)",
                            sideName, mName, FormatPackageSummary(finalPkg), OMG_CONFIG.HeloNoeAltitudeM or 30,
                            tostring(cl.anchor.name or "?"),
                            LeadDistanceStr(finalPkg, cl.anchor.lat, cl.anchor.lon)), true)
                    end
                elseif IsFixedWingUcavPackage(finalPkg) and cl.anchor.lat and cl.anchor.lon then
                    if CreateUcavLandPatrolAndAssign(sideName, state, inv, mName, "GROUND_STRIKE",
                            cl.anchor.lat, cl.anchor.lon, finalPkg, cl.guids)
                    then
                        state.cooldowns["GROUND_STRIKE"] = now
                        Log(string.format("%s: GROUND_STRIKE UCAV land patrol '%s' tasked (%s, %dNM box vs land target '%s', %s)",
                            sideName, mName, FormatPackageSummary(finalPkg), OMG_CONFIG.UcavPatrolBoxRadiusNM or 14,
                            tostring(cl.anchor.name or "?"),
                            LeadDistanceStr(finalPkg, cl.anchor.lat, cl.anchor.lon)), true)
                    end
                elseif CreateStrikeAndAssign(sideName, state, inv, mName, "GROUND_STRIKE", "land", cl.guids, finalPkg, {}) then
                    state.cooldowns["GROUND_STRIKE"] = now
                    Log(string.format("%s: GROUND_STRIKE '%s' tasked (%s vs land target '%s' [%d tgt, %s])",
                        sideName, mName, FormatPackageSummary(finalPkg),
                        tostring(cl.anchor.name or "?"), #cl.guids,
                        LeadDistanceStr(finalPkg, cl.anchor.lat, cl.anchor.lon)), true)
                end
            end
        end
    end

    -- 4. SUB_CONTACT (Localized Temporary 4-RP ASW Patrol Box)
    local subRule = rx.SUB_CONTACT
    if subRule and subRule.enabled and CountDynamicMissions(state) < maxDyn and IsOffCooldown(state, "SUB_CONTACT", subRule.cooldownMinutes, now) then
        local subContacts = {}
        for _, c in ipairs(contacts) do
            if c.ctype == "Submarine" and c.classLvl >= (subRule.minClassLevel or 2) and not inv.coveredTargets[c.guid] then
                table.insert(subContacts, c)
            end
        end
        if #subContacts > 0 then
            local tgt = subContacts[1]
            local hunters = DraftUnitsForRole(
                inv, { "ASW" }, subRule.minPackageSize or 1, subRule.maxPackageSize or 2,
                (subRule.allowRearm == true), tgt.lat, tgt.lon, subRule.maxDistanceNM, false
            )
            if #hunters > 0 then
                local mName = NextMissionName(sideName, state, "ASW")
                local rpNames = CreateBoxRPs(sideName, mName, tgt.lat, tgt.lon, subRule.searchRadiusNM or 12)
                local okM = pcall(ScenEdit_AddMission, sideName, mName, "Patrol", { type = "asw", zone = rpNames })
                if okM then
                    pcall(ScenEdit_SetMission, sideName, mName, {
                        OneThirdRule  = false,
                        CheckOPA      = false,
                        CheckWWR      = true,
                        UseFlightSize = false,
                        PatrolZone    = rpNames,
                    })
                    for _, rec in ipairs(hunters) do
                        pcall(ScenEdit_AssignUnitToMission, rec.guid, mName)
                    end
                    inv.coveredTargets[tgt.guid] = true
                    state.missions[mName] = { name = mName, kind = "SUB_CONTACT", createdEpoch = now, rpNames = rpNames }
                    state.cooldowns["SUB_CONTACT"] = now
                    Log(
                        string.format("%s: SUB_CONTACT ASW patrol '%s' spawned (%s vs '%s', %s)",
                            sideName, mName, FormatPackageSummary(hunters),
                            tostring(tgt.name or "?"), LeadDistanceStr(hunters, tgt.lat, tgt.lon)),
                        true)
                else
                    for _, rpName in ipairs(rpNames) do
                        pcall(ScenEdit_DeleteReferencePoint,
                            { side = sideName, name = rpName })
                    end
                end
            end
        end
    end
end

-- ==============================================================================
-- 9. PILLAR 3: PROACTIVE FOLLOW-ON WAVES (ANTI-STALL)
-- ==============================================================================
local function RunProactiveWaves(sideName, sideCfg, inv, state)
    local pw = sideCfg.ProactiveWaves
    if not pw or not pw.enabled then return end
    local now = NowEpoch()
    local maxDyn = sideCfg.MaxConcurrentDynamicMissions or 4
    if CountDynamicMissions(state) >= maxDyn then return end
    if not IsOffCooldown(state, "PROACTIVE", pw.cooldownMinutes or 90, now) then return end

    -- Prefer live uncovered surface/land contacts (mobile tactical targets first); iterate until a reachable package drafts
    local contacts = CollectUncoveredHostileContacts(sideName,
        sideCfg.MaxContactAgeSec or OMG_CONFIG.DefaultMaxContactAgeSec, inv)
    local proContacts = {}
    for _, c in ipairs(contacts) do
        if c.ctype == "Facility" or c.ctype == "Ship" then
            table.insert(proContacts, c)
        end
    end
    table.sort(proContacts, function(a, b)
        if a.isMobileGround ~= b.isMobileGround then
            return a.isMobileGround
        end
        if a.ctype ~= b.ctype then
            return a.ctype == "Ship"
        end
        return a.classLvl > b.classLvl
    end)

    local targetGuids, tLat, tLon, strikeType = {}, nil, nil, "land"
    local targetLabel = "fallback"
    local drafted = {}

    local baseRoles = pw.roles or { "UCAV", "STRIKE" }
    local allowUcavWave = false
    local mannedRoles = {}
    for _, r in ipairs(baseRoles) do
        if r == "UCAV" then
            allowUcavWave = true
        else
            table.insert(mannedRoles, r)
        end
    end
    if #mannedRoles == 0 and not allowUcavWave then
        mannedRoles = { "STRIKE" }
    end

    for _, c in ipairs(proContacts) do
        local sType = (c.ctype == "Ship") and "sea" or "land"
        local candPkg = {}
        -- Never mix UCAVs with manned fighters or task UCAVs against Ships / composite AirBases
        if sType == "land" and not c.isBaseTarget and allowUcavWave then
            candPkg = DraftUnitsForRole(
                inv, { "UCAV" }, pw.minPackageSize or 2, pw.maxPackageSize or 4,
                (pw.allowRearm ~= false), c.lat, c.lon, pw.maxDistanceNM, true
            )
        end
        if #candPkg == 0 then
            local fallbackRoles = (sType == "sea") and { "ASUW", "STRIKE" } or mannedRoles
            if #fallbackRoles > 0 then
                candPkg = DraftUnitsForRole(
                    inv, fallbackRoles, pw.minPackageSize or 2, pw.maxPackageSize or 4,
                    (pw.allowRearm ~= false), c.lat, c.lon, pw.maxDistanceNM, true
                )
            end
        end
        if #candPkg > 0 then
            drafted = candPkg
            targetGuids = { c.guid }
            tLat, tLon = c.lat, c.lon
            strikeType = sType
            targetLabel = tostring(c.name or c.guid)
            break
        end
    end

    if #drafted == 0 and type(pw.fallbackTargets) == "table" then
        for _, tId in ipairs(pw.fallbackTargets) do
            if not inv.coveredTargets[tostring(tId)] then
                table.insert(targetGuids, tostring(tId))
            end
        end
        if #targetGuids > 0 then
            targetLabel = tostring(targetGuids[1])
            local fbRoles = (#mannedRoles > 0) and mannedRoles or { "UCAV" }
            drafted = DraftUnitsForRole(
                inv, fbRoles, pw.minPackageSize or 2, pw.maxPackageSize or 4,
                (pw.allowRearm ~= false), nil, nil, pw.maxDistanceNM, true
            )
        end
    end
    if #targetGuids == 0 then return end

    if #drafted > 0 then
        local mName = NextMissionName(sideName, state, "WAVE")
        local useNoe, finalPkg = false, drafted
        if strikeType == "land" and tLat and tLon then
            useNoe, finalPkg = SplitHeloPackage(drafted)
        end
        if useNoe and tLat and tLon then
            if CreateNoeHeloPatrolAndAssign(sideName, state, inv, mName, "PROACTIVE", tLat, tLon, finalPkg, targetGuids) then
                state.cooldowns["PROACTIVE"] = now
                Log(string.format("%s: Proactive NOE land patrol '%s' tasked (%s, %dm AGL TF vs land target '%s', %s)",
                    sideName, mName, FormatPackageSummary(finalPkg), OMG_CONFIG.HeloNoeAltitudeM or 30,
                    targetLabel, LeadDistanceStr(finalPkg, tLat, tLon)), true)
            end
        elseif IsFixedWingUcavPackage(finalPkg) and strikeType == "land" and tLat and tLon then
            if CreateUcavLandPatrolAndAssign(sideName, state, inv, mName, "PROACTIVE", tLat, tLon, finalPkg, targetGuids) then
                state.cooldowns["PROACTIVE"] = now
                Log(string.format("%s: Proactive UCAV land patrol '%s' tasked (%s, %dNM box vs land target '%s', %s)",
                    sideName, mName, FormatPackageSummary(finalPkg), OMG_CONFIG.UcavPatrolBoxRadiusNM or 14,
                    targetLabel, LeadDistanceStr(finalPkg, tLat, tLon)), true)
            end
        elseif CreateStrikeAndAssign(sideName, state, inv, mName, "PROACTIVE", strikeType, targetGuids, finalPkg, {}) then
            state.cooldowns["PROACTIVE"] = now
            Log(string.format("%s: Proactive follow-on wave '%s' tasked (%s vs %s target '%s', %s)",
                sideName, mName, FormatPackageSummary(finalPkg), strikeType, targetLabel,
                LeadDistanceStr(finalPkg, tLat, tLon)), true)
        end
    end
end

-- ==============================================================================
-- 10. PUBLIC API & TELEMETRY
-- ==============================================================================
function OMG.TickSide(sideName)
    local sideCfg = OMG_CONFIG.Sides[sideName]
    if not sideCfg or not sideCfg.Enabled then return end
    local okS, sideObj = pcall(VP_GetSide, { side = sideName })
    if not okS or sideObj == nil then
        Log("Side '" .. tostring(sideName) .. "' does not exist in scenario; skipping.", false)
        return
    end

    local state = LoadSideState(sideName)
    CleanupAndRecycle(sideName, sideCfg, state)

    local inv = BuildSideInventory(sideName, sideObj, sideCfg)
    RunStandingBackfill(sideName, sideCfg, inv)
    RunReactiveTasking(sideName, sideCfg, inv, state)
    RunProactiveWaves(sideName, sideCfg, inv, state)

    SaveSideState(sideName, state)
end

function OMG.Tick()
    for sideName, sideCfg in pairs(OMG_CONFIG.Sides) do
        if sideCfg and sideCfg.Enabled then
            OMG.TickSide(sideName)
        end
    end
end

function OMG.SetDevMode(enabled)
    ScenEdit_SetKeyValue(OMG_CONFIG.DevModeKey, enabled and "true" or "false")
    print("[OMG " .. OMG.VERSION .. "] DevMode = " .. tostring(enabled and true or false))
end

function OMG.Cleanup(targetSide)
    for sideName, _ in pairs(OMG_CONFIG.Sides) do
        if not targetSide or targetSide == sideName then
            local state = LoadSideState(sideName)
            for mName, mInfo in pairs(state.missions) do
                DeleteDynamicMission(sideName, mName, mInfo, state)
            end
            state.serial = 0
            state.missions = {}
            state.cooldowns = {}
            SaveSideState(sideName, state)
            print("[OMG " .. OMG.VERSION .. "] Cleaned dynamic OMG missions/state for side: " .. sideName)
        end
    end
end

function OMG.Status(targetSide)
    print("==============================================================================")
    print("[OMG " .. OMG.VERSION .. "] OPPONENT MISSION GENERATOR STATUS")
    print("==============================================================================")
    for sideName, sideCfg in pairs(OMG_CONFIG.Sides) do
        if (not targetSide or targetSide == sideName) and sideCfg.Enabled then
            local okS, sideObj = pcall(VP_GetSide, { side = sideName })
            if okS and sideObj ~= nil then
                local state = LoadSideState(sideName)
                local inv = BuildSideInventory(sideName, sideObj, sideCfg)
                local roleCounts = {}
                local seen = {}
                for role, list in pairs(inv.idleByRole) do
                    roleCounts[role] = #list
                    for _, rec in ipairs(list) do seen[rec.guid] = true end
                end
                local uniqueIdle = 0
                for _ in pairs(seen) do uniqueIdle = uniqueIdle + 1 end
                local parts = {}
                for r, c in pairs(roleCounts) do table.insert(parts, string.format("%s=%d", r, c)) end
                table.sort(parts)
                print(string.format("\nSide: %s | Unique Idle Units: %d (%s)", sideName, uniqueIdle,
                    table.concat(parts, ", ")))
                local dynCount = CountDynamicMissions(state)
                print(string.format("  Active Dynamic OMG Missions (%d / %d max):", dynCount,
                    sideCfg.MaxConcurrentDynamicMissions or 4))
                for mName, mInfo in pairs(state.missions) do
                    local cnt = inv.assignedCount[mName] or 0
                    print(string.format("    - %-22s | Kind: %-12s | Assigned: %d", mName, tostring(mInfo.kind), cnt))
                end
            else
                print("\nSide: " .. sideName .. " (not present in scenario)")
            end
        end
    end
    print("==============================================================================")
end

Log("Loaded omg-engine.lua (" .. OMG.VERSION .. "). Call OMG.Tick() on 15-min trigger or OMG.Status() to inspect.", true)
