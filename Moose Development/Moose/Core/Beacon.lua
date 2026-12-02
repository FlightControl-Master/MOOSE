--- **Core** - TACAN and other beacons.
-- 
-- ===
-- 
-- ## Features:
-- 
--   * Provide beacon functionality to assist pilots.
--
-- ===
--
-- ### [Demo Missions](https://github.com/FlightControl-Master/MOOSE_Demos/tree/master/Core/Beacon)
--
-- ===
--
-- ### Authors: Hugues "Grey_Echo" Bousquet, funkyfranky
--
-- @module Core.Beacon
-- @image Core_Radio.JPG

--- *In order for the light to shine so brightly, the darkness must be present.* -- Francis Bacon
-- 
-- Obtain a BEACON with @{Wrapper.Positionable#POSITIONABLE.GetBeacon}(). Keep the returned object for later calls because `GetBeacon()` creates a new instance each time.
--
-- ## Controller beacons
--
-- TACAN, ICLS and Link4 use the controller of a @{Wrapper.Controllable#CONTROLLABLE} that supports the selected system.
--
-- * @{#BEACON.ActivateTACAN}() selects the TACAN system for an aircraft or other supported controllable. Stop it with @{Wrapper.Controllable#CONTROLLABLE.CommandDeactivateBeacon}() on the controllable.
-- * @{#BEACON.ActivateICLS}() starts ICLS on a supported aircraft carrier. Stop it with @{Wrapper.Controllable#CONTROLLABLE.CommandDeactivateICLS}() on the controllable.
-- * @{#BEACON.ActivateLink4}() starts Link4 on a supported aircraft carrier. Stop it with @{Wrapper.Controllable#CONTROLLABLE.CommandDeactivateLink4}() on the controllable.
--
-- A positive duration schedules a stop in seconds. A duration of `0` or less stops the beacon immediately after activation. Omit the duration to leave the beacon running until stopped.
-- Reactivating the same system on the same BEACON instance makes the earlier scheduled stop ineffective, even when the new call omits the duration.
-- The legacy @{#BEACON.AATACAN}() counts as TACAN and shares the scheduled stop with @{#BEACON.ActivateTACAN}().
--
-- ## General-purpose radio beacons
--
-- @{#BEACON.RadioBeacon}() broadcasts a looped mission audio file from the position of a @{Wrapper.Positionable#POSITIONABLE} at activation.
-- The transmission stays at that location. A successful start replaces the current transmission of this BEACON.
-- Use @{#BEACON.StopRadioBeacon}() to stop the transmission manually.
-- 
-- @type BEACON
-- @field #string ClassName Name of the class "BEACON".
-- @field Wrapper.Positionable#POSITIONABLE Positionable The source of the beacon. Controller beacons require a supported CONTROLLABLE.
-- @field #string name Name of the positionable.
-- @field #string BeaconName Name of the current radio transmission, or `nil` if none is running.
-- @field #number UniqueName Shared counter used to name radio transmissions.
-- @field #table StopTokens Token of the latest scheduled stop for each beacon system ("TACAN", "ICLS", "Link4").
-- @extends Core.Base#BASE
BEACON = {
  ClassName    = "BEACON",
  Positionable = nil,
  name         = nil,
  UniqueName = 0, 
}

--- Beacon types supported by DCS. 
-- @type BEACON.Type
-- @field #number NULL
-- @field #number VOR
-- @field #number DME
-- @field #number VOR_DME
-- @field #number TACAN TACtical Air Navigation system.
-- @field #number VORTAC
-- @field #number RSBN
-- @field #number BROADCAST_STATION
-- @field #number HOMER
-- @field #number AIRPORT_HOMER
-- @field #number AIRPORT_HOMER_WITH_MARKER
-- @field #number ILS_FAR_HOMER
-- @field #number ILS_NEAR_HOMER
-- @field #number ILS_LOCALIZER
-- @field #number ILS_GLIDESLOPE
-- @field #number PRMG_LOCALIZER
-- @field #number PRMG_GLIDESLOPE
-- @field #number ICLS Same as ICLS glideslope.
-- @field #number ICLS_LOCALIZER
-- @field #number ICLS_GLIDESLOPE
-- @field #number NAUTICAL_HOMER
BEACON.Type={
  NULL                      = 0, 
  VOR                       = 1,
  DME                       = 2,
  VOR_DME                   = 3, 
  TACAN                     = 4,
  VORTAC                    = 5, 
  RSBN                      = 128,
  BROADCAST_STATION         = 1024,
  HOMER                     = 8,
  AIRPORT_HOMER             = 4104,
  AIRPORT_HOMER_WITH_MARKER = 4136,
  ILS_FAR_HOMER             = 16408,
  ILS_NEAR_HOMER            = 16424,
  ILS_LOCALIZER             = 16640,
  ILS_GLIDESLOPE            = 16896,
  PRMG_LOCALIZER            = 33024,
  PRMG_GLIDESLOPE           = 33280,
  ICLS                      = 131584, --leaving this in here but it is the same as ICLS_GLIDESLOPE
  ICLS_LOCALIZER            = 131328,
  ICLS_GLIDESLOPE           = 131584,
  NAUTICAL_HOMER            = 65536,
}

--- Beacon systems supported by DCS. https://wiki.hoggitworld.com/view/DCS_command_activateBeacon
-- @type BEACON.System
-- @field #number PAR_10 ?
-- @field #number RSBN_5 Russian VOR/DME system.
-- @field #number TACAN TACtical Air Navigation system on ground.
-- @field #number TACAN_TANKER_X TACtical Air Navigation system for tankers on X band.
-- @field #number TACAN_TANKER_Y TACtical Air Navigation system for tankers on Y band.
-- @field #number VOR Very High Frequency Omni-Directional Range
-- @field #number ILS_LOCALIZER ILS localizer
-- @field #number ILS_GLIDESLOPE ILS glide slope.
-- @field #number PRMG_LOCALIZER PRMG localizer.
-- @field #number PRMG_GLIDESLOPE PRMG glide slope.
-- @field #number BROADCAST_STATION Broadcast station.
-- @field #number VORTAC Radio-based navigational aid for aircraft pilots consisting of a co-located VHF omni-directional range (VOR) beacon and a tactical air navigation system (TACAN) beacon.
-- @field #number TACAN_AA_MODE_X TACtical Air Navigation for aircraft on X band.
-- @field #number TACAN_AA_MODE_Y TACtical Air Navigation for aircraft on Y band.
-- @field #number VORDME Radio beacon that combines a VHF omnidirectional range (VOR) with a distance measuring equipment (DME).
-- @field #number ICLS_LOCALIZER Carrier landing system.
-- @field #number ICLS_GLIDESLOPE Carrier landing system.
BEACON.System={
  PAR_10            = 1,
  RSBN_5            = 2,
  TACAN             = 3,
  TACAN_TANKER_X    = 4,
  TACAN_TANKER_Y    = 5,
  VOR               = 6,
  ILS_LOCALIZER     = 7,
  ILS_GLIDESLOPE    = 8,
  PRMG_LOCALIZER    = 9,
  PRMG_GLIDESLOPE   = 10,
  BROADCAST_STATION = 11,
  VORTAC            = 12,
  TACAN_AA_MODE_X   = 13,
  TACAN_AA_MODE_Y   = 14,
  VORDME            = 15,
  ICLS_LOCALIZER    = 16,
  ICLS_GLIDESLOPE   = 17,
}

--- Creates an inactive BEACON for the given positionable.
-- @{Wrapper.Positionable#POSITIONABLE.GetBeacon}() also creates a new instance.
-- @param #BEACON self
-- @param Wrapper.Positionable#POSITIONABLE Positionable Source object for the beacon.
-- @return #BEACON The new beacon, or `nil` if the provided object has no position.
function BEACON:New(Positionable)

  -- Inherit BASE.
  local self=BASE:Inherit(self, BASE:New()) --#BEACON

  -- Debug.
  self:F(Positionable)

  -- Set positionable.
  if Positionable:GetPointVec2() then -- It's stupid, but the only way I found to make sure positionable is valid
    self.Positionable = Positionable
    self.name=Positionable:GetName()
    self.StopTokens={}
    self:I(string.format("New BEACON %s", tostring(self.name)))
    return self
  end

  self:E({"The passed positionable is invalid, no BEACON created", Positionable})
  return nil
end

--- Activates TACAN on a supported controllable.
-- @param #BEACON self
-- @param #number Channel TACAN channel number, such as `10` for `10Y`.
-- @param #string Mode (Optional) TACAN mode `X` or `Y`. Defaults to `Y`.
-- @param #string Message (Optional) Beacon identification callsign.
-- @param #boolean Bearing (Optional) Pass `true` to request bearing information on supported controllables.
-- @param #number Duration (Optional) Seconds until deactivation. A value of `0` or less stops immediately. Omit to keep the beacon running until stopped.
-- @return #BEACON self
-- @usage
-- -- Let's create a TACAN Beacon for a tanker
-- local myUnit = UNIT:FindByName("MyUnit") 
-- local myBeacon = myUnit:GetBeacon() -- Creates the beacon
-- 
-- myBeacon:ActivateTACAN(20, "Y", "TEXACO", true) -- Activate the beacon
function BEACON:ActivateTACAN(Channel, Mode, Message, Bearing, Duration)
  self:T({channel=Channel, mode=Mode, callsign=Message, bearing=Bearing, duration=Duration})

  Mode=Mode or "Y"

  -- Get frequency.
  local Frequency=UTILS.TACANToFrequency(Channel, Mode)

  -- Check.
  if not Frequency then 
    self:E({"The passed TACAN channel is invalid, the BEACON is not emitting"})
    return self
  end

  -- Beacon type.
  local Type=BEACON.Type.TACAN

  -- Beacon system.  
  local System=BEACON.System.TACAN

  -- Check if unit is an aircraft and set system accordingly.
  local AA=self.Positionable:IsAir()


  if AA then
    System=5 --NOTE: 5 is how you cat the correct tanker behaviour! --BEACON.System.TACAN_TANKER
    -- Check if "Y" mode is selected for aircraft.
    if Mode=="X" then
      --self:E({"WARNING: The POSITIONABLE you want to attach the AA Tacan Beacon is an aircraft: Mode should Y!", self.Positionable})
      System=BEACON.System.TACAN_TANKER_X
    else
      System=BEACON.System.TACAN_TANKER_Y
    end
  end

  -- Attached unit.
  local UnitID=self.Positionable:GetID()

  -- Debug.
  self:I({string.format("BEACON Activating TACAN %s: Channel=%d%s, Morse=%s, Bearing=%s, Duration=%s!", tostring(self.name), Channel, Mode, tostring(Message), tostring(Bearing), tostring(Duration))})

  -- Start beacon.
  self.Positionable:CommandActivateBeacon(Type, System, Frequency, UnitID, Channel, Mode, AA, Message, Bearing)

  -- Schedule the stop of the beacon, replacing an earlier one.
  self:_ScheduleStop("TACAN", Duration, function() self.Positionable:CommandDeactivateBeacon() end)

  return self
end

--- Activates ICLS on a supported aircraft carrier.
-- @param #BEACON self
-- @param #number Channel ICLS channel.
-- @param #string Callsign Beacon identification passed to the controller.
-- @param #number Duration (Optional) Seconds until deactivation. A value of `0` or less stops immediately. Omit to keep the beacon running until stopped.
-- @return #BEACON self
function BEACON:ActivateICLS(Channel, Callsign, Duration)
  self:F({Channel=Channel, Callsign=Callsign, Duration=Duration})

  -- Attached unit.
  local UnitID=self.Positionable:GetID()

  -- Debug
  self:T2({"ICLS BEACON started!"})

  -- Start beacon.
  self.Positionable:CommandActivateICLS(Channel, UnitID, Callsign)

  -- Schedule the stop of the beacon, replacing an earlier one.
  self:_ScheduleStop("ICLS", Duration, function() self.Positionable:CommandDeactivateICLS() end)

  return self
end

--- Activates Link4 on a supported aircraft carrier.
-- @param #BEACON self
-- @param #number Frequency (Optional) Link4 frequency in MHz. Defaults to `336`.
-- @param #string Morse (Optional) Beacon identification. Defaults to `"LNK"`.
-- @param #number Duration (Optional) Seconds until deactivation. A value of `0` or less stops immediately. Omit to keep the beacon running until stopped.
-- @return #BEACON self
function BEACON:ActivateLink4(Frequency, Morse, Duration)
  self:F({Frequency=Frequency, Morse=Morse, Duration=Duration})

  -- Attached unit.
  local UnitID=self.Positionable:GetID()

  -- Debug
  self:T2({"LINK4 BEACON started!"})

  -- Start beacon.
  self.Positionable:CommandActivateLink4(Frequency,UnitID,Morse)

  -- Schedule the stop of the beacon, replacing an earlier one.
  self:_ScheduleStop("Link4", Duration, function() self.Positionable:CommandDeactivateLink4() end)

  return self
end

--- DEPRECATED: Please use @{#BEACON.ActivateTACAN}() instead.
-- Activates a TACAN BEACON on an Aircraft.
-- @param #BEACON self
-- @param #number TACANChannel TACAN channel number. This legacy method uses `Y` mode.
-- @param #string Message The Message that is going to be coded in Morse and broadcasted by the beacon
-- @param #boolean Bearing (Optional) Pass `true` to request bearing information on supported aircraft.
-- @param #number BeaconDuration (Optional) Seconds until deactivation. A value of `0` or less stops immediately. Omit to keep the beacon running until stopped.
-- @return #BEACON self
-- @usage
-- -- Let's create a TACAN Beacon for a tanker
-- local myUnit = UNIT:FindByName("MyUnit") 
-- local myBeacon = myUnit:GetBeacon() -- Creates the beacon
-- 
-- myBeacon:AATACAN(20, "TEXACO", true) -- Activate the beacon
function BEACON:AATACAN(TACANChannel, Message, Bearing, BeaconDuration)
  self:F({TACANChannel, Message, Bearing, BeaconDuration})
  self:E("This method is DEPRECATED! Please use ActivateTACAN() instead.")

  local IsValid = true

  if not self.Positionable:IsAir() then
    self:E({"The POSITIONABLE you want to attach the AA Tacan Beacon is not an aircraft ! The BEACON is not emitting", self.Positionable})
    IsValid = false
  end

  local Frequency = self:_TACANToFrequency(TACANChannel, "Y")
  if not Frequency then 
    self:E({"The passed TACAN channel is invalid, the BEACON is not emitting"})
    IsValid = false
  end

  -- I'm using the beacon type 4 (BEACON_TYPE_TACAN). For System, I'm using 5 (TACAN_TANKER_MODE_Y) if the bearing shows its bearing or 14 (TACAN_AA_MODE_Y) if it does not
  local System
  if Bearing then
    System = BEACON.System.TACAN_TANKER_Y
  else
    System = BEACON.System.TACAN_AA_MODE_Y
  end

  if IsValid then -- Starts the BEACON
    self:T2({"AA TACAN BEACON started !"})
    self.Positionable:SetCommand({
      id = "ActivateBeacon",
      params = {
        type = BEACON.Type.TACAN,
        system = System,
        callsign = Message,
        AA = true,
        frequency = Frequency,
        bearing = Bearing,
        modeChannel = "Y",
        }
      })

    -- Schedule the stop of the beacon, replacing an earlier one.
    self:_ScheduleStop("TACAN", BeaconDuration, function() self:StopAATACAN() end)
  end

  return self
end

--- Stops the active TACAN beacon of the controllable. Counterpart of the legacy @{#BEACON.AATACAN}() method.
-- This also stops a beacon started with @{#BEACON.ActivateTACAN}(), because DCS deactivates any active beacon of the controllable.
-- @param #BEACON self
-- @return #BEACON self
function BEACON:StopAATACAN()
  self:F()
  self.Positionable:SetCommand({
    id = 'DeactivateBeacon',
    params = {}
  })
  return self
end

--- Starts a looped radio transmission at the positionable's current location using `trigger.action.radioTransmission()`.
-- Receiver support depends on the DCS module and its radio equipment.
--
-- * **Mi-8**
--   * R-828, 20–60 MHz
--   * ARK-UD, 100–150 MHz AM
--     Presets 1 through 6 in kHz are 114166, 114333, 114583, 121500, 123100 and 124100.
--   * ARK-9, 150–1300 kHz
-- * **Huey**
--   * AN/ARC-131, 30–76 MHz FM
--
-- A successful start replaces any active radio transmission on this BEACON. Invalid parameters or an unavailable position leave the current transmission running.
-- @param #BEACON self
-- @param #string FileName Mission audio file ending in `.ogg` or `.wav`. The extension is checked without regard to case. A name without `l10n/DEFAULT/` is prefixed with it.
-- @param #number Frequency Frequency in MHz, e.g. `0.4` for 400 kHz.
-- @param #number Modulation (Optional) `radio.modulation.AM` or `radio.modulation.FM`. Defaults to AM.
-- @param #number Power Transmitter power in watts.
-- @param #number BeaconDuration (Optional) Seconds until the scheduled stop. A value of `0` or less stops immediately. Omit to keep transmitting until the beacon is stopped or replaced.
-- @return #BEACON self
-- @usage
-- -- Broadcast a mission sound file for five minutes from Unit1's current location.
-- local UnitInDistress = UNIT:FindByName("Unit1")
-- local UnitBeacon = UnitInDistress:GetBeacon()
-- UnitBeacon:RadioBeacon("MySoundFileSOS.ogg", 40, radio.modulation.FM, 20, 300)
function BEACON:RadioBeacon(FileName, Frequency, Modulation, Power, BeaconDuration)
  self:F({FileName, Frequency, Modulation, Power, BeaconDuration})
  local IsValid = false
  
  Modulation = Modulation or radio.modulation.AM
  
  -- Check the filename
  if type(FileName) == "string" then
    -- The file must end with .ogg or .wav, in any letter case.
    local Name = FileName:lower()
    if Name:find("%.ogg$") or Name:find("%.wav$") then
      if not FileName:find("l10n/DEFAULT/", 1, true) then
        FileName = "l10n/DEFAULT/" .. FileName
      end
      IsValid = true
    end
  end
  if not IsValid then
    self:E({"File name invalid. Maybe something wrong with the extension? ", FileName})
  end

  -- Check the Frequency
  if type(Frequency) ~= "number" and IsValid then
    self:E({"Frequency invalid. ", Frequency})
    IsValid = false
  end

  -- Check the modulation
  if Modulation ~= radio.modulation.AM and Modulation ~= radio.modulation.FM and IsValid then --TODO Maybe make this future proof if ED decides to add an other modulation ?
    self:E({"Modulation is invalid. Use DCS's enum radio.modulation.", Modulation})
    IsValid = false
  end

  -- Check the Power
  if type(Power) ~= "number" and IsValid then
    self:E({"Power is invalid. ", Power})
    IsValid = false
  end

  -- Check the position. It is nil if the DCS object no longer exists.
  local Vec3 = IsValid and self.Positionable:GetPositionVec3() or nil
  if IsValid and not Vec3 then
    self:E({"Position of the beacon unit unavailable, the BEACON is not emitting", self.name})
    IsValid = false
  end

  if IsValid then
    -- Convert the validated parameters.
    Frequency = Frequency * 1000000 -- Conversion to Hz
    Power = math.floor(math.abs(Power)) --TODO Find what is the maximum power allowed by DCS and limit power to that

    self:T2({"Activating Beacon on ", Frequency, Modulation})

    -- A BEACON runs one radio transmission. Stop the previous one, so it does not keep running without a name to stop it.
    if self.BeaconName then
      self:StopRadioBeacon()
    end

    -- Note that this is looped. I have to give this transmission a unique name, I use the class ID
    BEACON.UniqueName = BEACON.UniqueName + 1
    local BeaconName = "MooseBeacon"..tostring(BEACON.UniqueName)
    self.BeaconName = BeaconName
    trigger.action.radioTransmission(FileName, Vec3, Modulation, true, Frequency, Power, BeaconName)

    -- Without delay, stop at once like the controller beacons.
    if BeaconDuration and BeaconDuration <= 0 then
      self:StopRadioBeacon()
    elseif BeaconDuration then -- Schedule the stop of the BEACON if asked by the MD
      SCHEDULER:New( nil,
        function()
          -- Only stop the transmission started here, not a later one of this BEACON.
          if self.BeaconName == BeaconName then
            self:StopRadioBeacon()
          end
        end, {}, BeaconDuration)
    end
  end
  return self 
end

--- Stops this BEACON's current @{#BEACON.RadioBeacon}() transmission.
-- Without a running transmission, nothing is sent to DCS.
-- @param #BEACON self
-- @return #BEACON self
function BEACON:StopRadioBeacon()
  self:F()

  -- Nothing to stop without a running transmission.
  if not self.BeaconName then
    self:T({"No radio beacon running, nothing to stop", self.name})
    return self
  end

  -- The unique name of the transmission is the class ID
  trigger.action.stopRadioTransmission(self.BeaconName)
  self.BeaconName = nil

  return self
end

--- [Internal] Applies the new duration for one controller beacon system. Earlier stop callbacks for that system become ineffective.
-- @param #BEACON self
-- @param #string System Beacon system key, i.e. "TACAN", "ICLS" or "Link4".
-- @param #number Duration (Optional) Seconds until deactivation. A value of `0` or less stops immediately. An omitted duration makes earlier stops ineffective.
-- @param #function StopFunction Function that stops the beacon.
function BEACON:_ScheduleStop(System, Duration, StopFunction)

  -- A new token invalidates the stop scheduled earlier for this system.
  local Token=(self.StopTokens[System] or 0)+1
  self.StopTokens[System]=Token

  -- Without delay, stop at once like CONTROLLABLE does.
  if Duration and Duration<=0 then
    StopFunction()
    return
  end

  -- Stop only if no later activation of this system replaced the token.
  if Duration then
    SCHEDULER:New(nil,
      function()
        if self.StopTokens[System]==Token then
          StopFunction()
        end
      end, {}, Duration)
  end
end

--- [Internal] Converts a TACAN channel and mode into a frequency. Use @{Utilities.Utils#UTILS.TACANToFrequency}() instead.
-- @param #BEACON self
-- @param #number TACANChannel TACAN channel number, such as `10` for `10Y`.
-- @param #string TACANMode TACAN mode `X` or `Y`.
-- @return #number Frequency in Hz, or `nil` if the parameters are invalid.
function BEACON:_TACANToFrequency(TACANChannel, TACANMode)
  self:F3({TACANChannel, TACANMode})

  -- Use the shared conversion, which also validates the channel and mode.
  return UTILS.TACANToFrequency(TACANChannel, TACANMode)
end
