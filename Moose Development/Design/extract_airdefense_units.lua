local dir=arg[1]
local function auto() return setmetatable({}, {__index=function(t,k) local v=auto(); rawset(t,k,v); return v end}) end
local G=auto()
local env=setmetatable({_G=G}, {__index=_G})
local files={}
for f in io.popen('ls "'..dir..'"'):lines() do files[#files+1]=f end
local out={}
for _,f in ipairs(files) do
  local chunk=loadfile(dir.."/"..f)
  if chunk then
    setfenv(chunk, env)
    local ok=pcall(chunk)
    local u=rawget(G.db.Units.Cars.Car, "#Index")
    if ok and u then
      local attr={}
      for _,a in ipairs(u.attribute or {}) do if type(a)=="string" then attr[a]=true end end
      if attr["SAM related"] or attr["EWR"] or attr["AAA"] or attr["SAM elements"] then
        local roles={}
        for _,r in ipairs({"SAM SR","SAM TR","SAM LL","SAM CC","EWR","AAA","SR SAM","MR SAM","LR SAM","IR Guided SAM","MANPADS","RADAR_BAND1_FOR_ARM"}) do if attr[r] then roles[#roles+1]=r end end
        local sensors={}
        if type(u.Sensors)=="table" then for k in pairs(u.Sensors) do sensors[#sensors+1]=k end end
        if u.visual and rawget(u.visual,"IR") and false then end
        local deps={}
        local mount=false
        local fom=nil
        if type(u.WS)=="table" then
          fom=u.WS.fire_on_march
          for _,w in ipairs(u.WS) do
            if type(w)=="table" then
              if w.mount_before_move then mount=true end
              for _,ln in ipairs(w.LN or {}) do
                for _,d in ipairs(ln.depends_on_unit or {}) do
                  for _,dd in ipairs(d) do for _,x in ipairs(type(dd)=="table" and dd or {dd}) do deps[#deps+1]=tostring(x) end end
                end
              end
            end
          end
        end
        table.sort(sensors)
        out[#out+1]=table.concat({u.type, (u.DisplayNameShort or u.DisplayName or ""):gsub(";",","), table.concat(roles,"|"),
          string.format("%.0f", u.MaxSpeed or 0), tostring(u.DetectionRange or ""), tostring(u.ThreatRange or ""),
          table.concat(sensors,"|"), mount and "mount" or "", tostring(fom), tostring(u.toggle_alarm_state_interval or ""),
          table.concat(deps,"|")}, ";")
      end
    end
    rawset(G.db.Units.Cars.Car, "#Index", nil)
  end
end
table.sort(out)
print("type;name;roles;maxspeed;detect;threat;sensors;mount_before_move;fire_on_march;alarm_toggle;depends_on")
for _,l in ipairs(out) do print(l) end
