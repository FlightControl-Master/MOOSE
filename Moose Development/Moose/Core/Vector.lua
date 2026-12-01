--- **CORE** - Vector algebra.
--
-- **Main Features:**
--
--    * Create vectors from components, DCS vectors, polar and spherical coordinates, or latitude and longitude
--    * Vector algebra with the `+`, `-`, `*`, `/`, unary `-` and `==` operators
--    * Interface to DCS API functions for land, atmosphere, effects and F10 map markings
--    * Hides the differences between the DCS 2D and 3D coordinate conventions
--    * Lightweight compared to COORDINATE
--
-- ===
--
-- ## Example Missions:
--
-- Demo missions can be found on [github](https://github.com/FlightControl-Master/MOOSE_MISSIONS/tree/develop/Core%20-%20Vector).
--
-- ===
--
-- ### Author: **funkyfranky**
--
-- ===
-- @module Core.Vector
-- @image CORE_Vector.png


--- VECTOR class.
-- @type VECTOR
-- @field #string ClassName Name of the class.
-- @field #number verbose Verbosity of output.
-- @field #number uid Unique ID of this vector instance. Used, for example, for the names of smoke effects.
-- @field #number x Component pointing North if > 0 and South if < 0.
-- @field #number y Component pointing up if > 0 and down if < 0. This describes the altitude above mean sea level.
-- @field #number z Component pointing East if > 0 and West if < 0.

--- *Mathematics knows no races or geographic boundaries; for mathematics, the cultural world is one country.* --David Hilbert
--
-- ===
--
-- # The VECTOR Concept
--
-- A VECTOR is a 3D vector in the DCS coordinate system. It can describe a position, for example of a unit, or a direction or velocity,
-- for example the wind. VECTOR instances are plain Lua tables with `x`, `y` and `z` fields and a metatable, which makes them cheap to create
-- and lets you combine them with the usual arithmetic operators.
--
-- # The DCS Coordinate System
--
-- DCS uses different conventions for 2D and 3D vectors. You only need to care about this when you call DCS API functions directly or pass
-- plain DCS tables to VECTOR methods. A VECTOR itself is always 3D.
--
-- ## 3D (DCS#Vec3)
--
-- The x-axis points North. The z-axis points East. The y-axis points up and gives the altitude above mean sea level.
--
-- ## 2D (DCS#Vec2)
--
-- The x-axis points North, as in 3D. The y-axis points East, so it corresponds to the z-axis in 3D. There is no altitude.
--
-- Most methods accept a DCS#Vec2, a DCS#Vec3, a COORDINATE or a VECTOR as argument and detect a 2D table by its missing `z` field.
-- When a DCS#Vec2 is converted to a VECTOR, its altitude is 0. Methods that need a 3D point for DCS, such as @{#VECTOR.IsVisible} or
-- @{#VECTOR.GetProfile}, use the land height for a DCS#Vec2. @{#VECTOR.GetVec2} and @{#VECTOR.GetVec3} convert back to plain DCS tables.
--
-- # Constructors
--
-- All constructors start with `New` and return a new instance.
--
-- ## From Components
--
-- @{#VECTOR.New} takes the components directly. With three arguments, they are `x` (North), `y` (altitude) and `z` (East).
-- With two arguments, the second one is the East component and the altitude is 0.
--
--     local a=VECTOR:New(1000, 500, 2000)  -- 1000 m North, 2000 m East, 500 m altitude.
--     local b=VECTOR:New(1000, 2000)       -- Same horizontal position at altitude 0.
--
-- ## From 2D or 3D Vectors
--
-- @{#VECTOR.NewFromVec} copies the position of a DCS#Vec2, DCS#Vec3, COORDINATE or VECTOR.
-- @{#VECTOR.NewDirectionalVector} returns the vector pointing from one given position to another.
--
--     local v=VECTOR:NewFromVec(trigger.misc.getZone("Target").point)
--
-- ## From Polar Coordinates
--
-- @{#VECTOR.NewFromPolar} creates a horizontal vector from a distance and a heading in degrees (0 = North, 90 = East).
--
--     local east=VECTOR:NewFromPolar(1000, 90)  -- x=0, y=0, z=1000
--
-- ## From Spherical Coordinates
--
-- @{#VECTOR.NewFromSpherical} takes a distance, the angle from the upward y-axis and a heading, all angles in degrees.
--
--     local north=VECTOR:NewFromSpherical(1000, 90, 0)  -- Horizontal, x=1000, y=0, z=0
--     local up=VECTOR:NewFromSpherical(1000, 0, 0)      -- Straight up, y=1000
--
-- ## From Latitude and Longitude
--
-- @{#VECTOR.NewFromLLDD} takes decimal degrees, @{#VECTOR.NewFromLLDMS} takes DMS strings. Without an altitude, both use the land height.
--
--     local v1=VECTOR:NewFromLLDD(41.93, 41.86)
--     local v2=VECTOR:NewFromLLDMS([[41° 55' 48"N]], [[41° 51' 36"E]], 1000)
--
-- # Operators
--
-- All operators return a new VECTOR and leave their operands unchanged. `+` and `-` only accept two VECTOR instances. To add or subtract
-- a plain DCS#Vec2, DCS#Vec3 or COORDINATE, use @{#VECTOR.AddVec} or @{#VECTOR.SubVec}, which change the vector in place.
--
-- ## Addition and Subtraction `+`, `-`
--
--     local c=a+b  -- c.x=a.x+b.x, c.y=a.y+b.y, c.z=a.z+b.z
--     local d=a-b  -- Directional vector from b to a.
--
-- ## Multiplication `*`
--
-- A vector times a number scales the vector. Two vectors are multiplied **component by component**. This is neither the dot product
-- (@{#VECTOR.Dot}) nor the cross product (@{#VECTOR.Rot}).
--
--     local c=2*a   -- or a*2
--     local d=a*b   -- d.x=a.x*b.x, d.y=a.y*b.y, d.z=a.z*b.z
--
-- ## Division `/`
--
-- A vector divided by a number scales the vector. Two vectors are divided component by component.
--
--     local c=a/2
--
-- ## Negation and Comparison `-`, `==`
--
-- Unary `-` reverses the direction. `==` is `true` if all components are exactly equal. For computed positions, compare the distance
-- from @{#VECTOR.GetDistance} with a tolerance instead.
--
-- # Vector Algebra and Geometry
--
-- * Length and direction: @{#VECTOR.GetLength}, @{#VECTOR.SetLength}, @{#VECTOR.Normalize}, @{#VECTOR.GetHeading}
-- * Relations to another vector: @{#VECTOR.GetDistance}, @{#VECTOR.GetDirectionalVectorTo}, @{#VECTOR.GetDirectionalVectorFrom},
--   @{#VECTOR.GetHeadingTo}, @{#VECTOR.GetHeadingFrom}, @{#VECTOR.GetHeadingDelta}, @{#VECTOR.GetIntermediateVector}
-- * Products: @{#VECTOR.Dot}, @{#VECTOR.Rot}
-- * Changing the vector: @{#VECTOR.SetX}, @{#VECTOR.SetY}, @{#VECTOR.SetZ}, @{#VECTOR.AddVec}, @{#VECTOR.SubVec}, @{#VECTOR.Replace},
--   @{#VECTOR.Translate}, @{#VECTOR.Rotate2D}, @{#VECTOR.Copy}
--
-- Methods that change the vector return `self`, so calls can be chained:
--
--     local v=VECTOR:NewFromVec(zone.point):SetY():Translate(500, 45)
--
-- # DCS API Interface
--
-- ## Land and Surface
--
-- @{#VECTOR.GetSurfaceHeight}, @{#VECTOR.GetSurfaceHeightAndDepth}, @{#VECTOR.GetSurfaceType}, @{#VECTOR.GetSurfaceTypeName},
-- @{#VECTOR.IsVisible}, @{#VECTOR.GetProfile}, @{#VECTOR.GetInterceptPoint}, @{#VECTOR.GetClosestRoad}, @{#VECTOR.GetClosestRailroad},
-- @{#VECTOR.GetPathOnRoad}
--
-- ## Atmosphere
--
-- @{#VECTOR.GetWindVector}, @{#VECTOR.GetTemperatureAndPressure}
--
-- ## Effects and Actions
--
-- @{#VECTOR.Smoke}, @{#VECTOR.SmokeAndFire}, @{#VECTOR.StopSmoke}, @{#VECTOR.IlluminationBomb}, @{#VECTOR.Explosion}, @{#VECTOR.Flare}
--
-- ## Map Markings
--
-- @{#VECTOR.Mark}, @{#VECTOR.ArrowTo}
--
-- ## Coordinates
--
-- @{#VECTOR.GetLatitudeLongitude}, @{#VECTOR.GetMGRS}, @{#VECTOR.ToStringMGRS}, @{#VECTOR.GetCoordinate}
--
-- # Interface to other MOOSE Classes
--
-- Several MOOSE classes provide their position or direction as VECTOR:
--
-- * @{Wrapper.Positionable#POSITIONABLE.GetVector}: Position of a UNIT, STATIC or other positionable object.
-- * @{Wrapper.Positionable#POSITIONABLE.GetVelocityVector}: Velocity in m/s.
-- * @{Wrapper.Positionable#POSITIONABLE.GetOrientationVectors}: Orientation as three unit vectors.
-- * SCENERY objects store their position in the field `Vector`.
--
-- For other objects, such as zones or groups, create the vector from their DCS#Vec2 or DCS#Vec3 with @{#VECTOR.NewFromVec}.
--
-- @field #VECTOR
VECTOR = {
  ClassName       = "VECTOR",
  verbose         =        0,
}

--- VECTOR class version.
-- @field #string version
VECTOR.version="0.1.0"

--- VECTOR unique ID
_VECTORID=0

--- VECTOR private index.
-- @field #VECTOR __index
VECTOR.__index = VECTOR

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- ToDo list
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- TODO: 3D rotation

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Constructor
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Create a new VECTOR class instance from given cartesian coordinates `x`, `y` and `z`, where `z` is optional.
-- **Note** that whether the `z` component is passed or nil has great impact on the interpretation of the `y` component.
-- If `z` is not given (`nil`), then `y` is used as `z` (the coordinate pointing East) and the altitude is set to 0, because we always construct a 3D vector.
-- If `z` is given (not `nil`), then `y` is used as coordinate pointing up (out of plane) as for all 3D DCS vectors.
-- @param #VECTOR self
-- @param #number x Component of vector along x-axis (pointing North in both 2D and 3D).
-- @param #number y Component of vector along y-axis (pointing East in 2D and Up in 3D).
-- @param #number z (Optional) Component of the z-axis (pointing East in 3D).
-- @return #VECTOR A new vector.
function VECTOR:New(x, y, z)

  if z==nil then
    -- z-component is not given ==> 2D ==> we take y as z and set y=0.
    self=setmetatable({x=x or 0, y=0, z=y or 0}, VECTOR)
  else
    self=setmetatable({x=x or 0, y=y or 0, z=z or 0}, VECTOR)
  end
  
  _VECTORID=_VECTORID+1
  
  self.uid=_VECTORID

  return self
end

--- Create a new VECTOR class instance from given 2D or 3D vector object.
-- @param #VECTOR self
-- @param DCS#Vec3 Vec Vector object with `x`, `y` and optionally `z` components. Can be a DCS#Vec2, DCS#Vec3, `COORDINATE` or `VECTOR` object. A DCS#Vec2 gets altitude 0.
-- @return #VECTOR A new vector.
function VECTOR:NewFromVec(Vec)

  -- The :New function takes care whether this is a 2D or 3D vector.
  local vector=VECTOR:New(Vec.x, Vec.y, Vec.z)
  
  return vector
end

--- Create a horizontal VECTOR from polar coordinates.
-- @param #VECTOR self
-- @param #number r Distance from the origin in meters.
-- @param #number phi Heading in degrees. North is 0 (+x), east is 90 (+z).
-- @return #VECTOR A new vector with zero altitude.
function VECTOR:NewFromPolar(r, phi)

  local heading=math.rad(phi)
  local x=r*math.cos(heading)
  local z=r*math.sin(heading)

  return VECTOR:New(x, 0, z)
end

--- Create a VECTOR from spherical coordinates in the DCS coordinate system.
-- @param #VECTOR self
-- @param #number r Non-negative distance from the origin in meters.
-- @param #number theta Angle from the upward y-axis in degrees, from 0 to 180.
-- @param #number phi Heading in degrees in [0, 360). North is 0 (+x), east is 90 (+z).
-- @return #VECTOR A new vector at the requested position.
function VECTOR:NewFromSpherical(r, theta, phi)

  local polarAngle=math.rad(theta)
  local heading=math.rad(phi)

  local horizontalDistance=r*math.sin(polarAngle)
  local x=horizontalDistance*math.cos(heading)
  local y=r*math.cos(polarAngle)
  local z=horizontalDistance*math.sin(heading)

  return VECTOR:New(x, y, z)
end

--- Get the directional vector that points from a given vector `a` to another given vector `b`.
-- The vector is `c=-a+b=b-a`. If either vector is a DCS#Vec2, the result is horizontal (`y=0`),
-- as with @{#VECTOR.GetDirectionalVectorTo}.
-- @param #VECTOR self
-- @param #VECTOR a Vector a. This can also be given as any table with x, y and z components (z optional).
-- @param #VECTOR b Vector b. This can also be given as any table with x, y and z components (z optional).
-- @return #VECTOR Directional vector from a to b.
function VECTOR:NewDirectionalVector(a, b)

  local x=b.x-a.x

  if a.z and b.z then
    -- Both given vectors are 3D.
    return VECTOR:New(x, b.y-a.y, b.z-a.z)
  end

  -- At least one vector is 2D, which has no altitude. The east coordinate is z in 3D and y in 2D.
  return VECTOR:New(x, (b.z or b.y)-(a.z or a.y))
end


--- Create a new VECTOR from latitude and longitude in decimal degrees (DD).
-- @param #VECTOR self
-- @param #number Latitude Latitude in decimal degrees.
-- @param #number Longitude Longitude in decimal degrees.
-- @param #number Altitude (Optional) Altitude in meters. Default is the land height at the 2D position.
-- @return #VECTOR A new vector at the requested position.
function VECTOR:NewFromLLDD(Latitude, Longitude, Altitude)

  local vec3=coord.LLtoLO(Latitude, Longitude)
  local vector=VECTOR:NewFromVec(vec3)

  return vector:SetY(Altitude)
end

--- Create a new VECTOR from latitude and longitude in degrees, minutes, and seconds (DMS).
-- Use a leading sign or a trailing hemisphere letter for direction. See @{Utilities.Utils#UTILS.LLDMSstringToDD} for the format.
-- @param #VECTOR self
-- @param #string Latitude Latitude in DMS, for example `42° 24' 14.3"N`.
-- @param #string Longitude Longitude in DMS, for example `30° 15' 00"E`.
-- @param #number Altitude (Optional) Altitude in meters. Default is the land height at the coordinate.
-- @return #VECTOR A new vector at the requested position.
function VECTOR:NewFromLLDMS(Latitude, Longitude, Altitude)

  local latitude=UTILS.LLDMSstringToDD(Latitude)
  local longitude=UTILS.LLDMSstringToDD(Longitude)

  return VECTOR:NewFromLLDD(latitude, longitude, Altitude)
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- User Functions
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Get 2D vector as simple table.
-- @param #VECTOR self
-- @return DCS#Vec2 New table `{x=x, y=z}`. In 2D, `y` points East.
function VECTOR:GetVec2()

  local vec={x=self.x, y=self.z}
  
  return vec
end

--- Get 3D vector as simple table.
-- @param #VECTOR self
-- @param #boolean OnSurface (Optional) If `true`, the `y` component is set to the land height [m] at the 2D position.
-- @return DCS#Vec3 New table `{x=x, y=y, z=z}`.
function VECTOR:GetVec3(OnSurface)

  local x=self.x
  local y=OnSurface and land.getHeight({x=self.x, y=self.z}) or self.y
  local z=self.z

  local vec={x=x, y=y, z=z} --DCS#Vec3
  
  return vec
end

--- Get a COORDINATE object.
-- @param #VECTOR self
-- @param #boolean OnSurface (Optional) If `true`, the altitude is set to the land height [m] at the 2D position.
-- @return Core.Point#COORDINATE The COORDINATE object.
function VECTOR:GetCoordinate(OnSurface)

  local vec3=self:GetVec3(OnSurface)
  
  local coordinate=COORDINATE:NewFromVec3(vec3)
  
  return coordinate
end

--- Get the distance from this vector to another vector.
-- @param #VECTOR self
-- @param #VECTOR Vector Vector to which the distance is requested. Also accepts a DCS#Vec2, DCS#Vec3 or COORDINATE. A DCS#Vec2 always gives the 2D distance.
-- @param #boolean Only2D (Optional) If `true`, calculate only the projected 2D distance.
-- @return #number Distance in meters.
function VECTOR:GetDistance(Vector, Only2D)

  local dx=self.x-Vector.x
  local dy=0
  local dz=0
  
  if Vector.z then
    if not Only2D then
      dy=self.y-Vector.y
    end    
    dz=self.z-Vector.z
  else
    -- Given vector is 2D.
    dy=0
    dz=self.z-Vector.y
  end

  -- Calculate the distance.
  local dist=math.sqrt( dx*dx + dy*dy + dz*dz )
  
  return dist
end

--- Get the directional vector that points from this VECTOR to another VECTOR `a`.
-- @param #VECTOR self
-- @param #VECTOR a Vector `a`. This can also be given as any table with `x`, `y` and `z` components, where `z` is optional.
-- @return #VECTOR Directional vector from this vector to `a`. Horizontal (`y=0`) if `a` is a DCS#Vec2.
function VECTOR:GetDirectionalVectorTo(a)

  local x=a.x-self.x
  local y=0
  local z=nil
    
  if a.z then
    -- a is 3D
    y=a.y-self.y
    z=a.z-self.z
  else
  -- a is 2D
    y=a.y-self.z
    z=nil --We leave z=nil, so the New function takes care of the 2D character.
  end
  
  local c=VECTOR:New(x, y, z)
   
  return c
end

--- Get the directional vector that points from another VECTOR `a` to this VECTOR.
-- @param #VECTOR self
-- @param #VECTOR a Vector a. This can also be given as any table with x,y and z components (z optional).
-- @return #VECTOR Directional vector from `a` to this vector. Horizontal (`y=0`) if `a` is a DCS#Vec2.
function VECTOR:GetDirectionalVectorFrom(a)
  
  local x=self.x-a.x
  local y
  local z
    
  if a.z then
    -- a is 3D
    y=self.y-a.y
    z=self.z-a.z
  else
  -- a is 2D ==> we work in 2D and take z component of self
    y=self.z-a.y
    z=nil --We leave z=nil, so the New function takes care of the 2D character.
  end
  
  local c=VECTOR:New(x, y, z)
   
  return c
end

--- Get length/norm/magnitude of this vector.
-- @param #VECTOR self
-- @return #number Length of vector.
function VECTOR:GetLength()

  local l=math.sqrt(self.x*self.x+self.y*self.y+self.z*self.z)

  return l
end

--- Get heading of vector.
-- Note that a heading of
--  
-- * 000° = North
-- * 090° = East
-- * 180° = South
-- * 270° = West.
-- 
-- @param #VECTOR self
-- @param #boolean To360 If `true` or `nil`, adjust heading to [0,360) range. If `false`, the heading is in (-180,180].
-- @return #number Heading in degrees.
function VECTOR:GetHeading(To360)

  -- Heading in degrees in (-180,180].
  local heading=math.deg(math.atan2(self.z, self.x))

  if To360==nil or To360==true then
    -- Adjust heading so it is in [0,360).
    heading=UTILS.AdjustHeading360(heading)
  end

  return heading
end

--- Get the heading from this vector to another given vector.
-- @param #VECTOR self
-- @param #VECTOR Vector Vector to which the heading is requested. Also accepts a DCS#Vec2, DCS#Vec3 or COORDINATE.
-- @return #number Heading from this vector to the other vector in degrees in [0,360).
function VECTOR:GetHeadingTo(Vector)

  -- Get directional vector from this vector to the given vector.
  local a=self:GetDirectionalVectorTo(Vector)
  
  -- Get heading of directional vector.
  local heading=math.deg(math.atan2(a.z, a.x))  
  
  -- Adjust heading so it is in [0,360).
  heading=UTILS.AdjustHeading360(heading)
  
  return heading
end

--- Get the heading from a given vector to this vector.
-- @param #VECTOR self
-- @param #VECTOR Vector Vector from which the heading is requested. Also accepts a DCS#Vec2, DCS#Vec3 or COORDINATE.
-- @return #number Heading from the other vector to this vector in degrees in [0,360).
function VECTOR:GetHeadingFrom(Vector)

  -- Get directional vector from given vector to this vector.
  local a=self:GetDirectionalVectorFrom(Vector)
  
  -- Get heading of directional vector.
  local heading=math.deg(math.atan2(a.z, a.x))

  -- Adjust heading so it is in [0,360).
  heading=UTILS.AdjustHeading360(heading)
  
  return heading
end


--- Get latitude and longitude of this vector.
-- @param #VECTOR self
-- @return #number Latitude in decimal degrees (DD).
-- @return #number Longitude in decimal degrees (DD).
function VECTOR:GetLatitudeLongitude()

  local vec3=self:GetVec3()

  local latitude, longitude, altitude=coord.LOtoLL(vec3)
  
  return latitude, longitude
end


--- Get MGRS information of this vector.
-- 
-- `MGRS = {UTMZone = string, MGRSDigraph = string, Easting = number, Northing = number}`
-- 
-- @param #VECTOR self
-- @return #table MGRS table with `UTMZone`, `MGRSDigraph`, `Easting` and `Northing` keys.
function VECTOR:GetMGRS()

  local lat, long=self:GetLatitudeLongitude()

  local mgrs=coord.LLtoMGRS(lat, long)

  -- Example table returned by coord.LLtoMGRS
  --[[
  MGRS = {
    UTMZone = string,
    MGRSDigraph = string,
    Easting = number,
    Northing = number
  }
  ]]
  
  return mgrs
end

--- Get the shortest signed heading change from this vector to another vector.
-- Positive values turn clockwise. A half-turn returns -180 degrees.
-- @param #VECTOR self
-- @param #VECTOR Vector The vector giving the target heading.
-- @return #number Heading change in degrees in the range [-180, 180).
function VECTOR:GetHeadingDelta(Vector)

  local fromHeading=self:GetHeading(false)
  local toHeading=Vector:GetHeading(false)
  local delta=toHeading-fromHeading

  return (delta+180)%360-180
end

--- Interpolate from this vector to the destination.
-- With a Vec2 destination, the result uses this vector's altitude.
-- @param #VECTOR self
-- @param #VECTOR Vector The destination vector. Also accepts a DCS#Vec2 or DCS#Vec3.
-- @param #number Fraction (Optional) Fraction along the segment from 0 to 1. Defaults to 0.5.
-- @return #VECTOR A new vector at the interpolated position.
function VECTOR:GetIntermediateVector(Vector, Fraction)

  local fraction=Fraction or 0.5
  local offset=self:GetDirectionalVectorTo(Vector)*fraction

  return self+offset
end



--- Set length/norm/magnitude of this vector. A zero vector stays zero.
-- @param #VECTOR self
-- @param #number Length Desired length of vector.
-- @return #VECTOR self
function VECTOR:SetLength(Length)

  -- Normalize this vector to a length of 1.
  self:Normalize()
  
  -- Scale the vector to the desired length.
  local v=self*Length
  
  -- Replace with scaled version.
  self:Replace(v)
  
  return self
end

--- Set x-component of vector. The x-axis points to the North.
-- @param #VECTOR self
-- @param #number x (Optional) Value of x. Default 0.
-- @return #VECTOR self
function VECTOR:SetX(x)
  self.x=x or 0
  return self
end

--- Set y-component of vector. The y-axis points upwards and describes the altitude above mean sea level.
-- @param #VECTOR self
-- @param #number y (Optional) Value of y. Default land/surface height at this point.
-- @return #VECTOR self
function VECTOR:SetY(y)

  if y==nil then
    y=self:GetSurfaceHeight()
  end
  self.y=y
  return self
end

--- Set z-component of vector. The z-axis points to the East.
-- @param #VECTOR self
-- @param #number z (Optional) Value of z. Default 0.
-- @return #VECTOR self
function VECTOR:SetZ(z)
  self.z=z or 0
  return self
end


--- Add a vector to this vector in place. This function works for DCS#Vec2, DCS#Vec3, VECTOR and COORDINATE objects.
-- A DCS#Vec2 leaves the altitude unchanged. To get a new vector from two VECTORs, use the `+` operator.
-- @param #VECTOR self
-- @param DCS#Vec3 Vec Vector to add. Can also be a DCS#Vec2, DCS#Vec3, COORDINATE or VECTOR object.
-- @return #VECTOR self
function VECTOR:AddVec(Vec)

  self.x=self.x+Vec.x
  
  if Vec.z then
    self.y=self.y+Vec.y
    self.z=self.z+Vec.z
  else
    -- Vec is 2D ==> we take its y-component.
    self.z=self.z+Vec.y  
  end
  
  return self
end

--- Subtract a vector from this vector in place. This function works for DCS#Vec2, DCS#Vec3, VECTOR and COORDINATE objects.
-- A DCS#Vec2 leaves the altitude unchanged. To get a new vector from two VECTORs, use the `-` operator.
-- @param #VECTOR self
-- @param DCS#Vec3 Vec Vector to subtract. Can also be a DCS#Vec2, DCS#Vec3, COORDINATE or VECTOR object.
-- @return #VECTOR self
function VECTOR:SubVec(Vec)

  self.x=self.x-Vec.x
  
  if Vec.z then
    self.y=self.y-Vec.y
    self.z=self.z-Vec.z
  else
    -- Vec is 2D ==> we take its y-component.
    self.z=self.z-Vec.y  
  end
   
  return self
end

--- Calculate the dot product of this VECTOR with another vector. This function works for DCS#Vec2, DCS#Vec3, VECTOR and COORDINATE objects.
-- A DCS#Vec2 only uses the horizontal components.
-- @param #VECTOR self
-- @param DCS#Vec3 Vec The other vector. Can also be a DCS#Vec2, DCS#Vec3, COORDINATE or VECTOR object.
-- @return #number Dot product Sum_i(a[i]*b[i]). Note that this is a **scalar** and not a vector any more!
function VECTOR:Dot(Vec)

  local dot=self.x*Vec.x
  if Vec.z then
    dot=dot+self.y*Vec.y+self.z*Vec.z
  else
    -- Vec is 2D ==> we take its y-component for z.
    dot=dot+self.z*Vec.y
  end
   
  return dot
end

--- Calculate the cross product of this VECTOR with another vector.
-- @param #VECTOR self
-- @param DCS#Vec3 Vec The right-hand operand. Also accepts a DCS#Vec2, VECTOR, or COORDINATE.
-- @return #VECTOR The cross product as a new vector. Both operands are unchanged.
function VECTOR:Rot(Vec)

  local vx, vy, vz=Vec.x, Vec.y, Vec.z
  if vz==nil then
    -- Map a DCS Vec2 to the x-z plane at zero altitude.
    vy, vz=0, vy
  end

  local x=self.y*vz-self.z*vy
  local y=self.z*vx-self.x*vz
  local z=self.x*vy-self.y*vx

  return VECTOR:New(x, y, z)
end


--- Get a copy of this vector. The copy gets its own `uid`.
-- @param #VECTOR self
-- @return #VECTOR Copy of the vector.
function VECTOR:Copy()
  
  local c=VECTOR:New(self.x, self.y, self.z)
   
  return c
end

--- Replace the components of this vector with those of another one.
-- If the given vector is a DCS#Vec2, only the horizontal components are replaced unless `Project2D` is set.
-- @param #VECTOR self
-- @param #VECTOR Vector The vector that is used to replace this vector. Also accepts a DCS#Vec2, DCS#Vec3 or COORDINATE.
-- @param #boolean Project2D (Optional) If `true` and the given vector is 2D, the altitude is set to 0. Otherwise, `y` stays unchanged.
-- @return #VECTOR self updated
function VECTOR:Replace(Vector, Project2D)
  
  self.x=Vector.x
  
  if Vector.z then
    -- Given vector is 3D
    self.y=Vector.y
    self.z=Vector.z
  else
    -- Given vector is 2D
    if Project2D then
      self.y=0
    end
    self.z=Vector.y
  end

  return self
end

--- Normalize this vector so that it has a length of 1. A zero vector stays zero.
-- @param #VECTOR self
-- @return #VECTOR self
function VECTOR:Normalize()

  local l=self:GetLength()
  
  if l~=0 then
    self:Replace(self/l)
  end
   
  return self
end

--- Translate the vector horizontally by a given distance and heading. The altitude `y` stays unchanged.
-- @param #VECTOR self
-- @param #number Distance (Optional) Distance in meters. Default 1000 meters.
-- @param #number Heading (Optional) Heading angle in degrees. Default 0° = North.
-- @param #boolean Copy (Optional) If `true`, translate a copy and leave this vector unchanged.
-- @return #VECTOR This vector or the translated copy.
function VECTOR:Translate(Distance, Heading, Copy)

  -- Set default distance if not passed.
  Distance=Distance or 1000

  -- Angle in rad.
  local alpha = math.rad(Heading or 0)
  
  -- Create a copy if requested.
  local vector=Copy and self:Copy() or self

  -- Set new coordinates.
  vector.x = Distance * math.cos(alpha) + vector.x  -- New x
  vector.z = Distance * math.sin(alpha) + vector.z  -- New z
     
  return vector
end

--- Rotate the VECTOR clockwise (seen from above) in the horizontal (x,z) plane. The altitude `y` stays unchanged.
-- @param #VECTOR self
-- @param #number Angle (Optional) Rotation angle in degrees. Default 0.
-- @param #boolean Copy (Optional) If `true`, rotate a copy and leave this vector unchanged.
-- @return #VECTOR This vector or the rotated copy.
function VECTOR:Rotate2D(Angle, Copy)

  -- Angle in rad.
  local phi = -math.rad(Angle or 0)

  -- Sin/Cos of angle.
  local sinPhi = math.sin(phi)
  local cosPhi = math.cos(phi)
  
  -- Get more convenient notation.
  local X=self.z
  local Y=self.x
  
  -- Apply rotation matrix.
  local z = X*cosPhi - Y*sinPhi 
  local x = X*sinPhi + Y*cosPhi
  
  -- Create new vector.
  if Copy then
    local vector=VECTOR:New(x, self.y, z)
    return vector
  else
    self:SetX(x)
    self:SetZ(z)
    return self
  end
end



--- Provides an MGRS string.
-- @param #VECTOR self
-- @param Core.Settings#SETTINGS Settings (Optional) Settings providing `MGRS_Accuracy`. Default is the global `_SETTINGS`.
-- @return #string The MGRS text.
function VECTOR:ToStringMGRS(Settings)

  -- Get Accuracy.
  local MGRS_Accuracy = Settings and Settings.MGRS_Accuracy or _SETTINGS.MGRS_Accuracy

  local text="MGRS " .. UTILS.tostringMGRS( self:GetMGRS(), MGRS_Accuracy )
  
  return text
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- DCS API Wrapper Functions
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Get the surface type at the vector.
-- 
-- * LAND = 1
-- * SHALLOW_WATER = 2
-- * WATER = 3
-- * ROAD = 4
-- * RUNWAY = 5
-- 
-- @param #VECTOR self
-- @return #number Surface type
function VECTOR:GetSurfaceType()

  local vec2=self:GetVec2()
  
  local s=land.getSurfaceType(vec2)
   
  return s
end


--- Get the name of the surface type at the vector.
-- The name is the key in `land.SurfaceType`: `LAND`, `SHALLOW_WATER`, `WATER`, `ROAD` or `RUNWAY`.
-- @param #VECTOR self
-- @return #string Surface type name, or `"unknown"` if DCS returns a type not listed in `land.SurfaceType`.
function VECTOR:GetSurfaceTypeName()

  local vec2=self:GetVec2()
  
  local s=land.getSurfaceType(vec2)
  
  for name,id in pairs(land.SurfaceType) do
    if id==s then
      return name
    end
  end
   
  return "unknown"
end

--- Check if a given vector has line of sight with this vector.
-- @param #VECTOR self
-- @param #VECTOR Vec The other vector. Also accepts a DCS#Vec3 or COORDINATE. A DCS#Vec2 uses the terrain height.
-- @return #boolean True if there is line of sight between the vectors.
function VECTOR:IsVisible(Vec)

  local origin=self:GetVec3()

  local target={x=Vec.x, y=Vec.y, z=Vec.z}
  if Vec.z==nil then
    -- Place the horizontal Vec2 target at its terrain height.
    target={x=Vec.x, y=land.getHeight(Vec), z=Vec.y}
  end

  return land.isVisible(origin, target)
end

--- Get the closest point on a road.
-- @param #VECTOR self
-- @return #VECTOR Closest point on a road with altitude 0, or nil if DCS returns no point.
function VECTOR:GetClosestRoad()

  local vec2=self:GetVec2()

  local x,y=land.getClosestPointOnRoads('roads', vec2.x, vec2.y)
  
  local road=nil  
  if x and y then
    road=VECTOR:New(x, y)
  end

  return road
end

--- Get the closest point on a railroad.
-- @param #VECTOR self
-- @return #VECTOR Closest point on a railroad with altitude 0, or nil if DCS returns no point.
function VECTOR:GetClosestRailroad()

  local vec2=self:GetVec2()

  local x,y=land.getClosestPointOnRoads('railroads', vec2.x, vec2.y)
  
  local road=nil  
  if x and y then
    road=VECTOR:New(x, y)
  end

  return road
end


--- Get the path on roads from this vector to a given other vector.
-- @param #VECTOR self
-- @param #VECTOR Vec The destination vector. Also accepts a DCS#Vec2, DCS#Vec3 or any MOOSE object with a `GetVec2` method, such as a COORDINATE, ZONE or UNIT.
-- @return Core.Pathline#PATHLINE Pathline with points on road, or nil if no path is found or the destination has no position.
function VECTOR:GetPathOnRoad(Vec)

  local vec1=self:GetVec2()

  local destination
  if Vec.GetVec2 then
    -- MOOSE objects such as ZONE, UNIT or COORDINATE.
    destination=Vec:GetVec2()
  else
    -- Plain DCS tables. The east coordinate is z in 3D and y in 2D.
    destination={x=Vec.x, y=Vec.z or Vec.y}
  end
  if destination==nil then
    return nil
  end

  local vec2points=land.findPathOnRoads("roads", vec1.x, vec1.y, destination.x, destination.y)
  
  local path=nil  
  if vec2points then    
    path=PATHLINE:NewFromVec2Array("Road", vec2points)
  end

  return path
end


--- Get the terrain profile from this vector to the destination.
-- @param #VECTOR self
-- @param DCS#Vec3 Destination The destination as a Vec3 or VECTOR. A DCS#Vec2 uses the terrain height.
-- @return Core.Pathline#PATHLINE The profile as a pathline, or nil if no profile is available.
function VECTOR:GetProfile(Destination)

  local origin=self:GetVec3()
  local target=Destination
  if Destination.z==nil then
    -- Place the horizontal Vec2 destination at its terrain height.
    target={x=Destination.x, y=land.getHeight(Destination), z=Destination.y}
  end

  local points=land.profile(origin, target)
  if points then
    return PATHLINE:NewFromVec3Array("Profile", points)
  end

  return nil
end

--- Returns the point where a ray from this vector in the given direction intercepts the terrain within a specified distance.
-- @param #VECTOR self
-- @param DCS#Vec3 DirectionVector Directional vector of any length. It is normalized before it is passed to DCS and stays unchanged.
-- @param #number Distance (Optional) Maximum ray length in meters. Default 1000 m.
-- @return #VECTOR Intercept vector. Can be `nil` if no intercept point is found.
function VECTOR:GetInterceptPoint(DirectionVector, Distance)

  local vec3=self:GetVec3()

  -- DCS expects a normalized direction.
  local direction=VECTOR:NewFromVec(DirectionVector):Normalize():GetVec3()

  local ip3=land.getIP(vec3, direction, Distance or 1000) --DCS#Vec3
  
  local ipvector=nil
  
  if ip3 then
    ipvector=VECTOR:New(ip3.x, ip3.y , ip3.z)
  end

  return ipvector
end

--- Returns the land height at the 2D position of this vector.
-- @param #VECTOR self
-- @return #number Height above mean sea level in meters.
function VECTOR:GetSurfaceHeight()

  local vec2=self:GetVec2()

  local h=land.getHeight(vec2)
  
  return h
end


--- Returns the surface height and the water depth at the 2D position of this vector.
-- @param #VECTOR self
-- @return #number Surface height above mean sea level in meters.
-- @return #number Water depth (positive) at this point in meters.
function VECTOR:GetSurfaceHeightAndDepth()

  local vec2=self:GetVec2()

  local h,d=land.getSurfaceHeightWithSeabed(vec2)

  return h,d
end

--- Returns the wind velocity vector at this vector. Turbulence can optionally be included.
-- @param #VECTOR self
-- @param #boolean WithTurbulence (Optional) If `true`, return wind including turbulence.
-- @return #VECTOR Velocity 3D vector [m/s] the wind is blowing to.
function VECTOR:GetWindVector(WithTurbulence)

  local vec3=self:GetVec3()

  local wind=nil
  if WithTurbulence then
    wind=atmosphere.getWindWithTurbulence(vec3)
    
  else
    wind=atmosphere.getWind(vec3)
  end
  
  local vector=VECTOR:NewFromVec(wind)

  return vector
end

--- Returns the temperature and pressure at this vector.
-- @param #VECTOR self
-- @return #number Temperature in Kelvin.
-- @return #number Pressure in Pascals.
function VECTOR:GetTemperatureAndPressure()

  local vec3=self:GetVec3()

  local t,p=atmosphere.getTemperatureAndPressure(vec3)

  return t,p
end

--- Returns the temperature and pressure at this vector.
-- Kept for compatibility. Use @{#VECTOR.GetTemperatureAndPressure} instead.
-- @param #VECTOR self
-- @return #number Temperature in Kelvin.
-- @return #number Pressure in Pascals.
function VECTOR:GetTemperaturAndPressure()
  return self:GetTemperatureAndPressure()
end

local smokeEffectId=0

local function nextSmokeEffectName(effect, vectorId)
  smokeEffectId=smokeEffectId+1
  return string.format("Vector-%s-%d-%d", effect, vectorId, smokeEffectId)
end

--- Creates a smoke at this vector.
-- @param #VECTOR self
-- @param #number Color (Optional) Color of the smoke, see `SMOKECOLOR`: 0=Green, 1=Red, 2=White, 3=Orange, 4=Blue. Default 0.
-- @param #number Duration (Optional) Duration of the smoke in seconds. Default: no automatic stop.
-- @return #string Unique name of this smoke effect. Pass it to StopSmoke to stop the effect.
function VECTOR:Smoke(Color, Duration)

  local vec3=self:GetVec3()
  
  Color=Color or 0

  local name=nextSmokeEffectName("Smoke", self.uid)
  
  -- Create smoke at this position
  trigger.action.smoke(vec3, Color, name)
  
  if Duration and Duration>0 then
    self:StopSmoke(name, Duration)
  end

  return name
end


--- Creates a large smoke and fire effect of a specified type and density at this vector.
-- 
-- * 1 = small smoke and fire
-- * 2 = medium smoke and fire
-- * 3 = large smoke and fire
-- * 4 = huge smoke and fire
-- * 5 = small smoke
-- * 6 = medium smoke 
-- * 7 = large smoke
-- * 8 = huge smoke
-- 
-- @param #VECTOR self
-- @param #number Preset (Optional) Preset of smoke. Default `BIGSMOKEPRESET.LargeSmokeAndFire`.
-- @param #number Density (Optional) Density between [0,1]. Default 0.5.
-- @param #number Duration (Optional) Duration of the smoke and fire in seconds. Default: no automatic stop.
-- @return #string Unique name of this smoke and fire effect. Pass it to StopSmoke to stop the effect.
function VECTOR:SmokeAndFire(Preset, Density, Duration)

  Preset=Preset or BIGSMOKEPRESET.LargeSmokeAndFire
  Density=Density or 0.5

  local vec3=self:GetVec3()
  
  local name=nextSmokeEffectName("Fire", self.uid)

  trigger.action.effectSmokeBig(vec3, Preset, Density, name)
  
  if Duration and Duration>0 then
    self:StopSmoke(name, Duration)
  end  

  return name
end

--- Stop smoke or fire effect.
-- @param #VECTOR self
-- @param #string Name Name of the effect as returned by @{#VECTOR.Smoke} or @{#VECTOR.SmokeAndFire}.
-- @param #number Delay (Optional) Delay in seconds before the effect is stopped. Default: stop immediately.
-- @return #VECTOR self
function VECTOR:StopSmoke(Name, Delay)

  if Delay and Delay>0 then
    TIMER:New(VECTOR.StopSmoke, self, Name):Start(Delay)
  else
    if Name then
      trigger.action.effectSmokeStop(Name)
    else
      env.error(string.format("No name provided in VECTOR.StopSmoke function!"))
    end
  end
  
  return self
end


--- Creates an illumination bomb at this vector.
-- @param #VECTOR self
-- @param #number Power (Optional) The power in Candela (cd). Should be between 1 and 1000000. Default 1000 cd.
-- @param #number Altitude (Optional) Altitude [m] at which the illumination bomb is created. Default is the altitude of this vector.
-- @return #VECTOR self
function VECTOR:IlluminationBomb(Power, Altitude)

  local vec3=self:GetVec3()
  
  if Altitude then
    vec3.y=Altitude
  end

  -- Create an illumination bomb.
  trigger.action.illuminationBomb(vec3, Power or 1000)

  return self
end

--- Creates an explosion at this vector with the specified power.
-- @param #VECTOR self
-- @param #number Power (Optional) The power in kg TNT. Default 100 kg.
-- @return #VECTOR self
function VECTOR:Explosion(Power)

  local vec3=self:GetVec3()

  trigger.action.explosion(vec3, Power or 100)

  return self
end

--- Creates a signal flare at this vector in the specified color. The flare will be launched in the direction of the azimuth angle.
-- @param #VECTOR self
-- @param #number Color (Optional) Color of the flare, see `FLARECOLOR`: 0=Green, 1=Red, 2=White, 3=Yellow. Default 0.
-- @param #number Azimuth (Optional) Azimuth angle in degrees. Default 0.
-- @return #VECTOR self
function VECTOR:Flare(Color, Azimuth)

  local vec3=self:GetVec3()

  trigger.action.signalFlare(vec3, Color or 0, math.rad(Azimuth or 0))

  return self
end


--- Creates an arrow on the F10 map from this vector to the given vector.
-- DCS draws the arrowhead at the first point passed to `trigger.action.arrowToAll`, so the given vector is passed first, as in @{Core.Point#COORDINATE.ArrowToAll}.
-- @param #VECTOR self
-- @param #VECTOR Vector The vector the arrow points to.
-- @param #number Coalition (Optional) Coalition Id: -1=All, 0=Neutral, 1=Red, 2=Blue. Default -1.
-- @param #table Color (Optional) RGB color with alpha {r, g, b, alpha}. Default {1, 0, 0, 0.7}.
-- @param #table FillColor (Optional) RGB color with alpha {r, g, b, alpha}. Default {1, 0, 0, 0.5}.
-- @param #number LineType (Optional) Line type: 0=No line, 1=Solid, 2=Dashed, 3=Dotted, 4=Dot Dash, 5=Long Dash, 6=Two Dash. Default 1.
-- @return #number Marker ID. Can be used to remove the drawing.
function VECTOR:ArrowTo(Vector, Coalition, Color, FillColor, LineType)

  local vec3End=self:GetVec3()
  local vec3Start=Vector:GetVec3()
  
  local id=UTILS.GetMarkID()
  
  Coalition=Coalition or -1
  Color=Color or {1,0,0,0.7}
  FillColor=FillColor or {1,0,0,0.5}
  LineType=LineType or 1
  
  local readOnly=false
  
  trigger.action.arrowToAll(Coalition , id, vec3Start, vec3End, Color, FillColor , LineType, readOnly, "")

  return id
end


--- Create mark on F10 map.
-- @param #VECTOR self
-- @param #string MarkText Free format text of the mark.
-- @param #number Recipient (Optional) Recipient of the mark: -1=All (default), 0=Neutral, 1=Red, 2=Blue. Can also be a `GROUP` object.
-- @param #boolean ReadOnly (Optional) Mark is readonly and cannot be removed by users. Default false.
-- @return #number Mark ID, or nil if the recipient is unknown.
function VECTOR:Mark(MarkText, Recipient, ReadOnly)

  Recipient=Recipient or -1

  if type(Recipient)=="number" then

    local sides={[0]=coalition.side.NEUTRAL, [1]=coalition.side.RED, [2]=coalition.side.BLUE}
    if Recipient~=-1 and sides[Recipient]==nil then
      env.error(string.format("VECTOR.Mark: Unknown recipient %s. Expected -1, 0, 1, 2 or a GROUP.", tostring(Recipient)))
      return nil
    end

    local MarkID = UTILS.GetMarkID()

    if Recipient==-1 then
      trigger.action.markToAll(MarkID, MarkText, self:GetVec3(), ReadOnly, "")
    else
      trigger.action.markToCoalition(MarkID, MarkText, self:GetVec3(), sides[Recipient], ReadOnly, "")
    end

    return MarkID
      
  elseif type(Recipient)=="table" then
  
    local MarkID = UTILS.GetMarkID()
    
    local group=Recipient --Wrapper.Group#GROUP
    
    trigger.action.markToGroup( MarkID, MarkText, self:GetVec3(), group:GetID(), ReadOnly, "")
    
    return MarkID
    
  end

  return nil
end


-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Private Functions
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Check if passed object is a Vector.
-- @param #table t The object to be tested. 
-- @return #boolean Returns `true` if `t` is a #VECTOR and `false` otherwise.
function VECTOR._IsVector(t)
  return getmetatable(t) == VECTOR
end

--- Meta function to add vectors together.
-- @param #VECTOR a Vector a.
-- @param #VECTOR b Vector b.
-- @return #VECTOR Returns a new VECTOR c with c[i]=a[i]+b[i] for i=x,y,z.
function VECTOR.__add(a,b)

  assert(VECTOR._IsVector(a) and VECTOR._IsVector(b), "ERROR in VECTOR.__add: wrong argument types! (expected <vector> and <vector>)")
  
  local c=VECTOR:New(a.x+b.x, a.y+b.y, a.z+b.z)
  
  return c
end

--- Meta function to subtract vectors.
-- @param #VECTOR a Vector a.
-- @param #VECTOR b Vector b.
-- @return #VECTOR Returns a new VECTOR c with c[i]=a[i]-b[i] for i=x,y,z.
function VECTOR.__sub(a,b)

  assert(VECTOR._IsVector(a) and VECTOR._IsVector(b), "ERROR in VECTOR.__sub: wrong argument types: (expected <vector> and <vector>)")
  
  local c=VECTOR:New(a.x-b.x, a.y-b.y, a.z-b.z)
   
  return c
end


--- Meta function to multiply a vector by a scalar or, component by component, by another vector.
-- This is not the dot product, see @{#VECTOR.Dot}.
-- @param #VECTOR a Vector a. Can also be a #number.
-- @param #VECTOR b Vector b. Can also be a #number.
-- @return #VECTOR Returns a new VECTOR c with c[i]=s*v[i] for a scalar or c[i]=a[i]*b[i] for two vectors, for i=x,y,z.
function VECTOR.__mul(a, b)

  local c=nil --#VECTOR
  
  if type(a)=='number' then
    c=VECTOR:New(a*b.x, a*b.y, a*b.z)
  elseif type(b)=='number' then
    c=VECTOR:New(b*a.x, b*a.y, b*a.z)
  else
    c=VECTOR:New(a.x*b.x, a.y*b.y, a.z*b.z)
  end
   
  return c
end

--- Meta function for dividing a vector by a scalar or by another vector.
-- @param #VECTOR a Vector a.
-- @param #VECTOR b Vector b. Can also be a #number.
-- @return #VECTOR Returns a new VECTOR c with c[i]=a[i]/b or c[i]=a[i]/b[i] for i=x,y,z.
function VECTOR.__div(a, b)

  assert(VECTOR._IsVector(a) and (type(b) == "number" or VECTOR._IsVector(b)), "div: wrong argument types (expected <vector> and (<number> or <vector>))")

  local c=nil --#VECTOR

  if type(b) == "number" then
    c=VECTOR:New(a.x/b, a.y/b, a.z/b)
  else
    c=VECTOR:New(a.x/b.x, a.y/b.y, a.z/b.z)
  end

  return c
end

--- Meta function to make vectors negative.
-- @param #VECTOR v Vector v.
-- @return #VECTOR Returns a new VECTOR c with c[i]=-v[i] for i=x,y,z.
function VECTOR.__unm(v)
  local c=VECTOR:New(-v.x, -v.y, -v.z)
  return c
end

--- Meta function to check if two vectors are equal.
-- @param #VECTOR a Vector a.
-- @param #VECTOR b Vector b.
-- @return #boolean If `true`, all components are exactly equal. Use @{#VECTOR.GetDistance} with a tolerance for computed positions.
function VECTOR.__eq(a, b)
  return a.x==b.x and a.y==b.y and a.z==b.z
end


--- Meta function to change how vectors appear as string.
-- @param #VECTOR self
-- @return #string String representation of vector.
function VECTOR:__tostring()
  local text=string.format("VECTOR: x=%.1f, y=%.1f, z=%.1f |v|=%.1f Phi=%4.1f°", self.x, self.y, self.z, self:GetLength(), self:GetHeading(false))
  return text
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
