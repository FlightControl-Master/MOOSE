--- **Core** - Timer scheduler.
--
-- **Main Features:**
--
--    * Delay function calls
--    * Easy set up and little overhead
--    * Set start, stop and time interval
--    * Define max function calls
--
-- ===
--
-- ### Author: **funkyfranky**
-- @module Core.Timer
-- @image Core_Scheduler.JPG


--- TIMER class.
-- @type TIMER
-- @field #string ClassName Name of the class.
-- @field #string lid Class id string for output to DCS log file.
-- @field #number tid Timer ID returned by the DCS API function.
-- @field #number uid Unique ID of the timer.
-- @field #function func Timer function.
-- @field #table para Parameters passed to the timer function, with their count in `n`.
-- @field #function call Calls the timer function with its parameters.
-- @field #number Tstart Mission time of the first function call in seconds.
-- @field #number Tstop Mission time in seconds after which the function is not called any more. `nil` if there is no stop time.
-- @field #number Tnext Mission time of the pending function call in seconds.
-- @field #boolean stopPending If `true`, the pending call only ends the run at the stop time.
-- @field #number dT Time interval between function calls in seconds.
-- @field #number ncalls Counter of function calls in the current run.
-- @field #number generation Number of the current run. Increased by every start.
-- @field #number nativeToken Number of the current native timer. Increased by every scheduling, so older native timers are ignored.
-- @field #number ncallsMax Max number of function calls. If reached, timer is stopped.
-- @field #boolean isrunning If `true`, timer is running. Else it was not started yet or was stopped.
-- @extends Core.Base#BASE

--- *Better three hours too soon than a minute too late.* - William Shakespeare
--
-- ===
--
-- # The TIMER Concept
-- 
-- The TIMER class is the little sister of the @{Core.Scheduler#SCHEDULER} class. It does the same thing but is a bit easier to use and has less overhead. It should be sufficient in many cases.
-- 
-- It provides an easy interface to the DCS [timer.scheduleFunction](https://wiki.hoggitworld.com/view/DCS_func_scheduleFunction).
-- 
-- # Construction
-- 
-- A new TIMER is created by the @{#TIMER.New}(*func*, *...*) function
-- 
--     local mytimer=TIMER:New(myfunction, a, b)
--     
-- The first parameter *func* is the function that is called followed by the necessary comma separated parameters that are passed to that function.
-- All parameters are passed, including `nil` values. The function receives only these parameters, neither the timer nor the current time.
-- Its return value is ignored. Unlike @{Core.Scheduler#SCHEDULER}, returning `false` does not stop the timer.
--
-- To call a method of an object, pass the method and the object as first parameter
--
--     self.timerStatus=TIMER:New(self._Status, self)
-- 
-- ## Starting the Timer
-- 
-- The timer is started by the @{#TIMER.Start}(*Tstart*, *dT*, *Duration*) function
-- 
--     mytimer:Start(5, 1, 20)
--     
-- where
-- 
-- * *Tstart* is the delay in seconds until the first function call. In the example, the first function call happens after 5 sec.
-- * *dT* is the time interval between function calls in seconds. Above, the function is called once per second.
-- * *Duration* is the duration in seconds after which the timer is stopped. This is relative to the first function call.
--   A call that falls exactly on the end is still made. In the example, the function is called at 5, 6, ..., 25 seconds, i.e. 21 times.
--   The timer runs until the end of the duration, even if no function call is due until then.
--  
-- Note that
-- 
-- * if *Tstart* is not specified (*nil*), the first function call happens immediately, i.e. after one millisecond.
-- * if *dT* is not specified (*nil*), the function is called only once.
-- * if *Duration* is not specified (*nil*), the timer runs forever or until stopped manually or until the max function calls are reached (see below).
--
-- For example,
-- 
--     mytimer:Start(3)            -- Will call the function once after 3 seconds.
--     mytimer:Start(nil, 0.5)     -- Will call right now and then every 0.5 sec until all eternity.
--     mytimer:Start(nil, 2.0, 20) -- Will call right now and then every 2.0 sec for 20 sec, i.e. 11 times.
--     mytimer:Start(1.0, nil, 10) -- Does not make sense as the function is only called once anyway.
--
-- The interval *dT* is at least one millisecond. DCS calls scheduled functions at most once per millisecond of mission time, so smaller intervals are not possible.
--
-- Calling @{#TIMER.Start} on a running timer replaces the current run. The new run starts with its own duration and call counter.
-- The timer can also be restarted from within its function.
--
-- The @{#TIMER.StartIf}(*Condition*, *Tstart*, *dT*, *Duration*) function starts the timer only if *Condition* is `true`, e.g. for debug output.
--
-- ## Changing the Interval
--
-- The interval can be changed with the @{#TIMER.SetTimeInterval}(*dT*) function, also while the timer is running.
-- The new interval applies after the next function call.
--
--     mytimer:SetTimeInterval(5)
--
-- ## Stopping the Timer
--
-- The timer can be stopped manually by the @{#TIMER.Stop}(*Delay*) function
--
--     mytimer:Stop()
--
-- If the optional parameter *Delay* is specified, the timer is stopped after *Delay* seconds. No function call happens after that time.
-- Until then, the timer keeps running, even if no function call is due before that time.
--
-- The timer can also be stopped from within its function. The function needs access to the timer for that, e.g.
--
--     local mytimer
--     mytimer=TIMER:New(function()
--       if MyMissionIsDone() then
--         mytimer:Stop()
--       end
--     end)
--     mytimer:Start(1, 10)
--
-- The @{#TIMER.IsRunning}() function returns `true` while the timer is started and not stopped.
--
-- If the function raises an error, the error is written to the DCS log together with the timer id and a traceback, and the timer is stopped.
--
-- ## Limit Function Calls
--
-- The timer can be stopped after a certain amount of function calls with the @{#TIMER.SetMaxFunctionCalls}(*Nmax*) function
-- 
--     mytimer:SetMaxFunctionCalls(20)
--
-- where *Nmax* is the number of calls after which the timer is stopped, here 20. The calls are counted per run. Passing `nil` removes the limit.
-- 
-- For example,
-- 
--     mytimer:SetMaxFunctionCalls(66):Start(1.0, 0.1)
--     
-- will start the timer after one second and call the function every 0.1 seconds. Once the function has been called 66 times, the timer is stopped.
-- 
--
-- @field #TIMER
TIMER = {
  ClassName      = "TIMER",
  lid            =   nil,
}

--- Timer ID.
_TIMERID=0

--- TIMER class version.
-- @field #string version
TIMER.version="0.3.0"

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- TODO list
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- TODO: Randomization.
-- TODO: Pause/unpause.
-- DONE: Write docs.

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Constructor
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Create a new TIMER object.
-- @param #TIMER self
-- @param #function Function The function to call. Its return value is ignored.
-- @param ... Parameters passed to the function if any, including `nil` values.
-- @return #TIMER self
function TIMER:New(Function, ...)

  -- Inherit BASE.
  local self=BASE:Inherit(self, BASE:New()) --#TIMER
  
  -- Function to call.
  self.func=Function
  
  -- Function arguments, including trailing nil values.
  self.para={ n=select("#", ...), ... }

  -- Protected call of the function with its arguments. Created once to avoid a closure per call.
  self.call=function()
    return self.func(unpack(self.para, 1, self.para.n))
  end
  
  -- Number of function calls.
  self.ncalls=0
  
  -- Not running yet.
  self.isrunning=false
  
  -- Increase counter
  _TIMERID=_TIMERID+1
  
  -- Set UID.
  self.uid=_TIMERID
  
  -- Log id.
  self.lid=string.format("TIMER UID=%d | ", self.uid)
  
  return self
end

--- Start TIMER object. A running timer is stopped first, and the new run starts with a reset call counter and stop time.
-- @param #TIMER self
-- @param #number Tstart (Optional) Delay in seconds until the first function call. Default and minimum is one millisecond.
-- @param #number dT Interval between function calls in seconds, at least one millisecond. If not specified `nil`, the function is called only once.
-- @param #number Duration Time in seconds for how long the timer is running. If not specified `nil`, the timer runs forever or until stopped manually by the `TIMER:Stop()` function.
-- @return #TIMER self
function TIMER:Start(Tstart, dT, Duration)

  -- A TIMER owns only one native timer at a time.
  if self.tid then
    self:Stop()
  end

  -- Count the calls of this run only.
  self.ncalls=0

  -- Identify this run. A restart from within the function is detected by it.
  self.generation=(self.generation or 0)+1

  -- Current time.
  local Tnow=timer.getTime()

  -- Start time in sec.
  self.Tstart=Tstart and Tnow+math.max(Tstart, 0.001) or Tnow+0.001  -- one millisecond delay if Tstart=nil
  
  -- Set time interval.
  self:SetTimeInterval(dT)

  -- Stop time. Do not carry a previous duration or delayed stop into the new run.
  self.Tstop=Duration and self.Tstart+Duration or nil

  -- Scheduled time of the pending call.
  self.Tnext=self.Tstart

  -- The pending call is a regular function call, not only the end of the run at the stop time.
  self.stopPending=false

  -- Call DCS timer function. This also sets the log id.
  self:_Schedule(self.Tstart)

  -- Is now running.
  self.isrunning=true
  
  -- Debug info.
  self:T(self.lid..string.format("Starting Timer in %.3f sec, dT=%s, Tstop=%s", self.Tstart-Tnow, tostring(self.dT), tostring(self.Tstop)))

  return self
end

--- Start TIMER object if a condition is met. Useful for e.g. debugging.
-- @param #TIMER self
-- @param #boolean Condition Must be true for the TIMER to start
-- @param #number Tstart (Optional) Delay in seconds until the first function call. Default and minimum is one millisecond.
-- @param #number dT Interval between function calls in seconds, at least one millisecond. If not specified `nil`, the function is called only once.
-- @param #number Duration Time in seconds for how long the timer is running. If not specified `nil`, the timer runs forever or until stopped manually by the `TIMER:Stop()` function.
-- @return #TIMER self
function TIMER:StartIf(Condition,Tstart, dT, Duration)
  if Condition then
    self:Start(Tstart, dT, Duration)
  end
  return self
end

--- Stop the timer by removing the timer function.
-- @param #TIMER self
-- @param #number Delay (Optional) Delay in seconds, before the timer is stopped. No function call happens after this time.
-- @return #TIMER self
function TIMER:Stop(Delay)

  if Delay and Delay>0 then

    self.Tstop=timer.getTime()+Delay

    -- The run keeps one native timer. It is due at the next regular call or, if that call is after the stop time, at the stop time.
    if self.isrunning and self.tid then
      if self:_IsAfterStop(self.Tnext) then
        self:T(self.lid..string.format("Delayed stop at %.3f before next call at %.3f", self.Tstop, self.Tnext))
        self.stopPending=true
        self:_Reschedule(self.Tstop)
      elseif self.stopPending then
        self:T(self.lid..string.format("Delayed stop moved to %.3f after next call at %.3f", self.Tstop, self.Tnext))
        self.stopPending=false
        self:_Reschedule(self.Tnext)
      end
    end

  else

    if self.tid then
    
      -- Remove timer function.
      self:T(self.lid..string.format("Stopping timer by removing timer function after %d calls!", self.ncalls))

      -- We use a pcall here because if the DCS timer does not exist any more, it crashes the whole script!
      local status=pcall(
        function ()
          timer.removeFunction(self.tid)
        end 
      )
      
      -- Debug messages.
      if status then
        self:T2(self.lid..string.format("Stopped timer!"))
      else
        self:E(self.lid..string.format("WARNING: Could not remove timer function! isrunning=%s", tostring(self.isrunning)))
      end
      
      -- Not running any more. Do not retain an obsolete native timer ID.
      self.tid=nil
      self.isrunning=false

    end
    
  end

  return self
end

--- Set max number of function calls. When the function has been called this many times in the current run, the TIMER is stopped.
-- @param #TIMER self
-- @param #number Nmax Max number of function calls per run. If `nil`, there is no limit.
-- @return #TIMER self
function TIMER:SetMaxFunctionCalls(Nmax)
  self.ncallsMax=Nmax
  return self
end

--- Set time interval. Can also be set when the timer is already running and is applied after the next function call.
-- @param #TIMER self
-- @param #number dT Time interval in seconds. Values below one millisecond are raised to one millisecond. If `nil`, the function is called only once.
-- @return #TIMER self
function TIMER:SetTimeInterval(dT)
  self.dT=dT and math.max(dT, 0.001) or nil
  return self
end

--- Check if the timer has been started and was not stopped.
-- @param #TIMER self
-- @return #boolean If `true`, the timer is running.
function TIMER:IsRunning()
  return self.isrunning
end

--- Error handler for the timer function. Adds a traceback if the debug library is available.
-- @param #string message Error message.
-- @return #string Error message with traceback.
function TIMER._ErrorHandler(message)
  if BASE.Debug and BASE.Debug.traceback then
    return BASE.Debug.traceback(tostring(message), 2)
  end
  return tostring(message)
end

--- Schedule the native timer of this TIMER and set the log id.
-- A native timer may survive a failed removal, so only the most recently scheduled native timer may enter.
-- @param #TIMER self
-- @param #number time Mission time in seconds.
function TIMER:_Schedule(time)
  local token=(self.nativeToken or 0)+1
  self.nativeToken=token
  local function run(owner, t)
    if owner.nativeToken~=token or not owner.isrunning then
      return nil
    end
    return owner:_Function(t)
  end
  self.tid=timer.scheduleFunction(run, self, time)
  self.lid=string.format("TIMER UID=%d/%d | ", self.uid, self.tid)
end

--- Move the native timer of the running run to a new time.
-- @param #TIMER self
-- @param #number time Mission time in seconds.
function TIMER:_Reschedule(time)
  pcall(timer.removeFunction, self.tid)
  self:_Schedule(time)
end

--- Check if a time is after the stop time. A tolerance of 10 microseconds absorbs floating point errors of sums like 1+10*0.1.
-- It is far below the one millisecond resolution of the DCS scheduler, so a call that DCS rounds up past the stop time is rejected.
-- @param #TIMER self
-- @param #number time Mission time in seconds.
-- @return #boolean If `true`, there is a stop time and the time is after it.
function TIMER:_IsAfterStop(time)
  return self.Tstop~=nil and time>self.Tstop+0.00001
end

--- Call timer function.
-- @param #TIMER self
-- @param #number time DCS model time in seconds. DCS rounds scheduled times up to the next millisecond.
-- @return #number Time when the function is called again or `nil` if the timer is stopped.
function TIMER:_Function(time)

  -- This call only ends the run at the stop time.
  if self.stopPending then
    self:T(self.lid..string.format("Stop time %.3f reached ==> Stopping timer after %d function calls", self.Tstop or time, self.ncalls))
    self:Stop()
    return nil
  end

  -- A delayed stop may fall before this call, which was scheduled earlier. Use the actual call time.
  if self:_IsAfterStop(time) then
    self:T(self.lid..string.format("Stop time %.3f before call at %.3f ==> Stopping timer after %d function calls", self.Tstop, time, self.ncalls))
    self:Stop()
    return nil
  end

  -- Call function. It may stop or restart this TIMER, so keep the log data of this run.
  local generation=self.generation
  local lid=self.lid
  local ncalls=self.ncalls

  local ok, message=xpcall(self.call, TIMER._ErrorHandler)

  -- Log the error for the run that failed and stop that run. A run started by the function keeps running.
  if not ok then
    env.error(lid..string.format("ERROR in timer function after %d completed calls: %s", ncalls, tostring(message)))
    if self.generation==generation and self.isrunning then
      self:Stop()
    end
    return nil
  end

  -- A stopped or replaced run must not continue or be rescheduled.
  if self.generation~=generation or not self.isrunning then
    return nil
  end
  
  -- Increase number of calls.
  self.ncalls=self.ncalls+1
  
  -- Next time.
  local Tnext=self.dT and time+self.dT or nil
  
  -- Check if we stop the timer.
  local stopme=false
  if Tnext==nil then
    -- No next time.
    self:T(self.lid..string.format("No next time as dT=nil ==> Stopping timer after %d function calls", self.ncalls))
    stopme=true
  elseif self.ncallsMax and self.ncalls>=self.ncallsMax then
    -- Number of max function calls reached.
    self:T(self.lid..string.format("Max function calls Nmax=%d reached ==> Stopping timer after %d function calls", self.ncallsMax, self.ncalls))
    stopme=true
  elseif self:_IsAfterStop(Tnext) then
    if self.Tstop>time+0.00001 then
      -- The next call is after the stop time. Keep running until the stop time and end the run there.
      self:T(self.lid..string.format("Next call %.3f after stop time %.3f ==> Stopping timer at the stop time after %d function calls", Tnext, self.Tstop, self.ncalls))
      self.stopPending=true
      self.Tnext=Tnext
      return self.Tstop
    end
    -- Stop time reached.
    self:T(self.lid..string.format("Stop time passed %.3f > %.3f ==> Stopping timer after %d function calls", Tnext, self.Tstop, self.ncalls))
    stopme=true
  end
  
  if stopme then
    -- Remove timer function.
    self:Stop()
    return nil
  else
    -- Call again in Tnext seconds.
    self.Tnext=Tnext
    return Tnext
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------