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
local function find(n,kind,text)
 if n.kind==kind and (text==nil or n.text==text) then return n end
 for _,child in ipairs(n.children) do local x=find(child,kind,text);if x then return x end end
end
local function button(root,caption)
 for _,child in ipairs(root.children) do if child.kind=="button" and find(child,"text",caption) then return child end end
end
local f="experiments/asset_probe/mobile_asset_probe.lua"
dofile(f)
local d=assert(ThePlayer._st_asset_probe);assert(d.root.inst.valid);assert(live>10 and live<150);print("PASS: native root and bounded widget count",live-1)
local on=assert(button(d.root,"Toggle icon"));on.onclick();assert(find(d.root,"text","Native original icon | ON"));on.onclick();assert(find(d.root,"text","Native original icon | OFF"));print("PASS: two-way toggle")
dofile(f);assert(not d.root.inst.valid and d.task==nil and d.closed);local d2=assert(ThePlayer._st_asset_probe);assert(d2~=d);print("PASS: restart cleanup")
button(d2.root,"Close").onclick();assert(ThePlayer._st_asset_probe==nil and live==1);print("PASS: manual close cleans widgets")
dofile(f);local d3=assert(ThePlayer._st_asset_probe);d3.task.fn();assert(ThePlayer._st_asset_probe==nil and live==1);print("PASS: timeout cleanup")
local orig=package.loaded["widgets/image"];package.loaded["widgets/image"]=function()error("mock render exception")end
dofile(f);assert(ThePlayer._st_asset_probe==nil and live==1);package.loaded["widgets/image"]=orig;print("PASS: failed construction cleans widgets")
