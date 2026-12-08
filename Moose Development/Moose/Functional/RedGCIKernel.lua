--- **Functional** - Enhanced Warsaw Pact GCI Controller.
--
-- ## Main Features:
--
--    * Guide AI and human pilots in Warsaw Pact Style. GCI Kernel Functions.
--    * Advanced Tactics for Groups.
--    * Many additional events that the mission designer can hook into.
--
-- ===
--
-- ### Author: **Applevangelist**
--
-- ===
-- @module Functional.RedGCIKernel
-- @image Func_RedGCI.png
-- @version 1.0.5


-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--- REDGCI_KERNEL class
-- @type REDGCI_KERNEL


---
-- # REDGCI_KERNEL — geometry and radio token functions for RedGCI
--
-- Stateless functions used by @{Functional.RedGCI#REDGCI} and @{Functional.RedGCI2v2#REDGCI2v2}. The kernel is a Lua port of
-- the former C library (gci_types.h, intercept_fsm.c, ...); the function names in the section headers refer to it.
-- It holds no state: every function gets everything it needs as parameters and returns a result.
--
--    * Intercept solution (collision course, lead pursuit fallback), aspect angle and closure rate.
--    * Weapons free geometry (front or rear quarter, no beam shots).
--    * 2v2 split geometry for the tactics.
--    * Radio token strings for the intercept and merge state machines, e.g. "VECTOR|hdg=165|alt=4500|rng=40|delay=3.2".
--
-- For the doctrine, the state flow, the tactics and the player guide see @{Functional.RedGCI}.
--
-- ## Coordinate systems
--
-- DCS uses x = North, z = East, y = altitude (all in metres). The kernel works internally in **GCI coordinates**:
-- x = East, z = North, y = altitude. This is the usual mathematical orientation (x right, z up on a map), so a bearing
-- is simply `atan2(east, north)`. The *DCS() wrappers (@{#REDGCI_KERNEL.computeInterceptDCS},
-- @{#REDGCI_KERNEL.computeSplitDCS}) swap x and z on the way in and out; callers only ever deal with DCS coordinates.
--
-- Functions that only use differences of x and z in a symmetric way (@{#REDGCI_KERNEL.closureRate}) work in both systems.
--
-- ## Unit data tables
--
-- Fighter and target are passed as plain tables:
--
--    * DCS side (from REDGCI:_GetUnitData): `{ x, y, z, vx, vy, vz, spd, hdg, fuel }` - position (m), velocity (m/s),
--      horizontal speed (m/s), heading (deg), fuel fraction (0..1).
--    * GCI side (internal): `{ x, y, z, vx, vy, vz, speed }` with x/z and vx/vz swapped.
--
-- ## Units
--
-- Distances and altitudes in metres, speeds in m/s, times in seconds, angles in degrees (0..360, clockwise from North).
-- Radio tokens round the range to km and the altitude to 100 m.
--
-- ## Shared code (UTILS)
--
-- Generic vector helpers are taken from @{Utilities.Utils#UTILS} instead of own copies:
-- UTILS.Clamp (@{#REDGCI_KERNEL.clamp}), UTILS.VecHdg (@{#REDGCI_KERNEL.bearing}), UTILS.VecAngle (@{#REDGCI_KERNEL.aspectAngle})
-- and UTILS.HdgDiff (vector repeat check in @{#REDGCI_KERNEL.buildTransmission}). @{Core.Vector#VECTOR} objects are not used:
-- the kernel runs every tick for every GCI and only needs a few scalar operations on x/z, so plain numbers are simpler
-- and do not create objects.
--
-- @field #REDGCI_KERNEL
REDGCI_KERNEL = {}
REDGCI_KERNEL.version = "1.0.5"

-- ─────────────────────────────────────────────────────────────
--  Constants (from gci_types.h)
-- ─────────────────────────────────────────────────────────────

--- Kernel constants. Distances in metres, angles in degrees, times in seconds.
-- @type REDGCI_KERNEL.C
-- @field #number RANGE_VECTOR_START  60 km. Nominal start of the VECTOR phase (reference value, not used by the kernel logic).
-- @field #number RANGE_COMMIT        30 km. VECTOR → COMMIT ("radar on").
-- @field #number RANGE_RADAR_FLOOR   20 km. Reference value for the radar lock range (not used by the kernel logic).
-- @field #number RANGE_VISUAL        5 km. COMMIT/RADAR_CONTACT → VISUAL; RWR threat beyond this range → ABORT.
-- @field #number RANGE_MERGE         2 km. VISUAL → MERGE.
-- @field #number WF_RANGE_MAX        25 km. Weapons free range of the kernel (see computeIntercept).
-- @field #number ALT_OFFSET_LOOKDOWN Altitude offset of the intercept point to the target altitude (0 = co-altitude).
--                                    The doctrine offset (shoot-up/look-down) is applied by REDGCI (SetAltOffset).
-- @field #number ASPECT_NOTCH_MIN    80°. Aspect between NOTCH_MIN and NOTCH_MAX = target beaming (in the Doppler notch of the
--                                    fighter's radar) → NOTCH, but only from COMMIT/RADAR_CONTACT without lock (in VECTOR the radar is off).
-- @field #number ASPECT_NOTCH_MAX    100°.
-- @field #number ASPECT_NOTCH_HYST   5°. Hysteresis for leaving NOTCH: the aspect must be this far outside the beam band
--                                    (below 75° or above 105°), so an aspect around 80° does not toggle COMMIT/NOTCH every tick.
-- @field #number IP_ALT_LOOKAHEAD    60 s. The intercept point altitude extrapolates the target's vertical speed over
--                                    the time to intercept, but at most this long (see interceptAltitude).
-- @field #number ASPECT_FRONT_MAX    60°. Weapons free in the front quarter up to this aspect (head-on shot).
-- @field #number ASPECT_REAR_ATTACK  120°. Weapons free in the rear quarter from this aspect. In between (beam) = hold fire.
-- @field #number MAX_TTI             600 s. Longest accepted time to intercept for the collision course.
-- @field #number TICK_INTERVAL       15 s. Look-ahead for the projected range in the weapons free check
--                                    (independent of the GCI tick interval, which defaults to 10 s).
-- @field #number FUEL_BINGO          0.25. Fuel fraction below which the fighter aborts (ABORT_BINGO).
-- @field #number DELAY_MIN           3 s. Random controller "reaction time" before a call, minimum.
-- @field #number DELAY_MAX           8 s. Same, maximum.
-- @field #number DELAY_MERGE_MIN     2 s. Reaction time in the merge (faster calls), minimum.
-- @field #number DELAY_MERGE_MAX     4 s. Same, maximum.
-- @field #number TACTIC_PINCER       Tactic id for computeSplit: split left/right.
-- @field #number TACTIC_HIGH_LOW     Tactic id: one low, one high.
-- @field #number TACTIC_STAGGER      Tactic id: same track, wingman 8-11 km behind.
-- @field #number TACTIC_TRAIL        Tactic id: close trail, wingman 3-5 km behind and slightly offset.
-- @field #number TACTIC_GIRAFFE      Tactic id: decoy at altitude, killer low and far to the side.
-- @field #number PURSUIT_COLLISION   Intercept mode: collision course found.
-- @field #number PURSUIT_LEAD        Intercept mode: lead (or pure) pursuit fallback.
-- @field #number PURSUIT_PURE        Intercept mode id for pure pursuit (computeIntercept reports PURSUIT_LEAD also for pure pursuit).
-- @field #number PURSUIT_NO_SOLUTION Intercept mode id for "no solution" (not returned by computeIntercept, which always falls back to lead pursuit).
REDGCI_KERNEL.C = {
    RANGE_VECTOR_START  = 60000.0,
    RANGE_COMMIT        = 30000.0,
    RANGE_RADAR_FLOOR   = 20000.0,
    RANGE_VISUAL        =  5000.0,
    RANGE_MERGE         =  2000.0,
    WF_RANGE_MAX        = 25000.0,
    ALT_OFFSET_LOOKDOWN =    0.0,
    ASPECT_NOTCH_MIN    =   80.0,
    ASPECT_NOTCH_MAX    =  100.0,
    ASPECT_NOTCH_HYST   =    5.0,  -- Fix: new. Hysteresis for NOTCH → COMMIT, see REDGCI:_FsmTransition
    IP_ALT_LOOKAHEAD    =   60.0,  -- Fix: new. Max. look-ahead for the target's vertical speed, see interceptAltitude
    ASPECT_FRONT_MAX    =   60.0,  -- WF: front quarter (head-on shot) up to this aspect
    ASPECT_REAR_ATTACK  =  120.0,  -- WF: rear quarter from this aspect; in between (beam) = hold fire
    MAX_TTI             =  600.0,
    TICK_INTERVAL       =   15.0,
    FUEL_BINGO          =    0.25,
    DELAY_MIN           =    3.0,
    DELAY_MAX           =    8.0,
    DELAY_MERGE_MIN     =    2.0,
    DELAY_MERGE_MAX     =    4.0,
    TACTIC_PINCER       = 0,
    TACTIC_HIGH_LOW     = 1,
    TACTIC_STAGGER      = 2,
    TACTIC_TRAIL        = 3,
    TACTIC_GIRAFFE      = 4,  -- Iran-Iraq war doctrine: F1 = decoy at normal altitude, F2 = nap-of-the-earth in the ground clutter
    PURSUIT_COLLISION   = 0,
    PURSUIT_LEAD        = 1,
    PURSUIT_PURE        = 2,
    PURSUIT_NO_SOLUTION = 3,
}

-- ─────────────────────────────────────────────────────────────
--  Helper functions
-- ─────────────────────────────────────────────────────────────

--- Clamp a value to [lo, hi].
-- @param #number v Value.
-- @param #number lo Lower limit.
-- @param #number hi Upper limit.
-- @return #number Clamped value.
function REDGCI_KERNEL.clamp(v, lo, hi)
    -- Fix: centralized, uses UTILS.Clamp (identical logic, was an own copy).
    return UTILS.Clamp(v, lo, hi)
end

--- Length of a 2D vector (x, z): sqrt(x² + z²).
-- Same as UTILS.Vec2Norm, kept as plain function on two numbers so the kernel does not create a table per call.
-- @param #number x First component.
-- @param #number z Second component.
-- @return #number Length.
function REDGCI_KERNEL.vec2len(x, z)
    return math.sqrt(x*x + z*z)
end

--- Bearing of a GCI vector (dx = East, dz = North) in degrees, clockwise from North, in [0, 360).
-- bearing = atan2(dx, dz). In DCS coordinates this is UTILS.VecHdg of {x = dz (North), z = dx (East)}.
-- @param #number dx East component (m).
-- @param #number dz North component (m).
-- @return #number Bearing in degrees.
function REDGCI_KERNEL.bearing(dx, dz)
    -- Fix: centralized, uses UTILS.VecHdg (same result; GCI x/z swapped into DCS x/z). Was an own atan2 copy.
    return UTILS.VecHdg({ x = dz, y = 0, z = dx })
end

--- Random delay in [lo, hi] seconds, used as controller reaction time before a call.
-- Uses UTILS.LCGRandom, so the sequence is reproducible with the mission's LCG seed.
-- @param #number lo Minimum (s).
-- @param #number hi Maximum (s).
-- @return #number Delay (s).
function REDGCI_KERNEL.randDelay(lo, hi)
    return lo + UTILS.LCGRandom() * (hi - lo)
end

--- Weapons free geometry: front quarter (head-on) or rear quarter. Beam aspect = hold fire
-- (poor Pk, target in the Doppler notch / crossing).
--
-- Allowed if aspect <= ASPECT_FRONT_MAX (60°) or aspect >= ASPECT_REAR_ATTACK (120°).
-- @param #number aspect Aspect angle in degrees (0 = nose-on, 180 = tail)
-- @return #boolean
function REDGCI_KERNEL.aspectAllowsWF(aspect)
    local C = REDGCI_KERNEL.C
    aspect = aspect or 0
    return aspect <= C.ASPECT_FRONT_MAX or aspect >= C.ASPECT_REAR_ATTACK
end

-- ─────────────────────────────────────────────────────────────
--  Aspect Angle  (0=Nose-on, 90=Beam, 180=Tail)
-- ─────────────────────────────────────────────────────────────

--- Aspect angle of the target as seen from the observer (fighter), horizontal plane.
--
-- The aspect angle is the angle between the target's velocity vector and the line of sight from the
-- **target to the observer**:
--
--    aspect = acos( (Vt · LOS) / (|Vt| |LOS|) ),  LOS = observer - target
--
--    *   0° = target flies straight at the observer (nose-on, "hot")
--    *  90° = target crosses the line of sight (beam) - in the Doppler notch of a pulse-Doppler radar
--    * 180° = target flies straight away (tail, "cold")
--
-- The angle is unsigned (0..180), it does not tell whether the target crosses left or right.
-- A target without horizontal speed has no defined aspect; it is treated as nose-on (0°).
-- @param #table target Target unit data (x, z, vx, vz). Coordinates of either system.
-- @param #table observer Observer unit data (x, z).
-- @return #number Aspect angle in degrees [0, 180].
function REDGCI_KERNEL.aspectAngle(target, observer)
    local dx    = observer.x - target.x
    local dz    = observer.z - target.z
    local range = REDGCI_KERNEL.vec2len(dx, dz)
    if range < 1.0 then return 0.0 end
    -- Fix: centralized, uses UTILS.VecAngle (normalizes, clamps the cosine). Was an own acos copy that
    -- returned 90° (beam) for a target without speed, i.e. a hovering/stationary target counted as notching
    -- and never got weapons free. UTILS.VecAngle returns 0° (nose-on) for a zero vector.
    return UTILS.VecAngle({ x = target.vx or 0.0, y = 0, z = target.vz or 0.0 }, { x = dx, y = 0, z = dz })
end

-- ─────────────────────────────────────────────────────────────
--  Closure Rate  (positive = closing)
-- ─────────────────────────────────────────────────────────────

--- Closure rate between fighter and target in m/s, horizontal plane. Positive = closing, negative = opening.
--
-- The relative velocity of the target (Vt - Vf) is projected onto the unit line of sight from the fighter to
-- the target (u = (T - F) / |T - F|); closure is the negative of that projection:
--
--    closure = -( (Vt - Vf) · u )
--
-- Only differences of x and z are used, so the function works in DCS and GCI coordinates alike.
-- @param #table f Fighter unit data (x, z, vx, vz).
-- @param #table t Target unit data (x, z, vx, vz).
-- @return #number Closure rate in m/s (0 if the units are less than 1 m apart).
function REDGCI_KERNEL.closureRate(f, t)
    local dx    = t.x - f.x
    local dz    = t.z - f.z
    local range = REDGCI_KERNEL.vec2len(dx, dz)
    if range < 1.0 then return 0.0 end
    local nx  = dx / range
    local nz  = dz / range
    local dvx = (t.vx or 0.0) - (f.vx or 0.0)
    local dvz = (t.vz or 0.0) - (f.vz or 0.0)
    return -(dvx*nx + dvz*nz)
end

-- ─────────────────────────────────────────────────────────────
--  interceptAltitude
-- ─────────────────────────────────────────────────────────────

--- Altitude of the intercept point: target altitude extrapolated along its vertical speed.
--
--    alt = max( y + vy · min(tti, IP_ALT_LOOKAHEAD) + ALT_OFFSET_LOOKDOWN , 300 m )
--
-- The look-ahead is limited to IP_ALT_LOOKAHEAD (60 s): a climb or descent rarely lasts longer, and a long
-- extrapolation of a short pitch change would send the fighter far too high or low. Once the TTI is below 60 s the
-- result is the target altitude at the intercept point. Works in GCI and DCS coordinates (only y and vy are used).
-- @param #table t Target (y, vy).
-- @param #number tti Time to intercept (s).
-- @return #number Intercept point altitude (m MSL), at least 300 m.
function REDGCI_KERNEL.interceptAltitude(t, tti)
    -- Fix: new. The intercept point used the current target altitude, so a target sinking at 50 m/s with 2 min TTI
    -- was announced 6 km too high. Now the vertical speed is extrapolated for at most IP_ALT_LOOKAHEAD seconds.
    local C  = REDGCI_KERNEL.C
    local dt = REDGCI_KERNEL.clamp(tti or 0.0, 0.0, C.IP_ALT_LOOKAHEAD)
    return math.max((t.y or 0.0) + (t.vy or 0.0) * dt + C.ALT_OFFSET_LOOKDOWN, 300.0)
end

-- ─────────────────────────────────────────────────────────────
--  _solveCollision (internal, GCI coordinates)
-- ─────────────────────────────────────────────────────────────

--- [Internal] Collision course: the heading on which the fighter, flying straight at its current speed, meets
-- the target flying straight at its current velocity.
--
-- With P = T - F (target relative to fighter), Vt = target velocity and vf = fighter speed, the fighter reaches
-- the target's future position T + Vt·t after time t if
--
--    |P + Vt·t| = vf·t
--
-- Squaring gives a quadratic equation in t:
--
--    (Vt·Vt - vf²)·t² + 2·(P·Vt)·t + P·P = 0      →   a·t² + b·t + c = 0
--
--    * |a| < 1 (fighter and target equally fast): the equation is linear, t = -c / b (no solution if b ≈ 0).
--    * otherwise: discriminant b² - 4ac < 0 → no solution (fighter too slow to catch the target);
--      else the smallest positive root is the earliest intercept.
--
-- The solution is valid for 0 < t <= MAX_TTI (600 s). The intercept point (IP) is T + Vt·t at the altitude from
-- @{#REDGCI_KERNEL.interceptAltitude} (target altitude plus vertical speed over at most 60 s, minimum 300 m); the
-- heading is the bearing from the fighter to the IP. The course itself is solved in 2D (horizontal plane).
-- @param #table f Fighter, GCI coordinates (x, z, speed).
-- @param #table t Target, GCI coordinates (x, y, z, vx, vy, vz).
-- @return #boolean true if a solution was found.
-- @return #number Heading to the intercept point (deg).
-- @return #number Time to intercept (s).
-- @return #table Intercept point {x, z, y}, GCI coordinates.
function REDGCI_KERNEL._solveCollision(f, t)
    local C   = REDGCI_KERNEL.C
    local dx  = t.x - f.x
    local dz  = t.z - f.z
    local vtx = t.vx or 0.0
    local vtz = t.vz or 0.0
    local vf  = f.speed or 1.0
    local a   = vtx*vtx + vtz*vtz - vf*vf
    local b   = 2.0 * (dx*vtx + dz*vtz)
    local c   = dx*dx + dz*dz
    local sol_t = -1.0
    if math.abs(a) < 1.0 then
        if math.abs(b) > 0.01 then
            sol_t = -c / b
        else
            return false
        end
    else
        local disc = b*b - 4.0*a*c
        if disc < 0.0 then return false end
        local sq = math.sqrt(disc)
        local t1 = (-b - sq) / (2.0 * a)
        local t2 = (-b + sq) / (2.0 * a)
        if     t1 > 0.0 and t2 > 0.0 then sol_t = math.min(t1, t2)
        elseif t1 > 0.0               then sol_t = t1
        elseif t2 > 0.0               then sol_t = t2
        else return false
        end
    end
    if sol_t < 0.0 or sol_t > C.MAX_TTI then return false end
    local ip = {
        x = t.x + vtx * sol_t,
        z = t.z + vtz * sol_t,
        -- Fix: altitude with the target's vertical speed (was the current target altitude), see interceptAltitude
        y = REDGCI_KERNEL.interceptAltitude(t, sol_t),
    }
    local hdg = REDGCI_KERNEL.bearing(ip.x - f.x, ip.z - f.z)
    return true, hdg, sol_t, ip
end

-- ─────────────────────────────────────────────────────────────
--  _solveLead (internal, GCI coordinates)
-- ─────────────────────────────────────────────────────────────

--- [Internal] Lead pursuit fallback, used when there is no collision course (fighter too slow, or intercept
-- further away than MAX_TTI).
--
-- In the triangle fighter F, target T, intercept point I the angle at T is the aspect angle A, the side TI is
-- vt·t and the side FI is vf·t. The law of sines gives the lead angle L at F (between line of sight and heading):
--
--    sin(L) / (vt·t) = sin(A) / (vf·t)    →    sin(L) = (vt / vf) · sin(A)
--
-- The lead is applied towards the side the target is moving to (sign of the 2D cross product of line of sight
-- and target velocity). If |L| >= 45° (or the sine would exceed 1, i.e. the fighter is much slower) the kernel
-- falls back to pure pursuit (heading = bearing to the target).
--
-- The time to intercept is range / closure with a minimum closure of 50 m/s (so an opening target still gives
-- a finite value), limited to MAX_TTI.
-- @param #table f Fighter, GCI coordinates (x, z, vx, vz, speed).
-- @param #table t Target, GCI coordinates (x, z, vx, vz, speed).
-- @return #number Heading (deg).
-- @return #number Time to intercept (s).
function REDGCI_KERNEL._solveLead(f, t)
    local C     = REDGCI_KERNEL.C
    local dx    = t.x - f.x
    local dz    = t.z - f.z
    local range = REDGCI_KERNEL.vec2len(dx, dz)
    if range < 1.0 then return 0.0, 0.0 end
    local base_bearing = REDGCI_KERNEL.bearing(dx, dz)
    local aspect_rad   = math.rad(REDGCI_KERNEL.aspectAngle(t, f))
    local speed_ratio  = (t.speed or 1.0) / ((f.speed or 1.0) + 1e-6)
    local sin_lead     = REDGCI_KERNEL.clamp(speed_ratio * math.sin(aspect_rad), -1.0, 1.0)
    local lead_deg     = math.deg(math.asin(sin_lead))
    -- Fix: lead towards the side the target is moving to. The aspect angle is unsigned, so the lead was always
    -- added (aimed right of the target), also for a target crossing to the left.
    -- Cross product LOS x Vt in GCI coordinates (x = East, z = North): > 0 = target moves to the left of the
    -- line of sight (counter-clockwise), bearing must decrease.
    local cross = dx * (t.vz or 0.0) - dz * (t.vx or 0.0)
    if cross > 0 then lead_deg = -lead_deg end
    local hdg
    if math.abs(lead_deg) < 45.0 then
        hdg = (base_bearing + lead_deg + 360.0) % 360.0
    else
        hdg = base_bearing
    end
    local closing = REDGCI_KERNEL.closureRate(f, t)
    if closing < 50.0 then closing = 50.0 end
    local tti = math.min(range / closing, C.MAX_TTI)
    return hdg, tti
end

-- ─────────────────────────────────────────────────────────────
--  computeIntercept (GCI coordinates internally)
-- ─────────────────────────────────────────────────────────────

--- Intercept solution in GCI coordinates.
--
--    1. Range and aspect angle (see aspectAngle).
--    2. Weapons free: (range < WF_RANGE_MAX, or closing and the range projected TICK_INTERVAL seconds ahead,
--       range - closure·TICK_INTERVAL, below WF_RANGE_MAX) **and** aspectAllowsWF(aspect).
--       The projection lets the WF call come one tick early instead of one tick late.
--       REDGCI only acts on this flag in RADAR_CONTACT/VISUAL.
--    3. Collision course (see _solveCollision). If there is none, lead pursuit (see _solveLead) with the
--       intercept point extrapolated along the target velocity: IP = T + Vt·tti.
--       In both cases the IP altitude comes from interceptAltitude (vertical speed over at most 60 s).
--
-- Note: a solution is always returned (collision or lead), mode PURSUIT_NO_SOLUTION does not occur.
-- @param #table fighter Fighter, GCI coordinates (x, y, z, vx, vz, speed).
-- @param #table target Target, GCI coordinates (x, y, z, vx, vy, vz, speed).
-- @return #table Solution: { heading_deg, time_to_intercept, intercept_point = {x, z, y}, target_alt,
--   solution_found, aspect_angle, range, mode, weapons_free }.
function REDGCI_KERNEL.computeIntercept(fighter, target)
    local C  = REDGCI_KERNEL.C
    local dx = target.x - fighter.x
    local dz = target.z - fighter.z
    local sol = {
        heading_deg        = 0.0,
        time_to_intercept  = C.MAX_TTI,
        intercept_point    = { x=target.x, z=target.z, y=target.y },
        target_alt         = target.y,
        solution_found     = false,
        aspect_angle       = REDGCI_KERNEL.aspectAngle(target, fighter),
        range              = REDGCI_KERNEL.vec2len(dx, dz),
        mode               = C.PURSUIT_NO_SOLUTION,
        weapons_free       = false,
    }
    local closure         = REDGCI_KERNEL.closureRate(fighter, target)
    local projected_range = sol.range - closure * C.TICK_INTERVAL
    sol.weapons_free = ((sol.range < C.WF_RANGE_MAX) or
                        (closure > 0.0 and projected_range < C.WF_RANGE_MAX))
                       and REDGCI_KERNEL.aspectAllowsWF(sol.aspect_angle)
    local ok, hdg, tti, ip = REDGCI_KERNEL._solveCollision(fighter, target)
    if ok then
        sol.heading_deg       = hdg
        sol.time_to_intercept = tti
        sol.intercept_point   = ip
        sol.solution_found    = true
        sol.mode              = C.PURSUIT_COLLISION
        return sol
    end
    local lhdg, ltti = REDGCI_KERNEL._solveLead(fighter, target)
    sol.heading_deg       = lhdg
    sol.time_to_intercept = ltti
    sol.solution_found    = true
    sol.mode              = C.PURSUIT_LEAD
    sol.intercept_point   = {
        x = target.x + (target.vx or 0.0) * ltti,
        z = target.z + (target.vz or 0.0) * ltti,
        -- Fix: altitude with the target's vertical speed (was the current target altitude), see interceptAltitude
        y = REDGCI_KERNEL.interceptAltitude(target, ltti),
    }
    return sol
end

-- ─────────────────────────────────────────────────────────────
--  computeInterceptDCS  (DCS coordinates in and out)
--  Flat return values, compatible with the old C API
-- ─────────────────────────────────────────────────────────────

--- Intercept solution in DCS coordinates (wrapper around computeIntercept).
-- Swaps x/z (and vx/vz) of fighter and target into GCI coordinates and the intercept point back.
-- @param #table f Fighter unit data, DCS coordinates (x, y, z, vx, vy, vz, spd).
-- @param #table t Target unit data, DCS coordinates (x, y, z, vx, vy, vz, spd).
-- @return #number Heading to fly (deg).
-- @return #number Time to intercept (s).
-- @return #number Mode (REDGCI_KERNEL.C.PURSUIT_*).
-- @return #boolean Weapons free geometry.
-- @return #number Range (m).
-- @return #number Aspect angle (deg).
-- @return #number Intercept point x (DCS North).
-- @return #number Intercept point z (DCS East).
-- @return #number Intercept point altitude (m).
-- @return #number Target altitude (m).
function REDGCI_KERNEL.computeInterceptDCS(f, t)
    local f_gci = { x=f.z, z=f.x, y=f.y, vx=f.vz, vz=f.vx, vy=f.vy, speed=f.spd }
    local t_gci = { x=t.z, z=t.x, y=t.y, vx=t.vz, vz=t.vx, vy=t.vy, speed=t.spd }
    local sol   = REDGCI_KERNEL.computeIntercept(f_gci, t_gci)
    -- GCI→DCS: ip.z (North) → DCS.x, ip.x (East) → DCS.z
    return sol.heading_deg,
           sol.time_to_intercept,
           sol.mode,
           sol.weapons_free,
           sol.range,
           sol.aspect_angle,
           sol.intercept_point.z,
           sol.intercept_point.x,
           sol.intercept_point.y,
           sol.target_alt
end

-- ─────────────────────────────────────────────────────────────
--  computeSplit (GCI coordinates internally)
-- ─────────────────────────────────────────────────────────────

--- 2v2 split geometry: a tactic waypoint and a merge point for each fighter.
--
-- Reference frame: M = midpoint of the two fighters, A = unit vector from M to the target ("attack axis"),
-- P = (-A.z, A.x) = A rotated 90° counter-clockwise, i.e. to the **left** of the attack axis. All points are
-- M (or the target T) plus multiples of A (along the axis) and P (across). rng = distance M → target.
-- `variation` (0..1) scales the random part of the distances.
--
-- | Tactic   | Waypoint F1                         | Waypoint F2                                 | Merge points                       |
-- |----------|-------------------------------------|---------------------------------------------|------------------------------------|
-- | PINCER   | M + A·0.45rng + P·spread            | M + A·0.45rng - P·spread                    | 3 km before T, ±0.3·spread across  |
-- |          | spread = 12..17 km                  |                                             |                                    |
-- | HIGH_LOW | M + A·0.5rng + P·2km, target alt -500 m | M + A·0.5rng - P·2km, target alt +3..4.5 km | 3 km before T, altitudes as waypoints |
-- | STAGGER  | M + A·0.85rng                       | same track, 8..11 km behind                 | = waypoints                        |
-- | TRAIL    | M + A·0.85rng                       | 3..5 km behind, 500 m to the left           | = waypoints                        |
-- | GIRAFFE  | M + A·0.6rng + P·2km (decoy)        | M + A·0.75rng - P·8..12km at 300..600 m MSL | F1 5 km before T, F2 10 km before T|
-- | other    | target position                     | target position                             | target position                    |
--
-- Altitudes are clamped to at least 300 m (GIRAFFE F2 waypoint: 150 m, flagged absolute_alt = true so REDGCI does
-- not apply its altitude offset). REDGCI:_PushWaypoint() additionally keeps 300 m above the terrain.
-- @param #table f1 Fighter 1, GCI coordinates (x, z).
-- @param #table f2 Fighter 2, GCI coordinates (x, z).
-- @param #table tgt Target (or target midpoint), GCI coordinates (x, y, z).
-- @param #number tactic Tactic id (REDGCI_KERNEL.C.TACTIC_*), default PINCER.
-- @param #number variation Random variation 0..1, default 0.5.
-- @return #table Plan: { tactic, wp_f1, wp_f2, merge_f1, merge_f2 }, each point {x, z, y [, absolute_alt]}.
function REDGCI_KERNEL.computeSplit(f1, f2, tgt, tactic, variation)
    local C   = REDGCI_KERNEL.C
    variation = REDGCI_KERNEL.clamp(variation or 0.5, 0.0, 1.0)
    tactic    = tactic or C.TACTIC_PINCER
    local mid_x = (f1.x + f2.x) * 0.5
    local mid_z = (f1.z + f2.z) * 0.5
    local dx  = tgt.x - mid_x
    local dz  = tgt.z - mid_z
    local rng = REDGCI_KERNEL.vec2len(dx, dz)
    if rng < 1.0 then rng = 1.0 end
    local ax = dx / rng   -- attack axis A (unit vector M → target)
    local az = dz / rng
    local px = -az        -- P = A rotated 90° counter-clockwise (left of the axis)
    local pz =  ax

    local plan = {
        tactic   = tactic,
        wp_f1    = { x=0, z=0, y=0 },
        wp_f2    = { x=0, z=0, y=0 },
        merge_f1 = { x=0, z=0, y=0 },
        merge_f2 = { x=0, z=0, y=0 },
    }

    local function clamp_alt(pt)
        if pt.y < 300.0 then pt.y = 300.0 end
    end

    -- GIRAFFE F2 flies NOE - separate clamp with a lower minimum altitude.
    -- REDGCI:_PushWaypoint() enforces an additional 300 m terrain clearance.
    local function clamp_alt_noe(pt)
        if pt.y < 150.0 then pt.y = 150.0 end
    end

    if tactic == C.TACTIC_PINCER then
        -- Bracket: both fly out to the sides at 45% of the way, then turn in on the target from left and right.
        local spread    = 12000.0 + variation * 5000.0
        local approach  = rng * 0.45
        local merge_off = spread * 0.30
        plan.wp_f1    = { x=mid_x+ax*approach+px*spread,  z=mid_z+az*approach+pz*spread,  y=tgt.y }
        plan.wp_f2    = { x=mid_x+ax*approach-px*spread,  z=mid_z+az*approach-pz*spread,  y=tgt.y }
        plan.merge_f1 = { x=tgt.x-ax*3000+px*merge_off,   z=tgt.z-az*3000+pz*merge_off,   y=tgt.y }
        plan.merge_f2 = { x=tgt.x-ax*3000-px*merge_off,   z=tgt.z-az*3000-pz*merge_off,   y=tgt.y }

    elseif tactic == C.TACTIC_HIGH_LOW then
        -- Vertical split: F1 slightly below the target (look-up, clean sky background), F2 3-4.5 km above.
        local vert     = 3000.0 + variation * 1500.0
        local approach = rng * 0.50
        local side_off = 2000.0
        plan.wp_f1    = { x=mid_x+ax*approach+px*side_off, z=mid_z+az*approach+pz*side_off, y=tgt.y-500.0 }
        plan.wp_f2    = { x=mid_x+ax*approach-px*side_off, z=mid_z+az*approach-pz*side_off, y=tgt.y+vert  }
        plan.merge_f1 = { x=tgt.x-ax*3000+px*side_off,     z=tgt.z-az*3000+pz*side_off,     y=plan.wp_f1.y }
        plan.merge_f2 = { x=tgt.x-ax*3000-px*side_off,     z=tgt.z-az*3000-pz*side_off,     y=plan.wp_f2.y }

    elseif tactic == C.TACTIC_STAGGER then
        -- Same track, F2 8-11 km behind: F1 shoots first, F2 follows up on a target that is defending.
        local lag       = 8000.0 + variation * 3000.0
        local lead_dist = rng * 0.85
        plan.wp_f1    = { x=mid_x+ax*lead_dist,            z=mid_z+az*lead_dist,            y=tgt.y }
        plan.wp_f2    = { x=mid_x+ax*(lead_dist-lag),      z=mid_z+az*(lead_dist-lag),      y=tgt.y }
        plan.merge_f1 = { x=plan.wp_f1.x, z=plan.wp_f1.z, y=plan.wp_f1.y }
        plan.merge_f2 = { x=plan.wp_f2.x, z=plan.wp_f2.z, y=plan.wp_f2.y }

    elseif tactic == C.TACTIC_TRAIL then
        -- Close trail: F2 3-5 km behind and 500 m to the side - one shooter, one support.
        local lag       = 3000.0 + variation * 2000.0
        local lead_dist = rng * 0.85
        local side_off  = 500.0
        plan.wp_f1    = { x=mid_x+ax*lead_dist,                    z=mid_z+az*lead_dist,                    y=tgt.y }
        plan.wp_f2    = { x=mid_x+ax*(lead_dist-lag)+px*side_off,  z=mid_z+az*(lead_dist-lag)+pz*side_off,  y=tgt.y }
        plan.merge_f1 = { x=plan.wp_f1.x, z=plan.wp_f1.z, y=plan.wp_f1.y }
        plan.merge_f2 = { x=plan.wp_f2.x, z=plan.wp_f2.z, y=plan.wp_f2.y }

    elseif tactic == C.TACTIC_GIRAFFE then
        -- ── GIRAFFE: Iran-Iraq war doctrine (Mirage F1 vs F-14A) ──────────────
        --
        --  F1 = decoy:  normal altitude, direct approach, binds the AWG-9 radar
        --               and draws the Phoenix shots - gives F2 time for the pull-up.
        --
        --  F2 = killer: nap-of-the-earth (~300-600 m) far to the side. Uses the
        --               ground clutter to degrade the AWG-9 look-down. Closes to
        --               ~10 km before the target, then pulls up and shoots.
        --               Side offset 8-12 km, so F2 is outside the AWG-9 scan
        --               sector while F1 holds the lock.
        --
        --  Historical: Iran-Iraq war 1982-88. Iraqi Mirage F1EQ used this profile
        --  against F-14A/AIM-54 Phoenix - despite its look-down capability the
        --  AWG-9 had more clutter problems with very low targets over rough
        --  terrain (Zagros mountains, Khuzestan plain).
        --
        --  Altitudes: F2 waypoint absolute (absolute_alt=true, no AltOffset).
        --  Minimum 150 m MSL is clamped at the end; REDGCI:_PushWaypoint()
        --  additionally lifts it to at least 300 m above the terrain.

        local noe_alt   = 300.0 + variation * 300.0    -- 300-600 m MSL (nap-of-the-earth)
        local side_off  = 8000.0 + variation * 4000.0  -- 8-12 km to the side (out of the AWG-9 sector)
        local approach  = rng * 0.60                    -- F1 direct approach, 60% of the way
        local noe_dist  = rng * 0.75                    -- F2 gets closer before the pull-up

        plan.wp_f1    = { x=mid_x+ax*approach+px*2000, z=mid_z+az*approach+pz*2000, y=tgt.y }
        plan.merge_f1 = { x=tgt.x-ax*5000+px*2000,     z=tgt.z-az*5000+pz*2000,     y=tgt.y }
        plan.wp_f2    = { x=mid_x+ax*noe_dist-px*side_off, z=mid_z+az*noe_dist-pz*side_off, y=noe_alt, absolute_alt=true }
        plan.merge_f2 = { x=tgt.x-ax*10000-px*side_off*0.3, z=tgt.z-az*10000-pz*side_off*0.3, y=tgt.y }

    else
        plan.wp_f1    = { x=tgt.x, z=tgt.z, y=tgt.y }
        plan.wp_f2    = { x=tgt.x, z=tgt.z, y=tgt.y }
        plan.merge_f1 = { x=tgt.x, z=tgt.z, y=tgt.y }
        plan.merge_f2 = { x=tgt.x, z=tgt.z, y=tgt.y }
    end

    clamp_alt(plan.wp_f1)
    if tactic == C.TACTIC_GIRAFFE then
        clamp_alt_noe(plan.wp_f2)
    else
        clamp_alt(plan.wp_f2)
    end
    clamp_alt(plan.merge_f1)
    clamp_alt(plan.merge_f2)
    return plan
end

-- ─────────────────────────────────────────────────────────────
--  computeSplitDCS  (DCS coordinates in and out)
-- ─────────────────────────────────────────────────────────────

--- 2v2 split geometry in DCS coordinates (wrapper around computeSplit).
-- Swaps x/z into GCI coordinates and all plan points back.
-- @param #table f1 Fighter 1 unit data, DCS coordinates (x, z).
-- @param #table f2 Fighter 2 unit data, DCS coordinates (x, z).
-- @param #table tgt Target (or target midpoint), DCS coordinates (x, y, z).
-- @param #number tactic Tactic id (REDGCI_KERNEL.C.TACTIC_*).
-- @param #number variation Random variation 0..1.
-- @return #table Plan: { tactic, wp_f1, wp_f2, merge_f1, merge_f2 }, points in DCS coordinates {x, z, y [, absolute_alt]}.
function REDGCI_KERNEL.computeSplitDCS(f1, f2, tgt, tactic, variation)
    local function dcs2gci(u)
        return { x=u.z, z=u.x, y=u.y, vx=u.vz or 0, vz=u.vx or 0, speed=u.spd or 0 }
    end
    local function gci2dcs(pt)
        return { x=pt.z, z=pt.x, y=pt.y, absolute_alt=pt.absolute_alt }
    end
    local tgt_gci = { x=tgt.z, z=tgt.x, y=tgt.y }
    local plan    = REDGCI_KERNEL.computeSplit(
        dcs2gci(f1), dcs2gci(f2), tgt_gci, tactic, variation)
    plan.wp_f1    = gci2dcs(plan.wp_f1)
    plan.wp_f2    = gci2dcs(plan.wp_f2)
    plan.merge_f1 = gci2dcs(plan.merge_f1)
    plan.merge_f2 = gci2dcs(plan.merge_f2)
    return plan
end

-- ─────────────────────────────────────────────────────────────
--  buildTransmission  (port of gci_build_transmission)
-- ─────────────────────────────────────────────────────────────

--- Build the radio call for the current intercept state (all states except MERGE, see buildMergeTransmission).
--
-- The result is a token string `KEY|name=value|...|delay=s`; REDGCI parses it and fills the localized message
-- template KEY (REDGCI.Messages) with the values. Calls are made on state changes; while a state lasts the kernel
-- stays silent except for periodic updates:
--
-- | State         | On entry                                   | While in state                                                 |
-- |---------------|--------------------------------------------|----------------------------------------------------------------|
-- | VECTOR        | VECTOR_WITH_TTI (TTI >= 1 min) or VECTOR   | VECTOR again if heading changed >= 5° or altitude >= 500 m versus the last sent vector, and every 6th tick |
-- | COMMIT        | COMMIT_FIRST ("radar on"), priority 100; from NOTCH or RADAR_CONTACT (lock lost): COMMIT_NO_LOCK | COMMIT_NO_LOCK at tick 6, COMMIT_NUDGE every tick after tick 8 |
-- | RADAR_CONTACT | RADAR_LOCK_WF (WF geometry, priority 100) or RADAR_LOCK_HOLD | RADAR_WF_NOW once the WF geometry is reached (priority 100) |
-- | VISUAL        | VISUAL_CONFIRM (always weapons free)       | silent                                                         |
-- | NOTCH         | NOTCH_ENTRY ("target maneuvering")         | NOTCH_UPDATE every 3rd tick (NOTCH is only entered from COMMIT or RADAR_CONTACT, radar on, no lock) |
-- | ABORT         | ABORT_BINGO (fuel < FUEL_BINGO) or ABORT_THREAT, priority 100 | silent                                      |
--
-- Weapons free is only ever given from RADAR_CONTACT/VISUAL on and, once given, stays (prev.weapons_free).
-- Every call gets a random controller reaction time DELAY_MIN..DELAY_MAX (3-8 s) as start delay; NOTCH_ENTRY and
-- ABORT use a fixed 1.5 s. Values in the token: hdg in degrees, alt rounded to 100 m, rng in km, aspect in degrees.
-- @param #table ctx Current context: { state, range, aspect_angle, closure_rate, ticks_in_state, fuel_fraction }.
-- @param #table prev Previous context: { state, last_heading, last_alt, weapons_free } - last_heading/last_alt are
--   the values of the last VECTOR call actually sent.
-- @param #table sol Solution: { heading_deg, time_to_intercept, target_alt, range, aspect_angle, weapons_free }.
-- @return #table { token_str, delay_sec, weapons_free, wf_called, silence, priority } - wf_called = the call itself
--   contains "weapons free"; silence = nothing to send this tick.
function REDGCI_KERNEL.buildTransmission(ctx, prev, sol)
    local C  = REDGCI_KERNEL.C
    local tx = {
        token_str    = "",
        delay_sec    = REDGCI_KERNEL.clamp(
            REDGCI_KERNEL.randDelay(C.DELAY_MIN, C.DELAY_MAX), 3.0, 8.0),
        -- WF is only ever given from RADAR_CONTACT/VISUAL on (never during VECTOR/COMMIT),
        -- and once given it stays (prev.weapons_free).
        weapons_free = false,
        wf_called    = false,  -- true if token_str itself contains the WEAPONS FREE call
        silence      = false,
        priority     = 50,
    }

    -- Fix: headings in 001..360 as used on the radio (North = 360). Rounding gave 000 for headings below 0.5°.
    local hdg_i    = (math.floor((sol.heading_deg or 0) + 0.5) - 1) % 360 + 1
    local alt_i    = math.floor((sol.target_alt    or 0) / 100.0 + 0.5) * 100
    local rng_km   = math.floor((ctx.range         or 0) / 1000.0 + 0.5)
    local aspect_i = math.floor((ctx.aspect_angle  or 0) + 0.5)
    local delay    = tx.delay_sec
    local state      = ctx.state          or "VECTOR"
    -- Fix: no previous state (first tick, after Reset) counts as a state change, so the entry call is made.
    -- Was defaulted to "VECTOR", which suppressed the first VECTOR_WITH_TTI call.
    local prev_state = prev.state         or "NONE"
    local ticks      = ctx.ticks_in_state or 0

    local function emit(fmt, ...)
        tx.token_str = string.format(fmt, ...)
    end

    if state == "VECTOR" then
        if prev_state ~= "VECTOR" then
            local tti_m = math.floor((sol.time_to_intercept or 0) / 60.0)
            local tti_s = math.floor(sol.time_to_intercept or 0) % 60
            if tti_m > 0 then
                emit("VECTOR_WITH_TTI|hdg=%d|alt=%d|rng=%d|tti_m=%d|tti_s=%d|delay=%.1f",
                    hdg_i, alt_i, rng_km, tti_m, tti_s, delay)
            else
                emit("VECTOR|hdg=%d|alt=%d|rng=%d|delay=%.1f",
                    hdg_i, alt_i, rng_km, delay)
            end
        else
            -- Only repeat the vector when heading (>=5°) or altitude (>=500 m) changed
            -- versus the last vector actually sent (prev.last_heading/prev.last_alt),
            -- plus a periodic refresh every 6 ticks.
            local hdg_delta = 360.0
            if prev.last_heading then
                -- Fix: centralized, uses UTILS.HdgDiff (smallest angle between two headings, 0..180).
                -- Was an own copy: abs((h1 - h2 + 540) % 360 - 180).
                hdg_delta = UTILS.HdgDiff(sol.heading_deg or 0, prev.last_heading)
            end
            local alt_delta = prev.last_alt and math.abs(alt_i - prev.last_alt) or 0
            if hdg_delta < 5.0 and alt_delta < 500 and ticks % 6 ~= 0 then
                tx.silence = true
            else
                emit("VECTOR|hdg=%d|alt=%d|rng=%d|delay=%.1f",
                    hdg_i, alt_i, rng_km, delay)
            end
        end

    elseif state == "COMMIT" then
        if prev_state == "NOTCH" or prev_state == "RADAR_CONTACT" then
            -- Fix: new. Back in COMMIT from NOTCH (target out of the beam) or after a lost lock: the radar is
            -- already on, so give bearing and range for a new lock instead of repeating the picture call.
            emit("COMMIT_NO_LOCK|hdg=%d|rng=%d|aspect=%d|delay=%.1f",
                hdg_i, rng_km, aspect_i, delay)
        elseif prev_state ~= "COMMIT" then
            tx.priority = 100
            emit("COMMIT_FIRST|hdg=%d|alt=%d|rng=%d|aspect=%d|delay=%.1f",
                hdg_i, alt_i, rng_km, aspect_i, delay)
        elseif ticks == 6 then
            emit("COMMIT_NO_LOCK|hdg=%d|rng=%d|aspect=%d|delay=%.1f",
                hdg_i, rng_km, aspect_i, delay)
        elseif ticks > 8 then
            emit("COMMIT_NUDGE|hdg=%d|aspect=%d|delay=%.1f",
                hdg_i, aspect_i, delay)
        else
            tx.silence = true
        end

    elseif state == "RADAR_CONTACT" then
        if prev_state ~= "RADAR_CONTACT" then
            if sol.weapons_free then
                tx.priority = 100
                emit("RADAR_LOCK_WF|rng=%d|delay=%.1f", rng_km, delay)
                tx.weapons_free = true
                tx.wf_called    = true
            else
                emit("RADAR_LOCK_HOLD|rng=%d|delay=%.1f", rng_km, delay)
            end
        elseif prev.weapons_free then
            -- already cleared
            tx.weapons_free = true
            tx.silence      = true
        elseif sol.weapons_free then
            -- held so far, geometry/range now favourable
            emit("RADAR_WF_NOW|rng=%d|delay=%.1f", rng_km, delay)
            tx.priority     = 100
            tx.weapons_free = true
            tx.wf_called    = true
        else
            tx.silence = true
        end

    elseif state == "VISUAL" then
        tx.weapons_free = true
        if prev_state ~= "VISUAL" then
            emit("VISUAL_CONFIRM|rng=%d|delay=%.1f", rng_km, delay)
            tx.wf_called = true
        else
            tx.silence = true
        end

    elseif state == "NOTCH" then
        if prev_state ~= "NOTCH" then
            emit("NOTCH_ENTRY|delay=1.5")
        -- Fix: update every 3 ticks (30 s at 10 s ticks). Was every 8 ticks, so after "target maneuvering,
        -- standby" the pilot heard nothing for 80 s.
        elseif ticks % 3 == 0 then
            emit("NOTCH_UPDATE|rng=%d|aspect=%d|delay=%.1f",
                rng_km, aspect_i, delay)
        else
            tx.silence = true
        end

    elseif state == "ABORT" then
        -- sol.heading_deg is expected to be the egress/RTB heading here (set by REDGCI).
        tx.delay_sec = 1.5
        tx.priority  = 100
        if prev_state == "ABORT" then
            tx.silence = true
        elseif (ctx.fuel_fraction or 1.0) < C.FUEL_BINGO then
            emit("ABORT_BINGO|hdg=%d|delay=1.5", hdg_i)
        else
            emit("ABORT_THREAT|hdg=%d|delay=1.5", hdg_i)
        end

    else
        tx.silence = true
    end

    return tx
end

-- ─────────────────────────────────────────────────────────────
--  mergeTransition  (port of gci_merge_transition)
-- ─────────────────────────────────────────────────────────────

--- Next phase of the merge (close-in fight) state machine. Rules in this order:
--
--    1. radar_lost                                         → LOST
--    2. opening faster than 30 m/s and range > 3 km        → SEPARATION (one pass done)
--    3. target behind the 3/9 line (relative bearing 100..260°) and range < 5 km → OVERSHOOT
--    4. phase was OVERSHOOT (target back in front, or beyond 5 km) → REATTACK
--    5. phase was SEPARATION and fewer than 3 passes       → REATTACK
--    6. otherwise the phase stays.
--
-- REDGCI passes radar_lost = false, so LOST does not occur at the moment; SPLASH is set by REDGCI itself
-- (target destroyed), not by this function.
-- @param #table ctx Merge context: { phase, ticks_in_phase, range, bearing_to_target (relative, 0 = nose),
--   closure_rate, altitude_delta, pass_count, radar_lost }.
-- @param #table prev Previous merge context: { phase } (not used by the rules, kept for the API).
-- @return #string Phase: "ENTRY", "OVERSHOOT", "SEPARATION", "REATTACK", "LOST" (or the unchanged phase).
function REDGCI_KERNEL.mergeTransition(ctx, prev)
    if ctx.radar_lost then return "LOST" end
    if (ctx.closure_rate or 0) < -30.0 and (ctx.range or 0) > 3000.0 then
        return "SEPARATION"
    end
    local brg = ctx.bearing_to_target or 0
    if brg > 100.0 and brg < 260.0 and (ctx.range or 0) < 5000.0 then
        return "OVERSHOOT"
    end
    -- Target back in front (or opened beyond 5 km) after an overshoot → reattack
    if ctx.phase == "OVERSHOOT" then
        return "REATTACK"
    end
    if ctx.phase == "SEPARATION" and (ctx.pass_count or 0) < 3 then
        return "REATTACK"
    end
    return ctx.phase
end

-- ─────────────────────────────────────────────────────────────
--  buildMergeTransmission  (port of gci_build_merge_transmission)
-- ─────────────────────────────────────────────────────────────

--- Build the radio call for the current merge phase.
--
-- | Phase      | Call                                                                      |
-- |------------|---------------------------------------------------------------------------|
-- | ENTRY      | MERGE_ENTRY once (tick 0), priority 100                                   |
-- | OVERSHOOT  | MERGE_OVERSHOOT every 3rd tick                                            |
-- | SEPARATION | MERGE_REATTACK on entry and every 3rd tick while fewer than 3 passes, then MERGE_SEPARATION (disengage, REDGCI ends the intercept) |
-- | REATTACK   | MERGE_REATTACK on entry and every 3rd tick                                |
-- | LOST       | MERGE_LOST on entry and at tick 4                                         |
-- | SPLASH     | MERGE_SPLASH, priority 100                                                |
--
-- Reaction time DELAY_MERGE_MIN..DELAY_MERGE_MAX (2-4 s). Token values: brg = relative bearing to the target
-- (deg), dir_rl = "right"/"left" (target right or left of the nose), alt_rel = "low"/"high"/"" (target more than
-- 400 m above/below the fighter), rng in km. REDGCI fills the direction words from its own geometry (_DeriveDirLR/_DeriveDirRL).
-- @param #table ctx Merge context (see mergeTransition), phase already updated.
-- @param #table prev Previous merge context: { phase }.
-- @return #table { token_str, delay_sec, weapons_free, silence, priority }
function REDGCI_KERNEL.buildMergeTransmission(ctx, prev)
    local C  = REDGCI_KERNEL.C
    local tx = {
        token_str    = "",
        delay_sec    = REDGCI_KERNEL.clamp(
            REDGCI_KERNEL.randDelay(C.DELAY_MERGE_MIN, C.DELAY_MERGE_MAX), 2.0, 5.0),
        weapons_free = false,
        silence      = false,
        priority     = 50,
    }

    local brg        = math.floor((ctx.bearing_to_target or 0) + 0.5)
    local rng_km     = math.floor((ctx.range or 0) / 1000.0 + 0.5)
    local delay      = tx.delay_sec
    local phase      = ctx.phase          or "ENTRY"
    local prev_phase = prev.phase         or "ENTRY"
    local ticks      = ctx.ticks_in_phase or 0

    local dir_rl  = ((ctx.bearing_to_target or 0) < 180.0) and "right" or "left"
    local alt_d   = ctx.altitude_delta or 0
    local alt_rel = ""
    -- Fix: altitude_delta = target - fighter, so > 400 m means the target is high. The labels were swapped.
    -- (alt_rel is in the token but not used by the current message templates.)
    if     alt_d >  400.0 then alt_rel = "high"
    elseif alt_d < -400.0 then alt_rel = "low"
    end

    local function emit(fmt, ...)
        tx.token_str = string.format(fmt, ...)
    end

    if phase == "ENTRY" then
        -- Called once on merge entry, then silent until the phase changes
        if ticks == 0 then
            tx.priority = 100
            emit("MERGE_ENTRY|brg=%d|dir_rl=%s|delay=%.1f", brg, dir_rl, delay)
        else
            tx.silence = true
        end

    elseif phase == "OVERSHOOT" then
        if ticks % 3 == 0 then
            emit("MERGE_OVERSHOOT|brg=%d|dir_rl=%s|alt_rel=%s|delay=%.1f",
                brg, dir_rl, alt_rel, delay)
        else
            tx.silence = true
        end

    elseif phase == "SEPARATION" then
        if (ctx.pass_count or 0) < 3 then
            -- Fix: on entry and every 3rd tick. Was every tick; with the range in the text the repeat
            -- throttle in REDGCI did not catch it, so "reattack" came every 10 s while the fight opened.
            if ticks % 3 == 0 then
                emit("MERGE_REATTACK|brg=%d|rng=%d|delay=%.1f", brg, rng_km, delay)
            else
                tx.silence = true
            end
        else
            -- Pass limit reached: disengage ("separate, climb and reset").
            -- brg is a relative bearing, so it must not be sent as a course.
            emit("MERGE_SEPARATION|rng=%d|delay=%.1f", rng_km, delay)
        end

    elseif phase == "REATTACK" then
        if prev_phase ~= "REATTACK" or ticks % 3 == 0 then
            emit("MERGE_REATTACK|brg=%d|rng=%d|delay=%.1f", brg, rng_km, delay)
        else
            tx.silence = true
        end

    elseif phase == "LOST" then
        if prev_phase ~= "LOST" or ticks == 4 then
            emit("MERGE_LOST|brg=%d|rng=%d|delay=%.1f", brg, rng_km, delay)
        else
            tx.silence = true
        end

    elseif phase == "SPLASH" then
        tx.delay_sec = 1.5
        tx.priority = 100
        emit("MERGE_SPLASH|delay=1.5")

    else
        tx.silence = true
    end

    return tx
end

-------------------------------------------------------------------------------
-- END of Class
-------------------------------------------------------------------------------
