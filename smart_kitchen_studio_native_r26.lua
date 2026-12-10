-- Smart Kitchen R24 Easy Batch: bounded parallel batches, one normal player action at a time. Local client only; no remote console or server-side code.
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
 local function evaluate(cost)
  steps=steps+1
  local hit=outcome(pot,rs,path)
  if hit then
   local qty=capacity(stock,need);local prev=found[hit.n]
   if not prev or (cost<prev.cost-.001 and (prev.qty==qty or prev.qty<2 or cost+2<prev.cost)) or (qty>prev.qty and cost<=prev.cost+1.5) or (math.abs(cost-prev.cost)<.001 and qty>prev.qty) then
    local list={};for i,n in ipairs(path) do list[i]=n end
    found[hit.n]={name=hit.n,r=hit.r,list=list,qty=qty,cost=cost}
   end
  end
  if steps%140==0 then coroutine.yield() end
 end
 local function test(a,b,c,d)
  path={a,b,c,d};need=counts(path)
  if capacity(stock,need)>0 then evaluate(stock[a].cost+stock[b].cost+stock[c].cost+stock[d].cost) end
 end
 for i,a in ipairs(keys) do
  test(a,a,a,a)
  for j,b in ipairs(keys) do if i~=j then test(a,a,a,b);if i<j then test(a,a,b,b) end end end
 end
 path,need={},{}
 local function visit(depth,first,cost)
  if depth==5 then evaluate(cost);return end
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
  for _,w in pairs({old.root,old.panel}) do if w and w.inst and w.inst:IsValid() then w:Kill() end end
 end
 p._mqkitchen=nil;p._mq4kitchen=nil
 if not on then return end
 local S={active=false,options=false,done=0,qty=1,sort="qty",page=1,next=0,found={},limit=10,started=0,order={},known={}}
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
  local t=w:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,size,s));t:SetPosition(x,y,0);t:SetColour(.97,.88,.70,1);t:SetClickable(false)
  if width and t.SetRegionSize then t:SetRegionSize(width,size+9);t:SetHAlign(ANCHOR_MIDDLE) end
  return t
 end
 local function button(w,x,y,a,b,s,fn)
  local q=(rawget(_G,"MQ4_NATIVE_BUTTON") and MQ4_NATIVE_BUTTON(w) or w:AddChild(B("images/global.xml","square.tex","square.tex","square.tex")))
  q:SetPosition(x,y,0);q.image:ScaleToSize(a,b);q.image:SetTint(.52,.35,.17,w==S.quick and .48 or 1)
  if q.SetFocusScale then q:SetFocusScale(1,1,1) end
  local t=txt(q,0,0,27,s,a-5)
  q:SetOnClick(function() if hud() then fn() end end)
  return q,t
 end
 local function art(w,n,x,y,size)
  local bind=rawget(_G,"MQ4_ICON_BIND")
  if bind then return bind(w,n,x,y,size,"ЕДА") end
  local t=txt(w,x,y,18,"ЕДА",size);return function() end
 end
 local function available(e)
  return e and e:IsValid() and not e:HasTag("burnt") and not e:HasTag("burning") and not e:HasTag("INLIMBO")
 end
 local function isopen(e)
  return available(e) and e.replica and e.replica.container and e.replica.container:IsOpenedBy(p)
 end
 local function openedpot()
  local best,d;local i=inv();if not i then return nil end
  for e in pairs(i:GetOpenContainers() or {}) do
   if pots[e.prefab] and isopen(e) and p:GetDistanceSqToInst(e)<=16^2 and e.replica.container:IsEmpty() and not e.replica.container:IsBusy() and not e.replica.container:IsReadOnlyContainer() then
    local x=p:GetDistanceSqToInst(e);if not d or x<d then best,d=e,x end
   end
  end
  return best
 end
 -- One DST turf tile is four world units. The centre is fixed for the batch.
 local function usable(e)
  return e and e:IsValid() and pots[e.prefab] and not e:HasTag("burnt") and not e:HasTag("burning") and not e:HasTag("INLIMBO") and e.replica and e.replica.container
 end
 local function nearby(first,x,z,limit,recipe)
  local list,seen={},{}
  local function add(e)
   if not usable(e) or seen[e] then return end
   local ex,ey,ez=e.Transform:GetWorldPosition()
   if (ex-x)^2+(ez-z)^2>16^2 then return end
   local c=e.replica.container
   if c:GetNumSlots()~=4 or c:AcceptsStacks() or c:IsReadOnlyContainer() or not c:CanBeOpened() or e:HasTag("donecooking") then return end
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
 local function planpot(force)
  local e=openedpot();if e then S.lastpot=e;return e end
  local now=GetTime();local x,y,z=p.Transform:GetWorldPosition()
  if not force and now<(S.nextpot or 0) then return usable(S.lastpot) and S.lastpot or nil end
  S.nextpot=now+.65;S.lastpot=nearby(nil,x,z,1,nil)[1];return S.lastpot
 end
 local function sources(localonly)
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
  if not localonly then for e in pairs(i:GetOpenContainers() or {}) do
   if fridges[e.prefab] and isopen(e) then
    local c=e.replica.container
    if not c.IsReadOnlyContainer or not c:IsReadOnlyContainer() then add(c,"fridge");local snapshot={};for _,item in pairs(c:GetItems() or {}) do if item and item:IsValid() then snapshot[item.prefab]=(snapshot[item.prefab] or 0)+stack(item) end end;S.known[e]=snapshot end
   end
  end
  end
  return rows,stock
 end
 local function signature(pot,stock)
  local a={};for n,v in pairs(stock) do a[#a+1]=n.."="..v.count end;table.sort(a)
  return pot.prefab..":"..table.concat(a,",")
 end
 local function potslots(e)
  local c=e.replica.container;local list={}
  for i=1,4 do local q=c:GetItemInSlot(i);if q then list[#list+1]=q.prefab end end
  return list
 end
 local root=p.HUD:AddChild(W("KitchenAnchor"));S.root=root
 root:SetHAnchor(ANCHOR_LEFT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0)
 local w=root:AddChild(W("KitchenQuick"));w:SetPosition(154,-367,0);w.MW_bs=.84;w:SetScale(w.MW_bs,w.MW_bs,w.MW_bs);w._mq4present=true;p._mq4kitchen=w;S.quick=w
 rect(w,0,-8,288,94,.12,.07,.035,.18);rect(w,0,40,288,2,.77,.56,.31,.40)
 art(w,"cookpot",-117,13,44)
 local mainstatus=txt(w,0,-22,23,"Кухня готова",280)
 local stage=txt(w,0,-45,19,"",280)
 S.progressbar=rect(w,-137,-58,1,3,.65,.83,.68,1)
 local panel=p.HUD:AddChild(W("KitchenOptions"));S.panel=panel
 panel:SetHAnchor(ANCHOR_MIDDLE);panel:SetVAnchor(ANCHOR_MIDDLE);panel:SetPosition(0,0,0);panel:SetScaleMode(SCALEMODE_PROPORTIONAL);panel:Hide()
 local frame=rawget(_G,"MQ4_NATIVE_FRAME");if frame then frame(panel,0,0,1070,590,true) else rect(panel,0,0,1070,590,.15,.09,.045,.98) end
 rect(panel,-242,-23,565,400,.29,.20,.115,1);rect(panel,287,-23,468,400,.29,.20,.115,1)
 txt(panel,-326,249,36,"КУХНЯ")
 local info=txt(panel,0,197,25,"Подбираю блюда...",1020)
 txt(panel,-242,151,27,"1. Выбери блюдо",530)
 txt(panel,287,151,27,"2. Сколько приготовить?",445)
 local selectname=txt(panel,287,103,30,"Выбери слева",445)
 local setart=art(panel,"cookpot",287,43,78)
 local stats=txt(panel,287,-12,22,"",440)
 local ingredients=txt(panel,287,-42,21,"",440)
 local ingredients2=txt(panel,287,-66,21,"",440)
 local quantity=txt(panel,287,-95,32,"—",440)
 local status=txt(panel,0,-263,24,"",1020)
 local refresh,select,open,stop,start,schedule
 local function say(s) mainstatus:SetString(s);status:SetString(s) end
 local function sleep() if S.task then S.task:Cancel();S.task=nil end end
 local function close() S.options=false;S.startreq=nil;panel:Hide();if not S.active then sleep();S.job=nil;S.sig=nil;S.pot=nil;S.found={};S.selected=nil;S.chosen=nil end end
 button(panel,438,248,172,54,"Закрыть",close)
 local _,quicktext=button(w,22,12,216,54,"Кухня",function() if S.active then stop("Стоп • проверь казаны") else open() end end)
 local cards={}
 for j=1,5 do
  local idx=j;local cy=104-(j-1)*61
  local q,t=button(panel,-242,cy,540,54,"",function() local n=S.display and S.display[idx];if n then select(n) end end)
  t:SetPosition(-29,0,0);t:SetSize(26);if t.SetRegionSize then t:SetRegionSize(356,36) end
  local a=art(q,"cookpot",-237,0,40)
  local detail=txt(q,214,0,24,"",95)
  cards[j]={q=q,t=t,a=a,d=detail}
 end
 local pagetxt=txt(panel,-242,-207,25,"1 / 1")
 button(panel,-429,-207,120,49,"‹",function() S.page=math.max(1,S.page-1);refresh() end)
 button(panel,-55,-207,120,49,"›",function() S.page=S.page+1;refresh() end)
 local function setqty(n) if S.chosen then S.startreq=nil;S.qty=math.max(1,math.min(100,S.chosen.qty,n));refresh() end end
 button(panel,115,-139,100,54,"−",function() setqty(S.qty-1) end)
 button(panel,229,-139,100,54,"+",function() setqty(S.qty+1) end)
 button(panel,343,-139,100,54,"+5",function() setqty(S.qty+5) end)
 button(panel,457,-139,100,54,"Макс",function() setqty(S.chosen and S.chosen.qty or 1) end)
 local go,gotext=button(panel,287,-220,448,60,"3. ГОТОВИТЬ",function() start() end)
 local nextpreview=0;local previewpots=0
 local potinfo=txt(panel,287,-177,20,"До 10 казанов • автоматически",440)
 local function sortval(a) return a.qty end
 refresh=function()
  if not S.options then return end
  -- Append newly discovered dishes; never reorder a card under the player's finger.
  local new={}
  for n,x in pairs(S.found) do if not S.inorder[n] then new[#new+1]=x end end
  table.sort(new,function(a,b) if a.qty==b.qty then if a.r.hunger==b.r.hunger then return a.name<b.name end;return a.r.hunger>b.r.hunger end;return a.qty>b.qty end)
  for _,x in ipairs(new) do S.inorder[x.name]=true;S.order[#S.order+1]=x.name end
  local pages=math.max(1,math.ceil(#S.order/5));S.page=math.max(1,math.min(pages,S.page));pagetxt:SetString(S.page.." / "..pages)
  S.display={}
  for j,c in ipairs(cards) do
   local n=S.order[(S.page-1)*5+j];local x=n and S.found[n]
   if x then
    c.q:Show();S.display[j]=n;c.t:SetString(name(n));if c.last~=n then c.a(n);c.last=n end;c.d:SetString("×"..x.qty)
    c.q.image:SetTint(n==S.selected and .62 or .36,n==S.selected and .44 or .24,n==S.selected and .22 or .12,1)
   else c.q:Hide() end
  end
  local x=S.chosen
  if not x then selectname:SetString("Выбери слева");setart("cookpot");ingredients:SetString("");ingredients2:SetString("");stats:SetString("");quantity:SetString("—");gotext:SetString("Выбери блюдо");go.image:SetTint(.27,.20,.29,1);return end
  S.qty=math.max(1,math.min(100,math.max(1,x.qty),S.qty))
  selectname:SetString(name(x.name));setart(x.name)
  ingredients:SetString(name(x.list[1]).." + "..name(x.list[2]))
  ingredients2:SetString(name(x.list[3]).." + "..name(x.list[4]))
  stats:SetString(string.format("HP %+g   Сытость %+g   Рассудок %+g",x.r.health,x.r.hunger,x.r.sanity))
  quantity:SetString(S.qty.." / "..x.qty.." порций")
  if GetTime()>=nextpreview and S.pot then local px,py,pz=p.Transform:GetWorldPosition();previewpots=#nearby(S.pot,px,pz,math.min(S.qty,10),x);nextpreview=GetTime()+1.2 end
  potinfo:SetString("Казанов: до "..previewpots.." • авто")
  gotext:SetString(x.qty>0 and ("ГОТОВИТЬ ×"..S.qty) or "Нет продуктов");go.image:SetTint(x.qty>0 and .30 or .27,x.qty>0 and .46 or .20,.35,1)
 end
 select=function(n)
  local x=S.found[n];if not x then return end
  S.startreq=nil;S.selected=n;S.chosen={name=x.name,r=x.r,list={unpack(x.list)},qty=x.qty,cost=x.cost}
  S.qty=math.min(100,x.qty,math.max(1,S.qty));nextpreview=0;refresh()
 end
 open=function()
  if S.active then say("Сначала останови готовку");return end
  local f=p._mq7;if f and f.farmoptions then say("Закрой панель огорода");return end
  S.options=true;panel:Show();S.nextstock=0;S.nextview=0;S.infomsg=nil;S.sig=nil;S.job=nil;S.found={};S.selected=nil;S.chosen=nil;S.order={};S.inorder={};S.page=1;S.qty=1;S.known={};S.nextpot=0;S.lastpot=nil;nextpreview=0;refresh();if schedule then schedule() end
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
  local l,r=pc:GetSceneItemControllerAction(e)
  local a,right
  if l and l.action==kind and l.target==e then a=l elseif r and r.action==kind and r.target==e then a=r;right=true end
  if not a and pc.GetActionButtonAction then
   local q=pc:GetActionButtonAction(e)
   if q and q.target==e and q.action==kind then
    if pc.ismastersim and pc.locomotor then pc.locomotor:PushAction(q,true);return true
    elseif not pc.locomotor and pc.RemoteActionButton then if q.action.pre_action_cb then q.action.pre_action_cb(q) end;pc:RemoteActionButton(q,true);return true
    elseif pc.CanLocomote and pc:CanLocomote() then q.preview_cb=function() pc:RemoteActionButton(q,true) end;pc.locomotor:PreviewAction(q,true);return true end
   end
  end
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
 local function canCarry(i,n)
  if not i:IsFull() then return true end
  local function has(c)
   if c then for _,e in pairs(c:GetItems() or {}) do if e and e:IsValid() and e.prefab==n then local st=e.replica.stackable;if st and st.IsFull and not st:IsFull() then return true end end end end
   return false
  end
  return has(i) or has(i:GetOverflowContainer())
 end
 local function working()
  local n=0
  for _,j in ipairs(S.work or {}) do if j.phase=="cooking" or j.phase=="ready" then n=n+1 end end
  return n
 end
 local function progress(msg)
  local n=working();local summary=S.done.."/"..S.target.."  •  Казаны "..n.."/"..#S.work
  if S.lastsummary~=summary then S.lastsummary=summary;mainstatus:SetString(summary) end
  if S.laststage~=msg then S.laststage=msg;status:SetString(msg);stage:SetString(msg) end
  if S.progressbar and S.lastbar~=S.done then S.lastbar=S.done;local a=math.max(1,274*S.done/math.max(1,S.target));S.progressbar:ScaleToSize(a,3);S.progressbar:SetPosition(-137+a/2,-58,0) end
 end
 stop=function(msg)
  S.active=false;S.pending=nil;S.job=nil;S.next=0;S.paused=nil;S.focus=nil;S.startreq=nil
  quicktext:SetString("Кухня");stage:SetString("");S.progressbar:ScaleToSize(1,3);S.progressbar:SetPosition(-136.5,-58,0);S.lastbar=nil;say(msg or "Остановлено");if not S.options then sleep();S.work=nil;S.recipe=nil;S.need=nil end
 end
 start=function()
  if S.active then return end
  if p._mqpause then say("Сними общую паузу");return end
  if danger() then say("Сначала закончи бой");return end
  local farm=p._mq7;if farm and farm.farmoptions then say("Закрой панель огорода");return end
  local i=inv();local held=i and i:GetEquippedItem(EQUIPSLOTS.HANDS);local rod=held and held.replica and held.replica.fishingrod
  if rod and rod:GetTarget() then say("Заверши рыбалку с заброшенной леской");return end
  local pot=planpot(true);local x=S.chosen
  if not pot or not x then say("Подойди к казану и выбери блюдо");return end
  if x.qty<1 then say("Открой холодильник или добавь продукты");return end
  if not idle(p.components.playercontroller) then S.startreq=GetTime()+8;say("Остановись • запускаю при готовности");return end
  local _,stock=sources();local qty=capacity(stock,counts(x.list))
  if qty<S.qty then x.qty=qty;S.sig=nil;refresh();say("Запасы изменились • выбери количество");return end
  local r=outcome(pot.prefab,recipeorder(pot.prefab),x.list)
  if not r or r.n~=x.name then S.sig=nil;say("Нужен казан подходящего типа");return end
  local px,py,pz=p.Transform:GetWorldPosition()
  local list=nearby(pot,px,pz,math.min(S.qty,S.limit),x)
  if #list==0 then say("Нет свободных казанов");return end
  S.work={};for _,e in ipairs(list) do S.work[#S.work+1]={e=e,phase="idle",loaded={},used=false} end
  S.fridgeTried={};S.stageFailed={};S.nextSupply=0;S.lastsummary=nil;S.laststage=nil;S.lastbar=nil;S.ax,S.az=px,pz;S.active=true;S.done=0;S.started=0;S.target=S.qty;S.recipe=x;S.need=counts(x.list);S.pending=nil;S.focus=nil;S.next=GetTime()+.2;S.job=nil;S.paused=nil
  close();quicktext:SetString("СТОП");progress("начинаю")
 end
 local function checkpending(now,i)
  local q=S.pending
  if not q then return false end
  if q.kind=="stage" then
   local busy=i.classified and i.classified.IsBusy and i.classified:IsBusy()
   if not busy and total(i,q.prefab)>q.before then S.pending=nil;S.next=now+.2;S.fridgeTried={};return true end
   if now>=q.deadline then S.stageFailed[q.prefab]=now+10;S.pending=nil;S.next=now+.3;progress("Не удалось перенести "..name(q.prefab).."; освободи место") end
   return true
  elseif q.kind=="fridge" then
   if isopen(q.e) and not q.e.replica.container:IsBusy() then S.pending=nil;S.next=now+.2;return true end
   if now>=q.deadline or not available(q.e) then S.pending=nil;S.next=now+.5;progress("Открой холодильник вручную") end
   return true
  end
  local j=q.job;local e=j.e;local c=usable(e) and e.replica.container
  if not c then stop("Казан недоступен • проверь блюда");return true end
  local yes=false
  if q.kind=="move" then
   if not isopen(e) then j.verify=q;S.pending=nil;S.focus=j;S.next=now+.35;progress("Перепроверяю казан");return true end
   if c:IsBusy() or (i.classified and i.classified.IsBusy and i.classified:IsBusy()) then
    if now>=q.deadline then stop("Перенос не подтверждён") end;return true
   end
   local cur=counts(potslots(e))
   yes=equal(cur,q.expected)
   if yes then j.loaded=q.expected
   elseif not equal(cur,j.loaded) then q.mismatch=q.mismatch or now;if now-q.mismatch>.75 then stop("Состав изменился • проверь казан");return true end
   else q.mismatch=nil end
  elseif q.kind=="cook" then
   yes=e:HasTag("donecooking") or not c:CanBeOpened()
   if yes then
    j.phase="cooking";j.used=true;j.openSince=nil;j.deadline=now+math.max(180,(S.recipe.r.cooktime or 1)*120)
    S.started=S.started+1;S.focus=nil
   end
  elseif q.kind=="harvest" then
   yes=not e:HasTag("donecooking") and total(i,S.recipe.name)>q.before
   if yes then
    S.done=S.done+1;j.phase="idle";j.loaded={};j.cookretry=nil;j.harvestretry=nil;S.focus=q.resume
    if S.done>=S.target then stop("Готово: "..S.done.."/"..S.target);return true end
   end
  elseif q.kind=="open" then
   yes=isopen(e) and not c:IsBusy()
   if yes then
    local cur=counts(potslots(e))
    if j.verify then
     if equal(cur,j.verify.expected) then j.loaded=j.verify.expected;j.verify=nil
     elseif equal(cur,j.loaded) then stop("Перенос не подтверждён • продукты в казане или сумке");return true
     else stop("Состав казана изменился");return true end
    end
    if not equal(cur,j.loaded) then
     if next(j.loaded) then stop("Содержимое казана изменилось");return true end
     j.phase="skip";S.focus=nil
    else j.phase="fill" end
   end
  end
  if yes then S.pending=nil;S.next=now+.35
  elseif now>=q.deadline then
   if q.kind=="open" and not next(j.loaded) and not j.verify then j.phase="skip";S.focus=nil;S.pending=nil;S.next=now+.4
   elseif q.kind=="cook" and isopen(e) and not c:IsBusy() and equal(counts(potslots(e)),S.need) and not j.cookretry then j.cookretry=true;S.pending=nil;S.next=now+.35
   elseif q.kind=="harvest" and e:HasTag("donecooking") and not j.harvestretry then j.harvestretry=true;S.pending=nil;S.next=now+.35
   else stop(({move="Перенос не подтверждён",open="Открой казан и проверь продукты",cook="Не подтвердился запуск",harvest="Сбор не подтверждён • проверь землю"})[q.kind] or "Нет подтверждения") end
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
 local function supply(now,i,pc,required)
  if now<(S.nextSupply or 0) then return false end;S.nextSupply=now+.4
  local _,own=sources(true);local rows,stock=sources();local missing={}
  for n,v in pairs(required) do if ((own[n] and own[n].count) or 0)<v then missing[n]=v-((own[n] and own[n].count) or 0) end end
  if not next(missing) then return false end
  local best
  for _,row in ipairs(rows) do local n=row.e.prefab;if row.kind=="fridge" and missing[n] and (S.stageFailed[n] or 0)<=now and (not row.c.IsBusy or not row.c:IsBusy()) and (not best or row.f<best.f) then best=row end end
  if best and best.c.MoveItemFromCountOfSlot then
   local n=best.e.prefab;local count=math.min(missing[n],stack(best.e));local before=total(i,n)
   if canCarry(i,n) then
    best.c:MoveItemFromCountOfSlot(best.slot,p,count);S.pending={kind="stage",prefab=n,before=before,deadline=now+8};progress("Беру продукты: "..name(n));return true
   end
  end
  for e,snapshot in pairs(S.known or {}) do
   if available(e) and fridges[e.prefab] and not isopen(e) and not S.fridgeTried[e] then
    local relevant=false;for n in pairs(missing) do if (snapshot[n] or 0)>0 then relevant=true;break end end
    local x,y,z=e.Transform:GetWorldPosition()
    if relevant and (x-S.ax)^2+(z-S.az)^2<=16^2 then
     S.fridgeTried[e]=true
     if scene(pc,e,ACTIONS.RUMMAGE) then S.pending={kind="fridge",e=e,deadline=approachdeadline(e,now)};progress("Иду к холодильнику");return true end
    end
   end
  end
  return false
 end
 local function batchtick(now,i)
  local x,y,z=p.Transform:GetWorldPosition()
  if p:HasTag("playerghost") or (x-S.ax)^2+(z-S.az)^2>20^2 then stop("Вне зоны кухни");return end
  local gate=rawget(_G,"MQ4_ENGINE_ALLOW");local allowed,why=true,nil;if gate then allowed,why=gate(p,"kitchen") end
  local pc=p.components and p.components.playercontroller
  if not allowed or p._mqpause or not hud() or danger() or (pc and (pc.placer or pc.deployplacer)) then
   if not S.paused then S.paused=now end;progress(p._mqpause and "Общая пауза" or (danger() and "Бой • пауза") or (not hud() and "Закрой меню") or why or "Жду");return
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
    if j.phase=="cooking" or j.phase=="ready" or (j.phase=="fill" and (next(j.loaded) or j.verify)) then stop("Казан потерян • проверь блюда");return end
    j.phase="skip";if S.focus==j then S.focus=nil end
   elseif j.phase=="cooking" then
    if e:HasTag("donecooking") then j.phase="ready"
    elseif c:CanBeOpened() then j.openSince=j.openSince or now;if now-j.openSince>1.5 then stop("Готовка прервана");return end
    elseif now>(j.deadline or now+1) then stop("Готовка не завершилась");return else j.openSince=nil end
   elseif j.phase=="ready" and not e:HasTag("donecooking") then stop("Блюдо уже забрали");return end
  end
  if not idle(pc) then progress("Жду свободные руки");return end
  local j=S.focus;local resumeFocus
  if j and not j.verify and choose("ready",false) then
   local _,stock=sources();local missing=false
   for n,v in pairs(S.need) do if ((stock[n] and stock[n].count) or 0)<v-(j.loaded[n] or 0) then missing=true;break end end
   if missing then resumeFocus=j;j=choose("ready",false) end
  end
  if not j then
   if S.started<S.target and choose("idle",false) and not choose("ready",false) then
    local _,own=sources(true);local required={};local wave=math.min(S.target-S.started,#S.work)
    if capacity(own,S.need)<1 then
     for n,v in pairs(S.need) do required[n]=v*wave end
     if supply(now,i,pc,required) then return end
    end
   end
   -- Fill the first wave before reusing pots; collect only our own completed batches.
   local canfill=false
   if S.started<S.target then local _,stock=sources();canfill=capacity(stock,S.need)>0 end
   if canfill then j=choose("idle",true) end
   if not j then j=choose("ready",false) end
   if not j and canfill then j=choose("idle",false) end
   if not j and S.started<S.target and not canfill and working()==0 and choose("idle",false) then progress("Открой холодильник / добавь продукты");S.next=now+.5;return end
  end
  if not j then
   if working()>0 then progress("Готовятся");S.next=now+.35 else stop("Готово: "..S.done.."/"..S.target.." • нет свободных казанов") end
   return
  end
  local e=j.e;local c=e.replica.container
  if j.phase=="ready" then
   if not canCarry(i,S.recipe.name) then progress("Освободи место в сумке");S.next=now+.5;return end
   local before=total(i,S.recipe.name)
   if scene(pc,e,ACTIONS.HARVEST) then S.pending={job=j,kind="harvest",before=before,resume=resumeFocus,deadline=approachdeadline(e,now)};progress("сбор")
   else stop("Не удалось собрать блюдо") end;return
  end
  if S.started>=S.target then return end
  S.focus=j
  if not isopen(e) then
   if not j.verify and next(j.loaded) then local need={};for n,v in pairs(S.need) do need[n]=math.max(0,v-(j.loaded[n] or 0)) end;if supply(now,i,pc,need) then return end end
   if not c:CanBeOpened() or e:HasTag("donecooking") then
    if next(j.loaded) or j.verify then stop("Казан занят • проверь продукты") else j.phase="skip";S.focus=nil end;return
   end
   if scene(pc,e,ACTIONS.RUMMAGE) then S.pending={job=j,kind="open",deadline=approachdeadline(e,now)};progress("иду к казану")
   elseif next(j.loaded) or j.verify then progress("Открой казан вручную");S.next=now+.8 else j.phase="skip";S.focus=nil end
   return
  end
  if c:IsBusy() then return end
  local list=potslots(e);local actual=counts(list)
  if j.verify then
   if equal(actual,j.verify.expected) then j.loaded=j.verify.expected;j.verify=nil
   elseif equal(actual,j.loaded) then stop("Перенос не подтверждён • проверь казан");return
   else stop("Состав казана изменился");return end
  end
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
   local required={};for k,v in pairs(S.need) do required[k]=math.max(0,v-(actual[k] or 0)) end
   if supply(now,i,pc,required) then return end
   progress("Открой холодильник: "..name(n));S.next=now+.5;return
  end end
  local best
  for _,r in ipairs(rows) do if r.e.prefab==want and (not r.c.IsBusy or not r.c:IsBusy()) and (not best or r.f<best.f) then best=r end end
  if not best then progress("Жду продукты");S.next=now+.35;return end
  local slot;for jslot=1,4 do if not c:GetItemInSlot(jslot) and c:CanTakeItemInSlot(best.e,jslot) then slot=jslot;break end end
  if not slot or not best.c.MoveItemFromCountOfSlot then stop("Перенос недоступен");return end
  local expected={};for n,v in pairs(actual) do expected[n]=v end;expected[want]=(expected[want] or 0)+1
  best.c:MoveItemFromCountOfSlot(best.slot,e,1)
  S.pending={job=j,kind="move",expected=expected,deadline=now+12};progress("загрузка "..(#list+1).."/4")
 end
 local function tick()
  if ThePlayer~=p or p._mqkitchen~=S or not valid(w) then sleep();return end
  if not S.options and not S.active then sleep();return end
  local now=GetTime();local i=inv();if not i then return end
  if S.options and not hud() then close() end
  if S.options and not S.active then
   if i.classified and i.classified.IsBusy and i.classified:IsBusy() then return end
   if S.startreq then
    if now>S.startreq then S.startreq=nil;say("Нажми готовить после остановки")
    elseif idle(p.components.playercontroller) then S.startreq=nil;start();if S.active then return end end
   end
   local pot=planpot()
   if not pot then
    S.nextstock=0
    if S.pot then S.pot=nil;S.sig=nil;S.job=nil;S.found={};S.order={};S.inorder={};S.selected=nil;S.chosen=nil;refresh() end
    if S.infomsg~="Подойди к свободному казану (4 тайла)" then S.infomsg="Подойди к свободному казану (4 тайла)";info:SetString(S.infomsg) end;return
   end
   local changed=false
   if now>=(S.nextstock or 0) or not S.sig then
   S.nextstock=now+.36
   local _,stock=sources();local sig=signature(pot,stock);S.pot=pot
   if S.chosen then S.chosen.qty=capacity(stock,counts(S.chosen.list)) end
   if sig~=S.sig then
    changed=true
    S.pot=pot;S.sig=sig;S.found={};S.order={};S.inorder={};S.page=1;if S.chosen and S.chosen.qty>0 then S.found[S.chosen.name]=S.chosen end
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
   local msg=(n==0 and not S.job and "Нет блюд • открой холодильник" or ((S.job and "Найдено: " or "Блюд: ")..n..(S.job and " • можно выбирать" or "")))..(S.limited and " • часть продуктов" or "")
   if S.infomsg~=msg then S.infomsg=msg;info:SetString(msg) end
   if now>=(S.nextview or 0) then S.nextview=now+.6;refresh() end;return
  end
  if S.active then batchtick(now,i) end
 end
 S.open=open;S.stop=stop
 local restore=rawget(_G,"MQ4_HUD_RESTORE")
 if restore then restore(p,"_mq4kitchen",w) else
 TheSim:GetPersistentString("mw_bp_pos",function(ok,data)
  if ok and data and p._mqkitchen==S and valid(w) then for l in data:gmatch("[^\n]+") do local n,x,y=l:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$");if n=="_mq4kitchen" then w:SetPosition(tonumber(x),tonumber(y),0);break end end end
 end)
 TheSim:GetPersistentString("mw_bp_mult",function(ok,data)
  if ok and data and p._mqkitchen==S and valid(w) then for l in data:gmatch("[^\n]+") do local n,v=l:match("^([^=]+)=([%d%.]+)$");if n=="_mq4kitchen" then local m=math.max(.5,math.min(2.5,tonumber(v)));w.MW_mult=m;w:SetScale(w.MW_bs*m,w.MW_bs*m,w.MW_bs*m);break end end end
 end)
 end
 quicktext:SetString("Кухня")
 schedule=function()
  if S.task then return end
  S.task=p:DoPeriodicTask(.12,function()
  local d=rawget(_G,"MQ4_DIAG_TICK");if d then d(p,"kitchen") end
  local ok,e=pcall(tick)
  if not ok then local report=rawget(_G,"MQ4_DIAG_ERROR");if report then report(p,"kitchen",e) end; stop("Ошибка: см. чат");close();if S.task then S.task:Cancel();S.task=nil end;Networking_SystemMessage("Кухня: "..tostring(e)) end
 end,0)
 end
end
