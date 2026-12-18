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
