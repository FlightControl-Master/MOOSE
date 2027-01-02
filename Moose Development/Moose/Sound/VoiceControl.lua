--- **Sound** - Voice control: call AWACS, FLIGHTCONTROL and AIRBOSS by radio, and CTLD and CSAR on the intercom, instead of the F10 menu.
--
-- ===
--
-- ## Features:
--
--   * Players talk on SRS as usual, the frequency decides who is called
--   * Supports @{Ops.AWACS}, @{Ops.FlightControl} and @{Ops.Airboss}, any number of each
--   * Supports @{Ops.CTLD} and @{Ops.CSAR} on the intercom of the helicopter, no frequency needed
--   * Uses the same functions as the F10 menus, which can still be used
--   * Knows the frequencies of tower, ground, approach and departure and tells players if they are on the wrong one
--   * Speech recognition runs outside of DCS and does not slow down the mission
--   * Received text is never executed, only a fixed list of commands is accepted
--
-- ===
--
-- ### Author: **applevangelist** with the help of Claude AI.
--
-- ===
--
-- @module Sound.VoiceControl
-- @image Core_Radio.JPG

--- VOICECONTROL class.
-- @type VOICECONTROL
-- @field #string ClassName Name of the class.
-- @field #string version Class version.
-- @field #boolean verbose If `true`, players see a short text with the command that was understood.
-- @field #string lid Class id string for output to DCS log file.
-- @field #number port UDP port on which commands are received.
-- @field #string host Address on which commands are received.
-- @field #number infoport UDP port to which channels and players are sent. Default is `port` plus one.
-- @field #table facilities AWACS, FLIGHTCONTROL, AIRBOSS, CTLD and CSAR objects that can be called.
-- @field #table channels Radio channels. Key is the channel ID.
-- @field #table warned Pairs of channels for which a warning was already given.
-- @field #table udp Socket to receive commands.
-- @field #table info Socket to send channels and players.
-- @field Core.Timer#TIMER timer Timer to check for new commands.
-- @field Core.Timer#TIMER infotimer Timer to send channels and players.
-- @extends Core.Base#BASE

--- *The most important thing in communication is hearing what isn't said.* -- Peter Drucker
--
-- ===
--
-- # The VOICECONTROL Concept
--
-- Players say "request taxi" on the radio instead of using the F10 menu. The way of a radio call is:
--
--      Player -> SRS -> speech recognition script -> UDP -> VOICECONTROL -> AWACS, FLIGHTCONTROL or AIRBOSS
--
-- This class is the part that runs in the mission. The **speech recognition is an external script, which is not part of MOOSE**. It has to run on the same PC as DCS (or the DCS server). It listens on SRS,
-- recognises the call and sends the name of the command to this class. The class finds the unit of the player and calls the same function as the F10 menu. The answer comes via SRS as usual.
--
-- You find the script and how to set it up here: [DCS-VoiceControl](https://github.com/Applevangelist/DCS-VoiceControl)
--
-- Without the script, this class does nothing. The F10 menus can always be used in parallel.
--
-- # Prerequisites
--
-- * SRS and text-to-speech have to work for your AWACS, FLIGHTCONTROL or AIRBOSS, see @{Sound.SRS}.
-- * The class needs the LuaSocket library of DCS. Therefore, `require` and `package` have to be available in the mission. In the file `Scripts\MissionScripting.lua` of your DCS installation, put
--   comment signs in front of these two lines:
--
--      --_G['require'] = nil
--      --_G['package'] = nil
--
-- * DCS updates restore this file, so check it after every update. If the lines are still active, you find an error message in the `dcs.log` file and the mission goes on without voice control.
--
-- **Note** that this gives *all* missions on this PC access to these functions. Only run missions that you trust.
--
-- # Basic Script
--
--      -- Your ATC, AWACS and carrier as usual.
--      local batumi=FLIGHTCONTROL:New(AIRBASE.Caucasus.Batumi, 261)
--      batumi:SetGroundFrequency(262)
--      batumi:Start()
--
--      -- Voice control. Use a global variable.
--      voice=VOICECONTROL:New()
--      voice:AddFlightControl(batumi)
--      voice:AddAwacs(myawacs)
--      voice:AddAirboss(myairboss)
--      voice:AddCtld(myctld)
--      voice:AddCsar(mycsar)
--      voice:Start()
--
-- Only add the objects that exist in your mission. You can add more than one of each type, also after the start. Every five seconds, the class tells the script which frequencies and players exist. So it
-- does not matter if the script or the mission is started first.
--
-- # Frequencies
--
-- Frequency and modulation decide who is called, not the name a player says. They are taken from the objects:
--
-- * AWACS: the frequencies of the AWACS.
-- * FLIGHTCONTROL: the frequencies of the tower and, if they are set, those of ground, approach and departure.
-- * AIRBOSS: the frequencies of marshal and LSO.
--
-- Different facilities of the same coalition need different frequencies. If two of them share one, there is a warning in the `dcs.log` file and calls go to the first one. Only the stations of the same airbase
-- can share a frequency.
--
-- # Intercom
--
-- CTLD and CSAR are called on the intercom of SRS. There is nothing to set up in the mission, but players should assign a key to *Intercom PTT* in the SRS client. It always uses the intercom, no matter which
-- radio is selected. All helicopters and aircraft that have the F10 menu of the CTLD or CSAR can be used, as long as SRS has an intercom for them (*e.g.* not the Ka-50).
--
-- Every command needs the word "crew" or "chief" before it, *e.g.* "Chief, load crates". Everything else on the intercom is ignored, and there is never a "Say again?".
--
-- With a hot microphone, SRS can send without a pause. Such calls are ignored. Use *Intercom PTT*, or switch on VOX in the SRS client.
--
-- # Calls
--
-- These are the commands and one example for each. The script also accepts other phrases and calls with names, *e.g.* "Batumi Ground, Enfield one one, request taxi".
--
-- ## AWACS
--
-- * `CHECK_IN` "check in", `CHECK_OUT` "check out"
-- * `PICTURE` "picture", `BOGEY_DOPE` "bogey dope", `DECLARE` "declare"
-- * `SHOW_TASK` "say task", `INFO` "awacs info"
-- * `COMMIT` "commit", `UNABLE` "unable", `ABORT` "abort": only if the AWACS assigns CAP tasks to players
-- * `VID_HOSTILE` "hostile", `VID_NEUTRAL` "neutral", `VID_FRIENDLY` "friendly": only with ROE `POLICE` or `VID`
--
-- ## FLIGHTCONTROL
--
-- * `RADIO_CHECK` "radio check", `AIRBASE_INFO` "airbase info", `ATIS` "request atis", `TRAFFIC` "request traffic"
-- * `STARTUP` "request startup", `TAXI` "request taxi", `TAKEOFF` "request takeoff"
-- * `INBOUND` "inbound for landing", `INBOUND_VISUAL` "visual approach", `VECTOR` "request vector", `HOLDING` "established holding"
-- * `DIRECT_APPROACH` "request landing", `CONFIRM_LANDING` "on final"
-- * `PARKING` "request parking", `ARRIVED` "on the blocks"
-- * `ABORT_TAXI`, `ABORT_TAKEOFF`, `ABORT_INBOUND`, `ABORT_HOLDING`, `ABORT_LANDING` "abort taxi" and so on, `CANCEL_PARKING` "cancel parking"
--
-- If the airbase has own frequencies for ground, approach or departure, a request has to be made at the right station. Otherwise, it is not carried out and the player is told whom to contact, *e.g.*
-- "contact Batumi Tower on 261". Everything that starts with "abort" or "cancel", the landing confirmation and information like ATIS work on all frequencies of the airbase.
-- The answer comes on the frequency that the player used.
--
-- The text-to-speech voice of the pilot does not repeat what the player just said. It is still used for calls via the F10 menu and for AI flights.
--
-- ## AIRBOSS
--
-- * `MARSHAL` "request marshal", `COMMENCE` "commencing", `REFUELING` "request refueling", `SPINNING` "spinning", `EMERGENCY` "declaring emergency"
-- * `MARSHAL_RADIO_CHECK`, `LSO_RADIO_CHECK` "radio check"
-- * `CARRIER_INFO` "carrier info", `WEATHER` "say weather", `STATUS` "my status", `GRADES` "my grades"
--
-- ## CTLD
--
-- * `LOAD_CRATES` "chief, load crates", `DROP_CRATES` "chief, drop crates": all crates, as "Load ALL" and "Drop ALL crates" in the menu
-- * `DROP_TROOPS` "chief, drop troops" or "chief, ropes ropes ropes", `EXTRACT_TROOPS` "chief, extract troops"
-- * `BUILD_CRATES` "chief, build crates", `REPAIR` "chief, repair crates", `PACK_CRATES` "chief, pack crates"
-- * `CARGO` "chief, say cargo", `OWN_SMOKE` "chief, pop smoke", `BEACON` "chief, drop beacon"
--
-- The CTLD checks height, speed, doors and zones as usual. It does so when the call was recognised, so **keep the hover for two or three seconds after the call**. To get troops or crates from the stock, use the F10 menu.
--
-- ## CSAR
--
-- * `SURVIVORS` "chief, list survivors", `ON_BOARD` "chief, who is on board"
-- * `SIGNAL_FLARE` "chief, request flare", `SIGNAL_SMOKE` "chief, request smoke", `STROBE` "chief, request strobe"
--
-- # Options
--
-- By default, players see a short text with the command that was understood. Switch it off with
--
--      voice.verbose=false
--
-- # Message Format
--
-- You only need this if you want to use your own speech recognition. All messages are JSON via UDP on the same PC (127.0.0.1).
--
-- Commands are received on port 10310, see @{#VOICECONTROL.New}. `unitid` is the ID that SRS reports for the unit of the player, `channel` is the ID of the channel. If the unit ID is not known, the player name
-- is used:
--
--      {"unitid": 16777472, "player": "Ghost", "channel": "Batumi Ground", "cmd": "TAXI"}
--
-- Without `channel`, the type of the facility can be given as `"facility": "AWACS"`, `"ATC"`, `"CARRIER"`, `"CTLD"` or `"CSAR"`. Then the facility in charge or the closest one is called. The command `SAY_AGAIN` shows "Say again?" to
-- the player.
--
-- Channels and players are sent to the next port (10311) every five seconds. `kind` is `AWACS`, `ATC`, `MARSHAL` or `LSO`, `freq` is in MHz. `players` has the names and the unit IDs:
--
--      {"type": "channels", "channels": [{"id": "Batumi Ground", "kind": "ATC", "side": 0, "freq": 262, "mod": 0}], "players": ["Ghost", 16777472]}
--
-- The intercom of an aircraft is a channel, too. Its `kind` is `CREW`, `mod` is 2 (intercom in SRS) and `unit` is the unit ID. `freq` has no meaning.
--
-- # Troubleshooting
--
-- Search for `VOICECONTROL` in the `dcs.log` file.
--
-- * *require/package are sanitized*: See prerequisites above.
-- * *cannot bind port*: The port is already used, *e.g.* by a second DCS on this PC or because `Start()` was called for two objects.
-- * *listening on ...*, but no line for a call: The script is not running, it did not recognise the call or the player was on another frequency.
-- * *player not in a unit*: The player is spectator or SRS does not know the unit of the player.
-- * *wrong frequency*: The request was made at the wrong station of the airbase.
--
-- @field #VOICECONTROL
VOICECONTROL = {
  ClassName = "VOICECONTROL",
  version   = "0.4.2",
  verbose   = true,
}

--- Allowed commands per facility: method name, optional argument, optional check.
-- @field #table Commands
VOICECONTROL.Commands = {
  AWACS = {
    CHECK_IN     = { "_CheckIn" },
    CHECK_OUT    = { "_CheckOut" },
    PICTURE      = { "_Picture" },
    BOGEY_DOPE   = { "_BogeyDope" },
    DECLARE      = { "_Declare" },
    SHOW_TASK    = { "_Showtask" },
    INFO         = { "_ShowAwacsInfo" },
    COMMIT       = { "_Commit",    nil, "cap" },
    UNABLE       = { "_Unable",    nil, "cap" },
    ABORT        = { "_TaskAbort", nil, "cap" },
    VID_HOSTILE  = { "_VID", "ENEMY",    "vid" },
    VID_NEUTRAL  = { "_VID", "NEUTRAL",  "vid" },
    VID_FRIENDLY = { "_VID", "FRIENDLY", "vid" },
  },
  ATC = {
    RADIO_CHECK     = { "_PlayerRadioCheck" },
    AIRBASE_INFO    = { "_PlayerInfoAirbase" },
    ATIS            = { "_PlayerInfoATIS" },
    TRAFFIC         = { "_PlayerInfoTraffic" },
    STARTUP         = { "_PlayerRequestStartup" },
    TAXI            = { "_PlayerRequestTaxi" },
    ABORT_TAXI      = { "_PlayerAbortTaxi" },
    TAKEOFF         = { "_PlayerRequestTakeoff" },
    ABORT_TAKEOFF   = { "_PlayerAbortTakeoff" },
    INBOUND         = { "_PlayerRequestInbound" },
    INBOUND_VISUAL  = { "_PlayerRequestVisual" },
    ABORT_INBOUND   = { "_PlayerAbortInbound" },
    VECTOR          = { "_PlayerVectorInbound" },
    HOLDING         = { "_PlayerHolding" },
    ABORT_HOLDING   = { "_PlayerAbortHolding" },
    DIRECT_APPROACH = { "_PlayerRequestDirectLanding" },
    CONFIRM_LANDING = { "_PlayerConfirmLanding" },
    ABORT_LANDING   = { "_PlayerAbortLanding" },
    PARKING         = { "_PlayerRequestParking" },
    CANCEL_PARKING  = { "_PlayerCancelParking" },
    ARRIVED         = { "_PlayerArrived" },
  },
  CARRIER = {
    MARSHAL             = { "_RequestMarshal" },
    COMMENCE            = { "_RequestCommence" },
    REFUELING           = { "_RequestRefueling" },
    SPINNING            = { "_RequestSpinning" },
    EMERGENCY           = { "_RequestEmergency" },
    LSO_RADIO_CHECK     = { "_LSORadioCheck" },
    MARSHAL_RADIO_CHECK = { "_MarshalRadioCheck" },
    CARRIER_INFO        = { "_DisplayCarrierInfo" },
    WEATHER             = { "_DisplayCarrierWeather" },
    STATUS              = { "_DisplayPlayerStatus" },
    GRADES              = { "_DisplayPlayerGrades" },
  },
  CTLD = {
    LOAD_CRATES    = { "_LoadCratesNearby", nil, "load" },
    DROP_CRATES    = { "_UnloadCrates",     nil, "crates" },
    DROP_TROOPS    = { "_UnloadTroops",     nil, "troops" },
    EXTRACT_TROOPS = { "_ExtractTroops",    nil, "troops" },
    BUILD_CRATES   = { "_BuildCrates",      nil, "build" },
    PACK_CRATES    = { "_PackCratesNearby", nil, "crates" }, -- Fix: new command, packs vehicles nearby into crates.
    REPAIR         = { "_RepairCrates",     nil, "build" },
    CARGO          = { "_ListCargo" },
    OWN_SMOKE      = { "SmokePositionNow", "UNIT" },
    BEACON         = { "DropBeaconNow",    "UNIT" },
  },
  CSAR = {
    SURVIVORS    = { "_DisplayActiveSAR" },
    ON_BOARD     = { "_CheckOnboard" },
    SIGNAL_FLARE = { "_SignalFlare" },
    SIGNAL_SMOKE = { "_Reqsmoke" },
    STROBE       = { "_ReqIRStrobe", nil, "strobe" },
  },
}

--- Modulation of the intercom in SRS. DCS has none.
-- @field #number Intercom
VOICECONTROL.Intercom = 2

--- FLIGHTCONTROL station a command belongs to. Without entry it is the station that is in charge of the flight.
-- @field #table Stations
VOICECONTROL.Stations = {
  STARTUP        = "Ground",
  TAXI           = "Ground",
  TAKEOFF        = "Tower",
  INBOUND        = "Approach",
  INBOUND_VISUAL = "Approach",
}

--- FLIGHTCONTROL commands accepted on every frequency: information, and what must never be refused.
-- @field #table AnyStation
VOICECONTROL.AnyStation = {
  AIRBASE_INFO = true, ATIS = true, TRAFFIC = true, CONFIRM_LANDING = true, CANCEL_PARKING = true, ABORT_TAXI = true,
  ABORT_TAKEOFF = true, ABORT_INBOUND = true, ABORT_HOLDING = true, ABORT_LANDING = true,
}

--- Create a new VOICECONTROL object.
-- @param #VOICECONTROL self
-- @param #number Port (Optional) UDP port on which commands are received. Default 10310. Channels and players are sent to the next port, i.e. 10311.
-- @param #string Host (Optional) Address to listen on. Default "127.0.0.1", so only this PC can send.
-- @return #VOICECONTROL self
function VOICECONTROL:New(Port, Host)
  local self = BASE:Inherit(self, BASE:New()) -- #VOICECONTROL
  self.port = Port or 10310
  self.host = Host or "127.0.0.1"
  self.lid  = string.format("VOICECONTROL %d | ", self.port)
  -- Fix: was always 10311, so a second object with its own port still sent to the script of the first one.
  self.infoport = self.port+1
  self.facilities = { AWACS = {}, ATC = {}, CARRIER = {}, CTLD = {}, CSAR = {} }
  return self
end

--- Add an AWACS that can be called by radio.
-- @param #VOICECONTROL self
-- @param Ops.AWACS#AWACS Awacs The AWACS object.
-- @return #VOICECONTROL self
function VOICECONTROL:AddAwacs(Awacs)
  table.insert(self.facilities.AWACS, Awacs)
  return self
end

--- Add an ATC that can be called by radio. This includes its ground, approach and departure frequencies.
-- @param #VOICECONTROL self
-- @param Ops.FlightControl#FLIGHTCONTROL FlightControl The FLIGHTCONTROL object.
-- @return #VOICECONTROL self
function VOICECONTROL:AddFlightControl(FlightControl)
  table.insert(self.facilities.ATC, FlightControl)
  return self
end

--- Add a carrier that can be called by radio, i.e. marshal and LSO.
-- @param #VOICECONTROL self
-- @param Ops.Airboss#AIRBOSS Airboss The AIRBOSS object.
-- @return #VOICECONTROL self
function VOICECONTROL:AddAirboss(Airboss)
  table.insert(self.facilities.CARRIER, Airboss)
  return self
end

--- Add a CTLD that can be called on the intercom.
-- @param #VOICECONTROL self
-- @param Ops.CTLD#CTLD Ctld The CTLD object.
-- @return #VOICECONTROL self
function VOICECONTROL:AddCtld(Ctld)
  table.insert(self.facilities.CTLD, Ctld)
  return self
end

--- Add a CSAR that can be called on the intercom.
-- @param #VOICECONTROL self
-- @param Ops.CSAR#CSAR Csar The CSAR object.
-- @return #VOICECONTROL self
function VOICECONTROL:AddCsar(Csar)
  table.insert(self.facilities.CSAR, Csar)
  return self
end

--- Start voice control. Opens the UDP port and checks for new commands. It stops automatically at the end of the mission.
-- @param #VOICECONTROL self
-- @return #VOICECONTROL self
function VOICECONTROL:Start()
  if self.udp then return self end
  if not (require and package) then
    self:E(self.lid.."require/package are sanitized, see MissionScripting.lua")
    return self
  end
  if not string.find(package.path, ".\\LuaSocket\\?.lua", 1, true) then
    package.path = package.path..";.\\LuaSocket\\?.lua;"
  end
  if not string.find(package.cpath, ".\\LuaSocket\\?.dll", 1, true) then
    package.cpath = package.cpath..";.\\LuaSocket\\?.dll;"
  end
  local udp = require("socket").udp()
  udp:settimeout(0) -- never block the sim
  local ok, err = udp:setsockname(self.host, self.port)
  if not ok then
    self:E(self.lid.."cannot bind port: "..tostring(err))
    udp:close()
    return self
  end
  self.udp = udp
  -- Own socket for sending: if nobody listens, Windows reports that on the socket that sent.
  self.info = require("socket").udp()
  self.info:settimeout(0)
  self.timer = TIMER:New(self._Poll, self)
  self.timer:Start(1, 0.2)
  self.infotimer = TIMER:New(self._SendInfo, self)
  self.infotimer:Start(2, 5)
  -- Free the port when the mission ends, else a restart cannot bind it.
  self:HandleEvent(EVENTS.MissionEnd, self._OnMissionEnd)
  self:I(self.lid.."listening on "..self.host..", version "..self.version)
  return self
end

--- Stop voice control and free the UDP port. It can be started again.
-- @param #VOICECONTROL self
-- @return #VOICECONTROL self
function VOICECONTROL:Stop()
  if self.timer then self.timer:Stop() self.timer = nil end
  if self.infotimer then self.infotimer:Stop() self.infotimer = nil end
  if self.udp then self.udp:close() self.udp = nil end
  if self.info then self.info:close() self.info = nil end
  return self
end

--- [Internal] Free the port at the end of the mission.
-- @param #VOICECONTROL self
-- @param Core.Event#EVENTDATA EventData Event data.
function VOICECONTROL:_OnMissionEnd(EventData)
  self:Stop()
end

--- [Internal] Read waiting packets, at most 10 per call.
-- @param #VOICECONTROL self
function VOICECONTROL:_Poll()
  for _ = 1, 10 do
    local data = self.udp and self.udp:receive()
    if not data then return end
    local ok, err = pcall(self._OnPacket, self, data)
    if not ok then self:E(self.lid.."error: "..tostring(err)) end
  end
end

--- [Internal] All radio channels: id, kind, side, freq (MHz), mod, facility.
-- @param #VOICECONTROL self
-- @return #table Channels.
function VOICECONTROL:_GetChannels()
  local channels = {}
  local function add(id, kind, facility, side, freqs, mods, station)
    if type(freqs) ~= "table" then freqs = { freqs } end
    for i, freq in ipairs(freqs) do
      local mod = type(mods) == "table" and (mods[i] or mods[1]) or mods
      -- Stations of one airbase that share a frequency are one channel, the first one counts.
      local known = false
      for _, c in ipairs(channels) do
        known = known or (station and c.facility == facility and math.abs(c.freq - freq) < 0.001 and c.mod == (mod or radio.modulation.AM))
      end
      if not known then channels[#channels + 1] = { id = i == 1 and id or id.."/"..i, kind = kind, side = side,
        freq = freq, mod = mod or radio.modulation.AM, facility = facility, station = station } end
    end
  end
  for i, awacs in ipairs(self.facilities.AWACS) do
    add("AWACS"..i, "AWACS", awacs, awacs.coalition, awacs.MultiFrequency or awacs.Frequency, awacs.MultiModulation or awacs.Modulation)
  end
  for _, atc in ipairs(self.facilities.ATC) do
    add(atc.airbasename, "ATC", atc, atc:GetCoalition(), atc.frequency, atc.modulation, "Tower")
    -- Ground, approach and departure can have their own frequencies (FLIGHTCONTROL 0.9.0 and later).
    for _, name in ipairs({ "Ground", "Approach", "Departure" }) do
      local station = atc.stations and atc.stations[name]
      if station then
        add(atc.airbasename.." "..name, "ATC", atc, atc:GetCoalition(), station.frequency, station.modulation, name)
      end
    end
  end
  for i, airboss in ipairs(self.facilities.CARRIER) do
    add("MARSHAL"..i, "MARSHAL", airboss, airboss:GetCoalition(), airboss.MarshalFreq, airboss.MarshalModu)
    add("LSO"..i, "LSO", airboss, airboss:GetCoalition(), airboss.LSOFreq, airboss.LSOModu)
  end
  return channels
end

--- [Internal] Warn once about each pair of channels that cannot be told apart.
-- Stations of the same airbase may share a frequency, as the FLIGHTCONTROL is the same.
-- @param #VOICECONTROL self
-- @param #table Channels Channels.
function VOICECONTROL:_CheckChannels(Channels)
  self.warned = self.warned or {}
  for i = 1, #Channels do
    for j = i + 1, #Channels do
      local a, b = Channels[i], Channels[j]
      local sameside = a.side == b.side or a.side == 0 or b.side == 0
      local pair = a.id.." and "..b.id
      local samefacility = a.facility == b.facility and a.kind == b.kind
      if sameside and not samefacility and a.mod == b.mod and math.abs(a.freq - b.freq) < 0.001 and not self.warned[pair] then
        self.warned[pair] = true
        self:E(self.lid..string.format("WARNING: %s share %.3f MHz, calls go to %s", pair, a.freq, a.id))
      end
    end
  end
end

--- [Internal] Tell the script which channels and players exist. Repeated, so start order does not matter.
-- @param #VOICECONTROL self
function VOICECONTROL:_SendInfo()
  if not self.info then return end
  local ok, err = pcall(function()
    local channels = self:_GetChannels()
    self:_CheckChannels(channels)
    self.channels = {}
    local message = { type = "channels", channels = {}, players = {} }
    for _, side in ipairs({ coalition.side.BLUE, coalition.side.RED, coalition.side.NEUTRAL }) do
      for _, dcsunit in pairs(coalition.getPlayers(side) or {}) do
        local id = self:_ObjectID(dcsunit)
        table.insert(message.players, dcsunit:getPlayerName())
        table.insert(message.players, id)
        -- The intercom of everyone who has the F10 menu of a CTLD or CSAR.
        local name = dcsunit:getName()
        if id and (self:_FindCrewFacility("CTLD", name) or self:_FindCrewFacility("CSAR", name)) then
          table.insert(channels, { id = "CREW "..id, kind = "CREW", side = side, freq = 0, mod = VOICECONTROL.Intercom, unit = id })
        end
      end
    end
    for _, c in ipairs(channels) do
      self.channels[c.id] = c
      table.insert(message.channels, { id = c.id, kind = c.kind, side = c.side, freq = c.freq, mod = c.mod, unit = c.unit })
    end
    self.info:sendto(net.lua2json(message), "127.0.0.1", self.infoport)
  end)
  if not ok then self:E(self.lid.."error: "..tostring(err)) end
end

--- [Internal] SRS uses the runtime object ID of the unit, not the mission unit ID.
-- @param #VOICECONTROL self
-- @param DCS#Unit DcsUnit The unit.
-- @return #number Object ID or `nil`.
function VOICECONTROL:_ObjectID(DcsUnit)
  local ok, id = pcall(DcsUnit.getObjectID, DcsUnit)
  return ok and tonumber(id) or nil
end

--- [Internal] Find the living unit of a player.
-- @param #VOICECONTROL self
-- @param #string PlayerName Name of the player.
-- @param #number ObjectID (Optional) Object ID of the unit.
-- @return Wrapper.Unit#UNIT The unit or `nil`.
function VOICECONTROL:_FindPlayerUnit(PlayerName, ObjectID)
  if ObjectID and ObjectID ~= 0 then
    for _, side in ipairs({ coalition.side.BLUE, coalition.side.RED, coalition.side.NEUTRAL }) do
      for _, dcsunit in pairs(coalition.getPlayers(side) or {}) do
        if self:_ObjectID(dcsunit) == ObjectID then
          return UNIT:FindByName(dcsunit:getName())
        end
      end
    end
  end
  for _, side in ipairs({ coalition.side.BLUE, coalition.side.RED, coalition.side.NEUTRAL }) do
    for _, dcsunit in pairs(coalition.getPlayers(side) or {}) do
      if dcsunit:getPlayerName() == PlayerName then
        return UNIT:FindByName(dcsunit:getName())
      end
    end
  end
end

--- [Internal] Find the CTLD or CSAR which has an F10 menu for a unit.
-- @param #VOICECONTROL self
-- @param #string Kind Type of the facility: "CTLD" or "CSAR".
-- @param #string UnitName Name of the unit.
-- @return #table The CTLD or CSAR object or `nil`.
function VOICECONTROL:_FindCrewFacility(Kind, UnitName)
  for _, facility in ipairs(self.facilities[Kind]) do
    local units = Kind == "CTLD" and facility.CtldUnits or facility.csarUnits
    if units and units[UnitName] then return facility end
  end
  return nil
end

--- [Internal] Choose the facility: same coalition, then the ATC in control of the flight, then the nearest.
-- @param #VOICECONTROL self
-- @param #string Kind Type of the facility: "AWACS", "ATC", "CARRIER", "CTLD" or "CSAR".
-- @param Wrapper.Unit#UNIT Unit Unit of the player.
-- @param Wrapper.Group#GROUP Group Group of the player.
-- @return #table The object or `nil`.
function VOICECONTROL:_FindFacility(Kind, Unit, Group)
  if Kind == "CTLD" or Kind == "CSAR" then return self:_FindCrewFacility(Kind, Unit:GetName()) end
  local side = Unit:GetCoalition()
  if Kind == "AWACS" then
    for _, awacs in ipairs(self.facilities.AWACS) do
      if awacs.coalition == side then return awacs end
    end
    return nil
  end
  local flight = Kind == "ATC" and _DATABASE:GetOpsGroup(Group:GetName()) or nil
  local best, bestdist
  for _, facility in ipairs(self.facilities[Kind]) do
    local fside = facility:GetCoalition()
    if fside == side or (Kind == "ATC" and fside == coalition.side.NEUTRAL) then
      if flight and facility:IsControlling(flight) then return facility end
      local dist = Unit:GetCoordinate():Get2DDistance(facility:GetCoordinate())
      if not bestdist or dist < bestdist then best, bestdist = facility, dist end
    end
  end
  return best
end

--- [Internal] Same conditions as the F10 menus of AWACS, CTLD and CSAR.
-- @param #VOICECONTROL self
-- @param #string Check Condition: "cap", "vid", "troops", "crates", "load", "build", "strobe" or `nil`.
-- @param #table Facility The AWACS, CTLD or CSAR.
-- @param Wrapper.Unit#UNIT Unit Unit of the player.
-- @return #boolean If `true`, the command can be used.
function VOICECONTROL:_IsAllowed(Check, Facility, Unit)
  if not Check then return true end
  if Check == "cap" then return Facility.PlayerCapAssignment and true or false end
  if Check == "vid" then
    return Facility.AwacsROE == AWACS.ROE.POLICE or Facility.AwacsROE == AWACS.ROE.VID
  end
  if Check == "strobe" then return Facility.AllowIRStrobe and true or false end
  local capabilities = Facility:_GetUnitCapabilities(Unit)
  if Check == "troops" then return capabilities.troops and true or false end
  if not capabilities.crates then return false end
  if Check == "build" then return not Facility.nobuildmenu end
  -- The C-130J has its own way to load crates.
  if Check == "load" then return not Facility:IsC130J(Unit) end
  return true
end

--- [Internal] Call a CTLD method. With hover auto loading, the CTLD does not tell if there are no crates to load, as it tries all the time.
-- A player who asks has to get an answer.
-- @param #VOICECONTROL self
-- @param #function Method Function of the CTLD.
-- @param Ops.CTLD#CTLD Ctld The CTLD.
-- @param Wrapper.Group#GROUP Group Group of the player.
-- @param Wrapper.Unit#UNIT Unit Unit of the player.
function VOICECONTROL:_CallCtld(Method, Ctld, Group, Unit)
  local autoload = Ctld.hoverautoloading
  Ctld.hoverautoloading = false
  local ok, err = pcall(Method, Ctld, Group, Unit)
  Ctld.hoverautoloading = autoload
  if not ok then error(err, 0) end
end

--- [Internal] Check if a FLIGHTCONTROL station can be heard on a channel.
-- @param #VOICECONTROL self
-- @param Ops.FlightControl#FLIGHTCONTROL Facility The FLIGHTCONTROL.
-- @param #string Station Name of the station, e.g. "Ground".
-- @param #table Channel The channel.
-- @return #boolean If `true`, the station uses this channel.
function VOICECONTROL:_IsOnChannel(Facility, Station, Channel)
  local freqs, mods = Facility:GetStationFrequency(Station)
  if type(freqs) ~= "table" then freqs = { freqs } end
  for i, freq in ipairs(freqs) do
    local mod = type(mods) == "table" and (mods[i] or mods[1]) or mods or radio.modulation.AM
    if math.abs(freq - Channel.freq) < 0.001 and mod == Channel.mod then return true end
  end
  return false
end

--- [Internal] The answer comes on the frequency of the station in charge, so a call on another one would seem to be ignored.
-- Tell the player on the frequency that was used which station to contact.
-- @param #VOICECONTROL self
-- @param #string Command The command.
-- @param #table Channel The channel used by the player.
-- @param Ops.FlightControl#FLIGHTCONTROL Facility The FLIGHTCONTROL.
-- @param #string GroupName Name of the player group.
-- @return #boolean If `true`, the call was on the wrong frequency.
function VOICECONTROL:_IsWrongStation(Command, Channel, Facility, GroupName)
  -- Nothing to check without own station frequencies (also FLIGHTCONTROL before 0.9.0).
  if VOICECONTROL.AnyStation[Command] or type(Facility.stations) ~= "table" or not next(Facility.stations) then return false end
  local flight = _DATABASE:GetOpsGroup(GroupName)
  if not flight then return false end
  local station = VOICECONTROL.Stations[Command] or Facility:_GetStation(flight)
  if self:_IsOnChannel(Facility, station, Channel) then return false end
  local contact = Facility:_GetContactText(flight, Channel.station, station)
  if contact == "" then return false end
  Facility:TransmissionTower(string.format("%s, %s%s.", Facility:_GetCallsignName(flight), Facility.alias, contact), flight, nil, Channel.station)
  return true
end

--- [Internal] Call a FLIGHTCONTROL method. The player has just said the call, so the TTS pilot stays silent.
-- Only for this call: AI flights and calls via the F10 menu keep their TTS voice.
-- @param #VOICECONTROL self
-- @param #function Method Function of the FLIGHTCONTROL.
-- @param Ops.FlightControl#FLIGHTCONTROL Facility The FLIGHTCONTROL.
-- @param #string GroupName Name of the player group.
function VOICECONTROL:_CallWithoutPilotVoice(Method, Facility, GroupName)
  local flight = _DATABASE:GetOpsGroup(GroupName)
  local playerdata = flight and flight._GetPlayerData and flight:_GetPlayerData()
  local myvoice = playerdata and playerdata.myvoice
  if playerdata then playerdata.myvoice = false end
  local ok, err = pcall(Method, Facility, GroupName)
  if playerdata then playerdata.myvoice = myvoice end
  if not ok then error(err, 0) end
end

--- [Internal] Call a FLIGHTCONTROL method and let it answer on the frequency the player used.
-- Otherwise, the answer to e.g. an ATIS request at tower comes on ground while the player is parking.
-- If the station in charge shares this frequency, it answers under its own name.
-- @param #VOICECONTROL self
-- @param #table Channel The channel used by the player.
-- @param #function Method Function of the FLIGHTCONTROL.
-- @param Ops.FlightControl#FLIGHTCONTROL Facility The FLIGHTCONTROL.
-- @param #string GroupName Name of the player group.
function VOICECONTROL:_CallOnStation(Channel, Method, Facility, GroupName)
  local flight = _DATABASE:GetOpsGroup(GroupName)
  local transmit = Facility.TransmissionTower
  local own = rawget(Facility, "TransmissionTower")
  Facility.TransmissionTower = function(fc, text, toflight, delay, station)
    if toflight and toflight == flight and not self:_IsOnChannel(fc, station or fc:_GetStation(flight), Channel) then
      station = Channel.station
    end
    return transmit(fc, text, toflight, delay, station)
  end
  local ok, err = pcall(self._CallWithoutPilotVoice, self, Method, Facility, GroupName)
  Facility.TransmissionTower = own
  if not ok then error(err, 0) end
end

--- [Internal] Handle one packet.
-- @param #VOICECONTROL self
-- @param #string Data JSON text.
function VOICECONTROL:_OnPacket(Data)
  local ok, msg = pcall(net.json2lua, Data)
  if not ok or type(msg) ~= "table" or type(msg.player) ~= "string" then
    self:E(self.lid.."bad packet")
    return
  end
  local unit = self:_FindPlayerUnit(msg.player, tonumber(msg.unitid))
  if not unit then
    self:E(self.lid.."player not in a unit: "..msg.player)
    return
  end
  local group = unit:GetGroup()

  if msg.cmd == "SAY_AGAIN" then
    MESSAGE:New("Say again?", 5, "Voice"):ToGroup(group)
    return
  end

  -- From SRS: the frequency already names the exact facility.
  local channel = msg.channel and self.channels and self.channels[msg.channel]
  if msg.channel then
    if not channel then
      self:E(self.lid.."unknown channel")
      return
    end
    msg.facility = (channel.kind == "MARSHAL" or channel.kind == "LSO") and "CARRIER" or channel.kind
    -- The intercom belongs to CTLD and CSAR, the command tells which one is meant.
    if channel.kind == "CREW" then msg.facility = VOICECONTROL.Commands.CSAR[msg.cmd] and "CSAR" or "CTLD" end
  end

  local commands = VOICECONTROL.Commands[msg.facility]
  local command  = commands and commands[msg.cmd]
  if not command then
    self:E(self.lid.."unknown command")
    return
  end

  local facility
  if channel and channel.kind ~= "CREW" then
    local side = channel.side
    facility = (side == unit:GetCoalition() or side == coalition.side.NEUTRAL) and channel.facility or nil
  else
    facility = self:_FindFacility(msg.facility, unit, group)
  end
  if not facility then
    MESSAGE:New("No "..msg.facility.." available.", 5, "Voice"):ToGroup(group)
    return
  end
  if not self:_IsAllowed(command[3], facility, unit) then
    MESSAGE:New(msg.cmd.." is not available.", 5, "Voice"):ToGroup(group)
    return
  end

  if self.verbose then
    MESSAGE:New((channel and channel.kind ~= "CREW" and channel.id or msg.facility)..": "..msg.cmd, 5, "Voice"):ToGroup(group)
  end
  self:I(self.lid..msg.player.." -> "..msg.facility.." "..msg.cmd)

  -- AWACS takes the GROUP, FLIGHTCONTROL the group name, AIRBOSS and CSAR the unit name, CTLD the GROUP and the UNIT or only the UNIT.
  local method = facility[command[1]]
  if not method then
    -- Older MOOSE version.
    MESSAGE:New(msg.cmd.." is not available.", 5, "Voice"):ToGroup(group)
    return
  end
  if msg.facility == "AWACS" then
    method(facility, group, command[2] and AWACS.IFF[command[2]] or nil)
  elseif msg.facility == "ATC" then
    if channel and self:_IsWrongStation(msg.cmd, channel, facility, group:GetName()) then
      self:I(self.lid.."wrong frequency: "..channel.id)
      return
    end
    if channel and type(facility.stations) == "table" and next(facility.stations) then
      self:_CallOnStation(channel, method, facility, group:GetName())
    else
      self:_CallWithoutPilotVoice(method, facility, group:GetName())
    end
  elseif msg.facility == "CTLD" then
    if command[2] == "UNIT" then
      method(facility, unit)
    else
      self:_CallCtld(method, facility, group, unit)
    end
  else
    method(facility, unit:GetName())
  end
end
