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
-- translations of a text in other locales. @{#TEXTANDSOUND.GetEntry}() returns the entry of the requested locale.
-- If the locale or the ID does not exist there, it returns the entry of the default locale, and `nil, nil, 0, nil`
-- if the ID does not exist there either.
--
-- Locales are not case-sensitive: "DE" and "de" refer to the same locale.
--
-- # Example
--
--     local Texts = TEXTANDSOUND:New( "MYCLASS", "en" )
--     Texts:AddEntry( "en", "HELLO", "Hello pilot!", "hello_en.ogg", 1.5 )
--     Texts:AddEntry( "de", "HELLO", "Hallo Pilot!" )
--     Texts:AddEntry( "en", "BYE", "Goodbye!" )
--
--     local Text, Soundfile, Soundlength = Texts:GetEntry( "HELLO", "DE" ) -- "Hallo Pilot!", nil, 0
--     local Bye = Texts:GetEntry( "BYE", "de" )                            -- "Goodbye!" from the default locale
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
-- @param #string Locale Locale, e.g. "DE" or "de".
-- @return #string Lower-case locale, or nil if no locale is given.
local function _NormalizeLocale(Locale)
  return Locale and string.lower(Locale) or nil
end

--- Create a new object. The default locale is registered without texts.
-- @param #TEXTANDSOUND self
-- @param #string ClassName (Optional) Name of the class this instance is providing texts for, defaults to "none".
-- @param #string Defaultlocale (Optional) Default locale of this instance, defaults to the locale of `_SETTINGS` or "en". Locales are not case-sensitive.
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
-- @param #string Locale Locale to set for this entry, e.g. "de". Defaults to the default locale. Locales are not case-sensitive.
-- @param #string ID Unique(!) ID of this entry under this locale (i.e. use the same ID to get localized text for the entry in another language). Defaults to "1".
-- @param #string Text Text for this entry, defaults to "none".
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

--- Get an entry. If the entry does not exist in the requested locale, the entry of the default locale is returned.
-- @param #TEXTANDSOUND self
-- @param #string ID The unique ID of the data to be retrieved.
-- @param #string Locale (Optional) The locale of the text to be retrieved - defaults to default locale set with `New()` or `SetDefaultLocale()`. Locales are not case-sensitive.
-- @return #string Text Text or nil if not found and no fallback.
-- @return #string Soundfile Filename or nil if not found and no fallback.
-- @return #number Soundlength Length of the sound in seconds or 0 if not found and no fallback.
-- @return #string Subtitle Text for subtitle or nil if not found and no fallback.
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
-- The locale does not need to have entries; then the fallback finds no text.
-- @param #TEXTANDSOUND self
-- @param #string locale (Optional) Default locale, e.g. "de", defaults to "en". Locales are not case-sensitive.
-- @return #TEXTANDSOUND self
function TEXTANDSOUND:SetDefaultLocale(locale)
  self:T(self.lid .. "SetDefaultLocale")
  self.locale = _NormalizeLocale(locale) or "en"
  return self
end

--- Check if a locale exists, i.e. if it is the locale given to @{#TEXTANDSOUND.New}() or has entries added with @{#TEXTANDSOUND.AddEntry}().
-- @param #TEXTANDSOUND self
-- @param #string Locale Locale to check, e.g. "de". Locales are not case-sensitive.
-- @return #boolean True if the locale exists.
function TEXTANDSOUND:HasLocale(Locale)
  self:T(self.lid .. "HasLocale")
  local locale = _NormalizeLocale(Locale)
  return locale ~= nil and self.entries[locale] ~= nil
end

--- Write the default locale and all entries to the DCS log.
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
