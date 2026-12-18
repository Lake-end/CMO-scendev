-- ==============================================================================
-- USAGE & ATTRIBUTION:
-- If you use, copy, or adapt this script or its core functions in your own
-- scenario, please credit "Lake-end" in the scenario description.
-- Thank you and enjoy the game!
-- ==============================================================================

-- Retrieve the scenario object using the correct global function
local scenario = VP_GetScenario()

-- Call the method to clear score and logs
scenario:ResetLossExp()
scenario:ResetScore()

print("Scores and Losses/Expenditures log have been cleared.")