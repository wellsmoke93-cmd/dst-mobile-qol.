-- Farm 1.7.2: local planting and seasonal family planner
return function(k,on)
 local p=assert(ThePlayer,'Enter world first');local Q=p._mq7 or {};p._mq7=Q
 local W=require('widgets/widget');local I=require('widgets/image');local T=require('widgets/text');local IB=require('widgets/imagebutton')
 local function say(s) Networking_SystemMessage('Farm QoL: '..s) end
 local function valid(w) return w and w.inst and w.inst:IsValid() end
 local function kill(w) if valid(w) then w:Kill() end end
 local function stop(key) if Q[key] then Q[key]:Cancel();Q[key]=nil end end
 local function clear()
  stop(k..'task');kill(Q[k..'root']);kill(Q[k..'overlay']);Q[k..'root']=nil;Q[k..'overlay']=nil;p['_mq4farm'..k]=nil
 end
 local function tick(dt,fn)
  stop(k..'task');Q[k..'task']=p:DoPeriodicTask(dt,function() local ok,e=pcall(fn);if not ok then stop(k..'task');say(k..': '..tostring(e)) end end,0)
 end
 local function editing() return rawget(_G,'MW_BP_SCREEN')~=nil end
 local function playing() return TheFrontEnd:GetActiveScreen()==p.HUD and not p:HasTag('playerghost') and not editing() end
 local function show(w,v) w._mq4present=not not v;if v or editing() then w:Show() else w:Hide() end end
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
 local function panel(x,y,anchor)
  local r=p.HUD:AddChild(W('Farm'..k..'Anchor'));r:SetHAnchor(anchor or ANCHOR_LEFT);r:SetVAnchor(ANCHOR_BOTTOM);r:SetPosition(0,0,0);Q[k..'root']=r
  local w=r:AddChild(W('Farm'..k));w:SetPosition(x,y,0);register(w,'_mq4farm'..k);return w
 end
 local function text(w,s,x,y,n)
  local t=w:AddChild(T(NUMBERFONT,n or 22,s));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(.98,.91,.77,1);return t
 end
 local function art(w,n,x,y,size,slot)
  if slot then local bg=w:AddChild(I('images/hud.xml','equip_slot.tex'));bg:ScaleToSize(size+10,size+10);bg:SetPosition(x,y,0);bg:SetClickable(false) end
  local i=w:AddChild(I('images/ui.xml','white.tex'));i:SetPosition(x,y,0);i:SetClickable(false);i:Hide()
  local function set(v)
   if not v then i:Hide();return end
   local ok=pcall(function() local t=v..'.tex';i:SetTexture(GetInventoryItemAtlas(t),t);i:ScaleToSize(size,size);i:Show() end)
   if not ok then i:Hide() end
  end
  set(n);return set
 end
 local function button(w,n,x,y,fn)
  local b=w:AddChild(IB('images/hud.xml','equip_slot.tex','equip_slot.tex','equip_slot.tex'));b:SetPosition(x,y,0)
  local set=art(b,n,0,0,40,false)
  b:SetOnClick(function() if not editing() then fn() end end);return b,set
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
  if not playing() then return nil end
  local pc=p.components.playercontroller;local inv=inventory()
  if not pc or not inv or not pc:IsEnabled() or pc:IsBusy() or pc:IsDoingOrWorking() or pc.directwalking or pc.placer or pc.deployplacer or inv:IsHeavyLifting() or (not allowactive and inv:GetActiveItem()) or p:GetBufferedAction() then return nil end
  local combat=p.replica.combat;if combat and combat:GetTarget() then return nil end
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

 local defs=require('prefabs/farm_plant_defs').PLANT_DEFS
 local function cropof(e)
  local n=e and e.prefab and e.prefab:match('^farm_plant_(.+)$')
  return n and defs[n] and n or nil
 end
 local function stock()
  local s={};eachitem(function(i)
   local n=i.prefab:match('^(.-)_seeds$')
   if n and defs[n] then s[n]=(s[n] or 0)+stack(i) end
  end);return s
 end
 local function vec(n)
  local c=defs[n].nutrient_consumption or {0,0,0};local sum,zeros=0,0
  for i=1,3 do sum=sum+(c[i] or 0);if (c[i] or 0)==0 then zeros=zeros+1 end end
  local v={};for i=1,3 do v[i]=(c[i] or 0)>0 and -c[i] or (zeros>0 and sum/zeros or 0) end
  return v
 end
 local function makeplan()
  local map=TheWorld.Map;local x,y,z=p.Transform:GetWorldPosition()
  local tx,tz=map:GetTileCoordsAtPoint(x,y,z);local cx,cy,cz=map:GetTileCenterPoint(tx,tz)
  if not cx or not cz or map:GetTileAtPoint(cx,0,cz)~=WORLD_TILES.FARMING_SOIL then return nil end
  local season=TheWorld.state.season;local holes,existing={},{};local plants=0;local unknown=false
  for _,e in ipairs(TheSim:FindEntities(cx,0,cz,3.1,nil,{'INLIMBO','NOCLICK','NOBLOCK'},{'soil','farm_plant'})) do
   local ex,ey,ez=e.Transform:GetWorldPosition();local ix,iz=map:GetTileCoordsAtPoint(ex,ey,ez)
   if ix==tx and iz==tz then
    if e:HasTag('farm_plant') then
     plants=plants+1;local n=cropof(e)
     if n then existing[n]=(existing[n] or 0)+1 else unknown=true end
    elseif e:HasTag('soil') then holes[#holes+1]=e end
   end
  end
  if unknown or #holes==0 or plants>=10 then return nil end
  local limit=math.min(#holes,10-plants);local available=stock()
  local names={};local seen={}
  for n,count in pairs(available) do if count>0 and defs[n].good_seasons[season] then names[#names+1]=n;seen[n]=true end end
  for n in pairs(existing) do
   if not defs[n].good_seasons[season] then return nil end
   if not seen[n] then names[#names+1]=n;seen[n]=true end
  end
  table.sort(names)
  local best;local add={}
  local function evaluate(total)
   if total==0 then return end
   local delta={0,0,0};local types=0;local need=0
   for _,n in ipairs(names) do
    local count=(existing[n] or 0)+(add[n] or 0)
    if count>0 then
     if count<4 then return end
     types=types+1;local v=vec(n);for i=1,3 do delta[i]=delta[i]+count*v[i] end
    end
   end
   for i=1,3 do need=need+math.max(0,-delta[i]) end
   -- Prioritize neutral nutrient balance, then more plants and smaller deficits.
   local score=(need<.01 and 10000 or 0)+total*100-need*3+types
   if not best or score>best.score then
    local counts={};for n,c in pairs(add) do if c>0 then counts[n]=c end end
    best={score=score,counts=counts,need=need,delta=delta,total=total}
   end
  end
  -- With a family minimum of four and a tile capacity of ten, at most
  -- two distinct families are possible. Enumerate pairs instead of all subsets.
  for i,n in ipairs(names) do
   for j=i,#names do
    local m=names[j]
    local maxa=math.min(limit,available[n] or 0)
    for ac=0,maxa do
     local maxb=n==m and 0 or math.min(limit-ac,available[m] or 0)
     for bc=0,maxb do
      if n==m then add[n]=ac else add[n]=ac;add[m]=bc end
      evaluate(ac+bc)
      add[n]=nil;add[m]=nil
     end
    end
   end
  end
  if not best then return nil end
  -- Cluster each crop on the same side of the tile; all four family members
  -- are inside the same tile and the usual 4-unit family radius.
  table.sort(holes,function(a,b)
   local ax,ay,az=a.Transform:GetWorldPosition();local bx,by,bz=b.Transform:GetWorldPosition()
   local ac,bc=math.floor(ax*10+.5),math.floor(bx*10+.5);if ac~=bc then return ac<bc end;return az<bz
  end)
  local jobs,description={},{};local cursor=1
  for _,n in ipairs(names) do
   local count=best.counts[n] or 0
   if count>0 then
    description[#description+1]=name(n)..' x'..count
    for i=1,count do local e=holes[cursor];jobs[#jobs+1]={e=e,id=e.GUID,crop=n};cursor=cursor+1 end
   end
  end
  return {jobs=jobs,done={},season=season,description=table.concat(description,' + '),need=best.need,delta=best.delta,unused=#holes-#jobs,tile=tostring(tx)..','..tostring(tz)}
 end

 clear()
 if k=='farm' then Q.farmmode=0;Q.smartplan=nil end
 if not on then say(k..' off');return end
 if k=='farm' then
  local w=panel(225,120);local t=text(w,'OFF',0,-43,20)
  local mode=0;local modes={'OFF','TEND','HARVEST','PLANT','SMART PLANT','WATER'}
  local pending,seedname,plan;local attempts,watered={},{}
  local b,set=button(w,'wateringcan',0,0,function() end)
  local function reset()
   pending=nil;attempts={};watered={};seedname=nil;plan=nil;Q.smartplan=nil
  end
  b:SetOnClick(function()
   if editing() then return end
   mode=(mode+1)%#modes;Q.farmmode=mode;if mode>0 then Q.tilling=false end
   reset();t:SetString(modes[mode+1]);set(({'wateringcan','seeds','carrot','seeds','garlic_seeds','wateringcan'})[mode+1])
  end)
  local function isseed(i) return i and i:IsValid() and (i.prefab=='seeds' or i.prefab:match('_seeds$')) end
  local function getseed(prefab)
   local found
   eachitem(function(v)
    if isseed(v) and (not prefab or v.prefab==prefab) and (not found or v.prefab<found.prefab) then found=v end
   end)
   return found
  end
  local function manualseed()
   local i=selected();if isseed(i) then seedname=i.prefab end
   local seed=getseed(seedname)
   if not seed and not seedname then seed=getseed();if seed then seedname=seed.prefab end end
   return seed
  end
  local function plant(pc,seed,soil)
   if not seed or not seed:IsValid() or not soil:IsValid() or not soil:HasTag('soil') then return false end
   local act=pc.GetItemUseAction and pc:GetItemUseAction(seed,soil)
   if not act or act.action~=ACTIONS.PLANTSOIL or act.target~=soil then
    local picker=p.components.playeractionpicker
    if picker then
     for _,right in ipairs({true,false}) do
      for _,a in ipairs(picker:GetUseItemActions(soil,seed,right) or {}) do
       if a.action==ACTIONS.PLANTSOIL and a.target==soil then act=a;break end
      end
      if act and act.action==ACTIONS.PLANTSOIL and act.target==soil then break end
     end
    end
   end
   if not act or act.action~=ACTIONS.PLANTSOIL or act.target~=soil then
    if not isseed(seed) then return false end
    act=BufferedAction(p,soil,ACTIONS.PLANTSOIL,seed)
   end
   -- The same ordinary action packet used by the inventory scene-use handler.
   -- Send directly rather than rely on a mobile locomotor preview callback.
   if pc.ismastersim then
    local inv=p.components.inventory
    if inv and inv.ControllerUseItemOnSceneFromInvTile then inv:ControllerUseItemOnSceneFromInvTile(seed,soil,ACTIONS.PLANTSOIL.code,ACTIONS.PLANTSOIL.mod_name)
    else pc:DoAction(act) end
    return true
   end
   if not RPC.ControllerUseItemOnSceneFromInvTile then return false end
   SendRPCToServer(RPC.ControllerUseItemOnSceneFromInvTile,ACTIONS.PLANTSOIL.code,seed,soil,ACTIONS.PLANTSOIL.mod_name)
   return true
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
   elseif q.mode==3 or q.mode==4 then
    if q.e:IsValid() and q.e:HasTag('soil') then return false end
    for _,e in ipairs(TheSim:FindEntities(q.x,0,q.z,.3,{'farm_plant'},{'INLIMBO','farm_plant_killjoy'})) do
     if e:IsValid() and (q.crop=='seeds' or e.prefab=='farm_plant_'..q.crop) then return true end
    end
    return false
   elseif q.mode==5 then local n=percent(q.can);return n and q.pct and n<q.pct end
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
     if pending.mode==5 then watered[pending.id]=true end
     if pending.mode==4 and plan then plan.done[pending.id]=true end
     pending=nil
    elseif now<pending.deadline then return
    else record(pending.id,now);pending=nil end
   end
   local pc,inv=idle(mode==3 or mode==4);if not pc then return end
   if mode==3 or mode==4 then
    local i=inv:GetActiveItem()
    if i then
     if not isseed(i) then t:SetString('Put item away');return end
     if mode==3 then seedname=i.prefab end
     inv:ReturnActiveItem();t:SetString('Ready seeds');return
    end
   end
   if mode==2 and inv:IsFull() then t:SetString('Inventory full');return end
   if mode==5 then
    local held=inv:GetEquippedItem(EQUIPSLOTS.HANDS)
    if not held or (held.prefab~='wateringcan' and held.prefab~='premiumwateringcan') then t:SetString('Equip can');return end
    local n=percent(held)
    if held:HasTag('usesdepleted') or n==0 then t:SetString('Refill can');return end
    if n==nil then t:SetString('Water level unavailable');return end
    for _,q in ipairs(tiles) do
     if not watered[q.id] and allowed(q.id,now) then
      if pointaction(pc,q.x,q.z,ACTIONS.POUR_WATER_GROUNDTILE) then
       pending={mode=5,id=q.id,can=held,pct=n,deadline=now+5};t:SetString('WATER');return
      else record(q.id,now) end
     end
    end
    t:SetString('WATER: waiting');return
   end
   if mode==3 or mode==4 then
    local now=GetTime();local seed,soil
    if mode==4 then
     if not plan then
      plan=makeplan();Q.smartplan=plan
      if not plan then t:SetString('No seasonal family');return end
     end
     if plan.season~=TheWorld.state.season then t:SetString('Season changed - restart');return end
     local bestd
     for _,job in ipairs(plan.jobs) do
      local e=job.e
      if not plan.done[job.id] and e:IsValid() and e:HasTag('soil') and allowed(job.id,now) then
       local i=getseed(job.crop..'_seeds')
       if i then local d=p:GetDistanceSqToInst(e);if not bestd or d<bestd then seed,soil,bestd=i,e,d end end
      end
     end
     if not soil then
      local left=0;for _,job in ipairs(plan.jobs) do if not plan.done[job.id] and job.e:IsValid() and job.e:HasTag('soil') then left=left+1 end end
      if left==0 then
       local done=0;for _ in pairs(plan.done) do done=done+1 end
       t:SetString('SMART '..done..'/'..#plan.jobs);Q.farmmode=0;mode=0;return
      end
      t:SetString('SMART: seeds / retry');return
     end
    else
     seed=manualseed();if not seed then t:SetString(seedname and 'No seeds left' or 'No seeds');return end
     local bestd
     for _,e in ipairs(near) do
      if e:IsValid() and e:HasTag('soil') and allowed(e.GUID,now) then local d=p:GetDistanceSqToInst(e);if not bestd or d<bestd then soil,bestd=e,d end end
     end
     if not soil then t:SetString('PLANT: no holes');return end
    end
    local sx,sy,sz=soil.Transform:GetWorldPosition()
    if plant(pc,seed,soil) then
     pending={mode=mode,e=soil,id=soil.GUID,x=sx,z=sz,crop=seed.prefab:match('^(.-)_seeds$') or 'seeds',deadline=now+6};t:SetString((mode==4 and 'SMART: ' or 'PLANT: ')..name(seed.prefab))
    else record(soil.GUID,now);t:SetString('Plant action unavailable') end
    return
   end

   local best,dist
   for _,e in ipairs(near) do
    if e:IsValid() and allowed(e.GUID,now) then
     local act
     if (mode==1 and e:HasTag('tendable_farmplant')) or (mode==2 and harvestable(e)) then
      local a=pc:GetActionButtonAction(e)
      if a and a.target==e and ((mode==1 and a.action==ACTIONS.INTERACT_WITH) or (mode==2 and (a.action==ACTIONS.PICK or a.action==ACTIONS.HARVEST))) then act=a end
     end
     if act then local d=p:GetDistanceSqToInst(e);if not dist or d<dist then best,dist=act,d end end
    end
   end
   if not best then t:SetString(modes[mode+1]..': waiting');return end
   local e=best.target
   local sent=actionbutton(pc,best)
   if sent then pending={mode=mode,e=e,id=e.GUID,deadline=now+5};t:SetString(modes[mode+1])
   else record(e.GUID,now) end
  end)

 elseif k=='crop' then
  local w=panel(425,115);w:SetClickable(false)
  local set=art(w,'garlic_seeds',-90,0,39,true);local t=text(w,'Crop plan',35,10,20);local u=text(w,'',35,-15,18)
  tick(1,function()
   local s=TheWorld.state.season;local sel=selected();local n=sel and sel.prefab:match('^(.-)_seeds$');local d=n and defs[n]
   local plan=Q.smartplan
   if plan then local x,y,z=p.Transform:GetWorldPosition();local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);if plan.tile~=tostring(tx)..','..tostring(tz) or plan.season~=s then plan=nil end end
   plan=plan or makeplan()
   if d and not Q.smartplan then
    set(sel.prefab);t:SetString(name(n)..' / '..s);u:SetString(d.good_seasons[s] and 'In season' or 'Wrong season');u:SetColour(d.good_seasons[s] and .4 or 1,d.good_seasons[s] and 1 or .35,.35,1);show(w,true)
   elseif plan then
    set('garlic_seeds');t:SetString(plan.description)
    u:SetString((plan.need<.01 and 'Balanced' or 'Fertilizer needed')..(plan.unused>0 and ' | '..plan.unused..' free' or ''))
    u:SetColour(plan.need<.01 and .4 or 1,plan.need<.01 and 1 or .65,.35,1);show(w,true)
   else
    local x,y,z=p.Transform:GetWorldPosition()
    if TheWorld.Map:GetTileAtPoint(x,y,z)~=WORLD_TILES.FARMING_SOIL then show(w,false);return end
    t:SetString('No giant-crop plan');u:SetString('Need 4+ seasonal seeds');u:SetColour(1,.65,.35,1);show(w,true)
   end
  end)
 else error('Unknown farm feature '..tostring(k)) end
 say(k..' enabled (Local)')
end
