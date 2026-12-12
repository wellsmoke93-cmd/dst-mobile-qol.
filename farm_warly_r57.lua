-- Farming & Warly QoL 1.7.1: confirmed action queue and spacing. Local-only. No privileged console commands.
return function(k,on)
 local p=assert(ThePlayer,'Enter world first');local Q=p._mq7 or {};p._mq7=Q
 local W=require('widgets/widget');local I=require('widgets/image');local T=require('widgets/text');local IB=require('widgets/imagebutton')
 local function say(s) s=tostring(s or "");if s:match(' off$') or s:find(' enabled',1,true) then return end;local log=rawget(_G,"MQ193_LOG");if log then log("Огород / рецепты",s) else print(s) end end
 local function valid(w) return w and w.inst and w.inst:IsValid() end
 local function kill(w) if valid(w) then w:Kill() end end
 local function stop(key) if Q[key] then Q[key]:Cancel();Q[key]=nil end end
 local function clear()
  stop(k..'task');kill(Q[k..'root']);kill(Q[k..'overlay']);Q[k..'root']=nil;Q[k..'overlay']=nil;p['_mq4farm'..k]=nil
 end
 local function tick(dt,fn)
  stop(k..'task');Q[k..'task']=p:DoPeriodicTask(dt,function() if ThePlayer~=p or not p:IsValid() then stop(k..'task');return end;local ok,e=pcall(fn);if not ok then if k=='till' then Q.tilling=false end;clear();say(k..': '..tostring(e)) end end,0)
 end
 local function editing() return rawget(_G,'MW_BP_SCREEN')~=nil end
 local function playing() return TheFrontEnd:GetActiveScreen()==p.HUD and not p:HasTag('playerghost') and not editing() end
 local function show(w,v) w._mq4present=not not v;local want=v or editing();if want then if w.shown==false then w:Show() end else if w.shown~=false then w:Hide() end end end
 local function register(w,key)
  p[key]=w;w.MW_bs=.84;w:SetScale(w.MW_bs,w.MW_bs,w.MW_bs)
  local restore=rawget(_G,"MQ4_HUD_RESTORE");if restore then restore(p,key,w);return end
  TheSim:GetPersistentString('mw_bp_pos',function(ok,s)
   if not ok or not s or p[key]~=w or not valid(w) then return end
   for l in s:gmatch('[^\n]+') do local n,x,y=l:match('^([^=]+)=([%-%d%.]+),([%-%d%.]+)$');if n==key and tonumber(x) and tonumber(y) then w:SetPosition(tonumber(x),tonumber(y),0);break end end
  end)
  TheSim:GetPersistentString('mw_bp_mult',function(ok,s)
   if not ok or not s or p[key]~=w or not valid(w) then return end
   for l in s:gmatch('[^\n]+') do local n,m=l:match('^([^=]+)=([%d%.]+)$');if n==key and tonumber(m) then m=math.max(.5,math.min(2.5,tonumber(m)));w.MW_mult=m;w:SetScale(w.MW_bs*m,w.MW_bs*m,w.MW_bs*m);break end end
  end)
 end
 local function panel(x,y,anchor)
  local r=p.HUD:AddChild(W('Farm'..k..'Anchor'));r:SetHAnchor(anchor or ANCHOR_LEFT);r:SetVAnchor(ANCHOR_BOTTOM);r:SetPosition(0,0,0);Q[k..'root']=r
  local w=r:AddChild(W('Farm'..k));w:SetPosition(x,y,0);register(w,'_mq4farm'..k);return w
 end
 local function text(w,s,x,y,n)
  local t=w:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,math.max(23,n or 23),s));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(1,.96,.91,1);return t
 end
 local function fit(t,width,height,size)
  local raw=t.SetString;local last
  function t:SetString(v)
   v=tostring(v or "");local loc=rawget(_G,"MQ57_FIT");if loc and loc(self,v,width,height,size,18,true) then return end
   if v==last then return end;last=v
   if self.ResetRegionSize then self:ResetRegionSize() end;self:SetSize(size);raw(self,v)
   local n=size;local a=self:GetRegionSize()
   while type(a)=="number" and a>width and n>18 do n=n-1;self:SetSize(n);a=self:GetRegionSize() end
   self:SetRegionSize(width,height);self:SetHAlign(ANCHOR_MIDDLE)
  end
  t:SetString(t:GetString())
 end
 local function art(w,n,x,y,size,slot)
  if slot then local bg=w:AddChild(I('images/hud.xml','equip_slot.tex'));bg:ScaleToSize(size+4,size+4);bg:SetPosition(x,y,0);bg:SetTint(1,1,1,.20);bg:SetClickable(false) end
  local bind=rawget(_G,'MQ4_ICON_BIND')
 if bind then return bind(w,n,x,y,size) end
 local t=w:AddChild(T(NUMBERFONT,15,''));t:SetPosition(x,y,0);t:SetClickable(false)
 local function set(v) t:SetString(v and v:sub(1,4):upper() or '') end
 set(n);return set
 end
 local function button(w,n,x,y,fn)
  local b=w:AddChild(IB('images/hud.xml','equip_slot.tex','equip_slot.tex','equip_slot.tex'));b:SetPosition(x,y,0);b.image:SetTint(.92,.85,.70,1);b.scale_on_focus=false;b.move_on_click=false;if b.SetFocusScale then b:SetFocusScale(1,1,1) end
  local set=art(b,n,0,0,40,false)
  b:SetOnClick(function() if playing() then local ok,e=pcall(fn);if not ok then if k=='till' then Q.tilling=false end;say(k..': '..tostring(e)) end end end);return b,set
 end
 local function name(n) return STRINGS.NAMES[n:upper()] or n end
 local function fmt(t) t=math.max(0,math.ceil(t));return string.format('%d:%02d',math.floor(t/60),t%60) end
 local function inventory() return p.replica.inventory end
 local function eachitem(fn)
  local inv=inventory();if not inv then return end
  for _,i in pairs(inv:GetItems() or {}) do if i and i:IsValid() then fn(i) end end
  local b=inv:GetOverflowContainer();if b then for _,i in pairs(b:GetItems() or {}) do if i and i:IsValid() then fn(i) end end end
 end
 local function stack(i) local r=i.replica and i.replica.stackable;return r and r:StackSize() or 1 end
 local function selected()
  local inv=inventory();local a=inv and inv:GetActiveItem()
  if a then return a end
  local bar=p.HUD.controls and p.HUD.controls.inv
  if bar and bar.GetCursorItem then local ok,i=pcall(bar.GetCursorItem,bar);if ok then return i end end
 end
 local function idle(allowactive)
  local gate=rawget(_G,'MQ44_ALLOW');if gate and not gate(p,k,not allowactive) then return nil end
  if not playing() or p._mqpause or Q.farmoptions or ((p._mqstore and p._mqstore.active) or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options or p._mqkitchen.guideOpen))) then return nil end
  local pc=p.components.playercontroller;local inv=inventory()
  if not pc or not inv or not pc:IsEnabled() or pc:IsBusy() or pc:IsDoingOrWorking() or pc.directwalking or pc.dragwalking or pc.placer or pc.deployplacer or inv:IsHeavyLifting() or (not allowactive and inv:GetActiveItem()) or p:GetBufferedAction() then return nil end
  local act=p:GetBufferedAction();if p:HasTag('attack') or (p.sg and p.sg:HasStateTag('attack')) or (act and act.action==ACTIONS.ATTACK) then return nil end
  local rider=p.replica.rider;if rider and rider:IsRiding() then return nil end
  return pc,inv
 end
 local function actionbutton(pc,a)
  if pc.ismastersim then pc.locomotor:PushAction(a,true);return true
  elseif not pc.locomotor then if a.action.pre_action_cb then a.action.pre_action_cb(a) end;pc:RemoteActionButton(a,true);return true
  elseif pc:CanLocomote() then a.preview_cb=function() pc:RemoteActionButton(a,true) end;pc.locomotor:PreviewAction(a,true);return true end
  return false
 end
 local function pointaction(pc,x,z,kind)
  local a,b=pc:GetGroundUseAction(Vector3(x,0,z))
  local act=b and b.action==kind and b or nil
  if not act then return false end
  if pc.ismastersim then pc:DoAction(act);return true end
  local function send()
   local pos=act.pos
   if pos and pos.local_pt then SendRPCToServer(RPC.ControllerAltActionButtonPoint,act.action.code,pos.local_pt.x,pos.local_pt.z,true,nil,nil,act.action.mod_name,pos.walkable_platform,pos.walkable_platform~=nil)
   else SendRPCToServer(RPC.ControllerAltActionButtonPoint,act.action.code,x,z,true,nil,nil,act.action.mod_name,nil,false) end
  end
  if not pc.locomotor then if act.action.pre_action_cb then act.action.pre_action_cb(act) end;send();return true
  elseif pc:CanLocomote() then act.preview_cb=send;pc:DoAction(act);return true end
  return false
 end
 local cooking
 local function getcook() if not cooking then cooking=require('cooking') end;return cooking end
 local function ingredient(n)
  local c=getcook();if c.ingredients[n] then return n end
  local alias={cookedsmallmeat='smallmeat_cooked',cookedmonstermeat='monstermeat_cooked',cookedmeat='meat_cooked'}
  return alias[n] and c.ingredients[alias[n]] and alias[n] or nil
 end
 local function ingredients()
  local out={}
  eachitem(function(i) local n=ingredient(i.prefab);if n then out[n]=(out[n] or 0)+stack(i) end end)
  return out
 end
 local function results(cooker,list)
  local c=getcook();local ns,ts={},{}
  for _,n in ipairs(list) do n=ingredient(n);if not n then return {} end;ns[n]=(ns[n] or 0)+1;for t,v in pairs(c.ingredients[n].tags or {}) do ts[t]=(ts[t] or 0)+v end end
  local best=-math.huge;local out={}
  for n,r in pairs(c.recipes[cooker] or {}) do
   local pr=r.priority or 0
   if pr>=best and (r.weight or 1)>0 then local ok,yes=pcall(r.test,cooker,ns,ts);if ok and yes then if pr>best then out={};best=pr end;out[#out+1]=r.name or n end end
  end
  table.sort(out);return out
 end
 local function openedpot()
  local inv=inventory()
  if inv then for e in pairs(inv:GetOpenContainers() or {}) do if e.prefab=='cookpot' or e.prefab=='portablecookpot' or e.prefab=='archive_cookpot' then return e end end end
 end
 local function inpot(pot)
  local list={};local c=pot.replica.container;if not c then return list end
  for i=1,4 do local it=c:GetItemInSlot(i);if it then list[#list+1]=it.prefab end end
  return list
 end
 local function memorymult(n)
  local v=Q.memory and Q.memory[n]
  if not v or v.untiltime<=GetTime() then return 1 end
  local m=TUNING.WARLY_SAME_OLD_MULTIPLIERS or {.9,.8,.65,.5,.3}
  return m[math.min(#m,v.count)] or 1
 end
 clear()
 if k=='till' then Q.tilling=false elseif k=='farm' then Q.farmmode=0 end
 if not on then
  if k=='memory' then Q.memoryenabled=false end
  if k~='till' then say(k..' off') end;return
 end
 if k=='till' then
  local w=panel(115,120);local style=rawget(_G,"MQ4_THEME_CARD");if style then pcall(style,w,0,-9,162,132) end;local title=text(w,'3×3',0,-55,20)
  title:SetFont(CHATFONT or UIFONT or TALKINGFONT or NUMBERFONT)
  local hint=text(w,'ПУСК',35,-32,20);hint:SetFont(CHATFONT or UIFONT or TALKINGFONT or NUMBERFONT);hint:SetColour(.70,.93,.76,1)
  local gridlabel=text(w,'3×3',-35,-32,20);gridlabel:SetFont(CHATFONT or UIFONT or TALKINGFONT or NUMBERFONT);fit(gridlabel,74,22,20);fit(title,145,23,20)
  local mode=1;local modes={'3×3','10 лунок','2×2'}
  local grid,active,tileid,pending=nil,false,nil,nil;local nextcheck=0;local nextcontext=0;local near=false
  local function tile()
   local x,y,z=p.Transform:GetWorldPosition();local m=TheWorld.Map
   if m:GetTileAtPoint(x,y,z)~=WORLD_TILES.FARMING_SOIL then return nil end
   local tx,tz=m:GetTileCoordsAtPoint(x,y,z);local cx,cy,cz=m:GetTileCenterPoint(tx,tz)
   if not cx or not cz then return nil end
   return tostring(tx)..','..tostring(tz),cx,cz
  end
  local function setup()
   local id,cx,cz=tile();if not id then grid=nil;tileid=nil;return false end
   tileid=id;grid={};pending=nil;nextcheck=0
   local spacing=math.max(1.25,TUNING.FARM_TILL_SPACING or 1.25)+.025
   local function add(x,z) grid[#grid+1]={x=cx+x,z=cz+z,tries=0,wait=0} end
   if mode==1 then
    for j=-1,1 do for i=-1,1 do add(i*spacing,j*spacing) end end
   elseif mode==2 then
    -- Staggered rows 3-4-3: nearest neighbours have equal separation.
    for j=-1,1 do
     local n=j==0 and 4 or 3
     for i=1,n do add((i-(n+1)/2)*spacing,j*spacing*math.sqrt(3)/2) end
    end
   else for j=-1,1,2 do for i=-1,1,2 do add(i*.95,j*.95) end end end
   return true
  end
  local function pause(msg)
   active=false;Q.tilling=false;pending=nil;title:SetString(msg);hint:SetString('ПУСК');hint:SetColour(.70,.93,.76,1)
  end
  button(w,'farm_plow_item',-35,0,function()
   pause('');mode=mode%#modes+1;setup();gridlabel:SetString(mode==2 and '10' or modes[mode]);title:SetString(modes[mode])
  end)
  button(w,'farm_hoe',35,0,function()
   if active then pause('Пауза');return end
   local inv=inventory();local held=inv and inv:GetEquippedItem(EQUIPSLOTS.HANDS)
   if not held or not (held.prefab=='farm_hoe' or held.prefab=='golden_farm_hoe' or held:HasTag('farmtiller')) then title:SetString('Возьми мотыгу');return end
   if p._mqpause then title:SetString('Сними общую паузу');return end
   local gate=rawget(_G,'MQ44_ALLOW');if gate then local ok,why=gate(p,'till',false);if not ok then title:SetString(why or 'Другая задача');return end end
   if ((p._mqstore and p._mqstore.active) or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options or p._mqkitchen.guideOpen))) then title:SetString('Сначала закончи готовку');return end
   if setup() then Q.farmmode=0;Q.tilling=true;active=true;title:SetString('Лунки 0/'..#grid);hint:SetString('СТОП');hint:SetColour(1,.57,.65,1)
   else title:SetString('Встань на грядку') end
  end)
  local c=p.HUD.controls;local overlay=c:AddChild(W('FarmGrid'));overlay:SetClickable(false);Q[k..'overlay']=overlay
  pcall(function() overlay:MoveToBack() end)
  local dots={}
  for i=1,10 do local d=overlay:AddChild(I('images/global.xml','square.tex'));d:ScaleToSize(9,9);d:SetClickable(false);d:Hide();dots[i]=d end
  local function occupied(q)
   for _,e in ipairs(TheSim:FindEntities(q.x,0,q.z,.28,nil,{'INLIMBO','FX','DECOR','NOCLICK','NOBLOCK'},{'soil','farm_plant'})) do
    if e:IsValid() and (e:HasTag('soil') or e:HasTag('farm_plant')) then return true end
   end
   return false
  end
  local function can(q)
   return TheWorld.Map:GetTileAtPoint(q.x,0,q.z)==WORLD_TILES.FARMING_SOIL and TheWorld.Map:CanTillSoilAtPoint(q.x,0,q.z)
  end
  show(w,false)
  tick(.12,function()
   local inv=inventory();local held=inv and inv:GetEquippedItem(EQUIPSLOTS.HANDS)
   local equipped=held and held:IsValid() and (held.prefab=='farm_hoe' or held.prefab=='golden_farm_hoe' or held:HasTag('farmtiller'))
   local now=GetTime()
   if now>=nextcontext and playing() then
    nextcontext=now+.65
    local x,y,z=p.Transform:GetWorldPosition();local m=TheWorld.Map;local tx,tz=m:GetTileCoordsAtPoint(x,y,z);local radius=near and 8 or 6
    near=false
    if tx and tz then
     for dx=-2,2 do
      for dz=-2,2 do
       local cx,cy,cz=m:GetTileCenterPoint(tx+dx,tz+dz)
       if cx and cz and (cx-x)^2+(cz-z)^2<=radius*radius and m:GetTileAtPoint(cx,0,cz)==WORLD_TILES.FARMING_SOIL then near=true;break end
      end
      if near then break end
     end
    end
   end
   show(w,not p:HasTag('playerghost') and (near or equipped))
   if active and not Q.tilling then pause('Пауза') end
   if not playing() or p._mqpause or Q.farmoptions or ((p._mqstore and p._mqstore.active) or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options or p._mqkitchen.guideOpen))) or not equipped then overlay:Hide();if active and not equipped then pause('Возьми мотыгу') elseif active and pending then pending.deadline=GetTime()+4.5 end;return end
   if active and tile()~=tileid then pause('Вернись на тайл');overlay:Hide();return end
    if not active then local id=tile();if id~=tileid or not grid then setup() end end
   if not grid then overlay:Hide();return end
   overlay:Show();local wp=c:GetWorldPosition();local sc=c:GetScale().x
   local completed,blocked=0,0
   local now=GetTime();local check=now>=nextcheck;if check then nextcheck=now+(active and .24 or .65) end
   for i,d in ipairs(dots) do
    local q=grid[i]
    if q then
     if check or q.done==nil then q.done=occupied(q);q.allowed=not q.done and can(q) end
     if q.done then completed=completed+1 elseif not q.allowed then blocked=blocked+1 end
     if sc and sc>0 then
      local sx,sy=TheSim:GetScreenPos(q.x,0,q.z)
      if sx and sy then
       d:SetPosition((sx-wp.x)/sc,(sy-wp.y)/sc)
       if q.done then d:SetTint(.35,.8,1,.8) elseif q.allowed then d:SetTint(.3,1,.3,.85) else d:SetTint(1,.25,.2,.8) end
       d:Show()
      else d:Hide() end
     end
    else d:Hide() end
   end
   if not active then return end
   title:SetString(completed..'/'..#grid)
   if completed==#grid then pause('Готово '..completed..'/'..#grid);return end
   local now=GetTime()
   if pending then
    if pending.done then pending=nil
    elseif now<pending.deadline then return
    else pending.wait=now+1.5;pending=nil end
   end
   local pc=idle();if not pc then return end
   local px,py,pz=p.Transform:GetWorldPosition();local best,dist
   local retryable=false
   for _,q in ipairs(grid) do
    if not q.done and q.allowed and q.tries<4 then
     retryable=true
     if now>=q.wait then
      local d=(px-q.x)^2+(pz-q.z)^2
      if not dist or d<dist then best,dist=q,d end
     end
    end
   end
   if not best then
    if not retryable then pause(completed..'/'..#grid..' заблокировано') end
    return
   end
   best.tries=best.tries+1
   if pointaction(pc,best.x,best.z,ACTIONS.TILL) then
    pending=best;best.deadline=now+8
   else best.wait=now+1.25 end
  end)
 elseif k=='farm' then
  local w=panel(225,120);local t=text(w,'OFF',0,-43,20)
  local mode=0;local modes={'OFF','TEND','HARVEST','PLANT','WATER'}
  local pending,seedname;local attempts,watered={},{}
  local b,set=button(w,'wateringcan',0,0,function() end)
  local function reset()
   pending=nil;attempts={};watered={};seedname=nil
  end
  b:SetOnClick(function()
   if editing() then return end
   mode=(mode+1)%#modes;Q.farmmode=mode;if mode>0 then Q.tilling=false end
   reset();t:SetString(modes[mode+1]);set(({'wateringcan','seeds','carrot','seeds','wateringcan'})[mode+1])
  end)
  local function isseed(i) return i and i:IsValid() and (i.prefab=='seeds' or i.prefab:match('_seeds$')) end
  local function getseed()
   local i=selected()
   if isseed(i) then seedname=i.prefab end
   if not seedname then return nil end
   local inv=inventory();local active=inv and inv:GetActiveItem()
   if isseed(active) and active.prefab==seedname then return active end
   local found;eachitem(function(v) if v.prefab==seedname and not found then found=v end end)
   return found
  end
  local function percent(i)
   if not i or not i:IsValid() then return nil end
   local f=i.components and i.components.finiteuses
   if f and f.GetPercent then return f:GetPercent()*100 end
   local ii=i.replica and i.replica.inventoryitem;local c=ii and ii.classified
   local v=c and c.percentused and c.percentused:value()
   return type(v)=='number' and v>=0 and v<=100 and v or nil
  end
  local function farmtiles(x,y,z)
   local m=TheWorld.Map;local tx,tz=m:GetTileCoordsAtPoint(x,y,z);local list={}
   for dx=-2,2 do for dz=-2,2 do
    local cx,cy,cz=m:GetTileCenterPoint(tx+dx,tz+dz)
    if cx and cz and (cx-x)^2+(cz-z)^2<=36 and m:GetTileAtPoint(cx,0,cz)==WORLD_TILES.FARMING_SOIL then
     list[#list+1]={x=cx,z=cz,id=tostring(tx+dx)..','..tostring(tz+dz),d=(cx-x)^2+(cz-z)^2}
    end
   end end
   table.sort(list,function(a,b)return a.d<b.d end);return list
  end
  local function harvestable(e) return e:IsValid() and e:HasTag('farm_plant') and (e:HasTag('pickable') or e:HasTag('readyforharvest') or e:HasTag('harvestable')) end
  local function confirmed(q)
   if q.mode==1 then return not q.e:IsValid() or not q.e:HasTag('tendable_farmplant')
   elseif q.mode==2 then return not harvestable(q.e)
   elseif q.mode==3 then return not q.e:IsValid() or not q.e:HasTag('soil')
   elseif q.mode==4 then local n=percent(q.can);return n and q.pct and n<q.pct end
  end
  local function allowed(id,now)
   local a=attempts[id];return not a or now>=a.next
  end
  local function record(id,now)
   local a=attempts[id] or {n=0};a.n=a.n+1;a.next=now+(a.n>=3 and 12 or 1);attempts[id]=a
  end
  tick(.35,function()
   local x,y,z=p.Transform:GetWorldPosition()
   local near=TheSim:FindEntities(x,y,z,6,nil,{'INLIMBO','NOCLICK','burning','smolder'},{'soil','farm_plant'})
   local tiles=farmtiles(x,y,z)
   if mode>0 and Q.farmmode==0 then mode=0;reset();t:SetString('OFF');set('wateringcan') end
   show(w,#near>0 or #tiles>0 or mode>0)
   if mode==0 then return end
   if mode==3 and playing() then local i=selected();if isseed(i) then seedname=i.prefab end end
   local now=GetTime()
   if pending then
    if confirmed(pending) then
     attempts[pending.id]=nil
     if pending.mode==4 then watered[pending.id]=true end
     pending=nil
    elseif now<pending.deadline then return
    else record(pending.id,now);pending=nil end
   end
   local pc,inv=idle(mode==3);if not pc then return end
   if mode==2 and inv:IsFull() then t:SetString('Inventory full');return end
   if mode==4 then
    local held=inv:GetEquippedItem(EQUIPSLOTS.HANDS)
    if not held or (held.prefab~='wateringcan' and held.prefab~='premiumwateringcan') then t:SetString('Equip can');return end
    local n=percent(held)
    if held:HasTag('usesdepleted') or n==0 then t:SetString('Refill can');return end
    if n==nil then t:SetString('Water level unavailable');return end
    for _,q in ipairs(tiles) do
     if not watered[q.id] and allowed(q.id,now) then
      if pointaction(pc,q.x,q.z,ACTIONS.POUR_WATER_GROUNDTILE) then
       pending={mode=4,id=q.id,can=held,pct=n,deadline=now+5};t:SetString('WATER');return
      else record(q.id,now) end
     end
    end
    t:SetString('WATER: waiting');return
   end
   local seed=mode==3 and getseed() or nil
   if mode==3 and not seed then t:SetString(seedname and 'No seeds left' or 'Select seeds');return end
   local best,dist
   for _,e in ipairs(near) do
    if e:IsValid() and allowed(e.GUID,now) then
     local act
     if mode==3 and e:HasTag('soil') and pc.GetItemUseAction then
      local a=pc:GetItemUseAction(seed,e)
      if a and a.action==ACTIONS.PLANTSOIL and a.target==e then act=a end
     elseif (mode==1 and e:HasTag('tendable_farmplant')) or (mode==2 and harvestable(e)) then
      local a=pc:GetActionButtonAction(e)
      if a and a.target==e and ((mode==1 and a.action==ACTIONS.INTERACT_WITH) or (mode==2 and (a.action==ACTIONS.PICK or a.action==ACTIONS.HARVEST))) then act=a end
     end
     if act then local d=p:GetDistanceSqToInst(e);if not dist or d<dist then best,dist=act,d end end
    end
   end
   if not best then t:SetString(modes[mode+1]..': waiting');return end
   local e=best.target
   local sent=false
   if mode==3 then
    if pc.ismastersim then pc:DoAction(best);sent=true
    elseif pc.RemoteControllerUseItemOnSceneFromInvTile and (not pc.locomotor or pc:CanLocomote()) then
     pc:RemoteControllerUseItemOnSceneFromInvTile(best,seed);sent=true
    end
   else sent=actionbutton(pc,best) end
   if sent then pending={mode=mode,e=e,id=e.GUID,deadline=now+5};t:SetString(modes[mode+1])
   else record(e.GUID,now) end
  end)
 elseif k=='crop' then
  local w=panel(425,115);w:SetClickable(false)
  local set=art(w,'garlic_seeds',-90,0,39,true);local t=text(w,'Crop plan',35,10,20);local u=text(w,'',35,-15,18)
  local defs=require('prefabs/farm_plant_defs').PLANT_DEFS
  local season
  tick(1,function()
   local s=TheWorld.state.season;local sel=selected();local n=sel and sel.prefab:match('^(.-)_seeds$')
   local d=n and defs[n];local names={}
   if d then
    set(sel.prefab);t:SetString(name(n)..' / '..s);u:SetString(d.good_seasons[s] and 'В сезон' or 'Не сезон');u:SetColour(d.good_seasons[s] and .4 or 1,d.good_seasons[s] and 1 or .35,.35,1);show(w,true)
   else
    local x,y,z=p.Transform:GetWorldPosition();local near=TheSim:FindEntities(x,y,z,5,nil,{'INLIMBO'},{'soil','farm_plant'})
    if #near==0 then show(w,false);return end
    set('garlic_seeds')
    local trip=s=='summer' and {'onion','garlic','pepper'} or s=='winter' and {'carrot','asparagus','potato'} or s=='spring' and {'carrot','corn','potato'} or {'carrot','corn','potato'}
    for _,v in ipairs(trip) do local dd=defs[v];if dd and dd.good_seasons[s] then names[#names+1]=name(v) end end
    t:SetString('3 + 3 + 3 / '..s);u:SetString(table.concat(names,' / '));u:SetColour(.98,.91,.95,1);show(w,true)
   end
  end)
 elseif k=='smartpot' then
  local w=panel(-290,360,ANCHOR_RIGHT);local style=rawget(_G,"MQ4_THEME_CARD");if style then pcall(style,w,12,0,320,75) end;w:SetClickable(false);local set=art(w,'cookbook',-104,0,44,true)
  local t=text(w,'Подходящие блюда',30,20,23);local u=text(w,'',30,-12,22);fit(t,248,32,24);fit(u,248,32,22)
  local job,sig,found
  tick(.25,function()
   local pot=openedpot()
   if not pot then sig=nil;job=nil;show(w,false);return end
   local list=inpot(pot);if #list==0 or #list>=4 then sig=nil;job=nil;show(w,false);return end
   local stock=ingredients();local keys={};for n in pairs(stock) do keys[#keys+1]=n end;table.sort(keys)
   local signature=pot.prefab..':'..table.concat(list,',')..':'..table.concat(keys,',')
   for _,n in ipairs(keys) do signature=signature..':'..stock[n] end
   if sig~=signature then
    sig=signature;found={};set('cookbook');t:SetString('Подбираю рецепт...');u:SetString(#list..'/4')
    job=coroutine.create(function()
     local counts={};local fill={};local tested=0;local foundn=0
     local function rec(start)
      if #fill==4-#list then
       local all={};for _,n in ipairs(list) do all[#all+1]=n end;for _,n in ipairs(fill) do all[#all+1]=n end
       for _,n in ipairs(results(pot.prefab,all)) do if n~='wetgoop' and not found[n] then local short={};for _,v in ipairs(fill) do short[#short+1]=name(v) end;found[n]=table.concat(short,' + ');foundn=foundn+1 end end
       tested=tested+1;if tested%48==0 then coroutine.yield() end
       return
      end
      for i=start,math.min(#keys,24) do
       if tested>=3500 or foundn>=12 then return end
       local n=keys[i];if (counts[n] or 0)<stock[n] then counts[n]=(counts[n] or 0)+1;fill[#fill+1]=n;rec(i);fill[#fill]=nil;counts[n]=counts[n]-1 end
      end
     end
     rec(1)
    end)
   end
   if job and coroutine.status(job)~='dead' then local ok,e=coroutine.resume(job);if not ok then job=nil;say('recipe search: '..tostring(e)) end end
   local names={};for n in pairs(found or {}) do names[#names+1]=n end;table.sort(names,function(a,b) local x,y=memorymult(a),memorymult(b);if x~=y then return x>y end;return a<b end)
   if #names>0 then
    local n=names[1];set(n);t:SetString(name(n)..(#names>1 and ' +'..(#names-1) or ''));u:SetString('Добавь: '..found[n])
   elseif not job or coroutine.status(job)=='dead' then t:SetString('Нет подходящего блюда');u:SetString('Попробуй другие продукты') end
   show(w,true)
  end)
 elseif k=='memory' then
  Q.memory=Q.memory or {};Q.memoryenabled=true
  local w=panel(-355,225,ANCHOR_RIGHT);local active=false
  local t=text(w,'Warly memory',85,12,20);local u=text(w,'Tap to view',85,-13,18);local idx=1
  local b,set=button(w,'meatballs',-18,0,function() active=not active;idx=1 end)
  local nextb=button(w,'seeds',-18,-58,function() idx=idx+1;active=true end);nextb:Hide()
  local function base(n) local s=require('spicedfoods');return s[n] and s[n].basename or n end
  local function watch(item)
   if not Q.memoryenabled or p.prefab~='warly' or not item or not item:IsValid() then return end
   local n=item.prefab;local c=getcook()
   local bn=base(n)
   if not c.recipes.cookpot or not (c.recipes.cookpot[bn] or (c.recipes.portablecookpot or {})[bn]) then return end
   local h=p.replica.hunger
   Q.pending={n=bn,item=item,count=stack(item),h=h and h:GetCurrent(),time=GetTime()}
  end
  -- Watch normal inventory actions without replacing their behavior.
  local inv=inventory()
  if inv and not Q.memoryhooks then
   Q.memoryhooks={}
   for _,m in ipairs({'UseItemFromInvTile','ControllerUseItemOnSelfFromInvTile'}) do
    local old=inv[m]
    if type(old)=='function' then Q.memoryhooks[m]=old;inv[m]=function(self,item,...) watch(item);return old(self,item,...) end end
   end
  end
  -- On re-enable use existing wrappers; pending state belongs to this player.
  local lastaction
  tick(.25,function()
   if p.prefab~='warly' then show(w,false);return end
   local a=p:GetBufferedAction()
   if a and a~=lastaction and a.action==ACTIONS.EAT then watch(a.invobject or a.target);lastaction=a elseif not a then lastaction=nil end
   local q=Q.pending
   if q then
    local now=GetTime();local h=p.replica.hunger;local cur=h and h:GetCurrent()
    local consumed=not q.item:IsValid() or stack(q.item)<q.count
    if now-q.time<=8 and consumed and cur and q.h and cur>q.h+.1 then
     local v=Q.memory[q.n];if not v or v.untiltime<=now then v={count=0};Q.memory[q.n]=v end
     v.count=v.count+1;v.untiltime=now+(TUNING.WARLY_SAME_OLD_COOLDOWN or 960);Q.pending=nil
    elseif now-q.time>8 then Q.pending=nil end
   end
   local list={};for n,v in pairs(Q.memory) do if v.untiltime>GetTime() then list[#list+1]=n else Q.memory[n]=nil end end
   table.sort(list)
   if active then nextb:Show() else nextb:Hide() end
   if not active then t:SetString('Memory: '..#list);u:SetString('Tap to view')
   elseif #list>0 then idx=(idx-1)%#list+1;local n=list[idx];set(n);t:SetString(name(n)..' '..math.floor(memorymult(n)*100)..'%');u:SetString(fmt(Q.memory[n].untiltime-GetTime())..'  '..idx..'/'..#list)
   else t:SetString('Memory empty');u:SetString('Local diary') end
   local sel=selected();local n=sel and base(sel.prefab)
   if not active and n and Q.memory[n] then t:SetString(name(n)..' '..math.floor(memorymult(n)*100)..'%');u:SetString(fmt(Q.memory[n].untiltime-GetTime())) end
   show(w,true)
  end)
 elseif k=='book' then
  local w=panel(-355,125,ANCHOR_RIGHT);local style=rawget(_G,"MQ4_THEME_CARD");if style then pcall(style,w,45,-23,346,146) end;local opened=false;local idx=1
  local t=text(w,'Рецепты Варли',65,23,25);local u=text(w,'Открой книгу',65,-15,22);local stats=text(w,'',65,-65,22);fit(t,258,34,25);fit(u,258,58,22);fit(stats,258,32,22)
  local recipes={
   {'potatosouffle','potato','potato','bird_egg','carrot'},
   {'moqueca','fish','onion','tomato','carrot'},
   {'gazpacho','asparagus','asparagus','ice','ice'},
   {'bonesoup','boneshard','boneshard','onion','carrot'},
   {'dragonchilisalad','dragonfruit','pepper','berries','berries'},
   {'freshfruitcrepes','butter','honey','dragonfruit','berries'},
   {'voltgoatjelly','lightninggoathorn','honey','honey','twigs'},
   {'frogfishbowl','froglegs','froglegs','fish','carrot'},
   {'glowberrymousse','wormlight','berries','berries','berries'},
   {'nightmarepie','nightmarefuel','nightmarefuel','potato','onion'},
   {'monstertartare','monstermeat','monstermeat','berries','berries'},
   {'spice_garlic','garlic','garlic','garlic'},
   {'spice_chili','pepper','pepper','pepper'},
   {'spice_sugar','honey','honey','honey'},
   {'spice_salt','saltrock','saltrock','saltrock'},
  }
  local b,set=button(w,'cookbook',-76,0,function() opened=not opened;idx=1 end)
  local nextb=button(w,'portablecookpot_item',-76,-58,function() opened=true;idx=idx%#recipes+1 end);nextb:Hide()
  tick(.5,function()
   if p.prefab~='warly' then show(w,false);return end
   if opened then nextb:Show() else nextb:Hide() end
   if not opened then t:SetString('Рецепты Варли');u:SetString('Открой книгу');stats:SetString('');set('cookbook');show(w,true);return end
   local r=recipes[idx];local n=r[1];set(n);local stock=ingredients();local counts={};eachitem(function(i) counts[i.prefab]=(counts[i.prefab] or 0)+stack(i) end)
   local need,all={},{};for j=2,#r do local v=r[j];need[v]=(need[v] or 0)+1;all[#all+1]=v end
   local names,ready={},true;for v,num in pairs(need) do names[#names+1]=name(v)..' x'..num;if (counts[v] or 0)<num then ready=false end end;table.sort(names)
   local details=table.concat(names,' + ');if #names>2 then details=table.concat(names,' + ',1,2)..'\n'..table.concat(names,' + ',3) end
   local verified=#all==4 and results('portablecookpot',all) or {}
   local ok=false;for _,v in ipairs(verified) do if v==n and #verified==1 then ok=true end end
   if #all==4 and not ok then
    -- Try equivalent local recipe combinations if a build has different ingredient aliases.
    t:SetString(name(n)..' ?');u:SetString(details);stats:SetString('Проверь рецепт в игре')
   else
    t:SetString(name(n)..' '..idx..'/'..#recipes);u:SetString(details);stats:SetString(ready and 'Есть ингредиенты' or 'Не хватает продуктов')
    local rr=(getcook().recipes.portablecookpot or {})[n]
    if rr and type(rr.hunger)=='number' then stats:SetString((ready and 'Готово' or 'Не хватает')..string.format(' | Зд %g Еда %g Расс %g',rr.health or 0,rr.hunger,rr.sanity or 0)) end
   end
   stats:SetColour(ready and .4 or 1,ready and 1 or .55,.45,1);show(w,true)
  end)
 else error('Unknown farming feature '..tostring(k)) end
 if k~='till' then say(k..' enabled (Local)') end
end
