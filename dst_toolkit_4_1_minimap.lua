-- DST Toolkit 4.1 / native module
-- Native player map texture, never reveal/scan unexplored land. No server traffic.
local WIDTH,HEIGHT=190,132
local UPS=0.15
local UV={1,1.35,1.75}
local function frontend()return rawget(_G,"TheFrontEnd") end
local function try(o,k,...)
 if not o or type(o[k])~="function" then return false end
 return pcall(o[k],o,...)
end
local function active(q)
 local fe=frontend()
 if not fe or type(fe.GetActiveScreen)~="function" then return false end
 local ok,s=try(fe,"GetActiveScreen")
 return ok and s==q.hud
end
local function live(q)
 return not q.closed and rawget(_G,"ThePlayer")==q.p and rawget(_G,"TheWorld")==q.world and q.p.HUD==q.hud
end
local function shown(q)
 return live(q) and active(q) and q.open and not q.anchor._tkPhoneHidden and not rawget(_G,"TK_HUD_HIDDEN") and not rawget(_G,"MW_BP_SCREEN")
end
local function vis(w,on)
 if w and w._tkMinimapShown~=on then w._tkMinimapShown=on;if on then w:Show() else w:Hide() end end
end
local function rect(root,x,y,w,h,r,g,b,a)
 local im=root:AddChild(require("widgets/image")("images/global.xml","square.tex"))
 im:SetPosition(x,y,0);im:SetSize(w,h);im:SetClickable(false)
 local tint=rawget(_G,"TK_HUD_TINT");if tint then tint(root,im,r,g,b,a,"panel") else im:SetTint(r,g,b,a) end
 return im
end
local function label(root,x,y,s,n)
 local t=root:AddChild(require("widgets/text")(rawget(_G,"CHATFONT") or rawget(_G,"NUMBERFONT") or rawget(_G,"UIFONT"),n,s));t:SetPosition(x,y,0);t:SetColour(.98,.91,.76,1);t:SetClickable(false);return t
end
local function button(root,x,y,w,h,text,fn)
 local make=rawget(_G,"TK_MAKE_BUTTON");local b=make and make(root,w,h,"slot") or root:AddChild(require("widgets/imagebutton")("images/global.xml","square.tex","square.tex","square.tex"))
 local fix=rawget(_G,"TK_FIX_BUTTON");if fix then fix(b,w,h) else b.scale_on_focus=false;b.move_on_click=false;if b.ForceImageSize then b:ForceImageSize(w,h) elseif b.image then b.image:SetSize(w,h) end end
 b:SetPosition(x,y,0);b:SetClickable(true);b:SetOnClick(fn)
 local t=label(b,0,0,text,20);return b,t
end
local function mayStop(q)
 if active(q) then return true end
 -- The native screen stack may contain MapScreen beneath a modal console.
 local fe=frontend();local stack=fe and fe.screenstack
 if type(stack)~="table" then return false end
 for _,scr in ipairs(stack) do if scr.name=="MapScreen" or (scr.minimap and scr.minimap.minimap==q.map) then return false end end
 return true
end
local function release(q)
 if q.frame then q.frame:Cancel();q.frame=nil end
 -- Renderer might now belong to native MapScreen. Never turn its map off.
 if q.owns and mayStop(q) then local ok,v=try(q.map,"IsVisible");if ok and v then try(q.map,"ToggleVisibility") end end
 q.owns=false
end
local function close(q)
 if q.closed then return end
 release(q);q.closed=true
 if q.task then q.task:Cancel();q.task=nil end
 if q.controls and q.controls.ToggleMap==q.wrapper then q.controls.ToggleMap=q.original end
 if q.anchor then q.anchor:Kill() end
 if q.p._tkMinimap==q then q.p._tkMinimap=nil end
 if q.p._mq4minimap==q.root then q.p._mq4minimap=nil end
 if q.p._mq4minimaproot==q.anchor then q.p._mq4minimaproot=nil end
end
local function panel(q)
 vis(q.mapbody,q.open and q.hasTexture)
 vis(q.zoom,q.open and q.canZoom)
 q.collapseText:SetString(q.open and "-" or "+")
end
local function zoom(q)
 if not q.open or not q.canZoom or not active(q) then return end
 local n=q.uv%#UV+1
 if try(q.img,"SetUVScale",UV[n],UV[n]) then q.uv=n;q.zoomText:SetString(n==1 and "1x" or (n==2 and "1.3x" or "1.7x")) end
end
local function failed(q,msg)
 q.error=msg
 if not q.warned then q.warned=true;local report=rawget(_G,"TK_REPORT");if report then pcall(report,"minimap",msg) else print("Toolkit: "..msg) end end
 -- No blank/fabricated map. The root is no longer an active panel.
 close(q)
end
local function update(q)
 if not live(q) then close(q);return end
 if not shown(q) then release(q);q.centered=false;return end
 local ok,v=try(q.map,"IsVisible")
 if not ok then failed(q,"Миникарта недоступна на этой версии игры.");return end
 if q.frame then return end
 -- Only own a render pulse if it was previously inactive. Do not steal a
 -- rendering session held by another mod, the vanilla map, or engine.
 if not v then
  -- Only recenter when this renderer is free. Native MapScreen resets its
  -- own offset when shown. We never modify its global zoom or fog.
  if not q.centered then
   if type(q.map.ResetOffset)=="function" then try(q.map,"ResetOffset") end
   q.centered=true
  end
  if not try(q.map,"ToggleVisibility") then failed(q,"MiniMap renderer недоступен.");return end
  q.owns=true
 end
 local good,handle=try(q.map,"GetTextureHandle")
 if good and handle and handle~=0 then
  q.misses=0
  if q.handle~=handle then
   if not try(q.imagewidget,"SetTextureHandle",handle) then failed(q,"Текстура MiniMap недоступна.");return end
   q.handle=handle
   q.img:SetSize(q.mapw,q.maph)
  end
  if not q.hasTexture then q.hasTexture=true;q.root._mq4present=true;panel(q) end
 else
  q.misses=q.misses+1
  if q.hasTexture then q.hasTexture=false;q.root._mq4present=false;q.root:Hide() end
  if q.misses>=8 then failed(q,"Миникарта не получила нативную текстуру.");return end
 end
 -- Match original PC mod's one-render-frame throttle: one pulse every 150ms.
 -- Rendering updates happen in-engine, even though the same handle is reused.
 if q.owns then
  q.frame=q.p:DoTaskInTime(0,function()
   q.frame=nil
   if q.owns and mayStop(q) then local good2,v2=try(q.map,"IsVisible");if good2 and v2 then try(q.map,"ToggleVisibility") end end
   q.owns=false
  end)
 end
end
local function make(p)
 local world=rawget(_G,"TheWorld");local map=world and world.minimap and world.minimap.MiniMap
 if not map or type(map.GetTextureHandle)~="function" or type(map.IsVisible)~="function" or type(map.ToggleVisibility)~="function" then return nil,"Нативная миникарта не поддерживается этой версией игры." end
 local fe=frontend()
 if not fe or type(fe.GetActiveScreen)~="function" or type(p.DoTaskInTime)~="function" or type(p.DoPeriodicTask)~="function" then return nil,"Нет нативного экранного API миникарты." end
 local W=require("widgets/widget");local I=require("widgets/image")
 local anchor=p.HUD:AddChild(W("ToolkitMinimapAnchor"))
 anchor:SetHAnchor(ANCHOR_MIDDLE);anchor:SetVAnchor(ANCHOR_TOP);anchor:SetScaleMode(SCALEMODE_PROPORTIONAL);anchor:SetPosition(0,0,0);anchor:SetClickable(false)
 local root=anchor:AddChild(W("ToolkitMinimap"));root:SetClickable(false);root._mq4present=false;root.MW_bs=1;root.MW_mult=1;root._tkHud=true
 local sw,sh=1280,720;local ok,a,b=try(rawget(_G,"TheSim"),"GetScreenSize");if ok and type(a)=="number" and type(b)=="number" and a>0 and b>0 then sw,sh=a,b end
 local width=sw/math.min(sw/1280,sh/720)
 root:SetPosition(width*.19,-310,0)
 local mark=rawget(_G,"TK_HUD_MARK");if mark then mark(root) end
 local reg=rawget(_G,"TK_HUD_ANCHOR");if reg then reg(anchor) elseif rawget(_G,"TK_HUD_HIDDEN") then anchor:Hide() end
 local q={map=map,p=p,hud=p.HUD,world=world,anchor=anchor,root=root,open=true,uv=1,misses=0}
 p._tkMinimap=q;p._mq4minimap=root;p._mq4minimaproot=anchor
 q.mapbody=root:AddChild(W("MiniMapBody"));q.mapbody:SetClickable(false);q.mapbody:SetPosition(0,-18,0);q.mapbody:Hide()
 local bg=q.mapbody:AddChild(I("images/hud.xml","map.tex"));bg:SetClickable(false)
 local good,w,h=try(bg,"GetSize");local ratio=good and type(w)=="number" and type(h)=="number" and w>0 and h>0 and w/h or WIDTH/HEIGHT
 ratio=math.max(1.05,math.min(2.5,ratio));q.mapw=WIDTH;q.maph=math.min(148,WIDTH/ratio)
 -- Native map texture and its parchment background share exactly the same aspect.
 bg:SetSize(q.mapw,q.maph);bg:SetTint(1,1,1,.95)
 local iw=bg.inst and bg.inst.ImageWidget;local blends=rawget(_G,"BLENDMODE")
 if iw and blends and blends.Premultiplied then try(iw,"SetBlendMode",blends.Premultiplied) end
 local img=q.mapbody:AddChild(I());img:SetClickable(false);img:SetSize(q.mapw,q.maph)
 q.img=img;q.imagewidget=img.inst and img.inst.ImageWidget
 if not q.imagewidget or type(q.imagewidget.SetTextureHandle)~="function" then close(q);return nil,"Нативная текстура MiniMap не поддерживается." end
 if blends and blends.Additive then try(q.imagewidget,"SetBlendMode",blends.Additive) end
 q.canZoom=type(img.SetUVScale)=="function"
 -- Border only; map itself remains the game's genuine, undisclosed texture.
 rect(q.mapbody,0,q.maph/2+1,q.mapw+2,2,.77,.57,.31,.92)
 rect(q.mapbody,0,-q.maph/2-1,q.mapw+2,2,.77,.57,.31,.92)
 rect(q.mapbody,-q.mapw/2-1,0,2,q.maph,.77,.57,.31,.92)
 rect(q.mapbody,q.mapw/2+1,0,2,q.maph,.77,.57,.31,.92)
 local hy=q.maph/2+3
 rect(root,0,hy,194,40,.43,.31,.18,.95);rect(root,0,hy,190,36,.12,.08,.04,.96)
 label(root,-39,hy,"Карта",20)
 q.zoom,q.zoomText=button(root,29,hy,48,38,"1x",function()zoom(q)end)
 q.collapse,q.collapseText=button(root,75,hy,38,38,"-",function()
  if not active(q) or not live(q) then return end
  q.open=not q.open;if not q.open then release(q);q.centered=false end;panel(q)
 end)
 -- Until a valid real texture exists, never show an empty card or its header.
 root:Hide()
 local controls=p.HUD.controls
 if controls and type(controls.ToggleMap)=="function" then
  q.controls=controls;q.original=controls.ToggleMap
  q.wrapper=function(self,...)
   release(q);q.centered=false
   return q.original(self,...)
  end
  controls.ToggleMap=q.wrapper
 end
 local sim=rawget(_G,"TheSim")
 if sim and type(sim.GetPersistentString)=="function" then
  sim:GetPersistentString("mw_bp_pos",function(ok,data)
   if not ok or type(data)~="string" or not live(q) then return end
   for line in data:gmatch("[^\n]+") do local key,x,y=line:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$")
    x,y=tonumber(x),tonumber(y);if key=="_mq4minimap" and x and y and x==x and y==y and math.abs(x)<10000 and math.abs(y)<10000 then root:SetPosition(x,y,0);break end
   end
  end)
  sim:GetPersistentString("mw_bp_mult",function(ok,data)
   if not ok or type(data)~="string" or not live(q) then return end
   for line in data:gmatch("[^\n]+") do local key,m=line:match("^([^=]+)=([%d%.]+)$");m=tonumber(m)
    if key=="_mq4minimap" and m and m==m then m=math.max(.25,math.min(4,m));root.MW_mult=m;root:SetScale(m,m,m);break end
   end
  end)
 end
 q.task=p:DoPeriodicTask(UPS,function()
  local ok,err=pcall(update,q);if not ok then failed(q,"Миникарта остановлена: "..tostring(err));return end
  if not q.closed and q.hasTexture then root:Show() end
 end)
 update(q);if not q.closed and q.hasTexture then root:Show() end
 return not q.closed and q or nil,q.error
end
local last
return function(on)
 if on=="get" then return last end
 if not on then
  local p=rawget(_G,"ThePlayer");local q=last or (p and p._tkMinimap)
  if q then close(q) end;last=nil;return true
 end
 if last and live(last) then return true end
 if last then close(last);last=nil end
 local p=rawget(_G,"ThePlayer");if not p or not p.HUD then return false,"Нет игрового HUD." end
 if p._tkMinimap then close(p._tkMinimap) end
 local ok,q,err=pcall(make,p)
 if not ok then
  if p._tkMinimap then close(p._tkMinimap) end
  print("Toolkit: миникарта недоступна ("..tostring(q)..")")
  return false,"Миникарта недоступна."
 end
 if not q then if err then print("Toolkit: "..err) end;return false,err end
 last=q;return true
end
