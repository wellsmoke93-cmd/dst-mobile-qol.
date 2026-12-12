-- Pure and mocked gameplay tests for the pinned R40 module.
local clock=0;GetTime=function() return clock end
local function actor(n,x,z)
 local a={prefab=n,GUID=math.floor((x or 0)*1000+(z or 0)*100+100),replica={},components={},Transform={GetWorldPosition=function() return x or 0,0,z or 0 end}}
 function a:IsValid() return true end
 function a:HasTag() return false end
 return a
end
local function item(n,num,max)
 local e=actor(n);e.num=num or 1;e.max=max or 40
 e.replica.stackable={StackSize=function() return e.num end,MaxSize=function() return e.max end,CanStackWith=function(_,v) return e.prefab==v.prefab end}
 e.replica.inventoryitem={IsLockedInSlot=function() return false end}
 return e
end
local cooking={ingredients={meat=true,carrot=true,berries=true},recipes={cookpot={meatballs={}}}}
package.preload.cooking=function() return cooking end
local make=assert(loadfile(arg[1]))()
local core=make("test")
for n,k in pairs({log="wood",rocks="stone",cutgrass="plants",silk="monster",gears="craft",nightmarefuel="magic",carrot_seeds="seed",meat="raw",meatballs="meal",turf_road="decor"}) do assert(core.category(item(n))==k,n) end
assert(core.matches("cold","seed","cold") and not core.matches("auto","raw","box") and not core.matches("raw","seed","salt"))
assert(core.allowance(item("log",30),30,true)==20)
assert(core.allowance(item("meatballs",5),5,true)==2)
assert(core.allowance(item("chester_eyebone"),1,false)==0)
assert(core.allowance(item("unknown_item"),1,true)==0)
assert(core.allowance(item("unknown_item"),1,false)==1)
local f={{kind="cold",role="cold",counts={seed=4}},{kind="cold",role="cold",counts={raw=3}},{kind="cold",role="cold",counts={meal=3}}}
core.assign(f);local seen={};for _,r in ipairs(f) do seen[r.role]=true end
assert(seen.raw and seen.meal and seen.seed)
print("PASS warehouse category, food/seed routing, reserves and refrigerator roles")

local widgets={}
local function widget()
 local w={shown=true,inst={IsValid=function() return true end}}
 local noop=function() end
 for _,k in ipairs({"SetPosition","SetScale","SetScaleMode","SetHAnchor","SetVAnchor","SetColour","SetClickable","SetSize","SetRegionSize","SetHAlign","ResetRegionSize","SetTint","ScaleToSize","ForceImageSize"}) do w[k]=noop end
 function w:Show() self.shown=true end
 function w:Hide() self.shown=false end
 function w:Kill() self.inst.IsValid=function() return false end end
 function w:AddChild(v) return v end
 function w:SetString(v) self.str=v end
 function w:GetRegionSize() return 0,0 end
 function w:SetOnClick(fn) self.onclick=fn end
 return w
end
package.preload["widgets/widget"]=function() return widget end
package.preload["widgets/text"]=function() return function(_,_,s) local w=widget();w.str=s;return w end end
package.preload["widgets/image"]=function() return widget end
package.preload["widgets/imagebutton"]=function() return function() local w=widget();w.image=widget();widgets[#widgets+1]=w;return w end end
package.preload["screens/redux/popupdialog"]=function() return function(title,body,buttons,spacing) assert(#buttons<2 or type(spacing)=="number" and spacing>=190,"overlapping dialog buttons");return {title=title,body=body,buttons=buttons} end end
local p=actor("wilson",0,0);ThePlayer=p;p.userid="host";p.HUD=widget();TheWorld=actor("world")
local px,pz=0,0;p.Transform.GetWorldPosition=function() return px,0,pz end
function p:GetDistanceSqToInst(e) local x,y,z=e.Transform:GetWorldPosition();return (x-px)^2+(z-pz)^2 end
function p:GetBufferedAction() end
function p:DoPeriodicTask(_,fn) local t={fn=fn};function t:Cancel() self.cancelled=true end;return t end
TheFrontEnd={screen=p.HUD,GetActiveScreen=function(self) return self.screen end,PushScreen=function(self,s) self.screen=s end,PopScreen=function(self) self.screen=p.HUD end}
ANCHOR_LEFT=1;ANCHOR_BOTTOM=2;ANCHOR_MIDDLE=3;SCALEMODE_PROPORTIONAL=1;CHATFONT="font"
STRINGS={NAMES={}}
ACTIONS={RUMMAGE={}}
local containers={}
local function makecontainer(e,slots,isInv)
 local c={slots={},opened=isInv,limit=slots,inst=e}
 function c:GetNumSlots() return self.limit end
 function c:GetItems() return self.opened and self.slots or {} end
 function c:GetItemInSlot(n) return self.opened and self.slots[n] or nil end
 function c:CanTakeItemInSlot(v,slot) return self.opened and (e.prefab~="icebox" or core.matches("cold",core.category(v),"cold")) end
 function c:IsBusy() return false end
 function c:IsOpenedBy(who) return who==p and self.opened end
 function c:IsReadOnlyContainer() return false end
 function c:CanBeOpened() return true end
 function c:MoveItemFromCountOfSlot(slot,dest,count)
  assert(self.opened,"source closed")
  local v=assert(self.slots[slot])
  local t=dest==p and p.replica.inventory or dest.replica.container
  assert(t.opened,"target closed")
  local left=math.min(v.num,count)
  for j=1,t.limit do
   local d=t.slots[j]
   if d and d.prefab==v.prefab and t:CanTakeItemInSlot(v,j) then local n=math.min(left,d.max-d.num);d.num=d.num+n;v.num=v.num-n;left=left-n end
  end
  for j=1,t.limit do
   if left>0 and not t.slots[j] and t:CanTakeItemInSlot(v,j) then local n=math.min(left,v.max);t.slots[j]=item(v.prefab,n,v.max);v.num=v.num-n;left=left-n end
  end
  if v.num==0 then self.slots[slot]=nil end
 end
 return c
end
local inv=makecontainer(p,15,true);p.replica.inventory=inv
function inv:GetOverflowContainer() end
function inv:GetActiveItem() end
function inv:IsHeavyLifting() return false end
function inv:GetOpenContainers() local t={};for _,e in ipairs(containers) do if e.replica.container.opened then t[e]=true end end;return t end
local function chest(n,x,z)
 local e=actor(n,x,z);e.replica.container=makecontainer(e,9,false);containers[#containers+1]=e;return e.replica.container
end
local wood=chest("treasurechest",2,0);wood.slots[1]=item("log",8);wood.slots[2]=item("log",8);wood.slots[3]=item("rocks",2)
local stone=chest("treasurechest",4,0);stone.slots[1]=item("rocks",8);stone.slots[2]=item("rocks",8);stone.slots[3]=item("log",2)
local cold=chest("icebox",5,0)
inv.slots[1]=item("log",15);inv.slots[2]=item("carrot_seeds",8);inv.slots[3]=item("meat",4);inv.slots[4]=item("meatballs",5);inv.slots[5]=item("chester_eyebone",1)
local pc={ismastersim=true,IsEnabled=function() return true end,IsBusy=function() return false end,IsDoingOrWorking=function() return false end}
function pc:GetSceneItemControllerAction(e) return {action=ACTIONS.RUMMAGE,target=e} end
function pc:DoAction(a) for _,e in ipairs(containers) do e.replica.container.opened=false end;a.target.replica.container.opened=true end
p.components.playercontroller=pc
local saved={};TheNet={GetSessionIdentifier=function() return "test_world" end}
TheSim={FindEntities=function(_,x,y,z,r,must) local out={};if must then return out end;for _,e in ipairs(containers) do local a,b,c=e.Transform:GetWorldPosition();if (a-x)^2+(c-z)^2<=r*r then out[#out+1]=e end end;return out end,
GetPersistentString=function(_,key,cb) cb(saved[key]~=nil,saved[key]) end,
SetPersistentString=function(_,key,value,_,cb) saved[key]=value;if cb then cb(true) end end}
local function count(c,n) local a=0;for _,e in pairs(c.slots) do if e.prefab==n then a=a+e.num end end;return a end
local function click(label)
 for _,b in ipairs(TheFrontEnd.screen.buttons or {}) do if b.text==label then b.cb();return end end
 error("missing button "..label)
end
local function tick(n) for _=1,n do clock=clock+.18;local s=p._mqstore;if s and s.task and not s.task.cancelled then s.task.fn() end end end
make(true);MQ202_STORE_RUN();click("Подтвердить")
print("PASS R42 first-run primary button and nonoverlapping dialog spacing")
assert(p._mqstore.active)
tick(800)
local s=p._mqstore;assert(not s.active,s.last)
assert(count(wood,"rocks")==0 and count(stone,"log")==0,s.last)
assert(count(wood,"log")==23 and count(stone,"rocks")==18,s.last)
assert(count(cold,"carrot_seeds")==8 and count(cold,"meat")==4 and count(cold,"meatballs")==2,s.last)
assert(count(inv,"log")==10 and count(inv,"meatballs")==3 and count(inv,"chester_eyebone")==1,s.last)
assert(next(saved))
print("PASS warehouse initial scan, deposit, cross-container sorting and preservation of personal stock")
-- Enable auto-return and simulate another trip.
MQ200_STORE();click("Настройки");click("Авто вкл.")
inv.slots[6]=item("rocks",20);px=30;tick(15);px=0;tick(300)
assert(count(inv,"rocks")==5 and count(stone,"rocks")==33,s.last)
assert(not s.active,s.last)
print("PASS automatic return deposit and replenishing existing stacks")
-- A full cold container leaves food in inventory; no dropping or wrong storage.
for j=1,9 do cold.slots[j]=item("meat",40) end
inv.slots[7]=item("carrot_seeds",12);px=30;tick(15);px=0;tick(300)
assert(count(inv,"carrot_seeds")==12,s.last)
assert(count(wood,"carrot_seeds")==0 and count(stone,"carrot_seeds")==0)
print("PASS full refrigerator leaves seeds in inventory")
-- Re-sort with a full personal stack of the same prefab, so the newly staged
-- materials necessarily enter a different slot. R40 took from slot 1 instead.
local personal=item("log",10,10);inv.slots[1]=personal
stone.slots[8]=item("log",2)
MQ200_STORE();click("Пересортировать");tick(800)
assert(not s.active,s.last)
assert(inv.slots[1]==personal and personal.num==10,"personal stack was modified")
assert(count(stone,"log")==0 and count(wood,"log")==25,s.last)
print("PASS R41 personal stack identity and quantity preserved")
-- Confirm timeout does not retry the same transfer.
local oldMove=inv.MoveItemFromCountOfSlot;local tries=0
inv.MoveItemFromCountOfSlot=function() tries=tries+1 end
inv.slots[6]=item("rocks",30)
px=30;tick(15);px=0;tick(300)
assert(tries==1 and not s.active and count(inv,"rocks")==30,s.last)
inv.MoveItemFromCountOfSlot=oldMove
print("PASS R41 failed acknowledgement stops without repeated transfer")
-- Check classifications and conservative capacity on a container without stacking.
assert(core.category(item("healingsalve"))=="craft")
assert(core.allowance(item("healingsalve",8),8,true)==4)
local noStack={GetNumSlots=function() return 2 end,CanTakeItemInSlot=function() return true end,GetItemInSlot=function() end,AcceptsStacks=function() return false end}
assert(core.capacity(noStack,item("rocks",30))==2)
print("PASS R41 capacity and medical reserve")
-- Reload profile, then disable.
make(true);assert(#p._mqstore.records==3 and p._mqstore.auto)
make(false);assert(not p._mqstore)
print("PASS warehouse persistence and disable")
