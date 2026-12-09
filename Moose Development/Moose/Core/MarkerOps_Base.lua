--- **Core** - Tap into markers added to the F10 map by users.
--
-- **Main Features:**
--
--    * Create an easy way to tap into markers added to the F10 map by users.
--    * Recognize own tag and list of keywords.
--    * Matched keywords are handed down to functions.
--
-- ===
--
-- ### Author: **Applevangelist**
-- 
-- Date: 5 May 2021
-- 
-- ===
---
-- @module Core.MarkerOps_Base
-- @image MOOSE_Core.JPG

--------------------------------------------------------------------------
-- MARKEROPS_BASE Class Definition.
--------------------------------------------------------------------------

--- MARKEROPS_BASE class.
-- @type MARKEROPS_BASE
-- @field #string ClassName Runtime class name. Use `MARKEROPS_BASE` for string-based instance checks and trace filters.
-- @field #string lid Class id string for output to DCS log file.
-- @field #string Tag Tag to identify commands.
-- @field #table Keywords Table of keywords to recognize.
-- @field #string version Version of #MARKEROPS_BASE.
-- @field #boolean debug If `true`, show a message to all for each added or changed marker with the tag.
-- @field #boolean Casesensitive Whether tag matching distinguishes uppercase and lowercase letters. Default `true`.
-- @extends Core.Fsm#FSM

--- *Fiat lux.* -- Latin proverb.
--
-- ===
--
-- # The MARKEROPS_BASE Concept
--
-- React to tagged F10 map markers placed by players or scripts.
--
-- @{#MARKEROPS_BASE.New}() creates the listener in `Stopped` and schedules its start after one second.
-- While it is running, added, changed and removed markers whose text contains the tag trigger
-- @{#MARKEROPS_BASE.MarkAdded}, @{#MARKEROPS_BASE.MarkChanged} and @{#MARKEROPS_BASE.MarkDeleted}, respectively.
-- Implement the corresponding `OnAfter` callbacks to act on those events.
--
-- ## Tag and keywords
--
--    * The tag can be anywhere in the marker text. It is searched as plain text, so characters such as `-`, `.` or `[` have no special meaning.
--    * The tag is case-sensitive by default. Use @{#MARKEROPS_BASE.SwitchCaseSensitiveOff}() to ignore case.
--    * Keywords are searched case-insensitively as plain text, too. Each keyword contained in the marker text is handed down in the `Keywords` table.
--
-- ## Listen for your tag
--
--    local myMarker = MARKEROPS_BASE:New("TASK", {"Strike", "Recon"})
--    myMarker:SwitchCaseSensitiveOff()
--    function myMarker:OnAfterMarkChanged(From, Event, To, Text, Keywords, Coord, MarkerID, CoalitionNumber, PlayerName, EventData)
--      env.info(string.format("Marker %d from %s [%s] %s", MarkerID, PlayerName or "unknown", table.concat(Keywords, ", "), Text))
--    end
--
-- Edit a marker to read `task recon` to try the example. For a marker placed blank, the tag becomes available
-- when the player enters text and DCS sends the change event. A script can supply the text when creating a marker.
-- [DCS marker change event](https://wiki.hoggitworld.com/view/DCS_event_mark_change) · [DCS marker creation](https://wiki.hoggitworld.com/view/DCS_func_markToCoalition)
--
-- ## Callback data
--
-- All three `OnAfter` callbacks receive the same marker arguments after `From`, `Event` and `To`.
-- `PlayerName` comes from `EventData.IniPlayerName` and may be `nil`, for example when a script creates a marker.
-- `CoalitionNumber` is the marker's coalition filter from `EventData.MarkCoalition`. DCS uses `-1` when there is no coalition filter.
-- For a group-scoped marker, the group ID is available in `EventData.MarkGroupID`. [DCS marker event fields](https://wiki.hoggitworld.com/view/DCS_event_mark_added)
--
-- ## Stop and restart
--
-- @{#MARKEROPS_BASE.Stop}() moves a running listener to `Stopped` and unsubscribes from marker events.
-- @{#MARKEROPS_BASE.Start}() moves a stopped listener to `Running` and subscribes again.
-- Use @{#MARKEROPS_BASE.__Start}() and @{#MARKEROPS_BASE.__Stop}() to schedule those transitions.
--
-- @field #MARKEROPS_BASE
MARKEROPS_BASE = {
  ClassName = "MARKEROPS_BASE",
  Tag = "mytag",
  Keywords = {},
  version = "0.1.6",
  debug = false,
  Casesensitive = true,
}

--- Create a marker listener and schedule it to start after one second.
-- @param #MARKEROPS_BASE self
-- @param #string Tagname (optional) Text used to identify matching markers. Defaults to "mytag".
-- @param #table Keywords (optional) List of keyword strings to find in matching markers. Defaults to an empty list.
-- @return #MARKEROPS_BASE Listener The new marker listener.
function MARKEROPS_BASE:New(Tagname,Keywords)
   -- Inherit FSM
  local self=BASE:Inherit(self, FSM:New()) -- #MARKEROPS_BASE
  
    -- Set some string id for output to DCS.log file.
  self.lid=string.format("MARKEROPS_BASE %s | ", tostring(self.version))
  
  self.Tag = Tagname or "mytag"-- #string
  self.Keywords = Keywords or {} -- #table
  self.debug = false
  self.Casesensitive = true

  -----------------------
  --- FSM Transitions ---
  -----------------------
  
  -- Start State.
  self:SetStartState("Stopped")

  -- Add FSM transitions.
  --                 From State  -->   Event   -->   To State
  self:AddTransition("Stopped", "Start",        "Running")        -- Start the FSM.
  self:AddTransition("*",       "MarkAdded",    "*")        -- A marker with the tag was added.
  self:AddTransition("*",       "MarkChanged",  "*")        -- A marker with the tag was changed.
  self:AddTransition("*",       "MarkDeleted",  "*")        -- A marker with the tag was deleted.
  self:AddTransition("Running", "Stop",         "Stopped")        -- Stop the FSM.
  
  -- start
  self:I(self.lid..string.format("started for %s",self.Tag))
  self:__Start(1)
  return self
  
  -------------------
  -- PSEUDO Functions
  -------------------
  
   --- Triggers the FSM event "MarkAdded". Triggered when a marker with the tag is added to the F10 map.
   -- @function [parent=#MARKEROPS_BASE] MarkAdded
   -- @param #MARKEROPS_BASE self
   -- @param #string Text The text on the marker.
   -- @param #table Keywords Table of the keywords contained in the marker text.
   -- @param Core.Point#COORDINATE Coord Coordinate of the marker.
   -- @param #number MarkerID ID of the marker.
   -- @param #number CoalitionNumber Marker coalition filter as reported by DCS.
   -- @param #string PlayerName Name of the player adding the marker. `nil` when the event supplies no player name.
   -- @param Core.Event#EVENTDATA EventData The marker event data supplied by the MOOSE event dispatcher.

   --- On after "MarkAdded" event. Triggered when a marker with the tag is added to the F10 map.
   -- @function [parent=#MARKEROPS_BASE] OnAfterMarkAdded
   -- @param #MARKEROPS_BASE self
   -- @param #string From The From state.
   -- @param #string Event The Event called.
   -- @param #string To The To state.
   -- @param #string Text The text on the marker.
   -- @param #table Keywords Table of the keywords contained in the marker text.
   -- @param Core.Point#COORDINATE Coord Coordinate of the marker.
   -- @param #number MarkerID ID of the marker.
   -- @param #number CoalitionNumber Marker coalition filter as reported by DCS.
   -- @param #string PlayerName Name of the player adding the marker. `nil` when the event supplies no player name.
   -- @param Core.Event#EVENTDATA EventData The marker event data supplied by the MOOSE event dispatcher.

   --- Triggers the FSM event "MarkChanged". Triggered when a marker with the tag is changed on the F10 map.
   -- @function [parent=#MARKEROPS_BASE] MarkChanged
   -- @param #MARKEROPS_BASE self
   -- @param #string Text The text on the marker.
   -- @param #table Keywords Table of the keywords contained in the marker text.
   -- @param Core.Point#COORDINATE Coord Coordinate of the marker.
   -- @param #number MarkerID ID of the marker.
   -- @param #number CoalitionNumber Marker coalition filter as reported by DCS.
   -- @param #string PlayerName Name of the player changing the marker. `nil` when the event supplies no player name.
   -- @param Core.Event#EVENTDATA EventData The marker event data supplied by the MOOSE event dispatcher.

   --- On after "MarkChanged" event. Triggered when a marker with the tag is changed on the F10 map.
   -- @function [parent=#MARKEROPS_BASE] OnAfterMarkChanged
   -- @param #MARKEROPS_BASE self
   -- @param #string From The From state.
   -- @param #string Event The Event called.
   -- @param #string To The To state.
   -- @param #string Text The text on the marker.
   -- @param #table Keywords Table of the keywords contained in the marker text.
   -- @param Core.Point#COORDINATE Coord Coordinate of the marker.
   -- @param #number MarkerID ID of the marker.
   -- @param #number CoalitionNumber Marker coalition filter as reported by DCS.
   -- @param #string PlayerName Name of the player changing the marker. `nil` when the event supplies no player name.
   -- @param Core.Event#EVENTDATA EventData The marker event data supplied by the MOOSE event dispatcher.

   --- Triggers the FSM event "MarkDeleted". Triggered when a marker with the tag is deleted from the F10 map.
   -- @function [parent=#MARKEROPS_BASE] MarkDeleted
   -- @param #MARKEROPS_BASE self
   -- @param #string Text The text on the marker.
   -- @param #table Keywords Table of the keywords contained in the marker text.
   -- @param Core.Point#COORDINATE Coord Coordinate of the marker.
   -- @param #number MarkerID ID of the marker.
   -- @param #number CoalitionNumber Marker coalition filter as reported by DCS.
   -- @param #string PlayerName Name of the player deleting the marker. `nil` when the event supplies no player name.
   -- @param Core.Event#EVENTDATA EventData The marker event data supplied by the MOOSE event dispatcher.

   --- On after "MarkDeleted" event. Triggered when a marker with the tag is deleted from the F10 map.
   -- @function [parent=#MARKEROPS_BASE] OnAfterMarkDeleted
   -- @param #MARKEROPS_BASE self
   -- @param #string From The From state.
   -- @param #string Event The Event called.
   -- @param #string To The To state.
   -- @param #string Text The text on the marker.
   -- @param #table Keywords Table of the keywords contained in the marker text.
   -- @param Core.Point#COORDINATE Coord Coordinate of the marker.
   -- @param #number MarkerID ID of the marker.
   -- @param #number CoalitionNumber Marker coalition filter as reported by DCS.
   -- @param #string PlayerName Name of the player deleting the marker. `nil` when the event supplies no player name.
   -- @param Core.Event#EVENTDATA EventData The marker event data supplied by the MOOSE event dispatcher.

   --- Start a stopped listener and subscribe to the marker events.
   -- @function [parent=#MARKEROPS_BASE] Start
   -- @param #MARKEROPS_BASE self
   -- @param ... Optional arguments passed to the transition handlers.
   -- @return #boolean False if the transition is cancelled, otherwise nil.

   --- Schedule the Start event.
   -- @function [parent=#MARKEROPS_BASE] __Start
   -- @param #MARKEROPS_BASE self
   -- @param #number Delay Delay in seconds. A negative value allows one pending Start from a negative-delay call.
   -- @param ... Optional arguments passed to the transition handlers.

   --- Stop a running listener and unsubscribe from the marker events.
   -- @function [parent=#MARKEROPS_BASE] Stop
   -- @param #MARKEROPS_BASE self
   -- @param ... Optional arguments passed to the transition handlers.
   -- @return #boolean False if the transition is cancelled, otherwise nil.

   --- Schedule the Stop event.
   -- @function [parent=#MARKEROPS_BASE] __Stop
   -- @param #MARKEROPS_BASE self
   -- @param #number Delay Delay in seconds. A negative value allows one pending Stop from a negative-delay call.
   -- @param ... Optional arguments passed to the transition handlers.

end

--- (Internal) Handle the marker events and trigger the matching FSM event for markers with the tag.
-- @param #MARKEROPS_BASE self
-- @param Core.Event#EVENTDATA Event The event data.
-- @return #boolean `true` if the event or marker ID is missing, otherwise `nil`.
function MARKEROPS_BASE:OnEventMark(Event)
  self:T({Event})
    if Event == nil or Event.idx == nil then
      self:E("Skipping onEvent. Event or Event.idx unknown.")
      return true
    end

    -- Only markers with our tag are handled.
    local Eventtext = tostring(Event.text)
    if not self:_MatchTag(Eventtext) then
      return
    end

    local coord=COORDINATE:NewFromVec3({y=Event.pos.y, x=Event.pos.x, z=Event.pos.z})
    local matchtable = self:_MatchKeywords(Eventtext)
    local coalition = Event.MarkCoalition
    local playername = Event.IniPlayerName

    -- decision
    if Event.id==world.event.S_EVENT_MARK_ADDED then
      self:T({event="S_EVENT_MARK_ADDED", carrier=Event.IniGroupName, vec3=Event.pos})
      if self.debug then
        MESSAGE:New(string.format("Mark added at %s with text: %s",coord:ToStringLLDDM(),Eventtext),10,"Info",false):ToAll()
      end
      self:MarkAdded(Eventtext,matchtable,coord,Event.idx,coalition,playername,Event)
    elseif Event.id==world.event.S_EVENT_MARK_CHANGE then
      self:T({event="S_EVENT_MARK_CHANGE", carrier=Event.IniGroupName, vec3=Event.pos})
      if self.debug then
        MESSAGE:New(string.format("Mark changed at %s with text: %s",coord:ToStringLLDDM(),Eventtext),10,"Info",false):ToAll()
      end
      self:MarkChanged(Eventtext,matchtable,coord,Event.idx,coalition,playername,Event)
    elseif Event.id==world.event.S_EVENT_MARK_REMOVED then
      self:T({event="S_EVENT_MARK_REMOVED", carrier=Event.IniGroupName, vec3=Event.pos})
      self:MarkDeleted(Eventtext,matchtable,coord,Event.idx,coalition,playername,Event)
    end
end

--- (Internal) Search for the tag as plain text using the configured case sensitivity.
-- @param #MARKEROPS_BASE self
-- @param #string Eventtext Text added to the marker.
-- @return #boolean If `true`, the event text contains the tag.
function MARKEROPS_BASE:_MatchTag(Eventtext)
  local text = Eventtext
  local tag = self.Tag
  if self.Casesensitive == false then
    text = string.lower(text)
    tag = string.lower(tag)
  end
  return string.find(text,tag,1,true) ~= nil
end

--- (Internal) Search for keywords as case-insensitive plain text.
-- @param #MARKEROPS_BASE self
-- @param #string Eventtext Text added to the marker.
-- @return #table Keywords contained in the event text.
function MARKEROPS_BASE:_MatchKeywords(Eventtext)
  local matchtable = {}
  local text = string.lower(Eventtext)
  for _index,_word in pairs (self.Keywords) do
    if string.find(text,string.lower(_word),1,true) then
      table.insert(matchtable,_word)
    end
  end
  return matchtable
end

--- On before "MarkAdded" event. Triggered when a marker with the tag is added to the F10 map.
 -- @param #MARKEROPS_BASE self
 -- @param #string From The From state.
 -- @param #string Event The Event called.
 -- @param #string To The To state.
 -- @param #string Text The text on the marker.
 -- @param #table Keywords Table of the keywords contained in the marker text.
 -- @param Core.Point#COORDINATE Coord Coordinate of the marker.
 -- @param #number MarkerID ID of the marker.
 -- @param #number CoalitionNumber Marker coalition filter as reported by DCS.
function MARKEROPS_BASE:onbeforeMarkAdded(From,Event,To,Text,Keywords,Coord,MarkerID,CoalitionNumber)
  self:T({self.lid,From,Event,To,Text,Keywords,Coord:ToStringLLDDM()})
end

--- On before "MarkChanged" event. Triggered when a marker with the tag is changed on the F10 map.
 -- @param #MARKEROPS_BASE self
 -- @param #string From The From state.
 -- @param #string Event The Event called.
 -- @param #string To The To state.
 -- @param #string Text The text on the marker.
 -- @param #table Keywords Table of the keywords contained in the marker text.
 -- @param Core.Point#COORDINATE Coord Coordinate of the marker.
 -- @param #number MarkerID ID of the marker.
 -- @param #number CoalitionNumber Marker coalition filter as reported by DCS.
function MARKEROPS_BASE:onbeforeMarkChanged(From,Event,To,Text,Keywords,Coord,MarkerID,CoalitionNumber)
  self:T({self.lid,From,Event,To,Text,Keywords,Coord:ToStringLLDDM()})
end

--- On before "MarkDeleted" event. Triggered when a marker with the tag is deleted from the F10 map.
 -- @param #MARKEROPS_BASE self
 -- @param #string From The From state.
 -- @param #string Event The Event called.
 -- @param #string To The To state.
function MARKEROPS_BASE:onbeforeMarkDeleted(From,Event,To)
  self:T({self.lid,From,Event,To})
end

--- On enter "Running" state. Subscribe to the marker events.
 -- @param #MARKEROPS_BASE self
 -- @param #string From The From state.
 -- @param #string Event The Event called.
 -- @param #string To The To state.
function MARKEROPS_BASE:onenterRunning(From,Event,To)
  self:T({self.lid,From,Event,To})
  self:HandleEvent(EVENTS.MarkAdded, self.OnEventMark)
  self:HandleEvent(EVENTS.MarkChange, self.OnEventMark)
  self:HandleEvent(EVENTS.MarkRemoved, self.OnEventMark)
end

--- On enter "Stopped" state. Unsubscribe from the marker events.
 -- @param #MARKEROPS_BASE self
 -- @param #string From The From state.
 -- @param #string Event The Event called.
 -- @param #string To The To state.
function MARKEROPS_BASE:onenterStopped(From,Event,To)
  self:T({self.lid,From,Event,To})
  -- unsubscribe from events
  self:UnHandleEvent(EVENTS.MarkAdded)
  self:UnHandleEvent(EVENTS.MarkChange)
  self:UnHandleEvent(EVENTS.MarkRemoved)
end

--- Switch off case sensitive matching of the tag. Keywords are always matched case-insensitively.
 -- @param #MARKEROPS_BASE self
 -- @return #MARKEROPS_BASE self
function MARKEROPS_BASE:SwitchCaseSensitiveOff()
  self.Casesensitive = false
  return self
end

--- Switch on case sensitive matching of the tag. This is the default.
 -- @param #MARKEROPS_BASE self
 -- @return #MARKEROPS_BASE self
function MARKEROPS_BASE:SwitchCaseSensitiveOn()
  self.Casesensitive = true
  return self
end

--------------------------------------------------------------------------
-- MARKEROPS_BASE Class Definition End.
--------------------------------------------------------------------------
