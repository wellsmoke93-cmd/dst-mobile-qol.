local body=[====[-- Сборщик вставляет сюда локальные фабрики модулей.
local F={}
F.order={"plans","world","extras","route","range","heroes","auto","info","store","kitchen","farm","ui"}
F.core=(function()
-- Координатор. Не подменяет методы контроллера и не сбрасывает действия игрока.
return function(p,w,cfg)
 local A={p=p,world=w,host=w and w.ismastersim==true,now=GetTime(),cfg=cfg or {},modules={},by={},logs={},paused=false}
 local clean,queue={},{}
 local dirty,saveAt,task,owner,untilTime,manualUntil=true,nil,nil,nil,0,0
 local last=A.now
 local function call(o,k,...)
  if o and type(o[k])=="function" then
   local ok,a,b,c=pcall(o[k],o,...)
   if ok then return a,b,c end
  end
  return nil
 end
 A.call=call
 function A.refresh() dirty=true end
 function A.note(s)
  s=tostring(s)
  table.insert(A.logs,1,s)
  if #A.logs>40 then table.remove(A.logs) end
  if A.toast and not A.closed then pcall(A.toast,s) end
  dirty=true
 end
 function A.cleanup(fn) clean[#clean+1]=fn end
 function A.listen(e,k,f)
  if not e or not e.ListenForEvent then return end
  local function hook(...)
   if not A.closed then
    local ok,err=pcall(f,...)
    if not ok then print("NOCTURNE",k,err) end
   end
  end
  if pcall(e.ListenForEvent,e,k,hook) then A.cleanup(function() call(e,"RemoveEventCallback",k,hook) end) end
 end
 local writing=false
 local function flush()
  if writing then return end
  writing=true
  saveAt=nil
  local ok,err=pcall(function()
   local body=require("json").encode(A.cfg)
   assert(#body<120000)
   TheSim:SetPersistentString("nocturne1_cfg",body,false,function(success)
    writing=false
    if A.closed and saveAt then flush() end
    if success==false then A.note("Настройки не записаны") end
   end)
  end)
  if not ok then writing=false print(err) A.note("Сохранение недоступно") end
 end
 function A.save() saveAt=saveAt or A.now+.6 end
 function A.tap(fn)
  if not fn or A.closed then return end
  local ok,e=pcall(fn)
  if not ok then print("NOCTURNE",e) A.note("Действие недоступно") return end
  if not A.closed then A.save() dirty=true end
 end
 function A.rows(m)
  local ok,r=pcall(m.rows,m)
  if ok and type(r)=="table" then return r end
  print("NOCTURNE",m.id,r)
  return {{text="Нет доступа к данным"}}
 end
 function A.items()
  local inv=p.replica and p.replica.inventory or p.components and p.components.inventory
  local slots=call(inv,"GetItems") or {}
  local keys,out={},{}
  for i in pairs(slots) do if type(i)=="number" then keys[#keys+1]=i end end
  table.sort(keys)
  for _,i in ipairs(keys) do local e=slots[i] if call(e,"IsValid")~=false then out[#out+1]=e end end
  return out
 end
 function A.count(i)
  if not i then return 0 end
  local s=i.replica and i.replica.stackable or i.components and i.components.stackable
  return call(s,"StackSize") or 1
 end
 function A.name(i)
  local k=type(i)=="string" and i or i and i.prefab
  return (type(i)=="table" and call(i,"GetDisplayName")) or (k and STRINGS and STRINGS.NAMES and STRINGS.NAMES[k:upper()]) or k or "Нет данных"
 end
 if type(A.cfg.pins)~="table" then A.cfg.pins={} end
 function A.protected(i) return A.cfg.pins[type(i)=="string" and i or i and i.prefab]==true end
 local scans={}
 function A.find(r)
  r=math.max(0,math.min(80,r))
  if not scans[r] then
   local x,y,z=call(p.Transform,"GetWorldPosition")
   scans[r]=x and call(TheSim,"FindEntities",x,y,z,r,nil,{"INLIMBO","FX","DECOR"}) or {}
  end
  return scans[r]
 end
 function A.add(m)
  assert(m.id and m.rows and not A.by[m.id],m.id)
  A.modules[#A.modules+1]=m A.by[m.id]=m
  m.order=#A.modules m.priority=m.priority or 10
  m.state=m.tick and "выключен" or "готов" m.reason="" m.enabled=false m.paused=false m.due=0
 end
 local function status(m,s,r,b)
  r=r or ""
  if m.state~=s or m.reason~=r or m.progress~=b then dirty=true end
  m.state,m.reason,m.progress=s,r,b
 end
 local function finish(m,s,r,b)
  if m.enabled and m.stop then local ok,e=pcall(m.stop,m) if not ok then print(e) end end
  m.enabled=false m.paused=false
  status(m,s,r,b)
  if s~="выключен" then A.note(m.title.." · "..(r or s)) end
 end
 function A.start(id)
  local m=A.by[id]
  if not m or not m.tick or m.enabled or A.closed then return false end
  m.generation=(m.generation or 0)+1 m.enabled=true m.paused=false m.due=0 status(m,"готов")
  if m.start then
   local ok,e=pcall(m.start,m)
   if not ok then print(e) finish(m,"ошибка","Не удалось запустить") return false end
  end
  return true
 end
 function A.stop(id) local m=A.by[id] if m and m.tick then finish(m,"выключен") end end
 function A.pause(id)
  local m=A.by[id]
  if m and m.enabled then m.generation=m.generation+1 m.paused=not m.paused status(m,m.paused and "приостановлен" or "готов") m.due=0 end
 end
 function A.pauseAll()
  A.paused=not A.paused
  for _,m in ipairs(A.modules) do if m.enabled then m.generation=m.generation+1 m.due=0 end end
  A.note(A.paused and "Общая пауза" or "Работа продолжена")
 end
 local current
 function A.guard(target)
  local m=current
  local gen=m and m.generation
  local expires=A.now+3
  return function()
   local pc=p.components and p.components.playercontroller
   return m and m.enabled and gen==m.generation and not A.closed and not A.paused and not m.paused
    and ThePlayer==p and TheWorld==w and GetTime()<expires and not call(p,"HasTag","playerghost")
    and pc and not pc.directwalking and not pc.dragwalking and (not target or
     (call(target,"IsValid")==true and not A.protected(target)))
  end
 end
 function A.claim(t)
  assert(current and not current.passive,"Нет права на действие")
  owner=current untilTime=A.now+math.max(.25,math.min(30,t or .6))
  return true
 end
 function A.shutdown()
  if A.closed then return end
  A.closed=true
  call(task,"Cancel")
  for _,m in ipairs(A.modules) do if m.enabled then A.stop(m.id) end end
  for i=#clean,1,-1 do pcall(clean[i]) end
  if saveAt then flush() end
  if rawget(_G,"NOCTURNE")==A then rawset(_G,"NOCTURNE",nil) end
 end
 local function blocked(m)
  if m.passive then return end
  local pc=p.components and p.components.playercontroller
  local inv=p.replica and p.replica.inventory
  local screen=call(TheFrontEnd,"GetActiveScreen")
  if screen and screen~=p.HUD then return "Открыт другой экран" end
  local line=false
  if m.id=="fishing" then
   local rod=call(inv,"GetEquippedItem",EQUIPSLOTS and EQUIPSLOTS.HANDS)
   line=call(rod and rod.replica and rod.replica.fishingrod,"GetTarget")
  end
  if call(p.replica and p.replica.rider,"IsRiding") and not m.allowRide then return "Верхом" end
  if not pc or (not line and call(pc,"IsEnabled")==false) or pc.placer or pc.deployplacer or call(inv,"GetActiveItem") or call(inv,"IsHeavyLifting") then return "Заняты руки" end
  if not m.allowWalk and A.now<manualUntil then return "Ручное управление" end
  if not m.allowBusy and (call(pc,"IsBusy") or call(pc,"IsDoingOrWorking") or call(p,"GetBufferedAction") or call(p,"HasTag","busy")) then return "Персонаж занят" end
  if (m.group=="Кухня" or m.group=="Сад" or m.group=="Склад" or m.id=="gather") and call(p.replica and p.replica.combat,"GetTarget") then return "Идёт бой" end
  if m.id=="gather" or m.id=="queue" or m.id=="autorun" or m.id=="hitch" then
   for _,id in ipairs({"kitchen","farm","till","fishing","store"}) do
    local a=A.by[id]
    if a and a.enabled and not a.paused and (not a.holds or a.holds()) then return "Занято · "..a.title end
   end
  end
  if owner and owner~=m and A.now<untilTime then return "Выполняется · "..owner.title end
 end
 local function order(a,b)
  if a.priority~=b.priority then return a.priority>b.priority end
  return a.order<b.order
 end
 function A.step()
  if A.closed then return end
  if ThePlayer~=p or TheWorld~=w or not p.HUD or call(p,"IsValid")==false then A.shutdown() return end
  A.now=GetTime() scans={}
  local dt=math.max(0,A.now-last) last=A.now
  local pc=p.components and p.components.playercontroller
  local stick=p.HUD.controls and p.HUD.controls.virtualstick
  if (stick and stick.touchID~=nil) or (pc and (pc.directwalking or pc.dragwalking)) or call(p,"HasTag","moving") then manualUntil=A.now+.55 end
  local dead=call(p,"HasTag","playerghost") or call(p,"HasTag","dead") or call(p.replica and p.replica.health,"IsDead")
  queue={}
  for _,m in ipairs(A.modules) do
   if m.enabled then
    if dead or A.paused or m.paused then if m.state~="приостановлен" then m.generation=m.generation+1 if m.id=="timers" then m.stamp=nil end end status(m,"приостановлен",dead and "До возрождения" or A.paused and "Общая пауза" or "По запросу",m.progress)
    elseif m.due<=A.now or m.state=="приостановлен" then queue[#queue+1]=m end
   end
  end
  table.sort(queue,order)
  for _,m in ipairs(queue) do
   if m.enabled and not m.paused and not A.paused and not A.closed then
    local why=blocked(m)
    if why then status(m,"ожидает",why,m.progress)
    else
     current=m
     local ok,s,r,b=pcall(m.tick,m)
     current=nil m.due=A.now+math.max(.25,m.interval or 1)
     if not ok then print("NOCTURNE",m.id,s) finish(m,"ошибка","Сбой команды")
     elseif s=="завершён" or s=="ошибка" then finish(m,s,r,b)
     else status(m,s or "готов",r,b) end
    end
   end
  end
  if saveAt and A.now>=saveAt then flush() end
  if A.frame then A.frame(dt) end
  if A.infoFrame then pcall(A.infoFrame,dt) end
  if A.rangeFrame then pcall(A.rangeFrame,dt) end
  if dirty and A.draw then dirty=false A.draw() end
 end
 function A.run()
  if task or A.closed then return end
  A.listen(p,"onremove",A.shutdown)
  A.listen(w,"onremove",A.shutdown)
  A.step()
  if not A.closed then
   task=assert(p:DoPeriodicTask(.25,function()
    local ok,e=pcall(A.step)
    if not ok then print("NOCTURNE",e) A.shutdown() if Networking_SystemMessage then Networking_SystemMessage("NOCTURNE остановлен из-за ошибки") end end
   end))
  end
 end
 return A
end

end)()
F.plans=(function()
return function(A)
 local p,call=A.p,A.call
 local c=type(A.cfg.plans)=="table" and A.cfg.plans or {}
 A.cfg.plans=c
 local function map(k) if type(c[k])~="table" then c[k]={} end return c[k] end
 local goals,sets=map("goals"),map("sets")
 local function inventory()
  local n={}
  for _,e in ipairs(A.items()) do if e.prefab then n[e.prefab]=(n[e.prefab] or 0)+A.count(e) end end
  return n
 end
 local function sorted(t)
  local l={} for k in pairs(t) do if type(k)=="string" then l[#l+1]=k end end
  table.sort(l) return l
 end
 local function panel(id,title,icon,desc,rows,tick,stop)
  A.add{id=id,title=title,icon=icon,desc=desc,group="Планы",rows=rows,tick=tick,passive=true,interval=2,stop=stop}
 end
 panel("pins","Защита вещей","lockpick","Нажмите на предмет, чтобы защитить весь тип",function()
  local n=inventory() local r={{text="Защита расхода в моде",value="Все стопки"}}
  for k,v in pairs(A.cfg.pins) do if v then n[k]=n[k] or 0 end end
  for _,k in ipairs(sorted(n)) do
   r[#r+1]={text=A.name(k).." ×"..n[k],icon=k,value=A.protected(k) and "Защищён" or "Защитить",
    tap=function() A.cfg.pins[k]=not A.protected(k) or nil end}
  end
  return r
 end)
 local kits={
  {"Ночёвка",{log=4,cutgrass=6,twigs=4,flint=2}},
  {"В пещеры",{lantern=1,lightbulb=6,perogies=3}},
  {"Зима",{heatrock=1,winterhat=1,log=8}},
  {"Весна",{umbrella=1,strawhat=1,twigs=6}},
  {"Лето",{heatrock=1,ice=8,nitre=4}},
  {"Осень",{cutgrass=10,twigs=10,log=6}}}
 local seasons={winter=3,spring=4,summer=5,autumn=6}
 local nextSeason={autumn=3,winter=4,spring=5,summer=6}
 local function kit(i)
  for k,v in pairs(kits[i][2]) do goals[k]=math.max(tonumber(goals[k]) or 0,v) end
  A.note("Цели дополнены · "..kits[i][1])
 end
 local function goalrows()
  local n=inventory() local r={}
  local ix=nextSeason[(A.world.state or {}).season]
  if ix then r[1]={text="Следующий сезон",value=kits[ix][1],tap=function() kit(ix) end} end
  for _,k in ipairs(sorted(goals)) do
   local q=tonumber(goals[k]) or 0
   if q>0 then
    local h=n[k] or 0
    r[#r+1]={text=A.name(k),icon=k,value=h.." / "..q.."   −1",bar=math.min(1,h/q),tap=function() goals[k]=q>1 and q-1 or nil end}
   end
  end
  for i,t in ipairs(kits) do r[#r+1]={text=t[1],value="Добавить набор",tap=function() kit(i) end} end
  for _,k in ipairs(sorted(n)) do
   r[#r+1]={text=A.name(k),icon=k,value="+1 к цели",tap=function() goals[k]=math.min(999,(tonumber(goals[k]) or 0)+1) end}
  end
  return r
 end
 panel("goals","Рюкзак в дорогу","backpack","Наборы для основных ячеек",goalrows,function()
  local n=inventory() local total,have=0,0 local line
  for _,k in ipairs(sorted(goals)) do
   local q=tonumber(goals[k]) or 0
   if q>0 then total=total+q have=have+math.min(q,n[k] or 0)
    if not line and q>(n[k] or 0) then line=A.name(k).." ×"..(q-(n[k] or 0)) end end
  end
  if total==0 then return "ожидает","Добавьте набор" end
  return line and "работает" or "завершён",line or "Рюкзак собран",have/total
 end)
 local point,trail,dist,last={}, {},0
 local function pos()
  local x,_,z=call(p.Transform,"GetWorldPosition")
  if x and z then return {x=x,z=z} end
 end
 local function delta(a,b) return math.sqrt((a.x-b.x)^2+(a.z-b.z)^2) end
 local function bearing(a,b)
  local x,z=b.x-a.x,b.z-a.z
  return string.format("%.0f м · X%+.0f Z%+.0f",delta(a,b),x,z)
 end
 panel("trail","Обратный путь","compass","Метки действуют в пределах этой сессии",function()
  local a=pos() local r={{text="Пройдено без скачков",value=math.floor(dist).." м"}}
  for i,name in ipairs({"Лагерь","Портал","Запасы"}) do
   r[#r+1]={text=name,value=point[i] and a and bearing(a,point[i]) or "Отметить",tap=function() point[i]=pos() end}
  end
  for i=#trail,1,-1 do r[#r+1]={text="След "..i,value=a and bearing(a,trail[i])} end
  return r
 end,function()
  local a=pos() if not a then return "ожидает","Без координат" end
  if last and delta(a,last)<30 then dist=dist+delta(a,last) end
  last=a
  if not trail[1] or delta(a,trail[#trail])>=18 then trail[#trail+1]=a if #trail>16 then table.remove(trail,1) end end
  return "работает",point[1] and bearing(a,point[1]) or math.floor(dist).." м"
 end,function() last=nil end)
 local base
 panel("ledger","Итоги вылазки","papyrus","Изменение содержимого основных ячеек",function()
  local n=inventory() local r={{text="Зафиксировать начало",value="Новый отсчёт",tap=function() base=inventory() end}}
  if base then
   for k in pairs(base) do n[k]=n[k] or 0 end
   for _,k in ipairs(sorted(n)) do local d=n[k]-(base[k] or 0)
    if d~=0 then r[#r+1]={text=A.name(k),icon=k,value=string.format("%+d",d)} end
   end
   if #r==1 then r[2]={text="Пока без изменений"} end
  end
  return r
 end)
 local timers={}
 panel("timers","Напоминания","pocketwatch_recall","Пауза останавливает отсчёт",function(m)
  local r={}
  for i,name in ipairs({"Проверить еду","Вернуться","Проверить грядки","Проверить свет"}) do
   r[#r+1]={text=name,value=timers[i] and math.ceil(timers[i].left).." с · отменить" or "+ 2 мин",
    tap=function() if timers[i] then timers[i]=nil else timers[i]={left=120,name=name} A.start(m.id) end end}
   if timers[i] then r[#r+1]={text="Продлить",value="+ 60 с",tap=function() timers[i].left=timers[i].left+60 end} end
  end
  return r
 end,function(m)
  local dt=m.stamp and math.min(2,A.now-m.stamp) or 0 m.stamp=A.now
  local t
  for i,v in pairs(timers) do v.left=v.left-dt
   if v.left<=0 then A.note(v.name) timers[i]=nil elseif not t or t.left>v.left then t=v end
  end
  if not t then return "завершён","Нет таймеров" end
  return "работает",t.name.." · "..math.ceil(t.left).." с"
 end,function(m) timers={} m.stamp=nil end)
 local function reusable(m)
  return not m.oneshot and (m.passive and m.id~="timers" and m.id~="share" or
    ({heal=true,light=true,fuel=true,speed=true,gather=true})[m.id])
 end
 local slot=1
 panel("sets","Сценарии","blueprint","Сохраните набор включённых помощников",function()
  local k="s"..slot
  local saved=type(sets[k])=="table" and sets[k] or {}
  local r={{text="Ячейка",value=slot.." из 3",tap=function() slot=slot%3+1 end},
   {text="Запомнить активные",value="Заменить",tap=function()
    sets[k]={} for _,m in ipairs(A.modules) do if m.enabled and not m.paused and reusable(m) then sets[k][m.id]=true end end
   end},
   {text="Добавить к активным",value="Запустить",tap=function()
    for _,m in ipairs(A.modules) do if saved[m.id] and reusable(m) then A.start(m.id) end end
   end}}
  for _,m in ipairs(A.modules) do if saved[m.id] then r[#r+1]={text=m.title,icon=m.icon,value=m.state} end end
  return r
 end)
end

end)()
F.world=(function()
return function(A)
 local p,call=A.p,A.call
 local hud=p.HUD
 local function panel(id,title,icon,desc,rows,tick,stop,extra)
  local m=extra or {}
  m.id=id m.title=title m.icon=icon m.desc=desc m.rows=rows m.tick=tick m.stop=stop m.group="Мир"
  A.add(m)
 end
 local function row(text,value,tap) return {text=text,value=value,tap=tap} end
 local view,old,angle={},nil,22.5
 local function remember(widget)
  if widget and widget.Hide and widget.shown~=false and not view[widget] then
   view[widget]=true widget:Hide()
  end
 end
 local function restore()
  for widget in pairs(view) do call(widget,"Show") end
  view={}
  if old and TheCamera then
   local d=TheCamera.distancetarget
   if d and old.d then call(TheCamera,"ContinuousZoomDelta",old.d-d) end
   if old.h then call(TheCamera,"SetHeadingTarget",old.h) end
  end
  old=nil
 end
 A.cleanup(restore)
 panel("camera","Объектив","goggleshat","Вращение, приближение и чистый кадр",function()
  local function change(dir,zoom)
   local t=TheCamera
   local h=call(t,"GetHeadingTarget")
   if not t or not h then A.note("Нет доступа к камере") return end
   old=old or {d=t.distancetarget,h=h}
   if zoom then call(t,"ContinuousZoomDelta",zoom) else call(t,"SetHeadingTarget",h+dir*angle) end
  end
  return {row("Влево","−"..angle.."°",function() change(-1) end),
   row("Вправо","+"..angle.."°",function() change(1) end),
   row("Шаг вращения",angle.."°",function() angle=angle==22.5 and 45 or angle==45 and 90 or 22.5 end),
   row("Дальше","+ 4",function() change(0,4) end),row("Ближе","− 4",function() change(0,-4) end),
   row("Убрать листву","Скрыть",function() remember(hud.leafcanopy) end),
   row("Эффект рассудка","Скрыть",function()
    for _,k in ipairs({"insanityoverlay","insanity_overlay","vig","mindover"}) do remember(hud[k] or hud.controls and hud.controls[k]) end
   end),
   row("Кадр без управления","На 4 секунды",function()
    if not p.DoTaskInTime then return end
    remember(hud.controls) A.menu(false)
    local task=p:DoTaskInTime(4,function()
     local ctrl=hud.controls
     if ctrl and view[ctrl] then call(ctrl,"Show") view[ctrl]=nil end
    end)
    if A.screenTimer then call(A.screenTimer,"Cancel") end A.screenTimer=task
   end),row("Вернуть вид","Сброс",restore)}
 end)
 A.cleanup(function() call(A.screenTimer,"Cancel") end)
 local mini,owned
 local function clear()
  call(mini,"Kill") mini=nil
  if owned and not call(hud,"IsMapScreenOpen") and call(owned,"IsVisible") then call(owned,"ToggleVisibility") end
  owned=nil
 end
 local ratio=.24
 panel("map","Мини-карта","mapscroll","Карта мира в углу экрана",function()
  return {row("Высота",math.floor(100*ratio).."%",function() ratio=ratio>.33 and .18 or ratio+.06 end),
   row("Вернуть центр","К игроку",function() call(A.world.minimap and A.world.minimap.MiniMap,"ResetOffset") end)}
 end,function()
  local M=A.world.minimap and A.world.minimap.MiniMap
  local layer=hud.controls and hud.controls.topleft_root
  if not layer or not M or not M.GetTextureHandle then return "ошибка","Карта недоступна" end
  if call(hud,"IsMapScreenOpen") or A.menuOpen then call(mini,"Hide") return "ожидает","Закройте меню" end
  if call(M,"IsVisible")==false then call(M,"ToggleVisibility") owned=M end
  if not mini then
   mini=layer:AddChild(require("widgets/image")()) mini:SetClickable(false)
   mini.inst.ImageWidget:SetTextureHandle(M:GetTextureHandle())
   if BLENDMODE then call(mini.inst.ImageWidget,"SetBlendMode",BLENDMODE.Additive) end
   call(mini,"MoveToBack")
  end
  local w,h=TheSim:GetScreenSize()
  local a,b=mini:GetSize()
  local t=layer:GetWorldPosition() local k=layer:GetWorldScale().x
  local s=h*ratio/math.max(1,b>0 and b or h)
  mini:SetScale(s/k) mini:SetPosition((w*.07+(a>0 and a or w)*s/2-t.x)/k,(h*(.93-ratio/2)-t.y)/k)
  mini:Show()
  return "работает","Карта открыта"
 end,clear,{passive=true,interval=.5})
 panel("spell","Круг заклинаний","book_light","Выберите доступную книгу",function()
  local r={}
  if call(hud,"IsSpellWheelOpen") then r[1]=row("Закрыть круг","Закрыть",function() call(hud,"CloseSpellWheel") end) end
  local inv=p.replica and p.replica.inventory
  for _,list in ipairs({A.items(),call(inv,"GetEquips") or {},call(call(inv,"GetOverflowContainer"),"GetItems") or {}}) do
   for _,e in pairs(list) do
    local book=e.components and e.components.spellbook
    if call(book,"CanBeUsedBy",p) then
     r[#r+1]=row(A.name(e),"Открыть",function()
      if call(book,"CanBeUsedBy",p) then A.menu(false) book:OpenSpellBook(p) end
     end)
    end
   end
  end
  if #r==0 then r[1]=row("Нет доступной книги") end return r
 end)
 local glossary={help="помощь",base="база",food="еда",wood="древесина",gold="золото",night="ночь",light="свет",caves="пещеры",winter="зима",spring="весна",summer="лето",autumn="осень",here="здесь",come="иди сюда",run="беги",boss="босс",hounds="гончие",beefalo="бифало",fire="огонь",heal="лечить",thanks="спасибо",revive="воскресить",where="где",need="нужно",meat="мясо",please="пожалуйста",flint="кремень",spider="паук",yes="да",no="нет"}
 local marked,translate={},false
 panel("chat","Разговоры","featherpencil","Нажмите, чтобы закрепить реплику на сессию",function()
  local r={row("Английские слова",translate and "С подсказками" or "Оригинал",function() translate=not translate end)}
  local function line(s,pin)
   local show=translate and s:gsub("%a+",function(t) return glossary[t:lower()] or t end) or s
   r[#r+1]=row(show,pin and "Открепить" or "Закрепить",function()
    if pin then table.remove(marked,pin) else table.insert(marked,1,s) if #marked>8 then table.remove(marked) end end
   end)
  end
  for i,s in ipairs(marked) do line(s,i) end
  local hist=ChatHistory
  local n=hist and hist.history and #hist.history or 0
  for j=n,math.max(1,n-29),-1 do
   local e=call(hist,"GetChatMessageAtIndex",j)
   if e and type(e.message)=="string" then line(e.message) end
  end
  if #r==1 then r[2]=row("Нет доступных сообщений") end return r
 end)
 local confirm=0
 panel("system","Сеанс","gears","Доступ и диагностика",function()
  local r={row("Мир",A.host and "Хост" or "Клиент"),row("Команды",#A.modules),
   row("Мобильная консоль","Открыть",function()
    local ok,screen=pcall(require,"screens/consolescreen_mobile")
    if ok and TheFrontEnd then A.menu(false) TheFrontEnd:PushScreen(screen()) else A.note("Консоль недоступна") end
   end)}
  if A.host and type(c_save)=="function" then r[#r+1]=row("Сохранить мир",confirm>A.now and "Подтвердить" or "Запрос",function()
   if confirm>A.now then confirm=0 c_save() A.note("Сохранение запрошено") else confirm=A.now+5 end
  end) end
  r[#r+1]=row("Выгрузить NOCTURNE","Остановить",function() A.shutdown() end)
  return r
 end)
end

end)()
F.extras=(function()
-- Сеансовые инструменты. Не подменяем методы классов игры.
return function(A)
 local p,w,ask=A.p,A.world,A.call
 local function line(t,v,f) return {text=t,value=v,tap=f} end
 local function panel(id,title,icon,desc,rows,tick,stop,interval)
  A.add{id=id,title=title,group="Мир",icon=icon,desc=desc,rows=rows,tick=tick,stop=stop,
   priority=id=="music" and 1 or 60,interval=interval or 1,oneshot=true}
 end
 local snow,filter=false,false
 local function reset()
  if snow and type((w.state or {}).snowlevel)=="number" then ask(w.Map,"SetOverlayLerp",w.state.snowlevel) end
  if filter then ask(p.components and p.components.playervision,"UpdateCCTable") end
  snow,filter=false,false
 end
 local function snowTap()
  local s=(w.state or {}).snowlevel
  if not (w.Map and w.Map.SetOverlayLerp and type(s)=="number") then return A.note("Нет данных о снеге") end
  w.Map:SetOverlayLerp(snow and s or 0) snow=not snow
 end
 local function tintTap()
  local v=p.components and p.components.playervision
  if not (v and v.UpdateCCTable and PostProcessor and PostProcessor.SetColourCubeLerp) then return A.note("Фильтр недоступен") end
  if filter then v:UpdateCCTable() else PostProcessor:SetColourCubeLerp(1,0) end
  filter=not filter
 end
 A.cleanup(reset)
 panel("tints","Светофильтры","molehat","Разовое изменение. Игра может обновить эффект",function()
  return {line("Снег на поверхности",snow and "Вернуть" or "Убрать",snowTap),
   line("Оттенок очков",filter and "Вернуть" or "Ослабить",tintTap),line("Вернуть оба эффекта","Сброс",reset)}
 end)
 local limit,played=3,0
 panel("music","Патефон","phonograph","Повтор записи в радиусе 8 единиц у хоста",function()
  return {line("Повторов за сеанс",limit,function() limit=limit%5+1 end),line("Повторено",played)}
 end,function()
  if not A.host then return "ошибка","Нужен локальный хост" end
  for _,e in ipairs(A.find(8)) do
   if e.prefab=="phonograph" and ask(e.components and e.components.machine,"IsOn") then
    local song=ask(e,"GetRecordSong")
    local emitter=e.SoundEmitter
    if song and ask(emitter,"PlayingSound","ragtime")==false and emitter.PlaySound then
     A.claim(.5) emitter:PlaySound(song,"ragtime") played=played+1
     if played>=limit then return "завершён","Лимит повторов" end
    end
    return "работает","Пластинка выбрана",played/limit
   end
  end
  return "ожидает","Включите патефон"
 end,function() played=0 end,2)
 local state,expires
 local function confirm(k,f)
  return function()
   if state==k and expires>A.now then state=nil f()
   else state=k expires=A.now+5 A.note("Коснитесь повторно в течение 5 секунд") end
  end
 end
 local function backup()
  local raw=require("json").encode(A.cfg)
  assert(#raw<120000)
  TheSim:SetPersistentString("nct_backup",raw,false,function(ok)
   if ok==false then A.note("Ошибка записи") return end
   TheSim:GetPersistentString("nct_backup",function(o,s) if o and s==raw then A.note("Копия проверена") else A.note("Ошибка чтения") end end)
  end)
 end
 local function restore()
  TheSim:GetPersistentString("nct_backup",function(ok,s)
   if A.closed or p~=ThePlayer then return end
   local good,data=pcall(function() return ok and type(s)=="string" and #s<120000 and require("json").decode(s) end)
   if not good or type(data)~="table" then A.note("Нет исправной копии") return end
   local function swap(o,code)
    if A.closed or p~=ThePlayer then return end
    local start=o and type(code)=="string" and loadstring(code)
    if not start then A.note("Установите локальный запуск") return end
    TheSim:SetPersistentString("nocturne1_cfg",s,false,function(saved)
     if A.closed or p~=ThePlayer then return end
     if saved==false then A.note("Ошибка восстановления") return end
     A.cfg=data A.shutdown() start()
    end)
   end
   TheSim:GetPersistentString("nct_run",swap)
  end)
 end
 panel("archive","Архив профилей","papyrus","Копия на этом устройстве. Подтвердите повторно",function()
  local function opt(k,t,f) return line(t,state==k and expires>A.now and "Подтвердить" or "Выбрать",confirm(k,f)) end
  return {opt("save","Заменить копию настроек",backup),opt("load","Восстановить и перезапустить",restore),
   opt("log","Очистить журнал мода",function() A.logs={} end)}
 end)
 local function survey()
  local t={}
  for _,e in ipairs(A.find(25)) do
   if e.prefab and not A.protected(e) and ask(e,"HasTag","_inventoryitem") and not ask(e,"HasTag","irreplaceable") then
    t[e.prefab]=(t[e.prefab] or 0)+A.count(e)
   end
  end
  local keys={} for k in pairs(t) do keys[#keys+1]=k end table.sort(keys)
  local r={line("Предметы на земле",#keys.." видов")}
  for _,k in ipairs(keys) do r[#r+1]={text=A.name(k),icon=k,value=t[k].." · защитить",tap=function() A.cfg.pins[k]=true end} end
  return r
 end
 panel("survey","Осмотр поляны","eyebrellahat","В радиусе 25. Касание защищает тип вещи",survey)
 local selected
 local function pick(k) return function() selected={id=k,untilTime=A.now+5} A.note("Подтвердите кнопкой запуска") end end
 panel("sandbox","Испытания","moonrockidol","Только свой тестовый мир. Созданные объекты остаются",function()
  local out={line("Локальный хост",A.host and "Да" or "Нет")}
  if A.host then
   out[#out+1]=line("Бифало без приручения","Создать",pick("beefalo"))
   out[#out+1]=line("Колокольчик","Выдать",pick("beef_bell"))
   out[#out+1]=line("Седло","Выдать",pick("saddle_basic"))
   out[#out+1]=line("Лунный идол","Выдать",pick("moonrockidol"))
   local b=p.components and p.components.builder
   if b and type(b.freebuildmode)=="boolean" then out[#out+1]=line("Свободное создание",b.freebuildmode and "Отключить" or "Включить",pick("free")) end
  end
  if selected and selected.untilTime>A.now then table.insert(out,1,line("Ожидает запуска",selected.id=="free" and "Создание" or A.name(selected.id))) end
  return out
 end,function()
  if not A.host or not selected or A.now>=selected.untilTime then return "ошибка","Выберите действие у хоста" end
  local k=selected.id selected=nil A.claim(1)
  if k=="free" then
   local b=p.components and p.components.builder
   if not b or type(b.freebuildmode)~="boolean" then return "ошибка","Нет строителя" end
   b.freebuildmode=not b.freebuildmode
  elseif k=="beefalo" and c_spawn then c_spawn(k,1)
  elseif k~="beefalo" and c_give then c_give(k,1)
  else return "ошибка","Нет доступа к команде" end
  return "завершён","Запрос передан игре"
 end,function() selected=nil end)
end

end)()
F.route=(function()
-- DST NOCTURNE. Маршруты и спутники. Только собственный игрок.
return function(A)
    local p=A.p
    local call=A.call
    local R,W,D,E="работает","ожидает","завершён","ошибка"
    if type(A.cfg.path)~="table" then A.cfg.path={} end
    local cfg=A.cfg.path
    local function get(k,values)
        for i,v in ipairs(values) do if v==cfg[k] then return v,i end end
        return values[1],1
    end
    local function choice(k,label,values,labels,change)
        local v,i=get(k,values)
        return {text=label,value=labels and labels[i] or tostring(v),tap=function()
            cfg[k]=values[i%#values+1]
            if change then change() end
        end}
    end
    local function valid(e) return call(e,"IsValid")==true end
    local function tag(e,k) return call(e,"HasTag",k)==true end
    local function visible(e)
        return valid(e) and call(e.entity,"IsVisible")==true and not (tag(e,"INLIMBO") or tag(e,"burning") or tag(e,"smolder") or tag(e,"NOCLICK"))
    end
    local function controller() return p.components and p.components.playercontroller end
    local function inv() return p.replica and p.replica.inventory end
    local function distance(e) return call(p,"GetDistanceSqToInst",e) or math.huge end
    local function fighting()
        return tag(p,"attack") or call(p.sg,"HasStateTag","attack") or call(p.sg,"HasStateTag","abouttoattack")
    end
    local function hook(m,obj,key,build)
        if type(obj)~="table" or type(obj[key])~="function" then return false end
        local old,orig=rawget(obj,key),obj[key]
        local w=build(orig)
        obj[key]=w
        m.hooks[#m.hooks+1]=function()
            if obj[key]==w then obj[key]=old end
        end
        return true
    end
    local function unhook(m)
        for _,undo in ipairs(m.hooks or {}) do undo() end
        m.hooks={}
    end
    local function stick() return p.HUD and p.HUD.controls and p.HUD.controls.virtualstick end
    local function zero(m)
        local s=m.stick
        if s and s.touchID==nil and m.sent and s.dirX==m.x and s.dirY==m.y then s.dirX,s.dirY,s.length=0,0,0 end
        m.sent=nil
    end
    local function abort(m,reason)
        zero(m)
        m.endReason=reason
        m.lease=0
        m.x=nil;m.y=nil
    end
    local function sample(m,s)
        if not m.enabled or m.endReason or not m.lease then return end
        local now=GetTime()
        if A.closed or A.paused or m.paused or A.menuOpen or s~=stick() or ThePlayer~=p or now>m.lease
          or tag(p,"playerghost") or tag(p,"dead") or fighting() or call(p,"GetBufferedAction")
          or call(controller(),"IsBusy") or call(controller(),"IsEnabled")==false or call(inv(),"GetActiveItem")
          or (TheFrontEnd and call(TheFrontEnd,"GetActiveScreen")~=p.HUD) then
            abort(m,"Управление возвращено");return
        end
        if s.touchID~=nil then
            if m.sent then abort(m,"Ручное управление");return end
            if type(s.dirX)=="number" and type(s.dirY)=="number" and (s.length or 0)>.3 then
                local len=math.sqrt(s.dirX^2+s.dirY^2)
                if len>.01 then m.x,m.y=s.dirX/len,s.dirY/len end
            else m.x,m.y=nil,nil end
        elseif m.x then
            m.deadline=m.deadline or (now+m.duration)
            if now>=m.deadline then abort(m,"Отрезок пройден");return end
            s.dirX,s.dirY,s.length=m.x,m.y,1
            m.sent=true
        end
    end
    local lengths={5,10,15,3}
    A.add{id="autorun",oneshot=true,title="Короткий пробег",group="Путь",icon="walking_stick",priority=85,interval=.25,
        allowWalk=true,allowRide=true,
        desc="Закройте меню. Направьте стик и отпустите. Для остановки коснитесь его снова. Обхода опасностей нет.",
        rows=function() return {choice("span","Секунд на отрезок",lengths),
            {text="Виртуальный стик",value=stick() and "Есть" or "Недоступен"}} end,
        start=function(m)
            m.stick=stick();m.duration=get("span",lengths);m.hooks={}
            m.lease=nil;m.deadline=nil;m.endReason=nil;m.wait=A.now+25
            m.ready=hook(m,m.stick,"OnUpdate",function(orig)
                return function(self,...)
                    orig(self,...)
                    if m.stick==self then
                        local ok=pcall(sample,m,self)
                        if not ok then abort(m,"Сбой стика") end
                    end
                end
            end)
        end,
        stop=function(m)
            abort(m,"Остановка");unhook(m);m.stick=nil
        end,
        tick=function(m)
            if not m.ready or stick()~=m.stick then return E,"Стик недоступен" end
            if m.endReason then return D,m.endReason end
            if not m.deadline and A.now>m.wait then return D,"Время выбора истекло" end
            if A.menuOpen then return W,"Закройте меню" end
            if fighting() then return D,"Начался бой" end
            m.lease=A.now+.6
            if not m.x then return W,"Задайте направление" end
            A.claim(.55)
            if not m.deadline then return W,"Отпустите стик" end
            return R,"Осталось "..math.max(0,math.ceil(m.deadline-A.now)).." с",math.min(1,math.max(0,1-(m.deadline-A.now)/m.duration))
        end}

    -- Use only actions returned by the native picker, never execute a remote string.
    local function scene(e,id)
        if not (ACTIONS and ACTIONS[id]) then return end
        local l,r=call(controller(),"GetSceneItemControllerAction",e)
        if l and l.target==e and l.action==ACTIONS[id] then return l,false end
        if r and r.target==e and r.action==ACTIONS[id] then return r,true end
        local a=call(controller(),"GetActionButtonAction",e)
        if a and a.target==e and a.action==ACTIONS[id] then return a,false,true end
    end
    local function dispatch(a,alt,button)
        local pc=controller()
        if not pc or not a or A.protected(a.target) or (a.invobject and A.protected(a.invobject)) then return false end
        A.claim(.85)
        if A.host then
            if pc.DoAction then return pc:DoAction(a)~=false end
        elseif button then
            if not pc.RemoteActionButton then return false end
            if not pc.locomotor then
                if a.action.pre_action_cb then a.action.pre_action_cb(a) end
                return pc:RemoteActionButton(a,true)~=false
            elseif A.guard and call(pc,"CanLocomote") and pc.locomotor.PreviewAction then
                local current=A.guard(a.target)
                local sent=false
                a.preview_cb=function()
                    if sent or not current() or not valid(a.target) or A.protected(a.target)
                      or (a.invobject and A.protected(a.invobject)) then return end
                    sent=true
                    pc:RemoteActionButton(a,true)
                end
                return pc.locomotor:PreviewAction(a,true)~=false
            end
        elseif RPC and SendRPCToServer then
            local method=RPC[alt and "ControllerAltActionButton" or "ControllerActionButton"]
            if method then return SendRPCToServer(method,a.action.code,a.target,true,a.action.canforce and true or nil,a.action.mod_name)~=false end
        end
        return false
    end
    local function nutrient(e)
        if not A.host or not ACTIONS or not ACTIONS.FERTILIZE then return end
        for _,item in ipairs(A.items()) do
            if item.prefab=="poop" and not A.protected(item) then
                local a=call(controller(),"GetItemUseAction",item,e)
                if a and a.target==e and a.action==ACTIONS.FERTILIZE and a.invobject==item then return a end
            end
        end
    end
    local function candidate(e,k)
        if not visible(e) or A.protected(e) or tag(e,"heavy") or tag(e,"irreplaceable") or tag(e,"player") then return end
        if k=="FERTILIZE" then return nutrient(e) end
        if k=="PICK" and e.prefab=="rock_avocado_bush" and
           not (call(e.AnimState,"IsCurrentAnimation","idle3") or call(e.AnimState,"IsCurrentAnimation","grow2")) then return end
        return scene(e,k)
    end
    local modes={"PICKUP","PICK","FERTILIZE"}
    local ranges={5,3,7,10}
    local limits={6,3,10,15}
    local function clear(m)
        m.plan={};m.pending=nil;m.ok=0;m.skip=0;m.step=1
    end
    local function snapshot(m)
        clear(m)
        m.k=get("activity",modes)
        m.radius=get("area",ranges)
        if m.k=="FERTILIZE" and not A.host then A.note("Для удобрения нужен хост");return end
        local list={}
        for _,e in ipairs(A.find(m.radius)) do
            if visible(e) and e~=p then list[#list+1]=e end
        end
        table.sort(list,function(a,b) return distance(a)<distance(b) end)
        for i=1,math.min(64,#list) do
            local e=list[i]
            if candidate(e,m.k) then
                m.plan[#m.plan+1]={e=e,name=A.name(e),take=true}
                if #m.plan>=get("batch",limits) then break end
            end
        end
        m.expiry=A.now+60
        if #m.plan==0 then A.note("В зоне нет доступных действий") end
    end
    local function quantity(k)
        local n=0
        for _,e in ipairs(A.items()) do if e.prefab==k then n=n+A.count(e) end end
        return n
    end
    A.add{id="queue",oneshot=true,title="Очередь дел",group="Путь",icon="poop",interval=.5,priority=48,
        desc="Создайте список, исключите лишнее и запустите. Для удобрения нужен навоз у хоста.",
        rows=function(m)
            local function change() clear(m) end
            local t={{text="Результат · пропущено",value=(m.ok or 0).." · "..(m.skip or 0)}}
            if not m.enabled then
                t[#t+1]=choice("activity","Действие",modes,{"Поднять","Собрать","Удобрить"},change)
                t[#t+1]=choice("area","Радиус",ranges,nil,change)
                t[#t+1]=choice("batch","До целей",limits,nil,change)
                t[#t+1]={text="Составить список",value="На минуту",tap=function() if not m.enabled then snapshot(m) end end}
            end
            for i,v in ipairs(m.plan or {}) do
                local q=v
                t[#t+1]={text=i..". "..q.name,value=q.take and "Включено" or "Пропуск",
                    tap=not m.enabled and function() if not m.enabled then q.take=not q.take end end or nil}
            end
            return t
        end,
        stop=function(m) m.plan={};m.pending=nil end,
        tick=function(m)
            if not m.plan or #m.plan==0 then return D,"Сначала составьте список" end
            if A.now>m.expiry or fighting() then return D,"План прерван" end
            local ratio=(m.step-1)/#m.plan
            local q=m.plan[m.step]
            if not q then return D,"Выполнено "..m.ok.." · пропуск "..m.skip,1 end
            local e=q.e
            if m.pending then
                local result=false
                if m.k=="FERTILIZE" then result=quantity("poop")<m.before
                elseif m.k=="PICKUP" then result=quantity(q.key)>m.before
                else result=valid(e) and not tag(e,"pickable") and m.pickable end
                if result then m.ok=m.ok+1
                elseif A.now>m.pending then return E,"Проверьте · "..q.name,ratio
                else A.claim(.7);return W,"Проверяю · "..q.name,ratio end
                m.pending=nil;m.step=m.step+1
                return R,"Готово · "..q.name,m.step/#m.plan>1 and 1 or (m.step-1)/#m.plan
            end
            if m.k~="FERTILIZE" and call(inv(),"IsFull")~=false then return D,"Проверьте место" end
            if q.take and valid(e) and distance(e)<=m.radius^2 then
                local a,b,c=candidate(e,m.k)
                if a then
                    q.key=e.prefab
                    m.before=quantity(m.k=="FERTILIZE" and "poop" or q.key)
                    m.pickable=tag(e,"pickable")
                    if dispatch(a,b,c) then
                        m.pending=A.now+7
                        return R,q.name,ratio
                    end
                end
            end
            m.step=m.step+1;m.skip=m.skip+1
            return W,"Пропуск · "..q.name,ratio
        end}

    local function bonded(b)
        if not b or b.prefab~="beefalo" then return false end
        local I=p.components and p.components.inventory
        if call(I,"FindItem",function(i) return call(i,"GetBeefalo")==b end) then return true end
        for _,it in ipairs(A.items()) do if call(it,"GetBeefalo")==b then return true end end
        return false
    end
    -- Перехват только метода локального экземпляра. Серверная таблица ACTIONS не изменяется.
    A.add{id="guard",title="Своих не трогать",group="Путь",icon="beef_bell",passive=true,
        desc="Защита при действии через контроллер. Не перехватывает прямые сетевые команды.",
        rows=function(m)
            return {
                choice("protectBeef","Связанный бифало",{true,false},{"Беречь","Пропускать"}),
                choice("protectAbby","Абигейл у Венди",{true,false},{"Беречь","Пропускать"}),
                {text="Остановлено",value=m.blocked or 0},
                {text="Бифало требует видимой связи"}
            }
        end,
        start=function(m)
            local pc=controller()
            m.hooks={};m.pc=pc;m.blocked=0
            m.ready=hook(m,pc,"DoAction",function(orig)
                return function(self,a,...)
                    if self==pc and ThePlayer==p and m.enabled and not m.paused and not A.paused
                      and not A.closed and ACTIONS and ACTIONS.ATTACK and type(a)=="table" and a.action==ACTIONS.ATTACK
                      and (not a.doer or a.doer==p) and a.target then
                        local e=a.target
                        if (cfg.protectAbby~=false and p.prefab=="wendy" and e.prefab=="abigail")
                          or (cfg.protectBeef~=false and bonded(e)) then
                            m.blocked=m.blocked+1
                            if not m.last or A.now-m.last>1 then A.note("Защита · "..A.name(e));m.last=A.now end
                            return false
                        end
                    end
                    return orig(self,a,...)
                end
            end)
        end,
        stop=function(m) unhook(m);m.pc=nil end,
        tick=function(m)
            if not m.ready or controller()~=m.pc or not (ACTIONS and ACTIONS.ATTACK) then return E,"Контроллер недоступен" end
            return R,"Остановлено · "..m.blocked
        end}

    local function mount()
        return call(p.components and p.components.rider,"GetMount") or call(p.replica and p.replica.rider,"GetMount")
    end
    local function clearPost(m)
        m.riding=nil;m.beef=nil;m.post=nil;m.timeout=nil;m.expires=nil
    end
    local function nearest(m)
        local best,dist
        for _,h in ipairs(A.find(6)) do
            if tag(h,"hitcher") and visible(h) and h.components and h.components.hitcher then
                local d=distance(h)
                if d<=36 and (not dist or d<dist) and scene(h,"HITCHUP") then best=h;dist=d end
            end
        end
        return best
    end
    A.add{id="hitch",group="Путь",title="Коновязь",icon="saddle_basic",interval=.5,priority=51,allowRide=true,
        desc="После спешивания привязать своего бифало. Без кормления и автопосадки.",
        rows=function(m)
            local b=mount() or m.beef
            return {{text="Режим",value=A.host and "Хост" or "Нужен хост"},
                {text="Связь с колокольчиком",value=b and (bonded(b) and "Есть" or "Не видна") or "Нет бифало"},
                {text="До столба",value="До 6 ед."},
                {text="После спешивания",value="Одна попытка"}}
        end,
        start=clearPost,stop=clearPost,
        tick=function(m)
            if not A.host then return E,"Нужен локальный хост" end
            if fighting() then clearPost(m);return W,"Идёт бой" end
            local b=mount()
            if b then
                clearPost(m)
                if not bonded(b) then return W,"Нет связи с колокольчиком" end
                m.riding=b;m.stamp=A.now
                return R,"Верхом"
            end
            if m.riding then
                if A.now-m.stamp>3 then clearPost(m);return W,"Спешивание пропущено" end
                m.beef=m.riding;m.riding=nil;m.expires=A.now+4
            end
            b=m.beef
            if not b then return W,"Ожидание поездки" end
            local link=b.components and b.components.hitchable
            if not valid(b) or not bonded(b) or not link or not link.GetHitch then
                clearPost(m);return W,"Не удалось проверить связь"
            end
            if call(link,"GetHitch") then clearPost(m);return D,"Бифало привязан",1 end
            if m.timeout then
                if A.now>m.timeout then return E,"Привязь не подтверждена" end
                A.claim(.55);return W,"Проверяю привязь"
            end
            if A.now>m.expires or distance(b)>64 then return D,"Столб недоступен" end
            local post=nearest(m)
            if not post then return W,"Нет доступного столба" end
            local a,r,c=scene(post,"HITCHUP")
            if not a or not dispatch(a,r,c) then return E,"Игра отклонила действие" end
            m.timeout=A.now+5
            return R,"Запрос отправлен"
        end}
end

end)()
F.range=(function()
-- NOCTURNE / проекции. Экранные метки не принимают касания.
return function(A)
 local p=A.p
 local cfg=type(A.cfg.range)=='table' and A.cfg.range or {}
 A.cfg.range=cfg
 local sea={oceantreenut=true,underwater_salvageable=true,oceantree=true,oceantree_pillar=true,winch=true}
 local style={fig={1,.52,.52},bright={.49,.96,.72},lock={.99,.65,.25},near={.35,.93,.87}}
 local function controller() return p.components and p.components.playercontroller end
 local function visible(m)
  local screen=A.call(TheFrontEnd,'GetActiveScreen')
  return not A.closed and ThePlayer==p and m.enabled and not m.paused and not A.paused
    and m.state~='приостановлен' and not A.call(p,'HasTag','playerghost') and (not screen or screen==p.HUD)
 end
 local function dispose(m)
  if m.root then A.call(m.root,'Kill') end
  m.root=nil;m.dots=nil;m.points=nil;m.update=nil;m.used=nil;m.total=nil
  for _,h in ipairs(m.hooks or {}) do A.call(h,'Remove') end
  m.hooks=nil;m.select=nil;m.pending=nil
 end
 local layers={}
 A.rangeFrame=function()
  for _,m in ipairs(layers) do
   if m.root and not visible(m) then m.root:Hide() end
  end
 end
 local function project(m,points)
  local controls=p.HUD and p.HUD.controls
  local origin=A.call(controls,'GetWorldPosition')
  local scale=A.call(controls,'GetWorldScale') or A.call(controls,'GetScale')
  local sw,sh=A.call(TheSim,'GetScreenSize')
  if not (origin and origin.x and origin.y and scale and scale.x and scale.x>0 and sw and sh and TheSim.GetScreenPos) then
   if m.root then m.root:Hide() end
   return false
  end
  if not m.root then
   m.root=controls:AddChild(require('widgets/widget')('Nocturne_'..m.id))
   A.call(m.root,'MoveToBack')
   m.root:SetClickable(false);m.dots={};m.used=0
  end
  local xscale,yscale=scale.x,scale.y or scale.x
  if yscale==0 then m.root:Hide();return false end
  local size=math.max(3,math.min(8,sh/180))/xscale
  local used=0
  for _,q in ipairs(points) do
   local x,y=A.call(TheSim,'GetScreenPos',q[1],q[2],q[3])
   if x and y and x>0 and y>0 and x<sw and y<sh then
    used=used+1
    local dot=m.dots[used]
    if not dot then
     dot=m.root:AddChild(require('widgets/image')('images/global.xml','square.tex'))
     dot:SetClickable(false);m.dots[used]=dot
    end
    local tint=style[q[4] or m.id]
    if dot._color~=tint then dot:SetTint(tint[1],tint[2],tint[3],.86);dot._color=tint end
    if dot._diameter~=size then dot:ScaleToSize(size,size);dot._diameter=size end
    dot:SetPosition((x-origin.x)/xscale,(y-origin.y)/yscale,0)
    if used>m.used then dot:Show() end
   end
  end
  for i=used+1,m.used do m.dots[i]:Hide() end
  m.used=used;m.root:Show()
  return true
 end
 local function circles(m)
  local moon=m.id=='bright'
  local x,_,z=p.Transform:GetWorldPosition()
  local centers={}
  for _,e in ipairs(A.find(moon and 60 or 35)) do
   if (moon and A.call(e,'HasTag','lunarthrall_plant') or not moon and sea[e.prefab]) and A.call(e,'IsValid') then
    local ex,_,ez=e.Transform:GetWorldPosition()
    centers[#centers+1]={x=ex,z=ez,d=(ex-x)^2+(ez-z)^2}
   end
  end
  table.sort(centers,function(a,b) return a.d<b.d end)
  local pts={}
  local groups=math.min(4,#centers)
  local n=groups>0 and math.floor((cfg.sparse and 36 or 72)/groups) or 0
  local r=moon and 30 or 2
  for i=1,groups do
   local e=centers[i]
   for j=0,n-1 do
    local angle=j*math.pi*2/n
    local u,v=e.x+r*math.cos(angle),e.z+r*math.sin(angle)
    local inside=false
    if moon then
     for k=1,math.min(16,#centers) do
      local other=centers[k]
      if k~=i and (u-other.x)^2+(v-other.z)^2<r*r-.001 then inside=true;break end
     end
    end
    if not inside then pts[#pts+1]={u,0,v} end
   end
  end
  m.points=pts;m.total=#centers;m.update=A.now+(cfg.sparse and 2 or 1)
 end
 local function boundary(m)
  local pc=controller()
  if not visible(m) or not cfg[m.id] and not (pc and (pc.placer or pc.deployplacer)) then
   if m.root then m.root:Hide() end
   m.update=nil;return 'ожидает','При размещении'
  end
  if not m.update or A.now>=m.update then circles(m) end
  if m.total==0 then
   if m.root then m.root:Hide() end
   return 'ожидает','Нет объектов рядом'
  end
  if not project(m,m.points) then return 'ожидает','Нет проекции экрана' end
  return 'готов','Контуры '..math.min(m.total,4)..' из '..m.total
 end
 for _,d in ipairs({{'bright','Лунная граница','lunarplant_husk','30 ед.','Лунные растения'},
                    {'fig','Морской сад','fig','2 ед.','Деревья, орехи, лебёдки'}}) do
  local radius,targets=d[4],d[5]
  local m={id=d[1],title=d[2],icon=d[3],desc='Ориентир для размещения',group='Обзор',passive=true,
   interval=.25,tick=boundary,stop=dispose,rows=function(m)
    return {
     {text='Видимость',value=cfg[m.id] and 'Всегда' or 'При установке',tap=function() cfg[m.id]=not cfg[m.id];m.update=nil end},
     {text='Радиус контура',value=radius},
     {text=targets,value='До 4 рядом'},
     {text='Оба контура',value=cfg.sparse and 'Экономно' or 'Подробно',tap=function() cfg.sparse=not cfg.sparse;m.update=nil end},
     {text='Допустимость проверит игра'}
    }
   end}
  layers[#layers+1]=m;A.add(m)
 end

 -- Только короткий одиночный тап в мире при штатной фиксации цели.
 local function bind(m)
  local input=TheInput
  if not (input and input.GetHUDEntityAtPoint and input.AddTouchStartHandler and input.AddTouchEndHandler
   and TheSim and TheSim.ProjectScreenPos) then A.note('Выбор касанием недоступен');return end
  local down
  local function clear(x,y)
   local ok,hit=pcall(input.GetHUDEntityAtPoint,input,x,y)
   return ok and not hit
  end
  local a=A.call(input,'AddTouchStartHandler',function(id,x,y)
   if not m.select or not visible(m) or not x or not y then return end
   if down and A.now-down.at<1 then down=nil;return end
   down=clear(x,y) and {id=id,x=x,y=y,t=GetTime(),at=A.now} or nil
  end)
  local b=A.call(input,'AddTouchEndHandler',function(id,x,y)
   local d=down;down=nil
   if not d or id~=d.id or not x or not y or not m.select or not visible(m) then return end
   local now=GetTime()
   local _,h=A.call(TheSim,'GetScreenSize')
   if now-d.t>.35 or (x-d.x)^2+(y-d.y)^2>((h or 900)*.022)^2 or not clear(x,y) then return end
   local wx,_,wz=A.call(TheSim,'ProjectScreenPos',x,y)
   if wx and wz then m.pending={x=wx,z=wz,at=now} end
  end)
  if not (a and b and a.Remove and b.Remove) then
   A.call(a,'Remove');A.call(b,'Remove');A.note('Обработчики недоступны');return
  end
  m.hooks={a,b};m.select=true
 end
 local function pointer(m)
  local pc=controller()
  local tap=m.pending;m.pending=nil
  if not visible(m) or not A.call(pc,'IsControllerTargetLocked') then
   if m.root then m.root:Hide() end
   return 'ожидает','Зафиксируйте цель'
  end
  local combat=p.replica and p.replica.combat
  if tap and m.select and A.now-tap.at<.5 and not pc.directwalking and not pc.dragwalking and not pc.placer
    and not pc.deployplacer and not A.call(pc,'IsBusy') and not A.call(p.replica and p.replica.inventory,'GetActiveItem') then
   local best,dist=nil,9
   for _,e in ipairs(A.call(TheSim,'FindEntities',tap.x,0,tap.z,3,{'_combat'},{'INLIMBO','player','NOCLICK'}) or {}) do
    if e~=p and A.call(e,'IsValid') and not A.call(e,'HasTag','player') and A.call(combat,'CanTarget',e) then
     local x,_,z=e.Transform:GetWorldPosition()
     local d=(tap.x-x)^2+(tap.z-z)^2
     if d<dist then best,dist=e,d end
    end
   end
   if best then pc.controller_attack_target=best end
  end
  local target=A.call(pc,'GetControllerAttackTarget')
  if not A.call(target,'IsValid') then
   if m.root then m.root:Hide() end
   return 'ожидает','Нет цели'
  end
  local x,y,z=p.Transform:GetWorldPosition()
  local a,_,b=target.Transform:GetWorldPosition()
  local dx,dz=a-x,b-z
  local d=math.sqrt(dx*dx+dz*dz)
  local r=A.call(combat,'GetAttackRangeWithWeapon')
  local reach=r and r+(A.call(target,'GetPhysicsRadius',0) or 0)
  local tint=reach and d<=reach and 'near' or 'lock'
  local points={}
  for j=1,12 do points[j]={x+dx*j/13,y,z+dz*j/13,tint} end
  if d>.001 and r and not cfg.noArc then
   for j=-3,3 do
    local f,g=math.cos(j*.12)*r/d,math.sin(j*.12)*r/d
    points[#points+1]={x+dx*f-dz*g,y,z+dz*f+dx*g,tint}
   end
  end
  if not project(m,points) then return 'ожидает','Нет проекции экрана' end
  return 'готов',string.format('Дистанция %.1f',d)
 end
 local lock={id='lock',title='Линия цели',icon='compass',desc='Для штатной фиксации',group='Обзор',
  interval=.25,passive=true,tick=pointer,stop=dispose,rows=function(m)
   return {
    {text='Дуга дистанции',value=cfg.noArc and 'Нет' or 'Да',tap=function() cfg.noArc=not cfg.noArc end},
    {text='Смена цели касанием',value=m.select and 'Да' or 'Нет',tap=function()
      if not m.enabled then A.note('Сначала включите линию');return end
      if m.select then
       m.select=nil;m.pending=nil
       for _,h in ipairs(m.hooks) do A.call(h,'Remove') end
       m.hooks=nil
      else bind(m) end
    end},
    {text='Короткое касание мимо меню'},
    {text='Бирюза',value='В пределах'},
    {text='Золото',value='Вне / нет данных'}
   }
  end}
 layers[#layers+1]=lock;A.add(lock)

 -- Предоставляем только значения, объявленные в профиле мобильной игры.
 local function axis()
  local choices=AXISALIGNMENT_VALUES
  if type(choices)~="table" or not Profile or not Profile.GetAxisAlignedPlacementIntervals
    or not Profile.SetAxisAlignedPlacementIntervals or not TUNING then return end
  local index=A.call(Profile,"GetAxisAlignedPlacementIntervals")
  for i,t in ipairs(choices) do
   if type(t)=="table" and t.data~=nil and t.data==index then return choices,i end
  end
 end
 local function apply(v)
  local list=axis()
  if not list then return end
  for _,o in ipairs(list) do
   if o.data==v then
    Profile:SetAxisAlignedPlacementIntervals(v)
    if A.call(Profile,"GetAxisAlignedPlacementIntervals")==v then
     TUNING.AXISALIGNEDPLACEMENTINTERVALS=v
     A.call(p,"PushEvent","refreshaxisalignedplacementintervals")
     return true
    end
   end
  end
 end
 local initial,last
 local function restore()
  local list,i=axis()
  if list and initial~=nil and list[i].data==last then apply(initial) end
  initial=nil;last=nil
 end
 A.cleanup(restore)
 A.add{id="axis",group="Обзор",icon="pitchfork",title="Шаг размещения",
  desc="Выберите шаг до начала строительства",rows=function()
   local list,i=axis()
   if not list then return {{text="Игра не выдала варианты"}} end
   local r={}
   for n,t in ipairs(list) do
    local v=t.data
    if v~=nil then
     r[#r+1]={text=type(v)=="number" and "Шаг "..tostring(v) or "Вариант "..n,
      value=n==i and "Выбран" or "Применить",
      tap=function()
       local a,b=axis()
       if not a then return end
       if last==nil or a[b].data~=last then initial=a[b].data end
       if apply(v) then last=v else A.note("Настройка недоступна") end
      end}
    end
   end
   if initial~=nil then r[#r+1]={text="Исходный шаг",value="Вернуть",tap=restore} end
   return r
  end}
end

end)()
F.heroes=(function()
-- DST NOCTURNE · локальные помощники персонажей
return function(A)
 local p,call=A.p,A.call
 local done,err,wait="завершён","ошибка","ожидает"
 local function row(text,value,tap) return {text=text,value=value,tap=tap} end
 local function comp(e,k) return e and e.components and e.components[k] end
 local function valid(e) return call(e,"IsValid")==true end
 local function pos(e)
  local x,_,z=call(e and e.Transform,"GetWorldPosition")
  if x and z then return x,z end
 end
 local function coord(e)
  local x,z=pos(e)
  if x then return string.format("%.0f / %.0f",x,z) end
  return "Недоступно"
 end
 local function add(m) m.group="Герои";A.add(m) end
 local function manual(id,title,icon,desc,options,execute)
  local target,untilAt
  local function choose(obj)
   return function()
    if A.paused then A.note("Сначала снимите паузу") return end
    target=obj;untilAt=A.now+5
    A.note("Нажмите «Запуск» за 5 секунд")
   end
  end
  add{id=id,title=title,icon=icon,desc=desc,priority=86,oneshot=true,
   rows=function()
    local r=options(choose)
    if target and A.now<=untilAt then table.insert(r,1,row("Подтвердите запуск",math.ceil(untilAt-A.now).." с")) end
    return r
   end,
   stop=function() target=nil end,
   tick=function()
    if not target or A.now>untilAt then return done,"Заново выберите строку" end
    return execute(target)
   end}
 end
 local function inv() return p.replica and p.replica.inventory or comp(p,"inventory") end
 local function inhand() return call(inv(),"GetEquippedItem",EQUIPSLOTS and EQUIPSLOTS.HANDS) end
 local function watches(prefab)
  local r={}
  local i=inv()
  for _,part in ipairs({A.items(),call(i,"GetEquips") or {},call(call(i,"GetOverflowContainer"),"GetItems") or {}}) do
   for _,e in pairs(part) do
    if e.prefab==prefab and valid(e) and call(e,"HasTag","pocketwatch_inactive") and not A.protected(e) then r[#r+1]=e end
   end
  end
  return r
 end
 for _,spec in ipairs({{"watchheal","Часы Ванды","pocketwatch_heal"},{"watchwarp","Шаг назад","pocketwatch_warp"}}) do
  local prefab=spec[3]
  manual(spec[1],spec[2],prefab,"Выберите готовые часы, затем запуск",function(choose)
   if p.prefab~="wanda" then return {row("Только для Ванды")} end
   local l=watches(prefab)
   if not l[1] then return {row("Готовых часов нет")} end
   return {row(A.name(prefab),"Выбрать",choose(l[1])),row("Готово",#l)}
  end,function(t)
   local ok=false
   if p.prefab=="wanda" then for _,e in ipairs(watches(prefab)) do if e==t then ok=true end end end
   local i=inv()
   if not ok or not i or not i.UseItemFromInvTile then return err,"Часы недоступны" end
   A.claim(1)
   if i:UseItemFromInvTile(t)==false then return err,"Отказ" end
   return done,"Активация запрошена"
  end)
 end
 local function pads()
  local l={}
  for e in pairs(call(comp(A.world,"winonateleportpadmanager"),"GetAllWinonaTeleportPads") or {}) do
   if type(e)=="table" and valid(e) then l[#l+1]=e end
  end
  return l
 end
 manual("telebrella","Зонт Виноны","winona_telebrella","Хост · только при одной платформе",function(choose)
  if not A.host or p.prefab~="winona" then return {row("Винона в своём мире")} end
  local l=pads()
  local r={row("Платформы",#l)}
  for _,e in ipairs(l) do r[#r+1]=row(coord(e),#l==1 and "Выбрать" or "Осмотр",#l==1 and choose({e,inhand()}) or nil) end
  return r
 end,function(t)
  local l=pads()
  local h=inhand()
  if not A.host or p.prefab~="winona" or #l~=1 or l[1]~=t[1] or t[2]~=h or not comp(h,"remoteteleporter") or A.protected(h) then return err,"Проверьте зонт и цель" end
  local lo=comp(p,"locomotor")
  if not (lo and lo.PushAction and BufferedAction and ACTIONS and ACTIONS.REMOTE_TELEPORT) then return err,"Нет действия" end
  A.claim(2)
  if lo:PushAction(BufferedAction(p,nil,ACTIONS.REMOTE_TELEPORT,h),true)==false then return err,"Отказ" end
  return done,"Переход запрошен"
 end)
 local length=4
 local function land(x,z) return call(A.world.Map,"IsPassableAtPoint",x,0,z)==true end
 manual("blink","Прыжок посоха","orangestaff","Хост · выберите точку по осям мира",function(choose)
  local x,z=pos(p)
  if not A.host or not x then return {row("Только в своём мире")} end
  local r={row("Длина шага",length,function() length=length%8+2 end)}
  for _,v in ipairs({{1,0,"+X"},{-1,0,"−X"},{0,1,"+Z"},{0,-1,"−Z"}}) do
   local a,b=x+v[1]*length,z+v[2]*length
   local ok=land(a,b)
   r[#r+1]=row(v[3].." · "..string.format("%.1f / %.1f",a,b),ok and "Выбрать" or "Закрыто",ok and choose({a,b,inhand(),x,z}) or nil)
  end
  return r
 end,function(t)
  local x,z=pos(p)
  local h=inhand()
  if not A.host or not x or (x-t[4])^2+(z-t[5])^2>.25 or not land(t[1],t[2]) then return err,"Цель изменилась" end
  if not (h and h==t[3] and h.prefab=="orangestaff" and comp(h,"blinkstaff")) or A.protected(h) then return err,"Проверьте посох" end
  if not (p.PushBufferedAction and BufferedAction and ACTIONS and ACTIONS.BLINK and Vector3) then return err,"Нет действия" end
  A.claim(1)
  if p:PushBufferedAction(BufferedAction(p,nil,ACTIONS.BLINK,h,Vector3(t[1],0,t[2])))==false then return err,"Отказ" end
  return done,"Прыжок запрошен"
 end)
 local function merm(e)
  return valid(e) and type(e.prefab)=="string" and e.prefab:sub(1,4)=="merm"
 end
 local function home(e)
  local f=comp(e,"follower")
  local s=comp(e,"homeseeker")
  local h=s and s.home
  if not merm(e) or not valid(h) or call(e,"IsInLimbo")~=false or not f or not f.GetLeader or f:GetLeader() or call(comp(e,"combat"),"GetTarget") then return end
  if (call(e,"GetDistanceSqToInst",h) or 0)>225 then return h end
 end
 manual("homeward","Домой к болоту","mermhat","Хост · вернуть одного свободного мэрма",function(choose)
  if not A.host then return {row("Только в своём мире")} end
  local r={}
  for _,e in ipairs(A.find(25)) do
   local h=home(e)
   if h then r[#r+1]=row("Дом · "..coord(h),"Выбрать",choose({e,h})) end
  end
  if not r[1] then r[1]=row("Потерявшихся рядом нет") end
  return r
 end,function(t)
  local e,h=t[1],t[2]
  if not A.host or home(e)~=h or (call(p,"GetDistanceSqToInst",e) or math.huge)>625 then return err,"Цель изменилась" end
  local x,z=pos(h)
  if not x or not land(x+2.5,z) or not e.Physics or not e.Physics.Teleport then return err,"Нет места у дома" end
  A.claim(1)
  e.Physics:Teleport(x+2.5,0,z)
  return done,"Проверяйте у дома"
 end)
 add{id="hush",title="Тихая свита",icon="mermhouse_crafted",desc="Хост · прервать реплики мэрмов Вурт",interval=1,
  rows=function() return {row("Действует на спутников"),row("Следующая реплика возможна")} end,
  tick=function()
   local l=comp(p,"leader")
   if p.prefab~="wurt" or not A.host or not l then return done,"Только хост за Вурт" end
   local n=0
   for e in pairs(l.followers or {}) do
    local t=comp(e,"talker")
    if merm(e) and t and t.ShutUp and call(t,"IsTalking")==true then
     if n==0 then A.claim(.25) end
     t:ShutUp() n=n+1
    end
   end
   return "работает","Прервано · "..n
  end}
 local guards={}
 local function guard(obj,key)
  if not obj or type(obj[key])~="function" then return end
  local old=obj[key]
  local function wrap(self,a,...)
   local m=A.by.robotguard
   if m.enabled and not m.paused and not A.paused and not A.closed and p.prefab~="winona" and a and ACTIONS and ACTIONS.PICKUP and a.action==ACTIONS.PICKUP and a.target and a.target.prefab=="winona_storage_robot" then
    A.note("Робот остался на месте") return false
   end
   return old(self,a,...)
  end
  obj[key]=wrap
  guards[#guards+1]=function() if obj[key]==wrap then obj[key]=old end end
 end
 add{id="robotguard",title="Не трогать робота",icon="winona_storage_robot",desc="Не подбирать робота за других героев",
  rows=function() return {row("Проверяется ваш контроллер"),row("Исключение","Винона")} end,
  start=function() guard(comp(p,"playercontroller"),"DoAction") guard(comp(p,"locomotor"),"PushAction") end,
  tick=function() if #guards==0 then return err,"Контроллер недоступен" end return "работает","Защита подбора" end,
  stop=function() for _,f in ipairs(guards) do f() end guards={} end}
 local function wx(e)
  local k=e.prefab or ""
  if k=="wx78_drone_scout_globalicon" then return "Разведчик" end
  if k:match("^wx78_drone_delivery.*_globalicon$") then return "Курьер" end
 end
 local function scan(kind)
  local r,l={},{}
  if p.prefab~="wx78" then return {row("Только для WX-78")},l end
  if kind=="bodies" then r[1]=row("Свободные слоты",call(p.wx78_classified,"GetNumFreeBackupBodies") or "Нет данных") end
  for _,e in ipairs(A.find(56)) do
   if kind=="bodies" and e.prefab=="wx78_backupbody" then
    local uid=call(comp(e,"linkeditem"),"GetOwnerUserID")
    r[#r+1]=row(uid and (uid==p.userid and "Мой корпус" or "Чужой корпус") or "Владелец неизвестен",coord(e))
   elseif kind=="drones" then
    local name=wx(e)
    if name then r[#r+1]=row(name,coord(e)) l[e]=name end
   end
  end
  if not r[1] then r[1]=row("Нет видимых меток") end
  return r,l
 end
 add{id="bodies",title="Корпуса WX-78",icon="wx78_backupbody",desc="Доступные корпуса в радиусе 56",rows=function() return scan("bodies") end}
 local prev
 add{id="drones",title="Сигналы дронов",icon="wx78_drone_scout",desc="Изменения видимых меток в радиусе 56",passive=true,interval=3,
  rows=function() return scan("drones") end,stop=function() prev=nil end,
  tick=function()
   if p.prefab~="wx78" then return done,"Только для WX-78" end
   local _,l=scan("drones")
   local n,added,lost=0,0,0
   for e in pairs(l) do n=n+1 if prev and not prev[e] then added=added+1 end end
   for e in pairs(prev or {}) do if not l[e] then lost=lost+1 end end
   prev=l
   if added+lost>0 then A.note("Метки дронов · +"..added.." / −"..lost) end
   return "работает","Видно · "..n
  end}
end

end)()
F.auto=(function()
-- Автоматика. Все изменения мира проходят через обычные действия игрока.
local function read(o,key,...)
    if o and type(o[key])=="function" then
        local ok,v=pcall(o[key],o,...)
        if ok then return v end
    end
end
local function tag(e,k) return read(e,"HasTag",k)==true end
local function valid(e) return read(e,"IsValid")==true end
local function visible(e)
    return valid(e) and read(e.entity,"IsVisible")==true and not
      (tag(e,"INLIMBO") or tag(e,"burning") or tag(e,"smolder") or tag(e,"irreplaceable") or tag(e,"NOCLICK"))
end
local function rep(e,k) return e and e.replica and e.replica[k] end
local function comp(e,k) return e and e.components and e.components[k] end
local function classified(e,k)
    local i=rep(e,"inventoryitem")
    return read(i and i.classified and i.classified[k],"value")
end
local function percent(e)
    local v=read(comp(e,"fueled"),"GetPercent")
    if type(v)=="number" and v>=0 and v<=1 then return v*100 end
    v=classified(e,"percentused")
    if type(v)=="number" and v>=0 and v<=100 then return v end
end
local function fresh(e)
    if tag(e,"spoiled") or tag(e,"stale") then return end
    local v=read(comp(e,"perishable"),"GetPercent")
    if type(v)=="number" and v>=0 and v<=1 then return v end
    v=classified(e,"perish")
    if v==63 then return 1 end
    if type(v)=="number" and v>=0 and v<=62 then return v/62 end
    if tag(e,"fresh") then return .53 end
end
local function clock(t)
    t=math.max(0,math.ceil(t))
    return string.format("%d:%02d", math.floor(t/60), t%60)
end
local function stack(e) return read(rep(e,"stackable"),"StackSize") or 1 end
local function hasRoom(i)
    return read(i,"IsFull")==false or read(read(i,"GetOverflowContainer"),"IsFull")==false
end
local function matches(a,e,k)
    return a and a.target==e and ACTIONS and ACTIONS[k] and a.action==ACTIONS[k]
end
return function(A)
    local p=A.p
    local W,R,E,D="ожидает","работает","ошибка","завершён"
    local function settings(id)
        local k="way_"..id
        if type(A.cfg[k])~="table" then A.cfg[k]={} end
        return A.cfg[k]
    end
    local function opt(c,k,values)
        for i,v in ipairs(values) do if c[k]==v then return v,i end end
        return values[1],1
    end
    local function choice(c,k,text,values,labels,icon)
        local v,i=opt(c,k,values)
        return {text=text,value=labels and labels[i] or tostring(v),icon=icon,
            tap=function() c[k]=values[i%#values+1] end}
    end
    local yn={"Нет","Да"}
    local function inv() return rep(p,"inventory") end
    local function controller() return comp(p,"playercontroller") end
    local function hand() return EQUIPSLOTS and read(inv(),"GetEquippedItem",EQUIPSLOTS.HANDS) end
    local function items()
        local list={}
        for _,e in ipairs(A.items()) do if valid(e) then list[#list+1]=e end end
        for _,e in pairs(read(read(inv(),"GetOverflowContainer"),"GetItems") or {}) do
            if valid(e) then list[#list+1]=e end
        end
        return list
    end
    local function counts()
        local n={}
        for _,e in ipairs(items()) do n[e.prefab]=(n[e.prefab] or 0)+stack(e) end
        return n
    end
    local function count(k) return counts()[k] or 0 end
    local function alert()
        local e=read(rep(p,"combat"),"GetTarget")
        return tag(p,"attack") or (valid(e) and read(rep(e,"combat"),"GetTarget")==p
            and (read(p,"GetDistanceSqToInst",e) or 0)<36)
    end
    local function line() return read(rep(hand(),"fishingrod"),"GetTarget") end
    local function available(e)
        return valid(e) and not A.protected(e) and read(rep(e,"inventoryitem"),"IsGrandOwner",p)==true
    end
    local function fits(e)
        local q=rep(e,"equippable")
        return EQUIPSLOTS and EQUIPSLOTS.HANDS and available(e) and read(q,"EquipSlot")==EQUIPSLOTS.HANDS
            and (not q.IsRestricted or read(q,"IsRestricted",p)==false)
    end
    local function rpc(k,...)
        if RPC and RPC[k] and type(SendRPCToServer)=="function" then
            return SendRPCToServer(RPC[k],...)~=false
        end
        return false
    end
    local function equip(m,e,msg)
        local h=hand()
        if not fits(e) then return E,"Предмет недоступен" end
        if h and (A.protected(h) or tag(h,"irreplaceable")) then return W,"Предмет в руке защищён" end
        if line() then return W,"Леска в воде" end
        A.claim(1)
        if A.host then
            local i=comp(p,"inventory")
            if not i or not i.EquipActionItem or i:EquipActionItem(e)==false then return E,"Нельзя взять предмет" end
        elseif not rpc("EquipActionItem",e) then return E,"Смена недоступна" end
        m.equip={e=e,by=A.now+3,msg=msg}
        return R,msg
    end
    local function checkEquip(m)
        local q=m.equip
        if hand()==q.e then
            m.equip=nil
            return R,"В руке · "..A.name(q.e)
        end
        if A.now>=q.by then return E,"Смена не подтверждена" end
        A.claim(.55)
        return W,q.msg
    end
    local function action(a)
        local pc=controller()
        A.claim(.8)
        if A.host then
            if pc.locomotor and pc.locomotor.PushAction then return pc.locomotor:PushAction(a,true)~=false end
        elseif pc.RemoteActionButton then
            if not pc.locomotor then
                if a.action.pre_action_cb then a.action.pre_action_cb(a) end
                return pc:RemoteActionButton(a,true)~=false
            elseif read(pc,"CanLocomote") and pc.locomotor.PreviewAction then
                local valid=A.guard(a.target)
                a.preview_cb=function() if valid() then pc:RemoteActionButton(a,true) end end
                return pc.locomotor:PreviewAction(a,true)~=false
            end
        end
        return false
    end

    local lights={lantern=1,torch=2,lighter=3,minerhat=4,nightstick=5,pumpkin_lantern=6}
    local speed=settings("speed")
    local sticks={cane=true,orangestaff=true}
    local function weapon(e)
        return e and not sticks[e.prefab] and not lights[e.prefab] and read(rep(e,"inventoryitem"),"IsWeapon")
            and not (tag(e,"CHOP_tool") or tag(e,"MINE_tool") or tag(e,"DIG_tool") or tag(e,"HAMMER_tool") or tag(e,"rangedweapon"))
    end
    A.add{id="speed",group="Путь",title="Походный шаг",icon="cane",priority=32,interval=.25,allowWalk=true,allowBusy=true,
        desc="Трость на ходу, прежнее оружие при атаке. Инструменты останутся в руке.",
        rows=function(m) return {
            choice(speed,"first","Первый выбор",{"cane","orangestaff"},{"Трость","Посох"}),
            choice(speed,"rest","Вернуть при остановке",{0,1},yn),
            {text="Запомнено",value=valid(m.last) and A.name(m.last) or "Нет"}
        } end,
        start=function(m) m.last=nil;m.equip=nil;m.rest=nil end,
        tick=function(m)
            if m.equip then return checkEquip(m) end
            local pc,h=controller(),hand()
            if not pc or line() then return W,"Руки заняты" end
            if weapon(h) then m.last=h end
            local act=read(p,"GetBufferedAction")
            local attack=tag(p,"attack") or read(p.sg,"HasStateTag","abouttoattack") or (act and ACTIONS and act.action==ACTIONS.ATTACK)
            if act and (not ACTIONS or (not attack and act.action~=ACTIONS.WALKTO)) then return W,"Другое действие" end
            if h and not weapon(h) and not sticks[h.prefab] then return W,"Сохраняю экипировку" end
            local moving=pc.directwalking or pc.dragwalking
            if not moving then m.rest=m.rest or A.now else m.rest=nil end
            if attack or (speed.rest==1 and m.rest and A.now-m.rest>1) then
                if h and sticks[h.prefab] and fits(m.last) then return equip(m,m.last,"Возвращаю оружие") end
                return W,"Нет смены" 
            end
            if not moving or read(pc,"IsBusy") or read(pc,"IsDoingOrWorking") then return W,"Жду движения" end
            if h and sticks[h.prefab] then return R,A.name(h) end
            local best
            for _,e in ipairs(items()) do
                if sticks[e.prefab] and fits(e) then
                    best=e
                    if e.prefab==(speed.first or "cane") then break end
                end
            end
            if not best then return W,"Нет трости или посоха" end
            if not h then m.last=nil end
            return equip(m,best,"Беру "..A.name(best))
        end}

    local swap=settings("swap")
    local function candidates()
        local t={}
        for _,e in ipairs(items()) do if fits(e) then t[#t+1]=e end end
        table.sort(t,function(a,b)
            if a.prefab==b.prefab then return (a.GUID or 0)<(b.GUID or 0) end
            return a.prefab<b.prefab
        end)
        return t
    end
    A.add{id="swap",group="Путь",title="Быстрая смена",icon="axe",priority=82,interval=.25,
        desc="Выберите предмет для руки. Запуск даёт пять секунд на смену.",
        rows=function()
            local t={{text="Выбрано",value=type(swap.pick)=="string" and A.name(swap.pick) or "Нет"}}
            for _,e in ipairs(candidates()) do
                local k=e.prefab
                t[#t+1]={text=A.name(e),icon=k,value="Выбрать",tap=function() swap.pick=k end}
            end
            return t
        end,
        start=function(m) m.equip=nil;m.by=A.now+5;m.pick=swap.pick end,
        tick=function(m)
            if m.equip then
                if hand()==m.equip.e then return D,A.name(hand()) end
                return checkEquip(m)
            end
            if A.now>m.by then return D,"Срок смены истёк" end
            if not m.pick then return D,"Сначала выберите предмет" end
            if hand() and hand().prefab==m.pick then return D,"Уже в руке" end
            for _,e in ipairs(candidates()) do if e.prefab==m.pick then return equip(m,e,"Смена") end end
            return D,"Предмет недоступен"
        end}

    -- Only known recipes with no expected sanity cost enter the shortlist.
    local hc=settings("heal")
    local foods={"potato_cooked","tomato_cooked","trailmix","perogies","fishsticks","dragonpie","waffles","mashedpotatoes","honeyham","honeynuggets","butterflymuffin","fruitmedley","asparagussoup","fishtacos","frogglebunwich"}
    local food={}
    local ok,cook=pcall(require,"cooking")
    local recipes=ok and type(cook)=="table" and cook.recipes or {}
    for i,k in ipairs(foods) do
        local r=(recipes.cookpot or {})[k]
        local hp=r and r.health or (i<=2 and TUNING and TUNING.HEALING_MED)
        if type(hp)=="number" and hp>0 and (not r or (type(r.sanity)=="number" and r.sanity>=0)) then food[k]=hp end
        if hc[k]==nil then hc[k]=i<=3 end
    end
    local low={35,25,45,55}
    local high={70,60,80,90}
    local function plan(cur,max)
        local totals=counts()
        local best,score
        for _,e in ipairs(items()) do
            local k=e.prefab
            if (totals[k] or 0)>opt(hc,"reserve",{1,0,2,3}) and food[k] and hc[k]==true and available(e) then
                local freshness=fresh(e)
                local ed=comp(e,"edible")
                local hp=ed and read(ed,"GetHealth",p) or food[k]
                local san=read(ed,"GetSanity",p)
                local actions=read(comp(p,"playeractionpicker"),"GetInventoryActions",e)
                local a=actions and actions[1]
                local tile=a and ACTIONS and ACTIONS.EAT and a.action==ACTIONS.EAT
                local b=read(controller(),"GetItemSelfAction",e)
                if hp>0 and hp<=max-cur+1 and freshness and freshness>.52 and (not san or san>=0)
                    and (tile or (b and ACTIONS and ACTIONS.EAT and b.action==ACTIONS.EAT)) then
                    local s=math.abs(cur+hp-max*opt(hc,"high",high)/100)+freshness*10
                    if not score or s<score then best={e=e,hp=hp,tile=tile};score=s end
                end
            end
        end
        return best
    end
    A.add{id="heal",group="Путь",title="Бережное лечение",icon="perogies",priority=92,interval=.5,
        desc="Только отмеченная свежая еда без заметной потери лечения. Закреплённое не расходуется.",
        rows=function(m)
            local t={choice(hc,"low","Начинать при %",low),choice(hc,"high","Цель, %",high),
                choice(hc,"reserve","Оставлять каждого вида",{1,0,2,3}),{text="Съедено за сеанс",value=tostring(m.used or 0)}}
            for _,k in ipairs(foods) do
                local n=k
                if food[n] then t[#t+1]={text=A.name(n),icon=n,value=hc[n] and ("+"..math.floor(food[n])) or "Беречь",
                    tap=function() hc[n]=not hc[n] end} end
            end
            return t
        end,
        start=function(m) m.used=0;m.meal=nil;m.cure=false end,
        tick=function(m)
            if p.prefab=="wormwood" or p.prefab=="warly" or p.prefab=="wanda" then return D,"Нужна особая диета" end
            local h=rep(p,"health")
            local cur,max=read(h,"GetCurrent"),read(h,"MaxWithPenalty")
            if not max or max<=0 or not cur or cur<=0 then return W,"Нет показаний здоровья" end
            local frac=cur/max
            if m.meal then
                local q=m.meal
                if count(q.k)<q.before and cur>q.cur then
                    m.meal=nil;m.used=m.used+1
                    return R,"Здоровье +"..math.floor(cur-q.cur),frac
                end
                if A.now>=q.by then return E,"Лечение не подтверждено" end
                A.claim(.7)
                return W,A.name(q.k).." · жду эффекта",frac
            end
            if frac*100<=opt(hc,"low",low) then m.cure=true elseif frac*100>=opt(hc,"high",high) then m.cure=false end
            if not m.cure or line() or alert() then return W,"Здоровье "..math.floor(frac*100).."%",frac end
            local q=plan(cur,max)
            if not q then return W,"Нет подходящей еды",frac end
            local k=q.e.prefab
            local i=inv()
            local use=i and (q.tile and i.UseItemFromInvTile or i.ControllerUseItemOnSelfFromInvTile)
            if not use or (q.tile and not i.UseItemFromInvTile) then return E,"Приём пищи недоступен" end
            local n=count(k)
            if n<=opt(hc,"reserve",{1,0,2,3}) then return W,"Оставляю запас",frac end
            A.claim(1)
            if use(i,q.e)==false then return E,"Еда недоступна" end
            m.meal={k=k,before=n,by=A.now+6,cur=cur}
            return R,A.name(k).." · к цели +"..math.floor(q.hp),frac
        end}

    local lc=settings("light")
    local function inDark()
        local st=A.world.state or {}
        local cave=tag(A.world,"cave")
        local lit=read(p.LightWatcher,"IsInLight")
        if lit==nil then lit=read(p,"IsInLight") end
        if lit~=nil then return not lit end
        return st.isnight and not st.isfullmoon or cave
    end
    local function litItem(e) return e and lights[e.prefab] and not tag(e,"fueldepleted") and percent(e)~=0 end
    local function head() return EQUIPSLOTS and read(inv(),"GetEquippedItem",EQUIPSLOTS.HEAD) end
    A.add{id="light",group="Путь",title="Сумеречный дозор",icon="torch",priority=96,interval=.5,
        desc="В темноте берёт свет. На рассвете возвращает прежний предмет, если рука не менялась.",
        rows=function() return {
            choice(lc,"first","Первый выбор",{"lantern","torch","lighter"},{"Фонарь","Факел","Зажигалка"}),
            choice(lc,"swap","Разрешить замену",{0,1},yn),
            choice(lc,"warn","Напомнить в сумерках",{1,0},{"Да","Нет"}),
            {text="Освещение",value=inDark() and "Темно" or "Светло"}
        } end,
        start=function(m) m.equip=nil;m.mine=nil;m.previous=nil;m.warn=nil end,
        tick=function(m)
            if m.equip then return checkEquip(m) end
            local h,st=hand(),A.world.state or {}
            if st.isdusk and not m.warn and lc.warn~=0 then A.note("Сумерки · проверьте запас света");m.warn=true end
            if not st.isdusk then m.warn=nil end
            if m.mine and h~=m.mine then
                m.mine=nil;m.previous=nil
                if h then return D,"Ручная смена" end
            end
            if line() or alert() then return W,"Руки заняты" end
            if m.mine and st.isday and not tag(A.world,"cave") and fits(m.previous) then
                local e=m.previous;m.mine=nil;m.previous=nil
                return equip(m,e,"Возвращаю предмет")
            end
            if litItem(h) or litItem(head()) then return R,"Свет надет" end
            if not inDark() then return W,"Достаточно света" end
            if h and lc.swap~=1 then return W,"Освободите руку" end
            local best,score
            for _,e in ipairs(items()) do
                if litItem(e) and lights[e.prefab]<=3 and fits(e) then
                    local s=(e.prefab==(lc.first or "lantern") and 0 or lights[e.prefab])*110-(percent(e) or 1)
                    if not score or s<score then best=e;score=s end
                end
            end
            if not best then return W,"Нужен свет" end
            local state,msg=equip(m,best,"Беру "..A.name(best))
            if state==R then m.previous=m.previous or h;m.mine=best end
            return state,msg
        end}

    local fc=settings("fuel")
    local thresholds={20,10,30,40}
    A.add{id="fuel",group="Путь",title="Заправка фонаря",icon="lightbulb",priority=70,interval=.75,
        desc="Одна порция за раз. Без подтверждения роста заряда заправка остановится.",
        rows=function(m) return {
            choice(fc,"low","Заправлять при %",thresholds),
            choice(fc,"keep","Запас лампочек",{1,0,2,4,8}),
            choice(fc,"bugs","Тратить светлячков",{0,1},yn),
            {text="Заправок",value=tostring(m.n or 0)}
        } end,
        start=function(m) m.n=0;m.q=nil end,
        tick=function(m)
            local h=hand()
            local v=percent(h)
            if m.q then
                local q=m.q
                if h~=q.h then return D,"Фонарь снят" end
                if v and v>q.v then
                    m.q=nil;m.n=m.n+1
                    return R,"Заряд "..math.floor(v).."%",v/100
                end
                if A.now>q.by then return E,"Заправка не подтверждена" end
                return W,"Проверяю заряд"
            end
            if not h or h.prefab~="lantern" or not v then return W,"Нужен фонарь в руке" end
            if v>opt(fc,"low",thresholds) then return W,"Заряд "..math.floor(v).."%",v/100 end
            local bulbs=count("lightbulb")
            local best,a
            for _,e in ipairs(items()) do
                local bulb=e.prefab=="lightbulb" and bulbs>opt(fc,"keep",{1,0,2,4,8})
                if (bulb or (fc.bugs==1 and e.prefab=="fireflies")) and available(e) then
                    local b=read(controller(),"GetItemUseAction",e,h)
                    if matches(b,h,"ADDFUEL") or matches(b,h,"ADDWETFUEL") then
                        best=e;a=b.action
                        if bulb then break end
                    end
                end
            end
            if not best then return W,"Нужно доступное топливо",v/100 end
            A.claim(1)
            if A.host then
                local i=comp(p,"inventory")
                if not i or not i.ControllerUseItemOnItemFromInvTile or
                    i:ControllerUseItemOnItemFromInvTile(h,best,a.code,a.mod_name)==false then return E,"Заправка недоступна" end
            elseif not rpc("ControllerUseItemOnItemFromInvTile",a.code,h,best,a.mod_name) then return E,"Заправка недоступна" end
            m.q={v=v,h=h,by=A.now+5}
            return R,A.name(best),v/100
        end}

    local base={lantern="LANTERN_LIGHTTIME",torch="TORCH_FUEL",minerhat="MINERHAT_LIGHTTIME"}
    local localCfg=settings("localburn")
    local function carried()
        local result={}
        local function add(e)
            if not e then return end
            local k=base[e.prefab]
            local time=k and TUNING and TUNING[k]
            local v=percent(e)
            if v and time then result[#result+1]={text=A.name(e),value="~ "..clock(time*v/100),icon=e.prefab,bar=v/100} end
        end
        add(hand());add(head())
        for _,e in ipairs(items()) do add(e) end
        return result
    end
    A.add{id="localburn",group="Путь",title="Запас света",icon="lantern",passive=true,interval=1,
        desc="Номинальное время для каждого фонаря, факела и каски. Заряд предметов не суммируется.",
        rows=function()
            local t=carried()
            table.insert(t,1,choice(localCfg,"warn","Предупреждать при %",{15,5,10,20,25}))
            return t
        end,
        tick=function(m)
            local lst=carried()
            local active=base[hand() and hand().prefab] and hand() or head()
            if not active or not lst[1] or lst[1].icon~=active.prefab or percent(active)==nil then return W,"Нет активного света" end
            local q=lst[1]
            if q.bar*100<=opt(localCfg,"warn",{15,5,10,20,25}) then
                if m.warn~=active then m.warn=active;A.note("Свет на исходе · "..q.value) end
            else m.warn=nil end
            return R,q.text.." "..q.value,q.bar
        end}

    local fires={campfire=true,firepit=true,coldfire=true,coldfirepit=true,lantern=true,pumpkin_lantern=true}
    local fire=settings("fire")
    local function burning()
        local t={}
        local function add(e)
            local f=comp(e,"fueled")
            if not f or not f.currentfuel then return end
            local rate=(f.rate or 1)*(read(f.rate_modifiers,"Get") or 1)
            local value=(rate>0 and f.consuming) and clock(f.currentfuel/rate) or "Не горит"
            t[#t+1]={text=A.name(e),value=value,icon=lights[e.prefab] and e.prefab or "log",burn=f.consuming and rate>0 and f.currentfuel/rate or nil}
        end
        for _,e in pairs({hand(),head()}) do if lights[e.prefab] then add(e) end end
        for _,e in ipairs(A.find(opt(fire,"radius",{8,4,12}))) do
            if fires[e.prefab] and visible(e) then add(e) end
        end
        table.sort(t,function(a,b) return (a.burn or math.huge)<(b.burn or math.huge) end)
        return t
    end
    A.add{id="fire",group="Путь",title="До угасания",icon="log",passive=true,interval=1,
        desc="От первого угасающего источника. Нужен доступ к расходу топлива на сервере.",
        rows=function()
            local t=burning()
            table.insert(t,1,choice(fire,"radius","Радиус",{8,4,12}))
            return t
        end,
        tick=function()
            local t=burning()
            if not t[1] then return W,A.host and "Нет источников" or "Нет данных · см. запас света" end
            return R,t[1].text.." · "..t[1].value
        end}

    -- One fixed origin for the entire sortie. No unbounded pursuit chain.
    local gc=settings("gather")
    local goods={"cutgrass","twigs","flint","rocks","log","goldnugget","berries","carrot","seeds","lightbulb","ice","pinecone"}
    local plants={grass="cutgrass",sapling="twigs",berrybush="berries",berrybush2="berries",carrot_planted="carrot",flower_cave="lightbulb"}
    local limits={10,20,40,0,1,5}
    local function goal(k) return opt(gc,k,limits) end
    local function mode() return opt(gc,"mode",{1,2,3}) end
    local function radius() return opt(gc,"range",{4,2,6,8}) end
    local function origin(m)
        local x,_,z=A.call(p.Transform,"GetWorldPosition")
        m.x,m.z=x,z;m.ban={};m.pending=nil;m.n=0
    end
    A.add{id="gather",group="Путь",title="Сбор по списку",icon="cutgrass",interval=.5,priority=15,
        desc="От места запуска. Число у ресурса задаёт цель в сумке. Ноль исключает его.",
        rows=function(m)
            local t={choice(gc,"mode","Источники",{1,2,3},{"Предметы","Растения","Оба"}),
                choice(gc,"range","Радиус от старта",{4,2,6,8}),
                {text="Подтверждено",value=tostring(m.n or 0)}}
            local n=counts()
            for _,k in ipairs(goods) do
                local r=choice(gc,k,A.name(k),limits,nil,k)
                r.value=(n[k] or 0).." / "..r.value
                t[#t+1]=r
            end
            return t
        end,
        start=origin,stop=function(m) m.pending=nil;m.ban=nil end,
        tick=function(m)
            if not m.x or not m.z then return E,"Нет координат" end
            local n=counts()
            if m.pending then
                local q=m.pending
                if (n[q.k] or 0)>q.before then
                    m.n=m.n+1;m.pending=nil
                    return R,"Собрано · "..A.name(q.k)
                elseif A.now>=q.by then
                    m.ban[q.id]=A.now+10;m.pending=nil
                    return W,"Пропускаю цель"
                end
                A.claim(.7)
                return W,"В пути · "..A.name(q.k)
            end
            if alert() or line() then return W,"Сначала закончите действие" end
            local x,_,z=A.call(p.Transform,"GetWorldPosition")
            local r=radius()
            if not x or (x-m.x)^2+(z-m.z)^2>r*r then return D,"Вышли за пределы зоны" end
            for id,expiry in pairs(m.ban) do if expiry<=A.now then m.ban[id]=nil end end
            local allowed,room={},hasRoom(inv())
            for _,k in ipairs(goods) do
                if (n[k] or 0)<goal(k) and not A.protected(k) then allowed[k]=true end
            end
            if not next(allowed) then return D,"Список выполнен" end
            if not room then
                local stackable={}
                for _,e in ipairs(items()) do
                    if allowed[e.prefab] and read(rep(e,"stackable"),"IsFull")==false then stackable[e.prefab]=true end
                end
                allowed=stackable
                if not next(allowed) then return W,"Нет места" end
            end
            local best,score
            for _,e in ipairs(A.find(r)) do
                local plant=plants[e.prefab]
                local k=plant or e.prefab
                if allowed[k] and e.GUID and not m.ban[e.GUID] and ((plant and room and mode()~=1 and tag(e,"pickable")) or (not plant and mode()~=2))
                    and visible(e) and not A.protected(e) and (plant or stack(e)+(n[k] or 0)<=goal(k)) then
                    local a,_,b=A.call(e.Transform,"GetWorldPosition")
                    if a and (a-m.x)^2+(b-m.z)^2<=r*r then
                        local d=(x-a)^2+(z-b)^2
                        local s=d/(r*r)+(n[k] or 0)/goal(k)
                        if not score or s<score then best={e=e,id=e.GUID,k=k,plant=plant,before=n[k] or 0,by=A.now+6};score=s end
                    end
                end
            end
            if not best then return W,"Нет подходящих целей" end
            local a=read(controller(),"GetActionButtonAction",best.e)
            if not matches(a,best.e,best.plant and "PICK" or "PICKUP") or not action(a) then
                m.ban[best.id]=A.now+5
                return W,"Цель недоступна"
            end
            m.pending=best
            return R,"Собираю · "..A.name(best.k)
        end}

    local fish=settings("fishing")
    local ponds={pond=true,pond_mos=true,pond_cave=true}
    local catch={fish=true,pondfish=true,eel=true,pondeel=true}
    local function catchTotal()
        local n=counts()
        return (n.fish or 0)+(n.pondfish or 0)+(n.eel or 0)+(n.pondeel or 0)
    end
    local function cast(pond)
        local pc=controller()
        local left,right=A.call(pc,"GetSceneItemControllerAction",pond)
        local a,alt
        if matches(left,pond,"FISH") then a=left
        elseif matches(right,pond,"FISH") then a=right;alt=true end
        if not a then return false end
        A.claim(1)
        if A.host then return pc.DoAction and pc:DoAction(a)~=false end
        return rpc(alt and "ControllerAltActionButton" or "ControllerActionButton",a.action.code,pond,true,
            a.action.canforce and true or nil,a.action.mod_name)
    end
    local function reel(h,e)
        if not ACTIONS or not ACTIONS.REEL or line()~=e or not visible(e) then return false end
        if A.host then
            local rod=comp(h,"fishingrod")
            if not BufferedAction or not (read(rod,"HasHookedFish") or read(rod,"FishIsBiting")) then return false end
            return BufferedAction(p,e,ACTIONS.REEL,h):Do()~=false
        end
        return rpc("ControllerActionButton",ACTIONS.REEL.code,e,true,nil,ACTIONS.REEL.mod_name)
    end
    local function nearest(radius,allow)
        local target,dist
        for _,e in ipairs(A.find(radius)) do
            if allow(e) and visible(e) then
                local d=read(p,"GetDistanceSqToInst",e)
                if d and (not dist or d<dist) then target=e;dist=d end
            end
        end
        return target
    end
    local function anglers(m)
        local h=hand()
        local rod=rep(h,"fishingrod")
        local target=line()
        local pc=controller()
        local frac=m.n/m.goal
        if m.equip then return checkEquip(m) end
        if alert() then return D,"Прервано в бою",frac end
        if target then
            if target~=m.pond or h~=m.rod or not visible(target) or A.protected(h) then return D,"Ручной заброс",frac end
            if A.now>m.by then return E,"Проверьте леску",frac end
            A.claim(.8)
            m.line=true
            if read(rod,"HasCaughtFish") then
                m.landed=true
                return R,"Улов на крючке",frac
            end
            if read(rod,"HasHookedFish") then
                if not m.reel then
                    if not reel(h,target) then return E,"Подтягивание недоступно",frac end
                    m.reel=true
                end
                return R,"Вытягиваю",frac
            end
            local bite=tag(p,"nibble") or read(p.sg,"HasStateTag","nibble") or
                read(p.AnimState,"IsCurrentAnimation","bite_light_pre") or read(p.AnimState,"IsCurrentAnimation","bite_light_loop")
            if bite and not m.hook and not m.reel then
                if not reel(h,target) then return E,"Подсечка недоступна",frac end
                m.hook=true;m.bites=m.bites+1
                return R,"Подсекаю",frac
            end
            if not bite and not m.reel then m.hook=nil end
            return W,"Жду поклёвку",frac
        end
        if m.line then
            m.line=nil
            if not (m.reel or m.landed) then return D,"Заброс прерван",frac end
            m.collect=A.now+8
        end
        if m.collect then
            if catchTotal()>m.before then
                m.n=m.n+1;m.collect=nil;m.pick=nil;m.pond=nil;m.rod=nil
                if m.n>=m.goal then return D,"Улов · "..m.n,1 end
                return R,"Поймано · "..m.n,m.n/m.goal
            end
            if A.now>m.collect then return E,"Проверьте улов на берегу",frac end
        elseif m.pond then
            if A.now>m.sent+7 then return E,"Заброс не подтверждён",frac end
            A.claim(.7)
            return W,"Проверяю заброс",frac
        end
        if read(pc,"IsBusy") or read(pc,"IsDoingOrWorking") or read(p,"GetBufferedAction") or tag(p,"busy") then return W,"Занято",frac end
        if not hasRoom(inv()) then return D,"Освободите место",frac end
        if m.collect then
            A.claim(.7)
            if not m.pick then
                local e=nearest(4,function(v) return catch[v.prefab] and v.GUID and not m.existing[v.GUID] and not A.protected(v) end)
                local a=e and read(pc,"GetActionButtonAction",e)
                if matches(a,e,"PICKUP") and action(a) then m.pick=true end
            end
            return W,"Проверяю улов",frac
        end
        if inDark() then return W,"Темно",frac end
        local pond=nearest(5,function(e) return ponds[e.prefab] and tag(e,"fishable") end)
        if not pond then return W,"Подойдите к пруду",frac end
        if not rod then
            if litItem(h) then return W,"Сначала уберите свет",frac end
            for _,e in ipairs(items()) do if e.prefab=="fishingrod" and fits(e) then return equip(m,e,"Беру удочку") end end
            return D,"Нужна прудовая удочка",frac
        end
        if A.protected(h) then return D,"Удочка защищена",frac end
        local v=percent(h)
        local reserve=opt(fish,"reserve",{10,0,20,30})
        if reserve>0 and (not v or v<=reserve) then return D,v and "Оставляю запас удочки" or "Износ неизвестен",frac end
        m.existing={}
        for _,e in ipairs(A.find(9)) do if catch[e.prefab] and e.GUID then m.existing[e.GUID]=true end end
        m.before=catchTotal()
        if not cast(pond) then return E,"Нет действия заброса",frac end
        m.pond=pond;m.rod=h;m.by=A.now+80;m.sent=A.now;m.reel=nil;m.hook=nil;m.landed=nil
        return R,"Заброс",frac
    end
    A.add{id="fishing",group="Путь",title="Тихий пруд",icon="fishingrod",priority=75,interval=.25,allowBusy=true,
        desc="Встаньте у пруда. Считает прирост рыбы в сумке. Цель фиксируется при запуске.",
        rows=function(m)
            local v=percent(hand())
            return {choice(fish,"goal","Улов за сеанс",{3,5,10,1,2}),
                choice(fish,"reserve","Беречь удочку, %",{10,0,20,30}),
                {text="Поклёвок",value=tostring(m.bites or 0)},
                {text="Поймано",value=tostring(m.n or 0)},
                {text="Ресурс удочки",value=rep(hand(),"fishingrod") and v and (math.floor(v).."%") or "Нет данных"}}
        end,
        start=function(m)
            m.goal=opt(fish,"goal",{3,5,10,1,2});m.n=0;m.bites=0
        end,
        stop=function(m)
            m.pond=nil;m.equip=nil;m.rod=nil;m.line=nil;m.collect=nil;m.pick=nil;m.existing=nil
        end,tick=anglers}
end

end)()
F.info=(function()
-- «NOCTURNE». Снимки состояния персонажа и окружения.
return function(A)
 local p,W,call=A.p,A.world,A.call
 local floor,fmt=math.floor,string.format
 local C=type(A.cfg.info)=="table" and A.cfg.info or {}
 A.cfg.info=C
 local function row(text,value,bar,tap) return {text=text,value=value and tostring(value),bar=bar,tap=tap} end
 local function opt(key,label,values,default,unit)
  local i=1
  for j,v in ipairs(values) do if v==(C[key] or default) then i=j end end
  C[key]=values[i]
  return row(label,tostring(C[key])..(unit or ""),nil,function() C[key]=values[i%#values+1] end)
 end
 local function add(id,title,icon,desc,interval,tick,rows,stop,start)
  A.add{id=id,group="Обзор",title=title,icon=icon,desc=desc,passive=true,
        interval=interval, tick=tick,rows=rows,start=start,stop=stop}
 end
 local function active(id)
  local m=A.by[id]
  return m and m.enabled and not m.paused and not A.paused and not A.closed and not call(p,"HasTag","playerghost") and not call(p,"HasTag","dead") and not call(p.replica and p.replica.health,"IsDead")
 end
 local function timer(s)
  if type(s)~="number" or s<0 then return "—" end
  s=math.ceil(s)
  return fmt("%d:%02d",floor(s/60),s%60)
 end
 local function pct(n) return n and fmt("%.1f%%",100*n) or "—" end
 local function comp(e,k) return e and (e.components and e.components[k] or e.replica and e.replica[k]) end
 local function valid(e)
  return e and call(e,"IsValid")~=false and not call(e,"HasTag","isdead") and not call(e,"HasTag","INLIMBO") and not call(comp(e,"health"),"IsDead")
 end
 local function hp(e)
  local h=comp(e,"health")
  if not h then return end
  local a,b=h.currenthealth or call(h,"GetCurrent"),h.maxhealth or call(h,"MaxWithPenalty")
  if type(a)=="number" and type(b)=="number" and b>0 then return math.max(0,a),b end
 end
 local function hpstr(a,b) return a and b and fmt("%.0f / %.0f",a,b) or "Нет данных" end
 local function title(e)
  local s=A.name(e)
  return type(s)=="string" and s~="" and s or "Существо"
 end
 local function target(e) local c=comp(e,"combat");return c and (c.target or call(c,"GetTarget")) end
 local function dist(e) return math.sqrt(call(p,"GetDistanceSqToInst",e) or 99999) end
 local function warn(key,msg,period)
  local m=A.by[key]
  if not m.lastNotice or A.now-m.lastNotice>=period then A.note(msg);m.lastNotice=A.now end
 end
 local function mount(owner) return call(comp(owner,"rider"),"GetMount") end
 local function buck(e)
  if e and e._bucktask and type(GetTaskRemaining)=="function" then
   local ok,n=pcall(GetTaskRemaining,e._bucktask)
   if ok and type(n)=="number" and n>=0 then return n end
  end
 end

 -- Опциональный обмен показателями. Никаких запросов с текстом Lua.
 -- Гость может получить только состояние ближайшего существа по его сетевому
 -- идентификатору. Сервер самостоятельно проверяет дистанцию и тип цели.
 local map=rawget(_G,"MOD_POPUPS_BY_POPUP_CODE")
 local ns="nocturne_observe_01"
 local allowed,cache,rates={},{},{}
 local entry,serial,pending,linkStatus=nil,0,nil,"Ожидание"
 local function nid(e)
  local n=tonumber(call(e and e.Network,"GetNetworkID"))
  if n and n>0 and n<1e12 and n==floor(n) then return fmt("%.0f",n) end
 end
 local function fields(e)
  local a,b=hp(e)
  local d=comp(e,"domesticatable")
  local g=e.prefab=="beefalo"
  return {a or -1,b or -1,g and call(d,"GetDomestication") or -1,
   g and call(d,"GetObedience") or -1,g and call(comp(e,"hunger"),"GetPercent") or -1,
   g and buck(e) or -1}
 end
 local function uninstall()
  if entry and map[ns]==entry then map[ns]=nil end
  entry=nil;pending=nil;cache={};rates={};allowed={};linkStatus="Ожидание"
 end
 A.cleanup(uninstall)
 local function install()
  if entry then return true end
  if type(map)~="table" or map[ns]~=nil or not (RPC and RPC.ClosePopup and CLIENT_RPC and CLIENT_RPC.ShowPopup) then return false end
  local obj={}
  if A.host then
   if type(SendRPCToClient)~="function" then return false end
   local function check(id,seq)
    return type(id)=="string" and #id<=12 and id:match("^%d+$")~=nil and
     type(seq)=="string" and #seq<=12 and seq:match("^%d+$")~=nil
   end
   obj.validaterpcfn=check
   function obj:Close(owner,id,seq)
    if not active("share") or not check(id,seq) or not valid(owner) then return end
    local uid=owner.userid
    if not uid or not allowed[uid] or A.now-(rates[uid] or -10)<0.75 then return end
    rates[uid]=A.now
    local x,y,z=call(owner.Transform,"GetWorldPosition")
    if not x then return end
    local list=call(TheSim,"FindEntities",x,y,z,30,nil,{"INLIMBO","player","isdead"}) or {}
    for _,e in ipairs(list) do
     if nid(e)==id and valid(e) and not call(e,"HasTag","player") and (comp(e,"combat") or e.prefab=="beefalo") then
      local v=fields(e)
      local wire=fmt("%s:%.1f:%.1f:%.4f:%.4f:%.4f:%.1f",id,v[1],v[2],v[3],v[4],v[5],v[6])
      if #wire<=96 then pcall(SendRPCToClient,CLIENT_RPC.ShowPopup,uid,1,ns,true,seq,wire) end
      break
     end
    end
   end
   obj.fn=function() end
  else
   if type(SendRPCToServer)~="function" then return false end
   obj.fn=function(owner,show,seq,wire)
    if not active("share") or owner~=p or show~=true or not pending or pending.seq~=seq or type(wire)~="string" or #wire>96 then return end
    local id,tail=wire:match("^(%d+):([%d%.:%-]+)$")
    if id~=pending.id or A.now-pending.time>3 then return end
    local v={time=A.now}
    for s in tail:gmatch("[^:]+") do local n=tonumber(s);if not n or n< -1 or n>1e8 then return end;v[#v+1]=n end
    if #v~=6 or v[3]>1 or v[4]>1 or v[5]>1 then return end
    cache[id]=v;pending=nil;linkStatus="Связь есть"
   end
  end
  entry={[1]=obj};map[ns]=entry
  return true
 end
 local function read(e)
  local id=nid(e)
  local v=id and cache[id]
  if v and active("share") and A.now-v.time<4 then
   return v[1]>=0 and v[1] or nil,v[2]>0 and v[2] or nil,v
  end
  return hp(e)
 end
 local focus={}
 add("share","Общий обзор","papyrus","Хост разрешает доступ каждому гостю отдельно",1,
 function()
  if not install() then return "ошибка","Нет канала обмена" end
  if A.host then
   local n=0
   for uid in pairs(allowed) do
    local seen=false
    for _,e in ipairs(AllPlayers or {}) do if e.userid==uid then seen=true;break end end
    if not seen then allowed[uid]=nil;rates[uid]=nil else n=n+1 end
   end
   return "готов","Разрешений: "..n
  end
  for id,v in pairs(cache) do if A.now-v.time>=4 then cache[id]=nil end end
  if pending then
   if A.now-pending.time<3 then return "ожидает","Жду ответ хоста" end
   pending=nil;linkStatus="Нет ответа"
  end
  local chosen,age
  for _,k in ipairs({"boss","mountstats","beef","mobhp","ride"}) do
   local e=focus[k]
   if active(k) and valid(e) then
    local id=nid(e)
    local dt=id and (cache[id] and A.now-cache[id].time or 100)
    if dt and (not age or dt>age) then chosen=id;age=dt end
   end
  end
  if not chosen then return "готов","Выберите цель в обзоре" end
  serial=serial+1;pending={id=chosen,seq=tostring(serial),time=A.now}
  if not pcall(SendRPCToServer,RPC.ClosePopup,1,ns,chosen,pending.seq) then pending=nil;return "ошибка","Канал недоступен" end
  return "работает",linkStatus
 end,function(m)
  local r={row(A.host and "Здоровье и данные бифало" or "Нужен доступ от хоста",m.enabled and "Включено" or "Выключено")}
  if A.host then
   for _,e in ipairs(AllPlayers or {}) do
    local uid=e.userid
    if e~=p and uid and uid~="" then
     r[#r+1]=row(e.name or title(e),allowed[uid] and "Разрешено" or "Закрыто",nil,function()
      if m.enabled then allowed[uid]=not allowed[uid] or nil else A.note("Включите общий обзор") end
     end)
    end
   end
   if #r==1 then r[2]=row("Гостей нет") end
  else r[2]=row("Один запрос в секунду",linkStatus) end
  return r
 end,uninstall)

 local elite={warg=true,spat=true,leif=true,leif_sparse=true,spiderqueen=true,lordfruitfly=true,daywalker=true,daywalker2=true,crabking=true,malbatross=true,klaus=true,shadowthrall_hands=true,shadowthrall_horns=true,shadowthrall_wings=true,shadowthrall_mouth=true,sharkboi=true}
 local function radius() return C.radius==12 and 12 or C.radius==20 and 20 or 30 end
 local function barRow() return opt("bars","Шкалы над целями",{"Да","Нет"},"Да") end
 local function radiusRow() return opt("radius","Радиус обзора",{12,20,30},30) end
 local function ranked(boss,full)
  local chosen=target(p)
  local list={}
  for _,e in ipairs(A.find(radius())) do
   if e~=p and valid(e) and not call(e,"HasTag","player") and not call(e,"HasTag","wall") and not call(e,"HasTag","structure") then
    local epic=call(e,"HasTag","epic") or elite[e.prefab]
    local danger=target(e)==p
    if (boss and epic) or (not boss and (e~=focus.boss or not active("boss")) and
      (comp(e,"combat") or call(e,"HasTag","_combat")) and (full or danger or chosen==e or call(e,"HasTag","hostile"))) then
     local d=dist(e)
     local rank=d-(chosen==e and 1000 or danger and 500 or 0)-(e==focus.boss and 2 or 0)
     local pos=#list+1
     while pos>1 and list[pos-1].rank>rank do pos=pos-1 end
     local cap=boss and 1 or 6
     if pos<=cap then
      table.insert(list,pos,{e=e,d=d,rank=rank,danger=danger})
      list[cap+1]=nil
     end
    end
   end
  end
  return list
 end
 local bossRows={}
 add("boss","Схватка","deerclops_eyeball","Сначала ваша цель, затем нападающий босс",.5,
 function()
  local s=ranked(true)[1];bossRows={}
  focus.boss=s and s.e
  if not s then return "ожидает","Рядом нет босса" end
  local e=s.e
  local a,b=read(e)
  local f=a and b and math.min(1,a/b)
  bossRows[1]=row(title(e),hpstr(a,b),f)
  bossRows[2]=row(s.danger and "Атакует вас" or "До цели",fmt("%.1f",s.d))
  local t=comp(e,"healthtrigger")
  local nextPhase
  for n in pairs(t and t.triggers or {}) do
   if f and type(n)=="number" and n>0 and n<f and (not nextPhase or n>nextPhase) then nextPhase=n end
  end
  if nextPhase then bossRows[3]=row("До порога "..pct(nextPhase),fmt("%.0f",a-nextPhase*b)) end
  return "работает",title(e).." · "..(f and pct(f) or "Здоровье скрыто"),f
 end,function()
  local r={radiusRow(),barRow()};for _,v in ipairs(bossRows) do r[#r+1]=v end;return r
 end,function() focus.boss=nil;bossRows={} end)

 local nearby={}
 add("mobhp","Существа","healingsalve","До шести целей по степени угрозы",.5,
 function()
  nearby={};focus.mobhp=nil
  for i,s in ipairs(ranked(false,C.all=="Все")) do
   local a,b=read(s.e)
   if i==1 then focus.mobhp=s.e end
   nearby[i]=row((s.danger and "! " or "")..title(s.e),a and b and hpstr(a,b) or fmt("Рядом · %.1f",s.d),a and b and math.min(1,a/b))
   nearby[i].entity=s.e
  end
  if not nearby[1] then return "ожидает","Нет подходящих целей" end
  return "работает",nearby[1].text.." · "..nearby[1].value,nearby[1].bar
 end,function()
  local r={radiusRow(),barRow(),opt("all","Показывать",{"Угрозы","Все"},"Угрозы")}
  for _,s in ipairs(nearby) do r[#r+1]=s end;return r
 end,function() focus.mobhp=nil;nearby={} end)

 local hits,total,count,best={},0,0,0
 local function reset() hits={};total=0;count=0;best=0 end
 A.listen(p,"onhitother",function(_,d)
  if not active("damage") or type(d)~="table" then return end
  local n=d.damageresolved
  if type(n)~="number" or n<=0 or n>1e8 then return end
  local e=d.redirected or d.target
  count=count+1;total=total+n;best=math.max(best,n)
  if hits[4] then hits[4].e=nil end
  table.insert(hits,1,{t=A.now,n=n,e=e,name=e and title(e) or "Цель"})
  hits[129]=nil
 end)
 local function span() return C.period==5 and 5 or C.period==30 and 30 or 10 end
 local function dps()
  local n=0
  for _,v in ipairs(hits) do if A.now-v.t<span() then n=n+v.n end end
  return n/span()
 end
 add("damage","Дневник урона","spear","Подтверждённый урон за выбранное окно",.5,
 function()
  if not hits[1] then return "ожидает",A.host and "Жду попадания" or "Жду данные об уроне" end
  return "работает",fmt("%.1f в сек. · всего %.0f",dps(),total)
 end,function()
  local r={opt("pop","Числа над целью",{"Да","Нет"},"Да"),opt("period","Окно подсчёта",{5,10,30},10," с"),row("Урон в секунду",fmt("%.1f",dps())),row("Попаданий",count),
   row("Лучший удар",fmt("%.1f",best)),row("Всего",fmt("%.1f",total)),row("Сбросить счёт",nil,nil,reset)}
  for i=1,math.min(8,#hits) do local v=hits[i];r[#r+1]=row(v.name,fmt("%.1f",v.n)) end
  return r
 end)

 local effects={}
 local function geteffects()
  local d=comp(p,"debuffable");effects={}
  if not d or type(d.debuffs)~="table" then return false end
  for name,v in pairs(d.debuffs) do
   local e=v.inst;local t=comp(e,"timer")
   local sec
   for k in pairs(t and t.timers or {}) do
    local n=call(t,"GetTimeLeft",k)
    if type(n)=="number" and n>=0 and (not sec or n<sec) then sec=n end
   end
   effects[#effects+1]={name=e and title(e) or A.name(name),sec=sec}
  end
  table.sort(effects,function(a,b) return (a.sec or math.huge)<(b.sec or math.huge) end)
  return true
 end
 local function threshold() return C.warn==5 and 5 or C.warn==30 and 30 or 15 end
 local function warningRow() return opt("warn","Напоминать за",{5,15,30},15," с") end
 add("buff","Эффекты","jellybeans","Ближайшие таймеры идут первыми",1,
 function()
  if not geteffects() then return "ожидает","Сервер скрывает эффекты" end
  local s=effects[1]
  if not s then return "готов","Нет эффектов" end
  if s.sec and s.sec<=threshold() then warn("buff",s.name.." · "..timer(s.sec),threshold()+1) end
  return "работает",s.name.." · "..timer(s.sec)
 end,function()
  local r={warningRow()};for _,s in ipairs(effects) do r[#r+1]=row(s.name,timer(s.sec)) end;return r
 end,function() effects={} end)

 -- Один снимок для трёх представлений. История не переносится между животными.
 local hist,lastHerd={},nil
 local inclinations={DEFAULT="Обычный",ORNERY="Боевой",RIDER="Ездовой",PUDGY="Упитанный"}
 local function herd(mounted)
  local e=mount(p)
  if e and (not valid(e) or e.prefab~="beefalo") then e=nil end
  local riding=e~=nil
  if not e and not mounted then
   local best
   for _,v in ipairs(A.find(radius())) do
    if v.prefab=="beefalo" and valid(v) then
     local rank=dist(v)-(call(v,"GetBeefBellOwner")==p and 100 or 0)
     if not best or rank<best then e=v;best=rank end
    end
   end
  end
  if not e then return end
  if lastHerd and lastHerd.e==e and lastHerd.t==A.now then return lastHerd end
  if not lastHerd or e~=lastHerd.e then hist={} end
  local a,b,v=read(e);local d=comp(e,"domesticatable")
  local rider=comp(e,"rideable")
  local sd=rider and rider.saddle
  local quality=call(comp(sd,"finiteuses"),"GetPercent")
  local tendency=e.tendency
  if not tendency or tendency=="DEFAULT" then
   local max=0
   for k,n in pairs(d and d.tendencies or {}) do if type(n)=="number" and n>max then tendency=k;max=n end end
  end
  local function value(i,n)
   if v and v[i]>=0 then return v[i] end
   if type(n)=="number" then return n end
  end
  local s={e=e,a=a,b=b,t=A.now,riding=riding,
   tame=value(3,call(d,"GetDomestication")),obey=value(4,call(d,"GetObedience")),food=value(5,call(comp(e,"hunger"),"GetPercent")),
   rem=value(6,buck(e)),saddle=sd and title(sd) or rider and "Без седла" or "Нет данных",quality=quality,
   tendency=inclinations[tendency] or "Неизвестен"}
  if v and v[6]>=0 then s.rem=math.max(0,s.rem-A.now+v.time) end
  if not hist[1] or A.now-hist[1].t>=15 then
   table.insert(hist,1,{t=A.now,tame=s.tame,food=s.food});hist[9]=nil
  end
  lastHerd=s
  return s
 end
 local function advice(s)
  if s.rem and s.rem<=threshold() then return "Скоро сбросит" end
  if s.a and s.b and s.a<s.b*.3 then return "Нужно лечение" end
  if s.food and s.food<.25 then return "Пора кормить" end
  if s.obey and s.obey<.5 then return "Низкое послушание" end
  if s.quality and s.quality<.2 then return "Проверьте седло" end
  if not s.tame then return "Нет данных о приручении" end
  return "Приручение "..pct(s.tame)
 end
 local function herdRows(id)
  local r={warningRow(),radiusRow()}
  local s=lastHerd
  if not s or focus[id]~=s.e or A.now-s.t>4 then return r end
  r[#r+1]=row(s.riding and "Верхом" or "Рядом",advice(s))
  r[#r+1]=row("Здоровье",hpstr(s.a,s.b),s.a and s.b and math.min(1,s.a/s.b))
  r[#r+1]=row("Приручение",pct(s.tame),s.tame)
  r[#r+1]=row("Сытость",pct(s.food),s.food)
  r[#r+1]=row("Послушание",pct(s.obey),s.obey)
  r[#r+1]=row("Характер",s.tendency)
  r[#r+1]=row(s.saddle,pct(s.quality),s.quality)
  r[#r+1]=row("До сброса",timer(s.rem))
  for i,v in ipairs(hist) do
   if v.tame and v.food then r[#r+1]=row(timer(A.now-v.t).." назад · прир./еда",pct(v.tame).." / "..pct(v.food)) end
  end
  return r
 end
 local function clear(id)
  focus[id]=nil
  if not focus.ride and not focus.beef and not focus.mountstats then lastHerd=nil;hist={} end
 end
 add("beef","Бифало","beef_bell","Сначала верховой, затем свой по колокольчику",1,
 function()
  local s=herd(false);focus.beef=s and s.e
  if not s then return "ожидает","Бифало далеко" end
  if s.food and s.food<.25 then warn("beef","Бифало голоден",60) end
  return "работает",advice(s),s.tame
 end,function() return herdRows("beef") end,function() clear("beef") end)
 add("mountstats","Седло","saddle_basic","Здоровье животного и запас прочности седла",1,
 function()
  local s=herd(true);focus.mountstats=s and s.e
  if not s then return "ожидает","Сядьте на бифало" end
  if s.quality and s.quality<.2 then warn("mountstats","Седло изношено",60) end
  return "работает",s.saddle.." · "..hpstr(s.a,s.b),s.quality
 end,function() return herdRows("mountstats") end,function() clear("mountstats") end)
 local elapsed,rideAt,longest=0,nil,0
 add("ride","Верхом","horn","Время в пути и предупреждение о сбросе",.5,
 function()
  local s=herd(true);local old=focus.ride;focus.ride=s and s.e
  if not s and not call(comp(p,"rider"),"IsRiding") then rideAt=nil;elapsed=0;return "ожидает","Пока пешком" end
  if not rideAt or A.now-rideAt>2 or old~=focus.ride then elapsed=0 else elapsed=elapsed+A.now-rideAt end
  rideAt=A.now;longest=math.max(elapsed,longest)
  if s and s.rem and s.rem<=threshold() then warn("ride","До сброса "..timer(s.rem),threshold()+1) end
  return "работает","В пути "..timer(elapsed)..(s and s.rem and " · сброс "..timer(s.rem) or "")
 end,function()
  local r=herdRows("ride")
  table.insert(r,1,row("Дольше всего",timer(longest)));table.insert(r,1,row("Текущая поездка",timer(elapsed)))
  return r
 end,function() rideAt=nil;elapsed=0;clear("ride") end)

 local phases={day="Рассвет",dusk="Сумерки",night="Ночь"}
 local following={day="dusk",dusk="night",night="day"}
 local seasons={winter="Зима",spring="Весна",summer="Лето",autumn="Осень"}
 local moon={new="Новолуние",quarter="Четверть",half="Половина",threequarter="Три четверти",full="Полнолуние"}
 local function phase()
  local st=W.state or {}
  if call(W,"HasTag","cave") then return "Пещеры" end
  local c=comp(W.net,"clock") or comp(W,"clock")
  local nextPhase=following[st.phase]
  if not nextPhase then return "Нет данных" end
  return phases[nextPhase],call(c,"GetTimeUntilPhase",nextPhase)
 end
 add("day","Календарь","pocketwatch_recall","Фаза суток, Луна и остаток сезона",1,
 function()
  local label,n=phase()
  if n and n>=0 and n<=threshold() then warn("day",label.." через "..timer(n),threshold()+1) end
  return "работает",label.." · "..timer(n)
 end,function()
  local st=W.state or {};local label,n=phase()
  local r={warningRow(),row("День",st.cycles and (st.cycles+1) or "—"),row(label,timer(n)),
    row("Сезон",seasons[st.season] or "—"),row("До смены сезона, дней",st.remainingdaysinseason or "—")}
  if not call(W,"HasTag","cave") then
   r[#r+1]=row("Луна",moon[st.moonphase] or "—")
   if st.iswaxingmoon~=nil and st.moonphase~="full" and st.moonphase~="new" then r[#r+1]=row("Фаза",st.iswaxingmoon and "Растущая" or "Убывающая") end
  end
  return r
 end)
 local temp,prev,trend
 local function temperature()
  local n=call(p,"GetTemperature") or call(comp(p,"temperature"),"GetCurrent")
  local t=p.player_classified and p.player_classified.currenttemperature
  if not n and t then n=type(t)=="number" and t or call(t,"value") end
  return type(n)=="number" and n or nil
 end
 local function margin() return C.margin==2 and 2 or C.margin==10 and 10 or 5 end
 add("thermo","Температура","heatrock","Заранее предупреждает о холоде и жаре",1,
 function()
  temp=temperature()
  if not temp then return "ожидает","Температура неизвестна" end
  if not prev or A.now-prev.t>15 then prev={t=A.now,n=temp};trend=nil
  elseif A.now-prev.t>=5 then trend=(temp-prev.n)/(A.now-prev.t);prev={t=A.now,n=temp} end
  local risk=temp<=margin() and "Согрейтесь" or temp>=70-margin() and "Ищите тень"
  if risk then warn("thermo",risk,30) end
  return "работает",fmt("%.1f° · %s",temp,risk or (trend and fmt("%+.2f°/с",trend) or "Наблюдаю")),math.min(1,math.max(0,temp/70))
 end,function()
  local r={opt("margin","Запас до 0° и 70°",{2,5,10},5,"°"),row("Температура",temp and fmt("%.1f°",temp) or "—")}
  if temp and trend and math.abs(trend)>.01 then
   local left=((trend>0 and 70 or 0)-temp)/trend
   if left>=0 then r[#r+1]=row(trend>0 and "Примерно до 70°" or "Примерно до 0°",timer(left)) end
  end
  return r
 end,function() temp=nil;trend=nil;prev=nil end)

 local smoke={}
 add("smoke","Тление","firesuppressor","Ищет тлеющие объекты вокруг персонажа",2,
 function()
  smoke={}
  for _,e in ipairs(A.find(radius())) do
   if valid(e) and call(e,"HasTag","smolder") then
    local d=dist(e);local place=#smoke+1
    while place>1 and smoke[place-1].d>d do place=place-1 end
    table.insert(smoke,place,{d=d,name=title(e)})
   end
  end
  if not smoke[1] then return "готов","Тления не видно" end
  local msg=fmt("%s · %.1f",smoke[1].name,smoke[1].d)
  warn("smoke","Тлеет "..msg,10)
  return "работает",msg
 end,function()
  local r={radiusRow(),row("Тлеющих объектов",#smoke)}
  for i=1,math.min(#smoke,6) do r[#r+1]=row(smoke[i].name,fmt("%.1f",smoke[i].d)) end
  return r
 end,function() smoke={} end)
 local named={hound="Гончая",firehound="Огненная гончая",icehound="Ледяная гончая",mutatedhound="Изменённая гончая",worm="Червь",worm_boss="Червь",deerclops="Циклоп",bearger="Медведь-барсук",antlion="Муравьиный лев"}
 local threats={}
 add("arrival","Дозор","houndstooth","Сигнал при появлении гончих, червей и боссов",1,
 function()
  local seen,nearest,minimum,n={},nil,nil,0
  for _,e in ipairs(A.find(radius())) do
   if valid(e) and (named[e.prefab] or call(e,"HasTag","epic")) then
    local id=e.GUID or e;local d=dist(e)
    local label=named[e.prefab] or title(e)
    if not threats[id] and (not minimum or d<minimum) then nearest=label;minimum=d end
    seen[id]=label;n=n+1
   end
  end
  threats=seen
  if nearest then warn("arrival",fmt("%s · расстояние %.1f",nearest,minimum),4) end
  if n==0 then return "готов","Угроз не видно" end
  return "работает","Рядом угроз: "..n
 end,function()
  local r={radiusRow(),row("Только видимые существа")}
  local counts={};for _,name in pairs(threats) do counts[name]=(counts[name] or 0)+1 end
  local keys={};for name in pairs(counts) do keys[#keys+1]=name end;table.sort(keys)
  for _,name in ipairs(keys) do r[#r+1]=row(name,counts[name]) end
  return r
 end,function() threats={} end)

 -- Пул экранных шкал. A.infoFrame вызывается общим тактом координатора.
 local overlay,slots,pops=nil,{},{}
 local function create()
  local controls=p.HUD and p.HUD.controls
  if not controls or not controls.AddChild then return end
  local Widget,Image,Text=require("widgets/widget"),require("widgets/image"),require("widgets/text")
  overlay=controls:AddChild(Widget("NocturneVitals"))
  overlay:SetClickable(false);overlay:SetPosition(0,0,0);call(overlay,"MoveToBack")
  A.cleanup(function() call(overlay,"Kill");overlay=nil;slots={};pops={} end)
  local function child(v) v:SetClickable(false);return v end
  for i=1,7 do
   local q=child(overlay:AddChild(Widget("NocturneVital"..i)))
   local bg=child(q:AddChild(Image("images/global.xml","square.tex")))
   bg:SetTint(.04,.08,.11,.88);bg:ScaleToSize(104,9)
   local fill=child(q:AddChild(Image("images/global.xml","square.tex")))
   local label=child(q:AddChild(Text(CHATFONT or UIFONT or NUMBERFONT,19,"")))
   label:SetPosition(0,15,0);label:SetColour(1,.95,.83,1)
   q:Hide();slots[i]={q=q,fill=fill,label=label}
  end
  for i=1,4 do
   local q=child(overlay:AddChild(Text(CHATFONT or UIFONT or NUMBERFONT,25,"")))
   q:Hide();pops[i]=q
  end
 end
 local function frame()
  local bars=(active("boss") and focus.boss or active("mobhp") and nearby[1]) and C.bars~="Нет"
  local hitsOn=active("damage") and hits[1] and A.now-hits[1].t<1.2 and C.pop~="Нет"
  local screen=call(TheFrontEnd,"GetActiveScreen")
  if not (bars or hitsOn) or A.menuOpen or (screen and screen~=p.HUD) then
   if overlay then overlay:Hide() end;return
  end
  if not overlay then create() end
  if not overlay then return end
  local origin=call(overlay,"GetWorldPosition")
  local scale=call(overlay,"GetWorldScale")
  local sw,sh=call(TheSim,"GetScreenSize")
  overlay:Hide()
  if not origin or not scale or not scale.x or not scale.y or scale.x<=0 or scale.y<=0 or not sw or not sh then return end
  local z=math.min(sw/1280,sh/720)
  local still=A.cfg.ui and A.cfg.ui.still==true
  local function project(e)
   if not valid(e) then return end
   local x,y,k=call(e.Transform,"GetWorldPosition")
   if not x then return end
   local sx,sy=call(TheSim,"GetScreenPos",x,y+(call(e,"HasTag","epic") and 4 or 2),k)
   if type(sx)=="number" and type(sy)=="number" and sx>sw*.07 and sx<sw*.93 and sy>sh*.08 and sy<sh*.86 then
    return (sx-origin.x)/scale.x,(sy-origin.y)/scale.y
   end
  end
  local count=0
  local function paint(e,f,txt)
   if not f then return end
   local x,y=project(e);if not x then return end
   for j=1,count do
    local v=slots[j]
    if math.abs(x-v.x)*scale.x<110*z and math.abs(y-v.y)*scale.y<29*z then return end
   end
   count=count+1
   local s=slots[count]
   s.x,s.y=x,y
   s.q:SetPosition(x,y,0);s.q:SetScale(z/scale.x,z/scale.y,1)
   if still or s.id~=e.GUID or not s.f then s.f=f else s.f=s.f+(f-s.f)*.72 end
   s.id=e.GUID
   local width=math.max(.1,100*s.f)
   s.fill:ScaleToSize(width,5);s.fill:SetPosition(width/2-50,0,0)
   if target(e)==p or f<.25 then s.fill:SetTint(1,.46,.32,1) else s.fill:SetTint(.46,.86,.75,1) end
   s.label:SetString(txt);s.q:Show()
  end
  if bars then
   if active("boss") and bossRows[1] then paint(focus.boss,bossRows[1].bar,bossRows[1].value) end
   if active("mobhp") then for _,r in ipairs(nearby) do paint(r.entity,r.bar,r.value) end end
  end
  for i=count+1,#slots do slots[i].q:Hide();slots[i].id=nil end
  for i,q in ipairs(pops) do
   q:Hide()
   local h=hits[i]
   if hitsOn and h and A.now-h.t<1.2 then
    local x,y=project(h.e)
    if x then
     local f=(A.now-h.t)/1.2
     q:SetPosition(x+(i%2==0 and 24 or -24)*z/scale.x,y+(34+(still and i*15 or f*50))*z/scale.y,0)
     q:SetScale(z/scale.x,z/scale.y,1);q:SetColour(1,.76,.38,still and 1 or 1-f*f)
     q:SetString(fmt("−%.1f",h.n));q:Show()
    end
   end
  end
  overlay:Show()
 end
 A.infoFrame=function()
  for i=1,math.min(4,#hits) do if A.now-hits[i].t>=1.2 then hits[i].e=nil end end
  local ok,err=pcall(frame)
  if not ok then
   call(overlay,"Hide");A.infoFrame=nil
   print("NOCTURNE: шкалы",err);A.note("Шкалы недоступны на этом устройстве")
  end
 end
end

end)()
F.store=(function()
-- Склад. Весь обмен идёт напрямую между двумя открытыми контейнерами.
-- Правила выдаются только известным ресурсам. Прочие вещи доступны для поиска.
local classes, titles, byname = {"all","wood","ore","plants","parts","seed","raw","meal"}, {
 all="Все группы", wood="Древесина", ore="Минералы", plants="Растения",
 parts="Материалы", seed="Семена", raw="Продукты", meal="Блюда", locked="Под защитой"
}, {}
local function define(group, names)
 for name in names:gmatch("%S+") do byname[name]=group end
end
define("wood","log charcoal boards driftwood_log pinecone acorn twiggy_nut")
define("ore","rocks flint goldnugget nitre cutstone marble moonrocknugget")
define("plants","cutgrass twigs cutreeds petals foliage reeds")
define("parts","silk rope papyrus waxpaper beardhair beefalowool pigskin stinger houndstooth boneshard")
define("raw","berries berries_juicy carrot carrot_cooked corn pumpkin tomato potato garlic asparagus pepper onion eggplant dragonfruit bird_egg egg meat smallmeat monstermeat fish morsel ice honey butter butterflywings")
define("meal","meatballs perogies bonestew ratatouille honeyham fishsticks frogglebunwich kabobs dragonpie baconeggs taffy")
local defaults = {log=10,twigs=10,cutgrass=10,flint=5,rocks=5}
local boxTypes={treasurechest="box",dragonflychest="box",icebox="cold",saltbox="salt"}
local function group(n)
 if n=="seeds" or n:match("_seeds$") then return "seed" end
 return byname[n] or "locked"
end
local function number(n,hi)
 return type(n)=="number" and n>=0 and n<=hi and n==math.floor(n)
end
local function stack(e)
 local s=e.replica and e.replica.stackable
 if not s then return 1,1 end
 local n=s.StackSize and s:StackSize()
 local m=s.OriginalMaxSize and s:OriginalMaxSize() or s.MaxSize and s:MaxSize()
 if not number(n,100000) or n<1 or not number(m,100000) or m<1 then return 0,0 end
 return n,m
end
local function safe(e)
 local r=e.replica
 local ii=r and r.inventoryitem
 if not ii or r.container or r.equippable or r.health or group(e.prefab)=="locked" then return false end
 if (ii.IsLockedInSlot and ii:IsLockedInSlot()) or
    (ii.CanGoInContainer and not ii:CanGoInContainer()) or
    (ii.CanOnlyGoInPocket and ii:CanOnlyGoInPocket()) then return false end
 for _,tag in ipairs({"irreplaceable","heavy","smallcreature","bundle","backpack","bundle_container","burning","spoiled","tool","armor","weapon"}) do
  if e:HasTag(tag) then return false end
 end
 return true
end
local function busy(c)
 return c.IsBusy and c:IsBusy() or c.classified and c.classified.IsBusy and c.classified:IsBusy()
end
local pots={cookpot=true,portablecookpot=true,archive_cookpot=true}
local function inventoryView(player,wantPots)
 local inv=player.replica and player.replica.inventory
 if not inv or not inv.GetOpenContainers then return nil,"Нет доступа к инвентарю" end
 if not inv.GetActiveItem or inv:GetActiveItem() then return nil,"Освободите руки" end
 local view={personal={},pots={},boxes={},index={},totals={},names={}}
 local function add(c,e,id,kind)
  if not c or busy(c) or not c.GetNumSlots or not c.GetItemInSlot then return false end
  local size=c:GetNumSlots()
  if not number(size,256) then return false end
  local row={c=c,e=e,id=id,kind=kind,size=size,slots={},counts={},used=0}
  row.readonly=c.IsReadOnlyContainer and c:IsReadOnlyContainer()
  local host=e.components and e.components.container
  if kind and host and host.IsOpenedByOthers and host:IsOpenedByOthers(player) then row.readonly=true end
  for i=1,size do
   local it=c:GetItemInSlot(i)
   if it then
    if not it:IsValid() or type(it.prefab)~="string" then return false end
    local n=stack(it)
    if n==0 then return false end
    local name=it.prefab
    row.slots[i]={e=it,n=n,name=name}
    row.counts[name]=(row.counts[name] or 0)+n
    row.used=row.used+1
   end
  end
  local list=kind=="pot" and view.pots or kind and view.boxes or view.personal
  list[#list+1]=row
  view.index[c]=row
  for k,n in pairs(row.counts) do
   view.names[k]=true
   if not kind then view.totals[k]=(view.totals[k] or 0)+n end
  end
  return true
 end
 local bag=inv.GetOverflowContainer and inv:GetOverflowContainer()
 if not add(inv,player,"p") or (bag and not add(bag,player,"b")) then return nil,"Обновляется инвентарь" end
 for k,v in pairs(inv:GetOpenContainers() or {}) do
  local e=type(k)=="number" and v or k
  local kind=e and (boxTypes[e.prefab] or wantPots and pots[e.prefab] and "pot")
  local c=kind and e.replica and e.replica.container
  if c and not view.index[c] and e:IsValid() and e.GUID and e.Transform and
     c.IsOpenedBy and c:IsOpenedBy(player) and not e:HasTag("burnt") and not e:HasTag("burning") and
     not e:HasTag("INLIMBO") and player:GetDistanceSqToInst(e)<=36 then
   add(c,e,tostring(e.GUID),kind)
  end
 end
 table.sort(view.boxes,function(a,b) return a.id<b.id end)
 for i,r in ipairs(view.boxes) do r.label="№"..i end
 table.sort(view.pots,function(a,b) return a.id<b.id end)
 for i,r in ipairs(view.pots) do r.label="Казан "..i end
 return view
end
-- Проверяем совместимость каждой ячейки. Решение сервера всегда окончательное.
local function room(r,it)
 local c=r.c
 if r.readonly or not c.CanTakeItemInSlot or not c:CanTakeItemInSlot(it) then return 0,0 end
 local _,limit=stack(it)
 local accepts=not c.AcceptsStacks or c:AcceptsStacks()
 local merge,free=0,0
 for i=1,r.size do
  if c:CanTakeItemInSlot(it,i) then
   local x=r.slots[i]
   if not x then free=free+(accepts and limit or 1)
   elseif accepts and x.name==it.prefab and safe(x.e) then
    local s=x.e.replica.stackable
    if s and s.CanStackWith and s:CanStackWith(it) then
     local _,max=stack(x.e)
     merge=merge+math.max(0,max-x.n)
    end
   end
  end
 end
 return merge+free,merge
end
return function(A)
 local cfg=type(A.cfg.store)=="table" and A.cfg.store or {}
 A.cfg.store=cfg
 cfg.reserve=type(cfg.reserve)=="table" and cfg.reserve or {}
 local function reserve(n)
  local v=cfg.reserve[n]
  if number(v,999) then return v end
  return defaults[n] or (group(n)=="meal" and 3) or 0
 end
 local filter,selected,mode=1,nil,1
 local roles,book,history={}, {}, {}
 local preview,job,pending,watch,cooldown
 local modes={"Выложить","Пополнить","По местам"}
 local function log(line)
  table.insert(history,1,line)
  if #history>12 then table.remove(history) end
 end
 local function step(i,t) return (i%#t)+1 end
 local function passes(n)
  return (not selected or selected==n) and (filter==1 or group(n)==classes[filter])
 end
 local function role(r) return classes[roles[r.id] or 1] end
 local function accepts(r,n)
  if not r.kind or r.kind=="pot" then return true end
  local g=group(n)
  if role(r)~="all" and role(r)~=g then return false end
  if r.kind=="box" then return g~="raw" and g~="meal" and g~="seed" end
  if r.kind=="salt" then return g=="raw" end
  return g=="raw" or g=="meal" or g=="seed"
 end
 local function eligible(src,dst,x,n)
  if src==dst or src.readonly or dst.readonly or not safe(x.e) or A.protected(x.e) then return false end
  if not accepts(dst,x.name) then return false end
  if src.kind and dst.kind then
   if role(dst)~=group(x.name) or role(src)==role(dst) then return false end
  end
  return src.c.MoveItemFromCountOfSlot or (src.c.MoveItemFromAllOfSlot and x.n==n)
 end
 -- Объём общей свободной ячейки резервируется за одной строкой плана.
 -- Неполные стопки учитываются отдельно по каждому виду.
 local function plan(v,which,only)
  local q={at=A.now,index=1,units=0,done=0,mode=which}
  local totals={}
  for n,a in pairs(v.totals) do totals[n]=a end
  local sources=which==1 and v.personal or v.boxes
  local targets=which==2 and {v.personal[1]} or v.boxes
  local reservations={}
  for _,src in ipairs(sources) do
   for slot=1,src.size do
    local x=src.slots[slot]
    if x and (only and x.name==only or not only and passes(x.name)) and safe(x.e) and not A.protected(x.e) then
     local n=x.name
     local personal=totals[n] or 0
     local need=which==1 and personal-reserve(n) or which==2 and reserve(n)-personal or x.n
     if need>0 then
      local best,bscore
      for _,dst in ipairs(targets) do
       if src~=dst and accepts(dst,n) and not dst.readonly then
        local remaining,merge=room(dst,x.e)
        local _,max=stack(x.e)
        if dst.c.AcceptsStacks and not dst.c:AcceptsStacks() then max=1 end
        local used=reservations[dst] or {free=0}
        local excess=math.max(0,remaining-merge-used.free*max)
        local join=math.max(0,merge-(used[n] or 0))
        local count=math.min(need,x.n,join+excess,max)
        local score=(role(dst)==group(n) and 1000 or 0)+(join>0 and 200 or 0)+count
        if count>0 and (not best or score>bscore) and eligible(src,dst,x,count) then
         bscore=score
         best={src=src.c,dst=dst.c,from=src.label or (src.id=="b" and "Рюкзак" or "Сумка"),
          to=dst.label or "Сумка",n=n,slot=slot,item=x.e,amount=count,size=x.n,
          join=math.min(join,count),max=max,target=dst}
        end
       end
      end
      if best then
       local dst=best.target
       local used=reservations[dst] or {free=0}
       used.free=used.free+math.ceil((best.amount-best.join)/best.max)
       used[n]=(used[n] or 0)+best.join
       reservations[dst]=used
       best.target=nil
       q[#q+1]=best
       q.units=q.units+best.amount
       totals[n]=personal+(which==1 and -best.amount or which==2 and best.amount or 0)
       if #q>=20 then return q end
      end
     end
    end
   end
  end
  return q
 end
 local function report(reason)
  local line=reason.." · "..(job and job.done or 0).." шт."
  log(line)
  if watch then A.note(line) end
  return line
 end
 local function errorStop(reason)
  if pending then cooldown=A.now+6 end
  pending=nil
  return "ошибка",report(reason)
 end
 local function begin(v)
  preview=plan(v,mode)
  if #preview==0 then
   preview=nil
   A.note("Нет доступных переносов. Проверьте запас, место и роли.")
  end
 end
 local function tick(m)
  if cooldown and cooldown>A.now then return "ожидает","Сверка с сервером" end
  if not job and not watch then return "готов","Составьте план и подтвердите" end
  if A.by.kitchen and A.by.kitchen.enabled and not A.by.kitchen.paused and not pending then return "ожидает","Сначала завершите готовку" end
  local v,why=inventoryView(A.p,job and job.quick)
  if not v then
   if pending and A.now>=pending.timeout then return errorStop("Проверьте вещи") end
   if pending then A.claim(.7) end
   return "ожидает",why
  end
  if not job and watch then
   local r=v.index[watch.c]
   if not r or r.e~=watch.e then return "завершён","Сундук закрыт" end
   if r.readonly or A.protected(watch.n) or reserve(watch.n)~=watch.target then return errorStop("Правила изменились") end
   if (v.totals[watch.n] or 0)>=watch.target then return "готов","Запас в норме" end
   v.boxes={r}
   job=plan(v,2,watch.n)
   if #job==0 then job=nil;return "ожидает","Нет места или остатка" end
  end
  local z=job[job.index]
  local src,dst=v.index[z.src],v.index[z.dst]
  if pending then
   local function count(r) return r.kind and (r.counts[z.n] or 0) or (v.totals[z.n] or 0) end
   if src and dst and pending.a-count(src)==z.amount and count(dst)-pending.b==z.amount then
    pending=nil
    job.done=job.done+z.amount
    job.index=job.index+1
    log(z.from.." → "..z.to.." · "..A.name(z.n).." × "..z.amount)
    if job.index>#job then
     local result=report("Перенесено")
     job=nil
     if watch then return "готов",result end
     return "завершён",result,1
    end
    job.at=A.now
   elseif A.now>=pending.timeout then return errorStop("Нет ответа, проверьте вещи")
   else A.claim(.7);return "ожидает","Проверка двух сторон",job.done/job.units end
   return "работает","Подтверждено "..job.done,job.done/job.units
  end
  if not src or not dst or A.now-job.at>(job.quick and 5 or 45) then return errorStop("Обновите план") end
  local x=src.slots[z.slot]
  local total=v.totals[z.n] or 0
  if not x or x.e~=z.item or x.name~=z.n or x.n~=z.size or not eligible(src,dst,x,z.amount) or
     (job.mode==1 and total-z.amount<reserve(z.n)) or (job.mode==2 and total+z.amount>reserve(z.n)) or
     room(dst,x.e)<z.amount then return errorStop("Состав изменился") end
  pending={a=src.kind and src.counts[z.n] or total,b=dst.kind and (dst.counts[z.n] or 0) or total,timeout=A.now+6}
  A.claim(1)
  local sent
  if x.n==z.amount and src.c.MoveItemFromAllOfSlot then
   sent=src.c:MoveItemFromAllOfSlot(z.slot,dst.e)
  else
   sent=src.c:MoveItemFromCountOfSlot(z.slot,dst.e,z.amount)
  end
  if sent==false then return errorStop("Перенос отклонён") end
  return "работает",A.name(z.n).." × "..z.amount,job.done/job.units
 end
 local function stop()
  if pending then cooldown=A.now+6;A.note("Запрос отправлен. Проверьте вещи.") end
  preview,job,pending,watch=nil,nil,nil,nil
 end
 local function setFilter()
  filter=step(filter,classes)
  selected=nil
  preview=nil
 end
 local function choose(n)
  selected=n;filter=1;preview=nil
  A.note(n and A.name(n) or "Выбраны все предметы")
 end
 local function rows(m)
  local t={}
  local function line(text,value,tap,icon,bar)
   t[#t+1]={text=text,value=value,tap=tap,icon=icon,bar=bar}
  end
  if job or watch then
   if watch then line("Автозапас",A.name(watch.n),nil,watch.n) end
   if job then line("Подтверждено",job.done.." / "..job.units,nil,nil,job.done/job.units) end
   line("Остановить","Без повтора",function() A.stop("store") end)
  elseif preview then
   local expected=preview
   line("Перенести "..expected.units.." шт.","Подтвердить",function()
    if preview~=expected or job or watch then return end
    if A.now-expected.at>45 then preview=nil;A.note("Составьте план заново");return end
    job=expected;preview=nil
    if not m.enabled then A.start("store") end
   end,"backpack")
   line("Отменить план","Без переноса",function() preview=nil end)
   for _,z in ipairs(expected) do line(A.name(z.n).." × "..z.amount,z.from.." → "..z.to,nil,z.n) end
  else
   line("Операция",modes[mode],function() mode=step(mode,modes) end,"treasurechest")
   line("Показать план","Без переноса",function()
    local v,why=inventoryView(A.p)
    if not v or #v.boxes==0 then A.note(why or "Откройте сундук или холодильник");return end
    begin(v)
   end,"blueprint")
   line("Группа",titles[classes[filter]],setFilter)
   line("Предмет",selected and A.name(selected) or "Все",function()
    if selected then choose(nil) else A.note("Нажмите на предмет в каталоге склада") end
   end,selected)
  end
  for _,h in ipairs(history) do line(h) end
  return t
 end
 A.add{id="store",oneshot=true,title="Умный склад",group="Склад",desc="Откройте хранилища. Проверьте план перед переносом.",icon="treasurechest",
  holds=function() return job~=nil or pending~=nil end,priority=52,interval=.45,tick=tick,rows=rows,stop=stop}
 local function available()
  if job or watch then A.note("Сначала остановите склад");return false end
  preview=nil
  return true
 end
 local function pin(n)
  if available() then
   if type(A.cfg.pins)~="table" then A.cfg.pins={} end
   A.cfg.pins[n]=not A.protected(n) or nil
   A.note(A.protected(n) and "Закреплено для всех модулей" or "Защита снята")
  end
 end
 local function change(n,delta)
  if not available() then return end
  if delta then cfg.reserve[n]=math.max(0,math.min(999,reserve(n)+delta))
  else cfg.reserve[n]=nil end
 end
 local function stock()
  local t={}
  local function line(text,value,tap,icon,bar)
   t[#t+1]={text=text,value=value,tap=tap,icon=icon,bar=bar}
  end
  local v,why=inventoryView(A.p)
  if not v then line(why);return t end
  if selected then
   local n=selected
   local target=reserve(n)
   local held=v.totals[n] or 0
   line(A.name(n),"К списку",function() choose(nil) end,n)
   line("При себе",tostring(held),nil,nil,target>0 and math.min(1,held/target) or nil)
   line("Защита во всех модулях",A.protected(n) and "Снять" or "Закрепить",function() pin(n) end)
   if group(n)~="locked" then
    line("Запас "..target,"Сбросить",function() change(n) end)
    for _,stepSize in ipairs({1,5,10,-1,-5,-10}) do
     local d=stepSize
     line(d>0 and "Оставлять больше" or "Оставлять меньше",string.format("%+d",d),function() change(n,d) end)
    end
   else line("Перенос запрещён") end
   for _,r in ipairs(v.boxes) do
    local qty=r.counts[n]
    if qty then
     local chest,container=r.e,r.c
     line(r.label.." · "..A.name(r.e),qty.." шт.",nil,r.e.prefab)
     if not watch and not job and target>0 and group(n)~="locked" and not r.readonly and not A.protected(n) then
      line("Автозапас из "..r.label,"Брать до "..target,function()
       if watch or job or selected~=n or A.protected(n) or reserve(n)~=target then return end
       preview=nil
       watch={n=n,target=target,e=chest,c=container}
       if not A.by.store.enabled then A.start("store") end
       A.note("До закрытия сундука. Стоп в разделе «Умный склад».")
      end,"backpack")
     end
    end
   end
   if watch then line("Автозапас","Стоп",function() A.stop("store") end) end
   for _,r in ipairs(book) do
    if r.counts[n] then line("Запись · "..r.pos,"≈ "..r.counts[n].." шт.") end
   end
   return t
  end
  line("Фильтр",titles[classes[filter]],setFilter)
  line("При себе / в открытых",#v.boxes.." хранил.")
  local names={}
  for k in pairs(defaults) do v.names[k]=true end
  for k in pairs(cfg.reserve) do if type(k)=="string" then v.names[k]=true end end
  for _,r in ipairs(book) do for k in pairs(r.counts) do v.names[k]=true end end
  for k in pairs(v.names) do if passes(k) then names[#names+1]={id=k,title=A.name(k)} end end
  table.sort(names,function(a,b) return a.title<b.title end)
  for _,item in ipairs(names) do
   local n=item.id
   local held,stored=v.totals[n] or 0,0
   for _,r in ipairs(v.boxes) do stored=stored+(r.counts[n] or 0) end
   line(item.title,held.." / "..stored,function() choose(n) end,n)
  end
  return t
 end
 A.add{id="stock",title="Каталог и запасы",group="Склад",desc="Выберите вещь для поиска, защиты и настройки резерва.",icon="backpack",rows=stock}
 local function location(e)
  local x,_,z=e.Transform:GetWorldPosition()
  return string.format("%.1f / %.1f",x,z)
 end
 local function record()
  local v,why=inventoryView(A.p)
  if not v or #v.boxes==0 then A.note(why or "Нет открытых хранилищ");return end
  for _,r in ipairs(v.boxes) do
   local pos=location(r.e)
   for i=#book,1,-1 do if book[i].pos==pos then table.remove(book,i) end end
   table.insert(book,1,{pos=pos,counts=r.counts,at=A.now,kind=r.e.prefab})
   if #book>32 then table.remove(book) end
  end
  A.note("Записано хранилищ: "..#v.boxes)
 end
 local function shelves()
  local v,why=inventoryView(A.p)
  local t={{text="Запомнить открытые",value="До выхода",tap=record,icon="papyrus"}}
  if not v or #v.boxes==0 then t[#t+1]={text=why or "Откройте хранилище рядом"} end
  for _,r in ipairs(v and v.boxes or {}) do
   local id,kind=r.id,r.kind
   t[#t+1]={text=r.label.." · "..A.name(r.e),value=location(r.e),icon=r.e.prefab}
   local function nextRole()
    if not available() then return end
    repeat roles[id]=step(roles[id] or 1,classes)
    until roles[id]==1 or accepts(r,({wood="log",ore="flint",plants="twigs",parts="rope",raw="ice",meal="meatballs",seed="seeds"})[role(r)])
   end
   t[#t+1]={text=r.readonly and "Только просмотр" or "Назначение",value=titles[role(r)],tap=not r.readonly and nextRole or nil}
   t[#t+1]={text="Занято ячеек",value=r.used.." / "..r.size,bar=r.used/math.max(1,r.size)}
  end
  if #book>0 then
   t[#t+1]={text="Старые сведения",value="Забыть все",tap=function() book={} end}
   for _,r in ipairs(book) do
    t[#t+1]={text=r.pos,value=math.floor((A.now-r.at)/60).." мин. назад",icon=r.kind}
   end
  end
  return t
 end
 A.add{id="shelves",title="Карта хранилищ",group="Склад",desc="Координаты и роли на эту сессию. Записи доступны в каталоге.",icon="boards",rows=shelves}
 -- #1. Подмена действует только на компонент текущего игрока. Существующие слоты не меняются.
 local bound,hook,previous
 local function unbind()
  if bound and rawget(bound,"GetNextAvailableSlot")==hook then
   rawset(bound,"GetNextAvailableSlot",previous)
  end
  bound,hook,previous=nil,nil,nil
 end
 local function equipTick(m)
  local inv=A.p.components and A.p.components.inventory
  if not A.host or type(inv)~="table" or type(inv.GetNextAvailableSlot)~="function" or
     type(inv.CanTakeItemInSlot)~="function" or not number(inv.maxslots,256) or not inv.itemslots then
   return "ошибка","Нужен локальный инвентарь хоста"
  end
  if bound and (bound~=inv or inv.GetNextAvailableSlot~=hook) then return "ошибка","Изменился обработчик" end
  if not bound then
   local original=inv.GetNextAvailableSlot
   previous=rawget(inv,"GetNextAvailableSlot")
   local function findSlot(item)
    if A.closed or not m.enabled or m.paused or A.paused or m.state=="приостановлен" or
       ThePlayer~=A.p or A.p:HasTag("playerghost") or not item or not item.components or
       not item.components.equippable or item.components.stackable or A.protected(item) then return end
    local low=math.max(1,inv.maxslots-(cfg.short and 4 or inv.maxslots)+1)
    for k=inv.maxslots,low,-1 do
     if not inv.itemslots[k] and inv:CanTakeItemInSlot(item,k) then return k end
    end
   end
   local own
   own=function(self,item,...)
    if self==inv and hook==own then
     local ok,k=pcall(findSlot,item)
     if ok and k then return k,self.itemslots end
    end
    return original(self,item,...)
   end
   bound,hook=inv,own
   rawset(inv,"GetNextAvailableSlot",own)
  end
  return "готов","Новая экипировка справа"
 end
 A.add{id="gearorder",title="Правая полка",group="Склад",desc="Новые предметы экипировки справа. Только у хоста.",icon="strawhat",
  interval=3,tick=equipTick,stop=unbind,rows=function()
   return {{text="Искать справа",value=cfg.short and "4 ячейки" or "Весь ряд",tap=function() cfg.short=not cfg.short end},
    {text=A.host and "Занятые места сохраняются" or "Нужны права хоста"}}
  end}
 -- #5. Без замены состояния bundling у всего сервера и без удалённого исполнения.
 local peek
 local function bundleList()
  local v,why=inventoryView(A.p)
  if not v then return {},why end
  local list={}
  for _,source in ipairs({v.personal,v.boxes}) do
   for _,r in ipairs(source) do
    for i=1,r.size do
     local x=r.slots[i]
     if x and x.e:HasTag("canpeek") and not x.e:HasTag("smolder") and not x.e:HasTag("fire") then
      list[#list+1]={item=x.e,c=r.c,slot=i,readonly=r.readonly,label=(r.label or (r.id=="p" and "Сумка" or "Рюкзак")).." · "..i}
     end
    end
   end
  end
  return list
 end
 local function peekTick()
  if not A.host then return "ошибка","Гостю доступен список" end
  if not peek then return "готов","Выберите свёрток" end
  if A.now-peek.at>8 then return "ошибка","Выберите заново" end
  local loco=A.p.components and A.p.components.locomotor
  if not (loco and loco.PushAction and ACTIONS and ACTIONS.PEEKBUNDLE and BufferedAction) then
   return "ошибка","Осмотр недоступен"
  end
  if A.call(A.p.replica.rider,"IsRiding") then return "ожидает","Спешитесь" end
  for _,row in ipairs(bundleList()) do
   if row.item==peek.item and row.slot==peek.slot and row.c==peek.c and not row.readonly and not A.protected(row.item) then
    A.claim(1)
    local result=loco:PushAction(BufferedAction(A.p,row.item,ACTIONS.PEEKBUNDLE),true)
    if result==false then return "ошибка","Игра отклонила осмотр" end
    return "завершён","Осмотр запрошен"
   end
  end
  return "ошибка","Свёрток недоступен"
 end
 A.add{id="bundles",oneshot=true,title="Свёртки",group="Склад",desc="Вещи в сумке и открытых хранилищах. Осмотр у хоста.",icon="bundle",
  tick=peekTick,stop=function() peek=nil end,rows=function(m)
   local list,why=bundleList()
   local t={}
   for _,x in ipairs(list) do
    local r=x
    local function request()
     if peek then return end
     r.at=A.now;peek=r
     if not m.enabled then A.start("bundles") end
    end
    local allowed=A.host and not r.readonly and not A.protected(r.item)
    t[#t+1]={text=r.label,value=allowed and "Осмотреть" or "Свёрток",tap=allowed and request or nil,icon=r.item.prefab}
   end
   if #t==0 then t[1]={text=why or "Нет доступных свёртков"} end
   return t
  end}
 -- #7. Одна строка соответствует одной определённой паре источник → получатель.
 -- Никакие обработчики обычных касаний инвентаря не подменяются.
 local quickDirection,quickSize=1,1
 local labels={"В хранилище","Из хранилища","В казан","Из казана"}
 local amounts={"Один","Половина","Вся стопка"}
 local function quick()
  if job or watch then
   return {{text="Склад занят",value="Остановить",tap=function() A.stop("store") end}}
  end
  local t={{text="Направление",value=labels[quickDirection],tap=function() quickDirection=step(quickDirection,labels) end}}
  if quickDirection~=3 then
   t[2]={text="Количество",value=amounts[quickSize],tap=function() quickSize=step(quickSize,amounts) end}
  end
  local v,why=inventoryView(A.p,true)
  if not v then t[#t+1]={text=why};return t end
  local before=#t
  local outgoing=quickDirection==1 or quickDirection==3
  local boxes=quickDirection<=2 and v.boxes or v.pots
  local inputs=outgoing and v.personal or boxes
  local outputs=outgoing and boxes or {v.personal[1]}
  for _,src in ipairs(inputs) do
   for slot=1,src.size do
    local x=src.slots[slot]
    if x and safe(x.e) and not A.protected(x.e) then
     for _,dst in ipairs(outputs) do
      if accepts(dst,x.name) then
       local _,max=stack(x.e)
       local limit=outgoing and (v.totals[x.name]-reserve(x.name)) or x.n
       local qty=(quickDirection==3 or quickSize==1) and 1 or quickSize==2 and math.max(1,math.floor(x.n/2)) or x.n
       local amount=math.min(qty,limit,max,(room(dst,x.e)))
       if amount>0 and eligible(src,dst,x,amount) then
        local z={src=src.c,dst=dst.c,from=src.label or (src.id=="b" and "Рюкзак" or "Сумка"),
         to=dst.label or "Сумка",n=x.name,slot=slot,item=x.e,amount=amount,size=x.n}
        local function transfer()
         if job or watch then return end
         preview=nil
         job={z,at=A.now,index=1,units=amount,done=0,mode=outgoing and 1 or 4,quick=true}
         if not A.by.store.enabled then A.start("store") end
        end
        t[#t+1]={text=A.name(x.name).." × "..amount,value=z.from.." → "..z.to,icon=x.name,tap=transfer}
       end
      end
     end
    end
   end
  end
  if before==#t then t[#t+1]={text=#boxes==0 and (quickDirection<=2 and "Откройте хранилище" or "Откройте казан") or "Нет вещей сверх резерва"} end
  return t
 end
 A.add{id="transfer",title="Быстрый перенос",group="Склад",desc="Касание строки отправит указанное количество. Резерв остаётся.",icon="rope",rows=quick}
 -- #24. Только две стопки, оставленные игроком после активации. Чужие вещи не затрагиваются.
 local dropped={}
 local function ground(item)
  if not item or not item:IsValid() or item.sg or item.Light or not item.Physics or not item.components or
     item.components.health or item.components.locomotor or item.components.perishable or not item.components.stackable or
     not item.components.inventoryitem or item.components.inventoryitem:IsHeld() or item:HasTag("INLIMBO") or
     item:HasTag("smolder") or not safe(item) or A.protected(item) then return false end
  local k=group(item.prefab)
  return (k=="wood" or k=="ore" or k=="parts" or k=="plants") and A.p:GetDistanceSqToInst(item)<=25
 end
 local function onDrop(_,d)
  local m=A.by.stacks
  if not m.enabled or m.paused or A.paused or not A.host or not d or not d.item then return end
  for _,r in ipairs(dropped) do if r.item==d.item then return end end
  dropped[#dropped+1]={item=d.item,at=A.now}
  if #dropped>12 then table.remove(dropped,1) end
 end
 local function groundTick(m)
  if not A.host then return "ошибка","Нужны права хоста" end
  for i=#dropped,1,-1 do
   local r=dropped[i]
   if A.now-r.at>15 or (A.now-r.at>=1 and not ground(r.item)) then table.remove(dropped,i) end
  end
  for i=1,#dropped do
   local a=dropped[i].item
   if A.now-dropped[i].at>=1 then
    for j=i+1,#dropped do
     local b=dropped[j].item
     if A.now-dropped[j].at>=1 and a.prefab==b.prefab and a:GetDistanceSqToInst(b)<=m.radius*m.radius then
      local sa=a.components.stackable
      local ar=a.replica.stackable
      local na,max=stack(a)
      local nb=stack(b)
      if na>0 and nb>0 and na+nb<=max and ar and ar.CanStackWith and ar:CanStackWith(b) and sa.Put and not sa:IsFull() then
       table.remove(dropped,j)
       A.claim(.55)
       sa:Put(b)
       if not a:IsValid() or stack(a)~=na+nb or b:IsValid() then return "ошибка","Проверьте стопки" end
       m.merges=m.merges+1
       return "работает",A.name(a).." × "..(na+nb)
      end
     end
    end
   end
  end
  return "готов","Объединено пар: "..m.merges
 end
 A.add{id="stacks",title="Собрать стопки",group="Склад",desc="У хоста. Только свои свежие выбросы материалов, без перемещения игрока.",
  icon="cutstone",interval=.65,radius=2,merges=0,tick=groundTick,stop=function() dropped={} end,
  rows=function(m)
   return {{text="Радиус объединения",value=tostring(m.radius),tap=function() m.radius=m.radius%4+1 end},
    {text="Пары за сессию",value=tostring(m.merges)},{text="Срок ожидания",value="15 секунд"}}
  end}
 A.listen(A.p,"dropitem",onDrop)
end

end)()
F.kitchen=(function()
-- Справочные названия и исходные комбинации из mq187_kitchen. Все комбинации проходят проверку текущей сборкой.
local aliases={cookedsmallmeat="smallmeat_cooked",cookedmonstermeat="monstermeat_cooked",cookedmeat="meat_cooked"}
local ru={meatballs="Фрикадельки",perogies="Пельмени",dragonpie="Пирог из питайи",honeyham="Медовый рулет",honeynuggets="Медовые кусочки",fishsticks="Рыбные палочки",bonestew="Мясное рагу",butterflymuffin="Маффин",trailmix="Ореховая смесь",fruitmedley="Фруктовый салат",baconeggs="Яичница с беконом",waffles="Вафли",ratatouille="Рататуй",jellybeans="Желейные бобы",monsterlasagna="Лазанья монстра",wetgoop="Несъедобная жижа",meat="Мясо",monstermeat="Мясо монстра",smallmeat="Кусочек мяса",ice="Лёд",berries="Ягоды",berries_juicy="Сочные ягоды",bird_egg="Яйцо",honey="Мёд",twigs="Ветки",carrot="Морковь",potato="Картофель",tomato="Помидор",corn="Кукуруза",dragonfruit="Питайя",fish="Рыба",pondfish="Рыба",pumpkin="Тыква",mushroom="Гриб",butterflywings="Крылья бабочки"}
local examples={
 butterflymuffin="butterflywings carrot berries ice",frogglebunwich="froglegs carrot berries ice",taffy="honey honey honey ice",
 pumpkincookie="pumpkin honey honey ice",stuffedeggplant="eggplant carrot ice ice",fishsticks="fishmeat_small twigs ice ice",
 honeynuggets="smallmeat honey ice ice",honeyham="meat meat honey ice",dragonpie="dragonfruit twigs twigs twigs",
 kabobs="meat twigs berries ice",mandrakesoup="mandrake twigs twigs twigs",baconeggs="meat monstermeat bird_egg bird_egg",
 meatballs="monstermeat ice ice ice",bonestew="meat meat monstermeat ice",perogies="monstermeat bird_egg carrot ice",
 turkeydinner="drumstick drumstick meat berries",ratatouille="carrot ice ice ice",jammypreserves="berries berries berries berries",
 fruitmedley="pomegranate pomegranate pomegranate twigs",fishtacos="fishmeat_small corn ice ice",waffles="butter berries bird_egg ice",
 monsterlasagna="monstermeat monstermeat ice ice",powcake="corn honey twigs twigs",unagi="pondeel cutlichen ice ice",
 wetgoop="monstermeat twigs twigs twigs",flowersalad="cactus_flower carrot carrot ice",icecream="butter honey ice ice",
 watermelonicle="watermelon ice twigs ice",trailmix="acorn_cooked berries berries berries",hotchili="meat meat tomato pepper",
 guacamole="mole cactus_meat ice ice",jellybean="royal_jelly ice ice ice",jellybeans="royal_jelly ice ice ice",
 potatotornado="potato twigs ice ice",mashedpotatoes="potato potato garlic ice",asparagussoup="asparagus asparagus carrot berries",
 vegstinger="tomato tomato tomato ice",bananapop="cave_banana ice ice twigs",frozenbananadaiquiri="cave_banana ice ice ice",
 bananajuice="cave_banana cave_banana berries berries",ceviche="fishmeat fishmeat ice ice",salsa="tomato onion ice ice",
 pepperpopper="pepper smallmeat ice ice",californiaroll="kelp kelp fishmeat_small fishmeat_small",
 seafoodgumbo="berries fishmeat fishmeat_small pondeel",surfnturf="fishmeat fishmeat meat berries",
 lobsterbisque="wobster_sheller_land ice ice ice",lobsterdinner="wobster_sheller_land butter berries berries",
 barnaclepita="barnacle carrot ice ice",barnaclesushi="barnacle kelp bird_egg ice",barnaclinguine="barnacle barnacle carrot carrot",
 barnaclestuffedfishhead="barnacle fishmeat_small fishmeat_small ice",leafloaf="plantmeat plantmeat ice ice",
 leafymeatburger="plantmeat onion carrot ice",leafymeatsouffle="plantmeat plantmeat honey honey",meatysalad="plantmeat carrot carrot carrot",
 shroomcake="moon_cap red_cap blue_cap green_cap",sweettea="forgetmelots honey ice ice",koalefig_trunk="trunk_summer fig ice ice",
 figatoni="fig carrot carrot ice",figkabab="fig twigs meat ice",frognewton="fig froglegs berries ice",
 bunnystew="smallmeat ice ice ice",justeggs="bird_egg bird_egg bird_egg ice",veggieomlet="bird_egg carrot ice ice",
 talleggs="tallbirdegg carrot ice ice",beefalofeed="twigs twigs twigs acorn",beefalotreat="twigs acorn forgetmelots ice",
 shroombait="moon_cap moon_cap monstermeat ice",batnosehat="batnose kelp butter ice",dustmeringue="refined_dust ice ice ice",
 nightmarepie="nightmarefuel nightmarefuel potato onion",voltgoatjelly="lightninggoathorn honey honey ice",
 glowberrymousse="wormlight pomegranate berries berries",frogfishbowl="froglegs froglegs fishmeat ice",
 dragonchilisalad="dragonfruit pepper ice ice",gazpacho="asparagus asparagus ice ice",potatosouffle="potato potato bird_egg ice",
 monstertartare="monstermeat monstermeat ice ice",freshfruitcrepes="pomegranate pomegranate butter honey",
 bonesoup="boneshard boneshard onion ice",moqueca="fishmeat onion tomato ice"
}
local namesru={
 butterflymuffin="Маффин",frogglebunwich="Лягушачий бутерброд",taffy="Ириски",pumpkincookie="Тыквенное печенье",stuffedeggplant="Фаршированный баклажан",
 kabobs="Кебаб",mandrakesoup="Суп из мандрагоры",turkeydinner="Ужин из индейки",jammypreserves="Варенье",powcake="Порошковый пирог",
 unagi="Унаги",flowersalad="Цветочный салат",icecream="Мороженое",watermelonicle="Арбузный лёд",hotchili="Острый чили",guacamole="Гуакамоле",
 jellybean="Желейные бобы",potatotornado="Картофельная спираль",mashedpotatoes="Картофельное пюре",asparagussoup="Суп из спаржи",
 vegstinger="Овощной коктейль",bananapop="Банановое эскимо",frozenbananadaiquiri="Банановый дайкири",bananajuice="Банановый коктейль",
 ceviche="Севиче",salsa="Сальса",pepperpopper="Фаршированный перец",californiaroll="Ролл Калифорния",seafoodgumbo="Суп из морепродуктов",
 surfnturf="Мясо с морепродуктами",lobsterbisque="Суп из омара",lobsterdinner="Ужин из омара",
 barnaclepita="Пита с моллюском",barnaclesushi="Суши с моллюском",barnaclinguine="Паста с моллюсками",barnaclestuffedfishhead="Рыбья голова",
 leafloaf="Рулет из листового мяса",leafymeatburger="Листовой бургер",leafymeatsouffle="Желе из листового мяса",meatysalad="Мясной салат",
 shroomcake="Грибной торт",sweettea="Сладкий чай",koalefig_trunk="Хобот с инжиром",figatoni="Паста с инжиром",figkabab="Кебаб с инжиром",
 frognewton="Лягушка с инжиром",bunnystew="Кроличье рагу",justeggs="Яичница",veggieomlet="Овощной омлет",talleggs="Завтрак из большого яйца",
 beefalofeed="Корм бифало",beefalotreat="Лакомство бифало",shroombait="Грибная приманка",batnosehat="Шляпа из носа летучей мыши",
 dustmeringue="Пылевое безе",nightmarepie="Кошмарный пирог",voltgoatjelly="Электрическое желе",glowberrymousse="Светящийся мусс",
 frogfishbowl="Лягушачье рыбное блюдо",dragonchilisalad="Острый салат из питайи",gazpacho="Гаспачо",potatosouffle="Картофельное суфле",
 monstertartare="Тартар из монстра",freshfruitcrepes="Фруктовые блинчики",bonesoup="Костный бульон",moqueca="Мокека",
 fishmeat="Рыбное филе",fishmeat_small="Маленькое филе",froglegs="Лягушачья лапка",drumstick="Голень",butter="Масло",
 cave_banana="Банан",pomegranate="Гранат",eggplant="Баклажан",onion="Лук",garlic="Чеснок",pepper="Перец",asparagus="Спаржа",watermelon="Арбуз",
 kelp="Ламинария",cutlichen="Лишайник",pondeel="Угорь",acorn="Берёзовый орех",acorn_cooked="Жареный орех",cactus_flower="Цветок кактуса",
 cactus_meat="Кактус",mole="Крот",royal_jelly="Маточное молочко",plantmeat="Листовое мясо",barnacle="Моллюск",fig="Инжир",
 wobster_sheller_land="Омар",red_cap="Красный гриб",blue_cap="Синий гриб",green_cap="Зелёный гриб",moon_cap="Лунный гриб",forgetmelots="Незабудка",
 trunk_summer="Хобот",tallbirdegg="Яйцо высокой птицы",nightmarefuel="Топливо ужаса",boneshard="Осколок кости",lightninggoathorn="Рог вольт-козы",
 wormlight="Светящаяся ягода",batnose="Нос летучей мыши",refined_dust="Пыль",mandrake="Мандрагора",butterflywings="Крылья бабочки"
}
for n,v in pairs(namesru) do ru[n]=ru[n] or v end
local function copy(t)
 local c={}
 for k,v in pairs(t) do c[k]=v end
 return c
end
local function tally(items)
 local c={}
 for _,v in ipairs(items) do c[v]=(c[v] or 0)+1 end
 return c
end
local function signature(items)
 local sorted=copy(items)
 table.sort(sorted)
 return table.concat(sorted,":")
end
local function database()
 local ok,c=pcall(require,"cooking")
 if ok and type(c)=="table" and type(c.recipes)=="table" and type(c.ingredients)=="table" then return c end
end
local function recipes(c,pot)
 local rows={}
 for id,r in pairs(c.recipes[pot] or {}) do
  if type(r)=="table" and type(r.test)=="function" then
   rows[#rows+1]={id=r.name or id,r=r,rank=tonumber(r.priority) or 0}
  end
 end
 table.sort(rows,function(a,b)
  if a.rank==b.rank then return a.id<b.id end
  return a.rank>b.rank
 end)
 return rows
end

-- Don't roll cooking RNG. An error in a higher priority predicate makes the outcome unknown.
local function predict(c,pot,rows,items)
 if #items~=4 then return end
 local names,tags={},{}
 for _,id in ipairs(items) do
  local key=aliases[id] or id
  local ing=c.ingredients[key]
  if not ing then return end
  names[key]=(names[key] or 0)+1
  for k,v in pairs(ing.tags or {}) do
   if type(v)~="number" then return end
   tags[k]=(tags[k] or 0)+v
  end
 end
 local rank,winner
 for _,row in ipairs(rows) do
  if rank and row.rank<rank then break end
  local ok,yes=pcall(row.r.test,pot,names,tags)
  if not ok then return nil,"Ошибка проверки рецепта" end
  if yes then
   rank=row.rank
   if (tonumber(row.r.weight) or 1)>0 then
    if winner then return nil,"Возможны разные блюда" end
    winner=row
   end
  end
 end
 return winner,"Рецепт неизвестен"
end
local function example(c,pot,rows,row)
 local card=row.r.card_def
 local list={}
 if type(card)=="table" and type(card.ingredients)=="table" then
  for _,entry in ipairs(card.ingredients) do
   if type(entry)=="table" and type(entry[1])=="string" then
    for _=1,math.min(4,tonumber(entry[2]) or 1) do list[#list+1]=entry[1] end
   end
  end
  if predict(c,pot,rows,list)==row then return list end
 end
 list={}
 for id in (examples[row.id] or ""):gmatch("%S+") do list[#list+1]=id end
 if predict(c,pot,rows,list)==row then return list end
end
local function deficit(counts,needed)
 local miss={}
 for k,n in pairs(needed) do
  local m=n-(counts[k] or 0)
  if m>0 then miss[k]=m end
 end
 return miss
end
local function stat(v)
 return type(v)=="number" and string.format("%+.1f",v):gsub("%.0$","") or "?"
end
local function nutrition(r)
 return "Зд "..stat(r.health).."  Сыт "..stat(r.hunger).."  Раз "..stat(r.sanity)
end
local function suitable(row,who)
 local r=row.r
 if r.noprefab or row.id=="wetgoop" or row.id=="monsterlasagna" then return false end
 if type(r.hunger)~="number" or type(r.health)~="number" or type(r.sanity)~="number" then return false end
 local f=rawget(_G,"FOODTYPE") or {}
 local t=r.foodtype
 if t and (t==f.WOOD or t==f.ELEMENTAL or t==f.ROUGHAGE) then return false end
 if who=="wathgrithr" then return t~=nil and (t==f.MEAT or t==f.GOODIES) end
 if who=="wurt" then return t~=nil and (t==f.VEGGIE or t==f.GENERIC or t==f.GOODIES or t==f.SEEDS) end
 return true
end

-- Enumerate multisets. A stack is priced per unit, including changes in freshness
-- within the same prefab. Resume only while the user is viewing the suggestions.
local function search(c,pot,who,prices,prefix)
 local rows=recipes(c,pot)
 local result={best={},tested=0}
 local keys={}
 for id,v in pairs(prices) do if #v>0 then keys[#keys+1]=id end end
 table.sort(keys,function(a,b)
  if prices[a][1]==prices[b][1] then return a<b end
  return prices[a][1]<prices[b][1]
 end)
 result.limited=#keys>18
 result.thread=coroutine.create(function()
  local path=copy(prefix)
  local function evaluate(score)
   local row=predict(c,pot,rows,path)
   if row and suitable(row,who) then
    local prev=result.best[row.id]
    if not prev or score<prev.score then
     local fill={}
     for i=#prefix+1,4 do fill[#fill+1]=path[i] end
     result.best[row.id]={row=row,score=score,items=copy(path),fill=fill,pot=pot}
    end
   end
   result.tested=result.tested+1
   if result.tested%144==0 then coroutine.yield() end
  end
  local function visit(index,score)
   if #path==4 then return evaluate(score) end
   for i=index,math.min(18,#keys) do
    local n=keys[i]
    local start=#path
    local cost=score
    for j=1,math.min(4-start,#prices[n]) do
     cost=cost+prices[n][j]
     path[#path+1]=n
     visit(i+1,cost)
    end
    for j=#path,start+1,-1 do path[j]=nil end
   end
  end
  visit(1,0)
 end)
 return result
end

return function(A)
 local p,call=A.p,A.call
 local cfg=type(A.cfg.kitchen)=="table" and A.cfg.kitchen or {}
 A.cfg.kitchen=cfg
 cfg.favs=type(cfg.favs)=="table" and cfg.favs or {}
 local modes={"Скоро испортится","Здоровье","Сытость","Рассудок","Избранное"}
 local stats={[2]="health",[3]="hunger",[4]="sanity"}
 if not modes[cfg.mode] then cfg.mode=1 end
 local queue,batches,job,done={}, {}, nil, 0
 local idleUntil=0
 local expanded=false
 local function resetPage() if A.firstPage then A.firstPage() end end
 local rare={butter=true,royal_jelly=true,mandrake=true,dragonfruit=true,goatmilk=true,
  lightninggoathorn=true,refined_dust=true,batnose=true,tallbirdegg=true,trunk_summer=true,trunk_winter=true}
 local function name(id) return ru[id] or A.name(id) end
 local function tag(e,t) return call(e,"HasTag",t) end
 local function inv() return p.replica and p.replica.inventory end
 local function valid(e) return e and call(e,"IsValid")==true and not tag(e,"burning") and not tag(e,"burnt") end
 local function vessel(e) return e and e.replica and e.replica.container end
 local function open()
  local pots,stores={},{}
  for k,v in pairs(call(inv(),"GetOpenContainers") or {}) do
   local e=type(k)=="number" and v or k
   if valid(e) and call(vessel(e),"IsOpenedBy",p) then
    local id=e.prefab
    if id=="cookpot" or id=="portablecookpot" or id=="archive_cookpot" then
     pots[#pots+1]=e
    elseif id=="icebox" or id=="saltbox" then stores[#stores+1]=e end
   end
  end
  table.sort(pots,function(a,b) return (a.GUID or 0)<(b.GUID or 0) end)
  return pots,stores
 end
 local function contents(e)
  local t={}
  for slot=1,4 do
   local item=call(vessel(e),"GetItemInSlot",slot)
   if item then t[#t+1]=item.prefab end
  end
  return t
 end
 local function fresh(e)
  local v=call(e.components and e.components.perishable,"GetPercent")
  if type(v)=="number" and v>=0 and v<=1 then return v end
  local ii=e.replica and e.replica.inventoryitem
  local n=call(ii and ii.classified and ii.classified.perish,"value")
  if type(n)=="number" and n>=0 and n<=62 then return n/62 end
  if tag(e,"spoiled") then return .1 end
  if tag(e,"stale") then return .4 end
 end
 local function stock(c,all)
  local inventory=inv()
  local _,stores=open()
  local seen,rows={},{}
  local function read(source)
   if not source or call(source,"IsReadOnlyContainer") then return end
   for slot,e in pairs(call(source,"GetItems") or {}) do
    if type(slot)=="number" and valid(e) and not seen[e] and e.prefab then
     seen[e]=true
     local id=e.prefab
     local ii=e.replica and e.replica.inventoryitem
     if all or (c.ingredients[aliases[id] or id] and not A.protected(e)
         and not rare[id] and id~="spoiled_food" and not call(ii,"IsLockedInSlot")) then
      rows[#rows+1]={id=id,e=e,slot=slot,src=source,f=fresh(e),n=A.count(e)}
     end
    end
   end
  end
  read(inventory)
  read(call(inventory,"GetOverflowContainer"))
  if cfg.fridge==true or all then for _,e in ipairs(stores) do read(vessel(e)) end end
  table.sort(rows,function(a,b)
   if (a.f or 1)==(b.f or 1) then return (a.e.GUID or 0)<(b.e.GUID or 0) end
   return (a.f or 1)<(b.f or 1)
  end)
  local counts={}
  for _,v in ipairs(rows) do counts[v.id]=(counts[v.id] or 0)+v.n end
  return rows,counts
 end
 local function reserved()
  local all={}
  for i,t in ipairs(queue) do
   for n,id in ipairs(t.items) do
    if not job or i>1 or n>#job.sent then all[#all+1]=id end
   end
  end
  return tally(all)
 end
 local function describe(list,counts)
  local names={}
  for id,n in pairs(counts or tally(list)) do names[#names+1]=name(id)..(n>1 and " ×"..n or "") end
  table.sort(names)
  return table.concat(names,", ")
 end
 local function append(t,a,b,i,fn,f)
  t[#t+1]={text=a,value=b,icon=i,tap=fn,bar=f}
 end
 local function details(t,need,have)
  local keys={}
  for id in pairs(need) do keys[#keys+1]=id end
  table.sort(keys)
  for _,id in ipairs(keys) do
   local n=need[id]
   local qty=have[id] or 0
   append(t,name(id).." ×"..n,qty<n and "Нужно ещё "..(n-qty) or "Есть "..qty,id,nil,math.min(1,qty/n))
  end
 end
 local function unsupported()
  return {{text="Модуль рецептов недоступен"}}
 end
 local function panel(item,back,action,stockCounts)
  local t={}
  local id=item.row.id
  append(t,name(id),"Назад",id,back)
  append(t,nutrition(item.row.r),"Базовые")
  if action then append(t,"Добавить в очередь","Одна порция","cookpot",action) end
  append(t,"В избранном",cfg.favs[id] and "Да" or "Нет","cookbook",function() cfg.favs[id]=not cfg.favs[id] end)
  if item.fill then details(t,tally(item.fill),stockCounts)
  else append(t,"Нет проверенного состава") end
  if p.prefab=="wanda" or p.prefab=="wormwood" then append(t,"Еда не лечит героя") end
  if p.prefab=="warly" then append(t,"Учитывайте повторы блюд") end
  return t
 end
 local cache,selection={},{}
 local function suggestions(t,partial)
  local c=database()
  if not c then return unsupported() end
  local pots=open()
  local key=partial and "smart" or "kitchen"
  local pot=cfg.portable==true and "portablecookpot" or "cookpot"
  local prefix={}
  if partial then
   local focus
   for _,e in ipairs(pots) do
    local q=contents(e)
    if #q>0 and #q<4 then prefix=q;focus=e;pot=e.prefab;break end
   end
   if not focus then return {{text="Положите в казан",value="1–3 продукта"}} end
   append(t,"В казане "..#prefix.."/4","Чем дополнить")
  end
  local rows,counts=stock(c)
  local remaining=reserved()
  for id,n in pairs(remaining) do counts[id]=math.max(0,(counts[id] or 0)-n) end
  local prices,hash={},{}
  for _,v in ipairs(rows) do
   local id=v.id
   local take=math.min(remaining[id] or 0,v.n)
   remaining[id]=(remaining[id] or 0)-take
   local a=prices[id] or {}
   prices[id]=a
   for _=1,math.min(4-#a,v.n-take) do
    local score=math.floor((v.f or 1)*20)
    a[#a+1]=score
    hash[#hash+1]=id.."="..score
   end
  end
  table.sort(hash)
  local sig=pot.."/"..signature(prefix).."/"..table.concat(hash,";")
  local s=cache[key]
  if not s or s.sig~=sig then
   s=search(c,pot,p.prefab,prices,prefix)
   s.sig=sig
   cache[key]=s
   selection[key]=nil
  end
  if s.thread then
   local ok=coroutine.resume(s.thread)
   if not ok then cache[key]=nil;return {{text="Ошибка поиска рецептов"}} end
   if coroutine.status(s.thread)=="dead" then s.thread=nil end
  end
  local chosen=selection[key]
  if chosen then
   local function add()
    if A.by.kitchen.enabled then return A.note("Остановите кухню перед правкой") end
    if #queue>=12 then return A.note("В очереди уже 12 порций") end
    if next(deficit(counts,tally(chosen.items))) then return A.note("Запасы изменились") end
    queue[#queue+1]=chosen
    selection[key]=nil;resetPage()
    A.note("В очереди "..#queue.." • "..name(chosen.row.id))
   end
   return panel(chosen,function() selection[key]=nil;resetPage() end,not partial and add or nil,counts)
  end
  append(t,"Подбор",modes[cfg.mode],"cookbook",function() cfg.mode=cfg.mode%#modes+1 end)
  append(t,s.thread and "Продолжаю подбор" or "Проверено сочетаний",s.tested..(s.limited and " • 18 видов" or ""))
  local out={}
  for id,item in pairs(s.best) do
   if cfg.mode~=5 or cfg.favs[id] then out[#out+1]=item end
  end
  table.sort(out,function(a,b)
   local statkey=stats[cfg.mode]
   if statkey and a.row.r[statkey]~=b.row.r[statkey] then return a.row.r[statkey]>b.row.r[statkey] end
   if a.score~=b.score then return a.score<b.score end
   return a.row.id<b.row.id
  end)
  for _,item in ipairs(out) do
   local chosenRow=item
   local label=stats[cfg.mode] and stat(item.row.r[stats[cfg.mode]]) or "Состав"
   append(t,name(item.row.id),label,item.row.id,function() selection[key]=chosenRow;resetPage() end)
  end
  if not s.thread and #out==0 then append(t,"Нет подходящих блюд") end
  if not partial then append(t,"Редкие и закреплённые","Исключены") end
  return t
 end

 local function potName(id)
  return id=="portablecookpot" and "Переносной" or "Обычный"
 end
 local function kitchenRows(m)
  local t={}
  if #queue==0 then expanded=false end
  if not m.enabled and selection.kitchen then return suggestions(t,false) end
  if not m.enabled and not expanded then
   append(t,"Тип казана",potName(cfg.portable and "portablecookpot" or "cookpot"),"portablecookpot_item",
    function() cfg.portable=not cfg.portable end)
   append(t,"Открытые холодильники",cfg.fridge and "Использовать" or "Исключены","icebox",
    function() cfg.fridge=not cfg.fridge end)
  end
  if #queue>0 then
   local toggle
   if not m.enabled then toggle=function() expanded=not expanded;resetPage() end end
   append(t,"В очереди • "..#queue,not m.enabled and (expanded and "К выбору" or "Расход") or "Готовка","cookpot",toggle)
   if not m.enabled and not expanded then return suggestions(t,false) end
   local _,counts=stock(database() or {ingredients={}})
   for i,item in ipairs(queue) do
    local entry=item
    local remove
    if not m.enabled then
     remove=function()
      for n,x in ipairs(queue) do
       if entry==x then table.remove(queue,n);selection.kitchen=nil;return end
      end
     end
    end
    append(t,i..". "..name(item.row.id),remove and "Убрать" or potName(item.pot),item.row.id,remove)
   end
   append(t,"Понадобится для очереди")
   details(t,reserved(),counts)
  end
  if m.enabled or expanded then return t end
  return suggestions(t,false)
 end
 local function writable(e)
  local box=vessel(e)
  return valid(e) and (call(p,"GetDistanceSqToInst",e) or math.huge)<=36
   and not tag(e,"donecooking") and not tag(e,"INLIMBO")
   and not call(e.components and e.components.container,"IsOpenedByOthers",p)
   and call(box,"IsOpenedBy",p) and call(box,"GetNumSlots")==4
   and call(box,"AcceptsStacks")==false and not call(box,"IsReadOnlyContainer")
   and box.GetItemInSlot and call(box,"IsBusy")==false
 end
 local function pulse()
  local item=queue[1]
  if not item then
   if done>0 then return "завершён","Запущено порций "..done,1 end
   return "ошибка","Добавьте блюда в очередь"
  end
  local c=database()
  if not c then return "ошибка","Нет данных о рецептах" end
  if item.pot=="portablecookpot" and p.prefab~="warly" then return "ошибка","Для переносного казана нужен Варли" end
  local part=done/(done+#queue)
  local function waiting(reason)
   if A.now>(job and job.expiry or idleUntil) then return "ошибка","Истекло ожидание • "..reason end
   return "ожидает",reason,part
  end
  if tag(p,"attack") or call(p.replica and p.replica.rider,"IsRiding") then return waiting("Спешьтесь и выйдите из боя") end
  if not job then
   local pots=open()
   for _,e in ipairs(pots) do
    if e.prefab==item.pot and writable(e) and call(vessel(e),"IsEmpty")==true then
     job={e=e,sent={},expiry=A.now+45}
     break
    end
   end
   if not job then return waiting("Откройте пустой казан • "..potName(item.pot)) end
  end
  local pot=job.e
  local box=vessel(pot)
  if not valid(pot) or not box then return "ошибка","Казан недоступен" end
  if job.cooking then
   if tag(pot,"donecooking") or (call(box,"CanBeOpened")==false and call(box,"IsOpenedBy",p)==false) then
    local n,oldest=0,nil
    for e,b in pairs(batches) do
     n=n+1
     if not oldest or b.at<batches[oldest].at then oldest=e end
    end
    if n>=12 and oldest then batches[oldest]=nil end
    batches[pot]={id=item.row.id,at=A.now}
    table.remove(queue,1)
    job=nil
    done=done+1
    idleUntil=A.now+60
    if #queue==0 then return "завершён","Запущено порций "..done,1 end
    return "работает","Готовится • "..name(item.row.id),done/(done+#queue)
   end
   return waiting("Жду запуска • проверьте казан")
  end
  if not writable(pot) then return waiting("Проверьте доступ к казану") end
  if call(inv() and inv().classified,"IsBusy") then return waiting("Инвентарь занят") end
  A.claim(.8)
  local list=contents(pot)
  local before=signature(list)
  if job.pending then
   local q=job.pending
   local source=call(q.src,"GetItemInSlot",q.slot)
   local count=source and A.count(source) or 0
   if before==signature(job.sent) and count==q.n-1 and (not source or source.prefab==q.id) then
    job.pending=nil
    job.expiry=A.now+35
   elseif before~=q.before and before~=signature(job.sent) then
    return "ошибка","Состав казана изменился"
   else return waiting("Перенос не подтверждён") end
  end
  if before~=signature(job.sent) then return "ошибка","Проверьте содержимое казана" end
  for _,id in ipairs(item.items) do
   if A.protected(id) then return "ошибка","Под защитой • "..name(id) end
  end
  local hit=predict(c,pot.prefab,recipes(c,pot.prefab),item.items)
  if not hit or hit.id~=item.row.id or not suitable(hit,p.prefab) then return "ошибка","Рецепт изменился" end
  local widget=call(box,"GetWidget")
  local b=widget and widget.buttoninfo
  if not b or type(b.fn)~="function" then return "ошибка","Нет кнопки готовки" end
  if #list==4 then
   local actual=predict(c,pot.prefab,recipes(c,pot.prefab),list)
   if not actual or actual.id~=hit.id then return "ошибка","Неверный результат" end
   if b.validfn and not b.validfn(pot) then return waiting("Нет разрешения на готовку") end
   A.claim(1)
   job.cooking=true
   job.expiry=A.now+10
   b.fn(pot,p)
   return "работает","Запускаю • "..name(hit.id),part
  end
  local rows,counts=stock(c)
  local missing=deficit(counts,reserved())
  local id=next(missing)
  if id then return waiting("Не хватает • "..name(id)) end
  local want=item.items[#list+1]
  for _,r in ipairs(rows) do
   if r.id==want and not call(r.src,"IsBusy") and call(r.src,"GetItemInSlot",r.slot)==r.e then
    if type(r.src.MoveItemFromCountOfSlot)~="function" then return "ошибка","Нет поштучного переноса" end
    local ok=false
    for i=1,4 do
     if not call(box,"GetItemInSlot",i) and call(box,"CanTakeItemInSlot",r.e,i) then ok=true;break end
    end
    if not ok then return "ошибка","Казан не принимает продукт" end
    A.claim(1)
    job.sent[#list+1]=want
    job.pending={src=r.src,slot=r.slot,n=r.n,id=r.id,before=before}
    job.expiry=A.now+8
    if r.src:MoveItemFromCountOfSlot(r.slot,pot,1)==false then return "ошибка","Перенос отклонён" end
    return "работает",name(hit.id).." • "..(#list+1).."/4",(done+#list/5)/(done+#queue)
   end
  end
  return waiting("Жду • "..name(want))
 end
 A.add{id="kitchen",title="Очередь блюд",icon="meatballs",group="Кухня",priority=75,interval=.5,
  desc="Выберите блюдо, откройте пустой казан и нажмите «Запуск».",
  rows=kitchenRows,tick=pulse,start=function()
   done=0
   idleUntil=A.now+60
   selection.kitchen=nil
  end,stop=function()
   if job and #job.sent>0 then
    table.remove(queue,1)
    A.note("Проверьте казан. Порция снята с очереди.")
   end
   job=nil
  end}
 A.add{id="smartpot",title="Чем дополнить",icon="perogies",group="Кухня",
  desc="Коснитесь блюда, чтобы увидеть, что добавить.",
  rows=function() return suggestions({},true) end}

 local function cookRows(live)
  local c=database()
  if not c then return unsupported() end
  local t={}
  for e,b in pairs(batches) do
   if type(b)=="table" then
    if not valid(e) or A.now-b.at>300 or (not tag(e,"donecooking") and call(vessel(e),"CanBeOpened")==true) then
     batches[e]=nil
    else
     local ready=tag(e,"donecooking")
     if live and ready and not b.notified then A.note("Пора забрать • "..name(b.id));b.notified=true end
     append(t,name(b.id),ready and "Готово" or "Прошло "..math.floor(A.now-b.at).." с",b.id,nil,ready and 1 or nil)
    end
   end
  end
  local pots=open()
  for i,e in ipairs(pots) do
   local list=contents(e)
   local row,why=predict(c,e.prefab,recipes(c,e.prefab),list)
   append(t,i..". "..(row and name(row.id) or why or "Загрузка"),#list.."/4",row and row.id or "cookpot",nil,#list/4)
   if row then append(t,nutrition(row.r),"Базовые") end
   if #list>0 then append(t,describe(list)) end
  end
  if #t==0 then append(t,"Откройте казан") end
  return t
 end
 A.add{id="cook",title="У казана",icon="cookpot",group="Кухня",passive=true,interval=1,
  desc="Прогноз и напоминания для своей очереди.",
  rows=function() return cookRows(false) end,tick=function()
   local first=cookRows(true)[1]
   return first.value and "работает" or "ожидает",first.text.." "..(first.value or ""),first.bar
  end}

 local guidePick
 local spice={
  {"spice_garlic","garlic","Чесночный порошок"},{"spice_chili","pepper","Порошок чили"},
  {"spice_sugar","honey","Медовые кристаллы"},{"spice_salt","saltrock","Соль"}
 }
 local function guide()
  local c=database()
  if not c then return unsupported() end
  local _,counts=stock(c,true)
  local pot=cfg.standardBook and "cookpot" or "portablecookpot"
  local rows=recipes(c,pot)
  if guidePick then
   local panelRows=panel(guidePick,function() guidePick=nil;resetPage() end,nil,counts)
   if not suitable(guidePick.row,p.prefab) then append(panelRows,"Проверьте диету героя") end
   return panelRows
  end
  local t={}
  append(t,"Справочник",potName(pot),"portablecookpot_item",function() cfg.standardBook=not cfg.standardBook end)
  append(t,"Показывать",cfg.bookFav and "Избранное" or "Все блюда","cookbook",function() cfg.bookFav=not cfg.bookFav end)
  if not cfg.standardBook and not cfg.bookFav then
   for _,s in ipairs(spice) do
    append(t,s[3],name(s[2]).." "..(counts[s[2]] or 0).."/3",s[1])
   end
  end
  local ranked=copy(rows)
  table.sort(rows,function(a,b)
   local reg=c.recipes.cookpot or {}
   if (not reg[a.id])~=(not reg[b.id]) then return not reg[a.id] end
   return name(a.id)<name(b.id)
  end)
  for _,row in ipairs(rows) do
   if not cfg.bookFav or cfg.favs[row.id] then
    local entry=row
    append(t,name(row.id),not (c.recipes.cookpot or {})[row.id] and "Варли" or "Открыть",row.id,function()
     guidePick={row=entry,fill=example(c,pot,ranked,entry)};resetPage()
    end)
   end
  end
  if #t==2 then append(t,"Нет блюд в этой подборке") end
  return t
 end
 A.add{id="book",title="Книга Варли",icon="cookbook",group="Кухня",
  desc="Включая холодильники и закреплённые продукты.",rows=guide}

 local thresholds={.15,.25,.4,.5}
 if not thresholds[cfg.warn] then cfg.warn=2 end
 local function percent(v) return v and math.floor(v*100+.5).."%" or "Нет данных" end
 local function pantry()
  local c=database() or {ingredients={},recipes={}}
  local t={}
  local threshold=thresholds[cfg.warn]
  append(t,"Порог свежести",percent(threshold),"berries",function() cfg.warn=cfg.warn%#thresholds+1 end)
  local first
  local raw=stock(c,true)
  for _,v in ipairs(raw) do
   local comp=v.e.components and v.e.components.edible
   local recipe=(c.recipes.cookpot or {})[v.id] or (c.recipes.portablecookpot or {})[v.id]
   if comp or recipe or c.ingredients[aliases[v.id] or v.id] then
    if v.f and v.f<=threshold and not first then first=v end
    append(t,name(v.id).." ×"..v.n,percent(v.f),v.id,nil,v.f)
    local actual={health=call(comp,"GetHealth",p),hunger=call(comp,"GetHunger",p),sanity=call(comp,"GetSanity",p)}
    if actual.health and actual.hunger and actual.sanity then append(t,nutrition(actual),"Для героя")
    elseif recipe then append(t,nutrition(recipe),"Базовые") end
   end
  end
  if #t==1 then append(t,"Нет доступных продуктов") end
  return t,first
 end
 local lastWarn=0
 A.add{id="food",title="Срок годности",icon="berries",group="Кухня",passive=true,interval=4,
  desc="Сначала самые старые. Свежесть приблизительна.",
  rows=function() local t=pantry();return t end,
  tick=function()
   local _,v=pantry()
   if not v then return "готов","Нет известных рисков" end
   local msg=name(v.id).." • свежесть "..percent(v.f)
   if A.now>=lastWarn then A.note(msg);lastWarn=A.now+90 end
   return "работает",msg,v.f
  end}
end

end)()
F.farm=(function()
-- NOCTURNE / огород. Разделяем чтение мира, план и единственный подтверждаемый шаг.
local seasons={autumn='осень',winter='зима',spring='весна',summer='лето'}
local later={autumn='winter',winter='spring',spring='summer',summer='autumn'}
local phases={'семя','росток','малое','среднее','спелое','гигант','гниль','гниль'}
local names={potato='Картофель',tomato='Томат',garlic='Чеснок',pepper='Перец',onion='Лук',
 dragonfruit='Питайя',asparagus='Спаржа',watermelon='Арбуз',carrot='Морковь',pumpkin='Тыква',
 corn='Кукуруза',eggplant='Баклажан',pomegranate='Гранат',durian='Дуриан',seeds='Случайные'}
local function name(n) return names[n] or 'Другой сорт' end
local function dist(x,z,q) return (q.x-x)^2+(q.z-z)^2 end
local function coords(e) local x,_,z=e.Transform:GetWorldPosition();return x,z end
local function ask(e,k,...)
 if e and type(e[k])=='function' then return e[k](e,...) end
end
local function tag(e,k) return ask(e,'HasTag',k) end
local function valid(e) return ask(e,'IsValid') and not tag(e,'INLIMBO') end
local function sorted(t)
 local a={};for k in pairs(t) do a[#a+1]=k end;table.sort(a);return a
end
local function vector(d)
 if not d or not d.nutrient_consumption or not d.nutrient_restoration then return end
 local c,r=d.nutrient_consumption,d.nutrient_restoration
 local sum,count,v=0,0,{}
 for i=1,3 do sum=sum+(c[i] or 0);if r[i] then count=count+1 end end
 for i=1,3 do v[i]=(r[i] and sum/count or 0)-(c[i] or 0) end
 return v
end
local function fits(d,st)
 if not d or not d.good_seasons or not d.good_seasons[st.season] then return false,'Вне сезона' end
 if d.good_seasons[later[st.season]] then return true,'Подходит и дальше' end
 local left,day=tonumber(st.remainingdaysinseason),TUNING and TUNING.TOTAL_DAY_TIME
 local a,b,c=tonumber(st.daysegs),tonumber(st.dusksegs),tonumber(st.nightsegs)
 if not (a and b and c and a+b>0 and left and day and day>0 and d.grow_time) then return true,'Срок неизвестен' end
 local seconds=0
 for _,stage in ipairs({'seed','sprout','small','med'}) do
  local t=d.grow_time[stage];if type(t)~='table' or not tonumber(t[2]) then return true,'Срок неизвестен' end
  seconds=seconds+t[2]
 end
 local days=seconds*.5/day*(a+b+c)/(a+b)
 return days<=left-(tonumber(st.time) or 0),string.format('Рост до ~%.1f д.',days)
end
local shapes={'3×3','Кольцо','3–4–3','2×2','Крест','Своя сетка'}
local function marked(mask,i) return math.floor(mask/(2^(i-1)))%2==1 end
local function grid(t,shape,mask)
 local spacing=math.max(1.25,TUNING and TUNING.FARM_TILL_SPACING or 1.25)+.025
 local out={}
 for j=-1,1 do
  local len=shape==3 and j==0 and 4 or 3
  for i=1,len do
   local h=i-(len+1)/2
   if shape==1 or shape==3 or (shape==6 and marked(mask,5+h+3*j)) or (shape==2 and (j~=0 or h~=0))
    or (shape==4 and j~=0 and h~=0) or (shape==5 and j*h==0) then
    out[#out+1]={x=t.x+h*(shape==4 and .95 or spacing),z=t.z+j*spacing*(shape==3 and .8660254 or 1)}
   end
  end
 end
 return out
end

return function(A)
 local ok,db=pcall(require,'prefabs/farm_plant_defs')
 local defs=ok and type(db)=='table' and db.PLANT_DEFS or {}
 local p,w=A.p,A.world
 local function clean(v)
  v=type(v)=='table' and v or {}
  local function num(k,min,max,base)
   local x=v[k];return type(x)=='number' and x>=min and x<=max and math.floor(x) or base
  end
  return {shape=num('shape',1,#shapes,1),mask=num('mask',0,511,495),mode=num('mode',1,6,1),scope=num('scope',1,3,1),
   reserve=num('reserve',0,3,1),cultivar=v.cultivar~='seeds' and names[v.cultivar] and v.cultivar or 'carrot'}
 end
 local c=clean(A.cfg.garden);A.cfg.garden=c
 local presets={}
 if type(A.cfg.gardenPresets)=='table' then
  for i=1,3 do
   local x=A.cfg.gardenPresets[tostring(i)]
   if type(x)=='table' then presets[tostring(i)]=clean(x) end
  end
 end
 A.cfg.gardenPresets=presets
 local slot=1
 local function stock()
  local s,first,seen={},{},{}
  local function add(e)
   if seen[e] or not ask(e,'IsValid') then return end
   seen[e]=true
   local n=e.prefab=='seeds' and 'seeds' or (e.prefab or ''):match('^(.+)_seeds$')
   if names[n] and not A.protected(e) then s[n]=(s[n] or 0)+A.count(e);first[n]=first[n] or e end
  end
  for _,e in pairs(A.items()) do add(e) end
  local bag=A.call(p.replica and p.replica.inventory,'GetOverflowContainer')
  for _,e in pairs(A.call(bag,'GetItems') or {}) do add(e) end
  return s,first
 end
 local function tiles(scope)
  local map=w.Map;local x,z=coords(p)
  local rx,rz=A.call(map,'GetTileCoordsAtPoint',x,0,z)
  local out,index={},{}
  if not (rx and rz and WORLD_TILES and WORLD_TILES.FARMING_SOIL) then return out end
  for i=rx-1,rx+1 do for j=rz-1,rz+1 do
   local cx,_,cz=A.call(map,'GetTileCenterPoint',i,j)
   if cx and cz and (cx-x)^2+(cz-z)^2<=36 and
     A.call(map,'GetTileAtPoint',cx,0,cz)==WORLD_TILES.FARMING_SOIL then
    local id=i..','..j
    out[#out+1]={i=i,j=j,id=id,x=cx,z=cz,plants={},holes={},weeds=0}
   end
  end end
  table.sort(out,function(u,v)
   local a,b=dist(x,z,u),dist(x,z,v);return a<b or a==b and u.id<v.id
  end)
  while #out>scope do table.remove(out) end
  for _,t in ipairs(out) do index[t.id]=t end
  if #out==0 then return out end
  for _,e in pairs(A.find(9)) do
   if valid(e) and (tag(e,'soil') or tag(e,'farm_plant') or tag(e,'farm_plant_killjoy')) then
    local ex,ez=coords(e)
    local i,j=map:GetTileCoordsAtPoint(ex,0,ez)
    local t=index[i..','..j]
    if t then
     local q={x=ex,z=ez,e=e,tile=t.id}
     if tag(e,'farm_plant_killjoy') then t.weeds=t.weeds+1
     elseif tag(e,'farm_plant') then
      q.n=(e.prefab or ''):match('^farm_plant_(.+)$')
      q.stage=tonumber((A.call(e,'GetResearchStage')))
      q.ripe=q.stage==5 or (not q.stage and tag(e,'readyforharvest'))
      q.tend=tag(e,'tendable_farmplant') and not q.ripe and (not q.stage or q.stage<5)
      t.plants[#t.plants+1]=q
     elseif not tag(e,'NOCLICK') and not tag(e,'NOBLOCK') then t.holes[#t.holes+1]=q end
    end
   end
  end
  return out
 end
 local function signature(t,skip)
  local keys={t.weeds..'!'}
  for _,list in ipairs({t.holes,t.plants}) do for _,q in ipairs(list) do
   if not skip or dist(skip.x,skip.z,q)>.09 then keys[#keys+1]=tostring(q.e.GUID)..'/'..tostring(q.e.prefab) end
  end end
  table.sort(keys);return table.concat(keys,';')
 end
 local function balanced(a,b)
  local x,y=vector(defs[a]),vector(defs[b])
  if not x or not y then return false end
  for i=1,3 do if math.abs(x[i]+y[i])>.001 then return false end end
  return true
 end
 local function prefer(a,b)
  local spices={garlic=true,onion=true,pepper=true}
  return p.prefab=='warly' and ((spices[a] and 1 or 0)+(spices[b] and 1 or 0))*100 or 0
 end
 local function pair(seed,st)
  local best,score
  local keys=sorted(seed)
  for i,a in ipairs(keys) do
   if seed[a]>=4 and fits(defs[a],st) then
    for j=i+1,#keys do
     local b=keys[j]
     if seed[b]>=4 and fits(defs[b],st) and balanced(a,b) then
      local s=prefer(a,b)+math.min(seed[a],seed[b])
      if not score or s>score then best={a,b};score=s end
     end
    end
   end
  end
  return best
 end
 -- Оставляем свободным центр. Проверяем семейные расстояния на фактических лунках.
 local function ring(t,ab)
  local cells={}
  for _,q in ipairs(t.holes) do
   local i,j=math.floor((q.x-t.x)/1.275+.5),math.floor((q.z-t.z)/1.275+.5)
   local k=5+i+j*3
   if math.abs(i)>1 or math.abs(j)>1 or cells[k] or
    dist(t.x+i*1.275,t.z+j*1.275,q)>.16 then return end
   cells[k]=q
  end
  local order={1,2,3,6,9,8,7,4}
  for _,k in ipairs(order) do if not cells[k] then return end end
  for offset=0,3 do
   local list,good={},true
   for i=1,8 do list[i]=cells[order[(i-1+offset)%8+1]] end
   for i,q in ipairs(list) do
    local h=i<=4 and 1 or 2
    local d=defs[ab[h]]
    local r=d.family_check_dist or (TUNING and TUNING.FARM_PLANT_SAME_FAMILY_RADIUS) or 4
    local count=0
    for j=h*4-3,h*4 do if dist(q.x,q.z,list[j])<=r*r then count=count+1 end end
    if count<(d.family_min_count or (TUNING and TUNING.FARM_PLANT_SAME_FAMILY_MIN) or 4) then good=false end
   end
   if good then return list end
  end
 end
 -- Два соседних квадрата, три сквозных ряда одной культуры.
 -- Бюджет на пару грядок проверяется до первого действия.
 local function triples(a,b,seed,st)
  if #a.holes~=9 or #b.holes~=9 or #a.plants+#b.plants+a.weeds+b.weeds>0 then return end
  if math.abs(a.i-b.i)+math.abs(a.j-b.j)~=1 then return end
  local lanes={{},{},{}}
  for _,t in ipairs({a,b}) do
   local seen={}
   for _,q in ipairs(t.holes) do
    local i,j=math.floor((q.x-t.x)/1.275+.5),math.floor((q.z-t.z)/1.275+.5)
    local k=5+i+j*3
    if math.abs(i)>1 or math.abs(j)>1 or seen[k] or dist(t.x+i*1.275,t.z+j*1.275,q)>.16 then return end
    seen[k]=true
    local lane=lanes[2+(a.i==b.i and i or j)]
    lane[#lane+1]=q
   end
  end
  local eligible={}
  for _,n in ipairs(sorted(seed)) do
   if seed[n]>=6 and fits(defs[n],st) and vector(defs[n]) then eligible[#eligible+1]=n end
  end
  local function enough(lane,n)
   local d=defs[n]
   local r=d.family_check_dist or (TUNING and TUNING.FARM_PLANT_SAME_FAMILY_RADIUS) or 4
   for _,q in ipairs(lane) do
    local count=0
    for _,v in ipairs(lane) do if dist(q.x,q.z,v)<=r*r+.0001 then count=count+1 end end
    if count<(d.family_min_count or (TUNING and TUNING.FARM_PLANT_SAME_FAMILY_MIN) or 4) then return false end
   end
   return true
  end
  for i,x in ipairs(eligible) do
   for j=i+1,#eligible do
    for k=j+1,#eligible do
     local y,z=eligible[j],eligible[k]
     local u,v,h=vector(defs[x]),vector(defs[y]),vector(defs[z])
     local good=true
     for l=1,3 do if math.abs(u[l]+v[l]+h[l])>.001 then good=false end end
     if good and enough(lanes[1],x) and enough(lanes[2],y) and enough(lanes[3],z) then
      local map={}
      for l,n in ipairs({x,y,z}) do for _,q in ipairs(lanes[l]) do map[q]=n end end
      return map
     end
    end
   end
  end
 end
 local modes={'Гиганты 4+4','Один сорт','Обычные семена','Уход','Сбор спелых','Дуэт 3+3+3'}
 local sizes={1,2,4}
 local function build(till)
  local list=tiles(sizes[c.scope])
  if not list[1] then return nil,'Встаньте на грядку' end
  local seed=stock()
  for k,v in pairs(seed) do seed[k]=math.max(0,v-c.reserve) end
  local plan={jobs={},used={},stamps={},season=w.state.season,index=1,at=A.now,plots={},till=till}
  local function add(q,t,n)
   q.id=t.id;q.seed=n
   plan.jobs[#plan.jobs+1]=q
   if n then seed[n]=seed[n]-1;plan.used[n]=(plan.used[n] or 0)+1 end
  end
  local why='Нет подходящих целей'
  if not till and c.mode==6 then
   for i,a in ipairs(list) do
    for j=i+1,#list do
     local b=list[j]
     if not plan.stamps[a.id] and not plan.stamps[b.id] then
      local map=triples(a,b,seed,w.state)
      if map then
       for _,t in ipairs({a,b}) do
        for _,q in ipairs(t.holes) do add(q,t,map[q]) end
        plan.stamps[t.id]=signature(t);plan.plots[#plan.plots+1]=t
       end
      end
     end
    end
   end
   if #plan.jobs==0 then return nil,'Нужны две грядки и три сорта по 6' end
   return plan
  end
  for _,t in ipairs(list) do
   local before=#plan.jobs
   if till then
    local count=#t.holes+#t.plants
    if t.weeds==0 then for _,q in ipairs(grid(t,c.shape,c.mask)) do
     if count<10 and A.call(w.Map,'GetTileAtPoint',q.x,0,q.z)==WORLD_TILES.FARMING_SOIL
       and A.call(w.Map,'CanTillSoilAtPoint',q.x,0,q.z) then
      add(q,t);count=count+1
     end
    end end
    why='Нет места для вспашки'
   elseif c.mode>=4 then
    for _,q in ipairs(t.plants) do
     if c.mode==4 and q.tend or c.mode==5 and q.ripe and names[q.n] then add(q,t) end
    end
   elseif t.weeds>0 then why='Уберите сорняки'
   elseif c.mode==1 then
    local ab=pair(seed,w.state)
    local holes=ab and #t.plants==0 and ring(t,ab)
    if holes then for i,q in ipairs(holes) do add(q,t,ab[i<=4 and 1 or 2]) end
    else why=ab and 'Нужно пустое кольцо 3×3' or 'Нет сезонной пары 4+4' end
   else
    local n=c.mode==2 and c.cultivar or 'seeds'
    local allow=true
    for _,q in ipairs(t.plants) do if q.n~=n then allow=false end end
    if not allow then why='Здесь уже другой сорт'
    elseif (seed[n] or 0)<=0 then why='Семян сверх запаса нет'
    else
     table.sort(t.holes,function(a,b) return a.z<b.z or a.z==b.z and a.x<b.x end)
     for i,q in ipairs(t.holes) do
      if seed[n]>0 and i+#t.plants<=9 then add(q,t,n) end
     end
    end
   end
   if #plan.jobs>before then
    plan.stamps[t.id]=signature(t);plan.plots[#plan.plots+1]=t
   end
  end
  if #plan.jobs==0 then return nil,why end
  return plan
 end
 local function send(pc,q,plan,m)
  if not pc or not ACTIONS then return false end
  local inv=p.replica.inventory
  if plan.till then
   local h=EQUIPSLOTS and A.call(inv,'GetEquippedItem',EQUIPSLOTS.HANDS)
   if not h or not (tag(h,'farmtiller') or h.prefab=='farm_hoe' or h.prefab=='golden_farm_hoe') then return false,'Возьмите мотыгу' end
   if A.protected(h) then return false,'Мотыга защищена' end
   if not Vector3 or not A.call(w.Map,'CanTillSoilAtPoint',q.x,0,q.z) then return false,'Точка занята' end
   local _,act=A.call(pc,'GetGroundUseAction',Vector3(q.x,0,q.z))
   if not act or not ACTIONS.TILL or act.action~=ACTIONS.TILL or not pc.DoAction then return false end
   if not pc.ismastersim then
    local rpc=RPC and RPC.ControllerAltActionButtonPoint
    if not rpc or not SendRPCToServer or (act.pos and act.pos.walkable_platform) then return false end
    local function perform()
     if m.enabled and not m.paused and not A.paused and m.plan==plan and plan.jobs[plan.index]==q
       and ThePlayer==p and not tag(p,'playerghost') and not pc.directwalking and not pc.dragwalking
       and A.call(inv,'GetEquippedItem',EQUIPSLOTS.HANDS)==h and not A.protected(h)
       and A.call(w.Map,'CanTillSoilAtPoint',q.x,0,q.z) then
      SendRPCToServer(rpc,act.action.code,q.x,q.z,true,nil,nil,act.action.mod_name,nil,false)
     end
    end
    if not pc.locomotor then
     if act.action.pre_action_cb then act.action.pre_action_cb(act) end
     perform();return true
    end
    if not A.call(pc,'CanLocomote') then return false end
    act.preview_cb=perform
   end
   return pc:DoAction(act)~=false
  end
  local e=q.e
  if not valid(e) or tag(e,'NOCLICK') then return false,'Цель изменилась' end
  if q.seed then
   local seed,first=stock()
   local item=first[q.seed]
   if not item or (seed[q.seed] or 0)<=c.reserve then return false,'Проверьте запас семян' end
   if not tag(e,'soil') or tag(e,'NOBLOCK') or not A.call(item.replica and item.replica.inventoryitem,'IsGrandOwner',p) then return false end
   local action=ACTIONS.PLANTSOIL
   if not action then return false end
   local function match(a) return a and a.action==action and a.target==e end
   local act=A.call(pc,'GetItemUseAction',item,e)
   if not match(act) then
    for _,right in ipairs({true,false}) do
     for _,a in ipairs(A.call(p.components.playeractionpicker,'GetUseItemActions',e,item,right) or {}) do
      if match(a) then act=a;break end
     end
     if match(act) then break end
    end
   end
   if not match(act) then return false,'Нет действия посадки' end
   if pc.ismastersim then
    local host=p.components.inventory
    if host and host.ControllerUseItemOnSceneFromInvTile then
     return host:ControllerUseItemOnSceneFromInvTile(item,e,action.code,action.mod_name)~=false
    end
    return pc.DoAction and pc:DoAction(act)~=false
   end
   if RPC and RPC.ControllerUseItemOnSceneFromInvTile and SendRPCToServer then
    SendRPCToServer(RPC.ControllerUseItemOnSceneFromInvTile,action.code,item,e,action.mod_name);return true
   end
   return false
  end
  local a=A.call(pc,'GetActionButtonAction',e)
  if not a or a.target~=e or not a.action then return false end
  if c.mode==4 then
   if not tag(e,'tendable_farmplant') or a.action~=ACTIONS.INTERACT_WITH then return false,'Уход уже не нужен' end
  else
   local n=A.call(inv,'GetNumSlots')
   local free=0
   if n and inv.GetItemInSlot then for i=1,n do if not inv:GetItemInSlot(i) then free=free+1 end end end
   if free<2 then return false,'Нужно две ячейки' end
   if a.action~=ACTIONS.PICK and a.action~=ACTIONS.HARVEST then return false end
   local stage=A.call(e,'GetResearchStage')
   if (stage and stage~=5) or (not stage and not tag(e,'readyforharvest')) then return false end
  end
  if pc.ismastersim then
   return pc.locomotor and pc.locomotor.PushAction and pc.locomotor:PushAction(a,true)~=false
  end
  if not pc.RemoteActionButton then return false end
  if not pc.locomotor then
   if a.action.pre_action_cb then a.action.pre_action_cb(a) end
   return pc:RemoteActionButton(a,true)~=false
  end
  if A.call(pc,'CanLocomote') and pc.locomotor.PreviewAction then
   a.preview_cb=function()
    if ThePlayer==p and m.enabled and not A.paused and not m.paused and m.plan==plan and plan.jobs[plan.index]==q
     and valid(e) and not pc.directwalking and not pc.dragwalking and not tag(p,'playerghost') then pc:RemoteActionButton(a,true) end
   end
   return pc.locomotor:PreviewAction(a,true)~=false
  end
 end
 local function confirmed(plan,q,t)
  if plan.till then
   for _,h in ipairs(t.holes) do if dist(q.x,q.z,h)<.09 then return true end end
  elseif q.seed then
   for _,v in ipairs(t.plants) do
    if dist(q.x,q.z,v)<.09 and (v.n==q.seed or q.seed=='seeds') then return true end
   end
  elseif c.mode==4 then return valid(q.e) and not tag(q.e,'tendable_farmplant')
  else return not valid(q.e) end
 end
 local function tick(m)
  local pl=m.plan
  if not pl then return 'ошибка','Нажмите «Рассчитать»' end
  if w.state.season~=pl.season then return 'ошибка','Сезон сменился' end
  local q=pl.jobs[pl.index]
  local progress=(pl.index-1)/#pl.jobs
  local x,z=coords(p)
  if dist(x,z,q)>36 then
   if A.now-pl.at>45 then return 'ошибка','План истёк' end
   return 'ожидает','Подойдите к грядке',progress
  end
  local tile
  for _,t in ipairs(tiles(9)) do
   if t.id==q.id then tile=t
   elseif pl.stamps[t.id] and signature(t)~=pl.stamps[t.id] then return 'ошибка','Грядка изменилась' end
  end
  if not tile then return 'ошибка','Грядка недоступна' end
  if pl.untilAt then
   if pl.pendingStamp~=signature(tile,q) then return 'ошибка','Грядка изменилась' end
   if confirmed(pl,q,tile) then
    pl.stamps[q.id]=signature(tile)
    pl.untilAt=nil;pl.index=pl.index+1;pl.at=A.now
    if pl.index>#pl.jobs then return 'завершён','Выполнено '..#pl.jobs,1 end
    return 'работает','Готово '..(pl.index-1)..'/'..#pl.jobs,(pl.index-1)/#pl.jobs
   end
   if A.now>=pl.untilAt then return 'ошибка','Нет подтверждения' end
   A.claim(.7);return 'работает','Проверка результата',progress
  end
  if A.now-pl.at>45 then return 'ошибка','Обновите план' end
  if signature(tile)~=pl.stamps[q.id] then return 'ошибка','Грядка изменилась' end
  local inv=p.replica and p.replica.inventory
  if not inv or A.call(inv,'GetActiveItem') or A.call(p.replica.rider,'IsRiding') then return 'ожидает','Освободите руки',progress end
  pl.pendingStamp=signature(tile,q)
  A.claim(1)
  local sent,why=send(p.components and p.components.playercontroller,q,pl,m)
  if not sent then return 'ошибка',why or 'Действие недоступно' end
  pl.untilAt=A.now+8
  return 'работает','Шаг '..pl.index..'/'..#pl.jobs,progress
 end
 local function lock()
  if A.by.till.enabled or A.by.farm.enabled then A.note('Сначала остановите работу в саду');return true end
  A.by.till.plan=nil;A.by.farm.plan=nil
 end
 local function rows(m)
  local till=m.id=='till'
  local r={}
  local function line(t,v,f,ic) r[#r+1]={text=t,value=v,tap=f,icon=ic} end
  local function cycle(k,n,zero)
   return function()
    if lock() then return end
    c[k]=zero and (c[k]+1)%n or c[k]%n+1
   end
  end
  if till then line('Форма лунок',shapes[c.shape],cycle('shape',#shapes),'farm_plow_item')
  else line('Задача',modes[c.mode],cycle('mode',#modes),'gardeneerhat') end
  line('Ближайшие грядки',tostring(sizes[c.scope]),cycle('scope',3))
  if not m.enabled then
   line('Рассчитать','Без действий',function()
    if lock() then return end
    local why;m.plan,why=build(till)
    A.note(why or 'Сверьте план и запустите')
   end)
  end
  if m.plan then
   local pl=m.plan
   line('Шагов в плане',tostring(#pl.jobs))
   for _,n in ipairs(sorted(pl.used)) do line(name(n),'×'..pl.used[n],nil,n) end
   for _,t in ipairs(pl.plots) do
    local marks={}
    for _,q in ipairs(pl.jobs) do if q.id==t.id then
     local i,j=math.floor((q.x-t.x)/1.275+.5),math.floor((q.z-t.z)/1.275+.5)
     marks[5+i+3*j]=q.seed and name(q.seed):sub(1,2) or '•'
    end end
    line('Грядка '..t.id,till and shapes[c.shape] or modes[c.mode])
    if not till and (c.mode<=3 or c.mode==6) then
     for i=1,7,3 do line('Ряд '..math.floor((i+2)/3),table.concat({marks[i] or '·',marks[i+1] or '·',marks[i+2] or '·'},'    ')) end
    end
   end
  end
  if not till and (c.mode<=3 or c.mode==6) then
   line('Оставить каждого вида',tostring(c.reserve),cycle('reserve',4,true))
   if c.mode==2 then
    line('Выбран сорт',name(c.cultivar),nil,c.cultivar)
    local yes,why=fits(defs[c.cultivar],w.state);line(why,yes and 'Подходит' or 'Есть риск')
   end
   local s=stock()
   for _,n in ipairs(sorted(s)) do
    local crop=n
    line(name(n)..' ×'..s[n],'Выбрать',function()
     if lock() then return end
     c.mode=crop=='seeds' and 3 or 2;if crop~='seeds' then c.cultivar=crop end
    end,crop)
   end
  end
  if till and c.shape==6 then
   for i=1,3 do
    local row=i
    local marks={}
    for j=1,3 do marks[j]=marked(c.mask,(i-1)*3+j) and '•' or '·' end
    line('Ряд '..row,table.concat(marks,'    '),function()
     if lock() then return end
     local base=2^((row-1)*3)
     local n=math.floor(c.mask/base)%8
     c.mask=c.mask+((n+1)%8-n)*base
    end)
   end
  end
  local key=tostring(slot)
  line('Схема',key..' из 3',function() slot=slot%3+1 end)
  line('Сохранить схему',key,function()
   presets[key]=clean(c);A.note('Сохранена схема '..key)
  end)
  local v=presets[key]
  if v then line('Восстановить '..shapes[v.shape],modes[v.mode],function()
   if lock() then return end
   c=clean(v);A.cfg.garden=c;A.note('Загружена схема '..key)
  end) end
  return r
 end
 for _,d in ipairs({{'till','Вспашка','farm_hoe'},{'farm','Огород','seeds'}}) do
  A.add{id=d[1],title=d[2],group='Сад',icon=d[3],desc='Сначала рассчитайте план',priority=54,interval=.5,rows=rows,
   start=function(m)
    if not m.plan then A.note('Сначала нажмите «Рассчитать»') end
   end,stop=function(m) m.plan=nil end,tick=tick}
 end
 local function journal(m)
  local st=w.state
  local r={}
  local function line(t,v,ic,tap) r[#r+1]={text=t,value=v,icon=ic,tap=tap} end
  local count,ready,tend,weed,rot,holes=0,0,0,0,0,0
  local detail={}
  for _,t in ipairs(tiles(4)) do
   weed=weed+t.weeds;holes=holes+#t.holes
   for _,q in ipairs(t.plants) do
    count=count+1
    if q.ripe then ready=ready+1 end
    if q.tend then tend=tend+1 end
    if q.stage and q.stage>=7 then rot=rot+1 end
    local k=name(q.n)..' · '..(phases[q.stage] or 'стадия ?')
    detail[k]=(detail[k] or 0)+1
   end
  end
  line('Созрело из '..count,tostring(ready),'pumpkin')
  line('Уход / лунки',tend..' / '..holes)
  line('Сорняки / гниль',weed..' / '..rot)
  for _,k in ipairs(sorted(detail)) do line(k,'×'..detail[k]) end
  local season=m.future and later[st.season] or st.season
  line('Календарь',seasons[season] or 'Нет данных','gardeneerhat',function() m.future=not m.future end)
  local s=stock()
  for _,n in ipairs(sorted(names)) do
   local d=defs[n]
   if d and d.good_seasons and d.good_seasons[season] then
    local yes,why=fits(d,st)
    local crop=n
    line(name(n)..' ×'..(s[n] or 0),m.future and 'Далее' or yes and why or 'Поздний посев',n,function()
     if lock() then return end
     c.mode=2;c.cultivar=crop;A.note('Для огорода выбран сорт · '..name(crop))
    end)
   end
  end
  return r,ready,count,tend
 end
 A.add{id='crop',title='Дневник грядок',group='Сад',icon='gardeneerhat',desc='Стадии и календарь посевов',
  passive=true,interval=4,rows=journal,tick=function(m)
   local _,ready,count,tend=journal(m)
   if m.prev and ready>m.prev then A.note('Спелых растений · '..ready) end
   m.prev=ready
   return 'готов','Спелых '..ready..' · уход '..tend,count>0 and ready/count or 0
  end,stop=function(m) m.prev=nil end}
end

end)()
F.ui=(function()
-- NOCTURNE • вся геометрия в координатах центра HUD, а не в экранных пикселях.
return function(A)
 local W,I,B,T=require("widgets/widget"),require("widgets/image"),require("widgets/imagebutton"),require("widgets/text")
 local min,max,floor=math.min,math.max,math.floor
 local function clamp(n,a,b,d)
  n=tonumber(n)
  return n and n==n and min(b,max(a,n)) or d
 end
 local function map(t) return type(t)=="table" and t or {} end
 local u=map(A.cfg.ui);A.cfg.ui=u
 u.fav=map(u.fav);u.profiles=map(u.profiles);u.slot=floor(clamp(u.slot,1,3,1))
 local root=A.p.HUD:AddChild(W("Nocturne"))
 root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_MIDDLE);root:SetPosition(0,0,0)
 local handlers,dead,drag,task={},false
 local function release()
  drag=nil
  for _,h in ipairs(handlers) do A.call(h,"Remove") end
  handlers={}
 end
 A.cleanup(function()
  dead=true;release();A.call(task,"Cancel");A.call(root,"Kill")
 end)
 local ink={.045,.077,.102};local ocean={.075,.128,.156};local teal={.09,.24,.25}
 local frost={.46,.86,.75};local gold={.97,.75,.41};local ivory={1,.95,.83}
 local gray={.66,.77,.78};local iron={.14,.21,.24};local rust={.47,.19,.15};local rose={1,.55,.44}
 local colors={frost,gold,rose,{.72,.69,1}}
 local atlas="images/global.xml";local tex="square.tex"
 local function pos(q,x,y)
  if q._sx~=x or q._sy~=y then q:SetPosition(x,y,0);q._sx=x;q._sy=y end
 end
 local function scale(q,k) if q._sk~=k then q:SetScale(k,k,k);q._sk=k end end
 local function pane(key) return root:AddChild(W("Nocturne_"..key)) end
 local dock={pane("key"),pane("watch"),pane("notice"),pane("pin")}
 local menu=pane("menu");local editor=pane("editor");local zoom=pane("zoom")
 local big=false
 local sw,sh,z,X,Y,sx,sy
 local function measure()
  local w,h=A.call(TheSim,"GetScreenSize")
  local s=A.call(root,"GetWorldScale") or {}
  w,h=clamp(w,100,30000,1280),clamp(h,100,30000,720)
  local ax,ay=clamp(s.x,.001,100,1),clamp(s.y,.001,100,1)
  if w==sw and h==sh and ax==sx and ay==sy then return false end
  sw,sh,sx,sy=w,h,ax,ay;drag=nil
  z=min(w*.865/(1120*ax),h*.88/(620*ay))
  X,Y=w*.433/ax/z,h*.44/ay/z
  scale(menu,z);scale(editor,z)
  scale(zoom,min(w*.865/(900*ax),h*.88/(432*ay)))
  return true
 end
 measure()
 -- Retain a bounded set of slots. Repeated state refreshes never rebuild the page.
 local pool,epoch={},0
 local function slot(parent,k,make)
  local t=pool[parent]
  if not t then t={};pool[parent]=t end
  local q=t[k]
  if not q then q=parent:AddChild(make());t[k]=q;q._menuChild=parent==menu or parent._menuChild
  elseif q._hidden then q:Show();q._hidden=nil end
  q._epoch=epoch
  return q
 end
 local function rect(p,k,x,y,w,h,c,alpha,angle)
  local q=slot(p,k,function() return I(atlas,tex) end)
  pos(q,x,y)
  if q._w~=w or q._h~=h then q:ScaleToSize(w,h);q._w=w;q._h=h;q:SetClickable(false) end
  if q._t~=c or q._a~=alpha then q:SetTint(c[1],c[2],c[3],alpha or 1);q._t=c;q._a=alpha end
  if angle and q.SetRotation and q._rot~=angle then q:SetRotation(angle);q._rot=angle end
  return q
 end
 local function label(p,k,x,y,w,n,v,c,left)
  local q=slot(p,k,function() return T(CHATFONT or UIFONT or NUMBERFONT,n,"") end)
  v=tostring(v or ""):gsub("[\r\n]+"," ")
  if q._txt~=v or q._width~=w or q._size~=n then
   q._txt=v;q._width=w;q._size=n
   local function len(t) local _,n=t:gsub("[^\128-\191]","");return n end
   local function write(t,size)
    if q.SetSize then q:SetSize(size) end
    q:SetString(t)
    local a=A.call(q,"GetRegionSize")
    return type(a)=="number" and a>0 and a or len(t)*size*.54
   end
   local a=write(v,n)
   if a>w then
    n=max(18,floor(n*w/a));a=write(v,n)
    if a>w then
     local endAt=max(1,floor(len(v)*w/a)-2)
     local i=0
     for index in v:gmatch("()[^\128-\191]") do i=i+1;if i>endAt then v=v:sub(1,index-1);break end end
     a=write(v.."…",n)
     while #v>0 and a>w do v=v:gsub("[^\128-\191][\128-\191]*$","");a=write(v.."…",n) end
    end
   end
   q._real=a;q:SetClickable(false)
  end
  if q._t~=c then q:SetColour(c[1],c[2],c[3],1);q._t=c end
  pos(q,left and x+q._real/2 or x,y)
  return q
 end
 local function button(p,k,x,y,w,h,c,fn,v,fc,alpha)
  local b=slot(p,k,function()
   local q=B(atlas,tex,tex,tex,tex)
   q.scale_on_focus=false;q.move_on_click=false
   if q.SetFocusScale then q:SetFocusScale(1,1,1) end
   local control=q.OnControl
   if control and CONTROL_ACCEPT then
    q.OnControl=function(self,key,down)
     if key==CONTROL_ACCEPT and down then self._pressed=self._action end
     return control(self,key,down)
    end
   end
   q:SetOnClick(function()
    if dead or q._hidden or not q._fn or q._menuChild and (not A.menuOpen or not menu._nocturneActive) then return end
    local prev=q._pressed;q._pressed=nil
    if prev and prev~=q._action then return end
    A.tap(q._fn)
   end)
   return q
  end)
  b._fn=fn;b._action=tostring(v or k)
  pos(b,x,y)
  if b._w~=w or b._h~=h then
   if b.ForceImageSize then b:ForceImageSize(w,h) else b.size_x=w;b.size_y=h;b.image:ScaleToSize(w,h) end
   b._w=w;b._h=h
  end
  if b._t~=c or b._a~=alpha then
   local r,g,l,a=c[1],c[2],c[3],alpha or 1
   if b.SetImageNormalColour then b:SetImageNormalColour(r,g,l,a) end
   if b.SetImageFocusColour then b:SetImageFocusColour(min(1,r+.1),min(1,g+.1),min(1,l+.1),a) end
   b.image:SetTint(r,g,l,a);b._t=c;b._a=alpha
  end
  if v then label(b,"caption",0,0,w-14,24,v,fc or ivory) end
  return b
 end
 local function compass(p,x,y,k,c)
  rect(p,"halo",x,y,34*k,34*k,c,1,45)
  rect(p,"well",x,y,30*k,30*k,ink,1,45)
  rect(p,"east",x,y,54*k,3*k,c)
  rect(p,"north",x,y,3*k,60*k,gold)
  rect(p,"star",x,y,13*k,13*k,c,1,45)
  rect(p,"star2",x,y,7*k,7*k,ink,1,45)
  rect(p,"tip",x,y+27*k,7*k,7*k,gold,1,45)
 end
 local cache={}
 local function icon(p,name,x,y,size,index)
  local path=cache[name]
  local t=tostring(name)..".tex"
  if path==nil and name then
   if type(GetInventoryItemAtlas)=="function" then
    local ok,a=pcall(GetInventoryItemAtlas,t,true)
    if ok and a and (not TheSim.AtlasContains or A.call(TheSim,"AtlasContains",a,t)) then path=a end
   end
   if not path and TheSim.AtlasContains then
    for i=0,5 do
     local a="images/inventoryimages"..(i==0 and "" or i)..".xml"
     if A.call(TheSim,"AtlasContains",a,t) then path=a;break end
    end
   end
   cache[name]=path or false
  end
  if path then
   local ok=pcall(function()
    local q=slot(p,"icon",function() return I(path,t) end)
    if q._tex~=t or q._sz~=size then q:SetTexture(path,t);q:ScaleToSize(size,size);q:SetClickable(false);q._tex=t;q._sz=size end
    pos(q,x,y)
   end)
   if ok then return end
   cache[name]=false
   if pool[p] and pool[p].icon then pool[p].icon._epoch=-1 end
  end
  -- Inventory atlas unavailable: a distinct four-bit constellation with chapter number.
  local id=index or 1
  rect(p,"sigil",x,y,size*.64,size*.64,iron,1,45)
  label(p,"serial",x,y,size*.72,21,string.format("%02d",id),gold)
  for i=0,3 do
   local a=i*math.pi/2
   rect(p,"bit"..i,x+math.cos(a)*size*.43,y+math.sin(a)*size*.43,5,5,floor(id/2^i)%2==1 and frost or gray,1,45)
  end
 end
 local group,page,detail,selected="Путь",1,1,nil
 local groups={"Путь","Кухня","Склад","Сад","Обзор","Планы","Герои","Мир"}
 local names={"Компас","Процессы","Подсказки","Закладка"}
 local sizes={{84,84},{320,76},{462,66},{340,78}}
 local defaults={{-.88,.64},{0,.8},{0,-.76},{.66,.58}}
 local function profile()
  local k=tostring(u.slot);local d=map(u.profiles[k]);u.profiles[k]=d
  return d
 end
 local function item(i)
  local a=profile();local e=map(a[tostring(i)]);a[tostring(i)]=e
  e.x=clamp(e.x,-1,1,defaults[i][1]);e.y=clamp(e.y,-1,1,defaults[i][2])
  e.s=clamp(e.s,.7,1.5,1);e.a=clamp(e.a,.35,1,.95);e.c=floor(clamp(e.c,1,4,1))
  return e
 end
 local function bounds(i)
  local k=item(i).s
  return X-sizes[i][1]*k/2,Y-sizes[i][2]*k/2
 end
 local function locate(i)
  local e=item(i);local x,y=bounds(i)
  scale(dock[i],e.s*z);pos(dock[i],x*e.x*z,y*e.y*z)
 end
 local edit,which,undo,notice,expires=false,1,nil,"",0
 local function mark()
  local b={}
  for k,v in pairs(item(which)) do b[k]=v end
  undo={slot=u.slot,i=which,v=b}
 end
 local function move(x,y)
  local e=item(which);local a,b=bounds(which)
  if u.grid~=false then x=floor(x/24+.5)*24;y=floor(y/24+.5)*24 end
  e.x=clamp(x/a,-1,1,0);e.y=clamp(y/b,-1,1,0)
  locate(which)
 end
 local function touches()
  if not TheInput then return end
  local function add(name,fn)
   local h=A.call(TheInput,name,fn)
   if h then handlers[#handlers+1]=h end
  end
  add("AddTouchStartHandler",function(id,x,y)
   if dead or not edit or drag or not id or type(x)~="number" or type(y)~="number" then return end
   local mx,my=(x-sw/2)/sx/z,(y-sh/2)/sy/z
   if math.abs(mx)<=560 and math.abs(my-(editor._upper and 234 or -234))<76 then return end
   local e=item(which);local a,b=bounds(which)
   if math.abs(mx-e.x*a)<=sizes[which][1]*e.s/2 and math.abs(my-e.y*b)<=sizes[which][2]*e.s/2 then
    drag={id=id,x=x,y=y,a=e.x*a,b=e.y*b}
   end
  end)
  add("AddTouchMoveHandler",function(id,x,y)
   if not drag or id~=drag.id or type(x)~="number" or type(y)~="number" then return end
   if not drag.changed then mark();drag.changed=true end
   move(drag.a+(x-drag.x)/sx/z,drag.b+(y-drag.y)/sy/z)
  end)
  add("AddTouchEndHandler",function(id)
   if drag and id==drag.id then drag=nil;A.save();A.refresh() end
  end)
  if #handlers~=3 then release() end
 end
 local motions={}
 local function animate(key,fn)
  motions[key]=nil
  if u.still or not A.p.DoPeriodicTask then fn(1);return end
  motions[key]={f=fn,t=GetTime()}
  if task then return end
  task=A.call(A.p,"DoPeriodicTask",1/30,function()
   if dead then return end
   local now=GetTime()
   for k,m in pairs(motions) do
    local f=clamp((now-m.t)/.14,0,1,1)
    if f>=1 or not pcall(m.f,1-(1-f)^3) then motions[k]=nil;pcall(m.f,1) end
   end
   if not next(motions) then A.call(task,"Cancel");task=nil end
  end)
  if not task then motions[key]=nil;fn(1) end
 end
 local function bar(p,x,y,w,f,c,key)
  if type(f)~="number" then return end
  f=clamp(f,0,1,0)
  rect(p,"track",x+w/2,y,w,4,iron)
  local q=rect(p,"flow",x+.5,y,1,4,c)
  local function paint(val)
   local length=max(.2,val*w)
   q._last=val;q:ScaleToSize(length,4);pos(q,x+length/2,y)
  end
  if q._key~=key or q._goal~=f then
   local start=q._key==key and q._last or 0
   q._key=key;q._goal=f
   animate(q,function(t) paint(start+(f-start)*t) end)
  end
  paint(q._last or 0)
 end
 local open=true;A.menuOpen=true
 local function change(g,id,n)
  group=g;page=n or 1;selected=id;detail=1;big=false
  animate("slide",function(t) pos(menu,12*(1-t),0) end)
  A.refresh()
 end
 local function setEdit(on)
  release();edit=on;undo=nil
  if on then touches() end
  A.refresh()
 end
 function A.menu(show)
  if dead then return end
  if edit then setEdit(false) end
  open=show~=false;A.menuOpen=open
  motions.slide=nil;pos(menu,0,0)
  if open then menu:Show() end
  animate("menu",function(f)
   local t=open and f or 1-f
   scale(menu,z*(.94+.06*t))
   if not open and f>=1 then menu:Hide();A.refresh() end
  end)
  A.refresh()
 end
 function A.firstPage() detail=1;A.refresh() end
 function A.select(id)
  local m=A.by[id];if not m then return end
  local index=0
  for _,v in ipairs(A.modules) do
   if v.group==m.group then index=index+1 end
   if v==m then break end
  end
  change(m.group,id,math.ceil(index/5));A.menu(true)
 end
 function A.toast(s)
  notice=tostring(s);expires=A.now+3
  if not open then animate("notice",function(t) scale(dock[3],z*item(3).s*(.92+.08*t)) end) end
  A.refresh()
 end
 local function parameters()
  return {
   {text="Переходы и шкалы",value=u.still and "Без анимации" or "Плавные",tap=function() u.still=not u.still end},
   {text="Панель процессов",value=u.always and "Всегда" or "При работе",tap=function() u.always=not u.always end},
   {text="Профиль интерфейса",value=tostring(u.slot).." из 3",tap=function() u.slot=u.slot%3+1 end},
   {text="Редактор экрана",value="Открыть",tap=function() setEdit(true) end},
   {text="Показывать уведомления",value=item(3).hide and "Нет" or "Да",tap=function() item(3).hide=not item(3).hide end}
  }
 end
 local journal={
  {id="_log",title="События",desc="Последние сообщения. Новые записи сверху.",icon="papyrus",rows=function()
   local out={}
   for _,s in ipairs(A.logs) do out[#out+1]={text=s} end
   if #out==0 then out[1]={text="Здесь появятся сообщения помощника"} end
   return out
  end},
  {id="_options",title="Интерфейс",desc="Выберите профиль и поведение панелей.",icon="compass",rows=parameters},
  {id="_guide",title="Справка",desc="Коротко о том, как работать с NOCTURNE.",icon="book_birds",rows=function()
   return {
    {text="Выберите раздел слева, затем команду."},
    {text="Плюс у названия открывает крупный режим."},
    {text="Строки с углом справа реагируют на касание."},
    {text="Кнопка «В избранное» собирает быстрый список."},
    {text="«В HUD» выводит сводку поверх игры."},
    {text="После сворачивания нажмите компас для входа."},
    {text="Общая пауза сохраняет выбранные режимы."},
    {text="Приоритет и доступ зависят от состояния игры."},
    {text="Если нет перетаскивания, используйте стрелки."}
   }
  end}
 }
 local function status(m)
  if not m.tick then return "панель",gray end
  if m.state=="ошибка" then return m.state,rose end
  if m.state=="ожидает" or m.paused or (m.enabled and A.paused) then return m.state,gold end
  return m.state,m.enabled and frost or gray
 end
 local function stepper(p,prefix,x,y,n,pages,fn)
  if pages<=1 then return end
  button(p,prefix.."L",x-67,y,62,56,iron,function() fn((n-2)%pages+1) end,"‹",gold)
  label(p,prefix.."N",x,y,68,22,n.."/"..pages,ivory)
  button(p,prefix.."R",x+67,y,62,56,iron,function() fn(n%pages+1) end,"›",gold)
 end
 local function drawRows(p,m,num)
  local rows=A.rows(m);local count=max(1,math.ceil(#rows/num))
  detail=min(detail,count)
  for i=1,num do
   local n=(detail-1)*num+i;local r=rows[n]
   if r then
    local y=(big and 37 or 36)-(i-1)*(big and 70 or 60)
    local b=button(p,"line"..i,big and -132 or 260,y,560,big and 65 or 56,r.tap and teal or ocean,r.tap)
    b._action=m.id.."/"..n.."/"..tostring(r.text).."/"..tostring(r.value)
    if r.icon then icon(b,r.icon,-250,0,44,n) end
    local x=r.icon and -220 or -265
    local w=r.value~=nil and 48 or r.tap and 244 or 266
    label(b,"key",x,0,w-x,23,r.text,r.tap and ivory or gray,true)
    if r.value~=nil then label(b,"val",151,0,193,23,r.value,r.tap and frost or ivory) end
    if r.tap then
     rect(b,"up",261,4,12,3,frost,1,42)
     rect(b,"down",261,-4,12,3,frost,1,-42)
    end
    bar(b,-266,-24,532,r.bar,frost,m.id..n)
   end
  end
  return count
 end
 local function enlarge(m)
  big=m;detail=1+floor((detail-1)*5/3)
  A.refresh()
 end
 local function drawLarge(m)
  local p=zoom
  button(p,"bg",0,0,900,432,ink,nil)
  rect(p,"spine",180,0,2,422,iron)
  rect(p,"ribbon",0,214,898,3,gold)
  icon(p,m.icon,-387,167,61,m.order)
  label(p,"name",-343,181,505,32,m.title,ivory,true)
  local st,c=status(m)
  label(p,"state",-343,151,505,23,st,c,true)
  label(p,"desc",-415,118,574,22,m.desc,gray,true)
  label(p,"reason",-415,88,574,22,expires>A.now and notice or m.reason,expires>A.now and gold or c,true)
  bar(p,-415,74,560,m.progress,c,m.id)
  local count=drawRows(p,m,3)
  stepper(p,"step",-131,-177,detail,count,function(i) detail=i end)
  button(p,"back",314,168,228,64,teal,function()
   big=false;detail=1+floor((detail-1)*3/5)
  end,"‹  К разделам")
  button(p,"all",314,88,228,64,A.paused and gold or iron,A.pauseAll,A.paused and "Продолжить всё" or "Пауза всех",A.paused and ink or gold)
  if m.tick then
   local on=m.enabled
   button(p,"toggle",314,8,228,64,on and rust or frost,function()
    if on then A.stop(m.id) else A.start(m.id) end
   end,on and "Остановить" or "Запустить",on and ivory or ink)
   if on then button(p,"hold",314,-72,228,64,iron,function() A.pause(m.id) end,m.paused and "Продолжить" or "Пауза") end
  end
  button(p,"mini",314,-167,228,64,teal,function() big=false;detail=1;A.menu(false) end,"Свернуть")
 end
 local function drawDetails(p,m,num)
  local special=group=="Журнал"
  local fav=u.fav[m.id]==true
  icon(p,m.icon,8,178,70,m.order or num)
  label(p,"headline",53,190,special and 460 or 230,34,m.title,ivory,true)
  local st,c=status(m)
  label(p,"state",53,158,230,22,st,c,true)
  if not special then
   local lens=button(p,"lens",327,177,73,61,iron,function() enlarge(m) end)
   rect(lens,"x",0,0,28,4,frost)
   rect(lens,"y",0,0,4,28,frost)
   button(p,"fav",456,177,167,61,fav and teal or iron,function() u.fav[m.id]=not fav end,fav and "В избранном" or "В избранное",fav and frost or gold)
  end
  label(p,"desc",-17,120,556,22,m.desc,gray,true)
  local msg=expires>A.now and notice or m.reason
  label(p,"why",-17,89,554,23,msg,expires>A.now and gold or c,true)
  bar(p,-16,71,552,m.progress,c,m.id)
  local count=drawRows(p,m,5)
  if m.tick then
   local on=m.enabled
   button(p,"toggle",45,-266,132,58,on and rust or frost,function()
    if on then A.stop(m.id) else A.start(m.id) end
   end,on and "Стоп" or "Запуск",on and ivory or ink)
   if on then button(p,"hold",171,-266,108,58,iron,function() A.pause(m.id) end,m.paused and "Далее" or "Пауза") end
  end
  if not special then
   local pinned=u.pin==m.id
   button(p,"pin",275,-266,96,58,pinned and teal or iron,function()
    if pinned then u.pin=nil else u.pin=m.id;item(4).hide=false end
    A.note(pinned and "Закладка снята" or "Сводка появится после сворачивания")
   end,pinned and "Снять" or "В HUD",pinned and frost or gold)
  end
  stepper(p,"detail",441,-266,detail,count,function(i) detail=i end)
 end
 local function drawMenu(active)
  local p=menu
  -- Ink bookbinding with a brass spine, corner rivets and a compass rose.
  button(p,"block",0,0,1120,620,ink,nil)
  rect(p,"binding",-467,0,182,616,ocean)
  rect(p,"top",0,268,1116,78,ocean)
  rect(p,"spine",0,227,1116,2,gold,.75)
  rect(p,"left",-375,-40,2,528,iron)
  rect(p,"right",-36,-40,2,528,iron)
  rect(p,"foot",0,-308,1116,3,iron)
  for i=-1,1,2 do rect(p,"rivet"..i,i*549,227,10,10,gold,1,45) end
  compass(p,-510,269,.92,frost)
  label(p,"brand",-427,269,116,20,"NOCTURNE",ivory)
  local tabs={{"Избранное", -284,163},{"В работе", -106,173},{"Журнал",51,127}}
  for i,t in ipairs(tabs) do
   local k=t[1]
   button(p,"tab"..i,t[2],269,t[3],57,group==k and teal or ocean,function() change(k) end,i==2 and k.." · "..active or k,group==k and frost or ivory)
  end
  button(p,"pause",213,269,181,57,A.paused and gold or iron,A.pauseAll,A.paused and "Продолжить" or "Пауза всех",A.paused and ink or gold)
  button(p,"edit",374,269,123,57,iron,function() setEdit(true) end,"Экран")
  local close=button(p,"close",496,269,103,57,teal,function() A.menu(false) end)
  rect(close,"mini",0,0,31,4,frost)
  local list={}
  for i,g in ipairs(groups) do
   local on=g==group
   local b=button(p,"nav"..i,-466,192-(i-1)*66,176,62,on and teal or ocean,function() change(g) end)
   label(b,"index",-62,0,34,19,"0"..i,on and gold or gray)
   label(b,"name",-34,0,114,26,g,on and ivory or gray,true)
   if on then rect(b,"spike",-87,0,5,50,gold) end
  end
  if group=="Журнал" then list=journal else
   for _,m in ipairs(A.modules) do
    if group==m.group or group=="Избранное" and u.fav[m.id] or group=="В работе" and m.enabled then list[#list+1]=m end
   end
  end
  local pages=max(1,math.ceil(#list/5));page=min(pages,page)
  local offset=(page-1)*5
  local current=list[offset+1]
  for i=1,5 do
   local m=list[offset+i]
   if m and m.id==selected then current=m end
  end
  if current and current.id~=selected then selected=current.id;detail=1 end
  for i=1,5 do
   local n=offset+i;local m=list[n]
   if m then
    local on=current==m;local s,c=status(m)
    local b=button(p,"list"..i,-206,177-(i-1)*91,319,85,on and teal or ink,function() change(group,m.id,page) end)
    b._action=m.id
    icon(b,m.icon,-119,0,60,m.order or n)
    label(b,"name",-76,13,220,25,m.title,ivory,true)
    rect(b,"dot",-70,-17,8,8,c,1,45)
    label(b,"state",-56,-17,196,21,s,c,true)
    rect(b,"rule",0,-42,300,1,on and frost or iron)
    if on then rect(b,"selected",157,0,5,64,frost) end
   end
  end
  if pages>1 then stepper(p,"cmd",-206,-266,page,pages,function(n) change(group,nil,n) end)
  else label(p,"count",-205,-263,286,21,group.."   /   "..#list,gray) end
  if current then drawDetails(p,current,offset+1)
  else
   label(p,"empty",236,33,570,31,group=="В работе" and "Нет активных команд" or "Список пока пуст",ivory)
   label(p,"hint",236,-13,570,24,group=="Избранное" and "Выберите команду и нажмите «В избранное»" or "Выберите другой раздел слева",gray)
  end
 end
 local function drawDock(active,first)
  local function panel(i,shown,fn)
   local e=item(i)
   if not edit and (not shown or e.hide and i~=1) then return end
   local p=dock[i]
   locate(i)
   local w,h=sizes[i][1],sizes[i][2]
   local b=button(p,"face",0,0,w,h,ink,not edit and fn,nil,nil,e.a)
   local c=colors[e.c]
   rect(b,"edge",0,h/2-2,w,4,c,e.a)
   if edit then
    rect(b,"edge2",0,2-h/2,w,4,i==which and gold or gray,e.a)
    if i==which then
     for j=-1,1,2 do rect(b,"border"..j,j*(w/2-2),0,4,h,gold) end
    end
   end
   return b,c
  end
  local b,c=panel(1,true,function() A.menu(true) end)
  if b then compass(b,0,0,1.08,c) end
  b,c=panel(2,active>0 or u.always,function() change("В работе");A.menu(true) end)
  if b then
   label(b,"heading",0,15,304,23,A.paused and "Пауза" or "В работе · "..active,c)
   label(b,"line",0,-13,304,22,first and first.title.." · "..first.state or "Нет активных команд",ivory)
   if first then bar(b,-152,-34,304,first.progress,c,first.id) end
  end
  b,c=panel(3,expires>A.now,function() change("Журнал");A.menu(true) end)
  if b then label(b,"notice",0,0,441,24,edit and "Здесь появится подсказка" or notice,c) end
  local m=A.by[u.pin]
  b,c=panel(4,m~=nil,function() if m then A.select(m.id) end end)
  if b then
   local s=m and m.reason or "";local progress=m and m.progress
   if m and s=="" and not edit then
    local r=A.rows(m)[1]
    if r then s=tostring(r.text or "").." "..tostring(r.value or "");progress=r.bar end
   end
   label(b,"title",0,15,320,24,m and m.title or "Закладка",c)
   label(b,"summary",0,-13,320,21,edit and "Сводка выбранной команды" or s,ivory)
   bar(b,-160,-35,320,progress,c,u.pin)
  end
 end
 local function drawEditor()
  local p=editor
  local e=item(which)
  local y=editor._upper and 234 or -234
  rect(p,"guideX",0,0,2,2*Y,frost,.3)
  rect(p,"guideY",0,0,2*X,2,frost,.3)
  if u.grid~=false then
   for i=-10,10 do rect(p,"markX"..i,i*48,0,2,14,frost,.6) end
   for i=-6,6 do rect(p,"markY"..i,0,i*48,14,2,frost,.6) end
  end
  button(p,"bg",0,y,1118,150,ink,nil)
  local function key(k,x,row,w,title,f,c)
   button(p,k,x,y+row*34,w,60,c or iron,f,title,ivory)
  end
  local function editKey(k,x,w,title,fn)
   key(k,x,1,w,title,function() mark();fn() end)
  end
  key("which",-450,1,194,names[which].." ›",function() which=which%4+1;drag=nil end,teal)
  editKey("size",-267,156,"Размер "..floor(e.s*100+.5).."%",function() e.s=e.s>=1.49 and .7 or e.s+.1 end)
  editKey("alpha",-113,138,"Фон "..floor(e.a*100+.5).."%",function() e.a=e.a<=.36 and 1 or max(.35,e.a-.15) end)
  editKey("color",16,106,"Цвет",function() e.c=e.c%4+1 end)
  if which~=1 then
   editKey("hide",144,134,e.hide and "Показать" or "Скрыть",function() e.hide=not e.hide end)
  else
   label(p,"drag",144,y+34,137,19,#handlers==3 and "Перетащите" or "Сдвиг ниже",gray)
  end
  key("profile",297,1,156,"Профиль "..u.slot,function() u.slot=u.slot%3+1;undo=nil;drag=nil end)
  key("done",467,1,160,"Готово",function() setEdit(false) end,teal)
  local function shift(dx,dy)
   return function()
    mark();local a,b=bounds(which)
    move(e.x*a+dx*24,e.y*b+dy*24)
   end
  end
  key("left",-513,-1,65,"‹",shift(-1,0));key("right",-441,-1,65,"›",shift(1,0))
  key("up",-351,-1,102,"Вверх",shift(0,1));key("down",-242,-1,102,"Вниз",shift(0,-1))
  key("snap",-119,-1,128,"Сетка",function() u.grid=u.grid==false end,u.grid~=false and teal or iron)
  key("align",15,-1,122,"В центр",function() mark();move(0,0) end)
  key("reset",148,-1,124,"Сброс",function() mark();profile()[tostring(which)]=nil end)
  if undo then key("undo",292,-1,145,"Отменить",function()
   u.slot=undo.slot;which=undo.i;profile()[tostring(which)]=undo.v;undo=nil
  end) else label(p,"tip",292,y-34,142,19,"Шаг 24",gray) end
  key("move",463,-1,168,editor._upper and "Панель вниз" or "Панель вверх",function() editor._upper=not editor._upper end)
 end
 local last=-math.huge
 function A.draw()
  if dead then return end
  epoch=epoch+1;last=A.now
  local active,first=0
  for _,m in ipairs(A.modules) do
   if m.enabled then
    active=active+1
    if not first or first.state~="работает" and m.state=="работает" then first=m end
   end
  end
  menu._nocturneActive=open and not edit and not big
  if open and big then menu:Hide();drawLarge(big)
  elseif open and not edit then
   menu:Show();drawMenu(active)
  elseif not motions.menu then menu:Hide() end
  if not open or edit then drawDock(active,first) end
  if edit then drawEditor() end
  for _,t in pairs(pool) do
   for _,q in pairs(t) do
    if q._epoch~=epoch and not q._hidden and not (motions.menu and not open and (t==pool[menu] or q._menuChild)) then
     q:Hide();q._hidden=true;q._fn=nil;motions[q]=nil
    end
   end
  end
 end
 function A.frame()
  if measure() then A.refresh() end
  if expires>0 and A.now>=expires then expires=0;A.refresh() end
  if (open and not edit or not open and u.pin) and A.now-last>=1 then A.refresh() end
 end
end

end)()
local p,w=ThePlayer,TheWorld
local function report(t)
 if Networking_SystemMessage then Networking_SystemMessage("NOCTURNE · "..t) else print(t) end
end
if not (p and p.HUD and w and p.DoPeriodicTask and GetTime) then report("Войдите в мир") return end
local token={}
rawset(_G,"NOCTURNE_BOOT",token)
local timeout
local function boot(ok,body)
 if rawget(_G,"NOCTURNE_BOOT")~=token then return end
 rawset(_G,"NOCTURNE_BOOT",nil)
 if timeout then timeout:Cancel() end
 if ThePlayer~=p or TheWorld~=w or not p.HUD or (p.IsValid and not p:IsValid()) then return end
 local cfg={}
 if ok and type(body)=="string" and #body<=120000 then
  local good,data=pcall(function() return require("json").decode(body) end)
  if good and type(data)=="table" then cfg=data else report("Настройки повреждены, загружены стандартные") end
 end
 local previous=rawget(_G,"NOCTURNE")
 if previous and previous.shutdown then
  if previous.p==p and previous.world==w then cfg=previous.cfg end
  previous.shutdown()
 end
 local function create(settings)
  local A=F.core(p,w,settings)
  local good,why=pcall(function()
   for _,k in ipairs(F.order) do F[k](A) end
   A.run()
  end)
  if not good then A.shutdown() print(why) return nil,why end
  rawset(_G,"NOCTURNE",A)
  return A
 end
 local instance,why=create(cfg)
 if not instance and next(cfg) then instance,why=create({}) end
 if not instance then report("Ошибка запуска · "..tostring(why)) return end
 if rawget(_G,"MQ4_APPLY_NOW") then report("В этой сессии загружен старый QoL. Отключите его автоматизацию.") end
end
if p.DoTaskInTime then timeout=p:DoTaskInTime(5,function() if rawget(_G,"NOCTURNE_BOOT")==token then report("Не дождались настроек") boot(false) end end) end
if not (TheSim and TheSim.GetPersistentString and pcall(TheSim.GetPersistentString,TheSim,"nocturne1_cfg",boot)) then boot(false) end
]====]
local p=ThePlayer
local function say(s) Networking_SystemMessage("NOCTURNE · "..s) end
if not(p and p.HUD) then say("Войдите в мир") return end
local fn,err=loadstring(body)
if not fn then say(tostring(err)) return end
local ticket={}
rawset(_G,"NOCTURNE_INSTALL",ticket)
local function valid() return rawget(_G,"NOCTURNE_INSTALL")==ticket and p==ThePlayer and p.HUD end
local function fail() if valid() then rawset(_G,"NOCTURNE_INSTALL",nil) say("Ошибка записи") end end
TheSim:GetPersistentString("nct",function(ok,prev)
 if not valid() then return end
 local prefix=ok and type(prev)=="string" and prev:sub(1,1)=="a" and "b" or "a"
 local size=12000
 local pieces={}
 local first=1
 while first<=#body do
  local last=math.min(#body,first+size-1)
  while last<#body and body:byte(last+1)>=128 and body:byte(last+1)<192 do last=last-1 end
  pieces[#pieces+1]=body:sub(first,last)
  first=last+1
 end
 local count=#pieces
 local function write(i)
  if not valid() then return end
  if i>count then
   TheSim:SetPersistentString("nct",prefix..count.."|717637132",false,function(done)
    if not valid() then return end
    if done==false then fail() return end
    rawset(_G,"NOCTURNE_INSTALL",nil)
    local yes,e=pcall(fn) if not yes then say(tostring(e)) end
   end)
   return
  end
  local key="nct_"..prefix..i
  local part=pieces[i]
  TheSim:SetPersistentString(key,part,false,function(done)
   if not valid() then return end
   if done==false then fail() return end
   TheSim:GetPersistentString(key,function(good,s)
    if not good or s~=part then fail() else write(i+1) end
   end)
  end)
 end
 local reader=[==[local p=ThePlayer
local token={}
rawset(_G,"NOCTURNE_READ",token)
local function fail() Networking_SystemMessage("NOCTURNE · проверьте установку") end
local function read(k,f)
 TheSim:GetPersistentString("nct"..k,function(o,s)
  if p~=ThePlayer or rawget(_G,"NOCTURNE_READ")~=token then return end
  if o and type(s)=="string" then f(s) else fail() end
 end)
end
read("",function(s)
 local prefix,n,h=s:match("^([ab])(%d+)|(%d+)$")
 n=tonumber(n)
 if not n or n<1 or n>99 then return fail() end
 local t={}
 local function get(i)
  if i<=n then read("_"..prefix..i,function(v) t[i]=v get(i+1) end) return end
  local b=table.concat(t)
  local x,y=1,0
  for j=1,#b do x=(x+b:byte(j))%65521 y=(y+x)%65521 end
  if x+65536*y~=tonumber(h) then return fail() end
  local fn=loadstring(b)
  if not fn or not pcall(fn) then fail() end
 end
 get(1)
end)
]==]
 TheSim:SetPersistentString("nct_run",reader,false,function(o)
  if o==false then fail() elseif valid() then TheSim:GetPersistentString("nct_run",function(g,s) if g and s==reader then write(1) else fail() end end) end
 end)
end)
