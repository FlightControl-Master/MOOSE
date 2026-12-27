--- **Core** - Manages various settings for missions, providing a menu for players to tweak settings in running missions.
--
-- ===
--
-- ## Features:
--
--   * Mission settings provide default settings, while player settings override mission settings.
--   * Provide a player settings menu to select between different coordinate formats for A2G and A2A coordinates.
--   * Provide a player settings menu to select between different message display times.
--   * Provide a player settings menu to select between the metric and the imperial system.
--
-- ===
--
-- The documentation of the SETTINGS class can be found further in this document.
--
-- ===
--
-- # **AUTHORS and CONTRIBUTIONS**
--
-- ### Contributions:
--
-- ### Authors:
--
--   * **FlightControl**: Design & Programming
--
-- @module Core.Settings
-- @image Core_Settings.JPG


---
-- @type SETTINGS
-- @field #boolean ShowPlayerMenu If *true*, players get a settings menu when they enter a slot. Only evaluated on `_SETTINGS`. Default *true*.
-- @field #boolean MenuShort If *true*, the player menus use short texts. Only evaluated on `_SETTINGS`. Default *false*.
-- @field #boolean MenuStatic If *true*, the player menus show all options and are not rebuilt after a change. Only evaluated on `_SETTINGS`. Default *false*.
-- @extends Core.Base#BASE

--- Takes care of various settings that influence the behavior of certain functionalities and classes within the MOOSE framework.
--
-- ===
--
-- The SETTINGS class takes care of various settings that influence the behavior of certain functionalities and classes within the MOOSE framework.
-- SETTINGS can work on 2 levels:
--
--   - **Default settings**: A running mission has **Default settings**.
--   - **Player settings**: For each player its own **Player settings** can be defined, overriding the **Default settings**.
--
-- So, when there isn't any **Player setting** defined for a player for a specific setting, or, the player cannot be identified, the **Default setting** will be used instead.
--
-- # 1) \_SETTINGS object
--
-- MOOSE defines by default a singleton object called **\_SETTINGS**. Use this object to modify all the **Default settings** for a running mission.
--
-- The **Default settings** are:
--
--   - Measurement system: Metric.
--   - A2G coordinates: BR. A2A coordinates: BRAA.
--   - LL accuracy: 3. MGRS accuracy: 5.
--   - Message display times: Briefing 180 s, Detailed 60 s, Information 30 s, Overview 60 s, Update 15 s.
--   - Era: Modern. Locale: "en".
--
-- For each player, MOOSE will automatically allocate also a **player settings** object, and will expose a radio menu to allow the player to adapt the settings to his own preferences.
-- The player settings are kept per player name for the whole mission, also when the player changes the slot.
-- Values that are not set in the player settings follow the current **Default settings**, also when those are changed later.
-- A mission script can get or create the settings of a player with @{#SETTINGS.Set}( PlayerName ).
--
-- Example:
--
--      local PlayerSettings = SETTINGS:Set( "Pilot" )
--      PlayerSettings:SetImperial():SetA2G_MGRS()
--      _SETTINGS:SetLocale( "de" )
--      local Locale = PlayerSettings:GetLocale() -- "de" if the player has no locale override.
--
-- # 2) SETTINGS Menu
--
-- Settings can be adapted by the Players through **radio menus, which are automatically available in the mission**.
-- The F10 menu is named `Settings "<player name>"`.
-- The **Default settings** can only be changed by the mission script, using the \_SETTINGS object.
-- The "System Settings" menu no longer exists. `SetSystemMenu()` only logs a warning, so that older mission scripts keep running.
-- To migrate from `SetSystemMenu()`, configure the default settings directly on `_SETTINGS` in the mission script.
-- Use setters such as @{#SETTINGS.SetMetric}() and @{#SETTINGS.SetMessageTime}().
--
-- ## 2.1) Player settings menu
--
-- A menu is created automatically per Player Slot (group) that allows to modify the **Player** settings.
-- So, when joining a slot, a menu will be available that allows to change the settings parameters **FOR THE PLAYER ONLY**!
-- Note that when a player has not chosen a specific setting, the **Default settings** will be used.
--
-- ## 2.2) Show or Hide the Player Setting menus
--
-- Call @{#SETTINGS.SetPlayerMenuOff}() or @{#SETTINGS.SetPlayerMenuOn}() on `_SETTINGS` to control player menu visibility.
-- MOOSE checks this setting when creating or rebuilding a player settings menu, for example after a slot change.
--
-- Example:
--
--      _SETTINGS:SetPlayerMenuOff() -- Hide player settings menus on creation or rebuild.
--      _SETTINGS:SetPlayerMenuOn() -- Show player settings menus on creation or rebuild.
--
-- ## 2.3) Menu layout
--
-- The following options apply to the player menus of all players, also when called on a player settings object:
--
--   - @{#SETTINGS.SetMenutextShort}(): Use short menu texts, which are better suited for VR.
--   - @{#SETTINGS.SetMenuStatic}(): Show all options in the menu and do not rebuild the menu after a change.
--
-- # 3) Settings
--
-- There are different settings that are managed and applied within the MOOSE framework.
-- They are evaluated, for example, by @{Core.Point#COORDINATE.ToStringA2G}(), @{Core.Point#COORDINATE.ToStringA2A}() and @{Core.Message#MESSAGE}.
-- These methods accept a settings object as parameter. Without it, they use the settings of the player or the **Default settings**.
-- See below a comprehensive description of each.
--
-- ## 3.1) **A2G coordinates** display formatting
--
-- ### 3.1.1) A2G coordinates setting **types**
--
-- Will customize which display format is used to indicate A2G coordinates in text.
--
--   - A2G BR: [Bearing Range](https://en.wikipedia.org/wiki/Bearing_\(navigation\)).
--   - A2G MGRS: The [Military Grid Reference System](https://en.wikipedia.org/wiki/Military_Grid_Reference_System). The accuracy can also be adapted.
--   - A2G LL DMS: Latitude Longitude [Degrees Minutes Seconds](https://en.wikipedia.org/wiki/Geographic_coordinate_conversion). The accuracy can also be adapted.
--   - A2G LL DDM: Latitude Longitude [Decimal Degrees Minutes](https://en.wikipedia.org/wiki/Decimal_degrees). The accuracy can also be adapted.
--
-- ### 3.1.2) A2G coordinates setting **menu**
--
-- The settings can be changed by using the **Player settings menu** on the Player Slot.
--
-- ### 3.1.3) A2G coordinates setting **methods**
--
-- There are different methods that can be used to change the **Default settings** using the \_SETTINGS object.
--
--   - @{#SETTINGS.SetA2G_BR}(): Enable the BR display formatting by default.
--   - @{#SETTINGS.SetA2G_MGRS}(): Enable the MGRS display formatting by default. Use @{#SETTINGS.SetMGRS_Accuracy}() to adapt the accuracy of the MGRS formatting.
--   - @{#SETTINGS.SetA2G_LL_DMS}(): Enable the LL DMS display formatting by default. Use @{#SETTINGS.SetLL_Accuracy}() to adapt the number of decimal places of the seconds.
--   - @{#SETTINGS.SetA2G_LL_DDM}(): Enable the LL DDM display formatting by default. Use @{#SETTINGS.SetLL_Accuracy}() to adapt the number of decimal places of the minutes.
--
-- The current format can be checked with @{#SETTINGS.IsA2G_BR}(), @{#SETTINGS.IsA2G_MGRS}(), @{#SETTINGS.IsA2G_LL_DMS}() and @{#SETTINGS.IsA2G_LL_DDM}().
--
-- ### 3.1.4) A2G coordinates setting - additional notes
--
-- With BR selected, @{Core.Point#COORDINATE.ToStringA2G}() uses the supplied reference object, such as a player or AI unit.
-- When the reference is omitted, the method formats the coordinates as MGRS.
--
-- ## 3.2) **A2A coordinates** formatting
--
-- ### 3.2.1) A2A coordinates setting **types**
--
-- Will customize which display format is used to indicate A2A coordinates in text.
--
--   - A2A BRAA: [Bearing Range Altitude Aspect](https://en.wikipedia.org/wiki/Bearing_\(navigation\)).
--   - A2A MGRS: The [Military Grid Reference System](https://en.wikipedia.org/wiki/Military_Grid_Reference_System). The accuracy can also be adapted.
--   - A2A LL DMS: Latitude Longitude [Degrees Minutes Seconds](https://en.wikipedia.org/wiki/Geographic_coordinate_conversion). The accuracy can also be adapted.
--   - A2A LL DDM: Latitude Longitude [Decimal Degrees and Minutes](https://en.wikipedia.org/wiki/Decimal_degrees). The accuracy can also be adapted.
--   - A2A BULLS: [Bullseye](http://falcon4.wikidot.com/concepts:bullseye).
--
-- ### 3.2.2) A2A coordinates setting **menu**
--
-- The settings can be changed by using the **Player settings menu** on the Player Slot.
--
-- ### 3.2.3) A2A coordinates setting **methods**
--
-- There are different methods that can be used to change the **Default settings** using the \_SETTINGS object.
--
--   - @{#SETTINGS.SetA2A_BRAA}(): Enable the BRAA display formatting by default.
--   - @{#SETTINGS.SetA2A_MGRS}(): Enable the MGRS display formatting by default. Use @{#SETTINGS.SetMGRS_Accuracy}() to adapt the accuracy of the MGRS formatting.
--   - @{#SETTINGS.SetA2A_LL_DMS}(): Enable the LL DMS display formatting by default. Use @{#SETTINGS.SetLL_Accuracy}() to adapt the number of decimal places of the seconds.
--   - @{#SETTINGS.SetA2A_LL_DDM}(): Enable the LL DDM display formatting by default. Use @{#SETTINGS.SetLL_Accuracy}() to adapt the number of decimal places of the minutes.
--   - @{#SETTINGS.SetA2A_BULLS}(): Enable the BULLSeye display formatting by default.
--
-- The current format can be checked with @{#SETTINGS.IsA2A_BRAA}(), @{#SETTINGS.IsA2A_MGRS}(), @{#SETTINGS.IsA2A_LL_DMS}(), @{#SETTINGS.IsA2A_LL_DDM}() and @{#SETTINGS.IsA2A_BULLS}().
--
-- ### 3.2.4) A2A coordinates settings - additional notes
--
-- With BRAA selected, @{Core.Point#COORDINATE.ToStringA2A}() uses the supplied reference object, such as a player or AI unit.
-- When the reference is omitted, the method formats the coordinates as MGRS.
--
-- ## 3.3) **Coordinate accuracy**
--
--   - **MGRS accuracy** (@{#SETTINGS.SetMGRS_Accuracy}(), @{#SETTINGS.GetMGRS_Accuracy}()): Number of digits per axis, 0 to 5. 5 gives a precision of 1 m, 0 shows only the grid square.
--   - **LL accuracy** (@{#SETTINGS.SetLL_Accuracy}(), @{#SETTINGS.GetLL_Accuracy}()): Number of decimal places of the seconds (LL DMS) or of the minutes (LL DDM).
--
-- The player settings menu offers LL accuracy 0 to 4 and MGRS accuracy 0 to 5.
--
-- ## 3.4) **Measurements** formatting
--
-- ### 3.4.1) Measurements setting **types**
--
-- Will customize the measurement system used for distances, altitudes and speeds in texts, e.g. by COORDINATE, RANGE, CTLD or CSAR.
--
--   - **Metric** system: Applies the [Metric system](https://en.wikipedia.org/wiki/Metric_system), e.g. kilometers and meters.
--   - **Imperial** system: Applies the [Imperial system](https://en.wikipedia.org/wiki/Imperial_units), e.g. nautical miles and feet.
--
-- ### 3.4.2) Measurements setting **menu**
--
-- The settings can be changed by using the **Player settings menu** on the Player Slot.
--
-- ### 3.4.3) Measurements setting **methods**
--
-- There are different methods that can be used to change the **Default settings** using the \_SETTINGS object.
--
--   - @{#SETTINGS.SetMetric}(): Enable the Metric system.
--   - @{#SETTINGS.SetImperial}(): Enable the Imperial system.
--
-- The current system can be checked with @{#SETTINGS.IsMetric}() and @{#SETTINGS.IsImperial}().
--
-- ## 3.5) **Message** display times
--
-- ### 3.5.1) Message setting **types**
--
-- There are various **Message Types** that define how long a message is displayed.
-- The display times apply only to messages created with a type by @{Core.Message#MESSAGE.NewType}().
-- Messages created by @{Core.Message#MESSAGE.New}() use their own duration.
--
--   - **Update** message: A short update message.
--   - **Information** message: Provides new information **while** executing a mission.
--   - **Briefing** message: Provides a complete briefing **before** executing a mission.
--   - **Overview report**: Provides a short report overview, the summary of the report.
--   - **Detailed report**: Provides a complete report.
--
-- A display time of 0 seconds suppresses the messages of this type.
-- Pass `nil` to @{#SETTINGS.SetMessageTime}() on a player profile to clear its override and use the current mission default.
-- If the selected settings and `_SETTINGS` have no duration for the requested type, @{Core.Message#MESSAGE} uses the
-- duration for `MESSAGE.Type.Information`. If that duration is also undefined, MESSAGE logs an error and skips the message.
--
-- ### 3.5.2) Message setting **menu**
--
-- The settings can be changed by using the **Player settings menu** on the Player Slot.
--
-- Each Message Type has specific timings that will be applied when the message is displayed.
-- The Settings Menu will provide for each Message Type a selection of proposed durations from which can be chosen.
-- So the player can choose its own amount of seconds how long a message should be displayed of a certain type.
-- Note that **Update** messages can be chosen not to be displayed at all!
--
-- ### 3.5.3) Message setting **methods**
--
-- There are different methods that can be used to change the **Default settings** using the \_SETTINGS object.
--
--   - @{#SETTINGS.SetMessageTime}(): Define for a specific @{Core.Message#MESSAGE.Type} the duration to be displayed in seconds.
--   - @{#SETTINGS.GetMessageTime}(): Retrieves for a specific @{Core.Message#MESSAGE.Type} the duration to be displayed in seconds.
--
-- ## 3.6) **Locale**
--
-- The locale defines the default language of texts, e.g. for @{Core.TextAndSound#TEXTANDSOUND}.
-- Use @{#SETTINGS.SetLocale}() to set it and @{#SETTINGS.GetLocale}() to get it.
--
-- ## 3.7) **Era** of the battle
--
-- The era of the battle can be stored in the settings. Note that currently no MOOSE class evaluates this setting.
-- There are 4 era defined within the settings:
--
--   - **WWII** era: Use for warfare with equipment during the world war II time.
--   - **Korea** era: Use for warfare with equipment during the Korea war time.
--   - **Cold War** era: Use for warfare with equipment during the cold war time.
--   - **Modern** era: Use for warfare with modern equipment in the 2000s.
--
-- There are different API defined that you can use with the _SETTINGS object to configure your mission script to work in one of the 4 era:
-- @{#SETTINGS.SetEraWWII}(), @{#SETTINGS.SetEraKorea}(), @{#SETTINGS.SetEraCold}(), @{#SETTINGS.SetEraModern}()
--
-- ===
--
-- @field #SETTINGS
SETTINGS = {
  ClassName = "SETTINGS",
  ShowPlayerMenu = true,
  MenuShort = false,
  MenuStatic = false,
}

SETTINGS.__Enum = {}

---
-- @type SETTINGS.__Enum.Era
-- @field #number WWII
-- @field #number Korea
-- @field #number Cold
-- @field #number Modern
SETTINGS.__Enum.Era = {
  WWII = 1,
  Korea = 2,
  Cold = 3,
  Modern = 4,
}

do -- SETTINGS

  --- SETTINGS constructor.
  -- Without a player name, a new default settings object is created. MOOSE uses this to create `_SETTINGS`.
  -- With a player name, returns or creates the profile stored under that name for the mission.
  -- Unset profile values follow the current `_SETTINGS`.
  -- @param #SETTINGS self
  -- @param #string PlayerName (Optional) Get or create the settings of this player.
  -- @return #SETTINGS The settings object.
  function SETTINGS:Set( PlayerName )

    if PlayerName == nil then
      local self = BASE:Inherit( SETTINGS, BASE:New() ) -- #SETTINGS
      self:SetMetric() -- Defaults
      self:SetA2G_BR() -- Defaults
      self:SetA2A_BRAA() -- Defaults
      self:SetLL_Accuracy( 3 ) -- Defaults
      self:SetMGRS_Accuracy( 5 ) -- Defaults
      self:SetMessageTime( MESSAGE.Type.Briefing, 180 )
      self:SetMessageTime( MESSAGE.Type.Detailed, 60 )
      self:SetMessageTime( MESSAGE.Type.Information, 30 )
      self:SetMessageTime( MESSAGE.Type.Overview, 60 )
      self:SetMessageTime( MESSAGE.Type.Update, 15 )
      self:SetEraModern()
      self:SetLocale("en")
      return self
    else
      local Settings = _DATABASE:GetPlayerSettings( PlayerName )
      if not Settings then
        -- Create the player settings from the class, so that unset values fall back to the current default settings.
        Settings = BASE:Inherit( SETTINGS, BASE:New() ) -- #SETTINGS
        _DATABASE:SetPlayerSettings( PlayerName, Settings )
      end
      return Settings
    end
  end

  --- Set short text for menus on (*true*) or off (*false*).
  -- Short text are better suited for, e.g., VR.
  -- This option always applies to the default settings object `_SETTINGS` and thus to all players.
  -- @param #SETTINGS self
  -- @param #boolean onoff If *true* use short menu texts. If *false* long ones (default).
  -- @return #SETTINGS self
  function SETTINGS:SetMenutextShort( onoff )
    _SETTINGS.MenuShort = onoff
    return self
  end

  --- Set menu to be static.
  -- This option always applies to the default settings object `_SETTINGS` and thus to all players.
  -- @param #SETTINGS self
  -- @param #boolean onoff If *true* menu is static. If *false* menu will be updated after changes (default).
  -- @return #SETTINGS self
  function SETTINGS:SetMenuStatic( onoff )
    _SETTINGS.MenuStatic = onoff
    return self
  end

  --- Returns the default settings to fall back to if a setting is not defined in this settings object.
  -- @param #SETTINGS self
  -- @return #SETTINGS The default settings `_SETTINGS`, or `nil` if this is the default settings object itself.
  function SETTINGS:_GetDefaults()
    if self ~= _SETTINGS then
      return _SETTINGS
    end
    return nil
  end

  --- Sets the SETTINGS metric.
  -- @param #SETTINGS self
  -- @return #SETTINGS self
  function SETTINGS:SetMetric()
    self.Metric = true
    return self
  end

  --- Sets the SETTINGS default text locale.
  -- @param #SETTINGS self
  -- @param #string Locale Locale, e.g. "en" or "de". Default "en".
  -- @return #SETTINGS self
  function SETTINGS:SetLocale( Locale )
    self.Locale = Locale or "en"
    return self
  end

  --- Gets the SETTINGS text locale.
  -- @param #SETTINGS self
  -- @return #string Locale, or the locale of the default settings if none is set.
  function SETTINGS:GetLocale()
    local Defaults = self:_GetDefaults()
    return self.Locale or ( Defaults and Defaults:GetLocale() )
  end

  --- Gets if the SETTINGS is metric.
  -- @param #SETTINGS self
  -- @return #boolean true if metric.
  function SETTINGS:IsMetric()
    if self.Metric ~= nil then
      return self.Metric == true
    end
    local Defaults = self:_GetDefaults()
    return Defaults ~= nil and Defaults:IsMetric()
  end

  --- Sets the SETTINGS imperial.
  -- @param #SETTINGS self
  -- @return #SETTINGS self
  function SETTINGS:SetImperial()
    self.Metric = false
    return self
  end

  --- Gets if the SETTINGS is imperial.
  -- @param #SETTINGS self
  -- @return #boolean true if imperial.
  function SETTINGS:IsImperial()
    if self.Metric ~= nil then
      return self.Metric == false
    end
    local Defaults = self:_GetDefaults()
    return Defaults ~= nil and Defaults:IsImperial()
  end

  --- Sets the SETTINGS LL accuracy.
  -- For LL DMS, this is the number of decimal places of the seconds. For LL DDM, it is the number of decimal places of the minutes.
  -- @param #SETTINGS self
  -- @param #number LL_Accuracy Number of decimal places, typically 0 to 4.
  -- @return #SETTINGS self
  function SETTINGS:SetLL_Accuracy( LL_Accuracy )
    self.LL_Accuracy = LL_Accuracy
    return self
  end

  --- Gets the SETTINGS LL accuracy.
  -- @param #SETTINGS self
  -- @return #number Number of decimal places, or the accuracy of the default settings if none is set.
  function SETTINGS:GetLL_Accuracy()
    local Defaults = self:_GetDefaults()
    return self.LL_Accuracy or ( Defaults and Defaults:GetLL_Accuracy() )
  end

  --- Gets the SETTINGS LL accuracy. Same as @{#SETTINGS.GetLL_Accuracy}().
  -- @param #SETTINGS self
  -- @return #number Number of decimal places, or the accuracy of the default settings if none is set.
  function SETTINGS:GetLL_DDM_Accuracy()
    return self:GetLL_Accuracy()
  end

  --- Sets the SETTINGS MGRS accuracy.
  -- @param #SETTINGS self
  -- @param #number MGRS_Accuracy 0 to 5
  -- @return #SETTINGS self
  function SETTINGS:SetMGRS_Accuracy( MGRS_Accuracy )
    self.MGRS_Accuracy = MGRS_Accuracy
    return self
  end

  --- Gets the SETTINGS MGRS accuracy.
  -- @param #SETTINGS self
  -- @return #number MGRS accuracy, or the accuracy of the default settings if none is set.
  function SETTINGS:GetMGRS_Accuracy()
    local Defaults = self:_GetDefaults()
    return self.MGRS_Accuracy or ( Defaults and Defaults:GetMGRS_Accuracy() )
  end

  --- Sets the SETTINGS Message Display Timing of a MessageType
  -- @param #SETTINGS self
  -- @param Core.Message#MESSAGE.Type MessageType The type of the message.
  -- @param #number MessageTime (Optional) Display time in seconds. Use `0` to suppress the message type or `nil` to clear the entry for this settings object.
  -- @return #SETTINGS self
  function SETTINGS:SetMessageTime( MessageType, MessageTime )
    self.MessageTypeTimings = self.MessageTypeTimings or {}
    self.MessageTypeTimings[MessageType] = MessageTime
    return self
  end

  --- Gets the SETTINGS Message Display Timing of a MessageType
  -- @param #SETTINGS self
  -- @param Core.Message#MESSAGE.Type MessageType The type of the message.
  -- @return #number Display time in seconds, or `nil` if no time is defined for this type, neither here nor in the default settings.
  function SETTINGS:GetMessageTime( MessageType )
    local MessageTime = self.MessageTypeTimings and self.MessageTypeTimings[MessageType]
    if MessageTime then
      return MessageTime
    end
    local Defaults = self:_GetDefaults()
    return Defaults and Defaults:GetMessageTime( MessageType )
  end

  --- Checks whether the A2G coordinate system of this settings object, or of the default settings if none is set, equals the given system.
  -- @param #SETTINGS self
  -- @param #string A2GSystem Coordinate system, e.g. "LL DMS".
  -- @return #boolean true if the A2G coordinate system matches.
  function SETTINGS:_IsA2GSystem( A2GSystem )
    if self.A2GSystem then
      return self.A2GSystem == A2GSystem
    end
    local Defaults = self:_GetDefaults()
    return Defaults ~= nil and Defaults:_IsA2GSystem( A2GSystem )
  end

  --- Checks whether the A2A coordinate system of this settings object, or of the default settings if none is set, equals the given system.
  -- @param #SETTINGS self
  -- @param #string A2ASystem Coordinate system, e.g. "BRAA".
  -- @return #boolean true if the A2A coordinate system matches.
  function SETTINGS:_IsA2ASystem( A2ASystem )
    if self.A2ASystem then
      return self.A2ASystem == A2ASystem
    end
    local Defaults = self:_GetDefaults()
    return Defaults ~= nil and Defaults:_IsA2ASystem( A2ASystem )
  end

  --- Sets A2G LL DMS
  -- @param #SETTINGS self
  -- @return #SETTINGS self
  function SETTINGS:SetA2G_LL_DMS()
    self.A2GSystem = "LL DMS"
    return self
  end

  --- Sets A2G LL DDM
  -- @param #SETTINGS self
  -- @return #SETTINGS self
  function SETTINGS:SetA2G_LL_DDM()
    self.A2GSystem = "LL DDM"
    return self
  end

  --- Is LL DMS
  -- @param #SETTINGS self
  -- @return #boolean true if LL DMS
  function SETTINGS:IsA2G_LL_DMS()
    return self:_IsA2GSystem( "LL DMS" )
  end

  --- Is LL DDM
  -- @param #SETTINGS self
  -- @return #boolean true if LL DDM
  function SETTINGS:IsA2G_LL_DDM()
    return self:_IsA2GSystem( "LL DDM" )
  end

  --- Sets A2G MGRS
  -- @param #SETTINGS self
  -- @return #SETTINGS self
  function SETTINGS:SetA2G_MGRS()
    self.A2GSystem = "MGRS"
    return self
  end

  --- Is MGRS
  -- @param #SETTINGS self
  -- @return #boolean true if MGRS
  function SETTINGS:IsA2G_MGRS()
    return self:_IsA2GSystem( "MGRS" )
  end

  --- Sets A2G BR
  -- @param #SETTINGS self
  -- @return #SETTINGS self
  function SETTINGS:SetA2G_BR()
    self.A2GSystem = "BR"
    return self
  end

  --- Is BR
  -- @param #SETTINGS self
  -- @return #boolean true if BR
  function SETTINGS:IsA2G_BR()
    return self:_IsA2GSystem( "BR" )
  end

  --- Sets A2A BRAA
  -- @param #SETTINGS self
  -- @return #SETTINGS self
  function SETTINGS:SetA2A_BRAA()
    self.A2ASystem = "BRAA"
    return self
  end

  --- Is BRAA
  -- @param #SETTINGS self
  -- @return #boolean true if BRAA
  function SETTINGS:IsA2A_BRAA()
    return self:_IsA2ASystem( "BRAA" )
  end

  --- Sets A2A BULLS
  -- @param #SETTINGS self
  -- @return #SETTINGS self
  function SETTINGS:SetA2A_BULLS()
    self.A2ASystem = "BULLS"
    return self
  end

  --- Is BULLS
  -- @param #SETTINGS self
  -- @return #boolean true if BULLS
  function SETTINGS:IsA2A_BULLS()
    return self:_IsA2ASystem( "BULLS" )
  end

  --- Sets A2A LL DMS
  -- @param #SETTINGS self
  -- @return #SETTINGS self
  function SETTINGS:SetA2A_LL_DMS()
    self.A2ASystem = "LL DMS"
    return self
  end

  --- Sets A2A LL DDM
  -- @param #SETTINGS self
  -- @return #SETTINGS self
  function SETTINGS:SetA2A_LL_DDM()
    self.A2ASystem = "LL DDM"
    return self
  end

  --- Is LL DMS
  -- @param #SETTINGS self
  -- @return #boolean true if LL DMS
  function SETTINGS:IsA2A_LL_DMS()
    return self:_IsA2ASystem( "LL DMS" )
  end

  --- Is LL DDM
  -- @param #SETTINGS self
  -- @return #boolean true if LL DDM
  function SETTINGS:IsA2A_LL_DDM()
    return self:_IsA2ASystem( "LL DDM" )
  end

  --- Sets A2A MGRS
  -- @param #SETTINGS self
  -- @return #SETTINGS self
  function SETTINGS:SetA2A_MGRS()
    self.A2ASystem = "MGRS"
    return self
  end

  --- Is MGRS
  -- @param #SETTINGS self
  -- @return #boolean true if MGRS
  function SETTINGS:IsA2A_MGRS()
    return self:_IsA2ASystem( "MGRS" )
  end

  --- Enables player settings menus.
  -- Call this on `_SETTINGS`. The setting applies the next time MOOSE creates or rebuilds a player settings menu.
  -- @param #SETTINGS self
  -- @return #SETTINGS self
  -- @usage
  --   _SETTINGS:SetPlayerMenuOn() -- will enable the player menus.
  function SETTINGS:SetPlayerMenuOn()
    self.ShowPlayerMenu = true
    return self
  end

  --- Disables player settings menus.
  -- Call this on `_SETTINGS`. The setting applies the next time MOOSE creates or rebuilds a player settings menu.
  -- @param #SETTINGS self
  -- @return #SETTINGS self
  -- @usage
  --   _SETTINGS:SetPlayerMenuOff() -- will disable the player menus.
  function SETTINGS:SetPlayerMenuOff()
    self.ShowPlayerMenu = false
    return self
  end

  --- **[Deprecated]** Formerly created the "System Settings" menu for a group. This menu no longer exists, the function only logs a warning once.
  -- Configure the default settings on `_SETTINGS` in the mission script instead, e.g. with @{#SETTINGS.SetMetric}() or @{#SETTINGS.SetA2G_MGRS}().
  -- @param #SETTINGS self
  -- @param Wrapper.Group#GROUP MenuGroup (Optional) Not used.
  -- @param #table RootMenu (Optional) Not used.
  -- @return #SETTINGS self
  function SETTINGS:SetSystemMenu( MenuGroup, RootMenu )
    -- Fix: new. The function was removed together with the system menu, so older mission scripts stopped with a nil error.
    if not SETTINGS.SystemMenuWarned then
      SETTINGS.SystemMenuWarned = true
      self:E( "SETTINGS:SetSystemMenu() is deprecated and has no effect. Configure the default settings on _SETTINGS in the mission script instead, e.g. _SETTINGS:SetMetric()." )
    end
    return self
  end

  --- Updates the menu of the player seated in the PlayerUnit.
  -- @param #SETTINGS self
  -- @param Wrapper.Client#CLIENT PlayerUnit
  -- @return #SETTINGS self
  function SETTINGS:SetPlayerMenu( PlayerUnit )

    if _SETTINGS.ShowPlayerMenu == true then

      local PlayerGroup = PlayerUnit:GetGroup()
      local PlayerName = PlayerUnit:GetPlayerName() or "None"
      --local PlayerNames = PlayerGroup:GetPlayerNames()

      local PlayerMenu = MENU_GROUP:New( PlayerGroup, 'Settings "' .. PlayerName .. '"' )

      self.PlayerMenu = PlayerMenu

      self:T( string.format( "Setting menu for player %s", tostring( PlayerName ) ) )

      local submenu = MENU_GROUP:New( PlayerGroup, "LL Accuracy", PlayerMenu )
      MENU_GROUP_COMMAND:New( PlayerGroup, "LL 0 Decimals", submenu, self.MenuGroupLL_DDM_AccuracySystem, self, PlayerUnit, PlayerGroup, PlayerName, 0 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "LL 1 Decimal", submenu, self.MenuGroupLL_DDM_AccuracySystem, self, PlayerUnit, PlayerGroup, PlayerName, 1 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "LL 2 Decimals", submenu, self.MenuGroupLL_DDM_AccuracySystem, self, PlayerUnit, PlayerGroup, PlayerName, 2 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "LL 3 Decimals", submenu, self.MenuGroupLL_DDM_AccuracySystem, self, PlayerUnit, PlayerGroup, PlayerName, 3 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "LL 4 Decimals", submenu, self.MenuGroupLL_DDM_AccuracySystem, self, PlayerUnit, PlayerGroup, PlayerName, 4 )

      local submenu = MENU_GROUP:New( PlayerGroup, "MGRS Accuracy", PlayerMenu )
      MENU_GROUP_COMMAND:New( PlayerGroup, "MGRS Accuracy 0", submenu, self.MenuGroupMGRS_AccuracySystem, self, PlayerUnit, PlayerGroup, PlayerName, 0 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "MGRS Accuracy 1", submenu, self.MenuGroupMGRS_AccuracySystem, self, PlayerUnit, PlayerGroup, PlayerName, 1 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "MGRS Accuracy 2", submenu, self.MenuGroupMGRS_AccuracySystem, self, PlayerUnit, PlayerGroup, PlayerName, 2 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "MGRS Accuracy 3", submenu, self.MenuGroupMGRS_AccuracySystem, self, PlayerUnit, PlayerGroup, PlayerName, 3 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "MGRS Accuracy 4", submenu, self.MenuGroupMGRS_AccuracySystem, self, PlayerUnit, PlayerGroup, PlayerName, 4 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "MGRS Accuracy 5", submenu, self.MenuGroupMGRS_AccuracySystem, self, PlayerUnit, PlayerGroup, PlayerName, 5 )

      ------
      -- A2G Coordinate System
      ------

      local text = "A2G Coordinate System"
      if _SETTINGS.MenuShort then
        text = "A2G Coordinates"
      end
      local A2GCoordinateMenu = MENU_GROUP:New( PlayerGroup, text, PlayerMenu )

      if not self:IsA2G_LL_DMS() or _SETTINGS.MenuStatic then
        local text = "Lat/Lon Degree Min Sec (LL DMS)"
        if _SETTINGS.MenuShort then
          text = "A2G LL DMS"
        end
        MENU_GROUP_COMMAND:New( PlayerGroup, text, A2GCoordinateMenu, self.MenuGroupA2GSystem, self, PlayerUnit, PlayerGroup, PlayerName, "LL DMS" )
      end

      if not self:IsA2G_LL_DDM() or _SETTINGS.MenuStatic then
        local text = "Lat/Lon Degree Dec Min (LL DDM)"
        if _SETTINGS.MenuShort then
          text = "A2G LL DDM"
        end
        MENU_GROUP_COMMAND:New( PlayerGroup, text, A2GCoordinateMenu, self.MenuGroupA2GSystem, self, PlayerUnit, PlayerGroup, PlayerName, "LL DDM" )
      end

      if not self:IsA2G_BR() or _SETTINGS.MenuStatic then
        local text = "Bearing, Range (BR)"
        if _SETTINGS.MenuShort then
          text = "A2G BR"
        end
        MENU_GROUP_COMMAND:New( PlayerGroup, text, A2GCoordinateMenu, self.MenuGroupA2GSystem, self, PlayerUnit, PlayerGroup, PlayerName, "BR" )
      end

      if not self:IsA2G_MGRS() or _SETTINGS.MenuStatic then
        local text = "Military Grid (MGRS)"
        if _SETTINGS.MenuShort then
          text = "A2G MGRS"
        end
        MENU_GROUP_COMMAND:New( PlayerGroup, text, A2GCoordinateMenu, self.MenuGroupA2GSystem, self, PlayerUnit, PlayerGroup, PlayerName, "MGRS" )
      end

      ------
      -- A2A Coordinates Menu
      ------

      local text = "A2A Coordinate System"
      if _SETTINGS.MenuShort then
        text = "A2A Coordinates"
      end
      local A2ACoordinateMenu = MENU_GROUP:New( PlayerGroup, text, PlayerMenu )

      if not self:IsA2A_LL_DMS() or _SETTINGS.MenuStatic then
        local text = "Lat/Lon Degree Min Sec (LL DMS)"
        if _SETTINGS.MenuShort then
          text = "A2A LL DMS"
        end
        MENU_GROUP_COMMAND:New( PlayerGroup, text, A2ACoordinateMenu, self.MenuGroupA2ASystem, self, PlayerUnit, PlayerGroup, PlayerName, "LL DMS" )
      end

      if not self:IsA2A_LL_DDM() or _SETTINGS.MenuStatic then
        local text = "Lat/Lon Degree Dec Min (LL DDM)"
        if _SETTINGS.MenuShort then
          text = "A2A LL DDM"
        end
        MENU_GROUP_COMMAND:New( PlayerGroup, text, A2ACoordinateMenu, self.MenuGroupA2ASystem, self, PlayerUnit, PlayerGroup, PlayerName, "LL DDM" )
      end

      if not self:IsA2A_BULLS() or _SETTINGS.MenuStatic then
        local text = "Bullseye (BULLS)"
        if _SETTINGS.MenuShort then
          text = "A2A BULLS"
        end
        MENU_GROUP_COMMAND:New( PlayerGroup, text, A2ACoordinateMenu, self.MenuGroupA2ASystem, self, PlayerUnit, PlayerGroup, PlayerName, "BULLS" )
      end

      if not self:IsA2A_BRAA() or _SETTINGS.MenuStatic then
        local text = "Bearing Range Altitude Aspect (BRAA)"
        if _SETTINGS.MenuShort then
          text = "A2A BRAA"
        end
        MENU_GROUP_COMMAND:New( PlayerGroup, text, A2ACoordinateMenu, self.MenuGroupA2ASystem, self, PlayerUnit, PlayerGroup, PlayerName, "BRAA" )
      end

      if not self:IsA2A_MGRS() or _SETTINGS.MenuStatic then
        local text = "Military Grid (MGRS)"
        if _SETTINGS.MenuShort then
          text = "A2A MGRS"
        end
        MENU_GROUP_COMMAND:New( PlayerGroup, text, A2ACoordinateMenu, self.MenuGroupA2ASystem, self, PlayerUnit, PlayerGroup, PlayerName, "MGRS" )
      end

      ---
      -- Unit system
      ---

      local text = "Measures and Weights System"
      if _SETTINGS.MenuShort then
        text = "Unit System"
      end
      local MetricsMenu = MENU_GROUP:New( PlayerGroup, text, PlayerMenu )

      if self:IsMetric() or _SETTINGS.MenuStatic then
        local text = "Imperial (Miles,Feet)"
        if _SETTINGS.MenuShort then
          text = "Imperial"
        end
        MENU_GROUP_COMMAND:New( PlayerGroup, text, MetricsMenu, self.MenuGroupMWSystem, self, PlayerUnit, PlayerGroup, PlayerName, false )
      end

      if self:IsImperial() or _SETTINGS.MenuStatic then
        local text = "Metric (Kilometers,Meters)"
        if _SETTINGS.MenuShort then
          text = "Metric"
        end
        MENU_GROUP_COMMAND:New( PlayerGroup, text, MetricsMenu, self.MenuGroupMWSystem, self, PlayerUnit, PlayerGroup, PlayerName, true )
      end

      ---
      -- Messages and Reports
      ---

      local text = "Messages and Reports"
      if _SETTINGS.MenuShort then
        text = "Messages & Reports"
      end
      local MessagesMenu = MENU_GROUP:New( PlayerGroup, text, PlayerMenu )

      local UpdateMessagesMenu = MENU_GROUP:New( PlayerGroup, "Update Messages", MessagesMenu )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Updates Off", UpdateMessagesMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Update, 0 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Updates 5 sec", UpdateMessagesMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Update, 5 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Updates 10 sec", UpdateMessagesMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Update, 10 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Updates 15 sec", UpdateMessagesMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Update, 15 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Updates 30 sec", UpdateMessagesMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Update, 30 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Updates 1 min", UpdateMessagesMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Update, 60 )

      local InformationMessagesMenu = MENU_GROUP:New( PlayerGroup, "Info Messages", MessagesMenu )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Info 5 sec", InformationMessagesMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Information, 5 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Info 10 sec", InformationMessagesMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Information, 10 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Info 15 sec", InformationMessagesMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Information, 15 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Info 30 sec", InformationMessagesMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Information, 30 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Info 1 min", InformationMessagesMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Information, 60 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Info 2 min", InformationMessagesMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Information, 120 )

      local BriefingReportsMenu = MENU_GROUP:New( PlayerGroup, "Briefing Reports", MessagesMenu )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Brief 15 sec", BriefingReportsMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Briefing, 15 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Brief 30 sec", BriefingReportsMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Briefing, 30 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Brief 1 min", BriefingReportsMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Briefing, 60 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Brief 2 min", BriefingReportsMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Briefing, 120 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Brief 3 min", BriefingReportsMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Briefing, 180 )

      local OverviewReportsMenu = MENU_GROUP:New( PlayerGroup, "Overview Reports", MessagesMenu )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Overview 15 sec", OverviewReportsMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Overview, 15 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Overview 30 sec", OverviewReportsMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Overview, 30 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Overview 1 min", OverviewReportsMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Overview, 60 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Overview 2 min", OverviewReportsMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Overview, 120 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Overview 3 min", OverviewReportsMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Overview, 180 )

      local DetailedReportsMenu = MENU_GROUP:New( PlayerGroup, "Detailed Reports", MessagesMenu )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Detailed 15 sec", DetailedReportsMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Detailed, 15 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Detailed 30 sec", DetailedReportsMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Detailed, 30 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Detailed 1 min", DetailedReportsMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Detailed, 60 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Detailed 2 min", DetailedReportsMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Detailed, 120 )
      MENU_GROUP_COMMAND:New( PlayerGroup, "Detailed 3 min", DetailedReportsMenu, self.MenuGroupMessageTimingsSystem, self, PlayerUnit, PlayerGroup, PlayerName, MESSAGE.Type.Detailed, 180 )

    end

    return self
  end

  --- Removes the player menu from the PlayerUnit.
  -- @param #SETTINGS self
  -- @param Wrapper.Client#CLIENT PlayerUnit
  -- @return #SETTINGS self
  function SETTINGS:RemovePlayerMenu( PlayerUnit )

    if self.PlayerMenu then
      self.PlayerMenu:Remove()
      self.PlayerMenu = nil
    end

    return self
  end

  do
    --- Menu callback: sets the A2G coordinate system of the player.
    -- @param #SETTINGS self
    -- @param Wrapper.Client#CLIENT PlayerUnit Unit of the player.
    -- @param Wrapper.Group#GROUP PlayerGroup Group of the player.
    -- @param #string PlayerName Name of the player.
    -- @param #string A2GSystem Coordinate system: "LL DMS", "LL DDM", "BR" or "MGRS".
    function SETTINGS:MenuGroupA2GSystem( PlayerUnit, PlayerGroup, PlayerName, A2GSystem )
      self.A2GSystem = A2GSystem
      MESSAGE:New( string.format( "Settings: A2G format set to %s for player %s.", A2GSystem, PlayerName ), 5 ):ToGroup( PlayerGroup )
      if _SETTINGS.MenuStatic == false then
        self:RemovePlayerMenu( PlayerUnit )
        self:SetPlayerMenu( PlayerUnit )
      end
    end

    --- Menu callback: sets the A2A coordinate system of the player.
    -- @param #SETTINGS self
    -- @param Wrapper.Client#CLIENT PlayerUnit Unit of the player.
    -- @param Wrapper.Group#GROUP PlayerGroup Group of the player.
    -- @param #string PlayerName Name of the player.
    -- @param #string A2ASystem Coordinate system: "LL DMS", "LL DDM", "BULLS", "BRAA" or "MGRS".
    function SETTINGS:MenuGroupA2ASystem( PlayerUnit, PlayerGroup, PlayerName, A2ASystem )
      self.A2ASystem = A2ASystem
      MESSAGE:New( string.format( "Settings: A2A format set to %s for player %s.", A2ASystem, PlayerName ), 5 ):ToGroup( PlayerGroup )
      if _SETTINGS.MenuStatic == false then
        self:RemovePlayerMenu( PlayerUnit )
        self:SetPlayerMenu( PlayerUnit )
      end
    end

    --- Menu callback: sets the LL accuracy of the player.
    -- @param #SETTINGS self
    -- @param Wrapper.Client#CLIENT PlayerUnit Unit of the player.
    -- @param Wrapper.Group#GROUP PlayerGroup Group of the player.
    -- @param #string PlayerName Name of the player.
    -- @param #number LL_Accuracy Number of decimal places.
    function SETTINGS:MenuGroupLL_DDM_AccuracySystem( PlayerUnit, PlayerGroup, PlayerName, LL_Accuracy )
      self.LL_Accuracy = LL_Accuracy
      MESSAGE:New( string.format( "Settings: LL format accuracy set to %d decimal places for player %s.", LL_Accuracy, PlayerName ), 5 ):ToGroup( PlayerGroup )
      if _SETTINGS.MenuStatic == false then
        self:RemovePlayerMenu( PlayerUnit )
        self:SetPlayerMenu( PlayerUnit )
      end
    end

    --- Menu callback: sets the MGRS accuracy of the player.
    -- @param #SETTINGS self
    -- @param Wrapper.Client#CLIENT PlayerUnit Unit of the player.
    -- @param Wrapper.Group#GROUP PlayerGroup Group of the player.
    -- @param #string PlayerName Name of the player.
    -- @param #number MGRS_Accuracy MGRS accuracy, 0 to 5.
    function SETTINGS:MenuGroupMGRS_AccuracySystem( PlayerUnit, PlayerGroup, PlayerName, MGRS_Accuracy )
      self.MGRS_Accuracy = MGRS_Accuracy
      MESSAGE:New( string.format( "Settings: MGRS format accuracy set to %d for player %s.", MGRS_Accuracy, PlayerName ), 5 ):ToGroup( PlayerGroup )
      if _SETTINGS.MenuStatic == false then
        self:RemovePlayerMenu( PlayerUnit )
        self:SetPlayerMenu( PlayerUnit )
      end
    end

    --- Menu callback: sets the measurement system of the player.
    -- @param #SETTINGS self
    -- @param Wrapper.Client#CLIENT PlayerUnit Unit of the player.
    -- @param Wrapper.Group#GROUP PlayerGroup Group of the player.
    -- @param #string PlayerName Name of the player.
    -- @param #boolean MW If *true*, metric, otherwise imperial.
    function SETTINGS:MenuGroupMWSystem( PlayerUnit, PlayerGroup, PlayerName, MW )
      self.Metric = MW
      MESSAGE:New( string.format( "Settings: Measurement format set to %s for player %s.", MW and "Metric" or "Imperial", PlayerName ), 5 ):ToGroup( PlayerGroup )
      if _SETTINGS.MenuStatic == false then
        self:RemovePlayerMenu( PlayerUnit )
        self:SetPlayerMenu( PlayerUnit )
      end
    end

    --- Menu callback: sets the display time of a message type for the player.
    -- @param #SETTINGS self
    -- @param Wrapper.Client#CLIENT PlayerUnit Unit of the player.
    -- @param Wrapper.Group#GROUP PlayerGroup Group of the player.
    -- @param #string PlayerName Name of the player.
    -- @param Core.Message#MESSAGE.Type MessageType The type of the message.
    -- @param #number MessageTime Display time in seconds. 0 suppresses messages of this type.
    function SETTINGS:MenuGroupMessageTimingsSystem( PlayerUnit, PlayerGroup, PlayerName, MessageType, MessageTime )
      self:SetMessageTime( MessageType, MessageTime )
      MESSAGE:New( string.format( "Settings: Message time for %s set to %d seconds for player %s.", MessageType, MessageTime, PlayerName ), 5 ):ToGroup( PlayerGroup )
    end

  end

  --- Configures the era of the mission to be WWII.
  -- @param #SETTINGS self
  -- @return #SETTINGS self
  function SETTINGS:SetEraWWII()

    self.Era = SETTINGS.__Enum.Era.WWII

    return self
  end

  --- Configures the era of the mission to be Korea.
  -- @param #SETTINGS self
  -- @return #SETTINGS self
  function SETTINGS:SetEraKorea()

    self.Era = SETTINGS.__Enum.Era.Korea

    return self
  end

  --- Configures the era of the mission to be Cold war.
  -- @param #SETTINGS self
  -- @return #SETTINGS self
  function SETTINGS:SetEraCold()

    self.Era = SETTINGS.__Enum.Era.Cold

    return self
  end

  --- Configures the era of the mission to be Modern war.
  -- @param #SETTINGS self
  -- @return #SETTINGS self
  function SETTINGS:SetEraModern()

    self.Era = SETTINGS.__Enum.Era.Modern

    return self
  end

end
