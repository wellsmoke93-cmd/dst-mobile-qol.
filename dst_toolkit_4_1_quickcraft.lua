-- DST Toolkit 4.1 / native module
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
 local S={open=false,category=1,slots={},pending=nil,last=0};p._tkQuickCraft=S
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
  q:SetPosition(x,y,0);q:SetOnClick(fn);local t=title and label(q,0,0,title,a-5,19);return q,t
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
 if frame then frame(panel,660,420) else local z=panel:AddChild(I("images/global.xml","square.tex"));z:ScaleToSize(660,420);z:SetTint(.08,.05,.025,.97);z:SetClickable(false) end
 label(panel,-116,177,"Быстрый крафт",382,31)
 local status=label(panel,0,-176,"Нажми рецепт • один предмет",628,20)
 local function show(s)S.status=s;status:SetString(s)end
 local function hud()return ThePlayer==p and TheWorld~=nil and TheFrontEnd:GetActiveScreen()==p.HUD and not rawget(_G,"MW_BP_SCREEN") and not p:HasTag("playerghost") end
 local function close()S.open=false;panel:Hide()end
 local function reserveManual(seconds) p._tk23ManualUntil=math.max(p._tk23ManualUntil or 0,GetTime()+(seconds or 1.25)) end
 local function conflict()
  local a=p._tkWarehouse;local k=p._mqkitchen;local f=p._mq7;local u=p._mq178r
  return p._mqpause or (a and (a.active or a.pending)) or (k and (k.active or k.options)) or (f and (f.farmoptions or f.tilling or (f.farmmode or 0)>0)) or (u and ((u.fishing and u.fishing.active) or (u.forest and u.forest.active) or (u.heal and u.heal.wait)))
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
 button(panel,277,177,70,44,"X",close,"gold")
 local tabs={}
 for ix,row in ipairs(RECIPES) do
  local id=ix;tabs[ix]=button(panel,-240+(ix-1)*160,120,150,43,row[1],function()S.category=id;refresh()end)
 end
 for ix=1,8 do
  local id=ix;local x=-237+((ix-1)%4)*158;local y=43-math.floor((ix-1)/4)*117
  local q=button(panel,x,y,138,88,nil,function()local row=S.slots[id];if row.item then craft(row.item.n)end end,"slot")
  local set=icon(q,nil,-33,7,53)
  local title=label(q,21,26,"",84,17)
  local info=label(q,27,3,"",79,16)
  local req={}
  for k=1,3 do local bx=-45+(k-1)*45;local f=icon(q,nil,bx,-27,23);local t=label(q,bx+9,-31,"",38,14);req[k]={art=f,text=t} end
  S.slots[ix]={q=q,icon=set,title=title,info=info,req=req}
 end
 local signature
 refresh=function()
  local rows={}
  for j=2,#RECIPES[S.category] do local data=gather(p,RECIPES[S.category][j]);if data then rows[#rows+1]=data end end
  -- Refresh text/icon only when data really changes.
  local v={tostring(S.category)}
  for _,item in ipairs(rows) do v[#v+1]=item.n..tostring(item.ready)..tostring(item.buffered);for _,req in ipairs(item.ingredients) do v[#v+1]=req.n..":"..tostring(req.count)..":"..tostring(req.need)..":"..tostring(req.ok) end end
  local sig=table.concat(v,"|");if signature==sig then return end;signature=sig
  if colour then for j,q in ipairs(tabs) do colour(q,j==S.category and 1 or .72,j==S.category and .87 or .63,j==S.category and .49 or .43,1) end end
  for j,slot in ipairs(S.slots) do
   local item=rows[j];slot.item=item
   if item then
    slot.q:Show();slot.icon(item.product);slot.title:SetString(SHORT[item.n] or item.n)
    slot.info:SetString(item.buffered and "Готово" or item.ready and (item.placer and "Место" or item.prototype and "Наука" or "Крафт") or "Нет")
    slot.info:SetColour(item.ready and .58 or 1,item.ready and .92 or .45,item.ready and .50 or .37,1)
    if colour then colour(slot.q,1,1,1,item.ready and 1 or .65) end
    for k,r in ipairs(slot.req) do local ing=item.ingredients[k];r.art(ing and ing.n or nil);r.text:SetString(ing and (tostring(ing.count or "-").."/"..tostring(ing.need)) or "");r.text:SetColour(ing and ing.ok and .70 or 1,ing and ing.ok and 1 or .47,.46,1) end
   else slot.q:Hide() end
  end
  if #rows==0 then show("Нет изученных рецептов в этой вкладке") elseif not S.pending and S.status=="Нет изученных рецептов в этой вкладке" then show("Нажми рецепт • один предмет") end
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
