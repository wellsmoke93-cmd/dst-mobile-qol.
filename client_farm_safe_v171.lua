-- Client QoL 1.7.1: farm-aware gather. No remote console commands.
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
  local c=p.HUD.controls;local root=c:AddChild(Widget('EnemyHitRangeRings'));Q[k..'root']=root
  root:SetPosition(0,0,0);root:SetClickable(false);root:Hide()
  pcall(function() root:MoveToBack() end)
  local MAX,N=4,64
  local segments,targets={},{};local nextscan=0
  local hitkeys={spider_warrior='SPIDER_WARRIOR_HIT_RANGE',spider_dropper='SPIDER_WARRIOR_HIT_RANGE',spider_moon='SPIDER_WARRIOR_HIT_RANGE',spider_spitter='SPIDER_SPITTER_HIT_RANGE',spider_water='SPIDER_WATER_HIT_RANGE',beequeen='BEEQUEEN_HIT_RANGE',lavae='LAVAE_HIT_RANGE',stalker='STALKER_HIT_RANGE',stalker_forest='STALKER_HIT_RANGE',stalker_atrium='STALKER_HIT_RANGE',dragonfly='DRAGONFLY_HIT_RANGE',klaus='KLAUS_HIT_RANGE'}
  local function hitrange(e)
   local comp=e.components and e.components.combat
   if comp and comp.GetHitRange then local ok,r=pcall(comp.GetHitRange,comp);if ok and type(r)=='number' and r>.1 and r<40 then return r end end
   local r=e.replica and e.replica.combat;if not r then return nil end
   local ok,n=pcall(function() return r:GetAttackRangeWithWeapon() end)
   if (not ok or type(n)~='number') and r._attackrange then ok,n=pcall(function() return r._attackrange:value() end) end
   if not ok or type(n)~='number' or n<=.1 or n>=40 then return nil end
   local key=hitkeys[e.prefab];local h=key and TUNING[key]
   if type(h)=='number' then
    if e.prefab=='dragonfly' then h=math.max(h,TUNING.DRAGONFLY_FIRE_HIT_RANGE or h)
    elseif e.prefab=='klaus' then local base=TUNING.KLAUS_ATTACK_RANGE;if type(base)=='number' and base>0 then h=h*n/base end end
    return h
   end
   return n
  end
  local function alive(e)
   if not e or not e:IsValid() or e:HasTag('INLIMBO') or e:HasTag('dead') or e:HasTag('corpse') then return false end
   local h=e.replica and e.replica.health;return not (h and h.IsDead and h:IsDead())
  end
  local function targetof(e)
   local r=e.replica and e.replica.combat
   if r and r.GetTarget then local ok,t=pcall(r.GetTarget,r);if ok then return t end end
  end
  for i=1,MAX*N do local d=root:AddChild(Image('images/global.xml','square.tex'));d:SetClickable(false);d:Hide();segments[i]=d end
  local function scan()
   targets={};local x,y,z=p.Transform:GetWorldPosition();local mine=targetof(p)
   for _,e in ipairs(TheSim:FindEntities(x,y,z,24,{'_combat'},{'INLIMBO','NOCLICK','player','FX','DECOR','companion','wall','abigail'})) do
    if e~=p and alive(e) and e.entity:IsVisible() then
     local aggro=targetof(e)==p or mine==e
     if aggro or e:HasTag('hostile') or e:HasTag('monster') or e:HasTag('epic') then
      local radius=hitrange(e)
      if radius then targets[#targets+1]={e=e,r=radius,aggro=aggro,d=p:GetDistanceSqToInst(e)} end
     end
    end
   end
   table.sort(targets,function(a,b) if a.aggro~=b.aggro then return a.aggro end;return a.d<b.d end)
  end
  local function angle(y,x)
   if math.atan2 then return math.atan2(y,x) end
   if x>0 then return math.atan(y/x) elseif x<0 then return math.atan(y/x)+(y>=0 and math.pi or -math.pi) else return y>=0 and math.pi/2 or -math.pi/2 end
  end
  local function draw()
   if not playing() then root:Hide();return end
   root:Show();local now=GetTime();if now>=nextscan then scan();nextscan=now+.25 end
   local wp=root:GetWorldPosition();local sc=c:GetScale().x
   if not wp or not sc or math.abs(sc)<.001 then root:Hide();return end
   local sw,sh=TheSim:GetScreenSize();local px,py,pz=p.Transform:GetWorldPosition()
   local pad=p:GetPhysicsRadius(0) or 0;local count=0
   for i=1,math.min(MAX,#targets) do
    local t=targets[i];local e=t.e
    if alive(e) and e.entity:IsVisible() then
     local x,y,z=e.Transform:GetWorldPosition();local radius=t.r+pad
     local dx,dy,dz=px-x,py-y,pz-z
     local inside=dx*dx+dy*dy+dz*dz<=radius*radius
     local rr,gg,bb=.28,.95,.32;if inside then rr,gg,bb=1,.12,.10 end
     local a0,b0=TheSim:GetScreenPos(x+radius,y+.035,z)
     for j=1,N do
      local theta=j*2*math.pi/N
      local a1,b1=TheSim:GetScreenPos(x+radius*math.cos(theta),y+.035,z+radius*math.sin(theta))
      if a0 and b0 and a1 and b1 then
       local mx,my=(a0+a1)/2,(b0+b1)/2;local vx,vy=a1-a0,b1-b0
       local len=math.sqrt(vx*vx+vy*vy)
       if mx>-40 and mx<sw+40 and my>-40 and my<sh+40 and len>0 and len<150 then
        count=count+1;local d=segments[count]
        d:SetPosition((mx-wp.x)/sc,(my-wp.y)/sc,0)
        d:ScaleToSize(len/math.abs(sc)+1.2,3.2/math.abs(sc));d:SetRotation(angle(vy,vx)*180/math.pi)
        d:SetTint(rr,gg,bb,.80);d:Show()
       end
      end
      a0,b0=a1,b1
     end
    end
   end
   for j=count+1,#segments do segments[j]:Hide() end
  end
  tick(k,.05,function() local ok,err=pcall(draw);if not ok then root:Hide();error(err) end end)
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
  local t=label(w,30,0,23,'Gather OFF');local mode=0;local lasttarget,lasttime;local modes={'OFF','ITEMS','PLANTS','ALL'};local attempts={}
  local function toggle() if edit() then return end;mode=(mode+1)%4;attempts={};t:SetString('Gather '..modes[mode+1]);if mode>0 then t:SetColour(.58,1,.46,1) else t:SetColour(.98,.91,.77,1) end end
  b:SetOnClick(toggle);show(w,true)
  tick(k,.45,function()
   if mode==0 or not playing() then return end
   local farm=p._mq7;if farm and (farm.tilling or (farm.farmmode or 0)>0) then return end
   local inv=inventory();local pc=p.components.playercontroller
   if not inv or not pc or not pc:IsEnabled() or pc.placer or pc.deployplacer or pc:IsBusy() or pc:IsDoingOrWorking() or pc.directwalking or inv:GetActiveItem() or inv:IsHeavyLifting() or inv:IsFull() or p:GetBufferedAction() then return end
   if p.replica.rider and p.replica.rider:IsRiding() then return end
   local combat=p.replica.combat;if combat and combat:GetTarget() then return end
   local x,y,z=p.Transform:GetWorldPosition();local best,dist
   for _,e in ipairs(TheSim:FindEntities(x,y,z,6,nil,{'INLIMBO','NOCLICK','DECOR','FX','player','irreplaceable','burning'},{'_inventoryitem','pickable'})) do
    if e:IsValid() and e.entity:IsVisible() and (not attempts[e.GUID] or GetTime()>=attempts[e.GUID]) and not (e==lasttarget and lasttime and GetTime()-lasttime<2) then
     local d=p:GetDistanceSqToInst(e)
     if not dist or d<dist then
      local a=pc:GetActionButtonAction(e)
      if a and a.target==e and ((a.action==ACTIONS.PICKUP and (mode==1 or mode==3)) or (a.action==ACTIONS.PICK and (mode==2 or mode==3))) then best,dist=a,d end
     end
    end
   end
   if not best then return end
   lasttarget,lasttime=best.target,GetTime();attempts[best.target.GUID]=lasttime+3
   for id,untiltime in pairs(attempts) do if untiltime<lasttime then attempts[id]=nil end end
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
