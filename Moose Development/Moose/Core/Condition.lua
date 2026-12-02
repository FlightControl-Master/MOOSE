--- **Core** - Combine callback results into a single condition.
--
-- **Main Features:**
--
--    * Register callbacks with optional arguments.
--    * Combine groups in which any or all callbacks must pass.
--
-- ===
--
-- ## Example Missions:
--
-- Demo missions can be found on [github](https://github.com/FlightControl-Master/MOOSE_MISSIONS/tree/develop/Core/Condition).
--
-- ===
--
-- ### Author: **funkyfranky**
--
-- ===
-- @module Core.Condition
-- @image MOOSE.JPG

--- CONDITION class.
-- @type CONDITION
-- @field #string ClassName Name of the class.
-- @field #string lid Class id string for output to DCS log file.
-- @field #string name Name of the condition.
-- @field #boolean isAny Whether any callback in the general group can make that group pass.
-- @field #boolean negateResult Whether to invert the combined group result.
-- @field #boolean noneResult Result returned when all three callback groups are empty. Defaults to `false`.
-- @field #table functionsGen General condition functions.
-- @field #table functionsAny Any condition functions.
-- @field #table functionsAll All condition functions.
-- @field #number functionCounter Running number to determine the unique ID of condition functions.
-- @field #boolean defaultPersist Default persistence of condition functions.
-- 
-- @extends Core.Base#BASE

--- *Better three hours too soon than a minute too late.* - William Shakespeare
--
-- ===
--
-- # The CONDITION Concept
--
-- A CONDITION evaluates up to three groups of callbacks according to how they were registered.
--
-- * @{#CONDITION.AddFunction}() adds to the general group. All its callbacks must pass by default. Use @{#CONDITION.SetAny}() to change the default or pass `AnyTrue` to @{#CONDITION.Evaluate}() for a single call.
-- * @{#CONDITION.AddFunctionAny}() adds to a group that passes when any callback returns `true`.
-- * @{#CONDITION.AddFunctionAll}() adds to a group that passes when all callbacks return `true`.
--
-- Each group evaluates callbacks in registration order. A group that requires any callback to pass stops at the first `true` result.
-- A group that requires all callbacks to pass stops at the first `false` or `nil` result.
--
-- The combined result is `true` when every populated group passes. Use @{#CONDITION.SetNegateResult}() to invert that result.
-- If there are no callbacks, @{#CONDITION.Evaluate}() returns the value set by @{#CONDITION.SetNoneResult}().
-- If an evaluated callback raises a Lua error, the error is logged and the evaluation returns `false` even when negation is enabled.
--
-- @field #CONDITION
CONDITION = {
  ClassName       = "CONDITION",
  lid             =   nil,
  functionsGen    =    {},
  functionsAny    =    {},
  functionsAll    =    {},
  functionCounter =     0, 
  defaultPersist  = false,
}

--- Condition function.
-- @type CONDITION.Function
-- @field #number uid ID of the callback within this CONDITION instance.
-- @field #number type Type of the condition function: 0=general (`AddFunction`), 1=any (`AddFunctionAny`), 2=all (`AddFunctionAll`).
-- @field #boolean persistence If `true`, this is persistent.
-- @field #function func Callback that returns `true`, `false`, or `nil`. A `nil` result counts as `false`.
-- @field #table arg Arguments passed to the callback.
-- @field #number narg Number of arguments passed to the condition callback function (including `nil` values).

--- CONDITION class version.
-- @field #string version
CONDITION.version="0.3.1"

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- TODO list
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- TODO: Make FSM. No sure if really necessary.
-- DONE: Option to remove condition functions.
-- DONE: Persistence option for condition functions.

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Constructor
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Create a new CONDITION object.
-- @param #CONDITION self
-- @param #string Name (Optional) Name used in the logs. 
-- @return #CONDITION self
function CONDITION:New(Name)

  -- Inherit BASE.
  local self=BASE:Inherit(self, BASE:New()) --#CONDITION
  
  self.name=Name or "Condition X"
  
  self:SetNoneResult(false)
  
  self.lid=string.format("%s | ", self.name)

  return self
end

--- Set how the general group added through @{#CONDITION.AddFunction}() is evaluated.
-- @param #CONDITION self
-- @param #boolean Any If `true`, the general group passes when any callback returns `true`. Otherwise all callbacks in the group must return `true`, which is the default.
-- @return #CONDITION self
function CONDITION:SetAny(Any)
  self.isAny=Any
  return self
end

--- Invert the combined result of the callback groups.
-- Empty evaluations return the value configured by @{#CONDITION.SetNoneResult}(). A callback error always makes the evaluation return `false`.
-- @param #CONDITION self
-- @param #boolean Negate If `true`, invert the combined result.
-- @return #CONDITION self
function CONDITION:SetNegateResult(Negate)
  self.negateResult=Negate
  return self
end

--- Set the result of an evaluation with no registered callbacks.
-- @param #CONDITION self
-- @param #boolean ReturnValue Result to return for an empty evaluation. Defaults to `false`.
-- @return #CONDITION self
function CONDITION:SetNoneResult(ReturnValue)
  if not ReturnValue then
    self.noneResult=false
  else
    self.noneResult=true
  end
  return self
end

--- Set the default persistence for newly added callbacks.
-- @param #CONDITION self
-- @param #boolean IsPersistent If `true`, newly added callbacks survive @{#CONDITION.RemoveNonPersistant}(). Defaults to `false`.
-- @return #CONDITION self
function CONDITION:SetDefaultPersistence(IsPersistent)
  self.defaultPersist=IsPersistent
  return self
end

--- Add a callback to the general group. Use @{#CONDITION.SetAny}() to choose whether any or all callbacks in this group must pass.
-- @param #CONDITION self
-- @param #function Function Callback that returns `true`, `false`, or `nil`. A `nil` result counts as `false`.
-- @param ... (Optional) Arguments passed to the callback, including any `nil` values.
-- @return #CONDITION.Function Callback table. Pass this table to @{#CONDITION.RemoveFunction}() to remove the callback.
-- @usage
-- local function valuesMatch(a, b)
--   return a == b
-- end
-- local condition = CONDITION:New("Matching values")
-- condition:AddFunction(valuesMatch, 3, 3)
-- local matches = condition:Evaluate() -- true
function CONDITION:AddFunction(Function, ...)

  -- Condition function.
  local condition=self:_CreateCondition(0, Function, ...)

  -- Add to table.
  table.insert(self.functionsGen, condition)

  return condition
end

--- Add a callback to the group that passes when any callback returns `true`.
-- @param #CONDITION self
-- @param #function Function Callback that returns `true`, `false`, or `nil`. A `nil` result counts as `false`.
-- @param ... (Optional) Arguments passed to the callback, including any `nil` values.
-- @return #CONDITION.Function Callback table. Pass this table to @{#CONDITION.RemoveFunction}() to remove the callback.
function CONDITION:AddFunctionAny(Function, ...)

  -- Condition function.
  local condition=self:_CreateCondition(1, Function, ...)

  -- Add to table.
  table.insert(self.functionsAny, condition)

  return condition
end

--- Add a callback to the group that passes when all callbacks return `true`.
-- @param #CONDITION self
-- @param #function Function Callback that returns `true`, `false`, or `nil`. A `nil` result counts as `false`.
-- @param ... (Optional) Arguments passed to the callback, including any `nil` values.
-- @return #CONDITION.Function Callback table. Pass this table to @{#CONDITION.RemoveFunction}() to remove the callback.
function CONDITION:AddFunctionAll(Function, ...)

  -- Condition function.
  local condition=self:_CreateCondition(2, Function, ...)

  -- Add to table.
  table.insert(self.functionsAll, condition)

  return condition
end

--- Remove a registered callback from this CONDITION instance.
-- @param #CONDITION self
-- @param #CONDITION.Function ConditionFunction Original callback table returned by @{#CONDITION.AddFunction}(), @{#CONDITION.AddFunctionAny}(), or @{#CONDITION.AddFunctionAll}() on this instance.
-- @return #CONDITION self
function CONDITION:RemoveFunction(ConditionFunction)

  if ConditionFunction then
  
    local data=nil
    if ConditionFunction.type==0 then
      data=self.functionsGen
    elseif ConditionFunction.type==1 then
      data=self.functionsAny
    elseif ConditionFunction.type==2 then
      data=self.functionsAll
    end
    
    if data then
      for i=#data,1,-1 do
        local cf=data[i] --#CONDITION.Function
        if cf==ConditionFunction then
          self:T(self.lid..string.format("Removed ConditionFunction UID=%d", cf.uid))
          table.remove(data, i)
          return self
        end
      end
    end
  
  end

  return self
end

--- Remove all nonpersistent callbacks from all three groups.
-- @param #CONDITION self
-- @return #CONDITION self
function CONDITION:RemoveNonPersistant()

  for i=#self.functionsGen,1,-1 do
    local cf=self.functionsGen[i] --#CONDITION.Function
    if not cf.persistence then
      table.remove(self.functionsGen, i)
    end
  end 

  for i=#self.functionsAll,1,-1 do
    local cf=self.functionsAll[i] --#CONDITION.Function
    if not cf.persistence then
      table.remove(self.functionsAll, i)
    end
  end 

  for i=#self.functionsAny,1,-1 do
    local cf=self.functionsAny[i] --#CONDITION.Function
    if not cf.persistence then
      table.remove(self.functionsAny, i)
    end
  end 

  return self
end


--- Evaluate the callback groups.
-- Every populated group must pass. With no callbacks, the return value is the one configured by @{#CONDITION.SetNoneResult}().
-- An error raised by an evaluated callback is logged and makes this call return `false` even when negation is enabled.
-- @param #CONDITION self
-- @param #boolean AnyTrue (Optional) Override the general group for this call. Use `true` to require any callback to pass or `false` to require all callbacks to pass. Defaults to the setting from @{#CONDITION.SetAny}().
-- @return #boolean Combined result of the populated groups after applying negation. An empty evaluation returns the configured empty result, and a callback error returns `false`.
function CONDITION:Evaluate(AnyTrue)

  -- Check if at least one function was given.
  if #self.functionsGen + #self.functionsAny + #self.functionsAll == 0 then
    return self.noneResult
  end

  -- Any condition for gen.
  local evalAny=self.isAny
  if AnyTrue~=nil then
    evalAny=AnyTrue
  end
  
  -- Errors are tracked per call (no instance field), so nested calls of Evaluate() do not interfere.
  local isGen, errGen
  if evalAny then
    isGen, errGen=self:_EvalConditionsAny(self.functionsGen)
  else
    isGen, errGen=self:_EvalConditionsAll(self.functionsGen)
  end
  
  -- Is any?
  local isAny, errAny=self:_EvalConditionsAny(self.functionsAny)
  
  -- Is all?
  local isAll, errAll=self:_EvalConditionsAll(self.functionsAll)

  -- Did any condition function raise a Lua error?
  local isError=errGen or errAny or errAll
  
  -- Result.
  local result=isGen and isAny and isAll
  
  -- Negate result.
  if self.negateResult then
    result=not result
  end

  -- A Lua error in a condition function blocks the condition, also if the result is negated.
  if isError then
    result=false
  end
  
  -- Debug message.
  self:T(self.lid..string.format("Evaluate: isGen=%s, isAny=%s, isAll=%s (negate=%s, error=%s) ==> result=%s", tostring(isGen), tostring(isAny), tostring(isAll), tostring(self.negateResult), tostring(isError), tostring(result)))

  return result
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Private Functions
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Check whether all callbacks in a group pass.
-- @param #CONDITION self
-- @param #table functions Callbacks to evaluate.
-- @return #boolean Whether all callbacks passed. An empty group passes. The first failing callback ends the evaluation of this group.
-- @return #boolean Whether an evaluated callback raised a Lua error.
function CONDITION:_EvalConditionsAll(functions)

  -- All conditions must be true.
  for _,_condition in ipairs(functions or {}) do
    local condition=_condition --#CONDITION.Function

    -- Call function.
    local istrue, iserror=self:_CallCondition(condition)

    -- Any false will return false.
    if not istrue then
      return false, iserror
    end

  end
  
  -- All conditions were true.
  return true, false
end


--- Check whether any callback in a group passes.
-- @param #CONDITION self
-- @param #table functions Callbacks to evaluate.
-- @return #boolean Whether a callback passed or the group was empty. The first passing callback ends the evaluation of this group.
-- @return #boolean Whether an evaluated callback raised a Lua error.
function CONDITION:_EvalConditionsAny(functions)

  -- At least one condition?
  local gotone=false

  -- Did a condition function raise a Lua error?
  local gotError=false

  -- Any condition must be true.
  for _,_condition in ipairs(functions or {}) do
    local condition=_condition --#CONDITION.Function
    
    -- At least one condition was defined.
    gotone=true

    -- Call function.
    local istrue, iserror=self:_CallCondition(condition)
    gotError=gotError or iserror

    -- Any true will return true.
    if istrue then
      return true, gotError
    end

  end
  
  -- No condition was true.
  if gotone then
    return false, gotError
  else
    -- No functions passed.
    return true, false
  end
end

--- Call a condition callback with its arguments and log any Lua error it raises.
-- @param #CONDITION self
-- @param #CONDITION.Function condition Callback registration.
-- @return Callback result (`true`, `false`, or `nil`). Returns `false` on error.
-- @return #boolean Whether the callback raised a Lua error.
function CONDITION:_CallCondition(condition)

  local ok, result=pcall(condition.func, unpack(condition.arg, 1, condition.narg or #condition.arg))

  if not ok then
    self:E(self.lid..string.format("ERROR in condition function UID=%s: %s", tostring(condition.uid), tostring(result)))
    return false, true
  end

  return result, false
end

--- Create a callback registration with the original argument count.
-- @param #CONDITION self
-- @param #number Ftype Function type: 0=Gen, 1=Any, 2=All.
-- @param #function Function The function to call.
-- @param ... (Optional) Parameters passed to the function (if any).
-- @return #CONDITION.Function Condition function.
function CONDITION:_CreateCondition(Ftype, Function, ...)

  -- Increase counter.
  self.functionCounter=self.functionCounter+1

  local condition={} --#CONDITION.Function

  condition.uid=self.functionCounter
  condition.type=Ftype or 0
  condition.persistence=self.defaultPersist
  condition.func=Function
  condition.arg={...}
  condition.narg=select("#", ...)
  
  return condition
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Global Condition Functions
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Check whether the current simulation time exceeds a threshold.
-- @param #number Time Threshold in seconds on the selected clock.
-- @param #boolean Absolute (Optional) If `true`, use mission time from `timer.getAbsTime()`. Defaults to model time from `timer.getTime()`.
-- @return #boolean `true` when the selected clock is strictly past the threshold.
function CONDITION.IsTimeGreater(Time, Absolute)

  local Tnow=nil 
  
  if Absolute then
    Tnow=timer.getAbsTime()
  else
    Tnow=timer.getTime()
  end
  
  if Tnow>Time then
    return true
  else
    return false      
  end    

end

--- Return `true` with the specified probability.
-- @param #number Probability (Optional) Success probability in percent, from 0 to 100. Defaults to 50.
-- @return #boolean `true` if the random draw falls below the specified probability.
function CONDITION.IsRandomSuccess(Probability)

  Probability=Probability or 50
  
  -- Create some randomness.
  math.random()
  math.random()
  math.random()

  -- Number between 0 and 100.
  local N=math.random()*100
  
  if N<Probability then
    return true
  else
    return false
  end

end

--- Function that returns always `true`
-- @return #boolean Returns `true` unconditionally.
function CONDITION.ReturnTrue()
  return true
end

--- Function that returns always `false`
-- @return #boolean Returns `false` unconditionally.
function CONDITION.ReturnFalse()
  return false
end


-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
