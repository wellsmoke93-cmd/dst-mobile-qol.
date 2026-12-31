-- DST Toolkit 3.9 / native module
-- Smart Warehouse. Native local inventory operations only.
-- Storage data is observed from OPEN containers; never guesses closed chest contents.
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
 local total=0;for _,r in ipairs(items(c)) do if r.n==n then total=total+r.count end end;return total
end
local function busy(c)
 return c and ((c.IsBusy and c:IsBusy()) or (c.classified and c.classified.IsBusy and c.classified:IsBusy()))
end
local function locked(e)
 local i=e.replica and e.replica.inventoryitem
 return not i or (i.IsLockedInSlot and i:IsLockedInSlot()) or tag(e,"irreplaceable") or tag(e,"cursed")
end
local function capacity(c,e)
 if not c or busy(c) or (c.IsReadOnlyContainer and c:IsReadOnlyContainer()) then return 0 end
 if not c:CanTakeItemInSlot(e) then return 0 end
 local room=0;local s=e.replica and e.replica.stackable
 local size=s and ((s.OriginalMaxSize and s:OriginalMaxSize()) or s:MaxSize()) or 1
 local allow=not c.AcceptsStacks or c:AcceptsStacks()
 if not allow and stack(e)>1 then return 0 end
 for k=1,c:GetNumSlots() do
  local old=c:GetItemInSlot(k)
  if c:CanTakeItemInSlot(e,k) then
   if not old then room=room+(allow and size or 1)
   elseif s and allow and old.prefab==e.prefab and old.skinname==e.skinname and old.replica and old.replica.stackable then
    room=room+math.max(0,old.replica.stackable:MaxSize()-stack(old))
   end
  end
 end
 return room
end
local function packcapacity(i,e)
 local bag=i.GetOverflowContainer and i:GetOverflowContainer()
 return capacity(i,e)+capacity(bag,e)
end
local function refresh(rec,c,recipes)
 rec.counts={};rec.cats={};rec.slots={};rec.free=c:GetNumSlots()
 for _,r in ipairs(items(c)) do
  local cat=category(r.e,recipes)
  rec.counts[r.n]=(rec.counts[r.n] or 0)+r.count
  rec.cats[cat]=(rec.cats[cat] or 0)+1
  rec.slots[r.slot]={n=r.n,num=r.count,cat=cat,max=r.e.replica.stackable and r.e.replica.stackable:MaxSize() or 1}
  rec.free=rec.free-1
 end
 rec.seen=true;rec.updated=GetTime()
end
-- Read-only catalogue, inspired by Chest Memory and Ground Chest. Counts
-- come only from snapshots of containers opened by this player.
local function catalogue(records,recipes,filter,dist)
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
      if d<item.dist then item.dist=d;item.rec=rec;item.last=rec.updated end
     end
    end
   end
  end
 end
 local rows={}
 local names=rawget(_G,"STRINGS");names=names and names.NAMES or {}
 for n,item in pairs(by) do item.name=names[n:upper()] or n;rows[#rows+1]=item end
 table.sort(rows,function(a,b) if a.name==b.name then return a.n<b.n end;return a.name<b.name end)
 return rows
end
local function estroom(rec,n,count,max)
 local v=(rec.free or 0)*(max or 1)
 for _,s in pairs(rec.slots or {}) do
  if s.n==n then v=v+math.max(0,s.max-s.num) end
 end
 return v>=(count or 1)
end
local function score(rec,n,cat,count,max)
 if not rec.seen or not estroom(rec,n,count,max) then return -1 end
 if SPECIAL[rec.prefab] and cat~="food" then return -1 end
 if (rec.counts[n] or 0)>0 then return 10000+(rec.counts[n] or 0) end
 local all=0;for _,v in pairs(rec.cats) do all=all+v end
 local same=rec.cats[cat] or 0
 if same>0 and same*2>=all then return 1000+same*10 end
 if (cat=="gold" and rec.cats.gems or cat=="gems" and rec.cats.gold) and all<=3 then return 10 end
 if all==0 then return 500 end
 return -1
end
local function homes(records)
 local volume={};local options={};local cats={}
 for _,r in ipairs(records) do for cat,n in pairs(r.cats or {}) do
  if cat~="unknown" and cat~="personal" then volume[cat]=(volume[cat] or 0)+n;options[cat]=(options[cat] or 0)+1 end
 end end
 for c in pairs(volume) do cats[#cats+1]=c end
 table.sort(cats,function(a,b) if options[a]~=options[b] then return options[a]<options[b] end;if volume[a]==volume[b] then return a<b end;return volume[a]>volume[b] end)
 local used,home={},{}
 for _,cat in ipairs(cats) do
  local best,s
  for _,r in ipairs(records) do if not used[r] and (not SPECIAL[r.prefab] or cat=="food") then
   local n=(r.cats[cat] or 0)*100+((r.free or 0)*3)
   -- Do not choose an ordinary chest over available refrigerated storage.
   if cat=="food" and SPECIAL[r.prefab] then n=n+100000 end
   if not s or n>s then best,s=r,n end
  end end
  if best then used[best]=true;home[cat]=best end
 end
 if not home.gold then home.gold=home.gems end
 if not home.gems then home.gems=home.gold end
 return home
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
  old.active=false
  if old.task then old.task:Cancel() end
  if old.catalogScreen and TheFrontEnd:GetActiveScreen()==old.catalogScreen then TheFrontEnd:PopScreen() end
  if old.root and old.root.inst and old.root.inst:IsValid() then old.root:Kill() end
 end
 p._tkWarehouse=nil;p._mq4warehouse=nil
 if not on then return end
 local key=worldkey()
 local cache=rawget(_G,"TK_WAREHOUSE_CACHE23") or {};rawset(_G,"TK_WAREHOUSE_CACHE23",cache)
 local memory=key and (cache[key] or {}) or {};if key then cache[key]=memory end
 local S={active=false,mode=nil,records={},memory=memory,moved=0,staged={},recipes=craftparts()}
 p._tkWarehouse=S
 local W=require("widgets/widget");local T=require("widgets/text");local B=require("widgets/imagebutton")
 local root=p.HUD:AddChild(W("WarehouseAnchor"));S.root=root
 root:SetHAnchor(ANCHOR_RIGHT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0)
 local w=root:AddChild(W("WarehouseQuick"));w:SetPosition(-185,-170,0);w.MW_bs=1;w._mq4present=true
 p._mq4warehouse=w
 local mark=rawget(_G,"TK_HUD_MARK");if mark then mark(w) end
 local anchor=rawget(_G,"TK_HUD_ANCHOR");if anchor then anchor(root) end
 local function label(parent,x,y,s,wid,h)
  local t=parent:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,h or 19,s));t:SetPosition(x,y,0);t:SetColour(.97,.91,.77,1);t:SetClickable(false)
  if t.SetRegionSize then t:SetRegionSize(wid or 345,(h or 19)+7);t:SetHAlign(ANCHOR_MIDDLE) end
  return t
 end
 -- Like the native inventory/recipe widgets: a short action row and one
 -- compact status line. Do not treat moved item counts as a percent complete.
 local card=rawget(_G,"MQ4_THEME_CARD")
 if card then pcall(card,w,0,4,310,88) end
 local header=label(w,-86,32,"Склад",126,19)
 local counttext=label(w,20,32,"0 сундуков",90,16)
 counttext:SetColour(.84,.77,.62,1)
 local status=label(w,0,-26,"Готово",302,18)
 local statuslast=nil
 local function show(s)
  if S.status~=s then
   S.status=s;status:SetString(s)
   if s:find("Стоп",1,true) or s:find("Ошибка",1,true) or s:find("не подтверждён",1,true) then status:SetColour(1,.53,.42,1)
   elseif s:find("Пауза",1,true) or s:find("Открой",1,true) or s:find("К сундуку",1,true) then status:SetColour(1,.78,.42,1)
   else status:SetColour(.97,.91,.77,1) end
  end
 end
 local buttons={}
 local function drawstate()
  local mode=S.mode
  local n=#S.records
  local head=mode=="scan" and "Сканирование" or mode=="unload" and "Разгрузка" or mode=="sort" and "Сортировка" or "Склад"
  local detail=n.." сундуков"
  if S.active and S.scanqueue then detail=math.max(0,n-#S.scanqueue).."/"..n
  elseif S.active and mode=="unload" then detail="Сложено "..S.moved
  elseif S.active and mode=="sort" and #S.groups>0 then detail=math.min(S.groupindex or 1,#S.groups).."/"..#S.groups.." пар" end
  if S.pending then detail="Жду перенос" end
  local signature=head.."|"..detail.."|"..tostring(S.active).."|"..tostring(S.confirm and GetTime()<S.confirm or false)
  if signature==statuslast then return end;statuslast=signature
  header:SetString(head);counttext:SetString(detail)
  for key,b in pairs(buttons) do
   local active=S.active and key==mode or key=="sort" and S.confirm and GetTime()<S.confirm
   local tint=rawget(_G,"TK_HUD_TINT");local col=rawget(_G,"TK_BUTTON_COLOUR")
   local r,g,bl=active and .75 or 1,active and .88 or 1,active and .57 or 1
   if tint and b.image then tint(w,b.image,r,g,bl,.90,"button") elseif col then col(b,r,g,bl,.90) end
  end
 end
 local function inv() return p.replica.inventory end
 local function hud()
  return ThePlayer==p and TheWorld~=nil and p.HUD and TheFrontEnd:GetActiveScreen()==p.HUD and not rawget(_G,"MW_BP_SCREEN")
 end
 local function stop(msg)
  S.active=false;S.mode=nil;S.target=nil;S.scanqueue=nil;S.lookup=nil;S.nextopen=0;S.ready=nil;S.confirm=nil
  if S.pending then S.stoppedmsg=msg or "Остановлено" end
  local staged=0;for _,v in pairs(S.staged) do staged=staged+v end
  show((msg or "Остановлено")..(staged>0 and " • часть в сумке" or ""))
 end
 local function btn(parent,x,y,width,s,fn,key)
  local b=defaultbutton(parent,B,width,37);b:SetPosition(x,y,0)
  buttons[key]=b
  local tint=rawget(_G,"TK_HUD_TINT");local colour=rawget(_G,"TK_BUTTON_COLOUR")
  if tint and b.image then tint(w,b.image,1,1,1,.90,"button") elseif colour then colour(b,1,1,1,.90) end
  label(b,0,0,s,width-6,20)
  b:SetOnClick(function() if hud() then fn();drawstate() end end)
  return b
 end
 local function available(e)
  return isvalid(e) and STORAGE[e.prefab] and not tag(e,"burnt") and not tag(e,"burning") and not tag(e,"INLIMBO") and e.replica and e.replica.container
 end
 local function opened(rec)
  local c=available(rec.e) and rec.e.replica.container
  return c and c:IsOpenedBy(p) and c
 end
 local function poskey(e)
  local x,_,z=e.Transform:GetWorldPosition()
  return e.prefab..":"..string.format("%.2f:%.2f",x,z),x,z
 end
 local function snapshot()
  local seen={};local found={}
  for _,e in ipairs(TheSim:FindEntities(S.x,0,S.z,28,nil,{"INLIMBO","burnt","burning","NOCLICK"})) do
   if available(e) then
    local id,x,z=poskey(e);local rec=memory[id] or {id=id,x=x,z=z,prefab=e.prefab}
    if rec.e and rec.e~=e then rec.seen=nil;rec.counts=nil;rec.cats=nil;rec.slots=nil end
    memory[id]=rec;rec.e=e
    if not seen[id] then
     seen[id]=true;found[#found+1]=rec
     local c=opened(rec);if c and not busy(c) then refresh(rec,c,S.recipes) end
    end
   end
  end
  table.sort(found,function(a,b) return a.id<b.id end)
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
 local function getCatalogue(filter)
  return catalogue(S.records,S.recipes,filter,function(e) return p:GetDistanceSqToInst(e) end)
 end
 S.getCatalogue=getCatalogue
 local function openCatalogue()
  if not hud() or S.active or S.pending then show("Сначала останови склад");return end
  local x,_,z=p.Transform:GetWorldPosition();S.x,S.z=x,z;snapshot();drawstate()
  local Screen=require("widgets/screen");local I=require("widgets/image")
  local make=rawget(_G,"TK_MAKE_BUTTON");local frame=rawget(_G,"TK_DRAW_FRAME")
  local bind=rawget(_G,"MQ4_ICON_BIND")
  local sc=Class(Screen,function(self)
   Screen._ctor(self,"ToolkitWarehouseCatalogue")
   self.filter=0;self.page=1;self.rows={};self.tabs={}
   local root=self:AddChild(W("CatalogueRoot"));root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_MIDDLE);root:SetScaleMode(SCALEMODE_PROPORTIONAL)
   if frame then frame(root,730,460) else local bg=root:AddChild(I("images/global.xml","square.tex"));bg:ScaleToSize(730,460);bg:SetTint(.10,.075,.05,.97);bg:SetClickable(false) end
   local function button(parent,x,y,wid,h,caption,fn,kind)
    local b=make and make(parent,wid,h,kind or "gold") or defaultbutton(parent,B,wid,h)
    b:SetPosition(x,y,0);local t=label(b,0,0,caption,wid-8,20)
    if kind~="row" then t:SetColour(.17,.11,.06,1) end
    b:SetOnClick(fn);return b,t
   end
   label(root,-100,193,"Содержимое сундуков",420,30)
   button(root,302,194,75,44,"X",function()self:Close()end)
   self.info=label(root,0,154,"Последний осмотр • только ближайшие сундуки",685,19)
   local labels={"Все","Ресурсы","Еда","Огород","Прочее"}
   for i,caption in ipairs(labels) do
    local ix=i-1
    local b=button(root,-274+(i-1)*137,116,132,42,caption,function()self.filter=ix;self.page=1;self:Refresh()end)
    self.tabs[i]=b
   end
   for i=1,6 do
    local idx=i;local x=-177+((i-1)%2)*354;local y=52-math.floor((i-1)/2)*70
    local b=button(root,x,y,340,64,"",function()
     local item=self.rows[idx].item
     if item and item.rec and isvalid(item.rec.e) then
      S.lookup={rec=item.rec,n=item.n,untiltime=GetTime()+30}
      show(direction(item.rec));self:Close()
     end
    end,"row")
    local slot=rawget(_G,"TK_DRAW_IMAGE");if slot then slot(b,"images/hud.xml","equip_slot.tex",-140,0,46,46,{1,1,1,.85}) end
    local icon=bind and bind(b,nil,-140,0,38)
    local title=label(b,-7,14,"",210,21);local detail=label(b,-7,-13,"",215,17)
    detail:SetColour(.80,.73,.60,1)
    local num=label(b,137,0,"",62,23);num:SetColour(1,.83,.49,1)
    self.rows[i]={b=b,title=title,detail=detail,num=num,icon=icon}
   end
   self.prev=button(root,-284,-163,88,44,"‹",function()self.page=self.page-1;self:Refresh()end)
   self.pt=label(root,-180,-163,"",112,19)
   self.next=button(root,-78,-163,88,44,"›",function()self.page=self.page+1;self:Refresh()end)
   self.hint=label(root,130,-163,"Нажми: путь к сундуку",320,19)
   label(root,0,-203,"По памяти; количество может измениться",680,17):SetColour(.82,.71,.53,1)
   self:Refresh()
  end)
  function sc:Close() if TheFrontEnd:GetActiveScreen()==self then TheFrontEnd:PopScreen() end end
  function sc:OnDestroy() if S.catalogScreen==self then S.catalogScreen=nil end;if sc._base.OnDestroy then sc._base.OnDestroy(self) end end
  function sc:OnControl(c,down) if sc._base.OnControl and sc._base.OnControl(self,c,down) then return true end;if not down and c==CONTROL_CANCEL then self:Close();return true end;return false end
  function sc:Refresh()
   local rows=getCatalogue(self.filter);local pages=math.max(1,math.ceil(#rows/6));self.page=math.max(1,math.min(pages,self.page))
   self.pt:SetString(self.page.." / "..pages)
   self.info:SetString(#rows==0 and "Нет записей. Сначала нажми Скан." or (#rows.." видов • "..#S.records.." сундуков рядом"))
   local color=rawget(_G,"TK_BUTTON_COLOUR")
   if color then for i,b in ipairs(self.tabs) do if i==self.filter+1 then color(b,1,1,.76,1) else color(b,.70,.61,.45,1) end end end
   for i,row in ipairs(self.rows) do
    local item=rows[(self.page-1)*6+i];row.item=item
    if item then
     row.b:Show();if type(row.title.SetTruncatedString)=="function" then row.title:SetTruncatedString(item.name,210,48,true) else row.title:SetString(item.name) end;row.num:SetString(tostring(item.count))
     row.detail:SetString(item.chests.." сун. • "..string.format("%.1f",math.sqrt(item.dist)/4).." т.")
     if row.icon then row.icon(item.n) end
    else row.b:Hide() end
   end
  end
  local screen=sc();S.catalogScreen=screen;TheFrontEnd:PushScreen(screen)
 end
 S.openCatalogue=openCatalogue
 local function idle(i)
  local pc=p.components and p.components.playercontroller
  local manual=rawget(_G,"TK_MANUAL_BUSY");if manual and manual(p) then return false,"Пауза: управление" end
  local k=p._mqkitchen;local farm=p._mq7
  if p._mqpause then return false,"Общая пауза" end
  if (k and (k.active or k.options)) or (farm and (farm.tilling or farm.farmoptions or (farm.farmmode or 0)>0)) then return false,"Другая автоматизация" end
  if tag(p,"playerghost") or tag(p,"attack") then return false,"Пауза: бой" end
  local co=p.replica.combat;local e=co and co:GetTarget()
  if isvalid(e) and p:GetDistanceSqToInst(e)<36 and e.replica and e.replica.combat and e.replica.combat:GetTarget()==p then return false,"Пауза: бой" end
  if not pc or not pc:IsEnabled() or pc:IsBusy() or pc:IsDoingOrWorking() or pc.directwalking or pc.dragwalking or pc.placer or pc.deployplacer or p:GetBufferedAction() or tag(p,"moving") then return false,"Пауза: управление" end
  if i:GetActiveItem() or (i.IsHeavyLifting and i:IsHeavyLifting()) or (p.replica.rider and p.replica.rider:IsRiding()) or busy(i) then return false,"Пауза: инвентарь" end
  return true
 end
 local function request(rec)
  if not available(rec.e) then stop("Сундук исчез • просканируй снова");return nil end
  local c=opened(rec);if c then S.openattempt=nil;return c end
  if not near(rec) then S.openattempt=nil;show(direction(rec));return nil end
  if S.nextopen and GetTime()<S.nextopen then return nil end
  local pc=p.components.playercontroller
  local replica=rec.e.replica.container
  if replica.CanBeOpened and not replica:CanBeOpened() then show("Сундук закрыт • открой вручную");return nil end
  if not S.openattempt or S.openattempt.rec~=rec then S.openattempt={rec=rec,count=0} end
  if S.openattempt.count>=2 then show("Открой сундук вручную");return nil end
  S.openattempt.count=S.openattempt.count+1
  local e=rec.e;local left,right
  if pc.GetSceneItemControllerAction then left,right=pc:GetSceneItemControllerAction(e) end
  local a,alt
  if left and left.action==ACTIONS.RUMMAGE and left.target==e then a=left
  elseif right and right.action==ACTIONS.RUMMAGE and right.target==e then a=right;alt=true end
  if not a and pc.GetActionButtonAction then
   local act=pc:GetActionButtonAction(e)
   if act and act.target==e and act.action==ACTIONS.RUMMAGE then
    if pc.ismastersim then pc:DoAction(act)
    elseif pc.RemoteActionButton then pc:RemoteActionButton(act,true) end
    S.nextopen=GetTime()+3;show("Открываю сундук");return nil
   end
  end
  if a then
   if pc.ismastersim then pc:DoAction(a)
   elseif alt and RPC.ControllerAltActionButton then SendRPCToServer(RPC.ControllerAltActionButton,ACTIONS.RUMMAGE.code,e,true,true,ACTIONS.RUMMAGE.mod_name)
   elseif not alt and RPC.ControllerActionButton then SendRPCToServer(RPC.ControllerActionButton,ACTIONS.RUMMAGE.code,e,true,true,ACTIONS.RUMMAGE.mod_name)
   end
  end
  S.nextopen=GetTime()+3;show("Открой сундук • рядом");return nil
 end
 local function sources(i)
  local rows=items(i);local bag=i:GetOverflowContainer()
  for _,r in ipairs(items(bag)) do rows[#rows+1]=r end;return rows
 end
 local function eligible(i)
  local all=sources(i);local count={};local ret={}
  for _,r in ipairs(all) do count[r.n]=(count[r.n] or 0)+r.count end
  for _,r in ipairs(all) do
   if not ispersonal(r,S.recipes) and count[r.n]-r.count>=(RESERVE[r.n] or 0) then
    r.cat=category(r.e,S.recipes);ret[#ret+1]=r;count[r.n]=count[r.n]-r.count
   end
  end
  return ret
 end
 local function preferred(row)
  local best,s
  local st=row.e.replica and row.e.replica.stackable
  local max=st and ((st.OriginalMaxSize and st:OriginalMaxSize()) or st:MaxSize()) or 1
  for _,rec in ipairs(S.records) do if not S.skipped[rec.id] and available(rec.e) then
   local n=score(rec,row.n,row.cat,row.count,max)
   if n>=0 and (not s or n>s) then best,s=rec,n end
  end end
  return best,s
 end
 local function choose(i)
  local weights={}
  for _,row in ipairs(eligible(i)) do
   local r,weight=preferred(row)
   if r then weights[r]=(weights[r] or 0)+weight end
  end
  local target,best
  for _,rec in ipairs(S.records) do local n=weights[rec]
   if n and (not best or n>best) then target,best=rec,n end
  end
  return target
 end
 local function transfer(row,dest,entity,kind,rec)
  local st=row.e.replica and row.e.replica.stackable
  if st and st.OriginalMaxSize and row.count>st:OriginalMaxSize() then return false end
  if busy(row.c) or busy(dest) or locked(row.e) or not row.c.MoveItemFromAllOfSlot or (kind=="stage" and packcapacity(dest,row.e) or capacity(dest,row.e))<row.count then return false end
  if row.c:GetItemInSlot(row.slot)~=row.e then return false end
  local a,b=totals(row.c,row.n),totals(dest,row.n)
  if kind=="stage" then b=b+totals(dest:GetOverflowContainer(),row.n) end
  row.c:MoveItemFromAllOfSlot(row.slot,entity)
  S.pending={src=row.c,dst=dest,n=row.n,a=a,b=b,count=row.count,deadline=GetTime()+6,kind=kind,rec=rec}
  return true
 end
 local function observable(c)
  return c and (not c.inst or isvalid(c.inst)) and (not (c.inst and STORAGE[c.inst.prefab]) or (c:IsOpenedBy(p) and available(c.inst)))
 end
 local function acknowledge()
  local q=S.pending
  if not q then return false end
  if observable(q.src) and observable(q.dst) and not busy(q.src) and not busy(q.dst) then
   local moved=q.a-totals(q.src,q.n)
   local arrived=totals(q.dst,q.n)-q.b
   if q.kind=="stage" then arrived=arrived+totals(q.dst:GetOverflowContainer(),q.n) end
   if moved>0 and moved==arrived and moved<=q.count then
    S.pending=nil;if q.kind~="stage" then S.moved=S.moved+moved end
    if q.kind=="stage" then S.staged[q.n]=(S.staged[q.n] or 0)+moved
    elseif q.kind=="deposit" then S.staged[q.n]=math.max(0,(S.staged[q.n] or 0)-moved) end
    if q.rec then local c=opened(q.rec);if c and not busy(c) then refresh(q.rec,c,S.recipes) end end
    if q.kind=="direct" and S.source then local c=opened(S.source);if c then refresh(S.source,c,S.recipes) end end
    if S.stoppedmsg then local msg=S.stoppedmsg;S.stoppedmsg=nil;stop(msg) end
    return false
   end
  end
  if GetTime()>q.deadline then S.pending=nil;S.stoppedmsg=nil;stop("Стоп: перенос не подтверждён • проверь сумку") end
  return true
 end
 local function start(mode)
  S.lookup=nil
  if S.active then stop("Остановлено");return end
  if S.pending then show("Дождись подтверждения переноса");return end
  local a=p._mq178r;if a and ((a.fishing and a.fishing.active) or (a.forest and a.forest.active)) then show("Сначала останови рыбалку/лес");return end
  if p._mqpause or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) or (p._mq7 and (p._mq7.tilling or p._mq7.farmoptions or (p._mq7.farmmode or 0)>0)) then show("Сначала останови автоматизацию");return end
  for _,n in pairs(S.staged) do if n>0 then show("Сначала разгрузи остаток вручную");S.staged={};return end end
  local x,_,z=p.Transform:GetWorldPosition();S.x,S.z=x,z
  snapshot()
  if #S.records==0 then show("Нет сундуков в радиусе 28 м");return end
  S.active=true;S.confirm=nil;S.mode=mode;S.nextopen=0;S.openattempt=nil;S.ready=nil;S.moved=0;S.skipped={};S.target=nil;S.source=nil;S.home=nil;S.scanqueue={};S.staged={};S.groups={};S.groupindex=1;S.scanCount=0;S.incomplete=0
  for _,r in ipairs(S.records) do
   if mode=="scan" or mode=="sort" or not r.seen or (r.updated and r.updated>GetTime()) then S.scanqueue[#S.scanqueue+1]=r end
  end
  show("Склад • "..#S.records.." сундуков")
 end
 local function scanstep()
  while #S.scanqueue>0 do
   for j=#S.scanqueue,1,-1 do if not available(S.scanqueue[j].e) then table.remove(S.scanqueue,j) end end
   if #S.scanqueue==0 then break end
   -- prefer nearest; already open containers do not force a new open.
   table.sort(S.scanqueue,function(a,b)
    local aa,bb=opened(a)~=nil,opened(b)~=nil
    if aa~=bb then return aa end
    local da,db=p:GetDistanceSqToInst(a.e),p:GetDistanceSqToInst(b.e)
    if da==db then return a.id<b.id end;return da<db
   end)
   local r=S.scanqueue[1]
   if not available(r.e) then table.remove(S.scanqueue,1)
   else
    local c=request(r)
    if not c or busy(c) then return true end
    refresh(r,c,S.recipes);S.scanCount=S.scanCount+1;table.remove(S.scanqueue,1)
   end
  end
  S.scanqueue=nil;return false
 end
 local function unload(i)
  if not S.target then S.target=choose(i);S.nextopen=0 end
  if not S.target then stop("Сложено: "..S.moved.." • запас сохранён");return end
  local r=S.target;local c=request(r)
  if not c or busy(c) then return end
  refresh(r,c,S.recipes)
  local rows=eligible(i)
  for _,row in ipairs(rows) do
   if preferred(row)==r and transfer(row,c,r.e,"unload",r) then show("Сложено: "..S.moved);return end
  end
  S.skipped[r.id]=true;S.target=nil
 end
 local function initgroups()
  S.home=homes(S.records)
  local groups={}
  for _,src in ipairs(S.records) do
   for cat in pairs(src.cats or {}) do
    local dst=S.home[cat]
    if dst and dst~=src then
     local id=src.id..">"..dst.id;local g=groups[id]
     if not g then g={src=src,dst=dst,cats={}};groups[id]=g;S.groups[#S.groups+1]=g end
     g.cats[cat]=true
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
  local function partial(n)
   local len=0;for _,slot in pairs(rec.slots or {}) do if slot.n==n then len=len+math.max(0,slot.max-slot.num) end end;return len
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
  return free>=0 and partial(row.n)+free*max>=(S.staged[row.n] or 0)+row.count
 end
 local function sortstep(i)
  if not S.home then initgroups() end
  local g=S.groups[S.groupindex]
  if not g then stop("Сортировка: "..S.moved..(S.incomplete>0 and " • не всё поместилось" or " • проверь остатки"));return end
  S.source=g.src
  if staged() and g.phase=="deliver" then
   local c=request(g.dst)
   if not c or busy(c) then return end
   for _,row in ipairs(sources(i)) do
    if (S.staged[row.n] or 0)>=row.count and totals(i,row.n)+totals(i:GetOverflowContainer(),row.n)==S.staged[row.n] and transfer(row,c,g.dst.e,"deposit",g.dst) then show("Партия → сундук");return end
   end
   stop("Стоп: нужно место в сундуке");return
  elseif g.phase=="deliver" then
   g.phase=nil;S.nextopen=0;return
  end
  local c=request(g.src)
  if not c or busy(c) then return end
  local any=false
  for _,row in ipairs(items(c)) do
   if g.cats[category(row.e,S.recipes)] and not locked(row.e) and not (SPECIAL[g.src.prefab] and not SPECIAL[g.dst.prefab]) then
    any=true
    if estroom(g.dst,row.n) then
    local d=opened(g.dst)
    if d and not busy(d) then refresh(g.dst,d,S.recipes) end
    if d and transfer(row,d,g.dst.e,"direct",g.dst) then return end
    -- No active item, no dropping or swaps. Stage only a whole stack which fits
    -- in the normal pack and cannot merge into a preexisting personal stack.
    if g.dst.e.replica.container:CanTakeItemInSlot(row.e) and stagefits(g.dst,row) and packcapacity(i,row.e)>=row.count and totals(i,row.n)+totals(i:GetOverflowContainer(),row.n)==(S.staged[row.n] or 0) and transfer(row,i,p,"stage",g.src) then
     show("Партия → сумка");return
    end
    end
   end
  end
  if staged() then g.phase="deliver";S.nextopen=0;return end
  -- No safe move left for this pair; never force a swap into a full chest.
  if any then S.skipped[g.src.id]=true;S.incomplete=S.incomplete+1 end
  S.groupindex=S.groupindex+1;S.nextopen=0
 end
 local function tick()
  if p._tkWarehouse~=S or ThePlayer~=p or not TheWorld then return end
  if S.pending and not S.active then acknowledge();return end
  if not S.active then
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
  if not hud() then stop("Стоп: другое меню");return end
  local i=inv();if not i then stop("Инвентарь недоступен");return end
  if acknowledge() then return end
  local ok,msg=idle(i)
  if not ok then S.ready=nil;show(msg);return end
  if not S.ready then S.ready=GetTime()+.35;return end
  if GetTime()<S.ready then return end
  if S.scanqueue then
   if scanstep() then return end
   if S.mode=="scan" then stop("Запомнено: "..S.scanCount.." сундуков");return end
  end
  if S.mode=="unload" then unload(i) elseif S.mode=="sort" then sortstep(i) end
 end
 local catbtn=defaultbutton(w,B,82,32);catbtn:SetPosition(110,32,0)
 local catText=label(catbtn,0,0,"Список",78,17)
 local tint=rawget(_G,"TK_HUD_TINT");if tint and catbtn.image then tint(w,catbtn.image,1,.93,.72,.90,"button") end
 catbtn:SetOnClick(openCatalogue)
 btn(w,-113,1,72,"Скан",function() start("scan") end,"scan")
 btn(w,-31,1,86,"Склад",function() start("unload") end,"unload")
 btn(w,54,1,78,"Сорт.",function() if S.active then stop("Остановлено") elseif S.confirm and not S.pending and GetTime()<S.confirm then S.confirm=nil;start("sort") else S.confirm=GetTime()+5;show("Сортировка: нажми ещё раз") end end,"sort")
 btn(w,122,1,54,"Стоп",function() stop() end,"stop")
 drawstate()
 S.start=start;S.stop=stop;S.tick=tick
 if TheSim.GetPersistentString then
  TheSim:GetPersistentString("mw_bp_pos",function(ok,data)
   if ok and data and p._tkWarehouse==S and w.inst:IsValid() then for l in data:gmatch("[^\n]+") do local n,x,y=l:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$");if n=="_mq4warehouse" then w:SetPosition(tonumber(x),tonumber(y),0);break end end end
  end)
  TheSim:GetPersistentString("mw_bp_mult",function(ok,data)
   if ok and data and p._tkWarehouse==S and w.inst:IsValid() then for l in data:gmatch("[^\n]+") do local n,m=l:match("^([^=]+)=([%d%.]+)$");if n=="_mq4warehouse" and tonumber(m) then m=math.max(.4,math.min(2.5,tonumber(m)));w.MW_mult=m;w:SetScale(m,m,m);break end end end
  end)
 end
 S.task=p:DoPeriodicTask(.15,function()
  local ok,e=pcall(tick)
  if ok then pcall(drawstate) end
  if not ok then S.pending=nil;S.stoppedmsg=nil;stop("Ошибка склада • проверь сумку");local report=rawget(_G,"TK_REPORT");if report then report("warehouse",e) else print("Toolkit warehouse: "..tostring(e)) end;if S.task then S.task:Cancel();S.task=nil end end
 end,0)
end
return module
