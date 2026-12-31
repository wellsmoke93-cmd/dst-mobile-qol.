-- DST Toolkit 4.3 / native module
-- Native recipe shortcuts; no input hooks, no recipe injection, no automatic crafting.
local RECIPES={
 {"Свет","torch","campfire","firepit","lantern","minerhat","lighter"},
 {"Инструменты","axe","pickaxe","shovel","hammer","razor","fishingrod"},
 {"Материалы","rope","boards","cutstone","transistor","papyrus","charcoal"},
 {"Защита","grass_umbrella","strawhat","armorgrass","armorwood","spear","footballhat","backpack"},
}
local SHORT={torch="Факел",campfire="Костёр",firepit="Очаг",lantern="Фонарь",minerhat="Каска",lighter="Зажигалка",axe="Топор",pickaxe="Кирка",shovel="Лопата",hammer="Молот",razor="Бритва",fishingrod="Удочка",rope="Верёвка",boards="Доски",cutstone="Камень",transistor="Деталь",papyrus="Папирус",charcoal="Уголь",grass_umbrella="Зонт",strawhat="Шляпа",armorgrass="Броня",armorwood="Доспех",spear="Копьё",footballhat="Шлем",backpack="Рюкзак"}
local function valid(w) return w and w.inst and w.inst:IsValid() end
local function methods(obj,name,...) if not obj or type(obj[name])~="function" then return nil end;local ok,a,b=pcall(obj[name],obj,...);if ok then return a,b end end
local function recipe(p,n)
 local controls=p.HUD and p.HUD.controls
 local menu=controls and controls.craftingmenu
 local state=methods(menu,"GetRecipeState",n)
 local r=state and state.recipe
 if not r then
  local get=rawget(_G,"GetValidRecipe")
  if get then local ok,v=pcall(get,n);if ok then r=v end end
  if not r then r=(rawget(_G,"AllRecipes") or {})[n] end
 end
 if not r or r.name~=n then return nil end
 return r,state
end
local function gather(p,n)
 local b=p.replica and p.replica.builder;local i=p.replica and p.replica.inventory
 if not b or not i then return nil end
 local r,state=recipe(p,n);if not r then return nil end
 local know=methods(b,"KnowsRecipe",r)==true
 local learn=methods(b,"CanLearn",n)==true
 local tech=methods(b,"GetTechTrees")
 local canproto=false;local proto=rawget(_G,"CanPrototypeRecipe")
 if tech and r.level and proto then local ok,v=pcall(proto,r.level,tech);canproto=ok and v==true end
 local buffered=methods(b,"IsBuildBuffered",n)==true
 local canlearn=learn and canproto
 local free=methods(b,"IsFreeBuildMode")==true
 -- Explicitly refuse hidden, character-locked recipes even when a stale HUD state exists.
 if r.builder_tag and not p:HasTag(r.builder_tag) then return nil end
 if r.builder_skill and not (know or learn) then return nil end
 if not (know or canlearn or buffered or free) then return nil end
 local meta=state and state.meta
 if meta and (meta.build_state=="hide" or meta.hide_due_to_missing_skin) then return nil end
 local ingredients={};local factor=methods(b,"IngredientMod") or 1
 for _,v in ipairs(r.ingredients or {}) do
  local amount=math.max(1,(rawget(_G,"RoundBiasedUp") or function(a)return math.floor(a+.5)end)(v.amount*factor))
  local has,count=methods(i,"Has",v.type,amount,true)
  ingredients[#ingredients+1]={n=v.type,need=amount,count=type(count)=="number" and count or nil,ok=has==true}
 end
 for _,v in ipairs(r.character_ingredients or {}) do
  local has,count=methods(b,"HasCharacterIngredient",v)
  ingredients[#ingredients+1]={n=v.type,need=v.amount,count=count,ok=has==true}
 end
 for _,v in ipairs(r.tech_ingredients or {}) do
  local has,count=methods(b,"HasTechIngredient",v)
  ingredients[#ingredients+1]={n=v.type,need=v.amount,count=count,ok=has==true}
 end
 local has=methods(b,"HasIngredients",r)
 if has==nil then has=methods(b,"CanBuild",r.name) end
 local allowed=buffered or has==true
 -- A recipe requiring a placement cursor must use the native menu action.
 if r.placer and type(rawget(_G,"DoRecipeClick"))~="function" then allowed=false end
 return {r=r,n=n,product=r.product or n,ingredients=ingredients,ready=allowed,buffered=buffered,prototype=not know and canlearn,placer=r.placer~=nil}
end
return function(on)
 local p=assert(ThePlayer,"Войди в мир")
 local old=p._tkQuickCraft
 if old then if old.task then old.task:Cancel() end;if valid(old.panel) then old.panel:Kill() end;if valid(old.root) then old.root:Kill() end end
 p._tkQuickCraft=nil;p._mq4quickcraft=nil
 if not on then return end
 local S={open=false,category=1,page=1,slots={},pending=nil,last=0};p._tkQuickCraft=S
 local W=require("widgets/widget");local B=require("widgets/imagebutton");local I=require("widgets/image");local T=require("widgets/text")
 local root=p.HUD:AddChild(W("QuickCraftAnchor"));S.root=root
 root:SetHAnchor(ANCHOR_LEFT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0)
 local w=root:AddChild(W("QuickCraftLauncher"));w:SetPosition(110,-285,0);w.MW_bs=1;w._mq4present=true;p._mq4quickcraft=w
 local mark=rawget(_G,"TK_HUD_MARK");if mark then mark(w) end
 local anchor=rawget(_G,"TK_HUD_ANCHOR");if anchor then anchor(root) end
 local bind=rawget(_G,"MQ4_ICON_BIND");local frame=rawget(_G,"TK_DRAW_FRAME");local make=rawget(_G,"TK_MAKE_BUTTON");local colour=rawget(_G,"TK_BUTTON_COLOUR")
 local function label(parent,x,y,s,width,h)
  local t=parent:AddChild(T(CHATFONT or NUMBERFONT,h or 20,s));t:SetPosition(x,y,0);t:SetColour(.97,.90,.70,1);t:SetClickable(false)
  if width and t.SetRegionSize then t:SetRegionSize(width,(h or 20)+9);t:SetHAlign(ANCHOR_MIDDLE) end;return t
 end
 local function button(parent,x,y,a,b,title,fn,kind)
  local q
  if make then q=make(parent,a,b,kind or "row") else q=parent:AddChild(B("images/hud.xml","inv_slot.tex","inv_slot.tex","inv_slot.tex")) end
  local fix=rawget(_G,"TK_FIX_BUTTON");if fix then fix(q,a,b) else q.scale_on_focus=false;q.move_on_click=false;if q.ForceImageSize then q:ForceImageSize(a,b) else q.image:ScaleToSize(a,b) end end
  q:SetPosition(x,y,0);q:SetOnClick(fn);local t=title and label(q,0,0,title,a-10,27);return q,t
 end
 local function icon(parent,n,x,y,size,tag)
  if bind then return bind(parent,n,x,y,size,tag) end
  local t=label(parent,x,y,tag or "",size+8,15)
  return function(v)t:SetString(v and (SHORT[v] or v:sub(1,8)) or "")end
 end
 local launcher=button(w,0,0,72,72,nil,function()end,"slot");icon(launcher,"axe",0,3,46,"Крафт")
 label(w,0,-47,"Крафт",140,19)
 local panel=p.HUD:AddChild(W("QuickCraftPanel"));S.panel=panel
 panel:SetHAnchor(ANCHOR_MIDDLE);panel:SetVAnchor(ANCHOR_MIDDLE);panel:SetScaleMode(SCALEMODE_PROPORTIONAL);panel:SetPosition(0,0,0);panel:Hide()
 -- Draw opaque, dark readable plates independently of the game's light
 -- inventory button texture. The background cannot wash out text in daylight.
 local function plate(parent,x,y,a,b,r,g,bl,alpha)
  local z=parent:AddChild(I("images/global.xml","square.tex"));z:SetPosition(x,y,0);z:ScaleToSize(a,b);z:SetTint(r,g,bl,alpha or 1);z:SetClickable(false);return z
 end
 if frame then frame(panel,920,520) end
 plate(panel,0,0,902,502,.095,.065,.037,1)
 label(panel,-180,221,"Быстрый крафт",500,39)
 local status=label(panel,0,-227,"",870,28)
 local function show(s)
  S.status=s;status:SetString(s)
  if s:find("Не",1,true) or s:find("нет",1,true) or s:find("останови",1,true) then status:SetColour(1,.79,.43,1) else status:SetColour(1,.96,.85,1) end
 end
 show("Выбери рецепт • один предмет за нажатие")
 local function hud()local m=rawget(_G,"TK43_NATIVE_MODAL");return (not m or not m(p)) and ThePlayer==p and TheWorld~=nil and TheFrontEnd:GetActiveScreen()==p.HUD and not rawget(_G,"MW_BP_SCREEN") and not p:HasTag("playerghost") end
 local function close()S.open=false;panel:Hide()end
 local function reserveManual(seconds) p._tk23ManualUntil=math.max(p._tk23ManualUntil or 0,GetTime()+(seconds or 1.25)) end
 local function conflict()
  local a=p._tkWarehouse;local k=p._mqkitchen;local f=p._mq7;local u=p._mq178r
  return (a and (a.active or a.pending)) or (k and (k.active or k.options)) or (f and (f.farmoptions or f.tilling or (f.farmmode or 0)>0)) or (u and ((u.fishing and u.fishing.active) or (u.forest and u.forest.active) or (u.heal and u.heal.wait)))
 end
 local function ready()
  if not hud() or not S.open or conflict() then return false,"Сначала останови другую команду" end
  local pc=p.components and p.components.playercontroller;local b=p.replica and p.replica.builder;local inv=p.replica and p.replica.inventory
  if not pc or not b or not inv or methods(pc,"IsEnabled")==false or methods(pc,"IsBusy")==true or methods(pc,"IsDoingOrWorking")==true or pc.placer or pc.deployplacer or pc.directwalking or pc.dragwalking or p:HasTag("moving") or p:HasTag("attack") or methods(p,"GetBufferedAction") or methods(inv,"GetActiveItem") or methods(inv,"IsHeavyLifting")==true or methods(b,"IsBusy")==true then return false,"Заверши текущее действие" end
  return true
 end
 local function refresh() end
 local function craft(n)
  local ok,msg=ready();if not ok then show(msg);return false end
  if S.pending then show("Жду предыдущий крафт");return false end
  local item=gather(p,n);if not item or not item.ready then show("Рецепт недоступен или нет ресурсов");refresh();return false end
  local b=p.replica.builder;local inv=p.replica.inventory
  local skin=methods(rawget(_G,"Profile"),"GetLastUsedSkinForItem",item.r.name)
  local _,before=methods(inv,"Has",item.product,1,true)
  local click=rawget(_G,"DoRecipeClick")
  -- Hold the UI reservation until native inventory acknowledgement or timeout;
  -- never retry or automatically craft.
  reserveManual(1.25)
  S.pending={n=n,product=item.product,before=before,deadline=GetTime()+4,placer=item.placer}
  local good,stay,err
  if type(click)=="function" then
   -- Base game's menu decision handles prototype, buffered build, and placement.
   good,stay,err=pcall(click,p,item.r,skin)
  elseif not item.placer and b.MakeRecipeFromMenu then good,stay=pcall(b.MakeRecipeFromMenu,b,item.r,skin)
  else good=false end
  if not good or err~=nil then S.pending=nil;show("Не удалось открыть рецепт");return false end
  if item.placer then close();return true end
  show("Запрос: "..(SHORT[n] or n));return true
 end
 local closeBtn,closeText=button(panel,352,221,190,53,"Закрыть",close,"gold")
 closeText:SetColour(.14,.08,.035,1)
 local tabs={};local TAB={}
 for ix,row in ipairs(RECIPES) do
  local id=ix;local q=button(panel,-333+(ix-1)*222,155,211,50,nil,function()S.category=id;S.page=1;refresh()end)
  local bg=plate(q,0,0,204,44,.20,.14,.08,1)
  local txt=label(q,0,0,row[1],200,28);txt:SetColour(1,.96,.85,1)
  tabs[ix]=q;TAB[ix]={bg=bg,txt=txt}
 end
 -- Four large recipe rows rather than eight tiny inventory cards.
 -- Each entire row is a single explicit touch target; no nested click handlers.
 for ix=1,4 do
  local id=ix;local x=-222+((ix-1)%2)*444;local y=56-math.floor((ix-1)/2)*140
  local q=button(panel,x,y,424,128,nil,function()local row=S.slots[id];if row.item then craft(row.item.n)end end,"row")
  plate(q,0,0,420,124,.41,.29,.15,1)
  local bg=plate(q,0,0,414,118,.13,.09,.05,1)
  plate(q,-158,0,98,106,.31,.22,.115,1)
  plate(q,-158,0,92,100,.18,.12,.07,1)
  local set=icon(q,nil,-158,3,78)
  local title=label(q,-10,34,"",196,30);title:SetColour(1,.96,.83,1)
  local badge=plate(q,132,34,132,42,.35,.23,.095,1)
  local info=label(q,132,34,"",128,25)
  local req={}
  for k=1,3 do
   local bx=-63+(k-1)*106
   local f=icon(q,nil,bx-17,-27,34)
   local t=label(q,bx+25,-27,"",66,25)
   req[k]={art=f,text=t}
  end
  S.slots[ix]={q=q,bg=bg,badge=badge,icon=set,title=title,info=info,req=req}
 end
 local prev,prevText=button(panel,-329,-165,170,55,"< Назад",function()S.page=math.max(1,S.page-1);refresh()end,"gold")
 prevText:SetColour(.14,.08,.035,1)
 local pageText=label(panel,0,-165,"1 / 1",230,30)
 local nextBtn,nextText=button(panel,329,-165,170,55,"Далее >",function()S.page=S.page+1;refresh()end,"gold")
 nextText:SetColour(.14,.08,.035,1)
 S.tabs=tabs;S.prev=prev;S.next=nextBtn;S.pageText=pageText;S.closeBtn=closeBtn
 local signature
 refresh=function()
  local rows={}
  for j=2,#RECIPES[S.category] do local data=gather(p,RECIPES[S.category][j]);if data then rows[#rows+1]=data end end
  -- Refresh text/icon only when data really changes.
  local pages=math.max(1,math.ceil(#rows/4));S.page=math.max(1,math.min(pages,S.page))
  local v={tostring(S.category),tostring(S.page)}
  for _,item in ipairs(rows) do v[#v+1]=item.n..tostring(item.ready)..tostring(item.buffered);for _,req in ipairs(item.ingredients) do v[#v+1]=req.n..":"..tostring(req.count)..":"..tostring(req.need)..":"..tostring(req.ok) end end
  local sig=table.concat(v,"|");if signature==sig then return end;signature=sig
  pageText:SetString(S.page.." / "..pages)
  if S.page>1 then prev:Show() else prev:Hide() end
  if S.page<pages then nextBtn:Show() else nextBtn:Hide() end
  for j,t in ipairs(TAB) do
   local selected=j==S.category
   t.bg:SetTint(selected and .86 or .20,selected and .67 or .14,selected and .36 or .08,1)
   t.txt:SetColour(selected and .13 or 1,selected and .08 or .96,selected and .035 or .85,1)
  end
  for j,slot in ipairs(S.slots) do
   local item=rows[(S.page-1)*4+j];slot.item=item
   if item then
    slot.q:Show();slot.icon(item.product);slot.title:SetString(SHORT[item.n] or item.n)
    slot.info:SetString(item.buffered and "Место" or item.ready and (item.placer and "Место" or item.prototype and "Наука" or "Создать") or "Нет рес.")
    -- Gold/olive action badge versus solid rust badge; text remains light and
    -- legible in both states. Never tint the entire recipe row pale.
    if item.ready then slot.badge:SetTint(.27,.40,.17,1);slot.info:SetColour(1,1,.88,1)
    else slot.badge:SetTint(.39,.17,.08,1);slot.info:SetColour(1,.92,.78,1) end
    for k,r in ipairs(slot.req) do
     local ing=item.ingredients[k];r.art(ing and ing.n or nil)
     r.text:SetString(ing and (tostring(ing.count or "-").."/"..tostring(ing.need)) or "")
     if ing and ing.ok then r.text:SetColour(.84,1,.72,1) else r.text:SetColour(1,.77,.45,1) end
    end
   else slot.q:Hide() end
  end
  if #rows==0 then show("Нет изученных рецептов в этой вкладке") elseif not S.pending and S.status=="Нет изученных рецептов в этой вкладке" then show("Выбери рецепт • один предмет за нажатие") end
 end
 launcher:SetOnClick(function()
  if not hud() then return end
  if S.open then close() else S.open=true;reserveManual(1.25);panel:Show();signature=nil;refresh() end
 end)
 S.refresh=refresh;S.close=close;S.craft=craft
 S.task=p:DoPeriodicTask(.35,function()
  if p._tkQuickCraft~=S or not valid(w) then return end
  local ok,err=pcall(function()
   if S.open and not hud() then close() end
   if S.pending then
    local q=S.pending;local inv=p.replica and p.replica.inventory;local b=p.replica and p.replica.builder
    local _,n=methods(inv,"Has",q.product,1,true)
    if (type(q.before)=="number" and type(n)=="number" and n>q.before) or (q.placer and methods(b,"IsBuildBuffered",q.n)==true) then S.pending=nil;show("Готово")
    elseif GetTime()>=q.deadline then S.pending=nil;show(q.placer and "Размести вручную" or "Проверь инвентарь") end
   end
   if S.open or S.pending then reserveManual(.65) end
   if S.open then refresh() end
  end)
  if not ok then close();S.pending=nil;local r=rawget(_G,"TK_REPORT");if r then r("quickcraft",err) else print(err) end;S.task:Cancel();S.task=nil end
 end,0)
 if TheSim.GetPersistentString then
  TheSim:GetPersistentString("mw_bp_pos",function(ok,data)if ok and data and p._tkQuickCraft==S and valid(w) then for line in data:gmatch("[^\n]+") do local n,x,y=line:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$");if n=="_mq4quickcraft" and tonumber(x) and tonumber(y) then w:SetPosition(tonumber(x),tonumber(y),0);break end end end end)
  TheSim:GetPersistentString("mw_bp_mult",function(ok,data)if ok and data and p._tkQuickCraft==S and valid(w) then for line in data:gmatch("[^\n]+") do local n,m=line:match("^([^=]+)=([%d%.]+)$");if n=="_mq4quickcraft" and tonumber(m) then m=math.max(.4,math.min(2.5,tonumber(m)));w.MW_mult=m;w:SetScale(m,m,m);break end end end end)
 end
end
