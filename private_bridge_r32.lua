-- R32: private owner-targeted native RPC. No announcement or system chat transport.
return function(owner)
 local prior=rawget(_G,"MQ192_BRIDGE");if prior and prior.close then pcall(prior.close) end
 local B={state="idle",handlers={},parts={},last=0,attempt=0,owner=owner};rawset(_G,"MQ192_BRIDGE",B)
 local ns="dst_mobile_qol_r32_private"
 local uid=owner.userid
 if type(uid)~="string" or uid=="" then if TheNet.GetUserID then local ok,v=pcall(TheNet.GetUserID,TheNet);if ok then uid=v end end end
 local nonce=tostring(owner.GUID).."_"..tostring(math.floor(GetTime()*1000)).."_"..tostring(owner):gsub("[^%w]","")
 local function valid() return ThePlayer==owner and owner:IsValid() and rawget(_G,"MQ192_BRIDGE")==B end
 local function state(s)
  if B.state==s then return end;B.state=s
  local screen=rawget(_G,"MW_CSS_INSTANCE")
  if screen and screen.inst and screen.inst:IsValid() and TheFrontEnd:GetActiveScreen()==screen and screen.Refresh then pcall(screen.Refresh,screen) end
  if s=="ready" and B.onready then pcall(B.onready) end
 end
 local function execute(code)
  if not valid() or type(uid)~="string" or uid=="" or not TheNet.SendRemoteExecute then return false end
  local x,y,z=owner.Transform:GetWorldPosition()
  local wrapper="local p;for _,q in ipairs(AllPlayers or {}) do if q.userid=="..string.format("%q",uid).." then p=q;break end end;if not p or not p:IsValid() then return end;"..code
  local ok,e=pcall(TheNet.SendRemoteExecute,TheNet,wrapper,x,z);if not ok then B.error=tostring(e) end;return ok
 end
 local cleanup=[=[
 local function clear()
  for _,k in ipairs({"_hr","_mhp","_mdt","_bossTask","_bs","_mq5food","_mq5buff","_mq5fire","_mq5ride","_mq192boss","_mq192mob","_mq192mount"}) do
   if p[k] then pcall(function() p[k]:Cancel() end);p[k]=nil end
  end
  if p._mq5damage then pcall(function() p:RemoveEventCallback("onhitother",p._mq5damage) end);p._mq5damage=nil end
 end
 ]=]
 local function incoming(_,player,n,seq,index,count,part)
  if not valid() or player~=owner or n~=nonce or type(part)~="string" or #part>200 or type(seq)~="number" or type(index)~="number" or type(count)~="number" or index%1~=0 or count%1~=0 or count<1 or count>24 or index<1 or index>count then return end
  local now=GetTime();B.last=now
  if count==1 then
   if part=="ACK" then state("ready");return end
   local fn=B.deliver;if fn then pcall(fn,part) end;return
  end
  local P=B.parts[seq]
  if not P or P.count~=count then P={count=count,received=0,t=now,parts={}};B.parts[seq]=P end
  if not P.parts[index] then P.parts[index]=part;P.received=P.received+1 end
  if P.received==count then B.parts[seq]=nil;local fn=B.deliver;if fn then pcall(fn,table.concat(P.parts)) end end
 end
 if TheWorld.ismastersim then B.state="local";B.ready=function() return true end;B.close=function() end;return B end
 local popupmap=rawget(_G,"MOD_POPUPS_BY_POPUP_CODE");local lookup=rawget(_G,"GetPopupFromPopupCode");local rpc=rawget(_G,"CLIENT_RPC")
 if (type(popupmap)~="table" and type(lookup)~="function") or type(rpc)~="table" or not rpc.RecievePopupMessage then
  B.state="unsupported";B.ready=function() return false end;B.probe=function() Networking_SystemMessage("QoL: в этой сборке нет адресного RPC") end;return B
 end
 local receiver={SendMessageToClient=incoming};local oldmap;local wrapper
 if type(popupmap)=="table" then oldmap=popupmap[ns];popupmap[ns]={[1]=receiver}
 else
  wrapper=function(code,mod) if code==1 and mod==ns then return receiver end;return lookup(code,mod) end
  rawset(_G,"GetPopupFromPopupCode",wrapper)
 end
 local init=cleanup..[=[
 if not CLIENT_RPC or not CLIENT_RPC.RecievePopupMessage or not SendRPCToClient or type(p.userid)~="string" or p.userid=="" then return end
 local old=p._mq192private
 if not old or old.nonce~=NONCE then
  if old and old.task then old.task:Cancel() end
  clear()
  local S={nonce=NONCE,expires=GetTime()+24,seq=0};p._mq192private=S
  function S.emit(msg)
   if p._mq192private~=S or GetTime()>S.expires or type(msg)~="string" or #msg>4320 then return end
   S.seq=S.seq+1;local count=math.max(1,math.ceil(#msg/180))
   for i=1,count do
    SendRPCToClient(CLIENT_RPC.RecievePopupMessage,p.userid,1,NAMESPACE,S.nonce,S.seq,i,count,msg:sub((i-1)*180+1,i*180))
   end
  end
  S.task=p:DoPeriodicTask(2,function()
   if p._mq192private~=S or GetTime()>S.expires then
    S.task:Cancel();if p._mq192private==S then clear();p._mq192private=nil end
   end
  end)
 end
 local S=p._mq192private;S.expires=GetTime()+24;S.emit("ACK")
 ]=]
 init=init:gsub("NONCE",function() return string.format("%q",nonce) end):gsub("NAMESPACE",function() return string.format("%q",ns) end)
 function B.ready() return valid() and B.state=="ready" end
 function B.probe()
  if not valid() then return end
  if B.state=="ready" or (B.state=="checking" and GetTime()-(B.started or 0)<8) then return end
  B.attempt=B.attempt+1;B.started=GetTime();state("checking")
  if not execute(init) then state("failed") end
 end
 function B.send(code)
  if not B.ready() then return false end
  local prefix="local S=p._mq192private;if not S or S.nonce~="..string.format("%q",nonce).." then return end;local _mq_local=false;local _mq_emit=S.emit;"
  return execute(prefix..code)
 end
 local heartbeat="local S=p._mq192private;if S and S.nonce=="..string.format("%q",nonce).." then S.expires=GetTime()+24;S.emit('ACK') end"
 local lastbeat=0
 B.task=owner:DoPeriodicTask(1,function()
  if not valid() then if B.task then B.task:Cancel();B.task=nil end;return end
  local now=GetTime();for id,t in pairs(B.parts) do if now-t.t>4 then B.parts[id]=nil end end
  if B.state=="checking" and now-(B.started or now)>8 then state("failed")
  elseif B.state=="ready" then
   if now-B.last>19 then state("failed");return end
   if now-lastbeat>=7 then lastbeat=now;execute(heartbeat) end
  end
 end)
 function B.close()
  if B.ready() then execute(cleanup.."local S=p._mq192private;if S and S.nonce=="..string.format("%q",nonce).." then clear();if S.task then S.task:Cancel() end;p._mq192private=nil end") end
  if B.task then B.task:Cancel();B.task=nil end
  if type(popupmap)=="table" and popupmap[ns] and popupmap[ns][1]==receiver then popupmap[ns]=oldmap end
  if wrapper and rawget(_G,"GetPopupFromPopupCode")==wrapper then rawset(_G,"GetPopupFromPopupCode",lookup) end
 end
 return B
end
