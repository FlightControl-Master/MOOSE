--- **Core** - Path from A to B.
--
-- **Main Features:**
--
--    * Build a path from an ordered list of points or a Mission Editor line drawing.
--    * Measure the path and display its segments and points on the F10 map.
--
-- ===
--
-- ### Author: **funkyfranky**
-- 
-- ===
-- @module Core.Pathline
-- @image CORE_Pathline.png


--- PATHLINE class.
-- @type PATHLINE
-- @field #string ClassName Name of the class.
-- @field #string lid Class id string for output to DCS log file.
-- @field #string name Name of the path line.
-- @field #table points Ordered list of @{#PATHLINE.Point} records defining the path.
-- @extends Core.Base#BASE

--- *The shortest distance between two points is a straight line.* -- Archimedes
--
-- ===
--
-- # The PATHLINE Concept
-- 
-- A pathline is a sequence of points connected by straight segments. Each point stores its 2D and 3D positions, surface type, surface height, and water depth.
--
-- # Constructor
--
-- Use @{#PATHLINE.New}() for an empty path and @{#PATHLINE.AddPointFromVec2}() or @{#PATHLINE.AddPointFromVec3}() to append points.
-- Use @{#PATHLINE.NewFromVec2Array}() or @{#PATHLINE.NewFromVec3Array}() to create a path from an existing array of positions.
--
-- # Line Drawings
--
-- In the Mission Editor Draw panel, select **Line** and choose **Segments**, **Segment**, or **Free**.
-- MOOSE registers drawings with at least two points. Use @{#PATHLINE.FindByName}() with the name assigned in the Draw panel.
-- For a closed drawing, MOOSE repeats the first point at the end if needed, so drawing and measuring the path include the closing segment.
--
-- # F10 Map
--
-- Use @{#PATHLINE.DrawLine}() to draw or replace the path's line segments and @{#PATHLINE.UnDrawLine}() to remove them.
-- Use @{#PATHLINE.MarkPoints}() to label points with their surface type, surface height, and water depth. Pass `false` to remove those labels.
--
-- @field #PATHLINE
PATHLINE = {
  ClassName      = "PATHLINE",
  lid            =   nil,
  points         =    {},
}

--- Point on the pathline.
-- @type PATHLINE.Point
-- @field DCS#Vec3 vec3 3D position.
-- @field DCS#Vec2 vec2 2D position.
-- @field #number surfaceType Surface type.
-- @field #number landHeight Surface height in meters.
-- @field #number depth Water depth in meters.
-- @field #number markerID Marker ID.
-- @field #number lineID Line marker ID.


--- PATHLINE class version.
-- @field #string version
PATHLINE.version="0.2.0"

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- TODO list
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- TODO: A lot...

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Constructor
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Create an empty pathline.
-- @param #PATHLINE self
-- @param #string Name (Optional) Path name. Defaults to `"Unknown Path"`.
-- @return #PATHLINE self
function PATHLINE:New(Name)

  -- Inherit everything from BASE class.
  local self=BASE:Inherit(self, BASE:New()) --#PATHLINE
  
  self.name=Name or "Unknown Path"

  self.lid=string.format("PATHLINE %s | ", self.name)

  -- Start without points, also if New is called on an existing pathline.
  self.points={}

  return self
end

--- Create a pathline from a list of 2D points. The altitude of each point is taken from the terrain.
-- @param #PATHLINE self
-- @param #string Name (Optional) Path name. Pass `nil` to use `"Unknown Path"`.
-- @param #table Vec2Array Ordered array of DCS#Vec2 positions.
-- @return #PATHLINE self
function PATHLINE:NewFromVec2Array(Name, Vec2Array)

  local self=PATHLINE:New(Name)

  for i=1,#Vec2Array do
    self:AddPointFromVec2(Vec2Array[i])
  end

  return self
end

--- Create a pathline from a list of 3D points, preserving their altitudes.
-- @param #PATHLINE self
-- @param #string Name (Optional) Path name. Pass `nil` to use `"Unknown Path"`.
-- @param #table Vec3Array Ordered array of DCS#Vec3 positions.
-- @return #PATHLINE self
function PATHLINE:NewFromVec3Array(Name, Vec3Array)

  local self=PATHLINE:New(Name)

  for i=1,#Vec3Array do
    self:AddPointFromVec3(Vec3Array[i])
  end

  return self
end

-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- User functions
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Look up a registered pathline by name.
-- @param #PATHLINE self
-- @param #string Name The name of the pathline.
-- @return #PATHLINE The registered pathline, or `nil` if the name was not found.
function PATHLINE:FindByName(Name)
  local pathline = _DATABASE:FindPathline(Name)
  return pathline
end



--- Add a point to the path from a given 2D position. The third dimension is determined from the land height.
-- @param #PATHLINE self
-- @param DCS#Vec2 Vec2 The 2D vector (x,y) to add.
-- @return #PATHLINE self
function PATHLINE:AddPointFromVec2(Vec2)

  if Vec2 then
  
    local point=self:_CreatePoint(Vec2)

    table.insert(self.points, point)
    
  end
  
  return self
end

--- Add a point to the path from a given 3D position.
-- @param #PATHLINE self
-- @param DCS#Vec3 Vec3 The 3D vector (x,y,z) to add.
-- @return #PATHLINE self
function PATHLINE:AddPointFromVec3(Vec3)

  if Vec3 then
  
    local point=self:_CreatePoint(Vec3)

    table.insert(self.points, point)
    
  end
  
  return self
end

--- Get name of pathline.
-- @param #PATHLINE self
-- @return #string Name of the pathline.
function PATHLINE:GetName()  
  return self.name
end

--- Get number of points.
-- @param #PATHLINE self
-- @return #number Number of points.
function PATHLINE:GetNumberOfPoints()
  local N=#self.points
  return N
end

--- Return the path's stored point records, including positions and surface data.
-- @param #PATHLINE self
-- @return #list<#PATHLINE.Point> Point records in path order.
function PATHLINE:GetPoints()  
  return self.points
end

--- Get the 3D positions in path order.
-- @param #PATHLINE self
-- @return #list<DCS#Vec3> List of stored 3D positions.
function PATHLINE:GetPoints3D()

  local vecs={}
  
  for _,_point in ipairs(self.points) do
    local point=_point --#PATHLINE.Point
    table.insert(vecs, point.vec3)
  end

  return vecs
end

--- Get the 2D positions in path order.
-- @param #PATHLINE self
-- @return #list<DCS#Vec2> List of stored 2D positions.
function PATHLINE:GetPoints2D()

  local vecs={}
  
  for _,_point in ipairs(self.points) do
    local point=_point --#PATHLINE.Point
    table.insert(vecs, point.vec2)
  end

  return vecs
end

--- Create a COORDINATE for each point in path order.
-- @param #PATHLINE self
-- @return #list<Core.Point#COORDINATE> List of newly created coordinates.
function PATHLINE:GetCoordinates()

  local vecs={}
  
  for _,_point in ipairs(self.points) do
    local point=_point --#PATHLINE.Point
    local coord=COORDINATE:NewFromVec3(point.vec3)
    table.insert(vecs,coord)
  end

  return vecs
end

--- Get the n-th point of the pathline.
-- @param #PATHLINE self
-- @param #number n (Optional) One-based point index. Defaults to `1`.
-- @return #PATHLINE.Point The point record, or `nil` if no point exists at that index.
function PATHLINE:GetPointFromIndex(n)

  local N=self:GetNumberOfPoints()
  
  n=n or 1

  local point=nil --#PATHLINE.Point
  
  if n>=1 and n<=N then
    point=self.points[n]
  else
    self:E(self.lid..string.format("ERROR: No point in pathline for N=%s", tostring(n)))
  end

  return point
end

--- Get the 3D position of the n-th point.
-- @param #PATHLINE self
-- @param #number n (Optional) One-based point index. Defaults to `1`.
-- @return DCS#Vec3 The 3D position, or `nil` if no point exists at that index.
function PATHLINE:GetPoint3DFromIndex(n)

  local point=self:GetPointFromIndex(n)
  
  if point then
    return point.vec3
  end
  
  return nil
end

--- Get the 2D position of the n-th point.
-- @param #PATHLINE self
-- @param #number n (Optional) One-based point index. Defaults to `1`.
-- @return DCS#Vec2 The 2D position, or `nil` if no point exists at that index.
function PATHLINE:GetPoint2DFromIndex(n)

  local point=self:GetPointFromIndex(n)
  
  if point then
    return point.vec2
  end
  
  return nil
end

--- Calculate the sum of the distances between consecutive points.
-- @param #PATHLINE self
-- @param #boolean Project2D (Optional) If `true`, use horizontal distances. Defaults to 3D distances.
-- @return #number Path length in meters, or `0` for a path with fewer than two points.
function PATHLINE:GetLength(Project2D)
  local l=0

  local np=#self.points

  for i=1,np-1 do
    local p1=self.points[i]   --#PATHLINE.Point
    local p2=self.points[i+1] --#PATHLINE.Point
    
    if Project2D then
      l=l+UTILS.VecDist2D(p1.vec2, p2.vec2)
    else
      l=l+UTILS.VecDist3D(p1.vec3, p2.vec3)
    end
    
  end
  
  return l
end


--- Draw, replace, or remove this path's point markers on the F10 map.
-- @param #PATHLINE self
-- @param #boolean Switch (Optional) Draw or replace point markers when `true`. Remove them when `false`. Defaults to `true`.
-- @return #PATHLINE self
function PATHLINE:MarkPoints(Switch)
  for i,_point in ipairs(self.points) do
    local point=_point --#PATHLINE.Point
    if Switch==false then
      
      if point.markerID then
        UTILS.RemoveMark(point.markerID)
        point.markerID=nil
      end
      
    else
    
      if point.markerID then
        UTILS.RemoveMark(point.markerID)
      end
    
      point.markerID=UTILS.GetMarkID()
      
      local text=string.format("Pathline %s: Point #%d\nSurface Type=%d\nHeight=%.1f m\nDepth=%.1f m", self.name, i, point.surfaceType, point.landHeight, point.depth)
      
      trigger.action.markToAll(point.markerID, text, point.vec3, false, "")
    
    end
  end
  return self
end

--- Draw this path on the F10 map and replace its existing line segments.
-- Segments already scheduled for removal by @{#PATHLINE.UnDrawLine}() remain visible until their delay expires.
-- Point markers are managed separately by @{#PATHLINE.MarkPoints}().
-- @param #PATHLINE self
-- @param #number Recipient (Optional) Coalition that can see the lines. Defaults to `-1` for all coalitions.
-- @param #table Color (Optional) RGB color with an alpha value. Defaults to `{1, 0, 0, 1.0}`.
-- @param #number LineType (Optional) Line style. Defaults to `1` for a solid line.
-- @return #PATHLINE self
function PATHLINE:DrawLine(Recipient, Color, LineType)
  
  -- Input
  Recipient= Recipient or -1
  Color= Color or {1,0,0, 1.0}
  LineType=LineType or 1
  local ReadOnly=false

  -- Remove lines drawn earlier, so they do not remain on the map without a reference.
  self:UnDrawLine()

  local np=#self.points

  for i=1,np-1 do
    local p1=self.points[i]   --#PATHLINE.Point
    local p2=self.points[i+1] --#PATHLINE.Point
    
    p1.lineID = UTILS.GetMarkID()
    
    trigger.action.lineToAll(Recipient, p1.lineID, p1.vec3, p2.vec3, Color, LineType, ReadOnly, "")
    
  end

  return self
end

--- Remove this path's line segments from the F10 map.
-- Delayed removal applies to the segments tracked at the time of this call. Redrawing creates new segments with their own IDs.
-- @param #PATHLINE self
-- @param #number Delay (Optional) Seconds to wait before removing these segments. Defaults to immediate removal.
-- @return #PATHLINE self
function PATHLINE:UnDrawLine(Delay)

  for _,_point in ipairs(self.points) do
    local p=_point   --#PATHLINE.Point
    if p.lineID then
      UTILS.RemoveMark(p.lineID, Delay)
      p.lineID=nil
    end    
  end

  return self
end


-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Private functions
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- Create a point of the pathline.
-- @param #PATHLINE self
-- @param DCS#Vec3 Vec Position vector. Can also be a DCS#Vec2 in which case the altitude at landheight is taken.
-- @return #PATHLINE.Point
function PATHLINE:_CreatePoint(Vec)

  local point={} --#PATHLINE.Point

  if Vec.z then
    -- Given vec is 3D
    point.vec3=UTILS.DeepCopy(Vec)
    point.vec2={x=Vec.x, y=Vec.z}
  else
    -- Given vec is 2D  
    point.vec2=UTILS.DeepCopy(Vec)
    point.vec3={x=Vec.x, y=land.getHeight(Vec), z=Vec.y}
  end

  -- Get surface type.
  point.surfaceType=land.getSurfaceType(point.vec2)
  
  -- Get land height and depth.
  point.landHeight, point.depth=land.getSurfaceHeightWithSeabed(point.vec2)
  
  point.markerID=nil

  return point
end


-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
