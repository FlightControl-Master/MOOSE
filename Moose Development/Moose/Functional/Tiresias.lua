--- **Functional** - TIRESIAS - manages AI behaviour.
--
-- ===
--
-- The @{#TIRESIAS} class is working in the back to keep your large-scale ground units in check.
--
-- ## Features:
--
--   * Designed to keep CPU and Network usage lower on missions with a lot of ground units.
--   * Does not affect ships to keep the Navy guys happy.
--   * Does not affect OpsGroup type groups.
--   * Distinguishes between SAM groups, AAA groups and other ground groups.
--   * Exceptions can be defined to keep certain actions going.
--   * Works coalition-independent in the back
--   * Easy setup.
--
-- ===
--
-- ### Author : **applevangelist**
--
-- @module Functional.Tiresias
-- @image Functional.Tiresias.jpg
--
-- Last Update: December 2026

--- **TIRESIAS** class, extends Core.Fsm#FSM
-- @type TIRESIAS
-- @field #string ClassName
-- @field #boolean debug
-- @field #string version
-- @field #number Interval Status interval in seconds.
-- @field Core.Set#SET_GROUP GroundSet
-- @field #number Coalition
-- @field Core.Set#SET_GROUP VehicleSet Ground groups that are neither AAA nor SAM.
-- @field Core.Set#SET_GROUP AAASet
-- @field Core.Set#SET_GROUP SAMSet
-- @field Core.Set#SET_GROUP ExceptionSet Groups TIRESIAS does not touch.
-- @field Core.Set#SET_GROUP FlightSet All planes and helicopters (AI and players) around which ground groups are switched on.
-- @field #number AAARange
-- @field #number HeloSwitchRange
-- @field #number PlaneSwitchRange
-- @field #boolean SwitchAAA
-- @field #string lid
-- @field #number _cycle Status cycle counter, used to keep groups near flights switched on.
-- @field #table _cached_zones Cache of {zone, group} entries per flight group and radius.
-- @extends Core.Fsm#FSM

--- Per-group data, stored as `GROUP.Tiresias`. Every group gets its **own** table.
-- @type TIRESIAS.Data
-- @field #string type "Vehicle", "AAA", "SAM" or "Exception".
-- @field #number range Engagement range (AAA).
-- @field #boolean invisible Group is set invisible.
-- @field #boolean AIOff AI of the group is switched off.
-- @field #boolean exception Group is an exception and not managed.
-- @field #number cycle Status cycle in which the group was last switched on near a flight.

---
-- *Tiresias, Greek demi-god and shapeshifter, blinded by the Gods, works as oracle for you.* (Wiki)
--
-- ===
--
-- ## TIRESIAS Concept
--
--   * Designed to keep CPU and Network usage lower on missions with a lot of ground units.
--   * Does not affect ships to keep the Navy guys happy.
--   * Does not affect OpsGroup type groups.
--   * Distinguishes between SAM groups, AAA groups and other ground groups.
--   * Exceptions can be defined in SET_GROUP objects to keep certain actions going.
--   * Works coalition-independent in the back
--   * Easy setup.
--
-- ## How it works
--
--   * All ground groups (except ships, OpsGroups and exceptions) are set **invisible** for AI. Vehicles get their **AI switched off**,
--     AAA too (if `SwitchAAA`), and AAA gets a reduced engagement range. SAM groups stay active, only invisible.
--   * Every `Interval` seconds (default 20) and when a player enters an aircraft: ground groups of the **other** coalition within
--     `HeloSwitchRange` (10 NM) of a helicopter or `PlaneSwitchRange` (25 NM) of an airplane are made visible and their AI is switched on.
--   * Groups that are no longer near any flight are switched off again in the next cycle. Groups that stay near a flight stay on
--     (they are not toggled every cycle, so they keep their tasks).
--   * Groups spawned later are set up 2 seconds after they were spawned, so there is time to create an OpsGroup for them.
--   * Groups spawned near a flight start switched off and come on with the next status cycle (up to `Interval` seconds).
--   * Mixed groups with SAM and AAA units (e.g. SA-6 with Shilka escort) are handled as SAM (invisible only, AI stays on).
--   * Stopping TIRESIAS restores all managed groups (visible, AI on, full AAA engagement range).
--
-- ## Setup
--
-- Setup is a one-liner:
--
--            local blinder = TIRESIAS:New()
--
-- Optionally you can set up exceptions, e.g. for convoys driving around:
--
--           local exceptionset = SET_GROUP:New():FilterCoalitions("red"):FilterPrefixes("Convoy"):FilterStart()
--           local blinder = TIRESIAS:New()
--           blinder:AddExceptionSet(exceptionset)
--
-- Options:
--
--           -- Setup different radius for activation around helo and airplane groups (applies to AI and humans)
--           blinder:SetActivationRanges(10,25) -- defaults are 10, and 25
--
--           -- Setup engagement ranges for AAA (non-advanced SAM units like Flaks etc) and if you want them to be AIOff
--           blinder:SetAAARanges(60,true) -- defaults are 60, and true
--
-- @field #TIRESIAS
TIRESIAS = {
  ClassName         = "TIRESIAS",
  debug             = false,
  version           = "0.0.12",
  Interval          = 20,
  GroundSet         = nil,
  VehicleSet        = nil,
  AAASet            = nil,
  SAMSet            = nil,
  ExceptionSet      = nil,
  AAARange          = 60, -- 60%
  HeloSwitchRange   = 10, -- NM
  PlaneSwitchRange  = 25, -- NM
  SwitchAAA         = true,
  _cycle            = 0,
  _cached_zones     = {}, -- Cache for zone objects
}

--- [USER] Create a new Tiresias object and start it up.
-- @param #TIRESIAS self
-- @return #TIRESIAS self
function TIRESIAS:New()

  -- Inherit everything from FSM class.
  local self = BASE:Inherit(self, FSM:New()) -- #TIRESIAS

  --- FSM Functions ---

  -- Start State.
  self:SetStartState("Stopped")

  -- Add FSM transitions.
  --                 From State  -->   Event            -->     To State
  self:AddTransition("Stopped",       "Start",                   "Running")     -- Start FSM.
  self:AddTransition("*",             "Status",                  "*")           -- TIRESIAS status update.
  self:AddTransition("*",             "Stop",                    "Stopped")     -- Stop FSM.

  self.ExceptionSet = SET_GROUP:New()
  self._cached_zones = {}
  self._cycle = 0

  self.lid = "TIRESIAS " .. self.version .. " | "

  self:I(self.lid .. "Managing ground groups!")

  --- Triggers the FSM event "Stop". Stops TIRESIAS and all its event handlers. Managed groups are restored (visible, AI on).
  -- @function [parent=#TIRESIAS] Stop
  -- @param #TIRESIAS self

  --- Triggers the FSM event "Stop" after a delay. Stops TIRESIAS and all its event handlers. Managed groups are restored (visible, AI on).
  -- @function [parent=#TIRESIAS] __Stop
  -- @param #TIRESIAS self
  -- @param #number delay Delay in seconds.

  --- Triggers the FSM event "Start". Starts TIRESIAS and all its event handlers. Note - `:New()` already starts the instance.
  -- @function [parent=#TIRESIAS] Start
  -- @param #TIRESIAS self

  --- Triggers the FSM event "Start" after a delay. Starts TIRESIAS and all its event handlers. Note - `:New()` already starts the instance.
  -- @function [parent=#TIRESIAS] __Start
  -- @param #TIRESIAS self
  -- @param #number delay Delay in seconds.

  self:__Start(1)

  return self
end

---
-- Helper Functions
---

--- [INTERNAL] Create a new per-group data table. Each group needs its own table: a shared table would make
-- switching one group on/off change the state of all groups of that type.
-- @param #string Type "Vehicle", "AAA", "SAM" or "Exception".
-- @param #boolean AIOff AI switched off.
-- @param #number Range (Optional) Engagement range (AAA).
-- @return #TIRESIAS.Data Data
function TIRESIAS._NewData(Type, AIOff, Range)
  local isexception = (Type == "Exception")
  return {
    type = Type,
    invisible = not isexception,
    AIOff = AIOff and true or false,
    range = Range,
    exception = isexception,
    cycle = -1,
  }
end

--- [INTERNAL] Undo what TIRESIAS did to a managed group: visible, AI (and AAA emission) on if switched off, full AAA engagement range.
-- Only touches what TIRESIAS changed, so emission/AI states of SAMs managed by other scripts (e.g. MANTIS) are left alone.
-- Groups without TIRESIAS data or exceptions are not touched.
-- @param Wrapper.Group#GROUP Group
function TIRESIAS._RestoreGroup(Group)
  local data = Group.Tiresias -- #TIRESIAS.Data
  if not data or data.exception == true then return end
  Group:SetCommandInvisible(false)
  data.invisible = false
  if data.AIOff then
    Group:SetAIOn()
    if data.type == "AAA" then Group:EnableEmission(true) end
    data.AIOff = false
  end
  if data.type == "AAA" then
    Group:OptionEngageRange(100) -- was reduced to AAARange on init
  end
end

--- [INTERNAL] Is this group an exception (not managed by TIRESIAS)?
-- @param Wrapper.Group#GROUP Group
-- @return #boolean
function TIRESIAS._IsException(Group)
  return Group and Group.Tiresias and Group.Tiresias.exception == true or false
end

--- [USER] Set activation radius for Helos and Planes in Nautical Miles.
-- @param #TIRESIAS self
-- @param #number HeloMiles (Optional) Radius around a Helicopter in which AI ground units will be activated. Defaults to 10NM.
-- @param #number PlaneMiles (Optional) Radius around an Airplane in which AI ground units will be activated. Defaults to 25NM.
-- @return #TIRESIAS self
function TIRESIAS:SetActivationRanges(HeloMiles, PlaneMiles)
  self.HeloSwitchRange = HeloMiles or 10
  self.PlaneSwitchRange = PlaneMiles or 25
  -- Clear zone cache when ranges change
  self._cached_zones = {}
  return self
end

--- [USER] Set AAA Ranges - AAA equals non-SAM systems which qualify as AAA in DCS world.
-- @param #TIRESIAS self
-- @param #number FiringRange (Optional) The engagement range that AAA units will be set to. Can be 0 to 100 (percent). Defaults to 60.
-- @param #boolean SwitchAAA (Optional) Decide if these system will have their AI switched off, too. Defaults to true.
-- @return #TIRESIAS self
-- @usage Call right after `:New()` (i.e. before the start 1 second later). Groups already initialized keep their engagement range,
-- and switching `SwitchAAA` from false to true later only takes effect after they have been switched on near a flight once.
function TIRESIAS:SetAAARanges(FiringRange, SwitchAAA)
  self.AAARange = FiringRange or 60
  self.SwitchAAA = (SwitchAAA == false) and false or true
  return self
end

--- [USER] Add a SET_GROUP of GROUP objects as exceptions. Can be done multiple times, before or after start. Groups already managed by
-- TIRESIAS are restored (visible, AI on). Does **not** work for GROUP objects spawned into the SET later, i.e. the groups need to exist in the game already.
-- @param #TIRESIAS self
-- @param Core.Set#SET_GROUP Set to add to the exception list.
-- @return #TIRESIAS self
function TIRESIAS:AddExceptionSet(Set)
  self:T(self.lid .. "AddExceptionSet")

  if not self.ExceptionSet then
    self.ExceptionSet = SET_GROUP:New()
  end

  local exceptions = self.ExceptionSet

  Set:ForEachGroupAlive(
    function(grp)
      -- Also convert groups already managed (before: groups with any Tiresias data were skipped and stayed switched off)
      if grp:IsGround() and not TIRESIAS._IsException(grp) then
        TIRESIAS._RestoreGroup(grp) -- restore a managed group (no-op if not managed yet)
        grp.Tiresias = TIRESIAS._NewData("Exception", false)
        exceptions:AddGroup(grp, true)
        BASE:T("TIRESIAS: Added exception group: " .. grp:GetName())
      end
    end
  )
  return self
end

--- [INTERNAL] Filter Function - keep air, ships and ground groups that are not AAA.
-- @param Wrapper.Group#GROUP Group
-- @return #boolean isin
function TIRESIAS._FilterNotAAA(Group)
  local grp = Group -- Wrapper.Group#GROUP
  if grp:IsAir() or grp:IsShip() then -- air or ship - no AAA
    return true -- keep in SET
  end
  return not grp:IsAAA() -- remove AAA, keep others
end

--- [INTERNAL] Filter Function - keep air, ships and ground groups that are not SAM.
-- @param Wrapper.Group#GROUP Group
-- @return #boolean isin
function TIRESIAS._FilterNotSAM(Group)
  local grp = Group -- Wrapper.Group#GROUP
  -- was grp:IsGround() here, i.e. every ground group was kept and SAM groups ended up in the VehicleSet (AI switched off!)
  if grp:IsAir() or grp:IsShip() then
    return true -- keep in SET
  end
  return not grp:IsSAM() -- remove SAM, keep others
end

--- [INTERNAL] Filter Function - only ground AAA groups. Mixed groups (SAM with AAA escort, e.g. SA-6 with Shilka) count as SAM.
-- @param Wrapper.Group#GROUP Group
-- @return #boolean isin
function TIRESIAS._FilterAAA(Group)
  local grp = Group -- Wrapper.Group#GROUP
  if (not grp:IsGround()) or grp:IsShip() then
    return false -- not AAA
  end
  -- Before, mixed groups were in the AAA and the SAM set; if typed "AAA", the whole SAM site got its AI switched off.
  return grp:IsAAA() and not grp:IsSAM() -- only pure AAA
end

--- [INTERNAL] Filter Function - only ground SAM groups.
-- @param Wrapper.Group#GROUP Group
-- @return #boolean isin
function TIRESIAS._FilterSAM(Group)
  local grp = Group -- Wrapper.Group#GROUP
  if (not grp:IsGround()) or grp:IsShip() then
    return false -- not SAM
  end
  return grp:IsSAM() -- only SAM
end

--- [INTERNAL] Switch a managed group off: invisible, AI off (vehicles, AAA if SwitchAAA), emission off (AAA).
-- @param #TIRESIAS self
-- @param Wrapper.Group#GROUP grp
-- @return #TIRESIAS self
function TIRESIAS:_SwitchOffGroup(grp)
  local data = grp.Tiresias -- #TIRESIAS.Data
  if not data.invisible then
    grp:SetCommandInvisible(true)
    data.invisible = true
  end
  if data.type == "Vehicle" and not data.AIOff then
    grp:SetAIOff()
    data.AIOff = true
  elseif data.type == "AAA" and self.SwitchAAA and not data.AIOff then
    grp:SetAIOff()
    grp:EnableEmission(false)
    data.AIOff = true
  end
  return self
end

--- [INTERNAL] Add the group to the exceptions, if there is an OpsGroup for it.
-- @param #TIRESIAS self
-- @param Wrapper.Group#GROUP Group
-- @return #boolean If `true`, the group is an OpsGroup.
function TIRESIAS:_CheckOpsGroup(Group)
  -- Fix: new. Only looks up OpsGroups which already exist.
  if _DATABASE:FindOpsGroup(Group) == nil then
    return false
  end
  if not TIRESIAS._IsException(Group) then
    self.ExceptionSet:AddGroup(Group, true)
  end
  return true
end

--- [INTERNAL] Add all ground OpsGroups to the exceptions.
-- @param #TIRESIAS self
-- @return #TIRESIAS self
function TIRESIAS:_CheckOpsGroups()
  -- Fix: new. Replaces the SET_OPSGROUP, which created an OpsGroup for every single group of the mission. So all groups were exceptions and TIRESIAS did nothing except slowing down the mission.
  for _, _opsgroup in pairs(_DATABASE.FLIGHTGROUPS) do
    local opsgroup = _opsgroup -- Ops.OpsGroup#OPSGROUP
    local grp = opsgroup:GetGroup()
    if grp and grp:IsAlive() and grp:IsGround() then
      self:_CheckOpsGroup(grp)
    end
  end
  return self
end

--- [INTERNAL] Initialize a group that was spawned after the start.
-- @param #TIRESIAS self
-- @param Wrapper.Group#GROUP Group
-- @param #string Type "Vehicle", "AAA" or "SAM".
-- @return #TIRESIAS self
function TIRESIAS:_InitNewGroup(Group, Type)
  -- Fix: new. Code was in the OnAfterAdded functions of the sets, but is delayed now. OpsGroups are created after their group was spawned, so they were not known yet.
  if self:GetState() == "Stopped" or not Group:IsAlive() or TIRESIAS._IsException(Group) or self:_CheckOpsGroup(Group) then
    return self
  end

  self:T(self.lid .. Type .. " Object Added: " .. Group:GetName())

  Group:SetCommandInvisible(true)

  if Type == "Vehicle" then
    Group:SetAIOff()
    Group.Tiresias = TIRESIAS._NewData("Vehicle", true)
  elseif Type == "AAA" then
    Group:OptionEngageRange(self.AAARange)
    if self.SwitchAAA then
      Group:SetAIOff()
      Group:EnableEmission(false)
    end
    Group.Tiresias = TIRESIAS._NewData("AAA", self.SwitchAAA, self.AAARange)
  else
    Group.Tiresias = TIRESIAS._NewData("SAM", false)
  end

  return self
end

--- [INTERNAL] Init Groups: initialize new ground groups (switched off) and switch off managed groups that are no longer near any flight,
-- i.e. were not switched on in the current status cycle.
-- @param #TIRESIAS self
-- @return #TIRESIAS self
function TIRESIAS:_InitGroups()
  self:T(self.lid .. "_InitGroups")

  local EngageRange = self.AAARange
  local SwitchAAA = self.SwitchAAA
  local cycle = self._cycle

  --- AAA
  self.AAASet:ForEachGroupAlive(
    function(grp)
      local data = grp.Tiresias
      if not data then
        grp:OptionEngageRange(EngageRange)
        grp:SetCommandInvisible(true)
        if SwitchAAA then
          grp:SetAIOff()
          grp:EnableEmission(false)
        end
        grp.Tiresias = TIRESIAS._NewData("AAA", SwitchAAA, EngageRange)
      elseif data.exception ~= true and data.cycle ~= cycle then
        self:_SwitchOffGroup(grp)
      end
    end
  )

  --- Vehicles
  self.VehicleSet:ForEachGroupAlive(
    function(grp)
      local data = grp.Tiresias
      if not data then
        grp:SetAIOff()
        grp:SetCommandInvisible(true)
        grp.Tiresias = TIRESIAS._NewData("Vehicle", true)
      elseif data.exception ~= true and data.cycle ~= cycle then
        self:_SwitchOffGroup(grp)
      end
    end
  )

  --- SAM
  self.SAMSet:ForEachGroupAlive(
    function(grp)
      local data = grp.Tiresias
      if not data then
        grp:SetCommandInvisible(true)
        grp.Tiresias = TIRESIAS._NewData("SAM", false)
      elseif data.exception ~= true and data.cycle ~= cycle then
        self:_SwitchOffGroup(grp)
      end
    end
  )

  return self
end

--- [INTERNAL] Event handler function
-- @param #TIRESIAS self
-- @param Core.Event#EVENTDATA EventData
-- @return #TIRESIAS self
function TIRESIAS:_EventHandler(EventData)
  self:T(string.format("%sEvent = %d", self.lid, EventData.id))

  local event = EventData -- Core.Event#EVENTDATA
  if event.id == EVENTS.PlayerEnterAircraft or event.id == EVENTS.PlayerEnterUnit then
    local _group = event.IniGroup
    if _group and _group:IsAlive() and self:Is("Running") then
      local radius = _group:IsHelicopter() and self.HeloSwitchRange or self.PlaneSwitchRange
      self:_SwitchOnGroups(_group, radius)
    end
  end
  return self
end

--- [INTERNAL] Switch on (visible, AI on) the managed ground groups of the other coalition around a flight group.
-- The groups are stamped with the current cycle, so `_InitGroups()` does not switch them off again in this cycle.
-- @param #TIRESIAS self
-- @param Wrapper.Group#GROUP group The flight group.
-- @param #number radius Radius in NM
-- @return #TIRESIAS self
function TIRESIAS:_SwitchOnGroups(group, radius)
  self:T(self.lid .. "_SwitchOnGroups " .. group:GetName() .. " Radius " .. radius .. " NM")

  -- Fix: a group can be alive without a position, if its first unit just died. The error stopped TIRESIAS for good, as the next status call is scheduled last.
  if not group:GetVec2() then
    return self
  end

  -- Cached zone per flight group and radius; ZONE_GROUP follows the group position by itself.
  local group_name = group:GetName()
  local cache_key = group_name .. "_" .. radius
  local entry = self._cached_zones[cache_key]

  if not entry then
    entry = { zone = ZONE_GROUP:New("Zone-" .. group_name, group, UTILS.NMToMeters(radius)), group = group }
    self._cached_zones[cache_key] = entry
  else
    entry.zone:UpdateFromGroup(group)
  end
  local zone = entry.zone -- Core.Zone#ZONE_GROUP

  -- Fix: take the zone center only once. The position of the flight group was read again for every unit found.
  zone:Scan({Object.Category.UNIT},{Unit.Category.GROUND_UNIT},true)
  local ground = zone:GetScannedSetGroup()

  local count = ground:CountAlive()

  if self.debug then
    self:I(string.format("There are %d groups around %s!", count, group_name))
  end

  if count > 0 then
    local SwitchAAA = self.SwitchAAA
    local group_coalition = group:GetCoalition()
    local cycle = self._cycle

    ground:ForEachGroupAlive(
      function(grp)
        local data = grp.Tiresias -- #TIRESIAS.Data
        if grp:GetCoalition() ~= group_coalition
           and data
           and data.type
           and data.exception ~= true then

          -- keep on for this cycle
          data.cycle = cycle

          -- Make group visible if invisible
          if data.invisible == true then
            grp:SetCommandInvisible(false)
            data.invisible = false
          end

          -- Handle AI activation based on type
          if data.type == "Vehicle" and data.AIOff == true then
            grp:SetAIOn()
            data.AIOff = false
          elseif SwitchAAA == true and data.type == "AAA" and data.AIOff == true then
            grp:SetAIOn()
            grp:EnableEmission(true)
            data.AIOff = false
          end
        else
          BASE:T("TIRESIAS - This group " .. tostring(grp:GetName()) .. " has not been initialized, is own coalition or is an exception!")
        end
      end
    )
  end
  return self
end

---
-- FSM Functions
---

--- [INTERNAL] FSM Function onafterStart - create the sets and their handlers, initialize all groups.
-- @param #TIRESIAS self
-- @param #string From
-- @param #string Event
-- @param #string To
-- @return #TIRESIAS self
function TIRESIAS:onafterStart(From, Event, To)
  self:T({From, Event, To})

  local VehicleSet = SET_GROUP:New():FilterCategoryGround():FilterFunction(TIRESIAS._FilterNotAAA):FilterFunction(TIRESIAS._FilterNotSAM):FilterStart()
  local AAASet = SET_GROUP:New():FilterCategoryGround():FilterFunction(TIRESIAS._FilterAAA):FilterStart()
  local SAMSet = SET_GROUP:New():FilterCategoryGround():FilterFunction(TIRESIAS._FilterSAM):FilterStart()
  self.FlightSet = SET_GROUP:New():FilterCategories({"plane","helicopter"}):FilterStart()

  local ExceptionSet = self.ExceptionSet

  function ExceptionSet:OnAfterAdded(From, Event, To, ObjectName, Object)
    BASE:I("TIRESIAS: EXCEPTION Object Added: " .. Object:GetName())
    if Object and Object:IsAlive() then
      TIRESIAS._RestoreGroup(Object)
      Object.Tiresias = TIRESIAS._NewData("Exception", false)
    end
  end

  -- OpsGroups are exceptions
  self:_CheckOpsGroups()

  -- New groups.
  -- Fix: Init is delayed, so that OpsGroups and exceptions are known. See _InitNewGroup().
  local function newgroups(Set, Type)
    Set.OnAfterAdded = function(_, From, Event, To, ObjectName, Object)
      if Object then
        self:ScheduleOnce(2, TIRESIAS._InitNewGroup, self, Object, Type)
      end
    end
  end

  newgroups(VehicleSet, "Vehicle")
  newgroups(AAASet, "AAA")
  newgroups(SAMSet, "SAM")

  -- Store references
  self.VehicleSet = VehicleSet
  self.AAASet = AAASet
  self.SAMSet = SAMSet

  -- Registered here (not in New) so a Start after Stop (which unhandles it) works again.
  self:HandleEvent(EVENTS.PlayerEnterAircraft, self._EventHandler)

  self:_InitGroups()

  self:__Status(1)
  return self
end

--- [INTERNAL] FSM Function onbeforeStatus - no status once stopped.
-- @param #TIRESIAS self
-- @param #string From
-- @param #string Event
-- @param #string To
-- @return #boolean
function TIRESIAS:onbeforeStatus(From, Event, To)
  self:T({From, Event, To})
  -- was compared with " Stopped" (leading blank), i.e. always true: Status kept running after Stop
  return self:GetState() ~= "Stopped"
end

--- [INTERNAL] FSM Function onafterStatus - switch on groups near flights, then switch off the rest.
-- @param #TIRESIAS self
-- @param #string From
-- @param #string Event
-- @param #string To
-- @return #TIRESIAS self
function TIRESIAS:onafterStatus(From, Event, To)
  self:T({From, Event, To})

  if self.debug then
    local count = self.VehicleSet:CountAlive()
    local AAAcount = self.AAASet:CountAlive()
    local SAMcount = self.SAMSet:CountAlive()
    self:I(string.format("Overall: %d | Vehicles: %d | AAA: %d | SAM: %d", count + AAAcount + SAMcount, count, AAAcount, SAMcount))
  end

  -- New cycle: first switch on (and stamp) everything near flights, then switch off what was not stamped.
  -- Before, all groups were switched off first and the ones near flights on again right after, i.e. units in
  -- combat had their AI toggled off/on every cycle and lost their tasks.
  self._cycle = self._cycle + 1

  -- Fix: OpsGroups that were created since the last cycle.
  self:_CheckOpsGroups()

  local flight_count = self.FlightSet:CountAlive()
  if flight_count > 0 then
    local Set = self.FlightSet:GetAliveSet()
    local helo_range = self.HeloSwitchRange
    local plane_range = self.PlaneSwitchRange

    for _, _plane in pairs(Set or {}) do
      local plane = _plane -- Wrapper.Group#GROUP
      local radius = plane:IsHelicopter() and helo_range or plane_range
      self:_SwitchOnGroups(plane, radius)
    end
  end

  self:_InitGroups()

  -- drop cached zones of flights that are gone
  for key, entry in pairs(self._cached_zones) do
    if not (entry.group and entry.group:IsAlive()) then
      self._cached_zones[key] = nil
    end
  end

  if self:GetState() ~= "Stopped" then
    self:__Status(self.Interval)
  end

  return self
end

--- [INTERNAL] FSM Function onafterStop - stop sets and event handlers, restore all managed groups (visible, AI on).
-- @param #TIRESIAS self
-- @param #string From
-- @param #string Event
-- @param #string To
-- @return #TIRESIAS self
function TIRESIAS:onafterStop(From, Event, To)
  self:T({From, Event, To})
  self:UnHandleEvent(EVENTS.PlayerEnterAircraft)

  -- Restore managed groups; before, they stayed invisible / AI off after Stop.
  local function restore(grp)
    local data = grp.Tiresias -- #TIRESIAS.Data
    if data and data.exception ~= true then
      TIRESIAS._RestoreGroup(grp)
      grp.Tiresias = nil -- re-initialized on a restart
    end
  end
  for _, set in pairs({self.VehicleSet, self.AAASet, self.SAMSet}) do
    set:ForEachGroupAlive(restore)
  end

  -- Stop the sets, otherwise their OnAfterAdded handlers keep switching new groups off.
  for _, set in pairs({self.VehicleSet, self.AAASet, self.SAMSet, self.FlightSet}) do
    if set then set:FilterStop() end
  end

  -- Clear zone cache on stop to free memory
  self._cached_zones = {}
  return self
end

-----
---- End
-----
