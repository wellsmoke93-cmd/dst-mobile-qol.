-- Run from Sever with texlua tests/store.lua. Test doubles mirror the calls made by the old module.
local function noop() end
local function yes() return true end
local function no() return false end
local function make(name,n)
 local e={prefab=name,IsValid=yes,HasTag=no,replica={inventoryitem={}},components={},n=n}
 e.replica.stackable={StackSize=function() return e.n end,MaxSize=function() return 40 end,CanStackWith=yes}
 return e
end
local sends,replies=0,true
local function box(inst,size)
 inst.replica=inst.replica or {}
 local c={inst=inst,GetNumSlots=function() return size end,slots={},CanTakeItemInSlot=yes,IsOpenedBy=yes}
 inst.replica.container=c
 function c:GetItemInSlot(i) return self.slots[i] end
 function c:MoveItemFromCountOfSlot(slot,dest,count)
  sends=sends+1
  if not replies then return end
  local it=self.slots[slot]
  assert(it and count<=it.n and count>0)
  local target=dest.replica.container
  local free
  for i=1,target:GetNumSlots() do
   local y=target.slots[i]
   if y and y.prefab==it.prefab and y.n+count<=40 then
    y.n=y.n+count;free=nil;break
   elseif not y then free=free or i end
  end
  if free then target.slots[free]=make(it.prefab,count) end
  it.n=it.n-count
  if it.n==0 then self.slots[slot]=nil end
 end
 function c:MoveItemFromAllOfSlot(slot,dest)
  return self:MoveItemFromCountOfSlot(slot,dest,self.slots[slot].n)
 end
 return c
end
local function entity(id,name)
 return {GUID=id,prefab=name,HasTag=no,IsValid=yes,Transform={GetWorldPosition=function() return id,0,1 end}}
end
local p=entity(0,"wilson")
p.HUD={};p.components={playercontroller={}};p.GetDistanceSqToInst=function() return 3 end
local drop
function p:ListenForEvent(name,fn) if name=="dropitem" then drop=fn end end
function p:RemoveEventCallback(name,fn) if name=="dropitem" and fn==drop then drop=nil end end
ThePlayer=p;TheWorld={ismastersim=true}
local c=box(p,6)
p.replica.inventory=c
c.GetActiveItem=noop
local b=entity(1,"treasurechest")
local d=box(b,4)
local e=entity(2,"treasurechest")
local f=box(e,4)
local opened={[b]=true}
c.GetOpenContainers=function() return opened end
local now=0
GetTime=function() return now end
local a=dofile("src/core.lua")(p,TheWorld,{store={reserve="broken"}})
dofile("src/store.lua")(a)
local function advance(n)
 for i=1,n or 1 do now=now+.6;a.step() end
end
local function find(id,label,optional)
 for _,r in ipairs(a.by[id].rows(a.by[id])) do
  if r.text:sub(1,#label)==label then return r end
 end
 if not optional then error("Missing "..label.." in "..id) end
end
local function tap(id,label) assert(find(id,label).tap)() end
local function plan(ok)
 tap("store","Показать план")
 local confirm=find("store","Перенести",true)
 if ok then assert(confirm);confirm.tap() else assert(not confirm) end
end
c.slots[1]=make("log",16)
c.slots[2]=make("gears",5)
c.slots[3]=make("flint",2)
c.slots[4]=make("berries",5)
c.slots[5]=make("cutgrass",14)
a.cfg.pins.cutgrass=true
c.slots[6]=make("twigs",20)
c.slots[6].replica.inventoryitem.IsLockedInSlot=yes
plan(true)
assert(sends==0)
a.pauseAll();advance();assert(sends==0)
a.pauseAll();advance(2)
assert(sends==1 and d.slots[1].n==6 and c.slots[1].n==10 and a.by.store.state=="завершён")
plan(false)
c.slots[1].n=14
d.IsReadOnlyContainer=yes;plan(false);d.IsReadOnlyContainer=no
d.CanTakeItemInSlot=no;plan(false);d.CanTakeItemInSlot=yes
plan(true);c.slots[1]=make("log",14);advance()
assert(sends==1 and a.by.store.state=="ошибка")
plan(true);a.cfg.pins.log=true;advance()
assert(sends==1 and a.by.store.state=="ошибка");a.cfg.pins.log=nil
plan(true);opened={};advance()
assert(sends==1 and a.by.store.state=="ошибка");opened={[b]=true}
plan(true);replies=false;advance(15)
assert(sends==2 and a.by.store.state=="ошибка")
advance(15);replies=true
tap("shelves","Запомнить")
tap("stock","log")
assert(find("stock","Запись").value=="≈ 6 шт.")
tap("stock","Оставлять больше")
assert(a.cfg.store.reserve.log==11)
c.slots[1].n=9
tap("stock","Автозапас из");advance(3)
assert(c.slots[1].n==11 and d.slots[1].n==4 and sends==3)
advance(5);assert(sends==3)
opened={};advance();assert(not a.by.store.enabled)
opened={[b]=true,[e]=true}
tap("shelves","Назначение")
f.slots[1]=make("log",4)
tap("store","Операция");tap("store","Операция")
plan(true);advance(2)
assert(d.slots[1].n==8 and not f.slots[1] and sends==4)
tap("stock","log")
tap("store","Операция")
c.slots[1].n=15;d.slots[1].n=39
for i=2,4 do d.slots[i]=make("rocks",40) end
opened={[b]=true}
plan(true);advance(2);assert(d.slots[1].n==40 and c.slots[1].n==14)
plan(false)
local hostInv={maxslots=5,itemslots={[5]={}},CanTakeItemInSlot=yes,GetNextAvailableSlot=function() return 1 end}
local old=hostInv.GetNextAvailableSlot
p.components.inventory=hostInv
a.start("gearorder");advance()
local gear=make("strawhat",1)
gear.components.equippable={}
assert(hostInv:GetNextAvailableSlot(gear)==4)
a.pause("gearorder");assert(hostInv:GetNextAvailableSlot(gear)==1)
a.stop("gearorder");assert(hostInv.GetNextAvailableSlot==old)
a.host=false;a.start("gearorder");advance();assert(a.by.gearorder.state=="ошибка")
local parcel=make("bundle",1)
parcel.HasTag=function(_,tag) return tag=="canpeek" end
c.slots[2]=parcel
assert(not find("bundles","Сумка").tap)
a.host=true
local inspected=0
ACTIONS={PEEKBUNDLE={}}
BufferedAction=function(player,obj,action)
 assert(player==p and obj==parcel and action==ACTIONS.PEEKBUNDLE)
 return {}
end
p.components.locomotor={PushAction=function() inspected=inspected+1 end}
tap("bundles","Сумка");advance()
assert(inspected==1)
tap("bundles","Сумка");c.slots[2]=nil;advance(3)
assert(inspected==1 and a.by.bundles.state=="ошибка")
local pot=entity(3,"cookpot")
local cauldron=box(pot,4)
opened={[pot]=true}
tap("transfer","Направление")
tap("transfer","Направление")
a.host=false
tap("transfer","berries");advance(2)
assert(cauldron.slots[1].n==1 and c.slots[4].n==4)
tap("transfer","Направление")
tap("transfer","berries");advance(2)
assert(not cauldron.slots[1] and c.slots[4].n==5)
a.start("stacks");advance()
assert(a.by.stacks.state=="ошибка")
a.host=true
local function pile(n)
 local it=make("log",n)
 it.Physics={};it.GetDistanceSqToInst=function() return 1 end
 it.components.inventoryitem={IsHeld=no}
 it.components.stackable={IsFull=no,Put=function(_,b) it.n=it.n+b.n;b.IsValid=no end}
 return it
end
a.start("stacks")
local aa,bb=pile(6),pile(7)
drop(p,{item=aa});drop(p,{item=bb})
advance(4);assert(aa.n==13 and not bb:IsValid() and a.by.stacks.merges==1)
local full=pile(35)
drop(p,{item=full});advance(3);assert(aa.n==13 and full.n==35)
a.shutdown()
assert(not drop)
print("store: checks passed, transfers="..sends..", inspections="..inspected)
