---------------------------------------------------------------------------------------------------
-- TEST MISSION: RESCUEHELO 2.7 (FLIGHTGROUP + DCS Follow, AIRBOSS link, sea rescue, relief)
-- Test cases: see Design/RescueHelo_Testplan.md (T01..T22). Everything is triggered via F10 "RESCUEHELO Test".
--
-- ME setup (open sea, no land within ~25 NM of the carrier):
--   * Carrier group with a long route (several waypoints, incl. turns), 25 kts. Carrier unit name = CARRIER_UNIT.
--     Strike group test (T18): put destroyers into the carrier group, carrier as unit #2.
--   * Late activated helo group HELO_TEMPLATE (SH-60B or UH-60A), 1 unit, no tasks.
--   * Optional: late activated 2-ship AI_HORNET (F/A-18C, airborne start ~20 NM from the carrier) for T17.
--   * One player slot on the carrier (F/A-18C or F-14 for the multicrew test T15).
--   * SRS server and Moose_MSRS.lua config on the server (path, port, backend, Google key).
--     Never put credentials into this script: the .miz is downloaded by every client.
-- Load order: Moose.lua (with RescueHelo.lua/Auftrag.lua/Airboss.lua from Apple/Develop), then this file.
---------------------------------------------------------------------------------------------------

---------------------------------------------------------------------------------------------------
-- Config
---------------------------------------------------------------------------------------------------
local CARRIER_UNIT   = "CVN-71"        -- ME unit name of the carrier
local HELO_TEMPLATE  = "Rescue Helo"   -- ME group name of the late activated helo template
local AI_HORNET      = "AI Hornet"     -- ME group name of a late activated AI 2-ship (nil = T17 off)
local STATION_BYCASE = {"close", "close", "delta"}
local RADIOCHECK_MIN = 2               -- Case III radio check interval for the test (NATOPS: 20)
local LOG_EVERY      = 10              -- seconds, status line in dcs.log
local DEBUG          = true            -- RESCUEHELO debug messages (chatter as text without SRS)
local RESCUE_PAUSE   = true            -- pause the AIRBOSS recovery during a sea rescue (T24)
local RESCUE_STOP    = true            -- stop the carrier during a sea rescue (T25)

---------------------------------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------------------------------
local function msg(text, dur)
  MESSAGE:New(text, dur or 15, "TEST"):ToAll()
  env.info("RHTEST | "..text)
end

local carrier=UNIT:FindByName(CARRIER_UNIT)
if not carrier then
  env.error("RHTEST | Carrier unit "..CARRIER_UNIT.." not found!")
  return
end

--- Coordinate relative to the carrier: distance in NM, bearing relative to the carrier heading (0 = ahead, 180 = astern).
local function relcoord(nm, relbrg)
  local c=carrier:GetCoordinate()
  return c:Translate(UTILS.NMToMeters(nm), (carrier:GetHeading()+relbrg)%360)
end

---------------------------------------------------------------------------------------------------
-- AIRBOSS
---------------------------------------------------------------------------------------------------
local boss=AIRBOSS:New(CARRIER_UNIT)
boss:SetAirbossRadio(127.5, radio.modulation.AM)
boss:SetMarshalRadio(305, radio.modulation.AM)
boss:SetLSORadio(264, radio.modulation.AM)
-- SRS path, port, backend and credentials from Moose_MSRS.lua on the server.
boss:EnableSRS()
boss:SetMenuRecovery(30, 25, false)
boss:Start()

---------------------------------------------------------------------------------------------------
-- RESCUEHELO
---------------------------------------------------------------------------------------------------
local rh=RESCUEHELO:New(CARRIER_UNIT, HELO_TEMPLATE)
rh:SetAirboss(boss)
rh:SetStationByCase(STATION_BYCASE[1], STATION_BYCASE[2], STATION_BYCASE[3])
rh:SetRadioCheckInterval(RADIOCHECK_MIN)
rh:SetModex(42)
rh:SetRescueRecoveryPause(RESCUE_PAUSE)
rh:SetRescueCarrierStop(RESCUE_STOP)
rh:SetRescueCarrierLights(2, -1)   -- T27: only at dusk/night
if DEBUG then
  rh:SetDebugModeON()
end
rh:Start()

function rh:OnAfterRescue(From, Event, To)
  msg(string.format("EVENT Rescue (%s -> %s), pickups waiting %d", From, To, #self.pickups))
end
function rh:OnAfterHoist(From, Event, To, coord)
  msg("EVENT Hoist at "..coord:ToStringLLDDM())
end
function rh:OnAfterRescued(From, Event, To, name, duration)
  msg(string.format("EVENT Rescued %s after %.1f min", tostring(name), (duration or 0)/60))
end
function rh:OnAfterRescueFailed(From, Event, To, name, reason)
  msg(string.format("EVENT RescueFailed %s (%s)", tostring(name), tostring(reason)))
end
function rh:OnAfterRTB(From, Event, To)
  msg(string.format("EVENT RTB, aboard %d", #self.aboard))
end
function rh:OnAfterReturned(From, Event, To)
  msg("EVENT Returned")
end

---------------------------------------------------------------------------------------------------
-- Status
---------------------------------------------------------------------------------------------------
local function fgname(fg)
  return fg and fg:GetName() or "-"
end

local function status()
  local fg=rh.flightgroup
  local fuel=(fg and fg:IsAlive()) and string.format("%.0f%%", fg:GetFuelMin()) or "-"
  local dist="-"
  local unit=rh.helo and rh.helo:GetUnit(1)
  if unit and unit:IsAlive() then
    local st=rh:_GetStationCoordinate()
    dist=string.format("%.0f m / dAlt %.0f m", unit:GetCoordinate():Get2DDistance(st), unit:GetAltitude()-rh.altitude)
  end
  return string.format(
    "RH %s | helo %s (%s) fuel %s | station %s: %s | relief %s needed=%s held=%s | pickups %d, current %s, aboard %d | boss %s case %s | carrier %.1f kts hdg %03d wind=%s halt=%s",
    rh:GetState(), fgname(fg), fg and fg:GetState() or "-", fuel, tostring(rh.stationname), dist,
    fgname(rh.relief), tostring(rh.reliefneeded), tostring(rh.reliefheld),
    #rh.pickups, rh.pickup and "yes" or "no", #rh.aboard, boss:GetState(), tostring(boss.case),
    carrier:GetVelocityKNOTS(), carrier:GetHeading(), tostring(boss.turnintowind), tostring(rh.carrierhalt))
end

-- Leak check (T21): FLIGHTGROUPs of this RESCUEHELO in the database and their states.
local function leakcheck()
  local n, stopped, other=0, 0, {}
  for name,fg in pairs(_DATABASE.FLIGHTGROUPS) do
    if string.find(name, rh:GetAlias(), 1, true) then
      n=n+1
      if fg:Is("Stopped") then
        stopped=stopped+1
      else
        table.insert(other, string.format("%s=%s", name, fg:GetState()))
      end
    end
  end
  return string.format("FLIGHTGROUPs %d, stopped %d, active: %s", n, stopped, table.concat(other, ", "))
end

TIMER:New(function() env.info("RHTEST | "..status()) end):Start(LOG_EVERY, LOG_EVERY)

---------------------------------------------------------------------------------------------------
-- Test actions
---------------------------------------------------------------------------------------------------
local T={}

function T.survivor(nm, relbrg, name)
  local c=relcoord(nm, relbrg)
  rh:AddSurvivor(c, name)
  msg(string.format("Survivor %s at %.1f NM, rel. bearing %d", name, nm, relbrg))
end

-- T07: two survivors 200 m apart (one pickup) and a second pickup 3 NM away.
function T.multi()
  local c=relcoord(3, 120)
  rh:AddSurvivor(c, "Alpha 1")
  rh:AddSurvivor(c:Translate(200, 90), "Alpha 2")
  rh:AddSurvivor(relcoord(3, 240), "Bravo 1")
  msg("3 survivors: Alpha 1+2 (200 m apart, one pickup), Bravo 1 (second pickup)")
end

function T.fuellow()
  local fg=rh.flightgroup
  if fg and fg:IsAlive() then
    fg:FuelLow()
    msg("FuelLow triggered on "..fg:GetName())
  end
end

function T.fuelcritical()
  local fg=rh.flightgroup
  if fg and fg:IsAlive() then
    fg:FuelCritical()
    msg("FuelCritical triggered on "..fg:GetName())
  end
end

-- T10: fuel low on the way to the survivor.
function T.fuellow_enroute()
  T.survivor(6, 200, "Charlie 1")
  TIMER:New(T.fuellow):Start(45)
  msg("FuelLow in 45 s (helo en route to Charlie 1)")
end

-- T11: fuel low with survivors aboard (after the first of two hoists).
function T.fuellow_aboard()
  T.multi()
  local done=false
  local check
  check=TIMER:New(function()
    if not done and #rh.aboard>0 then
      done=true
      T.fuellow()
      check:Stop()
    end
  end)
  check:Start(5, 5)
  msg("FuelLow as soon as a survivor is aboard")
end

-- T13: crash the helo on station.
function T.destroy(fg)
  fg=fg or rh.flightgroup
  local unit=fg and fg:GetGroup() and fg:GetGroup():GetUnit(1)
  if unit and unit:IsAlive() then
    unit:Explode(500)
    msg("Exploded "..unit:GetName())
  end
end

-- T18: destroy unit #1 of the carrier group (strike group with the carrier as unit #2).
function T.destroylead()
  local lead=carrier:GetGroup():GetUnit(1)
  if not lead or lead:GetName()==carrier:GetName() then
    msg("Carrier is the lead of its group, nothing to destroy")
    return
  end
  lead:Destroy(true) -- no blast: an explosion also killed the helo next to it
  msg("Removed group lead "..lead:GetName()..". Watch: does the helo move to the carrier?")
  TIMER:New(function()
    local l=carrier:GetGroup():GetUnit(1)
    msg("Group lead now: "..(l and l:GetName() or "none"))
  end):Start(15)
end

-- T14: old helo lost while the relief is still on deck (no extra spawn).
function T.destroy_reliefondeck()
  T.fuellow()
  TIMER:New(function() T.destroy() end):Start(5)
  msg("FuelLow now, old helo destroyed in 5 s (relief should be on deck)")
end

-- T12: occupy the helo spots so that the relief has to use the emergency air start.
local deckfill={}
function T.filldeck()
  local airbase=AIRBASE:FindByName(carrier:GetName())
  local sp=SPAWN:NewWithAlias(HELO_TEMPLATE, "DeckFill"):InitUnControlled(true)
  local n=0
  for _=1,12 do
    local g=sp:SpawnAtAirbase(airbase, SPAWN.Takeoff.Cold, nil, AIRBASE.TerminalType.HelicopterUsable, false)
    if not g then break end
    table.insert(deckfill, g)
    n=n+1
  end
  msg(string.format("Deck filled with %d uncontrolled helos", n))
end
function T.cleardeck()
  for _,g in ipairs(deckfill) do
    if g and g:IsAlive() then g:Destroy(false) end
  end
  deckfill={}
  msg("Deck cleared")
end

-- T17: AI 2-ship recovering on the carrier.
function T.aihornets()
  if not AI_HORNET then return end
  local g=SPAWN:New(AI_HORNET):Spawn()
  if not g then
    msg("AI Hornet template not found")
    return
  end
  local fg=FLIGHTGROUP:New(g)
  local airbase=AIRBASE:FindByName(carrier:GetName())
  fg:SetHomebase(airbase)
  fg:SetDestinationbase(airbase)
  fg:RTB(airbase)
  msg("AI 2-ship "..g:GetName().." inbound to the carrier")
end

---------------------------------------------------------------------------------------------------
-- F10 menu
---------------------------------------------------------------------------------------------------
local top=MENU_MISSION:New("RESCUEHELO Test")
MENU_MISSION_COMMAND:New("Status", top, function() msg(status(), 30) end)
MENU_MISSION_COMMAND:New("Leak check (FLIGHTGROUPs)", top, function() msg(leakcheck(), 30) end)

local mrec=MENU_MISSION:New("Recovery (AIRBOSS)", top)
MENU_MISSION_COMMAND:New("Start Case I", mrec, function() boss:RecoveryStart(1) end)
MENU_MISSION_COMMAND:New("Start Case II", mrec, function() boss:RecoveryStart(2) end)
MENU_MISSION_COMMAND:New("Start Case III", mrec, function() boss:RecoveryStart(3) end)
MENU_MISSION_COMMAND:New("Stop recovery", mrec, function() boss:RecoveryStop() end)
MENU_MISSION_COMMAND:New("AI 2-ship to carrier", mrec, T.aihornets)

local mlit=MENU_MISSION:New("Carrier lights", top)
for _,l in ipairs({{"AUTO",-1},{"OFF",-2},{"NAV",0},{"LAUNCH",1},{"RECOVERY",2}}) do
  MENU_MISSION_COMMAND:New(l[1], mlit, function()
    rh.carrier:SetCarrierIlluminationMode(l[2])
    msg(string.format("Carrier lights %s (%d)", l[1], l[2]))
  end)
end

local mres=MENU_MISSION:New("Rescue", top)
MENU_MISSION_COMMAND:New("Survivor 2 NM astern", mres, function() T.survivor(2, 180, "Test 1") end)
MENU_MISSION_COMMAND:New("Survivor 5 NM port", mres, function() T.survivor(5, 270, "Test 2") end)
MENU_MISSION_COMMAND:New("Survivor 0.3 NM (close aboard)", mres, function() T.survivor(0.3, 150, "Test 3") end)
MENU_MISSION_COMMAND:New("3 survivors, 2 pickups", mres, T.multi)

local mrel=MENU_MISSION:New("Relief / fuel", top)
MENU_MISSION_COMMAND:New("Fuel low now", mrel, T.fuellow)
MENU_MISSION_COMMAND:New("Fuel critical now", mrel, T.fuelcritical)
MENU_MISSION_COMMAND:New("Fuel low en route to survivor", mrel, T.fuellow_enroute)
MENU_MISSION_COMMAND:New("Fuel low with survivor aboard", mrel, T.fuellow_aboard)
MENU_MISSION_COMMAND:New("Fill helo deck spots", mrel, T.filldeck)
MENU_MISSION_COMMAND:New("Clear deck", mrel, T.cleardeck)

local mfail=MENU_MISSION:New("Failures", top)
MENU_MISSION_COMMAND:New("Destroy helo", mfail, function() T.destroy() end)
MENU_MISSION_COMMAND:New("Destroy helo, relief on deck", mfail, T.destroy_reliefondeck)
MENU_MISSION_COMMAND:New("Destroy carrier group lead (T18)", mfail, T.destroylead)
MENU_MISSION_COMMAND:New("Stop RESCUEHELO", mfail, function() rh:Stop() end)
MENU_MISSION_COMMAND:New("Start RESCUEHELO", mfail, function() rh:Start() end)

msg("RESCUEHELO test loaded: "..RESCUEHELO.version.." | F10 -> RESCUEHELO Test")
