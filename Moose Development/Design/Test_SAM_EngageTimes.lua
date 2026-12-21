---------------------------------------------------------------------------------------------------
-- T-D12: SAM ENGAGEMENT TIMELINE MEASUREMENT (standalone, no MOOSE needed)
--
-- Measures per air defense system, in parallel for all systems of a batch:
--   radar_on   GREEN->RED until the first radar of the group is active        (Unit.getRadar)
--   track      GREEN->RED until a radar of the group tracks a target
--   shot       GREEN->RED until the first missile/shell is fired               (S_EVENT_SHOT)
--   hit        GREEN->RED until the first hit on its own target               (S_EVENT_HIT)
--   radar_off  RED->GREEN until all radars of the group are inactive
-- and at the end a mobility test (GREEN, move order 300 m): time until the first unit moves, distance after 60 s.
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
T.TARGET_SPEED = 200                -- m/s
T.ROW_WIDTH    = 400000             -- m, width of a row of sites (east)
T.MARGIN       = 30000              -- m, extra separation between sites
T.SETTLE       = 60                 -- s after (re)spawning targets
T.TIMEOUT      = 300                -- s per run until all sites have fired
T.HIT_WAIT     = 90                 -- s after the first shot to wait for a hit
T.OFF_TIMEOUT  = 120                -- s to wait for radars off
T.COOLDOWN     = 90                 -- s between runs (missiles gone)
T.POLL         = 0.5                -- s
T.MOVE_DIST    = 300                -- m, mobility test
T.MOVE_TIME    = 120                -- s, mobility test duration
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
    if u:isExist() and u:hasSensors(Unit.SensorType.RADAR) then
      local on, tgt = u:getRadar()
      if on then active = true end
      if tgt then tracking = true end
    end
  end
  return active, tracking
end

---------------------------------------------------------------------------------------------------
-- Layout: rows along east (y), rows stacked north (x). Target north of its site at distance d.
-- Horizontal spacing R_i + R_j + margin, row spacing maxR(row) + maxR(next row) + margin, so no site reaches a foreign target.
---------------------------------------------------------------------------------------------------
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
      s.x, s.y = x, oy + s.dy
      -- find land, shift east in 3 km steps
      for _ = 1, 20 do
        if isLand(s.x, s.y) then break end
        s.y = s.y + 3000
      end
      if not isLand(s.x, s.y) then log("TENGAGE;WARNING;%s placed on water at x=%.0f y=%.0f", s.name, s.x, s.y) end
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
  local half = math.min(0.3 * d, 10000)
  local tx, ty = s.x + d, s.y
  s.target = "TENG TGT " .. s.name
  local old = Group.getByName(s.target)
  if old and old:isExist() then old:destroy() end
  local p1 = { x = tx, y = ty - half }
  local p2 = { x = tx, y = ty + half }
  local tpl = {
    name = s.target, task = "Nothing",
    units = { { type = T.TARGET_TYPE, name = s.target .. " #1", skill = "Average", x = p1.x, y = p1.y, alt = s.alt,
      alt_type = "BARO", speed = T.TARGET_SPEED, heading = math.pi / 2, payload = { pylons = {}, fuel = 6103, flare = 0, chaff = 0, gun = 0 },
      callsign = { 1, 1, 1, name = "Enfield11" }, onboard_num = "010" } },
    route = { points = { { x = p1.x, y = p1.y, alt = s.alt, alt_type = "BARO", speed = T.TARGET_SPEED, type = "Turning Point",
      action = "Turning Point", task = { id = "ComboTask", params = { tasks = { { number = 1, auto = false, enabled = true,
      id = "Orbit", params = { pattern = "Race-Track", point = p1, point2 = p2, speed = T.TARGET_SPEED, altitude = s.alt } } } } } } } },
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

local handler = {}
function handler:onEvent(e)
  if not run then return end
  if e.id == world.event.S_EVENT_SHOT or e.id == world.event.S_EVENT_SHOOTING_START then
    local u = e.initiator
    local g = u and u.getGroup and u:getGroup()
    local s = g and byGroup[g:getName()]
    if s and run[s.name] and not run[s.name].shot then run[s.name].shot = now() - run[s.name].t0 end
  elseif e.id == world.event.S_EVENT_HIT then
    local tgt = e.target
    local tg = tgt and tgt.getGroup and tgt:getGroup()
    local s = tg and byTarget[tg:getName()]
    if s and run[s.name] and not run[s.name].hit then run[s.name].hit = now() - run[s.name].t0 end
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
      if not r.hit and not (r.shot and t - (r.t0 + r.shot) >= T.HIT_WAIT) then return false end
    end
  end
  return true
end

local function logRun(frac)
  for _, s in ipairs(sites) do
    if not s.failed then
      local r = run[s.name]
      log("TENGAGE;%s;%.1f;%.1f;%d;radar_on=%s;track=%s;shot=%s;hit=%s;radar_off=%s", s.name, frac, (s.dist or 0) / 1000, ri,
        fmt(r.radar_on), fmt(r.track), fmt(r.shot), fmt(r.hit), fmt(r.radar_off))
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
  log("TSUMMARY;system;dist_frac;radar_on min/avg/max(n);track;shot;hit;radar_off")
  for _, s in ipairs(sites) do
    for _, frac in ipairs(T.DISTANCES) do
      local list = results[s.name] and results[s.name][frac] or {}
      log("TSUMMARY;%s;%.1f;%s;%s;%s;%s;%s", s.name, frac, stat(list, "radar_on"), stat(list, "track"), stat(list, "shot"),
        stat(list, "hit"), stat(list, "radar_off"))
    end
  end
end

local function mobilityStart()
  for _, s in ipairs(sites) do
    if not s.failed then
      setAlarm(s, false)
      local g = Group.getByName(s.group)
      if g then
        g:getController():setTask({ id = "Mission", params = { route = { points = {
          { x = s.x, y = s.y, type = "Turning Point", action = "Off Road", speed = 10 },
          { x = s.x + T.MOVE_DIST, y = s.y, type = "Turning Point", action = "Off Road", speed = 10 } } } } })
      end
      s.move = { t0 = now(), first = {} }
    end
  end
end

local function mobilityPoll(final)
  for _, s in ipairs(sites) do
    if not s.failed and s.move then
      local g = Group.getByName(s.group)
      for _, u in ipairs(g and g:getUnits() or {}) do
        local name = u:getName()
        local p0, p = s.start[name], u:getPoint()
        local d = math.sqrt((p.x - p0.x) ^ 2 + (p.z - p0.z) ^ 2)
        if d > 2 and not s.move.first[name] then s.move.first[name] = now() - s.move.t0 end
        if final then
          log("TMOVE;%s;%s;start=%s;moved=%.0f", s.name, u:getTypeName(), fmt(s.move.first[name]), d)
        end
      end
    end
  end
end

local function step()
  local t = now()
  if state == "SETUP" then
    for _, s in ipairs(sites) do if not s.failed then spawnTarget(s, T.DISTANCES[di]); byTarget[s.target] = s end end
    log("TENGAGE;INFO;targets at %.0f%% of threat range", T.DISTANCES[di] * 100)
    state, tstate = "SETTLE", t
  elseif state == "SETTLE" then
    if t - tstate >= T.SETTLE then
      run = {}
      for _, s in ipairs(sites) do
        if not s.failed then run[s.name] = { t0 = t }; setAlarm(s, true) end
      end
      state, tstate = "RUN", t
    end
  elseif state == "RUN" then
    for _, s in ipairs(sites) do
      if not s.failed then
        local r = run[s.name]
        local active, tracking = radarState(s)
        if active and not r.radar_on then r.radar_on = t - r.t0 end
        if tracking and not r.track then r.track = t - r.t0 end
      end
    end
    if runComplete(t) or t - tstate >= T.TIMEOUT then
      for _, s in ipairs(sites) do
        if not s.failed then run[s.name].t1 = t; setAlarm(s, false) end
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
      state, tstate = "COOL", t
    end
  elseif state == "COOL" then
    if t - tstate >= T.COOLDOWN then
      ri = ri + 1
      if ri > T.RUNS then
        ri, di = 1, di + 1
        if di > #T.DISTANCES then
          mobilityStart()
          state, tstate = "MOVE", t
        else
          state = "SETUP"
        end
      else
        run = {}
        for _, s in ipairs(sites) do
          if not s.failed then run[s.name] = { t0 = t }; setAlarm(s, true) end
        end
        state, tstate = "RUN", t
      end
    end
  elseif state == "MOVE" then
    mobilityPoll(false)
    if t - tstate >= T.MOVE_TIME then
      mobilityPoll(true)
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
  spawnSite(s)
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
log("TENGAGE;system;dist_frac;dist_km;run;radar_on;track;shot;hit;radar_off")
timer.scheduleFunction(step, nil, now() + 10)
trigger.action.outText(string.format("T-D12 measurement started: batch %s, %d systems.", T.BATCH, #sites), 30)
