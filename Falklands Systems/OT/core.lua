-- ==============================================================================
-- FALKLANDS 2027: OBJECTIVE TRACKER & C2 DIRECTIVE ENGINE (OT)
-- SCRIPT 1: MASTER CONTROLLER & EVALUATOR v4
-- ==============================================================================
-- USAGE AND BORROWING:
-- If you utilize this engine or its core functions in your own public scenario,
-- I would highly appreciate a small credit to the original author and scenario
-- in your scenario description. Thank you and enjoy the game!
-- ==============================================================================
-- README & OPERATIONAL ARCHITECTURE
--
-- PURPOSE:
-- Serves as the primary Command & Control (C2) operational directive HUD for the
-- player across the 21-day campaign. Tracks 4 operational phases:
--   Phase 1: UK to Ascension Island Staging & Deep Logistics (0 - 168 hrs)
--   Phase 2: South Atlantic Transit & Chokepoint Defense (168 - 336 hrs)
--   Phase 3: Amphibious Assault & D-Day Landings (336 - 408 hrs)
--   Phase 4: Island Liberation & Strategic Consolidation (408 - 500 hrs)
--
-- CORE CAPABILITIES:
-- 1. Deep Ascension Logistics: Tracks airfield expansion, fuel pumping, lighterage
--    barges, STUFT tanker fleet bunkering, and troop air-to-sea cross-decking.
-- 2. Smart Autonomous Evaluators: Automatically computes progress from GCE zone
--    control, unit elimination status, coordinates/distance, and cargo stores.
-- 3. Dual-Interface Bridge:
--    - In-Game Modal: Special Action popup (UI_CallAdvancedHTMLDialog) that pauses
--      the clock for calm operational review.
--    - Second-Screen Companion: Exports 'ot_state.js' to disk for real-time live
--      auto-refreshing in an external browser window (OT/companion.html).
-- ==============================================================================

OT = OT or {}
OT.VERSION = "v1"

local function IsDevMode()
    local val = ScenEdit_GetKeyValue("FALKL_DEV_MODE")
    if val == "false" or val == "0" or val == "FALSE" then
        return false
    end
    return true
end

-- ==============================================================================
-- 1. OBJECTIVE & TASK REGISTRY DEFINITION
-- ==============================================================================
OT.Tasks = {
    -- --------------------------------------------------------------------------
    -- PHASE 1: FORCE PROJECTION & ASCENSION STAGING (0 - 168 hrs / Days 1 - 7)
    -- --------------------------------------------------------------------------
    ["P1_SAIL_ASCENSION"] = {
        id = "P1_SAIL_ASCENSION",
        phase = 1,
        category = "STRATEGIC",
        code = "OP-ASC-01",
        title = "Sail Task Force to Ascension Island",
        location = "Ascension Island (Clarence Bay / Wideawake)",
        coords = "-7.9697, -14.3938",
        desc = "Navigate the Carrier Strike Group (HMS Queen Elizabeth) and auxiliary amphibious groups 3,800 NM south to Ascension Island staging anchorage.",
        status = "ACTIVE", -- PENDING, ACTIVE, COMPLETED, FAILED
        progress = 0,
        maxProgress = 100,
        progressUnit = "%",
        evaluator = function()
            local flag = ScenEdit_GetKeyValue("UK_CARRIER_ARRIVES_ASCENSION")
            if flag == "true" or flag == "TRUE" then
                return true, 100
            end
            local qe = ScenEdit_GetUnit({ side = "UK", name = "HMS Queen Elizabeth" })
            if qe then
                local lat = tonumber(qe.latitude) or 0
                local lon = tonumber(qe.longitude) or 0
                -- Ascension approx -7.97, -14.39
                local dLat = lat - (-7.9697)
                local dLon = lon - (-14.3938)
                local dist = math.sqrt(dLat * dLat + dLon * dLon) * 60 -- approx NM
                if dist <= 60 then
                    ScenEdit_SetKeyValue("UK_CARRIER_ARRIVES_ASCENSION", "true")
                    return true, 100
                end
                local pct = math.floor(math.max(0, math.min(95, (3800 - dist) / 3800 * 100)))
                return false, pct
            end
            return false, 0
        end
    },

    ["P1_AIRFIELD_EXPAND"] = {
        id = "P1_AIRFIELD_EXPAND",
        phase = 1,
        category = "LOGISTICS",
        code = "LOG-ASC-02",
        title = "Wideawake Airfield Expansion & Support Infrastructure",
        location = "Wideawake Airfield, Ascension Island",
        coords = "-7.9697, -14.3938",
        desc = "Establish expeditionary airfield support: bulk aviation kerosene pumping (5,000 tons target), mobile aircraft maintenance workshops (6 units), and field hospital medical facilities (Role 2/3).",
        status = "ACTIVE",
        progress = 0,
        maxProgress = 100,
        progressUnit = "%",
        evaluator = function()
            local fuel = tonumber(ScenEdit_GetKeyValue("OT_LOG_ASCENSION_FUEL")) or 0       -- Target: 5000t
            local shelters = tonumber(ScenEdit_GetKeyValue("OT_LOG_ASCENSION_SHELTERS")) or 0 -- Target: 6 units
            local medical = tonumber(ScenEdit_GetKeyValue("OT_LOG_ASCENSION_MED")) or 0     -- Target: 1 unit

            local fuelScore = math.min(1.0, fuel / 5000)
            local shelterScore = math.min(1.0, shelters / 6)
            local medScore = math.min(1.0, medical / 1)

            local totalPct = math.floor(((fuelScore * 0.5) + (shelterScore * 0.3) + (medScore * 0.2)) * 100)
            if totalPct >= 100 then
                return true, 100
            end
            return false, totalPct
        end
    },

    ["P1_BARGE_LIGHTERAGE"] = {
        id = "P1_BARGE_LIGHTERAGE",
        phase = 1,
        category = "LOGISTICS",
        code = "LOG-ASC-03",
        title = "Deploy Clarence Bay Lighterage & Mexeflote Barges",
        location = "Clarence Bay Anchorage, Ascension",
        coords = "-7.9250, -14.4150",
        desc = "Deploy 4x Mexeflote powered rafts and amphibious LCVPs from Bay-class transports to establish shallow-water cargo shuttles from deep-water anchorages to shore.",
        status = "ACTIVE",
        progress = 0,
        maxProgress = 4,
        progressUnit = "Barges",
        evaluator = function()
            local barges = tonumber(ScenEdit_GetKeyValue("OT_LOG_ASCENSION_BARGES")) or 0
            if barges >= 4 then
                return true, 4
            end
            return false, barges
        end
    },

    ["P1_STUFT_BUNKERING"] = {
        id = "P1_STUFT_BUNKERING",
        phase = 1,
        category = "LOGISTICS",
        code = "LOG-ASC-04",
        title = "Complete Fleet Bunkering from STUFT Commercial Tankers",
        location = "Ascension Staging Box",
        coords = "-7.9000, -14.4000",
        desc = "Replenish carrier strike group, destroyers, and amphibious auxiliaries from commercial STUFT tankers (MV Leander Fisher, Fure Vanguard) and RFA fleet oilers before departing south.",
        status = "ACTIVE",
        progress = 0,
        maxProgress = 6,
        progressUnit = "Capital Ships",
        evaluator = function()
            local bunkered = tonumber(ScenEdit_GetKeyValue("OT_LOG_ASCENSION_BUNKERED_SHIPS")) or 0
            if bunkered >= 6 then
                return true, 6
            end
            return false, bunkered
        end
    },

    ["P1_TROOP_CROSSDECK"] = {
        id = "P1_TROOP_CROSSDECK",
        phase = 1,
        category = "LOGISTICS",
        code = "LOG-ASC-05",
        title = "Strategic Troop Air-to-Sea Cross-Decking",
        location = "Clarence Bay / Bay-class LSDAs",
        coords = "-7.9300, -14.4100",
        desc = "Airlift Royal Marines, Paras, and combat combat personnel via RAF Voyager/C-17 to Wideawake, then cross-deck and embark them onto Bay-class assault ships (RFA Lyme Bay) for combat landings.",
        status = "ACTIVE",
        progress = 0,
        maxProgress = 1200,
        progressUnit = "Troops",
        evaluator = function()
            local troops = tonumber(ScenEdit_GetKeyValue("OT_LOG_ASCENSION_TROOPS_EMBARKED")) or 0
            if troops >= 1200 then
                return true, 1200
            end
            return false, troops
        end
    },

    ["P1_AAR_TRACKS"] = {
        id = "P1_AAR_TRACKS",
        phase = 1,
        category = "OPERATIONAL",
        code = "AIR-AAR-01",
        title = "Establish Atlantic Tanker Refueling Tracks",
        location = "Central Atlantic Air Corridors",
        coords = "0.0000, -20.0000",
        desc = "Maintain continuous airborne air-to-air refueling (AAR) tracks using RAF Voyager KC.3 tankers to support transatlantic transport and maritime patrol flights.",
        status = "ACTIVE",
        progress = 0,
        maxProgress = 100,
        progressUnit = "%",
        evaluator = function()
            local aarActive = ScenEdit_GetKeyValue("OT_AAR_TRACKS_ONLINE")
            if aarActive == "true" or aarActive == "TRUE" then
                return true, 100
            end
            -- Check if any Voyager is airborne
            local ukSide = VP_GetSide({ side = "UK" })
            if ukSide and ukSide.units then
                for _, u in ipairs(ukSide.units) do
                    if u.type == "Aircraft" and string.find(u.name, "Voyager") then
                        return true, 100
                    end
                end
            end
            return false, 0
        end
    },

    ["P1_ISR_COVERAGE"] = {
        id = "P1_ISR_COVERAGE",
        phase = 1,
        category = "ASW / RECON",
        code = "ISR-ATL-01",
        title = "Maintain Ocean Surveillance & MPA Screening",
        location = "Atlantic Transit Corridors",
        coords = "-15.0000, -25.0000",
        desc = "Maintain continuous maritime patrol and ELINT coverage using RAF Poseidon MRA.1 and RC-135W Rivet Joint to sanitize the transit lane of hostile surface/subsurface shadowers.",
        status = "ACTIVE",
        progress = 0,
        maxProgress = 100,
        progressUnit = "%",
        evaluator = function()
            local isrFlag = ScenEdit_GetKeyValue("OT_ISR_COVERAGE_ONLINE")
            if isrFlag == "true" or isrFlag == "TRUE" then
                return true, 100
            end
            return false, 50 -- In progress
        end
    },

    ["P1_DEFEND_STAGING"] = {
        id = "P1_DEFEND_STAGING",
        phase = 1,
        category = "TACTICAL",
        code = "DEF-ASC-01",
        title = "Defend Ascension Island Anchorage & Facilities",
        location = "Ascension 50 NM Defense Perimeter",
        coords = "-7.9697, -14.3938",
        desc = "Screen Ascension Island against Argentine covert trawlers, loitering drone strikes, and diesel-electric submarine probes (REE Tier 1 events).",
        status = "ACTIVE",
        progress = 0,
        maxProgress = 100,
        progressUnit = "%",
        evaluator = function()
            local defFlag = ScenEdit_GetKeyValue("OT_ASCENSION_DEFENSE_SECURED")
            if defFlag == "true" or defFlag == "TRUE" then
                return true, 100
            end
            return false, 0
        end
    },

    -- --------------------------------------------------------------------------
    -- PHASE 2: SOUTH ATLANTIC TRANSIT & CHOKEPOINT DEFENSE (168 - 336 hrs / Days 7 - 14)
    -- --------------------------------------------------------------------------
    ["P2_TRANSIT_SOUTH"] = {
        id = "P2_TRANSIT_SOUTH",
        phase = 2,
        category = "STRATEGIC",
        code = "OP-FLK-01",
        title = "South Atlantic Transit to Falklands Exclusion Zone",
        location = "South Atlantic Transit Track (3,400 NM)",
        coords = "-35.0000, -45.0000",
        desc = "Navigate the fully replenished Task Force south from Ascension Island into the Total Exclusion Zone (TEZ).",
        status = "PENDING",
        progress = 0,
        maxProgress = 100,
        progressUnit = "%",
        evaluator = function()
            local qe = ScenEdit_GetUnit({ side = "UK", name = "HMS Queen Elizabeth" })
            if qe then
                local lat = tonumber(qe.latitude) or 0
                if lat <= -45.0 then
                    return true, 100
                elseif lat <= -25.0 then
                    return false, 50
                end
            end
            return false, 0
        end
    },

    ["P2_ASW_SCREEN"] = {
        id = "P2_ASW_SCREEN",
        phase = 2,
        category = "ASW / RECON",
        code = "ASW-FLK-02",
        title = "Neutralize Argentine Submarine Intercept Axes",
        location = "North & East Falklands Approaches",
        coords = "-49.5000, -58.0000",
        desc = "Sanitize approach corridors against Argentine Type 209 submarines (ARA Santa Cruz, ARA Salta) using Merlin HM.2 dipping sonar and Poseidon sonobuoy barriers.",
        status = "PENDING",
        progress = 0,
        maxProgress = 2,
        progressUnit = "SSKs",
        evaluator = function()
            local subKills = tonumber(ScenEdit_GetKeyValue("OT_ARG_SSK_KILLS")) or 0
            if subKills >= 2 then
                return true, 2
            end
            return false, subKills
        end
    },

    ["P2_UNMASK_TROJANS"] = {
        id = "P2_UNMASK_TROJANS",
        phase = 2,
        category = "TACTICAL",
        code = "NSAP-TRJ-01",
        title = "Identify & Neutralize Covert Asymmetric Trawlers",
        location = "Falklands Maritime Approaches",
        coords = "-50.0000, -55.0000",
        desc = "Intercept, inspect, and neutralize Argentine covert spy trawlers and drone motherships masquerading as neutral shipping (NSAP Trojan Matrix).",
        status = "PENDING",
        progress = 0,
        maxProgress = 100,
        progressUnit = "%",
        evaluator = function()
            local trojansCleaned = tonumber(ScenEdit_GetKeyValue("NSAP_TROJANS_RESOLVED")) or 0
            if trojansCleaned >= 2 then
                return true, 100
            end
            return false, math.min(100, trojansCleaned * 50)
        end
    },

    ["P2_STAGING_BOX_EAST"] = {
        id = "P2_STAGING_BOX_EAST",
        phase = 2,
        category = "OPERATIONAL",
        code = "OP-STG-02",
        title = "Establish Forward Carrier Staging Box East",
        location = "150 NM East of Falkland Islands",
        coords = "-51.5000, -54.0000",
        desc = "Establish operating box 150 NM East of East Falkland outside land-based Exocet envelope to launch offensive air strikes and CAP.",
        status = "PENDING",
        progress = 0,
        maxProgress = 100,
        progressUnit = "%",
        evaluator = function()
            local qe = ScenEdit_GetUnit({ side = "UK", name = "HMS Queen Elizabeth" })
            if qe then
                local lat = tonumber(qe.latitude) or 0
                local lon = tonumber(qe.longitude) or 0
                if lat <= -50.0 and lat >= -53.0 and lon >= -56.0 and lon <= -52.0 then
                    return true, 100
                end
            end
            return false, 0
        end
    },

    -- --------------------------------------------------------------------------
    -- PHASE 3: AMPHIBIOUS ASSAULT & D-DAY LANDINGS (336 - 408 hrs / Days 14 - 17)
    -- --------------------------------------------------------------------------
    ["P3_SEAD_COASTAL"] = {
        id = "P3_SEAD_COASTAL",
        phase = 3,
        category = "TACTICAL",
        code = "SEAD-CST-01",
        title = "Suppress Argentine Coastal Defense Batteries",
        location = "Fanning Head & North Littorals",
        coords = "-51.4653, -59.1361",
        desc = "Destroy or neutralize Argentine MM.40 Exocet and IAI Sea Breaker coastal missile batteries interdicting landing bay approaches.",
        status = "PENDING",
        progress = 0,
        maxProgress = 100,
        progressUnit = "%",
        evaluator = function()
            local exocetBty = ScenEdit_GetUnit({ side = "Argentina", name = "ARG Coastal SSM (Exocet)" })
            if not exocetBty or exocetBty.isDestroyed then
                return true, 100
            end
            return false, 0
        end
    },

    ["P3_BEACHHEAD_LANDING"] = {
        id = "P3_BEACHHEAD_LANDING",
        phase = 3,
        category = "STRATEGIC",
        code = "AMP-LND-01",
        title = "Establish San Carlos Amphibious Beachhead",
        location = "San Carlos Water (Zone San Carlos)",
        coords = "-51.5200, -59.0300",
        desc = "Insert Royal Marines and Army combat teams into San Carlos Water. Establish at least 50% GCE territorial control.",
        status = "PENDING",
        progress = 0,
        maxProgress = 100,
        progressUnit = "%",
        evaluator = function()
            local ctrl = tonumber(ScenEdit_GetKeyValue("ZCTRL_ZONE_SAN_CARLOS_CTRL_PCT")) or 0
            if ctrl >= 50 then
                return true, 100
            end
            return false, ctrl * 2
        end
    },

    -- --------------------------------------------------------------------------
    -- PHASE 4: ISLAND LIBERATION & STRATEGIC CONSOLIDATION (408 - 500 hrs / Days 17 - 21)
    -- --------------------------------------------------------------------------
    ["P4_NEUTRALIZE_IADS"] = {
        id = "P4_NEUTRALIZE_IADS",
        phase = 4,
        category = "TACTICAL",
        code = "SEAD-STR-02",
        title = "Neutralize Strategic Air Defense Umbrella (Patriot PAC-2)",
        location = "Mount Pleasant Airport",
        coords = "-51.8220, -58.4460",
        desc = "Destroy the Argentine MIM-104 Patriot PAC-2 battery and AN/TPS-77 3D radar to restore British air superiority over East Falkland.",
        status = "PENDING",
        progress = 0,
        maxProgress = 100,
        progressUnit = "%",
        evaluator = function()
            local pat = ScenEdit_GetUnit({ side = "Argentina", name = "ARG Patriot Battery" })
            local rdr = ScenEdit_GetUnit({ side = "Argentina", name = "ARG TPS-77 Radar" })
            local destroyedCount = 0
            if not pat or pat.isDestroyed then destroyedCount = destroyedCount + 1 end
            if not rdr or rdr.isDestroyed then destroyedCount = destroyedCount + 1 end
            if destroyedCount >= 2 then
                return true, 100
            end
            return false, destroyedCount * 50
        end
    },

    ["P4_LIBERATE_PLEASANT"] = {
        id = "P4_LIBERATE_PLEASANT",
        phase = 4,
        category = "STRATEGIC",
        code = "OP-MPA-01",
        title = "Liberate Mount Pleasant Airfield",
        location = "Zone Mount Pleasant",
        coords = "-51.8220, -58.4460",
        desc = "Advance ground combat power to secure Mount Pleasant Airfield (85%+ control) to capture the runway and establish direct RAF strategic air transport.",
        status = "PENDING",
        progress = 0,
        maxProgress = 100,
        progressUnit = "%",
        evaluator = function()
            local secured = ScenEdit_GetKeyValue("ZCTRL_ZONE_PLEASANT_SECURED")
            if secured == "TRUE" or secured == "true" then
                return true, 100
            end
            local ctrl = tonumber(ScenEdit_GetKeyValue("ZCTRL_ZONE_PLEASANT_CTRL_PCT")) or 0
            return false, math.min(99, math.floor(ctrl / 85 * 100))
        end
    },

    ["P4_LIBERATE_STANLEY"] = {
        id = "P4_LIBERATE_STANLEY",
        phase = 4,
        category = "STRATEGIC",
        code = "OP-STY-01",
        title = "Liberate Stanley Capital & Naval Port",
        location = "Zone Stanley",
        coords = "-51.6900, -57.8500",
        desc = "Capture and secure the capital city of Stanley (85%+ control) to force the surrender of the Argentine garrison and conclude theater operations.",
        status = "PENDING",
        progress = 0,
        maxProgress = 100,
        progressUnit = "%",
        evaluator = function()
            local secured = ScenEdit_GetKeyValue("ZCTRL_ZONE_STANLEY_SECURED")
            if secured == "TRUE" or secured == "true" then
                return true, 100
            end
            local ctrl = tonumber(ScenEdit_GetKeyValue("ZCTRL_ZONE_STANLEY_CTRL_PCT")) or 0
            return false, math.min(99, math.floor(ctrl / 85 * 100))
        end
    }
}

-- Ordered task list for clean presentation
OT.TaskOrder = {
    "P1_SAIL_ASCENSION", "P1_AIRFIELD_EXPAND", "P1_BARGE_LIGHTERAGE", "P1_STUFT_BUNKERING",
    "P1_TROOP_CROSSDECK", "P1_AAR_TRACKS", "P1_ISR_COVERAGE", "P1_DEFEND_STAGING",
    "P2_TRANSIT_SOUTH", "P2_ASW_SCREEN", "P2_UNMASK_TROJANS", "P2_STAGING_BOX_EAST",
    "P3_SEAD_COASTAL", "P3_BEACHHEAD_LANDING",
    "P4_NEUTRALIZE_IADS", "P4_LIBERATE_PLEASANT", "P4_LIBERATE_STANLEY"
}

-- ==============================================================================
-- 2. EVALUATION & COMMODITY MANAGEMENT API
-- ==============================================================================

--- Evaluates all registered objectives and updates their progress / completion state.
function OT.EvaluateAll()
    local completedCount = 0
    local totalCount = 0
    local devMode = IsDevMode()

    for _, taskId in ipairs(OT.TaskOrder) do
        local task = OT.Tasks[taskId]
        if task then
            totalCount = totalCount + 1
            if task.status == "ACTIVE" then
                local success, isDone, progVal = pcall(task.evaluator)
                if success then
                    if isDone then
                        task.status = "COMPLETED"
                        task.progress = task.maxProgress
                        ScenEdit_SetKeyValue("OT_STATUS_" .. taskId, "COMPLETED")
                        if devMode then
                            print(string.format("[OT Evaluator] Task Completed: %s (%s)", taskId, task.title))
                        end
                    elseif progVal ~= nil then
                        task.progress = progVal
                    end
                end
            elseif task.status == "COMPLETED" then
                completedCount = completedCount + 1
            end
        end
    end

    -- Automatically activate Phase 2 tasks when Phase 1 core milestone is reached
    local p1Done = (OT.Tasks["P1_SAIL_ASCENSION"].status == "COMPLETED")
    if p1Done then
        for _, taskId in ipairs(OT.TaskOrder) do
            local task = OT.Tasks[taskId]
            if task and task.phase == 2 and task.status == "PENDING" then
                task.status = "ACTIVE"
            end
        end
    end

    -- Automatically activate Phase 3 tasks when south transit is achieved
    local p2Done = (OT.Tasks["P2_TRANSIT_SOUTH"].status == "COMPLETED")
    if p2Done then
        for _, taskId in ipairs(OT.TaskOrder) do
            local task = OT.Tasks[taskId]
            if task and task.phase == 3 and task.status == "PENDING" then
                task.status = "ACTIVE"
            end
        end
    end

    -- Automatically activate Phase 4 tasks when beachhead is secured
    local p3Done = (OT.Tasks["P3_BEACHHEAD_LANDING"].status == "COMPLETED")
    if p3Done then
        for _, taskId in ipairs(OT.TaskOrder) do
            local task = OT.Tasks[taskId]
            if task and task.phase == 4 and task.status == "PENDING" then
                task.status = "ACTIVE"
            end
        end
    end

    -- Update global tracker Key-Values
    local overallPct = math.floor((completedCount / math.max(1, totalCount)) * 100)
    ScenEdit_SetKeyValue("OT_CAMPAIGN_PROGRESS_PCT", tostring(overallPct))

    -- Export fresh companion state to disk for second-screen companion
    pcall(OT.ExportCompanionState)

    return overallPct
end

--- Increments an Ascension logistics commodity and triggers re-evaluation.
-- @param commodityType string: "FUEL", "SHELTERS", "MED", "BARGES", "BUNKER", "TROOPS"
-- @param amount number
function OT.AddLogisticsCommodity(commodityType, amount)
    amount = tonumber(amount) or 0
    if commodityType == "FUEL" then
        local cur = tonumber(ScenEdit_GetKeyValue("OT_LOG_ASCENSION_FUEL")) or 0
        ScenEdit_SetKeyValue("OT_LOG_ASCENSION_FUEL", tostring(cur + amount))
    elseif commodityType == "SHELTERS" then
        local cur = tonumber(ScenEdit_GetKeyValue("OT_LOG_ASCENSION_SHELTERS")) or 0
        ScenEdit_SetKeyValue("OT_LOG_ASCENSION_SHELTERS", tostring(cur + amount))
    elseif commodityType == "MED" then
        local cur = tonumber(ScenEdit_GetKeyValue("OT_LOG_ASCENSION_MED")) or 0
        ScenEdit_SetKeyValue("OT_LOG_ASCENSION_MED", tostring(cur + amount))
    elseif commodityType == "BARGES" then
        local cur = tonumber(ScenEdit_GetKeyValue("OT_LOG_ASCENSION_BARGES")) or 0
        ScenEdit_SetKeyValue("OT_LOG_ASCENSION_BARGES", tostring(cur + amount))
    elseif commodityType == "BUNKER" then
        local cur = tonumber(ScenEdit_GetKeyValue("OT_LOG_ASCENSION_BUNKERED_SHIPS")) or 0
        ScenEdit_SetKeyValue("OT_LOG_ASCENSION_BUNKERED_SHIPS", tostring(cur + amount))
    elseif commodityType == "TROOPS" then
        local cur = tonumber(ScenEdit_GetKeyValue("OT_LOG_ASCENSION_TROOPS_EMBARKED")) or 0
        ScenEdit_SetKeyValue("OT_LOG_ASCENSION_TROOPS_EMBARKED", tostring(cur + amount))
    end

    OT.EvaluateAll()
end

--- Allows dynamic quest / event injection (e.g. from REE master-ticker)
function OT.AddTask(taskId, taskDef)
    if not taskId or not taskDef then return end
    OT.Tasks[taskId] = taskDef
    table.insert(OT.TaskOrder, taskId)
    OT.EvaluateAll()
end

--- Completes a specific task by ID
function OT.CompleteTask(taskId)
    if OT.Tasks[taskId] then
        OT.Tasks[taskId].status = "COMPLETED"
        OT.Tasks[taskId].progress = OT.Tasks[taskId].maxProgress
        ScenEdit_SetKeyValue("OT_STATUS_" .. taskId, "COMPLETED")
        OT.EvaluateAll()
    end
end

-- ==============================================================================
-- 3. DISK EXPORT FOR DUAL-MONITOR COMPANION (ot_state.js)
-- ==============================================================================
function OT.ExportCompanionState()
    local state = {
        campaignProgress = tonumber(ScenEdit_GetKeyValue("OT_CAMPAIGN_PROGRESS_PCT")) or 0,
        gameTime = ScenEdit_CurrentTime(),
        tasks = {}
    }

    for _, taskId in ipairs(OT.TaskOrder) do
        local t = OT.Tasks[taskId]
        if t then
            table.insert(state.tasks, {
                id = t.id,
                phase = t.phase,
                category = t.category,
                code = t.code,
                title = t.title,
                location = t.location,
                coords = t.coords,
                desc = t.desc,
                status = t.status,
                progress = t.progress,
                maxProgress = t.maxProgress,
                progressUnit = t.progressUnit
            })
        end
    end

    -- Convert to JSON
    local jsonStr = ""
    local success, res = pcall(function()
        local parts = {}
        for _, t in ipairs(state.tasks) do
            local item = string.format(
                '{"id":"%s","phase":%d,"category":"%s","code":"%s","title":"%s","location":"%s","coords":"%s","desc":"%s","status":"%s","progress":%d,"maxProgress":%d,"progressUnit":"%s"}',
                t.id, t.phase, t.category, t.code,
                string.gsub(t.title, '"', '\\"'),
                string.gsub(t.location, '"', '\\"'),
                t.coords,
                string.gsub(t.desc, '"', '\\"'),
                t.status, t.progress, t.maxProgress, t.progressUnit
            )
            table.insert(parts, item)
        end
        return string.format('window.OT_STATE = {\n  "campaignProgress": %d,\n  "gameTime": %d,\n  "tasks": [\n    %s\n  ]\n};',
            state.campaignProgress, state.gameTime, table.concat(parts, ",\n    "))
    end)

    -- Developer Mode check (respects FALKL_DEV_MODE in CMO Key-Value Store)
    local function IsDevMode()
        local val = ScenEdit_GetKeyValue("FALKL_DEV_MODE")
        if val == "false" or val == "0" or val == "FALSE" then
            return false
        end
        return true
    end

    if success and res then
        local isDev = IsDevMode()
        local scenFolder = _scenariofolder_ or ""
        if scenFolder ~= "" and not scenFolder:match("[\\/]$") then
            scenFolder = scenFolder .. "\\"
        end

        local targets = {}

        -- 1. SCENARIO FOLDER TARGETS (Available to Steam Workshop players who open companion.html):
        if scenFolder ~= "" then
            table.insert(targets, scenFolder .. "ot_state.js")
            table.insert(targets, scenFolder .. "Attachments\\ot_state.js")
            table.insert(targets, scenFolder .. "attachments\\ot_state.js")
        end

        -- 2. LOCAL DEV TARGETS (Only active when FALKL_DEV_MODE is true):
        if isDev then
            table.insert(targets, "Development\\Global\\Falklands Systems\\OT\\ot_state.js")
            table.insert(targets, "Global\\Falklands Systems\\OT\\ot_state.js")
            table.insert(targets, "OT\\ot_state.js")
            table.insert(targets, "ot_state.js")
        end

        for _, p in ipairs(targets) do
            local file = io.open(p, "w")
            if file then
                file:write(res)
                file:close()
            end
        end
    end
end

-- ==============================================================================
-- 4. IN-GAME MODAL UI LAUNCHER & SPECIAL ACTION
-- ==============================================================================

--- Registers the CMO Special Action for on-demand player access
function OT.RegisterSpecialAction()
    local ukSide = "UK"
    pcall(function()
        ScenEdit_AddSpecialAction({
            ActionName = "Objective Tracker (C2 SITREP)",
            Description = "Review operational directives, campaign objectives, and Ascension Island logistics status.",
            IsActive = true,
            IsRepeatable = true,
            Side = ukSide,
            ScriptText = [[
if OT and OT.OpenUI then
    OT.OpenUI()
else
    local isDev = (ScenEdit_GetKeyValue("FALKL_DEV_MODE") ~= "false" and ScenEdit_GetKeyValue("FALKL_DEV_MODE") ~= "FALSE")
    if isDev then
        local candidates = {
            "Development\\Global\\Falklands Systems\\OT\\core.lua",
            "Global\\Falklands Systems\\OT\\core.lua",
            "OT\\core.lua"
        }
        for _, path in ipairs(candidates) do
            if ScenEdit_RunScript(path) then break end
        end
    end
    if not (OT and OT.OpenUI) and ScenEdit_UseAttachment then
        pcall(ScenEdit_UseAttachment, "core.lua")
    end
    if OT and OT.OpenUI then OT.OpenUI() end
end
]]
        })
    end)
end

--- Opens the sleek modal C2 Objective Tracker HUD
function OT.OpenUI()
    OT.EvaluateAll()

    local isDev = (ScenEdit_GetKeyValue("FALKL_DEV_MODE") ~= "false" and ScenEdit_GetKeyValue("FALKL_DEV_MODE") ~= "FALSE")

    local htmlContent = nil
    -- LOCAL DEVELOPMENT PATHS: ONLY loaded when FALKL_DEV_MODE is true!
    -- When FALKL_DEV_MODE is false (Workshop test mode), disk file reading is completely bypassed to force test the embedded template.
    if isDev then
        local candidates = {
            "Development\\Global\\Falklands Systems\\OT\\ot_ui.html",
            "Global\\Falklands Systems\\OT\\ot_ui.html",
            "OT\\ot_ui.html",
            "ot_ui.html"
        }
        for _, p in ipairs(candidates) do
            local file = io.open(p, "r")
            if file then
                htmlContent = file:read("*all")
                file:close()
                break
            end
        end
    end

    -- If FALKL_DEV_MODE is false OR no disk file, use embedded template
    if not htmlContent or htmlContent == "" then
        htmlContent = OT.HTML_TEMPLATE
    end

    -- Build tasks JSON payload for injection into HTML
    local parts = {}
    for _, taskId in ipairs(OT.TaskOrder) do
        local t = OT.Tasks[taskId]
        if t then
            local item = string.format(
                '{"id":"%s","phase":%d,"category":"%s","code":"%s","title":"%s","location":"%s","coords":"%s","desc":"%s","status":"%s","progress":%d,"maxProgress":%d,"progressUnit":"%s"}',
                t.id, t.phase, t.category, t.code,
                string.gsub(t.title, '"', '\\"'),
                string.gsub(t.location, '"', '\\"'),
                t.coords,
                string.gsub(t.desc, '"', '\\"'),
                t.status, t.progress, t.maxProgress, t.progressUnit
            )
            table.insert(parts, item)
        end
    end
    local tasksJson = "[" .. table.concat(parts, ",") .. "]"
    local progressPct = tonumber(ScenEdit_GetKeyValue("OT_CAMPAIGN_PROGRESS_PCT")) or 0

    local injectedScript = string.format(
        "<script>window.__OT_INITIAL_DATA__ = { campaignProgress: %d, tasks: %s };</script>",
        progressPct, tasksJson
    )

    local finalHtml = string.gsub(htmlContent, "<!-- INJECT_DATA -->", injectedScript)

    UI_CallAdvancedHTMLDialog(
        "ROYAL NAVY C2 TACTICAL DIRECTIVE & OBJECTIVE TRACKER",
        finalHtml,
        { "Acknowledge & Return to Operations" }
    )
end

-- ==============================================================================
-- 5. FALLBACK EMBEDDED HTML TEMPLATE
-- ==============================================================================
OT.HTML_TEMPLATE = [==[
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<style>
    * { box-sizing: border-box; margin: 0; padding: 0; font-family: 'Segoe UI', -apple-system, BlinkMacSystemFont, Roboto, sans-serif; }
    body { background-color: #0b0e14; color: #d1d7e0; padding: 20px; font-size: 13px; line-height: 1.5; }
    
    .header { display: flex; justify-content: space-between; align-items: flex-end; border-bottom: 2px solid #1f293d; padding-bottom: 15px; margin-bottom: 20px; }
    .title-box h1 { font-size: 18px; letter-spacing: 2px; text-transform: uppercase; color: #00e5ff; font-weight: 700; }
    .title-box .subtitle { font-size: 11px; letter-spacing: 1px; color: #8b9bb4; text-transform: uppercase; margin-top: 3px; }
    
    .stats-box { display: flex; gap: 20px; text-align: right; }
    .stat-item .val { font-size: 20px; font-weight: 700; color: #00e676; font-family: monospace; }
    .stat-item .lbl { font-size: 10px; text-transform: uppercase; color: #8b9bb4; letter-spacing: 1px; }

    .companion-banner { background: rgba(0, 229, 255, 0.08); border: 1px solid rgba(0, 229, 255, 0.3); border-radius: 4px; padding: 8px 12px; margin-bottom: 15px; display: flex; align-items: center; justify-content: space-between; font-size: 11px; color: #80deea; }
    .companion-banner b { color: #00e5ff; }

    .nav-tabs { display: flex; gap: 8px; margin-bottom: 15px; border-bottom: 1px solid #1f293d; padding-bottom: 8px; }
    .nav-tab { background: #131b2a; border: 1px solid #23314d; color: #8b9bb4; padding: 5px 12px; font-size: 11px; font-weight: 600; text-transform: uppercase; letter-spacing: 1px; cursor: pointer; border-radius: 3px; transition: all 0.2s ease; }
    .nav-tab:hover { background: #1a253a; color: #fff; }
    .nav-tab.active { background: #00e5ff; color: #0b0e14; border-color: #00e5ff; }

    .task-list { display: flex; flex-direction: column; gap: 10px; max-height: 520px; overflow-y: auto; padding-right: 5px; }
    .task-card { background: #121824; border: 1px solid #1f293d; border-left: 4px solid #8b9bb4; border-radius: 3px; padding: 12px 14px; transition: border-color 0.2s ease; }
    .task-card:hover { border-color: #3b4d6e; }
    .task-card.ACTIVE { border-left-color: #00e5ff; }
    .task-card.COMPLETED { border-left-color: #00e676; opacity: 0.85; }
    .task-card.PENDING { border-left-color: #435470; opacity: 0.6; }

    .task-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 6px; }
    .task-code { font-family: monospace; font-size: 11px; font-weight: 700; color: #00e5ff; letter-spacing: 1px; }
    .task-badge { font-size: 9px; font-weight: 700; text-transform: uppercase; padding: 2px 6px; border-radius: 2px; letter-spacing: 1px; }
    .badge-ACTIVE { background: rgba(0, 229, 255, 0.15); color: #00e5ff; border: 1px solid rgba(0, 229, 255, 0.4); }
    .badge-COMPLETED { background: rgba(0, 230, 118, 0.15); color: #00e676; border: 1px solid rgba(0, 230, 118, 0.4); }
    .badge-PENDING { background: rgba(139, 155, 180, 0.15); color: #8b9bb4; border: 1px solid rgba(139, 155, 180, 0.3); }

    .task-title { font-size: 14px; font-weight: 600; color: #fff; margin-bottom: 4px; }
    .task-desc { font-size: 11px; color: #a4b3c9; margin-bottom: 8px; }
    
    .task-meta { display: flex; justify-content: space-between; font-size: 10px; color: #6b7d99; font-family: monospace; }
    
    .progress-bar-container { background: #0b0e14; height: 6px; border-radius: 3px; overflow: hidden; margin-top: 8px; border: 1px solid #1f293d; }
    .progress-bar { background: #00e5ff; height: 100%; transition: width 0.3s ease; }
    .task-card.COMPLETED .progress-bar { background: #00e676; }
</style>
</head>
<body>
<!-- INJECT_DATA -->
<div class="header">
    <div class="title-box">
        <h1>Task Force 317 Operational Directives</h1>
        <div class="subtitle">UK Permanent Joint Headquarters (PJHQ) Northwood // Strategic C2</div>
    </div>
    <div class="stats-box">
        <div class="stat-item">
            <div class="val" id="campaign-progress">0%</div>
            <div class="lbl">Theater Progress</div>
        </div>
    </div>
</div>

<div class="companion-banner">
    <div><b>DUAL-MONITOR COMPANION MODE:</b> Open <code>OT/companion.html</code> in Chrome/Edge on your secondary display for a live auto-refreshing HUD.</div>
    <div style="font-family: monospace; font-size: 10px;">STANDBY</div>
</div>

<div class="nav-tabs" id="category-tabs">
    <div class="nav-tab active" data-cat="ALL">All Objectives</div>
    <div class="nav-tab" data-cat="STRATEGIC">Strategic</div>
    <div class="nav-tab" data-cat="LOGISTICS">Ascension Logistics</div>
    <div class="nav-tab" data-cat="TACTICAL">Tactical Strike</div>
    <div class="nav-tab" data-cat="ASW / RECON">ASW & Recon</div>
</div>

<div class="task-list" id="task-list"></div>

<script>
    const data = window.__OT_INITIAL_DATA__ || { campaignProgress: 0, tasks: [] };
    document.getElementById('campaign-progress').innerText = data.campaignProgress + '%';

    let currentCategory = 'ALL';

    function renderTasks() {
        const container = document.getElementById('task-list');
        container.innerHTML = '';

        const filtered = data.tasks.filter(t => currentCategory === 'ALL' || t.category === currentCategory);

        filtered.forEach(t => {
            const card = document.createElement('div');
            card.className = `task-card ${t.status}`;

            const pct = Math.min(100, Math.floor((t.progress / t.maxProgress) * 100));

            card.innerHTML = `
                <div class="task-header">
                    <div class="task-code">${t.code} // PHASE ${t.phase} [${t.category}]</div>
                    <div class="task-badge badge-${t.status}">${t.status}</div>
                </div>
                <div class="task-title">${t.title}</div>
                <div class="task-desc">${t.desc}</div>
                <div class="task-meta">
                    <div>LOC: ${t.location} (${t.coords})</div>
                    <div>PROGRESS: ${t.progress} / ${t.maxProgress} ${t.progressUnit} (${pct}%)</div>
                </div>
                <div class="progress-bar-container">
                    <div class="progress-bar" style="width: ${pct}%;"></div>
                </div>
            `;
            container.appendChild(card);
        });
    }

    document.querySelectorAll('.nav-tab').forEach(tab => {
        tab.addEventListener('click', (e) => {
            document.querySelectorAll('.nav-tab').forEach(t => t.classList.remove('active'));
            tab.classList.add('active');
            currentCategory = tab.getAttribute('data-cat');
            renderTasks();
        });
    });

    renderTasks();
</script>
</body>
</html>
]==]

return OT
