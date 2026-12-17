-- Simulated widget API verifies lifecycle and toggle; not an engine/device test.
local scripts={}
local allocated=0
local live=0
local function obj(kind)
 local w={kind=kind,children={},inst={IsValid=function(self)return self.valid~=false end}}
 w.inst.valid=true
 allocated=allocated+1;live=live+1
 function w:AddChild(c) self.children[#self.children+1]=c;return c end
 function w:Kill() if not self.inst.valid then return end;self.inst.valid=false;live=live-1;for _,c in ipairs(self.children) do c:Kill() end end
 for _,key in ipairs({"SetPosition","SetTint","SetHAnchor","SetVAnchor","SetScale","SetScaleMode","SetClickable","SetColour","ScaleToSize","ForceImageSize","SetTexture"}) do w[key]=function(self,...) self[key.."_args"]={...} end end
 function w:SetString(s) self.text=s end
 function w:SetOnClick(fn) self.onclick=fn end
 function w:GetWorldScale() return {x=1,y=1} end
 return w
end
local function class(kind)
 local c={SetTexture=function() end}
 setmetatable(c,{__call=function(_,...) local w=obj(kind);if kind=="button" then w.image=w:AddChild(obj("image")) end;if kind=="text" then w.text=select(3,...) end;return w end})
 return c
end
package.preload["widgets/widget"]=function() return class("widget") end
package.preload["widgets/image"]=function() return class("image") end
package.preload["widgets/imagebutton"]=function() return class("button") end
package.preload["widgets/text"]=function() return class("text") end
TheSim={GetScreenSize=function()return 1920,1080 end,AtlasContains=function()return true end}
ThePlayer={HUD=obj("hud")}
function ThePlayer:DoTaskInTime(_,fn) local task={fn=fn};function task:Cancel()self.cancelled=true end;return task end
ANCHOR_MIDDLE=1;SCALEMODE_PROPORTIONAL=1;CHATFONT=1;PLATFORM="MOCK"
package.preload["widgets/screen"]=function() return class("screen") end
local now=0
function GetTime() return now end
local player=ThePlayer
function player:IsValid() return true end
local hud=player.HUD
local function timer(_,n,f) return {fn=f,Cancel=function(self) self.off=true end} end
hud.inst.DoPeriodicTask=timer
local menu=obj("menu");menu.root=menu:AddChild(obj("root"));menu.BuildQoL=true;menu.tabs={};menu.pgt=true
function menu:Refresh() self.count=(self.count or 0)+1 end
local top=menu
TheFrontEnd={GetActiveScreen=function()return top end,PushScreen=function(_,s)top=s end,PopScreen=function(_,s)assert(top==s);top=menu;s:Kill() end}
MW_CSS_INSTANCE=menu
MQ4_OPEN_MENU=function()end
local allowed=false
MQ192_BRIDGE={owner=player,can=function() return allowed end}
local q={anim={},boss={},mobhp={},mobhptask={},damageanim={},buffvis={},firevis={}}
player._mq4=q
local before={}
for k,v in pairs(q) do before[k]=v end
local calls,pending={},{}
local function apply(k,on)
 calls[#calls+1]={k,on}
 if k=="light" then q.lighttask=on and {} or nil
 elseif k=="day" then player._mq6={daytask={}}
 elseif k=="heal" then error("simulated failure") end
end
local file=assert(io.open(arg[1],"r"))
local source=file:read("*a");file:close()
local api={assert(source:match("local knownFeatures=[^\n]+")), "local pending,apply=..."}
for _,name in ipairs({"MQ4_IS_ON","MQ4_AVAILABLE","MQ4_APPLY_NOW","MQ196_PENDING"}) do
 local start=assert(source:find('rawset(_G,"'..name..'",function(',1,true))
 local last=assert(source:find(name=="MQ196_PENDING" and "end)" or "\n    end)",start,true))
 api[#api+1]=source:sub(start,last+(name=="MQ196_PENDING" and 3 or 8))
end
assert((loadstring or load)(table.concat(api,"\n")))(pending,apply)
local f="toolkit/compass.lua"
local live0=live
dofile(f)
local st=assert(player._stk_compass)
local watch=st.watch
assert(st.launch and top==menu and #calls==0)
st.launch.onclick()
assert(top==st.screen and st.rows[1].last=="Включено" and st.rows[2].last=="Включено")
local function click(y,x)
 for _,w in ipairs(top.children[1].children) do
  if w.inst.valid then
   if x==-443 and w.kind=="button" and w.SetPosition_args[1]==x and w.SetPosition_args[2]==y then w.onclick();return end
   if x==133 and w.kind=="widget" then for _,b in ipairs(w.children) do if b.kind=="button" and b.SetPosition_args[2]==y then b.onclick();return end end end
  end
 end
 error("missing button")
end
local function tab(i) click(178-(i-1)*94,-443) end
local function press(i) click(178-(i-1)*94,133) end
press(1);assert(st.armed=="boss" and #calls==0);now=5;watch.fn();assert(not st.armed)
press(2);tab(2);assert(not st.armed and #calls==0)
pending.light=true;press(1);assert(#calls==0);pending.light=nil
press(1);assert(#calls==1 and calls[1][1]=="light" and q.lighttask)
now=6;press(1);assert(#calls==1);press(1);assert(#calls==2 and q.lighttask==nil)
tab(5);press(2);assert(#calls==2 and st.rows[2].last=="Нет доступа")
local keys={}
for j=1,5 do tab(j);for _,r in ipairs(st.rows)do assert(not keys[r.key]);keys[r.key]=true end end
local count=0;for _ in pairs(keys)do count=count+1 end;assert(count==25)
for k,v in pairs(before)do assert(q[k]==v,k) end
local oldapply=MQ4_APPLY_NOW;MQ4_APPLY_NOW=function()error("stale")end
tab(2);press(1);assert(#calls==2);MQ4_APPLY_NOW=oldapply
CONTROL_CANCEL=123;top:OnControl(123,false);assert(top==menu and menu.count==1)
dofile(f);assert(watch.off and not st.launch);st=player._stk_compass;st.launch.onclick();assert(st.stop() and top==menu and live==live0)
assert(not player._stk_compass);MQ4_IS_ON=nil;dofile(f);assert(not player._stk_compass)
print("PASS: 25 unique keys, HP and timers intact, opt-in, expiry, blocked/pending, stale API, back/reload/unload")
