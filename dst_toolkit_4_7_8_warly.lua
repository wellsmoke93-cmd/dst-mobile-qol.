-- DST Toolkit 4.5.7 / native module
local function actionLocked(p,owner)
 local f=rawget(_G,"TK_ACTION_LOCKED");return type(f)=="function" and f(p,owner) or false
end
local function holdAck(p,owner,q,done)
 local f=rawget(_G,"TK_HOLD_ACK");if type(f)=="function" then f(p,owner,q,done) end
end
-- Design reference: Popo's Auto Crock Pot by PopoSoHappy (Workshop 3768627730).
-- https://steamcommunity.com/sharedfiles/filedetails/?id=3768627730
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
-- Farming & Warly toolkit 1.7.1: confirmed action queue and spacing. Local-only. No privileged console commands.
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
 if k=='till' then Q.tilling=false;Q.tillPending=nil;Q.tillAction=nil;Q.tillCancel=nil;Q.tillbuttons=nil
 elseif k=='farm' then Q.farmmode=0 elseif k=='memory' then Q.memoryenabled=false;Q.pending=nil;for m,h in pairs(Q.memoryhooks or {}) do if h.inv and h.inv[m]==h.wrapper then h.inv[m]=h.original end end;Q.memoryhooks=nil end
 local r,o=Q[k..'root'],Q[k..'overlay'];if o and o.StopUpdating then o:StopUpdating() end;kill(o);kill(r);Q[k..'root']=nil;Q[k..'overlay']=nil
 if p._mq7==Q then p['_mq4farm'..k]=nil end
end
local function tick(dt,fn)
 stop(k..'task');local task;task=p:DoPeriodicTask(dt,function()
  if Q[k..'task']~=task then if task then task:Cancel() end;return end
  if not current() then retire(task);return end
  local ok,e=pcall(fn);if not ok then stop(k..'task');if k=='till' then if Q.tillPending and Q.tillAction and Q.tillAction.sent then holdAck(p,'till',Q.tillPending) end;if Q.tillCancel then pcall(Q.tillCancel,true) end;Q.tillPending=nil;Q.tilling=false;kill(Q.tilloverlay);kill(Q.tillroot);Q.tilloverlay=nil;Q.tillroot=nil;p._mq4farmtill=nil end;local report=rawget(_G,'TK_REPORT');if report then report(k,e) else say(k..': '..tostring(e)) end end
 end,0);Q[k..'task']=task
end
 local function editing() return rawget(_G,'MW_BP_SCREEN')~=nil end
 local function playing() local m=rawget(_G,"TK43_NATIVE_MODAL");return (not m or not m(p)) and current() and TheFrontEnd:GetActiveScreen()==p.HUD and not p:HasTag('playerghost') and not editing() end
 local function show(w,v) w._mq4present=not not v;if v or editing() then w:Show() else w:Hide() end end
 local function register(w,key)
  p[key]=w;w.MW_bs=1
  TheSim:GetPersistentString('mw_bp_pos',function(ok,s)
   if not current() or not ok or not s or p[key]~=w or not valid(w) then return end
   for l in s:gmatch('[^\n]+') do local n,x,y=l:match('^([^=]+)=([%-%d%.]+),([%-%d%.]+)$');if n==key and tonumber(x) and tonumber(y) then local py=tonumber(y);if k=='till' then py=math.max(-180,math.min(0,py)) end;w:SetPosition(tonumber(x),py,0);break end end
  end)
  TheSim:GetPersistentString('mw_bp_mult',function(ok,s)
   if not current() or not ok or not s or p[key]~=w or not valid(w) then return end
   for l in s:gmatch('[^\n]+') do local n,m=l:match('^([^=]+)=([%d%.]+)$');if n==key and tonumber(m) then m=math.max(.4,math.min(2.5,tonumber(m)));w.MW_mult=m;w:SetScale(m,m,m);break end end
  end)
 end
 local function panel(x,y,anchor)
  local r=p.HUD:AddChild(W('Farm'..k..'Anchor'));r:SetHAnchor(anchor or ANCHOR_LEFT);r:SetVAnchor(ANCHOR_BOTTOM);r:SetPosition(0,0,0);Q[k..'root']=r
  local w=r:AddChild(W('Farm'..k));w:SetPosition(x,y,0);tkmark(w,r);register(w,'_mq4farm'..k);return w
 end
 local function text(w,s,x,y,n)
  local styled=rawget(_G,"TK_HUD_TEXT");if styled then return styled(w,CHATFONT or UIFONT or NUMBERFONT,math.max(22,n or 22),s,x,y)end
  local t=w:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,math.max(22,n or 22),s));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(.97,.91,.77,1);return t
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
  b:SetOnClick(function() if playing() then fn() end end);return b,set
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
  if not playing() or actionLocked(p,"till") or manualbusy(p) or warehousebusy(p) or p._mqpause or Q.farmoptions or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) then return nil end
  local pc=p.components.playercontroller;local inv=inventory()
  if not pc or not inv or not pc:IsEnabled() or pc:IsBusy() or pc:IsDoingOrWorking() or pc.directwalking or pc.dragwalking or p:HasTag("moving") or pc.placer or pc.deployplacer or inv:IsHeavyLifting() or (not allowactive and inv:GetActiveItem()) or p:GetBufferedAction() then return nil end
  if inv.classified and inv.classified.IsBusy and inv.classified:IsBusy() then return nil end
local act=p:GetBufferedAction();if p:HasTag('attack') or (p.sg and p.sg:HasStateTag('attack')) or (act and act.action==ACTIONS.ATTACK) then return nil end
  local rider=p.replica.rider;if rider and rider:IsRiding() then return nil end
  local c=p.replica.combat;local e=c and c:GetTarget()
  if e and e:IsValid() and p:GetDistanceSqToInst(e)<=36 and e.replica and e.replica.combat and e.replica.combat:GetTarget()==p then return nil end
  return pc,inv
 end
 local function actionbutton(pc,a)
  if not current() then return false end
  if pc.ismastersim then pc.locomotor:PushAction(a,true);return true
  elseif not pc.locomotor then if a.action.pre_action_cb then a.action.pre_action_cb(a) end;pc:RemoteActionButton(a,true);return true
  elseif pc:CanLocomote() then local sent=false;a.preview_cb=function() if sent or not playing() or manualbusy(p) or p._mqpause then return end;sent=true;pc:RemoteActionButton(a,true) end;pc.locomotor:PreviewAction(a,true);return true end
  return false
 end
 local function pointaction(pc,x,z,kind,owner)
  if not current() then return false end
  local a,b=pc:GetGroundUseAction(Vector3(x,0,z))
  local act=b and b.action==kind and b or nil
  if not act then return false end
  if owner then owner.a=act;owner.sent=nil;owner.world=world;owner.hud=hud;Q.tillAction=owner end
  if pc.ismastersim then if owner then owner.sent=true end;pc:DoAction(act);return true end
  local sent=false
  local function send()
   if sent or not playing() then return end
   if owner then
    local ext=rawget(_G,"TK_EXTERNAL_CONTAINER_OPEN")
    if owner.sent or owner.a~=act or Q.tillAction~=owner or not Q.tilling or not playing() or actionLocked(p,"till") or ext and ext(p) or manualbusy(p) or warehousebusy(p) or p._mqpause or Q.farmoptions or p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options) then return end
    owner.sent=true
   end
   sent=true;local pos=act.pos
   if pos and pos.local_pt then SendRPCToServer(RPC.ControllerAltActionButtonPoint,act.action.code,pos.local_pt.x,pos.local_pt.z,true,nil,nil,act.action.mod_name,pos.walkable_platform,pos.walkable_platform~=nil)
   else SendRPCToServer(RPC.ControllerAltActionButtonPoint,act.action.code,x,z,true,nil,nil,act.action.mod_name,nil,false) end
  end
  if not pc.locomotor then if act.action.pre_action_cb then act.action.pre_action_cb(act) end;send();return true
  elseif pc:CanLocomote() then act.preview_cb=send;pc:DoAction(act);return true end
  if owner and Q.tillAction==owner then Q.tillAction=nil end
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
   if pr>=best and type(r.test)=='function' then
    local ok,yes=pcall(r.test,cooker,ns,ts)
    if not ok then return {} end
    if yes then
     if pr>best then out={};best=pr end
     if (r.weight or 1)>0 then out[#out+1]=r.name or n end
    end
   end
  end
  table.sort(out);return out
 end
 local function openedpot()
  local inv=inventory();local best,d
  if inv then for e in pairs(inv:GetOpenContainers() or {}) do
   local c=e and e.replica and e.replica.container
   if c and e:IsValid() and (e.prefab=='cookpot' or e.prefab=='portablecookpot' or e.prefab=='archive_cookpot') and (not c.IsOpenedBy or c:IsOpenedBy(p)) then
    local ds=p:GetDistanceSqToInst(e);if not d or ds<d then best,d=e,ds end
   end
  end end
  return best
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
 if k=='till' and Q.tillCancel then if Q.tillPending and (not Q.tillAction or Q.tillAction.sent) then holdAck(p,'till',Q.tillPending) end;Q.tillCancel(true) end
 clear()
 if k=='till' then Q.tilling=false;Q.tillbuttons=nil elseif k=='farm' then Q.farmmode=0 end
 if not on then
  if k=='memory' then
   Q.memoryenabled=false;Q.pending=nil
   local i=inventory()
   for m,h in pairs(Q.memoryhooks or {}) do
    if i and type(h)=='table' and i[m]==h.wrapper then i[m]=h.original end
   end
   Q.memoryhooks=nil
  end
  if k~='till' then say(k..' off') end;return
 end
 if k=='till' then
  -- Geometric Placement-style direct scheme slots: no old rectangular card.
  local w=panel(190,-38);Q.tillroot:SetVAnchor(ANCHOR_MIDDLE);w.MW_mult=1;w:SetScale(1,1,1)
  local title=text(w,'3×3',-62,-51,24)
  local originalSet=title.SetString;local textMemo='3×3';function title:SetString(v) if textMemo~=v then textMemo=v;originalSet(self,v) end end
  title:SetFont(CHATFONT or UIFONT or TALKINGFONT or NUMBERFONT)
  local hint=text(w,'ПУСК',35,-32,22);hint:SetFont(CHATFONT or UIFONT or TALKINGFONT or NUMBERFONT);hint:SetColour(.54,.90,.67,1)
  local gridlabel=text(w,'ЛУНКИ',-62,40,22);gridlabel:SetFont(CHATFONT or UIFONT or TALKINGFONT or NUMBERFONT)
  local mode=1;local modes={'3×3','10 лунок','2×2'}
  local grid,active,tileid,pending=nil,false,nil,nil;local pausedat;local nextcheck=0
  local function cancelTill(onlyBuffered)
   local owner=Q.tillAction;Q.tillAction=nil
   local pc=p.components and p.components.playercontroller
   if owner and pc and p.GetBufferedAction and p:GetBufferedAction()==owner.a then
    if p.ClearBufferedAction then pcall(p.ClearBufferedAction,p) end
    if not onlyBuffered and not pc.directwalking and not pc.dragwalking then
     if pc.locomotor and pc.locomotor.Stop then pcall(pc.locomotor.Stop,pc.locomotor) end
     if not pc.ismastersim and pc.RemoteStopWalking then pcall(pc.RemoteStopWalking,pc) end
    end
   end
   if Q.tillPending and owner and not owner.sent then Q.tillPending=nil;pending=nil end
  end
  Q.tillCancel=cancelTill
  local function otherContainer(i)
   if not i or not i.GetOpenContainers then return false end
   local bag=i.GetOverflowContainer and i:GetOverflowContainer()
   for e in pairs(i:GetOpenContainers() or {}) do
    local r=e and e.replica;local ii=r and r.inventoryitem
    if not (r and bag and r.container==bag) and not (ii and ii.IsGrandOwner and ii:IsGrandOwner(p)) then return true end
   end
   return false
  end
  local function tile()
   local x,y,z=p.Transform:GetWorldPosition();local m=TheWorld.Map
   if m:GetTileAtPoint(x,y,z)~=WORLD_TILES.FARMING_SOIL then return nil end
   local tx,tz=m:GetTileCoordsAtPoint(x,y,z);local cx,cy,cz=m:GetTileCenterPoint(tx,tz)
   if not cx or not cz then return nil end
   return tostring(tx)..','..tostring(tz),cx,cz
  end
  local function setup()
   local id,cx,cz=tile();if not id then grid=nil;tileid=nil;return false end
   tileid=id;grid={};pending=nil;nextcheck=0;pausedat=nil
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
   cancelTill(false)
   if Q.tillPending then Q.tillPending.retired=true;Q.tillPending.deadline=GetTime()+math.min(8,math.max(1,(Q.tillPending.deadline or GetTime()+1)-GetTime())) end
   active=false;Q.tilling=false;pending=nil;pausedat=nil;title:SetString(msg);hint:SetString('ПУСК');hint:SetColour(.54,.90,.67,1)
  end
  local schemes={}
  local function selectscheme(idx)
   pause('');mode=idx;setup();title:SetString(modes[mode])
   for j,s in ipairs(schemes) do
    if j==idx then s.mark:Show() else s.mark:Hide() end
    s.label:SetColour(j==idx and .70 or .97,j==idx and 1 or .91,j==idx and .46 or .77,1)
   end
  end
  local function pointTile(parent,x,y)
   local d=parent:AddChild(I('images/global.xml','square.tex'));d:SetPosition(x,y,0);d:ScaleToSize(5,5);d:SetTint(.95,.83,.50,1);d:SetClickable(false)
  end
  for i,label in ipairs({'3×3','10','2×2'}) do
   local idx=i;local b=w:AddChild(IB('images/hud.xml','equip_slot.tex','equip_slot.tex','equip_slot.tex'))
   b:SetPosition(-151+(i-1)*62,0,0);tkfixed(b,56,56);tkchild(w,b);tktint(w,b.image,1,.92,.79,.96,'button')
   local l=text(b,label,0,-32,20)
   if i==1 then for x=-1,1 do for y=-1,1 do pointTile(b,x*11,y*11+3) end end
   elseif i==2 then for y=-1,1 do local n=y==0 and 4 or 3;for x=1,n do pointTile(b,(x-(n+1)/2)*10,y*10+3) end end
   else for x=-1,1,2 do for y=-1,1,2 do pointTile(b,x*8,y*8+3) end end end
   local mark=b:AddChild(I('images/global.xml','square.tex'));mark:SetPosition(0,-29);mark:ScaleToSize(49,3);mark:SetTint(.70,.96,.48,1);mark:SetClickable(false);if i~=1 then mark:Hide() end
   if i==1 then l:SetColour(.70,1,.46,1) end
   if b.SetTooltip then b:SetTooltip(modes[i]) end
   b:SetOnClick(function() if playing() then selectscheme(idx) end end)
   schemes[i]={button=b,mark=mark,label=l}
  end
  local start=button(w,'farm_hoe',35,0,function()
   if active then pause('Пауза');return end
   if p._mqpause then title:SetString('Сними общую паузу');return end
   if actionLocked(p,"till") or Q.farmPending or (Q.tillPending and GetTime()<(Q.tillPending.deadline or 0)) then title:SetString('Дождись завершения действия');return end
   if p._tkBlueprint and (p._tkBlueprint.active or p._tkBlueprint.pending) then title:SetString('Останови стройку');return end
   local a=p._mq178r;if a and a.fishing and a.fishing.active then title:SetString('Останови рыбалку');return end
   if warehousebusy(p) then title:SetString('Останови склад');return end
   if (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) then title:SetString('Сначала закончи готовку');return end
   if setup() then Q.farmmode=0;Q.tilling=true;active=true;title:SetString('Лунки 0/'..#grid);hint:SetString('СТОП');hint:SetColour(1,.52,.36,1)
   else title:SetString('Встань на грядку') end
  end)
  tkfixed(start,56,56);if start.SetTooltip then start:SetTooltip('Начать / остановить вспашку') end
  Q.tillbuttons={start=start,schemes=schemes}
  local c=p.HUD.controls;local overlay=c:AddChild(W('FarmGrid'));overlay:SetClickable(false);Q[k..'overlay']=overlay
  pcall(function() overlay:MoveToBack() end)
  local dots={}
  for i=1,10 do
   local d=overlay:AddChild(W('FarmPosition'));d:SetClickable(false)
   local h=d:AddChild(I('images/global.xml','square.tex'));h:ScaleToSize(13,2);h:SetClickable(false)
   local v=d:AddChild(I('images/global.xml','square.tex'));v:ScaleToSize(2,13);v:SetClickable(false)
   function d:SetTint(r,g,b,a) h:SetTint(r,g,b,a);v:SetTint(r,g,b,a) end
   d:Hide();dots[i]=d
  end
  local function occupied(q)
   for _,e in ipairs(TheSim:FindEntities(q.x,0,q.z,.28,nil,{'INLIMBO','FX','DECOR','NOCLICK','NOBLOCK'},{'soil','farm_plant'})) do
    if e:IsValid() and (e:HasTag('soil') or e:HasTag('farm_plant')) then return true end
   end
   return false
  end
  local function can(q)
   return TheWorld.Map:GetTileAtPoint(q.x,0,q.z)==WORLD_TILES.FARMING_SOIL and TheWorld.Map:CanTillSoilAtPoint(q.x,0,q.z)
  end
  local visible=false
  local function dotVisible(d,v)
   v=not not v
   if d._tkDotVisible~=v then d._tkDotVisible=v;if v then d:Show() else d:Hide() end end
  end
  local function project()
   if not visible or not grid or not current() then return end
   local wp=c:GetWorldPosition();local sc=c:GetScale().x
   for i,d in ipairs(dots) do
    local q=grid[i]
    if q and q.allowed~=nil and sc and sc>0 then
     local sx,sy=TheSim:GetScreenPos(q.x,0,q.z)
     if sx and sy then
      local x,y=(sx-wp.x)/sc,(sy-wp.y)/sc
      -- Project on every frame, but avoid redundant UI transform/visibility calls.
      if not d._tkLastX or math.abs(d._tkLastX-x)>.10 or math.abs(d._tkLastY-y)>.10 then d._tkLastX,d._tkLastY=x,y;d:SetPosition(x,y) end
      dotVisible(d,true)
     else dotVisible(d,false) end
    else dotVisible(d,false) end
   end
  end
  local frame=type(overlay.StartUpdating)=='function'
  if frame then
   function overlay:OnUpdate(dt) if not current() then if self.StopUpdating then self:StopUpdating() end;return end;project() end
   overlay:StartUpdating()
  end
  local nextidle=0
  tick(.05,function()
   local now=GetTime();if not active and not Q.tillPending then if now+.001<nextidle then return end;nextidle=now+.12 end
   local inv=inventory();local held=inv and inv:GetEquippedItem(EQUIPSLOTS.HANDS)
   if Q.tillPending and not active and (GetTime()>=(Q.tillPending.deadline or 0) or occupied(Q.tillPending)) then Q.tillPending=nil;Q.tillAction=nil end
   local equipped=held and (held.prefab=='farm_hoe' or held.prefab=='golden_farm_hoe' or held:HasTag('farmtiller'))
   show(w,equipped or active)
   if active and not Q.tilling then pause('Пауза') end
   if not playing() or actionLocked(p,"till") or warehousebusy(p) or p._mqpause or otherContainer(inv) or Q.farmoptions or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) or not equipped then visible=false;overlay:Hide();if active and not equipped then pause('Возьми мотыгу') elseif active then cancelTill(true);pausedat=pausedat or GetTime() end;return end
   if active and tile()~=tileid then pause('Вернись на тайл') end
    if not active then local id=tile();if id~=tileid or not grid then setup() end end
   if not grid then visible=false;overlay:Hide();return end
   visible=true;overlay:Show();local scan=GetTime()>=nextcheck;if scan then nextcheck=GetTime()+.36 end
   -- Keep full soil scans throttled; only the one in-flight hole gets fast confirmation.
   if active and pending and not scan and occupied(pending) then pending.done=true;pending.allowed=false end
   local completed,blocked=0,0
   for i,d in ipairs(dots) do
    local q=grid[i]
    if q then
     if scan then
      q.done=occupied(q);q.allowed=not q.done and can(q)

     end
     local colour=q.done and 1 or q.allowed and 2 or 3
     if q.allowed~=nil and d._tkColour~=colour then d._tkColour=colour
      if colour==1 then d:SetTint(.42,.82,1,.65) elseif colour==2 then d:SetTint(.57,1,.43,.92) else d:SetTint(1,.45,.32,.80) end
     end
     if q.done then completed=completed+1 elseif q.allowed==false then blocked=blocked+1 end
    else dotVisible(d,false) end
   end
   if not frame then project() end
   if not active then return end
   if manualbusy(p) then cancelTill(true);pausedat=pausedat or GetTime();title:SetString('Ручное управление');return end
   title:SetString('Лунки '..completed..'/'..#grid)
   if completed==#grid then if pending and pending.done then pending=nil;Q.tillPending=nil;Q.tillAction=nil end;pause('Готово '..completed..'/'..#grid);return end
   local now=GetTime();if pausedat then if pending then pending.deadline=pending.deadline+math.max(0,now-pausedat) end;pausedat=nil end
   if pending then
    if pending.done then pending=nil;Q.tillPending=nil;Q.tillAction=nil
    elseif now<pending.deadline then return
    else cancelTill(false);if pending then pending.wait=now+1.5 end;pending=nil;Q.tillPending=nil end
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
   -- Revalidate the chosen point immediately; full grid scan remains on
   -- its normal cadence, ACK poll remains live. Never send using stale preview.
   if occupied(best) then best.done=true;best.allowed=false;return end
   if not can(best) then best.allowed=false;return end
   best.tries=best.tries+1
   pending=best;best.deadline=now+8;best.world,best.hud=world,hud;Q.tillPending=best
   if not pointaction(pc,best.x,best.z,ACTIONS.TILL,best) then pending=nil;Q.tillPending=nil;best.wait=now+1.25 end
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
   if not playing() then return end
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
    set(sel.prefab);t:SetString(name(n)..' / '..s);u:SetString(d.good_seasons[s] and 'In season' or 'Wrong season');u:SetColour(d.good_seasons[s] and .4 or 1,d.good_seasons[s] and 1 or .35,.35,1);show(w,true)
   else
    local x,y,z=p.Transform:GetWorldPosition();local near=TheSim:FindEntities(x,y,z,5,nil,{'INLIMBO'},{'soil','farm_plant'})
    if #near==0 then show(w,false);return end
    set('garlic_seeds')
    local trip=s=='summer' and {'onion','garlic','pepper'} or s=='winter' and {'carrot','asparagus','potato'} or s=='spring' and {'carrot','corn','potato'} or {'carrot','corn','potato'}
    for _,v in ipairs(trip) do local dd=defs[v];if dd and dd.good_seasons[s] then names[#names+1]=name(v) end end
    t:SetString('3 + 3 + 3 / '..s);u:SetString(table.concat(names,' / '));u:SetColour(.97,.91,.77,1);show(w,true)
   end
  end)
 elseif k=='smartpot' then
  local w=panel(-290,360,ANCHOR_RIGHT);w:SetClickable(false)
  local style=rawget(_G,"MQ4_THEME_CARD");if style then pcall(style,w,0,0,290,88) end
  local set=art(w,'cookbook',-118,8,38,true)
  local t=text(w,'Рецепт',22,24,20);local u=text(w,'',22,-1,17)
  if t.SetRegionSize then t:SetRegionSize(220,28);t:SetHAlign(ANCHOR_MIDDLE);u:SetRegionSize(220,25);u:SetHAlign(ANCHOR_MIDDLE) end
  local meter={}
  for j=1,4 do
   local q=w:AddChild(I('images/global.xml','square.tex'));q:SetPosition(-55+(j-1)*51,-28,0);q:ScaleToSize(45,4);q:SetClickable(false);meter[j]=q
  end
  local function fillmeter(n)
   for j,q in ipairs(meter) do if j<=n then tktint(w,q,.70,.90,.48,1,'icon') else tktint(w,q,.40,.31,.16,.94,'panel') end end
  end
  local job,sig,found
  tick(.25,function()
   local kitchen=p._mqkitchen
   if not playing() or kitchen then sig=nil;job=nil;show(w,false);return end
   local pot=openedpot()
   if not pot then sig=nil;job=nil;show(w,false);return end
   local list=inpot(pot);if #list==0 then sig=nil;job=nil;show(w,false);return end
   fillmeter(#list)
   if #list==4 then
    sig=nil;job=nil
    local hits=results(pot.prefab,list)
    if #hits==1 and hits[1]~='wetgoop' then
     set(hits[1]);t:SetString(name(hits[1]));t:SetColour(.80,.97,.56,1);u:SetString('Состав готов • 4/4')
    elseif #hits>1 then
     set('cookbook');t:SetString('Случайный результат');t:SetColour(1,.72,.44,1);u:SetString(#hits..' возможных блюд')
    else
     set('cookbook');t:SetString('Неизвестный результат');t:SetColour(1,.72,.44,1);u:SetString('Проверь состав • 4/4')
    end
    show(w,true);return
   end
   local stock=ingredients();local keys={};for n in pairs(stock) do keys[#keys+1]=n end;table.sort(keys)
   local signature=pot.prefab..':'..table.concat(list,',')..':'..table.concat(keys,',')
   for _,n in ipairs(keys) do signature=signature..':'..stock[n] end
   if sig~=signature then
    sig=signature;found={};set('cookbook');t:SetString('Подбираю рецепт...');t:SetColour(.91,.85,.66,1);u:SetString(#list..'/4')
    job=coroutine.create(function()
     local counts={};local fill={};local tested=0;local foundn=0
     local function rec(start)
      if #fill==4-#list then
       local all={};for _,n in ipairs(list) do all[#all+1]=n end;for _,n in ipairs(fill) do all[#all+1]=n end
       local hits=results(pot.prefab,all)
       local n=hits[1]
       if #hits==1 and n~='wetgoop' and n~='monsterlasagna' and not found[n] then local short={};for _,v in ipairs(fill) do short[#short+1]=name(v) end;found[n]=table.concat(short,' + ');foundn=foundn+1 end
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
    local n=names[1];set(n);t:SetString(name(n)..(#names>1 and ' +'..(#names-1) or ''));t:SetColour(.80,.97,.56,1);u:SetString('Добавь: '..found[n])
   elseif not job or coroutine.status(job)=='dead' then t:SetString('Нет подходящего блюда');t:SetColour(1,.72,.44,1);u:SetString('Попробуй другие продукты') end
   show(w,true)
  end)
 elseif k=='memory' then
  Q.memory=Q.memory or {};Q.memoryenabled=true
  local w=panel(-355,225,ANCHOR_RIGHT);local active=false
  local style=rawget(_G,"MQ4_THEME_CARD");if style then pcall(style,w,69,-4,285,79) end
  local t=text(w,'Память Варли',85,12,20);local u=text(w,'Нажми для списка',85,-13,18);local idx=1
  if t.SetRegionSize then t:SetRegionSize(205,27);t:SetHAlign(ANCHOR_MIDDLE);u:SetRegionSize(205,23);u:SetHAlign(ANCHOR_MIDDLE) end
  local b,set=button(w,'meatballs',-18,0,function() active=not active;idx=1 end)
  local nextb=button(w,'seeds',-18,-58,function() idx=idx+1;active=true end);nextb:Hide()
  local function base(n) local s=require('spicedfoods');return s[n] and s[n].basename or n end
  local function watch(item)
   if not current() or not Q.memoryenabled or p.prefab~='warly' or not item or not item:IsValid() then return end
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
    if type(old)=='function' then
     local wrapper=function(self,item,...) pcall(watch,item);return old(self,item,...) end
     Q.memoryhooks[m]={original=old,wrapper=wrapper,inv=inv};inv[m]=wrapper
    end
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
   t:SetColour(.96,.91,.77,1)
   if not active then t:SetString('Память: '..#list);u:SetString('Нажми для списка')
   elseif #list>0 then idx=(idx-1)%#list+1;local n=list[idx];set(n);t:SetString(name(n)..' '..math.floor(memorymult(n)*100)..'%');u:SetString(fmt(Q.memory[n].untiltime-GetTime())..'  '..idx..'/'..#list)
   else t:SetString('Нет записей');u:SetString('Локальная оценка') end
   local sel=selected();local n=sel and base(sel.prefab)
   if not active and n and Q.memory[n] then t:SetString(name(n)..' '..math.floor(memorymult(n)*100)..'%');u:SetString(fmt(Q.memory[n].untiltime-GetTime())) end
   show(w,true)
  end)
 elseif k=='book' then
  local w=panel(-355,125,ANCHOR_RIGHT);local style=rawget(_G,"MQ4_THEME_CARD")
  local compact=w:AddChild(W("BookClosed"));local big=w:AddChild(W("BookOpened"));big:Hide()
  if style then pcall(style,compact,15,4,238,59);pcall(style,big,45,-22,322,135) end
  local opened=false;local idx=1
  local t=text(w,'Рецепты Варли',65,26,20);local u=text(w,'Открой книгу',65,-16,16);local stats=text(w,'',65,-67,16)
  local compactText=text(compact,'Рецепты Варли',46,4,19)
  if t.SetRegionSize then t:SetRegionSize(246,28);t:SetHAlign(ANCHOR_MIDDLE);u:SetRegionSize(246,40);u:SetHAlign(ANCHOR_MIDDLE);stats:SetRegionSize(246,25);stats:SetHAlign(ANCHOR_MIDDLE) end
  local bookicons={}
  local bookrow=w:AddChild(W('RecipeSlots'));bookrow:SetClickable(false);bookrow:Hide()
  if rawget(_G,'MQ4_ICON_BIND') then
   for j=1,4 do bookicons[j]=art(bookrow,nil,-8+(j-1)*49,-43,24,true) end
  end
  local function bookitems(all)
   if all then bookrow:Show() else bookrow:Hide() end
   for j,bind in ipairs(bookicons) do bind(all and all[j] or nil) end
  end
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
   if p.prefab~='warly' or (p._mqkitchen and (p._mqkitchen.options or p._mqkitchen.active)) then show(w,false);return end
   if opened then nextb:Show();compact:Hide();big:Show();t:Show();u:Show();stats:Show()
   else nextb:Hide();compact:Show();big:Hide();t:Hide();u:Hide();stats:Hide() end
   if not opened then stats:SetString('');set('cookbook');bookitems(nil);show(w,true);return end
   local r=recipes[idx];local n=r[1];set(n);local stock=ingredients();local counts={};eachitem(function(i) counts[i.prefab]=(counts[i.prefab] or 0)+stack(i) end)
   local need,all={},{};for j=2,#r do local v=r[j];need[v]=(need[v] or 0)+1;all[#all+1]=v end
   bookitems(all)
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
