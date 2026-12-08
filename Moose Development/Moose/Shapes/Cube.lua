--- **Shapes** - CUBE class, a 3D box defined by 8 Vec3 points.
--
-- ### Author: **nielsvaes/coconutcockpit**
--
-- ===
-- @module Shapes.CUBE
-- @image MOOSE.JPG

--- CUBE class.
-- @type CUBE
-- @field #string ClassName Name of the class.
-- @field #table Points The 8 Vec3 corner points of the cube
-- @field #table Coords The 8 COORDINATEs of the corner points
-- @extends Shapes.SHAPE_BASE#SHAPE_BASE

--
-- ===

---
-- @field #CUBE
CUBE = {
    ClassName = "CUBE",
    Points = {},
    Coords = {}
}

--- Creates a new cube from 8 Vec3 points ({x=, y=, z=}, y is the altitude).
-- Points need to be added in the following order:
--
--   * p1 -> p4 make up the front face of the cube
--   * p5 -> p8 make up the back face of the cube
--   * p1 connects to p5, p2 to p6, p3 to p7, p4 to p8
--
--             8-----------7
--            /|          /|
--           / |         / |
--          4--+--------3  |
--          |  |        |  |
--          |  |        |  |
--          |  |        |  |
--          |  5--------+--6
--          | /         | /
--          |/          |/
--          1-----------2
--
-- @param #table p1 Point 1
-- @param #table p2 Point 2
-- @param #table p3 Point 3
-- @param #table p4 Point 4
-- @param #table p5 Point 5
-- @param #table p6 Point 6
-- @param #table p7 Point 7
-- @param #table p8 Point 8
-- @return #CUBE The new cube
function CUBE:New(p1, p2, p3, p4, p5, p6, p7, p8)
    -- Fix: inherit from a new SHAPE_BASE object (was the SHAPE_BASE class table itself, so all cubes shared MarkIDs etc. with the class).
    local self = BASE:Inherit(self, SHAPE_BASE:New())
    self.Points = {p1, p2, p3, p4, p5, p6, p7, p8}
    self.Coords = {}
    -- Fix: UTILS.spairs (was the global spairs, which does not exist, so CUBE:New always raised an error).
    for _, point in UTILS.spairs(self.Points) do
        table.insert(self.Coords, COORDINATE:NewFromVec3(point))
    end
    return self
end

--- Gets the center of the cube, the average of the 8 corner points.
-- @return #table The center as Vec3
function CUBE:GetCenter()
    local center = { x=0, y=0, z=0 }
    for _, point in pairs(self.Points) do
      center.x = center.x + point.x
      center.y = center.y + point.y
      center.z = center.z + point.z
    end

    center.x = center.x / 8
    center.y = center.y / 8
    center.z = center.z / 8
    return center
end

--- Checks if a Vec3 point is contained within the cube.
-- Note that this checks the axis-aligned bounding box of the 8 points, so it is only exact for cubes whose faces are aligned with the map axes.
-- @param #table point The Vec3 point to check
-- @param #table cube_points (Optional) 8 other Vec3 points if you're just using the CUBE class without an object of it
-- @return #boolean True if the point is contained, false otherwise
function CUBE:ContainsPoint(point, cube_points)
    cube_points = cube_points or self.Points
    local min_x, min_y, min_z = math.huge, math.huge, math.huge
    local max_x, max_y, max_z = -math.huge, -math.huge, -math.huge

    -- Find the minimum and maximum x, y, and z values of the cube points
    for _, p in ipairs(cube_points) do
        if p.x < min_x then min_x = p.x end
        if p.y < min_y then min_y = p.y end
        if p.z < min_z then min_z = p.z end
        if p.x > max_x then max_x = p.x end
        if p.y > max_y then max_y = p.y end
        if p.z > max_z then max_z = p.z end
    end

    return point.x >= min_x and point.x <= max_x and point.y >= min_y and point.y <= max_y and point.z >= min_z and point.z <= max_z
end
