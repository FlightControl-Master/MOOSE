--- **Shapes** - LINE class, a line made of two or more Vec2 points.
--
-- ### Author: **nielsvaes/coconutcockpit**
--
-- ===
-- @module Shapes.LINE
-- @image MOOSE.JPG

--- LINE class.
-- @type LINE
-- @field #string ClassName Name of the class.
-- @field #table Points Vec2 points of the line
-- @field #table Coords COORDINATEs of the line
-- @extends Shapes.SHAPE_BASE#SHAPE_BASE

--
-- ===

---
-- @field #LINE
LINE = {
    ClassName = "LINE",
    Points = {},
    Coords = {},
}

--- Finds a line on the map by its name. The line must be drawn in the Mission Editor
-- @param #string line_name Name of the line to find
-- @return #LINE The found line, or nil if not found
function LINE:FindOnMap(line_name)
    local self = BASE:Inherit(self, SHAPE_BASE:FindOnMap(line_name))

    -- Fix: nil-safe layer access (missions without drawings raised an error).
    for _, layer in pairs(SHAPE_BASE._GetDrawingLayers()) do
        for _, object in pairs(layer["objects"] or {}) do
            if object["name"] == line_name then
                if object["primitiveType"] == "Line" then
                    for _, point in UTILS.spairs(object["points"]) do
                        local p = {x = object["mapX"] + point["x"],
                                   y = object["mapY"] + point["y"] }
                        local coord = COORDINATE:NewFromVec2(p)
                        table.insert(self.Points, p)
                        table.insert(self.Coords, coord)
                    end
                end
            end
        end
    end

    -- Fix: trace instead of info level (logged the point count of every line found).
    self:T(#self.Points)
    if #self.Points == 0 then
        return nil
    end

    self.MarkIDs = {}

    return self
end

--- Finds a line by its name. The line must be drawn in the Mission Editor.
-- @param #string shape_name Name of the line to find
-- @return #LINE The found line, or nil if not found
function LINE:Find(shape_name)
    -- Fix: _DATABASE:FindShape does not exist (shapes are not registered in the database), so this always raised an error. Now uses FindOnMap.
    return LINE:FindOnMap(shape_name)
end

--- Creates a new line from two or more Vec2 points.
-- @param #table ... Vec2 points of the line, e.g. LINE:New(vec2a, vec2b)
-- @return #LINE The new line
function LINE:New(...)
    local self = BASE:Inherit(self, SHAPE_BASE:New())
    self.Points = {...}
    -- Fix: trace instead of info level (logged all points of every new line).
    self:T(self.Points)
    for _, point in UTILS.spairs(self.Points) do
        table.insert(self.Coords, COORDINATE:NewFromVec2(point))
    end
    return self
end

--- Creates a new line from a circle.
-- @param #table center_point center point of the circle
-- @param #number radius radius of the circle, half length of the line
-- @param #number angle_degrees degrees the line will form from center point
-- @return #LINE The new line
function LINE:NewFromCircle(center_point, radius, angle_degrees)
    local self = BASE:Inherit(self, SHAPE_BASE:New())
    self.CenterVec2 = center_point
    local angleRadians = math.rad(angle_degrees)

    local point1 = {
        x = center_point.x + radius * math.cos(angleRadians),
        y = center_point.y + radius * math.sin(angleRadians)
    }

    local point2 = {
        x = center_point.x + radius * math.cos(angleRadians + math.pi),
        y = center_point.y + radius * math.sin(angleRadians + math.pi)
    }

    for _, point in pairs{point1, point2} do
        table.insert(self.Points, point)
        table.insert(self.Coords, COORDINATE:NewFromVec2(point))
    end

    return self
end

--- Gets the coordinates of the line.
-- @return #table The coordinates of the line
function LINE:Coordinates()
    return self.Coords
end

--- Gets the start coordinate of the line. The start coordinate is the first point of the line.
-- @return #COORDINATE The start coordinate of the line
function LINE:GetStartCoordinate()
    return self.Coords[1]
end

--- Gets the end coordinate of the line. The end coordinate is the last point of the line.
-- @return #COORDINATE The end coordinate of the line
function LINE:GetEndCoordinate()
    return self.Coords[#self.Coords]
end

--- Gets the start point of the line. The start point is the first point of the line.
-- @return #table The start point of the line
function LINE:GetStartPoint()
    return self.Points[1]
end

--- Gets the end point of the line. The end point is the last point of the line.
-- @return #table The end point of the line
function LINE:GetEndPoint()
    return self.Points[#self.Points]
end

--- Gets the length of the line.
-- @return #number The length of the line
function LINE:GetLength()
    local total_length = 0
        for i=1, #self.Points - 1 do
        local x1, y1 = self.Points[i]["x"], self.Points[i]["y"]
        local x2, y2 = self.Points[i+1]["x"], self.Points[i+1]["y"]
        local segment_length = math.sqrt((x2 - x1)^2 + (y2 - y1)^2)
        total_length = total_length + segment_length
    end
    return total_length
end

-- Fix: removed the first GetRandomPoint(points) definition. It was dead code, overwritten by GetRandomPoint(start_point, end_point) further below.

--- Gets the heading of the line from the first to the second point.
-- @param #table points (optional) The points of the line or 2 other points if you're just using the LINE class without an object of it
-- @return #number The heading of the line in degrees (0-360, 0=north, clockwise)
function LINE:GetHeading(points)
    points = points or self.Points

    local angle = math.atan2(points[2].y - points[1].y, points[2].x - points[1].x)

    angle = math.deg(angle)
    if angle < 0 then
        angle = angle + 360
    end

    return angle
end


--- Return each segment of the line as a new LINE.
-- @return #table List of LINE objects, one per segment
function LINE:GetIndividualParts()
    local parts = {}
    if #self.Points == 2 then
        -- Fix: return here. Before, the loop below added a second copy of the same segment, so a 2 point line returned 2 parts.
        return {self}
    end

    for i=1, #self.Points -1 do
        local p1 = self.Points[i]
        local p2 = self.Points[i % #self.Points + 1]
        table.add(parts, LINE:New(p1, p2))
    end

    return parts
end

--- Gets a number of evenly spaced points in between the start and end points of the line.
-- @param #number amount The number of points in between. The result includes start and end point, i.e. it has amount+2 points.
-- @param #table start_point (Optional) The start point of the line, defaults to the object's start point
-- @param #table end_point (Optional) The end point of the line, defaults to the object's end point
-- @return #table The Vec2 points
function LINE:GetPointsInbetween(amount, start_point, end_point)
    start_point = start_point or self:GetStartPoint()
    end_point = end_point or self:GetEndPoint()
    if amount == 0 then return {start_point, end_point} end

    amount = amount + 1
    local points = {}

    local difference = { x = end_point.x - start_point.x, y = end_point.y - start_point.y }
    local divided = { x = difference.x / amount, y = difference.y / amount }

    for j=0, amount do
        local part_pos = {x = divided.x * j, y = divided.y * j}
        -- add part_pos vector to the start point so the new point is placed along in the line
        local point = {x = start_point.x + part_pos.x, y = start_point.y + part_pos.y}
        table.insert(points, point)
    end
    return points
end

--- Gets a number of evenly spaced coordinates in between the start and end points of the line.
-- @param #number amount The number of points in between. The result includes start and end point, i.e. it has amount+2 coordinates.
-- @param #table start_point (Optional) The start point of the line, defaults to the object's start point
-- @param #table end_point (Optional) The end point of the line, defaults to the object's end point
-- @return #table The COORDINATEs
function LINE:GetCoordinatesInBetween(amount, start_point, end_point)
    local coords = {}
    for _, pt in pairs(self:GetPointsInbetween(amount, start_point, end_point)) do
        table.add(coords, COORDINATE:NewFromVec2(pt))
    end
    return coords
end


--- Returns a random point on the line between two points.
-- @param #table start_point (Optional) The start point, defaults to the object's start point
-- @param #table end_point (Optional) The end point, defaults to the object's end point
-- @return #table The random Vec2 point
function LINE:GetRandomPoint(start_point, end_point)
    start_point = start_point or self:GetStartPoint()
    end_point = end_point or self:GetEndPoint()

    local fraction = math.random()

    local difference = { x = end_point.x - start_point.x, y = end_point.y - start_point.y }
    local part_pos = {x = difference.x * fraction, y = difference.y * fraction}
    local random_point = { x = start_point.x + part_pos.x, y = start_point.y + part_pos.y}

    return random_point
end


--- Returns a random coordinate on the line between two points.
-- @param #table start_point (Optional) The start point, defaults to the object's start point
-- @param #table end_point (Optional) The end point, defaults to the object's end point
-- @return Core.Point#COORDINATE The random coordinate
function LINE:GetRandomCoordinate(start_point, end_point)
    start_point = start_point or self:GetStartPoint()
    end_point = end_point or self:GetEndPoint()

    return COORDINATE:NewFromVec2(self:GetRandomPoint(start_point, end_point))
end


--- Gets a number of points on a sine wave along the line from the start to the end point.
-- The wave swings perpendicular to the line around it. The first point is at the start, the last point at the end of the line.
-- @param #number amount (Optional) The number of points to get, default 20
-- @param #table start_point (Optional) The start point of the line, defaults to the object's start point
-- @param #table end_point (Optional) The end point of the line, defaults to the object's end point
-- @param #number frequency (Optional) Number of full sine cycles over the length of the line, default 1
-- @param #number phase (Optional) The phase of the sine wave in radians, default 0
-- @param #number amplitude (Optional) The amplitude of the sine wave in meters, default 100
-- @return #table The Vec2 points
function LINE:GetPointsBetweenAsSineWave(amount, start_point, end_point, frequency, phase, amplitude)
    amount = amount or 20
    start_point = start_point or self:GetStartPoint()
    end_point = end_point or self:GetEndPoint()
    frequency = frequency or 1
    phase = phase or 0
    amplitude = amplitude or 100

    local points = {}

    -- Fix: rewritten. Before, the wave value was used as absolute map y (points ended near y=0 instead of along the line),
    -- the step was fixed to 1/20 of the x distance regardless of amount, the wave only followed the x axis, and frequency
    -- was "cycles per meter" (sampled at the step size, which gave arbitrary values). Now the points follow the line from
    -- start to end and are offset perpendicular to it; frequency is the number of cycles over the whole line.
    local dx = end_point.x - start_point.x
    local dy = end_point.y - start_point.y
    local length = math.sqrt(dx * dx + dy * dy)
    if length == 0 or amount < 1 then
        return points
    end
    -- Unit normal of the line.
    local nx, ny = -dy / length, dx / length

    for i = 1, amount do
        local t = (amount > 1) and (i - 1) / (amount - 1) or 0
        local offset = amplitude * math.sin(2 * math.pi * frequency * t + phase)
        table.add(points, { x = start_point.x + dx * t + nx * offset, y = start_point.y + dy * t + ny * offset })
    end
    return points
end

--- Calculates the bounding box of the line. The bounding box is the smallest axis-aligned rectangle that contains the line.
-- @return #table The 4 corner Vec2 points of the bounding box
function LINE:GetBoundingBox()
    -- Fix: max values start at point 1 (were initialised with point 2, so max_x/max_y were wrong if point 2 was smaller than point 1).
    local min_x, min_y, max_x, max_y = self.Points[1].x, self.Points[1].y, self.Points[1].x, self.Points[1].y

    for i = 2, #self.Points do
        local x, y = self.Points[i].x, self.Points[i].y

        if x < min_x then
            min_x = x
        end
        if y < min_y then
            min_y = y
        end
        if x > max_x then
            max_x = x
        end
        if y > max_y then
            max_y = y
        end
    end
    -- Fix: first corner y=min_y (was y=min_x).
    return {
        {x=min_x, y=min_y}, {x=max_x, y=min_y}, {x=max_x, y=max_y}, {x=min_x, y=max_y}
    }
end

--- Draws the line on the map (all coalitions).
function LINE:Draw()
    for i=1, #self.Coords -1 do
        local c1 = self.Coords[i]
        local c2 = self.Coords[i % #self.Coords + 1]
        table.add(self.MarkIDs, c1:LineToAll(c2))
    end
end

--- Removes the drawing of the line from the map.
function LINE:RemoveDraw()
    for _, mark_id in pairs(self.MarkIDs) do
        UTILS.RemoveMark(mark_id)
    end
end
