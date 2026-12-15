-- v1.7.8 HUD rebuild; original client QoL unchanged after dispatch.
local auto178=(function()
-- QoL 1.7.8 local automation with independent HUD controls.
-- Each menu entry owns its own task; no admin or remote console calls.
return function(key,on,restoreoff)
 local p=assert(ThePlayer,"Enter world first")
 local modes={speed=true,fishing=true,heal=true,forest=true}
 assert(modes[key],"Unknown automation")
 local R=p._mq178r or {};p._mq178r=R
 local function msg(s) local log=rawget(_G,"MQ193_LOG");if log then log("Автоматика "..key,tostring(s)) else print(tostring(s)) end end
 local old=R[key]
 local widgetkey="_mq4auto_"..key
 if old then
  old.active=false
  if old.unhook then local ok,e=pcall(old.unhook);if not ok then msg(tostring(e)) end end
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
 local w=root:AddChild(W("Auto178"..key))
 local style=rawget(_G,"MQ4_THEME_CARD");if style then pcall(style,w,0,0,152,72) end;
 w:SetPosition(cfg[3],cfg[4],0);w.MW_bs=.84;w:SetScale(w.MW_bs,w.MW_bs,w.MW_bs);w._mq4present=true
 p[widgetkey]=w
 local UI=rawget(_G,"MQ69_UI");local b=UI and UI.button(w,148,68,"normal",false) or w:AddChild(IB("images/global.xml","square.tex","square.tex","square.tex"))
 b:SetPosition(0,0,0);b.scale_on_focus=false;b.move_on_click=false;if b.SetFocusScale then b:SetFocusScale(1,1,1) end
 if b.ForceImageSize then b:ForceImageSize(148,68) else b.size_x=148;b.size_y=68;b.image:ScaleToSize(148,68) end;b.image:SetTint(.16,.14,.10,.65)
 local bind=rawget(_G,"MQ4_ICON_BIND")
 if bind then bind(b,cfg[2],-47,0,40,cfg[1])
 else
  local t=b:AddChild(Text(NUMBERFONT,18,cfg[1]));t:SetPosition(-47,0,0);t:SetClickable(false)
 end
 local title=w:AddChild(Text(CHATFONT or UIFONT or NUMBERFONT,25,"ВЫКЛ"));title:SetPosition(24,0,0);title:SetClickable(false)
 local sub=w:AddChild(Text(CHATFONT or UIFONT or NUMBERFONT,19,""));sub:SetPosition(24,-14,0);sub:SetClickable(false)
 title:SetColour(.94,.94,.87,1);sub:SetColour(.88,.92,.87,1)
 local function fitLabel(t,value,width,height,size,min)
  value=tostring(value or "")
  if t.ResetRegionSize then t:ResetRegionSize() end
  t:SetSize(size);t:SetString(value)
  if t.GetRegionSize then
   local n=size;local span=t:GetRegionSize()
   while type(span)=="number" and span>width and n>min do n=n-1;t:SetSize(n);span=t:GetRegionSize() end
   if type(span)=="number" and span>width then
    for _=1,100 do
     value=value:gsub("[^\128-\191][\128-\191]*$","")
     t:SetString(value=="" and "" or value.."…");span=t:GetRegionSize()
     if value=="" or type(span)~="number" or span<=width then break end
    end
   end
  end
  if t.SetRegionSize then t:SetRegionSize(width,height);t:SetHAlign(ANCHOR_MIDDLE) end
 end
 fitLabel(title,"ВЫКЛ",88,30,25,20)
 sub:Hide()
 local function valid() return R[key]==S and w.inst and w.inst:IsValid() end
 local restore=rawget(_G,"MQ4_HUD_RESTORE")
 if restore then restore(p,widgetkey,w) else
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
   if n==widgetkey and tonumber(v) then local m=math.max(.5,math.min(2.5,tonumber(v)));w.MW_mult=m;w:SetScale(w.MW_bs*m,w.MW_bs*m,w.MW_bs*m);break end
  end
 end)
 end
 local statusru={
 ["Tap icon"]="Нажми кнопку",["Starting"]="Запуск",["OFF"]="Остановлено",["Item not equippable"]="Нельзя надеть",["Equip RPC unavailable"]="Нет действия",["Equip unavailable"]="Нет экипировки",["No weapon"]="Нет оружия",["Attack swap error"]="Ошибка смены",["Paused: work"]="Пауза: работа",["Working"]="Работа",["Other action"]="Другое действие",["Ready"]="Готово",["Keeping light"]="Сохраняю свет",["Need cane/staff"]="Нужна трость",["Paused: farm/attack"]="Пауза: бой/огород",["Line confirmed"]="Удочка заброшена",["Fish landed"]="Рыба поймана",["Hook confirmed"]="Рыба на крючке",["Reel sent"]="Подтягиваю",["Reel RPC unavailable"]="Нет действия",["Reel retry"]="Повтор подсечки",["Catch animation"]="Вылов рыбы",["Waiting catch ACK"]="Жду улов",["Hook RPC unavailable"]="Нет подсечки",["Waiting hook ACK"]="Жду подсечку",["No bite >50s"]="Долго нет клёва",["Hook not confirmed; switching route"]="Повтор подсечки",["Waiting cast ACK"]="Жду заброс",["Retry cast: mouse"]="Повтор заброса",["Cast not confirmed"]="Заброс не удался",["Paused: farm/combat"]="Пауза: бой/огород",["Waiting for idle"]="Ожидание",["Inventory full"]="Инвентарь полон",["Looking for catch"]="Ищу улов",["Catch missing; check ground"]="Улов не найден",["Paused at night"]="Пауза: ночь",["Need pond fishing rod"]="Нужна удочка",["Stand beside fishable pond"]="Подойди к пруду",["Cast: mouse"]="Заброс",["Cast: controller"]="Заброс",["Cast action not available"]="Нет заброса",["Paused: other action"]="Пауза",["Left work area"]="Вне зоны",["Need shovel"]="Нужна лопата",["Need axe"]="Нужен топор",["Skipped blocked tree"]="Дерево пропущено",["Digging stump"]="Копаю пень",["Chopping tree"]="Рублю дерево",["Special healing/diet"]="Особая диета",["No fresh healing food"]="Нет лечебной еды",["Eat action unavailable"]="Нельзя съесть",["Ghost"]="Призрак",["Close menu"]="Закрой меню",["Exit Button Placer"]="Закрой настройку",["No controller"]="Нет управления",["Controls disabled"]="Пауза",["Cancel placement"]="Отмени размещение",["Put cursor item away"]="Убери предмет",["Carrying heavy item"]="Тяжёлый предмет",["Equip not confirmed"]="Не удалось надеть",["Waiting for equip"]="Жду экипировку",["Mounted"]="Верхом",["Retry: mouse"]="Повтор действия",["Ошибка: журнал"]="Ошибка: см. чат"}
 local function displaystatus(s)
  if statusru[s] then return statusru[s] end
  local n=s:match("^Waiting bite (%d+)s$");if n then return "Клёв: "..n.." с" end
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
 local function status(s)
  if S.status==s then return end
  S.status=s;local label=displaystatus(s)
  -- The full diagnostic remains in S.status. Only show status when it matters.
  local short=({["Starting"]="Пуск",["Ready"]="Готов",["Working"]="Работа",["Paused: work"]="Пауза",["Waiting for idle"]="Пауза",["Other action"]="Пауза",["No fresh healing food"]="Нет еды",["Need cane/staff"]="Нет трости",["Need pond fishing rod"]="Нет удочки",["Stand beside fishable pond"]="К пруду",["Paused at night"]="Ночь",["Inventory full"]="Нет места",["Line confirmed"]="Заброс",["Hook confirmed"]="Крючок",["Waiting catch ACK"]="Жду улов",["Waiting hook ACK"]="Подсечка",["Waiting cast ACK"]="Заброс",["Paused: farm/attack"]="Пауза",["Paused: farm/combat"]="Пауза",["Ошибка: журнал"]="Ошибка"})[s] or label
  if s=="OFF" or s=="Tap icon" or s=="Ready" or s=="Working" then
   title:SetPosition(24,0,0);sub:Hide()
  else
   title:SetPosition(24,13,0);sub:SetPosition(24,-14,0)
   fitLabel(sub,short,88,24,19,17);sub:Show()
  end
 end
 local function setactive(v)
  S.active=v;fitLabel(title,v and "ВКЛ" or "ВЫКЛ",88,30,25,20)
  if v then title:SetColour(.70,.93,.76,1) else title:SetColour(.94,.94,.87,1) end;if UI then UI.tone(b,v and "active" or "muted") elseif v then b.image:SetTint(.17,.28,.16,.76) else b.image:SetTint(.16,.14,.10,.65) end
 end
 local schedule
 local function stop(s)
  if S.task then S.task:Cancel();S.task=nil end
  setactive(false);S.engaged=false;S.wait=nil;S.equipwait=nil;status(s or "Tap icon")
 end
 local function start()
  for n in pairs(S) do
   if n~="root" and n~="task" and n~="active" and n~="unhook" and n~="weapon" then S[n]=nil end
  end
  S.next=GetTime()+.2;setactive(true);status("Starting");if schedule then schedule() end
 end
 b:SetOnClick(function()
  local focus=rawget(_G,"MQ71_NATIVE_MENU")
  if rawget(_G,"MW_BP_SCREEN") or TheFrontEnd:GetActiveScreen()~=p.HUD or (focus and focus(p)) then return end
  local ok,err=pcall(function() if S.active then stop("OFF") else start() end end)
  if not ok then pcall(stop,"Ошибка: журнал");msg(tostring(err)) end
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
  return pc.directwalking==true or p:HasTag("moving") or (p.sg and p.sg:HasStateTag("moving")) or dx*dx+dz*dz>.012
 end
 local function idle(pc)
  return not pc:IsBusy() and not pc:IsDoingOrWorking() and not moving(pc) and not p:GetBufferedAction()
 end
 local function farm()
  local f=p._mq7;return f and (f.tilling or ((f.farmmode or 0)>0 and not f.smartidle))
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
  local v=R[k];if not v or not v.active then return false end
  if k=="fishing" then return v.engaged==true or v.line~=nil or v.castdeadline~=nil or v.collect~=nil or v.equipwait~=nil or v.wait~=nil end
  return true
 end
 local function equip(i,e)
  if not e or not e:IsValid() then return false end
  local it=e.replica and e.replica.inventoryitem;local eq=e.replica and e.replica.equippable
  if not it or not it:IsGrandOwner(p) or not eq or eq:EquipSlot()~=EQUIPSLOTS.HANDS then stop("Item not equippable");return false end
  if hands(i)==e then return true end
  local pc=p.components.playercontroller
  -- Inventory replica EquipActionItem requires a selected controller cursor item.
  -- The ordinary equip RPC accepts an owned hand-slot item directly.
  if pc.ismastersim then p.components.inventory:EquipActionItem(e)
  elseif RPC.EquipActionItem then SendRPCToServer(RPC.EquipActionItem,e)
  else stop("Equip RPC unavailable");return false end
  S.equipwait={item=e,deadline=GetTime()+4};delay(.2);status("Equip "..e.prefab);return true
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
  if pc.ismastersim then pc.locomotor:PushAction(a,true)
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
    if not picker or not picker.GetInventoryActions then status("Eat action unavailable");delay(.5);return end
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
  S.wait={label=label,check=check,done=done,untiltime=GetTime()+(seconds or 6)}
  delay(.2)
 end
 local function night()
  return TheWorld.state.isnight and not TheWorld:HasTag("cave")
 end
 local step
 if key=="speed" then
  local function speeditem(e) return e and (e.prefab=="cane" or e.prefab=="orangestaff") end
  local light={torch=true,lantern=true,lighter=true,nightstick=true,pumpkin_lantern=true,thurible=true}
  local weaponrank={ruins_bat=90,glasscutter=85,dark_sword=85,sword_lunarplant=85,voidcloth_scythe=80,nightstick=75,batbat=70, hambat=65, nightsword=85, spear_wathgrithr_lightning=70,spear_wathgrithr=60,tentaclespike=60, spear=40, trident=70, whip=35}
  local function weapon(e)
   if not e or not e:IsValid() or speeditem(e) then return false end
   local r=e.replica and e.replica.inventoryitem;local q=e.replica and e.replica.equippable
   if not r or not q or q:EquipSlot()~=EQUIPSLOTS.HANDS or (q.IsRestricted and q:IsRestricted(p)) then return false end
   if weaponrank[e.prefab] then return true end
   return r:IsWeapon() and not e:HasTag("CHOP_tool") and not e:HasTag("MINE_tool") and not e:HasTag("DIG_tool") and not e:HasTag("HAMMER_tool") and not e:HasTag("rangedweapon") and not e:HasTag("propweapon")
  end
  local function remember(h)
   if weapon(h) then S.weapon=h end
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
   if not e or hands(i)==e then return end
   local now=GetTime()
   if S.swapitem==e and now<(S.swaptime or 0)+.25 then return end
   if pc.ismastersim then p.components.inventory:EquipActionItem(e)
   elseif RPC.EquipActionItem then SendRPCToServer(RPC.EquipActionItem,e)
   else status("Equip unavailable");return end
   S.swapitem=e;S.swaptime=now
  end
  local function intent(pc)
   local focus=rawget(_G,"MQ71_NATIVE_MENU");if focus and focus(p) then return end
   if not S.active or farm() or active("fishing") or p._mqpause or ((p._mqstore and p._mqstore.active) or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options or p._mqkitchen.guideOpen))) or not pc:IsEnabled() or rawget(_G,"MW_BP_SCREEN") or TheFrontEnd:GetActiveScreen()~=p.HUD or (p._mq7 and p._mq7.farmoptions) then return end
   local i=inventory();if not i or i:GetActiveItem() or i:IsHeavyLifting() then return end
   if p.replica.rider and p.replica.rider:IsRiding() then return end
   S.attackuntil=GetTime()+.32
   local h=hands(i);remember(h)
   local e=choose(i)
   if e then request(pc,i,e);status("Fight: "..e.prefab) else status("No weapon") end
  end
  -- Hook only actual player attack commands; never create a new attack.
  -- Send equip before forwarding the original attack, retaining the native target.
  local pc=p.components.playercontroller
  local hooks={}
  local function hook(name,check)
   local original=pc and pc[name];if type(original)~="function" then return end
   local wrap=function(self,...)
    if S.active and R[key]==S and check(...) then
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
   if active("fishing") or active("forest") or farm() then status("Paused: work");return end
   local act=p:GetBufferedAction()
   local stateattack=p:HasTag("attack") or (p.sg and (p.sg:HasStateTag("attack") or p.sg:HasStateTag("abouttoattack")))
   local explicitmove=pc.directwalking==true or pc.dragwalking==true
   local attackpressed=TheInput:IsControlPressed(CONTROL_ATTACK) or (CONTROL_CONTROLLER_ATTACK and TheInput:IsControlPressed(CONTROL_CONTROLLER_ATTACK))
   local attacking=stateattack or (not explicitmove and (attackpressed or (act and act.action==ACTIONS.ATTACK) or GetTime()<(S.attackuntil or 0)))
   if attacking then
    local e=choose(i);if e then request(pc,i,e);status("Fight: "..e.prefab) else status("No weapon") end
    return
   end
   if pc:IsBusy() or pc:IsDoingOrWorking() then status("Working");return end
   if act and act.action~=ACTIONS.WALKTO and not (explicitmove and act.action==ACTIONS.ATTACK) then status("Other action");return end
   if not moving(pc) and not explicitmove then status("Ready");return end
   -- The combat target may stay set while kiting. Do not use it as a block.
   if speeditem(h) then status("Run: "..h.prefab);return end
   if h and (light[h.prefab] or h:HasTag("light")) and not weapon(h) then status("Keeping light");return end
   if night() and h and (light[h.prefab] or h:HasTag("light")) then status("Keeping light");return end
   local e=find(i,function(v) return v.prefab=="orangestaff" end) or find(i,speeditem)
   if e then request(pc,i,e);status("Run: "..e.prefab) else status("Need cane/staff") end
  end
 elseif key=="fishing" then
  local ponds={pond=true,pond_mos=true,pond_cave=true}
  local catches={pondfish=true,pondeel=true,fish=true,eel=true}
  local function fishaction(pc,target,kind)
   if not visible(target) then return false end
   if pc.GetSceneItemControllerAction then
    local l,r=pc:GetSceneItemControllerAction(target)
    local a,alt
    if l and l.action==kind then a=l elseif r and r.action==kind then a=r;alt=true end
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
   if pc.ismastersim then
    -- Normal instant buffered action, only while the host rod is biting/hooked.
    local fr=roditem.components.fishingrod
    if not fr or not (fr:HasHookedFish() or fr:FishIsBiting()) then return false end
    local act=BufferedAction(p,pond,a,roditem)
    return act:Do()~=false
   elseif mouse and RPC.LeftClick then
    local x,y,z=pond.Transform:GetWorldPosition()
    SendRPCToServer(RPC.LeftClick,a.code,x,z,pond,true,0,nil,a.mod_name,nil,false)
   elseif RPC.ControllerActionButton then
    SendRPCToServer(RPC.ControllerActionButton,a.code,pond,true,nil,a.mod_name)
   elseif RPC.LeftClick then
    local x,y,z=pond.Transform:GetWorldPosition()
    SendRPCToServer(RPC.LeftClick,a.code,x,z,pond,true,0,nil,a.mod_name,nil,false)
   else return false end
   return true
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
   if target and target:IsValid() then
     S.engaged=true
    if farm() or p:HasTag("attack") then status("Paused: farm/attack");return end
    S.pond=target
    if S.phase=="cast" or not S.line then
     S.phase=nil;S.line=now;S.castdeadline=nil;S.castfails=0
     S.wait=nil;S.next=0;S.hooksent=nil;S.reelsent=nil
     trace("Line confirmed")
    end
    if rod:HasCaughtFish() then
     if not S.collect then S.collect=now+12;trace("Fish landed") end
     S.phase="landed";return
    end
    if rod:HasHookedFish() then
     if S.phase~="reel" then
      S.phase="reel";S.reelsent=nil;S.reelretry=nil;S.hooksent=nil
      trace("Hook confirmed")
     end
     if not S.reelsent then
      if reel(pc,h,target,S.reelmouse) then S.reelsent=now;trace("Reel sent")
      else status("Reel RPC unavailable") end
     elseif now-S.reelsent>.8 and not S.reelretry then
      if reel(pc,h,target,not S.reelmouse) then S.reelretry=true;trace("Reel retry") end
     end
     return
    end
    if S.phase=="reel" or S.phase=="landed" then
     if anim("fish_catch") then S.collect=S.collect or now+12;S.phase="landed";status("Catch animation")
     else status("Waiting catch ACK") end
     return
    end
    local nibble=p:HasTag("nibble") or (p.sg and p.sg:HasStateTag("nibble"))
    -- A network animation is a fallback for clients with a delayed entity tag.
    local biteanim=anim("bite_light_pre") or anim("bite_light_loop")
    if nibble or biteanim then
     if not S.hooksent then
      S.bites=(S.bites or 0)+1
      if reel(pc,h,target,S.hookmouse) then
       S.hooksent=now;S.phase="hook"
       trace("Hook sent #"..S.bites..(S.hookmouse and " mouse" or " controller"))
      else status("Hook RPC unavailable") end
     elseif now-S.hooksent>.6 then status("Waiting hook ACK") end
     return
    end
    if S.hooksent then
     -- Do not resend a hook after the bite ends: REEL would cancel the line.
     S.hooksent=nil;S.hookmouse=not S.hookmouse;S.phase=nil
     S.missed=(S.missed or 0)+1;trace("Missed bite "..S.missed)
    end
    local elapsed=math.floor(now-(S.line or now))
    status(elapsed>=50 and "No bite >50s" or ("Waiting bite "..elapsed.."s"))
    return
   end
   -- The line can vanish after a successful catch or a manual cancellation.
   if S.line then
    if S.phase=="reel" or S.phase=="landed" then
     S.collect=S.collect or now+12
    elseif S.phase=="hook" then
     S.hookmouse=not S.hookmouse;S.missed=(S.missed or 0)+1;trace("Hook not confirmed; switching route")
    end
    S.line=nil;S.hooksent=nil;S.reelsent=nil;S.phase=nil
   end
   if S.castdeadline then
    if now<S.castdeadline then status("Waiting cast ACK");return end
    S.castdeadline=nil;S.phase=nil
    if not S.mousefallback then S.mousefallback=true;trace("Retry cast: mouse")
    else stop("Cast not confirmed");return end
   end
   if farm() or combat() then S.engaged=false;status("Paused: farm/combat");delay(.25);return end
   if not idle(pc) then status("Waiting for idle");return end
   if i:IsFull() then stop("Inventory full");return end
   local x,y,z=p.Transform:GetWorldPosition()
   if S.collect then
    for _,e in ipairs(scan(x,z,4,function(v) return catches[v.prefab] end)) do
     local n=e.prefab;local before=total(i,n)
     if actionbutton(pc,e,ACTIONS.PICKUP) or scene(pc,e,ACTIONS.PICKUP) then
      waitfor("Pick up fish",function() return total(i,n)>before end,function()
       S.collect=nil;S.caught=(S.caught or 0)+1;trace("Caught "..S.caught)
      end,7)
      return
     end
    end
    if now<S.collect then status("Looking for catch");return end
    stop("Catch missing; check ground");return
   end
   if night() then S.engaged=false;status("Paused at night");delay(.5);return end
   if not visible(S.pond) or not S.pond:HasTag("fishable") or p:GetDistanceSqToInst(S.pond)>36 then
     S.pond=scan(x,z,5,function(v) return ponds[v.prefab] and v:HasTag("fishable") end)[1]
    end
    local pond=S.pond
    if not visible(pond) then S.engaged=false;stop("Stand beside fishable pond");return end
    S.engaged=true
    if not rod then
     local e=find(i,function(v) return v.prefab=="fishingrod" end)
     if not e then stop("Need pond fishing rod");return end
     equip(i,e);return
    end
    if fishaction(pc,pond,ACTIONS.FISH) then
    S.fail=0;S.phase="cast";S.castdeadline=now+8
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
   if not idle(pc) or pc.directwalking or pc.dragwalking or (not rawget(_G,"MQ44_ALLOW") and farm()) then status("Waiting for idle");return end
   local h=hands(i);local rod=h and h.replica.fishingrod
   if rod and rod:GetTarget() then return end
   local hp=p.replica.health;if not hp or hp:IsDead() then return end
   local cur,max=hp:GetCurrent(),hp:MaxWithPenalty()
   if max<=0 then return end
   if cur/max<=.35 then S.healing=true elseif cur/max>=.7 then S.healing=false end
   if not S.healing then status("HP "..math.floor(cur).."/"..math.floor(max).." (>35%)");return end
   local picker=p.components.playeractionpicker
   local best,score,method
   each(i,function(e)
    local v=food[e.prefab]
    if not v or not fresh(e) then return end
    if e.components and e.components.edible then v=e.components.edible:GetHealth(p) end
    if v<=0 then return end
    local a=(picker:GetInventoryActions(e) or {})[1];local m
    if a and a.action==ACTIONS.EAT then m="tile"
    else local b=pc:GetItemSelfAction(e);if b and b.action==ACTIONS.EAT then m="self" end end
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
 schedule=function()
  if S.task then S.task:Cancel();S.task=nil end
  S.task=p:DoPeriodicTask(key=="fishing" and .033 or (key=="speed" and .08 or .25),function()
  local ok,err=pcall(function()
   if ThePlayer~=p or not valid() or not S.active then if S.task then S.task:Cancel();S.task=nil end;return end
   local now=GetTime()
   local gate=rawget(_G,"MQ44_ALLOW")
   local blocked,reason
   if gate then local allowed,why=gate(p,key,false);blocked=not allowed;reason=why
   else blocked=p._mqpause or ((p._mqstore and p._mqstore.active) or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options or p._mqkitchen.guideOpen))) or p:HasTag("playerghost") or TheFrontEnd:GetActiveScreen()~=p.HUD or rawget(_G,"MW_BP_SCREEN") or (p._mq7 and p._mq7.farmoptions) end
   if blocked then
    S.pausedat=S.pausedat or now
    status(reason or (p._mqpause and "Пауза" or "Close menu"));return
   elseif S.pausedat then
    local dt=math.max(0,now-S.pausedat);S.pausedat=nil
    if S.equipwait then S.equipwait.deadline=S.equipwait.deadline+dt end
    if S.wait then S.wait.untiltime=S.wait.untiltime+dt end
    -- Fishing deadlines are not extended: bites occur in real game time.
    S.next=now+.15
   end
   if GetTime()<S.next then return end
   if p:HasTag("playerghost") then status("Ghost");return end
   local screen=TheFrontEnd:GetActiveScreen()
   if screen~=p.HUD then status("Close menu");return end
   if rawget(_G,"MW_BP_SCREEN") then status("Exit Button Placer");return end
   local pc=p.components.playercontroller;local i=inventory()
   if not pc or not i then status("No controller");return end
   local line=false
   if key=="fishing" then local h=hands(i);local r=h and h.replica and h.replica.fishingrod;line=r and r:GetTarget()~=nil end
   if not pc:IsEnabled() and not line then status("Controls disabled");return end
   if pc.placer or pc.deployplacer then status("Cancel placement");return end
   if i:GetActiveItem() then status("Put cursor item away");return end
   if i:IsHeavyLifting() then status("Carrying heavy item");return end
   if S.equipwait then
    local q=S.equipwait
    if hands(i)==q.item then S.equipwait=nil;delay(.15)
    elseif GetTime()>=q.deadline then S.equipwait=nil;stop("Equip not confirmed")
    else status("Waiting for equip") end
    return
   end
   if p.replica.rider and p.replica.rider:IsRiding() then status("Mounted");return end
   if S.wait then
    local w=S.wait
    if w.check() then S.wait=nil;if w.done then w.done() end;delay(.2)
    elseif GetTime()>=w.untiltime then
     if key=="fishing" and w.label=="Cast" and not S.mousefallback then
      S.wait=nil;S.mousefallback=true;delay(.3);status("Retry: mouse")
     else stop(w.label.." not confirmed") end
    end
    return
   end
   if key~="heal" and not line and R.heal and R.heal.wait then return end
   step(pc,i)
  end)
  if not ok then stop("Ошибка: журнал");msg(tostring(err)) end
 end,0)
 end
 if restoreoff then stop("OFF") else start() end
end

end)()
-- Client QoL 1.7.1: farm-aware gather. No remote console commands.
return function(k,on,restoreoff)
 if k=='speed' or k=='fishing' or k=='forest' or k=='heal' then return auto178(k,on,restoreoff) end
 local p=assert(ThePlayer,'Enter world first');local Q=p._mq6 or {};p._mq6=Q
 local Widget=require('widgets/widget');local Text=require('widgets/text');local Image=require('widgets/image')
 local function say(m)
  if m:match(" enabled$") or m:match(" off$") then return end
  local log=rawget(_G,"MQ193_LOG");if log then log("Клиент",m) else print(m) end
 end
 local function stop(key) if Q[key] then Q[key]:Cancel();Q[key]=nil end end
 local function valid(w) return w and w.inst and w.inst:IsValid() end
 local function clear(key)
  stop(key..'task');local w=Q[key..'root'];if valid(w) then w:Kill() end
  Q[key..'root']=nil;p['_mq4local'..key]=nil
 end
 local function tick(key,interval,fn)
  stop(key..'task')
  Q[key..'task']=p:DoPeriodicTask(interval,function() if ThePlayer~=p or not p:IsValid() then stop(key..'task');return end;local ok,e=pcall(fn);if not ok then clear(key);say(key..': '..tostring(e)) end end,0)
 end
 local function edit() return rawget(_G,'MW_BP_SCREEN')~=nil end
 local function show(w,v) w._mq4present=not not v;local want=v or edit();if want then if w.shown==false then w:Show() end else if w.shown~=false then w:Hide() end end end
 local function playing() return TheFrontEnd:GetActiveScreen()==p.HUD and not p:HasTag('playerghost') and not edit() end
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
 local function panel(key,x,y)
  local root=p.HUD:AddChild(Widget('Local'..key..'Anchor'));root:SetHAnchor(ANCHOR_RIGHT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0)
  local w=root:AddChild(Widget('Local'..key));w:SetPosition(x,y,0);Q[key..'root']=root
  if key=='gather' or key=='localburn' or key=='day' then local style=rawget(_G,"MQ4_THEME_CARD");if style then pcall(style,w,0,0,key=='gather' and 152 or 226,72) end; end
  register(w,'_mq4local'..key);return w
 end
 local function image(w,n,x,y,s)
  local im=w:AddChild(Image('images/hud.xml','equip_slot.tex'));im:SetPosition(x,y,0);im:ScaleToSize(s+4,s+4);im:SetTint(1,1,1,.20);im:SetClickable(false)
  local bind=rawget(_G,"MQ4_ICON_BIND")
  if bind then return bind(w,n,x,y,s) end
  local t=w:AddChild(Text(NUMBERFONT,15,"ICON"));t:SetPosition(x,y,0);t:SetClickable(false)
  return function(v) t:SetString(v and v:sub(1,4):upper() or "") end
 end
 local function label(w,x,y,size,txt)
  local t=w:AddChild(Text(CHATFONT or UIFONT or NUMBERFONT,math.max(25,size),txt));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(1,.96,.91,1);return t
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
  local w=panel(k,-305,-207);w:SetClickable(false);local set=image(w,'lantern',-73,0,40);local t=label(w,24,0,25,'Свет ~ --:--');if t.SetRegionSize then t:SetRegionSize(160,34);t:SetHAlign(ANCHOR_MIDDLE) end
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
   t:SetString('~ '..fmt(f*base));if f<=.15 then t:SetColour(1,.38,.28,1) else t:SetColour(.94,.94,.87,1) end
   show(w,true)
  end)
 elseif k=='day' then
  local w=panel(k,-305,-121);w:SetClickable(false);local set=image(w,'pocketwatch_recall',-73,0,40);local t=label(w,25,0,23,'Сутки --:--');if t.SetRegionSize then t:SetRegionSize(160,34);t:SetHAlign(ANCHOR_MIDDLE) end
  local old
  tick(k,.5,function()
   if TheWorld:HasTag('cave') then show(w,false);return end
   local phase=TheWorld.state.phase;local clock=(TheWorld.net and TheWorld.net.components and TheWorld.net.components.clock) or TheWorld.components.clock
   if not clock or not clock.GetTimeUntilPhase then show(w,false);return end
   local nextphase=phase=='day' and 'dusk' or phase=='dusk' and 'night' or 'day'
   local seconds=clock:GetTimeUntilPhase(nextphase)
   if type(seconds)~='number' then show(w,false);return end
   if old~=nextphase then old=nextphase;set('pocketwatch_recall') end
   t:SetString(({day='Рассвет',dusk='Сумерки',night='Ночь'})[nextphase]..' '..fmt(seconds));show(w,true)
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
  local w=panel(k,-305,-385);local IB=require('widgets/imagebutton');local b=w:AddChild(IB('images/global.xml','square.tex','square.tex','square.tex'));b:SetPosition(0,0,0);b.scale_on_focus=false;b.move_on_click=false;if b.SetFocusScale then b:SetFocusScale(1,1,1) end;if b.ForceImageSize then b:ForceImageSize(148,68) else b.size_x=148;b.size_y=68;b.image:ScaleToSize(148,68) end;b.image:SetTint(.16,.14,.10,.65)
  local bind=rawget(_G,'MQ4_ICON_BIND');if bind then bind(b,'backpack',-47,0,40,'PICK') else local art=b:AddChild(Text(NUMBERFONT,16,'PICK'));art:SetPosition(-47,0,0);art:SetClickable(false) end
  local t=label(w,24,0,25,'ВЫКЛ');if t.SetRegionSize then t:SetRegionSize(88,34);t:SetHAlign(ANCHOR_MIDDLE) end
  local mode=0;local modes={'ВЫКЛ','Вещи','Растения','Всё'}
  local pending,attempts,nextscan,nextclean=nil,{},0,0
  local cache,cx,cz,cacheUntil,cacheFull={},nil,nil,0,nil
  local function setmode()
   if t.ResetRegionSize then t:ResetRegionSize() end;t:SetSize(mode==2 and 21 or 25);t:SetString(modes[mode+1]);if t.SetRegionSize then t:SetRegionSize(88,34);t:SetHAlign(ANCHOR_MIDDLE) end;if mode>0 then t:SetColour(.70,.93,.76,1);b.image:SetTint(.17,.28,.16,.76) else t:SetColour(.94,.94,.87,1);b.image:SetTint(.16,.14,.10,.65) end
  end
  local function toggle()
   if not playing() then return end
   mode=(mode+1)%4;pending=nil;attempts={};nextscan=0;cache={};cacheUntil=0;setmode()
  end
  b:SetOnClick(function() local ok,e=pcall(toggle);if not ok then mode=0;pending=nil;say(k..": "..tostring(e)) end end)
  show(w,true)
  local excludes={'INLIMBO','NOCLICK','DECOR','FX','player','irreplaceable','burning','smolder'}
  local itemtags={'_inventoryitem'};local planttags={'pickable'};local bothtags={'_inventoryitem','pickable'}
  local function visible(e)
   return e and e:IsValid() and not e:HasTag('INLIMBO') and e.entity and e.entity:IsVisible()
  end
  local function stack(e)
   local r=e and e.replica and e.replica.stackable
   return r and r:StackSize() or 1
  end
  local function allowed(e,now)
   local a=attempts[e.GUID];return not a or now>=a.untiltime
  end
  local function fail(id,now)
   local a=attempts[id] or {n=0};a.n=math.min(4,a.n+1);a.untiltime=now+math.min(8,.7*2^(a.n-1));a.expires=now+15;attempts[id]=a
  end
  local function permitted(a,e)
   return a and a.target==e and ((a.action==ACTIONS.PICKUP and (mode==1 or mode==3)) or (a.action==ACTIONS.PICK and (mode==2 or mode==3)))
  end
  local function canstack(inv,e)
   if not e.replica or not e.replica.stackable then return false end
   local function room(c)
    if not c then return false end
    for _,q in pairs(c:GetItems() or {}) do
     local r=q and q:IsValid() and q.prefab==e.prefab and q.replica and q.replica.stackable
     if r and r.IsFull and not r:IsFull() then return true end
    end
    return false
   end
   return room(inv) or room(inv:GetOverflowContainer())
  end
  local function send(pc,a)
   if pc.ismastersim then
    if not pc.locomotor then return false end;pc.locomotor:PushAction(a,true)
   elseif not pc.locomotor then
    if a.action.pre_action_cb then a.action.pre_action_cb(a) end;pc:RemoteActionButton(a,true)
   elseif pc:CanLocomote() then
    a.preview_cb=function() pc:RemoteActionButton(a,true) end;pc.locomotor:PreviewAction(a,true)
   else return false end
   return true
  end
  -- Fast acknowledgement check; expensive target searches only when free.
  -- No teleporting, extra pick speed or direct server inventory manipulation.
  tick(k,.07,function()
   if mode==0 then return end
   local now=GetTime()
   if not playing() or p._mqpause or ((p._mqstore and p._mqstore.active) or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options or p._mqkitchen.guideOpen))) then
    if pending then pending.deadline=now+3 end;return
   end
   local farm=p._mq7;if farm and (farm.tilling or farm.farmoptions or ((farm.farmmode or 0)>0 and not farm.smartidle)) then if pending then pending.deadline=now+3 end;return end
   local a=p._mq178r
   if a and ((a.fishing and a.fishing.active and (a.fishing.engaged or a.fishing.line or a.fishing.castdeadline or a.fishing.collect or a.fishing.equipwait or a.fishing.wait)) or (a.heal and a.heal.active and (a.heal.healing or a.heal.wait))) then if pending then pending.deadline=now+3 end;return end
   local inv=inventory();local pc=p.components.playercontroller
   if not inv or not pc then return end
   local act=p:GetBufferedAction()
   if pending then
    local q=pending;local e=q.e;local done=not visible(e)
    if not done and q.kind==ACTIONS.PICKUP then done=stack(e)<q.before
    elseif not done and q.kind==ACTIONS.PICK then done=not e:HasTag('pickable') end
    if done then attempts[q.id]=nil;pending=nil;nextscan=now
    elseif now>=q.deadline then fail(q.id,now);pending=nil;nextscan=now+.10
    else return end
   end
   if not pc:IsEnabled() or pc.placer or pc.deployplacer or pc:IsBusy() or pc:IsDoingOrWorking() or pc.directwalking or pc.dragwalking or p:HasTag('moving') or inv:GetActiveItem() or inv:IsHeavyLifting() or act then return end
   if p.replica.rider and p.replica.rider:IsRiding() then return end
   if p:HasTag('attack') or (p.sg and p.sg:HasStateTag('attack')) then return end
   local c=p.replica.combat;local enemy=c and c:GetTarget()
   if enemy and enemy:IsValid() and p:GetDistanceSqToInst(enemy)<=36 and enemy.replica and enemy.replica.combat and enemy.replica.combat:GetTarget()==p then return end
   local gate=rawget(_G,"MQ44_ALLOW");if gate and not gate(p,"gather",true) then return end
   if now<nextscan then return end
   nextscan=now+.10
   if now>=nextclean then nextclean=now+2;for id,r in pairs(attempts) do if now>=r.expires then attempts[id]=nil end end end
   local bag=inv:GetOverflowContainer();local full=inv:IsFull() and (not bag or not bag.IsFull or bag:IsFull())
   if full and mode==2 then nextscan=now+.65;return end
   local x,y,z=p.Transform:GetWorldPosition()
   local tags=full and itemtags or mode==1 and itemtags or mode==2 and planttags or bothtags
   local candidates={}
    if now>=cacheUntil or not cx or (x-cx)^2+(z-cz)^2>1 or cacheFull~=full then
     cache=TheSim:FindEntities(x,y,z,6,nil,excludes,tags);cx,cz=x,z;cacheUntil=now+.30;cacheFull=full
    end
    for _,e in ipairs(cache) do
     if visible(e) and allowed(e,now) then local d=p:GetDistanceSqToInst(e);if d<=36 then candidates[#candidates+1]={e=e,d=d} end end
    end
   table.sort(candidates,function(a,b) if a.d==b.d then return a.e.GUID<b.e.GUID end;return a.d<b.d end)
   local best,dist
   -- Keep native target validation, only for the nearest viable candidates.
   local checked=0
   for _,v in ipairs(candidates) do
    if not full or canstack(inv,v.e) then
     checked=checked+1
     local a=pc:GetActionButtonAction(v.e)
     if permitted(a,v.e) and (not full or a.action==ACTIONS.PICKUP) then best,dist=a,v.d;break end
     -- Unavailable targets get short cooldown so a dense pile cannot starve the rest.
     attempts[v.e.GUID]={n=0,untiltime=now+.45,expires=now+2}
     if checked>=12 then break end
    end
   end
   if not best then if #candidates==0 then nextscan=now+.22;cacheUntil=0 end;return end
   local e=best.target;local q={e=e,id=e.GUID,kind=best.action,before=stack(e),deadline=now+math.max(2.4,1.8+math.sqrt(dist or 0)*.45)}
   if send(pc,best) then pending=q else fail(q.id,now) end
  end)
 else error('Unknown client feature '..tostring(k)) end
 say(k..' enabled')
end
