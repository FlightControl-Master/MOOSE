# RESCUEHELO 2.7 – DCS test plan

Mission script: `Design/Test_RescueHelo.lua` (setup in the file header). All actions via F10 **RESCUEHELO Test**.
Every 10 s a status line `RHTEST | RH <state> | helo ... | relief ... | pickups ...` goes to `dcs.log`;
F10 *Status* shows the same on screen. RESCUEHELO debug is on: chatter also as text messages.

Tip: run with a player in the carrier slot (SRSQ transmits only with players) and SRS on 127.5 (tower)
and 305 (Marshal/CATCC).

## Session A – basics (≈ 30 min)

| # | Test | Action | Expected | Result |
|---|------|--------|----------|--------|
| T01 | Start, station | Mission start | Helo spawns hot on deck, "airborne, proceeding to station", "on station, plane guard" only when < 150 m / 30 m (status line) | |
| T02 | Station by case | Recovery → Start Case III, later Stop + Start Case I | III: "repositioning" to starboard Delta (1 NM abeam, 300 ft), smooth, no RTB. I: back to close station | |
| T03 | Recovery start report | Start Case I | Tower: "Angel, Tower, Case 1 recovery starting, report plane guard." Helo: "on station, plane guard." | |
| T04 | Case III radio check | Start Case III, wait 2 min | Every 2 min on 305: "Marshal, Angel, radio check." – "loud and clear." Not on 127.5 | |

## Session B – sea rescue (≈ 45 min)

| # | Test | Action | Expected | Result |
|---|------|--------|----------|--------|
| T05 | Simple rescue | Rescue → Survivor 2 NM astern | "man in the water, bearing xxx, 2 miles, proceeding" (magnetic), orbit 20 m over the survivor, orange smoke, "survivor in sight, hoisting", `Rescued` after 1.5 min, RTB "survivor aboard, request charlie", on deck "delivered", new helo ≈ 5 s after landing, back on station | |
| T06 | Close aboard | Survivor 0.3 NM | "close aboard" instead of bearing/distance, no conflict with the carrier | |
| T07 | Several pickups | 3 survivors, 2 pickups | Alpha 1+2 one pickup (one hoist, 2× `Rescued`), then Bravo 1, then RTB with 3 aboard. "man in the water" only once per pickup | |
| T08 | Player ejection over water | Eject within 15 NM | Pilot tracked to the water, pickup at the splash point (not the ejection point), name = player | |
| T09 | Ejection over the deck | Eject while on deck / at the ramp | No pickup; log "landed on a deck, no sea rescue" | |
| T15 | Multicrew | F-14 with a second **player** as RIO, both eject | `Rescued` for "Name" and "Name (crew 2)"; next sortie in the same slot: no "(crew 2)". Note: DCS sends no ejection event for Jester (AI RIO), only crew with an event are rescued | |
| T24 | Recovery pause (2.7) | `RESCUE_PAUSE`: Start Case I, then Survivor 2 NM astern | Rescue start: boss `Paused`, Marshal "recovery paused until further notice". New helo "on station": boss `Recovering` again, Marshal "resuming recovery", no second "recovery starting" report | |
| T25 | Carrier stop (2.7) | `RESCUE_STOP`: a) no recovery, b) Case I (into the wind), each Survivor 2 NM astern | Rescue start: carrier slows to 0 kts (`halt=true`), no AIRBOSS "unexpected standstill" re-route. "on station": a) resumes route, b) back into the wind (`wind=true`) | |
| T27 | Carrier lights (2.7) | Mission time after sunset (or < 30 min before), Supercarrier; Survivor 2 NM astern | Log "carrier illumination mode 2", deck lights on; "on station": "mode -1" (AUTO). At day: no light change | |
| T28 | Night deck transfer (2.7.3) | Night: Survivor 2 NM astern, then Relief → Fuel low now on the new helo | Returning helo circles (DCS AI does not land at night); 5 min after Holding/Landing near the carrier: log "did not land within … deck transfer, despawned", "unable to land, survivor hoisted to the deck" – "copy", new helo spawns on deck. Relieved helo: same log, despawned silently. No helo diverts to an airfield | |
| T26 | Recovery during rescue (2.7) | Survivor 5 NM port, then Start Case I while the helo is away | Recovery is paused at the next RESCUEHELO status (≤ 30 s), tower report answered "engaged in rescue" | |

## Session C – relief (≈ 45 min)

| # | Test | Action | Expected | Result |
|---|------|--------|----------|--------|
| T12 | Normal relief | Relief → Fuel low now | "low state, relief launching", relief hot from deck, "airborne, relieving plane guard", old: "relieved, request charlie" – "charlie", old lands + despawns, relief on station. Watch separation old/relief | |
| T10 | Fuel low en route | Fuel low en route to survivor | "low state, continuing rescue, relief launching"; relief flies to the station, old finishes the hoist, RTB with survivor, handover after landing (status: relief → helo) | |
| T11 | Fuel low with survivor aboard | Fuel low with survivor aboard | No relief launch, old RTB at once with survivor(s), delivered, new helo flies Bravo 1 | |
| T14 | Relief hold | Start Case I, then Fuel low now; after 1 min Stop recovery | "low state, request relief after recovery", no spawn (status `held=true`); ≤ 30 s after stop: "relief launching" | |
| T13 | Emergency air start | Fill helo deck spots, Fuel low now, later Clear deck | Relief spawns in the air 300 m starboard of the station (log "no parking spots ==> air start" or, if SPAWN placed it on an occupied spot, "was never born ... Next spawns in the air" once), handover ≤ 5 s. Leak check: no FLIGHTGROUPs left in InUtero | |
| T16 | Fuel critical | Fuel critical now (no relief pending) | RTB "low state, request charlie", after landing relaunch | |

## Session D – failures and housekeeping (≈ 20 min)

| # | Test | Action | Expected | Result |
|---|------|--------|----------|--------|
| T19 | Helo lost | Failures → Destroy helo (also once during a rescue) | New helo ≤ 30 s; pickup requeued and flown by the new helo; in Returning with survivors: `RescueFailed` "helo lost" | |
| T20 | Lost, relief on deck | Destroy helo, relief on deck | No third helo; relief takes over when airborne | |
| T21 | Leak check | After several helo cycles: Leak check | All old FLIGHTGROUPs "Stopped", only the current helo (and relief) active | |
| T22 | Stop/Start | Stop RESCUEHELO, then Start | Stop: missions cancelled, no new spawns. Start: exactly one helo on station | |

## Session E – strike group and AI (separate mission variants)

| # | Test | Setup | Expected | Result |
|---|------|-------|----------|--------|
| T17 | AI recoveries, Delta | Start Case III (Delta), AI 2-ship to carrier; repeat with Case I (close) | AI aircraft land; no wave-offs/go-arounds caused by the helo | |
| T18 | Strike group | Carrier as unit #2 of a group with destroyers; then destroy unit #1 | Warning "carrier not lead" in the log; helo station relative to the lead (known limit). After loss of #1: does Follow switch to the carrier? (→ decides plan B 3c) | DCS 12/2026: helo at the lead (cruiser); after removing #1 the running Follow switched to the carrier within ~10 s, "on station". Plan B 3c not needed. Use "Destroy carrier group lead" (no blast: an explosion also kills the helo) |
| T23 | AIRWING | AIRWING with `AUFTRAG.RESCUEHELO` instead of RESCUEHELO | Start, station keeping, RTB on low fuel, relief by the AIRWING | DCS 12/2026 (Test_RescueHelo_Airwing.lua, fuel low 90 %): station 2-4 m / 73 m, real fuel low → RTB, new helo from deck on station; destroyed helo replaced within ~30 s. No relief before the old helo leaves (AIRWING has none). A fake FuelLow at high fuel gets reset and the helo is re-tasked |

## Log checks

- `RESCUEHELO ... | Relief helo #n ... launched.` / `Handover to relief helo ...`
- `WARNING: Relief helo could not be launched` (only in T13 if even the air start fails)
- No `stack traceback` with `RescueHelo.lua`, `Auftrag.lua`, `FlightGroup.lua`
- After the despawn of a helo: FLIGHTGROUP stop message (T21)
