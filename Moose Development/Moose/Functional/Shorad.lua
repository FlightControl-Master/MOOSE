--- **Functional** - Short Range Air Defense System.
-- 
-- ===
--
-- ## Features: 
-- 
--   * Short Range Air Defense System
--   * Controls a network of short range air/missile defense groups.
-- 
-- ===
-- 
-- ## Missions:
--
-- ### [SHORAD - Short Range Air Defense](https://github.com/FlightControl-Master/MOOSE_MISSIONS/tree/master/Functional/Shorad)
-- 
-- ===
-- 
-- ### Author : **applevangelist**
--
-- @module Functional.Shorad
-- @image Functional.Shorad.jpg
--
-- Date: Nov 2021
-- Last Update: Dec 2026

-- DONE: WakeUpShorad with groups selected by MANTIS (ARM escorts) wakes only these, without zone scan and MANTIS callback - ends an endless loop (fix by Lekaa, 0.3.9).
-- DONE: A group woken twice in one alert keeps the longer wake time and the same random percentage (by Lekaa, 0.3.9).
-- DONE: Debug mode only draws the hit zone corridor of weapons with target data, before the same ARM was evaluated twice (found by Lekaa, 0.3.10, #2728).

-------------------------------------------------------------------------
--- **SHORAD** class, extends Core.Base#BASE
-- @type SHORAD
-- @field #string ClassName
-- @field #string name Name of this Shorad
-- @field #boolean debug Set the debug state
-- @field #string Prefixes String to be used to build the @{#Core.Set#SET_GROUP} 
-- @field #number Radius Shorad defense radius in meters
-- @field Core.Set#SET_GROUP Groupset The set of Shorad groups
-- @field Core.Set#SET_GROUP Samset The set of SAM groups to defend
-- @field #string Coalition The coalition of this Shorad
-- @field #number ActiveTimer How long a Shorad stays active after wake-up in seconds
-- @field #table ActiveGroups Table for the timer function
-- @field #string lid The log ID for the dcs.log
-- @field #boolean DefendHarms Default true, intercept incoming HARMS
-- @field #boolean DefendMavs Default true, intercept incoming AG-Missiles
-- @field #number DefenseLowProb Default 70, minimum detection limit
-- @field #number DefenseHighProb Default 90, maximum detection limit
-- @field #boolean UseEmOnOff Decide if we are using Emission on/off (default) or AlarmState red/green
-- @field #boolean shootandscoot If true, shoot and scoot between zones
-- @field #number SkateNumber Number of zones to consider
-- @field Core.Set#SET_ZONE SkateZones Zones in this set are considered
-- @field #number minscootdist Min distance of the next zone
-- @field #number maxscootdist Max distance of the next zone
-- @field #boolean scootrandomcoord If true, use a random coordinate in the zone and not the center
-- @field #string scootformation Formation to take for scooting, e.g. "Vee" or "Cone" 
-- @field #boolean SmokeDecoy Throw smoke decoys when activated, default false.
-- @field #number SmokeDecoyColor Smoke color, default SMOKECOLOR.White.
-- @field #number StaticTargetRadius Weapons targeting a static count as shot at the nearest SAM/SHORAD group within this radius (m), default 3000.
-- @field #number GlideRatio AGM-154 without target data: assumed range = release height x this ratio, default 10.
-- @field #number SeekerHalfAngle Weapons without target data: seeker half-angle in degrees of the target corridor, default 10.
-- @field #number CorridorMinWidth Weapons without target data: minimum half-width of the target corridor in meters, default 2000.
-- @field #string version Version string.
-- @extends Core.Fsm#FSM


--- *Good friends are worth defending.* Mr Tushman, Wonder (the Movie) 
-- 
-- Simple Class for a more intelligent Short Range Air Defense System
-- 
-- #SHORAD
-- Moose derived missile intercepting short range defense system.
-- Protects a network of SAM sites. Uses events to switch on the defense groups closest to the enemy.
-- Easily integrated with @{Functional.Mantis#MANTIS} to complete the defensive system setup.
--
-- ## Usage
--
-- Set up a #SET_GROUP for the SAM sites to be protected:  
-- 
--        `local SamSet = SET_GROUP:New():FilterPrefixes("Red SAM"):FilterCoalitions("red"):FilterStart()`   
--    
-- By default, SHORAD will defense against both HARMs and AG-Missiles with short to medium range. The default defense probability is 70-90%.
-- When a missile is detected, SHORAD will activate defense groups in the given radius around the target for 10 minutes. It will *not* react to friendly fire.    
--        
-- ### Start a new SHORAD system, parameters are:
--   
--  * Name: Name of this SHORAD.  
--  * ShoradPrefix: Filter for the Shorad #SET_GROUP.  
--  * Samset: The #SET_GROUP of SAM sites to defend.  
--  * Radius: Defense radius in meters. 
--  * ActiveTimer: Determines how many seconds the systems stay on red alert after wake-up call.  
--  * Coalition: Coalition, i.e. "blue", "red", or "neutral".* 
--    
--        `myshorad = SHORAD:New("RedShorad", "Red SHORAD", SamSet, 25000, 600, "red")`       
--
-- ## Customization options   
--  
--  * myshorad:SwitchDebug(debug)
--  * myshorad:SwitchHARMDefense(onoff)
--  * myshorad:SwitchAGMDefense(onoff)
--  * myshorad:SetDefenseLimits(low,high)
--  * myshorad:SetActiveTimer(seconds)
--  * myshorad:SetDefenseRadius(meters)
--  * myshorad:AddScootZones(ZoneSet,Number,Random,Formation)
--  * myshorad:SetUsingEmOnOff(switch)
--
-- ## How it works
--
--  * At start, all SHORAD groups go to sleep: emissions off (alarm state red), or alarm state green with `SetUsingEmOnOff(false)`.
--  * An enemy HARM or AG missile (detected with a probability between `DefenseLowProb` and `DefenseHighProb`) aimed at a protected SAM or a
--    SHORAD group wakes up all SHORAD groups within `Radius` around the target for `ActiveTimer` seconds (randomized 75-100%).
--    Further wake-up calls restart this timer.
--  * AGM-88, AGM-45 and AGM-154 shots without target data (e.g. range known mode) are handled like in @{Functional.Sead#SEAD}: groups with an
--    **emitting** radar in a corridor along the weapon's bearing (`SetHitZoneCorridor()`, 10° seeker half-angle, min. 2km half-width) are
--    candidates. The one closest to the bearing line counts as shot at, the others with a probability falling with their distance from the line.
--  * A SHORAD group that is itself the target evades (goes dark and relocates) **only** if a callback object (e.g. MANTIS via `AddCallBack()`)
--    allows the suppression; without a callback it wakes up and fights. Groups without a working radar (MANTIS ammo data) never evade.
--  * A weapon aimed at a static object counts as shot at the nearest SAM/SHORAD group within `StaticTargetRadius` (3000m).
--  * Sleeping or evading groups have the group property `SHORAD_ACTIVE` = false, awake groups true (used by SEAD and MANTIS).
--  * Groups spawned after `New()` are not put to sleep automatically.
--
-- @field #SHORAD
SHORAD = {
  ClassName = "SHORAD",
  version = "0.3.10",
  StaticTargetRadius = 3000, -- a weapon targeting a static object is treated as shot at the nearest SAM/SHORAD group within this radius (m), same as SEAD
  GlideRatio = 10, -- AGM-154 without target data: assumed range = release height x this ratio, same as SEAD
  SeekerHalfAngle = 10, -- weapons without target data: seeker half-angle (degrees) of the target corridor, same as SEAD
  CorridorMinWidth = 2000, -- weapons without target data: minimum half-width (m) of the target corridor, same as SEAD
  name = "MyShorad",
  debug = false,
  Prefixes = "",
  Radius = 20000,
  Groupset = nil,
  Samset = nil,
  Coalition = nil,
  ActiveTimer = 600, --stay on 10 mins
  ActiveGroups = {},
  lid = "",
  DefendHarms = true,
  DefendMavs = true,
  DefenseLowProb = 70,
  DefenseHighProb = 90,
  UseEmOnOff = true,
  shootandscoot = false,
  SkateNumber = 3,
  SkateZones = nil,
  minscootdist = 100,
  maxscootdist = 3000,
  scootrandomcoord = false, 
  SmokeDecoy = false,
  SmokeDecoyColor = SMOKECOLOR.White 
}

-----------------------------------------------------------------------
-- SHORAD System
-----------------------------------------------------------------------

do
  -- TODO Complete list?
  --- Missile enumerators
  -- @field Harms
  SHORAD.Harms = {
  ["AGM_88"] = "AGM_88",
  ["AGM_122"] = "AGM_122",
  ["AGM_84"] = "AGM_84",
  ["AGM_45"] = "AGM_45",
  ["ALARM"] = "ALARM",
  ["LD-10"] = "LD-10",
  ["X_58"] = "X_58",
  ["X_28"] = "X_28",
  ["X_25"] = "X_25",
  ["X_31"] = "X_31",
  ["Kh25"] = "Kh25",
  ["HY-2"] = "HY-2",
  ["ADM_141A"] = "ADM_141A",
  }
  
  --- TODO complete list?
  -- @field Mavs
  SHORAD.Mavs = {
  ["AGM"] = "AGM",
  ["C-701"] = "C-701",
  ["Kh25"] = "Kh25",
  ["Kh29"] = "Kh29",
  ["Kh31"] = "Kh31",
  ["Kh66"] = "Kh66",
  }
  
  --- Instantiates a new SHORAD object
  -- @param #SHORAD self
  -- @param #string Name (Optional) Name of this SHORAD. Default "MyShorad"
  -- @param #string ShoradPrefix (Optional) Filter for the Shorad #SET_GROUP. Default "SAM SHORAD"
  -- @param Core.Set#SET_GROUP Samset (Optional) The #SET_GROUP of SAM sites to defend. Default is based on default ShoradPrefix and default Coalition.
  -- @param #number Radius (Optional) Defense radius in meters, used to switch on SHORAD groups **within** this radius. Default is 20000m.
  -- @param #number ActiveTimer (Optional) Determines how many seconds the systems stay on red alert after wake-up call. Default 600s
  -- @param #string Coalition Coalition, i.e. "blue", "red", or "neutral"
  -- @param #boolean UseEmOnOff Use Emissions On/Off rather than Alarm State Red/Green (default: use Emissions switch)
  -- @param #boolean SmokeDecoy (Optional) Throw smoke decoy when getting activated. Defaults to false.
  -- @param #number SmokeDecoyColor (Optional) SMOKECOLOR to use. Defaults to SMOKECOLOR.White
  -- @return #SHORAD self
  function SHORAD:New(Name, ShoradPrefix, Samset, Radius, ActiveTimer, Coalition, UseEmOnOff, SmokeDecoy, SmokeDecoyColor)
    local self = BASE:Inherit( self, FSM:New() )
    self:T({Name, ShoradPrefix, Samset, Radius, ActiveTimer, Coalition})

    -- Defaults first: before, the set was built with nil prefix/coalition, i.e. it contained ALL ground groups of all coalitions,
    -- and their emissions were switched off by _InitState().
    if type(Coalition) == "number" then Coalition = UTILS.GetCoalitionName(Coalition) end
    Coalition = string.lower(Coalition or "blue") -- "Red" did not match the lower case names in _CheckCoalition()
    ShoradPrefix = ShoradPrefix or "SAM SHORAD"

    local GroupSet = SET_GROUP:New():FilterPrefixes(ShoradPrefix):FilterCoalitions(Coalition):FilterCategoryGround():FilterStart()

    self.name = Name or "MyShorad"
    self.Prefixes = ShoradPrefix
    self.Radius = Radius or 20000
    self.Coalition = Coalition
    self.Samset = Samset or GroupSet
    self.ActiveTimer = ActiveTimer or 600
    self.ActiveGroups = {}
    self.Groupset = GroupSet
    self.DefendHarms = true
    self.DefendMavs = true
    self.DefenseLowProb = 70 -- probability to detect a missile shot, low margin
    self.DefenseHighProb = 90  -- probability to detect a missile shot, high margin
    self.UseEmOnOff = true -- Decide if we are using Emission on/off (default) or AlarmState red/green
    
    if UseEmOnOff == false then self.UseEmOnOff = UseEmOnOff end
    
    if SmokeDecoy then
      self.SmokeDecoy = SmokeDecoy
      self.SmokeDecoyColor = SmokeDecoyColor or SMOKECOLOR.White
    end
    
    self:I("*** SHORAD - Started Version "..SHORAD.version)
    -- Set the string id for output to DCS.log file.
    self.lid=string.format("SHORAD %s | ", self.name)
    self:_InitState()
    self:HandleEvent(EVENTS.Shot, self.HandleEventShot)
    
    -- Start State.
    self:SetStartState("Running")
    self:AddTransition("*",             "WakeUpShorad",                 "*")
    self:AddTransition("*",             "CalculateHitZone",             "*")
    self:AddTransition("*",             "ShootAndScoot",                "*")
    
    return self
  end
  
  --- Put all sleeping groups to sleep state: emission off (alarm state red), or alarm state GREEN. Awake groups are left alone,
  -- their sleep timer puts them to sleep in the current mode.
  -- @param #SHORAD self
  -- @return #SHORAD self
  function SHORAD:_InitState()
    self:T(self.lid .. " _InitState")
    local set = self.Groupset
    self:T({set = set})
    local aliveset = set:GetAliveSet() --#table
    for _,_group in pairs (aliveset) do
     -- Skip awake groups: SetUsingEmOnOff() during the mission switched them off while their timer kept running and SHORAD_ACTIVE stayed true.
     if self.ActiveGroups[_group:GetName()] then
      -- awake, nothing to do
     elseif self.UseEmOnOff then
      --_group:SetAIOff()
      _group:EnableEmission(false)
      _group:OptionAlarmStateRed() --Wrapper.Group#GROUP
     else
      _group:OptionAlarmStateGreen() --Wrapper.Group#GROUP
     end
     _group:OptionDisperseOnAttack(30)
    end
    -- gather entropy
    for i=1,100 do
      math.random()
    end
    return self
  end
  
  --- Add a SET_ZONE of zones for Shoot&Scoot
  -- @param #SHORAD self
  -- @param Core.Set#SET_ZONE ZoneSet Set of zones to be used. Units will move around to the next (random) zone between 100m and 3000m away.
  -- @param #number Number (Optional) Number of closest zones to be considered, defaults to 3.
  -- @param #boolean Random If true, use a random coordinate inside the next zone to scoot to.
  -- @param #string Formation (Optional) Formation to use, defaults to "Cone". See mission editor dropdown for options.
  -- @return #SHORAD self
  function SHORAD:AddScootZones(ZoneSet, Number, Random, Formation)
    self:T(self.lid .. " AddScootZones")
    self.SkateZones = ZoneSet
    self.SkateNumber = Number or 3
    self.shootandscoot = true
    self.scootrandomcoord = Random
    self.scootformation = Formation or "Cone"   
    return self
  end
  
  --- Switch debug state on
  -- @param #SHORAD self
  -- @param #boolean debug Switch debug on (true) or off (false)
  -- @return #SHORAD self 
  function SHORAD:SwitchDebug(onoff)
    self:T( { onoff } )
    if onoff then
      self:SwitchDebugOn()
    else
      self:SwitchDebugOff()
    end
    return self
  end
  
  --- Switch debug state on
  -- @param #SHORAD self
  -- @return #SHORAD self 
  function SHORAD:SwitchDebugOn()
     self.debug = true
     --tracing
     BASE:TraceOn()
     BASE:TraceClass("SHORAD")
     return self
  end
  
  --- Switch debug state off
  -- @param #SHORAD self
  -- @return #SHORAD self 
  function SHORAD:SwitchDebugOff()
    self.debug = false
    BASE:TraceOff()
    return self
  end
  
  --- Switch defense for HARMs
  -- @param #SHORAD self
  -- @param #boolean onoff (Optional) false switches the defense off, defaults to true.
  -- @return #SHORAD self
  function SHORAD:SwitchHARMDefense(onoff)
    self:T( { onoff } )
    -- was `onoff or true`, i.e. false became true and the defense could not be switched off
    self.DefendHarms = (onoff ~= false)
    return self
  end

  --- Switch defense for AGMs
  -- @param #SHORAD self
  -- @param #boolean onoff (Optional) false switches the defense off, defaults to true.
  -- @return #SHORAD self
  function SHORAD:SwitchAGMDefense(onoff)
    self:T( { onoff } )
    self.DefendMavs = (onoff ~= false)
    return self
  end
  
  --- Set defense probability limits
  -- @param #SHORAD self
  -- @param #number low Minimum detection limit, integer 1-100
  -- @param #number high Maximum detection limit integer 1-100
  -- @return #SHORAD self 
  function SHORAD:SetDefenseLimits(low,high)
    self:T( { low, high } )
    local low = low or 70
    local high = high or 90
    if (low < 0) or (low > 100) or (low > high) then
      low = 70
    end
    if (high < 0) or (high > 100) or (high < low ) then
      high = 90
    end
    self.DefenseLowProb = low
    self.DefenseHighProb = high
    return self
  end
  
  --- Set the number of seconds a SHORAD site will stay active
  -- @param #SHORAD self
  -- @param #number seconds Number of seconds systems stay active
  -- @return #SHORAD self 
  function SHORAD:SetActiveTimer(seconds)
    self:T(self.lid .. " SetActiveTimer")
    local timer = seconds or 600
    if timer < 0 then
      timer = 600
    end
    self.ActiveTimer = timer
    return self
  end

  --- Set the number of meters for the SHORAD defense zone
  -- @param #SHORAD self
  -- @param #number meters Radius of the defense search zone in meters. #SHORADs in this range around a targeted group will go active 
  -- @return #SHORAD self 
  function SHORAD:SetDefenseRadius(meters)
  self:T(self.lid .. " SetDefenseRadius")
    local radius = meters or 20000
    if radius < 0 then
      radius = 20000
    end
    self.Radius = radius
    return self
  end
  
  --- Set the seeker corridor for weapons fired without target data (AGM-88, AGM-45, AGM-154 in range known/pre-briefed mode).
  -- Emitting SHORAD groups and protected SAMs in this corridor along the weapon's bearing are candidates: the one closest to the
  -- bearing line counts as shot at, the others with a probability falling with their distance from the line.
  -- @param #SHORAD self
  -- @param #number HalfAngle (Optional) Seeker half-angle in degrees, defaults to 10.
  -- @param #number MinHalfWidth (Optional) Minimum half-width of the corridor in meters, defaults to 2000.
  -- @return #SHORAD self
  function SHORAD:SetHitZoneCorridor(HalfAngle, MinHalfWidth)
    self.SeekerHalfAngle = HalfAngle or 10
    self.CorridorMinWidth = MinHalfWidth or 2000
    return self
  end

  --- Set using Emission on/off instead of changing alarm state. Re-initializes all (sleeping) SHORAD groups.
  -- @param #SHORAD self
  -- @param #boolean switch If true, use emission on/off (alarm state stays red), else alarm state red/green.
  -- @return #SHORAD self
  function SHORAD:SetUsingEmOnOff(switch)
  self:T(self.lid .. " SetUsingEmOnOff")
    local new = switch or false
    if new ~= self.UseEmOnOff then
      self.UseEmOnOff = new
      -- Before, groups initialized with emission OFF stayed silent forever after switching to alarm state mode
      -- (WakeUp then only sets alarm red, it does not switch emissions on).
      for _,_group in pairs(self.Groupset:GetAliveSet()) do
        if new == false and not self.ActiveGroups[_group:GetName()] then _group:EnableEmission(true) end
      end
      self:_InitState()
    end
    return self
  end
  
  --- Check if a HARM was fired
  -- @param #SHORAD self
  -- @param #string WeaponName
  -- @return #boolean Returns true for a match
  function SHORAD:_CheckHarms(WeaponName)
    self:T(self.lid .. " _CheckHarms")
    self:T( { WeaponName } )
    local hit = false
    if self.DefendHarms then
      for _,_name in pairs (SHORAD.Harms) do
        if string.find(WeaponName,_name,1,true) then hit = true end
      end
    end
    return hit
  end
  
  --- Check if an AGM was fired
  -- @param #SHORAD self
  -- @param #string WeaponName
  -- @return #boolean Returns true for a match
  function SHORAD:_CheckMavs(WeaponName)
    self:T(self.lid .. " _CheckMavs")
    self:T( { WeaponName } )
    local hit = false
    if self.DefendMavs then
      for _,_name in pairs (SHORAD.Mavs) do
        if string.find(WeaponName,_name,1,true) then hit = true end
      end
    end
    return hit
  end
  
  --- Check the coalition of the attacker
  -- @param #SHORAD self
  -- @param #string Coalition name
  -- @return #boolean Returns false for a match
  function SHORAD:_CheckCoalition(Coalition)
    self:T(self.lid .. " _CheckCoalition")
    local owncoalition = self.Coalition
    local othercoalition = ""
    if Coalition == 0 then 
      othercoalition = "neutral"
    elseif Coalition == 1 then
      othercoalition = "red"
    else
      othercoalition = "blue"
    end
    self:T({owncoalition = owncoalition, othercoalition = othercoalition})
    if owncoalition ~= othercoalition then
      return true
    else
      return false
    end
  end
  
  --- Check if the missile is aimed at a SHORAD
  -- @param #SHORAD self
  -- @param #string TargetGroupName Name of the target group
  -- @return #boolean Returns true for a match, else false
  function SHORAD:_CheckShotAtShorad(TargetGroupName)
    self:T(self.lid .. " _CheckShotAtShorad")
    -- Exact name match. Before: substring match, i.e. a target "SAM-1" also matched a SHORAD group "SAM-1 SHORAD".
    local grp = self.Groupset:FindGroup(TargetGroupName)
    return (grp ~= nil and grp:IsAlive()) and true or false
  end
  
  --- Check if the missile is aimed at a SAM site
  -- @param #SHORAD self
  -- @param #string TargetGroupName Name of the target group
  -- @return #boolean Returns true for a match, else false
  function SHORAD:_CheckShotAtSams(TargetGroupName)
    self:T(self.lid .. " _CheckShotAtSams")
    -- Exact name match, see _CheckShotAtShorad()
    local grp = self.Samset:FindGroup(TargetGroupName)
    return (grp ~= nil and grp:IsSAM()) and true or false
  end
  
  --- Set an object to call back when going evasive.
  -- @param #SHORAD self
  -- @param #table Object The object to call. 
  -- @return #SHORAD self
  function SHORAD:AddCallBack(Object)
    self:T({Class=Object.ClassName})
    self.CallBack = Object
    self.UseCallBack = true
    return self
  end
  
  --- Smoke a SHORAD Group
  -- @param #SHORAD self
  -- @param Wrapper.Group#GROUP Group The Shorad Group to Smoke
  -- @return self
  function SHORAD:_SmokeUnits(Group)
    if self.SmokeDecoy == true then
      if Group and Group:IsAlive() then
        local units = Group:GetUnits()
        for _,_unit in pairs(units) do
          local unit = _unit -- Wrapper.Unit#UNIT
          if unit and unit:IsAlive() then
            local coordinate = unit:GetCoordinate()
            if coordinate then
              -- Duration/Name were undefined globals (nil), now explicit: default duration, no name
              coordinate:SwitchSmokeOffsetOn()
              coordinate:Smoke(self.SmokeDecoyColor,nil,nil,nil,true,1,20)
              coordinate:Smoke(self.SmokeDecoyColor,nil,nil,nil,true,180,20)
              coordinate:Smoke(self.SmokeDecoyColor,nil,nil,nil,true,270,20)
              coordinate:Smoke(self.SmokeDecoyColor,nil,nil,nil,true,90,20)
            end
          end
        end
      end
    end
    return self
  end
  
  --- Calculate if the missile shot is detected
  -- @param #SHORAD self
  -- @return #boolean Returns true for a detection, else false
  function SHORAD:_ShotIsDetected()
    self:T(self.lid .. " _ShotIsDetected")
    --if self.debug then return true end
    local IsDetected = false
    local DetectionProb = math.random(self.DefenseLowProb, self.DefenseHighProb)  -- reference value
    local ActualDetection = math.random(1,100) -- value for this shot
    if ActualDetection <= DetectionProb then
      IsDetected = true
    end
    return IsDetected
  end
  
  --- [Internal] Estimate the time to impact of a weapon on a group, for the callback.
  -- @param #SHORAD self
  -- @param Wrapper.Weapon#WEAPON Weapon The weapon.
  -- @param Wrapper.Group#GROUP Group The target group.
  -- @return #number Time to impact in seconds, nil if the weapon or the group has no position.
  function SHORAD:_GetTimeToImpact(Weapon, Group)
    local wpos = Weapon and Weapon:IsExist() and Weapon:GetVec3()
    local gpos = Group and Group:GetVec3()
    if not (wpos and gpos) then return nil end
    -- Nominal speed, same data as SEAD. At the shot event the weapon still flies at launcher speed, so a measured speed
    -- is only used when it is plausible.
    local speed = 666
    for name,data in pairs(SEAD.HarmData) do
      if string.find(Weapon.typeName or "",name,1,true) then
        speed = data[2] * 340.29
        break
      end
    end
    local vnow = Weapon:GetSpeed() or 0
    if vnow > 0.5 * speed then speed = vnow end
    return math.floor(UTILS.VecDist3D(wpos, gpos) / speed)
  end
  
  --- Wake up #SHORADs in a zone with diameter Radius for ActiveTimer seconds
  -- @param #SHORAD self
  -- @param #string TargetGroup Name of the target group used to build the #ZONE. Can also be a list of names (all handled in one pass).
  -- @param #number Radius Radius of the #ZONE
  -- @param #number ActiveTimer Number of seconds to stay active
  -- @param #number TargetCat (optional) Category, i.e. Object.Category.UNIT or Object.Category.STATIC
  -- @param #boolean ShotAt If true, function is called after a shot
  -- @param #boolean TargetedShot (Optional) If true, the detected weapon directly targeted a SHORAD group
  -- @param #table selectedProtectors (Optional) Groups selected by MANTIS for this wake-up.
  -- @param #table wakeDurations (Optional) Wake durations by group for this alert.
  -- @param Wrapper.Weapon#WEAPON Weapon (Optional) The weapon that caused the alert. Passed to the callback, so MANTIS counts each ARM once.
  -- @return #SHORAD self 
  -- @usage Use this function to integrate with other systems, example   
  -- 
  -- local SamSet = SET_GROUP:New():FilterPrefixes("Blue SAM"):FilterCoalitions("blue"):FilterStart()
  -- myshorad = SHORAD:New("BlueShorad", "Blue SHORAD", SamSet, 22000, 600, "blue")
  -- myshorad:SwitchDebug(true)
  -- mymantis = MANTIS:New("BlueMantis","Blue SAM","Blue EWR",nil,"blue",false,"Blue Awacs")
  -- mymantis:AddShorad(myshorad,720)
  -- mymantis:Start()
  function SHORAD:onafterWakeUpShorad(From, Event, To, TargetGroup, Radius, ActiveTimer, TargetCat, ShotAt, TargetedShot, selectedProtectors, wakeDurations, Weapon)
    self:T(self.lid .. " WakeUpShorad")
    --self:T({TargetGroup, Radius, ActiveTimer, TargetCat})
    
    local TDiff = 4

    -- stop a running sleep timer of a group
    local function StopTimer(groupname)
      local active = self.ActiveGroups[groupname]
      if active and active.Timer then
        active.Timer:Stop()
      end
      self.ActiveGroups[groupname] = nil
    end

    -- local function to switch off shorad again
    local function SleepShorad(group)
      -- Clear the entry also for dead groups (called by its own timer, no need to stop it). Before, it was only cleared for
      -- alive groups, i.e. groups that died while awake stayed in ActiveGroups forever.
      if group then self.ActiveGroups[group:GetName()] = nil end
      if group and group:IsAlive() then
        if self.UseEmOnOff then
          group:EnableEmission(false)
        else
          group:OptionAlarmStateGreen()
        end
        group:SetProperty("SHORAD_ACTIVE",false)
        local text = string.format("Sleeping SHORAD %s", group:GetName())
        self:T(text)
        local m = MESSAGE:New(text,10,"SHORAD"):ToAllIf(self.debug)
        --Shoot and Scoot
        if self.shootandscoot then
          self:__ShootAndScoot(1,group)
        else
          --group:RelocateGroundRandomInRadius(30,500,false,true,"Diamond",true)
        end
      end
    end
    
    -- The same group can be selected by MANTIS and found by the zone check in one alert.
    if ShotAt == true and self.UseCallBack then wakeDurations = {} end

    local function WakeUp(_group,groupname)
      local previousWake = wakeDurations and wakeDurations[groupname]
      if previousWake and previousWake.Timing >= ActiveTimer then return end
      local ammo = _group:GetProperty("MANTIS_AMMO") -- #table
      if ammo and (ammo.trLost or ammo.canSleep and ammo.empty) then return end
      -- shot at a group we protect
      local text = string.format("Waking up SHORAD %s", _group:GetName())
      self:T(text)
      local m = MESSAGE:New(text,10,"SHORAD"):ToAllIf(self.debug)
      if self.UseEmOnOff then
        _group:EnableEmission(true)
      end
      _group:OptionAlarmStateRed()
      _group:SetProperty("SHORAD_ACTIVE",true)
      local firstwake = (self.ActiveGroups[groupname] == nil)
      -- Smoke decoy only when getting activated. MANTIS calls WakeUpShorad every cycle while a threat is near its SAM,
      -- i.e. before, the decoys were thrown again every cycle.
      if firstwake then self:_SmokeUnits(_group) end
      -- (Re-)start the sleep timer. Before, a wake-up call for an active group did not extend its timer, i.e. under continued
      -- attack (or MANTIS wake-up calls every cycle) the group went to sleep after the first ActiveTimer anyway.
      -- Note: TIMER:Start() takes a delay in seconds - the old code passed timer.getTime() + ActiveTimer, i.e. the absolute mission time.
      StopTimer(groupname)
      -- Reuse the same percentage within one alert so a longer request cannot shorten the timer.
      local percent = previousWake and previousWake.Percent or math.random(75,100)
      local ontime = ActiveTimer * percent / 100
      local active = { Timing = ActiveTimer, Percent = percent, Timer = TIMER:New(SleepShorad,_group):Start(ontime) }
      self.ActiveGroups[groupname] = active
      if wakeDurations then wakeDurations[groupname] = active end
      --Shoot and Scoot, only on the first wake-up
      if firstwake and self.shootandscoot then
        self:__ShootAndScoot(TDiff,_group)
        TDiff=TDiff+1
      end
    end
    
    local function EvadeShorad(_group)
      if _group and _group:IsAlive() then
        local ammo = _group:GetProperty("MANTIS_AMMO") -- #table
        if TargetedShot and ammo and (not ammo.trUnits or next(ammo.trUnits) == nil or ammo.trLost) then return end
        local groupname = _group:GetName()
        if self.UseEmOnOff then
          _group:EnableEmission(false)
        end
        _group:OptionAlarmStateGreen()
        -- Back to the sleeping state. Before, the sleep timer kept running (it later switched the group off in the middle of a
        -- new wake-up) and SHORAD_ACTIVE stayed true, so MANTIS treated the group as active SHORAD and never managed it again.
        StopTimer(groupname)
        _group:SetProperty("SHORAD_ACTIVE",false)
        local text = string.format("Shot at SHORAD %s! Evading!", groupname)
        self:T(text)
        local m = MESSAGE:New(text,10,"SHORAD"):ToAllIf(self.debug)
        self:_SmokeUnits(_group)
        --Shoot and Scoot
        if self.shootandscoot then
          self:__ShootAndScoot(1,_group)
        else
          _group:RelocateGroundRandomInRadius(108,500,false,true,"Diamond",true) -- km/h now (was 30, interpreted as m/s off road)
        end
      end
    end

    ActiveTimer = ActiveTimer or self.ActiveTimer
    -- MANTIS already selected these groups. Skip the zone scan and the callback for the original alert.
    if selectedProtectors then
      for _,group in ipairs(selectedProtectors) do
        if group:IsAlive() then
          WakeUp(group,group:GetName())
        end
      end
      return self
    end

    local targetcat = TargetCat or Object.Category.UNIT
    -- TargetGroup is a name, or a list of names (hit zone prediction: all groups in the predicted zones in ONE pass, so a group that
    -- evades is not woken up again by the wake-up call for its neighbour).
    local targetlist = (type(TargetGroup) == "table") and TargetGroup or { TargetGroup }
    local targetnames = {}
    local targetzones = {}
    for _,targetgroup in pairs(targetlist) do
      targetnames[targetgroup] = true
      local targetvec2 = nil
      -- Unknown or dead targets crashed here before (nil:GetVec2()).
      if targetcat == Object.Category.UNIT then
        local grp = GROUP:FindByName(targetgroup)
        targetvec2 = grp and grp:GetVec2() or nil
      elseif targetcat == Object.Category.STATIC then
        local static = STATIC:FindByName(targetgroup,false)
        targetvec2 = static and static:GetVec2() or nil
      else
        local sam = self.Samset:GetRandom()
        targetvec2 = sam and sam:GetVec2() or nil
      end
      if targetvec2 then
        -- defense zone to check, not registered in the database
        targetzones[#targetzones+1] = ZONE_RADIUS:New("Shorad",targetvec2,Radius or self.Radius,true)
      else
        self:T(self.lid.."WakeUpShorad - no position for target "..tostring(targetgroup))
      end
    end
    if #targetzones == 0 then
      return self
    end
    local groupset = self.Groupset --Core.Set#SET_GROUP
    local shoradset = groupset:GetAliveSet() --#table

    local function IsInAnyZone(_group)
      for _,_zone in pairs(targetzones) do
        if _group:IsAnyInZone(_zone) then return true end
      end
      return false
    end

    -- go through set and find the one(s) to activate

    for _,_group in pairs (shoradset) do

      local groupname = _group:GetName()

      if targetnames[groupname] and ShotAt==true then
        -- Shot at a SHORAD group
        local ammo = _group:GetProperty("MANTIS_AMMO") -- #table
        local radarless = TargetedShot and ammo and (not ammo.trUnits or next(ammo.trUnits) == nil or ammo.trLost)
        if radarless then
          WakeUp(_group,groupname)
        else
          local allow = false
          if self.CallBack and self.UseCallBack == true then
            allow = self.CallBack:SeadAllowSuppression(_group, groupname, nil, Weapon and Weapon.typeName, Weapon, self:_GetTimeToImpact(Weapon, _group), nil, targetnames, wakeDurations)
          end
          if allow == true then
            if TargetedShot and ammo then
              -- unit #1 can be dead (crash), skill can be unknown (crash on SEAD.TargetSkill[nil])
              local unit = _group:GetFirstUnitAlive()
              local targetskill = unit and unit:GetSkill() or "Random"
              if targetskill == "Random" or SEAD.TargetSkill[targetskill] == nil then
                local skills = { "Average", "Good", "High", "Excellent" }
                targetskill = skills[math.random(1,4)]
              end
              local delay = math.random(SEAD.TargetSkill[targetskill].DelayOn[1], SEAD.TargetSkill[targetskill].DelayOn[2]) / 10
              timer.scheduleFunction(EvadeShorad,_group,timer.getTime() + delay)
            else
              EvadeShorad(_group)
            end
          else
            WakeUp(_group,groupname)
          end
        end
      elseif targetnames[groupname] or IsInAnyZone(_group) then
        WakeUp(_group,groupname)
      end -- end if
    end -- end in pairs
    return self
  end
  
  --- (Internal) Calculate hit zone of an AGM-88, AGM-45 or AGM-154 fired without target data. Uses the same prediction as SEAD.
  -- @param #SHORAD self
  -- @param #table SEADWeapon DCS.Weapon object
  -- @param Core.Point#COORDINATE pos0 Position of the plane when it fired
  -- @param #number height Height when the missile was fired
  -- @param Wrapper.Group#GROUP SEADGroup Attacker group
  -- @param #string SEADWeaponName (Optional) Weapon type name, defaults to AGM-88 data.
  -- @param #number LastHeading (Internal) Ground track of the previous check, 1 second ago.
  -- @param #number Tries (Internal) Number of checks so far.
  -- @param #boolean DrawOnly (Internal) Debug: only draw the corridor, no reaction (the weapon has target data and is handled by the normal path).
  -- @return #SHORAD self
  function SHORAD:onafterCalculateHitZone(From,Event,To,SEADWeapon,pos0,height,SEADGroup,SEADWeaponName,LastHeading,Tries,DrawOnly)
    self:T("**** Calculating hit zone for "..tostring(SEADWeaponName))
    if SEADWeapon and SEADWeapon:isExist() and pos0 and height then

      local mheight = height

      -- Predicted range, velocity and max range - shared with SEAD. Before: always AGM-88 data and no cap at the max range.
      local Ropt, mveloc, _, maxrange = SEAD.PredictHitRange(SEADWeaponName, mheight, self.GlideRatio)

      -- Current ground track (weapon position, velocity heading), same as SEAD. Wait until the weapon flies straight
      -- (off-boresight shots turn hard after launch), max 10s. Before: nose heading, corridor from the launch point.
      local origin, wph, remaining, settled = SEAD.HitZoneTrack(SEADWeapon, pos0, maxrange, LastHeading)
      if not origin then return self end
      Tries = Tries or 0
      if (not settled) and Tries < 10 then
        self:__CalculateHitZone(1,SEADWeapon,pos0,height,SEADGroup,SEADWeaponName,wph,Tries+1,DrawOnly)
        return self
      end

      -- SHORAD groups (evade or wake up) and protected SAMs (SHORADs around them wake up), each once (Samset can contain the SHORADs)
      local groups, done = {}, {}
      for _,set in pairs({self.Groupset, self.Samset}) do
        for _,_grp in pairs(set:GetAliveSet()) do
          local name = _grp:GetName()
          if not done[name] then
            done[name] = true
            groups[#groups+1] = _grp
          end
        end
      end

      -- Candidates: emitting groups in the seeker corridor ahead of the weapon along its flight path, same selection as SEAD (SEAD.HitZoneCandidates).
      -- The primary target (closest to the track line) for sure, the others with a probability falling with their distance from the line.
      -- Sleeping SHORADs do not emit and are no candidates, they are woken up if an emitting candidate near them is shot at.
      -- Before: the nearest group per 20km zone (others did not react), then all groups in three 20km circles (incl. dark sites).
      local candidates = SEAD.HitZoneCandidates(origin, wph, remaining, groups, self.SeekerHalfAngle, self.CorridorMinWidth)
      if self.debug then
        SEAD.DrawHitZone(origin, wph, remaining, self.SeekerHalfAngle, self.CorridorMinWidth, candidates,
          string.format("%s | height=%dm | heading=%d | velocity=%dm/s | Ropt=%dm | checks %d", tostring(SEADWeaponName), mheight, wph, mveloc, Ropt, Tries+1))
      end
      -- Weapon with target data in debug mode: already evaluated at the shot, do not count it twice (#2728).
      if DrawOnly then return self end
      local targets = {}
      for _,_cand in ipairs(candidates) do
        if math.random() <= _cand.prob then
          local name = _cand.group:GetName()
          targets[#targets+1] = name
          self:T(string.format("*** Found Target = %s | cross %dm | p=%.2f", name, _cand.cross, _cand.prob))
        end
      end
      -- one pass for all, see onafterWakeUpShorad()
      if #targets > 0 then
        self:WakeUpShorad(targets, self.Radius, self.ActiveTimer, Object.Category.UNIT, true, nil, nil, nil, WEAPON:New(SEADWeapon))
      end
    end
    return self
  end
  
  --- (Internal) Shoot and Scoot
  -- @param #SHORAD self
  -- @param #string From
  -- @param #string Event
  -- @param #string To
  -- @param Wrapper.Group#GROUP Shorad Shorad group
  -- @return #SHORAD self 
  function SHORAD:onafterShootAndScoot(From,Event,To,Shorad)
    self:T( { From,Event,To } )
    local possibleZones = {}
    local mindist = self.minscootdist or 100
    local maxdist = self.maxscootdist or 3000
    if Shorad and Shorad:IsAlive() then
      local NowCoord = Shorad:GetCoordinate()
      if not (NowCoord and self.SkateZones) then return self end
      -- Collect all zones in range and take the SkateNumber CLOSEST ones (as documented). Before, the first ones found in
      -- (random) table order were taken, and the random pick was skewed (first and last zone half as likely).
      for _,_zone in pairs(self.SkateZones.Set) do
        local zone = _zone -- Core.Zone#ZONE_RADIUS
        local dist = NowCoord:Get2DDistance(zone:GetCoordinate())
        if dist >= mindist and dist <= maxdist then
          possibleZones[#possibleZones+1] = { zone = zone, dist = dist }
        end
      end
      table.sort(possibleZones, function(a,b) return a.dist < b.dist end)
      local n = math.min(#possibleZones, self.SkateNumber or 3)
      if n > 0 and Shorad:GetVelocityKMH() < 2 then
        local rand = math.random(1,n)
        self:T(self.lid .. " ShootAndScoot to zone "..rand)
        local tozone = possibleZones[rand].zone
        local ToCoordinate = tozone:GetCoordinate()
        if self.scootrandomcoord then
          ToCoordinate = tozone:GetRandomCoordinate(nil,nil,{land.SurfaceType.LAND,land.SurfaceType.ROAD})
        end
        local formation = self.scootformation or "Cone"
        Shorad:RouteGroundTo(ToCoordinate,20,formation,1)
      end
    end
    return self
  end
  
  --- Main function - work on the EventData
  -- @param #SHORAD self
  -- @param Core.Event#EVENTDATA EventData The event details table data set
  -- @return #SHORAD self 
  function SHORAD:HandleEventShot( EventData )
    --self:T( { EventData.id } )
    self:T(self.lid .. " HandleEventShot")
    local ShootingWeapon = EventData.Weapon -- Identify the weapon fired
    local ShootingWeaponName = EventData.WeaponName -- return weapon type
    -- get firing coalition
    if not EventData.IniGroup then return self end
    local weaponcoalition = EventData.IniGroup:GetCoalition()
    -- get detection probability
    if self:_CheckCoalition(weaponcoalition) then --avoid overhead on friendly fire
      local IsDetected = self:_ShotIsDetected()
      -- convert to text
      local DetectedText = "false"
      if IsDetected then 
        DetectedText = "true"
      end
      local text = string.format("%s Missile Launched = %s | Detected probability state is %s", self.lid, ShootingWeaponName, DetectedText)
      self:T( text )
      local m = MESSAGE:New(text,10,"Info"):ToAllIf(self.debug)
      --
      if (self:_CheckHarms(ShootingWeaponName) or self:_CheckMavs(ShootingWeaponName)) and IsDetected then
        -- get target data
        local targetdata = ShootingWeapon and ShootingWeapon:getTarget() or nil -- Identify target
        -- AGM-88, AGM-45 or AGM-154 without target data (e.g. range known mode): predict the hit zone, like SEAD.
        -- Before: AGM-88 only, and debug mode also took this path for ALL shots and returned, i.e. the normal path never ran.
        local ishitzone = string.find(ShootingWeaponName,"AGM_88",1,true) or string.find(ShootingWeaponName,"AGM_45",1,true)
                          or string.find(ShootingWeaponName,"AGM_154",1,true)
        if (not targetdata or self.debug) and ishitzone and EventData.IniUnit then
          self:T("**** Tracking "..ShootingWeaponName.." with no target data.")
          local pos0 = EventData.IniUnit:GetCoordinate()
          local fheight = EventData.IniUnit:GetHeight()
          self:__CalculateHitZone(SEAD.HitZoneDelay(ShootingWeaponName),ShootingWeapon,pos0,fheight,EventData.IniGroup,ShootingWeaponName,nil,nil,targetdata ~= nil)
        end
        if not targetdata then
          return self
        end
        
        local targetcat = Object.getCategory(targetdata) -- Identify category
        self:T(string.format("Target Category (3=STATIC, 1=UNIT)= %s",tostring(targetcat)))
        self:T({targetdata})
        local targetunit = nil
        if targetcat == Object.Category.UNIT then -- UNIT
          targetunit = UNIT:Find(targetdata)
        elseif targetcat == Object.Category.STATIC then  -- STATIC
          -- Static target (e.g. a static radar of a SAM site): take the nearest SAM or SHORAD group, but only if it is close.
          -- Before, any static anywhere on the map (bunker, building) made the nearest SAM/SHORAD the target, regardless of distance.
          local tgtcoord = COORDINATE:NewFromVec3(targetdata:getPoint())
          local sam = self.Samset:FindNearestGroupFromPointVec2(tgtcoord)
          local shorad = self.Groupset:FindNearestGroupFromPointVec2(tgtcoord)
          local samDistance = sam and sam:GetCoordinate() and tgtcoord:Get2DDistance(sam:GetCoordinate()) or math.huge
          local shoradDistance = shorad and shorad:GetCoordinate() and tgtcoord:Get2DDistance(shorad:GetCoordinate()) or math.huge
          local maxdist = self.StaticTargetRadius or 3000

          targetunit = nil
          if samDistance <= maxdist or shoradDistance <= maxdist then
            targetunit = (samDistance < shoradDistance) and sam or shorad
          end
          if targetunit then
            targetcat = Object.Category.UNIT
          end
        end   
        if targetunit and targetunit:IsAlive() then
          local targetunitname = targetunit:GetName()
          local targetgroup = nil
          local targetgroupname = "none"
          if targetcat == Object.Category.UNIT then
            if targetunit.ClassName == "UNIT" then
              targetgroup = targetunit:GetGroup()
            elseif targetunit.ClassName == "GROUP" then
              targetgroup = targetunit
            end
            targetgroupname = targetgroup:GetName() -- group name
          elseif targetcat == Object.Category.STATIC then
            targetgroup = targetunit
            targetgroupname = targetunitname
          end
          local text = string.format("%s Missile Target = %s", self.lid, tostring(targetgroupname))
          self:T( text )
          local m = MESSAGE:New(text,10,"Info"):ToAllIf(self.debug)
          -- check if we or a SAM site are the target 
          local shotatus = self:_CheckShotAtShorad(targetgroupname) --#boolean
          local shotatsams = self:_CheckShotAtSams(targetgroupname) --#boolean
          -- if being shot at, find closest SHORADs to activate
          if shotatsams or shotatus then
            self:T({shotatsams=shotatsams,shotatus=shotatus})
            self:WakeUpShorad(targetgroupname, self.Radius, self.ActiveTimer, targetcat, true, shotatus, nil, nil, WEAPON:New(ShootingWeapon))
          end
        end  
      end
    end
    return self
  end 
--
end
-----------------------------------------------------------------------
-- SHORAD end
-----------------------------------------------------------------------
