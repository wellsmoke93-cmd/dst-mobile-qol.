-- DST Toolkit 4.5.5 / server module
if not TheWorld or not TheWorld.ismastersim then return nil end
-- Runs on the host/shard only. Standard named mod RPCs, no chat or dynamic entity netvars.
local NS="DST_Toolkit_23";local HPNS="DST_Toolkit_HP26";local POPNS="dst_toolkit_hp_popup27"
local shared=rawget(_G,"TK_SHARE_SERVER")
if not shared then
 shared={subscribers={},flags={boss=false,mobhp=false},owner=nil,task=nil}
 rawset(_G,"TK_SHARE_SERVER",shared)
end
shared.version=27;shared.hpRangeRevision=3;shared.native=shared.native or {};shared.serial=shared.serial or {};shared.serialPlayers=shared.serialPlayers or {}
local function popupSend(uid,kind,...)
 if type(uid)~="string" or uid=="" or not CLIENT_RPC or not CLIENT_RPC.ShowPopup or type(SendRPCToClient)~="function" then return false end
 local ok,v=pcall(SendRPCToClient,CLIENT_RPC.ShowPopup,uid,1,POPNS,true,kind,...)
 return ok and v~=false
end
local function send(uid,message)
 if type(uid)~="string" or uid=="" or type(message)~="string" or #message>8192 then return false end
 if shared.native[uid] and popupSend(uid,"DATA",message) then return true end
 local r=CLIENT_MOD_RPC and CLIENT_MOD_RPC[NS] and CLIENT_MOD_RPC[NS].Data
 if not r or type(SendModRPCToClient)~="function" then return false end
 local ok,value=pcall(SendModRPCToClient,r,uid,message);return ok and value~=false
end
local function validplayer(p) return p and p.IsValid and p:IsValid() and type(p.userid)=="string" and p.userid~="" end
local function networkid(e)
 if e.Network and type(e.Network.GetNetworkID)=="function" then local ok,v=pcall(e.Network.GetNetworkID,e.Network);if ok then return tonumber(v) end end
end
local bosses={};for name in ("deerclops deerclops_mutated bearger bearger_mutated moose dragonfly klaus beequeen toadstool toadstool_dark antlion stalker_atrium stalker alterguardian_phase1 alterguardian_phase2 alterguardian_phase3 eyeofterror twinofterror1 twinofterror2 nightmarewerepig stalker_forest crabking malbatross warg warg_mutated spat leif leif_sparse spiderqueen lordfruitfly daywalker daywalker2 shadowthrall_hands shadowthrall_horns shadowthrall_wings shadowthrall_mouth shadowthrall_parasite mutateddeerclops mutated_deerclops mutatedbearger mutated_bearger mutatedwarg mutated_warg minotaur ancientguardian shadow_knight shadow_rook shadow_bishop sharkboi alterguardian_phase1_lunarrift alterguardian_phase4_lunarrift bat_boss bat_boss_shadow rocky_boss rocky_boss_shadow charlie_boss shrouden vault_pillar_guard wagboss_robot worm_boss worm_boss_shadow worm_boss_head worm_boss_shadow_head"):gmatch("%S+") do bosses[name]=true end
local function bossEntity(e) return bosses[e.prefab] or e:HasTag("epic") or e:HasTag("boss") or e:HasTag("deerclops") or e:HasTag("bearger") or e:HasTag("minotaur") or e:HasTag("spiderqueen") end
local function hp(e)
 local h=e.components and e.components.health
 if h and type(h.IsDead)=="function" then local ok,dead=pcall(h.IsDead,h);if ok and dead then return end end
 if h and not e:HasTag("isdead") and type(h.currenthealth)=="number" and type(h.maxhealth)=="number" and h.currenthealth==h.currenthealth and h.currenthealth>0 and h.currenthealth<math.huge and h.maxhealth>0 and h.maxhealth<math.huge then return h.currenthealth,h.maxhealth end
end
function shared:sendFlags(uid)
 self.last=self.last or {};self.last[uid]=nil;if self.refs then self.refs[uid]=nil end
 send(uid,"TKSHARE:mobhp:"..(self.flags.mobhp and "1" or "0"));send(uid,"TKSHARE:boss:"..(self.flags.boss and "1" or "0"))
end
function shared:sendData(uid,key,message)
 self.last=self.last or {};local by=self.last[uid] or {};self.last[uid]=by
 local prev=by[key];local now=GetTime()
 if not prev or prev.message~=message or now-prev.sent>=1.35 then
  if send(uid,message) then by[key]={message=message,sent=now} end
 end
end
function shared:sendEntities(uid,rows)
 if type(uid)~="string" or uid=="" then return false end
 local r=CLIENT_MOD_RPC and CLIENT_MOD_RPC[HPNS] and CLIENT_MOD_RPC[HPNS].Snapshot
 if not shared.native[uid] and (not r or type(SendModRPCToClient)~="function") then return false end
 self.refs=self.refs or {}
 local sig={}
 local n=math.min(24,#rows)
 for i=1,n do local v=rows[i];sig[i]=tostring(v.e.GUID or i)..":"..string.format("%.3f:%.3f",v.a,v.b) end
 sig=table.concat(sig,";");local now=GetTime();local prev=self.refs[uid]
 if prev and prev.sig==sig and now-prev.at<1.35 then return true end
 self.hpseq=(self.hpseq or 0)+1;local seq=self.hpseq
 local parts=math.max(1,math.ceil(n/6))
 for part=1,parts do
  local args={}
  for i=(part-1)*6+1,math.min(part*6,n) do local v=rows[i];args[#args+1]=v.e;args[#args+1]=v.a;args[#args+1]=v.b end
  local sent=self.native[uid] and popupSend(uid,"HP",seq,part,parts,unpack(args))
  if not sent and r and type(SendModRPCToClient)=="function" then local ok,value=pcall(SendModRPCToClient,r,uid,seq,part,parts,unpack(args));sent=ok and value~=false end
  if not sent then return false end
 end
 self.refs[uid]={sig=sig,at=now};return true
end
function shared:subscribe(player,version)
 if (version~=23 and version~=25 and version~=26 and version~=27) or not validplayer(player) then return end
 if self.owner and not validplayer(self.owner) then if self.task then self.task:Cancel();self.task=nil end;self.owner=nil;self.flags={boss=false,mobhp=false} end
 self.native[player.userid]=version==27 and true or nil
 self.subscribers[player.userid]=player;self.flagtime=self.flagtime or {};self.flagtime[player.userid]=GetTime();self.versions=self.versions or {};self.versions[player.userid]=version;self:sendFlags(player.userid);send(player.userid,"TKPROTO:25");send(player.userid,"TKPROTO:26");if version==27 then send(player.userid,"TKPROTO:27");send(player.userid,"TKREADY:27") end
end
function shared:poll()
 if not validplayer(self.owner) then
  self.flags={mobhp=false,boss=false}
  for uid,pl in pairs(self.subscribers) do if validplayer(pl) then self:sendFlags(uid) else self.subscribers[uid]=nil end end
  if self.task then self.task:Cancel();self.task=nil end;self.owner=nil;return
 end
 for uid,pl in pairs(self.subscribers) do
  if not validplayer(pl) or pl.userid~=uid then self.subscribers[uid]=nil;self.native[uid]=nil;self.serial[uid]=nil;self.serialPlayers[uid]=nil;if self.versions then self.versions[uid]=nil end;if self.last then self.last[uid]=nil end;if self.refs then self.refs[uid]=nil end;if self.flagtime then self.flagtime[uid]=nil end
  elseif uid~=self.owner.userid or self.native[uid] then
   self.flagtime=self.flagtime or {}
   if not self.flagtime[uid] or GetTime()-self.flagtime[uid]>=4 then
    self.flagtime[uid]=GetTime()
    send(uid,"TKSHARE:mobhp:"..(self.flags.mobhp and "1" or "0"));send(uid,"TKSHARE:boss:"..(self.flags.boss and "1" or "0"))
   end
   local x,y,z=pl.Transform:GetWorldPosition();local out,refs={},{};local boss,dist
   local ok,ents=pcall(TheSim.FindEntities,TheSim,x,y,z,35,nil,{"INLIMBO","FX","playerghost","isdead","wall","structure"})
   if ok then
    for _,e in ipairs(ents) do
     if e~=pl and e:IsValid() then
      local a,b=hp(e);local id=a and networkid(e)
      if a then
       local d=pl:GetDistanceSqToInst(e);local priority=d-(e:HasTag("player") and 10000 or (e.components.combat and e.components.combat.target and type(e.components.combat.target.HasTag)=="function" and e.components.combat.target:HasTag("player")) and 5000 or 0)
       if self.flags.mobhp and d<=1225 and not e:HasTag("wall") and not e:HasTag("structure") then refs[#refs+1]={e=e,a=a,b=b,d=priority} end
       if id and id>0 and self.flags.mobhp and d<=1225 and not e:HasTag("wall") and not e:HasTag("structure") then out[#out+1]={s=string.format("%d,%.3f,%.3f;",id,a,b),legacy=string.format("%d,%.0f,%.0f;",id,a,b),d=priority,id=id} end
       if self.flags.boss and bossEntity(e) and d<=900 then
        local pc=pl.components and pl.components.combat;local ec=e.components and e.components.combat
        local rank=d-(((pc and pc.target==e) or (ec and ec.target==pl)) and 1000 or 0)
        if not dist or rank<dist or rank==dist and (e.GUID or 0)<(boss.e.GUID or 0) then boss={e=e,a=a,b=b,id=id or e.GUID or 1};dist=rank end
       end
      end
     end
    end
    if self.flags.mobhp then
     if self.native[uid] then self:sendData(uid,"scan","TKSCAN27:"..tostring(#refs)) end
     table.sort(refs,function(a,b)return a.d==b.d and (a.e.GUID or 0)<(b.e.GUID or 0) or a.d<b.d end)
     if self.versions and (self.versions[uid] or 0)>=26 then self:sendEntities(uid,refs) end
     table.sort(out,function(a,b)return a.d==b.d and a.id<b.id or a.d<b.d end);local list={};for i=1,math.min(24,#out) do list[i]=(self.versions and (self.versions[uid] or 23)>=25) and out[i].s or out[i].legacy end
     self:sendData(uid,"mobhp","M5X:mobhp:"..(#list>0 and table.concat(list) or (#refs>0 and "error:network-id" or "none")))
    end
    if self.flags.boss then self:sendData(uid,"boss","M4B:"..(boss and string.format((self.versions and (self.versions[uid] or 23)>=25) and "%s|%.3f|%.3f|%d" or "%s|%.0f|%.0f|%d",boss.e.prefab,boss.a,boss.b,boss.id) or "none")) end
   end
  end
 end
end
function shared:setFlag(player,key,on,native)
 if (key~="mobhp" and key~="boss") or not validplayer(player) then return end
 if self.owner and self.owner~=player then
  if validplayer(self.owner) then return end
  if self.task then self.task:Cancel();self.task=nil end
  self.flags={boss=false,mobhp=false}
 end
 self.owner=player;self.flags[key]=not not on
 if native then self.native[player.userid]=true;self.subscribers[player.userid]=player;self.versions=self.versions or {};self.versions[player.userid]=27;self:sendFlags(player.userid);send(player.userid,"TKREADY:27") end
 for uid,pl in pairs(self.subscribers) do if validplayer(pl) and uid~=player.userid then self:sendFlags(uid) end end
 if self.flags.mobhp or self.flags.boss then
  if not self.task then self.task=player:DoPeriodicTask(.4,function() shared:poll() end,0) end
 elseif self.task then self.task:Cancel();self.task=nil end
end
-- Control runs only from the admin's normal remote console, not from popup subscription.
function shared:control(uid,key,on,seq)
 if not TheWorld or not TheWorld.ismastersim or type(uid)~="string" or uid=="" or (key~="hello" and key~="mobhp" and key~="boss") then return false end
 local player
 for _,v in ipairs(AllPlayers or {}) do if v.userid==uid then player=v;break end end
 if not player and type(ConsoleCommandPlayer)=="function" then local p=ConsoleCommandPlayer();if p and p.userid==uid then player=p end end
 if not validplayer(player) then return false end
 if key=="hello" then self:subscribe(player,27);send(uid,"TKREADY:27");return true end
 if self.serialPlayers[uid]~=player then self.serialPlayers[uid]=player;self.serial[uid]={} end
 self.serial[uid]=self.serial[uid] or {};local by=self.serial[uid]
 if type(seq)~="number" or (by[key] and seq<by[key]) then return false end;by[key]=seq
 for _,k in ipairs({"_bossTask","_tkMobHP","_epanim"}) do local t=player[k];if t and t.Cancel then t:Cancel();player[k]=nil end end
 self:setFlag(player,key,on,true);return true
end
local maps=rawget(_G,"MOD_POPUPS_BY_POPUP_CODE")
if type(maps)=="table" then
 maps[POPNS]=maps[POPNS] or {};local entry=maps[POPNS][1] or {};maps[POPNS][1]=entry
 if type(MOD_POPUP_IDS)=="table" then MOD_POPUP_IDS[POPNS]=MOD_POPUP_IDS[POPNS] or {[1]="TK27Health"} end
 entry.id="TK27Health";entry.mod_name=POPNS;entry.code=1
 entry.validaterpcfn=function(op,ver)return op=="SUBSCRIBE" and ver==27 end
 entry.Close=function(self,player,op,ver)
  if op~="SUBSCRIBE" or ver~=27 or not validplayer(player) then return end
  local svc=rawget(_G,"TK_SHARE_SERVER");if svc then svc:subscribe(player,27) end
 end
 entry.fn=function(player,show,kind,...)
  if show~=true or player~=ThePlayer then return end
  if kind=="DATA" then local f=rawget(_G,"TK_RECEIVE_PACKET");if f then f(...) end
  elseif kind=="HP" then local f=rawget(_G,"TK_RECEIVE_HP26");if f then f(...) end end
 end
end
-- Version notification is optional; legacy clients ignore it.
if type(AddModRPCHandler)=="function" and not (MOD_RPC and MOD_RPC[NS] and MOD_RPC[NS].Subscribe) then
 AddModRPCHandler(NS,"Subscribe",function(player,version)local svc=rawget(_G,"TK_SHARE_SERVER");if svc then svc:subscribe(player,version) end end)
end
if type(AddClientModRPCHandler)=="function" and not (CLIENT_MOD_RPC and CLIENT_MOD_RPC[HPNS] and CLIENT_MOD_RPC[HPNS].Snapshot) then
 AddClientModRPCHandler(HPNS,"Snapshot",function(...) local f=rawget(_G,"TK_RECEIVE_HP26");if f then f(...) end end)
end
if type(AddClientModRPCHandler)=="function" and not (CLIENT_MOD_RPC and CLIENT_MOD_RPC[NS] and CLIENT_MOD_RPC[NS].Data) then
 AddClientModRPCHandler(NS,"Data",function(message)local f=rawget(_G,"TK_RECEIVE_PACKET");if f then f(message) end end)
end

return TK_SHARE_SERVER
