-- DST Toolkit 4.5.7 / native module
-- Passive local explored minimap: no frame, label, buttons, input or zoom writes.
-- The PC circular mod uses a custom .ksh shader; a mobile console script
-- cannot load external assets. Use native scissor bands for transparent
-- circular clipping; where unsupported, use one translucent native image.
local DIAMETER=160
local BANDS=20
local INTERVAL=.15
local MOVING_INTERVAL=.075
local IDLE_INTERVAL=.30
local function try(o,k,...)
 if not o or type(o[k])~="function" then return false end
 return pcall(o[k],o,...)
end
local function finite(n)return type(n)=="number" and n==n and math.abs(n)<100000 end
local function playerPos(p)
 local ok,x,y,z=try(p and p.Transform,"GetWorldPosition")
 if ok and finite(x) and finite(z) then return x,z end
end
local function show(w,v)
 if not w then return end
 -- Native Widget.shown tracks visibility external changes (HUD editor/modal).
 -- Use a cached flag to avoid continually reissuing identical native calls.
 if w._tkMapShown~=v or type(w.shown)=="boolean" and w.shown~=v or type(w.visible)=="boolean" and w.visible~=v then
  w._tkMapShown=v
  if v then w:Show() else w:Hide() end
 end
end
local function frontend()return rawget(_G,"TheFrontEnd")end
local function active(q)
 local ok,s=try(frontend(),"GetActiveScreen");return ok and s==q.hud
end
local function live(q)
 return not q.closed and rawget(_G,"ThePlayer")==q.p and rawget(_G,"TheWorld")==q.world and q.p.HUD==q.hud
end
local function modeAllowed()
 local f=rawget(_G,"GetGameModeProperty")
 if type(f)=="function" then local ok,v=pcall(f,"no_minimap");if ok and v then return false end end
 local ok,v=try(rawget(_G,"TheNet"),"GetServerGameMode");return not(ok and v=="quagmire")
end
local function controlsAllowed(p)
 local pc=p and p.components and p.components.playercontroller
 local ok,v=try(pc,"IsMapControlsEnabled");return not(ok and v==false)
end
local function modal(q)
 local f=rawget(_G,"TK41_UI_MODAL");if type(f)=="function" then local ok,v=pcall(f,q.p);return not ok or not not v end;return not not f
end
local function shown(q)
 return live(q) and active(q) and modeAllowed() and controlsAllowed(q.p) and not modal(q) and not q.anchor._tkPhoneHidden and not rawget(_G,"TK_HUD_HIDDEN") and not rawget(_G,"MW_BP_SCREEN")
end
local function mayStop(q)
 if active(q) then return true end
 local fe=frontend();local stack=fe and fe.screenstack
 if type(stack)~="table" then return false end
 for _,s in ipairs(stack)do if s.name=="MapScreen" or (s.minimap and s.minimap.minimap==q.map) then return false end end
 return true
end
local function release(q)
 if q.frame then q.frame:Cancel();q.frame=nil end
 -- Only renderer visibility is leased, never Zoom. Native MapScreen retains
 -- its exact zoom and can change it freely; its own widget owns its offset.
 if q.owns and mayStop(q) then local ok,v=try(q.map,"IsVisible");if ok and v then try(q.map,"ToggleVisibility") end end
 q.owns=false;q.centered=false
end
local function close(q)
 if not q or q.closed then return end
 release(q);q.closed=true
 if q.task then q.task:Cancel();q.task=nil end
 if q.controls and q.controls.ToggleMap==q.wrapper then q.controls.ToggleMap=q.original end
 if q.hud and q.hud.OnBecomeInactive==q.inactiveWrapper then q.hud.OnBecomeInactive=q.inactiveOriginal end
 if q.anchor then q.anchor:Kill() end
 if q.p._tkMinimap==q then q.p._tkMinimap=nil end
 if q.p._mq4minimap==q.root then q.p._mq4minimap=nil end
 if q.p._mq4minimaproot==q.anchor then q.p._mq4minimaproot=nil end
end
local function hide(q)
 show(q.mapbody,false);show(q.root,false);q.hasTexture=false
 -- Keep the requested panel pickable by smart HUD even while data is missing.
 q.root._mq4present=true
end
local function status(q,msg)
 if q.error~=msg then q.error=msg;print("Toolkit: "..msg) end
end
local function img(q)
 local I=require("widgets/image");local image=q.mapbody:AddChild(I())
 image:SetClickable(false);image:SetPosition(0,0,0);image:SetTint(.92,.92,.92,.82);image:Hide()
 local widget=image.inst and image.inst.ImageWidget
 if not widget or type(widget.SetTextureHandle)~="function" then image:Kill();return nil end
 local blends=rawget(_G,"BLENDMODE")
 if blends and blends.Additive then try(widget,"SetBlendMode",blends.Additive) end
 return {image=image,widget=widget}
end
local function clearParts(q)
 for _,z in ipairs(q.parts)do z.image:Kill() end;q.parts={};q.handle=nil
end
local function makeParts(q)
 local first=img(q);if not first then return false end
 q.parts={first}
 -- A real native rectangular clip per horizontal band. The union is a
 -- 20-strip stepped disk: no side masking image, no dark padding, no shader
 -- loaded from external content. If even one scissor fails, use a single image.
 if type(first.image.SetScissor)=="function" then
  local h=DIAMETER/BANDS;local r=DIAMETER/2;local good=true
  for i=1,BANDS do
   local part=i==1 and first or img(q);if not part then good=false;break end
   if i>1 then q.parts[#q.parts+1]=part end
   local y=-r+(i-1)*h;local mid=y+h/2
   local half=math.sqrt(math.max(0,r*r-mid*mid))
   local ok,result=try(part.image,"SetScissor",-half,y,half*2,h)
   if not ok or result==false then good=false;break end
   part.clip={-half,y,half*2,h}
  end
  if good then q.round=true;return true end
 end
 clearParts(q)
 local single=img(q);if not single then return false end
 q.parts={single};q.round=false
 status(q,"Круглая обрезка недоступна: прозрачная нативная карта.")
 return true
end
local function bind(q,handle)
 local ok,sw,sh=try(rawget(_G,"TheSim"),"GetScreenSize")
 if not ok or not finite(sw) or not finite(sh) or sw<=0 or sh<=0 then return false end
 if #q.parts==0 then return false end
 if q.handle==handle and q.sw==sw and q.sh==sh then return true end
 local aspect=sw/sh;local wide=DIAMETER*math.max(1,aspect);local tall=DIAMETER*math.max(1,1/aspect)
 for _,part in ipairs(q.parts)do
  local good,v=try(part.widget,"SetTextureHandle",handle);if not good or v==false then return false end
  if q.round then
   part.image:SetSize(wide,tall)
   -- Setting a native texture can update the widget metrics. Reapply the clip
   -- after binding and sizing, as in the actual Klei scissor API.
   local c=part.clip;local good2,v2=try(part.image,"SetScissor",unpack(c));if not good2 or v2==false then return false,"clip" end
  else
   local sx,sy=math.max(1,aspect),math.max(1,1/aspect)
   local uv,ret=try(part.image,"SetUVScale",sx,sy)
   if uv and ret~=false then part.image:SetSize(DIAMETER,DIAMETER)
   else part.image:SetSize(DIAMETER/math.max(1,1/aspect),DIAMETER/math.max(1,aspect)) end
  end
  show(part.image,true)
 end
 q.handle,q.sw,q.sh=handle,sw,sh
 return true
end
local function update(q)
 if not live(q) then close(q);return end
 if not shown(q) then release(q);hide(q);return end
 if q.frame then return end
 local ok,v=try(q.map,"IsVisible")
 if not ok then release(q);hide(q);status(q,"Нативный рендерер карты недоступен.");return end
 if v then
  -- Another mod or native screen owns the shared map: do not touch offset,
  -- zoom or visibility, and don't display that owner's possibly panned map.
  q.centered=false;hide(q);return
 end
 local good,z=try(q.map,"GetZoom")
 if not good or not finite(z) or z<=0 then release(q);hide(q);status(q,"Нативный масштаб карты недоступен.");return end
 q.zoom=z -- direct reading of the same native renderer the full MapScreen uses.
 if not q.centered then
  local reset,res=try(q.map,"ResetOffset")
  if not reset or res==false then hide(q);status(q,"Нельзя центрировать нативную карту.");return end
  q.centered=true
 end
 local set,ret=try(q.map,"ToggleVisibility")
 if not set or ret==false then hide(q);status(q,"Нативный рендерер карты недоступен.");return end
 q.owns=true
 local got,handle=try(q.map,"GetTextureHandle")
 if got and handle and handle~=0 then
  local ready,why=bind(q,handle)
  if not ready and why=="clip" then
   -- An adapter may implement scissor but reject it after texture binding.
   clearParts(q);q.round=false;local p=img(q);if p then q.parts={p};ready=bind(q,handle) end
   status(q,"Круглая обрезка недоступна: прозрачная нативная карта.")
  end
  if ready then q.hasTexture=true;q.misses=0;show(q.mapbody,true);show(q.root,true)
  else hide(q);status(q,"Нативная текстура карты недоступна.") end
 else
  q.misses=q.misses+1;hide(q)
  if q.misses>=8 then status(q,"Нативная текстура карты пока недоступна.") end
 end
 -- One shared renderer pulse, independent of how many clip bands use its handle.
 q.frame=q.p:DoTaskInTime(0,function()
  q.frame=nil
  if q.owns and mayStop(q) then local a,b=try(q.map,"IsVisible");if a and b then try(q.map,"ToggleVisibility") end end
  q.owns=false
 end)
end
-- Poll lightly while walking for a more fluid player-centred map. While
-- standing still, the last valid texture remains on-screen and the renderer
-- needs only a maintenance refresh. No synthetic projection or zoom writes.
local function tick(q,step)
 if step==INTERVAL then update(q);return end
 if not live(q) or not shown(q) or q.frame then q.elapsed=0;update(q);return end
 local x,z=playerPos(q.p)
 q.elapsed=(q.elapsed or 0)+step
 local moved=x and (not q.px or (x-q.px)^2+(z-q.pz)^2>=.000025)
 q.px,q.pz=x,z
 -- Modal/native-map release clears hasTexture and centered, so opening the HUD
 -- again refreshes at the first opportunity regardless of motion.
 local threshold=x and IDLE_INTERVAL or INTERVAL
 if not q.hasTexture or not q.centered or moved or q.elapsed+1e-6>=threshold then
  q.elapsed=0;update(q)
 end
end
local function make(p)
 if not modeAllowed() then return nil,"Карта отключена правилами режима." end
 local world=rawget(_G,"TheWorld");local map=world and world.minimap and world.minimap.MiniMap
 if not map or type(map.GetTextureHandle)~="function" or type(map.IsVisible)~="function" or type(map.ToggleVisibility)~="function" or type(map.GetZoom)~="function" or type(map.ResetOffset)~="function" then return nil,"Нативная миникарта не поддерживается. Используй обычную карту." end
 local W=require("widgets/widget")
 local anchor=p.HUD:AddChild(W("ToolkitRoundMinimapAnchor"))
 anchor:SetHAnchor(ANCHOR_MIDDLE);anchor:SetVAnchor(ANCHOR_TOP);anchor:SetScaleMode(SCALEMODE_PROPORTIONAL);anchor:SetPosition(0,0,0);anchor:SetClickable(false)
 local root=anchor:AddChild(W("ToolkitRoundMinimap"));root:SetClickable(false);root._mq4present=true;root.MW_bs=1;root.MW_mult=1;root._tkHud=true;root._tkWidth=DIAMETER;root._tkHeight=DIAMETER;root._tkVisualSize={DIAMETER,DIAMETER}
 local ok,sw,sh=try(rawget(_G,"TheSim"),"GetScreenSize")
 local width=1280;if ok and finite(sw) and finite(sh) and sw>0 and sh>0 then width=sw/math.min(sw/1280,sh/720) end
 root:SetPosition(-width*.31,-205,0)
 local mark=rawget(_G,"TK_HUD_MARK");if mark then mark(root) end
 local reg=rawget(_G,"TK_HUD_ANCHOR");if reg then reg(anchor) elseif rawget(_G,"TK_HUD_HIDDEN") then anchor:Hide() end
 local q={map=map,p=p,hud=p.HUD,world=world,anchor=anchor,root=root,parts={},misses=0}
 p._tkMinimap=q;p._mq4minimap=root;p._mq4minimaproot=anchor
 q.mapbody=root:AddChild(W("MiniMapTexture"));q.mapbody:SetClickable(false);q.mapbody:Hide();root:Hide()
 if not makeParts(q) then close(q);return nil,"Нативная текстура миникарты недоступна." end
 local c=p.HUD.controls
 if c and type(c.ToggleMap)=="function" then q.controls=c;q.original=c.ToggleMap;q.wrapper=function(self,...) release(q);hide(q);return q.original(self,...) end;c.ToggleMap=q.wrapper end
 if type(p.HUD.OnBecomeInactive)=="function" then
  q.inactiveOriginal=p.HUD.OnBecomeInactive;q.inactiveWrapper=function(self,...)release(q);hide(q);return q.inactiveOriginal(self,...)end;p.HUD.OnBecomeInactive=q.inactiveWrapper
 end
 local sim=rawget(_G,"TheSim")
 if sim and type(sim.GetPersistentString)=="function" then
  sim:GetPersistentString("mw_bp_pos",function(ok,data)
   if not ok or type(data)~="string" or not live(q) then return end
   for line in data:gmatch("[^\n]+")do local key,x,y=line:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$");x,y=tonumber(x),tonumber(y);if key=="_mq4minimap" and finite(x) and finite(y) and math.abs(x)<10000 and math.abs(y)<10000 then root:SetPosition(x,y,0);break end end
  end)
  sim:GetPersistentString("mw_bp_mult",function(ok,data)
   if not ok or type(data)~="string" or not live(q) then return end
   for line in data:gmatch("[^\n]+")do local key,v=line:match("^([^=]+)=([%d%.]+)$");v=tonumber(v);if key=="_mq4minimap" and finite(v) then v=math.max(.25,math.min(4,v));root.MW_mult=v;root:SetScale(v,v,v);break end end
  end)
 end
 local px,pz=playerPos(p)
 q.px,q.pz,q.elapsed=px,pz,0
 local step=px and MOVING_INTERVAL or INTERVAL
 q.task=p:DoPeriodicTask(step,function()local ok,err=pcall(tick,q,step);if not ok then release(q);hide(q);status(q,"Миникарта приостановлена: "..tostring(err)) end end)
 update(q);return q
end
local last
return function(on)
 if on=="get" then return last end
 if not on then local p=rawget(_G,"ThePlayer");local q=last or p and p._tkMinimap;if q then close(q) end;last=nil;return true end
 if last and live(last) then return true end
 if last then close(last);last=nil end
 local p=rawget(_G,"ThePlayer");if not p or not p.HUD then return false,"Нет игрового HUD." end
 if p._tkMinimap then close(p._tkMinimap) end
 local ok,q,err=pcall(make,p)
 if not ok then if p._tkMinimap then close(p._tkMinimap) end;print("Toolkit: "..tostring(q));return false,"Миникарта недоступна." end
 if not q then if err then print("Toolkit: "..err) end;return false,err end
 last=q;return true
end
