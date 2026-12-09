-- DST Mobile QoL 1.7.11: independent local widgets and tasks.
return function(k,on)
local p=assert(ThePlayer,'Enter world first')
local info={
 speed={'SPEED','cane',120,350},
 fishing={'FISH','fishingrod',120,255},
 bird={'BIRD','birdcage',120,160},
 forest={'FOREST','axe',215,350},
 fertilize={'FERT','poop',215,255},
 heal={'HEAL','dragonpie',215,160},
}
local cfg=assert(info[k],'Unknown local feature')
local key='_mq4auto_'..k
local registry=p._mq11 or {};p._mq11=registry
local function msg(s) Networking_SystemMessage('QoL '..cfg[1]..': '..tostring(s)) end
local function remove()
 local old=registry[k]
 if old then
  old.active=false
  if old.task then old.task:Cancel() end
  if old.root and old.root.inst and old.root.inst:IsValid() then old.root:Kill() end
 end
 registry[k]=nil;p[key]=nil
end
remove()
if not on then msg('removed');return end
local S={active=false,next=0,data={}};registry[k]=S
local W=require('widgets/widget');local I=require('widgets/image')
local T=require('widgets/text');local IB=require('widgets/imagebutton')
local root=p.HUD:AddChild(W('Local'..k..'Anchor'))
root:SetHAnchor(ANCHOR_LEFT);root:SetVAnchor(ANCHOR_BOTTOM);root:SetPosition(0,0,0)
S.root=root
local w=root:AddChild(W('Local'..k));w:SetPosition(cfg[3],cfg[4],0);w:SetScale(1,1,1)
p[key]=w;w.MW_bs=1;w.MW_mult=1;w._mq4present=true
local function valid() return registry[k]==S and w.inst and w.inst:IsValid() end
local function label(s,x,y,size)
 local t=w:AddChild(T(NUMBERFONT,size,s));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(.98,.91,.77,1);return t
end
local title=label(cfg[1]..' OFF',0,-30,18)
local sub=label('',0,-48,13)
local function status(s)
 if S.status~=s then S.status=s;sub:SetString(s) end
end
local function active(v)
 S.active=v;title:SetString(cfg[1]..(v and ' ON' or ' OFF'))
 title:SetColour(v and .4 or .98,v and 1 or .91,v and .4 or .77,1)
end
local function stop(s)
 active(false);S.pending=nil;status(s);msg(s)
end
S.stop=stop
local function edit()
 local e=rawget(_G,'MW_BP_SCREEN')
 return e and TheFrontEnd:GetActiveScreen()==e
end
local function busyjob()
 for _,n in ipairs({'fishing','bird','forest','fertilize'}) do
  if n~=k and registry[n] and registry[n].active then return n end
 end
end
local function toggle()
 if edit() then return end
 if S.active then stop('Stopped');return end
 if k~='speed' and k~='heal' then
  for _,n in ipairs({'fishing','bird','forest','fertilize'}) do
   local q=registry[n];if n~=k and q and q.active then q.stop('Other task started') end
  end
 end
 S.data={};S.pending=nil;S.next=GetTime()+.2;active(true);status('Starting');msg('ON (Local 1.7.11)')
end
local b=w:AddChild(IB('images/hud.xml','equip_slot.tex','equip_slot.tex','equip_slot.tex'));b:SetPosition(0,0,0)
local im=b:AddChild(I('images/ui.xml','white.tex'));im:SetPosition(0,0,0);im:SetClickable(false);im:Hide()
pcall(function() local a=cfg[2]..'.tex';im:SetTexture(GetInventoryItemAtlas(a),a);im:ScaleToSize(40,40);im:Show() end)
b:SetOnClick(toggle)
-- Same registration keys and scale model as the working farm widgets.
TheSim:GetPersistentString('mw_bp_pos',function(ok,s)
 if not ok or not s or not valid() then return end
 for l in s:gmatch('[^\n]+') do
  local n,x,y=l:match('^([^=]+)=([%-%d%.]+),([%-%d%.]+)$')
  if n==key and tonumber(x) and tonumber(y) then w:SetPosition(tonumber(x),tonumber(y),0);break end
 end
end)
TheSim:GetPersistentString('mw_bp_mult',function(ok,s)
 if not ok or not s or not valid() then return end
 for l in s:gmatch('[^\n]+') do
  local n,m=l:match('^([^=]+)=([%d%.]+)$')
  if n==key and tonumber(m) then m=math.max(.4,math.min(2.5,tonumber(m)));w.MW_mult=m;w:SetScale(m,m,m);break end
 end
end)
-- Direct per-widget resize also works without the external mover.
local function resize(d)
 local m=math.max(.4,math.min(2.5,(w.MW_mult or 1)+d))
 w.MW_mult=m;w:SetScale(m,m,m);status(math.floor(m*100+.5)..'%')
 local sc=rawget(_G,'MW_BP_SCALE') or {};sc[key]=m;rawset(_G,'MW_BP_SCALE',sc)
 TheSim:GetPersistentString('mw_bp_mult',function(ok,s)
  if not valid() then return end
  local out={}
  for l in (ok and s or ''):gmatch('[^\n]+') do if l:sub(1,#key+1)~=key..'=' then out[#out+1]=l end end
  out[#out+1]=key..'='..string.format('%.3f',w.MW_mult)
  TheSim:SetPersistentString('mw_bp_mult',table.concat(out,'\n'),false,function() end)
 end)
end
local function tiny(s,x,d)
 local a=w:AddChild(IB('images/hud.xml','equip_slot.tex','equip_slot.tex','equip_slot.tex'))
 a:SetPosition(x,29,0);a:SetScale(.40,.40,.40)
 local t=a:AddChild(T(NUMBERFONT,35,s));t:SetPosition(0,0,0);t:SetClickable(false)
 a:SetOnClick(function() if not edit() then resize(d) end end)
end
tiny('-',-23,-.1);tiny('+',23,.1)
local function inventory() return p.replica.inventory end
local function items()
 local out,seen={},{};local i=inventory()
 local function scan(list)
  for _,e in pairs(list or {}) do if e and e:IsValid() and not seen[e] then seen[e]=true;out[#out+1]=e end end
 end
 if i then scan(i:GetItems());local bag=i:GetOverflowContainer();if bag then scan(bag:GetItems()) end end
 return out
end
local function stack(e)
 local r=e and e:IsValid() and e.replica.stackable
 return r and r:StackSize() or 1
end
local function count(n)
 local c=0;for _,e in ipairs(items()) do if e.prefab==n then c=c+stack(e) end end;return c
end
local function find(n)
 for _,e in ipairs(items()) do if e.prefab==n then return e end end
end
local function percent(e)
 if not e or not e:IsValid() then return nil end
 local f=e.components and e.components.finiteuses
 if f and f.GetPercent then return f:GetPercent()*100 end
 local ii=e.replica.inventoryitem;local c=ii and ii.classified
 local v=c and c.percentused and c.percentused:value()
 return type(v)=='number' and v>=0 and v<=100 and v or nil
end
local function freshness(e)
 local f=e.components and e.components.perishable
 if f then return f:GetPercent() end
 local ii=e.replica.inventoryitem;local c=ii and c.classified
 local v=c and c.perish and c.perish:value()
 return type(v)=='number' and (v==63 and 1 or v/62) or nil
end
local function confirmitem(e)
 local n=e.prefab;local c=count(n);local u=percent(e)
 return function() local v=percent(e);return count(n)<c or (u and v and v<u) end
end
local function near(rad,fn,x,z,tags)
 if not x then local a,_,c=p.Transform:GetWorldPosition();x,z=a,c end
 local list=TheSim:FindEntities(x,0,z,rad,tags,{'INLIMBO','burning','smolder','NOCLICK'})
 local best,d
 for _,e in ipairs(list) do
  if e:IsValid() and fn(e) then local q=p:GetDistanceSqToInst(e);if not d or q<d then best,d=e,q end end
 end
 return best
end
local function hand(i) return i:GetEquippedItem(EQUIPSLOTS.HANDS) end
local function moving(pc)
 return p:HasTag('moving') or (p.sg and p.sg:HasStateTag('moving')) or pc.directwalking or pc.dragwalking or pc.predictwalking
end
local function farmactive()
 local q=p._mq7;return q and (q.tilling or (q.farmmode or 0)>0)
end
local function context()
 local pc=p.components.playercontroller;local i=inventory()
 if not pc or not i then return nil,nil,'No controller' end
 if edit() then return nil,nil,'Editing' end
 if TheFrontEnd:GetActiveScreen()~=p.HUD then return nil,nil,'Close menu' end
 if p:HasTag('playerghost') then return nil,nil,'Ghost' end
 if not pc:IsEnabled() then return nil,nil,'Controller off' end
 if i:IsHeavyLifting() or pc.placer or pc.deployplacer then return nil,nil,'Hands busy' end
 local r=p.replica.rider;if r and r:IsRiding() then return nil,nil,'Dismount' end
 return pc,i
end
local function idle(pc,i)
 return not pc:IsBusy() and not pc:IsDoingOrWorking() and not moving(pc) and not p:GetBufferedAction() and not i:GetActiveItem()
end
local function combat()
 local r=p.replica.combat
 if p:HasTag('attack') or p:HasTag('attacking') then return true end
 local e=r and r.GetTarget and r:GetTarget()
 return e and e:IsValid() and p:GetDistanceSqToInst(e)<9
end
local function wait(s,check,done,seconds)
 S.pending={check=check,done=done,deadline=GetTime()+(seconds or 6),label=s};status(s)
end
local function equip(i,e)
 i:EquipActionItem(e);S.next=GetTime()+.75;status('Equip '..e.prefab)
end
local function tool(i,tag)
 local h=hand(i)
 if h and h:HasTag(tag) then return true end
 for _,e in ipairs(items()) do if e:HasTag(tag) then equip(i,e);return false end end
 return nil
end
-- Use the same normal client action channel as the working farm planter.
local function scene(pc,e,target,a)
 if not e or not e:IsValid() or not target or not target:IsValid() or not a then return false end
 if pc.ismastersim then
  p.components.inventory:ControllerUseItemOnSceneFromInvTile(e,target,a.code,a.mod_name)
 elseif RPC.ControllerUseItemOnSceneFromInvTile then
  SendRPCToServer(RPC.ControllerUseItemOnSceneFromInvTile,a.code,e,target,a.mod_name)
 else return false end
 return true
end
local function pick(pc,e,kind)
 if not e or not e:IsValid() then return false end
 local a=pc:GetActionButtonAction(e)
 if not a or a.target~=e or a.action~=kind then
  -- Same normal server-side action validation, but don't depend on client
  -- forced-target selection while a mobile controller is attached.
  if not pc.ismastersim and RPC.ActionButton then
   SendRPCToServer(RPC.ActionButton,kind.code,e,true,nil,kind.mod_name);return true
  end
  return false
 end
 if pc.ismastersim then pc.locomotor:PushAction(a,true)
 elseif not pc.locomotor then pc:RemoteActionButton(a,true)
 elseif pc:CanLocomote() then a.preview_cb=function() pc:RemoteActionButton(a,true) end;pc.locomotor:PreviewAction(a,true)
 else return false end
 return true
end
local function deploy(pc,e,x,z)
 local ii=e and e:IsValid() and e.replica.inventoryitem
 if not ii or not ii:CanDeploy(Vector3(x,0,z),nil,p,0) then return false end
 if pc.ismastersim then pc:OnRemoteControllerActionButtonDeploy(e,Vector3(x,0,z),0,true)
 elseif RPC.ControllerActionButtonDeploy then SendRPCToServer(RPC.ControllerActionButtonDeploy,e,x,z,0,true,nil,false)
 else return false end
 return true
end
local function pickup(pc,e,done)
 local n=e.prefab;local before=count(n)
 if not pick(pc,e,ACTIONS.PICKUP) then return false end
 wait('Pick '..n,function() return count(n)>before end,done,7);return true
end
local step
if k=='speed' then
 -- No food/farm/fishing dependencies and no task-wide movement lock.
 local fast={cane=true,orangestaff=true}
 local lamps={torch=true,lantern=true,lighter=true,nightstick=true,thurible=true}
 step=function(pc,i,d)
  if busyjob() or farmactive() then status('Other task');return end
  if pc:IsBusy() or pc:IsDoingOrWorking() or combat() or i:GetActiveItem() then status('Hands busy / combat');return end
  local h=hand(i);local a=p:GetBufferedAction()
  if a and a.action~=ACTIONS.WALKTO then return end
  if moving(pc) then
   d.stopped=nil
   if h and fast[h.prefab] then status('Running');return end
   if d.swapped and GetTime()>(d.grace or 0) then d.manual=true;d.swapped=nil;d.old=nil end
   if d.manual then status('Manual equip');return end
   if (h and lamps[h.prefab]) or TheWorld.state.isnight then status('Keep light');return end
   local e=find('cane') or find('orangestaff')
   if not e then status('Need cane');return end
   if d.swapped then return end
   d.old=h;d.swapped=e;d.grace=GetTime()+2;equip(i,e)
  else
   d.stopped=d.stopped or GetTime()
   if GetTime()-d.stopped<.65 then return end
   if d.swapped and h==d.swapped and d.old and d.old:IsValid() then
    for _,e in ipairs(items()) do if e==d.old then equip(i,e);break end end
   end
   d.old=nil;d.swapped=nil;d.manual=nil;status('Walk to start')
  end
 end
elseif k=='heal' then
 local foods={potato_cooked=20,tomato_cooked=20,dragonpie=40,mashedpotatoes=20,trailmix=30,fruitmedley=20,perogies=40,fishsticks=40,waffles=60,butterflymuffin=20,honeynuggets=20,honeyham=30,asparagussoup=20}
 local vegetarian={potato_cooked=true,tomato_cooked=true,dragonpie=true,mashedpotatoes=true,trailmix=true,fruitmedley=true,waffles=true,butterflymuffin=true,asparagussoup=true}
 step=function(pc,i,d)
  if p.prefab=='wormwood' or p.prefab=='warly' then stop('Special diet unsupported');return end
  local h=p.replica.health;if not h then status('No health data');return end
  local mx=h:MaxWithPenalty();local hp=h:GetCurrent();if mx<=0 then return end
  if hp/mx<=.35 then d.healing=true elseif hp/mx>=.70 then d.healing=false end
  if not d.healing then status('HP '..math.floor(hp/mx*100)..'%');return end
  if busyjob() or not idle(pc,i) then status('Waiting to eat');return end
  local best,score;local picker=p.components.playeractionpicker
  for _,e in ipairs(items()) do
   local value=foods[e.prefab];local f=freshness(e)
   if value and (p.prefab~='wurt' or vegetarian[e.prefab]) and f and f>.52 then
    local ok=false
    for _,a in ipairs(picker:GetInventoryActions(e,true) or {}) do if a.action==ACTIONS.EAT then ok=true end end
    for _,a in ipairs(picker:GetInventoryActions(e,false) or {}) do if a.action==ACTIONS.EAT then ok=true end end
    local v=math.min(mx-hp,value)-math.max(0,value-(mx-hp))*.5
    if ok and (not score or v>score) then best,score=e,v end
   end
  end
  if not best then status('Need fresh healing food');return end
  local check=confirmitem(best)
  if pc.ismastersim then p.components.inventory:ControllerUseItemOnSelfFromInvTile(best,ACTIONS.EAT.code,ACTIONS.EAT.mod_name)
  elseif RPC.ControllerUseItemOnSelfFromInvTile then SendRPCToServer(RPC.ControllerUseItemOnSelfFromInvTile,ACTIONS.EAT.code,best,ACTIONS.EAT.mod_name)
  else stop('EAT RPC missing');return end
  wait('Eat '..best.prefab,function() return check() or h:GetCurrent()>hp end,nil,6)
 end
elseif k=='fishing' then
 step=function(pc,i,d)
  local rod=hand(i);local r=rod and rod.replica.fishingrod
  if not r then
   if not idle(pc,i) then status('Waiting');return end
   local e=find('fishingrod');if not e then stop('Need pond rod');return end
   equip(i,e);return
  end
  local target=r:GetTarget()
  if target and target:IsValid() then
   d.cast=true
   if r:HasCaughtFish() then status('Catch animation');return end
   local bite=p:HasTag('nibble') or (p.AnimState and (p.AnimState:IsCurrentAnimation('bite_light_pre') or p.AnimState:IsCurrentAnimation('bite_light_loop')))
   if r:HasHookedFish() or bite then
    if GetTime()>=(d.reel or 0) and not pc:IsBusy() then
     if scene(pc,rod,target,ACTIONS.REEL) then d.reel=GetTime()+.4;status(r:HasHookedFish() and 'Reel' or 'Hook') end
    end
   else status('Waiting bite') end
   return
  end
  if not idle(pc,i) then return end
  if d.cast then
   local drop=near(4,function(e) return (e.prefab=='pondfish' or e.prefab=='pondeel' or e.prefab=='fish') and e:HasTag('_inventoryitem') end)
   if drop and pickup(pc,drop,function() d.cast=false end) then return end
   d.cast=false
  end
  if i:IsFull() then stop('Inventory full');return end
  if TheWorld.state.isnight then status('Night');return end
  local pond=d.pond or near(6,function(e) return e:HasTag('fishable') and (e.prefab=='pond' or e.prefab=='pond_mos' or e.prefab=='pond_cave') end)
  if not pond or not pond:IsValid() or p:GetDistanceSqToInst(pond)>49 then stop('Stand near pond');return end
  d.pond=pond
  if scene(pc,rod,pond,ACTIONS.FISH) then wait('Casting',function() return rod:IsValid() and r:GetTarget()==pond end,nil,8)
  else stop('FISH RPC missing') end
 end
elseif k=='bird' then
 local crops={carrot=true,corn=true,potato=true,tomato=true,asparagus=true,eggplant=true,pumpkin=true,watermelon=true,dragonfruit=true,durian=true,garlic=true,onion=true,pepper=true,pomegranate=true}
 step=function(pc,i,d)
  if not idle(pc,i) then status('Waiting');return end
  local cage=d.cage or near(6,function(e) return e.prefab=='birdcage' and e:HasTag('trader') end)
  if not cage or not cage:IsValid() or not cage:HasTag('trader') or p:GetDistanceSqToInst(cage)>49 then stop('Need occupied cage');return end
  d.cage=cage;d.trades=d.trades or 0
  if d.seed then
   local x,_,z=cage.Transform:GetWorldPosition()
   local drop=near(3,function(e) return e.prefab==d.seed and e:HasTag('_inventoryitem') end,x,z)
   if drop and pickup(pc,drop,function() d.seed=nil end) then return end
   if GetTime()>d.untiltime then stop('No seed dropped') else status('Wait seed') end
   return
  end
  if i:IsFull() then stop('Inventory full');return end
  if d.trades>=24 then stop('24 trades done');return end
  local best,score
  for _,e in ipairs(items()) do
   local n=e.prefab;local f=freshness(e)
   if crops[n] and f and f>.25 then
    local v=math.min(count(n)-8,16-count(n..'_seeds'))
    if v>0 and (not score or v>score) then best,score=e,v end
   end
  end
  if not best then stop('Keep 8 veg / 16 seeds');return end
  local n=best.prefab;local check=confirmitem(best)
  if scene(pc,best,cage,ACTIONS.GIVE) then wait('Give '..n,check,function() d.trades=d.trades+1;d.seed=n..'_seeds';d.untiltime=GetTime()+7 end,7)
  else stop('GIVE RPC missing') end
 end
elseif k=='forest' then
 local function seedof(e)
  local n=e.prefab or ''
  if n:find('^evergreen') and not n:find('sparse',1,true) then return 'pinecone' end
  if n:find('^deciduoustree') then return 'acorn' end
  if n:find('^twiggy') then return 'twiggy_nut' end
 end
 local function tree(e)
  if not seedof(e) or e:HasTag('burnt') or e:HasTag('monster') or e:HasTag('leif') then return false end
  if e:HasTag('stump') then return true end
  return e:HasTag('CHOP_workable') and not e.prefab:find('_short',1,true) and not (e.AnimState and e.AnimState:IsCurrentAnimation('idle_short'))
 end
 step=function(pc,i,d)
  if not idle(pc,i) then return end
  if i:IsFull() then stop('Inventory full');return end
  if not d.x then local a,_,c=p.Transform:GetWorldPosition();d.x,d.z=a,c;d.done=0;d.visited={} end
  local x,_,z=p.Transform:GetWorldPosition()
  if (x-d.x)^2+(z-d.z)^2>121 then stop('Left forest area');return end
  if d.done>=12 then stop('12 trees done');return end
  if not d.t then
   local e=near(7,function(q) if not tree(q) then return false end;local a,_,c=q.Transform:GetWorldPosition();return not d.visited[string.format('%.1f,%.1f',a,c)] end,d.x,d.z)
   if not e then stop('No trees nearby');return end
   local a,_,c=e.Transform:GetWorldPosition();d.t={e=e,x=a,z=c,seed=seedof(e),hits=0}
  end
  local t=d.t;local e=t.e
  if e:IsValid() then
   if e:HasTag('monster') or e:HasTag('burning') then stop('Unsafe tree');return end
   local stump=e:HasTag('stump')
   local ok=tool(i,stump and 'DIG_tool' or 'CHOP_tool')
   if ok==nil then stop(stump and 'Need shovel' or 'Need axe');return end
   if not ok then return end
   if t.hits>=35 then stop('Tree not progressing');return end
   if pick(pc,e,stump and ACTIONS.DIG or ACTIONS.CHOP) then
    t.hits=t.hits+1;S.next=GetTime()+.8;status(stump and 'Dig' or 'Chop')
    if stump then wait('Dig stump',function() return not e:IsValid() end,nil,8) end
   else stop('Work unavailable') end
   return
  end
  local loot=near(3,function(q) return (q.prefab=='log' or q.prefab=='twigs' or q.prefab==t.seed) and q:HasTag('_inventoryitem') end,t.x,t.z)
  if loot and pickup(pc,loot) then return end
  local seed=find(t.seed)
  if not seed then stop('Need '..t.seed);return end
  local check=confirmitem(seed)
  if deploy(pc,seed,t.x,t.z) then wait('Replant',check,function() d.visited[string.format('%.1f,%.1f',t.x,t.z)]=true;d.t=nil;d.done=d.done+1 end,8)
  else stop('Replant blocked') end
 end
elseif k=='fertilize' then
 local defs
 local levels={0,1,25,50,100}
 local function nutrients(e)
  if not e.nutrientlevels then return end
  local v=e.nutrientlevels:value();if type(v)~='number' then return end
  local a={};for j=1,3 do local n=math.floor(v/8^(j-1))%8;if n<1 or n>5 then return end;a[j]=levels[n] end
  return a
 end
 local allowed={poop=true,guano=true,compost=true,spoiled_food=true,spoiled_fish=true,spoiled_fish_small=true,rottenegg=true,fertilizer=true,soil_amender_fermented=true}
 step=function(pc,i,d)
  if not idle(pc,i) then status('Waiting');return end
  d.used=d.used or 0;if d.used>=12 then stop('12 applications done');return end
  local x,y,z=p.Transform:GetWorldPosition();local m=TheWorld.Map
  if not d.mode then d.mode=m:GetTileAtPoint(x,y,z)==WORLD_TILES.FARMING_SOIL and 'soil' or 'plants';d.x,d.z=x,z end
  if (x-d.x)^2+(z-d.z)^2>100 then stop('Left plot');return end
  if d.mode=='plants' then
   local e=near(6,function(q) return q:HasTag('barren') and (q.prefab=='grass' or q.prefab=='berrybush' or q.prefab=='berrybush2' or q.prefab=='berrybush_juicy') end,d.x,d.z)
   if not e then stop('No barren plants');return end
   local f=find('spoiled_food') or find('poop') or find('guano') or find('compost') or find('fertilizer')
   if not f then stop('Need fertilizer');return end
   if scene(pc,f,e,ACTIONS.FERTILIZE) then wait('Fertilize plant',function() return e:IsValid() and not e:HasTag('barren') end,function() d.used=d.used+1 end,7)
   else stop('FERTILIZE RPC missing') end
   return
  end
  defs=defs or require('prefabs/fertilizer_nutrient_defs').FERTILIZER_DEFS
  local best,soil,score,old;local seen=0;local low=0
  for _,e in ipairs(TheSim:FindEntities(d.x,0,d.z,6,nil,{'INLIMBO'})) do
   if e.prefab=='nutrients_overlay' and e:IsValid() then
    local a,b,c=e.Transform:GetWorldPosition()
    if m:GetTileAtPoint(a,b,c)==WORLD_TILES.FARMING_SOIL then
     local l=nutrients(e)
     if l then
      seen=seen+1;for j=1,3 do if l[j]<25 then low=low+1 end end
      for _,f in ipairs(items()) do
       local def=allowed[f.prefab] and defs[f.prefab]
       if def and f.replica.inventoryitem:CanDeploy(Vector3(a,0,c),nil,p,0) then
        local v=0;for j=1,3 do v=v+math.min(math.max(0,25-l[j]),def.nutrients[j] or 0) end
        if v>0 and (not score or v>score) then best,soil,score,old=f,e,v,e.nutrientlevels:value() end
       end
      end
     end
    end
   end
  end
  if seen==0 then stop('No nutrient data');return end
  if not best then stop(low==0 and 'Soil OK' or 'Need matching fertilizer');return end
  local a,_,c=soil.Transform:GetWorldPosition();local check=confirmitem(best)
  if deploy(pc,best,a,c) then wait('Fertilize soil',function() return check() or (soil:IsValid() and soil.nutrientlevels:value()~=old) end,function() d.used=d.used+1 end,7)
  else stop('Soil deploy blocked') end
 end
end
-- The six independent tasks are not started until their own button is pressed.
S.task=p:DoPeriodicTask(k=='fishing' and .12 or .25,function()
 if not valid() or not S.active then return end
 local ok,err=pcall(function()
  if GetTime()<S.next then return end
  local pc,i,why=context()
  if not pc then status(why);return end
  if S.pending then
   local q=S.pending
   if q.check() then S.pending=nil;if q.done then q.done() end;S.next=GetTime()+.25
   elseif GetTime()>=q.deadline then stop(q.label..' not confirmed') end
   return
  end
  if k~='heal' and k~='speed' and farmactive() then status('Stop AUTO FARM');return end
  if k~='speed' and k~='heal' and combat() then status('Combat');return end
  step(pc,i,S.data)
 end)
 if not ok then stop('Error: see chat');msg(err) end
end,0)
msg('Installed 1.7.11; tap icon')
end
