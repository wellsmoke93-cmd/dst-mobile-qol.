return function(k,on)
local p=assert(ThePlayer,'Enter world first');local Q=p._mq7 or {};p._mq7=Q
local W=require('widgets/widget');local I=require('widgets/image');local T=require('widgets/text');local IB=require('widgets/imagebutton')
local function say(s) if s:match(' enabled') or s:match(' off
local function valid(w) return w and w.inst and w.inst:IsValid() end
local function kill(w) if valid(w) then w:Kill() end end
local function stop(key) if Q[key] then Q[key]:Cancel();Q[key]=nil end end
local function clear()
stop(k..'task');if k=='farm' then Q.farmmode=0;Q.farmoptions=false;Q.smartidle=nil;Q.farmWait=nil;Q.smartplan=nil;Q.preview=nil;Q.smartwarning=nil end;kill(Q[k..'root']);kill(Q[k..'overlay']);Q[k..'root']=nil;Q[k..'overlay']=nil;p['_mq4farm'..k]=nil
end
local function tick(dt,fn)
stop(k..'task');Q[k..'task']=p:DoPeriodicTask(dt,function()
 if ThePlayer~=p or not p:IsValid() then stop(k..'task');return end
 local ok,e=pcall(fn)
 if not ok then
  stop(k..'task')
  if k=='farm' then Q.farmmode=0;Q.smartplan=nil;Q.farmoptions=false;Q.smartidle=nil;Q.farmWait=nil;Q.preview=nil else Q.preview=nil end
  kill(Q[k..'root']);kill(Q[k..'overlay']);Q[k..'root']=nil;Q[k..'overlay']=nil;p['_mq4farm'..k]=nil
  say(k..': '..tostring(e))
 end
end,0)
end
local function editing() return rawget(_G,'MW_BP_SCREEN')~=nil end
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
local t=w:AddChild(T(CHATFONT or UIFONT or TALKINGFONT or NUMBERFONT,n or 22,s));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(.98,.91,.95,1);return t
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
local b=w:AddChild(IB('images/hud.xml','equip_slot.tex','equip_slot.tex','equip_slot.tex'));b:SetPosition(x,y,0);b.image:SetTint(.81,.59,.72,.36)
local set=art(b,n,0,0,40,false)
b:SetOnClick(function() if playing() then local ok,err=pcall(fn);if not ok then if k=='farm' then Q.farmmode=0 end;say('Кнопка: '..tostring(err)) end end end);return b,set
end
local ru={seeds='Обычные семена',carrot='Морковь',corn='Кукуруза',potato='Картофель',tomato='Помидор',asparagus='Спаржа',eggplant='Баклажан',pumpkin='Тыква',watermelon='Арбуз',dragonfruit='Питайя',durian='Дуриан',garlic='Чеснок',onion='Лук',pepper='Перец',pomegranate='Гранат'}
local function block(w,x,y,width,height,r,g,b,a)
 local q=w:AddChild(I('images/global.xml','square.tex'));q:SetPosition(x,y,0);q:ScaleToSize(width,height);q:SetTint(r,g,b,a or 1);q:SetClickable(false);return q
end
local function touch(w,label,x,y,width,height,fn)
 local b=w:AddChild(IB('images/global.xml','square.tex','square.tex','square.tex'));b:SetPosition(x,y,0)
 b.image:ScaleToSize(width,height);b.image:SetTint(.35,.23,.34,1)
 if b.SetFocusScale then b:SetFocusScale(1,1,1) end
 local t=text(b,label,0,0,24)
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
 if s:find('No seeds',1,true) then return 'Нет семян: собери или получи у птицы' end
 if s:find('Wait for crops',1,true) then return 'Растёт: уход или новые лунки' end
 if s:find('Prepare clean plots',1,true) then return 'Подготовь чистые грядки' end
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
if not playing() or p._mqpause or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options or p._mqkitchen.guideOpen)) then return nil end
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
local function vec(n)
local c=defs[n].nutrient_consumption or {0,0,0};local sum,zeros=0,0
for i=1,3 do sum=sum+(c[i] or 0);if (c[i] or 0)==0 then zeros=zeros+1 end end
local v={};for i=1,3 do v[i]=(c[i] or 0)>0 and -c[i] or (zeros>0 and sum/zeros or 0) end
return v
end
local function plotstamp(x,z)
 local map=TheWorld.Map;local tx,tz=map:GetTileCoordsAtPoint(x,0,z);local cx,cy,cz=map:GetTileCenterPoint(tx,tz)
 if cx and cz then x,z=cx,cz end
 local a={}
 for _,e in ipairs(TheSim:FindEntities(x,0,z,9,nil,{'INLIMBO'},{'soil','farm_plant','farm_plant_killjoy'})) do
  if e:IsValid() and (e:HasTag('farm_plant') or e:HasTag('farm_plant_killjoy') or (e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK'))) then
   a[#a+1]=tostring(e.GUID)..':'..e.prefab
  end
 end
 table.sort(a);return table.concat(a,',')
end
local seasonnext={autumn='winter',winter='spring',spring='summer',summer='autumn'}
-- A conservative season-boundary estimate; unknown world data is not invented.
local function seasonfit(n,season)
 local d=defs[n];if not d or not d.good_seasons or not d.good_seasons[season] then return false end
 if d.good_seasons[seasonnext[season]] then return true end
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
local function makeplan(scope,onlyL,safe,origin,allowedtiles)
scope=scope or 4
local work=0;local function pulse(n) work=work+n;if work>=1800 then work=0;coroutine.yield() end end
local map=TheWorld.Map;local x,y,z=p.Transform:GetWorldPosition()
local tx,tz=map:GetTileCoordsAtPoint(x,y,z);if origin then tx,tz=origin[1],origin[2] end;local season=TheWorld.state.season
local family=TUNING.FARM_PLANT_SAME_FAMILY_MIN or 4
local maxplants=TUNING.FARM_PLANT_OVERCROWDING_MAX_PLANTS or TUNING.FARM_PANT_OVERCROWDING_MAX_PLANTS or 10
local stocknow=stock();local names={}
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
local tile={id=ix..','..iz,cx=cx,cz=cz,holes={},existing={},counts={},size=0}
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
if not safe or (ex-cx)^2+(ez-cz)^2>.90^2 then tile.holes[#tile.holes+1]={e=e,id=e.GUID,x=ex,z=ez} end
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
local function enumerate(i,total,a,b,c)
pulse(1);if total>capacity then return end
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
balanced=true;local v={};for n,cnt in pairs(counts) do if cnt>0 then v[n]=cnt end end
local risk=0;for k=1,3 do risk=risk+math.max(0,demand[k]-(TUNING.STARTING_NUTRIENTS_MIN or 20)) end
candidates[#candidates+1]={counts=v,score=jobs*100-types*12-risk*3+(v.potato and v.tomato and total==8 and types==2 and 8 or 0),total=total,demand=demand,risk=risk}
return
end
local n=available[i];local lim=seedlimit[n];local v=vectors[n]
for count=lim.lo,math.min(lim.hi,capacity-total) do
if (not onlyL or count==0 or count==4) and (count==0 or count*#tiles>=(defs[n].family_min_count or family)) then
counts[n]=count;enumerate(i+1,total+count,a+v[1]*count,b+v[2]*count,c+v[3]*count)
end
end
counts[n]=nil
end
enumerate(1,0,0,0,0)
local function signature(c)
local v={};for n,qty in pairs(c.counts) do v[#v+1]=n..':'..qty end
table.sort(v);return table.concat(v,',')
end
for _,c in ipairs(candidates) do c.signature=signature(c) end
table.sort(candidates,function(a,b) if a.score~=b.score then return a.score>b.score end return a.signature<b.signature end)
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
for _,candidate in ipairs(candidates) do
if tries>=16000 or (best and candidate.score<=best.score) then break end
local plan
for sort=1,36 do
for order=1,4 do tries=tries+1;plan=layout(candidate,order,sort);if plan then break end end
if plan then break end
end
if plan then best=plan;break end
end
end
end
end
if best then return best end
return nil,tries>=16000 and 'Try simpler ratios' or not foundtiles and 'Prepare clean plots' or balanced and (layoutwhy or 'Layout blocked: incompatible crop pattern') or 'Need matching in-season seeds; try fewer tiles'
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
  return n=='seeds' or n:match('_seeds$')~=nil or n=='farm_plow_item' or n=='farm_hoe' or n=='golden_farm_hoe' or n=='wateringcan' or n=='premiumwateringcan' or e:HasTag('farmtiller')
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
local w=panel(225,120)
local style=rawget(_G,"MQ4_THEME_CARD");if style then pcall(style,w,0,0,248,99) end
local t=text(w,'Готово',0,-32,23)
if t.SetRegionSize then t:SetRegionSize(244,31);t:SetHAlign(ANCHOR_MIDDLE) end
local mode=0;local modes={'Стоп','Уход','Урожай','Посадка','Посадка'}
local choice=1
-- 4+4 reserves the centre of every 3x3 tile, regardless of inventory count.
-- No watering mode, no separate farm options screen.
local choices={{4,'Умный',false,'gardeneerhat',nil,'smart'},{4,'Сем. +',false,'garlic_seeds',nil,'nursery'},{4,'4+4',true,'potato_seeds'},{4,'Баланс',false,'gardeneerhat'},{3,'Вид',false,'carrot_seeds'},{3,'Семена',false,'seeds','seeds'},{1,'Уход',false,'gardeneerhat'},{2,'Сбор',false,'pumpkin'}}
local sizechoice=1;local sizes={4,2,1};local scope=4;Q.smartscope=4
local pending,seedname,plan,manualtile,search,worktiles,searchkey;local attempts={};local watered={};local tilled={};local ripeSince={};local tillpending;local nextCare=0;local nextPlan=0;local planted=0;local returnnext=0
local expanded=false;Q.farmoptions=false
local selectmode,reset,startstop
local b,set=button(w,'potato_seeds',-85,18,function()
 if not playing() or mode>0 or not selectmode then return end
 choice=choice%#choices+1;reset();selectmode()
end)
local heading=text(w,'Умный',-85,-8,19)
local area,sizetext=touch(w,'4',-10,15,62,54,function()
 if mode>0 or not selectmode then return end
 sizechoice=sizechoice%#sizes+1;reset();selectmode()
end)
local go,gotext=touch(w,'ПУСК',75,15,92,54,function() if startstop then startstop() end end)
area.image:SetTint(.35,.23,.34,.50);go.image:SetTint(.35,.23,.34,.55)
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
 rawSet(self,short);Q.lastStatus=msg
 if not mode or mode==0 then
  if short~=msg and lastChat~=msg then lastChat=msg;say(msg) end
 end
end
reset=function()
pending=nil;attempts={};watered={};tilled={};ripeSince={};tillpending=nil;nextCare=0;Q.smartidle=nil;nextPlan=0;Q.smartwarning=nil;seedname=nil;plan=nil;search=nil;searchkey=nil;manualtile=nil;worktiles=nil;planted=0;returnnext=0;Q.farmWait=nil;Q.smartplan=nil;Q.preview=nil
end
local function finish(message,keepplan)
mode=0;Q.farmmode=0;Q.smartidle=nil;Q.farmWait=nil;pending=nil;search=nil;searchkey=nil;worktiles=nil;gotext:SetString('ПУСК');gotext:SetColour(.70,.93,.76,1);t:SetString(message)
if keepplan and plan then plan.completedstamp=(function() local x,y,z=p.Transform:GetWorldPosition();return plotstamp(x,z) end)();Q.preview=nil
else plan=nil;Q.smartplan=nil;Q.preview=nil end
end
selectmode=function()
local o=choices[choice];scope=sizes[sizechoice];Q.smartscope=scope;Q.smartpair=o[3];Q.preview=nil
heading:SetString(o[2]);t:SetString('Готово к запуску')
set(o[4]);sizetext:SetString(tostring(scope)..'т');gotext:SetString('ПУСК');gotext:SetColour(.70,.93,.76,1);Q.smartmode=o[1];Q.randomseeds=o[5]=='seeds'
end
startstop=function()
if editing() or TheFrontEnd:GetActiveScreen()~=p.HUD then return end
if mode>0 then mode=0;Q.farmmode=0;reset();selectmode();t:SetString('Стоп');return end
if p._mqpause then t:SetString('Сними общую паузу в меню');return end
if (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options or p._mqkitchen.guideOpen)) then t:SetString('Сначала закончи готовку');return end
local o=choices[choice];scope=sizes[sizechoice];Q.smartscope=scope;Q.smartpair=o[3]
local chosen=selected();reset();mode=o[1];Q.farmmode=mode;Q.smartidle=nil;Q.tilling=false
if mode==3 then seedname=o[5];if not seedname and chosen and chosen:IsValid() and chosen.prefab:match('_seeds$') then seedname=chosen.prefab end end
Q.farmoptions=false;t:SetString('Запуск...');gotext:SetString('СТОП');gotext:SetColour(1,.57,.65,1)
if mode>0 then local x,y,z=p.Transform:GetWorldPosition();local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);manualtile=tx..','..tz;if TheWorld.Map:GetTileAtPoint(x,y,z)~=WORLD_TILES.FARMING_SOIL then finish('Встань на грядку');return end end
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
 if not list and scope>=2 then list=chooseplots(anchor,2) end
 return list or chooseplots(anchor,1)
end
local function nurseryplan(anchor,scope,rareonly,preferrare,locked)
local tiles=locked or smartplots(anchor,scope);if not tiles then return nil,'Prepare clean plots' end
 local season=TheWorld.state.season;local st=stock();local map=TheWorld.Map
 local choices={};local safeCount=0;local heldCount=0
 for n,c in pairs(st) do
  if n~='seeds' and c>0 then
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
   if x~=y then return x>y end
   return a<b
  end)
 end
 sortchoices()
 local jobs,expected,required,ids,desc={}, {}, {}, {}, {}
 local occupied=0;local maxplants=math.min(8,TUNING.FARM_PLANT_OVERCROWDING_MAX_PLANTS or TUNING.FARM_PANT_OVERCROWDING_MAX_PLANTS or 10)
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
      if (x-tile.x)^2+(z-tile.z)^2>.90^2 then holes[#holes+1]={e=e,id=e.GUID,x=x,z=z} end
     end
    end
   end
  end
  if #plants>0 or blocked then occupied=occupied+1 end
  if not blocked and #holes>0 and #plants<maxplants then
   local n=nil
   if only then
    if seasonfit(only,season) and (st[only] or 0)>0 and (not rareonly or st[only]<4) and #plants<4 then n=only end
   else
    sortchoices()
    for _,v in ipairs(choices) do if (st[v] or 0)>0 then n=v;break end end
if not n and not rareonly and (st.seeds or 0)>0 then n='seeds' end
   end
   if n then
    local function distance(h)
     local d=(h.x-tile.x)^2+(h.z-tile.z)^2
     if #plants>0 then d=math.huge;for _,a in ipairs(plants) do d=math.min(d,(a.x-h.x)^2+(a.z-h.z)^2) end end
     return d
    end
    table.sort(holes,function(a,b) local x,y=distance(a),distance(b);if x~=y then return x<y end;if a.x~=b.x then return a.x<b.x end;return a.z<b.z end)
    local limit=math.min(#holes,maxplants-#plants,st[n] or 0)
    if only then limit=math.min(limit,4-#plants) end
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
  if safeCount==0 and (st.seeds or 0)==0 then return nil,'No seeds' end
  return nil,occupied>0 and 'Wait for crops or prepare clean plots' or 'Prepare clean plots'
 end
 local count=0;for _ in pairs(ids) do count=count+1 end
 return {jobs=jobs,done={},season=season,description=table.concat(desc,' + '),totaldescription=table.concat(desc,' + '),perTile=0,required=required,unused=0,tile=anchor,tiles=ids,scope=count,score=0,shape='Семенной участок',expected=expected,nursery=true}
end
local function smartplan(anchor,scope,kind,locked)
if kind=='nursery' then return nurseryplan(anchor,scope,false,true,locked) end
 -- Rare stock gets a dedicated family plot before bulk planting.
local rare=nurseryplan(anchor,scope,true,true,locked)
 if rare then return rare end
local tiles=locked or smartplots(anchor,scope) or {};local permitted={};local origins={}
 for _,tile in ipairs(tiles) do
  permitted[tile.id]=true
  local aa,bb=tile.id:match('^(%-?%d+),(%-?%d+)$');origins[#origins+1]={tonumber(aa),tonumber(bb)}
 end
 local sizes=scope==4 and {4,2,1} or scope==2 and {2,1} or {1}
 for _,n in ipairs(sizes) do
  if n<=#tiles then
   for _,o in ipairs(origins) do local pl=makeplan(n,true,true,o,permitted);if pl then return pl end end
   for _,o in ipairs(origins) do local pl=makeplan(n,false,true,o,permitted);if pl then return pl end end
  end
 end
return nurseryplan(anchor,scope,false,false,locked)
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
     if e:HasTag('farm_plant_killjoy') then return false end
     actual[#actual+1]={x=x,z=z,crop=cropof(e)}
    end
   end
  end
 end
 local seen={}
 for _,a in ipairs(actual) do
  local hit,best
  for i,q in ipairs(pl.expected) do
   local d=(q.x-a.x)^2+(q.z-a.z)^2
   if not seen[i] and (q.crop==a.crop or (q.crop=='seeds' and q.id)) and d<=.30^2 and (not best or d<best) then hit,best=i,d end
  end
  if not hit then return false end
  seen[hit]=true
 end
 for i,q in ipairs(pl.expected) do
  if q.id then
   if seen[i] then
    if not q.e:IsValid() or not q.e:HasTag('soil') or q.e:HasTag('NOBLOCK') then pl.done[q.id]=true
    else return false end
   elseif pl.done[q.id] or not q.e:IsValid() or not q.e:HasTag('soil') or q.e:HasTag('NOCLICK') or q.e:HasTag('NOBLOCK') then return false end
  elseif not seen[i] then return false end
 end
 return true
end
local function confirmed(q)
if q.mode==1 then return not q.e:IsValid() or not q.e:HasTag('tendable_farmplant')
elseif q.mode==2 then return not harvestable(q.e)
elseif q.mode==3 or q.mode==4 then
if q.e:IsValid() and q.e:HasTag('soil') and not q.e:HasTag('NOBLOCK') then return false end
for _,e in ipairs(TheSim:FindEntities(q.x,0,q.z,.35,nil,{'INLIMBO'},{'farm_plant','farm_plant_randomseed'})) do
 if e:IsValid() and (q.crop=='seeds' and (e.prefab=='farm_plant_randomseed' or cropof(e)) or e.prefab=='farm_plant_'..q.crop) then return true end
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
-- Smart work pass: care first, harvest only fully grown families, water only
-- with an equipped can and a readable dry-soil signal. No item spawning.
local function smartcare(pc,inv,tiles,now)
 local x,y,z=p.Transform:GetWorldPosition();local map=TheWorld.Map
 local permitted={};for _,q in ipairs(tiles) do permitted[q.id]=true end
 local list={};local weed,rot,ready,giant=0,0,0,0;local ripeSeen={}
 for _,e in ipairs(TheSim:FindEntities(x,y,z,16,nil,{'INLIMBO','NOCLICK','burning','fire','smolder'},{'farm_plant','farm_plant_killjoy'})) do
  if e:IsValid() then
   local ex,ey,ez=e.Transform:GetWorldPosition();local ix,iz=map:GetTileCoordsAtPoint(ex,ey,ez)
   if e:HasTag('farm_plant') then
    local st; if e.GetResearchStage then local ok,v=pcall(e.GetResearchStage,e);if ok then st=v end end
    list[#list+1]={e=e,crop=cropof(e),x=ex,z=ez,stage=st,inside=permitted[ix..','..iz]}
    if permitted[ix..','..iz] then
     if e:HasTag('farm_plant_killjoy') then weed=weed+1 end
     if type(st)=='number' and st>=7 then rot=rot+1 elseif st==6 then giant=giant+1 end
    end
   elseif permitted[ix..','..iz] and e:HasTag('farm_plant_killjoy') then weed=weed+1 end
  end
 end
 local best,bestd,bestmode
 for _,q in ipairs(list) do
  local e=q.e;local d=p:GetDistanceSqToInst(e)
  if q.inside and harvestable(e) then ripeSeen[e.GUID]=true end
  if q.inside and not e:HasTag('farm_plant_killjoy') and d<=36 and allowed(e.GUID,now) and (not attempts[e.GUID] or attempts[e.GUID].n<3) then
   local m
   if e:HasTag('tendable_farmplant') then m=1
   elseif harvestable(e) and not inv:IsFull() then
    local familyReady=true;ripeSince[e.GUID]=ripeSince[e.GUID] or now
    for _,a in ipairs(list) do
     if a.inside and q.crop and a.crop==q.crop and a.e~=e and (a.x-q.x)^2+(a.z-q.z)^2<=16 and not harvestable(a.e) and not (type(a.stage)=='number' and a.stage>=7) then familyReady=false;break end
    end
    if familyReady or now-ripeSince[e.GUID]>=(TUNING.TOTAL_DAY_TIME or 480)*.5 then m=2 else ready=ready+1 end
   end
   if m then
    local a=pc:GetActionButtonAction(e)
    if a and a.target==e and ((m==1 and a.action==ACTIONS.INTERACT_WITH) or (m==2 and (a.action==ACTIONS.PICK or a.action==ACTIONS.HARVEST))) then
     if not best or m<bestmode or (m==bestmode and d<bestd) then best,bestd,bestmode=a,d,m end
    end
   end
  end
 end
 for id in pairs(ripeSince) do if not ripeSeen[id] then ripeSince[id]=nil end end
 if best then
  if actionbutton(pc,best) then pending={mode=bestmode,e=best.target,id=best.target.GUID,deadline=now+5};t:SetString(bestmode==1 and 'Уход за растениями' or 'Собираю урожай');return true end
 end
 local held=inv:GetEquippedItem(EQUIPSLOTS.HANDS)
 local manager=TheWorld.components and TheWorld.components.farming_manager
 if held and (held.prefab=='wateringcan' or held.prefab=='premiumwateringcan') and manager and manager.IsSoilMoistAtPoint and ACTIONS.POUR_WATER_GROUNDTILE then
  for _,q in ipairs(tiles) do
   local growing=false
   for _,a in ipairs(list) do if a.inside and (a.x-q.x)^2+(a.z-q.z)^2<8 and not harvestable(a.e) and not a.e:HasTag('farm_plant_killjoy') then growing=true;break end end
   if growing and (q.x-x)^2+(q.z-z)^2<=36 and now>=(watered[q.id] or 0) then
    local ok,moist=pcall(manager.IsSoilMoistAtPoint,manager,q.x,0,q.z)
    if ok and moist==false then
     watered[q.id]=now+15
     if pointaction(pc,q.x,q.z,ACTIONS.POUR_WATER_GROUNDTILE) then t:SetString('Поливаю грядку');return true end
    end
   end
  end
 end
 Q.smartwarning=weed+rot>0 and ('Сорняки/гниль: '..(weed+rot)) or giant>0 and 'Гиганты: нужен молот' or ready>0 and 'Жду созревания семьи' or (inv:IsFull() and 'Инвентарь заполнен' or nil)
 return false
end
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
  if moundat(tillpending.x,tillpending.z) then tillpending=nil
  elseif now<tillpending.deadline then return true
  else tillpending=nil end
 end
 local st=stock();local useful=(st.seeds or 0)>0
 for n,c in pairs(st) do if n~='seeds' and c>0 and seasonfit(n,TheWorld.state.season) then useful=true;break end end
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
      if e:HasTag('farm_plant_killjoy') or e:HasTag('farm_plant') then blocked=true
      elseif e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK') then count=count+1 end
     end
    end
   end
   if not blocked and count<9 then
    for j=-1,1 do for i=-1,1 do
     local px,pz=tile.x+i*spacing,tile.z+j*spacing
     local id=tile.id..':'..i..':'..j;local attempt=tilled[id] or {n=0,next=0}
     local d=(px-x)^2+(pz-z)^2
     if d<=36 and attempt.n<3 and now>=attempt.next and not moundat(px,pz) and map:CanTillSoilAtPoint(px,0,pz) and (not dist or d<dist) then
      best,dist={x=px,z=pz,id=id},d
     end
    end end
   end
  end
 end
 if best then
  local attempt=tilled[best.id] or {n=0};attempt.n=attempt.n+1;attempt.next=now+3;tilled[best.id]=attempt
  if pointaction(pc,best.x,best.z,ACTIONS.TILL) then
   best.deadline=now+7;tillpending=best;t:SetString('Готовлю лунки 3×3');return true
  end
 end
 return false
end
local nextVis=0;local near,visible=false,false
show(w,false)
tick(.30,function()
local x,y,z=p.Transform:GetWorldPosition()
if mode>0 and Q.farmmode==0 then mode=0;reset();selectmode() end
if not playing() then
if pending then pending.deadline=GetTime()+9 end
 if p:HasTag('playerghost') then if mode>0 then finish('Персонаж погиб') end;show(w,false) elseif editing() then show(w,visible) end
 return
end
local now=GetTime()
if now>=nextVis then
 nextVis=now+.65;near,visible=gardenContext(near);show(w,visible)
end
if mode==0 then Q.farmWait=nil;Q.smartidle=nil;return end
-- Walking away should not keep the farm job armed indefinitely.
if not near then
 if pending and not confirmed(pending) and now<pending.deadline then return end
 finish('Вне огорода');return
end

if p._mqpause or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options or p._mqkitchen.guideOpen)) then if pending then pending.deadline=GetTime()+9 end;if p._mqpause then t:SetString('Общая пауза') end;return end
if mode==3 and not seedname then local i=selected();if isseed(i) and i.prefab~='seeds' then seedname=i.prefab end end
local now=GetTime()
if pending then
Q.smartidle=nil
if confirmed(pending) then
attempts[pending.id]=nil
if pending.mode==4 and plan then plan.done[pending.id]=true elseif pending.mode==3 then planted=planted+1 end
pending=nil
elseif now<pending.deadline then return
else
local id,pm=pending.id,pending.mode;record(id,now);pending=nil
if (pm==4 or pm==3) and attempts[id] and attempts[id].n>=3 then finish('Нет ответа. Нажми ПУСК');return end
end
end
local pc,inv=idle(mode==3 or mode==4);if not pc then return end
if mode==3 or mode==4 then
local i=inv:GetActiveItem()
if i then
if not isseed(i) then t:SetString('Убери предмет из руки');return end
if mode==3 and not seedname and i.prefab~='seeds' then seedname=i.prefab end
if now>=returnnext then inv:ReturnActiveItem();returnnext=now+1.5 end;t:SetString('Возвращаю семена в сумку');return
end
end
if mode==2 and inv:IsFull() then t:SetString('Инвентарь заполнен');return end
local smartkind=choices[choice][6]
if mode==4 and smartkind then
 worktiles=worktiles or smartplots(manualtile,scope)
 if not worktiles then finish('Подготовь грядки');return end
 local close=false
 for _,q in ipairs(worktiles) do if (q.x-x)^2+(q.z-z)^2<=64 then close=true end end
 if not close then finish('Вне выбранного огорода');return end
 if not plan and not search then
  Q.smartidle=nil
  if now>=nextCare then
   nextCare=now+.65
   if smartcare(pc,inv,worktiles,now) then nextPlan=0;return end
  end
  if smarttill(pc,inv,worktiles,now) then nextPlan=0;return end
  if now<nextPlan then Q.smartidle=true;return end
 end
end
if mode~=4 then
 worktiles=worktiles or chooseplots(manualtile,scope)
 if not worktiles then finish('Нужно '..scope..' соседних грядок');return end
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
local sig=anchor..':'..TheWorld.state.season..':'..plotstamp(sx,sz);local st=stock();local names={};for n in pairs(st) do names[#names+1]=n end;table.sort(names);for _,n in ipairs(names) do sig=sig..':'..n..'='..st[n] end
if searchkey~=sig then search=nil;searchkey=sig end
search=search or coroutine.create(function() if smartkind then return smartplan(manualtile,scope,smartkind,worktiles) end;return makeplan(scope,choices[choice][3]) end)
local ok,result,why=coroutine.resume(search)
if not ok then error(result) end
if coroutine.status(search)~='dead' then t:SetString('Подбираю схему...');return end
search=nil;plan=result;Q.smartplan=plan
if not plan then
 if smartkind then nextPlan=now+6;Q.smartidle=true;t:SetString(Q.smartwarning or reasonru(why));return end
 finish(reasonru(why));return
end
if smartkind then Q.smartidle=nil;say((plan.nursery and 'Семенной участок: ' or 'Схема: ')..plan.totaldescription..' | '..plan.scope..' т.') end
end
if plan.season~=TheWorld.state.season then
 local season=TheWorld.state.season;for _,job in ipairs(plan.jobs) do if not plan.done[job.id] and job.crop~='seeds' and not defs[job.crop].good_seasons[season] then if smartkind then plan=nil;Q.smartplan=nil;search=nil;searchkey=nil;nextPlan=now+1;t:SetString('Новый сезон: новый план');return end;finish('Сезон сменился: '..name(job.crop));return end end
 plan.season=season
end
local px,pz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);if not smartkind and not plan.tiles[px..','..pz] then t:SetString('Вернись на выбранные грядки');return end
if not validateplan(plan) then if smartkind then plan=nil;Q.smartplan=nil;search=nil;searchkey=nil;nextPlan=now+1;t:SetString('Пересчитываю грядку');return end;finish('Грядка изменилась');return end
local remaining={};for _,job in ipairs(plan.jobs) do if not plan.done[job.id] then remaining[job.crop]=(remaining[job.crop] or 0)+1 end end
local available=stock();for n,c in pairs(remaining) do if (available[n] or 0)<c then if smartkind then plan=nil;Q.smartplan=nil;search=nil;searchkey=nil;nextPlan=now+1;t:SetString('Семена изменились');return end;t:SetString('Нужно: '..name(n)..' x'..c);return end end
local bestd
for _,job in ipairs(plan.jobs) do
local e=job.e
if not plan.done[job.id] and e:IsValid() and e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK') and allowed(job.id,now) then
local i=getseed(job.crop=='seeds' and 'seeds' or job.crop..'_seeds')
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
 say('Посажено: '..done..'/'..#plan.jobs..'. Продолжаю уход.')
 plan=nil;Q.smartplan=nil;search=nil;searchkey=nil;nextPlan=now+2;Q.farmWait=nil;t:SetString('Посадка готова');return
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
if not soil then t:SetString('Подойди ближе / ожидание');return end
end
local sx,sy,sz=soil.Transform:GetWorldPosition();local sid=soil.GUID;local crop=seed.prefab:match('^(.-)_seeds$') or 'seeds'
if plant(pc,seed,soil) then
Q.farmWait=nil;pending={mode=mode,e=soil,id=sid,x=sx,z=sz,crop=crop,deadline=now+9};local done=0;if plan then for _ in pairs(plan.done) do done=done+1 end end;t:SetString((mode==4 and (done..'/'..#plan.jobs..' ') or ('Посадка '..planted..' '))..name(crop))
else record(sid,now);t:SetString('Посадка не удалась');if attempts[sid].n>=3 then finish('Посадка заблокирована') end end
return
end

local best,dist
local map=TheWorld.Map;local tx,tz=map:GetTileCoordsAtPoint(x,y,z)
local closeToPlot=false
for _,q in ipairs(worktiles or {}) do if map:GetTileAtPoint(q.x,0,q.z)~=WORLD_TILES.FARMING_SOIL then finish('Грядка изменилась');return end;if (q.x-x)^2+(q.z-z)^2<=36 then closeToPlot=true end end
if not closeToPlot then t:SetString('Вернись на выбранные грядки');return end
local near=TheSim:FindEntities(x,y,z,16,nil,{'INLIMBO','NOCLICK','burning','fire','smolder'},{'farm_plant'})
local waiting,actionable=0,0
local permitted={};for _,q in ipairs(worktiles or {}) do permitted[q.id]=true end
for _,e in ipairs(near) do
if e:IsValid() then
local ex,ey,ez=e.Transform:GetWorldPosition();local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(ex,ey,ez)
if permitted[tx..','..tz] then
local act
if (mode==1 and e:HasTag('tendable_farmplant')) or (mode==2 and harvestable(e)) then
waiting=waiting+1
if not attempts[e.GUID] or attempts[e.GUID].n<3 then actionable=actionable+1 end
if allowed(e.GUID,now) and (not attempts[e.GUID] or attempts[e.GUID].n<3) and p:GetDistanceSqToInst(e)<=36 then
local a=pc:GetActionButtonAction(e)
if a and a.target==e and ((mode==1 and a.action==ACTIONS.INTERACT_WITH) or (mode==2 and (a.action==ACTIONS.PICK or a.action==ACTIONS.HARVEST))) then act=a else record(e.GUID,now) end
end
end
if act then local d=p:GetDistanceSqToInst(e);if not dist or d<dist then best,dist=act,d end end
end
end
end
if not best then
 if waiting==0 then finish(mode==1 and 'Уход завершён' or 'Сбор завершён');return end
 if actionable==0 then finish('Нет ответа: проверь грядку');return end
 t:SetString('Подойди / ожидание');return
end
local e=best.target
local sent=actionbutton(pc,best)
if sent then pending={mode=mode,e=e,id=e.GUID,deadline=now+5};t:SetString(modes[mode+1])
else record(e.GUID,now) end
end)

elseif k=='crop' then
-- Compact field journal. Uses the same local game definitions as the planner.
-- No automatic actions or season changes, no server requests.
local w=panel(425,115)
local style=rawget(_G,"MQ4_THEME_CARD");if style then pcall(style,w,0,0,246,89) end
local state=TheWorld.state
local seasonru={autumn='Осень',winter='Зима',spring='Весна',summer='Лето'}
local seasonshort={autumn='Ос',winter='Зи',spring='Ве',summer='Ле'}
local nextseason={autumn='winter',winter='spring',spring='summer',summer='autumn'}
local seasons={'autumn','winter','spring','summer'}
local names={};for n,d in pairs(defs) do if n~='randomseed' and d.good_seasons and d.grow_time then names[#names+1]=n end end;table.sort(names)
local view=1;local chosen=1;local expanded=false;local candidates={};local nextread=0;local nextcontext=0;local near,visible=false,false;Q.journalSelected=nil
local title=text(w,'Огород',0,17,23);local info=text(w,'',-12,-18,21)
if title.SetRegionSize then title:SetRegionSize(142,30);info:SetRegionSize(190,30);title:SetHAlign(ANCHOR_MIDDLE);info:SetHAlign(ANCHOR_MIDDLE) end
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
 local f=d.good_seasons[season] and .5 or 1
 return a*f/day,b*f/day
end
local function risk(n,season)
 local d=defs[n];local a,b=bounds(n,season)
 if not d or not d.good_seasons[season] then return 'Не сезон',2,a,b end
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
local details=w:AddChild(W('FarmJournalDetail'));details:SetPosition(0,107,0);details:Hide()
block(details,0,0,312,124,.12,.08,.14,.87)
local line1=text(details,'',0,40,22);local line2=text(details,'',0,13,20);local line3=text(details,'',0,-14,20);local line4=text(details,'',0,-42,19)
for _,q in ipairs({line1,line2,line3,line4}) do if q.SetRegionSize then q:SetRegionSize(306,29);q:SetHAlign(ANCHOR_MIDDLE) end end
local icon,set=button(w,'gardeneerhat',-92,19,function()
 if not playing() then return end
 view=view%3+1;chosen=1;nextread=0
end)
local nextbtn,nt=touch(w,'›',94,18,42,43,function()
 if view==1 then view=2;chosen=1 else chosen=chosen%math.max(1,#candidates)+1 end
 nextread=0
end)
local more,mt
more,mt=touch(w,'+',98,-22,42,35,function()
 if not mt or not valid(details) then return end
 expanded=not expanded;mt:SetString(expanded and '−' or '+')
 if expanded then details:Show() else details:Hide() end
 nextread=0
end)
more.image:SetTint(.35,.23,.34,.42);nextbtn.image:SetTint(.35,.23,.34,.42)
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
 local nexts=view==3 and nextseason[season] or season
 candidates={};local inv=stock()
 for _,n in ipairs(names) do if defs[n].good_seasons[nexts] then candidates[#candidates+1]=n end end
 table.sort(candidates,function(a,b) local x,y=inv[a] or 0,inv[b] or 0;if (x>0)~=(y>0) then return x>0 end;return a<b end)
 local sel=selected();local selectedName=sel and sel.prefab:match('^(.-)_seeds$')
 if view==2 and selectedName and defs[selectedName] and defs[selectedName].grow_time then
  local idx;for j,n in ipairs(candidates) do if n==selectedName then idx=j;break end end
  if not idx then candidates[#candidates+1]=selectedName;idx=#candidates end
  if Q.journalSelected~=selectedName then chosen=idx;Q.journalSelected=selectedName end
 elseif not selectedName then Q.journalSelected=nil end
 chosen=math.max(1,math.min(chosen,#candidates));local n=candidates[chosen]
 if not n then drawicon('seeds');title:SetString('Нет данных');info:SetString('Сезон неизвестен');for _,q in ipairs({line1,line2,line3,line4}) do q:SetString('') end;return end
 drawicon(n..'_seeds');title:SetString(name(n)..' '..chosen..'/'..#candidates)
 local status,code,a,b=risk(n,nexts)
 if view==3 then status='Далее: '..(seasonru[nexts] or '?');code=0 end
 info:SetString(status);if code==2 then info:SetColour(1,.50,.40,1) elseif code==1 then info:SetColour(1,.77,.40,1) else info:SetColour(.70,.93,.76,1) end
 local ss={};for _,q in ipairs(seasons) do if defs[n].good_seasons[q] then ss[#ss+1]=seasonshort[q] end end
 line1:SetString('Семена '..(inv[n] or 0)..' • '..table.concat(ss,' / '))
 line2:SetString(a and ('Рост '..shortdays(a)..'–'..shortdays(b)..' д света') or 'Время неизвестно')
 local best;local v=vec(n)
 for _,other in ipairs(candidates) do if other~=n then local u=vec(other);if defs[n].good_seasons[nexts] and math.abs(v[1]+u[1])<.001 and math.abs(v[2]+u[2])<.001 and math.abs(v[3]+u[3])<.001 and defs[other].good_seasons[nexts] then if not best or (inv[other] or 0)>(inv[best] or 0) then best=other end end end end
 line3:SetString(best and ('4+4: '..name(best)) or 'Авто: подбор сочетаний')
 line4:SetString(view==3 and 'Если сезоны идут по порядку' or (left and ('До смены ~'..shortdays(left)..' д') or 'Смена сезона: ?'))
end
show(w,false)
tick(.40,function()
 if not playing() then
  if expanded then expanded=false;details:Hide();if mt then mt:SetString('+') end end
  if p:HasTag('playerghost') then show(w,false) elseif editing() then show(w,visible) end
  return
 end
 local now=GetTime()
 if now>=nextcontext then
  nextcontext=now+.65
  local old=visible;near,visible=gardenContext(near);show(w,visible)
  if visible and not old then nextread=0 end
 end
 if not visible then
  if expanded then expanded=false;details:Hide();if mt then mt:SetString('+') end end
  return
 end
 if now<nextread then return end;nextread=now+1.25
 refresh()
end)
else error('Unknown farm feature '..tostring(k)) end
say(k..' enabled v1.8.8 R28 (Local)')
end
) then return end;Q.lastNotice=tostring(s);Q.lastNoticeAt=GetTime();local log=rawget(_G,'MQ193_LOG');if log then log('Огород',s) end end
local function valid(w) return w and w.inst and w.inst:IsValid() end
local function kill(w) if valid(w) then w:Kill() end end
local function stop(key) if Q[key] then Q[key]:Cancel();Q[key]=nil end end
local function clear()
stop(k..'task');if k=='farm' then Q.farmmode=0;Q.farmoptions=false;Q.smartidle=nil;Q.farmWait=nil;Q.smartplan=nil;Q.preview=nil;Q.smartwarning=nil end;kill(Q[k..'root']);kill(Q[k..'overlay']);Q[k..'root']=nil;Q[k..'overlay']=nil;p['_mq4farm'..k]=nil
end
local function tick(dt,fn)
stop(k..'task');Q[k..'task']=p:DoPeriodicTask(dt,function()
 if ThePlayer~=p or not p:IsValid() then stop(k..'task');return end
 local ok,e=pcall(fn)
 if not ok then
  stop(k..'task')
  if k=='farm' then Q.farmmode=0;Q.smartplan=nil;Q.farmoptions=false;Q.smartidle=nil;Q.farmWait=nil;Q.preview=nil else Q.preview=nil end
  kill(Q[k..'root']);kill(Q[k..'overlay']);Q[k..'root']=nil;Q[k..'overlay']=nil;p['_mq4farm'..k]=nil
  say(k..': '..tostring(e))
 end
end,0)
end
local function editing() return rawget(_G,'MW_BP_SCREEN')~=nil end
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
local t=w:AddChild(T(CHATFONT or UIFONT or TALKINGFONT or NUMBERFONT,n or 22,s));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(.98,.91,.95,1);return t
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
local b=w:AddChild(IB('images/hud.xml','equip_slot.tex','equip_slot.tex','equip_slot.tex'));b:SetPosition(x,y,0);b.image:SetTint(.81,.59,.72,.36)
local set=art(b,n,0,0,40,false)
b:SetOnClick(function() if playing() then local ok,err=pcall(fn);if not ok then if k=='farm' then Q.farmmode=0 end;say('Кнопка: '..tostring(err)) end end end);return b,set
end
local ru={seeds='Обычные семена',carrot='Морковь',corn='Кукуруза',potato='Картофель',tomato='Помидор',asparagus='Спаржа',eggplant='Баклажан',pumpkin='Тыква',watermelon='Арбуз',dragonfruit='Питайя',durian='Дуриан',garlic='Чеснок',onion='Лук',pepper='Перец',pomegranate='Гранат'}
local function block(w,x,y,width,height,r,g,b,a)
 local q=w:AddChild(I('images/global.xml','square.tex'));q:SetPosition(x,y,0);q:ScaleToSize(width,height);q:SetTint(r,g,b,a or 1);q:SetClickable(false);return q
end
local function touch(w,label,x,y,width,height,fn)
 local b=w:AddChild(IB('images/global.xml','square.tex','square.tex','square.tex'));b:SetPosition(x,y,0)
 b.image:ScaleToSize(width,height);b.image:SetTint(.35,.23,.34,1)
 if b.SetFocusScale then b:SetFocusScale(1,1,1) end
 local t=text(b,label,0,0,24)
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
 if s:find('No seeds',1,true) then return 'Нет семян: собери или получи у птицы' end
 if s:find('Wait for crops',1,true) then return 'Растёт: уход или новые лунки' end
 if s:find('Prepare clean plots',1,true) then return 'Подготовь чистые грядки' end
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
if not playing() or p._mqpause or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options or p._mqkitchen.guideOpen)) then return nil end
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
local function vec(n)
local c=defs[n].nutrient_consumption or {0,0,0};local sum,zeros=0,0
for i=1,3 do sum=sum+(c[i] or 0);if (c[i] or 0)==0 then zeros=zeros+1 end end
local v={};for i=1,3 do v[i]=(c[i] or 0)>0 and -c[i] or (zeros>0 and sum/zeros or 0) end
return v
end
local function plotstamp(x,z)
 local map=TheWorld.Map;local tx,tz=map:GetTileCoordsAtPoint(x,0,z);local cx,cy,cz=map:GetTileCenterPoint(tx,tz)
 if cx and cz then x,z=cx,cz end
 local a={}
 for _,e in ipairs(TheSim:FindEntities(x,0,z,9,nil,{'INLIMBO'},{'soil','farm_plant','farm_plant_killjoy'})) do
  if e:IsValid() and (e:HasTag('farm_plant') or e:HasTag('farm_plant_killjoy') or (e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK'))) then
   a[#a+1]=tostring(e.GUID)..':'..e.prefab
  end
 end
 table.sort(a);return table.concat(a,',')
end
local seasonnext={autumn='winter',winter='spring',spring='summer',summer='autumn'}
-- A conservative season-boundary estimate; unknown world data is not invented.
local function seasonfit(n,season)
 local d=defs[n];if not d or not d.good_seasons or not d.good_seasons[season] then return false end
 if d.good_seasons[seasonnext[season]] then return true end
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
local function makeplan(scope,onlyL,safe,origin,allowedtiles)
scope=scope or 4
local work=0;local function pulse(n) work=work+n;if work>=1800 then work=0;coroutine.yield() end end
local map=TheWorld.Map;local x,y,z=p.Transform:GetWorldPosition()
local tx,tz=map:GetTileCoordsAtPoint(x,y,z);if origin then tx,tz=origin[1],origin[2] end;local season=TheWorld.state.season
local family=TUNING.FARM_PLANT_SAME_FAMILY_MIN or 4
local maxplants=TUNING.FARM_PLANT_OVERCROWDING_MAX_PLANTS or TUNING.FARM_PANT_OVERCROWDING_MAX_PLANTS or 10
local stocknow=stock();local names={}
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
local tile={id=ix..','..iz,cx=cx,cz=cz,holes={},existing={},counts={},size=0}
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
if not safe or (ex-cx)^2+(ez-cz)^2>.90^2 then tile.holes[#tile.holes+1]={e=e,id=e.GUID,x=ex,z=ez} end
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
local function enumerate(i,total,a,b,c)
pulse(1);if total>capacity then return end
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
balanced=true;local v={};for n,cnt in pairs(counts) do if cnt>0 then v[n]=cnt end end
local risk=0;for k=1,3 do risk=risk+math.max(0,demand[k]-(TUNING.STARTING_NUTRIENTS_MIN or 20)) end
candidates[#candidates+1]={counts=v,score=jobs*100-types*12-risk*3+(v.potato and v.tomato and total==8 and types==2 and 8 or 0),total=total,demand=demand,risk=risk}
return
end
local n=available[i];local lim=seedlimit[n];local v=vectors[n]
for count=lim.lo,math.min(lim.hi,capacity-total) do
if (not onlyL or count==0 or count==4) and (count==0 or count*#tiles>=(defs[n].family_min_count or family)) then
counts[n]=count;enumerate(i+1,total+count,a+v[1]*count,b+v[2]*count,c+v[3]*count)
end
end
counts[n]=nil
end
enumerate(1,0,0,0,0)
local function signature(c)
local v={};for n,qty in pairs(c.counts) do v[#v+1]=n..':'..qty end
table.sort(v);return table.concat(v,',')
end
for _,c in ipairs(candidates) do c.signature=signature(c) end
table.sort(candidates,function(a,b) if a.score~=b.score then return a.score>b.score end return a.signature<b.signature end)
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
for _,candidate in ipairs(candidates) do
if tries>=16000 or (best and candidate.score<=best.score) then break end
local plan
for sort=1,36 do
for order=1,4 do tries=tries+1;plan=layout(candidate,order,sort);if plan then break end end
if plan then break end
end
if plan then best=plan;break end
end
end
end
end
if best then return best end
return nil,tries>=16000 and 'Try simpler ratios' or not foundtiles and 'Prepare clean plots' or balanced and (layoutwhy or 'Layout blocked: incompatible crop pattern') or 'Need matching in-season seeds; try fewer tiles'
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
  return n=='seeds' or n:match('_seeds$')~=nil or n=='farm_plow_item' or n=='farm_hoe' or n=='golden_farm_hoe' or n=='wateringcan' or n=='premiumwateringcan' or e:HasTag('farmtiller')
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
local w=panel(225,120)
local style=rawget(_G,"MQ4_THEME_CARD");if style then pcall(style,w,0,0,248,99) end
local t=text(w,'Готово',0,-32,23)
if t.SetRegionSize then t:SetRegionSize(244,31);t:SetHAlign(ANCHOR_MIDDLE) end
local mode=0;local modes={'Стоп','Уход','Урожай','Посадка','Посадка'}
local choice=1
-- 4+4 reserves the centre of every 3x3 tile, regardless of inventory count.
-- No watering mode, no separate farm options screen.
local choices={{4,'Умный',false,'gardeneerhat',nil,'smart'},{4,'Сем. +',false,'garlic_seeds',nil,'nursery'},{4,'4+4',true,'potato_seeds'},{4,'Баланс',false,'gardeneerhat'},{3,'Вид',false,'carrot_seeds'},{3,'Семена',false,'seeds','seeds'},{1,'Уход',false,'gardeneerhat'},{2,'Сбор',false,'pumpkin'}}
local sizechoice=1;local sizes={4,2,1};local scope=4;Q.smartscope=4
local pending,seedname,plan,manualtile,search,worktiles,searchkey;local attempts={};local watered={};local tilled={};local ripeSince={};local tillpending;local nextCare=0;local nextPlan=0;local planted=0;local returnnext=0
local expanded=false;Q.farmoptions=false
local selectmode,reset,startstop
local b,set=button(w,'potato_seeds',-85,18,function()
 if not playing() or mode>0 or not selectmode then return end
 choice=choice%#choices+1;reset();selectmode()
end)
local heading=text(w,'Умный',-85,-8,19)
local area,sizetext=touch(w,'4',-10,15,62,54,function()
 if mode>0 or not selectmode then return end
 sizechoice=sizechoice%#sizes+1;reset();selectmode()
end)
local go,gotext=touch(w,'ПУСК',75,15,92,54,function() if startstop then startstop() end end)
area.image:SetTint(.35,.23,.34,.50);go.image:SetTint(.35,.23,.34,.55)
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
 rawSet(self,short)
 if not mode or mode==0 then
  if short~=msg and lastChat~=msg then lastChat=msg;say(msg) end
 end
end
reset=function()
pending=nil;attempts={};watered={};tilled={};ripeSince={};tillpending=nil;nextCare=0;Q.smartidle=nil;nextPlan=0;Q.smartwarning=nil;seedname=nil;plan=nil;search=nil;searchkey=nil;manualtile=nil;worktiles=nil;planted=0;returnnext=0;Q.farmWait=nil;Q.smartplan=nil;Q.preview=nil
end
local function finish(message,keepplan)
mode=0;Q.farmmode=0;Q.smartidle=nil;Q.farmWait=nil;pending=nil;search=nil;searchkey=nil;worktiles=nil;gotext:SetString('ПУСК');gotext:SetColour(.70,.93,.76,1);t:SetString(message)
if keepplan and plan then plan.completedstamp=(function() local x,y,z=p.Transform:GetWorldPosition();return plotstamp(x,z) end)();Q.preview=nil
else plan=nil;Q.smartplan=nil;Q.preview=nil end
end
selectmode=function()
local o=choices[choice];scope=sizes[sizechoice];Q.smartscope=scope;Q.smartpair=o[3];Q.preview=nil
heading:SetString(o[2]);t:SetString('Готово к запуску')
set(o[4]);sizetext:SetString(tostring(scope)..'т');gotext:SetString('ПУСК');gotext:SetColour(.70,.93,.76,1);Q.smartmode=o[1];Q.randomseeds=o[5]=='seeds'
end
startstop=function()
if editing() or TheFrontEnd:GetActiveScreen()~=p.HUD then return end
if mode>0 then mode=0;Q.farmmode=0;reset();selectmode();t:SetString('Стоп');return end
if p._mqpause then t:SetString('Сними общую паузу в меню');return end
if (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options or p._mqkitchen.guideOpen)) then t:SetString('Сначала закончи готовку');return end
local o=choices[choice];scope=sizes[sizechoice];Q.smartscope=scope;Q.smartpair=o[3]
local chosen=selected();reset();mode=o[1];Q.farmmode=mode;Q.smartidle=nil;Q.tilling=false
if mode==3 then seedname=o[5];if not seedname and chosen and chosen:IsValid() and chosen.prefab:match('_seeds$') then seedname=chosen.prefab end end
Q.farmoptions=false;t:SetString('Запуск...');gotext:SetString('СТОП');gotext:SetColour(1,.57,.65,1)
if mode>0 then local x,y,z=p.Transform:GetWorldPosition();local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);manualtile=tx..','..tz;if TheWorld.Map:GetTileAtPoint(x,y,z)~=WORLD_TILES.FARMING_SOIL then finish('Встань на грядку');return end end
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
 if not list and scope>=2 then list=chooseplots(anchor,2) end
 return list or chooseplots(anchor,1)
end
local function nurseryplan(anchor,scope,rareonly,preferrare,locked)
local tiles=locked or smartplots(anchor,scope);if not tiles then return nil,'Prepare clean plots' end
 local season=TheWorld.state.season;local st=stock();local map=TheWorld.Map
 local choices={};local safeCount=0;local heldCount=0
 for n,c in pairs(st) do
  if n~='seeds' and c>0 then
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
   if x~=y then return x>y end
   return a<b
  end)
 end
 sortchoices()
 local jobs,expected,required,ids,desc={}, {}, {}, {}, {}
 local occupied=0;local maxplants=math.min(8,TUNING.FARM_PLANT_OVERCROWDING_MAX_PLANTS or TUNING.FARM_PANT_OVERCROWDING_MAX_PLANTS or 10)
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
      if (x-tile.x)^2+(z-tile.z)^2>.90^2 then holes[#holes+1]={e=e,id=e.GUID,x=x,z=z} end
     end
    end
   end
  end
  if #plants>0 or blocked then occupied=occupied+1 end
  if not blocked and #holes>0 and #plants<maxplants then
   local n=nil
   if only then
    if seasonfit(only,season) and (st[only] or 0)>0 and (not rareonly or st[only]<4) and #plants<4 then n=only end
   else
    sortchoices()
    for _,v in ipairs(choices) do if (st[v] or 0)>0 then n=v;break end end
if not n and not rareonly and (st.seeds or 0)>0 then n='seeds' end
   end
   if n then
    local function distance(h)
     local d=(h.x-tile.x)^2+(h.z-tile.z)^2
     if #plants>0 then d=math.huge;for _,a in ipairs(plants) do d=math.min(d,(a.x-h.x)^2+(a.z-h.z)^2) end end
     return d
    end
    table.sort(holes,function(a,b) local x,y=distance(a),distance(b);if x~=y then return x<y end;if a.x~=b.x then return a.x<b.x end;return a.z<b.z end)
    local limit=math.min(#holes,maxplants-#plants,st[n] or 0)
    if only then limit=math.min(limit,4-#plants) end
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
  if safeCount==0 and (st.seeds or 0)==0 then return nil,'No seeds' end
  return nil,occupied>0 and 'Wait for crops or prepare clean plots' or 'Prepare clean plots'
 end
 local count=0;for _ in pairs(ids) do count=count+1 end
 return {jobs=jobs,done={},season=season,description=table.concat(desc,' + '),totaldescription=table.concat(desc,' + '),perTile=0,required=required,unused=0,tile=anchor,tiles=ids,scope=count,score=0,shape='Семенной участок',expected=expected,nursery=true}
end
local function smartplan(anchor,scope,kind,locked)
if kind=='nursery' then return nurseryplan(anchor,scope,false,true,locked) end
 -- Rare stock gets a dedicated family plot before bulk planting.
local rare=nurseryplan(anchor,scope,true,true,locked)
 if rare then return rare end
local tiles=locked or smartplots(anchor,scope) or {};local permitted={};local origins={}
 for _,tile in ipairs(tiles) do
  permitted[tile.id]=true
  local aa,bb=tile.id:match('^(%-?%d+),(%-?%d+)$');origins[#origins+1]={tonumber(aa),tonumber(bb)}
 end
 local sizes=scope==4 and {4,2,1} or scope==2 and {2,1} or {1}
 for _,n in ipairs(sizes) do
  if n<=#tiles then
   for _,o in ipairs(origins) do local pl=makeplan(n,true,true,o,permitted);if pl then return pl end end
   for _,o in ipairs(origins) do local pl=makeplan(n,false,true,o,permitted);if pl then return pl end end
  end
 end
return nurseryplan(anchor,scope,false,false,locked)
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
     if e:HasTag('farm_plant_killjoy') then return false end
     actual[#actual+1]={x=x,z=z,crop=cropof(e)}
    end
   end
  end
 end
 local seen={}
 for _,a in ipairs(actual) do
  local hit,best
  for i,q in ipairs(pl.expected) do
   local d=(q.x-a.x)^2+(q.z-a.z)^2
   if not seen[i] and (q.crop==a.crop or (q.crop=='seeds' and q.id)) and d<=.30^2 and (not best or d<best) then hit,best=i,d end
  end
  if not hit then return false end
  seen[hit]=true
 end
 for i,q in ipairs(pl.expected) do
  if q.id then
   if seen[i] then
    if not q.e:IsValid() or not q.e:HasTag('soil') or q.e:HasTag('NOBLOCK') then pl.done[q.id]=true
    else return false end
   elseif pl.done[q.id] or not q.e:IsValid() or not q.e:HasTag('soil') or q.e:HasTag('NOCLICK') or q.e:HasTag('NOBLOCK') then return false end
  elseif not seen[i] then return false end
 end
 return true
end
local function confirmed(q)
if q.mode==1 then return not q.e:IsValid() or not q.e:HasTag('tendable_farmplant')
elseif q.mode==2 then return not harvestable(q.e)
elseif q.mode==3 or q.mode==4 then
if q.e:IsValid() and q.e:HasTag('soil') and not q.e:HasTag('NOBLOCK') then return false end
for _,e in ipairs(TheSim:FindEntities(q.x,0,q.z,.35,nil,{'INLIMBO'},{'farm_plant','farm_plant_randomseed'})) do
 if e:IsValid() and (q.crop=='seeds' and (e.prefab=='farm_plant_randomseed' or cropof(e)) or e.prefab=='farm_plant_'..q.crop) then return true end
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
-- Smart work pass: care first, harvest only fully grown families, water only
-- with an equipped can and a readable dry-soil signal. No item spawning.
local function smartcare(pc,inv,tiles,now)
 local x,y,z=p.Transform:GetWorldPosition();local map=TheWorld.Map
 local permitted={};for _,q in ipairs(tiles) do permitted[q.id]=true end
 local list={};local weed,rot,ready,giant=0,0,0,0;local ripeSeen={}
 for _,e in ipairs(TheSim:FindEntities(x,y,z,16,nil,{'INLIMBO','NOCLICK','burning','fire','smolder'},{'farm_plant','farm_plant_killjoy'})) do
  if e:IsValid() then
   local ex,ey,ez=e.Transform:GetWorldPosition();local ix,iz=map:GetTileCoordsAtPoint(ex,ey,ez)
   if e:HasTag('farm_plant') then
    local st; if e.GetResearchStage then local ok,v=pcall(e.GetResearchStage,e);if ok then st=v end end
    list[#list+1]={e=e,crop=cropof(e),x=ex,z=ez,stage=st,inside=permitted[ix..','..iz]}
    if permitted[ix..','..iz] then
     if e:HasTag('farm_plant_killjoy') then weed=weed+1 end
     if type(st)=='number' and st>=7 then rot=rot+1 elseif st==6 then giant=giant+1 end
    end
   elseif permitted[ix..','..iz] and e:HasTag('farm_plant_killjoy') then weed=weed+1 end
  end
 end
 local best,bestd,bestmode
 for _,q in ipairs(list) do
  local e=q.e;local d=p:GetDistanceSqToInst(e)
  if q.inside and harvestable(e) then ripeSeen[e.GUID]=true end
  if q.inside and not e:HasTag('farm_plant_killjoy') and d<=36 and allowed(e.GUID,now) and (not attempts[e.GUID] or attempts[e.GUID].n<3) then
   local m
   if e:HasTag('tendable_farmplant') then m=1
   elseif harvestable(e) and not inv:IsFull() then
    local familyReady=true;ripeSince[e.GUID]=ripeSince[e.GUID] or now
    for _,a in ipairs(list) do
     if a.inside and q.crop and a.crop==q.crop and a.e~=e and (a.x-q.x)^2+(a.z-q.z)^2<=16 and not harvestable(a.e) and not (type(a.stage)=='number' and a.stage>=7) then familyReady=false;break end
    end
    if familyReady or now-ripeSince[e.GUID]>=(TUNING.TOTAL_DAY_TIME or 480)*.5 then m=2 else ready=ready+1 end
   end
   if m then
    local a=pc:GetActionButtonAction(e)
    if a and a.target==e and ((m==1 and a.action==ACTIONS.INTERACT_WITH) or (m==2 and (a.action==ACTIONS.PICK or a.action==ACTIONS.HARVEST))) then
     if not best or m<bestmode or (m==bestmode and d<bestd) then best,bestd,bestmode=a,d,m end
    end
   end
  end
 end
 for id in pairs(ripeSince) do if not ripeSeen[id] then ripeSince[id]=nil end end
 if best then
  if actionbutton(pc,best) then pending={mode=bestmode,e=best.target,id=best.target.GUID,deadline=now+5};t:SetString(bestmode==1 and 'Уход за растениями' or 'Собираю урожай');return true end
 end
 local held=inv:GetEquippedItem(EQUIPSLOTS.HANDS)
 local manager=TheWorld.components and TheWorld.components.farming_manager
 if held and (held.prefab=='wateringcan' or held.prefab=='premiumwateringcan') and manager and manager.IsSoilMoistAtPoint and ACTIONS.POUR_WATER_GROUNDTILE then
  for _,q in ipairs(tiles) do
   local growing=false
   for _,a in ipairs(list) do if a.inside and (a.x-q.x)^2+(a.z-q.z)^2<8 and not harvestable(a.e) and not a.e:HasTag('farm_plant_killjoy') then growing=true;break end end
   if growing and (q.x-x)^2+(q.z-z)^2<=36 and now>=(watered[q.id] or 0) then
    local ok,moist=pcall(manager.IsSoilMoistAtPoint,manager,q.x,0,q.z)
    if ok and moist==false then
     watered[q.id]=now+15
     if pointaction(pc,q.x,q.z,ACTIONS.POUR_WATER_GROUNDTILE) then t:SetString('Поливаю грядку');return true end
    end
   end
  end
 end
 Q.smartwarning=weed+rot>0 and ('Сорняки/гниль: '..(weed+rot)) or giant>0 and 'Гиганты: нужен молот' or ready>0 and 'Жду созревания семьи' or (inv:IsFull() and 'Инвентарь заполнен' or nil)
 return false
end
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
  if moundat(tillpending.x,tillpending.z) then tillpending=nil
  elseif now<tillpending.deadline then return true
  else tillpending=nil end
 end
 local st=stock();local useful=(st.seeds or 0)>0
 for n,c in pairs(st) do if n~='seeds' and c>0 and seasonfit(n,TheWorld.state.season) then useful=true;break end end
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
      if e:HasTag('farm_plant_killjoy') or e:HasTag('farm_plant') then blocked=true
      elseif e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK') then count=count+1 end
     end
    end
   end
   if not blocked and count<9 then
    for j=-1,1 do for i=-1,1 do
     local px,pz=tile.x+i*spacing,tile.z+j*spacing
     local id=tile.id..':'..i..':'..j;local attempt=tilled[id] or {n=0,next=0}
     local d=(px-x)^2+(pz-z)^2
     if d<=36 and attempt.n<3 and now>=attempt.next and not moundat(px,pz) and map:CanTillSoilAtPoint(px,0,pz) and (not dist or d<dist) then
      best,dist={x=px,z=pz,id=id},d
     end
    end end
   end
  end
 end
 if best then
  local attempt=tilled[best.id] or {n=0};attempt.n=attempt.n+1;attempt.next=now+3;tilled[best.id]=attempt
  if pointaction(pc,best.x,best.z,ACTIONS.TILL) then
   best.deadline=now+7;tillpending=best;t:SetString('Готовлю лунки 3×3');return true
  end
 end
 return false
end
local nextVis=0;local near,visible=false,false
show(w,false)
tick(.30,function()
local x,y,z=p.Transform:GetWorldPosition()
if mode>0 and Q.farmmode==0 then mode=0;reset();selectmode() end
if not playing() then
if pending then pending.deadline=GetTime()+9 end
 if p:HasTag('playerghost') then if mode>0 then finish('Персонаж погиб') end;show(w,false) elseif editing() then show(w,visible) end
 return
end
local now=GetTime()
if now>=nextVis then
 nextVis=now+.65;near,visible=gardenContext(near);show(w,visible)
end
if mode==0 then Q.farmWait=nil;Q.smartidle=nil;return end
-- Walking away should not keep the farm job armed indefinitely.
if not near then
 if pending and not confirmed(pending) and now<pending.deadline then return end
 finish('Вне огорода');return
end

if p._mqpause or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options or p._mqkitchen.guideOpen)) then if pending then pending.deadline=GetTime()+9 end;if p._mqpause then t:SetString('Общая пауза') end;return end
if mode==3 and not seedname then local i=selected();if isseed(i) and i.prefab~='seeds' then seedname=i.prefab end end
local now=GetTime()
if pending then
Q.smartidle=nil
if confirmed(pending) then
attempts[pending.id]=nil
if pending.mode==4 and plan then plan.done[pending.id]=true elseif pending.mode==3 then planted=planted+1 end
pending=nil
elseif now<pending.deadline then return
else
local id,pm=pending.id,pending.mode;record(id,now);pending=nil
if (pm==4 or pm==3) and attempts[id] and attempts[id].n>=3 then finish('Нет ответа. Нажми ПУСК');return end
end
end
local pc,inv=idle(mode==3 or mode==4);if not pc then return end
if mode==3 or mode==4 then
local i=inv:GetActiveItem()
if i then
if not isseed(i) then t:SetString('Убери предмет из руки');return end
if mode==3 and not seedname and i.prefab~='seeds' then seedname=i.prefab end
if now>=returnnext then inv:ReturnActiveItem();returnnext=now+1.5 end;t:SetString('Возвращаю семена в сумку');return
end
end
if mode==2 and inv:IsFull() then t:SetString('Инвентарь заполнен');return end
local smartkind=choices[choice][6]
if mode==4 and smartkind then
 worktiles=worktiles or smartplots(manualtile,scope)
 if not worktiles then finish('Подготовь грядки');return end
 local close=false
 for _,q in ipairs(worktiles) do if (q.x-x)^2+(q.z-z)^2<=64 then close=true end end
 if not close then finish('Вне выбранного огорода');return end
 if not plan and not search then
  Q.smartidle=nil
  if now>=nextCare then
   nextCare=now+.65
   if smartcare(pc,inv,worktiles,now) then nextPlan=0;return end
  end
  if smarttill(pc,inv,worktiles,now) then nextPlan=0;return end
  if now<nextPlan then Q.smartidle=true;return end
 end
end
if mode~=4 then
 worktiles=worktiles or chooseplots(manualtile,scope)
 if not worktiles then finish('Нужно '..scope..' соседних грядок');return end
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
local sig=anchor..':'..TheWorld.state.season..':'..plotstamp(sx,sz);local st=stock();local names={};for n in pairs(st) do names[#names+1]=n end;table.sort(names);for _,n in ipairs(names) do sig=sig..':'..n..'='..st[n] end
if searchkey~=sig then search=nil;searchkey=sig end
search=search or coroutine.create(function() if smartkind then return smartplan(manualtile,scope,smartkind,worktiles) end;return makeplan(scope,choices[choice][3]) end)
local ok,result,why=coroutine.resume(search)
if not ok then error(result) end
if coroutine.status(search)~='dead' then t:SetString('Подбираю схему...');return end
search=nil;plan=result;Q.smartplan=plan
if not plan then
 if smartkind then nextPlan=now+6;Q.smartidle=true;t:SetString(Q.smartwarning or reasonru(why));return end
 finish(reasonru(why));return
end
if smartkind then Q.smartidle=nil;say((plan.nursery and 'Семенной участок: ' or 'Схема: ')..plan.totaldescription..' | '..plan.scope..' т.') end
end
if plan.season~=TheWorld.state.season then
 local season=TheWorld.state.season;for _,job in ipairs(plan.jobs) do if not plan.done[job.id] and job.crop~='seeds' and not defs[job.crop].good_seasons[season] then if smartkind then plan=nil;Q.smartplan=nil;search=nil;searchkey=nil;nextPlan=now+1;t:SetString('Новый сезон: новый план');return end;finish('Сезон сменился: '..name(job.crop));return end end
 plan.season=season
end
local px,pz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);if not smartkind and not plan.tiles[px..','..pz] then t:SetString('Вернись на выбранные грядки');return end
if not validateplan(plan) then if smartkind then plan=nil;Q.smartplan=nil;search=nil;searchkey=nil;nextPlan=now+1;t:SetString('Пересчитываю грядку');return end;finish('Грядка изменилась');return end
local remaining={};for _,job in ipairs(plan.jobs) do if not plan.done[job.id] then remaining[job.crop]=(remaining[job.crop] or 0)+1 end end
local available=stock();for n,c in pairs(remaining) do if (available[n] or 0)<c then if smartkind then plan=nil;Q.smartplan=nil;search=nil;searchkey=nil;nextPlan=now+1;t:SetString('Семена изменились');return end;t:SetString('Нужно: '..name(n)..' x'..c);return end end
local bestd
for _,job in ipairs(plan.jobs) do
local e=job.e
if not plan.done[job.id] and e:IsValid() and e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK') and allowed(job.id,now) then
local i=getseed(job.crop=='seeds' and 'seeds' or job.crop..'_seeds')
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
 say('Посажено: '..done..'/'..#plan.jobs..'. Продолжаю уход.')
 plan=nil;Q.smartplan=nil;search=nil;searchkey=nil;nextPlan=now+2;Q.farmWait=nil;t:SetString('Посадка готова');return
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
if not soil then t:SetString('Подойди ближе / ожидание');return end
end
local sx,sy,sz=soil.Transform:GetWorldPosition();local sid=soil.GUID;local crop=seed.prefab:match('^(.-)_seeds$') or 'seeds'
if plant(pc,seed,soil) then
Q.farmWait=nil;pending={mode=mode,e=soil,id=sid,x=sx,z=sz,crop=crop,deadline=now+9};local done=0;if plan then for _ in pairs(plan.done) do done=done+1 end end;t:SetString((mode==4 and (done..'/'..#plan.jobs..' ') or ('Посадка '..planted..' '))..name(crop))
else record(sid,now);t:SetString('Посадка не удалась');if attempts[sid].n>=3 then finish('Посадка заблокирована') end end
return
end

local best,dist
local map=TheWorld.Map;local tx,tz=map:GetTileCoordsAtPoint(x,y,z)
local closeToPlot=false
for _,q in ipairs(worktiles or {}) do if map:GetTileAtPoint(q.x,0,q.z)~=WORLD_TILES.FARMING_SOIL then finish('Грядка изменилась');return end;if (q.x-x)^2+(q.z-z)^2<=36 then closeToPlot=true end end
if not closeToPlot then t:SetString('Вернись на выбранные грядки');return end
local near=TheSim:FindEntities(x,y,z,16,nil,{'INLIMBO','NOCLICK','burning','fire','smolder'},{'farm_plant'})
local waiting,actionable=0,0
local permitted={};for _,q in ipairs(worktiles or {}) do permitted[q.id]=true end
for _,e in ipairs(near) do
if e:IsValid() then
local ex,ey,ez=e.Transform:GetWorldPosition();local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(ex,ey,ez)
if permitted[tx..','..tz] then
local act
if (mode==1 and e:HasTag('tendable_farmplant')) or (mode==2 and harvestable(e)) then
waiting=waiting+1
if not attempts[e.GUID] or attempts[e.GUID].n<3 then actionable=actionable+1 end
if allowed(e.GUID,now) and (not attempts[e.GUID] or attempts[e.GUID].n<3) and p:GetDistanceSqToInst(e)<=36 then
local a=pc:GetActionButtonAction(e)
if a and a.target==e and ((mode==1 and a.action==ACTIONS.INTERACT_WITH) or (mode==2 and (a.action==ACTIONS.PICK or a.action==ACTIONS.HARVEST))) then act=a else record(e.GUID,now) end
end
end
if act then local d=p:GetDistanceSqToInst(e);if not dist or d<dist then best,dist=act,d end end
end
end
end
if not best then
 if waiting==0 then finish(mode==1 and 'Уход завершён' or 'Сбор завершён');return end
 if actionable==0 then finish('Нет ответа: проверь грядку');return end
 t:SetString('Подойди / ожидание');return
end
local e=best.target
local sent=actionbutton(pc,best)
if sent then pending={mode=mode,e=e,id=e.GUID,deadline=now+5};t:SetString(modes[mode+1])
else record(e.GUID,now) end
end)

elseif k=='crop' then
-- Compact field journal. Uses the same local game definitions as the planner.
-- No automatic actions or season changes, no server requests.
local w=panel(425,115)
local style=rawget(_G,"MQ4_THEME_CARD");if style then pcall(style,w,0,0,246,89) end
local state=TheWorld.state
local seasonru={autumn='Осень',winter='Зима',spring='Весна',summer='Лето'}
local seasonshort={autumn='Ос',winter='Зи',spring='Ве',summer='Ле'}
local nextseason={autumn='winter',winter='spring',spring='summer',summer='autumn'}
local seasons={'autumn','winter','spring','summer'}
local names={};for n,d in pairs(defs) do if n~='randomseed' and d.good_seasons and d.grow_time then names[#names+1]=n end end;table.sort(names)
local view=1;local chosen=1;local expanded=false;local candidates={};local nextread=0;local nextcontext=0;local near,visible=false,false;Q.journalSelected=nil
local title=text(w,'Огород',0,17,23);local info=text(w,'',-12,-18,21)
if title.SetRegionSize then title:SetRegionSize(142,30);info:SetRegionSize(190,30);title:SetHAlign(ANCHOR_MIDDLE);info:SetHAlign(ANCHOR_MIDDLE) end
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
 local f=d.good_seasons[season] and .5 or 1
 return a*f/day,b*f/day
end
local function risk(n,season)
 local d=defs[n];local a,b=bounds(n,season)
 if not d or not d.good_seasons[season] then return 'Не сезон',2,a,b end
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
local details=w:AddChild(W('FarmJournalDetail'));details:SetPosition(0,107,0);details:Hide()
block(details,0,0,312,124,.12,.08,.14,.87)
local line1=text(details,'',0,40,22);local line2=text(details,'',0,13,20);local line3=text(details,'',0,-14,20);local line4=text(details,'',0,-42,19)
for _,q in ipairs({line1,line2,line3,line4}) do if q.SetRegionSize then q:SetRegionSize(306,29);q:SetHAlign(ANCHOR_MIDDLE) end end
local icon,set=button(w,'gardeneerhat',-92,19,function()
 if not playing() then return end
 view=view%3+1;chosen=1;nextread=0
end)
local nextbtn,nt=touch(w,'›',94,18,42,43,function()
 if view==1 then view=2;chosen=1 else chosen=chosen%math.max(1,#candidates)+1 end
 nextread=0
end)
local more,mt
more,mt=touch(w,'+',98,-22,42,35,function()
 if not mt or not valid(details) then return end
 expanded=not expanded;mt:SetString(expanded and '−' or '+')
 if expanded then details:Show() else details:Hide() end
 nextread=0
end)
more.image:SetTint(.35,.23,.34,.42);nextbtn.image:SetTint(.35,.23,.34,.42)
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
 local nexts=view==3 and nextseason[season] or season
 candidates={};local inv=stock()
 for _,n in ipairs(names) do if defs[n].good_seasons[nexts] then candidates[#candidates+1]=n end end
 table.sort(candidates,function(a,b) local x,y=inv[a] or 0,inv[b] or 0;if (x>0)~=(y>0) then return x>0 end;return a<b end)
 local sel=selected();local selectedName=sel and sel.prefab:match('^(.-)_seeds$')
 if view==2 and selectedName and defs[selectedName] and defs[selectedName].grow_time then
  local idx;for j,n in ipairs(candidates) do if n==selectedName then idx=j;break end end
  if not idx then candidates[#candidates+1]=selectedName;idx=#candidates end
  if Q.journalSelected~=selectedName then chosen=idx;Q.journalSelected=selectedName end
 elseif not selectedName then Q.journalSelected=nil end
 chosen=math.max(1,math.min(chosen,#candidates));local n=candidates[chosen]
 if not n then drawicon('seeds');title:SetString('Нет данных');info:SetString('Сезон неизвестен');for _,q in ipairs({line1,line2,line3,line4}) do q:SetString('') end;return end
 drawicon(n..'_seeds');title:SetString(name(n)..' '..chosen..'/'..#candidates)
 local status,code,a,b=risk(n,nexts)
 if view==3 then status='Далее: '..(seasonru[nexts] or '?');code=0 end
 info:SetString(status);if code==2 then info:SetColour(1,.50,.40,1) elseif code==1 then info:SetColour(1,.77,.40,1) else info:SetColour(.70,.93,.76,1) end
 local ss={};for _,q in ipairs(seasons) do if defs[n].good_seasons[q] then ss[#ss+1]=seasonshort[q] end end
 line1:SetString('Семена '..(inv[n] or 0)..' • '..table.concat(ss,' / '))
 line2:SetString(a and ('Рост '..shortdays(a)..'–'..shortdays(b)..' д света') or 'Время неизвестно')
 local best;local v=vec(n)
 for _,other in ipairs(candidates) do if other~=n then local u=vec(other);if defs[n].good_seasons[nexts] and math.abs(v[1]+u[1])<.001 and math.abs(v[2]+u[2])<.001 and math.abs(v[3]+u[3])<.001 and defs[other].good_seasons[nexts] then if not best or (inv[other] or 0)>(inv[best] or 0) then best=other end end end end
 line3:SetString(best and ('4+4: '..name(best)) or 'Авто: подбор сочетаний')
 line4:SetString(view==3 and 'Если сезоны идут по порядку' or (left and ('До смены ~'..shortdays(left)..' д') or 'Смена сезона: ?'))
end
show(w,false)
tick(.40,function()
 if not playing() then
  if expanded then expanded=false;details:Hide();if mt then mt:SetString('+') end end
  if p:HasTag('playerghost') then show(w,false) elseif editing() then show(w,visible) end
  return
 end
 local now=GetTime()
 if now>=nextcontext then
  nextcontext=now+.65
  local old=visible;near,visible=gardenContext(near);show(w,visible)
  if visible and not old then nextread=0 end
 end
 if not visible then
  if expanded then expanded=false;details:Hide();if mt then mt:SetString('+') end end
  return
 end
 if now<nextread then return end;nextread=now+1.25
 refresh()
end)
else error('Unknown farm feature '..tostring(k)) end
say(k..' enabled v1.8.8 R28 (Local)')
end
