--- **Functional** - Enhanced Warsaw Pact GCI Controller.
--
-- ## Main Features:
--
--    * Guide AI and human pilots in Warsaw Pact Style. GCI Dispatcher.
--    * Advanced Tactics for Groups.
--    * Many additional events that the mission designer can hook into.
--
-- ===
--
-- ### Author: **Applevangelist**
--
-- ===
-- @module Functional.RedGCIDispatcher
-- @image Func_RedGCI.png


-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--- **REDGCIDISPATCHER** class, extends Core.Fsm#FSM  class
-- @type REDGCIDISPATCHER
-- @field #string ClassName
-- @field #string version
-- @extends Core.Fsm#FSM


---
-- # REDGCIDISPATCHER — Soviet-style CAP and GCI dispatcher
--
-- Spawns AI fighters from a late-activated template into CAP zones, watches the @{Ops.Intel#INTEL} cluster picture,
-- announces new contacts on the dispatcher frequency and dispatches pairs (humans first) against each cluster.
-- Every engagement is run by a @{Functional.RedGCI2v2#REDGCI2v2} (or a single @{Functional.RedGCI#REDGCI} for a lone
-- fighter) on its own GCI channel; the dispatch call on the dispatcher frequency names the GCI channel of each fighter
-- (channel numbers from @{#REDGCIDISPATCHER.SetRadioChannelList}). The dispatcher frequency is always channel 1;
-- at the end of the intercept the GCI sends the pilots back there. After the engagement
-- AI fighters RTB and are replaced after RespawnDelay, human pilots are released back to the pool.
--
-- For the doctrine, the state flow, the tactics and the player guide see @{Functional.RedGCI}.
--
-- ## Usage
--
--      -- INTEL with cluster analysis is required
--      local ewr   = SET_GROUP:New():FilterCoalitions("red"):FilterPrefixes("EWR"):FilterStart()
--      local intel = INTEL:New(ewr, "red", "PVO")
--      intel:SetClusterAnalysis(true, false, false)
--      intel:Start()
--
--      local capzones   = SET_ZONE:New():FilterPrefixes("CAP"):FilterOnce()
--      local dispatcher = REDGCIDISPATCHER:New("MiG-29 Template", capzones, intel, coalition.side.RED)
--      dispatcher:SetHomeBase(AIRBASE.Caucasus.Mozdok)
--      dispatcher:SetSRS(nil, 251, radio.modulation.AM)  -- dispatcher frequency
--      dispatcher:SetSRSGCIDetails(125)                   -- GCI channels start at 125 (see SetRadioChannelList)
--      dispatcher:SetClientSet(SET_CLIENT:New():FilterCoalitions("red"):FilterActive():FilterStart())
--      dispatcher:Start()
--
-- @field #REDGCIDISPATCHER 
REDGCIDISPATCHER = {
  ClassName = "REDGCIDISPATCHER",
  version   = "2.0.6",
}

-- ─────────────────────────────────────────────────────────────
--  Constants
-- ─────────────────────────────────────────────────────────────

---
-- @field #number TICK_INTERVAL
-- @field #number UNITS_PER_PAIR
-- @field #number ORBIT_SPEED_KMPH
-- @field #number ORBIT_ALT_M
-- @field #number AI_PER_ZONE
-- @field #string STATE_CAP
-- @field #string STATE_ENGAGED
-- @field #string STATE_RTB
-- @field #string STATE_UNKNOWN
REDGCIDISPATCHER.TICK_INTERVAL    = 30.0
REDGCIDISPATCHER.UNITS_PER_PAIR   = 2
REDGCIDISPATCHER.ORBIT_SPEED_KMPH = 600
REDGCIDISPATCHER.ORBIT_ALT_M      = 4500
REDGCIDISPATCHER.AI_PER_ZONE      = 2

REDGCIDISPATCHER.STATE_CAP      = "CAP"
REDGCIDISPATCHER.STATE_ENGAGED  = "ENGAGED"
REDGCIDISPATCHER.STATE_RTB      = "RTB"
REDGCIDISPATCHER.STATE_UNKNOWN  = "UNKNOWN"

-- ─────────────────────────────────────────────────────────────
--  Localized messages (token system, analogous to REDGCI)
-- ─────────────────────────────────────────────────────────────

---
-- @type Messages
REDGCIDISPATCHER.Messages = {
    -- Fix: DISPATCH_CALL now carries the GCI channel of each fighter ({CHANNELS}, built from CHANNEL_CALL).
    -- Before, every sub-GCI made its own channel call on the dispatcher frequency from its own queue,
    -- so up to 4 calls (contact, dispatch, 2x channel) overlapped at dispatch time.
    en = {
        RTB_CALL      = "{CALLSIGN}, mission complete. RTB, refuel and rearm.",
        INTEL_CONTACT = "Attention, radar contact. {COUNT}, {TYPE}, {RNG} kilometers.",
        DISPATCH_CALL = "{CALLSIGN}, intercept. {COUNT}, {TYPE}. {CHANNELS}",
        CHANNEL_CALL  = "{CALLSIGN}, channel {CHNL}.",
    },
    de = {
        RTB_CALL      = "{CALLSIGN}, Einsatz beendet. Heimkurs, tanken, bewaffnen.",
        INTEL_CONTACT = "Achtung, Radar Kontakt. {COUNT}, {TYPE}, {RNG} Kilometer.",
        DISPATCH_CALL = "{CALLSIGN}, abfangen. {COUNT}, {TYPE}. {CHANNELS}",
        CHANNEL_CALL  = "{CALLSIGN}, Kanal {CHNL}.",
    },
    ru = {
        RTB_CALL      = "{CALLSIGN}, задание выполнено. Домой, дозаправка, перевооружение.",
        INTEL_CONTACT = "Внимание, локатор обнаружил цель. {COUNT}, {TYPE}, дальность {RNG}.",
        DISPATCH_CALL = "{CALLSIGN}, на перехват. {COUNT}, {TYPE}. {CHANNELS}",
        CHANNEL_CALL  = "{CALLSIGN}, канал {CHNL}.",
    },
}

--- Default GCI channels. Channel 1 is always the dispatcher frequency (see SetSRS), GCI channels start at 2.
--@field #table RadioChannels
-- Fix: GCI channels shifted to 2..11 (were 1..10) - channel 1 is the dispatcher frequency.
REDGCIDISPATCHER.RadioChannels = {
  [2] = 125,
  [3] = 125.5,
  [4] = 126,
  [5] = 126.5,
  [6] = 127,
  [7] = 127.5,
  [8] = 128,
  [9] = 128.5,
  [10] = 129,
  [11] = 129.5,
}

-- ─────────────────────────────────────────────────────────────
--  Constructor
-- ─────────────────────────────────────────────────────────────

--- Create a new REDGCIDISPATCHER instance.
-- @param #REDGCIDISPATCHER self
-- @param #string TemplateName     Name of the late-activated template group (1 unit)
-- @param Core.Set#SET_ZONE ZoneSet SET_ZONE with the CAP holding zones
-- @param Ops.Intel#INTEL Intel     Running INTEL instance with cluster analysis switched on
-- @param #number Coalition         coalition.side.RED / BLUE
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:New(TemplateName, ZoneSet, Intel, Coalition)
    local self = BASE:Inherit(self, FSM:New())

    self.lid          = "REDGCIDISPATCHER | "
    self.TemplateName = TemplateName
    self.ZoneSet      = ZoneSet
    self.Intel        = Intel
    self.Coalition    = Coalition or coalition.side.RED

    self.HomeBaseName  = nil
    self.HomeBase      = nil
    self.Locale        = "ru"
    self.Debug         = false
    self.AltOffset     = -700
    self.WFRange       = 20000
    self._missilerangeflag = 2
    self.OrbitAlt      = REDGCIDISPATCHER.ORBIT_ALT_M
    self.OrbitSpeed    = REDGCIDISPATCHER.ORBIT_SPEED_KMPH
    self.AiPerZone     = REDGCIDISPATCHER.AI_PER_ZONE
    self.StartCallsign = 100

    self.SRSPath     = nil
    self.SRSFreq     = 251
    self.SRSMod      = radio.modulation.AM
    self.SRSCulture  = "ru-RU"
    self.SRSVoice    = MSRS.Voices.Google.Standard.ru_RU_Standard_D
    self.SRSPort     = 5002
    self.SRSSpeed    = 1
    self.SRSProvider = nil
    self.SRSBackend  = nil   -- Fix: new. nil = MSRS default, see SetSRSBackend()
    self.SRSSpeaker  = nil   -- Fix: new. Piper speaker, see SetSRSPiperSpeaker()
    -- Fix: removed unused field SRSFreqPilotsStart (see SetSRS).
    -- GCI (engagement) radio defaults, see SetSRSGCIDetails()
    self.SRSGCIFrequency = 125
    self.SRSGCIVoice     = nil   -- nil = use SRSVoice

    self.ClientSet    = nil

    -- Respawn after engagement
    self.RespawnEnabled = true
    self.RespawnDelay   = 300   -- Seconds after RTB before new AI are spawned (default 5 min)
    self.RespawnCount   = 2     -- Number of new AI per respawn

    -- Fix: new. Seconds between the dispatch call and the start of the GCI (see SetGCIStartDelay).
    self.GCIStartDelay  = 15

    self._pool        = {}
    self._engagements = {}
    self._engagement_counter = 0  -- unique engagement key suffix
    self._known_clusters = {}   -- clusterKey -> true, tracks known vs. new clusters
    self._callsign_counter = self.StartCallsign
    self._msrs        = nil
    self._srs_queue   = nil
    self._gettext     = nil

    self:SetStartState("Stopped")
    self:AddTransition("Stopped", "Start",  "Running")
    self:AddTransition("Running", "Status", "Running")
    self:AddTransition("Running", "Stop",   "Stopped")

    self:I(self.lid .. "v" .. REDGCIDISPATCHER.version .. " created.")
    return self
end

-- ─────────────────────────────────────────────────────────────
--  User API
-- ─────────────────────────────────────────────────────────────

--- Set the home plate.
-- @param #REDGCIDISPATCHER self
-- @param #string BaseName
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetHomeBase(BaseName)
    self.HomeBaseName = BaseName
    local ab = AIRBASE:FindByName(BaseName)
    if ab then self.HomeBase = ab
    else self:E(self.lid .. "SetHomeBase: '" .. tostring(BaseName) .. "' not found!") end
    return self
end

--- Set the client SET.
-- @param #REDGCIDISPATCHER self
-- @param Core.Set#SET_CLIENT ClientSet
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetClientSet(ClientSet)
    self.ClientSet = ClientSet
    return self
end

--- Set orbit altitude and speed.
-- @param #REDGCIDISPATCHER self
-- @param #number AltMSL    Altitude MSL in meters (default 4500)
-- @param #number SpeedKmph Speed in kph (km/h) (default 600)
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetOrbitParameters(AltMSL, SpeedKmph)
    self.OrbitAlt   = AltMSL    or REDGCIDISPATCHER.ORBIT_ALT_M
    self.OrbitSpeed = SpeedKmph or REDGCIDISPATCHER.ORBIT_SPEED_KMPH
    return self
end

--- Set number of AI spawned per CAP zone.
-- @param #REDGCIDISPATCHER self
-- @param #number N  Default 2
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetAiPerZone(N)
    self.AiPerZone = N or 2
    return self
end

--- Set starting callsign number.
-- @param #REDGCIDISPATCHER self
-- @param #number N  Default 100
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetStartCallsign(N)
    self.StartCallsign     = N or 100
    self._callsign_counter = self.StartCallsign
    return self
end

--- Set locale for radio messages.
-- @param #REDGCIDISPATCHER self
-- @param #string Locale (Optional) Case-insensitive locale code "en", "de" or "ru". Defaults to "ru".
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetLocale(Locale)
    self.Locale = string.lower(Locale or "ru")
    return self
end

--- Configure Dispatcher SRS - Radio voice for radar callouts and assignment instructions.
-- @param #REDGCIDISPATCHER self
-- @param #string Path (Optional) Defaults to "C:\\Program Files\\DCS-SimpleRadio-Standalone\\ExternalAudio"
-- @param #number Frequency Frequency, e.g. 124, or a table of frequencies, e.g. {121.5,124}. This is always cockpit channel 1:
-- the GCIs send the pilots back to channel 1 at the end of an intercept. Preset it as channel 1 in the client slots.
-- @param #number Modulation Modulation e.g. radio.modulation.AM, or a table of modulations matching the frequencies
-- @param #string Culture (Optional) The cultrue string e.g. "en-EN"
-- @param #string Voice The voice name e.g. MSRS.Voices.Google.Wavenet.de_DE_Wavenet_G
-- @param #number Port (Optional) The SRS Server port, defaults to 5002.
-- @param #number Speed (Optional) Voice speed, defaults to 1.0 (100%)
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetSRS(Path, Frequency, Modulation, Culture, Voice, Port, Speed)
    self.SRSPath    = Path
    self.SRSFreq    = Frequency  or self.SRSFreq
    self.SRSMod     = Modulation or self.SRSMod
    self.SRSCulture = Culture    or self.SRSCulture
    self.SRSVoice   = Voice      or self.SRSVoice
    self.SRSPort    = Port       or self.SRSPort
    self.SRSSpeed   = Speed      or 1
    -- Fix: removed unused SRSFreqPilotsStart = SRSFreq + 1, which raised an arithmetic error when several frequencies were given as table (e.g. {121.5,124}).
    return self
end

--- Enable SRS autotranslation, do not forget to set voices according to language! Requires HOUND as SRS backend (see SetSRSBackend)!
-- @param #REDGCIDISPATCHER self
-- @param #string languagecode Language to translate to, defaults to "fr". Takes [ISO 639-1](https://en.wikipedia.org/wiki/ISO_639-1) language codes.
-- @param #string provider (optional) Translation provider, defaults to `MSRS.Provider.GOOGLE`
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:EnableSRSAutoTranslate(languagecode,provider)
  self.translateEnabled = true
  self.translateLanguage = languagecode or "fr"
  self.translateProvider = provider or MSRS.Provider.GOOGLE
  return self
end

--- Configure the GCI channel numbers and frequencies as preset in the client slots.
-- Channel 1 is always the dispatcher frequency (see SetSRS), so the GCI channels start at 2; an entry [1] is ignored.
-- Each engagement uses two channels (lead and wingman, 0.5 MHz apart, see SetSRSGCIDetails).
-- @param #REDGCIDISPATCHER self
-- @param #table RadioTable Table of GCI channel numbers and their frequencies, indexed by channel number
-- @return #REDGCIDISPATCHER self
-- @usage
--  Use as follows, e.g.
--          local RadioTable = {
--            [2] = 125,
--            [3] = 125.5,
--            [4] = 126,
--            [5] = 126.5,
--            [6] = 127,
--            [7] = 127.5,
--            [8] = 128,
--            [9] = 128.5,
--            [10] = 129,
--            [11] = 129.5,
--               }
--            dispatch:SetRadioChannelList(RadioTable)
function REDGCIDISPATCHER:SetRadioChannelList(RadioTable)
  -- Fix: channel 1 is reserved for the dispatcher frequency. An entry [1] is dropped (with a warning), otherwise
  -- a GCI could call "channel 1" for its own frequency while the pilots are sent back to channel 1 = dispatcher.
  local channels = {}
  for key, freq in pairs(RadioTable or {}) do
    if key == 1 then
      self:E(self.lid .. "SetRadioChannelList: channel 1 is the dispatcher frequency (SetSRS) - entry [1] = " .. tostring(freq) .. " ignored!")
    else
      channels[key] = freq
    end
  end
  self.RadioChannels = channels
  return self
end

--- Configure GCI SRS (the one that guides the pilots during the engagement).
-- @param #REDGCIDISPATCHER self
-- Each engagement uses two consecutive channels (lead on StartFrequency + n MHz, wingman 0.5 MHz above),
-- so the radio channel list should be spaced 0.5 MHz apart, starting at StartFrequency.
-- @param #number StartFrequency Single Frequency, e.g. 125 (default) - this is the frequency of the first GCI channel (channel 2) of the radio channel list.
-- @param #string Voice The SRS Voice to be used (default: the dispatcher voice).
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetSRSGCIDetails(StartFrequency,Voice)
  self:T({F=StartFrequency,V=Voice})
  self.SRSGCIFrequency = StartFrequency or 125
  -- Fix: nil = dispatcher voice, resolved at dispatch time. Was copied from SRSVoice here, so a SetSRS() call after
  -- SetSRSGCIDetails() without a voice left the GCIs on the old (default Russian) voice.
  self.SRSGCIVoice = Voice
  return self
end

--- Set the SRS provider (text to speech) for the dispatcher and the GCIs.
-- @param #REDGCIDISPATCHER self
-- @param #string Provider e.g. `MSRS.Provider.WINDOWS` or `MSRS.Provider.GOOGLE`. nil = MSRS default.
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetSRSProvider(Provider)
    self.SRSProvider = Provider
    return self
end

--- Set the SRS backend for the dispatcher and the GCIs.
-- @param #REDGCIDISPATCHER self
-- @param #string Backend `MSRS.Backend.SRSEXE` (DCS-SR-ExternalAudio.exe), `MSRS.Backend.GRPC` (DCS-gRPC) or
--   `MSRS.Backend.HOUND` (Hound-TTS, needed for EnableSRSAutoTranslate). nil = MSRS default (config file or SRSEXE).
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetSRSBackend(Backend)
    -- Fix: new. The backend could only be set globally via the MSRS config file / MSRS.SetDefaultBackend.
    self.SRSBackend = Backend
    return self
end

--- Set the Piper speaker (Hound backend) for the dispatcher and the GCI voices.
-- @param #REDGCIDISPATCHER self
-- @param #number Speaker Speaker number, e.g. 11 for speaker "318 (11)".
-- @param #number GCISpeaker (Optional) Speaker for the GCI voice, default the same as the dispatcher.
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetSRSPiperSpeaker(Speaker, GCISpeaker)
    -- Fix: new. REDGCI/REDGCI2v2 have SetSRSPiperSpeaker, the dispatcher could not set or pass on a speaker.
    self.SRSSpeaker    = Speaker
    self.SRSGCISpeaker = GCISpeaker
    return self
end

--- Configure the pilot one voice for radio acknowledgements.
-- The pilot uses the same frequency/modulation as the GCI controller but
-- a distinct voice so the two can be told apart on the radio.
-- Set PilotCallsign to nil (default) to disable pilot ACKs entirely.
-- @param #REDGCIDISPATCHER self
-- @param #string  PilotCallsign  Pilot's callsign (e.g. "Сокол-1"), or nil to disable ACKs.
-- @param #string  Culture        BCP-47 culture string (default same as GCI)
-- @param #string  Voice          MSRS voice constant (default ru_RU_Standard_B)
-- @param #number  Speaker        (Optional) MSRS Speaker for Hound/Piper Voices, e.g. 11 for "318 (11)"
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetPilotOneSRS(PilotCallsign, Culture, Voice, Speaker)
    self.PilotOneCallsign   = PilotCallsign
    self.PilotOneSRSCulture = Culture -- Fix: nil = GCI culture, resolved at dispatch time (was copied here, before a later SetSRS)
    self.PilotOneSRSVoice   = Voice   or MSRS.Voices.Google.Standard.ru_RU_Standard_B
    self.PilotOneSRSSpeaker = Speaker
    return self
end

--- Configure the pilot two voice for radio acknowledgements.
-- The pilot uses the same frequency/modulation as the GCI controller but
-- a distinct voice so the two can be told apart on the radio.
-- Set PilotCallsign to nil (default) to disable pilot ACKs entirely.
-- @param #REDGCIDISPATCHER self
-- @param #string  PilotCallsign  Pilot's callsign (e.g. "Сокол-1"), or nil to disable ACKs.
-- @param #string  Culture        BCP-47 culture string (default same as GCI)
-- @param #string  Voice          MSRS voice constant (default ru_RU_Standard_B)
-- @param #number  Speaker        (Optional) MSRS Speaker for Hound/Piper Voices, e.g. 11 for "318 (11)"
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetPilotTwoSRS(PilotCallsign, Culture, Voice, Speaker)
    self.PilotTwoCallsign   = PilotCallsign
    self.PilotTwoSRSCulture = Culture -- Fix: nil = GCI culture, resolved at dispatch time (was copied here, before a later SetSRS)
    self.PilotTwoSRSVoice   = Voice   or MSRS.Voices.Google.Standard.ru_RU_Standard_B
    self.PilotTwoSRSSpeaker = Speaker
    return self
end

--- Set altitude offset for intercept geometry.
-- @param #REDGCIDISPATCHER self
-- @param #number Meters  Default -700 (shoot up)
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetAltOffset(Meters)
    self.AltOffset = Meters or -700
    return self
end

--- Set weapons-free range.
-- @param #REDGCIDISPATCHER self
-- @param #number Meters  Default 20000 (20 km)
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetWFRange(Meters)
    self.WFRange = Meters or 20000
    return self
end

--- Enable or disable automatic respawn after engagement.
-- New AI will be spawned into the same CAP zone after RespawnDelay seconds.
-- @param #REDGCIDISPATCHER self
-- @param #boolean Enabled  Default true
-- @param #number  Delay    Seconds after RTB before respawn (default 300)
-- @param #number  Count    Number of AI to spawn (default 2)
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetRespawn(Enabled, Delay, Count)
    self.RespawnEnabled = Enabled ~= false
    self.RespawnDelay   = Delay or 300
    self.RespawnCount   = Count or 2
    return self
end

--- Set the delay between the dispatch call and the start of the GCI.
-- The dispatch call on the dispatcher frequency names the GCI channel of each fighter. The GCI starts talking on that
-- channel only after this delay, so the pilots have time to listen to the dispatch call and switch channels.
-- AI fighters keep flying their CAP orbit until the GCI starts.
-- @param #REDGCIDISPATCHER self
-- @param #number Seconds Delay in seconds (default 15). 0 = start the GCI at once.
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetGCIStartDelay(Seconds)
    -- Fix: new.
    self.GCIStartDelay = Seconds or 15
    return self
end

--- Set the tactic selection weights for the pairs (passed on to each REDGCI2v2, see @{Functional.RedGCI2v2#REDGCI2v2.SetTacticWeights}).
-- Weights are relative; a tactic left out is never picked, so `{ PINCER = 1 }` always flies PINCER.
-- The weights are read at dispatch time, so they can be changed while the mission runs (e.g. from an F10 menu);
-- running engagements keep their tactic. Solo engagements (one fighter) have no tactic.
-- @param #REDGCIDISPATCHER self
-- @param #table Weights { PINCER=N, HIGH_LOW=N, STAGGER=N, TRAIL=N, GIRAFFE=N }, nil = REDGCI2v2 defaults.
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetTacticWeights(Weights)
    -- Fix: new. The dispatcher had no way to set the tactics of its pairs, REDGCI2v2 always used the class defaults.
    self.TacticWeights = Weights
    return self
end

--- Set range on which AI will prefer to fire missiles (passed on to the GCI instances).
-- MAX_RANGE = 0, NEZ_RANGE = 1, HALF_WAY_RMAX_NEZ = 2, TARGET_THREAT_EST = 3, RANDOM_RANGE = 4. Defaults to 2.
-- @param #REDGCIDISPATCHER self
-- @param #number Flag The behavior to set.
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetMissileFiringFlag(Flag)
    self._missilerangeflag = Flag or 2
    return self
end

--- Enable debug logging.
-- @param #REDGCIDISPATCHER self
-- @param #boolean OnOff
-- @return #REDGCIDISPATCHER self
function REDGCIDISPATCHER:SetDebug(OnOff)
    self.Debug = OnOff ~= false
    return self
end

-- ─────────────────────────────────────────────────────────────
--  Internal helpers
-- ─────────────────────────────────────────────────────────────

--- [INTERNAL]
-- @param #REDGCIDISPATCHER self
function REDGCIDISPATCHER:_Log(msg)
    if self.Debug then env.info(self.lid .. msg) end
end

--- [INTERNAL] Initialize TEXTANDSOUND localization.
-- @param #REDGCIDISPATCHER self
function REDGCIDISPATCHER:_InitLocalization()
    self._gettext = TEXTANDSOUND:New("REDGCIDISPATCHER", "en")
    for locale, entries in pairs(REDGCIDISPATCHER.Messages) do
        local loc = string.lower(tostring(locale))
        for id, text in pairs(entries) do
            self._gettext:AddEntry(loc, tostring(id), text)
        end
    end
end

--- [INTERNAL] Fill {PLACEHOLDER} tokens in a template string.
-- @param #REDGCIDISPATCHER self
-- @param #string Template
-- @param #table Vars
-- @return #string
function REDGCIDISPATCHER:_FillTemplate(Template, Vars)
  self:T({T=Template,V=Vars})
    return (string.gsub(Template, "{([%w_]+)}", function(key)
        return tostring(Vars[key] or "")
    end))
end

--- [INTERNAL] Dispatch a radio transmission via SRS queue.
-- @param #REDGCIDISPATCHER self
-- @param #string Key      Message key from Messages table
-- @param #table  Vars     Token variables
-- @param #string GroupName (Optional) Group name, or table of group names, for the subtitle.
-- @param #number Delay (Optional) Seconds before the transmission starts, default 3.
function REDGCIDISPATCHER:_Transmit(Key, Vars, GroupName, Delay)
    if not self._gettext or not self._msrs or not self._srs_queue then return end

    local template = self._gettext:GetEntry(Key, self.Locale)
    if not template then
        self:_Log("_Transmit: no template for key=" .. tostring(Key))
        return
    end

    local text    = self:_FillTemplate(template, Vars or {})
    local srstext = string.gsub(text, "%.", ";")
    -- Fix: GroupName may also be a table of group names (dispatch call to lead and wingman). Was a single name only.
    local names     = type(GroupName) == "table" and GroupName or { GroupName }
    local subgroups = {}
    for _, name in pairs(names) do
        local grp = GROUP:FindByName(name)
        if grp and grp:IsAlive() then subgroups[#subgroups + 1] = grp end
    end

    self._srs_queue:NewTransmission( --text,duration,msrs,tstart,interval,subgroups,subtitle,subduration,frequency,modulation,gender,culture,voice,volume,label,coordinate,speed,speaker,priority)
        srstext, nil, self._msrs, Delay or 3.0, 2, -- Fix: optional Delay (was fixed 3 s), used for RTB_CALL
        #subgroups > 0 and subgroups or nil,
        text, 8,
        nil, nil, nil, nil, nil, nil, "DISPATCH",
        nil, self.SRSSpeed, nil,75) -- Fix: speed from SetSRS (was nil, the Speed parameter had no effect on the dispatcher voice)

    self:_Log("[TX/" .. Key .. "] " .. text)
end

--- [INTERNAL] Channel number of a frequency in the radio channel list.
-- @param #REDGCIDISPATCHER self
-- @param #number Frequency MHz
-- @return #number Channel number (key in RadioChannels) or nil if the frequency is not in the list.
function REDGCIDISPATCHER:_ChannelForFreq(Frequency)
    -- Fix: new. Used to put the GCI channels into the dispatch call (see Messages).
    for key, val in pairs(self.RadioChannels or {}) do
        if math.abs((tonumber(val) or 0) - (tonumber(Frequency) or -1)) < 0.001 then
            return key
        end
    end
    return nil
end

--- [INTERNAL] Next callsign number.
-- @param #REDGCIDISPATCHER self
-- @return #number
function REDGCIDISPATCHER:_NextCallsign()
    local cs = self._callsign_counter
    self._callsign_counter = self._callsign_counter + 1
    return cs
end

--- [INTERNAL] Localized tactic name for radio.
-- @param #REDGCIDISPATCHER self
-- @param #string Tactic  "PINCER","HIGH_LOW","STAGGER","TRAIL","GIRAFFE"
-- @return #string
function REDGCIDISPATCHER:_TacticToken(Tactic)
    local tokens = {
        en = { PINCER="pincer", HIGH_LOW="high-low", STAGGER="stagger",
               TRAIL="trail",   GIRAFFE="giraffe" },
        de = { PINCER="Zange",  HIGH_LOW="hoch-tief", STAGGER="gestaffelt",
               TRAIL="Kette",   GIRAFFE="Giraffe" },
        ru = { PINCER="клещи",  HIGH_LOW="верх-низ",  STAGGER="уступ",
               TRAIL="цепочка", GIRAFFE="жираф" },
    }
    local t = tokens[self.Locale] or tokens["en"]
    return t[Tactic] or string.lower(Tactic or "?")
end

--- [INTERNAL] Send transmission to all CAP fighters in pool.
-- @param #REDGCIDISPATCHER self
-- @param #string Key    Message key
-- @param #table  Vars   Token variables
function REDGCIDISPATCHER:_TransmitToAllCAP(Key, Vars)
    if not self._gettext or not self._msrs or not self._srs_queue then return end

    local template = self._gettext:GetEntry(Key, self.Locale)
    if not template then
        self:_Log("_TransmitToAllCAP: no template for key=" .. tostring(Key))
        return
    end

    local text    = self:_FillTemplate(template, Vars or {})
    local srstext = string.gsub(text, "%.", ";")
    self:T("[TX_ALL/ SRS Text: "..srstext)
    -- Collect all CAP groups for subtitle
    local subgroups = {}
    for _, entry in pairs(self._pool) do
        local grp = GROUP:FindByName(entry.groupName)
        if grp and grp:IsAlive() then
            subgroups[#subgroups + 1] = grp
        end
    end

    self._srs_queue:NewTransmission(
        srstext, nil, self._msrs, 2.0, 2,
        #subgroups > 0 and subgroups or nil,
        text, 8,
        nil, nil, nil, nil, nil, nil, "DISPATCH",
        nil, self.SRSSpeed, nil,100) -- Fix: speed from SetSRS (was nil)

    self:_Log("[TX_ALL/" .. Key .. "] " .. text)
end

--- [INTERNAL] Get callsign string from group.
-- Reads part after '#' in group name, e.g. "TEMPLATE#101" → "101".
-- Falls back to GetCustomCallSign(), then last part of group name.
-- @param #REDGCIDISPATCHER self
-- @param Wrapper.Group#GROUP Grp
-- @return #string
function REDGCIDISPATCHER:_GetCallsign(Grp)
    if not Grp then return "GCI" end
    local name = Grp:GetName() or "GCI"
    local after_hash = string.match(name, "#(%d+)")
    if after_hash then return after_hash end
    local cs = Grp:GetCustomCallSign(true, true)
    if cs and cs ~= "" then return cs end
    return string.match(name, "([^%-]+)$") or name
end

--- [INTERNAL] Check if group has a human pilot.
-- @param #REDGCIDISPATCHER self
-- @param Wrapper.Group#GROUP Grp
-- @return #boolean
function REDGCIDISPATCHER:_IsHuman(Grp)
    if not Grp then return false end
    if self.ClientSet then
        local found = false
        self.ClientSet:ForEachClient(function(client)
            if client and client:GetGroup() and
               client:GetGroup():GetName() == Grp:GetName() then
                found = true
            end
        end)
        if found then return true end
    end
    for _, unit in pairs(Grp:GetUnits() or {}) do
        if unit and unit:IsAlive() and unit:GetPlayerName() then return true end
    end
    return false
end

--- [INTERNAL] Initialize SRS.
-- @param #REDGCIDISPATCHER self
function REDGCIDISPATCHER:_InitSRS()
    -- Fix: pass the backend from SetSRSBackend (nil = MSRS default). Was always the MSRS default.
    self._msrs = MSRS:New(self.SRSPath, self.SRSFreq, self.SRSMod, self.SRSBackend)
    self._msrs:SetPort(self.SRSPort)
    self._msrs:SetLabel("DISPATCH")
    self._msrs:SetCulture(self.SRSCulture)
    self._msrs:SetVoice(self.SRSVoice)
    self._msrs:SetCoalition(self.Coalition)
    -- Fix: new. Piper speaker for the dispatcher voice (SetSRSPiperSpeaker).
    if self.SRSSpeaker then self._msrs:SetSpeakerPiper(self.SRSSpeaker) end
    if self.translateEnabled == true then
      self._msrs:SetAutoTranslate(self.translateProvider,self.translateLanguage)
    end
    if self.SRSProvider then self._msrs:SetProvider(self.SRSProvider) end
    self._srs_queue = MSRSQUEUE:New("REDGCIDISPATCHER")
end

--- [INTERNAL] Spawn AI group and assign orbit.
-- Uses SPAWN:NewWithAlias() so group name contains callsign.
-- Template controls parking, hot/cold, heading.
-- OnSpawnGroup callback ensures group is alive before orbit assignment.
-- @param #REDGCIDISPATCHER self
-- @param Core.Zone#ZONE Zone
-- @return Wrapper.Group#GROUP or nil
function REDGCIDISPATCHER:_SpawnAI(Zone)
    local cs    = self:_NextCallsign()
    local alias = self.TemplateName .. "#" .. cs

    local spawner = SPAWN:NewWithAlias(self.TemplateName, alias)
    spawner:InitCallSignRed(cs)
    spawner:InitModex(cs)

    spawner:OnSpawnGroup(function(grp)
        self:T(self.lid .. "Gespawnt: " .. grp:GetName() ..
               " CS=" .. cs .. " -> orbit in " .. Zone:GetName())
        self:_RegisterFighter(grp, Zone, false)
        self:_AssignOrbit(grp, Zone)
    end)

    local grp = spawner:Spawn()
    return grp
end

--- [INTERNAL] Toggle radar emission on the fighter group.
-- @param #REDGCIDISPATCHER self
-- @param #boolean On
-- @param #number Delay
function REDGCIDISPATCHER:_SetRadar(Grp,On,Delay)
    --if not self.IsAIPlane then return end
    if Delay then
      self:ScheduleOnce(Delay,REDGCIDISPATCHER._SetRadar,self,Grp,On)
      return
    end
    local grp = Grp
    if not grp then return end
    if On == true then
      grp:SetOptionRadarUsingForContinousSearch()
      grp:OptionECM_DetectedLockByRadar()
      grp:SetOptionJettisonEmptyTanks(true)
    else
      grp:SetOptionRadarUsingNever()
      grp:OptionECM_Never()
    end
    self:_Log("Radar " .. (On and "ON" or "OFF"))
end

--- [INTERNAL] Toggle weapons free on the fighter group.
-- @param #REDGCIDISPATCHER self
-- @param #boolean On
-- @param #number Delay Delay in seconds
function REDGCIDISPATCHER:_SetWeaponsFree(Grp,On,Delay)
    --if not self.IsAIPlane then return end
    if Delay then
      self:ScheduleOnce(Delay,REDGCIDISPATCHER._SetWeaponsFree,self,Grp,On)
      return
    end
    local grp = Grp
    if not grp then return end
    if On == true then
      grp:OptionROEWeaponFree()
      grp:OptionAlarmStateRed()
      grp:OptionAAAttackRange(self._missilerangeflag)
      grp:OptionECM_DetectedLockByRadar()
      grp:SetOptionJettisonEmptyTanks(true)
    else
      grp:OptionROEHoldFire()
      grp:OptionAlarmStateAuto()
      grp:OptionAAAttackRange(3)
      grp:OptionECM_Never()
    end
    self:_Log("Weapons " .. (On and "ON" or "OFF"))
end

--- [INTERNAL] Assign orbit task in CAP zone.
-- WaypointAir expects speed in kph or km/h; TaskOrbit expects mps or m/s.
-- Altitude variation prevents all groups flying at exact same level.
-- @param #REDGCIDISPATCHER self
-- @param Wrapper.Group#GROUP Grp
-- @param Core.Zone#ZONE Zone
function REDGCIDISPATCHER:_AssignOrbit(Grp, Zone)
    if not Grp or not Grp:IsAlive() then return end
    
    
    if Grp:GetPlayerName() == nil then
      -- Ensure radar and weapons are cold in CAP
      self:_SetRadar(Grp, false, 1)
      self:_SetWeaponsFree(Grp, false, 1)
    end

    local center    = Zone:GetCoordinate()
    local variation = UTILS.Round((UTILS.LCGRandom() * 1000),-2)
    local alt       = self.OrbitAlt + variation
    local spd_mps   = UTILS.KmphToMps(self.OrbitSpeed)
    local spd_tas   = UTILS.IasToTas(self.OrbitSpeed, alt)

    self:T(self.lid .. "Orbit variation: " .. variation)

    -- TaskOrbit requires speed in m/s
    local task = Grp:TaskOrbit(center, alt, spd_mps)

    -- WaypointAir requires speed in km/h
    local wp0 = Grp:GetCoordinate():WaypointAir(
        COORDINATE.WaypointAltType.BARO,
        COORDINATE.WaypointType.TurningPoint,
        COORDINATE.WaypointAction.FlyoverPoint,
        self.OrbitSpeed, false, nil, {}, "TRANSIT")

    local wp2c = COORDINATE:New(center.x, alt, center.z)

    -- Intermediate waypoint for clean climb profile (km/h)
    local wp1 = Grp:GetCoordinate():GetIntermediateCoordinate(wp2c, 0.5)
        :SetAltitude(1000)
        :WaypointAir(
            COORDINATE.WaypointAltType.BARO,
            COORDINATE.WaypointType.TurningPoint,
            COORDINATE.WaypointAction.FlyoverPoint,
            spd_tas, true, nil, {}, "TRANSIT")

    -- Orbit waypoint (km/h TAS)
    local wp2 = wp2c:WaypointAir(
        COORDINATE.WaypointAltType.BARO,
        COORDINATE.WaypointType.TurningPoint,
        COORDINATE.WaypointAction.FlyoverPoint,
        spd_tas, true, nil, { task }, "CAP_ORBIT")

    Grp:Route({ wp0, wp1, wp2 }, 2)

    self:_Log(Grp:GetName() .. " -> orbit " .. Zone:GetName() ..
              string.format(" %.0fm %.0fkph TAS", alt, spd_tas))
end

--- [INTERNAL] Register fighter in pool.
-- @param #REDGCIDISPATCHER self
-- @param Wrapper.Group#GROUP Grp
-- @param Core.Zone#ZONE Zone
-- @param #boolean IsHuman
function REDGCIDISPATCHER:_RegisterFighter(Grp, Zone, IsHuman)
    local name = Grp:GetName()
    self._pool[name] = {
        groupName  = name,
        group      = Grp,
        zone       = Zone,
        isHuman    = IsHuman or false,
        state      = REDGCIDISPATCHER.STATE_CAP,
        pairedWith = nil,
        engagement = nil,
        callsign   = self:_GetCallsign(Grp),
    }
    self:T(self.lid .. "Pool+: " .. name ..
           " CS=" .. self._pool[name].callsign ..
           (IsHuman and " [HUMAN]" or " [AI]"))
end

--- [INTERNAL] Refresh human pool from ClientSet.
-- @param #REDGCIDISPATCHER self
function REDGCIDISPATCHER:_RefreshHumanPool()
    if not self.ClientSet then return end

    self.ClientSet:ForEachClient(function(client)
        if not client then return end
        local grp = client:GetGroup()
        if not grp or not grp:IsAlive() then return end
        local name = grp:GetName()

        if self._pool[name] then
            self._pool[name].isHuman = true
            if self._pool[name].state ~= REDGCIDISPATCHER.STATE_ENGAGED and
               self._pool[name].state ~= REDGCIDISPATCHER.STATE_RTB then
                local in_zone = false
                if self.ZoneSet then
                    self.ZoneSet:ForEachZone(function(zone)
                        if grp:IsPartlyOrCompletelyInZone(zone) then
                            in_zone = true
                            self._pool[name].zone = zone
                        end
                    end)
                end
                self._pool[name].state = in_zone and
                    REDGCIDISPATCHER.STATE_CAP or REDGCIDISPATCHER.STATE_UNKNOWN
            end
            return
        end

        -- New human — find closest CAP zone within 50km
        local closest_zone, closest_dist = nil, math.huge
        if self.ZoneSet then
            self.ZoneSet:ForEachZone(function(zone)
                local d = grp:GetCoordinate():Get2DDistance(zone:GetCoordinate())
                if d < closest_dist then
                    closest_dist = d
                    closest_zone = zone
                end
            end)
        end

        if closest_zone and closest_dist < 50000 then
            self:_RegisterFighter(grp, closest_zone, true)
        end
    end)
end

--- [INTERNAL] Return available fighters sorted by priority.
-- Humans first, then by distance to cluster centroid.
-- Safe iteration — collects dead groups separately before removing.
-- @param #REDGCIDISPATCHER self
-- @param #table Centroid  DCS coordinates {x, z}
-- @return #table
function REDGCIDISPATCHER:_AvailableFighters(Centroid)
    local available = {}
    local to_remove = {}

    for _, entry in pairs(self._pool) do
        if entry.state == REDGCIDISPATCHER.STATE_CAP then
            local grp = GROUP:FindByName(entry.groupName)
            if grp and grp:IsAlive() then
                if Centroid then
                    local c = grp:GetCoordinate()
                    entry._dist = c and c:Get2DDistance(Centroid) or math.huge
                else
                    entry._dist = math.huge
                end
                available[#available + 1] = entry
            else
                to_remove[#to_remove + 1] = entry.groupName
            end
        end
    end

    -- Safe removal after iteration
    for _, name in ipairs(to_remove) do
        self:_Log("Pool-: " .. name .. " dead (AvailableFighters)")
        self._pool[name] = nil
    end

    table.sort(available, function(a, b)
        if a.isHuman ~= b.isHuman then return a.isHuman end
        return (a._dist or math.huge) < (b._dist or math.huge)
    end)

    return available
end

--- [INTERNAL] Stable cluster key.
-- Uses the unique INTEL cluster index. The old position-based key changed whenever the
-- cluster moved by ~1 km, which re-announced the contact and dispatched new pairs every tick.
-- @param #REDGCIDISPATCHER self
-- @param #table Cluster
-- @return #string
function REDGCIDISPATCHER:_ClusterKey(Cluster)
    if Cluster.index then
        return string.format("C_%d", Cluster.index)
    end
    local c  = Cluster.coordinate or {}
    local cz = c.z or c.y or 0
    return string.format("C_%.0f_%.0f", (c.x or 0)/1000, cz/1000)
end

--- [INTERNAL] Count alive units in cluster.
-- @param #REDGCIDISPATCHER self
-- @param #table Cluster
-- @return #number
function REDGCIDISPATCHER:_ClusterSize(Cluster)
    local n = 0
    for _, contact in pairs(Cluster.Contacts or {}) do
        local grp = GROUP:FindByName(contact.groupname)
        if grp and grp:IsAlive() then n = n + grp:CountAliveUnits() end
    end
    return n
end

--- [INTERNAL] Derive localized count and type tokens for a cluster.
-- Reuses REDGCI CountTokens/TypeTokens tables.
-- @param #REDGCIDISPATCHER self
-- @param #table Cluster
-- @return #string count_str, #string type_str, #number rng_km
function REDGCIDISPATCHER:_ClusterPicture(Cluster)
    local size = self:_ClusterSize(Cluster)

    -- Count token (reuse REDGCI table if available)
    local count_str
    if REDGCI and REDGCI.CountTokens then
        local t = REDGCI.CountTokens[self.Locale] or REDGCI.CountTokens["en"]
        if     size == 1 then count_str = t.single
        elseif size == 2 then count_str = t.pair
        elseif size <= 4 then count_str = t.group
        else                  count_str = t.biggroup
        end
    else
        count_str = tostring(size)
    end

    -- Type token from RCS (reuse REDGCI table if available)
    local type_str = "fighter"
    local rcs_sum, rcs_n = 0.0, 0
    for _, contact in pairs(Cluster.Contacts or {}) do
        if contact.rcs then
            rcs_sum = rcs_sum + contact.rcs
            rcs_n   = rcs_n + 1
        end
    end

    if REDGCI and REDGCI.TypeTokens and rcs_n > 0 then
        local t   = REDGCI.TypeTokens[self.Locale] or REDGCI.TypeTokens["en"]
        local avg = rcs_sum / rcs_n
        if     avg < (REDGCI.RCS_FIGHTER_MAX or 6.0)  then type_str = t.fighter
        elseif avg > (REDGCI.RCS_BOMBER_MIN  or 20.0) then type_str = t.bomber
        else                                                type_str = t.machines
        end
    elseif REDGCI and REDGCI.TypeTokens then
      local t   = REDGCI.TypeTokens[self.Locale] or REDGCI.TypeTokens["en"]
      type_str = t[type_str]
    end

    -- Range to centroid from nearest CAP fighter
    local rng_km = 0
    local centroid = Cluster.coordinate
    if centroid then
        local min_dist = math.huge
        for _, entry in pairs(self._pool) do
            local grp = GROUP:FindByName(entry.groupName)
            if grp and grp:IsAlive() then
                local c = grp:GetCoordinate()
                if c then
                    local d = c:Get2DDistance(centroid)
                    if d < min_dist then min_dist = d end
                end
            end
        end
        if min_dist < math.huge then
            rng_km = math.floor(min_dist / 1000 + 0.5)
        end
    end

    return count_str, type_str, rng_km
end

--- [INTERNAL] Get up to 2 target group names from cluster (closest to centroid).
-- @param #REDGCIDISPATCHER self
-- @param #table Cluster
-- @return #string T1name, #string T2name
function REDGCIDISPATCHER:_ClusterTargets(Cluster)
    local c  = Cluster.coordinate or { x=0, z=0, y=0 }
    local cz = c.z or c.y or 0
    local groups = {}
    for _, contact in pairs(Cluster.Contacts or {}) do
        local grp = GROUP:FindByName(contact.groupname)
        if grp and grp:IsAlive() then
            local coord = grp:GetCoordinate()
            local dx = (coord and coord.x or 0) - c.x
            local dz = (coord and coord.z or 0) - cz
            groups[#groups + 1] = { name=contact.groupname, dist=math.sqrt(dx*dx+dz*dz) }
        end
    end
    table.sort(groups, function(a, b) return a.dist < b.dist end)
    return groups[1] and groups[1].name or nil,
           groups[2] and groups[2].name or nil
end

--- [INTERNAL] Dispatch one pair against a cluster.
-- @param #REDGCIDISPATCHER self
-- @param #table F1entry
-- @param #table F2entry  (may be nil for solo)
-- @param #table Cluster
-- @param #string ClusterKey
function REDGCIDISPATCHER:_DispatchPair(F1entry, F2entry, Cluster, ClusterKey)
    local t1, t2 = self:_ClusterTargets(Cluster)
    if not t1 then
        self:_Log("Dispatch: keine Ziele in " .. ClusterKey)
        return
    end
    if not self.dispatchcount then self.dispatchcount = 0 end

    local f1  = F1entry.groupName
    local f2  = F2entry and F2entry.groupName or nil
    local cs1 = F1entry.callsign
    local cs2 = F2entry and F2entry.callsign or cs1

    self:T(self.lid .. string.format(
        "DISPATCH %s(%s)+%s(%s) -> %s/%s [%s]",
        f1, cs1, f2 or "-", cs2, t1, t2 or "-", ClusterKey))

    F1entry.state      = REDGCIDISPATCHER.STATE_ENGAGED
    F1entry.pairedWith = f2
    F1entry.engagement = ClusterKey
    if F2entry then
        F2entry.state      = REDGCIDISPATCHER.STATE_ENGAGED
        F2entry.pairedWith = f1
        F2entry.engagement = ClusterKey
    end

    local gcivoice = self.SRSGCIVoice or self.SRSVoice
    local gcifreq  = self.SRSGCIFrequency + self.dispatchcount
    local gci2v2 -- Functional.RedGCI2v2#REDGCI2v2 or Functional.RedGCI#REDGCI (solo)

    if f2 then
        -- Pair: 2v2 / 2v1 controller
        -- t2 may be nil → REDGCI2v2 runs in 2v1 mode (passing t1 twice double-counted the picture)
        gci2v2 = REDGCI2v2:New(f1, f2, t1, t2, cs1, self.Coalition)
        -- Fix: use the dispatcher callsigns for both GCIs. Before, REDGCI2v2 took the DCS unit callsigns,
        -- so the dispatch call and the GCI calls/subtitles could use different callsigns for the same fighter.
        gci2v2:SetCallsigns(cs1, cs2)
        gci2v2:SetAIMode(true, self.HomeBaseName)
        gci2v2:SetMissileFiringFlag(self._missilerangeflag)
        -- Fix: new. Tactic weights from SetTacticWeights (nil = REDGCI2v2 class defaults).
        if self.TacticWeights then gci2v2:SetTacticWeights(self.TacticWeights) end
        if self.PilotOneCallsign then
            gci2v2:SetPilotOneSRS(self.PilotOneCallsign, self.PilotOneSRSCulture or self.SRSCulture, self.PilotOneSRSVoice, self.PilotOneSRSSpeaker)
        end
        if self.PilotTwoCallsign then
            gci2v2:SetPilotTwoSRS(self.PilotTwoCallsign, self.PilotTwoSRSCulture or self.SRSCulture, self.PilotTwoSRSVoice, self.PilotTwoSRSSpeaker)
        end
    else
        -- Solo: a single REDGCI. (Previously a REDGCI2v2 with f1 as both fighters,
        -- i.e. two GCI instances fighting over the waypoints of the same group.)
        local grp = GROUP:FindByName(f1)
        local isAI = not (grp and grp:GetPlayerName() ~= nil)
        gci2v2 = REDGCI:New(f1, t1, cs1, self.Coalition)
        gci2v2:SetAIMode(isAI, self.HomeBaseName)
        gci2v2:SetMissileFiringFlag(self._missilerangeflag)
        if self.PilotOneCallsign then
            gci2v2:SetPilotSRS(cs1, self.PilotOneSRSCulture or self.SRSCulture, self.PilotOneSRSVoice, self.PilotOneSRSSpeaker)
        end
    end

    gci2v2:SetLocale(self.Locale)
    gci2v2:SetSRS(self.SRSPath, gcifreq, self.SRSMod,
                  self.SRSCulture, gcivoice, self.SRSPort, self.SRSSpeed)
    if self.SRSProvider then gci2v2:SetSRSProvider(self.SRSProvider) end
    -- Fix: new. Pass on backend and Piper speaker (SetSRSBackend, SetSRSPiperSpeaker).
    if self.SRSBackend then gci2v2:SetSRSBackend(self.SRSBackend) end
    local gcispeaker = self.SRSGCISpeaker or self.SRSSpeaker
    if gcispeaker then gci2v2:SetSRSPiperSpeaker(gcispeaker) end
    if self.translateEnabled == true then
        gci2v2:EnableSRSAutoTranslate(self.translateLanguage, self.translateProvider)
    end
    gci2v2:SetAltOffset(self.AltOffset)
    gci2v2:SetWFRange(self.WFRange)
    gci2v2:SetDebug(self.Debug)
    gci2v2:SetRadioChannelList(self.RadioChannels)
    -- Fix: new. At the end of the intercept the GCI sends the pilots back to the dispatcher frequency = channel 1.
    gci2v2:SetReturnChannel(1)
    -- Fix: no SetChannelCallFrequency() on the GCIs any more. Each GCI made its own "switch to channel X" call
    -- on the dispatcher frequency from its own SRS queue, overlapping with the contact and dispatch calls.
    -- The channels are now part of the dispatch call below (one queue, one call after the other).

    -- Stop-Hook: release fighters back to pool
    local dr   = self
    local orig = gci2v2.onafterStop
    gci2v2.onafterStop = function(s, F, E, T)
        if orig then orig(s, F, E, T) end
        dr:_OnEngagementEnd(ClusterKey, F1entry, F2entry)
    end

    -- Picture call: cluster size.
    -- Fix: set via SetTargetCount() before the start. Was poked into gci2v2._gci1/_gci2 after Start(),
    -- which only works if the sub-GCIs exist already, i.e. not with a delayed start.
    local sz = self:_ClusterSize(Cluster)
    gci2v2:SetTargetCount(sz)

    -- Fix: delayed start (GCIStartDelay). Started at once, the first GCI vector on the GCI channel came while the
    -- dispatch call naming that channel was still running on the dispatcher frequency, so a human pilot missed it.
    if self.GCIStartDelay and self.GCIStartDelay > 0 then
        gci2v2:__Start(self.GCIStartDelay)
    else
        gci2v2:Start()
    end

    -- Dispatch-Meldung: Picture an Piloten.
    -- Tactic is not known yet at dispatch time (REDGCI2v2 picks it at COMMIT).
    -- We send Count/Type now; the tactic call comes from the GCI itself.
    local count_str, type_str, _ = self:_ClusterPicture(Cluster)
    local cs_text = cs1 .. (f2 and (", " .. cs2) or "")
    -- Fix: new. GCI channel per fighter (lead on gcifreq, wingman FreqOffset above, see REDGCI2v2) in the dispatch call.
    local channels = {}
    local chtemplate = self._gettext and self._gettext:GetEntry("CHANNEL_CALL", self.Locale)
    local fighters = { { cs = cs1, freq = gcifreq } }
    if f2 then
        fighters[2] = { cs = cs2, freq = gcifreq + (gci2v2.FreqOffset or 0.5) }
    end
    for _, f in ipairs(fighters) do
        local ch = self:_ChannelForFreq(f.freq)
        if ch and chtemplate then
            channels[#channels + 1] = self:_FillTemplate(chtemplate, { CALLSIGN = f.cs, CHNL = ch })
        else
            self:E(self.lid .. "GCI frequency " .. tostring(f.freq) .. " is not in the radio channel list - no channel in the dispatch call!")
        end
    end
    -- Fix: subtitle of the dispatch call goes to lead and wingman (was the lead only).
    local subgroups = { f1 }
    if f2 then subgroups[2] = f2 end
    self:_Transmit("DISPATCH_CALL", {
        CALLSIGN = cs_text,
        COUNT    = count_str,
        TYPE     = type_str,
        CHANNELS = table.concat(channels, " "),
    }, subgroups)

    self._engagements[ClusterKey] = {
        gci2v2     = gci2v2,
        f1Name     = f1,
        f2Name     = f2,
        clusterKey = ClusterKey,
        startTime  = timer.getTime(),
    }
    
    -- Each engagement uses two channels (base and base+0.5 MHz, see REDGCI2v2.FreqOffset),
    -- so with a 0.5 MHz spaced channel list only #channels/2 engagements fit before
    -- the announced channel would no longer exist in the list.
    local nchannels = 0
    for _ in pairs(self.RadioChannels or {}) do nchannels = nchannels + 1 end
    local slots = math.max(1, math.floor(nchannels / 2))
    self.dispatchcount = (self.dispatchcount+1) % slots
    return self
end

--- [INTERNAL] Called when engagement ends (REDGCI2v2 Stop fires).
-- AI → RTB waypoint then removed from pool.
-- Human → RTB radio call, re-enters pool after 5 min.
-- @param #REDGCIDISPATCHER self
-- @param #string ClusterKey
-- @param #table F1entry
-- @param #table F2entry
function REDGCIDISPATCHER:_OnEngagementEnd(ClusterKey, F1entry, F2entry)
    self:T(self.lid .. "Engagement end: " .. ClusterKey)
    self._engagements[ClusterKey] = nil

    local entries = F2entry and { F1entry, F2entry } or { F1entry }
    local respawn_zone = nil  -- respawn once per engagement (not once per AI fighter)
    for _, entry in ipairs(entries) do
        entry.pairedWith = nil
        entry.engagement = nil

        if entry.isHuman then
            entry.state = REDGCIDISPATCHER.STATE_RTB
            -- Fix: 15 s delay. With 3 s the call on the dispatcher frequency came while the GCI was still making its
            -- final call and "back to channel X" on the GCI frequency, so the pilot could not hear it.
            self:_Transmit("RTB_CALL",
                { CALLSIGN = entry.callsign or entry.groupName },
                entry.groupName, 15)
            local name = entry.groupName
            self:ScheduleOnce(300, function()
                if self._pool[name] then
                    self._pool[name].state = REDGCIDISPATCHER.STATE_UNKNOWN
                    self:T(self.lid .. name .. " [HUMAN] released")
                end
            end)
        else
            entry.state = REDGCIDISPATCHER.STATE_RTB
            self:_RTBAircraft(entry.groupName)
            local name = entry.groupName
            self:ScheduleOnce(600, function()
                self._pool[name] = nil
                self:T(self.lid .. name .. " [AI] removed from pool")
            end)
            if entry.zone and not respawn_zone then
                respawn_zone = entry.zone
            end
        end
    end

    -- Respawn: spawn new AI into the same zone after delay.
    -- Previously this ran per AI entry, so an AI pair respawned 2×RespawnCount fighters.
    if self.RespawnEnabled and respawn_zone then
        local zone = respawn_zone
        self:ScheduleOnce(self.RespawnDelay, function()
            if self:Is("Stopped") then return end
            self:T(self.lid .. "Respawn: " .. self.RespawnCount ..
                   "× AI → " .. zone:GetName())
            for i = 1, self.RespawnCount do
                self:_SpawnAI(zone)
            end
        end)
    end
end

--- [INTERNAL] Push RTB waypoint for AI group.
-- WaypointAir expects speed in km/h.
-- @param #REDGCIDISPATCHER self
-- @param #string GroupName
function REDGCIDISPATCHER:_RTBAircraft(GroupName)
    if not self.HomeBase then return end
    local grp = GROUP:FindByName(GroupName)
    if not grp or not grp:IsAlive() then return end

    local spd_kmh = math.max(self.OrbitSpeed, 400)  -- km/h for WaypointAir
    local c0      = grp:GetCoordinate()
    local c1      = self.HomeBase:GetCoordinate()

    grp:Route({
        c0:WaypointAir(COORDINATE.WaypointAltType.BARO,
            COORDINATE.WaypointType.TurningPoint,
            COORDINATE.WaypointAction.FlyoverPoint,
            spd_kmh, true, nil, {}, "RTB"),
        c1:WaypointAir(COORDINATE.WaypointAltType.BARO,
            COORDINATE.WaypointType.Land,
            COORDINATE.WaypointAction.Landing,
            spd_kmh, true, self.HomeBase, {}, "LAND"),
    }, 3)

    self:T(self.lid .. GroupName .. " [AI] RTB -> " .. self.HomeBaseName)
end

-- ─────────────────────────────────────────────────────────────
--  FSM handlers
-- ─────────────────────────────────────────────────────────────

--- [INTERNAL] Start handler.
-- @param #REDGCIDISPATCHER self
function REDGCIDISPATCHER:onafterStart(From, Event, To)
    self:T(self.lid .. "Start v" .. REDGCIDISPATCHER.version)

    if not self.Intel    then self:E(self.lid .. "ERROR: no INTEL set!")    return end
    if not self.ZoneSet  then self:E(self.lid .. "ERROR: no ZoneSet!")  return end
    if not self.HomeBase then self:E(self.lid .. "ERROR: no HomeBase set!") return end

    self:_InitSRS()
    self:_InitLocalization()

    self.ZoneSet:ForEachZone(function(zone)
        self:T(self.lid .. "Zone: " .. zone:GetName() ..
               " -> spawning " .. self.AiPerZone .. "x AI")
        for i = 1, self.AiPerZone do
            self:_SpawnAI(zone)
        end
    end)

    self:__Status(-REDGCIDISPATCHER.TICK_INTERVAL)
end

--- [INTERNAL] Main dispatch tick.
-- @param #REDGCIDISPATCHER self
function REDGCIDISPATCHER:onafterStatus(From, Event, To)

    self:_RefreshHumanPool()

    -- Safe removal of dead AI: collect first, then delete
    local to_remove = {}
    for name, entry in pairs(self._pool) do
        if not entry.isHuman then
            local grp = GROUP:FindByName(name)
            if (not grp or not grp:IsAlive()) and
               entry.state ~= REDGCIDISPATCHER.STATE_RTB then
                to_remove[#to_remove + 1] = name
            end
        end
    end
    for _, name in ipairs(to_remove) do
        self:_Log("Pool-: " .. name .. " dead")
        self._pool[name] = nil
    end

    local clusters = self.Intel:GetClusterTable()
    if not clusters then
        self:__Status(-REDGCIDISPATCHER.TICK_INTERVAL)
        return
    end

    -- Clean up known clusters that have disappeared
    for key in pairs(self._known_clusters) do
        local still_alive = false
        for _, cluster in pairs(clusters) do
            if self:_ClusterKey(cluster) == key and
               self:_ClusterSize(cluster) > 0 then
                still_alive = true
                break
            end
        end
        if not still_alive then
            self._known_clusters[key] = nil
            self:_Log("Cluster " .. key .. " gone - removed from known_clusters")
        end
    end

    for _, cluster in pairs(clusters) do
        local key  = self:_ClusterKey(cluster)
        local size = self:_ClusterSize(cluster)

        if size > 0 then
            -- New cluster? -> send INTEL contact to all CAP fighters
            if not self._known_clusters[key] then
                self._known_clusters[key] = true
                local count_str, type_str, rng_km = self:_ClusterPicture(cluster)
                self:_TransmitToAllCAP("INTEL_CONTACT", {
                    COUNT = count_str,
                    TYPE  = type_str,
                    RNG   = rng_km,
                })
                self:T(self.lid .. "Neuer Cluster " .. key ..
                       " → INTEL_CONTACT gesendet")
            end
            -- Count active engagements on this cluster (prefix match, so "C_1_P" does not match "C_12_P3")
            local active = 0
            local prefix = key .. "_P"
            for ek in pairs(self._engagements) do
                if string.sub(ek, 1, #prefix) == prefix then active = active + 1 end
            end

            local needed  = math.ceil(size / REDGCIDISPATCHER.UNITS_PER_PAIR)
            local to_send = math.max(0, needed - active)

            if to_send > 0 then
                local centroid  = cluster.coordinate
                local available = self:_AvailableFighters(centroid)

                self:T(self.lid .. string.format(
                    "Cluster %s size=%d need=%d pairs avail=%d fighter",
                    key, size, needed, #available))

                if #available > 0 then
                    local idx, dispatched = 1, 0
                    -- Engagement keys use a running counter: "active + n" could re-use the key of a
                    -- still running engagement after an earlier one on the same cluster had ended.
                    while dispatched < to_send and idx + 1 <= #available do
                        self._engagement_counter = self._engagement_counter + 1
                        self:_DispatchPair(
                            available[idx], available[idx+1],
                            cluster, prefix .. self._engagement_counter)
                        idx        = idx + 2
                        dispatched = dispatched + 1
                    end

                    if dispatched == 0 and #available >= 1 and size <= 1 then
                        self._engagement_counter = self._engagement_counter + 1
                        self:_DispatchPair(available[1], nil, cluster,
                            prefix .. self._engagement_counter)
                    end
                end
            end
        end
    end

    self:__Status(-REDGCIDISPATCHER.TICK_INTERVAL)
end

--- [INTERNAL] Stop handler.
-- @param #REDGCIDISPATCHER self
function REDGCIDISPATCHER:onafterStop(From, Event, To)
    self:T(self.lid .. "Stopped.")
end

-------------------------------------------------------------------------------
-- END of Class
-------------------------------------------------------------------------------
