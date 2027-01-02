-- DST Toolkit 4.7.8 / scene identity and pre-send transfer ACK
local function actionLocked(p,owner)
 local f=rawget(_G,"TK_ACTION_LOCKED");return type(f)=="function" and f(p,owner) or false
end
local function holdAck(p,owner,q,done)
 local f=rawget(_G,"TK_HOLD_ACK");if type(f)=="function" then f(p,owner,q,done) end
end
-- Design reference: Popo's Auto Crock Pot by PopoSoHappy (Workshop 3768627730).
-- https://steamcommunity.com/sharedfiles/filedetails/?id=3768627730
-- Manual controls always take priority over background automation.
-- Do not infer input from a moving character alone: native queued actions also walk.
-- This helper is installed before any feature starts, even if modules load separately.
if not rawget(_G,"TK_MANUAL_BUSY") then
 local controls={"CONTROL_MOVE_UP","CONTROL_MOVE_DOWN","CONTROL_MOVE_LEFT","CONTROL_MOVE_RIGHT","CONTROL_ATTACK","CONTROL_CONTROLLER_ATTACK","CONTROL_ACTION","CONTROL_CONTROLLER_ACTION","CONTROL_CONTROLLER_ALTACTION","CONTROL_PRIMARY","CONTROL_SECONDARY","CONTROL_FORCE_ATTACK","CONTROL_FORCE_INSPECT"}
 _G.TK_MANUAL_BUSY=function(p)
  if not p then return true end
  local now=GetTime();local pc=p.components and p.components.playercontroller
  local input=rawget(_G,"TheInput")
  local pressed=pc and (pc.directwalking==true or pc.dragwalking==true)
  if not pressed and input and input.IsControlPressed then
   for _,name in ipairs(controls) do
    local id=rawget(_G,name)
    if type(id)=="number" and input:IsControlPressed(id) then pressed=true;break end
   end
  end
  if p:HasTag("attack") or (p.sg and (p.sg:HasStateTag("attack") or p.sg:HasStateTag("abouttoattack"))) then pressed=true end
  if pressed then p._tk23ManualUntil=now+1.25 end
  return pressed or now<(p._tk23ManualUntil or 0)
 end
end
local manualbusy=_G.TK_MANUAL_BUSY
local function warehousebusy(p)
 return p._tkWarehouse and (p._tkWarehouse.active or p._tkWarehouse.pending)
end
local function tkfixed(b,w,h)
 local f=rawget(_G,"TK_FIX_BUTTON");if f then return f(b,w,h) end
 b.scale_on_focus=false;b.move_on_click=false
 if w and h then b.size_x=w;b.size_y=h;if b.ForceImageSize then b:ForceImageSize(w,h) else b.image:ScaleToSize(w,h) end end
 return b
end
local function tkcolor(b,r,g,bl,a)
 local f=rawget(_G,"TK_BUTTON_COLOUR");if f then f(b,r,g,bl,a) else b.image:SetTint(r,g,bl,a) end
end
local function tkbutton(parent,IB,w,h,kind)
 local f=rawget(_G,"TK_MAKE_BUTTON");if f then return f(parent,w,h,kind) end
 local b=parent:AddChild(IB("images/global.xml","square.tex","square.tex","square.tex"));return tkfixed(b,w,h)
end
local function tkmark(w,root)
 local mark=rawget(_G,"TK_HUD_MARK");if mark then mark(w) else w._tkHud=true end
 local anchor=rawget(_G,"TK_HUD_ANCHOR");if anchor then anchor(root) end
end
local function tktint(parent,im,r,g,b,a,kind)
 local f=rawget(_G,"TK_HUD_TINT");if f then return f(parent,im,r,g,b,a,kind) end
 im:SetTint(r,g,b,a or 1);return im
end
local function tkchild(parent,child)
 local f=rawget(_G,"TK_IS_HUD");if f and f(parent) then child._tkHud=true end
end
-- Smart Kitchen R17: bounded parallel batches, one normal player action at a time. Local client only; no remote console or server-side code.
local cooking=require("cooking")
local ACTIVE_TICK=math.max(.05,math.min(.08,(tonumber(rawget(_G,"FRAMES")) or 1/30)*1.5))
local ACK_DELAY=ACTIVE_TICK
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
local function forecast(pot,list)
 if #list~=4 then return nil end
 local names,tags={},{}
 for _,v in ipairs(list) do local n=aliases[v] or v;local d=cooking.ingredients[n];if not d then return nil end;names[n]=(names[n] or 0)+1;for k,x in pairs(d.tags or {}) do tags[k]=(tags[k] or 0)+x end end
 local highest,found=nil,{}
 for _,a in ipairs(recipeorder(pot)) do
  if highest and a.p<highest then break end
  local ok,yes=pcall(a.r.test,pot,names,tags);if not ok then return nil end
  if yes then highest=a.p;if (a.r.weight or 1)>0 then found[#found+1]=a.n end end
 end
 return #found>0 and found or nil
end
local function capacity(stock,need)
 local n=math.huge
 for k,v in pairs(need) do n=math.min(n,math.floor(((stock[k] and stock[k].count) or 0)/v)) end
 return n==math.huge and 0 or n
end
local function contains(whole,part)
 for n,num in pairs(part) do if (whole[n] or 0)<num then return false end end
 return true
end
local function plan(pot,stock,found,hand,maxmode)
 local rs=recipeorder(pot);local keys={}
 for n in pairs(stock) do keys[#keys+1]=n end
 table.sort(keys,function(a,b)
  local x,y=stock[a],stock[b];if x.cost==y.cost then return a<b end;return x.cost<y.cost
 end)
 local limit=#keys>26;while #keys>26 do table.remove(keys) end
 local path,need,steps={}, {},0
 local cpu=type(os)=="table" and type(os.clock)=="function" and os.clock or nil
 local sliceStarted=cpu and cpu();local sliceSteps=0
 local basecost=0
 for _,n in ipairs(hand or {}) do
  if not stock[n] then return limit end
  path[#path+1]=n;need[n]=(need[n] or 0)+1;basecost=basecost+stock[n].cost
 end
 local function visit(depth,first,cost)
  if depth==5 then
   steps=steps+1
   local hit=outcome(pot,rs,path)
   if hit then
    local qty=capacity(stock,need);local prev=found[hit.n]
    -- Prefer lower ingredient cost, then more repeatable batches.
    local better=not prev or (maxmode and (qty>prev.qty or (qty==prev.qty and cost<prev.cost-.001))) or
       (not maxmode and (cost<prev.cost-.001 or (math.abs(cost-prev.cost)<.001 and qty>prev.qty)))
    if better then
     local list={};for i,n in ipairs(path) do list[i]=n end
     found[hit.n]={name=hit.n,r=hit.r,list=list,qty=qty,cost=cost}
    end
   end
   sliceSteps=sliceSteps+1
   -- Limit CPU slice to ~2 ms on supported runtimes; max 320 candidate
   -- combinations, or the previous 80-combination deterministic fallback.
   if sliceSteps>=(cpu and 320 or 80) or (cpu and sliceSteps%8==0 and cpu()-sliceStarted>=.002) then
    coroutine.yield();sliceSteps=0;sliceStarted=cpu and cpu()
   end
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
 visit(#path+1,1,basecost);return limit
end

return function(on)
 local p=assert(ThePlayer,"Войди в мир")
 local old=p._mqkitchen
 if old then
  if (not old.world or old.world==TheWorld) and (not old.hud or old.hud==p.HUD) then holdAck(p,"kitchen",old.pending);holdAck(p,"kitchen",old.sourcepending);holdAck(p,"kitchen",old.stagepending) end
  old.active=false;old.options=false;if old.cancelScene then old.cancelScene(true) end
  if old.task then old.task:Cancel() end
  for _,w in ipairs({old.root,old.panel}) do if w and w.inst and w.inst:IsValid() then w:Kill() end end
 end
 p._mqkitchen=nil;p._mq4kitchen=nil
 if not on then return end
 local S={world=TheWorld,hud=p.HUD,active=false,options=false,done=0,qty=1,sort="frequent",page=1,next=0,found={},limit=10,started=0,maxmode=false,autoOpen=false,cycle=false,catalog=false,audience=(p.prefab=="wurt" or p.prefab=="warly") and p.prefab or "all",catalogScope="all"}
 p._mqkitchen=S
 local function current() return ThePlayer==p and TheWorld==S.world and p.HUD==S.hud and p._mqkitchen==S end
 local function retire()
  S.active=false;S.waiting=false;S.options=false;S.sceneAction=nil;S.pending=nil;S.sourcepending=nil;S.stagepending=nil;S.job=nil
  if S.task then S.task:Cancel();S.task=nil end
  for _,w in ipairs({S.root,S.panel}) do if w and w.inst and w.inst:IsValid() then w:Kill() end end
  if p._mqkitchen==S then p._mqkitchen=nil;p._mq4kitchen=nil end
 end
 local function arm(field,q)
  q.world,q.hud=S.world,S.hud;S[field]=q;return q
 end
 S.favourites={};S.favTouched={};S.favLoaded=false
 local function saveFavourites()
  if not current() or not S.favLoaded then return end
  local out={};for n,v in pairs(S.favourites)do if v then out[#out+1]=n end end;table.sort(out)
  TheSim:SetPersistentString("tk_kitchen_favourites",table.concat(out,","),false)
 end
 local W=require("widgets/widget");local I=require("widgets/image");local T=require("widgets/text");local B=require("widgets/imagebutton")
 local function valid(w) return w and w.inst and w.inst:IsValid() end
 local function inv() return p.replica.inventory end
 local function editing() return rawget(_G,"MW_BP_SCREEN")~=nil end
 local function hud() local m=rawget(_G,"TK43_NATIVE_MODAL");return (not m or not m(p)) and current() and TheFrontEnd:GetActiveScreen()==p.HUD and not editing() end
 local function rect(w,x,y,a,b,r,g,c,alpha)
  local q=w:AddChild(I("images/global.xml","square.tex"));q:SetPosition(x,y,0);q:ScaleToSize(a,b);tktint(w,q,r,g,c,alpha or 1,"panel");q:SetClickable(false);return q
 end
 local function txt(w,x,y,size,s,width)
  local styled=rawget(_G,"TK_HUD_TEXT");if styled then return styled(w,CHATFONT or UIFONT or NUMBERFONT,size,s,x,y,width)end
  local t=w:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,size,s));t:SetPosition(x,y,0);t:SetColour(.97,.91,.77,1);t:SetClickable(false)
  if width and t.SetRegionSize then t:SetRegionSize(width,size+9);t:SetHAlign(ANCHOR_MIDDLE) end
  return t
 end
 local function button(w,x,y,a,b,s,fn,kind)
  local q=tkbutton(w,B,a,b,kind or "row")
  q:SetPosition(x,y,0);tkchild(w,q);tktint(w,q.image,q._tkNativeTexture and 1 or .30,q._tkNativeTexture and 1 or .22,q._tkNativeTexture and 1 or .14,.9,"button")
  local t=txt(q,0,0,math.min(22,math.floor(b*.55)),s,a-5)
  if kind=="gold" and q._tkNativeTexture then t:SetColour(.15,.095,.045,1) end
  q:SetOnClick(function() if hud() and not S.bookBlockedSince then fn() end end)
  return q,t
 end
 local function art(w,n,x,y,size)
  local bind=rawget(_G,"MQ4_ICON_BIND")
  if bind then return bind(w,n,x,y,size,"ЕДА") end
  local t=txt(w,x,y,16,"",size)
  local function set(v) t:SetString(v and v:sub(1,4):upper() or "") end
  set(n);return set
 end
 local function foodtype(e)
  local ed=e and e.components and e.components.edible
  if ed then return ed.foodtype,ed.secondaryfoodtype end
  local ft=rawget(_G,"FOODTYPE") or {}
  if e and e.HasTag then
   local types,seen={},{}
   for _,v in pairs(ft) do if type(v)=="string" and not seen[v] and e:HasTag("edible_"..v) then seen[v]=true;types[#types+1]=v end end
   table.sort(types);return types[1],types[2]
  end
 end
 local catalogCache={}
 local function catalogue(scope)
  if scope~="inventory" and catalogCache[scope] then return catalogCache[scope] end
  local out={}
  for _,pf in ipairs({"cookpot","portablecookpot","archive_cookpot"}) do
   for n,r in pairs(cooking.recipes[pf] or {}) do
    local name=r.name or n
    local q=out[name] or {name=name,r=r,qty=0,catalog=true,cookers={}}
    q.cookers[pf]=true;out[name]=q
   end
  end
  if scope=="inventory" then
   local seen={};local result={}
   local function visit(c)
    if not c then return end
    for _,e in pairs(c:GetItems() or {}) do if e and e:IsValid() and not seen[e] then
     seen[e]=true;local f,secondary=foodtype(e);local known=out[e.prefab]
     if f or known then
      local ed=e.components and e.components.edible
      local r=known and known.r or {foodtype=f,secondaryfoodtype=secondary,health=ed and ed.healthvalue,hunger=ed and ed.hungervalue,sanity=ed and ed.sanityvalue}
      local q=result[e.prefab] or {name=e.prefab,r=r,qty=0,catalog=true,cookers=known and known.cookers or {},prepared=known~=nil or e:HasTag("preparedfood") or e:HasTag("pre-preparedfood"),inventory=true}
      q.qty=q.qty+stack(e);result[e.prefab]=q
     end
    end end
   end
   local i=inv();visit(i);if i then visit(i:GetOverflowContainer()) end;return result
  end
  for n,q in pairs(out) do
   q.prepared=true
   if scope=="ordinary" and not q.cookers.cookpot then out[n]=nil
   elseif scope=="warly" and (not q.cookers.portablecookpot or q.cookers.cookpot) then out[n]=nil end
  end
  catalogCache[scope]=out;return out
 end
 local function dietary(x,audience)
  local r=x.r or {};local ft=rawget(_G,"FOODTYPE") or {};local a=audience
  local f=r.foodtype;local sf=r.secondaryfoodtype
  if a=="wurt" then
   local group=rawget(_G,"FOODGROUP");local accepted=group and group.VEGETARIAN and group.VEGETARIAN.types
   local allowed={}
   if accepted then for _,v in ipairs(accepted) do allowed[v]=true end
   else for _,n in ipairs({"VEGGIE","SEEDS","GENERIC","GOODIES"}) do if ft[n] then allowed[ft[n]]=true end end end
   if not f then return "Вурт: тип еды не известен" end
   if not allowed[f] and not allowed[sf] then return "Вурт: не подходит" end
   return f==ft.VEGGIE and "Вурт: овощная еда, бонус сытости" or "Вурт: подходит по типу"
  elseif a=="warly" then
   if x.inventory and not x.prepared then return "Варли: нужна готовая еда" end
   return "Варли: повторы снижают эффект"
  end
  return "Базовые значения • свежесть и персонаж влияют"
 end
 local function available(e)
  return e and e:IsValid() and not e:HasTag("burnt") and not e:HasTag("burning") and p:GetDistanceSqToInst(e)<=36
 end
 local function isopen(e)
  return available(e) and e.replica and e.replica.container and e.replica.container:IsOpenedBy(p)
 end
 local function eligibleOpened(e)
  if not e or not pots[e.prefab] or not isopen(e) then return false end
  local c=e.replica.container
  return c:GetNumSlots()==4 and not c:AcceptsStacks() and c:CanBeOpened() and not e:HasTag("donecooking") and not c:IsBusy() and not c:IsReadOnlyContainer()
 end
 local function openedpot(preferred)
  -- A second container may change iteration order; don't swap the active
  -- book to an equidistant pot or discard it while its replica is busy.
  if preferred and eligibleOpened(preferred) then return preferred end
  local best,d;local i=inv();if not i then return nil end
  for e in pairs(i:GetOpenContainers() or {}) do
   if eligibleOpened(e) then local n=p:GetDistanceSqToInst(e);if not d or n<d or n==d and (e.GUID or 0)<(best.GUID or 0) then best,d=e,n end end
  end
  return best
 end
 -- One DST turf tile is four world units. The centre is fixed for the batch.
 local function usable(e)
  return e and e:IsValid() and pots[e.prefab] and not e:HasTag("burnt") and not e:HasTag("burning") and not e:HasTag("INLIMBO") and e.replica and e.replica.container
 end
 local nearAt=0;local nearEntity
 local function nearbyCooker(now,current)
  if current then nearEntity=current;return current end
  if nearEntity and usable(nearEntity) and p:GetDistanceSqToInst(nearEntity)<=36 then return nearEntity end
  if nearEntity then nearAt=0 end;nearEntity=nil
  if now<nearAt then return nil end;nearAt=now+.65
  local x,y,z=p.Transform:GetWorldPosition();local d
  for _,e in ipairs(TheSim:FindEntities(x,y,z,6,{"stewer"},{"INLIMBO","burnt","burning","NOCLICK"}) or {}) do
   if usable(e) then local n=p:GetDistanceSqToInst(e);if n<=36 and (not d or n<d) then nearEntity,d=e,n end end
  end
  return nearEntity
 end
 local function nearby(first,x,z,limit,recipe)
  local list,seen={},{}
  local function add(e)
   if not usable(e) or seen[e] then return end
   local ex,ey,ez=e.Transform:GetWorldPosition()
   if (ex-x)^2+(ez-z)^2>16^2 then return end
   local c=e.replica.container
   if c:GetNumSlots()~=4 or c:AcceptsStacks() or c:IsReadOnlyContainer() or not c:CanBeOpened() or e:HasTag("donecooking") then return end
   if c:IsOpenedBy(p) and (c:IsBusy() or (e~=first and not c:IsEmpty())) then return end
   if recipe then
    local hit=outcome(e.prefab,recipeorder(e.prefab),recipe.list)
    if not hit or hit.n~=recipe.name then return end
   elseif first and e.prefab~=first.prefab then return end
   seen[e]=true;list[#list+1]=e
  end
  add(first)
  for _,e in ipairs(TheSim:FindEntities(x,0,z,16,{"stewer"},{"INLIMBO","burnt","burning","NOCLICK"})) do add(e) end
  table.sort(list,function(a,b)
   if a==b then return false elseif a==first then return true elseif b==first then return false end
   local da,db=p:GetDistanceSqToInst(a),p:GetDistanceSqToInst(b)
   if da==db then return a.GUID<b.GUID end;return da<db
  end)
  while #list>limit do table.remove(list) end
  return list
 end
 local function sources(fast)
  local rows,stock,seen,owned={},{},{},{}
  local function add(c,kind,fridge)
   if not c then return end
   for slot,e in pairs(c:GetItems() or {}) do
    if type(slot)=="number" and e and e:IsValid() and not seen[e] and cooking.IsCookingIngredient(e.prefab) and e.prefab~="spoiled_food" then
     local ii=e.replica and e.replica.inventoryitem
     if not ii or not ii.IsLockedInSlot or not ii:IsLockedInSlot() then
      seen[e]=true
      local f=freshness(e);local n=e.prefab;local amount=stack(e);local cost=0
      if not fast then
       local d=cooking.ingredients[aliases[n] or n];local tags=d and d.tags or {}
       cost=.7+f*.4+(tags.meat or 0)*.25+(tags.fish or 0)*.4
       if n=="ice" or n=="berries" or n=="twigs" then cost=cost-.35 end
       if n=="butter" or n=="royal_jelly" or n=="mandrake" or n=="dragonfruit" or n=="goatmilk" then cost=cost+4 end
      end
      rows[#rows+1]={c=c,kind=kind,slot=slot,e=e,f=f,fridge=fridge}
      local q=stock[n] or {count=0,cost=cost};q.count=q.count+amount;q.cost=math.min(q.cost,cost);stock[n]=q
      if kind~="fridge" then owned[n]=(owned[n] or 0)+amount end
     end
    end
   end
  end
  local i=inv();if not i then return rows,stock,owned end
  add(i,"inv");add(i:GetOverflowContainer(),"bag")
  for e in pairs(i:GetOpenContainers() or {}) do
   if fridges[e.prefab] and isopen(e) then
    local c=e.replica.container
    if not c.IsReadOnlyContainer or not c:IsReadOnlyContainer() then add(c,"fridge",e) end
   end
  end
  return rows,stock,owned
 end
 -- Container replication sends itemlose/itemget separately. During a
 -- predicted transfer or initial fridge registration, transient stock is
 -- not a new recipe inventory. Observe it when the whole source is stable.
 local function sourceBusy()
  local i=inv();if not i then return true end
  local function busy(c)return c and ((c.IsBusy and c:IsBusy()) or (c.classified and c.classified.IsBusy and c.classified:IsBusy())) end
  if busy(i) or busy(i:GetOverflowContainer()) then return true end
  for e in pairs(i:GetOpenContainers() or {}) do
   if fridges[e.prefab] and e.replica and busy(e.replica.container) then return true end
  end
  return false
 end
 local function signature(pot,stock,hand)
  local a={};for n,v in pairs(stock) do a[#a+1]=n.."="..v.count end;table.sort(a)
  return tostring(pot.GUID)..":"..table.concat(a,",")..":"..table.concat(hand or {},",")
 end
 local function potslots(e)
  local c=e.replica.container;local list={}
  for i=1,4 do local q=c:GetItemInSlot(i);if q then list[#list+1]=q.prefab end end
  return list
 end
 local function census(pot)
  local _,stock=sources()
  local hand=potslots(pot)
  for _,n in ipairs(hand) do
   if cooking.ingredients[aliases[n] or n] then
    local q=stock[n] or {count=0,cost=0}
    q.count=q.count+1;stock[n]=q
   end
  end
  return stock,hand
 end

 -- Side recipe browser: independent compact list and detail pages.
 -- Native quagmire cookbook atlas is optional; no Workshop texture dependency.
 local function cookbookframe(parent,width,height)
  local frame=rawget(_G,"TK_DRAW_FRAME")
  if frame then local ok=pcall(frame,parent,width,height);if ok then return end end
  local draw=rawget(_G,"TK_DRAW_IMAGE")
  local border
  if draw then local ok,q=pcall(draw,parent,"images/quagmire_recipebook.xml","quagmire_recipe_menu_block.tex",0,0,width,height,{.82,.70,.48,1});if ok then border=q end end
  if not border then
   local frame=rawget(_G,"TK_DRAW_FRAME")
   if frame then local ok=pcall(frame,parent,width,height);if ok then return end end
   rect(parent,0,0,width-6,height-6,.29,.21,.115,.98)
   rect(parent,0,height/2-2,width,4,.72,.54,.30,1)
   rect(parent,0,-height/2+2,width,4,.72,.54,.30,1)
   rect(parent,-width/2+2,0,4,height-8,.57,.40,.22,1)
   rect(parent,width/2-2,0,4,height-8,.57,.40,.22,1)
  end
 end
 local function divider(parent,y)
  local draw=rawget(_G,"TK_DRAW_IMAGE")
  if draw then local ok,q=pcall(draw,parent,"images/quagmire_recipebook.xml","quagmire_recipe_line.tex",0,y,376,5);if ok and q then return q end end
  if draw then local ok,q=pcall(draw,parent,"images/global_redux.xml","player_list_banner.tex",0,y,374,9,{1,.87,.60,.83});if ok and q then return q end end
  return rect(parent,0,y,374,2,.73,.55,.31,.9)
 end
 local function recipeslot(parent,x,y,size)
  local draw=rawget(_G,"TK_DRAW_IMAGE")
  if draw then
   local ok,q=pcall(draw,parent,"images/quagmire_recipebook.xml","ingredient_slot.tex",x,y,size,size)
   if ok and q then return q end
   ok,q=pcall(draw,parent,"images/hud.xml","craft_slot.tex",x,y,size,size)
   if ok and q then return q end
  end
  local ok,q=pcall(function() return parent:AddChild(I("images/hud.xml","equip_slot.tex")) end)
  if ok and q then q:SetPosition(x,y);q:ScaleToSize(size,size);q:SetClickable(false);return q end
  return rect(parent,x,y,size,size,.32,.24,.14,1)
 end
 local function show(node,on) if on then node:Show() else node:Hide() end end
 local root=p.HUD:AddChild(W("KitchenAnchor"));S.root=root
 root:SetHAnchor(ANCHOR_LEFT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0)
 local w=root:AddChild(W("KitchenQuick"));w.MW_mult=1;w:SetScale(1,1,1);tkmark(w,root);w:SetPosition(132,-78,0);w.MW_bs=1;w._mq4present=false;p._mq4kitchen=w
 -- Tiny launcher/progress only next to an open cooker (or while the batch runs).
 local quickFrame=w:AddChild(W("KitchenBadge"));quickFrame:SetClickable(false);cookbookframe(quickFrame,244,132)
 local quickart=art(w,"cookpot",-81,6,47)
 local mainstatus=txt(w,0,43,21,"Кухня",230);mainstatus:SetColour(1,.89,.60,1)
 local quickmode=txt(w,-12,6,16,"Рецепты",88)
 local stage=txt(w,0,-36,17,"",230)
 rect(w,0,-55,218,3,.17,.11,.07,.95)
 S.progressbar=rect(w,-108,-55,1,3,.65,.83,.68,1)
 local panel=p.HUD:AddChild(W("KitchenOptions"));S.panel=panel
 panel:SetHAnchor(ANCHOR_MIDDLE);panel:SetVAnchor(ANCHOR_MIDDLE)
 -- Compact fixed touch layout with height fitted to the visible page.
 local BOOK_W,BOOK_H=448,380
 panel:SetPosition(0,8,0);panel:SetScaleMode(SCALEMODE_PROPORTIONAL);panel:SetScale(1,1,1);panel:Hide()
 S.panelWidth,S.panelHeight=BOOK_W,BOOK_H
 local function xy(obj,method)
  if not obj or type(obj[method])~="function" then return nil end
  local ok,a,b=pcall(obj[method],obj);if not ok then return nil end
  if type(a)~="number" and a then a,b=a.x,a.y end
  if type(a)=="number" and type(b)=="number" and a==a and b==b then return a,b end
 end
 local function visible(node)
  if not node then return false end
  if node.shown==false or node.visible==false then return false end
  if node.IsVisible then local ok,v=pcall(node.IsVisible,node);if ok and v==false then return false end end
  return true
 end
 local function bookLayout(sw,sh,f,fx,fy)
  if not S.options or not hud() then return false end
  if not sw or not sh then
   sw,sh=TheSim:GetScreenSize()
   local old=S.bookBasis
   if old and old.sw==sw and old.sh==sh then f,fx,fy=old.f,old.fx,old.fy end
  end
  f=f or math.min(sw/1280,sh/720);fx,fy=fx or 1,fy or 1
  S.bookBasis={sw=sw,sh=sh,f=f,fx=fx,fy=fy}
  if f<=0 or sw<=0 or sh<=0 then return false end
  local left,right=.055*sw,.945*sw
  local bottom,top=.19*sh,.82*sh
  local h=S.panelHeight or BOOK_H
  local cap=math.min(.97,(top-bottom)/(h*f))
  local cuts={};local hasPot=false;local seen={}
  local controls=p.HUD and p.HUD.controls;local native=controls and controls.containers or {}
  local function occupy(l,r,b,t)
   if type(l)=="number" and type(r)=="number" and r>l and t>bottom and b<top then cuts[#cuts+1]={math.max(left,l-17*f),math.min(right,r+17*f),b-12*f,t+12*f} end
  end
  local function measure(entity,cw)
   if not entity or seen[entity] then return end;seen[entity]=true
   if pots[entity.prefab] then hasPot=true end
   local l,r,b,t
   local function part(node,ww,hh)
    if not visible(node) then return end
    local x,y=xy(node,"GetWorldPosition");if not x then return end;x,y=x/fx,y/fy
    -- Screen-space positions on a real HUD lie in the viewport. A local
    -- test double or unavailable mobile world coordinate is not trusted.
    if x<0 or x>sw or y<0 or y>sh then return end
    local sx,sy=xy(node,"GetWorldScale");sx=math.abs(sx or f*fx)/fx;sy=math.abs(sy or f*fy)/fy
    local ux,uy=xy(node,"GetSize");if ux and ux>=20 and ux<=400 then ww=math.max(ww,ux) end;if uy and uy>=20 and uy<=500 then hh=math.max(hh,uy) end
    local a,bb,cc,dd=x-ww*sx/2,x+ww*sx/2,y-hh*sy/2,y+hh*sy/2
    l=math.min(l or a,a);r=math.max(r or bb,bb);b=math.min(b or cc,cc);t=math.max(t or dd,dd)
   end
   if visible(cw) then
    for _,slot in pairs(cw.inv or {}) do part(slot,76,76) end
    part(cw.button,128,60)
    if cw.bgimage and visible(cw.bgimage) then part(cw.bgimage,80,80) end
    if not l then part(cw,pots[entity.prefab] and 150 or 260,pots[entity.prefab] and 420 or 270) end
   end
   if not l then
    local c=entity.replica and entity.replica.container
    local meta=c and c.GetWidget and c:GetWidget()
    local pos=meta and meta.pos
    if pos and type(pos.x)=="number" and type(pos.y)=="number" then
     local cx,cy=sw/2+pos.x*f,sh/2+pos.y*f
     local function at(v,ww,hh) if v and type(v.x)=="number" and type(v.y)=="number" then
      local x,y=cx+v.x*f*.6,cy+v.y*f*.6
      l=math.min(l or x-ww*f/2,x-ww*f/2);r=math.max(r or x+ww*f/2,x+ww*f/2);b=math.min(b or y-hh*f/2,y-hh*f/2);t=math.max(t or y+hh*f/2,y+hh*f/2)
     end end
     for _,v in ipairs(meta.slotpos or {}) do at(v,100,100) end
     at(meta.buttoninfo and meta.buttoninfo.position,158,78)
    end
   end
   if l then occupy(l,r,b,t)
   elseif pots[entity.prefab] then occupy(sw*.24,sw*.43,0,sh)
   else local cx,cy=sw/2,sh/2+200*f;occupy(cx-145*f,cx+145*f,cy-125*f,cy+125*f) end
  end
  -- Inventory is the authority for open status; inspect every open native
  -- container (including a fridge); never hide or reposition its slots.
  local i=inv()
  for e in pairs(i and i:GetOpenContainers() or {}) do
   if e and e.replica and e.replica.container then
    local bag=i.GetOverflowContainer and i:GetOverflowContainer()
    if e.replica.container~=bag then measure(e,type(native)=="table" and native[e] or nil) end
   end
  end
  local cx,cy,scale=sw/2,(bottom+top)/2,cap
  if #cuts>0 then
   cap=math.min(cap,.93);left,right=.20*sw,.80*sw
   table.sort(cuts,function(a,b)return a[1]<b[1] end)
   local best
   -- Evaluate real 2D rectangles, not a full-height exclusion column.
   -- An upper fridge can coexist with a lower side book. Never intersect
   -- any native slot/button bound, even after the camera/UI moves.
   local fit=cap
   while fit>=.679 and not best do
    local hh=h*f*fit;local ww=BOOK_W*f*fit
    local centers={(bottom+top)/2,bottom+hh/2,top-hh/2}
    local old=S.bookPlacement
    if old then table.insert(centers,1,old.cy) end
    for _,cut in ipairs(cuts) do
     centers[#centers+1]=cut[3]-hh/2;centers[#centers+1]=cut[4]+hh/2
    end
    for _,y in ipairs(centers) do
     if y-hh/2>=bottom-.01 and y+hh/2<=top+.01 then
     local cursor=left;local intervals={}
     for _,cut in ipairs(cuts) do
      if cut[4]>y-hh/2 and cut[3]<y+hh/2 then
       local a,b=math.max(left,cut[1]),math.min(right,cut[2])
       if b>a then if a>cursor then intervals[#intervals+1]={cursor,a} end;cursor=math.max(cursor,b) end
      end
     end
     if cursor<right then intervals[#intervals+1]={cursor,right} end
     for _,v in ipairs(intervals) do
      if v[2]-v[1]>=ww then
       local x=(v[1]+v[2])/2
       if old and old.cx-ww/2>=v[1] and old.cx+ww/2<=v[2] then x=old.cx end
       local score=old and ((x-old.cx)^2+(y-old.cy)^2) or (sw-x)^2+(y-(bottom+top)/2)^2*.1
       if not best or score<best.score then best={fit=fit,cx=x,y=y,score=score} end
      end
     end
     end
    end
    fit=fit-.04
   end
   if not best then
    -- Animated opening of a second native container can briefly occupy
    -- both sides. Don't close/reset the recipe on one impossible frame.
    -- Hide all book hit targets immediately, then wait for the UI to settle.
    if not S.bookBlockedSince then S.bookBlockedSince=GetTime();panel:Hide() end
    S.bookBounds=nil;S.bookNativeCuts=cuts
    return GetTime()-S.bookBlockedSince<.45
   end
   scale=best.fit;cx=best.cx;cy=best.y
  end
  if S.bookBlockedSince then S.bookBlockedSince=nil;panel:Show() end
  S.bookPlacement={cx=cx,cy=cy}
  local x,y=(cx-sw/2)/f,(cy-sh/2)/f-(BOOK_H-h)*scale/2
  local sig=string.format("%.3f|%.1f|%.1f",scale,x,y)
  if S.bookLayoutSig~=sig then S.bookLayoutSig=sig;panel:SetScale(scale,scale,scale);panel:SetPosition(x,y,0) end
  S.bookBounds={cx-BOOK_W*f*scale/2,cy-h*f*scale/2,cx+BOOK_W*f*scale/2,cy+h*f*scale/2}
  S.bookNativeCuts=cuts
  return true
 end
 S.layoutBook=bookLayout
 local fullFrame=panel:AddChild(W("FullRecipeFrame"));fullFrame:SetClickable(false);cookbookframe(fullFrame,BOOK_W,BOOK_H)
 local smallFrame=panel:AddChild(W("EmptyRecipeFrame"));smallFrame:SetPosition(0,(BOOK_H-218)/2,0);smallFrame:SetClickable(false);cookbookframe(smallFrame,BOOK_W,218);smallFrame:Hide()
 local mediumFrames={}
 for _,h in ipairs({246,310}) do
  local layer=panel:AddChild(W("ListFrame"..h));layer:SetPosition(0,(BOOK_H-h)/2,0);layer:SetClickable(false);cookbookframe(layer,BOOK_W,h);layer:Hide();mediumFrames[h]=layer
 end
 -- Header fixed at the top even as the backing changes size.
 local title=txt(panel,0,163,22,"Книга рецептов",212);title:SetColour(1,.94,.72,1)
 local headerIcon=panel:AddChild(W("BookIcon"));art(headerIcon,"cookbook",-180,163,36)
 local listRoot=panel:AddChild(W("RecipeBrowser"));local detailRoot=panel:AddChild(W("RecipeDetail"));detailRoot:Hide()
 local controls=listRoot:AddChild(W("ListSettings"));local content=listRoot:AddChild(W("AvailableRecipes"));local empty=listRoot:AddChild(W("EmptyRecipes"))
 local info=txt(listRoot,0,121,21,"Открой казан",416);info:SetColour(.91,.82,.59,1)
 divider(listRoot,137)
 local emptyMain=txt(empty,0,34,23,"Подбери продукты",404);emptyMain:SetColour(1,.84,.54,1)
 local emptyHint=txt(empty,0,10,20,"Открой холодильник или возьми еду",412)
 local emptyHint2=txt(empty,0,-13,19,"Проверь, достаточно ли ингредиентов",412)
 local selectname=txt(detailRoot,-3,114,23,"Выбери блюдо",244);selectname:SetColour(1,.90,.62,1)
 recipeslot(detailRoot,-168,100,62);local setart=art(detailRoot,"cookpot",-168,100,50)
 local detailInfo=txt(detailRoot,39,89,19,"",316);detailInfo:SetColour(1,.91,.72,1)
 local diettext=txt(detailRoot,39,67,18,"",316);diettext:SetColour(.86,.95,.66,1)
 divider(detailRoot,137);local detailDivider=divider(detailRoot,23)
 local statlabels,staticon={},{};
 local statnames={"Зд","Еда","Расс"};local statkeys={"health","hunger","sanity"}
 for j=1,3 do
  local cx=-136+(j-1)*136
  local draw=rawget(_G,"TK_DRAW_IMAGE")
  if draw then
   local ok,q=pcall(draw,detailRoot,"images/global_redux.xml","status_"..statkeys[j]..".tex",cx-37,43,28,28)
   if ok and q then staticon[j]=q end
  end
  statlabels[j]=txt(detailRoot,cx+(staticon[j] and 18 or 0),43,22,"",staticon[j] and 96 or 128)
 end
 local function statui(recipe)
  for j,lab in ipairs(statlabels) do
   local value=recipe and recipe[statkeys[j]]
   lab:SetString(type(value)=="number" and value==value and math.abs(value)<math.huge and ((staticon[j] and "" or statnames[j].." ")..string.format("%+g",value)) or "—")
   local numeric=type(value)=="number" and value==value and math.abs(value)<math.huge
   local positive=numeric and value>0;local negative=numeric and value<0
   lab:SetColour(negative and 1 or positive and .82 or .96,negative and .51 or positive and .97 or .85,negative and .38 or positive and .61 or .68,1)
  end
 end
 local ingredienticons,ingredientcounts,ingredientnames,ingredientSlots,ingredientTiles,ingredientPer={},{},{},{},{},{}
 for j=1,4 do
  local tile=detailRoot:AddChild(W("IngredientTile"..j));tile:SetClickable(false);ingredientTiles[j]=tile
  tile:SetPosition(-153+(j-1)*102,0,0)
  local draw=rawget(_G,"TK_DRAW_IMAGE");if not (draw and draw(tile,"images/frontend_redux.xml","list_tabs_normal.tex",0,-18,96,78,{1,.94,.81,.96})) then rect(tile,0,-18,96,78,.31,.23,.145,.84) end
  ingredientSlots[j]=recipeslot(tile,0,0,42)
  ingredienticons[j]=art(tile,nil,0,0,34)
  ingredientPer[j]=txt(tile,31,11,16,"",32);ingredientPer[j]:SetColour(1,.86,.54,1)
  ingredientnames[j]=txt(tile,0,-31,17,"",94)
  ingredientcounts[j]=txt(tile,0,-50,19,"",94)
 end
 local quantity=txt(detailRoot,0,-75,21,"Порций: 1",416);quantity:SetColour(1,.88,.57,1)
 local status=txt(detailRoot,0,-176,18,"",418)
 S.ingredientTiles=ingredientTiles
 local refresh,select,open,stop,start
 local limittext
 local favButton,favText=button(detailRoot,168,114,82,42,"В изб.",function()
  local x=S.selectedRecipe;if not S.options or not x then return end
  local n=x.name;S.favourites[n]=not S.favourites[n] or nil;S.favTouched[n]=true;S.listRank=nil;saveFavourites();refresh()
 end,"gold")
 S.favButton=favButton;S.favText=favText
 local function say(msg)
  mainstatus:SetString(msg)
  status:SetString(msg)
  if S.options and not S.selectedRecipe then info:SetString(msg) end
 end
 local function quickVisible(v)
  w._mq4present=not not v
  show(w,v or editing())
 end
 local function close()
  S.options=false;S.pendingAuto=nil;S.lastOpen=openedpot() or S.lastOpen;panel:Hide()
  S.bookBlockedSince=nil;S.bookPlacement=nil;S.bookBounds=nil;S.bookNativeCuts=nil;S.potMissingSince=nil
  quickVisible(hud() and (S.active or nearbyCooker(GetTime(),openedpot())~=nil))
 end
 S.close=close
 button(panel,166,163,96,43,"Закрыть",close,"gold")
 local catalogbtn,cataloglabel=button(panel,-166,163,96,43,"Каталог",function()
  S.catalog=not S.catalog;S.listRank=nil;S.selected=nil;S.selectedRecipe=nil;S.page=1;S.sig=nil;S.job=nil
  if S.catalog then S.catalogfound=catalogue(S.catalogScope) else S.found={};S.pot=nil;S.hand={} end
  refresh()
 end,"gold")
 local back=button(panel,-166,163,96,43,"Назад",function()
  S.selected=nil;S.selectedRecipe=nil;S.qty=1;status:SetString("");refresh()
 end,"row");back:Hide()
 local modeLabel,autoLabel,sortLabel
 local sortlabels={{"frequent","Частое"},{"qty","Порции"},{"hunger","Сытость"},{"health","Здоровье"},{"sanity","Рассудок"}}
 local function prefui()
  modeLabel:SetString(S.maxmode and "Макс. порций" or "Экономия")
  autoLabel:SetString(S.autoOpen and "Прогноз: да" or "Прогноз: нет")
  for _,v in ipairs(sortlabels) do if v[1]==S.sort then sortLabel:SetString(v[2]);break end end
 end
 local _,sl=button(controls,-140,86,134,44,"Частое",function()
  for j,v in ipairs(sortlabels) do if v[1]==S.sort then S.sort=sortlabels[j%#sortlabels+1][1];break end end
  S.page=1;S.listRank=nil;prefui();refresh()
 end,"row");sortLabel=sl
 local modebutton,ml=button(controls,0,86,134,44,"Экономия",function()
  S.maxmode=not S.maxmode;S.maxmodeChanged=true
  S.sig=nil;S.job=nil;S.found={};S.listRank=nil;S.selected=nil;S.selectedRecipe=nil;S.page=1
  TheSim:SetPersistentString("tk_kitchen_maxmode",S.maxmode and "1" or "0",false)
  prefui();refresh()
 end,"row");modeLabel=ml;modeLabel:SetSize(19)
 local autobutton,al=button(controls,140,86,134,44,"Прогноз: нет",function()
  S.autoOpen=not S.autoOpen;S.pendingAuto=nil;S.predictionChanged=true
  TheSim:SetPersistentString("tk453_kitchen_prediction",S.autoOpen and "1" or "0",false);prefui()
 end,"row");autoLabel=al;autoLabel:SetSize(19)
 local scopebutton,scopelabel=button(controls,0,86,134,44,"Все блюда",function()
  local choices={"all","ordinary","warly","inventory"}
  for j,k in ipairs(choices) do if S.catalogScope==k then S.catalogScope=choices[j%#choices+1];break end end
  S.catalogfound=catalogue(S.catalogScope);S.listRank=nil;S.page=1;S.selected=nil;S.selectedRecipe=nil;refresh()
 end,"row");scopebutton:Hide()
 local audiencebutton,audiencelabel=button(controls,140,86,134,44,"Для: все",function()
  S.audience=S.audience=="all" and "wurt" or S.audience=="wurt" and "warly" or "all";refresh()
 end,"row");audiencebutton:Hide()
 local quickbutton,quicktext=button(w,80,6,72,48,"Откр.",function() if S.active or S.waiting then stop("Стоп • проверь казаны") else open() end end,"slot")
 quicktext:SetPosition(0,0,0);quicktext:SetSize(20)
 local cards={}
 for j=1,4 do
  local idx=j;local cx=(j%2==1 and -108 or 108);local cy=j<=2 and 26 or -43
  local q=tkbutton(content,B,208,62,"row")
  q:SetPosition(cx,cy,0);tkchild(content,q);tktint(content,q.image,q._tkNativeTexture and 1 or .30,q._tkNativeTexture and 1 or .22,q._tkNativeTexture and 1 or .14,1,"button")
  q:SetOnClick(function() if hud() and S.options and not S.bookBlockedSince then local n=S.display and S.display[idx];if n then select(n) end end end)
  recipeslot(q,-73,0,51)
  local a=art(q,nil,-73,0,41)
  local t=txt(q,26,11,20,"",142)
  local detail=txt(q,26,-14,17,"",142);detail:SetColour(1,.88,.52,1)
  cards[j]={q=q,t=t,a=a,d=detail}
 end
 local nav=content:AddChild(W("RecipePages"));nav:SetPosition(0,-98,0)
 local pagetxt=txt(nav,0,0,20,"1 / 1")
 button(nav,-155,0,104,43,"‹",function() S.page=math.max(1,S.page-1);refresh() end,"row")
 button(nav,155,0,104,43,"›",function() S.page=S.page+1;refresh() end,"row")
 local function adjust(n)
  local x=S.selectedRecipe or S.found[S.selected];if not x or x.catalog then return end
  S.qty=math.max(1,math.min(x.qty,S.qty+n));refresh()
 end
 local qtycontrols={}
 qtycontrols[1]=button(detailRoot,-139,-106,124,39,"−1",function() adjust(-1) end)
 qtycontrols[2]=button(detailRoot,0,-106,136,39,"Макс.",function() adjust(math.huge) end,"gold")
 qtycontrols[3]=button(detailRoot,139,-106,124,39,"+1",function() adjust(1) end)
 local nextpreview=0;local previewpots=0
 local limits={1,4,8,10};local li=4
 local limitbutton,lt=button(detailRoot,-151,-146,120,40,"Казаны: 10",function()
  li=li%#limits+1;S.limit=limits[li];limittext:SetString("Казаны: "..S.limit);nextpreview=0;refresh()
 end);limittext=lt;limittext:SetSize(18)
 local cyclebutton,cyclelabel
 cyclebutton,cyclelabel=button(detailRoot,-9,-146,158,40,"Автосбор: выкл",function() S.cycle=not S.cycle;refresh() end,"row");cyclelabel:SetSize(19)
 local go,gotext=button(detailRoot,148,-146,130,40,"ГОТОВИТЬ",function() start() end,"gold")
 local function sortval(a)
  local v=(S.sort=="qty" or S.sort=="frequent") and a.qty or (a.r and a.r[S.sort])
  return type(v)=="number" and v==v and math.abs(v)<math.huge and v or 0
 end
 local function setview(mode,rows)
  S.view=mode
  local isdetail=mode=="detail";local islist=mode=="list"
  local h=isdetail and (S.catalog and 218 or BOOK_H) or (islist and ((rows or 1)>2 and 310 or 246) or 218)
  show(fullFrame,h==BOOK_H);show(smallFrame,h==218)
  for n,layer in pairs(mediumFrames) do show(layer,h==n) end
  show(headerIcon,false);show(back,isdetail);show(catalogbtn,not isdetail)
  show(listRoot,not isdetail);show(detailRoot,isdetail);show(content,islist);show(empty,mode=="empty")
  title:SetString(isdetail and "Рецепт" or S.catalog and "Каталог еды" or "Книга рецептов")
  local changed=S.panelHeight~=h;S.panelHeight=h
  if S.options and changed then bookLayout() end
 end
 refresh=function()
  if not S.options then return end
  local list={};for _,x in pairs(S.catalog and (S.catalogfound or {}) or S.found) do list[#list+1]=x end
  show(modebutton,not S.catalog);show(autobutton,not S.catalog);show(scopebutton,S.catalog);show(audiencebutton,S.catalog)
  cataloglabel:SetString(S.catalog and "Казан" or "Каталог")
  scopelabel:SetString(({all="Все блюда",ordinary="Обычный",warly="Варли",inventory="Еда в сумке"})[S.catalogScope])
  audiencelabel:SetString(({all="Для: все",wurt="Для: Вурт",warly="Для: Варли"})[S.audience])
  S.listRank=S.listRank or {};local rank=S.listRank
  local recent=p._tkKitchenRecent
  local function priority(n)
   if S.sort~="frequent" then return 0 end
   return S.favourites[n] and 2 or recent and recent.name==n and 1 or 0
  end
  table.sort(list,function(a,b)
   local pa,pb=priority(a.name),priority(b.name);if pa~=pb then return pa>pb end
   local ra,rb=rank[a.name],rank[b.name];if ra and rb then return ra<rb elseif ra or rb then return ra~=nil end
   local x,y=sortval(a),sortval(b);if x==y then return a.name<b.name end;return x>y
  end)
  S.rankSerial=S.rankSerial or 0;for _,x in ipairs(list)do if not rank[x.name] then S.rankSerial=S.rankSerial+1;rank[x.name]=S.rankSerial end end
  local pages=math.max(1,math.ceil(#list/4));S.page=math.max(1,math.min(pages,S.page));pagetxt:SetString(S.page.." / "..pages)
  S.display={}
  for j,c in ipairs(cards) do
   local x=list[(S.page-1)*4+j]
   if x then
    c.q:Show();S.display[j]=x.name;c.t:SetString(name(x.name));c.a(x.name)
    local mark=S.favourites[x.name] and "Избр." or recent and recent.name==x.name and "Нед." or ""
    local k=(S.sort=="qty" or S.sort=="frequent") and "hunger" or S.sort
    local letter=({hunger="Е",health="З",sanity="Р"})[k] or ""
    local v=x.r and x.r[k];local metric=type(v)=="number" and v==v and math.abs(v)<math.huge and (letter..string.format("%+g",v)) or ""
    local detail=x.catalog and (x.inventory and "×"..x.qty or (x.cookers.cookpot and "" or "Варли")) or ("×"..x.qty)
    local extra=mark~="" and mark or metric
    c.d:SetString(extra~="" and (detail~="" and detail.." · "..extra or extra) or detail)
   else c.q:Hide() end
  end
  local x=S.selectedRecipe or (S.catalog and S.catalogfound or S.found)[S.selected]
  if not x then
   if S.catalog then info:SetString("Записей: "..#list.." • базовые значения") end
   local rows=math.max(1,math.min(4,#list-(S.page-1)*4))
   nav:SetPosition(0,rows>2 and -104 or -35,0);show(nav,pages>1)
   setview(#list>0 and "list" or "empty",rows)
   local hand=#(S.hand or {})
   if S.catalog then
    info:SetString("Рецепты • значения свежей еды");emptyMain:SetString("Нет записей");emptyHint:SetString("Выбери другую категорию");emptyHint2:SetString("Рецепты из самой игры")
   elseif not S.pot then
    emptyMain:SetString("Подойди к казану");emptyHint:SetString("Открой его обычным нажатием");emptyHint2:SetString("Появятся доступные рецепты")
   elseif S.job then
    emptyMain:SetString("Ищу подходящие блюда…");emptyHint:SetString(hand>0 and ("Учитываю казан: "..hand.."/4") or "Проверяю запасы и рецепты");emptyHint2:SetString("Случайные блюда исключены")
   else
    emptyMain:SetString("Нет подходящего блюда");emptyHint:SetString(hand>0 and "Проверь состав казана" or "Возьми не менее 4 продуктов");emptyHint2:SetString("Можно открыть холодильник рядом")
   end
   return
  end
  setview("detail")
  selectname:SetString(name(x.name));setart(x.name);diettext:SetString(dietary(x,S.audience));favText:SetString(S.favourites[x.name] and "Избр." or "В изб.")
  for _,b in ipairs(qtycontrols) do show(b,not x.catalog) end
  show(limitbutton,not x.catalog and S.cycle);show(cyclebutton,not x.catalog);show(go,not x.catalog)
  cyclebutton:SetPosition(S.cycle and -9 or -113,-146,0);go:SetPosition(S.cycle and 148 or 120,-146,0)
  for _,t in ipairs(ingredientTiles) do show(t,false) end
  show(detailDivider,not x.catalog)
  quantity:SetPosition(0,x.catalog and 10 or -75,0);status:SetPosition(0,x.catalog and -16 or -176,0)
  if x.catalog then
   statui(x.r)
   detailInfo:SetString(x.inventory and "В инвентаре: "..x.qty or (x.cookers.cookpot and "Обычный казан" or x.cookers.portablecookpot and "Переносной казан Варли" or "Другой казан"))
   for _,icon in ipairs(ingredienticons) do icon(nil) end
   quantity:SetString(x.inventory and "Показатели без учёта свежести" or "Открой казан для подбора ингредиентов")
   status:SetString("Каталог показывает базовые, не гарантированные эффекты")
   return
  end
  if GetTime()>=nextpreview and S.pot then local px,py,pz=p.Transform:GetWorldPosition();previewpots=#nearby(S.pot,px,pz,S.limit,x);nextpreview=GetTime()+.6 end
  local accessible=x.qty
  S.qty=math.max(1,math.min(math.max(1,accessible),S.qty))
  cyclelabel:SetString(S.cycle and "Автосбор: вкл" or "Автосбор: выкл")
  local need=counts(x.list);local enough=true
  local unique,seen={},{}
  for _,n in ipairs(x.list) do if not seen[n] then seen[n]=true;unique[#unique+1]=n end end
  for j,icon in ipairs(ingredienticons) do
   local n=unique[j];local tile=ingredientTiles[j]
   if n then
    tile:SetPosition((j-(#unique+1)/2)*102,0,0);tile:Show();icon(n)
    local per=need[n]
    ingredientnames[j]:SetString(name(n));ingredientPer[j]:SetString(per>1 and "×"..per or "")
    local have=S.stock and S.stock[n] and S.stock[n].count or 0
    local required=per*S.qty;local ready=have>=required;enough=enough and ready
    ingredientcounts[j]:SetString(have.."/"..required)
    ingredientcounts[j]:SetColour(ready and .75 or 1,ready and .96 or .56,ready and .55 or .37,1)
   else tile:Hide();icon(nil) end
  end
  statui(x.r);quantity:SetString("Порций: "..S.qty.." / "..accessible)
  if GetTime()>=nextpreview and S.pot then local px,py,pz=p.Transform:GetWorldPosition();previewpots=#nearby(S.pot,px,pz,S.limit,x);nextpreview=GetTime()+.6 end
  detailInfo:SetString((S.cycle and ("Казанов до "..previewpots) or "Только открытый казан").." • "..#(S.hand or {}).."/4")
  if go._tkNativeTexture then tkcolor(go,1,enough and .95 or .65,enough and .68 or .55,1) else tkcolor(go,enough and .39 or .30,enough and .53 or .21,enough and .23 or .14,1) end
 end
 select=function(n) S.selected=n;S.selectedRecipe=(S.catalog and S.catalogfound or S.found)[n];S.qty=1;nextpreview=0;status:SetString("");refresh() end
 open=function(forceCatalog)
  if S.active or S.waiting then say("Сначала останови готовку");return end
  local f=p._mq7;if f and f.farmoptions then say("Закрой панель огорода");return end
  S.options=true;S.listRank=nil;S.catalog=forceCatalog==true or openedpot()==nil;if S.catalog then S.catalogfound=catalogue(S.catalogScope) end;panel:Show();quickVisible(false);S.sig=nil;S.job=nil;S.pot=nil;S.hand={};S.found={};S.selected=nil;S.selectedRecipe=nil;S.page=1;nextpreview=0;info:SetString("Проверяю продукты");refresh()
  if not bookLayout() then close();stage:SetString("Нужно место рядом с казаном");S.manualMessageUntil=GetTime()+4;return false end
  return true
 end
 -- Main Active commands should open the actual current pot, not force the
 -- static catalogue. Repeated taps leave the user's selected recipe intact.
 S.openContext=function() if not hud() then return false end;if S.options then return true end;return open(false) end
 S.openCatalog=function() if not hud() then return false end;if S.options and S.catalog then return true end;return open(true) end
 quickVisible(hud() and nearbyCooker(GetTime(),openedpot())~=nil)
 local function idle(pc)
  if not pc or not pc:IsEnabled() or pc:IsBusy() or pc:IsDoingOrWorking() or pc.directwalking or pc.dragwalking or pc.placer or pc.deployplacer or p:GetBufferedAction() or p:HasTag("moving") then return false end
  local i=inv();if not i or i:GetActiveItem() or i:IsHeavyLifting() or (i.classified and i.classified.IsBusy and i.classified:IsBusy()) then return false end
  return not (p.replica.rider and p.replica.rider:IsRiding())
 end
 local function danger()
  if p:HasTag("attack") or p:HasTag("playerghost") or (p.sg and (p.sg:HasStateTag("attack") or p.sg:HasStateTag("abouttoattack"))) then return true end
  local c=p.replica.combat;local e=c and c:GetTarget()
  return e and e:IsValid() and p:GetDistanceSqToInst(e)<=36 and e.replica and e.replica.combat and e.replica.combat:GetTarget()==p
 end
 local function externalContainer(i)
  for e in pairs(i and i:GetOpenContainers() or {}) do
   local r=e.replica
   local own=r and r.inventoryitem and r.inventoryitem.IsGrandOwner and r.inventoryitem:IsGrandOwner(p)
   local overflow=r and r.container and r.container==i:GetOverflowContainer()
   if not own and not overflow and not fridges[e.prefab] and not pots[e.prefab] then return true end
  end
  return false
 end
 -- Native movement prediction, one RPC per owned action. A direct RPC
 -- alone can leave a predicted mobile client stationary until joystick input.
 local function cancelScene(onlyBuffered)
  local q=S.sceneAction;S.sceneAction=nil
  if not q then return end
  local pc=p.components and p.components.playercontroller
  local current=p.GetBufferedAction and p:GetBufferedAction()
  if current==q.a and pc then
   if p.ClearBufferedAction then pcall(p.ClearBufferedAction,p) end
   if not onlyBuffered and not pc.directwalking and not pc.dragwalking then
    if pc.locomotor and pc.locomotor.Stop then pcall(pc.locomotor.Stop,pc.locomotor) end
    if not pc.ismastersim and pc.RemoteStopWalking then pcall(pc.RemoteStopWalking,pc) end
   end
  end
 end
 S.cancelScene=cancelScene
 local function scene(pc,e,kind)
  local l,r
  if pc.GetSceneItemControllerAction then l,r=pc:GetSceneItemControllerAction(e) end
  local a,right,actionbutton
  if l and l.action==kind and l.target==e then a=l elseif r and r.action==kind and r.target==e then a=r;right=true end
  if not a and pc.GetActionButtonAction then
   local q=pc:GetActionButtonAction(e)
   if q and q.action==kind and q.target==e then a=q;actionbutton=true end
  end
  if not a and type(BufferedAction)=="function" and
   ((kind==ACTIONS.RUMMAGE and e.replica and e.replica.container and e.replica.container:CanBeOpened())
     or (kind==ACTIONS.HARVEST and e:HasTag("donecooking"))) then
   a=BufferedAction(p,e,kind)
  end
  if not a or not current() then return false end
  local rpc=RPC and (right and RPC.ControllerAltActionButton or RPC.ControllerActionButton)
  if not pc.ismastersim and not (rpc or actionbutton and pc.RemoteActionButton) then return false end
  local q={a=a};S.sceneAction=q
  local function send()
   if q.sent or S.sceneAction~=q or p._mqkitchen~=S or not S.active or not hud() or actionLocked(p,"kitchen") or p._mqpause or manualbusy(p) or danger() or warehousebusy(p) or not e:IsValid() then return end
   local i=inv();if not i or externalContainer(i) or i:GetActiveItem() or i:IsHeavyLifting() then return end
   q.sent=true
   if actionbutton and pc.RemoteActionButton then pc:RemoteActionButton(a,true)
   elseif rpc then SendRPCToServer(rpc,kind.code,e,true,true,kind.mod_name) end
  end
  if pc.ismastersim then pc:DoAction(a)
  elseif not pc.locomotor then
   if a.action.pre_action_cb then a.action.pre_action_cb(a) end;send()
  elseif pc.CanLocomote and pc:CanLocomote() then
   a.preview_cb=send
   if pc.DoAction then pc:DoAction(a) elseif pc.locomotor.PreviewAction then pc.locomotor:PreviewAction(a,true) else S.sceneAction=nil;return false end
  else S.sceneAction=nil;return false end
  return true
 end
 local function total(i,n)
  local count=0
  local function add(c)
   if c then for _,e in pairs(c:GetItems() or {}) do if e and e:IsValid() and e.prefab==n then count=count+stack(e) end end end
  end
  add(i);add(i:GetOverflowContainer());return count
 end
 -- Capacity must cover the whole transfer without relying on a ground drop.
 local function room(c,e)
  if not c or not c.GetNumSlots or not c.GetItemInSlot or not c.CanTakeItemInSlot then return 0 end
  local st=e.replica and e.replica.stackable
  local max=st and (st.OriginalMaxSize and st:OriginalMaxSize() or st.MaxSize and st:MaxSize()) or 1
  local n=0
  for k=1,c:GetNumSlots() do
   if c:CanTakeItemInSlot(e,k) then
    local old=c:GetItemInSlot(k)
    if not old then n=n+max
    elseif old.prefab==e.prefab and old.skinname==e.skinname and st and old.replica and old.replica.stackable then
     local sz=old.replica.stackable
     n=n+math.max(0,(sz.MaxSize and sz:MaxSize() or max)-stack(old))
    end
   end
  end
  return n
 end
 local function safeReturn(i,q,active)
  -- A pack/bag cursor was taken from a real slot. The original slot may
  -- have been filled during a manual interruption; do not guess capacity.
  local bag=i:GetOverflowContainer()
  if room(i,active)+room(bag,active)>=stack(active) then i:ReturnActiveItem();return true end
  return false
 end
 local function stockin(c,n)
  local v=0
  if c then for _,e in pairs(c:GetItems() or {}) do if e and e:IsValid() and e.prefab==n then v=v+stack(e) end end end
  return v
 end
 local function fridgevalid(e)
  if not e or not e:IsValid() or not fridges[e.prefab] or e:HasTag("burnt") or e:HasTag("burning") or not e.replica or not e.replica.container then return false end
  local x,_,z=e.Transform:GetWorldPosition()
  return (x-S.ax)^2+(z-S.az)^2<=16^2
 end
 -- Gather a carryable stack from a KNOWN opened fridge before walking to
 -- another pot. Keep one transfer in flight; never infer arrival from a
 -- closed container or take a fridge stack onto the cursor.
 local function stagefrom(row,i,now,requested)
  local can=room(i,row.e)+room(i:GetOverflowContainer(),row.e);if can<=0 then return false end
  local count=stack(row.e);local st=row.e.replica and row.e.replica.stackable
  if st and st.OriginalMaxSize and count>st:OriginalMaxSize() then return false end
  local method=row.c.MoveItemFromAllOfSlot
  local usecount=false
  requested=math.max(1,requested or count)
  if row.c.MoveItemFromCountOfSlot then
   count=math.min(can,count,requested);method=row.c.MoveItemFromCountOfSlot;usecount=true
  elseif (count>requested or count>can) and row.c.MoveItemFromHalfOfSlot and math.floor(count/2)>0 and math.floor(count/2)<=can then
   count=math.floor(count/2);method=row.c.MoveItemFromHalfOfSlot
  elseif count>can then return false end
  if count<=0 or count>can or not method then return false end
  local q={kind="stage",c=row.c,fridge=row.fridge,n=row.e.prefab,count=count,from=stockin(row.c,row.e.prefab),before=total(i,row.e.prefab),deadline=now+8}
  arm("stagepending",q);if usecount then method(row.c,row.slot,p,count) else method(row.c,row.slot,p) end;return true
 end
 local function working()
  local n=0
  for _,j in ipairs(S.work or {}) do if j.phase=="cooking" or j.phase=="ready" then n=n+1 end end
  return n
 end
 local function progress(msg)
  local n=S.runCycle and working() or S.started;local count=S.runCycle and S.done or S.started;local a=count.."/"..S.target..(S.runCycle and " блюд" or " запущено")
  if S.lastprogress==a and S.lastmsg==msg and S.lastworking==n then return end;S.lastprogress=a;S.lastmsg=msg;S.lastworking=n
  quickmode:SetString("Очередь");mainstatus:SetString(a);status:SetString(msg);stage:SetString(S.runCycle and (n.."/"..#S.work.." каз. • "..msg) or msg)
  if S.progressbar then local a=math.max(1,218*count/math.max(1,S.target));S.progressbar:ScaleToSize(a,3);S.progressbar:SetPosition(-109+a/2,-55,0) end
 end
 stop=function(msg)
  cancelScene(false)
  holdAck(p,"kitchen",S.pending);holdAck(p,"kitchen",S.sourcepending);holdAck(p,"kitchen",S.stagepending)
  if S.pending or S.stagepending then S.restartAfter=GetTime()+1.5 end
  S.active=false;S.waiting=false;S.waitLast=nil;S.waitCandidate=nil;S.waitOpenSet=nil;S.waitRecovery=nil;S.manualMessageUntil=GetTime()+4;S.lastprogress=nil;S.lastmsg=nil;S.sourcepending=nil;S.pending=nil;S.stagepending=nil;S.job=nil;S.next=0;S.paused=nil;S.focus=nil
  quickmode:SetString("Рецепты");quicktext:SetString("Откр.");stage:SetString(msg or "Остановлено");S.progressbar:ScaleToSize(1,3);S.progressbar:SetPosition(-108,-55,0);mainstatus:SetString("Кухня");status:SetString(msg or "Остановлено")
 end
 local function actualOpenSet()
  local seen={};local i=inv()
  for e in pairs(i and i:GetOpenContainers() or {}) do
   local c=e and e.replica and e.replica.container
   if e and pots[e.prefab] and c and c:IsOpenedBy(p) then seen[e]=true end
  end
  return seen
 end
 local function suspendQueue(msg,oldpot,recovery)
  cancelScene(true)
  S.active=false;S.waiting=true;S.waitLast=oldpot;S.waitOpenSet=actualOpenSet();S.waitCandidate=nil;S.waitSince=GetTime();S.waitRecovery=recovery and true or nil
  if not recovery then S.pending=nil;S.stagepending=nil;S.sourcepending=nil;S.focus=nil;S.work={} end
  quickmode:SetString("Ожидание");quicktext:SetString("Стоп");mainstatus:SetString(S.started.."/"..S.target.." запущено")
  stage:SetString(msg or "Открой следующий казан вручную");local a=math.max(1,218*S.started/math.max(1,S.target));S.progressbar:ScaleToSize(a,3);S.progressbar:SetPosition(-109+a/2,-55,0);S.lastprogress=nil;S.lastmsg=nil;S.paused=nil
 end
 start=function()
  if S.active or S.waiting then return end
  if actionLocked(p,"kitchen") then say("Жду подтверждение действия");return end
  if S.restartAfter and GetTime()<S.restartAfter then say("Дождись завершения переноса");return end
  if p._mqpause then say("Сними общую паузу");return end
  if p._tkBlueprint and (p._tkBlueprint.active or p._tkBlueprint.pending) then say("Останови стройку");return end
  if warehousebusy(p) then say("Останови склад");return end
  if danger() then say("Сначала закончи бой");return end
  local farm=p._mq7;if farm and (farm.tilling or (farm.tillPending and GetTime()<=(farm.tillPending.deadline or 0)) or farm.farmoptions or farm.farmPending or (farm.farmmode or 0)>0) then say("Останови огород");return end
  local auto=p._mq178r
  if auto and auto.fishing and auto.fishing.active then say("Останови рыбалку");return end
  local pot=openedpot(S.pot);local x=S.selectedRecipe or S.found[S.selected]
  if not pot or not x or x.catalog or pot~=S.pot then say("Открой казан и выбери блюдо");return end
  -- The selected snapshot is safe to use before the optional search finishes.
  if not idle(p.components.playercontroller) then say("Освободи руки и остановись");return end
  if sourceBusy() then say("Жду обновления продуктов");return end
  local stock,hand=census(pot);local qty=contains(counts(x.list),counts(hand)) and capacity(stock,counts(x.list)) or 0
  if qty<S.qty then S.sig=nil;say("Запасы изменились");return end
  local r=outcome(pot.prefab,recipeorder(pot.prefab),x.list)
  if not r or r.n~=x.name then S.sig=nil;say("Рецепт изменился");return end
  local px,py,pz=p.Transform:GetWorldPosition()
  local list=S.cycle and nearby(pot,px,pz,math.min(S.qty,S.limit),x) or {pot}
  if #list==0 then say("Нет свободных казанов");return end
  local target=S.qty
  S.fridges={};S.fridgeattempt={};S.sourcepending=nil;S.stagepending=nil
  for e in pairs(inv():GetOpenContainers() or {}) do if fridges[e.prefab] and isopen(e) then S.fridges[e]=true end end
  S.work={};for _,e in ipairs(list) do S.work[#S.work+1]={e=e,phase="idle",loaded=e==pot and counts(hand) or {},used=false} end
  S.ax,S.az=px,pz;S.active=true;S.waiting=false;S.waitRecovery=nil;S.done=0;S.started=0;S.target=target;S.runCycle=S.cycle;S.recipe=x;S.need=counts(x.list);S.pending=nil;S.focus=nil;S.next=GetTime()+.2;S.job=nil;S.paused=nil
  S.focus=S.work[1];S.lastOpen=pot;close();quicktext:SetString("Стоп");progress("начинаю")
 end
 local function checkpending(now,i)
  local q=S.pending
  if not q then return false end
  local j=q.job;local e=j.e;local c=usable(e) and e.replica.container
  if not c then stop("Казан недоступен • проверь блюда");return true end
  local yes=false
  if q.kind=="cursor" then
   local active=i:GetActiveItem()
   if active and active~=q.item then stop("Курсор изменён • проверь продукты");return true end
   local ibusy=i.classified and i.classified.IsBusy and i.classified:IsBusy()
   if ibusy or (isopen(e) and c:IsBusy()) then if now>=q.deadline then stop("Перенос не подтверждён • проверь курсор") end;return true end
   if q.phase=="take" then
    if active==q.item then
     if not isopen(e) then
      if i.ReturnActiveItem and safeReturn(i,q,active) then q.phase="abort";q.deadline=now+8 else stop("Казан закрыт • убери продукты с курсора") end
     else
      if c:GetItemInSlot(q.slot) or not c:CanTakeItemInSlot(active,q.slot) then stop("Казан изменился • верни предмет");return true end
      c:PutOneOfActiveItemInSlot(q.slot);q.phase="put";q.deadline=now+8
     end
    elseif now>=q.deadline then stop("Курсор не подтверждён") end
   elseif q.phase=="put" then
    if isopen(e) then
     local cur=counts(potslots(e))
     if equal(cur,q.expected) then
      j.loaded=q.expected;S.fridgeattempt={}
      if active and i.ReturnActiveItem and safeReturn(i,q,active) then q.phase="return";q.deadline=now+8
      elseif not active then S.pending=nil;S.next=now+ACK_DELAY
      else stop("Верни остаток продуктов") end
      return true
     elseif not equal(cur,j.loaded) then stop("Содержимое казана изменилось");return true end
    end
    if now>=q.deadline then stop("Перенос не подтверждён • проверь казан") end
   elseif q.phase=="return" or q.phase=="abort" then
    if not active then
     if q.phase=="abort" then if not S.runCycle then suspendQueue("Продукты возвращены • открой казан",e,false) else stop("Казан закрыт • продукты возвращены") end
     else S.pending=nil;S.next=now+ACK_DELAY end
    elseif now>=q.deadline then stop("Верни остаток продуктов") end
   end
   return true
  end
  -- Manual input can cancel a walk to an unopened pot or ready dish.
  -- Replan only when the original effect demonstrably has not occurred.
  if q.interrupted and not p:HasTag("moving") and idle(p.components.playercontroller) then
   if q.kind=="open" and not isopen(e) then
    S.pending=nil;S.next=now+.35;progress("Продолжаю");return true
   elseif q.kind=="harvest" and e:HasTag("donecooking") and total(i,S.recipe.name)==q.before then
    S.pending=nil;S.next=now+.35;progress("Продолжаю");return true
   end
  end
  if q.kind=="move" then
   if not isopen(e) then
    if not S.runCycle then suspendQueue("Открой тот же казан • проверка",e,true);return true end
    -- Moving away closes containers. Reopen safely before interpreting slot data.
    -- Do not issue a second transfer while the previous acknowledgement is unknown.
    if not c:CanBeOpened() then stop("Казан занят • проверь продукты");return true end
    local pc=p.components.playercontroller
    if not idle(pc) then return true end
    if q.interrupted then q.interrupted=nil;q.reopening=nil end
    if not q.reopening then
     q.retries=(q.retries or 0)+1
     if q.retries>3 then stop("Открой казан • проверка переноса");return true end
     if scene(pc,e,ACTIONS.RUMMAGE) then
      q.reopening=true;q.deadline=now+math.max(12,math.min(30,8+math.sqrt(p:GetDistanceSqToInst(e))*1.2))
      progress("Открываю казан снова")
     else stop("Открой казан • проверка переноса") end
    elseif now>=q.deadline then stop("Открой казан • проверка переноса") end
    return true
   end
   if c:IsBusy() or (i.classified and i.classified.IsBusy and i.classified:IsBusy()) then
    if now>=q.deadline then stop("Перенос не подтверждён") end;return true
   end
   local cur=counts(potslots(e))
   yes=equal(cur,q.expected)
   if yes then j.loaded=q.expected;S.fridgeattempt={}
   elseif q.reopening and equal(cur,j.loaded) then
    -- A complete, reopened slot snapshot can safely confirm absence, but wait
    -- for the original transfer deadline before stopping instead of duplicating it.
    if now>=q.deadline then stop("Перенос не подтверждён • проверь продукты") end
    return true
   elseif not equal(cur,j.loaded) then stop("Содержимое казана изменилось");return true end
  elseif q.kind=="cook" then
   yes=e:HasTag("donecooking") or not c:CanBeOpened()
   if yes then
    j.phase="cooking";j.used=true;j.deadline=now+math.max(180,(S.recipe.r.cooktime or 1)*120)
    S.started=S.started+1;S.focus=nil
    if S.recipe and S.recipe.name and #S.recipe.list==4 then
     local list={};for i,n in ipairs(S.recipe.list)do list[i]=n end
     p._tkKitchenRecent={name=S.recipe.name,list=list}
    end
    if not S.runCycle then
     j.phase="done"
     if S.started>=S.target then S.pending=nil;stop("Запущено: "..S.started.." • сбор вручную");return true end
     S.pending=nil;suspendQueue("Открой следующий казан вручную",e,false);return true
    end
   end
  elseif q.kind=="harvest" then
   yes=not e:HasTag("donecooking") and total(i,S.recipe.name)>q.before
   if yes then
    S.done=S.done+1;j.phase="idle";j.loaded={};S.focus=nil
    if S.done>=S.target then S.pending=nil;stop("Готово: "..S.done.."/"..S.target);return true end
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
  if yes then S.sceneAction=nil;S.pending=nil;S.next=now+ACK_DELAY
  elseif now>=q.deadline then
   cancelScene(false)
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
  if p:HasTag("playerghost") then stop("Вне зоны кухни");return end
  if (x-S.ax)^2+(z-S.az)^2>20^2 then
   if not S.runCycle then
    local j=S.focus or (S.pending and S.pending.job)
    suspendQueue("Открой казан вручную",j and j.e,S.pending~=nil or S.stagepending~=nil);return
   end
   stop("Вне зоны кухни");return
  end
  local manual=manualbusy(p)
  local cursor=i:GetActiveItem();local owned=S.pending and S.pending.kind=="cursor" and cursor==S.pending.item
  if not manual and cursor and S.pending and S.pending.kind=="cursor" and not owned then stop("Курсор изменён • проверь продукты");return end
  local held=(cursor and not owned) or i:IsHeavyLifting();local build=p._tkBlueprint and (p._tkBlueprint.active or p._tkBlueprint.pending)
  local other=externalContainer(i)
  local locked=actionLocked(p,"kitchen")
  if locked or p._mqpause or not hud() or danger() or manual or held or build or warehousebusy(p) or other then
   if not S.paused then S.paused=now end
   cancelScene(true)
   if locked or manual or held or other or not hud() or danger() or p._mqpause or build or warehousebusy(p) then
    if S.pending then S.pending.interrupted=true end
    if S.sourcepending then S.sourcepending.interrupted=true end
   end
   progress((manual or held) and "РУЧНОЕ • пауза" or locked and "Жду подтверждение" or other and "Другой контейнер" or build and "Стройка" or warehousebusy(p) and "Склад" or p._mqpause and "пауза" or "жду");return
  elseif S.paused then
   local dt=now-S.paused;S.paused=nil
   if S.pending then S.pending.deadline=S.pending.deadline+dt end
   if S.sourcepending then S.sourcepending.deadline=S.sourcepending.deadline+dt end
   if S.stagepending then S.stagepending.deadline=S.stagepending.deadline+dt end
   for _,j in ipairs(S.work) do if j.deadline then j.deadline=j.deadline+dt end end
  end
  if now<S.next then return end
  if S.stagepending then
   local q=S.stagepending
   if fridgevalid(q.fridge) and isopen(q.fridge) and not q.c:IsBusy() and not (i.classified and i.classified.IsBusy and i.classified:IsBusy()) then
    local gained=total(i,q.n)-q.before;local lost=q.from-stockin(q.c,q.n)
    if gained>0 and gained==lost and gained<=q.count then S.stagepending=nil;S.fridgeattempt={};S.next=now+ACK_DELAY;return end
   end
   if not S.runCycle and not isopen(q.fridge) then suspendQueue("Открой холодильник и казан для проверки",S.focus and S.focus.e,true);return end
   if fridgevalid(q.fridge) and not isopen(q.fridge) and not q.reopened and now<q.deadline and idle(p.components.playercontroller) and p:GetDistanceSqToInst(q.fridge)<=36 then
    q.reopened=true
    if scene(p.components.playercontroller,q.fridge,ACTIONS.RUMMAGE) then q.deadline=now+12;progress("Проверяю холодильник");return end
   end
   if now>=q.deadline then stop("Перенос из холодильника не подтверждён • проверь сумку") end
   return
  end
  if S.sourcepending then
   local q=S.sourcepending
   if q.interrupted and not isopen(q.e) and idle(p.components.playercontroller) then
    S.fridgeattempt[q.e]=nil;S.sourcepending=nil;S.next=now+.35;progress("Продолжаю");return
   end
   if isopen(q.e) then S.sceneAction=nil;S.sourcepending=nil;S.next=now+ACK_DELAY
   elseif now>=q.deadline then cancelScene(false);S.sourcepending=nil;progress("Открой холодильник вручную")
   end
   return
  end
  if checkpending(now,i) then return end
  if not S.runCycle and S.focus and not isopen(S.focus.e) then suspendQueue("Открой казан вручную",S.focus.e,false);return end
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
   if S.started<S.target then j=choose("idle",true) end
   if S.runCycle and not j then j=choose("ready",false) end
   if S.runCycle and not j and S.started<S.target then j=choose("idle",false) end
  end
  if not j then
   if not S.runCycle then stop("Запущено: "..S.started.." • доступные казаны заняты");return end
   if working()>0 then progress("готовятся") else stop("Готово: "..S.done.."/"..S.target.." • нет свободных казанов") end
   return
  end
  local rows,stock,ownedStock
  if S.started<S.target and j.phase~="ready" then
   rows,stock,ownedStock=sources(true)
   for _,row in ipairs(rows) do
    if row.kind=="fridge" and fridgevalid(row.fridge) and not row.c:IsBusy() then
     S.fridges[row.fridge]=true
     local n=row.e.prefab
     local deficit=(S.need[n] or 0)*(S.runCycle and math.max(1,S.target-S.started) or 1)-(j.loaded[n] or 0)-(ownedStock[n] or 0)
     -- Direct single/split/count transfers are already safe when both
     -- containers are open; avoid unnecessarily occupying pack slots.
     local sc=stack(row.e)
     local direct=isopen(j.e) and (row.c.MoveItemFromCountOfSlot or (sc==1 and row.c.MoveItemFromAllOfSlot) or ((sc==2 or sc==3) and row.c.MoveItemFromHalfOfSlot))
     if deficit>0 and not direct then
      if stagefrom(row,i,now,deficit) then progress("Набираю продукты");return end
      if not isopen(j.e) then progress("Освободи место в сумке для продуктов");return end
     end
    end
   end
  end
  local e=j.e;local c=e.replica.container
  if j.phase=="ready" and S.runCycle then
   if i:IsFull() then
    local bag=i:GetOverflowContainer()
    local hasroom=bag and bag.IsFull and not bag:IsFull() or false
    local function existing(c)
     if c then for _,item in pairs(c:GetItems() or {}) do
      local st=item.replica and item.replica.stackable
      if item.prefab==S.recipe.name and st and st.MaxSize and stack(item)<st:MaxSize() then hasroom=true;break end
     end end
    end
    existing(i);existing(i:GetOverflowContainer())
    if not hasroom then progress("освободи сумку");return end
   end
   local before=total(i,S.recipe.name)
   arm("pending",{job=j,kind="harvest",before=before,deadline=approachdeadline(e,now)})
   if scene(pc,e,ACTIONS.HARVEST) then progress("сбор")
   else S.pending=nil;stop("Не удалось собрать блюдо") end;return
  end
  if S.started>=S.target then return end
  S.focus=j
  if not isopen(e) then
   if not S.runCycle then suspendQueue("Открой казан вручную",e,false);return end
   if not c:CanBeOpened() or e:HasTag("donecooking") then
    if next(j.loaded) then stop("Казан занят • проверь продукты") else j.phase="skip";S.focus=nil end;return
   end
   arm("pending",{job=j,kind="open",deadline=approachdeadline(e,now)})
   if scene(pc,e,ACTIONS.RUMMAGE) then progress("иду к казану")
   else S.pending=nil;if next(j.loaded) then stop("Открой казан вручную") else j.phase="skip";S.focus=nil end end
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
   arm("pending",{job=j,kind="cook",deadline=now+10});b.fn(e,p);progress("запуск");return
  end
  if not rows then rows,stock=sources(true) end;local want
  for _,n in ipairs(S.recipe.list) do if (actual[n] or 0)<S.need[n] then want=n;break end end
  if not want then stop("Ошибка состава");return end
  for n,count in pairs(S.need) do if ((stock[n] and stock[n].count) or 0)<count-(actual[n] or 0) then
   if not S.runCycle then progress("Нужно: "..name(n).." • открой холодильник");return end
   local ex,ey,ez=e.Transform:GetWorldPosition()
   for fridge in pairs(S.fridges or {}) do
    if fridgevalid(fridge) and not isopen(fridge) and not S.fridgeattempt[fridge] then
     local fx,fy,fz=fridge.Transform:GetWorldPosition()
     if (fx-ex)^2+(fz-ez)^2<=32^2 then
      S.fridgeattempt[fridge]=true
      arm("sourcepending",{e=fridge,deadline=approachdeadline(fridge,now)})
      if scene(pc,fridge,ACTIONS.RUMMAGE) then progress("Открываю холодильник");return else S.sourcepending=nil end
     end
    end
   end
   progress("Нужно: "..name(n).." • открой холодильник");return
  end end
  local best
  for _,r in ipairs(rows) do if r.e.prefab==want and (not r.c.IsBusy or not r.c:IsBusy()) and (not best or (best.kind=="fridge" and r.kind~="fridge") or ((best.kind=="fridge")== (r.kind=="fridge") and r.f<best.f)) then best=r end end
  if not best then progress("жду продукты");return end
  local slot
  for k=1,4 do if not c:GetItemInSlot(k) and c:CanTakeItemInSlot(best.e,k) then slot=k;break end end
  if not slot then stop("Нет подходящей ячейки казана");return end
  local expected={};for n,v in pairs(actual) do expected[n]=v end;expected[want]=(expected[want] or 0)+1
  local q={job=j,kind="move",expected=expected,deadline=now+8}
  local count=stack(best.e)
  arm("pending",q)
  if best.c.MoveItemFromCountOfSlot then best.c:MoveItemFromCountOfSlot(best.slot,e,1)
  elseif count==1 and best.c.MoveItemFromAllOfSlot then best.c:MoveItemFromAllOfSlot(best.slot,e)
  elseif (count==2 or count==3) and best.c.MoveItemFromHalfOfSlot then best.c:MoveItemFromHalfOfSlot(best.slot,e)
  elseif best.kind~="fridge" and best.c.TakeActiveItemFromAllOfSlot and c.PutOneOfActiveItemInSlot and i.ReturnActiveItem and not i:GetActiveItem() then
   q.kind="cursor";q.phase="take";q.item=best.e;q.slot=slot
   best.c:TakeActiveItemFromAllOfSlot(best.slot)
  else S.pending=nil;stop(best.kind=="fridge" and "Освободи место в сумке для продуктов" or "Перенос недоступен для этой версии");return end
  progress("загрузка "..(#list+1).."/4")
 end
 local function resumeQueue(current,now)
  if not S.waiting then return false end
  local prev=S.waitOpenSet or {};local native=actualOpenSet();S.waitOpenSet=native
  if S.waitCandidate and not native[S.waitCandidate] then S.waitCandidate=nil end
  if not hud() then return false end
  -- Another pot that was ALREADY open when this batch finished is not a
  -- new manual open event. Only an observed false->true membership edge
  -- creates the candidate; busy/ready/harvest status cannot create an edge.
  for e in pairs(native) do if not prev[e] and (e==current or not S.waitCandidate) then S.waitCandidate=e end end
  if not S.waitCandidate or not eligibleOpened(S.waitCandidate) then return false end
  current=S.waitCandidate
  if S.waitRecovery and current~=S.waitLast then stage:SetString("Открой прежний казан • проверка переноса");return false end
  if S.waitRecovery and S.stagepending and not isopen(S.stagepending.fridge) then stage:SetString("Открой прежний холодильник");return false end
  local farm=p._mq7;local other=p._mq178r
  if actionLocked(p,"kitchen") or p._mqpause or manualbusy(p) or danger() or warehousebusy(p) or not hud() or not idle(p.components.playercontroller)
   or (p._tkBlueprint and (p._tkBlueprint.active or p._tkBlueprint.pending))
   or (farm and (farm.tilling or (farm.tillPending and GetTime()<=(farm.tillPending.deadline or 0)) or farm.farmoptions or farm.farmPending or (farm.farmmode or 0)>0))
   or (other and other.fishing and other.fishing.active) then return false end
  local hit=outcome(current.prefab,recipeorder(current.prefab),S.recipe.list)
  if not hit or hit.n~=S.recipe.name then stage:SetString("Другой тип казана • открой подходящий");return false end
  if not S.waitRecovery then
   local stock,hand=census(current)
   if not contains(S.need,counts(hand)) then stage:SetString("Казан содержит другие ингредиенты");return false end
   if capacity(stock,S.need)<1 then stage:SetString("Нужны продукты • открой холодильник");return false end
   S.work={{e=current,phase="idle",loaded=counts(hand),used=false}};S.focus=S.work[1]
   S.pending=nil;S.stagepending=nil;S.sourcepending=nil
  else
   local dt=math.max(0,now-(S.waitSince or now))
   for _,q in pairs({S.pending,S.stagepending,S.sourcepending}) do if q and q.deadline then q.deadline=q.deadline+dt end end
  end
  S.fridges=S.fridges or {};for e in pairs(inv():GetOpenContainers() or {}) do if fridges[e.prefab] and isopen(e) then S.fridges[e]=true end end
  S.fridgeattempt={};local x,y,z=p.Transform:GetWorldPosition()
  S.ax,S.az=x,z;S.active=true;S.waiting=false;S.waitRecovery=nil;S.waitCandidate=nil;S.waitOpenSet=nil;S.next=now+.2
  progress("Продолжаю • казан открыт вручную");return true
 end
 local nextrefresh=0;local nextstock=0;local laststocksig;local laststock;local nextidle=0
 local function tick()
  if not current() or not valid(w) then retire();return end
  local now=GetTime();if not S.active and not (S.options and S.job) then if now+.001<nextidle then return end;nextidle=now+.12 end
  local i=inv();if not i then return end
  if S.options and not hud() then close() end
  local inHud=hud();local current=inHud and (not S.active or S.waiting or S.options) and openedpot(S.options and S.pot or nil) or nil
  if S.options and S.pot and isopen(S.pot) and S.pot.replica.container:IsBusy() then current=nil end
  local near=inHud and (S.active or nearbyCooker(now,current)) or nil
  quickVisible(not S.options and not not near)
  if S.waiting then resumeQueue(current,now) end
  if not S.active and not S.waiting and not S.options then
   S.pendingAuto=nil;S.lastOpen=current
   if near and now>=(S.manualMessageUntil or 0) and now>=(S.quickPreviewAt or 0) then
    S.quickPreviewAt=now+.5
    mainstatus:SetString("Кухня")
    local label=current and "Открыть книгу" or "Казан рядом"
    if current and S.autoOpen then
     local hand=potslots(current)
     if #hand==4 then local prediction=forecast(current.prefab,hand);label=prediction and #prediction==1 and name(prediction[1]) or prediction and "Случайный выход" or "Выход неизвестен"
     else label="Казан: "..#hand.."/4" end
    end
    stage:SetString(label)
   end
  end
  if S.options then
   -- Keep the manually opened book out of the way if a native container
   -- moves or a smaller viewport no longer leaves a safe side.
   if not bookLayout() then close();stage:SetString("Нужно место рядом с казаном");S.manualMessageUntil=now+4;return end
  end
  if S.options and not S.active then
   if S.catalog then
    if S.catalogScope=="inventory" and now>=nextrefresh then
     nextrefresh=now+.65;S.catalogfound=catalogue(S.catalogScope)
     if S.selected then
      S.selectedRecipe=S.catalogfound[S.selected]
      if not S.selectedRecipe then S.selected=nil;status:SetString("") end
     end
     refresh()
    end
    return
   end
   local pot=current
   if S.pot and S.pot~=pot and not isopen(S.pot) then
    S.potMissingSince=S.potMissingSince or now
    if now-S.potMissingSince<.36 then return end
   end
   if not pot then
    if S.pot then
     local e=S.pot;local c=e.replica and e.replica.container
     if c and isopen(e) and c:IsBusy() then S.potMissingSince=nil;return end
     if not isopen(e) then
      -- A native open-list entry may be dropped for one network tick
      -- when a fridge is opened/closed; don't discard a valid selection.
      S.potMissingSince=S.potMissingSince or now
      if now-S.potMissingSince<.36 then return end
      S.pot=nil;S.sig=nil;S.job=nil;S.found={};S.listRank=nil;S.selected=nil;S.selectedRecipe=nil;close();return
     end
    end
    S.sig=nil;S.found={};S.selected=nil;S.selectedRecipe=nil;S.job=nil;info:SetString(S.pot and "Казан занят" or "Открой казан");refresh();return
   end
   S.potMissingSince=nil
   if sourceBusy() then nextstock=0;return end
   local stock,sig
   if now>=nextstock or not S.sig or not laststocksig or pot~=S.pot then
    local hand;stock,hand=census(pot);S.hand=hand;S.stock=stock;sig=signature(pot,stock,hand);laststock=stock;laststocksig=sig;nextstock=now+.35
   else stock=laststock;sig=laststocksig end
   if sig~=S.sig then
    local samepot=S.pot==pot
    local prev=S.selectedRecipe
    S.pot=pot;S.sig=sig;S.found={}
    if samepot and prev and contains(counts(prev.list),counts(S.hand or {})) and capacity(stock,counts(prev.list))>0 then
     prev.qty=capacity(stock,counts(prev.list));S.found[prev.name]=prev
    else S.selected=nil;S.selectedRecipe=nil;S.page=1 end
    local pf=pot.prefab;local found=S.found;local hand=S.hand or {};local mode=S.maxmode
    -- Revalidate the remembered result against this exact cooker, inventory
    -- and existing four slots. Merely opening the book never starts cooking.
    local recent=p._tkKitchenRecent
    if recent and not found[recent.name] and type(recent.list)=="table" and #recent.list==4 then
     local need=counts(recent.list);local qty=contains(need,counts(hand)) and capacity(stock,need) or 0
     if qty>0 then local hit=outcome(pf,recipeorder(pf),recent.list)
      if hit and hit.n==recent.name then local cost=0;local list={};for j,n in ipairs(recent.list)do list[j]=n;cost=cost+(stock[n].cost or 0) end
       found[hit.n]={name=hit.n,r=hit.r,list=list,qty=qty,cost=cost}
      end
     end
    end
    S.job=coroutine.create(function() return plan(pf,stock,found,hand,mode) end);S.limited=false
   end
   if S.job then
    local ok,x=coroutine.resume(S.job)
    if not ok then S.job=nil;say("Ошибка расчёта");return end
    if coroutine.status(S.job)=="dead" then S.job=nil;S.limited=x end
   end
   local n=0;for _ in pairs(S.found) do n=n+1 end
   local hand=S.hand or {};local prediction
   if #hand==4 then local key=pot.prefab..":"..table.concat(hand,",")
    if S.forecastKey~=key then S.forecastKey=key;S.forecastValue=forecast(pot.prefab,hand) end;prediction=S.forecastValue
   else S.forecastKey=nil;S.forecastValue=nil end
   if #hand==4 then
    if prediction and #prediction==1 then info:SetString("Выход: "..name(prediction[1]))
    elseif prediction then local a={};for j=1,math.min(2,#prediction) do a[#a+1]=name(prediction[j]) end;info:SetString("Возможны: "..table.concat(a," / ")..(#prediction>2 and " +"..(#prediction-2) or ""))
    else info:SetString("Выход неизвестен") end
   else info:SetString((S.job and "Поиск: " or "Доступно: ")..n.." • казан "..#hand.."/4"..(S.limited and " • частично" or "")) end
   if now>=nextrefresh then nextrefresh=now+.5;refresh() end;return
  end
  if S.active then batchtick(now,i) end
 end
 TheSim:GetPersistentString("mw_bp_pos",function(ok,data)
  if ok and data and current() and valid(w) then for l in data:gmatch("[^\n]+") do local n,x,y=l:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$");if n=="_mq4kitchen" then if tonumber(x) and tonumber(y) then w:SetPosition(tonumber(x),tonumber(y),0) end;break end end end
 end)
 TheSim:GetPersistentString("mw_bp_mult",function(ok,data)
  if ok and data and current() and valid(w) then for l in data:gmatch("[^\n]+") do local n,v=l:match("^([^=]+)=([%d%.]+)$");if n=="_mq4kitchen" and tonumber(v) then local m=math.max(.5,math.min(2.5,tonumber(v)));w.MW_mult=m;w:SetScale(m,m,m);break end end end
 end)
 TheSim:GetPersistentString("tk_kitchen_maxmode",function(ok,data)
  if ok and current() and not S.maxmodeChanged then S.maxmode=data=="1";prefui() end
 end)
 TheSim:GetPersistentString("tk453_kitchen_prediction",function(ok,data)
  if ok and current() and not S.predictionChanged then S.autoOpen=data=="1";prefui() end
 end)
 TheSim:GetPersistentString("tk_kitchen_favourites",function(ok,data)
  if not current() then return end
  if ok and type(data)=="string" then for n in data:gmatch("[^,]+")do if n:match("^[%w_]+$") and not S.favTouched[n] then S.favourites[n]=true end end end
  S.favLoaded=true;if next(S.favTouched) then saveFavourites() end;S.listRank=nil;if S.options then refresh() end
 end)
 prefui();quicktext:SetString("Откр.")
 S.task=p:DoPeriodicTask(ACTIVE_TICK,function()
  local ok,e=pcall(tick)
  if not ok then if current() then holdAck(p,"kitchen",S.pending);holdAck(p,"kitchen",S.sourcepending);holdAck(p,"kitchen",S.stagepending);pcall(stop,"Ошибка: включи кухню заново");pcall(close) end;retire();local report=rawget(_G,"TK_REPORT");if report then report("kitchen",e) else Networking_SystemMessage("Кухня: "..tostring(e)) end end
 end,0)
end
