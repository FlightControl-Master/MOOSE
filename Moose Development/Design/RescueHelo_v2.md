# RESCUEHELO v2 – working plan (Apple/Develop)

Working document for building and testing on `Apple/Develop`. Remove before merging to `master-ng`/`develop`.

## Current state (master-ng, RescueHelo 1.2.0)

- Two entry points: standalone `RESCUEHELO` class and `AUFTRAG:NewRESCUEHELO` (created automatically by
  `AIRWING:CheckRescuhelo`). The AUFTRAG used a `FORMATION` special task; `OPSGROUP:_UpdateTask` then created a full
  `RESCUEHELO` FSM, which steered the helo via `FORMATION` (`SetTask` twice per second, see note in `Controllable.lua`).
  OPSGROUP, RESCUEHELO and FORMATION all controlled the same group.
- Rescue: on crash/ejection the helo orbits 5 min at 20 m over the **aircraft's** crash position, not the pilot's.
  Return via `DoScript` + `carrier:GetState`. No `Rescued` event (TODO in code). A second ejection during a rescue
  is ignored (`IsRunning()` check).
- `SetRescueStopBoatOn/Off` sets `rescuestopboat`, which is never read.
- AIRBOSS has `SetRecoveryTanker`/`SetAWACS`, nothing for the rescue helo. On crash/ejection it only cleans its queues.

## Target design

`RESCUEHELO` becomes a thin facade over a `FLIGHTGROUP`; no FORMATION, no own route control. Public setters stay.

- Plane guard: `AUFTRAG:NewFOLLOW(carrierGroup, {x=-offsetX, y=altitude, z=offsetZ})`, low priority, no end.
- Rescue: urgent `AUFTRAG:NewHOVER` at the survivor's position, priority 1. OPSGROUP pauses FOLLOW and resumes it
  afterwards (existing `urgent` mechanism). Replaces `ControlledTask` + `DoScript` + `GetState`.
- `AUFTRAG.Type.RESCUEHELO` stays (capabilities/payloads) but creates the Follow task directly.
- Fuel/relief: `FLIGHTGROUP:SetFuelLowRTB`, carrier as home base. Relief launches **before** the old helo leaves
  (gapless plane guard), replacing respawn-in-air (code comment: helo "goes a bit crazy" on automatic RTB).

## Simulated sea rescue (new)

- Trigger: `EVENTS.LandingAfterEjection` (where the pilot actually lands); crash event as fallback.
  Checks: rescue zone, water surface, same coalition.
- Queue: several survivors handled one after another.
- Sequence: transit -> smoke/flare at the survivor -> hover 30-60 s per person ("hoist") -> back on station or land.
- FSM events: `Rescue`, `Hoist`, `Rescued(playername, duration)`, `RescueFailed` (helo lost or time limit).
- Optional MSRS calls on the carrier frequency (short fixed phrases -> Hound cache friendly).

## AIRBOSS link

- `AIRBOSS:SetRescueHelo(rescuehelo)` like `SetRecoveryTanker`.
- Recovery windows: on `RecoveryStart` ensure plane guard on station (launch if needed); after `RecoveryStop` it may land
  or be relieved.
- Crash/ejection in the carrier area: AIRBOSS notifies the rescue helo (in addition to queue cleanup), optional radio call.
- Exclude the rescue helo from the Marshal queue (as done for the tanker, `istanker` check).
- Stopping the carrier: AIRBOSS steers it into the wind, so drop `rescuestopboat` rather than fight AIRBOSS.

## Steps

- [x] 1. `AUFTRAG:NewFOLLOW` (PR #2721 against master-ng; cherry-picked here)
- [x] 2. `AUFTRAG.RESCUEHELO` -> DCS Follow; RESCUEHELO branch removed from `OPSGROUP:_UpdateTask`
- [x] 3a. RESCUEHELO 2.0.0: one helo spawned (deck/air/alive/uncontrolled) -> FLIGHTGROUP + AUFTRAG.RESCUEHELO;
      low fuel RTB, despawn after landing, relief helo; deprecated: SetFollowTimeInterval, SetRescueStopBoatOn/Off
- [ ] 3b. Sea rescue: LandingAfterEjection -> urgent HOVER, survivor queue, Rescue/Hoist/Rescued/RescueFailed events.
      Built in 2.4.0 (stub-tested, DCS test in progress, `test36.lua`): Ejection registers crew of the carrier's coalition;
      the pilot object (target of the ejection event) is tracked until down. DCS sends `LandingAfterEjection` only over
      land (confirmed 2026-12-15), it is used there; descent-time fallback if there is no pilot object. Pickup queued if in
      the water and in the rescue zone. Only ejected crew (no rescue after a crash without ejection).
      Survivors within 300 m share a pickup. Urgent rescue mission (prio 1) cancels the plane guard mission, orange smoke,
      120 kts to an ingress point 1 km out, 30 kts final, slow ORBIT (5 kts, 20 m) over the survivor. OPSGROUP HOVER did not
      work (DCS test: the helo flew on along its route during the "hover", km away, then back to the carrier).
      Hoist 90 s per pickup, `Rescued(name, duration)` per survivor, next pickup or RTB to deliver; after landing a fresh
      helo relaunches (also with respawn off). Low fuel/helo lost before the hoist: pickup back in the queue for the relief.
      `RescueFailed(name, reason)`: "helo lost" (survivors aboard) or "time limit" (`SetRescueTimeLimit`, 30 min).
      `AddSurvivor(coord, name)` for scripts. No station change by recovery case while rescuing.
- [x] 3d. Relief (2.5.0, variant A): `SetReliefFuelThreshold` (default 15%). FuelLow -> relief launches, takes over
      the station when airborne, old helo RTB ("relieved, request charlie"). FuelCritical (`lowfuel`, 5%) RTB as safety net.
      Survivors aboard: old helo delivers first, handover after landing. Respawn off: RTB at `lowfuel` as before.
      2.5.1: fuel low during a rescue: old helo finishes the current pickup, then delivers (no further pickups);
      relief flies the station meanwhile, handover after landing.
      2.5.2 review fixes: dead FLIGHTGROUPs stopped (timer/event leak), no extra spawn while a relief is alive,
      crew numbering only within 60 s, "man in the water" once per pickup and helo.
      2.5.3: relief always from the deck (no free spot: SPAWN emergency air start); respawn in air at the station
      point instead of 0.2 NM ahead of the bow; ejected pilot landing on a deck is not a sea rescue.
- [x] 3e. Hold the relief launch while AIRBOSS is recovering (`IsRecovering()`), as long as enough fuel is left.
      2.6.0: `SetReliefFuelThreshold(threshold, hold)` (hold default 10%). Radio "low state, request relief after
      recovery"; launch by the status update when the recovery is over or fuel < hold ("relief launching").
      Stub-tested, DCS test open.
- [ ] 3c. Unit-based station keeping (plan B) if the carrier is not the lead of its group
- [x] 4a. AIRBOSS link (provisional, bidirectional): `AIRBOSS:SetRescueHelo`/`GetRescueHelo`, `RESCUEHELO:SetAirboss`/`GetAirboss`;
      AIRBOSS does not despawn the rescue helo after engine shutdown. Marshal queue: FLIGHTGROUP helos are already
      never put into Marshal (`flight.ishelo` in `_ScanCarrierZone`).
- [ ] 4b. Carrier control during rescue via AIRBOSS (`rescuestopboat`): e.g. `RecoveryPause` + slow/stop, then
      `CarrierResumeRoute`/`RecoveryUnpause`
- [x] 4c-1. Radio chatter helo <-> tower on the AIRBOSS frequency via AIRBOSS SRS/SRSQ (players only): airborne/relieving,
      on station, low state "request charlie", on deck. Callsigns "Angel"/"Tower" (configurable, ME callsign possible).
- [x] 4c-2. 2.6.0: recovery start (AIRBOSS state polled every 30 s, no AIRBOSS change): tower "Case n recovery starting,
      report plane guard", helo answers on station / proceeding / engaged in rescue / returning / relief launching.
      Case III: radio check with CATCC ("Marshal", Marshal frequency) every 20 min (`SetRadioCheckInterval`,
      `SetCATCCCallsign`). Rescue calls done in 2.4.1. Stub-tested, DCS test open. Not done: tether 20/10 NM.
- [x] Station presets: `SetStationClose()` (default, 200 m astern / 240 m starboard / 70 m) and `SetStationDelta()`
      (starboard Delta, 1 NM abeam / 300 ft; fixed point at the Delta center, Follow cannot fly the pattern).
- [x] Station by recovery case: `SetStationByCase(c1, c2, c3)` ("close"/"delta"/table). AIRBOSS `onafterRecoveryCase`
      calls `RESCUEHELO:_OnRecoveryCase`; new RESCUEHELO mission with the new offset is added, the old one cancelled,
      FLIGHTGROUP handles the transition. Radio "repositioning to ..." when airborne. DCS-tested 2026-12-15 (`test35.lua`):
      smooth switch in the air, no RTB; mission waypoint at station altitude and close to the helo, "on station" only near
      the station point.

## Open questions / tests

- [x] Does Follow keep station on a **naval** group (incl. turns)? Confirmed by DCS test. `Test_Follow_Carrier.lua`, MODE='FOLLOW'.
      Fallback: `NewGROUNDESCORT` with small orbit (crosses the approach corridor) or OPSGROUP-native like `NewORBIT_GROUP`.
- [ ] Follow takes a **group** only (no unitId) and presumably forms up on the lead unit. Test with a strike group:
      carrier as unit #1 and as unit #2 (destroyers etc.), and after unit #1 is lost. AUFTRAG now warns if the carrier
      is not the lead. If confirmed: Follow only when the carrier is lead, otherwise unit-based station keeping (plan B).
- [ ] Plan B (if Follow fails or carrier is not lead): station keeping on the carrier UNIT via `updateDCSTask`
      (like ORBIT/RECOVERYTANKER): station point = carrier pos + offset rotated into carrier course + lead time;
      one waypoint, speed = carrier speed + bounded share of the position error; re-task only beyond ~150 m error or
      a few degrees of course change. Needs a shorter status interval than FLIGHTGROUP's default for smooth station keeping.
- [x] Does a helo land reliably on deck? Old code avoided it (DCS bug). Observed 2026-12-15: lands correctly on the carrier.
- [ ] Show a rescued player in AIRBOSS (e.g. note on the trap sheet)?
- [ ] AIRWING: helo with `AUFTRAG.RESCUEHELO` after this change – starts, holds station, RTB on low fuel?
- [ ] AI recoveries with the helo in the starboard Delta: do AI aircraft still land, or do they wave off / go around /
      divert? Watch AIRBOSS LSO grades. (Close station = former default, proven for years with AI recoveries.)
