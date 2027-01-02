-- DST Toolkit 4.7.4 / carved warehouse terminal: resumable work and exact acknowledgements
local function actionLocked(p,owner)
 local f=rawget(_G,"TK_ACTION_LOCKED");return type(f)=="function" and f(p,owner) or false
end
local function holdAck(p,owner,q,done)
 local f=rawget(_G,"TK_HOLD_ACK");if type(f)=="function" then f(p,owner,q,done) end
end
-- Smart Warehouse. Native local inventory operations only.
-- Guests read open containers; hosts can read authoritative containers directly.
local STORAGE={treasurechest=true,dragonflychest=true,icebox=true,saltbox=true}
local SPECIAL={icebox=true,saltbox=true}
local KNOWN={}
local function group(cat,names) for n in names:gmatch("%S+") do KNOWN[n]=cat end end
group("gems","redgem bluegem purplegem greengem orangegem yellowgem opalpreciousgem")
group("gold","goldnugget")
group("stone","rocks flint nitre marble cutstone lunarplant_husk moonglass moonrocknugget moonrockcrater")
group("wood","log boards driftwood_log livinglog charcoal twigs cutgrass rope cutreeds papyrus pinecone acorn twiggy_nut rock_avocado_fruit_sprout")
group("parts","gears transistor electricaldoodad gears_damaged silk spidergland houndstooth stinger pigskin manrabbit_tail nightmarefuel frazzled_foam purebrilliance voidcloth dreadstone fossil_piece thulecite thulecite_pieces slurtle_shellpieces tentaclespots walrus_tusk beefalowool beardhair phlegm glommerfuel waxpaper beeswax honeycomb moonbutterflywings mosquito_sack boneshard")
group("farm","seeds poop guano fertilizer compost compostwrap spoiled_food growth_formula growth_formula_oversized fruitflyfruit")
group("rare","deerclops_eyeball dragon_scales bearger_fur goose_feather minotaurhorn shroom_skin royal_jelly shadowheart atrium_key malbatross_feather cookiecutter_shell")
group("food","meat smallmeat monstermeat fish fishmeat fishmeat_small berries berries_juicy carrot potato tomato pumpkin corn honey ice bird_egg tallbirdegg butter dragonfruit")
group("fuel","lightbulb fireflies slurtleslime")
local RESERVE={log=5,twigs=5,cutgrass=5,flint=4,rocks=4}
local function isvalid(e) return e and (not e.IsValid or e:IsValid()) end
local function tag(e,t) return e and e.HasTag and e:HasTag(t) end
local function stack(e)
 local s=e and e.replica and e.replica.stackable
 return s and s:StackSize() or 1
end
local function category(e,recipes)
 local n=type(e)=="string" and e or e.prefab
 if KNOWN[n] then return KNOWN[n] end
 if n:find("_seed$") or n:find("_seeds$") then return "farm" end
 if type(e)~="string" then
  if e.replica and e.replica.equippable then return "personal" end
  if tag(e,"edible") or tag(e,"preparedfood") or tag(e,"food") then return "food" end
 end
 return recipes[n] and "parts" or "unknown"
end
local function craftparts()
 local r={}
 for _,recipe in pairs(rawget(_G,"AllRecipes") or {}) do
  for _,i in pairs(recipe.ingredients or {}) do
   if i.type and type(i.type)=="string" then r[i.type]=true end
  end
 end
 return r
end
local function items(c)
 local out={}
 if c then for slot,e in pairs(c:GetItems() or {}) do if type(slot)=="number" and isvalid(e) and e.prefab then out[#out+1]={c=c,slot=slot,e=e,n=e.prefab,count=stack(e)} end end end
 table.sort(out,function(a,b) return a.slot<b.slot end)
 return out
end
local function totals(c,n)
 -- ACK checks only a prefab total. Do not construct and sort inventory
 -- row tables just to add matching stack sizes.
 local total=0
 if c then for slot,e in pairs(c:GetItems() or {}) do
  if type(slot)=="number" and isvalid(e) and e.prefab==n then total=total+stack(e) end
 end end
 return total
end
local function busy(c)
 return c and ((c.IsBusy and c:IsBusy()) or (c.classified and c.classified.IsBusy and c.classified:IsBusy()))
end
local function locked(e)
 local i=e.replica and e.replica.inventoryitem
 return not i or (i.IsLockedInSlot and i:IsLockedInSlot()) or tag(e,"irreplaceable") or tag(e,"cursed")
end
local function capacity(c,e,need)
 if not c or busy(c) or (c.IsReadOnlyContainer and c:IsReadOnlyContainer()) then return 0 end
 if not c:CanTakeItemInSlot(e) then return 0 end
 local room=0;local s=e.replica and e.replica.stackable
 local size=s and ((s.OriginalMaxSize and s:OriginalMaxSize()) or s:MaxSize()) or 1
 local allow=not c.AcceptsStacks or c:AcceptsStacks()
 if not allow and (need or stack(e))>1 then return 0 end
 for k=1,c:GetNumSlots() do
  local old=c:GetItemInSlot(k)
  if c:CanTakeItemInSlot(e,k) then
   if not old then room=room+(allow and size or 1)
   elseif s and allow and old.prefab==e.prefab and old.skinname==e.skinname and old.replica and old.replica.stackable then
    room=room+math.max(0,old.replica.stackable:MaxSize()-stack(old))
   end
  end
  if need and room>=need then return room end
 end
 return room
end
local function packcapacity(i,e,need)
 local room=capacity(i,e,need)
 if need and room>=need then return room end
 local bag=i.GetOverflowContainer and i:GetOverflowContainer()
 return room+capacity(bag,e,need and need-room)
end
local function refresh(rec,c,recipes)
 rec.counts={};rec.cats={};rec.slots={};rec.free=c:GetNumSlots();rec.capacity=rec.free
 for _,r in ipairs(items(c)) do
  local cat=category(r.e,recipes)
  rec.counts[r.n]=(rec.counts[r.n] or 0)+r.count
  rec.cats[cat]=(rec.cats[cat] or 0)+1
  rec.slots[r.slot]={n=r.n,num=r.count,cat=cat,max=r.e.replica.stackable and r.e.replica.stackable:MaxSize() or 1,skin=r.e.skinname,locked=locked(r.e)}
  -- Preserve the actual inventory image/skin from this opened container.
  local ii=r.e.replica.inventoryitem
  if ii and ii.GetAtlas and ii.GetImage then
   local ok,a,t=pcall(function()return ii:GetAtlas(),ii:GetImage()end)
   if ok and type(a)=="string" and type(t)=="string" then rec.slots[r.slot].atlas=a;rec.slots[r.slot].image=t end
  end
  rec.free=rec.free-1
 end
 rec.seen=true;rec.updated=GetTime()
end
-- Read-only catalogue, inspired by Chest Memory and Ground Chest. Counts
-- come only from snapshots of containers opened by this player.
local function fold(s)
 local ru="АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ";local lo="абвгдеёжзийклмнопрстуфхцчшщъыьэюя"
 local map={};for i=1,#ru,2 do map[ru:sub(i,i+1)]=lo:sub(i,i+1) end
 return (tostring(s or ""):lower():gsub("[\192-\223][\128-\191]",function(c)return map[c] or c end))
end
local function matches(n,name,query)
 local q=fold(query);return q=="" or fold(n):find(q,1,true)~=nil or fold(name):find(q,1,true)~=nil
end
local function catalogue(records,recipes,filter,dist,query)
 local by={}
 local function groupname(cat)
  if cat=="food" then return 2 end
  if cat=="personal" or cat=="unknown" then return 4 end
  if cat=="farm" then return 3 end
  return 1
 end
 for _,rec in ipairs(records or {}) do
  if rec.seen and rec.e and isvalid(rec.e) then
   local cats={}
   for _,slot in pairs(rec.slots or {}) do cats[slot.n]=slot.cat end
   for n,count in pairs(rec.counts or {}) do
    if type(count)=="number" and count>0 then
     local cat=cats[n] or category(n,recipes)
     if not filter or filter==0 or groupname(cat)==filter then
      local item=by[n] or {n=n,count=0,chests=0,dist=math.huge};by[n]=item
      item.count=item.count+count;item.chests=item.chests+1
      local d=dist(rec.e)
      if d<item.dist then
       item.dist=d;item.rec=rec;item.last=rec.updated
       for _,slot in pairs(rec.slots or {}) do if slot.n==n then item.atlas=slot.atlas;item.image=slot.image;break end end
      end
     end
    end
   end
  end
 end
 local rows={}
 local names=rawget(_G,"STRINGS");names=names and names.NAMES or {}
 for n,item in pairs(by) do item.name=names[n:upper()] or n;if matches(n,item.name,query) then rows[#rows+1]=item end end
 table.sort(rows,function(a,b) if a.name==b.name then return a.n<b.n end;return a.name<b.name end)
 return rows
end
local function estroom(rec,n,count,max,skin,exactSkin)
 local v=(rec.free or 0)*(max or 1)
 for _,s in pairs(rec.slots or {}) do
  if s.n==n and (not exactSkin or s.skin==skin) then v=v+math.max(0,s.max-s.num) end
 end
 return v>=(count or 1)
end
local function score(rec,n,cat,count,max,skin)
 if not rec.seen or not estroom(rec,n,count,max,skin,true) then return -1 end
 if SPECIAL[rec.prefab] and cat~="food" then return -1 end
 if (rec.counts[n] or 0)>0 then return 10000+(rec.counts[n] or 0) end
 local all=0;for _,v in pairs(rec.cats) do all=all+v end
 local same=rec.cats[cat] or 0
 if same>0 and same*2>=all then return 1000+same*10 end
 if (cat=="gold" and rec.cats.gems or cat=="gems" and rec.cats.gold) and all<=3 then return 10 end
 if all==0 then return 500 end
 return -1
end
-- Count actual needed slots after compatible stacks are merged. A pile of
-- six tiny red-gem stacks is not six full slots. Keep unknown/personal/locked
-- slots reserved and assign a deterministic home per prefab, allowing overflow
-- or shared material chests only when an exclusive home cannot fit.
local function homes(records)
 local volume,options,cats,names,fixed={},{},{},{},{}
 for _,r in ipairs(records) do
  local presentCats={};fixed[r]=0
  for _,slot in pairs(r.slots or {})do
   local cat=slot.cat
   if slot.locked or cat=="unknown" or cat=="personal" then fixed[r]=fixed[r]+1
   elseif cat and slot.n then
    names[cat]=names[cat] or {};local v=names[cat][slot.n]
    if not v then v={skins={},locations={},name=slot.n};names[cat][slot.n]=v end
    local key=slot.skin or "";local a=v.skins[key] or {count=0,max=1}
    a.count=a.count+slot.num;a.max=math.max(a.max,slot.max or 1);v.skins[key]=a
    v.locations[r]=(v.locations[r] or 0)+slot.num;presentCats[cat]=true
   end
  end
  for cat in pairs(presentCats)do options[cat]=(options[cat] or 0)+1 end
 end
 for cat,by in pairs(names)do
  local n=0
  for _,v in pairs(by)do
   v.need=0;for _,a in pairs(v.skins)do v.need=v.need+math.ceil(a.count/math.max(1,a.max))end
   n=n+v.need
  end
  volume[cat]=n;cats[#cats+1]=cat
 end
 table.sort(cats,function(a,b) if options[a]~=options[b] then return options[a]<options[b] end;if volume[a]==volume[b] then return a<b end;return volume[a]>volume[b] end)
 local used,home,budget,byName={},{},{},{}
 for _,r in ipairs(records)do
  local total=r.capacity or r.free or 0
  if not r.capacity then for _,n in pairs(r.cats or {})do total=total+n end end
  budget[r]=math.max(0,total-(fixed[r] or 0))
 end
 for _,cat in ipairs(cats)do
  local best,s
  for _,r in ipairs(records)do if not used[r] and budget[r]>0 and (not SPECIAL[r.prefab] or cat=="food") then
   local same=r.cats[cat] or 0;local room=math.min(budget[r],same+(r.free or 0))
   local n=same*100+math.min(room,volume[cat])*1000+((r.free or 0)*3)
   if room>=volume[cat] then n=n+100000 end
   if cat=="food" and SPECIAL[r.prefab] then n=n+50000 end
   if not s or n>s or n==s and r.id<best.id then best,s=r,n end
  end end
  if best then used[best]=cat;home[cat]=best end
 end
 if not home.gold then home.gold=home.gems end;if not home.gems then home.gems=home.gold end
 local unassigned=0
 for _,cat in ipairs(cats)do
  local order={};for _,v in pairs(names[cat])do order[#order+1]=v end
  table.sort(order,function(a,b)if a.need==b.need then return a.name<b.name end;return a.need>b.need end)
  for _,v in ipairs(order)do
   local primary=home[cat];local best,score
   if primary and budget[primary]>=v.need then best=primary
   else
    for _,r in ipairs(records)do
     if budget[r]>=v.need and (not SPECIAL[r.prefab] or cat=="food") then
      local same=r.cats[cat] or 0;local own=v.locations[r] or 0
      local n=own*100+same*50+(used[r]==cat and 2000 or not used[r] and 1000 or 0)
      if (cat=="gold" and used[r]=="gems") or (cat=="gems" and used[r]=="gold") then n=n+700 end
      if cat=="food" and r.prefab=="icebox" then n=n+10000 end
      if not score or n>score or n==score and r.id<best.id then best,score=r,n end
     end
    end
   end
   if best then
    byName[v.name]=best;budget[best]=budget[best]-v.need;used[best]=used[best] or cat
   else
    -- No single chest holds this prefab: a primary can still consolidate
    -- safely while native capacity checks prevent overfilling.
    if primary then byName[v.name]=primary end
    local locations=0;for _ in pairs(v.locations)do locations=locations+1 end
    if locations>1 or not primary then unassigned=unassigned+1 end
   end
  end
 end
 return home,byName,unassigned
end
local function ispersonal(r,recipes)
 local cat=category(r.e,recipes)
 if cat=="personal" or cat=="unknown" or cat=="food" or locked(r.e) then return true end
 if r.e.replica.equippable or tag(r.e,"healer") or tag(r.e,"light") then return true end
 return false
end
local function defaultbutton(parent,B,w,h)
 local f=rawget(_G,"TK_MAKE_BUTTON");if f then local b=f(parent,w,h,"row");local fix=rawget(_G,"TK_FIX_BUTTON");if fix then fix(b,w,h) end;return b end
 local b=parent:AddChild(B("images/global.xml","square.tex","square.tex","square.tex"))
 local fix=rawget(_G,"TK_FIX_BUTTON");if fix then return fix(b,w,h) end
 b.scale_on_focus=false;b.move_on_click=false
 if b.ForceImageSize then b:ForceImageSize(w,h) else b.image:ScaleToSize(w,h) end;return b
end
local function worldkey()
 local net=rawget(_G,"TheNet")
 local session=net and net.GetSessionIdentifier and net:GetSessionIdentifier() or nil
 local w=rawget(_G,"TheWorld")
 if not session or session=="" then return nil end
 return tostring(session)..":"..(w and tag(w,"cave") and "cave" or "surface")
end

local function module(on)
 local p=assert(ThePlayer,"Войди в мир")
 local old=p._tkWarehouse
 if old then
  holdAck(p,"warehouse",old.pending)
  -- Disabling/reloading must stop our native walk as well as our scheduler.
  if old.stop then pcall(old.stop,"Остановлено") end
  old.active=false
  if old.task then old.task:Cancel() end
  if old.workerTask then old.workerTask:Cancel() end
  if old.catalogScreen and TheFrontEnd:GetActiveScreen()==old.catalogScreen then TheFrontEnd:PopScreen() end
  if old.root and old.root.inst and old.root.inst:IsValid() then old.root:Kill() end
 end
 p._tkWarehouse=nil;p._mq4warehouse=nil
 if not on then return end
 local key=worldkey()
 local cache=rawget(_G,"TK_WAREHOUSE_CACHE23") or {};rawset(_G,"TK_WAREHOUSE_CACHE23",cache)
 local memory=key and (cache[key] or {}) or {};if key then cache[key]=memory end
 -- Separate base anchors by current world/session and shard. Each chest belongs
 -- to the nearest anchor, never to two bases even when their 28-unit circles overlap.
 local baseCache=rawget(_G,"TK_WAREHOUSE_BASES45") or {};rawset(_G,"TK_WAREHOUSE_BASES45",baseCache)
 local bases=key and (baseCache[key] or {}) or {};if key then baseCache[key]=bases end
 local S={active=false,mode=nil,records={},memory=memory,bases=bases,moved=0,movedStacks=0,staged={},recipes=craftparts(),world=TheWorld,hud=p.HUD}
 p._tkWarehouse=S
 local W=require("widgets/widget");local T=require("widgets/text");local B=require("widgets/imagebutton")
 local root=p.HUD:AddChild(W("WarehouseAnchor"));S.root=root
 root:SetHAnchor(ANCHOR_RIGHT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0)
 local w=root:AddChild(W("WarehouseQuick"));w:SetPosition(-185,-170,0);w.MW_bs=1;w._mq4present=true
 p._mq4warehouse=w;w._mq4present=false;w:Hide()
 local mark=rawget(_G,"TK_HUD_MARK");if mark then mark(w) end
 local anchor=rawget(_G,"TK_HUD_ANCHOR");if anchor then anchor(root) end
 local function label(parent,x,y,s,wid,h)
  local styled=rawget(_G,"TK_HUD_TEXT");if styled then return styled(parent,CHATFONT or UIFONT or NUMBERFONT,h or 19,s,x,y,wid or 345)end
  local t=parent:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,h or 19,s));t:SetPosition(x,y,0);t:SetColour(.97,.91,.77,1);t:SetClickable(false)
  if t.SetRegionSize then t:SetRegionSize(wid or 345,(h or 19)+7);t:SetHAlign(ANCHOR_MIDDLE) end
  return t
 end
 -- One inventory-slot launcher at the HUD edge; the management interface
 -- itself is an independent terminal screen. No large persistent menu.
 local I=require("widgets/image")
 local tint=rawget(_G,"TK_HUD_TINT");local col=rawget(_G,"TK_BUTTON_COLOUR")
 local btnOpen=defaultbutton(w,B,74,74);btnOpen:SetPosition(0,0,0)
 local draw=rawget(_G,"TK_DRAW_IMAGE");if draw then draw(btnOpen,"images/hud.xml","inv_slot.tex",0,0,74,74) end
 local bind=rawget(_G,"MQ4_ICON_BIND");if bind then bind(btnOpen,"treasurechest",0,4,50,"Склад") end
 local unloadQuick=defaultbutton(w,B,90,74);unloadQuick:SetPosition(48,0,0)
 if draw then draw(unloadQuick,"images/hud.xml","inv_slot.tex",0,0,86,74) end
 if bind then bind(unloadQuick,"backpack",0,8,42,"Сумка") end
 local unloadLabel=label(unloadQuick,0,-23,"Разгруз.",88,17)
 unloadQuick:Hide();S.unloadQuick=unloadQuick
 local head=label(w,0,-50,"Склад",250,22)
 local status=label(w,0,-76,"Открыть",270,19)
 local stopQuick=defaultbutton(w,B,65,43);stopQuick:SetPosition(-75,0,0);label(stopQuick,0,0,"Стоп",60,20);stopQuick:Hide()
 local function show(s)
  if S.status~=s then
   S.status=s;status:SetString(s)
   if s:find("Стоп",1,true) or s:find("Ошибка",1,true) or s:find("не подтверждён",1,true) then status:SetColour(1,.53,.42,1)
   elseif s:find("Пауза",1,true) or s:find("Открой",1,true) or s:find("К сундуку",1,true) then status:SetColour(1,.78,.42,1)
   else status:SetColour(.97,.91,.77,1) end
  end
 end
 local signature
 local function drawstate()
  local title=S.mode=="scan" and ("Осмотр "..(S.scanCount or 0).."/"..#S.records) or S.mode=="unload" and ("Стаки "..(S.movedStacks or 0).." • ещё "..(S.queueStacks or 0)) or S.mode=="sort" and ("Партия "..math.min(S.groupindex or 1,#S.groups).."/"..#S.groups) or "Склад"
  if S.pauseReason then title="Склад • пауза" elseif S.pending then title="Жду перенос" end
  local quick=not S.active and not S.pending and S.nearChest==true
  local sig=title..":"..tostring(S.active~=false)..":"..tostring(S.pending~=nil)..":"..tostring(quick)
  if sig==signature then return end;signature=sig
  head:SetString(title)
  if S.active or S.pending then stopQuick:Show() else stopQuick:Hide() end
  if quick then btnOpen:SetPosition(-48,0,0);unloadQuick:Show()
  else btnOpen:SetPosition(0,0,0);unloadQuick:Hide() end
  S.quickReady=quick
 end
 local function inv() return p.replica.inventory end
 local function current() return ThePlayer==p and TheWorld==S.world and p.HUD==S.hud and p._tkWarehouse==S and isvalid(p) end
 local function hud()
  local modal=rawget(_G,"TK43_NATIVE_MODAL")
  return current() and p.HUD and TheFrontEnd:GetActiveScreen()==p.HUD and not rawget(_G,"MW_BP_SCREEN") and not (modal and modal(p))
 end
 local updateContext
 local cancelOpen
 local setWorker
 local function stop(msg)
  if cancelOpen then cancelOpen() end
  if S.pending and S.pausedAt then S.pending.deadline=GetTime()+math.max(1,S.pauseRemaining or 6) end
  S.pausedAt=nil;S.pauseReason=nil;S.pauseRemaining=nil
  S.active=false;S.mode=nil;S.target=nil;S.scanqueue=nil;S.lookup=nil;S.nextopen=0;S.ready=nil;S.confirm=nil;S.openattempt=nil;S.containerWait=nil;S.batch=nil
  if setWorker and not S.pending then setWorker(false) end
  if S.pending then S.stoppedmsg=msg or "Остановлено" end
  local staged=0;for _,v in pairs(S.staged) do staged=staged+v end
  show((msg or "Остановлено")..(staged>0 and " • часть в сумке" or ""))
  if updateContext then updateContext(true) end
 end
 local function available(e)
  return isvalid(e) and STORAGE[e.prefab] and not tag(e,"burnt") and not tag(e,"burning") and not tag(e,"INLIMBO") and e.replica and e.replica.container
 end
 local function opened(rec)
  local c=available(rec.e) and rec.e.replica.container
  return c and c:IsOpenedBy(p) and c
 end
 -- Actual native host replica GetItems delegates to the authoritative
 -- container.slots even while the chest is closed. Guests must open it.
 local function readable(rec)
  local e=rec.e;local c=available(e) and e.replica.container
  if c and TheWorld and TheWorld.ismastersim and e.components and e.components.container and c.GetItems and c.GetNumSlots then return c end
  return opened(rec)
 end
 updateContext=function(force)
  local now=GetTime()
  if force or not S.contextAt or now>=S.contextAt then
   S.contextAt=now+1;S.nearChest=false
   local x,y,z=p.Transform:GetWorldPosition()
   for _,e in ipairs(TheSim:FindEntities(x,y,z,12,nil,{"INLIMBO","burnt","burning","NOCLICK"}) or {}) do
    if available(e) and p:GetDistanceSqToInst(e)<=144 then S.nearChest=true;break end
   end
  end
  local show=(S.active or S.pending~=nil or S.lookup~=nil) and S.pauseReason~="Вернись к базе" or S.nearChest or rawget(_G,"MW_BP_SCREEN")~=nil
  show=not not show
  if w._mq4present~=show then w._mq4present=show;if show then w:Show() else w:Hide() end end
 end
 local function poskey(e)
  local x,_,z=e.Transform:GetWorldPosition()
  return e.prefab..":"..string.format("%.2f:%.2f",x,z),x,z
 end
 local function nearestBase(x,z)
  local best,d
  for _,base in ipairs(S.bases) do
   local dist=(base.x-x)^2+(base.z-z)^2
   if not d or dist<d or dist==d and base.id<best.id then best,d=base,dist end
  end
  return best,d
 end
 local function selectBase(force)
  local x,_,z=p.Transform:GetWorldPosition()
  local base,d=nearestBase(x,z)
  if not base or (force and d>16) or (not force and d>18^2) then
   -- Opening the catalogue while travelling must not silently register an
   -- empty base or steal the nearest chests from an existing base anchor.
   local close=false
   for _,e in ipairs(TheSim:FindEntities(x,0,z,18,nil,{"INLIMBO","burnt","burning","NOCLICK"}) or {}) do
    if available(e) and p:GetDistanceSqToInst(e)<=18^2 then close=true;break end
   end
   if close then base={id=#S.bases+1,x=x,z=z};S.bases[#S.bases+1]=base
   else base=nil end
  end
  S.base=base;S.x,S.z=base and base.x,base and base.z;return base
 end
 local function snapshot()
  local seen={};local found={};local generation={}
  S.snapshotGeneration=generation
  if not S.base then S.records=found;return found end
  for _,e in ipairs(TheSim:FindEntities(S.x,0,S.z,28,nil,{"INLIMBO","burnt","burning","NOCLICK"})) do
   if available(e) then
    local id,x,z=poskey(e)
    local owner=nearestBase(x,z)
    if owner==S.base and (x-S.x)^2+(z-S.z)^2<=28^2 then
     local rec=memory[id] or {id=id,x=x,z=z,prefab=e.prefab}
     if rec.e and rec.e~=e and (not rec.guid or not e.GUID or rec.guid~=e.GUID) then rec.seen=nil;rec.counts=nil;rec.cats=nil;rec.slots=nil end
     memory[id]=rec;rec.e=e;rec.guid=e.GUID;rec.base=owner.id
     if not seen[id] then
      seen[id]=true;found[#found+1]=rec
      local c=readable(rec);if c and not busy(c) then refresh(rec,c,S.recipes);rec.snapshotGeneration=generation end
     end
    end
   end
  end
  table.sort(found,function(a,b) return a.id<b.id end)
  -- Only authoritative host scans may prove an absent chest was removed.
  -- Clients can unload remote entities and must never erase them on absence.
  if TheWorld and TheWorld.ismastersim then
   for id,rec in pairs(memory) do
    if rec.base==S.base.id and not seen[id] then memory[id]=nil end
   end
  end
  S.records=found;return found
 end
 local function near(rec)
  return p:GetDistanceSqToInst(rec.e)<=6.25
 end
 local function direction(rec)
  local x,y,z=p.Transform:GetWorldPosition();local dx,dz=rec.x-x,rec.z-z
  local d=math.sqrt(dx*dx+dz*dz);local way=""
  if TheSim.GetScreenPos then
   local a,b=TheSim:GetScreenPos(x,y,z);local c,e=TheSim:GetScreenPos(rec.x,y,rec.z)
   if a and b and c and e then
    if math.abs(c-a)>=math.abs(e-b) then way=c>a and " вправо" or " влево" else way=e>b and " вверх" or " вниз" end
   end
  end
  return "К сундуку"..way.." "..string.format("%.1f",d/4).." т."
 end
 local function resetMemory()
  if S.active or S.pending or S.openattempt then show("Сначала останови склад");return false end
  for k in pairs(memory) do memory[k]=nil end
  for k in pairs(S.bases) do S.bases[k]=nil end
  S.records={};S.base=nil;S.x=nil;S.z=nil;S.lookup=nil;S.discover=nil;S.checked={};S.skipped={}
  show("Память мира очищена");updateContext(true);return true
 end
 S.resetMemory=resetMemory
 local function getCatalogue(filter,query,records)
  return catalogue(records or S.records,S.recipes,filter,function(e) return p:GetDistanceSqToInst(e) end,query)
 end
 S.getCatalogue=getCatalogue
 local function blueprintbusy()
  local b=p._tkBlueprint;return b and (b.active or b.pending)
 end
 local function openCatalogue()
  local native=rawget(_G,"TK43_NATIVE_MODAL");if native and native(p) then return end
  if not hud() or S.active or S.pending then show("Сначала останови склад");return end
  selectBase(false);snapshot();drawstate()
  local Screen=require("widgets/screen");local make=rawget(_G,"TK_MAKE_BUTTON");local frame=rawget(_G,"TK_DRAW_FRAME")
  local names=rawget(_G,"STRINGS");names=names and names.NAMES or {}
  local function name(n)return names[n:upper()] or n end
  local function image(parent,atlas,texture,x,y,a,b,r,g,bl,alpha)
   local q=parent:AddChild(I(atlas,texture));q:SetPosition(x,y,0);q:ScaleToSize(a,b);q:SetTint(r or 1,g or 1,bl or 1,alpha or 1);q:SetClickable(false);return q
  end
  local function button(parent,x,y,a,b,title,fn,kind)
   local q=make and make(parent,a,b,kind or "row") or defaultbutton(parent,B,a,b)
   q:SetPosition(x,y,0);local t=label(q,0,0,title,a-8,26)
   if kind=="gold" then t:SetColour(.15,.09,.04,1) end
   q:SetOnClick(fn);return q,t
  end
  local function icon(parent,x,y,size)
   local actual=parent:AddChild(I());actual:SetPosition(x,y,0);actual:SetClickable(false);actual:Hide()
   local fallback=bind and bind(parent,nil,x,y,size)
   return function(item)
    actual:Hide();if fallback then fallback(nil) end
    if not item then return end
    if item.atlas and item.image and actual.SetTexture then
     local ok=pcall(function()
      if TheSim.AtlasContains and not TheSim:AtlasContains(item.atlas,item.image) then error("atlas") end
      actual:SetTexture(item.atlas,item.image);actual:ScaleToSize(size,size);actual:Show()
     end)
     if ok then return end
    end
    if fallback then fallback(item.n) end
   end
  end
  local has=rawget(_G,"TK_HAS_ASSET");local atlas=rawget(_G,"CRAFTING_ATLAS") or "images/crafting_menu.xml"
  local function slot(parent,x,y,a,b,kind,fn)
   local aa,tt,ff="images/hud.xml","inv_slot.tex","inv_slot.tex"
   if kind=="filter" and has and has(atlas,"filterslot_frame.tex") then aa,tt,ff=atlas,"filterslot_frame.tex",has(atlas,"filterslot_frame_highlight.tex") and "filterslot_frame_highlight.tex" or "filterslot_frame.tex" end
   local q=B(aa,tt,ff,tt);parent:AddChild(q)
   local fix=rawget(_G,"TK_FIX_BUTTON");if fix then fix(q,a,b) else q.scale_on_focus=false;q.move_on_click=false;if q.ForceImageSize then q:ForceImageSize(a,b) else q.image:ScaleToSize(a,b) end end
   q:SetPosition(x,y,0);q:SetClickable(true);q:SetOnClick(fn);return q
  end
  local sc=Class(Screen,function(self)
   Screen._ctor(self,"ToolkitStorageTerminal44")
   self.filter=0;self.query="";self.page=1;self.chestPage=1;self.chestRows={};self.tiles={};self.tabs={};self.selected=nil;self.itemSelected=nil;self.sortConfirm=false
   local board=self:AddChild(W("StorageTerminal"));board:SetHAnchor(ANCHOR_MIDDLE);board:SetVAnchor(ANCHOR_MIDDLE);board:SetScaleMode(SCALEMODE_PROPORTIONAL)
   if frame then frame(board,920,560) else image(board,"images/global.xml","square.tex",0,0,920,560,.10,.065,.035,1) end
   -- Vanilla container-slot strip + shared inventory grid. No uniform list cards.
   local draw=rawget(_G,"TK_DRAW_IMAGE")
   if bind then bind(board,"treasurechest",-419,245,38,"Склад") end
   label(board,-265,245,"Хранилище",284,34)
   if draw then draw(board,"images/global_redux.xml","player_list_banner.tex",0,217,824,10,{1,.89,.64,.82}) end
   self.meta=label(board,22,246,"",220,23);self.meta:SetColour(1,.86,.61,1)
   self.baseButton,self.baseText=button(board,224,245,162,49,"Новая база",function()
    if not self.baseConfirm then self.baseConfirm=true;self.baseText:SetString("Подтвердить");self.hint:SetString("Встать в центр новой базы");return end
    self.baseConfirm=false;self.baseText:SetString("Новая база");local base=selectBase(true);snapshot();self.selected=nil;self.itemSelected=nil;self.chestPage=1;self.page=1;self:Refresh()
    if not base then self.hint:SetString("Встань рядом с сундуками") end
   end,"gold")
   button(board,385,245,126,49,"Закрыть",function()self:Close()end,"gold")
   self.all=slot(board,-371,181,91,76,"filter",function()self.selected=nil;self.itemSelected=nil;self.page=1;self:Refresh()end)
   local iAll=icon(self.all,0,0,54);iAll({n="backpack"})
   self.allLabel=label(board,-371,132,"Все",100,23)
   for i=1,5 do
    local ix=i;local x=-250+(i-1)*121
    local q=slot(board,x,181,94,76,"filter",function()local rec=self.chestRows[ix].rec;if rec then self.selected=rec;self.itemSelected=nil;self.page=1;self:Refresh() end end)
    local detail=label(board,x,132,"",116,22);detail:SetColour(1,.87,.61,1)
    local title=label(q,0,-27,"",82,15)
    local ic=icon(q,0,7,52)
    self.chestRows[i]={b=q,title=title,detail=detail,icon=ic}
   end
   button(board,329,181,59,48,"<",function()self.chestPage=self.chestPage-1;self:Refresh()end,"gold")
   button(board,402,181,59,48,">",function()self.chestPage=self.chestPage+1;self:Refresh()end,"gold")
   self.chestP=label(board,365,132,"",104,22)
   -- Native textbox as used by Ground Chest. All filters work without keyboard.
   local ok,templates=pcall(require,"widgets/redux/templates")
   if ok and templates and templates.StandardSingleLineTextEntry then
    local good,entry=pcall(templates.StandardSingleLineTextEntry,nil,330,42,nil,nil,"Поиск предмета")
    if good and entry and entry.textbox then
     board:AddChild(entry);entry:SetPosition(-35,91,0)
     local box=entry.textbox;self.searchbox=box
     if box.SetTextLengthLimit then box:SetTextLengthLimit(48) end
     if box.SetForceEdit then box:SetForceEdit(true) end
     if box.EnableWordWrap then box:EnableWordWrap(false) end
     if box.EnableScrollEditWindow then box:EnableScrollEditWindow(true) end
     local prior=box.OnTextInputted
     box.OnTextInputted=function(b,...)
      if prior then prior(b,...) end
      if b.GetString then self:SetQuery(b:GetString()) end
     end
    end
   end
   if not self.searchbox then self.searchHint=label(board,-35,91,"Поиск по категориям",330,24) end
   button(board,148,91,48,42,"X",function()if self.searchbox and self.searchbox.SetString then self.searchbox:SetString("") end;self:SetQuery("") end,"row")
   local tabs={"Все","Ресурсы","Еда","Огород","Прочее"}
   local glyphs={"backpack","log","perogies","seeds","axe"}
   for i,caption in ipairs(tabs) do
    local n=i-1;local y=53-(i-1)*60
    local q=slot(board,-397,y,55,55,"filter",function()self.filter=n;self.itemSelected=nil;self.page=1;self:Refresh()end)
    local set=icon(q,0,0,37);set({n=glyphs[i]});self.tabs[i]=q
    label(board,-320,y,caption,105,22)
   end
   -- Slots match the real chest order. No fake items or synthetic item tiles.
   for i=1,12 do
    local ix=i;local x=-207+((i-1)%4)*103;local y=30-math.floor((i-1)/4)*84
    local q=slot(board,x,y,80,80,"item",function()
     local item=self.tiles[ix].item
     self.itemSelected=item and {n=item.n,rec=item.rec,slot=item.slot} or nil;self:Refresh()
    end)
    local art=icon(q,0,4,60)
    local num=label(q,20,-26,"",50,25);num:SetColour(1,.95,.76,1)
    -- Native inventory grids show the item icon/stack size; selected name is
    -- rendered in the details area, instead of squeezing tiny text on each slot.
    local caption=label(board,x,y-46,"",95,20);caption:Hide()
    self.tiles[i]={button=q,num=num,title=caption,icon=art}
   end
   button(board,-194,-203,70,43,"<",function()self.page=self.page-1;self.itemSelected=nil;self:Refresh()end,"gold")
   self.pages=label(board,-90,-203,"",112,26)
   button(board,13,-203,70,43,">",function()self.page=self.page+1;self.itemSelected=nil;self:Refresh()end,"gold")
   image(board,"images/global.xml","square.tex",167,-59,2,303,.82,.61,.35,.86)
   if draw then draw(board,"images/frontend_redux.xml","list_tabs_normal.tex",308,-48,268,292,{.91,.84,.70,.70}) end
   if draw then draw(board,"images/global_redux.xml","item_divider.tex",308,-37,222,2,{1,.86,.63,.88}) end
   local medal=rawget(_G,"TK44_MEDALLION");if medal then medal(board,308,46,106) end
   self.detailIcon=icon(board,308,46,81)
   self.detailName=label(board,308,-20,"Выбери предмет",267,28)
   self.detailInfo=label(board,308,-58,"По памяти",273,23)
   self.hint=label(board,308,-93,"Нажми на слот",262,22);self.hint:SetColour(.96,.91,.77,1)
   self.find=button(board,308,-149,260,55,"Найти сундук",function()
     if blueprintbusy() then self.hint:SetString("Сначала останови стройку");return end
     local item=self.currentItem
     if item and item.rec and isvalid(item.rec.e) then S.lookup={rec=item.rec,n=item.n,untiltime=GetTime()+30};show(direction(item.rec));self:Close() end
   end,"gold")
   self.reset,self.resetText=button(board,308,-203,260,41,"Сброс памяти",function()
    if not self.resetConfirm or GetTime()>(self.resetUntil or 0) then self.resetConfirm=true;self.resetUntil=GetTime()+10;self.resetText:SetString("Подтвердить");self.hint:SetString("Только память, не вещи");return end
    self.resetConfirm=false;self.resetText:SetString("Сброс памяти");if resetMemory() then self.selected=nil;self.itemSelected=nil;self.chestPage=1;self.page=1;self:Refresh();self.hint:SetString("Память очищена") end
   end,"row")
   self.empty=label(board,-56,-64,"",390,26)
   self.scan=button(board,-310,-248,222,48,"Запомнить",function()self:Close();S.start("scan")end,"gold")
   self.unload=button(board,-59,-248,240,48,"Разгрузить",function()self:Close();S.start("unload")end,"gold")
   self.sort,self.sorttext=button(board,202,-248,258,48,"Сортировать",function()
    if not self.sortConfirm or GetTime()>(self.sortUntil or 0) then self.sortConfirm=true;self.sortUntil=GetTime()+10;self.sorttext:SetString("Подтвердить");self.hint:SetString("Переложить вещи между сундуками?");return end
    self:Close();S.start("sort")
   end,"gold")
   self.close=button(board,385,-248,102,48,"X",function()self:Close()end,"row")
   self:Refresh()
  end)
  function sc:Close() if TheFrontEnd:GetActiveScreen()==self then TheFrontEnd:PopScreen() end end
  function sc:OnDestroy() if S.catalogScreen==self then S.catalogScreen=nil end;if sc._base.OnDestroy then sc._base.OnDestroy(self) end end
  function sc:OnControl(c,down) if sc._base.OnControl and sc._base.OnControl(self,c,down) then return true end;if not down and c==CONTROL_CANCEL then self:Close();return true end;return false end
  function sc:SetQuery(q)q=tostring(q or "");if self.query==q then return end;self.query=q;self.page=1;self.itemSelected=nil;self:Refresh()end
  function sc:Refresh()
   local records={};for _,r in ipairs(S.records) do records[#records+1]=r end
   table.sort(records,function(a,b)local da,db=p:GetDistanceSqToInst(a.e),p:GetDistanceSqToInst(b.e);if da==db then return a.id<b.id end;return da<db end)
   local seen=0;for _,r in ipairs(records) do if r.seen then seen=seen+1 end end
   self.meta:SetString(S.base and ("База "..S.base.id.." • "..seen.."/"..#records) or "Нет базы")
   local cp=math.max(1,math.ceil(#records/5));self.chestPage=math.max(1,math.min(cp,self.chestPage));self.chestP:SetString(self.chestPage.." / "..cp)
   local color=rawget(_G,"TK_BUTTON_COLOUR")
   if color then color(self.all,self.selected and .72 or 1,self.selected and .65 or .86,self.selected and .50 or .46,1) end
   for i,row in ipairs(self.chestRows) do
    local r=records[(self.chestPage-1)*5+i];row.rec=r
    if r then
     row.b:Show();row.title:Hide();row.detail:Show();row.detail:SetString(r.seen and ((r.capacity or 0)-(r.free or 0)).."/"..(r.capacity or "?") or "?")
     row.icon({n=r.prefab})
     if color then local sel=r==self.selected;color(row.b,sel and 1 or .82,sel and .85 or .75,sel and .5 or .62,1) end
    else row.b:Hide();row.detail:Hide() end
   end
   if color then for i,q in ipairs(self.tabs) do local sel=i==self.filter+1;color(q,sel and 1 or .75,sel and .86 or .68,sel and .50 or .52,1) end end
   local rows=getCatalogue(self.filter,self.query,self.selected and {self.selected} or records)
   -- Chest view with no filtering shows physical slot order, including empty slots.
   if self.selected and self.selected.seen and self.filter==0 and self.query=="" then
    rows={};local r=self.selected
    for j=1,r.capacity or 0 do local v=r.slots and r.slots[j]
     rows[j]=v and {n=v.n,name=name(v.n),count=v.num,rec=r,slot=j,atlas=v.atlas,image=v.image} or {empty=true}
    end
   end
   local pages=math.max(1,math.ceil(#rows/12));self.page=math.max(1,math.min(pages,self.page));self.pages:SetString(self.page.." / "..pages)
   self.empty:SetString(#rows==0 and (self.selected and not self.selected.seen and "Сундук ещё не осмотрен" or self.query~="" and "Ничего не найдено" or "Нет записей. Нажми Запомнить.") or "")
   local selected
   for i,tile in ipairs(self.tiles) do
    local v=rows[(self.page-1)*12+i];tile.item=v and not v.empty and v or nil
    if v then
     tile.button:Show();tile.title:Hide();tile.num:SetString(v.empty and "" or tostring(v.count));tile.icon(tile.item)
     local on=tile.item and self.itemSelected and v.n==self.itemSelected.n and v.rec==self.itemSelected.rec and v.slot==self.itemSelected.slot
     if on then selected=v end
     if color then color(tile.button,on and 1 or .94,on and .89 or .92,on and .54 or .86,v.empty and .58 or 1) end
    else tile.icon(nil);tile.button:Hide();tile.title:Hide() end
   end
   self.currentItem=selected
   self.detailIcon(selected)
   self.detailName:SetString(selected and selected.name or "Выбери предмет")
   self.detailInfo:SetString(selected and ("Всего: "..selected.count) or "Только память")
   if not self.sortConfirm then
    self.hint:SetString(selected and (string.format("%.1f т. до сундука",math.sqrt(p:GetDistanceSqToInst(selected.rec.e))/4)) or "Нажми на слот")
   end
   if selected then self.find:Show() else self.find:Hide() end
  end
  local screen=sc();S.catalogScreen=screen;TheFrontEnd:PushScreen(screen)
 end
 S.openCatalogue=openCatalogue;S.openCatalog=openCatalogue
 local function idle(i)
  local pc=p.components and p.components.playercontroller
  local manual=rawget(_G,"TK_MANUAL_BUSY");if manual and manual(p) then return false,"Пауза: управление" end
  local k=p._mqkitchen;local farm=p._mq7
  if actionLocked(p,"warehouse") then return false,"Жду подтверждение действия" end
  if p._mqpause then return false,"Общая пауза" end
  if blueprintbusy() then return false,"Пауза: стройка" end
  if (k and (k.active or k.options)) or (farm and (farm.farmPending or farm.tilling or farm.farmoptions or (farm.farmmode or 0)>0)) then return false,"Другая автоматизация" end
  if tag(p,"playerghost") or tag(p,"attack") then return false,"Пауза: бой" end
  local co=p.replica.combat;local e=co and co:GetTarget()
  if isvalid(e) and p:GetDistanceSqToInst(e)<36 and e.replica and e.replica.combat and e.replica.combat:GetTarget()==p then return false,"Пауза: бой" end
  if not pc or not pc:IsEnabled() or pc:IsBusy() or pc:IsDoingOrWorking() or pc.directwalking or pc.dragwalking or pc.placer or pc.deployplacer or p:GetBufferedAction() or tag(p,"moving") then return false,"Пауза: управление" end
  if i:GetActiveItem() or (i.IsHeavyLifting and i:IsHeavyLifting()) or (p.replica.rider and p.replica.rider:IsRiding()) or busy(i) then return false,"Пауза: инвентарь" end
  return true
 end
 local function ownAction(q)
  local a=p.GetBufferedAction and p:GetBufferedAction()
  -- The locomotor preserves the supplied BufferedAction. Matching by target
  -- would also match a user's independently tapped RUMMAGE on that chest.
  return q and a and a==q.action
 end
 local function interruptReason()
  local pc=p.components and p.components.playercontroller
  local manual=rawget(_G,"TK45_USER_BUSY") or rawget(_G,"TK_MANUAL_BUSY")
  if actionLocked(p,"warehouse") then return "Жду подтверждение действия" end
  if p._mqpause or blueprintbusy() then return "Пауза: другая команда" end
  local k=p._mqkitchen;local farm=p._mq7
  if (k and (k.active or k.options)) or (farm and (farm.farmPending or farm.tilling or farm.farmoptions or (farm.farmmode or 0)>0)) then return "Пауза: другая команда" end
  if tag(p,"playerghost") or tag(p,"attack") then return "Пауза: бой" end
  local co=p.replica.combat;local e=co and co:GetTarget()
  if isvalid(e) and p:GetDistanceSqToInst(e)<36 and e.replica and e.replica.combat and e.replica.combat:GetTarget()==p then return "Пауза: бой" end
  if pc and (pc.directwalking or pc.dragwalking) or manual and manual(p) then return "Пауза: управление" end
 end
 cancelOpen=function(onlyBuffered)
  local q=S.openattempt;local pc=p.components and p.components.playercontroller
  if ownAction(q) and pc then
   -- Clear only our owned buffered RUMMAGE. Never stop direct/drag movement
   -- during a manual override; ordinary movement controls retain priority.
   if p.ClearBufferedAction then pcall(p.ClearBufferedAction,p) end
   if not onlyBuffered and not pc.directwalking and not pc.dragwalking then
    if pc.locomotor and pc.locomotor.Stop then pcall(pc.locomotor.Stop,pc.locomotor) end
    if not pc.ismastersim and pc.RemoteStopWalking then pcall(pc.RemoteStopWalking,pc) end
   end
  end
 end
 local function pauseWork(why)
  local now=GetTime()
  if not S.pausedAt then
   S.pausedAt=now;S.pauseRemaining=S.pending and math.max(0,S.pending.deadline-now) or nil
   if S.pending then S.pending.srcDelta=nil;S.pending.dstDelta=nil;S.pending.srcAt=nil;S.pending.dstAt=nil;S.pending.recoverySeen=nil end
   S.ready=nil;S.batch=nil;S.containerWait=nil
  end
  local q=S.openattempt
  if q and q.deadline then cancelOpen(true);q.deadline=nil;q.action=nil;q.retryAt=now+.25;q.count=math.max(0,q.count-1) end
  if S.pending then S.pending.deadline=now+math.max(1,S.pauseRemaining or 6) end
  S.pauseReason=why;show(why);updateContext(false)
 end
 local function resumeWork()
  if not S.pausedAt then return end
  local now=GetTime()
  if S.pending then
   S.pending.deadline=now+math.max(1,S.pauseRemaining or 6)
   S.pending.recoveryUntil=nil;S.pending.recoverySeen=nil
  end
  S.pausedAt=nil;S.pauseReason=nil;S.pauseRemaining=nil;S.ready=nil;S.batch=nil
  show("Продолжаю склад");updateContext(false)
 end
 local function failOpen(rec)
  if S.openattempt and S.openattempt.rec==rec then cancelOpen();S.openattempt=nil end
  if S.containerWait and S.containerWait.rec==rec then S.containerWait=nil end
  if S.pending and S.pending.recovering then
   stop("Стоп: ответ переноса недоступен • проверь сумку");return
  end
  S.failedOpen[rec.id]=true;S.checked[rec.id]=true;S.skipped[rec.id]=true
  if S.scanqueue then S.incomplete=S.incomplete+1;show("Пропущен: сундук недоступен")
  elseif S.mode=="unload" then S.target=nil;S.discover=nil;show("Пропущен: сундук недоступен")
  else stop("Не удалось открыть сундук • проверь сумку") end
 end
 local function pollOpen()
  local q=S.openattempt;if not q or not q.deadline then return false end
  if opened(q.rec) then S.openattempt=nil;return false end
  if not available(q.rec.e) then failOpen(q.rec);return true end
  local why=interruptReason()
  local a=p.GetBufferedAction and p:GetBufferedAction()
  if not why and a and a~=q.action then why="Пауза: управление" end
  if why then
   cancelOpen(true);q.deadline=nil;q.action=nil;q.retryAt=GetTime()+1.25;S.ready=nil
   -- Manual intervention is not a failed open attempt.  Resume after the
   -- manual cooldown, rather than exhausting the retry budget while paused.
   q.count=math.max(0,q.count-1)
   show(why);return true
  end
  if GetTime()<q.deadline then
   show("Иду к сундуку • открываю");return true
  end
  if ownAction(q) then
   -- Stalled native action: don't send a duplicate. Stop/skip after bounded wait.
   cancelOpen();failOpen(q.rec);return true
  end
  if q.count>=2 then failOpen(q.rec);return true end
  q.deadline=nil;q.action=nil;return false
 end
 local function request(rec)
  if not available(rec.e) then failOpen(rec);return nil end
  local c=opened(rec);if c then S.openattempt=nil;return c end
  if S.failedOpen[rec.id] then return nil end
  local pc=p.components.playercontroller
  local replica=rec.e.replica.container
  if replica.CanBeOpened and not replica:CanBeOpened() then failOpen(rec);return nil end
  if not S.openattempt or S.openattempt.rec~=rec then S.openattempt={rec=rec,count=0} end
  local q=S.openattempt;if q.deadline or q.retryAt and GetTime()<q.retryAt then return nil end
  if q.count>=2 then failOpen(rec);return nil end
  local e=rec.e;local left,right
  if pc.GetSceneItemControllerAction then left,right=pc:GetSceneItemControllerAction(e) end
  local a,alt,actionbutton
  if left and left.action==ACTIONS.RUMMAGE and left.target==e then a=left
  elseif right and right.action==ACTIONS.RUMMAGE and right.target==e then a=right;alt=true end
  if not a and pc.GetActionButtonAction then
   local act=pc:GetActionButtonAction(e)
   if act and act.target==e and act.action==ACTIONS.RUMMAGE then a=act;actionbutton=true end
  end
  -- Distant chests on gamepad/mobile may not be offered until approach.
  -- Normal BufferedAction only; server independently validates RUMMAGE.
  if not a and type(BufferedAction)=="function" then a=BufferedAction(p,e,ACTIONS.RUMMAGE) end
  if not a then failOpen(rec);return nil end
  local sent=false
  local function send()
   if sent or p._tkWarehouse~=S or not S.active or S.openattempt~=q or q.action~=a or not q.deadline or not hud() or not available(e) or interruptReason() then return end
   sent=true
   if actionbutton and pc.RemoteActionButton then pc:RemoteActionButton(a,true)
   elseif RPC and RPC.ControllerActionButton and ACTIONS.RUMMAGE.code then
    local rpc=alt and RPC.ControllerAltActionButton or RPC.ControllerActionButton
    if rpc then SendRPCToServer(rpc,ACTIONS.RUMMAGE.code,e,true,pc.locomotor==nil and ACTIONS.RUMMAGE.canforce or nil,ACTIONS.RUMMAGE.mod_name) end
   end
  end
  q.count=q.count+1;q.action=a;q.deadline=GetTime()+math.min(14,math.max(3,3+math.sqrt(p:GetDistanceSqToInst(e))/3))
  if pc.ismastersim then
   if pc.DoAction then pc:DoAction(a) elseif pc.locomotor and pc.locomotor.PushAction then pc.locomotor:PushAction(a,true) else failOpen(rec) end
  elseif pc.locomotor and pc.CanLocomote and pc:CanLocomote() then
   a.preview_cb=send
   if pc.DoAction then pc:DoAction(a) elseif pc.locomotor.PreviewAction then pc.locomotor:PreviewAction(a,true) else failOpen(rec) end
  elseif not pc.locomotor then
   if a.action.pre_action_cb then a.action.pre_action_cb(a) end
   send()
  else
   q.count=q.count-1;q.deadline=nil;q.action=nil;q.waitSince=q.waitSince or GetTime()
   if GetTime()-q.waitSince>=4 then failOpen(rec) else show("Жду управление") end
   return nil
  end
  q.waitSince=nil
  show("Иду к сундуку • открываю");return nil
 end
 local function readyContainer(rec,readOnly)
  local c=readOnly and readable(rec) or nil
  c=c or request(rec)
  if not c then return nil end
  if busy(c) then
   local wait=S.containerWait
   if not wait or wait.rec~=rec then wait={rec=rec,at=GetTime()};S.containerWait=wait end
   if GetTime()-wait.at>=6 then failOpen(rec) else show("Жду сундук • занят") end
   return nil
  end
  S.containerWait=nil;return c
 end
 local function sources(i)
  local rows=items(i);local bag=i:GetOverflowContainer()
  for _,r in ipairs(items(bag)) do rows[#rows+1]=r end;return rows
 end
 local function eligible(i)
  local all=sources(i);local count={};local ret={}
  for _,r in ipairs(all) do count[r.n]=(count[r.n] or 0)+r.count end
  -- Prefer full stacks across the entire pack before splitting a reserve.
  -- When a native half-stack move is available, a large sole stack can
  -- still be unloaded without ever touching the protected minimum.
  for _,r in ipairs(all) do
   if not ispersonal(r,S.recipes) and count[r.n]-r.count>=(RESERVE[r.n] or 0) then
    r.cat=category(r.e,S.recipes);ret[#ret+1]=r;count[r.n]=count[r.n]-r.count;r.chosen=true
   end
  end
  for _,r in ipairs(all) do
   local n=RESERVE[r.n]
   if n and not r.chosen and not ispersonal(r,S.recipes) and r.count>1 and r.c.MoveItemFromHalfOfSlot then
    local max=r.e.replica.stackable and r.e.replica.stackable.OriginalMaxSize and r.e.replica.stackable:OriginalMaxSize()
    local half=math.floor(r.count/2)
    if (not max or r.count<=max) and count[r.n]-half>=n then
     r.fullcount=r.count;r.count=half;r.half=true;r.cat=category(r.e,S.recipes);ret[#ret+1]=r;count[r.n]=count[r.n]-half
    end
   end
  end
  return ret
 end
 local function rowmax(row)
  local st=row.e.replica and row.e.replica.stackable
  return st and ((st.OriginalMaxSize and st:OriginalMaxSize()) or st:MaxSize()) or 1
 end
 local function virtual(rec)
  local r={seen=rec.seen,prefab=rec.prefab,free=rec.free,counts={},cats={},slots={}}
  for n,v in pairs(rec.counts or {}) do r.counts[n]=v end
  for n,v in pairs(rec.cats or {}) do r.cats[n]=v end
  for n,v in pairs(rec.slots or {}) do r.slots[n]={n=v.n,num=v.num,max=v.max,skin=v.skin} end
  return r
 end
 local function reserve(r,row)
  local remain=row.count;local max=rowmax(row)
  for _,v in pairs(r.slots) do if v.n==row.n and v.skin==row.e.skinname then local add=math.min(remain,math.max(0,v.max-v.num));v.num=v.num+add;remain=remain-add;if remain==0 then break end end end
  while remain>0 and (r.free or 0)>0 do
   local add=math.min(remain,max);local key=-(r.free or 1)
   while r.slots[key] do key=key-1000 end
   r.slots[key]={n=row.n,num=add,max=max,skin=row.e.skinname};r.free=r.free-1;remain=remain-add;r.cats[row.cat]=(r.cats[row.cat] or 0)+1
  end
  r.counts[row.n]=(r.counts[row.n] or 0)+(row.count-remain)
 end
 local function plan(i)
  local by,counts,rows,virt={}, {},eligible(i),{}
  local total=#rows
  table.sort(rows,function(a,b)if a.count~=b.count then return a.count>b.count end;if a.n~=b.n then return a.n<b.n end;return a.slot<b.slot end)
  local candidates={}
  for _,rec in ipairs(S.records) do
   if not S.skipped[rec.id] and available(rec.e) and rec.seen then
    local v=virtual(rec);v.distance=p:GetDistanceSqToInst(rec.e);virt[rec]=v;candidates[#candidates+1]=rec
   end
  end
  for _,row in ipairs(rows) do
   local best,quality,d;local max=rowmax(row)
   for _,rec in ipairs(candidates) do local v=virt[rec]
    if v then
     local n=score(v,row.n,row.cat,row.count,max,row.e.skinname)
     local dist=v.distance
     if n>=0 and (not quality or n>quality or n==quality and (dist<d or dist==d and rec.id<best.id)) then best,quality,d=rec,n,dist end
    end
   end
   if best then
    reserve(virt[best],row);by[row.e]=best
    local c=counts[best] or {stacks=0,quality=0};counts[best]=c;c.stacks=c.stacks+1;c.quality=c.quality+quality
   end
  end
  local target,best,d;local assigned=0
  for _,rec in ipairs(S.records) do local c=counts[rec]
   if c then
    assigned=assigned+c.stacks;local dist=virt[rec].distance
    if not best or c.stacks>best.stacks or c.stacks==best.stacks and (c.quality>best.quality or c.quality==best.quality and (dist<d or dist==d and rec.id<target.id)) then target,best,d=rec,c,dist end
   end
  end
  S.queueStacks=total;S.assignedStacks=assigned
  return target,by,rows
 end
 local function transfer(row,dest,entity,kind,rec)
  local st=row.e.replica and row.e.replica.stackable
  if st and st.OriginalMaxSize and row.count>st:OriginalMaxSize() then return false end
  if not isvalid(row.e) or row.c:GetItemInSlot(row.slot)~=row.e or stack(row.e)~=(row.fullcount or row.count) then return false end
  if busy(row.c) or busy(dest) or locked(row.e) or not row.c.MoveItemFromAllOfSlot or (kind=="stage" and packcapacity(dest,row.e,row.count) or capacity(dest,row.e,row.count))<row.count then return false end
  local method=row.half and row.c.MoveItemFromHalfOfSlot or row.c.MoveItemFromAllOfSlot
  if not method then return false end
  local i=inv();local bag=i and i:GetOverflowContainer()
  if kind=="unload" then
   -- Cached batch rows never authorize moving a replaced bag, a newly
   -- protected item, or the inventory reserve after the player changes it.
   if (row.c~=i and row.c~=bag) or ispersonal(row,S.recipes) then return false end
   local keep=RESERVE[row.n]
   if keep and totals(i,row.n)+totals(bag,row.n)-row.count<keep then return false end
  end
  local a,b=totals(row.c,row.n),totals(dest,row.n)
  if kind=="stage" then b=b+totals(dest:GetOverflowContainer(),row.n) end
  -- Reserve the exact request BEFORE native dispatch, even if a mobile
  -- wrapper throws after applying the move. Never retry an unknown transfer.
  S.pending={world=S.world,hud=S.hud,src=row.c,dst=dest,n=row.n,a=a,b=b,count=row.count,deadline=GetTime()+6,kind=kind,rec=rec,bag=bag,trackBag=kind=="stage" or row.c==bag,half=row.half}
  local ok=pcall(method,row.c,row.slot,entity)
  if not ok then show("Жду подтверждение переноса") end
  return true
 end
 local function observable(c)
  return c and (not c.inst or isvalid(c.inst)) and (not (c.inst and STORAGE[c.inst.prefab]) or (available(c.inst) and (c:IsOpenedBy(p) or (S.world.ismastersim and c.inst.components and c.inst.components.container))))
 end
 local function acknowledge(frozen)
  local q=S.pending
  if not q then return false end
  local i=inv();local currentBag=i and i:GetOverflowContainer()
  local bagOK=not q.trackBag or currentBag==q.bag and not busy(currentBag)
  local sourceOK=bagOK and observable(q.src) and not busy(q.src)
  local destOK=bagOK and observable(q.dst) and not busy(q.dst)
  -- While the chat/menu is active only a simultaneous read may acknowledge.
  -- On resume, a closed guest chest may need to be reopened purely to verify
  -- the old transfer. Never send another transfer until both sides agree.
  if bagOK and (not frozen or sourceOK and destOK) then
   if sourceOK then
    local n=q.a-totals(q.src,q.n);q.srcDelta=n>0 and n<=q.count and n or nil;q.srcAt=GetTime()
   end
   if destOK then
    local n=totals(q.dst,q.n)-q.b
    if q.kind=="stage" then n=n+totals(q.dst:GetOverflowContainer(),q.n) end
    q.dstDelta=n>0 and n<=q.count and n or nil;q.dstAt=GetTime()
   end
   local moved,arrived=q.srcDelta,q.dstDelta
   local fresh=sourceOK and destOK or not frozen and ((sourceOK or destOK) and q.srcAt and q.dstAt and math.abs(q.srcAt-q.dstAt)<=15)
   if fresh and moved and moved==arrived then
    S.pending=nil;if q.kind~="stage" then S.moved=S.moved+moved;S.movedStacks=(S.movedStacks or 0)+1 end
    if q.kind=="unload" then
     if moved~=q.count then S.batch=nil end
     if not q.half then S.queueStacks=math.max(0,(S.queueStacks or 0)-1) end
    end
    if q.kind=="stage" then S.staged[q.n]=(S.staged[q.n] or 0)+moved
    elseif q.kind=="deposit" then S.staged[q.n]=math.max(0,(S.staged[q.n] or 0)-moved) end
    if q.rec then local c=opened(q.rec);if c and not busy(c) then refresh(q.rec,c,S.recipes) end end
    if q.kind=="direct" and S.source then local c=opened(S.source);if c then refresh(S.source,c,S.recipes) end end
    if S.stoppedmsg then local msg=S.stoppedmsg;S.stoppedmsg=nil;stop(msg) end
    return false
   end
  end
  if not frozen and GetTime()>q.deadline and (not q.recoveryUntil or GetTime()>q.recoveryUntil or not S.active) then
   S.pending=nil;S.stoppedmsg=nil;stop("Стоп: перенос не подтверждён • проверь сумку")
  end
  return true
 end
 local function recoverPending()
  local q=S.pending;if not q or not S.active then return end
  if pollOpen() then return end
  local i=inv();if not i then return end
  local ok,msg=idle(i);if not ok then pauseWork(msg);return end
  q.recoverySeen=q.recoverySeen or {}
  local function recFor(c)
   local e=c and c.inst
   if not e or not STORAGE[e.prefab] or not available(e) then return nil end
   for _,r in ipairs(S.records)do if r.e==e then return r end end
  end
  local rec,container
  if not observable(q.src) and not q.srcDelta and not q.recoverySeen[q.src] then rec=recFor(q.src);container=q.src end
  if not rec and not observable(q.dst) and not q.dstDelta and not q.recoverySeen[q.dst] then rec=recFor(q.dst);container=q.dst end
  if not rec then return end
  q.recovering=true;q.recoveryUntil=q.recoveryUntil or (GetTime()+26)
  if GetTime()>q.recoveryUntil then return end
  local c=readyContainer(rec,false)
  if c then q.recoverySeen[container]=true;acknowledge(false) end
 end
 local function start(mode)
  S.lookup=nil
  if S.active then stop("Остановлено");return end
  if S.pending or actionLocked(p,"warehouse") then show("Дождись подтверждения переноса");return end
  if blueprintbusy() then show("Сначала останови стройку");return end
  if p._tkGround and (p._tkGround.pending or p._tkGround.queued) or p._tkQuickCraft and (p._tkQuickCraft.open or p._tkQuickCraft.pending) then show("Дождись текущего действия");return end
  local native=rawget(_G,"TK43_NATIVE_MODAL");if native and native(p) then show("Закрой меню");return end
  local a=p._mq178r;if a and ((a.fishing and a.fishing.active) or (a.forest and a.forest.active)) then show("Сначала останови рыбалку/лес");return end
  if p._mqpause or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) or (p._mq7 and (p._mq7.farmPending or p._mq7.tilling or p._mq7.farmoptions or (p._mq7.farmmode or 0)>0)) then show("Сначала останови автоматизацию");return end
  if mode~="scan" and mode~="unload" and mode~="sort" then return end
  local still=false;local i=inv()
  for n,num in pairs(S.staged) do if num>0 then
    local have=i and (totals(i,n)+totals(i:GetOverflowContainer(),n)) or 0
    if have>0 then still=true else S.staged[n]=nil end
  end end
  if mode=="sort" and still then show("Остаток партии в сумке • сначала Разгрузить");return end
  -- Explicit unload treats staged leftovers as ordinary inventory; scan is
  -- read-only and never clears the unfinished batch bookkeeping.
  if mode=="unload" then S.staged={} end
  selectBase(false);snapshot()
  if #S.records==0 then show("Нет сундуков в радиусе базы");return end
  if mode=="unload" and (not i or #eligible(i)==0) then show("Нет лишних вещей • запас сохранён");return end
  S.active=true;S.confirm=nil;S.pausedAt=nil;S.pauseReason=nil;S.pauseRemaining=nil;S.mode=mode;S.nextopen=0;S.openattempt=nil;S.ready=nil;S.moved=0;S.movedStacks=0;S.queueStacks=0;S.skipped={};S.checked={};S.failedOpen={};S.containerWait=nil;S.target=nil;S.source=nil;S.home=nil;S.scanqueue=mode~="unload" and {} or nil;S.groups={};S.groupindex=1;S.scanCount=0;S.incomplete=0;S.discover=nil;S.retryGroups={};S.sortPass=1;S.sortPassMoved=0;S.batch=nil
  if mode~="unload" then
   for _,r in ipairs(S.records) do
    if TheWorld.ismastersim and r.snapshotGeneration==S.snapshotGeneration and r.e.components and r.e.components.container then
     -- snapshot already read this exact chest in the current synchronous
     -- pass; avoid a second full GetItems and icon walk for each host chest.
     S.checked[r.id]=true;S.scanCount=S.scanCount+1
    else S.scanqueue[#S.scanqueue+1]=r end
   end
   if mode=="scan" and #S.scanqueue==0 then stop("Запомнено: "..S.scanCount.." сундуков");return end
  end
  show("Склад • "..#S.records.." сундуков");updateContext(true)
  if setWorker then setWorker(true) end
 end
 local function scanstep()
  while #S.scanqueue>0 do
   for j=#S.scanqueue,1,-1 do
    local rec=S.scanqueue[j]
    if not available(rec.e) or S.failedOpen[rec.id] then
     if not S.failedOpen[rec.id] then failOpen(rec) end
     table.remove(S.scanqueue,j)
    end
   end
   if #S.scanqueue==0 then break end
   -- prefer nearest; already open containers do not force a new open.
   table.sort(S.scanqueue,function(a,b)
    local aa,bb=opened(a)~=nil,opened(b)~=nil
    if aa~=bb then return aa end
    local da,db=p:GetDistanceSqToInst(a.e),p:GetDistanceSqToInst(b.e)
    if da==db then return a.id<b.id end;return da<db
   end)
   local r=S.scanqueue[1];local ix=1
   -- Keep the in-flight destination pinned even as the character moves.
   if S.openattempt then for j,rec in ipairs(S.scanqueue) do if rec==S.openattempt.rec then r=rec;ix=j;break end end end
   if not available(r.e) then table.remove(S.scanqueue,ix)
   else
    local c=readyContainer(r,true)
    if not c then return true end
    refresh(r,c,S.recipes);S.checked[r.id]=true;S.scanCount=S.scanCount+1;table.remove(S.scanqueue,ix)
   end
  end
  S.scanqueue=nil;return false
 end
 local function discover(i)
  local r=S.discover
  if not r then
   local distance
   for _,rec in ipairs(S.records) do
    if not S.checked[rec.id] and available(rec.e) and (not rec.seen or not rec.updated or GetTime()-rec.updated>60 or rec.updated>GetTime()) then
     local d=p:GetDistanceSqToInst(rec.e)
     if not distance or d<distance or d==distance and rec.id<r.id then r,distance=rec,d end
    end
   end
   S.discover=r;S.nextopen=0
  end
  if not r then return false end
  local c=readyContainer(r,true)
  if c then refresh(r,c,S.recipes);S.checked[r.id]=true;S.skipped[r.id]=nil;S.discover=nil end
  return true
 end
 local function unload(i)
  -- While the player approaches a selected chest, don't rebuild the complete
  -- multi-container plan every .15s. Revalidate it when that chest opens.
  if S.discover then
   if #eligible(i)==0 then stop("Сложено: "..S.moved.." • запас сохранён");return end
   discover(i);return
  end
  if not S.target then
   local target,_,rows=plan(i)
   if #rows==0 then stop("Сложено: "..S.moved.." • запас сохранён");return end
   S.target=target;S.nextopen=0
   if not target then
    if discover(i) then return end
    stop("Сложено: "..S.moved.." • осталось "..#rows.." стак.");return
   end
  elseif not opened(S.target) and #eligible(i)==0 then
   stop("Сложено: "..S.moved.." • запас сохранён");return
  end
  local r=S.target;local c=readyContainer(r,false)
  if not c then S.batch=nil;return end
  -- Keep the visit's planned rows after each exact ACK; rebuilding the
  -- entire warehouse assignment after every stack is quadratic work.
  -- Each actual move still checks open chest, slot identity, stack size,
  -- current capacity, protected reserve, bag identity and manual controls.
  local b=S.batch
  if b and b.rec==r and b.container==c then
   local row=b.rows[b.index]
   if row and transfer(row,c,r.e,"unload",r) then
    b.index=b.index+1;show("Сложено "..S.moved.." • ещё "..S.queueStacks.." стак.");return
   end
  end
  S.batch=nil
  refresh(r,c,S.recipes);S.checked[r.id]=true
  local _,planned,rows=plan(i)
  if #rows==0 then stop("Сложено: "..S.moved.." • запас сохранён");return end
  local batch={rec=r,container=c,rows={},index=1}
  for _,row in ipairs(rows) do if planned[row.e]==r then batch.rows[#batch.rows+1]=row end end
  for j,row in ipairs(batch.rows) do
   if transfer(row,c,r.e,"unload",r) then
    -- A failed row is not silently discarded: next pass replans it.
    if j==1 then batch.index=2;S.batch=batch end
    show("Сложено "..S.moved.." • ещё "..#rows.." стак.");return
   end
  end
  S.skipped[r.id]=true;S.target=nil
 end
 local function initgroups()
  -- Never plan transfers to invalid, inaccessible or stale uninspected
  -- containers. A partial scan must sort only its successful subset.
  local checked={}
  for _,r in ipairs(S.records) do
   if S.checked[r.id] and not S.skipped[r.id] and r.seen and available(r.e) then checked[#checked+1]=r end
  end
  local byName,unassigned
  S.home,byName,unassigned=homes(checked);S.unassigned=unassigned
  local groups={}
  for _,src in ipairs(checked) do
   for _,slot in pairs(src.slots or {}) do
    local dst=not slot.locked and byName[slot.n]
    if dst and dst~=src and not (SPECIAL[src.prefab] and not SPECIAL[dst.prefab]) then
     local id=src.id..">"..dst.id;local g=groups[id]
     if not g then g={src=src,dst=dst,cats={},names={}};groups[id]=g;S.groups[#S.groups+1]=g end
     g.cats[slot.cat]=true;g.names[slot.n]=true
    end
   end
  end
  table.sort(S.groups,function(a,b) if a.dst.id==b.dst.id then return a.src.id<b.src.id end;return a.dst.id<b.dst.id end)
 end
 local function staged()
  for _,v in pairs(S.staged) do if v>0 then return true end end
  return false
 end
 local function stagefits(rec,row)
  local free=rec.free or 0
  local function partial(n,skin,exact)
   local len=0;for _,slot in pairs(rec.slots or {}) do if slot.n==n and (not exact or slot.skin==skin) then len=len+math.max(0,slot.max-slot.num) end end;return len
  end
  for n,count in pairs(S.staged) do
   if n~=row.n and count>0 then
    local max=S.stagemax and S.stagemax[n] or 1
    free=free-math.ceil(math.max(0,count-partial(n))/math.max(1,max))
   end
  end
  local st=row.e.replica.stackable
  local max=st and ((st.OriginalMaxSize and st:OriginalMaxSize()) or st:MaxSize()) or 1
  S.stagemax=S.stagemax or {};S.stagemax[row.n]=max
  return free>=0 and partial(row.n,row.e.skinname,true)+free*max>=(S.staged[row.n] or 0)+row.count
 end
 local function sortstep(i)
  if not S.home then initgroups() end
  local g=S.groups[S.groupindex]
  if not g then
   -- A chest can gain room after another pair has been sorted. Revisit
   -- blocked pairs only following actual confirmed progress, at most
   -- twice; never spin between two full containers.
   if #S.retryGroups>0 and S.moved>S.sortPassMoved and S.sortPass<3 then
    S.groups=S.retryGroups;S.retryGroups={};S.groupindex=1
    S.sortPass=S.sortPass+1;S.sortPassMoved=S.moved;return
   end
   S.incomplete=S.incomplete+#S.retryGroups
   stop("Сортировка: "..S.moved..((S.incomplete>0 or (S.unassigned or 0)>0) and " • не всё поместилось" or " • проверь остатки"));return
  end
  S.source=g.src
  if not available(g.src.e) or not available(g.dst.e) then
   if staged() then stop("Стоп: сундук исчез • проверь сумку");return end
   S.incomplete=S.incomplete+1;S.groupindex=S.groupindex+1;return
  end
  if staged() then
   for n,count in pairs(S.staged)do if count>0 and totals(i,n)+totals(i:GetOverflowContainer(),n)~=count then
    stop("Стоп: партия изменилась • проверь сумку");return
   end end
  end
  if staged() and g.phase=="deliver" then
   local c=readyContainer(g.dst,false)
   if not c then return end
   for _,row in ipairs(sources(i)) do
    if (S.staged[row.n] or 0)>=row.count and totals(i,row.n)+totals(i:GetOverflowContainer(),row.n)==S.staged[row.n] and transfer(row,c,g.dst.e,"deposit",g.dst) then show("Партия → сундук");return end
   end
   stop("Стоп: нужно место в сундуке");return
  elseif g.phase=="deliver" then
   g.phase=nil;S.nextopen=0
   if g.sourceDone then S.groupindex=S.groupindex+1 end
   return
  end
  local c=readyContainer(g.src,false)
  if not c then return end
  local any=false
  local d=opened(g.dst);local live=readable(g.dst);if live and not busy(live) then refresh(g.dst,live,S.recipes) end
  for _,row in ipairs(items(c)) do
   if (g.names and g.names[row.n] or not g.names and g.cats[category(row.e,S.recipes)]) and not locked(row.e) and not (SPECIAL[g.src.prefab] and not SPECIAL[g.dst.prefab]) then
    any=true
    if estroom(g.dst,row.n,row.count,rowmax(row),row.e.skinname,true) then
    if d and transfer(row,d,g.dst.e,"direct",g.dst) then return end
    -- No active item, no dropping or swaps. Stage only a whole stack which fits
    -- in the normal pack and cannot merge into a preexisting personal stack.
    if g.dst.e.replica.container:CanTakeItemInSlot(row.e) and stagefits(g.dst,row) and packcapacity(i,row.e)>=row.count and totals(i,row.n)+totals(i:GetOverflowContainer(),row.n)==(S.staged[row.n] or 0) and transfer(row,i,p,"stage",g.src) then
     show("Партия → сумка");return
    end
    end
   end
  end
  if staged() then g.phase="deliver";g.sourceDone=not any;S.nextopen=0;return end
  -- No safe move left for this pair; never force a swap into a full chest.
  if any then g.phase=nil;g.sourceDone=nil;S.retryGroups[#S.retryGroups+1]=g end
  S.groupindex=S.groupindex+1;S.nextopen=0
 end
 local function tick()
  if not current() then return end
  updateContext(false)
  if S.pending and not S.active then acknowledge();return end
  if not S.active then
   -- Chest Memory behavior: observing a manually opened chest is read-only.
   -- Refresh only already-visible containers, at 1 Hz, in a registered base.
   -- Never open a chest, move items, scan the world or create a new base here.
   local now=GetTime()
   if now>=(S.nextObserve or 0) then
    S.nextObserve=now+1
    local i=inv()
    if i and i.GetOpenContainers then
     for e in pairs(i:GetOpenContainers() or {}) do
      if available(e) then
       local id,x,z=poskey(e);local owner,d=nearestBase(x,z)
       local c=e.replica.container
       if owner and d<=28^2 and c:IsOpenedBy(p) and not busy(c) then
        local rec=memory[id] or {id=id,x=x,z=z,prefab=e.prefab}
        rec.e=e;rec.guid=e.GUID;rec.base=owner.id;refresh(rec,c,S.recipes);memory[id]=rec
       end
      end
     end
    end
   end
   if S.lookup and blueprintbusy() then S.lookup=nil;show("Поиск остановлен • стройка");updateContext(true) end
   if S.lookup and hud() then
    local q=S.lookup
    if GetTime()>=q.untiltime or not available(q.rec.e) then S.lookup=nil;show("Поиск завершён")
    elseif near(q.rec) then
     local c=opened(q.rec)
     if c and not busy(c) then refresh(q.rec,c,S.recipes);S.lookup=nil;show((q.rec.counts[q.n] or 0)>0 and "Найдено: "..q.rec.counts[q.n] or "Предмета уже нет")
     else show("Сундук рядом • открой") end
    else show(direction(q.rec)) end
   end
   return
  end
   -- At most three *confirmed* synchronous host moves per worker tick.
  -- Guests never send another move until the previous native ACK and thus
  -- remain one in flight regardless of latency. Recheck manual state before
  -- every move, even in a host batch.
  local budget=TheWorld.ismastersim and 3 or 1
  for step=1,budget do
   local why
   if not hud() then why="Пауза: чат / меню"
   else
    local x,_,z=p.Transform:GetWorldPosition()
    if S.x and S.z and (x-S.x)^2+(z-S.z)^2>32^2 then why="Вернись к базе"
    else why=interruptReason() end
   end
   if why then pauseWork(why);acknowledge(true);return end
   local i=inv();if not i then pauseWork("Пауза: инвентарь");acknowledge(true);return end
   -- Avoid resuming while a player's own action is still buffered.
   if S.pausedAt then
    local ok,msg=idle(i)
    if not ok then pauseWork(msg);acknowledge(true);return end
    resumeWork()
   end
   if S.pending then
    -- Give inaccessible guest ACK state a bounded chance to reopen the
    -- exact chest before running the timeout. No action may resend a move.
    if not S.world.ismastersim and (not observable(S.pending.src) or not observable(S.pending.dst)) then
     S.pending.recoveryUntil=S.pending.recoveryUntil or GetTime()+26;S.pending.deadline=math.max(S.pending.deadline,S.pending.recoveryUntil)
    end
    if acknowledge(false) then recoverPending();return end
    if not S.active then return end
   end
   if pollOpen() then return end
   local ok,msg=idle(i)
   if not ok then pauseWork(msg);return end
   if not S.ready then S.ready=GetTime()+.10;return end
   if GetTime()<S.ready then return end
   if S.scanqueue then
    if scanstep() then return end
    if S.mode=="scan" then stop("Запомнено: "..S.scanCount..(S.incomplete>0 and " • пропущено "..S.incomplete or " сундуков"));return end
   end
   if S.mode=="unload" then unload(i) elseif S.mode=="sort" then sortstep(i) end
   if not S.active or not TheWorld.ismastersim or not S.pending then return end
   -- Only immediate, two-sided exact native deltas unlock the next host
   -- operation. Delayed ACKs continue through the ordinary next tick.
   if acknowledge() or not S.active then return end
  end
 end
 btnOpen:SetOnClick(openCatalogue)
 unloadQuick:SetOnClick(function()
  local L=p._tkPhone;local modal=rawget(_G,"TK41_UI_MODAL")
  if not hud() or p._tkWarehouse~=S or not S.quickReady or S.active or S.pending or not L or not L.visible or not L.visible._mq4warehouse or modal and modal(p) then return end
  updateContext(true);if S.nearChest then start("unload") end;drawstate()
 end)
 stopQuick:SetOnClick(function()if hud() then stop();drawstate() end end)
 updateContext(true);drawstate()
 S.start=start;S.stop=stop;S.tick=tick;S.updateContext=updateContext
 if TheSim.GetPersistentString then
  TheSim:GetPersistentString("mw_bp_pos",function(ok,data)
   if ok and data and p._tkWarehouse==S and w.inst:IsValid() then for l in data:gmatch("[^\n]+") do local n,x,y=l:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$");if n=="_mq4warehouse" then w:SetPosition(tonumber(x),tonumber(y),0);break end end end
  end)
  TheSim:GetPersistentString("mw_bp_mult",function(ok,data)
   if ok and data and p._tkWarehouse==S and w.inst:IsValid() then for l in data:gmatch("[^\n]+") do local n,m=l:match("^([^=]+)=([%d%.]+)$");if n=="_mq4warehouse" and tonumber(m) then m=math.max(.4,math.min(2.5,tonumber(m)));w.MW_mult=m;w:SetScale(m,m,m);break end end end
  end)
 end
 local function guardedTick()
  local ok,e=pcall(tick)
  if ok then pcall(drawstate) end
  if not ok then
   holdAck(p,"warehouse",S.pending);S.pending=nil;S.stoppedmsg=nil;pcall(stop,"Ошибка склада • проверь сумку")
   setWorker(false)
   if S.task then S.task:Cancel();S.task=nil end
   local report=rawget(_G,"TK_REPORT");if report then report("warehouse",e) else print("Toolkit warehouse: "..tostring(e)) end
  end
 end
 setWorker=function(on)
  if on and not S.workerTask then
   local task;task=p:DoPeriodicTask(.05,function()
    if S.workerTask~=task then return end
    if not current() then S.active=false;S.pending=nil;S.openattempt=nil;setWorker(false);return end
    guardedTick()
    if not S.active and not S.pending then setWorker(false) end
   end,.05);S.workerTask=task
  elseif not on and S.workerTask then
   local task=S.workerTask;S.workerTask=nil;task:Cancel()
  end
 end
 -- Passive observation and UI context are independent from fast acknowledgements.
 -- No 20 Hz task survives when no operation or pending transfer exists.
 S.task=p:DoPeriodicTask(.25,function()
  if not current() then S.active=false;S.pending=nil;S.openattempt=nil;local task=S.task;S.task=nil;if task then task:Cancel() end;setWorker(false);return end
  if not S.active and not S.pending then guardedTick() elseif not S.workerTask then setWorker(true) end
 end,0)
end
return module
