--- **Ops** - Rescue helicopter for carrier operations.
--
-- Rescue helicopter (plane guard) for carrier operations.
--
-- **Main Features:**
--
--    * Plane guard station next to the carrier via the DCS Follow task (no FORMATION steering).
--    * The helo is an @{Ops.FlightGroup#FLIGHTGROUP} executing an @{Ops.Auftrag#AUFTRAG.NewRESCUEHELO} mission.
--    * No restrictions regarding carrier waypoints and heading.
--    * Automatic RTB on low fuel and respawning for 24/7 operations.
--    * Multiple helos at different carriers due to object oriented approach.
--    * Finite State Machine (FSM) implementation.
--
-- ## Known (DCS) Issues
--
--    * CH-53E does only report 27.5% fuel even if fuel is set to 100% in the ME. See [bug report](https://forums.eagle.ru/showthread.php?t=223712)
--    * CH-53E does not accept USS Tarawa as landing airbase (even it can be spawned on it).
--    * DCS Follow forms up on the **lead unit** of the carrier's group. The carrier must be unit #1 of its group.
--      If unit #1 is lost and the carrier becomes the lead, the helo moves to the carrier on its own (DCS test).
--    * The AI helo does not land on a carrier at night. It circles and finally diverts to an airfield. After the deck transfer time
--      (@{#RESCUEHELO.SetDeckTransferTime}, default 5 min) the helo hoists its survivors to the deck and is despawned as if it had landed.
--
-- ===
--
-- ### Author: **funkyfranky**, v2 rework: **Applevangelist**
--
-- @module Ops.RescueHelo
-- @image Ops_RescueHelo.png

--- RESCUEHELO class.
-- @type RESCUEHELO
-- @field #string ClassName Name of the class.
-- @field #boolean Debug Debug mode on/off.
-- @field #string lid Log debug id text.
-- @field Wrapper.Unit#UNIT carrier The carrier the helo is attached to.
-- @field #string carriertype Carrier type.
-- @field #string helogroupname Name of the late activated helo template group (or of an alive/uncontrolled group).
-- @field Wrapper.Group#GROUP helo Helo group.
-- @field Ops.FlightGroup#FLIGHTGROUP flightgroup FLIGHTGROUP of the helo.
-- @field Ops.Auftrag#AUFTRAG mission The plane guard mission (AUFTRAG.Type.RESCUEHELO).
-- @field #number takeoff Takeoff type.
-- @field Wrapper.Airbase#AIRBASE airbase The airbase object acting as home base of the helo.
-- @field #number lowfuel Low fuel threshold of helo in percent.
-- @field #number relieffuel Fuel threshold in percent at which the relief helo is launched (respawn on).
-- @field Ops.FlightGroup#FLIGHTGROUP relief Relief helo launched but not yet airborne (handover pending).
-- @field #number altitude Altitude of helo in meters.
-- @field #number offsetX Distance in meters behind the carrier.
-- @field #number offsetZ Distance in meters to starboard.
-- @field Core.Zone#ZONE_RADIUS rescuezone Zone around the carrier in which helo will rescue crashed or ejected units.
-- @field #boolean respawn If true, helo be respawned (default). If false, no respawning will happen.
-- @field #boolean respawninair If true, helo will always be respawned in air. This has no impact on the initial spawn setting.
-- @field #boolean uncontrolledac If true, use and uncontrolled helo group already present in the mission.
-- @field #boolean rescueon If true, helo will rescue crashed pilots. If false, no recuing will happen.
-- @field #number rescueduration Time the rescue helicopter hovers over a survivor (hoist) in seconds.
-- @field #number rescuespeed Speed in m/s the rescue helicopter orbits at over the survivor during the hoist.
-- @field #number rescuetimelimit Max time in seconds a survivor waits in the water before the rescue fails.
-- @field #table ejections Ejected crew waiting for their landing event: `{name, coord, tejected}`.
-- @field #table pickups Queue of pickups: `{coord, survivors={{name, tejected, twater}}, thoist, done, tsmoke}`.
-- @field #table pickup The pickup in progress.
-- @field #table aboard Survivors aboard the helo.
-- @field Ops.Auftrag#AUFTRAG rescuemission The current rescue mission (orbit over the survivor).
-- @field #boolean rescuestopboat If true, stop/slow the carrier during rescue operations (via AIRBOSS, not implemented yet).
-- @field #number hid Unit ID of the helo group. (Global) Running number.
-- @field #string alias Alias of the spawn group.
-- @field #number uid Unique ID of this helo.
-- @field #number modex Tail number of the helo.
-- @field Core.Spawn#SPAWN spawner SPAWN object of the helo template.
-- @field Ops.Airboss#AIRBOSS airboss AIRBOSS of the carrier (provisional link, see @{#RESCUEHELO.SetAirboss}).
-- @field #boolean chatter If true, radio chatter between helo and tower via the AIRBOSS SRS (if enabled there).
-- @field #string callsign Voice callsign of the helo. Default "Angel". nil = callsign from the ME (GROUP:GetCustomCallSign).
-- @field #string towercallsign Voice callsign of the tower. Default "Tower".
-- @field #table chattervoice Helo voice: gender, culture, voice (voice name only used with Google).
-- @field #boolean onstationcalled If true, the current helo has reported on station.
-- @field #string stationname Name of the station for radio calls, e.g. "plane guard" or "starboard delta".
-- @field #boolean rescuerecoverypause If true, the AIRBOSS recovery is paused during a sea rescue.
-- @field #boolean rescuecarrierstop If true, the carrier stops during a sea rescue.
-- @field #table stationbycase Station per recovery case, indexed 1-3 (see @{#RESCUEHELO.SetStationByCase}).
-- @field #number nspawned Number of helos spawned so far.
-- @extends Core.Fsm#FSM

--- Rescue Helo
--
-- ===
--
-- # Rescue Helo
--
-- The rescue helo keeps station next to another unit, which is typically an aircraft carrier ("plane guard").
--
-- Since v2 the helo is an @{Ops.FlightGroup#FLIGHTGROUP} executing an @{Ops.Auftrag#AUFTRAG.NewRESCUEHELO} mission,
-- which uses the DCS Follow task. The former FORMATION-based steering is gone.
--
-- # Simple Script
--
-- In the mission editor you have to set up a carrier unit, which will act as "mother". In the following, this unit will be named "*USS Stennis*".
-- **The carrier must be unit #1 of its group**, because DCS Follow forms up on the lead unit of the group.
--
-- Secondly, you need to define a rescue helicopter group in the mission editor and set it to "**LATE ACTIVATED**". The name of the group we'll use is "*Rescue Helo*".
--
-- The basic script is very simple and consists of only two lines.
--
--      RescueheloStennis=RESCUEHELO:New(UNIT:FindByName("USS Stennis"), "Rescue Helo")
--      RescueheloStennis:Start()
--
-- By default, the helo will be spawned on the *USS Stennis* with hot engines. Then it will take off and go on station on the starboard side of the boat.
-- Once the helo is low on fuel, it will return to the carrier. When it has landed, it is despawned and a new helo is spawned and goes back on station.
--
-- # Fine Tuning
--
-- ## Takeoff Type
--
--    * @{#RESCUEHELO.SetTakeoffHot}(): Spawn on deck with running engines (default).
--    * @{#RESCUEHELO.SetTakeoffCold}(): Spawn on deck with engines off.
--    * @{#RESCUEHELO.SetTakeoffAir}(): Spawn in air next to the carrier.
--
-- With @{#RESCUEHELO.SetRespawnInAir}() only the first helo starts from deck, all relief helos are spawned in air.
-- With @{#RESCUEHELO.SetRespawnOff}() no relief helo is spawned at all.
--
-- ## Home Base
--
-- @{#RESCUEHELO.SetHomeBase}(*airbase*) defines another airbase (e.g. a cruiser with a helo pad) for spawning and RTB.
--
-- ## Station
--
--    * @{#RESCUEHELO.SetAltitude}(*altitude*): Altitude above the carrier in meters. Default 70 m.
--    * @{#RESCUEHELO.SetOffsetX}(*distance*): Distance behind the carrier in meters. Default 200 m.
--    * @{#RESCUEHELO.SetOffsetZ}(*distance*): Distance to starboard in meters. Default 240 m.
--
-- Presets (call before @{#RESCUEHELO.Start}; a running helo keeps its station until it is relieved):
--
--    * @{#RESCUEHELO.SetStationClose}(): Close plane guard, 200 m astern, 240 m starboard, 70 m (default).
--    * @{#RESCUEHELO.SetStationDelta}(): Starboard Delta as in CV NATOPS, 1 NM abeam to starboard at 300 ft.
--      NATOPS Delta is a holding pattern aligned with the base recovery course; the DCS Follow task holds a fixed point,
--      so the helo keeps station at the center of the Delta instead of flying the pattern.
--
-- Station by recovery case (needs a linked AIRBOSS): @{#RESCUEHELO.SetStationByCase}(*case1, case2, case3*), each "close",
-- "delta" or a table `{offsetX=, offsetZ=, altitude=, name=}`. When AIRBOSS switches the case, a new plane guard mission
-- with the new station is added to the flight group and the old one is cancelled; the FLIGHTGROUP handles the transition.
-- Example: close in Case I and II, starboard Delta in Case III:
--
--      RescueheloStennis:SetStationByCase("close", "close", "delta")
--
-- ## Rescue Operations
--
-- Simulated sea rescue of ejected crew of the carrier's coalition (on by default, @{#RESCUEHELO.SetRescueOff}() to switch off):
--
--    * Ejection: the ejected pilot is tracked until he is down. If he is in the water inside the rescue zone, a pickup is
--      queued at that position (DCS reports *landing after ejection* only over land).
--    * Only ejected crew is rescued; a crash without ejection has no survivor. Landings on land are ignored (no sea rescue).
--    * Survivors within 300 m are picked up together (e.g. the crew of a two-seater). Several pickups are flown one after another.
--    * The helo gets an urgent rescue mission (orange smoke marks the spot): transit at 120 kts, the last kilometer at 30 kts,
--      then a slow orbit (@{#RESCUEHELO.SetRescueHoverSpeed}, default 5 kts) 20 m above the survivor for the hoist time
--      (@{#RESCUEHELO.SetRescueDuration}, default 1.5 min per pickup). Then the helo lands on the carrier to deliver the survivors.
--      Afterwards a fresh helo launches and goes back on station (also if respawn is off).
--    * If the helo has to return (low fuel) or is lost before the hoist is complete, the pickup stays in the queue and
--      the relief helo takes over. Survivors aboard a lost helo are lost.
--    * Survivors still waiting after @{#RESCUEHELO.SetRescueTimeLimit} (default 30 min) are lost.
--    * @{#RESCUEHELO.AddSurvivor}(*coordinate, name*) queues a pickup from a script.
--
-- FSM events for own scripts: @{#RESCUEHELO.OnAfterRescue}, @{#RESCUEHELO.OnAfterHoist}, @{#RESCUEHELO.OnAfterRescued}
-- (name, duration since ejection) and @{#RESCUEHELO.OnAfterRescueFailed} (name, reason).
--
--      function RescueheloStennis:OnAfterRescued(From, Event, To, Name, Duration)
--        MESSAGE:New(string.format("%s rescued after %d min.", Name, Duration/60), 20):ToAll()
--      end
--
-- ## AIRBOSS
--
-- @{#RESCUEHELO.SetAirboss}(*airboss*) or @{Ops.Airboss#AIRBOSS.SetRescueHelo}(*rescuehelo*) link both objects in both directions.
-- AIRBOSS does not despawn the helo after engine shutdown. Station by case, recovery start report and Case III radio checks
-- use the link (see above and radio chatter).
--
--      AirbossStennis=AIRBOSS:New("USS Stennis")
--      RescueheloStennis=RESCUEHELO:New("USS Stennis", "Rescue Helo")
--      RescueheloStennis:SetAirboss(AirbossStennis)
--
-- Carrier ops during a sea rescue (both off by default). They start when the helo leaves for a pickup and end when a helo
-- reports on station again (no flight ops without plane guard):
--
--    * @{#RESCUEHELO.SetRescueRecoveryPause}(): A running AIRBOSS recovery is paused (Marshal: "recovery paused until further
--      notice"), the marshal stack stays. A recovery that starts during the rescue is paused as well. Afterwards it is unpaused.
--    * @{#RESCUEHELO.SetRescueCarrierStop}(): The carrier stops. Afterwards it continues into the wind (recovery window still
--      open) or resumes its route. If AIRBOSS takes the carrier over meanwhile (new recovery window), AIRBOSS keeps it.
--    * @{#RESCUEHELO.SetRescueCarrierLights}(*mode, modeafter*): At dusk, night and dawn the carrier lights are switched on
--      (default AC RECOVERY) and set back afterwards (default AUTO). Works without AIRBOSS.
--
-- ## Radio chatter
--
-- If an AIRBOSS is linked and has SRS enabled (@{Ops.Airboss#AIRBOSS.EnableSRS}), the helo talks to the tower on the AIRBOSS
-- frequency (the carrier tower, Pri-Fly), using the AIRBOSS SRS queue, i.e. only when players are online.
-- Calls: airborne / relieving, on station, low state (request "charlie" = landing), on deck. Each call is answered by the tower.
--
--    * @{#RESCUEHELO.SetChatterOn}() / @{#RESCUEHELO.SetChatterOff}(): Chatter on (default) or off.
--    * @{#RESCUEHELO.SetCallsign}(*callsign*): Voice callsign of the helo. Default "Angel". `nil` uses the ME callsign.
--    * @{#RESCUEHELO.SetTowerCallsign}(*callsign*): Voice callsign of the tower. Default "Tower".
--    * @{#RESCUEHELO.SetChatterVoice}(*gender, culture, voice*): Helo voice. Default female, en-US.
--      A voice name is only used with Google TTS; MS TTS uses gender and culture only.
--
-- # Finite State Machine
--
--    * @{#RESCUEHELO.Start}: Spawns the helo and assigns the plane guard mission.
--    * @{#RESCUEHELO.Status}: Called every 30 seconds. Spawns a relief helo if needed.
--    * @{#RESCUEHELO.RTB}: Sends the helo to its home base.
--    * @{#RESCUEHELO.Returned}: Helo has landed. Triggers the relief helo if respawn is on.
--    * @{#RESCUEHELO.Run}: Helo is (back) on station.
--    * @{#RESCUEHELO.Rescue}: Helo starts the next pickup from the queue.
--    * @{#RESCUEHELO.Hoist}: Helo hovers over the survivor(s).
--    * @{#RESCUEHELO.Rescued}: A survivor is aboard (once per survivor).
--    * @{#RESCUEHELO.RescueFailed}: A survivor was lost.
--    * @{#RESCUEHELO.Stop}: Cancels the mission and stops the FSM.
--
-- # Debugging
--
--     BASE:TraceOnOff(true)
--     BASE:TraceLevel(1)
--     BASE:TraceClass("RESCUEHELO")
--     BASE:TraceClass("FLIGHTGROUP")
--
-- @field #RESCUEHELO
RESCUEHELO = {
  ClassName      = "RESCUEHELO",
  Debug          = false,
  lid            = nil,
  carrier        = nil,
  carriertype    = nil,
  helogroupname  = nil,
  helo           = nil,
  flightgroup    = nil,
  mission        = nil,
  airbase        = nil,
  takeoff        = nil,
  lowfuel        = nil,
  relieffuel     = nil,
  altitude       = nil,
  offsetX        = nil,
  offsetZ        = nil,
  rescuezone     = nil,
  respawn        = nil,
  respawninair   = nil,
  uncontrolledac = nil,
  rescueon       = nil,
  rescueduration = nil,
  rescuespeed    = nil,
  hid            = nil,
  alias          = nil,
  uid            = 0,
  modex          = nil,
  spawner        = nil,
  nspawned       = 0,
  airboss        = nil,
  chatter        = true,
  callsign       = "Angel",
  towercallsign  = "Tower",
  catcccallsign  = "Marshal",
  radiocheck     = 1200,
  chattervoice   = nil,
  stationname    = "plane guard",
  rescuerecoverypause = false,
  rescuecarrierstop   = false,
  decktransfer        = nil,
}

--- Unique ID (global).
-- @field #number _RESCUEHELOID Unique ID (global).
_RESCUEHELOID=0

--- Class version.
-- @field #string version
RESCUEHELO.version="2.7.3"

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- TODO list
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- DONE: Simulated sea rescue: tracked ejected pilot -> urgent rescue orbit, survivor queue, Rescued/RescueFailed events.
-- DONE: AIRBOSS link: stop/slow the carrier during a rescue via AIRBOSS.
-- DONE: Chatter for rescue operations (man in the water, hoisting, survivor aboard/delivered).
-- DONE: Relief helo launched at the relief fuel state, takes over the station when airborne.
-- DONE: Hold the relief launch while AIRBOSS is recovering (enough fuel left).
-- DONE: Recovery start: plane guard report to tower. Case III: radio check with CATCC (Marshal) every 20 min.
-- DONE: Radio chatter helo <-> tower via AIRBOSS SRS.
-- DONE: AIRBOSS link (provisional, bidirectional): RESCUEHELO:SetAirboss() / AIRBOSS:SetRescueHelo().
-- DONE: Unit-based station keeping if the carrier is not the lead unit of its group.
-- DONE: v2: FLIGHTGROUP + AUFTRAG.RESCUEHELO (DCS Follow) instead of FORMATION.

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Constructor
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Create a new RESCUEHELO object.
-- @param #RESCUEHELO self
-- @param Wrapper.Unit#UNIT carrierunit Carrier unit object or simply the unit name.
-- @param #string helogroupname Name of the late activated rescue helo template group.
-- @return #RESCUEHELO RESCUEHELO object.
function RESCUEHELO:New(carrierunit, helogroupname)

  -- Inherit everthing from FSM class.
  local self = BASE:Inherit(self, FSM:New()) -- #RESCUEHELO

  -- Catch case when just the unit name is passed.
  if type(carrierunit)=="string" then
    self.carrier=UNIT:FindByName(carrierunit)
  else
    self.carrier=carrierunit
  end

  -- Carrier type.
  self.carriertype=self.carrier:GetTypeName()

  -- Helo group name.
  self.helogroupname=helogroupname

  -- Increase ID.
  _RESCUEHELOID=_RESCUEHELOID+1

  -- Unique ID of this helo.
  self.uid=_RESCUEHELOID

  -- Set unique spawn alias.
  self.alias=string.format("%s_%s_%02d", self.carrier:GetName(), self.helogroupname, _RESCUEHELOID)

  -- Log ID.
  self.lid=string.format("RESCUEHELO %s | ", self.alias)

  -- Init defaults.
  self:SetHomeBase(AIRBASE:FindByName(self.carrier:GetName()))
  self:SetTakeoffHot()
  self:SetLowFuelThreshold()
  self:SetReliefFuelThreshold()
  self:SetAltitude()
  self:SetOffsetX()
  self:SetOffsetZ()
  self:SetRespawnOn()
  self:SetRescueOn()
  self:SetRescueZone()
  self:SetRescueHoverSpeed()
  self:SetRescueDuration()
  self:SetRescueStopBoatOff()
  self:SetRescueTimeLimit()
  self:SetChatterVoice()
  -- Fix: new. Helos that cannot land on the carrier (DCS AI at night).
  self:SetDeckTransferTime()

  -- Fix: new. Sea rescue bookkeeping (per object, not in the class table).
  self.ejections={}
  self.pickups={}
  self.pickup=nil
  self.aboard={}

  -----------------------
  --- FSM Transitions ---
  -----------------------

  -- Start State.
  self:SetStartState("Stopped")

  -- Add FSM transitions.
  --                 From State  -->  Event    -->  To State
  self:AddTransition("Stopped",       "Start",      "Running")
  self:AddTransition("Running",       "Rescue",     "Rescuing")
  self:AddTransition("Running",       "RTB",        "Returning")
  self:AddTransition("Rescuing",      "RTB",        "Returning")
  self:AddTransition("Returning",     "Returned",   "Returned")
  self:AddTransition("Running",       "Run",        "Running")
  self:AddTransition("Returned",      "Run",        "Running")
  -- Fix: new. Sea rescue: next pickup, hoist, survivor aboard/lost, back on station without delivery (e.g. pickups timed out).
  self:AddTransition("Rescuing",      "Rescue",     "Rescuing")
  self:AddTransition("Rescuing",      "Hoist",      "Rescuing")
  self:AddTransition("*",             "Rescued",    "*")
  self:AddTransition("*",             "RescueFailed", "*")
  self:AddTransition("Rescuing",      "Run",        "Running")
  -- Fix: new. Helo lost while returning: it never lands, so without this the object stayed in Returning (relief helo not hooked).
  self:AddTransition("Returning",     "Run",        "Running")
  self:AddTransition("*",             "Status",     "*")
  self:AddTransition("*",             "Stop",       "Stopped")

  --- Triggers the FSM event "Start" that spawns the helo and assigns the plane guard mission.
  -- @function [parent=#RESCUEHELO] Start
  -- @param #RESCUEHELO self

  --- Triggers the FSM event "Start" after a delay.
  -- @function [parent=#RESCUEHELO] __Start
  -- @param #RESCUEHELO self
  -- @param #number delay Delay in seconds.

  --- Triggers the FSM event "Rescue": the helo starts the next pickup from the queue.
  -- To queue a survivor from a script, better use @{#RESCUEHELO.AddSurvivor}, which also works while the helo is returning.
  -- @function [parent=#RESCUEHELO] Rescue
  -- @param #RESCUEHELO self
  -- @param Core.Point#COORDINATE RescueCoord (Optional) Queue a pickup at this coordinate first.

  --- On after "Rescue" event user function.
  -- @function [parent=#RESCUEHELO] OnAfterRescue
  -- @param #RESCUEHELO self
  -- @param #string From From state.
  -- @param #string Event Event.
  -- @param #string To To state.
  -- @param Core.Point#COORDINATE RescueCoord (Optional) Coordinate passed to the event (nil for queued pickups).

  --- On after "Hoist" event user function. The helo hovers over the survivor(s).
  -- @function [parent=#RESCUEHELO] OnAfterHoist
  -- @param #RESCUEHELO self
  -- @param #string From From state.
  -- @param #string Event Event.
  -- @param #string To To state.
  -- @param Core.Point#COORDINATE RescueCoord Pickup coordinate.

  --- On after "Rescued" event user function. Called once per survivor when the hoist is complete.
  -- @function [parent=#RESCUEHELO] OnAfterRescued
  -- @param #RESCUEHELO self
  -- @param #string From From state.
  -- @param #string Event Event.
  -- @param #string To To state.
  -- @param #string Name Player name (or unit name for AI) of the survivor.
  -- @param #number Duration Time in seconds from the ejection to the rescue.

  --- On after "RescueFailed" event user function. Called once per survivor that was lost.
  -- @function [parent=#RESCUEHELO] OnAfterRescueFailed
  -- @param #RESCUEHELO self
  -- @param #string From From state.
  -- @param #string Event Event.
  -- @param #string To To state.
  -- @param #string Name Player name (or unit name for AI) of the survivor.
  -- @param #string Reason "time limit" or "helo lost".

  --- Triggers the FSM event "RTB" that sends the helo home.
  -- @function [parent=#RESCUEHELO] RTB
  -- @param #RESCUEHELO self
  -- @param Wrapper.Airbase#AIRBASE airbase The airbase to return to. Default is the home base.

  --- On after "RTB" event user function.
  -- @function [parent=#RESCUEHELO] OnAfterRTB
  -- @param #RESCUEHELO self
  -- @param #string From From state.
  -- @param #string Event Event.
  -- @param #string To To state.
  -- @param Wrapper.Airbase#AIRBASE airbase The airbase to return to.

  --- Triggers the FSM event "Returned" after the helo has landed.
  -- @function [parent=#RESCUEHELO] Returned
  -- @param #RESCUEHELO self
  -- @param Wrapper.Airbase#AIRBASE airbase The airbase the helo has landed.

  --- On after "Returned" event user function.
  -- @function [parent=#RESCUEHELO] OnAfterReturned
  -- @param #RESCUEHELO self
  -- @param #string From From state.
  -- @param #string Event Event.
  -- @param #string To To state.
  -- @param Wrapper.Airbase#AIRBASE airbase The airbase the helo has landed.

  --- Triggers the FSM event "Run" (helo on station).
  -- @function [parent=#RESCUEHELO] Run
  -- @param #RESCUEHELO self

  --- Triggers the FSM event "Status".
  -- @function [parent=#RESCUEHELO] Status
  -- @param #RESCUEHELO self

  --- Triggers the FSM event "Stop" that cancels the mission and stops the FSM.
  -- @function [parent=#RESCUEHELO] Stop
  -- @param #RESCUEHELO self

  return self
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- User functions
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Set fuel state at which the relief helo is launched (only with respawn on). The relief starts from the carrier;
-- as soon as it is airborne, it takes over the plane guard station and the old helo returns ("relieved, request charlie").
-- If the relief cannot be launched, the old helo stays on station until the low fuel threshold, then it returns as before.
-- @param #RESCUEHELO self
-- With a linked AIRBOSS, the launch is held while the carrier is recovering aircraft, as long as the helo on station
-- has more than the hold threshold. The relief launches when the recovery is over or the fuel falls below it.
-- @param #RESCUEHELO self
-- @param #number threshold (Optional) Relief fuel threshold in percent. Default 15%.
-- @param #number hold (Optional) Hold the launch during an AIRBOSS recovery while fuel is above this threshold in percent. Default 10%. Use 100 to never hold.
-- @return #RESCUEHELO self
function RESCUEHELO:SetReliefFuelThreshold(threshold, hold)
  self.relieffuel=threshold or 15
  self.reliefholdfuel=hold or 10
  return self
end

--- Set low fuel state of helo. When fuel is below this threshold, the helo will RTB.
-- With respawn on, the relief helo is launched earlier (see @{#RESCUEHELO.SetReliefFuelThreshold}); this is the safety net.
-- Note: the thresholds are given to the FLIGHTGROUP at spawn. Switching respawn off later sends the current helo home
-- already at the relief fuel state.
-- @param #RESCUEHELO self
-- @param #number threshold (Optional) Low fuel threshold in percent. Default 5%.
-- @return #RESCUEHELO self
function RESCUEHELO:SetLowFuelThreshold(threshold)
  self.lowfuel=threshold or 5
  return self
end

--- Set home airbase of the helo. This is the airbase where the helo is spawned (if not in air) and will go when it is out of fuel.
-- @param #RESCUEHELO self
-- @param Wrapper.Airbase#AIRBASE airbase The home airbase. Can be the airbase name or passed as a Wrapper.Airbase#AIRBASE object.
-- @return #RESCUEHELO self
function RESCUEHELO:SetHomeBase(airbase)
  if type(airbase)=="string" then
    self.airbase=AIRBASE:FindByName(airbase)
  else
    self.airbase=airbase
  end
  if not self.airbase then
    self:E(self.lid.."ERROR: Airbase is nil!")
  end
  return self
end

--- Set rescue zone radius. Crashed or ejected units inside this radius of the carrier will be rescued if possible.
-- @param #RESCUEHELO self
-- @param #number radius Radius of rescue zone in nautical miles. Default is 15 NM.
-- @return #RESCUEHELO self
function RESCUEHELO:SetRescueZone(radius)
  radius=UTILS.NMToMeters(radius or 15)
  self.rescuezone=ZONE_UNIT:New("Rescue Zone", self.carrier, radius)
  return self
end

--- Set rescue hover speed. The helo orbits slowly at this speed 20 m above the survivor during the hoist.
-- @param #RESCUEHELO self
-- @param #number speed Speed in knots. Default 5 kts.
-- @return #RESCUEHELO self
function RESCUEHELO:SetRescueHoverSpeed(speed)
  self.rescuespeed=UTILS.KnotsToMps(speed or 5)
  return self
end

--- Set rescue duration. This is the time the helo hovers over the survivor(s) of one pickup (hoist).
-- @param #RESCUEHELO self
-- @param #number duration Duration in minutes. Default 1.5 min.
-- @return #RESCUEHELO self
function RESCUEHELO:SetRescueDuration(duration)
  -- Fix: default was 5 min of orbiting over the crash site. Now it is the hoist time per pickup, 1.5 min.
  self.rescueduration=(duration or 1.5)*60
  return self
end

--- Set the time limit for survivors in the water. Survivors still waiting for a pickup after this time are lost (event RescueFailed).
-- @param #RESCUEHELO self
-- @param #number minutes Time limit in minutes. Default 30 min.
-- @return #RESCUEHELO self
function RESCUEHELO:SetRescueTimeLimit(minutes)
  -- Fix: new.
  self.rescuetimelimit=(minutes or 30)*60
  return self
end

--- Queue a survivor for pickup, e.g. from an own script. Survivors within 300 m of a waiting pickup join it.
-- Starts the rescue right away if the helo is on station, otherwise the pickup waits for the (relief) helo.
-- @param #RESCUEHELO self
-- @param Core.Point#COORDINATE coordinate Position of the survivor.
-- @param #string name (Optional) Name of the survivor. Default "unknown".
-- @param #number tejected (Optional) Mission time (timer.getAbsTime) of the ejection. Default now.
-- @return #RESCUEHELO self
function RESCUEHELO:AddSurvivor(coordinate, name, tejected)
  -- Fix: new.
  self:_AddPickup(coordinate, name, tejected)
  if self:is("Running") then
    -- Fix: was immediate, so a second survivor added at the same time joined the pickup after the "man in the water" call
    -- (DCS test: "man" for two). Now 1 s later; survivors added together are in the pickup before the call.
    self:__Rescue(1)
  end
  return self
end

--- Activate rescue option. Crashed and ejected pilots will be rescued.
-- @param #RESCUEHELO self
-- @return #RESCUEHELO self
function RESCUEHELO:SetRescueOn()
  self.rescueon=true
  return self
end

--- Deactivate rescue option.
-- @param #RESCUEHELO self
-- @return #RESCUEHELO self
function RESCUEHELO:SetRescueOff()
  self.rescueon=false
  return self
end

--- Stop (slow) the carrier during rescue operations. **Not implemented yet**: will be done via the AIRBOSS link
-- (see @{#RESCUEHELO.SetAirboss}), because AIRBOSS steers the carrier. The setting is stored.
-- @param #RESCUEHELO self
-- @return #RESCUEHELO self
function RESCUEHELO:SetRescueStopBoatOn()
  self.rescuestopboat=true
  return self
end

--- Do not stop the carrier during rescue operations (default).
-- @param #RESCUEHELO self
-- @return #RESCUEHELO self
function RESCUEHELO:SetRescueStopBoatOff()
  self.rescuestopboat=false
  return self
end

--- Link this rescue helo with the AIRBOSS of its carrier. The link is bidirectional: the AIRBOSS also gets a reference
-- to this RESCUEHELO (see @{Ops.Airboss#AIRBOSS.SetRescueHelo}).
-- @param #RESCUEHELO self
-- @param Ops.Airboss#AIRBOSS airboss The AIRBOSS object.
-- @return #RESCUEHELO self
function RESCUEHELO:SetAirboss(airboss)
  self.airboss=airboss
  if airboss and airboss.rescuehelo~=self and airboss.SetRescueHelo then
    airboss:SetRescueHelo(self)
  end
  if airboss and airboss.carrier and airboss.carrier:GetName()~=self.carrier:GetName() then
    self:E(self.lid..string.format("WARNING: AIRBOSS carrier %s differs from rescue helo carrier %s!", airboss.carrier:GetName(), self.carrier:GetName()))
  end
  return self
end

--- Get the AIRBOSS linked with this rescue helo.
-- @param #RESCUEHELO self
-- @return Ops.Airboss#AIRBOSS The AIRBOSS object or nil.
function RESCUEHELO:GetAirboss()
  return self.airboss
end

--- Activate radio chatter between helo and tower (default). Needs a linked AIRBOSS with SRS enabled.
-- @param #RESCUEHELO self
-- @return #RESCUEHELO self
function RESCUEHELO:SetChatterOn()
  self.chatter=true
  return self
end

--- Deactivate radio chatter.
-- @param #RESCUEHELO self
-- @return #RESCUEHELO self
function RESCUEHELO:SetChatterOff()
  self.chatter=false
  return self
end

--- Set the voice callsign of the helo.
-- @param #RESCUEHELO self
-- @param #string callsign Callsign, e.g. "Angel" (default). If `nil`, the callsign of the helo group in the ME is used.
-- @return #RESCUEHELO self
function RESCUEHELO:SetCallsign(callsign)
  self.callsign=callsign
  return self
end

--- Set the voice callsign of the tower.
-- @param #RESCUEHELO self
-- @param #string callsign Callsign. Default "Tower".
-- @return #RESCUEHELO self
function RESCUEHELO:SetTowerCallsign(callsign)
  self.towercallsign=callsign or "Tower"
  return self
end

--- Set the voice callsign of CATCC (carrier air traffic control center). The helo talks to CATCC on the AIRBOSS Marshal
-- frequency for the Case III radio checks.
-- @param #RESCUEHELO self
-- @param #string callsign Callsign. Default "Marshal".
-- @return #RESCUEHELO self
function RESCUEHELO:SetCATCCCallsign(callsign)
  self.catcccallsign=callsign or "Marshal"
  return self
end

--- Set the interval of the radio checks with CATCC during Case III recoveries (CV NATOPS: every 20 minutes).
-- @param #RESCUEHELO self
-- @param #number minutes (Optional) Interval in minutes. Default 20. Use 0 to switch the radio checks off.
-- @return #RESCUEHELO self
function RESCUEHELO:SetRadioCheckInterval(minutes)
  self.radiocheck=(minutes or 20)*60
  return self
end

--- Pause the AIRBOSS recovery during a sea rescue. Needs a linked AIRBOSS.
-- The recovery is paused when the helo leaves for a pickup and unpaused when a helo reports on station again.
-- @param #RESCUEHELO self
-- @param #boolean switch (Optional) If `false`, switch off. Default on.
-- @return #RESCUEHELO self
function RESCUEHELO:SetRescueRecoveryPause(switch)
  -- Fix: new.
  self.rescuerecoverypause=switch~=false
  return self
end

--- Switch the carrier lights on during a sea rescue at dusk, night or dawn (30 min before sunset to 30 min after sunrise).
-- When a helo reports on station again, the lights are set back. DCS gives no way to read the previous mode, so it is
-- set to `ModeAfter` (default AUTO). Works without AIRBOSS. Only carriers with illumination modes (e.g. Supercarrier) react.
-- @param #RESCUEHELO self
-- @param #number Mode (Optional) Illumination mode during the rescue: -2 OFF, -1 AUTO, 0 NAVIGATION, 1 AC LAUNCH,
-- 2 AC RECOVERY (default). `false` switches the option off.
-- @param #number ModeAfter (Optional) Mode after the rescue. Default -1 (AUTO).
-- @return #RESCUEHELO self
function RESCUEHELO:SetRescueCarrierLights(Mode, ModeAfter)
  -- Fix: new.
  if Mode==false then
    self.rescuelights=nil
  else
    self.rescuelights=Mode or 2
  end
  self.rescuelightsoff=ModeAfter or -1
  return self
end

--- Time a helo may spend in the landing pattern of the carrier before it is treated as landed. The DCS AI helo does not land on
-- a carrier at night: it circles and finally diverts to an airfield. After this time a helo on its way home hoists its survivors
-- to the deck and is despawned, as if it had landed. A fresh helo spawns on deck as usual.
-- @param #RESCUEHELO self
-- @param #number Seconds (Optional) Time in seconds. Default 300. `0` or `false` switches the deck transfer off.
-- @return #RESCUEHELO self
function RESCUEHELO:SetDeckTransferTime(Seconds)
  -- Fix: new.
  if Seconds==false then
    self.decktransfer=0
  else
    self.decktransfer=Seconds or 300
  end
  return self
end

--- Stop the carrier during a sea rescue. Needs a linked AIRBOSS.
-- The carrier stops when the helo leaves for a pickup. When a helo reports on station again, it continues into the wind
-- (recovery window still open) or resumes its route.
-- @param #RESCUEHELO self
-- @param #boolean switch (Optional) If `false`, switch off. Default on.
-- @return #RESCUEHELO self
function RESCUEHELO:SetRescueCarrierStop(switch)
  -- Fix: new.
  self.rescuecarrierstop=switch~=false
  return self
end

--- Set the voice of the helo crew. The tower speaks with the AIRBOSS voice.
-- @param #RESCUEHELO self
-- @param #string gender (Optional) "male" or "female". Default "female" (to tell helo and tower apart).
-- @param #string culture (Optional) Default "en-US".
-- @param #string voice (Optional) Voice name, only used with Google TTS. MS TTS uses gender and culture only.
-- @return #RESCUEHELO self
function RESCUEHELO:SetChatterVoice(gender, culture, voice)
  self.chattervoice={gender=gender or "female", culture=culture or "en-US", voice=voice}
  return self
end

--- Set takeoff type.
-- @param #RESCUEHELO self
-- @param #number takeofftype Takeoff type. Default SPAWN.Takeoff.Hot.
-- @return #RESCUEHELO self
function RESCUEHELO:SetTakeoff(takeofftype)
  self.takeoff=takeofftype or SPAWN.Takeoff.Hot
  return self
end

--- Set takeoff with engines running (hot).
-- @param #RESCUEHELO self
-- @return #RESCUEHELO self
function RESCUEHELO:SetTakeoffHot()
  self:SetTakeoff(SPAWN.Takeoff.Hot)
  return self
end

--- Set takeoff with engines off (cold).
-- @param #RESCUEHELO self
-- @return #RESCUEHELO self
function RESCUEHELO:SetTakeoffCold()
  self:SetTakeoff(SPAWN.Takeoff.Cold)
  return self
end

--- Set takeoff in air near the carrier.
-- @param #RESCUEHELO self
-- @return #RESCUEHELO self
function RESCUEHELO:SetTakeoffAir()
  self:SetTakeoff(SPAWN.Takeoff.Air)
  return self
end

--- Set altitude of helo above the carrier.
-- @param #RESCUEHELO self
-- @param #number alt Altitude in meters. Default 70 m.
-- @return #RESCUEHELO self
function RESCUEHELO:SetAltitude(alt)
  self.altitude=alt or 70
  return self
end

--- Set offset behind the carrier.
-- @param #RESCUEHELO self
-- @param #number distance Distance in meters behind the carrier. Default 200 m.
-- @return #RESCUEHELO self
function RESCUEHELO:SetOffsetX(distance)
  self.offsetX=distance or 200
  return self
end

--- Set offset to starboard.
-- @param #RESCUEHELO self
-- @param #number distance Distance in meters to starboard. Default 240 m.
-- @return #RESCUEHELO self
function RESCUEHELO:SetOffsetZ(distance)
  self.offsetZ=distance or 240
  return self
end

--- Preset: close plane guard station, 200 m astern, 240 m to starboard, 70 m above the carrier (default).
-- @param #RESCUEHELO self
-- @return #RESCUEHELO self
function RESCUEHELO:SetStationClose()
  self:_ApplyStation(self:_ResolveStation("close"))
  return self
end

--- Preset: starboard Delta (CV NATOPS helicopter holding), 1 NM abeam to starboard at 300 ft.
-- The DCS Follow task holds a fixed point, so the helo keeps station at the center of the Delta.
-- @param #RESCUEHELO self
-- @param #number distance (Optional) Distance abeam to starboard in NM. Default 1 NM.
-- @param #number altitude (Optional) Altitude in feet. Default 300 ft.
-- @return #RESCUEHELO self
function RESCUEHELO:SetStationDelta(distance, altitude)
  self:_ApplyStation({offsetX=0, offsetZ=UTILS.NMToMeters(distance or 1), altitude=UTILS.FeetToMeters(altitude or 300), name="starboard delta"})
  return self
end

--- Set the station per recovery case. Needs a linked AIRBOSS (@{#RESCUEHELO.SetAirboss}), which reports case changes.
-- On a case change, a new plane guard mission with the new station is added to the flight group and the old one is cancelled.
-- Cases without a station keep the current one. Relief helos start with the station of the current case.
-- @param #RESCUEHELO self
-- @param #string case1 Station in Case I: "close", "delta" or a table `{offsetX=, offsetZ=, altitude=, name=}` (meters).
-- @param #string case2 Station in Case II (same format).
-- @param #string case3 Station in Case III (same format).
-- @return #RESCUEHELO self
-- @usage
--    -- Close in Case I and II, starboard Delta in Case III (night/IMC).
--    RescueheloStennis:SetStationByCase("close", "close", "delta")
function RESCUEHELO:SetStationByCase(case1, case2, case3)
  self.stationbycase={[1]=case1, [2]=case2, [3]=case3}
  return self
end

--- Enable respawning of a relief helo after landing or loss.
-- @param #RESCUEHELO self
-- @return #RESCUEHELO self
function RESCUEHELO:SetRespawnOn()
  self.respawn=true
  return self
end

--- Disable respawning.
-- @param #RESCUEHELO self
-- @return #RESCUEHELO self
function RESCUEHELO:SetRespawnOff()
  self.respawn=false
  return self
end

--- Set respawning on or off.
-- @param #RESCUEHELO self
-- @param #boolean switch If true (or nil), respawning is enabled. If false, respawning is disabled.
-- @return #RESCUEHELO self
function RESCUEHELO:SetRespawnOnOff(switch)
  self.respawn=(switch==nil or switch==true)
  return self
end

--- Respawn helos in air (after landing or loss) at the plane guard station, 30 m above station altitude.
-- The initial helo still uses the takeoff type set by the user. The relief helo at low fuel always starts from the deck;
-- if there is no free spot, it starts in the air near the carrier (SPAWN emergency air start).
-- @param #RESCUEHELO self
-- @return #RESCUEHELO self
function RESCUEHELO:SetRespawnInAir()
  self.respawninair=true
  return self
end

--- Set modex (tail number) of the helo.
-- @param #RESCUEHELO self
-- @param #number modex Tail number.
-- @return #RESCUEHELO self
function RESCUEHELO:SetModex(modex)
  self.modex=modex
  return self
end

--- **[DEPRECATED]** The helo is no longer steered by FORMATION, so there is no follow interval. No effect.
-- @param #RESCUEHELO self
-- @param #number dt Time interval in seconds (ignored).
-- @return #RESCUEHELO self
function RESCUEHELO:SetFollowTimeInterval(dt)
  self:T(self.lid.."SetFollowTimeInterval() is deprecated and has no effect (DCS Follow task).")
  return self
end

--- Use an uncontrolled aircraft already present in the mission rather than spawning a new helo as initial rescue helo.
-- This can be useful when interfaced with, e.g., a warehouse.
-- The group name is the one specified in the @{#RESCUEHELO.New} function.
-- @param #RESCUEHELO self
-- @return #RESCUEHELO self
function RESCUEHELO:SetUseUncontrolledAircraft()
  self.uncontrolledac=true
  return self
end

--- Activate debug mode. Display debug messages on screen.
-- @param #RESCUEHELO self
-- @return #RESCUEHELO self
function RESCUEHELO:SetDebugModeON()
  self.Debug=true
  return self
end

--- Deactivate debug mode.
-- @param #RESCUEHELO self
-- @return #RESCUEHELO self
function RESCUEHELO:SetDebugModeOFF()
  self.Debug=false
  return self
end

--- Check if helo is returning to base.
-- @param #RESCUEHELO self
-- @return #boolean If true, helo is returning to base.
function RESCUEHELO:IsReturning()
  return self:is("Returning")
end

--- Check if helo is operating.
-- @param #RESCUEHELO self
-- @return #boolean If true, helo is operating.
function RESCUEHELO:IsRunning()
  return self:is("Running")
end

--- Check if helo is on a rescue mission.
-- @param #RESCUEHELO self
-- @return #boolean If true, helo is rescuing somebody.
function RESCUEHELO:IsRescuing()
  return self:is("Rescuing")
end

--- Check if FSM is stopped.
-- @param #RESCUEHELO self
-- @return #boolean If true, FSM is stopped.
function RESCUEHELO:IsStopped()
  return self:is("Stopped")
end

--- Alias of helo spawn group.
-- @param #RESCUEHELO self
-- @return #string Alias of the helo.
function RESCUEHELO:GetAlias()
  return self.alias
end

--- Get unit name of the spawned helo.
-- @param #RESCUEHELO self
-- @return #string Name of the helo unit or nil if it does not exist.
function RESCUEHELO:GetUnitName()
  local unit=self.helo and self.helo:GetUnit(1)
  if unit then
    return unit:GetName()
  end
  return nil
end

--- Get the FLIGHTGROUP of the current helo.
-- @param #RESCUEHELO self
-- @return Ops.FlightGroup#FLIGHTGROUP The flight group or nil.
function RESCUEHELO:GetFlightGroup()
  return self.flightgroup
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- FSM states
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- On after Start event. Spawns the helo and assigns the plane guard mission.
-- @param #RESCUEHELO self
-- @param #string From From state.
-- @param #string Event Event.
-- @param #string To To state.
function RESCUEHELO:onafterStart(From, Event, To)

  self:I(self.lid..string.format("Starting Rescue Helo v%s for carrier unit %s of type %s.", RESCUEHELO.version, self.carrier:GetName(), self.carriertype))

  -- DCS Follow forms up on the lead unit of the carrier's group.
  local lead=self.carrier:GetGroup():GetUnit(1)
  if lead and lead:GetName()~=self.carrier:GetName() then
    self:E(self.lid..string.format("WARNING: Carrier %s is not the lead unit of its group (lead is %s). The helo will form up on %s!",
      self.carrier:GetName(), lead:GetName(), lead:GetName()))
  end

  -- Fix: new. Sea rescue: ejections and pilot landings (OnEventEjection, OnEventLandingAfterEjection). rescueon is checked there.
  self:HandleEvent(EVENTS.Ejection)
  self:HandleEvent(EVENTS.LandingAfterEjection)

  -- Spawn first helo.
  self:_SpawnHelo(true)

  -- Status updates.
  self:__Status(30)
end

--- On after Status event. Spawns a relief helo if the current one is gone.
-- @param #RESCUEHELO self
-- @param #string From From state.
-- @param #string Event Event.
-- @param #string To To state.
function RESCUEHELO:onafterStatus(From, Event, To)

  local fg=self.flightgroup

  -- Debug info.
  if self.Debug or self.verbose then
    local text=string.format("State %s | helo %s | flightgroup state %s | mission %s",
      self:GetState(), tostring(self:GetUnitName()), fg and fg:GetState() or "none", self.mission and self.mission:GetState() or "none")
    self:I(self.lid..text)
    if self.Debug then MESSAGE:New(text, 25, "DEBUG"):ToAll() end
  end

  -- On station call: mission executing, airborne, close to the station point.
  if fg and fg:IsAlive() and fg:IsAirborne() and not self.onstationcalled and self.mission and self.mission:IsExecuting() then
    local unit=self.helo and self.helo:GetUnit(1)
    if unit and unit:IsAlive() then
      -- Fix: only the distance to the carrier was checked (< station distance + 400 m). The mission waypoint is at the carrier,
      -- so the call came as soon as the mission was executing, still above the carrier at transit altitude.
      -- Now the helo must be within 150 m of the station point and within 30 m of the station altitude.
      local stationcoord=self:_GetStationCoordinate()
      local dist=unit:GetCoordinate():Get2DDistance(stationcoord)
      local dalt=math.abs(unit:GetAltitude()-self.altitude)
      if dist<150 and dalt<30 then
        self.onstationcalled=true
        self:_RadioExchange(string.format("on station, %s.", self.stationname or "plane guard"), "roger.")
        -- Fix: new. Plane guard back: continue recovery / carrier after a sea rescue.
        self:_CarrierOpsContinue()
      end
    end
  end

  -- Fix: new. Sea rescue housekeeping.
  self:_RescueStatus()

  -- Fix: new. Helos that appeared after their deck spawn was given up.
  self:_RemoveLateSpawns()

  -- Fix: new. Helos that cannot land on the carrier.
  self:_LandingWatch()

  -- Relief lost before takeoff (or never launched, e.g. no free deck spot): try again while the old helo is still on station.
  if self.relief and not self.relief:IsAlive() then
    -- Fix: a relief that was never born (deck spawn failed) was simply dropped and spawned again on deck every 30 s,
    -- leaving a FLIGHTGROUP in InUtero each time. Now it is stopped and the next spawn is in the air.
    self:_SpawnFailed(self.relief)
    self.relief=nil
    self.reliefmission=nil
  end
  -- Handover postponed (rescue was in progress when the relief got airborne): complete it once possible.
  if self.relief and self.relief:IsAlive() and self.relief:IsAirborne() then
    self:_Handover()
  end
  -- AIRBOSS recovery: plane guard report, Case III radio checks.
  self:_RecoveryStatus()
  if self.reliefneeded and not self.relief and fg and fg:IsAlive() and (self:is("Running") or self:is("Rescuing")) and not fg:IsInbound()
    and not self:_ReliefHold() then
    if self.reliefheld then
      self.reliefheld=false
      self:_RadioExchange("relief launching.", "roger.")
    end
    self:_SpawnHelo(false, nil, true)
  end

  -- Helo gone (despawned after landing, crashed, destroyed) and not yet replaced.
  -- Not while a relief is alive (e.g. on deck): it takes over when airborne.
  if (not fg or fg:IsDead() or not fg:IsAlive()) and (self.respawn or self.relaunch) and not self.respawnPending and not self:IsStopped()
    and not (self.relief and self.relief:IsAlive()) then
    self:T(self.lid.."No rescue helo alive. Spawning relief helo.")
    -- Fix: same for a helo that was never born (deck spawn failed): stop it, air start.
    self:_SpawnFailed(fg)
    self:_SpawnHelo(false)
  end

  if not self:IsStopped() then
    self:__Status(-30)
  end
end

--- On after RTB event. Sends the helo to its home base.
-- @param #RESCUEHELO self
-- @param #string From From state.
-- @param #string Event Event.
-- @param #string To To state.
-- @param Wrapper.Airbase#AIRBASE airbase The airbase to return to. Default is the home base.
function RESCUEHELO:onafterRTB(From, Event, To, airbase)
  airbase=airbase or self.airbase
  self:T(self.lid..string.format("Helo returning to %s", airbase and airbase:GetName() or "unknown"))

  -- Fix: new. A pickup not yet hoisted goes back to the queue for the relief helo. Stop the hoist and the rescue mission.
  self:_RequeuePickup()
  if self.rescuemission and not self.rescuemission:IsOver() then
    self.rescuemission:Cancel()
  end

  if self.flightgroup and self.flightgroup:IsAlive() and not self.flightgroup:IsInbound() then
    self.flightgroup:RTB(airbase)
  end

  -- Fix: the call was always "low state". With survivors aboard the helo returns to deliver them.
  if #self.aboard>0 then
    self:_RadioExchange(#self.aboard>1 and "survivors aboard, request charlie." or "survivor aboard, request charlie.", "charlie.")
  else
    -- Fix: said "Relief on deck." although the relief only launches after this helo has landed. Now "relief to follow".
    self:_RadioExchange(self.respawn and "low state, request charlie, relief to follow." or "low state, request charlie.", "charlie.")
  end
end

--- On after Returned event. Helo has landed; a relief helo is spawned if respawn is on.
-- @param #RESCUEHELO self
-- @param #string From From state.
-- @param #string Event Event.
-- @param #string To To state.
-- @param Wrapper.Airbase#AIRBASE airbase The airbase the helo has landed.
function RESCUEHELO:onafterReturned(From, Event, To, airbase)
  self:T(self.lid..string.format("Helo landed at %s.", airbase and airbase:GetName() or "unknown"))

  -- Fix: new. Survivors delivered. A fresh helo relaunches in any case (also if respawn is off), as the helo only landed to deliver.
  local delivered=#self.aboard>0
  -- Fix: new. Deck transfer (helo could not land, see _LandingWatch): survivors hoisted to the deck, no "on deck" call.
  local transfer=self.decktransferred
  self.decktransferred=nil
  if delivered then
    if transfer then
      self:_RadioExchange(#self.aboard>1 and "unable to land, survivors hoisted to the deck." or "unable to land, survivor hoisted to the deck.", "copy.")
    else
      self:_RadioExchange(#self.aboard>1 and "on deck, survivors delivered." or "on deck, survivor delivered.", nil)
    end
    self.aboard={}
  elseif not transfer then
    self:_RadioExchange("on deck.", nil)
  end

  -- Relief helo: the landed one is despawned by the FLIGHTGROUP (SetDespawnAfterLanding). Status spawns the relief,
  -- but trigger it right away to keep the gap short.
  -- Relief already airborne (handover was postponed because of survivors aboard): it takes over now.
  if self.relief then
    self:_Handover()
    self:Run()
    return
  end

  if self.respawn or delivered then
    -- Relaunch flag: if the spawn fails (e.g. no free deck spot), the status update retries also with respawn off.
    self.relaunch=true
    self:_SpawnHelo(false, 5)
  end
end

--- On after Stop event. Cancels the plane guard mission and stops status updates.
-- @param #RESCUEHELO self
-- @param #string From From state.
-- @param #string Event Event.
-- @param #string To To state.
function RESCUEHELO:onafterStop(From, Event, To)
  if self.mission and not self.mission:IsOver() then
    self.mission:Cancel()
  end
  if self.reliefmission and not self.reliefmission:IsOver() then
    self.reliefmission:Cancel()
  end
  self.relief=nil
  self.reliefneeded=false
  self.reliefheld=false
  -- Fix: new. Stop the sea rescue: events, hoist timer, rescue mission.
  self:UnHandleEvent(EVENTS.Ejection)
  self:UnHandleEvent(EVENTS.LandingAfterEjection)
  if self.hoisttimer then
    self.hoisttimer:Stop()
    self.hoisttimer=nil
  end
  if self.rescuemission and not self.rescuemission:IsOver() then
    self.rescuemission:Cancel()
  end
  -- Fix: new. Do not leave the AIRBOSS recovery paused or the carrier stopped.
  self:_CarrierOpsContinue()
  self:I(self.lid.."Stopped.")
end

--- On after Rescue event. Starts the next pickup from the queue with an urgent rescue mission.
-- @param #RESCUEHELO self
-- @param #string From From state.
-- @param #string Event Event.
-- @param #string To To state.
-- @param Core.Point#COORDINATE RescueCoord (Optional) Queue a pickup at this coordinate first.
function RESCUEHELO:onafterRescue(From, Event, To, RescueCoord)

  -- Fix: new. v1 orbited over the crash site via ControlledTask/DoScript. Now an urgent rescue mission per pickup; it cancels
  -- the plane guard mission (OPSGROUP urgent mechanism). After the hoist the helo delivers the survivors (RTB) or flies the next pickup.
  if RescueCoord then
    self:_AddPickup(RescueCoord)
  end

  -- One pickup at a time. The next one starts after the hoist.
  if self.pickup then return end

  -- No helo able to fly the pickup: wait for the relief helo (status check).
  local fg=self.flightgroup
  if not (fg and fg:IsAlive()) or fg:IsInbound() then return end

  local pickup=table.remove(self.pickups, 1)
  if not pickup then
    -- Nothing (left) to do.
    if self:is("Rescuing") and #self.aboard==0 then
      self:Run()
    end
    return
  end
  self.pickup=pickup

  -- Slow orbit (rescue hover speed, default 5 kts) at 20 m over the survivor, like v1. The OPSGROUP HOVER task did not hold the helo:
  -- it only sets the speed to ~0 and the helo flew on along its route (DCS test: several km away during the "hoist").
  -- Mission waypoint exactly at the survivor at 200 ft (copy: AUFTRAG sets its altitude). Transit at 120 kts to an ingress point
  -- 1 km before the survivor, the final leg at 30 kts.
  -- Fix: a survivor right next to the carrier (DCS: a pilot landing on deck slides off into the water) had the 20 m orbit
  -- at the hull, very close to deck and island (DCS test). Now the orbit center is moved out to 300 m from the carrier,
  -- in the direction of the survivor (abeam if he is right below). The hoist is simulated anyway.
  local orbitcoord=COORDINATE:NewFromVec2(pickup.coord:GetVec2())
  local carriercoord=self.carrier:GetCoordinate()
  local dcarrier=carriercoord:Get2DDistance(orbitcoord)
  if dcarrier<300 then
    local brg=dcarrier>20 and carriercoord:HeadingTo(orbitcoord) or (self.carrier:GetHeading()+90)
    orbitcoord=COORDINATE:NewFromVec2(carriercoord:Translate(300, brg):GetVec2())
    self:T(self.lid..string.format("Survivor %.0f m from the carrier: orbit 300 m out, bearing %03d.", dcarrier, brg%360))
  end
  local mission=AUFTRAG:NewORBIT_CIRCLE(orbitcoord, UTILS.MetersToFeet(20), UTILS.MpsToKnots(self.rescuespeed))
  mission:SetMissionWaypointCoord(COORDINATE:NewFromVec2(orbitcoord:GetVec2()))
  mission:SetMissionAltitude(200)
  mission:SetMissionSpeed(30)
  mission:SetDuration(self.rescueduration)
  mission.categories={AUFTRAG.Category.HELICOPTER}
  local unit=self.helo and self.helo:GetUnit(1)
  local helocoord=unit and unit:IsAlive() and unit:GetCoordinate() or nil
  if helocoord and helocoord:Get2DDistance(orbitcoord)>1500 then
    local ingress=orbitcoord:Translate(1000, orbitcoord:HeadingTo(helocoord))
    mission:SetMissionIngressCoord(COORDINATE:NewFromVec2(ingress:GetVec2()), 200, 120)
  end
  mission:SetPriority(1, true)

  -- Hoist starts when the helo is at the survivor (mission executing). A mission that ends before the hoist is complete
  -- (cancelled, e.g. by an RTB) puts the pickup back into the queue.
  local rescuehelo=self
  function mission:OnAfterExecuting(From, Event, To)
    rescuehelo:_OnHoverStart()
  end
  function mission:OnAfterDone(From, Event, To)
    rescuehelo:_OnHoverEnd()
  end

  self.rescuemission=mission
  fg:AddMission(mission)

  -- Radio: man in the water, position from the carrier (magnetic bearing if AIRBOSS is linked).
  local cc=self.carrier:GetCoordinate()
  local brg=cc:HeadingTo(pickup.coord)
  if self.airboss and self.airboss.magvar then
    brg=brg-self.airboss.magvar
  end
  brg=UTILS.Round(brg%360, 0)
  if brg==0 then brg=360 end
  local dist=UTILS.MetersToNM(cc:Get2DDistance(pickup.coord))
  local where=dist<0.5 and "close aboard" or string.format("bearing %03d, %d miles", brg, math.max(1, UTILS.Round(dist, 0)))
  -- Once per pickup and helo (not again after an interrupted hoist; again for a relief helo taking over).
  local heloname=self.helo and self.helo:GetName() or ""
  if pickup.calledby~=heloname then
    pickup.calledby=heloname
    self:_RadioExchange(string.format("%s in the water, %s, proceeding.", #pickup.survivors>1 and "men" or "man", where), "roger, keep me advised.")
  end

  -- Mark the spot (refreshed in the status update).
  pickup.coord:SmokeOrange()
  pickup.tsmoke=timer.getAbsTime()

  self:I(self.lid..string.format("Rescue: pickup of %d survivor(s) at %s, distance %.1f NM.", #pickup.survivors,
    pickup.coord:ToStringLLDDM(), UTILS.MetersToNM(pickup.coord:Get2DDistance(self.carrier:GetCoordinate()))))

  -- Fix: new. Plane guard is away: pause the recovery / stop the carrier (if set).
  self:_CarrierOpsHalt()
end

--- On after Run event. Back on station after a rescue without survivors aboard (e.g. all pickups timed out).
-- @param #RESCUEHELO self
-- @param #string From From state.
-- @param #string Event Event.
-- @param #string To To state.
function RESCUEHELO:onafterRun(From, Event, To)
  -- Fix: new. The urgent rescue mission cancelled the plane guard mission, so a new one is needed (only if it is over).
  local fg=self.flightgroup
  if From=="Rescuing" and fg and fg:IsAlive() and not fg:IsInbound() and (not self.mission or self.mission:IsOver()) then
    self.mission=self:_NewStationMission()
    fg:AddMission(self.mission)
    self.onstationcalled=false
  end
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Private functions
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Check a helo that is not alive: if it was never born (deck spawn failed), stop its FLIGHTGROUP and switch the next
-- spawns to air start for 5 min.
-- @param #RESCUEHELO self
-- @param Ops.FlightGroup#FLIGHTGROUP fg The flight group.
function RESCUEHELO:_SpawnFailed(fg)
  -- Fix: new. SPAWN:SpawnAtAirbase returns a group also if the spot is occupied, but DCS never creates it.
  if fg and fg:IsInUtero() and not fg:IsAlive() then
    self:E(self.lid..string.format("WARNING: %s was never born (deck spot occupied?). Next spawns in the air.", fg:GetName()))
    self.tdeckfail=timer.getAbsTime()
    -- DCS can still create the group later, when a deck spot gets free (DCS test): the status update removes it then.
    self.failedspawns=self.failedspawns or {}
    self.failedspawns[fg:GetName()]=timer.getAbsTime()
    fg:Stop()
  end
end

--- Remove helos that were given up as never born but appeared later (DCS spawned them when a deck spot got free).
-- @param #RESCUEHELO self
function RESCUEHELO:_RemoveLateSpawns()
  -- Fix: new. Without a FLIGHTGROUP such a helo flew its template route as a stray AI.
  if not self.failedspawns then return end
  local now=timer.getAbsTime()
  for name,t in pairs(self.failedspawns) do
    local group=GROUP:FindByName(name)
    if group and group:IsAlive() then
      self:I(self.lid..string.format("Helo %s was born after it was given up: removed.", name))
      group:Destroy(false)
      self.failedspawns[name]=nil
    elseif now-t>1800 then
      self.failedspawns[name]=nil
    end
  end
end

--- Helos on the way home that cannot land on the carrier: deck transfer by hoist, then despawn.
-- @param #RESCUEHELO self
function RESCUEHELO:_LandingWatch()
  -- Fix: new. DCS test: at night the AI helo did not land on the carrier (moving or stopped, Stennis or Supercarrier, any deck
  -- lights). It circled the carrier for 15 min and then diverted to the next airfield, also a relieved helo without survivors.
  -- Now a helo in the landing pattern near the carrier for longer than the deck transfer time hoists the survivors to the deck
  -- and is despawned, as if it had landed.
  if not self.flightgroups or not self.decktransfer or self.decktransfer<=0 then return end
  local now=timer.getAbsTime()
  self.landwatch=self.landwatch or {}
  for name,fg in pairs(self.flightgroups) do
    if not fg:IsAlive() or fg:IsStopped() then
      self.flightgroups[name]=nil
      self.landwatch[name]=nil
    else
      -- The station helo while returning, or a relieved helo on its way home.
      local onstation=fg==self.flightgroup
      local homebound=(onstation and self:is("Returning")) or (not onstation and fg~=self.relief)
      local unit=fg:GetGroup() and fg:GetGroup():GetUnit(1)
      local near=unit and unit:IsAlive() and unit:GetCoordinate():Get2DDistance(self.carrier:GetCoordinate())<10000
      -- In the air by the unit: FLIGHTGROUP:IsAirborne() is only the FSM state Airborne/Cruising, never true while Holding/Landing.
      if homebound and near and unit:InAir(true) and (fg:IsHolding() or fg:IsLanding()) then
        self.landwatch[name]=self.landwatch[name] or now
        local dt=now-self.landwatch[name]
        if dt>self.decktransfer then
          self:I(self.lid..string.format("%s did not land within %d sec: deck transfer, despawned.", name, dt))
          self.flightgroups[name]=nil
          self.landwatch[name]=nil
          -- Despawn first, so that the handover in onafterReturned does not send it home again.
          fg:Despawn()
          if onstation then
            self.decktransferred=true
            self:Returned(self.airbase)
          end
        end
      else
        self.landwatch[name]=nil
      end
    end
  end
end

--- Spawn a helo (or take over an alive/uncontrolled group) and give it the plane guard mission as FLIGHTGROUP.
-- @param #RESCUEHELO self
-- @param #boolean initial If true, this is the first helo (uncontrolled/alive group and initial takeoff type apply).
-- @param #number delay (Optional) Delay in seconds.
-- @param #boolean relief (Optional) If true, this is the relief for the helo on station. It takes over when airborne.
function RESCUEHELO:_SpawnHelo(initial, delay, relief)

  if delay and delay>0 then
    self.respawnPending=true
    TIMER:New(function() self.respawnPending=false; self:_SpawnHelo(initial, nil, relief) end):Start(delay)
    return
  end

  -- Already a helo on the job? (A relief is spawned while the old helo is still on station.)
  if relief then
    if self.relief and self.relief:IsAlive() then
      return
    end
  elseif self.flightgroup and self.flightgroup:IsAlive() and not self.flightgroup:IsLanded() and not self.flightgroup:IsArrived() then
    self:T(self.lid.."Helo still alive, no spawn needed.")
    return
  end

  local helo=nil --Wrapper.Group#GROUP
  -- Fix: new. Takeoff type actually used, for the log (it showed the configured type, also for an air start).
  local takeoffname="existing group"

  -- Initial helo: use an alive group of that name or an uncontrolled one.
  local existing=initial and GROUP:FindByName(self.helogroupname) or nil
  if existing and existing:IsAlive() then
    helo=existing
    if self.uncontrolledac then
      self:T(self.lid.."Using uncontrolled group "..existing:GetName())
    else
      self:T(self.lid.."Using alive group "..existing:GetName())
    end
  else

    -- Spawn object with alias, so multiple RESCUEHELO objects can use the same template.
    if not self.spawner then
      self.spawner=SPAWN:NewWithAlias(self.helogroupname, self.alias)
    end
    if self.modex then
      self.spawner:InitModex(self.modex)
    end

    -- Takeoff type: the relief always from the deck (hot if air was set), other respawns optionally in air.
    local takeoff=self.takeoff
    if relief then
      if takeoff==SPAWN.Takeoff.Air then
        takeoff=SPAWN.Takeoff.Hot
      end
    elseif not initial and self.respawninair then
      takeoff=SPAWN.Takeoff.Air
    end
    -- Fix: new. A deck spawn failed recently (spots occupied, SPAWN placed the helo anyway and DCS never created it): air start.
    if takeoff~=SPAWN.Takeoff.Air and self.tdeckfail and timer.getAbsTime()-self.tdeckfail<300 then
      takeoff=SPAWN.Takeoff.Air
    end
    takeoffname=({"air", "runway", "hot", "cold"})[takeoff] or tostring(takeoff)

    if takeoff==SPAWN.Takeoff.Air then
      -- Fix: v1 spawned 0.2 NM ahead of the bow at 100 m, right into the carrier's path. Now at the station point, 30 m above
      -- station altitude (min 100 m, the helo drops a bit after spawn), heading of the carrier: no transit needed.
      local hdg=self.carrier:GetHeading()
      local coord=self:_GetStationCoordinate()
      -- Fix: a relief in the air spawned exactly on the helo on station. Now 300 m further out to starboard.
      if relief then
        coord=coord:Translate(300, hdg+90)
      end
      coord.y=math.max(100, self.altitude+30)
      self.spawner:InitHeading(hdg)
      helo=self.spawner:SpawnFromCoordinate(coord)
    else
      -- No free deck spot: emergency air start near the carrier (SPAWN).
      helo=self.spawner:SpawnAtAirbase(self.airbase, takeoff, nil, AIRBASE.TerminalType.HelicopterUsable, true)
    end
  end

  if not helo then
    self:E(self.lid.."ERROR: Could not spawn rescue helo! Template "..tostring(self.helogroupname)..". Retry with the next status update.")
    return
  end

  self.relaunch=false
  self.nspawned=self.nspawned+1
  self.airbornecalled=self.airbornecalled or {}

  -- FLIGHTGROUP.
  local fg=FLIGHTGROUP:New(helo)
  -- Fix: new. All helos of this RESCUEHELO, for the landing watch (helos that cannot land on the carrier).
  self.flightgroups=self.flightgroups or {}
  self.flightgroups[helo:GetName()]=fg
  fg:SetHomebase(self.airbase)
  fg:SetDestinationbase(self.airbase)
  -- Fuel: with respawn on, "FuelLow" launches the relief (no automatic RTB), "FuelCritical" at the low fuel threshold
  -- is the safety net. With respawn off, "FuelLow" at the low fuel threshold sends the helo home (see hook below).
  fg:SetFuelLowThreshold(self.respawn and math.max(self.relieffuel, self.lowfuel) or self.lowfuel)
  fg:SetFuelLowRTB(false)
  fg:SetFuelCriticalThreshold(self.lowfuel)
  fg:SetFuelCriticalRTB(true)
  fg:SetDespawnAfterLanding()

  -- Uncontrolled group needs to be started.
  if existing and self.uncontrolledac then
    fg:StartUncontrolled()
  end

  -- Hook FLIGHTGROUP events into our FSM.
  local rescuehelo=self
  -- Only the helo on station drives the RESCUEHELO FSM. A relieved helo flies home and despawns on its own.
  function fg:OnAfterRTB(From, Event, To, airbase)
    if rescuehelo.flightgroup==self and (rescuehelo:is("Running") or rescuehelo:is("Rescuing")) then
      rescuehelo:RTB(airbase)
    end
  end
  function fg:OnAfterLanded(From, Event, To, airbase)
    if rescuehelo.flightgroup==self and rescuehelo:is("Returning") then
      rescuehelo:Returned(airbase)
    end
  end
  function fg:OnAfterFuelLow(From, Event, To)
    if rescuehelo.flightgroup~=self then return end
    if rescuehelo.respawn and #rescuehelo.aboard==0 and (rescuehelo:is("Running") or rescuehelo:is("Rescuing")) then
      rescuehelo:_LaunchRelief()
    elseif not self:IsInbound() then
      -- Respawn off or survivors aboard: home as before.
      self:RTB(rescuehelo.airbase)
    end
  end
  -- OPSGROUP stops itself after "Dead" only for legion assets and players. A despawned AI helo would keep its timers
  -- (queue update 5 s, zones 10 s, status 30 s) and event handlers forever. Every helo gets a new FLIGHTGROUP, so stop it.
  function fg:OnAfterDead(From, Event, To)
    self:__Stop(-5)
  end
  -- Fix: the DCS AI of the helo used its own radio calls. Now radio silence: the helo only talks via the RESCUEHELO chatter.
  function fg:OnAfterSpawned(From, Event, To)
    if self.group then
      self.group:SetOptionRadioSilence(true)
    end
  end
  local nhelo=self.nspawned
  function fg:OnAfterAirborne(From, Event, To)
    if not rescuehelo.airbornecalled[nhelo] then
      rescuehelo.airbornecalled[nhelo]=true
      -- Fix: was "nhelo>1", so a helo relaunched after landing (rescue, crash) also said "relieving plane guard" with nobody to relieve.
      -- Now only a real relief (spawned while the old helo is still on station) says so.
      rescuehelo:_RadioExchange(relief and "airborne, relieving plane guard." or string.format("airborne, proceeding %s.", rescuehelo.stationname=="starboard delta" and "to starboard delta" or "to station"), "roger.")
    end
    if rescuehelo.relief==self then
      rescuehelo:_Handover()
    end
  end

  -- Relief: gets its own station mission now (takeoff and transit), takes over when airborne.
  if relief then
    self.relief=fg
    self.reliefmission=self:_NewStationMission()
    self.reliefstation={self.offsetX, self.offsetZ, self.altitude}
    fg:AddMission(self.reliefmission)
    -- Emergency air start (no free deck spot): in case there is no airborne event, check after 5 s.
    TIMER:New(function()
      if self.relief==fg and fg:IsAlive() and fg:IsAirborne() then
        self:_Handover()
      end
    end):Start(5)
    self:I(self.lid..string.format("Relief helo #%d %s launched.", self.nspawned, helo:GetName()))
    return
  end

  self.helo=helo
  self.onstationcalled=false

  self.flightgroup=fg

  -- Fix: the low state of the old helo stayed set. If it was lost (and its relief too), the replacement helo launched
  -- another relief right after takeoff and was relieved at once (DCS test: two helos). A fresh helo needs no relief.
  self.reliefneeded=false
  self.reliefheld=false

  -- Fix: the station was only set on a case change. A helo spawned in another case than the default station (e.g. the first
  -- helo while AIRBOSS is already in Case III) went to the wrong station. Now it takes the station of the current case.
  if self.stationbycase and self.airboss and self.airboss.case then
    self:_ApplyStation(self:_ResolveStation(self.stationbycase[self.airboss.case]))
  end

  -- Plane guard mission.
  self.mission=self:_NewStationMission()
  fg:AddMission(self.mission)

  -- (Back) on station.
  if self:is("Returned") then
    self:Run()
  end

  -- Fix: new. Pickups waiting (e.g. the previous helo had to return): the new helo starts with them.
  if #self.pickups>0 and self:is("Running") then
    self:__Rescue(2)
  end

  -- Fix: the log showed the configured takeoff type, not the one used (e.g. "3" for an emergency air start).
  self:I(self.lid..string.format("Rescue helo #%d %s assigned (takeoff %s).", self.nspawned, helo:GetName(), takeoffname))
end

--- Fuel state of the helo on station reached the relief threshold: launch the relief helo.
-- @param #RESCUEHELO self
function RESCUEHELO:_LaunchRelief()
  if self.reliefneeded then return end
  self.reliefneeded=true
  -- Carrier recovering and enough fuel: launch after the recovery (status update).
  if self:_ReliefHold() then
    self.reliefheld=true
    self:_RadioExchange("low state, request relief after recovery.", "roger.")
    return
  end
  self:_RadioExchange(self.pickup and "low state, continuing rescue, relief launching." or "low state, relief launching.", "roger.")
  self:_SpawnHelo(false, nil, true)
  if not self.relief then
    self:E(self.lid.."WARNING: Relief helo could not be launched. Retry with the next status update.")
  end
end

--- Check if the relief launch is held: linked AIRBOSS is recovering and the helo on station has fuel above the hold threshold.
-- @param #RESCUEHELO self
-- @return #boolean If true, hold the launch.
function RESCUEHELO:_ReliefHold()
  local boss=self.airboss
  if not (boss and boss.IsRecovering and boss:IsRecovering()) then
    return false
  end
  local fg=self.flightgroup
  local fuel=(fg and fg:IsAlive()) and fg:GetFuelMin() or 0
  return fuel>(self.reliefholdfuel or 10)
end

--- Poll AIRBOSS recovery state (status update). Recovery start: plane guard report. Case III: CATCC radio checks.
-- Polling (30 s) instead of an AIRBOSS hook: no further changes in AIRBOSS needed.
-- @param #RESCUEHELO self
function RESCUEHELO:_RecoveryStatus()
  local boss=self.airboss
  if not (boss and boss.IsRecovering) then return end

  -- Fix: new. A recovery that started during a sea rescue is paused as well (if set).
  if self.carrierhalt and self.rescuerecoverypause and boss:IsRecovering() and not self.recoverypaused then
    self:_CarrierOpsHalt()
  end

  -- Fix: a recovery paused by the sea rescue counts as running, else the unpause would repeat the recovery start report.
  local recovering=boss:IsRecovering() or (self.recoverypaused and boss:IsPaused())
  local now=timer.getAbsTime()
  local fg=self.flightgroup
  local airborne=fg and fg:IsAlive() and fg:IsAirborne()

  if recovering and not self.recovering then
    -- Recovery start: tower asks for the plane guard.
    local case=boss.case or 1
    local answer=nil
    if self:is("Rescuing") then
      answer="engaged in rescue."
    elseif self:is("Running") and airborne and self.onstationcalled then
      answer=string.format("on station, %s.", self.stationname or "plane guard")
    elseif self:is("Running") and airborne then
      answer=string.format("proceeding %s.", self.stationname=="starboard delta" and "to starboard delta" or "to station")
    elseif self:is("Returning") then
      answer=(self.respawn or #self.aboard>0) and "returning, relief to follow." or "returning to deck."
    elseif self.relief then
      answer="relief launching."
    end
    if answer then
      self:_RadioExchange(answer, string.format("Case %d recovery starting, report plane guard.", case), true)
    end
    self.tradiocheck=now
  elseif recovering and boss.case==3 and self.radiocheck and self.radiocheck>0 and airborne and self:is("Running") then
    -- Case III: radio check with CATCC every 20 min.
    if now-(self.tradiocheck or now)>=self.radiocheck then
      self.tradiocheck=now
      self:_RadioExchange("radio check.", "loud and clear.", false, true)
    end
  end

  self.recovering=recovering
end

--- Check if it is dark at the carrier: between 30 min before sunset and 30 min after sunrise.
-- @param #RESCUEHELO self
-- @return #boolean If true, it is dusk, night or dawn.
function RESCUEHELO:_IsDark()
  -- Fix: new.
  local coord=self.carrier:GetCoordinate()
  local sunrise=coord:GetSunrise(true)
  local sunset=coord:GetSunset(true)
  if type(sunrise)~="number" or type(sunset)~="number" then
    -- Polar day or night.
    return coord:IsNight()
  end
  local t=UTILS.SecondsOfToday()
  return t<sunrise+1800 or t>sunset-1800
end

--- Sea rescue started (plane guard away): pause the AIRBOSS recovery and stop the carrier, if set. Can be called repeatedly.
-- @param #RESCUEHELO self
function RESCUEHELO:_CarrierOpsHalt()
  -- Fix: new.
  -- Carrier lights at dusk/night (no AIRBOSS needed).
  if self.rescuelights and not self.lightson and self:_IsDark() then
    self.lightson=true
    self:I(self.lid..string.format("Sea rescue: carrier illumination mode %d.", self.rescuelights))
    pcall(function() self.carrier:SetCarrierIlluminationMode(self.rescuelights) end)
  end

  local boss=self.airboss
  if not boss or not (self.rescuerecoverypause or self.rescuecarrierstop) then return end
  self.carrierhalt=true

  -- Recovery pause. Only a running recovery; one started later is paused by the recovery status check.
  if self.rescuerecoverypause and boss:IsRecovering() and not self.recoverypaused then
    self.recoverypaused=true
    self:I(self.lid.."Sea rescue: pausing AIRBOSS recovery.")
    boss:RecoveryPause()
  end

  -- Carrier stop. Remember whether AIRBOSS had the carrier into the wind, to continue the same way.
  if self.rescuecarrierstop and not self.carrierstop and boss.carrier and boss.carrier:IsAlive() then
    self.carrierstop={turnintowind=boss.turnintowind, creturnto=boss.Creturnto}
    -- AIRBOSS re-routes a carrier that stands still unexpectedly after 3 min, but not during a detour.
    boss.detour=true
    local wp=boss:GetCoordinate():WaypointNaval(0)
    boss.carrier:GetGroup():Route({wp})
    self:I(self.lid.."Sea rescue: carrier stops.")
  end
end

--- Plane guard back on station: unpause the recovery and let the carrier continue, if they were halted for the sea rescue.
-- @param #RESCUEHELO self
function RESCUEHELO:_CarrierOpsContinue()
  -- Fix: new. Log prefix was "Plane guard on station:", also when called by Stop. Now "Carrier ops continue:".
  -- Carrier lights back (DCS gives no way to read the previous mode).
  if self.lightson then
    self.lightson=false
    self:I(self.lid..string.format("Carrier ops continue: carrier illumination mode %d.", self.rescuelightsoff or -1))
    pcall(function() self.carrier:SetCarrierIlluminationMode(self.rescuelightsoff or -1) end)
  end

  local boss=self.airboss
  if not (boss and self.carrierhalt) then return end
  self.carrierhalt=false

  if self.recoverypaused then
    self.recoverypaused=false
    if boss:IsPaused() then
      self:I(self.lid.."Carrier ops continue: unpausing AIRBOSS recovery.")
      boss:RecoveryUnpause()
    end
  end

  local cs=self.carrierstop
  if cs then
    self.carrierstop=nil
    if not (boss.carrier and boss.carrier:IsAlive()) then return end
    if cs.turnintowind~=boss.turnintowind then
      -- AIRBOSS took the carrier over meanwhile (new recovery window turned it into the wind, or the window closed and
      -- the carrier resumed its route): leave it.
      self:I(self.lid.."Carrier ops continue: carrier is controlled by AIRBOSS again.")
      return
    end
    local window=boss.recoverywindow
    local now=timer.getAbsTime()
    if boss.turnintowind and window and window.WIND and window.STOP>now then
      -- Back into the wind, as AIRBOSS does it (long detour, the recovery stop resumes the route). Keep the original return point.
      self:I(self.lid.."Carrier ops continue: carrier turns into the wind again.")
      boss:CarrierTurnIntoWind(math.max(window.STOP-now+(boss.dTturn or 300), 24*60*60), UTILS.KnotsToMps(window.SPEED), window.UTURN)
      boss.Creturnto=cs.creturnto or boss.Creturnto
    else
      self:I(self.lid.."Carrier ops continue: carrier resumes its route.")
      boss:CarrierResumeRoute(cs.turnintowind and cs.creturnto or nil)
    end
  end
end

--- Relief helo is airborne: it takes over the plane guard station, the old helo returns.
-- With survivors aboard, the old helo first delivers them (normal RTB); the handover is completed when it has landed.
-- @param #RESCUEHELO self
function RESCUEHELO:_Handover()
  local new=self.relief
  if not new then return end

  local old=self.flightgroup
  local oldalive=old and old:IsAlive() and not old:IsLanded() and not old:IsArrived()

  -- Rescue in progress (en route or hoisting): the old helo finishes it, then delivers (no further pickups, see _PickupDone).
  -- The relief flies the plane guard station meanwhile. Handover after the landing (onafterReturned) or by the status update.
  if oldalive and self.pickup and not self.pickup.done then
    return
  end

  -- Survivors aboard the old helo: it delivers them first. Relief keeps flying its station mission meanwhile.
  if oldalive and #self.aboard>0 then
    if not self:is("Returning") then
      self:RTB()
    end
    return
  end

  self.relief=nil
  self.reliefneeded=false
  self.reliefheld=false

  -- A pickup in progress goes to the relief.
  self:_RequeuePickup()
  if self.rescuemission and not self.rescuemission:IsOver() then
    self.rescuemission:Cancel()
  end
  self.rescuemission=nil

  -- Swap.
  local oldmission=self.mission
  self.flightgroup=new
  self.helo=new:GetGroup()
  self.mission=self.reliefmission
  self.reliefmission=nil
  self.onstationcalled=false

  -- Station changed since the relief was launched (case change): new mission first, then cancel the old one.
  local st=self.reliefstation
  if st and (st[1]~=self.offsetX or st[2]~=self.offsetZ or st[3]~=self.altitude) then
    local m=self:_NewStationMission()
    new:AddMission(m)
    if self.mission and not self.mission:IsOver() then
      self.mission:Cancel()
    end
    self.mission=m
  end
  self.reliefstation=nil

  -- Old helo home.
  if oldmission and not oldmission:IsOver() then
    oldmission:Cancel()
  end
  if oldalive and not old:IsInbound() then
    old:RTB(self.airbase)
    self:_RadioExchange("relieved, request charlie.", "charlie.")
  end

  -- Old helo was already returning on its own (e.g. fuel critical during a rescue): the relief is on station now.
  if self:is("Returning") then
    self:Run()
  end

  self:I(self.lid..string.format("Handover to relief helo %s.", self.helo:GetName()))

  -- Pickups waiting: the relief flies them.
  if #self.pickups>0 then
    self:__Rescue(2)
  end
end

--- Voice callsign of the helo.
-- @param #RESCUEHELO self
-- @return #string Callsign.
function RESCUEHELO:_GetCallsign()
  if self.callsign then
    return self.callsign
  end
  local ok, cs=pcall(function() return self.helo:GetCustomCallSign(false, false) end)
  return ok and cs or "Rescue"
end

--- Radio exchange helo -> tower on the AIRBOSS frequency via the AIRBOSS SRS queue (players online only).
-- Without a linked AIRBOSS with SRS, nothing is transmitted (debug mode shows the text on screen).
-- @param #RESCUEHELO self
-- @param #string helotext What the helo says (after "<Tower>, <Callsign>, ").
-- @param #string towertext (Optional) Tower reply (after "<Callsign>, <Tower>, "). nil = no reply.
-- @param #boolean towerfirst (Optional) If true, the tower (or CATCC) calls first and the helo answers.
-- @param #boolean catcc (Optional) If true, the exchange is with CATCC on the AIRBOSS Marshal frequency.
function RESCUEHELO:_RadioExchange(helotext, towertext, towerfirst, catcc)

  if not self.chatter then return end

  local cs=self:_GetCallsign()
  local station=catcc and self.catcccallsign or self.towercallsign
  local call=helotext and string.format("%s, %s, %s", station, cs, helotext) or nil
  local reply=towertext and string.format("%s, %s, %s", cs, station, towertext) or nil

  -- Order of the transmissions.
  local msgs={}
  if towerfirst then
    if reply then table.insert(msgs, {text=reply, helo=false}) end
    if call then table.insert(msgs, {text=call, helo=true}) end
  else
    if call then table.insert(msgs, {text=call, helo=true}) end
    if reply then table.insert(msgs, {text=reply, helo=false}) end
  end
  if #msgs==0 then return end

  local boss=self.airboss
  local radio=boss and (catcc and boss.MarshalRadio or boss.AirbossRadio) or nil
  local srs=boss and boss.SRS and boss.SRSQ and radio and radio.frequency

  -- Fix: the text was only shown in debug mode without SRS. The AIRBOSS SRS queue transmits only with players in a slot,
  -- so a spectator saw and heard nothing. Now debug mode always shows and logs the text.
  local txt={}
  for _,m in ipairs(msgs) do table.insert(txt, m.text) end
  if self.Debug then
    self:I(self.lid.."Chatter: "..table.concat(txt, " | "))
    MESSAGE:New(table.concat(txt, "\n"), 15, "RADIO"):ToAll()
  else
    self:T(self.lid.."Chatter: "..table.concat(txt, " | "))
  end
  if not srs then
    return
  end

  local freq, modu=radio.frequency, radio.modulation
  local google=boss.SRS:GetProvider()==MSRS.Provider.GOOGLE
  local v=self.chattervoice or {}

  -- Helo voice: voice names only for Google; with Google and no own voice pick one that differs from the tower default.
  local helovoice=nil
  if google then
    helovoice=v.voice or MSRS.Voices.Google.Standard.en_US_Standard_C
  end

  for i,m in ipairs(msgs) do
    local d=MSRS.getSpeechTime(m.text, 1, google)
    local interval=i==1 and 0.5 or 1.0
    if m.helo then
      boss.SRSQ:NewTransmission(m.text, d, boss.SRS, nil, interval, nil, m.text, d, freq, modu, v.gender, v.culture, helovoice, nil, string.upper(cs))
    else
      boss.SRSQ:NewTransmission(m.text, d, boss.SRS, nil, interval, nil, m.text, d, freq, modu, radio.gender, radio.culture, google and radio.voice or nil, nil, string.upper(station))
    end
  end
end

--- Resolve a station specification into offsets.
-- @param #RESCUEHELO self
-- @param #string spec "close", "delta" or a table `{offsetX=, offsetZ=, altitude=, name=}` in meters.
-- @return #table Station `{offsetX, offsetZ, altitude, name}` or nil.
function RESCUEHELO:_ResolveStation(spec)
  if type(spec)=="string" then
    local key=spec:lower()
    if key=="close" then
      return {offsetX=200, offsetZ=240, altitude=70, name="plane guard"}
    elseif key=="delta" then
      return {offsetX=0, offsetZ=UTILS.NMToMeters(1), altitude=UTILS.FeetToMeters(300), name="starboard delta"}
    end
    self:E(self.lid.."ERROR: Unknown station preset "..spec)
    return nil
  elseif type(spec)=="table" then
    return {offsetX=spec.offsetX or 200, offsetZ=spec.offsetZ or 240, altitude=spec.altitude or 70, name=spec.name or "plane guard"}
  end
  return nil
end

--- Apply a resolved station to this object (used for the next mission and relief helos).
-- @param #RESCUEHELO self
-- @param #table st Station `{offsetX, offsetZ, altitude, name}`.
function RESCUEHELO:_ApplyStation(st)
  if not st then return end
  self:SetOffsetX(st.offsetX)
  self:SetOffsetZ(st.offsetZ)
  self:SetAltitude(st.altitude)
  self.stationname=st.name
end

--- Create the plane guard mission for the current station.
-- @param #RESCUEHELO self
-- @return Ops.Auftrag#AUFTRAG The mission.
function RESCUEHELO:_NewStationMission()
  -- Fix: new. Shared by spawn and case change. Offsets in the carrier's course frame: x forward (so behind is negative), y up, z starboard.
  local mission=AUFTRAG:NewRESCUEHELO(self.carrier, {x=-self.offsetX, y=self.altitude, z=self.offsetZ})
  -- Fix: without a mission altitude the mission waypoint got the cruise altitude of the FLIGHTGROUP, so the helo climbed to 300-500 m
  -- for a short reposition. Now the waypoint is at station altitude (SetMissionAltitude takes feet).
  mission:SetMissionAltitude(UTILS.MetersToFeet(self.altitude))
  return mission
end

--- Get the current station point (carrier position plus offsets in the carrier's course frame) at station altitude.
-- @param #RESCUEHELO self
-- @return Core.Point#COORDINATE Station point.
function RESCUEHELO:_GetStationCoordinate()
  -- Fix: new. Used for the "on station" call.
  local hdg=self.carrier:GetHeading()
  local coord=self.carrier:GetCoordinate():Translate(self.offsetX, hdg-180):Translate(self.offsetZ, hdg+90)
  coord.y=self.altitude
  return coord
end

--- Called by the linked AIRBOSS when the recovery case changes. Moves the helo to the station of that case.
-- @param #RESCUEHELO self
-- @param #number case Recovery case 1, 2 or 3.
function RESCUEHELO:_OnRecoveryCase(case)

  if not self.stationbycase then return end
  local st=self:_ResolveStation(self.stationbycase[case])
  if not st then return end

  -- Same station? Nothing to do.
  if st.offsetX==self.offsetX and st.offsetZ==self.offsetZ and st.altitude==self.altitude then return end

  self:T(self.lid..string.format("Recovery case %d: new station %s (x=%d, z=%d, alt=%d m)", case, st.name, st.offsetX, st.offsetZ, st.altitude))
  self:_ApplyStation(st)

  -- Helo alive (on deck or on station): new mission first, then cancel the old one. FLIGHTGROUP does the rest.
  local fg=self.flightgroup
  -- Fix: only IsInbound() was excluded, so a returning helo in Holding/Landing or landed after RTB (despawns soon) got the new
  -- mission too. Now only while RESCUEHELO is Running (RTB sets Returning), and not after landing. During a rescue the helo
  -- delivers the survivors afterwards; the relaunched helo takes the new station.
  if fg and fg:IsAlive() and self:is("Running") and not fg:IsInbound() and not fg:IsLanded() and not fg:IsArrived() then
    local old=self.mission
    local new=self:_NewStationMission()
    fg:AddMission(new)
    self.mission=new
    if old and not old:IsOver() then
      old:Cancel()
    end
    self.onstationcalled=false
    if fg:IsAirborne() then
      self:_RadioExchange(string.format("repositioning to %s.", self.stationname), "roger.")
    end
  end
  -- Otherwise the next (relief) helo starts with the new station.
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Sea rescue
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Event handler for ejections. Remembers ejected crew of the carrier's coalition near the carrier.
-- The pickup is queued when the pilot lands in the water (see @{#RESCUEHELO.OnEventLandingAfterEjection}).
-- @param #RESCUEHELO self
-- @param Core.Event#EVENTDATA EventData Event data.
function RESCUEHELO:OnEventEjection(EventData)
  -- Fix: new. v1 used the crash position of the aircraft. Now the pilot's own landing position is used.
  if not self.rescueon or self:IsStopped() or not EventData then return end

  -- Fix: the second crew member (F-14 with Jester, DCS test) was lost: only the unit's coalition and position were used,
  -- which may be gone already for a later ejection. Now the ejected pilot object (event target) is the fallback for both.
  local pilot=EventData.target
  local coalition=EventData.IniCoalition
  if coalition==nil and pilot then
    local ok, c=pcall(function() return pilot:getCoalition() end)
    if ok then coalition=c end
  end
  local coord=nil
  if EventData.IniUnit then
    local ok, c=pcall(function() return EventData.IniUnit:GetCoordinate() end)
    if ok then coord=c end
  end
  if not coord and pilot then
    local ok, v=pcall(function() return pilot:getPoint() end)
    if ok and v then coord=COORDINATE:NewFromVec3(v) end
  end
  if self.Debug then
    self:I(self.lid..string.format("Ejection event: %s, coalition %s, unit %s, pilot object %s.", tostring(EventData.IniPlayerName or EventData.IniUnitName),
      tostring(coalition), EventData.IniUnit and "yes" or "no", pilot and "yes" or "no"))
  end
  if coalition~=self.carrier:GetCoalition() or not coord then return end

  -- Generous radius, the pilot may drift into the rescue zone. The landing point is checked against the zone.
  if coord:Get2DDistance(self.carrier:GetCoordinate())>self.rescuezone:GetRadius()*1.5 then return end

  -- Multicrew: every crew member ejects with the same IniPlayerName/IniUnitName. Second and further get a suffix.
  local name=EventData.IniPlayerName or EventData.IniUnitName or "unknown"
  local unitname=EventData.IniUnitName or name
  -- Only ejections within 60 s count as one crew: client slots keep their unit names between sorties.
  local now=timer.getAbsTime()
  self.crewcount=self.crewcount or {}
  local cc=self.crewcount[unitname]
  if not cc or now-cc.t>60 then
    cc={n=0}
    self.crewcount[unitname]=cc
  end
  cc.n=cc.n+1
  cc.t=now
  if cc.n>1 then
    name=string.format("%s (crew %d)", name, cc.n)
  end
  local ej={name=name, coord=coord, tejected=now, pilot=EventData.target}
  table.insert(self.ejections, ej)
  -- Fix: ejection, down, deck and land messages were trace only, so a missing pickup could not be told apart in the log.
  self:I(self.lid..string.format("Ejection of %s registered.", ej.name))

  if ej.pilot then
    -- DCS sends "landing after ejection" only over land. Track the pilot object (target of the ejection event) until it
    -- is down or gone: gives the real splash down point and time.
    ej.timer=TIMER:New(function() self:_TrackEjection(ej) end)
    ej.timer:Start(2, 2)
  else
    -- No pilot object: position below the ejection point after the estimated descent time (~5 m/s).
    local agl=math.max(0, coord.y-coord:GetLandHeight())
    TIMER:New(function() self:_EjectionTimeout(ej) end):Start(60+agl/5)
  end
end

--- Track an ejected pilot until he is down (less than 3 m above ground/water) or the object is gone. Then queue the pickup.
-- @param #RESCUEHELO self
-- @param #table ej Ejection `{name, coord, tejected, pilot, timer}`.
function RESCUEHELO:_TrackEjection(ej)
  -- Fix: new.
  local ok, vec3=pcall(function() return ej.pilot:isExist() and ej.pilot:getPoint() or nil end)
  local down=false
  if ok and vec3 then
    ej.coord=COORDINATE:NewFromVec3(vec3)
    local agl=vec3.y-ej.coord:GetLandHeight()
    if agl<3 then
      down=true
    elseif agl>10 and ej.lasty and math.abs(vec3.y-ej.lasty)<0.3 then
      -- Not descending any more well above the water: landed on a deck (carrier or other ship). No sea rescue.
      ej.ondeck=true
      down=true
    end
    ej.lasty=vec3.y
  else
    -- Object gone: last known position. Still well above the water close to the carrier: on deck.
    local agl=ej.coord.y-ej.coord:GetLandHeight()
    if agl>12 and ej.coord:Get2DDistance(self.carrier:GetCoordinate())<300 then
      ej.ondeck=true
    end
    down=true
  end
  -- Safety: stop after 30 min under the canopy.
  if down or timer.getAbsTime()-ej.tejected>1800 then
    ej.timer:Stop()
    self:_EjectionTimeout(ej)
  end
end

--- Event handler for pilots landing after ejection. Queues a pickup if the pilot landed in the water inside the rescue zone.
-- DCS gives neither name nor coalition of the pilot here, so the landing is matched to the closest registered ejection.
-- @param #RESCUEHELO self
-- @param Core.Event#EVENTDATA EventData Event data.
function RESCUEHELO:OnEventLandingAfterEjection(EventData)
  -- Fix: new.
  if not self.rescueon or self:IsStopped() or not EventData or #self.ejections==0 then return end

  local ok, vec3=pcall(function() return EventData.initiator:getPoint() end)
  if not ok or not vec3 then return end
  local coord=COORDINATE:NewFromVec3(vec3)

  -- Closest registered ejection (max 20 km drift).
  local ibest, dmin=nil, 20000
  for i,ej in ipairs(self.ejections) do
    local d=coord:Get2DDistance(ej.coord)
    if d<dmin then
      ibest, dmin=i, d
    end
  end
  if not ibest then return end

  local ej=table.remove(self.ejections, ibest)
  if ej.timer then
    ej.timer:Stop()
  end
  self:_SurvivorDown(ej, coord)
end

--- Pilot down (tracked) or descent time over: queue the pickup below the last known position. Nothing if already handled
-- by the landing event (over land).
-- @param #RESCUEHELO self
-- @param #table ej Ejection `{name, coord, tejected}`.
function RESCUEHELO:_EjectionTimeout(ej)
  -- Fix: new.
  for i,e in ipairs(self.ejections) do
    if e==ej then
      table.remove(self.ejections, i)
      if ej.ondeck then
        self:I(self.lid..string.format("%s landed on a deck, no sea rescue.", ej.name))
        return
      end
      self:I(self.lid..string.format("%s is down at %s.", ej.name, ej.coord:ToStringLLDDM()))
      self:_SurvivorDown(ej, COORDINATE:NewFromVec2(ej.coord:GetVec2()))
      return
    end
  end
end

--- Survivor is down: queue a pickup if in the water and inside the rescue zone.
-- @param #RESCUEHELO self
-- @param #table ej Ejection `{name, coord, tejected}`.
-- @param Core.Point#COORDINATE coord Position of the survivor.
function RESCUEHELO:_SurvivorDown(ej, coord)
  -- Fix: new.
  if self:IsStopped() then return end
  local surface=coord:GetSurfaceType()
  if surface~=land.SurfaceType.WATER and surface~=land.SurfaceType.SHALLOW_WATER then
    self:I(self.lid..string.format("%s landed on land, no sea rescue.", ej.name))
    return
  end
  if not self.rescuezone:IsCoordinateInZone(coord) then
    self:I(self.lid..string.format("%s landed outside the rescue zone.", ej.name))
    return
  end
  self:AddSurvivor(coord, ej.name, ej.tejected)
end

--- Add a survivor to a waiting pickup within 300 m or create a new pickup.
-- @param #RESCUEHELO self
-- @param Core.Point#COORDINATE coord Position of the survivor.
-- @param #string name (Optional) Name. Default "unknown".
-- @param #number tejected (Optional) Time of the ejection. Default now.
-- @return #table The pickup.
function RESCUEHELO:_AddPickup(coord, name, tejected)
  -- Fix: new.
  local now=timer.getAbsTime()
  local survivor={name=name or "unknown", tejected=tejected or now, twater=now}

  -- Join a pickup that is not being hoisted yet.
  local candidates={}
  if self.pickup and not self.pickup.thoist then
    table.insert(candidates, self.pickup)
  end
  for _,p in ipairs(self.pickups) do
    table.insert(candidates, p)
  end
  for _,p in ipairs(candidates) do
    if p.coord:Get2DDistance(coord)<300 then
      table.insert(p.survivors, survivor)
      self:I(self.lid..string.format("Survivor %s joins a pickup (%d survivors).", survivor.name, #p.survivors))
      return p
    end
  end

  -- New pickup at sea level.
  local pickup={coord=COORDINATE:NewFromVec2(coord:GetVec2()), survivors={survivor}}
  table.insert(self.pickups, pickup)
  self:I(self.lid..string.format("Survivor %s in the water, pickup queued (%d waiting).", survivor.name, #self.pickups))
  if self.Debug then
    MESSAGE:New(string.format("Survivor %s in the water at %s", survivor.name, pickup.coord:ToStringLLDDM()), 20, "DEBUG"):ToAll()
  end
  return pickup
end

--- Put the current pickup back to the front of the queue (hoist not complete), stop the hoist timer.
-- @param #RESCUEHELO self
function RESCUEHELO:_RequeuePickup()
  -- Fix: new.
  if self.hoisttimer then
    self.hoisttimer:Stop()
    self.hoisttimer=nil
  end
  local p=self.pickup
  if p and not p.done then
    p.thoist=nil
    table.insert(self.pickups, 1, p)
    self:T(self.lid.."Pickup back in the queue.")
  end
  self.pickup=nil
end

--- The rescue mission is executing at the survivor: hoist.
-- @param #RESCUEHELO self
function RESCUEHELO:_OnHoverStart()
  -- Fix: new.
  local p=self.pickup
  if not p or p.thoist or not self:is("Rescuing") then return end
  p.thoist=timer.getAbsTime()
  self:Hoist(p.coord)
  self:_RadioExchange(#p.survivors>1 and "survivors in sight, hoisting." or "survivor in sight, hoisting.", nil)
  -- Complete shortly before the orbit ends, so the next step is decided here (next pickup or RTB).
  self.hoisttimer=TIMER:New(function()
    self.hoisttimer=nil
    self:_PickupDone(p)
  end)
  self.hoisttimer:Start(math.max(1, self.rescueduration-2))
end

--- The rescue mission ended. If the hoist was not complete, the pickup goes back to the queue.
-- @param #RESCUEHELO self
function RESCUEHELO:_OnHoverEnd()
  -- Fix: new.
  local p=self.pickup
  if p and p.thoist and not p.done then
    self:T(self.lid.."Hoist interrupted.")
    self:_RequeuePickup()
    local fg=self.flightgroup
    if self:is("Rescuing") and fg and fg:IsAlive() and not fg:IsInbound() then
      self:__Rescue(5)
    end
  end
end

--- Hoist complete: survivors aboard. Next pickup or deliver them to the carrier.
-- @param #RESCUEHELO self
-- @param #table p The pickup.
function RESCUEHELO:_PickupDone(p)
  -- Fix: new.
  if p.done or self.pickup~=p then return end
  local fg=self.flightgroup
  if not (fg and fg:IsAlive()) then return end

  p.done=true
  self.pickup=nil
  local now=timer.getAbsTime()
  for _,s in ipairs(p.survivors) do
    table.insert(self.aboard, s)
    self:Rescued(s.name, now-s.tejected)
  end

  -- Low fuel (relief launched or pending): no further pickups, deliver. The next helo takes the remaining ones.
  if #self.pickups>0 and not self.reliefneeded then
    self:Rescue()
  else
    self:RTB()
  end
end

--- On after Rescued event. Log.
-- @param #RESCUEHELO self
-- @param #string From From state.
-- @param #string Event Event.
-- @param #string To To state.
-- @param #string Name Name of the survivor.
-- @param #number Duration Time in seconds since the ejection.
function RESCUEHELO:onafterRescued(From, Event, To, Name, Duration)
  -- Fix: new.
  self:I(self.lid..string.format("Survivor %s rescued %d min after ejection.", tostring(Name), math.floor((Duration or 0)/60)))
end

--- On after RescueFailed event. Log.
-- @param #RESCUEHELO self
-- @param #string From From state.
-- @param #string Event Event.
-- @param #string To To state.
-- @param #string Name Name of the survivor.
-- @param #string Reason Reason.
function RESCUEHELO:onafterRescueFailed(From, Event, To, Name, Reason)
  -- Fix: new.
  self:I(self.lid..string.format("Survivor %s lost (%s).", tostring(Name), tostring(Reason)))
end

--- Sea rescue part of the status update: lost helo, time limit, smoke, start or finish pickups.
-- @param #RESCUEHELO self
function RESCUEHELO:_RescueStatus()
  -- Fix: new.
  local now=timer.getAbsTime()
  local fg=self.flightgroup
  local alive=fg and fg:IsAlive()

  -- Helo lost (crashed or shot down, not despawned after landing: that happens in state Returned).
  if fg and not alive and (self:is("Running") or self:is("Rescuing") or self:is("Returning")) then
    for _,s in ipairs(self.aboard) do
      self:RescueFailed(s.name, "helo lost")
    end
    self.aboard={}
    self:_RequeuePickup()
    if not self:is("Running") then
      self:Run()
    end
  end

  -- Time limit for survivors waiting in the queue.
  for i=#self.pickups,1,-1 do
    local p=self.pickups[i]
    for j=#p.survivors,1,-1 do
      local s=p.survivors[j]
      if now-s.twater>self.rescuetimelimit then
        table.remove(p.survivors, j)
        self:RescueFailed(s.name, "time limit")
      end
    end
    if #p.survivors==0 then
      table.remove(self.pickups, i)
    end
  end

  -- Smoke lasts about 5 min.
  if self.pickup and self.pickup.tsmoke and now-self.pickup.tsmoke>=290 then
    self.pickup.coord:SmokeOrange()
    self.pickup.tsmoke=now
  end

  -- Start waiting pickups, or finish a rescue without a pickup in progress (e.g. the next one timed out).
  if alive and not fg:IsInbound() and not self.pickup then
    if #self.pickups>0 and (self:is("Running") or self:is("Rescuing")) then
      self:Rescue()
    elseif self:is("Rescuing") then
      if #self.aboard>0 then
        self:RTB()
      else
        self:Run()
      end
    end
  end
end
