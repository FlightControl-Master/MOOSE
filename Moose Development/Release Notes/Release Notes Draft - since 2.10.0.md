# MOOSE - release notes (draft), changes since 2.10.0

## New classes

- `VOICECONTROL`: players call AWACS, FLIGHTCONTROL and AIRBOSS by radio (SRS) instead of the F10 menu. Needs an external speech recognition script and `require` and `package` in `MissionScripting.lua`.

## Behaviour changes - please check your mission scripts

### FLIGHTCONTROL

- `AddHoldingPattern` returns the holding pattern as documented, not the FLIGHTCONTROL. Chained calls like `fc:AddHoldingPattern(...):AddHoldingPattern(...)` have to be split. The pattern can be used for `RemoveHoldingPattern`.
- The default length of a holding pattern is 10 NM. It was 15 NM.
- The default tower frequency is 143 MHz everywhere. Without a given frequency, `SetFrequency` used 305 MHz.
- Players who are cleared for takeoff but stand still for three minutes lose their clearance if other flights want to land, see `SetTakeoffTimeout`. These flights land first.
- Takeoff clearance is only given after a flight that landed has left the runway.
- AI flights that got stuck on their way to the runway are removed after five minutes, or after 15 minutes if they did not leave their parking spot. Flights of an airwing return to their legion. Change the time with `SetStuckTimeout` or switch it off with `SetStuckTimeout(false)`.
