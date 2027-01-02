-- DST Toolkit 4.5.7 / native module
local function actionLocked(p,owner)
 local f=rawget(_G,"TK_ACTION_LOCKED");return type(f)=="function" and f(p,owner) or false
end
local function holdAck(p,owner,q,done)
 local f=rawget(_G,"TK_HOLD_ACK");if type(f)=="function" then f(p,owner,q,done) end
end
-- Manual controls always take priority over background automation.
-- Do not infer input from a moving character alone: native queued actions also walk.
-- This helper is installed before any feature starts, even if modules load separately.
if not rawget(_G,"TK_MANUAL_BUSY") then
 local controls={"CONTROL_MOVE_UP","CONTROL_MOVE_DOWN","CONTROL_MOVE_LEFT","CONTROL_MOVE_RIGHT","CONTROL_ATTACK","CONTROL_CONTROLLER_ATTACK","CONTROL_ACTION","CONTROL_CONTROLLER_ACTION","CONTROL_CONTROLLER_ALTACTION","CONTROL_PRIMARY","CONTROL_SECONDARY","CONTROL_FORCE_ATTACK","CONTROL_FORCE_INSPECT"}
 _G.TK_MANUAL_BUSY=function(p)
  if not p then return true end
  local now=GetTime();local pc=p.components and p.components.playercontroller
  local input=rawget(_G,"TheInput")
  local pressed=pc and (pc.directwalking==true or pc.dragwalking==true)
  if not pressed and input and input.IsControlPressed then
   for _,name in ipairs(controls) do
    local id=rawget(_G,name)
    if type(id)=="number" and input:IsControlPressed(id) then pressed=true;break end
   end
  end
  if p:HasTag("attack") or (p.sg and (p.sg:HasStateTag("attack") or p.sg:HasStateTag("abouttoattack"))) then pressed=true end
  if pressed then p._tk23ManualUntil=now+1.25 end
  return pressed or now<(p._tk23ManualUntil or 0)
 end
end
local manualbusy=_G.TK_MANUAL_BUSY
local function warehousebusy(p)
 return p._tkWarehouse and (p._tkWarehouse.active or p._tkWarehouse.pending)
end
local function tkfixed(b,w,h)
 local f=rawget(_G,"TK_FIX_BUTTON");if f then return f(b,w,h) end
 b.scale_on_focus=false;b.move_on_click=false
 if w and h then b.size_x=w;b.size_y=h;if b.ForceImageSize then b:ForceImageSize(w,h) else b.image:ScaleToSize(w,h) end end
 return b
end
local function tkcolor(b,r,g,bl,a)
 local f=rawget(_G,"TK_BUTTON_COLOUR");if f then f(b,r,g,bl,a) else b.image:SetTint(r,g,bl,a) end
end
local function tkbutton(parent,IB,w,h,kind)
 local f=rawget(_G,"TK_MAKE_BUTTON");if f then return f(parent,w,h,kind) end
 local b=parent:AddChild(IB("images/global.xml","square.tex","square.tex","square.tex"));return tkfixed(b,w,h)
end
local function tkmark(w,root)
 local mark=rawget(_G,"TK_HUD_MARK");if mark then mark(w) else w._tkHud=true end
 local anchor=rawget(_G,"TK_HUD_ANCHOR");if anchor then anchor(root) end
end
local function tktint(parent,im,r,g,b,a,kind)
 local f=rawget(_G,"TK_HUD_TINT");if f then return f(parent,im,r,g,b,a,kind) end
 im:SetTint(r,g,b,a or 1);return im
end
local function tkchild(parent,child)
 local f=rawget(_G,"TK_IS_HUD");if f and f(parent) then child._tkHud=true end
end
return function(k,on)
local p=assert(ThePlayer,'Enter world first');local Q=p._mq7 or {};p._mq7=Q
 local world,hud=TheWorld,p.HUD
 Q._tkScopes=Q._tkScopes or {};local scope={world=world,hud=hud};Q._tkScopes[k]=scope
 local function current() return ThePlayer==p and TheWorld==world and p.HUD==hud and p._mq7==Q and Q._tkScopes[k]==scope end

local W=require('widgets/widget');local I=require('widgets/image');local T=require('widgets/text');local IB=require('widgets/imagebutton')
local function say(s) if s:match(' enabled') or s:match(' off$') then return end;Networking_SystemMessage('Огород: '..s) end
local function valid(w) return w and w.inst and w.inst:IsValid() end
local function kill(w) if valid(w) then w:Kill() end end
local function stop(key) if Q[key] then Q[key]:Cancel();Q[key]=nil end end
local function clear()
stop(k..'task');kill(Q[k..'root']);kill(Q[k..'overlay']);Q[k..'root']=nil;Q[k..'overlay']=nil;p['_mq4farm'..k]=nil
end
local function retire(task)
 if task then task:Cancel() end
 if Q[k..'task']~=task or Q._tkScopes[k]~=scope then return end
 Q[k..'task']=nil;Q._tkScopes[k]=nil
 if k=='farm' then Q.farmmode=0;Q.farmAction=nil;Q.farmPending=nil;Q.farmCancel=nil;Q.smartplan=nil;Q.farmoptions=false;Q.farmbuttons=nil;Q.farmplanner=nil
 else Q.preview=nil end
 local r,o=Q[k..'root'],Q[k..'overlay'];if o and o.StopUpdating then o:StopUpdating() end;kill(o);kill(r);Q[k..'root']=nil;Q[k..'overlay']=nil
 if p._mq7==Q then p['_mq4farm'..k]=nil end
end
local function tick(dt,fn)
stop(k..'task');local task;task=p:DoPeriodicTask(dt,function()
 if Q[k..'task']~=task then if task then task:Cancel() end;return end
 if not current() then retire(task);return end
 local ok,e=pcall(fn)
 if not ok then
  stop(k..'task')
  if k=='farm' then if Q.farmPending and (not Q.farmAction or Q.farmAction.sent) then holdAck(p,'farm',Q.farmPending) end;if Q.farmCancel then pcall(Q.farmCancel,true) end;Q.farmmode=0;Q.smartplan=nil;Q.farmoptions=false;Q.farmbuttons=nil;Q.farmplanner=nil;Q.farmPending=nil else Q.preview=nil end
  kill(Q[k..'root']);kill(Q[k..'overlay']);Q[k..'root']=nil;Q[k..'overlay']=nil;p['_mq4farm'..k]=nil
  local report=rawget(_G,'TK_REPORT');if report then report(k,e) else say(k..': '..tostring(e)) end
 end
end,0);Q[k..'task']=task
end
local function editing() return rawget(_G,'MW_BP_SCREEN')~=nil end
local function playing() local m=rawget(_G,"TK43_NATIVE_MODAL");return (not m or not m(p)) and current() and TheFrontEnd:GetActiveScreen()==p.HUD and not p:HasTag('playerghost') and not editing() end
local function externalcontainer(inv)
 if not inv or not inv.GetOpenContainers then return false end
 local bag=inv:GetOverflowContainer()
 for e in pairs(inv:GetOpenContainers() or {}) do
  local r=e and e.replica;local ii=r and r.inventoryitem
  if not (r and bag and r.container==bag) and not (ii and ii.IsGrandOwner and ii:IsGrandOwner(p)) then return true end
 end
 return false
end
local function show(w,v) w._mq4present=not not v;if v or editing() then w:Show() else w:Hide() end end
local function register(w,key)
p[key]=w;w.MW_bs=1
TheSim:GetPersistentString('mw_bp_pos',function(ok,s)
if not current() or not ok or not s or p[key]~=w or not valid(w) then return end
for l in s:gmatch('[^\n]+') do local n,x,y=l:match('^([^=]+)=([%-%d%.]+),([%-%d%.]+)$');if n==key and tonumber(x) and tonumber(y) then local py=tonumber(y);if k=='farm' then py=math.max(-180,math.min(180,py)) elseif k=='crop' then py=math.max(-300,math.min(-70,py)) end;w:SetPosition(tonumber(x),py,0);break end end
end)
TheSim:GetPersistentString('mw_bp_mult',function(ok,s)
if not current() or not ok or not s or p[key]~=w or not valid(w) then return end
for l in s:gmatch('[^\n]+') do local n,m=l:match('^([^=]+)=([%d%.]+)$');if n==key and tonumber(m) then m=math.max(.4,math.min(2.5,tonumber(m)));w.MW_mult=m;w:SetScale(m,m,m);break end end
end)
end
local function panel(x,y,anchor)
local r=p.HUD:AddChild(W('Farm'..k..'Anchor'));r:SetHAnchor(anchor or ANCHOR_LEFT);r:SetVAnchor(k=='farm' and ANCHOR_MIDDLE or ANCHOR_TOP);r:SetPosition(0,0,0);Q[k..'root']=r
local w=r:AddChild(W('Farm'..k));w:SetPosition(x,y,0);w.MW_mult=1;w:SetScale(1,1,1);tkmark(w,r);register(w,'_mq4farm'..k);return w
end
local function text(w,s,x,y,n)
local styled=rawget(_G,"TK_HUD_TEXT");if styled then return styled(w,CHATFONT or UIFONT or TALKINGFONT or NUMBERFONT,n or 22,s,x,y)end
local t=w:AddChild(T(CHATFONT or UIFONT or TALKINGFONT or NUMBERFONT,n or 22,s));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(.97,.91,.77,1);return t
end
local function art(w,n,x,y,size,slot)
if slot then local bg=w:AddChild(I('images/hud.xml','equip_slot.tex'));bg:ScaleToSize(size+10,size+10);bg:SetPosition(x,y,0);bg:SetClickable(false);tktint(w,bg,1,1,1,.55,'panel') end
local bind=rawget(_G,'MQ4_ICON_BIND')
 if bind then return bind(w,n,x,y,size) end
 local t=w:AddChild(T(NUMBERFONT,15,''));t:SetPosition(x,y,0);t:SetClickable(false)
 local function set(v) t:SetString(v and v:sub(1,4):upper() or '') end
 set(n);return set
end
local function button(w,n,x,y,fn)
local b=w:AddChild(IB('images/hud.xml','equip_slot.tex','equip_slot.tex','equip_slot.tex'));b:SetPosition(x,y,0);tkfixed(b);tkchild(w,b);tktint(w,b.image,.88,.75,.49,.82,'button')
local set=art(b,n,0,0,40,false)
b:SetOnClick(function() if current() and not editing() then fn() end end);return b,set
end
local ru={seeds='Обычные семена',carrot='Морковь',corn='Кукуруза',potato='Картофель',tomato='Помидор',asparagus='Спаржа',eggplant='Баклажан',pumpkin='Тыква',watermelon='Арбуз',dragonfruit='Питайя',durian='Дуриан',garlic='Чеснок',onion='Лук',pepper='Перец',pomegranate='Гранат'}
local function block(w,x,y,width,height,r,g,b,a)
 local q=w:AddChild(I('images/global.xml','square.tex'));q:SetPosition(x,y,0);q:ScaleToSize(width,height);tktint(w,q,r,g,b,a or 1,'panel');q:SetClickable(false);return q
end
local function touch(w,label,x,y,width,height,fn)
 local b=tkbutton(w,IB,width,height,'row');b:SetPosition(x,y,0);tkchild(w,b);tktint(w,b.image,b._tkNativeTexture and 1 or .30,b._tkNativeTexture and 1 or .22,b._tkNativeTexture and 1 or .14,.90,'button')
 local t=text(b,label,0,0,24)
 b:SetOnClick(function() if current() and not editing() and TheFrontEnd:GetActiveScreen()==p.HUD then fn() end end)
 return b,t
end
local function name(n)
 local crop=n:match('^(.-)_seeds$')
 return ru[n] or (crop and ru[crop] and ('Семена: '..ru[crop])) or STRINGS.NAMES[n:upper()] or n
end
local function reasonru(s)
 if not s then return 'Нет подходящей схемы' end
 if s:find('center already planted',1,true) then return 'Центр уже занят' end
 if s:find('L needs',1,true) or s:find('need 8 outer',1,true) then return 'Нужно 8 крайних лунок' end
 if s:find('outer mound',1,true) or s:find('outer grid',1,true) then return 'Неровные лунки: вспаши 3×3' end
 if s:find('existing crops conflict',1,true) then return 'Растения мешают схеме 4+4' end
 if s:find('family spacing',1,true) then return 'Мало соседей одного вида' end
 if s:find('Prepare clean plots',1,true) then return 'Подготовь чистые грядки' end
 if s:find('Try simpler ratios',1,true) then return 'Попробуй меньше культур' end
 if s:find('Planning',1,true) then return 'Подбираю схему...' end
 return 'Нужны совместимые сезонные семена'
end
local function inventory() return p.replica.inventory end
local function eachitem(fn)
local inv=inventory();if not inv then return end
local seen={}
local function add(i)
 if not i or not i:IsValid() or seen[i] then return end
 local ii=i.replica and i.replica.inventoryitem
 if ii and ii.IsLockedInSlot and ii:IsLockedInSlot() then return end
 seen[i]=true;fn(i)
end
for _,i in pairs(inv:GetItems() or {}) do add(i) end
local b=inv:GetOverflowContainer();if b then for _,i in pairs(b:GetItems() or {}) do add(i) end end
end
local function stack(i) local r=i.replica and i.replica.stackable;return r and r:StackSize() or 1 end
local function selected()
local inv=inventory();local a=inv and inv:GetActiveItem()
if a then return a end
local bar=p.HUD.controls and p.HUD.controls.inv
if bar and bar.GetCursorItem then local ok,i=pcall(bar.GetCursorItem,bar);if ok then return i end end
end
local function idle(allowactive)
if not playing() or actionLocked(p,"farm") or manualbusy(p) or warehousebusy(p) or p._mqpause or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) then return nil end
local pc=p.components.playercontroller;local inv=inventory()
if not pc or not inv or not pc:IsEnabled() or pc:IsBusy() or pc:IsDoingOrWorking() or pc.directwalking or pc.dragwalking or p:HasTag("moving") or pc.placer or pc.deployplacer or inv:IsHeavyLifting() or (not allowactive and inv:GetActiveItem()) or p:GetBufferedAction() then return nil end
if inv.classified and inv.classified.IsBusy and inv.classified:IsBusy() then return nil end
local act=p:GetBufferedAction();if p:HasTag('attack') or (p.sg and p.sg:HasStateTag('attack')) or (act and act.action==ACTIONS.ATTACK) then return nil end
local rider=p.replica.rider;if rider and rider:IsRiding() then return nil end
local c=p.replica.combat;local e=c and c:GetTarget();if e and e:IsValid() and p:GetDistanceSqToInst(e)<=36 and e.replica and e.replica.combat and e.replica.combat:GetTarget()==p then return nil end
return pc,inv
end
-- One owned native action and one preview callback, with manual authority.
local FarmNative={}
function FarmNative.cancel(onlyBuffered)
 local rec=Q.farmAction;Q.farmAction=nil
 if not rec then return false end
 local pc=p.components and p.components.playercontroller
 local unsent=pc and not pc.ismastersim and not rec.sent
 if pc and p.GetBufferedAction and p:GetBufferedAction()==rec.a then
  if p.ClearBufferedAction then pcall(p.ClearBufferedAction,p) end
  if not onlyBuffered and not pc.directwalking and not pc.dragwalking then
   if pc.locomotor and pc.locomotor.Stop then pcall(pc.locomotor.Stop,pc.locomotor) end
   if not pc.ismastersim and pc.RemoteStopWalking then pcall(pc.RemoteStopWalking,pc) end
  end
 end
 return unsent
end
function FarmNative.dispatch(pc,a,send,usePush)
 if not a or not current() then return false end
 if pc.ismastersim then
  Q.farmAction={a=a,sent=true,world=world,hud=hud}
  if usePush and pc.locomotor and pc.locomotor.PushAction then pc.locomotor:PushAction(a,true) else pc:DoAction(a) end
  return true
 end
 if not send then return false end
 local rec={a=a,world=world,hud=hud};Q.farmAction=rec
 local function preview()
  if rec.sent or Q.farmAction~=rec or (Q.farmmode or 0)==0 or not playing() or actionLocked(p,"farm") or manualbusy(p) or warehousebusy(p) or p._mqpause or Q.farmoptions or externalcontainer(inventory()) or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) then return end
  rec.sent=true;send()
 end
 if not pc.locomotor then if a.action.pre_action_cb then a.action.pre_action_cb(a) end;preview();return true
 elseif pc.CanLocomote and pc:CanLocomote() then a.preview_cb=preview
  if usePush and pc.locomotor.PreviewAction then pc.locomotor:PreviewAction(a,true) else pc:DoAction(a) end
  return true
 end
 Q.farmAction=nil;return false
end
function FarmNative.actionbutton(pc,a)
 return FarmNative.dispatch(pc,a,pc.RemoteActionButton and function() pc:RemoteActionButton(a,true) end,true)
end
function FarmNative.scene(pc,e,mode)
 if not pc.GetSceneItemControllerAction then return nil end
 local l,r=pc:GetSceneItemControllerAction(e)
 local function allowed(a) return a and a.target==e and ((mode==1 and a.action==ACTIONS.INTERACT_WITH) or (mode==2 and (a.action==ACTIONS.PICK or a.action==ACTIONS.HARVEST))) end
 if allowed(l) then return l,false elseif allowed(r) then return r,true end
end
function FarmNative.dispatchscene(pc,a,right)
 local rpc=RPC and (right and RPC.ControllerAltActionButton or RPC.ControllerActionButton)
 return FarmNative.dispatch(pc,a,rpc and function() SendRPCToServer(rpc,a.action.code,a.target,true,true,a.action.mod_name) end,false)
end
function FarmNative.point(pc,x,z,kind)
 local a,b=pc:GetGroundUseAction(Vector3(x,0,z))
 local act=b and b.action==kind and b or nil
 if not act then return false end
 local function send()
  local pos=act.pos
  if pos and pos.local_pt then SendRPCToServer(RPC.ControllerAltActionButtonPoint,act.action.code,pos.local_pt.x,pos.local_pt.z,true,nil,nil,act.action.mod_name,pos.walkable_platform,pos.walkable_platform~=nil)
  else SendRPCToServer(RPC.ControllerAltActionButtonPoint,act.action.code,x,z,true,nil,nil,act.action.mod_name,nil,false) end
 end
 return FarmNative.dispatch(pc,act,RPC and RPC.ControllerAltActionButtonPoint and send,false)
end

local defs=require('prefabs/farm_plant_defs').PLANT_DEFS
local function cropof(e)
local n=e and e.prefab and e.prefab:match('^farm_plant_(.+)$')
return n and n~='randomseed' and defs[n] and n or nil
end
local function stock()
local s,seen,byCrop={},{},{};local function add(i,active)
if not i or not i:IsValid() or seen[i] then return end;seen[i]=true
local n=i.prefab=='seeds' and 'seeds' or i.prefab:match('^(.-)_seeds$')
if n and (n=='seeds' or defs[n]) then s[n]=(s[n] or 0)+stack(i);if not active and not byCrop[n] then byCrop[n]=i end end
end
eachitem(add);local inv=inventory();if inv then add(inv:GetActiveItem(),true) end
return s,byCrop
end
local function vec(n)
local d=defs[n];local c=d.nutrient_consumption or {0,0,0};local restore=d.nutrient_restoration or {};local sum,restores=0,0
for i=1,3 do sum=sum+(c[i] or 0);if restore[i] then restores=restores+1 end end
local v={};for i=1,3 do v[i]=-(c[i] or 0)+(restore[i] and restores>0 and sum/restores or 0) end
return v
end
local function soilnutrients(cx,cz)
 local map=TheWorld.Map;local tx,tz=map:GetTileCoordsAtPoint(cx,0,cz)
 local fm=TheWorld.components and TheWorld.components.farming_manager
 if fm and fm.GetTileNutrients then local a,b,c=fm:GetTileNutrients(tx,tz);if type(a)=='number' and type(b)=='number' and type(c)=='number' then return {a,b,c},true end end
 for _,e in ipairs(TheSim:FindEntities(cx,0,cz,.6)) do
  if e.prefab=='nutrients_overlay' and e.nutrientlevels and e.nutrientlevels.value then
   local bits=e.nutrientlevels:value();if type(bits)~='number' then return nil end;local lower={0,1,25,50,100};local r={}
   for i=1,3 do r[i]=lower[math.floor(bits/8^(i-1))%8];if not r[i] then return nil end end
   return r,false
  end
 end
end
local function weedsnear(x,z)
 for _,e in ipairs(TheSim:FindEntities(x,0,z,6,{'farm_plant_killjoy'},{'INLIMBO'})) do if e:IsValid() then return true end end
 return false
end
-- Exact weed exclusion from a single enclosing query. The bounding circle
-- covers every original six-unit search, then tests each nearest distance.
-- No global world scan, no false assumption about weeds outside the plot.
local function weedpositions(x,z,r)
 local rows={}
 for _,e in ipairs(TheSim:FindEntities(x,0,z,r,{'farm_plant_killjoy'},{'INLIMBO'})) do
  if e:IsValid() then
   if not e.Transform or not e.Transform.GetWorldPosition then return nil end
   local ex,ey,ez=e.Transform:GetWorldPosition()
   if type(ex)~='number' or type(ey)~='number' or type(ez)~='number' then return nil end
   rows[#rows+1]={x=ex,y=ey,z=ez}
  end
 end
 return rows
end
local function weedat(rows,x,z)
 for _,q in ipairs(rows) do if (q.x-x)^2+q.y^2+(q.z-z)^2<=36 then return true end end
 return false
end
local function plannedweed(context,x,z)
 local key=x..':'..z
 if context.weeds[key]==nil then
  local covered=context.center and (x-context.center.x)^2+(z-context.center.z)^2<=100
  context.weeds[key]=covered and context.weedpos and weedat(context.weedpos,x,z) or (not covered or not context.weedpos) and weedsnear(x,z) or false
 end
 return context.weeds[key]
end
local function anyweed(points)
 if #points==0 then return false end
 local minx,maxx,minz,maxz
 for _,q in ipairs(points) do minx=math.min(minx or q.x,q.x);maxx=math.max(maxx or q.x,q.x);minz=math.min(minz or q.z,q.z);maxz=math.max(maxz or q.z,q.z) end
 local x,z=(minx+maxx)/2,(minz+maxz)/2
 local radius=math.sqrt((maxx-x)^2+(maxz-z)^2)+6.01
 local rows=weedpositions(x,z,radius)
 for _,q in ipairs(points) do if rows and weedat(rows,q.x,q.z) or not rows and weedsnear(q.x,q.z) then return true end end
 return false
end
local function plotstamp(x,z)
 local map=TheWorld.Map;local tx,tz=map:GetTileCoordsAtPoint(x,0,z);local cx,cy,cz=map:GetTileCenterPoint(tx,tz)
 if cx and cz then x,z=cx,cz end
 local a={}
 for _,e in ipairs(TheSim:FindEntities(x,0,z,9,nil,{'INLIMBO'},{'soil','farm_plant','farm_plant_killjoy'})) do
  if e:IsValid() and (e:HasTag('farm_plant') or e:HasTag('farm_plant_killjoy') or (e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK'))) then
   a[#a+1]=tostring(e.GUID)..':'..e.prefab
  end
 end
 table.sort(a);return table.concat(a,',')
end
local function makeplan(scope,onlyL,context)
scope=scope or 4
local work=0;local function pulse(n) work=work+n;if work>=6000 then work=0;coroutine.yield() end end
local map=TheWorld.Map;local x,y,z=p.Transform:GetWorldPosition()
local tx,tz=map:GetTileCoordsAtPoint(x,y,z);local season=TheWorld.state.season
local family=TUNING.FARM_PLANT_SAME_FAMILY_MIN or 4
local maxplants=TUNING.FARM_PANT_OVERCROWDING_MAX_PLANTS or 10
local stocknow=context.stock;local names={}
for n,d in pairs(defs) do
if n~='randomseed' and d.good_seasons and d.good_seasons[season] and d.nutrient_consumption then names[#names+1]=n end
end
table.sort(names)
local function readtileuncached(ix,iz)
local cx,cy,cz=map:GetTileCenterPoint(ix,iz)
if not cx or not cz or map:GetTileAtPoint(cx,0,cz)~=WORLD_TILES.FARMING_SOIL then return end
local tile={id=ix..','..iz,cx=cx,cz=cz,holes={},existing={},counts={},size=0}
for _,e in ipairs(TheSim:FindEntities(cx,0,cz,3.1,nil,{'INLIMBO'},{'soil','farm_plant','farm_plant_killjoy'})) do
if e:IsValid() then
local ex,ey,ez=e.Transform:GetWorldPosition();local ax,az=map:GetTileCoordsAtPoint(ex,ey,ez)
if ax==ix and az==iz then
if e:HasTag('farm_plant_killjoy') then return end
if e:HasTag('farm_plant') then
local n=cropof(e)
if not n or e:HasTag('farm_plant_killjoy') or not defs[n].good_seasons or not defs[n].good_seasons[season] then return end
tile.size=tile.size+1;tile.counts[n]=(tile.counts[n] or 0)+1
tile.existing[#tile.existing+1]={crop=n,x=ex,z=ez}
elseif e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK') then
tile.holes[#tile.holes+1]={e=e,id=e.GUID,x=ex,z=ez}
end
end
end
end
if tile.size>maxplants then return end
return tile
end
local function readtile(ix,iz)
 local key=ix..','..iz
 local q=context.tiles[key]
 if q==nil then q=readtileuncached(ix,iz) or false;context.tiles[key]=q end
 return q or nil
end
local sets={}
if scope==1 then sets={{{0,0}}}
elseif scope==2 then sets={{{0,0},{1,0}},{{0,0},{-1,0}},{{0,0},{0,1}},{{0,0},{0,-1}}}
elseif scope==4 then
for _,dx in ipairs({1,-1}) do for _,dz in ipairs({1,-1}) do sets[#sets+1]={{0,0},{dx,0},{0,dz},{dx,dz}} end end
else return nil,'Invalid scope' end
local best;local foundtiles=false;local balanced=false;local tries=0
local layoutwhy
-- v1.7.7: assign real outer mounds independently on each tile.
local function pairlayout(q,groups,orientation)
 local pts={}
 for _,h in ipairs(q.existing) do pts[#pts+1]=h end
 for _,h in ipairs(q.holes) do pts[#pts+1]=h end
 local function fail(s) return nil,q.id..': '..s end
 if #pts<8 or #pts>9 then return fail('L needs 8 outer; found '..#pts) end
 local center,cd
 for i,h in ipairs(pts) do
  local d=(h.x-q.cx)^2+(h.z-q.cz)^2
  if not cd or d<cd then center,cd=i,d end
 end
 if cd and cd<=.70^2 then
  if pts[center].crop then return fail('center already planted') end
  table.remove(pts,center)
 end
 if #pts~=8 then return fail('need 8 outer holes; found '..#pts) end
 local spacing=math.max(1.25,TUNING.FARM_TILL_SPACING or 1.25)+.025
 local perimeter={1,2,3,4,6,7,8,9}
 local choices={}
 for i,h in ipairs(pts) do
  local list={}
  for _,j in ipairs(perimeter) do
   local x=q.cx+((j-1)%3-1)*spacing
   local z=q.cz+(math.floor((j-1)/3)-1)*spacing
   local d=(h.x-x)^2+(h.z-z)^2
   if d<=.90^2 then list[#list+1]={j=j,d=d} end
  end
  if #list==0 then return fail('outer mound off grid') end
  table.sort(list,function(a,b) return a.d<b.d end)
  choices[#choices+1]={h=h,list=list}
 end
 table.sort(choices,function(a,b) return #a.list<#b.list end)
 local slots,bestslots,bestcost={}
 local function match(i,cost)
  if bestcost and cost>=bestcost then return end
  if i>#choices then
   bestcost=cost;bestslots={}
   for j,h in pairs(slots) do bestslots[j]=h end
   return
  end
  local a=choices[i]
  for _,v in ipairs(a.list) do if not slots[v.j] then
   slots[v.j]=a.h;match(i+1,cost+v.d);slots[v.j]=nil
  end end
 end
 match(1,0)
 if not bestslots then return fail('outer grid overlaps; retill') end
 local base='AAAA.BBBB'
 for offset=0,7 do
  local variant=(orientation+offset)%8
  local out,ok={},true
  for _,i in ipairs(perimeter) do
   local x,z=(i-1)%3-1,math.floor((i-1)/3)-1
   if variant>=4 then x=-x end
   for r=1,variant%4 do x,z=-z,x end
   local j=(z+1)*3+x+2
   local n=groups[base:sub(j,j)=='A' and 1 or 2].n
   local h=bestslots[i]
   if h.crop and h.crop~=n then ok=false;break end
   if not h.crop then out[#out+1]={h=h,n=n} end
  end
  if ok then return out,'L+L' end
 end
 return fail('existing crops conflict with L+L')
end
for _,offsets in ipairs(sets) do
local tiles,good={},true;local capacity=maxplants;local existing={};local mincount={};local cx,cz=0,0
for _,o in ipairs(offsets) do
local q=readtile(tx+o[1],tz+o[2]);if not q then good=false;break end
tiles[#tiles+1]=q;cx=cx+q.cx;cz=cz+q.cz
capacity=math.min(capacity,q.size+#q.holes)
for n,c in pairs(q.counts) do existing[n]=(existing[n] or 0)+c;mincount[n]=math.max(mincount[n] or 0,c) end
end
if good then
foundtiles=true;cx=cx/#tiles;cz=cz/#tiles
local seedlimit={};local available={};local vectors={}
for _,n in ipairs(names) do
local max=math.min(capacity,math.floor(((stocknow[n] or 0)+(existing[n] or 0))/#tiles))
local lo=mincount[n] or 0
if max<lo then good=false;break end
if max>0 then available[#available+1]=n;seedlimit[n]={lo=lo,hi=max};vectors[n]=vec(n) end
end
if good then
local counts={};local candidates={};local enumerated=0
local function enumerate(i,total,a,b,c)
enumerated=enumerated+1;if enumerated>40000 then return end;pulse(1);if total>capacity then return end
if i>#available then
if total*#tiles<=0 or math.abs(a)>.001 or math.abs(b)>.001 or math.abs(c)>.001 then return end
local jobs=0;local types=0;local variety=0;local demand={0,0,0}
for _,n in ipairs(available) do
local count=counts[n] or 0
if count>0 then
if count*#tiles<(defs[n].family_min_count or family) then return end
types=types+1
for k=1,3 do demand[k]=demand[k]+count*(defs[n].nutrient_consumption[k] or 0) end
if n=='garlic' or n=='pepper' or n=='onion' then variety=variety+1 end
end
jobs=jobs+count*#tiles-(existing[n] or 0)
end
if jobs<=0 or (onlyL and (types~=2 or total~=8)) then return end
if onlyL then for _,n in ipairs(available) do local c=counts[n] or 0;if c~=0 and c~=4 then return end end end
balanced=true;local v={};for n,cnt in pairs(counts) do if cnt>0 then v[n]=cnt end end
local risk=0;for k=1,3 do risk=risk+math.max(0,demand[k]-(TUNING.STARTING_NUTRIENTS_MIN or 20)) end
candidates[#candidates+1]={counts=v,score=jobs*100-types*12-risk*3+(v.potato and v.tomato and total==8 and types==2 and 8 or 0),total=total,demand=demand,risk=risk}
return
end
local n=available[i];local lim=seedlimit[n];local v=vectors[n]
for count=lim.lo,math.min(lim.hi,capacity-total) do
if count==0 or count*#tiles>=(defs[n].family_min_count or family) then
counts[n]=count;enumerate(i+1,total+count,a+v[1]*count,b+v[2]*count,c+v[3]*count)
end
end
counts[n]=nil
end
enumerate(1,0,0,0,0)
local function signature(c)
local v={};for n,qty in pairs(c.counts) do v[#v+1]=n..':'..qty end
table.sort(v);return table.concat(v,',')
end
for _,c in ipairs(candidates) do c.signature=signature(c) end
table.sort(candidates,function(a,b) if a.score~=b.score then return a.score>b.score end return a.signature<b.signature end)
local function layout(candidate,orderkind,sortkind)
pulse(100);local groups={}
for n,c in pairs(candidate.counts) do groups[#groups+1]={n=n,c=c} end
table.sort(groups,function(a,b)
if orderkind==1 and a.c~=b.c then return a.c<b.c end
if orderkind==2 and a.c~=b.c then return a.c>b.c end
if orderkind==4 then return a.n>b.n end
return a.n<b.n
end)
local jobs,all,used={}, {},{}
local shape='Calculated'
local pair=#groups==2 and groups[1].c==4 and groups[2].c==4
-- General combinations: mirror planting priorities toward shared seams.
local function key(h,q)
 local lx,lz=h.x-q.cx,h.z-q.cz
 local u=lx*(q.cx>cx and -1 or 1)
 local v=lz*(q.cz>cz and -1 or 1)
 local kind=(sortkind-1)%12+1
 -- Staggered inner bands: up to four singleton families can share
 -- a 2x2 plot without all demanding the same inner corner.
 if sortkind>=13 and sortkind<=24 then
  local tier=(q.cx~=cx and u<-.25 and 1 or 0)+(q.cz~=cz and v<-.25 and 1 or 0)
  local dx=kind%2==0 and -lx or lx
  local dz=math.floor((kind-1)/2)%2==0 and lz or -lz
  local axis=kind<=4 and dx or kind<=8 and dz or dx+dz
  return tier*100+axis,kind<=4 and dz or dx
 end
 local a
 if kind==1 then a=-u-v
 elseif kind==2 then a=-u
 elseif kind==3 then a=-v
 elseif kind==4 then a=-math.min(u,v)
 elseif kind==5 then a=-math.max(u,v)
 elseif kind==6 then a=u+v
 elseif kind==7 then a=u
 elseif kind==8 then a=v
 elseif kind==9 then a=math.abs(u-v)
 elseif kind==10 then a=math.abs(u+v)
 elseif kind==11 then a=u*u+v*v
 else a=-(u*u+v*v) end
 local b=math.floor((sortkind-1)/12)%2==0 and -u or -v
 return a,b
end
for _,q in ipairs(tiles) do
local holes={};for _,h in ipairs(q.holes) do holes[#holes+1]=h end
table.sort(holes,function(a,b)
local ax,az=key(a,q);local bx,bz=key(b,q)
ax=math.floor(ax*100+.5);bx=math.floor(bx*100+.5)
if ax~=bx then return ax<bx end
if az~=bz then return az<bz end
return a.id<b.id
end)
for _,e in ipairs(q.existing) do all[#all+1]=e end
local function add(h,n)
local item={e=h.e,id=h.id,crop=n,x=h.x,z=h.z,tile=q.id}
jobs[#jobs+1]=item;all[#all+1]=item;used[n]=(used[n] or 0)+1
end
if pair and onlyL then
 local pattern,label=pairlayout(q,groups,(sortkind-1)%8)
 if not pattern then layoutwhy=label;return end
 shape=label
 for _,v in ipairs(pattern) do add(v.h,v.n) end
else
 shape=candidate.total..' / tile'
 for _,g in ipairs(groups) do
  local missing=g.c-(q.counts[g.n] or 0)
  if missing<0 then return end
  for j=1,missing do
   local idx=1
   if sortkind>=25 and #q.existing>0 then
    local bestdist
    for i,h in ipairs(holes) do
     for _,e in ipairs(q.existing) do if e.crop==g.n then
      local dist=(h.x-e.x)^2+(h.z-e.z)^2
      if not bestdist or dist<bestdist then idx=i;bestdist=dist end
     end end
    end
   end
   local h=table.remove(holes,idx);if not h then return end
   add(h,g.n)
  end
 end
end
end
for _,a in ipairs(all) do
if plannedweed(context,a.x,a.z) then layoutwhy='Nearby weeds';return end
local d=defs[a.crop];local radius=d.family_check_dist or TUNING.FARM_PLANT_SAME_FAMILY_RADIUS or 4
local count=0
for _,b in ipairs(all) do if a.crop==b.crop and (a.x-b.x)^2+(a.z-b.z)^2<=radius*radius+.0001 then count=count+1 end end
if count<(d.family_min_count or family) then layoutwhy='family spacing: '..a.crop..' '..count;return end
end
local need={};local desc={};local totals={}
for _,g in ipairs(groups) do desc[#desc+1]=name(g.n)..' x'..g.c;need[g.n]=used[g.n] or 0;if need[g.n]>0 then totals[#totals+1]=name(g.n)..' x'..need[g.n] end end
local ids={};local free=0;local risk=candidate.risk;local checked=true
for _,q in ipairs(tiles) do
 ids[q.id]=true;free=free+#q.holes
 local actual=soilnutrients(q.cx,q.cz)
 if actual then for i=1,3 do risk=math.max(risk,math.max(0,candidate.demand[i]-actual[i])) end else checked=false end
end
return {jobs=jobs,done={},season=season,description=table.concat(desc,' + '),totaldescription=table.concat(totals,' + '),perTile=candidate.total,need=0,required=need,unused=free-#jobs,tile=tx..','..tz,tiles=ids,scope=#tiles,score=candidate.score,shape=shape,demand=candidate.demand,risk=risk,soilchecked=checked,expected=all}
end
for _,candidate in ipairs(candidates) do
if tries>=1152 or (best and candidate.score<=best.score) then break end
local plan
for sort=1,36 do
for order=1,4 do tries=tries+1;plan=layout(candidate,order,sort);if plan then break end end
if plan then break end
end
if plan then best=plan;break end
end
end
end
end
if best then return best end
return nil,tries>=1152 and 'Try simpler ratios' or not foundtiles and 'Prepare clean plots' or balanced and (layoutwhy or 'Layout blocked: incompatible crop pattern') or 'Need matching in-season seeds; try fewer tiles'
end


-- Direct fallback for breeding and giant plans that need fertilizer.
-- Use only prepared mounds, keep existing crops, obey ten-per-tile and preserve family spacing.
local function simpleplan(scope,giant,context)
 local map=TheWorld.Map;local x,y,z=p.Transform:GetWorldPosition()
 local tx,tz=map:GetTileCoordsAtPoint(x,y,z);local season=TheWorld.state.season
 local st=context.stock;local maxplants=TUNING.FARM_PANT_OVERCROWDING_MAX_PLANTS or 10
 local sets={{{0,0}}}
 if scope==2 then sets={{{0,0},{1,0}},{{0,0},{-1,0}},{{0,0},{0,1}},{{0,0},{0,-1}}}
 elseif scope==4 then sets={};for _,dx in ipairs({1,-1}) do for _,dz in ipairs({1,-1}) do sets[#sets+1]={{0,0},{dx,0},{0,dz},{dx,dz}} end end end
 local best
 for _,offsets in ipairs(sets) do
  local avail={};for n,c in pairs(st) do if (n=='seeds' and not giant) or (defs[n] and defs[n].good_seasons and defs[n].good_seasons[season]) then avail[n]=c end end
  local plan={jobs={},done={},expected={},tiles={},required={},scope=scope,season=season,tile=tx..','..tz,unused=0,risk=giant and 1 or 0,description=giant and 'Группы • нужна подкормка' or 'Разведение семян',kind=giant and 'giant' or 'breed'}
  local good=true
  for _,o in ipairs(offsets) do
   local ix,iz=tx+o[1],tz+o[2];local cx,cy,cz=map:GetTileCenterPoint(ix,iz)
   if not cx or not cz or map:GetTileAtPoint(cx,0,cz)~=WORLD_TILES.FARMING_SOIL then good=false;break end
   local id=ix..','..iz;plan.tiles[id]=true
   local holes,localplants={},{};local blocked=false;local weeds=0
   local entities=context.raw[id]
   if not entities then entities=TheSim:FindEntities(cx,0,cz,3.1,nil,{'INLIMBO'},{'soil','farm_plant','farm_plant_killjoy'});context.raw[id]=entities end
   for _,e in ipairs(entities) do
    if e:IsValid() then
     local ex,ey,ez=e.Transform:GetWorldPosition();local ax,az=map:GetTileCoordsAtPoint(ex,ey,ez)
     if ax==ix and az==iz then
      if e:HasTag('farm_plant_killjoy') then blocked=true;weeds=weeds+1
      elseif e:HasTag('farm_plant') then
       local q={x=ex,z=ez,crop=cropof(e) or 'seeds'};plan.expected[#plan.expected+1]=q;localplants[#localplants+1]=q
      elseif e:HasTag('soil') and not e:HasTag('NOBLOCK') and not e:HasTag('NOCLICK') then holes[#holes+1]={e=e,id=e.GUID,x=ex,z=ez,tile=id} end
     end
    end
   end
   if giant and blocked then good=false;break end
   if blocked then plan.weeds=true end
   if giant then for i=#holes,1,-1 do local h=holes[i];if plannedweed(context,h.x,h.z) then table.remove(holes,i) end end end
   local cap=math.min(#holes,maxplants-#localplants-weeds)
   local function family(n,q,list)
    if n=='seeds' then return 0 end
    local d=defs[n];local r=d.family_check_dist or TUNING.FARM_PLANT_SAME_FAMILY_RADIUS or 4;local cnt=0
    for _,a in ipairs(list) do if a.crop==n and (q.x-a.x)^2+(q.z-a.z)^2<=r*r then cnt=cnt+1 end end
    return cnt
   end
   while cap>0 do
    local chosen,group,score
    for n,c in pairs(avail) do
     if c>0 then
      local min=(n~='seeds' and (defs[n].family_min_count or TUNING.FARM_PLANT_SAME_FAMILY_MIN or 4)) or 1
      -- Try each hole as the cluster anchor. Require every giant plant to have its family.
      for _,anchor in ipairs(holes) do
       local near={};for _,h in ipairs(holes) do near[#near+1]=h end
       table.sort(near,function(a,b)local ad=(a.x-anchor.x)^2+(a.z-anchor.z)^2;local bd=(b.x-anchor.x)^2+(b.z-anchor.z)^2;if ad==bd then return a.id<b.id end;return ad<bd end)
       local cnt=math.min(c,cap,math.max(min, min-family(n,anchor,localplants)))
       if n=='seeds' then cnt=1 end
       local trial={};for _,a in ipairs(localplants) do trial[#trial+1]=a end
       local g={};for j=1,cnt do local h=near[j];g[#g+1]=h;trial[#trial+1]={x=h.x,z=h.z,crop=n} end
       local complete=n~='seeds';for _,h in ipairs(g) do if family(n,h,trial)<min then complete=false;break end end
       if complete or not giant then
        local val=(n=='seeds' and -10000 or (complete and 1000 or 0)) + (giant and cnt*100 or 100-math.min(99,c)) + cnt
        if not score or val>score or (val==score and n<chosen) then chosen,group,score=n,g,val end
       end
      end
     end
    end
    if not chosen then break end
    for _,h in ipairs(group) do
     h.crop=chosen;plan.jobs[#plan.jobs+1]=h;plan.expected[#plan.expected+1]=h;localplants[#localplants+1]=h
     plan.required[chosen]=(plan.required[chosen] or 0)+1;avail[chosen]=avail[chosen]-1;cap=cap-1
     for j,a in ipairs(holes) do if a==h then table.remove(holes,j);break end end
    end
   end
   plan.unused=plan.unused+#holes
  end
  if good and #plan.jobs>0 and (not best or #plan.jobs>#best.jobs) then best=plan end
 end
 return best
end
local function autoplan(giant)
 -- A balanced growth plan wins over fertilizer-dependent arrangements.
 local best;local context={stock=stock(),tiles={},raw={},weeds={}}
 if giant then
  local x,y,z=p.Transform:GetWorldPosition();local m=TheWorld.Map
  local tx,tz=m:GetTileCoordsAtPoint(x,y,z);local cx,cy,cz=m:GetTileCenterPoint(tx,tz)
  if cx and cz then context.center={x=cx,z=cz};context.weedpos=weedpositions(cx,cz,16.01) end
  for _,scope in ipairs({1,2,4}) do
   local pl=makeplan(scope,false,context)
   if pl and (not best or #pl.jobs>#best.jobs) then best=pl;best.kind='giant';best.balanced=true end
   coroutine.yield()
  end
  if best then return best end
 end
 for _,scope in ipairs({1,2,4}) do
  local pl=simpleplan(scope,giant,context)
  if pl and (not best or #pl.jobs>#best.jobs) then best=pl end
  coroutine.yield()
 end
 if best then return best end
 return nil,giant and 'Нужны группы сезонных семян и лунки' or 'Нет сезонных или обычных семян / лунок'
end

if k=='farm' and Q.farmCancel then if Q.farmPending and (not Q.farmAction or Q.farmAction.sent) then holdAck(p,'farm',Q.farmPending) end;Q.farmCancel(true) end
clear()
if k=='farm' then Q.farmmode=0;Q.smartplan=nil;Q.preview=nil;Q.farmoptions=false;Q.farmbuttons=nil;Q.farmplanner=nil;Q.farmPending=nil elseif k=='crop' then Q.preview=nil end
if not on then say(k..' off');return end
if k=='farm' then
Q.farmCancel=FarmNative.cancel
-- PC-style farm dock: actual equipment-slot controls, large item art, no card background.
-- Bottom inventory remains untouched. Full planner appears only on explicit tap.
local w=panel(152,72);local heading=text(w,'ОГОРОД',-79,84,24)
heading:SetColour(.91,.83,.66,1)
local seasonlabel=text(w,'',79,84,22)
local t=text(w,'Выбери задачу',0,-89,23)
local originalSet=t.SetString;local textMemo='Выбери задачу';function t:SetString(v) if textMemo~=v then textMemo=v;originalSet(self,v) end end
if t.SetRegionSize then t:SetRegionSize(285,30);t:SetHAlign(ANCHOR_MIDDLE) end
local bar=block(w,-142,-107,1,3,.64,.84,.42,1);bar:Hide()
local farmseasons={autumn='Осень',winter='Зима',spring='Весна',summer='Лето'}
local lastUIPlan,lastUISummary,lastUIPct
local function planui(plan,mode)
 local season=farmseasons[TheWorld.state.season] or tostring(TheWorld.state.season)
 local total,done=0,0
 if plan and plan.jobs then total=#plan.jobs;for _,q in ipairs(plan.jobs) do if plan.done[q.id] then done=done+1 end end end
 local summary=season
 if plan and plan.scope then summary=season..' | '..plan.scope..' гр.' elseif Q.farmWorkCount and Q.farmWorkCount>0 then summary=season..' | '..Q.farmWorkCount..' гр.' end
 if lastUISummary~=summary then seasonlabel:SetString(summary);lastUISummary=summary end
 local pct=total>0 and done/total or 0
 if plan and total>0 and mode==4 then
  if lastUIPlan~=plan or lastUIPct~=pct then local width=math.max(1,284*pct);bar:ScaleToSize(width,3);bar:SetPosition(-142+width/2,-107);bar:Show() end
 else bar:Hide() end
 lastUIPlan,lastUIPct=plan,pct
end
local mode=0;local modes={'Стоп','Уход','Урожай','Посадка','Посадка','Полив'}
local scope=1;Q.smartscope=1
local pending,seedname,plan,manualtile,search,worktiles,searchkey;local attempts,watered={},{};local planted,harvested,tended=0,0,0;local returnnext=0
local targetsCache,targetScanAt=nil,0
local retiredPending
local expanded=false;Q.farmoptions=false
local kind,activebutton;local buttons={};local startmode
local function reset()
 pending=nil;Q.farmPending=retiredPending;attempts={};watered={};seedname=nil;plan=nil;search=nil;searchkey=nil;manualtile=nil;worktiles=nil;planted=0;harvested=0;tended=0;targetsCache=nil;targetScanAt=0;Q.farmWorkCount=nil;returnnext=0;Q.smartplan=nil;Q.preview=nil
end
local function selectmode()
 for n,b in pairs(buttons) do
  local selected=n==activebutton
  if b._tkFarmSelected then if selected then b._tkFarmSelected:Show() else b._tkFarmSelected:Hide() end end
  if b._tkFarmLabel then b._tkFarmLabel:SetColour(selected and .76 or .96,selected and 1 or .91,selected and .48 or .77,1) end
  tktint(w,b.image,selected and .79 or 1,selected and 1 or .91,selected and .65 or .81,.95,'button')
 end
end
local function finish(message,keepplan)
 FarmNative.cancel(false)
 mode=0;Q.farmmode=0;activebutton=nil;pending=nil;Q.farmPending=retiredPending;search=nil;searchkey=nil;worktiles=nil;targetsCache=nil;Q.farmWorkCount=nil;selectmode();t:SetString(message)
 if keepplan and plan then plan.completedstamp=(function() local x,y,z=p.Transform:GetWorldPosition();return plotstamp(x,z) end)();Q.preview=nil
 else plan=nil;Q.smartplan=nil;Q.preview=nil end
end
local gotext={SetString=function()end,SetColour=function()end}
local function planttiles(pl) local list={};for id in pairs(pl.tiles) do local a,b=id:match('^(%-?%d+),(%-?%d+)$');local x,y,z=TheWorld.Map:GetTileCenterPoint(tonumber(a),tonumber(b));list[#list+1]={id=id,x=x,z=z} end;return list end
local function slot(parent,prefab,label,x,y,size,fn,tooltip)
 local b=parent:AddChild(IB('images/hud.xml','equip_slot.tex','equip_slot.tex','equip_slot.tex'))
 b:SetPosition(x,y,0);tkfixed(b,size,size);tkchild(parent,b)
 tktint(parent,b.image,1,.92,.79,.96,'button')
 if prefab then art(b,prefab,0,2,size*.72,false)
 else block(b,0,0,size*.38,size*.38,.87,.32,.25,1) end
 local l=text(b,label,0,-size*.53,20)
 if b.SetTooltip and tooltip then b:SetTooltip(tooltip) end
 b:SetOnClick(function() if playing() then fn() end end)
 return b,l
end
local keys={{'giant','Гиганты',4,'pumpkin'},{'breed','Семена',4,'seeds'},{'care','Уход',1,'gardeneerhat'},{'harvest','Сбор',2,'carrot'},{'water','Полив',5,'wateringcan'},{'stop','Стоп',0,nil}}
local openplanner,closeplanner
-- Six distinct native item tiles, 56-unit touch targets. The first opens the
-- full planner rather than immediately issuing an action; other actions are direct.
for i,spec in ipairs(keys) do
 local n,label,m=spec[1],spec[2],spec[3]
 local xx=i<=3 and (-35+(i-1)*70) or (-70+(i-4)*70);local yy=i<=3 and 41 or -29
 local b,l=slot(w,spec[4],label,xx,yy,62,function()
  if startmode then startmode(n,m) end
 end,label)
 b._tkFarmSelected=block(b,0,-17,50,3,.72,.93,.40,1)
 b._tkFarmLabel=l;buttons[n]=b
end
-- Explicit small planner opener, separate from the direct planting commands.
local planbutton=slot(w,'gardeneerhat','План',-105,41,62,function() if openplanner then openplanner() end end,'План посадки и сезоны')
heading:SetPosition(-79,84)
Q.farmbuttons=buttons;Q.farmbuttons.plan=planbutton
startmode=function(n,m)
 if not playing() then return end
 if m==0 or activebutton==n then
  if pending then retiredPending=pending;retiredPending.deadline=math.max(retiredPending.deadline,GetTime()+1) end
  if expanded and closeplanner then closeplanner() end
  reset();finish('Остановлено');return
 end
 if expanded then t:SetString('Закрой планировщик');return end
 if actionLocked(p,'farm') or retiredPending or pending or (Q.tillPending and GetTime()<=(Q.tillPending.deadline or 0)) then t:SetString('Дождись завершения действия');return end
 if p._mqpause then t:SetString('Сними общую паузу');return end
 if p._tkBlueprint and (p._tkBlueprint.active or p._tkBlueprint.pending) then t:SetString('Останови стройку');return end
 local a=p._mq178r;if a and a.fishing and a.fishing.active then t:SetString('Останови рыбалку');return end
 if warehousebusy(p) then t:SetString('Останови склад');return end
 if p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options) then t:SetString('Сначала закончи готовку');return end
 local x,y,z=p.Transform:GetWorldPosition();local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z)
 if TheWorld.Map:GetTileAtPoint(x,y,z)~=WORLD_TILES.FARMING_SOIL then t:SetString('Встань на грядку');return end
 local last=Q.farm24LastTiles;reset();kind=n;mode=m;Q.farmmode=m;Q.tilling=false;activebutton=n;selectmode();manualtile=tx..','..tz;t:SetString('Запуск...')
 if m~=4 and last then for _,q in ipairs(last) do if q.id==manualtile then worktiles=last;break end end end
end

selectmode()
-- Gardeneer/FarmCalc style: seasonal registry, seed quantity tiles, real plot
-- preview. Native parchment frame, no world actions while inspecting.
local planner=p.HUD:AddChild(W('FarmPlanner44'));Q.farmoverlay=planner
planner:SetHAnchor(ANCHOR_MIDDLE);planner:SetVAnchor(ANCHOR_MIDDLE);planner:SetPosition(0,0,0)
planner:SetScaleMode(SCALEMODE_PROPORTIONAL or 1);planner:Hide()
local frame=rawget(_G,'TK_DRAW_FRAME')
if frame then pcall(frame,planner,860,510) else block(planner,0,0,860,510,.12,.08,.04,.97) end
local title=text(planner,'План посадки',-196,217,33)
art(planner,'gardeneerhat',-385,217,42,true)
local sub=text(planner,'Сезон',-318,169,25);sub:SetColour(.88,.77,.57,1)
local close=touch(planner,'Закрыть',340,216,148,44,function() if closeplanner then closeplanner() end end)
local viewseason,viewkind,viewcrop,viewjob,viewplan,viewkey,viewwhy,viewstamp
local clearpreview
local function invalidatepreview() viewjob=nil;viewplan=nil;viewkey=nil;viewstamp=nil;if clearpreview then clearpreview() end end
local seasonbuttons={}
for j,ss in ipairs({'autumn','winter','spring','summer'}) do
 local ss=ss;local b,l=touch(planner,farmseasons[ss],-320,120-(j-1)*49,152,43,function() viewseason=ss;invalidatepreview() end)
 seasonbuttons[ss]={b=b,l=l}
end
-- 14 crop types presented as actual inventory art, not abbreviations;
-- local seed counts and season state provide at-a-glance availability.
local seeds={}
local order={};for crop,d in pairs(defs) do if crop~='randomseed' and d.good_seasons then order[#order+1]=crop end end;table.sort(order)
order[#order+1]='seeds'
for j,crop in ipairs(order) do
 local crop=crop;local col=(j-1)%8;local row=math.floor((j-1)/8)
 local b,l=slot(planner,crop=='seeds' and 'seeds' or crop..'_seeds','',-343+col*98,-120-row*69,61,function() viewcrop=crop;viewstamp=nil end,name(crop))
 local count=text(b,'0',20,21,23)
 local mark=block(b,-20,22,10,3,.6,.85,.3,1)
 seeds[crop]={b=b,l=l,count=count,mark=mark}
end
local cropdetail=text(planner,'Выбери семена для справки',0,-234,23)
if cropdetail.SetRegionSize then cropdetail:SetRegionSize(790,32);cropdetail:SetHAlign(ANCHOR_MIDDLE) end
local plantnote=text(planner,'СЕМЕНА В ИНВЕНТАРЕ',-263,-74,19);plantnote:SetColour(.91,.82,.59,1)
local sep=block(planner,0,-86,800,2,.67,.53,.30,.9)
local big,bt=touch(planner,'ГИГАНТЫ',-15,166,194,44,function() viewkind='giant';invalidatepreview() end)
local breed,br=touch(planner,'РАЗВЕДЕНИЕ',205,166,216,44,function() viewkind='breed';invalidatepreview() end)
local plantext=text(planner,'',43,117,25)
local planinfo=text(planner,'',294,78,21)
local planrisk=text(planner,'',294,47,19)
if planinfo.SetRegionSize then planinfo:SetRegionSize(240,48);planinfo:SetHAlign(ANCHOR_MIDDLE) end
if planrisk.SetRegionSize then planrisk:SetRegionSize(240,46);planrisk:SetHAlign(ANCHOR_MIDDLE) end
-- Reusable native seed icon matrix maps the actual known jobs to exact positions.
local preview={}
for j=1,40 do
 local cell=planner:AddChild(W('FarmPlanCell'..j));cell:SetClickable(false);cell:Hide()
 local set=art(cell,'seeds',0,0,18,true);preview[j]={w=cell,set=set}
end
local start,st=touch(planner,'ПОСАДИТЬ',294,-25,228,58,function()
 if viewseason~=TheWorld.state.season then planinfo:SetString('Только текущий сезон');return end
 if not viewplan then planinfo:SetString('Дождись готового плана');return end
 local n=viewkind;local chosen=viewplan
 local x,y,z=p.Transform:GetWorldPosition();local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z)
 if chosen.tile~=tx..','..tz or chosen.season~=TheWorld.state.season or chosen.kind~=n then planinfo:SetString('Грядка или режим изменились • пересчёт');invalidatepreview();return end
 closeplanner();startmode(n,4)
 if mode==4 then plan=chosen;Q.smartplan=plan;scope=plan.scope;Q.smartscope=scope end
end)
Q.farmplanner={root=planner,seasonbuttons=seasonbuttons,start=start,giant=big,breed=breed,seedslots=seeds}
clearpreview=function() for _,q in ipairs(preview) do q.w:Hide() end end
closeplanner=function()
 expanded=false;Q.farmoptions=false;planner:Hide();viewjob=nil;viewplan=nil;viewkey=nil;clearpreview()
end
Q.farmplanner.close=closeplanner
openplanner=function()
 local ext=rawget(_G,'TK_EXTERNAL_CONTAINER_OPEN');if ext and ext(p) then t:SetString('Закрой контейнер');return end
 if mode~=0 or retiredPending then t:SetString('Сначала дождись завершения действия');return end
 expanded=true;Q.farmoptions=true;viewseason=TheWorld.state.season;viewkind='giant';viewcrop=nil;viewkey=nil;viewjob=nil;viewstamp=nil;planner:Show()
end
local nextview=0
local function updateplanner(now)
 if not expanded then return end
 local ext=rawget(_G,"TK_EXTERNAL_CONTAINER_OPEN");if not playing() or ext and ext(p) then closeplanner();return end
 if now>=nextview or not viewstamp then
  nextview=now+.65
  local invstock=stock();local parts={}
  for n,v in pairs(invstock) do parts[#parts+1]=n..v end;table.sort(parts)
  local x,y,z=p.Transform:GetWorldPosition();local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z)
  local stamp=table.concat(parts,',')..':'..tostring(viewseason)..':'..viewkind..':'..tx..','..tz..':'..TheWorld.state.season
  for crop,q in pairs(seeds) do
   local have=invstock[crop] or 0;local validseason=crop=='seeds' or defs[crop].good_seasons[viewseason]
   q.count:SetString(tostring(have));q.count:SetColour(have>0 and .98 or .53,have>0 and .94 or .53,have>0 and .78 or .53,1)
   q.mark:SetTint(validseason and .53 or .78,validseason and .89 or .28,.26,1)
   tktint(planner,q.b.image,validseason and 1 or .62,validseason and .96 or .54,validseason and .86 or .48,1,'button')
  end
  for ss,q in pairs(seasonbuttons) do tkcolor(q.b,ss==viewseason and .85 or .9,ss==viewseason and 1 or .79,ss==viewseason and .6 or .6,1) end
  tkcolor(big,viewkind=='giant' and .85 or .9,viewkind=='giant' and 1 or .79,.6,1)
  tkcolor(breed,viewkind=='breed' and .85 or .9,viewkind=='breed' and 1 or .79,.6,1)
  if viewcrop=='seeds' then cropdetail:SetString('Обычные семена • новые сорта')
  elseif viewcrop and defs[viewcrop] then
   local d=defs[viewcrop];cropdetail:SetString(name(viewcrop)..' ×'..(invstock[viewcrop] or 0)..' | '..(d.good_seasons[viewseason] and 'В сезоне' or 'Не в сезоне'))
  else cropdetail:SetString('Нажми сорт для справки') end
  viewstamp=stamp
  local key=stamp..':'..plotstamp(x,z)
  if viewkey~=key then
   viewkey=key;viewjob=nil;viewplan=nil;clearpreview()
   if viewseason~=TheWorld.state.season then plantext:SetString('Справка будущего сезона');planinfo:SetString('Выбери текущий сезон');planrisk:SetString('');st:SetString('ПОСАДИТЬ')
   elseif TheWorld.Map:GetTileAtPoint(x,y,z)~=WORLD_TILES.FARMING_SOIL then plantext:SetString('Встань на грядку');planinfo:SetString('Нужны готовые лунки');planrisk:SetString('')
   else local giant=viewkind=='giant';viewjob=coroutine.create(function() return autoplan(giant) end);plantext:SetString('Рассчитываю…');planinfo:SetString('');planrisk:SetString('') end
  end
 end
 if viewjob then
  local ok,pl,why=coroutine.resume(viewjob)
  if not ok then viewjob=nil;plantext:SetString('Ошибка расчёта');return end
  if coroutine.status(viewjob)=='dead' then
   viewjob=nil;viewplan=pl
   if not pl then plantext:SetString('Нет схемы');planinfo:SetString(why or 'Нужны семена и лунки');planrisk:SetString('');return end
   plantext:SetString(#pl.jobs..' растений • '..pl.scope..' грядки')
   planinfo:SetString(pl.balanced and 'Сбалансированный состав' or 'Подобраны группы культур')
   planrisk:SetString((pl.risk or 0)>0 and 'Проверь питание почвы' or 'Полив и уход — отдельно')
   local minx,minz,maxx,maxz
   for _,q in ipairs(pl.jobs) do minx=math.min(minx or q.x,q.x);maxx=math.max(maxx or q.x,q.x);minz=math.min(minz or q.z,q.z);maxz=math.max(maxz or q.z,q.z) end
   local scale=math.min(22,142/math.max(1,maxx-minx,maxz-minz))
   for j,q in ipairs(pl.jobs) do local cell=preview[j];if cell then
    cell.w:SetPosition(-25+(q.x-(minx+maxx)/2)*scale,15+(q.z-(minz+maxz)/2)*scale)
    cell.set(q.crop=='seeds' and 'seeds' or q.crop..'_seeds');cell.w:Show()
   end end
  end
 end
end
local function isseed(i) return i and i:IsValid() and (i.prefab=='seeds' or i.prefab:match('_seeds$')) end
local function getseed(prefab)
local found
eachitem(function(v)
if isseed(v) and (not prefab or v.prefab==prefab) and (not found or v.prefab<found.prefab) then found=v end
end)
return found
end
local function manualseed()
if not seedname then
 local i=selected()
 if isseed(i) and i.prefab~='seeds' then seedname=i.prefab end
 if not seedname then
  local types={}
  eachitem(function(e) if isseed(e) and e.prefab~='seeds' then types[e.prefab]=true end end)
  local only,count=nil,0;for n in pairs(types) do only=n;count=count+1 end
  if count==1 then seedname=only end
 end
end
return seedname and getseed(seedname) or nil
end
local function plant(pc,seed,soil)
if not seed or not seed:IsValid() or not soil:IsValid() or not soil:HasTag('soil') or soil:HasTag('NOCLICK') or soil:HasTag('NOBLOCK') then return false end
if not seed.replica.inventoryitem or not seed.replica.inventoryitem:IsGrandOwner(p) then return false end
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
if pc.ismastersim then
local inv=p.components.inventory
if inv and inv.ControllerUseItemOnSceneFromInvTile then
 Q.farmAction={a=act,sent=true,world=world,hud=hud};inv:ControllerUseItemOnSceneFromInvTile(seed,soil,ACTIONS.PLANTSOIL.code,ACTIONS.PLANTSOIL.mod_name)
 local actual=p.GetBufferedAction and p:GetBufferedAction()
 if actual and actual.action==ACTIONS.PLANTSOIL and actual.target==soil and actual.invobject==seed then Q.farmAction={a=actual,sent=true,world=world,hud=hud} end
else return FarmNative.dispatch(pc,act,nil,false) end
return true
end
if not RPC or not RPC.ControllerUseItemOnSceneFromInvTile then return false end
return FarmNative.dispatch(pc,act,function() SendRPCToServer(RPC.ControllerUseItemOnSceneFromInvTile,ACTIONS.PLANTSOIL.code,seed,soil,ACTIONS.PLANTSOIL.mod_name) end,false)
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
local function harvestable(e) return e:IsValid() and e:HasTag('farm_plant') and not e:HasTag('farm_plant_killjoy') and (e:HasTag('pickable') or e:HasTag('readyforharvest') or e:HasTag('harvestable')) end
local function choosewater(anchor,n)
 local tx,tz=anchor:match('^(%-?%d+),(%-?%d+)$');tx,tz=tonumber(tx),tonumber(tz)
 if not tx or not tz then return nil end
 local sets={{{0,0}}}
 if n==2 then sets={{{0,0},{1,0}},{{0,0},{-1,0}},{{0,0},{0,1}},{{0,0},{0,-1}}}
 elseif n==4 then sets={};for _,dx in ipairs({1,-1}) do for _,dz in ipairs({1,-1}) do sets[#sets+1]={{0,0},{dx,0},{0,dz},{dx,dz}} end end end
 local map=TheWorld.Map;local x,y,z=p.Transform:GetWorldPosition();local best,score
 for _,offsets in ipairs(sets) do
  local list,d={},0
  for _,o in ipairs(offsets) do
   local ix,iz=tx+o[1],tz+o[2];local cx,cy,cz=map:GetTileCenterPoint(ix,iz)
   if not cx or not cz or map:GetTileAtPoint(cx,0,cz)~=WORLD_TILES.FARMING_SOIL then break end
   list[#list+1]={id=ix..','..iz,x=cx,z=cz};d=d+(x-cx)^2+(z-cz)^2
  end
  if #list==n and (not score or d<score) then best,score=list,d end
 end
 return best
end
-- Work on the contiguous plot the player explicitly starts on, up to 4
-- adjacent farming-soil tiles. Never jump a gap into another farm.
local function connectedplots(anchor)
 local tx,tz=anchor:match('^(%-?%d+),(%-?%d+)$');tx,tz=tonumber(tx),tonumber(tz)
 if not tx or not tz then return nil end
 local m=TheWorld.Map;local ox,oy,oz=m:GetTileCenterPoint(tx,tz)
 if not ox or not oz or m:GetTileAtPoint(ox,0,oz)~=WORLD_TILES.FARMING_SOIL then return nil end
 local out,seen,queue={}, {}, {{tx,tz}}
 seen[anchor]=true;local head=1
 while head<=#queue and #out<4 do
  local q=queue[head];head=head+1
  local x,y,z=m:GetTileCenterPoint(q[1],q[2])
  if x and z and (x-ox)^2+(z-oz)^2<=8.1^2 and m:GetTileAtPoint(x,0,z)==WORLD_TILES.FARMING_SOIL then
   out[#out+1]={id=q[1]..','..q[2],x=x,z=z}
   for _,off in ipairs({{1,0},{0,1},{-1,0},{0,-1}}) do
    local ix,iz=q[1]+off[1],q[2]+off[2];local id=ix..','..iz
    if not seen[id] then seen[id]=true;queue[#queue+1]={ix,iz} end
   end
  end
 end
 return #out>0 and out or nil
end
-- Recheck the real grid after a coroutine yield or a completed planting.
-- Only accept plants matching the original plan; never fill a reserved centre.
local function validateplan(pl)
 local map=TheWorld.Map
 local actual={}
 for id in pairs(pl.tiles) do
  local ix,iz=id:match('^(%-?%d+),(%-?%d+)$');ix,iz=tonumber(ix),tonumber(iz)
  local cx,cy,cz=map:GetTileCenterPoint(ix,iz)
  if not cx or not cz or map:GetTileAtPoint(cx,0,cz)~=WORLD_TILES.FARMING_SOIL then return false end
  for _,e in ipairs(TheSim:FindEntities(cx,0,cz,3.1,nil,{'INLIMBO'},{'farm_plant','farm_plant_killjoy'})) do
   if e:IsValid() then
    local x,y,z=e.Transform:GetWorldPosition();local tx,tz=map:GetTileCoordsAtPoint(x,y,z)
    if tx==ix and tz==iz then
     if e:HasTag('farm_plant_killjoy') and pl.kind~='breed' then return false end
     if not e:HasTag('farm_plant_killjoy') then actual[#actual+1]={x=x,z=z,crop=cropof(e) or 'seeds'} elseif pl.kind=='breed' then for _,q in ipairs(pl.jobs) do if q.crop=='seeds' and (q.x-x)^2+(q.z-z)^2<=.30^2 then actual[#actual+1]={x=x,z=z,crop='seeds'};break end end end
    end
   end
  end
 end
 if pl.kind=='giant' and anyweed(pl.expected) then return false end
 local seen={}
 for _,a in ipairs(actual) do
  local hit,best
  for i,q in ipairs(pl.expected) do
   local d=(q.x-a.x)^2+(q.z-a.z)^2
   if not seen[i] and (q.crop==a.crop or (q.crop=='seeds' and (a.crop or pl.kind=='breed'))) and d<=.30^2 and (not best or d<best) then hit,best=i,d end
  end
  if not hit then return false end
  seen[hit]=true
 end
 for i,q in ipairs(pl.expected) do
  if q.id then
   if seen[i] then
    if not q.e:IsValid() or not q.e:HasTag('soil') or q.e:HasTag('NOBLOCK') then pl.done[q.id]=true
    else return false end
   elseif pl.done[q.id] or not q.e:IsValid() or not q.e:HasTag('soil') or q.e:HasTag('NOCLICK') or q.e:HasTag('NOBLOCK') then return false end
  elseif not seen[i] then return false end
 end
 return true
end
local function confirmed(q)
if q.mode==1 then return not q.e:IsValid() or not q.e:HasTag('tendable_farmplant')
elseif q.mode==2 then return not harvestable(q.e)
elseif q.mode==3 or q.mode==4 then
if q.e:IsValid() and q.e:HasTag('soil') and not q.e:HasTag('NOBLOCK') then return false end
for _,e in ipairs(TheSim:FindEntities(q.x,0,q.z,.35,nil,{'INLIMBO'},{'farm_plant','farm_plant_randomseed','farm_plant_killjoy'})) do
 if e:IsValid() and (q.crop=='seeds' and (e.prefab=='farm_plant_randomseed' or cropof(e) or e:HasTag('farm_plant_killjoy')) or e.prefab=='farm_plant_'..q.crop) then return true end
end
return false
elseif q.mode==5 then local n=percent(q.can);return n and q.pct and n<q.pct end
end
local function allowed(id,now)
local a=attempts[id];return not a or (a.n<3 and now>=a.next)
end
local function record(id,now)
local a=attempts[id] or {n=0};a.n=a.n+1;a.next=now+(a.n>=3 and 12 or 1);attempts[id]=a
end
local pausedat;local nextscan=0;local near,tiles={},{};Q._farmScanPos=nil
local ACTIVE_TICK=math.max(.05,math.min(.08,(tonumber(rawget(_G,"FRAMES")) or 1/30)*1.5))
Q._farmNextIdle,Q._farmNextUI=0,0
tick(ACTIVE_TICK,function()
local now=GetTime()
if mode==0 and not expanded and not retiredPending then if now+.001<Q._farmNextIdle then return end;Q._farmNextIdle=now+.18 end
if now+.001>=Q._farmNextUI then Q._farmNextUI=now+.18;planui(plan,mode) end
if expanded then updateplanner(now) end
local x,y,z=p.Transform:GetWorldPosition()
if mode==0 and (now>=nextscan or not Q._farmScanPos or (Q._farmScanPos.x-x)^2+(Q._farmScanPos.z-z)^2>9) then Q._farmScanPos={x=x,z=z};nextscan=now+1.5;near=TheSim:FindEntities(x,y,z,6,nil,{'INLIMBO','NOCLICK','burning','fire','smolder'},{'soil','farm_plant'})
tiles=farmtiles(x,y,z) end
if mode>0 and Q.farmmode==0 then FarmNative.cancel(true);if pending then retiredPending=pending;retiredPending.deadline=math.max(retiredPending.deadline,GetTime()+1) end;mode=0;reset();selectmode() end
if retiredPending and (confirmed(retiredPending) or now>=retiredPending.deadline) then retiredPending=nil;Q.farmPending=pending end
show(w,#near>0 or #tiles>0 or mode>0 or expanded)
if mode==0 then return end
if not playing() or actionLocked(p,"farm") or manualbusy(p) or warehousebusy(p) or externalcontainer(inventory()) or p._mqpause or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) or expanded then if FarmNative.cancel(true) and pending then pending.unsent=true end;pausedat=pausedat or GetTime();if p._mqpause then t:SetString('Общая пауза') elseif warehousebusy(p) then t:SetString('Пауза: склад') elseif externalcontainer(inventory()) then t:SetString('Пауза: контейнер') elseif manualbusy(p) then t:SetString('Ручное управление') end;return end
if mode==3 and playing() and not seedname then local i=selected();if isseed(i) and i.prefab~='seeds' then seedname=i.prefab end end
local now=GetTime()
if pausedat then if pending then if pending.unsent then pending.deadline=now;pending.unsent=nil else pending.deadline=pending.deadline+math.max(0,now-pausedat) end end;pausedat=nil end
if pending then
if confirmed(pending) then
Q.farmAction=nil;attempts[pending.id]=nil
if pending.mode==5 then watered[pending.id]=true elseif pending.mode==2 then harvested=harvested+1 elseif pending.mode==1 then tended=tended+1 end
if pending.mode==4 and plan then plan.done[pending.id]=true elseif pending.mode==3 then planted=planted+1 end
pending=nil;Q.farmPending=nil
elseif now<pending.deadline then return
else
FarmNative.cancel(false);local id=pending.id;record(id,now);pending=nil;Q.farmPending=nil
if (mode==4 or mode==3 or mode==5) and attempts[id] and attempts[id].n>=3 then finish('Нет ответа • повтори кнопку');return end
end
end
local pc,inv=idle(mode==3 or mode==4);if not pc then return end
if mode==3 or mode==4 then
local i=inv:GetActiveItem()
if i then
if not isseed(i) then t:SetString('Убери предмет из руки');return end
if mode==3 and not seedname and i.prefab~='seeds' then seedname=i.prefab end
t:SetString('Убери семена в сумку');return
end
end
if mode==2 and inv:IsFull() then local bag=inv:GetOverflowContainer();if not bag or not bag.IsFull or bag:IsFull() then finish('Сумка полна • собрано: '..harvested);return end end
if mode~=4 then
 worktiles=worktiles or ((mode==1 or mode==2 or mode==5) and connectedplots(manualtile) or choosewater(manualtile,1))
 Q.farmWorkCount=worktiles and #worktiles or nil
 if not worktiles then finish('Нужно '..scope..' соседних грядок');return end
end
if mode~=4 and worktiles then local a,b=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);local inside=false;for _,q in ipairs(worktiles) do if q.id==a..','..b then inside=true;break end end;if not inside then finish('Вне грядок • работа завершена',mode==1 and plan~=nil);return end end
if mode==5 then
if worktiles then local done=0;for _,q in ipairs(worktiles) do if watered[q.id] then done=done+1 end end;if done==#worktiles then finish('Полито: '..done..'/'..#worktiles);return end end
local held=inv:GetEquippedItem(EQUIPSLOTS.HANDS)
if not held or (held.prefab~='wateringcan' and held.prefab~='premiumwateringcan') then t:SetString('Возьми лейку');return end
local n=percent(held)
if held:HasTag('usesdepleted') or n==0 then t:SetString('Наполни лейку');return end
if n==nil then t:SetString('Не видно остаток воды');return end
worktiles=worktiles or choosewater(manualtile,1)
if not worktiles then finish('Нужно: '..scope..' соседних грядок');return end
local complete=0;local best,bestd;local blocked=false
for _,q in ipairs(worktiles) do
 if watered[q.id] then complete=complete+1
 else
  if TheWorld.Map:GetTileAtPoint(q.x,0,q.z)~=WORLD_TILES.FARMING_SOIL then finish('Грядка изменилась');return end
  local d=(q.x-x)^2+(q.z-z)^2
  if attempts[q.id] and attempts[q.id].n>=3 then blocked=true end
  if d<=144 and allowed(q.id,now) and (not bestd or d<bestd) then best,bestd=q,d end
 end
end
if complete==#worktiles then finish('Полито: '..complete..'/'..#worktiles);return end
if not best then if blocked then finish('Полив частично выполнен: '..complete..'/'..#worktiles) else t:SetString('Полив: '..complete..'/'..#worktiles..': подойди ближе / ожидание') end;return end
pending={mode=5,id=best.id,can=held,pct=n,deadline=now+8,world=TheWorld,hud=p.HUD};Q.farmPending=pending
if FarmNative.point(pc,best.x,best.z,ACTIONS.POUR_WATER_GROUNDTILE) then
 t:SetString('Полив: '..complete..'/'..#worktiles)
else
 pending=nil;Q.farmPending=nil;record(best.id,now)
 if attempts[best.id].n>=3 then finish('Полив не удался') end
end
return
end
if mode==3 or mode==4 then
local now=GetTime();local seed,soil
if mode==4 then
if not plan then
local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);local anchor=tx..','..tz
if anchor~=manualtile then t:SetString('Вернись на исходный тайл');search=nil;searchkey=nil;return end
local sig=searchkey
if not search or not Q._farmSearchStamp or now>=Q._farmSearchStamp or Q._farmSearchSeason~=TheWorld.state.season then
 Q._farmSearchStamp=now+.20;Q._farmSearchSeason=TheWorld.state.season
 sig=anchor..':'..TheWorld.state.season..':'..plotstamp(x,z);local st=stock();local names={};for n in pairs(st) do names[#names+1]=n end;table.sort(names);for _,n in ipairs(names) do sig=sig..':'..n..'='..st[n] end
end
if searchkey~=sig then search=nil;searchkey=sig end
search=search or coroutine.create(function() return autoplan(kind=='giant') end)
local ok,result,why=coroutine.resume(search)
if not ok then error(result) end
if coroutine.status(search)~='dead' then t:SetString('Подбираю схему...');return end
-- Reject any stale snapshot even if coroutine completed between periodic checks.
local fresh=anchor..':'..TheWorld.state.season..':'..plotstamp(x,z);local verify=stock();local keys={};for n in pairs(verify) do keys[#keys+1]=n end;table.sort(keys);for _,n in ipairs(keys) do fresh=fresh..':'..n..'='..verify[n] end
if fresh~=searchkey then search=nil;searchkey=nil;return end
search=nil;plan=result;Q.smartplan=plan;if plan then scope=plan.scope;Q.smartscope=scope end
if not plan then finish(why or 'Нет подходящей схемы');return end
end
if plan.season~=TheWorld.state.season then finish('Сезон сменился');return end
local px,pz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);if not plan.tiles[px..','..pz] then t:SetString('Вернись на выбранные грядки');return end
if not plan.nextcheck or now>=plan.nextcheck then if not validateplan(plan) then finish('Грядка изменилась');return end;plan.nextcheck=now+1.5 end
local remaining={};for _,job in ipairs(plan.jobs) do if not plan.done[job.id] then remaining[job.crop]=(remaining[job.crop] or 0)+1 end end
local available,seedsByCrop=stock();for n,c in pairs(remaining) do if (available[n] or 0)<c then t:SetString('Нужно: '..name(n)..' x'..c);return end end
local bestd,besttier
for ji,job in ipairs(plan.jobs) do
local e=job.e
if not plan.done[job.id] and e:IsValid() and e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK') and allowed(job.id,now) then
local i=seedsByCrop[job.crop]
if i then local d=p:GetDistanceSqToInst(e);local tier=plan.kind=='breed' and (job.crop=='seeds' and 2 or 1) or 1;if d<=144 and (not besttier or tier<besttier or (tier==besttier and d<bestd)) then seed,soil,bestd,besttier=i,e,d,tier end end
end
end
if not soil then
local left=0;local blocked=false;for _,job in ipairs(plan.jobs) do if not plan.done[job.id] then left=left+1;if not job.e:IsValid() or not job.e:HasTag('soil') then blocked=true end end end
if blocked then finish('Грядка изменилась');return end
if left==0 then
local done=0;for _ in pairs(plan.done) do done=done+1 end
Q.farm24LastTiles=planttiles(plan);Q.farm241Guide=plan
finish('Посажено: '..done..' • готово',true);return
end
t:SetString('Подойди ближе / ожидание');return
end
else
local bestd,any=nil,false
for _,tile in ipairs(worktiles) do
 if TheWorld.Map:GetTileAtPoint(tile.x,0,tile.z)~=WORLD_TILES.FARMING_SOIL then finish('Грядка изменилась');return end
 for _,e in ipairs(TheSim:FindEntities(tile.x,0,tile.z,3.1,{'soil'},{'INLIMBO','NOCLICK','NOBLOCK'})) do
  if e:IsValid() then
   local ex,ey,ez=e.Transform:GetWorldPosition();local ax,az=TheWorld.Map:GetTileCoordsAtPoint(ex,ey,ez)
   if ax..','..az==tile.id then
    any=true;local d=p:GetDistanceSqToInst(e)
    if d<=144 and allowed(e.GUID,now) and (not bestd or d<bestd) then soil,bestd=e,d end
   end
  end
 end
end
if not any then finish('Посажено: '..planted);return end
seed=manualseed()
if not seed then if seedname then finish('Семена закончились: '..planted) else t:SetString('Выбери один вид семян') end;return end
if not soil then t:SetString('Подойди ближе / ожидание');return end
end
local sx,sy,sz=soil.Transform:GetWorldPosition()
pending={mode=mode,e=soil,id=soil.GUID,x=sx,z=sz,crop=seed.prefab:match('^(.-)_seeds$') or 'seeds',deadline=now+math.max(9,5+math.sqrt(p:GetDistanceSqToInst(soil))),world=TheWorld,hud=p.HUD};Q.farmPending=pending
if plant(pc,seed,soil) then
local done=0;if plan then for _ in pairs(plan.done) do done=done+1 end end;t:SetString((mode==4 and (done..'/'..#plan.jobs..' ') or 'Посадка: ')..name(seed.prefab))
else pending=nil;Q.farmPending=nil;record(soil.GUID,now);t:SetString('Посадка не удалась');if attempts[soil.GUID].n>=3 then finish('Посадка заблокирована') end end
return
end

-- Уход и сбор только по явной кнопке. Cache actual plants on the selected
-- plot, then check live tags after every ACK. No repeated broad world scans.
local best,bestScene,bestRight;local distant=false
local function scanTargets()
 local out,seen={},{}
 for _,q in ipairs(worktiles or {}) do
  if TheWorld.Map:GetTileAtPoint(q.x,0,q.z)~=WORLD_TILES.FARMING_SOIL then return nil end
  for _,e in ipairs(TheSim:FindEntities(q.x,0,q.z,3.1,{'farm_plant'},{'INLIMBO','NOCLICK','burning','fire','smolder','farm_plant_killjoy'})) do
   if e:IsValid() and not seen[e] then local ex,ey,ez=e.Transform:GetWorldPosition();local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(ex,ey,ez)
    if q.id==tx..','..tz then seen[e]=true;out[#out+1]=e end
   end
  end
 end
 return out
end
if not targetsCache or now>=targetScanAt then
 targetsCache=scanTargets();targetScanAt=now+.65
 if not targetsCache then finish('Грядка изменилась');return end
end
local waiting,blocked=false,false
local possible={}
for _,e in ipairs(targetsCache) do
 if e:IsValid() then
  local wanted=(mode==1 and e:HasTag('tendable_farmplant')) or (mode==2 and harvestable(e))
  if wanted and not e:HasTag('burning') and not e:HasTag('fire') then
   local d=p:GetDistanceSqToInst(e)
   if d>144 then distant=true
   elseif allowed(e.GUID,now) then possible[#possible+1]={e=e,d=d}
   elseif (attempts[e.GUID] and attempts[e.GUID].n<3) then waiting=true else blocked=true end
  end
 end
end
table.sort(possible,function(a,b)if a.d==b.d then return (a.e.GUID or 0)<(b.e.GUID or 0) end;return a.d<b.d end)
for _,q in ipairs(possible) do
 local e=q.e;local act=q.d<=36 and pc:GetActionButtonAction(e) or nil
 if act and act.target==e and ((mode==1 and act.action==ACTIONS.INTERACT_WITH) or (mode==2 and (act.action==ACTIONS.PICK or act.action==ACTIONS.HARVEST))) then best=act;break end
 local scene,right=FarmNative.scene(pc,e,mode)
 if scene then best=scene;bestScene=true;bestRight=right;break end
 if q.d>36 then distant=true else blocked=true end
end
if not best then
 if distant then t:SetString('Подойди к остальным грядкам');return end
 if waiting then t:SetString('Ожидание действия');return end
 if blocked then finish('Часть действий недоступна • повтори кнопку',plan~=nil)
 elseif mode==2 then finish('Сбор завершён: '..harvested)
 else finish('Уход: '..tended..' • готово',plan~=nil) end
 return
end
local e=best.target
pending={mode=mode,e=e,id=e.GUID,deadline=now+math.max(5,3+math.sqrt(p:GetDistanceSqToInst(e))),world=TheWorld,hud=p.HUD};Q.farmPending=pending
local sent;if bestScene then sent=FarmNative.dispatchscene(pc,best,bestRight) else sent=FarmNative.actionbutton(pc,best) end
if sent then t:SetString((mode==2 and 'Сбор: '..harvested or 'Уход: '..tended)..' • '..(Q.farmWorkCount or 1)..' гр.')
else pending=nil;Q.farmPending=nil;record(e.GUID,now) end
end)

elseif k=='crop' then
-- Optional compact read-only guide. Real tile and runtime plant definitions.
local w=panel(183,-147);w:SetClickable(false)
-- Native nutrient values remain unobstructed; no opaque old status card.
block(w,45,51,350,2,.76,.58,.34,.8)
local set=art(w,'gardeneerhat',-104,16,42,true)
local t=text(w,'Гид огорода',70,34,24);local u=text(w,'',70,8,21);local v=text(w,'',70,-17,21)
local nutrients=w:AddChild(W('FarmNutrients'));nutrients:SetClickable(false);nutrients:Hide()
local nutrientlabels={}
local nutrientarts={'soil_amender','compost','poop'}
for j=1,3 do
 local nx=-72+(j-1)*110
 art(nutrients,nutrientarts[j],nx-29,-54,32,true)
 nutrientlabels[j]=text(nutrients,'',nx+15,-54,20)
end
for _,label in ipairs({t,u,v}) do if label.SetRegionSize then label:SetRegionSize(286,30);label:SetHAlign(ANCHOR_MIDDLE) end end
local seasons={autumn='Осень',winter='Зима',spring='Весна',summer='Лето'}
local fert={'Форм.','Комп.','Навоз'}
local nutrientShown=false;local nutrientSig={}
local function soilui(values,exact,demand,net)
 if not values then if nutrientShown then nutrients:Hide();nutrientShown=false end;return end
 if not nutrientShown then nutrients:Show();nutrientShown=true end
 for i,lab in ipairs(nutrientlabels) do
  local value=math.floor(values[i]+.5)
  local reserve=math.min(100,demand[i]+math.max(0,-net[i])*3)
  local insufficient=value<reserve
  local str=({'Ф','К','Н'})[i]..': '..(exact and '' or '≥')..value
  local sig=str..tostring(insufficient)
  if nutrientSig[i]~=sig then nutrientSig[i]=sig;lab:SetString(str);lab:SetColour(insufficient and 1 or .78,insufficient and .63 or .94,insufficient and .35 or .57,1) end
 end
end
local oldicon
local function icon(n) if oldicon~=n then oldicon=n;set(n) end end
local statusSig
local function status(title,middle,last,warn)
 local sig=title..'|'..middle..'|'..last..'|'..tostring(warn)
 if sig~=statusSig then
  statusSig=sig;t:SetString(title);u:SetString(middle);v:SetString(last)
  u:SetColour(warn and 1 or .82,warn and .67 or .96,warn and .35 or .72,1)
 end
 show(w,true)
end
tick(1,function()
 if Q.farmoptions then soilui(nil);show(w,false);return end
 local s=TheWorld.state.season;local season=seasons[s] or tostring(s)
 local sel=selected();local n=sel and sel.prefab:match('^(.-)_seeds$');local d=n and defs[n]
 local map=TheWorld.Map;local x,y,z=p.Transform:GetWorldPosition()
 if map:GetTileAtPoint(x,y,z)~=WORLD_TILES.FARMING_SOIL then
  soilui(nil)
  if d then icon(sel.prefab);status(name(n)..' • '..season,d.good_seasons[s] and 'Подходит по сезону' or 'Не в сезоне','4 одного вида / ≤10 на тайл',not d.good_seasons[s])
  elseif sel and sel.prefab=='seeds' then icon('seeds');status('Обычные семена','Для новых сортов','Гиганты — сортовые семена',true)
  else show(w,false) end
  return
 end
 local tx,tz=map:GetTileCoordsAtPoint(x,y,z);local cx,cy,cz=map:GetTileCenterPoint(tx,tz)
 if not cx or not cz then soilui(nil);show(w,false);return end
 local id=tx..','..tz;local pl=Q.smartplan or Q.farm241Guide
 if pl and (not pl.tiles[id] or pl.season~=s) then pl=nil end
 local demand={0,0,0};local net={0,0,0};local count=0;local unknown=0;local off=0;local thirsty=false;local needs=0;local kinds={}
 local function add(crop)
  count=count+1
  local def=defs[crop]
  if not def or crop=='randomseed' or crop=='seeds' then unknown=unknown+1;return end
  kinds[crop]=(kinds[crop] or 0)+1
  if not def.good_seasons[s] then off=off+1 end
  local vv=vec(crop)
  for i=1,3 do demand[i]=demand[i]+(def.nutrient_consumption[i] or 0);net[i]=net[i]+vv[i] end
 end
 -- During automatic planting, predict final tile arrangement; after it, inspect living crops.
 if pl and Q.farmmode==4 then
  for _,q in ipairs(pl.expected or {}) do local ax,az=map:GetTileCoordsAtPoint(q.x,0,q.z);if ax==tx and az==tz then add(q.crop) end end
 else
  for _,e in ipairs(TheSim:FindEntities(cx,0,cz,3.1,{'farm_plant'},{'INLIMBO','farm_plant_killjoy'})) do
   if e:IsValid() then local ex,ey,ez=e.Transform:GetWorldPosition();local ax,az=map:GetTileCoordsAtPoint(ex,ey,ez)
    if ax==tx and az==tz then add(cropof(e) or 'seeds');if e:HasTag('tendable_farmplant') then needs=needs+1 end end
   end
  end
 end
 icon('gardeneerhat')
 local fm=TheWorld.components and TheWorld.components.farming_manager
 local moistureKnown=fm and fm.IsSoilMoistAtPoint
 if moistureKnown then thirsty=not fm:IsSoilMoistAtPoint(cx,0,cz) end
 local labels={};for crop,c in pairs(kinds) do labels[#labels+1]=name(crop)..' '..c end;table.sort(labels)
 local title=season..' • '..count..'/10 растений'
 if count==0 then
  soilui(nil);status(season..' • пустая грядка','Гиганты / Семена: автопосадка','4 одного вида; 10 на тайл',false);return
 end
 if #labels==1 then title=season..' • '..labels[1] end
 local soil,exact=soilnutrients(cx,cz);local missing={};local possible={}
 soilui(soil,exact,demand,net)
 if soil and unknown==0 then
  for i=1,3 do
   local reserve=math.min(100,demand[i]+math.max(0,-net[i])*3)
   local diff=math.max(0,math.ceil(reserve-soil[i]))
   if diff>0 then missing[#missing+1]=fert[i]..(exact and (' +'..diff) or '') end
  end
 else
  for i=1,3 do if net[i]<0 then possible[#possible+1]=fert[i] end end
 end
 local mid
 if #missing>0 then mid=(exact and '≈ ' or 'Проверь: ')..table.concat(missing,' / ')
 elseif soil and unknown==0 then mid='Питание: оценка запаса ОК'
 elseif #possible>0 then mid='Проверь: '..table.concat(possible,' / ')
 else mid=unknown>0 and 'Обычные семена: почва неизвестна' or 'Проверь питание почвы' end
 local smallgroup=false
 for _,quantity in pairs(kinds) do if quantity<4 then smallgroup=true;break end end
 local last
 if weedsnear(cx,cz) then last='Убери сорняки рядом'
 elseif off>0 then last='Не в сезоне: '..off
 elseif count>10 then last='Слишком густая посадка'
 elseif thirsty then last='Сухо • полей грядку'
 elseif needs>0 then last='Уход: '..needs..' растений'
 elseif smallgroup then last='Группа <4: проверь соседей'
 else last=moistureKnown and 'Влажно • уход при росте' or 'Полив и уход при каждом росте' end
 status(title,mid,last,#missing>0 or unknown>0 or off>0 or thirsty)
end)
else error('Unknown farm feature '..tostring(k)) end
say(k..' enabled')
end
