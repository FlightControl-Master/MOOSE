---------------------------------------------------------------------------------------------------
-- T-D12: SAM ENGAGEMENT TIMELINE MEASUREMENT (standalone, no MOOSE needed)
--
-- Measures per air defense system, in parallel for all systems of a batch:
--   radar_on   GREEN->RED until the first radar of the group is active        (Unit.getRadar)
--   track      GREEN->RED until a radar of the group tracks a target
--   shot       GREEN->RED until the first missile/shell is fired               (S_EVENT_SHOT)
--   hit        GREEN->RED until the first hit on its own target               (S_EVENT_HIT)
--   radar_off  RED->GREEN until all radars of the group are inactive (0.0 = already off in the same tick)
--   det        GREEN->RED until the group controller detects its target by radar (getDetectedTargets)
--   env        GREEN->RED until the target is inside the envelope (slant range <= threat range and line of sight)
--   react      first fire (own shot, or own hit for guns without shot event) - max(radar_on, env)
--   lock2fire  shot - track
-- and at the end a mobility test (move order 300 m, once in GREEN, once in RED): time until each unit moves.
--
-- T.PATTERN = "INBOUND": the target flies straight at the site, the site goes GREEN->RED when its target crosses
-- the measuring distance; all times are then counted from that moment (closing target).
--
-- v2 (after the first DCS run): the target flies a closed polygon AROUND the site at constant ground distance instead
-- of a race-track in front of it (the race-track was mostly outside the small SHORAD envelopes). Shots and hits are
-- attributed by the shooter group (raw events as TEV lines), so foreign or gun hits no longer distort the times.
--
-- Systems are composed from the DCS unit database (kill chain from depends_on_unit, see
-- AirDefense_Units_DCS_2.9.34.csv). Sites are placed so that no site can engage the target of another site.
--
-- ME setup:
--   * Large map with lots of land (Syria, Sinai, Afghanistan, Kola). One trigger zone "T_ENGAGE" = origin (south-west corner).
--   * Nothing else. Load this file with DO SCRIPT FILE at mission start (desanitizing not needed).
--   * Choose BATCH below. "SHORT" and "MEDIUM" fit in ~400 x 400 km, "LONG" (SA-5/SA-10/Patriot) needs its own run.
-- Output: lines "TENGAGE;..." and "TMOVE;..." in dcs.log, a summary "TSUMMARY;..." at the end. Mission time ~ 1 h per
--   batch (2 distances x RUNS). Time acceleration works (all times are mission times).
---------------------------------------------------------------------------------------------------

local T = {}

---------------------------------------------------------------------------------------------------
-- Config
---------------------------------------------------------------------------------------------------
T.ORIGIN_ZONE  = "T_ENGAGE"
T.BATCH        = "SHORT"            -- "SHORT", "MEDIUM", "LONG" or "ALL" (only on very large maps)
T.DISTANCES    = { 0.5, 0.8 }       -- target distance as fraction of the threat range
T.RUNS         = 3                  -- runs per distance
T.SKILL        = "Excellent"
T.TARGET_TYPE  = "F-15C"
T.TARGET_SPEED = 130                -- m/s, slow enough for tight circles around SHORAD sites
T.CIRCLE_PTS   = 12                 -- waypoints of the target polygon around the site
T.PATTERN      = "CIRCLE"           -- "CIRCLE": target circles the site at constant distance (all sites RED together)
                                    -- "INBOUND": target flies straight at the site; each site goes RED when its target
                                    --   crosses the measuring distance (closing target, needed for SA-3/Hawk/long range)
T.INBOUND_LEAD = 20000              -- m, INBOUND: target starts this far outside the measuring distance
T.ROW_WIDTH    = 400000             -- m, width of a row of sites (east)
T.MARGIN       = 30000              -- m, extra separation between sites
T.LAND_SEARCH  = 60000              -- m, search radius for land if the nominal site position is water
T.RESPAWN      = true               -- respawn all sites before every run (full ammo, defined start state)
T.SETTLE       = 60                 -- s after (re)spawning targets
T.TIMEOUT      = 300                -- s per run until all sites have fired
T.HIT_WAIT     = 90                 -- s after the first shot to wait for a hit
T.OFF_TIMEOUT  = 120                -- s to wait for radars off
T.COOLDOWN     = 90                 -- s between runs (missiles gone)
T.POLL         = 0.5                -- s
T.DIAG_AT      = 75                 -- s after GREEN->RED of the first run (or at the first shot): TRADAR line per unit
T.MOVE_DIST    = 300                -- m, mobility test
T.MOVE_TIME    = 120                -- s, mobility test duration per alarm state
T.MOVE_ALARMS  = { "GREEN", "RED" } -- mobility tests in this order, each with fresh sites and no targets
T.MOVE_REISSUE = 45                 -- s, re-issue the move order once if no unit of the group has moved
T.MOVE_SETTLE  = 75                 -- s between respawn/alarm state and the move order (> longest alarm toggle)
T.SITE_COUNTRY   = country.id.CJTF_RED
T.TARGET_COUNTRY = country.id.CJTF_BLUE

-- Systems: threat range (m) of the launcher, target altitude (m), units {type, count}. Kill chain per DCS database.
-- mod=true: not in core DCS (spawn errors are caught and the system is skipped).
T.SYSTEMS = {
  -- SHORT (threat <= 12 km)
  { batch="SHORT", name="SA-8",      threat=10300, alt=2000, units={{"Osa 9A33 ln",1}} },
  { batch="SHORT", name="SA-13",     threat=5000,  alt=1000, units={{"Strela-10M3",1}} },
  { batch="SHORT", name="SA-15",     threat=12000, alt=2000, units={{"Tor 9A331",1}} },
  { batch="SHORT", name="SA-19",     threat=8000,  alt=1500, units={{"2S6 Tunguska",1}} },
  { batch="SHORT", name="Roland",    threat=8000,  alt=1500, units={{"Roland ADS",1},{"Roland Radar",1}} },
  { batch="SHORT", name="Rapier",    threat=6800,  alt=1500, units={{"rapier_fsa_launcher",1},{"rapier_fsa_blindfire_radar",1},{"rapier_fsa_optical_tracker_unit",1}} },
  { batch="SHORT", name="Chaparral", threat=8500,  alt=1500, units={{"M48 Chaparral",1}} },
  { batch="SHORT", name="Avenger",   threat=4500,  alt=1000, units={{"M1097 Avenger",1}} },
  { batch="SHORT", name="Linebacker",threat=4500,  alt=1000, units={{"M6 Linebacker",1}} },
  { batch="SHORT", name="Gepard",    threat=4000,  alt=1000, units={{"Gepard",1}} },
  { batch="SHORT", name="Shilka",    threat=2500,  alt=500,  units={{"ZSU-23-4 Shilka",1}} },
  { batch="SHORT", name="Pantsir",   threat=20000, alt=3000, units={{"CHAP_PantsirS1",1}}, mod=true },
  { batch="SHORT", name="TorM2",     threat=16000, alt=3000, units={{"CHAP_TorM2",1}}, mod=true },
  -- MEDIUM (threat <= 50 km)
  { batch="MEDIUM", name="SA-2",     threat=43000, alt=6000, units={{"S_75M_Volhov",3},{"SNR_75V",1},{"p-19 s-125 sr",1}} },
  { batch="MEDIUM", name="SA-3",     threat=18000, alt=4000, units={{"5p73 s-125 ln",2},{"snr s-125 tr",1},{"p-19 s-125 sr",1}} },
  { batch="MEDIUM", name="SA-6",     threat=25000, alt=4000, units={{"Kub 2P25 ln",2},{"Kub 1S91 str",1}} },
  { batch="MEDIUM", name="SA-11",    threat=50000, alt=6000, units={{"SA-11 Buk LN 9A310M1",2},{"SA-11 Buk CC 9S470M1",1},{"SA-11 Buk SR 9S18M1",1}} },
  { batch="MEDIUM", name="Hawk",     threat=45000, alt=6000, units={{"Hawk ln",2},{"Hawk tr",1},{"Hawk sr",1},{"Hawk pcp",1}} },
  { batch="MEDIUM", name="NASAMS",   threat=15000, alt=4000, units={{"NASAMS_LN_B",2},{"NASAMS_Radar_MPQ64F1",1},{"NASAMS_Command_Post",1}} },
  { batch="MEDIUM", name="HQ-7",     threat=15000, alt=3000, units={{"HQ-7_LN_SP",2},{"HQ-7_STR_SP",1}} },
  { batch="MEDIUM", name="IRIS-T",   threat=40000, alt=6000, units={{"CHAP_IRISTSLM_LN",2},{"CHAP_IRISTSLM_STR",1},{"CHAP_IRISTSLM_CP",1}}, mod=true },
  -- LONG
  { batch="LONG", name="SA-10",      threat=120000, alt=8000, units={{"S-300PS 5P85C ln",2},{"S-300PS 40B6M tr",1},{"S-300PS 54K6 cp",1},{"S-300PS 64H6E sr",1}} },
  { batch="LONG", name="Patriot",    threat=100000, alt=8000, units={{"Patriot ln",2},{"Patriot str",1},{"Patriot ECS",1},{"Patriot cp",1},{"Patriot EPP",1},{"Patriot AMG",1}} },
  { batch="LONG", name="SA-5",       threat=255000, alt=10000, units={{"S-200_Launcher",2},{"RPC_5N62V",1},{"RLS_19J6",1}} },
}

---------------------------------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------------------------------
local function log(fmt, ...) env.info(string.format(fmt, ...)) end
local function now() return timer.getTime() end
local function fmt(v) return v and string.format("%.1f", v) or "-" end

local function isLand(x, y)
  return land.getSurfaceType({ x = x, y = y }) == land.SurfaceType.LAND
end

local function setAlarm(site, red)
  local g = Group.getByName(site.group)
  if g and g:isExist() then
    g:getController():setOption(AI.Option.Ground.id.ALARM_STATE,
      red and AI.Option.Ground.val.ALARM_STATE.RED or AI.Option.Ground.val.ALARM_STATE.GREEN)
  end
end

-- Radar state of a site: any radar active, any radar tracking.
local function radarState(site)
  local active, tracking = false, false
  local g = Group.getByName(site.group)
  if not (g and g:isExist()) then return false, false end
  for _, u in ipairs(g:getUnits()) do
    -- getRadar for every unit: hasSensors(RADAR) is false at runtime for SA-2/3/6, Hawk, NASAMS, IRIS-T although
    -- the DB lists a RADAR sensor, so it must not gate the query.
    if u:isExist() then
      local ok, on, tgt = pcall(u.getRadar, u)
      if ok and on then active = true end
      if ok and tgt then tracking = true end
    end
  end
  return active, tracking
end

-- Group controller sees its own target via radar (independent of Unit.getRadar, which is silent for many types).
local function radarDetects(site)
  local g = Group.getByName(site.group)
  local tg = Group.getByName(site.target or "")
  local tu = tg and tg:getUnit(1)
  if not (g and tu) then return false end
  local ok, list = pcall(function() return g:getController():getDetectedTargets(Controller.Detection.RADAR) end)
  if not ok or not list then return false end
  for _, d in ipairs(list) do
    if d.object and d.object == tu then return true end
  end
  return false
end

-- One-time diagnosis per site: which units report a radar and whether getRadar says it is on.
local function radarDiag(site)
  local g = Group.getByName(site.group)
  for _, u in ipairs(g and g:getUnits() or {}) do
    local has = u:hasSensors(Unit.SensorType.RADAR)
    local ok, on, tgt = pcall(u.getRadar, u)
    local keys = {}
    local okS, sens = pcall(u.getSensors, u)
    if okS and type(sens) == "table" then for k in pairs(sens) do keys[#keys + 1] = tostring(k) end end
    log("TRADAR;%s;%s;hasRadar=%s;getRadar=%s;on=%s;target=%s;sensors=%s", site.name, u:getTypeName(), tostring(has),
      tostring(ok), tostring(ok and on), tostring(ok and tgt ~= nil), table.concat(keys, ","))
  end
end

-- Horizontal distance site centre - own target (m), huge if no target.
local function targetRange(site)
  local g = Group.getByName(site.target or "")
  local u = g and g:getUnit(1)
  if not (u and u:isExist()) then return math.huge end
  local p = u:getPoint()
  return math.sqrt((p.x - site.x) ^ 2 + (p.z - site.y) ^ 2)
end

-- Target inside the envelope: slant range from the site centre <= threat range and line of sight.
local function inEnvelope(site)
  local g = Group.getByName(site.target or "")
  local u = g and g:getUnit(1)
  if not (u and u:isExist()) then return false end
  local p = u:getPoint()
  local h = land.getHeight({ x = site.x, y = site.y })
  local o = { x = site.x, y = h + 5, z = site.y }
  local r = math.sqrt((p.x - o.x) ^ 2 + (p.y - o.y) ^ 2 + (p.z - o.z) ^ 2)
  return r <= site.threat and land.isVisible(o, p)
end

---------------------------------------------------------------------------------------------------
-- Layout: rows along east (y), rows stacked north (x). Target north of its site at distance d.
-- Horizontal spacing R_i + R_j + margin, row spacing maxR(row) + maxR(next row) + margin, so no site reaches a foreign target.
---------------------------------------------------------------------------------------------------
-- Land under the whole site (centre and 4 points at 300 m) and no foreign site that could reach its target.
local placed = {}
local function siteOK(s, x, y)
  if not isLand(x, y) then return false end
  for _, d in ipairs({ { 300, 0 }, { -300, 0 }, { 0, 300 }, { 0, -300 } }) do
    if not isLand(x + d[1], y + d[2]) then return false end
  end
  for _, o in ipairs(placed) do
    local dist = math.sqrt((o.x - x) ^ 2 + (o.y - y) ^ 2)
    if dist < s.threat + o.threat + 5000 then return false end
  end
  return true
end

-- Nominal position first, then search east/west/north/south in 3 km steps up to T.LAND_SEARCH.
local function place(s, x, y)
  if siteOK(s, x, y) then s.x, s.y = x, y return true end
  for k = 1, math.floor(T.LAND_SEARCH / 3000) do
    local d = k * 3000
    for _, o in ipairs({ { 0, d }, { 0, -d }, { d, 0 }, { -d, 0 }, { d, d }, { -d, d }, { d, -d }, { -d, -d } }) do
      if siteOK(s, x + o[1], y + o[2]) then s.x, s.y = x + o[1], y + o[2] return true end
    end
  end
  return false
end

local function layout(systems, ox, oy)
  local rows, row, width = {}, {}, 0
  for _, s in ipairs(systems) do
    local need = (#row > 0) and (row[#row].threat + s.threat + T.MARGIN) or 0
    if #row > 0 and width + need > T.ROW_WIDTH then
      rows[#rows + 1] = row
      row, width, need = {}, 0, 0
    end
    width = width + need
    s.dy = width
    row[#row + 1] = s
  end
  if #row > 0 then rows[#rows + 1] = row end
  local x = ox
  for i, r in ipairs(rows) do
    local maxr = 0
    for _, s in ipairs(r) do maxr = math.max(maxr, s.threat) end
    for _, s in ipairs(r) do
      if not place(s, x, oy + s.dy) then
        s.failed = true
        log("TENGAGE;ERROR;%s: no land within %.0f km of x=%.0f y=%.0f with enough separation - skipped", s.name,
          T.LAND_SEARCH / 1000, x, oy + s.dy)
      else
        placed[#placed + 1] = s
      end
    end
    local nextmax = 0
    if rows[i + 1] then for _, s in ipairs(rows[i + 1]) do nextmax = math.max(nextmax, s.threat) end end
    x = x + maxr + nextmax + T.MARGIN
  end
  return rows
end

---------------------------------------------------------------------------------------------------
-- Spawning
---------------------------------------------------------------------------------------------------
local function spawnSite(s)
  local units, n = {}, 0
  local total = 0
  for _, u in ipairs(s.units) do total = total + u[2] end
  for _, u in ipairs(s.units) do
    for _ = 1, u[2] do
      n = n + 1
      local a = 2 * math.pi * n / total
      local r = (total > 1) and 80 or 0
      units[#units + 1] = { type = u[1], name = string.format("TENG %s #%d", s.name, n), skill = T.SKILL,
        x = s.x + r * math.cos(a), y = s.y + r * math.sin(a), heading = 0, playerCanDrive = false }
    end
  end
  s.group = "TENG " .. s.name
  local tpl = { name = s.group, task = "Ground Nothing", units = units, visible = false, hidden = false,
    route = { points = { { x = s.x, y = s.y, type = "Turning Point", action = "Off Road", speed = 0 } } } }
  local ok, err = pcall(coalition.addGroup, T.SITE_COUNTRY, Group.Category.GROUND, tpl)
  if not ok or not Group.getByName(s.group) then
    log("TENGAGE;ERROR;%s could not be spawned (%s)%s", s.name, tostring(err), s.mod and " - mod not installed?" or "")
    s.failed = true
    return
  end
  -- start position of each unit for the mobility test
  s.start = {}
  for _, u in ipairs(Group.getByName(s.group):getUnits()) do s.start[u:getName()] = u:getPoint() end
end

local function spawnTarget(s, frac)
  local d = s.threat * frac
  s.target = "TENG TGT " .. s.name
  local old = Group.getByName(s.target)
  if old and old:isExist() then old:destroy() end
  local pts, n = {}, T.CIRCLE_PTS
  if T.PATTERN == "INBOUND" then
    -- straight line from the north over the site and out to the south
    local r0 = d + T.INBOUND_LEAD
    local function wp(x) return { x = x, y = s.y, alt = s.alt, alt_type = "BARO", speed = T.TARGET_SPEED,
      type = "Turning Point", action = "Turning Point", task = { id = "ComboTask", params = { tasks = {} } } } end
    pts = { wp(s.x + r0), wp(s.x), wp(s.x - r0) }
    n = 0
  end
  -- CIRCLE: closed polygon around the site at ground distance d, last point jumps back to the first
  for i = 1, n do
    local a = 2 * math.pi * (i - 1) / n
    pts[i] = { x = s.x + d * math.cos(a), y = s.y + d * math.sin(a), alt = s.alt, alt_type = "BARO",
      speed = T.TARGET_SPEED, type = "Turning Point", action = "Turning Point", task = { id = "ComboTask", params = { tasks = {} } } }
  end
  if n > 0 then
    pts[n].task.params.tasks[1] = { number = 1, auto = false, enabled = true, id = "WrappedAction",
      params = { action = { id = "SwitchWaypoint", params = { fromWaypointIndex = n, goToWaypointIndex = 1 } } } }
  end
  local hdg = math.atan2(pts[2].y - pts[1].y, pts[2].x - pts[1].x)
  local tpl = {
    name = s.target, task = "Nothing",
    units = { { type = T.TARGET_TYPE, name = s.target .. " #1", skill = "Average", x = pts[1].x, y = pts[1].y, alt = s.alt,
      alt_type = "BARO", speed = T.TARGET_SPEED, heading = hdg, payload = { pylons = {}, fuel = 6103, flare = 0, chaff = 0, gun = 0 },
      callsign = { 1, 1, 1, name = "Enfield11" }, onboard_num = "010" } },
    route = { points = pts },
  }
  local ok, err = pcall(coalition.addGroup, T.TARGET_COUNTRY, Group.Category.AIRPLANE, tpl)
  if not ok then log("TENGAGE;ERROR;target for %s: %s", s.name, tostring(err)) return end
  s.dist = d
  -- Immortal, no reaction, unlimited fuel, no ECM: the target must stay a constant reference.
  timer.scheduleFunction(function()
    local g = Group.getByName(s.target)
    if not g then return end
    local c = g:getController()
    c:setCommand({ id = "SetImmortal", params = { value = true } })
    c:setCommand({ id = "SetUnlimitedFuel", params = { value = true } })
    c:setOption(AI.Option.Air.id.ROE, AI.Option.Air.val.ROE.WEAPON_HOLD)
    c:setOption(AI.Option.Air.id.REACTION_ON_THREAT, AI.Option.Air.val.REACTION_ON_THREAT.NO_REACTION)
    c:setOption(AI.Option.Air.id.ECM_USING, AI.Option.Air.val.ECM_USING.NEVER_USE)
  end, nil, now() + 1)
end

---------------------------------------------------------------------------------------------------
-- Events: first shot of a site, first hit on its own target
---------------------------------------------------------------------------------------------------
local sites, byGroup, byTarget = {}, {}, {}
local run = nil -- current run record per site: run[s.name] = {t0=, radar_on=, track=, shot=, hit=, radar_off=}

local evname = { [world.event.S_EVENT_SHOT] = "SHOT", [world.event.S_EVENT_SHOOTING_START] = "GUN",
  [world.event.S_EVENT_HIT] = "HIT" }

local function groupOf(o)
  local ok, g = pcall(function() return o and o.getGroup and o:getGroup() end)
  return ok and g or nil
end

local handler = {}
function handler:onEvent(e)
  if not run or not evname[e.id] then return end
  local g = groupOf(e.initiator)
  local s = g and byGroup[g:getName()]
  local tg = groupOf(e.target)
  local wpn = "-"
  if e.weapon then pcall(function() wpn = e.weapon:getTypeName() end) end
  if e.weapon_name then wpn = e.weapon_name end
  log("TEV;%.1f;%s;%s;%s;%s", now(), evname[e.id], g and g:getName() or "-", wpn, tg and tg:getName() or "-")
  local r = s and run[s.name]
  if not (r and r.t0) then return end
  if e.id ~= world.event.S_EVENT_HIT then
    if not r.shot then r.shot = now() - r.t0 end
  elseif tg and tg:getName() == s.target and not r.hit then
    r.hit = now() - r.t0
  end
end
world.addEventHandler(handler)

---------------------------------------------------------------------------------------------------
-- State machine
---------------------------------------------------------------------------------------------------
local results = {} -- results[name][frac] = list of run records
local state, di, ri, tstate = "SETUP", 1, 1, 0

-- A site is done when its missile hit, or HIT_WAIT seconds after its first shot (miss / no hit event).
local function runComplete(t)
  for _, s in ipairs(sites) do
    if not s.failed then
      local r = run[s.name]
      if not r.t0 then return false end
      if not r.hit and not (r.shot and t - (r.t0 + r.shot) >= T.HIT_WAIT) then return false end
    end
  end
  return true
end

local function logRun(frac)
  for _, s in ipairs(sites) do
    if not s.failed then
      local r = run[s.name]
      local fire = r.shot or r.hit
      if fire and r.env then r.react = fire - math.max(r.radar_on or 0, r.env) end
      if r.shot and r.track then r.lock2fire = r.shot - r.track end
      r.envpct = r.polls and r.polls > 0 and 100 * (r.envpolls or 0) / r.polls or nil
      log("TENGAGE;%s;%.1f;%.1f;%d;radar_on=%s;env=%s;envpct=%s;det=%s;track=%s;shot=%s;hit=%s;react=%s;lock2fire=%s;radar_off=%s",
        s.name, frac, (s.dist or 0) / 1000, ri, fmt(r.radar_on), fmt(r.env), fmt(r.envpct), fmt(r.det), fmt(r.track), fmt(r.shot),
        fmt(r.hit), fmt(r.react), fmt(r.lock2fire), fmt(r.radar_off))
      results[s.name] = results[s.name] or {}
      results[s.name][frac] = results[s.name][frac] or {}
      table.insert(results[s.name][frac], r)
    end
  end
end

local function summary()
  local function stat(list, key)
    local n, sum, mn, mx = 0, 0, nil, nil
    for _, r in ipairs(list) do
      local v = r[key]
      if v then n = n + 1; sum = sum + v; mn = math.min(mn or v, v); mx = math.max(mx or v, v) end
    end
    if n == 0 then return "-" end
    return string.format("%.1f/%.1f/%.1f(%d)", mn, sum / n, mx, n)
  end
  log("TSUMMARY;system;dist_frac;radar_on min/avg/max(n);env;det;track;shot;hit;react;lock2fire;radar_off")
  for _, s in ipairs(sites) do
    for _, frac in ipairs(T.DISTANCES) do
      local list = results[s.name] and results[s.name][frac] or {}
      log("TSUMMARY;%s;%.1f;%s;%s;%s;%s;%s;%s;%s;%s;%s", s.name, frac, stat(list, "radar_on"), stat(list, "env"), stat(list, "det"),
        stat(list, "track"), stat(list, "shot"), stat(list, "hit"), stat(list, "react"), stat(list, "lock2fire"),
        stat(list, "radar_off"))
    end
  end
end

local mi = 0 -- index into T.MOVE_ALARMS

-- Before each mobility test: no targets (nothing to engage), fresh sites in the alarm state of the test.
local function mobilityPrep()
  local alarm = T.MOVE_ALARMS[mi]
  for _, s in ipairs(sites) do
    local tg = s.target and Group.getByName(s.target)
    if tg and tg:isExist() then tg:destroy() end
    if not s.failed then spawnSite(s); byGroup[s.group] = s end
  end
  timer.scheduleFunction(function()
    for _, s in ipairs(sites) do if not s.failed then setAlarm(s, alarm == "RED") end end
  end, nil, now() + 2)
end

local function mobilityStart()
  local dir = 1
  for _, s in ipairs(sites) do
    if not s.failed then
      local g = Group.getByName(s.group)
      s.start = {}
      local cx, cy = 0, 0
      for _, u in ipairs(g and g:getUnits() or {}) do
        local p = u:getPoint()
        s.start[u:getName()] = p
        cx, cy = cx + p.x, cy + p.z
      end
      local n = math.max(1, #(g and g:getUnits() or {}))
      cx, cy = cx / n, cy / n
      s.movetask = { id = "Mission", params = { route = { points = {
        { x = cx, y = cy, type = "Turning Point", action = "Off Road", speed = 10 },
        { x = cx + dir * T.MOVE_DIST, y = cy, type = "Turning Point", action = "Off Road", speed = 10 } } } } }
      -- alarm state again right before the order (v2.2 did this and its groups moved, v2.3 without it did not)
      setAlarm(s, T.MOVE_ALARMS[mi] == "RED")
      if g then g:getController():setTask(s.movetask) end
      s.move = { t0 = now(), first = {} }
    end
  end
end

local function mobilityPoll(final)
  for _, s in ipairs(sites) do
    if not s.failed and s.move then
      local g = Group.getByName(s.group)
      if not final and not s.move.reissued and next(s.move.first) == nil and now() - s.move.t0 >= T.MOVE_REISSUE and g then
        s.move.reissued = now() - s.move.t0
        g:getController():setTask(s.movetask)
        log("TMOVE;INFO;%s;%s;no movement after %.0f s, move order re-issued", s.name, T.MOVE_ALARMS[mi], s.move.reissued)
      end
      for _, u in ipairs(g and g:getUnits() or {}) do
        local name = u:getName()
        local p0, p = s.start[name], u:getPoint()
        local d = p0 and math.sqrt((p.x - p0.x) ^ 2 + (p.z - p0.z) ^ 2) or 0
        if d > 2 and not s.move.first[name] then s.move.first[name] = now() - s.move.t0 end
        if final then
          log("TMOVE;%s;%s;%s;start=%s;moved=%.0f;reissued=%s", s.name, T.MOVE_ALARMS[mi], u:getTypeName(),
            fmt(s.move.first[name]), d, fmt(s.move.reissued))
        end
      end
    end
  end
end

-- Fresh sites (full ammo, no leftover alarm-state timers), GREEN 2 s later.
local function respawnSites()
  for _, s in ipairs(sites) do
    if not s.failed then spawnSite(s); byGroup[s.group] = s end
  end
  timer.scheduleFunction(function()
    for _, s in ipairs(sites) do if not s.failed then setAlarm(s, false) end end
  end, nil, now() + 2)
end

local function step()
  local t = now()
  if state == "SETUP" then
    for _, s in ipairs(sites) do if not s.failed then spawnTarget(s, T.DISTANCES[di]); byTarget[s.target] = s end end
    log("TENGAGE;INFO;targets at %.0f%% of threat range", T.DISTANCES[di] * 100)
    state, tstate = "SETTLE", t
  elseif state == "SETTLE" then
    if t - tstate >= (T.PATTERN == "INBOUND" and 5 or T.SETTLE) then
      run = {}
      for _, s in ipairs(sites) do
        if not s.failed then
          if T.PATTERN == "INBOUND" then
            run[s.name] = {} -- armed when the target crosses the measuring distance
          else
            run[s.name] = { t0 = t }; setAlarm(s, true)
          end
        end
      end
      state, tstate = "RUN", t
    end
  elseif state == "RUN" then
    for _, s in ipairs(sites) do
      local r = not s.failed and run[s.name]
      if r and not r.t0 and targetRange(s) <= s.dist then
        r.t0 = t
        setAlarm(s, true)
      end
      if r and r.t0 then
        local active, tracking = radarState(s)
        local env = inEnvelope(s)
        r.polls = (r.polls or 0) + 1
        if env then r.envpolls = (r.envpolls or 0) + 1 end
        if env and not r.env then r.env = t - r.t0 end
        if not r.det and radarDetects(s) then r.det = t - r.t0 end
        if not s.diag and (r.shot or t - r.t0 >= T.DIAG_AT) then s.diag = true; radarDiag(s) end
        if active and not r.radar_on then r.radar_on = t - r.t0 end
        if tracking and not r.track then r.track = t - r.t0 end
        -- done (hit, or HIT_WAIT after the first shot): GREEN at once, no more ammo wasted on the immortal target
        if not r.t1 and (r.hit or (r.shot and t - (r.t0 + r.shot) >= T.HIT_WAIT)) then
          r.t1 = t
          setAlarm(s, false)
          if not radarState(s) then r.radar_off = 0 end
        end
      end
    end
    local timeout = T.TIMEOUT + (T.PATTERN == "INBOUND" and (T.INBOUND_LEAD / T.TARGET_SPEED) or 0)
    if runComplete(t) or t - tstate >= timeout then
      for _, s in ipairs(sites) do
        if not s.failed and not run[s.name].t1 then
          run[s.name].t1 = t
          if not s.diag then s.diag = true; radarDiag(s) end
          setAlarm(s, false)
          if not radarState(s) then run[s.name].radar_off = 0 end
        end
      end
      state, tstate = "OFF", t
    end
  elseif state == "OFF" then
    local alloff = true
    for _, s in ipairs(sites) do
      if not s.failed then
        local r = run[s.name]
        local active = radarState(s)
        if not active and not r.radar_off then r.radar_off = t - r.t1 end
        if active then alloff = false end
      end
    end
    if alloff or t - tstate >= T.OFF_TIMEOUT then
      logRun(T.DISTANCES[di])
      run = nil
      if T.RESPAWN then respawnSites() end
      state, tstate = "COOL", t
    end
  elseif state == "COOL" then
    if t - tstate >= T.COOLDOWN then
      ri = ri + 1
      if ri > T.RUNS then
        ri, di = 1, di + 1
        if di > #T.DISTANCES then
          mi = 1
          mobilityPrep()
          state, tstate = "MPREP", t
        else
          state = "SETUP"
        end
      elseif T.PATTERN == "INBOUND" then
        state = "SETUP" -- the target has flown past: new one at the start point
      else
        run = {}
        for _, s in ipairs(sites) do
          if not s.failed then run[s.name] = { t0 = t }; setAlarm(s, true) end
        end
        state, tstate = "RUN", t
      end
    end
  elseif state == "MPREP" then
    if t - tstate >= T.MOVE_SETTLE then
      mobilityStart()
      state, tstate = "MOVE", t
    end
  elseif state == "MOVE" then
    mobilityPoll(false)
    if t - tstate >= T.MOVE_TIME then
      mobilityPoll(true)
      if mi < #T.MOVE_ALARMS then
        mi = mi + 1
        mobilityPrep()
        state, tstate = "MPREP", t
        return t + T.POLL
      end
      summary()
      trigger.action.outText("T-D12 measurement finished. See TENGAGE/TMOVE/TSUMMARY lines in dcs.log.", 60)
      state = "DONE"
      return nil
    end
  end
  return t + T.POLL
end

---------------------------------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------------------------------
local zone = trigger.misc.getZone(T.ORIGIN_ZONE)
if not zone then
  env.error("TENGAGE: trigger zone " .. T.ORIGIN_ZONE .. " not found")
  return
end
for _, s in ipairs(T.SYSTEMS) do
  if T.BATCH == "ALL" or s.batch == T.BATCH then sites[#sites + 1] = s end
end
layout(sites, zone.point.x, zone.point.z)
for _, s in ipairs(sites) do
  if not s.failed then spawnSite(s) end
  if not s.failed then
    byGroup[s.group] = s
    log("TENGAGE;SITE;%s;x=%.0f;y=%.0f;threat=%.0f", s.name, s.x, s.y, s.threat)
  end
end
-- GREEN shortly after spawn (alarm state option needs an existing controller)
timer.scheduleFunction(function()
  for _, s in ipairs(sites) do if not s.failed then setAlarm(s, false) end end
end, nil, now() + 2)
log("TENGAGE;INFO;batch %s, %d systems, %d distances x %d runs", T.BATCH, #sites, #T.DISTANCES, T.RUNS)
log("TENGAGE;system;dist_frac;dist_km;run;radar_on;env;envpct;det;track;shot;hit;react;lock2fire;radar_off")
timer.scheduleFunction(step, nil, now() + 10)
trigger.action.outText(string.format("T-D12 measurement started: batch %s, %d systems.", T.BATCH, #sites), 30)
