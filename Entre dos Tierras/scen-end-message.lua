-- ==============================================================================
-- ENTRE DOS TIERRAS (2028) -- SCENARIO END DEBRIEF MESSAGE DISPATCHER
-- END-OF-SCENARIO ACTION SCRIPT v4
-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================
-- Target Environment : Command: Modern Operations (CMO) Build v1.06+ / DB3K v519+
-- Purpose:
--   Single self-contained Lua Action for CMO's built-in "Scenario has ended"
--   trigger. Evaluates the player side's final score tally and displays the
--   formatted Success (>= 67 pts) or Failure (<= 66 pts) HTML debrief.
--
-- Editor Wiring:
--   * Event Name : EVT_Scenario_End_Debrief
--   * Active     : Yes
--   * Repeatable : No (unchecked)
--   * Trigger    : Scenario has ended
--   * Action     : Lua Script -> paste this entire file inline
-- ==============================================================================

local VERSION           = "v4"
local PLAYER_SIDE       = "Spain"
local SUCCESS_THRESHOLD = 67 -- >= 67 = Success, <= 66 = Failure

local SUCCESS_HTML = [=[
<DIV
    style="FONT-SIZE: 16px; MAX-WIDTH: 800px; BORDER-TOP: #7f8c8d 1px solid; FONT-FAMILY: 'Segoe UI', Arial, sans-serif; BORDER-RIGHT: #7f8c8d 1px solid; BACKGROUND: #2f3640; BORDER-BOTTOM: #7f8c8d 1px solid; COLOR: #dcdde1; PADDING-BOTTOM: 25px; PADDING-TOP: 25px; PADDING-LEFT: 25px; BORDER-LEFT: #27ae60 6px solid; LINE-HEIGHT: 1.6; PADDING-RIGHT: 25px">
    <DIV style="MARGIN-BOTTOM: 25px; BORDER-BOTTOM: #27ae60 2px solid; PADDING-BOTTOM: 15px">
        <H1 style="FONT-SIZE: 24px; TEXT-TRANSFORM: uppercase; COLOR: #27ae60; MARGIN: 0px; LETTER-SPACING: 1px">FLASH:
            OPERACI&Oacute;N ALBOR&Aacute;N &mdash; MISSION SUCCESS</H1>
        <P style="FONT-SIZE: 18px; COLOR: #a4b0be; FONT-STYLE: italic; MARGIN: 5px 0px 0px">SUBJECT: ALBORAN MEZ BROKEN //
            ALGIERS SUES FOR MARITIME CEASEFIRE &amp; PEACE TALKS</P>
    </DIV>
    <DIV
        style="MARGIN-BOTTOM: 25px; BACKGROUND: #1e3799; COLOR: #f5f6fa; PADDING-BOTTOM: 20px; PADDING-TOP: 20px; PADDING-LEFT: 20px; BORDER-LEFT: #0c2461 6px solid; PADDING-RIGHT: 20px; border-radius: 4px">
        <H3 style="FONT-SIZE: 20px; TEXT-TRANSFORM: uppercase; MARGIN: 0px 0px 10px">1. BATTLE DAMAGE ASSESSMENT (BDA)
            &amp; OPERATIONAL OUTCOME</H3>
        <P style="FONT-SIZE: 17px; MARGIN: 0px">Following the unprovoked subsea UUV attack on <I>SPS Navarra (F-85)</I> and
            Algeria's attempt to seal the western Mediterranean behind an unlawful Maritime Exclusion Zone, your
            combined naval and air campaign has decisively broken Algiers' coastal A2/AD barrier. Through disciplined
            SEAD/DEAD strikes, ASW hunting in the littoral, and coordinated sea-control operations, Spanish forces
            rolled back the long-range SAM umbrella threatening <B>Ceuta and Melilla</B>, eliminated mobile coastal SSM
            batteries, forced surviving Algerian surface and submarine units back toward Mers El K&eacute;bir and
            Algiers, and reopened secure maritime corridors through the Strait of Gibraltar. <B>Faced with collapsing
            sea denial and mounting losses, Algiers has formally sued for an immediate maritime ceasefire and peace
            negotiations with Madrid.</B></P>
    </DIV>
    <H2
        style="FONT-SIZE: 20px; BORDER-BOTTOM: #57606f 1px solid; TEXT-TRANSFORM: uppercase; COLOR: #f39c12; PADDING-BOTTOM: 8px">
        2. STRATEGIC SITUATION &amp; REGIONAL AFTERMATH</H2>
    <UL style="FONT-SIZE: 17px; MARGIN-TOP: 0px; PADDING-LEFT: 25px">
        <LI style="MARGIN-BOTTOM: 10px"><B>Alboran &amp; Exclave Security:</B> Maritime resupply convoys and
            reinforcements are once again moving into <B>Ceuta, Melilla, and the Chafarinas Islands</B> under Spanish
            air and sea control. Mainland Spain, the Balearic Islands, and the Canary Islands remained fully defended
            against retaliatory probes throughout the engagement.</LI>
        <LI style="MARGIN-BOTTOM: 10px"><B>Attrition &amp; Force Readiness:</B> Achieving victory alone without NATO
            Article 5 intervention demanded severe sacrifice. Air wings and La Flota combatants expended heavy shares of
            Spain's finite European standoff missiles, HARM anti-radiation stocks, and long-range BVR interceptors, while
            FLOSUB and maritime patrol crews waged an exhausting submerged battle against Russian-supplied Kilos and
            modern air defenses.</LI>
        <LI style="MARGIN-BOTTOM: 10px"><B>Maghreb War &amp; Diplomatic Fallout:</B> With its coastal defense grid
            shattered and sea denial broken, <B>Algiers has formally sued for an immediate maritime ceasefire and peace
            negotiations with Madrid</B> &mdash; proposing to lift the unlawful MEZ and concede unimpeded Spanish naval
            and commercial access to Ceuta, Melilla, and the Strait &mdash; even as its frontier war with Morocco settles
            into grinding attrition. Spanish co-belligerent operations forced Algeria to divert critical fighters, air
            defenses, and ISR away from the western front, buying Rabat vital breathing room and blunting Moscow's bid to
            pin European naval power in the south.</LI>
    </UL>
    <H2
        style="FONT-SIZE: 20px; BORDER-BOTTOM: #57606f 1px solid; TEXT-TRANSFORM: uppercase; COLOR: #f39c12; PADDING-BOTTOM: 8px">
        3. COMMANDER'S COMMENDATION</H2>
    <P
        style="FONT-SIZE: 17px; BACKGROUND: #353b48; PADDING-BOTTOM: 15px; PADDING-TOP: 15px; PADDING-LEFT: 15px; BORDER-LEFT: #27ae60 4px solid; PADDING-RIGHT: 15px; border-radius: 4px">
        &quot;To the sailors, submariners, marines, and aircrews of La Flota and the Ej&eacute;rcito del Aire:
        <B>Bravo Zulu.</B> Standing without allied shield outside Article 5, you answered the blood spilled aboard
        <I>SPS Navarra</I>, dismantled a dense Russian-equipped A2/AD network, and proved that no exclusion zone can bar
        Spain from its sovereign cities. Stand down offensive strikes, rotate crews for replenishment, and maintain
        vigilant watch over the Strait.&quot;</P>
    <DIV style="FONT-SIZE: 16px; MARGIN-TOP: 30px; FONT-WEIGHT: bold; COLOR: #f39c12; TEXT-ALIGN: right">MOPS / EMAD
        MADRID<BR>SECRET // REL ESP // SCENARIO SUCCESS</DIV>
</DIV>
]=]

local FAILURE_HTML = [=[
<DIV
    style="FONT-SIZE: 16px; MAX-WIDTH: 800px; BORDER-TOP: #2c3e50 1px solid; FONT-FAMILY: 'Segoe UI', Arial, sans-serif; BORDER-RIGHT: #2c3e50 1px solid; BACKGROUND: #1e272e; BORDER-BOTTOM: #2c3e50 1px solid; COLOR: #dcdde1; PADDING-BOTTOM: 25px; PADDING-TOP: 25px; PADDING-LEFT: 25px; BORDER-LEFT: #7f8c8d 8px solid; LINE-HEIGHT: 1.6; PADDING-RIGHT: 25px">
    <DIV style="MARGIN-BOTTOM: 25px; BORDER-BOTTOM: #7f8c8d 2px solid; PADDING-BOTTOM: 15px; TEXT-ALIGN: center">
        <H1
            style="FONT-SIZE: 24px; TEXT-TRANSFORM: uppercase; FONT-WEIGHT: bold; COLOR: #7f8c8d; MARGIN: 0px; LETTER-SPACING: 1px">
            SITREP: OPERATIONAL FAILURE REPORT</H1>
        <P style="FONT-SIZE: 18px; COLOR: #a4b0be; FONT-STYLE: italic; MARGIN: 5px 0px 0px">PRIORITY: FLASH //
            POST-ACTION ASSESSMENT</P>
    </DIV>
    <P style="FONT-SIZE: 14px"><B>FROM:</B> MOPS / EMAD MADRID &mdash; STRATEGIC PLANNING CELL</P>
    <P style="FONT-SIZE: 14px"><B>TO:</B> COMMANDER // OPERACI&Oacute;N ALBOR&Aacute;N</P>
    <P style="FONT-SIZE: 14px"><B>SUBJECT:</B> FAILURE TO BREAK THE ALBORAN MEZ // OPERATIONAL STAND-DOWN</P>
    <HR
        style="BORDER-TOP: #57606f 1px solid; BORDER-RIGHT: 0px; BORDER-BOTTOM: 0px; BORDER-LEFT: 0px; MARGIN: 20px 0px">

    <H2 style="FONT-SIZE: 18px; TEXT-TRANSFORM: uppercase; COLOR: #7f8c8d">1. OPERATIONAL SUMMARY</H2>
    <P style="FONT-SIZE: 17px">The core objectives of <B>Operaci&oacute;n Albor&aacute;n</B> have failed. Despite
        committing La Flota's principal strike groups and tactical wings from the Ej&eacute;rcito del Aire, Spanish
        forces were unable to break Algeria's Maritime Exclusion Zone or establish secure sea and air corridors into
        Ceuta and Melilla. Severe losses in major surface combatants, tactical aircraft, and finite European
        precision-guided munitions have exhausted the theater's capacity for sustained offensive operations.</P>
    <H2 style="FONT-SIZE: 18px; TEXT-TRANSFORM: uppercase; COLOR: #7f8c8d">2. TACTICAL DEGRADATION</H2>
    <UL style="FONT-SIZE: 17px; PADDING-LEFT: 25px">
        <LI style="MARGIN-BOTTOM: 10px">Algeria's layered <B>A2/AD network</B> &mdash; anchored by intact long-range
            S-400, S-300PMU-2, and HQ-9B batteries alongside mobile coastal SSM launchers and Russian-supplied fighters
            &mdash; continues to dominate the western littoral, keeping the Alboran Sea closed to Spanish supply
            convoys.</LI>
        <LI style="MARGIN-BOTTOM: 10px">Surviving La Flota surface task groups have been forced to pull back toward
            Rota and Cartagena under persistent anti-ship missile and Kilo submarine threats, while depleted
            Ej&eacute;rcito del Aire squadrons can maintain only limited defensive CAP over mainland Iberia, the
            Balearic Islands, and the Canary Islands.</LI>
        <LI style="MARGIN-BOTTOM: 10px">Cut off from regular maritime reinforcement and resupply, Spanish garrisons in
            <B>Melilla and the Chafarinas Islands</B> face critical ammunition, fuel, and air-defense shortages under
            ongoing Algerian missile and drone pressure.</LI>
    </UL>
    <H2 style="FONT-SIZE: 18px; TEXT-TRANSFORM: uppercase; COLOR: #7f8c8d">3. STRATEGIC OUTLOOK &amp; DIPLOMATIC FALLOUT
    </H2>
    <P style="FONT-SIZE: 17px">With maritime access severed and Spain's strike power blunted, the Council of Ministers in
        Madrid faces an acute political and security crisis. Under mounting domestic pressure and absent NATO Article 5
        backing for Ceuta and Melilla, the government is preparing to seek an internationally brokered freeze that
        effectively concedes Algerian sea denial across the Alboran corridor in exchange for restricted humanitarian
        resupply access.</P>
    <P style="FONT-SIZE: 17px">Across the Maghreb, Algiers is now free to redirect airpower, ballistic missiles, and ISR
        back onto the Moroccan front, accelerating projections of a Moroccan military collapse within weeks while
        European and NATO capitals confront the reality of a Russian-backed regional power dictating maritime terms across
        North Africa and the Alboran Sea.</P>
    <DIV
        style="BORDER-TOP: #7f8c8d 1px solid; BORDER-RIGHT: #7f8c8d 1px solid; BACKGROUND: #2c3e50; MARGIN-TOP: 30px; BORDER-BOTTOM: #7f8c8d 1px solid; FONT-WEIGHT: bold; COLOR: #ffffff; PADDING-BOTTOM: 15px; TEXT-ALIGN: center; PADDING-TOP: 15px; PADDING-LEFT: 15px; BORDER-LEFT: #7f8c8d 1px solid; PADDING-RIGHT: 15px; border-radius: 4px">
        CEASE OFFENSIVE OPERATIONS IN THE ALBORAN MEZ. WITHDRAW SURVIVING NAVAL GROUPS TO ROTA AND CARTAGENA. TRANSITION
        REMAINING AIR WINGS TO HOMELAND AIR DEFENSE AND PREPARE EMERGENCY AIRLIFT CONTINGENCIES FOR CEUTA AND MELILLA.
    </DIV>
    <DIV style="FONT-SIZE: 16px; MARGIN-TOP: 30px; FONT-WEIGHT: bold; COLOR: #7f8c8d; TEXT-ALIGN: right">MOPS / EMAD
        MADRID<BR>SECRET // REL ESP // SCENARIO FAILED</DIV>
</DIV>
]=]

local okScore, rawScore = pcall(ScenEdit_GetScore, PLAYER_SIDE)
local score = (okScore and tonumber(rawScore)) or 0
local isSuccess = (score >= SUCCESS_THRESHOLD)
local html = isSuccess and SUCCESS_HTML or FAILURE_HTML

pcall(ScenEdit_SpecialMessage, PLAYER_SIDE, html)
print(string.format("[END-MSG %s] Scenario ended | Side=%s | Score=%s | Threshold=%d | Result=%s",
    VERSION, PLAYER_SIDE, tostring(score), SUCCESS_THRESHOLD, isSuccess and "SUCCESS" or "FAILURE"))
