---- **Core** - SCHEDULEDISPATCHER dispatches the different schedules.
--
-- ===
--
-- Takes care of the creation and dispatching of scheduled functions for SCHEDULER objects.
-- Mission code normally uses @{Core.Scheduler#SCHEDULER} or the BASE schedule methods and does not call this class directly.
--
-- The SCHEDULEDISPATCHER class ensures that:
--
--   - Scheduled functions are planned with the DCS function timer.scheduleFunction() according to the schedule parameters.
--   - A repeat interval of zero schedules a single call. A positive interval schedules subsequent calls.
--   - A one-shot is released after its final call. A repeat with a time limit is released after its first call past the limit.
--   - A repeat within its time limit stays registered when its callback returns `false` or raises an error. Start() can restart it.
--
-- Each planned schedule is identified by a CallID, which @{#SCHEDULEDISPATCHER.AddSchedule}() returns.
-- The SCHEDULER object returns this CallID as ScheduleID from @{Core.Scheduler#SCHEDULER.Schedule}().
--
-- The SCHEDULEDISPATCHER class keeps SCHEDULER objects in memory as follows:
--
--   - A schedule without master object is registered in the PersistentSchedulers table. The SCHEDULER object stays in memory as long as this schedule is registered.
--   - A schedule *with* a master object is registered in the weak ObjectSchedulers table. The KeepAlive table keeps the SCHEDULER object alive,
--     as long as the SCHEDULER object has registered schedules, planned or stopped. Each schedule keeps its master object, function and arguments.
--     Pending schedules therefore still run when the mission no longer references the master object.
--   - Releasing one schedule drops its references to the callback, arguments and master object.
--     The master can be collected once other references are gone, even when the same SCHEDULER still has other schedules.
--   - After the last registered schedule is released, the dispatcher also drops its reference to the SCHEDULER object.
--
-- ===
--
-- ### Contributions: -
-- ### Authors: FlightControl : Design & Programming
--
-- @module Core.ScheduleDispatcher
-- @image Core_Schedule_Dispatcher.JPG

--- SCHEDULEDISPATCHER class.
-- @type SCHEDULEDISPATCHER
-- @field #string ClassName Name of the class.
-- @field #number CallID Counter of planned schedules, used to create unique CallIDs.
-- @field #table PersistentSchedulers Schedulers of schedules without master object, indexed by CallID.
-- @field #table ObjectSchedulers Schedulers of schedules with master object, indexed by CallID. Weak values.
-- @field #table KeepAlive Strong references added by schedules with a master object (Scheduler -> true). The entry stays until the scheduler's last registered schedule is released.
-- @field #table Schedule Registered schedules: Scheduler -> { CallID -> #SCHEDULEDISPATCHER.ScheduleData }. Weak keys.
-- @extends Core.Base#BASE

--- The SCHEDULEDISPATCHER structure
-- @type SCHEDULEDISPATCHER
SCHEDULEDISPATCHER = {
  ClassName = "SCHEDULEDISPATCHER",
  CallID = 0,
  PersistentSchedulers = {},
  ObjectSchedulers = {},
  Schedule = nil,
}

--- Data of one registered schedule.
-- @type SCHEDULEDISPATCHER.ScheduleData
-- @field #table MasterObject Master object passed as first argument to the function, or nil.
-- @field #function Function The schedule function to be called.
-- @field #table Arguments Schedule function arguments.
-- @field #number Start Delay in seconds from Start() until the first call.
-- @field #number Repeat Repeat interval in seconds. 0 means the schedule is called once.
-- @field #number Randomize Randomization factor [0,1] of the repeat interval.
-- @field #number Stop Time limit in seconds, counted from the last Start(). nil or 0 means no limit.
-- @field #number StartTime Mission time in seconds when the schedule was last started.
-- @field #number ScheduleID DCS timer ID while the schedule is planned, nil while it is stopped.
-- @field #function CallHandler Function passed to the DCS timer.scheduleFunction().
-- @field #table Info Original planning location used by @{Core.Scheduler#SCHEDULER.ShowTrace}(), with name, source and currentline when available.

--- Create a new schedule dispatcher object.
-- @param #SCHEDULEDISPATCHER self
-- @return #SCHEDULEDISPATCHER self
function SCHEDULEDISPATCHER:New()
  local self = BASE:Inherit( self, BASE:New() )
  self:F3()
  return self
end

--- Adds a schedule to the dispatcher and plans it immediately.
-- If a master object is given, the schedule keeps it in memory until the schedule has ended or was removed.
-- When the Lua debug library is available, the dispatcher records the planning location for later tracing.
-- @param #SCHEDULEDISPATCHER self
-- @param Core.Scheduler#SCHEDULER Scheduler Scheduler object.
-- @param #function ScheduleFunction Function to be called.
-- @param #table ScheduleArguments (Optional) Table of arguments passed to the ScheduleFunction.
-- @param #number Start (Optional) Delay in seconds until the first call. Default 0, that is the next possible time.
-- @param #number Repeat (Optional) Repeat interval in seconds. Default 0, that is the function is called once.
-- @param #number Randomize (Optional) Randomization factor [0,1]. The repeat interval varies by up to +/- Randomize * Repeat / 2. Default 0.
-- @param #number Stop (Optional) Time limit in seconds, counted from the start. The schedule ends after the first call later than this. Default no limit.
-- @param #number TraceLevel (Optional) Stack depth used to record the planning location. Defaults to 2.
-- @param #boolean Fsm (Optional) Legacy FSM flag included in trace output.
-- @param #table MasterObject (Optional) Master object of this schedule. If given, it is passed as first argument to the ScheduleFunction, and the schedule is bound to it.
-- @return #string CallID of the new schedule.
function SCHEDULEDISPATCHER:AddSchedule( Scheduler, ScheduleFunction, ScheduleArguments, Start, Repeat, Randomize, Stop, TraceLevel, Fsm, MasterObject )
  self:F2( { Scheduler, ScheduleFunction, ScheduleArguments, Start, Repeat, Randomize, Stop, TraceLevel, Fsm } )

  -- A missing start delay means the next possible time.
  Start = Start or 0

  -- Increase counter.
  self.CallID = self.CallID + 1

  -- Create ID.
  local CallID = self.CallID .. "#" .. (MasterObject and MasterObject.GetClassNameAndID and MasterObject:GetClassNameAndID() or "") or ""

  if self:IsTrace( 2 ) then
    self:T2( string.format( "Adding schedule #%d CallID=%s", self.CallID, CallID ) )
  end

  -- Initialize PersistentSchedulers
  self.PersistentSchedulers = self.PersistentSchedulers or {}

  -- Index object schedules by CallID with weak scheduler values. KeepAlive holds the strong scheduler reference.
  self.ObjectSchedulers = self.ObjectSchedulers or setmetatable( {}, { __mode = "v" } )

  if MasterObject then
    --env.info("FF Object Scheduler")
    self.ObjectSchedulers[CallID] = Scheduler
    self.KeepAlive = self.KeepAlive or {}
    self.KeepAlive[Scheduler] = true
    if self:IsTrace( 3 ) then
      self:F3( { CallID = CallID, ObjectScheduler = tostring( self.ObjectSchedulers[CallID] ), MasterObject = tostring( MasterObject ) } )
    end
  else
    --env.info("FF Persistent Scheduler")
    self.PersistentSchedulers[CallID] = Scheduler
    self:F3( { CallID = CallID, PersistentScheduler = self.PersistentSchedulers[CallID] } )
  end

  self.Schedule = self.Schedule or setmetatable( {}, { __mode = "k" } )
  self.Schedule[Scheduler] = self.Schedule[Scheduler] or {}
  self.Schedule[Scheduler][CallID] = {} -- #SCHEDULEDISPATCHER.ScheduleData
  self.Schedule[Scheduler][CallID].MasterObject = MasterObject
  self.Schedule[Scheduler][CallID].Function = ScheduleFunction
  self.Schedule[Scheduler][CallID].Arguments = ScheduleArguments
  self.Schedule[Scheduler][CallID].StartTime = timer.getTime() + Start
  self.Schedule[Scheduler][CallID].Start = Start + 0.001
  self.Schedule[Scheduler][CallID].Repeat = Repeat or 0
  self.Schedule[Scheduler][CallID].Randomize = Randomize or 0
  self.Schedule[Scheduler][CallID].Stop = Stop

  -- Trace information: the call is executed later, so the source location where it was planned is stored now.
  -- TraceLevel is the level in the call stack of this planning call. It differs for SCHEDULER:New(), SCHEDULER:Schedule(), BASE:ScheduleOnce(), FSM:__Event() etc.
  -- FSM events are tail calls, so their name is taken from one level lower in the call stack, if available.

  local Info = {}

  if debug then
    TraceLevel = TraceLevel or 2
    Info = debug.getinfo( TraceLevel, "nlS" )
    local name_fsm = debug.getinfo( TraceLevel - 1, "n" ).name -- #string
    if name_fsm then
      Info.name = name_fsm
    end
  end

  -- Keep the planning location with the schedule, so a restart after Stop() can still show it.
  self.Schedule[Scheduler][CallID].Info = Info

  self:T3( self.Schedule[Scheduler][CallID] )

  --- Function passed to the DCS timer.scheduleFunction()
  self.Schedule[Scheduler][CallID].CallHandler = function( Params )

    local CallID = Params.CallID
    local Info = Params.Info or {}
    local Source = Info.source or "?"
    local Line = Info.currentline or "?"
    local Name = Info.name or "?"

    local ErrorHandler = function( errmsg )
      env.info( "Error in timer function: " .. tostring( errmsg ) )
      if BASE.Debug ~= nil then
        env.info( BASE.Debug.traceback() )
      end
      return errmsg
    end

    -- Get object or persistent scheduler object.
    local Scheduler = self.ObjectSchedulers[CallID] -- Core.Scheduler#SCHEDULER
    if not Scheduler then
      Scheduler = self.PersistentSchedulers[CallID]
    end

    -- self:T3( { Scheduler = Scheduler } )

    -- Schedule object.
    local Schedules = Scheduler and self.Schedule and self.Schedule[Scheduler]
    local Schedule = Schedules and Schedules[CallID] -- #SCHEDULEDISPATCHER.ScheduleData

    if Scheduler and Schedule then

      -- self:T3( { Schedule = Schedule } )

      local SchedulerObject = Schedule.MasterObject -- The master object given to SCHEDULER:Schedule() for this schedule, or nil.
      local ShowTrace       = Scheduler.ShowTraceOn


      local ScheduleFunction  = Schedule.Function
      local ScheduleArguments = Schedule.Arguments or {}
      local Start             = Schedule.Start
      local Repeat            = Schedule.Repeat or 0
      local Randomize         = Schedule.Randomize or 0
      local Stop              = Schedule.Stop or 0
      local ScheduleID        = Schedule.ScheduleID

      local Prefix = (Repeat == 0) and "--->" or "+++>"

      local Status, Result
      -- self:E( { SchedulerObject = SchedulerObject } )
      if SchedulerObject then
        local function Timer()
          if ShowTrace then
            -- ShowTrace() writes through the master object. A plain Lua table without T() uses the dispatcher instead.
            -- The master object is only read here, inside the protected call and with ShowTrace() active.
            local TraceObject = self
            if type( SchedulerObject ) == "table" and type( SchedulerObject.T ) == "function" then
              TraceObject = SchedulerObject
            end
            TraceObject:T( Prefix .. Name .. ":" .. Line .. " (" .. Source .. ")" )
          end
          -- The master object is passed as first parameter. A few :Schedule() calls in MOOSE expect this currently. But in principle it should be removed.
          return ScheduleFunction( SchedulerObject, unpack( ScheduleArguments ) ) 
        end
        Status, Result = xpcall( Timer, ErrorHandler )
      else
        local function Timer()
          if ShowTrace then
            self:T( Prefix .. Name .. ":" .. Line .. " (" .. Source .. ")" )
          end
          return ScheduleFunction( unpack( ScheduleArguments ) )
        end
        Status, Result = xpcall( Timer, ErrorHandler )
      end

      local CurrentTime = timer.getTime()
      local StartTime = Schedule.StartTime

      -- Debug info. Each scheduled call passes here, so the table is only built for an active trace.
      if self:IsTrace( 3 ) then
        self:F3( { CallID = CallID, ScheduleID = ScheduleID, Master = tostring( Schedule.MasterObject ), CurrentTime = CurrentTime, StartTime = StartTime, Start = Start, Repeat = Repeat, Randomize = Randomize, Stop = Stop } )
      end

      -- The function may have stopped, removed or restarted its own schedule. Then this timer run must not plan it again.
      if Schedules[CallID] ~= Schedule or Schedule.ScheduleID ~= ScheduleID then
        if Repeat == 0 and Schedules[CallID] == Schedule and not Schedule.ScheduleID then
          -- A once schedule stopped by its own function has run and is released.
          self:_Reclaim( Scheduler, CallID )
        end
        return nil
      end

      if Repeat == 0 or (Stop ~= 0 and CurrentTime > StartTime + Stop) then
        -- The schedule has ended: it ran once or reached its stop time.
        self:_Reclaim( Scheduler, CallID )
      elseif Status and Result ~= false then
        -- Plan the next call. The randomization varies the interval by up to +/- Randomize * Repeat / 2.
        local ScheduleTime = CurrentTime + Repeat + (math.random() - 0.5) * Randomize * Repeat + 0.0001 -- Accuracy
        return ScheduleTime -- returns the next time the function needs to be called.
      else
        -- The function returned false or raised an error. The schedule stays registered and can be restarted with Start().
        self:Stop( Scheduler, CallID )
      end
    else
      self:I( "<<<>" .. Name .. ":" .. Line .. " (" .. Source .. ")" )
    end

    return nil
  end

  self:Start( Scheduler, CallID, Info )

  return CallID
end

--- Removes a schedule. The planned call is cancelled and the schedule is released.
-- @param #SCHEDULEDISPATCHER self
-- @param Core.Scheduler#SCHEDULER Scheduler Scheduler object.
-- @param #string CallID (Optional) Call ID of a schedule registered with Scheduler. Nil, unknown IDs and IDs belonging to another scheduler are ignored.
function SCHEDULEDISPATCHER:RemoveSchedule( Scheduler, CallID )
  self:F2( { Remove = CallID, Scheduler = Scheduler } )

  if CallID then
    self:_Reclaim( Scheduler, CallID )
  end
end

--- Starts a stopped schedule, or all stopped schedules of a scheduler.
-- The first call follows after the start delay of the schedule, and the time limit is counted from now. Planned schedules are not changed.
-- @param #SCHEDULEDISPATCHER self
-- @param Core.Scheduler#SCHEDULER Scheduler Scheduler object.
-- @param #string CallID (Optional) ID of the stopped schedule to start. Omit it to start all stopped schedules of this scheduler.
-- @param #table Info (Optional) Trace location for this start, with name, source and currentline. Defaults to each schedule's stored planning location.
function SCHEDULEDISPATCHER:Start( Scheduler, CallID, Info )
  self:F2( { Start = CallID, Scheduler = Scheduler } )

  local Schedules = self.Schedule and self.Schedule[Scheduler]

  if CallID then

    local Schedule = Schedules and Schedules[CallID] -- #SCHEDULEDISPATCHER.ScheduleData

    -- Only start when there is no ScheduleID defined!
    -- This prevents to "Start" the scheduler twice with the same CallID...
    if Schedule and not Schedule.ScheduleID then

      -- Current time in seconds.
      local Tnow = timer.getTime()

      Schedule.StartTime = Tnow -- Set the StartTime field to indicate when the scheduler started.

      -- Start DCS schedule function https://wiki.hoggitworld.com/view/DCS_func_scheduleFunction
      Schedule.ScheduleID = timer.scheduleFunction( Schedule.CallHandler, { CallID = CallID, Info = Info or Schedule.Info }, Tnow + Schedule.Start )

      if self:IsTrace( 1 ) then
        self:T( string.format( "Starting SCHEDULEDISPATCHER Call ID=%s ==> Schedule ID=%s", tostring( CallID ), tostring( Schedule.ScheduleID ) ) )
      end
    end

  else

    -- Recursive.
    for CallID, Schedule in pairs( Schedules or {} ) do
      self:Start( Scheduler, CallID, Info ) -- Recursive
    end

  end
end

--- Stops a planned schedule, or all planned schedules of a scheduler.
-- A stopped schedule stays registered and can be restarted with Start(). Use RemoveSchedule() or Clear() to release it.
-- @param #SCHEDULEDISPATCHER self
-- @param Core.Scheduler#SCHEDULER Scheduler Scheduler object.
-- @param #string CallID (Optional) Call ID. If nil, all schedules of the scheduler are stopped.
function SCHEDULEDISPATCHER:Stop( Scheduler, CallID )
  self:F2( { Stop = CallID, Scheduler = Scheduler } )

  local Schedules = self.Schedule and self.Schedule[Scheduler]

  if CallID then

    local Schedule = Schedules and Schedules[CallID] -- #SCHEDULEDISPATCHER.ScheduleData

    -- Only stop when there is a ScheduleID defined for the CallID. So, when the scheduler was stopped before, do nothing.
    if Schedule and Schedule.ScheduleID then

      if self:IsTrace( 1 ) then
        self:T( string.format( "SCHEDULEDISPATCHER stopping scheduler CallID=%s, ScheduleID=%s", tostring( CallID ), tostring( Schedule.ScheduleID ) ) )
      end

      -- Remove schedule function https://wiki.hoggitworld.com/view/DCS_func_removeFunction
      timer.removeFunction( Schedule.ScheduleID )

      Schedule.ScheduleID = nil

    else
      if self:IsTrace( 1 ) then
        self:T( string.format( "Error no ScheduleID for CallID=%s", tostring( CallID ) ) )
      end
    end

  else

    for CallID, Schedule in pairs( Schedules or {} ) do
      self:Stop( Scheduler, CallID ) -- Recursive
    end

  end
end

--- Checks whether a schedule of a scheduler is registered, either planned or stopped.
-- @param #SCHEDULEDISPATCHER self
-- @param Core.Scheduler#SCHEDULER Scheduler Scheduler object.
-- @param #string CallID Call ID.
-- @return #boolean True if the schedule is registered.
function SCHEDULEDISPATCHER:HasSchedule( Scheduler, CallID )
  local Schedules = self.Schedule and self.Schedule[Scheduler]
  return ( Schedules and CallID and Schedules[CallID] ) ~= nil
end

--- Removes all schedules of a scheduler. The planned calls are cancelled and the schedules are released.
-- @param #SCHEDULEDISPATCHER self
-- @param Core.Scheduler#SCHEDULER Scheduler Scheduler object.
function SCHEDULEDISPATCHER:Clear( Scheduler )
  self:F2( { Scheduler = Scheduler } )

  local Schedules = self.Schedule and self.Schedule[Scheduler]
  if Schedules then
    for CallID, Schedule in pairs( Schedules ) do
      self:_Reclaim( Scheduler, CallID )
    end
  end
  if self.KeepAlive then
    self.KeepAlive[Scheduler] = nil
  end
end

--- Enable per-call tracing on a scheduler, subject to the BASE trace settings. See @{Core.Scheduler#SCHEDULER.ShowTrace}().
-- @param #SCHEDULEDISPATCHER self
-- @param Core.Scheduler#SCHEDULER Scheduler Scheduler object.
function SCHEDULEDISPATCHER:ShowTrace( Scheduler )
  self:F2( { Scheduler = Scheduler } )
  Scheduler.ShowTraceOn = true
end

--- Disable the scheduler's additional per-call trace entries.
-- @param #SCHEDULEDISPATCHER self
-- @param Core.Scheduler#SCHEDULER Scheduler Scheduler object.
function SCHEDULEDISPATCHER:NoTrace( Scheduler )
  self:F2( { Scheduler = Scheduler } )
  Scheduler.ShowTraceOn = false
end

--- Stops and releases a schedule. If it was the last schedule of the scheduler, the dispatcher no longer keeps the scheduler alive.
-- Does nothing if the schedule is not registered for this scheduler, for example a CallID of another scheduler.
-- @param #SCHEDULEDISPATCHER self
-- @param Core.Scheduler#SCHEDULER Scheduler Scheduler object.
-- @param #string CallID Call ID.
function SCHEDULEDISPATCHER:_Reclaim( Scheduler, CallID )
  local Schedules = self.Schedule and self.Schedule[Scheduler]
  if not ( Schedules and Schedules[CallID] ) then
    -- The CallID could belong to another scheduler. Its entries in ObjectSchedulers and PersistentSchedulers must stay.
    return
  end
  self:Stop( Scheduler, CallID )                          -- remove DCS timer, nil ScheduleID
  if Schedules then
    Schedules[CallID] = nil
    if next( Schedules ) == nil then
      -- Without registered schedules, the dispatcher no longer keeps the scheduler and its master object alive.
      self.Schedule[Scheduler] = nil
      if self.KeepAlive then
        self.KeepAlive[Scheduler] = nil
      end
    end
  end
  if self.ObjectSchedulers then
    self.ObjectSchedulers[CallID] = nil
  end
  if self.PersistentSchedulers then
    self.PersistentSchedulers[CallID] = nil
  end
end
