--- **Functional** - Base class that models processes to achieve goals involving a Zone.
--
-- ===
-- 
-- ZONE_GOAL models processes that have a Goal with a defined achievement involving a Zone. 
-- Derived classes implement the ways how the achievements can be realized.
-- 
-- ===
-- 
-- ### Author: **FlightControl**
-- ### Contributions: **funkyfranky**, **Applevangelist**
-- 
-- ===
-- 
-- @module Functional.ZoneGoal
-- @image MOOSE.JPG

do -- Zone

  -- @type ZONE_GOAL
  -- @field #string ClassName Name of the class.
  -- @field Core.Goal#GOAL Goal The goal object.
  -- @field #number SmokeTime Time stamp in seconds when the last smoke of the zone was triggered.
  -- @field #string SmokeName Name of the last smoke of the zone.
  -- @field Core.Scheduler#SCHEDULER SmokeScheduler Scheduler responsible for smoking the zone.
  -- @field #number SmokeColor Color of the smoke.
  -- @field #boolean SmokeOn If true, smoke zone.
  -- @field #table DestroyedTimes Time stamps in seconds of the last counted destruction, indexed by the unit name.
  -- @extends Core.Zone#ZONE_RADIUS

  --- Models processes that have a Goal with a defined achievement involving a Zone. 
  -- Derived classes implement the ways how the achievements can be realized.
  -- 
  -- ## 1. ZONE_GOAL constructor
  --   
  --   * @{#ZONE_GOAL.New}(): Creates a new ZONE_GOAL object.
  -- 
  -- ## 2. ZONE_GOAL is a finite state machine (FSM).
  -- 
  -- ### 2.1 ZONE_GOAL States
  -- 
  --  * None: Initial State
  -- 
  -- ### 2.2 ZONE_GOAL Events
  -- 
  --   * DestroyedUnit: A @{Wrapper.Unit} that was hit by a player is destroyed in the Zone. The event is triggered for each of these players.
  --     It will only get triggered if the method @{#ZONE_GOAL.MonitorDestroyedUnits}() is used.
  -- 
  -- @field #ZONE_GOAL
  ZONE_GOAL = {
    ClassName      = "ZONE_GOAL",
    Goal           = nil,
    SmokeTime      = nil,
    SmokeName      = nil,
    SmokeScheduler = nil,
    SmokeColor     = nil,
    SmokeOn        = nil, -- Fix: was SmokeZone, which hid the inherited method SmokeZone().
    DestroyedTimes = nil,
  }

  --- ZONE_GOAL Constructor.
  -- @param #ZONE_GOAL self
  -- @param Core.Zone#ZONE_RADIUS Zone A @{Core.Zone} object with the goal to be achieved. Can be circular or a polygon, e.g. a quad zone. Alternatively, can be handed as the name of late activated group describing a ZONE_POLYGON with its waypoints.
  -- @return #ZONE_GOAL self or `nil` if there is no such zone or group.
  function ZONE_GOAL:New( Zone )

    -- Fix: a missing zone caused a script error. The whole zone table was also written to the log for each new zone.
    if not Zone then
      BASE:E( "ERROR: No Zone specified in ZONE_GOAL!" )
      return nil
    end

    if type(Zone) == "string" then
      -- Fix: an unknown group name caused a script error.
      if not GROUP:FindByName(Zone) then
        BASE:E( string.format( "ERROR: No group with name %s found for the polygon in ZONE_GOAL!", Zone ) )
        return nil
      end
      self = BASE:Inherit( self, ZONE_POLYGON:NewFromGroupName(Zone) ) -- #ZONE_GOAL
    elseif Zone:IsInstanceOf("ZONE_POLYGON_BASE") then
      -- Fix: polygon zones, e.g. quad zones of the mission editor, were replaced by the circle around them.
      self = BASE:Inherit( self, ZONE_POLYGON:NewFromPointsArray( Zone:GetName(), Zone:GetVerticiesVec2() ) ) -- #ZONE_GOAL
    else
      self = BASE:Inherit( self, ZONE_RADIUS:New( Zone:GetName(), Zone:GetVec2(), Zone:GetRadius() ) ) -- #ZONE_GOAL
    end

    -- Goal object.
    self.Goal = GOAL:New()

    self.SmokeTime = nil

    -- Set smoke ON.
    self:SetSmokeZone(true)

    self:AddTransition( "*", "DestroyedUnit", "*" )

    --- DestroyedUnit event.
    -- @function [parent=#ZONE_GOAL] DestroyedUnit
    -- @param #ZONE_GOAL self

    --- DestroyedUnit delayed event
    -- @function [parent=#ZONE_GOAL] __DestroyedUnit
    -- @param #ZONE_GOAL self
    -- @param #number delay Delay in seconds.

    --- DestroyedUnit Handler OnAfter for ZONE_GOAL
    -- @function [parent=#ZONE_GOAL] OnAfterDestroyedUnit
    -- @param #ZONE_GOAL self
    -- @param #string From
    -- @param #string Event
    -- @param #string To
    -- @param #string UnitName The name of the destroyed unit.
    -- @param #string PlayerName The name of a player who hit the unit.

    return self
  end

  --- Get the Zone.
  -- @param #ZONE_GOAL self
  -- @return #ZONE_GOAL
  function ZONE_GOAL:GetZone()
    return self
  end


  --- Get the name of the Zone.
  -- @param #ZONE_GOAL self
  -- @return #string
  function ZONE_GOAL:GetZoneName()
    return self:GetName()
  end

  --- Switch smoke at the center of the zone on or off. The smoke starts with the next Guard event and once a color is set with @{#ZONE_GOAL.Smoke}().
  -- @param #ZONE_GOAL self
  -- @param #boolean switch If *true* or *nil*, smoke is on. If *false*, smoke is off and existing smoke is stopped.
  -- @return #ZONE_GOAL self
  function ZONE_GOAL:SetSmokeZone(switch)
    -- Fix: the switch was stored as self.SmokeZone and hid the inherited method, so zone:SmokeZone(color) caused a script error.
    self.SmokeOn=switch~=false
    -- Fix: switching off also stops the existing smoke. It kept burning for up to 5 min.
    if not self.SmokeOn then
      self:_StopSmoke()
    end
    return self
  end

  --- (Internal) Stop the existing smoke of the zone. DCS stops it automatically after 5 min.
  -- @param #ZONE_GOAL self
  function ZONE_GOAL:_StopSmoke()

    -- Fix: new. Used when the color changes or the smoke is switched off.
    if self.SmokeTime and self.SmokeName and timer.getTime() < self.SmokeTime + 300 then
      self:GetCoordinate():StopSmoke( self.SmokeName )
    end

    self.SmokeTime = nil
  end

  --- Set the smoke color. The smoke is only created if it is switched on with @{#ZONE_GOAL.SetSmokeZone}().
  -- @param #ZONE_GOAL self
  -- @param Utilities.Utils#SMOKECOLOR SmokeColor
  function ZONE_GOAL:Smoke( SmokeColor ) 
    self:F( { SmokeColor = SmokeColor} )

    -- Fix: a new color was only visible after the old smoke ended, up to 5 min later. Now the old smoke is stopped and the next update starts the new one.
    if SmokeColor ~= self.SmokeColor then
      self:_StopSmoke()
    end

    self.SmokeColor = SmokeColor
  end

  --- Flare the zone boundary.
  -- @param #ZONE_GOAL self
  -- @param Utilities.Utils#FLARECOLOR FlareColor
  function ZONE_GOAL:Flare( FlareColor )
    self:FlareZone( FlareColor, 30)
  end

  --- When started, check the Smoke and the Zone status.
  -- @param #ZONE_GOAL self
  function ZONE_GOAL:onafterGuard()
    self:F("Guard")

    -- Start smoke
    if self.SmokeOn and not self.SmokeScheduler then
      self.SmokeScheduler = self:ScheduleRepeat(1, 1, 0.1, nil, self.StatusSmoke, self)
    end
  end

  --- Check status Smoke.
  -- @param #ZONE_GOAL self
  function ZONE_GOAL:StatusSmoke()
    self:F({self.SmokeTime, self.SmokeColor})

    if self.SmokeOn then

      -- Current time.
      local CurrentTime = timer.getTime()

      -- Restart smoke every 5 min.
      if self.SmokeTime == nil or self.SmokeTime + 300 <= CurrentTime then
        if self.SmokeColor then
          -- Fix: the smoke has a name, so Smoke() can stop it when the color changes.
          self.SmokeName = string.format( "ZoneGoal-%s-%d", self:GetZoneName(), math.floor( CurrentTime * 10 ) )
          self:GetCoordinate():Smoke( self.SmokeColor, nil, nil, self.SmokeName )
          self.SmokeTime = CurrentTime
        end
      end

    end

  end

  -- @param #ZONE_GOAL self
  -- @param Core.Event#EVENTDATA EventData Event data table.
  function ZONE_GOAL:__Destroyed( EventData )
    self:F( { "EventDead", EventData } )

    if EventData.IniDCSUnit and EventData.IniUnitName then

      -- Fix: getPosition() can fail if the dead object is already gone.
      local Success, Position = pcall( EventData.IniDCSUnit.getPosition, EventData.IniDCSUnit )
      local Vec3 = Success and Position and Position.p or nil
      self:F( { Vec3 = Vec3 } )    

      if Vec3 and self:IsVec3InZone(Vec3)  then

        local PlayerHits = _DATABASE.HITS[EventData.IniUnitName]

        -- Fix: aircraft can fire both a Crash and a Dead event and were counted twice.
        self.DestroyedTimes = self.DestroyedTimes or {}
        local Tnow = timer.getTime()
        local Tlast = self.DestroyedTimes[EventData.IniUnitName]
        local Counted = Tlast ~= nil and Tnow < Tlast + 60

        if PlayerHits and not Counted then

          self.DestroyedTimes[EventData.IniUnitName] = Tnow

          for PlayerName, PlayerHit in pairs( PlayerHits.Players or {} ) do
            self.Goal:AddPlayerContribution( PlayerName )
            self:DestroyedUnit( EventData.IniUnitName, PlayerName )
          end

        end

      end
    end

  end

  --- Activate the event DestroyedUnit to be fired when a unit that was hit by a player is destroyed in the zone.
  -- @param #ZONE_GOAL self
  function ZONE_GOAL:MonitorDestroyedUnits()

    self:HandleEvent( EVENTS.Dead,  self.__Destroyed )
    self:HandleEvent( EVENTS.Crash, self.__Destroyed )

  end

end
