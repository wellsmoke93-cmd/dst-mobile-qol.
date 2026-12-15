return function(k,on)
local p=assert(ThePlayer,'Enter world first');local Q=p._mq7 or {};p._mq7=Q
local W=require('widgets/widget');local I=require('widgets/image');local T=require('widgets/text');local IB=require('widgets/imagebutton')
local UI=rawget(_G,'MQ69_UI')
local function say(s) s=tostring(s or "");if s:match(' enabled') or s:match(' off$') then return end;Q.lastNotice=s;Q.lastNoticeAt=GetTime();local log=rawget(_G,'MQ193_LOG');if log then log('Огород',s) end end
local function valid(w) return w and w.inst and w.inst:IsValid() end
local function kill(w) if valid(w) then w:Kill() end end
local function stop(key) if Q[key] then Q[key]:Cancel();Q[key]=nil end end
local function clear()
if k=='farm' then Q.farmPendingUntil=nil;local d=Q[k..'dialog'];if d and TheFrontEnd:GetActiveScreen()==d then TheFrontEnd:PopScreen(d) end;Q[k..'dialog']=nil end
stop(k..'task');if k=='till' then Q.tilling=false end;if k=='farm' then Q.farmmode=0;Q.farmoptions=false;Q.smartidle=nil;Q.farmWait=nil;Q.smartplan=nil;Q.preview=nil;Q.smartwarning=nil end;kill(Q[k..'root']);kill(Q[k..'overlay']);Q[k..'root']=nil;Q[k..'overlay']=nil;p['_mq4farm'..k]=nil
end
local function tick(dt,fn)
stop(k..'task');Q[k..'task']=p:DoPeriodicTask(dt,function()
 if ThePlayer~=p or not p:IsValid() then stop(k..'task');return end
 local ok,e=pcall(fn)
 if not ok then
  if k=='farm' then Q.farmmode=0;Q.smartplan=nil;Q.smartidle=nil;Q.farmWait=nil;Q.farmoptions=false;Q.preview=nil;local msg=tostring(e);if Q.farmError~=msg then Q.farmError=msg;say('Огород остановлен: '..msg) end;Q.lastStatus=msg;return end
  stop(k..'task')
  if k=='till' then Q.tilling=false end
  if k=='farm' then Q.farmmode=0;Q.smartplan=nil;Q.farmoptions=false;Q.smartidle=nil;Q.farmWait=nil;Q.preview=nil else Q.preview=nil end
  kill(Q[k..'root']);kill(Q[k..'overlay']);Q[k..'root']=nil;Q[k..'overlay']=nil;p['_mq4farm'..k]=nil
  say(k..': '..tostring(e))
 end
end,0)
end
local function editing() return rawget(_G,'MW_BP_SCREEN')~=nil or rawget(_G,'MQ4_HUD_SAVING')~=nil end
local function playing() return ThePlayer==p and p:IsValid() and TheFrontEnd:GetActiveScreen()==p.HUD and not p:HasTag('playerghost') and not editing() end
local function show(w,v) w._mq4present=not not v;local want=v or editing();if want then if w.shown==false then w:Show() end else if w.shown~=false then w:Hide() end end end
local function register(w,key)
p[key]=w;w.MW_bs=.84;w:SetScale(w.MW_bs,w.MW_bs,w.MW_bs)
local restore=rawget(_G,"MQ4_HUD_RESTORE");if restore then restore(p,key,w);return end
TheSim:GetPersistentString('mw_bp_pos',function(ok,s)
if not ok or not s or p[key]~=w or not valid(w) then return end
for l in s:gmatch('[^\n]+') do local n,x,y=l:match('^([^=]+)=([%-%d%.]+),([%-%d%.]+)$');if n==key and tonumber(x) and tonumber(y) then w:SetPosition(tonumber(x),tonumber(y),0);break end end
end)
TheSim:GetPersistentString('mw_bp_mult',function(ok,s)
if not ok or not s or p[key]~=w or not valid(w) then return end
for l in s:gmatch('[^\n]+') do local n,m=l:match('^([^=]+)=([%d%.]+)$');if n==key and tonumber(m) then m=math.max(.5,math.min(2.5,tonumber(m)));w.MW_mult=m;w:SetScale(w.MW_bs*m,w.MW_bs*m,w.MW_bs*m);break end end
end)
end
local function panel(x,y,anchor)
local r=p.HUD:AddChild(W('Farm'..k..'Anchor'));r:SetHAnchor(anchor or ANCHOR_LEFT);r:SetVAnchor(ANCHOR_BOTTOM);r:SetPosition(0,0,0);Q[k..'root']=r
local w=r:AddChild(W('Farm'..k));w:SetPosition(x,y,0);register(w,'_mq4farm'..k);return w
end
local function text(w,s,x,y,n)
 local t=w:AddChild(T(CHATFONT or UIFONT or TALKINGFONT or NUMBERFONT,math.max(22,n or 22),s));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(1,.96,.91,1);return t
end
local function fittext(t,width,height,size,minimum)
 if UI then return UI.fitText(t,width,height,size,minimum) end
 local set=t.SetString;local last
 function t:SetString(v)
  v=tostring(v or "");if last==v then return end;last=v
  if self.ResetRegionSize then self:ResetRegionSize() end
  self:SetSize(size);set(self,v)
  if self.GetRegionSize and self.SetRegionSize then
   local n=size;local a=self:GetRegionSize()
   while type(a)=="number" and a>width and n>minimum do n=n-1;self:SetSize(n);a=self:GetRegionSize() end
   if type(a)=="number" and a>width then
    local short=v
    for _=1,160 do
     if #short==0 then set(self,"");break end
     short=short:gsub("[^\128-\191][\128-\191]*$","");set(self,short.."…")
     local w=self:GetRegionSize();if type(w)~="number" or w<=width then break end
    end
   end
   self:SetRegionSize(width,height);self:SetHAlign(ANCHOR_MIDDLE)
  end
 end
 t:SetString(t:GetString())
end
local function picker(title,body,items)
 local owner=Q[k..'root']
 if not valid(owner) or not playing() then return false end
 if UI and #tostring(body or "")<=420 and #items<=5 then
  local ok,modal=pcall(UI.dialog,title,body,items,function() return playing() and valid(owner) and Q[k..'root']==owner end,say)
  if ok and modal then Q[k..'dialog']=modal;return true end
 end
 local ok,P=pcall(require,"screens/redux/popupdialog")
 if not ok or not P then say("Не удалось открыть список");return false end
 local buttons={}
 for _,v in ipairs(items) do local fn=v[2];buttons[#buttons+1]={text=v[1],cb=function() TheFrontEnd:PopScreen();if fn and playing() and valid(owner) and Q[k..'root']==owner then local yes,e=pcall(fn);if not yes then say(e) end end end} end
 buttons[#buttons+1]={text="Назад",cb=function() TheFrontEnd:PopScreen() end}
 local yes,e=pcall(function() TheFrontEnd:PushScreen(P(title,body,buttons,230,"bigger","dark_wide")) end)
 if not yes then say(e) end;return yes
end
local function art(w,n,x,y,size,slot)
if slot then local bg=w:AddChild(I('images/hud.xml','equip_slot.tex'));bg:ScaleToSize(size+4,size+4);bg:SetPosition(x,y,0);bg:SetTint(1,1,1,.20);bg:SetClickable(false) end
local bind=rawget(_G,'MQ4_ICON_BIND')
 if bind then return bind(w,n,x,y,size) end
 local t=w:AddChild(T(NUMBERFONT,15,''));t:SetPosition(x,y,0);t:SetClickable(false)
 local function set(v) t:SetString(v and v:sub(1,4):upper() or '') end
 set(n);return set
end
local function button(w,n,x,y,fn)
local b=w:AddChild(IB('images/hud.xml','equip_slot.tex','equip_slot.tex','equip_slot.tex'));b:SetPosition(x,y,0);b.image:SetTint(.64,.76,.66,.40)
local set=art(b,n,0,0,40,false)
b:SetOnClick(function() if playing() then local ok,err=pcall(fn);if not ok then if k=='farm' then Q.farmmode=0 end;say('Кнопка: '..tostring(err)) end end end);return b,set
end
local ru={seeds='Обычные семена',carrot='Морковь',corn='Кукуруза',potato='Картофель',tomato='Помидор',asparagus='Спаржа',eggplant='Баклажан',pumpkin='Тыква',watermelon='Арбуз',dragonfruit='Питайя',durian='Дуриан',garlic='Чеснок',onion='Лук',pepper='Перец',pomegranate='Гранат'}
local function block(w,x,y,width,height,r,g,b,a)
 if UI then return UI.rect(w,x,y,width,height,r,g,b,a) end
 local q=w:AddChild(I('images/global.xml','square.tex'));q:SetPosition(x,y,0);q:ScaleToSize(width,height);q:SetTint(r,g,b,a or 1);q:SetClickable(false);return q
end
local function touch(w,label,x,y,width,height,fn)
 local b=UI and UI.button(w,width,height,'normal') or w:AddChild(IB('images/global.xml','square.tex','square.tex','square.tex'));b:SetPosition(x,y,0)
 if not UI then b.image:ScaleToSize(width,height);b.image:SetTint(.30,.26,.17,1) end
 if b.SetFocusScale then b:SetFocusScale(1,1,1) end
 local t=text(b,label,0,0,25);fittext(t,width-7,height-4,25,19)
 b.scale_on_focus=false;b.move_on_click=false
 if b.ForceImageSize then b:ForceImageSize(width,height) else b.size_x=width;b.size_y=height;b.image:ScaleToSize(width,height) end
 b:SetOnClick(function() if playing() then local ok,err=pcall(fn);if not ok then if k=='farm' then Q.farmmode=0 end;say('Кнопка: '..tostring(err)) end end end)
 return b,t
end
local function name(n)
 local crop=n:match('^(.-)_seeds$')
 return ru[n] or (crop and ru[crop] and ('Семена: '..ru[crop])) or STRINGS.NAMES[n:upper()] or n
end
local function reasonru(s)
 if not s then return 'Нет подходящей схемы' end
 if s:find('center already planted',1,true) then return 'Центр уже занят' end
 if s:find('L needs',1,true) or s:find('need 8 outer',1,true) then return 'Нужно 8 крайних лунок' end
 if s:find('outer mound',1,true) or s:find('outer grid',1,true) then return 'Неровные лунки: вспаши 3×3' end
 if s:find('existing crops conflict',1,true) then return 'Растения мешают схеме 4+4' end
 if s:find('family spacing',1,true) then return 'Мало соседей одного вида' end
 if s:find('Save off-season seeds',1,true) then return 'Не сезон: сохрани семена' end
 if s:find('No seeds',1,true) then return 'Нет доступных семян: проверь резерв / сезон' end
 if s:find('Use discovery mode',1,true) then return 'Обычные семена: выбери Семена' end
 if s:find('Wait for crops',1,true) then return 'Растёт: уход или новые лунки' end
 if s:find('Prepare clean plots',1,true) then return 'Подготовь чистые грядки' end
 if s:find('Poor soil or family conditions',1,true) then return 'Плохие условия: сохрани семена, проверь почву' end
 if s:find('Invalid planting plan',1,true) then return 'Некорректная схема: повтори ПУСК' end
 if s:find('Try simpler ratios',1,true) then return 'Попробуй меньше культур' end
 if s:find('Planning',1,true) then return 'Подбираю схему...' end
 return 'Нужны совместимые сезонные семена'
end
local function inventory() return p.replica.inventory end
local function eachitem(fn)
local inv=inventory();if not inv then return end
for _,i in pairs(inv:GetItems() or {}) do if i and i:IsValid() then fn(i) end end
local b=inv:GetOverflowContainer();if b then for _,i in pairs(b:GetItems() or {}) do if i and i:IsValid() then fn(i) end end end
end
local function stack(i) local r=i.replica and i.replica.stackable;return r and r:StackSize() or 1 end
local function selected()
local inv=inventory();local a=inv and inv:GetActiveItem()
if a then return a end
local bar=p.HUD.controls and p.HUD.controls.inv
if bar and bar.GetCursorItem then local ok,i=pcall(bar.GetCursorItem,bar);if ok then return i end end
end
local function idle(allowactive)
local gate=rawget(_G,'MQ44_ALLOW');if gate and not gate(p,'farm',not allowactive) then return nil end
if not playing() or p._mqpause or ((p._mqstore and p._mqstore.active) or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options or p._mqkitchen.guideOpen))) then return nil end
local pc=p.components.playercontroller;local inv=inventory()
if not pc or not inv or not pc:IsEnabled() or pc:IsBusy() or pc:IsDoingOrWorking() or pc.directwalking or pc.dragwalking or p:HasTag('moving') or pc.placer or pc.deployplacer or inv:IsHeavyLifting() or (not allowactive and inv:GetActiveItem()) or p:GetBufferedAction() then return nil end
local act=p:GetBufferedAction();if p:HasTag('attack') or (p.sg and p.sg:HasStateTag('attack')) or (act and act.action==ACTIONS.ATTACK) then return nil end
local rider=p.replica.rider;if rider and rider:IsRiding() then return nil end
local c=p.replica.combat;local e=c and c:GetTarget();if e and e:IsValid() and p:GetDistanceSqToInst(e)<=36 and e.replica and e.replica.combat and e.replica.combat:GetTarget()==p then return nil end
return pc,inv
end
local function actionbutton(pc,a)
if pc.ismastersim then pc.locomotor:PushAction(a,true);return true
elseif not pc.locomotor then if a.action.pre_action_cb then a.action.pre_action_cb(a) end;pc:RemoteActionButton(a,true);return true
elseif pc:CanLocomote() then a.preview_cb=function() pc:RemoteActionButton(a,true) end;pc.locomotor:PreviewAction(a,true);return true end
return false
end
local function pointaction(pc,x,z,kind)
local a,b=pc:GetGroundUseAction(Vector3(x,0,z))
local act=b and b.action==kind and b or nil
if not act then return false end
if pc.ismastersim then pc:DoAction(act);return true end
local function send()
local pos=act.pos
if pos and pos.local_pt then SendRPCToServer(RPC.ControllerAltActionButtonPoint,act.action.code,pos.local_pt.x,pos.local_pt.z,true,nil,nil,act.action.mod_name,pos.walkable_platform,pos.walkable_platform~=nil)
else SendRPCToServer(RPC.ControllerAltActionButtonPoint,act.action.code,x,z,true,nil,nil,act.action.mod_name,nil,false) end
end
if not pc.locomotor then if act.action.pre_action_cb then act.action.pre_action_cb(act) end;send();return true
elseif pc:CanLocomote() then act.preview_cb=send;pc:DoAction(act);return true end
return false
end

local defs=require('prefabs/farm_plant_defs').PLANT_DEFS
local function cropof(e)
local n=e and e.prefab and e.prefab:match('^farm_plant_(.+)$')
return n and n~='randomseed' and defs[n] and n or nil
end
local function stock()
local s,seen={},{};local function add(i)
if not i or not i:IsValid() or seen[i] then return end;seen[i]=true
local n=i.prefab:match('^(.-)_seeds$')
if i.prefab=='seeds' then s.seeds=(s.seeds or 0)+stack(i) elseif n and defs[n] then s[n]=(s[n] or 0)+stack(i) end
end
eachitem(add);local inv=inventory();if inv then add(inv:GetActiveItem()) end
return s
end
local weights={potato=10,tomato=10,garlic=12,pepper=12,onion=11,dragonfruit=9,asparagus=8,watermelon=7,carrot=6,pumpkin=6,corn=7,eggplant=5,pomegranate=5,durian=2}
local function reserve(n,count,kind)
 if n=="seeds" or kind=="nursery" or kind=="discover" or kind=="manual" or Q.seedreserve==false then return 0 end
 if Q.seedreserve==2 then return math.min(count,2) end
 return count==1 and 1 or 0
end
local function usable(kind,snapshot)
 local st={};for n,c in pairs(snapshot or stock()) do st[n]=c end
 for n,c in pairs(st) do st[n]=math.max(0,c-reserve(n,c,kind)) end
 return st
end
local function soilnutrients(cx,cz)
 local m=TheWorld.components and TheWorld.components.farming_manager
 local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(cx,0,cz)
 if m and m.GetTileNutrients then
  local ok,a,b,c=pcall(m.GetTileNutrients,m,tx,tz)
  if ok and type(a)=="number" and type(b)=="number" and type(c)=="number" then return {a,b,c},true end
 end
 local low={[1]=0,[2]=1,[3]=25,[4]=50,[5]=100}
 for _,e in ipairs(TheSim:FindEntities(cx,0,cz,.5,nil,{"INLIMBO"})) do
  if e.prefab=="nutrients_overlay" and e.nutrientlevels then
   local ok,v=pcall(function() return e.nutrientlevels:value() end)
   if ok and type(v)=="number" then
    local a,b,c=low[v%8],low[math.floor(v/8)%8],low[math.floor(v/64)%8]
    if a and b and c then return {a,b,c},false end
   end
  end
 end
end
local function vec(n)
local d=defs[n];local c=d.nutrient_consumption or {0,0,0};local sum,restores=0,0
local restore=d.nutrient_restoration or {};for i=1,3 do sum=sum+(c[i] or 0);if restore[i] then restores=restores+1 end end
local v={};for i=1,3 do v[i]=-(c[i] or 0)+(restore[i] and restores>0 and sum/restores or 0) end
return v
end
local function plotstamp(x,z,tiles)
 local permitted;if tiles then permitted={};for _,q in ipairs(tiles) do permitted[q.id]=true end end
 local map=TheWorld.Map;local tx,tz=map:GetTileCoordsAtPoint(x,0,z);local cx,cy,cz=map:GetTileCenterPoint(tx,tz)
 if cx and cz then x,z=cx,cz end
 local a={};local radius=9
 if tiles then for _,q in ipairs(tiles) do radius=math.max(radius,math.sqrt((q.x-x)^2+(q.z-z)^2)+3.1) end end
 for _,e in ipairs(TheSim:FindEntities(x,0,z,radius,nil,{'INLIMBO'},{'soil','farm_plant','farm_plant_killjoy'})) do
  if e:IsValid() and (e:HasTag('farm_plant') or e:HasTag('farm_plant_killjoy') or (e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK'))) then
   local ex,ey,ez=e.Transform:GetWorldPosition();local ix,iz=map:GetTileCoordsAtPoint(ex,ey,ez)
    if not permitted or permitted[ix..','..iz] then a[#a+1]=tostring(e.GUID)..':'..e.prefab end
  end
 end
 table.sort(a);return table.concat(a,',')
end
local seasonnext={autumn='winter',winter='spring',spring='summer',summer='autumn'}
-- A conservative season-boundary estimate; unknown world data is not invented.
local function seasonfit(n,season)
 local d=defs[n];if not d or not d.good_seasons or not season or not d.good_seasons[season] then return false end
 if seasonnext[season] and d.good_seasons[seasonnext[season]] then return true end
 local st=TheWorld.state;local left=tonumber(st.remainingdaysinseason)
 local day=tonumber(TUNING.TOTAL_DAY_TIME)
 local light,night=tonumber(st.daysegs),tonumber(st.nightsegs)
 local dusk=tonumber(st.dusksegs)
 if not left or not day or day<=0 or not light or not dusk or not night or light+dusk<=0 then return true end
 local duration=0
 for _,stage in ipairs({'seed','sprout','small','med'}) do
  local t=d.grow_time and d.grow_time[stage];if type(t)~='table' or type(t[2])~='number' then return true end
  duration=duration+t[2]
 end
 local fraction=(light+dusk)/(light+dusk+night)
 return math.max(0,left-(tonumber(st.time) or 0))>=duration*.5/day/fraction+.25
end
local function makeplan(scope,onlyL,safe,origin,allowedtiles,kind,snapshot)
scope=scope or 4
local work=0;local function pulse(n) work=work+n;if work>=3500 then work=0;coroutine.yield() end end
local map=TheWorld.Map;local x,y,z=p.Transform:GetWorldPosition()
local tx,tz=map:GetTileCoordsAtPoint(x,y,z);if origin then tx,tz=origin[1],origin[2] end;local season=TheWorld.state.season
local family=TUNING.FARM_PLANT_SAME_FAMILY_MIN or 4
local maxplants=math.min(9,TUNING.FARM_PLANT_OVERCROWDING_MAX_PLANTS or TUNING.FARM_PANT_OVERCROWDING_MAX_PLANTS or 10)
local stocknow=usable(kind or 'smart',snapshot);local names={}
for n,d in pairs(defs) do
if n~='randomseed' and d.good_seasons and d.good_seasons[season] and d.nutrient_consumption and (not safe or seasonfit(n,season)) then names[#names+1]=n end
end
table.sort(names)
local tilecache={}
local function readtile(ix,iz)
local id=ix..','..iz;if allowedtiles and not allowedtiles[id] then return end;if tilecache[id]~=nil then return tilecache[id] or nil end
tilecache[id]=false
local cx,cy,cz=map:GetTileCenterPoint(ix,iz)
if not cx or not cz or map:GetTileAtPoint(cx,0,cz)~=WORLD_TILES.FARMING_SOIL then return end
local tile={id=ix..','..iz,cx=cx,cz=cz,holes={},existing={},counts={},size=0};tile.nutrients=soilnutrients(cx,cz)
for _,weed in ipairs(TheSim:FindEntities(cx,0,cz,3.1,{'farm_plant_killjoy'},{'INLIMBO'})) do local wx,wy,wz=weed.Transform:GetWorldPosition();local ax,az=map:GetTileCoordsAtPoint(wx,wy,wz);if ax==ix and az==iz then return end end
for _,e in ipairs(TheSim:FindEntities(cx,0,cz,3.1,nil,{'INLIMBO'},{'soil','farm_plant'})) do
if e:IsValid() then
local ex,ey,ez=e.Transform:GetWorldPosition();local ax,az=map:GetTileCoordsAtPoint(ex,ey,ez)
if ax==ix and az==iz then
if e:HasTag('farm_plant') then
local n=cropof(e)
if not n or e:HasTag('farm_plant_killjoy') or not defs[n].good_seasons or not defs[n].good_seasons[season] or (safe and not seasonfit(n,season)) then return end
tile.size=tile.size+1;tile.counts[n]=(tile.counts[n] or 0)+1
tile.existing[#tile.existing+1]={crop=n,x=ex,z=ez}
elseif e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK') then
tile.holes[#tile.holes+1]={e=e,id=e.GUID,x=ex,z=ez}
end
end
end
end
if tile.size>maxplants then return end
tilecache[id]=tile;return tile
end
local sets={}
if scope==1 then sets={{{0,0}}}
elseif scope==2 then sets={{{0,0},{1,0}},{{0,0},{-1,0}},{{0,0},{0,1}},{{0,0},{0,-1}}}
elseif scope==4 then
for _,dx in ipairs({1,-1}) do for _,dz in ipairs({1,-1}) do sets[#sets+1]={{0,0},{dx,0},{0,dz},{dx,dz}} end end
else return nil,'Invalid scope' end
local best;local foundtiles=false;local balanced=false;local tries=0
local layoutwhy
-- v1.7.7: assign real outer mounds independently on each tile.
local function pairlayout(q,groups,orientation)
 local pts={}
 for _,h in ipairs(q.existing) do pts[#pts+1]=h end
 for _,h in ipairs(q.holes) do pts[#pts+1]=h end
 local function fail(s) return nil,q.id..': '..s end
 if #pts<8 or #pts>9 then return fail('L needs 8 outer; found '..#pts) end
 local center,cd
 for i,h in ipairs(pts) do
  local d=(h.x-q.cx)^2+(h.z-q.cz)^2
  if not cd or d<cd then center,cd=i,d end
 end
 if cd and cd<=.90^2 then
  if pts[center].crop then return fail('center already planted') end
  table.remove(pts,center)
 end
 if #pts~=8 then return fail('need 8 outer holes; found '..#pts) end
 local spacing=math.max(1.25,TUNING.FARM_TILL_SPACING or 1.25)+.025
 local perimeter={1,2,3,4,6,7,8,9}
 local choices={}
 for i,h in ipairs(pts) do
  local list={}
  for _,j in ipairs(perimeter) do
   local x=q.cx+((j-1)%3-1)*spacing
   local z=q.cz+(math.floor((j-1)/3)-1)*spacing
   local d=(h.x-x)^2+(h.z-z)^2
   if d<=.90^2 then list[#list+1]={j=j,d=d} end
  end
  if #list==0 then return fail('outer mound off grid') end
  table.sort(list,function(a,b) return a.d<b.d end)
  choices[#choices+1]={h=h,list=list}
 end
 table.sort(choices,function(a,b) return #a.list<#b.list end)
 local slots,bestslots,bestcost={}
 local function match(i,cost)
  if bestcost and cost>=bestcost then return end
  if i>#choices then
   bestcost=cost;bestslots={}
   for j,h in pairs(slots) do bestslots[j]=h end
   return
  end
  local a=choices[i]
  for _,v in ipairs(a.list) do if not slots[v.j] then
   slots[v.j]=a.h;match(i+1,cost+v.d);slots[v.j]=nil
  end end
 end
 match(1,0)
 if not bestslots then return fail('outer grid overlaps; retill') end
 local base='AAAA.BBBB'
 for offset=0,7 do
  local variant=(orientation+offset)%8
  local out,ok={},true
  for _,i in ipairs(perimeter) do
   local x,z=(i-1)%3-1,math.floor((i-1)/3)-1
   if variant>=4 then x=-x end
   for r=1,variant%4 do x,z=-z,x end
   local j=(z+1)*3+x+2
   local n=groups[base:sub(j,j)=='A' and 1 or 2].n
   local h=bestslots[i]
   if h.crop and h.crop~=n then ok=false;break end
   if not h.crop then out[#out+1]={h=h,n=n} end
  end
  if ok then return out,'L+L' end
 end
 return fail('existing crops conflict with L+L')
end
for _,offsets in ipairs(sets) do
local tiles,good={},true;local capacity=maxplants;local existing={};local mincount={};local cx,cz=0,0
for _,o in ipairs(offsets) do
local q=readtile(tx+o[1],tz+o[2]);if not q then good=false;break end
tiles[#tiles+1]=q;cx=cx+q.cx;cz=cz+q.cz
capacity=math.min(capacity,q.size+#q.holes)
for n,c in pairs(q.counts) do existing[n]=(existing[n] or 0)+c;mincount[n]=math.max(mincount[n] or 0,c) end
end
if good then
foundtiles=true;cx=cx/#tiles;cz=cz/#tiles
local seedlimit={};local available={};local vectors={}
for _,n in ipairs(names) do
local max=math.min(capacity,math.floor(((stocknow[n] or 0)+(existing[n] or 0))/#tiles))
local lo=mincount[n] or 0
if max<lo then good=false;break end
if max>0 then available[#available+1]=n;seedlimit[n]={lo=lo,hi=max};vectors[n]=vec(n) end
end
if good then
local counts={};local candidates={}
local lower,upper={},{}
lower[#available+1]={0,0,0};upper[#available+1]={0,0,0}
for i=#available,1,-1 do
 local v=vectors[available[i]];lower[i]={};upper[i]={}
 for j=1,3 do lower[i][j]=math.min(0,v[j],lower[i+1][j]);upper[i][j]=math.max(0,v[j],upper[i+1][j]) end
end
local nodes=0;local known={}
local function enumerate(i,total,a,b,c)
pulse(1);nodes=nodes+1;if nodes>42000 or total>capacity then return end
local left=capacity-total;local vals={a,b,c};for j=1,3 do if vals[j]+left*lower[i][j]>.001 or vals[j]+left*upper[i][j]<-.001 then return end end
if i>#available then
if total*#tiles<=0 or math.abs(a)>.001 or math.abs(b)>.001 or math.abs(c)>.001 then return end
local jobs=0;local types=0;local variety=0;local demand={0,0,0}
for _,n in ipairs(available) do
local count=counts[n] or 0
if count>0 then
if count*#tiles<(defs[n].family_min_count or family) then return end
types=types+1
for k=1,3 do demand[k]=demand[k]+count*(defs[n].nutrient_consumption[k] or 0) end
if n=='garlic' or n=='pepper' or n=='onion' then variety=variety+1 end
end
jobs=jobs+count*#tiles-(existing[n] or 0)
end
if jobs<=0 or (onlyL and (types~=2 or total~=8)) then return end
if onlyL then for _,n in ipairs(available) do local c=counts[n] or 0;if c~=0 and c~=4 then return end end end
local id={};for _,n in ipairs(available) do id[#id+1]=tostring(counts[n] or 0) end;id=table.concat(id,',');if known[id] then return end;known[id]=true
balanced=true;local v={};for n,cnt in pairs(counts) do if cnt>0 then v[n]=cnt end end
local risk=0;for _,tile in ipairs(tiles) do for j=1,3 do risk=risk+math.max(0,demand[j]-(tile.nutrients and tile.nutrients[j] or (TUNING.STARTING_NUTRIENTS_MIN or 20))) end end
local utility=0;for n,qty in pairs(v) do utility=utility+qty*(weights[n] or 1) end
local bonus=(kind=='warly' and utility*12 or 0)+(v.potato and v.tomato and total==8 and types==2 and 24 or 0)
candidates[#candidates+1]={counts=v,score=jobs*100-types*12-risk*2+bonus,total=total,demand=demand,risk=risk}
if #candidates>640 then table.sort(candidates,function(x,y) return x.score>y.score end);for j=#candidates,321,-1 do candidates[j]=nil end end
return
end
local n=available[i];local lim=seedlimit[n];local v=vectors[n]
for count=math.min(lim.hi,capacity-total),lim.lo,-1 do
if (not onlyL or count==0 or count==4) and (count==0 or count*#tiles>=(defs[n].family_min_count or family)) then
counts[n]=count;enumerate(i+1,total+count,a+v[1]*count,b+v[2]*count,c+v[3]*count)
end
end
counts[n]=nil
end
-- Test practical balanced ratios before bounded general enumeration.
local function common(picks,qty)
 local total,a,b,c=0,0,0,0
 for _,n in ipairs(available) do counts[n]=0 end
 for i,n in ipairs(picks) do counts[n]=qty[i] end
 for _,n in ipairs(available) do
  local v=counts[n];local l=seedlimit[n]
  if v<l.lo or v>l.hi then return end
  total=total+v;local z=vectors[n];a=a+v*z[1];b=b+v*z[2];c=c+v*z[3]
 end
 enumerate(#available+1,total,a,b,c)
end
for i=1,#available do for j=i+1,#available do
 local a,b=available[i],available[j]
 for _,v in ipairs({{4,4},{6,3},{3,6},{2,2},{2,4},{4,2}}) do common({a,b},v) end
 for k=j+1,#available do local c=available[k]
  for _,v in ipairs({{3,3,3},{4,2,2},{2,4,2},{2,2,4},{2,2,2}}) do common({a,b,c},v) end
 end
 pulse(8)
end end
counts={}
local function signature(c)
local v={};for n,qty in pairs(c.counts) do v[#v+1]=n..':'..qty end
table.sort(v);return table.concat(v,',')
end
local function sortCandidates()
 for _,c in ipairs(candidates) do c.signature=signature(c) end
 table.sort(candidates,function(a,b) if a.score~=b.score then return a.score>b.score end return a.signature<b.signature end)
end
local function layout(candidate,orderkind,sortkind)
pulse(100);local groups={}
for n,c in pairs(candidate.counts) do groups[#groups+1]={n=n,c=c} end
table.sort(groups,function(a,b)
if orderkind==1 and a.c~=b.c then return a.c<b.c end
if orderkind==2 and a.c~=b.c then return a.c>b.c end
if orderkind==4 then return a.n>b.n end
return a.n<b.n
end)
local jobs,all,used={}, {},{}
local shape='Calculated'
local pair=#groups==2 and groups[1].c==4 and groups[2].c==4
-- General combinations: mirror planting priorities toward shared seams.
local function key(h,q)
 local lx,lz=h.x-q.cx,h.z-q.cz
 local u=lx*(q.cx>cx and -1 or 1)
 local v=lz*(q.cz>cz and -1 or 1)
 local kind=(sortkind-1)%12+1
 -- Staggered inner bands: up to four singleton families can share
 -- a 2x2 plot without all demanding the same inner corner.
 if sortkind>=13 and sortkind<=24 then
  local tier=(q.cx~=cx and u<-.25 and 1 or 0)+(q.cz~=cz and v<-.25 and 1 or 0)
  local dx=kind%2==0 and -lx or lx
  local dz=math.floor((kind-1)/2)%2==0 and lz or -lz
  local axis=kind<=4 and dx or kind<=8 and dz or dx+dz
  return tier*100+axis,kind<=4 and dz or dx
 end
 local a
 if kind==1 then a=-u-v
 elseif kind==2 then a=-u
 elseif kind==3 then a=-v
 elseif kind==4 then a=-math.min(u,v)
 elseif kind==5 then a=-math.max(u,v)
 elseif kind==6 then a=u+v
 elseif kind==7 then a=u
 elseif kind==8 then a=v
 elseif kind==9 then a=math.abs(u-v)
 elseif kind==10 then a=math.abs(u+v)
 elseif kind==11 then a=u*u+v*v
 else a=-(u*u+v*v) end
 local b=math.floor((sortkind-1)/12)%2==0 and -u or -v
 return a,b
end
for _,q in ipairs(tiles) do
local holes={};for _,h in ipairs(q.holes) do holes[#holes+1]=h end
table.sort(holes,function(a,b)
local ax,az=key(a,q);local bx,bz=key(b,q)
ax=math.floor(ax*100+.5);bx=math.floor(bx*100+.5)
if ax~=bx then return ax<bx end
if az~=bz then return az<bz end
return a.id<b.id
end)
for _,e in ipairs(q.existing) do all[#all+1]=e end
local function add(h,n)
local item={e=h.e,id=h.id,crop=n,x=h.x,z=h.z,tile=q.id}
jobs[#jobs+1]=item;all[#all+1]=item;used[n]=(used[n] or 0)+1
end
if pair then
 local pattern,label=pairlayout(q,groups,(sortkind-1)%8)
 if not pattern then layoutwhy=label;return end
 shape=label
 for _,v in ipairs(pattern) do add(v.h,v.n) end
else
 shape=candidate.total..' / tile'
 for _,g in ipairs(groups) do
  local missing=g.c-(q.counts[g.n] or 0)
  if missing<0 then return end
  for j=1,missing do
   local idx=1
   if sortkind>=25 and #q.existing>0 then
    local bestdist
    for i,h in ipairs(holes) do
     for _,e in ipairs(q.existing) do if e.crop==g.n then
      local dist=(h.x-e.x)^2+(h.z-e.z)^2
      if not bestdist or dist<bestdist then idx=i;bestdist=dist end
     end end
    end
   end
   local h=table.remove(holes,idx);if not h then return end
   add(h,g.n)
  end
 end
end
end
for _,a in ipairs(all) do
local d=defs[a.crop];local radius=d.family_check_dist or TUNING.FARM_PLANT_SAME_FAMILY_RADIUS or 4
local count=0
for _,b in ipairs(all) do if a.crop==b.crop and (a.x-b.x)^2+(a.z-b.z)^2<=radius*radius+.0001 then count=count+1 end end
if count<(d.family_min_count or family) then layoutwhy='family spacing: '..a.crop..' '..count;return end
end
local need={};local desc={};local totals={}
for _,g in ipairs(groups) do desc[#desc+1]=name(g.n)..' x'..g.c;need[g.n]=used[g.n] or 0;if need[g.n]>0 then totals[#totals+1]=name(g.n)..' x'..need[g.n] end end
local ids={};local free=0
for _,q in ipairs(tiles) do ids[q.id]=true;free=free+#q.holes end
return {jobs=jobs,done={},season=season,description=table.concat(desc,' + '),totaldescription=table.concat(totals,' + '),perTile=candidate.total,need=0,required=need,unused=free-#jobs,tile=tx..','..tz,tiles=ids,scope=#tiles,score=candidate.score,shape=shape,demand=candidate.demand,risk=candidate.risk,expected=all}
end
local function tryCandidates(limit)
 sortCandidates()
 for _,candidate in ipairs(candidates) do
  if tries>=limit or (best and candidate.score<=best.score) then break end
  local pl
  for sort=1,36 do
   for order=1,4 do
    if tries>=limit then break end
    tries=tries+1;pl=layout(candidate,order,sort);if pl then break end
   end
   if pl or tries>=limit then break end
  end
  if pl then best=pl;return pl end
 end
end
local commonBest=tryCandidates(math.min(2304,tries+576))
if not commonBest or commonBest.perTile<capacity-1 then
 counts={};enumerate(1,0,0,0,0);tryCandidates(2304)
end
end
end
end
if best then return best end
return nil,tries>=2304 and 'Try simpler ratios' or not foundtiles and 'Prepare clean plots' or balanced and (layoutwhy or 'Layout blocked: incompatible crop pattern') or 'Need matching in-season seeds; try fewer tiles'
end

clear()
if k=='farm' then Q.farmmode=0;Q.smartplan=nil;Q.preview=nil;Q.farmoptions=false elseif k=='crop' then Q.preview=nil end
if not on then say(k..' off');return end
-- Context visibility only, separate from the planting algorithm.
local function gardenContext(wasnear)
 local inv=inventory()
 local function tool(e)
  if not e or not e:IsValid() then return false end
  local n=e.prefab or ''
  return n=='seeds' or n:match('_seeds$')~=nil or n=='farm_plow_item' or n=='farm_hoe' or n=='golden_farm_hoe' or e:HasTag('farmtiller')
 end
 local held=inv and inv:GetEquippedItem(EQUIPSLOTS.HANDS)
 local item=selected()
 local x,y,z=p.Transform:GetWorldPosition()
 local map=TheWorld.Map
 local tx,tz=map:GetTileCoordsAtPoint(x,y,z)
 local radius=wasnear and 8 or 6
 local near=false
 if tx and tz then
  for dx=-2,2 do
   for dz=-2,2 do
    local cx,cy,cz=map:GetTileCenterPoint(tx+dx,tz+dz)
    if cx and cz and (cx-x)^2+(cz-z)^2<=radius*radius and map:GetTileAtPoint(cx,0,cz)==WORLD_TILES.FARMING_SOIL then near=true;break end
   end
   if near then break end
  end
 end
 return near,near or tool(held) or tool(item)
end
if k=='farm' then
local w=panel(310,120)
local controls=w:AddChild(W('FarmControls'));local mini=w:AddChild(W('FarmMini'))
local G={page=1,crop=1,recipe=1,open=false,expanded=false,used={},approved=false,total=0}
if UI then UI.frame(controls,300,112,true) else block(controls,0,0,300,112,.07,.064,.052,.91);block(controls,0,55,296,2,.75,.64,.43,.85) end
local t=text(controls,'Готово',-16,-37,24);fittext(t,248,34,24,19)
local mode=0;local modes={'Стоп','Уход','','Посадка','Посадка'}
local choice=1;local manualprefab
-- 4+4 reserves the centre of every 3x3 tile, regardless of inventory count.
-- No watering mode, no separate farm options screen.
local choices={{4,'Авто',false,'gardeneerhat',nil,p.prefab=='warly' and 'warly' or 'smart'},{4,'Семена',false,'seeds','seeds','discover'},{4,'Культура',false,'carrot_seeds',nil,'single'},{1,'Уход',false,'gardeneerhat'}}
local sizechoice=1;local sizes={4,2,1};local scope=4;Q.smartscope=4
local pending,seedname,plan,manualtile,search,worktiles,searchkey;local attempts={};local tilled={};local tillpending;local nextPlan=0;local planted=0;local returnnext=0;local invalidSince
local expanded=false;Q.farmoptions=false
local selectmode,reset,startstop,modepicker
local function choose(i,seed)
 if mode>0 or not selectmode then return end
 choice=i;manualprefab=seed;reset();selectmode();G.last=nil;if G.draw then G.draw() end
end
local function seedsmenu(page)
 local st=stock();local rows={}
 for n,c in pairs(st) do if n~="seeds" and c>0 then rows[#rows+1]={n=n,count=c,safe=seasonfit(n,TheWorld.state.season)} end end
 table.sort(rows,function(a,b) if a.safe~=b.safe then return a.safe end;return name(a.n)<name(b.n) end)
 if #rows==0 then picker("Семена","В инвентаре и рюкзаке нет семян.",{});return end
 local pages=math.ceil(#rows/2);page=math.max(1,math.min(pages,page or 1))
 local items={};local desc={}
 for j=(page-1)*2+1,math.min(#rows,page*2) do
  local r=rows[j];local n=r.n;local seed=n.."_seeds"
  desc[#desc+1]=name(n).." ×"..r.count.." • "..(n=="seeds" and "случайные" or r.safe and "сезон подходит" or "риск / не сезон")
  items[#items+1]={name(n),function() choose(3,seed) end}
 end
 if pages>1 then items[#items+1]={"Далее "..page.."/"..pages,function() seedsmenu(page%pages+1) end} end
 picker("Выбрать культуру",table.concat(desc,"\n").."\nВне сезона — медленный рост и риск стресса.",items)
end
modepicker=function()
 if mode>0 then
  local st=stock();local rows={};for n,c in pairs(st) do if c>0 then rows[#rows+1]=name(n)..' ×'..c end end;table.sort(rows)
  local details=plan and (plan.totaldescription..'\n'..plan.scope..' т. / '..plan.shape..'\n'..(plan.discovery and 'Есть случайные культуры' or plan.nursery and 'Есть небаланс' or 'Баланс рассчитан')) or (Q.lastStatus or 'Ожидание / посадка')
  if plan and plan.balancedTiles then
   details=details..'\nБаланс: '..plan.balancedTiles..' | частично: '..(plan.partialTiles or 0)..' | редких: '..(plan.rareCount or 0)..' | без семьи: '..(plan.familyRisk or 0)
   if plan.risk and plan.risk>0 then details=details..'\nПроверь питание почвы вручную' end
   if not G.approved then local reserve={};for n,v in pairs(plan.future or {}) do reserve[#reserve+1]=name(n)..' '..math.max(0,(st[n] or 0)-(plan.required[n] or 0))..'/'..v end;table.sort(reserve);if #reserve>0 then details=details..'\nОстаток / цель резерва: '..table.concat(reserve,', ') end end
  end
  picker('Огород — текущий план',details..'\nСемена: '..table.concat(rows,', '),{{'Отменить задачу',function() if G.cancel then G.cancel() end end}});return
 end
 local st=stock()
 picker("Огород","Авто: сезон, баланс и посадка. Варли учитывается сам.\nОбычные семена: "..(st.seeds or 0).."\nВыбор культуры: размножить нужный вид.",{
  {"Авто",function() choose(1) end},
  {"Обычные семена",function() choose(2) end},
  {"Выбрать культуру",function() seedsmenu(1) end},
  {"Уход",function() choose(4) end}
 })
end
local b,set=button(controls,'potato_seeds',-113,24,function() if modepicker then modepicker() end end)
local heading=text(controls,'Авто',-113,-5,22);fittext(heading,88,28,23,19)
local area,sizetext=touch(controls,'4',-39,19,58,54,function()
 if mode>0 or not selectmode then return end
 if not picker("Размер огорода","Выбери количество соседних грядок. Авто использует меньше, если полного участка нет.",{{"1 тайл",function() sizechoice=3;reset();selectmode() end},{"2 тайла",function() sizechoice=2;reset();selectmode() end},{"4 тайла",function() sizechoice=1;reset();selectmode() end}}) then sizechoice=sizechoice%#sizes+1;reset();selectmode() end
end)
local help,helpt=touch(controls,'ПЛАН',27,19,66,54,function() if G.toggle then G.toggle() end end)
local go,gotext=touch(controls,'ПУСК',106,19,84,54,function() if startstop then startstop() end end)
if UI then UI.tone(area,'normal');UI.tone(help,'normal');UI.tone(go,'active') else area.image:SetTint(.13,.22,.23,.88);help.image:SetTint(.18,.28,.24,.92);go.image:SetTint(.19,.35,.25,.95) end
touch(controls,'−',132,-36,32,34,function() G.setExpanded(false) end)
if UI then UI.frame(mini,222,58,true) else block(mini,0,0,222,58,.07,.064,.052,.91);block(mini,0,28,218,2,.75,.64,.43,.85) end
local mbutton,mtitle=touch(mini,'Авто • 4 т.',-39,0,140,50,function() G.setExpanded(true);if mode==4 and plan and not G.approved and G.toggle and not G.open then G.toggle() end end)
local action,actiontext=touch(mini,'Пуск',72,0,72,50,function()
 if mode==4 and plan and not G.approved then G.setExpanded(true);if G.toggle and not G.open then G.toggle() end;return end
 if startstop then startstop() else G.setExpanded(true) end
end)
if UI then UI.tone(mbutton,'normal');UI.tone(action,'active') else mbutton.image:SetTint(.10,.19,.16,.78);action.image:SetTint(.18,.31,.23,.88) end
function G.closeGuide()
 if G.open and mode==4 and plan and not G.approved then G.readyAt=GetTime() end
 G.open=false
 if valid(G.root) then G.root:Hide() end
 helpt:SetString('ПЛАН')
end
function G.setExpanded(v)
 G.expanded=v==true
 if G.expanded then mini:Hide();controls:Show() else controls:Hide();mini:Show();G.closeGuide() end
end
function G.refreshMini()
 local label=mode==0 and ((G.noticeUntil or 0)>GetTime() and G.notice or (choices[choice][2]..' • '..scope..' т.')) or mode==1 and 'Уход' or 'Посадка'
 if mode==4 and plan then
  local done=0;for id in pairs(plan.done) do done=done+1 end
  label=G.approved and (done..'/'..#plan.jobs) or ('План '..#plan.jobs)
 elseif mode==4 then label='Расчёт…' end
 mtitle:SetString(label)
 actiontext:SetString(mode==0 and 'Пуск' or (mode==4 and plan and not G.approved) and 'План' or 'Стоп');if UI then UI.tone(action,mode==0 and 'active' or mode==4 and plan and not G.approved and 'primary' or 'stop') else action.image:SetTint(mode==0 and .24 or mode==4 and plan and not G.approved and .32 or .38,mode==0 and .34 or mode==4 and plan and not G.approved and .28 or .19,.18,.94) end
end
G.setExpanded(false)
-- A single short status remains visible; long messages are sent only on change.
local rawSet=t.SetString
local lastStatus,lastChat
function t:SetString(msg)
 msg=tostring(msg or "")
 if msg==lastStatus then return end
 lastStatus=msg
 local short=msg
 local map={["Готово к запуску"]="Готово",["Подбираю схему..."]="Подбор…",["Встань на грядку"]="На грядку",["Сними общую паузу в меню"]="Пауза",["Сначала закончи готовку"]="Занята кухня",["Вернись на выбранные грядки"]="Вернись",["Вернись на исходный тайл"]="На свой тайл",["Подойди ближе / ожидание"]="Подойди",["Грядка изменилась"]="Грядка изменена",["Возвращаю семена в сумку"]="Возврат семян",["Убери предмет из руки"]="Освободи руки",["Нет ответа. Нажми ПУСК"]="Нет ответа",["Нужны совместимые сезонные семена"]="Нет пары семян",["Нужно 8 крайних лунок"]="Нужно 8 лунок",["Выбери один вид семян"]="Выбери семена",["Попробуй меньше культур"]="Меньше культур"}
 short=map[msg] or msg
 if #short>45 then
  local n=42;while n>0 and short:byte(n+1)>=128 and short:byte(n+1)<=191 do n=n-1 end
  short=short:sub(1,n).."…"
 end
 rawSet(self,short);Q.lastStatus=msg;G.refreshMini()
 if not mode or mode==0 then
  if short~=msg and lastChat~=msg then lastChat=msg;say(msg) end
 end
end
reset=function()
pending=nil;Q.farmPendingUntil=nil;attempts={};tilled={};tillpending=nil;invalidSince=nil;G.used={};G.approved=false;G.total=0;G.replans=0;G.last=nil;G.readyAt=nil;G.notice=nil;G.noticeUntil=nil;G.searchAt=nil;G.searchRestarts=0;G.outsideSince=nil;G.closeGuide();Q.smartidle=nil;nextPlan=0;Q.smartwarning=nil;seedname=nil;plan=nil;search=nil;searchkey=nil;manualtile=nil;worktiles=nil;planted=0;returnnext=0;Q.farmWait=nil;Q.smartplan=nil;Q.preview=nil
end
local function finish(message,keepplan)
G.notice=keepplan and ('Готово '..(plan and #plan.jobs or planted)) or (message=='Уход завершён' and 'Уход ✓' or planted>0 and ('Стоп '..planted) or 'Проверить');G.noticeUntil=GetTime()+8
mode=0;Q.farmmode=0;Q.smartidle=nil;Q.farmWait=nil;pending=nil;Q.farmPendingUntil=nil;search=nil;searchkey=nil;worktiles=nil;gotext:SetString('ПУСК');gotext:SetColour(.70,.93,.76,1);G.closeGuide();G.setExpanded(false);t:SetString(message);G.refreshMini()
if keepplan and plan then G.last=plan;G.total=planted else G.last=nil end
 plan=nil;Q.smartplan=nil;Q.preview=nil;G.approved=false;G.readyAt=nil;G.searchAt=nil
end
function G.cancel()
 mode=0;Q.farmmode=0;reset();selectmode();G.notice='Отмена';G.noticeUntil=GetTime()+4;t:SetString('Отменено');G.refreshMini()
end
selectmode=function()
local o=choices[choice];scope=sizes[sizechoice];Q.smartscope=scope;Q.smartpair=o[3];Q.preview=nil
heading:SetString(o[2]);t:SetString(choice==2 and ('Обычные семена ×'..(stock().seeds or 0)) or manualprefab and name(manualprefab) or 'Готово к запуску')
 set(manualprefab or o[4]);sizetext:SetString(tostring(scope)..' т.');gotext:SetString('ПУСК');gotext:SetColour(.70,.93,.76,1);Q.smartmode=o[1];Q.randomseeds=o[5]=='seeds'
end
startstop=function()
if editing() or TheFrontEnd:GetActiveScreen()~=p.HUD then return end
if mode==4 and plan and not G.approved then
 if GetTime()-(G.readyAt or GetTime())>120 and not G.open then finish('План устарел — нажми ПУСК');return end
 local gate=rawget(_G,'MQ44_ALLOW');local ok,why=true,nil;if gate then ok,why=gate(p,'farm',false) end
 if p._mqpause or not ok or Q.tilling then t:SetString(why or 'Другая задача');return end
 G.approved=true;Q.smartidle=nil;gotext:SetString('СТОП');gotext:SetColour(1,.57,.65,1);G.closeGuide();G.setExpanded(false);show(w,true);t:SetString('Начинаю посадку');G.refreshMini();return
end
if mode>0 then G.cancel();return end
if p._mqpause then t:SetString('Сними общую паузу в меню');return end
local gate=rawget(_G,'MQ44_ALLOW');if gate then local ok,why=gate(p,'farm',false);if not ok then t:SetString(why or 'Другая задача');return end end
if ((p._mqstore and p._mqstore.active) or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options or p._mqkitchen.guideOpen))) then t:SetString('Сначала закончи готовку');return end
local o=choices[choice];scope=sizes[sizechoice];Q.smartscope=scope;Q.smartpair=o[3]
if choice==3 and not manualprefab then seedsmenu(1);return end
if Q.tilling then t:SetString('Сначала останови вспашку');return end
local chosen=selected();reset();G.last=nil;Q.farmError=nil;mode=o[1];Q.farmmode=mode;Q.smartidle=nil
if mode==3 then seedname=manualprefab or o[5];if not seedname and chosen and chosen:IsValid() and chosen.prefab:match('_seeds$') then seedname=chosen.prefab end end
Q.farmoptions=false;t:SetString('Запуск...');gotext:SetString('СТОП');gotext:SetColour(1,.57,.65,1)
if mode>0 then
 local x,y,z=p.Transform:GetWorldPosition();local map=TheWorld.Map;local tx,tz=map:GetTileCoordsAtPoint(x,y,z);if not tx or not tz then finish('Нет данных карты');return end;manualtile=tx..','..tz
 if map:GetTileAtPoint(x,y,z)~=WORLD_TILES.FARMING_SOIL then
  local best,dist
  if o[6] or mode~=4 then
   for dx=-2,2 do for dz=-2,2 do local cx,cy,cz=map:GetTileCenterPoint(tx+dx,tz+dz)
    if cx and cz and map:GetTileAtPoint(cx,0,cz)==WORLD_TILES.FARMING_SOIL then local d=(cx-x)^2+(cz-z)^2;if d<=36 and (not dist or d<dist) then best,dist=(tx+dx)..','..(tz+dz),d end end
   end end
  end
  if not best then finish('Встань на грядку');return end;manualtile=best
 end
end
G.setExpanded(false);show(w,true);G.refreshMini()
end
selectmode()
local function isseed(i) return i and i:IsValid() and (i.prefab=='seeds' or i.prefab:match('_seeds$')) end
local function getseed(prefab)
local found
eachitem(function(v)
if isseed(v) and (not prefab or v.prefab==prefab) and (not found or v.prefab<found.prefab) then found=v end
end)
return found
end
local function manualseed()
if not seedname then
 local i=selected()
 if isseed(i) and i.prefab~='seeds' then seedname=i.prefab end
 if not seedname then
  local types={}
  eachitem(function(e) if isseed(e) and e.prefab~='seeds' then types[e.prefab]=true end end)
  local only,count=nil,0;for n in pairs(types) do only=n;count=count+1 end
  if count==1 then seedname=only end
 end
end
return seedname and getseed(seedname) or nil
end
local function plant(pc,seed,soil)
if not seed or not seed:IsValid() or not soil:IsValid() or not soil:HasTag('soil') or soil:HasTag('NOCLICK') or soil:HasTag('NOBLOCK') then return false end
if not seed.replica or not seed.replica.inventoryitem or not seed.replica.inventoryitem:IsGrandOwner(p) then return false end
local act=pc.GetItemUseAction and pc:GetItemUseAction(seed,soil)
if not act or act.action~=ACTIONS.PLANTSOIL or act.target~=soil then
local picker=p.components.playeractionpicker
if picker then
for _,right in ipairs({true,false}) do
for _,a in ipairs(picker:GetUseItemActions(soil,seed,right) or {}) do
if a.action==ACTIONS.PLANTSOIL and a.target==soil then act=a;break end
end
if act and act.action==ACTIONS.PLANTSOIL and act.target==soil then break end
end
end
end
if not act or act.action~=ACTIONS.PLANTSOIL or act.target~=soil then
if not isseed(seed) then return false end
act=BufferedAction(p,soil,ACTIONS.PLANTSOIL,seed)
end
if pc.ismastersim then
local inv=p.components.inventory
if inv and inv.ControllerUseItemOnSceneFromInvTile then inv:ControllerUseItemOnSceneFromInvTile(seed,soil,ACTIONS.PLANTSOIL.code,ACTIONS.PLANTSOIL.mod_name)
else pc:DoAction(act) end
return true
end
if not RPC.ControllerUseItemOnSceneFromInvTile then return false end
SendRPCToServer(RPC.ControllerUseItemOnSceneFromInvTile,ACTIONS.PLANTSOIL.code,seed,soil,ACTIONS.PLANTSOIL.mod_name)
return true
end
local function farmtiles(x,y,z)
local m=TheWorld.Map;local tx,tz=m:GetTileCoordsAtPoint(x,y,z);local list={}
for dx=-2,2 do for dz=-2,2 do
local cx,cy,cz=m:GetTileCenterPoint(tx+dx,tz+dz)
if cx and cz and (cx-x)^2+(cz-z)^2<=36 and m:GetTileAtPoint(cx,0,cz)==WORLD_TILES.FARMING_SOIL then
list[#list+1]={x=cx,z=cz,id=tostring(tx+dx)..','..tostring(tz+dz),d=(cx-x)^2+(cz-z)^2}
end
end end
table.sort(list,function(a,b)return a.d<b.d end);return list
end
local function harvestable(e)
 if not e or not e:IsValid() or not e:HasTag('farm_plant') or e:HasTag('farm_plant_killjoy') then return false end
 if e.GetResearchStage then local ok,st=pcall(e.GetResearchStage,e);if ok and type(st)=='number' and st>=1 and st<=8 then return st==5 or st==6 end end
 return e:HasTag('pickable') or e:HasTag('readyforharvest') or e:HasTag('harvestable')
end
local function chooseplots(anchor,n)
 local tx,tz=anchor:match('^(%-?%d+),(%-?%d+)$');tx,tz=tonumber(tx),tonumber(tz)
 if not tx or not tz then return nil end
 local sets={{{0,0}}}
 if n==2 then sets={{{0,0},{1,0}},{{0,0},{-1,0}},{{0,0},{0,1}},{{0,0},{0,-1}}}
 elseif n==4 then sets={};for _,dx in ipairs({1,-1}) do for _,dz in ipairs({1,-1}) do sets[#sets+1]={{0,0},{dx,0},{0,dz},{dx,dz}} end end end
 local map=TheWorld.Map;local x,y,z=p.Transform:GetWorldPosition();local best,score
 for _,offsets in ipairs(sets) do
  local list,d={},0
  for _,o in ipairs(offsets) do
   local ix,iz=tx+o[1],tz+o[2];local cx,cy,cz=map:GetTileCenterPoint(ix,iz)
   if not cx or not cz or map:GetTileAtPoint(cx,0,cz)~=WORLD_TILES.FARMING_SOIL then break end
   list[#list+1]={id=ix..','..iz,x=cx,z=cz};d=d+(x-cx)^2+(z-cz)^2
  end
  if #list==n and (not score or d<score) then best,score=list,d end
 end
 return best
end
-- Nursery fallback: use actual existing mounds, one crop family per tile.
-- Never plant a random seed among known crops or alter a planted tile.
local function smartplots(anchor,scope)
 local list=chooseplots(anchor,scope)
 if list then return list end
 -- If there is no square, keep up to the requested number of connected tiles.
 local base=chooseplots(anchor,1);if not base then return nil end
 local map=TheWorld.Map;local seen={[base[1].id]=true};local x,y,z=p.Transform:GetWorldPosition()
 while #base<scope do
  local best,dist
  for _,q in ipairs(base) do
   local ix,iz=map:GetTileCoordsAtPoint(q.x,0,q.z)
   for _,o in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do
    local a,b=ix+o[1],iz+o[2];local id=a..','..b
    if not seen[id] then local cx,cy,cz=map:GetTileCenterPoint(a,b)
     if cx and cz and map:GetTileAtPoint(cx,0,cz)==WORLD_TILES.FARMING_SOIL then
      local d=(cx-x)^2+(cz-z)^2;if not dist or d<dist or d==dist and id<best.id then best,dist={id=id,x=cx,z=cz},d end
     end
    end
   end
  end
  if not best then break end;seen[best.id]=true;base[#base+1]=best
 end
 return base
end
local function nurseryplan(anchor,scope,rareonly,preferrare,locked,kind,snapshot)
local tiles=locked or smartplots(anchor,scope);if not tiles then return nil,'Prepare clean plots' end
 local season=TheWorld.state.season;local st={};for n,c in pairs(snapshot or stock()) do st[n]=c end;local map=TheWorld.Map
 local choices={};local safeCount=0;local heldCount=0
 for n,c in pairs(st) do
  if kind~='discover' and n~='seeds' and c>0 then
   heldCount=heldCount+c
   if seasonfit(n,season) then
    safeCount=safeCount+c
    if not rareonly or c<4 then choices[#choices+1]=n end
   end
  end
 end
 local function sortchoices()
  table.sort(choices,function(a,b)
   local x,y=st[a] or 0,st[b] or 0
   if preferrare and (x<4)~=(y<4) then return x<4 end
   if preferrare and x~=y and x<4 and y<4 then return x<y end
   if kind=='warly' and (weights[a] or 0)~=(weights[b] or 0) then return (weights[a] or 0)>(weights[b] or 0) end
   if x~=y then return x>y end
   return a<b
  end)
 end
 sortchoices()
 local jobs,expected,required,ids,desc={}, {}, {}, {}, {}
 local occupied=0;local maxplants=math.min(9,TUNING.FARM_PLANT_OVERCROWDING_MAX_PLANTS or TUNING.FARM_PANT_OVERCROWDING_MAX_PLANTS or 10)
 for _,tile in ipairs(tiles) do
  local holes,plants={},{};local blocked=false;local only=nil
  for _,e in ipairs(TheSim:FindEntities(tile.x,0,tile.z,3.1,nil,{'INLIMBO'},{'soil','farm_plant','farm_plant_killjoy'})) do
   if e:IsValid() then
    local x,y,z=e.Transform:GetWorldPosition();local ix,iz=map:GetTileCoordsAtPoint(x,y,z)
    if ix..','..iz==tile.id then
     if e:HasTag('farm_plant_killjoy') then blocked=true
     elseif e:HasTag('farm_plant') then
      local n=cropof(e)
      if not n or (only and only~=n) then blocked=true
      else only=n;plants[#plants+1]={crop=n,x=x,z=z} end
     elseif e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK') then
      -- Leave the centre available for a future 4+4 scheme.
      holes[#holes+1]={e=e,id=e.GUID,x=x,z=z}
     end
    end
   end
  end
  if #plants>0 or blocked then occupied=occupied+1 end
  if not blocked and #holes>0 and #plants<maxplants then
   local n=nil
   if only then
    if kind~='discover' and seasonfit(only,season) and (st[only] or 0)>0 and (not rareonly or st[only]<4) and #plants<9 then n=only end
   else
    sortchoices()
    for _,v in ipairs(choices) do if (st[v] or 0)>0 then n=v;break end end
if not n and kind=='discover' and (st.seeds or 0)>0 then n='seeds' end
   end
   if n then
    local function distance(h)
     local d=(h.x-tile.x)^2+(h.z-tile.z)^2
     if #plants>0 then d=math.huge;for _,a in ipairs(plants) do d=math.min(d,(a.x-h.x)^2+(a.z-h.z)^2) end end
     return d
    end
    table.sort(holes,function(a,b) local x,y=distance(a),distance(b);if x~=y then return x<y end;if a.x~=b.x then return a.x<b.x end;return a.z<b.z end)
    local limit=math.min(#holes,maxplants-#plants,st[n] or 0)
    if n=='seeds' then limit=math.min(limit,4) end
    if limit>0 then
     ids[tile.id]=true
     for _,v in ipairs(plants) do expected[#expected+1]=v end
     for j=1,limit do
      local h=holes[j];h.crop=n;h.tile=tile.id;jobs[#jobs+1]=h;expected[#expected+1]=h
     end
     st[n]=st[n]-limit;required[n]=(required[n] or 0)+limit
     desc[#desc+1]=name(n)..' x'..limit
    end
   end
  end
 end
 if #jobs==0 then
  if rareonly then return nil,'No rare nursery' end
  if safeCount==0 and heldCount>0 and (st.seeds or 0)==0 then return nil,'Save off-season seeds' end
  if kind=='discover' and (st.seeds or 0)==0 then return nil,'No seeds' end
   if kind~='discover' and safeCount==0 then return nil,'No seeds' end
  return nil,occupied>0 and 'Wait for crops or prepare clean plots' or 'Prepare clean plots'
 end
 local count=0;for _ in pairs(ids) do count=count+1 end
 return {jobs=jobs,done={},season=season,description=table.concat(desc,' + '),totaldescription=table.concat(desc,' + '),perTile=0,required=required,unused=0,tile=anchor,tiles=ids,scope=count,score=0,shape='Семенной участок',expected=expected,nursery=true}
end
-- Fill actual mounds with ordinary seeds or one explicitly selected crop.
-- Never mix ordinary seeds into an established known crop tile.
local function simpleplan(anchor,scope,locked,crop,snapshot)
 local tiles=locked or smartplots(anchor,scope)
 if not tiles then return nil,'Prepare clean plots' end
 local random=crop=='seeds'
 local st=snapshot or stock();local left=st[crop] or 0
 if left<=0 then return nil,'No seeds' end
 local season=TheWorld.state.season
 if not random and not defs[crop] then return nil,'No seeds' end
 local offseason=not random and not seasonfit(crop,season)
 local map=TheWorld.Map
 local jobs,expected,ids={}, {}, {}
 local cap=math.min(9,TUNING.FARM_PANT_OVERCROWDING_MAX_PLANTS or 10)
 local prepared={}
 for _,tile in ipairs(tiles) do
  local holes,plants={},{};local blocked=false
  for _,e in ipairs(TheSim:FindEntities(tile.x,0,tile.z,3.1,nil,{'INLIMBO'},{'soil','farm_plant','farm_plant_killjoy'})) do
   if e:IsValid() then
    local x,y,z=e.Transform:GetWorldPosition()
    local ix,iz=map:GetTileCoordsAtPoint(x,y,z)
    if ix..','..iz==tile.id then
     if e:HasTag('farm_plant_killjoy') then blocked=true
     elseif e:HasTag('farm_plant') then
      local n=cropof(e) or (e.prefab=='farm_plant_randomseed' and 'seeds' or nil)
      if n~=crop then blocked=true else plants[#plants+1]={crop=crop,x=x,z=z} end
     elseif e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK') then
      holes[#holes+1]={e=e,id=e.GUID,x=x,z=z,crop=crop,tile=tile.id}
     end
    end
   end
  end
  if not blocked and #plants<cap and #holes>0 then prepared[#prepared+1]={tile=tile,holes=holes,plants=plants} end
 end
 table.sort(prepared,function(a,b)
  if #a.plants~=#b.plants then return #a.plants>#b.plants end
  if #a.holes~=#b.holes then return #a.holes>#b.holes end
  return a.tile.id<b.tile.id
 end)
 for _,q in ipairs(prepared) do
  if left<=0 then break end
  local n=math.min(#q.holes,cap-#q.plants,left)
  local function dist(h)
   if #q.plants==0 then return (h.x-q.tile.x)^2+(h.z-q.tile.z)^2 end
   local d=math.huge
   for _,v in ipairs(q.plants) do d=math.min(d,(h.x-v.x)^2+(h.z-v.z)^2) end
   return d
  end
  table.sort(q.holes,function(a,b) local da,db=dist(a),dist(b);if da~=db then return da<db end;return a.id<b.id end)
  if n>0 then
   ids[q.tile.id]=true
   for _,v in ipairs(q.plants) do expected[#expected+1]=v end
   for j=1,n do local h=q.holes[j];jobs[#jobs+1]=h;expected[#expected+1]=h end
   left=left-n
  end
 end
 if #jobs==0 then return nil,'Wait for crops or prepare clean plots' end
 local count=0;for _ in pairs(ids) do count=count+1 end
 local title=(random and 'Обычные семена' or name(crop))..' ×'..#jobs
 return {jobs=jobs,done={},season=season,description=title,totaldescription=title,perTile=0,required={[crop]=#jobs},unused=0,tile=anchor,tiles=ids,scope=count,score=0,shape=random and 'Новые культуры' or 'Один вид',expected=expected,nursery=true,discovery=random,offseason=offseason}
end
-- R58: bounded whole-field optimization. No action is executed during search.
local function adaptiveplan(anchor,scope,locked,kind,snapshot)
 local map,season=TheWorld.Map,TheWorld.state.season
 local work=0
 local function pulse(n) work=work+n;if work>=1800 then work=0;coroutine.yield() end end
 local names,stocknow={},{}
 for n,c in pairs(snapshot) do if n~='seeds' and defs[n] and c>0 and seasonfit(n,season) then names[#names+1]=n;stocknow[n]=c end end
 table.sort(names)
 -- Retain complementary stock for the next harvest when one partner is scarce.
 local future={};local function balanced(a,b,c)
  local x,y=vec(a),vec(b);local z=c and vec(c) or {0,0,0}
  for i=1,3 do if math.abs(x[i]+y[i]+z[i])>.001 then return false end end;return true
 end
 for _,rare in ipairs(names) do if stocknow[rare]<=3 then
  for i,a in ipairs(names) do if a~=rare and stocknow[a]>=8 then
   if balanced(rare,a) then future[a]=math.max(future[a] or 0,math.min(stocknow[a]-4,#locked*4)) end
   for j=i+1,#names do local b=names[j];if b~=rare and stocknow[b]>=8 and balanced(rare,a,b) then
    future[a]=math.max(future[a] or 0,math.min(stocknow[a]-3,#locked*3));future[b]=math.max(future[b] or 0,math.min(stocknow[b]-3,#locked*3))
   end end
  end end
 end end
 local rows,existing,seen={}, {}, {}
 local family=TUNING.FARM_PLANT_SAME_FAMILY_MIN or 4
 local maxplants=math.min(9,TUNING.FARM_PLANT_OVERCROWDING_MAX_PLANTS or TUNING.FARM_PANT_OVERCROWDING_MAX_PLANTS or 10)
 local function readPlant(e)
  local n=cropof(e);if not n or e:HasTag('farm_plant_killjoy') then return nil end
  local x,y,z=e.Transform:GetWorldPosition();return {crop=n,x=x,z=z,mature=harvestable(e)}
 end
 for _,tile in ipairs(locked) do
  local q={id=tile.id,x=tile.x,z=tile.z,holes={},plants={},counts={},blocked=false}
  q.nutrients,q.exact=soilnutrients(tile.x,tile.z)
  if map:GetTileAtPoint(tile.x,0,tile.z)~=WORLD_TILES.FARMING_SOIL then q.blocked=true end
  for _,e in ipairs(TheSim:FindEntities(tile.x,0,tile.z,3.1,nil,{'INLIMBO'},{'soil','farm_plant','farm_plant_killjoy'})) do
   if e:IsValid() then
    local x,y,z=e.Transform:GetWorldPosition();local ix,iz=map:GetTileCoordsAtPoint(x,y,z)
    if ix..','..iz==q.id then
     if e:HasTag('farm_plant_killjoy') then q.blocked=true
     elseif e:HasTag('farm_plant') then
      local a=readPlant(e)
      if not a then q.blocked=true else q.plants[#q.plants+1]=a;q.counts[a.crop]=(q.counts[a.crop] or 0)+1 end
     elseif e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK') then
      q.holes[#q.holes+1]={e=e,id=e.GUID,x=x,z=z,tile=q.id}
     end
    end
   end
  end
  q.cap=math.max(0,math.min(#q.holes,maxplants-#q.plants))
  table.sort(q.holes,function(a,b) return a.id<b.id end)
  for _,e in ipairs(TheSim:FindEntities(tile.x,0,tile.z,7,nil,{'INLIMBO','farm_plant_killjoy'},{'farm_plant'})) do
   if e:IsValid() and not seen[e.GUID] then seen[e.GUID]=true;local a=readPlant(e);if a then existing[#existing+1]=a end end
  end
  rows[#rows+1]=q
 end
 local function familyMiss(a,others)
  local d=defs[a.crop];if not d then return 0 end
  local limit=d.family_min_count or family;local r=d.family_check_dist or TUNING.FARM_PLANT_SAME_FAMILY_RADIUS or 4
  local n=0;for _,b in ipairs(others) do if a.crop==b.crop and (a.x-b.x)^2+(a.z-b.z)^2<=r*r+.0001 then n=n+1 end end
  return math.max(0,limit-n)
 end
 local function lslots(q)
  local slots={};local spacing=math.max(1.25,TUNING.FARM_TILL_SPACING or 1.25)+.025
  local function put(h)
   local x=math.floor((h.x-q.x)/spacing+.5);local z=math.floor((h.z-q.z)/spacing+.5)
   if math.abs(x)>1 or math.abs(z)>1 or (h.x-q.x-x*spacing)^2+(h.z-q.z-z*spacing)^2>.60^2 then return false end
   local i=(z+1)*3+x+2;if slots[i] then return false end;slots[i]=h;return true
  end
  for _,a in ipairs(q.plants) do if not put(a) then return nil end end
  for _,a in ipairs(q.holes) do if not put(a) then return nil end end
  if slots[5] and slots[5].crop then return nil end
  for i=1,9 do if i~=5 and not slots[i] then return nil end end
  return slots
 end
 local function job(h,n) return {e=h.e,id=h.id,x=h.x,z=h.z,tile=h.tile,crop=n} end
 local function layout(q,c,variant)
  if c.total==0 then return {} end
  if c.pair then
   local slots=q.slots;if not slots then return nil end
   local pat='AAAA.BBBB';local jobs={};local counts={};local v=variant%8
   for i=1,9 do if i~=5 then
    local x,z=(i-1)%3-1,math.floor((i-1)/3)-1
    if v>=4 then x=-x end;for k=1,v%4 do x,z=-z,x end
    local j=(z+1)*3+x+2;local n=c.pair[pat:sub(j,j)=='A' and 1 or 2];local h=slots[i]
    if h.crop then if h.crop~=n then return nil end else jobs[#jobs+1]=job(h,n);counts[n]=(counts[n] or 0)+1 end
   end end
   for n,num in pairs(c.add) do if (counts[n] or 0)~=num then return nil end end
   return jobs
  end
  local groups,holes={},{}
  for n,v in pairs(c.add) do if v>0 then groups[#groups+1]={n=n,c=v} end end
  table.sort(groups,function(a,b) return a.n<b.n end)
  for _,h in ipairs(q.holes) do holes[#holes+1]=h end
  local v=variant%8
  local function key(h)
   local x,z=h.x-q.x,h.z-q.z
   if v>=4 then x=-x end;for k=1,v%4 do x,z=-z,x end
   return math.floor(z*100+.5),math.floor(x*100+.5)
  end
  table.sort(holes,function(a,b) local ax,az=key(a);local bx,bz=key(b);if ax~=bx then return ax<bx end;if az~=bz then return az<bz end;return a.id<b.id end)
  local jobs={};local offset=math.floor(variant/8)%#groups
  for i=1,#groups do
   local g=groups[(i+offset-1)%#groups+1]
   for j=1,g.c do
    local best=1;local dist
    if q.counts[g.n] then
     for k,h in ipairs(holes) do for _,a in ipairs(q.plants) do if a.crop==g.n then
      local d=(a.x-h.x)^2+(a.z-h.z)^2;if not dist or d<dist then dist=d;best=k end
     end end end
    end
    local h=table.remove(holes,best);if not h then return nil end;jobs[#jobs+1]=job(h,g.n)
   end
  end
  return jobs
 end
 local function candidates(q)
  local zero={total=0,add={},score=0,net={0,0,0},risk=0,key='-'}
  if q.blocked or q.cap<=0 then return {zero} end
  q.slots=lslots(q)
  -- Never add a ninth crop to an established balanced 4+4 plot.
  if #q.plants==8 and q.slots then
   local a,b;local valid=true;for n,v in pairs(q.counts) do if v~=4 then valid=false end;if not a then a=n elseif not b then b=n else valid=false end end
   if valid and a and b and balanced(a,b) then return {zero} end
  end
  local top,bucket,subset,add={},{},{},{};local nodes=0
  local function better(a,b) if a.score~=b.score then return a.score>b.score end;return a.key<b.key end
  local function record(total)
   local counts,used,keys={},{},{};local rare,utility=0,0
   for n,v in pairs(q.counts) do counts[n]=v end
   for n,v in pairs(add) do if v>0 then
    counts[n]=(counts[n] or 0)+v;used[n]=v;keys[#keys+1]=n..':'..v
    local held=stocknow[n] or 0
    rare=rare+v*(held<=3 and 100 or held<=7 and 27 or held<=12 and 8 or 0)
    utility=utility+v*(kind=='warly' and (weights[n] or 5)*.8 or 4)
   end end
   table.sort(keys)
   local net,demand={0,0,0},{0,0,0};local types=0;local pairnames={}
   for n,v in pairs(counts) do
    local z=vec(n);local d=defs[n];types=types+1
    local growing=v;for _,p0 in ipairs(q.plants) do if p0.crop==n and p0.mature then growing=growing-1 end end
    for j=1,3 do net[j]=net[j]+growing*z[j];demand[j]=demand[j]+growing*(d.nutrient_consumption[j] or 0) end
    if v==4 then pairnames[#pairnames+1]=n end
   end
   local pair
   if types==2 and #pairnames==2 and q.slots then table.sort(pairnames);pair=pairnames end
   local imbalance,risk,peak=0,0,0
   for j=1,3 do
    imbalance=imbalance+math.max(0,-net[j]);peak=math.max(peak,-net[j])
    if q.nutrients then risk=risk+math.max(0,demand[j]-q.nutrients[j]) end
   end
   local balanced=imbalance<.001
   local score=total*28+rare+utility+math.min(types-1,3)*8+(balanced and 120*math.min(total,9)/9 or 0)-imbalance*2.7-peak*.45-risk*(balanced and 1.35 or q.exact and 3.5 or 2.2)
   if balanced then
    for n,v in pairs(used) do if (stocknow[n] or 0)<=3 and v==stocknow[n] then score=score+20 end end
   end
   local c={total=total,add=used,score=score,net=net,risk=risk,balanced=balanced,pair=pair,key=table.concat(keys,',')}
   if pair then local ok=false;for v=0,7 do if layout(q,c,v) then ok=true;break end end;if not ok then return end end
   top[#top+1]=c
   local species={};for n in pairs(used) do species[#species+1]=n end;table.sort(species);local sk=table.concat(species,',')
   if not subset[sk] or better(c,subset[sk]) then subset[sk]=c end
   for n,v in pairs(used) do local k=n..':'..v;local b=bucket[k];if not b or better(c,b) then bucket[k]=c end end
   if #top>192 then table.sort(top,better);for i=#top,97,-1 do top[i]=nil end end
  end
  local function enumerate(start,left,types,total)
   nodes=nodes+1;pulse(1)
   if nodes>18000 then return end
   if total>0 then record(total) end
   if left<=0 or types>=3 or nodes>=18000 then return end
   for i=start,#names do
    if nodes>=18000 then break end
    local n=names[i]
    for v=1,math.min(left,stocknow[n]) do add[n]=v;enumerate(i+1,left-v,types+1,total+v) end
    add[n]=nil
   end
  end
  enumerate(1,q.cap,0,0)
  table.sort(top,better)
  local out,keys={zero},{}
  local function keep(c) if c and not keys[c.key] then keys[c.key]=true;out[#out+1]=c end end
  for i=1,math.min(88,#top) do keep(top[i]) end
  local extra={};for _,c in pairs(bucket) do extra[#extra+1]=c end;table.sort(extra,better)
  for _,c in ipairs(extra) do if #out>=164 then break end;keep(c) end
  local sets={};for _,c in pairs(subset) do sets[#sets+1]=c end;table.sort(sets,better)
  for _,c in ipairs(sets) do keep(c) end
  if #q.plants==0 then
   for n=1,math.min(q.cap,snapshot.seeds or 0) do out[#out+1]={total=n,add={seeds=n},score=n*12,net={0,0,0},risk=0,random=true,key='seeds:'..n} end
  end
  return out
 end
 for _,q in ipairs(rows) do q.candidates=candidates(q) end
 local rareNames={};for _,n in ipairs(names) do if stocknow[n]<=3 then rareNames[#rareNames+1]=n end end
 local function rareKey(st) local k={};for _,n in ipairs(rareNames) do k[#k+1]=tostring(st.used[n] or 0) end;return table.concat(k,',') end
 local beam={{used={},picks={},score=0,key=''}}
 for _,q in ipairs(rows) do
  local nextbeam,rareStates={},{}
  local function order(a,b) if a.score~=b.score then return a.score>b.score end;return a.key<b.key end
  for _,st in ipairs(beam) do
   for _,c in ipairs(q.candidates) do
    local ok=true;for n,v in pairs(c.add) do
     local cap=math.max(0,(snapshot[n] or 0)-(future[n] or 0))
     if (st.used[n] or 0)+v>cap then ok=false;break end
    end
    if ok then
     local used,picks={},{};local bonus=0
     for n,v in pairs(st.used) do used[n]=v end;for i,v in ipairs(st.picks) do picks[i]=v end
     for n,v in pairs(c.add) do
      local old=used[n] or 0;used[n]=old+v
      if old==0 and n~='seeds' then bonus=bonus+18 end
      if n~='seeds' then
       bonus=bonus-1.6*(math.max(0,used[n]-12)-math.max(0,old-12))
       -- Partner reserves are already enforced in the feasibility check.
      end
     end
     picks[#picks+1]=c;local state={used=used,picks=picks,score=st.score+c.score+bonus,key=st.key..'|'..c.key}
     nextbeam[#nextbeam+1]=state
     if #rareNames>0 then local rk=rareKey(state);local old=rareStates[rk];if not old or order(state,old) then rareStates[rk]=state end end
    end
    pulse(1)
   end
   if #nextbeam>384 then table.sort(nextbeam,order);for i=#nextbeam,65,-1 do nextbeam[i]=nil end end
  end
  table.sort(nextbeam,order);beam={};local groups={}
  for _,st in ipairs(nextbeam) do
   local k={};for n,v in pairs(st.used) do k[#k+1]=n..':'..v end;table.sort(k);k=table.concat(k,',')
   if (groups[k] or 0)<3 then groups[k]=(groups[k] or 0)+1;beam[#beam+1]=st;if #beam>=48 then break end end
  end
  local masks={};for _,st in ipairs(beam) do masks[rareKey(st)]=true end
  local alternatives={};for _,st in pairs(rareStates) do alternatives[#alternatives+1]=st end;table.sort(alternatives,order)
  for _,st in ipairs(alternatives) do local rk=rareKey(st);if not masks[rk] then masks[rk]=true;beam[#beam+1]=st end;if #beam>=64 then break end end
  table.sort(beam,order)
 end
 local baseFamily={};for i,a in ipairs(existing) do baseFamily[i]=familyMiss(a,existing) end
 local function evaluate(st)
  local selected={}
  for i,q in ipairs(rows) do
   local c=st.picks[i];local best
   for v=0,23 do local jobs=layout(q,c,v);if jobs then best=jobs;break end end
   if not best then return nil end;selected[i]=best
  end
  local function missing()
   local all={};for _,a in ipairs(existing) do all[#all+1]=a end
   for _,jobs in ipairs(selected) do for _,a in ipairs(jobs) do all[#all+1]=a end end
   local miss,short,gain=0,0,0
   for i,a in ipairs(existing) do if baseFamily[i]>0 then
    local d=defs[a.crop];local r=d.family_check_dist or TUNING.FARM_PLANT_SAME_FAMILY_RADIUS or 4;local added=0
    for _,jobs in ipairs(selected) do for _,j in ipairs(jobs) do if j.crop==a.crop and (j.x-a.x)^2+(j.z-a.z)^2<=r*r+.0001 then added=added+1 end end end
    gain=gain+math.min(baseFamily[i],added)
   end end
   for _,jobs in ipairs(selected) do for _,a in ipairs(jobs) do
    if a.crop~='seeds' then local m=familyMiss(a,all);if m>0 then short=short+1;miss=miss+m end end
   end end
   return short,miss,gain
  end
  for pass=1,2 do
   for i,q in ipairs(rows) do
    local c=st.picks[i]
    if c.total>0 and not c.random then
     local best=selected[i];local short,miss,gain=missing();local value=short*12+miss*4-gain*6
     for v=0,(c.pair and 7 or 23) do
      if value==0 and #existing==0 then break end
      local jobs=layout(q,c,v)
      if jobs then selected[i]=jobs;local a,b,g=missing();local cost=a*12+b*4-g*6;if cost<value then value=cost;best=jobs end end
      pulse(35)
     end
     selected[i]=best
    end
   end
  end
  local short,miss,gain=missing()
  return selected,st.score-short*15-miss*5+gain*8,short
 end
 local winner,bestscore,bestjobs,bestshort
 local checked,distinct=0,{}
 for _,st in ipairs(beam) do
  local k={};for n,v in pairs(st.used) do k[#k+1]=n..':'..v end;table.sort(k);k=table.concat(k,',')
  if k~='' and (distinct[k] or 0)<2 then
   distinct[k]=(distinct[k] or 0)+1;checked=checked+1
   local jobs,score,short=evaluate(st)
   if jobs and (not bestscore or score>bestscore) then winner,bestscore,bestjobs,bestshort=st,score,jobs,short end
   if checked>=10 then break end
  end
 end
 if not winner then
  if #names==0 and (snapshot.seeds or 0)==0 then
   local any=false;for n,v in pairs(snapshot) do if n~='seeds' and defs[n] and v>0 then any=true;break end end
   return nil,any and 'Save off-season seeds' or 'No seeds'
  end
  return nil,'Prepare clean plots'
 end
 if bestscore<=0 then return nil,'Poor soil or family conditions' end
 local out={jobs={},expected={},done={},tiles={},required={},season=season,scope=0,score=bestscore,shape='Адаптивная схема',risk=0,balancedTiles=0,partialTiles=0,rareCount=0,familyRisk=bestshort,net={0,0,0},future=future}
 for i,q in ipairs(rows) do
  local c=winner.picks[i];local jobs=bestjobs[i]
  if #jobs>0 then
   out.tiles[q.id]=true;out.scope=out.scope+1;out.risk=out.risk+c.risk
   if c.random then out.discovery=true elseif c.balanced then out.balancedTiles=out.balancedTiles+1 else out.partialTiles=out.partialTiles+1;out.nursery=true end
   for j=1,3 do out.net[j]=out.net[j]+c.net[j] end
   for _,a in ipairs(q.plants) do out.expected[#out.expected+1]=a end
   for _,a in ipairs(jobs) do
    out.jobs[#out.jobs+1]=a;out.expected[#out.expected+1]=a;out.required[a.crop]=(out.required[a.crop] or 0)+1
    if a.crop~='seeds' and (snapshot[a.crop] or 0)<=3 then out.rareCount=out.rareCount+1 end
   end
  end
 end
 if #out.jobs==0 then return nil,'No seeds' end
 local labels={};for n,v in pairs(out.required) do labels[#labels+1]=name(n)..' ×'..v end;table.sort(labels)
 out.description=table.concat(labels,' + ');out.totaldescription=out.description
 return out
end

local function chooseBatch(anchor,scope,kind,locked,snapshot)
 if not locked or #locked==0 then return nil,'Prepare clean plots' end
 if kind=='discover' then return simpleplan(anchor,scope,locked,'seeds',snapshot) end
 if kind=='single' then local crop=manualprefab and manualprefab:match('^(.-)_seeds$');if not crop then return nil,'No seeds' end;return simpleplan(anchor,scope,locked,crop,snapshot) end
 return adaptiveplan(anchor,scope,locked,kind,snapshot)
end
-- Build one full field plan with a shared virtual seed budget.
local function smartplan(anchor,scope,kind,locked)
 local remaining={};for _,q in ipairs(locked or smartplots(anchor,scope) or {}) do if not G.used[q.id] then remaining[#remaining+1]=q end end
 local budget=stock()
 local out={jobs={},done={},expected={},tiles={},selected={},required={},season=TheWorld.state.season,scope=0,score=0,shape='Схема участка',risk=0,groups={}}
 for _,q in ipairs(remaining) do out.selected[q.id]=true end
 local why
 for step=1,4 do
  if #remaining==0 then break end
  local pl,reason=chooseBatch(anchor,scope,kind,remaining,budget)
  why=reason or why
  if not pl or #pl.jobs==0 then break end
  local qty,seenJobs={},{}
  for _,j in ipairs(pl.jobs) do
   if not j.id or seenJobs[j.id] or not pl.tiles[j.tile] or not out.selected[j.tile] then return nil,'Invalid planting plan' end
   seenJobs[j.id]=true;qty[j.crop]=(qty[j.crop] or 0)+1
  end
  for n,c in pairs(qty) do if c>(budget[n] or 0) then return nil,'No seeds' end end
  for n,c in pairs(qty) do budget[n]=budget[n]-c;out.required[n]=(out.required[n] or 0)+c end
  for _,j in ipairs(pl.jobs) do out.jobs[#out.jobs+1]=j end
  for _,j in ipairs(pl.expected) do out.expected[#out.expected+1]=j end
  local count=0;local keep={}
  for _,q in ipairs(remaining) do
   if pl.tiles[q.id] then out.tiles[q.id]=true;count=count+1 else keep[#keep+1]=q end
  end
  if count==0 then return nil,'Prepare clean plots' end
  out.scope=out.scope+count;out.risk=out.risk+(pl.risk or 0);out.score=out.score+(pl.score or 0)
  out.nursery=out.nursery or pl.nursery;out.discovery=out.discovery or pl.discovery;out.offseason=out.offseason or pl.offseason
  out.groups[#out.groups+1]=pl
  if pl.balancedTiles then out.balancedTiles=pl.balancedTiles;out.partialTiles=pl.partialTiles;out.rareCount=pl.rareCount;out.familyRisk=pl.familyRisk;out.future=pl.future end
  remaining=keep
  if kind=='smart' or kind=='warly' then break end
 end
 if #out.jobs==0 then return nil,why or 'Prepare clean plots' end
 local lines={};for n,c in pairs(out.required) do lines[#lines+1]=name(n)..' ×'..c end;table.sort(lines)
 out.description=table.concat(lines,' + ');out.totaldescription=out.description
 out.warnings={};local seen={};local radius=TUNING.FARM_PLANT_KILLJOY_RADIUS or 6
 for _,j in ipairs(out.jobs) do
  for _,e in ipairs(TheSim:FindEntities(j.x,0,j.z,radius,{'farm_plant_killjoy'},{'INLIMBO'})) do if e:IsValid() and not seen[e.GUID] then seen[e.GUID]=true end end
 end
 local weeds=0;for _ in pairs(seen) do weeds=weeds+1 end;out.warnings.killjoys=weeds
 out.warnings.unknownsoil=0
 for id in pairs(out.tiles) do local a,b=id:match('^(%-?%d+),(%-?%d+)$');local cx,cy,cz=TheWorld.Map:GetTileCenterPoint(tonumber(a),tonumber(b));if not cx or not cz or not soilnutrients(cx,cz) then out.warnings.unknownsoil=out.warnings.unknownsoil+1 end end
 return out
end
-- Recheck the real grid after a coroutine yield or a completed planting.
-- Only accept plants matching the original plan; never fill a reserved centre.
local function validateplan(pl)
 local map=TheWorld.Map
 local actual={}
 for id in pairs(pl.tiles) do
  local ix,iz=id:match('^(%-?%d+),(%-?%d+)$');ix,iz=tonumber(ix),tonumber(iz)
  local cx,cy,cz=map:GetTileCenterPoint(ix,iz)
  if not cx or not cz or map:GetTileAtPoint(cx,0,cz)~=WORLD_TILES.FARMING_SOIL then return false end
  for _,e in ipairs(TheSim:FindEntities(cx,0,cz,3.1,nil,{'INLIMBO'},{'farm_plant','farm_plant_killjoy'})) do
   if e:IsValid() then
    local x,y,z=e.Transform:GetWorldPosition();local tx,tz=map:GetTileCoordsAtPoint(x,y,z)
    if tx==ix and tz==iz then
     if e:HasTag('farm_plant_killjoy') and not pl.discovery then return false end
     actual[#actual+1]={x=x,z=z,crop=e:HasTag('farm_plant_killjoy') and 'randomweed' or cropof(e) or (e.prefab=='farm_plant_randomseed' and 'seeds' or nil)}
    end
   end
  end
 end
 local seen={};local matched={}
 for _,a in ipairs(actual) do
  local hit,best
  for i,q in ipairs(pl.expected) do
   local d=(q.x-a.x)^2+(q.z-a.z)^2
   if not seen[i] and (q.crop==a.crop or (q.crop=='seeds' and pl.discovery and a.crop~=nil)) and d<=.30^2 and (not best or d<best) then hit,best=i,d end
  end
  if not hit then return false end
  seen[hit]=true
 end
 for i,q in ipairs(pl.expected) do
  if q.id then
   if seen[i] then
    if not q.e:IsValid() or not q.e:HasTag('soil') or q.e:HasTag('NOBLOCK') then matched[q.id]=true
    else return false end
   elseif pl.done[q.id] or not q.e:IsValid() or not q.e:HasTag('soil') or q.e:HasTag('NOCLICK') or q.e:HasTag('NOBLOCK') then return false end
  elseif not seen[i] then return false end
 end
 for id in pairs(matched) do pl.done[id]=true end
 return true
end
local function confirmed(q)
if q.mode==1 then return not q.e:IsValid() or not q.e:HasTag('tendable_farmplant')
elseif q.mode==3 or q.mode==4 then
if q.e:IsValid() and q.e:HasTag('soil') and not q.e:HasTag('NOBLOCK') then return false end
for _,e in ipairs(TheSim:FindEntities(q.x,0,q.z,.30,nil,{'INLIMBO'},{'farm_plant','farm_plant_randomseed','farm_plant_killjoy'})) do
 if e:IsValid() and (q.crop=='seeds' and (e.prefab=='farm_plant_randomseed' or cropof(e) or e:HasTag('farm_plant_killjoy')) or e.prefab=='farm_plant_'..q.crop) then return true end
end
return false
end
end
local function allowed(id,now)
local a=attempts[id];return not a or now>=a.next
end
local function record(id,now)
local a=attempts[id] or {n=0};a.n=a.n+1;a.next=now+(a.n>=3 and 12 or 1.2*a.n);attempts[id]=a
end
-- Planting and tending are separate; no automatic watering, fertilizer, harvest or digging weeds.
-- Equipped hoe enables normal till actions on clean selected tiles only.
local function moundat(x,z)
 for _,e in ipairs(TheSim:FindEntities(x,0,z,.30,nil,{'INLIMBO','FX','DECOR','NOCLICK','NOBLOCK'},{'soil','farm_plant'})) do
  if e:IsValid() and (e:HasTag('soil') or e:HasTag('farm_plant')) then return true end
 end
 return false
end
local function smarttill(pc,inv,tiles,now)
 local held=inv:GetEquippedItem(EQUIPSLOTS.HANDS)
 if not held or not (held.prefab=='farm_hoe' or held.prefab=='golden_farm_hoe' or held:HasTag('farmtiller')) then tillpending=nil;return false end
 if tillpending then
  if moundat(tillpending.x,tillpending.z) then tilled[tillpending.id]=nil;tillpending=nil
  elseif now<tillpending.deadline then return true
  else tillpending=nil end
 end
 local st=stock();local useful=false;local kind=choices[choice][6]
 if kind=='discover' then useful=(st.seeds or 0)>0
 elseif kind=='single' then local n=manualprefab and manualprefab:match('^(.-)_seeds$');useful=n and (st[n] or 0)>0
 else useful=(st.seeds or 0)>0;for n,c in pairs(st) do if n~='seeds' and c>0 and seasonfit(n,TheWorld.state.season) then useful=true;break end end end
 if not useful then return false end
 local x,y,z=p.Transform:GetWorldPosition();local map=TheWorld.Map
 local best,dist
 local spacing=math.max(1.25,TUNING.FARM_TILL_SPACING or 1.25)+.025
 for _,tile in ipairs(tiles) do
  if map:GetTileAtPoint(tile.x,0,tile.z)==WORLD_TILES.FARMING_SOIL then
   local count,blocked=0,false
   for _,e in ipairs(TheSim:FindEntities(tile.x,0,tile.z,3.1,nil,{'INLIMBO'},{'soil','farm_plant','farm_plant_killjoy'})) do
    if e:IsValid() then
     local ex,ey,ez=e.Transform:GetWorldPosition();local ix,iz=map:GetTileCoordsAtPoint(ex,ey,ez)
     if ix..','..iz==tile.id then
      if e:HasTag('farm_plant_killjoy') then blocked=true
      elseif e:HasTag('farm_plant') then count=count+1
      elseif e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK') then count=count+1 end
     end
    end
   end
   if not blocked and count<9 then
    for j=-1,1 do for i=-1,1 do
     local px,pz=tile.x+i*spacing,tile.z+j*spacing
     local id=tile.id..':'..i..':'..j;local attempt=tilled[id] or {n=0,next=0}
     local d=(px-x)^2+(pz-z)^2
     if d<=36 and attempt.n<3 and now>=attempt.next and not moundat(px,pz) and #TheSim:FindEntities(px,0,pz,.70,nil,{'INLIMBO'},{'farm_plant','farm_plant_killjoy'})==0 and map:CanTillSoilAtPoint(px,0,pz) and (not dist or d<dist) then
      best,dist={x=px,z=pz,id=id},d
     end
    end end
   end
  end
 end
 if best then
  local attempt=tilled[best.id] or {n=0};attempt.n=attempt.n+1;attempt.next=now+3;tilled[best.id]=attempt
  if pointaction(pc,best.x,best.z,ACTIONS.TILL) then
   best.deadline=now+7;tillpending=best;Q.farmPendingUntil=best.deadline;t:SetString('Готовлю лунки 3×3');return true
  end
 end
 return false
end

-- Compact HUD guide. All placement coordinates come from the approved plan.
do
 local guideOK,guideErr=pcall(function()
 local seasonNames={autumn='Осень',winter='Зима',spring='Весна',summer='Лето'}
 local seasonShort={autumn='Ос',winter='Зи',spring='Ве',summer='Ле'}
 local seasons={'autumn','winter','spring','summer'}
 local palette={{.34,.66,.42},{.80,.48,.28},{.45,.58,.84},{.69,.47,.77},{.78,.70,.34},{.35,.72,.72},{.72,.42,.49},{.55,.62,.44},{.63,.57,.48}}
 local cropnames={}
 local common={carrot=true,corn=true,potato=true,tomato=true};local uncommon={pumpkin=true,eggplant=true,watermelon=true,asparagus=true}
 local function seedweight(n)
  local veg=rawget(_G,'VEGGIES');local v=veg and veg[n];if v and type(v.seed_weight)=='number' then return v.seed_weight end
  return common[n] and (TUNING.SEED_CHANCE_COMMON or 2.5) or uncommon[n] and (TUNING.SEED_CHANCE_UNCOMMON or 1) or (TUNING.SEED_CHANCE_RARE or .5)
 end
 local function seedchance(n,season)
  local total,own=0,0;local mul=TUNING.SEED_WEIGHT_SEASON_MOD or 2
  for _,c in ipairs(cropnames) do local w=seedweight(c)*(defs[c].good_seasons[season] and mul or 1);total=total+w;if c==n then own=w end end
  return total>0 and 100*(1-(TUNING.FARM_PLANT_RANDOMSEED_WEED_CHANCE or .2))*own/total or 0
 end
 for n,d in pairs(defs) do if n~='randomseed' and d.good_seasons and d.nutrient_consumption then cropnames[#cropnames+1]=n end end
 table.sort(cropnames,function(a,b) return name(a)<name(b) end)
 G.root=p.HUD:AddChild(W('FarmPlanGuide'));Q.farmoverlay=G.root
 G.root:SetHAnchor(ANCHOR_MIDDLE);G.root:SetVAnchor(ANCHOR_MIDDLE);G.root:SetPosition(0,0,0);G.root:SetScale(.84,.84,.84)
 if G.root.SetScaleMode and SCALEMODE_PROPORTIONAL then G.root:SetScaleMode(SCALEMODE_PROPORTIONAL) end
 if UI then UI.frame(G.root,416,330) else block(G.root,0,0,416,330,.055,.085,.081,.97);block(G.root,0,162,416,3,.43,.70,.49,.95) end
 local title=text(G.root,'Огород',-30,138,25);fittext(title,330,32,25,20)
 local function page(v) G.page=v;G.draw() end
 touch(G.root,'План',-153,101,88,39,function() page(1) end)
 touch(G.root,'Культуры',-48,101,112,39,function() page(2) end)
 touch(G.root,'Гайд',52,101,82,39,function() page(3) end)
 touch(G.root,'Почва',151,101,100,39,function() page(4) end)
 touch(G.root,'×',183,139,36,37,function() G.closeGuide() end)
 local footer=block(G.root,0,-186,416,44,.129,.106,.078,1)
 local confirmbtn=touch(G.root,'Сажать',-110,-187,176,40,function() if mode==4 and plan and not G.approved then startstop() end end)
 local cancelbtn=touch(G.root,'Отмена',90,-187,160,40,function() if mode>0 then G.cancel() else G.closeGuide() end end)
 G.content=G.root:AddChild(W('FarmPlanContent'))
 local function line(s,x,y,width,sz)
  local q=text(G.content,s,x,y,sz or 23);fittext(q,width or 390,30,sz or 23,18);return q
 end
 local function cell(x,y,n,lookup,size,done)
  local idx=lookup[n];local c=idx and palette[(idx-1)%#palette+1] or {.16,.23,.22}
  local bg=block(G.content,x,y,size-2,size-2,c[1],c[2],c[3],done and .45 or .9)
  if idx then
   local q=text(G.content,string.char(64+idx),x,y,22);q:SetSize(math.min(22,size*.82));q:SetColour(1,1,1,1)
  end
  return {bg=bg,colour=c}
 end
 local function vectorText(n)
  local v=vec(n);local ss={}
  for i=1,3 do ss[i]=(v[i]>0 and '+' or '')..tostring(v[i]) end
  return table.concat(ss,' / ')
 end
 local function iszero(a,b,c,na,nb,nc)
  local x,y=vec(a),vec(b);local z=c and vec(c) or {0,0,0}
  for i=1,3 do if math.abs(x[i]*na+y[i]*nb+z[i]*(nc or 0))>.001 then return false end end
  return true
 end
 local function recipesFor(n,season)
  local result={};local d=defs[n]
  if not d or not d.good_seasons[season] then return result end
  local avail={};for _,c in ipairs(cropnames) do if defs[c].good_seasons[season] then avail[#avail+1]=c end end
  for _,b in ipairs(avail) do
   if b~=n then
    for a=2,7 do for c=2,9-a do
     if iszero(n,b,nil,a,c,0) then
      local pat=a==4 and c==4 and 'AAAA.BBBB' or string.rep('A',a)..string.rep('B',c)
      result[#result+1]={names={n,b},counts={a,c},pattern=pat}
     end
    end end
   end
  end
  for i,b in ipairs(avail) do
   if b~=n then
    for j=i+1,#avail do
     local c=avail[j]
     if c~=n then
      for a=2,5 do for k=2,7-a do for v=2,9-a-k do
       if iszero(n,b,c,a,k,v) then
        local pat=string.rep('A',a)..string.rep('B',k)..string.rep('C',v)
        result[#result+1]={names={n,b,c},counts={a,k,v},pattern=pat}
       end
      end end end
     end
    end
   end
  end
  local st=stock()
  table.sort(result,function(a,b)
   local function score(q) local v=0;for i,k in ipairs(q.names) do v=v+math.min(st[k] or 0,q.counts[i]) end;return v end
   local x,y=score(a),score(b);if x~=y then return x>y end
   local ac,bc=0,0;for _,v in ipairs(a.counts) do ac=ac+v end;for _,v in ipairs(b.counts) do bc=bc+v end;if ac~=bc then return ac>bc end
   return table.concat(a.names,',')..table.concat(a.counts,',')<table.concat(b.names,',')..table.concat(b.counts,',')
  end)
  return result
 end
 local function sample(q)
  local lookup={};for i,n in ipairs(q.names) do lookup[n]=i end
  for i=1,9 do local letter=q.pattern:sub(i,i);local idx=letter:byte() and letter:byte()-64 or 0;cell(-126+((i-1)%3)*36,48-math.floor((i-1)/3)*36,q.names[idx],lookup,34,false) end
  for i,n in ipairs(q.names) do
   local c=palette[i];block(G.content,13,51-(i-1)*32,13,13,c[1],c[2],c[3],1)
   line(string.char(64+i)..' '..name(n)..' ×'..q.counts[i],103,51-(i-1)*32,160,22)
  end
 end
 function G.updateProgress()
  if not plan or not G.open or G.page~=1 or G.drawnPlan~=plan or not valid(G.progress) then return end
  local done=0
  for id in pairs(plan.done) do
   done=done+1;local q=G.cells[id]
   if q and valid(q.bg) then local c=q.colour;q.bg:SetTint(c[1],c[2],c[3],.45) end
  end
  G.progress:SetString(done..'/'..#plan.jobs..' • всего '..G.total)
 end
 function G.draw()
  if not G.open or not valid(G.root) then return end
  if valid(G.content) then G.content:Kill() end
  G.content=G.root:AddChild(W('FarmPlanContent'));G.cells={};G.progress=nil;G.drawnPlan=nil
  local season=TheWorld.state.season
  if mode==4 and plan and not G.approved then footer:Show();confirmbtn:Show();cancelbtn:Show() else footer:Hide();confirmbtn:Hide();cancelbtn:Hide() end
  title:SetString((seasonNames[season] or 'Сезон')..' • '..({'План','Культуры','Гайд','Почва'})[G.page])
  if G.page==1 then
   local pl=plan or G.last
   if not pl then
    line('ПУСК рассчитает схему до посадки.',0,49,390,23)
    line('Затем нажми САЖАТЬ.',0,14,390,23)
    line('Здесь будут лунки и нужные семена.',0,-23,390,22)
    line('Центр 4+4 остаётся пустым.',0,-60,390,22)
    line('Посадка не включает уход.',0,-99,390,22)
    return
   end
   local map=TheWorld.Map;local tiles={};local lookup={};local counts={};local species={}
   local minx,minz,maxx,maxz
   for id in pairs(pl.selected or pl.tiles) do
    local ix,iz=id:match('^(%-?%d+),(%-?%d+)$');local cx,cy,cz=map:GetTileCenterPoint(tonumber(ix),tonumber(iz))
    if cx and cz then tiles[#tiles+1]={x=cx,z=cz};minx=not minx and cx or math.min(minx,cx);maxx=not maxx and cx or math.max(maxx,cx);minz=not minz and cz or math.min(minz,cz);maxz=not maxz and cz or math.max(maxz,cz) end
   end
   if not minx then line('Нет данных карты',0,0);return end
   for _,q in ipairs(pl.expected) do if q.crop then counts[q.crop]=(counts[q.crop] or 0)+1 end end
   for n in pairs(counts) do species[#species+1]=n end;table.sort(species)
   for i,n in ipairs(species) do lookup[n]=i end
   local mx,mz=(minx+maxx)/2,(minz+maxz)/2
   local scale=math.min(21,166/math.max(4,maxx-minx+4,maxz-minz+4))
   local function px(x) return -103+(x-mx)*scale end
   local function pz(z) return -8-(z-mz)*scale end
   for _,q in ipairs(tiles) do
    block(G.content,px(q.x),pz(q.z),scale*4-2,scale*4-2,.12,.19,.16,1)
    for dz=-1,1 do for dx=-1,1 do cell(px(q.x+dx*1.275),pz(q.z+dz*1.275),nil,lookup,scale*1.24,false) end end
   end
   local done=0
   for _,q in ipairs(pl.expected) do if q.crop then
    local plantedAlready=not q.id or pl.done[q.id]
    local c=cell(px(q.x),pz(q.z),q.crop,lookup,scale*1.24,plantedAlready)
    if q.id then G.cells[q.id]=c;if pl.done[q.id] then done=done+1 end end
   end end
   local pageCount=math.max(1,math.ceil(#species/6));G.legend=(G.legend or 1)-1;G.legend=G.legend%pageCount+1
   for j=1,6 do
    local i=(G.legend-1)*6+j;local n=species[i]
    if n then local c=palette[(i-1)%#palette+1];local y=58-(j-1)*24
     block(G.content,1,y,12,12,c[1],c[2],c[3],1)
     line(string.char(64+i)..' '..name(n)..' ×'..(pl.required[n] or 0),105,y,186,22)
    end
   end
   if pageCount>1 then touch(G.content,'Виды '..G.legend..'/'..pageCount,101,-92,170,31,function() G.legend=G.legend%pageCount+1;G.draw() end) end
   G.drawnPlan=pl;G.progress=line(done..'/'..#pl.jobs..' • всего '..G.total,0,-108,396,22)
   line(pl.offseason and 'Не сезон / риск смены: без гарантии' or pl.balancedTiles and ('Баланс '..pl.balancedTiles..' | частично '..(pl.partialTiles or 0)..' | редких '..(pl.rareCount or 0)) or pl.discovery and 'Есть случайные семена' or pl.nursery and 'Есть участки без баланса' or 'Баланс почвы рассчитан',0,-130,396,22)
   local warn=pl.warnings or {};line((warn.killjoys or 0)>0 and ('Сорняки / гниль рядом: '..warn.killjoys) or (pl.familyRisk or 0)>0 and ('Без семьи: '..pl.familyRisk..' | см. Почва') or (warn.unknownsoil or 0)>0 and 'Питание: нет точных данных' or pl.risk and pl.risk>0 and 'Проверь питание почвы вручную' or 'Тусклые клетки — уже посажено',0,-151,396,22)
  elseif G.page==2 then
   if #cropnames==0 then line('Нет определений культур',0,0);return end
   G.crop=math.max(1,math.min(#cropnames,G.crop));local n=cropnames[G.crop];local d=defs[n];local st=stock()
   local ss={};for _,v in ipairs(seasons) do if d.good_seasons[v] then ss[#ss+1]=seasonShort[v] end end
   line(name(n)..' • '..G.crop..'/'..#cropnames,0,62,390,25)
   line('Семена: '..(st[n] or 0)..' | '..table.concat(ss,' / '),0,29,390,23)
   line('Рост / компост / навоз: '..vectorText(n),0,-3,390,22)
   local drink=d.moisture and d.moisture.drink_rate
   local thirst=drink==TUNING.FARM_PLANT_DRINK_HIGH and 'высокая' or drink==TUNING.FARM_PLANT_DRINK_LOW and 'низкая' or 'средняя'
   line('Вода: '..thirst..' | семейство: '..(d.family_min_count or 4),0,-35,390,22)
   line(string.format('Из обычных: %.1f%% | %s',seedchance(n,season),d.good_seasons[season] and 'сезон' or 'не сезон'),0,-67,390,22)
   local purpose={garlic='Варли: защитная приправа',pepper='Варли: приправа урона',onion='Варли: мокека, картофельное пюре',potato='Варли: пюре, спиральный картофель',tomato='Варли: мокека, овощные блюда',dragonfruit='Пирог из питайи',asparagus='Варли: гаспачо',corn='Варли: приправа добычи ресурсов'}
   line(purpose[n] or 'Плюс к разнообразию блюд',0,-98,390,22)
   touch(G.content,'‹',-145,-136,75,38,function() G.crop=(G.crop-2)%#cropnames+1;G.recipe=1;G.draw() end)
   touch(G.content,'Схемы',0,-136,140,38,function() G.page=3;G.recipe=1;G.guideMode='recipe';G.draw() end)
   touch(G.content,'›',145,-136,75,38,function() G.crop=G.crop%#cropnames+1;G.recipe=1;G.draw() end)
  elseif G.page==4 then
   local x,y,z=p.Transform:GetWorldPosition();local tiles=worktiles or farmtiles(x,y,z)
   if #tiles==0 then line('Подойди к грядкам для проверки.',0,35,390,23);return end
   G.field=((G.field or 1)-1)%#tiles+1;local q=tiles[G.field];local map=TheWorld.Map
   local holes,plants,ready,tend,unknown,weeds=0,0,0,0,0,0;local familyRisk=0;local nearWeeds={};local radius=TUNING.FARM_PLANT_KILLJOY_RADIUS or 6
   for _,e in ipairs(TheSim:FindEntities(q.x,0,q.z,3.1,nil,{'INLIMBO'},{'soil','farm_plant','farm_plant_killjoy'})) do
    if e:IsValid() then local ex,ey,ez=e.Transform:GetWorldPosition();local a,b=map:GetTileCoordsAtPoint(ex,ey,ez)
     if a..','..b==q.id then
      if e:HasTag('farm_plant_killjoy') then weeds=weeds+1 end
      if e:HasTag('farm_plant') then
       plants=plants+1;if harvestable(e) then ready=ready+1 end;if e:HasTag('tendable_farmplant') then tend=tend+1 end
       local n=cropof(e);if not n then unknown=unknown+1 elseif not e:HasTag('farm_plant_killjoy') then
        local d=defs[n];local count=#TheSim:FindEntities(ex,ey,ez,d.family_check_dist or 4,{d.plant_type_tag or ('farm_plant_'..n)},{'INLIMBO','farm_plant_killjoy'})
        if count<(d.family_min_count or 4) then familyRisk=familyRisk+1 end
       end
       for _,w in ipairs(TheSim:FindEntities(ex,ey,ez,radius,{'farm_plant_killjoy'},{'INLIMBO'})) do if w:IsValid() then nearWeeds[w.GUID]=true end end
      elseif e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK') then holes=holes+1 end
     end
    end
   end
   local count=0;for _ in pairs(nearWeeds) do count=count+1 end
   local nut,exact=soilnutrients(q.x,q.z);local manager=TheWorld.components and TheWorld.components.farming_manager;local moist='неизвестно'
   if manager and manager.IsSoilMoistAtPoint then local ok,v=pcall(manager.IsSoilMoistAtPoint,manager,q.x,0,q.z);if ok and type(v)=='boolean' then moist=v and 'влажно' or 'сухо' end end
   line('Тайл '..G.field..'/'..#tiles..' • '..q.id,0,65,390,23)
   line('Лунки '..holes..' | растения '..plants..' | гниль/сорн. '..weeds,0,37,390,22)
   line(nut and ((exact and 'Питание: ' or 'Минимум: ')..table.concat(nut,' / ')) or 'Питание: нет данных клиента',0,9,390,22)
   line('Влага сейчас: '..moist,0,-19,390,22)
   line('Уход '..tend..' | зрелые '..ready..' | неизвестные '..unknown,0,-47,390,22)
   line('Без семьи '..familyRisk..' | гниль/сорн. рядом '..count,0,-75,390,22)
   line(plants>(TUNING.FARM_PANT_OVERCROWDING_MAX_PLANTS or 10) and 'Перенаселение!' or 'Данные на момент проверки',0,-103,390,22)
   touch(G.content,'‹',-145,-136,75,38,function() G.field=(G.field-2)%#tiles+1;G.draw() end)
   touch(G.content,'Обновить',0,-136,154,38,function() G.draw() end)
   touch(G.content,'›',145,-136,75,38,function() G.field=G.field%#tiles+1;G.draw() end)
  else
   G.guideMode=G.guideMode or 'rules'
   if G.guideMode=='recipe' and #cropnames>0 then
    local n=cropnames[G.crop] or cropnames[1]
    local refseason=G.refseason or season;local recipes=recipesFor(n,refseason)
    touch(G.content,seasonNames[refseason] or 'Сезон',0,77,145,30,function() local i=1;for j,v in ipairs(seasons) do if v==refseason then i=j;break end end;G.refseason=seasons[i%#seasons+1];G.recipe=1;G.draw() end)
    if #recipes>0 then
     G.recipe=(G.recipe-1)%#recipes+1
     sample(recipes[G.recipe])
     line('Пример на 1 тайл • '..G.recipe..'/'..#recipes,0,-66,396,22)
     line('Баланс ≠ гигант: проверь семьи ≥4.',0,-94,396,22)
     touch(G.content,'‹',-142,-136,70,38,function() G.recipe=(G.recipe-2)%#recipes+1;G.draw() end)
     touch(G.content,'Правила',0,-136,140,38,function() G.guideMode='rules';G.draw() end)
     touch(G.content,'›',142,-136,70,38,function() G.recipe=G.recipe%#recipes+1;G.draw() end)
    else
     line(name(n)..': нет простой схемы в сезон',0,40,396,22)
     line('Авто проверит более сложные пропорции.',0,4,396,22)
     touch(G.content,'Правила',0,-136,150,38,function() G.guideMode='rules';G.draw() end)
    end
   else
    local pages={
     {'1. Вспаши 3×3 или экипируй мотыгу.','2. Видовые семена: сезон и питание.','3. Обычные: случайные культуры.','4. Семейство ≥4 в радиусе 4.','5. Вода, питание, сорняки — вручную.','6. Уход после каждой стадии роста.'},
     {'Стресс: сезон, вода, питание, забота,','семейство, сорняки, перенаселение.','0–1: возможны гиганты.','2–6: продукт + 2 семени.','7–11: продукт + 1 семя.','12+: продукт без семян.'},
     {'Обычные семена: 20% сорняки.','В сезон шанс нужного вида выше.','Из обычных семян гигантов не будет.','Плод → птица → видовое семя.','Размножай группами в сезон.','Варли: чеснок, перец, лук, картофель.'},
     {'Сорняки и гниль: радиус 6.','Семейство: 4 растения в радиусе 4.','Перенаселение: свыше 10 на тайл.','Обычный зрелый плод: 4 дня.','Гигант: 6 дней до гниения.','Самосев после гнили не даёт гигантов.'},
     {'Баланс требует начального питания.','Рост: морковь, тыква, лук, гранат.','Компост: кукуруза, спаржа, чеснок.','Навоз: картофель, баклажан, перец.','Томат и арбуз тратят два вещества.','Удобрение и полив только вручную.'},
     {'Формула роста: ферментация водорослей.','Компост: гниль, компост и тухлые яйца.','Навоз: навоз, гуано, ведро навоза.','Сверяй число питательных веществ.','Культура вне сезона: рост медленнее.','Обычные семена: только для выведения.'},
     {'Авто: приоритет редких семян 1–3.','4–7: размножение и семейства.','Баланс важен, но не обязателен.','Если нет пары, сравниваются смеси.','Семейство проверяется по расстоянию.','Частичный баланс требует ручной проверки.'},
     {'Не хватает партнёра? Береги его пары.','Авто стремится оставить запас на цикл.','Бедная почва: меньше несбалансированных.','Неизвестная почва: оцени вручную.','Соседние культуры входят в семейство.','Справочник: остаток и цель резерва.'},
     {'Осень / лето: лук + чеснок + перец.','Осень / весна: картофель + томат.','Зима: морковь / тыква + спаржа','+ картофель, по 3 каждого на тайл.','Сочетай три семьи в 2×2.','Питайя + гранат + чеснок: весна / лето.'}
    }
    G.rules=((G.rules or 1)-1)%#pages+1;for i,v in ipairs(pages[G.rules]) do line(v,0,58-(i-1)*29,400,22) end
    touch(G.content,'Схемы',-105,-136,160,38,function() G.guideMode='recipe';G.recipe=1;G.draw() end)
    touch(G.content,'Далее '..G.rules..'/'..#pages,102,-136,170,38,function() G.rules=G.rules%#pages+1;G.draw() end)
   end
  end
 end
 function G.toggle()
  if G.open then G.closeGuide();return end
  if mode>0 and (G.approved or not plan) then t:SetString('Дождись плана или останови задачу');return end
  G.open=true;G.root:Show();if G.root.MoveToFront then G.root:MoveToFront() end;helpt:SetString('ГАЙД');G.draw()
 end
 G.root:Hide()
 end)
 if not guideOK then
  say('Гайд: '..tostring(guideErr))
  if valid(G.root) then G.root:Kill() end;G.root=nil;Q.farmoverlay=nil;G.open=false
  G.toggle=function() local pl=plan or G.last;picker('Огород — план',pl and pl.totaldescription or 'Нажми ПУСК для расчёта схемы.',{}) end
  G.draw=function() end;G.updateProgress=function() end
 else
  local draw=G.draw
  G.draw=function()
   local ok,e=pcall(draw)
   if not ok then
    say('Гайд: '..tostring(e));G.open=false;if valid(G.root) then G.root:Hide() end;helpt:SetString('ПЛАН')
   end
  end
  local update=G.updateProgress
  G.updateProgress=function() local ok,e=pcall(update);if not ok then say('Гайд: '..tostring(e)) end end
 end
end

local nextVis=0;local near,visible=false,false
show(w,false)
tick(.20,function()
local x,y,z=p.Transform:GetWorldPosition()
if mode>0 and Q.farmmode==0 then mode=0;reset();selectmode();G.notice='Ошибка';G.noticeUntil=GetTime()+10;G.refreshMini();if Q.farmError then G.setExpanded(true);t:SetString('Ошибка огорода: '..Q.farmError) end end
if not playing() then
 if pending then pending.deadline=GetTime()+9 end
 G.closeGuide()
 local screen=TheFrontEnd:GetActiveScreen()
 if editing() or not screen or screen.name~="PopupDialogScreen" then G.setExpanded(false) end
 if p:HasTag('playerghost') and mode>0 then finish('Персонаж погиб') end
 show(w,false)
 nextVis=0
 return
end
local now=GetTime()
Q.farmPendingUntil=(pending and pending.deadline or tillpending and tillpending.deadline) or nil
if now>=nextVis then
 nextVis=now+.65;near,visible=gardenContext(near)
 local kq,sq=p._mqkitchen,p._mqstore
 local profile=rawget(_G,'MQ47_HUD_STATUS');local _,fight;if profile then _,fight=profile() end
  local competing=fight or Q.tilling or (kq and (kq.active or kq.options or kq.guideOpen)) or (sq and sq.active)
 -- An armed farm always retains its stop/progress controls, including when paused.
 if mode>0 then visible=true elseif competing then visible=false end
 show(w,visible)
 if not visible and G.expanded then G.setExpanded(false) end
end
if mode==0 then Q.farmWait=nil;Q.smartidle=nil;if G.noticeUntil and now>=G.noticeUntil then G.noticeUntil=nil;G.refreshMini() end;return end
if not near then near,visible=gardenContext(false) end
-- Walking away should not keep the farm job armed indefinitely.
if not near then
 if pending and not confirmed(pending) and now<pending.deadline then return end
 G.outsideSince=G.outsideSince or now
 if now-G.outsideSince<3 then t:SetString('Проверяю расстояние');return end
 finish('Вне огорода');return
end
G.outsideSince=nil

if mode==4 and plan and not G.approved then
 Q.smartidle=true
 if not G.open and now-(G.readyAt or now)>120 then finish('План устарел — нажми ПУСК');return end
 return
end
if G.open and not pending and not tillpending then Q.smartidle=true;return end
if mode==4 and not plan and search then Q.smartidle=true end
local gate=rawget(_G,'MQ44_ALLOW');local gateOK,why=true,nil;if gate then gateOK,why=gate(p,'farm',false) end
if p._mqpause or not gateOK or Q.tilling or ((p._mqstore and p._mqstore.active) or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options or p._mqkitchen.guideOpen))) then if pending then pending.deadline=GetTime()+9 end;if p._mqpause then t:SetString('Общая пауза') else t:SetString(why or 'Другая задача') end;return end
if mode==3 and not seedname then local i=selected();if isseed(i) and i.prefab~='seeds' then seedname=i.prefab end end
local now=GetTime()
if pending then
Q.smartidle=nil
if confirmed(pending) then
attempts[pending.id]=nil
if pending.mode==4 and plan then plan.done[pending.id]=true;planted=planted+1;G.total=planted;if G.updateProgress then G.updateProgress() end;G.refreshMini() elseif pending.mode==3 then planted=planted+1 end
pending=nil
elseif now<pending.deadline then return
else
local id,pm=pending.id,pending.mode;record(id,now);pending=nil
if (pm==4 or pm==3) and attempts[id] and attempts[id].n>=3 then finish('Нет ответа. Нажми ПУСК');return end
end
end
if G.open then Q.smartidle=true;return end
Q.smartidle=nil
local pc,inv=idle(mode==3 or mode==4);if not pc then t:SetString('Ожидаю свободного персонажа');return end
if mode==3 or mode==4 then
local i=inv:GetActiveItem()
if i then
if not isseed(i) then t:SetString('Убери предмет из руки');return end
if mode==3 and not seedname and i.prefab~='seeds' then seedname=i.prefab end
if now>=returnnext then inv:ReturnActiveItem();returnnext=now+1.5 end;t:SetString('Возвращаю семена в сумку');return
end
end
local smartkind=choices[choice][6]
if mode==4 and smartkind then
 worktiles=worktiles or smartplots(manualtile,scope)
 if not worktiles then finish('Подготовь грядки');return end
 local close=false
 for _,q in ipairs(worktiles) do if (q.x-x)^2+(q.z-z)^2<=64 then close=true end end
 if not close then finish('Вне выбранного огорода');return end
 if not plan and not search then
  Q.smartidle=nil
  local unplanted={};for _,q in ipairs(worktiles) do if not G.used[q.id] then unplanted[#unplanted+1]=q end end
  if smarttill(pc,inv,unplanted,now) then nextPlan=0;return end
  if now<nextPlan then Q.smartidle=true;return end
 end
end
if mode~=4 then
 worktiles=worktiles or smartplots(manualtile,scope)
 if not worktiles then finish('Подготовь грядки');return end
end
if mode==3 or mode==4 then
local now=GetTime();local seed,soil
if mode==4 then
if not plan then
local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);local anchor=tx..','..tz
if not smartkind and anchor~=manualtile then t:SetString('Вернись на исходный тайл');search=nil;searchkey=nil;return end
local sx,sz=x,z
if smartkind then
 local ax,az=manualtile:match('^(%-?%d+),(%-?%d+)$');local cx,cy,cz=TheWorld.Map:GetTileCenterPoint(tonumber(ax),tonumber(az));if cx and cz then sx,sz=cx,cz end
 anchor=manualtile
end
local sig=anchor..':'..tostring(TheWorld.state.season)..':'..plotstamp(sx,sz,worktiles);local st=stock();local names={};for n in pairs(st) do names[#names+1]=n end;table.sort(names);for _,n in ipairs(names) do sig=sig..':'..n..'='..st[n] end
if searchkey~=sig then
 if search then G.searchRestarts=(G.searchRestarts or 0)+1 end
 if (G.searchRestarts or 0)>6 then finish('Грядки меняются — повтори ПУСК');return end
 search=nil;searchkey=sig
end
G.searchAt=G.searchAt or now
if now-G.searchAt>45 then finish('Долгий расчёт — выбери меньше тайлов');return end
search=search or coroutine.create(function() if smartkind then return smartplan(manualtile,scope,smartkind,worktiles) end;return makeplan(scope,choices[choice][3],true,nil,nil,'manual') end)
local ok,result,why=coroutine.resume(search)
if not ok then error(result) end
if coroutine.status(search)~='dead' then Q.smartidle=true;t:SetString('Подбираю схему...');return end
search=nil;G.searchAt=nil;G.searchRestarts=0;plan=result;Q.smartplan=plan
if not plan then
 if smartkind then finish(planted>0 and ('Частично: '..planted..' • '..reasonru(why)) or reasonru(why));return end
 finish(reasonru(why));return
end
if smartkind then
 G.last=plan;G.page=1;G.legend=1;G.readyAt=now;G.searchAt=nil;if G.open and G.draw then G.draw() end;G.refreshMini()
 if not G.approved then Q.smartidle=true;gotext:SetString('САЖАТЬ');gotext:SetColour(.70,.93,.76,1);t:SetString('План готов • ✓');G.refreshMini();return end
 Q.smartidle=nil;t:SetString('План: '..#plan.jobs..' семян');return
end
end
if not G.approved then Q.smartidle=true;return end
if plan.season~=TheWorld.state.season and smartkind~='single' and smartkind~='discover' then
 local season=TheWorld.state.season;for _,job in ipairs(plan.jobs) do if not plan.done[job.id] and job.crop~='seeds' and not seasonfit(job.crop,season) then if smartkind then G.approved=false;plan=nil;G.last=nil;G.readyAt=nil;G.searchAt=nil;Q.smartplan=nil;search=nil;searchkey=nil;nextPlan=now+1;t:SetString('Новый сезон: новый план');return end;finish('Сезон сменился: '..name(job.crop));return end end
 plan.season=TheWorld.state.season
end
local px,pz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);if not smartkind and not plan.tiles[px..','..pz] then t:SetString('Вернись на выбранные грядки');return end
if not validateplan(plan) then
 invalidSince=invalidSince or now
 if now-invalidSince<1.5 then t:SetString('Проверяю грядку');return end
 invalidSince=nil
 if smartkind then G.replans=(G.replans or 0)+1;if G.replans>3 then finish('Грядка изменена. Проверь план');return end;G.approved=false;plan=nil;G.last=nil;G.readyAt=nil;G.searchAt=nil;Q.smartplan=nil;search=nil;searchkey=nil;nextPlan=now+1;t:SetString('Пересчитываю грядку');return end;finish('Грядка изменилась');return
end
invalidSince=nil
local remaining={};for _,job in ipairs(plan.jobs) do if not plan.done[job.id] then remaining[job.crop]=(remaining[job.crop] or 0)+1 end end
local available=stock();for n,c in pairs(remaining) do if (available[n] or 0)<c+((plan.future and plan.future[n]) or 0) then if smartkind then G.replans=(G.replans or 0)+1;if G.replans>3 then finish('Семена постоянно меняются — повтори ПУСК');return end;G.approved=false;plan=nil;G.last=nil;G.readyAt=nil;G.searchAt=nil;Q.smartplan=nil;search=nil;searchkey=nil;nextPlan=now+1;t:SetString('Семена / резерв изменились');return end;t:SetString('Нужно: '..name(n)..' x'..c);return end end
local bestd;local seedcache={}
for _,job in ipairs(plan.jobs) do
local e=job.e
if not plan.done[job.id] and e:IsValid() and e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK') and allowed(job.id,now) then
local i=seedcache[job.crop];if i==nil then i=getseed(job.crop=='seeds' and 'seeds' or job.crop..'_seeds') or false;seedcache[job.crop]=i end
if i then local d=p:GetDistanceSqToInst(e);if d<=36 and (not bestd or d<bestd) then seed,soil,bestd=i,e,d end end
end
end
if not soil then
local left=0;local blocked=false;for _,job in ipairs(plan.jobs) do if not plan.done[job.id] then left=left+1;if not job.e:IsValid() or not job.e:HasTag('soil') then blocked=true end end end
if blocked then finish('Грядка изменилась');return end
if left==0 then
local done=0;for _ in pairs(plan.done) do done=done+1 end
if smartkind then
 Q.smartidle=true
 for _,q in ipairs(worktiles) do G.used[q.id]=true end
  G.total=planted;G.last=plan;if G.draw and G.open then G.draw() end
  finish('Готово: '..done..'/'..#plan.jobs..' (своих '..planted..')',true);return
end
finish('Посажено: '..done..'/'..#plan.jobs,true);return
end
Q.farmWait=Q.farmWait or now;if now-Q.farmWait>30 then Q.farmWait=nil;finish('Подойди ближе и нажми ПУСК');return end;t:SetString('Подойди ближе / ожидание');return
end
Q.farmWait=nil
else
local bestd,any=nil,false
for _,tile in ipairs(worktiles) do
 if TheWorld.Map:GetTileAtPoint(tile.x,0,tile.z)~=WORLD_TILES.FARMING_SOIL then finish('Грядка изменилась');return end
 for _,e in ipairs(TheSim:FindEntities(tile.x,0,tile.z,3.1,{'soil'},{'INLIMBO','NOCLICK','NOBLOCK'})) do
  if e:IsValid() then
   local ex,ey,ez=e.Transform:GetWorldPosition();local ax,az=TheWorld.Map:GetTileCoordsAtPoint(ex,ey,ez)
   if ax..','..az==tile.id then
    any=true;local d=p:GetDistanceSqToInst(e)
    if d<=36 and allowed(e.GUID,now) and (not bestd or d<bestd) then soil,bestd=e,d end
   end
  end
 end
end
if not any then finish('Посажено: '..planted);return end
seed=manualseed()
if not seed then if seedname then finish('Семена закончились: '..planted) else t:SetString('Выбери один вид семян') end;return end
if not soil then
 Q.farmWait=Q.farmWait or now
 if now-Q.farmWait>30 then finish('Подойди ближе и нажми ПУСК');return end
 t:SetString('Подойди ближе / ожидание');return
end
end
local sx,sy,sz=soil.Transform:GetWorldPosition();local sid=soil.GUID;local crop=seed.prefab:match('^(.-)_seeds$') or 'seeds'
if mode==4 and plan then
 local expectedCrop;for _,j in ipairs(plan.jobs) do if j.id==sid and not plan.done[j.id] then expectedCrop=j.crop;break end end
 if expectedCrop~=crop then finish('Семена изменились — повтори ПУСК');return end
end
if plant(pc,seed,soil) then
Q.farmWait=nil;pending={mode=mode,e=soil,id=sid,x=sx,z=sz,crop=crop,deadline=now+9};Q.farmPendingUntil=pending.deadline;local done=0;if plan then for _ in pairs(plan.done) do done=done+1 end end;t:SetString((mode==4 and (done..'/'..#plan.jobs..' ') or ('Посадка '..planted..' '))..name(crop))
else record(sid,now);t:SetString('Посадка не удалась');if attempts[sid].n>=3 then finish('Посадка заблокирована') end end
return
end

local best,dist
local map=TheWorld.Map;local tx,tz=map:GetTileCoordsAtPoint(x,y,z)
local closeToPlot=false
for _,q in ipairs(worktiles or {}) do if map:GetTileAtPoint(q.x,0,q.z)~=WORLD_TILES.FARMING_SOIL then finish('Грядка изменилась');return end;if (q.x-x)^2+(q.z-z)^2<=36 then closeToPlot=true end end
if not closeToPlot then Q.farmWait=Q.farmWait or now;if now-Q.farmWait>30 then finish('Подойди к грядкам и нажми ПУСК');return end;t:SetString('Вернись на выбранные грядки');return end
local near=TheSim:FindEntities(x,y,z,16,nil,{'INLIMBO','NOCLICK','burning','fire','smolder'},{'farm_plant'})
local waiting,actionable=0,0
local permitted={};for _,q in ipairs(worktiles or {}) do permitted[q.id]=true end
for _,e in ipairs(near) do
if e:IsValid() then
local ex,ey,ez=e.Transform:GetWorldPosition();local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(ex,ey,ez)
if permitted[tx..','..tz] then
local act
if mode==1 and e:HasTag('tendable_farmplant') and not e:HasTag('farm_plant_killjoy') and not harvestable(e) then
waiting=waiting+1
if not attempts[e.GUID] or attempts[e.GUID].n<3 then actionable=actionable+1 end
if allowed(e.GUID,now) and (not attempts[e.GUID] or attempts[e.GUID].n<3) and p:GetDistanceSqToInst(e)<=36 then
local a=pc:GetActionButtonAction(e)
if a and a.target==e and a.action==ACTIONS.INTERACT_WITH then act=a else record(e.GUID,now) end
end
end
if act then local d=p:GetDistanceSqToInst(e);if not dist or d<dist then best,dist=act,d end end
end
end
end
if not best then
 if waiting==0 then finish('Уход завершён');return end
 if actionable==0 then finish('Нет ответа: проверь грядку');return end
 Q.farmWait=Q.farmWait or now;if now-Q.farmWait>30 then finish('Подойди к растениям и нажми ПУСК');return end;t:SetString('Подойди / ожидание');return
end
if mode~=1 or best.action~=ACTIONS.INTERACT_WITH then finish('Уход остановлен');return end
Q.farmWait=nil
local e=best.target
local sent=actionbutton(pc,best)
if sent then pending={mode=mode,e=e,id=e.GUID,deadline=now+5};Q.farmPendingUntil=pending.deadline;t:SetString(modes[mode+1])
else record(e.GUID,now) end
end)

elseif k=='crop' then
-- Compact field journal. Uses the same local game definitions as the planner.
-- No automatic actions or season changes, no server requests.
local w=panel(568,120)
local style=rawget(_G,"MQ4_THEME_CARD");if style then pcall(style,w,0,0,292,104) end
local state=TheWorld.state
local seasonru={autumn='Осень',winter='Зима',spring='Весна',summer='Лето'}
local seasonshort={autumn='Ос',winter='Зи',spring='Ве',summer='Ле'}
local nextseason={autumn='winter',winter='spring',spring='summer',summer='autumn'}
local seasons={'autumn','winter','spring','summer'}
local names={};for n,d in pairs(defs) do if n~='randomseed' and d.good_seasons and d.grow_time then names[#names+1]=n end end;table.sort(names)
local view=1;local chosen=1;local expanded=false;local candidates={};local keepCrop;local nextread=0;local nextcontext=0;local near,visible=false,false;Q.journalSelected=nil
local title=text(w,'Огород',0,23,26);local info=text(w,'',0,-20,23)
fittext(title,190,34,26,20);fittext(info,192,32,24,19)
local function daysleft()
 local days=tonumber(state.remainingdaysinseason)
 if not days or days<0 or days>100000 then return nil end
 local f=tonumber(state.time)
 if f and f>=0 and f<1 then return math.max(0,days-f) end
 return math.max(0,days-1)
end
local function daylight()
 local day,dusk,night=tonumber(state.daysegs),tonumber(state.dusksegs),tonumber(state.nightsegs)
 if day and dusk and night and day+dusk+night>0 then return math.max(.01,(day+dusk)/(day+dusk+night)) end
 return nil
end
local function bounds(n,season,stage)
 local d=defs[n];if not d or not d.grow_time then return end
 local a,b=0,0;local t=d.grow_time;local stages={'seed','sprout','small','med'}
 for j=math.max(1,math.min(4,stage or 1)),4 do
  local v=t[stages[j]]
  if type(v)~='table' or type(v[1])~='number' or type(v[2])~='number' then return end
  a=a+v[1];b=b+v[2]
 end
 local day=TUNING.TOTAL_DAY_TIME
 if type(day)~='number' or day<=0 then return end
 local f=d.good_seasons and season and d.good_seasons[season] and .5 or 1
 return a*f/day,b*f/day
end
local function risk(n,season)
 local d=defs[n];local a,b=bounds(n,season)
 if not d or not d.good_seasons or not season or not d.good_seasons[season] then return 'Не сезон',2,a,b end
 local nexts=nextseason[season]
 if nexts and d.good_seasons[nexts] then return 'Подходит и далее',0,a,b end
 local left=daysleft();local light=daylight()
 if not a or not left then return 'Срок неизвестен',1,a,b end
 if left<a then return 'Поздно для сезона',2,a,b end
 if not light then return 'Проверь срок',1,a,b end
 -- Estimate conservatively with the present day/dusk fraction, not an exact deadline.
 if left<a/light then return 'Риск не успеть',2,a,b end
 if left<b/light+0.5 then return 'Риск смены сезона',1,a,b end
 return 'Запас по сроку',0,a,b
end
local function shortdays(v) return string.format('%.1f',v):gsub('%.0$','') end
local details=w:AddChild(W('FarmJournalDetail'));details:SetPosition(0,140,0);details:Hide()
block(details,0,0,390,170,.085,.078,.061,.96)
local line1=text(details,'',0,59,25);local line2=text(details,'',0,26,24);local line3=text(details,'',0,-9,24);local line4=text(details,'',0,-45,23)
for _,q in ipairs({line1,line2,line3,line4}) do fittext(q,380,34,25,20) end
local function switch(v) view=v;chosen=1;keepCrop=nil;Q.journalSelected=nil;expanded=true;details:Show();nextread=0 end
local icon,set=button(w,'gardeneerhat',-116,24,function()
 if not playing() then return end
 if not picker("Огород • справочник","Все культуры доступны независимо от сезона.",{{"Грядки",function() switch(1) end},{"Сезоны",function() picker("Сезоны","Текущий сезон или следующий при обычном порядке.",{{"Сейчас",function() switch(2) end},{"Далее",function() switch(3) end}}) end},{"Все семена",function() switch(4) end}}) then switch(view%4+1) end
end)
local nextbtn,nt=touch(w,'›',119,23,44,43,function()
 if view==1 then switch(2) else chosen=chosen%math.max(1,#candidates)+1;keepCrop=candidates[chosen] end
 nextread=0
end)
local prevbtn=touch(w,'‹',-119,-24,44,37,function()
 if view==1 then switch(4) else chosen=(chosen-2)%math.max(1,#candidates)+1;keepCrop=candidates[chosen] end
 nextread=0
end)
local more,mt
more,mt=touch(w,'+',119,-24,44,37,function()
 if not mt or not valid(details) then return end
 expanded=not expanded;mt:SetString(expanded and '−' or '+')
 if expanded then details:Show() else details:Hide() end
 nextread=0
end)
more.image:SetTint(.21,.30,.31,.42);nextbtn.image:SetTint(.21,.30,.31,.42)
local lastIcon
local function drawicon(n) if lastIcon~=n then lastIcon=n;set(n) end end
local function field()
 local x,y,z=p.Transform:GetWorldPosition();local rows={};local n,ready,tend,weed,holes,unknown,rot=0,0,0,0,0,0,0
 for _,e in ipairs(TheSim:FindEntities(x,y,z,8,nil,{'INLIMBO','NOCLICK'},{'soil','farm_plant','farm_plant_killjoy'})) do
  if e:IsValid() then
   if e:HasTag('farm_plant_killjoy') then weed=weed+1
   elseif e:HasTag('soil') and not e:HasTag('NOBLOCK') then holes=holes+1
   elseif e:HasTag('farm_plant') then
    n=n+1;local crop=cropof(e);local st
    if e.GetResearchStage then local ok,v=pcall(e.GetResearchStage,e);if ok and type(v)=='number' then st=v end end
    if st and st>=7 then rot=rot+1
    elseif st==5 or st==6 or e:HasTag('readyforharvest') then ready=ready+1
    elseif not st then unknown=unknown+1 end
    if e:HasTag('tendable_farmplant') then tend=tend+1 end
    if crop then local q=rows[crop] or {n=0,min=nil};q.n=q.n+1;if st then q.min=q.min and math.min(q.min,st) or st end;rows[crop]=q end
   end
  end
 end
 return n,ready,tend,weed,holes,unknown,rot,rows
end
local function refresh()
 local season=state.season;local left=daysleft();local label=seasonru[season] or 'Сезон'
 if view==1 then
  local count,ready,tend,weed,holes,unknown,rot,rows=field()
  drawicon('gardeneerhat');title:SetString(label..(left and ' '..math.ceil(left)..'д' or ''))
  info:SetColour(.98,.91,.95,1);info:SetString(count+holes+weed>0 and ('Урожай '..ready..'/'..count..' • '..holes..' л.') or '› Культуры сезона')
  line1:SetString('Уход '..tend..'  Сорняки/гниль '..(weed+rot))
  local a={};for n,q in pairs(rows) do a[#a+1]={n=n,c=q.n,stage=q.min} end;table.sort(a,function(a,b)return a.c==b.c and a.n<b.n or a.c>b.c end)
  local function line(q)
   if not q then return '' end
   local st=({'семя','росток','мал.','средн.','урожай','гигант','гниль','гниль'})[q.stage or 0] or 'стадия ?'
   local _,b;if q.stage and q.stage<=4 then _,b=bounds(q.n,season,q.stage) end
   return name(q.n)..' ×'..q.c..' '..st..(b and (' ~≤'..shortdays(b)..'д св.') or '')
  end
  line2:SetString(line(a[1]));line3:SetString(line(a[2]));line4:SetString(unknown>0 and ('Стадия неизвестна: '..unknown) or (#a>2 and ('Ещё культур: '..(#a-2)) or '› культуры сезона'))
  return
 end
 local nexts=season;if view==3 then nexts=nextseason[season] end
 candidates={};local inv=stock()
 for _,n in ipairs(names) do if view==4 or (nexts and defs[n].good_seasons[nexts]) then candidates[#candidates+1]=n end end
 if view==4 then candidates[#candidates+1]='seeds' end
 table.sort(candidates,function(a,b) if view~=4 then local x,y=inv[a] or 0,inv[b] or 0;if (x>0)~=(y>0) then return x>0 end end;return name(a)<name(b) end)
 if keepCrop then for j,n in ipairs(candidates) do if n==keepCrop then chosen=j;break end end end
 local sel=selected();local selectedName=sel and sel.prefab and sel.prefab:match('^(.-)_seeds$')
 if view==2 and selectedName and defs[selectedName] and defs[selectedName].grow_time then
  local idx;for j,n in ipairs(candidates) do if n==selectedName then idx=j;break end end
  if not idx then candidates[#candidates+1]=selectedName;idx=#candidates end
  if Q.journalSelected~=selectedName then chosen=idx;Q.journalSelected=selectedName end
 elseif not selectedName then Q.journalSelected=nil end
 chosen=math.max(1,math.min(chosen,#candidates));local n=candidates[chosen];keepCrop=n
 if not n then drawicon('seeds');title:SetString('Нет данных');info:SetString('Сезон неизвестен');for _,q in ipairs({line1,line2,line3,line4}) do q:SetString('') end;return end
 if n=='seeds' then
  drawicon('seeds');title:SetString('Обычные семена');info:SetString(chosen..'/'..#candidates..' • случайные');info:SetColour(.98,.91,.95,1)
  line1:SetString('В запасе: '..(inv.seeds or 0));line2:SetString('Культура определяется при росте');line3:SetString('Сезон влияет на выбор и рост');line4:SetString('Для схем 4+4 нужны видовые семена');return
 end
 drawicon(n..'_seeds');title:SetString(name(n)..' '..chosen..'/'..#candidates)
 local status,code,a,b=risk(n,nexts)
 if view==3 then status='Далее: '..(seasonru[nexts] or '?');code=0 elseif view==4 then status=status..' • ×'..(inv[n] or 0) end
 info:SetString(status);if code==2 then info:SetColour(1,.50,.40,1) elseif code==1 then info:SetColour(1,.77,.40,1) else info:SetColour(.70,.93,.76,1) end
 local ss={};for _,q in ipairs(seasons) do if defs[n].good_seasons[q] then ss[#ss+1]=seasonshort[q] end end
 line1:SetString('Семена '..(inv[n] or 0)..' • '..table.concat(ss,' / '))
 line2:SetString(a and ('Оценка роста: '..shortdays(a)..'–'..shortdays(b)..' д света') or 'Время неизвестно')
 local best;local v=defs[n].nutrient_consumption and vec(n)
 for _,other in ipairs(names) do if v and other~=n and defs[other].nutrient_consumption then local u=vec(other);if nexts and defs[n].good_seasons[nexts] and math.abs(v[1]+u[1])<.001 and math.abs(v[2]+u[2])<.001 and math.abs(v[3]+u[3])<.001 and defs[other].good_seasons[nexts] then if not best or (inv[other] or 0)>(inv[best] or 0) then best=other end end end end
 line3:SetString(best and ('4+4: '..name(best)) or 'Баланс: подбирается автоматически')
 line4:SetString(view==3 and 'При обычном порядке сезонов' or (left and ('До смены ~'..shortdays(left)..' д') or 'Смена сезона: ?'))
end
show(w,false)
tick(.40,function()
 if not playing() then
   if expanded then expanded=false;details:Hide();if mt then mt:SetString('+') end end
   show(w,false);nextcontext=0;return
  end
  local now=GetTime()
 if now>=nextcontext then
  nextcontext=now+.65
  local old=visible;near,visible=gardenContext(near)
  local kq,sq=p._mqkitchen,p._mqstore
  if valid(p._mq4farmfarm) or Q.tilling or (kq and (kq.active or kq.options or kq.guideOpen)) or (sq and sq.active) then visible=false end
  show(w,visible)
  if visible and not old then nextread=0 end
 end
 if not visible then
  if expanded then expanded=false;details:Hide();if mt then mt:SetString('+') end end
  return
 end
 if mt then mt:SetString(expanded and '−' or '+') end
 if now<nextread then return end;nextread=now+1.25
 refresh()
end)
else error('Unknown farm feature '..tostring(k)) end
say(k..' enabled v1.8.8 R28 (Local)')
end
