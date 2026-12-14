---------------------------------------------------------------------------------------------------
-- TEST: Can a DCS task keep a helicopter in plane-guard position on a moving carrier?
-- MODE 'FOLLOW'       -> basis for a new AUFTRAG:NewFOLLOW (station keeping at POS)
-- MODE 'GROUNDESCORT' -> existing AUFTRAG:NewGROUNDESCORT (orbits around the escorted group up to ORBIT m)
-- Decides what can replace FORMATION in RESCUEHELO.
--
-- ME setup: carrier group with a few waypoints incl. turns (CARRIER_GROUP), and a helicopter group
-- that starts AIRBORNE near the carrier (HELO_GROUP), unarmed, no own tasks.
-- Watch: steady offset? behaviour in carrier turns? "orbit overhead" as for ground targets?
---------------------------------------------------------------------------------------------------
local CARRIER_GROUP = 'CVN-71'          -- ME group name of the carrier (or strike group incl. destroyers)
local CARRIER_UNIT  = nil               -- ME unit name of the carrier; nil = unit #1 of CARRIER_GROUP
                                        -- Strike group test: put the carrier as unit #2 and set its name here.
local HELO_GROUP    = 'Rescue Helo'     -- ME group name of the helicopter (airborne start)
local POS           = { x = -200, y = 70, z = 240 } -- leader course frame: x forward, y up, z right (m)
local LOG_EVERY     = 5                 -- seconds
local MODE          = 'FOLLOW'          -- 'FOLLOW' or 'GROUNDESCORT'
local ORBIT         = 600               -- GROUNDESCORT: engagementDistMax = orbit size (m)

local carrier = GROUP:FindByName(CARRIER_GROUP)
local helo    = GROUP:FindByName(HELO_GROUP)

-- lastWptIndexFlag=false (TaskFollow without index): otherwise the AI drops the task immediately.
if MODE == 'FOLLOW' then
  helo:SetTask(helo:TaskFollow(carrier, POS), 1)
else
  -- empty target list: escort without engaging anything
  helo:SetTask(helo:TaskGroundEscort(carrier, nil, ORBIT, {}), 1)
end
helo:OptionROEHoldFire()
helo:OptionROTNoReaction()

-- Offsets of the helo relative to a ship, in that ship's course frame (x forward, z right, y up).
local function offsets(ship, hp)
  local cp = ship:GetVec3()
  local X = ship:GetPosition().x; local n = math.sqrt(X.x^2 + X.z^2); local fx, fz = X.x / n, X.z / n
  local dx, dz = hp.x - cp.x, hp.z - cp.z
  return dx * fx + dz * fz, -dx * fz + dz * fx, hp.y - cp.y, dx, dz
end

-- Statistics: range band and how often the helo sits in the recovery corridor astern
-- (behind the carrier, within 300 m of the track line, closer than 2 NM) where it would foul the approach.
local n, corridor, rmin, rmax = 0, 0, math.huge, 0
TIMER:New(function()
  local lead, h = carrier:GetUnit(1), helo:GetUnit(1)
  local c = CARRIER_UNIT and UNIT:FindByName(CARRIER_UNIT) or lead
  if not (c and c:IsAlive() and h and h:IsAlive()) then return end
  local hp = h:GetVec3()
  local along, right, up, dx, dz = offsets(c, hp)
  -- Same against the group lead: if these match POS while the carrier values don't, Follow forms up on the lead.
  local la, lr, lu = offsets(lead, hp)
  local leadInfo = lead:GetName() == c:GetName() and 'carrier is lead' or
    string.format('vs LEAD %s: along %+.0f right %+.0f up %+.0f', lead:GetName(), la, lr, lu)
  local err = math.sqrt((along - POS.x)^2 + (right - POS.z)^2 + (up - POS.y)^2)
  local hv, cv = h:GetVelocityVec3(), c:GetVelocityVec3()
  local range = math.sqrt(dx^2 + dz^2); n = n + 1; rmin = math.min(rmin, range); rmax = math.max(rmax, range)
  if along < 0 and math.abs(right) < 300 and range < 3704 then corridor = corridor + 1 end
  local msg = string.format(MODE .. ' TEST | range %.0f (min %.0f max %.0f) | astern corridor %d/%d samples\nvs CARRIER: along %+.0f (want %+d) | right %+.0f (want %+d) | up %+.0f (want %+d) | error %.0f m | helo %.0f kt | carrier %.0f kt | carrier hdg %.0f',
    range, rmin, rmax, corridor, n, along, POS.x, right, POS.z, up, POS.y, err, math.sqrt(hv.x^2 + hv.z^2) * 1.943844, math.sqrt(cv.x^2 + cv.z^2) * 1.943844, c:GetHeading())
  msg = msg .. '\n' .. leadInfo
  env.info(msg); MESSAGE:New(msg, LOG_EVERY, nil, true):ToAll()
end):Start(5, LOG_EVERY)
