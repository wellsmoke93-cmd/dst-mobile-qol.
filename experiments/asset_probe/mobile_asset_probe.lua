-- Survivor Toolkit / mobile UI and asset capability probe (v1).
-- Local client only. No RPC, world actions, persistent writes, asset registration, external execution or R72 modifications.
local function tell(s)
 local f=rawget(_G,"Networking_SystemMessage")
 if type(f)=="function" then pcall(f,"ST Probe: "..tostring(s)) end
 print("ST Probe: "..tostring(s))
end
local p=rawget(_G,"ThePlayer")
if not p or not p.HUD then tell("Enter a world and use LOCAL console");return end
local function get(o,k)
 local ok,v=pcall(function() return o and o[k] end)
 return ok and v or nil
end
local function has(o,k) return type(get(o,k))=="function" end
local function flag(o,k) return has(o,k) and "+" or "-" end
local function valid(w) return w and w.inst and w.inst:IsValid() end
local prior=p._st_asset_probe
if prior and prior.close then pcall(prior.close) end
local D={}
p._st_asset_probe=D
function D.close()
 if D.closed then return end
 D.closed=true
 if D.task then D.task:Cancel();D.task=nil end
 if valid(D.root) then D.root:Kill() end
 if p._st_asset_probe==D then p._st_asset_probe=nil end
end
local ok,err=pcall(function()
 local W=require("widgets/widget")
 local I=require("widgets/image")
 local B=require("widgets/imagebutton")
 local T=require("widgets/text")
 local sim=TheSim
 local atlasOK,atlasValue=pcall(function() return sim:AtlasContains("images/global.xml","square.tex") end)
 local platform=tostring(rawget(_G,"PLATFORM") or "unknown")
 local assetLine="Asset"..flag(_G,"Asset").." Prefab"..flag(_G,"Prefab").." Register"..flag(_G,"RegisterPrefabs").." Load"..flag(sim,"LoadPrefabs")
 local fileLine="io.open"..flag(rawget(_G,"io"),"open").." Resolve"..flag(_G,"softresolvefilepath").." FileExists"..flag(sim,"FileExists")
 local imageLine="AtlasContains"..flag(sim,"AtlasContains").."/"..(atlasOK and atlasValue and "OK" or "?").." SetTexture"..flag(I,"SetTexture").." LoadTexture"..flag(sim,"LoadTexture")
 local persistLine="Persistent R"..flag(sim,"GetPersistentString").." W"..flag(sim,"SetPersistentString").." erase"..flag(sim,"ErasePersistentString")
 local root=p.HUD:AddChild(W("STAssetProbe"))
 D.root=root
 root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_MIDDLE);root:SetPosition(0,0,0)
 if root.SetScaleMode and SCALEMODE_PROPORTIONAL then root:SetScaleMode(SCALEMODE_PROPORTIONAL) end
 local sw,sh=sim:GetScreenSize()
 if root.GetWorldScale then local s=root:GetWorldScale();if s and s.x>0 and s.y>0 then local f=math.min(1,sw*.84/(730*s.x),sh*.80/(510*s.y));root:SetScale(f,f,f) end end
 local C={ink={.045,.040,.034,1},brown={.13,.105,.075,1},edge={.53,.39,.22,1},gold={.93,.74,.40,1},pale={.99,.92,.75,1},green={.43,.77,.55,1},muted={.71,.66,.55,1}}
 local function rect(parent,x,y,w,h,c)
  local q=parent:AddChild(I("images/global.xml","square.tex"))
  q:SetPosition(x,y,0);q:ScaleToSize(w,h);q:SetTint(c[1],c[2],c[3],c[4]);q:SetClickable(false);return q
 end
 local function label(parent,x,y,n,s,c)
  local t=parent:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,n,s));t:SetPosition(x,y,0);t:SetColour(c[1],c[2],c[3],c[4]);t:SetClickable(false);return t
 end
 local function button(parent,x,y,w,caption,fn)
  local b=parent:AddChild(B("images/global.xml","square.tex","square.tex","square.tex"))
  b:SetPosition(x,y,0);b.scale_on_focus=false;b.move_on_click=false
  if b.ForceImageSize then b:ForceImageSize(w,48) else b.image:ScaleToSize(w,48);b.size_x=w;b.size_y=48 end
  b.image:SetTint(.35,.25,.13,1);label(b,0,0,24,caption,C.pale);b:SetOnClick(fn);return b
 end
 rect(root,2,-3,726,500,C.ink)
 rect(root,0,0,720,494,C.edge)
 rect(root,0,0,714,488,C.brown)
 rect(root,0,206,704,2,C.gold)
 label(root,0,226,30,"SURVIVOR TOOLKIT | ASSET TEST",C.pale)
 -- Original compass sigil defined as a compact indexed bitmap; contiguous runs share one native rectangle.
 -- No legacy item icons, external texture, emoji or imported art.
 local pixels={
 ".......g.......",
 "......gGg......",
 ".....gGoGg.....",
 "....gG.o.Gg....",
 "...gG..o..Gg...",
 "..gG...o...Gg..",
 ".gG....o....Gg.",
 "gGoooooXoooooGg",
 ".gG....o....Gg.",
 "..gG...o...Gg..",
 "...gG..o..Gg...",
 "....gG.o.Gg....",
 ".....gGoGg.....",
 "......gGg......",
 ".......g.......",
 }
 local pal={g=C.edge,G=C.gold,o=C.muted,X=C.pale}
 rect(root,0,108,116,116,C.ink)
 rect(root,0,108,112,112,C.edge)
 rect(root,0,108,108,108,C.brown)
 local glyph=root:AddChild(W("OriginalCompass"))
 glyph:SetPosition(0,108,0);glyph:SetClickable(false)
 local center;local pieces=0;local unit=6
 for y,row in ipairs(pixels) do
  local x=1
  while x<=#row do
   local c=row:sub(x,x);local last=x
   while last<#row and row:sub(last+1,last+1)==c do last=last+1 end
   if pal[c] then
    local q=rect(glyph,((x+last)/2-8)*unit,(8-y)*unit,(last-x+1)*unit,unit,pal[c])
    pieces=pieces+1;if c=="X" then center=q end
   end
   x=last+1
  end
 end
 local active=false
 local status=label(root,0,35,23,"Native original icon | OFF",C.muted)
 button(root,-116,-203,210,"Toggle icon",function()
  active=not active
  local c=active and C.green or C.pale
  center:SetTint(c[1],c[2],c[3],c[4])
  status:SetString("Native original icon | "..(active and "ON" or "OFF"))
  status:SetColour(c[1],c[2],c[3],c[4])
  tell("native icon toggle "..(active and "ON" or "OFF"))
 end)
 button(root,116,-203,210,"Close",D.close)
 local rows={"Platform: "..platform.."  |  Draw pieces: "..pieces,assetLine,fileLine,imageLine,persistLine,"+ = API present only; not a custom file load."}
 for i,s in ipairs(rows) do label(root,0,7-(i-1)*29,21,s,C.pale) end
 tell(assetLine.." | "..fileLine)
 tell(imageLine.." | "..persistLine)
 tell("Native original icon rendered by Lua; close console to view. Test auto-closes in 90s.")
 D.task=p:DoTaskInTime(90,function() D.task=nil;D.close() end)
end)
if not ok then D.close();tell("UI test failed: "..tostring(err)) end
