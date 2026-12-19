--- **Core** - Models DCS event dispatching using a publish-subscribe model.
--
-- ===
--
-- ## Features:
--
--   * Capture DCS events and dispatch them to the subscribed objects.
--   * Generate DCS events to the subscribed objects from within the code.
--
-- ===
--
-- # Event Handling Overview
--
-- ![Objects](..\Presentations\EVENT\Dia2.JPG)
--
-- Within a running mission, various DCS events occur. Units are dynamically created, crash, die, shoot stuff, get hit etc.
-- This module provides a mechanism to dispatch those events occurring within your running mission, to the different objects orchestrating your mission.
--
-- ![Objects](..\Presentations\EVENT\Dia3.JPG)
--
-- Objects can subscribe to different events. The Event dispatcher will publish the received DCS events to the subscribed MOOSE objects, in a specified order.
-- In this way, the subscribed MOOSE objects are kept in sync with your evolving running mission.
--
-- ## 1. Event Dispatching
--
-- ![Objects](..\Presentations\EVENT\Dia4.JPG)
--
-- The _EVENTDISPATCHER object is automatically created within MOOSE,
-- and handles the dispatching of DCS Events occurring
-- in the simulator to the subscribed objects
-- in the correct processing order.
--
-- ![Objects](..\Presentations\EVENT\Dia5.JPG)
--
-- The _EVENTDISPATCHER processes the subscribed objects by their event priority (see @{Core.Base#BASE.SetEventPriority}).
-- Priorities run from 1 to 10. The default is 5. Objects with the same priority are processed in no particular order.
-- MOOSE classes use the following priorities by default.
--
--  * 1: The `_DATABASE` object (an instance of @{Core.Database#DATABASE}).
--  * 2: Classes derived from @{Core.Set#SET_BASE}.
--  * 3: UNIT objects (@{Wrapper.Unit#UNIT.HandleEvent}).
--  * 4: GROUP objects (@{Wrapper.Group#GROUP.HandleEvent}).
--  * 5: SPAWN and other objects using the default priority.
--  * 6: CLIENTMENUMANAGER.
--
-- ![Objects](..\Presentations\EVENT\Dia6.JPG)
--
-- For most DCS events, the priorities are processed from 1 to 10.
--
-- ![Objects](..\Presentations\EVENT\Dia7.JPG)
--
-- For the events Crash, Dead, PlayerLeaveUnit and RemoveUnit, the order is reversed (10 to 1). This is due to the fact that objects need to be **erased** instead of added,
-- so the _DATABASE is updated last.
--
-- A new priority set with @{Core.Base#BASE.SetEventPriority}() applies to subscriptions made after it is set.
-- Subscribing again to the same event moves the subscription to the new priority. An object is subscribed only once per event.
--
-- # 2. Event Handling
--
-- ![Objects](..\Presentations\EVENT\Dia8.JPG)
--
-- The actual event subscribing and handling is not facilitated through the _EVENTDISPATCHER, but it is done through the @{Core.Base#BASE} class, @{Wrapper.Unit#UNIT} class and @{Wrapper.Group#GROUP} class.
-- The _EVENTDISPATCHER is a component that is quietly working in the background of MOOSE.
--
-- ![Objects](..\Presentations\EVENT\Dia9.JPG)
--
-- The BASE class provides methods to catch DCS Events. These are events that are triggered from within the DCS simulator,
-- and handled through lua scripting. MOOSE provides an encapsulation to handle these events more efficiently.
--
-- ## 2.1. Subscribe to / Unsubscribe from DCS Events.
--
-- At first, the mission designer will need to **Subscribe** to a specific DCS event for the class.
-- So, when the DCS event occurs, the class will be notified of that event.
-- There are two functions which you use to subscribe to or unsubscribe from an event.
--
--   * @{Core.Base#BASE.HandleEvent}(): Subscribe to a DCS Event.
--   * @{Core.Base#BASE.UnHandleEvent}(): Unsubscribe from a DCS Event.
--
-- UNIT and GROUP subscriptions match the unit or group name on the side selected for the event.
-- For most events with a selected side, this is the initiator. For `EVENTS.Hit`, it is the target.
-- Events such as `EVENTS.NewZone` and `EVENTS.MissionStart` use generic subscriptions.
-- A generic subscription receives the subscribed event regardless of the objects involved.
--
-- Further unsubscribe methods are @{Core.Base#BASE.EventRemoveAll}() (all events of an object),
-- @{Wrapper.Unit#UNIT.UnHandleEvent}() and @{Wrapper.Group#GROUP.UnHandleEvent}().
--
-- Mission scripts can use an @{#EVENTHANDLER} for subscriptions independent of a specific unit or group.
--
-- **Changing subscriptions from a handler**
-- New subscriptions and subscriptions moved to another priority receive subsequent events. Removing a subscription
-- skips its pending callback for the current event. Calling `HandleEvent()` again at the same priority updates an
-- existing callback in place, including a callback still pending for the current event.
--
-- **Dead units and respawn**
-- If the dispatcher encounters a UNIT that is no longer alive while processing one of its subscribed events, it sets
-- that subscription aside. `PlayerEnterUnit`, `Crash`, `Dead`, `RemoveUnit` and `UnitLost` can still be dispatched to it.
-- @{Wrapper.Group#GROUP.ResetEvents}() and @{Wrapper.Unit#UNIT.ResetEvents}() restore saved subscriptions for the same
-- UNIT wrapper. When a `Birth` resolves to that wrapper, the dispatcher restores its subscriptions before dispatching
-- `Birth` itself.
-- Subscriptions removed with UnHandleEvent() or EventRemoveAll() are not restored.
--
-- ## 2.2 Event Handling of DCS Events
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
--        self:I( "Dead: " .. EventData.IniUnitName )
--      end
--
--      --- This function is an Event Handling function that will be called when Tank2 is Dead.
--      -- @param Wrapper.Unit#UNIT self
--      -- @param Core.Event#EVENTDATA EventData
--      function Tank2:OnEventDead( EventData )
--
--        self:I( "Dead: " .. EventData.IniUnitName )
--      end
--
-- Instead of an OnEvent method, a function can be passed to HandleEvent(). It is called with the object and the EVENTDATA:
--
--      Tank1:HandleEvent( EVENTS.Dead, function( self, EventData )
--        self:I( "Dead: " .. EventData.IniUnitName )
--      end )
--
-- A GROUP handler receives any arguments supplied to @{Wrapper.Group#GROUP.HandleEvent}() after `EventData`, including `nil` values.
--
-- A Lua error in an event handler is caught and written to dcs.log. The other handlers of the event are still called.
-- After the MissionEnd event, no further events are processed.
--
-- ## 2.3 Event Handling methods that are automatically called upon subscribed DCS events.
--
-- ![Objects](..\Presentations\EVENT\Dia10.JPG)
--
-- Default callback names start with `OnEvent` followed by the `EVENTS` name. For example, `EVENTS.Birth` calls `OnEventBirth`,
-- `EVENTS.UnitTaskComplete` calls `OnEventUnitTaskComplete`, and `EVENTS.GroupChangeOption` calls `OnEventGroupChangeOption`.
-- Always ensure that your event handling methods align with the events being subscribed to, or nothing will be executed.
--
-- # 3. EVENTS type
--
-- The `EVENTS` structure contains the names of the DCS and MOOSE events supported by the dispatcher. Subscribe with
-- @{Core.Base#BASE.HandleEvent}() method.
--
-- MOOSE generates `NewZone`, `DeleteZone`, `NewZoneGoal`, `DeleteZoneGoal`, `RemoveUnit`, `PlayerEnterAircraft`,
-- `NewDynamicCargo`, `DynamicCargoLoaded`, `DynamicCargoUnloaded` and `DynamicCargoRemoved`.
-- Some native event constants use `-1` when their IDs are unavailable in the running DCS build.
--
-- # 4. EVENTDATA type
--
-- The dispatcher passes an @{Core.Event#EVENTDATA} table to each handler. Available fields depend on the event,
-- the objects involved and the data DCS provides. Check optional fields before using them.
-- There are basically 4 main categories of information stored in the EVENTDATA structure:
--
--    * Initiator Unit data: Several fields documenting the initiator unit related to the event.
--    * Target Unit data: Several fields documenting the target unit related to the event.
--    * Weapon data: Certain events populate weapon information.
--    * Place data: Certain events populate place information.
--
--      --- This function is an Event Handling function that will be called when Tank1 is Dead.
--      -- EventData is an EVENTDATA structure.
--      -- The name identifies the destroyed unit even when its current position is unavailable.
--      -- @param Wrapper.Unit#UNIT self
--      -- @param Core.Event#EVENTDATA EventData
--      function Tank1:OnEventDead( EventData )
--
--        self:I( "Dead: " .. EventData.IniUnitName )
--      end
--
--
-- Find below an overview which events populate which information categories:
--
-- ![Objects](..\Presentations\EVENT\Dia14.JPG)
--
-- **IMPORTANT NOTE:** Some events can involve not just UNIT objects, but also STATIC objects!!!
-- In that case the initiator or target unit fields will refer to a STATIC object!
-- In case a STATIC object is involved, the documentation indicates which fields will and won't be populated.
-- The fields **IniObjectCategory** and **TgtObjectCategory** contain the indicator which **kind of object is involved** in the event.
-- You can use the enumerator **Object.Category.UNIT** and **Object.Category.STATIC** to check on IniObjectCategory and TgtObjectCategory.
-- Example code snippet:
--
--      if Event.IniObjectCategory == Object.Category.UNIT then
--       ...
--      end
--      if Event.IniObjectCategory == Object.Category.STATIC then
--       ...
--      end
--
-- When a static object is involved in the event, the Group and Player fields won't be populated.
--
-- ===
--
-- ### Author: **FlightControl**
-- ### Contributions:
--
-- ===
--
-- @module Core.Event
-- @image Core_Event.JPG


---
-- @type EVENT
-- @field #EVENT.Events Events The subscriptions.
-- @field #table EventsDead Subscriptions of objects that were not alive anymore, kept for @{#EVENT.Reset}().
-- @field #boolean MissionEnd True after the MissionEnd event. No further events are processed.
-- @field #boolean CreateMarkCoordinateOnEvent If true, mark events get a COORDINATE in EVENTDATA.MarkCoordinate (default false).
-- @extends Core.Base#BASE

--- The EVENT class
-- @field #EVENT
EVENT = {
  ClassName = "EVENT",
  ClassID = 0,
  MissionEnd = false,
  CreateMarkCoordinateOnEvent = false,
}

world.event.S_EVENT_NEW_ZONE = world.event.S_EVENT_MAX + 1000
world.event.S_EVENT_DELETE_ZONE = world.event.S_EVENT_MAX + 1001
world.event.S_EVENT_NEW_ZONE_GOAL = world.event.S_EVENT_MAX + 1002
world.event.S_EVENT_DELETE_ZONE_GOAL = world.event.S_EVENT_MAX + 1003
world.event.S_EVENT_REMOVE_UNIT = world.event.S_EVENT_MAX + 1004
world.event.S_EVENT_PLAYER_ENTER_AIRCRAFT = world.event.S_EVENT_MAX + 1005
-- dynamic cargo
world.event.S_EVENT_NEW_DYNAMIC_CARGO = world.event.S_EVENT_MAX + 1006
world.event.S_EVENT_DYNAMIC_CARGO_LOADED = world.event.S_EVENT_MAX + 1007
world.event.S_EVENT_DYNAMIC_CARGO_UNLOADED = world.event.S_EVENT_MAX + 1008
world.event.S_EVENT_DYNAMIC_CARGO_REMOVED = world.event.S_EVENT_MAX + 1009


--- The different types of events supported by MOOSE.
-- Use this structure to subscribe to events using the @{Core.Base#BASE.HandleEvent}() method.
-- @type EVENTS
EVENTS = {
  Shot =              world.event.S_EVENT_SHOT,
  Hit =               world.event.S_EVENT_HIT,
  Takeoff =           world.event.S_EVENT_TAKEOFF,
  Land =              world.event.S_EVENT_LAND,
  Crash =             world.event.S_EVENT_CRASH,
  Ejection =          world.event.S_EVENT_EJECTION,
  Refueling =         world.event.S_EVENT_REFUELING,
  Dead =              world.event.S_EVENT_DEAD,
  PilotDead =         world.event.S_EVENT_PILOT_DEAD,
  BaseCaptured =      world.event.S_EVENT_BASE_CAPTURED,
  MissionStart =      world.event.S_EVENT_MISSION_START,
  MissionEnd =        world.event.S_EVENT_MISSION_END,
  TookControl =       world.event.S_EVENT_TOOK_CONTROL,
  RefuelingStop =     world.event.S_EVENT_REFUELING_STOP,
  Birth =             world.event.S_EVENT_BIRTH,
  HumanFailure =      world.event.S_EVENT_HUMAN_FAILURE,
  EngineStartup =     world.event.S_EVENT_ENGINE_STARTUP,
  EngineShutdown =    world.event.S_EVENT_ENGINE_SHUTDOWN,
  PlayerEnterUnit =   world.event.S_EVENT_PLAYER_ENTER_UNIT,
  PlayerLeaveUnit =   world.event.S_EVENT_PLAYER_LEAVE_UNIT,
  PlayerComment =     world.event.S_EVENT_PLAYER_COMMENT,
  ShootingStart =     world.event.S_EVENT_SHOOTING_START,
  ShootingEnd =       world.event.S_EVENT_SHOOTING_END,
  -- Added with DCS 2.5.1
  MarkAdded =         world.event.S_EVENT_MARK_ADDED,
  MarkChange =        world.event.S_EVENT_MARK_CHANGE,
  MarkRemoved =       world.event.S_EVENT_MARK_REMOVED,
  -- Moose Events
  NewZone =           world.event.S_EVENT_NEW_ZONE,
  DeleteZone =        world.event.S_EVENT_DELETE_ZONE,
  NewZoneGoal =       world.event.S_EVENT_NEW_ZONE_GOAL,
  DeleteZoneGoal =    world.event.S_EVENT_DELETE_ZONE_GOAL,
  RemoveUnit =        world.event.S_EVENT_REMOVE_UNIT,
  PlayerEnterAircraft = world.event.S_EVENT_PLAYER_ENTER_AIRCRAFT,
  -- Added with DCS 2.5.6
  DetailedFailure           = world.event.S_EVENT_DETAILED_FAILURE or -1,  --We set this to -1 for backward compatibility to DCS 2.5.5 and earlier
  Kill                      = world.event.S_EVENT_KILL or -1,
  Score                     = world.event.S_EVENT_SCORE or -1,
  UnitLost                  = world.event.S_EVENT_UNIT_LOST or -1,
  LandingAfterEjection      = world.event.S_EVENT_LANDING_AFTER_EJECTION or -1,
  -- Added with DCS 2.7.0
  ParatrooperLanding        = world.event.S_EVENT_PARATROOPER_LENDING or -1,
  DiscardChairAfterEjection = world.event.S_EVENT_DISCARD_CHAIR_AFTER_EJECTION or -1,
  WeaponAdd                 = world.event.S_EVENT_WEAPON_ADD or -1,
  TriggerZone               = world.event.S_EVENT_TRIGGER_ZONE or -1,
  LandingQualityMark        = world.event.S_EVENT_LANDING_QUALITY_MARK or -1,
  BDA                       = world.event.S_EVENT_BDA or -1,
  -- Added with DCS 2.8.0
  AIAbortMission            = world.event.S_EVENT_AI_ABORT_MISSION or -1,
  DayNight                  = world.event.S_EVENT_DAYNIGHT or -1,
  FlightTime                = world.event.S_EVENT_FLIGHT_TIME or -1,
  SelfKillPilot             = world.event.S_EVENT_PLAYER_SELF_KILL_PILOT or -1,
  PlayerCaptureAirfield     = world.event.S_EVENT_PLAYER_CAPTURE_AIRFIELD or -1, 
  EmergencyLanding          = world.event.S_EVENT_EMERGENCY_LANDING or -1,
  UnitCreateTask            = world.event.S_EVENT_UNIT_CREATE_TASK or -1,
  UnitDeleteTask            = world.event.S_EVENT_UNIT_DELETE_TASK or -1,
  SimulationStart           = world.event.S_EVENT_SIMULATION_START or -1,
  WeaponRearm               = world.event.S_EVENT_WEAPON_REARM or -1,
  WeaponDrop                = world.event.S_EVENT_WEAPON_DROP or -1,
  -- Added with DCS 2.9.x
  --UnitTaskTimeout           = world.event.S_EVENT_UNIT_TASK_TIMEOUT or -1,
  UnitTaskComplete          = world.event.S_EVENT_UNIT_TASK_COMPLETE or -1,
  UnitTaskStage             = world.event.S_EVENT_UNIT_TASK_STAGE or -1,
  --MacSubtaskScore           = world.event.S_EVENT_MAC_SUBTASK_SCORE or -1, 
  MacExtraScore             = world.event.S_EVENT_MAC_EXTRA_SCORE or -1,
  MissionRestart            = world.event.S_EVENT_MISSION_RESTART or -1,
  MissionWinner             = world.event.S_EVENT_MISSION_WINNER or -1, 
  RunwayTakeoff             = world.event.S_EVENT_RUNWAY_TAKEOFF or -1, 
  RunwayTouch               = world.event.S_EVENT_RUNWAY_TOUCH or -1,
  MacLMSRestart             = world.event.S_EVENT_MAC_LMS_RESTART or -1,
  SimulationFreeze          = world.event.S_EVENT_SIMULATION_FREEZE or -1, 
  SimulationUnfreeze        = world.event.S_EVENT_SIMULATION_UNFREEZE or -1, 
  HumanAircraftRepairStart  = world.event.S_EVENT_HUMAN_AIRCRAFT_REPAIR_START or -1, 
  HumanAircraftRepairFinish = world.event.S_EVENT_HUMAN_AIRCRAFT_REPAIR_FINISH or -1,
  GroupChangeOption         = world.event.S_EVENT_GROUP_CHANGE_OPTION or -1,
  -- dynamic cargo
  NewDynamicCargo           = world.event.S_EVENT_NEW_DYNAMIC_CARGO or -1,
  DynamicCargoLoaded        = world.event.S_EVENT_DYNAMIC_CARGO_LOADED or -1,
  DynamicCargoUnloaded      = world.event.S_EVENT_DYNAMIC_CARGO_UNLOADED or -1,
  DynamicCargoRemoved       = world.event.S_EVENT_DYNAMIC_CARGO_REMOVED or -1,
}


--- The event data passed to handlers.
-- Object categories at the start of a field description indicate when that field may be available.
--
-- @type EVENTDATA
-- @field #number id The identifier of the event.
--
-- @field #number time The mission time of the event.
--
-- @field DCS#Object initiator The initiator supplied by the event, when available.
-- @field DCS#Object.Category IniObjectCategory The initiator object category.
-- @field DCS#Object IniDCSUnit The native initiator identified by the dispatcher, when available.
-- @field #string IniDCSUnitName The name used by the dispatcher for the initiator.
-- @field Core.Base#BASE IniUnit The MOOSE wrapper for the initiator, if available. This can be a @{Wrapper.Unit#UNIT},
-- @{Wrapper.Client#CLIENT}, @{Wrapper.Static#STATIC}, @{Wrapper.Airbase#AIRBASE} or @{Wrapper.Scenery#SCENERY}.
-- See `IniDynamicCargo` for dynamic cargo.
-- @field #string IniUnitName The initiator name (same as IniDCSUnitName).
-- @field DCS#Group IniDCSGroup (UNIT) The initiating @{DCS#Group}, when available.
-- @field #string IniDCSGroupName (UNIT) The initiating Group name.
-- @field Wrapper.Group#GROUP IniGroup (UNIT) The initiating MOOSE wrapper @{Wrapper.Group#GROUP} of the initiator Group object.
-- @field #string IniGroupName (UNIT) The initiating GROUP name (same as IniDCSGroupName).
-- @field #string IniPlayerName (UNIT) The name of the initiating player in case the Unit is a client or player slot.
-- @field #string IniPlayerUCID (UNIT) The UCID of the initiating player in case the Unit is a client or player slot and on a multi-player server.
-- @field DCS#coalition.side IniCoalition (UNIT) The coalition of the initiator.
-- @field DCS#Unit.Category IniCategory (UNIT) The category of the initiator.
-- @field #string IniTypeName (UNIT) The type name of the initiator.
--
-- @field DCS#Object target The target supplied by the event, when available.
-- @field DCS#Object.Category TgtObjectCategory The target object category.
-- @field DCS#Object TgtDCSUnit The native target identified by the dispatcher, when available.
-- @field #string TgtDCSUnitName The name used by the dispatcher for the target.
-- @field Core.Base#BASE TgtUnit The MOOSE wrapper for the target, if available. This can be a @{Wrapper.Unit#UNIT},
-- a @{Wrapper.Static#STATIC} or a @{Wrapper.Scenery#SCENERY}.
-- @field #string TgtUnitName The target name (same as TgtDCSUnitName).
-- @field DCS#Group TgtDCSGroup (UNIT) The target @{DCS#Group}, when available.
-- @field #string TgtDCSGroupName (UNIT) The target Group name.
-- @field Wrapper.Group#GROUP TgtGroup (UNIT) The target MOOSE wrapper @{Wrapper.Group#GROUP} of the target Group object.
-- @field #string TgtGroupName (UNIT) The target GROUP name (same as TgtDCSGroupName).
-- @field #string TgtPlayerName (UNIT) The name of the target player in case the Unit is a client or player slot.
-- @field #string TgtPlayerUCID (UNIT) The UCID of the target player in case the Unit is a client or player slot and on a multi-player server.
-- @field DCS#coalition.side TgtCoalition (UNIT) The coalition of the target.
-- @field DCS#Unit.Category TgtCategory (UNIT) The category of the target.
-- @field #string TgtTypeName (UNIT) The type name of the target.
--
-- @field DCS#Airbase place The @{DCS#Airbase}
-- @field Wrapper.Airbase#AIRBASE Place The MOOSE airbase object.
-- @field #string PlaceName The name of the airbase.
--
-- @field DCS#Weapon weapon The weapon used during the event.
-- @field DCS#Weapon Weapon The weapon used during the event.
-- @field #string WeaponName Name of the weapon.
-- @field Wrapper.Client#CLIENT WeaponUNIT The CLIENT if the weapon object is a player unit (rare), otherwise nil.
-- @field #string WeaponPlayerName Player name, only if WeaponUNIT is set.
-- @field DCS#coalition.side WeaponCoalition Coalition, only if WeaponUNIT is set.
-- @field #number WeaponCategory Category, only if WeaponUNIT is set.
-- @field #string WeaponTypeName Type name, only if WeaponUNIT is set.
--
-- @field Core.Zone#ZONE_BASE Zone The zone object (NewZone, DeleteZone).
-- @field #string ZoneName The name of the zone.
-- @field Functional.ZoneGoal#ZONE_GOAL ZoneGoal The zone goal object (NewZoneGoal, DeleteZoneGoal).
-- 
-- @field Wrapper.DynamicCargo#DYNAMICCARGO IniDynamicCargo The dynamic cargo object.
-- @field #string IniDynamicCargoName The dynamic cargo unit name.
-- 
-- @field #number MarkCoalition Coalition of a marker (if any)
-- @field DCS#Vec3 MarkVec3 Position of a marker
-- @field #string MarkText Text content of a marker, if any
-- @field #number MarkID ID of the marker, for deletion
-- @field #number MarkGroupID Group ID of the group that created the marker
-- @field Core.Point#COORDINATE MarkCoordinate The marker coordinate, available when `_EVENTDISPATCHER.CreateMarkCoordinateOnEvent` is true (default false).



local _EVENTMETA = {
   [world.event.S_EVENT_SHOT] = {
     Order = 1,
     Side = "I",
     Event = "OnEventShot",
     Text = "S_EVENT_SHOT"
   },
   [world.event.S_EVENT_HIT] = {
     Order = 1,
     Side = "T",
     Event = "OnEventHit",
     Text = "S_EVENT_HIT"
   },
   [world.event.S_EVENT_TAKEOFF] = {
     Order = 1,
     Side = "I",
     Event = "OnEventTakeoff",
     Text = "S_EVENT_TAKEOFF"
   },
   [world.event.S_EVENT_LAND] = {
     Order = 1,
     Side = "I",
     Event = "OnEventLand",
     Text = "S_EVENT_LAND"
   },
   [world.event.S_EVENT_CRASH] = {
     Order = -1,
     Side = "I",
     Event = "OnEventCrash",
     Text = "S_EVENT_CRASH"
   },
   [world.event.S_EVENT_EJECTION] = {
     Order = 1,
     Side = "I",
     Event = "OnEventEjection",
     Text = "S_EVENT_EJECTION"
   },
   [world.event.S_EVENT_REFUELING] = {
     Order = 1,
     Side = "I",
     Event = "OnEventRefueling",
     Text = "S_EVENT_REFUELING"
   },
   [world.event.S_EVENT_DEAD] = {
     Order = -1,
     Side = "I",
     Event = "OnEventDead",
     Text = "S_EVENT_DEAD"
   },
   [world.event.S_EVENT_PILOT_DEAD] = {
     Order = 1,
     Side = "I",
     Event = "OnEventPilotDead",
     Text = "S_EVENT_PILOT_DEAD"
   },
   [world.event.S_EVENT_BASE_CAPTURED] = {
     Order = 1,
     Side = "I",
     Event = "OnEventBaseCaptured",
     Text = "S_EVENT_BASE_CAPTURED"
   },
   [world.event.S_EVENT_MISSION_START] = {
     Order = 1,
     Side = "N",
     Event = "OnEventMissionStart",
     Text = "S_EVENT_MISSION_START"
   },
   [world.event.S_EVENT_MISSION_END] = {
     Order = 1,
     Side = "N",
     Event = "OnEventMissionEnd",
     Text = "S_EVENT_MISSION_END"
   },
   [world.event.S_EVENT_TOOK_CONTROL] = {
     Order = 1,
     Side = "N",
     Event = "OnEventTookControl",
     Text = "S_EVENT_TOOK_CONTROL"
   },
   [world.event.S_EVENT_REFUELING_STOP] = {
     Order = 1,
     Side = "I",
     Event = "OnEventRefuelingStop",
     Text = "S_EVENT_REFUELING_STOP"
   },
   [world.event.S_EVENT_BIRTH] = {
     Order = 1,
     Side = "I",
     Event = "OnEventBirth",
     Text = "S_EVENT_BIRTH"
   },
   [world.event.S_EVENT_HUMAN_FAILURE] = {
     Order = 1,
     Side = "I",
     Event = "OnEventHumanFailure",
     Text = "S_EVENT_HUMAN_FAILURE"
   },
   [world.event.S_EVENT_ENGINE_STARTUP] = {
     Order = 1,
     Side = "I",
     Event = "OnEventEngineStartup",
     Text = "S_EVENT_ENGINE_STARTUP"
   },
   [world.event.S_EVENT_ENGINE_SHUTDOWN] = {
     Order = 1,
     Side = "I",
     Event = "OnEventEngineShutdown",
     Text = "S_EVENT_ENGINE_SHUTDOWN"
   },
   [world.event.S_EVENT_PLAYER_ENTER_UNIT] = {
     Order = 1,
     Side = "I",
     Event = "OnEventPlayerEnterUnit",
     Text = "S_EVENT_PLAYER_ENTER_UNIT"
   },
   [world.event.S_EVENT_PLAYER_LEAVE_UNIT] = {
     Order = -1,
     Side = "I",
     Event = "OnEventPlayerLeaveUnit",
     Text = "S_EVENT_PLAYER_LEAVE_UNIT"
   },
   [world.event.S_EVENT_PLAYER_COMMENT] = {
     Order = 1,
     Side = "I",
     Event = "OnEventPlayerComment",
     Text = "S_EVENT_PLAYER_COMMENT"
   },
   [world.event.S_EVENT_SHOOTING_START] = {
     Order = 1,
     Side = "I",
     Event = "OnEventShootingStart",
     Text = "S_EVENT_SHOOTING_START"
   },
   [world.event.S_EVENT_SHOOTING_END] = {
     Order = 1,
     Side = "I",
     Event = "OnEventShootingEnd",
     Text = "S_EVENT_SHOOTING_END"
   },
   [world.event.S_EVENT_MARK_ADDED] = {
     Order = 1,
     Side = "I",
     Event = "OnEventMarkAdded",
     Text = "S_EVENT_MARK_ADDED"
   },
   [world.event.S_EVENT_MARK_CHANGE] = {
     Order = 1,
     Side = "I",
     Event = "OnEventMarkChange",
     Text = "S_EVENT_MARK_CHANGE"
   },
   [world.event.S_EVENT_MARK_REMOVED] = {
     Order = 1,
     Side = "I",
     Event = "OnEventMarkRemoved",
     Text = "S_EVENT_MARK_REMOVED"
   },
   [EVENTS.NewZone] = {
     Order = 1,
     Event = "OnEventNewZone",
     Text = "S_EVENT_NEW_ZONE"
   },
   [EVENTS.DeleteZone] = {
     Order = 1,
     Event = "OnEventDeleteZone",
     Text = "S_EVENT_DELETE_ZONE"
   },
   [EVENTS.NewZoneGoal] = {
     Order = 1,
     Event = "OnEventNewZoneGoal",
     Text = "S_EVENT_NEW_ZONE_GOAL"
   },
   [EVENTS.DeleteZoneGoal] = {
     Order = 1,
     Event = "OnEventDeleteZoneGoal",
     Text = "S_EVENT_DELETE_ZONE_GOAL"
   },
   [EVENTS.RemoveUnit] = {
     Order = -1,
     Side = "I",
     Event = "OnEventRemoveUnit",
     Text = "S_EVENT_REMOVE_UNIT"
   },
   [EVENTS.PlayerEnterAircraft] = {
     Order = 1,
     Side = "I",
     Event = "OnEventPlayerEnterAircraft",
     Text = "S_EVENT_PLAYER_ENTER_AIRCRAFT"
   },
   -- Added with DCS 2.5.6
   [EVENTS.DetailedFailure] = {
     Order = 1,
     Side = "I",
     Event = "OnEventDetailedFailure",
     Text = "S_EVENT_DETAILED_FAILURE"
   },
   [EVENTS.Kill] = {
     Order = 1,
     Side = "I",
     Event = "OnEventKill",
     Text = "S_EVENT_KILL"
   },
   [EVENTS.Score] = {
     Order = 1,
     Side = "I",
     Event = "OnEventScore",
     Text = "S_EVENT_SCORE"
   },
   [EVENTS.UnitLost] = {
     Order = 1,
     Side = "I",
     Event = "OnEventUnitLost",
     Text = "S_EVENT_UNIT_LOST"
   },
   [EVENTS.LandingAfterEjection] = {
     Order = 1,
     Side = "I",
     Event = "OnEventLandingAfterEjection",
     Text = "S_EVENT_LANDING_AFTER_EJECTION"
   },
   -- Added with DCS 2.7.0
   [EVENTS.ParatrooperLanding] = {
     Order = 1,
     Side = "I",
     Event = "OnEventParatrooperLanding",
     Text = "S_EVENT_PARATROOPER_LENDING"
   },
   [EVENTS.DiscardChairAfterEjection] = {
     Order = 1,
     Side = "I",
     Event = "OnEventDiscardChairAfterEjection",
     Text = "S_EVENT_DISCARD_CHAIR_AFTER_EJECTION"
   },
   [EVENTS.WeaponAdd] = {
     Order = 1,
     Side = "I",
     Event = "OnEventWeaponAdd",
     Text = "S_EVENT_WEAPON_ADD"
   },
   [EVENTS.TriggerZone] = {
     Order = 1,
     Side = "I",
     Event = "OnEventTriggerZone",
     Text = "S_EVENT_TRIGGER_ZONE"
   },
   [EVENTS.LandingQualityMark] = {
     Order = 1,
     Side = "I",
     Event = "OnEventLandingQualityMark",
     Text = "S_EVENT_LANDING_QUALITY_MARK"
   },
   [EVENTS.BDA] = {
     Order = 1,
     Side = "I",
     Event = "OnEventBDA",
     Text = "S_EVENT_BDA"
   },
   -- Added with DCS 2.8
   [EVENTS.AIAbortMission] = {
     Order = 1,
     Side = "I",
     Event = "OnEventAIAbortMission",
     Text = "S_EVENT_AI_ABORT_MISSION"
   },
   [EVENTS.DayNight] = {
     Order = 1,
     Event = "OnEventDayNight",
     Text = "S_EVENT_DAYNIGHT"
   },
   [EVENTS.FlightTime] = {
     Order = 1,
     Side = "I",
     Event = "OnEventFlightTime",
     Text = "S_EVENT_FLIGHT_TIME"
   },
   [EVENTS.SelfKillPilot] = {
     Order = 1,
     Side = "I",
     Event = "OnEventSelfKillPilot",
     Text = "S_EVENT_PLAYER_SELF_KILL_PILOT"
   },
   [EVENTS.PlayerCaptureAirfield] = {
     Order = 1,
     Side = "I",
     Event = "OnEventPlayerCaptureAirfield",
     Text = "S_EVENT_PLAYER_CAPTURE_AIRFIELD"
   },
   [EVENTS.EmergencyLanding] = {
     Order = 1,
     Side = "I",
     Event = "OnEventEmergencyLanding",
     Text = "S_EVENT_EMERGENCY_LANDING"
   },
   [EVENTS.UnitCreateTask] = {
     Order = 1,
     Side = "I",
     Event = "OnEventUnitCreateTask",
     Text = "S_EVENT_UNIT_CREATE_TASK"
   },
   [EVENTS.UnitDeleteTask] = {
     Order = 1,
     Side = "I",
     Event = "OnEventUnitDeleteTask",
     Text = "S_EVENT_UNIT_DELETE_TASK"
   },
   [EVENTS.SimulationStart] = {
     Order = 1,
     Event = "OnEventSimulationStart",
     Text = "S_EVENT_SIMULATION_START"
   },
   [EVENTS.WeaponRearm] = {
     Order = 1,
     Side = "I",
     Event = "OnEventWeaponRearm",
     Text = "S_EVENT_WEAPON_REARM"
   },
   [EVENTS.WeaponDrop] = {
     Order = 1,
     Side = "I",
     Event = "OnEventWeaponDrop",
     Text = "S_EVENT_WEAPON_DROP"
   },
   -- DCS 2.9
  --[EVENTS.UnitTaskTimeout] = {
    -- Order = 1,
    -- Side = "I",
    -- Event = "OnEventUnitTaskTimeout",
    -- Text = "S_EVENT_UNIT_TASK_TIMEOUT "
   --},
  [EVENTS.UnitTaskComplete] = {
     Order = 1,
     Side = "I",
     Event = "OnEventUnitTaskComplete",
     Text = "S_EVENT_UNIT_TASK_COMPLETE"
   },
  [EVENTS.UnitTaskStage] = {
     Order = 1,
     Side = "I",
     Event = "OnEventUnitTaskStage",
     Text = "S_EVENT_UNIT_TASK_STAGE"
   },
  --[EVENTS.MacSubtaskScore] = {
    -- Order = 1,
     --Side = "I",
     --Event = "OnEventMacSubtaskScore",
     --Text = "S_EVENT_MAC_SUBTASK_SCORE"
   --},
  [EVENTS.MacExtraScore] = {
     Order = 1,
     Side = "I",
     Event = "OnEventMacExtraScore",
     Text = "S_EVENT_MAC_EXTRA_SCORE"
   },
  [EVENTS.MissionRestart] = {
     Order = 1,
     Side = "I",
     Event = "OnEventMissionRestart",
     Text = "S_EVENT_MISSION_RESTART"
   },
  [EVENTS.MissionWinner] = {
     Order = 1,
     Side = "I",
     Event = "OnEventMissionWinner",
     Text = "S_EVENT_MISSION_WINNER"
   },
  [EVENTS.RunwayTakeoff] = {
     Order = 1,
     Side = "I",
     Event = "OnEventRunwayTakeoff",
     Text = "S_EVENT_RUNWAY_TAKEOFF"
   },
  [EVENTS.RunwayTouch] = {
     Order = 1,
     Side = "I",
     Event = "OnEventRunwayTouch",
     Text = "S_EVENT_RUNWAY_TOUCH"
   }, 
     [EVENTS.MacLMSRestart] = {
     Order = 1,
     Side = "I",
     Event = "OnEventMacLMSRestart",
     Text = "S_EVENT_MAC_LMS_RESTART"
   }, 
     [EVENTS.SimulationFreeze] = {
     Order = 1,
     Side = "I",
     Event = "OnEventSimulationFreeze",
     Text = "S_EVENT_SIMULATION_FREEZE"
   }, 
     [EVENTS.SimulationUnfreeze] = {
     Order = 1,
     Side = "I",
     Event = "OnEventSimulationUnfreeze",
     Text = "S_EVENT_SIMULATION_UNFREEZE"
   }, 
     [EVENTS.HumanAircraftRepairStart] = {
     Order = 1,
     Side = "I",
     Event = "OnEventHumanAircraftRepairStart",
     Text = "S_EVENT_HUMAN_AIRCRAFT_REPAIR_START"
   }, 
     [EVENTS.HumanAircraftRepairFinish] = {
     Order = 1,
     Side = "I",
     Event = "OnEventHumanAircraftRepairFinish",
     Text = "S_EVENT_HUMAN_AIRCRAFT_REPAIR_FINISH"
   },
     [EVENTS.GroupChangeOption] = {
     Order = 1,
     Event = "OnEventGroupChangeOption",
     Text = "S_EVENT_GROUP_CHANGE_OPTION"
   },
   -- dynamic cargo
     [EVENTS.NewDynamicCargo] = {
     Order = 1,
     Side = "I",
     Event = "OnEventNewDynamicCargo",
     Text = "S_EVENT_NEW_DYNAMIC_CARGO"
   },
     [EVENTS.DynamicCargoLoaded] = {
     Order = 1,
     Side = "I",
     Event = "OnEventDynamicCargoLoaded",
     Text = "S_EVENT_DYNAMIC_CARGO_LOADED"
   },
     [EVENTS.DynamicCargoUnloaded] = {
     Order = 1,
     Side = "I",
     Event = "OnEventDynamicCargoUnloaded",
     Text = "S_EVENT_DYNAMIC_CARGO_UNLOADED"
   },
     [EVENTS.DynamicCargoRemoved] = {
     Order = 1,
     Side = "I",
     Event = "OnEventDynamicCargoRemoved",
     Text = "S_EVENT_DYNAMIC_CARGO_REMOVED"
   }, 
}


--- The Events structure: `Events[EventID][EventPriority][Object] = Subscription`.
-- The tables per priority use weak keys for subscribed objects.
-- A subscription holds the callback (EventFunction) and whether it is bound to a UNIT (EventUnit) or GROUP (EventGroup, Params).
-- @type EVENT.Events

--- Create new event handler.
-- @param #EVENT self
-- @return #EVENT self
function EVENT:New()

  -- Inherit base.
  local self = BASE:Inherit( self, BASE:New() )

  -- Add world event handler.
  self.EventHandler = world.addEventHandler(self)

  return self
end


--- Initializes the Events structure for the event.
-- @param #EVENT self
-- @param DCS#world.event EventID Event ID.
-- @param Core.Base#BASE EventClass The class object for which events are handled.
-- @return #table The subscription data of the class for this event.
function EVENT:Init( EventID, EventClass )
  self:F3( { _EVENTMETA[EventID].Text, EventClass } )

  if not self.Events[EventID] then
    -- Create a WEAK table to ensure that the garbage collector is cleaning the event links when the object usage is cleaned.
    self.Events[EventID] = {}
  end

  -- Each event has a subtable of EventClasses, ordered by EventPriority.
  local EventPriority = EventClass:GetEventPriority()

  -- A class is subscribed only once per event. If the priority changed since an earlier subscription, the old entry is moved.
  for Priority, EventClasses in pairs( self.Events[EventID] ) do
    if Priority ~= EventPriority then
      EventClasses[EventClass] = nil
    end
  end

  if not self.Events[EventID][EventPriority] then
    self.Events[EventID][EventPriority] = setmetatable( {}, { __mode = "k" } )
  end

  if not self.Events[EventID][EventPriority][EventClass] then
     self.Events[EventID][EventPriority][EventClass] = {}
  end

  -- A new subscription replaces a subscription kept for Reset().
  self:_ForgetDeadEvent( EventClass, EventID )

  return self.Events[EventID][EventPriority][EventClass]
end

--- Removes a subscription
-- @param #EVENT self
-- @param Core.Base#BASE EventClass The self instance of the class for which the event is.
-- @param DCS#world.event EventID Event ID.
-- @return #EVENT self
function EVENT:RemoveEvent( EventClass, EventID  )

  -- Debug info.
  self:F2( { "Removing subscription for class: ", EventClass:GetClassNameAndID() } )

  -- Remove the subscription from all priorities, as the priority may have changed since the subscription.
  local EventPriorities = self.Events and self.Events[EventID]
  if EventPriorities then
    for EventPriority, EventClasses in pairs( EventPriorities ) do
      EventClasses[EventClass] = nil
    end
  end

  -- An explicit removal is permanent: Reset() does not restore it.
  self:_ForgetDeadEvent( EventClass, EventID )

  return self
end

--- Removes a subscription of a class that is not alive anymore and keeps it, so that Reset() can restore it (e.g. after a respawn).
-- @param #EVENT self
-- @param Core.Base#BASE EventClass The class object.
-- @param DCS#world.event EventID Event ID.
-- @param #number EventPriority Priority under which the subscription is stored.
-- @return #EVENT self
function EVENT:_RemoveDeadEvent( EventClass, EventID, EventPriority )

  local EventClasses = self.Events[EventID] and self.Events[EventID][EventPriority]
  local EventData = EventClasses and EventClasses[EventClass]

  if EventData then
    self.EventsDead = self.EventsDead or {}
    self.EventsDead[EventID] = self.EventsDead[EventID] or {}
    self.EventsDead[EventID][EventPriority] = self.EventsDead[EventID][EventPriority] or setmetatable( {}, { __mode = "k" } )
    self.EventsDead[EventID][EventPriority][EventClass] = EventData
    EventClasses[EventClass] = nil
  end

  return self
end

--- Forgets the subscriptions of a class kept for Reset().
-- @param #EVENT self
-- @param Core.Base#BASE EventClass The class object.
-- @param DCS#world.event EventID Event ID.
-- @return #EVENT self
function EVENT:_ForgetDeadEvent( EventClass, EventID )

  local EventPriorities = self.EventsDead and self.EventsDead[EventID]
  if EventPriorities then
    for EventPriority, EventClasses in pairs( EventPriorities ) do
      EventClasses[EventClass] = nil
    end
  end

  return self
end

--- Resets subscriptions.
-- Restores the subscriptions that the dispatcher removed because the class object was not alive anymore (e.g. a UNIT before a respawn).
-- Subscriptions removed with RemoveEvent() or RemoveAll() are not restored. A subscription made in the meantime is kept.
-- @param #EVENT self
-- @param Core.Base#BASE EventObject The class object for which the subscriptions are restored.
-- @return #EVENT self
function EVENT:Reset( EventObject ) --R2.1

  self:F( { "Resetting subscriptions for class: ", EventObject:GetClassNameAndID() } )

  for EventID, EventPriorities in pairs( self.EventsDead or {} ) do
    for EventPriority, EventClasses in pairs( EventPriorities ) do
      local EventData = EventClasses[EventObject]
      if EventData then
        EventClasses[EventObject] = nil

        -- Keep a subscription made in the meantime.
        local Subscribed = false
        for _, ActiveClasses in pairs( self.Events[EventID] or {} ) do
          if ActiveClasses[EventObject] then
            Subscribed = true
          end
        end

        if not Subscribed then
          self.Events[EventID] = self.Events[EventID] or {}
          self.Events[EventID][EventPriority] = self.Events[EventID][EventPriority] or setmetatable( {}, { __mode = "k" } )
          self.Events[EventID][EventPriority][EventObject] = EventData
        end
      end
    end
  end

  return self
end


--- Clears all event subscriptions for a @{Core.Base#BASE} derived object.
-- @param #EVENT self
-- @param Core.Base#BASE EventClass The self class object for which the events are removed.
-- @return #EVENT self
function EVENT:RemoveAll(EventClass)

  for EventID, EventData in pairs( self.Events ) do
    self:RemoveEvent( EventClass, EventID )
  end

  return self
end



--- Set a new listener for an event for the units of a group template.
-- Note: The unit names are not used. The subscription is bound to EventClass, and the event is only dispatched
-- if EventClass is a UNIT whose name matches the unit of the event. So this works only with a UNIT as EventClass.
-- @param #EVENT self
-- @param #table EventTemplate The group template.
-- @param #function EventFunction The function to be called when the event occurs for the unit.
-- @param Wrapper.Unit#UNIT EventClass The UNIT for which the event is.
-- @param #number EventID Event ID.
-- @return #EVENT self
function EVENT:OnEventForTemplate( EventTemplate, EventFunction, EventClass, EventID )
  self:F2( EventTemplate.name )

  for EventUnitID, EventUnit in pairs( EventTemplate.units ) do
    self:OnEventForUnit( EventUnit.name, EventFunction, EventClass, EventID )
  end
  return self
end

--- Set a new listener for an `S_EVENT_X` event independent from a unit or a weapon.
-- @param #EVENT self
-- @param #function EventFunction (Optional) The function to be called when the event occurs. Without it, the OnEvent method of EventClass is called.
-- @param Core.Base#BASE EventClass The self instance of the class for which the event is captured. When the event happens, the event process will be called in this class provided.
-- @param #number EventID Event ID.
-- @return #EVENT self
function EVENT:OnEventGeneric( EventFunction, EventClass, EventID )
  self:F2( { EventID, EventClass, EventFunction } )

  local EventData = self:Init( EventID, EventClass )
  EventData.EventFunction = EventFunction

  return self
end


--- Set a new listener for an `S_EVENT_X` event for a UNIT.
-- The event is dispatched if the name of EventClass (a UNIT) matches the initiator (target for Hit) of the event.
-- @param #EVENT self
-- @param #string UnitName The UNIT name for tracing. Dispatch uses the name of `EventClass`.
-- @param #function EventFunction (Optional) The function to be called when the event occurs for the UNIT.
-- @param Wrapper.Unit#UNIT EventClass The UNIT for which the event is.
-- @param #number EventID Event ID.
-- @return #EVENT self
function EVENT:OnEventForUnit( UnitName, EventFunction, EventClass, EventID )
  self:F2( UnitName )

  local EventData = self:Init( EventID, EventClass )
  EventData.EventUnit = true
  EventData.EventFunction = EventFunction
  return self
end

--- Set a new listener for an S_EVENT_X event for a GROUP.
-- The event is dispatched if the name of EventClass (a GROUP) matches the group of the initiator (target for Hit) of the event.
-- @param #EVENT self
-- @param #string GroupName The name of the GROUP. Not used, the name of EventClass is used.
-- @param #function EventFunction (Optional) The function to be called when the event occurs for the GROUP.
-- @param Wrapper.Group#GROUP EventClass The GROUP for which the event is.
-- @param #number EventID Event ID.
-- @param ... (Optional) Arguments passed after the event data, including `nil` values.
-- @return #EVENT self
function EVENT:OnEventForGroup( GroupName, EventFunction, EventClass, EventID, ... )

  local Event = self:Init( EventID, EventClass )
  Event.EventGroup = true
  Event.EventFunction = EventFunction
  Event.Params = { n = select( "#", ... ), ... }
  return self
end

do -- OnBirth

  --- Create an OnBirth event handler for the units of a group template. See @{#EVENT.OnEventForTemplate} for the limitation.
  -- @param #EVENT self
  -- @param #table EventTemplate The group template.
  -- @param #function EventFunction The function to be called when the event occurs for the unit.
  -- @param Wrapper.Unit#UNIT EventClass The UNIT for which the event is.
  -- @return #EVENT self
  function EVENT:OnBirthForTemplate( EventTemplate, EventFunction, EventClass )
    self:F2( EventTemplate.name )

    self:OnEventForTemplate( EventTemplate, EventFunction, EventClass, EVENTS.Birth )

    return self
  end

end

do -- OnCrash

  --- Create an OnCrash event handler for the units of a group template. See @{#EVENT.OnEventForTemplate} for the limitation.
  -- @param #EVENT self
  -- @param #table EventTemplate The group template.
  -- @param #function EventFunction The function to be called when the event occurs for the unit.
  -- @param Wrapper.Unit#UNIT EventClass The UNIT for which the event is.
  -- @return #EVENT self
  function EVENT:OnCrashForTemplate( EventTemplate, EventFunction, EventClass )
    self:F2( EventTemplate.name )

    self:OnEventForTemplate( EventTemplate, EventFunction, EventClass, EVENTS.Crash )

    return self
  end

end

do -- OnDead

  --- Create an OnDead event handler for the units of a group template. See @{#EVENT.OnEventForTemplate} for the limitation.
  -- @param #EVENT self
  -- @param #table EventTemplate The group template.
  -- @param #function EventFunction The function to be called when the event occurs for the unit.
  -- @param Wrapper.Unit#UNIT EventClass The UNIT for which the event is.
  -- @return #EVENT self
  function EVENT:OnDeadForTemplate( EventTemplate, EventFunction, EventClass )
    self:F2( EventTemplate.name )

    self:OnEventForTemplate( EventTemplate, EventFunction, EventClass, EVENTS.Dead )

    return self
  end

end


do -- OnLand

  --- Create an OnLand event handler for the units of a group template. See @{#EVENT.OnEventForTemplate} for the limitation.
  -- @param #EVENT self
  -- @param #table EventTemplate The group template.
  -- @param #function EventFunction The function to be called when the event occurs for the unit.
  -- @param Wrapper.Unit#UNIT EventClass The UNIT for which the event is.
  -- @return #EVENT self
  function EVENT:OnLandForTemplate( EventTemplate, EventFunction, EventClass )
    self:F2( EventTemplate.name )

    self:OnEventForTemplate( EventTemplate, EventFunction, EventClass, EVENTS.Land )

    return self
  end

end

do -- OnTakeOff

  --- Create an OnTakeOff event handler for the units of a group template. See @{#EVENT.OnEventForTemplate} for the limitation.
  -- @param #EVENT self
  -- @param #table EventTemplate The group template.
  -- @param #function EventFunction The function to be called when the event occurs for the unit.
  -- @param Wrapper.Unit#UNIT EventClass The UNIT for which the event is.
  -- @return #EVENT self
  function EVENT:OnTakeOffForTemplate( EventTemplate, EventFunction, EventClass )
    self:F2( EventTemplate.name )

    self:OnEventForTemplate( EventTemplate, EventFunction, EventClass, EVENTS.Takeoff )

    return self
  end

end

do -- OnEngineShutDown

  --- Create an OnEngineShutDown event handler for the units of a group template. See @{#EVENT.OnEventForTemplate} for the limitation.
  -- @param #EVENT self
  -- @param #table EventTemplate The group template.
  -- @param #function EventFunction The function to be called when the event occurs for the unit.
  -- @param Wrapper.Unit#UNIT EventClass The UNIT for which the event is.
  -- @return #EVENT self
  function EVENT:OnEngineShutDownForTemplate( EventTemplate, EventFunction, EventClass )
    self:F2( EventTemplate.name )

    self:OnEventForTemplate( EventTemplate, EventFunction, EventClass, EVENTS.EngineShutdown )

    return self
  end

end

do -- Event Creation

  --- Creation of a New Zone Event.
  -- @param #EVENT self
  -- @param Core.Zone#ZONE_BASE Zone The Zone created.
  function EVENT:CreateEventNewZone( Zone )
    self:F( { Zone } )

    local Event = {
      id = EVENTS.NewZone,
      time = timer.getTime(),
      zone = Zone,
      }

    world.onEvent( Event )
  end

  --- Creation of a Zone Deletion Event.
  -- @param #EVENT self
  -- @param Core.Zone#ZONE_BASE Zone The zone being deleted.
  function EVENT:CreateEventDeleteZone( Zone )
    self:F( { Zone } )

    local Event = {
      id = EVENTS.DeleteZone,
      time = timer.getTime(),
      zone = Zone,
      }

    world.onEvent( Event )
  end

  --- Creation of a New ZoneGoal Event.
  -- @param #EVENT self
  -- @param Functional.ZoneGoal#ZONE_GOAL ZoneGoal The ZoneGoal created.
  function EVENT:CreateEventNewZoneGoal( ZoneGoal )
    self:F( { ZoneGoal } )

    local Event = {
      id = EVENTS.NewZoneGoal,
      time = timer.getTime(),
      ZoneGoal = ZoneGoal,
      }

    world.onEvent( Event )
  end


  --- Creation of a ZoneGoal Deletion Event.
  -- @param #EVENT self
  -- @param Functional.ZoneGoal#ZONE_GOAL ZoneGoal The zone goal being deleted.
  function EVENT:CreateEventDeleteZoneGoal( ZoneGoal )
    self:F( { ZoneGoal } )

    local Event = {
      id = EVENTS.DeleteZoneGoal,
      time = timer.getTime(),
      ZoneGoal = ZoneGoal,
      }

    world.onEvent( Event )
  end


  --- Creation of a S_EVENT_PLAYER_ENTER_UNIT Event.
  -- @param #EVENT self
  -- @param Wrapper.Unit#UNIT PlayerUnit The unit the player entered.
  function EVENT:CreateEventPlayerEnterUnit( PlayerUnit )
    self:F( { PlayerUnit } )

    local Event = {
      id = EVENTS.PlayerEnterUnit,
      time = timer.getTime(),
      initiator = PlayerUnit:GetDCSObject()
      }

    world.onEvent( Event )
  end

  --- Creation of a S_EVENT_PLAYER_ENTER_AIRCRAFT event.
  -- @param #EVENT self
  -- @param Wrapper.Unit#UNIT PlayerUnit The aircraft unit the player entered.
  function EVENT:CreateEventPlayerEnterAircraft( PlayerUnit )
    self:F( { PlayerUnit } )

    local Event = {
      id = EVENTS.PlayerEnterAircraft,
      time = timer.getTime(),
      initiator = PlayerUnit:GetDCSObject()
      }

    world.onEvent( Event )
  end
  
  --- Creation of a S_EVENT_NEW_DYNAMIC_CARGO event.
  -- @param #EVENT self
  -- @param Wrapper.DynamicCargo#DYNAMICCARGO DynamicCargo the dynamic cargo object
  function EVENT:CreateEventNewDynamicCargo(DynamicCargo)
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
  -- @param #EVENT self
  -- @param Wrapper.DynamicCargo#DYNAMICCARGO DynamicCargo the dynamic cargo object
  function EVENT:CreateEventDynamicCargoLoaded(DynamicCargo)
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
  -- @param #EVENT self
  -- @param Wrapper.DynamicCargo#DYNAMICCARGO DynamicCargo the dynamic cargo object
  function EVENT:CreateEventDynamicCargoUnloaded(DynamicCargo)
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
  -- @param #EVENT self
  -- @param Wrapper.DynamicCargo#DYNAMICCARGO DynamicCargo the dynamic cargo object
  function EVENT:CreateEventDynamicCargoRemoved(DynamicCargo)
    self:F({DynamicCargo})
    local Event = {
      id = EVENTS.DynamicCargoRemoved,
      time = timer.getTime(),
      dynamiccargo = DynamicCargo,
      initiator = DynamicCargo:GetDCSObject(),
    }
    world.onEvent( Event )
  end
  
end

--- Main event function, called by DCS (world.addEventHandler) and by MOOSE for its own events.
-- Fills the EVENTDATA fields and calls the subscribed handlers in priority order.
-- @param #EVENT self
-- @param #EVENTDATA Event Event data table.
function EVENT:onEvent( Event )

  --- Function to handle errors.
  local ErrorHandler = function( errmsg )
    env.info( string.format( "Error in EVENT handler function for event ID %s: %s", tostring( Event and Event.id ), tostring( errmsg ) ) )
    if BASE.Debug ~= nil then
      env.info( debug.traceback() )
    end
    return errmsg
  end


  -- Get event meta data.
  local EventMeta = _EVENTMETA[Event.id]

  -- Check if this is a known event?
  if EventMeta then

    -- Events after the end of the mission are not processed. The MissionEnd event itself is processed.
    -- The state is set even if no class subscribed to MissionEnd.
    local MissionEnded = self.MissionEnd
    if Event.id == EVENTS.MissionEnd then
      self.MissionEnd = true
    end

    -- Fix: new. Before, the EVENTDATA was filled (many DCS calls) even if nobody was subscribed any more, e.g. after all subscriptions
    -- of an event were removed or collected. A Birth is still processed while subscriptions are kept for Reset().
    local HasSubscriber = false
    local EventPriorities = self.Events and self.Events[Event.id]
    if EventPriorities then
      for _, EventClasses in pairs( EventPriorities ) do
        if next( EventClasses ) ~= nil then
          HasSubscriber = true
          break
        end
      end
    end
    if Event.id == EVENTS.Birth and self.EventsDead then
      HasSubscriber = true
    end

    if HasSubscriber and MissionEnded==false and (Event.initiator~=nil or (Event.initiator==nil and Event.id~=EVENTS.PlayerLeaveUnit)) then
    
      if Event.initiator then
        
        Event.IniObjectCategory = Object.getCategory(Event.initiator)
        
        if Event.IniObjectCategory == Object.Category.STATIC then
          ---
          -- Static
          ---          
          if Event.id==31 then
            -- Event.initiator is a Static object representing the pilot. But getName() errors due to DCS bug.
            Event.IniDCSUnit = Event.initiator
            local ID=Event.initiator.id_
            Event.IniDCSUnitName = string.format("Ejected Pilot ID %s", tostring(ID))
            Event.IniUnitName = Event.IniDCSUnitName
            Event.IniCoalition = 0
            Event.IniCategory  = 0
            Event.IniTypeName = "Ejected Pilot"
         elseif Event.id == 33 then -- ejection seat discarded
            Event.IniDCSUnit = Event.initiator
            local ID=Event.initiator.id_
            Event.IniDCSUnitName = string.format("Ejection Seat ID %s", tostring(ID))
            Event.IniUnitName = Event.IniDCSUnitName
            Event.IniCoalition = 0
            Event.IniCategory  = 0
            Event.IniTypeName = "Ejection Seat"
          else
            Event.IniDCSUnit = Event.initiator
            Event.IniDCSUnitName = Event.IniDCSUnit:getName()
            Event.IniUnitName = Event.IniDCSUnitName
            Event.IniUnit = STATIC:FindByName( Event.IniDCSUnitName, false )
            Event.IniCoalition = Event.IniDCSUnit:getCoalition()
            Event.IniCategory = Event.IniDCSUnit:getDesc().category
            Event.IniTypeName = Event.IniDCSUnit:getTypeName()
          end
          
          -- Dead events of units can be delayed and the initiator changed to a static.
          -- Take care of that.
          local Unit=UNIT:FindByName(Event.IniDCSUnitName)
          if Unit then
            Event.IniObjectCategory = Object.Category.UNIT
          end       

        elseif Event.IniObjectCategory == Object.Category.UNIT then
          ---
          -- Unit
          ---        
          Event.IniDCSUnit = Event.initiator
          Event.IniDCSUnitName = Event.IniDCSUnit:getName()
          Event.IniUnitName = Event.IniDCSUnitName
          Event.IniDCSGroup = Event.IniDCSUnit:getGroup()
          Event.IniUnit = UNIT:FindByName( Event.IniDCSUnitName )
                  
          if not Event.IniUnit then
            -- Unit can be a CLIENT. Most likely this will be the case ...
            Event.IniUnit = CLIENT:FindByName( Event.IniDCSUnitName, '', true )
          end
          
          Event.IniDCSGroupName = Event.IniUnit and Event.IniUnit.GroupName or ""
          Event.IniGroupName=Event.IniDCSGroupName --At least set the group name because group might not exist any more
          if Event.IniDCSGroup and Event.IniDCSGroup:isExist() then
            Event.IniDCSGroupName = Event.IniDCSGroup:getName()
            Event.IniGroup = GROUP:FindByName( Event.IniDCSGroupName )
            Event.IniGroupName = Event.IniDCSGroupName
          end
          
          Event.IniPlayerName = Event.IniDCSUnit:getPlayerName()
          if Event.IniPlayerName then
            -- get UUCID
            local PID = NET.GetPlayerIDByName(nil,Event.IniPlayerName)
            if PID then
              Event.IniPlayerUCID = net.get_player_info(tonumber(PID), 'ucid')
              --env.info("Event.IniPlayerUCID="..tostring(Event.IniPlayerUCID),false)
            end
          end
          Event.IniCoalition = Event.IniDCSUnit:getCoalition()
          Event.IniTypeName = Event.IniDCSUnit:getTypeName()
          Event.IniCategory = Event.IniDCSUnit:getDesc().category  

        elseif Event.IniObjectCategory == Object.Category.CARGO then
          ---
          -- Cargo
          ---
          Event.IniDCSUnit = Event.initiator
          Event.IniDCSUnitName = Event.IniDCSUnit:getName()
          Event.IniUnitName = Event.IniDCSUnitName
          if string.match(Event.IniUnitName,".+|%d%d:%d%d|PKG%d+") then
            Event.IniDynamicCargo = DYNAMICCARGO:FindByName(Event.IniUnitName)
            Event.IniDynamicCargoName = Event.IniUnitName
            Event.IniPlayerName = string.match(Event.IniUnitName,"^(.+)|%d%d:%d%d|PKG%d+")
          else
            Event.IniUnit = STATIC:FindByName( Event.IniDCSUnitName, false )
          end
          Event.IniCoalition = Event.IniDCSUnit:getCoalition()
          Event.IniCategory = Event.IniDCSUnit:getDesc().category
          Event.IniTypeName = Event.IniDCSUnit:getTypeName()

        elseif Event.IniObjectCategory == Object.Category.SCENERY then
          ---
          -- Scenery
          ---          
          Event.IniDCSUnit = Event.initiator
          Event.IniDCSUnitName = ( Event.IniDCSUnit and Event.IniDCSUnit.getName ) and Event.IniDCSUnit:getName() or "Scenery no name "..math.random(1,20000)
          Event.IniUnitName = Event.IniDCSUnitName
          local ID = (Event.IniDCSUnit and Event.IniDCSUnit.getID) and Event.IniDCSUnit:getID() or Event.IniDCSUnitName
          Event.IniUnit = (_SCENERY ~= nil) and _SCENERY[ID] or nil
          --Event.IniUnit = SCENERY:Register( Event.IniDCSUnitName, Event.initiator )
          Event.IniCategory =  (Event.IniDCSUnit and Event.IniDCSUnit.getDesc ) and Event.IniDCSUnit:getDesc().category
          Event.IniTypeName = (Event.initiator and Event.initiator.isExist          
          and Event.initiator:isExist() and Event.IniDCSUnit and Event.IniDCSUnit.getTypeName) and Event.IniDCSUnit:getTypeName() or "SCENERY"

        elseif Event.IniObjectCategory == Object.Category.BASE then
          ---
          -- Base Object
          ---
          Event.IniDCSUnit = Event.initiator
          Event.IniDCSUnitName = Event.IniDCSUnit:getName()
          Event.IniUnitName = Event.IniDCSUnitName
          Event.IniUnit = AIRBASE:FindByName(Event.IniDCSUnitName)
          Event.IniCoalition = Event.IniDCSUnit:getCoalition()
          Event.IniCategory = Event.IniDCSUnit:getDesc().category
          Event.IniTypeName = Event.IniDCSUnit:getTypeName()
          
          -- If the airbase does not exist in the DB, we add it (e.g. when FARPS are spawned).
          if not Event.IniUnit then
            _DATABASE:_RegisterAirbase(Event.initiator)
            Event.IniUnit = AIRBASE:FindByName(Event.IniDCSUnitName)
          end
        end
      end

      if Event.target then
      
        ---
        -- TARGET
        ---

        -- Target category.
        Event.TgtObjectCategory = Object.getCategory(Event.target)

        if Event.TgtObjectCategory == Object.Category.UNIT then
          ---
          -- UNIT
          ---
          Event.TgtDCSUnit = Event.target
          Event.TgtDCSGroup = Event.TgtDCSUnit:getGroup()
          Event.TgtDCSUnitName = Event.TgtDCSUnit:getName()
          Event.TgtUnitName = Event.TgtDCSUnitName
          Event.TgtUnit = UNIT:FindByName( Event.TgtDCSUnitName )
          Event.TgtDCSGroupName = ""
          if Event.TgtDCSGroup and Event.TgtDCSGroup:isExist() then
            Event.TgtDCSGroupName = Event.TgtDCSGroup:getName()
            Event.TgtGroup = GROUP:FindByName( Event.TgtDCSGroupName )
            Event.TgtGroupName = Event.TgtDCSGroupName
          end
          Event.TgtPlayerName = Event.TgtDCSUnit:getPlayerName()
          if Event.TgtPlayerName  then
            -- get UUCID
            local PID = NET.GetPlayerIDByName(nil,Event.TgtPlayerName)
            if PID then
              Event.TgtPlayerUCID = net.get_player_info(tonumber(PID), 'ucid')
              --env.info("Event.TgtPlayerUCID="..tostring(Event.TgtPlayerUCID),false)
            end
          end
          Event.TgtCoalition = Event.TgtDCSUnit:getCoalition()
          Event.TgtCategory = Event.TgtDCSUnit:getDesc().category
          Event.TgtTypeName = Event.TgtDCSUnit:getTypeName()

        elseif Event.TgtObjectCategory == Object.Category.STATIC then
          ---
          -- STATIC
          ---
          Event.TgtDCSUnit = Event.target
          if Event.target.isExist and Event.target:isExist() and Event.id ~= 33 then -- leave out ejected seat object, check that isExist exists (Kiowa Hellfire issue, Special K)
            Event.TgtDCSUnitName = Event.TgtDCSUnit:getName()
            -- Workaround for borked target info on cruise missiles
            if Event.TgtDCSUnitName and Event.TgtDCSUnitName ~= "" then
              Event.TgtUnitName = Event.TgtDCSUnitName
              Event.TgtUnit = STATIC:FindByName( Event.TgtDCSUnitName, false )
              Event.TgtCoalition = Event.TgtDCSUnit:getCoalition()
              Event.TgtCategory = Event.TgtDCSUnit:getDesc().category
              Event.TgtTypeName = Event.TgtDCSUnit:getTypeName()
            end
          else
            Event.TgtDCSUnitName = string.format("No target object for Event ID %s", tostring(Event.id))
            Event.TgtUnitName = Event.TgtDCSUnitName
            Event.TgtUnit = nil
            Event.TgtCoalition = 0
            Event.TgtCategory = 0
            if Event.id == 6 then
              Event.TgtTypeName = "Ejected Pilot"
              Event.TgtDCSUnitName = string.format("Ejected Pilot ID %s", tostring(Event.IniDCSUnitName))
              Event.TgtUnitName = Event.TgtDCSUnitName
            elseif Event.id == 33 then
              Event.TgtTypeName = "Ejection Seat"
              Event.TgtDCSUnitName = string.format("Ejection Seat ID %s", tostring(Event.IniDCSUnitName))
              Event.TgtUnitName = Event.TgtDCSUnitName
            else
              Event.TgtTypeName = "Static"
            end
          end

        elseif Event.TgtObjectCategory == Object.Category.SCENERY then
          ---
          -- SCENERY
          ---
          Event.TgtDCSUnit = Event.target
          Event.TgtDCSUnitName = Event.TgtDCSUnit.getName and Event.TgtDCSUnit:getName() or nil
          if Event.TgtDCSUnitName~=nil then
            Event.TgtUnitName = Event.TgtDCSUnitName
            local ID = (Event.TgtDCSUnit and Event.TgtDCSUnit.getID) and Event.TgtDCSUnit:getID() or Event.TgtDCSUnitName
            --Event.TgtUnit = SCENERY:Register( Event.TgtDCSUnitName, Event.target )
            Event.TgtUnit = (_SCENERY ~= nil) and _SCENERY[ID] or nil
            Event.TgtCategory = Event.TgtDCSUnit:getDesc().category
            Event.TgtTypeName = Event.TgtDCSUnit:getTypeName()
          end
        end
      end

      -- Weapon.
      if Event.weapon and type(Event.weapon) == "table" and Event.weapon.isExist and Event.weapon:isExist() then
        Event.Weapon = Event.weapon
        if Event.weapon_name == "ZELL Booster" or Event.weapon_name == "SPRD-99" then
          Event.WeaponName = Event.weapon_name
        else
          Event.WeaponName = Event.weapon:isExist() and Event.weapon.getTypeName and Event.weapon:getTypeName() or "Unknown Weapon"
        end
        if Event.weapon_name == "ZELL Booster" then Event.WeaponName = "ZELL Booster" end
        Event.WeaponUNIT = CLIENT:Find( Event.Weapon, '', true ) -- Sometimes, the weapon is a player unit!
        Event.WeaponPlayerName = Event.WeaponUNIT and Event.Weapon.getPlayerName and Event.Weapon:getPlayerName()
        --Event.WeaponPlayerName = Event.WeaponUNIT and Event.Weapon:getPlayerName()
        Event.WeaponCoalition = Event.WeaponUNIT and Event.Weapon.getCoalition and Event.Weapon:getCoalition()
        Event.WeaponCategory = Event.WeaponUNIT and Event.Weapon.getDesc and Event.Weapon:getDesc().category
        Event.WeaponTypeName = Event.WeaponUNIT and Event.Weapon.getTypeName  and Event.Weapon:getTypeName()
        --Event.WeaponTgtDCSUnit = Event.Weapon:getTarget()
      end

      -- Place should be given for takeoff and landing events as well as base captured. It should be a DCS airbase.
      if Event.place then
        if Event.id==EVENTS.LandingAfterEjection then
          -- Place is here the UNIT of which the pilot ejected.
          --local name=Event.place:getName()  -- This returns a DCS error "Airbase doesn't exit" :(
          -- However, this is not a big thing, as the aircraft the pilot ejected from is usually long crashed before the ejected pilot touches the ground.
          --Event.Place=UNIT:Find(Event.place)
        else  
          if Event.place:isExist() and Object.getCategory(Event.place) ~= Object.Category.SCENERY then
            Event.Place=AIRBASE:Find(Event.place)
            if Event.Place then
              Event.PlaceName=Event.Place:GetName()
            end
          end
        end
      end

      --  Mark points.
      if Event.idx then
        Event.MarkID=Event.idx
        Event.MarkVec3=Event.pos
        if self.CreateMarkCoordinateOnEvent == true then
          Event.MarkCoordinate=COORDINATE:NewFromVec3(Event.pos)
        end
        Event.MarkText=Event.text
        Event.MarkCoalition=Event.coalition
        Event.IniCoalition=Event.coalition
        Event.MarkGroupID = Event.groupID
      end

      -- Dynamic cargo Object
      if Event.dynamiccargo then
        Event.IniDynamicCargo = Event.dynamiccargo
        Event.IniDynamicCargoName = Event.IniDynamicCargo.StaticName
        if Event.IniDynamicCargo.Owner or Event.IniUnitName then
          Event.IniPlayerName = Event.IniDynamicCargo.Owner or string.match(Event.IniUnitName or "None|00:00|PKG00","^(.+)|%d%d:%d%d|PKG%d+")
        end
      end

      -- Zone object.
      if Event.zone then
        Event.Zone = Event.zone
        Event.ZoneName = Event.zone.ZoneName
      end

      -- A UNIT that is born again (e.g. respawned with the same name) gets back the subscriptions that the dispatcher removed
      -- because it was not alive. They are restored before the Birth event is dispatched, so they also get this Birth event.
      if Event.id == EVENTS.Birth and Event.IniUnit and self.EventsDead then
        self:Reset( Event.IniUnit )
      end

      -- Priority order. Priorities run from 1 to 10 (see BASE:SetEventPriority), reversed for events with Order -1.
      local PriorityOrder = EventMeta.Order
      local PriorityBegin = PriorityOrder == -1 and 10 or 1
      local PriorityEnd   = PriorityOrder == -1 and 1 or 10

      -- Collect the subscriptions of all priorities before the first handler is called.
      -- Handlers may subscribe, unsubscribe or change the priority of classes while the event is processed.
      -- New subscriptions get the next event. Changing a table during a pairs() traversal would skip or repeat classes.
      -- Fix: was one new table per subscription and event (garbage for every shot and hit). Now four parallel lists per event.
      local SubClasses, SubDatas, SubTables, SubPriorities = {}, {}, {}, {}
      local NSubscriptions = 0
      local EventPriorityTables = self.Events[Event.id] or {}
      for EventPriority = PriorityBegin, PriorityEnd, PriorityOrder do
        local EventClasses = EventPriorityTables[EventPriority]
        if EventClasses then
          for EventClass, EventData in pairs( EventClasses ) do
            NSubscriptions = NSubscriptions + 1
            SubClasses[NSubscriptions] = EventClass
            SubDatas[NSubscriptions] = EventData
            SubTables[NSubscriptions] = EventClasses
            SubPriorities[NSubscriptions] = EventPriority
          end
        end
      end

      -- Fix: the groups were looked up again for every subscription inside the loop. Now once per event.
      Event.IniGroup = Event.IniGroup or GROUP:FindByName( Event.IniDCSGroupName )
      Event.TgtGroup = Event.TgtGroup or GROUP:FindByName( Event.TgtDCSGroupName )

      for SubscriptionIndex = 1, NSubscriptions do

        -- Skip subscriptions that an earlier handler of this event removed or moved to another priority.
        -- A subscription that is removed or moved and then made again during this event is a new one and gets the next event.
        -- HandleEvent() for an existing subscription on the same priority keeps the subscription and only updates its callback,
        -- which then already applies to this event.
        local EventClass = SubClasses[SubscriptionIndex]
        local EventData = SubDatas[SubscriptionIndex]
        if SubTables[SubscriptionIndex][EventClass] == EventData then

          -- If the EventData is for a UNIT, the call directly the EventClass EventFunction for that UNIT.
          if EventData.EventUnit then

            -- So now the EventClass must be a UNIT class!!! We check if it is still "Alive".
            if EventClass:IsAlive() or
               Event.id == EVENTS.PlayerEnterUnit or
               Event.id == EVENTS.Crash or
               Event.id == EVENTS.Dead or
               Event.id == EVENTS.RemoveUnit or
               Event.id == EVENTS.UnitLost then

              local UnitName = EventClass:GetName()

              if ( EventMeta.Side == "I" and UnitName == Event.IniDCSUnitName ) or
                 ( EventMeta.Side == "T" and UnitName == Event.TgtDCSUnitName ) then

                -- First test if a EventFunction is Set, otherwise search for the default function
                if EventData.EventFunction then

                  local Result, Value = xpcall(
                    function()
                      return EventData.EventFunction( EventClass, Event )
                    end, ErrorHandler )

                else

                  -- There is no EventFunction defined, so try to find if a default OnEvent function is defined on the object.
                  local EventFunction = EventClass[ EventMeta.Event ]
                  if EventFunction and type( EventFunction ) == "function" then

                    -- Now call the default event function.
                    local Result, Value = xpcall(
                      function()
                        return EventFunction( EventClass, Event )
                      end, ErrorHandler )
                  end

                end
              end
            else
              -- The EventClass is not alive anymore, we remove it from the EventHandlers and keep it for Reset().
              self:_RemoveDeadEvent( EventClass, Event.id, SubPriorities[SubscriptionIndex] )
            end

          else

            --- If the EventData is for a GROUP, the call directly the EventClass EventFunction for the UNIT in that GROUP.
            if EventData.EventGroup then

              -- So now the EventClass must be a GROUP class!!! We check if it is still "Alive".
              if EventClass:IsAlive() or
                 Event.id == EVENTS.PlayerEnterUnit or
                 Event.id == EVENTS.Crash or
                 Event.id == EVENTS.Dead or
                 Event.id == EVENTS.RemoveUnit or
                 Event.id == EVENTS.UnitLost then

                -- We can get the name of the EventClass, which is now always a GROUP object.
                local GroupName = EventClass:GetName()

                if ( EventMeta.Side == "I" and GroupName == Event.IniDCSGroupName ) or
                   ( EventMeta.Side == "T" and GroupName == Event.TgtDCSGroupName ) then

                  -- First test if a EventFunction is Set, otherwise search for the default function
                  if EventData.EventFunction then

                    local Result, Value = xpcall(
                      function()
                        return EventData.EventFunction( EventClass, Event, unpack( EventData.Params, 1, EventData.Params.n ) )
                      end, ErrorHandler )

                  else

                    -- There is no EventFunction defined, so try to find if a default OnEvent function is defined on the object.
                    local EventFunction = EventClass[ EventMeta.Event ]
                    if EventFunction and type( EventFunction ) == "function" then

                      -- Now call the default event function.
                      local Result, Value = xpcall(
                        function()
                          return EventFunction( EventClass, Event, unpack( EventData.Params, 1, EventData.Params.n ) )
                        end, ErrorHandler )
                    end
                  end
                end
              else
                -- The EventClass is not alive anymore, we remove it from the EventHandlers...
                --self:RemoveEvent( EventClass, Event.id )
              end
            else

              -- If the EventData is not bound to a specific unit, then call the EventClass EventFunction.
              -- Note that here the EventFunction will need to implement and determine the logic for the relevant source- or target unit, or weapon.
              if not EventData.EventUnit then

                -- First test if a EventFunction is Set, otherwise search for the default function
                if EventData.EventFunction then

                  -- There is an EventFunction defined, so call the EventFunction.
                  local Result, Value = xpcall(
                    function()
                      return EventData.EventFunction( EventClass, Event )
                    end, ErrorHandler )
                else

                  -- There is no EventFunction defined, so try to find if a default OnEvent function is defined on the object.
                  local EventFunction = EventClass[ EventMeta.Event ]
                  if EventFunction and type( EventFunction ) == "function" then

                    -- Now call the default event function.
                    local Result, Value = xpcall(
                      function()
                        local Result, Value = EventFunction( EventClass, Event )
                        return Result, Value
                      end, ErrorHandler )

                  end

                end

              end
            end
          end
        end
      end

    else
      self:T( { EventMeta.Text, Event } )
    end
  else
    if Event.id ~= 61 then --- TODO Event 61 is new, but seems to have no real data to be useable, something like option changed.
      self:E(string.format("WARNING: Could not get EVENTMETA data for event ID=%s! Is this an unknown/new DCS event?", tostring(Event.id)))
    end
  end

  Event = nil
end

--- An object for mission scripts that subscribes to events independently of a specific unit or group.
--
-- Use @{Core.Base#BASE.HandleEvent}() with a named `OnEvent*` method or pass a callback to it.
--
--      MyEventHandler = EVENTHANDLER:New()
--
--      function MyEventHandler:OnEventBirth( EventData )
--        self:I( "Birth: " .. tostring( EventData.IniUnitName ) )
--      end
--
--      MyEventHandler:HandleEvent( EVENTS.Birth )
--      MyEventHandler:HandleEvent( EVENTS.Dead, function( self, EventData )
--        self:I( "Dead: " .. tostring( EventData.IniUnitName ) )
--      end )
--
-- Use @{Core.Base#BASE.UnHandleEvent}() to remove one subscription or
-- @{Core.Base#BASE.EventRemoveAll}() to remove all subscriptions for this handler.
--
-- **Keep a reference to the handler** while it should receive events, for example in a global
-- variable or a field of another object. The dispatcher uses weak keys for subscriptions, so a handler
-- without a strong reference can be garbage-collected while it is subscribed. A registered callback
-- that captures the handler can keep it alive until the subscription is removed.
--
-- Define event methods on an instance or on a derived class. Changes to methods on the
-- `EVENTHANDLER` class table apply only to instances created after the change.
--
-- @type EVENTHANDLER
-- @extends Core.Base#BASE
EVENTHANDLER = {
  ClassName = "EVENTHANDLER",
}

--- Creates a new EVENTHANDLER object with its own ClassID.
-- @param #EVENTHANDLER self
-- @return #EVENTHANDLER The new object.
function EVENTHANDLER:New()
  local self = BASE:Inherit( self, BASE:New() ) -- #EVENTHANDLER
  return self
end
