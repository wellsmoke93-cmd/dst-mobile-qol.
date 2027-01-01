-- DST Toolkit 4.6.2 / native module
local function actionLocked(p,owner)
 local f=rawget(_G,"TK_ACTION_LOCKED");return type(f)=="function" and f(p,owner) or false
end
local function holdAck(p,owner,q,done)
 local f=rawget(_G,"TK_HOLD_ACK");if type(f)=="function" then f(p,owner,q,done) end
end
-- Native recipe shortcuts; no input hooks, no recipe injection, no automatic crafting.
local RECIPES={
 {"Свет","torch","campfire","firepit","lantern","minerhat","lighter","heatrock","umbrella"},
 {"Инструменты","axe","pickaxe","shovel","hammer","razor","fishingrod","bugnet","trap","birdtrap","farm_hoe","wateringcan","farm_plow_item"},
 {"Материалы","rope","boards","cutstone","transistor","papyrus","charcoal","fence_item","fence_gate_item","treasurechest"},
 {"Защита","grass_umbrella","strawhat","armorgrass","armorwood","spear","footballhat","backpack","healingsalve","bandage","winterhat","rainhat"},
}
local SHORT={torch="Факел",campfire="Костёр",firepit="Очаг",lantern="Фонарь",minerhat="Каска",lighter="Зажигалка",axe="Топор",pickaxe="Кирка",shovel="Лопата",hammer="Молот",razor="Бритва",fishingrod="Удочка",rope="Верёвка",boards="Доски",cutstone="Камень",transistor="Деталь",papyrus="Папирус",charcoal="Уголь",grass_umbrella="Зонт",strawhat="Шляпа",armorgrass="Броня",armorwood="Доспех",spear="Копьё",footballhat="Шлем",backpack="Рюкзак",heatrock="Термокамень",umbrella="Зонт",bugnet="Сачок",trap="Ловушка",birdtrap="Клетка птиц",farm_hoe="Мотыга",wateringcan="Лейка",farm_plow_item="Плуг",fence_item="Забор",fence_gate_item="Ворота",treasurechest="Сундук",healingsalve="Мазь",bandage="Повязка",winterhat="Шапка",rainhat="От дождя"}
local function valid(w) return w and w.inst and w.inst:IsValid() end
local function methods(obj,name,...) if not obj or type(obj[name])~="function" then return nil end;local ok,a,b=pcall(obj[name],obj,...);if ok then return a,b end end
local function recipe(p,n)
 local controls=p.HUD and p.HUD.controls
 local menu=controls and controls.craftingmenu
 local state=methods(menu,"GetRecipeState",n)
 local r=state and state.recipe
 if not r then
  local get=rawget(_G,"GetValidRecipe")
  if get then local ok,v=pcall(get,n);if not ok or not v then return nil end;r=v
  else r=(rawget(_G,"AllRecipes") or {})[n] end
 end
 if not r or r.name~=n then return nil end
 return r,state
end
local function context(p)
 local b=p.replica and p.replica.builder;local i=p.replica and p.replica.inventory
 if not b or not i then return nil end
 return {b=b,i=i,tech=methods(b,"GetTechTrees"),free=methods(b,"IsFreeBuildMode")==true}
end
local function readiness(row,ctx)
 local b,r=ctx.b,row.r
 local has=methods(b,"HasIngredients",r)
 if has==nil then has=methods(b,"CanBuild",r.name) end
 row.ready=row.buffered or has==true
 if row.placer and type(rawget(_G,"DoRecipeClick"))~="function" then row.ready=false end
end
local function gather(p,n,ctx,visibilityOnly)
 ctx=ctx or context(p);if not ctx then return nil end
 local b=ctx.b
 local r,state=recipe(p,n);if not r then return nil end
 local know=methods(b,"KnowsRecipe",r)==true
 local learn=not know and methods(b,"CanLearn",n)==true
 local tech=ctx.tech
 local canproto=false;local proto=rawget(_G,"CanPrototypeRecipe")
 if learn and tech and r.level and proto then local ok,v=pcall(proto,r.level,tech);canproto=ok and v==true end
 local buffered=methods(b,"IsBuildBuffered",n)==true
 local canlearn=learn and canproto
 local free=ctx.free
 -- Explicitly refuse hidden, character-locked recipes even when a stale HUD state exists.
 if r.builder_tag and not p:HasTag(r.builder_tag) then return nil end
 if r.builder_skill and not (know or learn) then return nil end
 if not (know or canlearn or buffered or free) then return nil end
 local meta=state and state.meta
 if meta and (meta.build_state=="hide" or meta.hide_due_to_missing_skin) then return nil end
 local row={r=r,n=n,product=r.product or n,buffered=buffered,prototype=not know and canlearn,placer=r.placer~=nil}
 if not visibilityOnly then readiness(row,ctx) end
 return row
end
-- Per-ingredient quantities are displayed only for the selected recipe.
-- Other cells show native HasIngredients; scanning every possible
-- recipe's resource counts just to redraw one detail pane is unnecessary.
local function details(row,ctx)
 local r,b,i=row.r,ctx.b,ctx.i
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
 row.ingredients=ingredients
end
return function(on)
 local p=assert(ThePlayer,"Войди в мир")
 local old=p._tkQuickCraft
 if old then if old.task then old.task:Cancel() end;if valid(old.panel) then old.panel:Kill() end;if valid(old.root) then old.root:Kill() end end
 p._tkQuickCraft=nil;p._mq4quickcraft=nil
 if not on then return end
 local S={open=false,category=1,page=1,slots={},pending=nil,last=0,world=TheWorld,hud=p.HUD};p._tkQuickCraft=S
 local oldAck=p._tkQuickCraftPendingAck
 if oldAck and oldAck.world==S.world and oldAck.hud==S.hud and GetTime()<oldAck.deadline then S.pending=oldAck else p._tkQuickCraftPendingAck=nil end
 local function clear(q)
  if S.pending==q then S.pending=nil end
  if p._tkQuickCraftPendingAck==q then p._tkQuickCraftPendingAck=nil end
 end
 local W=require("widgets/widget");local B=require("widgets/imagebutton");local I=require("widgets/image");local T=require("widgets/text")
 local root=p.HUD:AddChild(W("QuickCraftAnchor"));S.root=root
 root:SetHAnchor(ANCHOR_LEFT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0)
 local w=root:AddChild(W("QuickCraftLauncher"));w:SetPosition(110,-285,0);w.MW_bs=1;w._mq4present=true;p._mq4quickcraft=w
 local mark=rawget(_G,"TK_HUD_MARK");if mark then mark(w) end
 local anchor=rawget(_G,"TK_HUD_ANCHOR");if anchor then anchor(root) end
 local bind=rawget(_G,"MQ4_ICON_BIND");local frame=rawget(_G,"TK_DRAW_FRAME");local make=rawget(_G,"TK_MAKE_BUTTON");local colour=rawget(_G,"TK_BUTTON_COLOUR")
 local function write(w,v)if w._tkText~=v then w._tkText=v;w:SetString(v) end end
 local function vis(w,on)if w._tkShown~=on then w._tkShown=on;if on then w:Show() else w:Hide() end end end
 local function paint(w,r,g,b,a)
  local c=w._tkPaint
  if not c or c[1]~=r or c[2]~=g or c[3]~=b or c[4]~=a then w._tkPaint={r,g,b,a};w:SetColour(r,g,b,a) end
 end
 local function buttonTint(w,r,g,b,a)
  if not colour then return end
  local c=w._tkButtonTint
  if not c or c[1]~=r or c[2]~=g or c[3]~=b or c[4]~=a then w._tkButtonTint={r,g,b,a};colour(w,r,g,b,a) end
 end
 local function iconValue(row,set,v)
  if not row._iconSet or row._iconValue~=v then row._iconSet=true;row._iconValue=v;set(v) end
 end
 local function label(parent,x,y,s,width,h)
  local styled=rawget(_G,"TK_HUD_TEXT");if styled then return styled(parent,CHATFONT or NUMBERFONT,h or 20,s,x,y,width)end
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
 local launcherText=label(w,0,-47,"Крафт",140,19)
 local repeatNative,repeatLabel=button(w,82,0,108,66,"Повтор",function()end,"gold")
 repeatLabel:SetPosition(0,-16,0);if repeatLabel.SetFontSize then repeatLabel:SetFontSize(18) end
 local repeatArt=icon(repeatNative,nil,0,10,38)
 repeatNative:Hide()
 local panel=p.HUD:AddChild(W("QuickCraftPanel"));S.panel=panel
 panel:SetHAnchor(ANCHOR_MIDDLE);panel:SetVAnchor(ANCHOR_MIDDLE);panel:SetScaleMode(SCALEMODE_PROPORTIONAL);panel:SetPosition(0,0,0);panel:Hide()
 -- Draw opaque, dark readable plates independently of the game's light
 -- inventory button texture. The background cannot wash out text in daylight.
 local function plate(parent,x,y,a,b,r,g,bl,alpha)
  local z=parent:AddChild(I("images/global.xml","square.tex"));z:SetPosition(x,y,0);z:ScaleToSize(a,b);z:SetTint(r,g,bl,alpha or 1);z:SetClickable(false);return z
 end
 if frame then frame(panel,900,520) else plate(panel,0,0,900,520,.095,.065,.037,1) end
 local draw=rawget(_G,"TK_DRAW_IMAGE");local has=rawget(_G,"TK_HAS_ASSET");local atlas=rawget(_G,"CRAFTING_ATLAS") or "images/crafting_menu.xml"
 local function asset(a,t) return has and has(a,t) end
 local function nativeSlot(parent,x,y,a,b,filter,fn)
  local base=filter and "filterslot_frame.tex" or "slot_frame.tex"
  local foc=filter and "filterslot_frame_highlight.tex" or "slot_frame_highlight.tex"
  local aa,tt,ff=atlas,base,asset(atlas,foc) and foc or base
  if not asset(aa,tt) then aa,tt,ff="images/hud.xml","inv_slot.tex","inv_slot.tex" end
  local q=parent:AddChild(B(aa,tt,ff,tt));local fix=rawget(_G,"TK_FIX_BUTTON")
  if fix then fix(q,a,b) else q.scale_on_focus=false;q.move_on_click=false;if q.ForceImageSize then q:ForceImageSize(a,b) else q.image:ScaleToSize(a,b) end end
  q:SetPosition(x,y,0);q:SetOnClick(fn);q:SetClickable(true)
  local t=filter and "filterslot_bg.tex" or "slot_bg.tex";local bg
  if draw then bg=draw(q,atlas,t,0,0,a-10,b-10) end
  if not bg then bg=plate(q,0,0,a-10,b-10,.20,.14,.08,1) end
  return q,bg
 end
 local function setBg(bg,tex,dim,ready)
  if bg._tkTexture==tex and bg._tkDimension==dim and bg._tkReady==ready then return end
  bg._tkTexture,bg._tkDimension,bg._tkReady=tex,dim,ready
  if bg.SetTexture and asset(atlas,tex) then local ok=pcall(function()bg:SetTexture(atlas,tex);bg:ScaleToSize(dim,dim)end);if ok then bg:SetTint(1,1,1,1);return end end
  bg:SetTint(ready and .29 or .34,ready and .38 or .18,ready and .19 or .09,1)
 end
 if draw then draw(panel,atlas,"horizontal_bar.tex",0,185,860,12);draw(panel,atlas,"horizontal_bar.tex",255,-84,300,9) end
 label(panel,-120,221,"Быстрый крафт",500,37)
 local status=label(panel,0,-227,"",870,28)
 local function show(s)
  if S.status==s then return end
  S.status=s;write(status,s)
  if s:find("Не",1,true) or s:find("нет",1,true) or s:find("останови",1,true) then paint(status,1,.79,.43,1) else paint(status,1,.96,.85,1) end
 end
 show("Выбери предмет, затем нажми Создать")
 local function current()return ThePlayer==p and TheWorld==S.world and p.HUD==S.hud and p._tkQuickCraft==S end
 local function hud()local m=rawget(_G,"TK43_NATIVE_MODAL");return current() and (not m or not m(p)) and TheFrontEnd:GetActiveScreen()==S.hud and not rawget(_G,"MW_BP_SCREEN") and not p:HasTag("playerghost") end
 local function close()S.open=false;panel:Hide()end
 local function reserveManual(seconds) p._tk23ManualUntil=math.max(p._tk23ManualUntil or 0,GetTime()+(seconds or 1.25)) end
 local function conflict()
  local a=p._tkWarehouse;local k=p._mqkitchen;local f=p._mq7;local u=p._mq178r
  return (p._tkGround and (p._tkGround.pending or p._tkGround.queued)) or (p._tkBlueprint and (p._tkBlueprint.active or p._tkBlueprint.pending)) or (a and (a.active or a.pending)) or (k and (k.active or k.options)) or (f and (f.farmPending or f.farmoptions or f.tilling or (f.farmmode or 0)>0)) or (u and ((u.fishing and u.fishing.active) or (u.forest and u.forest.active) or (u.heal and u.heal.wait)))
 end
 local function ready(direct)
  if actionLocked(p,"quickcraft") then return false,"Жду подтверждение действия" end
  local ext=rawget(_G,"TK_EXTERNAL_CONTAINER_OPEN");if ext and ext(p) then return false,"Закрой контейнер" end
  if not hud() or (not direct and not S.open) or conflict() then return false,"Сначала останови другую команду" end
  local pc=p.components and p.components.playercontroller;local b=p.replica and p.replica.builder;local inv=p.replica and p.replica.inventory
  if not pc or not b or not inv or methods(pc,"IsEnabled")==false or methods(pc,"IsBusy")==true or methods(pc,"IsDoingOrWorking")==true or pc.placer or pc.deployplacer or pc.directwalking or pc.dragwalking or p:HasTag("moving") or p:HasTag("attack") or methods(p,"GetBufferedAction") or methods(inv,"GetActiveItem") or methods(inv,"IsHeavyLifting")==true or methods(b,"IsBusy")==true then return false,"Заверши текущее действие" end
  return true
 end
 local function refresh() end
 local function craft(n,direct)
  local ok,msg=ready(direct);if not ok then show(msg);return false end
  if S.pending then show("Жду предыдущий крафт");return false end
  local item=gather(p,n);if not item or not item.ready or direct and (item.placer or item.prototype) then show("Рецепт недоступен или нет ресурсов");refresh();return false end
  local b=p.replica.builder;local inv=p.replica.inventory
  local skin=methods(rawget(_G,"Profile"),"GetLastUsedSkinForItem",item.r.name)
  local _,before=methods(inv,"Has",item.product,1,false)
  local click=rawget(_G,"DoRecipeClick")
  -- Hold the UI reservation until native inventory acknowledgement or timeout;
  -- never retry or automatically craft.
  reserveManual(1.25)
  local q={n=n,product=item.product,before=before,deadline=GetTime()+4,placer=item.placer,world=S.world,hud=S.hud}
  S.pending=q;p._tkQuickCraftPendingAck=q
  local good,stay,err
  if type(click)=="function" then
   -- Base game's menu decision handles prototype, buffered build, and placement.
   good,stay,err=pcall(click,p,item.r,skin)
  elseif not item.placer and b.MakeRecipeFromMenu then good,stay=pcall(b.MakeRecipeFromMenu,b,item.r,skin)
  else clear(q);show("Не удалось открыть рецепт");return false end
  -- A thrown callback can already have issued the native craft. Do not
  -- erase its ACK and permit another tap to replay it until timeout.
  if not good then show("Запрос не подтверждён");return false end
  if err~=nil then clear(q);show("Не удалось открыть рецепт");return false end
  if item.placer then close();return true end
  show("Запрос: "..(SHORT[n] or n));return true
 end
 local function lastRecipe()
  local q=p._tkLastCraft
  return q and q.world==S.world and q.hud==S.hud and q.n
 end
 local repeatHeader,repeatHeaderText=button(panel,206,221,146,52,"Повтор",function()
  local n=lastRecipe();if n and S.open then craft(n,true);refresh() end
 end,"gold")
 local function refreshRepeat()
  local n=lastRecipe();local visible=n~=nil
  if S.repeatName==n and S.repeatVisible==visible then return end
  S.repeatName=n;S.repeatVisible=visible
  vis(repeatHeader,visible);vis(repeatNative,visible)
  if visible then
   local short=SHORT[n] or n;write(repeatHeaderText,"Повтор");write(repeatLabel,"Повтор");repeatArt(n)
   launcher:SetPosition(-55,0,0);launcherText:SetPosition(-55,-47,0);repeatNative:SetPosition(44,0,0);w._tkVisualSize={250,112}
  else launcher:SetPosition(0,0,0);launcherText:SetPosition(0,-47,0);w._tkVisualSize={140,108} end
 end
 repeatNative:SetOnClick(function()
  local n=lastRecipe();local L=p._tkPhone
  if n and L and L.visible and L.visible._mq4quickcraft and not S.open then
   local modal=rawget(_G,"TK41_UI_MODAL");if modal and modal(p) then return end
   if S.pending then return end
   local ok=craft(n,true)
   if not ok then
    S.repeatFeedbackUntil=GetTime()+2
    write(repeatLabel,S.pending and "Жду" or S.status=="Рецепт недоступен или нет ресурсов" and "Нет рес." or "Занят")
   else write(repeatLabel,"Жду") end
  end
 end)
 S.repeatNative=repeatNative;S.repeatHeader=repeatHeader
 local closeBtn,closeText=button(panel,355,221,138,52,"Закрыть",close,"gold")
 closeText:SetColour(.14,.08,.035,1)
 local tabs={};local TAB={}
 local glyphs={"torch","axe","boards","footballhat"}
 for ix,row in ipairs(RECIPES) do
  local id=ix;local y=130-(ix-1)*98
  local q,bg=nativeSlot(panel,-398,y,76,71,true,function()S.category=id;S.page=1;S.selected=nil;S.requireSelection=false;refresh()end)
  local txt=label(panel,-398,y-44,row[1],135,23);txt:SetColour(1,.96,.85,1)
  icon(q,glyphs[ix],0,0,46)
  tabs[ix]=q;TAB[ix]={bg=bg,txt=txt,b=q}
 end
 -- Authentic native slot grid: one tap changes selection, never spends.
 for ix=1,6 do
  local id=ix;local x=-265+((ix-1)%3)*132;local y=110-math.floor((ix-1)/3)*143
  local q,bg=nativeSlot(panel,x,y,102,102,false,function()
   local row=S.slots[id];if row.item then S.selected=row.item.n;S.requireSelection=false;refresh() end
  end)
  local set=icon(q,nil,0,5,74)
  local title=label(panel,x,y-64,"",130,23);title:SetColour(1,.95,.83,1)
  local info=label(q,0,-38,"",95,19)
  S.slots[ix]={q=q,bg=bg,icon=set,title=title,info=info}
 end
 local prev,prevText=button(panel,-260,-174,116,48,"<",function()S.page=math.max(1,S.page-1);S.selected=nil;S.requireSelection=false;refresh()end,"gold")
 prevText:SetColour(.14,.08,.035,1)
 local pageText=label(panel,-133,-174,"1 / 1",117,29)
 local nextBtn,nextText=button(panel,-6,-174,116,48,">",function()S.page=S.page+1;S.selected=nil;S.requireSelection=false;refresh()end,"gold")
 nextText:SetColour(.14,.08,.035,1)
 -- Native detail side mirrors the PC crafting menu: output, three material
 -- slots, available quantities, and a single explicit gold crafting action.
 plate(panel,78,-15,2,377,.62,.44,.25,.90)
 local detailIcon=icon(panel,nil,178,116,85)
 local detailName=label(panel,305,136,"Выбери",218,32)
 local detailState=label(panel,305,89,"предмет",220,24)
 local detailReq={}
 for k=1,3 do
  local x=143+(k-1)*105
  local bg
  if draw then bg=draw(panel,"images/hud.xml","inv_slot.tex",x,-5,69,69) end
  if not bg then bg=plate(panel,x,-5,65,65,.27,.19,.09,1) end
  local art=icon(panel,nil,x,-5,50);local t=label(panel,x,-51,"",92,25)
  detailReq[k]={icon=art,count=t,bg=bg}
 end
 local more=label(panel,246,-92,"",300,20)
 local create,createText=button(panel,248,-145,286,57,"Создать",function()
  if S.selected then craft(S.selected);refresh() end
 end,"gold")
 createText:SetColour(.14,.08,.035,1)
 S.tabs=tabs;S.prev=prev;S.next=nextBtn;S.pageText=pageText;S.closeBtn=closeBtn;S.create=create;S.detailName=detailName;S.detailState=detailState;S.detailReq=detailReq
 local signature;local nextRefresh=0;local detailCache={}
 refresh=function()
  nextRefresh=GetTime()+.35
  local rows={};local ctx=context(p)
  if ctx then for j=2,#RECIPES[S.category] do local data=gather(p,RECIPES[S.category][j],ctx,true);if data then rows[#rows+1]=data end end end
  -- Refresh text/icon only when data really changes.
  local pages=math.max(1,math.ceil(#rows/6));S.page=math.max(1,math.min(pages,S.page))
  local selected
  for j=(S.page-1)*6+1,math.min(S.page*6,#rows) do if rows[j].n==S.selected then selected=rows[j] end end
  if not selected and S.selected then
   -- Do not silently substitute another recipe after a station/skill change.
   S.selected=nil;S.requireSelection=true;show("Рецепт изменился • выбери снова")
  elseif not selected and not S.requireSelection then selected=rows[(S.page-1)*6+1];S.selected=selected and selected.n or nil end
  if ctx then for j=(S.page-1)*6+1,math.min(S.page*6,#rows) do readiness(rows[j],ctx) end end
  if selected and ctx then details(selected,ctx) end
  local v={tostring(S.category),tostring(S.page),tostring(pages),tostring(S.selected),tostring(S.pending~=nil)}
  for j=(S.page-1)*6+1,math.min(S.page*6,#rows) do
   local item=rows[j];v[#v+1]=item.n..":"..tostring(item.product)..":"..tostring(item.ready)..":"..tostring(item.buffered)..":"..tostring(item.prototype)..":"..tostring(item.placer)
  end
  if selected then for _,req in ipairs(selected.ingredients) do v[#v+1]=req.n..":"..tostring(req.count)..":"..tostring(req.need)..":"..tostring(req.ok) end end
  local sig=table.concat(v,"|");if signature==sig then return end;signature=sig
  write(pageText,S.page.." / "..pages);vis(prev,S.page>1);vis(nextBtn,S.page<pages)
  for j,t in ipairs(TAB) do
   local on=j==S.category
   setBg(t.bg,on and "filterslot_bg_highlight.tex" or "filterslot_bg.tex",66,on)
   paint(t.txt,on and 1 or .82,on and .90 or .77,on and .56 or .66,1)
  end
  for j,slot in ipairs(S.slots) do
   local item=rows[(S.page-1)*6+j];slot.item=item
   if item then
    vis(slot.q,true);vis(slot.title,true);iconValue(slot,slot.icon,item.product);write(slot.title,SHORT[item.n] or item.n)
    local sel=item.n==S.selected
    buttonTint(slot.q,sel and 1 or .78,sel and .91 or .72,sel and .55 or .64,1)
    setBg(slot.bg,item.buffered and "slot_bg_buffered.tex" or item.prototype and "slot_bg_prototype.tex" or item.ready and "slot_bg.tex" or "slot_bg_missing_mats.tex",92,item.ready)
    write(slot.info,item.ready and "Готов" or "Нет");paint(slot.info,item.ready and .87 or 1,item.ready and 1 or .75,item.ready and .76 or .43,1)
    if sel then paint(slot.title,1,.9,.51,1) else paint(slot.title,.98,.94,.81,1) end
   else vis(slot.q,false);vis(slot.title,false);iconValue(slot,slot.icon,nil) end
  end
  iconValue(detailCache,detailIcon,selected and selected.product)
  write(detailName,selected and (SHORT[selected.n] or selected.n) or "Выбери рецепт")
  write(detailState,not selected and (#rows>0 and "Нажми на слот" or "Нет рецептов") or S.pending and "Жду подтверждение" or selected.ready and (selected.placer and "Выбери место" or selected.prototype and "Можно изучить" or "Ресурсы есть") or "Не хватает")
  paint(detailState,selected and selected.ready and .84 or 1,selected and selected.ready and 1 or .75,selected and selected.ready and .72 or .43,1)
  for k,r in ipairs(detailReq) do
   local ing=selected and selected.ingredients[k];iconValue(r,r.icon,ing and ing.n or nil);write(r.count,ing and (tostring(ing.count or "-").."/"..tostring(ing.need)) or "")
   if ing and ing.ok then paint(r.count,.84,1,.72,1) else paint(r.count,1,.77,.45,1) end
   vis(r.bg,ing~=nil)
  end
  write(more,selected and #selected.ingredients>3 and "+"..(#selected.ingredients-3).." ещё в рецепте" or "")
  if selected then vis(create,true);write(createText,selected.placer and "Разместить" or selected.prototype and "Изучить / создать" or "Создать")
   local ok=selected.ready and not S.pending;buttonTint(create,ok and 1 or .58,ok and 1 or .51,ok and 1 or .40,1)
  else vis(create,false) end
  if #rows==0 then show("Нет изученных рецептов в этой вкладке") elseif not S.pending and S.status=="Нет изученных рецептов в этой вкладке" then show("Выбери предмет, затем нажми Создать") end
 end
 local function openMenu()
  if not hud() then return false end
  local ext=rawget(_G,"TK_EXTERNAL_CONTAINER_OPEN");if ext and ext(p) then return false end
  if S.open then return true end
  S.open=true;reserveManual(1.25);panel:Show();signature=nil;refresh();return true
 end
 launcher:SetOnClick(function()
  if not hud() then return end
  if S.open then close() else openMenu() end
 end)
 S.openMenu=openMenu;S.refresh=refresh;S.close=close;S.craft=craft;refreshRepeat()
 S.task=p:DoPeriodicTask(.10,function()
  if not current() or not valid(w) then
   if S.task then S.task:Cancel();S.task=nil end
   if valid(panel) then panel:Hide() end
   return
  end
  local ok,err=pcall(function()
   local ext=rawget(_G,"TK_EXTERNAL_CONTAINER_OPEN")
   if S.open and (not hud() or ext and ext(p)) then close() end
   if S.pending then
    local q=S.pending;local inv=p.replica and p.replica.inventory;local b=p.replica and p.replica.builder
    local nativeReady=methods(b,"IsBusy")~=true;local n
    if nativeReady then local _;_,n=methods(inv,"Has",q.product,1,false) end
    if nativeReady and ((type(q.before)=="number" and type(n)=="number" and n>q.before) or (q.placer and methods(b,"IsBuildBuffered",q.n)==true)) then
     if not q.placer and type(q.before)=="number" and type(n)=="number" and n>q.before then p._tkLastCraft={world=S.world,hud=S.hud,n=q.n} end
     clear(q);nextRefresh=0;show(q.placer and "Размести вручную" or "Готово")
    elseif GetTime()>=q.deadline then clear(q);nextRefresh=0;show(q.placer and "Размести вручную" or "Проверь инвентарь") end
   end
   refreshRepeat()
   if S.repeatVisible then
    if S.pending then write(repeatLabel,"Жду")
    elseif GetTime()>=(S.repeatFeedbackUntil or 0) then write(repeatLabel,"Повтор") end
   end
   if S.open or S.pending then reserveManual(.65) end
   if S.open and GetTime()>=nextRefresh then nextRefresh=GetTime()+.35;refresh() end
  end)
  if not ok then
   close();if S.pending and GetTime()>=S.pending.deadline then clear(S.pending) end
   if not S.reported then S.reported=true;local r=rawget(_G,"TK_REPORT");if r then pcall(r,"quickcraft",err) end end
  end
 end,0)
 if TheSim.GetPersistentString then
  TheSim:GetPersistentString("mw_bp_pos",function(ok,data)if ok and data and p._tkQuickCraft==S and valid(w) then for line in data:gmatch("[^\n]+") do local n,x,y=line:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$");if n=="_mq4quickcraft" and tonumber(x) and tonumber(y) then w:SetPosition(tonumber(x),tonumber(y),0);break end end end end)
  TheSim:GetPersistentString("mw_bp_mult",function(ok,data)if ok and data and p._tkQuickCraft==S and valid(w) then for line in data:gmatch("[^\n]+") do local n,m=line:match("^([^=]+)=([%d%.]+)$");if n=="_mq4quickcraft" and tonumber(m) then m=math.max(.4,math.min(2.5,tonumber(m)));w.MW_mult=m;w:SetScale(m,m,m);break end end end end)
 end
end
