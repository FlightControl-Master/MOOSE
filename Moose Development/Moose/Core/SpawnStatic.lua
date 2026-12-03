--- **Core** - Spawn statics.
--
-- ===
--
-- ## Features:
--
--   * Spawn new statics from a static already defined in the mission editor.
--   * Spawn new statics from a given template.
--   * Spawn new statics from a given type.
--   * Spawn with a custom heading and location.
--   * Spawn within a zone.
--   * Spawn statics linked to units, e.g. on aircraft carriers.
--   * Spawn cargo statics with resources such as weapons and fuel.
--   * Spawn FARPs.
--
-- ===
--
-- # Demo Missions
--
-- ## [SPAWNSTATIC Demo Missions](https://github.com/FlightControl-Master/MOOSE_Demos/tree/master/Core/SpawnStatic)
--
--
-- ===
--
-- # YouTube Channel
--
-- ## No videos yet!
--
-- ===
--
-- ### Author: **FlightControl**
-- ### Contributions: **funkyfranky**
--
-- ===
--
-- @module Core.SpawnStatic
-- @image Core_Spawnstatic.JPG

--- @type SPAWNSTATIC
-- @field #string SpawnTemplatePrefix Prefix used to generate automatic static names.
-- @field #number CountryID Country ID.
-- @field #number CoalitionID Coalition ID.
-- @field #number CategoryID Category ID.
-- @field #number SpawnIndex Running number increased with each new Spawn.
-- @field Wrapper.Unit#UNIT InitLinkUnit The unit the static is linked to.
-- @field #number InitOffsetX Link offset X coordinate.
-- @field #number InitOffsetY Link offset Y coordinate.
-- @field #number InitOffsetAngle Link offset angle in degrees.
-- @field #number InitStaticHeading Heading of the static.
-- @field #string InitStaticLivery Livery for aircraft.
-- @field #string InitStaticShape Shape of the static.
-- @field #string InitStaticType Type of the static.
-- @field #string InitStaticCategory Category of the static.
-- @field Core.Point#COORDINATE InitStaticCoordinate Coordinate where to spawn the static.
-- @field #boolean InitStaticDead Set static to be dead if true.
-- @field #boolean InitStaticCargo If true, static can act as cargo.
-- @field #number InitStaticCargoMass Mass of cargo in kg.
-- @field #SPAWNSTATIC.TemplateData TemplateStaticUnit Unit template used for spawning. Init values are written into it at each spawn.
-- @field #boolean InitFarp If true, the static is spawned as FARP.
-- @field #boolean SpawnHiddenOnMap If set, the static is hidden (`true`) or shown (`false`) on the map.
-- @field #boolean SpawnHiddenOnMFD If true, the static is hidden on MFDs.
-- @field #boolean SpawnHiddenOnPlanner If true, the static is hidden in the planner.
-- @field #function SpawnFunctionHook Callback called after each successful spawn.
-- @field #boolean ValidateAndRepositionStatic If true, the spawn position is moved to a clear ground location.
-- @extends Core.Base#BASE


--- Allows to spawn dynamically new @{Wrapper.Static}s into your mission.
--
-- Through creating a copy of an existing static object template as defined in the Mission Editor (ME), SPAWNSTATIC can retrieve the properties of the defined static object template (like type, category etc),
-- and "copy" these properties to create a new static object and place it at the desired coordinate.
--
-- An explicit `NewName` applies to a single spawn. Otherwise each SPAWNSTATIC instance appends its own counter to the prefix, as in `Tent#00001`.
-- The prefix defaults to the template name or to the static type when using @{#SPAWNSTATIC.NewFromType}(). Use @{#SPAWNSTATIC.InitNamePrefix}() to set it.
--
-- DCS replaces an existing static when a new one is spawned with the same name. @{Wrapper.Static#STATIC.SpawnAt}() uses this to respawn a static at a new position.
--
-- # SPAWNSTATIC Constructors
--
-- Firstly, we need to create a SPAWNSTATIC object that will be used to spawn new statics into the mission. There are three ways to do this.
--
-- ## Use another Static
--
-- A new SPAWNSTATIC object can be created using another static by the @{#SPAWNSTATIC.NewFromStatic}() function. All parameters such as position, heading, country will be initialized
-- from the template of the static. This works for statics placed in the ME and for statics spawned by SPAWNSTATIC, because their templates are registered as well.
--
-- ## From a Template
--
-- A SPAWNSTATIC object can also be created from a template table using the @{#SPAWNSTATIC.NewFromTemplate}(SpawnTemplate, CountryID) function. All parameters are taken from the template.
-- The template is a static unit template (see @{#SPAWNSTATIC.TemplateData}) with at least the fields `name`, `type` and `category`.
--
-- ## From a Type
--
-- A very basic method is to create a SPAWNSTATIC object by just giving the type of the static. All parameters must be initialized from the InitXYZ functions described below. Otherwise default values
-- are used. If no spawn coordinate is given, the static will be created at the origin of the map with heading 0.
--
-- # Setting Parameters
--
-- Parameters such as the spawn position, heading, country etc. can be set via :Init*XYZ* functions. Note that these functions must be given before the actual spawn command!
-- The values stay set and apply to all later spawns of the same SPAWNSTATIC object.
--
--   * @{#SPAWNSTATIC.InitCoordinate}(Coordinate) sets the default spawn position.
--   * @{#SPAWNSTATIC.InitHeading}(Heading) sets the orientation of the static.
--   * @{#SPAWNSTATIC.InitLivery}(LiveryName) sets the livery of the static. Not all statics support this.
--   * @{#SPAWNSTATIC.InitType}(StaticType) sets the type of the static.
--   * @{#SPAWNSTATIC.InitShape}(StaticShape) sets the shape of the static. Not all statics have this parameter.
--   * @{#SPAWNSTATIC.InitNamePrefix}(NamePrefix) sets the name prefix of the spawned statics.
--   * @{#SPAWNSTATIC.InitCountry}(CountryID) sets the country and therefore the coalition of the spawned statics.
--   * @{#SPAWNSTATIC.InitLinkToUnit}(Unit, OffsetX, OffsetY, OffsetAngle) links the static to a unit, e.g. to an aircraft carrier.
--   * @{#SPAWNSTATIC.InitDead}(IsDead) spawns the static as dead (destroyed).
--   * @{#SPAWNSTATIC.InitHiddenOnMap}(OnOff), @{#SPAWNSTATIC.InitHiddenOnMFD}() and @{#SPAWNSTATIC.InitHiddenOnPlanner}() hide the static on the map, on MFDs or in the planner.
--   * @{#SPAWNSTATIC.InitFARP}(CallsignID, Frequency, Modulation, DynamicSpawns, DynamicHotStarts) spawns the static as FARP with the given callsign and radio.
--   * @{#SPAWNSTATIC.InitValidateAndRepositionStatic}(OnOff, MaxRadius) moves the spawn position to a clear ground location nearby if necessary.
--   * @{#SPAWNSTATIC.OnSpawnStatic}(SpawnCallBackFunction, ...) calls a function after each successful spawn.
--
-- ## Cargo
--
--   * @{#SPAWNSTATIC.InitCargo}(IsCargo) makes the static a cargo that can be sling loaded.
--   * @{#SPAWNSTATIC.InitCargoMass}(Mass) sets the cargo mass in kg.
--   * @{#SPAWNSTATIC.AddCargoResource}(Type, Name, Amount, CombinedWeight) adds weapons, liquids or aircraft to the cargo payload.
--   * @{#SPAWNSTATIC.ResetCargoResources}() clears the cargo payload, e.g. when the template already contains resources.
--
-- # Spawning the Statics
--
-- The spawn methods accept an optional heading in degrees and an optional name. A supplied heading remains configured for later spawns.
-- When no heading has been configured, spawning uses the template heading.
--
--   * @{#SPAWNSTATIC.Spawn}(Heading, NewName) spawns the static using the configured position or the template position.
--   * @{#SPAWNSTATIC.SpawnFromCoordinate}(Coordinate, Heading, NewName) spawns the static at the supplied coordinate and stores that position for later spawns.
--   * @{#SPAWNSTATIC.SpawnFromPointVec2}(PointVec2, Heading, NewName) uses the horizontal position and sets the altitude to terrain height.
--   * @{#SPAWNSTATIC.SpawnFromZone}(Zone, Heading, NewName) spawns the static at the center of a @{Core.Zone}.
--
-- All spawn methods return the @{Wrapper.Static#STATIC} object, or `nil` if DCS did not spawn the static. In this case, an error is written to the log.
--
-- Each SPAWNSTATIC object counts its automatic names itself. Two SPAWNSTATIC objects with the same prefix both create `Prefix#00001`, so the second static
-- replaces the first one. Use @{#SPAWNSTATIC.InitNamePrefix}() to give each object its own prefix, or create the SPAWNSTATIC object once and reuse it.
--
-- # Examples
--
-- ## Copy a static from the mission editor
--
--     local spawner = SPAWNSTATIC:NewFromStatic("Tent ME")
--     local tent = spawner:SpawnFromZone(ZONE:FindByName("Camp"), 90)  -- Name "Tent ME#00001".
--
-- ## Spawn a static by type at a coordinate
--
--     local spawner = SPAWNSTATIC:NewFromType("Hangar A", "Fortifications", country.id.USA):InitNamePrefix("Hangar")
--     local hangar = spawner:SpawnFromCoordinate(coordinate, 270)     -- Name "Hangar#00001".
--
-- ## Spawn a cargo with resources
--
--     local spawner = SPAWNSTATIC:NewFromType("ammo_cargo", "Cargos", country.id.USA)
--     spawner:AddCargoResource(STORAGE.Type.WEAPONS, ENUMS.Storage.weapons.bombs.Mk_82, 10)
--     spawner:AddCargoResource(STORAGE.Type.LIQUIDS, STORAGE.LiquidName.JETFUEL, 2, 2500)
--     local cargo = spawner:SpawnFromCoordinate(coordinate, 0, "Ammo Cargo 1")
--
-- ## Spawn a FARP
--
--     local spawner = SPAWNSTATIC:NewFromType("FARP", "Heliports", country.id.USA):InitFARP(2, 129.5, radio.modulation.AM)
--     local farp = spawner:SpawnFromCoordinate(coordinate, 0, "FARP North")
--
-- ## Place a static on a carrier deck
--
--     local carrier = UNIT:FindByName("CVN-75")
--     local spawner = SPAWNSTATIC:NewFromType("FA-18C_hornet", "Planes", country.id.USA):InitLinkToUnit(carrier, -50, 20, 90)
--     spawner:Spawn(0, "Deck Hornet 1")
--
-- @field #SPAWNSTATIC SPAWNSTATIC
--
SPAWNSTATIC = {
  ClassName  = "SPAWNSTATIC",
  SpawnIndex = 0,
}

--- Static template table data.
-- @type SPAWNSTATIC.TemplateData
-- @field #string name Name of the static.
-- @field #string type Type of the static.
-- @field #string category Category of the static.
-- @field #string shape_name (Optional) Shape of the static.
-- @field #number x X-coordinate of the static in meters.
-- @field #number y Y-coordinate of the static in meters (the z-coordinate of a Vec3).
-- @field #number alt (Optional) Altitude in meters.
-- @field #number heading Heading in rad.
-- @field #boolean dead Static is dead if true.
-- @field #string livery_id Livery name.
-- @field #number unitId Unit ID.
-- @field #number groupId Group ID.
-- @field #number linkUnit (Optional) ID of the unit the static is linked to.
-- @field #boolean linkOffset (Optional) If true, `offsets` are used relative to the linked unit.
-- @field #table offsets Offset parameters when linked to a unit: `x` and `y` in meters, `angle` in rad.
-- @field #number mass Cargo mass in kg.
-- @field #boolean canCargo Static can be a cargo.
-- @field #table resourcePayload (Optional) Cargo resources: `weapons`, `aircrafts` and the liquids `jet_fuel`, `gasoline`, `methanol_mixture` and `diesel`.
-- @field #boolean hidden (Optional) If true, the static is hidden on the map.
-- @field #boolean hiddenOnMFD (Optional) If true, the static is hidden on MFDs.
-- @field #boolean hiddenOnPlanner (Optional) If true, the static is hidden in the planner.

--- Creates the main object to spawn a @{Wrapper.Static} defined in the mission editor (ME).
-- Statics spawned by SPAWNSTATIC can be used as well. Raises a Lua error if no static template with this name exists.
-- @param #SPAWNSTATIC self
-- @param #string SpawnTemplateName Name of the static object in the ME. Each new static will have the name starting with this prefix.
-- @param DCS#country.id SpawnCountryID (Optional) The ID of the country. Default is the country of the template.
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:NewFromStatic(SpawnTemplateName, SpawnCountryID)

  local self = BASE:Inherit( self, BASE:New() ) -- #SPAWNSTATIC

  local TemplateStatic, CoalitionID, CategoryID, CountryID = _DATABASE:GetStaticGroupTemplate(SpawnTemplateName)

  if TemplateStatic then
    self.SpawnTemplatePrefix = SpawnTemplateName
    self.TemplateStaticUnit  = UTILS.DeepCopy(TemplateStatic.units[1])
    self.CountryID           = SpawnCountryID or CountryID
    self.CategoryID          = CategoryID
    self.CoalitionID         = CoalitionID
    self.SpawnIndex          = 0
    self.StaticCopyFrom      = SpawnTemplateName
  else
    error( "SPAWNSTATIC:New: There is no static declared in the mission editor with SpawnTemplatePrefix = '" .. tostring(SpawnTemplateName) .. "'" )
  end

  self:SetEventPriority( 5 )

  return self
end

--- Creates the main object to spawn a @{Wrapper.Static} given a template table.
-- @param #SPAWNSTATIC self
-- @param #SPAWNSTATIC.TemplateData SpawnTemplate Static unit template used for spawning. It needs at least `name`, `type` and `category`. The `name` is used as name prefix. The table is copied.
-- @param DCS#country.id CountryID (Optional) The ID of the country. Default `country.id.USA`.
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:NewFromTemplate(SpawnTemplate, CountryID)

  local self = BASE:Inherit( self, BASE:New() ) -- #SPAWNSTATIC

  self.TemplateStaticUnit  = UTILS.DeepCopy(SpawnTemplate)
  self.SpawnTemplatePrefix = SpawnTemplate.name
  self.CountryID           = CountryID or country.id.USA

  return self
end

--- Creates the main object to spawn a @{Wrapper.Static} from a given type.
-- NOTE that you have to init many other parameters as spawn coordinate etc. Without them, the static is spawned at the origin of the map with heading 0.
-- The type is used as name prefix.
-- @param #SPAWNSTATIC self
-- @param #string StaticType Type of the static, e.g. "Hangar A".
-- @param #string StaticCategory Category of the static, e.g. "Fortifications", "Cargos", "Heliports" or "Planes".
-- @param DCS#country.id CountryID (Optional) The ID of the country. Default `country.id.USA`.
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:NewFromType(StaticType, StaticCategory, CountryID)

  local self = BASE:Inherit( self, BASE:New() ) -- #SPAWNSTATIC

  self.InitStaticType=StaticType
  self.InitStaticCategory=StaticCategory
  self.CountryID=CountryID or country.id.USA
  self.SpawnTemplatePrefix=self.InitStaticType
  self.TemplateStaticUnit = {}

  self.InitStaticCoordinate=COORDINATE:New(0, 0, 0)
  self.InitStaticHeading=0

  return self
end

--- Initialize the resource payload and mark the static as cargo.
-- @param #SPAWNSTATIC self
-- @param #number CombinedWeight (Optional) Cargo mass in kilograms. Defaults to the configured cargo mass or 1 kg if none is configured.
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:_InitResourceTable(CombinedWeight)
  if not self.TemplateStaticUnit.resourcePayload then
    self.TemplateStaticUnit.resourcePayload = {
      ["weapons"] = {},
      ["aircrafts"] = {},
      ["gasoline"] = 0,
      ["diesel"] = 0,
      ["methanol_mixture"] = 0,
      ["jet_fuel"] = 0,   
    }
  end
  self:InitCargo(true)
  self:InitCargoMass(CombinedWeight or self.InitStaticCargoMass or 1)
  return self
end

--- Set the amount of an item or liquid in the static's cargo payload.
-- The first call initializes a missing payload and marks the static as cargo. Repeated calls for the same item or liquid replace its amount and preserve the other entries.
-- @param #SPAWNSTATIC self
-- @param #string Type Type of cargo. Known types are: STORAGE.Type.WEAPONS, STORAGE.Type.LIQUIDS, STORAGE.Type.AIRCRAFT. Liquids are fuel.
-- @param #string Name Name of the cargo type. Liquids can be STORAGE.LiquidName.JETFUEL, STORAGE.LiquidName.GASOLINE, STORAGE.LiquidName.MW50 and STORAGE.LiquidName.DIESEL. The currently available weapon items are available in the `ENUMS.Storage.weapons`, e.g. `ENUMS.Storage.weapons.bombs.Mk_82Y`. Aircraft go by their typename.
-- @param #number Amount Amount in tons for liquids, or a count for other items.
-- @param #number CombinedWeight (Optional) Cargo mass override in kilograms. If omitted, the configured mass is kept. A new payload defaults to 1 kg when no mass is configured. Some DCS cargo objects have a fixed mass.
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:AddCargoResource(Type,Name,Amount,CombinedWeight)
  if not self.TemplateStaticUnit.resourcePayload then
    self:_InitResourceTable(CombinedWeight)
  end

  -- Add the item. Items of the same type that were added before are kept.
  local payload = self.TemplateStaticUnit.resourcePayload
  if Type == STORAGE.Type.LIQUIDS and type(Name) == "string" then
    payload[Name] = Amount
  else
    payload[Type] = payload[Type] or {}
    payload[Type][Name] = { ["amount"] = Amount }
  end

  if CombinedWeight then
    self:InitCargoMass(CombinedWeight)
  end

  self:T2({resourcePayload=payload})
  return self
end

--- Clear all cargo resources and mark the static as cargo.
-- The configured cargo mass is kept. If none is configured, the mass defaults to 1 kg.
-- @param #SPAWNSTATIC self
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:ResetCargoResources()
  self.TemplateStaticUnit.resourcePayload = nil
  self:_InitResourceTable()
  return self
end

--- Initialize coordinate of the spawned static.
-- @param #SPAWNSTATIC self
-- @param Core.Point#COORDINATE Coordinate Position where the static is spawned.
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:InitCoordinate(Coordinate)
  self.InitStaticCoordinate=Coordinate
  return self
end

--- Initialize heading of the spawned static.
-- @param #SPAWNSTATIC self
-- @param #number Heading The heading in degrees.
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:InitHeading(Heading)
  self.InitStaticHeading=Heading
  return self
end

--- Initialize livery of the spawned static.
-- @param #SPAWNSTATIC self
-- @param #string LiveryName Name of the livery to use.
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:InitLivery(LiveryName)
  self.InitStaticLivery=LiveryName
  return self
end

--- Initialize type of the spawned static.
-- @param #SPAWNSTATIC self
-- @param #string StaticType Type of the static, e.g. "FA-18C_hornet".
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:InitType(StaticType)
  self.InitStaticType=StaticType
  return self
end

--- Initialize shape of the spawned static. Required by some but not all statics.
-- @param #SPAWNSTATIC self
-- @param #string StaticShape Shape of the static, e.g. "carrier_tech_USA".
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:InitShape(StaticShape)
  self.InitStaticShape=StaticShape
  return self
end

--- Initialize parameters for spawning FARPs.
-- @param #SPAWNSTATIC self
-- The FARP is spawned as a group with `coalition.addGroup()`. Because DCS does not create a BIRTH event for it, SPAWNSTATIC creates one so that the airbase is registered.
-- @param #number CallsignID (Optional) Callsign ID. Default 1 (="London").
-- @param #number Frequency (Optional) Frequency in MHz. Default 127.5 MHz.
-- @param #number Modulation (Optional) Modulation 0=AM, 1=FM. Default 0.
-- @param #boolean DynamicSpawns (Optional) If true, allow dynamic spawns.
-- @param #boolean DynamicHotStarts (Optional) If true and DynamicSpawns is true, allow dynamic spawns with hot starts.
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:InitFARP(CallsignID, Frequency, Modulation, DynamicSpawns,DynamicHotStarts)
  self.InitFarp=true
  self.InitFarpCallsignID=CallsignID or 1
  self.InitFarpFreq=Frequency or 127.5
  self.InitFarpModu=Modulation or 0
  self.InitFarpDynamicSpawns = DynamicSpawns
  self.InitFarpDynamicHotStarts = (DynamicSpawns == true and DynamicHotStarts == true) and true or nil
  return self
end

--- Initialize cargo mass.
-- @param #SPAWNSTATIC self
-- @param #number Mass Mass of the cargo in kg.
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:InitCargoMass(Mass)
  self.InitStaticCargoMass=Mass
  return self
end

--- Initialize as cargo.
-- @param #SPAWNSTATIC self
-- @param #boolean IsCargo If true, this static can act as cargo.
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:InitCargo(IsCargo)
  self.InitStaticCargo=IsCargo
  return self
end

--- Hide the static on the map view (visible to game master slots!).
-- @param #SPAWNSTATIC self
-- @param #boolean OnOff (Optional) If `false`, the static is shown on the map, even if the template hides it. Default `true`.
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:InitHiddenOnMap(OnOff)
  self.SpawnHiddenOnMap = OnOff ~= false
  return self
end

--- Hide the static on MFDs (visible to game master slots!).
-- @param #SPAWNSTATIC self
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:InitHiddenOnMFD()
  self.SpawnHiddenOnMFD = true
  return self
end

--- Hide the static on planner (visible to game master slots!).
-- @param #SPAWNSTATIC self
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:InitHiddenOnPlanner()
  self.SpawnHiddenOnPlanner = true
  return self
end

--- Initialize as dead.
-- @param #SPAWNSTATIC self
-- @param #boolean IsDead If true, this static is dead.
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:InitDead(IsDead)
  self.InitStaticDead=IsDead
  return self
end

--- Initialize country of the spawned static. This determines the coalition.
-- @param #SPAWNSTATIC self
-- @param DCS#country.id CountryID The country ID, e.g. country.id.USA.
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:InitCountry(CountryID)
  self.CountryID=CountryID
  return self
end

--- Initialize name prefix statics get. This will be appended by "#00001", "#00002" etc.
-- @param #SPAWNSTATIC self
-- @param #string NamePrefix Name prefix of statics spawned. Will append #00001, etc to the name.
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:InitNamePrefix(NamePrefix)
  self.SpawnTemplatePrefix=NamePrefix
  return self
end

--- Init link to a unit, e.g. to place a static on the deck of a ship. The static moves with the unit.
-- The unit must exist when the static is spawned.
-- @param #SPAWNSTATIC self
-- @param Wrapper.Unit#UNIT Unit The unit to which the static is linked.
-- @param #number OffsetX (Optional) Offset in meters along the x-axis of the unit. Default 0.
-- @param #number OffsetY (Optional) Offset in meters along the y-axis of the unit. Default 0.
-- @param #number OffsetAngle (Optional) Heading offset to the unit in degrees. Default 0.
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:InitLinkToUnit(Unit, OffsetX, OffsetY, OffsetAngle)

  self.InitLinkUnit=Unit
  self.InitOffsetX=OffsetX or 0
  self.InitOffsetY=OffsetY or 0
  self.InitOffsetAngle=OffsetAngle or 0

  return self
end

--- Uses Disposition and other fallback logic to find a better and valid ground spawn position.
-- NOTE: This is not a spawn randomizer.
-- It will try to find a clear ground location avoiding trees, water, roads, runways, map scenery, other statics and other units in the area.
-- Uses the initial position if it's a valid location.
-- To measure the static, a temporary static of the same type is spawned and destroyed before each spawn.
-- @param #SPAWNSTATIC self
-- @param #boolean OnOff Enable/disable the feature.
-- @param #number MaxRadius (Optional) Max radius to search for a valid ground location in meters. Default is 5 times the bounding radius of the static, but at least 100 m.
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:InitValidateAndRepositionStatic(OnOff, MaxRadius)
    self.ValidateAndRepositionStatic = OnOff
    self.ValidateAndRepositionStaticMaxRadius = MaxRadius
    return self
end

--- Register a callback that runs about 0.3 seconds after a successful spawn.
-- The callback receives the spawned @{Wrapper.Static#STATIC} as its first argument.
-- @param #SPAWNSTATIC self
-- @param #function SpawnCallBackFunction Callback to call after a successful spawn, or `nil` to clear it.
-- @param ... (Optional) Additional arguments passed after the spawned static.
-- @return #SPAWNSTATIC self
function SPAWNSTATIC:OnSpawnStatic( SpawnCallBackFunction, ... )
  self:F( "OnSpawnStatic" )

  self.SpawnFunctionHook = SpawnCallBackFunction
  self.SpawnFunctionArguments = {}
  if arg then
    self.SpawnFunctionArguments = arg
  end

  return self
end

--- Spawn a new STATIC object.
-- @param #SPAWNSTATIC self
-- @param #number Heading (Optional) Heading in degrees. Defaults to the last heading set on this spawner, or the template heading if none has been set.
-- @param #string NewName (Optional) The name of the new static. It is only used for this spawn. Default is the name prefix with a running number.
-- @return Wrapper.Static#STATIC The static spawned or `nil` if DCS did not spawn it.
function SPAWNSTATIC:Spawn(Heading, NewName)

  if Heading then
    self.InitStaticHeading=Heading
  end

  return self:_SpawnStatic(self.TemplateStaticUnit, self.CountryID, NewName)

end

--- Spawn a static at the terrain height of the coordinate's horizontal position.
-- @param #SPAWNSTATIC self
-- @param Core.Point#COORDINATE PointVec2 Coordinate whose horizontal position is used.
-- @param #number Heading (Optional) The heading of the static in degrees. Default is the heading set before or the heading of the template.
-- @param #string NewName (Optional) The name of the new static. It is only used for this spawn.
-- @return Wrapper.Static#STATIC The static spawned or `nil` if DCS did not spawn it.
function SPAWNSTATIC:SpawnFromPointVec2(PointVec2, Heading, NewName)

  -- Spawn on the ground at the 2D position.
  local Coordinate=COORDINATE:NewFromVec2(PointVec2:GetVec2())

  return self:SpawnFromCoordinate(Coordinate, Heading, NewName)
end


--- Creates a new @{Wrapper.Static} from a COORDINATE.
-- @param #SPAWNSTATIC self
-- @param Core.Point#COORDINATE Coordinate The 3D coordinate where to spawn the static.
-- @param #number Heading (Optional) The heading of the static in degrees. Default is the heading set before or the heading of the template.
-- @param #string NewName (Optional) The name of the new static. It is only used for this spawn.
-- @return Wrapper.Static#STATIC The spawned STATIC object or `nil` if DCS did not spawn it.
function SPAWNSTATIC:SpawnFromCoordinate(Coordinate, Heading, NewName)

  -- Set up coordinate.
  self.InitStaticCoordinate=Coordinate

  if Heading then
    self.InitStaticHeading=Heading
  end

  return self:_SpawnStatic(self.TemplateStaticUnit, self.CountryID, NewName)
end


--- Creates a new @{Wrapper.Static} from a @{Core.Zone}.
-- @param #SPAWNSTATIC self
-- @param Core.Zone#ZONE_BASE Zone The Zone where to spawn the static.
-- @param #number Heading (Optional) The heading of the static in degrees. Default is the heading set before or the heading of the template.
-- @param #string NewName (Optional) The name of the new static. It is only used for this spawn.
-- @return Wrapper.Static#STATIC The static spawned or `nil` if DCS did not spawn it.
function SPAWNSTATIC:SpawnFromZone(Zone, Heading, NewName)

  -- Spawn the new static at the center of the zone.
  --local Static = self:SpawnFromPointVec2( Zone:GetPointVec2(), Heading, NewName )
  local Static = self:SpawnFromCoordinate(Zone:GetCoordinate(), Heading, NewName)
    
  return Static
end

--- Spawns a new static using a given template. Additionally, the country ID needs to be specified, which also determines the coalition of the spawned static.
-- @param #SPAWNSTATIC self
-- @param #SPAWNSTATIC.TemplateData Template Spawn unit template.
-- @param #number CountryID The country ID.
-- @param #string NewName (Optional) Name of the new static. Default is the name prefix with a running number.
-- @return Wrapper.Static#STATIC The static spawned or `nil` if DCS did not spawn it.
function SPAWNSTATIC:_SpawnStatic(Template, CountryID, NewName)

  Template=Template or {}

  local CountryID=CountryID or self.CountryID

  if self.InitStaticType then
    Template.type=self.InitStaticType
  end

  if self.InitStaticCategory then
    Template.category=self.InitStaticCategory
  end

  if self.InitStaticCoordinate then
    Template.x   = self.InitStaticCoordinate.x
    Template.y   = self.InitStaticCoordinate.z
    Template.alt = self.InitStaticCoordinate.y
  end

  if self.InitStaticHeading then
    Template.heading = math.rad(self.InitStaticHeading)
  end

  if self.InitStaticShape then
    Template.shape_name=self.InitStaticShape
  end

  if self.InitStaticLivery then
    Template.livery_id=self.InitStaticLivery
  end

  if self.InitStaticDead~=nil then
    Template.dead=self.InitStaticDead
  end

  if self.InitStaticCargo~=nil then
    Template.canCargo=self.InitStaticCargo
  end

  if self.InitStaticCargoMass~=nil then
    Template.mass=self.InitStaticCargoMass
  end

    -- hiding options
    if self.SpawnHiddenOnPlanner then
      Template.hiddenOnPlanner=true
    end

    if self.SpawnHiddenOnMFD then
      Template.hiddenOnMFD=true
    end

    if self.SpawnHiddenOnMap ~= nil then
      Template.hidden=self.SpawnHiddenOnMap
    end

  if self.InitLinkUnit then
    Template.linkUnit=self.InitLinkUnit:GetID()
    Template.linkOffset=true
    Template.offsets={}
    Template.offsets.y=self.InitOffsetY
    Template.offsets.x=self.InitOffsetX
    Template.offsets.angle=self.InitOffsetAngle and math.rad(self.InitOffsetAngle) or 0
  end

  if self.InitFarp then
    Template.heliport_callsign_id = self.InitFarpCallsignID
    Template.heliport_frequency   = self.InitFarpFreq
    Template.heliport_modulation  = self.InitFarpModu
    Template.unitId=nil
  end

  -- Increase spawn index counter.
  self.SpawnIndex = self.SpawnIndex + 1

  -- Name of the spawned static.
  Template.name = NewName or string.format("%s#%05d", self.SpawnTemplatePrefix, self.SpawnIndex)

  -- Add static to the game.
  local Static=nil  --DCS#StaticObject

  if self.ValidateAndRepositionStatic then
    local validPos = UTILS.ValidateAndRepositionStatic(CountryID, Template.category, Template.type, Template, Template.shape_name, self.ValidateAndRepositionStaticMaxRadius)
    if validPos then
        Template.x = validPos.x
        Template.y = validPos.y
    end
  end

  if self.InitFarp then

    local TemplateGroup={}
    TemplateGroup.units={}
    TemplateGroup.units[1]=Template

    TemplateGroup.visible=true
    TemplateGroup.hidden=false
    TemplateGroup.x=Template.x
    TemplateGroup.y=Template.y
    TemplateGroup.name=Template.name
    
    if self.InitFarpDynamicSpawns == true then
      TemplateGroup.units[1].dynamicSpawn = true
      if self.InitFarpDynamicHotStarts == true then
        TemplateGroup.units[1].allowHotStart = true
      end
    end

    self:T("Spawning FARP")
    self:T({Template=Template})
    self:T({TemplateGroup=TemplateGroup})

    -- ED's dirty way to spawn FARPS.
    Static=coalition.addGroup(CountryID, -1, TemplateGroup)
    --Static=coalition.addStaticObject(CountryID, Template)

    if not Static then
      self:E(string.format("ERROR: DCS FARP \"%s\" could not be spawned!", tostring(Template.name)))
      return nil
    end

    -- Currently DCS 2.8 does not trigger birth events if FARPS are spawned!
    -- We create such an event. The airbase is registered in Core.Event
    local Event = {
      id = EVENTS.Birth,
      time = timer.getTime(),
      initiator = Static
      }
    -- Create BIRTH event.
    world.onEvent(Event)

  else
    self:T("Spawning Static")
    self:T2({Template=Template})
    Static=coalition.addStaticObject(CountryID, Template)
    
    if Static then
      self:T(string.format("Succesfully spawned static object \"%s\" ID=%d", Static:getName(), Static:getID()))
      --[[
      local static=StaticObject.getByName(Static:getName())
      if static then
        env.info(string.format("FF got static from StaticObject.getByName"))
      else
        env.error(string.format("FF error did NOT get static from StaticObject.getByName"))
      end ]]      
    else
      -- Do not register a static that does not exist.
      self:E(string.format("ERROR: DCS static object \"%s\" could not be spawned!", tostring(Template.name)))
      return nil
    end
  end
  
  -- Add and register the new static.
  local mystatic=_DATABASE:AddStatic(Template.name)
  
  -- If there is a SpawnFunction hook defined, call it.
  if self.SpawnFunctionHook then
    -- delay calling this for .3 seconds so that it hopefully comes after the BIRTH event of the group.
    self:ScheduleOnce(0.3, self.SpawnFunctionHook, mystatic, unpack(self.SpawnFunctionArguments))
  end
  
  if self.StaticCopyFrom ~= nil then
    mystatic.StaticCopyFrom = self.StaticCopyFrom
  end

  local TemplateGroup={}
  TemplateGroup.units={}
  TemplateGroup.units[1]=Template
  TemplateGroup.x=Template.x
  TemplateGroup.y=Template.y
  TemplateGroup.name=Template.name
  _DATABASE:_RegisterStaticTemplate( TemplateGroup, self.CoalitionID, self.CategoryID, CountryID )
  
  return mystatic
end
