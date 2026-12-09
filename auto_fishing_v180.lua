-- Standalone DST local QoL v1.8.0: fishing
local p=ThePlayer
local function say(s) Networking_SystemMessage('[FISHING] '..s) end
if not p or not p.HUD then say('Use Local console in world');return end
local all=p._mqsolo or {};p._mqsolo=all
local old=all.fishing
if old and old.task then old.task:Cancel();all.fishing=nil;say('OFF');return end
local legacy=p._mq8
if legacy and legacy.toggle and legacy.enabled and legacy.enabled.fishing then legacy.toggle('fishing',false) end
local Q={next=0};all.fishing=Q
local function stop(s)
 if Q.task then Q.task:Cancel();Q.task=nil end
 if all.fishing==Q then all.fishing=nil end
 say(s or 'OFF')
end
local function setstatus(s)
 if Q.status~=s then Q.status=s;say(s) end
end
local function editing() return rawget(_G,'MW_BP_SCREEN')~=nil end
local function foreground()
 return all.fishing and all.fishing.task or all.forest and all.forest.task or (p._mq8 and p._mq8.job)
end
local function inv() return p.replica.inventory end
local function items()
 local out,seen={},{};local i=inv()
 local function scan(a)
  for _,e in pairs(a or {}) do if e and e:IsValid() and not seen[e] then seen[e]=true;out[#out+1]=e end end
 end
 if i then scan(i:GetItems());local b=i:GetOverflowContainer();if b then scan(b:GetItems()) end end
 return out
end
local function stack(e)
 if not e or not e:IsValid() then return 0 end
 local c=e.replica.stackable;return c and c:StackSize() or 1
end
local function count(n)
 local c=0;for _,e in ipairs(items()) do if e.prefab==n then c=c+stack(e) end end;return c
end
local function find(n)
 for _,e in ipairs(items()) do if e.prefab==n then return e end end
end
local function owns(e)
 if not e or not e:IsValid() then return false end
 for _,i in ipairs(items()) do if i==e then return true end end
 return false
end
local function uses(e)
 if not e or not e:IsValid() then return -1 end
 local a=e.components and e.components.finiteuses
 if a then return a:GetPercent()*100 end
 local r=e.replica.inventoryitem;local c=r and r.classified
 local x=c and c.percentused and c.percentused:value()
 return x and x<=100 and x or -1
end
local function fresh(e)
 local a=e.components and e.components.perishable
 if a then return a:GetPercent() end
 local r=e.replica.inventoryitem;local c=r and r.classified
 local x=c and c.perish and c.perish:value()
 if x==nil then return nil end
 return x==63 and 1 or x/62
end
local function near(radius,tags,fn,x,z)
 if not x then local a,b,c=p.Transform:GetWorldPosition();x,z=a,c end
 local best,d
 for _,e in ipairs(TheSim:FindEntities(x,0,z,radius,tags,{'INLIMBO','burning','smolder','NOCLICK'})) do
  if e:IsValid() and fn(e) then local d0=p:GetDistanceSqToInst(e);if not d or d0<d then best,d=e,d0 end end
 end
 return best
end
local function hand(i) return i:GetEquippedItem(EQUIPSLOTS.HANDS) end
local function moving(pc)
 return p:HasTag('moving') or pc.directwalking
end
local function otherfarm()
 local f=p._mq7;return f and ((f.farmmode or 0)>0 or f.tilling)
end
local function controls()
 local pc=p.components.playercontroller;local i=inv()
 if not pc or not i or not pc:IsEnabled() or editing() or TheFrontEnd:GetActiveScreen()~=p.HUD
  or p:HasTag('playerghost') or i:IsHeavyLifting() or pc.placer or pc.deployplacer then return end
 local r=p.replica.rider;if r and r:IsRiding() then return end
 return pc,i
end
local function danger()
 local c=p.replica.combat;if c and c:GetTarget() then return true end
 local h=p.replica.health;return h and h:IsDead()
end
local function idle(pc,i)
 return not pc:IsBusy() and not pc:IsDoingOrWorking() and not moving(pc)
  and not p:GetBufferedAction() and not i:GetActiveItem()
end
local function useaction(pc,item,target,kind)
 if not item or not item:IsValid() or not target or not target:IsValid() then return false end
 local a=pc:GetItemUseAction(item,target)
 if not a or a.action~=kind or a.target~=target then
  local picker=p.components.playeractionpicker
  if not picker then return false end
  a=nil
  for _,right in ipairs({true,false}) do
   for _,act in ipairs(picker:GetUseItemActions(target,item,right) or {}) do
    if act.action==kind and act.target==target then a=act;break end
   end
   if a then break end
  end
 end
 if not a then return false end
 if pc.ismastersim then
  local i=p.components.inventory
  if not i or not i.ControllerUseItemOnSceneFromInvTile then return false end
  i:ControllerUseItemOnSceneFromInvTile(item,target,kind.code,kind.mod_name)
 elseif RPC.ControllerUseItemOnSceneFromInvTile then
  SendRPCToServer(RPC.ControllerUseItemOnSceneFromInvTile,kind.code,item,target,kind.mod_name)
 else return false end
 return true
end
local function buttonaction(pc,e,kind)
 if not e or not e:IsValid() then return false end
 local a=pc:GetActionButtonAction(e)
 if not a or a.action~=kind or a.target~=e then return false end
 if pc.ismastersim then pc.locomotor:PushAction(a,true)
 elseif not pc.locomotor then
  if a.action.pre_action_cb then a.action.pre_action_cb(a) end
  pc:RemoteActionButton(a,true)
 elseif pc:CanLocomote() then
  a.preview_cb=function() pc:RemoteActionButton(a,true) end;pc.locomotor:PreviewAction(a,true)
 else return false end
 return true
end
local function consume(e)
 local n=e.prefab;local c=count(n);local u=uses(e)
 return function() return count(n)<c or (u>=0 and uses(e)>=0 and uses(e)<u) end
end
local function equip(i,e)
 if e and e:IsValid() then i:EquipActionItem(e);Q.next=GetTime()+.7;return true end
 return false
end
local function needtool(i,tag)
 local h=hand(i);if h and h:HasTag(tag) then return true end
 for _,e in ipairs(items()) do if e:HasTag(tag) then equip(i,e);return false end end
 return nil
end

local function awaiting(label,check,after,timeout)
 Q.pending={label=label,check=check,after=after,deadline=GetTime()+(timeout or 7)}
 Q.next=GetTime()+.15
end
local function pending()
 local a=Q.pending;if not a then return false end
 if a.check() then Q.pending=nil;if a.after then a.after() end;Q.next=GetTime()+.2
 elseif GetTime()>=a.deadline then stop(a.label..' not confirmed; stopped') end
 return true
end

-- Native pond fishing, not ocean fishing. Leave the other foreground task paused.
local ponds={pond=true,pond_mos=true,pond_cave=true}
local fishitems={pondfish=true,pondeel=true,fish=true,eel=true}
local function reel(pc,rod,target)
 -- Normal scene action; checked against the client's picker.
 return useaction(pc,rod,target,ACTIONS.REEL)
end
local function step(pc,i)
 if otherfarm() or danger() then return end
 local rod=hand(i)
 if not rod or not rod.replica.fishingrod then
  if not idle(pc,i) then return end
  if TheWorld.state.isnight and not TheWorld:HasTag('cave') then setstatus('Paused: night');return end
  local r=find('fishingrod');if not r then stop('Need pond fishing rod');return end
  equip(i,r);return
 end
 local r=rod.replica.fishingrod;local target=r:GetTarget()
 if target and target:IsValid() then
  Q.wasfishing=true;Q.pond=target
  if r:HasCaughtFish() then Q.collect=true;Q.collectuntil=GetTime()+9;setstatus('Collecting catch');return end
  if moving(pc) or i:GetActiveItem() then return end
  local biting=p:HasTag('nibble') or (p.AnimState and (p.AnimState:IsCurrentAnimation('bite_light_pre') or p.AnimState:IsCurrentAnimation('bite_light_loop')))
  if r:HasHookedFish() or biting then
   local hooked=r:HasHookedFish()
   if hooked then Q.collect=true;Q.collectuntil=GetTime()+9 end
   if GetTime()>=(Q.reelnext or 0) then
    if reel(pc,rod,target) then Q.reelnext=GetTime()+.35;setstatus(hooked and 'Reeling' or 'Hooking') end
   end
  else setstatus('Waiting for bite') end
  return
 end
 if not idle(pc,i) then return end
 if i:IsFull() then stop('Inventory full');return end
 if Q.collect then
  local e=near(3,nil,function(v) return fishitems[v.prefab] and v.entity:IsVisible() and v:HasTag('_inventoryitem') end)
  if e then
   local n=e.prefab;local c=count(n)
   if buttonaction(pc,e,ACTIONS.PICKUP) then
    awaiting('Fish pickup',function() return count(n)>c or not e:IsValid() end,function() Q.collect=nil;Q.caught=(Q.caught or 0)+1;setstatus('Caught '..Q.caught) end,6)
    return
   end
  end
  if GetTime()<(Q.collectuntil or 0) then return end
  stop('Catch not found; check ground');return
 end
 if TheWorld.state.isnight and not TheWorld:HasTag('cave') then setstatus('Paused: night');return end
 local pond=Q.pond or near(5,{'fishable'},function(e) return ponds[e.prefab] end)
 if not pond or not pond:IsValid() or not pond:HasTag('fishable') or p:GetDistanceSqToInst(pond)>36 then stop('Stand near fishable pond');return end
 Q.pond=pond
 if useaction(pc,rod,pond,ACTIONS.FISH) then
  awaiting('Cast',function() return rod:IsValid() and r:GetTarget()==pond end,nil,8);setstatus('Casting')
 else stop('Fishing action unavailable') end
end
Q.task=p:DoPeriodicTask(0.1,function()
 local ok,err=pcall(function()
  if all.fishing~=Q or not p:IsValid() then stop();return end
  if GetTime()<Q.next then return end
  local pc,i=controls();if not pc then return end
  if pending() then return end
  if all.heal and all.heal.pending then return end
  step(pc,i)
 end)
 if not ok then stop('Error: '..tostring(err)) end
end,0)
say('ON - run same command to turn off')
