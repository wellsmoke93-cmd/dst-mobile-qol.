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
