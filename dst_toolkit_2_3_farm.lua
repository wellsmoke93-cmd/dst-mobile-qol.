-- DST Toolkit 2.3 / native module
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
 return p._tkWarehouse and p._tkWarehouse.active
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
return function(k,on)
local p=assert(ThePlayer,'Enter world first');local Q=p._mq7 or {};p._mq7=Q
local W=require('widgets/widget');local I=require('widgets/image');local T=require('widgets/text');local IB=require('widgets/imagebutton')
local function say(s) if s:match(' enabled') or s:match(' off$') then return end;Networking_SystemMessage('Огород: '..s) end
local function valid(w) return w and w.inst and w.inst:IsValid() end
local function kill(w) if valid(w) then w:Kill() end end
local function stop(key) if Q[key] then Q[key]:Cancel();Q[key]=nil end end
local function clear()
stop(k..'task');kill(Q[k..'root']);kill(Q[k..'overlay']);Q[k..'root']=nil;Q[k..'overlay']=nil;p['_mq4farm'..k]=nil
end
local function tick(dt,fn)
stop(k..'task');Q[k..'task']=p:DoPeriodicTask(dt,function()
 local ok,e=pcall(fn)
 if not ok then
  stop(k..'task')
  if k=='farm' then Q.farmmode=0;Q.smartplan=nil;Q.farmoptions=false else Q.preview=nil end
  kill(Q[k..'root']);kill(Q[k..'overlay']);Q[k..'root']=nil;Q[k..'overlay']=nil;p['_mq4farm'..k]=nil
  local report=rawget(_G,'TK_REPORT');if report then report(k,e) else say(k..': '..tostring(e)) end
 end
end,0)
end
local function editing() return rawget(_G,'MW_BP_SCREEN')~=nil end
local function playing() return TheFrontEnd:GetActiveScreen()==p.HUD and not p:HasTag('playerghost') and not editing() end
local function show(w,v) w._mq4present=not not v;if v or editing() then w:Show() else w:Hide() end end
local function register(w,key)
p[key]=w;w.MW_bs=1
TheSim:GetPersistentString('mw_bp_pos',function(ok,s)
if not ok or not s or p[key]~=w or not valid(w) then return end
for l in s:gmatch('[^\n]+') do local n,x,y=l:match('^([^=]+)=([%-%d%.]+),([%-%d%.]+)$');if n==key and tonumber(x) and tonumber(y) then w:SetPosition(tonumber(x),tonumber(y),0);break end end
end)
TheSim:GetPersistentString('mw_bp_mult',function(ok,s)
if not ok or not s or p[key]~=w or not valid(w) then return end
for l in s:gmatch('[^\n]+') do local n,m=l:match('^([^=]+)=([%d%.]+)$');if n==key and tonumber(m) then m=math.max(.4,math.min(2.5,tonumber(m)));w.MW_mult=m;w:SetScale(m,m,m);break end end
end)
end
local function panel(x,y,anchor)
local r=p.HUD:AddChild(W('Farm'..k..'Anchor'));r:SetHAnchor(anchor or ANCHOR_LEFT);r:SetVAnchor(ANCHOR_BOTTOM);r:SetPosition(0,0,0);Q[k..'root']=r
local w=r:AddChild(W('Farm'..k));w:SetPosition(x,y,0);tkmark(w,r);register(w,'_mq4farm'..k);return w
end
local function text(w,s,x,y,n)
local t=w:AddChild(T(CHATFONT or UIFONT or TALKINGFONT or NUMBERFONT,n or 22,s));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(.97,.91,.77,1);return t
end
local function art(w,n,x,y,size,slot)
if slot then local bg=w:AddChild(I('images/hud.xml','equip_slot.tex'));bg:ScaleToSize(size+10,size+10);bg:SetPosition(x,y,0);bg:SetClickable(false);tktint(w,bg,1,1,1,.55,'panel') end
local bind=rawget(_G,'MQ4_ICON_BIND')
 if bind then return bind(w,n,x,y,size) end
 local t=w:AddChild(T(NUMBERFONT,15,''));t:SetPosition(x,y,0);t:SetClickable(false)
 local function set(v) t:SetString(v and v:sub(1,4):upper() or '') end
 set(n);return set
end
local function button(w,n,x,y,fn)
local b=w:AddChild(IB('images/hud.xml','equip_slot.tex','equip_slot.tex','equip_slot.tex'));b:SetPosition(x,y,0);tkfixed(b);tkchild(w,b);tktint(w,b.image,.88,.75,.49,.82,'button')
local set=art(b,n,0,0,40,false)
b:SetOnClick(function() if not editing() then fn() end end);return b,set
end
local ru={seeds='Обычные семена',carrot='Морковь',corn='Кукуруза',potato='Картофель',tomato='Помидор',asparagus='Спаржа',eggplant='Баклажан',pumpkin='Тыква',watermelon='Арбуз',dragonfruit='Питайя',durian='Дуриан',garlic='Чеснок',onion='Лук',pepper='Перец',pomegranate='Гранат'}
local function block(w,x,y,width,height,r,g,b,a)
 local q=w:AddChild(I('images/global.xml','square.tex'));q:SetPosition(x,y,0);q:ScaleToSize(width,height);tktint(w,q,r,g,b,a or 1,'panel');q:SetClickable(false);return q
end
local function touch(w,label,x,y,width,height,fn)
 local b=tkbutton(w,IB,width,height,'row');b:SetPosition(x,y,0);tkchild(w,b);tktint(w,b.image,b._tkNativeTexture and 1 or .30,b._tkNativeTexture and 1 or .22,b._tkNativeTexture and 1 or .14,.90,'button')
 local t=text(b,label,0,0,24)
 b:SetOnClick(function() if not editing() and TheFrontEnd:GetActiveScreen()==p.HUD then fn() end end)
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
if not playing() or manualbusy(p) or warehousebusy(p) or p._mqpause or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) then return nil end
local pc=p.components.playercontroller;local inv=inventory()
if not pc or not inv or not pc:IsEnabled() or pc:IsBusy() or pc:IsDoingOrWorking() or pc.directwalking or pc.dragwalking or p:HasTag("moving") or pc.placer or pc.deployplacer or inv:IsHeavyLifting() or (not allowactive and inv:GetActiveItem()) or p:GetBufferedAction() then return nil end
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
if n and defs[n] then s[n]=(s[n] or 0)+stack(i) end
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
local function makeplan(scope,onlyL)
scope=scope or 4
local work=0;local function pulse(n) work=work+n;if work>=6000 then work=0;coroutine.yield() end end
local map=TheWorld.Map;local x,y,z=p.Transform:GetWorldPosition()
local tx,tz=map:GetTileCoordsAtPoint(x,y,z);local season=TheWorld.state.season
local family=TUNING.FARM_PLANT_SAME_FAMILY_MIN or 4
local maxplants=TUNING.FARM_PANT_OVERCROWDING_MAX_PLANTS or 10
local stocknow=stock();local names={}
for n,d in pairs(defs) do
if n~='randomseed' and d.good_seasons and d.good_seasons[season] and d.nutrient_consumption then names[#names+1]=n end
end
table.sort(names)
local function readtile(ix,iz)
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
if not n or e:HasTag('farm_plant_killjoy') or not defs[n].good_seasons or not defs[n].good_seasons[season] then return end
tile.size=tile.size+1;tile.counts[n]=(tile.counts[n] or 0)+1
tile.existing[#tile.existing+1]={crop=n,x=ex,z=ez}
elseif e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK') then
tile.holes[#tile.holes+1]={e=e,id=e.GUID,x=ex,z=ez}
end
end
end
end
if tile.size>maxplants then return end
return tile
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
 if cd and cd<=.70^2 then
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
if count==0 or count*#tiles>=(defs[n].family_min_count or family) then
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
if pair and (q.size+#q.holes<=9 or onlyL) then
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
if k=='farm' then
local w=panel(190,275);local style=rawget(_G,"MQ4_THEME_CARD");if style then pcall(style,w,0,15,330,160) end;local t=text(w,'Готово к запуску',0,-44,23)
local mode=0;local modes={'Стоп','Уход','Урожай','Посадка','Умная посадка','Полив'}
local choice=1
-- Ordinary seeds never enter the nutrient-combination solver.
local choices={{3,'Обычные семена',false,'seeds','seeds'},{4,'Умная посадка',false,'gardeneerhat'},{4,'Схема 4+4',true,'potato_seeds'},{3,'Один вид',false,'garlic_seeds'},{1,'Уход',false,'gardeneerhat'},{2,'Урожай',false,'pumpkin'},{5,'Полив',false,'wateringcan'}}
local heading=text(w,'Обычные семена',0,-13,25)
local sizechoice=1;local sizes={4,2,1};local scope=4;Q.smartscope=4
local pending,seedname,plan,manualtile,search,worktiles,searchkey;local attempts,watered={},{};local planted=0;local returnnext=0
local expanded=false;Q.farmoptions=false
local selectmode,reset,startstop
local quick=w:AddChild(W('FarmQuick'));quick._tkHud=true;quick:SetPosition(0,50,0)
-- The shared card already provides a single translucent backdrop.
local b,set=button(quick,'seeds',-124,0,function() end)
local go,gotext=touch(quick,'ПУСК',88,0,110,56,function() if startstop then startstop() end end)
local toggle,toggletext=touch(quick,'Огород',-25,0,100,56,function() end)
local full=p.HUD:AddChild(W('FarmOptions'));Q[k..'overlay']=full
full:SetHAnchor(ANCHOR_MIDDLE);full:SetVAnchor(ANCHOR_MIDDLE);full:SetPosition(0,0,0);full:SetScaleMode(SCALEMODE_PROPORTIONAL);full:Hide()
local frame=rawget(_G,'TK_DRAW_FRAME');if frame then frame(full,1070,558) else block(full,0,0,1070,558,.12,.085,.05,.99) end
block(full,-169,-5,650,434,.18,.125,.075,1)
block(full,332,-5,350,434,.18,.125,.075,1)
text(full,'Огород / план',-321,237,33)
local close=touch(full,'Закрыть',429,237,164,50,function() expanded=false;Q.farmoptions=false;full:Hide() end)
local choicesbtn={}
local function highlight(btn,on)
 if btn and btn.image then tkcolor(btn,on and .76 or .90,on and .95 or .81,on and .56 or .62,1) end
end
for j,o in ipairs(choices) do
 local idx=j;local col=(j-1)%2;local row=math.floor((j-1)/2)
 local bb,tt=touch(full,o[2],-327+col*310,166-row*66,290,58,function()
  if not reset or not selectmode then return end
  if mode>0 then return end
  reset();choice=idx;selectmode()
 end)
 tt:SetPosition(14,0,0)
 local bind=rawget(_G,'MQ4_ICON_BIND');if bind then pcall(bind,bb,o[4],-119,0,32) end
 choicesbtn[j]=bb
end
text(full,'Количество тайлов',-169,-93,25)
local sizesbtn={}
for j,n in ipairs(sizes) do
 local idx=j;local bb=touch(full,tostring(n),-253+(j-1)*84,-139,76,48,function()
  if mode>0 or not reset or not selectmode then return end
  reset();sizechoice=idx;selectmode()
 end)
 sizesbtn[j]=bb
end
local sizetext=text(quick,'4',-123,-27,19)
local previewHead=text(full,'План посадки',332,166,27)
local previewInfo=text(full,'',332,122,22)
local previewNeed=text(full,'',332,-91,21)
local previewNote=text(full,'',332,-128,20)
for _,t in ipairs({previewInfo,previewNeed,previewNote}) do
 if t.SetRegionSize then t:SetRegionSize(330,32);t:SetHAlign(ANCHOR_MIDDLE) end
end
local fieldgrid=block(full,332,18,162,162,.26,.18,.11,1);fieldgrid:Hide()
local dots={}
for j=1,10 do
 local holder=full:AddChild(W('PreviewCrop'..j));holder:SetClickable(false);holder:Hide()
 block(holder,0,0,40,40,.27,.19,.12,1)
 local setart=art(holder,'seeds',0,0,35,false)
 dots[j]={w=holder,set=setart}
end
local previewSignature,previewJob,previewPlan,previewWhy
local function resetpreview()
 previewSignature=nil;previewJob=nil;previewPlan=nil;previewWhy=nil
 for _,d in ipairs(dots) do d.w:Hide() end;fieldgrid:Hide()
end
local fullgo,fullgotext=touch(full,'ПУСК',-169,-206,590,54,function() if startstop then startstop() end end)
local function previewupdate(x,z)
 local o=choices[choice]
 local rawcount=0
 if o[5]=='seeds' then
  eachitem(function(e) if e.prefab=='seeds' then rawcount=rawcount+stack(e) end end)
  local inv=inventory();local a=inv and inv:GetActiveItem();if a and a.prefab=='seeds' then rawcount=rawcount+stack(a) end
 end
 local season=({autumn='Осень',winter='Зима',spring='Весна',summer='Лето'})[TheWorld.state.season] or ''
 previewHead:SetString(season..' • '..scope..' тайл.')
 if o[1]~=4 then
  resetpreview()
  previewInfo:SetString(o[2]);previewNeed:SetString(o[5]=='seeds' and ('Семян: '..rawcount) or '')
  previewNote:SetString(o[1]==3 and 'Свободные лунки' or 'На выбранных грядках')
  return
 end
 local map=TheWorld.Map
 local tx,tz=map:GetTileCoordsAtPoint(x,0,z)
 if map:GetTileAtPoint(x,0,z)~=WORLD_TILES.FARMING_SOIL then resetpreview();previewInfo:SetString('Встань на грядку');previewNeed:SetString('');previewNote:SetString('');return end
 local stocknow=stock();local parts={}
 for n,c in pairs(stocknow) do parts[#parts+1]=n..'='..c end;table.sort(parts)
 local sig=tx..','..tz..':'..scope..':'..tostring(o[3])..':'..TheWorld.state.season..':'..plotstamp(x,z)..':'..table.concat(parts,',')
 if sig~=previewSignature then
  resetpreview();previewSignature=sig
  local n,pair=scope,o[3];previewJob=coroutine.create(function() return makeplan(n,pair) end)
 end
 if previewJob then
  local ok,pl,why=coroutine.resume(previewJob)
  if not ok then previewJob=nil;previewWhy='Нет подходящей схемы'
  elseif coroutine.status(previewJob)=='dead' then previewPlan=pl;previewWhy=why;previewJob=nil end
 end
 local pl=previewPlan
 if not pl then
  previewInfo:SetString(previewJob and 'Подбираю схему...' or reasonru(previewWhy));previewNeed:SetString('');previewNote:SetString('');return
 end
 previewInfo:SetString(pl.perTile..' растений на тайл')
 local target
 for id in pairs(pl.tiles) do if not target or id<target then target=id end end
 local ix,iz=target:match('^(%-?%d+),(%-?%d+)$');ix,iz=tonumber(ix),tonumber(iz)
 local cx,cy,cz=map:GetTileCenterPoint(ix,iz)
 if cx and cz then
  fieldgrid:Show();local j=0
  for _,e in ipairs(pl.expected or {}) do
   local ex,ez=map:GetTileCoordsAtPoint(e.x,0,e.z)
   if ex==ix and ez==iz then j=j+1;local d=dots[j];if d then
    d.w:SetPosition(332+(e.x-cx)*43,18-(e.z-cz)*43,0);if d.crop~=e.crop then d.crop=e.crop;d.set(e.crop) end;d.w:Show()
   end end
  end
  for k=j+1,#dots do dots[k].w:Hide() end
 end
 local kinds={};for n,c in pairs(pl.required or {}) do if c>0 then kinds[#kinds+1]=name(n)..' '..c end end;table.sort(kinds)
 previewNeed:SetString(#kinds==2 and table.concat(kinds,' + ') or ('Нужно семян: '..#pl.jobs))
 previewNote:SetString(pl.risk and pl.risk>0 and 'Проверь питательность' or 'Сбалансированная схема')
end
local function showoptions()
 expanded=not expanded;Q.farmoptions=expanded
 if expanded then full:Show();fullgotext:SetString(mode>0 and 'СТОП' or 'ПУСК') else full:Hide() end
end
toggle:SetOnClick(function() if not editing() and TheFrontEnd:GetActiveScreen()==p.HUD then showoptions() end end)
b:SetOnClick(function() if not editing() and TheFrontEnd:GetActiveScreen()==p.HUD then showoptions() end end)
reset=function()
pending=nil;attempts={};watered={};seedname=nil;plan=nil;search=nil;searchkey=nil;manualtile=nil;worktiles=nil;planted=0;returnnext=0;Q.smartplan=nil;Q.preview=nil
end
local function finish(message,keepplan)
mode=0;Q.farmmode=0;pending=nil;search=nil;searchkey=nil;worktiles=nil;gotext:SetString('ПУСК');gotext:SetColour(.54,.90,.67,1);t:SetString(message)
if keepplan and plan then plan.completedstamp=(function() local x,y,z=p.Transform:GetWorldPosition();return plotstamp(x,z) end)();Q.preview=nil
else plan=nil;Q.smartplan=nil;Q.preview=nil end
end
selectmode=function()
local o=choices[choice];scope=sizes[sizechoice];Q.smartscope=scope;Q.smartpair=o[3];Q.preview=nil
resetpreview();heading:SetString(o[2]);t:SetString('Готово к запуску')
for j,bb in ipairs(choicesbtn) do highlight(bb,j==choice) end;for j,bb in ipairs(sizesbtn) do highlight(bb,j==sizechoice) end
set(o[4]);sizetext:SetString(tostring(scope));gotext:SetString('ПУСК');gotext:SetColour(.54,.90,.67,1);Q.smartmode=o[1];Q.randomseeds=o[5]=='seeds'
end
startstop=function()
if editing() or TheFrontEnd:GetActiveScreen()~=p.HUD then return end
if mode>0 then mode=0;Q.farmmode=0;reset();selectmode();expanded=false;Q.farmoptions=false;full:Hide();return end
if p._mqpause then t:SetString('Сними общую паузу в меню');return end
if warehousebusy(p) then t:SetString('Останови склад');return end
if (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) then t:SetString('Сначала закончи готовку');return end
local o=choices[choice];scope=sizes[sizechoice];Q.smartscope=scope;Q.smartpair=o[3]
local chosen=selected();local chosenplan=expanded and o[1]==4 and previewPlan or nil;reset();mode=o[1];Q.farmmode=mode;Q.tilling=false
if mode==3 then seedname=o[5];if not seedname and chosen and chosen:IsValid() and chosen.prefab:match('_seeds$') then seedname=chosen.prefab end end
expanded=false;Q.farmoptions=false;full:Hide();resetpreview();t:SetString('Запуск...');gotext:SetString('СТОП');gotext:SetColour(1,.52,.36,1)
if mode>0 then local x,y,z=p.Transform:GetWorldPosition();local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);manualtile=tx..','..tz;if TheWorld.Map:GetTileAtPoint(x,y,z)~=WORLD_TILES.FARMING_SOIL then finish('Встань на грядку');return end end
if chosenplan and chosenplan.tile==manualtile and chosenplan.scope==scope and chosenplan.season==TheWorld.state.season then plan=chosenplan;Q.smartplan=plan end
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
if not seed.replica.inventoryitem or not seed.replica.inventoryitem:IsGrandOwner(p) then return false end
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
local function percent(i)
if not i or not i:IsValid() then return nil end
local f=i.components and i.components.finiteuses
if f and f.GetPercent then return f:GetPercent()*100 end
local ii=i.replica and i.replica.inventoryitem;local c=ii and ii.classified
local v=c and c.percentused and c.percentused:value()
return type(v)=='number' and v>=0 and v<=100 and v or nil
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
local function harvestable(e) return e:IsValid() and e:HasTag('farm_plant') and not e:HasTag('farm_plant_killjoy') and (e:HasTag('pickable') or e:HasTag('readyforharvest') or e:HasTag('harvestable')) end
local function choosewater(anchor,n)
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
   if not seen[i] and q.crop==a.crop and d<=.30^2 and (not best or d<best) then hit,best=i,d end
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
elseif q.mode==5 then local n=percent(q.can);return n and q.pct and n<q.pct end
end
local function allowed(id,now)
local a=attempts[id];return not a or now>=a.next
end
local function record(id,now)
local a=attempts[id] or {n=0};a.n=a.n+1;a.next=now+(a.n>=3 and 12 or 1);attempts[id]=a
end
tick(.35,function()
local x,y,z=p.Transform:GetWorldPosition()
local near=TheSim:FindEntities(x,y,z,6,nil,{'INLIMBO','NOCLICK','burning','fire','smolder'},{'soil','farm_plant'})
local tiles=farmtiles(x,y,z)
if mode>0 and Q.farmmode==0 then mode=0;reset();selectmode() end
show(w,#near>0 or #tiles>0 or mode>0 or expanded)
if not playing() and expanded then expanded=false;Q.farmoptions=false;full:Hide() end
if expanded and playing() and mode==0 then previewupdate(x,z) end
if mode==0 then gotext:SetString('ПУСК');return end
if not playing() or manualbusy(p) or warehousebusy(p) or p._mqpause or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) or expanded then if pending then pending.deadline=GetTime()+9 end;if p._mqpause then t:SetString('Общая пауза') elseif warehousebusy(p) then t:SetString('Пауза: склад') elseif manualbusy(p) then t:SetString('Ручное управление') end;return end
if mode==3 and playing() and not seedname then local i=selected();if isseed(i) and i.prefab~='seeds' then seedname=i.prefab end end
local now=GetTime()
if pending then
if confirmed(pending) then
attempts[pending.id]=nil
if pending.mode==5 then watered[pending.id]=true end
if pending.mode==4 and plan then plan.done[pending.id]=true elseif pending.mode==3 then planted=planted+1 end
pending=nil
elseif now<pending.deadline then return
else
local id=pending.id;record(id,now);pending=nil
if (mode==4 or mode==3 or mode==5) and attempts[id] and attempts[id].n>=3 then finish('Нет ответа. Нажми ПУСК');return end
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
if mode~=4 then
 worktiles=worktiles or choosewater(manualtile,scope)
 if not worktiles then finish('Нужно '..scope..' соседних грядок');return end
end
if mode==5 then
if worktiles then local done=0;for _,q in ipairs(worktiles) do if watered[q.id] then done=done+1 end end;if done==#worktiles then finish('Полито: '..done..'/'..#worktiles);return end end
local held=inv:GetEquippedItem(EQUIPSLOTS.HANDS)
if not held or (held.prefab~='wateringcan' and held.prefab~='premiumwateringcan') then t:SetString('Возьми лейку');return end
local n=percent(held)
if held:HasTag('usesdepleted') or n==0 then t:SetString('Наполни лейку');return end
if n==nil then t:SetString('Не видно остаток воды');return end
worktiles=worktiles or choosewater(manualtile,scope)
if not worktiles then finish('Нужно: '..scope..' соседних грядок');return end
local complete=0;local best,bestd
for _,q in ipairs(worktiles) do
 if watered[q.id] then complete=complete+1
 else
  if TheWorld.Map:GetTileAtPoint(q.x,0,q.z)~=WORLD_TILES.FARMING_SOIL then finish('Грядка изменилась');return end
  local d=(q.x-x)^2+(q.z-z)^2
  if d<=36 and allowed(q.id,now) and (not bestd or d<bestd) then best,bestd=q,d end
 end
end
if complete==#worktiles then finish('Полито: '..complete..'/'..#worktiles);return end
if not best then t:SetString('Полив: '..complete..'/'..#worktiles..': подойди ближе');return end
if pointaction(pc,best.x,best.z,ACTIONS.POUR_WATER_GROUNDTILE) then
 pending={mode=5,id=best.id,can=held,pct=n,deadline=now+8};t:SetString('Полив: '..complete..'/'..#worktiles)
else
 record(best.id,now)
 if attempts[best.id].n>=3 then finish('Полив не удался') end
end
return
end
if mode==3 or mode==4 then
local now=GetTime();local seed,soil
if mode==4 then
if not plan then
local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);local anchor=tx..','..tz
if anchor~=manualtile then t:SetString('Вернись на исходный тайл');search=nil;searchkey=nil;return end
local sig=anchor..':'..TheWorld.state.season..':'..plotstamp(x,z);local st=stock();local names={};for n in pairs(st) do names[#names+1]=n end;table.sort(names);for _,n in ipairs(names) do sig=sig..':'..n..'='..st[n] end
if searchkey~=sig then search=nil;searchkey=sig end
search=search or coroutine.create(function() return makeplan(scope,choices[choice][3]) end)
local ok,result,why=coroutine.resume(search)
if not ok then error(result) end
if coroutine.status(search)~='dead' then t:SetString('Подбираю схему...');return end
search=nil;plan=result;Q.smartplan=plan
if not plan then finish(reasonru(why));return end
end
if plan.season~=TheWorld.state.season then finish('Сезон сменился');return end
local px,pz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);if not plan.tiles[px..','..pz] then t:SetString('Вернись на выбранные грядки');return end
if not validateplan(plan) then finish('Грядка изменилась');return end
local remaining={};for _,job in ipairs(plan.jobs) do if not plan.done[job.id] then remaining[job.crop]=(remaining[job.crop] or 0)+1 end end
local available=stock();for n,c in pairs(remaining) do if (available[n] or 0)<c then t:SetString('Нужно: '..name(n)..' x'..c);return end end
local bestd
for _,job in ipairs(plan.jobs) do
local e=job.e
if not plan.done[job.id] and e:IsValid() and e:HasTag('soil') and not e:HasTag('NOCLICK') and not e:HasTag('NOBLOCK') and allowed(job.id,now) then
local i=getseed(job.crop..'_seeds')
if i then local d=p:GetDistanceSqToInst(e);if d<=36 and (not bestd or d<bestd) then seed,soil,bestd=i,e,d end end
end
end
if not soil then
local left=0;local blocked=false;for _,job in ipairs(plan.jobs) do if not plan.done[job.id] then left=left+1;if not job.e:IsValid() or not job.e:HasTag('soil') then blocked=true end end end
if blocked then finish('Грядка изменилась');return end
if left==0 then
local done=0;for _ in pairs(plan.done) do done=done+1 end
finish('Посажено: '..done..'/'..#plan.jobs,true);return
end
t:SetString('Подойди ближе / ожидание');return
end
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
local sx,sy,sz=soil.Transform:GetWorldPosition()
if plant(pc,seed,soil) then
pending={mode=mode,e=soil,id=soil.GUID,x=sx,z=sz,crop=seed.prefab:match('^(.-)_seeds$') or 'seeds',deadline=now+9};local done=0;if plan then for _ in pairs(plan.done) do done=done+1 end end;t:SetString((mode==4 and (done..'/'..#plan.jobs..' ') or 'Посадка: ')..name(seed.prefab))
else record(soil.GUID,now);t:SetString('Посадка не удалась');if attempts[soil.GUID].n>=3 then finish('Посадка заблокирована') end end
return
end

local best,dist
local permitted={};for _,q in ipairs(worktiles or {}) do permitted[q.id]=true end
for _,e in ipairs(near) do
if e:IsValid() then
local ex,ey,ez=e.Transform:GetWorldPosition();local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(ex,ey,ez)
if permitted[tx..','..tz] and allowed(e.GUID,now) then
local act
if (mode==1 and e:HasTag('tendable_farmplant')) or (mode==2 and harvestable(e)) then
local a=pc:GetActionButtonAction(e)
if a and a.target==e and ((mode==1 and a.action==ACTIONS.INTERACT_WITH) or (mode==2 and (a.action==ACTIONS.PICK or a.action==ACTIONS.HARVEST))) then act=a end
end
if act then local d=p:GetDistanceSqToInst(e);if not dist or d<dist then best,dist=act,d end end
end
end
end
if not best then t:SetString(modes[mode+1]..': ожидание');return end
local e=best.target
local sent=actionbutton(pc,best)
if sent then pending={mode=mode,e=e,id=e.GUID,deadline=now+5};t:SetString(modes[mode+1])
else record(e.GUID,now) end
end)

elseif k=='crop' then
local w=panel(425,115);w:SetClickable(false)
block(w,70,0,430,108,.085,.055,.028,.88)
block(w,70,51,430,3,.76,.58,.34,1)
local set=art(w,'gardeneerhat',-110,0,44,true);local t=text(w,'План посадки',88,29,25);local u=text(w,'',88,0,22);local v=text(w,'',88,-30,20)
for _,label in ipairs({t,u,v}) do if label.SetRegionSize then label:SetRegionSize(350,32);label:SetHAlign(ANCHOR_MIDDLE) end end
tick(.35,function()
if Q.farmoptions then show(w,false);return end
local s=TheWorld.state.season;local sel=selected();local n=sel and sel.prefab:match('^(.-)_seeds$');local d=n and defs[n]
local plan=Q.smartplan
local x,y,z=p.Transform:GetWorldPosition();if TheWorld.Map:GetTileAtPoint(x,y,z)~=WORLD_TILES.FARMING_SOIL and not d then show(w,false);return end
if plan then local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);if not plan.tiles[tostring(tx)..','..tostring(tz)] or plan.season~=s then plan=nil elseif plan.completedstamp and plan.completedstamp~=plotstamp(x,z) then Q.smartplan=nil;plan=nil end end
if not plan and ((sel and sel.prefab=='seeds') or (Q.randomseeds and Q.farmmode==3)) then
 set('seeds');t:SetString('Обычные семена');u:SetString('Вид растения неизвестен');u:SetColour(.97,.91,.77,1);v:SetString('Посадка без подбора комбинаций');show(w,true);return
end
local why
if not plan then
local x,y,z=p.Transform:GetWorldPosition();local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);local key=tx..','..tz..':'..s..':'..(Q.smartscope or 4)..':'..tostring(Q.smartpair)..':'..plotstamp(x,z)
local counts=stock();local ns={};for n in pairs(counts) do ns[#ns+1]=n end;table.sort(ns);for _,n in ipairs(ns) do key=key..':'..n..counts[n] end
if not Q.preview or Q.preview.key~=key or (not Q.preview.job and GetTime()-Q.preview.time>8) then
local scope=Q.smartscope or 4;local pair=Q.smartpair
Q.preview={key=key,time=GetTime(),job=coroutine.create(function() return makeplan(scope,pair) end)}
end
local pv=Q.preview
if pv.job and Q.farmmode~=4 and playing() then
local ok,pl,reason=coroutine.resume(pv.job);if not ok then pv.job=nil;pv.why=tostring(pl)
elseif coroutine.status(pv.job)=='dead' then pv.job=nil;pv.plan=pl;pv.why=reason;pv.time=GetTime() end
end
plan=pv.plan;why=pv.job and 'Подбираю схему...' or pv.why
end
v:SetString('')
if d and not plan then
set(sel.prefab);t:SetString(name(n)..' / '..(({autumn='осень',winter='зима',spring='весна',summer='лето'})[s] or s));u:SetString(d.good_seasons[s] and 'Подходит по сезону' or 'Не подходит по сезону');u:SetColour(d.good_seasons[s] and .4 or 1,d.good_seasons[s] and 1 or .35,.35,1);show(w,true)
elseif plan then
set('gardeneerhat');t:SetString('На тайл: '..plan.description)
local remaining={};local left=0
for _,job in ipairs(plan.jobs) do if not plan.done[job.id] then remaining[job.crop]=(remaining[job.crop] or 0)+1;left=left+1 end end
local ns={};for n in pairs(remaining) do ns[#ns+1]=n end;table.sort(ns)
local labels={};for _,n in ipairs(ns) do labels[#labels+1]=name(n)..' x'..remaining[n] end
u:SetString(left>0 and 'Семена: '..table.concat(labels,' + ') or 'Посадка завершена')
v:SetString(plan.scope..' тайлов | '..(#plan.jobs-left)..'/'..#plan.jobs..' посажено | '..plan.unused..' свободно'..((plan.risk or 0)>0 and ' | проверь почву' or ''))
u:SetColour((plan.risk or 0)==0 and .4 or 1,(plan.risk or 0)==0 and 1 or .65,.35,1);show(w,true)
else
local x,y,z=p.Transform:GetWorldPosition()
if TheWorld.Map:GetTileAtPoint(x,y,z)~=WORLD_TILES.FARMING_SOIL then show(w,false);return end
t:SetString('Нет подходящей схемы');u:SetString(reasonru(why));v:SetString('Выбери другие семена или меньше тайлов');u:SetColour(1,.65,.35,1);show(w,true)
end
end)
else error('Unknown farm feature '..tostring(k)) end
say(k..' enabled v1.7.8 (Local)')
end
