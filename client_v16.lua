-- Client QoL 1.6. No remote console commands.
return function(k,on)
 local p=assert(ThePlayer,'Enter world first');local Q=p._mq6 or {};p._mq6=Q
 local Widget=require('widgets/widget');local Text=require('widgets/text');local Image=require('widgets/image')
 local function say(m) Networking_SystemMessage('Client QoL: '..m) end
 local function stop(key) if Q[key] then Q[key]:Cancel();Q[key]=nil end end
 local function valid(w) return w and w.inst and w.inst:IsValid() end
 local function clear(key)
  stop(key..'task');local w=Q[key..'root'];if valid(w) then w:Kill() end
  Q[key..'root']=nil;p['_mq4local'..key]=nil
 end
 local function tick(key,interval,fn)
  stop(key..'task')
  Q[key..'task']=p:DoPeriodicTask(interval,function() local ok,e=pcall(fn);if not ok then stop(key..'task');say(key..': '..tostring(e)) end end,0)
 end
 local function edit() return rawget(_G,'MW_BP_SCREEN')~=nil end
 local function show(w,v) w._mq4present=not not v;if v or edit() then w:Show() else w:Hide() end end
 local function playing() return TheFrontEnd:GetActiveScreen()==p.HUD and not p:HasTag('playerghost') and not edit() end
 local function register(w,key)
  p[key]=w;w.MW_bs=1
  TheSim:GetPersistentString('mw_bp_pos',function(ok,s)
   if not ok or not s or p[key]~=w or not valid(w) then return end
   for l in s:gmatch('[^\n]+') do local n,x,y=l:match('^([^=]+)=([%-%d%.]+),([%-%d%.]+)$');if n==key and tonumber(x) and tonumber(y) then w:SetPosition(tonumber(x),tonumber(y),0);break end end
  end)
  TheSim:GetPersistentString('mw_bp_mult',function(ok,s)
   if not ok or not s or p[key]~=w or not valid(w) then return end
   for l in s:gmatch('[^\n]+') do local n,m=l:match('^([^=]+)=([%d%.]+)$');if n==key and tonumber(m) then m=math.max(.4,math.min(2.5,tonumber(m)));w.MW_mult=m;w:SetScale(m,m,m);break end end
  end)
 end
 local function panel(key,x,y)
  local root=p.HUD:AddChild(Widget('Local'..key..'Anchor'));root:SetHAnchor(ANCHOR_RIGHT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0)
  local w=root:AddChild(Widget('Local'..key));w:SetPosition(x,y,0);Q[key..'root']=root
  register(w,'_mq4local'..key);return w
 end
 local function image(w,n,x,y,s)
  local im=w:AddChild(Image('images/hud.xml','equip_slot.tex'));im:SetPosition(x,y,0);im:ScaleToSize(s+10,s+10);im:SetClickable(false)
  local art=w:AddChild(Image('images/ui.xml','white.tex'));art:SetPosition(x,y,0);art:SetClickable(false);art:Hide()
  local function set(n)
   local ok=pcall(function() local t=n..'.tex';art:SetTexture(GetInventoryItemAtlas(t),t);art:ScaleToSize(s,s);art:Show() end)
   if not ok then art:Hide() end
  end
  set(n);return set
 end
 local function label(w,x,y,size,txt)
  local t=w:AddChild(Text(NUMBERFONT,size,txt));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(.98,.91,.77,1);return t
 end
 local function fmt(t) t=math.max(0,math.ceil(t));return string.format('%d:%02d',math.floor(t/60),t%60) end
 local function inventory() return p.replica.inventory end
 local function pct(i)
  if not i then return nil end
  local c=i.replica and i.replica.inventoryitem and i.replica.inventoryitem.classified
  if c and c.percentused then local n=c.percentused:value();if n>=0 and n<=100 then return n/100 end end
  return nil
 end
 local function items(inv,fn)
  for _,i in pairs(inv:GetItems() or {}) do fn(i) end
  local bag=inv:GetOverflowContainer();if bag then for _,i in pairs(bag:GetItems() or {}) do fn(i) end end
 end
 clear(k)
 if k=='rarity' and Q.raritymarks then for _,w in pairs(Q.raritymarks) do if valid(w) then w:Kill() end end;Q.raritymarks=nil end
 if not on then say(k..' off');return end
 if k=='localburn' then
  local w=panel(k,-305,-207);w:SetClickable(false);local set=image(w,'lantern',-73,0,40);local t=label(w,24,0,25,'Light ~ --:--')
  local keys={lantern='LANTERN_LIGHTTIME',torch='TORCH_FUEL',minerhat='MINERHAT_LIGHTTIME'}
  local previous
  tick(k,.5,function()
   local inv=inventory();local exact=p._mq4 and p._mq4.fire
   if exact and exact._mq4present then show(w,false);return end
   local i=inv and inv:GetEquippedItem(EQUIPSLOTS.HANDS)
   if not i or not keys[i.prefab] then i=inv and inv:GetEquippedItem(EQUIPSLOTS.HEAD) end
   local n=i and keys[i.prefab];local f=n and pct(i);local base=n and TUNING[n]
   if f==nil or not base then show(w,false);return end
   if previous~=i.prefab then previous=i.prefab;set(previous) end
   t:SetString('~ '..fmt(f*base));if f<=.15 then t:SetColour(1,.38,.28,1) else t:SetColour(.98,.91,.77,1) end
   show(w,true)
  end)
 elseif k=='day' then
  local w=panel(k,-305,-121);w:SetClickable(false);local set=image(w,'torch',-73,0,40);local t=label(w,25,0,23,'Day --:--')
  local old
  tick(k,.5,function()
   if TheWorld:HasTag('cave') then show(w,false);return end
   local phase=TheWorld.state.phase;local clock=(TheWorld.net and TheWorld.net.components and TheWorld.net.components.clock) or TheWorld.components.clock
   if not clock or not clock.GetTimeUntilPhase then show(w,false);return end
   local nextphase=phase=='day' and 'dusk' or phase=='dusk' and 'night' or 'day'
   local seconds=clock:GetTimeUntilPhase(nextphase)
   if type(seconds)~='number' then show(w,false);return end
   if old~=nextphase then old=nextphase;set(nextphase=='night' and 'lantern' or 'torch') end
   t:SetString(({day='Dawn',dusk='Dusk',night='Night'})[nextphase]..' '..fmt(seconds));show(w,true)
  end)
 elseif k=='range' then
  local w=panel(k,-305,-293);w:SetClickable(false);local set=image(w,'spear',-73,0,40);local t=label(w,25,0,23,'Range --')
  local last
  tick(k,.35,function()
   local inv=inventory();local combat=p.replica.combat
   local i=inv and inv:GetEquippedItem(EQUIPSLOTS.HANDS)
   if not i or not i:HasTag('weapon') or not combat or not combat.GetAttackRangeWithWeapon then show(w,false);return end
   local n=combat:GetAttackRangeWithWeapon()
   if type(n)~='number' then show(w,false);return end
   if last~=i.prefab then last=i.prefab;set(last) end
   t:SetString(string.format('Range %.1f',n));show(w,true)
  end)
 elseif k=='armor' then
  local rank={armorruins=100,ruinshat=100,armor_lunarplant=95,lunarplanthat=95,armor_voidcloth=95,voidclothhat=95,armormarble=90,footballhat=80,armorwood=80,wathgrithrhat=80,armordragonfly=85,armorskeleton=95,armorgrass=60,armorslurper=60,beehat=50,antlionhat=50}
  local last=0
  tick(k,.25,function()
   if not playing() or GetTime()-last<2 then return end
   local combat=p.replica.combat;local inv=inventory();if not combat or not inv or inv:GetActiveItem() or inv:IsHeavyLifting() then return end
   local target=combat:GetTarget()
   local attacking=p:HasTag('attack') or (p.sg and p.sg:HasStateTag('attack'))
   if not attacking or not target or not target:IsValid() then return end
   local best,score
   items(inv,function(i)
    local r=rank[i.prefab];local e=i.replica and i.replica.equippable
    if r and e and (not e.IsRestricted or not e:IsRestricted(p)) and (pct(i) or 1)>.05 then
     local slot=e:EquipSlot()
     if (slot==EQUIPSLOTS.HEAD or slot==EQUIPSLOTS.BODY) and not inv:GetEquippedItem(slot) and (not score or r>score) then best,score=i,r end
    end
   end)
   if best then last=GetTime();inv:EquipActionItem(best) end
  end)
 elseif k=='rarity' then
  local rare={thulecite=true,thulecite_pieces=true,purplegem=true,bluegem=true,redgem=true,orangegem=true,yellowgem=true,greengem=true,opalpreciousgem=true,gears=true,moonglass=true,purebrilliance=true,dreadstone=true,horrorfuel=true,nightmarefuel=true,dragon_scales=true,shroom_skin=true,bearger_fur=true,deerclops_eyeball=true,malbatross_beak=true,mandrake=true,livinglog=true,royal_jelly=true}
  local epic={opalpreciousgem=true,dragon_scales=true,shroom_skin=true,bearger_fur=true,deerclops_eyeball=true,malbatross_beak=true,mandrake=true,royal_jelly=true,purebrilliance=true,dreadstone=true}
  Q.raritymarks=setmetatable({},{__mode='k'})
  tick(k,1,function()
   local seen={}
   local function visit(w,d)
    if not w or seen[w] or d>12 then return end;seen[w]=true
    if w.name=='ItemTile' and w.item and w.item:IsValid() then
     local n=w.item.prefab;local m=Q.raritymarks[w]
     if rare[n] then
      if not valid(m) then m=w:AddChild(Text(NUMBERFONT,25,'*'));m:SetPosition(-20,21,0);m:SetClickable(false);Q.raritymarks[w]=m end
      if epic[n] then m:SetColour(1,.76,.22,1) else m:SetColour(.60,.82,1,1) end;m:Show()
     elseif valid(m) then m:Hide() end
     return
    end
    for c in pairs(w.children or {}) do if type(c)=='table' then visit(c,d+1) end end
   end
   visit(p.HUD.controls or p.HUD,0)
  end)
 elseif k=='gather' then
  local w=panel(k,-305,-385);local IB=require('widgets/imagebutton');local b=w:AddChild(IB('images/hud.xml','equip_slot.tex','equip_slot.tex','equip_slot.tex'));b:SetScale(1.05);b:SetPosition(-63,0,0)
  local art=b:AddChild(Image(GetInventoryItemAtlas('cutgrass.tex'),'cutgrass.tex'));art:ScaleToSize(44,44);art:SetClickable(false)
  local t=label(w,30,0,23,'Gather OFF');local enabled=false;local lasttarget,lasttime
  local function toggle() enabled=not enabled;t:SetString(enabled and 'Gather ON' or 'Gather OFF');if enabled then t:SetColour(.58,1,.46,1) else t:SetColour(.98,.91,.77,1) end end
  b:SetOnClick(toggle);show(w,true)
  tick(k,.45,function()
   if not enabled or not playing() then return end
   local inv=inventory();local pc=p.components.playercontroller
   if not inv or not pc or pc.placer or pc:IsBusy() or pc:IsDoingOrWorking() or pc.directwalking or inv:GetActiveItem() or inv:IsHeavyLifting() or inv:IsFull() or p:GetBufferedAction() then return end
   if p.replica.rider and p.replica.rider:IsRiding() then return end
   local combat=p.replica.combat;if combat and combat:GetTarget() then return end
   local x,y,z=p.Transform:GetWorldPosition();local best,dist
   for _,e in ipairs(TheSim:FindEntities(x,y,z,6,nil,{'INLIMBO','NOCLICK','DECOR','FX','player','irreplaceable','burning'},{'_inventoryitem','pickable'})) do
    if e:IsValid() and e.entity:IsVisible() and not (e==lasttarget and lasttime and GetTime()-lasttime<2) then
     local d=p:GetDistanceSqToInst(e)
     if not dist or d<dist then
      local a=pc:GetActionButtonAction(e)
      if a and (a.action==ACTIONS.PICKUP or a.action==ACTIONS.PICK) then best,dist=a,d end
     end
    end
   end
   if not best then return end
   lasttarget,lasttime=best.target,GetTime()
   -- Normal game action path (same as the player's action button).
   if pc.ismastersim then pc.locomotor:PushAction(best,true)
   elseif pc.locomotor==nil then
    if best.action.pre_action_cb then best.action.pre_action_cb(best) end
    pc:RemoteActionButton(best,true)
   elseif pc:CanLocomote() then
    best.preview_cb=function() pc:RemoteActionButton(best,true) end
    pc.locomotor:PreviewAction(best,true)
   end
  end)
 else error('Unknown client feature '..tostring(k)) end
 say(k..' enabled')
end
