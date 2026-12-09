-- DST Mobile QoL 1.7.10 - local automation. No remote console or server injection.
return function(k,on)
local p=assert(ThePlayer,'Enter world first')
local Q=p._mq8
if Q and (Q.version~='1.7.10' or not Q.task) then
 if Q.task then Q.task:Cancel() end
 if Q.root then Q.root:Kill() end
 p._mq8=nil;Q=nil
end
local keys={'speed','fishing','bird','forest','fertilize','heal'}
local work={fishing=true,bird=true,forest=true,fertilize=true}
local names={speed='SPEED',fishing='FISH',bird='BIRD',forest='FOREST',fertilize='FERT',heal='HEAL'}
local icons={speed='cane',fishing='fishingrod',bird='birdcage',forest='axe',fertilize='poop',heal='dragonpie'}
local function say(s) Networking_SystemMessage('Auto QoL: '..s) end
if k=='autopanel' and not on then
 if Q then
  if Q.task then Q.task:Cancel() end
  if Q.root then Q.root:Kill() end
 end
 p._mq8=nil;p._mq4auto=nil;say('All six automations off');return
end
if not Q and not on then return end
if Q and Q.toggle then
 if k=='autopanel' then Q.root:Show() else Q.toggle(k,on) end
 return
end
Q={version='1.7.10',enabled={},status={},next=0,job=nil,buttons={},pending=nil}
p._mq8=Q
local W=require('widgets/widget');local I=require('widgets/image')
local T=require('widgets/text');local IB=require('widgets/imagebutton')
local root=p.HUD:AddChild(W('AutoQoLAnchor'))
root:SetHAnchor(ANCHOR_RIGHT);root:SetVAnchor(ANCHOR_BOTTOM)
root:SetPosition(0,0,0);Q.root=root
local w=root:AddChild(W('AutoQoL'));w:SetPosition(-240,205,0);p._mq4auto=w
w.MW_bs=1;w.MW_mult=1;w:SetScale(1,1,1);w._mq4present=true
local function txt(s,x,y,size)
 local t=w:AddChild(T(NUMBERFONT,size,s));t:SetPosition(x,y,0);t:SetClickable(false);return t
end
local status=txt('Automation: choose a mode',0,-44,17)
local function valid() return p._mq8==Q and w.inst and w.inst:IsValid() end
TheSim:GetPersistentString('mw_bp_pos',function(ok,s)
 if not ok or not s or not valid() then return end
 for line in s:gmatch('[^\n]+') do
  local n,x,y=line:match('^([^=]+)=([%-%d%.]+),([%-%d%.]+)$')
  if n=='_mq4auto' and tonumber(x) and tonumber(y) then w:SetPosition(tonumber(x),tonumber(y),0);break end
 end
end)
TheSim:GetPersistentString('mw_bp_mult',function(ok,s)
 if not ok or not s or not valid() then return end
 for line in s:gmatch('[^\n]+') do
  local n,m=line:match('^([^=]+)=([%d%.]+)$')
  if n=='_mq4auto' and tonumber(m) then m=math.max(.4,math.min(2.5,tonumber(m)));w.MW_mult=m;w:SetScale(m,m,m);break end
 end
end)
local function editing()
 local e=rawget(_G,'MW_BP_SCREEN')
 return e and TheFrontEnd:GetActiveScreen()==e
end
local function setstatus(s) if Q.laststatus~=s then Q.laststatus=s;status:SetString(s) end end
-- Independent size controls, persisted under the same key as Button Placer.
local function resize(delta)
 local m=math.max(.45,math.min(2.2,(w.MW_mult or 1)+delta))
 w.MW_mult=m;w:SetScale(m,m,m)
 local scales=rawget(_G,'MW_BP_SCALE') or {};scales._mq4auto=m;rawset(_G,'MW_BP_SCALE',scales)
 TheSim:GetPersistentString('mw_bp_mult',function(ok,s)
  if not valid() then return end
  local t={}
  for l in (ok and s or ''):gmatch('[^\n]+') do if not l:match('^_mq4auto=') then t[#t+1]=l end end
  t[#t+1]='_mq4auto='..string.format('%.3f',w.MW_mult)
  TheSim:SetPersistentString('mw_bp_mult',table.concat(t,'\n'),false,function() end)
 end)
 setstatus('Size '..math.floor(m*100+.5)..'%')
end
local function small(s,x,fn)
 local b=w:AddChild(IB('images/hud.xml','equip_slot.tex','equip_slot.tex','equip_slot.tex'))
 b:SetPosition(x,47,0);b:SetScale(.65,.65,.65)
 local t=b:AddChild(T(NUMBERFONT,30,s));t:SetClickable(false);t:SetPosition(0,0,0);b:SetOnClick(fn);return b
end
small('-',-45,function() resize(-.1) end)
small('+',45,function() resize(.1) end)
local function refresh()
 for n,b in pairs(Q.buttons) do
  local on=Q.enabled[n]
  b.label:SetString(names[n]..(on and ' ON' or ''))
  b.label:SetColour(on and .4 or .98,on and 1 or .91,on and .4 or .77,1)
 end
end
local function toggle(n,v)
 if not names[n] then return end
 if v==nil then v=not Q.enabled[n] end
 if v and work[n] then
  for a in pairs(work) do Q.enabled[a]=false end
  Q.job=n;Q.state={};Q.pending=nil
 elseif work[n] and Q.job==n then Q.job=nil;Q.state=nil;Q.pending=nil end
 Q.enabled[n]=not not v
 if n=='speed' and not v then Q.speedrestore=nil;Q.speeditem=nil end
 if n=='heal' then Q.healing=false end
 Q.next=GetTime()+.3
 refresh();setstatus(names[n]..(v and ' enabled' or ' off'))
end
Q.toggle=toggle
for i,n in ipairs(keys) do
 local key=n;local x=(i-3.5)*65
 local b=w:AddChild(IB('images/hud.xml','equip_slot.tex','equip_slot.tex','equip_slot.tex'));b:SetPosition(x,0,0)
 local im=b:AddChild(I('images/ui.xml','white.tex'));im:SetClickable(false)
 pcall(function() local a=icons[key]..'.tex';im:SetTexture(GetInventoryItemAtlas(a),a);im:ScaleToSize(32,32) end)
 local label=txt(names[key],x,-27,13);Q.buttons[key]={button=b,label=label}
 b:SetOnClick(function() if not editing() then toggle(key);say(names[key]..(Q.enabled[key] and ' ON' or ' OFF')) end end)
end
local function finish(s)
 local n=Q.job;if n then Q.enabled[n]=false end
 Q.job=nil;Q.state=nil;Q.pending=nil;refresh();setstatus(s);say(s)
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
 return p:HasTag('moving') or (p.sg and p.sg:HasStateTag('moving')) or pc.directwalking or pc.dragwalking or pc.predictwalking
end
local function otherfarm()
 local f=p._mq7;return f and ((f.farmmode or 0)>0 or f.tilling)
end
local function controls()
 local pc=p.components.playercontroller;local i=inv()
 if not pc or not i then return nil,nil,'No controller / inventory' end
 if editing() or TheFrontEnd:GetActiveScreen()~=p.HUD then return nil,nil,'Close menu / chat' end
 if not pc:IsEnabled() then return nil,nil,'Controller disabled' end
 if p:HasTag('playerghost') then return nil,nil,'Player ghost' end
 if i:IsHeavyLifting() then return nil,nil,'Put heavy item down' end
 if pc.placer or pc.deployplacer then return nil,nil,'Cancel placement' end
 local r=p.replica.rider;if r and r:IsRiding() then return nil,nil,'Dismount first' end
 return pc,i
end
local function danger()
 local c=p.replica.combat
 if c and c.GetTarget then
  local ok,t=pcall(c.GetTarget,c)
  if ok and t and t:IsValid() and (p:HasTag('attack') or p:HasTag('attacking') or p:GetDistanceSqToInst(t)<9) then return true end
 end
 local h=p.replica.health;return h and h.IsDead and h:IsDead()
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
local function deploy(pc,e,x,z)
 local pos=Vector3(x,0,z);local r=e and e:IsValid() and e.replica.inventoryitem
 if not r or not r:CanDeploy(pos,nil,p,0) then return false end
 if pc.ismastersim then pc:OnRemoteControllerActionButtonDeploy(e,pos,0,true)
 elseif RPC.ControllerActionButtonDeploy then SendRPCToServer(RPC.ControllerActionButtonDeploy,e,x,z,0,true,nil,false)
 else return false end
 return true
end
local function await(s,fn,after,timeout)
 Q.pending={check=fn,done=after,deadline=GetTime()+(timeout or 6),label=s}
 Q.next=GetTime()+.3;setstatus(s)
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
local function seasonlight(h)
 return h and (h:HasTag('light') or ({lantern=true,torch=true,lighter=true,nightstick=true,thurible=true})[h.prefab])
end
local speedrank={cane=2,orangestaff=1,walking_stick=2}
local function speed(pc,i)
 if not Q.enabled.speed or Q.job or otherfarm() then return end
 if TheWorld.state.isnight then setstatus('SPEED: paused at night');return end
 if danger() or i:GetActiveItem() or pc:IsBusy() or pc:IsDoingOrWorking() then return end
 local h=hand(i);local a=p:GetBufferedAction()
 if a and a.action~=ACTIONS.WALKTO then return end
 if moving(pc) then
  Q.speedstop=nil
  if Q.speeditem and h~=Q.speeditem then
   if GetTime()<(Q.speedequipuntil or 0) then return end
   Q.speeditem=nil;Q.speedrestore=nil;Q.speedmanual=true
  end
  if Q.speedmanual or seasonlight(h) or (h and speedrank[h.prefab]) then return end
  local best
  for _,e in ipairs(items()) do if speedrank[e.prefab] and (not best or speedrank[e.prefab]<speedrank[best.prefab]) then best=e end end
  if best then Q.speedrestore=h;Q.speeditem=best;Q.speedequipuntil=GetTime()+1.3;equip(i,best);setstatus('SPEED: equipping '..best.prefab) elseif not h or not speedrank[h.prefab] then setstatus('SPEED: need cane in inventory') end
 else
  Q.speedstop=Q.speedstop or GetTime()
  if GetTime()-Q.speedstop<.6 then return end
  Q.speedmanual=nil
  if Q.speeditem and h==Q.speeditem and owns(Q.speedrestore) then equip(i,Q.speedrestore) end
  Q.speeditem=nil;Q.speedrestore=nil
  setstatus('SPEED: ready - walk')
 end
end
local crops,fertdefs
local food={potato_cooked=TUNING.HEALING_MED,tomato_cooked=TUNING.HEALING_MED}
local allowedfood={dragonpie=true,perogies=true,fishsticks=true,waffles=true,trailmix=true,bananapop=true,mashedpotatoes=true,guacamole=true,honeynuggets=true,honeyham=true,butterflymuffin=true,fruitmedley=true,asparagussoup=true,fishtacos=true,frogglebunwich=true}
local foodloaded=false
local function loadfood()
 if foodloaded then return end
 local co=require('cooking')
 for _,recipes in pairs(co.recipes or {}) do
  if type(recipes)=='table' then for n,r in pairs(recipes) do
   if allowedfood[n] and type(r)=='table' and type(r.health)=='number' and r.health>0 then food[n]=r.health end
  end end
 end
 -- Fallbacks if cooking tables aren't loaded yet.
 for n,v in pairs({dragonpie=40,perogies=40,fishsticks=40,trailmix=30,mashedpotatoes=20,fruitmedley=20}) do if not food[n] then food[n]=v end end
 foodloaded=true
end
-- Instant positive healing only; Warly/Wormwood have special rules.
local function heal(pc,i)
 if not Q.enabled.heal or not idle(pc,i) then return false end
 loadfood()
 local h=p.replica.health;if not h or h:IsDead() then return false end
 if p.prefab=='wormwood' or p.prefab=='warly' then
  Q.enabled.heal=false;refresh();say('HEAL off: special character diet/healing');return false
 end
 local mx=h:MaxWithPenalty();local hp=h:GetCurrent()
 if mx<=0 then return false end
 if hp/mx<=.35 then Q.healing=true elseif hp/mx>=.70 then Q.healing=false end
 if not Q.healing then if not Q.job and not Q.enabled.speed then setstatus('HEAL: HP '..math.floor(hp/mx*100)..'% / starts at 35%') end;return false end
 local need=mx-hp;local best,score
 local picker=p.components.playeractionpicker
 if not picker then return false end
 for _,e in ipairs(items()) do
  local value=food[e.prefab];local f=fresh(e)
  if value and f and f>.52 then
   local can=false
   for _,right in ipairs({true,false}) do
    for _,a in ipairs(picker:GetInventoryActions(e,right) or {}) do if a.action==ACTIONS.EAT then can=true;break end end
    if can then break end
   end
   if can then
    local v=math.min(need,value)-math.max(0,value-need)*.7+(1-f)*.5
    if not score or v>score then best,score=e,v end
   end
  end
 end
 if not best then
  if not Q.healwarn or GetTime()-Q.healwarn>10 then Q.healwarn=GetTime();say('HEAL: no fresh compatible healing food') end
  return false
 end
 local check=consume(best);local a=ACTIONS.EAT
 if pc.ismastersim then p.components.inventory:ControllerUseItemOnSelfFromInvTile(best,a.code,a.mod_name)
 elseif RPC.ControllerUseItemOnSelfFromInvTile then SendRPCToServer(RPC.ControllerUseItemOnSelfFromInvTile,a.code,best,a.mod_name)
 else return false end
 await('HEAL '..best.prefab,function() return check() or h:GetCurrent()>hp end,function() end,5)
 Q.pending.heal=true;return true
end
local function fishing(pc,i,S)
 local rod=hand(i)
 if not rod or not rod.replica.fishingrod then
  if not idle(pc,i) or TheWorld.state.isnight then return end
  local r=find('fishingrod');if not r then finish('FISH: need pond rod');return end
  equip(i,r);return
 end
 local r=rod.replica.fishingrod
 local target=r:GetTarget()
 if i:IsFull() and not target then finish('FISH: inventory full');return end
 if target and target:IsValid() then
  S.hadcast=true
  if r:HasCaughtFish() then setstatus('FISH: collecting');return end
  if moving(pc) or i:GetActiveItem() then return end
  local biting=p:HasTag('nibble') or (p.AnimState and (p.AnimState:IsCurrentAnimation('bite_light_pre') or p.AnimState:IsCurrentAnimation('bite_light_loop')))
  if r:HasHookedFish() or biting then
   if GetTime()>=(S.reelnext or 0) then
    if useaction(pc,rod,target,ACTIONS.REEL) then S.reelnext=GetTime()+.5;setstatus(r:HasHookedFish() and 'FISH: reeling' or 'FISH: hooking') end
   end
  else setstatus('FISH: waiting for bite') end
  return
 end
 if not idle(pc,i) then return end
 if S.hadcast then
  local drop=near(3,nil,function(e) return (e.prefab=='pondfish' or e.prefab=='pondeel' or e.prefab=='fish') and e:HasTag('_inventoryitem') end)
  if drop then
   local n=drop.prefab;local c=count(n)
   if buttonaction(pc,drop,ACTIONS.PICKUP) then
    await('FISH: collect '..n,function() return count(n)>c or not drop:IsValid() end,function() S.hadcast=false end,6);return
   end
  end
  S.hadcast=false
 end
 if TheWorld.state.isnight then return end
 if S.pond and not S.pond:IsValid() then finish('FISH: pond disappeared');return end
 local pond=S.pond or near(5,{'fishable'},function(e) return e.prefab=='pond' or e.prefab=='pond_mos' or e.prefab=='pond_cave' end)
 if not pond or p:GetDistanceSqToInst(pond)>36 then finish('FISH: stand near a pond');return end
 S.pond=pond
 if useaction(pc,rod,pond,ACTIONS.FISH) then
  await('FISH: casting',function() return rod:IsValid() and r:GetTarget()==pond end,nil,7)
 else finish('FISH: pond action unavailable') end
end
local function bird(pc,i,S)
 if not idle(pc,i) then return end
 crops=crops or assert(require('prefabs/farm_plant_defs').PLANT_DEFS,'Crop data missing')
 local cage=S.cage or near(5,{'trader'},function(e) return e.prefab=='birdcage' end)
 if not cage or not cage:IsValid() or not cage:HasTag('trader') or p:GetDistanceSqToInst(cage)>36 then finish('BIRD: stand near occupied cage');return end
 S.cage=cage;S.trades=S.trades or 0
 if i:IsFull() then finish('BIRD: inventory full');return end
 -- Only collect crop seeds produced during this run, within the cage area.
 if S.collect then
  local x,y,z=cage.Transform:GetWorldPosition()
  local drop=near(2.5,nil,function(e) return e.prefab==S.collect..'_seeds' and e:HasTag('_inventoryitem') end,x,z)
  if drop then
   local n=count(drop.prefab)
   if buttonaction(pc,drop,ACTIONS.PICKUP) then await('BIRD: collect '..drop.prefab,function() return not drop:IsValid() or count(S.collect..'_seeds')>n end,function() S.collect=nil end,6);return end
  end
  if GetTime()<(S.collectuntil or 0) then return end
  -- No confirmed seed means a mutant bird or inaccessible loot: stop.
  finish('BIRD: no seed seen; check bird');return
 end
 if S.trades>=24 then finish('BIRD: 24 trades done');return end
 local best,score
 for _,e in ipairs(items()) do
  local n=e.prefab;local f=fresh(e)
  if n~='randomseed' and crops[n] and f and f>.25 then
   local surplus=count(n)-8;local missing=16-count(n..'_seeds')
   if surplus>0 and missing>0 then
    local v=math.min(surplus,missing)+(1-f)*.25
    if not score or v>score then best,score=e,v end
   end
  end
 end
 if not best then finish('BIRD: seed targets met / keep 8 food');return end
 local n=best.prefab;local check=consume(best)
 if useaction(pc,best,cage,ACTIONS.GIVE) then
  await('BIRD: trade '..n,check,function() S.trades=S.trades+1;S.collect=n;S.collectuntil=GetTime()+6 end,6)
 else finish('BIRD: trade unavailable') end
end
local function treeseed(e)
 local n=e.prefab or ''
 if n:find('^evergreen') and not n:find('sparse',1,true) then return 'pinecone' end
 if n:find('^deciduoustree') then return 'acorn' end
 if n:find('^twiggy') then return 'twiggy_nut' end
end
local function mature(e)
 if e:HasTag('stump') then return true end
 if e:HasTag('burnt') or e:HasTag('leif') or e:HasTag('monster') or not e:HasTag('CHOP_workable') then return false end
 if e.prefab:find('_short',1,true) then return false end
 return e.AnimState and (e.AnimState:IsCurrentAnimation('idle_normal') or e.AnimState:IsCurrentAnimation('idle_tall') or e.prefab:find('_tall',1,true)~=nil or e.prefab:find('_normal',1,true)~=nil)
end
local function forest(pc,i,S)
 if not idle(pc,i) then return end
 if not S.queue then
  S.queue={};local x,y,z=p.Transform:GetWorldPosition();S.x,S.z=x,z
  for _,e in ipairs(TheSim:FindEntities(x,y,z,8,nil,{'INLIMBO','burning','smolder','burnt','leif'})) do
   local n=treeseed(e)
   if n and mature(e) then local a,b,c=e.Transform:GetWorldPosition();S.queue[#S.queue+1]={e=e,x=a,z=c,seed=n} end
  end
  table.sort(S.queue,function(a,b) return (a.x-x)^2+(a.z-z)^2<(b.x-x)^2+(b.z-z)^2 end)
  while #S.queue>12 do table.remove(S.queue) end
  S.done=0
 end
 local x,y,z=p.Transform:GetWorldPosition()
 if (x-S.x)^2+(z-S.z)^2>144 then finish('FOREST: left selected area');return end
 local t=S.queue[1]
 if not t then finish('FOREST: finished '..S.done..' replanted');return end
 if i:IsFull() then finish('FOREST: inventory full');return end
 if t.e:IsValid() then
  if t.e:HasTag('burning') or t.e:HasTag('burnt') or t.e:HasTag('monster') then finish('FOREST: unsafe tree');return end
  local stump=t.e:HasTag('stump')
  local tag=stump and 'DIG_tool' or 'CHOP_tool';local tool=needtool(i,tag)
  if tool==nil then finish(stump and 'FOREST: need shovel' or 'FOREST: need axe');return end
  if not tool then return end
  if (t.tries or 0)>=35 then finish('FOREST: tree not progressing');return end
  if buttonaction(pc,t.e,stump and ACTIONS.DIG or ACTIONS.CHOP) then
   t.tries=(t.tries or 0)+1;Q.next=GetTime()+.85;setstatus(stump and 'FOREST: dig stump' or 'FOREST: chop')
   if stump then await('FOREST: dig stump',function() return not t.e:IsValid() end,nil,7) end
  else finish('FOREST: work action unavailable') end
  return
 end
 -- Pick up freshly dropped logs/seeds within the cleared tree area before replant.
 local loot=near(2.5,nil,function(e) return (e.prefab=='log' or e.prefab=='twigs' or e.prefab==t.seed) and e:HasTag('_inventoryitem') end,t.x,t.z)
 if loot then
  local n=loot.prefab;local c=count(n)
  if buttonaction(pc,loot,ACTIONS.PICKUP) then await('FOREST: collect '..n,function() return count(n)>c or not loot:IsValid() end,nil,6);return end
 end
 local seed=find(t.seed)
 if not seed then
  local drop=near(3,nil,function(e) return e.prefab==t.seed and e:HasTag('_inventoryitem') end,t.x,t.z)
  if drop then local n=count(t.seed);if buttonaction(pc,drop,ACTIONS.PICKUP) then await('FOREST: pick up seed',function() return count(t.seed)>n end,nil,6);return end end
  finish('FOREST: need '..t.seed..' to replant');return
 end
 local check=consume(seed)
 if deploy(pc,seed,t.x,t.z) then
  await('FOREST: replant '..t.seed,check,function() table.remove(S.queue,1);S.done=S.done+1 end,7)
 else finish('FOREST: replant point blocked') end
end
local nutrientMin={0,1,25,50,100}
local function levels(e)
 if not e.nutrientlevels then return end
 local v=e.nutrientlevels:value();if type(v)~='number' then return end
 local out={}
 for i=1,3 do local n=math.floor(v/8^(i-1))%8;if n<1 or n>5 then return end;out[i]=nutrientMin[n] end
 return out
end
local function fertilize(pc,i,S)
 if not idle(pc,i) then return end
 fertdefs=fertdefs or assert(require('prefabs/fertilizer_nutrient_defs').FERTILIZER_DEFS,'Fertilizer data missing')
 S.used=S.used or 0
 if S.used>=12 then finish('FERT: 12 applications; run again if needed');return end
 local map=TheWorld.Map
 local x,y,z=p.Transform:GetWorldPosition()
 if not S.mode then
  S.mode=map:GetTileAtPoint(x,y,z)==WORLD_TILES.FARMING_SOIL and 'soil' or 'plants'
  S.x,S.z=x,z
 end
 if S.mode=='plants' then
  if (x-S.x)^2+(z-S.z)^2>100 then finish('FERT: left plant area');return end
  local plants={grass=true,berrybush=true,berrybush2=true,berrybush_juicy=true}
  local e=near(6,{'barren'},function(q) return plants[q.prefab] and not q:HasTag('withered') end,S.x,S.z)
  if not e then finish('FERT: no barren grass or berry bushes');return end
  local cheap={spoiled_food=1,poop=2,guano=3,compost=4,fertilizer=5}
  local candidates={}
  for _,item in ipairs(items()) do if cheap[item.prefab] and item:HasTag('fertilizer') then candidates[#candidates+1]=item end end
  table.sort(candidates,function(a,b) return cheap[a.prefab]<cheap[b.prefab] end)
  for _,item in ipairs(candidates) do
   if useaction(pc,item,e,ACTIONS.FERTILIZE) then
    await('FERT: '..e.prefab,function() return e:IsValid() and not e:HasTag('barren') end,function() S.used=S.used+1 end,7)
    return
   end
  end
  finish('FERT: no suitable plant fertilizer');return
 end
 if not S.tiles then
  local tx,tz=map:GetTileCoordsAtPoint(x,y,z)
  if map:GetTileAtPoint(x,y,z)~=WORLD_TILES.FARMING_SOIL then finish('FERT: stand on farm soil');return end
  local choices={}
  for _,dx in ipairs({1,-1}) do for _,dz in ipairs({1,-1}) do
   local ids={};local ok=true
   for _,o in ipairs({{0,0},{dx,0},{0,dz},{dx,dz}}) do
    local a,b,c=map:GetTileCenterPoint(tx+o[1],tz+o[2])
    if not a or map:GetTileAtPoint(a,0,c)~=WORLD_TILES.FARMING_SOIL then ok=false;break end
    ids[(tx+o[1])..','..(tz+o[2])]=true
   end
   if ok then choices=ids;break end
  end end
  if next(choices)==nil then choices[tx..','..tz]=true end
  S.tiles=choices;S.x,S.z=x,z
 end
 if (x-S.x)^2+(z-S.z)^2>100 then finish('FERT: left plot');return end
 local best,soil,score,old;local seen,low=0,0
 for _,e in ipairs(TheSim:FindEntities(S.x,0,S.z,10,nil,{'INLIMBO'})) do
  if e.prefab=='nutrients_overlay' and e:IsValid() then
   local a,b,c=e.Transform:GetWorldPosition();local ix,iz=map:GetTileCoordsAtPoint(a,b,c)
   if S.tiles[ix..','..iz] then
    local l=levels(e)
    if l then
     seen=seen+1
     for j=1,3 do if l[j]<25 then low=low+1 end end
     for _,item in ipairs(items()) do
      local d=fertdefs[item.prefab]
      -- Never consume compost wrap or tree growth solution automatically.
      if d and item.prefab~='compostwrap' and item.prefab~='treegrowthsolution' and item.replica.inventoryitem
       and item.replica.inventoryitem:CanDeploy(Vector3(a,0,c),nil,p,0) then
       local value=0
       for j=1,3 do local gain=d.nutrients[j] or 0;value=value+math.min(math.max(0,25-l[j]),gain)-math.max(0,l[j]+gain-100)*.3 end
       if value>0 and (not score or value>score) then best,soil,score,old=item,e,value,e.nutrientlevels:value() end
      end
     end
    end
   end
  end
 end
 if seen==0 then finish('FERT: nutrient data unavailable');return end
 if not best then finish(low==0 and 'FERT: soil at least 25 each' or 'FERT: need suitable fertilizer');return end
 local a,b,c=soil.Transform:GetWorldPosition();local check=consume(best)
 if deploy(pc,best,a,c) then
  await('FERT: '..best.prefab,function() return check() or (soil:IsValid() and soil.nutrientlevels:value()~=old) end,function() S.used=S.used+1 end,7)
 else finish('FERT: soil action unavailable') end
end
local handlers={fishing=fishing,bird=bird,forest=forest,fertilize=fertilize}
local function runone(n,fn,...)
 local ok,v=pcall(fn,...)
 if ok then return v end
 Q.enabled[n]=false
 if Q.job==n then Q.job=nil;Q.state=nil end
 Q.pending=nil;refresh();setstatus(names[n]..': error (see chat)');say(names[n]..': '..tostring(v))
 return false
end
Q.task=p:DoPeriodicTask(.15,function()
 local ok,err=pcall(function()
  if not valid() then return end
  local pc,i,why=controls();if not pc then if Q.job or Q.enabled.speed or Q.enabled.heal then setstatus('Paused: '..tostring(why)) end;return end
  if GetTime()<Q.next then return end
  if Q.pending then
   local a=Q.pending
   if a.check() then Q.pending=nil;if a.done then a.done() end;Q.next=GetTime()+.3
   elseif GetTime()>=a.deadline then
    Q.pending=nil
    if a.heal then Q.enabled.heal=false;refresh();say('HEAL stopped: use not confirmed')
    else finish(a.label..' not confirmed') end
   end
   return
  end
  if otherfarm() then if Q.job or Q.enabled.speed then setstatus('Paused: stop AUTO FARM / TILL') end;return end
  if runone('heal',heal,pc,i) then return end
  if danger() then if Q.job then setstatus('Paused: combat') end;return end
  if Q.job then
   if TheWorld.state.isnight and Q.job~='fishing' then setstatus('Paused: night');return end
   if idle(pc,i) or Q.job=='fishing' then runone(Q.job,handlers[Q.job],pc,i,Q.state) else setstatus(names[Q.job]..': waiting for idle / free cursor') end
  else runone('speed',speed,pc,i) end
 end)
 if not ok then
  for n in pairs(Q.enabled) do Q.enabled[n]=false end
  Q.job=nil;Q.pending=nil;refresh();setstatus('Automation paused: see chat');say('Controller: '..tostring(err))
 end
end,0)
refresh()
if k~='autopanel' then toggle(k,on) end
say('v1.7.10 local panel ready; +/- size; all actions initially OFF')
end
