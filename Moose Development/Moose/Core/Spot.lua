--- **Core** - Management of spotting logistics, that can be activated and deactivated upon command.
--
-- ===
-- 
-- SPOT implements the DCS Spot class functionality, but adds additional luxury to be able to:
-- 
--   * Spot for a defined duration.
--   * Updates of laser spot position every 0.2 seconds for moving targets.
--   * Wiggle the spot at the target.
--   * Provide a @{Wrapper.Unit} as a target, instead of a point.
--   * Implement a status machine, LaseOn, LaseOff.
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
  -- @extends Core.Fsm#FSM


  --- Implements the target spotting or marking functionality, but adds additional luxury to be able to:
  -- 
  --   * Mark targets for a defined duration.
  --   * Updates of laser spot position every 0.2 seconds for moving targets.
  --   * Wiggle the spot at the target.
  --   * Provide a @{Wrapper.Unit} as a target, instead of a point.
  --   * Implement a status machine, LaseOn, LaseOff.
  -- 
  -- ## 1. SPOT constructor
  --   
  --   * @{#SPOT.New}(): Creates a new SPOT object.
  -- 
  -- ## 2. SPOT is a FSM
  -- 
  -- ![Process]()
  -- 
  -- ### 2.1 SPOT States
  -- 
  --   * **Off**: Lasing is switched off.
  --   * **On**: Lasing is switched on.
  --   * **Destroyed**: Target is destroyed. SPOT switches to **Off** right afterwards.
  -- 
  -- ### 2.2 SPOT Events
  -- 
  --   * **@{#SPOT.LaseOn}(Target, LaserCode, Duration)**: Lase to a target.
  --   * **@{#SPOT.LaseOnCoordinate}(Coordinate, LaserCode, Duration)**: Lase to a coordinate.
  --   * **@{#SPOT.LaseOff}()**: Stop lasing the target.
  --   * **@{#SPOT.Lasing}()**: Internal event that updates the spot position every 0.2 seconds while lasing.
  --   * **@{#SPOT.Destroyed}()**: Triggered when target is destroyed.
  -- 
  -- Lasing is switched off automatically when the duration has passed, when the lasing unit is dead or no longer exists,
  -- or when the target unit is dead or no longer exists. LaseOn and LaseOnCoordinate are rejected if the lasing unit or the target unit is not alive, or if the laser code is not a number.
  --
  -- ## 3. Check if a Target is being lased
  -- 
  -- The method @{#SPOT.IsLasing}() indicates whether lasing is on or off.
  -- 
  -- @field #SPOT
  SPOT = {
    ClassName = "SPOT",
  }
  
  --- SPOT Constructor.
  -- @param #SPOT self
  -- @param Wrapper.Positionable#POSITIONABLE Recce Unit, client or static that is lasing.
  -- @return #SPOT
  function SPOT:New( Recce )
  
    local self = BASE:Inherit( self, FSM:New() ) -- #SPOT
    self:F( {} )
    
    self:SetStartState( "Off" )
    self:AddTransition( "Off", "LaseOn", "On" )
    
    --- LaseOn Handler OnBefore for SPOT
    -- @function [parent=#SPOT] OnBeforeLaseOn
    -- @param #SPOT self
    -- @param #string From
    -- @param #string Event
    -- @param #string To
    -- @return #boolean
    
    --- LaseOn Handler OnAfter for SPOT
    -- @function [parent=#SPOT] OnAfterLaseOn
    -- @param #SPOT self
    -- @param #string From
    -- @param #string Event
    -- @param #string To
    
    --- LaseOn Trigger for SPOT
    -- @function [parent=#SPOT] LaseOn
    -- @param #SPOT self
    -- @param Wrapper.Positionable#POSITIONABLE Target The unit or static to lase.
    -- @param #number LaserCode Laser code.
    -- @param #number Duration (Optional) Duration of lasing in seconds. Default is lasing until LaseOff.
    
    --- LaseOn Asynchronous Trigger for SPOT
    -- @function [parent=#SPOT] __LaseOn
    -- @param #SPOT self
    -- @param #number Delay
    -- @param Wrapper.Positionable#POSITIONABLE Target The unit or static to lase.
    -- @param #number LaserCode Laser code.
    -- @param #number Duration (Optional) Duration of lasing in seconds. Default is lasing until LaseOff.

    self:AddTransition( "Off", "LaseOnCoordinate", "On" )
    
    --- LaseOnCoordinate Handler OnBefore for SPOT.
    -- @function [parent=#SPOT] OnBeforeLaseOnCoordinate
    -- @param #SPOT self
    -- @param #string From
    -- @param #string Event
    -- @param #string To
    -- @return #boolean
    
    --- LaseOnCoordinate Handler OnAfter for SPOT.
    -- @function [parent=#SPOT] OnAfterLaseOnCoordinate
    -- @param #SPOT self
    -- @param #string From
    -- @param #string Event
    -- @param #string To
    
    --- LaseOnCoordinate Trigger for SPOT.
    -- @function [parent=#SPOT] LaseOnCoordinate
    -- @param #SPOT self
    -- @param Core.Point#COORDINATE Coordinate The coordinate to lase.
    -- @param #number LaserCode Laser code.
    -- @param #number Duration (Optional) Duration of lasing in seconds. Default is lasing until LaseOff.
    
    --- LaseOnCoordinate Asynchronous Trigger for SPOT.
    -- @function [parent=#SPOT] __LaseOnCoordinate
    -- @param #SPOT self
    -- @param #number Delay
    -- @param Core.Point#COORDINATE Coordinate The coordinate to lase.
    -- @param #number LaserCode Laser code.
    -- @param #number Duration (Optional) Duration of lasing in seconds. Default is lasing until LaseOff.

    self:AddTransition( "On",  "Lasing", "On" )
    self:AddTransition( { "On", "Destroyed" } , "LaseOff", "Off" )
    
    --- LaseOff Handler OnBefore for SPOT
    -- @function [parent=#SPOT] OnBeforeLaseOff
    -- @param #SPOT self
    -- @param #string From
    -- @param #string Event
    -- @param #string To
    -- @return #boolean
    
    --- LaseOff Handler OnAfter for SPOT
    -- @function [parent=#SPOT] OnAfterLaseOff
    -- @param #SPOT self
    -- @param #string From
    -- @param #string Event
    -- @param #string To
    
    --- LaseOff Trigger for SPOT
    -- @function [parent=#SPOT] LaseOff
    -- @param #SPOT self
    
    --- LaseOff Asynchronous Trigger for SPOT
    -- @function [parent=#SPOT] __LaseOff
    -- @param #SPOT self
    -- @param #number Delay
    
    self:AddTransition( "*" , "Destroyed", "Destroyed" )
    
    --- Destroyed Handler OnBefore for SPOT
    -- @function [parent=#SPOT] OnBeforeDestroyed
    -- @param #SPOT self
    -- @param #string From
    -- @param #string Event
    -- @param #string To
    -- @return #boolean
    
    --- Destroyed Handler OnAfter for SPOT
    -- @function [parent=#SPOT] OnAfterDestroyed
    -- @param #SPOT self
    -- @param #string From
    -- @param #string Event
    -- @param #string To
    
    --- Destroyed Trigger for SPOT
    -- @function [parent=#SPOT] Destroyed
    -- @param #SPOT self
    
    --- Destroyed Asynchronous Trigger for SPOT
    -- @function [parent=#SPOT] __Destroyed
    -- @param #SPOT self
    -- @param #number Delay
    
    
  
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

  --- Handle the Dead event of the target or the lasing unit.
  -- @param #SPOT self
  -- @param Core.Event#EVENTDATA EventData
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
  
  --- Check if the SPOT is lasing
  -- @param #SPOT self
  -- @return #boolean true if it is lasing
  function SPOT:IsLasing()
    return self.LasingActive
  end
  
  --- Set laser start position relative to the lasing unit.
  -- @param #SPOT self
  -- @param #table position (Optional) Start position of the laser relative to the lasing unit. Default is { x = 0, y = 2, z = 0 }
  -- @return #SPOT self
  -- @usage
  --      -- Set lasing position to be the position of the optics of the Gazelle M:
  --      myspot:SetRelativeStartPosition({ x = 1.7, y = 1.2, z = 0 })
  function SPOT:SetRelativeStartPosition(position)
    self.relstartpos = position or { x = 0, y = 2, z = 0 }
    return self
  end
  
end
