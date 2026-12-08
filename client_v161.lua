-- Client QoL 1.6.1: enemy rings and separate gathering modes.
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
  local root=p.HUD:AddChild(Widget('Local'..key..'Anchor'));root:SetHAnchor(key=='gather' and ANCHOR_RIGHT or ANCHOR_LEFT);root:SetVAnchor(key=='gather' and ANCHOR_MIDDLE or ANCHOR_TOP);root:SetPosition(0,0,0)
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
  local w=panel(k,150,-55);w:SetClickable(false);local set=image(w,'lantern',-73,0,40);local t=label(w,24,0,25,'Light ~ --:--')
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
   local rate=i.prefab=='torch' and TheWorld.state.israining and (TUNING.TORCH_RAIN_RATE or 1.5) or 1;t:SetString('~ '..fmt(f*base/rate));if f<=.15 then t:SetColour(1,.38,.28,1) else t:SetColour(.98,.91,.77,1) end
   show(w,true)
  end)
 elseif k=='day' then
  local w=panel(k,150,-113);w:SetClickable(false);local set=image(w,'torch',-73,0,40);local t=label(w,25,0,23,'Day --:--')
  local old
  tick(k,.5,function()
   if TheWorld:HasTag('cave') then show(w,false);return end
   local phase=TheWorld.state.phase;local clock=(TheWorld.net and TheWorld.net.components and TheWorld.net.components.clock) or (TheWorld.components and TheWorld.components.clock)
   if not clock or not clock.GetTimeUntilPhase then show(w,false);return end
   local nextphase=phase=='day' and 'dusk' or phase=='dusk' and 'night' or 'day'
   local seconds=clock:GetTimeUntilPhase(nextphase)
   if phase=='day' and seconds==0 then nextphase='night';seconds=clock:GetTimeUntilPhase(nextphase) end
   if type(seconds)~='number' then show(w,false);return end
   if old~=nextphase then old=nextphase;set(nextphase=='night' and 'lantern' or 'torch') end
   t:SetString(({day='Dawn',dusk='Dusk',night='Night'})[nextphase]..' '..fmt(seconds));show(w,true)
  end)
 elseif k=='range' then
  local controls=p.HUD.controls;local r=controls:AddChild(Widget('EnemyRange'));Q[k..'root']=r;r:SetClickable(false)
  pcall(function() r:MoveToBack() end)
  local dots,targets={},{};local refresh=0
  local names={deerclops='DEERCLOPS',bearger='BEARGER',dragonfly='DRAGONFLY',moose='MOOSE',beequeen='BEEQUEEN',toadstool='TOADSTOOL',toadstool_dark='TOADSTOOL',spider_warrior='SPIDER_WARRIOR',spider_spitter='SPIDER_SPITTER',tallbird='TALLBIRD',warg='WARG',klaus='KLAUS',malbatross='MALBATROSS',crabking='CRABKING',hound='HOUND',firehound='HOUND',icehound='HOUND',spider='SPIDER',spiderqueen='SPIDERQUEEN',terrorbeak='TERRORBEAK',crawlinghorror='CRAWLINGHORROR'}
  local function radius(e)
   local base;local c=e.replica and e.replica.combat
   if c and c.GetAttackRangeWithWeapon then local ok,v=pcall(c.GetAttackRangeWithWeapon,c);if ok and type(v)=='number' and v>0 then base=v end end
   if not base then local key=names[e.prefab] or (e.prefab and e.prefab:upper());local v=key and TUNING[key..'_ATTACK_RANGE'];if type(v)=='number' and v>0 then base=v end end
   if not base then return nil end
   return math.min(20,base+(p.GetPhysicsRadius and p:GetPhysicsRadius(0) or .5))
  end
  local function dot(i)
   if not dots[i] then local d=r:AddChild(Image('images/global.xml','square.tex'));d:ScaleToSize(3,3);d:SetClickable(false);dots[i]=d end
   return dots[i]
  end
  tick(k,.10,function()
   if not playing() then for _,d in ipairs(dots) do d:Hide() end;return end
   if GetTime()>=refresh then
    refresh=GetTime()+.5;targets={}
    local x,y,z=p.Transform:GetWorldPosition()
    for _,e in ipairs(TheSim:FindEntities(x,y,z,18,{'_combat'},{'INLIMBO','player','companion','notarget','NOCLICK','wall','structure','abigail'},{'hostile','monster','epic'})) do
     local hp=e.replica and e.replica.health;local n=radius(e)
     if n and e:IsValid() and (not hp or not hp:IsDead()) and e.entity:IsVisible() then targets[#targets+1]={e=e,r=n,d=p:GetDistanceSqToInst(e)} end
    end
    table.sort(targets,function(a,b) return a.d<b.d end)
   end
   local wp=controls:GetWorldPosition();local sc=controls:GetScale().x;local sw,sh=TheSim:GetScreenSize();local i=0
   if not sc or sc<=0 then return end
   for j=1,math.min(3,#targets) do
    local q=targets[j];local e=q.e
    if e:IsValid() then
     local x,y,z=e.Transform:GetWorldPosition();local danger=p:GetDistanceSqToInst(e)<=q.r*q.r
     for a=0,47 do
      local ang=a*math.pi/24;local sx,sy=TheSim:GetScreenPos(x+q.r*math.cos(ang),0,z+q.r*math.sin(ang))
      if sx and sy and sx>=0 and sy>=0 and sx<=sw and sy<=sh then
       i=i+1;local d=dot(i);d:SetPosition((sx-wp.x)/sc,(sy-wp.y)/sc,0);d:SetTint(1,danger and .15 or .60,.13,danger and .85 or .55);d:Show()
      end
     end
    end
   end
   for j=i+1,#dots do dots[j]:Hide() end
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
      if not valid(m) then m=w:AddChild(Image('images/global.xml','square.tex'));m:ScaleToSize(9,9);m:SetPosition(-23,23,0);m:SetClickable(false);Q.raritymarks[w]=m end
      if epic[n] then m:SetTint(1,.76,.22,.95) else m:SetTint(.67,.43,1,.95) end;m:Show()
     elseif valid(m) then m:Hide() end
     return
    end
    for c in pairs(w.children or {}) do if type(c)=='table' then visit(c,d+1) end end
   end
   visit(p.HUD.controls or p.HUD,0)
  end)
 elseif k=='gather' then
  local w=panel(k,-150,-65);local IB=require('widgets/imagebutton');local b=w:AddChild(IB('images/hud.xml','equip_slot.tex','equip_slot.tex','equip_slot.tex'));b:SetScale(1.05);b:SetPosition(-63,0,0)
  local art=b:AddChild(Image(GetInventoryItemAtlas('cutgrass.tex'),'cutgrass.tex'));art:ScaleToSize(44,44);art:SetClickable(false)
  local t=label(w,-63,-47,19,'OFF');local mode=0;local lasttarget,lasttime
  local modes={'OFF','ITEMS','PLANTS','ALL'};local imgs={'cutgrass','twigs','berries','cutgrass'}
  local function toggle()
   mode=(mode+1)%4;t:SetString(modes[mode+1]);t:SetColour(mode==0 and .98 or .58,mode==0 and .91 or 1,mode==0 and .77 or .46,1)
   pcall(function() local tex=imgs[mode+1]..'.tex';art:SetTexture(GetInventoryItemAtlas(tex),tex);art:ScaleToSize(44,44) end)
  end
  b:SetOnClick(toggle);show(w,true)
  tick(k,.45,function()
   if mode==0 or not playing() then return end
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
      if a and a.target==e and ((a.action==ACTIONS.PICKUP and (mode==1 or mode==3)) or (a.action==ACTIONS.PICK and e:HasTag('pickable') and (mode==2 or mode==3))) then best,dist=a,d end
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
