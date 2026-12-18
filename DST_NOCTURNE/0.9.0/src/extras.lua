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
