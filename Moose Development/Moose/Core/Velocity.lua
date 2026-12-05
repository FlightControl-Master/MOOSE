--- **Core** - Models a velocity or speed, which can be expressed in various formats according the settings.
-- 
-- ===
-- 
-- ## Features:
-- 
--   * Convert velocity in various metric systems.
--   * Set the velocity.
--   * Create a text in a specific format of a velocity.
--   
-- ===
-- 
-- ### Author: **FlightControl**
-- ### Contributions: 
-- 
-- ===
-- 
-- @module Core.Velocity
-- @image MOOSE.JPG

do -- Velocity

  -- @type VELOCITY
  -- @field #number Velocity The velocity in meters per second.
  -- @extends Core.Base#BASE


  --- VELOCITY models a speed, which can be expressed in various formats according the Settings.
  -- 
  -- ## VELOCITY constructor
  --   
  --   * @{#VELOCITY.New}(): Creates a new VELOCITY object.
  -- 
  -- ## Set and get the velocity
  --
  --   * @{#VELOCITY.Set}() and @{#VELOCITY.Get}(): In meters per second.
  --   * @{#VELOCITY.SetKmph}() and @{#VELOCITY.GetKmph}(): In kilometers per hour.
  --   * @{#VELOCITY.SetMiph}() and @{#VELOCITY.GetMiph}(): In miles per hour.
  --   * @{#VELOCITY.SetKnots}() and @{#VELOCITY.GetKnots}(): In knots.
  --
  -- ## Velocity text
  --
  -- @{#VELOCITY.GetText}() and @{#VELOCITY.ToString}() return the velocity rounded to whole km/h for metric settings and to whole knots for imperial settings.
  -- A velocity that rounds to zero is returned as "stationary".
  --
  -- @field #VELOCITY
  VELOCITY = {
    ClassName = "VELOCITY",
  }

  --- VELOCITY Constructor.
  -- @param #VELOCITY self
  -- @param #number VelocityMps (Optional) The velocity in meters per second. Default 0.
  -- @return #VELOCITY
  function VELOCITY:New( VelocityMps )
    local self = BASE:Inherit( self, BASE:New() ) -- #VELOCITY
    self:F( {} )
    self.Velocity = VelocityMps or 0
    return self
  end

  --- Set the velocity in Mps (meters per second).
  -- @param #VELOCITY self
  -- @param #number VelocityMps The velocity in meters per second. 
  -- @return #VELOCITY
  function VELOCITY:Set( VelocityMps )
    self.Velocity = VelocityMps
    return self
  end

  --- Get the velocity in Mps (meters per second).
  -- @param #VELOCITY self
  -- @return #number The velocity in meters per second. 
  function VELOCITY:Get()
    return self.Velocity
  end

  --- Set the velocity in Kmph (kilometers per hour).
  -- @param #VELOCITY self
  -- @param #number VelocityKmph The velocity in kilometers per hour. 
  -- @return #VELOCITY
  function VELOCITY:SetKmph( VelocityKmph )
    self.Velocity = UTILS.KmphToMps( VelocityKmph )
    return self
  end

  --- Get the velocity in Kmph (kilometers per hour).
  -- @param #VELOCITY self
  -- @return #number The velocity in kilometers per hour. 
  function VELOCITY:GetKmph()
    return UTILS.MpsToKmph( self:Get() )
  end

  --- Set the velocity in Miph (miles per hour).
  -- @param #VELOCITY self
  -- @param #number VelocityMiph The velocity in miles per hour. 
  -- @return #VELOCITY
  function VELOCITY:SetMiph( VelocityMiph )
    self.Velocity = UTILS.MiphToMps( VelocityMiph )
    return self
  end

  --- Get the velocity in Miph (miles per hour).
  -- @param #VELOCITY self
  -- @return #number The velocity in miles per hour. 
  function VELOCITY:GetMiph()
    return UTILS.MpsToMiph( self:Get() )
  end

  --- Set the velocity in knots.
  -- @param #VELOCITY self
  -- @param #number VelocityKnots The velocity in knots.
  -- @return #VELOCITY
  function VELOCITY:SetKnots( VelocityKnots )
    self.Velocity = UTILS.KnotsToMps( VelocityKnots )
    return self
  end

  --- Get the velocity in knots.
  -- @param #VELOCITY self
  -- @return #number The velocity in knots.
  function VELOCITY:GetKnots()
    return UTILS.MpsToKnots( self:Get() )
  end

  --- Get the velocity in text, according the @{Core.Settings}.
  -- The velocity is rounded to whole km/h (metric) or whole knots (imperial). A velocity that rounds to zero is returned as "stationary".
  -- @param #VELOCITY self
  -- @param Core.Settings#SETTINGS Settings (Optional) The settings. Default `_SETTINGS`.
  -- @return #string The velocity in text, e.g. "120 km/h", "65 kts" or "stationary".
  function VELOCITY:GetText( Settings )
    local Settings = Settings or _SETTINGS

    local Value, Unit
    if Settings:IsMetric() then
      Value, Unit = UTILS.Round( self:GetKmph(), 0 ), "km/h"
    else
      Value, Unit = UTILS.Round( self:GetKnots(), 0 ), "kts"
    end

    if Value == 0 then
      return "stationary"
    end

    return string.format( "%d %s", Value, Unit )
  end

  --- Get the velocity in text, according the player or default @{Core.Settings}.
  -- @param #VELOCITY self
  -- @param Wrapper.Controllable#CONTROLLABLE VelocityGroup (Optional) The group or unit of the player whose settings are used.
  -- @param Core.Settings#SETTINGS Settings (Optional) The settings. Default are the settings of the player of `VelocityGroup`, otherwise `_SETTINGS`.
  -- @return #string The velocity in text according the player or default @{Core.Settings}
  function VELOCITY:ToString( VelocityGroup, Settings ) -- R2.3
    self:F( { Group = VelocityGroup and VelocityGroup:GetName() } )
    local Settings = Settings or ( VelocityGroup and _DATABASE:GetPlayerSettings( VelocityGroup:GetPlayerName() ) ) or _SETTINGS
    return self:GetText( Settings )
  end

end

do -- VELOCITY_POSITIONABLE

  -- @type VELOCITY_POSITIONABLE
  -- @field Wrapper.Positionable#POSITIONABLE Positionable The monitored positionable.
  -- @extends Core.Velocity#VELOCITY


  --- # VELOCITY_POSITIONABLE class, extends @{Core.Velocity#VELOCITY}
  -- 
  -- @{#VELOCITY_POSITIONABLE} monitors the speed of a @{Wrapper.Positionable#POSITIONABLE} in the simulation, which can be expressed in various formats according the Settings.
  -- 
  -- ## 1. VELOCITY_POSITIONABLE constructor
  --   
  --   * @{#VELOCITY_POSITIONABLE.New}(): Creates a new VELOCITY_POSITIONABLE object.
  -- 
  -- ## 2. Velocity
  --
  -- All get and text methods return the current velocity of the positionable, or 0 if it does not exist anymore.
  -- The inherited set methods have no effect on these values.
  --
  -- @field #VELOCITY_POSITIONABLE
  VELOCITY_POSITIONABLE = {
    ClassName = "VELOCITY_POSITIONABLE",
  }

  --- VELOCITY_POSITIONABLE Constructor.
  -- @param #VELOCITY_POSITIONABLE self
  -- @param Wrapper.Positionable#POSITIONABLE Positionable The Positionable to monitor the speed. 
  -- @return #VELOCITY_POSITIONABLE
  function VELOCITY_POSITIONABLE:New( Positionable )
    local self = BASE:Inherit( self, VELOCITY:New() ) -- #VELOCITY_POSITIONABLE
    self:F( {} )
    self.Positionable = Positionable
    return self
  end

  --- Get the current velocity of the positionable in Mps (meters per second).
  -- @param #VELOCITY_POSITIONABLE self
  -- @return #number The velocity in meters per second, or 0 if the positionable does not exist.
  function VELOCITY_POSITIONABLE:Get()
    return self.Positionable:GetVelocityMPS() or 0
  end

  --- Get the current velocity in text, according the player or default @{Core.Settings}.
  -- @param #VELOCITY_POSITIONABLE self
  -- @param Core.Settings#SETTINGS Settings (Optional) The settings. Default are the settings of the player of a unit or group, otherwise `_SETTINGS`.
  -- @return #string The velocity in text according the player or default @{Core.Settings}
  function VELOCITY_POSITIONABLE:ToString( Settings ) -- R2.3
    local Positionable = self.Positionable
    self:F( { Group = Positionable and Positionable:GetName() } )

    -- Only units (including clients) and groups have players with own settings.
    local PlayerSettings = nil
    if Positionable and ( Positionable:IsInstanceOf( "UNIT" ) or Positionable:IsInstanceOf( "GROUP" ) ) then
      PlayerSettings = _DATABASE:GetPlayerSettings( Positionable:GetPlayerName() )
    end

    return self:GetText( Settings or PlayerSettings or _SETTINGS )
  end

end
