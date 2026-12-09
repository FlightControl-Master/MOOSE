--- **DCS API** Prototypes.
-- 
-- ===
-- 
-- See the [Simulator Scripting Engine Documentation](https://wiki.hoggitworld.com/view/Simulator_Scripting_Engine_Documentation) on Hoggit for further explanation and examples.
-- 
-- This file is documentation only. It is not loaded by MOOSE and must not be loaded in DCS, because it would overwrite the DCS singletons.
-- Enumerator values and the lists of functions were checked against the scripting environment of DCS 2.9.33.
-- 
-- @module DCS
-- @image MOOSE.JPG

do -- world

  --- [DCS Enum world](https://wiki.hoggitworld.com/view/DCS_enum_world)
  -- @type world
  -- @field #world.event event [https://wiki.hoggitworld.com/view/DCS_enum_world](https://wiki.hoggitworld.com/view/DCS_enum_world)
  -- @field #world.BirthPlace BirthPlace The birthplace enumerator is used to define where an aircraft or helicopter has spawned in association with birth events.
  -- @field #world.VolumeType VolumeType The volumeType enumerator defines the types of 3d geometery used within the [world.searchObjects](https://wiki.hoggitworld.com/view/DCS_func_searchObjects) function.
  -- @field #world.weather weather Weather functions for fog etc.

  --- The world singleton contains functions centered around two different but extremely useful functions.
  -- * Events and event handlers are all governed within world.
  -- * A number of functions to get information about the game world.
  -- 
  -- See [https://wiki.hoggitworld.com/view/DCS_singleton_world](https://wiki.hoggitworld.com/view/DCS_singleton_world)
  -- @field #world world
  world = {}
  
  --- [DCS Enum world.event](https://wiki.hoggitworld.com/view/DCS_enum_world). Values as of DCS 2.9.33.
  -- @type world.event
  -- @field S_EVENT_INVALID = 0
  -- @field S_EVENT_SHOT = 1
  -- @field S_EVENT_HIT = 2
  -- @field S_EVENT_TAKEOFF = 3
  -- @field S_EVENT_LAND = 4
  -- @field S_EVENT_CRASH = 5
  -- @field S_EVENT_EJECTION = 6
  -- @field S_EVENT_REFUELING = 7
  -- @field S_EVENT_DEAD = 8
  -- @field S_EVENT_PILOT_DEAD = 9
  -- @field S_EVENT_BASE_CAPTURED = 10
  -- @field S_EVENT_MISSION_START = 11
  -- @field S_EVENT_MISSION_END = 12
  -- @field S_EVENT_TOOK_CONTROL = 13
  -- @field S_EVENT_REFUELING_STOP = 14
  -- @field S_EVENT_BIRTH = 15
  -- @field S_EVENT_HUMAN_FAILURE = 16
  -- @field S_EVENT_DETAILED_FAILURE = 17
  -- @field S_EVENT_ENGINE_STARTUP = 18
  -- @field S_EVENT_ENGINE_SHUTDOWN = 19
  -- @field S_EVENT_PLAYER_ENTER_UNIT = 20
  -- @field S_EVENT_PLAYER_LEAVE_UNIT = 21
  -- @field S_EVENT_PLAYER_COMMENT = 22
  -- @field S_EVENT_SHOOTING_START = 23
  -- @field S_EVENT_SHOOTING_END = 24
  -- @field S_EVENT_MARK_ADDED = 25
  -- @field S_EVENT_MARK_CHANGE = 26
  -- @field S_EVENT_MARK_REMOVED = 27
  -- @field S_EVENT_KILL = 28
  -- @field S_EVENT_SCORE = 29
  -- @field S_EVENT_UNIT_LOST = 30
  -- @field S_EVENT_LANDING_AFTER_EJECTION = 31
  -- @field S_EVENT_PARATROOPER_LENDING = 32 Paratrooper landing (the name is misspelled in DCS).
  -- @field S_EVENT_DISCARD_CHAIR_AFTER_EJECTION = 33
  -- @field S_EVENT_WEAPON_ADD = 34
  -- @field S_EVENT_TRIGGER_ZONE = 35
  -- @field S_EVENT_LANDING_QUALITY_MARK = 36
  -- @field S_EVENT_BDA = 37 Battle damage assessment.
  -- @field S_EVENT_AI_ABORT_MISSION = 38
  -- @field S_EVENT_DAYNIGHT = 39
  -- @field S_EVENT_FLIGHT_TIME = 40
  -- @field S_EVENT_PLAYER_SELF_KILL_PILOT = 41
  -- @field S_EVENT_PLAYER_CAPTURE_AIRFIELD = 42
  -- @field S_EVENT_EMERGENCY_LANDING = 43
  -- @field S_EVENT_UNIT_CREATE_TASK = 44
  -- @field S_EVENT_UNIT_DELETE_TASK = 45
  -- @field S_EVENT_SIMULATION_START = 46
  -- @field S_EVENT_WEAPON_REARM = 47
  -- @field S_EVENT_WEAPON_DROP = 48
  -- @field S_EVENT_UNIT_TASK_COMPLETE = 49
  -- @field S_EVENT_UNIT_TASK_STAGE = 50
  -- @field S_EVENT_MAC_EXTRA_SCORE = 51 Used by Combined Arms game modes.
  -- @field S_EVENT_MISSION_RESTART = 52
  -- @field S_EVENT_MISSION_WINNER = 53
  -- @field S_EVENT_RUNWAY_TAKEOFF = 54
  -- @field S_EVENT_RUNWAY_TOUCH = 55
  -- @field S_EVENT_MAC_LMS_RESTART = 56 Used by Combined Arms game modes.
  -- @field S_EVENT_SIMULATION_FREEZE = 57
  -- @field S_EVENT_SIMULATION_UNFREEZE = 58
  -- @field S_EVENT_HUMAN_AIRCRAFT_REPAIR_START = 59
  -- @field S_EVENT_HUMAN_AIRCRAFT_REPAIR_FINISH = 60
  -- @field S_EVENT_GROUP_CHANGE_OPTION = 61
  -- @field S_EVENT_MAX = 62
  
  --- The birthplace enumerator is used to define where an aircraft or helicopter has spawned in association with birth events.
  -- @type world.BirthPlace
  -- @field wsBirthPlace_Air = 1
  -- @field wsBirthPlace_Ship = 3
  -- @field wsBirthPlace_RunWay = 4
  -- @field wsBirthPlace_Park = 5
  -- @field wsBirthPlace_Heliport_Hot = 10
  -- @field wsBirthPlace_Heliport_Cold = 11
  -- @field wsBirthPlace_Ship_Cold = 12
  -- @field wsBirthPlace_Ship_Hot = 13

  --- The volumeType enumerator defines the types of 3d geometery used within the #world.searchObjects function.
  -- @type world.VolumeType
  -- @field SEGMENT = 0
  -- @field BOX = 1
  -- @field SPHERE = 2
  -- @field PYRAMID = 3

  --- Search volume for @{#world.searchObjects} and @{#world.removeJunk}.
  -- The content of `params` depends on `id`:
  -- 
  -- * SEGMENT: `{from = #Vec3, to = #Vec3}`
  -- * BOX: `{min = #Vec3, max = #Vec3}`
  -- * SPHERE: `{point = #Vec3, radius = #number}`
  -- * PYRAMID: `{pos = #Position3, length = #number, halfAngleHor = #number, halfAngleVer = #number}`, angles in radians.
  -- 
  -- See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_searchObjects).
  -- @type world.Volume
  -- @field #world.VolumeType id Type of the volume.
  -- @field #table params Parameters of the volume.

  --- Adds a function as an event handler that executes whenever a simulator event occurs. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_addEventHandler).
  -- @function [parent=#world] addEventHandler
  -- @param #table handler Event handler table.
  
  --- Creates an event and passes it to all event handlers. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_onEvent).
  -- @function [parent=#world] onEvent
  -- @param #Event event Event table. The field `id` must be set.

  --- Removes the specified event handler from handling events.
  -- @function [parent=#world] removeEventHandler
  -- @param #table handler Event handler table.
  
  --- Returns a table of the single unit object in the game who's skill level is set as "Player". See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getPlayer).
  -- There is only a single player unit in a mission and in single player the user will always spawn into this unit automatically unless other client or Combined Arms slots are available.
  -- @function [parent=#world] getPlayer
  -- @return DCS#Unit  
  
  --- Searches a defined volume of 3d space for the specified objects within it and then can run function on each returned object. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_searchObjects).
  -- @function [parent=#world] searchObjects
  -- @param #Object.Category objectcategory Category (can be a table) of objects to search.
  -- @param #world.Volume volume Search volume.
  -- @param #function handler A function that handles each found object. It is called as `handler(foundObject, data)` and must return true to continue the search.
  -- @param data Additional data passed to the handler.
  -- @return The return value is not confirmed. Hoggit names a table of objects. Use the handler to collect the found objects.
  
  --- Returns a table of mark panels indexed numerically that are present within the mission. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getMarkPanels)
  -- @function [parent=#world] getMarkPanels
  -- @return #table Table of marks.

  --- Removes craters, wreckage and other debris inside the given volume. Wreckage of scenery objects is not removed. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_removeJunk).
  -- @function [parent=#world] removeJunk
  -- @param #world.Volume searchVolume Search volume.
  -- @return #number Number of removed objects.

  --- Returns all airbases of the mission: airdromes, helipads, FARPs and ships with a flight deck. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getAirbases).
  -- To get the airbases of one coalition, use @{#coalition.getAirbases}.
  -- @function [parent=#world] getAirbases
  -- @return #list<#Airbase> Airbases.


  --- Reads persistence data that is stored in the mission (.miz) or saved state (.sav) under the given name.
  -- Inside the .miz/.sav the data is stored as `persistence/<name>.json`. Use this in the initialization part of a script.
  -- During the mission it always returns the data stored in the original .miz/.sav. The data is only updated after the simulation finishes.
  -- See [Eagle Dynamics](https://www.digitalcombatsimulator.com/en/support/faq/1257/).
  -- @function [parent=#world] getPersistenceData
  -- @param #string name Name of the data. Allowed characters: a-z, A-Z, 0-9, underscore, space and hyphen.
  -- @return Lua value stored under the name, or nil if no value was found.

  --- Registers a handler that creates persistent data when the simulation state is saved.
  -- The handler is called every time the simulation state is saved. Saving during the mission does not change the values returned by @{#world.getPersistenceData}.
  -- See [Eagle Dynamics](https://www.digitalcombatsimulator.com/en/support/faq/1257/).
  -- @function [parent=#world] setPersistenceHandler
  -- @param #string name Name of the data. Allowed characters: a-z, A-Z, 0-9, underscore, space and hyphen.
  -- @param #function handler Function without arguments that returns the data. The returned value must be JSON-serializable.

  --- Sets the names of the persistence data that pass through to the next mission. All other ways to load a mission clear this list.
  -- See [Eagle Dynamics](https://www.digitalcombatsimulator.com/en/support/faq/1257/).
  -- @function [parent=#world] setPersistencePassthrough
  -- @param #list<#string> names Names of the persistence data, e.g. `{'data1', 'data2'}`.

  -- Undocumented functions. They exist in DCS 2.9.33, but Eagle Dynamics has not documented them. Parameters and return values are unknown.

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#world] runPersistenceHandlers

  --- Weather functions.
  -- @type world.weather

  --- Fog animation data structure.
  -- @type world.FogAnimation
  -- @field #number time
  -- @field #number visibility
  -- @field #number thickness

  --- Returns the current fog thickness.
  -- @function [parent=#world.weather] getFogThickness
  -- @return #number Fog thickness in meters. If there is no fog, zero is returned.

  --- Sets the fog thickness instantly. Any current fog animation is discarded.
  -- @function [parent=#world.weather] setFogThickness
  -- @param #number thickness Fog thickness in meters. Set to zero to disable fog.

  --- Returns the current maximum fog visibility distance in meters. Returns zero if fog is not present.
  -- @function [parent=#world.weather] getFogVisibilityDistance
  -- @return #number Fog visibility distance in meters.

  --- Instantly sets the maximum visibility distance of fog at sea level when looking at the horizon. Any current fog animation is discarded. Set zero to disable the fog.
  -- @function [parent=#world.weather] setFogVisibilityDistance
  -- @param #number visibility Max fog visibility in meters. Set to zero to disable fog.

  --- Sets fog animation keys. Time is set in seconds and relative to the current simulation time, where time=0 is the current moment. 
  -- Time must be increasing. Previous animation is always discarded despite the data being correct.
  -- @function [parent=#world.weather] setFogAnimation
  -- @param #list<#world.FogAnimation> animation List of fog animation keys.
 
end -- world


do -- env

  --- [DCS Singleton env](https://wiki.hoggitworld.com/view/DCS_singleton_env)
  -- @type env
  -- @field #table mission The mission table of the running mission.
  -- @field #table warehouses The warehouse table of the running mission.

  --- Add message to simulator log with caption "INFO". Message box is optional.
  -- @function [parent=#env] info
  -- @param #string message message string to add to log.
  -- @param #boolean showMessageBox If the parameter is true Message Box will appear. Optional.
  
  --- Add message to simulator log with caption "WARNING". Message box is optional. 
  -- @function [parent=#env] warning
  -- @param #string message message string to add to log.
  -- @param #boolean showMessageBox If the parameter is true Message Box will appear. Optional.
  
  --- Add message to simulator log with caption "ERROR". Message box is optional.
  -- @function [parent=#env] error
  -- @param #string message message string to add to log.
  -- @param #boolean showMessageBox If the parameter is true Message Box will appear. Optional.
  
  --- Enables/disables appearance of message box each time lua error occurs.
  -- @function [parent=#env] setErrorMessageBoxEnabled
  -- @param #boolean on if true message box appearance is enabled.

  --- Returns the string stored in the mission's dictionary for the given key, e.g. the text of a "DictKey_..." entry.
  -- @function [parent=#env] getValueDictByKey
  -- @param #string key Dictionary key.
  -- @return #string Value of the key.

  -- Undocumented functions. They exist in DCS 2.9.33, but Eagle Dynamics has not documented them. Parameters and return values are unknown.

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#env] crash

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#env] exit

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#env] getMissionName

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#env] getMode

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#env] load

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#env] reloadDatabase

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#env] restart

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#env] setModeMP

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#env] showTraining

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#env] start

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#env] startClient

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#env] startServer

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#env] stop

  --- [DCS Singleton env](https://wiki.hoggitworld.com/view/DCS_singleton_env)
  env = {} --#env 
  
end -- env

do -- radio

  --- [DCS Enum radio](https://wiki.hoggitworld.com/view/DCS_enum_radio)
  -- @type radio
  -- @field #radio.modulation modulation
  
  --- Radio modulation.
  -- @type radio.modulation
  -- @field AM Amplitude modulation = 0
  -- @field FM Frequency modulation = 1
  
  radio = {}
  radio.modulation = {}
  radio.modulation.AM = 0  
  radio.modulation.FM = 1
  
end

do -- timer

  --- [DCS Singleton timer](https://wiki.hoggitworld.com/view/DCS_singleton_timer)
  -- @type timer
  
  --- Returns model time in seconds.
  -- @function [parent=#timer] getTime
  -- @return #Time   
  
  --- Returns mission time in seconds.
  -- @function [parent=#timer] getAbsTime
  -- @return #Time
  
  --- Returns mission start time in seconds.
  -- @function [parent=#timer] getTime0
  -- @return #Time

  --- Returns true if the simulation is paused.
  -- @function [parent=#timer] getPause
  -- @return #boolean
  
  --- Schedules function to call at desired model time.
  --  Time function FunctionToCall(any argument, Time time)
  --  
  --  ...
  --  
  --  return ...
  --  
  --  end
  --  
  --  Must return model time of next call or nil. Note that the DCS scheduler calls the function in protected mode and any Lua errors in the called function will be trapped and not reported. If the function triggers a Lua error then it will be terminated and not scheduled to run again. 
  -- @function [parent=#timer] scheduleFunction
  -- @param #function functionToCall Lua-function to call. Must have prototype of FunctionToCall. 
  -- @param functionArgument Function argument of any type to pass to functionToCall.
  -- @param #Time time Model time of the function call.
  -- @return #number functionId Function identifier.
  
  --- Re-schedules function to call at another model time.
  -- @function [parent=#timer] setFunctionTime 
  -- @param #number functionId Function identifier returned by @{#timer.scheduleFunction}.
  -- @param #Time time Model time of the function call. 
  
  
  --- Removes the function from schedule.
  -- @function [parent=#timer] removeFunction
  -- @param #number functionId Function identifier to remove from schedule. 
  
  --- [DCS Singleton timer](https://wiki.hoggitworld.com/view/DCS_singleton_timer)
  timer = {} --#timer

end 


do -- land

  --- [DCS Singleton land](https://wiki.hoggitworld.com/view/DCS_singleton_land)
  -- @type land
  -- @field #land.SurfaceType SurfaceType
  
  --- [Type of surface enumerator](https://wiki.hoggitworld.com/view/DCS_singleton_land)
  -- @type land.SurfaceType
  -- @field LAND Land=1
  -- @field SHALLOW_WATER Shallow water=2
  -- @field WATER Water=3
  -- @field ROAD Road=4
  -- @field RUNWAY Runway=5
  
  --- Returns the distance from sea level (y-axis) of a given vec2 point.
  -- @function [parent=#land] getHeight
  -- @param #Vec2 point Point on the ground. 
  -- @return #number Height in meters.

  --- Returns the surface height and depth of a point. Useful for checking if the path is deep enough to support a given ship. 
  -- Both values are positive. When checked over water at sea level the first value is always zero. 
  -- When checked over water at altitude, for example the reservoir of the Inguri Dam, the first value is the corresponding altitude the water level is at.
  -- @function [parent=#land] getSurfaceHeightWithSeabed
  -- @param #Vec2 point Position where to check.
  -- @return #number Height in meters.
  -- @return #number Depth in meters.
  
  --- Returns surface type at the given point.
  -- @function [parent=#land] getSurfaceType
  -- @param #Vec2 point Point on the land. 
  -- @return #number Enumerator value from `land.SurfaceType` (LAND=1, SHALLOW_WATER=2, WATER=3, ROAD=4, RUNWAY=5)

  --- Returns true if there is a line of sight between two points. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_isVisible).
  -- Only the terrain is checked. Objects and trees do not block the line of sight.
  -- @function [parent=#land] isVisible
  -- @param #Vec3 origin Start point.
  -- @param #Vec3 destination End point.
  -- @return #boolean True if the terrain does not block the line of sight.

  --- Returns the intersection point of a ray with the terrain. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getIP).
  -- @function [parent=#land] getIP
  -- @param #Vec3 origin Start point of the ray.
  -- @param #Vec3 direction Direction of the ray. Must be a unit vector. DCS does not normalize it, the ray length is the length of the direction vector times the distance.
  -- @param #number distance Maximum length of the ray in meters.
  -- @return #Vec3 Intersection point, or nil if the ray does not hit the terrain within the distance.

  --- Returns the terrain profile between two points. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_profile).
  -- @function [parent=#land] profile
  -- @param #Vec3 start Start point.
  -- @param #Vec3 finish End point.
  -- @return #list<#Vec3> Points of the terrain profile.

  --- Returns the closest point on a road or railroad. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getClosestPointOnRoads).
  -- @function [parent=#land] getClosestPointOnRoads
  -- @param #string roadType Type of road: "roads" or "railroads".
  -- @param #number xCoord x coordinate.
  -- @param #number yCoord y coordinate (z axis of the Vec3).
  -- @return #number x coordinate of the closest point.
  -- @return #number y coordinate of the closest point.

  --- Returns a path along roads or railroads between two points. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_findPathOnRoads).
  -- @function [parent=#land] findPathOnRoads
  -- @param #string roadType Type of road: "roads" or "rails".
  -- @param #number xCoord x coordinate of the start point.
  -- @param #number yCoord y coordinate of the start point.
  -- @param #number destX x coordinate of the end point.
  -- @param #number destY y coordinate of the end point.
  -- @return #list<#Vec2> Points of the path.
  
  --- [DCS Singleton land](https://wiki.hoggitworld.com/view/DCS_singleton_land)
  land = {} --#land

end -- land

do -- country

  --- [DCS Enum country](https://wiki.hoggitworld.com/view/DCS_enum_country)
  -- @type country
  -- @field #country.id id 
  
  
  --- [DCS enumerator country](https://wiki.hoggitworld.com/view/DCS_enum_country). Values as of DCS 2.9.33.
  -- New Zealand (92) is stored in DCS with a space in its key, use `country.id["NEW ZEALAND"]`.
  -- @type country.id
  -- @field RUSSIA = 0
  -- @field UKRAINE = 1
  -- @field USA = 2
  -- @field TURKEY = 3
  -- @field UK = 4
  -- @field FRANCE = 5
  -- @field GERMANY = 6
  -- @field AGGRESSORS = 7
  -- @field CANADA = 8
  -- @field SPAIN = 9
  -- @field THE_NETHERLANDS = 10
  -- @field BELGIUM = 11
  -- @field NORWAY = 12
  -- @field DENMARK = 13
  -- @field ISRAEL = 15
  -- @field GEORGIA = 16
  -- @field INSURGENTS = 17
  -- @field ABKHAZIA = 18
  -- @field SOUTH_OSETIA = 19
  -- @field ITALY = 20
  -- @field AUSTRALIA = 21
  -- @field SWITZERLAND = 22
  -- @field AUSTRIA = 23
  -- @field BELARUS = 24
  -- @field BULGARIA = 25
  -- @field CHEZH_REPUBLIC = 26
  -- @field CHINA = 27
  -- @field CROATIA = 28
  -- @field EGYPT = 29
  -- @field FINLAND = 30
  -- @field GREECE = 31
  -- @field HUNGARY = 32
  -- @field INDIA = 33
  -- @field IRAN = 34
  -- @field IRAQ = 35
  -- @field JAPAN = 36
  -- @field KAZAKHSTAN = 37
  -- @field NORTH_KOREA = 38
  -- @field PAKISTAN = 39
  -- @field POLAND = 40
  -- @field ROMANIA = 41
  -- @field SAUDI_ARABIA = 42
  -- @field SERBIA = 43
  -- @field SLOVAKIA = 44
  -- @field SOUTH_KOREA = 45
  -- @field SWEDEN = 46
  -- @field SYRIA = 47
  -- @field YEMEN = 48
  -- @field VIETNAM = 49
  -- @field VENEZUELA = 50
  -- @field TUNISIA = 51
  -- @field THAILAND = 52
  -- @field SUDAN = 53
  -- @field PHILIPPINES = 54
  -- @field MOROCCO = 55
  -- @field MEXICO = 56
  -- @field MALAYSIA = 57
  -- @field LIBYA = 58
  -- @field JORDAN = 59
  -- @field INDONESIA = 60
  -- @field HONDURAS = 61
  -- @field ETHIOPIA = 62
  -- @field CHILE = 63
  -- @field BRAZIL = 64
  -- @field BAHRAIN = 65
  -- @field THIRDREICH = 66
  -- @field YUGOSLAVIA = 67
  -- @field USSR = 68
  -- @field ITALIAN_SOCIAL_REPUBLIC = 69
  -- @field ALGERIA = 70
  -- @field KUWAIT = 71
  -- @field QATAR = 72
  -- @field OMAN = 73
  -- @field UNITED_ARAB_EMIRATES = 74
  -- @field SOUTH_AFRICA = 75
  -- @field CUBA = 76
  -- @field PORTUGAL = 77
  -- @field GDR = 78
  -- @field LEBANON = 79
  -- @field CJTF_BLUE = 80
  -- @field CJTF_RED = 81
  -- @field UN_PEACEKEEPERS = 82
  -- @field ARGENTINA = 83
  -- @field CYPRUS = 84
  -- @field SLOVENIA = 85
  -- @field BOLIVIA = 86
  -- @field GHANA = 87
  -- @field NIGERIA = 88
  -- @field PERU = 89
  -- @field ECUADOR = 90
  -- @field AFGHANISTAN = 91

  country = {} --#country

end -- country


do -- Command

  --- A command descriptor, see [hoggit](https://wiki.hoggitworld.com/view/DCS_func_setCommand).
  -- @type Command
  -- @field #string id
  -- @field #Command.params params
  
  --- Command parameters.
  -- @type Command.params

end -- Command

do -- coalition

  --- [DCS Enum coalition](https://wiki.hoggitworld.com/view/DCS_enum_coalition)
  -- @type coalition
  -- @field #coalition.side side
  -- @field #coalition.service service
  
  --- [DCS Enum coalition.side](https://wiki.hoggitworld.com/view/DCS_enum_coalition)
  -- @type coalition.side
  -- @field NEUTRAL = 0
  -- @field RED = 1
  -- @field BLUE = 2

  --- [DCS Enum coalition.service](https://wiki.hoggitworld.com/view/DCS_enum_coalition)
  -- @type coalition.service
  -- @field ATC = 0
  -- @field AWACS = 1
  -- @field TANKER = 2
  -- @field FAC = 3
  
  --- Get country coalition.
  -- @function [parent=#coalition] getCountryCoalition
  -- @param #number countryId Country ID.
  -- @return #number coalitionId Coalition ID.

  --- Dynamically spawns a group. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_addGroup)
  -- @function [parent=#coalition] addGroup
  -- @param #number countryId Id of the country.
  -- @param #number groupCategory Group category. Set -1 for spawning FARPS.
  -- @param #table groupData Group data table.
  -- @return #Group The spawned Group object.

  --- Dynamically spawns a static object. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_addStaticObject)
  -- @function [parent=#coalition] addStaticObject
  -- @param #number countryId Id of the country.
  -- @param #table staticData Static object data table.
  -- @return #StaticObject The spawned static object.

  --- Returns the groups of a coalition. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getGroups).
  -- @function [parent=#coalition] getGroups
  -- @param #coalition.side coalitionId Coalition.
  -- @param #Group.Category groupCategory (Optional) Only groups of this category.
  -- @return #list<#Group> Groups.

  --- Returns the static objects of a coalition. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getStaticObjects).
  -- @function [parent=#coalition] getStaticObjects
  -- @param #coalition.side coalitionId Coalition.
  -- @return #list<#StaticObject> Static objects.

  --- Returns the airbases of a coalition. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getAirbases).
  -- @function [parent=#coalition] getAirbases
  -- @param #coalition.side coalitionId Coalition.
  -- @return #list<#Airbase> Airbases.

  --- Returns the units of a coalition that are controlled by players. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getPlayers).
  -- @function [parent=#coalition] getPlayers
  -- @param #coalition.side coalitionId Coalition.
  -- @return #list<#Unit> Player units.

  --- Returns the units of a coalition that provide a service. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getServiceProviders).
  -- @function [parent=#coalition] getServiceProviders
  -- @param #coalition.side coalitionId Coalition.
  -- @param #coalition.service service Service.
  -- @return #list<#Unit> Units that provide the service.

  --- Adds a reference point for JTACs and AI. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_addRefPoint).
  -- @function [parent=#coalition] addRefPoint
  -- @param #coalition.side coalitionId Coalition.
  -- @param #table refPoint Reference point with the fields callsign (#number), type (#number) and point (#Vec3).

  --- Returns the reference points of a coalition. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getRefPoints).
  -- @function [parent=#coalition] getRefPoints
  -- @param #coalition.side coalitionId Coalition.
  -- @return #table Reference points.

  --- Returns the bullseye of a coalition. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getMainRefPoint).
  -- @function [parent=#coalition] getMainRefPoint
  -- @param #coalition.side coalitionId Coalition.
  -- @return #Vec3 Position of the bullseye.
  
  -- Undocumented functions. They exist in DCS 2.9.33, but Eagle Dynamics has not documented them. Parameters and return values are unknown.

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#coalition] add_dyn_group

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#coalition] checkChooseCargo

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#coalition] checkDescent

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#coalition] getAllDescents

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#coalition] getDescentsOnBoard

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#coalition] remove_dyn_group

  coalition = {} -- #coalition

end -- coalition

do -- trigger

  --- [DCS Singleton trigger](https://wiki.hoggitworld.com/view/DCS_singleton_trigger)
  -- Contains functions that mimic the trigger actions and conditions of the Mission Editor.
  -- @type trigger
  -- @field #trigger.misc misc Functions that check trigger conditions, e.g. flags and zones.
  -- @field #trigger.action action Functions that perform trigger actions, e.g. texts, sounds, smoke and F10 map drawings.
  -- @field #trigger.smokeColor smokeColor Enum of smoke colors.
  -- @field #trigger.flareColor flareColor Enum of signal flare colors.

  --- [DCS Enum trigger.smokeColor](https://wiki.hoggitworld.com/view/DCS_enum_trigger)
  -- @type trigger.smokeColor
  -- @field Green = 0
  -- @field Red = 1
  -- @field White = 2
  -- @field Orange = 3
  -- @field Blue = 4

  --- [DCS Enum trigger.flareColor](https://wiki.hoggitworld.com/view/DCS_enum_trigger)
  -- @type trigger.flareColor
  -- @field Green = 0
  -- @field Red = 1
  -- @field White = 2
  -- @field Yellow = 3

  --- Trigger conditions.
  -- @type trigger.misc

  --- Returns the value of a user flag. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getUserFlag).
  -- @function [parent=#trigger.misc] getUserFlag
  -- @param #string flagName Name or number of the flag.
  -- @return #number Value of the flag. Zero if the flag was never set.

  --- Returns a trigger zone of the Mission Editor. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getZone).
  -- @function [parent=#trigger.misc] getZone
  -- @param #string zoneName Name of the zone.
  -- @return #Zone Table with the zone center `point` and its `radius`, or nil if no zone with this name exists.

  -- Undocumented functions. They exist in DCS 2.9.33, but Eagle Dynamics has not documented them. Parameters and return values are unknown.

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#trigger.misc] addTrigger

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#trigger.misc] addZone

  --- Trigger actions.
  -- @type trigger.action

  --- Sets a user flag to the given value. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_setUserFlag).
  -- @function [parent=#trigger.action] setUserFlag
  -- @param #string flagName Name or number of the flag.
  -- @param #number userFlagValue New value. A boolean is converted to 1 (true) or 0 (false).

  --- Creates an explosion at the given point. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_explosion).
  -- @function [parent=#trigger.action] explosion
  -- @param #Vec3 point Position of the explosion.
  -- @param #number power Power of the explosion (in kg of TNT).

  --- Creates a smoke marker at the given point. The smoke lasts 5 minutes. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_smoke).
  -- @function [parent=#trigger.action] smoke
  -- @param #Vec3 point Position of the smoke.
  -- @param #trigger.smokeColor color Color of the smoke.

  --- Creates a large smoke or fire effect at the given point. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_effectSmokeBig).
  -- @function [parent=#trigger.action] effectSmokeBig
  -- @param #Vec3 point Position of the effect.
  -- @param #number preset Effect preset: 1=small smoke and fire, 2=medium smoke and fire, 3=large smoke and fire, 4=huge smoke and fire, 5=small smoke, 6=medium smoke, 7=large smoke, 8=huge smoke.
  -- @param #number density Density of the effect between 0 and 1.
  -- @param #string name (Optional) Name of the effect, needed to stop it with @{#trigger.action.effectSmokeStop}.

  --- Stops a big smoke effect created with @{#trigger.action.effectSmokeBig}. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_effectSmokeStop).
  -- @function [parent=#trigger.action] effectSmokeStop
  -- @param #string name Name of the effect.

  --- Creates an illumination bomb at the given point. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_illuminationBomb).
  -- @function [parent=#trigger.action] illuminationBomb
  -- @param #Vec3 point Position of the illumination bomb.
  -- @param #number power Brightness of the illumination bomb.

  --- Fires a signal flare from the given point. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_signalFlare).
  -- @function [parent=#trigger.action] signalFlare
  -- @param #Vec3 point Position from where the flare is fired.
  -- @param #trigger.flareColor color Color of the flare.
  -- @param #Azimuth azimuth Direction of the flare.

  --- Transmits an audio file on the given frequency from the given point. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_radioTransmission).
  -- @function [parent=#trigger.action] radioTransmission
  -- @param #string fileName Path of the sound file inside the mission (.miz), e.g. "l10n/DEFAULT/beacon.ogg".
  -- @param #Vec3 point Position of the transmitter.
  -- @param #radio.modulation modulation Modulation of the transmission.
  -- @param #boolean loop If true, the transmission is repeated.
  -- @param #number frequency Frequency in Hz.
  -- @param #number power Power of the transmitter in W.
  -- @param #string name (Optional) Name of the transmission, needed to stop it with @{#trigger.action.stopRadioTransmission}.

  --- Stops a radio transmission created with @{#trigger.action.radioTransmission}. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_stopRadioTransmission).
  -- @function [parent=#trigger.action] stopRadioTransmission
  -- @param #string name Name of the transmission.

  --- Sets the internal cargo mass of a unit. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_setUnitInternalCargo).
  -- @function [parent=#trigger.action] setUnitInternalCargo
  -- @param #string unitName Name of the unit.
  -- @param #number mass Mass of the internal cargo in kg.

  --- Plays a sound file to all players. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_outSound).
  -- @function [parent=#trigger.action] outSound
  -- @param #string soundfile Path of the sound file inside the mission (.miz).

  --- Plays a sound file to all players of a coalition. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_outSoundForCoalition).
  -- @function [parent=#trigger.action] outSoundForCoalition
  -- @param #coalition.side coalition Coalition.
  -- @param #string soundfile Path of the sound file inside the mission (.miz).

  --- Plays a sound file to all players of a country. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_outSoundForCountry).
  -- @function [parent=#trigger.action] outSoundForCountry
  -- @param #country.id country Country.
  -- @param #string soundfile Path of the sound file inside the mission (.miz).

  --- Plays a sound file to all players of a group. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_outSoundForGroup).
  -- @function [parent=#trigger.action] outSoundForGroup
  -- @param #number groupId Group ID.
  -- @param #string soundfile Path of the sound file inside the mission (.miz).

  --- Plays a sound file to the player of a unit. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_outSoundForUnit).
  -- @function [parent=#trigger.action] outSoundForUnit
  -- @param #number unitId Unit ID.
  -- @param #string soundfile Path of the sound file inside the mission (.miz).

  --- Displays a text to all players. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_outText).
  -- @function [parent=#trigger.action] outText
  -- @param #string text Text to display.
  -- @param #number displayTime Display time in seconds.
  -- @param #boolean clearview (Optional) If true, the text replaces all previous texts.

  --- Displays a text to all players of a coalition. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_outTextForCoalition).
  -- @function [parent=#trigger.action] outTextForCoalition
  -- @param #coalition.side coalition Coalition.
  -- @param #string text Text to display.
  -- @param #number displayTime Display time in seconds.
  -- @param #boolean clearview (Optional) If true, the text replaces all previous texts.

  --- Displays a text to all players of a country. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_outTextForCountry).
  -- @function [parent=#trigger.action] outTextForCountry
  -- @param #country.id country Country.
  -- @param #string text Text to display.
  -- @param #number displayTime Display time in seconds.
  -- @param #boolean clearview (Optional) If true, the text replaces all previous texts.

  --- Displays a text to all players of a group. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_outTextForGroup).
  -- @function [parent=#trigger.action] outTextForGroup
  -- @param #number groupId Group ID.
  -- @param #string text Text to display.
  -- @param #number displayTime Display time in seconds.
  -- @param #boolean clearview (Optional) If true, the text replaces all previous texts.

  --- Displays a text to the player of a unit. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_outTextForUnit).
  -- @function [parent=#trigger.action] outTextForUnit
  -- @param #number unitId Unit ID.
  -- @param #string text Text to display.
  -- @param #number displayTime Display time in seconds.
  -- @param #boolean clearview (Optional) If true, the text replaces all previous texts.

  --- Adds a command to the F10 "Other" menu of all players. Selecting it sets a user flag. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_addOtherCommand).
  -- @function [parent=#trigger.action] addOtherCommand
  -- @param #string name Name of the command.
  -- @param #string userFlagName Name of the flag that is set.
  -- @param #number userFlagValue Value the flag is set to.

  --- Removes a command from the F10 "Other" menu of all players. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_removeOtherCommand).
  -- @function [parent=#trigger.action] removeOtherCommand
  -- @param #string name Name of the command.

  --- Adds a command to the F10 "Other" menu of a coalition. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_addOtherCommandForCoalition).
  -- @function [parent=#trigger.action] addOtherCommandForCoalition
  -- @param #coalition.side coalition Coalition.
  -- @param #string name Name of the command.
  -- @param #string userFlagName Name of the flag that is set.
  -- @param #number userFlagValue Value the flag is set to.

  --- Removes a command from the F10 "Other" menu of a coalition. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_removeOtherCommandForCoalition).
  -- @function [parent=#trigger.action] removeOtherCommandForCoalition
  -- @param #coalition.side coalition Coalition.
  -- @param #string name Name of the command.

  --- Adds a command to the F10 "Other" menu of a group. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_addOtherCommandForGroup).
  -- @function [parent=#trigger.action] addOtherCommandForGroup
  -- @param #number groupId Group ID.
  -- @param #string name Name of the command.
  -- @param #string userFlagName Name of the flag that is set.
  -- @param #number userFlagValue Value the flag is set to.

  --- Removes a command from the F10 "Other" menu of a group. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_removeOtherCommandForGroup).
  -- @function [parent=#trigger.action] removeOtherCommandForGroup
  -- @param #number groupId Group ID.
  -- @param #string name Name of the command.

  --- Adds a mark point on the F10 map visible to all. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_markToAll).
  -- @function [parent=#trigger.action] markToAll
  -- @param #number id Unique ID of the mark. Mark points and drawings share the same IDs.
  -- @param #string text Text of the mark.
  -- @param #Vec3 point Position of the mark.
  -- @param #boolean readOnly (Optional) If true, players cannot remove the mark.
  -- @param #string message (Optional) Message displayed when the mark is added.

  --- Adds a mark point on the F10 map visible to a coalition. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_markToCoalition).
  -- @function [parent=#trigger.action] markToCoalition
  -- @param #number id Unique ID of the mark.
  -- @param #string text Text of the mark.
  -- @param #Vec3 point Position of the mark.
  -- @param #coalition.side coalitionId Coalition.
  -- @param #boolean readOnly (Optional) If true, players cannot remove the mark.
  -- @param #string message (Optional) Message displayed when the mark is added.

  --- Adds a mark point on the F10 map visible to a group. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_markToGroup).
  -- @function [parent=#trigger.action] markToGroup
  -- @param #number id Unique ID of the mark.
  -- @param #string text Text of the mark.
  -- @param #Vec3 point Position of the mark.
  -- @param #number groupId Group ID.
  -- @param #boolean readOnly (Optional) If true, players cannot remove the mark.
  -- @param #string message (Optional) Message displayed when the mark is added.

  --- Removes a mark point or drawing from the F10 map. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_removeMark).
  -- @function [parent=#trigger.action] removeMark
  -- @param #number id ID of the mark or drawing.

  --- Draws a shape on the F10 map. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_markupToAll).
  -- The parameters after point1 depend on the shape. A free-form shape (7) takes three or more points.
  -- @function [parent=#trigger.action] markupToAll
  -- @param #number shapeId Shape: 1=Line, 2=Circle, 3=Rect, 4=Arrow, 5=Text, 6=Quad, 7=Freeform.
  -- @param #number coalition Coalition that sees the shape: -1=all, 0=neutral, 1=red, 2=blue.
  -- @param #number id Unique ID of the drawing. Mark points and drawings share the same IDs.
  -- @param #Vec3 point1 First point.
  -- @param ... Further points or shape parameters, then color (#table {r, g, b, a} with values from 0 to 1), fillColor (#table), lineType (#number: 0=no line, 1=solid, 2=dashed, 3=dotted, 4=dot dash, 5=long dash, 6=two dash), readOnly (#boolean) and message (#string).

  --- Draws a line on the F10 map. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_lineToAll).
  -- @function [parent=#trigger.action] lineToAll
  -- @param #number coalition Coalition that sees the line: -1=all, 0=neutral, 1=red, 2=blue.
  -- @param #number id Unique ID of the drawing.
  -- @param #Vec3 startPoint Start point.
  -- @param #Vec3 endPoint End point.
  -- @param #table color Color {r, g, b, a} with values from 0 to 1.
  -- @param #number lineType Line type: 0=no line, 1=solid, 2=dashed, 3=dotted, 4=dot dash, 5=long dash, 6=two dash.
  -- @param #boolean readOnly (Optional) If true, players cannot remove the drawing.
  -- @param #string message (Optional) Message displayed when the drawing is added.

  --- Draws a circle on the F10 map. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_circleToAll).
  -- @function [parent=#trigger.action] circleToAll
  -- @param #number coalition Coalition that sees the circle: -1=all, 0=neutral, 1=red, 2=blue.
  -- @param #number id Unique ID of the drawing.
  -- @param #Vec3 center Center of the circle.
  -- @param #number radius Radius in meters.
  -- @param #table color Outline color {r, g, b, a} with values from 0 to 1.
  -- @param #table fillColor Fill color {r, g, b, a} with values from 0 to 1.
  -- @param #number lineType Line type: 0=no line, 1=solid, 2=dashed, 3=dotted, 4=dot dash, 5=long dash, 6=two dash.
  -- @param #boolean readOnly (Optional) If true, players cannot remove the drawing.
  -- @param #string message (Optional) Message displayed when the drawing is added.

  --- Draws a rectangle on the F10 map. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_rectToAll).
  -- @function [parent=#trigger.action] rectToAll
  -- @param #number coalition Coalition that sees the rectangle: -1=all, 0=neutral, 1=red, 2=blue.
  -- @param #number id Unique ID of the drawing.
  -- @param #Vec3 startPoint First corner.
  -- @param #Vec3 endPoint Opposite corner.
  -- @param #table color Outline color {r, g, b, a} with values from 0 to 1.
  -- @param #table fillColor Fill color {r, g, b, a} with values from 0 to 1.
  -- @param #number lineType Line type: 0=no line, 1=solid, 2=dashed, 3=dotted, 4=dot dash, 5=long dash, 6=two dash.
  -- @param #boolean readOnly (Optional) If true, players cannot remove the drawing.
  -- @param #string message (Optional) Message displayed when the drawing is added.

  --- Draws a quadrilateral on the F10 map. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_quadToAll).
  -- @function [parent=#trigger.action] quadToAll
  -- @param #number coalition Coalition that sees the shape: -1=all, 0=neutral, 1=red, 2=blue.
  -- @param #number id Unique ID of the drawing.
  -- @param #Vec3 point1 First corner.
  -- @param #Vec3 point2 Second corner.
  -- @param #Vec3 point3 Third corner.
  -- @param #Vec3 point4 Fourth corner.
  -- @param #table color Outline color {r, g, b, a} with values from 0 to 1.
  -- @param #table fillColor Fill color {r, g, b, a} with values from 0 to 1.
  -- @param #number lineType Line type: 0=no line, 1=solid, 2=dashed, 3=dotted, 4=dot dash, 5=long dash, 6=two dash.
  -- @param #boolean readOnly (Optional) If true, players cannot remove the drawing.
  -- @param #string message (Optional) Message displayed when the drawing is added.

  --- Draws a text on the F10 map. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_textToAll).
  -- @function [parent=#trigger.action] textToAll
  -- @param #number coalition Coalition that sees the text: -1=all, 0=neutral, 1=red, 2=blue.
  -- @param #number id Unique ID of the drawing.
  -- @param #Vec3 point Position of the text.
  -- @param #table color Text color {r, g, b, a} with values from 0 to 1.
  -- @param #table fillColor Background color {r, g, b, a} with values from 0 to 1.
  -- @param #number fontSize Font size.
  -- @param #boolean readOnly If true, players cannot remove the drawing.
  -- @param #string text Text to draw.

  --- Draws an arrow on the F10 map. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_arrowToAll).
  -- @function [parent=#trigger.action] arrowToAll
  -- @param #number coalition Coalition that sees the arrow: -1=all, 0=neutral, 1=red, 2=blue.
  -- @param #number id Unique ID of the drawing.
  -- @param #Vec3 startPoint Point the arrow points at (arrow head).
  -- @param #Vec3 endPoint Tail of the arrow.
  -- @param #table color Outline color {r, g, b, a} with values from 0 to 1.
  -- @param #table fillColor Fill color {r, g, b, a} with values from 0 to 1.
  -- @param #number lineType Line type: 0=no line, 1=solid, 2=dashed, 3=dotted, 4=dot dash, 5=long dash, 6=two dash.
  -- @param #boolean readOnly (Optional) If true, players cannot remove the drawing.
  -- @param #string message (Optional) Message displayed when the drawing is added.

  --- Changes the radius of a circle drawing. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_setMarkupRadius).
  -- @function [parent=#trigger.action] setMarkupRadius
  -- @param #number id ID of the drawing.
  -- @param #number radius New radius in meters.

  --- Changes the text of a mark point or text drawing. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_setMarkupText).
  -- @function [parent=#trigger.action] setMarkupText
  -- @param #number id ID of the mark or drawing.
  -- @param #string text New text.

  --- Changes the font size of a text drawing. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_setMarkupFontSize).
  -- @function [parent=#trigger.action] setMarkupFontSize
  -- @param #number id ID of the drawing.
  -- @param #number fontSize New font size.

  --- Changes the outline color of a drawing. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_setMarkupColor).
  -- @function [parent=#trigger.action] setMarkupColor
  -- @param #number id ID of the drawing.
  -- @param #table color New color {r, g, b, a} with values from 0 to 1.

  --- Changes the fill color of a drawing. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_setMarkupColorFill).
  -- @function [parent=#trigger.action] setMarkupColorFill
  -- @param #number id ID of the drawing.
  -- @param #table colorFill New fill color {r, g, b, a} with values from 0 to 1.

  --- Changes the line type of a drawing. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_setMarkupTypeLine).
  -- @function [parent=#trigger.action] setMarkupTypeLine
  -- @param #number id ID of the drawing.
  -- @param #number typeLine Line type: 0=no line, 1=solid, 2=dashed, 3=dotted, 4=dot dash, 5=long dash, 6=two dash.

  --- Changes the end point of a line, arrow or rectangle drawing. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_setMarkupPositionEnd).
  -- @function [parent=#trigger.action] setMarkupPositionEnd
  -- @param #number id ID of the drawing.
  -- @param #Vec3 vec3 New end point.

  --- Changes the start point of a drawing. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_setMarkupPositionStart).
  -- @function [parent=#trigger.action] setMarkupPositionStart
  -- @param #number id ID of the drawing.
  -- @param #Vec3 vec3 New start point.

  --- Sets a triggered task of the Mission Editor as the task of a group. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_setAITask).
  -- @function [parent=#trigger.action] setAITask
  -- @param #Group group The group.
  -- @param #number taskIndex Index of the triggered action in the Mission Editor.

  --- Pushes a triggered task of the Mission Editor to the task queue of a group. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_pushAITask).
  -- @function [parent=#trigger.action] pushAITask
  -- @param #Group group The group.
  -- @param #number taskIndex Index of the triggered action in the Mission Editor.

  --- Activates a late activated group. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_activateGroup).
  -- @function [parent=#trigger.action] activateGroup
  -- @param #Group group The group.

  --- Deactivates a group. The group is removed from the mission. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_deactivateGroup).
  -- @function [parent=#trigger.action] deactivateGroup
  -- @param #Group group The group.

  --- Switches the AI of a ground group on. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_setGroupAIOn).
  -- @function [parent=#trigger.action] setGroupAIOn
  -- @param #Group group The group.

  --- Switches the AI of a ground group off. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_setGroupAIOff).
  -- @function [parent=#trigger.action] setGroupAIOff
  -- @param #Group group The group.

  --- Orders a ground group to stop moving. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_groupStopMoving).
  -- @function [parent=#trigger.action] groupStopMoving
  -- @param #Group group The group.

  --- Orders a ground group to continue moving. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_groupContinueMoving).
  -- @function [parent=#trigger.action] groupContinueMoving
  -- @param #Group group The group.

  --- Creates a colored smoke trail behind an aircraft (capture the flag). See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_ctfColorTag).
  -- @function [parent=#trigger.action] ctfColorTag
  -- @param #string unitName Name of the unit.
  -- @param #number smokeColor Smoke color: 0=disable, 1=green, 2=red, 3=white, 4=orange, 5=blue.

  -- Undocumented functions. They exist in DCS 2.9.33, but Eagle Dynamics has not documented them. Parameters and return values are unknown.

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#trigger.action] outSoundStop

  --- Sends a notification to the `onGameEvent()` hooks of the server scripts as `onGameEvent('user_event', ...)`.
  -- For example, `trigger.action.userEvent(1, true, "text")` calls `onGameEvent('user_event', 1, true, "text")`.
  -- See [Eagle Dynamics](https://www.digitalcombatsimulator.com/en/support/faq/1257/).
  -- @function [parent=#trigger.action] userEvent
  -- @param ... Zero or more values of type boolean, number or string.

  --- [DCS Singleton trigger](https://wiki.hoggitworld.com/view/DCS_singleton_trigger)
  trigger = {} --#trigger

end -- trigger

do -- coord

  --- [DCS Singleton coord](https://wiki.hoggitworld.com/view/DCS_singleton_coord)
  -- Converts coordinates between the game's XYZ system, latitude and longitude, and MGRS.
  -- @type coord

  --- MGRS coordinate.
  -- @type coord.MGRS
  -- @field #string UTMZone UTM zone, e.g. "37T".
  -- @field #string MGRSDigraph 100 km square, e.g. "CK".
  -- @field #number Easting Easting in meters.
  -- @field #number Northing Northing in meters.

  --- Returns the game coordinates of a point given in latitude and longitude. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_LLtoLO).
  -- @function [parent=#coord] LLtoLO
  -- @param #number latitude Latitude in degrees.
  -- @param #number longitude Longitude in degrees.
  -- @param #number altitude (Optional) Altitude in meters.
  -- @return #Vec3 Point in game coordinates.

  --- Returns latitude, longitude and altitude of a point in game coordinates. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_LOtoLL).
  -- @function [parent=#coord] LOtoLL
  -- @param #Vec3 point Point in game coordinates.
  -- @return #number Latitude in degrees.
  -- @return #number Longitude in degrees.
  -- @return #number Altitude in meters.

  --- Returns the MGRS coordinate of a point given in latitude and longitude. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_LLtoMGRS).
  -- @function [parent=#coord] LLtoMGRS
  -- @param #number latitude Latitude in degrees.
  -- @param #number longitude Longitude in degrees.
  -- @return #coord.MGRS MGRS coordinate.

  --- Returns latitude, longitude and altitude of an MGRS coordinate. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_MGRStoLL).
  -- @function [parent=#coord] MGRStoLL
  -- @param #coord.MGRS mgrs MGRS coordinate.
  -- @return #number Latitude in degrees.
  -- @return #number Longitude in degrees.
  -- @return #number Altitude in meters.

  --- [DCS Singleton coord](https://wiki.hoggitworld.com/view/DCS_singleton_coord)
  coord = {} --#coord

end -- coord

do -- atmosphere

  --- [DCS Singleton atmosphere](https://wiki.hoggitworld.com/view/DCS_singleton_atmosphere)
  -- Returns atmospheric data of the mission.
  -- @type atmosphere

  --- Returns the wind vector at the given point without turbulence. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getWind).
  -- @function [parent=#atmosphere] getWind
  -- @param #Vec3 point Position.
  -- @return #Vec3 Wind vector in m/s. The vector points in the direction the wind blows to.

  --- Returns the wind vector at the given point including turbulence. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getWindWithTurbulence).
  -- @function [parent=#atmosphere] getWindWithTurbulence
  -- @param #Vec3 point Position.
  -- @return #Vec3 Wind vector in m/s. The vector points in the direction the wind blows to.

  --- Returns temperature and pressure at the given point. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getTemperatureAndPressure).
  -- @function [parent=#atmosphere] getTemperatureAndPressure
  -- @param #Vec3 point Position.
  -- @return #number Temperature in Kelvin.
  -- @return #number Pressure in Pascal.

  --- [DCS Singleton atmosphere](https://wiki.hoggitworld.com/view/DCS_singleton_atmosphere)
  atmosphere = {} --#atmosphere

end -- atmosphere

do -- missionCommands

  --- [DCS Singleton missionCommands](https://wiki.hoggitworld.com/view/DCS_singleton_missionCommands)
  -- Adds and removes entries of the F10 radio menu "Other". The functions that add an entry return its path,
  -- a numerically indexed table of the names of the menus from the top level down to the entry.
  -- @type missionCommands

  --- Adds a command to the F10 menu of all players. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_addCommand).
  -- @function [parent=#missionCommands] addCommand
  -- @param #string name Name of the command.
  -- @param #table path (Optional) Path of the parent menu. Nil for the top level.
  -- @param #function functionToRun Function called when the command is selected.
  -- @param anyArgument (Optional) Argument passed to the function.
  -- @return #table Path of the command.

  --- Adds a sub menu to the F10 menu of all players. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_addSubMenu).
  -- @function [parent=#missionCommands] addSubMenu
  -- @param #string name Name of the menu.
  -- @param #table path (Optional) Path of the parent menu. Nil for the top level.
  -- @return #table Path of the menu.

  --- Removes a command or menu of all players. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_removeItem).
  -- @function [parent=#missionCommands] removeItem
  -- @param #table path Path of the item. Nil removes all items.

  --- Adds a command to the F10 menu of a coalition. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_addCommandForCoalition).
  -- @function [parent=#missionCommands] addCommandForCoalition
  -- @param #coalition.side coalition Coalition.
  -- @param #string name Name of the command.
  -- @param #table path (Optional) Path of the parent menu. Nil for the top level.
  -- @param #function functionToRun Function called when the command is selected.
  -- @param anyArgument (Optional) Argument passed to the function.
  -- @return #table Path of the command.

  --- Adds a sub menu to the F10 menu of a coalition. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_addSubMenuForCoalition).
  -- @function [parent=#missionCommands] addSubMenuForCoalition
  -- @param #coalition.side coalition Coalition.
  -- @param #string name Name of the menu.
  -- @param #table path (Optional) Path of the parent menu. Nil for the top level.
  -- @return #table Path of the menu.

  --- Removes a command or menu of a coalition. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_removeItemForCoalition).
  -- @function [parent=#missionCommands] removeItemForCoalition
  -- @param #coalition.side coalition Coalition.
  -- @param #table path Path of the item. Nil removes all items of the coalition.

  --- Adds a command to the F10 menu of a group. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_addCommandForGroup).
  -- @function [parent=#missionCommands] addCommandForGroup
  -- @param #number groupId Group ID.
  -- @param #string name Name of the command.
  -- @param #table path (Optional) Path of the parent menu. Nil for the top level.
  -- @param #function functionToRun Function called when the command is selected.
  -- @param anyArgument (Optional) Argument passed to the function.
  -- @return #table Path of the command.

  --- Adds a sub menu to the F10 menu of a group. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_addSubMenuForGroup).
  -- @function [parent=#missionCommands] addSubMenuForGroup
  -- @param #number groupId Group ID.
  -- @param #string name Name of the menu.
  -- @param #table path (Optional) Path of the parent menu. Nil for the top level.
  -- @return #table Path of the menu.

  --- Removes a command or menu of a group. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_removeItemForGroup).
  -- @function [parent=#missionCommands] removeItemForGroup
  -- @param #number groupId Group ID.
  -- @param #table path Path of the item. Nil removes all items of the group.

  -- Undocumented functions. They exist in DCS 2.9.33, but Eagle Dynamics has not documented them. Parameters and return values are unknown.

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#missionCommands] doAction

  --- [DCS Singleton missionCommands](https://wiki.hoggitworld.com/view/DCS_singleton_missionCommands)
  missionCommands = {} --#missionCommands

end -- missionCommands

do -- net

  --- [DCS Singleton net](https://wiki.hoggitworld.com/view/DCS_singleton_net)
  -- Multiplayer functions: chat, player list and info, slots, kicking players, and JSON conversion.
  -- @type net
  -- @field #number CHAT_ALL = -1
  -- @field #number CHAT_TEAM = -2
  -- @field #number PS_PING = 0 Statistic for @{#net.get_stat}: ping.
  -- @field #number PS_CRASH = 1 Statistic for @{#net.get_stat}: number of crashes.
  -- @field #number PS_CAR = 2 Statistic for @{#net.get_stat}: number of destroyed vehicles.
  -- @field #number PS_PLANE = 3 Statistic for @{#net.get_stat}: number of destroyed aircraft.
  -- @field #number PS_SHIP = 4 Statistic for @{#net.get_stat}: number of destroyed ships.
  -- @field #number PS_SCORE = 5 Statistic for @{#net.get_stat}: score.
  -- @field #number PS_LAND = 6 Statistic for @{#net.get_stat}: number of landings.
  -- @field #number PS_EJECT = 7 Statistic for @{#net.get_stat}: number of ejections.

  --- Sends a chat message. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_send_chat).
  -- @function [parent=#net] send_chat
  -- @param #string message Message text.
  -- @param #boolean all If true, the message is sent to all players, otherwise only to the own coalition.

  --- Sends a chat message to a player. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_send_chat_to).
  -- @function [parent=#net] send_chat_to
  -- @param #string message Message text.
  -- @param #number playerId ID of the receiving player.
  -- @param #number fromId (Optional) ID of the player shown as sender.

  --- Returns the IDs of all players. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_get_player_list).
  -- @function [parent=#net] get_player_list
  -- @return #list<#number> Player IDs.

  --- Returns the player ID of the local client. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_get_my_player_id).
  -- @function [parent=#net] get_my_player_id
  -- @return #number Player ID.

  --- Returns the player ID of the server. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_get_server_id).
  -- @function [parent=#net] get_server_id
  -- @return #number Player ID of the server, currently always 1.

  --- Returns information about a player. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_get_player_info).
  -- @function [parent=#net] get_player_info
  -- @param #number playerId Player ID.
  -- @param #string attribute (Optional) Name of a single attribute, e.g. "name", "side", "slot", "ping", "ipaddr" or "ucid".
  -- @return #table Table with all attributes, or the value of the requested attribute.

  --- Kicks a player from the server. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_kick).
  -- @function [parent=#net] kick
  -- @param #number playerId Player ID.
  -- @param #string message (Optional) Message shown to the player.
  -- @return #boolean True on success.

  --- Returns a statistic of a player. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_get_stat).
  -- @function [parent=#net] get_stat
  -- @param #number playerId Player ID.
  -- @param #number statId Statistic, see the net.PS_* constants.
  -- @return #number Value of the statistic.

  --- Returns the name of a player. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_get_name).
  -- @function [parent=#net] get_name
  -- @param #number playerId Player ID.
  -- @return #string Player name.

  --- Returns the coalition and slot of a player. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_get_slot).
  -- @function [parent=#net] get_slot
  -- @param #number playerId Player ID.
  -- @return #number Coalition (side) ID.
  -- @return #string Slot ID.

  --- Moves a player to a slot. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_force_player_slot).
  -- @function [parent=#net] force_player_slot
  -- @param #number playerId Player ID.
  -- @param #number sideId Coalition ID.
  -- @param #string slotId Slot ID. An empty string moves the player to spectators.
  -- @return #boolean True on success.

  --- Converts a Lua value to a JSON string. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_lua2json).
  -- @function [parent=#net] lua2json
  -- @param lua Lua value.
  -- @return #string JSON string.

  --- Converts a JSON string to a Lua value. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_json2lua).
  -- @function [parent=#net] json2lua
  -- @param #string json JSON string.
  -- @return Lua value.

  --- Executes a Lua string in another Lua state, e.g. "server", "config" or "export". See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_dostring_in).
  -- Since DCS 2.9.x this is only allowed if it is enabled in the server's settings.
  -- @function [parent=#net] dostring_in
  -- @param #string state Name of the Lua state.
  -- @param #string dostring Lua code to execute.
  -- @return #string Result as string.
  -- @return #boolean True if the code was executed without error.

  --- Writes a message to dcs.log. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_log).
  -- @function [parent=#net] log
  -- @param #string message Message.

  -- Undocumented functions. They exist in DCS 2.9.33, but Eagle Dynamics has not documented them. Parameters and return values are unknown.

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#net] get_coalition

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#net] get_server_host

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#net] is_loopback_address

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#net] is_private_address

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#net] recv_chat

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#net] resetJoinCooldownEndForAll

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#net] resetJoinCooldownEndForPlayer

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#net] set_coalition

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#net] set_name

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#net] set_slot

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#net] trace

  --- [DCS Singleton net](https://wiki.hoggitworld.com/view/DCS_singleton_net)
  net = {} --#net

end -- net

do -- log

  --- The log singleton writes messages to dcs.log with a subsystem name and a level.
  -- @type log
  -- @field #number ALERT = 2
  -- @field #number ERROR = 8
  -- @field #number WARNING = 16
  -- @field #number INFO = 64
  -- @field #number DEBUG = 128
  -- @field #number TRACE = 256
  -- @field #number ALL = 255

  --- Writes a message to dcs.log.
  -- @function [parent=#log] write
  -- @param #string subsystem Name of the subsystem shown in the log line.
  -- @param #number level Log level, e.g. log.INFO.
  -- @param #string message Message, can contain format specifiers.
  -- @param ... Values for the format specifiers.

  log = {} --#log

end -- log


do -- Types

  --- Descriptors.
  -- @type Desc
  -- @field #number speedMax0 Max speed in meters/second at zero altitude.
  -- @field #number massEmpty Empty mass in kg.
  -- @field #number tankerType Type of refueling system: 0=boom, 1=probe.
  -- @field #number range Range in km(?).
  -- @field #table box Bounding box.
  -- @field #number Hmax Max height in meters.
  -- @field #number Kmax ?
  -- @field #number speedMax10K Max speed in meters/second at 10k altitude.
  -- @field #number NyMin ?
  -- @field #number NyMax ?
  -- @field #number fuelMassMax Max fuel mass in kg.
  -- @field #number massMax Max mass of unit.
  -- @field #number RCS ?
  -- @field #number life Life points.
  -- @field #number VyMax Max vertical velocity in m/s.
  -- @field #number Kab ?
  -- @field #table attributes Table of attributes.
  -- @field #TypeName typeName Type Name.
  -- @field #string displayName Localized display name.
  -- @field #number category Unit category.
  
  --- Time is given in seconds.
  -- @type Time
  -- @extends #number Time in seconds.
  
  --- Model time is the time that drives the simulation. Model time may be stopped, accelerated and decelerated relative real time. 
  -- @type ModelTime
  -- @extends #number
  
  --- Mission time is a model time plus time of the mission start.
  -- @type MissionTime
  -- @extends #number Time in seconds.
  
  
  --- Distance is given in meters.
  -- @type Distance
  -- @extends #number Distance in meters.
  
  --- Angle is given in radians.
  -- @type Angle
  -- @extends #number Angle in radians.
  
  --- Azimuth is an angle of rotation around world axis y counter-clockwise.
  -- @type Azimuth
  -- @extends #number Angle in radians.
  
  --- Mass is given in kilograms.
  -- @type Mass
  -- @extends #number
  
  --- Vec3 type is a 3D-vector.
  -- DCS world has 3-dimensional coordinate system. DCS ground is an infinite plain.
  -- @type Vec3
  -- @field #Distance x is directed to the North
  -- @field #Distance z is directed to the East
  -- @field #Distance y is directed up
  
  --- Vec2 is a 2D-vector for the ground plane as a reference plane.
  -- @type Vec2
  -- @field #Distance x Vec2.x = Vec3.x
  -- @field #Distance y Vec2.y = Vec3.z
  
  --- Position is a composite structure. It consists of both coordinate vector and orientation matrix. Position3 (also known as "Pos3" for short) is a table that has following format.
  -- The orientation vectors are given in world coordinates. See [Eagle Dynamics](https://www.digitalcombatsimulator.com/en/support/faq/1256/).
  -- @type Position3
  -- @field #Vec3 p 3D position vector.
  -- @field #Vec3 x Unit vector pointing to the front of the object.
  -- @field #Vec3 y Unit vector pointing to the top of the object.
  -- @field #Vec3 z Unit vector pointing to the right side of the object.
  
  --- 3-dimensional box.
  -- @type Box3
  -- @field #Vec3 min Min.
  -- @field #Vec3 max Max
  
  --- Each object belongs to a type. Object type is a named couple of properties those independent of mission and common for all units of the same type. Name of unit type is a string. Samples of unit type: "Su-27", "KAMAZ" and "M2 Bradley". 
  -- @type TypeName
  -- @extends #string
  
  --- AttributeName = string 
  -- Each object type may have attributes.
  -- Attributes are enlisted in ./Scripts/Database/db_attributes.Lua.
  -- To know what attributes the object type has, look for the unit type script in sub-directories planes/, helicopter/s, vehicles, navy/ of ./Scripts/Database/ directory. 
  -- @type AttributeName
  -- @extends #string
  
  --- List of @{#AttributeName}
  -- @type AttributeNameArray 
  -- @list <#AttributeName>

  --- A trigger zone.
  -- @type Zone
  -- @field #Vec3 point
  -- @field #number radius

  Zone = {}

  --- A task descriptor (internal structure for DCS World). See [https://wiki.hoggitworld.com/view/Category:Tasks](https://wiki.hoggitworld.com/view/Category:Tasks).
  -- In MOOSE, these tasks can be accessed via @{Wrapper.Controllable#CONTROLLABLE}.
  -- @type Task
  -- @field #string id
  -- @field #Task.param param
  
  --- Task parameters. The content depends on the task.
  -- @type Task.param
  
  --- List of @{#Task}
  -- @type TaskArray
  -- @list <#Task>

  --- Air waypoint.
  --@type WaypointAir
  --@field #boolean lateActivated
  --@field #boolean uncontrolled

  --- DCS template data structure.
  -- @type Template
  -- @field #boolean uncontrolled Aircraft is uncontrolled.
  -- @field #boolean lateActivation Group is late activated.
  -- @field #number x 2D Position on x-axis in meters.
  -- @field #number y 2D Position on y-axis in meters.
  -- @field #table units Unit list.
  -- 
  
  --- Unit data structure.
  --@type Template.Unit
  --@field #string name Name of the unit.
  --@field #number x
  --@field #number y
  --@field #number alt

end --



do -- Object

  --- [DCS Class Object](https://wiki.hoggitworld.com/view/DCS_Class_Object)
  -- @type Object
  -- @field #Object.Category Category
  -- @field #Object.Desc Desc
  
  --- [DCS Enum Object.Category](https://wiki.hoggitworld.com/view/DCS_Class_Object)
  -- @type Object.Category
  -- @field VOID = 0
  -- @field UNIT = 1
  -- @field WEAPON = 2
  -- @field STATIC = 3
  -- @field BASE = 4
  -- @field SCENERY = 5
  -- @field CARGO = 6
  
  --- Object descriptor.
  -- @type Object.Desc
  -- @extends #Desc
  -- @field #number life initial life level
  -- @field #Box3 box bounding box of collision geometry
  
  --- Returns true if the object exists in the mission.
  -- @function [parent=#Object] isExist
  -- @param #Object self
  -- @return #boolean

  --- Destroys the object. No event is created.
  -- @function [parent=#Object] destroy
  -- @param #Object self
  
  --- Returns an enumerator of the category for the specific object. 
  -- The enumerator returned is dependent on the category of the object and how the function is called. 
  -- As of DCS 2.9.2 when this function is called on an Object, Unit, Weapon, or Airbase a 2nd value will be returned which details the object sub-category value.
  -- @function [parent=#Object] getCategory
  -- @param #Object self
  -- @return #Object.Category The object category (1=UNIT, 2=WEAPON, 3=STATIC, 4=BASE, 5=SCENERY, 6=CARGO)
  -- @return #number The subcategory of the passed object, e.g. Unit.Category if a unit object was passed.
  
  --- Returns type name of the Object.
  -- @function [parent=#Object] getTypeName
  -- @param #Object self
  -- @return #string 
  
  --- Returns object descriptor. Available for units, weapons, static objects, scenery objects and airbases.
  -- @function [parent=#Object] getDesc
  -- @param #Object self
  -- @return #Object.Desc
  
  --- Returns true if the object type has the given attribute.
  -- @function [parent=#Object] hasAttribute
  -- @param #Object self
  -- @param #AttributeName attributeName Attribute name to check.
  -- @return #boolean
  
  --- Returns the attributes of the object type.
  -- @function [parent=#Object] getAttributes
  -- @param #Object self
  -- @return #table Table with the attribute names as keys.

  --- Returns name of the object. This is the name that is assigned to the object in the Mission Editor.
  -- @function [parent=#Object] getName
  -- @param #Object self
  -- @return #string
  
  --- Returns object coordinates for current time.
  -- @function [parent=#Object] getPoint
  -- @param #Object self
  -- @return #Vec3 3D position vector with x,y,z components.
  
  --- Returns object position for current time. 
  -- @function [parent=#Object] getPosition
  -- @param #Object self
  -- @return #Position3
  
  --- Returns the object's velocity vector.
  -- @function [parent=#Object] getVelocity
  -- @param #Object self
  -- @return #Vec3 3D velocity vector.
  
  --- Returns true if the object is in air.
  -- @function [parent=#Object] inAir
  -- @param #Object self
  -- @return #boolean
  
  Object = {} --#Object

end -- Object

do -- CoalitionObject

  --- [DCS Class CoalitionObject](https://wiki.hoggitworld.com/view/DCS_Class_Coalition_Object)
  -- Note: Since DCS 2.9 there is no CoalitionObject class in DCS. Unit, Weapon, StaticObject and Airbase derive from Object and implement these functions themselves.
  -- @type CoalitionObject
  -- @extends #Object
  
  --- Returns coalition of the object.
  -- @function [parent=#CoalitionObject] getCoalition
  -- @param #CoalitionObject self
  -- @return #coalition.side
  
  --- Returns object country.
  -- @function [parent=#CoalitionObject] getCountry
  -- @param #CoalitionObject self
  -- @return #country.id

  CoalitionObject = {} --#CoalitionObject

end -- CoalitionObject


do -- Weapon

  --- [DCS Class Weapon](https://wiki.hoggitworld.com/view/DCS_Class_Weapon)
  -- @type Weapon
  -- @extends #CoalitionObject
  -- @field #Weapon.flag flag enum stores weapon flags. Some of them are combination of another flags.
  -- @field #Weapon.Category Category enum that stores weapon categories.
  -- @field #Weapon.GuidanceType GuidanceType enum that stores guidance methods. Available only for guided weapon (Weapon.Category.MISSILE and some Weapon.Category.BOMB).
  -- @field #Weapon.MissileCategory MissileCategory enum that stores missile category. Available only for missiles (Weapon.Category.MISSILE). 
  -- @field #Weapon.WarheadType WarheadType enum that stores warhead types.
  -- @field #Weapon.Desc Desc The descriptor of a weapon.

  --- enum stores weapon flags. Some of them are combination of another flags.
  -- @type Weapon.flag
  -- @field NoWeapon = 0
  -- @field LGB = 2
  -- @field TvGB = 4
  -- @field SNSGB = 8
  -- @field GuidedBomb = 14
  -- @field HEBomb = 16
  -- @field Penetrator = 32
  -- @field NapalmBomb = 64
  -- @field FAEBomb = 128
  -- @field ClusterBomb = 256
  -- @field Dispencer = 512
  -- @field CandleBomb = 1024
  -- @field LightRocket = 2048
  -- @field MarkerRocket = 4096
  -- @field CandleRocket = 8192
  -- @field HeavyRocket = 16384
  -- @field AnyRocket = 30720
  -- @field AntiRadarMissile = 32768
  -- @field AntiShipMissile = 65536
  -- @field AntiTankMissile = 131072
  -- @field FireAndForgetASM = 262144
  -- @field LaserASM = 524288
  -- @field TeleASM = 1048576
  -- @field GuidedASM = 1572864
  -- @field TacticASM = 1835008
  -- @field CruiseMissile = 2097152
  -- @field AnyASM = 4161536
  -- @field SRAAM = 4194304
  -- @field MRAAM = 8388608
  -- @field LRAAM = 16777216
  -- @field IR_AAM = 33554432
  -- @field AnyAutonomousMissile = 36012032
  -- @field SAR_AAM = 67108864
  -- @field AR_AAM = 134217728
  -- @field AnyAAM = 264241152
  -- @field AnyMissile = 268402688
  -- @field GUN_POD = 268435456
  -- @field BuiltInCannon = 536870912
  -- @field Cannons = 805306368
  -- @field AnyAAWeapon = 1069547520
  -- @field AntiRadarMissile2 = 1073741824
  -- @field ParachuteBomb = 2147483648
  -- @field AnyUnguidedBomb = 2147485680
  -- @field AnyBomb = 2147485694
  -- @field UnguidedWeapon = 2952822768
  -- @field AnyAGWeapon = 2956984318
  -- @field AnyTorpedo = 4294967296
  -- @field Torpedo = 4294967296
  -- @field Decoys = 8589934592
  -- @field SmokeShell = 17179869184
  -- @field IlluminationShell = 34359738368
  -- @field MarkerShell = 51539607552
  -- @field MarkerWeapon = 51539620864
  -- @field SubmunitionDispenserShell = 68719476736
  -- @field GuidedShell = 137438953472
  -- @field GuidedWeapon = 137707356174
  -- @field ConventionalShell = 206963736576
  -- @field ArmWeapon = 213674609662
  -- @field AnyShell = 258503344128
  -- @field AnyWeapon = 265214230526
  -- @field AllWeapon = -1

  --- Weapon.Category enum that stores weapon categories.
  -- @type Weapon.Category
  -- @field #number SHELL Shell = 0
  -- @field #number MISSILE Missile = 1
  -- @field #number ROCKET Rocket = 2
  -- @field #number BOMB Bomb = 3
  -- @field #number TORPEDO Torpedo = 4
  

  --- Weapon.GuidanceType enum that stores guidance methods. Available only for guided weapon (Weapon.Category.MISSILE and some Weapon.Category.BOMB). 
  -- @type Weapon.GuidanceType
  -- @field INS = 1
  -- @field IR = 2
  -- @field RADAR_ACTIVE = 3
  -- @field RADAR_SEMI_ACTIVE = 4
  -- @field RADAR_PASSIVE = 5
  -- @field TV = 6
  -- @field LASER = 7
  -- @field TELE = 8

  
  --- Weapon.MissileCategory enum that stores missile category. Available only for missiles (Weapon.Category.MISSILE). 
  -- @type Weapon.MissileCategory
  -- @field AAM = 1
  -- @field SAM = 2
  -- @field BM = 3
  -- @field ANTI_SHIP = 4
  -- @field CRUISE = 5
  -- @field OTHER = 6

  --- Weapon.WarheadType enum that stores warhead types. 
  -- @type Weapon.WarheadType
  -- @field AP = 0
  -- @field HE = 1
  -- @field SHAPED_EXPLOSIVE = 2
  
  --- Returns the unit that launched the weapon.
  -- @function [parent=#Weapon] getLauncher
  -- @param #Weapon self
  -- @return #Unit
  
  --- returns target of the guided weapon. Unguided weapons and guided weapon that is targeted at the point on the ground will return nil. 
  -- @function [parent=#Weapon] getTarget
  -- @param #Weapon self
  -- @return #Object
  
  --- returns weapon descriptor. Descriptor type depends on weapon category.  
  -- @function [parent=#Weapon] getDesc
  -- @param #Weapon self
  -- @return #Weapon.Desc

  --- Returns the category of the weapon as @{#Weapon.Category}.
  -- @function [parent=#Weapon] getCategoryEx
  -- @param #Weapon self
  -- @return #Weapon.Category



  -- Undocumented functions. They exist in DCS 2.9.33, but Eagle Dynamics has not documented them. Parameters and return values are unknown.

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Weapon] getForcesName
  -- @param #Weapon self

  Weapon = {} --#Weapon

end -- Weapon


do -- Airbase

  --- [DCS Class Airbase](https://wiki.hoggitworld.com/view/DCS_Class_Airbase)
  -- Represents airbases: airdromes, helipads and ships with flying decks or landing pads.  
  -- @type Airbase
  -- @extends #CoalitionObject
  -- @field #number ID Identifier of an airbase. It assigned to an airbase by the Mission Editor automatically. This identifier is used in AI tasks to refer an airbase that exists (spawned and not dead) or not. 
  -- @field #Airbase.Category Category enum contains identifiers of airbase categories. 
  -- @field #Airbase.Desc Desc Airbase descriptor. Airdromes are unique and their types are unique, but helipads and ships are not always unique and may have the same type. 
  
  --- Enum contains identifiers of airbase categories.
  -- @type Airbase.Category
  -- @field AIRDROME = 0
  -- @field HELIPAD = 1
  -- @field SHIP = 2
  
  --- Airbase descriptor. Airdromes are unique and their types are unique, but helipads and ships are not always unique and may have the same type. 
  -- @type Airbase.Desc
  -- @extends #Desc
  -- @field #Airbase.Category category Category of the airbase type.
  
  --- Returns airbase by its name. If no airbase found the function will return nil.
  -- @function [parent=#Airbase] getByName
  -- @param #string name
  -- @return #Airbase
  
  --- Returns airbase descriptor by type name. If no descriptor is found the function will return nil.
  -- @function [parent=#Airbase] getDescByName
  -- @param #TypeName typeName Airbase type name.
  -- @return #Airbase.Desc
  
  --- Returns Unit that is corresponded to the airbase. Works only for ships.
  -- @function [parent=#Airbase] getUnit
  -- @param self
  -- @return #Unit
  
  --- Returns identifier of the airbase.
  -- @function [parent=#Airbase] getID
  -- @param self
  -- @return #number Airbase ID.
  
  --- Returns the airbase's callsign - the localized string.
  -- @function [parent=#Airbase] getCallsign
  -- @param self
  -- @return #string
  
  --- Returns descriptor of the airbase. 
  -- @function [parent=#Airbase] getDesc
  -- @param self
  -- @return #Airbase.Desc

  --- Returns the warehouse object associated with the airbase object. Can then be used to call the warehouse class functions to modify the contents of the warehouse.
  -- @function [parent=#Airbase] getWarehouse
  -- @param self
  -- @return #Warehouse The DCS warehouse object of this airbase.

  --- Enables or disables the airbase and FARP auto capture game mechanic where ownership of a base can change based on the presence of ground forces or the 
  -- default setting assigned in the editor.
  -- @function [parent=#Airbase] autoCapture
  -- @param self
  -- @param #boolean setting `true` : enables autoCapture behavior, `false` : disables autoCapture behavior

  --- Returns the current autoCapture setting for the passed base.
  -- @function [parent=#Airbase] autoCaptureIsOn
  -- @param self
  -- @return #boolean `true` if autoCapture behavior is enabled and `false` otherwise.

  --- Changes the passed airbase object's coalition to the set value. Must be used with Airbase.autoCapture to disable auto capturing of the base, 
  -- otherwise the base can revert back to a different coalition depending on the situation and built in game capture rules.
  -- @function [parent=#Airbase] setCoalition
  -- @param self
  -- @param #number coa The new owner coalition: 0=neutral, 1=red, 2=blue.

  --- Returns the category of the airbase as @{#Airbase.Category}.
  -- @function [parent=#Airbase] getCategoryEx
  -- @param self
  -- @return #Airbase.Category

  --- Returns the parking spots of the airbase. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getParking).
  -- @function [parent=#Airbase] getParking
  -- @param self
  -- @param #boolean available (Optional) If true, only free parking spots are returned.
  -- @return #table Parking spots with the fields Term_Index, vTerminalPos, TO_AC, Term_Index_0, Term_Type and fDistToRW.

  --- Returns the runways of the airbase. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getRunways).
  -- @function [parent=#Airbase] getRunways
  -- @param self
  -- @return #table Runways with the fields course, Name, position, length and width.

  --- Returns the position of the ATC tower of the airbase.
  -- @function [parent=#Airbase] getDispatcherTowerPos
  -- @param self
  -- @return #Vec3 Position of the tower.

  --- Returns true if the ATC of the airbase is silent. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getRadioSilentMode).
  -- @function [parent=#Airbase] getRadioSilentMode
  -- @param self
  -- @return #boolean

  --- Switches the radio silent mode of the airbase ATC. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_setRadioSilentMode).
  -- @function [parent=#Airbase] setRadioSilentMode
  -- @param self
  -- @param #boolean silent If true, the ATC does not talk on the radio.

  -- Undocumented functions. They exist in DCS 2.9.33, but Eagle Dynamics has not documented them. Parameters and return values are unknown.

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Airbase] getCommunicator
  -- @param #Airbase self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Airbase] getForcesName
  -- @param #Airbase self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Airbase] getLife
  -- @param #Airbase self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Airbase] getNearest
  -- @param #Airbase self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Airbase] getWorldID
  -- @param #Airbase self

  Airbase = {} --#Airbase

end -- Airbase


do -- Warehouse

  --- [DCS Class Warehouse](https://wiki.hoggitworld.com/view/DCS_Class_Warehouse)
  -- The warehouse class gives control over warehouses that exist in airbase objects. These warehouses can limit the aircraft, munitions, and fuel available to coalition aircraft.
  -- @type Warehouse

  
  --- Get a warehouse by passing its name.
  -- @function [parent=#Warehouse] getByName
  -- @param #string Name Name of the warehouse.
  -- @return #Warehouse The warehouse object.

  --- Adds the passed amount of a given item to the warehouse.
  -- itemName is the typeName associated with the item: "weapons.missiles.AIM_54C_Mk47"
  -- A wsType table can also be used, however the last digit with wsTypes has been known to change. {4, 4, 7, 322}
  -- @function [parent=#Warehouse] addItem
  -- @param self
  -- @param #string itemName Name of the item.
  -- @param #number count Number of items to add.

  --- Returns the number of the passed type of item currently in a warehouse object.
  -- @function [parent=#Warehouse] getItemCount
  -- @param self
  -- @param #string itemName Name of the item.
  -- @return #number Number of items.

  --- Sets the passed amount of a given item to the warehouse.
  -- @function [parent=#Warehouse] setItem
  -- @param self
  -- @param #string itemName Name of the item.
  -- @param #number count Number of items.

  --- Removes the amount of the passed item from the warehouse.
  -- @function [parent=#Warehouse] removeItem
  -- @param self
  -- @param #string itemName Name of the item.
  -- @param #number count Number of items to be removed.

  --- Adds the passed amount of a liquid fuel into the warehouse inventory.
  -- @function [parent=#Warehouse] addLiquid
  -- @param self
  -- @param #number liquidType Type of liquid to add: 0=jetfuel, 1=aviation gasoline, 2=MW50, 3=Diesel.
  -- @param #number count Amount of liquid to add in kg.

  --- Returns the amount of the passed liquid type within a given warehouse.
  -- @function [parent=#Warehouse] getLiquidAmount
  -- @param self
  -- @param #number liquidType Type of liquid: 0=jetfuel, 1=aviation gasoline, 2=MW50, 3=Diesel.
  -- @return #number Amount of liquid in kg.

  --- Sets the passed amount of a liquid fuel into the warehouse inventory.
  -- @function [parent=#Warehouse] setLiquidAmount
  -- @param self
  -- @param #number liquidType Type of liquid: 0=jetfuel, 1=aviation gasoline, 2=MW50, 3=Diesel.
  -- @param #number count Amount of liquid in kg.

  --- Removes the set amount of liquid from the inventory in a warehouse.
  -- @function [parent=#Warehouse] removeLiquid
  -- @param self
  -- @param #number liquidType Type of liquid to remove: 0=jetfuel, 1=aviation gasoline, 2=MW50, 3=Diesel.
  -- @param #number count Amount of liquid to remove in kg.

  --- Returns the airbase object associated with the warehouse object.
  -- @function [parent=#Warehouse] getOwner
  -- @param self
  -- @return #Airbase The airbase object owning this warehouse.

  --- Returns the wsType of every object that exists in DCS. A wsType is a table consisting of 4 entries indexed numerically. 
  -- It can be used to broadly categorize object types. The table can be broken down as: {mainCategory, subCat1, subCat2, index}
  -- This is a static function: `Warehouse.getResourceMap()`.
  -- @function [parent=#Warehouse] getResourceMap
  -- @return #table wsType of every object that exists in DCS.

  --- Returns a full itemized list of everything currently in a warehouse. If a category is set to unlimited then the table will be returned empty.
  -- Aircraft and weapons are indexed by strings. Liquids are indexed by number.
  -- @function [parent=#Warehouse] getInventory
  -- @param self
  -- @param #string itemName Name of the item.
  -- @return #table Itemized list of everything currently in a warehouse


  -- Undocumented functions. They exist in DCS 2.9.33, but Eagle Dynamics has not documented them. Parameters and return values are unknown.

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Warehouse] getCargoAsWarehouse
  -- @param #Warehouse self

  Warehouse = {} --#Warehouse 

end

do -- Spot

  --- [DCS Class Spot](https://wiki.hoggitworld.com/view/DCS_Class_Spot)
  -- Represents a spot from laser or IR-pointer.
  -- @type Spot 
  -- @field #Spot.Category Category enum that stores spot categories. 
  
  --- Enum that stores spot categories. 
  -- @type Spot.Category
  -- @field #number INFRA_RED = 0
  -- @field #number LASER = 1

  
  --- Creates a laser ray emanating from the given object to a point in 3d space.
  -- @function [parent=#Spot] createLaser
  -- @param DCS#Object Source The source object of the laser.
  -- @param DCS#Vec3 LocalRef An optional 3D offset for the source.
  -- @param DCS#Vec3 Vec3 Target coordinate where the ray is pointing at.
  -- @param #number LaserCode Any 4 digit number between 1111 and 1788.
  -- @return #Spot

  --- Creates an infrared ray emanating from the given object to a point in 3d space. Can be seen with night vision goggles.
  -- @function [parent=#Spot] createInfraRed
  -- @param DCS#Object Source Source position of the IR ray.
  -- @param DCS#Vec3 LocalRef An optional 3D offset for the source.
  -- @param DCS#Vec3 Vec3 Target coordinate where the ray is pointing at.
  -- @return #Spot

  --- Returns a vec3 table of the x, y, and z coordinates for the position of the given object in 3D space. Coordinates are dependent on the position of the maps origin.
  -- @function [parent=#Spot] getPoint
  -- @param #Spot self
  -- @return DCS#Vec3 Point in 3D, where the beam is pointing at.
  
  --- Sets the destination point from which the source of the spot is drawn toward.
  -- @function [parent=#Spot] setPoint
  -- @param #Spot self
  -- @param DCS#Vec3 Vec3 Point in 3D, where the beam is pointing at.

  --- Returns the number that is used to define the laser code for which laser designation can track.
  -- @function [parent=#Spot] getCode
  -- @param #Spot self
  -- @return #number Code The laser code used.

  --- Sets the number that is used to define the laser code for which laser designation can track.
  -- @function [parent=#Spot] setCode
  -- @param #Spot self
  -- @param #number Code (Optional) The laser code. Default value is 1688.
  
  --- Destroys the spot.
  -- @function [parent=#Spot] destroy
  -- @param #Spot self

  --- Gets the category of the spot (laser or IR).
  -- @function [parent=#Spot] getCategory
  -- @param #Spot self
  -- @return #Spot.Category Category.

  --- Gets the category of the spot as @{#Spot.Category}.
  -- @function [parent=#Spot] getCategoryEx
  -- @param #Spot self
  -- @return #Spot.Category Category.

  Spot = {} --#Spot

end -- Spot

do -- Controller

  --- Controller is an object that performs A.I.-tasks. Other words controller is an instance of A.I.. Controller stores current main task, active enroute tasks and behavior options. Controller performs commands. Please, read DCS A-10C GUI Manual EN.pdf chapter "Task Planning for Unit Groups", page 91 to understand A.I. system of DCS:A-10C. 
  -- 
  -- This class has 2 types of functions:
  -- 
  -- * Tasks
  -- * Commands: Commands are instant actions those required zero time to perform. Commands may be used both for control unit/group behavior and control game mechanics.
  -- 
  -- @type Controller
  -- @field #Controller.Detection Detection Enum contains detection types.
  
  --- Enables and disables the controller.
  -- Note: Now it works only for ground / naval groups!
  -- @function [parent=#Controller] setOnOff
  -- @param self
  -- @param #boolean value Enable / Disable.
  
  -- Tasks
  
  --- Resets current task and then sets the task to the controller. Task is a table that contains task identifier and task parameters.
  -- @function [parent=#Controller] setTask
  -- @param self
  -- @param #Task task
  
  --- Resets current task of the controller.
  -- @function [parent=#Controller] resetTask 
  -- @param self
  
  --- Pushes the task to the front of the queue and makes the task active. Further call of function Controller.setTask() function will stop current task, clear the queue and set the new task active. If the task queue is empty the function will work like function Controller.setTask() function.
  -- @function [parent=#Controller] pushTask
  -- @param self
  -- @param #Task task
  
  --- Pops current (front) task from the queue and makes active next task in the queue (if exists). If no more tasks in the queue the function works like function Controller.resetTask() function. Does nothing if the queue is empty.
  -- @function [parent=#Controller] popTask
  -- @param self
  
  --- Sets the speed of the group. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_setSpeed).
  -- @function [parent=#Controller] setSpeed
  -- @param self
  -- @param #number speed Speed in m/s.
  -- @param #boolean keep (Optional) If true, the speed is kept for all following waypoints.

  --- Sets the altitude of an air group. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_setAltitude).
  -- @function [parent=#Controller] setAltitude
  -- @param self
  -- @param #number altitude Altitude in meters.
  -- @param #boolean keep (Optional) If true, the altitude is kept for all following waypoints.
  -- @param #string altType (Optional) "BARO" or "RADIO".

  --- Returns true if the controller has a task. 
  -- @function [parent=#Controller] hasTask
  -- @param self
  -- @return #boolean
  
  -- Commands
  
  --- Sets the command to perform by controller.
  -- @function [parent=#Controller] setCommand
  -- @param self
  -- @param #Command command Table that contains command identifier and command parameters. 
  
  
  -- Behaviours
  
  --- Sets the option to the controller.
  -- Option is a pair of identifier and value. Behavior options are global parameters those affect controller behavior in all tasks it performs.
  -- Option identifiers and values are stored in table AI.Option in subtables Air, Ground and Naval.
  -- 
  -- OptionId = @{#AI.Option.Air.id} or @{#AI.Option.Ground.id} or @{#AI.Option.Naval.id}
  -- OptionValue = AI.Option.Air.val[optionName] or AI.Option.Ground.val[optionName] or AI.Option.Naval.val[optionName]
  -- 
  -- @function [parent=#Controller] setOption
  -- @param self
  -- @param #OptionId optionId Option identifier. 
  -- @param #OptionValue optionValue Value of the option.
  
  
  -- Detection
  
  --- Enum containing detection types.
  -- @type Controller.Detection
  -- @field #number VISUAL Visual detection. Numeric value 1.
  -- @field #number OPTIC Optical detection. Numeric value 2.
  -- @field #number RADAR Radar detection. Numeric value 4.
  -- @field #number IRST Infra-red search and track detection. Numeric value 8.
  -- @field #number RWR Radar Warning Receiver detection. Numeric value 16.
  -- @field #number DLINK Data link detection. Numeric value 32.
  
  --- Detected target. 
  -- @type Controller.DetectedTarget
  -- @field DCS#Object object The target
  -- @field #boolean visible The target is visible
  -- @field #boolean type The target type is known
  -- @field #boolean distance Distance to the target is known
  
  
  --- Checks if the target is detected or not. If one or more detection method is specified the function will return true if the target is detected by at least one of these methods. If no detection methods are specified the function will return true if the target is detected by any method. 
  -- @function [parent=#Controller] isTargetDetected
  -- @param self
  -- @param #Object target Target to check.
  -- @param #Controller.Detection detection Controller.Detection detection1, Controller.Detection detection2, ... Controller.Detection detectionN 
  -- @return #boolean detected True if the target is detected. 
  -- @return #boolean visible Has effect only if detected is true. True if the target is visible now. 
  -- @return #boolean type Has effect only if detected is true. True if the target type is known.
  -- @return #boolean distance Has effect only if detected is true. True if the distance to the target is known.
  -- @return #ModelTime lastTime Has effect only if visible is false. Last time when target was seen. 
  -- @return #Vec3 lastPos Has effect only if visible is false. Last position of the target when it was seen. 
  -- @return #Vec3 lastVel Has effect only if visible is false. Last velocity of the target when it was seen. 
  
  
  --- Returns list of detected targets. If one or more detection method is specified the function will return targets which were detected by at least one of these methods. If no detection methods are specified the function will return targets which were detected by any method.
  -- @function [parent=#Controller] getDetectedTargets
  -- @param self
  -- @param #Controller.Detection detection Controller.Detection detection1, Controller.Detection detection2, ... Controller.Detection detectionN 
  -- @return #list<#Controller.DetectedTarget> array of DetectedTarget
  
  --- Know a target.
  -- @function [parent=#Controller] knowTarget
  -- @param self
  -- @param #Object object The target.
  -- @param #boolean type Target type is known.
  -- @param #boolean distance Distance to target is known.
  
  
  Controller = {} --#Controller

end -- Controller


do -- Unit

  --- Unit.
  -- @type Unit
  -- @extends #CoalitionObject
  -- @field #number ID Identifier of an unit. It assigned to an unit by the Mission Editor automatically. 
  -- @field #Unit.Category Category
  -- @field #Unit.RefuelingSystem RefuelingSystem
  -- @field #Unit.SensorType SensorType
  -- @field #Unit.OpticType OpticType
  -- @field #Unit.RadarType RadarType
  -- @field #Unit.Desc Desc
  -- @field #Unit.DescAircraft DescAircraft
  -- @field #Unit.DescAirplane DescAirplane
  -- @field #Unit.DescHelicopter DescHelicopter
  -- @field #Unit.DescVehicle DescVehicle
  -- @field #Unit.DescShip DescShip
  -- @field #Unit.AmmoItem AmmoItem
  -- @field #list<#Unit.AmmoItem> Ammo
  -- @field #Unit.Sensor Sensor
  -- @field #Unit.Optic Optic
  -- @field #Unit.Radar Radar
  -- @field #Unit.IRST IRST
  
  
  --- Enum that stores unit categories.
  -- @type Unit.Category
  -- @field AIRPLANE = 0
  -- @field HELICOPTER = 1
  -- @field GROUND_UNIT = 2
  -- @field SHIP = 3
  -- @field STRUCTURE = 4
  
  --- Enum that stores aircraft refueling system types.
  -- @type Unit.RefuelingSystem
  -- @field BOOM_AND_RECEPTACLE = 0 Tanker with a boom.
  -- @field PROBE_AND_DROGUE = 1 Tanker with a probe.
  
  --- Enum that stores sensor types.
  -- @type Unit.SensorType
  -- @field OPTIC = 0
  -- @field RADAR = 1
  -- @field IRST = 2
  -- @field RWR = 3
  
  --- Enum that stores types of optic sensors.
  -- @type Unit.OpticType
  -- @field TV = 0 TV-sensor
  -- @field LLTV = 1 Low-level TV-sensor
  -- @field IR = 2 Infra-Red optic sensor
  
  --- Enum that stores radar types.
  -- @type Unit.RadarType
  -- @field AS = 0 air search radar
  -- @field SS = 1 surface/land search radar
  
  
  --- A unit descriptor. 
  -- @type Unit.Desc
  -- @extends #Object.Desc
  -- @field #Unit.Category category Unit Category
  -- @field #Mass massEmpty mass of empty unit
  -- @field #number speedMax Distance / Time, maximal velocity
  
  --- An aircraft descriptor. 
  -- @type Unit.DescAircraft
  -- @extends #Unit.Desc
  -- @field #Mass fuelMassMax maximal inner fuel mass
  -- @field #Distance range Operational range
  -- @field #Distance Hmax Ceiling
  -- @field #number VyMax  #Distance / #Time, --maximal climb rate
  -- @field #number NyMin minimal safe acceleration
  -- @field #number NyMax maximal safe acceleration
  -- @field #Unit.RefuelingSystem tankerType refueling system type
  
  --- An airplane descriptor.
  -- @type Unit.DescAirplane 
  -- @extends #Unit.DescAircraft
  -- @field #number speedMax0 Distance / Time maximal TAS at ground level
  -- @field #number speedMax10K Distance / Time maximal TAS at altitude of 10 km
  
  --- A helicopter descriptor.
  -- @type Unit.DescHelicopter 
  -- @extends #Unit.DescAircraft
  -- @field #Distance HmaxStat static ceiling
  
  --- A vehicle descriptor.
  -- @type Unit.DescVehicle 
  -- @extends #Unit.Desc
  -- @field #Angle maxSlopeAngle maximal slope angle
  -- @field #boolean riverCrossing can the vehicle cross a rivers
  
  --- A ship descriptor.
  -- @type Unit.DescShip 
  -- @extends #Unit.Desc
   
  --- ammunition item: "type-count" pair.
  -- @type Unit.AmmoItem
  -- @field #Weapon.Desc desc ammunition descriptor
  -- @field #number count ammunition count
  
  --- A unit sensor.
  -- @type Unit.Sensor
  -- @field #TypeName typeName
  -- @field #Unit.SensorType type
  
  --- An optic sensor.
  -- @type Unit.Optic 
  -- @extends #Unit.Sensor
  -- @field #Unit.OpticType opticType
  
  --- A radar.
  -- @type  Unit.Radar 
  -- @extends #Unit.Sensor
  -- @field #Distance detectionDistanceRBM detection distance for RCS=1m^2 in real-beam mapping mode, nil if radar doesn't support surface/land search
  -- @field #Distance detectionDistanceHRM detection distance for RCS=1m^2 in high-resolution mapping mode, nil if radar has no HRM
  -- @field #Unit.Radar.detectionDistanceAir detectionDistanceAir detection distance for RCS=1m^2 airborne target, nil if radar doesn't support air search
  
  --- A radar.
  -- @type Unit.Radar.detectionDistanceAir 
  -- @field #Unit.Radar.detectionDistanceAir.upperHemisphere upperHemisphere
  -- @field #Unit.Radar.detectionDistanceAir.lowerHemisphere lowerHemisphere
  
  --- A radar.
  -- @type Unit.Radar.detectionDistanceAir.upperHemisphere
  -- @field #Distance headOn
  -- @field #Distance tailOn
  
  --- A radar.
  -- @type Unit.Radar.detectionDistanceAir.lowerHemisphere 
  -- @field #Distance headOn
  -- @field #Distance tailOn
  
  --- An IRST.
  --  @type Unit.IRST 
  --  @extends #Unit.Sensor
  --  @field #Distance detectionDistanceIdle detection of tail-on target with heat signature = 1 in upper hemisphere, engines are in idle
  --  @field #Distance detectionDistanceMaximal ..., engines are in maximal mode
  --  @field #Distance detectionDistanceAfterburner ..., engines are in afterburner mode
  
  --- An RWR.
  --  @type Unit.RWR 
  --  @extends #Unit.Sensor
  
  --- Table that stores all unit sensors, indexed by @{#Unit.SensorType}.
  -- @type Unit.Sensors
  -- @map <#number, #table>

  --- List of ammunition items.
  -- @type Unit.Ammo
  -- @list <#Unit.AmmoItem>
  
  
  --- Returns unit object by the name assigned to the unit in Mission Editor. If there is unit with such name or the unit is destroyed the function will return nil. The function provides access to non-activated units too. 
  -- @function [parent=#Unit] getByName
  -- @param #string name
  -- @return #Unit
  
  --- Returns the descriptor of a unit type. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getDescByName).
  -- @function [parent=#Unit] getDescByName
  -- @param #TypeName typeName Type name of the unit.
  -- @return #Unit.Desc Descriptor of the type.

  --- Returns if the unit is activated.
  -- @function [parent=#Unit] isActive
  -- @param #Unit self
  -- @return #boolean
  
  --- Returns name of the player that control the unit or nil if the unit is controlled by A.I.
  -- @function [parent=#Unit] getPlayerName
  -- @param #Unit self
  -- @return #string
  
  --- returns the unit's unique identifier.
  -- @function [parent=#Unit] getID
  -- @param #Unit self
  -- @return #number Unit ID.
  
  
  --- Returns the category of the unit as @{#Unit.Category}. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getCategoryEx).
  -- @function [parent=#Unit] getCategoryEx
  -- @param #Unit self
  -- @return #Unit.Category Category of the unit.

  --- Returns the runtime object ID of the unit. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getObjectID).
  -- @function [parent=#Unit] getObjectID
  -- @param #Unit self
  -- @return #number Object ID.

  --- Returns the unit's number in the group. The number is the same number the unit has in ME. It may not be changed during the mission. If any unit in the group is destroyed, the numbers of another units will not be changed.
  -- @function [parent=#Unit] getNumber
  -- @param #Unit self
  -- @return #number
  
  --- Returns controller of the unit if it exist and nil otherwise
  -- @function [parent=#Unit] getController
  -- @param #Unit self
  -- @return #Controller
  
  --- Returns the unit's group if it exist and nil otherwise
  -- @function [parent=#Unit] getGroup
  -- @param #Unit self
  -- @return #Group
  
  --- Returns the unit's callsign - the localized string.
  -- @function [parent=#Unit] getCallsign
  -- @param #Unit self
  -- @return #string
  
  --- Returns the unit's health. Dead units has health <= 1.0
  -- @function [parent=#Unit] getLife
  -- @param #Unit self
  -- @return #number
  
  --- returns the unit's initial health.
  -- @function [parent=#Unit] getLife0
  -- @param #Unit self
  -- @return #number
  
  --- Returns relative amount of fuel (from 0.0 to 1.0) the unit has in its internal tanks. If there are additional fuel tanks the value may be greater than 1.0.
  -- @function [parent=#Unit] getFuel
  -- @param #Unit self
  -- @return #number
  
  --- Returns the unit ammunition.
  -- @function [parent=#Unit] getAmmo
  -- @param #Unit self
  -- @return #Unit.Ammo

  --- Returns the number of infantry that can be embark onto the aircraft. Only returns a value if run on airplanes or helicopters. Returns nil if run on ground or ship units.
  -- @function [parent=#Unit] getDescentCapacity
  -- @param #Unit self
  -- @return #number Number of soldiers that embark.
  
  --- Returns the unit sensors. 
  -- @function [parent=#Unit] getSensors
  -- @param #Unit self
  -- @return #Unit.Sensors
  
  --- Returns true if the unit has specified types of sensors. This function is more preferable than Unit.getSensors() if you don't want to get information about all the unit's sensors, and just want to check if the unit has specified types of sensors.
  -- @function [parent=#Unit] hasSensors
  -- @param #Unit self
  -- @param #Unit.SensorType sensorType (= nil) Sensor type.
  -- @param ... Additional parameters.
  -- @return #boolean
  -- @usage
  -- If sensorType is Unit.SensorType.OPTIC, additional parameters are optic sensor types. Following example checks if the unit has LLTV or IR optics:
  -- unit:hasSensors(Unit.SensorType.OPTIC, Unit.OpticType.LLTV, Unit.OpticType.IR)
  -- If sensorType is Unit.SensorType.RADAR, additional parameters are radar types. Following example checks if the unit has air search radars:
  -- unit:hasSensors(Unit.SensorType.RADAR, Unit.RadarType.AS)
  -- If no additional parameters are specified the function returns true if the unit has at least one sensor of specified type.
  -- If sensor type is not specified the function returns true if the unit has at least one sensor of any type.
  -- 
  
  --- returns two values:
  -- First value indicates if at least one of the unit's radar(s) is on.
  -- Second value is the object of the radar's interest. Not nil only if at least one radar of the unit is tracking a target. 
  -- @function [parent=#Unit] getRadar
  -- @param #Unit self
  -- @return #boolean True if at least one radar of the unit is on.
  -- @return #Object The object tracked by the radar or nil.
  
  --- Returns unit descriptor. Descriptor type depends on unit category. 
  -- @function [parent=#Unit] getDesc
  -- @param #Unit self
  -- @return #Unit.Desc
  
  --- Returns the current value of an animation argument of the unit's 3D model, e.g. of the landing gear or a door. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getDrawArgumentValue).
  -- @function [parent=#Unit] getDrawArgumentValue
  -- @param #Unit self
  -- @param #number arg Number of the animation argument.
  -- @return #number Value of the argument, usually between -1 and 1.

  --- Returns the friendly cargo objects near a helicopter, sorted by distance. Returns nil for other units. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getNearestCargos).
  -- @function [parent=#Unit] getNearestCargos
  -- @param #Unit self
  -- @return #list<#StaticObject> Cargo objects.

  --- Switches the radar emissions of the unit on or off.
  -- @function [parent=#Unit] enableEmission
  -- @param #Unit self
  -- @param #boolean switch
  
  -- Undocumented functions. They exist in DCS 2.9.33, but Eagle Dynamics has not documented them. Parameters and return values are unknown.

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] LoadOnBoard
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] OldCarrierMenuShow
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] UnloadCargo
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] canShipLanding
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] checkOpenRamp
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] disembarking
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] getAirbase
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] getCargosOnBoard
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] getCommunicator
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] getDescentOnBoard
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] getForcesName
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] getFuelLowState
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] getNearestCargosForAircraft
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] getSeats
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] hasCarrier
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] isAlive
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] isBroken
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] isDead
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] isEffective
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] markDisembarkingTask
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] openRamp
  -- @param #Unit self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Unit] vtolableLA
  -- @param #Unit self

  Unit = {} --#Unit

end -- Unit


do -- Group

  --- Represents group of Units.
  -- @type Group
  -- @field #number ID Identifier of a group. It is assigned to a group by Mission Editor automatically. 
  -- @field #Group.Category Category Enum contains identifiers of group types. 
  
  --- Enum contains identifiers of group types.
  -- @type Group.Category
  -- @field AIRPLANE = 0
  -- @field HELICOPTER = 1
  -- @field GROUND = 2
  -- @field SHIP = 3
  -- @field TRAIN = 4
  
  -- Static Functions
  
  --- Returns group by the name assigned to the group in Mission Editor. 
  -- @function [parent=#Group] getByName
  -- @param #string name
  -- @return #Group
  
  -- Member Functions
  
  --- returns true if the group exist or false otherwise. 
  -- @function [parent=#Group] isExist
  -- @param #Group self 
  -- @return #boolean
  
  --- Destroys the group and all of its units.
  -- @function [parent=#Group] destroy
  -- @param #Group self 
  
  --- Returns category of the group.
  -- @function [parent=#Group] getCategory
  -- @param #Group self 
  -- @return #Group.Category
  
  --- Returns the coalition of the group.
  -- @function [parent=#Group] getCoalition
  -- @param #Group self 
  -- @return #coalition.side
  
  --- Returns the group's name. This is the same name assigned to the group in Mission Editor.
  -- @function [parent=#Group] getName
  -- @param #Group self 
  -- @return #string
  
  --- Returns the group identifier.
  -- @function [parent=#Group] getID
  -- @param #Group self 
  -- @return #number Group ID.
  
  --- Returns the unit with number unitNumber. If the unit is not exists the function will return nil.
  -- @function [parent=#Group] getUnit
  -- @param #Group self 
  -- @param #number unitNumber
  -- @return #Unit
  
  --- Returns current size of the group. If some of the units will be destroyed, As units are destroyed the size of the group will be changed.
  -- @function [parent=#Group] getSize
  -- @param #Group self 
  -- @return #number
  
  --- Returns initial size of the group. If some of the units will be destroyed, initial size of the group will not be changed; Initial size limits the unitNumber parameter for Group.getUnit() function.
  -- @function [parent=#Group] getInitialSize
  -- @param #Group self 
  -- @return #number
  
  --- Returns array of the units present in the group now. Destroyed units will not be enlisted at all.
  -- @function [parent=#Group] getUnits
  -- @param #Group self 
  -- @return #list<#Unit> array of Units
  
  --- Activates a late activated group.
  -- @function [parent=#Group] activate
  -- @param #Group self

  --- Returns the category of the group as @{#Group.Category}.
  -- @function [parent=#Group] getCategoryEx
  -- @param #Group self
  -- @return #Group.Category

  --- Returns controller of the group. 
  -- @function [parent=#Group] getController
  -- @param #Group self 
  -- @return #Controller
  
  --- Switches the radar emissions of all units of the group on or off.
  -- @function [parent=#Group] enableEmission
  -- @param #Group self
  -- @param #boolean switch
  
  -- Undocumented functions. They exist in DCS 2.9.33, but Eagle Dynamics has not documented them. Parameters and return values are unknown.

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Group] embarking
  -- @param #Group self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#Group] markGroup
  -- @param #Group self

  Group = {} --#Group

end -- Group

do -- StaticObject

  --- Represents a static object.
  -- @type StaticObject
  -- @extends #CoalitionObject

  --- Returns the static object.
  -- @function [parent=#StaticObject] getByName
  -- @param #string name Name of the static object.
  -- @return #StaticObject

  --- Returns the descriptor of a static object type.
  -- @function [parent=#StaticObject] getDescByName
  -- @param #TypeName typeName Type name.
  -- @return #Object.Desc

  --- Returns the ID of the static object.
  -- @function [parent=#StaticObject] getID
  -- @param #StaticObject self
  -- @return #number

  --- Returns the current life of the static object.
  -- @function [parent=#StaticObject] getLife
  -- @param #StaticObject self
  -- @return #number

  --- Returns the current value of an animation argument of the 3D model. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getDrawArgumentValue).
  -- @function [parent=#StaticObject] getDrawArgumentValue
  -- @param #StaticObject self
  -- @param #number arg Number of the animation argument.
  -- @return #number Value of the argument.

  --- Returns the display name of a cargo object. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getCargoDisplayName).
  -- @function [parent=#StaticObject] getCargoDisplayName
  -- @param #StaticObject self
  -- @return #string

  --- Returns the mass of a cargo object in kg. See [hoggit](https://wiki.hoggitworld.com/view/DCS_func_getCargoWeight).
  -- @function [parent=#StaticObject] getCargoWeight
  -- @param #StaticObject self
  -- @return #number

  -- Undocumented functions. They exist in DCS 2.9.33, but Eagle Dynamics has not documented them. Parameters and return values are unknown.

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#StaticObject] chooseCargo
  -- @param #StaticObject self

  --- Undocumented. This function exists in DCS 2.9.33, but its parameters and return values are not documented.
  -- @function [parent=#StaticObject] getForcesName
  -- @param #StaticObject self

  StaticObject = {} --#StaticObject

end

do -- SceneryObject

  --- [DCS Class SceneryObject](https://wiki.hoggitworld.com/view/DCS_Class_Scenery_Object)
  -- Represents a map object like a building or a bridge.
  -- @type SceneryObject
  -- @extends #Object

  --- Returns the descriptor of the scenery object.
  -- @function [parent=#SceneryObject] getDesc
  -- @param #SceneryObject self
  -- @return #Object.Desc

  --- Returns the descriptor of a scenery object type.
  -- @function [parent=#SceneryObject] getDescByName
  -- @param #TypeName typeName Type name.
  -- @return #Object.Desc

  --- Returns the current life of the scenery object.
  -- @function [parent=#SceneryObject] getLife
  -- @param #SceneryObject self
  -- @return #number

  SceneryObject = {} --#SceneryObject

end -- SceneryObject

do --Event

  --- Event structure. Note that present fields depend on type of event.
  -- @type Event
  -- @field #number id Event ID.
  -- @field #number time Mission time in seconds.
  -- @field DCS#Object initiator Object initiating the event, e.g. a unit, a static object, a weapon or a scenery object.
  -- @field DCS#Object target Target object.
  -- @field DCS#Airbase place Airbase.
  -- @field #number subPlace Subplace. Unknown and often just 0.
  -- @field #Weapon weapon Weapon object.
  -- @field #string weapon_name Weapon name.
  -- @field #number idx Mark ID.
  -- @field #number coalition Coalition ID.
  -- @field #number groupID Group ID, *e.g.* of group that added mark point.
  -- @field #string text Text, *e.g.* of mark point.
  -- @field DCS#Vec3 pos Position vector, *e.g.* of mark point.
  -- @field #string comment Comment, *e.g.* LSO score.

  Event={} --#Event

end

do -- AI

  --- [https://wiki.hoggitworld.com/view/DCS_enum_AI](https://wiki.hoggitworld.com/view/DCS_enum_AI)
  -- @type AI
  -- @field #AI.Skill Skill
  -- @field #AI.Task Task
  -- @field #AI.Option Option
  
  --- [https://wiki.hoggitworld.com/view/DCS_enum_AI](https://wiki.hoggitworld.com/view/DCS_enum_AI)
  -- @type AI.Skill
  -- @field AVERAGE = "Average"
  -- @field GOOD = "Good"
  -- @field HIGH = "High"
  -- @field EXCELLENT = "Excellent"
  -- @field PLAYER = "Player"
  -- @field CLIENT = "Client"
  
  --- [https://wiki.hoggitworld.com/view/DCS_enum_AI](https://wiki.hoggitworld.com/view/DCS_enum_AI)
  -- @type AI.Task
  -- @field #AI.Task.WeaponExpend WeaponExpend
  -- @field #AI.Task.OrbitPattern OrbitPattern
  -- @field #AI.Task.Designation Designation
  -- @field #AI.Task.WaypointType WaypointType
  -- @field #AI.Task.TurnMethod TurnMethod
  -- @field #AI.Task.AltitudeType AltitudeType
  -- @field #AI.Task.VehicleFormation VehicleFormation
  
  --- [https://wiki.hoggitworld.com/view/DCS_enum_AI](https://wiki.hoggitworld.com/view/DCS_enum_AI)
  -- @type AI.Task.WeaponExpend
  -- @field ONE = "One"
  -- @field TWO = "Two"
  -- @field FOUR = "Four"
  -- @field QUARTER = "Quarter"
  -- @field HALF = "Half"
  -- @field ALL = "All"
  
  --- [https://wiki.hoggitworld.com/view/DCS_enum_AI](https://wiki.hoggitworld.com/view/DCS_enum_AI)
  -- @type AI.Task.OrbitPattern
  -- @field CIRCLE = "Circle"
  -- @field RACE_TRACK = "Race-Track"
  
  --- [https://wiki.hoggitworld.com/view/DCS_enum_AI](https://wiki.hoggitworld.com/view/DCS_enum_AI)
  -- @type AI.Task.Designation
  -- @field NO = "No"
  -- @field AUTO = "Auto"
  -- @field WP = "WP"
  -- @field IR_POINTER = "IR-Pointer"
  -- @field LASER = "Laser"
  
  ---
  -- @type AI.Task.WaypointType
  -- @field TAKEOFF = "TakeOff"
  -- @field TAKEOFF_PARKING = "TakeOffParking"
  -- @field TURNING_POINT = "Turning Point"
  -- @field TAKEOFF_PARKING_HOT = "TakeOffParkingHot"
  -- @field LAND = "Land"
  
  ---
  -- @type AI.Task.TurnMethod
  -- @field FLY_OVER_POINT = "Fly Over Point"
  -- @field FIN_POINT = "Fin Point"
  
  ---
  -- @type AI.Task.AltitudeType
  -- @field BARO = "BARO"
  -- @field RADIO = "RADIO"
  
  ---
  -- @type AI.Task.VehicleFormation
  -- @field OFF_ROAD = "Off Road"
  -- @field ON_ROAD = "On Road"
  -- @field RANK = "Rank"
  -- @field CONE = "Cone"
  -- @field DIAMOND = "Diamond"
  -- @field VEE = "Vee"
  -- @field ECHELON_LEFT = "EchelonL"
  -- @field ECHELON_RIGHT = "EchelonR"
  
  ---
  -- @type AI.Option
  -- @field #AI.Option.Air                          Air
  -- @field #AI.Option.Ground                       Ground
  -- @field #AI.Option.Naval                        Naval
  
  ---
  -- @type AI.Option.Air
  -- @field #AI.Option.Air.id                       id
  -- @field #AI.Option.Air.val                      val
  
  ---
  -- @type AI.Option.Ground
  -- @field #AI.Option.Ground.id                    id
  -- @field #AI.Option.Ground.val                   val
  -- @field #AI.Option.Ground.mid                   mid
  -- @field #AI.Option.Ground.mval                  mval
  
  ---
  -- @type AI.Option.Naval
  -- @field #AI.Option.Naval.id                     id
  -- @field #AI.Option.Naval.val                    val
 
  ---
  -- @type AI.Option.Air.id
  -- @field NO_OPTION = -1
  -- @field ROE = 0
  -- @field REACTION_ON_THREAT = 1
  -- @field RADAR_USING = 3
  -- @field FLARE_USING = 4
  -- @field FORMATION = 5
  -- @field RTB_ON_BINGO = 6
  -- @field SILENCE = 7
  -- @field RTB_ON_OUT_OF_AMMO = 10
  -- @field ECM_USING = 13
  -- @field PROHIBIT_AA = 14
  -- @field PROHIBIT_JETT = 15
  -- @field PROHIBIT_AB = 16
  -- @field PROHIBIT_AG = 17
  -- @field MISSILE_ATTACK = 18
  -- @field PROHIBIT_WP_PASS_REPORT = 19
  -- @field OPTION_RADIO_USAGE_CONTACT = 21
  -- @field OPTION_RADIO_USAGE_ENGAGE = 22
  -- @field OPTION_RADIO_USAGE_KILL = 23
  -- @field JETT_TANKS_IF_EMPTY = 25
  -- @field FORCED_ATTACK = 26
  -- @field PREFER_VERTICAL = 32
  -- @field ALLOW_FORMATION_SIDE_SWAP = 35
  -- @field LANDING_OPTIONS = 36
  -- @field ALLOW_LINE_UP_RW = 37
  -- @field DISENGAGE_AND_RTB = 38

  ---
  -- @type AI.Option.Air.val
  -- @field #AI.Option.Air.val.ROE ROE
  -- @field #AI.Option.Air.val.REACTION_ON_THREAT REACTION_ON_THREAT
  -- @field #AI.Option.Air.val.RADAR_USING RADAR_USING
  -- @field #AI.Option.Air.val.FLARE_USING FLARE_USING
  -- @field #AI.Option.Air.val.ECM_USING ECM_USING
  -- @field #AI.Option.Air.val.MISSILE_ATTACK MISSILE_ATTACK
  
  ---
  -- @type AI.Option.Air.val.ROE
  -- @field WEAPON_FREE = 0
  -- @field OPEN_FIRE_WEAPON_FREE = 1
  -- @field OPEN_FIRE = 2
  -- @field RETURN_FIRE = 3
  -- @field WEAPON_HOLD = 4
  
  --- 
  -- @type AI.Option.Air.val.REACTION_ON_THREAT
  -- @field NO_REACTION = 0
  -- @field PASSIVE_DEFENCE = 1
  -- @field EVADE_FIRE = 2
  -- @field BYPASS_AND_ESCAPE = 3
  -- @field ALLOW_ABORT_MISSION = 4
  
  ---
  -- @type AI.Option.Air.val.RADAR_USING
  -- @field NEVER = 0
  -- @field FOR_ATTACK_ONLY = 1
  -- @field FOR_SEARCH_IF_REQUIRED = 2
  -- @field FOR_CONTINUOUS_SEARCH = 3
  
  ---
  -- @type AI.Option.Air.val.FLARE_USING
  -- @field NEVER = 0
  -- @field AGAINST_FIRED_MISSILE = 1
  -- @field WHEN_FLYING_IN_SAM_WEZ = 2
  -- @field WHEN_FLYING_NEAR_ENEMIES = 3
  
  ---
  -- @type AI.Option.Air.val.ECM_USING
  -- @field NEVER_USE = 0
  -- @field USE_IF_ONLY_LOCK_BY_RADAR = 1
  -- @field USE_IF_DETECTED_LOCK_BY_RADAR = 2
  -- @field ALWAYS_USE = 3
  
  ---
  -- @type AI.Option.Air.val.MISSILE_ATTACK
  -- @field MAX_RANGE = 0
  -- @field NEZ_RANGE = 1
  -- @field HALF_WAY_RMAX_NEZ = 2
  -- @field TARGET_THREAT_EST = 3
  -- @field RANDOM_RANGE = 4

  ---
  -- @type AI.Option.Ground.id
  -- @field NO_OPTION = -1
  -- @field ROE = 0 @{#AI.Option.Ground.val.ROE}
  -- @field FORMATION = 5
  -- @field DISPERSE_ON_ATTACK = 8 true or false
  -- @field ALARM_STATE = 9 @{#AI.Option.Ground.val.ALARM_STATE}
  -- @field ENGAGE_AIR_WEAPONS = 20
  -- @field AC_ENGAGEMENT_RANGE_RESTRICTION = 24
  -- @field EVASION_OF_ARM = 31
  
  ---
  -- @type AI.Option.Ground.mid -- Moose added
  -- @field RESTRICT_AAA_MIN        27
  -- @field RESTRICT_AAA_MAX        29
  -- @field RESTRICT_TARGETS @{#AI.Option.Ground.mval.ENGAGE_TARGETS}  28
  
  ---
  -- @type AI.Option.Ground.val
  -- @field #AI.Option.Ground.val.ROE               ROE
  -- @field #AI.Option.Ground.val.ALARM_STATE       ALARM_STATE
  -- @field #AI.Option.Ground.val.ENGAGE_TARGETS    RESTRICT_TARGETS
  
  ---
  -- @type AI.Option.Ground.val.ROE
  -- @field OPEN_FIRE = 2
  -- @field RETURN_FIRE = 3
  -- @field WEAPON_HOLD = 4
  
  ---
  -- @type AI.Option.Ground.mval -- Moose added
  -- @field #AI.Option.Ground.mval.ENGAGE_TARGETS   ENGAGE_TARGETS
  
  ---
  -- @type AI.Option.Ground.mval.ENGAGE_TARGETS -- Moose added
  -- @field ANY_TARGET -- 0
  -- @field AIR_UNITS_ONLY -- 1
  -- @field GROUND_UNITS_ONLY -- 2
  
  ---
  -- @type AI.Option.Ground.val.ALARM_STATE
  -- @field AUTO = 0
  -- @field GREEN = 1
  -- @field RED = 2
  
  ---
  -- @type AI.Option.Naval.id
  -- @field NO_OPTION = -1
  -- @field ROE = 0
  
  ---
  -- @type AI.Option.Naval.val
  -- @field #AI.Option.Naval.val.ROE ROE
  
  ---
  -- @type AI.Option.Naval.val.ROE
  -- @field OPEN_FIRE = 2
  -- @field RETURN_FIRE = 3
  -- @field WEAPON_HOLD = 4
  
  AI = {} --#AI

end -- AI
