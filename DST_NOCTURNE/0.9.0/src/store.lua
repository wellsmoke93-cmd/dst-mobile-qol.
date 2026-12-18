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
