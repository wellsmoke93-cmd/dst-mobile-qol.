-- DST Mobile QoL 4: bootstrap v2.0.0 (35 commands, QoL Studio R25)
if not rawget(_G,"ThePlayer") or not ThePlayer.HUD then if rawget(_G,"Networking_SystemMessage") then Networking_SystemMessage("QoL: switch to Local console in your world") else print("QoL: switch to Local console in your world") end;return end
if rawget(_G,"MW_BP_SCREEN") or rawget(_G,"MQ4_HUD_SAVING") then Networking_SystemMessage("QoL: закрой редактор после сохранения");return end
-- Presentation helpers only: no server-side health or gameplay changes.
local function installPresentation(p)
 local W=require("widgets/widget")
 local I=require("widgets/image")
 local T=require("widgets/text")
 -- Shared visual system. Only noninteractive native images, no external textures.
 local function themeCard(parent,x,y,w,h)
  local function layer(dx,dy,ww,hh,r,g,b,a)
   local q=parent:AddChild(I("images/global.xml","square.tex"))
   q:SetPosition(x+dx,y+dy,0);q:ScaleToSize(ww,hh);q:SetTint(r,g,b,a);q:SetClickable(false);return q
  end
  -- HUD only: one translucent backing and a hairline accent.
  layer(0,0,w,h,.045,.075,.08,.14)
  layer(0,h/2-1,w-5,2,.47,.72,.61,.27)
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
  t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(.99,.88,.95,1);t:Hide()
  local function set(v)
   im:Hide();t:Hide();if not v then return end
   local names={v};for _,a in ipairs(alternatives[v] or {}) do names[#names+1]=a end
   for _,a in ipairs(names) do
    local path,tex=atlas(a)
    if path then
     local ok=pcall(function() im:SetTexture(path,tex);im:SetPosition(x,y,0);im:ScaleToSize(size,size);im:Show() end)
     if ok then return end
    end
   end
   -- Some mobile engines lack the atlas probe. In that case attempt the game's
   -- registered texture, but retain an always-visible semantic caption.
   if not TheSim.AtlasContains and type(GetInventoryItemAtlas)=="function" then
    pcall(function() local a=GetInventoryItemAtlas(v..".tex");if a then im:SetTexture(a,v..".tex");im:ScaleToSize(size*.76,size*.76);im:SetPosition(x,y+size*.12,0);im:Show() end end)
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
  local ww=math.max(.1,width);x=x or 0;y=y or 0
  if im._mqwidth~=ww or im._mqheight~=height then im._mqwidth=ww;im._mqheight=height;im:SetSize(ww,height) end
  if im._mqx~=x or im._mqy~=y then im._mqx=x;im._mqy=y;im:SetPosition(x,y,0) end
 end
 local function tint(im,r,g,b,a)
  if im._mqr~=r or im._mqg~=g or im._mqb~=b or im._mqa~=a then im._mqr=r;im._mqg=g;im._mqb=b;im._mqa=a;im:SetTint(r,g,b,a) end
 end
 local function lerp(a,b,t) return a+(b-a)*t end
 local function clamp(v) return math.max(0,math.min(1,v)) end
 local function resetbar(b)
  if b._mqstyle and alive(b._mqstyle.root) then b._mqstyle.root:Kill() end
  b._mqstyle=nil
  for _,w in ipairs({b.g,b.f,b.t}) do if alive(w) then w:Show() end end
 end
 local function skin(b)
  if b._mqstyle and alive(b._mqstyle.root) then return b._mqstyle end
  local o={};o.root=b:AddChild(W("MQ4HPStyle"));o.root:SetClickable(false);b._mqstyle=o
  o.edge=box(o.root,.15,.08,.17,1);o.bg=box(o.root,.21,.12,.23,.94)
  b:SetClickable(false)
  o.trail=box(o.root,1,.60,.17,.92);o.fill=box(o.root,.8,.2,.1,1)
  o.highlight=box(o.root,1,1,1,.18);o.flash=box(o.root,1,1,1,0)
  o.shadow=o.root:AddChild(T(TALKINGFONT or NUMBERFONT,20,""));o.shadow:SetColour(.03,.02,.02,1);o.shadow:SetClickable(false)
  o.text=o.root:AddChild(T(TALKINGFONT or NUMBERFONT,20,""));o.text:SetColour(1,.95,.84,1);o.text:SetClickable(false)
  for _,w in ipairs({b.g,b.f,b.t}) do if alive(w) then w:Hide() end end
  return o
 end
 local function draw(R,dt)
  dt=math.min(.1,math.max(0,tonumber(dt) or .033))
  local controls=p.HUD and p.HUD.controls
  local origin=controls and controls:GetWorldPosition();local scale=controls and controls:GetScale().x
  for id,b in pairs(R.B or {}) do
   local d=p._hd and p._hd[id];local e=R.E and R.E[id]
   if alive(b) and d and d[1] and d[1]>0 and d[2] and d[3] and d[3]>0 and e and e:IsValid() then
    local o=skin(b);local goal=clamp(d[2]/d[3])
    if origin and scale and math.abs(scale)>.001 then
     local x,y,z=e.Transform:GetWorldPosition();local h=3
     if e:HasTag("epic") and e.GetPhysicsRadius then
      local ok,r=pcall(e.GetPhysicsRadius,e,0);if ok and type(r)=="number" then h=math.max(3,math.min(5.5,2.1+r)) end
     end
     local sx,sy=TheSim:GetScreenPos(x,y+h,z)
     if sx and sy then b:SetPosition((sx-origin.x)/scale,(sy-origin.y)/scale,0) end
    end
    if not o.hp then o.hp=goal;o.tail=goal;o.goal=goal;o.flashleft=0 end
    if goal<o.goal then o.tail=math.max(o.tail,o.hp,o.goal);o.hold=GetTime()+.28;o.flashleft=.23;o.healing=false
    elseif goal>o.goal then o.flashleft=.24;o.healing=true;o.tail=goal end
    o.goal=goal;o.hp=lerp(o.hp,goal,math.min(1,dt*12));if math.abs(o.hp-goal)<.0005 then o.hp=goal end
    if GetTime()>=(o.hold or 0) then o.tail=lerp(o.tail,goal,math.min(1,dt*3.5)) end
    if math.abs(o.tail-goal)<.0005 then o.tail=goal end;o.tail=math.max(o.hp,o.tail);o.flashleft=math.max(0,o.flashleft-dt)
    local boss=e:HasTag("epic")
    local width=boss and 138 or 96;local height=boss and 11 or 8
    local red,green,blue
    if d[1]==1 then red,green,blue=.30,.66,1
    elseif d[1]==2 then red,green,blue=.31,.84,.40
    elseif d[1]==3 then red,green,blue=.69,.70,.65
    else
     if goal>.5 then local t=(goal-.5)*2;red,green,blue=lerp(.98,.29,t),lerp(.75,.78,t),.20
     else local t=goal*2;red,green,blue=.98,lerp(.13,.75,t),.16 end
    end
    if goal<=.25 and d[1]>=4 then
     local pulse=.75+.25*math.sin(GetTime()*7)
     tint(o.edge,.86,.12+.12*pulse,.08,1)
    elseif d[1]==5 then tint(o.edge,.69,.19,.12,1)
    elseif boss then tint(o.edge,.68,.48,.21,1)
    else tint(o.edge,.42,.26,.40,1) end
    rect(o.edge,width+4,height+4);rect(o.bg,width,height)
    rect(o.trail,width*o.tail,height,-width/2+width*o.tail/2,0)
    rect(o.fill,width*o.hp,height,-width/2+width*o.hp/2,0);tint(o.fill,red,green,blue,1)
    rect(o.highlight,width*o.hp,math.max(1,height*.23),-width/2+width*o.hp/2,height*.32)
    rect(o.flash,width,height);if o.healing then tint(o.flash,.58,1,.56,o.flashleft*.9) else tint(o.flash,1,.83,.63,o.flashleft*1.25) end
    local txt=tostring(d[2]).."/"..tostring(d[3]);if o.label~=txt then o.label=txt;o.text:SetString(txt);o.shadow:SetString(txt) end
    if o.layouth~=height then o.layouth=height;o.text:SetPosition(0,height/2+14,0);o.shadow:SetPosition(1,height/2+13,0) end
    local critical=goal<=.25 and d[1]>=4;if o.critical~=critical then o.critical=critical;if critical then o.text:SetColour(1,.49,.35,1) else o.text:SetColour(1,.95,.84,1) end end
   end
  end
 end
 local function attach()
  if ThePlayer~=p or not p:IsValid() or not p.HUD or not p.HUD.controls then return end
  local R=p.HUD.controls.hpb
  if not alive(R) or type(R.OnUpdate)~="function" then return end
  if R._mqhpwrapper and R.OnUpdate==R._mqhpwrapper then
   if R._mqhpversion==21 then return end
   if R._mqhpbase then R.OnUpdate=R._mqhpbase else return end
  end
  local base=R.OnUpdate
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
  R._mqhpbase=base;R._mqhpversion=21;R._mqhpwrapper=wrapper;R.OnUpdate=wrapper
 end
 p._mqhpstylewatch=p:DoPeriodicTask(1,function() if ThePlayer~=p then if p._mqhpstylewatch then p._mqhpstylewatch:Cancel();p._mqhpstylewatch=nil end;return end;pcall(attach) end,0)
end
local s=[====[
local function ensureSystem(p)
 if not p or not p.HUD then return end
 if p._mqSystem and p._mqSystem.version==25 and p._mqSystem.task then return p._mqSystem end
 if p._mqSystem and p._mqSystem.task then p._mqSystem.task:Cancel() end
 local E={version=25,mode="auto",coord=true,counts={},rates={},errors={},blocks={},last=GetTime(),context="explore",rev=0,leaseuntil=0};p._mqSystem=E
 local names={auto="Авто",all="Все",minimal="Минимум",combat="Бой",build="Стройка",farm="Огород",explore="Мир",kitchen="Кухня",fish="Рыбалка"}
 local slots={_mq4menu="menu",_bHUD="boss",_mq4beef2="beef",_mq4cook2="cook",_mq4fire="fire",_mq4buff="buff",_mq4ride="ride",_mq4locallocalburn="localburn",_mq4localday="day",_mq4localgather="gather",_mq4farmtill="till",_mq4farmfarm="farm",_mq4farmcrop="crop",_mq4farmsmartpot="smartpot",_mq4farmbook="book",_mq4auto_speed="speed",_mq4auto_fishing="fishing",_mq4auto_heal="heal",_mq4kitchen="kitchen",_mq4extra_nav="nav",_mq4extra_follow="follow",_mq4extra_build="build",_mq4extra_inspect="inspect",_mq4comfort_rotate="rotate",_mq4comfort_swap="swap",_mq4comfort_season="season",_mq4comfort_temperature="temperature",_mq4comfort_watchheal="watchheal",_mq4comfort_watchwarp="watchwarp",_mq4comfort_spell="spell",_mq4comfort_transfer="transfer"}
 local quick={gather=true,till=true,farm=true,crop=true,smartpot=true,book=true,speed=true,fishing=true,heal=true,kitchen=true,nav=true,follow=true,build=true,rotate=true,swap=true,spell=true,watchheal=true,watchwarp=true}
 local profiles={combat={speed=true,heal=true,swap=true,spell=true,watchheal=true,watchwarp=true},build={gather=true,build=true,rotate=true},farm={till=true,farm=true,crop=true,gather=true,rotate=true},explore={speed=true,heal=true,gather=true,fishing=true,kitchen=true,nav=true,follow=true,build=true,rotate=true,swap=true,spell=true,watchheal=true,watchwarp=true},kitchen={kitchen=true,smartpot=true,book=true},fish={fishing=true,heal=true,rotate=true}}
 local function alive(w) return w and w.inst and w.inst:IsValid() end
 local function cut(v,n) v=tostring(v or "");if #v<=n then return v end;while n>0 and v:byte(n+1)>=128 and v:byte(n+1)<=191 do n=n-1 end;return v:sub(1,n).."..." end
 local function auto(k) local a=p._mq178r;return a and a[k] and a[k].active end
 local function fishwork() local a=p._mq178r;local q=a and a.fishing;return q and q.active and (q.engaged or q.line or q.collect or q.castdeadline or q.equipwait or q.wait) end
 local function state()
  local pc=p.components and p.components.playercontroller;local inv=p.replica and p.replica.inventory
  local h=inv and inv:GetEquippedItem(EQUIPSLOTS.HANDS);local rod=h and h.replica and h.replica.fishingrod
  local line=rod and rod:GetTarget()~=nil
  local f=p._mq7;local k=p._mqkitchen;local a=p._mq178r
  local attack=p:HasTag("attack") or (p.sg and p.sg:HasStateTag("attack"))
  local c=p.replica and p.replica.combat;local e=c and c:GetTarget()
  if not attack and e and e:IsValid() and p:GetDistanceSqToInst(e)<=36 and e.replica and e.replica.combat then attack=e.replica.combat:GetTarget()==p end
  return pc,inv,h,line,attack,f and (f.tilling or (f.farmmode or 0)>0),k and k.active,k and k.options,a and a.heal and a.heal.active and a.heal.wait
 end
 local function decide()
  if p._mqpause then return "pause","Общая пауза" end
  if p:HasTag("playerghost") then return "pause","Призрак" end
  if rawget(_G,"MW_BP_SCREEN") or TheFrontEnd:GetActiveScreen()~=p.HUD then return "pause","Меню / редактор" end
  local pc,inv,h,line,attack,farm,kitchen,options,healing=state()
  if pc and (pc.placer or pc.deployplacer) then return "build","Ручное строительство" end
  if attack then return "combat","Бой" end
  if kitchen then return "kitchen","Готовка" end
  if options or (p._mq7 and p._mq7.farmoptions) then return "pause","Панель настройки" end
  if healing then return "heal","Подтверждение лечения" end
  if line and auto("fishing") then return "fishing","Рыбалка: леска" end
  if farm then return "farm","Огород" end
  local motion=p._mq22 and p._mq22.motion;if motion then return motion.mode,"Маршрут: "..motion.mode end
  if fishwork() then return "fishing","Рыбалка" end
  return "free","Свободно"
 end
 local function isactive(k)
  local f=p._mq7;local q=p._mqkitchen;local a=p._mq178r
  if k=="kitchen" then return q and (q.active or q.options) end
  if k=="till" then return f and f.tilling end
  if k=="farm" then return f and ((f.farmmode or 0)>0 or f.farmoptions) end
  if k=="nav" or k=="follow" then local m=p._mq22 and p._mq22.motion;return m and m.mode==k end
  if k=="gather" then return p._mq6 and (p._mq6.gathermode or 0)>0 end
  if a and a[k] then return a[k].active end
  return false
 end
 local function context()
  local pc,inv,h,line,attack,farm,kitchen,options=state()
  if attack then return "combat" end
  if pc and (pc.placer or pc.deployplacer) then E.builduntil=GetTime()+8;return "build" end
  if kitchen or options then return "kitchen" end
  if farm or (p._mq7 and p._mq7.farmoptions) then return "farm" end
  if alive(p._mq4farmfarm) and p._mq4farmfarm._mq4present==true then return "farm" end
  if line or fishwork() then return "fish" end
  local prefab=h and h.prefab or ""
  if prefab=="farm_hoe" or prefab=="golden_farm_hoe" or prefab=="wateringcan" or prefab=="premiumwateringcan" then return "farm" end
  if TheWorld and TheWorld.Map and WORLD_TILES and WORLD_TILES.FARMING_SOIL then local x,y,z=p.Transform:GetWorldPosition();if TheWorld.Map:GetTileAtPoint(x,y,z)==WORLD_TILES.FARMING_SOIL then return "farm" end end
  if inv then for e in pairs(inv:GetOpenContainers() or {}) do if e and (e.prefab=="cookpot" or e.prefab=="portablecookpot" or e.prefab=="archive_cookpot") then return "kitchen" end end end
  if GetTime()<(E.builduntil or 0) then return "build" end
  return "explore"
 end
 local function visible(w,want)
  if not alive(w) then return end
  local k=w._mqSystemKey
  if not k then for slot,key in pairs(slots) do if p[slot]==w then k=key;w._mqSystemKey=key;break end end end
  local edit=rawget(_G,"MW_BP_SCREEN")~=nil
  local profile=E.mode=="auto" and E.context or E.mode
  local allow=not quick[k] or k=="kitchen" or E.mode=="all" or isactive(k) or (profiles[profile] and profiles[profile][k])
  local show=edit or ((want or isactive(k)) and allow)
  if E.mode=="minimal" and not edit and k~="menu" and k~="kitchen" and quick[k] and not isactive(k) then show=false end
  if show then if w.shown==false then w:Show() end else if w.shown~=false then w:Hide() end end
 end
 function E:apply()
  if ThePlayer~=p then return end
  for slot,key in pairs(slots) do local w=p[slot];if alive(w) then w._mqSystemKey=key;if w._mq4present==nil then w._mq4present=w.shown~=false end;visible(w,w._mq4present) end end
 end
 function E:save()
  self.rev=self.rev+1;self.pendingSave=self.mode.."|"..(self.coord and "1" or "0")
  if self.saving then return end
  local function flush()
   if p._mqSystem~=E then self.saving=false;return end
   local data=self.pendingSave;if not data then self.saving=false;return end
   self.pendingSave=nil;self.saving=true
   TheSim:SetPersistentString("mq4_system_r23",data,false,function(ok)
    if ok==false then self:report("settings","Не удалось сохранить профиль") end
    flush()
   end)
  end
  flush()
 end
 function E:setmode(m) if names[m] then self.mode=m;self:save();self:apply() end end
 function E:toggle() self.coord=not self.coord;self.leaseuntil=0;self.blocks={};self:save() end
 function E:cut(v,n) return cut(v,n) end
 function E:label() return names[self.mode] or self.mode end
 function E:contextlabel() return names[self.context] or self.context end
 function E:report(k,e)
  local msg=cut(e,180);local last=self.errors[#self.errors]
  if last and last.k==k and last.msg==msg and GetTime()-last.t<3 then return end
  self.errors[#self.errors+1]={k=k,msg=msg,t=GetTime()};if #self.errors>8 then table.remove(self.errors,1) end
 end
 function E:allow(k)
  if not self.coord then return true end
  local owner,why=decide();local ok=true
  if owner=="pause" or owner=="build" then ok=false
  elseif owner=="kitchen" then ok=k=="kitchen"
  elseif owner=="combat" then ok=k=="speed" or k=="heal" or k=="light" or k=="fuel" or k=="swap" or k=="watchheal" or k=="watchwarp" or k=="spell"
  elseif owner=="heal" then ok=k=="heal"
  elseif owner=="fishing" then ok=k=="fishing"
  elseif owner=="farm" then ok=k=="farm" or k=="till"
  elseif owner=="nav" or owner=="follow" then ok=k==owner end
  if ok and GetTime()<self.leaseuntil and self.lease~=k and (owner=="free" or (owner=="combat" and k~="speed")) then ok=false;why="Ожидание "..tostring(self.lease) end
  if TheFrontEnd:GetActiveScreen()==p.HUD and not rawget(_G,"MW_BP_SCREEN") then if not ok then self.blocks[k]={why=why,t=GetTime()} else self.blocks[k]=nil end end
  return ok,why
 end
 function E:claim(k) if not self:allow(k) then return false end;if self.coord then self.lease=k;self.leaseuntil=GetTime()+.32 end;return true end
 function E:summary()
  local owner,why=decide();if why=="Меню / редактор" then why=self.lastwhy or why end;local n,total=0,0;local rows={}
  for k,v in pairs(self.rates) do if v>.05 then n=n+1;total=total+v;rows[#rows+1]=k..":"..string.format("%.1f",v) end end;table.sort(rows)
  local blockers={};for k,v in pairs(self.blocks) do blockers[#blockers+1]=k..":"..v.why end;table.sort(blockers)
  local last=self.errors[#self.errors]
  return why,n,total,table.concat(rows,"  "),table.concat(blockers,", "),last and (last.k..": "..last.msg) or "Нет зарегистрированных ошибок"
 end
 rawset(_G,"MQ4_ENGINE_ALLOW",function(owner,k) local q=owner and owner._mqSystem;if owner~=ThePlayer or not q then return owner==ThePlayer end;local ok,v,why=pcall(q.allow,q,k);if not ok then q:report("engine",v);return true end;return v,why end)
 rawset(_G,"MQ4_ENGINE_CLAIM",function(owner,k) local q=owner and owner._mqSystem;if owner~=ThePlayer or not q then return owner==ThePlayer end;local ok,v=pcall(q.claim,q,k);if not ok then q:report("engine",v);return false end;return v end)
 rawset(_G,"MQ4_DIAG_TICK",function(owner,k) local q=owner and owner._mqSystem;if q then q.counts[k]=(q.counts[k] or 0)+1 end end)
 rawset(_G,"MQ4_DIAG_ERROR",function(owner,k,e) local q=owner and owner._mqSystem;if q then q:report(k,e) end;if owner and owner._mq25state and owner._mq25state[k]=="on" then owner._mq25state[k]="error";if owner._mq25refresh then pcall(owner._mq25refresh) end end end)
 rawset(_G,"MQ4_HUD_VISIBLE",function(owner,w,want) if owner==p and ThePlayer==p then visible(w,want) end end)
 local rev=E.rev
 TheSim:GetPersistentString("mq4_system_r23",function(ok,data)
  if ThePlayer~=p or p._mqSystem~=E or E.rev~=rev then return end
  if ok and data then local m,c=data:match("^(%a+)|([01])$");if names[m] then E.mode=m;E.coord=c=="1" end end;E:apply()
 end)
 E.task=p:DoPeriodicTask(.45,function()
  if ThePlayer~=p or p._mqSystem~=E then E.task:Cancel();E.task=nil;return end
  local ok,err=pcall(function()
   E.counts.system=(E.counts.system or 0)+1;local now=GetTime();local next=context()
   if next~="explore" then E.context=next;E.contextuntil=now+1.5 elseif now>=(E.contextuntil or 0) then E.context=next end
   E:apply()
   if TheFrontEnd:GetActiveScreen()==p.HUD and not rawget(_G,"MW_BP_SCREEN") then local _,why=decide();E.lastwhy=why;for k,v in pairs(E.blocks) do if now-v.t>2 then E.blocks[k]=nil end end end
   if now-E.last>=1 then local dt=now-E.last;E.rates={};for k,v in pairs(E.counts) do E.rates[k]=v/dt end;E.counts={};E.last=now end
  end)
  if not ok then E:report("system",err) end
 end,0)
 return E
end
local dispatch
local function mark(p,k,state,err)
 if not p or ThePlayer~=p then return end
 p._mq25state=p._mq25state or {};p._mq25state[k]=state
 if err then local d=rawget(_G,"MQ4_DIAG_ERROR");if d then d(p,k,err) end;Networking_SystemMessage("QoL "..k..": "..tostring(err)) end
 if p._mq25refresh then pcall(p._mq25refresh) end
end
local function read(p,key,cb)
 local cache=p._mq25sources;if cache and cache[key] then cb(true,cache[key]);return end
 TheSim:GetPersistentString(key.."_r25",function(ok,data) if ThePlayer~=p or not p:IsValid() then return end;if ok and data then p._mq25sources=p._mq25sources or {};p._mq25sources[key]=data end;cb(ok,data) end)
end
local function factory(p,key,data)
 p._mq25factories=p._mq25factories or {};local f=p._mq25factories[key]
 if not f then f=assert(loadstring(data))();assert(type(f)=="function","Invalid module "..key);p._mq25factories[key]=f end
 return f
end
local function core(k,on,restoreoff)
local system
local okSystem,systemResult=pcall(ensureSystem,ThePlayer)
if okSystem then system=systemResult else Networking_SystemMessage('QoL System: '..tostring(systemResult)) end
if k=='system_diag' then if system then local why,n,hz,rows,blocked,last=system:summary();Networking_SystemMessage('QoL • '..why..' • '..string.format('%.1f',hz)..' выз/с');Networking_SystemMessage(rows~='' and rows or 'Нет измерений');if blocked~='' then Networking_SystemMessage(blocked) end;for _,v in ipairs(system.errors) do Networking_SystemMessage(v.k..': '..v.msg) end end;return end
-- Old saved macros must not reactivate retired features.
if ({range=true,armor=true,rarity=true,memory=true,forest=true,abigail=true})[k] then return end
if k=="menu" or k=="restore" then
 local owner=ThePlayer;if not owner or not owner.HUD then return end
 if k=="menu" and TheFrontEnd:GetActiveScreen()~=owner.HUD then return end
 local function rd(key,cb) read(owner,key,cb) end
 rawset(_G,"MW_L",function(u)
  if u and not u:find("commandscreen.lua",1,true) and not u:find("btnplacer.lua",1,true) then Networking_SystemMessage("QoL: загрузка внешнего кода отключена в Studio");return end
  if u and u:find("btnplacer.lua",1,true) then rd("mq4_mover",function(ok,data) if ok and data and TheFrontEnd:GetActiveScreen()==owner.HUD then local a,e=pcall(function() assert(loadstring(data))() end);if not a then Networking_SystemMessage(tostring(e)) end end end);return end
  dispatch("menu")
 end)
 rd("mq4_studio",function(ok,data)
  if ThePlayer~=owner then return end
  local a,e=pcall(function() assert(ok and data,"Menu module missing");factory(owner,"mq4_studio",data)(owner,dispatch,rd,k) end)
  if not a then Networking_SystemMessage("QoL menu: "..tostring(e)) end
 end)
 return
end
local function loadCommand(pack)
 local owner=ThePlayer;if not owner or not owner.HUD then return end
 owner._mq4requests=owner._mq4requests or {}
 local requests=owner._mq4requests;local ticket={};requests[k]=ticket
 mark(owner,k,"pending")
 read(owner,pack,function(ok,t)
  if ThePlayer~=owner or owner._mq4requests~=requests or requests[k]~=ticket or not owner:IsValid() then return end
  local a,e=pcall(function()
   assert(ok and t,"QoL: module missing")
   local f=factory(owner,pack,t)
   if k=="kitchen" then f(on) else f(k,on,restoreoff) end
  end)
  mark(owner,k,a and (on and "on" or "off") or "error",not a and e or nil)
 end)
end
if k=="kitchen" then loadCommand("mq_kitchen");return end
if ({till=true,farm=true,crop=true,smartpot=true,book=true})[k] then loadCommand((k=="farm" or k=="crop") and "mq7_plant" or "mq7_pack");return end
if ({localburn=true,day=true,gather=true,speed=true,fishing=true,heal=true})[k] then loadCommand("mq6_pack");return end
if ({nav=true,build=true,follow=true,inspect=true})[k] then loadCommand("mq4_extras");return end
if ({rotate=true,swap=true,transfer=true,season=true,temperature=true,wildfire=true,spell=true,watchheal=true,watchwarp=true})[k] then loadCommand("mq4_comfort");return end
local p=assert(ThePlayer,'Enter your world first')
local h=ChatHistory
local Q=p._mq4 or {}
p._mq4=Q
local function note(s)
 if s:match(' enabled$') or s:match(' off$') then return end
 Networking_SystemMessage('QoL: '..s)
end
local function cancel(t,key) if t[key] then t[key]:Cancel();t[key]=nil end end
local function kill(w) if w and w.inst and w.inst:IsValid() then w:Kill() end end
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
return w
end
local function icon(w,prefab,x,y,size,slot)
local I=require('widgets/image')
if slot then
local ok,b=pcall(function() return w:AddChild(I('images/hud.xml','equip_slot.tex')) end)
if ok and b then b:SetPosition(x,y,0);b:ScaleToSize(size+4,size+4);b:SetTint(1,1,1,.20);b:SetClickable(false) end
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
 local gate=rawget(_G,'MQ4_ENGINE_ALLOW');if gate and not gate(p,k) then return nil end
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
local filter=rawget(_G,'MQ4_HUD_VISIBLE');if filter then filter(p,w,hasdata);return end
local want=hasdata or editing();if want then if w.shown==false then w:Show() end else if w.shown~=false then w:Hide() end end
end
local function register(w,key)
p[key]=w;w.MW_bs=.84;w:SetScale(w.MW_bs,w.MW_bs,w.MW_bs)
local function valid() return p[key]==w and w.inst and w.inst:IsValid() end
local restore=rawget(_G,'MQ4_HUD_RESTORE');if restore then restore(p,key,w);return end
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
if k==key and tonumber(v) then local m=math.max(.5,math.min(2.5,tonumber(v)));w.MW_mult=m;w:SetScale(w.MW_bs*m,w.MW_bs*m,w.MW_bs*m);break end
end
end)
end
local function tick(key,interval,fn)
cancel(Q,key)
Q[key]=p:DoPeriodicTask(interval,function() if ThePlayer~=p then cancel(Q,key);return end;local d=rawget(_G,'MQ4_DIAG_TICK');if d then d(p,key) end;local ok,e=pcall(fn);if not ok then cancel(Q,key);local report=rawget(_G,'MQ4_DIAG_ERROR');if report then report(p,key,e) end;note(key..': '..tostring(e)) end end,0)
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
local style=rawget(_G,"MQ4_THEME_CARD");if style then pcall(style,w,0,1,430,54) end
register(w,'_bHUD');w._mq4present=false
w.fill=w:AddChild(require('widgets/image')('images/ui.xml','white.tex'));w.fill:SetTint(.75,.16,.12,.75);w.fill:SetClickable(false)
w.title=text(w,32,'',HEADERFONT);w.title:SetPosition(0,12,0);w.title:SetColour(.99,.81,.92,1)
w.hp=text(w,25,'');w.hp:SetPosition(0,-12,0)
function w:recv(m)
self.got=true;self.last=GetTime()
local n,a,b,id=m:match('^([^|]+)|(%d+)|(%d+)|(%d+)$')
if not n then self.id=nil;visible(self,false);if m:sub(1,6)=='error:' then note(m) end;return end
self.goal=math.min(1,tonumber(a)/math.max(1,tonumber(b)));if self.id~=id then self.v=self.goal end;self.id=id
self.title:SetString(name(n));self.hp:SetString(a..' / '..b);local l=400*self.v;self.fill:SetSize(math.max(1,l),13);self.fill:SetPosition((l-400)/2,-12,0);visible(self,true)
end
tick('anim',.05,function() if w.id and GetTime()-(w.last or 0)>12 then w.id=nil;visible(w,false) end;if w.id and math.abs(w.goal-w.v)>.0005 then w.v=w.v+(w.goal-w.v)*.24;if math.abs(w.goal-w.v)<.0005 then w.v=w.goal end;local l=400*w.v;w.fill:SetSize(math.max(1,l),13);w.fill:SetPosition((l-400)/2,-12,0) end end)
visible(w,false)
server('_bossTask',.5,'M4B:',[=[local x,y,z=p.Transform:GetWorldPosition();local b,k;local mini={warg=true,spat=true,leif=true,leif_sparse=true,spiderqueen=true,lordfruitfly=true};for _,e in ipairs(TheSim:FindEntities(x,y,z,30,{'_combat'},{'INLIMBO','player'})) do local h=e.components.health;if h and not h:IsDead() and (e:HasTag('epic') or mini[e.prefab]) then local q=p:GetDistanceSqToInst(e);if (p.components.combat and p.components.combat.target==e) or e.components.combat.target==p then q=q-1000 end;if not k or q<k then b,k=e,q end end end;if not b then return 'none' end;local h=b.components.health;return string.format('%s|%.0f|%.0f|%d',b.prefab,h.currenthealth,h.maxhealth,b.GUID)]=]);watchdog(w)
elseif k=='beef' then
cancel(Q,'beefvis')
if Q.beef then kill(Q.beef);Q.beef=nil end
kill(Q.beefroot);Q.beefroot=nil;p._mq4beef=nil;p._mq4beef2=nil
if p._mwbh then kill(p._mwbh);p._mwbh=nil end
if p._bt then cancel(p,'_bt');if p._bw then kill(p._bw);p._bw=nil end end
if not on then server('_bs',3,'M4F:');note('Beefalo HUD off');return end
hook();local w=movablePanel('beef','BeefaloHUD',-125);Q.beef=w
local style=rawget(_G,'MQ4_THEME_CARD');if style then pcall(style,w,0,0,456,76) end
local vals={};local names={'Приручение','Послушание','Сытость'};local icons={'beef_bell','saddle_basic','cutgrass'}
for i=1,3 do
local x=(i-2)*142
icon(w,icons[i],x-40,-13,36,false)
local caption=text(w,24,names[i]);caption:SetPosition(x,22,0);caption:SetColour(.99,.81,.92,1)
vals[i]=text(w,29,'--');vals[i]:SetPosition(x+22,-13,0)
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
else vals[i]:SetColour(.99,.93,.97,1) end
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
local style=rawget(_G,'MQ4_THEME_CARD');if style then pcall(style,w,5,0,384,84) end
local dish=icon(w,'cookpot',-145,0,65,false)
local label=text(w,32,'Казан');label:SetPosition(32,16,0);label:SetColour(.99,.81,.92,1)
local sub=text(w,25,'0 / 4');sub:SetPosition(32,-19,0);sub:SetColour(.99,.93,.97,1)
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
 local claim=rawget(_G,'MQ4_ENGINE_CLAIM');if claim and not claim(p,'light') then return end
 nexttry=GetTime()+2
 if pc.ismastersim then p.components.inventory:EquipActionItem(best)
 elseif RPC.EquipActionItem then SendRPCToServer(RPC.EquipActionItem,best) end
end
end)

elseif k=='food' then
Q.handlers=Q.handlers or {};Q.handlers.food=nil;Q.foodvalues=nil
local inspector=p._mq22 and p._mq22.inspect
if inspector and inspector.unhook then inspector.unhook() end
local it=require('widgets/itemtile');local ib=require('widgets/inventorybar')
-- Keep original hooks reversible; the existing item description remains intact.
if not it._mq5desc then it._mq5desc=it.GetDescriptionString end
if not ib._mq5desc then ib._mq5desc=ib.GetDescriptionString end
if not on then
it.GetDescriptionString=it._mq5desc;ib.GetDescriptionString=ib._mq5desc
server('_mq5food',3,'M5X:food:');if inspector and inspector.hook then inspector.hook() end;note('Food Values off');return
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
if inspector and inspector.hook then inspector.hook() end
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
if #Q.damagepop>=8 then kill(table.remove(Q.damagepop,1).w) end
local w=text(root,38,string.format('-%.0f',n));w:SetColour(1,.75,.30,1)
Q.damagepop[#Q.damagepop+1]={w=w,id=tonumber(id),start=GetTime(),x=0,y=45}
end
tick('damageanim',.05,function()
if #Q.damagepop==0 then return end
local lookup
local W,H=TheSim:GetScreenSize();local scale=math.min(W/1280,H/720);if scale<=0 then return end
for i=#Q.damagepop,1,-1 do
local v=Q.damagepop[i];local t=GetTime()-v.start
if t>=.85 then kill(v.w);table.remove(Q.damagepop,i)
else
local target=v.target
if (not target or not target:IsValid()) and GetTime()>=(v.nextscan or 0) then
 v.nextscan=GetTime()+.25
 local x,y,z=p.Transform:GetWorldPosition()
 if not lookup then lookup={};for _,e in ipairs(TheSim:FindEntities(x,y,z,30,{'_combat'},{'INLIMBO'})) do local id=netid(e);if id then lookup[id]=e end end end
 target=lookup[v.id];v.target=target
end
if target and target:IsValid() then
local x,y,z=target.Transform:GetWorldPosition()
local ok,sx,sy=pcall(function() return TheSim:GetScreenPos(x,y+1.5,z) end)
if ok and type(sx)=='number' and type(sy)=='number' then
v.x=math.max(-450,math.min(450,(sx-W/2)/scale))
v.y=math.max(-95,math.min(100,(sy-H/2)/scale))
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
 local claim=rawget(_G,'MQ4_ENGINE_CLAIM');if claim and not claim(p,'fuel') then return end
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
local root=p.HUD:AddChild(require('widgets/widget')('QoL'..k..'Anchor'));root:SetHAnchor(ANCHOR_LEFT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0);root:SetClickable(false);Q[k..'root']=root
local w=root:AddChild(require('widgets/widget')('QoL'..k));Q[k]=w
local ys={fire=-148,ride=-218,buff=-290};w:SetPosition(133,ys[k],0);w:SetClickable(false)
local style=rawget(_G,'MQ4_THEME_CARD');if style then pcall(style,w,0,0,252,k=='ride' and 65 or 108) end
local icons={fire='torch',ride='saddle_basic',buff='jellybeans'}
local title={fire='Горение',ride='Езда верхом',buff='Эффекты'}
local seticon=icon(w,icons[k],-100,0,39,false)
local heading=text(w,25,title[k]);heading:SetPosition(16,k=='ride' and 20 or 39,0);heading:SetColour(.99,.81,.92,1)
local label=text(w,24,'--');label:SetPosition(17,k=='ride' and -11 or -8,0);label:SetColour(.99,.93,.97,1)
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
local delegated={till=true,farm=true,crop=true,smartpot=true,book=true,localburn=true,day=true,gather=true,speed=true,fishing=true,heal=true,nav=true,build=true,follow=true,inspect=true,kitchen=true,rotate=true,swap=true,transfer=true,season=true,temperature=true,wildfire=true,spell=true,watchheal=true,watchwarp=true}
local direct={boss=true,beef=true,cook=true,light=true,food=true,damage=true,fuel=true,buff=true,fire=true,ride=true}
dispatch=function(k,on,restoreoff)
 local p=ThePlayer;if not p then return end
 local ok,e=pcall(core,k,on,restoreoff)
 if not ok then mark(p,k,'error',e);return false end
 if direct[k] then mark(p,k,on and 'on' or 'off') end
 return true
end
return dispatch
]====]
local f,e=loadstring(s)
if not f then Networking_SystemMessage(tostring(e));return end
local function installMenuButton(p)
 if not p or not p.HUD then return end
 if p._mq4menuroot and p._mq4menuroot.inst and p._mq4menuroot.inst:IsValid() then p._mq4menuroot:Kill() end
 local W=require("widgets/widget");local B=require("widgets/imagebutton");local T=require("widgets/text")
 local root=p.HUD:AddChild(W("QoLMenuAnchor"));root:SetHAnchor(ANCHOR_RIGHT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0);p._mq4menuroot=root
 local w=root:AddChild(W("QoLMenuButton"));w:SetPosition(-85,-85,0);w.MW_bs=.90;w:SetScale(.90,.90,.90);w._mq4present=true;p._mq4menu=w
 local b=w:AddChild(B("images/global.xml","square.tex","square.tex","square.tex"));b.image:ScaleToSize(108,54);b.image:SetTint(.19,.31,.30,.48)
 if b.SetFocusScale then b:SetFocusScale(1,1,1) end
 local t=b:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,30,"QoL"));t:SetColour(1,.90,.96,1);t:SetClickable(false)
 b:SetOnClick(function()
  if rawget(_G,"MW_BP_SCREEN") or TheFrontEnd:GetActiveScreen()~=p.HUD then return end
  if p._mq25Apply then p._mq25Apply('menu');return end
  TheSim:GetPersistentString("mq4_pack",function(ok,data)
   if ok and data and p._mq4menu==w and w.inst and w.inst:IsValid() and TheFrontEnd:GetActiveScreen()==p.HUD then
    local yes,err=pcall(function() assert(loadstring(data))()("menu") end);if not yes then Networking_SystemMessage(tostring(err)) end
   end
  end)
 end)
 local restore=rawget(_G,"MQ4_HUD_RESTORE");if restore then restore(p,"_mq4menu",w);return end
 TheSim:GetPersistentString("mw_bp_pos",function(ok,data)
  if not ok or not data or p._mq4menu~=w or not w.inst:IsValid() then return end
  for l in data:gmatch("[^\n]+") do local n,x,y=l:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$");if n=="_mq4menu" and tonumber(x) and tonumber(y) then w:SetPosition(tonumber(x),tonumber(y),0);break end end
 end)
 TheSim:GetPersistentString("mw_bp_mult",function(ok,data)
  if not ok or not data or p._mq4menu~=w or not w.inst:IsValid() then return end
  for l in data:gmatch("[^\n]+") do local n,v=l:match("^([^=]+)=([%d%.]+)$");if n=="_mq4menu" and tonumber(v) then local m=math.max(.5,math.min(2.5,tonumber(v)));w.MW_mult=m;w:SetScale(w.MW_bs*m,w.MW_bs*m,w.MW_bs*m);break end end
 end)
end
local function launch(token,sources)
 local p=ThePlayer
 TheSim:SetPersistentString("mq4_pack",s,false,function(written)
 if rawget(_G,"MQ4_BOOT_TOKEN")~=token or ThePlayer~=p or not p:IsValid() then return end
 rawset(_G,"MQ4_BOOT_TOKEN",nil)
 if written==false then Networking_SystemMessage("QoL: не удалось записать основной модуль");return end
 p._mq25sources=sources
 p._mq25state={};p._mq25factories={};p._mq25prefs=nil;p._mq25refresh=nil;p._mq25Apply=nil
 if p._mqSystem then if p._mqSystem.task then p._mqSystem.task:Cancel() end;p._mqSystem=nil end
 local presentation_ok,presentation_error=pcall(installPresentation,p)
 if not presentation_ok then Networking_SystemMessage("QoL visual setup: "..tostring(presentation_error)) end
 p._mq4requests={}
 rawset(_G,"MQ4_MENU_PENDING",nil)
 rawset(_G,"MW_BP_OPENING",false)
 -- Rebuild enabled visual controls from the new modules. Active batches are deliberately not resumed.
 local rebuild={};local disabled={}
 for k,v in pairs(p._mq178r or {}) do disabled[k]=not v.active end
 for k,slot in pairs({beef="_mq4beef2",cook="_mq4cook2",fire="_mq4fire",ride="_mq4ride",buff="_mq4buff",localburn="_mq4locallocalburn",day="_mq4localday",till="_mq4farmtill",farm="_mq4farmfarm",crop="_mq4farmcrop",smartpot="_mq4farmsmartpot",book="_mq4farmbook",speed="_mq4auto_speed",fishing="_mq4auto_fishing",heal="_mq4auto_heal",kitchen="_mq4kitchen",boss="_bHUD"}) do
  local w=p[slot];if w and w.inst and w.inst:IsValid() then rebuild[#rebuild+1]=k end
 end
 if p._mq4 and p._mq4.damageanim then rebuild[#rebuild+1]="damage" end
 if p._mq4 and p._mq4.foodvalues then rebuild[#rebuild+1]="food" end
 local comfort=p._mqComfort
 if comfort then for k,v in pairs(comfort) do rebuild[#rebuild+1]=k;if v.task then v.task:Cancel() end;if v.cleanup then pcall(v.cleanup) end;if v.root and v.root.inst and v.root.inst:IsValid() then v.root:Kill() end;p["_mq4comfort_"..k]=nil end end
 p._mqComfort=nil
 local extras=p._mq22
 if extras and extras.killfeature then
  for _,key in ipairs({"nav","build","follow","inspect"}) do if extras[key] then rebuild[#rebuild+1]=key;pcall(extras.killfeature,key) end end
 end
 p._mq22=nil;p._mq22moving=nil
 table.sort(rebuild)
 p._mqkitchenreq=(p._mqkitchenreq or 0)+1
 local kitchen=p._mqkitchen
 if kitchen then kitchen.active=false;kitchen.options=false;if kitchen.task then kitchen.task:Cancel() end;for _,w in pairs({kitchen.root,kitchen.panel}) do if w and w.inst and w.inst:IsValid() then w:Kill() end end end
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
 Networking_SystemMessage("QoL Studio 2.0: R25")
  local ok,err=pcall(function()
   installMenuButton(ThePlayer)
   local apply=f();p._mq25Apply=apply
   if restorelight then apply("light",true) end
   if restorefuel then apply("fuel",true) end
   if restoregather then apply("gather",true) end
   for _,k in ipairs(rebuild) do local yes,why=pcall(apply,k,true,(k=="speed" or k=="fishing" or k=="heal") or disabled[k]);if not yes then Networking_SystemMessage("QoL HUD "..k..": "..tostring(why)) end end
   rawset(_G,"MW_CSS_OPENING",false);apply("restore");apply("menu")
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
 {"mq6_pack","2653c6686f28eb24498db524010755cf6f649650/client_qol_studio_r25.lua"},
 {"mq7_pack","cbbdf3cc60ff31d935fdbbe9c815afba80b0486c/farm_warly_studio_r25.lua"},
 {"mq7_plant","d84f0a8cddca21d8adc9e2f9a4ce5c6f41b112e3/farm_plant_studio_r25.lua"},
 {"mq_kitchen","e484b53123c2d7635e802fbc570a3472cece0aeb/smart_kitchen_studio_r25.lua"},
 {"mq4_mover","307b6876a86f927579a0cb39eb5fdec03cfdf92b/btnplacer_studio_r25.lua"},
 {"mq4_extras","6f68319e860b7ce90ad4a176e3c69f0ebe766b42/smart_extras_engine_r24.lua"},
 {"mq4_comfort","3fb496bd2581750064584e155e3d8243834f7551/comfort_final_r25.lua"},
 {"mq4_studio","013e0586a9c54a3371c4ad25851e05c1f481f13d/studio_menu_final_r25.lua"},
}
local function still()
 return rawget(_G,"MQ4_BOOT_TOKEN")==token and ThePlayer==bootplayer and bootplayer and bootplayer:IsValid() and bootplayer.HUD
end
local function abort(msg)
 if still() then rawset(_G,"MQ4_BOOT_TOKEN",nil);Networking_SystemMessage("QoL: "..msg) end
end
local staged={}
-- One shared layout read before any widget rebuild; older standalone macros retain their own fallback.
local function loadLayout()
 local function install(pos,sc)
  if not still() then return end
  rawset(_G,"MW_BP_POS",pos);rawset(_G,"MW_BP_SCALE",sc)
  rawset(_G,"MQ4_HUD_CACHE_READY",true)
  rawset(_G,"MQ4_HUD_RESTORE",function(p,key,w)
   if ThePlayer~=p or p[key]~=w or not w.inst or not w.inst:IsValid() then return end
   local q=w:GetPosition()
   if not w.MW_defaultpos then w.MW_defaultpos={x=q.x,y=q.y} end
   local o=(rawget(_G,"MW_BP_POS") or {})[key]
   local m=(rawget(_G,"MW_BP_SCALE") or {})[key]
   if o and type(o.x)=="number" and type(o.y)=="number" then w:SetPosition(o.x,o.y,0) end
   if type(m)=="number" then
    m=math.max(.5,math.min(2.5,m));w.MW_mult=m
    local v=(w.MW_bs or 1)*m;w:SetScale(v,v,v)
   end
  end)
  local sources={};for i,m in ipairs(modules) do sources[m[1]]=staged[i] end
  launch(token,sources)
 end
 TheSim:GetPersistentString("mw_bp_pos",function(ok,data)
  if not still() then return end
  local pos={}
  if ok and data then for l in data:gmatch("[^\n]+") do local n,x,y=l:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$");x=tonumber(x);y=tonumber(y);if n and x and y then pos[n]={x=x,y=y} end end end
  TheSim:GetPersistentString("mw_bp_mult",function(ok2,data2)
   if not still() then return end
   local sc={}
   if ok2 and data2 then for l in data2:gmatch("[^\n]+") do local n,v=l:match("^([^=]+)=([%d%.]+)$");v=tonumber(v);if n and v then sc[n]=math.max(.5,math.min(2.5,v)) end end end
   install(pos,sc)
  end)
 end)
end
local function save(i)
 if not still() then return end
 if i>#modules then loadLayout();return end
 TheSim:SetPersistentString(modules[i][1].."_r25",staged[i],false,function(ok) if ok==false then abort("Ошибка записи модуля "..modules[i][1]);return end;save(i+1) end)
end
local function fetch(i)
 if not still() then return end
 if i>#modules then save(1);return end
 TheSim:QueryServer(base..modules[i][2],function(a,b)
  if not still() then return end
  if not a or not b then abort("Не удалось скачать модуль. Предыдущая версия сохранена.");return end
  local m,e=loadstring(a)
  if not m then abort("Ошибка модуля: "..tostring(e));return end
  staged[i]=a;fetch(i+1)
 end,"GET")
end
fetch(1)
