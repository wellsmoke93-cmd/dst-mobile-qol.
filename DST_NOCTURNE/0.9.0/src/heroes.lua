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
