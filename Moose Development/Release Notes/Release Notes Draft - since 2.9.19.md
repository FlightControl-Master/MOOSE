# MOOSE release notes (draft) - changes since 2.9.19

Checked against 2.9.19 so far: SPAWN, SETTINGS, SET, MENU, CLIENTMENU, POINT, ZONE, EVENT, DATABASE, FSM, BASE, SCHEDULER, TIMER, GROUP, UNIT, CONTROLLABLE, POSITIONABLE, CLIENT, STATIC, AIRBASE, MANTIS, SEAD, SHORAD.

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

### Events

- `UNIT:HandleEvent()` and `GROUP:HandleEvent()` now work for `Kill`, `Score`, `UnitLost`, `RemoveUnit`, `PlayerEnterAircraft`, `LandingQualityMark`, `WeaponAdd` and `BDA`. These handlers were never called before. If you handle both `Dead` and `UnitLost` of the same unit, make sure you do not count the loss twice.
- `UNIT` handlers work again after the unit respawns with the same name. They were lost before if an event came in while the unit was dead. Use `UnHandleEvent()` to remove a handler for good.
- Event priorities 6 to 10 work. Handlers with these priorities were never called before. This also affects `CLIENTMENUMANAGER:InitAutoPropagation()`, which now builds the menus when a player joins.
- A handler added while an event is being processed gets the next event, not the current one.
- Calling `HandleEvent()` again after a changed priority replaces the handler. It was called twice before.
- No events are passed on after `MissionEnd`, even if nobody handles `MissionEnd`.

### Spawning and DATABASE

- If DCS cannot create a group, `SPAWN:Spawn()` and the other spawn functions return `nil` and log an error. Before, you got a `GROUP` object without a DCS group. Check the result before you use it.
- Closed line drawings from the mission editor include the closing segment. Their `PATHLINE` has one more point, which is the same as the first one.
- Zones from drawings use the fill colour of the drawing. The line colour was used for both before.

### FSM

- A negative delay, e.g. `__Status(-10)`, keeps only one pending call, also if you call `Status()` directly in between. A second chain was started before. Use a positive delay if you want several pending calls.
- `nil` arguments of events keep their position. They could get lost before, together with the arguments after them.
- `FSM_CONTROLLABLE` (`ARTY`, `SUPPRESSION`): `Stop` always cancels the pending events, also if you define your own `OnAfterStop()`. Events that you schedule in `onafterStop()` or `OnAfterStop()` now run.

### BASE, SCHEDULER and TIMER

- `GetState(Object, Key)` returns `nil` for a key that was never set. It returned `false` if another key of the object was set. Use `if not value` instead of `if value == false`.
- The log lines have a new format: `[I] CLASS#ID.function [L123 <- caller:L456] | text`. Tools that read MOOSE lines from `dcs.log` must be adapted.
- A `SCHEDULER` with several schedules passes the right master object to each function. All functions got the last one before.
- `TIMER`: a second `Start()` restarts the timer instead of running it twice. `Stop(Delay)` stops at the given time, not at the next call. The call counter starts at 0 again after a restart. An error in the function is logged and stops the timer.

### GROUP and UNIT

- `GROUP:Respawn()`:
  - `InitCoordinate()` keeps the formation and moves the route along. With `Respawn(nil, true)`, all units were placed on the same point before.
  - `Respawn(nil, false)` without a zone or coordinate places the units at their template positions. The distances between the units were doubled before.
  - `InitRandomizePositionRadius()` works, and `InitHeading()` is used in degrees with `Respawn(nil, false)` too.
- `UNIT:ReSpawnAt(Coordinate, Heading)` takes the heading in degrees. It was used as radians before.
- `GROUP:GetHeading()` returns the correct mean, e.g. 0 for units with headings of 350 and 10 degrees. It returned 180 before.
- `GROUP:GetFuelMin()` returns 0 if no unit is alive. It returned 65535 before, so a check for low fuel can now be true for a dead group. Check `IsAlive()` first.
- `GROUP:GetMaxVelocity()` returns the real speed. The values were up to 73 % too high before.
- `GROUP:GetMinHeight()` and `GetMaxHeight()` work. They raised an error before.
- `GROUP:IsAirborne()` checks all units, not only the first one.
- `GetYaw()` returns degrees, not radians.
- `GetRelativeVelocity()` returns the difference of the two velocities. It added them before.
- `GetGroundSpeed()` returns the horizontal speed. It mixed in the climb rate before.
- `IDENTIFIABLE:GetCategoryName()` returns "Ground Unit", not "Ground Identifiable".

### CONTROLLABLE

- `RelocateGroundRandomInRadius()` uses km/h off road too. The speed was taken as m/s before, so groups with the same value now drive 3.6 times slower. Ships are not moved any more.
- `PatrolRoute()` uses the speed of the first waypoint correctly. The first leg was 3.6 times too slow before.
- `EnRouteTaskEngageGroup()` takes the direction in degrees, like all other attack tasks.
- `EnRouteTaskFAC_EngageGroup()` uses the datalink by default, as documented. Pass `false` to switch it off. This also works for `TaskFAC_AttackGroup()` now.
- The last waypoint in `TaskCondition()` works. DCS ignored it before.
- `SetOptionJettisonEmptyTanks(false)` switches the option off.

### AIRBASE

- `FindFreeParkingSpotForAircraft()` takes more static and scenery objects into account. It can find fewer free spots than before.
- `SetActiveRunway()` and the automatic selection with `PreferLeft` first pick the best runway for the wind, then the left or right one of this direction.

### ARTY

- `Stop` now really ceases fire. The group kept firing before.

### MANTIS

- Layered ARM defense is now on by default (radius 5000 m). SAM sites near a targeted site that can shoot down anti-radiation missiles (e.g. SA-15) are woken up, and the targeted site stays active as long as their combined capacity is enough. SEAD is harder than before where such sites stand close together. Old behaviour: `mymantis:SetARMLayeredDefense(false)`.
- Ships wake up for inbound enemy missiles by default, and stay active for at least 60 seconds. Switch off with `mymantis:SetNavalMissileDefense(false)`.
- NAVYGROUPs managed by MANTIS are set to ROE "Open Fire" by default. Use `mymantis:SetNavalROE(false)` to leave the ROE alone.
- If more sites are in range than allowed to be active (default: 1 long, 2 medium, 2 short, 6 point defense, 6 classic), the sites closest to a target (relative to their range) are now switched on. Before, the order of the internal table decided.
- SAM types are recognized from the group name by the longest match, e.g. a group named "SA-20" is no longer taken for an SA-2. If the name does not match, the unit types in the group decide.
- The blind spot of a SAM site is now handled in kilometers as intended. SHORADs linked to a site are woken up for targets inside its blind spot.
- If all EWRs are lost, MANTIS now really switches on a random search or tracking radar.
- `Stop` now really stops MANTIS, including its event handlers.
- `AddShorad` without a time now uses the default of 600 seconds.
- New, off by default: `SetSAMShootAndScoot` lets mobile SAM sites relocate after firing.
- New: `AddDecoyGroup` and `SetDecoyHold`, `SetNavalMissileSensorMode`, `SetNavalRedHold`, and the FSM events `SAMShootAndScoot` and `DecoyActivated`.

### SEAD

- A site under attack by several anti-radiation missiles now stays dark until the last one is down, plus the padding time (default 15 seconds). Before, each missile had its own timer, and the radar could come back too early.
- Missiles shot from far away (more than 600 seconds to impact) only cause a reaction about 90 seconds before impact.
- Missiles launched without a target (e.g. pre-briefed HARMs) now only affect emitting sites in a corridor along the flight path. Before, sites in a random zone reacted. Adjust with `SetHitZoneCorridor`. The AGM-45 is included.
- If a missile is aimed at a static object, the closest site only reacts if it is within 3000 m of the static. Before, it reacted at any distance.

### SHORAD

- SHORADs go back to sleep after the active time (75 to 100 % of it, default 600 seconds). Before, they stayed active longer the later in the mission they were woken up. Another wake-up extends the time. Use a longer active time if you relied on them staying awake.
- `SwitchHARMDefense(false)` and `SwitchAGMDefense(false)` now work, they were ignored before.
- `SetUsingEmOnOff` can be changed while SHORAD is running.
- A missile aimed at a static object counts as a shot at the closest SAM or SHORAD group, but only within 3000 m of the static.

## Removed

- `FSM_PROCESS` and `FSM_TASK`.
- The "System Settings" menu. `SETTINGS:SetSystemMenu()` only logs a warning. Configure the defaults on `_SETTINGS` in your mission script, e.g. `_SETTINGS:SetMetric()`.
