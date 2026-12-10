-- Smart Kitchen R17: batch scheduler.
local RADIUS=16 -- 4 world tiles
local MAX_POTS=10
-- Local client only; no remote console or server-side code.
local cooking=require("cooking")
local aliases={cookedsmallmeat="smallmeat_cooked",cookedmonstermeat="monstermeat_cooked",cookedmeat="meat_cooked"}
local pots={cookpot=true,portablecookpot=true,archive_cookpot=true}
local fridges={icebox=true,saltbox=true}
local ru={meatballs="Фрикадельки",perogies="Пельмени",dragonpie="Пирог из питайи",honeyham="Медовый рулет",honeynuggets="Медовые кусочки",fishsticks="Рыбные палочки",bonestew="Мясное рагу",butterflymuffin="Маффин",trailmix="Ореховая смесь",fruitmedley="Фруктовый салат",baconeggs="Яичница с беконом",waffles="Вафли",ratatouille="Рататуй",jellybeans="Желейные бобы",monsterlasagna="Лазанья монстра",wetgoop="Несъедобная жижа",meat="Мясо",monstermeat="Мясо монстра",smallmeat="Кусочек мяса",ice="Лёд",berries="Ягоды",berries_juicy="Сочные ягоды",bird_egg="Яйцо",honey="Мёд",twigs="Ветки",carrot="Морковь",potato="Картофель",tomato="Помидор",corn="Кукуруза",dragonfruit="Питайя",fish="Рыба",pondfish="Рыба",pumpkin="Тыква",mushroom="Гриб",butterflywings="Крылья бабочки"}
local function name(n) return ru[n] or (STRINGS.NAMES and STRINGS.NAMES[n:upper()]) or n end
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
 local limit=#keys>26;while #keys>26 do table.remove(keys) end
 local path,need,steps={}, {},0
 local function visit(depth,first,cost)
  if depth==5 then
   steps=steps+1
   local hit=outcome(pot,rs,path)
   if hit then
    local qty=capacity(stock,need);local prev=found[hit.n]
    -- Prefer lower ingredient cost, then more repeatable batches.
    if not prev or cost<prev.cost-.001 or (math.abs(cost-prev.cost)<.001 and qty>prev.qty) then
     local list={};for i,n in ipairs(path) do list[i]=n end
     found[hit.n]={name=hit.n,r=hit.r,list=list,qty=qty,cost=cost}
    end
   end
   if steps%80==0 then coroutine.yield() end
   return
  end
  for i=first,#keys do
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
  for _,w in ipairs({old.root,old.panel}) do if w and w.inst and w.inst:IsValid() then w:Kill() end end
 end
 p._mqkitchen=nil;p._mq4kitchen=nil
 if not on then return end
 local S={active=false,options=false,done=0,qty=1,sort="hunger",page=1,next=0,found={}}
 p._mqkitchen=S
 local W=require("widgets/widget");local I=require("widgets/image");local T=require("widgets/text");local B=require("widgets/imagebutton")
 local function valid(w) return w and w.inst and w.inst:IsValid() end
 local function inv() return p.replica.inventory end
 local function editing() return rawget(_G,"MW_BP_SCREEN")~=nil end
 local function hud() return ThePlayer==p and TheFrontEnd:GetActiveScreen()==p.HUD and not editing() end
 local function rect(w,x,y,a,b,r,g,c,alpha)
  local q=w:AddChild(I("images/global.xml","square.tex"));q:SetPosition(x,y,0);q:ScaleToSize(a,b);q:SetTint(r,g,c,alpha or 1);q:SetClickable(false);return q
 end
 local function txt(w,x,y,size,s,width)
  local t=w:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,size,s));t:SetPosition(x,y,0);t:SetColour(.96,.95,.90,1);t:SetClickable(false)
  if width and t.SetRegionSize then t:SetRegionSize(width,size+9);t:SetHAlign(ANCHOR_MIDDLE) end
  return t
 end
 local function button(w,x,y,a,b,s,fn)
  local q=w:AddChild(B("images/global.xml","square.tex","square.tex","square.tex"))
  q:SetPosition(x,y,0);q.image:ScaleToSize(a,b);q.image:SetTint(.18,.26,.29,1)
  if q.SetFocusScale then q:SetFocusScale(1,1,1) end
  local t=txt(q,0,0,28,s,a-5)
  q:SetOnClick(function() if hud() then fn() end end)
  return q,t
 end
 local function art(w,n,x,y,size)
  local bind=rawget(_G,"MQ4_ICON_BIND")
  if bind then return bind(w,n,x,y,size,"ЕДА") end
  local t=txt(w,x,y,18,"ЕДА",size);return function() end
 end
 local function available(e)
  return e and e:IsValid() and not e:HasTag("burnt") and not e:HasTag("burning") and p:GetDistanceSqToInst(e)<=(pots[e.prefab] and RADIUS*RADIUS or 36)
 end
 local function isopen(e)
  return available(e) and e.replica.container and e.replica.container:IsOpenedBy(p)
 end
 local function openedpot()
  local best,d;local i=inv();if not i then return nil end
  for e in pairs(i:GetOpenContainers() or {}) do
   if pots[e.prefab] and isopen(e) and e.replica.container:IsEmpty() and not e.replica.container:IsBusy() and not e.replica.container:IsReadOnlyContainer() then
    local x=p:GetDistanceSqToInst(e);if not d or x<d then best,d=e,x end
   end
  end
  return best
 end
 local function candidates(seed,recipe)
  local x,y,z=p.Transform:GetWorldPosition()
  local list,seen={},{}
  local function add(e)
   if seen[e] or not available(e) or not pots[e.prefab] or e:HasTag("donecooking") then return end
   local c=e.replica and e.replica.container
   if not c or c:GetNumSlots()~=4 or c:AcceptsStacks() or c:IsBusy() or c:IsReadOnlyContainer() or not c:CanBeOpened() or not c:IsEmpty() then return end
   if recipe then
    local hit=outcome(e.prefab,recipeorder(e.prefab),recipe.list)
    if not hit or hit.n~=recipe.name then return end
   end
   seen[e]=true;list[#list+1]=e
  end
  if seed then add(seed) end
  local near=TheSim:FindEntities(x,y,z,RADIUS) or {}
  table.sort(near,function(a,b) return p:GetDistanceSqToInst(a)<p:GetDistanceSqToInst(b) end)
  for _,e in ipairs(near) do if #list>=MAX_POTS then break end;add(e) end
  return list
 end
 local function sources()
  local rows,stock,seen={},{},{}
  local function add(c,kind)
   if not c then return end
   for slot,e in pairs(c:GetItems() or {}) do
    if type(slot)=="number" and e and e:IsValid() and not seen[e] and cooking.IsCookingIngredient(e.prefab) and e.prefab~="spoiled_food" then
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
  for e in pairs(i:GetOpenContainers() or {}) do
   if fridges[e.prefab] and isopen(e) then
    local c=e.replica.container
    if not c.IsReadOnlyContainer or not c:IsReadOnlyContainer() then add(c,"fridge") end
   end
  end
  return rows,stock
 end
 local function signature(pot,stock)
  local a={};for n,v in pairs(stock) do a[#a+1]=n.."="..v.count end;table.sort(a)
  return tostring(pot.GUID)..":"..table.concat(a,",")
 end
 local function potslots(e)
  local c=e.replica.container;local list={}
  for i=1,4 do local q=c:GetItemInSlot(i);if q then list[#list+1]=q.prefab end end
  return list
 end
 local root=p.HUD:AddChild(W("KitchenAnchor"));S.root=root
 root:SetHAnchor(ANCHOR_LEFT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0)
 local w=root:AddChild(W("KitchenQuick"));w:SetPosition(180,-245,0);w.MW_bs=1;w._mq4present=true;p._mq4kitchen=w
 rect(w,0,0,330,100,.07,.11,.13,.97);rect(w,0,48,330,4,.37,.77,.65,1)
 art(w,"cookpot",-119,9,47)
 local mainstatus=txt(w,0,-26,24,"Открой пустой казан",320)
 local panel=p.HUD:AddChild(W("KitchenOptions"));S.panel=panel
 panel:SetHAnchor(ANCHOR_MIDDLE);panel:SetVAnchor(ANCHOR_MIDDLE);panel:SetPosition(0,0,0);panel:SetScaleMode(SCALEMODE_PROPORTIONAL);panel:Hide()
 rect(panel,0,0,1160,660,.055,.085,.10,.99);rect(panel,0,327,1160,5,.37,.77,.65,1)
 rect(panel,-207,-13,650,464,.09,.14,.16,1);rect(panel,302,-13,420,464,.09,.14,.16,1)
 txt(panel,-333,286,40,"УМНАЯ КУХНЯ")
 local info=txt(panel,0,230,27,"Открой пустой казан",1100)
 local selectname=txt(panel,302,129,28,"Выбери блюдо",400)
 local setart=art(panel,"cookpot",302,52,80)
 local ingredients=txt(panel,302,-20,24,"",420)
 local ingredients2=txt(panel,302,-50,24,"",420)
 local stats=txt(panel,302,-83,24,"",420)
 local quantity=txt(panel,302,-122,29,"Порций: 1",420)
 local status=txt(panel,0,-301,26,"",1100)
 local refresh,select,open,stop,start
 local function say(s) mainstatus:SetString(s);status:SetString(s) end
 local function close() S.options=false;panel:Hide() end
 button(panel,475,286,160,56,"Закрыть",close)
 button(w,-8,16,150,52,"Кухня",function() open() end)
 local _,quicktext=button(w,111,16,92,52,"Стоп",function() if S.active then stop("Остановлено") else open() end end)
 local sortlabels={{"hunger","Сытость"},{"health","Здоровье"},{"sanity","Рассудок"},{"qty","Порции"}}
 local sortbtn={}
 for j,v in ipairs(sortlabels) do
  local key=v[1];sortbtn[j]=button(panel,-439+(j-1)*142,166,135,46,v[2],function() S.sort=key;S.page=1;refresh() end)
 end
 local cards={}
 for j=1,5 do
  local idx=j;local cy=104-(j-1)*64
  local q,t=button(panel,-207,cy,620,56,"",function() local n=S.display and S.display[idx];if n then select(n) end end)
  t:SetPosition(-65,8,0);t:SetSize(28);if t.SetRegionSize then t:SetRegionSize(390,36) end
  local a=art(q,"cookpot",-277,0,42)
  local detail=txt(q,195,-5,24,"",200)
  cards[j]={q=q,t=t,a=a,d=detail}
 end
 local pagetxt=txt(panel,-207,-235,24,"1 / 1")
 button(panel,-402,-235,100,48,"‹",function() S.page=math.max(1,S.page-1);refresh() end)
 button(panel,-12,-235,100,48,"›",function() S.page=S.page+1;refresh() end)
 button(panel,175,-164,76,48,"−",function() S.qty=math.max(1,S.qty-1);refresh() end)
 button(panel,302,-164,112,48,"Макс.",function() local x=S.found[S.selected];if x then S.qty=math.min(40,x.qty);refresh() end end)
 button(panel,429,-164,76,48,"+",function() local x=S.found[S.selected];if x then S.qty=math.min(40,x.qty,S.qty+1);refresh() end end)
 button(panel,302,-228,380,58,"ГОТОВИТЬ",function() start() end)
 local function sortval(a) return S.sort=="qty" and a.qty or (a.r[S.sort] or 0) end
 refresh=function()
  if not S.options then return end
  local list={};for _,x in pairs(S.found) do list[#list+1]=x end
  table.sort(list,function(a,b) local x,y=sortval(a),sortval(b);if x==y then return a.name<b.name end;return x>y end)
  local pages=math.max(1,math.ceil(#list/5));S.page=math.max(1,math.min(pages,S.page));pagetxt:SetString(S.page.." / "..pages)
  S.display={}
  for j,c in ipairs(cards) do
   local x=list[(S.page-1)*5+j]
   if x then
    c.q:Show();S.display[j]=x.name;c.t:SetString(name(x.name));c.a(x.name);c.d:SetString("×"..x.qty.." | "..math.floor(sortval(x)))
    c.q.image:SetTint(x.name==S.selected and .16 or .13,x.name==S.selected and .43 or .21,x.name==S.selected and .36 or .25,1)
   else c.q:Hide() end
  end
  for j,v in ipairs(sortlabels) do sortbtn[j].image:SetTint(v[1]==S.sort and .16 or .13,v[1]==S.sort and .43 or .21,v[1]==S.sort and .36 or .25,1) end
  local x=S.found[S.selected]
  if not x then selectname:SetString("Выбери блюдо");setart("cookpot");ingredients:SetString("");ingredients2:SetString("");stats:SetString("");quantity:SetString("Порций: —");return end
  S.qty=math.max(1,math.min(40,x.qty,S.qty))
  selectname:SetString(name(x.name));setart(x.name)
  ingredients:SetString(name(x.list[1]).." + "..name(x.list[2]))
  ingredients2:SetString(name(x.list[3]).." + "..name(x.list[4]))
  stats:SetString(string.format("Зд %+g  Еда %+g  Расс %+g",x.r.health,x.r.hunger,x.r.sanity))
  quantity:SetString("Порций: "..S.qty.." / "..x.qty)
 end
 select=function(n) S.selected=n;S.qty=1;refresh() end
 open=function()
  if S.active then say("Сначала останови готовку");return end
  local f=p._mq7;if f and f.farmoptions then say("Закрой панель огорода");return end
  S.options=true;panel:Show();S.sig=nil;S.job=nil;S.found={};S.selected=nil;S.page=1;refresh()
 end
 local function idle(pc)
  if not pc or not pc:IsEnabled() or pc:IsBusy() or pc:IsDoingOrWorking() or pc.directwalking or pc.dragwalking or pc.placer or pc.deployplacer or p:GetBufferedAction() or p:HasTag("moving") then return false end
  local i=inv();if not i or i:GetActiveItem() or i:IsHeavyLifting() or (i.classified and i.classified.IsBusy and i.classified:IsBusy()) then return false end
  return not (p.replica.rider and p.replica.rider:IsRiding())
 end
 local function danger()
  if p:HasTag("attack") or p:HasTag("playerghost") then return true end
  local c=p.replica.combat;local e=c and c:GetTarget()
  return e and e:IsValid() and p:GetDistanceSqToInst(e)<=36 and e.replica.combat and e.replica.combat:GetTarget()==p
 end
 local function scene(pc,e,kind)
  local l,r=pc:GetSceneItemControllerAction(e)
  local a,right
  if l and l.action==kind and l.target==e then a=l elseif r and r.action==kind and r.target==e then a=r;right=true end
  if not a then return false end
  if pc.ismastersim then pc:DoAction(a)
  elseif right and RPC.ControllerAltActionButton then SendRPCToServer(RPC.ControllerAltActionButton,kind.code,e,true,nil,kind.mod_name)
  elseif not right and RPC.ControllerActionButton then SendRPCToServer(RPC.ControllerActionButton,kind.code,e,true,nil,kind.mod_name)
  else return false end
  return true
 end
 stop=function(msg)
  S.active=false;S.pending=nil;S.phase=nil;S.job=nil;S.jobs=nil;S.owner=nil;S.next=0;S.paused=nil
  quicktext:SetString("Откр.");say(msg or "Остановлено")
 end
 start=function()
  if S.active then return end
  if p._mqpause then say("Сними общую паузу");return end
  if danger() then say("Сначала закончи бой");return end
  local farm=p._mq7;if farm and (farm.tilling or farm.farmoptions or (farm.farmmode or 0)>0) then say("Останови огород");return end
  local auto=p._mq178r
  if auto and auto.fishing and auto.fishing.active then say("Останови рыбалку");return end
  local pot=openedpot();local x=S.found[S.selected]
  if not pot or not x or pot~=S.pot then say("Открой пустой казан и выбери блюдо");return end
  if S.job then say("Дождись завершения подбора");return end
  if not idle(p.components.playercontroller) then say("Освободи руки и остановись");return end
  local _,stock=sources();local qty=capacity(stock,counts(x.list))
  if qty<S.qty then S.sig=nil;say("Запасы изменились");return end
  local r=outcome(pot.prefab,recipeorder(pot.prefab),x.list)
  if not r or r.n~=x.name then S.sig=nil;say("Рецепт изменился");return end
  local list=candidates(pot,x)
  if #list==0 then say("Нет свободных казанов");return end
  S.active=true;S.done=0;S.target=S.qty;S.recipe=x;S.need=counts(x.list);S.pending=nil;S.next=GetTime()+.2;S.job=nil
  S.jobs={};S.owner=nil;S.inflight=0
  local ax,ay,az=p.Transform:GetWorldPosition();S.origin={x=ax,z=az}
  for _,e in ipairs(list) do S.jobs[#S.jobs+1]={pot=e,phase="free",loaded={}} end
  close();quicktext:SetString("Стоп");say("0/"..S.target.." • казанов: "..#S.jobs)
 end
 local function total(i)
  local n=0
  for _,e in pairs(i:GetItems() or {}) do if e.prefab==S.recipe.name then n=n+stack(e) end end
  local bag=i:GetOverflowContainer()
  if bag then for _,e in pairs(bag:GetItems() or {}) do if e.prefab==S.recipe.name then n=n+stack(e) end end end
  return n
 end
 local function inrange(e)
  if not available(e) then return false end
  local x,y,z=e.Transform:GetWorldPosition()
  return (x-S.origin.x)^2+(z-S.origin.z)^2<=RADIUS*RADIUS
 end
 local function progress()
  local n=0
  for _,j in ipairs(S.jobs or {}) do if j.phase=="cooking" or j.phase=="harvest" then n=n+1 end end
  return S.done.."/"..S.target.." • казаны "..n.."/"..#S.jobs
 end
 local function abandon(j)
  if j.phase~="free" and j.phase~="skip" then S.inflight=math.max(0,S.inflight-1) end
  j.phase="skip";if S.owner==j then S.owner=nil end
 end
 local function checkpending(now,i)
  local q=S.pending;if not q then return false end
  local j=q.job;local e=j.pot
  if not inrange(e) or not e.replica or not e.replica.container then stop("Казан недоступен. Проверь содержимое");return true end
  local c=e.replica.container;local yes=false
  if q.kind=="move" then
   if not isopen(e) then stop("Казан закрыт. Проверь продукты");return true end
   if c:IsBusy() or (i.classified and i.classified.IsBusy and i.classified:IsBusy()) then
    if now>=q.deadline then stop("Перенос не подтверждён") end;return true
   end
   local cur=counts(potslots(e));yes=equal(cur,q.expected)
   if yes then j.loaded=q.expected
   elseif not equal(cur,j.loaded) then stop("Содержимое казана изменилось");return true end
  elseif q.kind=="cook" then
   yes=e:HasTag("donecooking") or not c:CanBeOpened()
   if yes then j.phase="cooking";j.deadline=now+math.max(180,(S.recipe.r.cooktime or 1)*120);S.owner=nil end
  elseif q.kind=="harvest" then
   yes=not e:HasTag("donecooking") and total(i)>q.before
   if yes then
    S.done=S.done+1;S.inflight=S.inflight-1;j.phase="free";j.loaded={};S.owner=nil
    if S.done>=S.target then stop("Готово: "..S.done.."/"..S.target);return true end
   end
  elseif q.kind=="open" then
   yes=isopen(e)
   if yes then
    if not equal(counts(potslots(e)),j.loaded) then
     if next(j.loaded) then stop("Содержимое казана изменилось");return true end
     abandon(j)
    else j.phase="fill" end
   end
  end
  if yes then S.pending=nil;S.next=now+.25
  elseif now>=q.deadline then
   if q.kind=="open" and not next(j.loaded) then abandon(j);S.pending=nil;S.next=now+.25
   else stop("Нет подтверждения: проверь казан") end
  end
  return true
 end
 local function activeTick(now,i)
  if p:HasTag("playerghost") then stop("Персонаж погиб");return end
  if p._mqpause or not hud() or danger() then
   if not S.paused then S.paused=now end
   say(p._mqpause and "Общая пауза" or "Пауза: меню / бой");return
  elseif S.paused then
   local dt=now-S.paused;S.paused=nil
   if S.pending then S.pending.deadline=S.pending.deadline+dt end
   for _,j in ipairs(S.jobs) do if j.deadline then j.deadline=j.deadline+dt end end
  end
  if now<S.next then return end
  if checkpending(now,i) then return end
  for _,j in ipairs(S.jobs) do
   if j.phase=="cooking" then
    local e=j.pot
    if not inrange(e) or not e.replica or not e.replica.container then stop("Казан вне доступа");return end
    if e:HasTag("donecooking") then j.phase="harvest"
    elseif now>(j.deadline or now+1) then stop("Готовка не завершилась");return
    elseif e.replica.container:CanBeOpened() then stop("Готовка прервана");return end
   end
  end
  local pc=p.components.playercontroller
  if not idle(pc) then return end
  local j=S.owner
  if not j then
   if S.done+S.inflight<S.target then
    local _,stock=sources()
    if capacity(stock,S.need)>0 then
     for _,v in ipairs(S.jobs) do
      if v.phase=="free" then
       local e=v.pot;local c=inrange(e) and e.replica and e.replica.container
       if c and c:CanBeOpened() and c:IsEmpty() and not c:IsBusy() and not e:HasTag("donecooking") then
        j=v;j.phase="open";j.loaded={};S.inflight=S.inflight+1;break
       else v.phase="skip" end
      end
     end
    end
   end
   if not j then for _,v in ipairs(S.jobs) do if v.phase=="harvest" then j=v;break end end end
   S.owner=j
  end
  if not j then
   if S.inflight==0 then
    local _,stock=sources()
    if capacity(stock,S.need)==0 then say("Нужны продукты • "..S.done.."/"..S.target);return end
    stop("Нет свободных казанов: "..S.done.."/"..S.target)
   else say(progress()) end
   return
  end
  local e=j.pot;local c=inrange(e) and e.replica and e.replica.container
  if not c or c:GetNumSlots()~=4 or c:AcceptsStacks() or c:IsReadOnlyContainer() then
   if (j.phase=="open" or j.phase=="fill") and not next(j.loaded) then abandon(j);return end
   stop("Казан недоступен. Проверь продукты");return
  end
  if j.phase=="harvest" then
   if i:IsFull() then say("Освободи инвентарь");return end
   if scene(pc,e,ACTIONS.HARVEST) then S.pending={job=j,kind="harvest",before=total(i),deadline=now+15};say("Забираю • "..progress())
   else say("Подойди к готовому казану") end
   return
  end
  if j.phase=="open" then
   if isopen(e) then
    if not equal(counts(potslots(e)),j.loaded) then
     if next(j.loaded) then stop("Содержимое казана изменилось") else abandon(j) end;return
    end
    j.phase="fill"
   elseif c:CanBeOpened() and scene(pc,e,ACTIONS.RUMMAGE) then
    S.pending={job=j,kind="open",deadline=now+15};return
   else
    if next(j.loaded) then say("Открой текущий казан") else abandon(j) end
    return
   end
  end
  if j.phase~="fill" then S.owner=nil;return end
  if not isopen(e) then j.phase="open";return end
  if c:IsBusy() then return end
  local list=potslots(e);local actual=counts(list)
  if not equal(actual,j.loaded) then stop("Содержимое казана изменилось");return end
  if #list==4 then
   local hit=outcome(e.prefab,recipeorder(e.prefab),list)
   if not equal(actual,S.need) or not hit or hit.n~=S.recipe.name then stop("Рецепт не совпал");return end
   local widget=c:GetWidget();local b=widget and widget.buttoninfo
   if not b or not b.fn or (b.validfn and not b.validfn(e)) then stop("Кнопка готовки недоступна");return end
   b.fn(e,p);S.pending={job=j,kind="cook",deadline=now+10};say("Запускаю • "..progress());return
  end
  local rows,stock=sources();local want
  for _,n in ipairs(S.recipe.list) do if (actual[n] or 0)<S.need[n] then want=n;break end end
  if not want then stop("Ошибка состава");return end
  for n,count in pairs(S.need) do
   if ((stock[n] and stock[n].count) or 0)<count-(actual[n] or 0) then say("Открой холодильник: "..name(n));return end
  end
  local best
  for _,r in ipairs(rows) do if r.e.prefab==want and (not r.c.IsBusy or not r.c:IsBusy()) and (not best or r.f<best.f) then best=r end end
  if not best then say("Жду продукты");return end
  if not c:CanTakeItemInSlot(best.e) then stop("Казан не принимает продукт");return end
  local expected={};for n,v in pairs(actual) do expected[n]=v end;expected[want]=(expected[want] or 0)+1
  if not best.c.MoveItemFromCountOfSlot then stop("Нет переноса одного предмета");return end
  best.c:MoveItemFromCountOfSlot(best.slot,e,1)
  S.pending={job=j,kind="move",expected=expected,deadline=now+8};say(progress().." • "..(#list+1).."/4")
 end
 local function tick()
  if p._mqkitchen~=S or not valid(w) then return end
  local now=GetTime();local i=inv();if not i then return end
  if S.options and not hud() then close() end
  if S.options and not S.active then
   local pot=openedpot()
   if not pot then
    if S.pot then S.pot=nil;S.sig=nil;S.job=nil;S.found={};S.selected=nil;refresh() end
    info:SetString("Открой пустой казан");return
   end
   local _,stock=sources();local sig=signature(pot,stock)
   if sig~=S.sig then
    S.pot=pot;S.sig=sig;S.found={};S.selected=nil;S.page=1
    local pf=pot.prefab;local found=S.found;S.job=coroutine.create(function() return plan(pf,stock,found) end);S.limited=false
   end
   if S.job then
    local ok,x=coroutine.resume(S.job)
    if not ok then S.job=nil;say("Ошибка расчёта");return end
    if coroutine.status(S.job)=="dead" then S.job=nil;S.limited=x end
   end
   local n=0;for _ in pairs(S.found) do n=n+1 end
   if not S.scanat or now>=S.scanat then S.scanat=now+.6;S.nearcount=#candidates(pot,S.found[S.selected]) end
   info:SetString((S.job and "Подбираю: " or "Блюд: ")..n.." • казанов: "..(S.nearcount or 1).."/10"..(S.limited and " • часть продуктов" or ""))
   refresh();return
  end
  if S.active then activeTick(now,i) end
 end
 TheSim:GetPersistentString("mw_bp_pos",function(ok,data)
  if ok and data and p._mqkitchen==S and valid(w) then for l in data:gmatch("[^\n]+") do local n,x,y=l:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$");if n=="_mq4kitchen" then w:SetPosition(tonumber(x),tonumber(y),0);break end end end
 end)
 TheSim:GetPersistentString("mw_bp_mult",function(ok,data)
  if ok and data and p._mqkitchen==S and valid(w) then for l in data:gmatch("[^\n]+") do local n,v=l:match("^([^=]+)=([%d%.]+)$");if n=="_mq4kitchen" then local m=math.max(.5,math.min(2.5,tonumber(v)));w.MW_mult=m;w:SetScale(m,m,m);break end end end
 end)
 quicktext:SetString("Откр.")
 S.task=p:DoPeriodicTask(.12,function()
  local ok,e=pcall(tick)
  if not ok then stop("Ошибка: см. чат");close();if S.task then S.task:Cancel();S.task=nil end;Networking_SystemMessage("Кухня: "..tostring(e)) end
 end,0)
end
