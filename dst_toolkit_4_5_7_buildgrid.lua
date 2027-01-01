-- DST Toolkit 4.5.7 / native module
-- Geometric Placement-inspired cosmetic lattice. Never changes the native
-- placer, recipe, cursor, world entities, input handlers, actions or RPCs.
local function valid(e) return e and (not e.IsValid or e:IsValid()) end
local function widgetvalid(w) return w and w.inst and w.inst:IsValid() end
local function finite(n)return type(n)=="number" and n==n and math.abs(n)<100000 end
local function clamp(n,a,b) return math.max(a,math.min(b,n)) end
local function round(n) return math.floor(n+.5) end
local palette={green={.55,1,.48,.86},red={1,.38,.28,.8},unknown={.83,.77,.62,.46}}
local function color(q,c)
 if q.lastcolor~=c then local x=palette[c] or palette.unknown;q.lastcolor=c;q.h:SetTint(unpack(x));q.v:SetTint(unpack(x)) end
end
local function showPoint(q,on)
 if q.shown~=on then q.shown=on;if on then q.w:Show() else q.w:Hide() end end
end
local function clock()local f=rawget(_G,"GetTime");return f and f() or 0 end
local function module(on)
 local p=assert(ThePlayer,"Войди в мир")
 local old=p._tkBuildGrid
 if old then
  if old.task then old.task:Cancel() end
  if widgetvalid(old.overlay) then if old.overlay.StopUpdating then old.overlay:StopUpdating() end;old.overlay:Kill() end
  if widgetvalid(old.root) then old.root:Kill() end
 end
 p._tkBuildGrid=nil;p._mq4buildgrid=nil
 if not on then return end
 local W=require("widgets/widget");local I=require("widgets/image");local T=require("widgets/text");local B=require("widgets/imagebutton")
 local S={active=true,enabled=true,shape="square",points={},cursor=1,lastscan=0,world=TheWorld,hud=p.HUD};p._tkBuildGrid=S
 local root=p.HUD:AddChild(W("BuildGridAnchor"));root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0);S.root=root
 local w=root:AddChild(W("BuildGridDock"));w:SetPosition(-212,-70,0);w.MW_bs=1;w.MW_mult=1;w:SetScale(1,1,1);p._mq4buildgrid=w
 local mark=rawget(_G,"TK_HUD_MARK");if mark then mark(w) else w._tkHud=true end
 local register=rawget(_G,"TK_HUD_ANCHOR");if register then register(root) end
 local function text(s,x,y,size)
  local t=w:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,size,s));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(.97,.91,.77,1);return t
 end
 local title=text("Сетка",0,-36,21)
 local note=text("Открой строительство",0,-62,19);if note.SetRegionSize then note:SetRegionSize(255,29);note:SetHAlign(ANCHOR_MIDDLE) end
 local function button(x,label,fn)
  local b=w:AddChild(B("images/hud.xml","equip_slot.tex","equip_slot.tex","equip_slot.tex"))
  b:SetPosition(x,0,0)
  local f=rawget(_G,"TK_FIX_BUTTON");if f then f(b,56,56) else b.scale_on_focus=false;b.move_on_click=false;if b.ForceImageSize then b:ForceImageSize(56,56) else b.image:ScaleToSize(56,56) end end
  b._tkHud=true
  local tint=rawget(_G,"TK_HUD_TINT");if tint then tint(w,b.image,1,.92,.79,.96,"button") else b.image:SetTint(1,.92,.79,.96) end
  if b.SetTooltip then b:SetTooltip(label) end
  b:SetOnClick(function() if p._tkBuildGrid==S and TheFrontEnd:GetActiveScreen()==p.HUD and not rawget(_G,"MW_BP_SCREEN") then fn() end end)
  return b
 end
 local toggle=button(-30,"Показать / скрыть сетку",function()
  S.enabled=not S.enabled;S.signature=nil
  title:SetString(S.enabled and "Сетка" or "Сетка выкл.")
 end)
 local bind=rawget(_G,"MQ4_ICON_BIND")
 if bind then bind(toggle,"hammer",0,0,40,"GRID") else local t=toggle:AddChild(T(NUMBERFONT,20,"#"));t:SetClickable(false) end
 local shape=button(30,"Квадрат / шестиугольник",function()
  S.shape=S.shape=="square" and "hex" or "square";S.signature=nil
 end)
 local shapeDots={}
 for i=1,7 do
  local q=shape:AddChild(I("images/global.xml","square.tex"));q:ScaleToSize(5,5);q:SetTint(.95,.83,.50,1);q:SetClickable(false);shapeDots[i]=q
 end
 local lastShape
 local function drawShape()
  if lastShape==S.shape then return end;lastShape=S.shape
  if S.shape=="square" then
   for i,q in ipairs(shapeDots) do if i<=4 then q:SetPosition((i%2==0 and 1 or -1)*10,(i>2 and 1 or -1)*10);q:Show() else q:Hide() end end
  else
   for i,q in ipairs(shapeDots) do if i==7 then q:SetPosition(0,0) else local a=(i-1)*math.pi/3;q:SetPosition(math.cos(a)*13,math.sin(a)*13) end;q:Show() end
  end
 end
 drawShape()
 S.buttons={toggle=toggle,shape=shape}
 local controls=p.HUD.controls or p.HUD
 local overlay=controls:AddChild(W("BuildGridProjection"));overlay:SetClickable(false);overlay:Hide();S.overlay=overlay
 if overlay.MoveToBack then pcall(overlay.MoveToBack,overlay) end
 local function point(size)
  local q={w=overlay:AddChild(W("BuildGridPoint")),shown=false};q.w:SetClickable(false);q.w:Hide()
  q.h=q.w:AddChild(I("images/global.xml","square.tex"));q.v=q.w:AddChild(I("images/global.xml","square.tex"))
  q.h:ScaleToSize(size,1.8);q.v:ScaleToSize(1.8,size);q.h:SetClickable(false);q.v:SetClickable(false)
  color(q,"unknown");return q
 end
 local dots={};for i=1,25 do dots[i]=point(12) end
 local center=point(22);S.center=center;S.dots=dots
 local function showOverlay(on)
  if S.overlayShown~=on then S.overlayShown=on;if on then overlay:Show() else overlay:Hide() end end
 end
 S.overlayShown=false
 local function hide()
  if not S.visible and not S.signature then return end
  showOverlay(false);S.visible=false;S.signature=nil;S.points={};S.target=nil;S.cursor=1;S.cacheBasis=nil
  for _,q in ipairs(dots) do showPoint(q,false) end;showPoint(center,false)
 end
 local function playing()
  local modal=rawget(_G,"TK41_UI_MODAL") or rawget(_G,"TK43_NATIVE_MODAL")
  local blocked=false
  if type(modal)=="function" then local ok,v=pcall(modal,p);blocked=not ok or v==true end
  return not blocked and ThePlayer==p and TheWorld==S.world and p.HUD==S.hud and TheFrontEnd:GetActiveScreen()==S.hud and not p:HasTag("playerghost") and not rawget(_G,"MW_BP_SCREEN") and not rawget(_G,"TK_HUD_HIDDEN")
 end
 local function context()
  local pc=p.components and p.components.playercontroller
  local e=pc and (pc.placer or pc.deployplacer)
  if not valid(e) or not e.Transform or (e.entity and e.entity.IsVisible and not e.entity:IsVisible()) then return end
  local c=e.components and e.components.placer
  if not c then return end
  local x,y,z=e.Transform:GetWorldPosition()
  if not finite(x) or not finite(z) then return end
  local rot=e.Transform.GetRotation and e.Transform:GetRotation() or 0;if not finite(rot) then rot=0 end
  local recipe=(pc.placer==e and (pc.placer_recipe or c.recipe)) or nil
  local item=pc.deployplacer==e and c.invobject or nil
  if not item and pc.deployplacer==e and pc.deploy_mode then
   local inv=p.replica and p.replica.inventory
   item=(pc.GetCursorInventoryObject and pc:GetCursorInventoryObject()) or (inv and inv.GetActiveItem and inv:GetActiveItem())
   local ii=item and item.replica and item.replica.inventoryitem
   if not ii or not ii.IsDeployable or not ii:IsDeployable(p) then item=nil end
  end
  local r=item and item.replica and item.replica.inventoryitem
  local spacing=.5
  if recipe and finite(recipe.min_spacing) and recipe.min_spacing>0 then spacing=recipe.min_spacing end
  if r and r.DeploySpacingRadius then local ok,v=pcall(r.DeploySpacingRadius,r);if ok and finite(v) and v>0 then spacing=v end end
  -- Same design idea as SMARTSPACING in the PC mod: subdivide the object's
  -- minimum spacing. This is purely visual; the native checker still decides.
  if spacing>=1 then spacing=spacing/math.floor(spacing*2) end
  spacing=clamp(spacing,.5,1)
  local forced=c.snap_to_tile and "tile" or (c.snap_to_meters or c.snaptogrid) and "meter" or nil
  if forced=="tile" then spacing=4 elseif forced=="meter" then spacing=1 end
  -- Never execute callbacks that depend on the *real placer's* transform or
  -- special boat geometry at a hypothetical point. Those cells stay unknown.
  local special=c.override_testfn or c.placeTestFn or c.override_build_point_fn or c.snap_to_boat_edge or c.rotate_from_boat_center or c.onupdatetransform
  local validator
  if not special then
   if recipe then
    local b=p.replica and p.replica.builder
    if b and type(b.CanBuildAtPoint)=="function" then validator=function(pt) return b:CanBuildAtPoint(pt,recipe,rot) end end
   elseif valid(item) and r and type(r.CanDeploy)=="function" then
    validator=function(pt) if not valid(item) then return nil end;return r:CanDeploy(pt,nil,p,rot) end
   end
  end
  return {e=e,c=c,x=x,y=y or 0,z=z,rot=rot,recipe=recipe,item=item,spacing=spacing,forced=forced,validator=validator}
 end
 local function rebuild(ctx)
  local shape=ctx.forced and "square" or S.shape
  local spacing=ctx.spacing
  if S.target~=ctx.e or S.recipe~=ctx.recipe or S.item~=ctx.item or S.spacing~=spacing or S.effectiveShape~=shape then
   S.target=ctx.e;S.recipe=ctx.recipe;S.item=ctx.item;S.spacing=spacing;S.effectiveShape=shape
   S.ox,S.oz=ctx.x,ctx.z
  end
  local za=shape=="hex" and spacing*math.sqrt(3)/2 or spacing
  local iz=round((ctx.z-S.oz)/za);local ix=round((ctx.x-S.ox)/spacing-(shape=="hex" and iz*.5 or 0))
  if ctx.forced=="tile" and TheWorld.Map and TheWorld.Map.GetTileCoordsAtPoint and TheWorld.Map.GetTileCenterPoint then
   local tx,tz=TheWorld.Map:GetTileCoordsAtPoint(ctx.x,ctx.y,ctx.z)
   if not finite(tx) or not finite(tz) then hide();return false end
   ix,iz=tx,tz
  end
  -- Preserve the native verdict for overlapping lattice points after a
  -- one-cell movement, but only for the same object, rotation and height.
  -- Expired verdicts are provisional/unknown and still sampled round-robin.
  local basis=tostring(ctx.e)..":"..tostring(ctx.recipe)..":"..tostring(ctx.item)..":"..shape..":"..spacing..":"..tostring(ctx.forced)..":"..tostring(ctx.rot)..":"..tostring(ctx.y)..":"..tostring(ctx.validator~=nil)
  local sig=basis..":"..ix..":"..iz
  if sig~=S.signature then
   local prior={};local t=clock()
   if S.cacheBasis==basis and ctx.validator then
    for _,q in ipairs(S.points)do if q.checked and t-q.checked>=0 and t-q.checked<=.8 then prior[q.key]=q end end
   end
   S.cacheBasis=basis;S.signature=sig;S.points={};S.cursor=1
   for dz=-2,2 do for dx=-2,2 do
    if shape~="hex" or math.abs(dx+dz)<=2 then
     local x,z
     if ctx.forced=="tile" and TheWorld.Map and TheWorld.Map.GetTileCenterPoint then local ignored;x,ignored,z=TheWorld.Map:GetTileCenterPoint(ix+dx,iz+dz)
     else x=S.ox+(ix+dx+(shape=="hex" and (iz+dz)*.5 or 0))*spacing;z=S.oz+(iz+dz)*za end
     if finite(x) and finite(z) then
      local key=(ix+dx)..":"..(iz+dz);local prev=prior[key]
      if prev and (math.abs(prev.x-x)>.001 or math.abs(prev.z-z)>.001) then prev=nil end
      S.points[#S.points+1]={x=x,z=z,key=key,result=prev and prev.result or "unknown",checked=prev and prev.checked}
     end
    end
   end end
  end
  S.ctx=ctx;return true
 end
 local function sample(ctx)
  if #S.points==0 then return end
  -- At most four native collision checks per 0.12 s. Older results stay
  -- provisional and are refreshed round-robin as objects enter the area.
  for j=1,math.min(4,#S.points) do
   local q=S.points[S.cursor];S.cursor=S.cursor%#S.points+1
   q.result="unknown";q.checked=nil
   if ctx.validator and rawget(_G,"Vector3") then
    local ok,res=pcall(ctx.validator,Vector3(q.x,ctx.y,q.z))
    if ok and type(res)=="boolean" then q.result=res and "green" or "red";q.checked=clock() end
   end
  end
 end
 local function project()
  if not S.visible or not S.ctx then return end
  if not S.enabled or not playing() then showOverlay(false);return end
  local ctx=S.ctx
  local pc=p.components and p.components.playercontroller
  if not valid(ctx.e) or not pc or (pc.placer or pc.deployplacer)~=ctx.e then hide();return end
  local wp=controls:GetWorldPosition();local scale=controls:GetScale();local sc=scale and scale.x;local syScale=scale and (scale.y or scale.x)
  if not wp or not finite(sc) or sc<=0 or not finite(syScale) or syScale<=0 then showOverlay(false);return end
  local x,y,z=ctx.e.Transform:GetWorldPosition()
  if not finite(x) or not finite(y) or not finite(z) then showOverlay(false);return end
  local sw,sh
  if TheSim.GetScreenSize then sw,sh=TheSim:GetScreenSize() end
  local function at(q,px,py,pz,result)
   local sx,sy=TheSim:GetScreenPos(px,py,pz)
   if finite(sx) and finite(sy) and (not finite(sw) or not finite(sh) or (sx>=0 and sx<=sw and sy>=0 and sy<=sh)) then
    local lx,ly=(sx-wp.x)/sc,(sy-wp.y)/syScale
    -- Keep native projection every frame for camera movement, but only
    -- touch widget state when its actual position or visibility changes.
    if q.lx==nil or math.abs(lx-q.lx)>.005 or math.abs(ly-q.ly)>.005 then q.lx,q.ly=lx,ly;q.w:SetPosition(lx,ly,0) end
    color(q,result);showPoint(q,true)
   else showPoint(q,false) end
  end
  showOverlay(true)
  local t=clock()
  for i,q in ipairs(dots) do local atp=S.points[i]
   if atp and (atp.x-x)^2+(atp.z-z)^2>.025^2 then
    local result=atp.checked and t-atp.checked>=0 and t-atp.checked<=.8 and atp.result or "unknown"
    at(q,atp.x,ctx.y,atp.z,result)
   else showPoint(q,false) end
  end
  local real=ctx.c.can_build
  at(center,x,y,z,type(real)=="boolean" and not ctx.c.mouse_blocked and (real and "green" or "red") or "unknown")
 end
 local frame=type(overlay.StartUpdating)=="function"
 if frame then
  function overlay:OnUpdate(dt)
   if p._tkBuildGrid~=S or ThePlayer~=p or TheWorld~=S.world or p.HUD~=S.hud then self:Hide();if self.StopUpdating then self:StopUpdating() end;return end
   if S.visible then local ok=pcall(project);if not ok then hide() end end
  end
  overlay:StartUpdating()
 end
 local reported,lastNote
 local function status(v) if lastNote~=v then note:SetString(v);lastNote=v end end
 S.task=p:DoPeriodicTask(.12,function()
  if ThePlayer~=p or TheWorld~=S.world or p.HUD~=S.hud or p._tkBuildGrid~=S or not widgetvalid(w) then if S.task then S.task:Cancel();S.task=nil end;hide();return end
  local ok,err=pcall(function()
   drawShape()
   if not S.enabled or not playing() then hide();status(S.enabled and "Открой строительство" or "Отображение выключено");return end
   local ctx=context()
   if not ctx then hide();status("Открой строительство");return end
   if not rebuild(ctx) then status("Нет координат");return end;sample(ctx);S.visible=true
   status(string.format("%s • %.2f",S.effectiveShape=="hex" and "Гекс" or "Квадрат",S.spacing))
   if not frame then project() end
  end)
  if not ok then
   hide()
   if not reported then reported=true;local f=rawget(_G,"TK_REPORT");if f then f("buildgrid",err) end end
  end
 end,0)
 if type(TheSim.GetPersistentString)=="function" then
 TheSim:GetPersistentString("mw_bp_pos",function(ok,data)
  if ok and data and p._tkBuildGrid==S and widgetvalid(w) then for line in data:gmatch("[^\n]+") do local n,x,y=line:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$");if n=="_mq4buildgrid" and tonumber(x) and tonumber(y) then w:SetPosition(tonumber(x),tonumber(y),0);break end end end
 end)
 TheSim:GetPersistentString("mw_bp_mult",function(ok,data)
  if ok and data and p._tkBuildGrid==S and widgetvalid(w) then for line in data:gmatch("[^\n]+") do local n,v=line:match("^([^=]+)=([%d%.]+)$");if n=="_mq4buildgrid" and tonumber(v) then local m=clamp(tonumber(v),.5,2.5);w.MW_mult=m;w:SetScale(m,m,m);break end end end
 end)
 end
 return S
end
return module
