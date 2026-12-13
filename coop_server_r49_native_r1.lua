-- R49 native transport: fixed read-only requests via ClosePopup, private ShowPopup replies.
return function(hostuid)
 assert(TheWorld and TheWorld.ismastersim,"server only")
 assert(type(hostuid)=="string" and #hostuid>0,"host UID required")
 local ns="dst_mobile_qol_native_r1"
 local map=assert(rawget(_G,"MOD_POPUPS_BY_POPUP_CODE"),"no native popup map")
 assert(RPC and RPC.ClosePopup and CLIENT_RPC and CLIENT_RPC.ShowPopup and SendRPCToClient,"native popup RPC unavailable")
 local old=rawget(_G,"MQ197_NATIVE_SERVICE")
 if old and old.close then old.close(false) end
 local retired=rawget(_G,"MQ197_SERVICE");if retired and retired.close then pcall(retired.close,false) end
 local previous=map[ns];local popup={};local entry={[1]=popup}
 local S={version="r49_native_r1",host=hostuid,mode="all",allow={},blocked={},mask={},sessions={},rates={}}
 local keys={"boss","mobhp","damage","beef","mountstats","buff","fire","ride","food"}
 for _,k in ipairs(keys) do S.mask[k]=true end
 local scans={
  boss={period=.25,prefix="M5X:boss:",run=function(p) local _mq_local=false;
local x,y,z=p.Transform:GetWorldPosition();local pc=p.components.combat;local best,score
local extra={warg=true,spat=true,leif=true,leif_sparse=true,spiderqueen=true,lordfruitfly=true,daywalker=true,daywalker2=true,crabking=true,malbatross=true,klaus=true,shadowthrall_hands=true,shadowthrall_horns=true,shadowthrall_wings=true,shadowthrall_mouth=true,sharkboi=true}
for _,e in ipairs(TheSim:FindEntities(x,y,z,30,{'_combat'},{'INLIMBO','player','isdead'})) do
 local h=e.components.health
 if h and not h:IsDead() and h.maxhealth>0 and (e:HasTag('epic') or extra[e.prefab]) then
  local d=p:GetDistanceSqToInst(e);local c=e.components.combat
  if pc and pc.target==e then d=d-4000 elseif c and c.target==p then d=d-2000 elseif p._mq192bossid==e.GUID then d=d-350 end
  if not score or d<score then best,score=e,d end
 end
end
if not best then p._mq192bossid=nil;return 'none' end
p._mq192bossid=best.GUID
local id=_mq_local and best.GUID or (best.Network and tonumber(best.Network:GetNetworkID()))
if not id or id<=0 then return 'none' end
local h=best.components.health;local ph={};local t=best.components.healthtrigger
for n in pairs(t and t.triggers or {}) do if type(n)=='number' and n>0 and n<1 then ph[#ph+1]=n end end
table.sort(ph);for i,n in ipairs(ph) do ph[i]=string.format('%.3f',n) end
return string.format('%s|%d|%.0f|%.0f|%s',best.prefab,id,math.max(0,h.currenthealth),h.maxhealth,table.concat(ph,','))

end},
  mobhp={period=.35,prefix="M5X:mobhp:",run=function(p) local _mq_local=false;
local x,y,z=p.Transform:GetWorldPosition();local candidates={}
for _,e in ipairs(TheSim:FindEntities(x,y,z,30,{'_health'},{'INLIMBO','playerghost','wall','structure','isdead'})) do
 local h=e.components.health
 if e~=p and e:IsValid() and e.prefab and e.prefab:sub(1,4)~='boat' and e.prefab:sub(-6)~='eplant' and h and not h:IsDead() and h.maxhealth>0 then
  candidates[#candidates+1]={e=e,d=p:GetDistanceSqToInst(e)}
 end
end
table.sort(candidates,function(a,b) if a.d==b.d then return a.e.GUID<b.e.GUID end;return a.d<b.d end)
local out={}
for i=1,math.min(40,#candidates) do
 local e=candidates[i].e;local h=e.components.health;local f,c=e.components.follower,e.components.combat
 local k=e:HasTag('player') and 1 or f and f.leader==p and 2 or c and c.target==p and 5 or e:HasTag('hostile') and 4 or 3
 local id=_mq_local and e.GUID or (e.Network and tonumber(e.Network:GetNetworkID()))
 if id and id>0 then out[#out+1]=string.format('%d,%d,%.0f,%.0f;',id,k,math.max(0,h.currenthealth),h.maxhealth) end
end
return #out>0 and table.concat(out) or 'none'

end},
  mountstats={period=.5,prefix="M5X:mountstats:",run=function(p) local _mq_local=false;
local r=p.components.rider;local m=r and r:GetMount()
if not m or not m:IsValid() or m.prefab~='beefalo' then return 'none' end
local c=m.components;local h,d=c.health,c.domesticatable
if not h or h.maxhealth<=0 then return 'none' end
local tn=m.tendency;if (not tn or tn=='DEFAULT') and d then local best=0;for k,v in pairs(d.tendencies or {}) do if type(v)=='number' and v>best then best=v;tn=k end end end
local sd=c.rideable and c.rideable.saddle
local rem=m._bucktask and GetTaskRemaining and GetTaskRemaining(m._bucktask)
return string.format('%.0f|%.0f|%.1f|%s|%s|%.0f',h.currenthealth,h.maxhealth,d and d:GetDomestication()*100 or -1,tn or 'DEFAULT',sd and sd.prefab or '',type(rem)=='number' and rem or -1)

end},
  beef={period=3,prefix="M4F:",run=function(p) local _mq_local=false;local x,y,z=p.Transform:GetWorldPosition();local b,k;for _,e in ipairs(TheSim:FindEntities(x,y,z,30,{'beefalo'},{'INLIMBO'})) do local c=e.components;if e.prefab=='beefalo' and c.domesticatable and c.hunger and (not c.health or not c.health:IsDead()) then local q=p:GetDistanceSqToInst(e);if e.GetBeefBellOwner and e:GetBeefBellOwner()==p then q=q-1000 end;if p.components.rider and p.components.rider:GetMount()==e then q=q-2000 end;if not k or q<k then b,k=e,q end end end;if not b then return 'none' end;local d=b.components.domesticatable;return string.format('Tame %.2f%% | Obey %.0f%%\nFood %.0f%%',d:GetDomestication()*100,d:GetObedience()*100,b.components.hunger:GetPercent()*100)
end},
  food={period=3,prefix="M5X:food:",run=function(p) local _mq_local=false;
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

end},
  ride={period=1,prefix="M5X:ride:",run=function(p) local _mq_local=false;
local r=p.components.rider;local m=r and r:GetMount()
if not m or m.prefab~='beefalo' then return 'none' end
local n=m._bucktask and GetTaskRemaining and GetTaskRemaining(m._bucktask);if type(n)~="number" or n<0 then return 'none' end
return string.format('beefalo|%.0f|live;',n)

end},
  fire={period=1,prefix="M5X:fire:",run=function(p) local _mq_local=false;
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

end},
  buff={period=1,prefix="M5X:buff:",run=function(p) local _mq_local=false;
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

end},
 }
 local function valid(p) return p and p:IsValid() and type(p.userid)=="string" and p.userid~="" end
 local function find(uid) for _,p in ipairs(AllPlayers or {}) do if valid(p) and p.userid==uid then return p end end end
 local function allowed(p) return valid(p) and (p.userid==S.host or (S.mode=="all" and not S.blocked[p.userid]) or (S.mode=="selected" and S.allow[p.userid])) end
 local function enabled(p,k) return S.mask[k]~=nil and (p.userid==S.host or S.mask[k]) end
 local function mask(p)
  local out={};for _,k in ipairs(keys) do if S.mask[k] or (p and p.userid==S.host) then out[#out+1]=k end end;return table.concat(out,",")
 end
 local function log(e) print("QoL native server: "..tostring(e)) end
 local function packet(p,nonce,seq,msg)
  if not valid(p) or type(msg)~="string" or #msg>4320 then return end
  local count=math.max(1,math.ceil(#msg/100))
  for i=1,count do
   local part=msg:sub((i-1)*100+1,i*100)
   local wire=string.format("%d,%d,%d|",seq,i,count)..part
   local localrecv=ThePlayer==p and rawget(_G,"MQ197_NATIVE_RECEIVE")
   if localrecv then localrecv(nonce,wire) else SendRPCToClient(CLIENT_RPC.ShowPopup,p.userid,1,ns,true,nonce,wire) end
  end
 end
 local function emit(session,msg)
  if S.sessions[session.uid]~=session or GetTime()>session.expires or not allowed(session.p) then return end
  session.seq=session.seq+1
  local ok,e=pcall(packet,session.p,session.nonce,session.seq,msg);if not ok then log(e) end
 end
 local function stop(session,k)
  local sub=session.subs[k];if not sub then return end
  session.subs[k]=nil
  if sub.task then sub.task:Cancel() end
  if sub.fn and session.p and session.p.RemoveEventCallback then pcall(session.p.RemoveEventCallback,session.p,"onhitother",sub.fn) end
 end
 local function drop(session,notify)
  if notify and valid(session.p) then pcall(packet,session.p,session.nonce,session.seq+1,"DENIED") end
  for _,k in ipairs(keys) do stop(session,k) end
  if S.sessions[session.uid]==session then S.sessions[session.uid]=nil end
 end
 local function update()
  local sessions={};for _,session in pairs(S.sessions) do sessions[#sessions+1]=session end
  for _,session in ipairs(sessions) do
   if not allowed(session.p) then drop(session,true)
   else
    for _,k in ipairs(keys) do if not enabled(session.p,k) then stop(session,k) end end
    emit(session,"ACK:"..mask(session.p))
   end
  end
 end
 local function start(session,k)
  if session.subs[k] or not enabled(session.p,k) then return end
  local p=session.p;local sub={};session.subs[k]=sub
  if k=="damage" then
   sub.fn=function(_,d)
    if S.sessions[p.userid]~=session or session.subs[k]~=sub or GetTime()>session.expires or not allowed(p) or not enabled(p,k) then return end
    local now=GetTime();if now-(sub.window or -10)>=1 then sub.window=now;sub.count=0 end
    sub.count=(sub.count or 0)+1;if sub.count>12 then return end
    local n=d and d.damageresolved;local t=d and (d.redirected or d.target)
    if t and t:IsValid() and type(n)=="number" and n>0 and n<1e8 then
     local id; if t.Network and t.Network.GetNetworkID then local ok,v=pcall(t.Network.GetNetworkID,t.Network);if ok then id=tonumber(v) end end
     if id and id>0 then emit(session,"M5X:damage:"..id..","..string.format("%.1f",n)) end
    end
   end
   p:ListenForEvent("onhitother",sub.fn);return
  end
  local def=scans[k];if not def then session.subs[k]=nil;return end
  sub.task=p:DoPeriodicTask(def.period,function()
   if not allowed(p) or not enabled(p,k) or S.sessions[p.userid]~=session or session.subs[k]~=sub or GetTime()>session.expires then stop(session,k);return end
   local ok,m=pcall(def.run,p)
   if not ok then
    local now=GetTime();if not sub.lastError or now-sub.lastError>=30 then sub.lastError=now;log(k..": "..tostring(m):sub(1,160)) end
    if sub.last~="none" then sub.last="none";emit(session,def.prefix.."none") end;return
   end
   if type(m)=="string" and (m~=sub.last or GetTime()-(sub.lastsent or -100)>=4) then
    sub.last=m;sub.lastsent=GetTime();emit(session,def.prefix..m)
   end
  end,0)
 end
 local function receive(p,op,nonce,key,on)
  if not valid(p) or type(op)~="string" or type(nonce)~="string" or #nonce>96 or #nonce<1 or not nonce:match("^[%w_]+$") then return end
  local now=GetTime();local rate=S.rates[p.userid]
  if not rate or now-rate.t>=1 then rate={t=now,n=0};S.rates[p.userid]=rate end
  rate.n=rate.n+1;if rate.n>32 then return end
  local session=S.sessions[p.userid]
  if op=="hello" then
   if not allowed(p) then if session then drop(session,false) end;pcall(packet,p,nonce,1,"DENIED");return end
   if session and (session.nonce~=nonce or session.p~=p or now>session.expires) then drop(session,false);session=nil end
   if not session then
    local n=0;for _ in pairs(S.sessions) do n=n+1 end;if n>=16 then pcall(packet,p,nonce,1,"DENIED");return end
    session={p=p,uid=p.userid,nonce=nonce,seq=0,subs={}};S.sessions[p.userid]=session
   end
   session.expires=now+20;emit(session,"ACK:"..mask(p));return
  end
  if not session or session.p~=p or session.nonce~=nonce then return end
  if now>session.expires then drop(session,false);return end
  if not allowed(p) then drop(session,true);return end
  if op=="bye" then drop(session,false)
  elseif op=="sub" and type(key)=="string" and S.mask[key]~=nil and type(on)=="boolean" then
   session.expires=now+20
   if on and enabled(p,key) then start(session,key) else stop(session,key) end
  end
 end
 function S.configure(owner,mode,uid,key,on,nonce)
  if owner~=S.host or not find(owner) or type(nonce)~="string" or #nonce>96 then return end
  if mode=="all" or mode=="off" or mode=="selected" then S.mode=mode
  elseif mode=="allow" and type(uid)=="string" and #uid<=96 and find(uid) and uid~=S.host then S.allow[uid]=true;S.blocked[uid]=nil;if S.mode=="off" then S.mode="selected" end
  elseif mode=="revoke" and type(uid)=="string" then S.allow[uid]=nil;S.blocked[uid]=true
  elseif mode=="feature" and S.mask[key]~=nil and type(on)=="boolean" then S.mask[key]=on
  elseif mode~="status" then return end
  update()
  local out={"ADMIN",S.mode,mask()}
  for _,p in ipairs(AllPlayers or {}) do if valid(p) and p.userid~=S.host then
   local label=tostring(p.name or p.userid):gsub("[|;\r\n]"," "):sub(1,80)
   out[#out+1]=p.userid..";"..label..";"..(allowed(p) and "1" or "0")..";"..(S.sessions[p.userid] and "1" or "0")
  end end
  S.adminseq=(S.adminseq or 0)+1;pcall(packet,find(owner),nonce,S.adminseq,table.concat(out,"|"))
 end
 function S.close(notify)
  local closing={};for _,session in pairs(S.sessions) do closing[#closing+1]=session end;for _,session in ipairs(closing) do drop(session,notify~=false) end
  if S.task then S.task:Cancel();S.task=nil end
  if map[ns]==entry then map[ns]=previous end
  if rawget(_G,"MQ197_NATIVE_SERVICE")==S then rawset(_G,"MQ197_NATIVE_SERVICE",nil) end
 end
 function popup.validaterpcfn(op,nonce)
  if type(op)~="string" or #op>40 or type(nonce)~="string" or #nonce<1 or #nonce>96 or not nonce:match("^[%w_]+$") then return false end
  if op=="hello" or op=="bye" then return true end
  local k,v=op:match("^sub:([%w_]+):([01])$")
  return k~=nil and S.mask[k]~=nil and v~=nil
 end
 function popup:Close(p,op,nonce)
  if not popup.validaterpcfn(op,nonce) then return end
  local k,v=op:match("^sub:([%w_]+):([01])$")
  local ok,e
  if k then ok,e=pcall(receive,p,"sub",nonce,k,v=="1") else ok,e=pcall(receive,p,op,nonce,"",false) end
  if not ok then log(e) end
 end
 popup.fn=function() end
 map[ns]=entry
 rawset(_G,"MQ197_NATIVE_SERVICE",S)
 S.task=TheWorld:DoPeriodicTask(2,function()
  if not find(S.host) then S.close(false);return end
  local now=GetTime()
  local expired={};for _,session in pairs(S.sessions) do if not valid(session.p) or now>session.expires or not allowed(session.p) then expired[#expired+1]=session end end;for _,session in ipairs(expired) do drop(session,false) end
  for uid,rate in pairs(S.rates) do if now-rate.t>30 then S.rates[uid]=nil end end
 end)
 return S
end
