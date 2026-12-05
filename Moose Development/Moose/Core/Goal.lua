--- **Core** - Models the process to achieve goal(s).
--
-- ===
--
-- ## Features:
--
--   * Define the goal.
--   * Monitor the goal achievement.
--   * Manage goal contribution by players.
--
-- ===
--
-- Classes that implement a goal achievement, will derive from GOAL to implement the ways how the achievements can be realized.
--
-- ===
--
-- ### Author: **FlightControl**
-- ### Contributions: **funkyfranky**
--
-- ===
--
-- @module Core.Goal
-- @image Core_Goal.JPG

do -- Goal

  -- @type GOAL
  -- @extends Core.Fsm#FSM

  --- Models processes that have an objective with a defined achievement. Derived classes implement the ways how the achievements can be realized.
  --
  -- # 1. GOAL constructor
  --
  --   * @{#GOAL.New}(): Creates a new GOAL object.
  --
  -- # 2. GOAL is a finite state machine (FSM).
  --
  -- ## 2.1. GOAL States
  --
  --   * **Pending**: The goal object is in progress.
  --   * **Achieved**: The goal objective is Achieved.
  --
  -- ## 2.2. GOAL Events
  --
  --   * **Achieved**: Set the goal objective to Achieved.
  --
  -- # 3. Player contributions.
  --
  -- Goals are most of the time achieved by players. These player achievements can be registered as part of the goal achievement.
  -- Use @{#GOAL.AddPlayerContribution}() to add a player contribution to the goal.
  -- The player contributions are based on a points system, an internal counter per player.
  -- So once the goal has been achieved, the player contributions can be queried using @{#GOAL.GetPlayerContributions}(),
  -- that retrieves all contributions done by the players. For one player, the contribution can be queried using @{#GOAL.GetPlayerContribution}().
  -- The total amount of player contributions can be queried using @{#GOAL.GetTotalContributions}().
  --
  -- # 4. Goal achievement.
  --
  -- Trigger the **Achieved** event when the goal's objective has been met. Use either form below.
  --
  --       Goal:Achieved() -- Trigger the event immediately.
  --       Goal:__Achieved( 30 ) -- Schedule the event for 30 seconds later.
  --
  -- An accepted **Achieved** event runs the completion callbacks even if the goal is already in the **Achieved** state.
  -- For example, @{Functional.ZoneCaptureCoalition#ZONE_CAPTURE_COALITION} triggers it on every capture of the same zone.
  -- Player contributions are not reset by the **Achieved** event. They add up over all achievements and coalitions.
  --
  -- # 5. Check goal achievement.
  --
  -- @{#GOAL.IsAchieved}() reports whether the goal is currently in the **Achieved** state.
  -- If a callback rejects the first **Achieved** event, the goal stays **Pending**.
  --
  -- @field #GOAL
  GOAL = {
    ClassName = "GOAL",
  }

  -- @field #table GOAL.Players
  GOAL.Players = {}

  -- @field #number GOAL.TotalContributions
  GOAL.TotalContributions = 0

  --- GOAL Constructor.
  -- @param #GOAL self
  -- @return #GOAL
  function GOAL:New()

    local self = BASE:Inherit( self, FSM:New() ) -- #GOAL
    self:F( {} )

    --- Achieved State for GOAL
    -- @field GOAL.Achieved

    --- Achieved State Handler OnLeave for GOAL
    -- @function [parent=#GOAL] OnLeaveAchieved
    -- @param #GOAL self
    -- @param #string From
    -- @param #string Event
    -- @param #string To
    -- @return #boolean

    --- Achieved State Handler OnEnter for GOAL
    -- @function [parent=#GOAL] OnEnterAchieved
    -- @param #GOAL self
    -- @param #string From
    -- @param #string Event
    -- @param #string To

    self:SetStartState( "Pending" )
    self:AddTransition( "*", "Achieved", "Achieved" )

    --- Runs before the Achieved transition.
    -- @function [parent=#GOAL] OnBeforeAchieved
    -- @param #GOAL self
    -- @param #string From
    -- @param #string Event
    -- @param #string To
    -- @return #boolean Return false to cancel the transition.

    --- Achieved Handler OnAfter for GOAL
    -- @function [parent=#GOAL] OnAfterAchieved
    -- @param #GOAL self
    -- @param #string From
    -- @param #string Event
    -- @param #string To

    --- Achieved Trigger for GOAL
    -- @function [parent=#GOAL] Achieved
    -- @param #GOAL self

    --- Schedules the Achieved event for a later time.
    -- @function [parent=#GOAL] __Achieved
    -- @param #GOAL self
    -- @param #number Delay Delay in seconds, following the asynchronous event conventions of @{Core.Fsm#FSM}.

    self:SetEventPriority( 5 )

    return self
  end

  --- Add a new contribution by a player.
  -- A missing player name is logged and not counted.
  -- @param #GOAL self
  -- @param #string PlayerName The name of the player.
  function GOAL:AddPlayerContribution( PlayerName )
    self:F( { PlayerName } )

    if PlayerName == nil then
      self:E( "GOAL:AddPlayerContribution() called without a player name. The contribution is not counted." )
      return
    end

    self.Players[PlayerName] = self.Players[PlayerName] or 0
    self.Players[PlayerName] = self.Players[PlayerName] + 1
    self.TotalContributions = self.TotalContributions + 1
  end

  --- Get the number of contributions of a player.
  -- @param #GOAL self
  -- @param #string PlayerName The name of the player.
  -- @return #number The number of contributions of the player. 0 is returned if the player did not contribute (yet).
  function GOAL:GetPlayerContribution( PlayerName )
    return self.Players[PlayerName] or 0
  end

  --- Get the players who contributed to achieve the goal.
  -- The result is a copy. Changing it does not change the contributions of the goal.
  -- @param #GOAL self
  -- @return #table Unsorted table of the number of contributions, indexed by the player name. The table is empty if there were no contributions (yet).
  function GOAL:GetPlayerContributions()

    local Contributions = {}
    for PlayerName, Count in pairs( self.Players ) do
      Contributions[PlayerName] = Count
    end

    return Contributions
  end

  --- Gets the total contributions that happened to achieve the goal.
  -- The result is a number.
  -- @param #GOAL self
  -- @return #number The total number of contributions. 0 is returned if there were no contributions (yet).
  function GOAL:GetTotalContributions()
    return self.TotalContributions or 0
  end

  --- Checks the current goal state.
  -- @param #GOAL self
  -- @return #boolean True if the current state is Achieved, otherwise false.
  function GOAL:IsAchieved()
    return self:Is( "Achieved" )
  end

end
