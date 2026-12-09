-- DST Mobile QoL 4: bootstrap v1.7.8 (21 commands with stabilized gardening R10)
if not rawget(_G,"ThePlayer") or not ThePlayer.HUD then if rawget(_G,"Networking_SystemMessage") then Networking_SystemMessage("QoL: switch to Local console in your world") else print("QoL: switch to Local console in your world") end;return end
local s=[====[
return function(k,on)
-- Old saved macros must not reactivate retired features.
if ({range=true,armor=true,rarity=true,memory=true,forest=true,abigail=true})[k] then return end
if k=="menu" then
rawset(_G,"MW_CSS_OPENING",false)
local function patchMover(body)
local function swap(a,b)
local result,n=body:gsub(a,function() return b end,1)
if n~=1 then return false end
body=result;return true
end
if not swap("local PRETTY = {",'local PRETTY = {\n["_mq4beef2"]="QoL: Beefalo HUD",["_mq4cook2"]="QoL: Craft Pot",["_mq4fire"]="QoL: Burn Time",["_mq4buff"]="QoL: Buff Timers",["_mq4ride"]="QoL: Ride Timer",["_mq4locallocalburn"]="QoL: Light Timer Local",["_mq4localday"]="QoL: Day Countdown",["_mq4localgather"]="QoL: Auto Gather",["_mq4farmtill"]="QoL: Perfect Tilling",["_mq4farmfarm"]="QoL: Auto Farm",["_mq4farmcrop"]="QoL: Crop Planner",["_mq4farmsmartpot"]="QoL: Smart Craft Pot",["_mq4farmbook"]="QoL: Warly Recipe Book",["_mq4auto_speed"]="QoL: Auto Speed",["_mq4auto_fishing"]="QoL: Auto Fishing",["_mq4auto_heal"]="QoL: Auto Heal",') then return nil end
if not swap("local ALLOW_PREFIX = {","local ALLOW_PREFIX = {\n_mq4beef2=true,_mq4cook2=true,_mq4fire=true,_mq4buff=true,_mq4ride=true,_mq4locallocalburn=true,_mq4localday=true,_mq4localgather=true,_mq4farmtill=true,_mq4farmfarm=true,_mq4farmcrop=true,_mq4farmsmartpot=true,_mq4farmbook=true,_mq4auto_speed=true,_mq4auto_fishing=true,_mq4auto_heal=true,") then return nil end
if not swap("if not P then return out end",[==[
if not P then return out end
-- Direct registration, bypass the original button-like filter.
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
return body
end
rawset(_G,"MQ4_PATCH_MOVER",patchMover)
rawset(_G,"MW_L",function(u) if not u then return TheSim:GetPersistentString("mq4_pack",function(ok,t) if ok and t then assert(loadstring(t))()("menu") end end) end;TheSim:QueryServer(u,function(a,b) if a and b then if u:find("btnplacer.lua",1,true) then local v=patchMover(a);if v then a=v else Networking_SystemMessage("QoL: Button Placer format changed") end end;local f,e=loadstring(a);if f then local ok,err=pcall(f);if not ok then Networking_SystemMessage(tostring(err)) end else Networking_SystemMessage(tostring(e)) end else Networking_SystemMessage("Download failed") end end,"GET") end)
rawset(_G,"MW_TB","https://raw.githubusercontent.com/jarlini69420-bit/Read-only-Public-Clipboard-/main/");local N=Networking_SystemMessage;local R={};local function c(k,v)return string.format([=[TheSim:GetPersistentString("mq4_pack",function(o,s) local a,e=pcall(function() assert(o and s,"Install QoL first");assert(loadstring(s))()(%q,%s) end);if not a then Networking_SystemMessage(tostring(e)) end end)]=],k,tostring(v)) end;for _,row in ipairs({{23,"speed","AUTO SPEED (Local)"},{25,"heal","AUTO HEAL (Local)"},{1,"boss","BOSS HP (host)"},{6,"damage","DAMAGE NUMBERS (host)"},{7,"buff","BUFF TIMERS (host)"},{3,"light","AUTO LIGHT"},{8,"fuel","AUTO FUEL"},{11,"localburn","LIGHT TIMER LOCAL"},{9,"fire","BURN TIME (host)"},{12,"day","DAY COUNTDOWN"},{16,"gather","AUTO GATHER"},{24,"fishing","AUTO FISHING (Local)"},{17,"till","PERFECT TILLING"},{18,"farm","AUTO FARM"},{19,"crop","CROP PLANNER"},{2,"cook","CRAFT POT"},{20,"smartpot","SMART CRAFT POT"},{5,"food","FOOD VALUES"},{22,"book","WARLY RECIPE BOOK"},{4,"beef","BEEFALO HUD (host)"},{10,"ride","RIDE TIMER (host)"}}) do local i,k,label=row[1],row[2],row[3];R[#R+1]={number="M4-"..i,label=label,parts={{mode="local",text=c(k,true).." --M"},{mode="local",label="Remove now",text=c(k,false)}}} end;rawset(_G,"MQ4_ROWS",R);TheSim:QueryServer(rawget(_G,"MW_TB").."commandscreen.lua",function(a,b) if not a or not b then N("Download failed");return end;local r,n=a:gsub("local function build%(list%)","local function build(list) local rows=rawget(_G,'MQ4_ROWS'); for i=#rows,1,-1 do table.insert(list,1,rows[i]) end",1);if n~=1 then N("Manager changed");return end;
local mover=[==[
local patch=rawget(_G,"MQ4_PATCH_MOVER")
if patch then local v=patch(body);if v then body=v else self:Msg("QoL: Button Placer format changed; opening original") end end
]==]
local patched,mn=r:gsub("local chunk, err = loader%(body%)",function() return mover.."\nlocal chunk, err = loader(body)" end,1)
if mn==1 then r=patched else N("QoL: mover hook unavailable") end
-- Install/Enable applies only these three HUD entries immediately.
local autoDo=[==[
local originalAutoDo=CS.Do
function CS:Do(c)
 local before=status(c)
 originalAutoDo(self,c)
 if c.num=="M4-23" or c.num=="M4-24" or c.num=="M4-25" then
  if before=="none" or before=="partial" or before=="off" then
   run(c);self:Msg("Activated. Close menu; tap HUD icon to stop.")
  elseif before=="on" then
   for i,p in ipairs(c.parts or {}) do if kindOf(p)=="remove" then execPart(p,i) end end
   self:Msg("Disabled and removed HUD icon.")
  end
 end
end
]==]
local rr,an=r:gsub("function CS:DoX%(c, x%)",function() return autoDo.."\nfunction CS:DoX(c, x)" end,1)
if an==1 then r=rr else N("QoL: press Run after Install") end
local cleanup=[==[
local removed={range=true,armor=true,rarity=true,memory=true,forest=true,abigail=true}
local function pruneQoL(list)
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
D.macro,mc=pruneQoL(D.macro);D.off,oc=pruneQoL(D.off)
if mc then TheSim:SetPersistentString("mw_macro",table.concat(D.macro,NL),false) end
if oc then TheSim:SetPersistentString("mw_macro_off",table.concat(D.off,NL),false) end
]==]
local pr,pn=r:gsub("D%.macro, D%.off, D%.bak = split%(ok1 and m%), split%(ok2 and o%), false",function(v) return v.."\n"..cleanup end,1)
if pn==1 then r=pr end
-- Only QoL rows receive native item art; the original manager remains intact.
local rowart=[==[
local qoLIcons={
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
 ["M4-4"]={"beef_bell","BEEF"},
 ["M4-10"]={"saddle_basic","RIDE"}
}
local qi=qoLIcons[c.num]
if qi then
 local tile=pc(function()
  local bg=r:AddChild(Image("images/hud.xml","equip_slot.tex"))
  rw[#rw+1]=bg
  bg:SetPosition(-558,y);bg:ScaleToSize(48,48);bg:SetClickable(false)
  return bg
 end)
 local art=pc(function()
  local tex=qi[1]..".tex"
  local atlas=GetInventoryItemAtlas(tex)
  if not atlas then return nil end
  local im=r:AddChild(Image(atlas,tex));rw[#rw+1]=im
  im:SetPosition(-558,y);im:ScaleToSize(40,40);im:SetClickable(false)
  return im
 end)
 if not art then
  local t=mkText(r,-558,y,15,qi[2],48,false,{.96,.92,.82,1},CHATFONT)
  t:SetClickable(false);rw[#rw+1]=t
 end
 rw[#rw+1]=mkText(r,-265,y,25,title,530,true,{.96,.92,.82,1},CHATFONT)
else
 rw[#rw+1]=mkText(r,-290,y,25,title,600,true,{.96,.92,.82,1},CHATFONT)
end
]==]
local oldrow='rw[#rw + 1] = mkText(r, -290, y, 25, title, 600, true, { .96, .92, .82, 1 }, CHATFONT)'
local startpos,endpos=r:find(oldrow,1,true)
if startpos then r=r:sub(1,startpos-1)..rowart..r:sub(endpos+1) end
local o,e=pcall(function() assert(loadstring(r))() end);if not o then N(tostring(e)) end end,"GET")
return
end
if ({till=true,farm=true,crop=true,smartpot=true,book=true})[k] then
TheSim:GetPersistentString((k=="farm" or k=="crop") and "mq7_plant" or "mq7_pack",function(ok,t)
local a,e=pcall(function() assert(ok and t,"Farm QoL: reopen v1.7");assert(loadstring(t))()(k,on) end)
if not a then Networking_SystemMessage(tostring(e)) end
end);return
end
if ({localburn=true,day=true,gather=true,speed=true,fishing=true,heal=true})[k] then
TheSim:GetPersistentString("mq6_pack",function(ok,t)
local a,e=pcall(function() assert(ok and t,"Client QoL: reopen v1.6");assert(loadstring(t))()(k,on) end)
if not a then Networking_SystemMessage(tostring(e)) end
end);return
end
local p=assert(ThePlayer,'Enter your world first')
local h=ChatHistory
local Q=p._mq4 or {}
p._mq4=Q
local function note(s)
 if s:match(' enabled$') or s:match(' off$') then return end
 Networking_SystemMessage('QoL: '..s)
end
local function cancel(t,key) if t[key] then t[key]:Cancel();t[key]=nil end end
local function kill(w) if w then w:Kill() end end
local function text(w,size,s,font) local t=w:AddChild(require('widgets/text')(font or NUMBERFONT,size,s));t:SetClickable(false);return t end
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
if ok and b then b:SetPosition(x,y,0);b:ScaleToSize(size+12,size+12);b:SetClickable(false) end
end
local im=w:AddChild(I('images/ui.xml','white.tex'));im:SetPosition(x,y,0);im:SetClickable(false);im:Hide()
local function set(n)
if not n then im:Hide();return end
local ok=pcall(function() local tex=n..'.tex';local get=rawget(_G,'GetInventoryItemAtlas');local atlas=get and get(tex) or 'images/inventoryimages.xml';im:SetTexture(atlas,tex);im:ScaleToSize(size,size);im:Show() end)
if not ok then im:Hide() end
end
set(prefab)
return set
end
local function editing() return rawget(_G,'MW_BP_SCREEN')~=nil end
local function visible(w,hasdata)
w._mq4present=not not hasdata
if hasdata or editing() then w:Show() else w:Hide() end
end
local function register(w,key)
p[key]=w;w.MW_bs=1;w:SetScale(1)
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
if TheWorld.ismastersim then assert(loadstring('local p=ThePlayer;'..code:gsub('TheNet:SystemMessage','ChatHistory:OnSystemMessage')))()
else local x,y,z=p.Transform:GetWorldPosition();TheNet:SendRemoteExecute('local p=ConsoleCommandPlayer();'..code,x,z) end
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
if scan then code=code..'local function scan() '..scan..' end;local last,lastsent; p.'..key..'=p:DoPeriodicTask('..period..',function() local ok,m=pcall(scan);if not ok then m="error:"..tostring(m);p.'..key..':Cancel();p.'..key..'=nil end;if m~=last or ('..tostring(prefix:sub(1,4)=='M5X:' and prefix~='M5X:food:')..' and m~="none" and m~="" and (not lastsent or GetTime()-lastsent>=5)) then last=m;lastsent=GetTime();TheNet:SystemMessage('..string.format('%q',prefix)..'..m) end end,0)' end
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
w:SetScale(1)
w.fill=w:AddChild(require('widgets/image')('images/ui.xml','white.tex'));w.fill:SetTint(.65,.12,.08,.85);w.fill:SetClickable(false)
w.title=text(w,32,'',HEADERFONT);w.title:SetPosition(0,12,0);w.title:SetColour(.94,.8,.55,1)
w.hp=text(w,25,'');w.hp:SetPosition(0,-12,0)
function w:recv(m)
self.got=true
local n,a,b,id=m:match('^([^|]+)|(%d+)|(%d+)|(%d+)$')
if not n then self.id=nil;self:Hide();if m:sub(1,6)=='error:' then note(m) end;return end
self.goal=math.min(1,tonumber(a)/math.max(1,tonumber(b)));if self.id~=id then self.v=self.goal end;self.id=id
self.title:SetString(name(n));self.hp:SetString(a..' / '..b);local l=500*self.v;self.fill:SetSize(math.max(1,l),20);self.fill:SetPosition((l-500)/2,-12,0);self:Show()
end
tick('anim',.05,function() if w.id then w.v=w.v+(w.goal-w.v)*.24;local l=500*w.v;w.fill:SetSize(math.max(1,l),20);w.fill:SetPosition((l-500)/2,-12,0) end end)
server('_bossTask',.5,'M4B:',[=[local x,y,z=p.Transform:GetWorldPosition();local b,k;local mini={warg=true,spat=true,leif=true,leif_sparse=true,spiderqueen=true,lordfruitfly=true};for _,e in ipairs(TheSim:FindEntities(x,y,z,30,{'_combat'},{'INLIMBO','player'})) do local h=e.components.health;if h and not h:IsDead() and (e:HasTag('epic') or mini[e.prefab]) then local q=p:GetDistanceSqToInst(e);if (p.components.combat and p.components.combat.target==e) or e.components.combat.target==p then q=q-1000 end;if not k or q<k then b,k=e,q end end end;if not b then return 'none' end;local h=b.components.health;return string.format('%s|%.0f|%.0f|%d',b.prefab,h.currenthealth,h.maxhealth,b.GUID)]=]);watchdog(w)
elseif k=='beef' then
cancel(Q,'beefvis')
if Q.beef then kill(Q.beef);Q.beef=nil end
kill(Q.beefroot);Q.beefroot=nil;p._mq4beef=nil;p._mq4beef2=nil
if p._mwbh then kill(p._mwbh);p._mwbh=nil end
if p._bt then cancel(p,'_bt');if p._bw then kill(p._bw);p._bw=nil end end
if not on then server('_bs',3,'M4F:');note('Beefalo HUD off');return end
hook();local w=movablePanel('beef','BeefaloHUD',-125);Q.beef=w
local vals={};local names={'Tame','Obey','Food'};local icons={'beef_bell','saddle_basic','cutgrass'}
for i=1,3 do
local x=(i-2)*142
icon(w,icons[i],x,0,88,true)
local caption=text(w,24,names[i]);caption:SetPosition(x,69,0);caption:SetColour(.94,.8,.55,1)
vals[i]=text(w,32,'--');vals[i]:SetPosition(x,-72,0)
end
w.hasdata=false
function w:recv(m)
self.got=true
local a,b,c=m:match('^Tame ([%d%.]+)%% | Obey ([%d%.]+)%%\nFood ([%d%.]+)%%$')
self.hasdata=a~=nil
local v={tonumber(a),tonumber(b),tonumber(c)}
for i=1,3 do
local n=v[i];vals[i]:SetString(n and string.format(i==1 and '%.2f%%' or '%.0f%%',n) or '--')
if n and ((i==2 and n<50) or (i==3 and n<25)) then vals[i]:SetColour(1,.36,.25,1)
else vals[i]:SetColour(.98,.91,.77,1) end
end
if m:sub(1,6)=='error:' then note(m) end
visible(self,self.hasdata)
end
register(w,'_mq4beef2');visible(w,false)
tick('beefvis',.5,function() visible(w,w.hasdata) end)
server('_bs',3,'M4F:',[=[local x,y,z=p.Transform:GetWorldPosition();local b,k;for _,e in ipairs(TheSim:FindEntities(x,y,z,30,{'beefalo'},{'INLIMBO'})) do local c=e.components;if e.prefab=='beefalo' and c.domesticatable and c.hunger and (not c.health or not c.health:IsDead()) then local q=p:GetDistanceSqToInst(e);if e.GetBeefBellOwner and e:GetBeefBellOwner()==p then q=q-1000 end;if p.components.rider and p.components.rider:GetMount()==e then q=q-2000 end;if not k or q<k then b,k=e,q end end end;if not b then return 'none' end;local d=b.components.domesticatable;return string.format('Tame %.2f%% | Obey %.0f%%\nFood %.0f%%',d:GetDomestication()*100,d:GetObedience()*100,b.components.hunger:GetPercent()*100)]=]);watchdog(w)
elseif k=='cook' then
cancel(Q,'cooktask');kill(Q.cook);Q.cook=nil;kill(Q.cookroot);Q.cookroot=nil;p._mq4cook=nil;p._mq4cook2=nil
if not on then note('Craft Pot off');return end
local cooking=require('cooking');local w=movablePanel('cook','CraftPot',-305);Q.cook=w
local dish=icon(w,'cookpot',-165,0,116,true)
local label=text(w,32,'Craft Pot');label:SetPosition(68,18,0);label:SetColour(.94,.8,.55,1)
local sub=text(w,25,'0 / 4');sub:SetPosition(68,-20,0);sub:SetColour(.95,.90,.79,1)
register(w,'_mq4cook2')
local alias={cookedsmallmeat='smallmeat_cooked',cookedmonstermeat='monstermeat_cooked',cookedmeat='meat_cooked'}
local last
tick('cooktask',.35,function()
local inv=p.replica.inventory;local pot
for e in pairs(inv:GetOpenContainers() or {}) do if e.prefab=='cookpot' or e.prefab=='portablecookpot' or e.prefab=='archive_cookpot' then pot=e;break end end
if not pot or not pot.replica.container then
if last then dish('cookpot');label:SetString('Craft Pot');sub:SetString('0 / 4') end
last=nil;visible(w,false);return
end
visible(w,true)
local names,tags,items={},{},{};local c=pot.replica.container
for i=1,4 do local b=c:GetItemInSlot(i);if b then local n=alias[b.prefab] or b.prefab;items[#items+1]=n;names[n]=(names[n] or 0)+1;local d=cooking.ingredients[n];if d then for key,v in pairs(d.tags) do tags[key]=(tags[key] or 0)+v end end end end
local sig=tostring(pot.GUID)..':'..pot.prefab..':'..table.concat(items,',');if last==sig then return end;last=sig
local out={};if #items==4 then
local best=-math.huge
for n,r in pairs(cooking.recipes[pot.prefab] or {}) do local priority=r.priority or 0;if (r.weight or 1)>0 and priority>=best and r.test(pot.prefab,names,tags) then if priority>best then out={};best=priority end;out[#out+1]={n=r.name or n,r=r} end end
table.sort(out,function(a,b) return a.n<b.n end)
end
if #items<4 then
dish('cookpot');label:SetString('Craft Pot');sub:SetString(#items..' / 4')
elseif #out==0 then dish('cookpot');label:SetString('Unknown recipe');sub:SetString('4 / 4')
elseif #out==1 then
local r=out[1].r;dish(out[1].n);label:SetString(name(out[1].n))
if type(r.health)=='number' and type(r.hunger)=='number' and type(r.sanity)=='number' then sub:SetString(string.format('HP %+.0f   Food %+.1f   San %+.0f',r.health,r.hunger,r.sanity)) else sub:SetString('4 / 4') end
else
dish(out[1].n);label:SetString(name(out[1].n));sub:SetString('Possible result (+'..(#out-1)..')')
end
visible(w,true)
end)
elseif k=='light' then
cancel(Q,'lighttask');if not on then note('Auto Light off');return end
local rank={lantern=1,torch=2,lighter=3}
tick('lighttask',.75,function()
if not TheWorld.state.isnight or p:HasTag('playerghost') or editing() or TheFrontEnd:GetActiveScreen()~=p.HUD then return end
local inv=p.replica.inventory;if not inv or inv:GetEquippedItem(EQUIPSLOTS.HANDS) or inv:GetActiveItem() or inv:IsHeavyLifting() then return end
local best,score
local function scan(items) for _,i in pairs(items or {}) do local r=rank[i.prefab];if r and i:IsValid() and not i:HasTag('fueldepleted') and (not score or r<score) then best,score=i,r end end end
scan(inv:GetItems());local bag=inv:GetOverflowContainer();if bag then scan(bag:GetItems()) end
if best then inv:EquipActionItem(best) end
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
local v=q.foodvalues[item.GUID];local est=false
if not v then v=recipe[item.prefab];est=true end
if not v then return '' end
return string.format('\n%sHP %+.1f  Food %+.1f  San %+.1f',est and '~ ' or '',v[1],v[2],v[3])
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
if ok and type(a)=='number' and type(b)=='number' and type(c)=='number' then out[#out+1]=string.format('%d,%.1f,%.1f,%.1f;',i.GUID,a,b,c) end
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
local W,H=TheSim:GetScreenSize();local scale=math.min(W/1280,H/720);if scale<=0 then return end
for i=#Q.damagepop,1,-1 do
local v=Q.damagepop[i];local t=GetTime()-v.start
if t>=.85 then kill(v.w);table.remove(Q.damagepop,i)
else
local ents=rawget(_G,'Ents');local target=ents and ents[v.id]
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
remote([=[p._mq5damage=function(_,d) local n=d and d.damageresolved;local t=d and (d.redirected or d.target);if t and type(n)=='number' and n>0 then TheNet:SystemMessage('M5X:damage:'..t.GUID..','..string.format('%.1f',n)) end end;p:ListenForEvent('onhitother',p._mq5damage)]=])
elseif k=='fuel' then
cancel(Q,'fueltask')
if not on then note('Auto Fuel off');return end
-- Use the ordinary inventory action, never create fuel or modify percentages.
local lamps={lantern=true};local fuels={lightbulb=1,fireflies=2}
local last=0
tick('fueltask',1,function()
if p:HasTag('playerghost') or editing() or TheFrontEnd:GetActiveScreen()~=p.HUD then return end
local inv=p.replica.inventory;if not inv or inv:GetActiveItem() or inv:IsHeavyLifting() then return end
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
local picker=p.components and p.components.playeractionpicker
if not picker or not picker.GetUseItemActions then return end
local actions=picker:GetUseItemActions(lamp,best,true)
for _,a in ipairs(actions or {}) do
if a.action==ACTIONS.ADDFUEL or a.action==ACTIONS.ADDWETFUEL then
last=GetTime();inv:ControllerUseItemOnItemFromInvTile(lamp,best);break
end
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
local ys={fire=-180,ride=-300,buff=-420};w:SetPosition(165,ys[k],0);w:SetClickable(false)
local icons={fire='torch',ride='saddle_basic',buff='jellybeans'}
local title={fire='Burn time',ride='Ride timer',buff='Buff timers'}
local seticon=icon(w,icons[k],-112,0,45,true)
local heading=text(w,23,title[k]);heading:SetPosition(20,36,0);heading:SetColour(.94,.8,.55,1)
local label=text(w,20,'--');label:SetPosition(20,-11,0);label:SetColour(.98,.91,.77,1)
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
local function launch()
 local p=ThePlayer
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
  for _,k in ipairs({"range","armor","rarity"}) do clean(p._mq6,k,"_mq4local"..k) end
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
   p._mq7.smartplan=nil;p._mq7.preview=nil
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
 Networking_SystemMessage("QoL 1.7.8 R10: stable farming")
 TheSim:SetPersistentString("mq4_pack",s,false,function()
  local ok,err=pcall(function() rawset(_G,"MW_CSS_OPENING",false);f()("menu") end)
  if not ok then Networking_SystemMessage(tostring(err)) end
 end)
 
end
TheSim:QueryServer("https://raw.githubusercontent.com/wellsmoke93-cmd/dst-mobile-qol./da4bf83acecde37ccc50ba4713a260a0fe90bffe/client_qol_v178_icons_r9.lua",function(a,b)
 if a and b then
  local m,e=loadstring(a);if not m then Networking_SystemMessage(tostring(e));return end
  TheSim:SetPersistentString("mq6_pack",a,false,function()
   TheSim:QueryServer("https://raw.githubusercontent.com/wellsmoke93-cmd/dst-mobile-qol./418b6eb724346ae9ff69214c8cb00311982143ee/farm_warly_stable_r10.lua",function(c,d)
    if c and d then local m,e=loadstring(c);if not m then Networking_SystemMessage(tostring(e));return end;TheSim:SetPersistentString("mq7_pack",c,false,function()
     TheSim:QueryServer("https://raw.githubusercontent.com/wellsmoke93-cmd/dst-mobile-qol./709c47da09c378b13fba8eea770765201076ac15/farm_plant_stable_r10.lua",function(g,h)
      if not g or not h then Networking_SystemMessage("Smart planting download failed");launch();return end
      local m,e=loadstring(g);if not m then Networking_SystemMessage(tostring(e));return end
      TheSim:SetPersistentString("mq7_plant",g,false,launch)
     end,"GET")
    end)
    else Networking_SystemMessage("Farm QoL download failed");launch() end
   end,"GET")
  end)
 else Networking_SystemMessage("Client QoL download failed; opening base menu");launch() end
end,"GET")
