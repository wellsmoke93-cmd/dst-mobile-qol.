-- DST Toolkit 4.7.2 / compact farm and modular base planner
local function actionLocked(p,owner)
 local f=rawget(_G,"TK_ACTION_LOCKED");return type(f)=="function" and f(p,owner) or false
end
local function holdAck(p,owner,q,done)
 local f=rawget(_G,"TK_HOLD_ACK");if type(f)=="function" then f(p,owner,q,done) end
end
-- Player-owned plant deployment with frozen local-world plan, one confirmed
-- native action at a time. Mixed resource, forest, honey, mushroom and pig farms.
-- Fences, gates and hazardous lureplants remain explicit manual landmarks.
local TYPES={
 {name="Ягоды",ids={"dug_berrybush","dug_berrybush2","dug_berrybush_juicy"},spacing=3,icon="dug_berrybush"},
 {name="Трава",ids={"dug_grass"},spacing=2,icon="dug_grass"},
 {name="Ветки",ids={"dug_sapling","dug_sapling_moon"},spacing=2,icon="dug_sapling"},
 {name="Каменные плоды",ids={"dug_rock_avocado_bush"},spacing=3,icon="dug_rock_avocado_bush"},
 {name="Индюки",ids={"dug_berrybush","dug_berrybush2","dug_berrybush_juicy"},spacing=3,icon="dug_berrybush",turkey=true},
}
local GRASS={name="Трава",short="Тр",ids={"dug_grass"}}
local TWIG={name="Ветки",short="Вт",ids={"dug_sapling","dug_sapling_moon"}}
local BERRY={name="Ягоды",short="Яг",ids={"dug_berrybush","dug_berrybush2","dug_berrybush_juicy"}}
local FLOWER={name="Цветы",short="Цв",ids={"butterfly"}}
local PINE={name="Сосны",short="Сос",ids={"pinecone"}}
local TWIGTREE={name="Веточные",short="Дер",ids={"twiggy_nut"}}
local BIRCH={name="Берёзы",short="Бер",ids={"acorn"}}
local STONE={name="Кам. плоды",short="Кам",ids={"dug_rock_avocado_bush"}}
local FENCE={name="Забор",short="Заб",ids={"fence_item"}}
local BEEBOX={name="Ульи",short="Ул",recipe="beebox"}
local MUSH={name="Грибницы",short="Гр",recipe="mushroom_farm"}
local PIG={name="Домики",short="Св",recipe="pighouse"}
local FIRE={name="Кострище",short="Огонь",recipe="firepit"}
local LAB={name="Наука",short="Наука",recipe="researchlab"}
local LAB2={name="Алхимия",short="Алх.",recipe="researchlab2"}
local POT={name="Казаны",short="Казан",recipe="cookpot"}
local FRIDGE={name="Холодильник",short="Хол.",recipe="icebox"}
local CHEST={name="Сундуки",short="Сундук",recipe="treasurechest"}
local ROD={name="Громоотвод",short="Гром.",recipe="lightning_rod"}
local FLINGO={name="Снегомёт",short="Снег",recipe="firesuppressor"}
local DRY={name="Сушилки",short="Суш.",recipe="meatrack"}
local SALT={name="Солонка",short="Соль",recipe="saltbox"}
local BIRD={name="Клетка",short="Птица",recipe="birdcage"}
local COMPOST={name="Компост",short="Комп.",recipe="compostingbin"}
local SPECIAL_EXPECTED={pinecone={"pinecone_sapling","evergreen","evergreen_sparse"},twiggy_nut={"twiggy_nut_sapling","twiggytree"},acorn={"acorn_sapling","deciduoustree"},butterfly={"planted_flower","flower"},fence_item={"fence"}}
local SPECIAL_ACK={pinecone="pinecone_sapling",twiggy_nut="twiggy_nut_sapling",acorn="acorn_sapling",butterfly="planted_flower",fence_item="fence"}
-- Keep the first five numeric IDs intact so saved plans migrate without shifting.
local function add(t)TYPES[#TYPES+1]=t end
add({name="Стартовая",spacing=3,layout="mixed",groups={GRASS,TWIG,BERRY},tip="Трава / ветки / ягоды"})
add({name="Тр. + ветки",spacing=2,layout="strip",groups={GRASS,TWIG},tip="Проходы для сбора"})
add({name="Хвойный лес",spacing=3.5,groups={PINE},tip="Сажать вдали от костра"})
add({name="Веточный лес",spacing=3.5,groups={TWIGTREE},tip="Зимние ветки • сбор с земли"})
add({name="Берёз. лес",spacing=3.5,groups={BIRCH},tip="Опасны ядовитые берёзы"})
add({name="Пасека",spacing=3,layout="honey",groups={FLOWER,BEEBOX},tip="Цветы и ульи • вдали от базы"})
add({name="Трава авто",spacing=2,layout="lure",groups={GRASS},tip="Хищное растение вручную"})
add({name="Ветки авто",spacing=2,layout="lure",groups={TWIG},tip="Хищное растение вручную"})
add({name="Грибницы",spacing=3,layout="mush",groups={MUSH},tip="Грибы / споры сажай вручную"})
add({name="Свиньи",spacing=5,layout="pig",groups={PIG},tip="Отдельно от базы • полнолуние"})
add({name="Кам. сад",spacing=3,layout="mixed",groups={STONE,BERRY},tip="Каменные плоды / ягоды"})
add({name="Индюки XL",spacing=3,layout="turkey",groups={BERRY},tip="Забор авто • ворота / приманка вручную"})
-- Append stable IDs: never shift any of the original farm templates.
add({name="Первый лагерь",spacing=2.5,layout="base",base="camp",icon="firepit",groups={FIRE,LAB,POT,CHEST,ROD,FRIDGE},tip="Дешёвый старт • расширяй по мере ресурсов"})
add({name="Кухонная база",spacing=2.5,layout="base",base="kitchen",icon="cookpot",groups={FIRE,LAB2,POT,FRIDGE,CHEST,ROD,DRY},tip="Казаны вокруг холодильника • проходы"})
add({name="Летняя база",spacing=2.5,layout="base",base="summer",icon="firesuppressor",groups={FIRE,LAB2,FLINGO,POT,FRIDGE,CHEST,ROD},tip="Кострище вне снега • заправь снегомёт"})
add({name="Ферма и дом",spacing=2.5,layout="base",base="garden",icon="dug_grass",groups={FIRE,LAB,POT,CHEST,ROD,FRIDGE,GRASS,TWIG,BERRY},tip="Кухня, склад и свои ресурсы • открытый двор"})
add({name="Мини-грядки",spacing=2,layout="pocket",icon="dug_grass",groups={GRASS,TWIG,BERRY},tip="6–15 ресурсов • три коротких ряда"})
add({name="Мини-пасека",spacing=2.5,layout="microhoney",icon="beebox",groups={FLOWER,BEEBOX},tip="1 улей • 6–12 цветов • вдали от дома"})
-- Independent add-on blocks let a player extend an existing base rather than
-- pay for an entire second base. Inspired by actual player-made modules.
add({name="Блок кухни",spacing=2,layout="base",base="kitchenblock",icon="cookpot",groups={POT,FRIDGE,SALT,DRY},tip="2–4 казана • общий холодильник"})
add({name="Блок склада",spacing=1.5,layout="base",base="storageblock",icon="treasurechest",groups={CHEST},tip="4–12 сундуков • свободный проход"})
add({name="Центр огорода",spacing=2.5,layout="base",base="cropblock",icon="compostingbin",groups={COMPOST,FRIDGE,CHEST,BIRD},tip="Урожай и удобрения • грядки отдельно"})
local SIZES={{3,4},{4,5},{5,6},{6,8}}
for i,t in ipairs(TYPES)do if not t.groups then t.groups={{name=t.name,short=t.name:sub(1,4),ids=t.ids}} end end
local function gexpected(g)
 local out={};if g.recipe then out[g.recipe]=true;return out end
 for _,v in ipairs(g.ids or {})do local names=SPECIAL_EXPECTED[v] or {v:sub(5)};for _,n in ipairs(names)do out[n]=true end end;return out
end
local function ackprefab(item)return SPECIAL_ACK[item.prefab] or item.prefab:sub(5)end
local function isAck(g,e,prefab)
 if not prefab then return gexpected(g)[e.prefab] end
 if e.prefab==prefab then return true end
 -- A butterfly may immediately become a normal flower before snapshot ACK.
 if prefab=="planted_flower" and e.prefab=="flower" then return true end
 return false
end
local function read(o,k,...)
 if o and type(o[k])=="function" then local ok,v,a,b=pcall(o[k],o,...);if ok then return v,a,b end end
end
local function valid(o)return o and (type(o.IsValid)~="function" or read(o,"IsValid")==true)end
local function finite(n)return type(n)=="number" and n==n and math.abs(n)<100000 end
local function now()local f=rawget(_G,"GetTime");return f and f() or 0 end
local function findSet(ids)local t={};for _,v in ipairs(ids) do t[v]=true end;return t end
local function pos(e)local x,y,z=read(e and e.Transform,"GetWorldPosition");if finite(x) and finite(z) then return x,y or 0,z end end
local function inventorySnapshot(p,filter)
 local map={};local inv=p.replica and p.replica.inventory;if not inv then return map end
 local seen={}
 local function collect(items)
  for _,e in pairs(type(items)=="table" and items or {}) do
   if e and type(e.prefab)=="string" and (not filter or filter[e.prefab]) and valid(e) and not seen[e] then
    seen[e]=true;local ii=e.replica and e.replica.inventoryitem
    if ii and read(ii,"IsGrandOwner",p)==true then
     local name=e.prefab;local row=map[name]
     if not row then row={count=0,radius=0};map[name]=row end
     local sz=read(e.replica.stackable,"StackSize")
     if finite(sz) and sz>=1 then row.count=row.count+math.floor(sz) elseif not e.replica.stackable then row.count=row.count+1 end
     if read(ii,"IsDeployable",p)==true then
      if not row.item then row.item=e end
      local r=read(ii,"DeploySpacingRadius");if finite(r) and r>row.radius then row.radius=r end
     end
    end
   end
  end
 end
 collect(read(inv,"GetItems"));collect({read(inv,"GetActiveItem")});local overflow=read(inv,"GetOverflowContainer");collect(read(overflow,"GetItems"))
 return map
end
local function stock(p,ids,snapshot)
 local map=snapshot or inventorySnapshot(p,findSet(ids or {}));local count,item,radius=0,nil,0
 for _,id in ipairs(ids or {})do local v=map[id];if v then count=count+v.count;item=item or v.item;radius=math.max(radius,v.radius)end end
 return count,item,radius
end
local function groups(q)return q.groups or TYPES[q.type].groups end
local function groupFor(q,pt)return groups(q)[pt and pt.group or 1]end
local function itemCount(p,ids,snapshot)local n=stock(p,ids,snapshot);return n end
local function recipeFor(g)
 local rr=rawget(_G,"AllRecipes");local rec=rr and rr[g.recipe]
 local f=rawget(_G,"GetValidRecipe");if type(f)=="function" then local ok,v=pcall(f,g.recipe);if ok and v then rec=v end end
 -- Only the explicit structure whitelisted in the template. Never run a different product.
 if type(rec)=="table" and rec.name==g.recipe and (rec.product==nil or rec.product==g.recipe) and rec.placer then return rec end
end
local function builder(q)return q.p.replica and q.p.replica.builder end
local function groupStock(q,g,snapshot)
 if not g.recipe then return stock(q.p,g.ids,snapshot) end
 local b=builder(q);local rec=recipeFor(g);if not b or not rec then return 0 end
 local avail=read(b,"IsBuildBuffered",g.recipe)==true and 1 or 0
 if read(b,"KnowsRecipe",rec)~=true then return avail end
 local least=nil;local inv=q.p.replica and q.p.replica.inventory
 local mod=read(b,"IngredientMod") or 1
 if not finite(mod) or mod<=0 then mod=1 end
 for _,ing in ipairs(rec.ingredients or {})do
  if finite(ing.amount) and ing.amount>0 and type(ing.type)=="string" then
   local round=rawget(_G,"RoundBiasedUp");local need=math.max(1,type(round)=="function" and round(ing.amount*mod) or math.floor(ing.amount*mod+.5));local _,n=read(inv,"Has",ing.type,1,true)
   if not finite(n) then n=itemCount(q.p,{ing.type},snapshot) end
   local can=math.floor(n/need);least=math.min(least or can,can)
  end
 end
 return avail+(least or (read(b,"HasIngredients",rec)==true and 1 or 0))
end
local function relevant(q)
 local filter={fence_item=true,fence_gate_item=true,lureplantbulb=true}
 for _,g in ipairs(groups(q))do
  for _,id in ipairs(g.ids or {})do filter[id]=true end
  if g.recipe then local rec=recipeFor(g);if rec then for _,ing in ipairs(rec.ingredients or {})do if type(ing.type)=="string" then filter[ing.type]=true end end end end
 end
 return filter
end
local function stockAll(q)
 local n=0;q.stocks={};q.inventorySnapshot=inventorySnapshot(q.p,relevant(q))
 for i,g in ipairs(groups(q))do local v,item,r=groupStock(q,g,q.inventorySnapshot);q.stocks[i]={count=v,item=item,radius=r or 0};n=n+v end
 q.stock=n;q.stockAt=now();return n
end
local function present(q,pt,only)
 local sim=rawget(_G,"TheSim");local list=read(sim,"FindEntities",pt.x,0,pt.z,.46,nil,{"INLIMBO","FX","DECOR"}) or {}
 for _,e in ipairs(list) do
  if valid(e) and isAck(groupFor(q,pt),e,only) then
   local x,_,z=pos(e);local rotation=pt.rot and read(e.Transform,"GetRotation");local aligned=not finite(rotation) or not pt.rot or math.abs(((rotation-pt.rot+90)%180)-90)<=5
   if x and aligned and (x-pt.x)^2+(z-pt.z)^2<=.46^2 then return e end
  end
 end
end
local function land(q,pt)
 local map=q.world.Map
 if not map then return false,"Нет карты" end
 -- Engine authority: water/unknown/no passability check means no auto action.
 if read(map,"IsPassableAtPoint",pt.x,0,pt.z)~=true then return false,"Нет суши" end
 if type(map.IsOceanAtPoint)=="function" and read(map,"IsOceanAtPoint",pt.x,0,pt.z)~=false then return false,"Вода" end
 if type(map.GetPlatformAtPoint)=="function" and read(map,"GetPlatformAtPoint",pt.x,pt.z) then return false,"Плот" end
 return true
end
local function check(q,pt,item)
 local yes,why=land(q,pt);if not yes then return false,why end
 local g=groupFor(q,pt)
 if g.recipe then
  local b=builder(q);local rec=recipeFor(g);local vec=rawget(_G,"Vector3")
  if not b or not rec or not vec then return nil,"Рецепт недоступен" end
  -- Native placement geometry does not require learned technology. Check it
  -- even when the player still needs to learn the recipe.
  local result=read(b,"CanBuildAtPoint",vec(pt.x,0,pt.z),rec,0)
  if result==false then return false,"Преграда" elseif result~=true then return nil,"Нет проверки" end
  if read(b,"KnowsRecipe",rec)~=true then return nil,"Изучи рецепт у науки" end
  local buffered=read(b,"IsBuildBuffered",g.recipe)
  if buffered~=true and read(b,"HasIngredients",rec)~=true then return nil,"Нет материала" end
  return true,nil,rec
 end
 if not item then return nil,"Нет материала" end
 local ii=item.replica and item.replica.inventoryitem;local vec=rawget(_G,"Vector3")
 if not ii or not vec or read(ii,"IsGrandOwner",q.p)~=true or read(ii,"IsDeployable",q.p)~=true then return nil,"Нет материала" end
 local result=read(ii,"CanDeploy",vec(pt.x,0,pt.z),nil,q.p,pt.rot or 0)
 if result==true then return true elseif result==false then return false,"Преграда" else return nil,"Нет проверки" end
end
-- Native DeploySpacingRadius is center-to-center distance, not footprint radius.
-- Klei constants.lua: DEFAULT=2, MEDIUM=1, LESS=.75; smart radius is half.
-- Respect larger live radii from the actual mobile port, and recipe min_spacing.
-- Extra density presets are added to the native-safe pitch, never subtracted.
local function nativeRadius(key,fallback)
 local mode=rawget(_G,"DEPLOYSPACING");local values=rawget(_G,"DEPLOYSPACING_RADIUS")
 local r=type(mode)=="table" and type(values)=="table" and values[mode[key]]
 return finite(r) and r>=0 and math.max(fallback,r) or fallback
end
local function groupPitch(q,g,i)
 local base=nativeRadius("DEFAULT",2)
 if g.recipe then
  local defaults={beebox=2.5,mushroom_farm=2,pighouse=3.2,firepit=2.5,researchlab=2,researchlab2=2,cookpot=2,icebox=1.5,treasurechest=1,lightning_rod=1,firesuppressor=2.5,meatrack=2,saltbox=1.5,birdcage=2.5,compostingbin=2.5};base=defaults[g.recipe] or 3.2
  local r=recipeFor(g);if r and finite(r.min_spacing) and r.min_spacing>=0 then base=math.max(base,r.min_spacing)end
 elseif g.ids and (g.ids[1]=="dug_grass" or g.ids[1]=="dug_sapling") then base=nativeRadius("MEDIUM",1)
 elseif g.ids and g.ids[1]=="butterfly" then base=nativeRadius("LESS",.75)
 elseif g.ids and g.ids[1]=="fence_item" then base=1 end
 local actual=q.stocks[i] and q.stocks[i].radius or 0
 if finite(actual) then base=math.max(base,actual)end
 return math.ceil((base+.2)*4)/4+q.extra*.5
end
local function planBank(q)
 local bank=q.p._tkBlueprintPlans
 if not bank or bank.world~=q.world or bank.shard~=q.world.worldprefab then
  bank={world=q.world,shard=q.world.worldprefab,slots={}};q.p._tkBlueprintPlans=bank
 end
 return bank.slots
end
local function build(q,frozenStep,layoutVersion,frozenPitches)
 local d=TYPES[q.type];local cols,rows=unpack(SIZES[q.size]);if d.turkey then cols,rows=5,4 end
 q.groups={};for _,g in ipairs(d.groups)do q.groups[#q.groups+1]=g end
 stockAll(q);local radius=0;for _,v in ipairs(q.stocks)do radius=math.max(radius,v.radius)end
 local legacy=layoutVersion==1
 local pitches={};for i,g in ipairs(q.groups)do
  local pitch=groupPitch(q,g,i)
  local saved=type(frozenPitches)=="table" and frozenPitches[i]
  pitches[i]=finite(saved) and saved>=.75 and saved<20 and saved or pitch
 end
 local step=finite(frozenStep) and frozenStep>=d.spacing and frozenStep<20 and frozenStep or (math.max(d.spacing,math.ceil((radius+.35)*2)/2)+q.extra*.5)
 if not legacy then step=0;for _,p in ipairs(pitches)do step=math.max(step,p)end end
 q.spacing=step;q.pitches=pitches;q.layoutVersion=legacy and 1 or 2;q.expected={};for _,g in ipairs(q.groups)do for v in pairs(gexpected(g))do q.expected[v]=true end end
 q.points={};q.manual={};q.baseProtection=nil;q.preflight=nil;q.billPage=1;q.index=1;q.confirm=false;q.done=0;q.blocked=0;q.pending=nil;q.required={};q.missing=0
 if not q.origin then q.status="Закрепи точку";q.p._tkBlueprintSaved=nil;return end
 local r=q.rotation%4;local ax,az=q.origin.x,q.origin.z
 local function world(x,z)
  if r==1 then x,z=-z,x elseif r==2 then x,z=-x,-z elseif r==3 then x,z=z,-x end
  return ax+x,az+z
 end
 local minx,maxx,minz,maxz=math.huge,-math.huge,math.huge,-math.huge
 local function add(x,z,group)
  group=group or 1;local wx,wz=world(x,z);q.points[#q.points+1]={x=wx,z=wz,group=group,state="unknown"}
  q.required[group]=(q.required[group] or 0)+1
  minx,maxx=math.min(minx,x),math.max(maxx,x);minz,maxz=math.min(minz,z),math.max(maxz,z)
 end
 local function landmark(x,z,kind,mat,label)
  local wx,wz=world(x,z);q.manual[#q.manual+1]={x=wx,z=wz,kind=kind,mat=mat,label=label,state="manual"}
 end
 -- Native fence/gate cells snap to half-meter centers. Never close a pen
 -- around a player automatically: manual landmarks remain explicit.
 local function fence(left,right,bottom,top,automatic)
  local seen={}
  local fenceGroup
  if automatic then for i,g in ipairs(q.groups)do if g==FENCE then fenceGroup=i;break end end;if not fenceGroup then q.groups[#q.groups+1]=FENCE;fenceGroup=#q.groups;q.expected.fence=true end end
  local function at(x,z,kind,rotation)
   local wx,wz=world(x,z);wx,wz=math.floor(wx)+.5,math.floor(wz)+.5
   local key=wx..":"..wz;if seen[key] then return end;seen[key]=true
   if automatic and kind=="fence" then q.points[#q.points+1]={x=wx,z=wz,group=fenceGroup,rot=(rotation+r*90)%180,state="unknown"};q.required[fenceGroup]=(q.required[fenceGroup] or 0)+1
   else q.manual[#q.manual+1]={x=wx,z=wz,kind=kind,rot=(rotation+r*90)%180,mat=kind=="gate" and "fence_gate_item" or "fence_item",state="manual"} end
  end
  left,right,bottom,top=math.floor(left),math.ceil(right),math.floor(bottom),math.ceil(top)
  local gate=math.floor((left+right)/2)
  for x=left,right do at(x,bottom,x==gate and "gate" or "fence",90)end
  for z=bottom+1,top-1 do at(right,z,"fence",0)end
  for x=right,left,-1 do at(x,top,"fence",90)end
  for z=top-1,bottom+1,-1 do at(left,z,"fence",0)end
 end
 if d.layout=="base" then
  -- Conservative native centre spacing + a straight access lane. Use the same
  -- frozen pitch for every building so restoration cannot move an old plan.
  local g=d.base=="kitchenblock" and math.max(2.25,step) or d.base=="storageblock" and math.max(1.75+q.extra*.5,step) or math.max(2.75,step)
  q.spacing=g
  local function at(x,z,category) add(x*g,z*g,category) end
  local function by(group,x,z) at(x,z,group) end
  local size=q.size
  if d.base=="camp" or d.base=="garden" then
   -- Keep research near the entrance, then cooking; chests are placed last.
   by(1,0,1);by(2,-1,1)
   by(3,-1,3)
   if size>=2 then by(3,1,3) end
   if size>=4 then by(3,0,4) end
   if size>=2 then by(5,1,1) end
   if size>=3 then by(6,0,3) end
   by(4,1,2)
   if size>=2 then by(4,1,4) end
   if size>=3 then by(4,-1,4) end
   if size>=4 then by(4,1,5);by(4,-1,5) end
   if d.base=="garden" then
    -- Compact productive strips on both wings. A full g-wide path separates
    -- the crops from buildings; a straight lane stays empty down the middle.
    local n=({3,4,5,6})[size]
    local pg,pt,pb=pitches[7],pitches[8],pitches[9]
    local edge=2*g+math.max(pg,pt,pb)
    for i=1,n do
     local z=g+(i-1)*pg;add(-edge,z,7)
     add(-edge-pg-pt,g+(i-1)*pt,8)
    end
    for i=1,n do add(edge,g+(i-1)*pb,9)end
    -- A second dense strip only on larger tiers; never block the entry.
    if size>=3 then for i=1,n do add(edge+pb,g+(i-1)*pb,9)end end
    landmark(0,6*g,"path",nil,"Грядки вручную")
   end
  elseif d.base=="kitchen" then
   by(1,0,1);by(2,-1,1)
   by(3,-1,3);by(3,1,3)
   if size>=2 then by(3,0,2);by(3,0,4)end
   by(4,0,3)
   by(6,-2,4)
   if size>=3 then by(7,-2,3)end
   if size>=4 then by(7,-2,5)end
   by(5,2,2);by(5,2,3)
   if size>=2 then by(5,2,4)end
   if size>=3 then by(5,2,5)end
   if size>=4 then by(5,1,5);by(5,-1,5)end
  elseif d.base=="kitchenblock" then
   -- Four pots around one ice box, instead of paying for three or four gears.
   -- Keep the compact core unchanged as tiers grow.
   by(1,-1,2);by(1,1,2)
   if size>=2 then by(1,0,1);by(1,0,3)end
   by(2,0,2)
   if size>=3 then by(3,2,2);by(4,-2,2)end
   if size>=4 then by(4,-2,3)end
  elseif d.base=="storageblock" then
   -- Two rows, straight 3+ unit aisle, no expensive decorative fencing.
   local n=({2,3,4,6})[size];local side=math.max(1.55,g*.8)
   for i=1,n do add(-side,i*g,1)end
   for i=n,1,-1 do add(side,i*g,1)end
  elseif d.base=="cropblock" then
   -- Adjacent utility zone, but no deployment of a plow or change of turf.
   -- The plow folds into a ground item and has finite uses; never fake a crop ACK.
   by(1,-1,1);by(3,1,1)
   if size>=2 then by(2,0,2);by(3,1,2)end
   if size>=3 then by(4,-1,2)end
   if size>=4 then by(1,-1,3);by(3,1,3)end
   landmark(0,4*g,"path",nil,"Грядки рядом")
  elseif d.base=="summer" then
   -- Snowball maker protects the core. Keep the fire deliberately outside
   -- the actual native detection range; it will not be auto-extinguished.
   local tuning=rawget(_G,"TUNING") or {};local radius=tuning.FIRE_DETECTOR_RANGE
   radius=finite(radius) and radius>=5 and radius<=40 and radius or 15
   local cx,cz=0,3*g;local fireX=-(radius+g+1)
   add(fireX,cz,1);by(2,1,1);by(3,0,3)
   by(4,-2,2);by(4,-2,4)
   if size>=2 then by(4,-1,3);by(4,-3,3)end
   by(5,-2,3);by(7,0,1)
   by(6,2,3);by(6,2,4)
   if size>=2 then by(6,1,4)end
   if size>=3 then by(6,1,2)end
   if size>=4 then by(6,2,5);by(6,1,5)end
   local wx,wz=world(cx,cz);local fx,fz=world(fireX,cz)
   local outside=0
   for _,pt in ipairs(q.points)do if pt.group~=1 and (pt.x-wx)^2+(pt.z-wz)^2>radius^2 then outside=outside+1 end end
   q.baseProtection={x=wx,z=wz,fireX=fx,fireZ=fz,radius=radius,outside=outside}
  end
 elseif not legacy then
  if d.layout=="pocket" then
   -- Small harvest strip: one row per material, exact native spacing, no
   -- oversized 3x4 minimum. One common open approach from the front.
   local n=q.size+1;local pg,pt,pb=pitches[1],pitches[2],pitches[3]
   local x={-(pg+pt)/2-1,0,(pt+pb)/2+1}
   for group=1,3 do local pitch=pitches[group]
    for j=1,n do local row=group%2==1 and j or n+1-j;add(x[group],2+(row-1)*pitch,group)end
   end
  elseif d.layout=="microhoney" then
   local flower,hive=pitches[1],pitches[2];local n=({3,4,5,6})[q.size];local front=math.max(hive,2.5)
   for j=1,2 do for i=1,n do add((i-(n+1)/2)*flower,front+hive+(j-1)*flower,1)end end
   add(0,front,2)
  elseif d.layout=="honey" then
   -- Keep flower clusters next to hives, not in disjoint 16-unit modules.
   -- Three rows of 4 flowers between every pair of hives; a shared collection lane.
   local flower=pitches[1];local hive=pitches[2];local half=flower*1.5+hive;local interval=half*2+hive
   local ncol=math.min(2,q.size);local stride=math.max(hive*2,flower*2+hive)
   for block=1,q.size do
    local bx=((block-1)%ncol-(ncol-1)/2)*interval;local bz=math.max(2,hive)+(math.floor((block-1)/ncol))*stride
    for row=1,3 do for c=1,4 do local col=row%2==1 and c or 5-c;add(bx+(col-2.5)*flower,bz+(row-2)*flower,1)end end
    add(bx-half,bz,2);add(bx+half,bz,2)
   end
  elseif d.layout=="lure" then
   -- A small hole around the central lureplant and one straight escape lane.
   -- Do not auto-place lureplants or terrain. Keep the four sizes distinct.
   local ring=q.size;local pitch=pitches[1];local clearance=math.max(1.75,pitch);local center=math.ceil(clearance+ring*pitch)+1
   local gap=math.max(clearance,pitch);local reach=9.5
   for j=-ring,ring do
    for k=1,ring*2+1 do local i=j%2==0 and k-ring-1 or ring+1-k
     local x,z=i*gap,j*gap
     if not (i==0 and j>=0) and x*x+z*z>=clearance*clearance and x*x+z*z<=reach*reach then add(x,center+z,1)end
    end
   end
   landmark(0,center,"lure","lureplantbulb","Растение")
   for z=center+math.max(2,gap),center+math.max(4,ring*gap+2),2 do landmark(0,z,"path",nil,"Настил") end
  elseif d.layout=="mush" then
   -- Two close rows with a single central walking aisle rather than 6-unit rows.
   local n=({2,3,4,6})[q.size];local p=pitches[1];local side=math.max(1.5,p*.65)
   for j=1,n do if j%2==1 then add(-side,p*j,1);add(side,p*j,1)else add(side,p*j,1);add(-side,p*j,1)end end
  elseif d.layout=="pig" then
   local n=({4,6,8,10})[q.size];local p=pitches[1]
   -- Exact chord length >= native pitch, plus separation from inner bait pen.
   local radius=math.max(3.5,p/(2*math.sin(math.pi/n)),math.sqrt(2)+p*.65)
   local center=math.ceil(radius)+2
   for i=1,n do local a=2*math.pi*(i-1)/n;add(math.sin(a)*radius,center+math.cos(a)*radius,1)end
   fence(-1,1,center-1,center+1,true);landmark(0,center,"bait",nil,"Приманка")
  else
   local prevPitch,zz=nil,nil
   local turkey=d.turkey or d.layout=="turkey"
   if turkey then
    -- Preserve the ring count and bait pen, but keep pen on exact fence cells.
    -- Three columns are sufficient if the pen-to-bush clearance is >=1.25.
    step=math.max(step,2.5);local center=math.ceil((rows-1)*step/2)+2
    for j=1,rows do local z=center+(j-(rows+1)/2)*step
     for k=1,cols do local i=j%2==1 and k or cols+1-k
      if i==1 or i==cols or j==1 or j==rows then add((i-(cols+1)/2)*step,z,1)end
     end
    end
    fence(-1,1,center-1,center+1,d.layout=="turkey");landmark(0,center,"bait",nil,"Приманка")
   else
    for j=1,rows do
     local group=d.layout=="mixed" and (math.floor((j-1)*#d.groups/rows)+1) or d.layout=="strip" and (j<=math.ceil(rows/2) and 1 or 2) or 1
     local p=pitches[group];local row=prevPitch and (prevPitch+p)/2 or p
     local aisle=d.layout=="strip" and j==math.ceil(rows/2)+1 and 1 or 0
     -- Long forests need a walking aisle; every fourth row adds one footstep.
     if (q.type==8 or q.type==9 or q.type==10) and j>1 and (j-1)%3==0 then aisle=1 end
     zz=(zz or 0)+row+aisle;prevPitch=p
     for k=1,cols do local i=j%2==1 and k or cols+1-k;add((i-(cols+1)/2)*p,zz,group)end
    end
   end
  end
 elseif d.layout=="honey" then
  -- Modular groups: two hives on the sides, twelve flower points in the
  -- middle. The path between modules is kept clear for collecting honey.
  for block=1,q.size do
   local bx=((block-1)%2-.5)*16;local bz=4+math.floor((block-1)/2)*10
   if q.size==1 then bx=0 end
   local gap=math.max(1.5,math.min(2.1,(q.stocks[1].radius or 0)+.35))+q.extra*.25
   for row=1,4 do for c=1,3 do local col=row%2==1 and c or 4-c;add(bx+(col-2)*gap,bz+(row-2.5)*gap,1)end end
   add(bx-5,bz,2);add(bx+5,bz,2)
  end
 elseif d.layout=="lure" then
  -- Central clear point for the manually planted lureplant; a controlled
  -- surrounding plot rather than arbitrary vegetation throughout the base.
  local ring=({1,2,3,4})[q.size];local center=(ring+1)*step
  for j=-ring,ring do
   for k=1,ring*2+1 do local i=j%2==0 and k-ring-1 or ring+1-k
    if not (i==0 and j>=0) and (i*step)^2+(j*step)^2<=9.5^2 then add(i*step,center+j*step,1) end
   end
  end
  landmark(0,center,"lure","lureplantbulb","Растение")
  for z=center+4,center+math.max(8,ring*step+2),4 do landmark(0,z,"path",nil,"Настил") end
 elseif d.layout=="mush" then
  local pairs=({2,3,4,6})[q.size]
  for j=1,pairs do add(-step,step*j,1);add(step,step*j,1)end
 elseif d.layout=="pig" then
  local n=({4,6,8,10})[q.size];local center=step*1.6;local radius=math.max(5,n*step/(2*math.pi)+.8)
  for i=1,n do local a=2*math.pi*(i-1)/n;add(math.sin(a)*radius,center+math.cos(a)*radius,1)end
  fence(-1,1,center-1,center+1,true);landmark(0,center,"bait",nil,"Приманка")
 else
  local left=-(cols-1)*step/2
  for j=1,rows do
   local group=d.layout=="mixed" and (math.floor((j-1)*#d.groups/rows)+1) or d.layout=="strip" and (j<=math.ceil(rows/2) and 1 or 2) or 1
   local zz=j*step+(d.layout=="strip" and j>math.ceil(rows/2) and step or 0)
   for k=1,cols do local i=j%2==1 and k or cols+1-k
    if not (d.turkey or d.layout=="turkey") or i==1 or i==cols or j==1 or j==rows then add(left+(i-1)*step,zz,group) end
   end
  end
  if d.turkey or d.layout=="turkey" then local cz=(minz+maxz)/2;fence(-1,1,cz-1,cz+1,d.layout=="turkey");landmark(0,cz,"bait",nil,"Приманка") end
 end
 if q.fence and not d.base and not d.turkey and d.layout~="pig" and d.layout~="lure" and d.layout~="turkey" then
  local border=legacy and step*.7 or math.max(1.25,step*.6)
  fence(minx-border,maxx+border,minz-border,maxz+border,q.type>5)
 end
 stockAll(q)
 q.scan=1;q.status="План закреплён";q.revision=(q.revision or 0)+1
 q.p._tkBlueprintSaved={world=q.world,shard=q.world.worldprefab,origin={x=q.origin.x,z=q.origin.z},type=q.type,size=q.size,rotation=q.rotation,extra=q.extra,fence=q.fence,spacing=q.spacing,layoutVersion=q.layoutVersion,pitches=q.pitches}
 planBank(q)[q.type]=q.p._tkBlueprintSaved
end
-- Explicit catalog switch uses a same-world slot, not the last farm's anchor.
-- Changing templates cannot silently move an unrelated plan onto an old site.
local function selectTemplate(q,id)
 if q.running or q.pending or not TYPES[id] then return false end
 if q.type==id then return true end
 local saved=planBank(q)[id]
 q.type=id
 if saved and saved.origin and finite(saved.origin.x) and finite(saved.origin.z) and SIZES[saved.size] then
  q.origin={x=saved.origin.x,z=saved.origin.z};q.size=saved.size;q.rotation=saved.rotation or 0;q.extra=saved.extra or 0;q.fence=saved.fence==true
  build(q,saved.spacing,saved.layoutVersion or 1,saved.pitches);q.status="План восстановлен"
 else
  q.origin=nil;q.size=1;q.rotation=0;q.extra=0;q.fence=false;build(q)
 end
 return true
end
local function active(q)
 local fe=rawget(_G,"TheFrontEnd")
 return rawget(_G,"ThePlayer")==q.p and rawget(_G,"TheWorld")==q.world and q.p.HUD==q.hud and valid(q.p) and read(fe,"GetActiveScreen")==q.hud
end
local function visible(q)
 local modal=rawget(_G,"TK41_UI_MODAL");local m=false
 if type(modal)=="function" then local ok,v=pcall(modal,q.p);m=not ok or v elseif modal then m=true end
 return active(q) and not m and not q.anchor._tkPhoneHidden and not rawget(_G,"TK_HUD_HIDDEN") and not rawget(_G,"MW_BP_SCREEN")
end
local function stop(q,msg)
 local a=q.pending
 if a and not a.sent and a.buffer and read(q.p,"GetBufferedAction")==a.buffer and type(q.p.ClearBufferedAction)=="function" then pcall(q.p.ClearBufferedAction,q.p) end
 q.running=false;q.active=false;q.confirm=false;q.preflight=nil;q.status=msg or "Пауза";q.p._tkBlueprintRunning=nil
end
local function busy(q,manual)
 local p=q.p;local pc=p.components and p.components.playercontroller
 if actionLocked(p,"blueprint") then return true,"Жду подтверждение действия" end
 if not pc or read(pc,"IsEnabled")~=true then return true end
 local f=rawget(_G,"TK45_USER_BUSY") or rawget(_G,"TK_MANUAL_BUSY")
 if manual and type(f)=="function" then local ok,v=pcall(f,p);if not ok or v then return true end end
 if pc.directwalking or pc.dragwalking or pc.placer or pc.deployplacer or read(p,"HasTag","playerghost")==true or read(p,"HasTag","attack")==true then return true end
 local r=p.replica and p.replica.rider;if read(r,"IsRiding")==true then return true end
 local r178=p._mq178r
 if r178 and ((r178.fishing and (r178.fishing.active or r178.fishing.pending)) or (r178.forest and (r178.forest.active or r178.forest.pending))) then return true,"Сначала останови добычу" end
 local light=read(p,"IsInLight");local state=q.world.state or {}
 if light==false or state.isnight==true and light~=true then return true,"Темно: включи свет" end
 if p._tkFishing and (p._tkFishing.active or p._tkFishing.pending) or p._tkQuickCraft and (p._tkQuickCraft.open or p._tkQuickCraft.pending) or p._tkGround and (p._tkGround.pending or p._tkGround.queued) or p._mqpause or p._tkWarehouse and (p._tkWarehouse.active or p._tkWarehouse.pending) or p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options) or p._mq7 and (p._mq7.farmPending or p._mq7.tillPending and (p._mq7.tillPending.deadline or 0)>=now() or p._mq7.tilling or p._mq7.farmoptions or (p._mq7.farmmode or 0)>0) then return true end
 return false,pc
end
local function dispatchRecipe(q,pend,pc,rec)
 local b=builder(q);local pt=pend.pt;local vec=rawget(_G,"Vector3");local A=rawget(_G,"ACTIONS")
 if not b or not vec or not rec then return false end
 if pend.phase=="buffer" then
  if type(b.BufferBuild)~="function" then return false end
  pend.sent=true;return pcall(b.BufferBuild,b,rec.name)
 end
 if read(b,"IsBuildBuffered",rec.name)~=true then return false end
 if pc.ismastersim then
  if type(b.MakeRecipeAtPoint)~="function" then return false end
  pend.sent=true;return pcall(b.MakeRecipeAtPoint,b,rec,vec(pt.x,0,pt.z),0,nil)
 end
 local rpc=rawget(_G,"RPC");local send=rawget(_G,"SendRPCToServer");local ctor=rawget(_G,"BufferedAction")
 if not rpc or not rpc.MakeRecipeAtPoint or type(send)~="function" or not A or not A.BUILD or not ctor or not finite(rec.rpc_id) then return false end
 local function once()
  if pend.sent or q.closed or not q.running or q.pending~=pend then return end
  if not visible(q) or busy(q,true) then stop(q,"Пауза: ручное управление");return end
  if check(q,pt,nil)~=true or read(b,"IsBuildBuffered",rec.name)~=true then return end
  pend.sent=true;pcall(send,rpc.MakeRecipeAtPoint,rec.rpc_id,pt.x,pt.z,0,nil,nil,false)
 end
 if not pc.locomotor then
  if type(A.BUILD.pre_action_cb)=="function" then pcall(A.BUILD.pre_action_cb,ctor(q.p,nil,A.BUILD,nil,vec(pt.x,0,pt.z),rec.name,1,nil,0)) end
  once();return pend.sent==true
 end
 if read(pc,"CanLocomote")~=true or type(pc.DoAction)~="function" then return false end
 local ok=pcall(function()local act=ctor(q.p,nil,A.BUILD,nil,vec(pt.x,0,pt.z),rec.name,rec.build_distance or 1,nil,0);act.preview_cb=once;pend.buffer=act;pc:DoAction(act)end)
 return ok
end
local function dispatch(q,pend,item,pc)
 local pt=pend.pt;local vec=rawget(_G,"Vector3");local A=rawget(_G,"ACTIONS")
 if not vec or not A or not A.DEPLOY then return false end
 local ctor=rawget(_G,"BufferedAction")
 if pc.ismastersim then
  if not ctor or type(pc.DoAction)~="function" then return false end
  pend.sent=true
  return pcall(function()pc:DoAction(ctor(q.p,nil,A.DEPLOY,item,vec(pt.x,0,pt.z),nil,1,nil,pt.rot or 0))end)
 end
 local rpc=rawget(_G,"RPC");local send=rawget(_G,"SendRPCToServer")
 if not rpc or not rpc.ControllerActionButtonDeploy or not send then return false end
 local function once()
  if pend.sent or q.closed or not q.running or q.pending~=pend then return end
  if not visible(q) or busy(q,true) then
   -- Latch cancellation if a prediction callback sees manual control.
   -- A late second preview must never revive the cancelled placement.
   stop(q,"Пауза: ручное управление");return
  end
  -- Same native preview callback as PlayerController:DoControllerActionButton.
  -- Revalidate ownership and terrain immediately before the single RPC.
  if not valid(item) or check(q,pt,item)~=true then return end
  pend.sent=true
  pcall(send,rpc.ControllerActionButtonDeploy,item,pt.x,pt.z,pt.rot,true,nil,false)
 end
 if not pc.locomotor then once();return pend.sent==true end
 if read(pc,"CanLocomote")~=true or not ctor or type(pc.DoAction)~="function" then return false end
 local ok=pcall(function()
  local act=ctor(q.p,nil,A.DEPLOY,item,vec(pt.x,0,pt.z),nil,1,nil,pt.rot or 0)
  act.preview_cb=once;pend.buffer=act;pc:DoAction(act)
 end)
 return ok
end
local function tick(q)
 local isActive=active(q);if not isActive then stop(q,"Экран закрыт") end
 local d=TYPES[q.type]
 local at=now()
 if not q.pending and at>=(q.nextStock or 0) then stockAll(q);q.nextStock=at+(q.running and .25 or .5) end
 if q.pending then
  local pend=q.pending;local g=groupFor(q,pend.pt);local count=q.stocks[pend.pt.group or 1].count
  local exists=present(q,pend.pt,pend.prefab)
  -- There is no possible deployment ACK until the exact new prefab is seen.
  -- Avoid repeatedly traversing the inventory while walking / waiting on RPC.
  if pend.sent and exists and not g.recipe then
   q.inventorySnapshot=inventorySnapshot(q.p,relevant(q));local i=pend.pt.group or 1;local n,item,r=stock(q.p,g.ids,q.inventorySnapshot);q.stock=q.stock-(q.stocks[i] and q.stocks[i].count or 0)+n;q.stocks[i]={count=n,item=item,radius=r};count=n
  end
  local buffered=g.recipe and read(builder(q),"IsBuildBuffered",g.recipe)==true
  if pend.sent and pend.phase=="buffer" and buffered then
   -- Ingredients are now reserved by the game. Do not send a placement
   -- in the same tick; manual input/modal may stop, leaving native buffer.
   pend.pt.state="unknown";q.pending=nil;q.status="Заготовка готова";q.nextAt=now()+.025
  elseif pend.sent and pend.phase~="buffer" and exists and (g.recipe and not buffered or not g.recipe and count<pend.before) then
   pend.pt.state="done";if not pend.detached then q.done=q.done+1;q.index=q.index+1 end;q.pending=nil;q.status="Подтверждено";q.nextAt=now()+.025
  elseif not pend.sent and not q.running then pend.pt.state="unknown";q.pending=nil;stop(q,"Пауза: отправка отменена")
  elseif now()-pend.at>18 then pend.pt.state="unknown";q.pending=nil;stop(q,"Нет подтверждения; проверь точку") end
  if not q.pending then q.nextStock=0;if q.p._tkBlueprintSaved then q.p._tkBlueprintSaved.pending=nil end end
  if q.running and (not visible(q) or now()>q.graceUntil and busy(q,true)) then stop(q,"Пауза: ручное управление") end
  return
 end
 if not isActive then return end
 if q.running then
  if not visible(q) then stop(q,"Пауза: меню");return end
  if now()<(q.nextAt or 0) then return end
  local b,pc=busy(q,true);if b then stop(q,type(pc)=="string" and pc or "Пауза: управление");return end
  if read(pc,"IsBusy")==true or read(pc,"IsDoingOrWorking")==true or read(q.p,"GetBufferedAction") or read(q.p,"HasTag","moving")==true then return end
  local pre=q.preflight
  if pre then
   for _=1,24 do
    local pt=q.points[pre.i];if not pt then break end
    if present(q,pt) then pt.state="existing"
    else
     local material=q.stocks[pt.group or 1];local yes,why=check(q,pt,material and material.item)
     if yes==false then pt.state="blocked";pre.blocked=pre.blocked+1;pre.firstWhy=pre.firstWhy or why
     elseif yes==true then pt.state="valid" else pt.state="unknown" end
    end
    pre.i=pre.i+1
   end
   if pre.i<=#q.points then q.status="Проверка "..(pre.i-1).."/"..#q.points;return end
   q.preflight=nil
   if pre.blocked>0 then q.blocked=pre.blocked;stop(q,(pre.firstWhy or "Преграда")..": "..pre.blocked.." • измени место");return end
  end
  -- Fresh snapshot only when dispatch is possible, not on every busy frame.
  if not q.stockAt or at-q.stockAt>.05 then stockAll(q);q.nextStock=at+.25 end
  local point,g,count,item,rec;local checked=0
  while checked<8 do
   point=q.points[q.index]
   if not point then
    local suffix=q.missing>0 and " • не хватает "..q.missing or #q.manual>0 and " • ручные метки" or ""
    stop(q,"Готово "..q.done.."/"..#q.points..suffix);return
   end
   if present(q,point) then point.state="existing";q.done=q.done+1;q.index=q.index+1;checked=checked+1
   else
    local px,_,pz=pos(q.p);if not px or (point.x-px)^2+(point.z-pz)^2>24^2 then stop(q,"Подойди к плану");return end
    g=groupFor(q,point);local material=q.stocks[point.group or 1];count,item=material.count,material.item
    local verdict,why,r=check(q,point,item);rec=r
    if verdict==false then point.state="blocked";q.blocked=q.blocked+1;stop(q,why.." — проверь точку");return end
    if verdict~=true or (not g.recipe and count<=0) then
     if #groups(q)>1 then point.state="missing";q.missing=q.missing+1;q.index=q.index+1;q.status=why or "Нет материала";checked=checked+1
     else stop(q,why or "Нет материала");return end
    else break end
   end
  end
  if checked>=8 then return end
  point.state="pending"
  local pend={pt=point,before=count,at=now(),prefab=g.recipe or ackprefab(item)}
  if g.recipe then pend.phase=read(builder(q),"IsBuildBuffered",g.recipe)==true and "place" or "buffer" end
  q.pending=pend
  local sent;if g.recipe then sent=dispatchRecipe(q,pend,pc,rec) else sent=dispatch(q,pend,item,pc) end
  if not sent then if not pend.sent then q.pending=nil;point.state="unknown" end;stop(q,pend.sent and "Запрос не подтверждён" or "Размещение недоступно");return end
  q.status=(pend.phase=="buffer" and "Подготовка " or "Укладка ")..q.index.."/"..#q.points;return
 end
 if not visible(q) then q.confirm=false;return end
 if q.confirm and now()>(q.confirmUntil or 0) then q.confirm=false;q.status="Подтверди заново" end
 if not q.origin or #q.points==0 then return end
 if now()<(q.nextPreview or 0) then return end;q.nextPreview=now()+.18
 for _=1,math.min(6,#q.points) do
  local pt=q.points[q.scan];q.scan=q.scan%#q.points+1
  if pt and pt.state~="pending" then
   if present(q,pt) then pt.state=pt.state=="done" and "done" or "existing"
   else local material=q.stocks[pt.group or 1];local yes=check(q,pt,material.item);pt.state=yes==true and "valid" or yes==false and "blocked" or "unknown" end
  end
 end
end
local function anchor(q)
 if q.running or q.pending then return false end
 local x,_,z=pos(q.p);if not x then return false end
 q.origin={x=math.floor(x)+.5,z=math.floor(z)+.5};build(q);return true
end
local function confirm(q)
 if q.catalog then return end
 if q.running then stop(q,"Пауза");return end
 if q.pending then q.status="Ждём подтверждение";return end
 if not q.origin then q.status="Сначала закрепи точку";return end
 local blocked,why=busy(q,false)
 if blocked then q.confirm=false;q.status=type(why)=="string" and why or "Сначала останови автоматизацию";return end
 if not q.confirm or now()>(q.confirmUntil or 0) then q.confirm=true;q.confirmUntil=now()+5;local craft=false;for _,g in ipairs(groups(q))do if g.recipe then craft=true end end;q.status=craft and "Подтверди расход ресурсов" or "Нажми ещё раз: укладка";return end
 -- Re-running a completed saved plan repairs only missing plants.
 q.index=1;q.done=0;q.blocked=0;q.missing=0;q.preflight={i=1,blocked=0};q.nextStock=0
 q.confirm=false;q.running=true;q.active=true;q.p._tkBlueprintRunning=true
 local at=now();local manual=q.p._tk23ManualUntil
 q.graceUntil=math.max(at+.25,finite(manual) and math.min(at+1.6,manual+.05) or 0);q.nextAt=q.graceUntil;q.status="Старт…"
end
local function close(q)
 if not q or q.closed then return end;stop(q,"Остановлено");q.closed=true
 -- A sent native action may finish despite module teardown. Preserve an
 -- acknowledgement guard in this same-world plan so re-enable cannot overlap.
 local saved=q.p._tkBlueprintSaved
 if saved and saved.world==q.world and q.pending and q.pending.sent then
  local a=q.pending;saved.pending={pt={x=a.pt.x,z=a.pt.z,group=a.pt.group},before=a.before,at=a.at,prefab=a.prefab,phase=a.phase,sent=true,detached=true}
 end
 if q.task then q.task:Cancel() end
 if q.overlay then if q.overlay.StopUpdating then q.overlay:StopUpdating() end;q.overlay:Kill() end
 if q.anchor then q.anchor:Kill() end
 if q.p._tkBlueprint==q then q.p._tkBlueprint=nil;q.p._mq4blueprint=nil;q.p._mq4blueprintroot=nil end
end
local function make(p)
 local W=require("widgets/widget");local I=require("widgets/image");local T=require("widgets/text");local B=require("widgets/imagebutton")
 local anchorW=p.HUD:AddChild(W("BlueprintAnchor"));anchorW:SetHAnchor(ANCHOR_MIDDLE);anchorW:SetVAnchor(ANCHOR_TOP);anchorW:SetScaleMode(SCALEMODE_PROPORTIONAL);anchorW:SetPosition(0,0,0);anchorW:SetClickable(true)
 local w=anchorW:AddChild(W("BlueprintPanel"));w:SetPosition(-300,-270,0);w:SetClickable(true);w._mq4present=true;w._tkHud=true;w.MW_bs=1;w.MW_mult=1;w._tkVisualSize={342,288};w._tkWidth=342;w._tkHeight=288
 local q={p=p,hud=p.HUD,world=TheWorld,anchor=anchorW,root=w,type=1,size=3,rotation=0,extra=0,fence=false,status="Закрепи точку",points={},manual={},expected={},index=1,done=0,scan=1,required={},missing=0}
 p._tkBlueprint=q;p._mq4blueprint=w;p._mq4blueprintroot=anchorW
 local saved=p._tkBlueprintSaved
 if saved and saved.world==q.world and saved.shard==q.world.worldprefab and saved.origin and finite(saved.origin.x) and finite(saved.origin.z) and TYPES[saved.type] and SIZES[saved.size] then
  q.origin={x=saved.origin.x,z=saved.origin.z};q.type=saved.type;q.size=saved.size;q.rotation=saved.rotation or 0;q.extra=saved.extra or 0;q.fence=saved.fence==true
  local pending=saved.pending
  build(q,saved.spacing,saved.layoutVersion or 1,saved.pitches);q.status="План восстановлен"
  if pending and pending.sent and finite(pending.at) and now()-pending.at>=0 and now()-pending.at<=18 and pending.pt and finite(pending.pt.x) and finite(pending.pt.z) and q.expected[pending.prefab] then
   for _,pt in ipairs(q.points)do if math.abs(pt.x-pending.pt.x)<.01 and math.abs(pt.z-pending.pt.z)<.01 and (not pending.pt.group or pending.pt.group==pt.group) then
    pending.pt=pt;q.pending=pending;pt.state="pending";q.p._tkBlueprintSaved.pending=pending;q.status="Ждём старое действие";break end end
  end
 else p._tkBlueprintSaved=nil end
 local mark=rawget(_G,"TK_HUD_MARK");if mark then mark(w) end
 local reg=rawget(_G,"TK_HUD_ANCHOR");if reg then reg(anchorW) end
 local function label(parent,x,y,s,size)
  local styled=rawget(_G,"TK_HUD_TEXT");if styled then return styled(parent,rawget(_G,"CHATFONT") or rawget(_G,"NUMBERFONT"),size,s,x,y)end
  local t=parent:AddChild(T(rawget(_G,"CHATFONT") or rawget(_G,"NUMBERFONT"),size,s));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(.98,.91,.77,1);return t
 end
 local normal={};local function button(x,y,width,title,fn,parent)
  local host=parent or w;local maker=rawget(_G,"TK_MAKE_BUTTON");local b=maker and maker(host,width,42,"gold") or host:AddChild(B("images/hud.xml","equip_slot.tex","equip_slot.tex","equip_slot.tex"))
  local fix=rawget(_G,"TK_FIX_BUTTON");if fix then fix(b,width,42) elseif b.ForceImageSize then b:ForceImageSize(width,42) end
  b:SetPosition(x,y,0);b:SetClickable(true)
  local c=rawget(_G,"TK_BUTTON_COLOUR");if c then c(b,.29,.21,.13,1) elseif b.image then b.image:SetTint(.29,.21,.13,1) end
  local t=label(b,0,0,title,18);if t.SetRegionSize then t:SetRegionSize(width-6,32);t:SetHAlign(ANCHOR_MIDDLE) end;b:SetOnClick(function()if visible(q) and not q.closed then fn();q.refresh() end end);if not parent then normal[#normal+1]=b end;return b,t
 end
 local toggleCatalog;local catalogRoot;local header,caption=button(-25,120,268,"Планы • каталог",function()if toggleCatalog then toggleCatalog(not q.catalog)end end);table.remove(normal)
 local dismiss=button(136,120,44,"X",function()local f=rawget(_G,"TK_CLOSE_TOOL_PANEL");if f then f("blueprint") end end);table.remove(normal);q.closeButton=dismiss
 local kind=caption
 local _,size=button(-108,76,104,"Размер",function()if not q.running and not q.pending and not TYPES[q.type].turkey then q.size=q.size%#SIZES+1;build(q)end end)
 local _,rot=button(0,76,104,"Поворот",function()if not q.running and not q.pending then q.rotation=(q.rotation+1)%4;build(q) end end)
 local _,gap=button(108,76,104,"Плотно",function()if not q.running and not q.pending then q.extra=(q.extra+1)%3;build(q)end end)
 local _,fence=button(-108,30,104,"Забор",function()if not q.running and not q.pending then local d=TYPES[q.type];if d.base then q.billPage=(q.billPage or 1)%math.max(1,q.billPages or 1)+1;return end;if d.turkey or d.layout=="pig" or d.layout=="turkey" or d.layout=="lure" then return end;q.fence=not q.fence;build(q) end end)
 local _,set=button(0,30,104,"Закрепить",function()anchor(q)end)
 local start,run=button(108,30,104,"Уложить",function()confirm(q)end)
 local materials=label(w,0,-6,"Материал: 0",19);local fenceinfo=label(w,0,-30,"",17);local recipeinfo=label(w,0,-59,"",16);local status=label(w,0,-93,q.status,18);local tip=label(w,0,-119,"",16);w._tkVisualSize={342,288}
 for _,t in ipairs({materials,fenceinfo,recipeinfo,status,tip})do normal[#normal+1]=t;if t.SetRegionSize then t:SetRegionSize(326,t==recipeinfo and 43 or 25);t:SetHAlign(ANCHOR_MIDDLE)end end
 catalogRoot=w:AddChild(W("FarmTemplates"));catalogRoot:Hide();q.catalogPage=1
 local cards={};local pageText,prevPage,nextPage;local bind=rawget(_G,"MQ4_ICON_BIND")
 local catalogueNames={"Ягоды","Трава","Ветки","Кам. плоды","Индюки","Стартовая","Тр. + ветки","Хвойный лес","Веточн. лес","Берёз. лес","Пасека","Трава авто","Ветки авто","Грибницы","Свиньи","Кам. сад","Индюки XL","Первый лагерь","Кухонная база","Летняя база","Ферма и дом","Мини-грядки","Мини-пасека","Блок кухни","Блок склада","Центр огорода"}
 local catalogueIcons={"dug_berrybush","dug_grass","dug_sapling","dug_rock_avocado_bush","drumstick","backpack","twigs","pinecone","twiggy_nut","acorn","beebox","lureplantbulb","dug_sapling","mushroom_farm","pighouse","rock_avocado_fruit","fence_item","firepit","cookpot","firesuppressor","dug_grass","dug_grass","beebox","cookpot","treasurechest","compostingbin"}
 if bind then bind(header,"tk:blueprint",-108,0,28);caption:SetPosition(12,0,0);if caption.SetRegionSize then caption:SetRegionSize(219,32)end end
 -- Two separate libraries; farm IDs stay stable in saved plans.
 local farmIds,baseIds={},{}
 for i,d in ipairs(TYPES)do local list=d.base and baseIds or farmIds;list[#list+1]=i end
 q.catalogMode="farms"
 local function listing()return q.catalogMode=="bases" and baseIds or farmIds end
 local function pages()return math.max(1,math.ceil(#listing()/8))end
 local function cardID(i)return listing()[(q.catalogPage-1)*8+i]end
 local help=label(catalogRoot,0,-38,"",17);if help.SetRegionSize then help:SetRegionSize(314,62);help:SetHAlign(ANCHOR_MIDDLE)end
 local function paintCatalog()
  local base=q.catalogMode=="bases"
  for i,v in ipairs(cards)do local j=cardID(i);local d=TYPES[j];if d then
   v.b:Show();if v.icon then v.icon(catalogueIcons[j])end;v.t:SetString((planBank(q)[j] and "• " or "")..(catalogueNames[j] or d.name))
   local c=rawget(_G,"TK_BUTTON_COLOUR");if c then if q.type==j then c(v.b,.47,.56,.27,1)else c(v.b,.29,.21,.13,1)end end
   if q.type==j then v.t:SetColour(1,.92,.59,1)else v.t:SetColour(.98,.91,.77,1)end
  else v.b:Hide() end end
  if pageText then pageText:SetString(base and "Фермы" or "Базы");caption:SetString(base and "Базы и блоки • 7" or ("Фермы "..q.catalogPage.."/"..pages())) end
  if prevPage and nextPage then
   if base then prevPage:Hide();nextPage:Hide() else prevPage:Show();nextPage:Show() end
  end
  help:Hide()
 end
 local function mode(name)
  q.catalogMode=name;q.catalogPage=1;paintCatalog()
 end
 toggleCatalog=function(on)
  if on and (q.running or q.pending) then return end
  q.catalog=on or false;q.confirm=false
  for _,v in ipairs(normal)do v._tkShown=nil;if on then v:Hide() else v:Show()end end;caption._tkS=nil
  if on then
   q.catalogMode=TYPES[q.type].base and "bases" or "farms";q.catalogPage=1
   for i,id in ipairs(listing())do if id==q.type then q.catalogPage=math.floor((i-1)/8)+1;break end end
   catalogRoot:Show();paintCatalog()
  else catalogRoot:Hide();caption:SetString("План: "..TYPES[q.type].name) end
 end
 for i=1,8 do local ix=i;local b,t=button((i%2==1 and -80 or 80),76-math.floor((i-1)/2)*46,154,"",function()
   local j=cardID(ix)
   if TYPES[j] and not q.running and not q.pending then
    -- First-time base choice starts with the smallest, cheapest stage.
    -- Browsing is never an instruction to spend or build.
    if selectTemplate(q,j) then toggleCatalog(false) end
   end
  end,catalogRoot);local icon=bind and bind(b,nil,-56,0,29);if icon then t:SetPosition(14,0,0);if t.SetRegionSize then t:SetRegionSize(111,36)end;if t.SetFontSize then t:SetFontSize(16)end end;cards[i]={b=b,t=t,icon=icon}
 end
 local categoryButton,pt=button(0,-112,84,"Базы",function()mode(q.catalogMode=="bases" and "farms" or "bases")end,catalogRoot);pageText=pt
 prevPage=button(-104,-112,112,"‹ Назад",function()q.catalogPage=(q.catalogPage-2)%pages()+1;paintCatalog()end,catalogRoot)
 nextPage=button(104,-112,112,"Далее ›",function()q.catalogPage=q.catalogPage%pages()+1;paintCatalog()end,catalogRoot)
 q.catalogCategory=categoryButton;q.catalogPrev=prevPage;q.catalogNext=nextPage
 q.openCatalog=toggleCatalog;q.catalogCards=cards;q.recipeText=recipeinfo
 q.buttons={kind=kind,size=size,rot=rot,gap=gap,fence=fence,set=set,start=start,run=run};q.statusText=status;q.materialsText=materials;q.tipText=tip;q.fenceText=fenceinfo
 local function st(t,v)if t._tkS~=v then t._tkS=v;t:SetString(v) end end
 local function place(t,y)if t._tkY~=y then t._tkY=y;t:SetPosition(0,y,0)end end
 local function region(t,h)if t.SetRegionSize and t._tkH~=h then t._tkH=h;t:SetRegionSize(326,h)end end
 local function shown(t,on)if t._tkShown~=on then t._tkShown=on;if on then t:Show()else t:Hide()end end end
 q.refresh=function()
  if q.catalog then return end
  local d=TYPES[q.type];local cols,rows=unpack(SIZES[q.size]);st(kind,(d.base and "База: " or "Ферма: ")..(catalogueNames[q.type] or d.name).."  >")
  st(size,d.base and ({"Старт","Малая","Уютная","Макс."})[q.size] or d.layout=="pocket" and (tostring((q.size+1)*3).." точек") or d.layout=="microhoney" and (tostring((q.size+2)*2).." цветков") or d.turkey and "14 кустов" or (d.layout=="honey" or d.layout=="mush" or d.layout=="pig" or d.layout=="lure") and ({"Малая","Средняя","Большая","Макс."})[q.size] or cols.."×"..rows)
  st(gap,({"Плотно","Свободно","Широко"})[q.extra+1]);st(fence,d.base and ("Ресурсы "..(q.billPage or 1).."/"..(q.billPages or 1)) or (d.turkey or d.layout=="pig" or d.layout=="turkey") and "Клетка" or d.layout=="lure" and "Вручную" or q.fence and (q.type>5 and "Забор авто" or "Забор +") or "Забор -");st(rot,"Поворот "..q.rotation*90 .. "°")
  st(run,q.running and "Пауза" or q.confirm and "Подтверд." or d.base and "Строить" or "Уложить")
  st(set,q.origin and "Перенести" or "Закрепить")
  local state=q.running and "running" or q.confirm and "confirm" or q.origin and "ready" or "choose"
  if start._tkPlanState~=state then
   start._tkPlanState=state;local c=rawget(_G,"TK_BUTTON_COLOUR")
   if c then if state=="running" then c(start,.56,.28,.16,1) elseif state=="confirm" then c(start,.58,.40,.17,1) elseif state=="ready" then c(start,.32,.49,.20,1) else c(start,.29,.21,.13,1)end end
  end
  materials:SetPosition(0,-6,0);if materials.SetRegionSize then materials:SetRegionSize(326,25)end;fenceinfo:SetPosition(0,#groups(q)>3 and -44 or -30,0)
  local fc,gc=0,0;for _,v in ipairs(q.manual)do if v.kind=="fence" then fc=fc+1 elseif v.kind=="gate" then gc=gc+1 end end
  if not q.stocks then stockAll(q) end
  local have={};local done=0;for _,pt in ipairs(q.points)do if pt.state=="done" or pt.state=="existing" then local i=pt.group or 1;have[i]=(have[i] or 0)+1;done=done+1 end end
  local amounts={};for i,g in ipairs(groups(q))do
   local count=q.stocks[i] and q.stocks[i].count or 0;local need=q.required and math.max(0,(q.required[i] or 0)-(have[i] or 0)) or 0
   local short=g.short or g.name;amounts[#amounts+1]=short.." "..count..(q.origin and "/"..need or "")
  end
  if d.base then st(materials,q.origin and ("Построено "..done.."/"..#q.points.." • этап "..q.size) or "Закрепи место для расчёта");region(materials,25);place(materials,-6)
  elseif #d.groups==1 and not d.groups[1].recipe and q.type<=5 then
   local n=q.origin and #q.points or (d.turkey and 14 or cols*rows)
   st(materials,q.origin and ("Посажено "..done.."/"..n.." • запас "..q.stock) or ("Саженцы "..q.stock.."/"..n));region(materials,25);place(materials,-6)
  else
   if #amounts>3 then st(materials,table.concat(amounts," · ",1,2).."\n"..table.concat(amounts," · ",3,#amounts));if materials.SetRegionSize then materials:SetRegionSize(326,42)end;materials:SetPosition(0,-13,0)
   else st(materials,table.concat(amounts," · "));if materials.SetRegionSize then materials:SetRegionSize(326,25)end;materials:SetPosition(0,-6,0)end
  end
  if d.base then shown(fenceinfo,true);local coverage=q.baseProtection;st(fenceinfo,coverage and (coverage.outside>0 and ("Вне зоны защиты: "..coverage.outside) or "Снегомёт • огонь вне радиуса") or "Без авторазрушения и спавна");fenceinfo:SetPosition(0,-30,0)
  elseif fc>0 or gc>0 then local f=stock(p,{"fence_item"},q.inventorySnapshot);local g=stock(p,{"fence_gate_item"},q.inventorySnapshot);st(fenceinfo,(fc>0 and "Забор "..f.."/"..fc.." • " or "").."Ворота вручную "..g.."/"..gc);shown(fenceinfo,true)
  elseif q.origin and q.type>5 then st(fenceinfo,"Готово "..done.."/"..#q.points..(d.layout=="lure" and (" • луковица "..stock(p,{"lureplantbulb"},q.inventorySnapshot).."/1") or ""));shown(fenceinfo,true)
  else shown(fenceinfo,false) end
  -- Total ingredients shared by several recipes (e.g. cut stone) must be
  -- counted once across the entire remaining plan, not independently per recipe.
  local names={boards="Доски",honeycomb="Соты",bee="Пчёлы",spoiled_food="Гниль",poop="Навоз",livinglog="Жив. бр.",cutstone="Кам. блок",pigskin="Кожа",log="Брёвна",rocks="Камни",goldnugget="Золото",twigs="Ветки",charcoal="Уголь",gears="Шестерни",transistor="Детали",ice="Лёд",rope="Верёвка",saltrock="Соль",bluegem="Синий кам.",papyrus="Папирус",seeds="Семена",cutgrass="Трава"}
  local totals,bill={},{};local b=builder(q);local inv=q.p.replica and q.p.replica.inventory;local missingRecipes=0
  if q.origin then for i,g in ipairs(groups(q))do
   local remain=math.max(0,(q.required[i] or 0)-(have[i] or 0))
   if g.recipe and remain>0 then
    local r=recipeFor(g);local need=math.max(0,remain-(read(b,"IsBuildBuffered",g.recipe)==true and 1 or 0));local mod=read(b,"IngredientMod") or 1
    if not finite(mod) or mod<=0 then mod=1 end
    if r then for _,ing in ipairs(r.ingredients or {})do if type(ing.type)=="string" and finite(ing.amount) and ing.amount>0 then
     local round=rawget(_G,"RoundBiasedUp");local amount=math.max(1,type(round)=="function" and round(ing.amount*mod) or math.floor(ing.amount*mod+.5))*need
     totals[ing.type]=(totals[ing.type] or 0)+amount
    end end else missingRecipes=missingRecipes+1 end
   elseif d.base and remain>0 and not g.recipe then
    bill[#bill+1]={key=g.name,name=g.name,have=q.stocks[i] and q.stocks[i].count or 0,need=remain}
   end
  end end
  for key,amount in pairs(totals)do if amount>0 then
   local _,n=read(inv,"Has",key,1,true);if not finite(n) then n=itemCount(q.p,{key},q.inventorySnapshot) end
   bill[#bill+1]={key=key,name=names[key] or key,have=n,need=amount}
  end end
  table.sort(bill,function(a,b)local am,bm=a.have<a.need,b.have<b.need;if am~=bm then return am end;return a.key<b.key end)
  q.bill=bill;q.billPages=math.max(1,math.ceil(#bill/4));q.billPage=math.max(1,math.min(q.billPage or 1,q.billPages))
  local lines={};local first=(q.billPage-1)*4+1
  for i=first,math.min(first+3,#bill)do local v=bill[i];local row=math.floor((i-first)/2)+1;lines[row]=(lines[row] and lines[row].." · " or "")..v.name.." "..v.have.."/"..v.need end
  if missingRecipes>0 then if #lines<2 then lines[#lines+1]="Рецептов нет: "..missingRecipes else lines[2]=(lines[2] or "").." • ?"..missingRecipes end end
  if #lines>0 then st(recipeinfo,table.concat(lines,"\n"));shown(recipeinfo,true) else shown(recipeinfo,false)end
  if d.base then
   st(fence,"Рес. "..q.billPage.."/"..q.billPages)
   local missing=0;for _,v in ipairs(bill)do if v.have<v.need then missing=missing+1 end end
   if not q.baseProtection then st(fenceinfo,q.origin and (missing>0 and ("Не хватает: "..missing.." видов") or missingRecipes>0 and "Проверь рецепты" or "Материалы есть • проверь рецепты") or "Выбери место на свободной земле")end
  end
  place(status,(#bill>0 or d.base) and -93 or #groups(q)>3 and -74 or -62);place(tip,(#bill>0 or d.base) and -119 or #groups(q)>3 and -101 or -88);st(tip,d.tip or (d.turkey and "Приманка и клетка вручную" or "Зелёный: можно • красный: преграда"))
  st(status,q.status)
 end
 -- Public-to-module internal commands used only by the actual panel and regression tests.
 q.setAnchor=function()local ok=anchor(q);q.refresh();return ok end
 q.start=function()confirm(q);q.refresh()end;q.pause=function()stop(q,"Пауза");q.refresh()end
 q.templates=TYPES
 q.configure=function(kind,sz,rot,extra,fenceFlag)
  if q.running or q.pending or not TYPES[kind] or not SIZES[sz] then return false end
  q.type,q.size,q.rotation,q.extra,q.fence=kind,sz,math.floor(rot or 0)%4,math.max(0,math.min(2,math.floor(extra or 0))),not TYPES[kind].base and not not fenceFlag;build(q);q.refresh();return true
 end
 local controls=p.HUD.controls or p.HUD;local overlay=controls:AddChild(W("BlueprintLandmarks"));overlay:SetClickable(false);overlay:Hide();q.overlay=overlay
 if overlay.MoveToBack then pcall(overlay.MoveToBack,overlay) end
 local markers={};q.markers=markers
 local palette={unknown={.89,.75,.49,.8},valid={.65,.91,.49,.85},blocked={.99,.40,.29,.84},done={.49,.72,.44,.60},existing={.49,.72,.44,.60},pending={1,.84,.42,1},missing={.9,.6,.35,.80},fence={.87,.66,.42,.9},gate={.44,.78,1,.95},bait={1,.64,.20,1},lure={1,.4,.3,1},path={.44,.78,1,.95}}
 local function marker(i)
  if markers[i] then return markers[i] end
  local g=overlay:AddChild(W("BlueprintPoint"));g:SetClickable(false)
  local a=g:AddChild(I("images/global.xml","square.tex"));a:SetSize(12,2);a:SetClickable(false)
  local b=g:AddChild(I("images/global.xml","square.tex"));b:SetSize(2,12);b:SetClickable(false)
  local t=label(g,0,12,"",17);g:Hide();local m={root=g,a=a,b=b,t=t,visible=false};markers[i]=m;return m
 end
 local candidates={};local signature=nil;local elapsed=0;local sinceSelect=1;local lastRev=nil;local lastStyleRev=nil;local shownOverlay=false
 local function hideOverlay()
  if shownOverlay then overlay:Hide();shownOverlay=false end
  signature=nil;sinceSelect=1;lastRev=nil;lastStyleRev=nil
 end
 q.hidePreview=function()
  q.confirm=false
  if q.running then stop(q,"Пауза: план скрыт") end
  hideOverlay()
 end
 local function put(m,pt,sx,sy,wp,sc,syScale)
  local x,y=(sx-wp.x)/sc,(sy-wp.y)/syScale
  if m.px==nil or math.abs(m.px-x)>.03 or math.abs(m.py-y)>.03 then m.root:SetPosition(x,y,0);m.px,m.py=x,y end
  local code=pt.kind or pt.state;local c=palette[code] or palette.unknown
  local g=not pt.kind and groupFor(q,pt);local caption=pt.label or (pt.kind=="gate" and "В" or pt.kind=="bait" and "Приманка" or g and (#groups(q)>1 or g.recipe) and g.short or "")
  if m.code~=code then m.code=code;m.a:SetTint(unpack(c));m.b:SetTint(unpack(c)) end
  local iconKey=TYPES[q.type].base and g and (g.recipe or (g.ids and g.ids[1])) or nil
  if iconKey and bind then
   if not m.icon then m.icon=bind(m.root,nil,0,15,24,g.short)end
   if m.iconKey~=iconKey then m.iconKey=iconKey;m.icon(iconKey)end
   caption=""
  elseif m.icon and m.iconKey then m.iconKey=nil;m.icon(nil) end
  st(m.t,caption);if not m.visible then m.root:Show();m.visible=true end
 end
 local function hide(m)if m and m.visible then m.root:Hide();m.visible=false end end
 local function project(dt)
  if not visible(q) or q.catalog or not q.origin then hideOverlay();return end
  local sim=rawget(_G,"TheSim");local wp,wy=read(controls,"GetWorldPosition");if type(wp)=="number" then wp={x=wp,y=wy}end;local scale,ys=read(controls,"GetScale");if type(scale)=="number" then scale={x=scale,y=ys or scale}end;local sc=scale and scale.x;local syScale=scale and (scale.y or scale.x)
  if not wp or not finite(wp.x) or not finite(wp.y) or not finite(sc) or sc<=0 or not finite(syScale) or syScale<=0 then hideOverlay();return end
  local sw,sh=read(sim,"GetScreenSize");if not finite(sw) or not finite(sh) then sw,sh=1536,710 end
  dt=finite(dt) and math.max(0,math.min(.25,dt)) or .05;sinceSelect=sinceSelect+dt
  local px,_,pz=pos(q.p)
  -- Ground points share one projection plane. Derive its exact homography
  -- from native screen coordinates, validate at two additional points, and
  -- fall back to per-point native projection if the mobile port differs.
  -- This is camera-ground geometry only, not a gameplay prediction.
  local sig={wp.x,wp.y,sc,syScale,sw,sh,px or 0,pz or 0};local sample={}
  local ox,oz=q.origin.x,q.origin.z;local unit=4
  local function native(x,z)return read(sim,"GetScreenPos",x,0,z)end
  local probesOK=true
  for _,offset in ipairs({{0,0},{1,0},{0,1},{1,1}})do local x,y=native(ox+unit*offset[1],oz+unit*offset[2]);if not finite(x) or not finite(y) then probesOK=false;break end;sample[#sample+1]={x=x,y=y};sig[#sig+1]=x;sig[#sig+1]=y end
  local p0,p1,p2,p3=unpack(sample);local g,h=nil,nil
  if probesOK then
   local ax,ay=p1.x-p3.x,p1.y-p3.y;local bx,by=p2.x-p3.x,p2.y-p3.y
   local sx,sy=p0.x-p1.x-p2.x+p3.x,p0.y-p1.y-p2.y+p3.y
   local det=ax*by-bx*ay
   if math.abs(sx)+math.abs(sy)<.00001 then g,h=0,0 elseif math.abs(det)>.00001 then g=(sx*by-bx*sy)/det;h=(ax*sy-sx*ay)/det end
  end
  local projectPoint=native
  if finite(g) and finite(h) then
   local a,b,c=p1.x-p0.x+g*p1.x,p2.x-p0.x+h*p2.x,p0.x
   local d,e,f=p1.y-p0.y+g*p1.y,p2.y-p0.y+h*p2.y,p0.y
   local function plane(x,z)
    local u,v=(x-ox)/unit,(z-oz)/unit;local w=1+g*u+h*v
    if not finite(w) or w<.15 then return nil end
    return (a*u+b*v+c)/w,(d*u+e*v+f)/w
   end
   local ok=true
   for _,offset in ipairs({{-6,9},{10,-4}})do
    local x,z=ox+offset[1],oz+offset[2];local nx,ny=native(x,z);local mx,my=plane(x,z)
    if not finite(nx) or not finite(ny) or not finite(mx) or not finite(my) or math.abs(mx-nx)>.30 or math.abs(my-ny)>.30 then ok=false;break end
   end
   if ok then projectPoint=function(x,z)local a,b=plane(x,z);if finite(a) and finite(b) then return a,b end;return native(x,z)end end
  end
  q.projectionNative=projectPoint==native
  local moving=not probesOK or not signature or #signature~=#sig
  if not moving and signature then for i,v in ipairs(sig)do if math.abs(v-signature[i])>.015 then moving=true;break end end end
  local revision=q.revision or 0;local styleRevision=q.styleRevision or 0
  local selectNow=lastRev~=revision or sinceSelect>=.09 and moving or sinceSelect>=.25 and styleRevision~=lastStyleRev or sinceSelect>=.6
  if moving or selectNow then signature=sig end
  if selectNow then
   candidates={};sinceSelect=0;lastRev=revision;lastStyleRev=styleRevision
   local function add(pt)
    if #candidates>=96 or px and (pt.x-px)^2+(pt.z-pz)^2>28^2 then return end
    local x,y=projectPoint(pt.x,pt.z)
    if finite(x) and finite(y) and x>=-48 and y>=-48 and x<=sw+48 and y<=sh+48 then candidates[#candidates+1]={pt=pt,x=x,y=y} end
   end
   for _,pt in ipairs(q.manual)do add(pt)end
   for _,pt in ipairs(q.points)do if pt.state~="done" and pt.state~="existing" then add(pt)end end
   for _,pt in ipairs(q.points)do if pt.state=="done" or pt.state=="existing" then add(pt)end end
  end
  for i,v in ipairs(candidates)do
   if moving and not selectNow then v.x,v.y=projectPoint(v.pt.x,v.pt.z)end
   if finite(v.x) and finite(v.y) and v.x>=0 and v.y>=0 and v.x<=sw and v.y<=sh then put(marker(i),v.pt,v.x,v.y,wp,sc,syScale)else hide(markers[i])end
  end
  for i=#candidates+1,#markers do hide(markers[i])end
  if not shownOverlay then overlay:Show();shownOverlay=true end
 end
 local frame=type(overlay.StartUpdating)=="function";if frame then
  overlay.OnUpdate=function(_,dt)if not q.closed then project(dt)end end;overlay:StartUpdating()
 end
 local sim=rawget(_G,"TheSim")
 if sim and type(sim.GetPersistentString)=="function" then
  sim:GetPersistentString("mw_bp_pos",function(ok,data)if ok and type(data)=="string" and not q.closed then for line in data:gmatch("[^\n]+")do local key,x,y=line:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$");x,y=tonumber(x),tonumber(y);if key=="_mq4blueprint" and finite(x) and finite(y) then w:SetPosition(x,y,0);break end end end end)
  sim:GetPersistentString("mw_bp_mult",function(ok,data)if ok and type(data)=="string" and not q.closed then for line in data:gmatch("[^\n]+")do local key,n=line:match("^([^=]+)=([%d%.]+)$");n=tonumber(n);if key=="_mq4blueprint" and finite(n) then n=math.max(.5,math.min(2,n));w.MW_mult=n;w:SetScale(n,n,n);break end end end end)
 end
 q.task=p:DoPeriodicTask(.05,function()
  if rawget(_G,"ThePlayer")~=p or rawget(_G,"TheWorld")~=q.world or p.HUD~=q.hud or not valid(p) then close(q);return end
  if not q.running and not q.pending and now()<(q.nextIdle or 0) then return end
  q.nextIdle=now()+.15
  local ok,err=pcall(tick,q);if not ok then stop(q,"Ошибка планировки");local report=rawget(_G,"TK_REPORT");if report and not q.reported then q.reported=true;report("blueprint",err) end end
  if now()>=(q.nextRefresh or 0) or q.status~=q.previousStatus then q.nextRefresh=now()+.15;q.previousStatus=q.status;q.styleRevision=(q.styleRevision or 0)+1;q.refresh() end;if not frame and now()>=(q.nextProject or 0) then q.nextProject=now()+.10;project(.10) end
 end)
 q.refresh();return q
end
local last
return function(on)
 if on=="get" then return last end
 if not on then if last then close(last);last=nil end;return true end
 local p=rawget(_G,"ThePlayer");if not p or not p.HUD or not rawget(_G,"TheWorld") then return false,"Нет HUD" end
 if last and not last.closed and last.p==p and last.hud==p.HUD and last.world==rawget(_G,"TheWorld") then return true end
 if last then close(last);last=nil end
 if p._tkBlueprint then close(p._tkBlueprint) end
 local ok,q=pcall(make,p);if not ok then if p._tkBlueprint then close(p._tkBlueprint) end;return false,tostring(q) end;last=q;return true
end
