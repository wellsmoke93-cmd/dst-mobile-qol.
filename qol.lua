-- DST Mobile QoL 4: bootstrap v1.1 (strict globals)
if not rawget(_G,"ThePlayer") or not ThePlayer.HUD then if rawget(_G,"Networking_SystemMessage") then Networking_SystemMessage("QoL: switch to Local console in your world") else print("QoL: switch to Local console in your world") end;return end
local s=[====[
return function(k,on)
 if k=="menu" then
  rawset(_G,"MW_CSS_OPENING",false)
  rawset(_G,"MW_L",function(u) if not u then return TheSim:GetPersistentString("mq4_pack",function(ok,t) if ok and t then assert(loadstring(t))()("menu") end end) end;TheSim:QueryServer(u,function(a,b) if a and b then local f,e=loadstring(a);if f then local ok,err=pcall(f);if not ok then Networking_SystemMessage(tostring(err)) end else Networking_SystemMessage(tostring(e)) end else Networking_SystemMessage("Download failed") end end,"GET") end)
  rawset(_G,"MW_TB","https://raw.githubusercontent.com/jarlini69420-bit/Read-only-Public-Clipboard-/main/");local N=Networking_SystemMessage;local R={};local function c(k,v)return string.format([=[TheSim:GetPersistentString("mq4_pack",function(o,s) local a,e=pcall(function() assert(o and s,"Install QoL first");assert(loadstring(s))()(%q,%s) end);if not a then Networking_SystemMessage(tostring(e)) end end)]=],k,tostring(v)) end;for i,k in ipairs({"boss","cook","light","beef"}) do R[i]={number="M4-"..i,label=({"BOSS HP (host)","CRAFT POT","AUTO LIGHT","BEEFALO HUD (host)"})[i],parts={{mode="local",text=c(k,true).." --M"},{mode="local",label="Remove now",text=c(k,false)}}} end;rawset(_G,"MQ4_ROWS",R);TheSim:QueryServer(rawget(_G,"MW_TB").."commandscreen.lua",function(a,b) if not a or not b then N("Download failed");return end;local r,n=a:gsub("local function build%(list%)","local function build(list) local rows=rawget(_G,'MQ4_ROWS'); for i=#rows,1,-1 do table.insert(list,1,rows[i]) end",1);if n~=1 then N("Manager changed");return end;local o,e=pcall(function() assert(loadstring(r))() end);if not o then N(tostring(e)) end end,"GET")
  return
 end
 local p=assert(ThePlayer,'Enter your world first')
 local h=ChatHistory
 local Q=p._mq4 or {}
 p._mq4=Q
 local function note(s) Networking_SystemMessage('QoL: '..s) end
 local function cancel(t,key) if t[key] then t[key]:Cancel();t[key]=nil end end
 local function kill(w) if w then w:Kill() end end
 local function text(w,size,s,font) local t=w:AddChild(require('widgets/text')(font or NUMBERFONT,size,s));t:SetClickable(false);return t end
 local function panel(name,anchor,y)
  local w=p.HUD:AddChild(require('widgets/widget')(name));w:SetHAnchor(ANCHOR_MIDDLE);w:SetVAnchor(anchor);w:SetPosition(0,y,0);w:SetClickable(false);w:Hide();return w
 end
 local function tick(key,interval,fn)
  Q[key]=p:DoPeriodicTask(interval,function() local ok,e=pcall(fn);if not ok then cancel(Q,key);note(key..': '..tostring(e)) end end,0)
 end
 local function remote(code)
  if TheWorld.ismastersim then assert(loadstring('local p=ThePlayer;'..code:gsub('TheNet:SystemMessage','ChatHistory:OnSystemMessage')))()
  else local x,y,z=p.Transform:GetWorldPosition();TheNet:SendRemoteExecute('local p=ConsoleCommandPlayer();'..code,x,z) end
 end
 local function hook()
  if h.OnSystemMessage==h._mq4hook then return end
  local old=h.OnSystemMessage
  h._mq4hook=function(s,m,...)
   if type(m)=='string' then
    local id=m:sub(1,4)
    if id=='M4B:' or id=='M4F:' then
     local q=ThePlayer and ThePlayer._mq4;local w=q and q[id=='M4B:' and 'boss' or 'beef']
     if w and w.recv then local ok,e=pcall(w.recv,w,m:sub(5));if not ok then w:Hide();note(tostring(e)) end end;return
    end
   end
   return old(s,m,...)
  end
  h.OnSystemMessage=h._mq4hook
 end
 local function server(key,period,prefix,scan)
  local code='if p.'..key..' then p.'..key..':Cancel();p.'..key..'=nil end;'
  if scan then code=code..'local function scan() '..scan..' end;local last; p.'..key..'=p:DoPeriodicTask('..period..',function() local ok,m=pcall(scan);if not ok then m="error:"..tostring(m);p.'..key..':Cancel();p.'..key..'=nil end;if m~=last then last=m;TheNet:SystemMessage('..string.format('%q',prefix)..'..m) end end,0)' end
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
  if Q.beef then kill(Q.beef);Q.beef=nil end
  if p._mwbh then kill(p._mwbh);p._mwbh=nil end
  if p._bt then cancel(p,'_bt');if p._bw then kill(p._bw);p._bw=nil end end
  if not on then server('_bs',3,'M4F:');note('Beefalo HUD off');return end
  hook();local w=panel('BeefaloHUD',ANCHOR_TOP,-130);Q.beef=w
  w.label=text(w,32,'Connecting...');w:Show()
  function w:recv(m) self.got=true;if m:sub(1,6)=='error:' then note(m);self:Hide() elseif m=='none' then self:Hide() else self.label:SetString(m);self:Show() end end
  server('_bs',3,'M4F:',[=[local x,y,z=p.Transform:GetWorldPosition();local b,k;for _,e in ipairs(TheSim:FindEntities(x,y,z,30,{'beefalo'},{'INLIMBO'})) do local c=e.components;if e.prefab=='beefalo' and c.domesticatable and c.hunger and (not c.health or not c.health:IsDead()) then local q=p:GetDistanceSqToInst(e);if e.GetBeefBellOwner and e:GetBeefBellOwner()==p then q=q-1000 end;if p.components.rider and p.components.rider:GetMount()==e then q=q-2000 end;if not k or q<k then b,k=e,q end end end;if not b then return 'none' end;local d=b.components.domesticatable;return string.format('Tame %.2f%% | Obey %.0f%%\nFood %.0f%%',d:GetDomestication()*100,d:GetObedience()*100,b.components.hunger:GetPercent()*100)]=]);watchdog(w)
 elseif k=='cook' then
  cancel(Q,'cooktask');kill(Q.cook);Q.cook=nil
  if not on then note('Craft Pot off');return end
  local cooking=require('cooking');local w=panel('CraftPot',ANCHOR_TOP,-195);Q.cook=w
  local label=text(w,30,'');label:SetColour(.94,.8,.55,1)
  local alias={cookedsmallmeat='smallmeat_cooked',cookedmonstermeat='monstermeat_cooked',cookedmeat='meat_cooked'}
  local last
  tick('cooktask',.35,function()
   local inv=p.replica.inventory;local pot
   for e in pairs(inv:GetOpenContainers() or {}) do if e.prefab=='cookpot' or e.prefab=='portablecookpot' or e.prefab=='archive_cookpot' then pot=e;break end end
   if not pot or not pot.replica.container then last=nil;w:Hide();return end
   local names,tags,items={},{},{};local c=pot.replica.container
   for i=1,4 do local b=c:GetItemInSlot(i);if b then local n=alias[b.prefab] or b.prefab;items[#items+1]=n;names[n]=(names[n] or 0)+1;local d=cooking.ingredients[n];if d then for key,v in pairs(d.tags) do tags[key]=(tags[key] or 0)+v end end end end
   local sig=pot.prefab..':'..table.concat(items,',');if last==sig then return end;last=sig
   local out={};if #items==4 then
    local best=-math.huge
    for n,r in pairs(cooking.recipes[pot.prefab] or {}) do local priority=r.priority or 0;if (r.weight or 1)>0 and priority>=best and r.test(pot.prefab,names,tags) then if priority>best then out={};best=priority end;out[#out+1]=name(r.name or n) end end
    table.sort(out)
   end
   label:SetString(#items<4 and ('Craft Pot: '..#items..'/4') or (#out==0 and 'Craft Pot: unknown recipe' or table.concat(out,' / ')));w:Show()
  end)
 elseif k=='light' then
  cancel(Q,'lighttask');if not on then note('Auto Light off');return end
  local rank={lantern=1,torch=2,lighter=3}
  tick('lighttask',.75,function()
   if not TheWorld.state.isnight or p:HasTag('playerghost') then return end
   local inv=p.replica.inventory;if not inv or inv:GetEquippedItem(EQUIPSLOTS.HANDS) or inv:GetActiveItem() or inv:IsHeavyLifting() then return end
   local best,score
   local function scan(items) for _,i in pairs(items or {}) do local r=rank[i.prefab];if r and i:IsValid() and not i:HasTag('fueldepleted') and (not score or r<score) then best,score=i,r end end end
   scan(inv:GetItems());local bag=inv:GetOverflowContainer();if bag then scan(bag:GetItems()) end
   if best then inv:EquipActionItem(best) end
  end)
 else error('Unknown feature '..tostring(k)) end
 note(k..' enabled')
end
]====]
local f,e=loadstring(s)
if not f then Networking_SystemMessage(tostring(e));return end
TheSim:SetPersistentString("mq4_pack",s,false,function()
 local ok,err=pcall(function() rawset(_G,"MW_CSS_OPENING",false);f()("menu") end)
 if not ok then Networking_SystemMessage(tostring(err)) end
end)
