# MOOSE release notes (draft) - changes since 2.9.19

Checked against 2.9.19 so far: SPAWN, SETTINGS, SET, MENU, CLIENTMENU, POINT, ZONE, EVENT, DATABASE, FSM, BASE, SCHEDULER, TIMER, GROUP, UNIT, CONTROLLABLE, POSITIONABLE, CLIENT, STATIC, AIRBASE, MANTIS, SEAD, SHORAD, AUFTRAG, TARGET, OPSGROUP, FLIGHTGROUP, ARMYGROUP, NAVYGROUP, OPSTRANSPORT, LEGION, AIRWING, OPSZONE, OPERATION, CSAR, CTLD, RAT, UTILS, ENUMS, MESSAGE, SPAWNSTATIC, MSRS, STORAGE, SCENERY, WEAPON, MARKER, NET, DYNAMICCARGO, BEACON, RADIO, RADIOQUEUE, SPOT, USERFLAG, CONDITION, VELOCITY, VECTOR, MARKEROPS_BASE and the other small Core, Utilities and Sound classes.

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

### AUFTRAG

- `NewHOVER` and `NewLANDATCOORDINATE` now set speed and altitude of their own mission. Before, the values were ignored for that mission and used as default for all missions created afterwards (e.g. 150 knots and 1000 ft). Set speed and altitude of your other missions explicitly if you relied on that.
- Formation, "ad infinitum" and "randomly" settings (GROUNDATTACK, PATROLZONE, RECON, CAPTUREZONE, ...) are kept if a mission is repeated. ARMORATTACK missions can be repeated.
- `NewPATROL_RACETRACK` without a leg length now uses the default of 10 NM.
- If a mission is cancelled, a legion now also removes its queued asset request.
- RESCUEHELO missions now use the DCS "Follow" task. The carrier must be the first unit of its group.
- New: `AUFTRAG:NewFOLLOW`.

### OPSGROUP

- `GetThreat` now returns the target with the highest threat level. Before, it never returned a target.
- Transports only load cargo groups that are inside the embark zone (default: the pickup zone) and not moving, as documented. Before, groups anywhere on the map were ordered to board. Carriers no longer wait for groups that are dead or outside of the zone.
- `SetCarrierLoaderAllAspect` and `SetCarrierUnloaderAllAspect` now really use all sides. The default is "front", which is what was used before.
- Enroute tasks of a mission (e.g. the engage zone of a CAP mission) are removed when the mission is done. Before, the group kept them for its next missions.
- EPLRS, emission, invisible and immortal set to `false` in a mission are now applied.
- Aircraft with a TACAN on X band now use the X band system. Before, the Y band system was always used.
- `IsOutOfA2GAmmo` is now calculated from the current ammo and is also `true` for groups that never had air-to-ground ammo.
- Cancelling HOVER, AIRDEFENSE, EWR, PATROLRACETRACK and CAPTUREZONE missions now works.
- Ground and naval groups look for a patrol or recon point on suitable terrain (land or water).
- Destroyed units of a transported group are no longer alive again after unloading.

### FLIGHTGROUP

- `Wait` with a duration now lasts that long. Before, flights without a mission returned to base early.
- `FindNearestAirbase` works and only looks within the given radius (default 50 NM). Before, it never found an airbase.
- `AddWaypointLanding` now uses the speed in knots as documented. Before, it was taken as km/h, i.e. flights were slower.
- `EngageTarget` works with SET_UNIT and SET_GROUP.
- `CanAirToGround` also counts anti-ship and cruise missiles.
- Helicopters and fighters can now use all parking spots suitable for them, not only those for big aircraft.

### ARMYGROUP and NAVYGROUP

- `SwitchFormation` now changes the formation right away. `SetSuppressionOn` now uses the average time you specify.
- The message "Group ... has recovered!" is only shown if the verbosity level is 1 or higher.
- Groups disengage when their attack task is done, and engaging, rearming, retreating or returning ends a `Wait`.
- `NAVYGROUP:AddTurnIntoWind` returns `nil` if the times are invalid. Before, it returned the NAVYGROUP.
- `NAVYGROUP:IsDiving` works. Ships can be hit (event `Hit`) and follow a moving target when engaging.
- Turning into the wind now also works with a positive deck offset angle and with almost no wind. Results for the usual carriers (negative offset) are unchanged.

### OPSTRANSPORT, LEGION, OPSZONE and OPERATION

- A LEGION that respawns after its warehouse was destroyed (`SetRespawnAfterDestroyed`) keeps its cohorts. Before, they were stopped for good.
- AIRWING tankers now only use patrol points that were added for their refueling system (boom or probe) or for any system.
- OPSZONE: if capturing is interrupted, or the other coalition takes over, the capture time starts again. Before, the old start time was kept and the zone could be captured immediately.
- New in OPSZONE: `SetCaptureGroups`, `SetCaptureStatics`, `SetCaptureFunction` and `SetCaptureSuperiority` (all optional).
- `OPERATION:AddConditonOverAny(Function, ...)`: the unused `Phase` argument was removed. Old calls still work.

### CSAR

- `allowDownedPilotCAcontrol` is now applied. The default is `false`, i.e. players can no longer drive downed pilots with Combined Arms unless you set it to `true`. Before, only the "Player can drive" checkbox of the template group counted.
- The internal table `downedPilots` is now a FIFO stack. If your script reads it directly, use the new functions `GetDownedPilots()` and `CountDownedPilots()`.
- AI pilots are now listed as "AI Pilot of ..." instead of "Pilot AI MIA".
- With `csarUsePara`, a pilot landing with a parachute is now matched to the player and aircraft that ejected. With `enableForAI = false`, only player pilots are created.
- The FSM event `Returning` is triggered at most every 10 seconds per helicopter. Before, it was triggered every 5 seconds for each pilot on board.
- The message after a successful rescue is now "... have been taken to the medical clinic" instead of "Open the door to let me out!".
- Descriptions of pilots are kept when loading a saved state, and the radio beacon stops when a pilot is picked up.
- `Stop` now also stops the beacons and the automatic saving.

### CTLD

- Packing a vehicle no longer destroys it if the crates cannot be created.
- Repair crates are now only loaded from a save file if `loadSavedCrates` is on.
- `__Save(delay, path, filename)` now uses the given path. Before, it was replaced by `filepath` or the default folder.
- Cargo with unlimited stock stays unlimited.
- A destroyed ship or a wrong zone name no longer stops the check of all other zones.
- The "loaded" message shows the number of troops that really got on board.
- Engineers go to the closest crate, and search again if they cannot reach it within 5 minutes.
- `Stop` now removes all event handlers and stops the automatic saving.

### RAT

- `RadioOFF` now works, it was ignored before.
- RATMANAGER counts aircraft that are about to respawn. Before, it could spawn more aircraft than requested.
- RAT ATC no longer waits for aircraft that were destroyed or removed.
- New: `RAT:SetRoute` for a fixed sequence of airports, and the class RATCHATTER for radio chatter between pilots and towers (`RAT:SetRadioChatter`, `RATMANAGER:SetRadioChatter`). Both are optional.

### SPAWNSTATIC

- A name given to `Spawn()`, `SpawnFromCoordinate()` etc. is only used for this one static. Before, the same spawner kept the name, and the next spawn without a name replaced the first static. Now it creates an additional static with a numbered name. To replace a static, pass the same name again.
- The spawn functions return `nil` if DCS could not create the static. Before, you got a STATIC object without a DCS object. Check the result before you use it.
- `InitHiddenOnMap(false)` is now applied. Before, the static was hidden.
- `AddCargoResource` keeps several items of the same type.

### MESSAGE

- `ToSet` now works. Before, it never sent anything.
- Line breaks at the end of a text are removed.

### MSRS

- `MSRS:New()` uses the default backend `MSRS.backend`. Before, it was always the SRS exe if no config file was loaded.
- A speech speed other than 1 is now passed to the SRS exe, rounded to a whole number. Before, it was ignored.
- With the gRPC backend, a given coordinate, gender and culture are now used.

### UTILS

- `ClockHeadingString` returns the closest hour: straight ahead is "12 o'clock" (was "0 o'clock") and 10 degrees to the right is also "12 o'clock" (was "1 o'clock").
- `CalculateInterceptBearing` returns the bearing from north. Before, it was measured from east.
- `ShuffleTable` no longer empties the table you pass in.
- `BearingToCardinal` also works for values with decimals. Before, some of them returned nothing.
- `SaveSetOfGroups` saves the correct template name for groups with "_AID" in their name.
- `string.contains` and `string.split` take the search text literally and not as a Lua pattern. `string.contains` returns `true` or `false`.
- `table.slice` is for lists only, and the result starts at index 1.

### STORAGE

- `SaveToFile` writes the complete stock of the limited categories in a new file format. `LoadFromFile` sets items that are not in such a file to 0, so items that were used up stay at 0. Files from older versions can still be loaded and work as before. If an older MOOSE version loads a new file, items that were used up keep the stock of the mission editor.
- An incomplete or damaged file in the new format is rejected, and the stock stays unchanged.
- `ENUMS.Storage.weapons.containers._` and `ENUMS.Storage.weapons.droptanks._` (empty names) are removed.

### BEACON, RADIO and RADIOQUEUE

- `ActivateTACAN` and `ActivateICLS` with a duration now work. Before, this caused a script error. Starting a beacon again cancels the old stop timer.
- `RADIO:Broadcast` from a static or via trigger now uses the correct frequency. Before, 251 MHz was sent as 251 Hz. `StopBroadcast` only stops its own transmission.
- `RADIOQUEUE` skips characters without a sound file instead of raising an error.

### SPOT

- Lasing is refused with a log entry if the lasing unit or the target is not alive, or if the laser code is not a number (e.g. "1688" as text).
- The laser is switched off when the target or the lasing unit is gone. `Destroyed` is also triggered if the Dead event is missing.
- The field `Lasing` is renamed to `LasingActive`. Please use `IsLasing()`.

### Other basic classes

- VELOCITY: with imperial settings, the text shows knots ("kts") instead of miles per hour.
- MARKEROPS_BASE: tag and keywords are taken literally and not as Lua patterns. Markers are only handled while the object is running, i.e. from 1 second after `New()`. `OnAfterMarkDeleted` now gets the same arguments as the other events.
- CONDITION: conditions added with `AddFunction` are now evaluated even if there are no "All" or "Any" conditions. An error in a condition function is logged and the result is `false`.
- USERFLAG: `Is(true)` and `Is(false)` work. A value that is not a number or boolean is rejected.
- WEAPON: `GetImpactCoordinate` returns the calculated impact point. Before, it was the last tracked position.
- SCENERY: `FindByName` and `FindByZoneName` can find objects by part of the type name, with the zone property "SKey".
- DYNAMICCARGO: sling loading is now detected.
- FIFO and LIFO: `Push` with an existing ID replaces the object instead of adding it twice.
- NET: the event `PlayerBlocked` gets the default block time if no time was given. Before, it got `nil`.
- TEXTANDSOUND: locales are not case sensitive ("EN" = "en").
- VECTOR: several functions returned wrong results and are fixed, e.g. `NewFromPolar`, `NewFromSpherical`, `Rot`, `GetHeadingDelta` (now -180 to 180) and `GetWindVector`.
- ZONE_DETECTION: bounding, smoking and flaring is done around each detected item.

## Removed

- `FSM_PROCESS` and `FSM_TASK`.
- The "System Settings" menu. `SETTINGS:SetSystemMenu()` only logs a warning. Configure the defaults on `_SETTINGS` in your mission script, e.g. `_SETTINGS:SetMetric()`.
