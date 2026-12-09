--- **Core** - The base class within the framework.
--
-- ===
--
-- ## Features:
--
--   * The construction and inheritance of MOOSE classes.
--   * The class naming and numbering system.
--   * The class hierarchy search system.
--   * The tracing of information or objects during mission execution for debugging purposes.
--   * The subscription to DCS events for event handling in MOOSE objects.
--   * Object inspection.
--
-- ===
--
-- All classes within the MOOSE framework are derived from the BASE class.
-- Note: The BASE class is an abstract class and is not meant to be used directly.
--
-- ===
--
-- ### Author: **FlightControl**
-- ### Contributions:
--
-- ===
--
-- @module Core.Base
-- @image Core_Base.JPG

local _TraceOnOff = false -- default to no tracing
local _TraceLevel = 1
local _TraceAll = false
local _TraceClass = {}
local _TraceClassMethod = {}
local _TraceMaxDepth = 4 -- deepest table level written by trace and log messages
local _TraceMaxLength = 4000 -- maximum message body in bytes before the truncation marker

local _ClassID = 0

--- Base class of everything
-- @type BASE
-- @field #string ClassName The name of the class.
-- @field #number ClassID The ID number of the object. Each object created with @{#BASE.New}() gets the next number.
-- @field #table States States stored with @{#BASE.SetState}(), indexed by the class name and ID of the given object.
-- @field #table Properties Properties stored with @{#BASE.SetProperty}().
-- @field Core.Scheduler#SCHEDULER Scheduler The scheduler object used by @{#BASE.ScheduleOnce}() and @{#BASE.ScheduleRepeat}(). Created on first use.

--- BASE class
--
-- # 1. BASE constructor.
--
-- Any class derived from BASE, will use the @{Core.Base#BASE.New} constructor embedded in the @{Core.Base#BASE.Inherit} method.
-- See an example at the @{Core.Base#BASE.New} method how this is done.
--
-- # 2. Trace information for debugging.
--
-- The BASE class contains trace methods to trace progress within a mission execution of a certain object.
-- These trace methods are inherited by each MOOSE class inheriting BASE, thus all objects created from
-- a class derived from BASE can use the tracing methods to trace its execution.
--
-- Any type of information can be passed to these tracing methods. See the following examples:
--
--     self:E( "Hello" )
--
-- Result in the word "Hello" in the dcs.log.
--
--     local Array = { 1, nil, "h", { "a","b" }, "x" }
--     self:E( Array )
--
-- Results with the text { [1] = 1, [3] = "h", [4] = { [1] = "a", [2] = "b" }, [5] = "x" } in the dcs.log.
--
--     local Object1 = "Object1"
--     local Object2 = 3
--     local Object3 = { Object1, Object2 }
--     self:E( { Object1, Object2, Object3 } )
--
-- The log entry contains the two values and the nested table.
--
--     local SpawnObject = SPAWN:New( "Plane" )
--     local GroupObject = GROUP:FindByName( "Group" )
--     self:E( { Spawn = SpawnObject, Group = GroupObject } )
--
-- Results with the text { Group = <GROUP#12 name="Group">, Spawn = <SPAWN#11> } in the dcs.log.
--
-- Plain text retains its spaces and line breaks. Tables are written on one line with sorted keys and a maximum depth of four levels.
-- The formatter escapes quotes, backslashes and control characters in table strings. MOOSE objects are shown with their class, ID
-- and, when available, object name. Ordinary tables keep their fields, including fields named `ClassName` and `ClassID`.
-- The message body is limited to 4000 bytes at a UTF-8 character boundary. The log prefix and the truncation marker ` ...` are outside that limit.
--
-- Each log entry starts with the kind and level of the message, the object, the function and the source lines:
--
--     [T2] AIRBOSS#12._Status [L1234 <- _Update:L567] | { active = true, case = 3 }
--
-- The fields are the method (F, F2, F3, T, T2, T3, E or I), class name and ID of the object, the traced function,
-- its current line, the caller and its line, and the message. The traced function is shown as `?` when Lua has no name for it.
-- If the caller has no name, the caller field shows only its line. An unavailable line is shown as `L?`.
--
-- Below a more detailed explanation of the different method types for tracing.
--
-- ## 2.1. Tracing methods categories.
--
-- There are basically 4 types of tracing methods available:
--
--   * @{#BASE.F}: Used to trace the entrance of a function and its given parameters. The entry starts with `[F]`, `[F2]` or `[F3]`.
--   * @{#BASE.T}: Used to trace further logic within a function giving optional variables or parameters. The entry starts with `[T]`, `[T2]` or `[T3]`.
--   * @{#BASE.E}() logs errors or warnings independently of the trace settings. The entry starts with `[E]`.
--   * @{#BASE.I}() logs information independently of the trace settings. The entry starts with `[I]`.
--
-- ## 2.2 Tracing levels.
--
-- There are 3 tracing levels within MOOSE.
-- These tracing levels were defined to avoid bulks of tracing to be generated by lots of objects.
--
-- As such, the F and T methods have additional variants to trace level 2 and 3 respectively:
--
--   * @{#BASE.F2}: Trace the beginning of a function and its given parameters with tracing level 2.
--   * @{#BASE.F3}: Trace the beginning of a function and its given parameters with tracing level 3.
--   * @{#BASE.T2}: Trace further logic within a function giving optional variables or parameters with tracing level 2.
--   * @{#BASE.T3}: Trace further logic within a function giving optional variables or parameters with tracing level 3.
--
-- ## 2.3. Trace activation.
--
-- Tracing can be activated in several ways:
--
--   * Switch tracing on or off through the @{#BASE.TraceOn}(), @{#BASE.TraceOff}() or @{#BASE.TraceOnOff}() methods.
--   * Activate all tracing through the @{#BASE.TraceAll}() method.
--   * Select all methods of a class through @{#BASE.TraceClass}().
--   * Select a method of a class through @{#BASE.TraceClassMethod}().
--   * Set the highest trace level through the @{#BASE.TraceLevel}() method. Level 2 also enables level 1, level 3 enables all levels.
--
-- F and T methods write to the log when tracing is switched on, the message level is enabled and at least one filter
-- selects the class or method. Tracing also needs the Lua debug library (BASE.Debug). Filters are additive.
-- E and I methods always write to the log.
--
--     BASE:TraceOn()
--     BASE:TraceLevel( 2 )
--     BASE:TraceClass( "SPAWN" )
--
-- ## 2.4. Check if tracing is on.
--
-- @{#BASE.IsTrace}() checks whether tracing is enabled for the object, that is, a filter selects its class or one of its methods.
-- @{#BASE.IsTrace}( Level ) checks whether a trace message of the given level would be written at this point,
-- following the trace switch, level and filters. Use it to skip expensive trace arguments in frequently executed code:
--
--     if self:IsTrace( 2 ) then
--       self:T2( string.format( "Event %s delayed by %.3f sec", EventName, DelaySeconds ) )
--     end
--
-- Class and method filters apply to the object's exact class name.
-- Method filters use the name at a named call site and the function reference for indirect calls such as FSM handlers.
--
-- ### Method filter example
--
--     local Probe = BASE:Inherit( { ClassName = "TRACEEXAMPLE" }, BASE:New() )
--     function Probe:Run()
--       if self:IsTrace( 2 ) then
--         self:T2( "Running" )
--       end
--     end
--     Probe.Alias = Probe.Run
--
--     BASE:TraceOn()
--     BASE:TraceLevel( 2 )
--     BASE:TraceClassMethod( "TRACEEXAMPLE", "Run" )
--     Probe:Run()
--     Probe:Alias()
--
-- With this method filter alone, Run() writes one `[T2]` entry. The filter skips Alias().
--
-- ## 2.5. Debug flag of derived classes.
--
-- The Lua debug library lives on `BASE.Debug`. When @{#BASE.New}() copies the BASE class itself, it leaves out that reference.
-- Derived classes can define their own `Debug` flag, for example `Debug = false` in the class table.
--
-- # 3. DCS simulator Event Handling.
--
-- The BASE class provides methods to catch DCS Events. These are events that are triggered from within the DCS simulator,
-- and handled through lua scripting. MOOSE provides an encapsulation to handle these events more efficiently.
--
-- ## 3.1. Subscribe / Unsubscribe to DCS Events.
--
-- At first, the mission designer will need to **Subscribe** to a specific DCS event for the class.
-- So, when the DCS event occurs, the class will be notified of that event.
-- There are two methods which you use to subscribe to or unsubscribe from an event.
--
--   * @{#BASE.HandleEvent}(): Subscribe to a DCS Event.
--   * @{#BASE.UnHandleEvent}(): Unsubscribe from a DCS Event.
--   * @{#BASE.EventRemoveAll}(): Unsubscribe from all DCS Events.
--
-- If no event function is given to @{#BASE.HandleEvent}(), the event calls the method named after the event, e.g. `OnEventDead` for EVENTS.Dead.
--
-- ## 3.2. Event Handling of DCS Events.
--
-- Once the class is subscribed to the event, an **Event Handling** method on the object or class needs to be written that will be called
-- when the DCS event occurs. The Event Handling method receives an @{Core.Event#EVENTDATA} structure, which contains a lot of information
-- about the event that occurred.
--
-- Find below an example of the prototype how to write an event handling function for two units:
--
--      local Tank1 = UNIT:FindByName( "Tank A" )
--      local Tank2 = UNIT:FindByName( "Tank B" )
--
--      -- Here we subscribe to the Dead events. So, if one of these tanks dies, the Tank1 or Tank2 objects will be notified.
--      Tank1:HandleEvent( EVENTS.Dead )
--      Tank2:HandleEvent( EVENTS.Dead )
--
--      --- This function is an Event Handling function that will be called when Tank1 is Dead.
--      -- @param Wrapper.Unit#UNIT self
--      -- @param Core.Event#EVENTDATA EventData
--      function Tank1:OnEventDead( EventData )
--
--        self:SmokeGreen()
--      end
--
--      --- This function is an Event Handling function that will be called when Tank2 is Dead.
--      -- @param Wrapper.Unit#UNIT self
--      -- @param Core.Event#EVENTDATA EventData
--      function Tank2:OnEventDead( EventData )
--
--        self:SmokeBlue()
--      end
--
-- See the @{Core.Event} module for more information about event handling.
--
-- # 4. Class identification methods.
--
-- BASE provides methods to get more information of each object:
--
--   * @{#BASE.GetClassID}(): Gets the ID (number) of the object. Each object created is assigned a number, that is incremented by one.
--   * @{#BASE.GetClassName}(): Gets the name of the object, which is the name of the class the object was instantiated from.
--   * @{#BASE.GetClassNameAndID}(): Gets the name and ID of the object.
--   * @{#BASE.IsInstanceOf}(): Checks if the object is an instance of a class or of a class derived from it.
--
-- # 5. All objects derived from BASE can have "States".
--
-- A mechanism is in place in MOOSE, that allows to let the objects administer **states**.
-- States are values, which are identified by a **Key**, that one object keeps about another object.
--
-- The method @{#BASE.SetState}() can be used to set a Value with a reference Key for a given object.
-- To **read or retrieve** a state Value based on a Key, use the @{#BASE.GetState} method. It returns nil if no value is stored.
-- Use @{#BASE.ClearState}() to remove a value.
--
-- The @{#BASE.SetState}() and @{#BASE.GetState} methods receive as the **first parameter the object the state is about**.
-- The values are stored in the object on which the method is called, indexed by the class name and ID of the given object.
-- They are not removed when the given object is destroyed or garbage collected.
--
--     -- Keep a state per client in this object.
--     self:SetState( Client, "Taxi", false )
--     local Taxi = self:GetState( Client, "Taxi" ) -- false
--     self:ClearState( Client, "Taxi" )
--     local ClearedTaxi = self:GetState( Client, "Taxi" ) -- nil
--
-- # 6. Properties.
--
-- Simple key/value properties of the object itself can be stored with @{#BASE.SetProperty}() and read with
-- @{#BASE.GetProperty}() or @{#BASE.GetProperties}().
--
-- # 7. Scheduling.
--
--   * @{#BASE.ScheduleOnce}(): Calls a function once after a delay.
--   * @{#BASE.ScheduleRepeat}(): Calls a function repeatedly.
--   * @{#BASE.ScheduleStop}(): Stops a schedule of the object, or stops and releases it.
--
-- The schedules start immediately. The function is called **without** the object as first argument.
-- Pass the object explicitly if needed:
--
--     self:ScheduleOnce( 5, MYCLASS.Stop, self )
--
-- A once schedule is released after its call. A repeating schedule keeps its function and arguments, and thereby usually the object itself, in memory
-- until it has passed its stop time or is released. Stop it with `self:ScheduleStop( ScheduleID, true )` when it is no longer needed:
--
--     self.StatusID = self:ScheduleRepeat( 1, 30, nil, nil, MYCLASS.Status, self )
--     ...
--     self:ScheduleStop( self.StatusID, true )
--     self.StatusID = nil
--
-- # 8. Inheritance.
--
-- The following methods are available to implement inheritance
--
--   * @{#BASE.New}: Creates a new object as a deep copy of the class with a new ClassID.
--   * @{#BASE.Inherit}: Inherits from a class.
--   * @{#BASE.GetParent}: Returns the parent object from the object it is handling, or nil if there is no parent object.
--   * @{#BASE.IsInstanceOf}: Checks if the object is an instance of a class.
--
-- ===
--
-- @field #BASE
BASE = {
  ClassName = "BASE",
  ClassID = 0,
  Events = {},
  States = {},
  Debug = debug,
  Scheduler = nil,
  Properties = {},
}

-- @field #BASE.__
BASE.__ = {}

-- @field #BASE._
BASE._ = {
  Schedules = {}, --- Contains the Schedulers Active
}

--- BASE constructor.
--
-- Creates a new object as a deep copy of the table the method is called on and assigns the next ClassID.
-- When the BASE class itself is copied, its class-level fields Debug (the Lua debug library) and Scheduler are left out.
-- When the method is called on a derived class or instance, its own Debug and Scheduler fields are copied along with its other fields.
--
-- This is an example how to use the BASE:New() constructor in a new class definition when inheriting from BASE.
--
--     function EVENT:New()
--       local self = BASE:Inherit( self, BASE:New() ) -- #EVENT
--       return self
--     end
--
-- @param #BASE self
-- @return #BASE The new object.
function BASE:New()

  -- Copy the fields into the new instance. When copying the BASE class itself, Debug (the Lua debug library) and
  -- Scheduler (set by a static BASE:ScheduleOnce() or BASE:ScheduleRepeat() call) are class-level references and
  -- are not copied. Otherwise every object would carry its own copy and inherit a truthy self.Debug.
  -- A derived class or instance that reaches this method keeps its own Debug and Scheduler fields.
  local Fields = self
  if rawequal( self, BASE ) then
    Fields = {}
    for Key, Value in pairs( self ) do
      if Key ~= "Debug" and Key ~= "Scheduler" then
        Fields[Key] = Value
      end
    end
  end
  local self = UTILS.DeepCopy( Fields )

  _ClassID = _ClassID + 1
  self.ClassID = _ClassID

  return self
end

--- This is the worker method to inherit from a parent class.
-- The Child class table is deep copied. The copy looks up missing fields and methods in Parent through its metatable.
-- Parent is usually a new object of the parent class, e.g. `BASE:Inherit( self, BASE:New() )`.
-- @param #BASE self
-- @param #table Child The Child class that inherits.
-- @param #BASE Parent The Parent object that the Child inherits from.
-- @return #BASE The new Child object.
function BASE:Inherit( Child, Parent )

  -- Create child.
  local Child = UTILS.DeepCopy( Child )

  if Child ~= nil then

    -- This is for "private" methods...
    -- When a __ is passed to a method as "self", the __index will search for the method on the public method list of the same object too!
    if rawget( Child, "__" ) then
      setmetatable( Child, { __index = Child.__ } )
      setmetatable( Child.__, { __index = Parent } )
    else
      setmetatable( Child, { __index = Parent } )
    end

    -- Child:_SetDestructor()
  end

  return Child
end

local function getParent( Child )
  local Parent = nil

  if Child.ClassName == 'BASE' then
    Parent = nil
  else
    if rawget( Child, "__" ) then
      Parent = getmetatable( Child.__ ).__index
    else
      Parent = getmetatable( Child ).__index
    end
  end
  return Parent
end

--- Get the parent object from the inheritance chain.
-- To run a parent method on the current instance, call the function with `self` as its first argument.
--
--     local Parent = self:GetParent( self, MYCLASS )
--     Parent.ParentMethod( self )
--
--
-- @param #BASE self
-- @param #BASE Child This is the Child class from which the Parent class needs to be retrieved.
-- @param #BASE FromClass (Optional) Walk up the chain of Child to this class first and return its parent.
-- Use this to call a parent method from a method of an intermediate class.
-- @return #BASE The parent, or nil if there is none.
function BASE:GetParent( Child, FromClass )

  local Parent
  -- BASE class has no parent
  if Child.ClassName == 'BASE' then
    Parent = nil
  else

    -- self:E({FromClass = FromClass})
    -- self:E({Child = Child.ClassName})
    if FromClass then
      while (Child.ClassName ~= "BASE" and Child.ClassName ~= FromClass.ClassName) do
        Child = getParent( Child )
        -- self:E({Child.ClassName})
      end
    end
    if Child.ClassName == 'BASE' then
      Parent = nil
    else
      Parent = getParent( Child )
    end
  end
  -- self:E({Parent.ClassName})
  return Parent
end

--- This is the worker method to check if an object is an (sub)instance of a class.
--
-- ### Examples:
--
--    * ZONE:New( 'some zone' ):IsInstanceOf( ZONE ) will return true
--    * ZONE:New( 'some zone' ):IsInstanceOf( 'ZONE' ) will return true
--    * ZONE:New( 'some zone' ):IsInstanceOf( 'zone' ) will return true
--    * ZONE:New( 'some zone' ):IsInstanceOf( 'BASE' ) will return true
--
--    * ZONE:New( 'some zone' ):IsInstanceOf( 'GROUP' ) will return false
--
-- @param #BASE self
-- @param ClassName The name of the class (#string, case insensitive) or the class itself to run the check against.
-- @return #boolean True if the object is an instance of the class or of a class derived from it. False for an invalid parameter.
function BASE:IsInstanceOf( ClassName )

  -- Is className NOT a string ?
  if type( ClassName ) ~= 'string' then

    -- Is className a Moose class ?
    if type( ClassName ) == 'table' and ClassName.ClassName ~= nil then

      -- Get the name of the Moose class as a string
      ClassName = ClassName.ClassName

      -- className is neither a string nor a Moose class, throw an error
    else

      -- I'm not sure if this should take advantage of MOOSE logging function, or throw an error for pcall
      local err_str = 'className parameter should be a string; parameter received: ' .. type( ClassName )
      self:E( err_str )
      -- error( err_str )
      return false

    end
  end

  ClassName = string.upper( ClassName )

  if string.upper( self.ClassName ) == ClassName then
    return true
  end

  local Parent = getParent( self )

  while Parent do

    if string.upper( Parent.ClassName ) == ClassName then
      return true
    end

    Parent = getParent( Parent )

  end

  return false

end
--- Get the ClassName + ClassID of the class instance.
-- The ClassName + ClassID is formatted as '%s#%09d'.
-- @param #BASE self
-- @return #string The ClassName + ClassID of the class instance.
function BASE:GetClassNameAndID()
  return string.format( '%s#%09d', self.ClassName, self.ClassID )
end

--- Get the ClassName of the class instance.
-- @param #BASE self
-- @return #string The ClassName of the class instance.
function BASE:GetClassName()
  return self.ClassName
end

--- Get the ClassID of the class instance.
-- @param #BASE self
-- @return #number The ClassID of the class instance.
function BASE:GetClassID()
  return self.ClassID
end

do -- Event Handling

  --- Returns the event dispatcher
  -- @param #BASE self
  -- @return Core.Event#EVENT
  function BASE:EventDispatcher()

    return _EVENTDISPATCHER
  end

  --- Get the object's configured event priority.
  -- @param #BASE self
  -- @return #number The configured priority. Defaults to `5`.
  function BASE:GetEventPriority()
    return self._.EventPriority or 5
  end

  --- Set the object's event priority for subsequent subscriptions.
  -- The @{Core.Event} dispatcher processes priorities 1 through 10 (10 through 1 for events like Dead). Each subscription is stored under the priority in effect when it is registered.
  -- @param #BASE self
  -- @param #number EventPriority Priority used when registering events.
  -- @return #BASE self
  function BASE:SetEventPriority( EventPriority )
    self._.EventPriority = EventPriority
    return self
  end

  --- Remove all subscribed events
  -- @param #BASE self
  -- @return #BASE
  function BASE:EventRemoveAll()

    self:EventDispatcher():RemoveAll( self )

    return self
  end

  --- Subscribe to a DCS Event.
  -- @param #BASE self
  -- @param Core.Event#EVENTS EventID Event ID.
  -- @param #function EventFunction (Optional) The function to be called as EventFunction( self, EventData ) when the event occurs.
  -- If not given, the method named after the event is called, e.g. self:OnEventDead( EventData ).
  -- @return #BASE self
  function BASE:HandleEvent( EventID, EventFunction )

    self:EventDispatcher():OnEventGeneric( EventFunction, self, EventID )

    return self
  end

  --- UnSubscribe to a DCS event.
  -- @param #BASE self
  -- @param Core.Event#EVENTS EventID Event ID.
  -- @return #BASE
  function BASE:UnHandleEvent( EventID )

    self:EventDispatcher():RemoveEvent( self, EventID )

    return self
  end
  
  -- Event handling function prototypes - Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  
  --- Occurs whenever any unit in a mission fires a weapon. But not any machine gun or autocannon based weapon, those are handled by EVENT.ShootingStart.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- @function [parent=#BASE] OnEventShot
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs whenever an object is hit by a weapon.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit object the fired the weapon
  -- weapon: Weapon object that hit the target
  -- target: The Object that was hit. 
  -- @function [parent=#BASE] OnEventHit
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when an aircraft takes off from an airbase, farp, or ship.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit that tookoff
  -- place: Object from where the AI took-off from. Can be an Airbase Object, FARP, or Ships 
  -- @function [parent=#BASE] OnEventTakeoff
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when an aircraft lands at an airbase, farp or ship
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit that has landed
  -- place: Object that the unit landed on. Can be an Airbase Object, FARP, or Ships 
  -- @function [parent=#BASE] OnEventLand
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when any aircraft crashes into the ground and is completely destroyed.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit that has crashed 
  -- @function [parent=#BASE] OnEventCrash
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when a pilot ejects from an aircraft
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit that has ejected 
  -- @function [parent=#BASE] OnEventEjection
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when an aircraft connects with a tanker and begins taking on fuel.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit that is receiving fuel. 
  -- @function [parent=#BASE] OnEventRefueling
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when an object is dead.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit that is dead. 
  -- @function [parent=#BASE] OnEventDead
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when an Event for an object is triggered.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit that triggered the event. 
  -- @function [parent=#BASE] OnEvent
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when the pilot of an aircraft is killed. Can occur either if the player is alive and crashes or if a weapon kills the pilot without completely destroying the plane.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit that the pilot has died in. 
  -- @function [parent=#BASE] OnEventPilotDead
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when a ground unit captures either an airbase or a farp.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit that captured the base
  -- place: The airbase that was captured, can be a FARP or Airbase. When calling place:getCoalition() the faction will already be the new owning faction. 
  -- @function [parent=#BASE] OnEventBaseCaptured
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when a mission starts
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes. 
  -- @function [parent=#BASE] OnEventMissionStart
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when a mission ends
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- @function [parent=#BASE] OnEventMissionEnd
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when an aircraft is finished taking fuel.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit that was receiving fuel. 
  -- @function [parent=#BASE] OnEventRefuelingStop
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when any object is spawned into the mission.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit that was spawned 
  -- @function [parent=#BASE] OnEventBirth
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when any system fails on a human controlled aircraft.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit that had the failure 
  -- @function [parent=#BASE] OnEventHumanFailure
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when any aircraft starts its engines.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit that is starting its engines. 
  -- @function [parent=#BASE] OnEventEngineStartup
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when any aircraft shuts down its engines.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit that is stopping its engines. 
  -- @function [parent=#BASE] OnEventEngineShutdown
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when any player assumes direct control of a unit. Note - not multiplayer safe. Use PlayerEnterAircraft.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit that is being taken control of. 
  -- @function [parent=#BASE] OnEventPlayerEnterUnit
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when any player relieves control of a unit to the AI.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit that the player left. 
  -- @function [parent=#BASE] OnEventPlayerLeaveUnit
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when any unit begins firing a weapon that has a high rate of fire. Most common with aircraft cannons (GAU-8), autocannons, and machine guns.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit that is doing the shooting.
  -- target: The unit that is being targeted.
  -- @function [parent=#BASE] OnEventShootingStart
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when any unit stops firing its weapon. Event will always correspond with a shooting start event.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- initiator : The unit that was doing the shooting. 
  -- @function [parent=#BASE] OnEventShootingEnd
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when a new mark was added.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- MarkID: ID of the mark. 
  -- @function [parent=#BASE] OnEventMarkAdded
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when a mark was removed.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- MarkID: ID of the mark. 
  -- @function [parent=#BASE] OnEventMarkRemoved
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when a mark text was changed.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- MarkID: ID of the mark. 
  -- @function [parent=#BASE] OnEventMarkChange
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Unknown precisely what creates this event, likely tied into newer damage model. Will update this page when new information become available.
  --
  -- * initiator: The unit that had the failure.
  --
  -- @function [parent=#BASE] OnEventDetailedFailure
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when any modification to the "Score" as seen on the debrief menu would occur.
  -- There is no information on what values the score was changed to. Event is likely similar to player_comment in this regard.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- @function [parent=#BASE] OnEventScore
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs on the death of a unit. Contains more and different information. Similar to unit_lost it will occur for aircraft before the aircraft crash event occurs.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- 
  -- * initiator: The unit that killed the target
  -- * target: Target Object
  -- * weapon: Weapon Object
  --
  -- @function [parent=#BASE] OnEventKill
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when the game thinks an object is destroyed.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- 
  -- * initiator: The unit that is was destroyed.
  --
  -- @function [parent=#BASE] OnEventUnitLost
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs shortly after the landing animation of an ejected pilot touching the ground and standing up. Event does not occur if the pilot lands in the water and succumbs to Davy Jones' Locker.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- 
  -- * initiator: Static object representing the ejected pilot. Place : Aircraft that the pilot ejected from.
  -- * place: may not return as a valid object if the aircraft has crashed into the ground and no longer exists.
  -- * subplace: is always 0 for unknown reasons.
  --
  -- @function [parent=#BASE] OnEventLandingAfterEjection
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Paratrooper landing.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- @function [parent=#BASE] OnEventParatrooperLanding
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Discard chair after ejection.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- @function [parent=#BASE] OnEventDiscardChairAfterEjection
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Weapon add. Fires when entering a mission per pylon with the name of the weapon (double pylons not counted, infinite weapon reload not counted).
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- @function [parent=#BASE] OnEventWeaponAdd
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Trigger zone.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- @function [parent=#BASE] OnEventTriggerZone
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Landing quality mark. 
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- @function [parent=#BASE] OnEventLandingQualityMark
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- BDA.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- @function [parent=#BASE] OnEventBDA
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when a player enters a slot and takes control of an aircraft.
  -- Have a look at the class @{Core.Event#EVENT} as these are just the prototypes.
  -- **NOTE**: This is a workaround of a long standing DCS bug with the PLAYER_ENTER_UNIT event. 
  -- initiator : The unit that is being taken control of. 
  -- @function [parent=#BASE] OnEventPlayerEnterAircraft
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.

  --- Occurs when an option is changed for an AI group.
  -- The event identifies the initiating group, but does not provide the option ID or value.
  -- @function [parent=#BASE] OnEventGroupChangeOption
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.
  
  --- Occurs when a player creates a dynamic cargo object from the F8 ground crew menu.
  -- *** NOTE *** this is a workaround for DCS not creating these events as of Aug 2024.
  -- @function [parent=#BASE] OnEventNewDynamicCargo
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.
  
    --- Occurs when a player loads a dynamic cargo object with the F8 ground crew menu into a helo.
  -- *** NOTE *** this is a workaround for DCS not creating these events as of Aug 2024.
  -- @function [parent=#BASE] OnEventDynamicCargoLoaded
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.
  
  --- Occurs when a player unloads a dynamic cargo object with the F8 ground crew menu from a helo.
  -- *** NOTE *** this is a workaround for DCS not creating these events as of Aug 2024.
  -- @function [parent=#BASE] OnEventDynamicCargoUnloaded
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.
  
  --- Occurs when a dynamic cargo crate is removed.
  -- *** NOTE *** this is a workaround for DCS not creating these events as of Aug 2024.
  -- @function [parent=#BASE] OnEventDynamicCargoRemoved
  -- @param #BASE self
  -- @param Core.Event#EVENTDATA EventData The EventData structure.
  
end

--- Creation of a Birth Event.
-- @param #BASE self
-- @param DCS#Time EventTime The time stamp of the event.
-- @param DCS#Object Initiator The initiating object of the event.
-- @param #string IniUnitName The initiating unit name.
-- @param DCS#Airbase place (Optional) The airbase, FARP or ship where the object was born.
-- @param #number subplace (Optional) The subplace.
function BASE:CreateEventBirth( EventTime, Initiator, IniUnitName, place, subplace )
  self:F( { EventTime, Initiator, IniUnitName, place, subplace } )

  local Event = {
    id = world.event.S_EVENT_BIRTH,
    time = EventTime,
    initiator = Initiator,
    IniUnitName = IniUnitName,
    place = place,
    subplace = subplace,
  }

  world.onEvent( Event )
end

--- Creation of a Crash Event.
-- @param #BASE self
-- @param DCS#Time EventTime The time stamp of the event.
-- @param DCS#Object Initiator The initiating object of the event.
-- @param #number IniObjectCategory (Optional) The object category of the initiator.
function BASE:CreateEventCrash( EventTime, Initiator, IniObjectCategory )
  self:F( { EventTime, Initiator } )

  local Event = {
    id = world.event.S_EVENT_CRASH,
    time = EventTime,
    initiator = Initiator,
    IniObjectCategory = IniObjectCategory,
  }

  world.onEvent( Event )
end

--- Creation of a Unit Lost Event.
-- @param #BASE self
-- @param DCS#Time EventTime The time stamp of the event.
-- @param DCS#Object Initiator The initiating object of the event.
function BASE:CreateEventUnitLost(EventTime, Initiator)
  self:F( { EventTime, Initiator } )

  local Event = {
    id = world.event.S_EVENT_UNIT_LOST,
    time = EventTime,
    initiator = Initiator,
    }

  world.onEvent( Event )
end

--- Creation of a Dead Event.
-- @param #BASE self
-- @param DCS#Time EventTime The time stamp of the event.
-- @param DCS#Object Initiator The initiating object of the event.
-- @param #number IniObjectCategory (Optional) The object category of the initiator.
function BASE:CreateEventDead( EventTime, Initiator, IniObjectCategory )
  self:F( { EventTime, Initiator, IniObjectCategory } )

  local Event = {
    id = world.event.S_EVENT_DEAD,
    time = EventTime,
    initiator = Initiator,
    IniObjectCategory = IniObjectCategory,
    }

  world.onEvent( Event )
end

--- Creation of a Remove Unit Event.
-- @param #BASE self
-- @param DCS#Time EventTime The time stamp of the event.
-- @param DCS#Object Initiator The initiating object of the event.
function BASE:CreateEventRemoveUnit( EventTime, Initiator )
  self:F( { EventTime, Initiator } )

  local Event = {
    id = EVENTS.RemoveUnit,
    time = EventTime,
    initiator = Initiator,
  }

  world.onEvent( Event )
end

--- Creation of a Takeoff Event.
-- @param #BASE self
-- @param DCS#Time EventTime The time stamp of the event.
-- @param DCS#Object Initiator The initiating object of the event.
function BASE:CreateEventTakeoff( EventTime, Initiator )
  --self:F( { EventTime, Initiator } )

  local Event = {
    id = world.event.S_EVENT_TAKEOFF,
    time = EventTime,
    initiator = Initiator,
  }

  world.onEvent( Event )
end

  --- Creation of a `S_EVENT_PLAYER_ENTER_AIRCRAFT` event.
  -- @param #BASE self
  -- @param Wrapper.Unit#UNIT PlayerUnit The aircraft unit the player entered.
  function BASE:CreateEventPlayerEnterAircraft( PlayerUnit )
    self:F( { PlayerUnit } )
  
    local Event = {
      id = EVENTS.PlayerEnterAircraft,
      time = timer.getTime(),
      initiator = PlayerUnit:GetDCSObject()
      }
  
    world.onEvent(Event)
  end  

  --- Creation of a `S_EVENT_GROUP_CHANGE_OPTION` event.
  -- @param #BASE self
  -- @param DCS#Time EventTime The time stamp of the event.
  -- @param DCS#Group Initiator The initiating group of the event.
  function BASE:CreateEventGroupChangeOption( EventTime, Initiator )
    self:F( { EventTime, Initiator } )

    local Event = {
      id = EVENTS.GroupChangeOption,
      time = EventTime,
      initiator = Initiator,
    }

    world.onEvent( Event )
  end
  
  --- Creation of a S_EVENT_NEW_DYNAMIC_CARGO event.
  -- @param #BASE self
  -- @param Wrapper.DynamicCargo#DYNAMICCARGO DynamicCargo the dynamic cargo object
  function BASE:CreateEventNewDynamicCargo(DynamicCargo)
    self:F({DynamicCargo})
    local Event = {
      id = EVENTS.NewDynamicCargo,
      time = timer.getTime(),
      dynamiccargo = DynamicCargo,
      initiator = DynamicCargo:GetDCSObject(),
    }
    world.onEvent( Event )
  end
  
  --- Creation of a S_EVENT_DYNAMIC_CARGO_LOADED event.
  -- @param #BASE self
  -- @param Wrapper.DynamicCargo#DYNAMICCARGO DynamicCargo the dynamic cargo object
  function BASE:CreateEventDynamicCargoLoaded(DynamicCargo)
    self:F({DynamicCargo})
    local Event = {
      id = EVENTS.DynamicCargoLoaded,
      time = timer.getTime(),
      dynamiccargo = DynamicCargo,
      initiator = DynamicCargo:GetDCSObject(),
    }
    world.onEvent( Event )
  end
  
  --- Creation of a S_EVENT_DYNAMIC_CARGO_UNLOADED event.
  -- @param #BASE self
  -- @param Wrapper.DynamicCargo#DYNAMICCARGO DynamicCargo the dynamic cargo object
  function BASE:CreateEventDynamicCargoUnloaded(DynamicCargo)
    self:F({DynamicCargo})
    local Event = {
      id = EVENTS.DynamicCargoUnloaded,
      time = timer.getTime(),
      dynamiccargo = DynamicCargo,
      initiator = DynamicCargo:GetDCSObject(),
    }
    world.onEvent( Event )
  end
  
  --- Creation of a S_EVENT_DYNAMIC_CARGO_REMOVED event.
  -- @param #BASE self
  -- @param Wrapper.DynamicCargo#DYNAMICCARGO DynamicCargo the dynamic cargo object
  function BASE:CreateEventDynamicCargoRemoved(DynamicCargo)
    self:F({DynamicCargo})
    local Event = {
      id = EVENTS.DynamicCargoRemoved,
      time = timer.getTime(),
      dynamiccargo = DynamicCargo,
      initiator = DynamicCargo:GetDCSObject(),
    }
    world.onEvent( Event )
  end
                  
--- The main event handling function... This function captures all events generated for the class.
-- @param #BASE self
-- @param DCS#Event event
function BASE:onEvent( event )

  if self then

    for EventID, EventObject in pairs( self.Events ) do
      if EventObject.EventEnabled then

        if event.id == EventObject.Event then

          if self == EventObject.Self then

            if event.initiator and event.initiator:isExist() then
              event.IniUnitName = event.initiator:getName()
            end

            if event.target and event.target:isExist() then
              event.TgtUnitName = event.target:getName()
            end

          end

        end

      end
    end
  end
end

do -- Scheduling

  --- Schedule a function call once after a delay. The schedule starts immediately.
  -- The function is called without the object as first argument. Pass the object explicitly if needed, e.g. `self:ScheduleOnce( 5, MYCLASS.Stop, self )`.
  -- @param #BASE self
  -- @param #number Start Delay in seconds before the function is called.
  -- @param #function SchedulerFunction The function to be called. It receives the optional arguments given after it.
  -- @param ... (Optional) Arguments passed to the function.
  -- @return #string The Schedule ID of the planned schedule.
  function BASE:ScheduleOnce( Start, SchedulerFunction, ... )

    -- Object name.
    local ObjectName = self.ClassName .. self.ClassID

    -- Debug info.
    self:F3( { "ScheduleOnce: ", ObjectName, Start } )

    if not self.Scheduler then
      self.Scheduler = SCHEDULER:New( self )
    end

    -- NOTE: MasterObject (first parameter) needs to be nil or it will be the first argument passed to the SchedulerFunction!
    -- Trace level 4 points the scheduler trace info to the caller of this method.
    local ScheduleID = self.Scheduler:Schedule( nil, SchedulerFunction, { ... }, Start, nil, nil, nil, 4 )

    return ScheduleID
  end

  --- Schedule a repeated function call. The schedule starts immediately.
  -- The function is called without the object as first argument. Pass the object explicitly if needed.
  -- @param #BASE self
  -- @param #number Start Delay in seconds before the first call.
  -- @param #number Repeat Interval in seconds between the calls.
  -- @param #number RandomizeFactor Randomization factor between 0 and 1 to randomize the Repeat interval.
  -- @param #number Stop (Optional) Time limit in seconds from when the schedule starts. Omit it or use `0` for no time limit.
  -- The dispatcher checks the limit after each call, so a call that was already scheduled can run after the limit expires.
  -- @param #function SchedulerFunction The function to be called. It receives the optional arguments given after it.
  -- @param ... (Optional) Arguments passed to the function.
  -- @return #string The Schedule ID of the planned schedule.
  function BASE:ScheduleRepeat( Start, Repeat, RandomizeFactor, Stop, SchedulerFunction, ... )
    self:F2( { Start } )
    self:T3( { ... } )

    local ObjectName = "-"
    ObjectName = self.ClassName .. self.ClassID

    self:F3( { "ScheduleRepeat: ", ObjectName, Start, Repeat, RandomizeFactor, Stop } )

    if not self.Scheduler then
      self.Scheduler = SCHEDULER:New( self )
    end
    
    -- NOTE: MasterObject (first parameter) should(!) be nil as it will be the first argument passed to the SchedulerFunction!
    local ScheduleID = self.Scheduler:Schedule(
      nil, 
      SchedulerFunction,
      { ... },
      Start,
      Repeat,
      RandomizeFactor,
      Stop,
      4
    )
    
    return ScheduleID
  end

  --- Stops a schedule of the object, or all schedules of the object.
  -- Without Remove, a stopped schedule stays registered and keeps its function and arguments in memory.
  -- It can be restarted with `self.Scheduler:Start( SchedulerID )`.
  -- With Remove, the schedule is also released. Use this when the schedule is no longer needed.
  -- @param #BASE self
  -- @param #string SchedulerID (Optional) Schedule ID returned by @{#BASE.ScheduleOnce}() or @{#BASE.ScheduleRepeat}(). If nil, all schedules of the object are stopped.
  -- @param #boolean Remove (Optional) If true, the schedule is also released. With SchedulerID nil, all schedules of the object are released. Default false. See @{Core.Scheduler#SCHEDULER.Stop}().
  function BASE:ScheduleStop( SchedulerID, Remove )
    self:F3( { "ScheduleStop:", SchedulerID, Remove } )

    if self.Scheduler then
      self.Scheduler:Stop( SchedulerID, Remove )
    end
  end

end

--- Set a state or property of the Object given a Key and a Value.
-- The values are stored in the calling object, keyed by the class name and ID of the given Object.
-- They are not removed when the given Object is destroyed or garbage collected. Use @{#BASE.ClearState}() to remove a value.
-- @param #BASE self
-- @param Object The object the state is about. Its class name and ID are used as index.
-- @param Key The key that is used as a reference of the value. Note that the key can be a #string, but it can also be any other type!
-- @param Value The value to be stored.
-- @return The Value set. 
function BASE:SetState( Object, Key, Value )

  local ClassNameAndID = Object:GetClassNameAndID()

  self.States[ClassNameAndID] = self.States[ClassNameAndID] or {}
  self.States[ClassNameAndID][Key] = Value

  return self.States[ClassNameAndID][Key]
end

--- Get a Value given a Key from the Object.
-- The values are stored in the calling object, keyed by the class name and ID of the given Object.
-- They are not removed when the given Object is destroyed or garbage collected. Use @{#BASE.ClearState}() to remove a value.
-- @param #BASE self
-- @param Object The object the state is about.
-- @param Key The key that is used to retrieve the value. Note that the key can be a #string, but it can also be any other type!
-- @return The Value retrieved, or nil if no value is stored for the Key.
function BASE:GetState( Object, Key )

  local ClassNameAndID = Object:GetClassNameAndID()

  if self.States[ClassNameAndID] then
    return self.States[ClassNameAndID][Key]
  end

  return nil
end

--- Clear a state value that was set for an object.
-- @param #BASE self
-- @param Object The object the state is about.
-- @param StateName The key that should be cleared.
function BASE:ClearState( Object, StateName )

  local ClassNameAndID = Object:GetClassNameAndID()
  if self.States[ClassNameAndID] then
    self.States[ClassNameAndID][StateName] = nil
  end
end

--- Set one property of an object.
-- @param #BASE self
-- @param Key The key that is used as a reference of the value. Note that the key can be a #string, but it can also be any other type!
-- @param Value The value that is stored. Note that the value can be a #string, but it can also be any other type!
function BASE:SetProperty(Key,Value)
  self.Properties = self.Properties or {}
  self.Properties[Key] = Value
end
            
--- Get one property of an object by the key.
-- @param #BASE self
-- @param Key The key that is used as a reference of the value. Note that the key can be a #string, but it can also be any other type!
-- @return Value The value that is stored. Note that the value can be a #string, but it can also be any other type! Nil if not found.         
function BASE:GetProperty(Key)
  self.Properties = self.Properties or {}
  return self.Properties[Key]
end

--- Get all of the properties of an object in a table.
-- @param #BASE self
-- @return #table of values, indexed by keys.
function BASE:GetProperties()
  return self.Properties
end
            
-- Trace section

--- (Internal) Check whether a trace message of the object is selected.
-- Checks the debug library, the trace switch, the trace level and the class filter without a stack query.
-- Queries the stack only when the class has a method filter and is not selected as a whole.
-- @param #BASE self
-- @param #number Level Trace level of the message.
-- @param #number StackLevel Stack level of the traced function, as seen from the caller of this function.
-- @return #boolean `true` when the message is selected.
local function _TraceSelect( self, Level, StackLevel )

  if not ( BASE.Debug and _TraceOnOff and _TraceLevel >= Level ) then
    return false
  end

  local ClassName = self.ClassName
  if _TraceAll or _TraceClass[ClassName] then
    return true
  end

  local ClassMethods = _TraceClassMethod[ClassName]
  if not ClassMethods then
    return false
  end

  local DebugInfo = BASE.Debug.getinfo( StackLevel + 1, "nf" )
  if not DebugInfo then
    return false
  end

  -- A call by method or field name, such as obj:Method() or PARENT.Method( self ), is decided by the name.
  -- This also selects an explicit call of a parent implementation and keeps two names of the same function apart.
  local Name = DebugInfo.name
  local NameWhat = DebugInfo.namewhat
  if Name and Name ~= "?" and ( NameWhat == "method" or NameWhat == "field" or NameWhat == "global" ) then
    return ClassMethods.Method[Name] == true
  end

  -- An indirect call has no usable name, for example an FSM handler called as a tail call or via self[handler]().
  -- Then compare the function reference.
  if DebugInfo.func ~= nil then
    for Method in pairs( ClassMethods.Method ) do
      if self[Method] == DebugInfo.func then
        return true
      end
    end
  end

  return false
end

--- Set trace on.
-- @param #BASE self
-- @usage
-- -- Switch the tracing On
-- BASE:TraceOn()
function BASE:TraceOn()
  self:TraceOnOff( true )
end

--- Set trace off.
-- @param #BASE self
-- @usage
-- -- Switch the tracing Off
-- BASE:TraceOff()
function BASE:TraceOff()
  self:TraceOnOff( false )
end

--- Switch F and T tracing on or off. Tracing starts disabled in BASE.
-- The switch preserves the selected classes, methods and trace level.
-- @{#BASE.E}() and @{#BASE.I}() log independently of this switch.
-- @param #BASE self
-- @param #boolean TraceOnOff (Optional) Use `false` to disable tracing. Defaults to `true`.
-- @usage
--
--   -- Switch the tracing On
--   BASE:TraceOnOff( true )
--
--   -- Switch the tracing Off
--   BASE:TraceOnOff( false )
--
function BASE:TraceOnOff( TraceOnOff )
  if TraceOnOff == false then
    self:I( "Tracing in MOOSE is OFF" )
    _TraceOnOff = false
  else
    self:I( "Tracing in MOOSE is ON" )
    _TraceOnOff = true
  end
end

--- Check whether tracing is enabled for the object or for a message at the calling method.
-- Without `Level`, the check uses the debug library, global switch and class selection, including any method filter for that class.
-- With `Level`, it applies the same level and method filter as an F or T call at that point. Use it before building expensive trace arguments.
-- @param #BASE self
-- @param #number|#string Level (Optional) Trace level 1, 2 or 3 of the message. Numeric strings are accepted.
-- @return #boolean `true` when tracing is enabled for the object, or with `Level` when the message would be written.
-- @usage
--   if self:IsTrace( 2 ) then
--     self:T2( string.format( "Event %s delayed by %.3f sec", EventName, DelaySeconds ) )
--   end
function BASE:IsTrace( Level )

  if Level == nil then
    return ( BASE.Debug and _TraceOnOff and ( _TraceAll or _TraceClass[self.ClassName] or _TraceClassMethod[self.ClassName] ) ) and true or false
  end

  local Selected = _TraceSelect( self, tonumber( Level ) or 1, 2 )
  return Selected
end

--- Set the highest trace level. F and T messages up to this level are eligible for logging.
-- @param #BASE self
-- @param #number|#string Level (Optional) Trace level 1, 2 or 3. Numeric strings are accepted. Defaults to `1`.
function BASE:TraceLevel( Level )
  _TraceLevel = tonumber( Level ) or 1
  self:I( "Tracing level " .. _TraceLevel )
end

--- Select all classes and methods while BASE tracing is enabled.
-- Turning off this filter leaves the explicit class and method filters in effect.
-- @param #BASE self
-- @param #boolean TraceAll (Optional) Pass false to use only the explicit filters. Defaults to true.
function BASE:TraceAll( TraceAll )

  if TraceAll == false then
    _TraceAll = false
  else
    _TraceAll = true
  end

  if _TraceAll then
    self:I( "Tracing all methods in MOOSE " )
  else
    self:I( "Switched off tracing all methods in MOOSE" )
  end
end

--- Set tracing for all methods of a class. Tracing must also be switched on with @{#BASE.TraceOn}().
-- The filter compares the class name of the object, so objects of derived classes are not included.
-- @param #BASE self
-- @param #string Class Class name.
function BASE:TraceClass( Class )
  if Class == nil then
    self:E( "TraceClass needs a class name" )
    return
  end
  _TraceClass[Class] = true
  self:I( "Tracing class " .. tostring( Class ) )
end

--- Set tracing for a specific method of a class. Tracing must also be switched on with @{#BASE.TraceOn}().
-- A named call matches the name used at the call site. This distinguishes aliases and allows an explicit call to a parent implementation.
-- For an indirect call, such as an FSM handler, the filter compares the running function with `self[Method]`.
-- Trace calls in local functions within the method are not selected.
-- @param #BASE self
-- @param #string Class Exact class name of the object.
-- @param #string Method Name of the method to select.
function BASE:TraceClassMethod( Class, Method )
  if Class == nil or Method == nil then
    self:E( "TraceClassMethod needs a class name and a method name" )
    return
  end
  _TraceClassMethod[Class] = _TraceClassMethod[Class] or { Method = {} }
  _TraceClassMethod[Class].Method[Method] = true
  self:I( "Tracing method " .. tostring( Method ) .. " of class " .. tostring( Class ) )
end

--- (Internal) Cut a text after at most the given number of bytes, at the start of a UTF-8 character.
-- A character whose byte sequence would be cut is left out completely.
-- @param #string Text The text.
-- @param #number Length Maximum length in bytes.
-- @return #string The text, cut if it is longer.
local function _TraceCut( Text, Length )
  if #Text <= Length then
    return Text
  end
  -- Bytes 0x80 to 0xBF continue a UTF-8 character. Cut before the character they belong to.
  while Length > 0 do
    local Byte = string.byte( Text, Length + 1 )
    if Byte < 0x80 or Byte > 0xBF then
      break
    end
    Length = Length - 1
  end
  return string.sub( Text, 1, Length )
end

--- (Internal) Compare two table keys for the trace output. Numbers come first, then strings, then other types.
-- @param a First key.
-- @param b Second key.
-- @return #boolean `true` when `a` comes before `b`.
local function _TraceKeyLess( a, b )
  local TypeA, TypeB = type( a ), type( b )
  if TypeA ~= TypeB then
    if TypeA == "number" or TypeB == "number" then
      return TypeA == "number"
    end
    return TypeA < TypeB
  end
  if TypeA == "number" or TypeA == "string" then
    return a < b
  end
  return tostring( a ) < tostring( b )
end

--- (Internal) Escape control characters, quotes and backslashes of a string inside a table, so the log entry stays readable and on one line.
-- @param #string Text The string.
-- @return #string Escaped string.
local _TraceEscapes = { ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t", ['"'] = '\\"', ["\\"] = "\\\\" }
local function _TraceEscape( Text )
  return ( string.gsub( Text, '[%c"\\]', function( Char )
    return _TraceEscapes[Char] or string.format( "\\%03d", string.byte( Char ) )
  end ) )
end

-- Instance fields that hold the name of a MOOSE object, in the order they are checked.
local _TraceObjectNameFields = { "ObjectName", "GroupName", "UnitName", "ControllableName", "PositionableName", "ZoneName", "AirbaseName", "IdentifiableName" }

--- (Internal) Append a value to the trace output. Stops when the output reaches the maximum length.
-- @param Value The value.
-- @param #number Depth Depth of the value. The arguments have depth 1.
-- @param #table Output Output with the fields Parts (#table), Length (#number), Seen (#table) and Full (#boolean).
local function _TraceAppend( Value, Depth, Output )

  -- Each part is cut to the remaining length before it is added.
  local function Add( Text )
    if not Output.Full then
      local Remaining = _TraceMaxLength - Output.Length
      if #Text >= Remaining then
        Text = _TraceCut( Text, Remaining )
        Output.Full = true
      end
      Output.Parts[#Output.Parts + 1] = Text
      Output.Length = Output.Length + #Text
    end
  end

  local ValueType = type( Value )

  if ValueType == "string" then
    -- Only the part that can still be written is escaped.
    Add( '"' .. _TraceEscape( _TraceCut( Value, _TraceMaxLength ) ) .. '"' )

  elseif ValueType ~= "table" then
    Add( tostring( Value ) )

  elseif rawget( Value, "ClassName" ) and type( Value.ClassID ) == "number" and type( Value.GetClassNameAndID ) == "function" then
    -- MOOSE objects can be large and refer to each other. Show only class name, ID and the name of the object, if it has one.
    local Text = "<" .. tostring( Value.ClassName ) .. "#" .. Value.ClassID
    for _, Field in ipairs( _TraceObjectNameFields ) do
      local Name = rawget( Value, Field )
      if type( Name ) == "string" then
        Text = Text .. ' name="' .. _TraceEscape( Name ) .. '"'
        break
      end
    end
    Add( Text .. ">" )

  elseif Output.Seen[Value] then
    Add( "<cycle>" )

  elseif Depth > _TraceMaxDepth then
    Add( "{...}" )

  else
    Output.Seen[Value] = true

    local Keys = {}
    for Key in pairs( Value ) do
      Keys[#Keys + 1] = Key
    end
    table.sort( Keys, _TraceKeyLess )

    Add( "{ " )
    for Index, Key in ipairs( Keys ) do
      if Output.Full then
        break
      end
      if Index > 1 then
        Add( ", " )
      end
      if type( Key ) == "string" and Key:match( "^[%a_][%w_]*$" ) then
        Add( Key .. " = " )
      elseif type( Key ) == "string" then
        Add( '["' .. _TraceEscape( Key ) .. '"] = ' )
      else
        Add( "[" .. tostring( Key ) .. "] = " )
      end
      _TraceAppend( Value[Key], Depth + 1, Output )
    end
    Add( #Keys > 0 and " }" or "}" )

    -- Only tables in the current path are cycles. A table referenced twice is shown twice.
    Output.Seen[Value] = nil
  end
end

--- (Internal) Serialize the arguments of a trace or log message to one text.
-- Plain text keeps spaces and line breaks. Tables use sorted keys, escaped strings and a maximum depth of four levels.
-- MOOSE objects are shown with their class, ID and any available object name.
-- The body is limited to 4000 bytes at a UTF-8 character boundary. The truncation marker is appended when a table reaches
-- the limit or plain text exceeds it.
-- @param #BASE self
-- @param Arguments A #table or any field.
-- @return #string Text. Empty for `nil`.
function BASE:_Serialize( Arguments )

  if Arguments == nil then
    return ""
  elseif type( Arguments ) == "string" then
    if #Arguments > _TraceMaxLength then
      return _TraceCut( Arguments, _TraceMaxLength ) .. " ..."
    end
    return Arguments
  end

  local Output = { Parts = {}, Length = 0, Seen = {}, Full = false }
  _TraceAppend( Arguments, 1, Output )

  local Text = table.concat( Output.Parts )
  if Output.Full then
    Text = Text .. " ..."
  end

  return Text
end

--- (Internal) Write a trace or log message in the format `[T2] CLASS#ID.Function [L123 <- Caller:L45] | Message`.
-- Unknown names and lines are written as `?`. The caller name is left out when the caller has none.
-- @param #BASE self
-- @param #string Kind Kind and level of the message, for example `F`, `T2`, `E` or `I`.
-- @param Arguments A #table or any field.
-- @param #table DebugInfoCurrent (Optional) Debug info of the traced function with the fields name and currentline.
-- @param #table DebugInfoFrom (Optional) Debug info of its caller with the fields name and currentline.
local function _TraceWrite( self, Kind, Arguments, DebugInfoCurrent, DebugInfoFrom )

  local function Line( DebugInfo )
    local LineNumber = DebugInfo and DebugInfo.currentline
    if LineNumber and LineNumber > 0 then
      return "L" .. LineNumber
    end
    return "L?"
  end

  local function Name( DebugInfo )
    local FunctionName = DebugInfo and DebugInfo.name
    if FunctionName and FunctionName ~= "" then
      return FunctionName
    end
  end

  local Function = Name( DebugInfoCurrent ) or "?"
  local Caller = Line( DebugInfoFrom )
  if Name( DebugInfoFrom ) then
    Caller = Name( DebugInfoFrom ) .. ":" .. Caller
  end

  env.info( string.format( "[%s] %s#%s.%s [%s <- %s] | %s", Kind, tostring( self.ClassName ), tostring( self.ClassID ), Function, Line( DebugInfoCurrent ), Caller, BASE:_Serialize( Arguments ) ) )
end

--- (Internal) Write a function call trace. F, F2 and F3 check the trace switch, level and filters before.
-- @param #BASE self
-- @param Arguments A #table or any field.
-- @param #table DebugInfoCurrent (Optional) Debug info of the traced function with the fields name and currentline. Defaults to the calling function.
-- @param #table DebugInfoFrom (Optional) Debug info of the caller of the traced function with the fields name and currentline.
-- @param #number Level (Optional) Trace level shown in the message. Defaults to `1`.
function BASE:_F( Arguments, DebugInfoCurrent, DebugInfoFrom, Level )

  if not BASE.Debug then
    return
  end

  DebugInfoCurrent = DebugInfoCurrent or BASE.Debug.getinfo( 2, "nl" )
  DebugInfoFrom = DebugInfoFrom or BASE.Debug.getinfo( 3, "nl" )

  _TraceWrite( self, ( Level or 1 ) > 1 and "F" .. Level or "F", Arguments, DebugInfoCurrent, DebugInfoFrom )
end

--- Trace a function call. Must be at the beginning of the function logic.
-- @param #BASE self
-- @param Arguments A #table or any field.
function BASE:F( Arguments )

  -- The switch is checked first, so a disabled trace costs as little as possible.
  if _TraceOnOff and _TraceSelect( self, 1, 2 ) then
    self:_F( Arguments, BASE.Debug.getinfo( 2, "nl" ), BASE.Debug.getinfo( 3, "nl" ) )
  end
end

--- Trace a function call level 2. Must be at the beginning of the function logic.
-- @param #BASE self
-- @param Arguments A #table or any field.
function BASE:F2( Arguments )

  -- The switch is checked first, so a disabled trace costs as little as possible.
  if _TraceOnOff and _TraceSelect( self, 2, 2 ) then
    self:_F( Arguments, BASE.Debug.getinfo( 2, "nl" ), BASE.Debug.getinfo( 3, "nl" ), 2 )
  end
end

--- Trace a function call level 3. Must be at the beginning of the function logic.
-- @param #BASE self
-- @param Arguments A #table or any field.
function BASE:F3( Arguments )

  -- The switch is checked first, so a disabled trace costs as little as possible.
  if _TraceOnOff and _TraceSelect( self, 3, 2 ) then
    self:_F( Arguments, BASE.Debug.getinfo( 2, "nl" ), BASE.Debug.getinfo( 3, "nl" ), 3 )
  end
end

--- (Internal) Write a function logic trace. T, T2 and T3 check the trace switch, level and filters before.
-- @param #BASE self
-- @param Arguments A #table or any field.
-- @param #table DebugInfoCurrent (Optional) Debug info of the traced function with the fields name and currentline. Defaults to the calling function.
-- @param #table DebugInfoFrom (Optional) Debug info of the caller of the traced function with the fields name and currentline.
-- @param #number Level (Optional) Trace level shown in the message. Defaults to `1`.
function BASE:_T( Arguments, DebugInfoCurrent, DebugInfoFrom, Level )

  if not BASE.Debug then
    return
  end

  DebugInfoCurrent = DebugInfoCurrent or BASE.Debug.getinfo( 2, "nl" )
  DebugInfoFrom = DebugInfoFrom or BASE.Debug.getinfo( 3, "nl" )

  _TraceWrite( self, ( Level or 1 ) > 1 and "T" .. Level or "T", Arguments, DebugInfoCurrent, DebugInfoFrom )
end

--- Trace a function logic level 1. Can be anywhere within the function logic.
-- @param #BASE self
-- @param Arguments A #table or any field.
function BASE:T( Arguments )

  -- The switch is checked first, so a disabled trace costs as little as possible.
  if _TraceOnOff and _TraceSelect( self, 1, 2 ) then
    self:_T( Arguments, BASE.Debug.getinfo( 2, "nl" ), BASE.Debug.getinfo( 3, "nl" ) )
  end
end

--- Trace a function logic level 2. Can be anywhere within the function logic.
-- @param #BASE self
-- @param Arguments A #table or any field.
function BASE:T2( Arguments )

  -- The switch is checked first, so a disabled trace costs as little as possible.
  if _TraceOnOff and _TraceSelect( self, 2, 2 ) then
    self:_T( Arguments, BASE.Debug.getinfo( 2, "nl" ), BASE.Debug.getinfo( 3, "nl" ), 2 )
  end
end

--- Trace a function logic level 3. Can be anywhere within the function logic.
-- @param #BASE self
-- @param Arguments A #table or any field.
function BASE:T3( Arguments )

  -- The switch is checked first, so a disabled trace costs as little as possible.
  if _TraceOnOff and _TraceSelect( self, 3, 2 ) then
    self:_T( Arguments, BASE.Debug.getinfo( 2, "nl" ), BASE.Debug.getinfo( 3, "nl" ), 3 )
  end
end

--- Log an error or warning with an `[E]` prefix, independently of BASE tracing.
-- Without the Lua debug library, the function name and lines are written as `?`.
-- @param #BASE self
-- @param Arguments A #table or any field.
function BASE:E( Arguments )

  local DebugInfoCurrent, DebugInfoFrom
  if BASE.Debug then
    DebugInfoCurrent = BASE.Debug.getinfo( 2, "nl" )
    DebugInfoFrom = BASE.Debug.getinfo( 3, "nl" )
  end

  _TraceWrite( self, "E", Arguments, DebugInfoCurrent, DebugInfoFrom )
end

--- Log an informational message with an `[I]` prefix, independently of BASE tracing.
-- Without the Lua debug library, the function name and lines are written as `?`.
-- @param #BASE self
-- @param Arguments A #table or any field.
function BASE:I( Arguments )

  local DebugInfoCurrent, DebugInfoFrom
  if BASE.Debug then
    DebugInfoCurrent = BASE.Debug.getinfo( 2, "nl" )
    DebugInfoFrom = BASE.Debug.getinfo( 3, "nl" )
  end

  _TraceWrite( self, "I", Arguments, DebugInfoCurrent, DebugInfoFrom )
end
