--- **Shapes** - Class that serves as the base shapes drawn in the Mission Editor
--
--
-- ### Author: **nielsvaes/coconutcockpit**
--
-- ===
-- @module Shapes.SHAPE_BASE
-- @image CORE_Pathline.png


--- SHAPE_BASE class.
-- @type SHAPE_BASE
-- @field #string ClassName Name of the class.
-- @field #string Name Name of the shape
-- @field #table CenterVec2 Vec2 of the center of the shape, this will be assigned automatically
-- @field #table Points List of 3D points defining the shape, this will be assigned automatically
-- @field #table Coords List of COORDINATE defining the path, this will be assigned automatically
-- @field #table MarkIDs List any MARKIDs this class use, this will be assigned automatically
-- @field #string ColorString Color of the drawing as hex string, e.g. "0xff0000ff" (only for shapes found on the map)
-- @field #table ColorRGBA Color of the drawing as table {R=, G=, B=, A=} with values 0-255 (only for shapes found on the map)
-- @extends Core.Base#BASE

--- *I'm in love with the shape of you -- Ed Sheeran
--
-- ===
--
-- # SHAPE_BASE
-- The class serves as the base class to deal with these shapes using MOOSE. You should never use this class on its own,
-- rather use:
--      CIRCLE
--      LINE
--      OVAL
--      POLYGON
--      TRIANGLE (although this one's a bit special as well)
--
-- ===
-- The idea is that anything you draw on the map in the Mission Editor can be turned in a shape to work with in MOOSE.
-- This is the base class that all other shape classes are built on. There are some shared functions, most of which are overridden in the derived classes
--
-- @field #SHAPE_BASE
SHAPE_BASE = {
    ClassName = "SHAPE_BASE",
    Name = "",
    CenterVec2 = nil,
    Points = {},
    Coords = {},
    MarkIDs = {},
    ColorString = "",
    ColorRGBA = {}
}

--- Creates a new instance of SHAPE_BASE.
-- @return #SHAPE_BASE The new instance
function SHAPE_BASE:New()
    local self = BASE:Inherit(self, BASE:New())
    return self
end

--- Returns the drawing layers of the mission, or an empty table if the mission has no drawings.
-- @return #table Layers of env.mission.drawings
function SHAPE_BASE._GetDrawingLayers()
    -- Fix: new. FindOnMap/GetAllShapes indexed env.mission.drawings.layers directly and raised an error in missions without drawings.
    local drawings = env.mission and env.mission.drawings
    return (drawings and drawings.layers) or {}
end

--- Finds a shape on the map by its name. Sets name, center and color of the drawing.
-- @param #string shape_name Name of the shape to find
-- @return #SHAPE_BASE The found shape. Note that this returns an (empty) object even if no drawing with this name exists.
function SHAPE_BASE:FindOnMap(shape_name)
    local self = BASE:Inherit(self, BASE:New())

    local found = false

    -- Fix: nil-safe layer access (see _GetDrawingLayers).
    for _, layer in pairs(SHAPE_BASE._GetDrawingLayers()) do
        for _, object in pairs(layer["objects"] or {}) do
            if object["name"] == shape_name then
                self.Name = object["name"]
                self.CenterVec2 = { x = object["mapX"], y = object["mapY"] }
                self.ColorString = object["colorString"]
                -- Fix: only convert if the drawing has a color string. UTILS.HexToRGBA(nil) raised an error.
                if self.ColorString then
                    self.ColorRGBA = UTILS.HexToRGBA(self.ColorString)
                end
                found = true
            end
        end
    end
    if not found then
        self:E("Can't find a shape with name " .. tostring(shape_name))
    end
    return self
end

--- Returns the raw drawing objects of the mission whose name contains a filter string.
-- @param #string filter (Optional) Plain text the name must contain. Default "" returns all drawings.
-- @return #table List of drawing object tables as stored in env.mission.drawings (not SHAPE objects).
function SHAPE_BASE:GetAllShapes(filter)
    filter = filter or ""
    local return_shapes = {}
    -- Fix: nil-safe layer access (see _GetDrawingLayers); drawings without a name are skipped (string.contains(nil) raised an error).
    for _, layer in pairs(SHAPE_BASE._GetDrawingLayers()) do
        for _, object in pairs(layer["objects"] or {}) do
            if object["name"] and string.contains(object["name"], filter) then
                table.add(return_shapes, object)
            end
        end
    end

    return return_shapes
end

--- Offsets (moves) the shape so that its center is at a new position. The points (and for POLYGONs the triangles) are moved by the same offset.
-- Not supported for CUBE (3D points, no 2D center).
-- @param #table new_vec2 The new center position
function SHAPE_BASE:Offset(new_vec2)
    -- Fix: nil guard. CUBE and shapes without center raised an error in Vec2Subtract.
    if not self.CenterVec2 or not new_vec2 or self.ClassName == "CUBE" then
        self:E("SHAPE_BASE:Offset - shape has no 2D center or no new position given")
        return
    end
    local offset_vec2 = UTILS.Vec2Subtract(new_vec2, self.CenterVec2)
    self.CenterVec2 = { x = new_vec2.x, y = new_vec2.y }

    -- Fix: before, only POLYGON points were moved (LINE and TRIANGLE points stayed in place), the Coords and the
    -- triangles of the POLYGON were not updated. Now all points are moved, each point table only once (points are shared
    -- between the polygon and its triangles), and Coords/triangle centers are rebuilt.
    local moved = {}
    local function move_points(points)
        for _, point in pairs(points or {}) do
            if not moved[point] then
                point.x = point.x + offset_vec2.x
                point.y = point.y + offset_vec2.y
                moved[point] = true
            end
        end
    end
    local function rebuild_coords(shape)
        shape.Coords = {}
        for _, point in ipairs(shape.Points or {}) do
            table.insert(shape.Coords, COORDINATE:NewFromVec2(point))
        end
    end

    if self.Points and #self.Points > 0 then
        move_points(self.Points)
        rebuild_coords(self)
    end

    if self.ClassName == "POLYGON" then
        for _, triangle in pairs(self.Triangles or {}) do
            move_points(triangle.Points)
            if triangle.CenterVec2 then
                triangle.CenterVec2 = UTILS.Vec2Add(triangle.CenterVec2, offset_vec2)
            end
            rebuild_coords(triangle)
        end
    end
end

--- Gets the name of the shape.
-- @return #string The name of the shape
function SHAPE_BASE:GetName()
    return self.Name
end

--- Gets the color of the drawing as hex string (only for shapes found on the map).
-- @return #string The color string, e.g. "0xff0000ff"
function SHAPE_BASE:GetColorString()
    return self.ColorString
end

--- Gets the color of the drawing as RGBA table (only for shapes found on the map).
-- @return #table Table {R=, G=, B=, A=} with values 0-255
function SHAPE_BASE:GetColorRGBA()
    return self.ColorRGBA
end

--- Gets the red component of the drawing color.
-- @return #number Red, 0-255
function SHAPE_BASE:GetColorRed()
    return self.ColorRGBA.R
end

--- Gets the green component of the drawing color.
-- @return #number Green, 0-255
function SHAPE_BASE:GetColorGreen()
    return self.ColorRGBA.G
end

--- Gets the blue component of the drawing color.
-- @return #number Blue, 0-255
function SHAPE_BASE:GetColorBlue()
    return self.ColorRGBA.B
end

--- Gets the alpha component of the drawing color.
-- @return #number Alpha, 0-255
function SHAPE_BASE:GetColorAlpha()
    return self.ColorRGBA.A
end

--- Gets the center position of the shape.
-- @return #table The center position
function SHAPE_BASE:GetCenterVec2()
    return self.CenterVec2
end

--- Gets the center coordinate of the shape.
-- @return Core.Point#COORDINATE The center coordinate
function SHAPE_BASE:GetCenterCoordinate()
    return COORDINATE:NewFromVec2(self.CenterVec2)
end

--- Gets the coordinate of the shape.
-- @return Core.Point#COORDINATE The coordinate
function SHAPE_BASE:GetCoordinate()
    return self:GetCenterCoordinate()
end

--- Checks if a point is contained within the shape.
-- @param #table _ The point to check
-- @return #boolean True if the point is contained, false otherwise
function SHAPE_BASE:ContainsPoint(_)
    self:E("This needs to be set in the derived class")
end

--- Checks if a unit is contained within the shape.
-- @param #string unit_name The name of the unit to check
-- @return #boolean True if the unit is contained, false otherwise
function SHAPE_BASE:ContainsUnit(unit_name)
    local unit = UNIT:FindByName(unit_name)

    if unit == nil or not unit:IsAlive() then
        return false
    end

    if self:ContainsPoint(unit:GetVec2()) then
        return true
    end
    return false
end

--- Checks if any unit of a group is contained within the shape.
-- @param #string group_name The name of the group to check
-- @return #boolean True if any unit of the group is contained, false otherwise
function SHAPE_BASE:ContainsAnyOfGroup(group_name)
    local group = GROUP:FindByName(group_name)

    if group == nil or not group:IsAlive() then
        return false
    end

    for _, unit in pairs(group:GetUnits()) do
        if self:ContainsPoint(unit:GetVec2()) then
            return true
        end
    end
    return false
end

--- Checks if all units of a group are contained within the shape.
-- @param #string group_name The name of the group to check
-- @return #boolean True if all units of the group are contained, false otherwise
function SHAPE_BASE:ContainsAllOfGroup(group_name)
    local group = GROUP:FindByName(group_name)

    if group == nil or not group:IsAlive() then
        return false
    end

    for _, unit in pairs(group:GetUnits()) do
        if not self:ContainsPoint(unit:GetVec2()) then
            return false
        end
    end
    return true
end
