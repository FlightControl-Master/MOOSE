--- **Functional** - Make SAM sites evasive and execute defensive behaviour when being fired upon.
--
-- ===
--
-- ## Features:
--
--   * By default, mobile SAM sites relocate when suppression starts.
--   * When SAM sites are being fired upon, the SAMs will take defensive action by shutting down their radars.
--   * SEAD calculates the time it takes for a HARM to reach the target - and will attempt to minimize the shut-down time.
--   * Detection and evasion of shots has a random component based on the skill level of the SAM groups.
--
-- ===
--
-- ## Missions:
--
-- [SEV - SEAD Evasion](https://github.com/FlightControl-Master/MOOSE_MISSIONS/tree/master/Functional/Sead)
--
-- ===
--
-- ### Authors: **applevangelist**, **FlightControl**
--
-- Last Update: December 2026
--
-- ===
--
-- @module Functional.Sead
-- @image SEAD.JPG

---
-- @type SEAD
-- @field #string ClassName The Class Name.
-- @field #table TargetSkill Table of target skills.
-- @field #table SEADGroupPrefixes Table of SEAD prefixes.
-- @field #table SuppressedGroups Table of currently suppressed groups.
-- @field #number EngagementRange Engagement Range.
-- @field #number Padding Padding in seconds.
-- @field #boolean RelocateOnSuppression Order mobile SAM sites to relocate when suppression starts. Defaults to true.
-- @field #function CallBack Callback function for suppression plans.
-- @field #boolean UseCallBack Switch for callback function to be used.
-- @field #boolean debug Debug switch.
-- @field #boolen WeaponTrack Track switch, if true track weapon speed for 30 secs.
-- @field #table SuppressionState Table of active/planned suppressions, indexed by group name.
-- @field #table WeaponTracks Table of tracked weapons (WEAPON object => groups waiting for its impact).
-- @field #number TrackInterval Weapon tracking time step in seconds.
-- @field #number StayActive Shots from afar: stay active until the weapon is this many seconds out.
-- @field #number FarShot Shots with an estimated flight time above this many seconds count as "from afar".
-- @field #number GlideRatio Glide weapons (AGM-154) without target data: assumed range = release height x this ratio.
-- @field #number StaticTargetRadius Shots at a static: only SEAD groups within this radius (meters) count as attacked.
-- @field #number SeekerHalfAngle Weapons without target data: seeker half-angle in degrees of the target corridor, default 10.
-- @field #number CorridorMinWidth Weapons without target data: minimum half-width of the target corridor in meters, default 2000.
-- @extends Core.Fsm#FSM

--- Make SAM sites execute evasive and defensive behaviour when being fired upon.
--
-- This class is very easy to use. Just setup a SEAD object by using @{#SEAD.New}() and SAMs will evade and take defensive action when being fired upon.
-- By default, once a HARM attack is detected, SEAD will shut down the radars of the attacked SAM site and take evasive action by moving the SAM
-- vehicles around (*if* they are driveable, that is). There's a component of randomness in detection and evasion, which is based on the
-- skill set of the SAM set (the higher the skill, the more likely). When a missile is fired from far away, the SAM will stay active for a 
-- period of time to stay defensive, before it takes evasive actions.
-- 
-- # Constructor:
--
-- Use the @{#SEAD.New}() constructor to create a new SEAD object.
--
--       SEAD_RU_SAM_Defenses = SEAD:New( { 'RU SA-6 Kub', 'RU SA-6 Defenses', 'RU MI-26 Troops', 'RU Attack Gori' } )
--
-- @field #SEAD
SEAD = {
  ClassName = "SEAD",
  -- Evade: chance in percent that the crew does NOT react at all.
  -- DelayOn: reaction time window in seconds until the radar goes off.
  -- Margin: the crew switches off at the latest when the tracked weapon is this many seconds out.
  --         A small margin means a slow crew can be too late - the pilot's chance.
  TargetSkill = {
    Average   = { Evade = 30, DelayOn = { 40, 60 }, Margin = 3  } ,
    Good      = { Evade = 20, DelayOn = { 30, 50 }, Margin = 6  } ,
    High      = { Evade = 15, DelayOn = { 20, 40 }, Margin = 10 } ,
    Excellent = { Evade = 10, DelayOn = { 10, 30 }, Margin = 15 }
  },
  SEADGroupPrefixes = {},
  SuppressedGroups = {},
  SuppressionState = {},
  WeaponTracks = {},
  TrackInterval = 0.5,
  StayActive = 90,
  FarShot = 600,
  GlideRatio = 10,
  SeekerHalfAngle = 10,
  CorridorMinWidth = 2000,
  StaticTargetRadius = 3000,
  EngagementRange = 75, --  default 75% engagement range Feature Request #1355
  Padding = 15,
  RelocateOnSuppression = true,
  CallBack = nil,
  UseCallBack = false,
  debug = false,
  WeaponTrack = false,
}

  --- Missile enumerators
  -- @field Harms
  SEAD.Harms = {
  ["AGM_88"] = "AGM_88",
  ["AGM_122"] = "AGM_122",
  ["AGM_84"] = "AGM_84",
  ["AGM_45"] = "AGM_45",
  ["AGM_65"] = "AGM_65",
  ["ALARM"] = "ALARM",
  ["LD-10"] = "LD-10",
  ["X_58"] = "X_58",
  ["X_28"] = "X_28",
  ["X_25"] = "X_25",
  ["X_31"] = "X_31",
  ["Kh25"] = "Kh25",
  ["BGM_109"] = "BGM_109",
  ["AGM_154"] = "AGM_154",
  ["HY-2"] = "HY-2",
  ["ADM_141A"] = "ADM_141A",
  }

  --- Missile enumerators - from DCS ME and Wikipedia
  -- @field HarmData
  SEAD.HarmData = {
  -- km and mach
  ["AGM_88"] = { 150, 3},
  ["AGM_45"] = { 12, 2},
  ["AGM_65"] = { 16, 0.9},
  ["AGM_122"] = { 16.5, 2.3},
  ["AGM_84"] = { 280, 0.8},
  ["ALARM"] = { 45, 2},
  ["LD-10"] = { 60, 4},
  ["X_58"] = { 70, 4},
  ["X_28"] = { 80, 2.5},
  ["X_25"] = { 25, 0.76},
  ["X_31"] = {150, 3},
  ["Kh25"] = {25, 0.8},
  ["BGM_109"] = {460, 0.705}, --in-game ~465kn
  ["AGM_154"] = {130, 0.61},
  ["HY-2"] = {90,1},
  ["ADM_141A"] = {126,0.6},
  }

--- Creates the main object which is handling defensive actions for SA sites or moving SA vehicles.
-- When an anti radiation missile is fired (KH-58, KH-31P, KH-31A, KH-25MPU, HARM missiles), the SA will shut down their radars and will take evasive actions...
-- Chances are big that the missile will miss.
-- @param #SEAD self
-- @param #table SEADGroupPrefixes Table of #string entries or single #string, which is a table of Prefixes of the SA Groups in the DCS mission editor on which evasive actions need to be taken.
-- @param #number Padding (Optional) Extra number of seconds to add to radar switch-back-on time
-- @return #SEAD self
-- @usage
-- -- CCCP SEAD Defenses
-- -- Defends the Russian SA installations from SEAD attacks.
-- SEAD_RU_SAM_Defenses = SEAD:New( { 'RU SA-6 Kub', 'RU SA-6 Defenses', 'RU MI-26 Troops', 'RU Attack Gori' } )
function SEAD:New( SEADGroupPrefixes, Padding )

  local self = BASE:Inherit( self, FSM:New() )
  self:T( SEADGroupPrefixes )

  if type( SEADGroupPrefixes ) == 'table' then
    for SEADGroupPrefixID, SEADGroupPrefix in pairs( SEADGroupPrefixes ) do
      self.SEADGroupPrefixes[SEADGroupPrefix] = SEADGroupPrefix
    end
  else
    self.SEADGroupPrefixes[SEADGroupPrefixes] = SEADGroupPrefixes
  end

  local padding = Padding or 10
  if padding < 10 then padding = 10 end
  self.Padding = padding
  self.UseEmissionsOnOff = true
  
  self.debug = false
  
  self.CallBack = nil
  self.UseCallBack = false
    
  self:HandleEvent( EVENTS.Shot, self.HandleEventShot )
  
  -- Start State.
  self:SetStartState("Running")
  self:AddTransition("*",             "ManageEvasion",                "*")
  self:AddTransition("*",             "CalculateHitZone",             "*")
  
  self:I("*** SEAD - Started Version 0.5.3")
  return self
end

--- Update the active SEAD Set (while running)
-- @param #SEAD self
-- @param #table SEADGroupPrefixes The prefixes to add, note: can also be a single #string
-- @return #SEAD self
function SEAD:UpdateSet( SEADGroupPrefixes )

  self:T( SEADGroupPrefixes )

  if type( SEADGroupPrefixes ) == 'table' then
    for SEADGroupPrefixID, SEADGroupPrefix in pairs( SEADGroupPrefixes ) do
      self.SEADGroupPrefixes[SEADGroupPrefix] = SEADGroupPrefix
    end
  else
    self.SEADGroupPrefixes[SEADGroupPrefixes] = SEADGroupPrefixes
  end

  return self
end

--- Sets the engagement range of the SAMs. Defaults to 75% to make it more deadly. Feature Request #1355
-- @param #SEAD self
-- @param #number range (Optional) Set the engagement range in percent, e.g. 55 (default 75)
-- @return #SEAD self
function SEAD:SetEngagementRange(range)
  self:T( { range } )
  range = range or 75
  if range < 0 or range > 100 then
    range = 75
  end
  self.EngagementRange = range
  self:T(string.format("*** SEAD - Engagement range set to %s",range))
  return self
end

--- Set the padding in seconds, which extends the radar off time calculated by SEAD
-- @param #SEAD self
-- @param #number Padding (Optional) Extra number of seconds to add for the switch-on (default 10 seconds)
-- @return #SEAD self
function SEAD:SetPadding(Padding)
  self:T( { Padding } )
  local padding = Padding or 10
  if padding < 10 then padding = 10 end
  self.Padding = padding
  return self
end

--- Set SEAD to use emissions on/off in addition to alarm state.
-- @param #SEAD self
-- @param #boolean Switch True for on, false for off.
-- @return #SEAD self
function SEAD:SwitchEmissions(Switch)
  self:T({Switch})
  self.UseEmissionsOnOff = Switch
  return self
end

--- Set an object to call back when going evasive.
-- The optional `:OnBeforeRelocate(Group, Name, Attacker)` callback can return false to skip only the default move.
-- @param #SEAD self
-- @param #table Object The object to call. Needs to have object functions as follows:
-- `:SeadSuppressionPlanned(Group, Name, SuppressionStartTime, SuppressionEndTime)` 
-- `:SeadSuppressionStart(Group, Name)`, 
-- `:SeadSuppressionEnd(Group, Name)`, 
-- @return #SEAD self
function SEAD:AddCallBack(Object)
  self:T({Class=Object.ClassName})
  self.CallBack = Object
  self.UseCallBack = true
  return self
end

--- (Internal) Check if a known HARM was fired
-- @param #SEAD self
-- @param #string WeaponName
-- @return #boolean Returns true for a match
-- @return #string name Name of hit in table
function SEAD:_CheckHarms(WeaponName)
  self:T( { WeaponName } )
  local hit = false
  local name = ""
    for _,_name in pairs (SEAD.Harms) do
      if string.find(WeaponName,_name,1,true) then
        hit = true
        name = _name
        break
      end
    end
  return hit, name
end

--- (Internal) Return distance in meters between two coordinates or -1 on error.
-- @param #SEAD self
-- @param Core.Point#COORDINATE _point1 Coordinate one
-- @param Core.Point#COORDINATE _point2 Coordinate two
-- @return #number Distance in meters
function SEAD:_GetDistance(_point1, _point2)
  self:T("_GetDistance")
  if _point1 and _point2 then
    local distance1 = _point1:Get2DDistance(_point2)
    local distance2 = _point1:DistanceFromPointVec2(_point2)
    --self:T({dist1=distance1, dist2=distance2})
    if distance1 and type(distance1) == "number" then
      return distance1
    elseif distance2 and type(distance2) == "number" then
      return distance2
    else
      self:E("*****Cannot calculate distance!")
      self:E({_point1,_point2})
      return -1
    end
  else
    self:E("******Cannot calculate distance!")
    self:E({_point1,_point2})
    return -1
  end
end

--- [INTERNAL] Predict the impact range of an ARM/glide weapon fired without target data. Shared with SHORAD.
-- AGM-88 (default) and AGM-45: ballistic estimate, corrected by height and **capped at the maximum range** of the weapon
-- (before, the AGM-45 with 12km max range was predicted at ~37km from 5000m). AGM-154: glide, range = height x GlideRatio, capped.
-- @param #string WeaponName DCS weapon type name.
-- @param #number Height Release height in meters.
-- @param #number GlideRatio (Optional) Glide ratio for AGM-154, defaults to SEAD.GlideRatio.
-- @return #number Ropt Predicted range in meters.
-- @return #number Velocity Weapon velocity in m/s.
-- @return #number ZoneRadius Radius of a search zone around the predicted point, 20km or half the max range for short range weapons (not used by SEAD/SHORAD any more).
-- @return #number MaxRange Max range of the weapon in meters.
function SEAD.PredictHitRange(WeaponName,Height,GlideRatio)
  local name = WeaponName or ""
  local wpndata = SEAD.HarmData["AGM_88"]
  local isglide = false
  if string.find(name,"AGM_154",1,true) then
    wpndata = SEAD.HarmData["AGM_154"]
    isglide = true
  elseif string.find(name,"AGM_45",1,true) then -- was "45", i.e. any name containing 45
    wpndata = SEAD.HarmData["AGM_45"]
  end
  local mheight = Height or 0
  local maxrange = wpndata[1] * 1000
  local mveloc = math.floor(wpndata[2] * 340.29)
  local Ropt
  if isglide then
    -- Glide weapon (JSOW): no ballistic flight path, range roughly proportional to release height.
    Ropt = mheight * (GlideRatio or SEAD.GlideRatio)
  else
    local c1 = (2*mheight*9.81)/(mveloc^2)
    local c2 = (mveloc^2) / 9.81
    Ropt = c2 * math.sqrt(c1+1)
    if mheight <= 5000 then
      Ropt = Ropt * 0.72
    elseif mheight <= 7500 then
      Ropt = Ropt * 0.82
    elseif mheight <= 10000 then
      Ropt = Ropt * 0.87
    elseif mheight <= 12500 then
      Ropt = Ropt * 0.98
    end
  end
  Ropt = math.min(Ropt, maxrange)
  local zoneradius = math.min(20000, maxrange * 0.5)
  return Ropt, mveloc, zoneradius, maxrange
end

--- [INTERNAL] Check if a group has at least one unit with an operating (emitting) radar. Only those can be the target of an ARM.
-- @param Wrapper.Group#GROUP Group The group.
-- @return #boolean Emitting
function SEAD.IsEmitting(Group)
  if not (Group and Group:IsAlive()) then return false end
  for _,_unit in pairs(Group:GetUnits() or {}) do
    local unit = _unit -- Wrapper.Unit#UNIT
    if unit and unit:IsAlive() and unit:GetRadar() == true then
      return true
    end
  end
  return false
end

--- [INTERNAL] Candidates for the target of a weapon fired without target data (e.g. HARM in range known/pre-briefed mode). Shared with SHORAD.
-- Such a weapon is fired on a **bearing** with a rough range estimate, its seeker homes on an emitter close to that bearing. Hence:
--
--   * Only groups with an emitting radar are candidates (@{#SEAD.IsEmitting}) - dark sites cannot be the target.
--   * Corridor along the weapon's ground track, from the origin (current weapon position, see @{#SEAD.HitZoneTrack}) up to the remaining
--     range of the weapon. Half-width: `max(MinHalfWidth, along x tan(HalfAngle))`,
--     i.e. roughly the seeker field of view. The range is not used for the selection, it is the uncertain part.
--   * The candidate closest to the track line is the primary target and reacts for sure (Probability 1). The others react with a
--     probability that falls linearly with their cross-track distance, from 1 on the line to 0 at the corridor edge.
--
-- @param Core.Point#COORDINATE pos0 Origin of the corridor, i.e. the current weapon position.
-- @param #number Heading Weapon heading in degrees (ground track).
-- @param #number MaxRange Remaining range of the weapon in meters.
-- @param #table Groups List of Wrapper.Group#GROUP objects to check.
-- @param #number HalfAngle (Optional) Seeker half-angle in degrees, defaults to SEAD.SeekerHalfAngle.
-- @param #number MinHalfWidth (Optional) Minimum corridor half-width in meters, defaults to SEAD.CorridorMinWidth.
-- @return #table List of { group=GROUP, cross=meters, along=meters, prob=0..1 }, sorted by cross-track distance (primary target first).
function SEAD.HitZoneCandidates(pos0, Heading, MaxRange, Groups, HalfAngle, MinHalfWidth)
  local candidates = {}
  local p0 = pos0 and pos0:GetVec3()
  if not p0 then return candidates end
  local hdg = math.rad(Heading or 0)
  local dx, dz = math.cos(hdg), math.sin(hdg) -- DCS: x north, z east, same convention as COORDINATE:Translate()
  local tanA = math.tan(math.rad(HalfAngle or SEAD.SeekerHalfAngle))
  local minw = MinHalfWidth or SEAD.CorridorMinWidth
  for _,_grp in pairs(Groups or {}) do
    local grp = _grp -- Wrapper.Group#GROUP
    local unit = grp and grp:IsAlive() and grp:GetFirstUnitAlive()
    local vec3 = unit and unit:GetVec3()
    if vec3 then
      local rx, rz = vec3.x - p0.x, vec3.z - p0.z
      local along = rx*dx + rz*dz
      if along > 0 and along <= MaxRange then
        local cross = math.abs(rx*dz - rz*dx)
        local halfwidth = math.max(minw, along * tanA)
        if cross <= halfwidth and SEAD.IsEmitting(grp) then
          candidates[#candidates+1] = { group = grp, cross = cross, along = along, prob = 1 - cross/halfwidth }
        end
      end
    end
  end
  table.sort(candidates, function(a,b) return a.cross < b.cross end)
  if candidates[1] then candidates[1].prob = 1 end -- primary target
  return candidates
end

--- [INTERNAL] Debug: draw the hit zone corridor and mark the candidates. Shared with SHORAD.
-- @param Core.Point#COORDINATE pos0 Launch position.
-- @param #number Heading Weapon heading in degrees.
-- @param #number MaxRange Max range of the weapon in meters.
-- @param #number HalfAngle Seeker half-angle in degrees.
-- @param #number MinHalfWidth Minimum corridor half-width in meters.
-- @param #table Candidates Result of @{#SEAD.HitZoneCandidates}().
-- @param #string Text Label for the corridor.
function SEAD.DrawHitZone(pos0, Heading, MaxRange, HalfAngle, MinHalfWidth, Candidates, Text)
  local tanA = math.tan(math.rad(HalfAngle))
  local kink = math.min(MaxRange, MinHalfWidth / math.max(tanA, 0.001)) -- corridor starts to widen here
  local function Edge(side)
    local p1 = pos0:Translate(MinHalfWidth, Heading + 90*side)
    local p2 = pos0:Translate(kink, Heading):Translate(MinHalfWidth, Heading + 90*side)
    local p3 = pos0:Translate(MaxRange, Heading):Translate(math.max(MinHalfWidth, MaxRange*tanA), Heading + 90*side)
    p1:LineToAll(p2, coalition.side.BLUE, {0,0,1}, 0.6, 2, true)
    p2:LineToAll(p3, coalition.side.BLUE, {0,0,1}, 0.6, 2, true)
  end
  pos0:LineToAll(pos0:Translate(MaxRange, Heading), coalition.side.BLUE, {0,0,1}, 0.8, 1, true, Text)
  Edge(1)
  Edge(-1)
  for i,_cand in ipairs(Candidates or {}) do
    local coord = _cand.group:GetCoordinate()
    if coord then
      coord:MarkToAll(string.format("%s %s | cross %dm | along %dkm | p=%.2f", i==1 and "PRIMARY" or "candidate",
        _cand.group:GetName(), _cand.cross, _cand.along/1000, _cand.prob), true)
    end
  end
end

--- [INTERNAL] Delay in seconds before the hit zone of a weapon without target data is calculated. The weapon needs some time to
-- settle on its course; the AGM-45 (12km, ~18s flight time) was already gone after the former fixed 20 seconds.
-- This is the first check; the corridor is evaluated once the weapon flies straight, i.e. at the earliest 1 second later (@{#SEAD.HitZoneTrack}).
-- @param #string WeaponName DCS weapon type name.
-- @return #number Delay in seconds.
function SEAD.HitZoneDelay(WeaponName)
  if string.find(WeaponName or "","AGM_45",1,true) then return 3 end
  return 20
end

--- [INTERNAL] Current ground track of a weapon for the hit zone corridor. Shared with SHORAD.
-- Off-boresight shots: the weapon turns hard after launch. Hence the corridor starts at the weapon's **current** position (not the
-- launch point - after the turn, a line from there is offset by up to the turn radius, a few km) and uses the heading of the
-- **velocity** vector (flight path, not the nose, which has angle of attack/sideslip in the turn). The heading is compared with the
-- one of the previous call: if the weapon is still turning, the caller waits and checks again.
-- @param DCS#Weapon Weapon The DCS weapon.
-- @param Core.Point#COORDINATE pos0 Launch position.
-- @param #number MaxRange Max range of the weapon in meters.
-- @param #number LastHeading (Optional) Heading in degrees of the previous call, 1 second ago.
-- @return Core.Point#COORDINATE Origin Current weapon position (ground), nil if the weapon is gone.
-- @return #number Heading Ground track in degrees.
-- @return #number Remaining Remaining range in meters (max range minus distance flown, at least 1km).
-- @return #boolean Settled True if the weapon is not turning any more (less than 2 degrees per second).
function SEAD.HitZoneTrack(Weapon, pos0, MaxRange, LastHeading)
  if not (Weapon and Weapon:isExist()) then return nil end
  local p = Weapon:getPoint()
  local v = Weapon:getVelocity()
  local hx, hz
  if v and (v.x^2 + v.z^2) > 100 then
    hx, hz = v.x, v.z
  else
    local pos = Weapon:getPosition() -- (almost) vertical flight path, use the nose
    hx, hz = pos.x.x, pos.x.z
  end
  local heading = math.deg(math.atan2(hz, hx))
  if heading < 0 then heading = heading + 360 end
  local origin = COORDINATE:NewFromVec3(p)
  local flown = pos0 and pos0:Get2DDistance(origin) or 0
  local remaining = math.max(MaxRange - flown, 1000)
  local settled = false
  if LastHeading then
    local dh = math.abs(((heading - LastHeading + 540) % 360) - 180)
    settled = dh < 2
  end
  return origin, heading, remaining, settled
end

--- (Internal) Calculate hit zone of an AGM-88, AGM-45 or AGM-154 fired without target data
-- @param #SEAD self
-- @param #table SEADWeapon DCS.Weapon object
-- @param Core.Point#COORDINATE pos0 Position of the plane when it fired
-- @param #number height Height when the missile was fired
-- @param Wrapper.Group#GROUP SEADGroup Attacker group
-- @param #string SEADWeaponName Weapon Name
-- @param #number Tshot (Optional) Mission time of the shot.
-- @param #number LastHeading (Internal) Ground track of the previous check, 1 second ago.
-- @param #number Tries (Internal) Number of checks so far.
-- @param #boolean DrawOnly (Internal) Debug: only draw the corridor, no reaction (the weapon has target data and is handled by the normal path).
-- @return #SEAD self
function SEAD:onafterCalculateHitZone(From,Event,To,SEADWeapon,pos0,height,SEADGroup,SEADWeaponName,Tshot,LastHeading,Tries,DrawOnly)
  self:T("**** Calculating hit zone for " .. (SEADWeaponName or "None"))
  if SEADWeapon and SEADWeapon:isExist() and pos0 then

    local mheight = height or 0
    -- predicted range (capped at max range), velocity, max range
    local Ropt, mveloc, _, maxrange = SEAD.PredictHitRange(SEADWeaponName, mheight, self.GlideRatio)

    -- current ground track; wait until the weapon flies straight (off-boresight shots turn hard after launch), max 10s
    local origin, wph, remaining, settled = SEAD.HitZoneTrack(SEADWeapon, pos0, maxrange, LastHeading)
    if not origin then return self end
    Tries = Tries or 0
    if (not settled) and Tries < 10 then
      self:__CalculateHitZone(1,SEADWeapon,pos0,height,SEADGroup,SEADWeaponName,Tshot,wph,Tries+1,DrawOnly)
      return self
    end

    local WeaponWrapper = WEAPON:New(SEADWeapon)

    -- Candidates: emitting SEAD groups in the seeker corridor ahead of the weapon along its flight path, same selection as SHORAD.
    -- The primary target (closest to the track line) reacts for sure, the others with a probability falling with their
    -- distance from the line - each still with its skill roll in ManageEvasion.
    -- Before: first one random group per 20km zone (others did not react), then all groups in three 20km circles (incl. dark
    -- sites), i.e. one shot could suppress a whole SAM belt.
    local seadset = SET_GROUP:New():FilterPrefixes(self.SEADGroupPrefixes):FilterOnce()
    local candidates = SEAD.HitZoneCandidates(origin, wph, remaining, seadset:GetAliveSet(), self.SeekerHalfAngle, self.CorridorMinWidth)
    if self.debug then
      SEAD.DrawHitZone(origin, wph, remaining, self.SeekerHalfAngle, self.CorridorMinWidth, candidates,
        string.format("%s | height=%dm | heading=%d | velocity=%dm/s | Ropt=%dm | checks %d", tostring(SEADWeaponName), mheight, wph, mveloc, Ropt, Tries+1))
    end
    -- Weapon with target data in debug mode: already evaluated at the shot, do not count it twice (#2728).
    if DrawOnly then return self end

    -- time offset = seconds since the shot (TTI is estimated from the launch position);
    -- was fixed 20, too much for the AGM-45 (calculated after 3s), i.e. its TTI was 17s short
    local timeoffset = Tshot and (timer.getTime() - Tshot) or SEAD.HitZoneDelay(SEADWeaponName)
    for _,_cand in ipairs(candidates) do
      local tgtgrp = _cand.group -- Wrapper.Group#GROUP
      if math.random() <= _cand.prob then
        local unit = tgtgrp:GetFirstUnitAlive() -- unit #1 can be dead
        local _targetskill = unit and unit:GetSkill() or "Random"
        self:T(string.format("*** Found Target = %s | cross %dm | p=%.2f", tgtgrp:GetName(), _cand.cross, _cand.prob))
        self:ManageEvasion(_targetskill,tgtgrp,pos0,SEADWeaponName,SEADGroup,timeoffset,WeaponWrapper)
      end
    end
  end
  return self
end

--- [User] Set the seeker corridor for weapons fired without target data (AGM-88, AGM-45, AGM-154 in range known/pre-briefed mode).
-- Emitting SEAD groups in this corridor along the weapon's bearing are candidates: the one closest to the bearing line reacts,
-- the others with a probability falling with their distance from the line.
-- @param #SEAD self
-- @param #number HalfAngle (Optional) Seeker half-angle in degrees, defaults to 10.
-- @param #number MinHalfWidth (Optional) Minimum half-width of the corridor in meters, defaults to 2000.
-- @return #SEAD self
function SEAD:SetHitZoneCorridor(HalfAngle, MinHalfWidth)
  self.SeekerHalfAngle = HalfAngle or 10
  self.CorridorMinWidth = MinHalfWidth or 2000
  return self
end

--- (Internal) Switch a suppressed group off and relocate it if allowed.
-- @param #SEAD self
-- @param #table Rec Suppression record.
function SEAD:_SuppressionStart(Rec)
  if Rec.started or Rec.stopped then return end
  Rec.started = true
  local grp = Rec.group -- Wrapper.Group#GROUP
  if grp and grp:IsAlive() then
    if self.UseEmissionsOnOff then
      grp:EnableEmission(false)
    end
    grp:OptionAlarmStateGreen() -- needed else we cannot move around
    local relocate = self.RelocateOnSuppression
    if relocate and self.UseCallBack and self.CallBack.OnBeforeRelocate then
      relocate = self.CallBack:OnBeforeRelocate(grp, Rec.name, Rec.attacker) ~= false
    end
    self:T(string.format("*** SEAD - %s Radar Off%s", Rec.name, relocate and " & Relocating" or ""))
    if relocate then
      grp:RelocateGroundRandomInRadius(72,300,false,false,"Diamond",true) -- km/h now (was 20, interpreted as m/s off road)
    end
  end
  if self.UseCallBack then
    self.CallBack:SeadSuppressionStart(grp, Rec.name, Rec.attacker)
  end
end

--- (Internal) End a suppression. The radar is only switched back on if it was switched off by us.
-- @param #SEAD self
-- @param #table Rec Suppression record.
function SEAD:_SuppressionStop(Rec)
  if Rec.stopped then return end
  Rec.stopped = true
  local grp = Rec.group -- Wrapper.Group#GROUP
  local name = Rec.name
  if Rec.started and grp and grp:IsAlive() then
    self:T(string.format("*** SEAD - %s Radar On", name))
    local ammo = grp:GetProperty("MANTIS_AMMO") -- #table
    if not (ammo and ammo.trLost) then
      if self.UseEmissionsOnOff then
        grp:EnableEmission(true)
      end
      grp:OptionAlarmStateRed()
    end
    grp:OptionEngageRange(self.EngagementRange)
  elseif not Rec.started then
    self:T(string.format("*** SEAD - %s Weapon(s) down before the crew reacted", name))
  end
  for _weapon,_ in pairs(Rec.weapons) do
    local track = self.WeaponTracks[_weapon]
    if track then track.groups[name] = nil end
  end
  self.SuppressionState[name] = nil
  self.SuppressedGroups[name] = false
  if self.UseCallBack then
    self.CallBack:SeadSuppressionEnd(grp, name)
  end
end

--- (Internal) Fallback timer: switch-off for untracked weapons and a safety switch-on
-- in case no impact is reported. Reschedules itself until the record is finished.
-- @param #SEAD self
-- @param #table Rec Suppression record.
function SEAD:_Watchdog(Rec)
  if self.SuppressionState[Rec.name] ~= Rec then return end
  local now = timer.getTime()
  if Rec.startAt and not Rec.started and now >= Rec.startAt then
    self:_SuppressionStart(Rec)
  end
  if now >= Rec.endAt then
    self:T(string.format("*** SEAD - %s Watchdog ends suppression", Rec.name))
    self:_SuppressionStop(Rec)
    return
  end
  local nextcheck = Rec.endAt
  if Rec.startAt and not Rec.started then nextcheck = math.min(nextcheck, Rec.startAt) end
  timer.scheduleFunction(function() self:_Watchdog(Rec) end, nil, math.max(nextcheck, now + 1))
end

--- (Internal) Attach a weapon to a suppression and start tracking it (once per weapon).
-- @param #SEAD self
-- @param #table Rec Suppression record.
-- @param Wrapper.Weapon#WEAPON Weapon The weapon.
-- @param #table Info Per-weapon timing data.
function SEAD:_AddWeapon(Rec, Weapon, Info)
  Rec.weapons[Weapon] = Info
  local track = self.WeaponTracks[Weapon]
  if not track then
    track = { groups = {} }
    self.WeaponTracks[Weapon] = track
    Weapon:SetTimeStepTrack(self.TrackInterval)
    Weapon:SetFuncTrack(function(wpn) self:_OnWeaponTrack(wpn) end)
    Weapon:SetFuncImpact(function(wpn) self:_OnWeaponImpact(wpn) end)
    Weapon:StartTrack()
  end
  track.groups[Rec.name] = true
end

--- (Internal) Weapon tracking step. Re-estimates the time-to-go with the current weapon speed
-- (boost, burn-out and drag are covered by sampling) and switches groups off when due.
-- @param #SEAD self
-- @param Wrapper.Weapon#WEAPON Weapon The weapon.
function SEAD:_OnWeaponTrack(Weapon)
  local track = self.WeaponTracks[Weapon]
  if not track then return end
  local now = timer.getTime()
  local wpos = Weapon:GetVec3()
  local speed = Weapon:GetSpeed() or 0
  for name,_ in pairs(track.groups) do
    local rec = self.SuppressionState[name]
    local info = rec and rec.weapons[Weapon]
    if info and not rec.started then
      local tgo = math.huge
      local gpos = rec.group:GetVec3()
      if wpos and gpos then
        -- During the boost phase the weapon is still slow; do not trust speeds far below nominal.
        tgo = UTILS.VecDist3D(wpos, gpos) / math.max(speed, info.minspeed)
      end
      -- Crew reaction: after the reaction time - shots from afar only shortly before impact.
      local reacted = (now - info.t0 >= info.delay) and ((not info.far) or tgo <= self.StayActive)
      -- Last moment: weapon is close. A small margin may be too late (pilot's chance).
      if reacted or tgo <= info.margin then
        self:T(string.format("*** SEAD - %s switch-off, weapon %.0fs out (%s)", name, tgo, reacted and "reaction" or "last moment"))
        self:_SuppressionStart(rec)
      end
    end
  end
end

--- (Internal) Weapon impact (weapon no longer exists). When the last weapon for a group is down,
-- the radar comes back on after the padding time.
-- @param #SEAD self
-- @param Wrapper.Weapon#WEAPON Weapon The weapon.
function SEAD:_OnWeaponImpact(Weapon)
  local track = self.WeaponTracks[Weapon]
  self.WeaponTracks[Weapon] = nil
  if not track then return end
  for name,_ in pairs(track.groups) do
    local rec = self.SuppressionState[name]
    if rec then
      rec.weapons[Weapon] = nil
      if next(rec.weapons) == nil then
        self:T(string.format("*** SEAD - %s last weapon down, radar on in %ds", name, self.Padding))
        timer.scheduleFunction(
          function()
            -- Only if no new weapon has been added in the meantime.
            if self.SuppressionState[name] == rec and next(rec.weapons) == nil then
              self:_SuppressionStop(rec)
            end
          end, nil, timer.getTime() + self.Padding)
      end
    end
  end
end

--- (Internal) Handle Evasion
-- @param #SEAD self
-- @param #string _targetskill
-- @param Wrapper.Group#GROUP _targetgroup
-- @param Core.Point#COORDINATE SEADPlanePos
-- @param #string SEADWeaponName
-- @param Wrapper.Group#GROUP SEADGroup Attacker Group
-- @param #number timeoffset Offset for tti calc
-- @param Wrapper.Weapon#WEAPON Weapon
-- @return #SEAD self
function SEAD:onafterManageEvasion(From,Event,To,_targetskill,_targetgroup,SEADPlanePos,SEADWeaponName,SEADGroup,timeoffset,Weapon)
  local timeoffset = timeoffset  or 0
  if not (_targetgroup and _targetgroup:IsAlive()) then return self end
  if _targetskill == "Random" then -- when skill is random, choose a skill
    local Skills = { "Average", "Good", "High", "Excellent" }
    _targetskill = Skills[ math.random(1,4) ]
  end
  local skill = self.TargetSkill[_targetskill]
  if not skill then return self end

  local _evade = math.random (1,100) -- random number for chance of evading action
  if _evade <= skill.Evade then
    self:T("*** SEAD - No evasion (skill roll)")
    return self
  end
  self:T("*** SEAD - Evading")

  -- calculate distance of attacker
  local _targetpos = _targetgroup:GetCoordinate()
  local _distance = self:_GetDistance(SEADPlanePos, _targetpos)
  if _distance < 0 then return self end

  -- nominal weapon data
  local hit, data = self:_CheckHarms(SEADWeaponName)
  local wpnspeed = 666 -- ;)
  local reach = 10
  if hit then
    local wpndata = SEAD.HarmData[data]
    reach = wpndata[1] * 1.1
    wpnspeed = math.floor(wpndata[2] * 340.29)
  end

  -- At the shot event the weapon still flies at launcher speed. Only trust a measurement
  -- on delayed calls, when the weapon is up to speed.
  local tracked = (Weapon ~= nil) and (Weapon:IsExist() == true)
  if tracked and timeoffset > 0 then
    local vnow = Weapon:GetSpeed() or 0
    if vnow > 0.5 * wpnspeed then
      wpnspeed = vnow
      self:T(string.format("*** SEAD - Weapon Speed from WEAPON: %f m/s",wpnspeed))
    end
  end

  -- estimated time to impact (only used for planning and fallback when tracked)
  local _tti = math.max(math.floor(_distance / wpnspeed) - timeoffset, 0)
  local distkm = math.floor(_distance / 1000)

  self:T( string.format("*** SEAD - target skill %s, distance %dkm, reach %dkm, tti %dsec, tracked %s", _targetskill, distkm, reach, _tti, tostring(tracked)))

  if reach < distkm then return self end
  self:T("*** SEAD - Shot in Reach")

  local _targetgroupname = _targetgroup:GetName()
  if _targetgroup:GetProperty("SHORAD_ACTIVE") == true then return self end

  local now = timer.getTime()
  local delay = math.random(skill.DelayOn[1], skill.DelayOn[2]) -- crew reaction time
  local farshot = _tti > self.FarShot
  local info = { t0 = now, delay = delay, far = farshot, margin = skill.Margin or 0, minspeed = 0.5 * wpnspeed }

  -- Fallback end: tracked => impact normally ends it much earlier; untracked => legacy formula.
  local endAt = tracked and (now + 2*_tti + delay + self.Padding) or (now + 2*delay + _tti + self.Padding)

  -- Already suppressed or planned: keep the radar off until this weapon is down, too.
  local rec = self.SuppressionState[_targetgroupname]
  if rec then
    if tracked then self:_AddWeapon(rec, Weapon, info) end
    rec.endAt = math.max(rec.endAt, endAt)
    self:T(string.format("*** SEAD - %s | additional weapon, suppression extended", _targetgroupname))
    return self
  end

  -- ask callback if suppression is allowed BEFORE scheduling anything
  local allow = true
  if self.UseCallBack and self.CallBack and self.CallBack.SeadAllowSuppression then
    allow = self.CallBack:SeadAllowSuppression(_targetgroup,_targetgroupname,SEADGroup,SEADWeaponName,Weapon,_tti,delay)
  end
  if not allow then
    self:T(string.format("*** SEAD - %s | Suppression vetoed by callback", _targetgroupname))
    return self
  end

  -- Switch-off time for the watchdog.
  -- tracked: normal shots after the reaction time (same rule as the tracker), shots from afar by the tracker only.
  -- untracked: legacy estimate.
  local startAt
  if farshot then
    startAt = (not tracked) and (now + _tti - self.StayActive) or nil
  elseif tracked then
    startAt = now + delay
  else
    startAt = now + math.min(delay, math.floor(_tti / 2))
  end

  rec = {
    group = _targetgroup,
    name = _targetgroupname,
    attacker = SEADGroup,
    started = false,
    stopped = false,
    weapons = {},
    startAt = startAt,
    endAt = endAt,
  }
  self.SuppressionState[_targetgroupname] = rec
  self.SuppressedGroups[_targetgroupname] = true
  if tracked then self:_AddWeapon(rec, Weapon, info) end
  self:_Watchdog(rec)

  local SuppressionStartTime = startAt or (now + _tti - self.StayActive)
  local SuppressionEndTime = now + _tti + self.Padding
  self:T(string.format("*** SEAD - %s | Parameters TTI %ds | Reaction %ds | far %s | tracked %s",_targetgroupname,_tti,delay,tostring(farshot),tostring(tracked)))
  if self.UseCallBack then
    self.CallBack:SeadSuppressionPlanned(_targetgroup,_targetgroupname,SuppressionStartTime,SuppressionEndTime, SEADGroup)
  end

  return self
end

--- (Internal) Detects if an SAM site was shot with an anti radiation missile. In this case, take evasive actions based on the skill level set within the ME.
-- @param #SEAD self
-- @param Core.Event#EVENTDATA EventData
-- @return #SEAD self
function SEAD:HandleEventShot( EventData )
  self:T( { EventData.id } )
  
  local SEADWeapon = EventData.Weapon -- Identify the weapon fired
  local SEADWeaponName = EventData.WeaponName or "None" -- return weapon type
  
  if self:_CheckHarms(SEADWeaponName) then
    --UTILS.PrintTableToLog(EventData)
    local SEADPlane = EventData.IniUnit -- Wrapper.Unit#UNIT
    
    if not SEADPlane then return self end -- case IniUnit is empty
    
    local SEADGroup = EventData.IniGroup -- Wrapper.Group#GROUP
    local SEADPlanePos = SEADPlane:GetCoordinate() -- Core.Point#COORDINATE
    local SEADUnit = EventData.IniDCSUnit
    local SEADUnitName = EventData.IniDCSUnitName
  
    local WeaponWrapper = WEAPON:New(EventData.Weapon) -- Wrapper.Weapon#WEAPON
    
    self:T( "*** SEAD - Missile Launched = " .. SEADWeaponName)

    self:T( '*** SEAD - Weapon Match' )
    if self.WeaponTrack == true then
      -- Separate wrapper: the evasion tracker on WeaponWrapper must not be stopped after 30 secs.
      local DebugWrapper = WEAPON:New(EventData.Weapon) -- Wrapper.Weapon#WEAPON
      DebugWrapper:SetFuncTrack(function(weapon) env.info(string.format("*** Weapon Speed: %d m/s",weapon:GetSpeed() or -1)) end)
      DebugWrapper:StartTrack(0.1)
      DebugWrapper:StopTrack(30)
    end
    local _targetskill = "Random"
    local _targetgroupname = "none"
    local _target = EventData.Weapon:getTarget() -- Identify target
    if not _target or self.debug  then -- AGM-88, 45 or 154 w/o target data
      self:T("***** SEAD - No target data for " .. (SEADWeaponName or "None")) -- was self:E, i.e. an error log line for every shot without target data
      if string.find(SEADWeaponName,"AGM_88",1,true) or string.find(SEADWeaponName,"AGM_154",1,true) or string.find(SEADWeaponName,"AGM_45",1,true) then
        self:T("**** Tracking AGM-45/88/154 with no target data.")
        local pos0 = SEADPlane:GetCoordinate()
        local fheight = SEADPlane:GetHeight()
        self:__CalculateHitZone(SEAD.HitZoneDelay(SEADWeaponName),SEADWeapon,pos0,fheight,SEADGroup,SEADWeaponName,timer.getTime(),nil,nil,_target ~= nil)
      end
      -- Before, debug mode returned here for ALL shots, i.e. the normal path never ran in debug mode (fixed in SHORAD 0.3.7 already).
      if not _target then
        return self
      end
    end
    local targetcat = Object.getCategory(_target) -- Identify category
    local _targetUnit = nil -- Wrapper.Unit#UNIT
    local _targetgroup = nil -- Wrapper.Group#GROUP
    self:T(string.format("*** Targetcat = %d",targetcat))
    if targetcat == Object.Category.UNIT then -- UNIT
      self:T("*** Target Category UNIT")
      _targetUnit = UNIT:Find(_target) -- Wrapper.Unit#UNIT
      if _targetUnit and _targetUnit:IsAlive() then
        _targetgroup = _targetUnit:GetGroup()
        _targetgroupname = _targetgroup:GetName() -- group name
        _targetskill = _targetUnit:GetSkill() or "Random"
      end
    elseif targetcat == Object.Category.STATIC then
      self:T("*** Target Category STATIC")
      local targetpoint = _target:getPoint() or {x=0,y=0,z=0}
      local tgtcoord = COORDINATE:NewFromVec3(targetpoint)
      -- Only SEAD groups close to the static count (e.g. static radar or command post of a SAM site).
      local tgtzone = ZONE_RADIUS:New("SEAD Static Target",tgtcoord:GetVec2(),self.StaticTargetRadius,true)
      local seadset = SET_GROUP:New():FilterPrefixes(self.SEADGroupPrefixes):FilterZones({tgtzone}):FilterOnce()
      local tgtgrp = seadset:FindNearestGroupFromPointVec2(tgtcoord)
      if tgtgrp and tgtgrp:IsAlive() then
        _targetgroup = tgtgrp
        _targetgroupname = tgtgrp:GetName() -- group name
        local unit = tgtgrp:GetFirstUnitAlive() -- unit #1 can be dead (crash, missed in 0.5.1)
        _targetskill = unit and unit:GetSkill() or "Random"
        self:T("*** Found Target = ".. _targetgroupname)
      end
    end
    -- see if we are shot at
    local SEADGroupFound = false
    for SEADGroupPrefixID, SEADGroupPrefix in pairs( self.SEADGroupPrefixes ) do
      self:T("Target = ".. _targetgroupname .. " | Prefix = " .. SEADGroupPrefix )
      if string.find( _targetgroupname, SEADGroupPrefix,1,true ) then
        SEADGroupFound = true
        self:T( '*** SEAD - Group Match Found' )
        break
      end
    end
    if SEADGroupFound == true then -- yes we are being attacked
      if string.find(SEADWeaponName,"ADM_141",1,true) then
        self:__ManageEvasion(2,_targetskill,_targetgroup,SEADPlanePos,SEADWeaponName,SEADGroup,2,WeaponWrapper)
      else
        self:ManageEvasion(_targetskill,_targetgroup,SEADPlanePos,SEADWeaponName,SEADGroup,0,WeaponWrapper)
      end
    end
  end
  return self
end
