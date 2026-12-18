local now,count=0,0
GetTime=function() return now end
local function yes() return true end
local function no() return false end
local function entity(k)
 return {prefab=k,IsValid=yes,IsInLimbo=no,Transform={GetWorldPosition=function() return 0,0,0 end},components={}}
end
local hand,slots,near=nil,{},{}
local inv={GetItems=function() return slots end,GetEquippedItem=function() return hand end,UseItemFromInvTile=function() count=count+1 end}
local p=entity('wanda')
p.HUD={} p.replica={inventory=inv}
p.components.playercontroller={DoAction=yes}
p.GetDistanceSqToInst=function() return 100 end
p.components.locomotor={PushAction=function() count=count+1 end}
p.PushBufferedAction=p.components.locomotor.PushAction
TheSim={FindEntities=function() return near end}
local pad=entity('pad')
local world={ismastersim=true,Map={IsPassableAtPoint=yes},components={winonateleportpadmanager={GetAllWinonaTeleportPads=function() return {[pad]=true} end}}}
ThePlayer=p TheWorld=world
EQUIPSLOTS={HANDS=1} ACTIONS={PICKUP={},BLINK={},REMOTE_TELEPORT={}}
Vector3=yes BufferedAction=yes
local A=dofile('src/core.lua')(p,world)
dofile('src/heroes.lua')(A)
local function step() now=now+3 A.step() end
local function activate(id,index)
 local m=A.by[id]
 local r=A.rows(m)
 if index then assert(r[index].tap)() end
 assert(A.start(id)) step()
 assert(m.state~="ошибка",m.reason)
end
for _,k in ipairs({"heal","warp"}) do
 slots[1]=entity("pocketwatch_"..k) slots[1].HasTag=yes
 activate("watch"..k,1)
end
assert(count==2)
A.cfg.pins.pocketwatch_warp=true
assert(not A.rows(A.by.watchwarp)[1].tap)
hand=entity("orangestaff") hand.components.blinkstaff={}
activate("blink",2)
p.prefab="winona"
hand=entity("winona_telebrella") hand.components.remoteteleporter={}
activate("telebrella",2)
assert(count==4)
p.prefab="wx78"
local drone=entity("wx78_drone_scout_globalicon")
near={drone,entity("wx78_backupbody")}
activate("drones")
assert(#A.rows(A.by.bodies)==2)
near={} step() assert(A.logs[1]:find("Метки"))
A.stop("drones")
p.prefab="wurt"
local m=entity("merm")
near={m} step()
m.components.talker={IsTalking=yes,ShutUp=function() count=count+1 end}
p.components.leader={followers={[m]=true}}
activate("hush") A.stop("hush") assert(count==5)
m.components.follower={GetLeader=function() end}
m.components.homeseeker={home=entity("home")}
m.GetDistanceSqToInst=function() return 400 end
m.Physics={Teleport=function() count=count+1 end}
activate("homeward",1) assert(count==6)
activate("robotguard")
local pc=p.components.playercontroller
local a={action=ACTIONS.PICKUP,target=entity("winona_storage_robot")}
assert(not pc:DoAction(a)) A.pauseAll() assert(pc:DoAction(a))
A.pauseAll() A.stop("robotguard") assert(pc.DoAction==yes)
A.host=false
assert(not A.rows(A.by.homeward)[1].tap and not A.rows(A.by.blink)[1].tap)
A.shutdown()
print("heroes: nine panels, protected watches, guest limits, pause and cleanup OK")
