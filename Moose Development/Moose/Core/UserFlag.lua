--- **Core** - Manage user flags to interact with the mission editor trigger system and server side scripts.
--
-- ===
--
-- ## Features:
--
--   * Set or get DCS user flags within running missions.
--   * Set or change flags with a delay, and cancel pending delayed changes.
--   * Check flags against a number, or against true (value is not 0) and false (value is 0).
--
-- ===
--
-- ### Author: **FlightControl**
--
-- ===
--
-- @module Core.UserFlag
-- @image Core_Userflag.JPG
--

do -- UserFlag

  --- @type USERFLAG
  -- @field #string ClassName Name of the class
  -- @field #string UserFlagName Name of the flag.
  -- @field #table DelayedCalls Pending delayed calls of @{#USERFLAG.Set}() and @{#USERFLAG.Add}(), indexed by an internal key. Values are schedule IDs.
  -- @field #number DelayedCounter Counter for the keys of the delayed calls.
  -- @extends Core.Base#BASE


  --- Management of DCS User Flags.
  --
  -- # 1. USERFLAG constructor
  --
  --   * @{#USERFLAG.New}(): Creates a new USERFLAG object.
  --
  -- # 2. Set and change the flag value
  --
  --   * @{#USERFLAG.Set}(): Sets the flag to a number or to true/false (stored by DCS as 1/0), optionally with a delay.
  --   * @{#USERFLAG.Add}(): Adds a number to the flag value, optionally with a delay. The value is read when the change is made.
  --   
  -- Both functions also accept a string that contains a number, which is converted to that number.
  -- Without a delay or with a delay that is not positive, the change is made at once.
  --   * @{#USERFLAG.CancelDelayed}(): Cancels all pending delayed calls of @{#USERFLAG.Set}() and @{#USERFLAG.Add}().
  --
  -- Note that a delayed call is not cancelled by a later call. For example, after `Set( 1, 10 )` and `Set( 0 )`, the flag is 1 after 10 seconds.
  -- Use @{#USERFLAG.CancelDelayed}() before the new call if the earlier delayed call should not take effect.
  --
  -- # 3. Get and check the flag value
  --
  --   * @{#USERFLAG.Get}(): Returns the flag value. DCS returns 0 for a flag that was never set.
  --   * @{#USERFLAG.Is}(): Checks the flag against a number, or against true (value is not 0) or false (value is 0).
  --   * @{#USERFLAG.IsTrue}() and @{#USERFLAG.IsFalse}(): Check if the value is not 0, or if it is 0.
  --   
  -- Every value that is not 0 counts as true, also a negative value like -1.
  --   * @{#USERFLAG.GetName}(): Returns the flag name.
  --
  -- @field #USERFLAG
  USERFLAG = {
    ClassName    = "USERFLAG",
    UserFlagName = nil,
  }

  --- USERFLAG Constructor.
  -- @param #USERFLAG self
  -- @param #string UserFlagName The name of the userflag, which is a free text string.
  -- @return #USERFLAG
  function USERFLAG:New( UserFlagName ) --R2.3

    local self = BASE:Inherit( self, BASE:New() ) -- #USERFLAG

    self.UserFlagName = UserFlagName

    self.DelayedCalls = {}
    self.DelayedCounter = 0

    return self
  end

  --- Get the userflag name.
  -- @param #USERFLAG self
  -- @return #string Name of the user flag.
  function USERFLAG:GetName()
    return self.UserFlagName
  end

  --- Set the userflag to a given Number.
  -- A boolean value is stored by DCS as 1 (true) or 0 (false). A string that contains a number is converted to that number.
  -- Any other value is rejected with an error message in the log, and the flag is not changed.
  -- @param #USERFLAG self
  -- @param #number Number The number value to set the flag to. Can also be true or false, or a string that contains a number.
  -- @param #number Delay (Optional) Delay in seconds, before the flag is set. Without a positive value, the flag is set at once. A pending delayed call can be cancelled with @{#USERFLAG.CancelDelayed}().
  -- @return #USERFLAG The userflag instance.
  -- @usage
  --   local BlueVictory = USERFLAG:New( "VictoryBlue" )
  --   BlueVictory:Set( 100 ) -- Set the UserFlag VictoryBlue to 100.
  --
  function USERFLAG:Set( Number, Delay ) --R2.3

    local Value = self:_CheckValue( Number, true, "Set" )
    if Value == nil then
      return self
    end

    if Delay and Delay>0 then
      self:_ScheduleDelayed( Delay, USERFLAG.Set, Value )
    else
      --env.info(string.format("Setting flag \"%s\" to %d at T=%.1f", self.UserFlagName, Number, timer.getTime()))
      trigger.action.setUserFlag( self.UserFlagName, Value )
    end

    return self
  end

  --- Add a number to the userflag value. A negative number decreases the value.
  -- With a delay, the flag value is read when the change is made, not when this function is called.
  -- A string that contains a number is converted to that number. Any other value that is not a number is rejected with an error message in the log, and the flag is not changed.
  -- @param #USERFLAG self
  -- @param #number Delta The number to add to the flag value. Can also be a string that contains a number.
  -- @param #number Delay (Optional) Delay in seconds, before the value is changed. Without a positive value, the value is changed at once. A pending delayed call can be cancelled with @{#USERFLAG.CancelDelayed}().
  -- @return #USERFLAG The userflag instance.
  -- @usage
  --   local Kills = USERFLAG:New( "KillCounter" )
  --   Kills:Add( 1 ) -- Increase the UserFlag KillCounter by 1.
  --
  function USERFLAG:Add( Delta, Delay )

    local Value = self:_CheckValue( Delta, false, "Add" )
    if Value == nil then
      return self
    end

    if Delay and Delay>0 then
      self:_ScheduleDelayed( Delay, USERFLAG.Add, Value )
    else
      trigger.action.setUserFlag( self.UserFlagName, self:Get() + Value )
    end

    return self
  end

  --- Cancel all pending delayed calls of @{#USERFLAG.Set}() and @{#USERFLAG.Add}() of this userflag object.
  -- Delayed calls made with another USERFLAG object for the same flag name are not cancelled.
  -- @param #USERFLAG self
  -- @return #USERFLAG The userflag instance.
  -- @usage
  --   local Alarm = USERFLAG:New( "Alarm" )
  --   Alarm:Set( 1, 60 )      -- Set the alarm in 60 seconds.
  --   Alarm:CancelDelayed()   -- The alarm is not set.
  --
  function USERFLAG:CancelDelayed()

    if self.Scheduler and self.DelayedCalls then
      for Key, ScheduleID in pairs( self.DelayedCalls ) do
        self.Scheduler:Remove( ScheduleID )
      end
    end

    self.DelayedCalls = {}

    return self
  end

  --- Get the userflag Number.
  -- @param #USERFLAG self
  -- @return #number The value of the userflag. DCS returns 0 for a flag that was never set.
  -- @usage
  --   local BlueVictory = USERFLAG:New( "VictoryBlue" )
  --   local BlueVictoryValue = BlueVictory:Get() -- Get the UserFlag VictoryBlue value.
  --
  function USERFLAG:Get() --R2.3

    return trigger.misc.getUserFlag( self.UserFlagName )
  end

  --- Check if the userflag has a value of Number.
  -- If Number is true, the check is if the flag value is not 0. Every value that is not 0 counts as true, also a negative value like -1.
  -- If Number is false, the check is if the flag value is 0.
  -- @param #USERFLAG self
  -- @param #number Number The number value to be checked if it is the same as the userflag. Can also be true or false.
  -- @return #boolean If Number is a number: true if it is the value of the userflag. If Number is true: true if the value is not 0. If Number is false: true if the value is 0.
  -- @usage
  --   local BlueVictory = USERFLAG:New( "VictoryBlue" )
  --   if BlueVictory:Is( 1 ) then
  --     return "Blue has won"
  --   end
  function USERFLAG:Is( Number ) --R2.3

    local Value = self:Get()

    if type( Number ) == "boolean" then
      return ( Value ~= 0 ) == Number
    end

    return Value == Number

  end

  --- Check if the userflag is true, i.e. its value is not 0. Also a negative value like -1 counts as true.
  -- @param #USERFLAG self
  -- @return #boolean true if the value of the userflag is not 0.
  function USERFLAG:IsTrue()
    return self:Is( true )
  end

  --- Check if the userflag is false, i.e. its value is 0.
  -- @param #USERFLAG self
  -- @return #boolean true if the value of the userflag is 0.
  function USERFLAG:IsFalse()
    return self:Is( false )
  end

  --- Check a value passed to @{#USERFLAG.Set}() or @{#USERFLAG.Add}().
  -- Numbers are returned unchanged and strings that contain a number are converted. Booleans are accepted only if AllowBoolean is true.
  -- Any other value is logged as an error and nil is returned.
  -- @param #USERFLAG self
  -- @param Value The value to check.
  -- @param #boolean AllowBoolean If true, true and false are valid values.
  -- @param #string Method Name of the calling function for the error message.
  -- @return The valid value or nil.
  function USERFLAG:_CheckValue( Value, AllowBoolean, Method )

    if type( Value ) == "number" then
      return Value
    elseif type( Value ) == "boolean" and AllowBoolean then
      return Value
    elseif type( Value ) == "string" and tonumber( Value ) then
      return tonumber( Value )
    end

    self:E( string.format( "USERFLAG %s: %s() needs a %s, got %s (%s). The flag is not changed.", tostring( self.UserFlagName ), Method, AllowBoolean and "number or boolean" or "number", tostring( Value ), type( Value ) ) )

    return nil
  end

  --- Schedule a delayed call of a USERFLAG function and remember it, so that it can be cancelled with @{#USERFLAG.CancelDelayed}().
  -- @param #USERFLAG self
  -- @param #number Delay Delay in seconds.
  -- @param #function Func The function, @{#USERFLAG.Set} or @{#USERFLAG.Add}.
  -- @param Value The value passed to the function.
  function USERFLAG:_ScheduleDelayed( Delay, Func, Value )

    self.DelayedCalls = self.DelayedCalls or {}
    self.DelayedCounter = ( self.DelayedCounter or 0 ) + 1

    local Key = self.DelayedCounter

    self.DelayedCalls[Key] = self:ScheduleOnce( Delay, USERFLAG._RunDelayed, self, Key, Func, Value )

  end

  --- Run a delayed call and forget it.
  -- @param #USERFLAG self
  -- @param #number Key Key of the delayed call.
  -- @param #function Func The function, @{#USERFLAG.Set} or @{#USERFLAG.Add}.
  -- @param Value The value passed to the function.
  function USERFLAG:_RunDelayed( Key, Func, Value )

    if self.DelayedCalls then
      self.DelayedCalls[Key] = nil
    end

    Func( self, Value )

  end

end
