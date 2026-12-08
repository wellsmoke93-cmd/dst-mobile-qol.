-- Farming & Warly QoL 1.7: local-only. No privileged console commands.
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
  if pc.ismastersim then pc.locomotor:PushAction(a,true)
  elseif not pc.locomotor then if a.action.pre_action_cb then a.action.pre_action_cb(a) end;pc:RemoteActionButton(a,true)
  elseif pc:CanLocomote() then a.preview_cb=function() pc:RemoteActionButton(a,true) end;pc.locomotor:PreviewAction(a,true) end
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
  say(k..' off');return
 end
 if k=='till' then
  local w=panel(115,120);local title=text(w,'2x2',0,-45,20);local mode=1;local dims={{2,2},{3,3},{2,5}}
  local grid,active,index,attempt,nexttry=nil,false,1,0,0
  local function setup()
   local x,y,z=p.Transform:GetWorldPosition();local map=TheWorld.Map
   local tx,tz=map:GetTileCoordsAtPoint(x,y,z);local cx,cy,cz=map:GetTileCenterPoint(tx,tz)
   if not cx or not cz then return false end
   local d=dims[mode];grid={}
   for j=1,d[2] do for i=1,d[1] do grid[#grid+1]={x=cx+(i-(d[1]+1)/2)*(3.7/d[1]),z=cz+(j-(d[2]+1)/2)*(3.7/d[2])} end end
   index=1;attempt=0;nexttry=0;return true
  end
  button(w,'farm_hoe',-35,0,function() active=false;mode=mode%#dims+1;setup();title:SetString(dims[mode][1]..'x'..dims[mode][2]) end)
  local go=button(w,'shovel',35,0,function()
   if active then active=false;Q.tilling=false;title:SetString('Paused');return end
   if setup() then Q.farmmode=0;Q.tilling=true;active=true;title:SetString('Till 0/'..#grid) end
  end)
  local c=p.HUD.controls;local overlay=c:AddChild(W('FarmGrid'));overlay:SetClickable(false);Q[k..'overlay']=overlay
  pcall(function() overlay:MoveToBack() end)
  local dots={}
  for i=1,10 do local d=overlay:AddChild(I('images/global.xml','square.tex'));d:ScaleToSize(9,9);d:SetClickable(false);d:Hide();dots[i]=d end
  local function occupied(q)
   for _,e in ipairs(TheSim:FindEntities(q.x,0,q.z,.34,nil,{'INLIMBO','FX','DECOR'},{'soil','farm_plant'})) do if e:IsValid() then return true end end
   return false
  end
  local function can(q) return TheWorld.Map:CanTillSoilAtPoint(q.x,0,q.z) end
  tick(.12,function()
   local inv=inventory();local held=inv and inv:GetEquippedItem(EQUIPSLOTS.HANDS)
   local equipped=held and (held.prefab=='farm_hoe' or held.prefab=='golden_farm_hoe' or held:HasTag('farmtiller'))
   show(w,equipped or active)
   if not playing() or not equipped then overlay:Hide();return end
   if not active then
    local x,y,z=p.Transform:GetWorldPosition();local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);local id=tostring(tx)..','..tostring(tz)
    if Q.tilltile~=id or not grid then Q.tilltile=id;setup() end
   elseif not grid then setup() end
   if not grid then overlay:Hide();return end
   overlay:Show();local wp=c:GetWorldPosition();local sc=c:GetScale().x
   if sc and sc>0 then for i,d in ipairs(dots) do local q=grid[i];if q then local sx,sy=TheSim:GetScreenPos(q.x,0,q.z);if sx and sy then d:SetPosition((sx-wp.x)/sc,(sy-wp.y)/sc);if occupied(q) then d:SetTint(.35,.8,1,.8) elseif can(q) then d:SetTint(.3,1,.3,.85) else d:SetTint(1,.25,.2,.8) end;d:Show() else d:Hide() end else d:Hide() end end end
   if active and not Q.tilling then active=false;title:SetString('Paused') end
   if not active or GetTime()<nexttry then return end
   local pc=idle();if not pc then return end
   local q=grid[index]
   if not q then active=false;Q.tilling=false;title:SetString('Done');return end
   if occupied(q) or not can(q) or attempt>=2 then index=index+1;attempt=0;title:SetString('Till '..(index-1)..'/'..#grid);return end
   if pointaction(pc,q.x,q.z,ACTIONS.TILL) then attempt=attempt+1;nexttry=GetTime()+1.3 else active=false;Q.tilling=false;title:SetString('Move closer') end
  end)
 elseif k=='farm' then
  local w=panel(225,120);local t=text(w,'OFF',0,-43,20);local mode=0;local modes={'OFF','TEND','HARVEST','PLANT','WATER'}
  local done,last,lasttime={},nil,0
  local b,set=button(w,'wateringcan',0,0,function() end)
  b:SetOnClick(function() if editing() then return end;mode=(mode+1)%#modes;Q.farmmode=mode;if mode>0 then Q.tilling=false end;done={};last=nil;t:SetString(modes[mode+1]);set(({'wateringcan','seeds','carrot','seeds','wateringcan'})[mode+1]) end)
  tick(.4,function()
   local x,y,z=p.Transform:GetWorldPosition()
   local near=TheSim:FindEntities(x,y,z,6,nil,{'INLIMBO','NOCLICK','burning'},{'soil','farm_plant'})
   if mode>0 and Q.farmmode==0 then mode=0;t:SetString('OFF');set('wateringcan') end
   show(w,#near>0 or mode>0)
   if mode==0 then return end
   local pc,inv=idle(mode==3);if not pc then return end
   local now=GetTime();local best,dist
   if mode==4 then
    local held=inv:GetEquippedItem(EQUIPSLOTS.HANDS)
    if not held or (held.prefab~='wateringcan' and held.prefab~='premiumwateringcan') then t:SetString('Equip can');return end
    for _,e in ipairs(near) do local ex,ey,ez=e.Transform:GetWorldPosition();local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(ex,ey,ez);local id=tostring(tx)..','..tostring(tz);if not done[id] then local cx,cy,cz=TheWorld.Map:GetTileCenterPoint(tx,tz);if cx and cz and pointaction(pc,cx,cz,ACTIONS.POUR_WATER_GROUNDTILE) then done[id]=true;t:SetString('WATER');return end end end
    return
   end
   local seed=mode==3 and selected() or nil
   if mode==3 and (not seed or not seed:HasTag('deployedplant') and not seed:HasTag('farmplantable') and not (seed.prefab=='seeds' or seed.prefab:match('_seeds$'))) then t:SetString('Select seeds');return end
   for _,e in ipairs(near) do
    if e:IsValid() and not (e==last and now-lasttime<2) and (mode~=1 or not done[e.GUID]) then
     local a
     if mode==3 and e:HasTag('soil') then
      local picker=p.components.playeractionpicker;for _,act in ipairs(picker:GetUseItemActions(e,seed,true) or {}) do if act.action==ACTIONS.PLANTSOIL then a=act;break end end
      if not a then for _,act in ipairs(picker:GetUseItemActions(e,seed,false) or {}) do if act.action==ACTIONS.PLANTSOIL then a=act;break end end end
     elseif mode~=3 then
      local act=pc:GetActionButtonAction(e)
      if act and ((mode==1 and act.action==ACTIONS.INTERACT_WITH) or (mode==2 and (act.action==ACTIONS.PICK or act.action==ACTIONS.HARVEST))) then a=act end
     end
     if a then local d=p:GetDistanceSqToInst(e);if not dist or d<dist then best,dist=a,d end end
    end
   end
   if not best then return end
   last,lasttime=best.target,now;t:SetString(modes[mode+1])
   if mode==1 then done[last.GUID]=true end
   if mode==3 then
    -- Inventory-item scene action is validated on the server as an ordinary player action.
    if pc.ismastersim then pc:DoAction(best)
    elseif pc.RemoteControllerUseItemOnSceneFromInvTile then pc:RemoteControllerUseItemOnSceneFromInvTile(best,seed) end
   else actionbutton(pc,best) end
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
    set(sel.prefab);t:SetString(name(n)..' / '..s);u:SetString(d.good_seasons[s] and 'In season' or 'Wrong season');u:SetColour(d.good_seasons[s] and .4 or 1,d.good_seasons[s] and 1 or .35,.35,1);show(w,true)
   else
    local x,y,z=p.Transform:GetWorldPosition();local near=TheSim:FindEntities(x,y,z,5,nil,{'INLIMBO'},{'soil','farm_plant'})
    if #near==0 then show(w,false);return end
    set('garlic_seeds')
    local trip=s=='summer' and {'onion','garlic','pepper'} or s=='winter' and {'carrot','asparagus','potato'} or s=='spring' and {'carrot','corn','potato'} or {'carrot','corn','potato'}
    for _,v in ipairs(trip) do local dd=defs[v];if dd and dd.good_seasons[s] then names[#names+1]=name(v) end end
    t:SetString('3 + 3 + 3 / '..s);u:SetString(table.concat(names,' / '));u:SetColour(.98,.91,.77,1);show(w,true)
   end
  end)
 elseif k=='smartpot' then
  local w=panel(-290,360,ANCHOR_RIGHT);w:SetClickable(false);local set=art(w,'cookpot',-104,0,44,true)
  local t=text(w,'Possible dishes',30,20,20);local u=text(w,'',30,-10,18)
  local job,sig,found
  tick(.25,function()
   local pot=openedpot()
   if not pot then sig=nil;job=nil;show(w,false);return end
   local list=inpot(pot);if #list==0 or #list>=4 then sig=nil;job=nil;show(w,false);return end
   local stock=ingredients();local keys={};for n in pairs(stock) do keys[#keys+1]=n end;table.sort(keys)
   local signature=pot.prefab..':'..table.concat(list,',')..':'..table.concat(keys,',')
   for _,n in ipairs(keys) do signature=signature..':'..stock[n] end
   if sig~=signature then
    sig=signature;found={};set('cookpot');t:SetString('Searching...');u:SetString(#list..'/4')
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
    local n=names[1];set(n);t:SetString(name(n)..(#names>1 and ' +'..(#names-1) or ''));u:SetString('Add: '..found[n])
   elseif not job or coroutine.status(job)=='dead' then t:SetString('No match found');u:SetString('Try other ingredients') end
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
  local w=panel(-355,125,ANCHOR_RIGHT);local opened=false;local idx=1
  local t=text(w,'Warly recipes',65,15,20);local u=text(w,'Tap cookbook',65,-13,18);local stats=text(w,'',65,-61,18)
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
   if not opened then t:SetString('Warly recipes');u:SetString('Tap cookbook');stats:SetString('');set('cookbook');show(w,true);return end
   local r=recipes[idx];local n=r[1];set(n);local stock=ingredients();local counts={};eachitem(function(i) counts[i.prefab]=(counts[i.prefab] or 0)+stack(i) end)
   local need,all={},{};for j=2,#r do local v=r[j];need[v]=(need[v] or 0)+1;all[#all+1]=v end
   local names,ready={},true;for v,num in pairs(need) do names[#names+1]=name(v)..' x'..num;if (counts[v] or 0)<num then ready=false end end;table.sort(names)
   local details=table.concat(names,' + ');if #names>2 then details=table.concat(names,' + ',1,2)..'\n'..table.concat(names,' + ',3) end
   local verified=#all==4 and results('portablecookpot',all) or {}
   local ok=false;for _,v in ipairs(verified) do if v==n and #verified==1 then ok=true end end
   if #all==4 and not ok then
    -- Try equivalent local recipe combinations if a build has different ingredient aliases.
    t:SetString(name(n)..' ?');u:SetString(details);stats:SetString('Check recipe in your build')
   else
    t:SetString(name(n)..' '..idx..'/'..#recipes);u:SetString(details);stats:SetString(ready and 'Ingredients ready' or 'Missing ingredients')
    local rr=(getcook().recipes.portablecookpot or {})[n]
    if rr and type(rr.hunger)=='number' then stats:SetString((ready and 'Ready' or 'Missing')..string.format(' | HP %g Food %g San %g',rr.health or 0,rr.hunger,rr.sanity or 0)) end
   end
   stats:SetColour(ready and .4 or 1,ready and 1 or .55,.45,1);show(w,true)
  end)
 else error('Unknown farming feature '..tostring(k)) end
 say(k..' enabled (Local)')
end
