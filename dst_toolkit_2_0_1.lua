-- DST Toolkit 2.0.1 | unobtrusive mobile HUD. Based on v1.7.8.
-- Native mobile widgets; original commands and host permission model retained.
if not rawget(_G,"ThePlayer") or not ThePlayer.HUD then if rawget(_G,"Networking_SystemMessage") then Networking_SystemMessage("Toolkit: switch to Local console in your world") else print("Toolkit: switch to Local console in your world") end;return end
-- Presentation helpers only: no server-side health or gameplay changes.
local function installPresentation(p)
 local W=require("widgets/widget")
 local I=require("widgets/image")
 local T=require("widgets/text")
 -- Only owned HUD images/anchors are registered. No global widget traversal,
 -- no touch listeners, no changes to native game controls or HP colors.
 local styles=p._tkStyles or setmetatable({},{__mode="k"});p._tkStyles=styles
 local anchors=p._tkAnchors or setmetatable({},{__mode="k"});p._tkAnchors=anchors
 local function valid(w) return w and w.inst and w.inst:IsValid() end
 local function hud(parent)
  local node=parent
  for i=1,16 do
   if type(node)~="table" then break end
   if node._tkHud then return true end
   node=node.parent
  end
  return false
 end
 local function opacity()
  local n=tonumber(rawget(_G,"TK_HUD_OPACITY"));return (n==35 or n==60 or n==85) and n or 60
 end
 local function applyTint(im,style)
  local f=opacity()/100
  if style.kind=="icon" then f=.28+.72*f elseif style.kind=="button" then f=.15+.85*f end
  im:SetTint(style.r,style.g,style.b,style.a*f)
 end
 local function tint(parent,im,r,g,b,a,kind)
  if hud(parent) then
   local spec={r=r,g=g,b=b,a=a or 1,kind=kind or "panel"};styles[im]=spec;applyTint(im,spec)
  else im:SetTint(r,g,b,a or 1) end
  return im
 end
 local function mark(w)
  w._tkHud=true;w.MW_bs=1
  if not w.MW_mult then w.MW_mult=.88;w:SetScale(.88,.88,.88) end
  return w
 end
 local function setOpacity(n,persist)
  n=tonumber(n);if n~=35 and n~=60 and n~=85 then n=60 end
  rawset(_G,"TK_HUD_OPACITY",n)
  for im,style in pairs(styles) do if valid(im) then pcall(applyTint,im,style) else styles[im]=nil end end
  if persist then p._tkOpacityEdited=true;TheSim:SetPersistentString("tk_hud_opacity",tostring(n),false) end
 end
 local function applyAnchor(root)
  if rawget(_G,"TK_HUD_HIDDEN") then root:Hide() else root:Show() end
 end
 local function anchor(root)
  anchors[root]=true;applyAnchor(root);return root
 end
 local function setHidden(v,persist)
  rawset(_G,"TK_HUD_HIDDEN",not not v)
  for rt in pairs(anchors) do if valid(rt) then pcall(applyAnchor,rt) else anchors[rt]=nil end end
  if persist then p._tkHiddenEdited=true;TheSim:SetPersistentString("tk_hud_hidden",v and "1" or "0",false) end
 end
 rawset(_G,"TK_HUD_TINT",tint);rawset(_G,"TK_HUD_MARK",mark);rawset(_G,"TK_HUD_ANCHOR",anchor)
 rawset(_G,"TK_SET_OPACITY",setOpacity);rawset(_G,"TK_SET_HIDDEN",setHidden)
 rawset(_G,"TK_IS_HUD",hud)
 setOpacity(opacity(),false)
 TheSim:GetPersistentString("tk_hud_opacity",function(ok,v)
  if ThePlayer~=p or p._tkOpacityEdited then return end
  if ok then setOpacity(v,false) end
  local m=rawget(_G,"MW_CSS_INSTANCE");if m and valid(m) and m.hudOpacityText then m.hudOpacityText:SetString("HUD: "..opacity().."%") end
 end)
 TheSim:GetPersistentString("tk_hud_hidden",function(ok,v)
  if ThePlayer~=p or p._tkHiddenEdited then return end
  if ok then setHidden(v=="1",false) end
  local m=rawget(_G,"MW_CSS_INSTANCE");if m and valid(m) and m.hudPanelsText then m.hudPanelsText:SetString(rawget(_G,"TK_HUD_HIDDEN") and "Панели скрыты" or "Панели видны") end
 end)
 -- One translucent base layer instead of overlapping opaque rectangles.
 local function themeCard(parent,x,y,w,h)
  parent._tkHud=true
  local function layer(dx,dy,ww,hh,r,g,b,a)
   local q=parent:AddChild(I("images/global.xml","square.tex"))
   q:SetPosition(x+dx,y+dy,0);q:ScaleToSize(ww,hh);tint(parent,q,r,g,b,a,"panel");q:SetClickable(false);return q
  end
  layer(0,0,w,h,.045,.095,.075,.88)
  layer(-w/2+2,0,3,h-6,.72,.56,.31,.89)
  layer(0,h/2-2,w-9,1.5,.48,.61,.49,.65)
 end
 rawset(_G,"MQ4_THEME_CARD",themeCard)
 local alternatives={
  cane={"orangestaff","walking_stick"},perogies={"dragonpie","healingsalve"},
  deerclops_eyeball={"horn","spear"},jellybeans={"honey","spice_garlic"},
  pocketwatch_recall={"pocketwatch_heal","pocketwatch_warp"},gardeneerhat={"farm_hoe","seeds"},
  farm_plow_item={"farm_hoe","shovel"},farm_hoe={"golden_farm_hoe","shovel"},
  cookbook={"portablecookpot_item","cookpot"},cookpot={"portablecookpot_item","cookbook"},
  portablecookpot_item={"cookpot","cookbook"},beef_bell={"saddle_basic","horn"},
  minerhat={"lantern","torch"},lightbulb={"fireflies","torch"},
  backpack={"piggyback","cutgrass"},wateringcan={"premiumwateringcan","ice"},
  lantern={"torch","lighter"},potato_seeds={"seeds"},saddle_basic={"horn","beef_bell"},
 }
 local short={cane="RUN",orangestaff="RUN",perogies="HP",dragonpie="HP",deerclops_eyeball="BOSS",
 spear="DMG",jellybeans="BUFF",lantern="LAMP",lightbulb="FUEL",minerhat="TIME",torch="FIRE",
 pocketwatch_recall="DAY",backpack="PICK",fishingrod="FISH",farm_hoe="TILL",farm_plow_item="GRID",
 seeds="SEED",potato_seeds="PAIR",gardeneerhat="CARE",wateringcan="WATR",pumpkin="CROP",
 cookpot="POT",cookbook="BOOK",meatballs="FOOD",portablecookpot_item="CHEF",beef_bell="BEEF",saddle_basic="RIDE"}
 local cache={}
 local function atlas(n)
  local cached=cache[n]
  if cached and cached.path then return cached.path,cached.tex end
  if cached and GetTime()<cached.retry then return nil end
  local tex=n..".tex";local list,seen={},{}
  local function add(a,t)
   t=t or tex
   if type(a)=="string" and type(t)=="string" then
    local key=a.."|"..t
    if not seen[key] then seen[key]=true;list[#list+1]={a,t} end
   end
  end
  if type(GetInventoryItemAtlas)=="function" then
   local ok,a=pcall(GetInventoryItemAtlas,tex,true);if ok then add(a) end
   local ok2,a2=pcall(GetInventoryItemAtlas,tex);if ok2 then add(a2) end
  end
  local recipe=(rawget(_G,"AllRecipes") or {})[n]
  if recipe then
   pcall(function() add(recipe:GetAtlas(),recipe:GetImage()) end)
   add(recipe.atlas,recipe.image)
  end
  for _,a in ipairs({"images/inventoryimages.xml","images/inventoryimages1.xml","images/inventoryimages2.xml","images/inventoryimages3.xml","images/inventoryimages4.xml","images/inventoryimages5.xml"}) do add(a) end
  if TheSim.AtlasContains then
   for _,pair in ipairs(list) do
    local a,t=pair[1],pair[2]
    local ok,v=pcall(function() return TheSim:AtlasContains(a,t) end)
    if ok and v then cache[n]={path=a,tex=t};return a,t end
    if type(resolvefilepath)=="function" then
     local good,path=pcall(resolvefilepath,a)
     if good and path then local yes,has=pcall(function() return TheSim:AtlasContains(path,t) end);if yes and has then cache[n]={path=a,tex=t};return a,t end end
    end
   end
  end
  -- Mobile atlases may become available after prefab or HUD loading.
  cache[n]={retry=GetTime()+10};return nil
 end
 local function bind(parent,n,x,y,size,tag)
  local im=parent:AddChild(I());im:SetPosition(x,y,0);im:SetClickable(false);im:Hide()
  local t=parent:AddChild(T(CHATFONT or NUMBERFONT,math.max(13,math.min(21,size*.43)),""))
  t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(.96,.91,.76,1);t:Hide()
  local function set(v)
   im:Hide();t:Hide();if not v then return end
   local names={v};for _,a in ipairs(alternatives[v] or {}) do names[#names+1]=a end
   for _,a in ipairs(names) do
    local path,tex=atlas(a)
    if path then
     local ok=pcall(function() im:SetTexture(path,tex);im:SetPosition(x,y,0);im:ScaleToSize(size,size);tint(parent,im,1,1,1,1,"icon");im:Show() end)
     if ok then return end
    end
   end
   -- Some mobile engines lack the atlas probe. In that case attempt the game's
   -- registered texture, but retain an always-visible semantic caption.
   if not TheSim.AtlasContains and type(GetInventoryItemAtlas)=="function" then
    pcall(function() local a=GetInventoryItemAtlas(v..".tex");if a then im:SetTexture(a,v..".tex");im:ScaleToSize(size*.76,size*.76);im:SetPosition(x,y+size*.12,0);tint(parent,im,1,1,1,1,"icon");im:Show() end end)
    t:SetPosition(x,y-size*.31,0)
   else t:SetPosition(x,y,0) end
   t:SetString(tag or short[v] or v:gsub("_"," "):sub(1,4):upper());t:Show()
  end
  set(n);return set
 end
 rawset(_G,"MQ4_ICON_BIND",bind)
 -- The original third-party HPB sender, chat filter, entity lookup, and
 -- lifecycle stay in place. Decorate its actual bars after each base update.
 if p._mqhpstylewatch then p._mqhpstylewatch:Cancel();p._mqhpstylewatch=nil end
 local function alive(w) return w and w.inst and w.inst:IsValid() end
 local function box(parent,r,g,b,a)
  local im=parent:AddChild(I("images/global.xml","square.tex"));im:SetClickable(false);im:SetTint(r,g,b,a);return im
 end
 local function rect(im,width,height,x,y)
  im:SetSize(math.max(.1,width),height);im:SetPosition(x or 0,y or 0,0)
 end
 local function lerp(a,b,t) return a+(b-a)*t end
 local function clamp(v) return math.max(0,math.min(1,v)) end
 local function resetbar(b)
  if b._mqstyle and alive(b._mqstyle.root) then b._mqstyle.root:Kill() end
  b._mqstyle=nil
  for _,w in ipairs({b.g,b.f,b.t}) do if alive(w) then w:Show() end end
 end
 local function skin(b)
  if b._mqstyle and b._mqstyle.version==18 and alive(b._mqstyle.root) then return b._mqstyle end
  if b._mqstyle then resetbar(b) end
  local o={version=18};o.root=b:AddChild(W("ToolkitVital"));o.root:SetClickable(false);b._mqstyle=o
  b:SetClickable(false)
  o.edge=box(o.root,.12,.19,.16,1);o.bg=box(o.root,.04,.075,.065,.95)
  o.trail=box(o.root,.98,.70,.31,.9);o.fill=box(o.root,.9,.3,.2,1)
  o.highlight=box(o.root,1,1,1,.22);o.flash=box(o.root,1,1,1,0)
  o.left=box(o.root,.75,.6,.35,1);o.right=box(o.root,.75,.6,.35,1)
  o.crest=box(o.root,.75,.6,.35,1)
  o.notches={};for i=1,3 do o.notches[i]=box(o.root,.04,.075,.065,.8) end
  o.shadow=o.root:AddChild(T(TALKINGFONT or NUMBERFONT,20,""));o.shadow:SetColour(.02,.03,.025,1);o.shadow:SetClickable(false)
  o.text=o.root:AddChild(T(TALKINGFONT or NUMBERFONT,20,""));o.text:SetColour(.98,.94,.82,1);o.text:SetClickable(false)
  for _,w in ipairs({b.g,b.f,b.t}) do if alive(w) then w:Hide() end end
  return o
 end
 local function draw(R,dt)
  dt=math.min(.15,math.max(0,tonumber(dt) or .033))
  local now=GetTime();local controls=p.HUD and p.HUD.controls
  local origin=controls and controls:GetWorldPosition();local scale=controls and controls:GetScale().x
  local mode=tonumber(rawget(_G,"MQ18_HP_MODE")) or 1
  for id,b in pairs(R.B or {}) do
   local d=p._hd and p._hd[id];local e=R.E and R.E[id]
   if alive(b) and d and d[1] and d[1]>0 and d[2] and d[3] and d[3]>0 and e and e:IsValid() then
    local o=skin(b);local goal=clamp(d[2]/d[3]);local boss=e:HasTag("epic")
    if origin and scale and math.abs(scale)>.001 then
     local x,y,z=e.Transform:GetWorldPosition();local h=3
     if boss and e.GetPhysicsRadius then
      local ok,r=pcall(e.GetPhysicsRadius,e,0);if ok and type(r)=="number" then h=math.max(3,math.min(5.5,2.1+r)) end
     end
     local sx,sy=TheSim:GetScreenPos(x,y+h,z)
     if sx and sy then b:SetPosition((sx-origin.x)/scale,(sy-origin.y)/scale,0) end
    end
    if not o.hp then o.hp=goal;o.tail=goal;o.goal=goal;o.flashleft=0 end
    if goal<o.goal then o.tail=math.max(o.tail,o.hp,o.goal);o.hold=now+.34;o.flashleft=.20;o.healing=false
    elseif goal>o.goal then o.flashleft=.22;o.healing=true;o.tail=goal;o.hold=now end
    o.goal=goal;o.hp=lerp(o.hp,goal,1-math.exp(-dt*13))
    if now>=(o.hold or 0) then o.tail=lerp(o.tail,goal,1-math.exp(-dt*4)) end
    if math.abs(o.hp-goal)<.001 then o.hp=goal end
    if math.abs(o.tail-goal)<.001 then o.tail=goal end
    o.tail=math.max(o.hp,o.tail);o.flashleft=math.max(0,o.flashleft-dt)
    local width=boss and 146 or 100;local height=boss and 10 or 7
    local red,green,blue
    if d[1]==1 then red,green,blue=.34,.70,.98
    elseif d[1]==2 then red,green,blue=.38,.88,.66
    elseif d[1]==3 then red,green,blue=.74,.76,.69
    else red,green,blue=goal>.55 and .84 or .99,goal>.55 and .36 or (.16+goal*.42),.22 end
    local critical=goal<=.25 and d[1]>=4
    local er,eg,eb=.42,.58,.47
    if boss then er,eg,eb=.91,.72,.39 end
    if critical then er,eg,eb=.98,.27,.19 end
    o.edge:SetTint(er*.56,eg*.56,eb*.56,1)
    rect(o.edge,width+4,height+4);rect(o.bg,width,height)
    rect(o.trail,width*o.tail,height,-width/2+width*o.tail/2,0)
    rect(o.fill,width*o.hp,height,-width/2+width*o.hp/2,0);o.fill:SetTint(red,green,blue,1)
    rect(o.highlight,width*o.hp,math.max(1,height*.23),-width/2+width*o.hp/2,height*.32)
    rect(o.flash,width,height);if o.healing then o.flash:SetTint(.60,1,.72,o.flashleft) else o.flash:SetTint(1,.83,.57,o.flashleft*1.1) end
    for i,n in ipairs(o.notches) do rect(n,1,height,-width/2+i*width/4,0);if boss or mode==3 then n:Show() else n:Hide() end end
    o.left:SetTint(er,eg,eb,1);o.right:SetTint(er,eg,eb,1);o.crest:SetTint(er,eg,eb,1)
    rect(o.left,3,height+6,-width/2-3);rect(o.right,3,height+6,width/2+3);rect(o.crest,boss and 14 or 8,2,0,height/2+3)
    local label=mode==2 and (math.floor(goal*100+.5).."%") or (tostring(d[2]).."/"..tostring(d[3]))
    if mode==3 then o.text:Hide();o.shadow:Hide() else
     o.text:Show();o.shadow:Show()
     if o.label~=label then o.label=label;o.text:SetString(label);o.shadow:SetString(label) end
     o.text:SetPosition(0,height/2+15,0);o.shadow:SetPosition(1,height/2+14,0)
     if critical then o.text:SetColour(1,.56,.4,1) else o.text:SetColour(.98,.94,.82,1) end
    end
   end
  end
 end
 local function attach()
  if not p:IsValid() or not p.HUD or not p.HUD.controls then return end
  local R=p.HUD.controls.hpb
  if not alive(R) or type(R.OnUpdate)~="function" then return end
  if R._mq18wrapper and R.OnUpdate==R._mq18wrapper then return end
  local base=R.OnUpdate
  for _,b in pairs(R.B or {}) do if alive(b) then pcall(resetbar,b) end end
  if R._mqhpfailed==base then return end
  local wrapper=function(self,dt)
   base(self,dt)
   -- Base positions are calculated with an old HUD origin/scale. Refresh them
   -- using the current layout after screen rotation or HUD scaling.
   local ok,err=pcall(draw,R,dt)
   if not ok then
    R._mqhpfailed=base
    R.OnUpdate=base
    for _,b in pairs(R.B or {}) do if alive(b) then pcall(resetbar,b) end end
    if not R._mqhperror then R._mqhperror=true;Networking_SystemMessage("HP Bars style: "..tostring(err)) end
   end
  end
  R._mq18wrapper=wrapper;R.OnUpdate=wrapper
 end
 p._mqhpstylewatch=p:DoPeriodicTask(.4,function() pcall(attach) end,0)
end
local s=[====[
return function(k,on)
-- Old saved macros must not reactivate retired features.
if ({range=true,armor=true,rarity=true,memory=true,forest=true,abigail=true})[k] then return end
if k=="menu" then
local current=rawget(_G,"MW_CSS_INSTANCE")
if current and current.inst and current.inst:IsValid() then return end
if rawget(_G,"MW_BP_SCREEN") then return end
if rawget(_G,"MW_BP_OPENING") or rawget(_G,"MW_CSS_OPENING") then return end
local pending=rawget(_G,"MQ4_MENU_PENDING")
if pending and GetTime()-pending<12 then return end
rawset(_G,"MQ4_MENU_PENDING",GetTime())
rawset(_G,"MW_CSS_OPENING",false)
local function patchMover(body)
local function swap(a,b)
local result,n=body:gsub(a,function() return b end,1)
if n~=1 then return false end
body=result;return true
end
if not swap("local PRETTY = {",'local PRETTY = {\n["_mq4menu"]="Меню Toolkit",["_mq4kitchen"]="Умная кухня",["_mq4beef2"]="Бифало",["_mq4cook2"]="Казан",["_mq4fire"]="Горение",["_mq4buff"]="Эффекты",["_mq4ride"]="Езда верхом",["_mq4locallocalburn"]="Таймер света",["_mq4localday"]="Сутки",["_mq4localgather"]="Автосбор",["_mq4farmtill"]="Вспашка",["_mq4farmfarm"]="Автоогород",["_mq4farmcrop"]="План посадки",["_mq4farmsmartpot"]="Подбор рецептов",["_mq4farmbook"]="Рецепты Варли",["_mq4auto_speed"]="Скорость",["_mq4auto_fishing"]="Рыбалка",["_mq4auto_heal"]="Автолечение",') then return nil end
if not swap("local ALLOW_PREFIX = {","local ALLOW_PREFIX = {\n_mq4menu=true,_mq4kitchen=true,_mq4beef2=true,_mq4cook2=true,_mq4fire=true,_mq4buff=true,_mq4ride=true,_mq4locallocalburn=true,_mq4localday=true,_mq4localgather=true,_mq4farmtill=true,_mq4farmfarm=true,_mq4farmcrop=true,_mq4farmsmartpot=true,_mq4farmbook=true,_mq4auto_speed=true,_mq4auto_fishing=true,_mq4auto_heal=true,") then return nil end
if not swap("if not P then return out end",[==[
if not P then return out end
-- Direct registration, bypass the original button-like filter.
add("_mq4menu",P._mq4menu,true)
add("_mq4kitchen",P._mq4kitchen,true)
add("_mq4beef2", P._mq4beef2, true)
add("_mq4cook2", P._mq4cook2, true)
add("_mq4fire",P._mq4fire,true)
add("_mq4buff",P._mq4buff,true)
add("_mq4ride",P._mq4ride,true)
add("_mq4locallocalburn",P._mq4locallocalburn,true)
add("_mq4localday",P._mq4localday,true)
add("_mq4localgather",P._mq4localgather,true)
add("_mq4farmtill",P._mq4farmtill,true)
add("_mq4farmfarm",P._mq4farmfarm,true)
add("_mq4farmcrop",P._mq4farmcrop,true)
add("_mq4farmsmartpot",P._mq4farmsmartpot,true)
add("_mq4farmbook",P._mq4farmbook,true)
add("_mq4auto_speed",P._mq4auto_speed,true)
add("_mq4auto_fishing",P._mq4auto_fishing,true)
add("_mq4auto_heal",P._mq4auto_heal,true)
]==]) then return nil end
if not swap("self.targets = collect%({ includeChat = false }%)",[==[
local qp=rawget(_G,"ThePlayer")
if qp then for _,key in ipairs({"_mq4beef2","_mq4cook2","_mq4fire","_mq4buff","_mq4ride","_mq4locallocalburn","_mq4localday","_mq4localgather","_mq4farmtill","_mq4farmfarm","_mq4farmcrop","_mq4farmsmartpot","_mq4farmbook","_mq4auto_speed","_mq4auto_fishing","_mq4auto_heal"}) do local w=qp[key];if w and w.inst and w.inst:IsValid() then w:Show() end end end
self.targets = collect({ includeChat = false })
]==]) then return nil end
if not swap("local tt = tintTargetOf%(w%)%s+if tt then%s+h%.tintTarget = tt",[==[
local tt = (not label:match("^_mq4")) and tintTargetOf(w) or nil
if tt then
h.tintTarget = tt]==]) then return nil end
if not swap("if BP%._base%.OnDestroy then BP%._base%.OnDestroy%(self%) end",[==[
local qp=rawget(_G,"ThePlayer")
if qp then for _,key in ipairs({"_mq4beef2","_mq4cook2","_mq4fire","_mq4buff","_mq4ride","_mq4locallocalburn","_mq4localday","_mq4localgather","_mq4farmtill","_mq4farmfarm","_mq4farmcrop","_mq4farmsmartpot","_mq4farmbook","_mq4auto_speed","_mq4auto_fishing","_mq4auto_heal"}) do local w=qp[key];if w and w.inst and w.inst:IsValid() and not w._mq4present then w:Hide() end end end
if BP._base.OnDestroy then BP._base.OnDestroy(self) end]==]) then return nil end
-- Translate displayed labels only. Never rename internal button keys.
local labels={
 ['"BUTTON PLACER  ·  DRAG HERE"']='"НАСТРОЙКА КНОПОК"',
 ['"Scanning..."']='"Поиск..."',
 ['"Step: 25 px"']='"Шаг: 25"',
 ['"Step: "']='"Шаг: "',
 ['"Reset", function() self:ResetCurrent()']='"Сброс", function() self:ResetCurrent()',
 ['"Save", function() self:SavePos()']='"Сохранить", function() self:SavePos()',
 ['"Close", function() self:DismissChat()']='"Закрыть", function() self:DismissChat()',
 ['"Rescan", function() self:Rescan()']='"Обновить", function() self:Rescan()',
 ['"Apply all", function()']='"Применить", function()',
 ['"Chat: off"']='"Чат: выкл"',
 ['"Chat: ON"']='"Чат: вкл"',
 ['"Nothing selected."']='"Ничего не выбрано."',
 ['"Could not reset this widget."']='"Не удалось сбросить."',
 ['"No HUD buttons found"']='"Нет кнопок HUD"',
 ['"Run button commands first, then Rescan."']='"Запусти команды, затем обнови."',
 ['"Could not resize this widget."']='"Не удалось изменить размер."',
 ['"Could not move this widget."']='"Не удалось переместить."',
 ['"Widget gone — tap Rescan."']='"Кнопка исчезла. Обнови список."',
 ['"Widget is no longer available. Tap Rescan."']='"Кнопка недоступна. Обнови список."',
 ['"Saving positions + apply snippet..."']='"Сохранение..."',
 ['"Local: %.1f, %.1f%s"']='"Позиция: %.1f, %.1f%s"',
 ['"  [saved]"']='"  [сохранено]"',
 ['"Screen ≈ %s , %s"']='"Экран ≈ %s , %s"',
 ['"Rescan: "']='"Кнопок: "',
 ['"No saved position for "']='"Нет сохранённой позиции: "',
 ['" (size reset)."']='" (размер сброшен)."',
 ['"Positions apply on the next macro run (8.2) or restart."']='"Позиции применятся при запуске макроса."',
 ['"Tap Save again; check mw_macro write perms."']='"Повтори сохранение."',
}
for a,b in pairs(labels) do
 local pos=1
 while true do
  local x,y=body:find(a,pos,true);if not x then break end
  body=body:sub(1,x-1)..b..body:sub(y+1);pos=x+#b
 end
end
-- Only the placer's own colours; keep drag logic, position keys and controls.
local paint={
 {"b:SetTint(.055, .075, .095, alpha or .52)","b:SetTint(.09, .16, .13, alpha or .90)"},
 {"UICOLOURS.GOLD_SELECTED[1], UICOLOURS.GOLD_SELECTED[2], UICOLOURS.GOLD_SELECTED[3], 1",".96, .91, .78, 1"},
 {"self.slHandle:SetTint(1, .82, .18, 1)","self.slHandle:SetTint(.85, .72, .43, 1)"},
}
for _,pair in ipairs(paint) do
 local pos=1
 while true do local x,y=body:find(pair[1],pos,true);if not x then break end;body=body:sub(1,x-1)..pair[2]..body:sub(y+1);pos=x+#pair[2] end
end
return body
end
rawset(_G,"MQ4_PATCH_MOVER",patchMover)
rawset(_G,"MW_L",function(u) if not u then return TheSim:GetPersistentString("mq4_pack",function(ok,t) if ok and t then assert(loadstring(t))()("menu") end end) end;TheSim:QueryServer(u,function(a,b) if a and b then if u:find("btnplacer.lua",1,true) then local v=patchMover(a);if v then a=v else Networking_SystemMessage("Toolkit: Button Placer format changed") end end;local f,e=loadstring(a);if f then local ok,err=pcall(f);if not ok then Networking_SystemMessage(tostring(err)) end else Networking_SystemMessage(tostring(e)) end else Networking_SystemMessage("Download failed") end end,"GET") end)
rawset(_G,"MW_TB","https://raw.githubusercontent.com/jarlini69420-bit/Read-only-Public-Clipboard-/main/");local N=Networking_SystemMessage;local R={};local function c(k,v)return string.format([=[TheSim:GetPersistentString("mq4_pack",function(o,s) local a,e=pcall(function() assert(o and s,"Install Toolkit first");assert(loadstring(s))()(%q,%s) end);if not a then Networking_SystemMessage(tostring(e)) end end)]=],k,tostring(v)) end;for _,row in ipairs({{23,"speed","Оружие и скорость"},{25,"heal","Автолечение"},{1,"boss","Здоровье босса"},{6,"damage","Числа урона"},{7,"buff","Таймеры эффектов"},{3,"light","Автосвет"},{8,"fuel","Заправка фонаря"},{11,"localburn","Таймер света"},{9,"fire","Время горения"},{12,"day","Смена времени суток"},{16,"gather","Автосбор"},{24,"fishing","Авторыбалка"},{17,"till","Вспашка грядок"},{18,"farm","Автоогород"},{19,"crop","План посадки"},{2,"cook","Казан: результат"},{20,"smartpot","Подбор рецептов"},{5,"food","Свойства еды"},{22,"book","Рецепты Варли"},{28,"kitchen","Умная кухня"},{4,"beef","Показатели бифало"},{10,"ride","Таймер езды"}}) do local i,k,label=row[1],row[2],row[3];R[#R+1]={number="M4-"..i,label=label,parts={{mode="local",text=c(k,true).." --M"},{mode="local",label="Remove now",text=c(k,false)}}} end;rawset(_G,"MQ4_ROWS",R);local function getManager(url,cb)
 local player=ThePlayer;local finished=false;local fallbackStarted=false
 local function done(a,b)
  if finished then return end;finished=true
  if player==ThePlayer then cb(a,b) else rawset(_G,"MQ4_MENU_PENDING",nil) end
 end
 local function offline(nextfn)
  TheSim:GetPersistentString("mw_off_cs",function(ok,index)
   local count,len,h=tostring(ok and index or ""):match("^(%d+)|(%d+)|(%x+)")
   count,len=tonumber(count),tonumber(len)
   if not count or count<1 or count>20 or not len or len>600000 then nextfn();return end
   local parts={}
   local function step(i)
    if finished then return end
    if i>count then
     local data=table.concat(parts);local hash=5381
     for k=1,#data do hash=(hash*33+data:byte(k))%4294967296 end
     if #data==len and string.format("%08x",hash)==h then done(data,true) else nextfn() end
     return
    end
    TheSim:GetPersistentString("mw_off_cs_"..i,function(yes,part)
     if not yes or not part then nextfn();return end;parts[i]=part;step(i+1)
    end)
   end
   step(1)
  end)
 end
 local function fallback()
  if finished or fallbackStarted then return end;fallbackStarted=true
  offline(function() done(nil,false) end)
 end
 local function net()
  if finished then return end
  TheSim:QueryServer(url,function(a,b,code)
   if finished then return end
   if a and b and (not code or code==200) and #a>0 then done(a,true) else fallback() end
  end,"GET")
 end
 player:DoTaskInTime(10,function() if not finished then fallback() end end)
 player:DoTaskInTime(15,function() if not finished then done(nil,false) end end)
 TheSim:GetPersistentString("mw_off_mode",function(ok,m)
  if ok and m and m:sub(1,1)=="1" then offline(net) else net() end
 end)
end
getManager(rawget(_G,"MW_TB").."commandscreen.lua",function(a,b) rawset(_G,"MQ4_MENU_PENDING",nil);if not a or not b then N("Не удалось загрузить меню");return end;local current=rawget(_G,"MW_CSS_INSTANCE");if current and current.inst and current.inst:IsValid() then return end;local r,n=a:gsub("local function build%(list%)","local function build(list) local rows=rawget(_G,'MQ4_ROWS'); for i=#rows,1,-1 do table.insert(list,1,rows[i]) end",1);if n~=1 then N("Manager changed");return end;
local mover=[==[
local patch=rawget(_G,"MQ4_PATCH_MOVER")
if patch then local v=patch(body);if v then body=v else self:Msg("Toolkit: Button Placer format changed; opening original") end end
]==]
local patched,mn=r:gsub("local chunk, err = loader%(body%)",function() return mover.."\nlocal chunk, err = loader(body)" end,1)
if mn==1 then r=patched else N("Toolkit: mover hook unavailable") end
-- Install/Enable applies only these three HUD entries immediately.
local autoDo=[==[
local originalAutoDo=CS.Do
function CS:Do(c)
 local before=status(c)
 originalAutoDo(self,c)
 if c.num:match("^M4%-%d+$") then
  if before=="none" or before=="partial" or before=="off" then
   run(c);self:Msg("Добавлено в макрос и применено. Закрой меню.")
  elseif before=="on" then
   for i,p in ipairs(c.parts or {}) do if kindOf(p)=="remove" then execPart(p,i) end end
   self:Msg("Отключено в макросе и отправлена команда остановки.")
  end
 end
end
]==]
local rr,an=r:gsub("function CS:DoX%(c, x%)",function() return autoDo.."\nfunction CS:DoX(c, x)" end,1)
if an==1 then r=rr else N("Toolkit: press Run after Install") end
local cleanup=[==[
local removed={range=true,armor=true,rarity=true,memory=true,forest=true,abigail=true}
local function pruneToolkit(list)
 local out,changed={},false
 for _,line in ipairs(list) do
  local key=line:match('assert%(loadstring%(s%)%)%(%)%("([%w_]+)",true%)')
  if key and removed[key] and line:find('TheSim:GetPersistentString("mq4_pack"',1,true) and line:find("--M",1,true) then
   changed=true
  else out[#out+1]=line end
 end
 return out,changed
end
local mc,oc
D.macro,mc=pruneToolkit(D.macro);D.off,oc=pruneToolkit(D.off)
if mc then TheSim:SetPersistentString("mw_macro",table.concat(D.macro,NL),false) end
if oc then TheSim:SetPersistentString("mw_macro_off",table.concat(D.off,NL),false) end
]==]
local pr,pn=r:gsub("D%.macro, D%.off, D%.bak = split%(ok1 and m%), split%(ok2 and o%), false",function(v) return v.."\n"..cleanup end,1)
if pn==1 then r=pr end
-- Only Toolkit rows receive native item art; the original manager remains intact.
local rowart=[==[
local toolkitIcons={
 ["M4-23"]={"cane","RUN"},
 ["M4-25"]={"perogies","HP"},
 ["M4-1"]={"deerclops_eyeball","BOSS"},
 ["M4-6"]={"spear","DMG"},
 ["M4-7"]={"jellybeans","BUFF"},
 ["M4-3"]={"lantern","LIGHT"},
 ["M4-8"]={"lightbulb","FUEL"},
 ["M4-11"]={"minerhat","TIME"},
 ["M4-9"]={"torch","BURN"},
 ["M4-12"]={"pocketwatch_recall","DAY"},
 ["M4-16"]={"backpack","PICK"},
 ["M4-24"]={"fishingrod","FISH"},
 ["M4-17"]={"farm_hoe","TILL"},
 ["M4-18"]={"seeds","FARM"},
 ["M4-19"]={"gardeneerhat","PLAN"},
 ["M4-2"]={"cookpot","POT"},
 ["M4-20"]={"cookbook","RECIPE"},
 ["M4-5"]={"meatballs","FOOD"},
 ["M4-22"]={"portablecookpot_item","WARLY"},
 ["M4-28"]={"meatballs","ЕДА"},
 ["M4-4"]={"beef_bell","BEEF"},
 ["M4-10"]={"saddle_basic","RIDE"},
 ["17"]={"healingsalve","HP"}
}
local qi=toolkitIcons[c.num]
if qi then
 local tile=pc(function()
  local bg=r:AddChild(Image("images/hud.xml","equip_slot.tex"))
  rw[#rw+1]=bg
  bg:SetPosition(-558,y);bg:ScaleToSize(48,48);bg:SetClickable(false)
  return bg
 end)
 local holder=r:AddChild(Widget("ToolkitIcon"));rw[#rw+1]=holder
 holder:SetPosition(-558,y);holder:SetClickable(false)
 local bind=rawget(_G,"MQ4_ICON_BIND")
 local ok=bind and pcall(bind,holder,qi[1],0,0,40,qi[2])
 if not ok then
  local t=holder:AddChild(Text(CHATFONT,15,qi[2]));t:SetClickable(false)
 end
 rw[#rw+1]=mkText(r,-265,y,25,title,530,true,{.96,.92,.82,1},CHATFONT)
else
 rw[#rw+1]=mkText(r,-290,y,25,title,600,true,{.96,.92,.82,1},CHATFONT)
end
]==]
local oldrow='rw[#rw + 1] = mkText(r, -290, y, 25, title, 600, true, { .96, .92, .82, 1 }, CHATFONT)'
local startpos,endpos=r:find(oldrow,1,true)
if startpos then r=r:sub(1,startpos-1)..rowart..r:sub(endpos+1) end
-- Grouped, paginated mobile cards. Keep original macro data, actions and mover.
local ui=[==[
local groups={
 {"Бой",{"M4-23","M4-25","M4-1","M4-6","M4-7","17"}},
 {"Свет",{"M4-3","M4-8","M4-11","M4-9","M4-12"}},
 {"Ресурсы",{"M4-16","M4-24"}},
 {"Огород",{"M4-17","M4-18","M4-19"}},
 {"Кухня",{"M4-28","M4-2","M4-20","M4-5","M4-22"}},
 {"Бифало",{"M4-4","M4-10"}},
 {"Другие",{}},
 {"Избранное",{}}
}
local desc={
 ["M4-23"]="Оружие в бою, трость при беге",["M4-25"]="Еда при низком здоровье",["M4-1"]="Точное HP • хост",["M4-6"]="Урон при попадании • хост",["M4-7"]="Длительность эффектов • хост",
 ["17"]="Полоски HP существ • хост",["M4-3"]="Свет в темноте",["M4-8"]="Автопополнение топлива",["M4-11"]="Остаток света",["M4-9"]="Точное время • хост",["M4-12"]="До следующей фазы",
 ["M4-16"]="Предметы и растения",["M4-24"]="Рыбалка в пруду",["M4-17"]="Ровные лунки 3×3, 10, 2×2",["M4-18"]="Посадка, уход, полив, сбор",["M4-19"]="Совместимые культуры",
 ["M4-2"]="Будущее блюдо",["M4-20"]="Подходящие ингредиенты",["M4-5"]="Здоровье, сытость, рассудок",["M4-22"]="Книга рецептов Варли",["M4-28"]="До 10 казанов • 100 порций",["M4-4"]="Приручение, сытость • хост",["M4-10"]="Время верхом • хост"
}
local ext={
 ["0"]="Управление макросами",["1"]="Сортировка экипировки",["2"]="Поворот камеры",["3"]="Быстрая смена предмета",["4"]="Предупреждения об атаках",["5"]="Просмотр свёртков",["6"]="Убрать снег с земли",["7"]="Быстрый перенос предметов",["8"]="Автобег",["9"]="Значок бифало",["10"]="Сезон и лунный цикл",["11"]="Повтор готовки (нужен 8)",["12"]="Очередь действий (нужен 8)",["13"]="Быстрый выбор заклинаний",["14"]="Перевод чата",["15"]="Вспашка (сторонняя)",["16"]="Тревога пожара",["17"]="Здоровье существ",["18"]="Телепорт Виноны",["19"]="Фиксация цели",["20"]="Управление миникартой",["21"]="Привязка бифало (нужен 8)",["22"]="Радиус яркоцвета",["23"]="Смена стороны",["24"]="Группировка предметов",["25"]="Защита своего бифало",["26"]="Расширенный чат",["27"]="Разметка посадки инжира",["28"]="Убрать эффекты безумия",["29"]="Убрать оттенок очков",["30"]="Часы Ванды",["31"]="Отступление Ванды",["32"]="Бесконечный граммофон",["33"]="Быстрый телепорт",["34"]="Не атаковать Абигейл",["35"]="Уведомления дронов WX",["36"]="Отметка корпуса WX",["37"]="Отключить речь мермов",["M1"]="Вернуть мермов домой",["M2"]="Защита WINbot",["M4"]="Открытие консоли",["M5"]="Скрыть интерфейс",["M6"]="Отдалить камеру",["M7"]="Температура персонажа",["M8"]="Сохранить мир",["M9"]="Макросы в браузере",["M10"]="Очистить историю консоли",["T1"]="Тест: бессмертие и крафт",["T2"]="Тест бифало",["T3"]="Удаление глазоцвета",["T4"]="Смена персонажа",["T5"]="Отладка браузера"
}
local extras={
 ["Optional macro runner after setup"]="Дополнительный запуск макроса",
 ["Optional Peek without razor"]="Просмотр без бритвы",
 ["Optional Enable spell selection by swiping the virtual D-pad"]="Выбор заклинаний жестом",
 ["Alternative HP data sender for high-HP mobs only"]="Только существа с большим HP",
 ["Alternative Circular Map option"]="Круглая миникарта",
 ["Optional minimap fade and remove button backgrounds"]="Прозрачная миникарта",
 ["Optional minimap opacity styling"]="Настройка прозрачности",
 ["Optional Run the upload/open-browser step"]="Открыть в браузере",
 ["Remove the closest eyeplant"]="Убрать ближайший глазоцвет",
 ["Optional Spawn 67 Moon Rock Idols"]="Создать лунные идолы",
 ["Remove nearby idols"]="Убрать ближайшие идолы"
}
local icons={["M4-23"]="cane",["M4-25"]="perogies",["M4-1"]="deerclops_eyeball",["M4-6"]="spear",["M4-7"]="jellybeans",["17"]="healingsalve",["M4-3"]="lantern",["M4-8"]="lightbulb",["M4-11"]="minerhat",["M4-9"]="torch",["M4-12"]="pocketwatch_recall",["M4-16"]="backpack",["M4-24"]="fishingrod",["M4-17"]="farm_hoe",["M4-18"]="seeds",["M4-19"]="gardeneerhat",["M4-2"]="cookpot",["M4-20"]="cookbook",["M4-5"]="meatballs",["M4-22"]="portablecookpot_item",["M4-28"]="meatballs",["M4-4"]="beef_bell",["M4-10"]="saddle_basic"}
local function txt(parent,x,y,n,str,col)
 local t=parent:AddChild(Text(CHATFONT or UIFONT,n,str));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(unpack(col or {.96,.92,.79,1}));return t
end
local function rect(parent,x,y,w,h,col)
 local im=mkBox(parent,x,y,w,h,col[1],col[2],col[3],col[4] or 1);im:SetClickable(false);return im
end
local function btn(parent,x,y,w,h,label,fn,col)
 local b=parent:AddChild(ImageButton("images/global.xml","square.tex","square.tex","square.tex"));b:SetPosition(x,y,0)
 b.image:ScaleToSize(w,h);b.image:SetTint(unpack(col or {.20,.33,.27,1}))
 if b.SetFocusScale then b:SetFocusScale(1,1,1) end
 rect(b,0,-h/2+1,w-4,2,{.53,.64,.49,.8})
 local t=txt(b,0,0,25,label);if t.SetRegionSize then t:SetRegionSize(w-6,34);t:SetHAlign(ANCHOR_MIDDLE) end;b:SetOnClick(fn);return b,t
end
local function own(c) return c.num:match("^M4%-%d+$")~=nil end
local function removeNow(c)
 for i,p in ipairs(c.parts or {}) do if kindOf(p)=="remove" then execPart(p,i) end end
end
local function screenalive(self)
 return self and self.inst and self.inst:IsValid()
end
function CS:Msg(m)
 if not screenalive(self) or not self.msg then return end
 m=tostring(m or "")
 if m:find("Added ",1,true) or m:find("Enabled ",1,true) then m="Сохранено. Нажми «Запуск» для применения."
 elseif m:find("Disabled ",1,true) then m="Отключено в макросе."
 elseif m:find("Ran ",1,true) then m="Команда запущена."
 elseif m:find("Deleted ",1,true) then m="Удалено из макроса."
 elseif m:find("Loading button placer",1,true) then m="Загрузка настройки кнопок..."
 elseif m:find("Button placer",1,true) then m="Ошибка настройки кнопок: "..m
 elseif m:find("Offline",1,true) or m:find("Network is tried",1,true) then m="Настройки сохранены."
 end
 self.msg:SetString(m)
end
function CS:List()
 local map={};for _,c in ipairs(D.clips or {}) do map[c.num]=c end
 local out={}
 local function put(c,sub)
  if not c then return end
  local s,ch,a,b=status(c);out[#out+1]={c=c,s=s,ch=ch,a=a,b=b}
  if sub then for _,x in ipairs(c.extras or {}) do out[#out+1]={c=c,x=x,s=s} end end
 end
 local gi=self.group or 1
 if gi==8 then
  for _,g in ipairs(groups) do for _,id in ipairs(g[2]) do if self.favs[id] then put(map[id],false) end end end
 elseif gi<7 then
  for _,id in ipairs(groups[gi][2]) do put(map[id],not (own(map[id] or {num=""}))) end
 else
  for _,c in ipairs(D.clips or {}) do if not own(c) and c.num~="17" and not HIDDEN[c.num] then put(c,true) end end
 end
 if self.onlyOn then local filtered={};for _,v in ipairs(out) do if v.s=="on" then filtered[#filtered+1]=v end end;out=filtered end
 return out
end
function CS:Scroll(n)
 local count=#self:List()
 local page=math.floor((self.top-1)/6)+1;page=math.max(1,math.min(math.max(1,math.ceil(count/6)),page+(n<0 and -1 or 1)));self.top=(page-1)*6+1
 self:Refresh()
end
function CS:Refresh()
 if not screenalive(self) then return end
 for _,w in ipairs(self.rw or {}) do if w and w.inst and w.inst:IsValid() then w:Kill() end end;self.rw={}
 local list=self:List();local page=math.max(1,math.floor(((self.top or 1)-1)/6)+1)
 local pages=math.max(1,math.ceil(#list/6));page=math.min(page,pages);self.top=(page-1)*6+1
 self.pgt:SetString(page.." / "..pages)
 self.subtitle:SetString(groups[self.group][1].."  /  "..#list)
 if self.filterText then self.filterText:SetString(self.onlyOn and "В макросе" or "Все") end
 for i,b in ipairs(self.tabs) do b.image:SetTint(unpack(i==self.group and {.22,.40,.32,1} or {.105,.18,.16,1})) end
 local statusname={on="В макросе",off="Пауза",none="Не добавлено",partial="Частично",tool="Разово"}
 if #list==0 then
  local empty=txt(self.root,94,0,28,self.group==8 and "Добавь команды кнопкой +" or "Нет команд в этом фильтре",{.74,.81,.72,1});self.rw[#self.rw+1]=empty
 end
 for j=1,6 do
  local item=list[self.top+j-1]
  if item then
   local c,x=item.c,item.x;local state=item.s;local qos=own(c)
   local card=self.root:AddChild(Widget("ToolkitCard"));self.rw[#self.rw+1]=card
   local col=(j-1)%2;local row=math.floor((j-1)/2);card:SetPosition(-153+col*497,157-row*146,0)
   rect(card,0,-3,478,140,{.025,.045,.04,.7});rect(card,0,0,478,136,{.27,.39,.33,1});rect(card,0,0,475,133,{.105,.18,.155,1})
   rect(card,-237,0,4,132,state=="on" and {.48,.85,.58,1} or {.64,.51,.31,1})
   local name=x and (extras[x.p.label] or "Дополнительная часть "..x.k) or (qos and c.label or ext[c.num] or c.label)
   local ic=icons[c.num];if ic and not x then
    rect(card,-202,32,55,55,{.055,.10,.085,1})
    local bind=rawget(_G,"MQ4_ICON_BIND");if bind then pcall(bind,card,ic,-202,32,42) end
   end
   local tx=ic and not x and 8 or -20
   local title=txt(card,tx,43,26,name);if title.SetRegionSize then title:SetRegionSize(ic and not x and 316 or 388,34);title:SetHAlign(ANCHOR_MIDDLE) end
   local details=x and ((x.kind=="alternative" and "Альтернатива") or (x.kind=="optional" and "Дополнительно") or "Удаление") or (desc[c.num] or (c.needsHost and "Требуются права хоста" or "Сторонняя команда"))
   if c.num=="M4-25" and not x then local v=tonumber(rawget(_G,"MQ18_HEAL_PROFILE")) or 2;details="Лечение "..(({"25 → 60%","35 → 70%","50 → 85%"})[v] or "35 → 70%") end
   local d=txt(card,tx,10,20,details,{.74,.81,.72,1});if d.SetRegionSize then d:SetRegionSize(ic and not x and 316 or 388,26);d:SetHAlign(ANCHOR_MIDDLE) end
   if (qos or c.num=="17") and not x then
    btn(card,204,36,52,48,self.favs[c.num] and "−" or "+",function()
     self.favsTouched=true;self.favs[c.num]=not self.favs[c.num] or nil
     local keys={};for k in pairs(self.favs) do keys[#keys+1]=k end;table.sort(keys)
     TheSim:SetPersistentString("mq18_favorites",table.concat(keys,","),false)
     self:Refresh()
    end,self.favs[c.num] and {.43,.34,.19,1} or {.17,.29,.24,1})
   end
   local sy=-36
   if x then
    if x.pi then
     local selected=D.pm[x.pi]~=nil
     btn(card,-111,sy,205,50,selected and "Выключить" or "Выбрать",function() self:DoX(c,x) end)
    end
    btn(card,111,sy,205,50,"Запуск",function() self:RunX(c,x) end,{.27,.4,.30,1})
   elseif qos then
    local st=txt(card,-155,sy,20,statusname[state] or "—",state=="on" and {.57,.89,.67,1} or {.78,.78,.67,1})
    if st.SetRegionSize then st:SetRegionSize(140,32) end
    btn(card,9,sy,164,50,state=="on" and "Выключить" or "Включить",function() self:Do(c) end,state=="on" and {.37,.22,.20,1} or {.20,.42,.29,1})
    if c.num=="M4-25" then
     btn(card,170,sy,125,50,"Порог",function()
      local profile=(tonumber(rawget(_G,"MQ18_HEAL_PROFILE")) or 2)%3+1
      rawset(_G,"MQ18_HEAL_PROFILE",profile);TheSim:SetPersistentString("mq18_heal_profile",tostring(profile),false)
      self:Refresh()
     end,{.19,.30,.27,1})
    elseif state=="on" then btn(card,170,sy,125,50,"Обновить",function() self:Run(c,nil) end,{.19,.30,.27,1})
    else btn(card,170,sy,125,50,"Разово",function() self:Run(c,nil) end,{.19,.30,.27,1}) end
   else
    local st=txt(card,-180,sy,18,statusname[state] or "—",{.78,.82,.71,1});if st.SetRegionSize then st:SetRegionSize(110,32) end
    if state~="tool" then btn(card,-66,sy,108,50,state=="on" and "Выкл." or "Вкл.",function() self:Do(c) end) end
    btn(card,61,sy,126,50,"Запуск",function() if state=="tool" and self.armed~=c then self:Msg("Нажми «Запуск» ещё раз.") end;self:Run(c,nil) end,{.24,.39,.29,1})
    if state~="tool" and state~="none" then btn(card,180,sy,104,50,"Удалить",function() self:Del(c,nil,nil) end,{.38,.22,.20,1}) end
   end
  end
 end
end
function CS:ShowMode()
 if self.modeText then self.modeText:SetString(self.localFirst and "Офлайн" or "Онлайн") end
end
-- No global touch listeners in this layout: paging and taps never fight each other.
]==]
local constructor=[==[
local CS = Class(Screen, function(self)
 Screen._ctor(self,"MWTestCmdScreen")
 self.fi,self.top,self.rw,self.group=1,1,{},math.max(1,math.min(8,tonumber(rawget(_G,"MQ4_LAST_GROUP")) or 1))
 self.favs={};self.onlyOn=false
 rawset(_G,"MW_CSS_INSTANCE",self)
 local shade=self:AddChild(Image("images/global.xml","square.tex"));shade:SetVAnchor(ANCHOR_MIDDLE);shade:SetHAnchor(ANCHOR_MIDDLE);shade:ScaleToSize(4500,2600);shade:SetTint(.025,.045,.035,.83);shade:SetClickable(false)
 local r=self:AddChild(Widget("root"));self.root=r
 r:SetVAnchor(ANCHOR_MIDDLE);r:SetHAnchor(ANCHOR_MIDDLE);r:SetScaleMode(SCALEMODE_PROPORTIONAL)
 self:BuildToolkit()
end)

]==]
local build=[==[
function CS:BuildToolkit()
 local r=self.root
 rect(r,0,-3,1236,696,{.025,.045,.04,.9});rect(r,0,0,1230,690,{.30,.42,.35,1});rect(r,0,0,1226,686,{.065,.115,.10,1})
 rect(r,0,340,1222,4,{.79,.65,.38,1})
 rect(r,-507,-4,194,482,{.095,.17,.145,1})
 txt(r,-463,303,30,"DST TOOLKIT",{.97,.91,.76,1})
 txt(r,-284,303,22,"2.0.1",{.72,.80,.69,1})
 local _,ot=btn(r,-47,301,182,52,"HUD: "..(tonumber(rawget(_G,"TK_HUD_OPACITY")) or 60).."%",function()
  local current=tonumber(rawget(_G,"TK_HUD_OPACITY")) or 60
  local value=current==35 and 60 or current==60 and 85 or 35
  local set=rawget(_G,"TK_SET_OPACITY");if set then set(value,true) end
  self.hudOpacityText:SetString("HUD: "..value.."%");self:Msg("Видимость HUD: "..value.."%")
 end,{.21,.34,.29,1});self.hudOpacityText=ot
 local _,htoggle=btn(r,-280,252,205,42,rawget(_G,"TK_HUD_HIDDEN") and "Панели скрыты" or "Панели видны",function()
  local v=not rawget(_G,"TK_HUD_HIDDEN");local set=rawget(_G,"TK_SET_HIDDEN");if set then set(v,true) end
  self.hudPanelsText:SetString(v and "Панели скрыты" or "Панели видны")
  self:Msg(v and "Панели скрыты. Автоматизация продолжает работу." or "Панели снова видны.")
 end);self.hudPanelsText=htoggle
 self.subtitle=txt(r,-22,252,28,"")
 local function pausestate() return ThePlayer and ThePlayer._mqpause==true end
 local _,pt=btn(r,260,301,204,52,pausestate() and "Продолжить" or "Пауза",function()
  if not ThePlayer then return end
  ThePlayer._mqpause=not ThePlayer._mqpause
  self.pausetext:SetString(pausestate() and "Продолжить" or "Пауза")
  self:Msg(pausestate() and "Автоматизация на паузе." or "Автоматизация возобновлена.")
 end,{.42,.32,.19,1})
 self.pausetext=pt
 btn(r,527,301,146,52,"Закрыть",function() if TheFrontEnd:GetActiveScreen()==self then TheFrontEnd:PopScreen() end end,{.31,.23,.19,1})
 local _,ft=btn(r,509,252,174,42,"Все",function() self.onlyOn=not self.onlyOn;self.top=1;self:Refresh() end);self.filterText=ft
 local labels={"HP: числа","HP: проценты","HP: шкала"}
 local _,ht=btn(r,304,252,207,42,labels[tonumber(rawget(_G,"MQ18_HP_MODE")) or 1] or labels[1],function()
  local mode=(tonumber(rawget(_G,"MQ18_HP_MODE")) or 1)%3+1;rawset(_G,"MQ18_HP_MODE",mode)
  self.hpText:SetString(labels[mode]);TheSim:SetPersistentString("mq18_hp_mode",tostring(mode),false)
 end);self.hpText=ht
 self.tabs={}
 local tabart={"spear","lantern","backpack","seeds","meatballs","beef_bell","gears","amulet"}
 for i,g in ipairs(groups) do
  local idx=i
  local b,t=btn(r,-507,199-(i-1)*55,176,50,g[1],function()
   self.group=idx;rawset(_G,"MQ4_LAST_GROUP",idx);self.top=1;self.darmed=nil;self:Refresh()
  end)
  self.tabs[i]=b;t:SetPosition(i==8 and 0 or 12,0,0)
  if t.SetRegionSize then t:SetRegionSize(i==8 and 168 or 132,34) end
  local bind=rawget(_G,"MQ4_ICON_BIND");if bind and i~=8 then pcall(bind,b,tabart[i],-66,0,29) end
 end
 rect(r,100,-239,996,1,{.35,.49,.40,1})
 btn(r,-515,-300,150,52,"HUD",function() if rawget(_G,"TK_HUD_HIDDEN") then local set=rawget(_G,"TK_SET_HIDDEN");if set then set(false,true) end;self.hudPanelsText:SetString("Панели видны") end;self:OpenMover() end,{.21,.34,.29,1})
 btn(r,-333,-300,170,52,"Макрос",function() self:RunRunner() end,{.23,.42,.30,1})
 btn(r,-130,-300,92,52,"‹",function() self:Scroll(-1) end)
 self.pgt=txt(r,0,-300,27,"1 / 1")
 btn(r,130,-300,92,52,"›",function() self:Scroll(1) end)
 local _,mt=btn(r,331,-300,148,52,"Онлайн",function() self:ToggleMode() end);self.modeText=mt
 btn(r,518,-300,160,52,"Кэш меню",function() self:SaveOffline() end)
 self.msg=txt(r,100,-262,22,"+ добавляет в избранное · В макросе ≠ активность HUD",{.82,.86,.75,1})
 if self.msg.SetRegionSize then self.msg:SetRegionSize(995,32);self.msg:SetHAlign(ANCHOR_MIDDLE) end
 getP("mw_off_mode",function(m) if screenalive(self) then self.localFirst=m~=nil and m:sub(1,1)=="1";self:ShowMode() end end)
 getP("mq18_favorites",function(m) if screenalive(self) and not self.favsTouched then for id in (m or ""):gmatch("[^,]+") do self.favs[id]=true end;self:Refresh() end end)
 self:Refresh()
end
]==]
-- All patched functions are defined before open() invokes the constructor.
local ca=r:find("local CS = Class(Screen, function(self)",1,true)
local cb=r:find("function CS:Reload()",1,true)
local oa=r:find("local function open()",1,true)
if ca and cb and oa and ca<cb and cb<oa then
 local original=r
 r=r:sub(1,ca-1)..constructor..r:sub(cb,oa-1)..ui..build..r:sub(oa)
 local oldcallback='rawset(_G, "MW_BP_OPENING", false)\n        if not body then'
 local aa,bb=r:find(oldcallback,1,true)
 if aa then r=r:sub(1,aa-1)..'rawset(_G, "MW_BP_OPENING", false)\n        if not self.inst or not self.inst:IsValid() or TheFrontEnd:GetActiveScreen()~=self then return end\n        if not body then'..r:sub(bb+1) end
 local patched,why=loadstring(r);if not patched then N("DST Toolkit: несовместимое меню; "..tostring(why));return end
else N("DST Toolkit: изменился формат менеджера");return end
local o,e=pcall(function() assert(loadstring(r))() end);if not o then N(tostring(e)) end end,"GET")
return
end
if k=="kitchen" then
local p=ThePlayer
if not p then return end
p._mqkitchenreq=(p._mqkitchenreq or 0)+1;local token=p._mqkitchenreq
TheSim:GetPersistentString("mq18_kitchen",function(ok,t)
 if ThePlayer~=p or p._mqkitchenreq~=token then return end
 local a,e=pcall(function() assert(ok and t,"Переустанови Toolkit");assert(loadstring(t))()(on) end)
 if not a then Networking_SystemMessage(tostring(e)) end
end)
return
end
if ({till=true,farm=true,crop=true,smartpot=true,book=true})[k] then
local p=ThePlayer;p._mq18requests=p._mq18requests or {};local token=(p._mq18requests[k] or 0)+1;p._mq18requests[k]=token
TheSim:GetPersistentString((k=="farm" or k=="crop") and "mq18_farm" or "mq18_warly",function(ok,t)
if ThePlayer~=p or p._mq18requests[k]~=token then return end
local a,e=pcall(function() assert(ok and t,"Огород: переустанови Toolkit");assert(loadstring(t))()(k,on) end)
if not a then Networking_SystemMessage(tostring(e)) end
end);return
end
if ({localburn=true,day=true,gather=true,speed=true,fishing=true,heal=true})[k] then
local p=ThePlayer;p._mq18requests=p._mq18requests or {};local token=(p._mq18requests[k] or 0)+1;p._mq18requests[k]=token
TheSim:GetPersistentString("mq18_client",function(ok,t)
if ThePlayer~=p or p._mq18requests[k]~=token then return end
local a,e=pcall(function() assert(ok and t,"Команда: переустанови Toolkit");assert(loadstring(t))()(k,on) end)
if not a then Networking_SystemMessage(tostring(e)) end
end);return
end
local p=assert(ThePlayer,'Enter your world first')
local h=ChatHistory
local Q=p._mq4 or {}
p._mq4=Q
local function note(s)
 if s:match(' enabled$') or s:match(' off$') then return end
 Networking_SystemMessage('Toolkit: '..s)
end
local function cancel(t,key) if t[key] then t[key]:Cancel();t[key]=nil end end
local function kill(w) if w then w:Kill() end end
local function text(w,size,s,font) local t=w:AddChild(require('widgets/text')(font or CHATFONT or UIFONT or NUMBERFONT,size,s));t:SetClickable(false);return t end
local function panel(name,anchor,y)
local w=p.HUD:AddChild(require('widgets/widget')(name));w:SetHAnchor(ANCHOR_MIDDLE);w:SetVAnchor(anchor);w:SetPosition(0,y,0);w:SetClickable(false);w:Hide();return w
end
-- Anchor belongs to a stationary parent; the actual panel has ordinary local
-- position and scale, exactly as the mover expects.
local function movablePanel(key,name,y)
local root=p.HUD:AddChild(require('widgets/widget')(name..'Anchor'))
root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0);root:SetClickable(false)
local w=root:AddChild(require('widgets/widget')(name))
w:SetPosition(0,y,0);w:SetClickable(false);w:Hide()
Q[key..'root']=root
local mark=rawget(_G,'TK_HUD_MARK');if mark then mark(w) end;local anchorfn=rawget(_G,'TK_HUD_ANCHOR');if anchorfn then anchorfn(root) end
return w
end
local function icon(w,prefab,x,y,size,slot)
local I=require('widgets/image')
if slot then
local ok,b=pcall(function() return w:AddChild(I('images/hud.xml','equip_slot.tex')) end)
if ok and b then b:SetPosition(x,y,0);b:ScaleToSize(size+12,size+12);b:SetClickable(false);local tint=rawget(_G,'TK_HUD_TINT');if tint then tint(w,b,1,1,1,.65,'panel') end end
end
local bind=rawget(_G,"MQ4_ICON_BIND")
if bind then return bind(w,prefab,x,y,size) end
local t=text(w,15,'');t:SetPosition(x,y,0)
local function set(n) t:SetString(n and n:sub(1,4):upper() or '') end
set(prefab)
return set
end
local function editing() return rawget(_G,'MW_BP_SCREEN')~=nil end
local function actionready()
 if p._mqpause or p:HasTag('playerghost') or editing() or TheFrontEnd:GetActiveScreen()~=p.HUD or (p._mq7 and p._mq7.farmoptions) or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) then return nil end
 local inv=p.replica.inventory;local pc=p.components.playercontroller
 if not inv or not pc or not pc:IsEnabled() or pc:IsBusy() or pc:IsDoingOrWorking() or pc.placer or pc.deployplacer or inv:GetActiveItem() or inv:IsHeavyLifting() or p:GetBufferedAction() then return nil end
 local a=p._mq178r
 if a and a.heal and a.heal.wait then return nil end
 return pc,inv
end
local function netid(e)
 if not e then return nil end
 if TheWorld.ismastersim then return e.GUID end
 if not e.Network then return nil end
 local ok,id=pcall(function() return e.Network:GetNetworkID() end);id=ok and tonumber(id) or nil
 return id and id>0 and id or nil
end
local function visible(w,hasdata)
w._mq4present=not not hasdata
if hasdata or editing() then w:Show() else w:Hide() end
end
local function register(w,key)
p[key]=w;w.MW_bs=1;local mark=rawget(_G,'TK_HUD_MARK');if mark then mark(w) else w:SetScale(1) end
local function valid() return p[key]==w and w.inst and w.inst:IsValid() end
TheSim:GetPersistentString('mw_bp_pos',function(ok,s)
if not valid() or not ok or not s then return end
for line in s:gmatch('[^\n]+') do
local k,x,y=line:match('^([^=]+)=([%-%d%.]+),([%-%d%.]+)$')
if k==key and tonumber(x) and tonumber(y) then w:SetPosition(tonumber(x),tonumber(y),0);break end
end
end)
TheSim:GetPersistentString('mw_bp_mult',function(ok,s)
if not valid() or not ok or not s then return end
for line in s:gmatch('[^\n]+') do
local k,v=line:match('^([^=]+)=([%d%.]+)$')
if k==key and tonumber(v) then local m=math.max(.25,math.min(4,tonumber(v)));w.MW_mult=m;w:SetScale(m,m,m);break end
end
end)
end
local function tick(key,interval,fn)
Q[key]=p:DoPeriodicTask(interval,function() local ok,e=pcall(fn);if not ok then cancel(Q,key);note(key..': '..tostring(e)) end end,0)
end
local function remote(code)
if TheWorld.ismastersim then assert(loadstring('local p=ThePlayer;local _mq_local=true;'..code:gsub('TheNet:SystemMessage','ChatHistory:OnSystemMessage')))()
else local x,y,z=p.Transform:GetWorldPosition();TheNet:SendRemoteExecute('local p=ConsoleCommandPlayer();local _mq_local=false;'..code,x,z) end
end
local function hook()
if h.OnSystemMessage==h._mq5hook then return end
if h.OnSystemMessage==h._mq4hook and h._mq4old then h.OnSystemMessage=h._mq4old end
local old=h.OnSystemMessage
h._mq5hook=function(s,m,...)
if type(m)=='string' then
local id=m:sub(1,4)
if id=='M5X:' then
local q=ThePlayer and ThePlayer._mq4
local key,payload=m:sub(5):match('^([^:]+):(.*)$')
local fn=q and q.handlers and q.handlers[key]
if fn then local ok,e=pcall(fn,payload);if not ok then note(key..': '..tostring(e)) end end
return
end
if id=='M4B:' or id=='M4F:' then
local q=ThePlayer and ThePlayer._mq4;local w=q and q[id=='M4B:' and 'boss' or 'beef']
if w and w.recv then local ok,e=pcall(w.recv,w,m:sub(5));if not ok then w:Hide();note(tostring(e)) end end;return
end
end
return old(s,m,...)
end
h.OnSystemMessage=h._mq5hook
end
local function server(key,period,prefix,scan)
local code='if p.'..key..' then p.'..key..':Cancel();p.'..key..'=nil end;'
if scan then code=code..'local function scan() '..scan..' end;local last,lastsent; p.'..key..'=p:DoPeriodicTask('..period..',function() local ok,m=pcall(scan);if not ok then m="error:"..tostring(m);p.'..key..':Cancel();p.'..key..'=nil end;if m~=last or ('..tostring(prefix~='M5X:food:')..' and m~="none" and m~="" and (not lastsent or GetTime()-lastsent>=5)) then last=m;lastsent=GetTime();TheNet:SystemMessage('..string.format('%q',prefix)..'..m) end end,0)' end
remote(code)
end
local function watchdog(w)
p:DoTaskInTime(6,function() if Q[k]==w and not w.got then note(k..': no server data (host/admin required)') end end)
end
local function name(n) return STRINGS.NAMES[n:upper()] or n end
if k=='boss' then
cancel(Q,'anim');cancel(p,'_epanim');if p._bHUD and p._bHUD~=Q.boss then kill(p._bHUD) end;kill(Q.boss);Q.boss=nil;p._bHUD=nil
if not on then server('_bossTask',.5,'M4B:');note('Boss HP off');return end
hook()
local w=panel('EpicHP',ANCHOR_BOTTOM,200);Q.boss=w;p._bHUD=w
local style=rawget(_G,"MQ4_THEME_CARD");if style then pcall(style,w,0,1,530,68) end
w:SetScale(1)
w.tail=w:AddChild(require('widgets/image')('images/ui.xml','white.tex'));w.tail:SetTint(.95,.68,.30,.85);w.tail:SetClickable(false)
w.fill=w:AddChild(require('widgets/image')('images/ui.xml','white.tex'));w.fill:SetTint(.82,.31,.18,.94);w.fill:SetClickable(false)
w.title=text(w,32,'',HEADERFONT);w.title:SetPosition(0,12,0);w.title:SetColour(.98,.90,.70,1)
w.hp=text(w,25,'');w.hp:SetPosition(0,-12,0)
function w:recv(m)
self.got=true;self.last=GetTime()
local n,a,b,id=m:match('^([^|]+)|(%d+)|(%d+)|(%d+)$')
if not n then self.id=nil;self:Hide();if m:sub(1,6)=='error:' then note(m) end;return end
self.goal=math.min(1,tonumber(a)/math.max(1,tonumber(b)));if self.id~=id then self.v=self.goal;self.trail=self.goal;self.hold=0 elseif self.goal<(self.v or self.goal) then self.trail=math.max(self.trail or self.v,self.v);self.hold=GetTime()+.32 end;self.id=id
self.title:SetString(name(n));self.hp:SetString(a..' / '..b..' • '..math.floor(self.goal*100+.5)..'%');local l=500*self.v;self.fill:SetSize(math.max(1,l),20);self.fill:SetPosition((l-500)/2,-12,0);local t=500*(self.trail or self.v);self.tail:SetSize(math.max(1,t),20);self.tail:SetPosition((t-500)/2,-12,0);self:Show()
end
tick('anim',.05,function() if w.id and GetTime()-(w.last or 0)>12 then w.id=nil;w:Hide() end;if w.id then w.v=w.v+(w.goal-w.v)*.24;if GetTime()>=(w.hold or 0) then w.trail=(w.trail or w.v)+(w.goal-(w.trail or w.v))*.15 end;w.trail=math.max(w.v,w.trail or w.v);local l=500*w.v;local t=500*w.trail;w.fill:SetSize(math.max(1,l),20);w.fill:SetPosition((l-500)/2,-12,0);w.tail:SetSize(math.max(1,t),20);w.tail:SetPosition((t-500)/2,-12,0) end end)
server('_bossTask',.5,'M4B:',[=[local x,y,z=p.Transform:GetWorldPosition();local b,k;local mini={warg=true,spat=true,leif=true,leif_sparse=true,spiderqueen=true,lordfruitfly=true};for _,e in ipairs(TheSim:FindEntities(x,y,z,30,{'_combat'},{'INLIMBO','player'})) do local h=e.components.health;if h and not h:IsDead() and (e:HasTag('epic') or mini[e.prefab]) then local q=p:GetDistanceSqToInst(e);if (p.components.combat and p.components.combat.target==e) or e.components.combat.target==p then q=q-1000 end;if not k or q<k then b,k=e,q end end end;if not b then return 'none' end;local h=b.components.health;return string.format('%s|%.0f|%.0f|%d',b.prefab,h.currenthealth,h.maxhealth,b.GUID)]=]);watchdog(w)
elseif k=='beef' then
cancel(Q,'beefvis')
if Q.beef then kill(Q.beef);Q.beef=nil end
kill(Q.beefroot);Q.beefroot=nil;p._mq4beef=nil;p._mq4beef2=nil
if p._mwbh then kill(p._mwbh);p._mwbh=nil end
if p._bt then cancel(p,'_bt');if p._bw then kill(p._bw);p._bw=nil end end
if not on then server('_bs',3,'M4F:');note('Beefalo HUD off');return end
hook();local w=movablePanel('beef','BeefaloHUD',-125);Q.beef=w
local style=rawget(_G,'MQ4_THEME_CARD');if style then pcall(style,w,0,0,456,190) end
local vals={};local names={'Приручение','Послушание','Сытость'};local icons={'beef_bell','saddle_basic','cutgrass'}
for i=1,3 do
local x=(i-2)*142
icon(w,icons[i],x,0,88,true)
local caption=text(w,24,names[i]);caption:SetPosition(x,69,0);caption:SetColour(.94,.78,.46,1)
vals[i]=text(w,32,'--');vals[i]:SetPosition(x,-72,0)
end
w.hasdata=false
function w:recv(m)
self.got=true;self.last=GetTime()
local a,b,c=m:match('^Tame ([%d%.]+)%% | Obey ([%d%.]+)%%\nFood ([%d%.]+)%%$')
self.hasdata=a~=nil
local v={tonumber(a),tonumber(b),tonumber(c)}
for i=1,3 do
local n=v[i];vals[i]:SetString(n and string.format(i==1 and '%.2f%%' or '%.0f%%',n) or '--')
if n and ((i==2 and n<50) or (i==3 and n<25)) then vals[i]:SetColour(1,.36,.25,1)
else vals[i]:SetColour(.96,.92,.79,1) end
end
if m:sub(1,6)=='error:' then note(m) end
visible(self,self.hasdata)
end
register(w,'_mq4beef2');visible(w,false)
tick('beefvis',.5,function() if w.hasdata and GetTime()-(w.last or 0)>12 then w.hasdata=false end;visible(w,w.hasdata) end)
server('_bs',3,'M4F:',[=[local x,y,z=p.Transform:GetWorldPosition();local b,k;for _,e in ipairs(TheSim:FindEntities(x,y,z,30,{'beefalo'},{'INLIMBO'})) do local c=e.components;if e.prefab=='beefalo' and c.domesticatable and c.hunger and (not c.health or not c.health:IsDead()) then local q=p:GetDistanceSqToInst(e);if e.GetBeefBellOwner and e:GetBeefBellOwner()==p then q=q-1000 end;if p.components.rider and p.components.rider:GetMount()==e then q=q-2000 end;if not k or q<k then b,k=e,q end end end;if not b then return 'none' end;local d=b.components.domesticatable;return string.format('Tame %.2f%% | Obey %.0f%%\nFood %.0f%%',d:GetDomestication()*100,d:GetObedience()*100,b.components.hunger:GetPercent()*100)]=]);watchdog(w)
elseif k=='cook' then
cancel(Q,'cooktask');kill(Q.cook);Q.cook=nil;kill(Q.cookroot);Q.cookroot=nil;p._mq4cook=nil;p._mq4cook2=nil
if not on then note('Craft Pot off');return end
local cooking=require('cooking');local w=movablePanel('cook','CraftPot',-305);Q.cook=w
local style=rawget(_G,'MQ4_THEME_CARD');if style then pcall(style,w,5,0,468,144) end
local dish=icon(w,'cookpot',-165,0,116,true)
local label=text(w,32,'Казан');label:SetPosition(68,18,0);label:SetColour(.94,.78,.46,1)
local sub=text(w,25,'0 / 4');sub:SetPosition(68,-20,0);sub:SetColour(.96,.92,.79,1)
register(w,'_mq4cook2')
local alias={cookedsmallmeat='smallmeat_cooked',cookedmonstermeat='monstermeat_cooked',cookedmeat='meat_cooked'}
local last
tick('cooktask',.35,function()
local inv=p.replica.inventory;local pot
for e in pairs(inv:GetOpenContainers() or {}) do if e.prefab=='cookpot' or e.prefab=='portablecookpot' or e.prefab=='archive_cookpot' then pot=e;break end end
if not pot or not pot.replica.container then
if last then dish('cookpot');label:SetString('Казан');sub:SetString('0 / 4') end
last=nil;visible(w,false);return
end
visible(w,true)
local names,tags,items={},{},{};local c=pot.replica.container
for i=1,4 do local b=c:GetItemInSlot(i);if b then local n=alias[b.prefab] or b.prefab;items[#items+1]=n;names[n]=(names[n] or 0)+1;local d=cooking.ingredients[n];if d then for key,v in pairs(d.tags or {}) do tags[key]=(tags[key] or 0)+v end end end end
local sig=tostring(pot.GUID)..':'..pot.prefab..':'..table.concat(items,',');if last==sig then return end;last=sig
local out={};if #items==4 then
local best=-math.huge
for n,r in pairs(cooking.recipes[pot.prefab] or {}) do local priority=r.priority or 0;local ok,match=pcall(r.test,pot.prefab,names,tags);if (r.weight or 1)>0 and priority>=best and ok and match then if priority>best then out={};best=priority end;out[#out+1]={n=r.name or n,r=r} end end
table.sort(out,function(a,b) return a.n<b.n end)
end
if #items<4 then
dish('cookpot');label:SetString('Казан');sub:SetString(#items..' / 4')
elseif #out==0 then dish('cookpot');label:SetString('Неизвестный рецепт');sub:SetString('4 / 4')
elseif #out==1 then
local r=out[1].r;dish(out[1].n);label:SetString(name(out[1].n))
if type(r.health)=='number' and type(r.hunger)=='number' and type(r.sanity)=='number' then sub:SetString(string.format('Зд %+.0f  Еда %+.1f  Расс %+.0f',r.health,r.hunger,r.sanity)) else sub:SetString('4 / 4') end
else
dish(out[1].n);label:SetString(name(out[1].n));sub:SetString('Вариант (+'..(#out-1)..')')
end
visible(w,true)
end)
elseif k=='light' then
cancel(Q,'lighttask');if not on then note('Auto Light off');return end
local rank={lantern=1,torch=2,lighter=3}
local nexttry=0
tick('lighttask',.75,function()
if not TheWorld.state.isnight or GetTime()<nexttry then return end
local pc,inv=actionready();if not pc or inv:GetEquippedItem(EQUIPSLOTS.HANDS) then return end
local best,score
local function scan(items)
 for _,i in pairs(items or {}) do
  if i and i:IsValid() then
   local r=rank[i.prefab];local eq=i.replica.equippable;local it=i.replica.inventoryitem
   local cls=it and it.classified;local pct=cls and cls.percentused and cls.percentused:value()
   if r and eq and eq:EquipSlot()==EQUIPSLOTS.HANDS and not eq:IsRestricted(p) and it and it:IsGrandOwner(p) and not i:HasTag('fueldepleted') and pct~=0 and (not score or r<score) then best,score=i,r end
  end
 end
end
scan(inv:GetItems());local bag=inv:GetOverflowContainer();if bag then scan(bag:GetItems()) end
if best then
 nexttry=GetTime()+2
 if pc.ismastersim then p.components.inventory:EquipActionItem(best)
 elseif RPC.EquipActionItem then SendRPCToServer(RPC.EquipActionItem,best) end
end
end)

elseif k=='food' then
Q.handlers=Q.handlers or {};Q.handlers.food=nil;Q.foodvalues=nil
local it=require('widgets/itemtile');local ib=require('widgets/inventorybar')
-- Keep original hooks reversible; the existing item description remains intact.
if not it._mq5desc then it._mq5desc=it.GetDescriptionString end
if not ib._mq5desc then ib._mq5desc=ib.GetDescriptionString end
if not on then
it.GetDescriptionString=it._mq5desc;ib.GetDescriptionString=ib._mq5desc
server('_mq5food',3,'M5X:food:');note('Food Values off');return
end
hook();Q.foodvalues={}
local recipe={};local co=require('cooking')
for _,set in pairs(co.recipes or {}) do for n,r in pairs(set) do if type(r)=='table' and type(r.health)=='number' and type(r.hunger)=='number' and type(r.sanity)=='number' then recipe[n]={r.health,r.hunger,r.sanity} end end end
local function suffix(item)
if not item or not item:IsValid() then return '' end
local q=ThePlayer and ThePlayer._mq4;if not q or not q.foodvalues then return '' end
local id=netid(item);local v=id and q.foodvalues[id];local est=false
if not v then v=recipe[item.prefab];est=true end
if not v then return '' end
return string.format('\n%sЗд %+.1f  Еда %+.1f  Расс %+.1f',est and '~ ' or '',v[1],v[2],v[3])
end
it.GetDescriptionString=function(self,...) return (it._mq5desc(self,...) or '')..suffix(self.item) end
ib.GetDescriptionString=function(self,item,...) return (ib._mq5desc(self,item,...) or '')..suffix(item) end
Q.handlers.food=function(m)
if m:sub(1,6)=='error:' then note(m);return end
local t={}
for id,a,b,c in m:gmatch('(%d+),([%-%d%.]+),([%-%d%.]+),([%-%d%.]+);') do t[tonumber(id)]={tonumber(a),tonumber(b),tonumber(c)} end
Q.foodvalues=t
end
server('_mq5food',3,'M5X:food:',[=[
local inv=p.components.inventory;if not inv then return '' end
local out,seen={},{}
local function add(i)
if not i or seen[i] then return end;seen[i]=true
local e=i.components.edible
if e and #out<100 then
local ok,a,b,c=pcall(function() return e:GetHealth(p),e:GetHunger(p),e:GetSanity(p) end)
local nid=_mq_local and i.GUID or (i.Network and tonumber(i.Network:GetNetworkID()))
if ok and type(nid)=='number' and nid>0 and type(a)=='number' and type(b)=='number' and type(c)=='number' then out[#out+1]=string.format('%d,%.1f,%.1f,%.1f;',nid,a,b,c) end
end
end
for _,i in pairs(inv.itemslots or {}) do add(i) end;add(inv:GetActiveItem())
local bag=inv:GetOverflowContainer();if bag then for _,i in pairs(bag.slots or {}) do add(i) end end
for e in pairs(inv.opencontainers or {}) do local c=e.components and e.components.container;if c then for _,i in pairs(c.slots or {}) do add(i) end end end
table.sort(out);return table.concat(out)
]=])
elseif k=='damage' then
Q.handlers=Q.handlers or {};Q.handlers.damage=nil
cancel(Q,'damageanim');kill(Q.damageroot);Q.damageroot=nil;Q.damagepop=nil
remote([=[if p._mq5damage then p:RemoveEventCallback('onhitother',p._mq5damage);p._mq5damage=nil end]=])
if not on then note('Damage Numbers off');return end
hook()
local root=p.HUD:AddChild(require('widgets/widget')('DamageNumbers'));root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_MIDDLE);root:SetScaleMode(SCALEMODE_PROPORTIONAL);root:SetPosition(0,0,0);root:SetClickable(false);Q.damageroot=root;Q.damagepop={}
Q.handlers.damage=function(m)
local id,amount=m:match('^(%d+),([%d%.]+)$');if not amount then return end
local n=tonumber(amount);if not n or n<=0 then return end
local idnum=tonumber(id);local now=GetTime()
for _,pop in ipairs(Q.damagepop) do
 if pop.id==idnum and now-pop.start<.13 then pop.amount=pop.amount+n;pop.w:SetString(string.format('-%.0f',pop.amount));return end
end
if #Q.damagepop>=8 then kill(table.remove(Q.damagepop,1).w) end
local w=text(root,n>=100 and 42 or 34,string.format('-%.0f',n));w:SetColour(1,.73,.32,1)
Q.damagepop[#Q.damagepop+1]={w=w,id=idnum,amount=n,start=now,x=0,y=45}
end
tick('damageanim',.05,function()
local W,H=TheSim:GetScreenSize();local scale=math.min(W/1280,H/720);if scale<=0 then return end
for i=#Q.damagepop,1,-1 do
local v=Q.damagepop[i];local t=GetTime()-v.start
if t>=.85 then kill(v.w);table.remove(Q.damagepop,i)
else
local target=v.target
if (not target or not target:IsValid()) and GetTime()>=(v.nextscan or 0) then
 v.nextscan=GetTime()+.25
 local x,y,z=p.Transform:GetWorldPosition()
 for _,e in ipairs(TheSim:FindEntities(x,y,z,30,{'_combat'},{'INLIMBO'})) do if netid(e)==v.id then target=e;v.target=e;break end end
end
if target and target:IsValid() then
local x,y,z=target.Transform:GetWorldPosition()
local ok,sx,sy=pcall(function() return TheSim:GetScreenPos(x,y+1.5,z) end)
if ok and type(sx)=='number' and type(sy)=='number' then
v.x=math.max(-W/(2*scale)+55,math.min(W/(2*scale)-55,(sx-W/2)/scale))
v.y=math.max(-H/(2*scale)+70,math.min(H/(2*scale)-110,(sy-H/2)/scale))
end
end
v.w:SetPosition(v.x+(i%3-1)*18,v.y+t*58,0);v.w:SetColour(1,.75,.30,math.min(1,(.85-t)/.22))
end
end
end)
remote([=[p._mq5damage=function(_,d) local n=d and d.damageresolved;local t=d and (d.redirected or d.target);if t and type(n)=='number' and n>0 then local id=_mq_local and t.GUID or (t.Network and tonumber(t.Network:GetNetworkID()));if id and id>0 then TheNet:SystemMessage('M5X:damage:'..id..','..string.format('%.1f',n)) end end end;p:ListenForEvent('onhitother',p._mq5damage)]=])
elseif k=='fuel' then
cancel(Q,'fueltask')
if not on then note('Auto Fuel off');return end
-- Use the ordinary inventory action, never create fuel or modify percentages.
local lamps={lantern=true};local fuels={lightbulb=1,fireflies=2}
local last=0
tick('fueltask',1,function()
local pc,inv=actionready();if not pc then return end
local lamp=inv:GetEquippedItem(EQUIPSLOTS.HANDS);if not lamp or not lamps[lamp.prefab] then return end
local n
local f=lamp.components and lamp.components.fueled
if f then n=f:GetPercent()*100 else
local ii=lamp.replica.inventoryitem;local c=ii and ii.classified
if c and c.percentused then n=c.percentused:value() end
end
if not n or n>20 or n<0 or GetTime()-last<4 then return end
local best,rank
local function scan(items) for _,i in pairs(items or {}) do local r=fuels[i.prefab];if r and i:IsValid() and (not rank or r<rank) then best,rank=i,r end end end
scan(inv:GetItems());local bag=inv:GetOverflowContainer();if bag then scan(bag:GetItems()) end
if best then
local a=pc:GetItemUseAction(best,lamp)
if a and a.target==lamp and (a.action==ACTIONS.ADDFUEL or a.action==ACTIONS.ADDWETFUEL) then
 last=GetTime()
 if pc.ismastersim then p.components.inventory:ControllerUseItemOnItemFromInvTile(lamp,best,a.action.code,a.action.mod_name)
 elseif RPC.ControllerUseItemOnItemFromInvTile then SendRPCToServer(RPC.ControllerUseItemOnItemFromInvTile,a.action.code,lamp,best,a.action.mod_name) end
end
end
end)
elseif k=='buff' or k=='fire' or k=='ride' then
local key='_mq4'..k;local task='_mq5'..k
Q.handlers=Q.handlers or {};Q.handlers[k]=nil
cancel(Q,k..'vis');kill(Q[k]);Q[k]=nil;kill(Q[k..'root']);Q[k..'root']=nil;p[key]=nil
if not on then server(task,1,'M5X:'..k..':');note(k..' off');return end
hook()
local root=p.HUD:AddChild(require('widgets/widget')('Toolkit'..k..'Anchor'));root:SetHAnchor(ANCHOR_LEFT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0);root:SetClickable(false);Q[k..'root']=root
local w=root:AddChild(require('widgets/widget')('Toolkit'..k));Q[k]=w
local ys={fire=-180,ride=-300,buff=-420};w:SetPosition(145,ys[k],0);w:SetClickable(false);local mark=rawget(_G,'TK_HUD_MARK');if mark then mark(w) end;local anchorfn=rawget(_G,'TK_HUD_ANCHOR');if anchorfn then anchorfn(root) end
local style=rawget(_G,'MQ4_THEME_CARD');if style then pcall(style,w,0,0,280,k=='buff' and 126 or 94) end
local icons={fire='torch',ride='saddle_basic',buff='jellybeans'}
local title={fire='Горение',ride='Езда верхом',buff='Эффекты'}
local seticon=icon(w,icons[k],-112,0,45,true)
local heading=text(w,26,title[k]);heading:SetPosition(20,36,0);heading:SetColour(.94,.78,.46,1)
local label=text(w,23,'--');label:SetPosition(20,-11,0);label:SetColour(.96,.92,.79,1)
local function timefmt(n)
if not n or n<0 then return '--:--' end
n=math.ceil(n);return string.format('%d:%02d',math.floor(n/60),n%60)
end
local present=false;local last=GetTime();local received=false
local function pretty(n)
local names=STRINGS.NAMES;local v=names[n:upper()] or n:gsub('^buff_',''):gsub('_',' ')
-- Limit the number of characters without cutting multibyte names.
local cut=0;local count=0
for i in v:gmatch('()[%z\1-\127\194-\244]') do count=count+1;if count==15 then cut=i-1;break end end
return cut>0 and (v:sub(1,cut)..'…') or v
end
Q.handlers[k]=function(m)
received=true;last=GetTime()
if m:sub(1,6)=='error:' then note(m);present=false
elseif m=='none' or m=='' then present=false
else
local lines={};local first;local count=0
for name,n,state in m:gmatch('([^|;]+)|([%-%d%.]+)|([^;]+);') do
local seconds=tonumber(n);first=first or name;count=count+1
if #lines<3 then lines[#lines+1]=(k=='ride' and '' or pretty(name)..' ')..(state=='paused' and '~' or '')..timefmt(seconds) end
end
present=#lines>0
if count>3 then lines[3]=lines[3]..' +'..(count-3) end
if present then label:SetString(table.concat(lines,'\n'));if k=='fire' then seticon(first) end end
end
if not present then label:SetString('--');seticon(icons[k]) end
visible(w,present)
end
register(w,key);visible(w,false)
tick(k..'vis',.5,function() if present and GetTime()-last>8 then present=false end;visible(w,present) end)
local scan
if k=='ride' then scan=[=[
local r=p.components.rider;local m=r and r:GetMount()
if not m or m.prefab~='beefalo' then return 'none' end
local n=GetTaskRemaining(m._bucktask);if n<0 then return 'none' end
return string.format('beefalo|%.0f|live;',n)
]=]
elseif k=='fire' then scan=[=[
local inv=p.components.inventory;local out={}
local function add(e)
local f=e and e.components.fueled
if not f or f.currentfuel<=0 then return end
local rate=f.rate or 1;if f.rate_modifiers then rate=rate*f.rate_modifiers:Get() end
if rate<=0 then return end
out[#out+1]=string.format('%s|%.0f|%s;',e.prefab,f.currentfuel/rate,f.consuming and 'live' or 'paused')
end
local allowed={lantern=true,torch=true,minerhat=true,pumpkin_lantern=true, lighter=true,nightstick=true}
local seen={}
if inv then for _,slot in ipairs({EQUIPSLOTS.HANDS,EQUIPSLOTS.HEAD}) do local e=inv:GetEquippedItem(slot);if e and allowed[e.prefab] and not seen[e] then seen[e]=true;add(e) end end end
local x,y,z=p.Transform:GetWorldPosition();local best,dist
local fires={campfire=true,firepit=true,coldfire=true,coldfirepit=true,lantern=true,pumpkin_lantern=true}
for _,e in ipairs(TheSim:FindEntities(x,y,z,8,nil,{'INLIMBO'})) do local f=e.components.fueled;if fires[e.prefab] and f and f.consuming and not seen[e] then local d=p:GetDistanceSqToInst(e);if not dist or d<dist then best,dist=e,d end end end
if best then add(best) end
return #out>0 and table.concat(out) or 'none'
]=]
else scan=[=[
local d=p.components.debuffable;if not d then return 'none' end
local out={}
for name,v in pairs(d.debuffs or {}) do
local e=v.inst;local t=e and e.components.timer
if t then
local n
for key in pairs(t.timers or {}) do local sec=t:GetTimeLeft(key);if sec and sec>=0 and (not n or sec>n) then n=sec end end
if n then out[#out+1]=string.format('%s|%.0f|live;',e.prefab or name,n) end
end
end
table.sort(out);return #out>0 and table.concat(out) or 'none'
]=] end
server(task,1,'M5X:'..k..':',scan)
p:DoTaskInTime(6,function() if Q[k]==w and not received then note(k..': no server data (host/admin required)') end end)
else error('Unknown feature '..tostring(k)) end
note(k..' enabled')
end
]====]
local f,e=loadstring(s)
if not f then Networking_SystemMessage(tostring(e));return end
local function installMenuButton(p)
 if not p or not p.HUD then return end
 if p._mq4menuroot and p._mq4menuroot.inst and p._mq4menuroot.inst:IsValid() then p._mq4menuroot:Kill() end
 local W=require("widgets/widget");local B=require("widgets/imagebutton");local T=require("widgets/text")
 local root=p.HUD:AddChild(W("ToolkitMenuAnchor"));root:SetHAnchor(ANCHOR_RIGHT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0);p._mq4menuroot=root
 local w=root:AddChild(W("ToolkitMenuButton"));w:SetPosition(-72,-112,0);w.MW_bs=1;w._tkHud=true;w._mq4present=true;p._mq4menu=w
 local b=w:AddChild(B("images/global.xml","square.tex","square.tex","square.tex"));b.image:ScaleToSize(104,48);local tint=rawget(_G,"TK_HUD_TINT");if tint then tint(w,b.image,.19,.34,.26,.98,"button") else b.image:SetTint(.19,.34,.26,.6) end
 if b.SetFocusScale then b:SetFocusScale(1,1,1) end
 local t=b:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,23,"Toolkit"));t:SetColour(.98,.93,.78,1);t:SetClickable(false)
 b:SetOnClick(function()
  if rawget(_G,"MW_BP_SCREEN") or TheFrontEnd:GetActiveScreen()~=p.HUD then return end
  TheSim:GetPersistentString("mq4_pack",function(ok,data)
   if ok and data and p._mq4menu==w and w.inst and w.inst:IsValid() and TheFrontEnd:GetActiveScreen()==p.HUD then
    local yes,err=pcall(function() assert(loadstring(data))()("menu") end);if not yes then Networking_SystemMessage(tostring(err)) end
   end
  end)
 end)
 TheSim:GetPersistentString("mw_bp_pos",function(ok,data)
  if not ok or not data or p._mq4menu~=w or not w.inst:IsValid() then return end
  for l in data:gmatch("[^\n]+") do local n,x,y=l:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$");if n=="_mq4menu" and tonumber(x) and tonumber(y) then w:SetPosition(tonumber(x),tonumber(y),0);break end end
 end)
 TheSim:GetPersistentString("mw_bp_mult",function(ok,data)
  if not ok or not data or p._mq4menu~=w or not w.inst:IsValid() then return end
  for l in data:gmatch("[^\n]+") do local n,v=l:match("^([^=]+)=([%d%.]+)$");if n=="_mq4menu" and tonumber(v) then local m=math.max(.5,math.min(2.5,tonumber(v)));w.MW_mult=m;w:SetScale(m,m,m);break end end
 end)
end
local function launch()
 local p=ThePlayer
 if not p or not p.HUD then return end
 TheSim:GetPersistentString("mq18_heal_profile",function(ok,value) local m=tonumber(value);if ok and m and m>=1 and m<=3 then rawset(_G,"MQ18_HEAL_PROFILE",m) end end)
TheSim:GetPersistentString("mq18_hp_mode",function(ok,value) local m=tonumber(value);if ok and m and m>=1 and m<=3 then rawset(_G,"MQ18_HP_MODE",m) end end)
local presentation_ok,presentation_error=pcall(installPresentation,ThePlayer)
if not presentation_ok then Networking_SystemMessage("Toolkit visual setup: "..tostring(presentation_error)) end
 if p._mq18requests then for k,v in pairs(p._mq18requests) do p._mq18requests[k]=v+1 end end
 p._mqkitchenreq=(p._mqkitchenreq or 0)+1
 local kitchen=p._mqkitchen
 if kitchen then kitchen.active=false;kitchen.options=false;if kitchen.task then kitchen.task:Cancel() end;for _,w in ipairs({kitchen.root,kitchen.panel}) do if w and w.inst and w.inst:IsValid() then w:Kill() end end end
 p._mqkitchen=nil;p._mq4kitchen=nil
 local restorelight=p._mq4 and p._mq4.lighttask~=nil
 local restorefuel=p._mq4 and p._mq4.fueltask~=nil
 local restoregather=p._mq6 and p._mq6.gathertask~=nil
 -- Stop retired features already running in this world, without touching live retained tasks.
 local function clean(q,k,slot)
  if not q then return end
  if q[k.."task"] then q[k.."task"]:Cancel();q[k.."task"]=nil end
  for _,suffix in ipairs({"root","overlay"}) do
   local w=q[k..suffix];if w and w.inst and w.inst:IsValid() then w:Kill() end
   q[k..suffix]=nil
  end
  p[slot]=nil
 end
 if p then
  for _,k in ipairs({"range","armor","rarity","gather"}) do clean(p._mq6,k,"_mq4local"..k) end
  if p._mq4 then for _,key in ipairs({"lighttask","fueltask"}) do if p._mq4[key] then p._mq4[key]:Cancel();p._mq4[key]=nil end end end
  local q=p._mq6
  if q and q.raritymarks then
   for _,w in pairs(q.raritymarks) do if w and w.inst and w.inst:IsValid() then w:Kill() end end
   q.raritymarks=nil
  end
  clean(p._mq7,"memory","_mq4farmmemory")
  -- Replace old running gardening closures only on explicit reload.
  for _,k in ipairs({"till","farm","crop"}) do clean(p._mq7,k,"_mq4farm"..k) end
  if p._mq7 then
   p._mq7.memoryenabled=false;p._mq7.tilling=false;p._mq7.farmmode=0
   p._mq7.smartplan=nil;p._mq7.preview=nil;p._mq7.farmoptions=false
  end
 end
 if p and p._mqabi_retreat then
  local v=p._mqabi_retreat;v.active=false
  if v.task then v.task:Cancel() end
  if v.root and v.root.inst and v.root.inst:IsValid() then v.root:Kill() end
  p._mqabi_retreat=nil;p._mq4auto_abigail=nil
 end
 if p and p._mq178r then
  for k,v in pairs(p._mq178r) do
   v.active=false;if v.unhook then v.unhook() end
   if v.task then v.task:Cancel() end
   if v.root and v.root.inst and v.root.inst:IsValid() then v.root:Kill() end
   p["_mq4auto_"..k]=nil
  end
  p._mq178r=nil
 end
 if p and p._mq178_requests then for k,v in pairs(p._mq178_requests) do p._mq178_requests[k]=v+1 end end
 Networking_SystemMessage("DST Toolkit 2.0.1 • меню, HUD, HP, огород и кухня")
 TheSim:SetPersistentString("mq4_pack",s,false,function()
  local ok,err=pcall(function()
   if ThePlayer~=p or not p:IsValid() then return end
   installMenuButton(p)
   local apply=f()
   if restorelight then apply("light",true) end
   if restorefuel then apply("fuel",true) end
   if restoregather then apply("gather",true) end
   rawset(_G,"MW_CSS_OPENING",false);apply("menu")
  end)
  if not ok then Networking_SystemMessage(tostring(err)) end
 end)
 
end
-- Stage every module in memory and compile before changing persistent packs.
local bootplayer=ThePlayer
local token={}
rawset(_G,"MQ4_BOOT_TOKEN",token)
local base="https://raw.githubusercontent.com/wellsmoke93-cmd/dst-mobile-qol./"
local modules={
 {"mq18_client","d4acb0fea83a5db5863d2c8222271924d9a5fd3a/dst_toolkit_2_0_1_client.lua"},
 {"mq18_warly","d4acb0fea83a5db5863d2c8222271924d9a5fd3a/dst_toolkit_2_0_1_warly.lua"},
 {"mq18_farm","d4acb0fea83a5db5863d2c8222271924d9a5fd3a/dst_toolkit_2_0_1_farm.lua"},
 {"mq18_kitchen","d4acb0fea83a5db5863d2c8222271924d9a5fd3a/dst_toolkit_2_0_1_kitchen.lua"},
}
local function still()
 return rawget(_G,"MQ4_BOOT_TOKEN")==token and ThePlayer==bootplayer and bootplayer and bootplayer:IsValid() and bootplayer.HUD
end
local function abort(msg)
 if still() then rawset(_G,"MQ4_BOOT_TOKEN",nil);Networking_SystemMessage("Toolkit: "..msg) end
end
local staged={}
bootplayer:DoTaskInTime(40,function() if still() then abort("Загрузка прервана по тайм-ауту. Попробуй снова.") end end)
local function save(i)
 if not still() then return end
 if i>#modules then rawset(_G,"MQ4_BOOT_TOKEN",nil);launch();return end
 TheSim:SetPersistentString(modules[i][1],staged[i],false,function()
  if not still() then return end
  TheSim:GetPersistentString(modules[i][1],function(ok,value)
   if not still() then return end
   if not ok or value~=staged[i] then abort("Ошибка записи модуля; старый запуск сохранён.");return end
   save(i+1)
  end)
 end)
end
local function fetch(i)
 if not still() then return end
 if i>#modules then save(1);return end
 TheSim:QueryServer(base..modules[i][2],function(a,b,code)
  if not still() then return end
  if not a or not b or (code and code~=200) then abort("Не удалось скачать модуль. Предыдущая версия сохранена.");return end
  local m,e=loadstring(a)
  if not m or not a:find("DST Toolkit 2.0.1 / native module",1,true) then abort("Ошибка модуля: "..tostring(e or "неверная версия"));return end
  staged[i]=a;fetch(i+1)
 end,"GET")
end
fetch(1)
