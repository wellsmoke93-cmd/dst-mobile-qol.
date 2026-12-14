-- QoL R27: bounded recipe search, character filter, batch timeout and responsive panels.
local cooking=require("cooking")
local aliases={cookedsmallmeat="smallmeat_cooked",cookedmonstermeat="monstermeat_cooked",cookedmeat="meat_cooked"}
local pots={cookpot=true,portablecookpot=true,archive_cookpot=true}
local fridges={icebox=true,saltbox=true}
local ru={meatballs="Фрикадельки",perogies="Пельмени",dragonpie="Пирог из питайи",honeyham="Медовый рулет",honeynuggets="Медовые кусочки",fishsticks="Рыбные палочки",bonestew="Мясное рагу",butterflymuffin="Маффин",trailmix="Ореховая смесь",fruitmedley="Фруктовый салат",baconeggs="Яичница с беконом",waffles="Вафли",ratatouille="Рататуй",jellybeans="Желейные бобы",monsterlasagna="Лазанья монстра",wetgoop="Несъедобная жижа",meat="Мясо",monstermeat="Мясо монстра",smallmeat="Кусочек мяса",ice="Лёд",berries="Ягоды",berries_juicy="Сочные ягоды",bird_egg="Яйцо",honey="Мёд",twigs="Ветки",carrot="Морковь",potato="Картофель",tomato="Помидор",corn="Кукуруза",dragonfruit="Питайя",fish="Рыба",pondfish="Рыба",pumpkin="Тыква",mushroom="Гриб",butterflywings="Крылья бабочки"}
local function name(n) return ru[n] or (STRINGS.NAMES and STRINGS.NAMES[n:upper()]) or n end
-- Exact four-slot examples, checked against the installed cooking tests.
-- The catalogue itself is built from cooking.recipes, not this list.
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
local origins={
 meat="Добыча: крупные животные и мобы.",monstermeat="Добыча: пауки, гончие и другие монстры.",
 smallmeat="Добыча: кролики, птицы и мелкие существа.",froglegs="Добыча: лягушки у прудов.",drumstick="Добыча: индейки и некоторые птицы.",
 bird_egg="Яйцо: дай мясо птице в клетке.",tallbirdegg="Яйцо: гнездо высокой птицы.",
 ice="Лёд: добывай мини-ледники киркой.",berries="Ягоды: ягодные кусты.",berries_juicy="Сочные ягоды: кусты сочных ягод.",
 twigs="Ветки: саженцы и веточные деревья.",honey="Мёд: пчёлы и ульи.",honeycomb="Соты: разрушение улья.",
 butter="Масло: редкая добыча с бабочки.",butterflywings="Крылья: бабочки у цветов.",moonbutterflywings="Крылья: лунные бабочки.",
 fishmeat="Филе: разделка крупной морской рыбы.",fishmeat_small="Филе: разделка мелкой рыбы.",fish="Рыба: зависит от версии игры.",
 pondfish="Рыба: удочка в обычном пруду.",pondeel="Угорь: рыбалка в пещерном пруду.",eel="Угорь: пещерная рыбалка.",
 kelp="Ламинария: море и лунный остров.",cutlichen="Лишайник: руины и пещеры.",barnacle="Моллюски: морские стаки.",
 fig="Инжир: большие деревья в океане.",cave_banana="Бананы: банановые деревья в пещерах.",
 acorn="Орех: берёзовые деревья.",acorn_cooked="Орех: приготовь берёзовый орех на огне.",
 cactus_flower="Цветок: кактусы летом.",cactus_meat="Кактусы: пустыни; сбор наносит урон.",
 rock_avocado_fruit_ripe="Каменный фрукт: лунный остров; разбей созревший плод.",
 mole="Крот: оглуши молотком и подбери.",royal_jelly="Молочко: королева пчёл.",
 plantmeat="Листовое мясо: мясоцвет.",wobster_sheller_land="Омар: морская рыбалка у омарьих логов.",
 moon_cap="Лунный гриб: лунный грот.",red_cap="Красные грибы: днём.",green_cap="Зелёные грибы: в сумерках.",blue_cap="Синие грибы: ночью.",
 forgetmelots="Незабудка: сорняк на фермерской земле.",trunk_summer="Хобот: коалослон.",trunk_winter="Хобот: зимний коалослон.",
 nightmarefuel="Топливо: теневые существа.",boneshard="Кости: разбивай скелеты молотком.",
 lightninggoathorn="Рог: вольт-козы в пустыне.",wormlight="Ягода: глубинные черви.",wormlight_lesser="Малая ягода: пещерные источники.",
 batnose="Нос: редкая добыча с летучей мыши.",refined_dust="Пыль: изготовление из пылевых частиц.",
 mandrake="Мандрагора: редкое дикое растение.",milkywhites="Молочный продукт: молочные источники этой версии.",goatmilk="Молоко: заряженная вольт-коза.",
}
local farmfoods={carrot=true,corn=true,potato=true,tomato=true,asparagus=true,eggplant=true,pumpkin=true,watermelon=true,dragonfruit=true,durian=true,garlic=true,onion=true,pepper=true,pomegranate=true}
local function origin(n)
 if origins[n] then return origins[n] end
 local base=n:gsub("_cooked$",""):gsub("_dried$","")
 if base~=n then return (n:match("_cooked$") and "Приготовь: " or "Высуши: ")..name(base)..". "..(origins[base] or (farmfoods[base] and "Выращивается на грядках." or "")) end
 if farmfoods[n] then return "Выращивай из семян на грядках." end
 if n:match("^oceanfish_") then return "Морская рыбалка: вид зависит от места и сезона." end
 return "Источник зависит от версии; смотри название предмета."
end
local function guideResult(pot,list)
 if #list~=4 then return end
 local names,tags={},{}
 for _,v in ipairs(list) do
  local n=aliases[v] or v;local d=cooking.ingredients[n];if not d then return end
  names[n]=(names[n] or 0)+1
  for k,x in pairs(d.tags or {}) do tags[k]=(tags[k] or 0)+x end
 end
 local priority,hit,ties=nil,nil,0
 for n,r in pairs(cooking.recipes[pot] or {}) do
  if type(r.test)=="function" then
   local ok,yes=pcall(r.test,pot,names,tags)
   if not ok then return end
   if yes then
    local pr=r.priority or 0
    if not priority or pr>priority then priority=pr;hit=nil;ties=0 end
    if pr==priority and (r.weight or 1)>0 then hit=r.name or n;ties=ties+1 end
   end
  end
 end
 if ties==1 then return hit end
end
local function exampleFor(pot,n,r)
 local list={}
 for v in (examples[n] or ""):gmatch("%S+") do list[#list+1]=v end
 if guideResult(pot,list)==n then return list end
 local c=r.card_def and r.card_def.ingredients
 if type(c)=="table" then
  local a={};for _,v in ipairs(c) do if type(v)=="table" and type(v[1])=="string" and type(v[2])=="number" and v[2]>=1 and v[2]<=4 then for j=1,math.floor(v[2]) do a[#a+1]=v[1] end end end
  if guideResult(pot,a)==n then return a end
 end
 -- Test small variations of known examples only, never consume game RNG.
 if #list==4 then
  for j=1,4 do for _,v in ipairs({"ice","berries","twigs","carrot","meat","fishmeat","bird_egg","honey","potato","fishmeat_small"}) do
   local a={list[1],list[2],list[3],list[4]};a[j]=v;if guideResult(pot,a)==n then return a end
  end end
 end
end
local function diet(r,n,character)
 local ft=rawget(_G,"FOODTYPE") or {};local t=r.foodtype or ft.GENERIC
 if n=="wetgoop" or not t or r.noprefab or t==ft.ROUGHAGE or t==ft.ELEMENTAL or t==ft.WOOD then return false,"Не обычная еда" end
 if character=="wathgrithr" and t~=ft.MEAT and t~=ft.GOODIES then return false,"Вигфрид: не подходит" end
 if character=="wurt" and t~=ft.VEGGIE and t~=ft.GOODIES and t~=ft.SEEDS and t~=ft.GENERIC then return false,"Вурт: не подходит" end
 if character=="wurt" and t==ft.VEGGIE then return true,"Вурт: ×1.33 сытость" end
 if character=="warly" then return true,"Варли: не повторяй 2 дня" end
 if character=="wormwood" then return true,"Вормвуд: еда не лечит HP" end
 if character=="wanda" then return true,"Ванда: еда не заменяет часы" end
 if character=="wortox" then return true,"Вортокс: обычная еда слабее" end
 if character=="wx78" then return true,"WX-78: устойчив к порче еды" end
 if character=="webber" and r.secondaryfoodtype==ft.MONSTER then return true,"Веббер: переносит монстр-еду" end
 if character=="wathgrithr" then return true,"Вигфрид: подходит по типу" end
 return true,"Обычная еда • базовые значения"
end
local function stack(e)
 local s=e and e.replica and e.replica.stackable
 return s and s:StackSize() or 1
end
local function freshness(e)
 local c=e.components and e.components.perishable
 if c then return c:GetPercent() end
 local ii=e.replica and e.replica.inventoryitem;local cl=ii and ii.classified
 local n=cl and cl.perish and cl.perish:value()
 if n and n>=0 and n<=62 then return n/62 end
 return e:HasTag("spoiled") and .12 or e:HasTag("stale") and .4 or 1
end
local function counts(list)
 local c={};for _,n in ipairs(list) do c[n]=(c[n] or 0)+1 end;return c
end
local function equal(a,b)
 for n,c in pairs(a) do if b[n]~=c then return false end end
 for n,c in pairs(b) do if a[n]~=c then return false end end
 return true
end
local function recipeorder(pot)
 local rs={}
 for n,r in pairs(cooking.recipes[pot] or {}) do
  if type(r.test)=="function" then rs[#rs+1]={n=r.name or n,r=r,p=r.priority or 0} end
 end
 table.sort(rs,function(a,b) if a.p==b.p then return a.n<b.n end;return a.p>b.p end)
 return rs
end
-- Do not call CalculateRecipe: it consumes RNG and can select a random winner.
-- Require exactly one positive-weight result at the highest matching priority.
local function outcome(pot,rs,list)
 local names,tags={},{}
 for _,v in ipairs(list) do
  local n=aliases[v] or v;local d=cooking.ingredients[n]
  if not d then return nil end
  names[n]=(names[n] or 0)+1
  for k,x in pairs(d.tags or {}) do tags[k]=(tags[k] or 0)+x end
 end
 local priority,hit
 for _,a in ipairs(rs) do
  if priority and a.p<priority then break end
  local ok,yes=pcall(a.r.test,pot,names,tags)
  if not ok then return nil end
  if yes then
   priority=a.p
   if (a.r.weight or 1)>0 then
    if hit then return nil end
    hit=a
   end
  end
 end
 if hit and hit.n~="wetgoop" and hit.n~="monsterlasagna" and type(hit.r.hunger)=="number" and type(hit.r.health)=="number" and type(hit.r.sanity)=="number" then return hit end
end
local function capacity(stock,need)
 local n=math.huge
 for k,v in pairs(need) do n=math.min(n,math.floor(((stock[k] and stock[k].count) or 0)/v)) end
 return n==math.huge and 0 or n
end
local function plan(pot,stock,found)
 local rs=recipeorder(pot);local keys={}
 for n in pairs(stock) do keys[#keys+1]=n end
 table.sort(keys,function(a,b)
  local x,y=stock[a],stock[b];if x.cost==y.cost then return a<b end;return x.cost<y.cost
 end)
 local limit=false;local budget=40000
 local path,need,steps={}, {},0
  -- First publish verified cookbook examples that can be made from actual stock.
  -- This gives rare recipes a chance before the bounded general search.
  local function seed(list)
   if #list~=4 then return end
   local need=counts(list);local qty=capacity(stock,need);if qty<1 then return end
   local hit=outcome(pot,rs,list);if not hit then return end
   local cost=0;for n,v in pairs(need) do cost=cost+stock[n].cost*v end
   local prev=found[hit.n];if not prev or math.min(qty,40)>math.min(prev.qty,40) or (math.min(qty,40)==math.min(prev.qty,40) and cost<prev.cost-.001) then found[hit.n]={name=hit.n,r=hit.r,list=list,qty=qty,cost=cost} end
  end
  for i,a in ipairs(rs) do
   local list={};for v in (examples[a.n] or ""):gmatch("%S+") do list[#list+1]=v end;seed(list)
   local c=a.r.card_def and a.r.card_def.ingredients
   if type(c)=="table" then local q={};for _,v in ipairs(c) do if type(v)=="table" and type(v[1])=="string" and type(v[2])=="number" and v[2]>=1 and v[2]<=4 then for j=1,math.floor(v[2]) do q[#q+1]=v[1] end end end;seed(q) end
   if i%12==0 then coroutine.yield() end
  end
  local function visit(depth,first,cost)
   if steps>=budget then limit=true;return end
   if depth==5 then
   steps=steps+1
   local hit=outcome(pot,rs,path)
   if hit then
    local qty=capacity(stock,need);local prev=found[hit.n]
    -- Prefer lower ingredient cost, then more repeatable batches.
    if not prev or math.min(qty,40)>math.min(prev.qty,40) or (math.min(qty,40)==math.min(prev.qty,40) and cost<prev.cost-.001) then
     local list={};for i,n in ipairs(path) do list[i]=n end
     found[hit.n]={name=hit.n,r=hit.r,list=list,qty=qty,cost=cost}
    end
   end
   if steps%160==0 then coroutine.yield() end
   return
  end
  for i=first,#keys do
    if limit then return end
    local n=keys[i]
   if (need[n] or 0)<stock[n].count then
    path[depth]=n;need[n]=(need[n] or 0)+1
    visit(depth+1,i,cost+stock[n].cost)
    need[n]=need[n]-1;if need[n]==0 then need[n]=nil end
   end
  end
 end
 visit(1,1,0);return limit
end

return function(on)
 local p=assert(ThePlayer,"Войди в мир")
 local old=p._mqkitchen
 if old then
  old.active=false;old.options=false
  if old.task then old.task:Cancel() end
  if old.contextTask then old.contextTask:Cancel() end
  for _,w in pairs({old.root,old.panel,old.guidePanel}) do if w and w.inst and w.inst:IsValid() then w:Kill() end end
 end
 p._mqkitchen=nil;p._mq4kitchen=nil;p._mq4kitchenpanel=nil;p._mq4recipeguide=nil
 if not on then return end
 local S={active=false,options=false,done=0,qty=1,heroOnly=true,sort="hunger",page=1,next=0,found={},limit=3,started=0,fridgeCache={},fridgeTried={}}
 local function kitchenerror(e) local log=rawget(_G,"MQ193_LOG");if log then log("Кухня",tostring(e)) else print("Кухня: "..tostring(e)) end end
 p._mqkitchen=S
 local W=require("widgets/widget");local I=require("widgets/image");local T=require("widgets/text");local B=require("widgets/imagebutton")
 local function valid(w) return w and w.inst and w.inst:IsValid() end
 local function inv() return p.replica.inventory end
 local function editing() return rawget(_G,"MW_BP_SCREEN")~=nil end
 local function fitPanel(v,width,height,y)
  local key=v==S.panel and "_mq4kitchenpanel" or "_mq4recipeguide"
  if editing() then return end
  local saved=(rawget(_G,"MW_BP_POS") or {})[key]
  v:SetPosition(saved and saved.x or 0,saved and saved.y or y or 0,0)
  v:SetScale(1,1,1)
  local base,maxFit=1,1
  local ok=pcall(function()
   local sw,sh=TheSim:GetScreenSize();local sc=v:GetWorldScale()
   if type(sw)=="number" and type(sh)=="number" and sc and sc.x and sc.y and sc.x>0 and sc.y>0 then
    maxFit=math.min(sw*.92/(width*sc.x),sh*.86/((height+2*math.abs(y or 0))*sc.y));base=math.min(1,maxFit)
   end
  end)
  if not ok or base<=0 then base,maxFit=1,1 end
  v.MW_bs=base;v.MW_defaultpos={x=0,y=y or 0}
  local m=(rawget(_G,"MW_BP_SCALE") or {})[key] or 1
  m=tonumber(m) or 1;m=math.max(.35,math.min(2.5,m))
  local effective=math.min(base*m,maxFit);v.MW_mult=effective/base;v:SetScale(effective,effective,effective)
  pcall(function()
   local sw,sh=TheSim:GetScreenSize();local sc=v:GetWorldScale();local parent=v.parent;local ps=parent and parent:GetWorldScale()
   if not (sw and sh and sc and ps and sc.x>0 and sc.y>0 and ps.x>0 and ps.y>0) then return end
   local q=v:GetPosition();local bx=math.max(0,(sw*.94-width*sc.x)/(2*ps.x));local by=math.max(0,(sh*.90-height*sc.y)/(2*ps.y))
   local dy=y or 0;v:SetPosition(math.max(-bx,math.min(bx,q.x)),dy+math.max(-by,math.min(by,q.y-dy)),0)
  end)
 end
 local function hud() return ThePlayer==p and p:IsValid() and not p:HasTag("playerghost") and TheFrontEnd:GetActiveScreen()==p.HUD and not editing() and not (p._mqstore and p._mqstore.active) end
 local function rect(w,x,y,a,b,r,g,c,alpha)
  local q=w:AddChild(I("images/global.xml","square.tex"));q:SetPosition(x,y,0);q:ScaleToSize(a,b);q:SetTint(r,g,c,alpha or 1);q:SetClickable(false);return q
 end
 local function txt(w,x,y,size,s,width)
  local t=w:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,math.max(22,size),s));t:SetPosition(x,y,0);t:SetColour(1,.96,.91,1);t:SetClickable(false)
  if width and t.SetRegionSize then
   t._mqFitWidth=width;t._mqFitSize=math.max(22,size)
   local raw=t.SetString;local last,lastwidth,lastsize
   function t:SetString(v)
    v=tostring(v or "");local wide=self._mqFitWidth;local n=self._mqFitSize
    if v==last and wide==lastwidth and n==lastsize then return end
    last,lastwidth,lastsize=v,wide,n
    if self.ResetRegionSize then self:ResetRegionSize() end
    self:SetSize(n);raw(self,v)
    local actual=self:GetRegionSize()
    while type(actual)=="number" and actual>wide and n>18 do n=n-1;self:SetSize(n);actual=self:GetRegionSize() end
    if type(actual)=="number" and actual>wide then
     local short=v
     for _=1,160 do
      if #short==0 then raw(self,"");break end
      short=short:gsub("[^\128-\191][\128-\191]*$","");raw(self,short.."…")
      local measured=self:GetRegionSize();if type(measured)~="number" or measured<=wide then break end
     end
    end
    self:SetRegionSize(wide,self._mqFitSize+10);self:SetHAlign(ANCHOR_MIDDLE)
   end
   t:SetString(s)
  end
  return t
 end
 local stop,close
 local function button(w,x,y,a,b,s,fn)
  local q=w:AddChild(B("images/global.xml","square.tex","square.tex","square.tex"))
  q:SetPosition(x,y,0);q.scale_on_focus=false;q.move_on_click=false;if q.ForceImageSize then q:ForceImageSize(a,b) else q.size_x=a;q.size_y=b;q.image:ScaleToSize(a,b) end;q.image:SetTint(.21,.30,.31,w==S.quick and .84 or 1)
  if q.SetFocusScale then q:SetFocusScale(1,1,1) end;if q.ForceImageSize then q:ForceImageSize(a,b) else q.image:ScaleToSize(a,b) end
  local t=txt(q,0,0,27,s,a-5)
  q:SetOnClick(function()
   if not hud() or p._mqkitchen~=S or not valid(q) then return end
   local ok,e=pcall(fn)
   if not ok then if stop then pcall(stop,"Ошибка кухни") end;if close then pcall(close) end;S.active=false;S.options=false;S.pending=nil;S.job=nil;if S.task then S.task:Cancel();S.task=nil end;if valid(S.panel) then S.panel:Hide() end;S.guideOpen=false;if valid(S.guidePanel) then S.guidePanel:Hide() end;kitchenerror(e) end
  end)
  return q,t
 end
 local function art(w,n,x,y,size)
  local bind=rawget(_G,"MQ4_ICON_BIND")
  if bind then return bind(w,n,x,y,size,"ЕДА") end
  local t=txt(w,x,y,18,"ЕДА",size);return function() end
 end
 local function available(e)
  return e and e:IsValid() and not e:HasTag("burnt") and not e:HasTag("burning") and p:GetDistanceSqToInst(e)<=36
 end
 local function isopen(e)
  return available(e) and e.replica and e.replica.container and e.replica.container:IsOpenedBy(p)
 end
 -- Server component can report other openers. Remote replicas cannot reliably
 -- see another player's open list, so do not claim this is known on guests.
 local function occupiedByOther(e)
  local c=e and e.components and e.components.container
  return c and c.IsOpenedByOthers and c:IsOpenedByOthers(p) or false
 end
 local function anyOpenedPot()
  local i=inv();if not i then return end
  local best,dist
  for key,value in pairs(i:GetOpenContainers() or {}) do local e=type(key)=="number" and value or key
   if e and pots[e.prefab] and isopen(e) then local d=p:GetDistanceSqToInst(e);if not dist or d<dist then best,dist=e,d end end
  end
  return best
 end
 local function openedpot()
  local best,d;local i=inv();if not i then return nil end
  for key,value in pairs(i:GetOpenContainers() or {}) do local e=type(key)=="number" and value or key
   if e and pots[e.prefab] and not occupiedByOther(e) and isopen(e) and e.replica.container:IsEmpty() and not e.replica.container:IsBusy() and (not e.replica.container.IsReadOnlyContainer or not e.replica.container:IsReadOnlyContainer()) then
    local x=p:GetDistanceSqToInst(e);if not d or x<d then best,d=e,x end
   end
  end
  return best
 end
 -- One DST turf tile is four world units. The centre is fixed for the batch.
 local function usable(e)
  return e and e:IsValid() and pots[e.prefab] and not e:HasTag("burnt") and not e:HasTag("burning") and not e:HasTag("INLIMBO") and e.replica and e.replica.container
 end
 -- Closed pots are recipe references, never trusted as empty.
 local function planningpot()
  local opened=openedpot();if opened then return opened end
  local e=S.nearestpot
  if usable(e) and p:GetDistanceSqToInst(e)<=16^2 then
   local c=e.replica.container
   if c:CanBeOpened() and not e:HasTag("donecooking") and c:GetNumSlots()==4 and not c:AcceptsStacks() and (not c.IsReadOnlyContainer or not c:IsReadOnlyContainer()) then
    if not occupiedByOther(e) and (not c:IsOpenedBy(p) or (not c:IsBusy() and c:IsEmpty())) then return e end
   end
  end
 end
 local function nearby(first,x,z,limit,recipe)
  local list,seen={},{}
  local function add(e)
   if not usable(e) or seen[e] then return end
   local ex,ey,ez=e.Transform:GetWorldPosition()
   if (ex-x)^2+(ez-z)^2>16^2 then return end
   local c=e.replica.container
   if c:GetNumSlots()~=4 or c:AcceptsStacks() or (c.IsReadOnlyContainer and c:IsReadOnlyContainer()) or not c:CanBeOpened() or e:HasTag("donecooking") then return end
   if c:IsOpenedBy(p) and (c:IsBusy() or not c:IsEmpty()) then return end
   if occupiedByOther(e) then return end
   if recipe then
    local hit=outcome(e.prefab,recipeorder(e.prefab),recipe.list)
    if not hit or hit.n~=recipe.name then return end
   elseif first and e.prefab~=first.prefab then return end
   seen[e]=true;list[#list+1]=e
  end
  add(first)
  for _,e in ipairs(TheSim:FindEntities(x,0,z,16,nil,{"INLIMBO","burnt","burning","NOCLICK"})) do add(e) end
  table.sort(list,function(a,b)
   if a==b then return false elseif a==first then return true elseif b==first then return false end
   local da,db=p:GetDistanceSqToInst(a),p:GetDistanceSqToInst(b)
   if da==db then return a.GUID<b.GUID end;return da<db
  end)
  while #list>limit do table.remove(list) end
  return list
 end
 local function sources(onlyCarried)
  local rows,stock,seen={},{},{}
  local function add(c,kind)
   if not c then return end
   for slot,e in pairs(c:GetItems() or {}) do
    if type(slot)=="number" and e and e:IsValid() and not seen[e] and cooking.ingredients[aliases[e.prefab] or e.prefab] and e.prefab~="spoiled_food" then
     local ii=e.replica.inventoryitem
     if not ii or not ii.IsLockedInSlot or not ii:IsLockedInSlot() then
      seen[e]=true
      local f=freshness(e);local n=e.prefab;local d=cooking.ingredients[aliases[n] or n];local tags=d and d.tags or {}
      local cost=.7+f*.4+(tags.meat or 0)*.25+(tags.fish or 0)*.4
      if n=="ice" or n=="berries" or n=="twigs" then cost=cost-.35 end
      if n=="butter" or n=="royal_jelly" or n=="mandrake" or n=="dragonfruit" or n=="goatmilk" then cost=cost+4 end
      rows[#rows+1]={c=c,kind=kind,slot=slot,e=e,f=f}
      local q=stock[n] or {count=0,cost=cost};q.count=q.count+stack(e);q.cost=math.min(q.cost,cost);stock[n]=q
     end
    end
   end
  end
  local i=inv();if not i then return rows,stock end
  add(i,"inv");add(i:GetOverflowContainer(),"bag")
  for k,v in pairs(i:GetOpenContainers() or {}) do
   local e=type(k)=="number" and v or k
   if e and e.prefab and fridges[e.prefab] and isopen(e) then
    local c=e.replica.container
    if not c.IsReadOnlyContainer or not c:IsReadOnlyContainer() then
 local snapshot={};for _,item in pairs(c:GetItems() or {}) do if item and item:IsValid() and cooking.ingredients[aliases[item.prefab] or item.prefab] and item.prefab~="spoiled_food" then snapshot[item.prefab]=(snapshot[item.prefab] or 0)+stack(item) end end
 if not c:IsBusy() then S.fridgeCache[e]={items=snapshot,at=GetTime()} end
 if not onlyCarried then add(c,"fridge") end
end
   end
  end
  return rows,stock
 end
 local function planningSources()
 local rows,stock=sources(false);local now=GetTime()
 for e,q in pairs(S.fridgeCache) do
  if not e:IsValid() or now-q.at>120 then S.fridgeCache[e]=nil
  elseif not isopen(e) and p:GetDistanceSqToInst(e)<=16^2 then
   for n,v in pairs(q.items) do local old=stock[n] or {count=0,cost=1.5};old.count=old.count+v;stock[n]=old end
  end
 end
 return rows,stock
end
local function signature(pot,stock)
  local a={};for n,v in pairs(stock) do a[#a+1]=n.."="..v.count end;table.sort(a)
  return tostring(pot.prefab)..":"..table.concat(a,",")
 end
 local function potslots(e)
  local c=e.replica.container;local list={}
  for i=1,4 do local q=c:GetItemInSlot(i);if q then list[#list+1]=q.prefab end end
  return list
 end
 local root=p.HUD:AddChild(W("KitchenAnchor"));S.root=root
 root:SetHAnchor(ANCHOR_LEFT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0)
 local w=root:AddChild(W("KitchenQuick"));w:SetPosition(154,-367,0);w.MW_bs=.84;w:SetScale(w.MW_bs,w.MW_bs,w.MW_bs);w._mq4present=true;p._mq4kitchen=w;S.quick=w
 rect(w,0,-6,190,88,.07,.105,.115,.88);rect(w,0,36,190,2,.67,.77,.62,.86)
 art(w,"cookpot",-65,12,42)
 local mainstatus=txt(w,0,-22,21,"Кухня",186)
 local stage=txt(w,0,-44,18,"",186);stage:Hide()
 S.progressbar=rect(w,-93,-58,1,3,.65,.83,.68,1);S.progressbar:Hide()
 local panel=p.HUD:AddChild(W("KitchenOptions"));S.panel=panel
 panel:SetHAnchor(ANCHOR_MIDDLE);panel:SetVAnchor(ANCHOR_MIDDLE);panel:SetScaleMode(SCALEMODE_PROPORTIONAL);p._mq4kitchenpanel=panel;panel._mq4present=false;fitPanel(panel,600,450,22);panel:Hide()
 -- One compact three-row recipe browser, no full-screen blocker.
 rect(panel,0,-22,600,450,.065,.095,.105,.98);rect(panel,0,201,600,3,.69,.78,.62,1)
 rect(panel,-151,8,278,194,.13,.19,.20,.92);rect(panel,148,3,294,194,.13,.19,.20,.92)
 local heroButton,heroText
  heroButton,heroText=button(panel,-184,163,190,42,"Мой герой",function() S.heroOnly=not S.heroOnly;heroText:SetString(S.heroOnly and "Мой герой" or "Все блюда");S.order=nil;S.selected=nil;S.choice=nil;S.page=1;if S.refresh then S.refresh() end end)
 local info=txt(panel,0,126,21,"Подойди к свободному казану",580)
 local empty1=txt(panel,-151,55,22,"",270);local empty2=txt(panel,-151,22,18,"",270);local empty3=txt(panel,-151,-8,18,"",270)
 local selectname=txt(panel,148,79,23,"Выбери блюдо",286)
 local setart=art(panel,"cookpot",148,37,43)
 local ingredients=txt(panel,148,-1,18,"",288)
 local ingredients2=txt(panel,148,-25,18,"",288)
 local stats=txt(panel,148,-49,19,"",288)
 local quantity=txt(panel,148,-74,22,"Порций: 1",288)
 local status=txt(panel,0,-221,22,"",582)
 local refresh,select,open,start,schedule,guideOpen,guideClose
 local function say(s)
  mainstatus:SetString(S.options and "Выбор блюда" or s);status:SetString(s)
 end
 local function sleep() if S.task then S.task:Cancel();S.task=nil end end
 close=function() S.options=false;panel._mq4present=false;panel:Hide();if not S.active then sleep();S.job=nil;S.sig=nil;S.pot=nil;S.found={};S.selected=nil;S.choice=nil;S.order=nil;mainstatus:SetString("Кухня") end end
 button(panel,252,163,80,42,"×",close)
 local _,quicktext=button(w,24,12,116,45,"Откр.",function() if S.active then stop("Остановлено") elseif S.options then close() else if guideClose then guideClose() end;open() end end)
 local guidebutton=button(w,24,-50,154,40,"Рецепты",function() if guideOpen then guideOpen() end end);guidebutton:Hide()
 local sortlabels={{"hunger","Сытость"},{"health","Здоровье"},{"sanity","Рассудок"},{"qty","Кол-во"}}
 local si=1;local sorttext
 local _,sl=button(panel,-15,163,166,42,sortlabels[1][2],function()
  si=si%#sortlabels+1;S.sort=sortlabels[si][1];S.page=1;S.order=nil;sorttext:SetString(sortlabels[si][2]);refresh()
 end);sorttext=sl
 local cards={}
 for j=1,3 do
  local idx=j;local cy=77-(j-1)*54
  local q,t=button(panel,-151,cy,270,49,"",function() local n=S.display and S.display[idx];if n then select(n) end end)
  t:SetPosition(20,9,0);t._mqFitWidth=210;t._mqFitSize=24;t:SetSize(24);if t.SetRegionSize then t:SetRegionSize(210,34) end
  local a=art(q,"cookpot",-110,0,37)
  local detail=txt(q,20,-13,18,"",210)
  cards[j]={q=q,t=t,a=a,d=detail}
 end
 local pagetxt=txt(panel,-151,-83,21,"1 / 1")
 button(panel,-252,-83,67,43,"‹",function() S.page=math.max(1,S.page-1);refresh() end)
 button(panel,-50,-83,67,43,"›",function() S.page=S.page+1;refresh() end)
 local function changeqty(delta,max)
  local x=S.choice or S.found[S.selected];if not x then return end
  local cap=math.min(40,x.qty)
  S.qty=math.max(1,math.min(cap,max and cap or S.qty+delta));refresh()
 end
 button(panel,28,-109,53,42,"−5",function() changeqty(-5) end)
 button(panel,88,-109,53,42,"−1",function() changeqty(-1) end)
 button(panel,148,-109,62,42,"Макс.",function() changeqty(0,true) end)
 button(panel,208,-109,53,42,"+1",function() changeqty(1) end)
 button(panel,268,-109,53,42,"+5",function() changeqty(5) end)
 local nextpreview=0;local previewpots=0
 local potButtons={}
 txt(panel,-151,-123,23,"Число казанов",280)
 for j,n in ipairs({1,3,6}) do
  local count=n
  local q=button(panel,-247+(j-1)*95,-163,88,44,tostring(n),function() S.limit=count;nextpreview=0;refresh() end)
  potButtons[n]=q
 end
 local gobutton,go=button(panel,148,-182,284,44,"Готовить",function() if S.choice or S.found[S.selected] then start() else say("Сначала выбери доступное блюдо") end end)
 local potinfo=txt(panel,148,-145,20,"Казаны: —",290)
 local function sortval(a) return S.sort=="qty" and a.qty or (tonumber(a.r[S.sort]) or 0) end
 refresh=function()
  if not S.options then return end
  for n,b in pairs(potButtons) do b.image:SetTint(n==S.limit and .29 or .21,n==S.limit and .49 or .30,n==S.limit and .35 or .31,1) end
  local list,new,seen={}, {}, {}
  for _,n in ipairs(S.order or {}) do local x=S.found[n];if x and (not S.heroOnly or diet(x.r,x.name,p.prefab)) then list[#list+1]=x;seen[n]=true end end
  for n,x in pairs(S.found) do if not seen[n] and (not S.heroOnly or diet(x.r,x.name,p.prefab)) then new[#new+1]=x end end
  table.sort(new,function(a,b) local x,y=sortval(a),sortval(b);if x==y then return a.name<b.name end;return x>y end)
  for _,x in ipairs(new) do list[#list+1]=x end
  if not S.job then table.sort(list,function(a,b) local x,y=sortval(a),sortval(b);if x==y then return a.name<b.name end;return x>y end) end
   S.order={};for j,x in ipairs(list) do S.order[j]=x.name end
  local pages=math.max(1,math.ceil(#list/#cards));S.page=math.max(1,math.min(pages,S.page));pagetxt:SetString(S.page.." / "..pages)
  S.display={}
  for j,c in ipairs(cards) do
   local x=list[(S.page-1)*#cards+j]
   if x and S.selected==x.name and S.choice then x=S.choice end
   if x then
    c.q:Show();S.display[j]=x.name;c.t:SetString(name(x.name));c.a(x.name);c.d:SetString("До "..math.min(40,x.qty).." • "..math.floor(sortval(x)))
    c.q.image:SetTint(x.name==S.selected and .32 or .17,x.name==S.selected and .46 or .25,x.name==S.selected and .36 or .26,1)
   else c.q:Hide() end
  end
  if #list==0 then
   empty1:SetString(S.job and "Подбираю рецепты" or "Нет подходящих блюд")
   empty2:SetString((S.stockCount or 0)<4 and "Нужно 4 ингредиента" or "Проверь состав продуктов")
   empty3:SetString("Открой холодильник")
   empty1:Show();empty2:Show();empty3:Show()
  else empty1:Hide();empty2:Hide();empty3:Hide() end
  local x=(S.choice or S.found[S.selected])
  if not x then selectname:SetString("Выбери блюдо");setart("cookpot");ingredients:SetString("");ingredients2:SetString("");stats:SetString("");quantity:SetString("Порций: —");potinfo:SetString("Казаны: "..S.limit);go:SetString("Готовить");gobutton.image:SetTint(.27,.20,.27,1);return end
  gobutton.image:SetTint(.30,.43,.35,1)
  S.qty=math.max(1,math.min(40,x.qty,S.qty))
  selectname:SetString(name(x.name));setart(x.name)
  ingredients:SetString(name(x.list[1]).." + "..name(x.list[2]))
  ingredients2:SetString(name(x.list[3]).." + "..name(x.list[4]))
  stats:SetString(string.format("Зд %+g  Еда %+g  Расс %+g",x.r.health,x.r.hunger,x.r.sanity))
  quantity:SetString("Готовок: "..S.qty.." / "..math.min(40,x.qty))
  if GetTime()>=nextpreview and S.pot then local px,py,pz=p.Transform:GetWorldPosition();previewpots=#nearby(S.pot,px,pz,S.limit,x);nextpreview=GetTime()+.6 end
  potinfo:SetString("Казаны: "..previewpots.." / "..S.limit);go:SetString("Готовить ×"..S.qty)
 end
 S.refresh=refresh
  select=function(n) local x=S.found[n];if not x then return end;S.selected=n;S.choice=x;S.qty=1;nextpreview=0;refresh() end
 open=function()
  if not S.near then return end
  if S.active then say("Сначала останови готовку");return end
  if guideClose then guideClose() end
  local f=p._mq7;if f and f.farmoptions then say("Закрой панель огорода");return end
  S.stockCount=0;S.stockKinds=0;S.options=true;panel._mq4present=true;mainstatus:SetString("Выбор блюда");status:SetString("");panel:Show();fitPanel(panel,600,450,22);S.nextstock=0;S.nextview=0;S.infomsg=nil;S.sig=nil;S.job=nil;S.found={};S.selected=nil;S.choice=nil;S.order=nil;S.page=1;nextpreview=0;refresh();if schedule then schedule() end
 end
 -- Recipe book opens only while the player has a real pot container open.
 local guide=p.HUD:AddChild(W("KitchenRecipeGuide"));S.guidePanel=guide
 guide:SetHAnchor(ANCHOR_MIDDLE);guide:SetVAnchor(ANCHOR_MIDDLE);guide:SetScaleMode(SCALEMODE_PROPORTIONAL);p._mq4recipeguide=guide;guide._mq4present=false;fitPanel(guide,640,420,40);guide:Hide()
 rect(guide,0,0,640,420,.065,.095,.105,.98);rect(guide,0,208,640,3,.69,.78,.62,1)
 rect(guide,-163,8,296,270,.13,.19,.20,.93);rect(guide,158,8,302,270,.13,.19,.20,.93)
 txt(guide,-180,184,30,"Рецепты",270)
 local gRefresh,gSelect
 local gRows,gSelected,gPage,gFilter,gPot,gMode,gIngredient={},nil,1,1,"cookpot",1,1
 local gCache={};local variant=1;local variantCache={};local variantText
 local effectNotes={jellybean="Постепенное восстановление здоровья",jellybeans="Постепенное восстановление здоровья",sweettea="Постепенное восстановление рассудка",voltgoatjelly="Электрические атаки",glowberrymousse="Временно освещает окружение",frogfishbowl="Защита от намокания",dragonchilisalad="Временно согревает",gazpacho="Временно охлаждает",nightmarepie="Обмен долей здоровья и рассудка",potatosouffle="Блюдо Варли, без особого эффекта",monstertartare="Отрицательные эффекты монстр-еды",monsterlasagna="Отрицательные эффекты монстр-еды",batnosehat="Предмет экипировки, не блюдо",beefalofeed="Корм для бифало",beefalotreat="Лакомство для бифало",dustmeringue="Корм для пылевого мотылька",wetgoop="Неудачная готовка"}
 local gFilters={"Все","Мой герой","Здоровье","Сытость","Рассудок"}
 local filtertext,modetext
 local _,ftext=button(guide,58,184,150,40,gFilters[1],function() gFilter=gFilter%#gFilters+1;filtertext:SetString(gFilters[gFilter]);gPage=1;gSelected=nil;gRefresh() end);filtertext=ftext
 local _,mtext=button(guide,205,184,124,40,"Все казаны",function() gMode=gMode%2+1;modetext:SetString(gMode==1 and "Все казаны" or "Этот казан");gPage=1;gSelected=nil;gRefresh() end);modetext=mtext
 guideClose=function() S.guideOpen=false;guide._mq4present=false;guide:Hide() end
 button(guide,294,184,43,40,"×",guideClose)
 local caption=txt(guide,0,145,20,"",620)
 local gCards={}
 for j=1,4 do
  local idx=j;local cy=104-(j-1)*56
  local q,t=button(guide,-163,cy,286,50,"",function() local row=gRows[(gPage-1)*4+idx];if row then gSelect(row) end end)
  t:SetPosition(17,8,0);t._mqFitWidth=232;t._mqFitSize=24;t:SetSize(24);if t.SetRegionSize then t:SetRegionSize(232,34) end
  local set=art(q,"cookpot",-117,0,36);local sub=txt(q,17,-14,18,"",232)
  gCards[j]={q=q,t=t,set=set,sub=sub}
 end
 local gp=txt(guide,-163,-142,22,"1/1",134)
 button(guide,-274,-142,66,42,"‹",function() gPage=math.max(1,gPage-1);gRefresh() end)
 button(guide,-52,-142,66,42,"›",function() gPage=gPage+1;gRefresh() end)
 local dish=txt(guide,158,112,23,"Выбери рецепт",292)
 local dishicon=art(guide,"cookpot",158,72,48)
 local values=txt(guide,158,40,19,"",294)
 local special=txt(guide,158,12,18,"",294)
 local diettext=txt(guide,158,-15,18,"",294)
 local ingredientText=txt(guide,158,-42,19,"",294)
 local origin1=txt(guide,158,-103,18,"",292)
 local origin2=txt(guide,158,-126,18,"",292)
 local footer=txt(guide,0,-184,19,"Нажми ингредиент • где добыть",618)
 local ingButtons={}
 local function wrap(s,max)
   local function len(v) local _,n=v:gsub("[^\128-\191]","");return n end
   local a,b="",""
  for word in tostring(s or ""):gmatch("%S+") do
   if len(a)+len(word)+1<=max or a=="" then a=a..(a=="" and "" or " ")..word else b=b..(b=="" and "" or " ")..word end
  end
  return a,b
 end
 local function ingredientInfo()
  local row=gSelected
  local list=row and row.example
  if not list then origin1:SetString("");origin2:SetString("");ingredientText:SetString("Пример не подтверждён");return end
  local n=list[gIngredient];if not n then return end
  local _,stock=sources();local need=counts(list);local have=stock[n] and stock[n].count or 0
  ingredientText:SetString(name(n).." • "..have.."/"..(need[n] or 1))
  ingredientText:SetColour(have>=(need[n] or 1) and .70 or 1,have>=(need[n] or 1) and .94 or .68,.76,1)
  local a,b=wrap(origin(n),33);origin1:SetString(a);origin2:SetString(b)
  for j,v in ipairs(ingButtons) do v.q.image:SetTint(j==gIngredient and .32 or .21,j==gIngredient and .46 or .30,.31,1) end
 end
 for j=1,4 do
  local idx=j;local q,t=button(guide,49+(j-1)*73,-72,65,46,"",function() gIngredient=idx;ingredientInfo() end)
  local set=art(q,"cookpot",0,0,38);ingButtons[j]={q=q,set=set};q:Hide()
 end
 local function applyExample(row)
  for j,v in ipairs(ingButtons) do if row.example then v.set(row.example[j]);v.q:Show() else v.q:Hide() end end
  if variantText then variantText:SetString(row.example and ("Вариант "..variant.." • ›") or "Нет примера") end
  ingredientInfo()
 end
 local _,vt=button(guide,158,-154,266,35,"Вариант 1 • ›",function()
  local row=gSelected;if not row or not row.example then return end
  local key=row.pot..":"..row.n
  local a=variantCache[key]
  if not a then
   a={row.example}
   local seen={}
   local function sig(list) local x={list[1],list[2],list[3],list[4]};table.sort(x);return table.concat(x,"|") end
   seen[sig(row.example)]=true
   local checked=0;local first=row.example
   for j=4,1,-1 do
    for _,v in ipairs({"ice","berries","twigs","carrot","meat","fishmeat","bird_egg","honey","potato","fishmeat_small"}) do
     local x={first[1],first[2],first[3],first[4]};x[j]=v;local id=sig(x)
     if not seen[id] then
      seen[id]=true;checked=checked+1
      if guideResult(row.pot,x)==row.n then a[#a+1]=x end
     end
     if #a>=3 or checked>=36 then break end
    end
    if #a>=3 or checked>=36 then break end
   end
   variantCache[key]=a
  end
  if #a<=1 then variantText:SetString("Других в выборке нет");return end
  variant=variant%#a+1;row.example=a[variant];gIngredient=1;applyExample(row)
 end);variantText=vt
 local function num(v) return type(v)=="number" and string.format("%+g",v) or "—" end
 local function rowDiet(row)
  return diet(row.r,row.n,p.prefab)
 end
 gSelect=function(row)
  gSelected=row;gIngredient=1;variant=1;dish:SetString(name(row.n));dishicon(row.n)
  for j,c in ipairs(gCards) do local other=gRows[(gPage-1)*4+j];local active=other and other.n==row.n;c.q.image:SetTint(active and .32 or .17,active and .46 or .25,active and .36 or .26,1) end
  local r=row.r;values:SetString("Зд "..num(r.health).."  Сыт "..num(r.hunger).."  Расс "..num(r.sanity))
  local ok,note=rowDiet(row);diettext:SetString(note);diettext:SetColour(ok and .70 or 1,ok and .93 or .50,ok and .76 or .43,1)
  local per=type(r.perishtime)=="number" and TUNING.TOTAL_DAY_TIME and r.perishtime/TUNING.TOTAL_DAY_TIME
  local line=(row.exclusive and "Казан Варли" or row.pot=="archive_cookpot" and "Архивный казан" or "Обычный казан")
  if per and per<1000 then line=line..string.format(" • %.1f д",per) elseif per then line=line.." • долгий срок" elseif r.perishtime==nil then line=line.." • без срока" end
  special:SetString(line)
  local key=row.pot..":"..row.n
  if gCache[key]==nil then gCache[key]=exampleFor(row.pot,row.n,r) or false end
  row.example=gCache[key] or nil
  applyExample(row)
  local effect=effectNotes[row.n] or (type(r.oneat_desc)=="string" and r.oneat_desc or nil)
  footer:SetString(effect or "Нажми ингредиент • где добыть")
 end
 gRefresh=function()
  local rows,seen={},{}
  local pot=anyOpenedPot();if not pot then guideClose();return end
  gPot=pot.prefab
  local order=gMode==2 and {gPot} or {"cookpot","portablecookpot","archive_cookpot"}
  for _,pf in ipairs(order) do
   for n,r in pairs(cooking.recipes[pf] or {}) do
    if not seen[n] and type(r.test)=="function" then
     seen[n]=true
     local row={n=n,r=r,pot=pf,exclusive=pf=="portablecookpot" and not (cooking.recipes.cookpot or {})[n]}
     if gFilter~=2 or rowDiet(row) then rows[#rows+1]=row end
    end
   end
  end
  local metric=({"","","health","hunger","sanity"})[gFilter]
  table.sort(rows,function(a,b)
   if metric~="" then local av,bv=tonumber(a.r[metric]) or -999,tonumber(b.r[metric]) or -999;if av~=bv then return av>bv end end
   return name(a.n)<name(b.n)
  end)
  local prior=gSelected and gSelected.n;gRows=rows;local pages=math.max(1,math.ceil(#rows/4));gPage=math.max(1,math.min(pages,gPage))
  gp:SetString(gPage.."/"..pages);caption:SetString(#rows.." рецептов • "..(STRINGS.NAMES[p.prefab:upper()] or p.prefab))
  for j,c in ipairs(gCards) do
   local row=rows[(gPage-1)*4+j]
   if row then
    c.q:Show();c.set(row.n);c.t:SetString(name(row.n))
    local ok=rowDiet(row);c.sub:SetString((row.exclusive and "Варли • " or "")..(ok and "Подходит" or "Не подходит"))
   else c.q:Hide() end
  end
  local first=rows[(gPage-1)*4+1]
  if prior then for j=(gPage-1)*4+1,math.min(#rows,gPage*4) do if rows[j].n==prior then first=rows[j];break end end end
  if first then gSelect(first) else gSelected=nil;variantText:SetString("Нет примера");dish:SetString("Нет подходящих блюд");dishicon("cookpot");for _,q in ipairs({values,special,diettext,ingredientText,origin1,origin2}) do q:SetString("") end;for _,v in ipairs(ingButtons) do v.q:Hide() end end
 end
 guideOpen=function()
  if S.guideOpen then guideClose();return end
  if S.active or not anyOpenedPot() then return end
  if S.options then close() end
  S.guideOpen=true;guide._mq4present=true;guide:Show();fitPanel(guide,640,420,40);gPage=1;gSelected=nil;gRefresh()
 end
 local function idle(pc)
  if not pc or not pc:IsEnabled() or pc:IsBusy() or pc:IsDoingOrWorking() or pc.directwalking or pc.dragwalking or pc.placer or pc.deployplacer or p:GetBufferedAction() or p:HasTag("moving") then return false end
  local i=inv();if not i or i:GetActiveItem() or i:IsHeavyLifting() or (i.classified and i.classified.IsBusy and i.classified:IsBusy()) then return false end
  return not (p.replica.rider and p.replica.rider:IsRiding())
 end
 local function danger()
  if p:HasTag("attack") or p:HasTag("playerghost") then return true end
  local c=p.replica.combat;local e=c and c:GetTarget()
  return e and e:IsValid() and p:GetDistanceSqToInst(e)<=36 and e.replica and e.replica.combat and e.replica.combat:GetTarget()==p
 end
 local function scene(pc,e,kind)
  if not pc.GetSceneItemControllerAction then return false end
  local l,r=pc:GetSceneItemControllerAction(e)
  local a,right
  if l and l.action==kind and l.target==e then a=l elseif r and r.action==kind and r.target==e then a=r;right=true end
  if not a then return false end
  if pc.ismastersim then pc:DoAction(a)
elseif p:GetDistanceSqToInst(e)>16 and RPC.LeftClick then
 local x,y,z=e.Transform:GetWorldPosition();local platform
 if pc.GetPlatformRelativePosition then
  local ok,pl,rx,rz=pcall(pc.GetPlatformRelativePosition,pc,x,z)
  if ok and type(rx)=="number" and type(rz)=="number" then platform,x,z=pl,rx,rz end
 end
 SendRPCToServer(RPC.LeftClick,kind.code,x,z,e,true,0,true,kind.mod_name,platform,platform~=nil)
elseif right and RPC.ControllerAltActionButton then SendRPCToServer(RPC.ControllerAltActionButton,kind.code,e,true,true,kind.mod_name)
  elseif not right and RPC.ControllerActionButton then SendRPCToServer(RPC.ControllerActionButton,kind.code,e,true,true,kind.mod_name)
  else return false end
  return true
 end
 local function total(i,n)
  local count=0
  local function add(c)
   if c then for _,e in pairs(c:GetItems() or {}) do if e and e:IsValid() and e.prefab==n then count=count+stack(e) end end end
  end
  add(i);add(i:GetOverflowContainer());return count
 end
 local progress
  local function canReceive(i,n)
   if not i:IsFull() then return true end
   local function room(c)
    if not c then return false end
    if c.IsFull and not c:IsFull() then return true end
    for _,e in pairs(c:GetItems() or {}) do
     local st=e and e:IsValid() and e.prefab==n and e.replica and e.replica.stackable
     if st and st.IsFull and not st:IsFull() then return true end
    end
    return false
   end
   return room(i) or room(i:GetOverflowContainer())
  end
  local function waiting(now,msg)
   if S.waitReason~=msg then S.waitReason=msg;S.waitSince=now end
   if now-(S.waitSince or now)>45 then stop(msg.." • время ожидания вышло");return end
   progress(msg)
  end
  local function working()
  local n=0
  for _,j in ipairs(S.work or {}) do if j.phase=="cooking" or j.phase=="ready" then n=n+1 end end
  return n
 end
 progress=function(msg)
  local n=working();local summary=S.done.."/"..S.target.." • "..n.."/"..#S.work
  if S.lastsummary~=summary then S.lastsummary=summary;mainstatus:SetString(summary) end
  if S.laststage~=msg then S.laststage=msg;status:SetString(msg);stage:SetString(msg);stage:Show() end
  if S.progressbar and S.lastbar~=S.done then S.lastbar=S.done;local a=math.max(1,186*S.done/math.max(1,S.target));S.progressbar:ScaleToSize(a,3);S.progressbar:SetPosition(-93+a/2,-58,0);S.progressbar:Show() end
 end
 stop=function(msg)
  S.active=false;S.pending=nil;S.job=nil;S.next=0;S.paused=nil;S.focus=nil;S.fridgeFocus=nil;S.fridgeTried={};S.noFood=nil;S.idleSince=nil;S.waitReason=nil;S.waitSince=nil
  quicktext:SetString("Откр.");stage:SetString("");stage:Hide();S.progressbar:Hide();S.progressbar:ScaleToSize(1,3);S.progressbar:SetPosition(-92.5,-58,0);S.lastbar=nil;say(msg or "Остановлено");if not S.options then sleep();S.work=nil;S.recipe=nil;S.need=nil end
 end
 start=function()
  if S.active then return end
  if p._mqpause then say("Сними общую паузу");return end
  local gate=rawget(_G,"MQ44_ALLOW");if gate then local ok,why=gate(p,"kitchen",false);if not ok then say(why or "Другая задача");return end end
  if danger() then say("Сначала закончи бой");return end
  local farm=p._mq7;if farm and (farm.tilling or farm.farmoptions or ((farm.farmmode or 0)>0 and not farm.smartidle)) then say("Останови огород");return end
  local auto=p._mq178r
  if auto and auto.fishing and auto.fishing.active then say("Останови рыбалку");return end
  local pot=planningpot();local x=(S.choice or S.found[S.selected])
  if not pot or not x or not S.pot or pot.prefab~=S.pot.prefab then say("Подойди к казану и выбери блюдо");return end
   if S.heroOnly and not diet(x.r,x.name,p.prefab) then say("Блюдо не подходит герою");return end
  if not idle(p.components.playercontroller) then say("Освободи руки и остановись");return end
  S.qty=math.max(1,math.min(40,math.floor(tonumber(S.qty) or 1)))
  if S.limit~=1 and S.limit~=3 and S.limit~=6 then S.limit=3 end
  local _,stock=planningSources();local qty=capacity(stock,counts(x.list))
  if qty<S.qty then S.sig=nil;say("Запасы изменились");return end
  local r=outcome(pot.prefab,recipeorder(pot.prefab),x.list)
  if not r or r.n~=x.name then S.sig=nil;say("Рецепт изменился");return end
  local px,py,pz=p.Transform:GetWorldPosition()
  local list=nearby(pot,px,pz,math.min(S.qty,S.limit),x)
  if #list==0 then say("Нет свободных казанов");return end
  S.work={};for _,e in ipairs(list) do S.work[#S.work+1]={e=e,phase="idle",loaded={},used=false} end
  S.waitReason=nil;S.waitSince=nil;S.lastsummary=nil;S.laststage=nil;S.lastbar=nil;S.fridgeTried={};S.fridgeFocus=nil;S.fetchFailures=0;S.noFood=nil;S.ax,S.az=px,pz;S.active=true;S.done=0;S.started=0;S.target=S.qty;S.recipe=x;S.need=counts(x.list);S.pending=nil;S.focus=nil;S.next=GetTime()+.2;S.job=nil;S.paused=nil
  close();quicktext:SetString("Стоп");progress("начинаю")
 end
 local function checkpending(now,i)
  local q=S.pending
  if not q then return false end
  if q.kind=="fridgeopen" or q.kind=="fetch" then
 local e=q.fridge;local c=e and e:IsValid() and e.replica and e.replica.container
 local yes=false
 if q.kind=="fridgeopen" then yes=c and isopen(e) and not c:IsBusy()
 else yes=total(i,q.name)>q.before end
 if yes then S.pending=nil;S.next=now+.2;S.waitSince=nil;S.waitReason=nil;S.fetchFailures=0;return true end
 if not c or now>=q.deadline then
  S.pending=nil;S.next=now+.4
  if q.kind=="fetch" then if q.optional then S.fridgeFocus=nil;S.fridgeTried={};return true end;stop("Перенос продуктов не подтверждён • проверь сумку");return true end
  if e then S.fridgeTried[e]=true end;S.fridgeFocus=nil
 end
 return true
end
local j=q.job;local e=j.e;local c=usable(e) and e.replica.container
  if not c then stop("Казан недоступен • проверь блюда");return true end
  if occupiedByOther(e) then stop("Казан открыт другим игроком");return true end
  if c.IsReadOnlyContainer and c:IsReadOnlyContainer() then stop("Казан только для чтения");return true end
  local yes=false
  if q.kind=="move" then
   if not isopen(e) then
 j.reopens=(j.reopens or 0)+1
 if j.reopens>3 then stop("Казан постоянно закрывается • проверь расстояние");return true end
 j.reconcile=q.expected;S.pending=nil;S.next=now+.35;S.focus=j;return true
end
   if c:IsBusy() or (i.classified and i.classified.IsBusy and i.classified:IsBusy()) then
    if now>=q.deadline then stop("Перенос не подтверждён") end;return true
   end
   local cur=counts(potslots(e))
   yes=equal(cur,q.expected)
   if yes then j.loaded=q.expected;j.reopens=0
   elseif not equal(cur,j.loaded) then stop("Содержимое казана изменилось");return true end
  elseif q.kind=="cook" then
   yes=e:HasTag("donecooking") or (not c:CanBeOpened() and not occupiedByOther(e))
   if yes then
    j.phase="cooking";j.used=true;j.deadline=now+math.max(180,(S.recipe.r.cooktime or 1)*120)
    S.started=S.started+1;S.focus=nil
   end
  elseif q.kind=="harvest" then
   yes=not e:HasTag("donecooking") and total(i,S.recipe.name)>q.before
   if yes then
    S.done=S.done+1;j.phase="idle";j.loaded={};j.reopens=0;S.focus=nil
    if S.done>=S.target then stop("Готово: "..S.done.."/"..S.target);return true end
   end
  elseif q.kind=="open" then
   yes=isopen(e) and not c:IsBusy()
   if yes then
    local cur=counts(potslots(e))
if j.reconcile then
 if equal(cur,j.reconcile) then j.loaded=j.reconcile;j.reopens=0 elseif not equal(cur,j.loaded) then stop("Содержимое казана изменилось");return true end
 j.reconcile=nil
end
if not equal(cur,j.loaded) then
     if next(j.loaded) then stop("Содержимое казана изменилось");return true end
     j.phase="skip";S.focus=nil
    else j.phase="fill" end
   end
  end
  if yes then S.pending=nil;S.next=now+.12
  elseif now>=q.deadline then
   if q.kind=="open" and not next(j.loaded) and not j.reconcile then j.phase="skip";S.focus=nil;S.pending=nil;S.next=now+.4
   else stop("Нет подтверждения • проверь казаны") end
  end
  return true
 end
 local function choose(phase,unused)
  local best,d
  for _,j in ipairs(S.work) do
   if j.phase==phase and (not unused or not j.used) and usable(j.e) then
    local x=p:GetDistanceSqToInst(j.e);if not d or x<d then best,d=j,x end
   end
  end
  return best
 end
 local function approachdeadline(e,now)
  return now+math.max(12,math.min(30,8+math.sqrt(p:GetDistanceSqToInst(e))*1.2))
 end
 local function staged(i,j)
 for n,count in pairs(S.need) do if total(i,n)<count-(j.loaded[n] or 0) then return false end end;return true
end
local function fridgeUsable(e)
 if not e or not e:IsValid() or not fridges[e.prefab] or e:HasTag("burnt") or e:HasTag("burning") or occupiedByOther(e) then return false end
 local x,y,z=e.Transform:GetWorldPosition();if (x-S.ax)^2+(z-S.az)^2>16^2 then return false end
 local c=e.replica and e.replica.container;return c and c:CanBeOpened() and (not c.IsReadOnlyContainer or not c:IsReadOnlyContainer())
end
local function stageFood(now,i,pc,j)
 local ready=staged(i,j)
 local function leave()
  S.fridgeFocus=nil;S.fridgeTried={}
  if S.waitReason=="жду холодильник" or S.waitReason=="освободи сумку для ингредиентов" or S.waitReason=="Не хватает продуктов • проверь холодильники" then S.waitReason=nil;S.waitSince=nil end
  return true
 end
 if ready and (not S.fridgeFocus or not isopen(S.fridgeFocus)) then return leave() end
 local missing={}
 local wave=ready and math.max(1,math.min(S.target-S.started,S.limit)) or 1
 for n,count in pairs(S.need) do local v=count*wave-(j.loaded[n] or 0)-total(i,n);if v>0 then missing[n]=v end end
 if not next(missing) then return leave() end
 local e=S.fridgeFocus
 if not fridgeUsable(e) or S.fridgeTried[e] then if ready then return leave() end;e=nil;S.fridgeFocus=nil end
 if not e then
  local bestScore,dist
  for _,f in ipairs(TheSim:FindEntities(S.ax,0,S.az,16,nil,{"INLIMBO","burnt","burning","NOCLICK"})) do
   if fridgeUsable(f) and not S.fridgeTried[f] then
    local snapshot=S.fridgeCache[f];local score=isopen(f) and 1000 or 0
    if snapshot then for n,v in pairs(missing) do score=score+math.min(v,snapshot.items[n] or 0)*10 end end
    local d=p:GetDistanceSqToInst(f);if not bestScore or score>bestScore or score==bestScore and d<dist then e,bestScore,dist=f,score,d end
   end
  end
  if not e then
  if not next(j.loaded) and working()>0 then
   S.noFood=true;S.focus=nil;progress("жду готовые блюда • мало продуктов");return false
  end
  waiting(now,"Не хватает продуктов • проверь холодильники");return false
 end
  S.fridgeFocus=e
 end
 local c=e.replica.container
 if not isopen(e) then
  if scene(pc,e,ACTIONS.RUMMAGE) then S.pending={kind="fridgeopen",fridge=e,deadline=approachdeadline(e,now)};progress("иду за продуктами") else S.fridgeTried[e]=true;S.fridgeFocus=nil;S.next=now+.3 end
  return false
 end
 if c:IsBusy() then if ready then return leave() end;waiting(now,"жду холодильник");return false end
 sources(true)
 local best
 for slot,item in pairs(c:GetItems() or {}) do
  if type(slot)=="number" and item and item:IsValid() and missing[item.prefab] and cooking.ingredients[aliases[item.prefab] or item.prefab] then
   local ii=item.replica and item.replica.inventoryitem
   if not (ii and ii.IsLockedInSlot and ii:IsLockedInSlot()) then
    if not best or freshness(item)<best.f then best={slot=slot,e=item,f=freshness(item)} end
   end
  end
 end
 if not best then if ready then return leave() end;S.fridgeTried[e]=true;S.fridgeFocus=nil;S.next=now+.25;return false end
 local n=best.e.prefab;local amount=math.min(missing[n],stack(best.e))
 if not canReceive(i,n) then if ready then return leave() end;waiting(now,"освободи сумку для ингредиентов");return false end
 local before=total(i,n)
 if c.MoveItemFromCountOfSlot then c:MoveItemFromCountOfSlot(best.slot,p,amount)
 elseif c.MoveItemFromAllOfSlot and stack(best.e)<=amount then c:MoveItemFromAllOfSlot(best.slot,p)
 elseif c.MoveItemFromHalfOfSlot and math.floor(stack(best.e)/2)==amount then c:MoveItemFromHalfOfSlot(best.slot,p)
 else if ready then return leave() end;stop("Эта сборка не поддерживает точный перенос • возьми "..name(n).." в сумку");return false end
 S.pending={kind="fetch",fridge=e,name=n,before=before,deadline=now+8,optional=ready};progress("беру "..name(n));return false
end
local function batchtick(now,i)
  local x,y,z=p.Transform:GetWorldPosition()
  if p:HasTag("playerghost") or (x-S.ax)^2+(z-S.az)^2>20^2 then stop("Вне зоны кухни");return end
  local gate=rawget(_G,"MQ44_ALLOW");local allowed,why=true,nil;if gate then allowed,why=gate(p,"kitchen",false) end
  if p._mqpause or not hud() or danger() or not allowed then
   if not S.paused then S.paused=now end;progress(why or (p._mqpause and "пауза" or "жду"));return
  elseif S.paused then
   local dt=now-S.paused;S.paused=nil
   if S.pending then S.pending.deadline=S.pending.deadline+dt end
    if S.waitSince then S.waitSince=S.waitSince+dt end
    if S.idleSince then S.idleSince=S.idleSince+dt end
    for _,j in ipairs(S.work) do if j.deadline then j.deadline=j.deadline+dt end end
  end
  if now<S.next then return end
  if checkpending(now,i) then return end
  for _,j in ipairs(S.work) do
   local e=j.e;local c=usable(e) and e.replica.container
   if not c then
if j.phase=="cooking" or j.phase=="ready" or j.reconcile or (j.phase=="fill" and next(j.loaded)) then stop("Казан потерян • проверь блюда");return end
    j.phase="skip";if S.focus==j then S.focus=nil end
   elseif j.phase=="cooking" then
    if e:HasTag("donecooking") then j.phase="ready"
    elseif c:CanBeOpened() or now>(j.deadline or now+1) then stop("Готовка прервана");return end
   elseif j.phase=="ready" and not e:HasTag("donecooking") then stop("Блюдо уже забрали");return end
  end
  local pc=p.components.playercontroller
  if (gate and not gate(p,"kitchen",true)) or not idle(pc) then
   S.idleSince=S.idleSince or now
   if now-S.idleSince>45 then stop("Игрок занят • готовка остановлена") end
   return
  end
  S.idleSince=nil
  local j=S.focus
  if not j then
   -- Fill the first wave before reusing pots; collect only our own completed batches.
   local canfill=false
   if S.started<S.target then canfill=true end
 local carryEnough=true;for n,count in pairs(S.need) do if total(i,n)<count then carryEnough=false;break end end
 if carryEnough then S.noFood=nil end
 if S.noFood and not carryEnough then canfill=false end
 if not carryEnough then j=choose("ready",false) end
 if not j and canfill then j=choose("idle",true) end
 if not j then j=choose("ready",false) end
   if not j and canfill then j=choose("idle",false) end
   if not j and S.started<S.target and not canfill and working()==0 and choose("idle",false) then stop("Готово "..S.done.."/"..S.target.." • продукты закончились");return end
  end
  if not j then
   if working()>0 then progress("готовятся")
   elseif S.done>=S.target then stop("Готово: "..S.done.."/"..S.target)
   else stop("Партия прервана: "..S.done.."/"..S.target.." • нет свободных казанов") end
   return
  end
  local e=j.e;local c=e.replica.container
  if occupiedByOther(e) then
   if j.phase=="ready" or next(j.loaded) then stop("Казан открыт другим игроком") else j.phase="skip";S.focus=nil end
   return
  end
  if j.phase=="ready" then
   if not canReceive(i,S.recipe.name) then waiting(now,"освободи сумку");return end
    S.waitReason=nil;S.waitSince=nil
   local before=total(i,S.recipe.name)
   if scene(pc,e,ACTIONS.HARVEST) then S.pending={job=j,kind="harvest",before=before,deadline=approachdeadline(e,now)};progress("сбор")
   else stop("Не удалось собрать блюдо") end;return
  end
  if S.started>=S.target then return end
  S.focus=j
if not j.reconcile and not stageFood(now,i,pc,j) then return end
if not isopen(e) then
   if occupiedByOther(e) or not c:CanBeOpened() or e:HasTag("donecooking") then
    if next(j.loaded) or j.reconcile then stop("Казан занят • проверь продукты") else j.phase="skip";S.focus=nil end;return
   end
   if scene(pc,e,ACTIONS.RUMMAGE) then S.pending={job=j,kind="open",deadline=approachdeadline(e,now)};progress("иду к казану")
   elseif next(j.loaded) or j.reconcile then stop("Открой казан вручную") else j.phase="skip";S.focus=nil end
   return
  end
  if c.IsReadOnlyContainer and c:IsReadOnlyContainer() then stop("Казан только для чтения");return end
  if c:IsBusy() then waiting(now,"Казан занят");return end
  if S.waitReason=="Казан занят" then S.waitReason=nil;S.waitSince=nil end
  local list=potslots(e);local actual=counts(list)
  if not equal(actual,j.loaded) then
   if next(j.loaded) then stop("Содержимое казана изменилось") else j.phase="skip";S.focus=nil end;return
  end
  j.phase="fill"
  if #list==4 then
   local r=outcome(e.prefab,recipeorder(e.prefab),list)
   if not equal(actual,S.need) or not r or r.n~=S.recipe.name then stop("Рецепт не совпал");return end
   local widget=c:GetWidget();local b=widget and widget.buttoninfo
   if not b or not b.fn or (b.validfn and not b.validfn(e)) then stop("Кнопка готовки недоступна");return end
   b.fn(e,p);S.pending={job=j,kind="cook",deadline=now+10};progress("запуск");return
  end
  local rows,stock=sources(true);local want
  for _,n in ipairs(S.recipe.list) do if (actual[n] or 0)<S.need[n] then want=n;break end end
  if not want then stop("Ошибка состава");return end
  for n,count in pairs(S.need) do if ((stock[n] and stock[n].count) or 0)<count-(actual[n] or 0) then
   S.next=now+.25;progress("пополняю ингредиенты");return
  end end
  local best
  for _,r in ipairs(rows) do if r.e.prefab==want and (not r.c.IsBusy or not r.c:IsBusy()) and (not best or r.f<best.f) then best=r end end
  if not best then waiting(now,"жду продукты");return end
   S.waitReason=nil;S.waitSince=nil
  local slot;for n=1,4 do if not c:GetItemInSlot(n) and c:CanTakeItemInSlot(best.e,n) then slot=n;break end end
  if not slot then stop("Перенос недоступен");return end
  if not best.e:IsValid() or best.c:GetItemInSlot(best.slot)~=best.e or (best.c.IsReadOnlyContainer and best.c:IsReadOnlyContainer()) then waiting(now,"Запасы изменились");return end
  local expected={};for n,v in pairs(actual) do expected[n]=v end;expected[want]=(expected[want] or 0)+1
  if best.c.MoveItemFromCountOfSlot then best.c:MoveItemFromCountOfSlot(best.slot,e,1)
elseif stack(best.e)==1 and best.c.MoveItemFromAllOfSlot then best.c:MoveItemFromAllOfSlot(best.slot,e)
elseif math.floor(stack(best.e)/2)==1 and best.c.MoveItemFromHalfOfSlot then best.c:MoveItemFromHalfOfSlot(best.slot,e)
else stop("Эта сборка не поддерживает точный перенос ингредиента");return end
  S.pending={job=j,kind="move",expected=expected,deadline=now+8};progress("загрузка "..(#list+1).."/4")
 end
 local function tick()
  if ThePlayer~=p or not p:IsValid() or p._mqkitchen~=S or not valid(w) then sleep();return end
  if not S.options and not S.active then sleep();return end
  local now=GetTime();local i=inv();if not i then if S.active then stop("Инвентарь недоступен") end;return end
  if S.options and (not hud() or not S.near) then close() end
  if S.options and not S.active then
   local pot=planningpot()
   if not pot then
    S.nextstock=0
    if S.pot then S.pot=nil;S.sig=nil;S.job=nil;S.found={};S.selected=nil;S.choice=nil;S.order=nil;refresh() end
    if S.infomsg~="Подойди к свободному казану" then S.infomsg="Подойди к свободному казану";info:SetString(S.infomsg) end;return
   end
   local changed=false
   if now>=(S.nextstock or 0) or not S.sig then
   S.nextstock=now+.36
   local _,stock=planningSources();local sig=signature(pot,stock);S.pot=pot
   S.stockCount=0;S.stockKinds=0;for _,v in pairs(stock) do S.stockCount=S.stockCount+v.count;S.stockKinds=S.stockKinds+1 end
   if sig~=S.sig then
    changed=true;nextpreview=0;previewpots=0
    S.pot=pot;S.sig=sig;local keep=S.selected;S.found={};S.selected=keep;S.choice=nil;S.order=nil;S.page=1
    local pf=pot.prefab;local found=S.found;S.job=coroutine.create(function() return plan(pf,stock,found) end);S.limited=false
   end
   end
   if S.job then
    changed=true
    local ok,x=coroutine.resume(S.job)
    if not ok then S.job=nil;say("Ошибка расчёта");kitchenerror(x);return end
    if coroutine.status(S.job)=="dead" then S.job=nil;S.limited=x end
     if S.selected and not S.choice and S.found[S.selected] then S.choice=S.found[S.selected] end
   end
   local n=0;for _,v in pairs(S.found) do if not S.heroOnly or diet(v.r,v.name,p.prefab) then n=n+1 end end
   local msg=(S.job and "Подбираю: " or "Блюд: ")..n.."   •   Продуктов: "..(S.stockCount or 0)..(S.limited and " • поиск ограничен" or "")
 for e,q in pairs(S.fridgeCache) do if e:IsValid() and not isopen(e) and now-q.at<=120 and p:GetDistanceSqToInst(e)<=16^2 then msg=msg.." • запасы по памяти";break end end
   if S.infomsg~=msg then S.infomsg=msg;info:SetString(msg) end
   if changed or now>=(S.nextview or 0) then S.nextview=now+.6;refresh() end;return
  end
  if S.active then batchtick(now,i) end
 end
 local restore=rawget(_G,"MQ4_HUD_RESTORE")
 if restore then restore(p,"_mq4kitchen",w) else
 TheSim:GetPersistentString("mw_bp_pos",function(ok,data)
  if ok and data and p._mqkitchen==S and valid(w) then for l in data:gmatch("[^\n]+") do local n,x,y=l:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$");if n=="_mq4kitchen" then w:SetPosition(tonumber(x),tonumber(y),0);break end end end
 end)
 TheSim:GetPersistentString("mw_bp_mult",function(ok,data)
  if ok and data and p._mqkitchen==S and valid(w) then for l in data:gmatch("[^\n]+") do local n,v=l:match("^([^=]+)=([%d%.]+)$");if n=="_mq4kitchen" then local m=math.max(.35,math.min(2.5,tonumber(v)));w.MW_mult=m;w:SetScale(w.MW_bs*m,w.MW_bs*m,w.MW_bs*m);break end end end
 end)
 end
 quicktext:SetString("Откр.")
 schedule=function()
  if S.task then return end
  S.task=p:DoPeriodicTask(.12,function()
  local ok,e=pcall(tick)
  if not ok then pcall(stop,"Ошибка: журнал");pcall(close);S.active=false;S.options=false;if S.task then S.task:Cancel();S.task=nil end;kitchenerror(e) end
 end,0)
 end
 -- Context monitoring is independent of the recipe/batch task.
 -- Enter at 6 units, leave at 8: avoids blinking while walking past a kitchen.
 local lastSW,lastSH;local nextGuideStock=0
  local function context()
  if ThePlayer~=p or p._mqkitchen~=S or not p:IsValid() or not valid(w) then
   if S.contextTask then S.contextTask:Cancel();S.contextTask=nil end;return
  end
  if editing() then
   if S.active then stop("Редактор HUD") end
   if S.options then close() end;if S.guideOpen then guideClose() end
   return
  end
  local sw,sh=TheSim:GetScreenSize()
   if sw~=lastSW or sh~=lastSH then lastSW,lastSH=sw,sh;if S.options then fitPanel(panel,600,450,22) end;if S.guideOpen then fitPanel(guide,640,420,40) end end
   local near=false;local best,dist
   if not p:HasTag("playerghost") then
   local x,y,z=p.Transform:GetWorldPosition()
   for _,e in ipairs(TheSim:FindEntities(x,y,z,S.near and 8 or 6,nil,{"INLIMBO","burnt","burning","NOCLICK"})) do
    if e:IsValid() and (pots[e.prefab] or fridges[e.prefab]) then
     near=true
     if usable(e) then local c=e.replica.container;local d=p:GetDistanceSqToInst(e);if c:CanBeOpened() and not e:HasTag("donecooking") and c:GetNumSlots()==4 and not c:AcceptsStacks() and (not c.IsReadOnlyContainer or not c:IsReadOnlyContainer()) and (not c:IsOpenedBy(p) or (not c:IsBusy() and c:IsEmpty())) and (not dist or d<dist) then best,dist=e,d end end
    end
   end
  end
  if near and not best and not S.active then
 local x,y,z=p.Transform:GetWorldPosition()
 for _,e in ipairs(TheSim:FindEntities(x,y,z,16,nil,{"INLIMBO","burnt","burning","NOCLICK"})) do
  if usable(e) then local c=e.replica.container;local d=p:GetDistanceSqToInst(e);if c:CanBeOpened() and not e:HasTag("donecooking") and c:GetNumSlots()==4 and not c:AcceptsStacks() and (not c.IsReadOnlyContainer or not c:IsReadOnlyContainer()) and not occupiedByOther(e) and (not c:IsOpenedBy(p) or (not c:IsBusy() and c:IsEmpty())) and (not dist or d<dist) then best,dist=e,d end end
 end
end
S.near=near;S.nearestpot=best;w._mq4present=near or S.active
  if near and not S.active and not S.options then sources(true) end
 local opened=hud() and not S.active and anyOpenedPot()
  if opened then near=true;S.near=true;w._mq4present=true;if guidebutton.shown==false then guidebutton:Show() end else if guidebutton.shown~=false then guidebutton:Hide() end;if S.guideOpen then guideClose() end end
  if S.guideOpen and opened and opened.prefab~=gPot then gPage=1;gRefresh()
  elseif S.guideOpen and opened and GetTime()>=nextGuideStock then nextGuideStock=GetTime()+1;ingredientInfo() end
  local visible=(not p:HasTag("playerghost") and (near or S.active)) or editing()
  if visible then if w.shown==false then w:Show() end else if w.shown~=false then w:Hide() end end
  if S.options and (not near or not hud()) then close() end
 end
 w._mq4present=false;w:Hide()
 local function checkcontext()
  local ok,e=pcall(context)
  if not ok then
   if S.contextTask then S.contextTask:Cancel();S.contextTask=nil end
   pcall(close);pcall(guideClose);pcall(stop,"Ошибка кухни");kitchenerror(e)
   if p._mqkitchen==S then
    for _,widget in pairs({S.root,S.panel,S.guidePanel}) do if valid(widget) then widget:Kill() end end
    p._mqkitchen=nil;p._mq4kitchen=nil;p._mq4kitchenpanel=nil;p._mq4recipeguide=nil
   end
  end
 end
 S.contextTask=p:DoPeriodicTask(.65,checkcontext,0)

end
