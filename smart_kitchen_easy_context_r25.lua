-- Smart Kitchen R19 Air (presentation only): bounded parallel batches, one normal player action at a time. Local client only; no remote console or server-side code.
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
  if old.contextTask then old.contextTask:Cancel() end
  for _,w in pairs({old.root,old.panel}) do if w and w.inst and w.inst:IsValid() then w:Kill() end end
 end
 p._mqkitchen=nil;p._mq4kitchen=nil
 if not on then return end
 local S={active=false,options=false,done=0,qty=1,sort="hunger",page=1,next=0,found={},limit=10,started=0}
 p._mqkitchen=S
 local W=require("widgets/widget");local I=require("widgets/image");local T=require("widgets/text");local B=require("widgets/imagebutton")
 local function valid(w) return w and w.inst and w.inst:IsValid() end
 local function inv() return p.replica.inventory end
 local function editing() return rawget(_G,"MW_BP_SCREEN")~=nil end
 local function hud() return ThePlayer==p and p:IsValid() and not p:HasTag("playerghost") and TheFrontEnd:GetActiveScreen()==p.HUD and not editing() end
 local function rect(w,x,y,a,b,r,g,c,alpha)
  local q=w:AddChild(I("images/global.xml","square.tex"));q:SetPosition(x,y,0);q:ScaleToSize(a,b);q:SetTint(r,g,c,alpha or 1);q:SetClickable(false);return q
 end
 local function txt(w,x,y,size,s,width)
  local t=w:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,size,s));t:SetPosition(x,y,0);t:SetColour(.98,.91,.95,1);t:SetClickable(false)
  if width and t.SetRegionSize then t:SetRegionSize(width,size+9);t:SetHAlign(ANCHOR_MIDDLE) end
  return t
 end
 local stop,close
 local function button(w,x,y,a,b,s,fn)
  local q=w:AddChild(B("images/global.xml","square.tex","square.tex","square.tex"))
  q:SetPosition(x,y,0);q.image:ScaleToSize(a,b);q.image:SetTint(.35,.23,.34,w==S.quick and .42 or 1)
  if q.SetFocusScale then q:SetFocusScale(1,1,1) end
  local t=txt(q,0,0,27,s,a-5)
  q:SetOnClick(function()
   if not hud() or p._mqkitchen~=S or not valid(q) then return end
   local ok,e=pcall(fn)
   if not ok then if stop then pcall(stop,"Ошибка кухни") end;if close then pcall(close) end;S.active=false;S.options=false;S.pending=nil;S.job=nil;if S.task then S.task:Cancel();S.task=nil end;if valid(S.panel) then S.panel:Hide() end;Networking_SystemMessage('Кухня: '..tostring(e)) end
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
 local function openedpot()
  local best,d;local i=inv();if not i then return nil end
  for e in pairs(i:GetOpenContainers() or {}) do
   if pots[e.prefab] and isopen(e) and e.replica.container:IsEmpty() and not e.replica.container:IsBusy() and (not e.replica.container.IsReadOnlyContainer or not e.replica.container:IsReadOnlyContainer()) then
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
  if usable(e) and available(e) then
   local c=e.replica.container
   if c:CanBeOpened() and not e:HasTag("donecooking") and c:GetNumSlots()==4 and not c:AcceptsStacks() and (not c.IsReadOnlyContainer or not c:IsReadOnlyContainer()) then
    if not c:IsOpenedBy(p) or (not c:IsBusy() and c:IsEmpty()) then return e end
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
 rect(w,0,-6,190,88,.10,.07,.12,.20);rect(w,0,36,190,2,.80,.52,.65,.32)
 art(w,"cookpot",-65,12,42)
 local mainstatus=txt(w,0,-22,21,"Кухня",186)
 local stage=txt(w,0,-44,18,"",186);stage:Hide()
 S.progressbar=rect(w,-93,-58,1,3,.65,.83,.68,1);S.progressbar:Hide()
 local panel=p.HUD:AddChild(W("KitchenOptions"));S.panel=panel
 panel:SetHAnchor(ANCHOR_LEFT);panel:SetVAnchor(ANCHOR_MIDDLE);panel:SetPosition(318,38,0);panel:SetScaleMode(SCALEMODE_PROPORTIONAL);panel:Hide()
 -- One compact three-row recipe browser, no full-screen blocker.
 rect(panel,0,0,600,380,.14,.09,.16,.97);rect(panel,0,188,600,3,.84,.57,.72,1)
 rect(panel,-151,8,278,194,.20,.13,.22,.92);rect(panel,148,3,294,194,.20,.13,.22,.92)
 txt(panel,-180,163,28,"КУХНЯ",212)
 local info=txt(panel,10,126,21,"Подойди к свободному казану",580)
 local selectname=txt(panel,148,79,23,"Выбери блюдо",286)
 local setart=art(panel,"cookpot",148,37,43)
 local ingredients=txt(panel,148,-1,18,"",288)
 local ingredients2=txt(panel,148,-25,18,"",288)
 local stats=txt(panel,148,-49,19,"",288)
 local quantity=txt(panel,148,-74,22,"Порций: 1",288)
 local status=txt(panel,0,-174,21,"",582)
 local refresh,select,open,start,schedule
 local limittext
 local function say(s)
  mainstatus:SetString(S.options and "Выбор блюда" or s);status:SetString(s)
 end
 local function sleep() if S.task then S.task:Cancel();S.task=nil end end
 close=function() S.options=false;panel:Hide();if not S.active then sleep();S.job=nil;S.sig=nil;S.pot=nil;S.found={};S.selected=nil;S.choice=nil;S.order=nil;mainstatus:SetString("Кухня") end end
 button(panel,252,163,80,42,"×",close)
 local _,quicktext=button(w,24,12,116,45,"Откр.",function() if S.active then stop("Остановлено") elseif S.options then close() else open() end end)
 local sortlabels={{"hunger","Сытость"},{"health","Здоровье"},{"sanity","Рассудок"},{"qty","Кол-во"}}
 local si=1;local sorttext
 local _,sl=button(panel,-15,163,166,42,sortlabels[1][2],function()
  si=si%#sortlabels+1;S.sort=sortlabels[si][1];S.page=1;S.order=nil;sorttext:SetString(sortlabels[si][2]);refresh()
 end);sorttext=sl
 local cards={}
 for j=1,3 do
  local idx=j;local cy=77-(j-1)*54
  local q,t=button(panel,-151,cy,270,49,"",function() local n=S.display and S.display[idx];if n then select(n) end end)
  t:SetPosition(20,9,0);t:SetSize(22);if t.SetRegionSize then t:SetRegionSize(210,29) end
  local a=art(q,"cookpot",-110,0,37)
  local detail=txt(q,20,-13,18,"",210)
  cards[j]={q=q,t=t,a=a,d=detail}
 end
 local pagetxt=txt(panel,-151,-83,21,"1 / 1")
 button(panel,-252,-83,67,43,"‹",function() S.page=math.max(1,S.page-1);refresh() end)
 button(panel,-50,-83,67,43,"›",function() S.page=S.page+1;refresh() end)
 button(panel,38,-110,66,42,"−",function() S.qty=math.max(1,S.qty-1);refresh() end)
 button(panel,148,-110,142,42,"Макс.",function() local x=(S.choice or S.found[S.selected]);if x then S.qty=math.min(100,x.qty);refresh() end end)
 button(panel,258,-110,66,42,"+",function() local x=(S.choice or S.found[S.selected]);if x then S.qty=math.min(100,x.qty,S.qty+1);refresh() end end)
 local nextpreview=0;local previewpots=0
 local limits={1,4,8,10};local li=4
 local _,lt=button(panel,-230,-132,120,42,"Казаны 10",function()
  li=li%#limits+1;S.limit=limits[li];limittext:SetString("Казаны "..S.limit);nextpreview=0;refresh()
 end);limittext=lt
 local _,go=button(panel,-79,-132,174,42,"ГОТОВИТЬ",function() start() end)
 local potinfo=txt(panel,148,-145,17,"До 10 казанов",290)
 local function sortval(a) return S.sort=="qty" and a.qty or (a.r[S.sort] or 0) end
 refresh=function()
  if not S.options then return end
  local list,new,seen={}, {}, {}
  for _,n in ipairs(S.order or {}) do local x=S.found[n];if x then list[#list+1]=x;seen[n]=true end end
  for n,x in pairs(S.found) do if not seen[n] then new[#new+1]=x end end
  table.sort(new,function(a,b) local x,y=sortval(a),sortval(b);if x==y then return a.name<b.name end;return x>y end)
  for _,x in ipairs(new) do list[#list+1]=x end
  S.order={};for j,x in ipairs(list) do S.order[j]=x.name end
  local pages=math.max(1,math.ceil(#list/#cards));S.page=math.max(1,math.min(pages,S.page));pagetxt:SetString(S.page.." / "..pages)
  S.display={}
  for j,c in ipairs(cards) do
   local x=list[(S.page-1)*#cards+j]
   if x and S.selected==x.name and S.choice then x=S.choice end
   if x then
    c.q:Show();S.display[j]=x.name;c.t:SetString(name(x.name));c.a(x.name);c.d:SetString("×"..x.qty.." | "..math.floor(sortval(x)))
    c.q.image:SetTint(x.name==S.selected and .53 or .30,x.name==S.selected and .32 or .20,x.name==S.selected and .48 or .29,1)
   else c.q:Hide() end
  end
  local x=(S.choice or S.found[S.selected])
  if not x then selectname:SetString("Выбери блюдо");setart("cookpot");ingredients:SetString("");ingredients2:SetString("");stats:SetString("");quantity:SetString("Порций: —");potinfo:SetString("");go:SetString("ГОТОВИТЬ");return end
  S.qty=math.max(1,math.min(100,x.qty,S.qty))
  selectname:SetString(name(x.name));setart(x.name)
  ingredients:SetString(name(x.list[1]).." + "..name(x.list[2]))
  ingredients2:SetString(name(x.list[3]).." + "..name(x.list[4]))
  stats:SetString(string.format("Зд %+g  Еда %+g  Расс %+g",x.r.health,x.r.hunger,x.r.sanity))
  quantity:SetString("Порций: "..S.qty.." / "..x.qty)
  if GetTime()>=nextpreview and S.pot then local px,py,pz=p.Transform:GetWorldPosition();previewpots=#nearby(S.pot,px,pz,S.limit,x);nextpreview=GetTime()+.6 end
  potinfo:SetString("Доступно казанов: "..previewpots);go:SetString("Готовить ×"..S.qty)
 end
 select=function(n) local x=S.found[n];if not x then return end;S.selected=n;S.choice=x;S.qty=1;nextpreview=0;refresh() end
 open=function()
  if not S.near then return end
  if S.active then say("Сначала останови готовку");return end
  local f=p._mq7;if f and f.farmoptions then say("Закрой панель огорода");return end
  S.options=true;mainstatus:SetString("Выбор блюда");status:SetString("");panel:Show();S.nextstock=0;S.nextview=0;S.infomsg=nil;S.sig=nil;S.job=nil;S.found={};S.selected=nil;S.choice=nil;S.order=nil;S.page=1;nextpreview=0;refresh();if schedule then schedule() end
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
 local function working()
  local n=0
  for _,j in ipairs(S.work or {}) do if j.phase=="cooking" or j.phase=="ready" then n=n+1 end end
  return n
 end
 local function progress(msg)
  local n=working();local summary=S.done.."/"..S.target.." • "..n.."/"..#S.work
  if S.lastsummary~=summary then S.lastsummary=summary;mainstatus:SetString(summary) end
  if S.laststage~=msg then S.laststage=msg;status:SetString(msg);stage:SetString(msg);stage:Show() end
  if S.progressbar and S.lastbar~=S.done then S.lastbar=S.done;local a=math.max(1,186*S.done/math.max(1,S.target));S.progressbar:ScaleToSize(a,3);S.progressbar:SetPosition(-93+a/2,-58,0);S.progressbar:Show() end
 end
 stop=function(msg)
  S.active=false;S.pending=nil;S.job=nil;S.next=0;S.paused=nil;S.focus=nil
  quicktext:SetString("Откр.");stage:SetString("");stage:Hide();S.progressbar:Hide();S.progressbar:ScaleToSize(1,3);S.progressbar:SetPosition(-92.5,-58,0);S.lastbar=nil;say(msg or "Остановлено");if not S.options then sleep();S.work=nil;S.recipe=nil;S.need=nil end
 end
 start=function()
  if S.active then return end
  if p._mqpause then say("Сними общую паузу");return end
  if danger() then say("Сначала закончи бой");return end
  local farm=p._mq7;if farm and (farm.tilling or farm.farmoptions or (farm.farmmode or 0)>0) then say("Останови огород");return end
  local auto=p._mq178r
  if auto and auto.fishing and auto.fishing.active then say("Останови рыбалку");return end
  local pot=planningpot();local x=(S.choice or S.found[S.selected])
  if not pot or not x or not S.pot or pot.prefab~=S.pot.prefab then say("Подойди к казану и выбери блюдо");return end
  if not idle(p.components.playercontroller) then say("Освободи руки и остановись");return end
  local _,stock=sources();local qty=capacity(stock,counts(x.list))
  if qty<S.qty then S.sig=nil;say("Запасы изменились");return end
  local r=outcome(pot.prefab,recipeorder(pot.prefab),x.list)
  if not r or r.n~=x.name then S.sig=nil;say("Рецепт изменился");return end
  local px,py,pz=p.Transform:GetWorldPosition()
  local list=nearby(pot,px,pz,math.min(S.qty,S.limit),x)
  if #list==0 then say("Нет свободных казанов");return end
  S.work={};for _,e in ipairs(list) do S.work[#S.work+1]={e=e,phase="idle",loaded={},used=false} end
  S.lastsummary=nil;S.laststage=nil;S.lastbar=nil;S.ax,S.az=px,pz;S.active=true;S.done=0;S.started=0;S.target=S.qty;S.recipe=x;S.need=counts(x.list);S.pending=nil;S.focus=nil;S.next=GetTime()+.2;S.job=nil;S.paused=nil
  close();quicktext:SetString("Стоп");progress("начинаю")
 end
 local function checkpending(now,i)
  local q=S.pending
  if not q then return false end
  local j=q.job;local e=j.e;local c=usable(e) and e.replica.container
  if not c then stop("Казан недоступен • проверь блюда");return true end
  local yes=false
  if q.kind=="move" then
   if not isopen(e) then stop("Казан закрыт • проверь продукты");return true end
   if c:IsBusy() or (i.classified and i.classified.IsBusy and i.classified:IsBusy()) then
    if now>=q.deadline then stop("Перенос не подтверждён") end;return true
   end
   local cur=counts(potslots(e))
   yes=equal(cur,q.expected)
   if yes then j.loaded=q.expected
   elseif not equal(cur,j.loaded) then stop("Содержимое казана изменилось");return true end
  elseif q.kind=="cook" then
   yes=e:HasTag("donecooking") or not c:CanBeOpened()
   if yes then
    j.phase="cooking";j.used=true;j.deadline=now+math.max(180,(S.recipe.r.cooktime or 1)*120)
    S.started=S.started+1;S.focus=nil
   end
  elseif q.kind=="harvest" then
   yes=not e:HasTag("donecooking") and total(i,S.recipe.name)>q.before
   if yes then
    S.done=S.done+1;j.phase="idle";j.loaded={};S.focus=nil
    if S.done>=S.target then stop("Готово: "..S.done.."/"..S.target);return true end
   end
  elseif q.kind=="open" then
   yes=isopen(e) and not c:IsBusy()
   if yes then
    local cur=counts(potslots(e))
    if not equal(cur,j.loaded) then
     if next(j.loaded) then stop("Содержимое казана изменилось");return true end
     j.phase="skip";S.focus=nil
    else j.phase="fill" end
   end
  end
  if yes then S.pending=nil;S.next=now+.35
  elseif now>=q.deadline then
   if q.kind=="open" and not next(j.loaded) then j.phase="skip";S.focus=nil;S.pending=nil;S.next=now+.4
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
 local function batchtick(now,i)
  local x,y,z=p.Transform:GetWorldPosition()
  if p:HasTag("playerghost") or (x-S.ax)^2+(z-S.az)^2>20^2 then stop("Вне зоны кухни");return end
  if p._mqpause or not hud() or danger() then
   if not S.paused then S.paused=now end;progress(p._mqpause and "пауза" or "жду");return
  elseif S.paused then
   local dt=now-S.paused;S.paused=nil
   if S.pending then S.pending.deadline=S.pending.deadline+dt end
   for _,j in ipairs(S.work) do if j.deadline then j.deadline=j.deadline+dt end end
  end
  if now<S.next then return end
  if checkpending(now,i) then return end
  for _,j in ipairs(S.work) do
   local e=j.e;local c=usable(e) and e.replica.container
   if not c then
    if j.phase=="cooking" or j.phase=="ready" or (j.phase=="fill" and next(j.loaded)) then stop("Казан потерян • проверь блюда");return end
    j.phase="skip";if S.focus==j then S.focus=nil end
   elseif j.phase=="cooking" then
    if e:HasTag("donecooking") then j.phase="ready"
    elseif c:CanBeOpened() or now>(j.deadline or now+1) then stop("Готовка прервана");return end
   elseif j.phase=="ready" and not e:HasTag("donecooking") then stop("Блюдо уже забрали");return end
  end
  local pc=p.components.playercontroller
  if not idle(pc) then return end
  local j=S.focus
  if not j then
   -- Fill the first wave before reusing pots; collect only our own completed batches.
   local canfill=false
   if S.started<S.target then local _,stock=sources();canfill=capacity(stock,S.need)>0 end
   if canfill then j=choose("idle",true) end
   if not j then j=choose("ready",false) end
   if not j and canfill then j=choose("idle",false) end
   if not j and S.started<S.target and not canfill and working()==0 and choose("idle",false) then progress("Нужны продукты • открой холодильник");return end
  end
  if not j then
   if working()>0 then progress("готовятся") else stop("Готово: "..S.done.."/"..S.target.." • нет свободных казанов") end
   return
  end
  local e=j.e;local c=e.replica.container
  if j.phase=="ready" then
   if i:IsFull() then progress("освободи сумку");return end
   local before=total(i,S.recipe.name)
   if scene(pc,e,ACTIONS.HARVEST) then S.pending={job=j,kind="harvest",before=before,deadline=approachdeadline(e,now)};progress("сбор")
   else stop("Не удалось собрать блюдо") end;return
  end
  if S.started>=S.target then return end
  S.focus=j
  if not isopen(e) then
   if not c:CanBeOpened() or e:HasTag("donecooking") then
    if next(j.loaded) then stop("Казан занят • проверь продукты") else j.phase="skip";S.focus=nil end;return
   end
   if scene(pc,e,ACTIONS.RUMMAGE) then S.pending={job=j,kind="open",deadline=approachdeadline(e,now)};progress("иду к казану")
   elseif next(j.loaded) then stop("Открой казан вручную") else j.phase="skip";S.focus=nil end
   return
  end
  if c:IsBusy() then return end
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
  local rows,stock=sources();local want
  for _,n in ipairs(S.recipe.list) do if (actual[n] or 0)<S.need[n] then want=n;break end end
  if not want then stop("Ошибка состава");return end
  for n,count in pairs(S.need) do if ((stock[n] and stock[n].count) or 0)<count-(actual[n] or 0) then
   progress("Нужны продукты: "..name(n).." • открой холодильник");return
  end end
  local best
  for _,r in ipairs(rows) do if r.e.prefab==want and (not r.c.IsBusy or not r.c:IsBusy()) and (not best or r.f<best.f) then best=r end end
  if not best then progress("жду продукты");return end
  local slot;for n=1,4 do if not c:GetItemInSlot(n) and c:CanTakeItemInSlot(best.e,n) then slot=n;break end end
  if not slot or not best.c.MoveItemFromCountOfSlot then stop("Перенос недоступен");return end
  local expected={};for n,v in pairs(actual) do expected[n]=v end;expected[want]=(expected[want] or 0)+1
  best.c:MoveItemFromCountOfSlot(best.slot,e,1)
  S.pending={job=j,kind="move",expected=expected,deadline=now+8};progress("загрузка "..(#list+1).."/4")
 end
 local function tick()
  if ThePlayer~=p or p._mqkitchen~=S or not valid(w) then sleep();return end
  if not S.options and not S.active then sleep();return end
  local now=GetTime();local i=inv();if not i then return end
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
   local _,stock=sources();local sig=signature(pot,stock);S.pot=pot
   if sig~=S.sig then
    changed=true
    S.pot=pot;S.sig=sig;S.found={};S.selected=nil;S.choice=nil;S.order=nil;S.page=1
    local pf=pot.prefab;local found=S.found;S.job=coroutine.create(function() return plan(pf,stock,found) end);S.limited=false
   end
   end
   if S.job then
    changed=true
    local ok,x=coroutine.resume(S.job)
    if not ok then S.job=nil;say("Ошибка расчёта");return end
    if coroutine.status(S.job)=="dead" then S.job=nil;S.limited=x end
   end
   local n=0;for _ in pairs(S.found) do n=n+1 end
   local msg=(S.job and "Подбираю: " or "Доступно блюд: ")..n..(S.limited and " • часть продуктов" or "")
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
  if ok and data and p._mqkitchen==S and valid(w) then for l in data:gmatch("[^\n]+") do local n,v=l:match("^([^=]+)=([%d%.]+)$");if n=="_mq4kitchen" then local m=math.max(.5,math.min(2.5,tonumber(v)));w.MW_mult=m;w:SetScale(w.MW_bs*m,w.MW_bs*m,w.MW_bs*m);break end end end
 end)
 end
 quicktext:SetString("Откр.")
 schedule=function()
  if S.task then return end
  S.task=p:DoPeriodicTask(.12,function()
  local ok,e=pcall(tick)
  if not ok then pcall(stop,"Ошибка: см. чат");pcall(close);S.active=false;S.options=false;if S.task then S.task:Cancel();S.task=nil end;Networking_SystemMessage("Кухня: "..tostring(e)) end
 end,0)
 end
 -- Context monitoring is independent of the recipe/batch task.
 -- Enter at 6 units, leave at 8: avoids blinking while walking past a kitchen.
 local function context()
  if ThePlayer~=p or p._mqkitchen~=S or not p:IsValid() or not valid(w) then
   if S.contextTask then S.contextTask:Cancel();S.contextTask=nil end;return
  end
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
  S.near=near;S.nearestpot=best;w._mq4present=near
  local visible=near or editing()
  if visible then if w.shown==false then w:Show() end else if w.shown~=false then w:Hide() end end
  if S.options and (not near or not hud()) then close() end
 end
 w._mq4present=false;w:Hide()
 local function checkcontext()
  local ok,e=pcall(context)
  if not ok then
   if S.contextTask then S.contextTask:Cancel();S.contextTask=nil end
   pcall(close);pcall(stop,"Ошибка кухни");if valid(w) then w:Hide();w._mq4present=false end
   Networking_SystemMessage("Кухня: "..tostring(e))
  end
 end
 S.contextTask=p:DoPeriodicTask(.65,checkcontext,0)

end
