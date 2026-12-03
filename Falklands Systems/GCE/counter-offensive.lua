-- ==============================================================================
-- FALKLANDS 2027: ABSTRACTED GROUND CONTROL ENGINE (GCE)
-- SCRIPT 5: ARG AI COUNTER-OFFENSIVE DIRECTOR (PHYSICAL SPAWNS) v6
-- ==============================================================================
-- USAGE AND BORROWING:
-- If you utilize this engine or its core functions in your own public scenario,
-- I would highly appreciate a small credit to the original author and scenario
-- in your scenario description. Thank you and enjoy the game!
-- ==============================================================================
-- README & OPERATIONAL ARCHITECTURE
--
-- PURPOSE:
-- Bridges the abstract numerical land battle with physical tactical warfare in CMO.
-- When British ground forces make aggressive progress in a sector, this director
-- orchestrates coordinated Argentine counter-attacks by drawing physical assets from
-- dynamic sector reserve pools (unlocked by the CTFS escalation delay matrix),
-- launching tactical air-to-ground strike sorties, emplacing littoral anti-ship ambushes,
-- and shifting abstract combat power to stall or reverse the British advance.
--
-- HOW IT WORKS:
-- 1. Probabilistic Activation (Cadence):
--    - Evaluates on a 25% probabilistic roll per execution cycle to maintain tactical
--      unpredictability and prevent overwhelming the player with simultaneous attacks.
--
-- 2. Target Assessment & Sector Threat Prioritization:
--    - Scans all 11 strategic ground zones across East and West Falklands.
--    - Queries 'ZCTRL_<ZONE>_CTRL_PCT' from the Key-Value store to identify sectors
--      where British forces have established >= 50% operational control.
--    - Randomly picks one threatened/contested sector as the primary assault axis.
--
-- 3. Dynamic Sector Reserve Pool Inspection (CTFS Boons):
--    - Checks global Key-Values populated when the player delayed task force sailing:
--      * GCE_RES_<ZONE>_SPIKE   : Spike ER ATGM teams (45 pts boon).
--      * GCE_RES_<ZONE>_MANPADS : RBS 70 NG laser-guided VSHORAD sections (55 pts boon).
--      * GCE_RES_<ZONE>_AAA     : 40mm Bofors radar-directed SPAAGs (55 pts boon).
--      * GCE_RES_<ZONE>_ARTY    : 155mm M109A5 self-propelled howitzers (90 pts boon).
--    - If reserves exist in the target zone, the director physically spawns them in
--      concealed defilade positions offset around the zone's geographic centroid and
--      decrements the remaining sector pool.
--
-- 4. Baseline Ambush Fallbacks & Littoral Missile Interdiction:
--    - If no dynamic reserve MANPADS remain, spawns a baseline local garrison MANPADS
--      section to ensure the sector maintains organic short-range air defense.
--    - Coastal Zones: If the contested sector is coastal, deploys a concealed coastal
--      SSM battery (MM.40 Blk II Exocet, DBID #1677) to interdict British naval support
--      and amphibious landing ships offshore.
--
-- 5. Quick Reaction Alert (QRA) Close Air Support (CAS):
--    - Dynamically generates an Argentine Air Force strike patrol mission:
--      'QRA Strike - <ZONE>' bounded by the target zone polygon.
--    - Spawns an inbound flight of A-4AR Fightinghawks (DBID #73) armed with Mk82 LDGP
--      500lb bombs, approaching from the west at 5,000 ft altitude to bomb British ground
--      positions and landing zones.
--
-- 6. Abstract Combat Power (GCE) Integration:
--    - Injects base Argentine Combat Power (+150 ARG PWR) plus cumulative bonuses for
--      every spawned asset (+30 Spike, +25 MANPADS, +25 AAA, +60 Artillery).
--    - Penalizes UK control by -10% ('ZCTRL_<ZONE>_CTRL_PCT') and revokes secured status
--      ('ZCTRL_<ZONE>_SECURED = FALSE'), forcing British commanders to fight to reclaim it.
--
-- 7. Intelligence Feed & Flash Warning:
--    - Emits a high-priority Special Message ('FLASH OVERRIDE') to Side 'UK' detailing
--      the contested sector and listing newly sighted enemy assets (SIGINT/recon).
--    - Emits verbose telemetry to the Lua console when 'FALKL_DEV_MODE' is active.
--
-- CMO EVENT ENGINE INTEGRATION:
-- - Trigger: 'Regular Time' set to evaluate every 6 or 12 hours.
-- - Action : Lua Script Action (executes GCE_ARG_CounterAttack()).
-- ==============================================================================

local GCE_Zones        = {
    "ZONE_SAN_CARLOS", "ZONE_BLUFF_COVE", "ZONE_GOOSE_GREEN", "ZONE_MT_KENT",
    "ZONE_FALKLAND_SOUND", "ZONE_PORT_HOWARD", "ZONE_FOX_BAY",
    "ZONE_TEAL_INLET", "ZONE_PEBBLE_ISLAND", "ZONE_STANLEY", "ZONE_PLEASANT"
}

-- Coastal zones that are eligible to spawn SSM (Exocet) batteries
local Coastal_Zones    = {
    ["ZONE_SAN_CARLOS"]     = true,
    ["ZONE_BLUFF_COVE"]     = true,
    ["ZONE_FALKLAND_SOUND"] = true,
    ["ZONE_PORT_HOWARD"]    = true,
    ["ZONE_FOX_BAY"]        = true,
    ["ZONE_TEAL_INLET"]     = true,
    ["ZONE_PEBBLE_ISLAND"]  = true,
    ["ZONE_STANLEY"]        = true
}

-- ==============================================================================
-- DATABASE IDs (DB3000 v519 Verified)
-- ==============================================================================
local DBID_ARG_MANPADS = 3913 -- SAM Plt (RBS 70 NG MANPADS x 3)
local DBID_ARG_SSM     = 1677 -- SSM Bty (MM.40 Blk II Exocet)
local DBID_ARG_SPIKE   = 3507 -- ATGM Plt (Rafael Spike ER x 2)
local DBID_ARG_AAA     = 3613 -- AAA Section (40mm Bofors SPAAG x 2)
local DBID_ARG_ARTY    = 408  -- Arty Bty (155mm/39 M109A5 SP Howitzer)
local DBID_ARG_STRIKE  = 73   -- A-4AR Fightinghawk
local DBID_ARG_LOADOUT = 117  -- Mk82 LDGP, Long-Range (4x 500lb Bombs)

local function IsDevMode()
    local val = ScenEdit_GetKeyValue("FALKL_DEV_MODE")
    if val == "false" or val == "0" or val == "FALSE" then
        return false
    end
    return true
end

function GCE_ARG_CounterAttack()
    math.randomseed(ScenEdit_CurrentTime())
    local devMode = IsDevMode()

    local roll = math.random(1, 100)
    -- 25% chance to launch a counter-attack every time this script runs
    if roll > 25 then
        if devMode then
            print(string.format("[GCE Counter-Attack DEBUG] Evaluated: Roll was %d/100 (Threshold <= 25). No assault launched this cycle.", roll))
        end
        return
    end

    local eligibleTargets = {}

    -- Find zones where the UK is pushing hard (>50% control)
    for _, zone in ipairs(GCE_Zones) do
        local ukCtrl = tonumber(ScenEdit_GetKeyValue("ZCTRL_" .. zone .. "_CTRL_PCT")) or 0
        if ukCtrl >= 50 then
            table.insert(eligibleTargets, zone)
        end
    end

    if #eligibleTargets > 0 then
        local targetZone = eligibleTargets[math.random(1, #eligibleTargets)]

        -- 1. ABSTRACT INJECTION (The Math)
        local currentArgPwr = tonumber(ScenEdit_GetKeyValue("ZCTRL_" .. targetZone .. "_ARG_PWR")) or 0
        local injectedPwr = 150

        -- 2. DYNAMIC RESERVE POOL INSPECTION (The Physical Assets)
        local spikeRes   = tonumber(ScenEdit_GetKeyValue("GCE_RES_" .. targetZone .. "_SPIKE")) or 0
        local manpadsRes = tonumber(ScenEdit_GetKeyValue("GCE_RES_" .. targetZone .. "_MANPADS")) or 0
        local aaaRes     = tonumber(ScenEdit_GetKeyValue("GCE_RES_" .. targetZone .. "_AAA")) or 0
        local artyRes    = tonumber(ScenEdit_GetKeyValue("GCE_RES_" .. targetZone .. "_ARTY")) or 0

        local spawnedThreats = {}

        local ukSide = VP_GetSide({ side = "UK" })
        if ukSide == nil then return end
        local allUK_RPs = ukSide.rps or {}
        local zonePolygon = {}
        local latSum, lonSum, rpCount = 0, 0, 0

        -- Gather RPs and calculate the geographic center of the zone
        if allUK_RPs ~= nil then
            for _, rp in ipairs(allUK_RPs) do
                if string.find(rp.name, targetZone) and not string.find(rp.name, "%[CTRL") then
                    table.insert(zonePolygon, rp.name)
                    latSum = latSum + rp.latitude
                    lonSum = lonSum + rp.longitude
                    rpCount = rpCount + 1
                end
            end
        end

        if rpCount >= 3 then
            local centerLat = latSum / rpCount
            local centerLon = lonSum / rpCount

            -- A. Spike ER ATGM Deployment from Reserves (CTFS 45 pts boon)
            if spikeRes > 0 and DBID_ARG_SPIKE > 0 then
                ScenEdit_AddUnit({
                    side = "Argentina",
                    type = "Facility",
                    name = "Ambush ATGM (Spike ER) - " .. targetZone,
                    dbid = DBID_ARG_SPIKE,
                    latitude = centerLat + 0.015,
                    longitude = centerLon - 0.015
                })
                ScenEdit_SetKeyValue("GCE_RES_" .. targetZone .. "_SPIKE", tostring(spikeRes - 1))
                injectedPwr = injectedPwr + 30
                table.insert(spawnedThreats, "Concealed Rafael Spike ER ATGM ambush team")
            end

            -- B. RBS 70 NG MANPADS Deployment (CTFS 55 pts reserve or baseline fallback)
            if manpadsRes > 0 and DBID_ARG_MANPADS > 0 then
                ScenEdit_AddUnit({
                    side = "Argentina",
                    type = "Facility",
                    name = "Ambush MANPADS (RBS 70 NG) - " .. targetZone,
                    dbid = DBID_ARG_MANPADS,
                    latitude = centerLat,
                    longitude = centerLon
                })
                ScenEdit_SetKeyValue("GCE_RES_" .. targetZone .. "_MANPADS", tostring(manpadsRes - 1))
                injectedPwr = injectedPwr + 25
                table.insert(spawnedThreats, "RBS 70 NG laser-guided VSHORAD section")
            elseif DBID_ARG_MANPADS > 0 then
                -- Baseline local militia MANPADS fallback
                ScenEdit_AddUnit({
                    side = "Argentina",
                    type = "Facility",
                    name = "Ambush MANPADS - " .. targetZone,
                    dbid = DBID_ARG_MANPADS,
                    latitude = centerLat,
                    longitude = centerLon
                })
                table.insert(spawnedThreats, "Local garrison MANPADS section")
            end

            -- C. 40mm Bofors SPAAG / AAA Deployment (CTFS 55 pts reserve)
            if aaaRes > 0 and DBID_ARG_AAA > 0 then
                ScenEdit_AddUnit({
                    side = "Argentina",
                    type = "Facility",
                    name = "Ambush AAA (40mm Bofors) - " .. targetZone,
                    dbid = DBID_ARG_AAA,
                    latitude = centerLat - 0.015,
                    longitude = centerLon + 0.015
                })
                ScenEdit_SetKeyValue("GCE_RES_" .. targetZone .. "_AAA", tostring(aaaRes - 1))
                injectedPwr = injectedPwr + 25
                table.insert(spawnedThreats, "40mm Bofors radar-directed SPAAG")
            end

            -- D. 155mm M109A5 Self-Propelled Howitzer Deployment (CTFS 90 pts reserve)
            if artyRes > 0 and DBID_ARG_ARTY > 0 then
                ScenEdit_AddUnit({
                    side = "Argentina",
                    type = "Facility",
                    name = "Battery 155mm M109A5 - " .. targetZone,
                    dbid = DBID_ARG_ARTY,
                    latitude = centerLat - 0.025,
                    longitude = centerLon - 0.025
                })
                ScenEdit_SetKeyValue("GCE_RES_" .. targetZone .. "_ARTY", tostring(artyRes - 1))
                injectedPwr = injectedPwr + 60
                table.insert(spawnedThreats, "155mm M109A5 self-propelled artillery battery")
            end

            -- E. Spawn Coastal SSM if the zone is coastal
            if Coastal_Zones[targetZone] and DBID_ARG_SSM > 0 then
                ScenEdit_AddUnit({
                    side = "Argentina",
                    type = "Facility",
                    name = "Ambush SSM - " .. targetZone,
                    dbid = DBID_ARG_SSM,
                    latitude = centerLat + 0.02,
                    longitude = centerLon + 0.02
                })
                table.insert(spawnedThreats, "Coastal Exocet SSM launcher")
            end

            -- F. THE AIR RAID (A-4AR Fast-Movers)
            if DBID_ARG_STRIKE > 0 then
                local missionName = "QRA Strike - " .. targetZone

                if ScenEdit_GetMission("Argentina", missionName) == nil then
                    ScenEdit_AddMission("Argentina", missionName, "patrol", { type = "land", PatrolZone = zonePolygon })
                end

                local flightName = "Raid Flight " .. math.random(100, 999)
                local strikeAircraft = ScenEdit_AddUnit({
                    side = "Argentina",
                    type = "Aircraft",
                    name = flightName,
                    dbid = DBID_ARG_STRIKE,
                    loadoutid = DBID_ARG_LOADOUT,
                    latitude = centerLat,
                    longitude = centerLon - 2.5,
                    altitude = 5000
                })

                if strikeAircraft ~= nil then
                    ScenEdit_AssignUnitToMission(strikeAircraft.guid, missionName)
                    table.insert(spawnedThreats, "Inbound A-4AR Fightinghawk strike flight (500lb bombs)")
                end
            end
        end

        -- Apply Abstract Power Shift
        ScenEdit_SetKeyValue("ZCTRL_" .. targetZone .. "_ARG_PWR", currentArgPwr + injectedPwr)

        local currentUkCtrl = tonumber(ScenEdit_GetKeyValue("ZCTRL_" .. targetZone .. "_CTRL_PCT")) or 0
        local newUkCtrl = currentUkCtrl - 10
        if newUkCtrl < 0 then newUkCtrl = 0 end
        ScenEdit_SetKeyValue("ZCTRL_" .. targetZone .. "_CTRL_PCT", math.floor(newUkCtrl))

        if (ScenEdit_GetKeyValue("ZCTRL_" .. targetZone .. "_SECURED") or "FALSE") == "TRUE" then
            ScenEdit_SetKeyValue("ZCTRL_" .. targetZone .. "_SECURED", "FALSE")
        end

        if devMode then
            print(string.format("[GCE Counter-Attack DEBUG] >>> LAUNCHING COUNTER-OFFENSIVE AT %s! Injected +%d ARG PWR (New Total: %d). UK Control shifted from %d%% to %d%%.",
                targetZone, injectedPwr, currentArgPwr + injectedPwr, currentUkCtrl, math.floor(newUkCtrl)))
        end

        -- 4. PLAYER NOTIFICATION
        local threatsListHtml = ""
        if #spawnedThreats > 0 then
            threatsListHtml = "<br><br><b>IDENTIFIED ENEMY REINFORCEMENTS:</b><ul>"
            for _, th in ipairs(spawnedThreats) do
                threatsListHtml = threatsListHtml .. "<li>" .. th .. "</li>"
            end
            threatsListHtml = threatsListHtml .. "</ul>"
        end

        local msg = string.format(
            "<b>FLASH OVERRIDE - HIGH PRIORITY</b><br><br>Warning! Satellite imagery and SIGINT confirm a major Argentine counter-offensive is underway at <b>%s</b>.<br><br>Enemy combat power in the sector has surged, and tactical reserves have been committed from theater stockpiles.%s<br>Immediate Close Air Support (CAS) or troop reinforcements are required to prevent a collapse of the line.",
            targetZone, threatsListHtml
        )
        ScenEdit_SpecialMessage("UK", msg)
    end
end

-- Execute script
GCE_ARG_CounterAttack()

