# MOOSE release notes (draft) - changes since 2.9.19

Checked against 2.9.19 so far: SPAWN, SETTINGS, SET, MENU, CLIENTMENU, POINT, ZONE.

## Behaviour changes - please check your mission scripts

### SET: `FilterFunction()`

The object is only accepted if your function returns a value other than `false` or `nil`. Up to 2.9.19, a function that returned nothing (`nil`) accepted the object.

**Who is affected:** functions that only reject objects and have no final `return`. The set now stays empty.

```lua
-- Before: worked. Now: the set stays empty, because the function returns nil for all other groups.
:FilterFunction(function(group)
  if group:GetName() == "Exclude Me" then return false end
end)

-- Correct, works with old and new versions
:FilterFunction(function(group)
  if group:GetName() == "Exclude Me" then return false end
  return true
end)
```

Functions that only return `true` for the wanted objects had no effect before. They now filter as intended.

### SET: other changes

- `SET_GROUP` and `SET_OPSGROUP` remove a group when none of its units exists any more. The removal can happen 0.01 seconds after the event.
- `GetSetComplement(SetB)` returns the objects of set B that are not in set A.
- `GetSetUnion()` returns a set of the same class, e.g. a `SET_GROUP`, if both sets have the same class. `GetSetIntersection()` returns a set of the class of the first set. Both returned a `SET_BASE` before.
- `IsInZone(Zone, true)` checks for at least one object in the zone.
- `FilterClear()` removes the filters completely. Afterwards, every object matches instead of none.
- `GetRandomZone()` returns `nil` if no zone was selected within the number of tries. It could loop forever before.
- `SET_STATIC:FilterCategories("ground")` and `SET_STATIC:IsPartiallyInZone()` work now.
- Name filters accept an already escaped hyphen, e.g. `FilterPrefixes("UH%-1H")`.

### SPAWN

- `InitLimit()`: the unit limit counts the real size of the group to be spawned, including randomized templates and grouping. A group larger than the limit still spawns if no unit of the SPAWN object is alive. A warning is logged once.
- `InitUnControlled(true)` also works with `Spawn()`.
- `InitLateActivated(false)` switches late activation off.
- `GetLastAliveGroup()` no longer changes the spawn index.
- `SpawnAtAirbase()` returns `nil` if there is no free parking and the emergency air spawn is off. It no longer spawns on the runway.

### CLIENTMENU / CLIENTMENUMANAGER

- `DeleteEntry(Entry)` without a client also removes the entry and everything below it from the reference tree. `Propagate()` no longer brings it back. Use `DeleteF10Entry(Entry)` to remove it from the F10 menus only.
- `ResetMenuComplete()` really clears the reference tree.
- `CLIENTMENUMANAGER:New()` without a coalition serves all coalitions in the `SET_CLIENT`. The default was blue. Filter the set or pass a coalition to limit it.
- `nil` arguments keep their position. For `NewEntry(Text, Parent, MyFunction, nil)` the function now receives `nil, Group, Client`, not `Group, Client`.
- DCS F10 menus belong to the group. If several players use the same group, the menu is built once and a warning is logged. Use one player slot per group.

### MENU

- `Remove(MenuStamp, MenuTag)` and `RemoveSubMenus(MenuStamp, MenuTag)` of mission and coalition menus now keep the matching sub menus. Before, all sub menus were removed.
- `GetStamp()` returns the stamp of the menu, not the current time.
- `Refresh()` of mission and coalition menus keeps the sub menus.
- `SetCommandMenuFunction()` and `SetCommandMenuArguments()` take effect on existing entries.
- `MENU_GROUP` menus move along if a group respawns with a new group ID.
- `MENU_GROUP:New()` and the other group menu classes return `nil` and log an error if the group does not exist.
- `RefreshAndOrderByTag()` puts entries without a numerical tag last. The order is kept for later refreshes.

### ZONE

- `GetRandomVec2()` and the functions based on it, e.g. `GetRandomCoordinate()`, distribute the points of circular zones evenly over the area. They were clustered around the center before, so units spawned in a zone now appear further out on average.
- `GetRandomPointVec2(inner, outer)` of `ZONE_GROUP` and `ZONE_AIRBASE` uses the inner and outer radius. Both were ignored before.
- `GetVec3(Height)` and `GetCoordinate(Height)` of polygon and oval zones return the land height plus `Height`. Before, the land height was missing. Circular zones already worked like this.
- `ZONE_OVAL` takes the angle in degrees, clockwise from north. The calculation used radians before. Scripts passing radians to `ZONE_OVAL:New()` must be changed.
- `ZONE_OVAL:NewFromDrawing()` needs the exact name of the drawing. A part of the name was enough before.
- `ZONE_POLYGON:NewFromDrawing()` and `ZONE_OVAL:NewFromDrawing()` return `nil` and log an error if there is no matching drawing.
- `ZONE_OVAL:GetBoundingSquare()` returns a table with `x1`, `y1`, `x2` and `y2`.
- Polygons drop duplicate points and a closing point equal to the first one. Polygons with crossing edges are reported in the log.
- `ZONE_POLYGON:RemoveJunk()` works now. The search box had no size before.
- `Trigger()` keeps its state in the zone. The field `TriggerInZone` of the objects no longer exists.

### COORDINATE

- `IsInSteepArea()` and `IsInFlatArea()` measure the real slope in percent. A slope across the whole diameter was counted twice before, so more places now count as flat with the same limit.
- `GetAlt()` returns the altitude. It returned `true` before, unless the altitude was 0.
- `GetRandomVec3InRadius()` keeps the altitude of the coordinate. It added a random height before.
- `GetMinutesToSunrise()` and `GetMinutesToSunset()` return the time to the next event, also if it is still today. They return `nil` if there is none.
- `NewFromLLDD()` without altitude uses the land height at the new point.
- Magnetic bearings are correct in `BR`, `BRA` and `BULLS` texts when the result passes north. `ToStringAspect()` is correct there too.
- Text output: wind is shown in m/s or kts, speed in km/h or kts. The values or units were wrong before.

## Removed

- `FSM_PROCESS` and `FSM_TASK`.
- The "System Settings" menu. `SETTINGS:SetSystemMenu()` only logs a warning. Configure the defaults on `_SETTINGS` in your mission script, e.g. `_SETTINGS:SetMetric()`.
