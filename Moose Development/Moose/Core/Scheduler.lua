--- **Core** - Prepares and handles the execution of functions over scheduled time (intervals).
--
-- ===
-- 
-- ## Features:
--
--   * Schedule functions over time,
--   * optionally in an optional specified time interval,
--   * optionally **repeating** with a specified time repeat interval,
--   * optionally **randomizing** with a specified time interval randomization factor,
--   * optionally **stop** the repeating after a specified time interval.
--
-- ===
--
-- # Demo Missions
-- 
-- ### [SCHEDULER Demo Missions](https://github.com/FlightControl-Master/MOOSE_MISSIONS/tree/master/Core/Scheduler)
--
-- ===
--
-- # YouTube Channel
--
-- ### None
--
-- ===
--
-- ### Contributions:
--
--   * FlightControl : Concept & Testing
--
-- ### Authors:
--
--   * FlightControl : Design & Programming
--
-- ===
--
-- @module Core.Scheduler
-- @image Core_Scheduler.JPG

--- The SCHEDULER class
-- @type SCHEDULER
-- @field #table Schedules Not used. The schedules are registered in the @{Core.ScheduleDispatcher#SCHEDULEDISPATCHER}.
-- @field #table MasterObject Not used. Each schedule keeps its own master object given to @{#SCHEDULER.New}() or @{#SCHEDULER.Schedule}(), so the SCHEDULER does not keep it after the schedule has ended.
-- @field #boolean ShowTraceOn Enables additional level 1 messages for scheduled calls, subject to the BASE trace settings.
-- Set with @{#SCHEDULER.ShowTrace}() and @{#SCHEDULER.NoTrace}(). Defaults to false.
-- @extends Core.Base#BASE

--- Calls functions after a delay, once or repeatedly, with an optional randomized interval and an optional time limit.
--
-- A SCHEDULER can manage **multiple** schedules. Each schedule has a unique **ScheduleID**,
-- returned by @{#SCHEDULER.New}() and @{#SCHEDULER.Schedule}(). Keep the ScheduleID to stop, restart or remove that schedule later.
--
-- A schedule is planned as soon as it is created. It does not need a separate call of @{#SCHEDULER.Start}().
-- The scheduled function runs in a protected call: an error is written to the DCS log and does not stop the mission.
--
-- ## Create a SCHEDULER
--
-- @{#SCHEDULER.New}() returns two values:
--
--  1. The SCHEDULER object.
--  2. The ScheduleID of the schedule planned by New(), or nil if no function was given.
--
-- ### Without a schedule
--
--     local MyScheduler = SCHEDULER:New( nil )
--     local ScheduleID = MyScheduler:Schedule( nil, MyFunction, { "a", "b" }, 10 )
--
-- New() only creates the SCHEDULER. The schedule is planned later with @{#SCHEDULER.Schedule}().
-- MyFunction( "a", "b" ) is called after 10 seconds.
--
-- ### With a schedule
--
--     local MyScheduler, ScheduleID = SCHEDULER:New( nil, MyFunction, { "a", "b" }, 10 )
--
-- New() creates the SCHEDULER and plans the first schedule with the same parameters as @{#SCHEDULER.Schedule}().
--
-- ## Master object
--
-- The first parameter of @{#SCHEDULER.New}() and @{#SCHEDULER.Schedule}() is the master object of that schedule.
-- If it is given, it is passed as first argument to the scheduled function, before the arguments of the argument table.
-- Each schedule keeps its own master object, so several schedules of one SCHEDULER can have different master objects or none.
--
--     local MyZone = ZONE:New( "ZoneName" )
--     local MyScheduler, ScheduleID = SCHEDULER:New( MyZone, ZONE.GetName, {}, 5 )
--     -- After 5 seconds: ZONE.GetName( MyZone )
--
-- ## Memory
--
-- While a schedule is registered, planned or stopped, it keeps its function, its arguments and its master object in memory,
-- even when the mission no longer references them. A schedule is released when:
--
--   * a one-shot finishes its final call, including a call that raises an error,
--   * a repeating schedule finishes after its time limit,
--   * it is removed with @{#SCHEDULER.Remove}(), @{#SCHEDULER.Clear}() or `Stop( ScheduleID, true )`.
--
-- Releasing a schedule drops its references to the callback, arguments and master object.
-- Its master object can be collected once any other references are gone, even while other schedules of the same SCHEDULER run.
-- A pending one-shot can be paused with Stop(). Use Remove() or Stop() with the second parameter set to true to cancel it and release its arguments.
--
-- ## Stop and restart
--
--  * @{#SCHEDULER.Stop}(): Stops all schedules of the SCHEDULER, or only the schedule with the given ScheduleID.
--    A stopped schedule stays registered and can be restarted. With the second parameter true, the schedules are also released, like with Remove() or Clear().
--  * @{#SCHEDULER.Start}(): Restarts all stopped schedules of the SCHEDULER, or only the schedule with the given ScheduleID.
--    A restarted schedule waits its Start delay again, and its Stop time counts from the restart. A schedule that is already planned is not planned twice.
--  * @{#SCHEDULER.Remove}(): Stops and releases the schedule with the given ScheduleID.
--  * @{#SCHEDULER.Clear}(): Stops and releases all schedules of the SCHEDULER.
--  * @{#SCHEDULER.HasSchedule}(): Checks whether a schedule is still registered, including while it is stopped.
--
-- Returning any value other than `false`, including `nil`, allows a repeating schedule to continue.
-- A `false` result or an error stops a repeat that is still within its time limit. It stays registered and can be restarted with @{#SCHEDULER.Start}().
-- A callback can call these methods on its own schedule. Stop(), Remove() and Clear() affect future calls, and a callback already running continues to completion.
--
--     local MyScheduler, ScheduleID = SCHEDULER:New( nil, MyFunction, {}, 10, 10 )
--     ...
--     MyScheduler:Stop( ScheduleID )
--     ...
--     MyScheduler:Start( ScheduleID )  -- First call 10 seconds later, then every 10 seconds.
--     ...
--     MyScheduler:Stop( ScheduleID, true )  -- Stop and release this schedule.
--
-- ## Schedule parameters
--
-- ### Once, as soon as possible
--
--     ScheduleID = MyScheduler:Schedule( nil, MyFunction, {} )
--
-- MyFunction is called once at the next possible time, usually within the next simulation frame.
--
-- ### Once, after a delay
--
--     ScheduleID = MyScheduler:Schedule( nil, MyFunction, {}, 10 )
--
-- MyFunction is called once after 10 seconds.
--
-- ### Repeating
--
--     ScheduleID = MyScheduler:Schedule( nil, MyFunction, {}, 10, 60 )
--
-- MyFunction is called after 10 seconds and then every 60 seconds.
--
-- ### Repeating with randomization
--
--     ScheduleID = MyScheduler:Schedule( nil, MyFunction, {}, 10, 60, 0.5 )
--
-- MyFunction is called after 10 seconds. The interval to each next call is randomized with the factor **0.5**:
-- it varies between **60 - ( 60 * 0.5 / 2 )** and **60 + ( 60 * 0.5 / 2 )**, which is between **45** and **75** seconds in this example.
--
-- ### Repeating with randomization and a time limit
--
--     ScheduleID = MyScheduler:Schedule( nil, MyFunction, {}, 10, 60, 0.5, 300 )
--
-- This repeat has a time limit of **300** seconds from its last start.
-- The dispatcher checks the limit after each call and releases the schedule after the first call past the limit.
--
-- @field #SCHEDULER
SCHEDULER = {
  ClassName = "SCHEDULER",
  Schedules = {},
  MasterObject = nil,
  ShowTraceOn = false,
}

--- Creates a SCHEDULER and, if a function is given, plans its first schedule.
-- The parameters after MasterObject are the same as for @{#SCHEDULER.Schedule}().
-- @param #SCHEDULER self
-- @param #table MasterObject (Optional) Master object of the first schedule. If given, it is passed as first argument to SchedulerFunction.
-- @param #function SchedulerFunction (Optional) Function to call. Without it, no schedule is planned.
-- @param #table SchedulerArguments (Optional) Arguments passed to SchedulerFunction, given as a table { Arg1, Arg2, ... }.
-- @param #number Start (Optional) Delay in seconds before the first call. Default 0.
-- @param #number Repeat (Optional) Interval in seconds between the calls. Default 0, which calls the function once.
-- @param #number RandomizeFactor (Optional) Randomization factor between 0 and 1. The Repeat interval varies by up to +/- RandomizeFactor * Repeat / 2. Default 0.
-- @param #number Stop (Optional) Time limit in seconds, counted from the start of the schedule. Default 0, which means no limit.
-- @return #SCHEDULER self
-- @return #string The ScheduleID of the planned schedule, or nil if no SchedulerFunction was given.
function SCHEDULER:New( MasterObject, SchedulerFunction, SchedulerArguments, Start, Repeat, RandomizeFactor, Stop )

  local self = BASE:Inherit( self, BASE:New() ) -- #SCHEDULER
  self:F2( { Start, Repeat, RandomizeFactor, Stop } )

  local ScheduleID = nil

  -- The master object is stored with the schedule only, so the scheduler does not keep it after the schedule has ended.
  -- The switch has its own name, so it does not hide the method SCHEDULER:ShowTrace().
  self.ShowTraceOn = false

  if SchedulerFunction then
    ScheduleID = self:Schedule( MasterObject, SchedulerFunction, SchedulerArguments, Start, Repeat, RandomizeFactor, Stop, 3 )
  end

  return self, ScheduleID
end

--- Registers and starts a new schedule. The first call runs after the start delay.
-- Returning `false` or raising an error stops a repeating schedule within its time limit and leaves it registered for @{#SCHEDULER.Start}().
-- @param #SCHEDULER self
-- @param #table MasterObject (Optional) Master object of this schedule. If given, it is passed as first argument to SchedulerFunction, and the schedule keeps the object in memory while it is registered.
-- @param #function SchedulerFunction Function to call.
-- @param #table SchedulerArguments (Optional) Arguments passed to SchedulerFunction, given as a table { Arg1, Arg2, ... }.
-- @param #number Start (Optional) Delay in seconds before the first call. Default 0.
-- @param #number Repeat (Optional) Interval in seconds between the calls. Default 0, which calls the function once.
-- @param #number RandomizeFactor (Optional) Randomization factor between 0 and 1. The Repeat interval varies by up to +/- RandomizeFactor * Repeat / 2. Default 0.
-- @param #number Stop (Optional) Time limit in seconds, counted from the start of the schedule. The limit is checked after each call. Default 0, which means no limit.
-- @param #number TraceLevel (Optional) Stack depth used to record the planning location for @{#SCHEDULER.ShowTrace}(). Defaults to 3, the caller of this method.
-- @param #boolean Fsm (Optional) Legacy FSM flag included in trace output.
-- @return #string The ScheduleID of the planned schedule.
function SCHEDULER:Schedule( MasterObject, SchedulerFunction, SchedulerArguments, Start, Repeat, RandomizeFactor, Stop, TraceLevel, Fsm )
  self:F2( { Start, Repeat, RandomizeFactor, Stop } )
  self:T3( { SchedulerArguments } )

  -- Debug info. Each delayed FSM event passes here, so the text is only built for an active trace.
  if self:IsTrace( 3 ) then
    local ObjectName = "-"
    if MasterObject and MasterObject.ClassName and MasterObject.ClassID then
      ObjectName = MasterObject.ClassName .. MasterObject.ClassID
    end
    self:F3( { "Schedule :", ObjectName, tostring( MasterObject ), Start, Repeat, RandomizeFactor, Stop } )
  end

  -- Add schedule. The master object is stored with this schedule only, so the scheduler does not keep it after the schedule has ended.
  local ScheduleID = _SCHEDULEDISPATCHER:AddSchedule( self,
                                                      SchedulerFunction,
                                                      SchedulerArguments,
                                                      Start,
                                                      Repeat,
                                                      RandomizeFactor,
                                                      Stop,
                                                      TraceLevel or 3,
                                                      Fsm,
                                                      MasterObject
                                                    )

  return ScheduleID
end

--- Restarts stopped schedules.
-- A restarted schedule waits its Start delay again, and its Stop time counts from the restart. A schedule that is already planned is not planned twice.
-- Released schedules cannot be restarted.
-- The schedule retains its original planning location for @{#SCHEDULER.ShowTrace}().
-- @param #SCHEDULER self
-- @param #string ScheduleID (Optional) ID of a stopped schedule to restart. Omit it to restart all stopped schedules of this SCHEDULER.
function SCHEDULER:Start( ScheduleID )
  self:F3( { ScheduleID } )
  if self:IsTrace( 1 ) then
    self:T( string.format( "Starting scheduler ID=%s", tostring( ScheduleID ) ) )
  end
  _SCHEDULEDISPATCHER:Start( self, ScheduleID )
end

--- Stops schedules. Without Remove, a stopped schedule stays registered and keeps its function, arguments and master object in memory.
-- It can be restarted with @{#SCHEDULER.Start}(). With Remove, the schedules are also released and cannot be restarted.
-- @param #SCHEDULER self
-- @param #string ScheduleID (Optional) ScheduleID of the schedule to stop. If nil, all schedules of this SCHEDULER are stopped.
-- @param #boolean Remove (Optional) If true, the schedule is also released, like with @{#SCHEDULER.Remove}(). With ScheduleID nil, all schedules are released, like with @{#SCHEDULER.Clear}(). Default false.
function SCHEDULER:Stop( ScheduleID, Remove )
  self:F3( { ScheduleID, Remove } )
  if self:IsTrace( 1 ) then
    self:T( string.format( "Stopping scheduler ID=%s Remove=%s", tostring( ScheduleID ), tostring( Remove ) ) )
  end
  if Remove then
    if ScheduleID then
      _SCHEDULEDISPATCHER:RemoveSchedule( self, ScheduleID )
    else
      _SCHEDULEDISPATCHER:Clear( self )
    end
  else
    _SCHEDULEDISPATCHER:Stop( self, ScheduleID )
  end
end

--- Stops and releases a schedule. It cannot be restarted afterwards.
-- @param #SCHEDULER self
-- @param #string ScheduleID (Optional) ID of a schedule registered with this SCHEDULER. Nil, unknown IDs and IDs belonging to another scheduler are ignored.
function SCHEDULER:Remove( ScheduleID )
  self:F3( { ScheduleID } )
  if self:IsTrace( 1 ) then
    self:T( string.format( "Removing scheduler ID=%s", tostring( ScheduleID ) ) )
  end
  _SCHEDULEDISPATCHER:RemoveSchedule( self, ScheduleID )
end

--- Checks whether a schedule is registered, either planned or stopped.
-- Finished and removed schedules are no longer registered.
-- @param #SCHEDULER self
-- @param #string ScheduleID Schedule ID returned by @{#SCHEDULER.New}() or @{#SCHEDULER.Schedule}().
-- @return #boolean True if this SCHEDULER still has the schedule registered.
function SCHEDULER:HasSchedule( ScheduleID )
  return _SCHEDULEDISPATCHER:HasSchedule( self, ScheduleID )
end

--- Stops and releases all schedules of this SCHEDULER. They cannot be restarted afterwards.
-- @param #SCHEDULER self
function SCHEDULER:Clear()
  self:F3()
  self:T( string.format( "Clearing scheduler" ) )
  _SCHEDULEDISPATCHER:Clear( self )
end

--- Enable an additional level 1 trace entry for each subsequent scheduled call.
-- For a MOOSE master object, select its class. For schedules without a master object, select `SCHEDULEDISPATCHER`.
-- The normal BASE trace switch and filters apply.
-- The dispatcher records the planning location when the Lua debug library is available, even if tracing is off at that point.
-- The same location is shown after a stopped schedule is restarted.
-- @param #SCHEDULER self
-- @usage
--   BASE:TraceOn()
--   BASE:TraceClass( "SCHEDULEDISPATCHER" )
--   local Scheduler = SCHEDULER:New()
--   local ScheduleID = Scheduler:Schedule( nil, function() end, {}, 5, 10 )
--   Scheduler:ShowTrace()
function SCHEDULER:ShowTrace()
  _SCHEDULEDISPATCHER:ShowTrace( self )
end

--- Disable the additional per-call trace entries enabled by @{#SCHEDULER.ShowTrace}().
-- @param #SCHEDULER self
function SCHEDULER:NoTrace()
  _SCHEDULEDISPATCHER:NoTrace( self )
end
