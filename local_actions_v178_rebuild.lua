-- Rebuild for QoL 1.7.8. No dependency on previous automation modules.
-- Each menu entry owns its own task; no admin or remote console calls.
return function(key,on)
 local p=assert(ThePlayer,"Enter world first")
 local modes={speed=true,fishing=true,heal=true,forest=true}
 assert(modes[key],"Unknown automation")
 local R=p._mq178r or {};p._mq178r=R
 local function msg(s) Networking_SystemMessage("AUTO "..key:upper()..": "..s) end
 local old=R[key]
 if old and old.task then old.task:Cancel() end
 R[key]=nil
 if not on then msg("OFF");return end
 local S={next=0};R[key]=S
 local function stop(s)
  if S.task then S.task:Cancel();S.task=nil end
  if R[key]==S then R[key]=nil end
  msg(s or "OFF")
 end
 local function status(s)
  if S.status~=s then S.status=s;msg(s) end
 end
 local function inventory() return p.replica.inventory end
 local function hands(i) return i:GetEquippedItem(EQUIPSLOTS.HANDS) end
 local function each(i,fn)
  for _,e in pairs(i:GetItems() or {}) do if e:IsValid() then fn(e) end end
  local bag=i:GetOverflowContainer()
  if bag then for _,e in pairs(bag:GetItems() or {}) do if e:IsValid() then fn(e) end end end
 end
 local function find(i,fn)
  local best
  each(i,function(e) if not best and fn(e) then best=e end end)
  return best
 end
 local function delay(t) S.next=GetTime()+t end
 local function moving(pc)
  return pc.directwalking==true or p:HasTag("moving") or (p.sg and p.sg:HasStateTag("moving"))
 end
 local function idle(pc)
  return not pc:IsBusy() and not pc:IsDoingOrWorking() and not moving(pc) and not p:GetBufferedAction()
 end
 local function farm()
  local f=p._mq7;return f and (f.tilling or (f.farmmode or 0)>0)
 end
 local function combat()
  local c=p.replica.combat;return c and c:GetTarget()~=nil
 end
 local function active(k)
  return R[k] and R[k].task~=nil
 end
 local function equip(i,e)
  if e and e:IsValid() then i:EquipActionItem(e);delay(.8);return true end
 end
 local function visible(e)
  return e and e:IsValid() and e.entity:IsVisible() and not e:HasTag("INLIMBO")
 end
 local function scan(x,z,r,filter)
  local result={}
  for _,e in ipairs(TheSim:FindEntities(x,0,z,r,nil,{"INLIMBO","NOCLICK","DECOR","FX","burning","smolder","player"})) do
   if visible(e) and filter(e) then result[#result+1]=e end
  end
  table.sort(result,function(a,b) return p:GetDistanceSqToInst(a)<p:GetDistanceSqToInst(b) end)
  return result
 end
 -- Same player action-button path as the established AUTO GATHER.
 local function actionbutton(pc,target,kind)
  local a=pc:GetActionButtonAction(target)
  if not a or a.target~=target or a.action~=kind then return false end
  if pc.ismastersim then pc.locomotor:PushAction(a,true)
  elseif not pc.locomotor then
   if a.action.pre_action_cb then a.action.pre_action_cb(a) end
   pc:RemoteActionButton(a,true)
  elseif pc:CanLocomote() then
   a.preview_cb=function() pc:RemoteActionButton(a,true) end
   pc.locomotor:PreviewAction(a,true)
  else return false end
  return true
 end
 -- Mouse action path: fishing is an action of the equipped rod on a pond,
 -- not an inventory tile action. Use the actual left/right action offered.
 local function scene(pc,target,kind)
  if not visible(target) then return false end
  local picker=p.components.playeractionpicker
  if not picker then return false end
  local left,right=picker:DoGetMouseActions(target:GetPosition(),target)
  local a,rc
  if left and left.action==kind and left.target==target then a=left
  elseif right and right.action==kind and right.target==target then a=right;rc=true
  else return false end
  if pc.ismastersim then pc:DoAction(a);return true end
  local x,y,z=target.Transform:GetWorldPosition()
  if rc and RPC.RightClick then
   SendRPCToServer(RPC.RightClick,kind.code,x,z,target,nil,true,0,nil,kind.mod_name,nil,false)
  elseif not rc and RPC.LeftClick then
   SendRPCToServer(RPC.LeftClick,kind.code,x,z,target,true,0,nil,kind.mod_name,nil,false)
  else return false end
  return true
 end
 local function total(i,n)
  local sum=0
  each(i,function(e)
   if e.prefab==n then local st=e.replica.stackable;sum=sum+(st and st:StackSize() or 1) end
  end)
  return sum
 end
 local function waitfor(label,check,done,seconds)
  S.wait={label=label,check=check,done=done,untiltime=GetTime()+(seconds or 6)}
  delay(.2)
 end
 local function night()
  return TheWorld.state.isnight and not TheWorld:HasTag("cave")
 end
 local step
 if key=="speed" then
  local light={torch=true,lantern=true,lighter=true,nightstick=true,pumpkin_lantern=true,thurible=true}
  local function speeditem(e) return e and (e.prefab=="cane" or e.prefab=="orangestaff") end
  step=function(pc,i)
   if active("fishing") or active("forest") or farm() or combat() or pc:IsBusy() or pc:IsDoingOrWorking() then return end
   local act=p:GetBufferedAction()
   if act and act.action~=ACTIONS.WALKTO then return end
   local h=hands(i)
   if moving(pc) then
    S.still=nil
    if S.chosen and h~=S.chosen then
     if GetTime()<=(S.equiptime or 0) then return end
     S.chosen=nil;S.old=nil;S.manual=true
    end
    if S.manual or speeditem(h) or (h and (light[h.prefab] or h:HasTag("light"))) or night() then return end
    local e=find(i,function(v) return v.prefab=="orangestaff" end) or find(i,speeditem)
    if e then S.old=h;S.chosen=e;S.equiptime=GetTime()+1.5;equip(i,e) end
   else
    S.still=S.still or GetTime()
    if GetTime()-S.still<.7 then return end
    S.manual=nil
    if S.chosen and h==S.chosen and S.old and S.old:IsValid() and find(i,function(e) return e==S.old end) then equip(i,S.old) end
    S.chosen=nil;S.old=nil
   end
  end
 elseif key=="fishing" then
  local ponds={pond=true,pond_mos=true,pond_cave=true}
  local catches={pondfish=true,pondeel=true,fish=true,eel=true}
  step=function(pc,i)
   if farm() or combat() then return end
   local h=hands(i)
   local rod=h and h.replica.fishingrod
   local target=rod and rod:GetTarget()
   if target and target:IsValid() then
    S.pond=target
    if rod:HasCaughtFish() then S.collect=GetTime()+9;return end
    if pc:IsBusy() then return end
    local hooked=rod:HasHookedFish()
    local nibble=p:HasTag("nibble") or (p.sg and p.sg:HasStateTag("nibble")) or (p.AnimState and (p.AnimState:IsCurrentAnimation("bite_light_pre") or p.AnimState:IsCurrentAnimation("bite_light_loop")))
    if hooked or nibble then
     if scene(pc,target,ACTIONS.REEL) then
      if hooked then S.collect=GetTime()+9;status("Reeling") else status("Hooking") end
      delay(.3)
     end
    else status("Waiting for bite") end
    return
   end
   if not idle(pc) then return end
   if i:IsFull() then stop("Inventory full");return end
   local x,y,z=p.Transform:GetWorldPosition()
   if S.collect then
    for _,e in ipairs(scan(x,z,3,function(v) return catches[v.prefab] end)) do
     local n=e.prefab;local before=total(i,n)
     if actionbutton(pc,e,ACTIONS.PICKUP) then
      waitfor("Pick up fish",function() return total(i,n)>before end,function() S.collect=nil;S.caught=(S.caught or 0)+1;status("Caught "..S.caught) end,7)
      return
     end
    end
    if GetTime()<S.collect then return end
    stop("Catch not collected; check ground");return
   end
   if night() then status("Paused at night");return end
   if not rod then
    local e=find(i,function(v) return v.prefab=="fishingrod" end)
    if not e then stop("Need pond fishing rod");return end
    equip(i,e);return
   end
   if not S.pond then
    S.pond=scan(x,z,5,function(v) return ponds[v.prefab] and v:HasTag("fishable") end)[1]
   end
   local pond=S.pond
   if not visible(pond) or not pond:HasTag("fishable") or p:GetDistanceSqToInst(pond)>36 then stop("Stand beside a fishable pond");return end
   if scene(pc,pond,ACTIONS.FISH) then
    S.fail=0;waitfor("Cast",function() return h:IsValid() and rod:GetTarget()==pond end,nil,9);status("Casting")
   else
    S.fail=(S.fail or 0)+1;delay(.75)
    if S.fail>=4 then stop("Cast action not available") end
   end
  end
 elseif key=="forest" then
  local function tree(e)
   local n=e.prefab or ""
   return (n:match("^evergreen") or n:match("^deciduoustree") or n:match("^twiggy") or n:match("^moon_tree") or n:match("^palmtree") or n:match("^marsh_tree") or e:HasTag("tree"))
    and not e:HasTag("leif") and not e:HasTag("monster") and not e:HasTag("burnt")
  end
  local function kind(e)
   if not visible(e) or not tree(e) then return nil end
   if e:HasTag("stump") and e:HasTag("DIG_workable") then return ACTIONS.DIG,"DIG_tool" end
   if not e:HasTag("stump") and e:HasTag("CHOP_workable") then return ACTIONS.CHOP,"CHOP_tool" end
  end
  step=function(pc,i)
   if active("fishing") or farm() or combat() or not idle(pc) then return end
   if night() then status("Paused at night");return end
   local x,y,z=p.Transform:GetWorldPosition()
   if not S.x then S.x,S.z=x,z;S.skip={};S.cleared=0 end
   if (x-S.x)^2+(z-S.z)^2>100 then stop("Left work area");return end
   local e=S.target
   if e and not e:IsValid() then S.cleared=S.cleared+1;S.target=nil;e=nil end
   if e and not kind(e) then S.skip[e.GUID]=true;S.target=nil;e=nil end
   if not e then
    e=scan(S.x,S.z,6,function(v) return kind(v) and not S.skip[v.GUID] end)[1]
    if not e then stop("Done: "..S.cleared.." cleared");return end
    S.target=e;S.hits=0;S.fails=0;S.lastkind=nil
   end
   local a,tag=kind(e)
   if a~=S.lastkind then S.hits=0;S.fails=0;S.lastkind=a end
   local h=hands(i)
   if not h or not h:HasTag(tag) then
    local tool=find(i,function(v) return v:HasTag(tag) end)
    if not tool then stop(a==ACTIONS.DIG and "Need shovel" or "Need axe");return end
    equip(i,tool);return
   end
   if S.hits>=45 or S.fails>=4 then S.skip[e.GUID]=true;S.target=nil;status("Skipped blocked tree");return end
   if actionbutton(pc,e,a) or scene(pc,e,a) then
    S.hits=S.hits+1;S.fails=0;delay(.8)
    status(a==ACTIONS.DIG and "Digging stump" or "Chopping tree")
    if a==ACTIONS.DIG then waitfor("Dig",function() return not e:IsValid() or not e:HasTag("DIG_workable") end,nil,9) end
   else S.fails=S.fails+1;delay(.6) end
  end
 elseif key=="heal" then
  -- Conservative food whitelist. Recipe values from the game, not a server query.
  local food={potato_cooked=TUNING.HEALING_MED,tomato_cooked=TUNING.HEALING_MED}
  local allow={dragonpie=true,perogies=true,fishsticks=true,waffles=true,trailmix=true,mashedpotatoes=true,honeyham=true,honeynuggets=true,butterflymuffin=true,fruitmedley=true,asparagussoup=true,fishtacos=true,frogglebunwich=true}
  for _,recipes in pairs(require("cooking").recipes or {}) do
   for n,r in pairs(recipes) do if allow[n] and type(r.health)=="number" and r.health>0 then food[n]=r.health end end
  end
  local function fresh(e)
   local a=e.components and e.components.perishable
   if a then return a:GetPercent()>.52 end
   local c=e.replica.inventoryitem and e.replica.inventoryitem.classified
   if not c or not c.perish then return false end
   local n=c.perish:value();return n==63 or n/62>.52
  end
  if p.prefab=="wormwood" or p.prefab=="warly" then stop("Special healing/diet not supported");return end
  step=function(pc,i)
   if not idle(pc) or farm() then return end
   local h=hands(i);local rod=h and h.replica.fishingrod
   if rod and rod:GetTarget() then return end
   local hp=p.replica.health;if not hp or hp:IsDead() then return end
   local cur,max=hp:GetCurrent(),hp:MaxWithPenalty()
   if max<=0 then return end
   if cur/max<=.35 then S.healing=true elseif cur/max>=.7 then S.healing=false end
   if not S.healing then return end
   local picker=p.components.playeractionpicker
   local best,score,method
   each(i,function(e)
    local v=food[e.prefab]
    if not v or not fresh(e) then return end
    if e.components and e.components.edible then v=e.components.edible:GetHealth(p) end
    if v<=0 then return end
    local a=picker:GetInventoryActions(e)[1];local m
    if a and a.action==ACTIONS.EAT then m="tile"
    else local b=pc:GetItemSelfAction(e);if b and b.action==ACTIONS.EAT then m="self" end end
    if not m then return end
    local missing=max-cur
    local val=math.min(missing,v)-math.max(0,v-missing)
    if not score or val>score then best,score,method=e,val,m end
   end)
   if not best then status("No fresh healing food");return end
   local a=ACTIONS.EAT;local n=best.prefab;local before=total(i,n)
   if pc.ismastersim then
    if method=="tile" then p.components.inventory:UseItemFromInvTile(best,a.code,a.mod_name)
    else p.components.inventory:ControllerUseItemOnSelfFromInvTile(best,a.code,a.mod_name) end
   elseif method=="tile" and RPC.UseItemFromInvTile then SendRPCToServer(RPC.UseItemFromInvTile,a.code,best,0,a.mod_name)
   elseif method=="self" and RPC.ControllerUseItemOnSelfFromInvTile then SendRPCToServer(RPC.ControllerUseItemOnSelfFromInvTile,a.code,best,a.mod_name)
   else stop("Eat action unavailable");return end
   waitfor("Eat "..n,function() return total(i,n)<before end,function() status("HP "..math.floor(hp:GetCurrent()).."/"..math.floor(max)) end,7)
   status("Eating "..n)
  end
 end
 S.task=p:DoPeriodicTask(key=="fishing" and .1 or .25,function()
  local ok,err=pcall(function()
   if R[key]~=S then stop();return end
   if GetTime()<S.next or TheFrontEnd:GetActiveScreen()~=p.HUD or rawget(_G,"MW_BP_SCREEN") or p:HasTag("playerghost") then return end
   local pc=p.components.playercontroller;local i=inventory()
   if not pc or not i or not pc:IsEnabled() or pc.placer or pc.deployplacer or i:GetActiveItem() or i:IsHeavyLifting() then return end
   if p.replica.rider and p.replica.rider:IsRiding() then return end
   if S.wait then
    local w=S.wait
    if w.check() then S.wait=nil;if w.done then w.done() end;delay(.2)
    elseif GetTime()>=w.untiltime then stop(w.label.." not confirmed") end
    return
   end
   if key~="heal" and R.heal and R.heal.wait then return end
   step(pc,i)
  end)
  if not ok then stop("Error: "..tostring(err)) end
 end,0)
 msg("ON")
end
