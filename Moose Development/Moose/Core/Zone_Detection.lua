--- **Core** - The ZONE_DETECTION class, defined by a zone name, a detection object and a radius.
-- @module Core.Zone_Detection
-- @image MOOSE.JPG

---
-- @type ZONE_DETECTION
-- @field DCS#Vec2 Vec2 The current location of the zone.
-- @field DCS#Distance Radius The radius of the zone.
-- @extends #ZONE_BASE

--- The ZONE_DETECTION class defined by a zone name, a location and a radius.
-- This class implements the inherited functions from Core.Zone#ZONE_BASE taking into account the own zone format and properties.
-- 
-- The zone is the union of circles with the given radius around each detected location. It has no common center,
-- so the inherited position methods like @{Core.Zone#ZONE_BASE.GetVec2}(), @{Core.Zone#ZONE_BASE.GetVec3}() or @{Core.Zone#ZONE_BASE.GetCoordinate}()
-- cannot be used with this class.
--
-- ## ZONE_DETECTION constructor
-- 
--   * @{#ZONE_DETECTION.New}(): Constructor.
-- 
-- @field #ZONE_DETECTION
ZONE_DETECTION = {
  ClassName="ZONE_DETECTION",
  }

--- Constructor of @{#ZONE_DETECTION}, taking the zone name, the zone location and a radius.
-- @param #ZONE_DETECTION self
-- @param #string ZoneName Name of the zone.
-- @param Functional.Detection#DETECTION_BASE Detection The detection object defining the locations of the central detections.
-- @param DCS#Distance Radius The radius around the detections defining the combined zone.
-- @return #ZONE_DETECTION self
function ZONE_DETECTION:New( ZoneName, Detection, Radius )
  local self = BASE:Inherit( self, ZONE_BASE:New( ZoneName ) ) -- #ZONE_DETECTION
  self:F( { ZoneName, Detection, Radius } )

  self.Detection = Detection
  self.Radius = Radius

  return self
end

--- Bounds the zone with tires. Each detection gets its own circle of tires.
-- @param #ZONE_DETECTION self
-- @param #number Points (optional) The amount of points in each circle. Default 360.
-- @param DCS#country.id CountryID The country id of the tire objects, e.g. country.id.USA for blue or country.id.RUSSIA for red.
-- @param #boolean UnBound (Optional) If true the tyres will be destroyed.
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
-- @param #number Points (optional) The amount of points in each circle. Default 360.
-- @param #number AddHeight (optional) The height above the terrain at each point, in meters. Default 0.
-- @param #number AngleOffset (optional) The angle to be added for the smoking start position.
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
-- @param #number Points (optional) The amount of points in each circle. Default 360.
-- @param DCS#Azimuth Azimuth (optional) Azimuth The azimuth of the flare.
-- @param #number AddHeight (optional) The height above the terrain at each point, in meters. Default 0.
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

--- Returns the radius around the detected locations defining the combine zone.
-- @param #ZONE_DETECTION self
-- @return DCS#Distance The radius.
function ZONE_DETECTION:GetRadius()
  self:F2( self.ZoneName )

  self:T2( { self.Radius } )

  return self.Radius
end

--- Sets the radius around the detected locations defining the combine zone.
-- @param #ZONE_DETECTION self
-- @param DCS#Distance Radius The radius.
-- @return #ZONE_DETECTION self
function ZONE_DETECTION:SetRadius( Radius )
  self:F2( self.ZoneName )

  self.Radius = Radius
  self:T2( { self.Radius } )

  return self
end



--- Returns if a location is within the zone.
-- @param #ZONE_DETECTION self
-- @param DCS#Vec2 Vec2 The location to test.
-- @return #boolean true if the location is within the zone.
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

--- Returns if a point is within the zone.
-- @param #ZONE_DETECTION self
-- @param DCS#Vec3 Vec3 The point to test.
-- @return #boolean true if the point is within the zone.
function ZONE_DETECTION:IsVec3InZone( Vec3 )
  self:F2( Vec3 )

  local InZone = self:IsVec2InZone( { x = Vec3.x, y = Vec3.z } )

  return InZone
end
