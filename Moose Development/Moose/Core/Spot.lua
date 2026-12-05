--- **Core** - Laser and infrared marking of units and coordinates, which can be switched on and off on command.
--
-- ===
--
-- SPOT wraps the DCS Spot class and adds:
--
--   * Lasing for a defined duration.
--   * Updates of the spot position every 0.2 seconds for moving targets.
--   * A slight wiggle of the infrared spot at the target.
--   * A @{Wrapper.Unit} or @{Wrapper.Static} as target, or a @{Core.Point#COORDINATE}.
--   * Automatic switch off when the target or the lasing unit is destroyed or removed.
--   * A state machine with the events LaseOn, LaseOnCoordinate, LaseOff and Destroyed.
--
-- ===
--
-- # Demo Missions
--
-- ### [Demo Missions on GitHub](https://github.com/FlightControl-Master/MOOSE_MISSIONS)
--
-- ===
--
-- ### Author: **FlightControl**
-- ### Contributions:
--
--   * **Ciribob**: Showing the way how to lase targets + how laser codes work!!! Explained the autolase script.
--   * **EasyEB**: Ideas and Beta Testing
--   * **Wingthor**: Beta Testing
--
-- ===
--
-- @module Core.Spot
-- @image Core_Spot.JPG


do

  ---
  -- @type SPOT
  -- @field #string ClassName Name of the class.
  -- @field Wrapper.Positionable#POSITIONABLE Recce The unit, client or static that is lasing.
  -- @field #string RecceName Name of the lasing unit.
  -- @field Wrapper.Positionable#POSITIONABLE Target The unit or static being lased, or nil when lasing a coordinate or when off.
  -- @field #string TargetName Name of the target unit, or nil.
  -- @field Core.Point#COORDINATE TargetCoord The coordinate being lased, or nil when lasing a unit or when off.
  -- @field #number LaserCode Laser code of the last start.
  -- @field DCS#Spot SpotIR The DCS infrared spot while lasing.
  -- @field DCS#Spot SpotLaser The DCS laser spot while lasing.
  -- @field #boolean LasingActive If true, both spots exist and their position is updated. Use @{#SPOT.IsLasing}().
  -- @field #table relstartpos Start position of the spots relative to the lasing unit, set by @{#SPOT.SetRelativeStartPosition}().
  -- @extends Core.Fsm#FSM


  --- Laser and infrared marking of a unit, static or coordinate by a lasing unit.
  --
  -- A SPOT creates two DCS spots from the lasing unit (the "recce") to the target: an infrared spot, visible with night vision
  -- and slightly wiggling around the target, and a laser spot with a laser code for laser guided weapons and laser trackers.
  -- For a unit or static target, both spots follow the target every 0.2 seconds, 1 m above its position.
  --
  -- ## 1. SPOT constructor
  --
  --   * @{#SPOT.New}(Recce): Creates a new SPOT object for the lasing unit. The SPOT starts in state **Off**.
  --
  -- Instead of using SPOT directly, a @{Wrapper.Positionable#POSITIONABLE} can lase with
  -- @{Wrapper.Positionable#POSITIONABLE.LaseUnit}(), @{Wrapper.Positionable#POSITIONABLE.LaseCoordinate}() and @{Wrapper.Positionable#POSITIONABLE.LaseOff}().
  --
  -- ## 2. SPOT is a FSM
  --
  -- ### 2.1 SPOT States
  --
  --   * **Off**: Lasing is switched off. This is the start state.
  --   * **On**: Lasing is switched on.
  --   * **Destroyed**: The target was destroyed or removed. SPOT switches to **Off** right afterwards.
  --
  -- ### 2.2 SPOT Events
  --
  --   * **@{#SPOT.LaseOn}(Target, LaserCode, Duration)**: Lase a unit or static. Off -> On.
  --   * **@{#SPOT.LaseOnCoordinate}(Coordinate, LaserCode, Duration)**: Lase a coordinate. Off -> On.
  --   * **@{#SPOT.LaseOff}()**: Stop lasing and destroy the spots. On or Destroyed -> Off.
  --   * **@{#SPOT.Lasing}()**: Internal event that updates the spot position every 0.2 seconds while lasing. On -> On.
  --   * **@{#SPOT.Destroyed}()**: Triggered when the target unit is destroyed or removed. Followed by LaseOff.
  --
  -- The laser code must be a number, e.g. 1688. Laser guided weapons in DCS usually accept codes from 1111 to 1788.
  -- The optional duration is given in seconds. Without a duration, lasing continues until LaseOff.
  --
  -- LaseOn and LaseOnCoordinate are rejected, and SPOT stays **Off**, if the lasing unit or the target unit is not alive,
  -- if no coordinate is given, or if the laser code is not a number. A running SPOT has to be switched off before it can lase another target.
  --
  -- Lasing is switched off automatically when the duration has passed, when the lasing unit is dead or no longer exists
  -- (e.g. a player left the slot), or when the target unit is dead or no longer exists. DCS itself does not remove a spot
  -- when its lasing unit is removed, SPOT takes care of this.
  --
  -- ## 3. Start position of the spots
  --
  -- The spots start 2 m above the origin of the lasing unit for unit targets and 1 m above it for coordinates.
  -- @{#SPOT.SetRelativeStartPosition}() sets another start position, e.g. the position of the optics, for both kinds of targets.
  --
  -- ## 4. Check if a Target is being lased
  --
  -- The method @{#SPOT.IsLasing}() returns true while both spots exist and are being updated.
  --
  -- @usage
  --      -- Lase a target unit with code 1688 for 60 seconds.
  --      local Recce = UNIT:FindByName( "JTAC" )
  --      local Spot = SPOT:New( Recce )
  --      Spot:LaseOn( UNIT:FindByName( "Target" ), 1688, 60 )
  --
  --      -- React when the target is destroyed.
  --      function Spot:OnAfterDestroyed( From, Event, To )
  --        MESSAGE:New( "Target destroyed", 10 ):ToAll()
  --      end
  --
  --      -- Later: stop lasing.
  --      Spot:LaseOff()
  --
  -- @field #SPOT
  SPOT = {
    ClassName = "SPOT",
  }
  
  --- SPOT Constructor.
  -- @param #SPOT self
  -- @param Wrapper.Positionable#POSITIONABLE Recce Unit, client or static that is lasing.
  -- @return #SPOT The new SPOT object in state **Off**.
  function SPOT:New( Recce )
  
    local self = BASE:Inherit( self, FSM:New() ) -- #SPOT
    self:F( {} )
    
    self:SetStartState( "Off" )
    self:AddTransition( "Off", "LaseOn", "On" )
    
    --- LaseOn Handler OnBefore for SPOT. Return false to cancel the start.
    -- @function [parent=#SPOT] OnBeforeLaseOn
    -- @param #SPOT self
    -- @param #string From From state.
    -- @param #string Event Event.
    -- @param #string To To state.
    -- @param Wrapper.Positionable#POSITIONABLE Target The unit or static to lase.
    -- @param #number LaserCode Laser code.
    -- @param #number Duration (Optional) Duration of lasing in seconds.
    -- @return #boolean If false, the transition is cancelled.
    
    --- LaseOn Handler OnAfter for SPOT. Called when lasing has started, or right after an unsuccessful start that switched SPOT off again.
    -- @function [parent=#SPOT] OnAfterLaseOn
    -- @param #SPOT self
    -- @param #string From From state.
    -- @param #string Event Event.
    -- @param #string To To state.
    -- @param Wrapper.Positionable#POSITIONABLE Target The unit or static to lase.
    -- @param #number LaserCode Laser code.
    -- @param #number Duration (Optional) Duration of lasing in seconds.
    
    --- LaseOn Trigger for SPOT. Lase a unit or static.
    -- @function [parent=#SPOT] LaseOn
    -- @param #SPOT self
    -- @param Wrapper.Positionable#POSITIONABLE Target The unit or static to lase.
    -- @param #number LaserCode Laser code.
    -- @param #number Duration (Optional) Duration of lasing in seconds. Default is lasing until LaseOff.
    
    --- LaseOn Asynchronous Trigger for SPOT. Lase a unit or static.
    -- @function [parent=#SPOT] __LaseOn
    -- @param #SPOT self
    -- @param #number Delay Delay in seconds.
    -- @param Wrapper.Positionable#POSITIONABLE Target The unit or static to lase.
    -- @param #number LaserCode Laser code.
    -- @param #number Duration (Optional) Duration of lasing in seconds. Default is lasing until LaseOff.

    self:AddTransition( "Off", "LaseOnCoordinate", "On" )
    
    --- LaseOnCoordinate Handler OnBefore for SPOT. Return false to cancel the start.
    -- @function [parent=#SPOT] OnBeforeLaseOnCoordinate
    -- @param #SPOT self
    -- @param #string From From state.
    -- @param #string Event Event.
    -- @param #string To To state.
    -- @param Core.Point#COORDINATE Coordinate The coordinate to lase.
    -- @param #number LaserCode Laser code.
    -- @param #number Duration (Optional) Duration of lasing in seconds.
    -- @return #boolean If false, the transition is cancelled.
    
    --- LaseOnCoordinate Handler OnAfter for SPOT. Called when lasing has started, or right after an unsuccessful start that switched SPOT off again.
    -- @function [parent=#SPOT] OnAfterLaseOnCoordinate
    -- @param #SPOT self
    -- @param #string From From state.
    -- @param #string Event Event.
    -- @param #string To To state.
    -- @param Core.Point#COORDINATE Coordinate The coordinate to lase.
    -- @param #number LaserCode Laser code.
    -- @param #number Duration (Optional) Duration of lasing in seconds.
    
    --- LaseOnCoordinate Trigger for SPOT. Lase a coordinate.
    -- @function [parent=#SPOT] LaseOnCoordinate
    -- @param #SPOT self
    -- @param Core.Point#COORDINATE Coordinate The coordinate to lase.
    -- @param #number LaserCode Laser code.
    -- @param #number Duration (Optional) Duration of lasing in seconds. Default is lasing until LaseOff.
    
    --- LaseOnCoordinate Asynchronous Trigger for SPOT. Lase a coordinate.
    -- @function [parent=#SPOT] __LaseOnCoordinate
    -- @param #SPOT self
    -- @param #number Delay Delay in seconds.
    -- @param Core.Point#COORDINATE Coordinate The coordinate to lase.
    -- @param #number LaserCode Laser code.
    -- @param #number Duration (Optional) Duration of lasing in seconds. Default is lasing until LaseOff.

    self:AddTransition( "On",  "Lasing", "On" )

    --- Lasing Handler OnAfter for SPOT. Called at every position update while lasing.
    -- @function [parent=#SPOT] OnAfterLasing
    -- @param #SPOT self
    -- @param #string From From state.
    -- @param #string Event Event.
    -- @param #string To To state.

    --- Lasing Trigger for SPOT. Updates the spot position. Used internally, every 0.2 seconds while lasing.
    -- @function [parent=#SPOT] Lasing
    -- @param #SPOT self

    self:AddTransition( { "On", "Destroyed" } , "LaseOff", "Off" )
    
    --- LaseOff Handler OnBefore for SPOT. Return false to keep lasing.
    -- @function [parent=#SPOT] OnBeforeLaseOff
    -- @param #SPOT self
    -- @param #string From From state.
    -- @param #string Event Event.
    -- @param #string To To state.
    -- @return #boolean If false, the transition is cancelled.
    
    --- LaseOff Handler OnAfter for SPOT. Called when lasing has stopped and the spots are destroyed.
    -- @function [parent=#SPOT] OnAfterLaseOff
    -- @param #SPOT self
    -- @param #string From From state.
    -- @param #string Event Event.
    -- @param #string To To state.
    
    --- LaseOff Trigger for SPOT. Stop lasing and destroy the spots.
    -- @function [parent=#SPOT] LaseOff
    -- @param #SPOT self

    --- LaseOff Asynchronous Trigger for SPOT. Stop lasing and destroy the spots.
    -- @function [parent=#SPOT] __LaseOff
    -- @param #SPOT self
    -- @param #number Delay Delay in seconds.
    
    self:AddTransition( "*" , "Destroyed", "Destroyed" )
    
    --- Destroyed Handler OnBefore for SPOT.
    -- @function [parent=#SPOT] OnBeforeDestroyed
    -- @param #SPOT self
    -- @param #string From From state.
    -- @param #string Event Event.
    -- @param #string To To state.
    -- @return #boolean If false, the transition is cancelled.
    
    --- Destroyed Handler OnAfter for SPOT. Called when the target was destroyed or removed, right before LaseOff.
    -- @function [parent=#SPOT] OnAfterDestroyed
    -- @param #SPOT self
    -- @param #string From From state.
    -- @param #string Event Event.
    -- @param #string To To state.
    
    --- Destroyed Trigger for SPOT. Used internally when the target was destroyed or removed.
    -- @function [parent=#SPOT] Destroyed
    -- @param #SPOT self

    --- Destroyed Asynchronous Trigger for SPOT.
    -- @function [parent=#SPOT] __Destroyed
    -- @param #SPOT self
    -- @param #number Delay Delay in seconds.
    
    
  
    self.Recce = Recce
    
    self.RecceName = self.Recce:GetName()
  
    self.LaseScheduler = SCHEDULER:New( self )
  
    self:SetEventPriority( 5 )
    
    -- Lasing state. Not named "Lasing", which is the trigger of the Lasing event.
    self.LasingActive = false
  
    return self
  end
  
  --- On before LaseOn event. Rejects lasing if the lasing unit or the target is not alive, or if the laser code is not a number.
  -- @param #SPOT self
  -- @param #string From From state.
  -- @param #string Event Event.
  -- @param #string To To state.
  -- @param Wrapper.Positionable#POSITIONABLE Target Unit or static that is being lased.
  -- @param #number LaserCode Laser code.
  -- @param #number Duration (Optional) Duration of lasing in seconds.
  -- @return #boolean If false, lasing is not started.
  function SPOT:onbeforeLaseOn( From, Event, To, Target, LaserCode, Duration )

    if not self:_IsRecceAlive() then
      self:E( { "Cannot lase, lasing unit is not alive", Recce = self.RecceName } )
      return false
    end

    if not ( Target and Target:IsAlive() ) then
      self:E( { "Cannot lase, target is not alive", Recce = self.RecceName, Target = Target and Target:GetName() } )
      return false
    end

    if type( LaserCode ) ~= "number" then
      self:E( { "Cannot lase, laser code is not a number", Recce = self.RecceName, LaserCode = LaserCode } )
      return false
    end

    return true
  end

  --- On after LaseOn event. Activates the laser spot.
  -- @param #SPOT self
  -- @param #string From From state.
  -- @param #string Event Event.
  -- @param #string To To state.
  -- @param Wrapper.Positionable#POSITIONABLE Target Unit or static that is being lased.
  -- @param #number LaserCode Laser code.
  -- @param #number Duration (Optional) Duration of lasing in seconds.
  function SPOT:onafterLaseOn( From, Event, To, Target, LaserCode, Duration )
    self:T({From, Event, To})
    self:T2( { "LaseOn", Target, LaserCode, Duration } )

    self.Target = Target
    self.TargetName = Target:GetName()
    self.TargetCoord = nil

    -- Resolve the target position again, a mission callback (OnBeforeLaseOn) may have removed the target after onbeforeLaseOn.
    local TargetCoordinate = Target:IsAlive() and Target:GetPointVec3()
    local TargetVec3 = TargetCoordinate and TargetCoordinate:AddY( 1 ):GetVec3()

    local RelativePosition = self.relstartpos or { x = 0, y = 2, z = 0 }
    self:_StartLasing( TargetVec3, RelativePosition, LaserCode, Duration )

    return self
  end

  --- On before LaseOnCoordinate event. Rejects lasing if the lasing unit is not alive, no coordinate is given, or the laser code is not a number.
  -- @param #SPOT self
  -- @param #string From From state.
  -- @param #string Event Event.
  -- @param #string To To state.
  -- @param Core.Point#COORDINATE Coordinate The coordinate at which the laser is pointing.
  -- @param #number LaserCode Laser code.
  -- @param #number Duration (Optional) Duration of lasing in seconds.
  -- @return #boolean If false, lasing is not started.
  function SPOT:onbeforeLaseOnCoordinate( From, Event, To, Coordinate, LaserCode, Duration )

    if not self:_IsRecceAlive() then
      self:E( { "Cannot lase coordinate, lasing unit is not alive", Recce = self.RecceName } )
      return false
    end

    if not Coordinate then
      self:E( { "Cannot lase coordinate, no coordinate given", Recce = self.RecceName } )
      return false
    end

    if type( LaserCode ) ~= "number" then
      self:E( { "Cannot lase coordinate, laser code is not a number", Recce = self.RecceName, LaserCode = LaserCode } )
      return false
    end

    return true
  end

  --- On after LaseOnCoordinate event. Activates the laser spot.
  -- @param #SPOT self
  -- @param #string From From state.
  -- @param #string Event Event.
  -- @param #string To To state.
  -- @param Core.Point#COORDINATE Coordinate The coordinate at which the laser is pointing.
  -- @param #number LaserCode Laser code.
  -- @param #number Duration (Optional) Duration of lasing in seconds.
  function SPOT:onafterLaseOnCoordinate(From, Event, To, Coordinate, LaserCode, Duration)
    self:T2( { "LaseOnCoordinate", Coordinate, LaserCode, Duration } )

    self.Target = nil
    self.TargetName = nil
    self.TargetCoord = Coordinate

    -- Without a set start position, keep the previous default of 1 m above the lasing unit.
    local RelativePosition = self.relstartpos or { x = 0, y = 1, z = 0 }
    self:_StartLasing( Coordinate:GetVec3(), RelativePosition, LaserCode, Duration )

    return self
  end

  --- Create the IR and laser spots and start the updates of their position.
  -- If the lasing unit or the target point is not available anymore, lasing is switched off again.
  -- @param #SPOT self
  -- @param DCS#Vec3 Vec3 Point the spots are pointing at, or nil if the target is not available anymore.
  -- @param DCS#Vec3 RelativePosition Start position of the spots relative to the lasing unit.
  -- @param #number LaserCode Laser code.
  -- @param #number Duration (Optional) Duration of lasing in seconds.
  function SPOT:_StartLasing( Vec3, RelativePosition, LaserCode, Duration )

    local function StopLase( self )
      self:LaseOff()
    end

    -- Resolve the lasing unit again, a mission callback may have removed it after the onbefore check.
    local RecceDcsUnit = self:_IsRecceAlive() and self.Recce:GetDCSObject()

    if not ( RecceDcsUnit and Vec3 ) then
      self:E( { "Cannot lase, lasing unit or target not available anymore", Recce = self.RecceName, Target = self.TargetName } )
      self:LaseOff()
      return
    end

    self.LaserCode = LaserCode

    self.SpotIR = Spot.createInfraRed( RecceDcsUnit, RelativePosition, Vec3 )
    self.SpotLaser = Spot.createLaser( RecceDcsUnit, RelativePosition, Vec3, LaserCode )

    -- Lasing is active only once both spots exist.
    self.LasingActive = true

    if Duration then
      self.ScheduleID = self.LaseScheduler:Schedule( self, StopLase, {self}, Duration )
    end

    -- Switch off when the target or the lasing unit dies.
    self:HandleEvent( EVENTS.Dead )

    self:_ScheduleLasing( 1 )
  end

  --- Schedule the next position update (Lasing event). Replaces an update that is still scheduled, so that only one update loop runs.
  -- @param #SPOT self
  -- @param #number Delay Delay in seconds.
  function SPOT:_ScheduleLasing( Delay )

    local function Update( self )
      -- This update is running now, so there is no pending one to remove anymore.
      self.LasingScheduleID = nil
      self:Lasing()
    end

    if self.LasingScheduleID then
      self.LaseScheduler:Remove( self.LasingScheduleID )
    end

    self.LasingScheduleID = self.LaseScheduler:Schedule( self, Update, {}, Delay )
  end

  --- Check if the lasing unit is alive.
  -- @param #SPOT self
  -- @return #boolean If true, the lasing unit is alive.
  function SPOT:_IsRecceAlive()
    return self.Recce ~= nil and self.Recce:IsAlive() == true
  end

  --- Handle the Dead event of the target or the lasing unit. A dead target triggers Destroyed and LaseOff, a dead lasing unit triggers LaseOff.
  -- @param #SPOT self
  -- @param Core.Event#EVENTDATA EventData Event data.
  -- @return #SPOT self
  function SPOT:OnEventDead(EventData)
    self:T2( { Dead = EventData.IniDCSUnitName, Target = self.TargetName } )

    if not self:Is( "On" ) then
      return self
    end

    if self.TargetName and EventData.IniDCSUnitName == self.TargetName then
      self:F( {"Target dead ", self.TargetName } )
      self:Destroyed()
      self:LaseOff()
    elseif EventData.IniDCSUnitName == self.RecceName then
      self:F( {"Recce dead ", self.RecceName } )
      self:LaseOff()
    end

    return self
  end

  --- On after Lasing event. Updates the position of the spots every 0.2 seconds.
  -- Switches lasing off if the lasing unit or the target unit is no longer alive.
  -- @param #SPOT self
  -- @param #string From From state.
  -- @param #string Event Event.
  -- @param #string To To state.
  function SPOT:onafterLasing( From, Event, To )
    self:T({From, Event, To})

    if not self.LasingActive then
      return self
    end

    -- Lasing unit removed without a Dead event, e.g. a player left the slot.
    if not self:_IsRecceAlive() then
      self:F( { "Recce not alive, stop lasing", self.RecceName } )
      self:LaseOff()
      return self
    end

    if self.Target then

      -- Target removed or dead without a Dead event for this SPOT.
      if not self.Target:IsAlive() then
        self:F( { "Target not alive, stop lasing", self.TargetName } )
        self:Destroyed()
        self:LaseOff()
        return self
      end

      -- Wiggle the IR spot a bit.
      local TargetVec3 = self.Target:GetPointVec3():AddY( 1 ):GetVec3()
      local irvec3 = { x = TargetVec3.x + math.random( -100, 100 ) / 200, y = TargetVec3.y + math.random( -100, 100 ) / 200, z = TargetVec3.z } -- DCS#Vec3

      self.SpotIR:setPoint( irvec3 )
      self.SpotLaser:setPoint( TargetVec3 )

    elseif self.TargetCoord then

      -- Wiggle the IR spot a bit.
      local irvec3={x=self.TargetCoord.x+math.random(-100,100)/200, y=self.TargetCoord.y+math.random(-100,100)/200, z=self.TargetCoord.z} --#DCS.Vec3
      local lsvec3={x=self.TargetCoord.x, y=self.TargetCoord.y, z=self.TargetCoord.z} --#DCS.Vec3

      self.SpotIR:setPoint(irvec3)
      self.SpotLaser:setPoint(lsvec3)

    end

    self:_ScheduleLasing( 0.2 )

    return self
  end

  --- On after LaseOff event. Destroys the spots and clears the target.
  -- @param #SPOT self
  -- @param #string From From state.
  -- @param #string Event Event.
  -- @param #string To To state.
  -- @return #SPOT
  function SPOT:onafterLaseOff( From, Event, To )
    self:T({From, Event, To})

    self:T2( {"Stopped lasing for ", self.TargetName or "coord", SpotIR = self.SpotIR, SpotLaser = self.SpotLaser } )

    self.LasingActive = false

    if self.SpotIR then
      self.SpotIR:destroy()
    end
    if self.SpotLaser then
      self.SpotLaser:destroy()
    end

    self.SpotIR = nil
    self.SpotLaser = nil

    -- Remove the scheduled stop of a given duration.
    if self.ScheduleID then
      self.LaseScheduler:Remove(self.ScheduleID)
    end
    self.ScheduleID = nil

    -- Remove the pending position update and the Dead subscription of this run.
    if self.LasingScheduleID then
      self.LaseScheduler:Remove(self.LasingScheduleID)
    end
    self.LasingScheduleID = nil

    self:UnHandleEvent( EVENTS.Dead )

    self.Target = nil
    self.TargetName = nil
    self.TargetCoord = nil

    return self
  end
  
  --- Check if the SPOT is lasing.
  -- @param #SPOT self
  -- @return #boolean If true, both spots exist and their position is updated.
  function SPOT:IsLasing()
    return self.LasingActive
  end
  
  --- Set the start position of the spots relative to the lasing unit. Applies to the next LaseOn or LaseOnCoordinate.
  -- Without this setting, the spots start at { x = 0, y = 2, z = 0 } for unit targets and at { x = 0, y = 1, z = 0 } for coordinates.
  -- @param #SPOT self
  -- @param DCS#Vec3 position (Optional) Start position in meters in the body frame of the lasing unit: x forward, y up, z right. Default is { x = 0, y = 2, z = 0 }.
  -- @return #SPOT self
  -- @usage
  --      -- Set lasing position to be the position of the optics of the Gazelle M:
  --      myspot:SetRelativeStartPosition({ x = 1.7, y = 1.2, z = 0 })
  function SPOT:SetRelativeStartPosition(position)
    self.relstartpos = position or { x = 0, y = 2, z = 0 }
    return self
  end
  
end
