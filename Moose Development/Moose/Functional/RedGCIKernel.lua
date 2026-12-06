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
-- @version 1.0.2


-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--- REDGCI_KERNEL class
-- @type REDGCI_KERNEL


---
-- # REDGCI_KERNEL — geometry and radio token functions for RedGCI
--
-- Stateless functions used by @{Functional.RedGCI#REDGCI} and @{Functional.RedGCI2v2#REDGCI2v2}:
--
--    * Intercept solution (collision course, lead pursuit fallback), aspect angle and closure rate.
--    * Weapons free geometry (front or rear quarter, no beam shots).
--    * 2v2 split geometry for the tactics.
--    * Radio token strings for the intercept and merge state machines, e.g. "VECTOR|hdg=165|alt=4500|rng=40|delay=3.2".
--
-- Internally the kernel uses GCI coordinates (x = East, z = North); the *DCS() wrappers convert from and to
-- DCS coordinates (x = North, z = East).
--
-- For the doctrine, the state flow, the tactics and the player guide see @{Functional.RedGCI}.
--
-- @field #REDGCI_KERNEL
REDGCI_KERNEL = {}
REDGCI_KERNEL.version = "1.0.2"

-- ─────────────────────────────────────────────────────────────
--  Konstanten (aus gci_types.h)
-- ─────────────────────────────────────────────────────────────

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
    TACTIC_GIRAFFE      = 4,  -- Irak/Iran-Doktrin: F1=Decoy normal, F2=Nap-of-Earth im Groundclutter
    PURSUIT_COLLISION   = 0,
    PURSUIT_LEAD        = 1,
    PURSUIT_PURE        = 2,
    PURSUIT_NO_SOLUTION = 3,
}

-- ─────────────────────────────────────────────────────────────
--  Hilfsfunktionen
-- ─────────────────────────────────────────────────────────────

function REDGCI_KERNEL.clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

function REDGCI_KERNEL.vec2len(x, z)
    return math.sqrt(x*x + z*z)
end

function REDGCI_KERNEL.bearing(dx, dz)
    local b = math.deg(math.atan2(dx, dz))
    return b < 0.0 and b + 360.0 or b
end

function REDGCI_KERNEL.randDelay(lo, hi)
    return lo + UTILS.LCGRandom() * (hi - lo)
end

--- Weapons free geometry: front quarter (head-on) or rear quarter. Beam aspect = hold fire
-- (poor Pk, target in the Doppler notch / crossing).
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

function REDGCI_KERNEL.aspectAngle(target, observer)
    local dx    = observer.x - target.x
    local dz    = observer.z - target.z
    local range = REDGCI_KERNEL.vec2len(dx, dz)
    if range < 1.0 then return 0.0 end
    local nx  = dx / range
    local nz  = dz / range
    local spd = (target.speed or 1.0) + 1e-6
    local tvx = (target.vx or 0.0) / spd
    local tvz = (target.vz or 0.0) / spd
    local dot = REDGCI_KERNEL.clamp(tvx*nx + tvz*nz, -1.0, 1.0)
    return math.deg(math.acos(dot))
end

-- ─────────────────────────────────────────────────────────────
--  Closure Rate  (positiv = Annäherung)
-- ─────────────────────────────────────────────────────────────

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
--  _solveCollision (intern, GCI-Koordinaten)
-- ─────────────────────────────────────────────────────────────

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
        y = math.max(t.y + C.ALT_OFFSET_LOOKDOWN, 300.0),
    }
    local hdg = REDGCI_KERNEL.bearing(ip.x - f.x, ip.z - f.z)
    return true, hdg, sol_t, ip
end

-- ─────────────────────────────────────────────────────────────
--  _solveLead (intern, GCI-Koordinaten)
-- ─────────────────────────────────────────────────────────────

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
--  computeIntercept (GCI-Koordinaten intern)
-- ─────────────────────────────────────────────────────────────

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
        y = math.max(target.y + C.ALT_OFFSET_LOOKDOWN, 300.0),
    }
    return sol
end

-- ─────────────────────────────────────────────────────────────
--  computeInterceptDCS  (DCS-Koordinaten Ein/Aus)
--  Flat-Rückgabe kompatibel mit alter C-API
-- ─────────────────────────────────────────────────────────────

function REDGCI_KERNEL.computeInterceptDCS(f, t)
    local f_gci = { x=f.z, z=f.x, y=f.y, vx=f.vz, vz=f.vx, vy=f.vy, speed=f.spd }
    local t_gci = { x=t.z, z=t.x, y=t.y, vx=t.vz, vz=t.vx, vy=t.vy, speed=t.spd }
    local sol   = REDGCI_KERNEL.computeIntercept(f_gci, t_gci)
    -- GCI→DCS: ip.z(Nord)→DCS.x, ip.x(Ost)→DCS.z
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
--  computeSplit (GCI-Koordinaten intern)
-- ─────────────────────────────────────────────────────────────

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
    local ax = dx / rng
    local az = dz / rng
    local px = -az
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
    
    -- GIRAFFE F2 fliegt NOE — separater clamp mit niedrigerer Mindesthöhe.
    -- REDGCI:_PushWaypoint() enforces an additional 300 m terrain clearance.
    local function clamp_alt_noe(pt)
        if pt.y < 150.0 then pt.y = 150.0 end
    end

    if tactic == C.TACTIC_PINCER then
        local spread    = 12000.0 + variation * 5000.0
        local approach  = rng * 0.45
        local merge_off = spread * 0.30
        plan.wp_f1    = { x=mid_x+ax*approach+px*spread,  z=mid_z+az*approach+pz*spread,  y=tgt.y }
        plan.wp_f2    = { x=mid_x+ax*approach-px*spread,  z=mid_z+az*approach-pz*spread,  y=tgt.y }
        plan.merge_f1 = { x=tgt.x-ax*3000+px*merge_off,   z=tgt.z-az*3000+pz*merge_off,   y=tgt.y }
        plan.merge_f2 = { x=tgt.x-ax*3000-px*merge_off,   z=tgt.z-az*3000-pz*merge_off,   y=tgt.y }

    elseif tactic == C.TACTIC_HIGH_LOW then
        local vert     = 3000.0 + variation * 1500.0
        local approach = rng * 0.50
        local side_off = 2000.0
        plan.wp_f1    = { x=mid_x+ax*approach+px*side_off, z=mid_z+az*approach+pz*side_off, y=tgt.y-500.0 }
        plan.wp_f2    = { x=mid_x+ax*approach-px*side_off, z=mid_z+az*approach-pz*side_off, y=tgt.y+vert  }
        plan.merge_f1 = { x=tgt.x-ax*3000+px*side_off,     z=tgt.z-az*3000+pz*side_off,     y=plan.wp_f1.y }
        plan.merge_f2 = { x=tgt.x-ax*3000-px*side_off,     z=tgt.z-az*3000-pz*side_off,     y=plan.wp_f2.y }

    elseif tactic == C.TACTIC_STAGGER then
        local lag       = 8000.0 + variation * 3000.0
        local lead_dist = rng * 0.85
        plan.wp_f1    = { x=mid_x+ax*lead_dist,            z=mid_z+az*lead_dist,            y=tgt.y }
        plan.wp_f2    = { x=mid_x+ax*(lead_dist-lag),      z=mid_z+az*(lead_dist-lag),      y=tgt.y }
        plan.merge_f1 = { x=plan.wp_f1.x, z=plan.wp_f1.z, y=plan.wp_f1.y }
        plan.merge_f2 = { x=plan.wp_f2.x, z=plan.wp_f2.z, y=plan.wp_f2.y }

    elseif tactic == C.TACTIC_TRAIL then
        local lag       = 3000.0 + variation * 2000.0
        local lead_dist = rng * 0.85
        local side_off  = 500.0
        plan.wp_f1    = { x=mid_x+ax*lead_dist,                    z=mid_z+az*lead_dist,                    y=tgt.y }
        plan.wp_f2    = { x=mid_x+ax*(lead_dist-lag)+px*side_off,  z=mid_z+az*(lead_dist-lag)+pz*side_off,  y=tgt.y }
        plan.merge_f1 = { x=plan.wp_f1.x, z=plan.wp_f1.z, y=plan.wp_f1.y }
        plan.merge_f2 = { x=plan.wp_f2.x, z=plan.wp_f2.z, y=plan.wp_f2.y }
    
        elseif tactic == C.TACTIC_GIRAFFE then
        -- ── GIRAFFE: Irak/Iran-Doktrin (Mirage F1 vs F-14A) ──────────────
        --
        --  F1 = Decoy:  normale Höhe, direkter Anflug, bindet AWG-9 Radar.
        --               Zieht Phoenixe auf sich — gibt F2 Zeit für Pull-up.
        --
        --  F2 = Killer: Nap-of-Earth (~300-600m AGL/MSL) weit seitlich versetzt.
        --               Nutzt Groundclutter um AWG-9 Look-Down zu degradieren.
        --               Nähert sich bis 10km vor Ziel, dann Pull-up und Schuss.
        --               Seitlicher Versatz ~8-12km damit F2 nicht im Radarsektor
        --               des AWG-9 liegt während F1 den Lock hält.
        --
        --  Historisch: Iran-Irak Krieg 1982-88. Irakische Mirage F1EQ nutzten
        --  dieses Profil gegen F-14A/AIM-54 Phoenix — der AWG-9 hatte trotz
        --  Look-Down-Fähigkeit bei sehr tiefen Zielen über unebenen Terrain
        --  (Zagros-Berge, Khuzestan-Ebene) erhöhte Clutter-Probleme.
        --
        --  Höhen: F2 absolut (absolute_alt=true, kein AltOffset).
        --  Mindesthöhe 150m MSL wird am Ende geclampt; REDGCI:_PushWaypoint()
        --  hebt zusätzlich auf mindestens 300m über Grund an.
 
        local noe_alt   = 300.0 + variation * 300.0    -- 300-600m MSL (Nap-of-Earth)
        local side_off  = 8000.0 + variation * 4000.0  -- 8-12km seitlich (aus AWG-9 Sektor)
        local approach  = rng * 0.60                    -- F1 direkter Anflug, 60% des Weges
        local noe_dist  = rng * 0.75                    -- F2 nähert sich weiter ran vor Pull-up
     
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
--  computeSplitDCS  (DCS-Koordinaten Ein/Aus)
-- ─────────────────────────────────────────────────────────────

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
--  buildTransmission  (Port von gci_build_transmission)
--
--  ctx/prev Felder: state, prev_state, ticks_in_state, range,
--    aspect_angle, closure_rate, altitude_delta, fuel_fraction
--  prev Felder: state, last_heading, last_alt, weapons_free
--  sol Felder: heading_deg, time_to_intercept, target_alt,
--    range, aspect_angle, weapons_free
--  Rückgabe: { token_str, delay_sec, weapons_free, wf_called, silence, priority }
-- ─────────────────────────────────────────────────────────────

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

    local hdg_i    = math.floor((sol.heading_deg   or 0) + 0.5)
    local alt_i    = math.floor((sol.target_alt    or 0) / 100.0 + 0.5) * 100
    local rng_km   = math.floor((ctx.range         or 0) / 1000.0 + 0.5)
    local aspect_i = math.floor((ctx.aspect_angle  or 0) + 0.5)
    local delay    = tx.delay_sec
    local state      = ctx.state          or "VECTOR"
    local prev_state = prev.state         or "VECTOR"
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
                hdg_delta = math.abs(((sol.heading_deg or 0) - prev.last_heading + 540.0) % 360.0 - 180.0)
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
        if prev_state ~= "COMMIT" then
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
--  mergeTransition  (Port von gci_merge_transition)
--
--  ctx Felder: phase, ticks_in_phase, range, bearing_to_target,
--    closure_rate, altitude_delta, pass_count, radar_lost
--  Rückgabe: phase string
--    "ENTRY"|"OVERSHOOT"|"SEPARATION"|"REATTACK"|"LOST"|"SPLASH"
-- ─────────────────────────────────────────────────────────────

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
--  buildMergeTransmission  (Port von gci_build_merge_transmission)
-- ─────────────────────────────────────────────────────────────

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
    if     alt_d >  400.0 then alt_rel = "low"
    elseif alt_d < -400.0 then alt_rel = "high"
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
            emit("MERGE_REATTACK|brg=%d|rng=%d|delay=%.1f", brg, rng_km, delay)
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
