-- DST Toolkit 4.4 / native module
-- Optional local world calendar, read-only
-- API: module(true|false), module("data", payload), module("get"), module("scanner").
-- Server body is separate and also embedded for local listen-host scanning.
local SCAN=[=[
-- DST Toolkit 4.0: private, read-only SERVER SCANNER BODY.
-- Insert as function body; expects local p = requesting player (may be nil).
-- No chat, spawning, writes, timers or world changes.
local w=TheWorld
if not w or not w.ismastersim then return "we1" end
local function read(o,m,...)
 if o and type(o[m])=="function" then local ok,v=pcall(o[m],o,...);if ok then return v end end
end
local function number(v) return type(v)=="number" and v==v and v>=0 and v<100000000 end
local state=w.state or {}
local parts={"we1"};local seen={}
local function put(k,v)
 if not seen[k] and number(v) then seen[k]=true;parts[#parts+1]=k.."="..tostring(math.floor(v)) end
end
local function event(k,v)
 if number(v) and v>0 then put(k,v) end
end
local seasons={autumn=true,winter=true,spring=true,summer=true}
if seasons[state.season] then parts[#parts+1]="season="..state.season end
if number(state.cycles) then put("day",state.cycles+1) end
if number(state.remainingdaysinseason) and state.remainingdaysinseason<10000 then put("left",state.remainingdaysinseason) end
if TUNING and number(TUNING.TOTAL_DAY_TIME) and TUNING.TOTAL_DAY_TIME>0 then put("daylen",TUNING.TOTAL_DAY_TIME) end
local cave=read(w,"HasTag","cave")==true or w.worldprefab=="cave"
local forest=read(w,"HasTag","forest")==true or w.worldprefab=="forest"
if cave or forest then parts[#parts+1]="shard="..(cave and "cave" or "forest") end
local c=w.components or {}
local function timer(o,key,id)
 if o and read(o,"ActiveTimerExists",key)==true and type(o.IsPaused)=="function" then
  -- Klei returns nil for active unpaused timers started without paused arg.
  local ok,paused=pcall(o.IsPaused,o,key)
  if ok and not paused then event(id,read(o,"GetTimeLeft",key)) end
 end
end
local wt=c.worldsettingstimer
-- Names verified against actual Klei components and Insight / Don't Event Timer.
timer(wt,"deerclops_timetoattack","deer")
timer(wt,"bearger_timetospawn","bear")
timer(wt,"toadstool_respawntask","toad")
timer(wt,"malbatross_timetospawn","mal")
timer(wt,"klaussack_spawntimer","klaus")
timer(wt,"lordfruitfly_spawntime","fly")
local r=c.riftspawner
if r and TUNING and number(r.rifts_count) and number(TUNING.MAXIMUM_RIFTS_COUNT) and r.rifts_count<TUNING.MAXIMUM_RIFTS_COUNT and r.spawnmode~=1 then
 timer(r._worldsettingstimer or wt,"rift_spawn_timer","rift")
end
local h=c.hounded
-- The countdown is the shard's next planned wave, NOT a per-player guarantee.
-- Klei DebugString explicitly distinguishes WAITING/WARNING/BLOCKED. No guess if blocked/disabled.
local d=read(h,"GetDebugString")
local overrides=w.topology and w.topology.overrides
if (cave or forest) and type(d)=="string" and (d:match("^WAITING%s") or d:match("^WARNING%s")) and not (overrides and (forest and overrides.hounds=="never" or cave and overrides.wormattacks=="never")) then
 event(cave and "worm" or "hound",read(h,"GetTimeToAttack"))
end
-- Some bosses have timers on existing spawner entities, not on the world.
-- Only local loaded/nearby actual spawners are inspected; no guessed respawn period.
local focus=p
if focus and focus.Transform and TheSim and type(TheSim.FindEntities)=="function" then
 local ok,x,y,z=pcall(focus.Transform.GetWorldPosition,focus.Transform)
 if ok and type(x)=="number" and x==x and type(y)=="number" and y==y and type(z)=="number" and z==z then
  local found=read(TheSim,"FindEntities",x,y,z,64,nil,{"INLIMBO"},{"CLASSIFIED","antlion","stargate","crabking_spawner"}) or {}
  for _,e in ipairs(found) do
   if e and read(e,"IsValid")==true and e.components then
    local t=e.components.worldsettingstimer
    if e.prefab=="dragonfly_spawner" then timer(t,"regen_dragonfly","dragon")
    elseif e.prefab=="crabking_spawner" then timer(t,"regen_crabking","crab")
    elseif e.prefab=="antlion" then timer(t,"rage","ant")
    elseif e.prefab=="atrium_gate" then timer(t,"cooldown","gate") end
   end
  end
 end
end
return table.concat(parts,";")

]=]
local SEASONS={
 autumn={label="Осень",icon="pinecone",short="О",color={.87,.63,.30}},
 winter={label="Зима",icon="ice",short="З",color={.63,.81,.94}},
 spring={label="Весна",icon="petals",short="В",color={.48,.77,.41}},
 summer={label="Лето",icon="cutgrass",short="Л",color={.94,.76,.35}},
}
local EVENTS={
 hound={label="Волна гончих",icon="houndstooth",short="Г"},
 worm={label="Волна червей",icon="wormlight",short="Ч"},
 deer={label="Циклоп",icon="deerclops_eyeball",short="Ц"},
 bear={label="Медведь",icon="bearger_fur",short="М"},
 toad={label="Поганка",icon="shroom_skin",short="П"},
 mal={label="Мальбатрос",icon="malbatross_feather",short="М"},
 klaus={label="Клаус (мешок)",icon="klaussackkey",short="К"},
 fly={label="Мухомонарх",icon="fruitflyfruit",short="М"},
 rift={label="Разлом",icon="purebrilliance",short="Р"},
 dragon={label="Дракон",icon="dragon_scales",short="Д"},
 crab={label="Краб-король",icon="trident",short="К"},
 ant={label="Антлион",icon="townportal",short="А"},
 gate={label="Древние врата",icon="atria_key",short="В"},
}
local LIMIT=4
local FRESH=5
local function read(o,m,...)
 if o and type(o[m])=="function" then local ok,v=pcall(o[m],o,...);if ok then return v end end
end
local function finite(v) return type(v)=="number" and v==v and v>=0 and v<100000000 end
local function clock()return type(GetTime)=="function" and GetTime() or 0 end
local function parse(m)
 if type(m)~="string" or #m>1200 then return end
 m=m:gsub("^M5X:worldevents:",""):gsub("^M5X:events:","")
 if m~="we1" and m:sub(1,4)~="we1;" then return end
 local data={timers={}}
 local seen={}
 for raw in m:sub(5):gmatch("[^;]+") do
  local k,v=raw:match("^([%a_]+)=([%w_]+)$")
  if not k or seen[k] then return end;seen[k]=true
  if k=="season" then if not SEASONS[v] then return end;data.season=v
  elseif k=="shard" then if v~="forest" and v~="cave" then return end;data.shard=v
  elseif k=="day" or k=="left" or k=="daylen" or EVENTS[k] then
   local n=tonumber(v)
   if not finite(n) or n%1~=0 or k=="day" and n<1 or k=="daylen" and n<1 then return end
   if EVENTS[k] then if n>0 then data.timers[k]=n end else data[k]=n end
  else return end
 end
 return data
end
local function format(t,daylen)
 if not finite(t) then return "" end
 t=math.floor(t);local days=0
 if finite(daylen) and daylen>0 then days=math.floor(t/daylen);t=t-days*daylen end
 local hh=math.floor(t/3600);local mm=math.floor((t%3600)/60);local ss=t%60
 local s=hh>0 and string.format("%d:%02d:%02d",hh,mm,ss) or string.format("%d:%02d",mm,ss)
 return days>0 and (tostring(days).."д "..s) or s
end
local localScan=type(loadstring)=="function" and loadstring("local p=ThePlayer; "..SCAN) or nil
local function sampleLocal(p)
 local w=TheWorld
 if not w then return {} end
 local st=w.state or {};local data={timers={}}
 if SEASONS[st.season] then data.season=st.season end
 if finite(st.cycles) then data.day=math.floor(st.cycles)+1 end
 if finite(st.remainingdaysinseason) and st.remainingdaysinseason<10000 then data.left=math.floor(st.remainingdaysinseason) end
 if TUNING and finite(TUNING.TOTAL_DAY_TIME) and TUNING.TOTAL_DAY_TIME>0 then data.daylen=TUNING.TOTAL_DAY_TIME end
 if read(w,"HasTag","cave")==true then data.shard="cave" elseif read(w,"HasTag","forest")==true or w.worldprefab=="forest" then data.shard="forest" end
 if w.ismastersim and localScan then
  do
   local ok,payload=pcall(localScan)
   local got=ok and parse(payload)
   if got then return got end
  end
 end
 return data
end
-- Combined Status uses clock_NIGHT/clock_rim; Epic Healthbar uses
-- button_icons/circle. Reuse verified native art only.
local function has(atlas,tex)
 local helper=rawget(_G,"TK_HAS_ASSET")
 if helper then local ok,v=pcall(helper,atlas,tex);return ok and v end
 local sim=rawget(_G,"TheSim");return sim and read(sim,"AtlasContains",atlas,tex)==true
end
local function art(root,atlas,tex,x,y,size,color)
 if not has(atlas,tex) then return nil end
 local ok,im=pcall(require("widgets/image"),atlas,tex);if not ok or not im then return nil end
 root:AddChild(im);im:SetPosition(x,y,0);im:SetSize(size,size);im:SetTint(unpack(color));im:SetClickable(false);return im
end
local function txt(parent,x,y,size,color,font)
 local T=require("widgets/text");local f=font or rawget(_G,"CHATFONT") or rawget(_G,"UIFONT") or rawget(_G,"NUMBERFONT")
 local shadow=parent:AddChild(T(f,size,""));shadow:SetClickable(false);shadow:SetColour(.025,.018,.01,1);shadow:SetPosition(x+1.5,y-1.5,0)
 local t=parent:AddChild(T(f,size,""));t:SetClickable(false);t:SetColour(unpack(color));t:SetPosition(x,y,0);t._tkShadow=shadow;return t
end
local function setText(t,s)
 if t._tkText~=s then t._tkText=s;t:SetString(s);if t._tkShadow then t._tkShadow:SetString(s) end end
end
local function vis(w,on)
 if w and w._tkVisible~=on then w._tkVisible=on;if on then w:Show() else w:Hide() end end
end
local function icon(root,x,y,size)
 local d=size+10
 local med=art(root,"images/button_icons.xml","circle.tex",x,y,d,{.24,.17,.10,.95})
 if not med then med=art(root,"images/hud.xml","clock_NIGHT.tex",x,y,d,{.60,.45,.28,.96}) end
 local rim=art(root,"images/hud.xml","clock_rim.tex",x,y,d,{.93,.75,.47,.95})
 local im=root:AddChild(require("widgets/image")());im:SetClickable(false);im:SetSize(size,size);im:SetPosition(x,y,0);im:Hide();im._tkVisible=false
 local fallback=txt(root,x,y,18,{.97,.88,.68,1})
 vis(med,false);vis(rim,false);vis(fallback,false);vis(fallback._tkShadow,false)
 return {im=im,med=med,rim=rim,fallback=fallback,x=x,y=y,size=size,parent=root,desc=false}
end
local function drawIcon(o,desc)
 if o.desc==desc then return end;o.desc=desc
 local ok=false
 if desc and type(rawget(_G,"GetInventoryItemAtlas"))=="function" and type(o.im.SetTexture)=="function" then
  local yes,atlas=pcall(GetInventoryItemAtlas,desc.icon..".tex")
  if yes and type(atlas)=="string" and atlas~="" then
   local known=true;local sim=rawget(_G,"TheSim")
   if sim and type(sim.AtlasContains)=="function" then known=read(sim,"AtlasContains",atlas,desc.icon..".tex")==true end
   if known then ok=pcall(function()o.im:SetTexture(atlas,desc.icon..".tex");local tint=rawget(_G,"TK_HUD_TINT");if tint then tint(o.parent,o.im,1,1,1,1,"icon") else o.im:SetTint(1,1,1,1) end;o.im:SetSize(o.size,o.size);o.im:SetPosition(o.x,o.y,0)end) end
  end
 end
 vis(o.im,ok);vis(o.fallback,not ok and desc~=nil);vis(o.fallback._tkShadow,not ok and desc~=nil);vis(o.med,desc~=nil);vis(o.rim,desc~=nil)
 setText(o.fallback,desc and desc.short or "")
 if o.rim and desc and desc.color then o.rim:SetTint(desc.color[1],desc.color[2],desc.color[3],1) end
end
local function close(p,q)
 if q.closed then return end;q.closed=true
 if q.task then q.task:Cancel();q.task=nil end
 if q.root then q.root:Kill() end
 if q.anchor then q.anchor:Kill() end
 if p._mq4events==q.root then p._mq4events=nil end
 if p._mq4eventsroot==q.anchor then p._mq4eventsroot=nil end
 if p._tkEvents==q then p._tkEvents=nil end
end
local function make(p)
 local W=require("widgets/widget")
 local anchor=p.HUD:AddChild(W("ToolkitWorldEventsAnchor"))
 anchor:SetHAnchor(ANCHOR_MIDDLE);anchor:SetVAnchor(ANCHOR_TOP);anchor:SetScaleMode(SCALEMODE_PROPORTIONAL);anchor:SetClickable(false);anchor:SetPosition(0,0,0)
 local root=anchor:AddChild(W("ToolkitWorldEvents"));root:SetClickable(false)
 -- Separate stationary anchor + movable body, same contract as other Toolkit panels.
 root:SetPosition(-312,-148,0);root.MW_bs=1;root.MW_mult=1;root._tkHud=true;root._mq4present=true
 if type(root.SetScale)=='function' then root:SetScale(1,1,1) end
 local mark=rawget(_G,"TK_HUD_MARK");if mark then mark(root) end
 local hide=rawget(_G,"TK_HUD_ANCHOR");if hide then hide(anchor) elseif rawget(_G,"TK_HUD_HIDDEN") then anchor:Hide() end
 p._mq4events=root;p._mq4eventsroot=anchor
 local q={root=root,anchor=anchor,hud=p.HUD,world=TheWorld,rows={},data={timers={}},remote=nil}
 local function validPanel()return p._mq4events==root and not q.closed and (not root.inst or read(root.inst,"IsValid")~=false) end
 if TheSim and type(TheSim.GetPersistentString)=="function" then
  TheSim:GetPersistentString("mw_bp_pos",function(ok,data)
   if not ok or type(data)~="string" or not validPanel() then return end
   for line in data:gmatch("[^\n]+") do local key,x,y=line:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$")
    x,y=tonumber(x),tonumber(y);if key=="_mq4events" and x and y and x==x and y==y and math.abs(x)<10000 and math.abs(y)<10000 then root:SetPosition(x,y,0);break end
   end
  end)
  TheSim:GetPersistentString("mw_bp_mult",function(ok,data)
   if not ok or type(data)~="string" or not validPanel() then return end
   for line in data:gmatch("[^\n]+") do local key,m=line:match("^([^=]+)=([%d%.]+)$");m=tonumber(m)
    if key=="_mq4events" and m and m==m and type(root.SetScale)=="function" then m=math.max(.25,math.min(4,m));root.MW_mult=m;root:SetScale(m,m,m);break end
   end
  end)
 end
 -- Transparent native icon medallions, no enclosing rectangle.
 q.season=icon(root,-117,50,28)
 q.title=txt(root,-24,50,23,{.98,.91,.76,1})
 for i=1,LIMIT do
  local yy=15-(i-1)*32
  local rr=root:AddChild(W("WorldEvent"..i));rr:SetPosition(0,yy,0);rr:SetClickable(false)
  local ic=icon(rr,-117,0,24)
  local title=txt(rr,-37,0,19,{.96,.89,.73,1})
  local value=txt(rr,87,0,23,{1,.94,.79,1},rawget(_G,"NUMBERFONT") or rawget(_G,"CHATFONT"))
  q.rows[i]={root=rr,icon=ic,label=title,value=value}
 end
 return q
end
local function render(p,q)
 if q.closed or ThePlayer~=p or p.HUD~=q.hud or TheWorld~=q.world or read(p,"IsValid")==false then close(p,q);return end
 local localdata=sampleLocal(p)
 local data=localdata
 if not (TheWorld and TheWorld.ismastersim) and q.remote and clock()-q.remoteAt<=FRESH then
  -- Same-shard snapshot only; local replicated season/day fields take precedence.
  if not localdata.shard or not q.remote.shard or localdata.shard==q.remote.shard then
   data={day=localdata.day or q.remote.day,season=localdata.season or q.remote.season,left=localdata.left or q.remote.left,daylen=localdata.daylen or q.remote.daylen,shard=localdata.shard or q.remote.shard,timers=q.remote.timers}
  end
 elseif q.remote and clock()-q.remoteAt>FRESH then q.remote=nil end
 q.data=data
 local season=SEASONS[data.season]
 drawIcon(q.season,season)
 local header=season and season.label or "События мира"
 if season and data.left~=nil then header=header.." "..data.left.."д" end
 setText(q.title,header)
 local rows={}
 for k,t in pairs(data.timers or {}) do if EVENTS[k] and finite(t) and t>0 then rows[#rows+1]={key=k,t=t} end end
 table.sort(rows,function(a,b)return a.t==b.t and a.key<b.key or a.t<b.t end)
 local count=math.min(LIMIT,#rows)
 local present=data.day~=nil or season~=nil or count>0;q.root._mq4present=not not present
 vis(q.root,present or rawget(_G,"MW_BP_SCREEN")~=nil)
 if not rawget(_G,"TK_HUD_ANCHOR") then vis(q.anchor,not rawget(_G,"TK_HUD_HIDDEN")) end
 for i,r in ipairs(q.rows) do
  local v=rows[i]
  vis(r.root,v~=nil)
  if v then local desc=EVENTS[v.key];drawIcon(r.icon,desc);setText(r.label,desc.label);setText(r.value,format(v.t,data.daylen)) end
 end
 -- Native badges require no panel geometry updates.
 q.height=40+count*32

end
return function(action,payload)
 local p=ThePlayer
 if not p or not p.HUD then return false,"Нет HUD" end
 local q=p._tkEvents
 if action=="scanner" then return SCAN end
 if action=="get" then return q and q.data or nil,q end
 if action=="data" then
  if not q or q.closed or q.world~=TheWorld then return false end
  local data=parse(payload);if not data then return false end
  q.remote,q.remoteAt=data,clock();render(p,q);return true
 end
 if action~=true and action~=false then return false end
 if q and (q.closed or q.hud~=p.HUD or q.world~=TheWorld) then close(p,q);q=nil end
 if not action then if q then close(p,q) end;return true end
 if q then return true end
 q=make(p);p._tkEvents=q
 q.recv=function(payload)
  if q.closed or p._tkEvents~=q or q.world~=TheWorld then return false end
  local data=parse(payload);if not data then return false end
  q.remote,q.remoteAt=data,clock();render(p,q);return true
 end
 render(p,q)
 if not q.closed then q.task=p:DoPeriodicTask(1,function()render(p,q)end) end
 return true
end
