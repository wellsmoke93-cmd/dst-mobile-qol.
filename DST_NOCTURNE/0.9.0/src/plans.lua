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
