-- Simulate native actions, touch, controller and UI projection for all eight modules.
local clock=0
function GetTime() return clock end
local function yes() return true end
local function none() end
local function no() return false end
ACTIONS={ATTACK={},HITCHUP={},PICKUP={}}
local function entity(prefab,x,tags)
 return {prefab=prefab,Transform={GetWorldPosition=function() return x,0,0 end},
  IsValid=yes,HasTag=function(_,tag) return tags and tags[tag] or false end,
  entity={IsVisible=yes},components={}}
end
local p=entity('wendy',0)
local b=entity('beefalo',2)
local h=entity('post',3,{hitcher=true})
local d=entity('twigs',4)
local l=entity('lunarthrall_plant',5,{lunarthrall_plant=true})
local f=entity('oceantree',6)
local ab=entity('abigail',1)
local items={{prefab='beef_bell',GetBeefalo=function() return b end}}
local live={b,h,f,l,d}
local riding,hitched
b.components.hitchable={GetHitch=function() return hitched end}
h.components.hitcher={}
p.components.rider={GetMount=function() return riding end}
function p:GetDistanceSqToInst(e) return (e.Transform:GetWorldPosition())^2 end
local pc={IsBusy=no,IsEnabled=yes,IsControllerTargetLocked=yes,GetControllerAttackTarget=function(s) return s.controller_attack_target end}
function pc:GetSceneItemControllerAction(e)
 if e==h then return {target=e,action=ACTIONS.HITCHUP} end
 if e==d then return {target=e,action=ACTIONS.PICKUP} end
end
function pc:DoAction(a)
 if a.action==ACTIONS.HITCHUP then hitched=h end
 if a.action==ACTIONS.PICKUP then items[2]=d end
 return true
end
p.components.playercontroller=pc
p.replica={inventory={GetItems=function() return items end,IsFull=no},combat={GetAttackRangeWithWeapon=function() return 3 end,CanTarget=yes}}
local function widget()
 return {Hide=function(s) s.hidden=true end,Show=function(s) s.hidden=false end,
  AddChild=function(_,c) return c end,Kill=function(s) s.dead=true end,
  SetPosition=none,SetTint=none,ScaleToSize=none,SetClickable=none,MoveToBack=none,
  GetWorldScale=function() return {x=1,y=1} end,GetWorldPosition=function() return {x=0,y=0} end}
end
package.preload['widgets/image']=function() return widget end
package.preload['widgets/widget']=function() return widget end
local s={OnUpdate=none}
p.HUD={controls=widget()}
p.HUD.controls.virtualstick=s
ThePlayer=p
TheWorld={ismastersim=true}
TheSim={FindEntities=function() return live end,GetScreenSize=function() return 800,600 end,
 GetScreenPos=function(_,x,y,z) return 400+x,300+z end,ProjectScreenPos=function() return 2,0,0 end}
local down,up
TheInput={GetHUDEntityAtPoint=none,AddTouchStartHandler=function(_,cb) down=cb;return {Remove=function() down=nil end} end,
 AddTouchEndHandler=function(_,cb) up=cb;return {Remove=function() up=nil end} end}
AXISALIGNMENT_VALUES={{data=1},{data=2}}
Profile={v=1,GetAxisAlignedPlacementIntervals=function(o) return o.v end,SetAxisAlignedPlacementIntervals=function(o,v) o.v=v end}
TUNING={}
local A=dofile("src/core.lua")(p,TheWorld)
dofile("src/range.lua")(A)
dofile("src/route.lua")(A)
local function advance(t) clock=clock+(t or 1);A.step() end
local function rows(id) return A.rows(A.by[id]) end
assert(#A.modules==8)
rows('axis')[2].tap()
assert(Profile.v==2)
local orig=pc.DoAction
A.start('guard')
advance()
for _,target in ipairs({ab,b}) do assert(not pc:DoAction({target=target,action=ACTIONS.ATTACK})) end
A.pause('guard')
assert(pc:DoAction({target=b,action=ACTIONS.ATTACK}))
A.stop('guard');assert(pc.DoAction==orig)
A.start('autorun');advance()
s.touchID=5;s.dirX=1;s.dirY=0;s.length=1;s:OnUpdate()
s.touchID=nil;s.length=0;s:OnUpdate()
assert(s.length==1)
A.pauseAll();s:OnUpdate();assert(s.length==0)
A.pauseAll();advance();assert(s.OnUpdate==none)
riding=b;A.start("hitch");advance()
riding=nil;advance();assert(hitched==h)
advance();assert(A.by.hitch.state=="завершён")
rows('queue')[5].tap()
assert(#A.by.queue.plan==1)
A.start('queue');advance();advance();advance()
assert(A.by.queue.ok==1 and A.by.queue.state=="завершён")
for _,id in ipairs({'fig','bright'}) do rows(id)[1].tap();A.start(id) end
A.start('lock');rows('lock')[2].tap()
down(1,120,100);up(1,120,100);advance(.25)
assert(pc.controller_attack_target==b)
local roots={}
for _,id in ipairs({'fig','bright','lock'}) do
 assert(A.by[id].used>0 and A.by[id].used<=72)
 roots[#roots+1]=A.by[id].root
end
A.pauseAll();advance();assert(roots[1].hidden)
A.shutdown()
for _,r in ipairs(roots) do assert(r.dead) end
assert(not up and not down and Profile.v==1)
print("PASS route + range (8), restoration, touch guards")
