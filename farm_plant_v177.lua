return function(k,on)
local p=assert(ThePlayer,'Enter world first');local Q=p._mq7 or {};p._mq7=Q
local W=require('widgets/widget');local I=require('widgets/image');local T=require('widgets/text');local IB=require('widgets/imagebutton')
local function say(s) Networking_SystemMessage('Farm QoL: '..s) end
local function valid(w) return w and w.inst and w.inst:IsValid() end
local function kill(w) if valid(w) then w:Kill() end end
local function stop(key) if Q[key] then Q[key]:Cancel();Q[key]=nil end end
local function clear()
stop(k..'task');kill(Q[k..'root']);kill(Q[k..'overlay']);Q[k..'root']=nil;Q[k..'overlay']=nil;p['_mq4farm'..k]=nil
end
local function tick(dt,fn)
stop(k..'task');Q[k..'task']=p:DoPeriodicTask(dt,function() local ok,e=pcall(fn);if not ok then stop(k..'task');say(k..': '..tostring(e)) end end,0)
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
local w=r:AddChild(W('Farm'..k));w:SetPosition(x,y,0);register(w,'_mq4farm'..k);return w
end
local function text(w,s,x,y,n)
local t=w:AddChild(T(NUMBERFONT,n or 22,s));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(.98,.91,.77,1);return t
end
local function art(w,n,x,y,size,slot)
if slot then local bg=w:AddChild(I('images/hud.xml','equip_slot.tex'));bg:ScaleToSize(size+10,size+10);bg:SetPosition(x,y,0);bg:SetClickable(false) end
local i=w:AddChild(I('images/ui.xml','white.tex'));i:SetPosition(x,y,0);i:SetClickable(false);i:Hide()
local function set(v)
if not v then i:Hide();return end
local ok=pcall(function() local t=v..'.tex';i:SetTexture(GetInventoryItemAtlas(t),t);i:ScaleToSize(size,size);i:Show() end)
if not ok then i:Hide() end
end
set(n);return set
end
local function button(w,n,x,y,fn)
local b=w:AddChild(IB('images/hud.xml','equip_slot.tex','equip_slot.tex','equip_slot.tex'));b:SetPosition(x,y,0)
local set=art(b,n,0,0,40,false)
b:SetOnClick(function() if not editing() then fn() end end);return b,set
end
local function name(n) return STRINGS.NAMES[n:upper()] or n end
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
if not playing() then return nil end
local pc=p.components.playercontroller;local inv=inventory()
if not pc or not inv or not pc:IsEnabled() or pc:IsBusy() or pc:IsDoingOrWorking() or pc.directwalking or pc.placer or pc.deployplacer or inv:IsHeavyLifting() or (not allowactive and inv:GetActiveItem()) or p:GetBufferedAction() then return nil end
local combat=p.replica.combat;if combat and combat:GetTarget() then return nil end
local rider=p.replica.rider;if rider and rider:IsRiding() then return nil end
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
local s={};eachitem(function(i)
local n=i.prefab:match('^(.-)_seeds$')
if n and defs[n] then s[n]=(s[n] or 0)+stack(i) end
end);return s
end
local function vec(n)
local c=defs[n].nutrient_consumption or {0,0,0};local sum,zeros=0,0
for i=1,3 do sum=sum+(c[i] or 0);if (c[i] or 0)==0 then zeros=zeros+1 end end
local v={};for i=1,3 do v[i]=(c[i] or 0)>0 and -c[i] or (zeros>0 and sum/zeros or 0) end
return v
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
candidates[#candidates+1]={counts=v,score=jobs*100+types*2+variety*.1-risk*3+(onlyL and v.potato and v.tomato and 20 or 0),total=total,demand=demand,risk=risk}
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
table.sort(candidates,function(a,b)return a.score>b.score end)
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
local function template(q)
if pair then
 local out,label=pairlayout(q,groups,(sortkind-1)%8)
 if not out then layoutwhy=label;return end
 return out,label
end
local spacing=math.max(1.25,TUNING.FARM_TILL_SPACING or 1.25)+.025
local function matchgrid(hex)
local slots,coords={},{}
for j=-1,1 do
local n=hex and j==0 and 4 or 3
for i=1,n do coords[#coords+1]={x=q.cx+(i-(n+1)/2)*spacing,z=q.cz+j*spacing*(hex and math.sqrt(3)/2 or 1)} end
end
local function put(h)
local best,dist
for i,c in ipairs(coords) do local d=(h.x-c.x)^2+(h.z-c.z)^2;if not dist or d<dist then best,dist=i,d end end
if not best or dist>.35^2 or slots[best] then return false end
slots[best]=h;return true
end
for _,h in ipairs(q.holes) do if not put(h) then return end end
for _,h in ipairs(q.existing) do if not put(h) then return end end
return slots
end
local slots=matchgrid(false);local hex=false
if not slots and not onlyL then slots=matchgrid(true);hex=true end
if not slots or (pair and not hex and slots[5] and slots[5].crop) then return end
local g={};for _,v in ipairs(groups) do g[#g+1]=v.c end
local sig=table.concat(g,',')
local lib
if hex then
lib={['5,5']='AAAAABBBBB HEX5:5|AABAABBABB HEX5:5',['4,4,2']='AAAACCBBBB HEX4:4:2',['2,4,4']='BBBBAACCCC HEX4:4:2',['6,4']='AAAAAABBBB HEX6:4',['4,6']='AAAABBBBBB HEX4:6',['6,2,2']='AAAAABBACC HEX6:2:2',['2,2,6']='CCCCCAACBB HEX6:2:2',['4,2,2,2']='AAAABBCCDD HEX4:2:2:2',['2,2,2,4']='DDDDAABBCC HEX4:2:2:2',['4,4']='AAAA..BBBB HEX4:4',['3,3,3']='AAABBB.CCC HEX3:3:3'}
else
lib={['4,4']='AAAA.BBBB L+L',['3,3,3']='AAABBBCCC Rows|ABCABCABC Columns',['2,2,2']='AA.BB.CC. Pairs|ABCABC... Pairs',['3,6']='AAABBBBBB Rows|BBBAAABBB Rows',['6,3']='AAAAAABBB Rows|AAABBBAAA Rows',['4,2,2,1']='AABACCADB 4:2:2:1|ABAACCABD 4:2:2:1',['1,2,2,4']='DDBDCADCB 4:2:2:1',['3,2,2,2']='AAABBCCDD 3:2:2:2',['2,2,2,3']='DDDAACCBB 3:2:2:2',['3,3,2,1']='AAABBCBCD 3:3:2:1',['1,2,3,3']='CCCDDBDBA 3:3:2:1',['4,4,1']='AAAACBBBB L+L+1',['1,4,4']='BBBBACCCC L+L+1'}
end
local patterns={};for v in (lib[sig] or ''):gmatch('[^|]+') do local p,l=v:match('^([A-Z.]+) (.+)$');if p then patterns[#patterns+1]={p,l} end end
if #patterns==0 then return end
local pref=(sortkind-1)%8
local function place(patt,kind)
local flipx=kind%2==1;local flipz=math.floor(kind/2)%2==1
if kind>=4 then flipx=flipx~=(q.cx>cx);flipz=flipz~=(q.cz>cz) end
local widths=hex and {3,4,3} or {3,3,3};local out,counts={},{}
local ix=0
for j=1,3 do
local n=widths[j];local row=flipz and 4-j or j;local off=row==1 and 0 or row==2 and 3 or 3+widths[2]
for i=1,n do
ix=ix+1;local char=patt[1]:sub(off+(flipx and n-i+1 or i),off+(flipx and n-i+1 or i));local h=slots[ix]
if char=='.' then if h and h.crop then return end
else
local group=groups[string.byte(char)-64];if not h or not group or (h.crop and h.crop~=group.n) then return end
if not h.crop then out[#out+1]={h=h,n=group.n} end
end
end
end
return out,patt[2]
end
local patt=patterns[math.floor((sortkind-1)/8)%#patterns+1]
if pair then
for i=0,3 do local out,label=place(patt,(pref+i)%4);if out then return out,label end end
else return place(patt,pref) end
end
local function key(h,q)
local lx,lz=h.x-q.cx,h.z-q.cz
local dx,dz=h.x-cx,h.z-cz
local kind=(sortkind-25)%12+1
if kind==1 then return dx*dx+dz*dz,lx+lz*.01
elseif kind==2 then return math.abs(dx),math.abs(dz)
elseif kind==3 then return math.abs(dz),math.abs(dx)
elseif kind==4 then return lz,lx
elseif kind==5 then return lx,lz
elseif kind==6 then return -lx,lz
elseif kind==7 then return -lz,lx
elseif kind==8 then return -(dx*dx+dz*dz),lx+lz*.01
elseif kind==9 then return math.abs(lx+lz),lx-lz
elseif kind==10 then return math.abs(lx-lz),lx+lz
elseif kind==11 then return (q.cx>cx and -lx or lx),q.cz>cz and -lz or lz
else return (q.cz>cz and -lz or lz),q.cx>cx and -lx or lx end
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
if pair or sortkind<=24 then
local pattern,label=template(q);if not pattern then return end
shape=label
for _,v in ipairs(pattern) do add(v.h,v.n) end
else
local cursor=1
for _,g in ipairs(groups) do
for j=1,g.c-(q.counts[g.n] or 0) do
local h=holes[cursor];if not h then return end
add(h,g.n);cursor=cursor+1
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
local need={};local desc={}
for _,g in ipairs(groups) do desc[#desc+1]=name(g.n)..' x'..g.c;need[g.n]=used[g.n] or 0 end
local ids={};local free=0
for _,q in ipairs(tiles) do ids[q.id]=true;free=free+#q.holes end
return {jobs=jobs,done={},season=season,description=table.concat(desc,' + '),need=0,required=need,unused=free-#jobs,tile=tx..','..tz,tiles=ids,scope=#tiles,score=candidate.score,shape=shape,demand=candidate.demand,risk=candidate.risk}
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
return nil,tries>=16000 and 'Try simpler ratios' or not foundtiles and 'Prepare clean plots' or balanced and (layoutwhy or 'Layout blocked: incompatible crop pattern') or 'No balanced seasonal combo'
end

clear()
if k=='farm' then Q.farmmode=0;Q.smartplan=nil elseif k=='crop' then Q.preview=nil end
if not on then say(k..' off');return end
if k=='farm' then
local w=panel(225,120);local t=text(w,'OFF',0,-43,20)
local mode=0;local modes={'OFF','TEND','HARVEST','PLANT','SMART PLANT','WATER'}
local choice=1;local choices={{4,4,'L 4',true},{4,4,'SMART 4'},{4,1,'L 1',true},{4,2,'L 2',true},{4,1,'SMART 1'},{4,2,'SMART 2'},{3,1,'PLANT'},{1,1,'TEND'},{2,1,'HARVEST'},{5,1,'WATER'}};local scope=4;Q.smartscope=4
local pending,seedname,plan,manualtile,search;local attempts,watered={},{}
local b,set=button(w,'garlic_seeds',0,0,function() end)
local go=button(w,'farm_hoe',0,58,function() end)
local function reset()
pending=nil;attempts={};watered={};seedname=nil;plan=nil;search=nil;manualtile=nil;Q.smartplan=nil
end
local function selectmode()
local o=choices[choice];scope=o[2];Q.smartscope=scope;Q.smartpair=o[4];Q.preview=nil
t:SetString(o[3]..' ready')
set(({'wateringcan','seeds','carrot','seeds','garlic_seeds','wateringcan'})[o[1]+1])
end
b:SetOnClick(function()
if editing() then return end
mode=0;Q.farmmode=0;reset();choice=choice%#choices+1;selectmode()
end)
go:SetOnClick(function()
if editing() then return end
if mode>0 then mode=0;Q.farmmode=0;reset();selectmode();return end
local o=choices[choice];scope=o[2];Q.smartscope=scope;Q.smartpair=o[4]
reset();mode=o[1];Q.farmmode=mode;Q.tilling=false;t:SetString(o[3]..' starting')
if mode==3 then local x,y,z=p.Transform:GetWorldPosition();local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);manualtile=tx..','..tz end
end)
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
local i=selected();if isseed(i) then seedname=i.prefab end
local seed=getseed(seedname)
if not seed and not seedname then seed=getseed();if seed then seedname=seed.prefab end end
return seed
end
local function plant(pc,seed,soil)
if not seed or not seed:IsValid() or not soil:IsValid() or not soil:HasTag('soil') then return false end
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
local function harvestable(e) return e:IsValid() and e:HasTag('farm_plant') and (e:HasTag('pickable') or e:HasTag('readyforharvest') or e:HasTag('harvestable')) end
local function confirmed(q)
if q.mode==1 then return not q.e:IsValid() or not q.e:HasTag('tendable_farmplant')
elseif q.mode==2 then return not harvestable(q.e)
elseif q.mode==3 or q.mode==4 then
if q.e:IsValid() and q.e:HasTag('soil') and not q.e:HasTag('NOBLOCK') then return false end
for _,e in ipairs(TheSim:FindEntities(q.x,0,q.z,.3,{'farm_plant'},{'INLIMBO','farm_plant_killjoy'})) do
if e:IsValid() and (q.crop=='seeds' or e.prefab=='farm_plant_'..q.crop) then return true end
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
local near=TheSim:FindEntities(x,y,z,6,nil,{'INLIMBO','NOCLICK','burning','smolder'},{'soil','farm_plant'})
local tiles=farmtiles(x,y,z)
if mode>0 and Q.farmmode==0 then mode=0;reset();selectmode() end
show(w,#near>0 or #tiles>0 or mode>0)
if mode==0 then return end
if mode==3 and playing() then local i=selected();if isseed(i) then seedname=i.prefab end end
local now=GetTime()
if pending then
if confirmed(pending) then
attempts[pending.id]=nil
if pending.mode==5 then watered[pending.id]=true end
if pending.mode==4 and plan then plan.done[pending.id]=true end
pending=nil
elseif now<pending.deadline then return
else
local id=pending.id;record(id,now);pending=nil
if mode==4 and attempts[id] and attempts[id].n>=3 then t:SetString('SMART blocked - restart');mode=0;Q.farmmode=0;return end
end
end
local pc,inv=idle(mode==3 or mode==4);if not pc then return end
if mode==3 or mode==4 then
local i=inv:GetActiveItem()
if i then
if not isseed(i) then t:SetString('Put item away');return end
if mode==3 then seedname=i.prefab end
inv:ReturnActiveItem();t:SetString('Ready seeds');return
end
end
if mode==2 and inv:IsFull() then t:SetString('Inventory full');return end
if mode==5 then
local held=inv:GetEquippedItem(EQUIPSLOTS.HANDS)
if not held or (held.prefab~='wateringcan' and held.prefab~='premiumwateringcan') then t:SetString('Equip can');return end
local n=percent(held)
if held:HasTag('usesdepleted') or n==0 then t:SetString('Refill can');return end
if n==nil then t:SetString('Water level unavailable');return end
for _,q in ipairs(tiles) do
if not watered[q.id] and allowed(q.id,now) then
if pointaction(pc,q.x,q.z,ACTIONS.POUR_WATER_GROUNDTILE) then
pending={mode=5,id=q.id,can=held,pct=n,deadline=now+5};t:SetString('WATER');return
else record(q.id,now) end
end
end
t:SetString('WATER: waiting');return
end
if mode==3 or mode==4 then
local now=GetTime();local seed,soil
if mode==4 then
if not plan then
search=search or coroutine.create(function() return makeplan(scope,choices[choice][4]) end)
local ok,result,why=coroutine.resume(search)
if not ok then error(result) end
if coroutine.status(search)~='dead' then t:SetString('Planning...');return end
search=nil;plan=result;Q.smartplan=plan
if not plan then t:SetString(why or 'No combo');mode=0;Q.farmmode=0;return end
end
if plan.season~=TheWorld.state.season then t:SetString('Season changed - restart');mode=0;Q.farmmode=0;return end
local px,pz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);if not plan.tiles[px..','..pz] then t:SetString('Return to planned plot');return end
local remaining={};for _,job in ipairs(plan.jobs) do if not plan.done[job.id] then remaining[job.crop]=(remaining[job.crop] or 0)+1 end end
local available=stock();for n,c in pairs(remaining) do if (available[n] or 0)<c then t:SetString('Need '..name(n)..' x'..c);return end end
local bestd
for _,job in ipairs(plan.jobs) do
local e=job.e
if not plan.done[job.id] and e:IsValid() and e:HasTag('soil') and allowed(job.id,now) then
local i=getseed(job.crop..'_seeds')
if i then local d=p:GetDistanceSqToInst(e);if d<=36 and (not bestd or d<bestd) then seed,soil,bestd=i,e,d end end
end
end
if not soil then
local left=0;local blocked=false;for _,job in ipairs(plan.jobs) do if not plan.done[job.id] then left=left+1;if not job.e:IsValid() or not job.e:HasTag('soil') then blocked=true end end end
if blocked then t:SetString('Plot changed - restart');mode=0;Q.farmmode=0;return end
if left==0 then
local done=0;for _ in pairs(plan.done) do done=done+1 end
t:SetString('SMART '..done..'/'..#plan.jobs);Q.farmmode=0;mode=0;return
end
t:SetString('SMART: move closer / retry');return
end
else
seed=manualseed();if not seed then t:SetString(seedname and 'No seeds left' or 'No seeds');return end
local bestd
for _,e in ipairs(near) do
if e:IsValid() and e:HasTag('soil') and allowed(e.GUID,now) then local ex,ey,ez=e.Transform:GetWorldPosition();local ax,az=TheWorld.Map:GetTileCoordsAtPoint(ex,ey,ez);if ax..','..az==manualtile then local d=p:GetDistanceSqToInst(e);if not bestd or d<bestd then soil,bestd=e,d end end end
end
if not soil then t:SetString('PLANT: no available holes');mode=0;Q.farmmode=0;return end
end
local sx,sy,sz=soil.Transform:GetWorldPosition()
if plant(pc,seed,soil) then
pending={mode=mode,e=soil,id=soil.GUID,x=sx,z=sz,crop=seed.prefab:match('^(.-)_seeds$') or 'seeds',deadline=now+6};t:SetString((mode==4 and 'SMART: ' or 'PLANT: ')..name(seed.prefab))
else record(soil.GUID,now);t:SetString('Plant action unavailable');if mode==4 and attempts[soil.GUID].n>=3 then mode=0;Q.farmmode=0 end end
return
end

local best,dist
for _,e in ipairs(near) do
if e:IsValid() and allowed(e.GUID,now) then
local act
if (mode==1 and e:HasTag('tendable_farmplant')) or (mode==2 and harvestable(e)) then
local a=pc:GetActionButtonAction(e)
if a and a.target==e and ((mode==1 and a.action==ACTIONS.INTERACT_WITH) or (mode==2 and (a.action==ACTIONS.PICK or a.action==ACTIONS.HARVEST))) then act=a end
end
if act then local d=p:GetDistanceSqToInst(e);if not dist or d<dist then best,dist=act,d end end
end
end
if not best then t:SetString(modes[mode+1]..': waiting');return end
local e=best.target
local sent=actionbutton(pc,best)
if sent then pending={mode=mode,e=e,id=e.GUID,deadline=now+5};t:SetString(modes[mode+1])
else record(e.GUID,now) end
end)

elseif k=='crop' then
local w=panel(425,115);w:SetClickable(false)
local set=art(w,'garlic_seeds',-90,0,39,true);local t=text(w,'Crop plan',35,10,20);local u=text(w,'',35,-15,18)
tick(.35,function()
local s=TheWorld.state.season;local sel=selected();local n=sel and sel.prefab:match('^(.-)_seeds$');local d=n and defs[n]
local plan=Q.smartplan
local x,y,z=p.Transform:GetWorldPosition();if TheWorld.Map:GetTileAtPoint(x,y,z)~=WORLD_TILES.FARMING_SOIL and not d then show(w,false);return end
if plan then local x,y,z=p.Transform:GetWorldPosition();local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);if not plan.tiles[tostring(tx)..','..tostring(tz)] or plan.season~=s then plan=nil end end
local why
if not plan then
local x,y,z=p.Transform:GetWorldPosition();local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(x,y,z);local key=tx..','..tz..':'..s..':'..(Q.smartscope or 4)..':'..tostring(Q.smartpair)
local counts=stock();local ns={};for n in pairs(counts) do ns[#ns+1]=n end;table.sort(ns);for _,n in ipairs(ns) do key=key..':'..n..counts[n] end
if not Q.preview or Q.preview.key~=key or (not Q.preview.job and GetTime()-Q.preview.time>8) then
local scope=Q.smartscope or 4;local pair=Q.smartpair
Q.preview={key=key,time=GetTime(),job=coroutine.create(function() return makeplan(scope,pair) end)}
end
local v=Q.preview
if v.job and Q.farmmode~=4 and playing() then
local ok,pl,reason=coroutine.resume(v.job);if not ok then v.job=nil;v.why=tostring(pl)
elseif coroutine.status(v.job)=='dead' then v.job=nil;v.plan=pl;v.why=reason;v.time=GetTime() end
end
plan=v.plan;why=v.job and 'Planning...' or v.why
end
if d and not plan then
set(sel.prefab);t:SetString(name(n)..' / '..s);u:SetString(d.good_seasons[s] and 'In season' or 'Wrong season');u:SetColour(d.good_seasons[s] and .4 or 1,d.good_seasons[s] and 1 or .35,.35,1);show(w,true)
elseif plan then
set('garlic_seeds');t:SetString(plan.description)
u:SetString((plan.shape or 'Plan')..' | '..plan.scope..' tile(s)'..(plan.unused>0 and ' | '..plan.unused..' free' or '')..((plan.risk or 0)>0 and ' | fertilize' or ''))
u:SetColour((plan.risk or 0)==0 and .4 or 1,(plan.risk or 0)==0 and 1 or .65,.35,1);show(w,true)
else
local x,y,z=p.Transform:GetWorldPosition()
if TheWorld.Map:GetTileAtPoint(x,y,z)~=WORLD_TILES.FARMING_SOIL then show(w,false);return end
t:SetString('No giant-crop plan');u:SetString(why or 'Need balanced seasonal seeds');u:SetColour(1,.65,.35,1);show(w,true)
end
end)
else error('Unknown farm feature '..tostring(k)) end
say(k..' enabled v1.7.7 (Local)')
end
