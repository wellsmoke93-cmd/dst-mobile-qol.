-- Run from project directory. Lua simulation of widget geometry, native handlers and scheduler.
local now,w,h=0,1920,1080
local listeners,jobs,widgets={}, {}, 0
local function run()
 now=now+.2
 for j,fn in pairs(jobs) do fn() end
end
GetTime=function() return now end
TheInput={}
for _,name in ipairs({"AddTouchStartHandler","AddTouchMoveHandler","AddTouchEndHandler"}) do
 TheInput[name]=function(_,fn)
  assert(not listeners[name]);listeners[name]=fn
  return {Remove=function() listeners[name]=nil end}
 end
end
TheSim={GetScreenSize=function() return w,h end}
local function none() end
local api={SetHAnchor=none,SetVAnchor=none,SetRotation=none,SetColour=none,SetClickable=none,SetTint=none,SetTexture=none,
 SetString=function(q,v) q.text=v end,SetSize=function(q,n) q.n=n end,
 AddChild=function(q,child) q.children[#q.children+1]=child;child.parent=q;return child end,
 Show=function(q) q.visible=true end,Hide=function(q) q.visible=false end,
 GetWorldScale=function() return {x=1,y=1} end,
 SetPosition=function(q,x,y) q.x=x;q.y=y end,
 SetScale=function(q,s) q.scale=s end,SetOnClick=function(q,fn) q.click=fn end,
 ScaleToSize=function(q,a,b) q.w=a;q.h=b end,
 Kill=function(q) q.killed=true end}
api.ForceImageSize=api.ScaleToSize
local function create(name,n,v)
 widgets=widgets+1
 return setmetatable({name=name,n=n,text=v,children={},visible=true},{__index=api})
end
for _,k in ipairs({"widget","image","text","imagebutton"}) do
 package.preload["widgets/"..k]=function() return k=="imagebutton" and function() local q=create("B");q.image=create("image");return q end or create end
end
local p={HUD=create("HUD"),DoPeriodicTask=function(_,delay,fn)
 local job={Cancel=function(q) jobs[q]=nil end};jobs[job]=fn;return job
end}
ThePlayer=p;TheWorld={}
api.SetTint=function(q,...) q.color={...} end
api.SetColour=api.SetTint
api.SetRotation=function(q,a) q.angle=a end
api.GetRegionSize=function(q) if measure then return measure(q.text,q.n) end end
function Networking_SystemMessage(t) print(t) end
EQUIPSLOTS={HANDS="hands",HEAD="head",BODY="body"}
TUNING={} ACTIONS={} STRINGS={NAMES={}}
local cache,fail,ghost={},false,false
p.prefab="wilson" p.GUID=1 p.userid="mock"
p.components={playercontroller={IsEnabled=function() return true end}}
p.replica={inventory={GetItems=function() return {} end,GetNumSlots=function() return 15 end},health={GetPercent=function() return .8 end}}
p.Transform={GetWorldPosition=function() return 0,0,0 end}
p.IsValid=function() return true end
p.HasTag=function(_,k) return ghost and k=="playerghost" end
p.HUD.controls=create("controls")
TheWorld.state={season="autumn",cycles=7,phase="day",time=.2}
TheWorld.components={}
TheFrontEnd={GetActiveScreen=function() return p.HUD end}
TheSim.FindEntities=function() return {} end
function TheSim:GetPersistentString(k,f) f(cache[k]~=nil,cache[k]) end
function TheSim:SetPersistentString(k,b,_,f)
 if fail and k=="nct_b2" then f(false) return end
 cache[k]=b f(true)
end
package.preload.json=function() return {
 encode=function(t) return t.pins.log and "pinned" or "plain" end,
 decode=function(s) assert(s=="plain" or s=="pinned") return {pins={log=s=="pinned"},ui={still=true}} end
} end
local function read(n) local f=assert(io.open(n,"rb"));local s=f:read("*a");f:close();return s end
local install=assert(loadstring(read("Install.lua")))
local start=assert(loadstring(read("Local.txt")))
cache.nocturne1_cfg="damaged"
install()
local A=assert(NOCTURNE)
A.cfg.ui.still=true
local main=cache.nct
fail=true install() assert(cache.nct==main and A==NOCTURNE) fail=false
A.cfg.pins.log=true A.save() start()
assert(A.closed and NOCTURNE.cfg.pins.log)
A=NOCTURNE
A.save() A.shutdown() start() A=assert(NOCTURNE)
assert(A.cfg.pins.log)
local function smoke()
 local seen={}
 for _,m in ipairs(A.modules) do
  assert(not seen[m.id]) seen[m.id]=true
  assert(type(m.rows(m))=="table",m.id)
  A.select(m.id) A.draw()
  if m.tick then
   assert(A.start(m.id) and not A.start(m.id))
   now=now+.25 A.step() A.stop(m.id)
  end
  if record then record(m.id,m.group,m.title,m.desc,m.icon) end
 end
 print("Panels",#A.modules)
end
smoke()
now=now+5 A.step() A.select("goals") A.draw()
if capture then capture(p.HUD.children[#p.HUD.children]) end
A.start("goals") ghost=true A.step() assert(A.by.goals.state=="приостановлен")
ghost=false A.pauseAll() A.step() assert(A.by.goals.state=="приостановлен") A.pauseAll()
A.start("kitchen") A.start("gather") A.step()
A.shutdown()
local old=cache.nct_a1 cache.nct_a1="broken" start() assert(not NOCTURNE)
cache.nct_a1=old TheWorld.ismastersim=true install()
A=assert(NOCTURNE) assert(A.host and cache.nct~=main)
smoke()
TheWorld={} A.step() assert(A.closed and not NOCTURNE)
assert(not next(jobs),"tasks left")
print("Installer, rollback on failure, two roles, reload, cache rejection, ghost, world change, cleanup OK")
