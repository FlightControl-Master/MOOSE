--- **Shapes** - OVAL class, an ellipse defined by center, two radii and a rotation angle.
--
-- ### Author: **nielsvaes/coconutcockpit**
--
-- ===
-- @module Shapes.OVAL
-- @image MOOSE.JPG

--- OVAL class.
-- @type OVAL
-- @field #string ClassName Name of the class.
-- @field #number MajorAxis The major axis (radius) of the oval
-- @field #number MinorAxis The minor axis (radius) of the oval
-- @field #number Angle The angle the oval is rotated by, in degrees
-- @field Shapes.POLYGON#POLYGON DrawPoly Polygon used to draw the oval
-- @extends Shapes.SHAPE_BASE#SHAPE_BASE

--- *The little man removed his hat, what an egg shaped head he had* -- Agatha Christie
--
-- ===
--
-- # OVAL
-- OVALs can be fetched from the drawings in the Mission Editor
--
-- The major and minor axes define how elongated the shape of an oval is. This class has some basic functions that the other SHAPE classes have as well.
-- Since it's not possible to draw the shape of an oval while the mission is running, the draw function approximates the outline with a polygon of 20 points on the edge.
--
-- Using ovals can be handy to find an area on the ground that is actually an intersection of a cone and a plane, e.g. when faking the view cone of a targeting pod.
--
-- The angle is in degrees. At angle 0 the major axis points north (map x axis), positive angles rotate clockwise.

--- OVAL class with properties and methods for handling ovals.
-- @field #OVAL
OVAL = {
    ClassName = "OVAL",
    MajorAxis = nil,
    MinorAxis = nil,
    Angle = 0,
    DrawPoly=nil
}

--- Finds an oval on the map by its name. The oval must be drawn on the map.
-- @param #string shape_name Name of the oval to find
-- @return #OVAL The found oval, or nil if not found
function OVAL:FindOnMap(shape_name)
    local self = BASE:Inherit(self, SHAPE_BASE:FindOnMap(shape_name))
    -- Fix: nil-safe layer access (missions without drawings raised an error).
    for _, layer in pairs(SHAPE_BASE._GetDrawingLayers()) do
        for _, object in pairs(layer["objects"] or {}) do
            -- Fix: exact name match like SHAPE_BASE:FindOnMap. Was a substring match, so "Oval-1" also matched "Oval-10" and the last match won.
            if object["name"] == shape_name then
                if object["polygonMode"] == "oval" then
                    self.CenterVec2 = { x = object["mapX"], y = object["mapY"] }
                    self.MajorAxis = object["r1"]
                    self.MinorAxis = object["r2"]
                    self.Angle = object["angle"] or 0
                end
            end
        end
    end

    -- Fix: return nil if no oval was found, as documented. Before, an object without axes was returned and later calls raised errors.
    if not self.MajorAxis then
        return nil
    end

    return self
end

--- Finds an oval by its name. The oval must be drawn in the Mission Editor.
-- @param #string shape_name Name of the oval to find
-- @return #OVAL The found oval, or nil if not found
function OVAL:Find(shape_name)
    -- Fix: _DATABASE:FindShape does not exist (shapes are not registered in the database), so this always raised an error. Now uses FindOnMap.
    return OVAL:FindOnMap(shape_name)
end

--- Creates a new oval from a center point, major axis, minor axis, and angle.
-- @param #table vec2 The center point of the oval
-- @param #number major_axis The major axis (radius) of the oval in meters
-- @param #number minor_axis The minor axis (radius) of the oval in meters
-- @param #number angle (Optional) The rotation angle of the oval in degrees, default 0
-- @return #OVAL The new oval
function OVAL:New(vec2, major_axis, minor_axis, angle)
    local self = BASE:Inherit(self, SHAPE_BASE:New())
    self.CenterVec2 = vec2
    self.MajorAxis = major_axis
    self.MinorAxis = minor_axis
    self.Angle = angle or 0

    return self
end

--- Gets the major axis of the oval.
-- @return #number The major axis of the oval
function OVAL:GetMajorAxis()
    return self.MajorAxis
end

--- Gets the minor axis of the oval.
-- @return #number The minor axis of the oval
function OVAL:GetMinorAxis()
    return self.MinorAxis
end

--- Gets the angle of the oval.
-- @return #number The angle of the oval
function OVAL:GetAngle()
    return self.Angle
end

--- Sets the major axis of the oval.
-- @param #number value The new major axis
function OVAL:SetMajorAxis(value)
    self.MajorAxis = value
end

--- Sets the minor axis of the oval.
-- @param #number value The new minor axis
function OVAL:SetMinorAxis(value)
    self.MinorAxis = value
end

--- Sets the angle of the oval.
-- @param #number value The new angle
function OVAL:SetAngle(value)
    self.Angle = value
end

--- Checks if a point is contained within the oval.
-- @param #table point The point to check
-- @return #boolean True if the point is contained, false otherwise
function OVAL:ContainsPoint(point)
    -- Fix: angle converted from degrees to radians. Was used as radians directly, while GetRandomVec2 and the ME use degrees,
    -- so rotated ovals checked a differently rotated ellipse. Same as ZONE_OVAL:IsVec2InZone.
    local angle = math.rad(self.Angle or 0)
    local cos, sin = math.cos(angle), math.sin(angle)
    local dx = point.x - self.CenterVec2.x
    local dy = point.y - self.CenterVec2.y
    local rx = dx * cos + dy * sin
    local ry = -dx * sin + dy * cos
    return rx * rx / (self.MajorAxis * self.MajorAxis) + ry * ry / (self.MinorAxis * self.MinorAxis) <= 1
end

--- Returns a random Vec2 within the oval.
-- @return #table The random Vec2
function OVAL:GetRandomVec2()
    local theta = math.rad(self.Angle)

    local random_point = math.sqrt(math.random())  --> uniformly
    --local random_point = math.random()  --> more clumped around center
    local phi = math.random() * 2 * math.pi
    local x_c = random_point * math.cos(phi)
    local y_c = random_point * math.sin(phi)
    local x_e = x_c * self.MajorAxis
    local y_e = y_c * self.MinorAxis
    local rx = (x_e * math.cos(theta) - y_e * math.sin(theta)) + self.CenterVec2.x
    local ry = (x_e * math.sin(theta) + y_e * math.cos(theta)) + self.CenterVec2.y

    return {x=rx, y=ry}
end

--- Calculates the bounding box of the oval. The bounding box is the smallest axis-aligned rectangle that contains the rotated oval.
-- @return #table The 4 corner Vec2 points of the bounding box
function OVAL:GetBoundingBox()
    -- Fix: take the rotation into account (the unrotated box was too small for rotated ovals). Same as ZONE_OVAL:GetBoundingSquare.
    local angle = math.rad(self.Angle or 0)
    local a, b = self.MajorAxis, self.MinorAxis
    local half_x = math.sqrt((a * math.cos(angle)) ^ 2 + (b * math.sin(angle)) ^ 2)
    local half_y = math.sqrt((a * math.sin(angle)) ^ 2 + (b * math.cos(angle)) ^ 2)
    local min_x = self.CenterVec2.x - half_x
    local min_y = self.CenterVec2.y - half_y
    local max_x = self.CenterVec2.x + half_x
    local max_y = self.CenterVec2.y + half_y

    -- Fix: first corner y=min_y (was y=min_x).
    return {
        {x=min_x, y=min_y}, {x=max_x, y=min_y}, {x=max_x, y=max_y}, {x=min_x, y=max_y}
    }
end

--- Draws the outline of the oval on the map (all coalitions), for debugging. The outline is a polygon with 20 points on the edge.
function OVAL:Draw()
    -- Fix: POLYGON:NewFromPoints does not exist, so Draw always raised an error. Now POLYGON:New with the edge points.
    -- Only the outline is drawn (Draw(true) would also draw the 18 inner triangles of the polygon).
    self.DrawPoly = POLYGON:New(unpack(self:PointsOnEdge(20)))
    self.DrawPoly:Draw()




    ---- TODO: draw a better shape using line segments
    --angle = angle or self.Angle
    --local coor = self:GetCenterCoordinate()
    --
    --table.add(self.MarkIDs, coor:CircleToAll(self.MajorAxis))
    --table.add(self.MarkIDs, coor:CircleToAll(self.MinorAxis))
    --table.add(self.MarkIDs, coor:LineToAll(coor:Translate(self.MajorAxis, self.Angle)))
    --
    --local pt_1 = coor:Translate(self.MajorAxis, self.Angle)
    --local pt_2 = coor:Translate(self.MinorAxis, self.Angle - 90)
    --local pt_3 = coor:Translate(self.MajorAxis, self.Angle - 180)
    --local pt_4 = coor:Translate(self.MinorAxis, self.Angle - 270)
    --table.add(self.MarkIDs, pt_1:QuadToAll(pt_2, pt_3, pt_4), -1, {0, 1, 0}, 1, {0, 1, 0})
end

--- Removes the drawing of the oval from the map
function OVAL:RemoveDraw()
    -- Fix: nil guard, RemoveDraw before Draw raised an error.
    if self.DrawPoly then
        self.DrawPoly:RemoveDraw()
    end
end

--- Returns evenly spaced points on the edge of the oval.
-- @param #number num_points (Optional) Number of points, default 20. More = smoother shape.
-- @return #table List of Vec2 points
function OVAL:PointsOnEdge(num_points)
    num_points = num_points or 20
    local points = {}
    local dtheta = 2 * math.pi / num_points
    -- Fix: angle converted from degrees to radians (was used as radians directly, see ContainsPoint).
    local angle = math.rad(self.Angle or 0)

    for i = 0, num_points - 1 do
        local theta = i * dtheta
        local x = self.CenterVec2.x + self.MajorAxis * math.cos(theta) * math.cos(angle) - self.MinorAxis * math.sin(theta) * math.sin(angle)
        local y = self.CenterVec2.y + self.MajorAxis * math.cos(theta) * math.sin(angle) + self.MinorAxis * math.sin(theta) * math.cos(angle)
        table.insert(points, {x = x, y = y})
    end

    return points
end


