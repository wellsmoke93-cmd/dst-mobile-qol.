-- texlua tests/info.lua из каталога Nocturne
local now=0
function GetTime() return now end
local function obj(k,id,x,tags)
 local o={prefab=k,GUID=id,components={},replica={},tags=tags or {},events={},x=x,
  Network={GetNetworkID=function() return id end},
  Transform={GetWorldPosition=function() return x,0,0 end}}
 function o:IsValid() return not self.gone end
 function o:HasTag(k) return self.tags[k] end
 function o:GetDistanceSqToInst(e) return (e.x-self.x)^2 end
 function o:ListenForEvent(k,fn) self.events[k]=fn end
 function o:RemoveEventCallback(k,fn) assert(self.events[k]==fn);self.events[k]=nil end
 return o
end
local seen,live,damage={},0,nil
local function widget(name)
 local w={name=name}
 live=live+1;seen[name]=w
 function w:GetWorldScale() return {x=1,y=1} end
 function w:GetWorldPosition() return {x=0,y=0} end
 function w:AddChild(c) return c end
 function w:Show() self.show=true end
 function w:Hide() self.show=false end
 function w:Kill() self.killed=true end
 function w:SetString(s) if s:find("−") then damage=s end end
 for _,k in ipairs({"SetPosition","SetClickable","SetTint","SetScale","SetColour","ScaleToSize"}) do w[k]=function() end end
 return w
end
for _,k in ipairs({"widget","text","image"}) do package.loaded["widgets/"..k]=function(n) return widget(n or "text") end end
local p=obj("wilson",1,0);p.HUD={controls=widget("root")};p.userid="host"
local world={ismastersim=true,state={cycles=10,season="summer",phase="day",moonphase="full"},components={clock={GetTimeUntilPhase=function(_,v) assert(v=="dusk");return 14 end}}}
local boss=obj("deerclops",2,3,{epic=true});boss.components.health={currenthealth=610,maxhealth=1000};boss.components.healthtrigger={triggers={[.25]=1,[.5]=1}}
local mob=obj("hound",3,6,{hostile=true});mob.components.health={currenthealth=20,maxhealth=30};mob.components.combat={target=p}
local beef=obj("beefalo",4,1);beef.components.health={currenthealth=400,maxhealth=500}
beef.components.domesticatable={GetObedience=function() return .45 end,GetDomestication=function() return .2 end}
beef.components.hunger={GetPercent=function() return .15 end}
beef.components.rideable={saddle={prefab="saddle_basic",components={finiteuses={GetPercent=function() return .17 end}}}}
beef._bucktask=10;GetTaskRemaining=function(t) return t end
local flame=obj("grass",5,2,{smolder=true})
p.components.rider={GetMount=function() return beef end}
p.components.debuffable={debuffs={regen={inst={prefab="regen",components={timer={timers={x=1,y=2},GetTimeLeft=function(_,k) return k=="x" and 8 or 40 end}}}}}}
p.GetTemperature=function() return 66+now end
local guest=obj("wendy",6,1);guest.userid="guest";guest.name="Гость";guest.HUD={}
AllPlayers={p,guest};TheWorld=world;ThePlayer=p
local scans=0
TheSim={FindEntities=function() scans=scans+1;return {beef,mob,boss,flame} end,
 GetScreenSize=function() return 1280,720 end,GetScreenPos=function(_,x) return 300+x*80,250 end}
RPC={ClosePopup=1};CLIENT_RPC={ShowPopup=2};MOD_POPUPS_BY_POPUP_CODE={}
local message
function SendRPCToClient(...) message={...} end
local core=dofile("src/core.lua")
local mod=dofile("src/info.lua")
local A=core(p,world);mod(A)
for _,m in ipairs(A.modules) do assert(A.start(m.id));assert(type(m.rows(m))=="table") end
A.step()
local M=A.by
for _,m in ipairs(A.modules) do assert(m.state~="ошибка",m.id);assert(type(m.rows(m))=="table") end
assert(#A.modules==12 and scans==1)
assert(M.boss.progress==.61 and M.boss.rows()[5].value=="110")
assert(M.mobhp.reason:find("hound"))
assert(M.beef.progress==.2 and M.mountstats.progress==.17 and M.ride.reason:find("0:10"))
assert(M.buff.reason:find("0:08") and M.day.reason:find("0:14") and M.thermo.reason:find("тень"))
assert(M.smoke.reason:find("grass") and M.arrival.reason:find("2"))
assert(A.infoFrame and seen.NocturneVitals.show and seen.NocturneVital1.show and seen.NocturneVital2.show)
local n=live
p.events.onhitother(p,{damageresolved=23,target=mob})
now=.5;A.step()
assert(M.damage.reason:find("2.3") and damage=="−23.0" and live==n)
A.pauseAll();now=1;A.step();assert(not seen.NocturneVitals.show)
p.events.onhitother(p,{damageresolved=30,target=mob});assert(M.damage.rows()[4].value=="1")
A.pauseAll();A.menuOpen=true;now=1.5;A.step();assert(not seen.NocturneVitals.show)
A.menuOpen=false;now=2;A.step();assert(seen.NocturneVitals.show and live==n)
p.tags.playerghost=true;now=2.5;A.step();assert(not seen.NocturneVitals.show)
p.tags.playerghost=nil;now=3;A.step()
local ns="nocturne_observe_01";local service=MOD_POPUPS_BY_POPUP_CODE[ns][1]
assert(not service.validaterpcfn("bad","1"));service:Close(guest,"4","1");assert(not message)
M.share.rows(M.share)[2].tap()
service:Close(guest,"4","2");assert(message and message[2]=="guest" and message[7]:find("4:400"))
message=nil;service:Close(guest,"4","3");assert(not message)
now=4;A.step();service:Close(guest,"4","3");assert(message)
M.share.rows(M.share)[2].tap();message=nil;now=5;A.step();service:Close(guest,"4","4");assert(not message)
A.shutdown();assert(not MOD_POPUPS_BY_POPUP_CODE[ns] and seen.NocturneVitals.killed and not next(p.events))
world.ismastersim=false;ThePlayer=guest
local request
function SendRPCToServer(...) request={...} end
beef.components={}
local G=core(guest,world);mod(G)
G.start("share");G.start("beef")
G.step();now=6;G.step()
assert(request and request[4]=="4" and not G.by.beef.progress)
local fn=MOD_POPUPS_BY_POPUP_CODE[ns][1].fn
fn(guest,true,"wrong","4:400:500:0.2:0.45:0.15:10")
fn(guest,true,request[5],"4:400:500:2:0.45:0.15:10")
assert(not G.by.beef.progress)
fn(guest,true,request[5],"4:400:500:0.2:0.45:0.15:10")
now=7;G.step();assert(G.by.beef.progress==.2)
now=11;G.step();assert(not G.by.beef.progress)
G.shutdown();assert(not MOD_POPUPS_BY_POPUP_CODE[ns])
print("Обзор: 12 команд, общий поиск, таймеры, пауза, шкалы, разрешение и отзыв доступа, устаревшие данные, очистка — успешно")
