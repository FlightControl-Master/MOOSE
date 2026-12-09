--- **Core** - The ZONE_DETECTION class, a zone formed by circles around the current detections of a detection object.
--
-- ===
--
-- ## Features
--
--   * Zone that follows the detected locations of a @{Functional.Detection#DETECTION_BASE} or compatible object.
--   * Check whether a location lies within the radius around any detection.
--   * Mark the zone boundaries with smoke, flares or tires.
--
-- ===
--
-- @module Core.Zone_Detection
-- @image MOOSE.JPG

---
-- @type ZONE_DETECTION
-- @field #table Detection The detection object that provides the detected locations through `GetDetectedItemCoordinates()`.
-- @field DCS#Distance Radius The radius around each detected location in meters.
-- @extends Core.Zone#ZONE_BASE

--- The ZONE_DETECTION class defines a zone by a zone name, a detection object and a radius.
--
-- The zone is the union of circles with the given radius around each detected location. The locations are taken from
-- the detection object at each call, so the zone moves with the detections and is empty while nothing is detected.
-- The detection object must provide `GetDetectedItemCoordinates()`, which returns a table of @{Core.Point#COORDINATE} objects.
-- @{Functional.Detection#DETECTION_BASE} and @{Ops.Intelligence#INTEL_DLINK} provide this method.
--
-- The zone has no common center, so the inherited position methods like @{Core.Zone#ZONE_BASE.GetVec2}(), @{Core.Zone#ZONE_BASE.GetVec3}() or @{Core.Zone#ZONE_BASE.GetCoordinate}()
-- cannot be used with this class.
--
-- ## ZONE_DETECTION constructor
--
--   * @{#ZONE_DETECTION.New}(): Constructor.
--
-- ## Radius
--
--   * @{#ZONE_DETECTION.GetRadius}(): Returns the radius around each detected location.
--   * @{#ZONE_DETECTION.SetRadius}(): Sets the radius around each detected location.
--
-- ## Check if a location is within the zone
--
--   * @{#ZONE_DETECTION.IsVec2InZone}(): Checks if a 2D vector is within the radius around any detected location.
--   * @{#ZONE_DETECTION.IsVec3InZone}(): Checks if a 3D vector is within the radius around any detected location.
--
-- ## Mark the zone boundaries
--
-- Each method draws one circle around each detected location at the time of the call.
--
--   * @{#ZONE_DETECTION.SmokeZone}(): Smokes the zone boundaries in a color.
--   * @{#ZONE_DETECTION.FlareZone}(): Flares the zone boundaries in a color.
--   * @{#ZONE_DETECTION.BoundZone}(): Places tires along the zone boundaries.
--
-- ## Example
--
-- Place an observer group with the prefix "Blue EWR" and a unit named "Player Unit" in the mission.
-- The detection callback marks the zone the first time the unit is within range of a detected location.
--
--     local DetectionSet = SET_GROUP:New():FilterPrefixes( "Blue EWR" ):FilterStart()
--     local Detection = DETECTION_AREAS:New( DetectionSet, 5000 )
--     local ThreatZone = ZONE_DETECTION:New( "Threat Zone", Detection, 10000 )
--     local Marked = false
--
--     function Detection:OnAfterDetectedItem()
--       if Marked then
--         return
--       end
--
--       local PlayerUnit = UNIT:FindByName( "Player Unit" )
--       local Vec2 = PlayerUnit and PlayerUnit:GetVec2()
--       if Vec2 and ThreatZone:IsVec2InZone( Vec2 ) then
--         ThreatZone:SmokeZone( SMOKECOLOR.Red, 12 )
--         Marked = true
--       end
--     end
--
--     Detection:Start()
--
-- @field #ZONE_DETECTION
ZONE_DETECTION = {
  ClassName="ZONE_DETECTION",
  }

--- Constructor of @{#ZONE_DETECTION}, taking the zone name, the detection object and a radius.
-- The zone is not registered in the database.
-- @param #ZONE_DETECTION self
-- @param #string ZoneName Name of the zone.
-- @param #table Detection A detection object whose `GetDetectedItemCoordinates()` method returns a table of coordinates.
-- @param DCS#Distance Radius The radius around each detected location in meters.
-- @return #ZONE_DETECTION self
function ZONE_DETECTION:New( ZoneName, Detection, Radius )
  local self = BASE:Inherit( self, ZONE_BASE:New( ZoneName ) ) -- #ZONE_DETECTION
  self:F( { ZoneName, Detection, Radius } )

  self.Detection = Detection
  self.Radius = Radius

  return self
end

--- Bounds the zone with tires. Each detection gets its own circle of tires.
-- The tires are static objects named "<ZoneName>-Tire #<circle>-<point>", where the circles are numbered from 1 and the points from 0.
-- To remove all tires from a previous call, use the same point count and number of detections.
-- @param #ZONE_DETECTION self
-- @param #number Points (Optional) Number of equally spaced points per circle. Defaults to 360.
-- @param DCS#country.id CountryID The country id of the tire objects, e.g. country.id.USA for blue or country.id.RUSSIA for red.
-- @param #boolean UnBound (Optional) If true, replace each matching static and immediately destroy the replacement.
-- @return #ZONE_DETECTION self
function ZONE_DETECTION:BoundZone( Points, CountryID, UnBound )

  Points = Points and Points or 360

  local RadialBase = math.pi*2
  local CountryName = _DATABASE.COUNTRY_NAME[CountryID]

  -- The zone has no single center, so draw a circle around each detection. The index keeps the tire names unique.
  local CircleID = 0
  for _, Coordinate in pairs( self.Detection:GetDetectedItemCoordinates() ) do
    CircleID = CircleID + 1
    local Vec2 = Coordinate:GetVec2()

    for PointID = 0, Points - 1 do
      local Radial = PointID * RadialBase / Points

      local Tire = {
          ["country"] = CountryName,
          ["category"] = "Fortifications",
          ["canCargo"] = false,
          ["shape_name"] = "H-tyre_B_WF",
          ["type"] = "Black_Tyre_WF",
          ["y"] = Vec2.y + math.sin( Radial ) * self:GetRadius(),
          ["x"] = Vec2.x + math.cos( Radial ) * self:GetRadius(),
          ["name"] = string.format( "%s-Tire #%d-%d", self:GetName(), CircleID, PointID ),
          ["heading"] = 0,
      }

      local Group = coalition.addStaticObject( CountryID, Tire )
      if UnBound and UnBound == true then
        Group:destroy()
      end
    end
  end

  return self
end


--- Smokes the zone boundaries in a color. Each detection gets its own circle of smoke.
-- @param #ZONE_DETECTION self
-- @param Utilities.Utils#SMOKECOLOR SmokeColor The smoke color.
-- @param #number Points (Optional) Number of equally spaced points per circle. Defaults to 360.
-- @param #number AddHeight (Optional) The height above the terrain at each point, in meters. Default 0.
-- @param #number AngleOffset (Optional) The angle in degrees to be added for the smoking start position. Default 0.
-- @return #ZONE_DETECTION self
function ZONE_DETECTION:SmokeZone( SmokeColor, Points, AddHeight, AngleOffset )
  self:F2( SmokeColor )

  AddHeight = AddHeight or 0
  AngleOffset = AngleOffset or 0

  Points = Points and Points or 360

  local RadialBase = math.pi*2

  for _, Coordinate in pairs( self.Detection:GetDetectedItemCoordinates() ) do
    local Vec2 = Coordinate:GetVec2()

    for PointID = 0, Points - 1 do
      local Radial = ( PointID * 360 / Points + AngleOffset ) * RadialBase / 360
      local Point = { x = Vec2.x + math.cos( Radial ) * self:GetRadius(), y = Vec2.y + math.sin( Radial ) * self:GetRadius() }
      COORDINATE:NewFromVec2( Point, AddHeight ):Smoke( SmokeColor )
    end
  end

  return self
end


--- Flares the zone boundaries in a color. Each detection gets its own circle of flares.
-- @param #ZONE_DETECTION self
-- @param Utilities.Utils#FLARECOLOR FlareColor The flare color.
-- @param #number Points (Optional) Number of equally spaced points per circle. Defaults to 360.
-- @param DCS#Azimuth Azimuth (Optional) The azimuth of the flare direction in degrees. Default 0.
-- @param #number AddHeight (Optional) The height above the terrain at each point, in meters. Default 0.
-- @return #ZONE_DETECTION self
function ZONE_DETECTION:FlareZone( FlareColor, Points, Azimuth, AddHeight )
  self:F2( { FlareColor, Azimuth } )

  AddHeight = AddHeight or 0

  Points = Points and Points or 360

  local RadialBase = math.pi*2

  for _, Coordinate in pairs( self.Detection:GetDetectedItemCoordinates() ) do
    local Vec2 = Coordinate:GetVec2()

    for PointID = 0, Points - 1 do
      local Radial = PointID * RadialBase / Points
      local Point = { x = Vec2.x + math.cos( Radial ) * self:GetRadius(), y = Vec2.y + math.sin( Radial ) * self:GetRadius() }
      COORDINATE:NewFromVec2( Point, AddHeight ):Flare( FlareColor, Azimuth )
    end
  end

  return self
end

--- Returns the radius around each detected location.
-- @param #ZONE_DETECTION self
-- @return DCS#Distance The radius in meters.
function ZONE_DETECTION:GetRadius()
  self:F2( self.ZoneName )

  self:T2( { self.Radius } )

  return self.Radius
end

--- Sets the radius around each detected location.
-- @param #ZONE_DETECTION self
-- @param DCS#Distance Radius The radius in meters.
-- @return #ZONE_DETECTION self
function ZONE_DETECTION:SetRadius( Radius )
  self:F2( self.ZoneName )

  self.Radius = Radius
  self:T2( { self.Radius } )

  return self
end



--- Returns if a location is within the zone, i.e. within the radius around any current detection.
-- @param #ZONE_DETECTION self
-- @param DCS#Vec2 Vec2 The location to test.
-- @return #boolean true if the location is within the zone, false otherwise or if nothing is detected.
function ZONE_DETECTION:IsVec2InZone( Vec2 )
  self:F2( Vec2 )

  local Coordinates = self.Detection:GetDetectedItemCoordinates() -- This returns a list of coordinates that define the (central) locations of the detections.
  
  for CoordinateID, Coordinate in pairs( Coordinates ) do    
    local ZoneVec2 = Coordinate:GetVec2()    
    if ZoneVec2 then
      if (( Vec2.x - ZoneVec2.x )^2 + ( Vec2.y - ZoneVec2.y ) ^2 ) ^ 0.5 <= self:GetRadius() then
        return true
      end
    end
  end
  
  return false
end

--- Returns if a point is within the zone, i.e. within the radius around any current detection. The altitude is ignored.
-- @param #ZONE_DETECTION self
-- @param DCS#Vec3 Vec3 The point to test.
-- @return #boolean true if the point is within the zone, false otherwise or if nothing is detected.
function ZONE_DETECTION:IsVec3InZone( Vec3 )
  self:F2( Vec3 )

  local InZone = self:IsVec2InZone( { x = Vec3.x, y = Vec3.z } )

  return InZone
end
