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
