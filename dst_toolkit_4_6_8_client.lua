-- DST Toolkit 4.6.0 / native module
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
-- The main module's combined helper also walks HUD/modal state. Reuse its
-- physical input detector only when these callers explicitly check the same
-- modal, reservation and pending ground/craft state themselves.
local function physicalbusy(p)
 local f=rawget(_G,"TK41_MANUAL_BASE")
 if type(f)=="function" then return f(p) end
 return manualbusy(p)
end
local function groundbusy(p)
 local q=p._tkGround;return q and (q.pending or q.queued)
end
-- Movement is a deliberate interruption of an owned fishing session; a
-- replicated rod target can remain valid until the server processes movement.
local function pressed(input,id)
 if not input or type(id)~="number" or type(input.IsControlPressed)~="function" then return false end
 local ok,v=pcall(input.IsControlPressed,input,id)
 return ok and (v==true or type(v)=="number" and v==v and v~=0 and math.abs(v)<math.huge)
end
local function manualmovement(p)
 local motion=rawget(_G,"TK_MANUAL_MOTION");if motion then return motion(p) end
 local pc=p.components and p.components.playercontroller
 if pc and (pc.directwalking==true or pc.dragwalking==true) then return true end
 local input=rawget(_G,"TheInput")
 if input and input.IsControlPressed then
  for _,name in ipairs({"CONTROL_MOVE_UP","CONTROL_MOVE_DOWN","CONTROL_MOVE_LEFT","CONTROL_MOVE_RIGHT"}) do
   local id=rawget(_G,name)
   if type(id)=="number" and pressed(input,id) then return true end
  end
 end
 return false
end
local function modal(p)
 local f=rawget(_G,"TK43_NATIVE_MODAL")
 return type(f)=="function" and f(p) or false
end
local function reserved(p)
 local f=rawget(_G,"TK45_AUTOMATION_RESERVED")
 return type(f)=="function" and f(p) or false
end
local function warehousebusy(p)
 return p._tkWarehouse and (p._tkWarehouse.active or p._tkWarehouse.pending)
end
-- The inventory keeps its own backpack permanently open. A chest, fridge,
-- pot or other external container is deliberate manual UI interaction.
local function externalcontainer(p)
 local i=p and p.replica and p.replica.inventory
 if not i or not i.GetOpenContainers then return false end
 local bag=i.GetOverflowContainer and i:GetOverflowContainer()
 for e in pairs(i:GetOpenContainers() or {}) do
  local r=e and e.replica;local ii=r and r.inventoryitem
  if not (r and bag and r.container==bag) and not (ii and ii.IsGrandOwner and ii:IsGrandOwner(p)) then return true end
 end
 return false
end
local function reserveEquip(p,owner,e,slot,seconds)
 local f=rawget(_G,"TK_RESERVE_EQUIP");if f then f(p,owner,e,slot,seconds) end
end
local function equipowned(p,e)
 local i=p.replica and p.replica.inventory
 local pc=p.components and p.components.playercontroller
 local ii=e and e.replica and e.replica.inventoryitem
 local eq=e and e.replica and e.replica.equippable
 if not i or not pc or not ii or not eq or not e:IsValid() or not ii:IsGrandOwner(p) or (eq.IsRestricted and eq:IsRestricted(p)) then return false end
 if i:GetEquippedItem(eq:EquipSlot())==e then return true end
 if pc.ismastersim then
  local inv=p.components.inventory
  if not inv or not inv.EquipActionItem then return false end
  inv:EquipActionItem(e);return true
 elseif RPC and RPC.EquipActionItem then SendRPCToServer(RPC.EquipActionItem,e);return true end
 return false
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
-- Native inventory-slot badges, not floating dialog rectangles.
-- All captions and shadows are owned/passive; the item slot alone handles touch.
local function compacttext(parent,T,text,x,y,size,width,colour)
 local font=CHATFONT or UIFONT or NUMBERFONT
 local styled=rawget(_G,"TK_HUD_TEXT");if styled then return styled(parent,font,size,text,x,y,width,colour) end
 local shadow=parent:AddChild(T(font,size,text))
 shadow:SetPosition(x+1.5,y-1.5,0);shadow:SetClickable(false);shadow:SetColour(.035,.025,.014,.96)
 local t=parent:AddChild(T(font,size,text))
 t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(unpack(colour or {.97,.91,.77,1}))
 if width and t.SetRegionSize then
  t:SetRegionSize(width,size+9);t:SetHAlign(ANCHOR_MIDDLE)
  shadow:SetRegionSize(width,size+9);shadow:SetHAlign(ANCHOR_MIDDLE)
 end
 local native=t.SetString
 t.SetString=function(self,value) native(self,value);shadow:SetString(value) end
 return t
end
local function compactbox(parent,I,x,y,w,h,r,g,b,a)
 local im=parent:AddChild(I("images/global.xml","square.tex"))
 im:SetPosition(x,y,0);im:ScaleToSize(w,h);im:SetClickable(false);tktint(parent,im,r,g,b,a,"panel")
 return im
end
local function readlabel(t,value,width)
 if t.SetTruncatedString then t:SetTruncatedString(value,width,40,true)
 else t:SetString(value) end
end
local function nativeasset(parent,atlas,tex,x,y,w,h)
 local draw=rawget(_G,"TK_DRAW_IMAGE")
 if not draw then return nil end
 local ok,q=pcall(draw,parent,atlas,tex,x,y,w,h)
 if ok and q then q:SetClickable(false);return q end
end
-- Read current replicated item condition. Unknown/255 is never treated as full.
local function itemcondition(e)
 if not e then return nil end
 local c=e.replica and e.replica.inventoryitem and e.replica.inventoryitem.classified
 if c and c.percentused and type(c.percentused.value)=="function" then
  local ok,n=pcall(c.percentused.value,c.percentused)
  if ok and type(n)=="number" and n>=0 and n<=100 then return math.floor(n+.5) end
 end
 local co=e.components
 local a=co and (co.finiteuses or co.armor or co.fueled)
 if a and type(a.GetPercent)=="function" then
  local ok,n=pcall(a.GetPercent,a)
  if ok and type(n)=="number" and n>=0 and n<=1 then return math.floor(n*100+.5) end
 end
 return nil
end
-- v1.7.8 HUD rebuild; original client toolkit unchanged after dispatch.
local auto178=(function()
-- toolkit 1.7.8 local automation with independent HUD controls.
-- Each menu entry owns its own task; no admin or remote console calls.
return function(key,on)
 local p=assert(ThePlayer,"Enter world first");local world,hud=TheWorld,p.HUD
 local modes={speed=true,fishing=true,heal=true,forest=true}
 assert(modes[key],"Unknown automation")
 local R=p._mq178r or {};p._mq178r=R
 local function msg(s) print("Toolkit "..key..": "..tostring(s)) end
 local old=R[key]
 local widgetkey="_mq4auto_"..key
 if old then
  holdAck(p,key,old.wait,old.wait and old.wait.check);holdAck(p,key,old.equipwait);holdAck(p,key,old.fishAck,old.fishAck and old.fishAck.check)
  old.active=false
  if old.unhook then old.unhook() end
  if old.task then old.task:Cancel() end
  if old.root and old.root.inst and old.root.inst:IsValid() then old.root:Kill() end
 end
 R[key]=nil;p[widgetkey]=nil
 if not on then return end
 local S={next=0,active=false};R[key]=S
 local cfg=({speed={"SPEED","cane",-130,-210},fishing={"FISH","fishingrod",-130,-300},heal={"HEAL","perogies",-130,-390},forest={"FOREST","axe",-130,-480}})[key]
 local W=require("widgets/widget")
 local Text=require("widgets/text")
 local Image=require("widgets/image")
 local IB=require("widgets/imagebutton")
 local root=p.HUD:AddChild(W("Auto178"..key.."Anchor"))
 root:SetHAnchor(ANCHOR_RIGHT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0)
 S.root=root
 local w=root:AddChild(W("Auto178"..key));tkmark(w,root)
 w:SetPosition(cfg[3],cfg[4],0);w.MW_bs=1;w._mq4present=true
 p[widgetkey]=w
 local b=tkbutton(w,IB,54,54,"slot");b:SetPosition(-58,1,0);tkchild(w,b);tktint(w,b.image,.90,.78,.58,.90,"button")
 local bind=rawget(_G,"MQ4_ICON_BIND")
 local liveIcon
 if bind then liveIcon=bind(b,cfg[2],0,5,34,cfg[1])
 else compacttext(b,Text,cfg[1],0,5,13,46) end
 local caption=({speed="Скорость",fishing="Рыбалка",heal="Лечение",forest="Лес"})[key]
 local title=compacttext(w,Text,caption,35,key=="fishing" and 21 or 13,key=="fishing" and 17 or 20,124)
 local sub=compacttext(w,Text,"Нажми",35,key=="fishing" and -18 or -12,key=="fishing" and 16 or 17,124,{1,.94,.81,1})
 local fishProgress
 if key=="fishing" then
  fishProgress=compacttext(w,Text,"Улов 0/10",35,2,17,124,{.98,.86,.54,1})
 end
 local badge=compacttext(b,Text,"ВЫКЛ",0,-18,12,48,{.84,.77,.65,1})
 local indicator=compactbox(w,Image,-58,-28,36,3,.67,.61,.51,.85)
 w._tkVisualSize={184,62};w._tkInteractiveSlot=b
 local function valid() return R[key]==S and w.inst and w.inst:IsValid() end
 TheSim:GetPersistentString("mw_bp_pos",function(ok,data)
  if not ok or not data or not valid() then return end
  for line in data:gmatch("[^\n]+") do
   local n,x,y=line:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$")
   if n==widgetkey and tonumber(x) and tonumber(y) then w:SetPosition(tonumber(x),tonumber(y),0);break end
  end
 end)
 TheSim:GetPersistentString("mw_bp_mult",function(ok,data)
  if not ok or not data or not valid() then return end
  for line in data:gmatch("[^\n]+") do
   local n,v=line:match("^([^=]+)=([%d%.]+)$")
   if n==widgetkey and tonumber(v) then local m=math.max(.4,math.min(2.5,tonumber(v)));w.MW_mult=m;w:SetScale(m,m,m);break end
  end
 end)
 local statusru={
 ["Tap icon"]="Нажми",["Starting"]="Запуск",["OFF"]="Стоп",["Item not equippable"]="Нельзя надеть",["Equip RPC unavailable"]="Нет действия",["Equip unavailable"]="Нет снаряжения",["No weapon"]="Нет оружия",["Weapon dropped"]="Оружие на земле",["Attack swap error"]="Ошибка смены",["Paused: work"]="Пауза: работа",["Working"]="Работа",["Other action"]="Другое действие",["Ready"]="Готово",["Keeping light"]="Сохраняю свет",["Need cane/staff"]="Нужна трость",["Paused: farm/attack"]="Пауза: бой/огород",["Line confirmed"]="Удочка заброшена",["Fish landed"]="Рыба поймана",["Hook confirmed"]="Рыба на крючке",["Reel sent"]="Подтягиваю",["Reel RPC unavailable"]="Нет действия",["Reel retry"]="Повтор подсечки",["Catch animation"]="Вылов рыбы",["Waiting catch ACK"]="Жду улов",["Hook RPC unavailable"]="Нет подсечки",["Waiting hook ACK"]="Жду подсечку",["No bite >50s"]="Долго нет клёва",["Hook not confirmed; switching route"]="Повтор подсечки",["Waiting cast ACK"]="Жду заброс",["Retry cast: mouse"]="Повтор заброса",["Cast not confirmed"]="Заброс не удался",["Paused: farm/combat"]="Пауза: бой/огород",["Waiting for idle"]="Ожидание",["Inventory full"]="Инвентарь полон",["Looking for catch"]="Ищу улов",["Catch missing; check ground"]="Улов не найден",["Paused at night"]="Пауза: ночь",["Need pond fishing rod"]="Нужна удочка",["Stand beside fishable pond"]="Подойди к пруду",["Cast: mouse"]="Заброс",["Cast: controller"]="Заброс",["Cast action not available"]="Нет заброса",["Paused: other action"]="Пауза",["Left work area"]="Вне зоны",["Need shovel"]="Нужна лопата",["Need axe"]="Нужен топор",["Skipped blocked tree"]="Дерево пропущено",["Digging stump"]="Копаю пень",["Chopping tree"]="Рублю дерево",["Special healing/diet"]="Особая диета",["No fresh healing food"]="Нет лечебной еды",["Eat action unavailable"]="Нельзя съесть",["Ghost"]="Призрак",["Close menu"]="Закрой меню",["Exit Button Placer"]="Выйди из редактора",["No controller"]="Нет управления",["Controls disabled"]="Пауза",["Cancel placement"]="Отмени размещение",["Put cursor item away"]="Убери предмет",["Carrying heavy item"]="Тяжёлый предмет",["Equip not confirmed"]="Не удалось надеть",["Waiting for equip"]="Жду экипировку",["Mounted"]="Верхом",["Retry: mouse"]="Повтор действия",["Error: see chat"]="Ошибка · стоп"}
 local function displaystatus(s)
  -- S.status retains the original diagnostic; shorten only the HUD caption.
  local terse={
   ["Сначала останови другую автоматизацию"]="Другое авто активно",
   ["Улов не подтверждён • проверь удочку"]="Проверь удочку",
   ["Подтягивание не подтверждено"]="Нет подтверждения",
   ["Подсечка не подтверждена"]="Не было подсечки",
   ["Equip not confirmed"]="Нет экипировки",
   ["Need pond fishing rod"]="Нужна удочка",
   ["Stand beside fishable pond"]="К пруду",
   ["Waiting for equip"]="Жду снаряжение",
   ["Exit Button Placer"]="Выйди из редактора",
   ["Paused: farm/attack"]="Бой / огород",
   ["Paused: farm/combat"]="Бой / огород",
   ["Special healing/diet"]="Особая диета",
   ["No fresh healing food"]="Нет лечебной еды",
   ["Put cursor item away"]="Убери предмет",
   ["Hook not confirmed; switching route"]="Повтор подсечки",
  }
  if s=="No bite >50s" then return "Нет клёва >0:50" end
  if terse[s] then return terse[s] end
  if statusru[s] then return statusru[s] end
  local n=s:match("^Waiting bite (%d+)s$");if n then local v=tonumber(n);return string.format("Жду %d:%02d",math.floor(v/60),v%60) end
  local hp,mx,limit=s:match("^HP (%d+)/(%d+) %(>(%d+)%%%)$")
  if hp then return hp.."/"..mx.." · "..limit.."%" end
  hp,mx=s:match("^HP (%d+)/(%d+)$");if hp then return hp.."/"..mx end
  n=s:match("^Caught (%d+)$");if n then return "Поймано: "..n end
  n=s:match("^Missed bite (%d+)$");if n then return "Пропущено: "..n end
  if s:match("^Hook sent") then return "Подсечка" end
  if s:match("^Equip ") then return "Экипирую" end
  if s:match("^Fight:") then return "Оружие" end
  if s:match("^Run:") then return "Ускорение" end
  if s:match("^Eating ") or s:match("^Eat ") then return "Лечение едой" end
  if s:match(" not confirmed$") then return "Нет подтверждения" end
  return s
 end
 local shownCondition,shownPrefab,lastConditionRead
 local function drawCondition()
  if key~="speed" and key~="fishing" then return end
  local now=GetTime();if lastConditionRead and now-lastConditionRead<.3 then return end
  lastConditionRead=now
  local i=p.replica and p.replica.inventory;local item=i and i.GetEquippedItem and i:GetEquippedItem(EQUIPSLOTS.HANDS)
  local prefab=cfg[2];local percent
  if item and item.prefab and item.replica then
   local r=item.replica.inventoryitem
   if key=="fishing" and item.replica.fishingrod or key=="speed" and (item.prefab=="cane" or item.prefab=="orangestaff" or r and r.IsWeapon and r:IsWeapon()) then
    prefab=item.prefab;percent=itemcondition(item)
   end
  end
  if prefab~=shownPrefab then shownPrefab=prefab;if liveIcon then liveIcon(prefab) end end
  if percent~=shownCondition then shownCondition=percent;S.statusDraw=nil end
 end
 local function status(s)
  S.status=s
  if fishProgress then
   local ptxt="Улов "..(S.caught or 0).."/"..(S.cap or 10)
   local ttxt=S.pondLeft~=nil and ("Пруд "..S.pondLeft.."/"..S.pondMax) or (S.pondLocked and "Пруд: ?" or "Рыбалка")
   if S.fishProgressDraw~=ptxt then S.fishProgressDraw=ptxt;fishProgress:SetString(ptxt) end
   if S.fishTitleDraw~=ttxt then S.fishTitleDraw=ttxt;title:SetString(ttxt) end
  end
  local visual=s
  if shownCondition~=nil and (s=="Fight: "..tostring(shownPrefab) or s=="Run: "..tostring(shownPrefab) or s=="Ready" or s:match("^Waiting bite")) then
   visual=s.."|"..shownCondition
  end
  if S.statusDraw~=visual then
   S.statusDraw=visual
   local caption=displaystatus(s)
   if visual~=s then
    -- Keep the real condition value visible in the small native caption.
    if s:match("^Run:") then caption="Бег"
    elseif s:match("^Waiting bite") then caption=caption:gsub("^Жду ","") end
    caption=caption.." · "..shownCondition.."%"
   end
   readlabel(sub,caption,124)
   local warn=s:find("Paused",1,true) or s:find("Need ",1,true) or s:find("No ",1,true) or s:find("не ",1,true) or s:find("Ручное",1,true) or s:find("Пауза",1,true) or s=="Weapon dropped" or s=="Inventory full"
   local bad=s:find("error",1,true) or s:find("Error",1,true) or s:find(" not confirmed",1,true) or s:find("unavailable",1,true)
   if bad then sub:SetColour(1,.53,.42,1) elseif warn then sub:SetColour(1,.78,.42,1) else sub:SetColour(1,.95,.83,1) end
  end
 end
 local function setactive(v)
  S.active=v;badge:SetString(v and "ВКЛ" or "ВЫКЛ")
  if v then badge:SetColour(.61,.88,.57,1);tktint(w,indicator,.55,.80,.46,1,"panel")
  else badge:SetColour(.84,.77,.65,1);tktint(w,indicator,.67,.61,.51,.85,"panel") end
 end
 local scheduleTask
 local function stop(s)
  holdAck(p,key,S.wait,S.wait and S.wait.check);holdAck(p,key,S.equipwait);holdAck(p,key,S.fishAck,S.fishAck and S.fishAck.check)
  setactive(false);S.wait=nil;S.equipwait=nil;S.fishAck=nil;status(s or "Tap icon")
  -- A stopped feature retains its button/status, not a 30 Hz empty task.
  if S.task then S.task:Cancel() end;S.taskToken=nil
 end
 local function start()
  if (key=="fishing" or key=="forest") and actionLocked(p,key) then stop("Жду подтверждение действия");return end
  local f=p._mq7
  local competing=key=="forest" and R.fishing or key=="fishing" and R.forest
  if competing and competing.active then stop("Сначала останови другую автоматизацию");return end
  if (key=="forest" or key=="fishing") and (reserved(p) or warehousebusy(p) or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) or (f and (f.tilling or f.farmoptions or (f.farmmode or 0)>0))) then stop("Сначала останови другую автоматизацию");return end
  for n in pairs(S) do
   if n~="root" and n~="task" and n~="active" and n~="unhook" and n~="weapon" then S[n]=nil end
  end
  S.next=GetTime()+.2;if key=="fishing" then S.cap=10 end;setactive(true);status("Starting")
  scheduleTask()
 end
 b:SetOnClick(function()
  if rawget(_G,"MW_BP_SCREEN") or TheFrontEnd:GetActiveScreen()~=p.HUD then return end
  if S.active then stop("OFF") else start() end
 end)
 w:Show()
 local function inventory() return p.replica.inventory end
 local function hands(i) return i:GetEquippedItem(EQUIPSLOTS.HANDS) end
 local function each(i,fn)
  for _,e in pairs(i:GetItems() or {}) do if e:IsValid() then fn(e) end end
  local bag=i:GetOverflowContainer()
  if bag then for _,e in pairs(bag:GetItems() or {}) do if e:IsValid() then fn(e) end end end
 end
 local function find(i,fn)
  local best
  each(i,function(e) if not best and fn(e) then best=e end end)
  return best
 end
 local function delay(t) S.next=GetTime()+t end
 local function moving(pc)
  local x,y,z=p.Transform:GetWorldPosition()
  local dx,dz=x-(S.mx or x),z-(S.mz or z)
  S.mx,S.mz=x,z
  return pc.directwalking==true or pc.dragwalking==true or p:HasTag("moving") or (p.sg and p.sg:HasStateTag("moving")) or dx*dx+dz*dz>.012
 end
 local function idle(pc)
  return not pc:IsBusy() and not pc:IsDoingOrWorking() and not moving(pc) and not p:GetBufferedAction()
 end
 local function farm()
  local f=p._mq7;return f and (f.tilling or (f.farmmode or 0)>0)
 end
 local function combat()
  local act=p:GetBufferedAction()
  if p:HasTag("attack") or (p.sg and p.sg:HasStateTag("attack")) or (act and act.action==ACTIONS.ATTACK) then return true end
  local c=p.replica.combat;local e=c and c:GetTarget()
  if not e or not e:IsValid() or p:GetDistanceSqToInst(e)>36 then return false end
  local ec=e.replica and e.replica.combat
  return ec and ec:GetTarget()==p or false
 end
 local function active(k)
  return R[k] and R[k].active==true
 end
 local function equip(i,e)
  if not e or not e:IsValid() then return false end
  local it=e.replica.inventoryitem;local eq=e.replica.equippable
  if not it or not it:IsGrandOwner(p) or not eq or eq:EquipSlot()~=EQUIPSLOTS.HANDS then stop("Item not equippable");return false end
  if hands(i)==e then return true end
  local pc=p.components.playercontroller
  -- Inventory replica EquipActionItem requires a selected controller cursor item.
  -- The ordinary equip RPC accepts an owned hand-slot item directly.
  if not equipowned(p,e) then stop("Equip RPC unavailable");return false end
  S.equipwait={item=e,deadline=GetTime()+4,world=TheWorld,hud=p.HUD};delay(.06);status("Equip "..e.prefab);return true
 end
 local function visible(e)
  return e and e:IsValid() and e.entity:IsVisible() and not e:HasTag("INLIMBO")
 end
 local function scan(x,z,r,filter)
  local result={}
  for _,e in ipairs(TheSim:FindEntities(x,0,z,r,nil,{"INLIMBO","NOCLICK","DECOR","FX","burning","smolder","player"})) do
   if visible(e) and filter(e) then result[#result+1]=e end
  end
  table.sort(result,function(a,b) return p:GetDistanceSqToInst(a)<p:GetDistanceSqToInst(b) end)
  return result
 end
 -- Same player action-button path as the established AUTO GATHER.
 local function actionbutton(pc,target,kind)
  local a=pc:GetActionButtonAction(target)
  if not a or a.target~=target or a.action~=kind then return false end
  if pc.ismastersim then
   if pc.locomotor then pc.locomotor:PushAction(a,true) elseif pc.DoAction then pc:DoAction(a) else return false end
  elseif not pc.locomotor then
   if a.action.pre_action_cb then a.action.pre_action_cb(a) end
   pc:RemoteActionButton(a,true)
  elseif pc:CanLocomote() then
   a.preview_cb=function() pc:RemoteActionButton(a,true) end
   pc.locomotor:PreviewAction(a,true)
  else return false end
  return true
 end
 -- Mouse action path: fishing is an action of the equipped rod on a pond,
 -- not an inventory tile action. Use the actual left/right action offered.
 local function scene(pc,target,kind)
  if not visible(target) then return false end
  local picker=p.components.playeractionpicker
  if not picker then return false end
  local left,right=picker:DoGetMouseActions(target:GetPosition(),target)
  local a,rc
  if left and left.action==kind and left.target==target then a=left
  elseif right and right.action==kind and right.target==target then a=right;rc=true
  else return false end
  if pc.ismastersim then pc:DoAction(a);return true end
  local x,y,z=target.Transform:GetWorldPosition()
  if rc and RPC.RightClick then
   SendRPCToServer(RPC.RightClick,kind.code,x,z,target,nil,true,0,nil,kind.mod_name,nil,false)
  elseif not rc and RPC.LeftClick then
   SendRPCToServer(RPC.LeftClick,kind.code,x,z,target,true,0,nil,kind.mod_name,nil,false)
  else return false end
  return true
 end
 local function total(i,n)
  local sum=0
  each(i,function(e)
   if e.prefab==n then local st=e.replica.stackable;sum=sum+(st and st:StackSize() or 1) end
  end)
  return sum
 end
 local function waitfor(label,check,done,seconds)
  S.wait={label=label,check=check,done=done,untiltime=GetTime()+(seconds or 6),world=TheWorld,hud=p.HUD}
  delay(.06)
 end
 local function night()
  return TheWorld.state.isnight and not TheWorld:HasTag("cave")
 end
 local step
 if key=="speed" then
  local function speeditem(e) return e and (e.prefab=="cane" or e.prefab=="orangestaff") end
  local light={torch=true,lantern=true,lighter=true,nightstick=true,pumpkin_lantern=true,thurible=true}
  local headlights={minerhat=true}
  local function islight(e)
   return e and (light[e.prefab] or (e.HasTag and e:HasTag("light")))
  end
  local function headlit(i)
   local h=i and i.GetEquippedItem and i:GetEquippedItem(EQUIPSLOTS.HEAD)
   if not h or not h.IsValid or not h:IsValid() then return false end
   if h.Light and h.Light.IsEnabled then local ok,v=pcall(h.Light.IsEnabled,h.Light);if ok and v then return true end end
   local pct=itemcondition(h)
   return headlights[h.prefab] and pct~=nil and pct>0 or false
  end
  local function keepLight(i,h)
   return islight(h) and (TheWorld:HasTag("cave") or TheWorld.state.isnight) and not headlit(i)
  end
  local weaponrank={ruins_bat=90,glasscutter=85,dark_sword=85,sword_lunarplant=85,voidcloth_scythe=80,nightstick=75,batbat=70, hambat=65, nightsword=85, spear_wathgrithr_lightning=70,spear_wathgrithr=60,tentaclespike=60, spear=40, trident=70, whip=35}
  local function weapon(e)
   if not e or not e:IsValid() or speeditem(e) or (islight(e) and not weaponrank[e.prefab]) then return false end
   if itemcondition(e)==0 then return false end
   local r=e.replica and e.replica.inventoryitem;local q=e.replica and e.replica.equippable
   if not r or not q or q:EquipSlot()~=EQUIPSLOTS.HANDS or (q.IsRestricted and q:IsRestricted(p)) then return false end
   if weaponrank[e.prefab] then return true end
   return r.IsWeapon and r:IsWeapon() and not e:HasTag("CHOP_tool") and not e:HasTag("MINE_tool") and not e:HasTag("DIG_tool") and not e:HasTag("HAMMER_tool") and not e:HasTag("rangedweapon") and not e:HasTag("propweapon")
  end
  local function remember(h)
   if weapon(h) then S.weapon=h end
  end
  local function weaponmissing()
   local e=S.weapon
   return e and e:IsValid() and visible(e) and e.replica.inventoryitem and not e.replica.inventoryitem:IsGrandOwner(p) and p:GetDistanceSqToInst(e)<36
  end
  local function choose(i)
   local old=S.weapon
   if weapon(old) and old.replica.inventoryitem:IsGrandOwner(p) then return old end
   local best,rank
   each(i,function(e)
    if weapon(e) then
     local n=weaponrank[e.prefab] or 30
     if not rank or n>rank then best,rank=e,n end
    end
   end)
   return best
  end
  local function request(pc,i,e)
   if not e then return end
   if hands(i)==e then S.swapitem=nil;S.swaptries=nil;S.swaptime=nil;return end
   local now=GetTime()
   if S.swapitem==e then
    -- Wait for normal equipment replication; bounded retries for a stale/denied RPC.
    local wait=(S.swaptries or 0)>=2 and 5 or 1.2
    if now<(S.swaptime or 0)+wait then return end
    if (S.swaptries or 0)>=2 then S.swaptries=0 end
   else S.swaptries=0 end
   S.swapitem=e;S.swaptime=now;S.swaptries=(S.swaptries or 0)+1
   if not equipowned(p,e) then status("Equip unavailable");return end
   reserveEquip(p,"speed",e,EQUIPSLOTS.HANDS,4)
  end
  local function intent(pc)
   if not S.active or actionLocked(p,key) or reserved(p) or groundbusy(p) or modal(p) or externalcontainer(p) or p:HasTag("playerghost") or pc.placer or pc.deployplacer or p._tkQuickCraft and (p._tkQuickCraft.open or p._tkQuickCraft.pending) or active("fishing") or active("forest") or farm() or warehousebusy(p) or p._mqpause or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) or not pc:IsEnabled() or rawget(_G,"MW_BP_SCREEN") or TheFrontEnd:GetActiveScreen()~=p.HUD or (p._mq7 and p._mq7.farmoptions) then return end
   local i=inventory();if not i or i:GetActiveItem() or i:IsHeavyLifting() then return end
   if p.replica.rider and p.replica.rider:IsRiding() then return end
   local now=GetTime();S.attackuntil=now+.45;S.lastAttackTime=now
   local h=hands(i);remember(h)
   if keepLight(i,h) and not weapon(h) then status("Keeping light");return end
   local e=choose(i)
   if e then request(pc,i,e);status("Fight: "..e.prefab) else status(weaponmissing() and "Weapon dropped" or "No weapon") end
  end
  -- Hook only actual player attack commands; never create a new attack.
  -- Send equip before forwarding the original attack, retaining the native target.
  local pc=p.components.playercontroller
  local hooks={}
  local function hook(name,check)
   local original=pc and pc[name];if type(original)~="function" then return end
   local wrap=function(self,...)
    if S.active and R[key]==S and ThePlayer==p and TheWorld==world and p.HUD==hud and check(...) then
     local ok,e=pcall(intent,self)
     if not ok then stop("Attack swap error");msg(tostring(e)) end
    end
    return original(self,...)
   end
   hooks[name]={original=original,wrap=wrap};pc[name]=wrap
  end
  hook("DoAttackButton",function() return true end)
  hook("DoControllerAttackButton",function() return true end)
  hook("DoAction",function(a) return a and a.action==ACTIONS.ATTACK end)
  -- Keyboard/controller host input can buffer attack without DoAction.
  hook("OnControl",function(c,down) return down and (c==CONTROL_ATTACK or c==CONTROL_CONTROLLER_ATTACK) end)
  S.unhook=function()
   for n,h in pairs(hooks) do if pc[n]==h.wrap then pc[n]=h.original end end
  end
  step=function(pc,i)
   local h=hands(i);remember(h)
   if reserved(p) then status("Пауза: чертёж");return end
   local ownAck=h and S.swapitem==h
   if S.handsSeen and h~=S.lastHands and not ownAck then
    S.manualEquipUntil=GetTime()+1.25
    S.swapitem=nil;S.swaptries=nil;S.swaptime=nil
   end
   S.handsSeen=true;S.lastHands=h
   if ownAck then S.swapitem=nil;S.swaptries=nil;S.swaptime=nil end
   if active("fishing") or active("forest") or farm() then status("Paused: work");return end
   local act=p:GetBufferedAction()
   local stateattack=p:HasTag("attack") or (p.sg and (p.sg:HasStateTag("attack") or p.sg:HasStateTag("abouttoattack")))
   local explicitmove=pc.directwalking==true or pc.dragwalking==true
   local attackpressed=pressed(rawget(_G,"TheInput"),rawget(_G,"CONTROL_ATTACK")) or pressed(rawget(_G,"TheInput"),rawget(_G,"CONTROL_CONTROLLER_ATTACK"))
   local attacking=stateattack or (not explicitmove and (attackpressed or (act and act.action==ACTIONS.ATTACK) or GetTime()<(S.attackuntil or 0)))
   if attacking then
    S.lastAttackTime=GetTime()
    if keepLight(i,h) and not weapon(h) then status("Keeping light");return end
    local e=choose(i);if e then request(pc,i,e);status("Fight: "..e.prefab) else status(weaponmissing() and "Weapon dropped" or "No weapon") end
    return
   end
   if GetTime()<(S.manualEquipUntil or 0) then status("Ручная экипировка");return end
   if pc:IsBusy() or pc:IsDoingOrWorking() or (p._mq6 and p._mq6.gatherpending and GetTime()<p._mq6.gatherpending.deadline) then status("Working");return end
   if act and act.action~=ACTIONS.WALKTO and not (explicitmove and act.action==ACTIONS.ATTACK) then status("Other action");return end
   if not moving(pc) and not explicitmove then
    -- On a boss kite, restore a weapon before the next manual attack.
    -- Never move the player, pick a weapon from the ground or attack for them.
    local now=GetTime();S.stationary=S.stationary or now
    if now-S.stationary>=.16 and (not h or speeditem(h)) and (combat() or (S.lastAttackTime and now-S.lastAttackTime<5)) then
     local e=choose(i)
     if e then request(pc,i,e);status("Fight: "..e.prefab)
     else status(weaponmissing() and "Weapon dropped" or "No weapon") end
    else status(weaponmissing() and "Weapon dropped" or "Ready") end
    return
   end
   S.stationary=nil
   -- The combat target may stay set while kiting. Do not use it as a block.
   if speeditem(h) then status("Run: "..h.prefab);return end
   if keepLight(i,h) then status("Keeping light");return end
   local e=find(i,function(v) return v.prefab=="orangestaff" end) or find(i,speeditem)
   if e then request(pc,i,e);status("Run: "..e.prefab) else status("Need cane/staff") end
  end
 elseif key=="fishing" then
  local ponds={pond=true,pond_mos=true,pond_cave=true}
  local catches={pondfish=true,pondeel=true,fish=true,eel=true}
  local function pondstock(pond)
   local f=pond and pond.components and pond.components.fishable
   -- No fish-count replica in native DST. Never guess a remote pond's stock.
   if not (TheWorld and TheWorld.ismastersim) or not f then return nil end
   local n,m=f.fishleft,f.maxfish
   if type(n)~="number" or type(m)~="number" or n~=n or m~=m or n<0 or m<1 or n>m or m>1000 then return nil end
   local regen=type(f.fishrespawntime)=="number" and f.fishrespawntime or nil
   return math.floor(n),math.floor(m),regen
  end
  local function updatePond(pond,extra,initial)
   local n,m,regen=pondstock(pond)
   S.pondLeft,S.pondMax,S.pondRegen=n,m,regen
   if initial and not S.pondLocked then
    S.pondLocked=pond
    -- Exact starting stock is the finite ceiling; regeneration never makes
    -- a batch endless. Remote clients have only a ten-catch session cap.
    S.cap=n~=nil and math.max(0,math.min(20,n+(extra or 0))) or 10
   end
   return n
  end
  local function nearbyFish()
   local x,_,z=p.Transform:GetWorldPosition()
   return scan(x,z,5,function(v) return catches[v.prefab] end)
  end
  local function baseline()
   local seen={}
   for _,e in ipairs(nearbyFish()) do if e.GUID then seen[e.GUID]=true end end
   return seen
  end
  local function freshFish()
   if S.landedFish then return visible(S.landedFish) and S.landedFish or nil end
   for _,e in ipairs(nearbyFish()) do
    if e.GUID and not (S.beforeFish and S.beforeFish[e.GUID]) then return e end
   end
  end
  local function keepCatch(e)
   if not e or not e.GUID then return end
   local saved=p._tkFishGround or {};p._tkFishGround=saved
   for id,rec in pairs(saved) do if not rec.e:IsValid() or rec.e:HasTag("INLIMBO") or GetTime()>=rec.untiltime then saved[id]=nil end end
   saved[e.GUID]={e=e,untiltime=GetTime()+600}
  end
  local function finishCatch(e)
   keepCatch(e)
   S.caught=(S.caught or 0)+1;S.lineFails=0;S.collect=nil;S.catchConfirmed=nil;S.catchAnim=nil;S.collectEvent=nil;S.landedFish=nil;S.beforeFish=nil;S.collectScan=nil
   local stock=updatePond(S.pondLocked,0,false)
   if stock==0 then stop("Пруд пуст • "..S.caught);return end
   if S.caught>=(S.cap or 10) then stop("Лимит: "..S.caught);return end
   status("Caught "..S.caught);delay(.10)
  end
  -- Host fishingcollect is the authoritative Collect() event (fish already
  -- spawned on the ground). A guest instead uses its rod flag/animation + a
  -- fresh nearby fish GUID, not random previously dropped fish.
  local function collected(_,data)
   if R[key]~=S or not S.active or not S.pondLocked or not (S.line or S.collect) then return end
   local e=data and data.fish
   if e and e.IsValid and e:IsValid() and catches[e.prefab] then
    S.landedFish=e;S.collectEvent=true;S.catchConfirmed=true;S.collect=S.collect or GetTime()+8
   end
  end
  if p.ListenForEvent and p.RemoveEventCallback then
   p:ListenForEvent("fishingcollect",collected)
   S.unhook=function() p:RemoveEventCallback("fishingcollect",collected) end
  end
  local function fishaction(pc,target,kind)
   if not visible(target) then return false end
   if pc.GetSceneItemControllerAction then
    local l,r=pc:GetSceneItemControllerAction(target)
    local a,alt
    if l and l.action==kind and l.target==target then a=l elseif r and r.action==kind and r.target==target then a=r;alt=true end
    if a then
     if pc.ismastersim then pc:DoAction(a);return true end
     local rpc=alt and RPC.ControllerAltActionButton or RPC.ControllerActionButton
     if rpc then
      if S.mousefallback then return scene(pc,target,kind) end
      SendRPCToServer(rpc,kind.code,target,true,kind.canforce and true or nil,kind.mod_name)
      return true
     end
    end
   end
   return scene(pc,target,kind)
  end
  -- REEL is instant and is validated by the server's own action picker.
  -- The local prediction state can still be idle after a successful RPC cast;
  -- do not require the *local* picker to offer REEL.
  local function reel(pc,roditem,pond,mouse)
   if not visible(pond) or not roditem or not roditem:IsValid() then return false end
   local r=roditem.replica.fishingrod
   if not r or r:GetTarget()~=pond or r:HasCaughtFish() then return false end
   local a=ACTIONS.REEL
   local wasHooked=r:HasHookedFish()
   local function reserveReel()
    S.fishAck={world=TheWorld,hud=p.HUD,deadline=GetTime()+8,check=function()
     return not roditem:IsValid() or r:GetTarget()~=pond or r:HasCaughtFish() or (not wasHooked and r:HasHookedFish())
    end}
   end
   if pc.ismastersim then
    -- Normal instant buffered action, only while the host rod is biting/hooked.
    local fr=roditem.components.fishingrod
    if not fr or not (fr:HasHookedFish() or fr:FishIsBiting()) then return false end
    local act=BufferedAction(p,pond,a,roditem)
    local ok=act:Do()~=false;if ok then reserveReel() end;return ok
   elseif mouse and RPC.LeftClick then
    local x,y,z=pond.Transform:GetWorldPosition()
    SendRPCToServer(RPC.LeftClick,a.code,x,z,pond,true,0,nil,a.mod_name,nil,false)
   elseif RPC.ControllerActionButton then
    SendRPCToServer(RPC.ControllerActionButton,a.code,pond,true,nil,a.mod_name)
   elseif RPC.LeftClick then
    local x,y,z=pond.Transform:GetWorldPosition()
    SendRPCToServer(RPC.LeftClick,a.code,x,z,pond,true,0,nil,a.mod_name,nil,false)
   else return false end
   reserveReel();return true
  end
  local function trace(m)
   status(m)
  end
  local function anim(n)
   return p.AnimState and p.AnimState.IsCurrentAnimation and p.AnimState:IsCurrentAnimation(n)
  end
  step=function(pc,i)
   local h=hands(i)
   local rod=h and h.replica.fishingrod
   local target=rod and rod:GetTarget()
   local now=GetTime()
   -- A live line takes precedence over idle/locomotor checks and slow cast waits.
   if S.manualFishMove then
    -- Do not resume a cast after joystick movement simply because the old
    -- line target is still replicated. Preserve a confirmed catch on ground.
    if S.collectEvent and S.landedFish then finishCatch(S.landedFish) end
    stop("Ручное управление • рыбалка остановлена");return
   end
   if target and target:IsValid() then
    S.manualInterrupted=nil
    if farm() or p:HasTag("attack") then status("Paused: farm/attack");return end
    if S.pondLocked and S.pondLocked~=target then stop("Пруд изменился");return end
    if not ponds[target.prefab] then stop("Нужен обычный пруд");return end
    S.pond=target
    if not S.pondLocked then
     updatePond(target,(rod:HasHookedFish() or rod:HasCaughtFish()) and 1 or 0,true)
     S.beforeFish=baseline()
    else updatePond(target,0,false) end
    if S.phase=="cast" or not S.line then
     S.phase=nil;S.line=now;S.castdeadline=nil;S.castfails=0
     S.wait=nil;S.next=0;S.hooksent=nil;S.reelsent=nil;S.catchdeadline=nil;S.bitedeadline=nil
     trace("Line confirmed")
    end
    if rod:HasCaughtFish() then
     S.catchConfirmed=true
     if not S.collect then S.collect=now+12;trace("Fish landed") end
     if now>=S.collect then stop("Улов не подтверждён • проверь удочку");return end
     S.phase="landed";return
    end
    if rod:HasHookedFish() then
     if S.phase~="reel" then
      S.phase="reel";S.reelsent=nil;S.reelretry=nil;S.hooksent=nil;S.reelstarted=now
      trace("Hook confirmed")
     end
     if now-(S.reelstarted or S.reelsent or now)>8 then stop("Подтягивание не подтверждено");return end
     if not S.reelsent then
      if reel(pc,h,target,S.reelmouse) then S.reelsent=now;trace("Reel sent")
      else status("Reel RPC unavailable");delay(.25) end
     elseif now-S.reelsent>.8 and not S.reelretry then
      if reel(pc,h,target,not S.reelmouse) then S.reelretry=true;trace("Reel retry") end
     end
     return
    end
    if S.phase=="reel" or S.phase=="landed" then
     S.catchdeadline=S.catchdeadline or now+12
     if now>=S.catchdeadline then stop("Улов не подтверждён • проверь удочку");return end
     if anim("fish_catch") then S.catchAnim=true;S.collect=S.collect or now+12;S.phase="landed";status("Catch animation")
     else status("Waiting catch ACK") end
     return
    end
    local nibble=p:HasTag("nibble") or (p.sg and p.sg:HasStateTag("nibble"))
    -- A network animation is a fallback for clients with a delayed entity tag.
    local biteanim=anim("bite_light_pre") or anim("bite_light_loop")
    if nibble or biteanim then
     S.bitedeadline=S.bitedeadline or now+5
     if now>=S.bitedeadline then stop("Подсечка не подтверждена");return end
     if not S.hooksent then
      S.bites=(S.bites or 0)+1
      if reel(pc,h,target,S.hookmouse) then
       S.hooksent=now;S.phase="hook"
       trace("Hook sent #"..S.bites..(S.hookmouse and " mouse" or " controller"))
      else status("Hook RPC unavailable");delay(.25) end
     elseif now-S.hooksent>.6 then status("Waiting hook ACK") end
     return
    end
    S.bitedeadline=nil
    if S.hooksent then
     -- Do not resend a hook after the bite ends: REEL would cancel the line.
     S.hooksent=nil;S.hookmouse=not S.hookmouse;S.phase=nil
     S.missed=(S.missed or 0)+1;trace("Missed bite "..S.missed)
    end
    local elapsed=math.floor(now-(S.line or now))
    -- WaitForFish does not schedule a nibble when stock is zero; fishable tag
    -- remains present. Host knows exact depletion; guest stops after a bounded
    -- no-bite wait without claiming an empty pond or cancelling/shooting RPCs.
    if S.pondLeft==0 and not rod:HasHookedFish() then stop("Пруд пуст • "..(S.caught or 0));return end
    -- Vanilla fishingrod prefab overrides component default to 4–40s.
    -- Read host-specific native override if present, otherwise allow the
    -- vanilla 40s plus twelve seconds of replication/action grace.
    local fr=h and h.components and h.components.fishingrod
    local maxwait=fr and fr.maxwaittime
    local timeout=(TheWorld.ismastersim and type(maxwait)=="number" and maxwait>=4 and maxwait<=120) and (maxwait+12) or 52
    if elapsed>=timeout then stop("Нет клёва • стоп");return end
    status("Waiting bite "..elapsed.."s")
    return
   end
   -- The line can vanish after a successful catch or a manual cancellation.
   if S.manualInterrupted and not S.collectEvent and not S.catchConfirmed and not S.catchAnim and not anim("fish_catch") then
    stop("Ручное управление • рыбалка остановлена");return
   end
   S.manualInterrupted=nil
   if S.line then
    if anim("fish_catch") then S.catchAnim=true end
    if S.phase=="reel" or S.phase=="landed" or S.catchConfirmed or S.catchAnim or S.collectEvent then
     S.collect=S.collect or now+12
    else
     S.lineFails=(S.lineFails or 0)+1
     if S.phase=="hook" then S.hookmouse=not S.hookmouse;S.missed=(S.missed or 0)+1;trace("Hook not confirmed; switching route") end
     if S.lineFails>=3 then stop("Леска сорвалась • стоп");return end
    end
    S.line=nil;S.hooksent=nil;S.reelsent=nil;S.phase=nil
   end
   if S.castdeadline then
    if now<S.castdeadline then status("Waiting cast ACK");return end
    S.castdeadline=nil;S.phase=nil
    if not S.mousefallback then S.mousefallback=true;trace("Retry cast: mouse")
    else stop("Cast not confirmed");return end
   end
   if S.collect and S.collectEvent then finishCatch(S.landedFish);return end
   if S.collect and now>=S.collect+3 then stop("Catch missing; check ground");return end
   if farm() or combat() then status("Paused: farm/combat");return end
   if not idle(pc) then status("Waiting for idle");return end
   local x,y,z=p.Transform:GetWorldPosition()
   if S.collect then
    if not S.collectScan or now>=S.collectScan then
     S.collectScan=now+.2
     local e=freshFish()
     if S.collectEvent or ((S.catchConfirmed or S.catchAnim) and e) then
      finishCatch(e or S.landedFish);return
     end
    end
    if now<S.collect then status("Looking for catch");return end
    stop("Catch missing; check ground");return
   end
   if (S.caught or 0)>=(S.cap or 10) then stop("Лимит: "..(S.caught or 0));return end
   if night() then status("Paused at night");return end
   if not rod then
    local e=find(i,function(v) return v.prefab=="fishingrod" end)
    if not e then stop("Need pond fishing rod");return end
    equip(i,e);return
   end
   if S.pondLocked then
    S.pond=S.pondLocked
    if not visible(S.pond) or not S.pond:HasTag("fishable") or p:GetDistanceSqToInst(S.pond)>36 then stop("Пруд недоступен");return end
   else
    S.pond=scan(x,z,5,function(v) return ponds[v.prefab] and v:HasTag("fishable") end)[1]
   end
   local pond=S.pond
   if not visible(pond) then stop("Stand beside fishable pond");return end
   local stock=updatePond(pond,0,true)
   if stock==0 then stop("Пруд пуст • "..(S.caught or 0));return end
   if (S.caught or 0)>=(S.cap or 10) then stop("Лимит: "..(S.caught or 0));return end
   S.beforeFish=baseline();S.catchConfirmed=nil;S.catchAnim=nil;S.collectEvent=nil;S.landedFish=nil
   if fishaction(pc,pond,ACTIONS.FISH) then
    S.fail=0;S.phase="cast";S.castdeadline=now+8
    S.fishAck={world=TheWorld,hud=p.HUD,deadline=now+8,check=function() return not h:IsValid() or rod:GetTarget()==pond end}
    trace(S.mousefallback and "Cast: mouse" or "Cast: controller")
   else
    S.fail=(S.fail or 0)+1;delay(.75)
    if S.fail>=4 then stop("Cast action not available") end
   end
  end
 elseif key=="forest" then
  local function tree(e)
   local n=e.prefab or ""
   return (n:match("^evergreen") or n:match("^deciduoustree") or n:match("^twiggy") or n:match("^moon_tree") or n:match("^palmtree") or n:match("^marsh_tree") or e:HasTag("tree"))
    and not e:HasTag("leif") and not e:HasTag("monster") and not e:HasTag("burnt")
  end
  local function kind(e)
   if not visible(e) or not tree(e) then return nil end
   if e:HasTag("stump") and e:HasTag("DIG_workable") then return ACTIONS.DIG,"DIG_tool" end
   if not e:HasTag("stump") and e:HasTag("CHOP_workable") then return ACTIONS.CHOP,"CHOP_tool" end
  end
  step=function(pc,i)
   if active("fishing") or farm() or combat() then status("Paused: other action");return end
   if not idle(pc) then status("Working");return end
   if night() then status("Paused at night");return end
   local x,y,z=p.Transform:GetWorldPosition()
   if not S.x then S.x,S.z=x,z;S.skip={};S.cleared=0 end
   if (x-S.x)^2+(z-S.z)^2>100 then stop("Left work area");return end
   local e=S.target
   if e and not e:IsValid() then S.cleared=S.cleared+1;S.target=nil;e=nil end
   if e and not kind(e) then S.skip[e.GUID]=true;S.target=nil;e=nil end
   if not e then
    e=scan(S.x,S.z,6,function(v) return kind(v) and not S.skip[v.GUID] end)[1]
    if not e then stop("Done: "..S.cleared.." cleared");return end
    S.target=e;S.hits=0;S.fails=0;S.lastkind=nil
   end
   local a,tag=kind(e)
   if a~=S.lastkind then S.hits=0;S.fails=0;S.lastkind=a end
   local h=hands(i)
   if not h or not h:HasTag(tag) then
    local tool=find(i,function(v) return v:HasTag(tag) end)
    if not tool then stop(a==ACTIONS.DIG and "Need shovel" or "Need axe");return end
    equip(i,tool);return
   end
   if S.hits>=45 or S.fails>=4 then S.skip[e.GUID]=true;S.target=nil;status("Skipped blocked tree");return end
   if actionbutton(pc,e,a) or scene(pc,e,a) then
    S.hits=S.hits+1;S.fails=0;delay(.8)
    status(a==ACTIONS.DIG and "Digging stump" or "Chopping tree")
    if a==ACTIONS.DIG then waitfor("Dig",function() return not e:IsValid() or not e:HasTag("DIG_workable") end,nil,9) end
   else S.fails=S.fails+1;delay(.6) end
  end
 elseif key=="heal" then
  -- Conservative food whitelist. Recipe values from the game, not a server query.
  local food={potato_cooked=TUNING.HEALING_MED,tomato_cooked=TUNING.HEALING_MED}
  local allow={dragonpie=true,perogies=true,fishsticks=true,waffles=true,trailmix=true,mashedpotatoes=true,honeyham=true,honeynuggets=true,butterflymuffin=true,fruitmedley=true,asparagussoup=true,fishtacos=true,frogglebunwich=true}
  for _,recipes in pairs(require("cooking").recipes or {}) do
   for n,r in pairs(recipes) do if allow[n] and type(r.health)=="number" and r.health>0 then food[n]=r.health end end
  end
  local function fresh(e)
   local a=e.components and e.components.perishable
   if a then return a:GetPercent()>.52 end
   if e:HasTag("spoiled") or e:HasTag("stale") then return false end
   if e:HasTag("fresh") then return true end
   local c=e.replica.inventoryitem and e.replica.inventoryitem.classified
   if not c or not c.perish then return false end
   local n=c.perish:value();return n==63 or n/62>.52
  end
  step=function(pc,i)
   if p.prefab=="wormwood" or p.prefab=="warly" then stop("Special healing/diet");return end
   local hp=p.replica.health;if not hp or hp:IsDead() then return end
   local cur,max=hp:GetCurrent(),hp:MaxWithPenalty()
   if max<=0 then return end
   local profile=tonumber(rawget(_G,"MQ18_HEAL_PROFILE")) or 2
   local low,high=.35,.70
   if profile==1 then low,high=.25,.60 elseif profile==3 then low,high=.50,.85 end
   if S.healprofile~=profile then S.healing=false;S.healprofile=profile end
   if cur/max<=low then S.healing=true elseif cur/max>=high then S.healing=false end
   if not S.healing then status("HP "..math.floor(cur).."/"..math.floor(max).." (>"..math.floor(low*100+.5).."%)");return end
   -- Healthy players need no locomotor/rod or inventory-action queries.
   if not idle(pc) or farm() then status("Waiting for idle");return end
   local h=hands(i);local rod=h and h.replica.fishingrod
   if rod and rod:GetTarget() then return end
   local picker=p.components.playeractionpicker
   local best,score,method
   each(i,function(e)
    local v=food[e.prefab]
    if not v or not fresh(e) then return end
    if e.components and e.components.edible then v=e.components.edible:GetHealth(p) end
    if v<=0 then return end
    local offered=picker and picker.GetInventoryActions and picker:GetInventoryActions(e) or {}
    local a;for _,action in ipairs(offered or {}) do if action.action==ACTIONS.EAT then a=action;break end end;local m
    if a and a.action==ACTIONS.EAT then m="tile"
    else local b=pc.GetItemSelfAction and pc:GetItemSelfAction(e);if b and b.action==ACTIONS.EAT then m="self" end end
    if not m then return end
    local missing=max-cur
    local val=math.min(missing,v)-math.max(0,v-missing)
    if not score or val>score then best,score,method=e,val,m end
   end)
   if not best then status("No fresh healing food");return end
   local a=ACTIONS.EAT;local n=best.prefab;local before=total(i,n)
   if method=="tile" then
    i:UseItemFromInvTile(best)
   elseif method=="self" then
    i:ControllerUseItemOnSelfFromInvTile(best)
   else stop("Eat action unavailable");return end
   waitfor("Eat "..n,function() return total(i,n)<before end,function() status("HP "..math.floor(hp:GetCurrent()).."/"..math.floor(max)) end,7)
   status("Eating "..n)
  end
 end
 scheduleTask=function()
 if S.task then S.task:Cancel() end
 local token={};S.taskToken=token
 S.task=p:DoPeriodicTask(key=="fishing" and .033 or (key=="speed" and .08 or .10),function()
  local ok,err=pcall(function()
   if S.taskToken~=token or not S.active then return end
   if ThePlayer~=p or TheWorld~=world or p.HUD~=hud or not valid() then
    S.active=false;S.taskToken=nil;if S.task then S.task:Cancel() end;return
   end
   local now=GetTime()
   pcall(drawCondition)
   local manual=key~="speed" and physicalbusy(p)
   local locked=actionLocked(p,key)
   local blocked=manual or locked or reserved(p) or groundbusy(p) or externalcontainer(p) or (p._tkQuickCraft and (p._tkQuickCraft.open or p._tkQuickCraft.pending)) or warehousebusy(p) or p._mqpause or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) or p:HasTag("playerghost") or TheFrontEnd:GetActiveScreen()~=p.HUD or rawget(_G,"MW_BP_SCREEN") or (p._mq7 and p._mq7.farmoptions) or modal(p)
   if blocked then
    if key=="fishing" and manual and (S.line or S.castdeadline) then
     S.manualInterrupted=true
     if manualmovement(p) then S.manualFishMove=true end
    end
    S.pausedat=S.pausedat or now
    status(manual and "Ручное управление" or locked and "Жду подтверждение действия" or warehousebusy(p) and "Склад" or p._mqpause and "Пауза" or "Close menu");return
   elseif S.pausedat then
    local dt=math.max(0,now-S.pausedat);S.pausedat=nil
    if S.equipwait then S.equipwait.deadline=S.equipwait.deadline+dt end
    if S.wait then S.wait.untiltime=S.wait.untiltime+dt end
    -- Cast ACK is not a bite timer. Manual input can cancel a cast, so allow
    -- normal replication grace on resume; real bite/reel deadlines stay real.
    if key=="fishing" and S.castdeadline then S.castdeadline=S.castdeadline+dt end
    -- Fishing deadlines are not extended: bites occur in real game time.
    S.next=now+.15
   end
   if now<S.next then return end
   local pc=p.components.playercontroller;local i=inventory()
   if not pc or not i then status("No controller");return end
   local line=false
   if key=="fishing" then local h=hands(i);local r=h and h.replica.fishingrod;line=r and r:GetTarget()~=nil end
   if not pc:IsEnabled() and not line then status("Controls disabled");return end
   if pc.placer or pc.deployplacer then status("Cancel placement");return end
   if i:GetActiveItem() then status("Put cursor item away");return end
   if i.classified and i.classified.IsBusy and i.classified:IsBusy() then status("Waiting for idle");return end
   if i:IsHeavyLifting() then status("Carrying heavy item");return end
   if S.equipwait then
    local q=S.equipwait
    if hands(i)==q.item then S.equipwait=nil;delay(.05)
    elseif GetTime()>=q.deadline then S.equipwait=nil;stop("Equip not confirmed")
    else status("Waiting for equip") end
    return
   end
   if p.replica.rider and p.replica.rider:IsRiding() then status("Mounted");return end
   if S.wait then
    local w=S.wait
    if w.check() then S.wait=nil;if w.done then w.done() end;delay(key=="heal" and .15 or .05)
    elseif GetTime()>=w.untiltime then
     if key=="fishing" and w.label=="Cast" and not S.mousefallback then
      S.wait=nil;S.mousefallback=true;delay(.3);status("Retry: mouse")
     else stop(w.label.." not confirmed") end
    end
    return
   end
   if key~="heal" and not line and R.heal and R.heal.wait then return end
   -- Do not equip tools, heal or cast over a still-unconfirmed native gather.
   local gather=p._mq6 and p._mq6.gatherpending
   if key~="speed" and not line and gather and now<gather.deadline then status("Other action");return end
   step(pc,i)
  end)
  if not ok then stop("Error: see chat");local report=rawget(_G,"TK_REPORT");if report then report(key,err) else msg(tostring(err)) end end
 end,0)
 end
 start()
end

end)()
-- Toolkit 1.7.1: farm-aware gather. No remote console commands.
return function(k,on)
 if k=='speed' or k=='fishing' or k=='forest' or k=='heal' then return auto178(k,on) end
 local p=assert(ThePlayer,'Enter world first');local world,hud=TheWorld,p.HUD;local Q=p._mq6 or {};p._mq6=Q
 local Widget=require('widgets/widget');local Text=require('widgets/text');local Image=require('widgets/image')
 local function say(m)
  if m:match(" enabled$") or m:match(" off$") then return end
  print("Toolkit: "..m)
 end
 local function stop(key) if Q[key] then Q[key]:Cancel();Q[key]=nil end end
 local function valid(w) return w and w.inst and w.inst:IsValid() end
 local function clear(key)
  stop(key..'task');local w=Q[key..'root'];if valid(w) then w:Kill() end
  Q[key..'root']=nil;p['_mq4local'..key]=nil
  if key=='gather' then
   local q=Q.gatherpending;Q.gatherpending=nil;Q.gathermode=nil
   if q and q.sent then holdAck(p,"gather",q,function()
    local e=q.target;return not e:IsValid() or e:HasTag("INLIMBO") or q.action==ACTIONS.PICK and not e:HasTag("pickable")
   end)end
   if q and not q.sent and q.buffer and p.GetBufferedAction and p:GetBufferedAction()==q.buffer and p.ClearBufferedAction then pcall(p.ClearBufferedAction,p) end
  end
 end
 local function tick(key,interval,fn)
  stop(key..'task')
  local task
  task=p:DoPeriodicTask(interval,function()
   if Q[key..'task']~=task then return end
   if ThePlayer~=p or TheWorld~=world or p.HUD~=hud then stop(key..'task');return end
   local ok,e=pcall(fn);if not ok then stop(key..'task');pcall(clear,key);local report=rawget(_G,'TK_REPORT');if report then report(key,e) else say(key..': '..tostring(e)) end end
  end,0);Q[key..'task']=task
 end
 local function edit() return rawget(_G,'MW_BP_SCREEN')~=nil end
 local function show(w,v) w._mq4present=not not v;if v or edit() then w:Show() else w:Hide() end end
 local function playing() return ThePlayer==p and TheWorld==world and p.HUD==hud and TheFrontEnd:GetActiveScreen()==p.HUD and not p:HasTag('playerghost') and not edit() and not modal(p) end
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
  local w=root:AddChild(Widget('Local'..key));w:SetPosition(x,y,0);Q[key..'root']=root;tkmark(w,root)
  register(w,'_mq4local'..key);return w
 end
 local function image(w,n,x,y,s)
  local im=w:AddChild(Image('images/hud.xml','equip_slot.tex'));im:SetPosition(x,y,0);im:ScaleToSize(s+10,s+10);im:SetClickable(false);tktint(w,im,1,1,1,.55,'panel')
  local bind=rawget(_G,"MQ4_ICON_BIND")
  if bind then return bind(w,n,x,y,s) end
  local t=w:AddChild(Text(NUMBERFONT,15,"ICON"));t:SetPosition(x,y,0);t:SetClickable(false)
  return function(v) t:SetString(v and v:sub(1,4):upper() or "") end
 end
 local function label(w,x,y,size,txt)
  local t=w:AddChild(Text(CHATFONT or UIFONT or NUMBERFONT,math.max(25,size),txt));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(.97,.91,.77,1);return t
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
  local w=panel(k,-410,-207);w:SetClickable(false);w._tkVisualSize={144,54}
  local set=image(w,'lantern',-47,0,34)
  compacttext(w,Text,'Свет',25,12,17,92,{.85,.78,.64,1})
  local t=compacttext(w,Text,'~ --:--',25,-10,23,96)
  local fuelbg=compactbox(w,Image,-47,-24,36,3,.22,.16,.09,.75)
  local fuelbar=compactbox(w,Image,-47,-24,36,3,.84,.72,.36,.95)
  local keys={lantern='LANTERN_LIGHTTIME',torch='TORCH_FUEL',minerhat='MINERHAT_LIGHTTIME'}
  local previous,lastText,lastWidth,lastLow
  tick(k,.5,function()
   local inv=inventory();local exact=p._mq4 and p._mq4.fire
   if exact and exact._mq4present then show(w,false);return end
   local i=inv and inv:GetEquippedItem(EQUIPSLOTS.HANDS)
   if not i or not keys[i.prefab] then i=inv and inv:GetEquippedItem(EQUIPSLOTS.HEAD) end
   local n=i and keys[i.prefab];local f=n and pct(i);local base=n and TUNING[n]
   if n and f==nil then local value=itemcondition(i);f=value and value/100 end
   if f==nil or type(base)~="number" or base<=0 then show(w,false);return end
   if previous~=i.prefab then previous=i.prefab;set(previous) end
   local text='~ '..fmt(f*base)
   if text~=lastText then lastText=text;t:SetString(text) end
   local width=math.max(1,36*f)
   if width~=lastWidth then lastWidth=width;fuelbar:ScaleToSize(width,3);fuelbar:SetPosition(-65+width/2,-24,0) end
   local low=f<=.15
   if low~=lastLow then
    lastLow=low
    if low then t:SetColour(1,.38,.28,1);tktint(w,fuelbar,1,.43,.29,.95,'panel')
    else t:SetColour(.97,.91,.77,1);tktint(w,fuelbar,.84,.72,.36,.95,'panel') end
   end
   show(w,true)
  end)
 elseif k=='day' then
  -- One text line; no circle or item artwork. Read exact native time to the
  -- next *nonzero* phase rather than assuming all configured segments exist.
  local w=panel(k,-410,-121);w:SetClickable(false);w._tkVisualSize={182,34};w._tkWidth=182;w._tkHeight=34
  local t=compacttext(w,Text,'До фазы —',0,0,24,176,{1,.96,.83,1})
  local phases={"day","dusk","night"};local labels={day="До дня",dusk="До сумерек",night="До ночи"}
  local function num(v)return type(v)=="number" and v==v and math.abs(v)<math.huge end
  local function segments(clock)
   local values
   if TheWorld.ismastersim and type(clock.OnSave)=="function" then
    local ok,q=pcall(clock.OnSave,clock);if ok and type(q)=="table" and type(q.segs)=="table" then values=q.segs end
   end
   -- On guests the native clock's _segs netvars are already replicated for
   -- its own native GetTimeUntilPhase. Only read them if the API is present.
   local d=rawget(_G,"debug")
   if not values and d and type(d.getupvalue)=="function" then
    for j=1,32 do
     local ok,k,net=pcall(d.getupvalue,clock.GetTimeUntilPhase,j)
     if not ok or k==nil then break end
     if k=="_segs" and type(net)=="table" then
      local v={};for i,name in ipairs(phases) do
       local raw=net[i];local t=type(raw)
       if t=="table" or t=="userdata" then
        local got,fn=pcall(function()return raw.value end)
        if got and type(fn)=="function" then local yes,n=pcall(fn,raw);if yes then v[name]=n end end
       end
      end
      values=v;break
     end
    end
   end
   if not values then return nil end
   local sum=0;for _,pname in ipairs(phases) do local n=values[pname];if not num(n) or n<0 or n%1~=0 or n>16 then return nil end;sum=sum+n end
   return sum==16 and values or nil
  end
  local function target(clock,phase)
   local idx;for i,name in ipairs(phases) do if name==phase then idx=i;break end end
   if not idx then return nil end
   local first,second=phases[idx%3+1],phases[(idx+1)%3+1]
   local segs=segments(clock)
   if segs then
    if segs[first]>0 then local ok,v=pcall(clock.GetTimeUntilPhase,clock,first);if ok and num(v) and v>=0 then return first,v end
    elseif segs[second]>0 then local ok,v=pcall(clock.GetTimeUntilPhase,clock,second);if ok and num(v) and v>=0 then return second,v end end
    return nil -- permanent phase / unavailable data
   end
   -- Native API returns remaining current phase for first target and adds
   -- first phase duration for the second. Distinct times prove first exists;
   -- equality cannot distinguish no next phase from a zero-length phase.
   local a,ta=pcall(clock.GetTimeUntilPhase,clock,first)
   local b,tb=pcall(clock.GetTimeUntilPhase,clock,second)
   if a and b and num(ta) and num(tb) and ta>=0 and tb>ta+.001 then return first,ta end
  end
  local last
  tick(k,.5,function()
   if TheWorld:HasTag('cave') then show(w,false);return end
   local phase=TheWorld.state and TheWorld.state.phase
   local clock=(TheWorld.net and TheWorld.net.components and TheWorld.net.components.clock) or (TheWorld.components and TheWorld.components.clock)
   if not clock or type(clock.GetTimeUntilPhase)~="function" then show(w,false);return end
   local nextphase,seconds=target(clock,phase)
   local text=nextphase and (labels[nextphase].." "..fmt(seconds)) or "До фазы —"
   if text~=last then last=text;t:SetString(text) end
   show(w,true)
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
  local rank={armorruins=90,ruinshat=90,armor_lunarplant=80,lunarplanthat=80,armor_voidcloth=80,voidclothhat=80,armormarble=95,footballhat=80,armorwood=80,wathgrithrhat=80,wathgrithr_improvedhat=80,armordragonfly=70,armorgrass=60,armorslurper=60,armordreadstone=90,dreadstonehat=90,slurtlehat=90,armorsnurtleshell=60,armorwagpunk=85,wagpunkhat=85,scraphat=85,cookiecutterhat=70,armor_bramble=80}
  -- Never replace a worn hat, backpack, light or armour. Only fill empty slots.
  local last=-10;local pending;local rejected={};local gap=2
  tick(k,.10,function()
   if not playing() or actionLocked(p,"armor") or reserved(p) or groundbusy(p) or externalcontainer(p) or (p._tkQuickCraft and (p._tkQuickCraft.open or p._tkQuickCraft.pending)) or p._mqpause or warehousebusy(p) or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) then return end
   local combat=p.replica.combat
   if not combat then return end
   local target=combat:GetTarget()
   if not pending and (not target or not target:IsValid()) then return end
   local inv=inventory();local pc=p.components and p.components.playercontroller
   if not inv or not pc or not pc:IsEnabled() or pc.placer or pc.deployplacer or inv:GetActiveItem() or inv:IsHeavyLifting() then return end
   if inv.classified and inv.classified.IsBusy and inv.classified:IsBusy() then return end
   if p.replica.rider and p.replica.rider:IsRiding() then return end
   if pending then
    if inv:GetEquippedItem(pending.slot) then
     if inv:GetEquippedItem(pending.slot)==pending.item then gap=.35 end
     pending=nil
    elseif GetTime()>=pending.deadline then rejected[pending.item.GUID]=GetTime()+10;pending=nil
    else return end
   end
   if GetTime()-last<gap then return end
   local attacking=p:HasTag('attack') or (p.sg and p.sg:HasStateTag('attack'))
   if not target or not target:IsValid() then return end
   local foe=target.replica and target.replica.combat
   local imminent=foe and foe.GetTarget and foe:GetTarget()==p and p:GetDistanceSqToInst(target)<64
   if not attacking and not imminent then return end
   local headFree=not inv:GetEquippedItem(EQUIPSLOTS.HEAD)
   local bodyFree=not inv:GetEquippedItem(EQUIPSLOTS.BODY)
   if not headFree and not bodyFree then return end
   local best,score
   items(inv,function(i)
    local r=rank[i.prefab];local e=i.replica and i.replica.equippable
    local left=pct(i) or 1
    if r and e and (not rejected[i.GUID] or GetTime()>=rejected[i.GUID]) and (not e.IsRestricted or not e:IsRestricted(p)) and left>.05 then
     local slot=e:EquipSlot();local value=r*10+left*100
     if ((slot==EQUIPSLOTS.HEAD and headFree) or (slot==EQUIPSLOTS.BODY and bodyFree)) and (not score or value>score) then best,score=i,value end
    end
   end)
   if best and equipowned(p,best) then last=GetTime();gap=2;pending={item=best,slot=best.replica.equippable:EquipSlot(),deadline=last+4};reserveEquip(p,"armor",best,pending.slot,4) end
  end)
 elseif k=='rarity' then
  local rare={thulecite=true,thulecite_pieces=true,purplegem=true,bluegem=true,redgem=true,orangegem=true,yellowgem=true,greengem=true,opalpreciousgem=true,gears=true,moonglass=true,purebrilliance=true,dreadstone=true,horrorfuel=true,nightmarefuel=true,dragon_scales=true,shroom_skin=true,bearger_fur=true,deerclops_eyeball=true,malbatross_beak=true,mandrake=true,livinglog=true,royal_jelly=true}
  local epic={opalpreciousgem=true,dragon_scales=true,shroom_skin=true,bearger_fur=true,deerclops_eyeball=true,malbatross_beak=true,mandrake=true,royal_jelly=true,purebrilliance=true,dreadstone=true}
  Q.raritymarks=setmetatable({},{__mode='k'})
  tick(k,1,function()
   if not playing() then return end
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
    elseif w.name=='ItemTile' then
     local m=Q.raritymarks[w];if valid(m) then m:Hide() end
     return
    end
    for c in pairs(w.children or {}) do if type(c)=='table' then visit(c,d+1) end end
   end
   visit(p.HUD.controls or p.HUD,0)
  end)
 elseif k=='gather' then
  local w=panel(k,-410,-385);local IB=require('widgets/imagebutton')
  local bind=rawget(_G,'MQ4_ICON_BIND')
  local plant=tkbutton(w,IB,54,54,"slot");plant:SetPosition(-29,4,0);tkchild(w,plant);tktint(w,plant.image,.90,.78,.58,.9,'button')
  local stuff=tkbutton(w,IB,54,54,"slot");stuff:SetPosition(29,4,0);tkchild(w,stuff);tktint(w,stuff.image,.90,.78,.58,.9,'button')
  if bind then bind(plant,'cutgrass',0,4,34,'PLANT');bind(stuff,'backpack',0,4,34,'PICK')
  else compacttext(plant,Text,'РАСТ',0,4,13,45);compacttext(stuff,Text,'ВЕЩИ',0,4,13,45) end
  compacttext(plant,Text,'РАСТ.',0,-18,12,48);compacttext(stuff,Text,'ВЕЩИ',0,-18,12,48)
  local pl=compactbox(w,Image,-29,-24,36,3,.67,.61,.51,.85)
  local il=compactbox(w,Image,29,-24,36,3,.67,.61,.51,.85)
  local t=compacttext(w,Text,'Выкл',0,-40,17,112,{.67,.61,.51,1})
  w._tkVisualSize={115,83};w._tkInteractiveSlot=plant
  local mode=0;Q.gathermode=0;local lasttarget,lasttime;local nextscan=0
  local modes={'Выкл','Вещи','Растения','Всё'};local attempts={}
  local function bit(n) return math.floor(mode/n)%2==1 end
  local function cancelGather(q)
   if q and not q.sent and Q.gatherpending==q then
    Q.gatherpending=nil
    if q.buffer and p.GetBufferedAction and p:GetBufferedAction()==q.buffer and p.ClearBufferedAction then pcall(p.ClearBufferedAction,p) end
   end
  end
  local function modeAllows(a)
   return a==ACTIONS.PICK and bit(2) or a==ACTIONS.PICKUP and bit(1)
  end
  local function toggle(n)
   if edit() or not playing() then return end
   if bit(n) then mode=mode-n else mode=mode+n end;Q.gathermode=mode
   if Q.gatherpending and not modeAllows(Q.gatherpending.action) then cancelGather(Q.gatherpending) end
   nextscan=0;t:SetString(modes[mode+1])
   t:SetColour(mode>0 and .61 or .67,mode>0 and .88 or .61,mode>0 and .57 or .51,1)
   tktint(w,pl,bit(2) and .55 or .67,bit(2) and .80 or .61,bit(2) and .46 or .51,.95,'panel')
   tktint(w,il,bit(1) and .55 or .67,bit(1) and .80 or .61,bit(1) and .46 or .51,.95,'panel')
  end
  plant:SetOnClick(function() toggle(2) end);stuff:SetOnClick(function() toggle(1) end);show(w,true)
  -- Explicit safe plant-only mode. Farm crops belong to the separate farm
  -- module; never automatically pick dangerous/rare plants, stumps or shrooms
  -- with side effects merely because an entity offers PICK.
  local plants={grass=true,sapling=true,berrybush=true,berrybush2=true,berrybush_juicy=true,reeds=true,lichen=true,cave_fern=true,cave_banana_tree=true,rock_avocado_bush=true,bananabush=true,monkeytail=true}
  local function protected(e)
   -- Raw pond fish must remain on the ground even after catch protection expires.
   -- Only the player or explicitly requested ground-catalogue pickup can collect them.
   if e.prefab=="pondfish" or e.prefab=="pondeel" or e.prefab=="fish" or e.prefab=="eel" then return true end
   local saved=p._tkFishGround;local q=saved and saved[e.GUID]
   if not q then return false end
   if GetTime()>=q.untiltime or not q.e:IsValid() or q.e:HasTag("INLIMBO") then saved[e.GUID]=nil;return false end
   return true
  end
  -- Inventory:IsFull() only checks pockets, not usable space in the backpack
  -- or existing compatible stacks. Only make an exception for an actual
  -- ground item whose entire stack can fit (never speculate on a plant yield).
  local function groundRoom(inv,e)
   local co=p.components and p.components.inventory
   local stack=e.replica and e.replica.stackable
   local need=stack and stack.StackSize and stack:StackSize() or 1
   if type(need)~="number" or need<1 then return false end
   if TheWorld.ismastersim and co and co.CanAcceptCount then
    local ok,n=pcall(co.CanAcceptCount,co,e,need)
    if ok and type(n)=="number" then return n>=need end
   end
   local function room(c)
    if not c or not c.GetNumSlots or not c.GetItemInSlot or not c.CanTakeItemInSlot then return 0 end
    if c.IsReadOnlyContainer and c:IsReadOnlyContainer() then return 0 end
    local max=stack and ((stack.OriginalMaxSize and stack:OriginalMaxSize()) or (stack.MaxSize and stack:MaxSize())) or 1
    local accepts=not c.AcceptsStacks or c:AcceptsStacks()
    local total=0
    for j=1,c:GetNumSlots() do
     local item=c:GetItemInSlot(j)
     if c:CanTakeItemInSlot(e,j) then
      if not item then total=total+(accepts and max or 1)
      elseif stack and accepts and item:IsValid() and item.prefab==e.prefab and item.skinname==e.skinname then
       local st=item.replica and item.replica.stackable
       if st and st.MaxSize and st.StackSize then total=total+math.max(0,st:MaxSize()-st:StackSize()) end
      end
     end
    end
    return total
   end
   local capacity=room(inv)
   local ii=e.replica and e.replica.inventoryitem
   if ii and ii.CanOnlyGoInPocket and ii:CanOnlyGoInPocket() then return capacity>=need end
   return capacity+room(inv:GetOverflowContainer())>=need
  end
  local function gatherBlocked()
   local farm=p._mq7;local a=p._mq178r
   return actionLocked(p,"gather") or reserved(p) or groundbusy(p) or physicalbusy(p) or not playing() or externalcontainer(p) or
    (p._tkQuickCraft and (p._tkQuickCraft.open or p._tkQuickCraft.pending)) or warehousebusy(p) or p._mqpause or
    (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) or
    (farm and (farm.tilling or farm.farmoptions or (farm.farmmode or 0)>0)) or
    (a and ((a.fishing and a.fishing.active) or (a.forest and a.forest.active) or (a.heal and a.heal.active and a.heal.wait)))
  end
  tick(k,.10,function()
   -- Expire the in-flight reservation even if another automation preempted us.
   -- Otherwise speed never regains control after a manual interruption.
   local old=Q.gatherpending
   if old then
    local e=old.target
    local complete=not e:IsValid() or e:HasTag("INLIMBO") or (old.action==ACTIONS.PICK and not e:HasTag("pickable"))
    if complete then Q.gatherpending=nil
    elseif GetTime()>=old.deadline then attempts[e.GUID]=GetTime()+5;Q.gatherpending=nil end
   end
   if mode==0 or gatherBlocked() then
    cancelGather(Q.gatherpending);return
   end
   local inv=inventory();local pc=p.components.playercontroller
   local waiting=Q.gatherpending
   if waiting then return end -- nil picker is not ACK (native 0.5s repeat cooldown)
   -- Native walking is not always manual walking. Wait until it is actually
   -- finished; manualbusy already gives joystick input its own grace period.
   if pc and (pc.directwalking or pc.dragwalking or p:HasTag("moving") or (p.sg and p.sg:HasStateTag("moving"))) then return end
   if not inv or not pc or not pc:IsEnabled() or pc.placer or pc.deployplacer or pc:IsBusy() or pc:IsDoingOrWorking() or pc.directwalking or pc.dragwalking or p:HasTag('moving') or inv:GetActiveItem() or inv:IsHeavyLifting() or p:GetBufferedAction() then return end
   if p.replica.rider and p.replica.rider:IsRiding() then return end
   if inv.classified and inv.classified.IsBusy and inv.classified:IsBusy() then return end
   local act=p:GetBufferedAction()
   if p:HasTag('attack') or (p.sg and p.sg:HasStateTag('attack')) or (act and act.action==ACTIONS.ATTACK) then return end
   local c=p.replica.combat;local e=c and c:GetTarget()
   if e and e:IsValid() and p:GetDistanceSqToInst(e)<=36 and e.replica and e.replica.combat and e.replica.combat:GetTarget()==p then return end
   if GetTime()<nextscan then return end
   -- Native RPC ActionButton reports a .5s local repeat cooldown. Skip scans
   -- during it instead of treating a nil picker as an empty neighborhood.
   if not pc.ismastersim and pc.remote_controls and CONTROL_ACTION and (pc.remote_controls[CONTROL_ACTION] or 0)>0 then return end
   local allowItems,allowPlants=bit(1),bit(2)
   local x,y,z=p.Transform:GetWorldPosition();local best;local candidates={}
   local full=inv:IsFull()
   if full and not allowItems then return end
   for _,e in ipairs(TheSim:FindEntities(x,y,z,6,nil,{'INLIMBO','NOCLICK','DECOR','FX','player','irreplaceable','burning','heavy'},{'_inventoryitem','pickable'})) do
    if e:IsValid() and e.entity:IsVisible() and not e:HasTag("heavy") and not e:HasTag("irreplaceable") and (not attempts[e.GUID] or GetTime()>=attempts[e.GUID]) and not (e==lasttarget and lasttime and GetTime()-lasttime<2) then
     local itemok=allowItems and e:HasTag("_inventoryitem") and not protected(e)
     local plantok=not full and allowPlants and plants[e.prefab] and e:HasTag("pickable") and not e:HasTag("farm_plant") and not e:HasTag("farm_plant_killjoy")
     if itemok or plantok then candidates[#candidates+1]={e=e,d=p:GetDistanceSqToInst(e),item=itemok,plant=plantok} end
    end
   end
   -- Ask the native action picker in distance order; do not call it for
   -- farther targets merely because FindEntities returned them first.
   table.sort(candidates,function(a,b) if a.d==b.d then return (a.e.GUID or 0)<(b.e.GUID or 0) end;return a.d<b.d end)
   for _,v in ipairs(candidates) do
    -- Full pockets: capacity is checked only as far as the nearest usable
    -- candidate, rather than rescanning the whole inventory for every item.
    local itemok=v.item and (not full or groundRoom(inv,v.e))
    if itemok or v.plant then
     local a=pc:GetActionButtonAction(v.e)
     if a and a.target==v.e and ((a.action==ACTIONS.PICKUP and itemok) or (a.action==ACTIONS.PICK and v.plant)) then best=a;break end
    end
   end
   if not best then nextscan=GetTime()+.50;return end
   lasttarget,lasttime=best.target,GetTime();nextscan=lasttime+.05;attempts[best.target.GUID]=lasttime+3
   for id,untiltime in pairs(attempts) do if untiltime<lasttime then attempts[id]=nil end end
   -- Register the owned action before native dispatch (which can invoke
   -- preview synchronously). A late callback may not send after disable,
   -- modal/container entry or manual interruption, and only sends once.
   local q={target=best.target,action=best.action,deadline=lasttime+8,buffer=best,world=TheWorld,hud=p.HUD}
   Q.gatherpending=q
   local function send()
    if q.sent or q.world~=TheWorld or q.hud~=p.HUD or Q.gatherpending~=q or p._mq6~=Q or not modeAllows(q.action) or gatherBlocked() or not q.target:IsValid() then cancelGather(q);return end
    q.sent=true;pc:RemoteActionButton(best,true)
   end
   if pc.ismastersim then
    q.sent=true
    if pc.locomotor then pc.locomotor:PushAction(best,true)
    elseif pc.DoAction then pc:DoAction(best) else Q.gatherpending=nil end
   elseif pc.locomotor==nil then
    if best.action.pre_action_cb then best.action.pre_action_cb(best) end
    send()
   elseif pc:CanLocomote() then
    best.preview_cb=send
    pc.locomotor:PreviewAction(best,true)
   else Q.gatherpending=nil end
  end)
 else error('Unknown client feature '..tostring(k)) end
 say(k..' enabled')
end
