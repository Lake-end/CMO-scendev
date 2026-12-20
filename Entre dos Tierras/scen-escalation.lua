-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) — SCENARIO ESCALATION & TIMELINE SCHEDULER
-- ENGINE & PORTABLE CONFIGURATION v39
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Target Environment : Command: Modern Operations (CMO) Build v1.06+ / DB3K v519+
-- Purpose:
--   Single table-driven escalation timeline replacing dozens of manual Editor
--   time triggers. Tracks elapsed scenario time in minutes, fires each stage
--   strictly once (save/reload safe via KVS key ESC_STATE), and automates:
--     * Enabling/disabling premade Editor missions (strikes, HQ-9B sweeps)
--     * Automated mission-to-mission unit transfers (e.g. Kilo patrol <-> strike)
--     * Mission/Side/Unit doctrine overrides via ScenEdit_SetDoctrine (e.g. WCS Land / WCS Surface)
--     * Side posture transitions (co-belligerent vs ally fog-of-war control)
--     * Optional No-Nav / Exclusion Zone toggles (for NFZ lifts)
--     * Styled FLASH / FRAGO / INTEL Special Messages to the player
--     * Optional dynamic unit damage injections (ScenEdit_SetUnitDamage)
--     * Event-driven conditional FLASH alerts (e.g. total Melilla convoy loss)
--     * Full side-to-side force transfers (groups, ships, subs, bases, hosted/airborne units)
--     * Creating repeatable player Special Actions (e.g. re-openable FRAGO / INTEL briefings)
--     * Optional custom Lua callback hooks (onFire)
--
-- Escalation Timeline (T=0 = 05 Oct 2028, 15:30Z):
--   T+1m   (15:31Z) : Morocco fires multi-axis opening SEAD rocket barrage (HIMARS Bty #1, PHL-03 Bty #2, PHL-03 Bty #1 each fire 2x rockets at S-400 Bn #2, S-300PMU-2 Bn #3 & Buk-M3 Plt #3 = 6x per battery / 6x per SAM).
--   T+5m   (15:35Z) : Algeria launches strike against Moroccan HQ-9B ("ALG HQ-9B STRIKE").
--   T+10m  (15:40Z) : Algeria opens artillery salvo 1 ("ALG ART STRIKE 1" WCS Land -> Tight).
--   T+12m  (15:42Z) : INTEL Update 01: border artillery & SAM engagements erupting along Algeria-Morocco frontier.
--   T+16m  (15:46Z) : Morocco opens artillery salvo 1 ("MOR ART STRIKE 1" WCS Land -> Tight).
--   T+23m  (15:53Z) : SPS Navarra (F-85) struck by suspected Algerian subsea UUV (aft structural shock, fires + propulsion damage, no uncontrolled flooding); FLASH report sent to Spain.
--   T+24m  (15:54Z) : Algeria opens artillery salvo 2 ("ALG ART STRIKE 2" WCS Land -> Tight).
--   T+27m  (15:57Z) : Morocco opens artillery salvo 2 ("MOR ART STRIKE 2" WCS Land -> Tight).
--   T+28m  (15:58Z) : FRAGO 01 sets Spain->Algeria Unfriendly ("U"), authorizes MEZ self-defense for F-85/P-47, and orders Melilla convoy clear toward Almeria at best speed.
--   Event-driven    : Catastrophic Convoy Loss FLASH dispatches if BOTH "F-85 Navarra" and "A-06 Ysabel" are sunk after T+23m (checked inside ESC.Tick()).
--   Event-driven    : Reactive "MOR NFLZ" lift triggers once >= 7/10 Western Algerian LR SAM batteries are destroyed or radar-blinded (checked every 5m inside ESC.Tick()).
--   Event-driven    : Algeria shifts posture toward Spain to Hostile ("H") ONLY when Spain destroys an Algerian Ship, Submarine, or Facility (via ESC.OnAlgerianUnitDestroyed()).
--   T+45m  (16:15Z) : Algeria enables "ALG BASE STRIKE 1" (vs Morocco) and opens "ALG NAVAL STRIKE 1" (vs Morocco, WCS Surface -> Tight).
--   T+48m  (16:18Z) : Morocco opens maritime strike 1 ("MOR NAVAL STRIKE 1" WCS Surface -> Tight).
--   T+50m  (16:20Z) : INTEL Update 02: deep airfield strikes & Maghreb maritime clashes widening across the western approaches.
--   T+77m  (16:47Z) : FRAGO 02 declares de facto state of war (Spain->Algeria Hostile, Spain->Morocco Friendly / unintegrated).
--   T+85m  (16:55Z) : All "Spain NPC" forces transfer to "Spain", FRAGO 03 dispatches, and repeatable Special Action "FRAGO 03 - Mission Briefing" is added.
--   T+87m  (16:57Z) : Algerian OOB & escalation INTEL briefing dispatches, and repeatable Special Action "Algerian INTEL briefing" is added.
--   T+90m  (17:00Z) : INTEL Supplement: Algerian IADS Command Bunkers & SAM Logistics Depots (SEAD/DEAD targeting guidance).
--   T+92m  (17:02Z) : FRAGO 04: Logistics Tasking (Ceuta, Melilla, L-61 F-35B UNREP, optional EF-18M rebasing & OT reminder), repeatable Special Action "FRAGO 04 - Logistics Tasking".
--   T+104m (17:14Z) : Morocco opens artillery salvo 3 ("MOR ART STRIKE 3" WCS Land -> Tight).
--   T+120m (17:30Z) : Algeria opens artillery salvo 3 ("ALG ART STRIKE 3" WCS Land -> Tight), transfers Kilos to "ALG SUB STRIKE 1..4" (WCS Land -> Free, Runway WRA unlocked), and allocates manual Kalibr salvos.
--   T+125m (17:35Z) : INTEL Update 03: third-wave frontier salvos, suspected Kilo runway cruise-missile launches & Algerian ASuW sortie surge.
--   T+130m (17:40Z) : Algeria opens maritime strike 2 ("ALG NAVAL STRIKE 2" vs Morocco, WCS Surface -> Tight).
--   T+137m (17:47Z) : Morocco opens maritime strike 2 ("MOR NAVAL STRIKE 2" WCS Surface -> Tight).
--   T+142m (17:52Z) : Algeria fires follow-up reloaded Kalibr/Sagaris salvo on "ALG SUB STRIKE 1..4" (before T+155m patrol return).
--   T+152m (18:02Z) : Algeria final Kilo reload sweep on "ALG SUB STRIKE 1..4" (catches any sequential 2nd-tube reloads before T+155m patrol return).
--   T+155m (18:05Z) : Algeria opens maritime strike 3 ("ALG NAVAL STRIKE 3" vs Morocco & Spain, WCS Surface -> Tight) and returns surviving Kilos from "ALG SUB STRIKE 1..4" -> "ALG SUB PATROL 1..4" (WCS Land & Surface -> Tight).
--   T+162m (18:12Z) : Morocco opens maritime strike 3 ("MOR NAVAL STRIKE 3" WCS Surface -> Tight).
--
-- Editor Wiring:
--   * Event 1 ("Scenario is Loaded", Repeatable):
--       Paste/load scen-escalation.lua (runs ESC.Init() cleanly on load)
--   * Event 2 ("Regular Time: 1 Minute", Repeatable):
--       if ESC and ESC.Tick then ESC.Tick() end
--     (1-minute cadence recommended so all T+Nm stages fire right on target!)
--   * Event 3 ("EVT_ALG_Hostile_On_Spanish_Kill", Repeatable = TRUE):
--       Triggers: Unit is Destroyed -> Side "Algeria" (Ship, Submarine, Facility)
--       Action  : if ESC and ESC.OnAlgerianUnitDestroyed then ESC.OnAlgerianUnitDestroyed() end
--       (MUST be Repeatable = TRUE so early Moroccan kills are filtered out in Lua
--        without exhausting the trigger before Spain scores a kill.)
--   * Reset automatically handled by devmode.lua (v6+) & releasemode.lua (v5+).
-- ==============================================================================

local M = {}
M.VERSION = "v40"

-- ==============================================================================
-- 1. SCENARIO TIMELINE CONFIGURATION
-- ==============================================================================
local ESC_CONFIG = {
    Enabled         = true,
    PlayerSide      = "Spain",
    DevModeKey      = "ESC_DEV_MODE", -- Also respects DEV_MODE and NSAP_DEV_MODE
    VerboseLog      = true,           -- Log fired stage transitions to LuaHistory
    StateKey        = "ESC_STATE",

    Stages          = {
        {
            id          = "T001_MOR_OPENING_SEAD_BARRAGE",
            atMinutes   = 1,
            label       =
            "Morocco opening multi-axis SEAD rocket barrage vs Tlemcen S-400, Maghnia S-300PMU-2 & Buk-M3 (2x per battery per target = 6x each)",
            directFires = {
                -- HIMARS Bty #1 (Oujda / Eastern Border): 2x each across all 3 targets (6x total)
                {
                    side        = "Morocco",
                    shooterGuid = "W8V2DT-0HNQFLN2BC7QQ",
                    shooterName = "HIMARS Bty #1 (Oujda / Eastern Border)",
                    targetSide  = "Algeria",
                    targetGuid  = "W8V2DT-0HNQGA5LJUBHF",
                    targetName  = "S-400 Bn #2 (Tlemcen / Western Belt)",
                    qty         = 2,
                },
                {
                    side        = "Morocco",
                    shooterGuid = "W8V2DT-0HNQFLN2BC7QQ",
                    shooterName = "HIMARS Bty #1 (Oujda / Eastern Border)",
                    targetSide  = "Algeria",
                    targetGuid  = "W8V2DT-0HNQGA5LJUBRF",
                    targetName  = "S-300PMU-2 Bn #3 (Ghazaouet / Maghnia)",
                    qty         = 2,
                },
                {
                    side        = "Morocco",
                    shooterGuid = "W8V2DT-0HNQFLN2BC7QQ",
                    shooterName = "HIMARS Bty #1 (Oujda / Eastern Border)",
                    targetSide  = "Algeria",
                    targetGuid  = "W8V2DT-0HNQGA5LJUCHG",
                    targetName  = "Buk-M3 Plt #3 (Maghnia)",
                    qty         = 2,
                },
                -- PHL-03 Bty #2 (Oujda West): 2x each across all 3 targets (6x total)
                {
                    side        = "Morocco",
                    shooterGuid = "W8V2DT-0HNQFLN2BC80I",
                    shooterName = "PHL-03 Bty #2 (Oujda West)",
                    targetSide  = "Algeria",
                    targetGuid  = "W8V2DT-0HNQGA5LJUBHF",
                    targetName  = "S-400 Bn #2 (Tlemcen / Western Belt)",
                    qty         = 2,
                },
                {
                    side        = "Morocco",
                    shooterGuid = "W8V2DT-0HNQFLN2BC80I",
                    shooterName = "PHL-03 Bty #2 (Oujda West)",
                    targetSide  = "Algeria",
                    targetGuid  = "W8V2DT-0HNQGA5LJUBRF",
                    targetName  = "S-300PMU-2 Bn #3 (Ghazaouet / Maghnia)",
                    qty         = 2,
                },
                {
                    side        = "Morocco",
                    shooterGuid = "W8V2DT-0HNQFLN2BC80I",
                    shooterName = "PHL-03 Bty #2 (Oujda West)",
                    targetSide  = "Algeria",
                    targetGuid  = "W8V2DT-0HNQGA5LJUCHG",
                    targetName  = "Buk-M3 Plt #3 (Maghnia)",
                    qty         = 2,
                },
                -- PHL-03 Bty #1 (Oujda East): 2x each across all 3 targets (6x total)
                {
                    side        = "Morocco",
                    shooterGuid = "W8V2DT-0HNQFLN2BC7VG",
                    shooterName = "PHL-03 Bty #1 (Oujda East)",
                    targetSide  = "Algeria",
                    targetGuid  = "W8V2DT-0HNQGA5LJUBHF",
                    targetName  = "S-400 Bn #2 (Tlemcen / Western Belt)",
                    qty         = 2,
                },
                {
                    side        = "Morocco",
                    shooterGuid = "W8V2DT-0HNQFLN2BC7VG",
                    shooterName = "PHL-03 Bty #1 (Oujda East)",
                    targetSide  = "Algeria",
                    targetGuid  = "W8V2DT-0HNQGA5LJUBRF",
                    targetName  = "S-300PMU-2 Bn #3 (Ghazaouet / Maghnia)",
                    qty         = 2,
                },
                {
                    side        = "Morocco",
                    shooterGuid = "W8V2DT-0HNQFLN2BC7VG",
                    shooterName = "PHL-03 Bty #1 (Oujda East)",
                    targetSide  = "Algeria",
                    targetGuid  = "W8V2DT-0HNQGA5LJUCHG",
                    targetName  = "Buk-M3 Plt #3 (Maghnia)",
                    qty         = 2,
                },
            },
        },
        {
            id        = "T005_ALG_HQ9B_STRIKE",
            atMinutes = 5,
            label     = "Algeria launches Su-57 / strike against Moroccan HQ-9B",
            missions  = {
                { side = "Algeria", name = "ALG HQ-9B STRIKE", active = true },
            },
        },
        {
            id        = "T010_ALG_ART_STRIKE_1",
            atMinutes = 10,
            label     = "Algeria opening artillery salvo 1 (WCS Land -> Tight)",
            doctrines = {
                -- Missions enabled at T=0 with WCS Land = Hold (2); 0=Free, 1=Tight, 2=Hold
                { side = "Algeria", mission = "ALG ART STRIKE 1", settings = { weapon_control_status_land = 1 } },
            },
        },
        {
            id        = "T012_INTEL_BORDER_FIRES",
            atMinutes = 12,
            label     = "INTEL Update 01: Frontier artillery & SAM clashes along Algeria-Morocco border",
            message   = {
                side     = "Spain",
                style    = "INTEL",
                title    = "INTEL UPDATE 01 &mdash; FRONTIER ESCALATION",
                subject  = "SUBJECT: HEAVY ARTILLERY &amp; SAM ENGAGEMENTS ALONG ALGERIA&ndash;MOROCCO BORDER",
                sections = {
                    {
                        heading    = "1. THEATER ESCALATION SUMMARY",
                        paragraphs = {
                            "Over the past twelve minutes, fighting between Algeria and Morocco has jumped from long-range CAP skirmishes to sustained kinetic strikes along the frontier.",
                        },
                        bullets    = {
                            "<B>Frontier Fires &amp; Counter-Air:</B> SIGINT and overhead IR confirm heavy Algerian rocket artillery salvos and SAM engagements erupting around Oujda, Figuig, and the Rif corridor, alongside deep air strikes targeting forward Moroccan air-defense batteries.",
                            "<B>Operational Posture:</B> Both sides are committing tactical aviation near the northern border, raising missile-spillover and IFF risks across the southern Alboran littoral.",
                        },
                    },
                },
                note     =
                "<B>SPANISH STATUS &mdash; NEUTRAL:</B> Maintain routine maritime surveillance and MPA patrols strictly clear of Algerian airspace while escorting <B>A-06 Ysabel</B> toward Melilla.",
                footer   = "CIFAS / COVAM CARTAGENA<BR>SECRET // REL ESP // ROUTINE",
            },
        },
        {
            id        = "T016_MOR_ART_STRIKE_1",
            atMinutes = 16,
            label     = "Morocco counter-battery / artillery salvo 1 (WCS Land -> Tight)",
            doctrines = {
                { side = "Morocco", mission = "MOR ART STRIKE 1", settings = { weapon_control_status_land = 1 } },
            },
        },
        {
            id        = "T023_FLASH_NAVARRA_HIT",
            atMinutes = 23,
            label     = "FLASH dispatch: SPS Navarra struck by suspected Algerian subsea UUV inside MEZ near Melilla",
            damages   = {
                -- Aft subsea UUV detonation: hull DP + persistent major fire + stern propulsion/sensor/CIWS damage
                {
                    side              = "Spain",
                    unitname          = "F-85 Navarra",
                    dp                = 450,
                    fires             = 2, -- Major fire (fires=1 Minor is extinguished in the same second in CMO)
                    engineDamage      = "Medium",
                    componentPatterns = {
                        { pattern = "pad (",    level = "Destroyed" }, -- Aft flight deck
                        { pattern = "hangar (", level = "Heavy" },     -- Aft hangar (Heavy avoids auto-killing embarked units)
                        { pattern = "meroka",   level = "Destroyed" }, -- Aft 20mm/120 CIWS atop hangar
                        { pattern = "tactas",   level = "Destroyed" }, -- Stern AN/SQR-19A(V)2 TACTAS towed array
                        { pattern = "nixie",    level = "Destroyed" }, -- Stern AN/SLQ-25 Nixie torpedo decoy
                        { pattern = "rudder",   level = "Light" },     -- Steering nicked by stern blast
                    },
                },
            },
            message   = {
                side         = "Spain",
                style        = "FLASH",
                locationUnit = { side = "Spain", name = "F-85 Navarra" },
                kicker       = "CRITICAL PRIORITY: OPERATIONAL IMMEDIATE",
                title        = "*** FLASH FLASH FLASH ***",
                from         = "MOPS / CUARTEL GENERAL DE LA ARMADA",
                to           = "CTF ALBORAN / ALL SPANISH UNITS",
                subject      = "SPS NAVARRA (F-85) STRUCK BY SUSPECTED ALGERIAN SUBSEA UUV INSIDE MEZ",
                sections     = {
                    {
                        heading = "1. KINETIC INCIDENT REPORT",
                        paragraphs = {
                            "<STRONG>SPS NAVARRA (F-85)</STRONG> HAS BEEN STRUCK ASTERN BY A SUSPECTED ALGERIAN <B>UNMANNED UNDERWATER VEHICLE (UUV) / LOITERING SUBSEA WEAPON</B> WHILE ESCORTING THE MELILLA CONVOY INSIDE THE MARITIME EXCLUSION ZONE (MEZ). ZERO INBOUND RADAR OR MISSILE TRACKS WERE DETECTED PRIOR TO DETONATION, CLOSELY MATCHING THE OCT 3 SUBSEA ATTACK ON MOROCCAN FRIGATE F-615.",
                            "THE FRIGATE HAS SUSTAINED HEAVY AFT STRUCTURAL DAMAGE WITH ACTIVE FIRES AND PROPULSION DAMAGE (SPEED SEVERELY REDUCED); WATERTIGHT BULKHEADS ARE CURRENTLY HOLDING AGAINST UNCONTROLLED FLOODING. INITIAL CASUALTY REPORTS INDICATE <STRONG>27 KILLED AND 43 WOUNDED</STRONG> ABOARD."
                        },
                    },
                },
                callout      =
                "MADRID EMERGENCY CABINET TO CONVENE. HOLD CURRENT ROE AND DO NOT INITIATE OFFENSIVE STRIKES &mdash; IMMEDIATE UNIT SELF-DEFENSE IS AUTHORIZED.",
                footer       = "MOPS // TOP SECRET // FLASH // ESP EYES ONLY",
            },
        },
        {
            id        = "T024_ALG_ART_STRIKE_2",
            atMinutes = 24,
            label     = "Algeria artillery salvo 2 (WCS Land -> Tight)",
            doctrines = {
                { side = "Algeria", mission = "ALG ART STRIKE 2", settings = { weapon_control_status_land = 1 } },
            },
        },
        {
            id        = "T027_MOR_ART_STRIKE_2",
            atMinutes = 27,
            label     = "Morocco artillery salvo 2 (WCS Land -> Tight)",
            doctrines = {
                { side = "Morocco", mission = "MOR ART STRIKE 2", settings = { weapon_control_status_land = 1 } },
            },
        },
        {
            id        = "T028_FRAGO_MEZ_SELFDEFENSE",
            atMinutes = 28,
            label     = "FRAGO 01: Spain->Algeria Unfriendly; authorizes MEZ self-defense & convoy extraction at best speed",
            postures  = {
                { from = "Spain", to = "Algeria", posture = "U" },
            },
            message   = {
                side              = "Spain",
                style             = "FRAGO",
                title             = "FLASH: FRAGO 01 - OPERACION ALBORAN",
                subject           = "SUBJECT: MEZ SELF-DEFENSE AUTHORIZATION // SPS NAVARRA &amp; CONVOY EXTRACTION",
                summaryHeading    = "1. SITUATION UPDATE",
                summaryParagraphs = {
                    "Following the unprovoked subsea UUV attack on <B>SPS Navarra (F-85)</B> near Melilla, Algerian air and naval assets continue aggressive patrols across the Alboran Maritime Exclusion Zone.",
                    "Madrid has re-designated Algerian forces as <B>UNFRIENDLY</B> and authorized the Spanish warships already operating inside the MEZ &mdash; <B>P-47 Intr&eacute;pido</B> and the damaged <B>F-85 Navarra</B> &mdash; to use limited defensive force to safeguard themselves and escort the Army RO/RO transport <B>A-06 Ysabel</B> safely clear of the MEZ."
                },
                sections          = {
                    {
                        heading = "2. COMMANDER'S INTENT & OPERATIONAL ORDERS",
                        bullets = {
                            "<B>PROACTIVE UNIT SELF-DEFENSE (MEZ SHIPS ONLY):</B> <B>P-47 Intr&eacute;pido</B> and <B>F-85 Navarra</B> inside the MEZ are authorized to take proactive defensive measures to protect themselves and <B>A-06 Ysabel</B> against imminent Algerian air, surface, or subsurface threats.",
                            "<B>NAVARRA &amp; CONVOY EXTRACTION:</B> Abort the resupply run to Melilla immediately. <B>F-85 Navarra</B>, <B>P-47 Intr&eacute;pido</B>, and Army RO/RO <B>A-06 Ysabel</B> are ordered to <B>break off and withdraw clear of the MEZ toward Almer&iacute;a at best possible speed</B>.",
                            "<B>CONTAINMENT BOUNDARY:</B> Spanish units outside the MEZ remain on strict defensive posture; cross-border strikes against Algerian territory remain prohibited unless further authorized."
                        },
                    },
                },
                roe               =
                "<B>ROE UPDATE &mdash; ALGERIA DESIGNATED UNFRIENDLY // MEZ SELF-DEFENSE.</B> Warships inside the MEZ (<B>P-47 Intr&eacute;pido</B>, <B>F-85 Navarra</B>) may engage imminent threats interfering with the extraction of the Melilla convoy (<B>A-06 Ysabel</B>) clear of the MEZ toward Almer&iacute;a at best speed.",
                footer            = "EMAD / MOPS MADRID<BR>SECRET // REL ESP // FLASH",
            },
        },
        -- Event-driven posture flip: Algeria -> Spain Hostile ("H") now triggers ONLY when Spain
        -- destroys an Algerian Ship, Submarine, or Facility via ESC.OnAlgerianUnitDestroyed().
        {
            id        = "T045_ALG_STRIKES_1",
            atMinutes = 45,
            label     = "Algeria enables Moroccan base strike & maritime strike 1 (WCS Surface -> Tight)",
            missions  = {
                { side = "Algeria", name = "ALG NAVAL STRIKE 1", active = true },
                { side = "Algeria", name = "ALG BASE STRIKE 1",  active = true },
            },
            doctrines = {
                -- Ensure NAVAL STRIKE switches WCS Surface from Hold (2) -> Tight (1)
                { side = "Algeria", mission = "ALG NAVAL STRIKE 1", settings = { weapon_control_status_surface = 1 } },
            },
        },
        {
            id        = "T048_MOR_NAVAL_STRIKE_1",
            atMinutes = 48,
            label     = "Morocco maritime strike 1 (WCS Surface -> Tight)",
            missions  = {
                { side = "Morocco", name = "MOR NAVAL STRIKE 1", active = true },
            },
            doctrines = {
                { side = "Morocco", mission = "MOR NAVAL STRIKE 1", settings = { weapon_control_status_surface = 1 } },
            },
        },
        {
            id        = "T050_INTEL_MARITIME_DEEP_STRIKES",
            atMinutes = 50,
            label     = "INTEL Update 02: Deep airfield strikes & Maghreb maritime clashes widening",
            message   = {
                side     = "Spain",
                style    = "INTEL",
                title    = "INTEL UPDATE 02 &mdash; WAR WIDENING TO BASES &amp; SEA LANES",
                subject  = "SUBJECT: DEEP AIRFIELD STRIKES &amp; MAGHREB MARITIME CLASHES",
                sections = {
                    {
                        heading    = "1. ESCALATION ASSESSMENT",
                        paragraphs = {
                            "The Algerian&ndash;Moroccan conflict has expanded beyond border artillery duels into operational strikes against airbases and naval task groups.",
                        },
                        bullets    = {
                            "<B>Deep Airfield &amp; Logistics Strikes:</B> Algerian strike packages are pushing deeper against Moroccan airfields and military hubs, while Moroccan F-16s and unmanned systems are contesting the frontier.",
                            "<B>Maritime &amp; Subsurface Activity:</B> Both sides have initiated anti-surface sorties over the western sea lanes, and Algerian surface patrols plus suspected Kilo submarines are tightening their grip across the Alboran MEZ.",
                        },
                    },
                },
                note     =
                "<B>NAVIGATIONAL CAUTION:</B> Expect heavy anti-ship radar emissions along the North African coast. Keep <B>F-85 Navarra</B>, <B>P-47 Intr&eacute;pido</B>, and <B>A-06 Ysabel</B> withdrawing clear of the MEZ toward Almer&iacute;a and monitor merchant traffic closely.",
                footer   = "CIFAS / COVAM CARTAGENA<BR>SECRET // REL ESP // PRIORITY",
            },
        },
        {
            id        = "T077_STATE_OF_WAR",
            atMinutes = 77,
            label     = "De facto state of war Spain-Algeria; Morocco treated as non-allied co-belligerent",
            postures  = {
                { from = "Spain",   to = "Algeria", posture = "H" },
                { from = "Spain",   to = "Morocco", posture = "F" },
                -- Keep Morocco -> Spain Neutral so CMO does NOT treat mutual Friendly
                -- sides as Allies with full shared sensor / Link-16 contact feeds.
                { from = "Morocco", to = "Spain",   posture = "N" },
            },
            message   = {
                side              = "Spain",
                style             = "FRAGO",
                title             = "FLASH: FRAGO 02 - STATE OF WAR // ROE WEAPONS FREE",
                subject           = "SUBJECT: ALGERIAN ESCALATION // CO-BELLIGERENT DECONFLICTION WITH MOROCCO",
                summaryHeading    = "1. STRATEGIC & DIPLOMATIC STATUS",
                summaryParagraphs = {
                    "Algeria has initiated coordinated offensive air and naval strikes against Spanish forces. <B>A de facto state of war now exists between Spain and Algeria.</B>",
                    "Morocco is fighting the same adversary and is considered a <B>co-belligerent</B>, not a formal treaty ally. Diplomatic hostility between Rabat and Algiers does not constitute a combined NATO/bilateral command architecture."
                },
                sections          = {
                    {
                        heading = "2. COMMANDER'S INTENT & DECONFLICTION",
                        bullets = {
                            "<B>NEUTRALIZE ALGERIAN FORCES:</B> Defeat Algerian air, surface, submarine, and missile threats across the Strait and Alboran Sea.",
                            "<B>IFF &amp; SENSOR ISOLATION:</B> Spanish posture toward Moroccan units is set to <B>FRIENDLY</B> to help prevent blue-on-blue engagements, while Moroccan units remain <B>UNINTEGRATED (NEUTRAL)</B> toward Spain &mdash; expect zero Link-16 or tactical radar sharing between Madrid and Rabat.",
                            "<B>AIRSPACE DISCIPLINE:</B> Expect uncoordinated Moroccan CAP/strike sorties near the Strait and Rif corridor; confirm positive identification before engaging ambiguous tracks."
                        },
                    },
                },
                roe               =
                "<B>WEAPONS FREE (VS ALGERIA).</B> All Algerian military air, naval, submarine, and shore units are declared <B>HOSTILE</B>. Moroccan forces are co-belligerent &mdash; do not fire on Moroccan assets.",
                footer            = "EMAD / MOPS MADRID<BR>TOP SECRET // REL ESP // OPERATIONAL IMMEDIATE",
            },
        },
        {
            id             = "T085_SPAIN_REINFORCEMENTS",
            atMinutes      = 85,
            label          = "Transfer all Spain NPC naval/air forces to Spain + FRAGO 03 dispatch",
            sideTransfers  = {
                { from = "Spain NPC", to = "Spain" },
            },
            specialActions = {
                {
                    side            = "Spain",
                    name            = "FRAGO 03 - Mission Briefing",
                    description     =
                    "Re-open FRAGO 03: Full Mobilization mandate, transferred La Flota & Air Force assets, mission priorities, and wartime ROE.",
                    repeatable      = true,
                    useStageMessage = true,
                },
            },
            message        = {
                side = "Spain",
                html = [=[
<DIV style="FONT-SIZE: 16px; MAX-WIDTH: 800px; BORDER-TOP: #7f8c8d 1px solid; FONT-FAMILY: 'Segoe UI', Arial, sans-serif; BORDER-RIGHT: #7f8c8d 1px solid; BACKGROUND: #2f3640; BORDER-BOTTOM: #7f8c8d 1px solid; COLOR: #dcdde1; PADDING-BOTTOM: 25px; PADDING-TOP: 25px; PADDING-LEFT: 25px; BORDER-LEFT: #c0392b 6px solid; LINE-HEIGHT: 1.6; PADDING-RIGHT: 25px">
    <DIV style="MARGIN-BOTTOM: 25px; BORDER-BOTTOM: #c0392b 2px solid; PADDING-BOTTOM: 15px">
        <H1 style="FONT-SIZE: 24px; TEXT-TRANSFORM: uppercase; COLOR: #e74c3c; MARGIN: 0px; LETTER-SPACING: 1px">FLASH: FRAGO 03 &mdash; OPERACI&Oacute;N ALBOR&Aacute;N: FULL MOBILIZATION</H1>
        <P style="FONT-SIZE: 18px; COLOR: #a4b0be; FONT-STYLE: italic; MARGIN: 5px 0px 0px">SUBJECT: GOVERNMENT MANDATE TO BREAK THE ALBORAN MEZ // TRANSFER OF AUTHORITY (TOA) &bull; MOPS / EMAD MADRID</P>
    </DIV>

    <DIV style="MARGIN-BOTTOM: 25px; BACKGROUND: #353b48; COLOR: #dcdde1; PADDING-BOTTOM: 20px; PADDING-TOP: 20px; PADDING-LEFT: 20px; BORDER-LEFT: #e74c3c 4px solid; PADDING-RIGHT: 20px; border-radius: 4px">
        <H3 style="FONT-SIZE: 20px; TEXT-TRANSFORM: uppercase; COLOR: #e74c3c; MARGIN: 0px 0px 10px">1. POLITICAL MANDATE &amp; STRATEGIC SITUATION</H3>
        <P style="FONT-SIZE: 16.5px; MARGIN: 0px 0px 10px">Following deliberate Algerian offensive strikes against Spanish forces, the Council of Ministers has ordered full mobilization of <B>La Flota</B> and the <B>Ej&eacute;rcito del Aire</B>, transferring command of national naval and air formations to your OPCON. Your mandate is to <B>break Algeria's unlawful Maritime Exclusion Zone (MEZ)</B> across the Alboran Sea through measured kinetic action against strictly military Algerian naval, air, and shore assets.</P>
        <P style="FONT-SIZE: 16.5px; MARGIN: 0px 0px 10px">Defense of the <B>Spanish mainland</B>, <B>Ceuta</B>, <B>Melilla</B> (plus the Chafarinas Islands and pe&ntilde;ones), the <B>Balearic Islands</B>, and the <B>Canary Islands</B> is paramount. Ceuta and Melilla must be reinforced, and maritime supply convoys must be escorted safely through once Algerian A2/AD coverage is sufficiently reduced.</P>
        <P style="FONT-SIZE: 16.5px; MARGIN: 0px">Madrid and Rabat have established <B>limited co-belligerency</B> &mdash; <B>not a formal alliance</B>. Bilateral relations remain cold following the suspected Moroccan-orchestrated <B>2026 Ceuta refugee crisis</B>; although Morocco is under heavy pressure and urgently seeking Spanish intervention, Spain's government will not commit fully to Morocco's broader campaign or integrate command networks. Your priority is Spanish sovereignty and opening the Alboran Sea.</P>
    </DIV>

    <DIV style="MARGIN-BOTTOM: 25px; BACKGROUND: #242b33; BORDER: #57606f 1px solid; PADDING: 16px; border-radius: 4px">
        <DIV style="FONT-SIZE: 13px; FONT-WEIGHT: bold; TEXT-TRANSFORM: uppercase; COLOR: #f39c12; MARGIN-BOTTOM: 12px; BORDER-BOTTOM: #57606f 1px solid; PADDING-BOTTOM: 6px; LETTER-SPACING: 0.6px">FIG 1. THEATER TACTICAL CONVERGENCE &amp; OPERATIONAL SECTORS</DIV>
        <TABLE style="WIDTH: 100%; BORDER-COLLAPSE: separate; BORDER-SPACING: 6px; FONT-SIZE: 12.5px; COLOR: #dcdde1">
            <TR>
                <TD style="WIDTH: 33%; VERTICAL-ALIGN: top; BACKGROUND: #1e262f; BORDER-TOP: #3498db 3px solid; PADDING: 10px; border-radius: 3px">
                    <DIV style="FONT-WEIGHT: bold; COLOR: #74b9ff; MARGIN-BOTTOM: 5px">WEST / ATLANTIC APPROACHES</DIV>
                    <UL style="MARGIN: 0px; PADDING-LEFT: 16px; LINE-HEIGHT: 1.45">
                        <LI><B>GCE D&eacute;dalo</B> (LHD, LPD, AOR, 2x FFG NW of Lisbon, deploying S)</LI>
                        <LI><B>S-83 Cosme Garc&iacute;a</B> (SSK, 100 NM S of D&eacute;dalo)</LI>
                        <LI><B>1x F-100 FFG</B> (ex-SNMG-1 W of Ireland &rarr; Rota)</LI>
                        <LI><B>1x BAM OPV</B> (returning Gulf of Guinea)</LI>
                        <LI><B>Gando AB / Ala 46</B> (16x Typhoon T3A) + <B>F-111</B> &amp; Canaries OPVs</LI>
                    </UL>
                </TD>
                <TD style="WIDTH: 34%; VERTICAL-ALIGN: top; BACKGROUND: #1e262f; BORDER-TOP: #e74c3c 3px solid; PADDING: 10px; border-radius: 3px">
                    <DIV style="FONT-WEIGHT: bold; COLOR: #ff7675; MARGIN-BOTTOM: 5px">CENTER / STRAIT &amp; ALBORAN MAIN EFFORT</DIV>
                    <UL style="MARGIN: 0px; PADDING-LEFT: 16px; LINE-HEIGHT: 1.45">
                        <LI><B>F-112</B> (F-110 FFG, Strait overwatch)</LI>
                        <LI><B>Agrupaci&oacute;n MCM &quot;Estrecho&quot;</B> (1x OPV + 3x MCMV clearing Strait)</LI>
                        <LI><B>Mor&oacute;n AB / Ala 11</B> (36x Typhoon, P-8A, C295W, MQ-9B) + <B>NAS Rota</B> + <B>Talavera / Ala 23</B></LI>
                        <LI>Exclave defense &amp; convoy escort once A2/AD degraded</LI>
                    </UL>
                </TD>
                <TD style="WIDTH: 33%; VERTICAL-ALIGN: top; BACKGROUND: #1e262f; BORDER-TOP: #f39c12 3px solid; PADDING: 10px; border-radius: 3px">
                    <DIV style="FONT-WEIGHT: bold; COLOR: #f39c12; MARGIN-BOTTOM: 5px">EAST / BALEARICS &amp; CARTAGENA</DIV>
                    <UL style="MARGIN: 0px; PADDING-LEFT: 16px; LINE-HEIGHT: 1.45">
                        <LI><B>TG 410.1</B> (1x F-100 + 2x F-80 FFG 40 NM E of Cartagena)</LI>
                        <LI><B>S-82 Narciso Monturiol</B> (SSK, Balearics&ndash;Algiers chokepoint)</LI>
                        <LI><B>Agrupaci&oacute;n MCM &quot;Cartagena&quot;</B> (1x OPV + 2x MCMV)</LI>
                        <LI>Returning <B>SNMG-2</B> (1x AOR, 1x F-100 FFG, <B>S-81 Isaac Peral</B>), <B>SNMCMG-2</B> (1x OPV, 1x MCMV), <B>1x F-80 FFG</B> (Ionian Sea) + <B>Albacete</B>, <B>Torrej&oacute;n</B>, <B>Zaragoza</B></LI>
                    </UL>
                </TD>
            </TR>
        </TABLE>
    </DIV>

    <H2 style="FONT-SIZE: 20px; BORDER-BOTTOM: #57606f 1px solid; TEXT-TRANSFORM: uppercase; COLOR: #f39c12; PADDING-BOTTOM: 8px">2. NAVAL FORCES TRANSFERRED TO YOUR COMMAND (LA FLOTA)</H2>
    <UL style="FONT-SIZE: 16px; MARGIN-TOP: 0px; PADDING-LEFT: 25px">
        <LI style="MARGIN-BOTTOM: 8px"><B>GCE D&eacute;dalo (NW of Lisbon):</B> 1x LHD (embarked F-35B &amp; rotary airwing), 1x LPD, 1x AOR, 1x F-100 AEGIS FFG, and 1x F-80 FFG &mdash; sortied from Rota when the crisis flared, now released to deploy south. Embarks a <B>Landing Force</B>: one reinforced Marine Infantry Landing Battalion (<I>Batall&oacute;n Reforzado de Desembarco</I>, TEAR/BRIMAR, ~75 vehicles) + 8&ndash;12 LCM-1E landing craft.</LI>
        <LI style="MARGIN-BOTTOM: 8px"><B>TG 410.1 AAW Barrier (40 NM East of Cartagena):</B> 1x F-100 AEGIS FFG and 2x F-80 FFGs holding an eastern AAW barrier; the returning SNMG-2 detachment is ordered to link up with TG 410.1.</LI>
        <LI style="MARGIN-BOTTOM: 8px"><B>Submarine Flotilla (FLOSUB &mdash; 3x S-80 Plus SSK):</B> <B>S-82 Narciso Monturiol</B> patrolling the Balearic Islands&ndash;Algiers chokepoint; <B>S-83 Cosme Garc&iacute;a</B> screening 100 NM south of GCE D&eacute;dalo off Lisbon; <B>S-81 Isaac Peral</B> racing west from Malta with SNMG-2.</LI>
        <LI style="MARGIN-BOTTOM: 8px"><B>Mine Countermeasures Force (FMCM &mdash; Cartagena):</B> <B>Agrupaci&oacute;n MCM &quot;Estrecho&quot;</B> (1x BAM OPV + 3x Segura-class MCMVs) tasked to keep the Strait of Gibraltar mine-free; <B>Agrupaci&oacute;n MCM &quot;Cartagena&quot;</B> (1x BAM OPV + 2x Segura-class MCMVs) tasked to keep Cartagena and Melilla approaches clear (1x returning MCMV ordered to join upon arrival).</LI>
        <LI style="MARGIN-BOTTOM: 8px"><B>Returning NATO &amp; Overseas Detachments:</B> 1x F-100 AEGIS FFG (ex-SNMG-1, west of Ireland &rarr; Rota); 1x AOR, 1x F-100 AEGIS FFG, and <B>S-81 Isaac Peral</B> (ex-SNMG-2 near Malta &rarr; Cartagena / TG 410.1); 1x BAM OPV and 1x Segura-class MCMV (ex-SNMCMG-2 near Rome); 1x F-80 FFG (ex-Sea Guardian, Ionian Sea); and 1x BAM OPV (ex-CMP, Gulf of Guinea). <B>Integrate these returning vessels into existing task groups upon arrival</B> &mdash; Algerian air, surface, and submarine threats are too severe for isolated warships to survive alone.</LI>
        <LI style="MARGIN-BOTTOM: 8px"><B>Maintenance / Unavailable:</B> 1x F-100 AEGIS FFG (F-104), 1x F-80 FFG (F-84), and 1x LPD (L-51) remain in shipyard maintenance and are unavailable for this campaign.</LI>
    </UL>

    <H2 style="FONT-SIZE: 20px; BORDER-BOTTOM: #57606f 1px solid; TEXT-TRANSFORM: uppercase; COLOR: #f39c12; PADDING-BOTTOM: 8px">3. AIR FORCE WINGS TRANSFERRED TO YOUR COMMAND</H2>
    <DIV style="MARGIN-BOTTOM: 20px; BACKGROUND: #242b33; BORDER: #57606f 1px solid; PADDING: 14px; border-radius: 4px">
        <DIV style="FONT-SIZE: 13px; FONT-WEIGHT: bold; TEXT-TRANSFORM: uppercase; COLOR: #f39c12; MARGIN-BOTTOM: 10px; BORDER-BOTTOM: #57606f 1px solid; PADDING-BOTTOM: 6px; LETTER-SPACING: 0.6px">FIG 2. EJ&Eacute;RCITO DEL AIRE &mdash; OPERATIONAL WINGS</DIV>
        <TABLE style="WIDTH: 100%; BORDER-COLLAPSE: collapse; FONT-SIZE: 13px; COLOR: #dcdde1">
            <TR style="COLOR: #a4b0be; FONT-SIZE: 11px; TEXT-TRANSFORM: uppercase; BORDER-BOTTOM: #3d4854 1px solid">
                <TH style="TEXT-ALIGN: left; PADDING: 5px 6px; WIDTH: 27%">Base / Wing</TH>
                <TH style="TEXT-ALIGN: left; PADDING: 5px 8px; WIDTH: 42%">Assigned Aircraft</TH>
                <TH style="TEXT-ALIGN: left; PADDING: 5px 6px; WIDTH: 31%">Primary Role</TH>
            </TR>
            <TR style="BORDER-BOTTOM: #2d353e 1px solid">
                <TD style="PADDING: 7px 6px"><B style="COLOR: #f39c12">Mor&oacute;n AB</B><BR><SPAN style="FONT-SIZE: 11px; COLOR: #95a5a6">Ala 11</SPAN></TD>
                <TD style="PADDING: 7px 8px">36x Eurofighter Typhoon (111 &amp; 113 Esc), 2x P-8A Poseidon, 3x C295W MPA, 4x MQ-9B SeaGuardian</TD>
                <TD style="PADDING: 7px 6px">Strait/Alboran CAP, QRA, maritime patrol &amp; ASW</TD>
            </TR>
            <TR style="BORDER-BOTTOM: #2d353e 1px solid">
                <TD style="PADDING: 7px 6px"><B style="COLOR: #f39c12">Albacete AB</B><BR><SPAN style="FONT-SIZE: 11px; COLOR: #95a5a6">Ala 14</SPAN></TD>
                <TD style="PADDING: 7px 8px">32x Eurofighter Typhoon (141 Esc T2/T3A + 142 Esc 14x Halc&oacute;n I T4 AESA)</TD>
                <TD style="PADDING: 7px 6px">Counter-air sweep (Su-57E/Su-35S) &amp; standoff strike</TD>
            </TR>
            <TR style="BORDER-BOTTOM: #2d353e 1px solid">
                <TD style="PADDING: 7px 6px"><B style="COLOR: #f39c12">Torrej&oacute;n AB</B><BR><SPAN style="FONT-SIZE: 11px; COLOR: #95a5a6">Ala 12 / 45 Grupo</SPAN></TD>
                <TD style="PADDING: 7px 8px">30x EF-18M Hornet + 3x A330-200 MRTT tankers (hose-and-drogue)</TD>
                <TD style="PADDING: 7px 6px">SEAD/DEAD (HARM), deep strike (Taurus), AShM &amp; AAR</TD>
            </TR>
            <TR style="BORDER-BOTTOM: #2d353e 1px solid">
                <TD style="PADDING: 7px 6px"><B style="COLOR: #f39c12">Zaragoza AB</B><BR><SPAN style="FONT-SIZE: 11px; COLOR: #95a5a6">Ala 15 / Ala 31</SPAN></TD>
                <TD style="PADDING: 7px 8px">30x EF-18M Hornet + 18x A400M Atlas (6 tankers, 12 tactical airlift)</TD>
                <TD style="PADDING: 7px 6px">SEAD/strike, tactical tanker support &amp; exclave airlift</TD>
            </TR>
            <TR style="BORDER-BOTTOM: #2d353e 1px solid">
                <TD style="PADDING: 7px 6px"><B style="COLOR: #f39c12">Talavera la Real AB</B><BR><SPAN style="FONT-SIZE: 11px; COLOR: #95a5a6">Ala 23</SPAN></TD>
                <TD style="PADDING: 7px 8px">4x MQ-9B SkyGuardian</TD>
                <TD style="PADDING: 7px 6px">Persistent ISR &amp; precision coastal/SSM hunting</TD>
            </TR>
            <TR>
                <TD style="PADDING: 7px 6px"><B style="COLOR: #f39c12">Gando AB</B><BR><SPAN style="FONT-SIZE: 11px; COLOR: #95a5a6">Ala 46 (Gran Canaria)</SPAN></TD>
                <TD style="PADDING: 7px 8px">16x Eurofighter Typhoon (462 Esc: 14x T3A + 2x T3AB)</TD>
                <TD style="PADDING: 7px 6px">Canary Islands air defense QRA &amp; mainland reserve pool</TD>
            </TR>
        </TABLE>
    </DIV>

    <H2 style="FONT-SIZE: 20px; BORDER-BOTTOM: #57606f 1px solid; TEXT-TRANSFORM: uppercase; COLOR: #f39c12; PADDING-BOTTOM: 8px">4. MISSION PRIORITIES &amp; OPERATIONAL TASKS</H2>
    <UL style="FONT-SIZE: 16px; MARGIN-TOP: 0px; PADDING-LEFT: 25px">
        <LI style="MARGIN-BOTTOM: 8px"><B>ROLL BACK ENCLAVE-THREATENING SAMS (SEAD / DEAD):</B> Reduce and neutralize Algerian long-range SAM coverage reaching Ceuta, Melilla, and the Alboran Sea.</LI>
        <LI style="MARGIN-BOTTOM: 8px"><B>DESTROY COASTAL SSM BATTERIES:</B> Locate and eliminate mobile coastal anti-ship missile batteries capable of targeting Spanish naval vessels and convoys.</LI>
        <LI style="MARGIN-BOTTOM: 8px"><B>LAYERED AIR DEFENSE (CAP):</B> Establish continuous CAP defending mainland Spain, the Balearic Islands, the Canary Islands, and the Alboran Sea corridor.</LI>
        <LI style="MARGIN-BOTTOM: 8px"><B>SECURE STRAIT ACCESS &amp; BREAK THE MEZ:</B> Guarantee free passage through the Strait of Gibraltar (AAW, ASW, and MCM) and dismantle Algeria's Maritime Exclusion Zone.</LI>
        <LI style="MARGIN-BOTTOM: 8px"><B>REINFORCE &amp; RESUPPLY CEUTA AND MELILLA:</B> Once Algerian A2/AD is sufficiently degraded, escort reinforcement and supply convoys safely into Melilla and Ceuta.</LI>
        <LI style="MARGIN-BOTTOM: 8px"><B>DEGRADE ALGERIAN AIR &amp; NAVAL POWER:</B> Reduce Algerian air and naval capability to operate in the Western Mediterranean and mount offensive strikes against Spanish targets.</LI>
    </UL>

    <H2 style="FONT-SIZE: 20px; BORDER-BOTTOM: #57606f 1px solid; TEXT-TRANSFORM: uppercase; COLOR: #e74c3c; PADDING-BOTTOM: 8px">5. RULES OF ENGAGEMENT (ROE)</H2>
    <P style="FONT-SIZE: 16.5px; BACKGROUND: #c23616; COLOR: #f5f6fa; PADDING-BOTTOM: 15px; PADDING-TOP: 15px; PADDING-LEFT: 15px; BORDER-LEFT: #e84118 4px solid; PADDING-RIGHT: 15px; border-radius: 4px">
        Weapons are <B>FREE</B> against strictly military Algerian naval, submarine, air, air-defense, and shore units.<BR><BR>
        Striking civilian infrastructure, commercial shipping, civilian airliners, or non-military economic targets is <B>strictly prohibited</B>.<BR><BR>
        Do <B>not</B> engage Moroccan units. Maintain positive target identification before firing near contested corridors.
    </P>

    <DIV style="FONT-SIZE: 15px; COLOR: #dcdde1; BACKGROUND: #242b33; PADDING: 12px 15px; BORDER-LEFT: #f39c12 4px solid; border-radius: 3px; MARGIN-TOP: 20px">
        <B style="COLOR: #f39c12">FORTHCOMING INTELLIGENCE DISPATCH:</B> A separate <B>Enemy Intelligence Briefing</B> will follow shortly, detailing the Algerian Order of Battle (OOB), key adversary weapon systems, and the current situation on the ground.
    </DIV>

    <DIV style="FONT-SIZE: 16px; MARGIN-TOP: 25px; FONT-WEIGHT: bold; COLOR: #e74c3c; TEXT-ALIGN: right">MOPS / EMAD MADRID<BR>TOP SECRET // REL ESP // OPERATIONAL IMMEDIATE</DIV>
</DIV>]=],
            },
        },
        {
            id             = "T087_INTEL_ALGERIA_BRIEFING",
            atMinutes      = 87,
            label          = "Transmit Algerian Order of Battle & conflict escalation INTEL briefing",
            specialActions = {
                {
                    side            = "Spain",
                    name            = "Algerian INTEL briefing",
                    description     =
                    "Re-open the CIFAS / MOPS Algerian Order of Battle, tactical map, and Maghreb conflict escalation briefing.",
                    repeatable      = true,
                    useStageMessage = true,
                },
            },
            message        = {
                side = "Spain",
                html = [=[
<DIV style="FONT-SIZE: 16px; MAX-WIDTH: 800px; BORDER-TOP: #7f8c8d 1px solid; FONT-FAMILY: 'Segoe UI', Arial, sans-serif; BORDER-RIGHT: #7f8c8d 1px solid; BACKGROUND: #2f3640; BORDER-BOTTOM: #7f8c8d 1px solid; COLOR: #dcdde1; PADDING-BOTTOM: 25px; PADDING-TOP: 25px; PADDING-LEFT: 25px; BORDER-LEFT: #f39c12 6px solid; LINE-HEIGHT: 1.6; PADDING-RIGHT: 25px">
    <DIV style="MARGIN-BOTTOM: 25px; BORDER-BOTTOM: #f39c12 2px solid; PADDING-BOTTOM: 15px">
        <H1 style="FONT-SIZE: 24px; TEXT-TRANSFORM: uppercase; COLOR: #f39c12; MARGIN: 0px; LETTER-SPACING: 1px">INTEL BRIEF: ALGERIAN ORDER OF BATTLE &amp; CONFLICT ASSESSMENT</H1>
        <P style="FONT-SIZE: 18px; COLOR: #a4b0be; FONT-STYLE: italic; MARGIN: 5px 0px 0px">SUBJECT: ESTIMATED ADVERSARY FORCES, MARITIME POSTURE &amp; ESCALATION OUTLOOK &bull; CIFAS / MOPS MADRID</P>
    </DIV>

    <DIV style="MARGIN-BOTTOM: 25px; TEXT-ALIGN: center">
        <IMG style="MAX-WIDTH: 760px; BORDER: #57606f 1px solid; HEIGHT: auto; WIDTH: 100%; border-radius: 4px" src="https://lh3.googleusercontent.com/d/1SWCmViHce2jun2jPObLMica_F_U_l09l=w1000?authuser=0" alt="Fig 1. Algeria Major Bases, Known SAM Sites and Suspected SSM Batteries">
        <P style="FONT-SIZE: 13.5px; MARGIN-TOP: 6px; COLOR: #95a5a6; TEXT-ALIGN: center">Algerian major air and naval bases, MEZ patrol sector, and partial ELINT/IMINT fixes. Spanish intelligence has located roughly 50% of Algerian SAM and coastal CM-302 SSM batteries; silent and mobile units remain unlocated.</P>
    </DIV>

    <H2 style="FONT-SIZE: 20px; BORDER-BOTTOM: #57606f 1px solid; TEXT-TRANSFORM: uppercase; COLOR: #f39c12; PADDING-BOTTOM: 8px">1. ESTIMATED ALGERIAN ORDER OF BATTLE</H2>
    <P style="FONT-SIZE: 16.5px; MARGIN-BOTTOM: 12px">Spanish intelligence holds an incomplete picture of active Algerian wartime deployments across North Africa. Active emissions are intermittent, mobile launchers are dispersing, and vessel sortied counts remain unconfirmed; all figures and suspected dispositions below represent working estimates.</P>

    <P style="FONT-SIZE: 16.5px; MARGIN-BOTTOM: 6px"><B style="COLOR: #f39c12">AIR FORCE (AAF &mdash; ~180&ndash;210 COMBAT AIRCRAFT)</B></P>
    <UL style="FONT-SIZE: 16px; MARGIN-TOP: 0px; PADDING-LEFT: 25px">
        <LI style="MARGIN-BOTTOM: 6px"><B>5th-Gen &amp; Heavy Air Superiority:</B> Roughly one squadron of <B>Su-57E</B> stealth fighters (exact basing locations remain concealed/unconfirmed) and a Russian-accelerated regiment of <B>Su-35S</B>, backed by an estimated <B>~65&ndash;75 Su-30MKA</B> multirole fighters dispersed across major northern and interior airbases.</LI>
        <LI style="MARGIN-BOTTOM: 6px"><B>Strike, SEAD &amp; Tactical Aviation:</B> Approximately <B>~20&ndash;25 Su-34ME</B>, <B>~20+ MiG-29M/M2</B> forward-staged near Oran within rapid reach of Melilla and the Alboran Sea, and <B>~25&ndash;30 Su-24MK2</B> strike/SEAD bombers operating from Laghouat and Mecheria.</LI>
        <LI style="MARGIN-BOTTOM: 6px"><B>Support, ISR &amp; Unmanned:</B> <B>Il-78 Midas</B> aerial tankers and <B>Il-20M</B> ELINT aircraft staging through Boufarik and Bousfer, supported by ~50 armed MALE UCAVs and dispersed <B>Geran-2</B> loitering munition batteries.</LI>
    </UL>

    <P style="FONT-SIZE: 16.5px; MARGIN-BOTTOM: 6px"><B style="COLOR: #f39c12">NAVAL FORCES (QJJ &mdash; MERS EL K&Eacute;BIR, ALGIERS, JIJEL)</B></P>
    <UL style="FONT-SIZE: 16px; MARGIN-TOP: 0px; PADDING-LEFT: 25px">
        <LI style="MARGIN-BOTTOM: 6px"><B>Submarines (8x Kilo-class SSK):</B> Operated from Mers El K&eacute;bir, including <B>two fast-tracked Improved Project 636.3</B> boats (<I>Tassili</I> and <I>Aur&egrave;s</I>) assessed to embark <B>non-export, full-range Russian Kalibr</B> land-attack and anti-ship cruise missiles (the six older Kilos carry shorter-range export Kalibr variants). Patrol zones are unconfirmed; expect submarines along the Alboran approaches, Strait corridor, and Balearic&ndash;Algiers axis.</LI>
        <LI style="MARGIN-BOTTOM: 6px"><B>Surface Combatants:</B> Modernized escorts comprising <B>2x MEKO A-200AN</B> frigates, <B>2x fast-tracked Project 20382</B> stealth corvettes, ~6 Chinese-built <B>C28A / Type 056</B> corvettes, amphibious command ship <I>Kalaat B&eacute;ni Abb&egrave;s</I> (believed near Algiers), older Koni frigates, Nanuchka II missile corvettes, and roughly a dozen <B>Osa II / Djebel Chenoua</B> fast attack craft.</LI>
        <LI style="MARGIN-BOTTOM: 6px"><B>Suspected Maritime Dispositions:</B> Major frigate and corvette groups are assessed patrolling the central and western Alboran Sea under the coastal SAM umbrella, while Algerian <B>Osa II</B> and <B>Nanuchka</B> FACs are suspected of operating close to the coast and inside or near the edges of the declared MEZ. Exact hull counts deployed at sea remain unknown.</LI>
    </UL>

    <P style="FONT-SIZE: 16.5px; MARGIN-BOTTOM: 6px"><B style="COLOR: #f39c12">AIR DEFENSE &amp; COASTAL ANTI-SHIP MISSILES (IADS / A2/AD)</B></P>
    <UL style="FONT-SIZE: 16px; MARGIN-TOP: 0px; PADDING-LEFT: 25px">
        <LI style="MARGIN-BOTTOM: 6px"><B>Strategic &amp; Theater SAM Belt:</B> Estimated <B>~6&ndash;8 S-400</B>, <B>~10&ndash;12 S-300PMU-2 / HQ-9B</B>, and <B>~3 S-350 Vityaz</B> anti-cruise-missile battalions protecting Oran, Mers El K&eacute;bir, Algiers, and interior airfields, layered with Buk-M3/M2E, Pantsir-SM/S1E, Tor-M2KM, and Krasukha-4/Murmansk-BN EW sites. Only roughly <B>50%</B> of long-range batteries are fixed on Fig 1; silent mobile sites must be assumed active.</LI>
        <LI style="MARGIN-BOTTOM: 6px"><B>Coastal AShM Batteries:</B> Estimated <B>~6&ndash;8 mobile CM-302 (YJ-12B)</B> supersonic coastal anti-ship missile batteries (~155 NM range) deployed between Ghazaouet, Beni Saf, Oran, and Algiers. Approximately half are tentatively located; the remaining launchers are dispersed and unlocated.</LI>
    </UL>

    <P style="FONT-SIZE: 16.5px; MARGIN-BOTTOM: 6px"><B style="COLOR: #f39c12">LAND FORCES &amp; THEATER FIRES</B></P>
    <UL style="FONT-SIZE: 16px; MARGIN-TOP: 0px; PADDING-LEFT: 25px">
        <LI style="MARGIN-BOTTOM: 8px"><B>Mechanized Spearheads &amp; Deep Fires:</B> Heavily mechanized divisions (<B>~1,400&ndash;1,600 MBTs</B>, led by T-90SA and upgraded T-72M1M with BMPT-72 support) concentrated in the 2nd (Oran) and 3rd (B&eacute;char) Military Regions facing Morocco, backed by an estimated <B>~50&ndash;60 Iskander-E</B> tactical ballistic missile TELs, over 100 heavy MLRS launchers (<B>BM-30 Smerch</B>, <B>SR-5</B>, <B>TOS-1A</B>), and <B>Geran-2</B> drone batteries.</LI>
    </UL>

    <H2 style="FONT-SIZE: 20px; BORDER-BOTTOM: #57606f 1px solid; TEXT-TRANSFORM: uppercase; COLOR: #f39c12; PADDING-BOTTOM: 8px">2. ALGERIA&ndash;MOROCCO WAR STATUS &amp; ESCALATION OUTLOOK</H2>
    <P style="FONT-SIZE: 16.5px; MARGIN-BOTTOM: 10px">Fighting across the Algerian&ndash;Moroccan frontier is climbing rapidly up the escalation ladder. What began as long-range BVR fighter skirmishes and limited short-range border artillery has already expanded through heavier MLRS salvos, one-way attack drones, and strikes against frontier military zones and maritime targets.</P>
    <P style="FONT-SIZE: 16.5px; MARGIN-BOTTOM: 10px">At the current tempo, CIFAS assesses that Algerian strike targeting will widen well inland shortly &mdash; expanding to major Moroccan airbases, military logistics depots, broader naval engagements, and <B>Iskander-E ballistic missile</B> strikes against critical strategic facilities.</P>
    <P style="FONT-SIZE: 16.5px; MARGIN-BOTTOM: 10px">While Moroccan air defense and frontier forces have absorbed the opening blows, CIFAS does <B>not expect a full-scale Algerian mechanized push across the border until Algiers secures air superiority over the frontier</B> (estimated <B>2 to 5 days</B> at current attrition rates). Once Algeria commits its fully mobilized army, however, intelligence estimates that <B>without Spanish intervention, Morocco will lose the war within 1 to 3 weeks</B>.</P>
    <P style="FONT-SIZE: 16.5px; MARGIN-BOTTOM: 16px">At the strategic level, CIFAS and allied assessments judge that this confrontation has been <B>deliberately engineered and enabled by Moscow</B> to draw Spanish and broader NATO attention and maritime capacity toward Europe's southern flank &mdash; evidenced by Russia's UN Security Council veto collapsing MINURSO and its accelerated 2027&ndash;2028 deliveries of Su-57E, S-400, Project 20382 corvettes, and non-export Kalibr-armed Improved Kilo submarines to Algiers.</P>

    <DIV style="FONT-SIZE: 16px; BACKGROUND: #353b48; COLOR: #dcdde1; PADDING: 16px 20px; BORDER-LEFT: #f39c12 4px solid; border-radius: 4px; MARGIN-TOP: 10px">
        <H3 style="FONT-SIZE: 18px; TEXT-TRANSFORM: uppercase; COLOR: #f39c12; MARGIN: 0px 0px 8px">3. ASSESSED ALGERIAN INTENT TOWARD SPAIN</H3>
        <P style="FONT-SIZE: 16px; MARGIN: 0px 0px 10px">Algiers remains acutely concerned about avoiding actions that could trigger NATO Article 5 intervention. Intelligence expects Algeria to keep its primary operational focus on defeating Morocco while attempting to confine hostilities with Spain to airspace clashes and the Alboran MEZ.</P>
        <P style="FONT-SIZE: 16px; MARGIN: 0px">However, if Spanish forces begin striking mainland Algerian assets or engaging the Algerian Navy in earnest, Algiers is assessed likely to widen its maritime target selection and launch coordinated naval and air strikes directly against Spanish warships across the Western Mediterranean.</P>
    </DIV>

    <DIV style="FONT-SIZE: 16px; MARGIN-TOP: 25px; FONT-WEIGHT: bold; COLOR: #f39c12; TEXT-ALIGN: right">CIFAS / MOPS INTEL DIVISION MADRID<BR>TOP SECRET // REL ESP // EYES ONLY</DIV>
</DIV>]=],
            },
        },
        {
            id        = "T090_INTEL_DAT_IADS_NODES",
            atMinutes = 90,
            label     = "INTEL Supplement: Algerian IADS Command Bunkers & SAM Ordnance Depots (SEAD/DEAD guidance)",
            message   = {
                side         = "Spain",
                style        = "INTEL",
                accentColor  = "#e85d04",
                headingColor = "#ff7b00",
                noteBg       = "#9e3b00",
                noteColor    = "#fff6e5",
                noteBorder   = "#ff9f1c",
                title        = "IMPORTANT INTEL SUPPLEMENT &mdash; ALGERIAN IADS COMMAND &amp; LOGISTICS ARCHITECTURE",
                subject      = "SUBJECT: DAT SECTOR COMMAND BUNKERS &amp; SAM ORDNANCE DEPOTS // SEAD/DEAD TARGETING GUIDANCE",
                sections     = {
                    {
                        heading    = "1. ALGERIAN IADS STRUCTURAL NODES",
                        paragraphs = {
                            "Pre-war overhead imagery and Allied SIGINT correlation have confirmed and fixed the structural command and sustainment backbone of Algeria's <B>D&eacute;fense A&eacute;rienne du Territoire (DAT)</B> on your tactical display. Attrition against individual forward TELs alone will not collapse the integrated air defense network while these rear nodes remain operational.",
                        },
                        bullets    = {
                            "<B>Sector &amp; National Air Defense Command Bunkers (Oran, Tlemcen, R&eacute;gha&iuml;a, B&eacute;char):</B> Neutralizing regional command bunkers fractures sector-level emission discipline and failover, forcing surviving radar crews into isolated, uncoordinated transmissions with exploitable blind spots.",
                            "<B>Air Defense Missile Depots &amp; Logistics Complexes (Sidi Bel Abb&egrave;s, Mascara, Blida, Ain Oussera):</B> Leaving these logistics hubs intact enables Algeria to reload depleted frontline launchers and reconstitute lost air-defense coverage over time.",
                        },
                    },
                    {
                        heading    = "2. WEAPONEERING &amp; POINT-DEFENSE WARNING",
                        paragraphs = {
                            "Both command bunkers and missile ordnance depots are heavily reinforced concrete structures defended by dedicated overlapping medium- and short-range SAM rings (<B>Buk-M3/M2E</B>, <B>Tor-M2KM</B>, and <B>Pantsir-SM/S1E</B>). Allocate heavy standoff penetrators (<B>Taurus KEPD-350</B>) or <B>2,000-lb class precision munitions</B>.",
                        },
                    },
                },
                note         =
                "<B>STRIKE PRIORITIZATION:</B> Degrading Western Sector command bunkers (<B>Oran</B>, <B>Tlemcen</B>) breaks early-warning synchronization over the Alboran Sea and Melilla corridor, while interdicting <B>Sidi Bel Abb&egrave;s</B>, <B>Mascara</B>, and central missile depots cuts off frontline SAM reloads and replacements.",
                footer       = "CIFAS / MOPS INTEL DIVISION MADRID<BR>TOP SECRET // REL ESP // PRIORITY",
            },
        },
        {
            id             = "T092_FRAGO_LOGISTICS_TASKING",
            atMinutes      = 92,
            label          = "FRAGO 04: Joint Logistics Tasking (Ceuta, Melilla, L-61 UNREP, EF-18M rebasing & OT tracker)",
            specialActions = {
                {
                    side            = "Spain",
                    name            = "FRAGO 04 - Logistics Tasking",
                    description     =
                    "Re-open FRAGO 04: Ceuta & Melilla reinforcement, L-61 Juan Carlos I F-35B UNREP, optional EF-18M forward rebasing, and Objective Tracker guidance.",
                    repeatable      = true,
                    useStageMessage = true,
                },
            },
            message        = {
                side = "Spain",
                html = [=[
<DIV
        style="FONT-SIZE: 16px; MAX-WIDTH: 800px; BORDER-TOP: #7f8c8d 1px solid; FONT-FAMILY: 'Segoe UI', Arial, sans-serif; BORDER-RIGHT: #7f8c8d 1px solid; BACKGROUND: #2f3640; BORDER-BOTTOM: #7f8c8d 1px solid; COLOR: #dcdde1; PADDING-BOTTOM: 25px; PADDING-TOP: 25px; PADDING-LEFT: 25px; BORDER-LEFT: #f1bf00 6px solid; LINE-HEIGHT: 1.6; PADDING-RIGHT: 25px">
        <DIV style="MARGIN-BOTTOM: 22px; BORDER-BOTTOM: #f1bf00 2px solid; PADDING-BOTTOM: 14px">
            <H1 style="FONT-SIZE: 24px; TEXT-TRANSFORM: uppercase; COLOR: #f1bf00; MARGIN: 0px; LETTER-SPACING: 1px">
                FRAGO 04 &mdash; JOINT LOGISTICS &amp; SUSTAINMENT TASKING</H1>
            <P style="FONT-SIZE: 17px; COLOR: #a4b0be; FONT-STYLE: italic; MARGIN: 5px 0px 0px">SUBJECT: EXCLAVE
                REINFORCEMENT, AT-SEA F-35B UNREP &amp; FORWARD AIRBASE REBASING &bull; MOPS LOGISTICS MADRID</P>
        </DIV>

        <DIV
            style="MARGIN-BOTTOM: 22px; BACKGROUND: #353b48; COLOR: #dcdde1; PADDING: 16px 20px; BORDER-LEFT: #f1bf00 4px solid; border-radius: 4px">
            <H3 style="FONT-SIZE: 18px; TEXT-TRANSFORM: uppercase; COLOR: #f1bf00; MARGIN: 0px 0px 8px">1. PRIMARY
                LOGISTICS OBJECTIVES</H3>
            <P style="FONT-SIZE: 16px; MARGIN: 0px 0px 10px">Breaking Algeria's Maritime Exclusion Zone is only half the
                mandate. Once enemy A2/AD coverage over the Strait and Alboran Sea is degraded enough to open safe
                transit corridors, execute the following <B>three sustainment operations</B>:</P>
            <UL style="FONT-SIZE: 15.5px; MARGIN: 0px; PADDING-LEFT: 22px">
                <LI style="MARGIN-BOTTOM: 10px"><B style="COLOR: #74b9ff">REINFORCE &amp; RESUPPLY CEUTA (<I>L-52
                            Castilla, GCE Dédalo TF</I>):</B> Embarked with <B>BRIMAR mechanized infantry</B>,
                    <B>Mistral III
                        MANPADS/ATLAS</B> air defenses, and <B>10&times; ISO 10ft supply containers</B> (food, water,
                    field hospital, generators, Hesco barriers, ammo, SAM reloads, and civil defense shelters). Escort
                    <I>L-52 Castilla</I> to <B>Ceuta</B> and unload troops, GBAD, and all ten containers ashore.
                </LI>
                <LI style="MARGIN-BOTTOM: 10px"><B style="COLOR: #74b9ff">REINFORCE &amp; RESUPPLY MELILLA (<I>A-06
                            Ysabel</I>):</B> If the Army RO/RO survives the opening MEZ extraction, escort <I>A-06
                        Ysabel</I> back to <B>Melilla</B> once threats are suppressed and unload her embarked <B>Army
                        mechanized infantry</B>, <B>Mistral III</B>, <B>NASAMS II</B> battery, and <B>10&times; ISO 10ft
                        supply containers</B> (ashore or into Melilla Forward Airfield).</LI>
                <LI style="MARGIN-BOTTOM: 4px"><B style="COLOR: #74b9ff">L-61 <I>JUAN CARLOS I</I> F-35B UNREP (<I>A-15
                            Cantabria</I>):</B> <I>A-15 Cantabria</I> is docked at <B>Base Naval de Rota</B>. Load all
                    <B>10&times; ISO 10ft 9&ordf; Escuadrilla / F-35B containers</B> aboard <I>Cantabria</I>, sail to
                    rendezvous within <B>2 NM of <I>L-61 Juan Carlos I</I></B>, and complete underway replenishment to
                    replenish AIM-120D, AIM-9X, AARGM-ER, GBU-53 SDB-II, GBU-32/12/49, and 25mm GAU-22/A magazines.
                    (<I>Note:</I> <B>CH-47F Chinooks</B> at Colmenar Viejo AB may also be flown south to Rota or the
                    amphibious ships to assist with ship-to-shore troop and light-equipment lift.)
                </LI>
            </UL>
        </DIV>

        <H2
            style="FONT-SIZE: 19px; BORDER-BOTTOM: #57606f 1px solid; TEXT-TRANSFORM: uppercase; COLOR: #00d2ff; PADDING-BOTTOM: 6px; MARGIN-BOTTOM: 10px">
            2. OPTIONAL &mdash; FORWARD EF-18M REBASING</H2>
        <P style="FONT-SIZE: 15.5px; MARGIN: 0px 0px 10px">Rebasing EF-18M planes sharply cuts sortie turnaround times
            into the Alboran Sea and Algeria:</P>
        <UL style="FONT-SIZE: 15.5px; MARGIN: 0px 0px 18px; PADDING-LEFT: 22px">
            <LI style="MARGIN-BOTTOM: 8px"><B>Ala 15 EF-18M Package (<I>Zaragoza AB</I>):</B> Airlift all <B>5&times;
                    ISO 10ft containers</B> (Ground Crew &amp; GSE, Spares &amp; Avionics, 3&times; Ordnance) using
                <B>A.400M Atlas</B> transports to <B>San Javier AB (Cartagena)</B> or <B>Mor&oacute;n AB (Ala 11)</B>.
            </LI>
            <LI style="MARGIN-BOTTOM: 4px"><B>Ala 12 EF-18M Package (<I>Torrej&oacute;n AB</I>):</B> Same <B>5&times;
                    ISO 10ft containers</B> airlifted to <B>San Javier AB</B> or <B>Mor&oacute;n AB</B>.</LI>
            <LI style="MARGIN-BOTTOM: 0px"><B>Effect:</B> Once all five containers for a wing arrive at either southern
                base, EF-18M aircraft can operate lot closer to frontline.</LI>
        </UL>

        <DIV
            style="FONT-SIZE: 15.5px; BACKGROUND: #1e2d3d; COLOR: #f0f4f8; PADDING: 14px 18px; BORDER-LEFT: #00d2ff 4px solid; border-radius: 4px; MARGIN-BOTTOM: 18px">
            <B style="COLOR: #00d2ff">LIVE OBJECTIVE TRACKING:</B> Special Action <B>&quot;Operational Objectives
                (MOPS)&quot;</B> available.
        </DIV>

        <DIV
            style="FONT-SIZE: 15.5px; BACKGROUND: #1e4620; COLOR: #e8f5e9; PADDING: 14px 18px; BORDER-LEFT: #00e676 4px solid; border-radius: 4px">
            <B style="COLOR: #00e676">STRATEGIC ENDSTATE:</B> Achieving operational superiority across the Alboran Sea,
            degrading Algeria's coastal A2/AD network, and sustaining Spanish forces ashore and afloat will compel
            <B>Algiers to sue for a ceasefire</B>.
        </DIV>

        <DIV style="FONT-SIZE: 15px; MARGIN-TOP: 22px; FONT-WEIGHT: bold; COLOR: #f1bf00; TEXT-ALIGN: right">MOPS
            LOGISTICS / EMAD MADRID<BR>SECRET // REL ESP // PRIORITY</DIV>
    </DIV>]=],
            },
        },
        {
            id        = "T104_MOR_ART_STRIKE_3",
            atMinutes = 104,
            label     = "Morocco artillery salvo 3 (WCS Land -> Tight)",
            doctrines = {
                { side = "Morocco", mission = "MOR ART STRIKE 3", settings = { weapon_control_status_land = 1 } },
            },
        },
        {
            id               = "T120_ALG_ART_STRIKE_3",
            atMinutes        = 120,
            label            =
            "Algeria artillery salvo 3 (WCS Land -> Tight) + Kilo runway cruise-missile strikes (WCS Land -> Free)",
            missionTransfers = {
                { side = "Algeria", from = "ALG SUB PATROL 1", to = "ALG SUB STRIKE 1", activateTarget = true, deactivateSource = true },
                { side = "Algeria", from = "ALG SUB PATROL 2", to = "ALG SUB STRIKE 2", activateTarget = true, deactivateSource = true },
                { side = "Algeria", from = "ALG SUB PATROL 3", to = "ALG SUB STRIKE 3", activateTarget = true, deactivateSource = true },
                { side = "Algeria", from = "ALG SUB PATROL 4", to = "ALG SUB STRIKE 4", activateTarget = true, deactivateSource = true },
            },
            doctrines        = {
                { side = "Algeria", mission = "ALG ART STRIKE 3", settings = { weapon_control_status_land = 1 } },
                { side = "Algeria", mission = "ALG SUB STRIKE 1", settings = { weapon_control_status_land = 0 } },
                { side = "Algeria", mission = "ALG SUB STRIKE 2", settings = { weapon_control_status_land = 0 } },
                { side = "Algeria", mission = "ALG SUB STRIKE 3", settings = { weapon_control_status_land = 0 } },
                { side = "Algeria", mission = "ALG SUB STRIKE 4", settings = { weapon_control_status_land = 0 } },
            },
            wraOverrides     = {
                -- DB3K SS-N-30 (3M14TE DBID 3272 / 3M14 DBID 2713) default to "Do Not Use" against Runway/Taxiway target types
                {
                    side = "Algeria",
                    mission = "ALG SUB STRIKE 1",
                    weaponDbids = { 3272, 2713 },
                    targetTypes = { 5200, 5201, 5202, 5203, 5801 },
                    wra = { "max", "max", "max", "inherit" },
                },
                {
                    side = "Algeria",
                    mission = "ALG SUB STRIKE 2",
                    weaponDbids = { 3272, 2713 },
                    targetTypes = { 5200, 5201, 5202, 5203, 5801 },
                    wra = { "max", "max", "max", "inherit" },
                },
                {
                    side = "Algeria",
                    mission = "ALG SUB STRIKE 3",
                    weaponDbids = { 3272, 2713 },
                    targetTypes = { 5200, 5201, 5202, 5203, 5801 },
                    wra = { "max", "max", "max", "inherit" },
                },
                {
                    side = "Algeria",
                    mission = "ALG SUB STRIKE 4",
                    weaponDbids = { 3272, 2713 },
                    targetTypes = { 5200, 5201, 5202, 5203, 5801 },
                    wra = { "max", "max", "max", "inherit" },
                },
            },
            manualSalvos     = {
                { side = "Algeria", mission = "ALG SUB STRIKE 1", weaponDbids = { 3272, 2713 } },
                { side = "Algeria", mission = "ALG SUB STRIKE 2", weaponDbids = { 3272, 2713 } },
                { side = "Algeria", mission = "ALG SUB STRIKE 3", weaponDbids = { 3272, 2713 } },
                { side = "Algeria", mission = "ALG SUB STRIKE 4", weaponDbids = { 3272, 2713 } },
            },
        },
        {
            id        = "T125_INTEL_HEAVY_SALVOS_NAVAL_SURGE",
            atMinutes = 125,
            label     = "INTEL Update 03: Third-wave frontier salvos, Kilo LACM threat & Algerian ASuW sortie surge",
            message   = {
                side     = "Spain",
                style    = "INTEL",
                title    = "INTEL UPDATE 03 &mdash; HEAVY SALVOS &amp; MARITIME STRIKE SURGE",
                subject  = "SUBJECT: THIRD-WAVE BORDER FIRES &amp; ALGERIAN ASUW / SUBMARINE SORTIE GENERATION",
                sections = {
                    {
                        heading    = "1. SIGINT &amp; BATTLEFIELD WARNING",
                        paragraphs = {
                            "Third-wave long-range fires and maritime strike preparations indicate both Maghreb militaries are committing deeper reserves.",
                        },
                        bullets    = {
                            "<B>Heavy Frontier Salvos &amp; Submarine Cruise Missiles:</B> Renewed Moroccan and Algerian rocket/ballistic fire units are engaging deeper staging and logistics nodes, while acoustic/SIGINT intelligence warns Algerian Kilo submarines are shifting posture to launch Kalibr cruise-missile salvos against Moroccan airbases.",
                            "<B>Algerian ASuW Sortie Surge:</B> SIGINT from interior airfields (<B>Ain Oussera</B>, <B>Laghouat</B>, <B>Ouargla</B>) detects fresh Su-34ME, Su-30MKA, and Su-24MK2 maritime strike flights preparing to launch, widening anti-ship reach across the Western Mediterranean.",
                        },
                    },
                },
                note     =
                "<B>FORCE PROTECTION ADVISORY:</B> Ensure AEGIS and F-110 air-defense pickets screen returning naval detachments and Alboran patrols against expanded standoff AShM raids.",
                footer   = "CIFAS / COVAM CARTAGENA<BR>SECRET // REL ESP // PRIORITY",
            },
        },
        {
            id        = "T130_ALG_NAVAL_STRIKE_2",
            atMinutes = 130,
            label     = "Algeria maritime strike 2 vs Morocco (WCS Surface -> Tight)",
            missions  = {
                { side = "Algeria", name = "ALG NAVAL STRIKE 2", active = true },
            },
            doctrines = {
                { side = "Algeria", mission = "ALG NAVAL STRIKE 2", settings = { weapon_control_status_surface = 1 } },
            },
        },
        {
            id        = "T137_MOR_NAVAL_STRIKE_2",
            atMinutes = 137,
            label     = "Morocco maritime strike 2 (WCS Surface -> Tight)",
            missions  = {
                { side = "Morocco", name = "MOR NAVAL STRIKE 2", active = true },
            },
            doctrines = {
                { side = "Morocco", mission = "MOR NAVAL STRIKE 2", settings = { weapon_control_status_surface = 1 } },
            },
        },
        {
            id           = "T142_ALG_SUB_RELOAD_SALVO",
            atMinutes    = 142,
            label        = "Algeria Kilo reload salvo: allocate reloaded Kalibr/Sagaris rounds on ALG SUB STRIKE 1..4",
            manualSalvos = {
                { side = "Algeria", mission = "ALG SUB STRIKE 1", weaponDbids = { 3272, 2713 } },
                { side = "Algeria", mission = "ALG SUB STRIKE 2", weaponDbids = { 3272, 2713 } },
                { side = "Algeria", mission = "ALG SUB STRIKE 3", weaponDbids = { 3272, 2713 } },
                { side = "Algeria", mission = "ALG SUB STRIKE 4", weaponDbids = { 3272, 2713 } },
            },
        },
        {
            id           = "T152_ALG_SUB_RELOAD_SWEEP",
            atMinutes    = 152,
            label        =
            "Algeria Kilo final reload sweep: allocate any remaining reloaded Kalibr/Sagaris rounds on ALG SUB STRIKE 1..4",
            manualSalvos = {
                { side = "Algeria", mission = "ALG SUB STRIKE 1", weaponDbids = { 3272, 2713 } },
                { side = "Algeria", mission = "ALG SUB STRIKE 2", weaponDbids = { 3272, 2713 } },
                { side = "Algeria", mission = "ALG SUB STRIKE 3", weaponDbids = { 3272, 2713 } },
                { side = "Algeria", mission = "ALG SUB STRIKE 4", weaponDbids = { 3272, 2713 } },
            },
        },
        {
            id               = "T155_ALG_NAVAL_STRIKE_3",
            atMinutes        = 155,
            label            =
            "Algeria maritime strike 3 vs Morocco & Spain (WCS Surface -> Tight) + Kilos return to patrol (WCS Land & Surface -> Tight)",
            missions         = {
                { side = "Algeria", name = "ALG NAVAL STRIKE 3", active = true },
            },
            missionTransfers = {
                { side = "Algeria", from = "ALG SUB STRIKE 1", to = "ALG SUB PATROL 1", activateTarget = true, deactivateSource = true },
                { side = "Algeria", from = "ALG SUB STRIKE 2", to = "ALG SUB PATROL 2", activateTarget = true, deactivateSource = true },
                { side = "Algeria", from = "ALG SUB STRIKE 3", to = "ALG SUB PATROL 3", activateTarget = true, deactivateSource = true },
                { side = "Algeria", from = "ALG SUB STRIKE 4", to = "ALG SUB PATROL 4", activateTarget = true, deactivateSource = true },
            },
            doctrines        = {
                { side = "Algeria", mission = "ALG NAVAL STRIKE 3", settings = { weapon_control_status_surface = 1 } },
                { side = "Algeria", mission = "ALG SUB PATROL 1",   settings = { weapon_control_status_land = 1, weapon_control_status_surface = 1 } },
                { side = "Algeria", mission = "ALG SUB PATROL 2",   settings = { weapon_control_status_land = 1, weapon_control_status_surface = 1 } },
                { side = "Algeria", mission = "ALG SUB PATROL 3",   settings = { weapon_control_status_land = 1, weapon_control_status_surface = 1 } },
                { side = "Algeria", mission = "ALG SUB PATROL 4",   settings = { weapon_control_status_land = 1, weapon_control_status_surface = 1 } },
            },
        },
        {
            id        = "T162_MOR_NAVAL_STRIKE_3",
            atMinutes = 162,
            label     = "Morocco maritime strike 3 (WCS Surface -> Tight)",
            missions  = {
                { side = "Morocco", name = "MOR NAVAL STRIKE 3", active = true },
            },
            doctrines = {
                { side = "Morocco", mission = "MOR NAVAL STRIKE 3", settings = { weapon_control_status_surface = 1 } },
            },
        },

        -- ----------------------------------------------------------------------
        -- OPTIONAL FUTURE STAGE TEMPLATE (Keep commented until NFZs / waves are ready)
        -- ----------------------------------------------------------------------
        -- {
        --     id        = "T120_LIFT_NFZS",
        --     atMinutes = 120,
        --     label     = "Lift Algeria/Morocco NFZs and unlock wave 2",
        --     zones     = {
        --         { side = "Algeria", name = "ANTI_SPAIN_NFZ", zoneType = 0, active = false },
        --         { side = "Morocco", name = "ANTI_S400_NFZ",  zoneType = 0, active = false },
        --     },
        --     missions  = {
        --         { side = "Algeria", name = "ALG BASE STRIKE 2", active = true },
        --     },
        --     onFire    = function(elapsedMin)
        --         -- Optional custom Lua hook
        --     end,
        -- },
    },

    -- Event-driven FLASH dispatched if BOTH F-85 Navarra and A-06 Ysabel are confirmed sunk.
    -- Evaluated automatically inside ESC.Tick() once T023_FLASH_NAVARRA_HIT has fired.
    ConvoyLossFlash = {
        enabled           = true,
        flagId            = "EVT_FLASH_CONVOY_SUNK",
        afterStageId      = "T023_FLASH_NAVARRA_HIT",
        requiredLostUnits = {
            { side = "Spain", name = "F-85 Navarra" },
            { side = "Spain", name = "A-06 Ysabel (army BTL RO/RO)", aliases = { "A-06 Ysabel" } },
        },
        message           = {
            side     = "Spain",
            style    = "FLASH",
            kicker   = "CRITICAL PRIORITY: NATIONAL CATASTROPHE",
            title    = "*** FLASH FLASH FLASH ***",
            from     = "MOPS / CUARTEL GENERAL DE LA ARMADA",
            to       = "ALL SPANISH COMMANDS",
            subject  = "MELILLA CONVOY LOST &mdash; SPS NAVARRA (F-85) AND A-06 YSABEL SUNK",
            sections = {
                {
                    heading    = "1. CATASTROPHIC LOSS REPORT",
                    paragraphs = {
                        "CONFIRMED SURVIVOR BEACONS AND MARITIME RECONNAISSANCE REPORT THAT BOTH <STRONG>SPS NAVARRA (F-85)</STRONG> AND THE ARMY RO/RO LOGISTICS TRANSPORT <STRONG>A-06 YSABEL</STRONG> HAVE BEEN SUNK IN THE ALBORAN SEA FOLLOWING SUSTAINED ALGERIAN ATTACKS.",
                        "PRELIMINARY CASUALTY ESTIMATES INDICATE A <STRONG>CATASTROPHIC LOSS OF LIFE</STRONG> AMONG NAVAL CREW AND EMBARKED ARMY PERSONNEL, MARKING SPAIN'S GRAVEST MARITIME LOSS IN MODERN HISTORY. SPAIN AND MADRID STAND COMPLETELY UNITED IN RESOLVE TO DISMANTLE ALGERIA'S UNLAWFUL MEZ AND DEFEND NATIONAL SOVEREIGNTY.",
                    },
                },
            },
            callout  =
            "NATIONAL MOURNING DECLARED. SURVIVING FORCES MAINTAIN MAXIMUM FORCE PROTECTION &mdash; FULL RESPONSE AUTHORIZED PER ACTIVE FRAGO.",
            footer   = "EMAD / MOPS MADRID // TOP SECRET // FLASH",
        },
    },

    -- Event-driven reactive lift of Morocco's border No-Fly Zone ("MOR NFLZ") once
    -- Algeria's Western Sector LR SAM umbrella is sufficiently suppressed (destroyed OR
    -- zero operational radar sensors). Algeria's Spain-mainland NFZ stays permanently ON.
    MorNfzLift      = {
        enabled            = true,
        flagId             = "EVT_MOR_NFLZ_LIFTED",
        zoneSide           = "Morocco",
        zoneName           = "MOR NFLZ",
        zoneType           = 0, -- 0 = NoNavZone per CMO_FuncAndClasses.lua
        checkIntervalSec   = 300,
        minSuppressedCount = 7,
        samSide            = "Algeria",
        watchedSams        = {
            "S-400 Bn #1 (Oran / Mers El Kébir West)",
            "S-400 Bn #2 (Tlemcen / Western Belt)",
            "S-400 Bn #3 (Oran East / Arzew)",
            "S-400 Bn #4 (Mostaganem / Alboran)",
            "S-400 Bn #8 (Béchar)",
            "S-300PMU-2 Bn #1 (Oran / Tafraoui)",
            "S-300PMU-2 Bn #2 (Sidi Bel Abbès)",
            "S-300PMU-2 Bn #3 (Ghazaouet / Maghnia)",
            "HQ-9B Bn #1 (Mecheria AB)",
            "HQ-9B Bn #2 (Béchar West)",
        },
        message            = {
            side     = "Spain",
            style    = "INTEL",
            title    = "INTEL UPDATE &mdash; ALGERIAN WESTERN SAM BELT DEGRADED",
            subject  = "SUBJECT: RMAF LIFTING BORDER AIRSPACE RESTRICTIONS FOR CROSS-BORDER STRIKES",
            sections = {
                {
                    heading    = "1. SEAD/DEAD BATTLE DAMAGE ASSESSMENT",
                    paragraphs = {
                        "Sustained SEAD and strike operations have destroyed or blinded the majority of Algeria's Western Sector long-range S-400, S-300PMU-2, and HQ-9B umbrella across the Oran, Tlemcen, Mecheria, and B&eacute;char corridors.",
                    },
                    bullets    = {
                        "<B>Moroccan Air Force Posture Shift:</B> Moroccan military liaison has formally informed Madrid of what Rabat characterizes as Moroccan operational success in suppressing Algeria's western air defenses, announcing that the RMAF has lifted its border airspace restriction and cleared F-16V/CJ, Mirage F.1, F-5E, and UCAV strike packages to push into western Algeria.",
                        "<B>Remaining Air-Defense Threat:</B> Short- and medium-range mobile SAMs (Buk-M3, Pantsir-SM, Tor-M2KM) and concealed point-defense batteries remain active around Algerian airbases, bunkers, and depots.",
                    },
                },
            },
            note     =
            "<B>DECONFLICTION REMINDER:</B> Maintain standard IFF/visual deconfliction over western Algeria as RMAF strike packages push east. Algeria continues to restrict strikes from entering mainland Iberian airspace.",
            footer   = "CIFAS / COVAM CARTAGENA<BR>SECRET // REL ESP // PRIORITY",
        },
    },
}

-- ==============================================================================
-- 2. SANDBOX-SAFE HELPERS & KVS PERSISTENCE
-- ==============================================================================
local function IsObject(v)
    local t = type(v)
    return t == "table" or t == "userdata"
end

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
    local own = ParseBoolKey(ESC_CONFIG.DevModeKey)
    if own ~= nil then return own end
    local shared = ParseBoolKey("DEV_MODE")
    if shared ~= nil then return shared end
    return ParseBoolKey("NSAP_DEV_MODE") == true
end

local function Log(msg, isImportant)
    if isImportant or ESC_CONFIG.VerboseLog or IsDevMode() then
        print("[ESC " .. M.VERSION .. "] " .. tostring(msg))
    end
end

local function NowEpoch()
    local ok, t = pcall(ScenEdit_CurrentTime)
    if ok and type(t) == "number" then return t end
    return 0
end

local function SplitStr(str, sep)
    local out = {}
    if not str or str == "" then return out end
    local pat = string.format("([^%s]+)", sep)
    for token in string.gmatch(str, pat) do
        table.insert(out, token)
    end
    return out
end

local function LoadState()
    local state = {
        startEpoch = nil,
        fired      = {},
    }
    local ok, raw = pcall(ScenEdit_GetKeyValue, ESC_CONFIG.StateKey)
    if ok and type(raw) == "string" and raw ~= "" then
        for _, line in ipairs(SplitStr(raw, "\n")) do
            local cols = SplitStr(line, "|")
            if cols[1] == "START" and cols[2] then
                local num = tonumber(cols[2])
                if num and num > 0 then state.startEpoch = num end
            elseif cols[1] == "FIRED" and cols[2] then
                state.fired[cols[2]] = true
            end
        end
    end
    return state
end

local function SaveState(state)
    local lines = {}
    if state.startEpoch and state.startEpoch > 0 then
        table.insert(lines, string.format("START|%d", math.floor(state.startEpoch)))
    end
    local firedIds = {}
    for stageId, wasFired in pairs(state.fired or {}) do
        if wasFired then table.insert(firedIds, stageId) end
    end
    table.sort(firedIds)
    for _, stageId in ipairs(firedIds) do
        table.insert(lines, "FIRED|" .. tostring(stageId))
    end
    pcall(ScenEdit_SetKeyValue, ESC_CONFIG.StateKey, table.concat(lines, "\n"))
end

local function ResolveStartEpoch(state)
    local now = NowEpoch()
    local okS, scen = pcall(VP_GetScenario)
    if okS and scen ~= nil then
        local stNum = tonumber(SafeField(scen, "StartTimeNum", nil))
        if stNum and stNum > 0 and now > 0 and math.abs(now - stNum) < (365 * 86400) then
            state.startEpoch = stNum
            return stNum
        end
    end
    if state.startEpoch and state.startEpoch > 0 then
        return state.startEpoch
    end
    state.startEpoch = now
    return now
end

-- ==============================================================================
-- 3. HTML MESSAGE FORMATTER (Matches 9. Reference Files/HTML layout files)
-- ==============================================================================
local function BuildHtmlMessage(spec)
    if type(spec) == "string" then return spec end
    if type(spec) ~= "table" then return "" end
    if type(spec.html) == "string" and spec.html ~= "" then return spec.html end

    local style = tostring(spec.style or "FRAGO"):upper()
    local out = {}

    if style == "FLASH" then
        table.insert(out,
            '<DIV style="FONT-SIZE: 16px; MAX-WIDTH: 800px; BORDER-TOP: #c0392b 1px solid; FONT-FAMILY: \'Segoe UI\', Arial, sans-serif; BORDER-RIGHT: #c0392b 1px solid; BACKGROUND: #1a1a1a; BORDER-BOTTOM: #c0392b 1px solid; COLOR: #ffffff; PADDING-BOTTOM: 25px; PADDING-TOP: 25px; PADDING-LEFT: 25px; BORDER-LEFT: #ff0000 8px solid; LINE-HEIGHT: 1.6; PADDING-RIGHT: 25px">')
        table.insert(out,
            '<DIV style="MARGIN-BOTTOM: 25px; BORDER-BOTTOM: #ff0000 2px solid; PADDING-BOTTOM: 15px; TEXT-ALIGN: center">')
        table.insert(out,
            '<H1 style="FONT-SIZE: 28px; TEXT-TRANSFORM: uppercase; FONT-WEIGHT: bold; COLOR: #ff0000; MARGIN: 0px; LETTER-SPACING: 2px">'
            .. tostring(spec.title or "*** FLASH FLASH FLASH ***") .. '</H1>')
        if spec.kicker then
            table.insert(out,
                '<P style="FONT-SIZE: 20px; COLOR: #ff4d4d; FONT-STYLE: italic; MARGIN: 5px 0px 0px">'
                .. tostring(spec.kicker) .. '</P>')
        end
        table.insert(out, '</DIV>')
        if spec.from then table.insert(out, '<P style="FONT-SIZE: 14px"><B>FROM:</B> ' .. tostring(spec.from) .. '</P>') end
        if spec.to then table.insert(out, '<P style="FONT-SIZE: 14px"><B>TO:</B> ' .. tostring(spec.to) .. '</P>') end
        if spec.subject then
            table.insert(out, '<P style="FONT-SIZE: 14px"><B>SUBJECT:</B> ' .. tostring(spec.subject) .. '</P>')
        end
        table.insert(out,
            '<HR style="BORDER-TOP: #ff0000 1px solid; BORDER-RIGHT: 0px; BORDER-BOTTOM: 0px; BORDER-LEFT: 0px; MARGIN: 20px 0px">')

        for _, sec in ipairs(spec.sections or {}) do
            if sec.heading then
                table.insert(out,
                    '<H2 style="FONT-SIZE: 20px; TEXT-TRANSFORM: uppercase; COLOR: #ff0000">'
                    .. tostring(sec.heading) .. '</H2>')
            end
            for _, p in ipairs(sec.paragraphs or {}) do
                table.insert(out, '<P style="FONT-SIZE: 17px">' .. tostring(p) .. '</P>')
            end
            if type(sec.bullets) == "table" and #sec.bullets > 0 then
                table.insert(out, '<UL style="FONT-SIZE: 17px; MARGIN-TOP: 0px; PADDING-LEFT: 25px">')
                for _, b in ipairs(sec.bullets) do
                    table.insert(out, '<LI style="MARGIN-BOTTOM: 8px">' .. tostring(b) .. '</LI>')
                end
                table.insert(out, '</UL>')
            end
        end

        if spec.callout then
            table.insert(out,
                '<DIV style="MARGIN-BOTTOM: 20px; BORDER-TOP: #ff0000 1px solid; BORDER-RIGHT: #ff0000 1px solid; BACKGROUND: #7f0000; BORDER-BOTTOM: #ff0000 1px solid; PADDING-BOTTOM: 15px; PADDING-TOP: 15px; PADDING-LEFT: 15px; BORDER-LEFT: #ff0000 1px solid; PADDING-RIGHT: 15px; border-radius: 4px">')
            table.insert(out,
                '<P style="FONT-SIZE: 17px; FONT-WEIGHT: bold; TEXT-ALIGN: center; MARGIN: 0px">'
                .. tostring(spec.callout) .. '</P></DIV>')
        end
        if spec.footer then
            table.insert(out,
                '<DIV style="FONT-SIZE: 16px; MARGIN-TOP: 30px; FONT-WEIGHT: bold; COLOR: #ff0000; TEXT-ALIGN: right">'
                .. tostring(spec.footer) .. '</DIV>')
        end
        table.insert(out, '</DIV>')
        return table.concat(out, "\n")
    end

    -- FRAGO / INTEL slate-dark card
    local isIntel = (style == "INTEL")
    local accent  = spec.accentColor or (isIntel and "#f39c12" or "#c0392b")
    local hColor  = spec.headingColor or (isIntel and "#f39c12" or "#e74c3c")

    table.insert(out,
        string.format(
            '<DIV style="FONT-SIZE: 16px; MAX-WIDTH: 800px; BORDER-TOP: #7f8c8d 1px solid; FONT-FAMILY: \'Segoe UI\', Arial, sans-serif; BORDER-RIGHT: #7f8c8d 1px solid; BACKGROUND: #2f3640; BORDER-BOTTOM: #7f8c8d 1px solid; COLOR: #dcdde1; PADDING-BOTTOM: 25px; PADDING-TOP: 25px; PADDING-LEFT: 25px; BORDER-LEFT: %s 6px solid; LINE-HEIGHT: 1.6; PADDING-RIGHT: 25px">',
            accent))
    table.insert(out,
        string.format('<DIV style="MARGIN-BOTTOM: 25px; BORDER-BOTTOM: %s 2px solid; PADDING-BOTTOM: 15px">', accent))
    table.insert(out,
        string.format(
            '<H1 style="FONT-SIZE: 24px; TEXT-TRANSFORM: uppercase; COLOR: %s; MARGIN: 0px; LETTER-SPACING: 1px">%s</H1>',
            hColor, tostring(spec.title or "OPERATIONAL DISPATCH")))
    if spec.subject then
        table.insert(out,
            '<P style="FONT-SIZE: 18px; COLOR: #a4b0be; FONT-STYLE: italic; MARGIN: 5px 0px 0px">'
            .. tostring(spec.subject) .. '</P>')
    end
    table.insert(out, '</DIV>')

    if type(spec.summaryParagraphs) == "table" and #spec.summaryParagraphs > 0 then
        table.insert(out,
            string.format(
                '<DIV style="MARGIN-BOTTOM: 25px; BACKGROUND: #353b48; COLOR: #bdc3c7; PADDING-BOTTOM: 20px; PADDING-TOP: 20px; PADDING-LEFT: 20px; BORDER-LEFT: %s 4px solid; PADDING-RIGHT: 20px; border-radius: 4px">',
                hColor))
        if spec.summaryHeading then
            table.insert(out,
                string.format(
                    '<H3 style="FONT-SIZE: 20px; TEXT-TRANSFORM: uppercase; COLOR: %s; MARGIN: 0px 0px 10px">%s</H3>',
                    hColor, tostring(spec.summaryHeading)))
        end
        for idx, p in ipairs(spec.summaryParagraphs) do
            local mb = (idx < #spec.summaryParagraphs) and "0px 0px 10px" or "0px"
            table.insert(out, string.format('<P style="FONT-SIZE: 17px; MARGIN: %s">%s</P>', mb, tostring(p)))
        end
        table.insert(out, '</DIV>')
    end

    for _, sec in ipairs(spec.sections or {}) do
        if sec.heading then
            table.insert(out,
                string.format(
                    '<H2 style="FONT-SIZE: 20px; BORDER-BOTTOM: #57606f 1px solid; TEXT-TRANSFORM: uppercase; COLOR: %s; PADDING-BOTTOM: 8px">%s</H2>',
                    tostring(spec.headingColor or "#f39c12"), tostring(sec.heading)))
        end
        for _, p in ipairs(sec.paragraphs or {}) do
            table.insert(out, '<P style="FONT-SIZE: 17px; MARGIN-BOTTOM: 10px">' .. tostring(p) .. '</P>')
        end
        if type(sec.bullets) == "table" and #sec.bullets > 0 then
            table.insert(out, '<UL style="FONT-SIZE: 17px; MARGIN-TOP: 0px; PADDING-LEFT: 25px">')
            for _, b in ipairs(sec.bullets) do
                table.insert(out, '<LI style="MARGIN-BOTTOM: 10px">' .. tostring(b) .. '</LI>')
            end
            table.insert(out, '</UL>')
        end
    end

    if spec.note then
        local noteBg = tostring(spec.noteBg or "#353b48")
        local noteBorder = tostring(spec.noteBorder or "#f39c12")
        local noteColor = spec.noteColor and ("COLOR: " .. tostring(spec.noteColor) .. "; ") or ""
        table.insert(out,
            string.format(
                '<P style="FONT-SIZE: 17px; BACKGROUND: %s; %sPADDING-BOTTOM: 15px; PADDING-TOP: 15px; PADDING-LEFT: 15px; BORDER-LEFT: %s 4px solid; PADDING-RIGHT: 15px; border-radius: 4px">%s</P>',
                noteBg, noteColor, noteBorder, tostring(spec.note)))
    end

    if spec.roe then
        table.insert(out,
            '<P style="FONT-SIZE: 17px; BACKGROUND: #c23616; COLOR: #f5f6fa; PADDING-BOTTOM: 15px; PADDING-TOP: 15px; PADDING-LEFT: 15px; BORDER-LEFT: #e84118 4px solid; PADDING-RIGHT: 15px; border-radius: 4px">'
            .. tostring(spec.roe) .. '</P>')
    end
    if spec.footer then
        table.insert(out,
            string.format(
                '<DIV style="FONT-SIZE: 16px; MARGIN-TOP: 30px; FONT-WEIGHT: bold; COLOR: %s; TEXT-ALIGN: right">%s</DIV>',
                hColor, tostring(spec.footer)))
    end
    table.insert(out, '</DIV>')
    return table.concat(out, "\n")
end

-- ==============================================================================
-- 4. STAGE ACTION EXECUTORS
-- ==============================================================================
local function ApplyMissionToggle(mSpec)
    local side = mSpec.side
    local name = mSpec.name
    local wantActive = (mSpec.active ~= false)
    local okGet, mObj = pcall(ScenEdit_GetMission, side, name)
    if not okGet or mObj == nil then
        Log(string.format("WARNING: Mission '%s' not found on side '%s' (skipping toggle).",
            tostring(name), tostring(side)), true)
        return false
    end
    local okSet = pcall(ScenEdit_SetMission, side, name, { isactive = wantActive })
    if okSet then
        Log(string.format("Mission '%s' (%s) -> isactive=%s", tostring(name), tostring(side), tostring(wantActive)),
            false)
    else
        Log(string.format("WARNING: Failed to set Mission '%s' (%s).", tostring(name), tostring(side)), true)
    end
    return okSet
end

local function ApplyMissionTransfer(mtSpec)
    if type(mtSpec) ~= "table" then return false end
    local sideName = mtSpec.side or ESC_CONFIG.PlayerSide
    local fromName = mtSpec.from
    local toName   = mtSpec.to
    if not fromName or fromName == "" or not toName or toName == "" then return false end

    local okFrom, fromObj = pcall(ScenEdit_GetMission, sideName, fromName)
    local okTo, toObj     = pcall(ScenEdit_GetMission, sideName, toName)
    if not okFrom or fromObj == nil then
        Log(string.format("WARNING: Source mission '%s' not found on side '%s' (skipping transfer).",
            tostring(fromName), tostring(sideName)), true)
        return false
    end
    if not okTo or toObj == nil then
        Log(string.format("WARNING: Target mission '%s' not found on side '%s' (skipping transfer).",
            tostring(toName), tostring(sideName)), true)
        return false
    end

    if mtSpec.activateTarget ~= false then
        pcall(ScenEdit_SetMission, sideName, toName, { isactive = true })
    end

    local guids = {}
    local ulist = SafeField(fromObj, "unitlist", nil)
    if type(ulist) == "table" then
        for _, entry in ipairs(ulist) do
            if type(entry) == "string" and entry ~= "" then
                table.insert(guids, entry)
            elseif IsObject(entry) then
                local g = SafeField(entry, "guid", nil)
                if type(g) == "string" and g ~= "" then
                    table.insert(guids, g)
                end
            end
        end
    end

    local moved = 0
    for _, g in ipairs(guids) do
        local okU, u = pcall(ScenEdit_GetUnit, { guid = g })
        if okU and u ~= nil then
            local okAssign = pcall(ScenEdit_AssignUnitToMission, g, toName)
            if okAssign then
                moved = moved + 1
            else
                Log(string.format("WARNING: Failed to assign '%s' (%s) to '%s'.",
                    tostring(SafeField(u, "name", g)), tostring(sideName), tostring(toName)), true)
            end
        end
    end

    if mtSpec.deactivateSource then
        pcall(ScenEdit_SetMission, sideName, fromName, { isactive = false })
    end

    Log(string.format("Mission transfer '%s' -> '%s' (%s): moved %d unit(s).",
        tostring(fromName), tostring(toName), tostring(sideName), moved), true)
    return true
end

local function ApplyPostureChange(pSpec)
    local ok = pcall(ScenEdit_SetSidePosture, pSpec.from, pSpec.to, pSpec.posture)
    if ok then
        Log(string.format("Posture %s -> %s set to '%s'",
            tostring(pSpec.from), tostring(pSpec.to), tostring(pSpec.posture)), false)
    else
        Log(string.format("WARNING: Failed ScenEdit_SetSidePosture(%s -> %s = %s)",
            tostring(pSpec.from), tostring(pSpec.to), tostring(pSpec.posture)), true)
    end
    return ok
end

local function ApplyZoneToggle(zSpec)
    local sideName = zSpec.side
    local zoneName = zSpec.name
    local zoneType = zSpec.zoneType or 0
    local wantActive = (zSpec.active ~= false)
    local hydrated = false

    local okS, sideObj = pcall(VP_GetSide, { side = sideName })
    if okS and sideObj ~= nil then
        local stubList = (zoneType == 1) and SafeField(sideObj, "exclusionzones", nil)
            or SafeField(sideObj, "nonavzones", nil)
        if type(stubList) == "table" then
            for _, stub in ipairs(stubList) do
                if SafeField(stub, "description", "") == zoneName then
                    local okZ, fullZone = pcall(function()
                        if zoneType == 1 then
                            return sideObj:getexclusionzone(stub.guid)
                        else
                            return sideObj:getnonavzone(stub.guid)
                        end
                    end)
                    if okZ and fullZone ~= nil then
                        local okWrite = pcall(function() fullZone.isactive = wantActive end)
                        if okWrite then hydrated = true end
                    end
                end
            end
        end
    end

    if not hydrated then
        local okFallback = pcall(ScenEdit_SetZone, sideName, zoneType, {
            description = zoneName,
            isActive    = wantActive,
        })
        hydrated = okFallback
    end

    if hydrated then
        Log(string.format("Zone '%s' (%s, type=%d) -> isactive=%s",
            tostring(zoneName), tostring(sideName), zoneType, tostring(wantActive)), false)
    else
        Log(string.format("WARNING: Zone '%s' not found/updated on side '%s'.",
            tostring(zoneName), tostring(sideName)), true)
    end
    return hydrated
end

local function ApplyUnitDamage(dSpec)
    local sideName = dSpec.side or ESC_CONFIG.PlayerSide
    local unitName = dSpec.unitname or dSpec.name
    if not unitName or unitName == "" then return false end

    local okU, u = pcall(ScenEdit_GetUnit, { side = sideName, name = unitName })
    if not okU or u == nil then
        Log(string.format("WARNING: Unit '%s' not found on side '%s' (skipping damage).",
            tostring(unitName), tostring(sideName)), true)
        return false
    end

    local compList = {}
    local seenGuids = {}
    local function pushComp(idOrName, lvl)
        if type(idOrName) ~= "string" or idOrName == "" or seenGuids[idOrName] then return end
        seenGuids[idOrName] = true
        table.insert(compList, { idOrName, lvl })
    end

    if type(dSpec.components) == "table" then
        for _, entry in ipairs(dSpec.components) do
            table.insert(compList, entry)
            if type(entry) == "table" and type(entry[1]) == "string" then
                seenGuids[entry[1]] = true
            end
        end
    end

    local comps = SafeField(u, "components", nil)

    if type(dSpec.engineDamage) == "string" and dSpec.engineDamage ~= "" then
        local matchedEngine = false
        if type(comps) == "table" then
            for _, c in ipairs(comps) do
                if type(c) == "table" then
                    local cType = string.lower(tostring(SafeField(c, "comp_type", "")))
                    local cGuid = SafeField(c, "comp_guid", nil)
                    if cType == "engine" and type(cGuid) == "string" and cGuid ~= "" then
                        pushComp(cGuid, dSpec.engineDamage)
                        matchedEngine = true
                    end
                end
            end
            if not matchedEngine then
                for _, c in ipairs(comps) do
                    if type(c) == "table" then
                        local cName = string.lower(tostring(SafeField(c, "comp_name", "")))
                        local cGuid = SafeField(c, "comp_guid", nil)
                        if type(cGuid) == "string" and cGuid ~= "" and (
                                string.find(cName, "turbine", 1, true)
                                or string.find(cName, "propulsion", 1, true)
                                or string.find(cName, "engine", 1, true)
                            ) then
                            pushComp(cGuid, dSpec.engineDamage)
                            matchedEngine = true
                        end
                    end
                end
            end
        end
        if not matchedEngine then
            pushComp("engine", dSpec.engineDamage)
        end
    end

    if type(dSpec.componentPatterns) == "table" and type(comps) == "table" then
        for _, patSpec in ipairs(dSpec.componentPatterns) do
            local pat = string.lower(tostring(patSpec.pattern or ""))
            local lvl = tostring(patSpec.level or "Medium")
            if pat ~= "" then
                for _, c in ipairs(comps) do
                    if type(c) == "table" then
                        local cName = string.lower(tostring(SafeField(c, "comp_name", "")))
                        local cGuid = SafeField(c, "comp_guid", nil)
                        if type(cGuid) == "string" and cGuid ~= "" and string.find(cName, pat, 1, true) then
                            pushComp(cGuid, lvl)
                        end
                    end
                end
            end
        end
    end

    -- Split hull/fire damage and component damage into two calls so CMO never
    -- silently ignores hull dp when components are passed in the same table.
    local okHull = true
    local hasHull = (dSpec.dp ~= nil) or (dSpec.fires ~= nil) or (dSpec.flood ~= nil and dSpec.flood > 0)
    if hasHull then
        local hullOpts = { guid = u.guid }
        if dSpec.dp ~= nil then hullOpts.dp = dSpec.dp end
        if dSpec.fires ~= nil then hullOpts.fires = dSpec.fires end
        if dSpec.flood ~= nil and dSpec.flood > 0 then hullOpts.flood = dSpec.flood end
        okHull = pcall(ScenEdit_SetUnitDamage, hullOpts)
    end

    local okComp = true
    if #compList > 0 then
        okComp = pcall(ScenEdit_SetUnitDamage, { guid = u.guid, components = compList })
    end

    local okAll = okHull and okComp
    if okAll then
        Log(string.format("Applied damage to '%s' (%s): dp=%s, fires=%s, flood=%s, engine=%s, components=%d",
            tostring(unitName), tostring(sideName),
            tostring(dSpec.dp), tostring(dSpec.fires), tostring(dSpec.flood),
            tostring(dSpec.engineDamage), #compList), false)
    else
        Log(string.format("WARNING: Partial/failed ScenEdit_SetUnitDamage on '%s' (%s) (hull=%s, comp=%s).",
            tostring(unitName), tostring(sideName), tostring(okHull), tostring(okComp)), true)
    end
    return okAll
end

local function ApplyDoctrineChange(docSpec)
    if type(docSpec) ~= "table" or type(docSpec.settings) ~= "table" then return false end
    local sideName = docSpec.side or ESC_CONFIG.PlayerSide

    if docSpec.mission then
        local okGet, mObj = pcall(ScenEdit_GetMission, sideName, docSpec.mission)
        if not okGet or mObj == nil then
            Log(string.format("WARNING: Mission '%s' not found on side '%s' (skipping doctrine update).",
                tostring(docSpec.mission), tostring(sideName)), true)
            return false
        end
    end

    local selector = {}
    if docSpec.side then selector.side = docSpec.side end
    if docSpec.mission then selector.mission = docSpec.mission end
    if docSpec.unitname then selector.unitname = docSpec.unitname end
    if docSpec.guid then selector.guid = docSpec.guid end

    local okDoc = pcall(ScenEdit_SetDoctrine, selector, docSpec.settings)
    local targetLabel = docSpec.mission or docSpec.unitname or docSpec.guid or docSpec.side or "?"
    if okDoc then
        local kv = {}
        for k, v in pairs(docSpec.settings) do
            table.insert(kv, string.format("%s=%s", tostring(k), tostring(v)))
        end
        table.sort(kv)
        Log(string.format("Doctrine '%s' (%s) -> %s",
            tostring(targetLabel), tostring(sideName), table.concat(kv, ", ")), false)
    else
        Log(string.format("WARNING: Failed ScenEdit_SetDoctrine on '%s' (%s).",
            tostring(targetLabel), tostring(sideName)), true)
    end
    return okDoc
end

local function ApplyWraOverride(wSpec)
    if type(wSpec) ~= "table" or type(wSpec.wra) ~= "table" then return false end
    local sideName = wSpec.side or ESC_CONFIG.PlayerSide

    if wSpec.mission then
        local okGet, mObj = pcall(ScenEdit_GetMission, sideName, wSpec.mission)
        if not okGet or mObj == nil then
            Log(string.format("WARNING: Mission '%s' not found on side '%s' (skipping WRA update).",
                tostring(wSpec.mission), tostring(sideName)), true)
            return false
        end
    end

    local weaponIds    = wSpec.weaponDbids or (wSpec.weapon_dbid and { wSpec.weapon_dbid } or {})
    local targetTypes  = wSpec.targetTypes or (wSpec.target_type and { wSpec.target_type } or {})
    local total, okCnt = 0, 0

    for _, wDbid in ipairs(weaponIds) do
        for _, tType in ipairs(targetTypes) do
            total = total + 1
            local sel = {
                side        = sideName,
                weapon_dbid = wDbid,
                target_type = tType,
            }
            if wSpec.mission then sel.mission = wSpec.mission end
            if wSpec.unitname then sel.unitname = wSpec.unitname end
            if wSpec.guid then sel.guid = wSpec.guid end

            local okW, resW = pcall(ScenEdit_SetDoctrineWRA, sel, wSpec.wra)
            if okW and resW ~= nil then
                okCnt = okCnt + 1
            end
        end
    end

    local targetLabel = wSpec.mission or wSpec.unitname or wSpec.guid or wSpec.side or "?"
    Log(string.format("WRA '%s' (%s): applied %d/%d rule(s)",
        tostring(targetLabel), tostring(sideName), okCnt, total), false)
    return okCnt > 0
end

local function ApplyManualSalvo(sSpec)
    if type(sSpec) ~= "table" or not sSpec.mission or sSpec.mission == "" then return false end
    local sideName = sSpec.side or ESC_CONFIG.PlayerSide
    local okM, mObj = pcall(ScenEdit_GetMission, sideName, sSpec.mission)
    if not okM or mObj == nil then
        Log(string.format("WARNING: Mission '%s' not found on side '%s' (skipping manual salvo).",
            tostring(sSpec.mission), tostring(sideName)), true)
        return false
    end

    local allowed = {}
    for _, id in ipairs(sSpec.weaponDbids or (sSpec.weapon_dbid and { sSpec.weapon_dbid } or {})) do
        local num = tonumber(id)
        if num then allowed[num] = true end
    end
    if next(allowed) == nil then return false end

    local byContactGuid = {}
    local byActualUnit = {}
    local okC, rawContacts = pcall(ScenEdit_GetContacts, sideName)
    if okC and type(rawContacts) == "table" then
        for _, c in ipairs(rawContacts) do
            local cg = SafeField(c, "guid", nil)
            local au = SafeField(c, "actualunitid", nil)
            if type(cg) == "string" and cg ~= "" then
                byContactGuid[cg] = c
            end
            if type(au) == "string" and au ~= "" then
                byActualUnit[au] = c
            end
        end
    end

    local targets = {}
    local tlist = SafeField(mObj, "targetlist", nil)
    if type(tlist) == "table" then
        for _, entry in ipairs(tlist) do
            local tGuid = (type(entry) == "string") and entry or (IsObject(entry) and SafeField(entry, "guid", nil))
            if type(tGuid) == "string" and tGuid ~= "" then
                local cObj = byContactGuid[tGuid] or byActualUnit[tGuid]
                if cObj ~= nil then
                    table.insert(targets, { contactGuid = tostring(SafeField(cObj, "guid", tGuid)) })
                else
                    local okTU, tu = pcall(ScenEdit_GetUnit, { guid = tGuid })
                    if okTU and tu ~= nil then
                        local lat = tonumber(SafeField(tu, "latitude", nil))
                        local lon = tonumber(SafeField(tu, "longitude", nil))
                        if lat and lon then
                            table.insert(targets, { lat = lat, lon = lon })
                        end
                    end
                end
            end
        end
    end

    if #targets == 0 then
        Log(string.format("WARNING: Manual salvo '%s' (%s) found 0 resolvable targets.",
            tostring(sSpec.mission), tostring(sideName)), true)
        return false
    end

    local totalAllocated = 0
    local rrTargetCursor = 0
    local ulist = SafeField(mObj, "unitlist", nil)
    if type(ulist) == "table" then
        for _, entry in ipairs(ulist) do
            local uGuid = (type(entry) == "string") and entry or (IsObject(entry) and SafeField(entry, "guid", nil))
            if type(uGuid) == "string" and uGuid ~= "" then
                local okU, u = pcall(ScenEdit_GetUnit, { guid = uGuid })
                if okU and u ~= nil then
                    local buckets = {}
                    local bucketOrder = {}
                    local mounts = SafeField(u, "mounts", nil)
                    if type(mounts) == "table" then
                        for _, mnt in ipairs(mounts) do
                            local mDbid = tonumber(SafeField(mnt, "mount_dbid", SafeField(mnt, "dbid", 0))) or 0
                            local mWpns = SafeField(mnt, "mount_weapons", nil)
                            if type(mWpns) == "table" then
                                for _, w in ipairs(mWpns) do
                                    local wDbid = tonumber(SafeField(w, "wpn_dbid", 0)) or 0
                                    local qtyNow = tonumber(SafeField(w, "wpn_current", 0)) or 0
                                    if allowed[wDbid] and qtyNow > 0 then
                                        local bKey = string.format("%d:%d", mDbid, wDbid)
                                        if not buckets[bKey] then
                                            buckets[bKey] = { mDbid = mDbid, wDbid = wDbid, qty = 0 }
                                            table.insert(bucketOrder, bKey)
                                        end
                                        buckets[bKey].qty = buckets[bKey].qty + qtyNow
                                    end
                                end
                            end
                        end
                    end

                    local unitAlloc = 0
                    for _, bKey in ipairs(bucketOrder) do
                        local b = buckets[bKey]
                        local perTarget = {}
                        for tIdx = 1, #targets do perTarget[tIdx] = 0 end
                        for _ = 1, b.qty do
                            rrTargetCursor = (rrTargetCursor % #targets) + 1
                            perTarget[rrTargetCursor] = perTarget[rrTargetCursor] + 1
                        end

                        for tIdx, allocQty in ipairs(perTarget) do
                            if allocQty > 0 then
                                local tgt = targets[tIdx]
                                local okAtk = false
                                if tgt.contactGuid then
                                    local opts = { mode = "1", weapon = b.wDbid, qty = allocQty }
                                    if b.mDbid > 0 then opts.mount = b.mDbid end
                                    local okCall, resCall = pcall(ScenEdit_AttackContact, u.guid, tgt.contactGuid, opts)
                                    okAtk = okCall and (resCall ~= false)
                                elseif tgt.lat and tgt.lon then
                                    local opts = {
                                        mode      = "2",
                                        latitude  = tgt.lat,
                                        longitude = tgt.lon,
                                        weapon    = b.wDbid,
                                        qty       = allocQty,
                                    }
                                    if b.mDbid > 0 then opts.mount = b.mDbid end
                                    local okCall, resCall = pcall(ScenEdit_AttackContact, u.guid, "BOL", opts)
                                    okAtk = okCall and (resCall ~= false)
                                end
                                if okAtk then
                                    unitAlloc = unitAlloc + allocQty
                                    totalAllocated = totalAllocated + allocQty
                                end
                            end
                        end
                    end

                    Log(string.format("Manual salvo '%s': %s -> allocated %d missile(s) across %d target(s)",
                        tostring(sSpec.mission), tostring(SafeField(u, "name", uGuid)), unitAlloc, #targets), true)
                end
            end
        end
    end

    return totalAllocated > 0
end

local function ApplyDirectFire(fSpec)
    if type(fSpec) ~= "table" then return false end
    local sideName = fSpec.side or ESC_CONFIG.PlayerSide

    local okU, u = false, nil
    if type(fSpec.shooterGuid) == "string" and fSpec.shooterGuid ~= "" then
        okU, u = pcall(ScenEdit_GetUnit, { guid = fSpec.shooterGuid })
    end
    if (not okU or u == nil) and type(fSpec.shooterName) == "string" and fSpec.shooterName ~= "" then
        okU, u = pcall(ScenEdit_GetUnit, { side = sideName, name = fSpec.shooterName })
    end
    if not okU or u == nil then
        Log(string.format("WARNING: Direct fire shooter '%s' (%s) not found.",
            tostring(fSpec.shooterName or fSpec.shooterGuid or "?"), tostring(sideName)), true)
        return false
    end

    local okTU, tu = false, nil
    if type(fSpec.targetGuid) == "string" and fSpec.targetGuid ~= "" then
        okTU, tu = pcall(ScenEdit_GetUnit, { guid = fSpec.targetGuid })
    end
    if (not okTU or tu == nil) and type(fSpec.targetName) == "string" and fSpec.targetName ~= "" then
        okTU, tu = pcall(ScenEdit_GetUnit, { side = fSpec.targetSide or "", name = fSpec.targetName })
    end
    if not okTU or tu == nil then
        Log(string.format("Direct fire (%s): target '%s' not found / already destroyed (skipping).",
            tostring(sideName), tostring(fSpec.targetName or fSpec.targetGuid or "?")), true)
        return false
    end

    local tActualGuid = tostring(SafeField(tu, "guid", fSpec.targetGuid or ""))
    local tLat = tonumber(SafeField(tu, "latitude", nil))
    local tLon = tonumber(SafeField(tu, "longitude", nil))

    local contactGuid = nil
    local okC, rawContacts = pcall(ScenEdit_GetContacts, sideName)
    if okC and type(rawContacts) == "table" then
        for _, c in ipairs(rawContacts) do
            local cg = SafeField(c, "guid", nil)
            local au = SafeField(c, "actualunitid", nil)
            if (au and tostring(au) == tActualGuid)
                or (cg and (tostring(cg) == tActualGuid or tostring(cg) == tostring(fSpec.targetGuid or "")))
            then
                contactGuid = tostring(cg)
                break
            end
        end
    end

    local allowed = nil
    if type(fSpec.weaponDbids) == "table" and #fSpec.weaponDbids > 0 then
        allowed = {}
        for _, id in ipairs(fSpec.weaponDbids) do
            local num = tonumber(id)
            if num then allowed[num] = true end
        end
    end

    local buckets = {}
    local bucketList = {}
    local mounts = SafeField(u, "mounts", nil)
    if type(mounts) == "table" then
        for _, mnt in ipairs(mounts) do
            local mDbid = tonumber(SafeField(mnt, "mount_dbid", SafeField(mnt, "dbid", 0))) or 0
            local mWpns = SafeField(mnt, "mount_weapons", nil)
            if type(mWpns) == "table" then
                for _, w in ipairs(mWpns) do
                    local wDbid = tonumber(SafeField(w, "wpn_dbid", 0)) or 0
                    local qtyNow = tonumber(SafeField(w, "wpn_current", 0)) or 0
                    if wDbid > 0 and qtyNow > 0 and (allowed == nil or allowed[wDbid]) then
                        local bKey = string.format("%d:%d", mDbid, wDbid)
                        if not buckets[bKey] then
                            buckets[bKey] = { mDbid = mDbid, wDbid = wDbid, qty = 0 }
                            table.insert(bucketList, buckets[bKey])
                        end
                        buckets[bKey].qty = buckets[bKey].qty + qtyNow
                    end
                end
            end
        end
    end

    table.sort(bucketList, function(a, b) return a.qty > b.qty end)

    local requestedQty = tonumber(fSpec.qty) or 24
    local remaining = requestedQty
    local totalAllocated = 0
    local modeUsed = "none"
    local lastWpnDbid = nil

    for _, b in ipairs(bucketList) do
        if remaining <= 0 then break end
        local fireQty = math.min(b.qty, remaining)
        if fireQty > 0 then
            local okAtk = false
            if contactGuid then
                local opts = { mode = "1", weapon = b.wDbid, qty = fireQty }
                if b.mDbid > 0 then opts.mount = b.mDbid end
                local okCall, resCall = pcall(ScenEdit_AttackContact, u.guid, contactGuid, opts)
                if okCall and resCall == true then
                    okAtk = true
                    modeUsed = "contact"
                    lastWpnDbid = b.wDbid
                end
            end
            if (not okAtk) and tLat and tLon then
                local opts = {
                    mode      = "2",
                    latitude  = tLat,
                    longitude = tLon,
                    weapon    = b.wDbid,
                    qty       = fireQty,
                }
                if b.mDbid > 0 then opts.mount = b.mDbid end
                local okCall, resCall = pcall(ScenEdit_AttackContact, u.guid, "BOL", opts)
                if okCall and resCall == true then
                    okAtk = true
                    modeUsed = "BOL"
                    lastWpnDbid = b.wDbid
                end
            end
            if okAtk then
                totalAllocated = totalAllocated + fireQty
                remaining = remaining - fireQty
            end
        end
    end

    Log(string.format("Direct fire (%s): '%s' -> '%s' allocated %d/%d round(s) [mode=%s, contact=%s, wpn=%s]",
        tostring(sideName),
        tostring(SafeField(u, "name", fSpec.shooterName or "?")),
        tostring(SafeField(tu, "name", fSpec.targetName or "?")),
        totalAllocated, requestedQty, modeUsed,
        contactGuid and "yes" or "no",
        tostring(lastWpnDbid or "none")), true)
    return totalAllocated > 0
end

local function CollectSideGuids(sideObj)
    local guids = {}
    local seen = {}
    local function pushGuid(g)
        if type(g) == "string" and g ~= "" and not seen[g] then
            seen[g] = true
            table.insert(guids, g)
        end
    end

    for _, domain in ipairs({ "Facility", "Ship", "Submarine", "Aircraft" }) do
        local okD, list = pcall(function() return sideObj:unitsBy(domain) end)
        if okD and type(list) == "table" then
            for _, item in ipairs(list) do
                if type(item) == "table" then pushGuid(item.guid) end
            end
        end
    end

    local rawUnits = SafeField(sideObj, "units", nil)
    if type(rawUnits) == "table" then
        for _, item in ipairs(rawUnits) do
            if type(item) == "table" then pushGuid(item.guid) end
        end
        for _, bucket in pairs(rawUnits) do
            if type(bucket) == "table" then
                if bucket.guid then
                    pushGuid(bucket.guid)
                else
                    for _, item in ipairs(bucket) do
                        if type(item) == "table" then pushGuid(item.guid) end
                    end
                end
            end
        end
    end
    return guids
end

local function TransferUnitGuid(guid, fromSide, toSide)
    local okU, u = pcall(ScenEdit_GetUnit, { guid = guid })
    if not okU or u == nil then return false end
    local curSide = tostring(SafeField(u, "side", fromSide))
    if curSide == toSide then
        return true
    end
    local ok1, res1 = pcall(ScenEdit_SetUnitSide, { side = curSide, guid = guid, newside = toSide })
    if not (ok1 and res1) then
        pcall(ScenEdit_SetUnitSide, {
            side     = curSide,
            unitname = tostring(SafeField(u, "name", guid)),
            newside  = toSide,
        })
    end
    local okCheck, uAfter = pcall(ScenEdit_GetUnit, { guid = guid })
    return (okCheck and uAfter ~= nil and tostring(SafeField(uAfter, "side", "")) == toSide)
end

local function ApplySideTransfer(tSpec)
    if type(tSpec) ~= "table" then return false end
    local fromSide = tSpec.from or tSpec.side
    local toSide   = tSpec.to or tSpec.newside or ESC_CONFIG.PlayerSide
    if not fromSide or not toSide or fromSide == "" or toSide == "" then return false end

    local okF, fromObj = pcall(VP_GetSide, { side = fromSide })
    local okT, toObj   = pcall(VP_GetSide, { side = toSide })
    if not okF or fromObj == nil or not okT or toObj == nil then
        Log(string.format("WARNING: Side transfer '%s' -> '%s' skipped (missing side).",
            tostring(fromSide), tostring(toSide)), true)
        return false
    end

    -- Phase 1: Snapshot all units, groups, bases, and nested hosted/embarked children
    local initialGuids = CollectSideGuids(fromObj)
    local records      = {}
    local byGuid       = {}
    local queue        = {}

    local function enqueueChild(childGuid, parentGuid)
        if type(childGuid) ~= "string" or childGuid == "" then return end
        local existing = byGuid[childGuid]
        if existing then
            existing.isHosted = true
            if not existing.parentGuid or existing.parentGuid == "" then
                existing.parentGuid = parentGuid
            end
            return
        end
        table.insert(queue, { guid = childGuid, parentGuid = parentGuid, fromParent = true })
    end

    local function inspectChildren(u, parentGuid)
        for _, field in ipairs({ "hostedUnits", "embarkedUnits" }) do
            local container = SafeField(u, field, nil)
            if type(container) == "table" then
                for _, subKey in ipairs({ "Aircraft", "Boats", "aircraft", "boats" }) do
                    local subList = container[subKey]
                    if type(subList) == "table" then
                        for _, childGuid in ipairs(subList) do
                            enqueueChild(childGuid, parentGuid)
                        end
                    end
                end
                for _, entry in ipairs(container) do
                    if type(entry) == "string" then
                        enqueueChild(entry, parentGuid)
                    elseif type(entry) == "table" and entry.guid then
                        enqueueChild(entry.guid, parentGuid)
                    end
                end
            end
        end
    end

    for _, g in ipairs(initialGuids) do
        table.insert(queue, { guid = g })
    end

    local idx = 1
    while idx <= #queue do
        local item = queue[idx]
        idx = idx + 1
        if not byGuid[item.guid] then
            local okU, u = pcall(ScenEdit_GetUnit, { guid = item.guid })
            if okU and u ~= nil then
                local utype = tostring(SafeField(u, "type", ""))
                if utype ~= "Group" then
                    local gObj = SafeField(u, "group", nil)
                    local bObj = SafeField(u, "base", nil)
                    local hObj = SafeField(u, "hostFacility", nil)
                    local gName = (gObj ~= nil) and tostring(SafeField(gObj, "name", "")) or ""
                    local gLead = (gObj ~= nil) and (tostring(SafeField(gObj, "lead", "")) == tostring(item.guid)) or
                        false
                    -- Note: u.hostFacility is an internal Hangar/Dock sub-component (non-nil only when docked/parked);
                    -- u.base is the actual parent Ship/Airbase unit used by ScenEdit_HostUnitToParent & SetUnit.
                    local bGuid = (bObj ~= nil) and tostring(SafeField(bObj, "guid", "")) or nil
                    local rec = {
                        guid        = tostring(u.guid),
                        name        = tostring(SafeField(u, "name", item.guid)),
                        utype       = utype,
                        groupName   = gName,
                        isGroupLead = gLead,
                        isHosted    = (hObj ~= nil) or (item.fromParent == true),
                        parentGuid  = (bGuid and bGuid ~= "") and bGuid or item.parentGuid,
                    }
                    byGuid[rec.guid] = rec
                    table.insert(records, rec)
                    inspectChildren(u, rec.guid)
                end
            end
        end
    end

    -- Phase 2 & 3: Transfer host platforms first (Facility -> Ship -> Submarine), then Aircraft & others
    local counts = { Facility = 0, Ship = 0, Submarine = 0, Aircraft = 0, Other = 0 }
    local function countMoved(utype)
        if counts[utype] ~= nil then
            counts[utype] = counts[utype] + 1
        else
            counts.Other = counts.Other + 1
        end
    end

    for _, phaseType in ipairs({ "Facility", "Ship", "Submarine" }) do
        for _, rec in ipairs(records) do
            if rec.utype == phaseType then
                if TransferUnitGuid(rec.guid, fromSide, toSide) then
                    countMoved(rec.utype)
                end
            end
        end
    end

    for _, rec in ipairs(records) do
        if rec.utype ~= "Facility" and rec.utype ~= "Ship" and rec.utype ~= "Submarine" then
            if TransferUnitGuid(rec.guid, fromSide, toSide) then
                countMoved(rec.utype)
            end
        end
    end

    -- Phase 4: Re-host any dislodged embarked/hosted units & restore home bases (for airborne flights)
    local reHosted = 0
    for _, rec in ipairs(records) do
        local okU, u = pcall(ScenEdit_GetUnit, { guid = rec.guid })
        if okU and u ~= nil then
            if rec.isHosted and rec.parentGuid and rec.parentGuid ~= "" and SafeField(u, "hostFacility", nil) == nil then
                local okH = pcall(ScenEdit_HostUnitToParent, {
                    HostedUnitNameOrID   = rec.guid,
                    SelectedHostNameOrID = rec.parentGuid,
                })
                if okH then reHosted = reHosted + 1 end
            elseif (not rec.isHosted) and rec.parentGuid and rec.parentGuid ~= "" and SafeField(u, "base", nil) == nil then
                pcall(ScenEdit_SetUnit, { guid = rec.guid, base = rec.parentGuid })
            end
        end
    end

    -- Phase 5: Rebuild groups (naval Task Forces, composite bases, airborne flights)
    local groupsMap = {}
    local groupOrder = {}
    for _, rec in ipairs(records) do
        if rec.groupName ~= "" and not rec.isHosted then
            if not groupsMap[rec.groupName] then
                groupsMap[rec.groupName] = {}
                table.insert(groupOrder, rec.groupName)
            end
            table.insert(groupsMap[rec.groupName], rec)
        end
    end

    local groupsRestored = 0
    for _, gName in ipairs(groupOrder) do
        local members = groupsMap[gName]
        table.sort(members, function(a, b)
            if a.isGroupLead ~= b.isGroupLead then return a.isGroupLead end
            return a.name < b.name
        end)
        local restoredAny = false
        for _, m in ipairs(members) do
            local okG = pcall(ScenEdit_SetUnit, { guid = m.guid, group = gName })
            if okG then restoredAny = true end
        end
        if restoredAny then groupsRestored = groupsRestored + 1 end
    end

    -- Phase 6: Final sweep for any stragglers still on fromSide
    local stragglers = 0
    local okF2, fromObjAfter = pcall(VP_GetSide, { side = fromSide })
    if okF2 and fromObjAfter ~= nil then
        for _, g in ipairs(CollectSideGuids(fromObjAfter)) do
            if not byGuid[g] then
                local okU, u = pcall(ScenEdit_GetUnit, { guid = g })
                if okU and u ~= nil and tostring(SafeField(u, "type", "")) ~= "Group" then
                    if TransferUnitGuid(g, fromSide, toSide) then
                        stragglers = stragglers + 1
                    end
                end
            end
        end
    end

    Log(string.format(
        "Transferred '%s' -> '%s': Facilities=%d, Ships=%d, Subs=%d, Aircraft=%d, Other=%d | ReHosted=%d, Groups=%d, Stragglers=%d",
        fromSide, toSide, counts.Facility, counts.Ship, counts.Submarine, counts.Aircraft, counts.Other,
        reHosted, groupsRestored, stragglers), true)
    return true
end

local function ApplySpecialAction(saSpec, stage)
    if type(saSpec) ~= "table" or not saSpec.name or saSpec.name == "" then return false end
    local sideName   = saSpec.side or ESC_CONFIG.PlayerSide
    local actionName = tostring(saSpec.name)
    local desc       = tostring(saSpec.description or actionName)
    local isRep      = (saSpec.repeatable ~= false)
    local scriptText = saSpec.scriptText

    if (not scriptText or scriptText == "") and saSpec.useStageMessage and stage and stage.message then
        local html        = BuildHtmlMessage(stage.message)
        local safeStageId = tostring(stage.id or ""):gsub("\\", "\\\\"):gsub('"', '\\"')
        local safeSide    = tostring(sideName):gsub("\\", "\\\\"):gsub('"', '\\"')
        scriptText        = string.format(
            'if ESC and ESC.PreviewMessage then\n'
            .. '    ESC.PreviewMessage("%s")\n'
            .. 'else\n'
            .. '    ScenEdit_SpecialMessage("%s", [==[\n%s\n]==])\n'
            .. 'end',
            safeStageId, safeSide, html)
    end
    if not scriptText or scriptText == "" then
        Log(string.format("WARNING: Special Action '%s' (%s) has no ScriptText.", actionName, tostring(sideName)), true)
        return false
    end

    local okGet, existing = pcall(ScenEdit_GetSpecialAction, {
        side           = sideName,
        ActionNameOrID = actionName,
    })

    local okSave = false
    if okGet and existing ~= nil then
        okSave = pcall(ScenEdit_SetSpecialAction, {
            side           = sideName,
            ActionNameOrID = actionName,
            description    = desc,
            isActive       = true,
            isRepeatable   = isRep,
            ScriptText     = scriptText,
        })
    else
        local okAdd, added = pcall(ScenEdit_AddSpecialAction, {
            side           = sideName,
            ActionNameOrID = actionName,
            description    = desc,
            isActive       = true,
            isRepeatable   = isRep,
            ScriptText     = scriptText,
        })
        okSave = okAdd and (added ~= nil)
    end

    if okSave then
        Log(string.format("Special Action '%s' (%s, repeatable=%s) registered.",
            actionName, tostring(sideName), tostring(isRep)), false)
    else
        Log(string.format("WARNING: Failed to register Special Action '%s' (%s).",
            actionName, tostring(sideName)), true)
    end
    return okSave
end

local function ExecuteStage(stage, elapsedMin)
    Log(string.format("FIRING stage '%s' (T+%dm, elapsed=%.1fm): %s",
        tostring(stage.id), tonumber(stage.atMinutes) or 0, elapsedMin or 0, tostring(stage.label or "")), true)

    for _, dSpec in ipairs(stage.damages or {}) do
        ApplyUnitDamage(dSpec)
    end
    for _, tSpec in ipairs(stage.sideTransfers or {}) do
        ApplySideTransfer(tSpec)
    end
    for _, mSpec in ipairs(stage.missions or {}) do
        ApplyMissionToggle(mSpec)
    end
    for _, mtSpec in ipairs(stage.missionTransfers or {}) do
        ApplyMissionTransfer(mtSpec)
    end
    for _, docSpec in ipairs(stage.doctrines or {}) do
        ApplyDoctrineChange(docSpec)
    end
    for _, wSpec in ipairs(stage.wraOverrides or {}) do
        ApplyWraOverride(wSpec)
    end
    for _, sSpec in ipairs(stage.manualSalvos or {}) do
        ApplyManualSalvo(sSpec)
    end
    for _, fSpec in ipairs(stage.directFires or {}) do
        ApplyDirectFire(fSpec)
    end
    for _, pSpec in ipairs(stage.postures or {}) do
        ApplyPostureChange(pSpec)
    end
    for _, zSpec in ipairs(stage.zones or {}) do
        ApplyZoneToggle(zSpec)
    end
    if stage.message then
        local targetSide = (type(stage.message) == "table" and stage.message.side) or ESC_CONFIG.PlayerSide
        local loc = (type(stage.message) == "table") and stage.message.location or nil
        if loc == nil and type(stage.message) == "table" and type(stage.message.locationUnit) == "table" then
            local lu = stage.message.locationUnit
            local okU, u = pcall(ScenEdit_GetUnit, {
                side = lu.side or targetSide,
                name = lu.name or lu.unitname,
            })
            if okU and u ~= nil then
                local lat = tonumber(SafeField(u, "latitude", nil))
                local lon = tonumber(SafeField(u, "longitude", nil))
                if lat and lon then
                    loc = { latitude = lat, longitude = lon }
                end
            end
        end
        local html = BuildHtmlMessage(stage.message)
        local okMsg = pcall(ScenEdit_SpecialMessage, targetSide, html, loc)
        if not okMsg then
            Log("WARNING: ScenEdit_SpecialMessage failed for stage '" .. tostring(stage.id) .. "'", true)
        end
    end
    for _, saSpec in ipairs(stage.specialActions or {}) do
        ApplySpecialAction(saSpec, stage)
    end
    if type(stage.onFire) == "function" then
        local okCb, err = pcall(stage.onFire, elapsedMin)
        if not okCb then
            Log("WARNING: Stage onFire error (" .. tostring(stage.id) .. "): " .. tostring(err), true)
        end
    end
end

-- ==============================================================================
-- 5. PRE-SORTED STAGE CACHE & PUBLIC API (O(1) Idle Tick)
-- ==============================================================================
local ORDERED_STAGES = {}
do
    local indexed = {}
    for idx, st in ipairs(ESC_CONFIG.Stages) do
        table.insert(indexed, { idx = idx, stage = st })
    end
    table.sort(indexed, function(a, b)
        local ta = tonumber(a.stage.atMinutes) or 0
        local tb = tonumber(b.stage.atMinutes) or 0
        if ta ~= tb then return ta < tb end
        return a.idx < b.idx
    end)
    for i, item in ipairs(indexed) do
        ORDERED_STAGES[i] = item.stage
    end
end

local RUNTIME = {
    ready            = false,
    state            = nil,
    startEpoch       = 0,
    nextIdx          = 1,
    nextTriggerEpoch = 0,
    allDone          = false,
}

local function RefreshNextPending()
    local fired = (RUNTIME.state and RUNTIME.state.fired) or {}
    for i = 1, #ORDERED_STAGES do
        local st = ORDERED_STAGES[i]
        if st.id and not fired[st.id] then
            RUNTIME.nextIdx = i
            RUNTIME.nextTriggerEpoch = RUNTIME.startEpoch + (tonumber(st.atMinutes) or 0) * 60
            RUNTIME.allDone = false
            return
        end
    end
    RUNTIME.nextIdx = #ORDERED_STAGES + 1
    RUNTIME.nextTriggerEpoch = 0
    RUNTIME.allDone = true
end

function M.Init()
    if not ESC_CONFIG.Enabled then return end
    local state = LoadState()
    local startEpoch = ResolveStartEpoch(state)
    SaveState(state)

    RUNTIME.state      = state
    RUNTIME.startEpoch = startEpoch
    RUNTIME.ready      = true
    RefreshNextPending()

    Log(string.format("Initialized %s (%d stages configured).", M.VERSION, #ORDERED_STAGES), true)
end

local function CheckConvoyLossFlash()
    local cfg = ESC_CONFIG.ConvoyLossFlash
    if not cfg or not cfg.enabled or not RUNTIME.state then return false end
    if RUNTIME.state.fired[cfg.flagId] then return false end
    if cfg.afterStageId and not RUNTIME.state.fired[cfg.afterStageId] then return false end

    for _, uSpec in ipairs(cfg.requiredLostUnits or {}) do
        local candidates = {}
        local primaryName = uSpec.name or uSpec.unitname
        if primaryName then table.insert(candidates, primaryName) end
        if type(uSpec.aliases) == "table" then
            for _, alias in ipairs(uSpec.aliases) do
                table.insert(candidates, alias)
            end
        end
        for _, candName in ipairs(candidates) do
            local okU, u = pcall(ScenEdit_GetUnit, {
                side = uSpec.side or ESC_CONFIG.PlayerSide,
                name = candName,
            })
            if okU and u ~= nil then
                return false
            end
        end
    end

    RUNTIME.state.fired[cfg.flagId] = true
    SaveState(RUNTIME.state)

    if cfg.message then
        local targetSide = (type(cfg.message) == "table" and cfg.message.side) or ESC_CONFIG.PlayerSide
        local html = BuildHtmlMessage(cfg.message)
        local okMsg = pcall(ScenEdit_SpecialMessage, targetSide, html)
        if not okMsg then
            Log("WARNING: ScenEdit_SpecialMessage failed for ConvoyLossFlash.", true)
        end
    end
    Log("EVENT TRIGGERED: Melilla convoy catastrophic loss (F-85 Navarra & A-06 Ysabel sunk) -> FLASH dispatched.", true)
    return true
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

local function SetNoNavZoneActive(sideName, zoneName, activeBool)
    local okZ, changed = pcall(ScenEdit_SetZone, sideName, 0, {
        description = zoneName,
        isActive    = activeBool,
    })
    if okZ and changed ~= nil then
        return true
    end
    local okS, sideObj = pcall(VP_GetSide, { side = sideName })
    if okS and sideObj ~= nil and sideObj.getnonavzone then
        local okG, z = pcall(function() return sideObj:getnonavzone(zoneName) end)
        if okG and z ~= nil then
            local okSet = pcall(function() z.isactive = activeBool end)
            if okSet then return true end
        end
    end
    return false
end

local function CountSuppressedWatchedSams(cfg)
    local watched = cfg.watchedSams or {}
    local total = #watched
    local destroyed = 0
    local blinded = 0
    for _, uName in ipairs(watched) do
        local okU, u = pcall(ScenEdit_GetUnit, {
            side = cfg.samSide or "Algeria",
            name = uName,
        })
        if not okU or u == nil then
            destroyed = destroyed + 1
        elseif not HasOperationalRadar(u) then
            blinded = blinded + 1
        end
    end
    return (destroyed + blinded), total, destroyed, blinded
end

local function CheckMorNfzLift()
    local cfg = ESC_CONFIG.MorNfzLift
    if not cfg or not cfg.enabled or not RUNTIME.state then return false end
    if RUNTIME.state.fired[cfg.flagId] then return false end

    local now = NowEpoch()
    local interval = tonumber(cfg.checkIntervalSec) or 300
    local lastCheck = tonumber(RUNTIME.lastNfzCheckEpoch) or 0
    if lastCheck > 0 and (now - lastCheck) < interval then
        return false
    end
    RUNTIME.lastNfzCheckEpoch = now

    local suppressed, total, destroyed, blinded = CountSuppressedWatchedSams(cfg)
    local threshold = tonumber(cfg.minSuppressedCount) or 7
    if suppressed < threshold then
        return false
    end

    local okZone = SetNoNavZoneActive(cfg.zoneSide or "Morocco", cfg.zoneName or "MOR NFLZ", false)
    if not okZone then
        Log(
            "WARNING: Failed to deactivate No-Nav Zone '" ..
            tostring(cfg.zoneName) .. "' on side '" .. tostring(cfg.zoneSide) .. "'.", true)
    end

    RUNTIME.state.fired[cfg.flagId] = true
    SaveState(RUNTIME.state)

    if cfg.message then
        local targetSide = (type(cfg.message) == "table" and cfg.message.side) or ESC_CONFIG.PlayerSide
        local html = BuildHtmlMessage(cfg.message)
        local okMsg = pcall(ScenEdit_SpecialMessage, targetSide, html)
        if not okMsg then
            Log("WARNING: ScenEdit_SpecialMessage failed for MorNfzLift.", true)
        end
    end

    Log(string.format(
        "EVENT TRIGGERED: Algerian Western LR SAM belt degraded (%d/%d suppressed: %d destroyed, %d radar-blinded) -> '%s' lifted & INTEL dispatched.",
        suppressed, total, destroyed, blinded, tostring(cfg.zoneName)), true)
    return true
end

function M.Tick()
    if not ESC_CONFIG.Enabled then return end
    if not RUNTIME.ready then M.Init() end
    CheckConvoyLossFlash()
    CheckMorNfzLift()
    if RUNTIME.allDone then return end

    local now = NowEpoch()
    if now < RUNTIME.nextTriggerEpoch then return end

    local elapsedMin = math.max(0, (now - RUNTIME.startEpoch) / 60)
    local fired = RUNTIME.state.fired
    local firedAny = false

    for i = RUNTIME.nextIdx, #ORDERED_STAGES do
        local st = ORDERED_STAGES[i]
        local triggerMin = tonumber(st.atMinutes) or 0
        if elapsedMin < triggerMin then
            break
        end
        if st.id and not fired[st.id] then
            fired[st.id] = true
            firedAny = true
            ExecuteStage(st, elapsedMin)
        end
    end

    if firedAny and RUNTIME.ready then
        SaveState(RUNTIME.state)
        RefreshNextPending()
    end
end

function M.ForceStage(stageId)
    if not RUNTIME.ready then M.Init() end
    local elapsedMin = math.max(0, (NowEpoch() - RUNTIME.startEpoch) / 60)
    for _, st in ipairs(ORDERED_STAGES) do
        if st.id == stageId then
            RUNTIME.state.fired[st.id] = true
            ExecuteStage(st, elapsedMin)
            SaveState(RUNTIME.state)
            RefreshNextPending()
            return true
        end
    end
    Log("ForceStage: unknown stage id '" .. tostring(stageId) .. "'", true)
    return false
end

function M.PreviewMessage(stageId)
    for _, st in ipairs(ORDERED_STAGES) do
        if st.id == stageId then
            if not st.message then
                Log("PreviewMessage: stage '" .. tostring(stageId) .. "' has no message.", true)
                return false
            end
            local targetSide = (type(st.message) == "table" and st.message.side) or ESC_CONFIG.PlayerSide
            local html = BuildHtmlMessage(st.message)
            local okMsg = pcall(ScenEdit_SpecialMessage, targetSide, html)
            Log(
                "PreviewMessage('" ..
                tostring(stageId) .. "') -> " .. tostring(okMsg) .. " (" .. tostring(#html) .. " chars)", true)
            return okMsg
        end
    end
    Log("PreviewMessage: unknown stage id '" .. tostring(stageId) .. "'", true)
    return false
end

function M.PreviewConvoySunkFlash()
    local cfg = ESC_CONFIG.ConvoyLossFlash
    if not cfg or not cfg.message then return false end
    local targetSide = (type(cfg.message) == "table" and cfg.message.side) or ESC_CONFIG.PlayerSide
    local html = BuildHtmlMessage(cfg.message)
    local okMsg = pcall(ScenEdit_SpecialMessage, targetSide, html)
    Log("PreviewConvoySunkFlash -> " .. tostring(okMsg) .. " (" .. tostring(#html) .. " chars)", true)
    return okMsg
end

function M.PreviewMorNfzLift()
    local cfg = ESC_CONFIG.MorNfzLift
    if not cfg or not cfg.message then return false end
    local targetSide = (type(cfg.message) == "table" and cfg.message.side) or ESC_CONFIG.PlayerSide
    local html = BuildHtmlMessage(cfg.message)
    local okMsg = pcall(ScenEdit_SpecialMessage, targetSide, html)
    Log("PreviewMorNfzLift -> " .. tostring(okMsg) .. " (" .. tostring(#html) .. " chars)", true)
    return okMsg
end

function M.FireKiloSalvo()
    local okAny = false
    for i = 1, 4 do
        local ok = ApplyManualSalvo({
            side        = "Algeria",
            mission     = "ALG SUB STRIKE " .. i,
            weaponDbids = { 3272, 2713 },
        })
        if ok then okAny = true end
    end
    return okAny
end

function M.TransferSide(fromSide, toSide)
    return ApplySideTransfer({ from = fromSide, to = toSide or ESC_CONFIG.PlayerSide })
end

function M.OnAlgerianUnitDestroyed()
    if not ESC_CONFIG.Enabled then return false end
    if not RUNTIME.ready then M.Init() end

    local FLAG_ID = "EVT_ALG_HOSTILE_ON_SPANISH_KILL"
    if RUNTIME.state and RUNTIME.state.fired[FLAG_ID] then
        return false
    end

    local okP, curPosture = pcall(ScenEdit_GetSidePosture, "Algeria", "Spain")
    if okP and curPosture == "H" then
        RUNTIME.state.fired[FLAG_ID] = true
        SaveState(RUNTIME.state)
        return false
    end

    local okX, uX = pcall(function()
        if ScenEdit_UnitX then return ScenEdit_UnitX() end
        if UnitX then return UnitX() end
        return nil
    end)
    if not okX or uX == nil then return false end

    local victimSide = tostring(SafeField(uX, "side", ""))
    local victimType = tostring(SafeField(uX, "type", ""))
    local victimName = tostring(SafeField(uX, "name", "?"))
    if victimSide ~= "Algeria" then return false end
    if victimType ~= "Ship" and victimType ~= "Submarine" and victimType ~= "Facility" then
        return false
    end

    local okY, uY = pcall(function()
        if ScenEdit_UnitY then return ScenEdit_UnitY() end
        if UnitY then return UnitY() end
        return nil
    end)
    local killerObj = nil
    if okY and IsObject(uY) then
        local nested = SafeField(uY, "unit", nil)
        killerObj = IsObject(nested) and nested or uY
    end

    local killerSide = killerObj and tostring(SafeField(killerObj, "side", "")) or ""
    if killerSide == "" and IsObject(uY) then
        killerSide = tostring(SafeField(uY, "side", ""))
    end
    local killerName = killerObj and tostring(SafeField(killerObj, "name", "unknown")) or "unknown"

    if killerSide ~= "Spain" and killerSide ~= "Spain NPC" then
        if IsDevMode() then
            Log(string.format("OnAlgerianUnitDestroyed: ignored '%s' (%s) loss by '%s' (%s).",
                victimName, victimType, killerName, killerSide ~= "" and killerSide or "nil"), false)
        end
        return false
    end

    ApplyPostureChange({ from = "Algeria", to = "Spain", posture = "H" })
    RUNTIME.state.fired[FLAG_ID] = true
    SaveState(RUNTIME.state)
    Log(
        string.format(
            "EVENT TRIGGERED: %s (%s) destroyed '%s' (%s) -> Algeria posture toward Spain set to Hostile ('H').",
            killerName, killerSide, victimName, victimType), true)
    return true
end

function M.Reset()
    pcall(ScenEdit_SetKeyValue, ESC_CONFIG.StateKey, "")
    for _, st in ipairs(ORDERED_STAGES) do
        for _, saSpec in ipairs(st.specialActions or {}) do
            pcall(ScenEdit_SetSpecialAction, {
                side           = saSpec.side or ESC_CONFIG.PlayerSide,
                ActionNameOrID = saSpec.name,
                mode           = "remove",
            })
        end
    end
    local nfzCfg = ESC_CONFIG.MorNfzLift
    if nfzCfg and nfzCfg.zoneSide and nfzCfg.zoneName then
        SetNoNavZoneActive(nfzCfg.zoneSide, nfzCfg.zoneName, true)
    end
    RUNTIME.ready             = false
    RUNTIME.state             = nil
    RUNTIME.startEpoch        = 0
    RUNTIME.nextIdx           = 1
    RUNTIME.nextTriggerEpoch  = 0
    RUNTIME.lastNfzCheckEpoch = 0
    RUNTIME.allDone           = false
    Log("Reset escalation state (" .. ESC_CONFIG.StateKey .. " cleared).", true)
end

function M.SetDevMode(enabled)
    pcall(ScenEdit_SetKeyValue, ESC_CONFIG.DevModeKey, enabled and "true" or "false")
    print("[ESC " .. M.VERSION .. "] DevMode = " .. tostring(enabled and true or false))
end

function M.Status()
    local state = RUNTIME.ready and RUNTIME.state or LoadState()
    local startEpoch = RUNTIME.ready and RUNTIME.startEpoch or (state.startEpoch or ResolveStartEpoch(state))
    local elapsedMin = math.max(0, (NowEpoch() - startEpoch) / 60)
    local nextInfo = "ALL_DONE"
    if RUNTIME.ready and not RUNTIME.allDone and ORDERED_STAGES[RUNTIME.nextIdx] then
        local nxt = ORDERED_STAGES[RUNTIME.nextIdx]
        nextInfo = string.format("%s @ T+%dm", tostring(nxt.id), tonumber(nxt.atMinutes) or 0)
    elseif not RUNTIME.ready then
        nextInfo = "UNINITIALIZED"
    end
    print("=================================================================")
    print(string.format("[ESC %s] Enabled=%s | Elapsed=%.1f min | Stages=%d | Next=%s",
        M.VERSION, tostring(ESC_CONFIG.Enabled), elapsedMin, #ORDERED_STAGES, nextInfo))
    for _, st in ipairs(ORDERED_STAGES) do
        local mark = (st.id and state.fired[st.id]) and "DONE" or "WAIT"
        print(string.format("  [%s] T+%3dm | %-28s | %s",
            mark, tonumber(st.atMinutes) or 0, tostring(st.id), tostring(st.label or "")))
    end
    local nfzCfg = ESC_CONFIG.MorNfzLift
    if nfzCfg then
        if state.fired[nfzCfg.flagId] then
            print(string.format("  [LIFTED] %s (%s) -> deactivated", tostring(nfzCfg.zoneName), tostring(nfzCfg.zoneSide)))
        else
            local sup, tot, des, bld = CountSuppressedWatchedSams(nfzCfg)
            print(string.format("  [ACTIVE] %s (%s) -> %d/%d suppressed (%d destroyed, %d blinded; lifts at %d)",
                tostring(nfzCfg.zoneName), tostring(nfzCfg.zoneSide), sup, tot, des, bld,
                tonumber(nfzCfg.minSuppressedCount) or 7))
        end
    end
    print("=================================================================")
end

ESC = M

if ESC_CONFIG.Enabled and not _G["ESC_NO_AUTORUN"] then
    M.Init()
end
