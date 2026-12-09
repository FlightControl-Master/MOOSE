--- **Core** - Localized texts with optional sound files and subtitles.
--
-- ===
-- 
-- ## Main Features:
--
--    * Store texts under an ID per locale, similar to GetText.
--    * Attach an optional sound file with its length and a subtitle to each text.
--    * Fall back to the default locale if a text is missing in the requested locale.
--    * Aimed at class developers to offer localizable language support.
--
-- ===
--
-- ## Example Missions:
-- 
-- Demo missions can be found on [github](https://github.com/FlightControl-Master/MOOSE_MISSIONS/tree/develop/).
--       
-- ===
-- 
-- ### Author: **applevangelist**
-- ## Date: April 2022
-- 
-- ===
-- 
-- @module Core.TextAndSound
-- @image MOOSE.JPG

---
-- @type TEXTANDSOUND
-- @field #string ClassName Name of this class.
-- @field #string version Versioning.
-- @field #string lid LID for log entries.
-- @field #string locale Default locale of this object in lower case.
-- @field #table entries Entries per locale. Keys are lower-case locales, values are #TEXTANDSOUND.Entry.
-- @field #string textclass Name of the class the texts belong to, "none" if not given.
-- @extends Core.Base#BASE

--- Stores localized texts, optionally with a sound file and a subtitle, and returns them by ID and locale.
--
-- Each text is added with @{#TEXTANDSOUND.AddEntry}() under a locale and an ID. Use the same ID for the
-- translations of a text in other locales. @{#TEXTANDSOUND.GetEntry}() selects the complete entry from the requested
-- locale, or from the default locale if the requested entry is missing. The text, sound file, duration and subtitle
-- all come from the selected entry. If neither locale contains the ID, it returns `nil, nil, 0, nil`.
-- The calling code uses the returned fields for display or playback.
--
-- Locale names are case-insensitive. For example, "DE" and "de" identify the same locale.
--
-- # Example
--
--     local Texts = TEXTANDSOUND:New( "MYCLASS", "en" )
--     Texts:AddEntry( "en", "HELLO", "Hello pilot!", "hello_en.ogg", 1.5, "Hello pilot!" )
--     Texts:AddEntry( "de", "HELLO", "Hallo Pilot!" )
--     Texts:AddEntry( "en", "BYE", "Goodbye!" )
--
--     local Text, Soundfile, Soundlength, Subtitle = Texts:GetEntry( "HELLO", "DE" )
--     -- Returns "Hallo Pilot!", nil, 0, nil from the German entry.
--     local Bye = Texts:GetEntry( "BYE", "de" ) -- "Goodbye!" from the default locale.
--
-- @field #TEXTANDSOUND
TEXTANDSOUND = {
  ClassName = "TEXTANDSOUND",
  version = "0.0.1",
  lid = "",
  locale = "en",
  entries = {},
  textclass = "",
}

--- Texts of one locale.
-- @type TEXTANDSOUND.Entry
-- @field #string Classname Name of the class the texts belong to.
-- @field #string Locale Locale of the texts in lower case.
-- @field #table Data Texts of this locale. Keys are the IDs, values are #TEXTANDSOUND.Data.

--- One text with its optional sound.
-- @type TEXTANDSOUND.Data
-- @field #string ID ID of this text for retrieval.
-- @field #string Text Text, "none" if not given.
-- @field #string Soundfile (Optional) File name of the corresponding sound file.
-- @field #number Soundlength Length of the sound file in seconds, 0 if not given.
-- @field #string Subtitle (Optional) Subtitle for the sound file.

--- Convert a locale to the lower-case key used for the entries.
-- @param #string Locale (Optional) Locale, e.g. "DE" or "de".
-- @return #string Lower-case locale, or nil if no locale is given.
local function _NormalizeLocale(Locale)
  return Locale and string.lower(Locale) or nil
end

--- Create a new object. The default locale is registered without texts.
-- @param #TEXTANDSOUND self
-- @param #string ClassName (Optional) Name of the class this object provides texts for. Defaults to "none".
-- @param #string Defaultlocale (Optional) Default locale. Uses the locale from `_SETTINGS` when omitted, with "en" as the fallback.
-- @return #TEXTANDSOUND The new object.
function TEXTANDSOUND:New(ClassName,Defaultlocale)
    -- Inherit everything from BASE class.
  local self=BASE:Inherit(self, BASE:New())
  -- Set some string id for output to DCS.log file.
  self.lid=string.format("%s (%s) | ", self.ClassName, self.version)
  self.locale = _NormalizeLocale(Defaultlocale or (_SETTINGS:GetLocale() or "en"))
  self.textclass = ClassName or "none"
  self.entries = {}
  local initentry = {} -- #TEXTANDSOUND.Entry
  initentry.Classname = self.textclass
  initentry.Data = {}
  initentry.Locale = self.locale
  self.entries[self.locale] = initentry
  self:I(self.lid .. "Instantiated.")
  self:T({self.entries[self.locale]})
  return self
end

--- Add a text with its optional sound. An existing entry with the same locale and ID is replaced.
-- @param #TEXTANDSOUND self
-- @param #string Locale (Optional) Locale for this entry, e.g. "de". Pass nil to use the default locale.
-- @param #string ID (Optional) ID of this entry. Use the same ID for its translations. Defaults to "1".
-- @param #string Text (Optional) Text for this entry. Defaults to "none".
-- @param #string Soundfile (Optional) Sound file name for this entry.
-- @param #number Soundlength (Optional) Length of the sound file in seconds, defaults to 0.
-- @param #string Subtitle (Optional) Subtitle to be used alongside the sound file.
-- @return #TEXTANDSOUND self
function TEXTANDSOUND:AddEntry(Locale,ID,Text,Soundfile,Soundlength,Subtitle)
  self:T(self.lid .. "AddEntry")
  local locale = _NormalizeLocale(Locale) or self.locale
  local id = ID or "1"
  local dataentry = {} -- #TEXTANDSOUND.Data
  dataentry.ID = id
  dataentry.Text = Text or "none"
  dataentry.Soundfile = Soundfile
  dataentry.Soundlength = Soundlength or 0
  dataentry.Subtitle = Subtitle
  if not self.entries[locale] then
    local initentry = {} -- #TEXTANDSOUND.Entry
    initentry.Classname = self.textclass -- class name entry
    initentry.Data = {} -- data array
    initentry.Locale = locale -- default locale
    self.entries[locale] = initentry
  end
  self.entries[locale].Data[id] = dataentry
  self:T({self.entries[locale].Data})
  return self
end

--- [Internal] Get the data of an entry in one locale.
-- @param #TEXTANDSOUND self
-- @param #string Locale Lower-case locale.
-- @param #string ID The unique ID of the data.
-- @return #TEXTANDSOUND.Data Data of the entry, or nil if the locale or the entry does not exist.
function TEXTANDSOUND:_GetData(Locale,ID)
  local entry = self.entries[Locale] -- #TEXTANDSOUND.Entry
  return entry and entry.Data[ID] or nil
end

--- Get the complete entry in the requested locale, with the default locale as a fallback.
-- @param #TEXTANDSOUND self
-- @param #string ID ID of the entry to retrieve.
-- @param #string Locale (Optional) Locale to look up first. Pass nil to use the default locale.
-- @return #string Text Text of the selected entry, or nil if no entry was found.
-- @return #string Soundfile File name, or nil when omitted from the selected entry or no entry was found.
-- @return #number Soundlength Duration in seconds, or 0 when omitted from the selected entry or no entry was found.
-- @return #string Subtitle Subtitle, or nil when omitted from the selected entry or no entry was found.
function TEXTANDSOUND:GetEntry(ID,Locale)
  self:T(self.lid .. "GetEntry")
  local locale = _NormalizeLocale(Locale) or self.locale

  -- Requested locale first, then fall back to the default locale.
  local data = self:_GetData(locale,ID) or self:_GetData(self.locale,ID) -- #TEXTANDSOUND.Data
  if not data then
    return nil, nil, 0, nil
  end

  return data.Text, data.Soundfile, data.Soundlength, data.Subtitle
end

--- Get the default locale of this object.
-- @param #TEXTANDSOUND self
-- @return #string Default locale in lower case.
function TEXTANDSOUND:GetDefaultLocale()
  self:T(self.lid .. "GetDefaultLocale")
  return self.locale
end

--- Set the default locale of this object. @{#TEXTANDSOUND.GetEntry}() uses it if no locale is given and as fallback.
-- You can select a locale before adding its first entry. @{#TEXTANDSOUND.AddEntry}() with a nil locale adds entries to this locale.
-- @param #TEXTANDSOUND self
-- @param #string locale (Optional) New default locale, e.g. "de". Pass nil to select "en".
-- @return #TEXTANDSOUND self
function TEXTANDSOUND:SetDefaultLocale(locale)
  self:T(self.lid .. "SetDefaultLocale")
  self.locale = _NormalizeLocale(locale) or "en"
  return self
end

--- Check whether a locale is registered.
-- The initial locale is registered by @{#TEXTANDSOUND.New}(). @{#TEXTANDSOUND.AddEntry}() registers each additional locale on first use.
-- @param #TEXTANDSOUND self
-- @param #string Locale (Optional) Locale to check, e.g. "de".
-- @return #boolean True if the locale is registered. A nil locale returns false.
function TEXTANDSOUND:HasLocale(Locale)
  self:T(self.lid .. "HasLocale")
  local locale = _NormalizeLocale(Locale)
  return locale ~= nil and self.entries[locale] ~= nil
end

--- Write the text class, default locale and all entries to the DCS log.
-- Sound durations are logged in seconds with their fractional part.
-- @param #TEXTANDSOUND self
-- @return #TEXTANDSOUND self
function TEXTANDSOUND:FlushToLog()
  self:I(self.lid .. "Flushing entries:")
  local text = string.format("Textclass: %s | Default Locale: %s",self.textclass, self.locale)
  self:I(text)
  for _,_entry in pairs(self.entries) do
    local entry = _entry -- #TEXTANDSOUND.Entry
    local text = string.format("Textclassname: %s | Locale: %s",entry.Classname, entry.Locale)
    self:I(text)
    for _ID,_data in pairs(entry.Data) do
      local data = _data -- #TEXTANDSOUND.Data
      local text = string.format("ID: %s\nText: %s\nSoundfile: %s With length: %s\nSubtitle: %s",tostring(_ID), data.Text or "none",data.Soundfile or "none",tostring(data.Soundlength or 0),data.Subtitle or "none")
      self:I(text)
    end
  end
  return self
end

----------------------------------------------------------------
-- End TextAndSound
----------------------------------------------------------------
