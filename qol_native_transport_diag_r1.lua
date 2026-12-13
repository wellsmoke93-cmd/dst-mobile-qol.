-- QoL native transport diagnostic, one-shot, no public chat, no gameplay changes.
-- Run on the world host first, then on one consenting guest in the same shard.
local P=rawget(_G,"ThePlayer")
if not P or not P.HUD or not TheWorld then print("QOL NET: enter world first");return end
local function report(s)
 s="QOL NET: "..tostring(s)
 print(s)
 if Networking_SystemMessage then Networking_SystemMessage(s) end
end
local old=rawget(_G,"QOL_NATIVE_DIAG")
if old and old.close then pcall(old.close) end
local NS="dst_qol_native_diagnostic_1"
local D={tasks={},received={},closed=false};rawset(_G,"QOL_NATIVE_DIAG",D)
local function valid() return not D.closed and ThePlayer==P and P:IsValid() end
local function later(t,f)
 local task=P:DoTaskInTime(t,function() if valid() then local ok,e=pcall(f);if not ok then report(e) end end end)
 D.tasks[#D.tasks+1]=task
end
local function mapping(obj)
 local map=rawget(_G,"MOD_POPUPS_BY_POPUP_CODE")
 if type(map)~="table" then return false end
 local previous=map[NS];local entry={[1]=obj};map[NS]=entry
 D.restore=function() if map[NS]==entry then map[NS]=previous end end
 return true
end
function D.close()
 if D.closed then return end;D.closed=true
 for _,t in ipairs(D.tasks) do pcall(function() t:Cancel() end) end
 if D.restore then D.restore() end
 if rawget(_G,"QOL_NATIVE_DIAG")==D then rawset(_G,"QOL_NATIVE_DIAG",nil) end
end
local rpc=rawget(_G,"RPC") or {}
local crpc=rawget(_G,"CLIENT_RPC") or {}
report("role="..(TheWorld.ismastersim and "HOST" or "GUEST").." ClosePopup="..tostring(rpc.ClosePopup).." ShowPopup="..tostring(crpc.ShowPopup).." RecievePopupMessage="..tostring(crpc.RecievePopupMessage))
local server=[=[
local NS="dst_qol_native_diagnostic_1"
local map=rawget(_G,"MOD_POPUPS_BY_POPUP_CODE")
local rpc=rawget(_G,"RPC") or {}
local crpc=rawget(_G,"CLIENT_RPC") or {}
assert(TheWorld and TheWorld.ismastersim,"not master simulation")
assert(type(map)=="table","no popup map on server")
assert(rpc.ClosePopup,"no ClosePopup on server")
assert(SendRPCToClient,"no SendRPCToClient")
local old=rawget(_G,"QOL_NATIVE_DIAG_SERVER")
if old and old.close then old.close() end
local S={seen={},count=0};rawset(_G,"QOL_NATIVE_DIAG_SERVER",S)
local previous=map[NS]
local obj={}
local entry={[1]=obj}
map[NS]=entry
function S.close()
 if map[NS]==entry then map[NS]=previous end
 if S.task then S.task:Cancel();S.task=nil end
 if rawget(_G,"QOL_NATIVE_DIAG_SERVER")==S then rawset(_G,"QOL_NATIVE_DIAG_SERVER",nil) end
end
local function log(s) print("QOL NET SERVER: "..tostring(s));local d=rawget(_G,"QOL_NATIVE_DIAG");if d and d.hostReport then d.hostReport(s) end end
function obj.validaterpcfn(op,nonce)
 return op=="probe" and type(nonce)=="string" and #nonce<=64 and nonce:match("^[%w_]+$")~=nil
end
function obj:Close(p,op,nonce)
 if not obj.validaterpcfn(op,nonce) or not p or not p:IsValid() or type(p.userid)~="string" or p.userid=="" then return end
 local now=GetTime();local prev=S.seen[p.userid]
 if prev and now-prev<1 then return end
 if S.count>=30 then return end;S.count=S.count+1;S.seen[p.userid]=now
 local x,y,z=p.Transform:GetWorldPosition()
 local label="no nearby mob";local best,dist
 for _,e in ipairs(TheSim:FindEntities(x,y,z,30,{"_health"},{"INLIMBO","player","playerghost","wall","structure"})) do
  local h=e.components and e.components.health
  if e:IsValid() and h and not h:IsDead() and type(h.currenthealth)=="number" and type(h.maxhealth)=="number" then
   local d=p:GetDistanceSqToInst(e);if not dist or d<dist then best,dist=e,d end
  end
 end
 if best then local h=best.components.health;local id="?"
  if best.Network and best.Network.GetNetworkID then local ok,v=pcall(best.Network.GetNetworkID,best.Network);if ok then id=tostring(v) end end
  label=string.format("%s id=%s HP=%.0f/%.0f",tostring(best.prefab),id,h.currenthealth,h.maxhealth)
 end
 log("RX hello from "..tostring(p.name or p.userid).." "..label)
 if crpc.ShowPopup then local ok,e=pcall(SendRPCToClient,crpc.ShowPopup,p.userid,1,NS,true,nonce,label);log("TX ShowPopup: "..(ok and "called" or tostring(e))) end
 if crpc.RecievePopupMessage then local ok,e=pcall(SendRPCToClient,crpc.RecievePopupMessage,p.userid,1,NS,nonce,label);log("TX RecievePopupMessage: "..(ok and "called" or tostring(e))) end
end
S.task=TheWorld:DoTaskInTime(120,function() S.task=nil;S.close() end)
log("READY ClosePopup="..tostring(rpc.ClosePopup).." ShowPopup="..tostring(crpc.ShowPopup).." RecievePopupMessage="..tostring(crpc.RecievePopupMessage))
]=]
local admin=false
if TheNet and TheNet.GetIsServerAdmin then local ok,v=pcall(TheNet.GetIsServerAdmin,TheNet);admin=ok and v==true end
if TheWorld.ismastersim or admin then
 D.hostReport=report
 if TheWorld.ismastersim then
  local f,e=loadstring(server);if not f then report(e);D.close();return end
  local ok,err=pcall(f);if not ok then report(err);D.close();return end
 else
  if not TheNet.SendRemoteExecute then report("no remote execution");D.close();return end
  local x,y,z=P.Transform:GetWorldPosition();local ok,e=pcall(TheNet.SendRemoteExecute,TheNet,server,x,z)
  report("remote install "..(ok and "sent; check server log for READY" or tostring(e)))
 end
 report("HOST: ask one guest to run same command; server closes after 120s")
 later(125,D.close)
 return
end
if not rpc.ClosePopup or not SendRPCToServer then report("FAIL: no native ClosePopup sender");D.close();return end
local nonce=tostring(P.GUID).."_"..tostring(math.floor(GetTime()*1000))
local function accept(channel,player,n,payload)
 if not valid() or player~=P or n~=nonce or type(payload)~="string" then return end
 if D.received[channel] then return end;D.received[channel]=true
 report("PASS "..channel.." | "..payload)
end
local obj={}
obj.fn=function(player,show,n,payload) if show==true then accept("ShowPopup",player,n,payload) end end
obj.SendMessageToClient=function(_,player,n,payload) accept("RecievePopupMessage",player,n,payload) end
if not mapping(obj) then report("FAIL: no client popup map");D.close();return end
local function probe()
 local ok,e=pcall(SendRPCToServer,rpc.ClosePopup,1,NS,"probe",nonce)
 report("TX ClosePopup: "..(ok and "called" or tostring(e)))
end
probe()
later(3,function() if not next(D.received) then probe() end end)
later(7,function() if not next(D.received) then probe() end end)
later(12,function()
 if not next(D.received) then report("FAIL: no reply; compare HOST RX and TX lines")
 else report("DONE: private native channel confirmed") end
 D.close()
end)
