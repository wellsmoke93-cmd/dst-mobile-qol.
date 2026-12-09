-- Standalone DST local QoL v1.8.0: forest
local p=ThePlayer
local function say(s) Networking_SystemMessage('[FOREST] '..s) end
if not p or not p.HUD then say('Use Local console in world');return end
local all=p._mqsolo or {};p._mqsolo=all
local old=all.forest
if old and old.task then old.task:Cancel();all.forest=nil;say('OFF');return end
local legacy=p._mq8
if legacy and legacy.toggle and legacy.enabled and legacy.enabled.forest then legacy.toggle('forest',false) end
local Q={next=0};all.forest=Q
local function stop(s)
 if Q.task then Q.task:Cancel();Q.task=nil end
 if all.forest==Q then all.forest=nil end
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

-- Fixed working zone: no planting, no loot pickup, no digging other resources.
local function tree(e)
 local n=e.prefab or ''
 local known=n:find('^evergreen') or n:find('^deciduoustree') or n:find('^twiggy') or n:find('^moon_tree') or n:find('^palmtree') or n:find('^marsh_tree')
 return (known or e:HasTag('tree')) and not e:HasTag('burnt') and not e:HasTag('leif') and not e:HasTag('monster')
end
local function eligible(e)
 return e:IsValid() and tree(e) and ((e:HasTag('stump') and e:HasTag('DIG_workable')) or (not e:HasTag('stump') and e:HasTag('CHOP_workable')))
end
local function step(pc,i)
 if all.fishing and all.fishing.task then setstatus('Paused: fishing active');return end
 if otherfarm() or danger() or not idle(pc,i) then return end
 if TheWorld.state.isnight and not TheWorld:HasTag('cave') then setstatus('Paused: night');return end
 local x,y,z=p.Transform:GetWorldPosition()
 if not Q.x then Q.x,Q.z=x,z;Q.done=0;Q.skip={};Q.tries=0 end
 if (x-Q.x)^2+(z-Q.z)^2>144 then stop('Left forest area');return end
 local t=Q.target
 if t and not t:IsValid() then Q.done=Q.done+1;Q.target=nil;t=nil;Q.tries=0 end
 if t and not eligible(t) then Q.skip[t.GUID]=true;Q.target=nil;t=nil;Q.tries=0 end
 if not t then
  t=near(8,nil,function(e) return eligible(e) and not Q.skip[e.GUID] end,Q.x,Q.z)
  if not t then stop('Done: '..Q.done..' trees/stumps cleared');return end
  Q.target=t;Q.tries=0
 end
 local stump=t:HasTag('stump');local tag=stump and 'DIG_tool' or 'CHOP_tool'
 local tool=needtool(i,tag)
 if tool==nil then
  if stump then stop('Need shovel') else stop('Need axe') end
  return
 end
 if not tool then return end
 if Q.tries>=40 then Q.skip[t.GUID]=true;Q.target=nil;Q.tries=0;setstatus('Skipped blocked tree');return end
 local kind=stump and ACTIONS.DIG or ACTIONS.CHOP
 if buttonaction(pc,t,kind) or useaction(pc,hand(i),t,kind) then
  Q.tries=Q.tries+1;Q.next=GetTime()+.85;setstatus(stump and 'Digging stump' or 'Chopping tree')
  if stump then awaiting('Dig stump',function() return not t:IsValid() end,nil,8) end
 else
  Q.tries=Q.tries+1;Q.next=GetTime()+.6
  if Q.tries>=4 then Q.skip[t.GUID]=true;Q.target=nil;Q.tries=0;setstatus('Skipped unavailable action') end
 end
end
Q.task=p:DoPeriodicTask(0.25,function()
 local ok,err=pcall(function()
  if all.forest~=Q or not p:IsValid() then stop();return end
  if GetTime()<Q.next then return end
  local pc,i=controls();if not pc then return end
  if pending() then return end
  if all.heal and all.heal.pending then return end
  step(pc,i)
 end)
 if not ok then stop('Error: '..tostring(err)) end
end,0)
say('ON - run same command to turn off')
