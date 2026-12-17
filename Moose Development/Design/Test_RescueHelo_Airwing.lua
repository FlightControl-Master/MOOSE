---------------------------------------------------------------------------------------------------
-- TEST MISSION: AIRWING rescue helo (T23 in Design/RescueHelo_Testplan.md)
-- The carrier's AIRWING keeps one AUFTRAG.RESCUEHELO mission (DCS Follow) going: AIRWING:SetNumberRescuehelo(1).
-- No RESCUEHELO object: no sea rescue, no relief before the helo leaves. The AIRWING launches a new helo when the
-- mission of the old one is over (fuel low RTB).
--
-- ME setup: same mission as Test_RescueHelo.lua (carrier unit CARRIER_UNIT, late activated helo group HELO_TEMPLATE).
-- Load this file INSTEAD of Test_RescueHelo.lua (not both).
-- Load order: Moose.lua (Apple/Develop), then this file.
---------------------------------------------------------------------------------------------------

local CARRIER_UNIT  = "USS Stennis"   -- ME unit name of the carrier (also the warehouse of the airwing)
local HELO_TEMPLATE = "Rescue Helo"   -- ME group name of the late activated helo template
local LOG_EVERY     = 10              -- seconds, status line in dcs.log
local FUEL_LOW      = 90              -- squadron fuel low threshold in % (test: 90 = real low fuel after a few min; normal 25)

local function msg(text, dur)
  MESSAGE:New(text, dur or 15, "TEST"):ToAll()
  env.info("RHTEST | "..text)
end

local carrier=UNIT:FindByName(CARRIER_UNIT)
if not carrier then
  env.error("RHTEST | Carrier unit "..CARRIER_UNIT.." not found!")
  return
end

---------------------------------------------------------------------------------------------------
-- AIRWING
---------------------------------------------------------------------------------------------------
local sq=SQUADRON:New(HELO_TEMPLATE, 4, "HSM Angels")
sq:SetGrouping(1)
sq:AddMissionCapability({AUFTRAG.Type.RESCUEHELO}, 100)
sq:SetTakeoffHot()
sq:SetFuelLowThreshold(FUEL_LOW)
sq:SetDespawnAfterLanding()

local aw=AIRWING:New(CARRIER_UNIT, "Carrier Air Wing")
aw:AddSquadron(sq)
aw:NewPayload(HELO_TEMPLATE, -1, {AUFTRAG.Type.RESCUEHELO}, 100)
aw:SetNumberRescuehelo(1)
aw:Start()

---------------------------------------------------------------------------------------------------
-- Watch
---------------------------------------------------------------------------------------------------
--- The flight group of the current RESCUEHELO mission (if any).
local function currenthelo()
  for _,m in pairs(aw.missionqueue or {}) do
    local mission=m --Ops.Auftrag#AUFTRAG
    if mission.type==AUFTRAG.Type.RESCUEHELO and not mission:IsOver() then
      local groups=mission:GetOpsGroups()
      for _,g in pairs(groups or {}) do
        return g, mission
      end
      return nil, mission
    end
  end
  return nil, nil
end

local function status()
  local fg, mission=currenthelo()
  local text=string.format("AW missions %d", #(aw.missionqueue or {}))
  if mission then
    text=text..string.format(" | rescue helo mission %s", mission:GetState())
  end
  if fg and fg:IsAlive() then
    local unit=fg:GetGroup():GetUnit(1)
    local hdg=carrier:GetHeading()
    -- Default offset of AUFTRAG:NewRESCUEHELO: 200 m astern, 240 m starboard, 70 m.
    local station=carrier:GetCoordinate():Translate(200, hdg-180):Translate(240, hdg+90)
    text=text..string.format(" | helo %s (%s) fuel %d%% | station %.0f m / alt %.0f m",
      fg:GetName(), fg:GetState(), unit:GetFuel()*100, unit:GetCoordinate():Get2DDistance(station), unit:GetAltitude())
  else
    text=text.." | no helo"
  end
  return text
end

TIMER:New(function() env.info("RHTEST | AW "..status()) end):Start(5, LOG_EVERY)

---------------------------------------------------------------------------------------------------
-- F10 menu
---------------------------------------------------------------------------------------------------
local top=MENU_MISSION:New("AIRWING Rescue Test")
MENU_MISSION_COMMAND:New("Status", top, function() msg(status(), 30) end)
-- Note: a fake FuelLow at high fuel is reset by the next FLIGHTGROUP status, and the AIRWING may give the helo the mission again.
MENU_MISSION_COMMAND:New("Fuel low now (fake)", top, function()
  local fg=currenthelo()
  if fg and fg:IsAlive() then
    fg:FuelLow()
    msg("FuelLow triggered on "..fg:GetName())
  end
end)
MENU_MISSION_COMMAND:New("Destroy helo", top, function()
  local fg=currenthelo()
  local unit=fg and fg:GetGroup() and fg:GetGroup():GetUnit(1)
  if unit and unit:IsAlive() then
    unit:Explode(500)
    msg("Exploded "..unit:GetName())
  end
end)

msg("AIRWING rescue helo test loaded | F10 -> AIRWING Rescue Test")
