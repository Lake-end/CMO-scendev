-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================

-- Change posture so that NATO sees Shahed side as hostile
ScenEdit_SetSidePosture(
    {
        SideA = 'NATO',        -- Player side
        SideB = 'ShahedSide',  -- Replace with actual side name
        Posture = 'Hostile'
    }
)
    