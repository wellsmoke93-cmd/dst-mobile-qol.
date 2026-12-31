-- DST Toolkit 4.3 / native module
-- Native player map texture, never reveal/scan unexplored land. No server traffic.
local WIDTH,HEIGHT=216,148
local UPS=0.15
local LEVELS={{zoom=3,uv=1},{zoom=1,uv=1.45},{zoom=1,uv=1.82}}
local NATIVE_LEVELS={{zoom=5},{zoom=2},{zoom=1}}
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
local function modal(q)
 local m=rawget(_G,"TK41_UI_MODAL")
 if type(m)=="function" then local ok,v=pcall(m,q.p);return not ok or not not v end
 return not not m
end
local function shown(q)
 return live(q) and active(q) and q.open and not q.anchor._tkPhoneHidden and not rawget(_G,"TK_HUD_HIDDEN") and not rawget(_G,"MW_BP_SCREEN") and not modal(q)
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
 local colour=rawget(_G,"TK_BUTTON_COLOUR")
 if colour then colour(b,.24,.17,.10,1) elseif b.image then b.image:SetTint(.24,.17,.10,1) end
 local t=label(b,0,0,text,26);return b,t
end
local function mayStop(q)
 if active(q) then return true end
 -- The native screen stack may contain MapScreen beneath a modal console.
 local fe=frontend();local stack=fe and fe.screenstack
 if type(stack)~="table" then return false end
 for _,scr in ipairs(stack) do if scr.name=="MapScreen" or (scr.minimap and scr.minimap.minimap==q.map) then return false end end
 return true
end
local function endPulse(q)
 if q.frame then q.frame:Cancel();q.frame=nil end
 if q.owns and mayStop(q) then local ok,v=try(q.map,"IsVisible");if ok and v then try(q.map,"ToggleVisibility") end end
 q.owns=false
end
local function restoreZoom(q)
 if q.savedZoom==nil then return end
 if mayStop(q) then
  local ok,z=try(q.map,"GetZoom")
  -- If another owner changed zoom, do not overwrite that owner's setting.
  if ok and type(z)=="number" and q.appliedZoom and math.abs(q.appliedZoom-z)<.1 and math.abs(q.savedZoom-z)>.01 then try(q.map,"Zoom",q.savedZoom-z) end
 end
 q.savedZoom=nil;q.appliedZoom=nil
end
local function release(q)
 endPulse(q);restoreZoom(q);q.centered=false
end
local function close(q)
 if q.closed then return end
 release(q);q.closed=true
 if q.task then q.task:Cancel();q.task=nil end
 if q.controls and q.controls.ToggleMap==q.wrapper then q.controls.ToggleMap=q.original end
 if q.hud and q.hud.OnBecomeInactive==q.inactiveWrapper then q.hud.OnBecomeInactive=q.inactiveOriginal end
 if q.anchor then q.anchor:Kill() end
 if q.p._tkMinimap==q then q.p._tkMinimap=nil end
 if q.p._mq4minimap==q.root then q.p._mq4minimap=nil end
 if q.p._mq4minimaproot==q.anchor then q.p._mq4minimaproot=nil end
end
local function panel(q)
 vis(q.mapbody,q.open and q.hasTexture and not q.fallback)
 vis(q.zoomOut,q.open and not q.fallback)
 vis(q.zoomIn,q.open and not q.fallback)
 vis(q.collapse,not q.fallback)
 vis(q.nativeButton,q.fallback==true)
 vis(q.header,q.fallback~=true)
 q.collapseText:SetString(q.open and "v" or "^")
end
local function level(q,d)
 if not q.open or q.fallback or not shown(q) then return end
 local n=math.max(1,math.min(#LEVELS,q.level+d))
 if n~=q.level then q.level=n;q.dirtyZoom=true end
end
local function fallback(q,msg)
 release(q)
 q.error=msg
 if not q.warned then q.warned=true;print("Toolkit: "..msg) end
 if q.nativeButton and q.controls and q.original then
  q.fallback=true;q.hasTexture=false;q.root._mq4present=true;panel(q);q.root:Show()
 else close(q) end
end
local function applyZoom(q)
 local ok,z=try(q.map,"GetZoom")
 if not ok or type(z)~="number" or z~=z or z<0 or z>100 then return false end
 if q.savedZoom==nil then q.savedZoom=z end
 local lvl=(q.canZoom and LEVELS or NATIVE_LEVELS)[q.level]
 -- Native minimap Zoom() is a delta. Klei MapWidget clamps to 1..20.
 if math.abs(z-lvl.zoom)>.02 then
  if not try(q.map,"Zoom",lvl.zoom-z) then return false end
  local good,new=try(q.map,"GetZoom")
  if not good or type(new)~="number" or new~=new then return false end
  q.appliedZoom=new
  if math.abs(new-lvl.zoom)>.15 then return false end
 else q.appliedZoom=z end
 if q.canZoom and not try(q.img,"SetUVScale",lvl.uv,lvl.uv) then
  q.canZoom=false;q.level=3
  return applyZoom(q) -- native zoom-only path, still three meaningful levels
 end
 if not try(q.map,"ResetOffset") then return false end
 q.centered=true;q.dirtyZoom=false
 return true
end
local function update(q)
 if not live(q) then close(q);return end
 local hidden=not active(q) or q.anchor._tkPhoneHidden or rawget(_G,"TK_HUD_HIDDEN") or rawget(_G,"MW_BP_SCREEN") or modal(q)
 if hidden then release(q);q.root:Hide();return end
 if q.fallback or not q.open then if not q.root._tkPhoneHidden then q.root:Show() end;return end
 if q.frame then return end
 local ok,v=try(q.map,"IsVisible")
 if not ok then fallback(q,"Миникарта недоступна на этой версии игры.");return end
 if v then
  -- Another renderer owns the shared map. Do not steal its zoom or texture.
  q.savedZoom=nil;q.appliedZoom=nil;q.centered=false;q.busy=(q.busy or 0)+1
  q.hasTexture=false;q.root:Hide()
  if q.busy>=8 then fallback(q,"Миникарта занята; доступна обычная карта.") end
  return
 end
 q.busy=0
 if not q.centered or q.dirtyZoom then
  if not applyZoom(q) then fallback(q,"Нативный масштаб миникарты недоступен; используйте обычную карту.");return end
 end
 if not try(q.map,"ToggleVisibility") then fallback(q,"MiniMap renderer недоступен.");return end
 q.owns=true
 local good,handle=try(q.map,"GetTextureHandle")
 if good and handle and handle~=0 then
  q.misses=0
  if q.handle~=handle then
   if not try(q.imagewidget,"SetTextureHandle",handle) then fallback(q,"Текстура MiniMap недоступна.");return end
   q.handle=handle;q.img:SetSize(q.mapw,q.maph)
  end
  if not q.hasTexture then q.hasTexture=true;q.root._mq4present=true;panel(q) end
  q.root:Show()
 else
  q.misses=q.misses+1
  if q.hasTexture then q.hasTexture=false;q.root._mq4present=false;q.root:Hide() end
  if q.misses>=8 then fallback(q,"Миникарта не получила нативную текстуру.");return end
 end
 -- Throttle exactly as PC Minimap HUD; the shared native zoom lease is
 -- restored on pause/modal/close/native map opening, not each pulse.
 q.frame=q.p:DoTaskInTime(0,function()
  q.frame=nil
  if q.owns and mayStop(q) then local good2,v2=try(q.map,"IsVisible");if good2 and v2 then try(q.map,"ToggleVisibility") end end
  q.owns=false
 end)
end
local function make(p)
 local world=rawget(_G,"TheWorld");local map=world and world.minimap and world.minimap.MiniMap
 local supported=map and type(map.GetTextureHandle)=="function" and type(map.IsVisible)=="function" and type(map.ToggleVisibility)=="function" and type(map.GetZoom)=="function" and type(map.Zoom)=="function" and type(map.ResetOffset)=="function"
 local controls=p.HUD.controls
 if not supported and not (controls and type(controls.ToggleMap)=="function") then return nil,"Нативная миникарта не поддерживается этой версией игры." end
 local fe=frontend()
 if not fe or type(fe.GetActiveScreen)~="function" or type(p.DoTaskInTime)~="function" or type(p.DoPeriodicTask)~="function" then return nil,"Нет нативного экранного API миникарты." end
 local W=require("widgets/widget");local I=require("widgets/image")
 local anchor=p.HUD:AddChild(W("ToolkitMinimapAnchor"))
 anchor:SetHAnchor(ANCHOR_MIDDLE);anchor:SetVAnchor(ANCHOR_TOP);anchor:SetScaleMode(SCALEMODE_PROPORTIONAL);anchor:SetPosition(0,0,0);anchor:SetClickable(true)
 local root=anchor:AddChild(W("ToolkitMinimap"));root:SetClickable(true);root._mq4present=false;root.MW_bs=1;root.MW_mult=1;root._tkHud=true
 local sw,sh=1280,720;local ok,a,b=try(rawget(_G,"TheSim"),"GetScreenSize");if ok and type(a)=="number" and type(b)=="number" and a>0 and b>0 then sw,sh=a,b end
 local width=sw/math.min(sw/1280,sh/720)
 root:SetPosition(width*.19,-310,0)
 local mark=rawget(_G,"TK_HUD_MARK");if mark then mark(root) end
 local reg=rawget(_G,"TK_HUD_ANCHOR");if reg then reg(anchor) elseif rawget(_G,"TK_HUD_HIDDEN") then anchor:Hide() end
 local q={map=map,p=p,hud=p.HUD,world=world,anchor=anchor,root=root,open=true,level=2,misses=0,dirtyZoom=true}
 p._tkMinimap=q;p._mq4minimap=root;p._mq4minimaproot=anchor
 q.mapbody=root:AddChild(W("MiniMapBody"));q.mapbody:SetClickable(false);q.mapbody:SetPosition(0,-18,0);q.mapbody:Hide()
 local bg=q.mapbody:AddChild(I("images/hud.xml","map.tex"));bg:SetClickable(false)
 local good,w,h=try(bg,"GetSize");local ratio=good and type(w)=="number" and type(h)=="number" and w>0 and h>0 and w/h or WIDTH/HEIGHT
 ratio=math.max(1.05,math.min(2.5,ratio));q.mapw=WIDTH;q.maph=math.min(150,WIDTH/ratio)
 -- Native map texture and its parchment background share exactly the same aspect.
 bg:SetSize(q.mapw,q.maph);bg:SetTint(1,1,1,1)
 local iw=bg.inst and bg.inst.ImageWidget;local blends=rawget(_G,"BLENDMODE")
 if iw and blends and blends.Premultiplied then try(iw,"SetBlendMode",blends.Premultiplied) end
 local img=q.mapbody:AddChild(I());img:SetClickable(false);img:SetSize(q.mapw,q.maph)
 q.img=img;q.imagewidget=img.inst and img.inst.ImageWidget
 if not q.imagewidget or type(q.imagewidget.SetTextureHandle)~="function" then supported=false end
 if q.imagewidget and blends and blends.Additive then try(q.imagewidget,"SetBlendMode",blends.Additive) end
 q.canZoom=type(img.SetUVScale)=="function";if not q.canZoom then q.level=3 end
 -- Border only; map itself remains the game's genuine, undisclosed texture.
 rect(q.mapbody,0,q.maph/2+1,q.mapw+2,2,.77,.57,.31,.92)
 rect(q.mapbody,0,-q.maph/2-1,q.mapw+2,2,.77,.57,.31,.92)
 rect(q.mapbody,-q.mapw/2-1,0,2,q.maph,.77,.57,.31,.92)
 rect(q.mapbody,q.mapw/2+1,0,2,q.maph,.77,.57,.31,.92)
 local hy=q.maph/2+4
 local header=root:AddChild(W("MiniMapHeader"));header:SetPosition(0,hy,0);header:SetClickable(false);q.header=header
 rect(header,0,0,264,57,.43,.31,.18,1);rect(header,0,0,260,53,.10,.07,.04,1)
 label(header,-87,0,"Карта",23)
 q.zoomOut=button(root,-4,hy,50,54,"-",function()level(q,-1)end)
 q.zoomIn=button(root,49,hy,50,54,"+",function()level(q,1)end)
 q.collapse,q.collapseText=button(root,102,hy,50,54,"-",function()
  if not active(q) or not live(q) or modal(q) then return end
  q.open=not q.open;if not q.open then release(q) end;panel(q)
 end)
 q.nativeButton=button(root,0,hy,252,54,"Открыть карту",function()
  if active(q) and not modal(q) then release(q);try(q.controls,"ToggleMap") end
 end)
 q.nativeButton:Hide()
 root:Hide()
 if controls and type(controls.ToggleMap)=="function" then
  q.controls=controls;q.original=controls.ToggleMap
  q.wrapper=function(self,...) release(q);return q.original(self,...) end
  controls.ToggleMap=q.wrapper
 end
 -- FrontEnd pushes screens only after the current HUD becomes inactive.
 -- Restore the shared native zoom BEFORE MapScreen reads its own zoom.
 if type(p.HUD.OnBecomeInactive)=="function" then
  q.inactiveOriginal=p.HUD.OnBecomeInactive
  q.inactiveWrapper=function(self,...)release(q);return q.inactiveOriginal(self,...) end
  p.HUD.OnBecomeInactive=q.inactiveWrapper
 end
 if not q.controls and not q.inactiveOriginal then supported=false end
 if not supported then fallback(q,"Нативный масштаб миникарты недоступен; используйте обычную карту.") end
 if q.closed then return nil,q.error end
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
  local ok,err=pcall(update,q);if not ok then fallback(q,"Миникарта остановлена: "..tostring(err));return end
 end)
 update(q)
 return not q.closed and q or nil,q.error
end
local last
return function(on)
 if on=="get" then return last end
 if not on then local p=rawget(_G,"ThePlayer");local q=last or (p and p._tkMinimap);if q then close(q) end;last=nil;return true end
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
