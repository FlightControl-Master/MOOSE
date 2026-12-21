# Air defense emission control – specification (draft)

Status: draft for discussion. Scope: SEAD, SHORAD, MANTIS (ground air defense). Not: naval per-unit control (own arbiter
`_ApplyNavalAlarmState`), CTLD/CSAR.

Trigger: bug report "after recent updates SAMs defend for a comically short time, drive ~2 m, switch back on and die".
Analysis: SEAD 0.5.x (tracked weapons) switches off at `tgo <= Margin` (3–15 s) when the crew reaction time exceeds the
time of flight, and back on 15 s after the weapon is gone. Dark time 18–30 s, no real relocation. Before (2.9.19): dark
for `delay + tti + Padding` (typ. 1.5–2 min). Plus a structural problem: three classes switch the same groups.

---------------------------------------------------------------------------------------------------------------------

## 1. Goals and non-goals

Goals
- G1 One place decides whether a group is LIT (radar on, alarm RED) or DARK (radar off / alarm GREEN). No class switches a
  group directly any more.
- G2 SEAD reaction follows an explicit model with named inputs and parameters, implemented as a pure function that can be
  tested without DCS.
- G3 Behaviour that makes tactical sense: going dark only when it helps, staying dark long enough to relocate, not
  switching back on into the next shot of a salvo.
- G4 Every state change is logged once, with the reason.
- G5 Existing mission scripts keep working (public API of SEAD/SHORAD/MANTIS unchanged, defaults close to 2.9.19).

Non-goals
- Simulating pack-up/emplacement times DCS does not have (we model them as delays, see 4.3).
- Changing MANTIS detection logic, SHORAD zone logic, CTLD.
- Naval groups (keep `_ApplyNavalAlarmState`, may use the arbiter later).

---------------------------------------------------------------------------------------------------------------------

## 2. Terms

| Term | Meaning |
|---|---|
| Group | DCS ground group managed by at least one of SEAD/SHORAD/MANTIS. |
| LIT / DARK | Resulting emission state. LIT = `EnableEmission(true)` or alarm RED; DARK = emission off or alarm GREEN (depending on `UseEmOnOff` of the owner). |
| Lease | Time limited request `{source, want, prio, untilT, reason}` for one group. |
| Arbiter | Per mission singleton (`AIRDEFENSE_ARBITER`, name TBD) that resolves leases into LIT/DARK and applies it. |
| Threat | A tracked weapon (WEAPON object) whose predicted impact zone contains the group. |
| `tgo` | Time to go of a threat, re-estimated every track step (distance / max(speed, 0.5·nominal)). |
| `R` | Crew reaction time (skill dependent, random in a window). |
| `T_move` | Time the group needs to leave the lethal zone: `T_start + D_evade / v`. |

---------------------------------------------------------------------------------------------------------------------

## 2a. Command level: doctrine

Scope: **opt-in for large installations / IADS networks** (several sites, EWR, escorts, decoys). Small setups (a few SAM
sites, SEAD/SHORAD standalone) keep `LEGACY` and need no configuration. The doctrine is what makes tactical play possible:
decoys, ambush, hand-over, shooting at cold aircraft (playbook 2a.5).

Up to now MANTIS had the last word (IADS), SEAD/SHORAD reacted locally, and conflicts were resolved by flags. The new model
separates three layers:

```
  DOCTRINE  (division command, owned by MANTIS; default doctrine for SEAD/SHORAD standalone)
     | policy: who may decide what, posture, ARM response per site class, escalation
     v
  TACTICS   (site level: SEAD timing model, SHORAD wake, MANTIS detection, scoot)
     | proposals: "SA-6 #1: DARK+relocate for 114 s (D3, AGM_88)"
     v
  DOCTRINE FILTER  approve / modify / veto, with reason  (today's SeadAllowSuppression is the embryonic form)
     | leases
     v
  ARBITER   mechanical resolution and apply (chapter 3)
```

MANTIS keeps the last word, but as explicit policy instead of scattered checks.

### 2a.1 Doctrine parameters

| Parameter | Values | Meaning |
|---|---|---|
| `Control` | CENTRAL / AUTONOMOUS | CENTRAL: a site goes LIT only by command (MANTIS detection, escort order). AUTONOMOUS: sites may light up on own detection / when hit. |
| `SelfPreservation` | ALWAYS / UNLESS_TASKED / NEVER | May a site go DARK against an ARM on its own? UNLESS_TASKED: not while it is the only LIT site covering a protected asset / escort duty. |
| `Coverage` | min LIT sites per sector or per protected zone | Before a site goes DARK, command lights a replacement if available (hand-over), else applies `SelfPreservation`. |
| `ARMResponse[class]` | FIGHT / DUCK / RELOCATE (+ MinDark, T_relocMax) per LONG/MEDIUM/SHORT/POINT | Replaces the per-skill doctrine of 4.5; skill still drives reaction time. |
| `EmissionDiscipline` | max continuous LIT time, blink pattern | Reduce exposure (optional, later). |
| `Escalation` | rules: n ARM launches in t s, n sites lost in t s → posture | Posture changes automatically, see 2a.2. |
| `ProtectedZones` | zones / HVAs with priority | Coverage and UNLESS_TASKED refer to these. |

### 2a.2 Postures (escalation states)

| Posture | Typical trigger | Effect |
|---|---|---|
| NORMAL | start | Doctrine as configured. |
| SEAD_THREAT | ≥ n ARM launches in window | ARMResponse one step more defensive (FIGHT→RELOCATE for MEDIUM), escorts LIT, MinDark × 1.5. |
| SURVIVAL | ≥ n sites lost in window | CENTRAL, only POINT/SHORT LIT autonomously, LONG/MEDIUM lit only for confirmed shots (MANTIS "ambush"). |
| Back to NORMAL | no ARM launch / loss for t s | hysteresis to avoid flapping. |

### 2a.3 Presets

| Preset | Control | SelfPreservation | ARMResponse LONG / MEDIUM / SHORT / POINT | Notes |
|---|---|---|---|---|
| `PVO` (Soviet style) | CENTRAL | UNLESS_TASKED | DUCK / RELOCATE / RELOCATE / FIGHT | EWR/GCI driven, strict EMCON. |
| `NATO` | AUTONOMOUS | ALWAYS | FIGHT / RELOCATE / RELOCATE / FIGHT | Decentralized, Patriot/NASAMS style. |
| `LEGACY` | AUTONOMOUS | ALWAYS | LEGACY timing everywhere | 2.9.19 behaviour, default for existing missions. |

Default without explicit doctrine: `LEGACY` (G5). MANTIS users opt in with `MANTIS:SetDoctrine("PVO")` or a table.

### 2a.4 Doctrine test cases

| ID | Situation | Expected |
|---|---|---|
| T-C1 | PVO, ARM at SA-10 that is the only LIT site over a protected airbase, SA-15 escort available | SA-10 stays LIT (UNLESS_TASKED), SA-15 escort LIT; SA-10 DARK only if escort capacity < inbound ARMs. |
| T-C2 | PVO, ARM at SA-10, a second SA-10 covers the same zone | hand-over: second site LIT first, then first DARK (no coverage gap > 5 s). |
| T-C3 | NATO, ARM at Patriot | Patriot FIGHT (stays LIT, engages). |
| T-C4 | 3 ARM launches within 60 s | posture SEAD_THREAT, logged once; back to NORMAL after quiet time with hysteresis. |
| T-C5 | 2 sites lost within 5 min | posture SURVIVAL; LONG sites dark until confirmed shot. |
| T-C6 | LEGACY preset | identical timing to 2.9.19 (T-P8) for all sites. |
| T-C7 | SEAD standalone (no MANTIS) | default doctrine LEGACY, same results as today's SEAD without callback. |
| T-C8 | Doctrine veto of a SEAD proposal | proposal, decision and reason in the log; no lease from the vetoed proposal. |

### 2a.5 Playbook (tactical plays of the network)

Each play = trigger, action, end, and the leases it creates. Plays are enabled per doctrine / preset.

| Play | Trigger | Action | End |
|---|---|---|---|
| P1 Ambush | Contact reported by EWR/neighbours, site has no own LIT need | Site stays DARK (CENTRAL), lights up only when the target is deep inside its envelope (e.g. ≤ 60 % of max range, inside no-escape zone), fires, goes DARK right after the shot (scoot if MOBILE). | Target gone / dead, or shot fired + guidance time. |
| P2 Decoys | ARM threat or SEAD_THREAT posture near a site | Decoy emitters (`AddDecoyGroup`) LIT, real site DARK; real site fires from the dark via P1 when a target comes close. | Threat over + hold time. |
| P3 Flak trap | Bait site LIT (visible), aircraft attack it | Hidden SHORAD/AAA around the bait DARK until attackers are inside their envelope, then LIT. | Attackers gone. |
| P4 Hand-over / rotation | Site must go DARK (ARM, scoot) while it is the coverage of a protected zone; or continuous emission > `EmissionDiscipline` | Light the next site first, then switch off the first (gap ≤ 5 s). Under continuous threat: rotate emitters so none radiates long enough for a clean ARM solution. | Threat over / posture NORMAL. |
| P5 Shoot at cold aircraft | Aircraft inside the envelope, aspect **cold** to the site (flying away, e.g. aspect angle ≥ 120° relative to the line of sight; no ARM can be launched from that geometry) | Site lights up and fires at the departing aircraft (tail chase within kinematic range), goes DARK again before the aircraft can turn hot. Pairs well with P1: let them pass DARK, shoot in the back. | Aircraft turns hot (aspect < 90°) → DARK immediately; or out of range / dead. |
| P6 Escalation | ≥ n ARM launches in window / ≥ n sites lost | Posture change (2a.2): fewer, shorter emissions, P1/P5 instead of continuous LIT. | Quiet time with hysteresis. |

Notes
- P5 needs the aircraft heading/velocity vector from the detection (DETECTION/INTEL contacts, or unit velocity of the
  detected object), aspect angle = angle between the aircraft velocity and the line aircraft→site. Hot = pointing at the
  site (< 60°), beam (60–120°), cold (> 120°). Thresholds settable.
- P5 "turns hot" check every detection cycle and on every shot event of that aircraft (an ARM launch ends P5 at once).
- P1/P5 lease: `MANTIS_PLAY` LIT with short `untilT`, renewed while the play runs; DARK between plays is the baseline.
- Plays must respect the arbiter priorities: SEAD DARK (90) and `MANTIS_AMMO` (100) beat every play.

Play test cases

| ID | Situation | Expected |
|---|---|---|
| T-K1 | P1: flight passes a DARK SA-11 at 60 % range (EWR contact) | SA-11 stays DARK until inside the threshold, LIT, shot, DARK within guidance time + 5 s. |
| T-K2 | P2: HARM shooter approaches a site with 2 decoys | decoys LIT, site DARK; HARMs go for the decoys; site LIT only for P1 shot. |
| T-K3 | P3: Strike flight attacks the bait AAA | hidden SHORAD LIT when attackers are inside its envelope, not before. |
| T-K4 | P4: ARM at the coverage site of an airbase, second site available | second LIT before first DARK, gap ≤ 5 s. |
| T-K5 | P5: F-16 overflies a DARK SA-6 and egresses (cold, inside range) | SA-6 LIT, fires at the tail, DARK again; if the F-16 turns hot → DARK at the next cycle. |
| T-K6 | P5: aircraft cold but launches an ARM backwards (unlikely, e.g. off-boresight) | ARM shot event ends P5 immediately, SEAD rules apply. |
| T-K7 | P5 with an aircraft hot from another direction (second flight) | P5 not started (only if no hot ARM-capable aircraft in range of the site). |
| T-K8 | All plays off (LEGACY) | no `MANTIS_PLAY` leases at all. |

### 2a.6 Doctrine red / blue: sources and derived parameters

Sources (public, approved for release):
- FM 100-2-1 *The Soviet Army: Operations and Tactics* (US Army, 1984) – https://irp.fas.org/doddir/army/fm100-2-1.pdf
- USREDCOM Pam 525-3 / TRADOC TT 100-44-1 *J-SEAD* (1982), chapter on Soviet air defense doctrine –
  https://apps.dtic.mil/sti/pdfs/ADA393443.pdf
- HERO/Sandia *The Development of Soviet Air Defense Doctrine and Practice* (1981) –
  https://apps.dtic.mil/sti/tr/pdf/ADA166753.pdf
- Zimin (ed.) *Air Defense Officer's Handbook* (JPRS translation) – https://www.cia.gov/readingroom/node/1860084
- Vikhor, *Features of the combat employment of SAM troops by the Vietnamese People's Army* (CIA translation, 1973)
- Lambeth, *Kosovo and the Continuing SEAD Challenge* (APJ 2002, RAND MR-1365) – https://ausairpower.net/APJ-Lambeth-Mirror.html
- JP 3-01 *Countering Air and Missile Threats* – https://irp.fas.org/doddir/dod/jp3_01.pdf
- FM 3-01 *U.S. Army Air and Missile Defense Operations* (2020) – https://irp.fas.org/doddir/army/fm3_01.pdf
- MCWP 3-22 *Antiair Warfare* (emission control, engagement zones)
- USAF Doctrine Advisory *Point Defense of Air Bases* (ADWC, WCS, fire control orders)

Red (PVO style) – findings → parameters
| Finding (source) | Parameter / play |
|---|---|
| Rigid central control, target priorities from remote command posts (J-SEAD) | `Control = CENTRAL` |
| Early Vietnam: ambush employment, wide-ranging moves of SAM battalions (Vikhor) | P1 Ambush, relocation after action |
| Serbia: dispersed and mobile, radars activated only selectively (Lambeth) | P1, `EmissionDiscipline` |
| Serbia: emit ~20 s, then shut down to avoid HARM shots (EA-6B commander, Lambeth) | `EmissionDiscipline`: short LIT windows – but in DCS no SAM can acquire, lock and fire within 20 s, older systems are slow. Window per type = `T_engage(type)` + guidance time + margin, measured (T-D12), not a fixed 20 s. |
| Serbia: network cued SAMs/MANPADS/AAA at sites without own active radar; passive EO tracking (Lambeth) | Cueing from EWR/neighbours decides WHEN a site lights up; the DCS AI still has to acquire with its own radar (no track hand-over). EO tracking exists only for few DCS units (e.g. MT-LB based systems) → EO plays only for those, determined per unit. |
| Serbia: majority of fixed-SAM launches unguided, ~1/3 guided (Lambeth, estimate) | optional "barrage" play (launch without own radar) – DCS feasibility TBV |
| Serbia: fired at the last aircraft of departing strike formations (Lambeth) | **P5 shoot at cold aircraft** (historical) |
| Serbia: tried to draw aircraft down into MANPADS/AAA envelopes (Lambeth) | P3 Flak trap (historical) |
| Serbia: well over half of 743 HARMs were pre-emptive shots (Lambeth) | SEAD must handle ARMs without target data (hit zone prediction) – already in SEAD 0.5 |
| Serbia: NATO confirmed only 3 of ~25 mobile SA-6 batteries destroyed (Lambeth) | Survivability target for tests: mobile sites survive single HARMs when tgo > T_move |

Blue (NATO/US style) – doctrine → parameters
| Doctrine element (JP 3-01, FM 3-01, AF point defense advisory) | Parameter |
|---|---|
| Air defense warning condition (ADWC) white / yellow / red | Posture NORMAL / SEAD_THREAT(alert) / attack imminent |
| Weapons control status (WCS) free / tight / hold | `Control`: free = autonomous engage, tight = engage confirmed hostiles, hold = self-defense only |
| Fire control orders from the control and reporting center / AWACS | Command LIT orders (escort, hand-over) |
| Engagement zones MEZ / FEZ / JEZ, base defense zone (MCWP 3-22) | `ProtectedZones`, coverage; no LIT outside the site's MEZ |
| Emission control (MCWP 3-22) | `EmissionDiscipline`, rotation (P4) |
| Point defense of air bases / HVAs | `SelfPreservation = UNLESS_TASKED` for point defense sites |

Preset values derived from this (to be confirmed):
- `PVO`: CENTRAL, UNLESS_TASKED, plays P1, P2, P3, P4, P5, P6, LIT windows per type from `T_engage` (T-D12), MOBILE sites RELOCATE.
- `NATO`: WCS tight (confirmed hostiles), ALWAYS, plays P4, P6, ARMResponse FIGHT for LONG (Patriot), POINT FIGHT.

---------------------------------------------------------------------------------------------------------------------

## 3. Arbiter

### 3.1 Interface

```lua
ARBITER:Request(group, source, want, prio, untilT, reason)  -- add or replace the lease of (group, source)
ARBITER:Release(group, source)                               -- remove the lease of (group, source)
ARBITER:Get(group) -> want, source, reason                   -- current resolved state
ARBITER:IsDarkBy(group, source) -> boolean                   -- e.g. "is SEAD holding this group dark?"
```
One lease per (group, source). Sources: `SEAD`, `SHORAD`, `MANTIS_DETECT`, `MANTIS_ARMESCORT`, `MANTIS_SCOOT`,
`MANTIS_JAMMER`, `MANTIS_HIT`, `MANTIS_AMMO`, `USER` (script / callback).

### 3.2 Resolution

1. Drop expired leases (`untilT <= now`).
2. Highest `prio` wins. Equal prio: DARK wins over LIT (safe side), then newest lease.
3. No lease: baseline of the owner (MANTIS: DARK; SHORAD: DARK; SEAD only: LIT = mission default).
4. Apply only on change. Re-apply once after 1 s if DCS did not take it (alarm state is sometimes ignored right after spawn
   or route change) – verify in DCS, see T-A9.

### 3.3 Priorities (proposal)

| Prio | Source | Want | Rationale |
|---|---|---|---|
| 100 | `MANTIS_AMMO` (radar lost / empty and may sleep) | DARK | A site without radar or missiles must not radiate. |
| 90 | `SEAD` suppression | DARK | Evasion beats everything else that wants LIT. |
| 80 | `MANTIS_SCOOT`, `MANTIS_JAMMER` | DARK | Relocating / jammed. |
| 70 | `SEAD` fight (doctrine FIGHT, 4.5) | LIT | Stay up to engage the ARM. |
| 60 | `MANTIS_ARMESCORT` | LIT | Escort for a neighbour under ARM attack. |
| 50 | `SHORAD` wake | LIT | Point defence on alert. |
| 40 | `MANTIS_HIT` (site hit / unit lost) | LIT | Hold RED after a hit. |
| 30 | `MANTIS_DETECT` | LIT | Contact in range. |
| 10 | `USER` | any | Explicit script control (can be raised by the script). |

Open: does `MANTIS_HIT` beat a running SEAD suppression? Today: no (suppressed check). Keep.

### 3.4 Invariants (tested)

- I-A1 While a SEAD DARK lease is valid, the group is DARK. No other source (except prio ≥ 90) can switch it on.
- I-A2 The applied state always equals `Resolve(leases, now)` within 1 s.
- I-A3 A dead group has no leases (cleanup on Dead/RemoveUnit).
- I-A4 Stopping SEAD/SHORAD/MANTIS releases all its leases (no stale DARK after Stop).
- I-A5 Exactly one log line per state change: `group: LIT->DARK by SEAD (reason)`.

---------------------------------------------------------------------------------------------------------------------

## 4. SEAD timing model

### 4.1 Inputs

| Input | Source |
|---|---|
| Weapon class | Table per weapon type (4.2). |
| `tgo(t)` | WEAPON track, every `TrackInterval` (0.5 s). Untracked: estimate `distance / nominal speed`. |
| Skill | Unit skill of the group leader (`Random` → random per event). |
| `R` | `random(DelayOn[skill])`. |
| Mobility | Per group, 4.3. |
| Escort capacity | MANTIS ARM capacity of own group + layered escorts (existing `SeadAllowSuppression`). |
| Doctrine | Per SEAD object, 4.5. |

### 4.2 Weapon classes

| Class | Examples (DCS types in `HarmData`) | Going dark helps? | Moving helps? |
|---|---|---|---|
| ARM_MEMORY | AGM_88, X_58, X_31, LD-10, ALARM (TBV) | No (flies to last known position) | Yes |
| ARM_NOMEMORY | AGM_45, AGM_122, X_28, X_25/Kh25 MPU (TBV) | Yes | Yes |
| STANDOFF | AGM_84, AGM_154, BGM_109, HY-2, AGM_65 | No | Yes |
| DECOY | ADM_141A (TALD) | No – reacting is what the decoy wants | No |

TBV = to be verified in DCS (T-D3). New field in `HarmData`: `class`. Unknown types → ARM_MEMORY (safe default).

### 4.3 Mobility

Per group, determined once (and after unit loss):
- STATIC: any emitter-relevant unit (search/track radar, launcher) has `GetSpeedMax() == 0` → only emission control,
  no relocation.
- MOBILE: all units can move → relocation.
- EWR: red EWRs (e.g. 1L13, 55G6) are currently static in DCS; ED has announced to make them mobile. Mobility is
  therefore determined at runtime (`GetSpeedMax()`), never from a type list – mobile EWRs then automatically get
  RELOCATE. Until then an EWR under ARM attack can only go DARK; command (2a) should then hand over the picture to a
  neighbour EWR / AWACS (P4) instead of losing coverage.
- Parameters per mobility class (defaults, settable):
  - `T_start` (crew stops emitting, starts moving): MOBILE 10 s (Excellent) … 20 s (Average).
  - `D_evade` lethal radius + margin: 150 m (HARM warhead ~ 30 m; position error of memory guidance).
  - `v` relocation speed: 40 km/h off road (`RelocateGroundRandomInRadius` speed is km/h).
  - `T_move = T_start + D_evade / v` → ~ 25–35 s.
  - `MinDark` minimum dark time after switching off: MOBILE 90 s, STATIC 30 s.

### 4.3a DCS unit data (Quaggles datamine, DCS 2.9.34.31370)

Extracted with `Design/extract_airdefense_units.lua` into `Design/AirDefense_Units_DCS_2.9.34.csv` (107 air defense units:
type, roles, MaxSpeed, detection/threat range, sensors, `mount_before_move`, `fire_on_march`,
`toggle_alarm_state_interval`, `depends_on_unit`). Core DCS only, no mods (HDS, CHAP partly included).

Findings that change the model:
- **`toggle_alarm_state_interval`** – DCS has a per-unit delay for switching the alarm state: SA-11 SR 60 s, SA-10 CP
  60 s, Roland radar 60 s, IRIS-T SLM STR 30 s, SA-11 CP 20 s, SA-11 LN 15 s, SA-6 STR 10 s, SA-15 10 s, SA-8/SA-13/
  Gepard/Linebacker 5 s, Shilka/Pantsir 4 s, Tor M2 3 s. The group is only as fast as its slowest emitter in the kill
  chain. Consequences:
  - `T_engage(type)` (RED → first launch) contains this delay; T-D12 measures the total.
  - Switching DARK is **not** delayed (T-D12 run 1, see 4.3b: radar off within one poll, 0.5 s, for all types). The
    interval applies only to GREEN → RED. `tOff` in 4.4 needs no lead time for the toggle.
  - Short LIT windows (P1, P5, EmissionDiscipline) are impossible for SA-10/SA-11/Roland: toggling costs a minute.
- **`mount_before_move`** (stow before moving): SA-6, SA-11, SA-15, HQ-7, IRIS-T SLM → `T_start` larger; SA-8, SA-13,
  SA-19, Pantsir, Gepard, Shilka (no flag, several `fire_on_march`) can move at once.
- **MaxSpeed 0 (STATIC)**: SA-2, SA-3, SA-5, Hawk, Patriot LN/STR, NASAMS, Rapier, SON-9, 55G6, FPS-117, P-19.
  **1L13 EWR has MaxSpeed 75** in the data although it does not move in game today (per user) – mobility must be
  verified in DCS, not only read from the DB (T-D12 mobility test, first results in 4.3b).
- **OPTIC sensor** in the DB: SA-8, SA-11 LN, SA-15, Tor M2, SA-19, Pantsir, HQ-7, Roland, Gepard, Shilka, PGZ-09,
  Linebacker, Avenger, Rapier OTR, Dog Ear, Japanese AAA. Whether the AI engages optically while the radar is DARK is
  open (in game only few units do, per user) – test, do not assume.
- **`depends_on_unit`** gives the kill chain (LN → TR → CP → SR). The measuring mission can compose complete groups
  from this automatically (no ME templates needed).

### 4.3b T-D12 measurement, run 1 (batch SHORT, DCS, 2026-12-21)

Valid results:

| System | `toggle_alarm_state_interval` (DB) | radar_on measured (3+3 runs) | track → shot (single runs) |
|---|---|---|---|
| SA-8 | 5 | 5.5 | – |
| SA-15 | 10 | 10.5 | 6.1 |
| SA-19 | – | 2.5 | 7.0 / 6.2 |
| Roland (ADS) | – (Roland Radar 60, does not gate) | 2.5 | 10.6 / 9.7 / 10.7 |
| Rapier | – | 0.5 | 1.9 |
| Gepard | 5 | 5.0–5.5 | (shot before track: optical?) |
| Pantsir (CHAP) | 4 | 4.5 | 7.0 |
| Tor M2 (CHAP) | 3 | 3.5 | 5.8 / 6.2 |
| Shilka | 4 | never reported by `getRadar` | – |

- **Switch-on = DB interval + ≤ 0.5 s poll.** `T_on(type)` = max interval of the emitters of the kill chain can be taken
  from the database; it does not need to be measured per type. To confirm for MEDIUM/LONG (above all SA-11 60 s, SA-10).
- **Switch-off is instant** (radar_off = 0.5 s = first poll, every type, every run). Asymmetry: going DARK is free,
  coming back costs `T_on`. This favours early DARK and makes re-lighting the expensive decision (E1–E4).
- **Lock → launch ≈ 6–11 s** for radar SHORAD (Rapier 2 s). Model: `T_engage = T_on + T_acq(geometry) + T_lock2fire`.
- **Mobility:** every mobile unit started moving ~40–44 s after the move order (GREEN), Rapier immobile (as DB),
  Roland Radar covered only half the distance of the ADS. `T_start` ≥ 40 s is a strong constraint on scoot (D2/D3).
  Chaparral 0.5 s is probably an artefact (baseline was the spawn position). TBV in run 2: RED vs GREEN.

Batch MEDIUM (same script v1, partial log, 5 runs):

| System | DB interval | radar_on | track | shot | track → shot |
|---|---|---|---|---|---|
| SA-11 | SR 60, CC 20, LN 15 | 58.5–60.5 (5 runs) | 80.5 / 82.0 | 85.8 / 86.7 | ≈ 5 |
| HQ-7 | – | 2.5 | 171 / 212 (geometry) | 181.3 / 222.4 | 10.3 / 10.4 |
| IRIS-T SLM (CHAP) | STR 30 | (not reported) | – | 34.2 / 34.9 / 34.2 | – |

- SA-11: the 60 s of the search radar dominate, track follows ~20 s later (= CC interval: the chain may switch
  sequentially, TBV), first launch after ~86 s. **`T_engage(SA-11) ≈ 86 s`** – a LIT window for SA-11 is 1.5 min.
- IRIS-T: 34 s in three runs and at both distances = STR 30 s + ~4 s. Very reproducible.
- `Unit.getRadar` reports nothing for SA-2, SA-3, SA-6, Hawk, NASAMS, IRIS-T (and Shilka), although they fire.
  v2 adds `det` (group controller detects the target by radar) and a `TRADAR` line per unit (hasSensors/getRadar).
  For the arbiter this means: the emission state must be taken from the commanded alarm state plus `T_on`,
  not from `getRadar`.
- SA-2 never fired in five runs, Hawk once: kill chain or geometry, to be clarified with v2 (`TEV`, `TRADAR`).

Batch ALL, script v2.1 (target circles the site, attribution by shooter), first run at 50 % – the only run with full
ammo (see below). Times in s after GREEN → RED:

| System | radar_on | det | track | first fire | react | lock → fire |
|---|---|---|---|---|---|---|
| SA-8 | 5.5 | 0.5 | 5.5 | 27.1 | 21.6 | 21.6 |
| SA-13 (IR) | – | – | – | 12.5 | 12.0 | – |
| SA-15 | 10.5 | 0.5 | 10.5 | 19.3 | 8.8 | 8.8 |
| SA-19 | 2.5 | 0.5 | 2.5 | 10.0 | 7.5 | 7.5 |
| Roland | 2.5 | 0.5 | 2.5 | 14.4 | 11.9 | 11.9 |
| Rapier | 0.5 | 11.0 | 31.5 | 35.0 | 34.5 | 3.5 |
| Chaparral (IR) | – | – | – | 10.5 | 10.0 | – |
| Avenger (IR) | – | – | – | 6.8 / 4.8 | 6.3 / 4.3 | – |
| Linebacker (IR) | – | – | – | 10.6 | 10.1 | – |
| Gepard | 5.5 | 0.5 | 5.5 | 9.7 | 4.2 | 4.2 |
| Shilka | 4.5 | 0.5 | 4.5 | 10.6 | 6.1 | 6.1 |
| Pantsir (CHAP) | 4.5 | 0.5 | 4.5 | 11.5 | 7.0 | 7.0 |
| Tor M2 (CHAP) | 3.5 | 0.5 | 3.5 | 10.7 | 7.2 | 7.2 |
| HQ-7 | 2.5 | 0.5 | 3.0 | 14.4 | 11.9 | 11.4 |
| SA-11 | 58.0 | 0.5 | 79.0 | 84.7 | 26.7 | 5.7 |
| IRIS-T SLM (CHAP) | (n/a) | 0.5 | – | 34.6 / 34.6 | 34.1 | – |
| SA-2 | (n/a) | 0.5 | – | 45.3 | 44.8 | – |
| SA-5 | (n/a) | 0.5 | – | 62.4 | 61.9 | – |
| SA-6 | (n/a) | 0.5 | – | 152.2 | 151.7 | – |
| SA-3, SA-10, Hawk | (n/a) | 0.5 | – | no launch in 370 s | – | – |
| NASAMS, Patriot | placed on water – invalid | | | | | |

- `det` = 0.5 everywhere: the controller "detects" the target from the first poll even while GREEN (datalink /
  EWR picture), so `det` is not a radar-on indicator.
- `hasSensors(Unit.SensorType.RADAR)` is false at runtime for SA-2/3/5/6/10, Hawk, NASAMS, Patriot, IRIS-T (and
  SA-13), although the DB lists a RADAR sensor. Up to v2.3 the script queried `getRadar` only behind this check –
  "getRadar silent" was a script artefact. v2.4 queries every unit: SA-13 then reports radar on after 5.5 s and a
  track after 5.5 s (lock → fire 6 s). Consequence for MOOSE code: never gate `getRadar` with `hasSensors(RADAR)`.
- Radar SHORAD: lock → fire 4–12 s; SA-8 is the outlier with 22 s. IR systems fire 5–12 s after RED.
- **T_engage (RED → first launch) for the defaults:** SHORAD 10–35 s, SA-8 27 s, IRIS-T 35 s, SA-2 45 s, SA-5 62 s,
  SA-11 85 s, SA-6 150 s (to be confirmed: very slow). SA-3, SA-10 and Hawk did not fire at a target circling at
  constant distance – v3 test with an inbound target needed (crossing geometry vs. launch logic).
- Runs 2/3 and 80 %: almost no launches – the sites had emptied their launchers on the immortal target during run 1
  (300 s timeout). Script v2.2 sets each site GREEN as soon as it is done and respawns all sites before every run.
- SA-11 run 2: radar_on 28 s instead of 60 s – left-over alarm-state timer from run 1? Respawn removes this effect.

Batch SHORT, script v2.2 (Iraq, respawn before every run, 3 runs per distance, all runs valid). Mean values in s,
50 % / 80 % of the threat range:

| System | radar_on | track | first fire | lock → fire | **T_engage default** |
|---|---|---|---|---|---|
| SA-8 | 5.5 | 5.5 / 8.3 | 26.6 / 28.2 | 21.1 / 19.8 | **28** |
| SA-13 | 5.5 (v2.4) | 5.5 (v2.4) | 11.6 / 11.7 | 6.0 / 6.3 (v2.4) | **12** |
| SA-15 | 10.5 | 10.5 | 19.3 / 21.1 | 8.8 / 10.6 | **21** |
| SA-19 | 2.5 | 2.5 | 9.3 / 9.7 | 6.8 / 7.2 | **10** |
| Roland | 2.5 | 2.5 | 13.3 / 14.6 | 10.8 / 12.1 | **15** |
| Rapier | 0.5 | 31.0 | 35.3 / 35.8 | 4.3 / 4.8 | **36** |
| Chaparral (IR) | – | – | 8.2 / none at 6.8 km | – | **9** (short IR acquisition) |
| Avenger (IR) | – | – | 5.7 / 6.2 | – | **7** |
| Linebacker (IR) | – | – | 9.0 / 10.0 | – | **10** |
| Gepard | 5.5 | 5.5 | 9.2 / 9.6 | 3.7 / 4.1 | **10** |
| Shilka | 4.5 | 4.5 | 11.0 / 11.7 | 6.5 / 7.2 | **12** |
| Pantsir (CHAP) | 4.0–4.5 | 4.5 | 12.6 / 10.9 | 8.1 / 6.4 | **13** |
| Tor M2 (CHAP) | 3.5 | 3.5 | 11.7 / 11.4 | 8.2 / 7.9 | **12** |

- Spread between runs is ±2 s, distance barely matters: **`T_engage` is a constant per type**, the default table
  above (max of the means, rounded up) goes into the timing model. Radar systems: `T_engage ≈ T_on + T_lock2fire`.
- Rapier: radar on after 0.5 s, but track only after 31 s (optical tracker chain) – slowest SHORAD.
- SA-8 lock → fire ~20 s, twice as slow as SA-15/Tor.
- Mobility test of this run is not usable (targets still alive, units engaged while moving; GREEN lines missing).
  v2.3: targets removed, fresh sites, 75 s settle in the alarm state, then the move order.
- SHORT repeated with v2.4: all values within ±1 s of the table – reproducible.
- v2.3 mobility test: no unit moved at all (GREEN and RED); v2.4 sets the alarm state again right before the
  move order and re-issues it once after 45 s.
- TRADAR was logged after the site had already gone GREEN (all `on=false`); v2.3 logs it at the first shot.

Batch MEDIUM, script v2.3 (Iraq, respawn, 3 runs per distance). First fire in s, 50 % / 80 %:

| System | 50 % (3 runs) | 80 % (3 runs) | **T_engage default** | Remark |
|---|---|---|---|---|
| HQ-7 | 13.0 / 13.5 / 12.9 | 14.5 / 43.4 / 34.7 | **14** | at 80 % track sometimes late (24–34 s) |
| IRIS-T SLM (CHAP) | 34.5 / 34.7 / 35.1 | 34.1 / 34.2 / 34.2 | **35** | most constant system of all |
| SA-6 | 149.9 / 198.1 / 37.6 | 47.1 / 37.0 / 50.2 | **50** | bimodal: 37–50 s or 150–200 s |
| SA-2 | 45.1 / 81.4 / 49.5 | – / – / – | **50** (80) | no launch at 34 km crossing target |
| NASAMS | 67.9 / 68.6 / 70.0 | – / – / – | **70** | no launch at 12 km |
| SA-11 | 83.0 / 37.8 / 86.8 | – / – / – | **87** | radar_on 58–60 s, in run 2 28 s (twice now, also with respawn); no launch at 40 km |
| SA-3, Hawk | – | – | open | no launch in any run |

- Long-range systems do not fire at 80 % on a target that only crosses at constant distance (SA-2, SA-11,
  NASAMS), SA-3/Hawk not even at 50 %: the launch logic wants a closing target. v3 option: inbound target.
- SA-6 bimodal: the slow runs probably wait for a favourable aspect; the default uses the fast mode, the slow
  mode is a margin for LIT windows.
- SA-11 run 2 with 28 s instead of 60 s: not a left-over timer (respawn), cause open.

Batch LONG, script v2.4 (getRadar fix, CIRCLE, Iraq). Times in s, 50 % / 80 %:

| System | radar_on | track | first fire | lock → fire | Remark |
|---|---|---|---|---|---|
| SA-5 | 0.5 (RPC 5N62V, RLS 19J6) | 7.5–89 | 61 / 63 / 126 – 79 / 144 | **54–57, very constant** | **T_engage ≈ 62 s** with early track |
| Patriot | 0.5 (STR) | 4.0 (1 of 6) | 13.9 (1 of 6) | 9.9 | 5 of 6 runs no track – CIRCLE geometry? |
| SA-10 | 58–90 (64H6E SR) | – | – | – | no track in 6 runs, 40B6M TR never on |

- getRadar fix confirmed: Patriot STR, SA-5 RPC/RLS and SA-10 SR report `on=true` although `hasSensors(RADAR)` is
  false. `getSensors()` returns an empty table for these units.
- SA-10 radar_on varies 58–90 s (DB: CP 60 s) – more than the SHORAD toggles, maybe chained (CP → SR).
- SA-5: the launch waits ~55 s after track regardless of distance – the slowest kill chain measured.
- Patriot and SA-10 have to be repeated with `T.PATTERN = "INBOUND"`.
- Mobility (v2.3 logic): GREEN – SA-10 launchers start after 19.5 / 23 s, CP after 31.5 s, TR and SR do not move;
  Patriot and SA-5 static (as DB). RED – nothing moves. Together with SHORT v2.3 (nothing at all) the mobility test
  is not yet reliable; v2.4 move logic to be run.

Invalid in run 1 (fixed in script v2):
- track/shot/hit times of 100–200 s: the race-track in front of the site was mostly outside the small SHORAD envelopes
  (legs shorter than the F-15 turn radius). v2: polygon around the site at constant distance, 130 m/s, envelope time
  `env` and `react = first fire − max(radar_on, env)` logged.
- hits before shots and hits without shots (SA-13, Shilka, SA-19, Avenger, Linebacker): hits were attributed by target
  only, gun fire produced no shot event. v2: attribution by shooter group, raw events as `TEV` lines.

### 4.4 Switch-off decision

At detection time `tD = t0 + R'` with `R' = min(R, tgo0 / 2)` (old speed-up rule, now for tracked weapons too), except
far shots (`tgo0 > FarShot`, default 600 s): `tD` = first track step with `tgo <= StayActive` (90 s).

Decision at `tD` with current `tgo`:

| Case | Condition | Action |
|---|---|---|
| D1 | class DECOY | no reaction (log only). Optional: `Decoy=react` for 2.9.19 behaviour. |
| D2 | class ARM_NOMEMORY | DARK now (moving optional if MOBILE). |
| D3 | class ARM_MEMORY or STANDOFF, MOBILE, `tgo > T_move` | DARK + relocate. |
| D4 | class ARM_MEMORY or STANDOFF, `tgo <= T_move` or STATIC | Doctrine (4.5). |
| D5 | Callback / ARM capacity says "defend yourself" (existing `SeadAllowSuppression` = false) | FIGHT lease (LIT) until threat over. |

Last moment rule stays as safety net: at `tgo <= Margin` a group that should be DARK and is not yet → DARK.

### 4.5 Doctrine when evasion is too late (D4)

Note: with a command doctrine (2a) the response comes from `ARMResponse[site class]`; the per-skill table below is the
default for the LEGACY/standalone case.

| Doctrine | Behaviour | Default for |
|---|---|---|
| FIGHT | Stay LIT, engage the weapon (needs missiles; otherwise falls back to DUCK). | Excellent, High |
| DUCK | DARK anyway (helps only vs ARM_NOMEMORY; for ARM_MEMORY at least no re-acquisition by a second ARM). | Good, Average |
| LEGACY | 2.9.19 timing: off at `min(R, tti/2)`, on at `2R + tti + Padding`. | `SEAD:SetLegacyTiming(true)` |

Settable per SEAD object, optionally per skill.

### 4.6 Switch-on decision

The SEAD DARK lease ends when ALL hold:
- E1 No threat left for this group: all attached weapons gone (impact, shot down, lost) + `Padding` (15 s).
- E2 `now >= tOff + MinDark`.
- E3 MOBILE: relocation finished (group speed < 1 km/h for 5 s, or `T_relocMax` = 180 s elapsed – stuck vehicles).
- E4 (optional, `HoldWhileShooterInRange`) no known ARM shooter within its weapon range of the group, max `T_holdMax`
  (300 s) – avoids "switch on into the next shot".

Fallback end (watchdog): `tOff + max(MinDark, 2·tti0 + R + Padding)` if no impact is reported (track lost).
Each new threat for the same group extends the lease (salvo), never shortens it.

### 4.7 Pure decision function

```lua
-- No DCS calls. All inputs as plain values; returns a plan.
SEAD.Plan(input) -> { action = "DARK"|"FIGHT"|"NONE", offAt = t, relocate = bool, minOnAt = t, reason = "..." }
SEAD.CanEnd(state, now) -> boolean, reason
```
The DCS side (events, WEAPON track, arbiter calls) only feeds inputs and executes plans.

---------------------------------------------------------------------------------------------------------------------

## 5. Interplay

| Situation | Expected |
|---|---|
| ARM at A, A suppressed; SHORAD wake around A | SHORAD neighbours LIT (prio 50); A stays DARK (SEAD 90). Today: neighbour that is itself SEAD-suppressed is woken (bug). |
| ARM at A, layered escorts B, C | B, C LIT via `MANTIS_ARMESCORT` until threat over; A per 4.4/4.5 (FIGHT if capacity suffices). |
| Shoot & scoot after own shot | `MANTIS_SCOOT` DARK lease for hold time; SEAD threat during scoot extends via SEAD lease. |
| Jammer | `MANTIS_JAMMER` DARK; SEAD does not plan (existing veto). |
| Radar unit lost (`trLost`) | `MANTIS_AMMO` DARK forever (prio 100). |
| Group respawned (same name) | Leases bound to the DCS group ID, new group starts clean. |

---------------------------------------------------------------------------------------------------------------------

## 6. Logging

One line per decision, one per state change:
```
SEAD  | SA-6 #1 | AGM_88 ARM_MEMORY | tgo0 48s R 35s->24s | MOBILE T_move 30s | D3 DARK+relocate off@+24 minOn@+114
ARBIT | SA-6 #1 | LIT->DARK by SEAD (D3 AGM_88)
SEAD  | SA-6 #1 | threat gone (impact) | E1 ok, E2 wait 41s, E3 moving
ARBIT | SA-6 #1 | DARK->LIT by MANTIS_DETECT (SEAD lease ended: E1-E3)
```

---------------------------------------------------------------------------------------------------------------------

## 7. Test cases

### 7.1 Stub tests (pure functions, no DCS)

Plan function, table driven: distance × skill × weapon class × mobility × doctrine.

| ID | Input | Expected |
|---|---|---|
| T-P1 | AGM_88, 40 km (tgo0 ≈ 40 s), Average (R 40–60), MOBILE | `R' = 20` → off at +20, tgo 20 < T_move 30 → D4 → DUCK (Average) → DARK at +20. Not "3 s before impact" as today. |
| T-P2 | AGM_88, 80 km (tgo0 ≈ 80 s), Good (R 30–50), MOBILE | `R' ≤ 40` → tgo ≥ 40 > 30 → D3 DARK + relocate. |
| T-P3 | AGM_88, 130 km (tgo0 ≈ 130 s), Excellent | not far (< 600 s): `R' = R` (10–30) → D3. |
| T-P4 | Far shot: AGM_84 260 km (tgo0 ≈ 1000 s) | waits until tgo ≤ 90, then D3/D4. |
| T-P5 | AGM_45 Shrike 10 km (tgo0 ≈ 15 s), Average | `R' = 7` → D2 DARK at +7. |
| T-P6 | ADM_141A | D1 no reaction. |
| T-P7 | AGM_88 at STATIC SA-10 | D4 → doctrine (High → FIGHT if missiles, else DUCK). |
| T-P8 | `SetLegacyTiming(true)` | off/on exactly as 2.9.19 formula. |
| T-P9 | tgo0 = 0 (shot point blank / bad data) | No division by zero, DARK immediately (last moment rule). |
| T-P10 | Unknown weapon type | Treated as ARM_MEMORY with AGM_88 data. |

End function:

| ID | Situation | Expected |
|---|---|---|
| T-E1 | Impact at +30, off at +20, MOBILE, still moving at +130 | ends at E3 (stopped 5 s) or +200 (`T_relocMax`). |
| T-E2 | Impact at +30, off at +20, STATIC | ends at max(+45 Padding, +50 MinDark) = +50. |
| T-E3 | ARM shot down by escort at +10 (before off) | No DARK at all if not yet off; if off: MinDark applies. |
| T-E4 | Second ARM of the salvo launched at +25 (during Padding of the first) | Lease extended, no LIT between. |
| T-E5 | Second ARM launched at +200 (after LIT) | New evaluation, normal reaction (R again). |
| T-E6 | Track lost (no impact callback) | Watchdog fallback end. |
| T-E7 | Shooter still in range (E4 on) | Hold until shooter out of range or `T_holdMax`. |

Arbiter:

| ID | Situation | Expected |
|---|---|---|
| T-A1 | SEAD DARK 90 + MANTIS_DETECT LIT 30 | DARK. |
| T-A2 | SEAD DARK expires, MANTIS_DETECT still valid | LIT, one log line. |
| T-A3 | SHORAD wake (50) for a group under SEAD DARK (90) | stays DARK (regression test for the found bug). |
| T-A4 | Two equal prio leases DARK/LIT | DARK. |
| T-A5 | Stop MANTIS during SEAD suppression | MANTIS leases gone, SEAD lease stays, DARK until SEAD end. |
| T-A6 | Stop SEAD during suppression | SEAD lease gone → baseline/other leases decide. |
| T-A7 | Group dead | leases removed, no apply on dead group, no error. |
| T-A8 | `MANTIS_AMMO` DARK 100 + SEAD FIGHT 70 | DARK. |
| T-A9 | Apply ignored by DCS (verify) | re-apply after 1 s, then log a warning. |
| T-A10 | 200 groups, 1000 lease changes | no per-frame work; resolve only on change (performance). |

### 7.2 DCS scenarios (test mission, F10 menu)

| ID | Scenario | Pass criterion |
|---|---|---|
| T-D1 | F-16 AI fires single AGM-88 at SA-6 from 40/80/130 km, skills Average/Excellent | Dark ≥ MinDark, site moved ≥ D_evade when tgo allowed it; log matches plan. |
| T-D2 | Salvo of 4 AGM-88 at SA-11 at 5 s interval | no LIT between missiles. |
| T-D3 | One shot per weapon type of `HarmData`, radar off at tgo = 20 s | Record hit/miss → fill the `class` column (memory or not). |
| T-D4 | SA-10 (STATIC parts) + SA-15 escort, layered ARM defense on | SA-15 LIT, shoots ARMs; SA-10 per doctrine. |
| T-D5 | Two SHORAD-set SAMs, ARM at each | No re-lighting of the suppressed one by the neighbour's wake (bug regression). |
| T-D6 | SA-6 relocating into a river / cliff | E3 timeout ends the hold, no endless DARK. |
| T-D7 | TALD (ADM-141A) wave followed by AGM-88 | No reaction to TALD (D1), normal reaction to AGM-88. |
| T-D8 | Shoot & scoot + ARM during scoot | stays DARK, hold extended. |
| T-D9 | MANTIS Stop/Start during an active suppression | no stale DARK, no LIT during SEAD hold. |
| T-D10 | Player-controlled (Combined Arms) SAM | not touched (or documented if it is). |
| T-D12 | (systems composed automatically from `depends_on_unit`, see 4.3a) Script: `Design/Test_SAM_EngageTimes.lua` (standalone, batches SHORT/MEDIUM/LONG). Engagement timeline per SAM type (SA-2, SA-3, SA-6, SA-8, SA-10, SA-11, SA-15, Hawk, Patriot, NASAMS, …): target at 50 % and 80 % of max range, group switched GREEN→RED by script | Measure `T_engage` = RED → first launch, and time to impact. Result table feeds the LIT windows (P1, P5, EmissionDiscipline) and `T_engage` defaults per type. |
| T-D11 | Mission designer's mission ("Battle for Hue" style, MANTIS + SEAD + CSAR) 1 h | No errors in dcs.log, SAMs survive single HARMs from far, die to good shots inside T_move. |

### 7.3 Edge cases checklist

- tgo0 shorter than any reaction (point blank) → last moment rule only.
- tgo grows (weapon turns away, hit zone prediction moved) → threat removed for this group when the predicted zone no
  longer contains it; no immediate LIT before `MinDark`.
- Weapon without target data (PB/TOO) → hit zone candidates; every candidate gets a threat; impact ends all.
- Same weapon tracked by SEAD and SHORAD and MANTIS (three WEAPON objects) → arbiter makes double handling harmless.
- Weapon gone before first track step → treated as impact at t0 (no DARK if not yet off).
- Group partially destroyed during relocation → mobility re-evaluated; dead radar → `MANTIS_AMMO` DARK.
- Group out of missiles → FIGHT impossible → DUCK.
- Mixed skills in a group → leader's skill (document).
- `Random` skill → one draw per threat, not per track step.
- Relocation route conflicts with designer's route → after the hold, the original route is not restored (today's
  behaviour) – keep, document; option `RestoreRoute` later.
- Mission time acceleration → all times via `timer.getTime()`, no os.time.
- Multiple SEAD objects with overlapping prefixes → same source `SEAD`: leases merge (latest untilT wins).

---------------------------------------------------------------------------------------------------------------------

## 8. Open questions

1. Weapon classes (memory or not) for DCS ARMs – measure (T-D3) or known from ED/Heatblur docs?
2. Doctrine defaults per skill (FIGHT for High/Excellent?) – or simply DUCK everywhere, FIGHT only via MANTIS capacity?
2a. Doctrine presets (PVO/NATO/LEGACY) and their values; default LEGACY for existing missions?
2b. Hand-over (T-C2): may command light a replacement site that has no contact of its own (pure coverage)?
2c. Playbook: which plays per preset (PVO: P1, P2, P4, P5, P6? NATO: P4, P6?), and the P5 aspect thresholds.
3. `MinDark` / `T_relocMax` defaults: realistic pack-up times are minutes (SA-11 ~5 min real), gameplay wants less.
4. E4 "shooter still in range" – default off (gameplay: SEAD flights would keep sites dark forever).
5. Arbiter as own class in `Functional/` or inside MANTIS (SEAD/SHORAD standalone users also need it → own class).
6. Migration: step 1 arbiter as a thin wrapper with identical behaviour (all sources, no timing change), step 2 SEAD
   timing model, step 3 remove the old flag tables (`SuppressedGroups` copies, `SHORAD_ACTIVE` as decision input).
