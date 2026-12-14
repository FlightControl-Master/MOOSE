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
- [ ] 3. RESCUEHELO v2: facade, sea rescue, events; `SetFollowTimeInterval` -> no-op with deprecation note
- [ ] 4. AIRBOSS: `SetRescueHelo`, recovery windows, radio, queue exclusion

## Open questions / tests

- [ ] Does Follow keep station on a **naval** group (incl. turns)? `Test_Follow_Carrier.lua`, MODE='FOLLOW'.
      Fallback: `NewGROUNDESCORT` with small orbit (crosses the approach corridor) or OPSGROUP-native like `NewORBIT_GROUP`.
- [ ] Does a helo land reliably on deck? Old code avoids it (DCS bug) and respawns instead.
- [ ] Show a rescued player in AIRBOSS (e.g. note on the trap sheet)?
- [ ] AIRWING: helo with `AUFTRAG.RESCUEHELO` after this change – starts, holds station, RTB on low fuel?
