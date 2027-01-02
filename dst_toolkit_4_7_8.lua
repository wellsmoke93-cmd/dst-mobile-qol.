-- DST Toolkit 4.7.8 | one-tap tools, explicit action states and safe quick access.
-- Native mobile widgets; original commands and host permission model retained.
if not rawget(_G,"ThePlayer") or not ThePlayer.HUD then if rawget(_G,"Networking_SystemMessage") then Networking_SystemMessage("Toolkit: switch to Local console in your world") else print("Toolkit: switch to Local console in your world") end;return end
-- Presentation helpers only: no server-side health or gameplay changes.
-- Use the game's own crafting/menu assets where available. Keep a safe
-- fallback for older mobile builds, rather than bundling custom atlases.
local function installNativeStyle()
 local Image=require("widgets/image");local IB=require("widgets/imagebutton")
 local function exists(atlas,tex)
  if type(atlas)~="string" then return false end
  if TheSim and type(TheSim.AtlasContains)=="function" then
   local ok,yes=pcall(TheSim.AtlasContains,TheSim,atlas,tex);if ok and yes then return true end
   if type(resolvefilepath)=="function" then
    local ok2,path=pcall(resolvefilepath,atlas);if ok2 and path then local good,has=pcall(TheSim.AtlasContains,TheSim,path,tex);if good and has then return true end end
   end
   return false
  end
  if type(softresolvefilepath)=="function" then local ok,path=pcall(softresolvefilepath,atlas);if ok and path then return true end end
  if atlas==rawget(_G,"CRAFTING_ATLAS") then return true end
  -- In unknown builds, the square and equip slot are already used by the working build.
  return atlas=="images/global.xml" or atlas=="images/hud.xml"
 end
 local function valid(w) return w and w.inst and w.inst:IsValid() end
 local function fixed(b,w,h)
  b.scale_on_focus=false;b.move_on_click=false
  if w and h then
   b._tkFixedW=w;b._tkFixedH=h
   -- ForceImageSize is the native ImageButton API that stores size_x/size_y
   -- and reapplies them when texture changes. ScaleToSize alone is transient.
   b.size_x=w;b.size_y=h
   if type(b.ForceImageSize)=="function" then b:ForceImageSize(w,h) else b.image:ScaleToSize(w,h) end
  end
  if not b._tkFixedHooks then
   b._tkFixedHooks=true
   local function fixAfter(self)
    if valid(self) and self.image and self._tkFixedW then
     self.image:ScaleToSize(self._tkFixedW,self._tkFixedH)
    end
   end
   -- Older mobile builds can reset scale on texture changes even when
   -- ForceImageSize is absent; these instance-local guards cover those states.
   for _,name in ipairs({"OnGainFocus","OnLoseFocus","OnControl","OnDisable","OnEnable","OnSelect","OnUnselect"}) do
    local old=b[name]
    if type(old)=="function" then b[name]=function(self,...)
     local r={old(self,...)}
     fixAfter(self)
     return unpack(r)
    end end
   end
  end
  if b.image then b.image._tkButton=b end
  return b
 end
 local function colour(b,r,g,bl,a)
  if not b or not b.image then return end
  a=a or 1
  -- Native brown tabs already contain a shaded wood texture. Literal dark
  -- RGB multipliers made almost-black cards on mobile; retain the hue while
  -- lifting the base, without changing focus geometry or click handlers.
  if b._tkTextureFamily=="wood" then
   r=.52+.48*r;g=.52+.48*g;bl=.52+.48*bl
  end
  -- ImageButton applies these fields after every native focus/selection transition.
  b.imagenormalcolour={r,g,bl,a}
  local function lift(v)return math.min(1,v+.09*(1-v)+.025) end
  b.imagefocuscolour={lift(r),lift(g),lift(bl),a};b.imagedisabledcolour={r*.66,g*.66,bl*.66,a};b.imageselectedcolour={lift(r),lift(g),lift(bl),a}
  b.image:SetTint(r,g,bl,a)
 end
 local function make(parent,w,h,kind)
  local atlas,normal,focus,disabled,down,family
  if kind=="round" then atlas="images/button_icons.xml";normal="circle.tex";focus=normal;disabled=normal;down=normal
  elseif kind=="gold" then
   local ratio=w/h;local prefix=ratio>4 and "button_carny_xlong" or ratio<1.1 and "button_carny_square" or "button_carny_long"
   atlas="images/global_redux.xml";normal=prefix.."_normal.tex";focus=prefix.."_hover.tex";disabled=prefix.."_disabled.tex";down=prefix.."_down.tex"
  elseif kind=="filter" then atlas=rawget(_G,"CRAFTING_ATLAS") or "images/crafting_menu.xml";normal="filterslot_frame.tex";focus="filterslot_frame_highlight.tex";disabled=normal;down=focus
  elseif kind=="row" or kind=="touch" then
   atlas="images/frontend_redux.xml"
   -- Actual DST account/wardrobe wooden tab cutout: irregular silhouette,
   -- textured brown centre. Older ports fall back to the original native card.
   if exists(atlas,"list_tabs_normal.tex") then normal="list_tabs_normal.tex";focus=normal;disabled=normal;down=normal;family="wood"
   else normal="listitem_thick_normal.tex";focus="listitem_thick_hover.tex";disabled=normal;down="listitem_thick_selected.tex" end
  elseif kind=="slot" then atlas="images/hud.xml";normal="equip_slot.tex";focus=normal;disabled=normal;down=normal
  end
  local built=false;local b
  if atlas and exists(atlas,normal) then
   if not exists(atlas,focus) then focus=normal end;if not exists(atlas,disabled) then disabled=normal end;if not exists(atlas,down) then down=normal end
   local ok,v=pcall(IB,atlas,normal,focus,disabled,down);if ok and v then b=v;built=true end
  end
  if not b and kind=="round" and exists("images/hud.xml","clock_NIGHT.tex") then
   local ok,v=pcall(IB,"images/hud.xml","clock_NIGHT.tex","clock_NIGHT.tex","clock_NIGHT.tex","clock_NIGHT.tex");if ok and v then b=v;built=true end
  end
  if not b then b=IB("images/global.xml","square.tex","square.tex","square.tex","square.tex") end
  parent:AddChild(b);fixed(b,w,h);b._tkNativeTexture=built;b._tkKind=kind;b._tkTextureFamily=built and family or nil
  if kind=="filter" and built and exists(atlas,"filterslot_bg.tex") then
   local ok,bg=pcall(Image,atlas,"filterslot_bg.tex")
   if ok and bg then b:AddChild(bg);bg:ScaleToSize(w-8,h-8);bg:SetClickable(false);if bg.MoveToBack then bg:MoveToBack() end end
  end
  if kind=="touch" then if built then colour(b,.96,.90,.77,.92) else colour(b,.30,.23,.145,.92) end
  elseif kind=="round" then colour(b,.59,.43,.27,1)
  elseif kind=="gold" or kind=="filter" then if built then colour(b,1,.95,.83,1) else colour(b,.78,.62,.37,1) end
  elseif kind=="row" then if built then colour(b,1,.97,.89,.96) else colour(b,.32,.24,.15,.96) end
  elseif kind=="slot" then colour(b,.90,.78,.60,1)
  end
  return b
 end
 local function drawImage(parent,atlas,tex,x,y,w,h,tint)
  if not exists(atlas,tex) then return nil end
  local ok,im=pcall(Image,atlas,tex);if not ok or not im then return nil end
  parent:AddChild(im);im:SetPosition(x,y,0);im:ScaleToSize(w,h);if tint then im:SetTint(unpack(tint)) end;im:SetClickable(false);return im
 end
 local function box(parent,x,y,w,h,c)
  local im=parent:AddChild(Image("images/global.xml","square.tex"));im:SetPosition(x,y,0);im:ScaleToSize(w,h);im:SetTint(unpack(c));im:SetClickable(false);return im
 end
 local function frame(parent,width,height)
  -- A non-black, chamfered hand-carved plaque; draw the mandatory safe
  -- surface with simple native images first, optional atlas trim last.
  -- No opaque artwork is ever stretched over the centre.
  local W=require("widgets/widget")
  local board=parent:AddChild(W("ToolkitWarmFrame"));board:SetClickable(false)
  local isHud=rawget(_G,"TK_IS_HUD");local transparent=type(isHud)=="function" and isHud(parent)
  local tint=rawget(_G,"TK_HUD_TINT")
  local function paint(x,y,w,h,c)
   local im=box(board,x,y,w,h,c)
   if transparent and tint then tint(board,im,c[1],c[2],c[3],c[4],"panel")end
   return im
  end
  -- Three disjoint native rectangles form a cut-corner silhouette. It does
  -- not depend on shaders, clipping, NineSlice or any Workshop texture.
  local function silhouette(x,y,w,h,cut,c)
   cut=math.max(2,math.min(cut,w/5,h/5));local center=paint(x,y,w-2*cut,h,c)
   paint(x-(w-cut)/2,y,cut,h-2*cut,c);paint(x+(w-cut)/2,y,cut,h-2*cut,c)
   return center
  end
  local trim="images/global_redux.xml";local small=width<300 or height<180
  local cut=small and 9 or 15
  if transparent then
   -- Keep the game visible behind contextual badges: one tinted surface,
   -- a delicate engraved rim, and no competing opaque underlayers.
   board._tkWarmBody=silhouette(0,0,width-2,height-2,cut,{.34,.265,.17,.68})
  else
   silhouette(0,-2,width+6,height+6,cut+2,{.09,.055,.028,.75})
   silhouette(0,0,width,height,cut,{.78,.57,.32,1})
   silhouette(0,0,width-5,height-5,cut-2,{.25,.17,.09,1})
   board._tkWarmBody=silhouette(0,0,width-14,height-14,cut-3,{.47,.35,.225,1})
  end
  local h=height/2-9;local w=width/2-9
  local a=transparent and .70 or .94
  paint(0,h,width-2*cut-6,1.8,{.93,.72,.44,a})
  paint(0,-h,width-2*cut-6,1.8,{.66,.47,.25,a})
  paint(-w,0,1.6,height-2*cut-6,{.69,.50,.29,a});paint(w,0,1.6,height-2*cut-6,{.69,.50,.29,a})
  -- Real Klei scrollwork, cropped edge-only. Never use mvp_panel (opaque black).
  for _,v in ipairs({{-1,1,"list_divider_top_0.tex"},{1,1,"list_divider_top_2.tex"},{-1,-1,"list_divider_bottom_0.tex"},{1,-1,"list_divider_bottom_2.tex"}})do
   local x,y=v[1]*(width/2-cut-4),v[2]*(height/2-cut*.67-2)
   local art=drawImage(board,trim,v[3],x,y,small and 18 or 28,small and 12 or 20,{1,.87,.61,a})
   if not art then local jewel=paint(x,y,small and 5 or 7,small and 5 or 7,{.91,.73,.43,a});if jewel.SetRotation then jewel:SetRotation(45)end end
  end
  if not small then
   drawImage(board,trim,"list_divider_top_middle.tex",0,height/2-8,80,13,{1,.90,.72,.82})
   drawImage(board,trim,"list_divider_bottom_middle.tex",0,-height/2+8,80,13,{1,.90,.72,.75})
  end
  board._tkCarvedFrame=true
  return board
 end
 rawset(_G,"TK_FIX_BUTTON",fixed);rawset(_G,"TK_BUTTON_COLOUR",colour);rawset(_G,"TK_MAKE_BUTTON",make)
 local function medallion(parent,x,y,d)
  local bg=drawImage(parent,"images/hud.xml","clock_NIGHT.tex",x,y,d-6,d-6,{.60,.46,.29,1})
  if not bg then bg=drawImage(parent,"images/hud.xml","clock_DUSK.tex",x,y,d-6,d-6,{.43,.31,.18,1}) end
  if not bg then bg=drawImage(parent,"images/button_icons.xml","circle.tex",x,y,d-5,d-5,{.26,.19,.12,.96}) end
  local rim=drawImage(parent,"images/hud.xml","clock_rim.tex",x,y,d,d,{1,.88,.68,1})
  return rim or bg
 end
 rawset(_G,"TK44_MEDALLION",medallion)
 rawset(_G,"TK_HAS_ASSET",exists);rawset(_G,"TK_DRAW_FRAME",frame);rawset(_G,"TK_DRAW_IMAGE",drawImage)
end
local function installPresentation(p)
 installNativeStyle()
 local W=require("widgets/widget")
 local I=require("widgets/image")
 local T=require("widgets/text")
 -- Only owned HUD images/anchors are registered. No global widget traversal,
 -- no touch listeners, no changes to native game controls or HP colors.
 local styles=p._tkStyles or setmetatable({},{__mode="k"});p._tkStyles=styles
 local anchors=p._tkAnchors or setmetatable({},{__mode="k"});p._tkAnchors=anchors
 local function valid(w) return w and w.inst and w.inst:IsValid() end
 local function hud(parent)
  local node=parent
  for i=1,16 do
   if type(node)~="table" then break end
   if node._tkHud then return true end
   node=node.parent
  end
  return false
 end
 local function opacity()
  local n=tonumber(rawget(_G,"TK_HUD_OPACITY"));return (n==35 or n==60 or n==85) and n or 60
 end
 local function applyTint(im,style)
  local f=opacity()/100
  if style.kind=="icon" then f=.86+.14*f elseif style.kind=="button" then f=.72+.28*f else f=.38+.62*f end
  local colour=rawget(_G,"TK_BUTTON_COLOUR");if im._tkButton and colour then colour(im._tkButton,style.r,style.g,style.b,style.a*f) else im:SetTint(style.r,style.g,style.b,style.a*f) end
 end
 local function tint(parent,im,r,g,b,a,kind)
  if hud(parent) then
   local spec={r=r,g=g,b=b,a=a or 1,kind=kind or "panel"};styles[im]=spec;applyTint(im,spec)
  else local colour=rawget(_G,"TK_BUTTON_COLOUR");if im._tkButton and colour then colour(im._tkButton,r,g,b,a or 1) else im:SetTint(r,g,b,a or 1) end end
  return im
 end
 local function mark(w)
  w._tkHud=true;w.MW_bs=1
  if not w.MW_mult then w.MW_mult=1;w:SetScale(1,1,1) end
  return w
 end
 local function setOpacity(n,persist)
  n=tonumber(n);if n~=35 and n~=60 and n~=85 then n=60 end
  rawset(_G,"TK_HUD_OPACITY",n)
  for im,style in pairs(styles) do if valid(im) then pcall(applyTint,im,style) else styles[im]=nil end end
  if persist then p._tkOpacityEdited=true;TheSim:SetPersistentString("tk_hud_opacity",tostring(n),false) end
 end
 local function applyAnchor(root)
  if rawget(_G,"TK_HUD_HIDDEN") or root._tkPhoneHidden then root:Hide() else root:Show() end
 end
 local function anchor(root)
  anchors[root]=true;applyAnchor(root);return root
 end
 local function setHidden(v,persist)
  rawset(_G,"TK_HUD_HIDDEN",not not v)
  for rt in pairs(anchors) do if valid(rt) then pcall(applyAnchor,rt) else anchors[rt]=nil end end
  if persist then p._tkHiddenEdited=true;TheSim:SetPersistentString("tk_hud_hidden",v and "1" or "0",false) end
 end
 rawset(_G,"TK_HUD_TINT",tint);rawset(_G,"TK_HUD_MARK",mark);rawset(_G,"TK_HUD_ANCHOR",anchor)
 rawset(_G,"TK_SET_OPACITY",setOpacity);rawset(_G,"TK_SET_HIDDEN",setHidden)
 rawset(_G,"TK_IS_HUD",hud)
 local function hudText(parent,font,size,s,x,y,width,col)
  local shadow
  if hud(parent) then
   shadow=parent:AddChild(T(font,size,s));shadow:SetClickable(false);shadow:SetPosition(x+1.25,y-1.25,0);shadow:SetColour(.035,.022,.012,.96)
  end
  local t=parent:AddChild(T(font,size,s));t:SetClickable(false);t:SetPosition(x,y,0);t:SetColour(unpack(col or {1,.96,.84,1}))
  if width and t.SetRegionSize then t:SetRegionSize(width,size+9);t:SetHAlign(ANCHOR_MIDDLE);if shadow and shadow.SetRegionSize then shadow:SetRegionSize(width,size+9);shadow:SetHAlign(ANCHOR_MIDDLE)end end
  if not shadow then return t end
  t._tkTextShadow=shadow
  local function sync(name)
   local old=t[name];local other=shadow[name];if type(old)~="function" or type(other)~="function" then return end
   t[name]=function(self,...)
    local result={old(self,...)}
    if valid(shadow) then pcall(other,shadow,...)end
    return unpack(result)
   end
  end
  for _,n in ipairs({"SetString","SetRegionSize","SetHAlign","SetVAlign","SetFontSize","SetSize","SetScale","SetFont","SetWordWrap","SetTruncatedString","SetMultilineTruncatedString","Show","Hide","Kill"})do sync(n) end
  local position=t.SetPosition
  t.SetPosition=function(self,a,b,c)
   local result={position(self,a,b,c)}
   if valid(shadow) then if type(a)=="number" and type(b)=="number" then shadow:SetPosition(a+1.25,b-1.25,c or 0) else pcall(shadow.SetPosition,shadow,a,b,c) end end
   return unpack(result)
  end
  return t
 end
 rawset(_G,"TK_HUD_TEXT",hudText)
 -- Smooth appearance only. No scaling, no position changes, no fade-out
 -- delay, and no animation of any native or HP element.
 local function reveal(w)
  if not valid(w) or type(w.SetFadeAlpha)~="function" or type(w.StartUpdating)~="function" or w.OnUpdate then return end
  local elapsed=0;local ok=pcall(w.SetFadeAlpha,w,.58);if not ok then return end
  w._tkReveal=true
  w.OnUpdate=function(self,dt)
   if not valid(self) then return end
   elapsed=elapsed+math.max(0,math.min(.15,tonumber(dt) or .025))
   local f=math.min(1,elapsed/.15);local a=.58+.42*(1-(1-f)^3)
   pcall(self.SetFadeAlpha,self,a)
   if f>=1 then self._tkReveal=nil;self.OnUpdate=nil;if self.StopUpdating then self:StopUpdating() end end
  end
  local started=pcall(w.StartUpdating,w);if not started then pcall(w.SetFadeAlpha,w,1);w._tkReveal=nil;w.OnUpdate=nil end
 end
 rawset(_G,"TK_SOFT_REVEAL",reveal)
 setOpacity(opacity(),false)
 TheSim:GetPersistentString("tk_hud_opacity",function(ok,v)
  if ThePlayer~=p or p._tkOpacityEdited then return end
  if ok then setOpacity(v,false) end
  local m=rawget(_G,"MW_CSS_INSTANCE");if m and valid(m) and m.hudOpacityText then m.hudOpacityText:SetString("HUD: "..opacity().."%") end
 end)
 TheSim:GetPersistentString("tk_hud_hidden",function(ok,v)
  if ThePlayer~=p or p._tkHiddenEdited then return end
  if ok then setHidden(v=="1",false) end
  local m=rawget(_G,"MW_CSS_INSTANCE");if m and valid(m) and m.hudPanelsText then m.hudPanelsText:SetString(rawget(_G,"TK_HUD_HIDDEN") and "Панели скрыты" or "Панели видны") end
 end)
 -- One translucent base layer instead of overlapping opaque rectangles.
 local function themeCard(parent,x,y,w,h)
  parent._tkHud=true
  -- Native items and individually legible captions; no large opaque HUD slab.
 end
 rawset(_G,"MQ4_THEME_CARD",themeCard)
 local alternatives={
  cane={"orangestaff","walking_stick"},perogies={"dragonpie","healingsalve"},
  deerclops_eyeball={"horn","spear"},jellybeans={"honey","spice_garlic"},
  pocketwatch_recall={"pocketwatch_heal","pocketwatch_warp"},gardeneerhat={"farm_hoe","seeds"},
  farm_plow_item={"farm_hoe","shovel"},farm_hoe={"golden_farm_hoe","shovel"},
  cookbook={"portablecookpot_item","cookpot"},cookpot={"portablecookpot_item","cookbook"},
  portablecookpot_item={"cookpot","cookbook"},beef_bell={"saddle_basic","horn"},
  minerhat={"lantern","torch"},lightbulb={"fireflies","torch"},
  backpack={"piggyback","cutgrass"},wateringcan={"premiumwateringcan","ice"},
  lantern={"torch","lighter"},potato_seeds={"seeds"},saddle_basic={"horn","beef_bell"},
  mapscroll={"compass"},dug_berrybush={"berries"},dug_sapling={"twigs"},dug_grass={"cutgrass"},dug_rock_avocado_bush={"rock_avocado_fruit","rocks"},twiggy_nut={"twigs"},mushroom_farm={"red_cap","livinglog"},pig_house={"pigskin"},pighouse={"pigskin"},beebox={"honeycomb","honey"},lureplantbulb={"plantmeat"},fence_item={"boards"},fence_gate_item={"boards"}
 }
 local short={cane="БЕГ",orangestaff="БЕГ",perogies="ЛЕЧ",dragonpie="ЛЕЧ",deerclops_eyeball="БОС",spear="БОЙ",jellybeans="ЭФФ",lantern="СВТ",lightbulb="ТОП",minerhat="СВТ",torch="ОГН",pocketwatch_recall="ВРМ",backpack="СБР",fishingrod="РЫБ",farm_hoe="МОТ",farm_plow_item="ПЛН",seeds="СЕМ",potato_seeds="СЕМ",gardeneerhat="УХД",wateringcan="ВОД",pumpkin="ТЫК",cookpot="КАЗ",cookbook="КНГ",meatballs="ЕДА",portablecookpot_item="КАЗ",beef_bell="БИФ",saddle_basic="ЕЗД",treasurechest="СКЛ",mapscroll="КАР",compass="КМП",gears="НАСТ",dug_berrybush="ЯГД",dug_grass="ТРВ",dug_sapling="ВТК",dug_rock_avocado_bush="КАМ",pinecone="ЛЕС",twiggy_nut="ВТК",acorn="БЕР",beebox="МЁД",lureplantbulb="ЛОВ",mushroom_farm="ГРБ",pighouse="СВН",fence_item="ЗАБ",fence_gate_item="ВОР"}
 local family={combat={.91,.54,.43,1},light={.97,.78,.40,1},gather={.87,.70,.46,1},farm={.70,.86,.48,1},food={.98,.70,.49,1},ride={.80,.74,.56,1},map={.60,.79,.87,1},setting={.87,.82,.67,1}}
 local ci=rawget(_G,"CRAFTING_ICONS_ATLAS") or "images/crafting_menu_icons.xml";local bi="images/button_icons.xml"
 local function F(n)return {ci,n..".tex"}end;local function B(n)return {bi,n..".tex"}end
 -- {family, Cyrillic fallback, native item preference, known UI asset, vector}
 local features={
  mobhp={"combat","HP",{},F("filter_health"),"heart"},boss={"combat","БОС",{"deerclops_eyeball"},F("filter_skull"),"skull"},zones={"combat","ЗОН",{},nil,"radius"},damage={"combat","УРО",{"spear"},F("filter_weapon"),"sword"},heal={"combat","ЛЕЧ",{"perogies","healingsalve"},F("filter_health"),"plus"},speed={"combat","БЕГ",{"cane"},nil,"arrow"},armor={"combat","БРО",{"footballhat","armorwood"},F("filter_armour"),"shield"},buff={"combat","ЭФФ",{"jellybeans"},nil,"plus"},
  light={"light","СВТ",{"lantern"},F("filter_fire"),"sun"},fuel={"light","ТОП",{"lightbulb"},nil,"sun"},localburn={"light","СВТ",{"minerhat"},nil,"clock"},fire={"light","ОГН",{"torch"},F("filter_fire"),"sun"},day={"light","ДЕН",{},F("filter_summer"),"clock"},events={"light","СОБ",{"pocketwatch_recall"},F("filter_events"),"clock"},statusplus={"light","СТС",{},F("filter_rain"),"chart"},
  gather={"gather","СБР",{"backpack"},F("filter_containers"),"chest"},fishing={"gather","РЫБ",{"fishingrod"},F("filter_fishing"),"arrow"},warehouse={"gather","СКЛ",{"treasurechest"},F("filter_containers"),"chest"},ground={"gather","ВЕЩ",{"flint","rocks"},B("item_drop"),"down"},quickcraft={"gather","КРФ",{"axe","hammer"},F("filter_tool"),"sword"},minimap={"map","КАР",{"mapscroll"},F("station_cartography"),"map"},zoom={"map","ЗУМ",{},nil,"zoom"},
  till={"farm","МОТ",{"farm_hoe"},F("filter_gardening"),"sword"},farm={"farm","СЕМ",{"seeds","carrot_seeds"},F("filter_gardening"),"leaf"},crop={"farm","ПЛН",{"gardeneerhat"},nil,"leaf"},buildgrid={"farm","СЕТ",{},F("filter_structure"),"grid"},blueprint={"farm","БАЗ",{"farm_plow_item"},F("station_crafting_table"),"map"},
  kitchen={"food","КУХ",{"cookpot"},F("filter_cooking"),"chest"},cook={"food","КАЗ",{"cookpot"},F("filter_cooking"),"chest"},smartpot={"food","РЕЦ",{"cookbook"},F("filter_cooking"),"book"},food={"food","ЕДА",{"meatballs"},F("filter_cooking"),"chest"},book={"food","КНГ",{"cookbook"},F("filter_cooking"),"book"},beef={"ride","БИФ",{"beef_bell"},F("filter_riding"),"shield"},ride={"ride","ЕЗД",{"saddle_basic"},F("filter_riding"),"arrow"},
  badges={"setting","ЗНК",{},B("player_info"),"grid"},layout={"setting","HUD",{},B("customization"),"grid"},opacity={"setting","ПРЗ",{},nil,"opacity"},panels={"setting","ПАН",{},B("tags"),"grid"},hpstyle={"combat","СТЛ",{},nil,"heart"},bossstyle={"combat","БОС",{},F("filter_skull"),"skull"},hpvisibility={"setting","ВИД",{},B("view_players"),"eye"},hpmode={"setting","ЧСЛ",{},nil,"chart"},healprofile={"combat","ПРГ",{"bandage"},F("filter_health"),"plus"},mover={"setting","HUD",{},B("customization"),"arrows"},restore={"setting","ВОС",{},B("refresh"),"clock"},advanced={"setting","ДОП",{},B("mods"),"gear"},hpcheck={"setting","ТСТ",{},B("info"),"plus"},launcher={"setting","ТК",{},B("configure_mod"),"gear"},
  tabcombat={"combat","БОЙ",{},F("filter_weapon"),"sword"},tablight={"light","СВТ",{},F("filter_fire"),"sun"},tabgather={"gather","ДОБ",{},F("filter_tool"),"chest"},tabfarm={"farm","ОГР",{},F("filter_gardening"),"leaf"},tabfood={"food","КУХ",{},F("filter_cooking"),"book"},tabride={"ride","БИФ",{},F("filter_riding"),"shield"},tabfav={"setting","ИЗБ",{},F("filter_favorites"),"star"},tabsetting={"setting","НАСТ",{},B("configure_mod"),"gear"},tabactive={"setting","ВКЛ",{},B("view_players"),"plus"},tabmap={"map","КАР",{},F("station_cartography"),"map"}
 }
 local function accent(key)local v=features[(key or ""):gsub("^tk:","")];return v and family[v[1]] or family.setting end
 rawset(_G,"TK_ICON_ACCENT",accent)
 -- Correct UTF-8 boundaries even on Lua 5.1, avoiding broken Cyrillic squares.
 local function abbrev(n,max)
  if type(n)~="string" then return "?" end
  local count,last=0,0;for i=1,#n do local b=n:byte(i);if b<128 or b>=192 then count=count+1;if count>max then break end end;last=i end
  return last>0 and n:sub(1,last) or "?"
 end
 local tags={SPEED="БЕГ",FISH="РЫБ",HEAL="ЛЕЧ",FOREST="ЛЕС",RUN="БЕГ",PICK="СБР",CARE="УХД",WATR="ВОД",FOOD="ЕДА",BOSS="БОС"}
 local cache={}
 local function atlas(n)
  local cached=cache[n]
  if cached and cached.path then return cached.path,cached.tex end
  if cached and GetTime()<cached.retry then return nil end
  local tex=n..".tex";local list,seen={},{}
  local function add(a,t)
   t=t or tex
   if type(a)=="string" and type(t)=="string" then
    local key=a.."|"..t
    if not seen[key] then seen[key]=true;list[#list+1]={a,t} end
   end
  end
  if type(GetInventoryItemAtlas)=="function" then
   local ok,a=pcall(GetInventoryItemAtlas,tex,true);if ok then add(a) end
   local ok2,a2=pcall(GetInventoryItemAtlas,tex);if ok2 then add(a2) end
  end
  local recipe=(rawget(_G,"AllRecipes") or {})[n]
  if recipe then
   pcall(function() add(recipe:GetAtlas(),recipe:GetImage()) end)
   add(recipe.atlas,recipe.image)
  end
  for _,a in ipairs({"images/inventoryimages.xml","images/inventoryimages1.xml","images/inventoryimages2.xml","images/inventoryimages3.xml","images/inventoryimages4.xml","images/inventoryimages5.xml"}) do add(a) end
  if TheSim.AtlasContains then
   for _,pair in ipairs(list) do
    local a,t=pair[1],pair[2]
    local ok,v=pcall(function() return TheSim:AtlasContains(a,t) end)
    if ok and v then cache[n]={path=a,tex=t};return a,t end
    if type(resolvefilepath)=="function" then
     local good,path=pcall(resolvefilepath,a)
     if good and path then local yes,has=pcall(function() return TheSim:AtlasContains(path,t) end);if yes and has then cache[n]={path=a,tex=t};return a,t end end
    end
   end
  end
  -- Mobile atlases may become available after prefab or HUD loading.
  cache[n]={retry=GetTime()+10};return nil
 end
 -- Lightweight vector emblems use only the already-loaded neutral square,
 -- unobtrusive outlines and a few primitives. No downloaded image pack or
 -- external assets; they are used only for abstract actions or unavailable art.
 local function vector(parent,shape,size,col)
  local root=parent:AddChild(W("ToolkitVectorIcon"));root:SetClickable(false);local scale=size/40
  local made=0;local ok=true
  local function line(x,y,w,h,ang,c)
   local im=root:AddChild(I("images/global.xml","square.tex"));im:SetClickable(false);im:SetPosition(x*scale,y*scale,0);im:ScaleToSize(w*scale,h*scale);im:SetTint(unpack(c or col));if ang and ang~=0 then if im.SetRotation then im:SetRotation(ang)else ok=false end end;made=made+1
  end
  local function ring(r,t)
   for i=0,7 do local a=i*math.pi/4;line(math.cos(a)*r,math.sin(a)*r,r*.83,t,i*45+90)end
  end
  local dark={.21,.13,.075,1};local gold={.97,.84,.59,1}
  if shape=="radius" then ring(12,2.4);line(0,0,3,3,45,gold);line(11,10,14,3,45,gold);line(16,16,6,3,0,gold);line(17,14,3,6,0,gold)
  elseif shape=="zoom" then ring(10,3);line(10,-10,16,4,-45);line(0,0,10,2,0);line(0,0,2,10,0)
  elseif shape=="clock" then ring(12,2.6);line(0,4,3,10,0);line(4,0,9,3,0)
  elseif shape=="sun" then ring(8,3);for i=0,7 do local a=i*math.pi/4;line(math.cos(a)*15,math.sin(a)*15,6,2.5,i*45)end
  elseif shape=="heart" then line(-6,4,12,10,45);line(6,4,12,10,45);line(0,-3,17,17,45)
  elseif shape=="skull" then line(0,4,22,18,0);line(0,-8,14,7,0);line(-5,5,4,5,0,dark);line(5,5,4,5,0,dark);for _,x in ipairs({-4,0,4})do line(x,-10,1.3,4,0,dark)end
  elseif shape=="plus" then line(0,0,25,7,0);line(0,0,7,25,0)
  elseif shape=="grid" then for _,x in ipairs({-7,7})do for _,y in ipairs({-7,7})do line(x,y,10,10,0);line(x,y,5,5,0,dark)end end
  elseif shape=="eye" then line(-6,5,14,2.6,32);line(6,5,14,2.6,-32);line(-6,-5,14,2.6,-32);line(6,-5,14,2.6,32);line(0,0,8,8,45)
  elseif shape=="chart" then line(-13,-12,28,2.5,0);line(-9,-5,6,12,0);line(0,-1,6,20,0);line(9,4,6,29,0)
  elseif shape=="opacity" then ring(12,2.6);for _,y in ipairs({-8,-4,0,4,8})do line(-3,y,10,2.4,0)end
  elseif shape=="gear" then ring(10,5);for i=0,7 do local a=i*math.pi/4;line(math.cos(a)*14,math.sin(a)*14,6,6,i*45)end
  elseif shape=="leaf" then line(0,2,19,12,45);line(0,-5,17,2,45,dark);line(-9,-9,10,2.5,45)
  elseif shape=="map" or shape=="book" then line(-7,1,13,22,0);line(7,1,13,22,0);line(0,0,2.5,25,0,dark);for _,y in ipairs({-5,0,5})do line(-7,y,7,1.4,0,dark);line(7,y,7,1.4,0,dark)end
  elseif shape=="chest" then line(0,-1,29,18,0);line(0,6,28,8,0);line(0,3,28,2,0,dark);line(0,1,7,7,0,dark);line(0,1,3,4,0,gold)
  elseif shape=="sword" then line(1,2,5,27,-45);line(-7,-6,15,4,45);line(-10,-10,5,8,-45)
  elseif shape=="shield" then line(0,3,23,17,0);line(0,-7,15,15,45);line(0,3,3,15,0,dark)
  elseif shape=="arrow" or shape=="down" then local a=shape=="down" and -90 or 0;local function l(x,y,w,h,r)if shape=="down" then x,y=y,-x end;line(x,y,w,h,r+a)end;l(0,0,25,4,0);l(9,4,12,4,-45);l(9,-4,12,4,45)
  elseif shape=="arrows" then line(0,0,27,3,0);line(0,0,3,27,0);for _,a in ipairs({0,90,180,270})do local r=a*math.pi/180;line(math.cos(r)*13,math.sin(r)*13,6,6,45)end
  elseif shape=="star" then for i=0,4 do local a=i*math.pi*.4+math.pi/2;line(math.cos(a)*6,math.sin(a)*6,13,5,i*72+90)end
  else ok=false end
  if not ok or made==0 then root:Kill();return nil end
  return root
 end
 local function bind(parent,n,x,y,size,tag)
  local im=parent:AddChild(I());im:SetPosition(x,y,0);im:SetClickable(false);im:Hide()
  local t=parent:AddChild(T(CHATFONT or NUMBERFONT,math.max(13,math.min(21,size*.39)),""));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(.98,.91,.75,1);t:Hide()
  local custom=nil;local current=nil;local loaded=false;local retry=0
  local function set(v)
   if v==current and (loaded or GetTime()<retry) then return end
   current=v;loaded=false;retry=GetTime()+10;im:Hide();t:Hide();if custom then custom:Kill();custom=nil end
   if type(v)~="string" or v=="" then return end
   local spec=features[v:gsub("^tk:","")];if v:sub(1,3)~="tk:" then spec=nil end
   local items=spec and spec[3] or {v};local names={};for _,id in ipairs(items)do names[#names+1]=id;for _,a in ipairs(alternatives[id] or {}) do names[#names+1]=a end end
   local function native(path,tex,colour)
    local ok=pcall(function() im:SetTexture(path,tex);im:SetPosition(x,y,0);im:ScaleToSize(size,size);tint(parent,im,colour[1],colour[2],colour[3],colour[4] or 1,"icon");im:Show()end)
    if ok then loaded=true;im._tkIconKey=v;im._tkIconTexture=tex;return true end
    return false
   end
   for _,id in ipairs(names) do local path,tex=atlas(id);if path and native(path,tex,{1,1,1,1}) then return end end
   if spec and spec[4] then
    local asset=spec[4];local has=rawget(_G,"TK_HAS_ASSET");if has and has(asset[1],asset[2]) and native(asset[1],asset[2],accent(v)) then return end
   end
   -- If the port has a registered atlas but no texture probe, retain a
   -- semantic caption rather than showing an unlabelled blank/white square.
   local name=items[1] or v;local ru=rawget(_G,"STRINGS");ru=ru and ru.NAMES and ru.NAMES[name:upper()]
   local ab=spec and spec[2] or short[name] or (type(ru)=="string" and ru~="" and abbrev(ru,3)) or tags[tag] or (tag and tag~="" and abbrev(tag,3)) or "?"
   if not TheSim.AtlasContains and type(GetInventoryItemAtlas)=="function" and #items>0 then
    local ok,path=pcall(GetInventoryItemAtlas,name..".tex");if ok and type(path)=="string" and path~="" then
     local shown=pcall(function()im:SetTexture(path,name..".tex");im:ScaleToSize(size*.73,size*.73);im:SetPosition(x,y+size*.14,0);tint(parent,im,1,1,1,1,"icon");im:Show()end)
     if shown then t:SetPosition(x,y-size*.31,0);t:SetString(ab);t:Show();t._tkIconKey=v;im._tkIconKey=v;loaded=true;return end
    end
   end
   if spec and spec[5] then local ok,result=pcall(vector,parent,spec[5],size,accent(v));if ok and result then custom=result;custom:SetPosition(x,y,0);custom._tkIconKey=v;loaded=true;return end end
   t:SetPosition(x,y,0);t:SetString(ab);t:Show();t._tkIconKey=v
  end
  set(n);return set
 end
 rawset(_G,"MQ4_ICON_BIND",bind)
 -- The original third-party HPB sender, chat filter, entity lookup, and
 -- lifecycle stay in place. Decorate its actual bars after each base update.
 if p._mqhpstylewatch then p._mqhpstylewatch:Cancel();p._mqhpstylewatch=nil end
 local function alive(w) return w and w.inst and w.inst:IsValid() end
 local function box(parent,r,g,b,a)
  local im=parent:AddChild(I("images/global.xml","square.tex"));im:SetClickable(false);im:SetTint(r,g,b,a);return im
 end
 local function rect(im,width,height,x,y)
  im:SetSize(math.max(.1,width),height);im:SetPosition(x or 0,y or 0,0)
 end
 local function lerp(a,b,t) return a+(b-a)*t end
 local function clamp(v) return math.max(0,math.min(1,v)) end
 local function resetbar(b)
  if b._mqstyle and alive(b._mqstyle.root) then b._mqstyle.root:Kill() end
  b._mqstyle=nil
  for _,w in ipairs({b.g,b.f,b.t}) do if alive(w) then w:Show() end end
 end
 local function skin(b)
  if b._mqstyle and b._mqstyle.version==36 and alive(b._mqstyle.root) then return b._mqstyle end
  if b._mqstyle then resetbar(b) end
  local o={version=36};o.root=b:AddChild(W("ToolkitVital"));o.root:SetClickable(false);b._mqstyle=o
  b:SetClickable(false)
  o.edge=box(o.root,.39,.27,.15,1);o.bg=box(o.root,.061,.041,.028,.98)
  o.trail=box(o.root,.88,.61,.27,.93);o.fill=box(o.root,.67,.17,.12,1)
  o.highlight=box(o.root,1,.84,.59,.22);o.flash=box(o.root,1,1,1,0)
  o.left=box(o.root,.75,.6,.35,1);o.right=box(o.root,.75,.6,.35,1)
  o.crest=box(o.root,.75,.6,.35,1)
  o.notches={};for i=1,3 do o.notches[i]=box(o.root,.06,.04,.028,.7) end
  o.tagBg=box(o.root,.075,.05,.033,.94)
  o.shadow=o.root:AddChild(T(TALKINGFONT or NUMBERFONT,20,""));o.shadow:SetColour(.02,.03,.025,1);o.shadow:SetClickable(false)
  o.text=o.root:AddChild(T(TALKINGFONT or NUMBERFONT,20,""));o.text:SetColour(.98,.94,.82,1);o.text:SetClickable(false)
  for _,w in ipairs({b.g,b.f,b.t}) do if alive(w) then w:Hide() end end
  return o
 end
 local function draw(R,dt)
  dt=math.min(.15,math.max(0,tonumber(dt) or .033))
  local now=GetTime();local controls=p.HUD and p.HUD.controls
  local origin=controls and controls:GetWorldPosition();local scale=controls and controls:GetScale().x
  local mode=tonumber(rawget(_G,"MQ18_HP_MODE")) or 1
  for id,b in pairs(R.B or {}) do
   local d=p._hd and p._hd[id];local e=R.E and R.E[id]
   if alive(b) and d and d[1] and d[1]>0 and d[2] and d[3] and d[3]>0 and e and e:IsValid() then
    local o=skin(b);local goal=clamp(d[2]/d[3]);local boss=e:HasTag("epic")
    if origin and scale and math.abs(scale)>.001 then
     local x,y,z=e.Transform:GetWorldPosition();local h=3
     if boss and e.GetPhysicsRadius then
      local ok,r=pcall(e.GetPhysicsRadius,e,0);if ok and type(r)=="number" then h=math.max(3,math.min(5.5,2.1+r)) end
     end
     local sx,sy=TheSim:GetScreenPos(x,y+h,z)
     if sx and sy then b:SetPosition((sx-origin.x)/scale,(sy-origin.y)/scale,0) end
    end
    if not o.hp then o.hp=goal;o.tail=goal;o.goal=goal;o.flashleft=0 end
    if goal<o.goal then o.tail=math.max(o.tail,o.hp,o.goal);o.hold=now+.34;o.flashleft=.20;o.healing=false
    elseif goal>o.goal then o.flashleft=.22;o.healing=true;o.tail=goal;o.hold=now end
    o.goal=goal;o.hp=lerp(o.hp,goal,1-math.exp(-dt*13))
    if now>=(o.hold or 0) then o.tail=lerp(o.tail,goal,1-math.exp(-dt*4)) end
    if math.abs(o.hp-goal)<.001 then o.hp=goal end
    if math.abs(o.tail-goal)<.001 then o.tail=goal end
    o.tail=math.max(o.hp,o.tail);o.flashleft=math.max(0,o.flashleft-dt)
    local width=boss and 146 or 100;local height=boss and 10 or 7
    local red,green,blue
    if d[1]==1 then red,green,blue=.34,.70,.98
    elseif d[1]==2 then red,green,blue=.38,.88,.66
    elseif d[1]==3 then red,green,blue=.74,.76,.69
    else red,green,blue=goal>.55 and .84 or .99,goal>.55 and .36 or (.16+goal*.42),.22 end
    local critical=goal<=.25 and d[1]>=4
    local er,eg,eb=.42,.58,.47
    if boss then er,eg,eb=.91,.72,.39 end
    if critical then er,eg,eb=.98,.27,.19 end
    o.edge:SetTint(er*.56,eg*.56,eb*.56,1)
    rect(o.edge,width+4,height+4);rect(o.bg,width,height)
    rect(o.trail,width*o.tail,height,-width/2+width*o.tail/2,0)
    rect(o.fill,width*o.hp,height,-width/2+width*o.hp/2,0);o.fill:SetTint(red,green,blue,1)
    rect(o.highlight,width*o.hp,math.max(1,height*.23),-width/2+width*o.hp/2,height*.32)
    rect(o.flash,width,height);if o.healing then o.flash:SetTint(.60,1,.72,o.flashleft) else o.flash:SetTint(1,.83,.57,o.flashleft*1.1) end
    for i,n in ipairs(o.notches) do rect(n,1,height,-width/2+i*width/4,0);if boss or mode==3 then n:Show() else n:Hide() end end
    o.left:SetTint(er,eg,eb,1);o.right:SetTint(er,eg,eb,1);o.crest:SetTint(er,eg,eb,1)
    rect(o.left,3,height+6,-width/2-3);rect(o.right,3,height+6,width/2+3);rect(o.crest,boss and 14 or 8,2,0,height/2+3)
    local label=mode==2 and (math.floor(goal*100+.5).."%") or (tostring(d[2]).."/"..tostring(d[3]))
    if mode==3 then o.text:Hide();o.shadow:Hide();o.tagBg:Hide() else
     o.text:Show();o.shadow:Show();o.tagBg:Show();rect(o.tagBg,boss and 124 or 88,18,0,height/2+15)
     if o.label~=label then o.label=label;o.text:SetString(label);o.shadow:SetString(label) end
     o.text:SetPosition(0,height/2+15,0);o.shadow:SetPosition(1,height/2+14,0)
     if critical then o.text:SetColour(1,.56,.4,1) else o.text:SetColour(.98,.94,.82,1) end
    end
   end
  end
 end
 local function attach()
  if not p:IsValid() or not p.HUD or not p.HUD.controls then return end
  local R=p.HUD.controls.hpb
  if not alive(R) or type(R.OnUpdate)~="function" then return end
  if R._mq18wrapper and R.OnUpdate==R._mq18wrapper then return end
  local base=R.OnUpdate
  for _,b in pairs(R.B or {}) do if alive(b) then pcall(resetbar,b) end end
  if R._mqhpfailed==base then return end
  local wrapper=function(self,dt)
   base(self,dt)
   -- Base positions are calculated with an old HUD origin/scale. Refresh them
   -- using the current layout after screen rotation or HUD scaling.
   local ok,err=pcall(draw,R,dt)
   if not ok then
    R._mqhpfailed=base
    R.OnUpdate=base
    for _,b in pairs(R.B or {}) do if alive(b) then pcall(resetbar,b) end end
    if not R._mqhperror then R._mqhperror=true;Networking_SystemMessage("HP Bars style: "..tostring(err)) end
   end
  end
  R._mq18wrapper=wrapper;R.OnUpdate=wrapper
 end
 p._mqhpstylewatch=p:DoPeriodicTask(.8,function() pcall(attach) end,0)
end
-- Admin-only network transport. Remote consoles on older mobile ports
-- can truncate long commands. Split only our own Lua program; each chunk
-- remains below a conservative byte budget and executes only once complete.
local function sendRemoteProgram(p,program)
 if not TheNet or type(TheNet.SendRemoteExecute)~="function" then return false,"Нет удалённой консоли" end
 if type(TheNet.GetIsServerAdmin)~="function" or not TheNet:GetIsServerAdmin() then return false,"Нужны права администратора" end
 local x,_,z=p.Transform:GetWorldPosition()
 local function send(v)
  local ok,result=pcall(TheNet.SendRemoteExecute,TheNet,v,x,z)
  return ok and result~=false
 end
 if type(TheSim.ZipAndEncodeString)=="function" and #program>800 then
  local ok,v=pcall(TheSim.ZipAndEncodeString,TheSim,program)
  if ok and type(v)=="string" and #v+150<#program then
   program="local s=TheSim:DecodeAndUnzipString("..string.format("%q",v)..");local f,e=loadstring(s);if f then f() else print(e) end"
  end
 end
 if #program<=850 then return send(program) end
 local seq=(p._tkRemoteSeq or 0)+1;p._tkRemoteSeq=seq
 local uid=tostring(p.userid or "local");local token=uid..":"..math.floor(GetTime()*1000)..":"..seq
 local pieces={};local start=1
 while start<=#program do
  local last=math.min(#program,start+399)
  -- Lua format %q can escape newlines and quotes, so bound encoded bytes.
  while #string.format("%q",program:sub(start,last))>420 do last=last-1 end
  while last>start and program:byte(last+1) and program:byte(last+1)>=128 and program:byte(last+1)<192 do last=last-1 end
  pieces[#pieces+1]=program:sub(start,last);start=last+1
 end
 if #pieces>48 then return false,"Слишком большой серверный пакет" end
 for i,v in ipairs(pieces) do
  local code="local TK26Q=rawget(_G,\"TK26Q\") or {};rawset(_G,\"TK26Q\",TK26Q);local k="..string.format("%q",token)..";local t=GetTime();for a,b in pairs(TK26Q)do if t-b.t>30 then TK26Q[a]=nil end end;local q=TK26Q[k] or {t=t,n=0};TK26Q[k]=q;local i="..i..";if not q[i] then q[i]="..string.format("%q",v)..";q.n=q.n+1 end;if q.n=="..#pieces.." then TK26Q[k]=nil;local f,e=loadstring(table.concat(q));if f then f() else print(e) end end"
  if #code>850 or not send(code) then return false,"Сервер отклонил пакет" end
 end
 return true
end
rawset(_G,"TK26_SEND_REMOTE",sendRemoteProgram)
-- Private vanilla-RPC carrier registered in the normal mod popup table.
-- No use of chat/history, no replacement of built-in popup entries.
local TK27_POPUP="dst_toolkit_hp_popup27"
local TK27_SERVER_URL="https://raw.githubusercontent.com/wellsmoke93-cmd/dst-mobile-qol./de36ef152f6ef47f7d055a593b7e658111c92085/dst_toolkit_4_5_5_server.lua"
local function registerHP27(p)
 local maps=rawget(_G,"MOD_POPUPS_BY_POPUP_CODE")
 if type(maps)~="table" or not CLIENT_RPC or not CLIENT_RPC.ShowPopup or type(GetPopupFromPopupCode)~="function" then return false end
 maps[TK27_POPUP]=maps[TK27_POPUP] or {}
 local entry=maps[TK27_POPUP][1] or {};maps[TK27_POPUP][1]=entry
 if type(MOD_POPUP_IDS)=="table" then MOD_POPUP_IDS[TK27_POPUP]=MOD_POPUP_IDS[TK27_POPUP] or {[1]="TK27Health"} end
 entry.id="TK27Health";entry.mod_name=TK27_POPUP;entry.code=1
 entry.fn=function(player,show,kind,...)
  if ThePlayer~=p or player~=p or show~=true then return end
  if kind=="DATA" then local f=rawget(_G,"TK_RECEIVE_PACKET");if f then f(...) end
  elseif kind=="HP" then local f=rawget(_G,"TK_RECEIVE_HP26");if f then f(...) end end
 end
 entry.validaterpcfn=function(op,ver) return op=="SUBSCRIBE" and ver==27 end
 entry.Close=function(self,player,op,ver) local q=rawget(_G,"TK_SHARE_SERVER");if op=="SUBSCRIBE" and ver==27 and q and q.subscribe then q:subscribe(player,27) end end
 return GetPopupFromPopupCode(1,TK27_POPUP)==entry
end
local TK28_DIRECT_HELPERS=[=[
TK28Send=function(p,m)if p and p:IsValid() and p.userid and CLIENT_RPC and CLIENT_RPC.ShowPopup and SendRPCToClient then pcall(SendRPCToClient,CLIENT_RPC.ShowPopup,p.userid,1,"dst_toolkit_hp_popup27",true,"DATA",m)end end
TK28Player=function(u)for _,p in ipairs(AllPlayers or {})do if p.userid==u then return p end end;local p=ConsoleCommandPlayer();if p and p.userid==u then return p end end
TK29Changed=function(p,k,s)local t=GetTime();local a="_tk28"..k.."Sig";local b="_tk28"..k.."At";if p[a]==s and t-(p[b]or 0)<1.25 then return false end;p[a]=s;p[b]=t;return true end
TK29Rows=function(p,q,n)local a={};for i=1,n do a[i]=q[i].v end;table.sort(a);return TK29Changed(p,"M",table.concat(a))and a or nil end
]=]
local TK28_DIRECT_MOB=[=[
TK28Mob=function(p)local x,y,z=p.Transform:GetWorldPosition();local q={};for _,e in ipairs(TheSim:FindEntities(x,y,z,35,nil,{"INLIMBO","FX","wall","structure","playerghost","isdead"}))do local h=e.components and e.components.health;if e~=p and h and h.currenthealth and h.currenthealth>0 and h.maxhealth and h.maxhealth>0 and e.Network and e.Network.GetNetworkID then local ok,id=pcall(e.Network.GetNetworkID,e.Network);id=ok and tonumber(id);if id and id>0 then q[#q+1]={v=string.format("%d,%.3f,%.3f;",id,h.currenthealth,h.maxhealth),d=p:GetDistanceSqToInst(e)-(e:HasTag("player") and 10000 or (e.components.combat and e.components.combat.target and type(e.components.combat.target.HasTag)=="function" and e.components.combat.target:HasTag("player")) and 5000 or 0)}end end end;table.sort(q,function(a,b)return a.d<b.d end);local n=math.min(24,#q);local all=TK29Rows(p,q,n);if not all then return end;local parts=math.max(1,math.ceil(n/4));p._tk28Seq=(p._tk28Seq or 0)+1;for part=1,parts do local a={};for i=(part-1)*4+1,math.min(part*4,n)do a[#a+1]=all[i] end;TK28Send(p,"TK28M:"..p._tk28Seq..":"..part..":"..parts..":"..(#a>0 and table.concat(a)or"none"))end end
]=]
local TK28_DIRECT_BOSS=[=[
TK28Boss=function(p)local x,y,z=p.Transform:GetWorldPosition();local b,d;for _,e in ipairs(TheSim:FindEntities(x,y,z,35,nil,{"INLIMBO","FX","playerghost","isdead"}))do local h=e.components and e.components.health;if h and h.currenthealth and h.currenthealth>0 and h.maxhealth and h.maxhealth>0 and(e:HasTag("epic")or e:HasTag("boss")or e:HasTag("deerclops")or e.prefab=="daywalker"or e.prefab=="daywalker2"or e.prefab=="warg"or e.prefab=="spiderqueen")then local n=p:GetDistanceSqToInst(e);if not d or n<d then b,d=e,n end end end;local h=b and b.components.health;local m="M4B:"..(h and string.format("%s|%.3f|%.3f|%d",b.prefab,h.currenthealth,h.maxhealth,b.GUID)or"none");if TK29Changed(p,"B",m)then TK28Send(p,m)end end
]=]
local TK29_BASE_HELPERS=[=[
TK28Send=function(p,m)if p and p:IsValid() and p.userid and CLIENT_RPC and CLIENT_RPC.ShowPopup and SendRPCToClient then pcall(SendRPCToClient,CLIENT_RPC.ShowPopup,p.userid,1,"dst_toolkit_hp_popup27",true,"DATA",m)end end
TK28Player=function(u)for _,p in ipairs(AllPlayers or {})do if p.userid==u then return p end end;local p=ConsoleCommandPlayer();if p and p.userid==u then return p end end
]=]
local TK29_BASE_MOB=[=[
TK28Mob=function(p)local x,y,z=p.Transform:GetWorldPosition();local q={};for _,e in ipairs(TheSim:FindEntities(x,y,z,35,nil,{"INLIMBO","FX","wall","structure","playerghost","isdead"}))do local h=e.components and e.components.health;if e~=p and h and h.currenthealth and h.currenthealth>0 and h.maxhealth and h.maxhealth>0 and e.Network and e.Network.GetNetworkID then local ok,id=pcall(e.Network.GetNetworkID,e.Network);id=ok and tonumber(id);if id and id>0 then q[#q+1]={v=string.format("%d,%.3f,%.3f;",id,h.currenthealth,h.maxhealth),d=p:GetDistanceSqToInst(e)-(e:HasTag("player") and 10000 or (e.components.combat and e.components.combat.target and type(e.components.combat.target.HasTag)=="function" and e.components.combat.target:HasTag("player")) and 5000 or 0)}end end end;table.sort(q,function(a,b)return a.d<b.d end);local n=math.min(24,#q);local parts=math.max(1,math.ceil(n/4));p._tk28Seq=(p._tk28Seq or 0)+1;for part=1,parts do local a={};for i=(part-1)*4+1,math.min(part*4,n)do a[#a+1]=q[i].v end;TK28Send(p,"TK28M:"..p._tk28Seq..":"..part..":"..parts..":"..(#a>0 and table.concat(a)or"none"))end end
]=]
local TK29_BASE_BOSS=[=[
TK28Boss=function(p)local x,y,z=p.Transform:GetWorldPosition();local b,d;for _,e in ipairs(TheSim:FindEntities(x,y,z,35,nil,{"INLIMBO","FX","playerghost","isdead"}))do local h=e.components and e.components.health;if h and h.currenthealth and h.currenthealth>0 and h.maxhealth and h.maxhealth>0 and(e:HasTag("epic")or e:HasTag("boss")or e:HasTag("deerclops")or e.prefab=="daywalker"or e.prefab=="daywalker2"or e.prefab=="warg"or e.prefab=="spiderqueen")then local n=p:GetDistanceSqToInst(e);if not d or n<d then b,d=e,n end end end;local h=b and b.components.health;TK28Send(p,"M4B:"..(h and string.format("%s|%.3f|%.3f|%d",b.prefab,h.currenthealth,h.maxhealth,b.GUID)or"none"))end
]=]
local function direct28(p,key,on,baseline)
 if key~="mobhp" and key~="boss" or not TheNet or type(TheNet.GetIsServerAdmin)~="function" or not TheNet:GetIsServerAdmin() then return false end
 local uid=p.userid
 if (type(uid)~="string" or uid=="") and type(TheNet.GetUserID)=="function" then local ok,v=pcall(TheNet.GetUserID,TheNet);if ok then uid=v end end
 if type(uid)~="string" or uid=="" then return false end
 local x,_,z=p.Transform:GetWorldPosition()
 local function send(s)local ok,v=pcall(TheNet.SendRemoteExecute,TheNet,s,x,z);return ok and v~=false end
 local t=key=="mobhp" and "_tk28Mob" or "_tk28Boss";local fn=key=="mobhp" and "TK28Mob" or "TK28Boss"
 if on and not (send(baseline and TK29_BASE_HELPERS or TK28_DIRECT_HELPERS) and send(key=="mobhp" and (baseline and TK29_BASE_MOB or TK28_DIRECT_MOB) or (baseline and TK29_BASE_BOSS or TK28_DIRECT_BOSS))) then return false end
 local pre='local u='..string.format('%q',uid)..';local p;for _,v in ipairs(AllPlayers or {})do if v.userid==u then p=v;break end end;if not p then local v=ConsoleCommandPlayer();if v and v.userid==u then p=v end end;if not p then return end;'
 local code=pre..'if p.'..t..' then p.'..t..':Cancel();p.'..t..'=nil end;'
 if on then local stamp=key=="mobhp" and "_tk28MSig" or "_tk28BSig";local period=baseline and ".4" or (key=="mobhp" and ".28" or ".3");code=code..'p.'..stamp..'=nil;if '..fn..' and TK28Send then TK28Send(p,"TK28DIRECT:'..key..'");'..fn..'(p);p.'..t..'=p:DoPeriodicTask('..period..',function()if p:IsValid()then '..fn..'(p)end end)end'
 end
 return send(code)
end
local function inline29(p,code,raw)
 if not p or not p:IsValid() or not TheNet or type(TheNet.GetIsServerAdmin)~="function" or not TheNet:GetIsServerAdmin() then return false,"Нужны права администратора" end
 if type(code)~="string" or type(TheNet.SendRemoteExecute)~="function" then return false,"Нет консоли сервера" end
 local uid=p.userid
 if (type(uid)~="string" or uid=="") and type(TheNet.GetUserID)=="function" then local ok,v=pcall(TheNet.GetUserID,TheNet);if ok then uid=v end end
 if type(uid)~="string" or uid=="" then return false,"Нет ID игрока" end
 local x,_,z=p.Transform:GetWorldPosition()
 local function send(s)local ok,v=pcall(TheNet.SendRemoteExecute,TheNet,s,x,z);return ok and v~=false end
 local function transmit(s)
  if #s<=850 then return send(s) end
  return sendRemoteProgram(p,s)
 end
 if raw then return transmit(code) end
 local pre="local f=rawget(_G,\"TK28Player\");local g=rawget(_G,\"TK28Send\");local p=f and f("..string.format("%q",uid)..");if not p or not g then return end;local _mq_local=false;local function TK_SERVER_DATA(m)return g(p,m)end;"
 if not transmit(TK28_DIRECT_HELPERS) then return false,"Нет серверного помощника" end
 return transmit(pre..code)
end
rawset(_G,"TK29_INLINE_REMOTE",inline29)
local function installHP27Control(p)
 local world,hud=TheWorld,p.HUD
 for k,v in pairs(p._tk28Direct or {}) do if v then pcall(direct28,p,k,false) end end
 local generation={};p._tk27Generation=generation;p._tkPopup27=registerHP27(p);p._tk27Ready=false;p._tk27Attempts=0;p._tk27Desired={};p._tk27Fallback=nil;p._tk27ServerCount=nil;p._tk28Direct={};p._tk28Ack={};p._tk28Assembly=nil;rawset(_G,"TK28_DIRECT_CONTROL",function(key,on)return direct28(p,key,on)end)
 rawset(_G,"TK27_HP_CONTROL",nil)
 if not p._tkPopup27 then return false end
 local function control(key,on)
  if ThePlayer~=p or not p:IsValid() or p._tk27Generation~=generation or TheWorld~=world or p.HUD~=hud or (key~="hello" and key~="mobhp" and key~="boss") then return false end
  local uid=p.userid
  if (type(uid)~="string" or uid=="") and TheNet and type(TheNet.GetUserID)=="function" then local ok,v=pcall(TheNet.GetUserID,TheNet);if ok then uid=v end end
  local seq=(p._tk27Seq or 0)+1;p._tk27Seq=seq
  if key~="hello" then p._tk27Desired[key]={on=not not on,seq=seq};if not on and p._tk28Direct[key] then direct28(p,key,false);p._tk28Direct[key]=nil;p._tk28Ack[key]=nil end end
  local svc=rawget(_G,"TK_SHARE_SERVER")
  if TheWorld.ismastersim then
   if svc and svc.version==27 then
    if key=="hello" then return true end
    svc:setFlag(p,key,on,true);return true
   end
   return false
  end
  local admin=false
  if TheNet and type(TheNet.GetIsServerAdmin)=="function" then local ok,v=pcall(TheNet.GetIsServerAdmin,TheNet);admin=ok and v end
  if admin and type(uid)=="string" and uid~="" and TheNet.SendRemoteExecute then
   -- One short standard remote-console request. Load service from a pinned URL
   -- on the server, not a series of large console command fragments.
   local code="local u,k,o,n="..string.format("%q,%q,%s,%d",uid,key,tostring(not not on),seq)..";local function f(s)if s and s.version==27 then s:control(u,k,o,n) end end;local h=rawget(_G,\"TK_SHARE_SERVER\");if h and h.version==27 and h.hpRangeRevision==3 then f(h) else TheSim:QueryServer("..string.format("%q",TK27_SERVER_URL)..",function(a,b)if b and type(a)=='string' then local q=loadstring(a);if q then local y,r=pcall(q);if y then f(r) end end end end,'GET')end"
   local x,_,z=p.Transform:GetWorldPosition()
   local ok,v=pcall(TheNet.SendRemoteExecute,TheNet,code,x,z)
   p._tk27Sent=ok and v~=false
   if key~="hello" and on then
    local function stillWanted()
     local want=p._tk27Desired[key]
     return ThePlayer==p and p:IsValid() and p._tk27Generation==generation and TheWorld==world and p.HUD==hud and want and want.seq==seq and want.on
    end
    local function fresh()
     local q=p._mq4 or {};local at=key=="mobhp" and (q.mobhpDataAt or q.mobhpLocalAt) or (q.boss and q.boss.got and q.boss.last)
     return type(at)=="number" and GetTime()-at<3.7
    end
    p:DoTaskInTime(4,function()
     if not stillWanted() or fresh() then return end
     p._tk28Direct[key]=direct28(p,key,true)
     p:DoTaskInTime(2,function()
      if not stillWanted() or fresh() then return end
      -- Exact 2.8 scanner, already confirmed by the user's mobile test.
      p._tk28Direct[key]=direct28(p,key,true,true)
     end)
    end)
   end
   if not p._tk27Fallback then
    p._tk27Fallback=true
    p:DoTaskInTime(8,function()
     if ThePlayer~=p or not p:IsValid() or p._tk27Generation~=generation or TheWorld~=world or p.HUD~=hud or p._tk27Ready then return end
     local waiting=false;for k,v in pairs(p._tk27Desired) do if v.on and not p._tk28Ack[k] then waiting=true end end;if not waiting and next(p._tk27Desired) then return end
     local source=rawget(_G,"TK_SHARE_SERVER_INIT") or rawget(_G,"TK_SHARE_SERVER_SOURCE")
     if type(source)~="string" or source=="" then return end
     local program="if not TK_SHARE_SERVER or TK_SHARE_SERVER.version~=27 or TK_SHARE_SERVER.hpRangeRevision~=3 then "..source.." end;local s=TK_SHARE_SERVER;if s then s:control("..string.format("%q",uid)..",'hello',false,0);"
     for k,v in pairs(p._tk27Desired) do program=program.."s:control("..string.format("%q,%q,%s,%d",uid,k,tostring(v.on),v.seq)..");" end
     program=program.."end"
     p._tk27FallbackSent=sendRemoteProgram(p,program)
    end)
   end
   return p._tk27Sent
  elseif key=="hello" and RPC and RPC.ClosePopup and type(SendRPCToServer)=="function" and p._tk27Attempts<3 then
   -- This is a read-only subscription to the recipient's own visible entities.
   p._tk27Attempts=p._tk27Attempts+1
   local ok,v=pcall(SendRPCToServer,RPC.ClosePopup,1,TK27_POPUP,"SUBSCRIBE",27)
   return ok and v~=false
  end
  return false
 end
 rawset(_G,"TK27_HP_CONTROL",control)
 return true
end
local s=[====[
-- A saved console macro is tied to the verified release and live world.
-- Never execute an older unverified module from persistent storage.
local packedCache=rawget(_G,"TK_MODULE_CACHE")
local function packCurrent()
 return packedCache and packedCache.release=="4.7.8" and rawget(_G,"TK_MODULE_CACHE")==packedCache and packedCache.player==ThePlayer and ThePlayer and ThePlayer:IsValid() and packedCache.hud==ThePlayer.HUD and packedCache.world==TheWorld
end
local function apply(k,on)
if not packCurrent() then error("Запусти Toolkit 4.7.8 в текущем мире") end
if k=="cook" or k=="smartpot" or k=="food" or k=="book" then k="kitchen" end
-- Old saved macros must not reactivate retired features.
if ({range=true,rarity=true,memory=true,forest=true,abigail=true})[k] then return end
-- New native screen: fixed widgets; direct dispatch; no console macro or remote catalog in main menu.
if k=="menu" then
 local p=assert(ThePlayer,"Войди в мир")
 local existing=rawget(_G,"TK_NATIVE_SCREEN")
 if existing and existing.inst and existing.inst:IsValid() then return existing end
 local Screen=require("widgets/screen");local Widget=require("widgets/widget")
 local Image=require("widgets/image");local Text=require("widgets/text");local IB=require("widgets/imagebutton")
 local C={bg={.44,.32,.20,1},surface={.47,.35,.225,1},line={.70,.52,.32,1},ink={1,.97,.85,1},muted={.95,.87,.71,1},amber={1,.85,.53,1},teal={.80,.96,.60,1},green={.32,.44,.23,1},red={1,.50,.37,1},button={.30,.22,.13,1},dark={.15,.095,.045,1}}
 local sections={
  {"Бой",{"mobhp","boss","zones","damage","heal","speed","armor","buff"}},
  {"Мир и свет",{"statusplus","day","minimap","zoom","light","fuel","localburn","fire","events"}},
  {"Ресурсы",{"warehouse","gather","fishing","ground","quickcraft"}},
  {"Огород и база",{"farm","till","crop","blueprint","buildgrid"}},
  {"Кухня",{"kitchen"}},
  {"Бифало",{"beef","ride"}},
  {"Избранное",{}},
  {"Настройки",{"opacity","panels","layout","badges","hpstyle","hpvisibility","hpmode","healprofile","mover","restore","advanced","hpcheck"}},
  {"Активные",{}},
  {"Главная",{}}
 }
 -- title, description, guidance, icon, host-only (unless explicitly noted)
 local defs={
  badges={"Значки статуса","Рассудок: карта; здоровье: зум; голод: активные команды","Нажатия на родные значки; отключай здесь, если нужны обычные действия.","healingsalve"},
  statusplus={"Расширенный статус","Температура, сезон, луна","Реальные данные рядом с нативными показателями, без дублей HP.","heatrock"},
  minimap={"Миникарта","Карта разведанной территории","Компактная миникарта без отдельных +/-; масштаб меняешь в штатной большой карте.","mapscroll"},
  zoom={"Зум камеры","Приближение и отдаление","Кнопки + / − / сброс; только существующая игровая камера.","compass"},
  buildgrid={"Сетка стройки","Точки размещения и допустимость","Включи, затем выбери постройку или саженец в штатном крафте: сетка появится при размещении. Кнопка меняет форму.","hammer"},
  quickcraft={"Быстрый крафт","Явный выбор доступных рецептов","Предметные кнопки, обычный родной крафт без расхода ресурсов до нажатия.","axe"},
  layout={"Раскладка HUD","Безопасная / своя позиция","Информационные значки размещаются автоматически; рабочая панель одна. Свои позиции вне штатных кнопок.","gears"},
  events={"События мира","Календарь сезона и реальные таймеры","На сервере хозяина — проверенные таймеры, без боевых предупреждений.","pocketwatch_recall"},
  ground={"Предметы рядом","Нативный каталог ближайших предметов","Открой сумку на HUD, выбери предмет и нажми Подобрать.","backpack"},
  zones={"Радиус атаки","Контур удара и направление выхода","Стрелка только при проверенном направлении; без предупреждений.","spear"},
  warehouse={"Умный склад","Сканирование, разгрузка и список","Обход — запомнить сундуки, Разгрузить — разложить вещи, Сортировать — навести порядок.","treasurechest"},
  mobhp={"HP существ","Здоровье над существами","Только настоящие HP. На чужом сервере нужны данные хоста.","healingsalve",false},
  boss={"HP босса","Отдельная шкала с точным здоровьем","Хост/администратор или подписка на HP хоста.","deerclops_eyeball",false},
  damage={"Числа урона","Показ фактических попаданий","Требуются права хоста или администратора.","spear",true},
  heal={"Автолечение","Еда при снижении здоровья","Работает после закрытия меню. Порог в настройках.","perogies"},
  speed={"Оружие и скорость","Смена оружия и трости","В бою вернёт оружие из инвентаря; в темноте сохраняет свет, ручная экипировка выше приоритета.","cane"},
  armor={"Запасная броня","Экипирует броню в пустые слоты в бою","Не заменяет рюкзак, свет или экипированную защиту.","footballhat"},
  buff={"Эффекты","Таймеры действующих эффектов","Требуются права хоста или администратора.","jellybeans",true},
  light={"Автосвет","Экипирует свет в темноте","Нужна свободная рука и источник света.","lantern"},
  fuel={"Заправка фонаря","Добавляет топливо при низком заряде","Нужен фонарь и светлячки или лампочки.","lightbulb"},
  localburn={"Остаток света","Таймер экипированного источника","Отображается при наличии подходящего предмета.","minerhat"},
  fire={"Время горения","Таймер ближайших источников огня","Требуются права хоста или администратора.","torch",true},
  day={"Смена суток","Время до следующей фазы","Информация о текущем времени мира.","pocketwatch_recall"},
  gather={"Автосбор","Раздельно растения и вещи","Обе кнопки выключены по умолчанию. Включай нужный тип отдельно; рыба на земле не подбирается этим режимом.","backpack"},
  fishing={"Авторыбалка","Рыбалка без забивания сумки","Удочка и пруд; улов всегда остаётся на земле. Подбор только вручную, даже если сумка полна.","fishingrod"},
  till={"Вспашка","Сетка лунок 3×3, 10 или 2×2","Возьми мотыгу, затем нажми ПУСК на HUD.","farm_hoe"},
  farm={"Автоогород","Большие овощи, семена, уход и сбор","Встань на грядку и нажми нужную кнопку на HUD.","seeds"},
  crop={"План посадки","Сезон, питание, влажность","Краткий гид на текущей грядке.","gardeneerhat"},
  kitchen={"Умная кухня","Единый каталог, прогноз и приготовление","Выбери рецепт и количество. Автосбор выкл.: ждёт ручного открытия следующего казана; вкл.: полный цикл. Каталог и прогноз отдельно.","meatballs"},
  blueprint={"План базы и ферм","26 шаблонов: фермы, базы и блоки","Каталог → Базы или фермы → закрепить → ресурсы → дважды Уложить. Ворота и приманки вручную.","farm_plow_item"},
  cook={"Результат казана","Предварительный результат рецепта","Открой казан и добавь ингредиенты.","cookpot"},
  smartpot={"Подбор рецептов","Подходящие ингредиенты","Открой казан для подсказок.","cookbook"},
  food={"Свойства еды","Здоровье, сытость и рассудок","Точные данные у хоста; у клиента возможна оценка.","meatballs"},
  book={"Рецепты Варли","Панель рецептов","Выбери рецепт на HUD.","portablecookpot_item"},
  beef={"Показатели бифало","Приручение, послушание, сытость","Требуются права хоста или администратора.","beef_bell",true},
  ride={"Таймер езды","Время верхом","Требуются права хоста или администратора.","saddle_basic",true},
  opacity={"Видимость HUD","Прозрачность собственных панелей","Цикл: 35%, 60%, 85%.","gears"},
  panels={"Панели HUD","Скрыть или восстановить панели","Не останавливает автоматизацию и HP.","gears"},
  hpstyle={"Стиль HP","Оформление шкал существ","Сердца (по умолчанию), кристаллы и гравированная шкала. Шкала босса настраивается отдельно.","healingsalve"},
  bossstyle={"Стиль босса","Оформление отдельной полосы босса","Всегда отдельная шкала Epic Healthbar.","healingsalve"},
  hpvisibility={"Показ HP","Все рядом / Игроки и агрессоры","Все: существа на экране. Бой: все игроки и существа, чья реальная цель — игрок. Большая шкала босса отдельно.","healingsalve"},
  hpmode={"Подпись HP","Числа, проценты или только шкала","Применяется к полоскам существ.","healingsalve"},
  healprofile={"Порог лечения","Настроить автоматическое лечение","25→60%, 35→70%, 50→85%.","perogies"},
  mover={"Положение HUD","Открыть редактор кнопок","Сохраняет положение и масштаб.","gears"},
  restore={"Восстановить профиль","Включить сохранённые команды","Только команды, сохранённые в этой версии.","gears"},
  advanced={"Внешние команды","Оригинальный менеджер дополнительных команд","Отдельный инструмент; основные команды работают без него.","gears"},
  hpcheck={"Диагностика HP","Проверить подключение HP","Показывает две строки диагностики только на твоём клиенте.","healingsalve"}
 }
 local shortTitle={statusplus="Статус мира",blueprint="Фермы и база",speed="Оружие / бег",armor="Броня",ground="Предметы",beef="Бифало",restore="Восст. профиль",advanced="Другие команды",hpcheck="Проверка HP",events="События мира",healprofile="Порог лечения"}
 local special={badges=true,layout=true,opacity=true,panels=true,hpstyle=true,bossstyle=true,hpvisibility=true,hpmode=true,healprofile=true,mover=true,restore=true,advanced=true,hpcheck=true}
 local panelOnly={blueprint=true,statusplus=true,minimap=true,zoom=true,buildgrid=true,quickcraft=true,ground=true,events=true,warehouse=true,gather=true,till=true,farm=true,kitchen=true,smartpot=true,book=true,crop=true,cook=true}
 -- Work tools can be enabled/opened without ever starting a world action.
 -- Fishing/heal/speed/light are intentionally not in this set: their toggle
 -- can cause an action when the menu closes and must remain explicit.
 local workTools={warehouse=true,kitchen=true,blueprint=true,farm=true,till=true,quickcraft=true,ground=true,gather=true}
 local function workState(key)
  local k=p._mqkitchen;local w=p._tkWarehouse;local f=p._mq7;local b=p._tkBlueprint
  if key=="kitchen" and k then if k.waiting then return "Жду казан" elseif k.active then return "Готовлю" elseif k.options then return "Книга открыта" end end
  if key=="warehouse" and w then if w.active and w.pauseReason then return "Пауза" elseif w.active then return ({scan="Изучаю",sort="Сортирую",unload="Разгружаю",find="Ищу"})[w.mode] or "Работаю" elseif w.pending then return "Жду ответ" end end
  if key=="blueprint" and b then if b.running then return "Строю "..tostring(b.done or 0).."/"..tostring(#(b.points or {})) elseif b.pending then return "Жду ответ" end end
  if key=="farm" and f then if (f.farmmode or 0)>0 then return ({"Уход","Сбор","Посадка","Посадка","Полив"})[f.farmmode] or "Работаю" elseif f.farmPending then return "Жду ответ" end end
  if key=="till" and f then if f.tilling then return "Вспашка" elseif f.tillPending and GetTime()<=(f.tillPending.deadline or 0) then return "Жду ответ" end end
  if key=="gather" and p._mq6 then local n=p._mq6.gathermode or 0;if n>0 then return ({"Вещи","Растения","Всё"})[n] end end
  if key=="quickcraft" and p._tkQuickCraft and p._tkQuickCraft.pending then return "Жду крафт" end
  if key=="ground" and p._tkGround and (p._tkGround.pending or p._tkGround.queued) then return "Жду подбор" end
 end
 local function valid(w) return w and w.inst and w.inst:IsValid() end
 local function host()
  if TheWorld and TheWorld.ismastersim then return true end
  if TheNet and type(TheNet.GetIsServerAdmin)=="function" then local ok,v=pcall(TheNet.GetIsServerAdmin,TheNet);if ok then return not not v end end
  return nil
 end
 local function installed(key)
  local q=p._mq4 or {};local a=p._mq6 or {};local f=p._mq7 or {};local t=p._mq178r or {}
  local extra={statusplus={"_tkStatusPlus","_mq4statusplus"},minimap={"_tkMinimap","_mq4minimap"},zoom={"_tkZoom","_mq4zoom"},buildgrid={"_tkBuildGrid","_mq4buildgrid"},quickcraft={"_tkQuickCraft","_mq4quickcraft"}}
  if extra[key] then local r=extra[key];return p[r[1]]~=nil and valid(p[r[2]]) end
  if key=="events" then return p._tkEvents and p._tkEvents.task~=nil end
  if key=="ground" then return p._tkGround and p._tkGround.enabled==true and valid(p._mq4ground) end
  if key=="zones" then return p._tkDanger and p._tkDanger[key]==true and p._tkDanger.task~=nil end
  if key=="warehouse" then return p._tkWarehouse and p._tkWarehouse.task~=nil end
  if key=="mobhp" then return q.mobhpTask~=nil end
  if key=="boss" then return valid(q.boss) and q.anim~=nil end
  if key=="damage" then return q.damageanim~=nil end
  if key=="beef" then return valid(q.beef) and q.beefvis~=nil end
  if key=="cook" then return q.cooktask~=nil and valid(q.cook) end
  if key=="food" then return q.foodvalues~=nil and q.handlers and q.handlers.food~=nil end
  if key=="buff" or key=="fire" or key=="ride" then return q[key.."vis"]~=nil and valid(q[key]) end
  if key=="light" or key=="fuel" then return q[key.."task"]~=nil end
  if key=="blueprint" then return p._tkBlueprint and p._tkBlueprint.task~=nil and valid(p._mq4blueprint) end
  if key=="kitchen" then return p._mqkitchen and p._mqkitchen.task~=nil end
  if key=="speed" or key=="fishing" or key=="heal" then return t[key]~=nil and valid(p["_mq4auto_"..key]) end
  if key=="armor" then return a.armortask~=nil end
  if key=="localburn" or key=="day" or key=="gather" then return a[key.."task"]~=nil and valid(p["_mq4local"..key]) end
  if key=="till" or key=="farm" or key=="crop" or key=="smartpot" or key=="book" then return f[key.."task"]~=nil and valid(p["_mq4farm"..key]) end
  return false
 end
 p._tkErrors=p._tkErrors or {}
 local function status(key)
  if special[key] then return "Настройка",C.muted end
  if p._tkErrors[key] then return "Ошибка",C.red end
  if not installed(key) then
   if defs[key][5] and host()~=true and not (p._tkShared and p._tkShared[key]) then return "Нет прав",C.amber end
   return "Выкл.",C.muted
  end
  if p._mqpause and (key=="speed" or key=="fishing" or key=="heal" or key=="armor" or key=="gather" or key=="till" or key=="farm" or key=="light" or key=="fuel" or key=="kitchen" or key=="warehouse" or key=="blueprint") then return "Пауза",C.amber end
  if (key=="speed" or key=="fishing" or key=="heal") and p._mq178r[key] and not p._mq178r[key].active then return "Стоп на HUD",C.amber end
  if key=="mobhp" then local q=p._mq4 or {};if not TheWorld.ismastersim and (not q.mobhpDataAt or GetTime()-q.mobhpDataAt>3.7) and (not q.mobhpLocalAt or GetTime()-q.mobhpLocalAt>1) then return p._tkPopup27 and not p._tk27Ready and "Нет связи" or "Нет данных",C.amber end end
  if key=="boss" then local w=(p._mq4 or {}).boss;if w and (not w.got or GetTime()-(w.last or 0)>7) then return p._tkPopup27 and not p._tk27Ready and "Нет связи" or "Нет данных",C.amber elseif w and not w.id then return "Нет босса",C.muted end end
  if key=="boss" or key=="beef" then local w=(p._mq4 or {})[key];if w and not w.got then return "Жду данные",C.amber end end
  if key=="zoom" and p._tkZoom and p._tkZoom.available==false then return "Нет API",C.amber end
  local working=workState(key);if working then return working,C.teal end
  if panelOnly[key] then return "Готово",C.teal end
  return "Вкл.",C.teal
 end
 local function report(key,err) local msg=tostring(err or "неизвестная ошибка");local prev=p._tkErrors[key];p._tkErrors[key]=msg;if prev~=msg then print("Toolkit / "..key..": "..msg) end end
 rawset(_G,"TK_REPORT",function(key,err) if ThePlayer==p then report(key,err) end end)
 -- Explicit local diagnostic; never emits periodic or public chat.
 rawset(_G,"TK_DIAG",function()
  if ThePlayer~=p then return end
  local keys,active={},0
  for key in pairs(p._tkErrors or {}) do keys[#keys+1]=key end;table.sort(keys)
  for i=1,6 do for _,key in ipairs(sections[i][2]) do if installed(key) then active=active+1 end end end
  local result="Toolkit: включено "..active..", ошибок "..#keys
  if p._tkPhone and p._tkPhone.layoutError then result=result.." • HUD: "..tostring(p._tkPhone.layoutError):sub(1,80) end
  print(result)
  for _,key in ipairs(keys) do print(key..": "..tostring(p._tkErrors[key])) end
  Networking_SystemMessage(result..(#keys>0 and (" • "..keys[1]..": "..tostring(p._tkErrors[keys[1]]):sub(1,90)) or ""))
 end)

 local function activeKeys(previous)
  local out,seen={},{}
  local function add(key)if not seen[key] and installed(key) then seen[key]=true;out[#out+1]=key end end
  -- A running task belongs at the top when the active list is opened. Once
  -- shown, keep its order across timer updates and append new activations.
  -- No swapping a button underneath a finger as ACK/state changes.
  if previous then for _,key in ipairs(previous)do add(key)end end
  for i=1,6 do for _,key in ipairs(sections[i][2])do if workState(key) then add(key)end end end
  for i=1,6 do for _,key in ipairs(sections[i][2])do add(key)end end
  return out
 end
 local function writeSet(name,set)
  local a={};for key,val in pairs(set) do if val then a[#a+1]=key end end;table.sort(a)
  TheSim:SetPersistentString(name,table.concat(a,","),false)
 end
 local function unify(key) if key=="cook" or key=="smartpot" or key=="food" or key=="book" then return "kitchen" end;return key end
 local function readSet(name,cb)
  local migration={["M4-23"]="speed",["M4-25"]="heal",["M4-1"]="boss",["M4-6"]="damage",["M4-7"]="buff",["17"]="mobhp",["M4-3"]="light",["M4-8"]="fuel",["M4-11"]="localburn",["M4-9"]="fire",["M4-12"]="day",["M4-16"]="gather",["M4-24"]="fishing",["M4-17"]="till",["M4-18"]="farm",["M4-19"]="crop",["M4-28"]="kitchen",["M4-2"]="cook",["M4-20"]="smartpot",["M4-5"]="food",["M4-22"]="book",["M4-4"]="beef",["M4-10"]="ride"}
  TheSim:GetPersistentString(name,function(ok,v) local out={};if ok and v then for key in v:gmatch("[^,]+") do key=unify(migration[key] or key);if defs[key] and not special[key] then out[key]=true end end end;cb(out) end)
 end
 -- Profile and favourites belong to the player session, not a transient
 -- screen. A slow mobile storage callback may complete after a close/reopen.
 local prefs=p._tk45MenuPrefs
 if not prefs then prefs={favs={},saved={},favTouched={},savedTouched={}};p._tk45MenuPrefs=prefs end
 prefs.bundle=prefs.bundle or {}
 local function bundleKeys()
  local out={};for i=1,6 do for _,key in ipairs(sections[i][2])do if prefs.bundle[key] then out[#out+1]=key end end end;return out
 end
 local function adopt(kind,set)
  local field=kind=="favs" and "favTouched" or "savedTouched"
  local loaded=kind=="favs" and "favsLoaded" or "savedLoaded"
  local name=kind=="favs" and "mq18_favorites" or "tk_profile_21"
  local dst,touched=prefs[kind],prefs[field]
  for key,val in pairs(set) do if not touched[key] then dst[key]=val end end
  prefs[loaded]=true
  if next(touched) then writeSet(name,dst) end
  local screen=rawget(_G,"TK_NATIVE_SCREEN")
  if valid(screen) and screen.favs==prefs.favs and screen.saved==prefs.saved then
   screen[loaded]=true
   if kind=="favs" and screen.group==7 then screen:UpdateList() else screen:RefreshState() end
  end
 end
 local function loadPreferences()
  if not prefs.bundleRequested then
   prefs.bundleRequested=true
   TheSim:GetPersistentString("tk_work_bundle_1",function(ok,data)
    if ThePlayer~=p then return end
    if not prefs.bundleTouched then
     local set={};for token in (ok and type(data)=="string" and data or ""):gmatch("[^,]+")do
      for i=1,6 do for _,key in ipairs(sections[i][2])do if key==token then set[key]=true end end end
     end
     prefs.bundle=set
    end
    prefs.bundleLoaded=true
    local screen=rawget(_G,"TK_NATIVE_SCREEN");if valid(screen) and screen.saved==prefs.saved then screen:RefreshState() end
   end)
  end
  if not prefs.favRequested then
   prefs.favRequested=true;readSet("mq18_favorites",function(set)adopt("favs",set)end)
  end
  if not prefs.savedRequested then
   prefs.savedRequested=true
   TheSim:GetPersistentString("tk_profile_21",function(ok,data)
    local set={}
    if ok and data then for key in data:gmatch("[^,]+") do key=unify(key);if defs[key] and not special[key] then set[key]=true end end;adopt("saved",set);return end
    TheSim:GetPersistentString("mw_macro",function(yes,old)
     if yes and old then for line in old:gmatch("[^\n]+") do
      if line:find("mq4_pack",1,true) and line:find("--M",1,true) then local key=line:match('assert%(loadstring%(s%)%)%(%)%("([%w_]+)",true%)');if key then key=unify(key) end;if key and defs[key] and not special[key] then set[key]=true end end
     end end
     adopt("saved",set)
    end)
   end)
  end
 end
 -- HP flags may arrive after a guest explicitly switches a saved set off.
 -- This is a local script-session preference; never transmit it to the host.
 local function guestHPChoice(key,on)
  if (key=="mobhp" or key=="boss") and host()~=true then
   p._tkShareSuppress=p._tkShareSuppress or {}
   p._tkShareSuppress[key]=not on or nil
   if not on and p._tkShareAuto then p._tkShareAuto[key]=nil end
  end
 end
 local function run(key,on,skipFocus)
  key=unify(key)
  if not packCurrent() or ThePlayer~=p or not p:IsValid() then return false,"Мир сменился; запусти Toolkit снова" end
  if on and defs[key] and defs[key][5] and host()~=true and not (p._tkShared and p._tkShared[key]) then return false,"Нужны права хоста/администратора" end
  guestHPChoice(key,on)
  if p._tkShared and p._tkShared[key] and host()==true then p._tkShareSuppress=p._tkShareSuppress or {};p._tkShareSuppress[key]=not on or nil;if not on and p._tkShareAuto then p._tkShareAuto[key]=nil end end
  p._tkErrors[key]=nil
  if on and not skipFocus and rawget(_G,"TK_HUD_HIDDEN") and (panelOnly[key] or key=="speed" or key=="heal" or key=="fishing") then local setter=rawget(_G,"TK_SET_HIDDEN");if setter then setter(false,true) end end
  local called,ret,why=pcall(apply,key,on)
  if not called or ret==false then local e=called and why or ret;report(key,e);return false,tostring(e) end
  -- Built-in module setup is synchronous from the staged cache. Explicitly
  -- verify that it created a task / widget instead of trusting macro state.
  if on and not installed(key) then local e="Не создан обработчик команды";report(key,e);return false,e end
  if not on and installed(key) then local e="Команда не остановилась";report(key,e);return false,e end
  if on and not skipFocus then local focus=rawget(_G,"TK_LAYOUT_FOCUS");if focus then pcall(focus,key) end end
  return true
 end
 rawset(_G,"TK_RUN_DIRECT",run)
 rawset(_G,"TK_ENABLE_WORK",function(key)
  if ThePlayer~=p or not workTools[key] then return false end
  if installed(key) then return true end
  local ok,err=run(key,true,true)
  if ok then prefs.saved[key]=true;prefs.savedTouched[key]=true;if prefs.savedLoaded then writeSet("tk_profile_21",prefs.saved) end end
  return ok,err
 end)
 -- Compact in-world crafting-style panel: each item is one toggle, no second view.
 local FIX=rawget(_G,"TK_FIX_BUTTON");local COLOR=rawget(_G,"TK_BUTTON_COLOUR");local MAKE=rawget(_G,"TK_MAKE_BUTTON")
 local FRAME=rawget(_G,"TK_DRAW_FRAME");local HAS=rawget(_G,"TK_HAS_ASSET")
 local function rect(parent,x,y,w,h,col)
  local im=parent:AddChild(Image("images/global.xml","square.tex"));im:SetPosition(x,y,0);im:ScaleToSize(w,h);im:SetTint(unpack(col));im:SetClickable(false);return im
 end
 local function label(parent,x,y,size,str,col,width,font)
  local t=parent:AddChild(Text(font or CHATFONT or UIFONT or NUMBERFONT,size,str or ""));t:SetPosition(x,y,0);t:SetColour(unpack(col or C.ink));t:SetClickable(false)
  if width and t.SetRegionSize then t:SetRegionSize(width,size+12);t:SetHAlign(ANCHOR_MIDDLE) end
  return t
 end
 local function button(parent,x,y,w,h,str,fn,kind,size)
  local b=MAKE and MAKE(parent,w,h,kind or "gold") or parent:AddChild(IB("images/global.xml","square.tex","square.tex","square.tex"))
  if FIX then FIX(b,w,h) else b.scale_on_focus=false;b.move_on_click=false;b.size_x=w;b.size_y=h;b.image:ScaleToSize(w,h) end
  b:SetPosition(x,y,0)
  local dark=kind==nil or kind=="gold";local t=label(b,0,0,size or 21,str,dark and C.dark or C.ink,w-8)
  b:SetOnClick(fn);return b,t
 end
 local function write(t,s,col)
  if t and t._tkValue~=s then t._tkValue=s;t:SetString(s) end
  if t and col and t._tkColor~=col then t._tkColor=col;t:SetColour(unpack(col)) end
 end
 local function setCol(b,c) if COLOR then COLOR(b,unpack(c)) else b.image:SetTint(unpack(c)) end end
 local function styleChoices(key)return key=="hpstyle" and {6,9,10} or {7} end
 local styleNames={[6]="Сердца",[2]="Classic",[7]="Epic",[9]="Кристаллы",[10]="Гравюра"}
 local function styleCurrent(key)
  local v=tonumber(rawget(_G,key=="hpstyle" and "MQ18_HP_STYLE" or "MQ18_BOSS_HP_STYLE"))
  if key=="hpstyle" then if v==2 then v=9 elseif v==5 then v=10 end end
  local choices=styleChoices(key)
  for _,n in ipairs(choices) do if v==n then return v end end
  return choices[1]
 end
 local function stateText(key)
  local state,col=status(key)
  if key=="badges" then state=rawget(_G,"TK42_BADGES")==false and "Выкл." or "Вкл."
  elseif key=="layout" then state=rawget(_G,"TK_PHONE_LAYOUT")=="free" and "Своя" or "Безопасно"
  elseif key=="opacity" then state=tostring(rawget(_G,"TK_HUD_OPACITY") or 60).."%"
  elseif key=="panels" then state=rawget(_G,"TK_HUD_HIDDEN") and "Скрыты" or "Видны"
  elseif key=="hpstyle" or key=="bossstyle" then state=styleNames[styleCurrent(key)]
  elseif key=="hpvisibility" then state=(tonumber(rawget(_G,"MQ18_HP_VISIBILITY"))==2 and "Бой" or "Все")
  elseif key=="hpmode" then state=({"Числа","Проценты","Шкала"})[tonumber(rawget(_G,"MQ18_HP_MODE")) or 1] or "Числа"
  elseif key=="healprofile" then state=({"25 → 60%","35 → 70%","50 → 85%"})[tonumber(rawget(_G,"MQ18_HEAL_PROFILE")) or 2] or "35 → 70%"
  elseif key=="mover" or key=="advanced" then state="Открыть"
  elseif key=="restore" then state="Применить" end
  return state,col
 end
 local glyphs={"tk:tabcombat","tk:tablight","tk:tabgather","tk:tabfarm","tk:tabfood","tk:tabride","tk:tabfav","tk:tabsetting","tk:tabactive"}
 local filters={"filter_weapon.tex","filter_fire.tex","filter_tool.tex","filter_gardening.tex","filter_cooking.tex","filter_riding.tex","filter_favorites.tex","filter_modded.tex","filter_everything.tex"}
 local filterAtlas=rawget(_G,"CRAFTING_ICONS_ATLAS") or "images/crafting_menu_icons.xml"
 local DRAW=rawget(_G,"TK_DRAW_IMAGE")
 local tabNames={"Бой","Свет","Добыча","Огород","Кухня","Бифало","Избр.","Настр.","Активные"}
 local S=Class(Screen,function(self)
  Screen._ctor(self,"ToolkitNative")
  self.group=10;self.page=1;self.favs=prefs.favs;self.saved=prefs.saved;self.favsLoaded=prefs.favsLoaded;self.savedLoaded=prefs.savedLoaded;self.rows={};self.tabs={}
  rawset(_G,"TK_NATIVE_SCREEN",self)
  local shade=self:AddChild(Image("images/global.xml","square.tex"));shade:SetHAnchor(ANCHOR_MIDDLE);shade:SetVAnchor(ANCHOR_MIDDLE);shade:ScaleToSize(4500,2600);shade:SetTint(.15,.10,.055,.18);shade:SetClickable(false)
  local root=self:AddChild(Widget("ToolkitCompactRoot"));self.root=root;root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_MIDDLE);root:SetScaleMode(SCALEMODE_PROPORTIONAL)
  if FRAME then FRAME(root,940,524) else rect(root,0,0,940,524,C.bg) end
  label(root,-304,220,32,"DST Toolkit",C.ink,270,HEADERFONT or CHATFONT)
  label(root,-141,220,20,"4.7.8",C.amber,70)
  self.summary=label(root,6,220,23,"",C.ink,180)
  local _,pause=button(root,268,220,160,48,"Пауза авто",function() p._mqpause=not p._mqpause;self:RefreshState() end,"gold",21);self.pause=pause
  local closeBtn,closeLabel=button(root,422,220,58,50,"X",function() self:Close() end,"round",27)
  if DRAW and DRAW(closeBtn,"images/global_redux.xml","close.tex",0,0,29,29) then closeLabel:Hide() end
  if DRAW then DRAW(root,"images/global_redux.xml","player_list_banner.tex",0,188,840,12,{1,.88,.66,.82}) end
  local bind=rawget(_G,"MQ4_ICON_BIND");local medal=rawget(_G,"TK44_MEDALLION")
  -- Home: six readable scenario cards. Only three utility links below.
  -- In each category the ribbon disappears, leaving room for the controls.
  local captions={"HP · атаки · броня","Карта · свет · время","Склад · сбор · рыба","Посадка · база","Рецепты · казаны","Езда · приручение"}
  local names={"Бой","Мир и свет","Ресурсы","Огород и база","Кухня","Бифало","Избранное","Настройки","Активные"}
  self.back=button(root,-389,151,134,48,"< Главная",function() self.group=10;self.page=1;self.lastKey=nil;self:UpdateList() end,"gold",21)
  self.categoryTitle=label(root,0,151,30,"",C.ink,510,HEADERFONT or CHATFONT)
  for i,name in ipairs(names) do
   local idx=i;local x,y,w,h
   if i<=6 then x=-300+((i-1)%3)*300;y=124-math.floor((i-1)/3)*112;w,h=270,98
   else x=({-115,115,-345})[i-6];y=-216;w,h=210,48 end
   local b=button(root,x,y,w,h,i>6 and name or "",function() if self.editDraft then return end;self.group=idx;p._tkGroup=idx;self.page=1;self.lastKey=nil;self.activeOrder=nil;self:UpdateList() end,i<=6 and "touch" or "gold",22)
   local t,sub
   if i<=6 then
    if medal then local rim=medal(b,-88,4,74);local ac=rawget(_G,"TK_ICON_ACCENT");if rim and ac then local c=ac(glyphs[i]);rim:SetTint(.35+.65*c[1],.32+.68*c[2],.28+.72*c[3],1) end end
    if bind then bind(b,glyphs[i],-88,4,56) elseif DRAW then DRAW(b,filterAtlas,filters[i],-88,4,52,52) end
    t=label(b,36,18,24,name,C.ink,162)
    if DRAW then DRAW(b,"images/global_redux.xml","item_divider.tex",36,-2,140,2,{1,.86,.61,.72})end
    sub=label(b,36,-23,18,captions[i],C.muted,162)
   else t=label(b,0,0,22,"",C.ink,196);t:Hide() end
   self.tabs[i]={b=b,t=t,sub=sub}
  end
  self.quick={}
  local quickKeys={{"kitchen","Кухня"},{"warehouse","Склад"},{"farm","Огород"},{"blueprint","Планы"},{"gather","Сбор"},{"till","Вспашка"},{"quickcraft","Крафт"},{"ground","Предметы"}}
  self.quickNames={};for _,v in ipairs(quickKeys)do self.quickNames[v[1]]=v[2] end
  for i=1,4 do
   local idx=i;local bx=-345+(i-1)*230
   local b,t=button(root,bx,-75,208,46,"",function()
    if TheFrontEnd:GetActiveScreen()~=self or self.group~=10 then return end
    if self.editDraft then self.editSlot=idx;self:RefreshState();return end
    local key=self.quick[idx].key;if key then self:OpenFeature(key) end
   end,"gold",22)
   local art=bind and bind(b,nil,-80,0,29)
   if art then t:SetPosition(9,0,0);if t.SetRegionSize then t:SetRegionSize(164,33)end end
   self.quick[i]={b=b,t=t,art=art}
  end
  self.editChoices={}
  for i,v in ipairs(quickKeys)do
   local key=v[1];local x=-345+((i-1)%4)*230;local y=105-math.floor((i-1)/4)*91
   local b,t=button(root,x,y,208,76,v[2],function()
    if TheFrontEnd:GetActiveScreen()~=self or not self.editDraft or not self.editSlot then return end
    local current=self.editDraft[self.editSlot]
    for j,k in ipairs(self.editDraft)do if k==key then self.editDraft[j]=current;break end end
    self.editDraft[self.editSlot]=key;self:RefreshState()
   end,"touch",21)
   if bind then bind(b,"tk:"..key,-70,0,38);t:SetPosition(18,0,0);if t.SetRegionSize then t:SetRegionSize(145,42)end end
   b:Hide();self.editChoices[i]={key=key,b=b}
  end
  self.editButton=button(root,-345,-160,208,46,"Быстрые кнопки",function()self:EditShortcuts()end,"row",20)
  self.saveBundle=button(root,-115,-160,208,46,"Запомнить набор",function()self:Bundle("save")end,"row",20)
  self.onBundle=button(root,115,-160,208,46,"Вкл. набор",function()self:Bundle("on")end,"gold",22)
  self.offBundle=button(root,345,-160,208,46,"Выкл. набор",function()self:Bundle("off")end,"gold",22)
  setCol(self.onBundle,{.83,.91,.66,1});setCol(self.offBundle,{.96,.76,.64,1})
  self.editReset=button(root,-300,-216,245,48,"По умолчанию",function()if self.editDraft then self.editDraft={"kitchen","warehouse","farm","blueprint"};self:RefreshState()end end,"gold",23)
  self.editCancel=button(root,0,-216,245,48,"Отмена",function()self:ExitShortcuts(false)end,"gold",23)
  self.editApply=button(root,300,-216,245,48,"Сохранить",function()self:ExitShortcuts(true)end,"gold",23)
  for _,b in ipairs({self.editReset,self.editCancel,self.editApply})do b:Hide()end
  for i=1,6 do
   local idx=i;local col=(i-1)%3;local row=math.floor((i-1)/3)
   local holder=root:AddChild(Widget("ToolkitSigil"..i));holder:SetPosition(-300+col*300,67-row*112,0)
   local b=button(holder,-18,0,246,106,"",function()local item=self.rows[idx];if item.key then if workTools[item.key] or self.group==9 and panelOnly[item.key] and installed(item.key) then self:OpenFeature(item.key) else self:Activate(item.key) end end end,"touch")
   local rim=medal and medal(b,-79,6,76)
   local title=label(b,32,25,23,"",C.ink,134)
   if title.SetRegionSize then title:SetRegionSize(134,58);if title.SetWordWrap then title:SetWordWrap(true) end end
   local plate=DRAW and DRAW(b,"images/frontend_redux.xml","list_tabs_normal.tex",36,-25,134,30,{.76,.66,.50,.85})
   local st=label(b,36,-25,21,"",C.ink,128)
   local art=bind and bind(b,nil,-79,6,55)
   local tick=b:AddChild(Image("images/global.xml","square.tex"));tick:SetPosition(-50,-29,0);tick:SetClickable(false);tick:ScaleToSize(24,24);tick:SetTint(.46,.35,.22,1)
   local checkText=label(b,-50,-29,21,"",C.ink,26)
   local fav,ft=button(holder,126,3,44,48,"+",function()
    local item=self.rows[idx];local key=item.key;if not key or special[key] then return end
    if self.group==9 then self:Activate(key);return end
    self.favs[key]=not self.favs[key] or nil;prefs.favTouched[key]=true
    if prefs.favsLoaded then writeSet("mq18_favorites",self.favs) end
    if self.group==7 then self:UpdateList() else self:RefreshState() end
   end,"round",20)
   local star=DRAW and DRAW(fav,filterAtlas,"filter_favorites.tex",0,0,25,25)
   if star then ft:Hide() end
   local power,pt=button(holder,126,-27,44,44,"+",function()
    local item=self.rows[idx];if item.key and workTools[item.key] then self:Activate(item.key) end
   end,"round",26);power:Hide()
   self.rows[i]={root=holder,button=b,title=title,st=st,plate=plate,art=art,tick=tick,checkText=checkText,fav=fav,ft=ft,star=star,rim=rim,power=power,pt=pt}
  end
  self.groupTip=label(root,0,-89,23,"",C.ink,855);if self.groupTip.SetRegionSize then self.groupTip:SetRegionSize(855,64);if self.groupTip.SetWordWrap then self.groupTip:SetWordWrap(true) end end;self.groupTip:Hide()
  self.feedback=label(root,0,-155,21,"Нажми на знак для включения / выключения",C.ink,860)
  self.prev=button(root,-398,-216,56,48,"‹",function()self.page=math.max(1,self.page-1);self:UpdateList()end,"round",27)
  self.pageText=label(root,-330,-216,22,"",C.ink,78)
  self.next=button(root,-263,-216,56,48,"›",function()self.page=self.page+1;self:UpdateList()end,"round",27)
  self.sectionText=label(root,5,-216,24,"",C.amber,340)
  self.panelButton=button(root,345,-216,210,48,"Панели HUD",function()
   self:Close();local f=rawget(_G,"TK44_OPEN_PANELS");if f then f() end
  end,"gold",24)
  self:UpdateList()
  local reveal=rawget(_G,"TK_SOFT_REVEAL");if reveal then reveal(root)end
  loadPreferences()
  if self.inst.DoPeriodicTask then self.refreshTask=self.inst:DoPeriodicTask(.4,function() if valid(self) then self:RefreshState() end end) end
 end)
 function S:ShortcutKeys()
  local get=rawget(_G,"TK_GET_QUICK_SLOTS");return self.editDraft or (get and get()) or {"kitchen","warehouse","farm","blueprint"}
 end
 function S:EditShortcuts()
  if TheFrontEnd:GetActiveScreen()~=self or self.group~=10 or self.editDraft then return end
  local keys=self:ShortcutKeys();self.editDraft={keys[1],keys[2],keys[3],keys[4]};self.editSlot=1;self:UpdateList()
 end
 function S:ExitShortcuts(save)
  if not self.editDraft then return end
  if save then local setter=rawget(_G,"TK_SET_QUICK_SLOTS");if not setter or not setter(self.editDraft) then return end end
  self.editDraft=nil;self.editSlot=nil;self.group=10;self:UpdateList()
 end
 function S:Bundle(mode)
  if TheFrontEnd:GetActiveScreen()~=self or ThePlayer~=p or self.group~=10 or self.editDraft then return end
  if mode=="save" then
   local active=activeKeys()
   if #active==0 then self.bundleNotice="Нет включённых команд — набор не изменён"
   else prefs.bundle={};for _,key in ipairs(active)do prefs.bundle[key]=true end
    prefs.bundleTouched=true;prefs.bundleLoaded=true;writeSet("tk_work_bundle_1",prefs.bundle);self.bundleNotice="Запомнено: "..#active.." команд"
   end
  elseif not prefs.bundleLoaded then self.bundleNotice="Набор ещё загружается"
  else
   local keys=bundleKeys();if #keys==0 then self.bundleNotice="Сначала запомни свой набор"
   else
    local on=mode=="on";local success,failed,unchanged=0,0,0
    for _,key in ipairs(keys)do
     if (not not installed(key))==on then guestHPChoice(key,on);unchanged=unchanged+1
     else local ok=run(key,on,true)
      if ok then success=success+1;prefs.saved[key]=on or nil;prefs.savedTouched[key]=true
      else failed=failed+1 end
     end
    end
    if prefs.savedLoaded and success>0 then writeSet("tk_profile_21",prefs.saved) end
    self.bundleNotice=(on and "Включено: " or "Выключено: ")..success.." · уже "..unchanged..(failed>0 and (" · недоступно: "..failed) or "")
   end
  end
  self.bundleUntil=GetTime()+8;self:RefreshState()
 end
 function S:Close() if TheFrontEnd:GetActiveScreen()==self then TheFrontEnd:PopScreen() end end
 function S:OnDestroy()
  if self.refreshTask then self.refreshTask:Cancel();self.refreshTask=nil end
  if rawget(_G,"TK_NATIVE_SCREEN")==self then rawset(_G,"TK_NATIVE_SCREEN",nil) end
  if S._base.OnDestroy then S._base.OnDestroy(self) end
 end
 function S:OnControl(control,down)
  if S._base.OnControl and S._base.OnControl(self,control,down) then return true end
  if not down and control==CONTROL_CANCEL then if self.editDraft then self:ExitShortcuts(false);return true end;if self.group~=10 then self.group=10;self.page=1;self:UpdateList() else self:Close() end;return true end
  return false
 end
 function S:UpdateList()
  self.list={}
  local home=self.group==10
  local editing=home and self.editDraft~=nil
  for _,b in ipairs({self.editButton,self.saveBundle,self.onBundle,self.offBundle})do if home and not editing then b:Show();b:SetClickable(true)else b:Hide();b:SetClickable(false)end end
  for _,b in ipairs({self.editReset,self.editCancel,self.editApply})do if editing then b:Show();b:SetClickable(true)else b:Hide();b:SetClickable(false)end end
  for _,v in ipairs(self.editChoices)do if editing then v.b:Show();v.b:SetClickable(true)else v.b:Hide();v.b:SetClickable(false)end end
  self.feedback:SetPosition(0,home and -115 or -155,0)
  for _,tab in ipairs(self.tabs) do if home and not editing then tab.b:Show();tab.b:SetClickable(true) else tab.b:Hide();tab.b:SetClickable(false) end end
  for _,q in ipairs(self.quick) do if home then q.b:Show();q.b:SetClickable(true)else q.b:Hide();q.b:SetClickable(false)end end
  if home then self.back:Hide();self.categoryTitle:Hide();self.sectionText:Hide();if editing then self.panelButton:Hide() else self.panelButton:Show() end else self.back:Show();self.categoryTitle:Show();write(self.categoryTitle,sections[self.group][1]);self.sectionText:Show();self.panelButton:Hide() end
  if self.group==9 then self.list=activeKeys(self.activeOrder);self.activeOrder=self.list
  elseif self.group==7 then for i=1,6 do for _,key in ipairs(sections[i][2]) do if self.favs[key] then self.list[#self.list+1]=key end end end
  else for _,key in ipairs(sections[self.group][2]) do self.list[#self.list+1]=key end end
  local pages=math.max(1,math.ceil(#self.list/6));self.page=math.max(1,math.min(pages,self.page))
  for i,row in ipairs(self.rows) do
   row.key=self.list[(self.page-1)*6+i]
   if row.key then
    row.root:Show();local d=defs[row.key];write(row.title,shortTitle[row.key] or d[1])
    if row.art and row.artKey~=row.key then row.artKey=row.key;row.colkey=nil;row.art("tk:"..row.key) end
    if special[row.key] then row.fav:Hide() else row.fav:Show() end
    local split=workTools[row.key] and self.group~=9
    row.fav:SetPosition(126,split and 27 or 3,0)
    if split then row.power:Show();row.power:SetClickable(true) else row.power:Hide();row.power:SetClickable(false) end
   else row.root:Hide();row.power:Hide();row.power:SetClickable(false) end
  end
  local remaining=#self.list-(self.page-1)*6
  if remaining<=2 and remaining>0 then
   local tips={};for i=1,remaining do local key=self.list[(self.page-1)*6+i];tips[#tips+1]=defs[key][3] end
   write(self.groupTip,table.concat(tips,"\n\n"),C.muted);self.groupTip:Show()
  else self.groupTip:Hide() end
  if home then write(self.feedback,"Быстрый доступ — четыре кнопки выше. Остальное в разделах.",C.muted)
  elseif #self.list==0 then write(self.feedback,self.group==9 and "Нет включённых команд. Вернись на главную." or "Нажми звезду у команды, чтобы сохранить её",C.muted)
  elseif self.group==9 then write(self.feedback,"Нажми на рабочую панель, чтобы открыть; X — выключить.",C.muted)
  else write(self.feedback,"Карточка открывает инструмент; + / X — вкл. / выкл. отдельно.",C.muted) end
  write(self.pageText,self.page.." / "..pages);write(self.sectionText,sections[self.group][1].."  "..#self.list)
  local function pageTint(b,on) if b._tkNativeTexture then setCol(b,on and {1,1,1,1} or {.55,.49,.39,1}) else setCol(b,on and {.78,.62,.37,1} or {.37,.29,.19,1}) end end
  pageTint(self.prev,self.page>1);pageTint(self.next,self.page<pages)
  if pages==1 then self.prev:Hide();self.next:Hide();self.pageText:Hide() else self.prev:Show();self.next:Show();self.pageText:Show() end
  self:RefreshState()
 end
 local function checkmark(row,mode)
  if row.mark==mode then return end;row.mark=mode
  if mode=="setting" then row.tick:Hide();row.checkText:Hide();return end
  local colours=mode=="on" and {.38,.62,.27,1} or mode=="error" and {.78,.28,.18,1} or {.39,.29,.19,1}
  if HAS and HAS("images/button_icons.xml","circle.tex") then
   local ok=pcall(function()row.tick:SetTexture("images/button_icons.xml","circle.tex");row.tick:ScaleToSize(23,23);row.tick:SetTint(unpack(colours));row.tick:Show()end)
   if not ok then row.tick:Hide()end
  else row.tick:Hide() end
  write(row.checkText,mode=="on" and "+" or mode=="error" and "!" or "-",C.ink);row.checkText:Show()
 end
 function S:RefreshState()
  if self.group==9 then
   local active=activeKeys(self.activeOrder)
   local same=#active==#self.list
   if same then for i,key in ipairs(active) do if self.list[i]~=key then same=false;break end end end
   if not same then self:UpdateList();return end
  end
  local count=0;for i=1,6 do for _,key in ipairs(sections[i][2]) do if installed(key) then count=count+1 end end end
  write(self.summary,p._mqpause and "Авто: пауза" or ("Вкл.: "..count),p._mqpause and C.amber or C.ink);write(self.pause,p._mqpause and "Продолжить" or "Пауза авто")
  local keys=self:ShortcutKeys()
  for i,q in ipairs(self.quick) do
   local key=keys[i]
   if key~=q.key then q.key=key;q.state=nil;if q.art then q.art("tk:"..key) end end
   write(q.t,(self.editDraft and i..". " or "")..(self.quickNames[key] or key))
   local running=workState(key);local on=installed(key)
   local state=self.editDraft and (self.editSlot==i and 4 or 3) or running and 2 or on and 1 or 0
   if q.state~=state then q.state=state;local c
    if q.b._tkNativeTexture then c=state==4 and {.76,1,.52,1} or state==3 and {.80,.74,.62,1} or state==2 and {.84,1,.65,1} or state==1 and {1,.93,.72,1} or {1,1,1,1}
    else c=state==4 and {.50,.72,.29,1} or state==3 and {.67,.55,.39,1} or state==2 and {.58,.72,.36,1} or state==1 and {.83,.69,.43,1} or {.78,.62,.37,1} end
    setCol(q.b,c)
   end
  end
  if self.group==10 and self.editDraft then
   for _,v in ipairs(self.editChoices)do local selected=self.editDraft[self.editSlot]==v.key
    if v.selected~=selected then v.selected=selected;setCol(v.b,selected and {.80,.94,.60,1} or {.78,.66,.48,1})end
   end
   write(self.feedback,"Слот "..self.editSlot.." • выбери инструмент сверху, затем «Сохранить»",C.teal)
   return
  end
  for _,row in ipairs(self.rows) do if row.key then
   local value,col=stateText(row.key);write(row.st,value,col)
   local active=installed(row.key)
   local mode=special[row.key] and "setting" or p._tkErrors[row.key] and "error" or active and "on" or "off"
   checkmark(row,mode)
   local colkey=mode=="on" and "on" or mode=="error" and "error" or "off"
   if row.colkey~=colkey then
    row.colkey=colkey;local c
    if row.button._tkNativeTexture then c=mode=="on" and {.74,.95,.56,1} or mode=="error" and {1,.60,.47,1} or {.88,.78,.62,1}
    else c=mode=="on" and {.24,.34,.15,.98} or mode=="error" and {.43,.19,.12,1} or {.22,.155,.095,.96} end
    local ac=rawget(_G,"TK_ICON_ACCENT");if row.rim then row.rim:SetTint(unpack(mode=="on" and {.79,1,.66,1} or mode=="error" and {1,.6,.46,1} or ac and ac(row.key) or {1,.88,.68,1})) end
    if COLOR and row.button._tkKind=="touch" then COLOR(row.button,c[1],c[2],c[3],mode=="on" and .96 or mode=="error" and .96 or .91) end
    if row.plate then row.plate:SetTint(unpack(mode=="on" and {.76,.96,.61,.96} or mode=="error" and {1,.62,.48,.96} or {.87,.75,.58,.90})) end
   end
   local isfav=not not self.favs[row.key]
   if self.group==9 then
    if row.star then row.star:Hide() end;row.ft:Show();write(row.ft,"X",C.ink);row.isfav=nil
   elseif row.star then
    row.star:Show();row.ft:Hide();if row.isfav~=isfav then row.star:SetTint(isfav and 1 or .52,isfav and .85 or .45,isfav and .37 or .26,1);row.isfav=isfav end
   else row.ft:Show();write(row.ft,isfav and "-" or "+",C.ink) end
   if workTools[row.key] then
    if self.group~=9 then write(row.pt,active and "X" or "+",C.ink);local z=active and 1 or 0;if row.powerState~=z then row.powerState=z;setCol(row.power,active and {.72,.38,.26,1} or {.48,.62,.32,1}) end end
    if not p._tkErrors[row.key] and not workState(row.key) and not p._mqpause then write(row.st,active and "Открыть" or "Открыть (+)",active and C.teal or C.ink) end
   elseif self.group==9 and panelOnly[row.key] and active then write(row.st,"Открыть",C.teal) end
  end end
  if self.group==10 then
   local active=activeKeys();local first=active[1];local state=first and workState(first)
   local bundle=bundleKeys();local enabled=0;for _,key in ipairs(bundle)do if installed(key) then enabled=enabled+1 end end
   local statusline=not prefs.bundleLoaded and "Набор загружается…" or #bundle==0 and "Набор не сохранён" or "Набор: "..enabled.."/"..#bundle.." включено"
   if self.bundleNotice and GetTime()<(self.bundleUntil or 0) then write(self.feedback,self.bundleNotice.." · "..statusline,C.teal)
   elseif p._mqpause then write(self.feedback,"Авто на паузе · "..statusline,C.amber)
   elseif state then write(self.feedback,defs[first][1]..": "..state.." · "..statusline,C.teal)
   else write(self.feedback,statusline.." • Быстрые кнопки настраиваются",C.muted) end
  end
  if self.lastKey and p._tkErrors[self.lastKey] then write(self.feedback,"Ошибка: "..tostring(p._tkErrors[self.lastKey]):sub(1,130),C.red) end
 end
 function S:OpenFeature(key)
  -- Enabling a tool never selects a recipe, transfers an item, plants or
  -- sends a build command. Those actions remain explicit in the actual panel.
  if TheFrontEnd:GetActiveScreen()~=self or ThePlayer~=p or not defs[key] then return end
  if not installed(key) then
   if not workTools[key] then return end
   local ok,err=run(key,true,true)
   if not ok then write(self.feedback,"Ошибка: "..tostring(err):sub(1,130),C.red);self:RefreshState();return end
   self.saved[key]=true;prefs.savedTouched[key]=true;if prefs.savedLoaded then writeSet("tk_profile_21",self.saved) end
  end
  self:Close()
  local modal=rawget(_G,"TK43_NATIVE_MODAL");if modal and modal(p) then return end
  local f=rawget(_G,"TK_OPEN_TOOL_PANEL");if f then local ok,result=pcall(f,key);if not ok then report(key,result) end end
 end
 local function setOption(g,key,value)
  p._tkOptionTouched=p._tkOptionTouched or {};p._tkOptionTouched[key]=true
  rawset(_G,g,value);TheSim:SetPersistentString(key,tostring(value),false)
 end
 function S:Activate(key)
  if not key then return end;self.lastKey=key
  if special[key] then
   if key=="hpcheck" then local f=rawget(_G,"TK_HP_CHECK");if f then f();self:Close() end;return
   elseif key=="badges" then local f=rawget(_G,"TK42_SET_BADGES");if f then f(rawget(_G,"TK42_BADGES")==false) end
   elseif key=="layout" then local f=rawget(_G,"TK_SET_LAYOUT");if f then f(rawget(_G,"TK_PHONE_LAYOUT")=="free" and "smart" or "free",true) end
   elseif key=="opacity" then local n=tonumber(rawget(_G,"TK_HUD_OPACITY")) or 60;local f=rawget(_G,"TK_SET_OPACITY");if f then f(n==35 and 60 or n==60 and 85 or 35,true) end
   elseif key=="panels" then local f=rawget(_G,"TK_SET_HIDDEN");if f then f(not rawget(_G,"TK_HUD_HIDDEN"),true) end
   elseif key=="hpstyle" or key=="bossstyle" then
    local g=key=="hpstyle" and "MQ18_HP_STYLE" or "MQ18_BOSS_HP_STYLE";local choices=styleChoices(key);local old=styleCurrent(key);local nextv=choices[1]
    for i,n in ipairs(choices) do if n==old then nextv=choices[i%#choices+1];break end end
    setOption(g,key=="hpstyle" and "mq18_hp_style" or "mq18_boss_hp_style",nextv)
   elseif key=="hpvisibility" then local v=tonumber(rawget(_G,"MQ18_HP_VISIBILITY"))==2 and 1 or 2;setOption("MQ18_HP_VISIBILITY","mq18_hp_visibility",v)
   elseif key=="hpmode" then local v=(tonumber(rawget(_G,"MQ18_HP_MODE")) or 1)%3+1;setOption("MQ18_HP_MODE","mq18_hp_mode",v)
   elseif key=="healprofile" then local v=(tonumber(rawget(_G,"MQ18_HEAL_PROFILE")) or 2)%3+1;setOption("MQ18_HEAL_PROFILE","mq18_heal_profile",v)
   elseif key=="mover" then self:OpenMover();return
   elseif key=="advanced" then self:Close();local ok,e=pcall(apply,"legacy_menu");if not ok then Networking_SystemMessage(tostring(e)) end;return
   elseif key=="restore" then if not prefs.savedLoaded then write(self.feedback,"Профиль загружается…",C.amber);return end;local okn,errn=0,0;local order={};for feature in pairs(self.saved) do order[#order+1]=feature end;table.sort(order);for _,feature in ipairs(order) do if not installed(feature) then local yes=run(feature,true,true);if yes then okn=okn+1 else errn=errn+1 end end end
    write(self.feedback,"Восстановлено: "..okn.." · ошибок: "..errn,errn>0 and C.amber or C.teal);self:RefreshState();return
   end
   write(self.feedback,"Настройка сохранена",C.teal);self:RefreshState();return
  end
  local on=not installed(key);local ok,err=run(key,on)
  if ok then
   self.saved[key]=on or nil;prefs.savedTouched[key]=true;if prefs.savedLoaded then writeSet("tk_profile_21",self.saved) end
   if self.group==9 then self:UpdateList() end
   write(self.feedback,on and (panelOnly[key] and defs[key][3] or (defs[key][1].." — включено")) or (defs[key][1].." — выключено"),C.teal)
  else write(self.feedback,"Ошибка: "..tostring(err):sub(1,130),C.red) end
  self:RefreshState()
 end
 function S:OpenMover()
  local prepare=rawget(_G,"TK_LAYOUT_EDIT");if prepare then prepare() end
  local f=rawget(_G,"TK_SET_HIDDEN");if rawget(_G,"TK_HUD_HIDDEN") and f then f(false,true) end
  local opener=rawget(_G,"TK_OPEN_MOVER")
  if not opener then write(self.feedback,"Редактор пока недоступен",C.red);return end
  self:Close();opener()
 end
 local ok,screen=pcall(S);if not ok then rawset(_G,"TK_NATIVE_SCREEN",nil);error(screen) end
 TheFrontEnd:PushScreen(screen)
 return screen
end
if k=="legacy_menu" then
 local open=rawget(_G,"TK_OPEN_ADVANCED");if not open then error("Внешний менеджер ещё не готов") end
 open();return
end
if k=="alerts" then return false,"Предупреждения удалены" end
local modkeys={blueprint="tk45_blueprint",statusplus="tk41_statusplus",minimap="tk41_minimap",zoom="tk41_zoom",buildgrid="tk41_buildgrid",quickcraft="tk41_quickcraft",ground="tk40_ground",zones="tk23_danger",warehouse="tk23_warehouse",kitchen="mq18_kitchen",till="mq18_warly",farm="mq18_farm",crop="mq18_farm",smartpot="mq18_warly",book="mq18_warly",localburn="mq18_client",day="mq18_client",gather="mq18_client",armor="mq18_client",speed="mq18_client",fishing="mq18_client",heal="mq18_client"}
local storage=modkeys[k]
if storage then
 local p=assert(ThePlayer,"Войди в мир")
 local cache=rawget(_G,"TK_MODULE_CACHE")
 if cache and cache.player==p and cache.loaders[storage] then
  -- No console call, HTTP request or persistent read when a button is pressed.
  local feature=cache.features[storage]
  if not feature then feature=cache.loaders[storage]();assert(type(feature)=="function","Неверный модуль "..storage);cache.features[storage]=feature end
  if k=="blueprint" or k=="kitchen" or k=="warehouse" or k=="ground" or k=="statusplus" or k=="minimap" or k=="zoom" or k=="buildgrid" or k=="quickcraft" then return feature(on) end
  return feature(k,on)
 end
 error("Модуль недоступен: запусти Toolkit 4.7.8 снова")
end
local p=assert(ThePlayer,'Enter your world first')
local h=ChatHistory
local Q=p._mq4 or {}
p._mq4=Q
local function note(s)
 if s:match(' enabled$') or s:match(' off$') then return end
 Networking_SystemMessage('Toolkit: '..s)
end
local function cancel(t,key) if t[key] then t[key]:Cancel();t[key]=nil end end
local function kill(w) if w then w:Kill() end end
local function text(w,size,s,font) local t=w:AddChild(require('widgets/text')(font or CHATFONT or UIFONT or NUMBERFONT,size,s));t:SetClickable(false);return t end
local function panel(name,anchor,y)
local w=p.HUD:AddChild(require('widgets/widget')(name));w:SetHAnchor(ANCHOR_MIDDLE);w:SetVAnchor(anchor);w:SetPosition(0,y,0);w:SetClickable(false);w:Hide();return w
end
-- Anchor belongs to a stationary parent; the actual panel has ordinary local
-- position and scale, exactly as the mover expects.
local function movablePanel(key,name,y)
local root=p.HUD:AddChild(require('widgets/widget')(name..'Anchor'))
root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0);root:SetClickable(false)
local w=root:AddChild(require('widgets/widget')(name))
w:SetPosition(0,y,0);w:SetClickable(false);w:Hide()
Q[key..'root']=root
local mark=rawget(_G,'TK_HUD_MARK');if mark then mark(w) end;local anchorfn=rawget(_G,'TK_HUD_ANCHOR');if anchorfn then anchorfn(root) end
return w
end
local function icon(w,prefab,x,y,size,slot)
local I=require('widgets/image')
if slot then
local ok,b=pcall(function() return w:AddChild(I('images/hud.xml','equip_slot.tex')) end)
if ok and b then b:SetPosition(x,y,0);b:ScaleToSize(size+12,size+12);b:SetClickable(false);local tint=rawget(_G,'TK_HUD_TINT');if tint then tint(w,b,1,1,1,.65,'panel') end end
end
local bind=rawget(_G,"MQ4_ICON_BIND")
if bind then return bind(w,prefab,x,y,size) end
local t=text(w,15,'');t:SetPosition(x,y,0)
local function set(n) t:SetString(n and n:sub(1,4):upper() or '') end
set(prefab)
return set
end
local function editing() return rawget(_G,'MW_BP_SCREEN')~=nil end
local function actionready()
 local lock=rawget(_G,"TK_ACTION_LOCKED");if lock and lock(p,"light") then return nil end
 local external=rawget(_G,"TK_EXTERNAL_CONTAINER_OPEN");if external and external(p) then return nil end
 if p._mqpause or p:HasTag('playerghost') or editing() or TheFrontEnd:GetActiveScreen()~=p.HUD or (p._mq7 and (p._mq7.farmoptions or p._mq7.tilling or (p._mq7.farmmode or 0)>0)) or (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) or (p._tkWarehouse and (p._tkWarehouse.active or p._tkWarehouse.pending)) then return nil end
 local inv=p.replica.inventory;local pc=p.components.playercontroller
 if not inv or not pc or not pc:IsEnabled() or pc:IsBusy() or pc:IsDoingOrWorking() or pc.placer or pc.deployplacer or inv:GetActiveItem() or inv:IsHeavyLifting() or p:GetBufferedAction() or pc.directwalking or pc.dragwalking or p:HasTag('moving') or p:HasTag('attack') then return nil end
 if inv.classified and inv.classified.IsBusy and inv.classified:IsBusy() then return nil end
 if p.replica.rider and p.replica.rider:IsRiding() then return nil end
 if p._mq6 and p._mq6.gatherpending and GetTime()<(p._mq6.gatherpending.deadline or math.huge) then return nil end
 local manual=rawget(_G,'TK_MANUAL_BUSY');if manual and manual(p) then return nil end
 local a=p._mq178r
 if a and a.fishing and a.fishing.active then return nil end
 if a then for _,q in pairs(a) do if type(q)=='table' and (q.wait or q.equipwait) then return nil end end end
 return pc,inv
end
local function netid(e)
 if not e then return nil end
 if TheWorld.ismastersim then return e.GUID end
 if not e.Network then return nil end
 local ok,id=pcall(function() return e.Network:GetNetworkID() end);id=ok and tonumber(id) or nil
 return id and id>0 and id or nil
end
local function finite(n) return type(n)=='number' and n==n and n<math.huge and n>-math.huge end
local function healthpair(a,b)
 if finite(a) and finite(b) and a>=0 and b>0 then return a,b end
end
local HP_BOSSES={}
for n in ("deerclops deerclops_mutated bearger bearger_mutated moose dragonfly klaus beequeen toadstool toadstool_dark antlion stalker_atrium stalker alterguardian_phase1 alterguardian_phase2 alterguardian_phase3 eyeofterror twinofterror1 twinofterror2 nightmarewerepig stalker_forest crabking malbatross warg warg_mutated spat leif leif_sparse spiderqueen lordfruitfly daywalker daywalker2 shadowthrall_hands shadowthrall_horns shadowthrall_wings shadowthrall_mouth shadowthrall_parasite mutateddeerclops mutated_deerclops mutatedbearger mutated_bearger mutatedwarg mutated_warg minotaur ancientguardian shadow_knight shadow_rook shadow_bishop sharkboi alterguardian_phase1_lunarrift alterguardian_phase4_lunarrift bat_boss bat_boss_shadow rocky_boss rocky_boss_shadow charlie_boss shrouden vault_pillar_guard wagboss_robot worm_boss worm_boss_shadow worm_boss_head worm_boss_shadow_head"):gmatch("%S+") do HP_BOSSES[n]=true end
local function healthBoss(e)
 return e and (HP_BOSSES[e.prefab] or e:HasTag("epic") or e:HasTag("boss") or e:HasTag("deerclops") or e:HasTag("bearger") or e:HasTag("minotaur") or e:HasTag("spiderqueen"))
end
local function healthEntity(e)
 -- Camera culling is not entity death: do not invalidate real HP on a turn.
 return e and e~=p and e:IsValid() and not e:HasTag("INLIMBO") and not e:HasTag("FX") and not e:HasTag("playerghost") and not e:HasTag("isdead") and not e:HasTag("wall") and not e:HasTag("structure")
end
local function readActualHP(e,checked)
 if not checked and not healthEntity(e) then return end
 local h=e.components and e.components.health
 if h then
  if type(h.IsDead)=="function" then local ok,dead=pcall(h.IsDead,h);if ok and dead then return 0,1 end end
  local a,b=healthpair(h.currenthealth,h.maxhealth)
  if a then return a,b end
 end
 local r=e.replica and e.replica.health;local c=r and r.classified
 if c and c.currenthealth and c.maxhealth then
  local ok,a,b=pcall(function() return c.currenthealth:value(),c.maxhealth:value() end)
  if ok then return healthpair(a,b) end
 end
end
local function entities(radius)
 local x,y,z=p.Transform:GetWorldPosition()
 return TheSim:FindEntities(x,y,z,radius,nil,{"INLIMBO","FX","playerghost","isdead","wall","structure"}) or {}
end
local function bossTarget(e)
 local c=e and e.components and e.components.combat
 if c then return c.target end
 local r=e and e.replica and e.replica.combat
 if r and type(r.GetTarget)=='function' then local ok,v=pcall(r.GetTarget,r);if ok then return v end end
end
local function localBoss()
 local own=bossTarget(p)
 if type(p.GetBufferedAction)=='function' and ACTIONS and ACTIONS.ATTACK then
  local ok,act=pcall(p.GetBufferedAction,p)
  if ok and act and act.action==ACTIONS.ATTACK and act.target then own=act.target end
 end
 local previous=Q.boss and Q.boss.id;local previousRemote=Q.boss and Q.boss.source=='remote'
 local best,prev
 for _,e in ipairs(entities(30)) do
  if healthEntity(e) and healthBoss(e) then
   local a,b=readActualHP(e,true)
   if a==nil and not TheWorld.ismastersim and Q.mobhpReadActual then a,b=Q.mobhpReadActual(e) end
   if a and a>0 then
    local d=p:GetDistanceSqToInst(e);local t=bossTarget(e)
    local rank=own==e and 3 or t==p and 2 or t and type(t.HasTag)=='function' and t:HasTag('player') and 1 or 0
    local v={e=e,a=a,b=b,d=d,rank=rank}
    local eid;if previousRemote then eid=netid(e) else eid=e.GUID end;if eid and previous==tostring(eid) then prev=v end
    if not best or rank>best.rank or rank==best.rank and (d<best.d or d==best.d and (e.GUID or 0)<(best.e.GUID or 0)) then best=v end
   end
  end
 end
 -- 2.5 world units of hysteresis only at equal priority, never over the
 -- player's explicitly selected enemy or a real change of hostility.
 if prev and best and best.rank==prev.rank and best~=prev and math.sqrt(math.max(0,prev.d))<=math.sqrt(math.max(0,best.d))+2.5 then return prev end
 return best
end
local function hpnum(v)
 if v>0 and v<.05 then return '<0.1' end
 if math.abs(v-math.floor(v+.5))<.005 then return tostring(math.floor(v+.5)) end
 return string.format('%.1f',v)
end
local function visible(w,hasdata)
w._mq4present=not not hasdata
local want=not not (hasdata or editing());if w._tkShown~=want or (type(w.shown)=='boolean' and w.shown~=want) then w._tkShown=want;if want then w:Show() else w:Hide() end end
end
local function register(w,key)
p[key]=w;w.MW_bs=1;local mark=rawget(_G,'TK_HUD_MARK');if mark then mark(w) else w:SetScale(1) end
local function valid() return p[key]==w and w.inst and w.inst:IsValid() end
TheSim:GetPersistentString('mw_bp_pos',function(ok,s)
if not valid() or not ok or not s then return end
for line in s:gmatch('[^\n]+') do
local k,x,y=line:match('^([^=]+)=([%-%d%.]+),([%-%d%.]+)$')
if k==key and tonumber(x) and tonumber(y) then w:SetPosition(tonumber(x),tonumber(y),0);break end
end
end)
TheSim:GetPersistentString('mw_bp_mult',function(ok,s)
if not valid() or not ok or not s then return end
for line in s:gmatch('[^\n]+') do
local k,v=line:match('^([^=]+)=([%d%.]+)$')
if k==key and tonumber(v) then local m=math.max(.25,math.min(4,tonumber(v)));w.MW_mult=m;w:SetScale(m,m,m);break end
end
end)
end
local function tick(key,interval,fn)
local task;local world,hud=TheWorld,p.HUD
task=p:DoPeriodicTask(interval,function()
 if Q[key]~=task then return end
 if ThePlayer~=p or not p:IsValid() or TheWorld~=world or p.HUD~=hud then cancel(Q,key);return end
 local ok,e=pcall(fn)
 if not ok then
  cancel(Q,key)
  if key=='mobhpTask' and Q.mobhpRoot then if Q.mobhpRoot.StopUpdating then Q.mobhpRoot:StopUpdating() end;kill(Q.mobhpRoot);Q.mobhpRoot=nil;Q.mobhpBars=nil;Q.handlers.mobhp=nil end
  local w=Q[k];if w and w.inst and w.inst:IsValid() then if w.StopUpdating then w:StopUpdating() end;w:Hide() end
  local report=rawget(_G,'TK_REPORT');if report then report(k,e) else note(key..': '..tostring(e)) end
 end
end,0)
Q[key]=task
end
local function route(m)
 if not packCurrent() then return false end
 if type(m)~='string' then return false end
 local id=m:sub(1,4)
 if id=='M5X:' then
  local q=ThePlayer and ThePlayer._mq4;local key,payload=m:sub(5):match('^([^:]+):(.*)$')
  local fn=q and q.handlers and q.handlers[key]
  if fn then local ok,e=pcall(fn,payload);if ok and payload:sub(1,6)~='error:' and p._tkErrors then p._tkErrors[key]=nil end;if not ok then local report=rawget(_G,'TK_REPORT');if report then report(key,e) else note(tostring(e)) end end end
  return true
 end
 if id=='M4B:' or id=='M4F:' then
  local q=ThePlayer and ThePlayer._mq4;local key=id=='M4B:' and 'boss' or 'beef';local w=q and q[key]
  if w and w.recv then local ok,e=pcall(w.recv,w,m:sub(5));if not ok then w:Hide();local report=rawget(_G,'TK_REPORT');if report then report(key,e) else note(tostring(e)) end end end;return true
 end
 return false
end
rawset(_G,'TK_LOCAL_DATA',route)
local function admin()
 if TheWorld and TheWorld.ismastersim then return true end
 if TheNet and type(TheNet.GetIsServerAdmin)=='function' then local ok,v=pcall(TheNet.GetIsServerAdmin,TheNet);if ok then return not not v end end
 return nil
end
local function privateUser()
 local uid=p.userid
 if (type(uid)~='string' or uid=='') and TheNet and type(TheNet.GetUserID)=='function' then local ok,v=pcall(TheNet.GetUserID,TheNet);if ok then uid=v end end
 return type(uid)=='string' and uid~='' and uid or nil
end
local function hook()
 if (TheWorld and TheWorld.ismastersim) or p._tkPopup27 then return end
 assert(CLIENT_MOD_RPC and CLIENT_MOD_RPC.DST_Toolkit_23 and CLIENT_MOD_RPC.DST_Toolkit_23.Data,'Адресный RPC недоступен')
end
local function remote(code)
 if TheWorld and TheWorld.ismastersim then
  assert(loadstring('local p=ThePlayer;local _mq_local=true;local TK_SERVER_DATA=TK_LOCAL_DATA;'..code))()
 else
  if admin()~=true then error('Нужны права хоста/администратора') end
  assert(TheNet and TheNet.SendRemoteExecute,'Серверный вызов недоступен')
  local uid=assert(privateUser(),'Нет ID своего игрока; серверный вызов отключён')
  if p._tkPopup27 then
   local direct=rawget(_G,'TK29_INLINE_REMOTE');if direct then local ok=direct(p,code);if ok then return end end
  end
  local pre='local _tk_uid='..string.format('%q',uid)..';local p;for _,v in ipairs(AllPlayers or {}) do if v.userid==_tk_uid then p=v;break end end;if not p then local v=ConsoleCommandPlayer();if v and v.userid==_tk_uid then p=v end end;if not p or not p:IsValid() then return end;local _mq_local=false;'
  local private=[=[
local function TK_SERVER_DATA(m)
 if type(m)~='string' or #m==0 or #m>8192 or not p or not p:IsValid() or p.userid~=_tk_uid then return false end
 if CLIENT_RPC and CLIENT_RPC.ShowPopup and type(SendRPCToClient)=='function' then
  local svc=rawget(_G,'TK_SHARE_SERVER')
  if svc and svc.native and svc.native[_tk_uid] then local ok,v=pcall(SendRPCToClient,CLIENT_RPC.ShowPopup,_tk_uid,1,'dst_toolkit_hp_popup27',true,'DATA',m);if ok and v~=false then return true end end
 end
 local r=CLIENT_MOD_RPC and CLIENT_MOD_RPC.DST_Toolkit_23 and CLIENT_MOD_RPC.DST_Toolkit_23.Data
 if not r or type(SendModRPCToClient)~='function' then return false end
 local ok,value=pcall(SendModRPCToClient,r,_tk_uid,m);return ok and value~=false
end
]=]
  local source=rawget(_G,"TK_SHARE_SERVER_INIT") or rawget(_G,"TK_SHARE_SERVER_SOURCE") or ""
  local init=p._tkServerReady and '' or ('local h=rawget(_G,"TK_SHARE_SERVER");if not h or h.version~=27 or h.hpRangeRevision~=3 then '..source..' end;')
  local send=assert(rawget(_G,'TK26_SEND_REMOTE'),'Нет серверного канала');local ok,e=send(p,pre..init..private..code);if not ok then error(e or 'Серверный вызов не отправлен') end
 end
end
local function shareFlag(key,on)
 if p._tkApplyingShare or admin()~=true then return end
 if p._tkPopup27 then
  local control=rawget(_G,'TK27_HP_CONTROL');if control then control(key,on);return end
 end
 if TheWorld.ismastersim then local svc=rawget(_G,'TK_SHARE_SERVER');if svc then pcall(svc.setFlag,svc,p,key,on) end
 else pcall(remote,'local h=rawget(_G,"TK_SHARE_SERVER");if h then h:setFlag(p,'..string.format('%q',key)..','..tostring(not not on)..') end') end
end
local function server(key,period,prefix,scan)
 local code='if p.'..key..' then p.'..key..':Cancel();p.'..key..'=nil end;'
 if scan then
  if not (TheWorld and TheWorld.ismastersim) then hook() end
  local body='local function scan() '..scan..' end;'
  if not TheWorld.ismastersim and p._tkPopup27 and admin()==true then
   local direct=rawget(_G,'TK29_INLINE_REMOTE')
   local def='local q=rawget(_G,"TK40Scans") or {};rawset(_G,"TK40Scans",q);q['..string.format('%q',key)..']=function(p) local _mq_local=false;'..scan..' end'
   if direct and direct(p,def,true) then
    body='local q=rawget(_G,"TK40Scans");local f=q and q['..string.format('%q',key)..'];local function scan() if not f then error("Серверный сканер не загружен") end;return f(p) end;'
   end
  end
  local heartbeat=prefix=='M5X:mobhp:' and 1.5 or 5
  code=code..body..'local last,lastsent,task;task=p:DoPeriodicTask('..period..',function() if not p:IsValid() or p.'..key..'~=task then return end;local ok,m=pcall(scan);if not ok then m="error:"..tostring(m);if task then task:Cancel() end;p.'..key..'=nil end;if type(m)=="string" and (m~=last or (not lastsent or GetTime()-lastsent>='..heartbeat..')) then last=m;lastsent=GetTime();TK_SERVER_DATA('..string.format('%q',prefix)..'..m) end end,0);p.'..key..'=task'
 end
 remote(code)
end
local function watchdog(w)
p:DoTaskInTime(6,function() if Q[k]==w and not w.got then local r=rawget(_G,'TK_REPORT');if r then r(k,'Нет ответа сервера') else note(k..': no server data') end end end)
end
local function name(n) return STRINGS.NAMES[n:upper()] or n end
-- Carved vitality palette; native square only. No added atlases, input handlers,
-- network messages or HP data. Static pieces are built once with their pooled bar.
local function vitalPiece(parent,r,g,b,a)
 local im=parent:AddChild(require('widgets/image')('images/global.xml','square.tex'))
 im:SetClickable(false);im:SetTint(r,g,b,a);return im
end
local function vitalRect(im,w,h,x,y)
 im:SetSize(math.max(.1,w),math.max(.1,h));im:SetPosition(x or 0,y or 0,0)
end
local function vitalDiamond(im,size,x,y)
 vitalRect(im,size,size,x,y)
 if type(im.SetRotation)=='function' then im:SetRotation(-45) end
end
local function vitalLight(o,now,r,g,b)
 local f=math.max(0,1-(now-(o.flashAt or -1000))/.36)
 f=math.floor(f*f*20+.5)/20
 local age=math.max(0,math.min(1,(now-(o.birth or now))/.18))
 local a=.80+.20*math.floor(age*12+.5)/12
 local rr,gg,bb=o.heal and .56 or 1,o.heal and .91 or .72,o.heal and .70 or .41
 local mix=.60*f
 if o.lightR~=r or o.lightG~=g or o.lightB~=b or o.lightA~=a or o.lightF~=f or o.lightHeal~=o.heal then
  o.lightR,o.lightG,o.lightB,o.lightA,o.lightF,o.lightHeal=r,g,b,a,f,o.heal
  o.fill:SetTint(r+(rr-r)*mix,g+(gg-g)*mix,b+(bb-b)*mix,a)
  o.shine:SetTint(1,.84,.59,.22+.38*f)
 end
end
local function hpStyle(boss)
 if boss then return 7 end
 local v=tonumber(rawget(_G,boss and 'MQ18_BOSS_HP_STYLE' or 'MQ18_HP_STYLE')) or (boss and 7 or 6)
 if not boss and v==2 then return 9 elseif not boss and v==5 then return 10 end
 return v%1==0 and v>=1 and v<=(boss and 8 or 10) and v or (boss and 7 or 6)
end
local function showParts(parts,on)
 for _,im in ipairs(parts) do if on then im:Show() else im:Hide() end end
end
local function setHeartVisible(o,on)
 if o.hearts and o.heartsShown~=on then
  o.heartsShown=on;for _,h in ipairs(o.hearts) do showParts(h.parts,on) end
 end
end
local function heartsLayout(o,parent,count,gap,size,y)
 if not o.hearts then
  o.hearts={}
  for i=1,count do
   local h={parts={}}
   -- Three proven native square pieces on engines with widget rotation; a
   -- five-strip pixel-heart fallback on stripped ports. No font glyph dependency.
   h.parts[1]=vitalPiece(parent,.19,.24,.13,1)
   h.rotated=type(h.parts[1].SetRotation)=='function'
   for j=2,h.rotated and 3 or 5 do h.parts[j]=vitalPiece(parent,.19,.24,.13,1) end
   o.hearts[i]=h
  end
 end
 for i,h in ipairs(o.hearts) do
  local x=(i-(count+1)/2)*gap;local u=size/10
  if h.rotated then
   vitalDiamond(h.parts[1],6.9*u,x,y-1.3*u)
   vitalRect(h.parts[2],4.6*u,4.6*u,x-2.45*u,y+2.25*u)
   vitalRect(h.parts[3],4.6*u,4.6*u,x+2.45*u,y+2.25*u)
  else
   vitalRect(h.parts[1],3.7*u,2.4*u,x-2.55*u,y+2.7*u)
   vitalRect(h.parts[2],3.7*u,2.4*u,x+2.55*u,y+2.7*u)
   vitalRect(h.parts[3],10*u,3.8*u,x,y+.55*u)
   vitalRect(h.parts[4],6.9*u,2.3*u,x,y-2.2*u)
   vitalRect(h.parts[5],3.3*u,2.1*u,x,y-4.1*u)
  end
 end
 setHeartVisible(o,true)
end
local function heartsPaint(o,v,trail)
 local count=#o.hearts
 for i,h in ipairs(o.hearts) do
  local f=math.floor(math.max(0,math.min(1,v*count-i+1))*8+.5)/8
  local t=math.floor(math.max(0,math.min(1,(trail or v)*count-i+1))*8+.5)/8
  if h.f~=f or h.t~=t then
   h.f,h.t=f,t
   local d=math.max(0,t-f);local r=.15+.17*f+.55*d;local g=.19+.68*f+.20*d;local b=.10+.13*f+.04*d
   for _,im in ipairs(h.parts) do im:SetTint(r,g,b,.98) end
  end
 end
end
-- Original Epic Workshop uses boss appearance/build themes. Our mobile
-- palette is independently tuned for small dark tracks rather than copying art or tables.
local function actualBuild(e)
 if e and e.AnimState and type(e.AnimState.GetBuild)=='function' then
  local ok,v=pcall(e.AnimState.GetBuild,e.AnimState);if ok and type(v)=='string' then return v end
 end
end
local function epicColor(prefab,build)
 local n=(prefab or ''):lower();local a=(build or ''):lower()
 local function is(t) return n:find(t,1,true) or a:find(t,1,true) end
 if is('mutated') then return .52,.77,.71 end
 if is('deerclops') then if is('yule') then return .86,.40,.32 end;return .64,.73,.81
 elseif is('dragonfly') then if is('fire') then return .97,.45,.16 elseif is('yule') then return .90,.73,.30 end;return .43,.65,.36
 elseif is('bearger') then if is('yule') then return .83,.83,.66 end;return .32,.34,.32
 elseif is('moose') then return .57,.55,.44
 elseif is('beequeen') then return .82,.50,.23
 elseif is('klaus') then return .83,.32,.28
 elseif is('malbatross') then return .47,.56,.79
 elseif is('crabking') then return .88,.86,.49
 elseif is('shark') then return .64,.74,.85
 elseif is('toadstool_dark') then return .86,.76,.27
 elseif is('toadstool') then return .58,.39,.69
 elseif is('stalker_atrium') then return .77,.41,.49
 elseif is('stalker_forest') then return .60,.72,.34
 elseif is('stalker') then return .72,.57,.80
 elseif is('alterguardian_phase3') then return .65,.86,.93
 elseif is('alterguardian_phase2') then return .47,.77,.62
 elseif is('alterguardian') or is('lunar') then return .45,.57,.72
 elseif is('twin1') or is('twinofterror1') then return .72,.46,.25
 elseif is('twin2') or is('twinofterror2') then return .31,.51,.66
 elseif is('eyeofterror') then return .74,.30,.27
 elseif is('daywalker2') then return .72,.50,.25
 elseif is('shadow') or is('daywalker') then return .57,.45,.71
 elseif is('spiderqueen') then return .80,.55,.63
 elseif is('leif') or is('treeguard') then return .37,.59,.39
 elseif is('antlion') then return .65,.37,.24
 elseif is('lordfruitfly') then return .91,.72,.39
 elseif is('warg') then return .67,.48,.50 end
 return .74,.70,.65
end
-- Dynamic health palette: measured fraction, not the animated fill position.
local function styleColor(style,prefab,player,critical,goal,build,aggro)
 if style==9 or style==10 then
  local f=math.max(0,math.min(1,tonumber(goal) or 1));f=math.floor(f*40+.5)/40
  local r,g,b
  if style==9 then
   -- Faceted turquoise crystals at full life, amber at half, garnet at low.
   local t=f<.5 and f*2 or (f-.5)*2
   if f<.5 then r=.92+.05*t;g=.20+.48*t;b=.23+.17*t
   else r=.97-.67*t;g=.68+.24*t;b=.40+.45*t end
  else
   -- Engraved rail: actual player/aggro state, with Epic-inspired creature
   -- colours for known bosses. Never infer aggression from a prefab alone.
   if player then r,g,b=.34,.78,.88
   elseif HP_BOSSES[prefab] then r,g,b=epicColor(prefab,build);r=.28+.72*r;g=.20+.80*g;b=.17+.83*b
   elseif aggro then r,g,b=.91,.44,.28
   else r,g,b=.49,.80,.35 end
   local low=math.max(0,1-f/.40);r=r+(1-r)*low;g=g+(.19-g)*low;b=b+(.16-b)*low
  end
  return r,g,b
 end
 if style>=2 and style<=5 then
  local f=math.max(0,math.min(1,tonumber(goal) or 1));f=math.floor(f*40+.5)/40
  local lowR,lowG,lowB=.93,.18,.10
  local midR,midG,midB=.98,.65,.13
  local highR,highG,highB=style==3 and .42 or style==5 and .32 or style==4 and .12 or .20,style==3 and .78 or .90,style==3 and .16 or .10
  local r,g,b
  if f<.5 then local t=f*2;r,g,b=lowR+(midR-lowR)*t,lowG+(midG-lowG)*t,lowB+(midB-lowB)*t
  else local t=(f-.5)*2;r,g,b=midR+(highR-midR)*t,midG+(highG-midG)*t,midB+(highB-midB)*t end
  local dark=style==3 and .80 or 1
  return r*dark,g*dark,b*dark
 end
 if style==7 then return epicColor(prefab,build) end
 if player then return .28,.59,.67 elseif critical then return .92,.26,.14 end
 return .69,.25,.15
end
if k=='events' then
 local cache=rawget(_G,'TK_MODULE_CACHE')
 local feature=cache and cache.player==p and cache.features.tk40_events
 if not feature then
  assert(cache and cache.loaders.tk40_events,'Запусти Toolkit 4.2')
  feature=cache.loaders.tk40_events();assert(type(feature)=='function','Модуль событий недоступен');cache.features.tk40_events=feature
 end
 Q.handlers=Q.handlers or {}
 if not on then
  Q.handlers.events=nil
  if not TheWorld.ismastersim and admin()==true then pcall(server,'_tk40world',2,'M5X:events:') end
  return feature(false)
 end
 feature(true)
 Q.handlers.events=function(m)
  if m:sub(1,6)=='error:' then local report=rawget(_G,'TK_REPORT');if report then report('events',m:sub(7)) end;return end
  if p._tkEvents and p._tkEvents.recv then p._tkEvents.recv(m) end
 end
 if not TheWorld.ismastersim and admin()==true then
  local scan=feature('scanner');local ok,e=pcall(server,'_tk40world',2,'M5X:events:',scan)
  if not ok then local report=rawget(_G,'TK_REPORT');if report then report('events',e) end end
 end
elseif k=='boss' then
cancel(Q,'anim');cancel(Q,'bossLocalTask');cancel(p,'_epanim');if p._bHUD and p._bHUD~=Q.boss then kill(p._bHUD) end;kill(Q.boss);Q.boss=nil;p._bHUD=nil
if not on then if TheWorld.ismastersim then cancel(p,'_bossTask') elseif admin()==true and not p._tkPopup27 and not p._tkApplyingShare then pcall(server,'_bossTask',.5,'M4B:') end;shareFlag('boss',false);note('Boss HP off');return end
local sharedBoss=p._tkShared and p._tkShared.boss and p._tkApplyingShare or (p._tkShared and p._tkShared.boss and admin()~=true)

local w=panel('EpicHP',ANCHOR_TOP,-106);Q.boss=w;p._bHUD=w
local bossWorld,bossHUD=TheWorld,p.HUD
local function bossCurrent()return ThePlayer==p and TheWorld==bossWorld and p.HUD==bossHUD and Q.boss==w and p:IsValid() and packCurrent() end
local hostTask
local function retireBoss()
 if hostTask then hostTask:Cancel();if p._bossTask==hostTask then p._bossTask=nil end end
 if w.StopUpdating then w:StopUpdating() end
 if w.inst and w.inst:IsValid() then w:Kill() end
 if Q.boss==w then cancel(Q,'anim');cancel(Q,'bossLocalTask');Q.boss=nil;if p._bHUD==w then p._bHUD=nil end end
end
-- Epic Healthbar v105 (Tykvesh, Workshop 1185229307): original frame aspect
-- 579:107, meter 490:20, name +28 and numbers -29. Resize as one unit.
w:SetScaleMode(SCALEMODE_PROPORTIONAL);w:SetScale(1);w.vitalWidth=398
local width=w.vitalWidth;local unit=width/490;local fw,fh=579*unit,107*unit
local function placeBoss()
 local sw,sh=TheSim:GetScreenSize();local sc=math.min(sw/1280,sh/720)
 if sc>0 and (w._tkSW~=sw or w._tkSH~=sh) then
  w._tkSW,w._tkSH=sw,sh
  -- Mobile top controls need the central plaque below the status row.
  w:SetPosition(-(sw/sc)*.018,-135,0)
 end
end
placeBoss()
local function piece(r,g,b,a,x,y,ww,hh,parent)
 local im=vitalPiece(parent or w,r,g,b,a);vitalRect(im,ww,hh,x,y);return im
end
local EATLAS='images/hud/epichealthbar.xml'
local function epicImage(parent,t,ww,hh,x,y,col)
 local has=TheSim and TheSim.AtlasContains
 if type(has)~='function' then return end
 local ok,v=pcall(has,TheSim,EATLAS,t);if not ok or not v then return end
 local yes,im=pcall(function()
  local z=parent:AddChild(require('widgets/image')(EATLAS,t));z:SetClickable(false);z:SetSize(ww,hh);z:SetPosition(x,y,0);z:SetTint(unpack(col));return z
 end)
 if yes then return im end
end
local frameRows={
  "18 0 25 1 50 0 42 1 99 0 25 1 16 1 28 1 48 1 45 1 97 1 29 1 11 2 14 1 26 2 3 1 30 2 85 1 117 2 14 1 12 3 118 1 13 4 6 1 21 4 2 1 119 4 2 1 122 4 6 1 16 5 2 1 24 4 93 2 123 5 2 1 25 6 9 1 35 6 71 1 108 6 9 1 7 7 6 1 26 7 6 1 37 7 68 1 110 7 6 1 131 7 6 1 6 8 132 2 3 10 138 1 2 11 9 1 133 11 9 1 0 12 11 1 133 12 11 1 1 13 10 1 133 13 10 1 3 14 8 1 133 14 8 1 4 15 136 1 6 16 132 2 7 18 3 1 11 18 2 1 57 18 29 1 131 18 2 1 134 18 3 1 58 19 27 1 59 20 25 2 59 22 26 1 59 23 27 1 64 24 16 1 66 25 12 1 69 26 7 1",
  "18 0 25 1 50 0 3 1 54 0 3 1 58 0 11 1 73 0 10 1 84 0 2 1 89 0 2 1 99 0 25 1 17 1 9 1 28 1 3 1 32 1 11 1 50 1 42 1 99 1 11 1 111 1 2 1 116 1 8 1 16 2 5 1 22 2 2 1 31 2 13 1 48 2 45 1 97 2 13 1 118 2 8 1 13 3 4 1 18 3 2 1 22 3 1 1 26 3 2 1 31 3 35 1 67 3 9 1 77 3 34 1 113 3 2 1 119 3 1 1 122 3 7 1 17 4 2 1 25 4 3 1 30 4 5 1 40 4 20 1 61 4 3 1 66 4 12 1 79 4 2 1 82 4 20 1 106 4 6 1 114 4 3 1 123 4 1 1 126 4 1 1 26 5 2 1 31 5 3 1 35 5 28 1 64 5 15 1 80 5 2 1 83 5 23 1 108 5 3 1 113 5 3 1 26 6 7 1 36 6 27 1 64 6 16 1 81 6 2 1 84 6 21 1 109 6 7 1 11 7 1 1 28 7 3 1 38 7 24 1 63 7 18 1 82 7 2 1 85 7 19 1 111 7 3 1 8 8 2 1 11 8 2 1 40 8 22 1 63 8 1 1 65 8 4 1 72 8 4 1 82 8 3 1 86 8 7 1 94 8 7 1 131 8 2 1 134 8 2 1 8 9 74 1 83 9 53 1 5 10 1 1 8 10 3 1 133 10 3 1 4 11 7 1 133 11 7 1 2 12 3 1 6 12 5 1 133 12 4 1 139 12 3 1 3 13 8 1 133 13 8 1 5 14 1 1 8 14 3 1 133 14 3 1 138 14 1 1 7 15 4 1 32 15 1 1 42 15 2 1 47 15 2 1 72 15 3 1 97 15 3 1 133 15 4 1 7 16 130 1 8 17 1 1 11 17 2 1 82 17 1 1 131 17 2 1 134 17 2 1 58 18 1 1 60 17 2 2 64 18 1 1 67 18 4 1 72 18 8 1 82 18 3 1 59 19 4 1 64 19 6 1 73 19 6 1 81 19 3 1 60 20 4 1 66 20 1 1 69 20 1 1 74 20 5 1 80 20 3 1 61 21 3 1 73 21 4 1 79 21 3 1 60 22 6 1 73 22 2 1 78 22 6 1 65 23 4 1 76 23 3 1 67 24 11 1 70 25 5 1",
  "25 0 1 1 27 0 1 1 51 0 2 1 59 0 1 1 62 0 4 1 76 0 3 1 89 0 1 1 99 0 7 1 108 0 1 1 112 0 1 1 114 0 3 1 119 0 1 1 21 1 4 1 33 0 10 2 51 1 1 1 57 1 2 1 61 1 4 1 69 1 1 1 78 1 2 1 83 1 1 1 90 1 1 1 99 1 9 1 117 1 5 1 123 1 1 1 17 2 1 1 19 2 2 1 22 2 1 1 33 2 2 1 36 2 4 1 42 2 1 1 56 2 1 1 59 2 3 1 65 2 2 1 80 2 2 1 87 2 1 1 98 2 2 1 101 2 4 1 107 2 1 1 118 2 1 1 121 2 4 1 15 3 2 1 27 3 1 1 33 3 1 1 35 3 1 1 38 3 3 1 43 3 2 1 48 3 2 1 55 3 1 1 58 3 3 1 63 3 1 1 69 3 6 1 78 3 1 1 81 3 2 1 85 3 1 1 92 3 1 1 97 3 2 1 101 3 2 1 105 3 2 1 108 3 1 1 114 3 1 1 122 3 1 1 125 3 2 1 26 4 1 1 41 4 1 1 44 4 5 1 54 4 1 1 57 4 2 1 62 4 2 1 66 4 11 1 82 4 4 1 92 4 6 1 100 4 1 1 32 5 1 1 42 5 1 1 45 5 4 1 53 5 1 1 56 5 2 1 60 5 1 1 65 5 13 1 81 5 1 1 84 5 2 1 87 5 1 1 93 5 4 1 99 5 1 1 105 5 1 1 108 5 1 1 114 5 2 1 27 6 5 1 37 6 2 1 42 6 2 1 52 6 1 1 55 6 2 1 59 6 2 1 64 6 15 1 82 6 1 1 85 6 1 1 90 6 1 1 93 6 2 1 98 6 1 1 103 6 2 1 109 6 6 1 39 7 1 1 41 7 5 1 47 6 1 2 53 7 3 1 58 7 1 1 63 7 17 1 83 7 1 1 85 7 3 1 94 7 1 1 96 7 7 1 8 8 1 1 54 8 2 1 57 8 2 1 86 8 2 1 91 8 1 1 94 8 3 1 132 8 1 1 135 8 1 1 8 9 3 1 13 9 1 1 15 9 10 1 29 9 1 1 31 9 9 1 43 8 4 2 51 8 1 2 53 9 2 1 63 9 9 1 80 9 1 1 87 9 1 1 95 9 3 1 100 9 23 1 124 9 1 1 126 9 6 1 134 9 2 1 133 10 2 1 4 11 3 1 137 11 2 1 3 12 2 1 140 12 1 1 4 13 3 1 9 10 1 4 139 13 1 1 134 11 1 4 8 14 2 2 134 15 2 1 11 16 14 1 60 16 2 1 68 16 1 1 83 16 1 1 92 16 9 1 105 16 6 1 128 16 4 1 79 22 1 1 69 24 2 1 73 24 3 1",
}
local framePalette={{.105,.075,.052,1},{.48,.36,.21,1},{.65,.49,.30,1}}
local smoothRows={
  "14 0 20 1 40 0 34 1 80 0 19 1 12 1 24 1 39 1 36 1 78 1 24 1 10 2 9 1 21 2 2 1 24 2 66 1 91 2 2 1 95 2 10 1 11 3 4 1 17 3 1 1 96 3 1 1 99 3 4 1 13 4 1 1 20 3 74 2 100 4 1 1 7 5 1 1 9 5 1 1 21 5 5 1 29 5 56 1 88 5 5 1 106 5 1 1 108 5 1 1 5 6 6 1 22 6 3 1 30 6 54 1 89 6 4 1 103 6 8 1 5 7 106 1 3 8 6 1 107 8 6 1 1 9 8 2 107 9 8 2 3 11 6 1 107 11 6 1 5 12 106 1 5 13 28 1 39 13 56 1 96 13 15 1 6 14 2 1 46 14 23 1 108 14 2 1 47 15 21 1 48 16 19 1 48 17 20 1 48 18 21 1 53 19 10 1 56 20 5 1",
  "14 0 20 1 41 0 2 1 44 0 26 1 72 0 2 1 80 0 19 1 13 1 7 1 26 1 9 1 40 1 34 1 79 1 9 1 94 1 7 1 11 2 5 1 21 2 2 1 25 2 12 1 38 2 16 1 55 2 17 1 73 2 3 1 78 2 11 1 91 2 2 1 98 2 5 1 14 3 1 1 21 3 1 1 24 3 4 1 32 3 20 1 53 3 10 1 64 3 18 1 85 3 5 1 92 3 2 1 99 3 1 1 21 4 6 1 29 4 21 1 52 4 12 1 65 4 20 1 87 4 7 1 22 5 4 1 30 5 16 1 47 5 3 1 66 5 18 1 88 5 5 1 6 6 2 1 9 6 1 1 32 6 18 1 51 5 14 2 66 6 2 1 69 6 13 1 106 6 1 1 108 6 2 1 6 7 43 1 50 7 16 1 67 7 2 1 70 7 5 1 76 7 34 1 4 8 2 1 7 8 2 1 107 8 2 1 111 8 1 1 2 9 7 1 107 9 7 1 2 10 6 1 107 10 6 1 4 11 1 1 6 11 2 1 107 11 3 1 6 12 17 1 24 12 86 1 6 13 1 1 9 13 2 1 48 13 2 1 66 13 1 1 105 13 2 1 108 13 2 1 49 14 1 1 63 14 1 1 48 15 3 1 62 15 1 1 65 15 2 1 49 16 3 1 60 16 2 1 64 16 2 1 49 17 4 1 63 17 4 1 53 18 3 1 60 18 3 1 55 19 6 1",
}
local frameVectors={
  "135 2 168 1 168 1 180 14 180 14 199 16 199 16 187 38 187 38 151 28 151 28 170 23 170 23 152 14 152 14 112 28 112 28 106 14 106 14 125 24 125 24 135 2 247 20 245 28 245 28 237 24 249 11 215 38 215 38 222 19 222 19 249 2 339 15 337 7 337 7 349 7 349 7 350 34 399 2 433 2 433 2 442 23 442 23 455 22 455 22 460 12 460 12 464 24 464 24 444 28 444 28 432 14 432 14 417 14 417 14 400 23 400 23 421 22 421 22 418 28 418 28 382 37 382 37 370 14 370 14 385 15 385 15 399 2 470 2 508 15 508 15 478 12 478 12 470 2 83 3 100 4 100 4 93 10 93 10 62 15 62 15 83 3 221 6 229 12 229 12 205 37 205 37 221 6 36 34 44 37 44 37 38 65 38 65 30 61 30 61 36 34 541 34 545 47 545 47 558 45 558 45 547 52 547 52 564 51 564 51 547 53 547 53 548 63 548 63 536 64 536 64 541 34",
  "76 1 125 3 125 3 71 18 71 18 54 12 54 12 76 1 130 1 169 1 169 1 187 13 187 13 206 1 362 0 382 13 382 13 400 1 400 1 437 1 437 1 447 22 447 22 459 11 459 11 468 18 468 18 466 25 466 25 447 29 447 29 415 15 415 15 407 20 407 20 426 21 426 21 409 34 409 34 544 31 544 31 546 45 546 45 557 42 557 42 569 50 569 50 547 55 547 55 550 65 550 65 543 71 543 71 337 67 337 67 330 86 330 86 336 92 243 92 246 86 246 86 234 72 234 72 242 76 242 76 239 67 239 67 32 70 32 70 31 55 31 55 9 50 9 50 21 42 21 42 32 45 32 45 34 30 34 30 162 33 162 33 143 22 143 22 158 19 158 19 154 15 154 15 122 29 122 29 104 25 104 25 110 11 110 11 113 21 113 21 123 22 123 22 130 1 446 1 494 1 494 1 516 12 516 12 498 18 498 18 446 1 324 40 45 40 45 40 43 59 43 59 533 63 533 63 532 40 532 40 335 39",
  "235 0 331 0 353 0 368 1 368 1 383 9 383 9 400 1 400 1 494 1 494 1 511 7 511 7 523 7 523 7 515 20 515 20 504 19 504 19 502 25 502 25 486 13 486 13 482 20 482 20 473 12 473 12 470 24 470 24 462 31 462 31 522 31 522 31 542 26 542 26 553 33 553 33 552 39 552 39 558 38 558 38 578 49 430 23 420 32 420 32 445 32 445 32 430 23 137 23 124 31 124 31 149 32 149 32 137 23 49 42 45 45 45 45 48 60 48 60 533 57 533 57 531 42 531 42 49 42 0 49 20 38 20 38 26 39 26 39 25 33 25 33 36 26 36 26 57 32 57 32 107 32 107 32 98 24 98 24 96 12 96 12 86 20 86 20 83 13 83 13 67 24 67 24 65 19 65 19 54 20 54 20 45 7 45 7 58 7 58 7 73 1 73 1 169 1 169 1 185 9 185 9 200 1 200 1 216 0 578 51 555 61 555 61 555 66 555 66 543 76 543 76 523 70 523 70 477 69 477 69 348 71 348 71 335 84 335 84 343 95 343 95 322 96 322 96 292 106 288 106 258 96 258 96 235 95 235 95 239 84 239 84 224 70 224 70 61 70 61 70 47 74 47 74 39 72 39 72 35 76 35 76 23 62 23 62 0 51",
}
local vectorPalette={{.70,.52,.30,1,1.2},{.23,.16,.095,1,1.45},{.09,.065,.044,1,2.6}}
local function frameArt()
 local root=w:AddChild(require('widgets/widget')('EpicFrame'));root:SetClickable(false)
 local native=epicImage(root,'frame.tex',fw,fh,0,-2*unit,{.518,.40,.243,1})
 if native then w.epicNative=true;w.epicFrame=native
 else
  -- Static original-shape tracing: no pixel-by-pixel updates, no foreign asset
  -- registration and no dependence on unavailable mod files on the mobile port.
  -- Probe one actual native quad and reuse it for the first rectangle.
  local probe=vitalPiece(root,.105,.075,.052,1)
  local rotating=type(probe.SetRotation)=='function'
  local rows=rotating and smoothRows or frameRows
  local cols,lines=rotating and 116 or 144,rotating and 21 or 27
  local dx,dy=fw/cols,fh/lines
  local first=true
  for layer,row in ipairs(rows) do
   local c=framePalette[layer];local vals={}
   for n in row:gmatch('%d+') do vals[#vals+1]=tonumber(n) end
   for i=1,#vals,4 do
    local x,y,ww,hh=vals[i],vals[i+1],vals[i+2],vals[i+3]
    local px,py=(x+ww*.5-cols*.5)*dx,(lines*.5-y-hh*.5)*dy-2*unit
    if first then probe:SetTint(c[1],c[2],c[3],c[4]);vitalRect(probe,ww*dx+.15,hh*dy+.15,px,py);first=false
    else piece(c[1],c[2],c[3],c[4],px,py,ww*dx+.15,hh*dy+.15,root) end
   end
  end
  if rotating then
   w.epicVector=true
   local function stroke(x,y,x2,y2,c)
    local xx,yy=(x2-x)*unit,(y2-y)*unit
    local len=math.sqrt(xx*xx+yy*yy)
    if len>.1 then
     local angle=math.atan2 and math.atan2(yy,xx) or (xx==0 and (yy>=0 and math.pi*.5 or -math.pi*.5) or math.atan(yy/xx)+(xx<0 and math.pi or 0))
     local z=piece(c[1],c[2],c[3],c[4],((x+x2)*.5-289.5)*unit,(53.5-(y+y2)*.5)*unit-2*unit,len+.7,c[5],root)
     z:SetRotation(angle*180/math.pi)
    end
   end
   for layer,row in ipairs(frameVectors) do
    local c=vectorPalette[layer];local vals={}
    for n in row:gmatch('%d+') do vals[#vals+1]=tonumber(n) end
    for i=1,#vals,4 do stroke(vals[i],vals[i+1],vals[i+2],vals[i+3],c) end
   end
   -- The source medallion is circular, not a set of polygonal pixel stairs.
   -- Smooth analytic paths share exact endpoints and avoid tiny detail sprites.
   local function arc(radius,a,b,n,c)
    local px,py
    for i=0,n do
     local t=(a+(b-a)*i/n)*math.pi/180
     local x,y=289.5+radius*math.cos(t),50+radius*math.sin(t)
     if px then stroke(px,py,x,y,c) end;px,py=x,y
    end
   end
   arc(44,194,346,15,{.13,.09,.055,1,2.2})
   arc(44,24,156,13,{.13,.09,.055,1,2.2})
   arc(50,22,158,13,{.66,.48,.27,1,1.3})
   -- Clean uninterrupted bevels over the traced texture: the actual meter
   -- stays below, no blurry staircase across the health threshold.
   for _,side in ipairs({-1,1}) do
    local yy=side*(10*unit+1.6)
    piece(.12,.085,.055,1,0,yy,width+7,2.8,root)
    piece(.63,.47,.29,1,0,yy+side*.65,width+6,1.05,root)
   end
  end
  w.epicNative=false
 end
 w.epicFrameRoot=root
end
-- Cold/dark empty track and luminous theme-colored meter. Original asset uses
-- a black/red background and a translucent foreground texture.
w.railY,w.railH=0,20*unit
w.track=piece(.18,.11,.12,1,0,0,width+2,w.railH+1)
w.tail=piece(1,.54,.19,.83,0,0,1,w.railH)
w.fill=piece(.75,.14,.14,1,0,0,1,w.railH)
w.shine=piece(1,.84,.59,.22,0,w.railH*.36,1,2)
w.gloss=piece(.025,.018,.018,.36,0,-w.railH*.32,1,w.railH*.28)
w.glint=piece(1,.92,.72,.0,0,0,1,w.railH);w.glint:Hide()
local function tryEpicMeter(self)
 -- Bank/build are the actual Epic native meter. Only use if the original
 -- mod atlas is registered and the native UIAnim supports safe clipping.
 local widget
 local ok=pcall(function()
  widget=self:AddChild(require('widgets/uianim')())
  assert(type(widget.SetScissor)=='function' and type(widget.GetAnimState)=='function')
  widget:SetClickable(false);widget:SetScale(unit)
  local a=widget:GetAnimState();a:SetBank('quagmire_hangry_bar');a:SetBuild('quagmire_hangry_bar');a:SetSaturation(0);a:PlayAnimation('bar',true)
  assert(type(a.IsCurrentAnimation)=='function' and a:IsCurrentAnimation('bar'))
  if a.AnimateWhilePaused then a:AnimateWhilePaused(false) end
  widget:SetScissor(-245,-10,490,20);self.meterAnim,self.meterAnimState=widget,a
 end)
 if not ok and widget then pcall(widget.Kill,widget) end
end
local function bossRgb(hex)
 local n=tonumber(hex,16);return math.floor(n/65536)%256/255,math.floor(n/256)%256/255,n%256/255
end
-- Palette names and fixed phase markers follow the downloaded v105 data.
local themes={deerclops='8C9EB0',deerclops_yule='DE4D39',deerclops_mutated='7CBDB5',bearger='000000',bearger_yule='D9DEB0',bearger_mutated='7CBDB5',
 dragonfly='5A8E4A',dragonfly_fire='FF5612',dragonfly_yule='E5B526',dragonfly_fire_yule='F79208',moose='827B66',goosemoose_yule='B78242',beequeen='CC7821',klaus='BF2424',toadstool='7C4897',toadstool_dark='E8D93D',stalker='B792C8',stalker_atrium='E9556B',stalker_forest='A1BA4F',antlion='9A5034',malbatross='5563A4',crabking='EFED8C',lordfruitfly='FDCE77',daywalker='C72633',daywalker2='AA7030',spiderqueen='EDA8B8',leif='307B55',leif_lumpy='597372',leif_sparse='307B55',warg='946A6B',claywarg='D88465',warg_gingerbread='AF9A6D',warg_mutated='7CBDB5',sharkboi='8C9EB0',minotaur='8C857D',rook_rhino='8C857D',rook_rhino_damaged='000000',
 alterguardian_phase1='607189',alterguardian_phase2='6DC79A',alterguardian_phase3='9CEBFF',alterguardian_phase4_lunarrift='607189',wagboss_robot='C89539',wagboss_lunar='FFFFFF',eyeofterror='AF3533',eyeofterror_twin1='9F4B1E',eyeofterror_twin2='27576D',twinofterror1='9F4B1E',twinofterror2='27576D',worm_boss='6B5491',worm_boss_shadow='C72633',bat_boss='AF423F',bat_boss_acid='AF8A3F',bat_boss_shadow='C72633',rocky_boss='608A96',rocky_boss_acid='608A96',rocky_boss_shadow='C72633',vault_pillar_guard='FDAD0B',shrouden='C72633',charlie_boss='C72633'}
local phases={dragonfly={.8,.5,.2},toadstool={.7,.4},toadstool_dark={.7,.4,.2},beequeen={.75,.5,.25},
 stalker={.75},stalker_atrium={.625},malbatross={.66,.33},crabking={.875,.35},eyeofterror={.65},minotaur={.6},daywalker={.5,.3},daywalker2={.5},wagboss_robot={.75,.4},alterguardian_phase4_lunarrift={.65},worm_boss_shadow={.5},bat_boss_shadow={.5},rocky_boss_shadow={.5},shrouden={5/6,4/6,2/6}}
local function bossTheme(prefab,build)
 local n=(prefab or ''):lower();local a=(build or ''):lower()
 local key=themes[a] or themes[n]
 if not key and n:find('mutated',1,true) then key='7CBDB5'
 elseif not key and n:find('shadow',1,true) then key='C72633' end
 local r,g,b=bossRgb(key or 'BF2424')
 -- On a tiny display Bearger's black theme still needs a visible fill.
 if r+g+b<.1 then r,g,b=.31,.29,.26 end
 return r,g,b
end
function w:buildEpic()
 if self.epicParts then return end
 self.epicParts={}
 local ok,has=pcall(function()return TheSim.AtlasContains and TheSim:AtlasContains(EATLAS,'frame.tex') end)
 if ok and has then tryEpicMeter(self) end
 self.meterOverlay=epicImage(self,'meter_fg.tex',width,self.railH,0,0,{1,1,1,1})
 frameArt();self.epicParts[1]=self.epicFrameRoot
 self.phaseRoot=self:AddChild(require('widgets/widget')('EpicPhases'));self.phaseRoot:SetClickable(false)
 self.phaseMarks={}
 for i=1,3 do
  local m=epicImage(self.phaseRoot,'phase.tex',9*unit,26*unit,0,.5*unit,{.85,.73,.53,1})
  if not m then
   m=self.phaseRoot:AddChild(require('widgets/widget')('Phase'));m:SetClickable(false)
   piece(.13,.09,.06,.98,0,0,3.8,24*unit,m)
   piece(.86,.74,.53,1,0,0,1.4,22*unit,m)
   local a=piece(.95,.83,.62,1,0,0,3.5,3.5,m);vitalDiamond(a,3.5,0,10*unit)
  end
  m:Hide();self.phaseMarks[i]=m
 end
 self.titleShadow=text(self,25,'',TALKINGFONT or HEADERFONT or CHATFONT);self.titleShadow:SetPosition(.9,28*unit-1,0);self.titleShadow:SetColour(.045,.03,.02,.98)
 self.title=text(self,25,'',TALKINGFONT or HEADERFONT or CHATFONT);self.title:SetPosition(0,28*unit,0);self.title:SetColour(1,.94,.82,1)
 if self.title.SetRegionSize then self.title:SetRegionSize(345*unit,38*unit);self.titleShadow:SetRegionSize(345*unit,38*unit) end
 self.hpShadow=text(self,21,'',NUMBERFONT);self.hpShadow:SetPosition(.8,-29*unit-1,0);self.hpShadow:SetColour(.035,.024,.016,1)
 self.hp=text(self,21,'',NUMBERFONT);self.hp:SetPosition(0,-29*unit,0);self.hp:SetColour(1,.95,.81,1)
 self.delta=text(self,18,'',NUMBERFONT);self.delta:SetPosition(width*.42,-29*unit,0);self.delta:SetColour(1,.59,.26,1);self.delta:Hide()
 self.style=7
end
local function validPhaseList(self)
 local values=phases[self.prefab]
 -- Dynamic phases are only shown when actual source state is available.
 local e=self.themeEntity;if self.prefab=='klaus' and e and e._unchained and e._unchained.value and e.Physics and e.Physics.GetMass then
  local ok,unchained=pcall(e._unchained.value,e._unchained);local yes,mass=pcall(e.Physics.GetMass,e.Physics)
  if ok and not unchained and yes and type(mass)=='number' and mass<=1000 then values={.5} end
 elseif self.prefab=='vault_pillar_guard' and e and e.HasTag and e:HasTag('hostile') then values={.75,.5} end
 return values
end
function w:refreshPhases()
 local list=validPhaseList(self);local sig=list and table.concat(list,',') or ''
 if sig==self.phaseSig then return end;self.phaseSig=sig
 for i,m in ipairs(self.phaseMarks) do local v=list and list[i]
  if v then m:SetPosition(width*(v-.5),.5*unit,0);m:Show() else m:Hide() end
 end
end
local function bossVisible(on)
 on=not not on
 if w._epicShown==on and (type(w.shown)~='boolean' or w.shown==on) then return end
 w._epicShown=on
 if on then w:Show() else w:Hide() end
end
w._epicShown=false
function w:recv(m,origin)
if not bossCurrent() then retireBoss();return end
-- A remote empty selection must not erase a verified local/cache boss that
-- is still alive and in range (e.g. host shared only creature HP).
if m=='none' and origin~='local' and not TheWorld.ismastersim and self.source=='local' and self.id and healthEntity(self.themeEntity) and p:GetDistanceSqToInst(self.themeEntity)<=900 then
 local a,b=readActualHP(self.themeEntity,true)
 if a==nil and Q.mobhpReadActual then a,b=Q.mobhpReadActual(self.themeEntity) end
 if a and a>0 and b and b>0 then return end
end
if m:sub(1,6)=='error:' then self.got=false;self.id=nil;bossVisible(false);return end
self.got=true;self.last=GetTime();self.source=origin or "remote"
if p._tkErrors then p._tkErrors.boss=nil end
local n,a,b,id=m:match('^([^|]+)|([%d%.]+)|([%d%.]+)|(%d+)$')
local cur,mx=healthpair(tonumber(a),tonumber(b));if not n or not cur or cur<=0 then self.id=nil;bossVisible(false);return end
local prevCur,prevMax,prevID,prevPrefab=self.actualCur,self.actualMax,self.id,self.prefab
self.prefab=n;self.actualCur=cur;self.actualMax=mx
self:buildEpic()
if origin~='local' and (prevID~=id or prevPrefab~=n or self.themeEntity and tostring(netid(self.themeEntity))~=id) then self.themeEntity=nil end
local goal=math.min(1,cur/mx);local old=self.goal
if self.id~=id then self.themeBuild=nil;self.themeAt=nil;self.phaseSig=nil;self.deltaUntil=nil;self.delta:Hide();if self.glintShown then self.glintShown=false;self.glint:Hide() end;self.v=goal;self.trail=goal;self.hold=0;self.birth=self.last;self.fadeFrom=self.last;self.fadeStep=nil;self.flashAt=nil;self.heal=nil
elseif old and goal<old then self.trail=math.max(self.trail or self.v,self.v,old);self.hold=self.last+.24;self.flashAt=self.last;self.heal=false
elseif old and goal>old then self.trail=self.v;self.hold=0;self.flashAt=self.last;self.heal=true end;self.goal=goal;self.id=id
if prevID==id and prevMax==mx and prevCur and prevCur~=cur then
 local amount=cur-prevCur;self.delta:SetString((amount>0 and '+' or '-')..hpnum(math.abs(amount)));self.delta:SetColour(amount>0 and .44 or 1,amount>0 and .94 or .56,amount>0 and .55 or .25,1)
 self.deltaUntil=self.last+.78;if self.delta.SetFadeAlpha then self.delta:SetFadeAlpha(1) end;self.delta:Show()
end
self:refreshPhases()
local title=name(n);if self.lastTitle~=title then self.lastTitle=title;if type(self.title.SetTruncatedString)=='function' then self.title:SetTruncatedString(title,345*unit,40,true);self.titleShadow:SetTruncatedString(title,345*unit,40,true) else self.title:SetString(title);self.titleShadow:SetString(title) end end
local caption=hpnum(cur)..' / '..hpnum(mx);if self.lastCaption~=caption then self.lastCaption=caption;self.hp:SetString(caption);self.hpShadow:SetString(caption) end
self:paint()
local modal=rawget(_G,'TK41_UI_MODAL');if modal and modal(p) then bossVisible(false) else bossVisible(true) end
end
function w:paint()
 if not self.epicParts then return end
 local now=GetTime()
 local l,t=width*self.v,width*(self.trail or self.v);local yy,h=self.railY,self.railH
 if not self.drawnV or math.abs(self.drawnV-l)>=.12 or (self.v==self.goal and l~=self.drawnV) then
  self.drawnV=l;self.fill:SetSize(math.max(.1,l),h);self.fill:SetPosition((l-width)/2,yy,0)
  self.shine:SetSize(math.max(.1,l),math.max(1,h*.17));self.shine:SetPosition((l-width)/2,yy+h*.37,0)
  self.gloss:SetSize(math.max(.1,l),h*.28);self.gloss:SetPosition((l-width)/2,yy-h*.32,0)
  if self.meterAnim then
   local ok=pcall(self.meterAnim.SetScissor,self.meterAnim,-245,-10,math.max(.1,l/unit),20)
   if not ok then self.meterAnim:Kill();self.meterAnim,self.meterAnimState=nil,nil end
  end
 end
 if not self.drawnTrail or math.abs(self.drawnTrail-t)>=.12 or (self.trail==self.goal and t~=self.drawnTrail) then self.drawnTrail=t;self.tail:SetSize(math.max(.1,t),h);self.tail:SetPosition((t-width)/2,yy,0) end
 if not self.themeAt or GetTime()-self.themeAt>=.25 then
  self.themeAt=GetTime();local e=self.themeEntity
  local link=Q.mobhpBossLink
  if not e and link and link.id==self.id then e=link.e end
  if e and e.IsValid and e:IsValid() and e.prefab==self.prefab then self.themeBuild=actualBuild(e);self.themeEntity=e else self.themeBuild=nil;self.themeEntity=nil end
  self:refreshPhases()
 end
 local r,g,b=bossTheme(self.prefab,self.themeBuild);vitalLight(self,now,r,g,b)
 if self.meterAnimState and (self.animR~=r or self.animG~=g or self.animB~=b) then
  self.animR,self.animG,self.animB=r,g,b
  local ok=pcall(self.meterAnimState.SetMultColour,self.meterAnimState,r,g,b,.78)
  if not ok then self.meterAnim:Kill();self.meterAnim,self.meterAnimState=nil,nil end
 end
 -- A single soft burst inside the filled meter, only when true HP changes.
 local flash=math.max(0,1-(now-(self.flashAt or -1000))/.36)
 if flash>0 and l>1 then
  local f=math.floor(flash*20+.5)/20
  local size=math.min(l,18+24*(1-f))
  self.glint:SetSize(size,h);self.glint:SetPosition(l-width*.5-size*.5,yy,0)
  self.glint:SetTint(self.heal and .56 or 1,self.heal and 1 or .84,self.heal and .68 or .56,.30*f)
  if not self.glintShown then self.glintShown=true;self.glint:Show() end
 elseif self.glintShown then self.glintShown=false;self.glint:Hide() end
 if self.fadeFrom and type(self.SetFadeAlpha)=='function' then
  local step=math.floor(math.min(1,math.max(0,(now-self.fadeFrom)/.18))*12+.5)/12
  if self.fadeStep~=step then self.fadeStep=step;self:SetFadeAlpha(.64+.36*step) end
  if step>=1 then self.fadeFrom=nil end
 elseif self.fadeFrom then self.fadeFrom=nil end
 if self.deltaUntil then
  local dt=self.deltaUntil-GetTime()
  if dt<=0 then self.delta:Hide();self.deltaUntil=nil
  elseif self.delta.SetFadeAlpha then self.delta:SetFadeAlpha(math.min(1,dt/.30)) end
 end
end
local function bossFrame(dt)
 if not bossCurrent() then retireBoss();return end
 placeBoss()
 local modal=rawget(_G,'TK41_UI_MODAL');if modal and modal(p) then bossVisible(false);return end
 if w.id and GetTime()-(w.last or 0)<=7 then bossVisible(true) end
 dt=math.min(.1,math.max(0,tonumber(dt) or .016))
 if w.id and GetTime()-(w.last or 0)>7 then w.id=nil;bossVisible(false) end
 if w.id then
  if w.v~=w.goal then w.v=w.v+(w.goal-w.v)*(1-math.exp(-dt*(w.heal and 12 or 16))) end
  if w.heal then w.trail=w.v elseif w.trail~=w.goal and GetTime()>=(w.hold or 0) then w.trail=(w.trail or w.v)+(w.goal-(w.trail or w.v))*(1-math.exp(-dt*5.2)) end
  if math.abs(w.goal-w.v)<.0003 then w.v=w.goal end
  w.trail=math.max(w.v,w.trail or w.v);if math.abs(w.goal-w.trail)<.0003 then w.trail=w.goal end
  local now=GetTime()
  if w.drawnV~=w.v*w.vitalWidth or w.drawnTrail~=(w.trail or w.v)*w.vitalWidth or w.v~=w.goal or w.trail~=w.goal or w.deltaUntil or w.fadeFrom or w.glintShown or now-(w.flashAt or -1000)<=.36 or now-(w.birth or -1000)<=.18 or now-(w.themeAt or -1000)>=.25 then w:paint() end
 end
end
if type(w.StartUpdating)=='function' then
 w.OnUpdate=function(self,dt) if not bossCurrent() then retireBoss();return end;bossFrame(dt) end
 w:StartUpdating();tick('anim',.5,function() if not w.inst:IsValid() then cancel(Q,'anim') end end)
else tick('anim',1/60,function() bossFrame(1/60) end) end

local function scanLocalBoss()
 if not bossCurrent() then retireBoss();return end
 if not TheWorld.ismastersim and w.source=='remote' and w.got and w.id and GetTime()-(w.last or 0)<3 then
  -- M4B from the host uses a network ID, not this client's local GUID.
  -- Resolve only the exact network entity to use its actual animation build.
  if w.id and (not w.themeEntity or not w.themeEntity:IsValid() or tostring(netid(w.themeEntity))~=w.id) then
   w.themeEntity=nil
   for _,e in ipairs(entities(30)) do if healthEntity(e) and e.prefab==w.prefab and tostring(netid(e))==w.id then w.themeEntity=e;w.themeAt=nil;break end end
  end
  return
 end
 local v=localBoss()
 if v then
  local e=v.e;w.localAt=GetTime();w.themeEntity=e
  w:recv(string.format('%s|%.3f|%.3f|%d',e.prefab or 'boss',v.a,v.b,e.GUID or 1),'local')
 elseif TheWorld.ismastersim then
  w:recv('none','local');w.localAt=nil
 elseif w.localAt then
  w.localAt=nil
  if w.source=='local' then w.got=false;w.id=nil;bossVisible(false) end
 end
end
if TheWorld.ismastersim then
 cancel(p,'_bossTask')
 scanLocalBoss()
 hostTask=p:DoPeriodicTask(.3,function() if not bossCurrent() or p._bossTask~=hostTask then retireBoss();return end;local ok,e=pcall(scanLocalBoss);if not ok then retireBoss();local r=rawget(_G,'TK_REPORT');if r then r('boss',e) end end end,0);p._bossTask=hostTask
else
 scanLocalBoss()
 tick('bossLocalTask',.8,scanLocalBoss)
 if admin()==true and not p._tkPopup27 and not sharedBoss then
  local ok,err=pcall(server,'_bossTask',.4,'M4B:',[=[local x,y,z=p.Transform:GetWorldPosition();local b,k;local mini={warg=true,spat=true,leif=true,leif_sparse=true,spiderqueen=true,lordfruitfly=true,deerclops=true,dragonfly=true,moose=true,bearger=true,klaus=true,beequeen=true,toadstool=true,toadstool_dark=true,antlion=true,crabking=true,malbatross=true,daywalker=true,daywalker2=true,eyeofterror=true,twinofterror1=true,twinofterror2=true,stalker_atrium=true,alterguardian_phase1=true,alterguardian_phase2=true,alterguardian_phase3=true};for _,e in ipairs(TheSim:FindEntities(x,y,z,30,nil,{'INLIMBO','FX','player','isdead','playerghost'})) do local h=e.components and e.components.health;if e:IsValid() and h and not h:IsDead() and (e:HasTag('epic') or e:HasTag('boss') or mini[e.prefab] or e:HasTag('deerclops') or e:HasTag('bearger') or e:HasTag('minotaur') or e:HasTag('spiderqueen')) then local q=p:GetDistanceSqToInst(e);if (p.components.combat and p.components.combat.target==e) or (e.components.combat and e.components.combat.target==p) then q=q-1000 end;if not k or q<k then b,k=e,q end end end;if not b then return 'none' end;local h=b.components.health;local id=b.GUID;if b.Network and type(b.Network.GetNetworkID)=='function' then local ok,v=pcall(b.Network.GetNetworkID,b.Network);if ok and type(v)=='number' and v>0 then id=v end end;return string.format('%s|%.3f|%.3f|%d',b.prefab,h.currenthealth,h.maxhealth,id)]=])
  if not ok then w.transportError=tostring(err) end
 end
 local req=rawget(_G,'TK_REQUEST_HP');if req and (not p._tkPopup27 or admin()~=true) then req() end
end
shareFlag('boss',true)
elseif k=='beef' then
cancel(Q,'beefvis')
if Q.beef then kill(Q.beef);Q.beef=nil end
kill(Q.beefroot);Q.beefroot=nil;p._mq4beef=nil;p._mq4beef2=nil
if p._mwbh then kill(p._mwbh);p._mwbh=nil end
if p._bt then cancel(p,'_bt');if p._bw then kill(p._bw);p._bw=nil end end
if not on then server('_bs',3,'M4F:');note('Beefalo HUD off');return end
hook();local w=movablePanel('beef','BeefaloHUD',-125);Q.beef=w
-- Beefalo Widget-inspired native round badges. Actual values only;
-- optional mount health appears only if the host supplied real numbers.
local vals,holders,meters={},{},{}
local names={'Прируч.','Послуш.','Сытость','Здоровье'};local icons={'beef_bell','saddle_basic','cutgrass','healingsalve'}
local colors={{.53,.71,.30,1},{.69,.55,.31,1},{.85,.56,.27,1},{.74,.26,.23,1}}
local nativeOK,Badge=pcall(require,'widgets/badge');local med=rawget(_G,'TK44_MEDALLION')
local W=require('widgets/widget')
for i=1,4 do
 local holder=w:AddChild(W('BeefaloBadge'..i));holder:SetClickable(false);holders[i]=holder
 local native
 if nativeOK and Badge then
  local ok,b=pcall(Badge,nil,p,colors[i],nil,true,false,false)
  if ok and b and b.SetPercent then
   holder:AddChild(b);b:SetScale(.92,.92,.92);b:SetPosition(0,12,0);b:SetClickable(false)
   if b.circleframe and b.circleframe.GetAnimState then local anim=b.circleframe:GetAnimState();if anim.HideSymbol then pcall(anim.HideSymbol,anim,'icon') end end
   if b.num then b.num:Hide() end;native=b
  end
 end
 if not native and med then med(holder,0,12,66) end
 icon(holder,icons[i],0,12,40,false)
 local caption=text(holder,17,names[i]);caption:SetPosition(0,-46,0);caption:SetColour(.98,.85,.58,1)
 vals[i]=text(holder,i==4 and 20 or 24,'--',NUMBERFONT or CHATFONT);vals[i]:SetPosition(0,-27,0);vals[i]:SetColour(.98,.96,.85,1)
 meters[i]=native
 if i==4 then holder:Hide() end
end
w._tkWidth=252;w._tkHeight=108;w.hasdata=false
function w:recv(m)
self.got=true;self.last=GetTime()
local a,b,c=m:match('^Tame ([%d%.]+)%% | Obey ([%d%.]+)%%\nFood ([%d%.]+)%%')
local hc,hm=m:match('\nHP ([%d%.]+)/([%d%.]+)$');hc,hm=tonumber(hc),tonumber(hm)
local hpok=finite(hc) and finite(hm) and hm>0 and hc>=0 and hc<=hm
self.hasdata=a~=nil;self.health=hpok and {current=hc,max=hm} or nil
local v={tonumber(a),tonumber(b),tonumber(c),hpok and hc/hm*100 or nil}
local nbadges=hpok and 4 or 3;w._tkWidth=hpok and 352 or 252
for i=1,4 do
 if i<=nbadges then holders[i]:SetPosition((i-(nbadges+1)/2)*(hpok and 88 or 84),0,0);holders[i]:Show() else holders[i]:Hide() end
 local n=v[i]
 if i==4 then vals[i]:SetString(hpok and (math.ceil(hc)..'/'..math.ceil(hm)) or '--')
 else vals[i]:SetString(n and string.format(i==1 and '%.2f%%' or '%.0f%%',n) or '--') end
 local warn=n and ((i==2 and n<50) or (i==3 and n<25) or (i==4 and n<25))
 if warn then vals[i]:SetColour(1,.36,.25,1) else vals[i]:SetColour(.96,.92,.79,1) end
 local meter=meters[i]
 if meter and n then
  pcall(meter.SetPercent,meter,math.min(1,math.max(0,n/100)),100)
  if meter.num then meter.num:Hide() end
 end
end
if m:sub(1,6)=='error:' then self.got=false;local r=rawget(_G,'TK_REPORT');if r then r('beef',m:sub(7)) else note(m) end elseif p._tkErrors then p._tkErrors.beef=nil end
visible(self,self.hasdata)
end
register(w,'_mq4beef2');visible(w,false)
tick('beefvis',.5,function() if w.hasdata and GetTime()-(w.last or 0)>12 then w.hasdata=false end;visible(w,w.hasdata) end)
server('_bs',3,'M4F:',[=[local x,y,z=p.Transform:GetWorldPosition();local b,k;for _,e in ipairs(TheSim:FindEntities(x,y,z,30,{'beefalo'},{'INLIMBO'})) do local c=e.components;if e.prefab=='beefalo' and c.domesticatable and c.hunger and (not c.health or not c.health:IsDead()) then local q=p:GetDistanceSqToInst(e);if e.GetBeefBellOwner and e:GetBeefBellOwner()==p then q=q-1000 end;if p.components.rider and p.components.rider:GetMount()==e then q=q-2000 end;if not k or q<k then b,k=e,q end end end;if not b then return 'none' end;local d=b.components.domesticatable;local m=string.format('Tame %.2f%% | Obey %.0f%%\nFood %.0f%%',d:GetDomestication()*100,d:GetObedience()*100,b.components.hunger:GetPercent()*100);local h=b.components.health;if h and type(h.currenthealth)=='number' and type(h.maxhealth)=='number' and h.maxhealth>0 then m=m..string.format('\nHP %.3f/%.3f',h.currenthealth,h.maxhealth) end;return m]=]);watchdog(w)
elseif k=='cook' then
cancel(Q,'cooktask');kill(Q.cook);Q.cook=nil;kill(Q.cookroot);Q.cookroot=nil;p._mq4cook=nil;p._mq4cook2=nil
if not on then note('Craft Pot off');return end
local cooking=require('cooking');local w=movablePanel('cook','CraftPot',-305);Q.cook=w
local med=rawget(_G,'TK44_MEDALLION');if med then med(w,-104,12,66) end
local dish=icon(w,'cookpot',-104,12,43,false)
local label=text(w,23,'Казан');label:SetPosition(25,28,0);label:SetColour(.99,.88,.62,1);if label.SetRegionSize then label:SetRegionSize(195,34);label:SetHAlign(ANCHOR_MIDDLE) end
local sub=text(w,20,'0 / 4');sub:SetPosition(25,4,0);sub:SetColour(.96,.92,.79,1)
local sloticons={}
for i=1,4 do sloticons[i]=icon(w,nil,-44+(i-1)*47,-29,29,true) end
register(w,'_mq4cook2')
local alias={cookedsmallmeat='smallmeat_cooked',cookedmonstermeat='monstermeat_cooked',cookedmeat='meat_cooked'}
local last
tick('cooktask',.35,function()
if p._mqkitchen and (p._mqkitchen.options or p._mqkitchen.active) then visible(w,false);return end
local inv=p.replica and p.replica.inventory;local pot
if not inv then visible(w,false);return end
local nearest
for e in pairs(inv:GetOpenContainers() or {}) do
 if e and e:IsValid() and (e.prefab=='cookpot' or e.prefab=='portablecookpot' or e.prefab=='archive_cookpot') then
  local c=e.replica and e.replica.container
  if c and (not c.IsOpenedBy or c:IsOpenedBy(p)) then local d=p:GetDistanceSqToInst(e);if not nearest or d<nearest then pot,nearest=e,d end end
 end
end
if not pot or not pot.replica.container then
if last then dish('cookpot');label:SetString('Казан');sub:SetString('0 / 4') end
last=nil;visible(w,false);return
end
visible(w,true)
local names,tags,items={},{},{};local c=pot.replica.container
if c.IsBusy and c:IsBusy() then return end
local slots={}
for i=1,4 do local b=c:GetItemInSlot(i);slots[i]=b and b.prefab or '';if b then local n=alias[b.prefab] or b.prefab;items[#items+1]=n;names[n]=(names[n] or 0)+1;local d=cooking.ingredients[n];if d then for key,v in pairs(d.tags or {}) do tags[key]=(tags[key] or 0)+v end end end end
local sig=tostring(pot.GUID)..':'..pot.prefab..':'..table.concat(slots,',');if last==sig then return end;last=sig
for i=1,4 do sloticons[i](slots[i]~='' and slots[i] or nil) end
local out={};if #items==4 then
local best=-math.huge
for n,r in pairs(cooking.recipes[pot.prefab] or {}) do local priority=r.priority or 0;local ok,match=pcall(r.test,pot.prefab,names,tags);if priority>=best and ok and match then if priority>best then out={};best=priority end;if (r.weight or 1)>0 then out[#out+1]={n=r.name or n,r=r} end end end
table.sort(out,function(a,b) return a.n<b.n end)
end
if #items<4 then
dish('cookpot');label:SetString('Казан');sub:SetString(#items..' / 4')
elseif #out==0 then dish('cookpot');label:SetString('Неизвестный рецепт');sub:SetString('4 / 4')
elseif #out==1 then
local r=out[1].r;dish(out[1].n);label:SetString(name(out[1].n))
if type(r.health)=='number' and type(r.hunger)=='number' and type(r.sanity)=='number' then sub:SetString(string.format('Зд %+.0f  Еда %+.1f  Расс %+.0f',r.health,r.hunger,r.sanity)) else sub:SetString('4 / 4') end
else
dish(out[1].n);label:SetString(name(out[1].n));sub:SetString('Вариант (+'..(#out-1)..')')
end
visible(w,true)
end)
elseif k=='light' then
cancel(Q,'lighttask');if not on then note('Auto Light off');return end
local rank={lantern=1,torch=2,lighter=3}
local nexttry=0
tick('lighttask',.20,function()
if GetTime()<nexttry then return end
local dark=TheWorld.state.isnight or (TheWorld.HasTag and TheWorld:HasTag('cave'))
if type(p.IsInLight)=='function' then local ok,v=pcall(p.IsInLight,p);if ok and type(v)=='boolean' then dark=not v end end
if not dark then return end
local pc,inv=actionready();if not pc or inv:GetEquippedItem(EQUIPSLOTS.HANDS) then return end
local best,score
local function scan(items)
 for _,i in pairs(items or {}) do
  if i and i:IsValid() then
   local r=rank[i.prefab];local rep=i.replica;local eq=rep and rep.equippable;local it=rep and rep.inventoryitem
   local cls=it and it.classified;local pct=cls and cls.percentused and cls.percentused:value()
   if r and eq and eq:EquipSlot()==EQUIPSLOTS.HANDS and (not eq.IsRestricted or not eq:IsRestricted(p)) and it and it:IsGrandOwner(p) and not i:HasTag('fueldepleted') and pct~=0 and (not score or r<score) then best,score=i,r end
  end
 end
end
scan(inv:GetItems());local bag=inv:GetOverflowContainer();if bag then scan(bag:GetItems()) end
if best then
 nexttry=GetTime()+2
 local sent=false
 if pc.ismastersim and p.components.inventory and p.components.inventory.EquipActionItem then p.components.inventory:EquipActionItem(best);sent=true
 elseif not pc.ismastersim and RPC and RPC.EquipActionItem then SendRPCToServer(RPC.EquipActionItem,best);sent=true end
 local reserve=rawget(_G,'TK_RESERVE_EQUIP');if sent and reserve then reserve(p,'light',best,EQUIPSLOTS.HANDS,4) end
end
end)

elseif k=='food' then
Q.handlers=Q.handlers or {};Q.handlers.food=nil;Q.foodvalues=nil;Q.foodtime=nil
local it=require('widgets/itemtile');local ib=require('widgets/inventorybar')
-- Keep original hooks reversible; the existing item description remains intact.
if not it._mq5desc then it._mq5desc=it.GetDescriptionString end
if not ib._mq5desc then ib._mq5desc=ib.GetDescriptionString end
if not on then
it.GetDescriptionString=it._mq5desc;ib.GetDescriptionString=ib._mq5desc
if admin()==true then pcall(server,'_mq5food',3,'M5X:food:') end;note('Food Values off');return
end
local requestServer=admin()==true;if requestServer then local ok=pcall(hook);requestServer=ok end;Q.foodvalues={}
local recipe={};local co=require('cooking')
for _,set in pairs(co.recipes or {}) do for n,r in pairs(set) do if type(r)=='table' and type(r.health)=='number' and type(r.hunger)=='number' and type(r.sanity)=='number' then recipe[n]={r.health,r.hunger,r.sanity} end end end
local function suffix(item)
if not item or not item:IsValid() then return '' end
local q=ThePlayer and ThePlayer._mq4;if not q or not q.foodvalues then return '' end
local c=item.components and item.components.edible
local direct;if c then local ok,a,b,d=pcall(function()return c:GetHealth(p),c:GetHunger(p),c:GetSanity(p)end);if ok and finite(a) and finite(b) and finite(d) then direct={a,b,d} end end
local id=netid(item);local v=direct or (id and q.foodtime and GetTime()-q.foodtime<12 and q.foodvalues[id]);local est=false
if not v then v=recipe[item.prefab];est=true end
if not v then return '' end
return string.format('\n%sЗд %+.1f  Еда %+.1f  Расс %+.1f',est and '~ ' or '',v[1],v[2],v[3])
end
it.GetDescriptionString=function(self,...) return (it._mq5desc(self,...) or '')..suffix(self.item) end
ib.GetDescriptionString=function(self,item,...) return (ib._mq5desc(self,item,...) or '')..suffix(item) end
Q.handlers.food=function(m)
if m:sub(1,6)=='error:' then Q.foodvalues={};Q.foodtime=nil;note(m);return end
local t={}
for id,a,b,c in m:gmatch('(%d+),([%-%d%.]+),([%-%d%.]+),([%-%d%.]+);') do t[tonumber(id)]={tonumber(a),tonumber(b),tonumber(c)} end
Q.foodvalues=t;Q.foodtime=GetTime()
end
if requestServer then server('_mq5food',3,'M5X:food:',[=[
local inv=p.components.inventory;if not inv then return '' end
local out,seen={},{}
local function add(i)
if not i or seen[i] then return end;seen[i]=true
local e=i.components.edible
if e and #out<100 then
local ok,a,b,c=pcall(function() return e:GetHealth(p),e:GetHunger(p),e:GetSanity(p) end)
local nid;if _mq_local then nid=i.GUID elseif i.Network and type(i.Network.GetNetworkID)=='function' then local yes,id=pcall(i.Network.GetNetworkID,i.Network);if yes then nid=tonumber(id) end end
if ok and type(nid)=='number' and nid>0 and type(a)=='number' and type(b)=='number' and type(c)=='number' then out[#out+1]=string.format('%d,%.1f,%.1f,%.1f;',nid,a,b,c) end
end
end
for _,i in pairs(inv.itemslots or {}) do add(i) end;add(inv:GetActiveItem())
local bag=inv:GetOverflowContainer();if bag then for _,i in pairs(bag.slots or {}) do add(i) end end
for e in pairs(inv.opencontainers or {}) do local c=e.components and e.components.container;if c then for _,i in pairs(c.slots or {}) do add(i) end end end
table.sort(out);return table.concat(out)
]=]) end
elseif k=='mobhp' then
 Q.handlers=Q.handlers or {};Q.handlers.mobhp=nil;Q.handlers.hp26=nil;Q.handlers.hp26Clear=nil;Q.mobhpDataAt=nil;Q.mobhpLocalAt=nil;Q.mobhpReadActual=nil;Q.mobhpBossLink=nil
 cancel(Q,'mobhpTask');if Q.mobhpRoot and Q.mobhpRoot.StopUpdating then Q.mobhpRoot:StopUpdating() end;kill(Q.mobhpRoot);Q.mobhpRoot=nil;Q.mobhpBars=nil
 if Q.mobhpRemote then pcall(server,'_tkMobHP',.4,'M5X:mobhp:');Q.mobhpRemote=false end
 if not on then shareFlag('mobhp',false);return end
 local W=require('widgets/widget');local Img=require('widgets/image')
 local root=p.HUD:AddChild(W('ToolkitMobHealth'));root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_MIDDLE);root:SetScaleMode(SCALEMODE_PROPORTIONAL);root:SetPosition(0,0,0);root:SetClickable(false);Q.mobhpRoot=root;Q.mobhpBars={}
 local hpWorld,hpHUD=TheWorld,p.HUD
 local function hpCurrent()return ThePlayer==p and TheWorld==hpWorld and p.HUD==hpHUD and p:IsValid() and Q.mobhpRoot==root and packCurrent() end
 local function retireHP()
  if root.StopUpdating then root:StopUpdating() end
  if root.inst and root.inst:IsValid() then root:Kill() end
  if Q.mobhpRoot==root then
   cancel(Q,'mobhpTask');Q.mobhpRoot=nil;Q.mobhpBars=nil;Q.mobhpPool=nil;Q.mobhpReadActual=nil;Q.mobhpBossLink=nil;Q.mobhpDataAt=nil;Q.mobhpLocalAt=nil
   Q.handlers.mobhp=nil;Q.handlers.hp26=nil;Q.handlers.hp26Clear=nil
  end
 end

 -- Passive world overlays sit behind the native HUD: no large invisible exclusion rectangle.
 if type(root.MoveToBack)=="function" then pcall(root.MoveToBack,root) end
 local function image(parent,r,g,b,a)
  local im=parent:AddChild(Img('images/global.xml','square.tex'));im:SetClickable(false);im:SetTint(r,g,b,a);return im
 end
 local function rect(im,w,h,x,y) im:SetSize(math.max(.1,w),h);im:SetPosition(x or 0,y or 0,0) end
 local function newbar()
  local w=root:AddChild(W('Vital'));w:SetClickable(false)
  local a={w=w,
   bg=image(w,.037,.026,.018,.94),
   rim=image(w,.52,.36,.20,1),track=image(w,.061,.041,.028,.98),
   trailImage=image(w,.88,.61,.27,.93),fill=image(w,.65,.19,.14,1),
   shine=image(w,1,.84,.59,.22),edge=image(w,.82,.59,.31,.92),
   left=image(w,.73,.52,.29,1),right=image(w,.73,.52,.29,1),
   tagShadow=image(w,.035,.025,.017,.93),tagFrame=image(w,.34,.23,.13,.98),
   tagBg=image(w,.075,.05,.033,.95),labelShadow=text(w,19,'',NUMBERFONT),label=text(w,19,'',NUMBERFONT)}
  a.label:SetColour(1,.95,.81,1);a.label:SetClickable(false);a.labelShadow:SetColour(.035,.024,.016,1);a.labelShadow:SetClickable(false)
  return a
 end
 local function shapeBar(o)
  local width,height=o.width,o.barheight
  rect(o.bg,width+12,height+8,0,-1);rect(o.rim,width+8,height+5)
  rect(o.track,width+2,height+1);rect(o.edge,width+2,1.3,0,height/2+2)
  vitalDiamond(o.left,o.boss and 7 or 5,width/-2-4,0)
  vitalDiamond(o.right,o.boss and 7 or 5,width/2+4,0)
  local tw=o.boss and 118 or 84
  rect(o.tagShadow,tw+4,19,0,height/2+11);rect(o.tagFrame,tw,17,0,height/2+11)
  rect(o.tagBg,tw-3,14.4,0,height/2+11)
  o.label:SetPosition(0,height/2+11,0)
  local font=o.boss and 20 or 18
  if type(o.label.SetSize)=='function' then o.label:SetSize(font) end
  -- Pooled widget may have belonged to a different role or health state.
  local r,g,b=o.player and .47 or o.boss and .84 or .67,o.player and .68 or o.boss and .62 or .47,o.player and .72 or o.boss and .32 or .26
  o.bg:SetTint(.037,.026,.018,.94);o.track:SetTint(.061,.041,.028,.98);o.label:SetColour(1,.95,.81,1);o.rim:SetTint(r*.67,g*.67,b*.67,1);o.left:SetTint(r,g,b,1);o.right:SetTint(r,g,b,1);o.edge:SetTint(r,g,b,.92)
 end
 -- Independently drawn, small-screen adaptations: diamond count from Simple
 -- Health Bar and miniature engraved frame from Victorian/Epic. Render only
 -- native geometry, including a stepped gem fallback if rotation is missing.
 local function crystalLayer(parent)
  local layer={};layer[1]=image(parent,.10,.08,.05,1)
  layer.rotated=type(layer[1].SetRotation)=="function"
  if not layer.rotated then layer[2]=image(parent,.10,.08,.05,1);layer[3]=image(parent,.10,.08,.05,1) end
  return layer
 end
 local function layCrystal(layer,size,x,y)
  if layer.rotated then vitalDiamond(layer[1],size,x,y)
  else
   local span=1.36*size
   rect(layer[1],span*.52,span*.33,x,y+span*.33)
   rect(layer[2],span,span*.34,x,y)
   rect(layer[3],span*.52,span*.33,x,y-span*.33)
  end
 end
 local function crystalTint(layer,r,g,b,a)
  for _,im in ipairs(layer)do im:SetTint(r,g,b,a)end
 end
 local function crystals(o)
  if not o.crystalRoot then
   o.crystalRoot=o.w:AddChild(W("CrystalVital"));o.crystalRoot:SetClickable(false);o.crystals={}
   for i=1,6 do
    local gem={shell=crystalLayer(o.crystalRoot),track=crystalLayer(o.crystalRoot),tail=crystalLayer(o.crystalRoot),fill=crystalLayer(o.crystalRoot)}
    o.crystals[i]=gem
   end
  end
  local size=o.boss and 12 or 8.8;local gap=o.boss and 20 or 14
  o.crystalSize=size
  for i,g in ipairs(o.crystals)do
   g.x=(i-3.5)*gap;g.f=nil;g.t=nil;g.r=nil;g.g=nil;g.b=nil
   layCrystal(g.shell,size,g.x,0);crystalTint(g.shell,.88,.79,.60,.99)
   layCrystal(g.track,size*.78,g.x,0);crystalTint(g.track,.12,.17,.15,.98)
   crystalTint(g.tail,.96,.53,.19,.92)
  end
  o.crystalRoot:Show()
 end
 local function paintCrystals(o,v,trail,r,g,b)
  local size=o.crystalSize
  for i,q in ipairs(o.crystals)do
   -- Quantization avoids repainting a stationary HUD and retains small
   -- partial gems. Filled area follows fraction rather than edge length.
   local rawf=math.max(0,math.min(1,v*6-i+1));local rawt=math.max(0,math.min(1,trail*6-i+1))
   local f=rawf>0 and math.max(1/24,math.floor(rawf*24+.5)/24) or 0
   local t=rawt>0 and math.max(1/24,math.floor(rawt*24+.5)/24) or 0
   if q.f~=f then q.f=f
    if f>0 then layCrystal(q.fill,size*.70*math.sqrt(f),q.x,0);showParts(q.fill,true) else showParts(q.fill,false) end
   end
   if q.t~=t or q.lastf~=f then q.t=t;q.lastf=f
    if t>f then layCrystal(q.tail,size*.70*math.sqrt(t),q.x,0);showParts(q.tail,true) else showParts(q.tail,false) end
   end
   if q.r~=r or q.g~=g or q.b~=b then q.r,q.g,q.b=r,g,b;crystalTint(q.fill,r,g,b,1)end
  end
 end
 local function engraved(o)
  if not o.engraving then
   local root=o.w:AddChild(W("EngravedVital"));root:SetClickable(false);o.engraving=root
   o.ornaments={}
   for i=1,2 do local a={}
    for j=1,5 do a[j]=image(root,.12,.08,.045,1)end
    o.ornaments[i]=a
   end
   o.bottomRail=image(root,.72,.53,.30,.95)
  end
  local width,h=o.width,o.barheight
  rect(o.bg,width+12,h+8,0,-.8);o.bg:SetTint(.028,.018,.012,.98)
  rect(o.rim,width+7,h+5,0,0);o.rim:SetTint(.60,.44,.24,1)
  rect(o.track,width+2,h+2,0,0);o.track:SetTint(.075,.052,.035,1)
  rect(o.edge,width+1,1.3,0,h/2+2);o.edge:SetTint(.96,.80,.55,.98)
  rect(o.bottomRail,width+3,1.4,0,-h/2-2);o.bottomRail:SetTint(.82,.60,.33,.98)
  for i,a in ipairs(o.ornaments)do
   local side=i==1 and -1 or 1;local x=side*(width/2+5)
   vitalDiamond(a[1],10,x,0);a[1]:SetTint(.052,.031,.017,1)
   vitalDiamond(a[2],7.4,x,0);a[2]:SetTint(.87,.68,.38,1)
   vitalDiamond(a[3],3.7,x,0);a[3]:SetTint(.21,.17,.10,1)
   rect(a[4],6,1.65,x-side*4,4.2);a[4]:SetTint(.86,.64,.34,1)
   rect(a[5],6,1.65,x-side*4,-4.2);a[5]:SetTint(.86,.64,.34,1)
   if a[4].SetRotation then a[4]:SetRotation(side*29);a[5]:SetRotation(-side*29)end
  end
  o.engraving:Show()
 end
 local function worldLayout(o,style,mode)
  if o.style==style and o.mode==mode then return end
  local changed=o.style~=style;o.style=style;o.mode=mode
  if changed then
   o.epicBuild=nil
   o.width=o.boss and 128 or 88;o.barheight=style==1 and (o.boss and 10 or 7) or style==3 and 6 or (style==7 or style==10) and 9 or 7
   shapeBar(o);o.drawnV=nil;o.drawnTail=nil;o.lightR=nil;o.color=nil;o.last=nil
   local rail=style~=6 and style~=8 and style~=9
   showParts({o.bg,o.track,o.trailImage,o.fill,o.shine},rail)
   showParts({o.rim,o.edge},rail and style~=3)
   showParts({o.left,o.right},style==1 or style==4 or style==5 or style==7)
   setHeartVisible(o,false)
   if o.crystalRoot then o.crystalRoot:Hide() end;if o.engraving then o.engraving:Hide()end
   if style==2 then o.rim:SetTint(.80,.73,.51,.95);o.edge:SetTint(.93,.88,.68,.90)
   elseif style==3 then o.bg:SetTint(.04,.04,.027,.90)
   elseif style==4 or style==5 then
    o.rim:SetTint(.075,.052,.025,1);o.left:SetTint(style==4 and .07 or .88,style==4 and .05 or .80,style==4 and .035 or .59,1);o.right:SetTint(style==4 and .07 or .88,style==4 and .05 or .80,style==4 and .035 or .59,1)
    if type(o.left.SetRotation)=='function' and type(o.right.SetRotation)=='function' then
     rect(o.left,4,o.barheight+4,-o.width/2-2,0);rect(o.right,4,o.barheight+4,o.width/2+2,0)
     o.left:SetRotation(style==4 and -45 or -28);o.right:SetRotation(style==4 and 45 or 28)
    end
   elseif style==7 then o.rim:SetTint(.61,.43,.22,1);o.left:SetTint(.80,.61,.32,1);o.right:SetTint(.80,.61,.32,1) end
   if style==6 then heartsLayout(o,o.w,5,o.boss and 21 or 15,o.boss and 16 or 12,0) elseif style==9 then crystals(o) elseif style==10 then engraved(o) end
   local y=style==8 and 1 or style==6 and 14 or style==9 and (o.boss and 21 or 17) or style==10 and (o.boss and 20 or 18) or o.barheight/2+11
   o.label:SetPosition(0,y,0);o.labelShadow:SetPosition(.8,y-1,0)
   if type(o.labelShadow.SetSize)=='function' then o.labelShadow:SetSize(o.boss and 20 or 18) end
  end
  local label=mode~=3 or style==8
  showParts({o.label,o.labelShadow},label);showParts({o.tagShadow,o.tagFrame,o.tagBg},label and style==1)
 end
 local remotely,refdata={},{};local received,refat,refpending,lastref=nil,nil,nil,nil;Q.mobhpDataAt=nil;Q.mobhpLocalAt=nil
 local admin=false
 if not TheWorld.ismastersim and TheNet and type(TheNet.GetIsServerAdmin)=='function' then local ok,v=pcall(TheNet.GetIsServerAdmin,TheNet);admin=ok and v end
 local function acceptHP()
  return TheWorld.ismastersim or admin or (p._tkShared and p._tkShared.mobhp)
 end
 Q.handlers.hp26Clear=function() if not hpCurrent() then return end;remotely={};received=nil;refdata={};refpending=nil;refat=nil;lastref=nil;Q.mobhpRefCount=nil;Q.mobhpDataAt=nil end
 Q.handlers.hp26=function(seq,part,parts,...)
  if not hpCurrent() or not acceptHP() then return end
  if not finite(seq) or not finite(part) or not finite(parts) or part%1~=0 or parts%1~=0 or part<1 or parts<1 or part>parts or parts>4 then return end
  local now=GetTime()
  if lastref and seq<=lastref and refat and now-refat<=3.7 then return end
  if not refpending or refpending.seq~=seq then
   if refpending and seq<refpending.seq and now-refpending.at<=3.7 then return end
   refpending={seq=seq,parts=parts,seen={},data={},n=0,at=now}
  end
  local q=refpending;if q.parts~=parts or q.seen[part] then return end
  q.seen[part]=true;q.n=q.n+1
  local n=select('#',...);if n>18 or n%3~=0 then refpending=nil;return end
  for i=1,n,3 do
   local e,a,b=select(i,...);local x,y=healthpair(a,b)
   if type(e)=='table' and e.IsValid and x and healthEntity(e) then q.data[e]={x,y} end
  end
  if q.n==parts then
   refdata=q.data;refat=now;lastref=seq;refpending=nil;Q.mobhpDataAt=now;local count=0;for _ in pairs(refdata) do count=count+1 end;Q.mobhpRefCount=count
   if p._tkErrors then p._tkErrors.mobhp=nil end
  end
 end
 Q.handlers.mobhp=function(m)
   if not hpCurrent() or type(m)~='string' then return end
   if m:sub(1,6)=='error:' then remotely={};received=nil;if not refat or GetTime()-refat>3.7 then Q.mobhpDataAt=nil end;return end
   if m~='none' and not TheWorld.ismastersim and not admin and not (p._tkShared and p._tkShared.mobhp) then return end
   local data={};local count=0
   for id,a,b in m:gmatch('(%d+),([%d%.]+),([%d%.]+);') do
    local x,y=healthpair(tonumber(a),tonumber(b));local key=tonumber(id)
    if finite(key) and key>0 and x and count<64 then data[key]={x,y};count=count+1 end
   end
   if m~='none' and count==0 then return end
   remotely=data;received=GetTime();Q.mobhpDataAt=received;if p._tkErrors then p._tkErrors.mobhp=nil end
  end
 if admin and not p._tkPopup27 and not (p._tkShared and p._tkShared.mobhp and p._tkApplyingShare) then
  local okHook,hookErr=pcall(hook)
  local ok,err=false,hookErr
  if okHook then ok,err=pcall(server,'_tkMobHP',.4,'M5X:mobhp:',[=[local x,y,z=p.Transform:GetWorldPosition();local rows={};for _,e in ipairs(TheSim:FindEntities(x,y,z,35,nil,{'INLIMBO','FX','playerghost','isdead','wall','structure'})) do local h=e.components and e.components.health;if e~=p and e:IsValid() and h and type(h.currenthealth)=='number' and type(h.maxhealth)=='number' and h.currenthealth>0 and h.maxhealth>0 then local id;if _mq_local then id=e.GUID elseif e.Network and type(e.Network.GetNetworkID)=='function' then local ok,v=pcall(e.Network.GetNetworkID,e.Network);if ok then id=tonumber(v) end end;rows[#rows+1]={e=e,a=h.currenthealth,b=h.maxhealth,d=p:GetDistanceSqToInst(e),id=id} end end;table.sort(rows,function(a,b)return a.d==b.d and (a.e.GUID or 0)<(b.e.GUID or 0) or a.d<b.d end);while #rows>24 do table.remove(rows) end;if not _mq_local and TK_SHARE_SERVER and TK_SHARE_SERVER.sendEntities then TK_SHARE_SERVER:sendEntities(p.userid,rows) end;local list={};for _,r in ipairs(rows) do if r.id and r.id>0 then list[#list+1]=string.format('%d,%.3f,%.3f;',r.id,r.a,r.b) end end;return #list>0 and table.concat(list) or (#rows>0 and 'error:network-id' or 'none')]=])
  end;Q.mobhpRemote=ok;if not ok then note('HP: адресный канал недоступен; только локальные данные') end
 end
 local idcache=setmetatable({},{__mode='k'})
 local function getid(e)
  local id=idcache[e];if id then return id end
  id=netid(e);if id then idcache[e]=id end;return id
 end
 local function hp(e,checked)
  if not checked and not healthEntity(e) then return end
  local a,b=readActualHP(e,true)
  if a then Q.mobhpLocalAt=GetTime();return a,b end
  if TheWorld.ismastersim or not hpCurrent() or not acceptHP() then return end
  local now=GetTime()
  local ref=refdata[e];local goodref=ref and refat and now-refat<=3.7
  if received and now-received<=3.7 and (not refat or now-refat>3.7 or received>=refat) and (not goodref or received>=refat) then local id=getid(e);local d=id and remotely[id];if d then return healthpair(d[1],d[2]) end end
  if goodref then return healthpair(ref[1],ref[2]) end
 end
 Q.mobhpReadActual=function(e) if not hpCurrent() or not healthEntity(e) then return end;return hp(e,true) end
 local LIMIT,RADIUS=48,35
 local function playerEntity(e)
  return e==p or (e and (e.isplayer==true or type(e.userid)=="string" and e.userid~="" or type(e.HasTag)=="function" and e:HasTag("player")))
 end
 local function safeTarget(t)
  if type(t)~="table" or type(t.IsValid)~="function" then return nil end
  local ok,yes=pcall(t.IsValid,t);return ok and yes and t or nil
 end
 local function targetsPlayer(e)
  local c=e.components and e.components.combat
  if c then return not not playerEntity(safeTarget(c.target)) end
  local cr=e.replica and e.replica.combat
  if cr and type(cr.GetTarget)=="function" then
   local ok,t=pcall(cr.GetTarget,cr);if ok then return not not playerEntity(safeTarget(t)) end
  end
  return false
 end
 local function projected(e,height,sw,sh)
  if not e.Transform or type(e.Transform.GetWorldPosition)~="function" then return end
  local good,x,y,z=pcall(e.Transform.GetWorldPosition,e.Transform)
  if not good or not finite(x) or not finite(y) or not finite(z) then return end
  local ok,sx,sy=pcall(TheSim.GetScreenPos,TheSim,x,y+height,z)
  if not ok or not finite(sx) or not finite(sy) then return end
  if sx>=0 and sx<=sw and sy>=0 and sy<=sh then return sx,sy end
  -- If the body is visible, retain the label at the edge instead of losing it
  -- when its head crosses the screen boundary during camera movement.
  local yes,bx,by=pcall(TheSim.GetScreenPos,TheSim,x,y+.5,z)
  if yes and finite(bx) and finite(by) and bx>=0 and bx<=sw and by>=0 and by<=sh then
   return math.max(0,math.min(sw,sx)),math.max(0,math.min(sh,sy))
  end
 end
 local bars=Q.mobhpBars;local lastSample=-1;local pool={};Q.mobhpPool=pool
 local function visibility(o,v)
  if o.visible~=v then o.visible=v;if v then o.w:Show() else o.w:Hide() end end
 end
 local function release(id,o)
  visibility(o,false);bars[id]=nil;o.e=nil;o.cur=nil;o.max=nil;o.v=nil;o.tail=nil;o.goal=nil;o.last=nil;o.mode=nil;o.color=nil;o.sx=nil;o.sy=nil;o.drawnV=nil;o.drawnTail=nil;o.birth=nil;o.flashAt=nil;o.heal=nil;o.lightR=nil;o.lightG=nil;o.lightB=nil;o.lightA=nil;o.lightF=nil;o.lightHeal=nil;o.lastActual=nil;o.lastMax=nil;o.damageAt=nil;o.actualTarget=nil;o.epicBuild=nil
  if #pool<LIMIT then pool[#pool+1]=o else kill(o.w) end
 end
 local function scanTargets()
  if not hpCurrent() then retireHP();return end
  local found={}
  local sw,sh=TheSim:GetScreenSize();local battle=tonumber(rawget(_G,"MQ18_HP_VISIBILITY"))==2
  for _,e in ipairs(entities(RADIUS)) do
   if healthEntity(e) then
    local a,b=hp(e,true)
    if a and b and a>0 and b>0 then
     local onscreen=projected(e,2.8,sw,sh)~=nil
     local priority=(onscreen and 0 or 4)+(playerEntity(e) and 0 or battle and targetsPlayer(e) and 1 or 2)
     found[#found+1]={e=e,d=p:GetDistanceSqToInst(e),a=a,b=b,priority=priority}
    end
   end
  end
  table.sort(found,function(a,b) if a.priority~=b.priority then return a.priority<b.priority end;return a.d==b.d and (a.e.GUID or 0)<(b.e.GUID or 0) or a.d<b.d end);while #found>LIMIT do table.remove(found) end
  local seen={}
  for _,v in ipairs(found) do seen[v.e.GUID]=v.e end
  -- Release absent entities first. Pool stays capped at LIMIT, avoiding widget
  -- allocation churn when mobs move across the discovery radius or respawn.
  for id,o in pairs(bars) do if seen[id]~=o.e then release(id,o) end end
  for _,v in ipairs(found) do
   local e=v.e;local id=e.GUID;local o=bars[id]
   if not o then
    o=table.remove(pool) or newbar();bars[id]=o;o.e=e;o.cur=v.a;o.max=v.b
    o.boss=healthBoss(e);o.player=not not playerEntity(e);o.height=o.boss and 4 or 2.8
    if o.boss and type(e.GetPhysicsRadius)=='function' then local ok,r=pcall(e.GetPhysicsRadius,e,0);if ok and type(r)=='number' then o.height=math.max(3,math.min(5.5,2.1+r)) end end
    o.width=o.boss and 128 or 88;o.barheight=o.boss and 10 or 7
    o.style=nil;o.mode=nil;worldLayout(o,hpStyle(false),tonumber(rawget(_G,'MQ18_HP_MODE')) or 1)
    o.w:Hide();o.visible=false;o.birth=GetTime()
   else o.cur,o.max=v.a,v.b end
  end
 end
 local hpVisibility,lastVisibility=1,nil
 local function updateFrame(dt)
  if not hpCurrent() then retireHP();return end
  local modal=rawget(_G,'TK41_UI_MODAL');if modal and modal(p) then for _,o in pairs(bars) do visibility(o,false) end;return end
  local now=GetTime();dt=math.min(.1,math.max(0,tonumber(dt) or .016))
  local a1=1-math.exp(-dt*17);local healStep=1-math.exp(-dt*13);local a2=1-math.exp(-dt*6)
  local sw,sh=TheSim:GetScreenSize();local scale=math.min(sw/1280,sh/720)
  if scale<=0 then return end
  local sample=now-lastSample>=.05;if sample then lastSample=now end
  local mode=tonumber(rawget(_G,'MQ18_HP_MODE')) or 1
  local creatureStyle=hpStyle(false)
  hpVisibility=tonumber(rawget(_G,'MQ18_HP_VISIBILITY')) or 1
  if hpVisibility~=2 then hpVisibility=1 end
  local changedVisibility=hpVisibility~=lastVisibility;lastVisibility=hpVisibility
  local sampleTarget=sample or changedVisibility
  Q.mobhpBossLink=nil
  for id,o in pairs(bars) do
   local e=o.e
   local style=o.boss and Q.boss and 7 or creatureStyle
   if not e or not e:IsValid() then release(id,o)
   else
    if sample then
     local cur,max=hp(e)
     if cur and max and max>0 then o.cur,o.max=cur,max else o.cur=nil end
    end
    -- World coordinates and camera projection are sampled every UI frame;
    -- no interpolation of screen position (avoids lag behind a moving camera).
    if not o.cur or o.cur<=0 or not o.max or o.max<=0 then visibility(o,false)
    else
     local goal=math.max(0,math.min(1,o.cur/o.max))
     if o.lastActual and o.lastMax==o.max and o.cur<o.lastActual then o.damageAt=now end
     o.lastActual,o.lastMax=o.cur,o.max
     if (hpVisibility==2 or style==10) and (sampleTarget or o.actualTarget==nil) then o.actualTarget=targetsPlayer(e) end
     local eligible=hpVisibility==1 or o.player or o.actualTarget==true
     local big=Q.boss
     local bigID;if o.boss and big then if big.source=='remote' then bigID=getid(e) else bigID=id end end
     if o.boss and big and big.prefab==e.prefab and bigID and big.id==tostring(bigID) and now-(big.last or 0)<=7 then
      Q.mobhpBossLink={id=big.id,e=e};eligible=false
     end
     if not o.v then o.v=goal;o.tail=goal;o.goal=goal;o.hold=0 end
     if goal<o.goal then o.tail=math.max(o.tail,o.v,o.goal);o.hold=now+.21;o.flashAt=now;o.heal=false
     elseif goal>o.goal then o.tail=o.v;o.hold=now;o.flashAt=now;o.heal=true end
     o.goal=goal;o.v=o.v+(goal-o.v)*(o.heal and healStep or a1)
     if o.heal then o.tail=o.v elseif now>=o.hold then o.tail=o.tail+(goal-o.tail)*a2 end
     if math.abs(o.v-goal)<.0005 then o.v=goal end
     o.tail=math.max(o.v,o.tail);if math.abs(o.tail-goal)<.0005 then o.tail=goal end
     local sx,sy
     if eligible then sx,sy=projected(e,o.height,sw,sh) end
     if sx and sy then
      local marginX=math.min(sw/2,style==10 and ((o.boss and 128 or 88)*.5+13)*scale or (o.width or 112)*scale*.55)
      local marginY=math.min(sh/2,((style==9 or style==10) and 33 or 24)*scale)
      sx=math.max(marginX,math.min(sw-marginX,sx));sy=math.max(marginY,math.min(sh-marginY,sy))
      local px,py=(sx-sw/2)/scale,(sy-sh/2)/scale
      -- A stationary target needs no redundant widget transform.
      if o.sx~=px or o.sy~=py then o.sx,o.sy=px,py;o.w:SetPosition(px,py,0) end
      worldLayout(o,style,mode)
      local width,height=o.width,o.barheight
      if style==6 then heartsPaint(o,goal,o.tail) elseif style==9 then local r,g,b=styleColor(style,e.prefab,o.player,goal<=.25,goal);paintCrystals(o,o.v,o.tail,r,g,b) elseif style~=8 then
      if not o.drawnV or math.abs(o.drawnV-o.v)*width>=.10 or (o.v==goal and o.drawnV~=o.v) then
       o.drawnV=o.v;rect(o.fill,width*o.v,height,-width/2+width*o.v/2,0)
       rect(o.shine,width*o.v,math.max(1,height*.20),-width/2+width*o.v/2,height*.30)
      end
      if not o.drawnTail or math.abs(o.drawnTail-o.tail)*width>=.10 or (o.tail==goal and o.drawnTail~=o.tail) then o.drawnTail=o.tail;rect(o.trailImage,width*o.tail,height,-width/2+width*o.tail/2,0) end
      local col=o.player and 1 or goal<=.25 and 2 or o.boss and 3 or 4
      if o.color~=col then o.color=col
       if style==1 then if col==2 then o.edge:SetTint(.98,.42,.23,.95);o.label:SetColour(1,.83,.62,1) else o.edge:SetTint(o.player and .47 or .78,o.player and .68 or .56,o.player and .72 or .29,.92);o.label:SetColour(1,.95,.81,1) end end
      end
      if (style==7 or style==10 and o.boss) and (sample or o.epicBuild==nil) then o.epicBuild=actualBuild(e) or false end
      local r,g,b=styleColor(style,e.prefab,o.player,goal<=.25,goal,o.epicBuild or nil,o.actualTarget);if style==1 and o.boss and goal>.25 then r,g,b=.67,.17,.12 end
      vitalLight(o,now,r,g,b)
      end
      if mode~=3 or style==8 then
       local str=mode==2 and (math.floor(goal*100+.5)..'%') or (hpnum(o.cur)..'/'..hpnum(o.max))
       if o.last~=str then o.last=str;o.label:SetString(str);o.labelShadow:SetString(str) end
      end
      visibility(o,not not eligible)
     else visibility(o,false) end
    end
   end
  end
 end
 -- Separate slow discovery from frame-synchronous rendering.
 function root:OnUpdate(dt)
  local ok,err=pcall(updateFrame,dt)
  if not ok then
   retireHP()
   local report=rawget(_G,'TK_REPORT');if report then report('mobhp',err) else note(tostring(err)) end
  end
 end
 scanTargets()
 if type(root.StartUpdating)=='function' then
  root:StartUpdating();tick('mobhpTask',.32,scanTargets)
 else
  -- Conservative fallback for stripped-down clients; one bounded task,
  -- still substantially faster than the old 20 Hz coordinate update.
  local nextscan=0
  tick('mobhpTask',1/60,function() local now=GetTime();if now>=nextscan then nextscan=now+.32;scanTargets() end;root:OnUpdate(1/60) end)
 end
 shareFlag('mobhp',true)
 if not TheWorld.ismastersim and not p._tkApplyingShare and (not p._tkPopup27 or not admin) then local f=rawget(_G,'TK_REQUEST_HP');if f then f() end end
 note('Mob health enabled')
elseif k=='damage' then
Q.handlers=Q.handlers or {};Q.handlers.damage=nil
cancel(Q,'damageanim');if Q.damageroot and Q.damageroot.StopUpdating then Q.damageroot:StopUpdating() end;kill(Q.damageroot);Q.damageroot=nil;Q.damagepop=nil
remote([=[if p._mq5damage then p:RemoveEventCallback('onhitother',p._mq5damage);p._mq5damage=nil end]=])
if not on then note('Damage Numbers off');return end
hook()
local root=p.HUD:AddChild(require('widgets/widget')('DamageNumbers'));root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_MIDDLE);root:SetScaleMode(SCALEMODE_PROPORTIONAL);root:SetPosition(0,0,0);root:SetClickable(false);Q.damageroot=root;Q.damagepop={}
Q.handlers.damage=function(m)
local id,amount=m:match('^(%d+),([%d%.]+)$');if not amount then return end
local n=tonumber(amount);if not finite(n) or n<=0 then return end
local idnum=tonumber(id);local now=GetTime()
for _,pop in ipairs(Q.damagepop) do
 if pop.id==idnum and now-pop.start<.13 then pop.amount=pop.amount+n;pop.w:SetString(string.format('-%.0f',pop.amount));return end
end
if #Q.damagepop>=8 then kill(table.remove(Q.damagepop,1).w) end
local w=text(root,n>=100 and 42 or 34,string.format('-%.0f',n));w:SetColour(1,.73,.32,1);w:Hide()
Q.damagepop[#Q.damagepop+1]={w=w,id=idnum,amount=n,start=now,x=0,y=45,dx=(#Q.damagepop%3-1)*18}
if root.StartUpdating and not root._tkAnimating then root._tkAnimating=true;root:StartUpdating() end
end
local function renderDamage()
if Q.damageroot~=root or ThePlayer~=p then return end
local modal=rawget(_G,'TK41_UI_MODAL');if modal and modal(p) then
 for i=#Q.damagepop,1,-1 do local v=Q.damagepop[i];if GetTime()-v.start>=.85 then kill(v.w);table.remove(Q.damagepop,i) else v.w:Hide() end end
 if #Q.damagepop==0 and root._tkAnimating and root.StopUpdating then root._tkAnimating=false;root:StopUpdating() end
 return
end
local occludes=rawget(_G,'TK42_HUD_OCCLUDES')
if #Q.damagepop==0 then if root._tkAnimating and root.StopUpdating then root._tkAnimating=false;root:StopUpdating() end;return end
local W,H=TheSim:GetScreenSize();local scale=math.min(W/1280,H/720);if scale<=0 then return end
for i=#Q.damagepop,1,-1 do
local v=Q.damagepop[i];local t=GetTime()-v.start
if t>=.85 then kill(v.w);table.remove(Q.damagepop,i)
else
local target=v.target;v.projected=false
if (not target or not target:IsValid()) and GetTime()>=(v.nextscan or 0) then
 v.nextscan=GetTime()+.25
 local x,y,z=p.Transform:GetWorldPosition()
 for _,e in ipairs(TheSim:FindEntities(x,y,z,30,nil,{'INLIMBO','FX'})) do if netid(e)==v.id then target=e;v.target=e;break end end
end
if target and target:IsValid() then
v.projected=false;local x,y,z=target.Transform:GetWorldPosition()
local ok,sx,sy=pcall(function() return TheSim:GetScreenPos(x,y+1.5,z) end)
if ok and finite(sx) and finite(sy) and sx>=0 and sx<=W and sy>=0 and sy<=H then
v.projected=true;v.x=math.max(-W/(2*scale)+55,math.min(W/(2*scale)-55,(sx-W/2)/scale))
v.y=math.max(-H/(2*scale)+70,math.min(H/(2*scale)-110,(sy-H/2)/scale))
end
end
if v.projected and not (occludes and occludes(p,v.x*scale+W/2,v.y*scale+H/2,W,H,40*scale,48*scale)) then
 local u=math.max(0,math.min(1,t/.85));local rise=54*(1-(1-u)^2)
 local fade=math.max(0,math.min(1,(.85-t)/.25));fade=fade*fade*(3-2*fade)
 local pop=1+.17*math.sin(math.pi*math.min(1,t/.20))
 v.w:Show();v.w:SetPosition(v.x+v.dx,v.y+rise,0);v.w:SetColour(1,.75,.30,fade)
 if v.w.SetScale and (not v.drawScale or math.abs(v.drawScale-pop)>=.01 or pop==1 and v.drawScale~=1) then v.drawScale=pop;v.w:SetScale(pop) end
else v.w:Hide() end
end
end
end
-- Frame-driven damage floats; fallback remains for stripped mobile widgets.
if type(root.StartUpdating)=='function' then
 root.OnUpdate=function() local ok,e=pcall(renderDamage);if not ok then if root.StopUpdating then root:StopUpdating() end;cancel(Q,'damageanim');local r=rawget(_G,'TK_REPORT');if r then r('damage',e) end end end
 tick('damageanim',.5,function() if not root.inst:IsValid() then cancel(Q,'damageanim') end end)
else tick('damageanim',1/60,renderDamage) end
remote([=[p._mq5damage=function(_,d) local n=d and d.damageresolved;local t=d and (d.redirected or d.target);if t and type(n)=='number' and n>0 then local id;if _mq_local then id=t.GUID elseif t.Network and type(t.Network.GetNetworkID)=='function' then local ok,v=pcall(t.Network.GetNetworkID,t.Network);if ok then id=tonumber(v) end end;if id and id>0 then TK_SERVER_DATA('M5X:damage:'..id..','..string.format('%.1f',n)) end end end;p:ListenForEvent('onhitother',p._mq5damage)]=])
elseif k=='fuel' then
cancel(Q,'fueltask')
if not on then note('Auto Fuel off');return end
-- Use the ordinary inventory action, never create fuel or modify percentages.
local lamps={lantern=true};local fuels={lightbulb=1,fireflies=2}
local last=0
tick('fueltask',.25,function()
if GetTime()-last<4 then return end
local pc,inv=actionready();if not pc then return end
local lamp=inv:GetEquippedItem(EQUIPSLOTS.HANDS);if not lamp or not lamps[lamp.prefab] then return end
local function fuelPercent()
 if not lamp:IsValid() then return nil end
 local f=lamp.components and lamp.components.fueled
 if f and f.GetPercent then return f:GetPercent()*100 end
 local ii=lamp.replica and lamp.replica.inventoryitem;local c=ii and ii.classified
 if c and c.percentused then return c.percentused:value() end
end
local n=fuelPercent()
if not finite(n) or n>20 or n<0 or GetTime()-last<4 then return end
local best,rank
local function scan(items) for _,i in pairs(items or {}) do local r=fuels[i.prefab];if r and i:IsValid() and (not rank or r<rank) then best,rank=i,r end end end
scan(inv:GetItems());local bag=inv:GetOverflowContainer();if bag then scan(bag:GetItems()) end
if best then
local a=pc:GetItemUseAction(best,lamp)
if a and a.target==lamp and (a.action==ACTIONS.ADDFUEL or a.action==ACTIONS.ADDWETFUEL) then
 last=GetTime()
 local function count()
  if not best:IsValid() then return 0 end
  local st=best.replica and best.replica.stackable;return st and st.StackSize and st:StackSize() or 1
 end
 local before=count();local sent=false
 if pc.ismastersim and p.components.inventory and p.components.inventory.ControllerUseItemOnItemFromInvTile then p.components.inventory:ControllerUseItemOnItemFromInvTile(lamp,best,a.action.code,a.action.mod_name);sent=true
 elseif not pc.ismastersim and RPC and RPC.ControllerUseItemOnItemFromInvTile then SendRPCToServer(RPC.ControllerUseItemOnItemFromInvTile,a.action.code,lamp,best,a.action.mod_name);sent=true end
 local hold=rawget(_G,'TK_HOLD_ACK')
 if sent and hold then
  hold(p,'fuel',{world=TheWorld,hud=p.HUD,deadline=last+4},function()
   if not lamp:IsValid() then return true end
   local pct=fuelPercent();return finite(pct) and pct>n and count()<before
  end)
 end
end
end
end)
elseif k=='buff' or k=='fire' or k=='ride' then
local key='_mq4'..k;local task='_mq5'..k
Q.handlers=Q.handlers or {};Q.handlers[k]=nil
cancel(Q,k..'vis');kill(Q[k]);Q[k]=nil;kill(Q[k..'root']);Q[k..'root']=nil;p[key]=nil
if not on then server(task,1,'M5X:'..k..':');note(k..' off');return end
hook()
local root=p.HUD:AddChild(require('widgets/widget')('Toolkit'..k..'Anchor'));root:SetHAnchor(ANCHOR_LEFT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0);root:SetClickable(false);Q[k..'root']=root
local w=root:AddChild(require('widgets/widget')('Toolkit'..k));Q[k]=w
local ys={fire=-180,ride=-300,buff=-420};w:SetPosition(145,ys[k],0);w:SetClickable(false);local mark=rawget(_G,'TK_HUD_MARK');if mark then mark(w) end;local anchorfn=rawget(_G,'TK_HUD_ANCHOR');if anchorfn then anchorfn(root) end
-- Native icon medallions, each one local/remote confirmed timer.
local med=rawget(_G,'TK44_MEDALLION');local icons={fire='torch',ride='saddle_basic',buff='jellybeans'}
local rows={}
for j=1,3 do
 local holder=w:AddChild(require('widgets/widget')('TimerSigil'..j));holder:SetClickable(false)
 if med then med(holder,0,15,62) end
 local ico=icon(holder,icons[k],0,15,37,false)
 local n=text(holder,17,'');n:SetPosition(0,-39,0);n:SetColour(.97,.92,.79,1)
 if n.SetRegionSize then n:SetRegionSize(80,23);n:SetHAlign(ANCHOR_MIDDLE) end
 local value=text(holder,25,'--',NUMBERFONT or CHATFONT);value:SetPosition(0,-19,0);value:SetColour(1,.9,.64,1)
 rows[j]={root=holder,ico=ico,name=n,value=value}
end
local function timefmt(n)
if not n or n<0 then return '--:--' end
n=math.ceil(n);return string.format('%d:%02d',math.floor(n/60),n%60)
end
local present=false;local last=GetTime();local received=false;local entries={};local count=0;local lastN=nil
local function pretty(n)
local names=STRINGS.NAMES;local v=names[n:upper()] or n:gsub('^buff_',''):gsub('_',' ')
local cut=0;local chars=0
for i in v:gmatch('()[%z\1-\127\194-\244]') do chars=chars+1;if chars==15 then cut=i-1;break end end
return cut>0 and (v:sub(1,cut)..'…') or v
end
local function redraw()
 if present and GetTime()-last>8 then present=false end
 local dt=GetTime()-last;local n=present and math.min(3,#entries) or 0
 if n~=lastN then
  lastN=n;w._tkWidth=math.max(82,n*84);w._tkHeight=91;for j,row in ipairs(rows) do row.root:SetPosition((j-(n+1)/2)*84,0,0) end
 end
 for j,row in ipairs(rows) do
  local v=present and entries[j]
  if v then
   if row.prefab~=v.prefab then row.prefab=v.prefab;row.ico(v.prefab or icons[k]) end
   local nam=k=='ride' and 'Бифало' or pretty(v.prefab)
   if j==3 and count>3 then nam=nam..' +'..(count-3) end
   if row.lastName~=nam then row.lastName=nam;if row.name.SetTruncatedString then row.name:SetTruncatedString(nam,80,24,true) else row.name:SetString(nam) end end
   local t=v.state=='paused' and v.seconds or math.max(0,v.seconds-dt)
   local value=(v.state=='paused' and '~' or '')..timefmt(t)
   if row.lastValue~=value then row.lastValue=value;row.value:SetString(value) end
   row.root:Show()
  else row.root:Hide() end
 end
 visible(w,present)
end
Q.handlers[k]=function(m)
received=true;last=GetTime();entries={};count=0
if m:sub(1,6)=='error:' then local r=rawget(_G,'TK_REPORT');if r then r(k,m:sub(7)) else note(m) end;present=false
elseif m=='none' or m=='' then present=false
else
 for n,sec,state in m:gmatch('([^|;]+)|([%-%d%.]+)|([^;]+);') do
  local seconds=tonumber(sec);if finite(seconds) and seconds>=0 then count=count+1;if #entries<3 then entries[#entries+1]={prefab=n,name=k=='ride' and '' or pretty(n)..' ',seconds=seconds,state=state} end end
 end
 present=#entries>0
end
redraw()
end
register(w,key);visible(w,false)
tick(k..'vis',.25,redraw)
local scan
if k=='ride' then scan=[=[
local r=p.components.rider;local m=r and r:GetMount()
if not m or m.prefab~='beefalo' then return 'none' end
if not m._bucktask then return 'none' end;local n=GetTaskRemaining(m._bucktask);if type(n)~='number' or n<0 then return 'none' end
return string.format('beefalo|%.0f|live;',n)
]=]
elseif k=='fire' then scan=[=[
local inv=p.components.inventory;local out={}
local function add(e)
local f=e and e.components and e.components.fueled
if not f or type(f.currentfuel)~='number' or f.currentfuel<=0 then return end
local rate=f.rate or 1;if f.rate_modifiers and f.rate_modifiers.Get then local v=f.rate_modifiers:Get();if type(v)=='number' then rate=rate*v end end
if rate<=0 then return end
out[#out+1]=string.format('%s|%.0f|%s;',e.prefab,f.currentfuel/rate,f.consuming and 'live' or 'paused')
end
local allowed={lantern=true,torch=true,minerhat=true,pumpkin_lantern=true, lighter=true,nightstick=true}
local seen={}
if inv then for _,slot in ipairs({EQUIPSLOTS.HANDS,EQUIPSLOTS.HEAD}) do local e=inv:GetEquippedItem(slot);if e and allowed[e.prefab] and not seen[e] then seen[e]=true;add(e) end end end
local x,y,z=p.Transform:GetWorldPosition();local best,dist
local fires={campfire=true,firepit=true,coldfire=true,coldfirepit=true,lantern=true,pumpkin_lantern=true}
for _,e in ipairs(TheSim:FindEntities(x,y,z,8,nil,{'INLIMBO'})) do local f=e.components and e.components.fueled;if fires[e.prefab] and f and f.consuming and not seen[e] then local d=p:GetDistanceSqToInst(e);if not dist or d<dist then best,dist=e,d end end end
if best then add(best) end
return #out>0 and table.concat(out) or 'none'
]=]
else scan=[=[
local d=p.components.debuffable;if not d then return 'none' end
local out={}
for name,v in pairs(d.debuffs or {}) do
local e=v.inst;local t=e and e.components.timer
if t then
local n
for key in pairs(t.timers or {}) do local sec=t:GetTimeLeft(key);if sec and sec>=0 and (not n or sec>n) then n=sec end end
if n then out[#out+1]=string.format('%s|%.0f|live;',e.prefab or name,n) end
end
end
table.sort(out);return #out>0 and table.concat(out) or 'none'
]=] end
server(task,1,'M5X:'..k..':',scan)
p:DoTaskInTime(6,function() if Q[k]==w and not received then local r=rawget(_G,'TK_REPORT');if r then r(k,'Нет ответа сервера') else note(k..': no server data') end end end)
else error('Unknown feature '..tostring(k)) end
note(k..' enabled')
end
return apply
]====]
local f,e=loadstring(s)
if not f then Networking_SystemMessage(tostring(e));return end
local function patchMover(body)
local function swap(a,b)
local result,n=body:gsub(a,function() return b end,1)
if n~=1 then return false end
body=result;return true
end
if not swap("local PRETTY = {",'local PRETTY = {\n["_mq4menu"]="Меню Toolkit",["_mq4blueprint"]="План базы",["_mq4kitchen"]="Умная кухня",["_mq4warehouse"]="Умный склад",["_mq4beef2"]="Бифало",["_mq4cook2"]="Казан",["_mq4fire"]="Горение",["_mq4buff"]="Эффекты",["_mq4ride"]="Езда верхом",["_mq4locallocalburn"]="Таймер света",["_mq4localday"]="Сутки",["_mq4localgather"]="Автосбор",["_mq4farmtill"]="Вспашка",["_mq4farmfarm"]="Автоогород",["_mq4farmcrop"]="План посадки",["_mq4farmsmartpot"]="Подбор рецептов",["_mq4farmbook"]="Рецепты Варли",["_mq4auto_speed"]="Скорость",["_mq4auto_fishing"]="Рыбалка",["_mq4auto_heal"]="Автолечение",') then return nil end
if not swap("local ALLOW_PREFIX = {","local ALLOW_PREFIX = {\n_mq4menu=true,_mq4kitchen=true,_mq4warehouse=true,_mq4beef2=true,_mq4cook2=true,_mq4fire=true,_mq4buff=true,_mq4ride=true,_mq4locallocalburn=true,_mq4localday=true,_mq4localgather=true,_mq4farmtill=true,_mq4farmfarm=true,_mq4farmcrop=true,_mq4farmsmartpot=true,_mq4farmbook=true,_mq4auto_speed=true,_mq4auto_fishing=true,_mq4auto_heal=true,") then return nil end
if not swap("if not P then return out end",[==[
if not P then return out end
-- Direct registration, bypass the original button-like filter.
add("_mq4menu",P._mq4menu,true)
add("_mq4kitchen",P._mq4kitchen,true)
add("_mq4warehouse",P._mq4warehouse,true)
add("_mq4ground",P._mq4ground,true)
add("_mq4events",P._mq4events,true)
add("_mq4statusplus",P._mq4statusplus,true)
add("_mq4minimap",P._mq4minimap,true)
add("_mq4zoom",P._mq4zoom,true)
add("_mq4buildgrid",P._mq4buildgrid,true)
add("_mq4blueprint",P._mq4blueprint,true)
add("_mq4quickcraft",P._mq4quickcraft,true)
add("_mq4beef2", P._mq4beef2, true)
add("_mq4cook2", P._mq4cook2, true)
add("_mq4fire",P._mq4fire,true)
add("_mq4buff",P._mq4buff,true)
add("_mq4ride",P._mq4ride,true)
add("_mq4locallocalburn",P._mq4locallocalburn,true)
add("_mq4localday",P._mq4localday,true)
add("_mq4localgather",P._mq4localgather,true)
add("_mq4farmtill",P._mq4farmtill,true)
add("_mq4farmfarm",P._mq4farmfarm,true)
add("_mq4farmcrop",P._mq4farmcrop,true)
add("_mq4farmsmartpot",P._mq4farmsmartpot,true)
add("_mq4farmbook",P._mq4farmbook,true)
add("_mq4auto_speed",P._mq4auto_speed,true)
add("_mq4auto_fishing",P._mq4auto_fishing,true)
add("_mq4auto_heal",P._mq4auto_heal,true)
]==]) then return nil end
if not swap("self.targets = collect%({ includeChat = false }%)",[==[
local qp=rawget(_G,"ThePlayer")
if qp then for _,key in ipairs({"_mq4warehouse","_mq4ground","_mq4events","_mq4statusplus","_mq4minimap","_mq4zoom","_mq4buildgrid","_mq4blueprint","_mq4quickcraft","_mq4beef2","_mq4cook2","_mq4fire","_mq4buff","_mq4ride","_mq4locallocalburn","_mq4localday","_mq4localgather","_mq4farmtill","_mq4farmfarm","_mq4farmcrop","_mq4farmsmartpot","_mq4farmbook","_mq4auto_speed","_mq4auto_fishing","_mq4auto_heal"}) do local w=qp[key];if w and w.inst and w.inst:IsValid() then w:Show() end end end
self.targets = collect({ includeChat = false })
]==]) then return nil end
if not swap("local tt = tintTargetOf%(w%)%s+if tt then%s+h%.tintTarget = tt",[==[
local tt = (not label:match("^_mq4")) and tintTargetOf(w) or nil
if tt then
h.tintTarget = tt]==]) then return nil end
if not swap("if BP%._base%.OnDestroy then BP%._base%.OnDestroy%(self%) end",[==[
local qp=rawget(_G,"ThePlayer")
if qp then for _,key in ipairs({"_mq4warehouse","_mq4ground","_mq4events","_mq4statusplus","_mq4minimap","_mq4zoom","_mq4buildgrid","_mq4blueprint","_mq4quickcraft","_mq4beef2","_mq4cook2","_mq4fire","_mq4buff","_mq4ride","_mq4locallocalburn","_mq4localday","_mq4localgather","_mq4farmtill","_mq4farmfarm","_mq4farmcrop","_mq4farmsmartpot","_mq4farmbook","_mq4auto_speed","_mq4auto_fishing","_mq4auto_heal"}) do local w=qp[key];if w and w.inst and w.inst:IsValid() and not w._mq4present then w:Hide() end end end
if BP._base.OnDestroy then BP._base.OnDestroy(self) end]==]) then return nil end
-- Translate displayed labels only. Never rename internal button keys.
local labels={
 ['"BUTTON PLACER  ·  DRAG HERE"']='"НАСТРОЙКА КНОПОК"',
 ['"Scanning..."']='"Поиск..."',
 ['"Step: 25 px"']='"Шаг: 25"',
 ['"Step: "']='"Шаг: "',
 ['"Reset", function() self:ResetCurrent()']='"Сброс", function() self:ResetCurrent()',
 ['"Save", function() self:SavePos()']='"Сохранить", function() self:SavePos()',
 ['"Close", function() self:DismissChat()']='"Закрыть", function() self:DismissChat()',
 ['"Rescan", function() self:Rescan()']='"Обновить", function() self:Rescan()',
 ['"Apply all", function()']='"Применить", function()',
 ['"Chat: off"']='"Чат: выкл"',
 ['"Chat: ON"']='"Чат: вкл"',
 ['"Nothing selected."']='"Ничего не выбрано."',
 ['"Could not reset this widget."']='"Не удалось сбросить."',
 ['"No HUD buttons found"']='"Нет кнопок HUD"',
 ['"Run button commands first, then Rescan."']='"Запусти команды, затем обнови."',
 ['"Could not resize this widget."']='"Не удалось изменить размер."',
 ['"Could not move this widget."']='"Не удалось переместить."',
 ['"Widget gone — tap Rescan."']='"Кнопка исчезла. Обнови список."',
 ['"Widget is no longer available. Tap Rescan."']='"Кнопка недоступна. Обнови список."',
 ['"Saving positions + apply snippet..."']='"Сохранение..."',
 ['"Local: %.1f, %.1f%s"']='"Позиция: %.1f, %.1f%s"',
 ['"  [saved]"']='"  [сохранено]"',
 ['"Screen ≈ %s , %s"']='"Экран ≈ %s , %s"',
 ['"Rescan: "']='"Кнопок: "',
 ['"No saved position for "']='"Нет сохранённой позиции: "',
 ['" (size reset)."']='" (размер сброшен)."',
 ['"Positions apply on the next macro run (8.2) or restart."']='"Позиции применятся при запуске макроса."',
 ['"Tap Save again; check mw_macro write perms."']='"Повтори сохранение."',
}
for a,b in pairs(labels) do
 local pos=1
 while true do
  local x,y=body:find(a,pos,true);if not x then break end
  body=body:sub(1,x-1)..b..body:sub(y+1);pos=x+#b
 end
end
-- Only the placer's own colours; keep drag logic, position keys and controls.
local paint={
 {"b:SetTint(.055, .075, .095, alpha or .52)","b:SetTint(.09, .16, .13, alpha or .90)"},
 {"UICOLOURS.GOLD_SELECTED[1], UICOLOURS.GOLD_SELECTED[2], UICOLOURS.GOLD_SELECTED[3], 1",".96, .91, .78, 1"},
 {"self.slHandle:SetTint(1, .82, .18, 1)","self.slHandle:SetTint(.85, .72, .43, 1)"},
}
for _,pair in ipairs(paint) do
 local pos=1
 while true do local x,y=body:find(pair[1],pos,true);if not x then break end;body=body:sub(1,x-1)..pair[2]..body:sub(y+1);pos=x+#pair[2] end
end
return body
end
rawset(_G,"MQ4_PATCH_MOVER",patchMover)
local externalBase="https://raw.githubusercontent.com/jarlini69420-bit/Read-only-Public-Clipboard-/main/"
local function getExternal(filename,cacheKey,cb)
 local player=ThePlayer;local done=false
 local function finish(data)
  if done then return end;done=true
  if ThePlayer==player then cb(data) end
 end
 local function cached(nextfn)
  TheSim:GetPersistentString("mw_off_"..cacheKey,function(ok,index)
   local n,len,h=tostring(ok and index or ""):match("^(%d+)|(%d+)|(%x+)")
   n,len=tonumber(n),tonumber(len)
   if not n or n<1 or n>20 or not len or len>600000 then nextfn();return end
   local parts={}
   local function step(i)
    if done then return end
    if i>n then local data=table.concat(parts);local hash=5381;for k=1,#data do hash=(hash*33+data:byte(k))%4294967296 end
     if #data==len and string.format("%08x",hash)==h then finish(data) else nextfn() end;return end
    TheSim:GetPersistentString("mw_off_"..cacheKey.."_"..i,function(yes,value) if not yes or not value then nextfn();return end;parts[i]=value;step(i+1) end)
   end
   step(1)
  end)
 end
 local function net()
  if done then return end
  TheSim:QueryServer(externalBase..filename,function(a,b,code) if done then return end;if b and type(a)=="string" and (not code or code==200) then finish(a) else cached(function() finish(nil) end) end end,"GET")
 end
 TheSim:GetPersistentString("mw_off_mode",function(ok,m) if ok and m and m:sub(1,1)=="1" then cached(net) else net() end end)
 if player then player:DoTaskInTime(12,function() if not done then cached(function() finish(nil) end) end end);player:DoTaskInTime(18,function() if not done then finish(nil) end end) end
end
local function installExternal()
 rawset(_G,"MW_TB",externalBase)
 rawset(_G,"TK_OPEN_MOVER",function()
  if rawget(_G,"MW_BP_OPENING") or rawget(_G,"MW_BP_SCREEN") then return end
  rawset(_G,"MW_BP_OPENING",true);local player=ThePlayer
  getExternal("btnplacer.lua","bp",function(body)
   rawset(_G,"MW_BP_OPENING",false)
   if not body then Networking_SystemMessage("Toolkit: редактор HUD не загрузился");return end
   if ThePlayer~=player or TheFrontEnd:GetActiveScreen()~=player.HUD then return end
   local patched=patchMover(body)
   if not patched then Networking_SystemMessage("Toolkit: внешний редактор изменился");return end
   local edit=rawget(_G,"TK_LAYOUT_EDITOR_READY");if edit then edit() end
   local ok,e=pcall(function() assert(loadstring(patched))() end);if not ok then Networking_SystemMessage("Toolkit: "..tostring(e)) end
  end)
 end)
 rawset(_G,"TK_OPEN_ADVANCED",function()
  getExternal("commandscreen.lua","cs",function(body)
   if not body then Networking_SystemMessage("Toolkit: внешний каталог не загрузился");return end
   local ok,e=pcall(function() assert(loadstring(body))() end);if not ok then Networking_SystemMessage("Toolkit: "..tostring(e)) end
  end)
 end)
 -- Existing shortcut macros can still reopen the native menu.
 rawset(_G,"MW_L",function(u)
  if not u then local open=rawget(_G,"TK_OPEN_NATIVE");if open then open() end;return end
  -- Only existing external tool entrypoints, never arbitrary downloads here.
  if u==externalBase.."btnplacer.lua" then local f=rawget(_G,"TK_OPEN_MOVER");if f then f() end
  elseif u==externalBase.."commandscreen.lua" then local f=rawget(_G,"TK_OPEN_ADVANCED");if f then f() end end
 end)
end
local function installMenuButton(p)
 if not p or not p.HUD then return end
 if p._mq4menuroot and p._mq4menuroot.inst and p._mq4menuroot.inst:IsValid() then p._mq4menuroot:Kill() end
 local W=require("widgets/widget");local B=require("widgets/imagebutton");local T=require("widgets/text")
 local root=p.HUD:AddChild(W("ToolkitMenuAnchor"));root:SetHAnchor(ANCHOR_RIGHT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0);p._mq4menuroot=root
 local w=root:AddChild(W("ToolkitMenuButton"));w:SetPosition(-72,-112,0);w.MW_bs=1;w._tkHud=true;w._mq4present=true;p._mq4menu=w
 local maker=rawget(_G,"TK_MAKE_BUTTON");local b=maker and maker(w,108,70,"gold") or w:AddChild(B("images/global.xml","square.tex","square.tex","square.tex"));local fixed=rawget(_G,"TK_FIX_BUTTON");if fixed then fixed(b,108,70) end
 local tint=rawget(_G,"TK_HUD_TINT");if tint then if b._tkNativeTexture then tint(w,b.image,1,1,1,.95,"button") else tint(w,b.image,.78,.62,.37,.98,"button") end end
 local t=b:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,25,"Toolkit"));t:SetColour(.17,.11,.06,1);t:SetClickable(false)
 b:SetOnClick(function()
  if rawget(_G,"MW_BP_SCREEN") or TheFrontEnd:GetActiveScreen()~=p.HUD then return end
  local open=rawget(_G,"TK_OPEN_NATIVE");if open then open() else Networking_SystemMessage("Toolkit: запусти установку 4.2") end
 end)
 TheSim:GetPersistentString("mw_bp_pos",function(ok,data)
  if not ok or not data or p._mq4menu~=w or not w.inst:IsValid() then return end
  for l in data:gmatch("[^\n]+") do local n,x,y=l:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$");if n=="_mq4menu" and tonumber(x) and tonumber(y) then w:SetPosition(tonumber(x),tonumber(y),0);break end end
 end)
 TheSim:GetPersistentString("mw_bp_mult",function(ok,data)
  if not ok or not data or p._mq4menu~=w or not w.inst:IsValid() then return end
  for l in data:gmatch("[^\n]+") do local n,v=l:match("^([^=]+)=([%d%.]+)$");if n=="_mq4menu" and tonumber(v) then local m=math.max(.5,math.min(2.5,tonumber(v)));w.MW_mult=m;w:SetScale(m,m,m);break end end
 end)
end
local TK_SHARE_SOURCE=[======[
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
]======]
local function installTransport(p,apply)
 local world,hud,generation=TheWorld,p.HUD,p._tkLaunchGeneration
 local function current() return ThePlayer==p and p:IsValid() and p.HUD==hud and TheWorld==world and p._tkLaunchGeneration==generation end
 local NS="DST_Toolkit_23";local HPNS="DST_Toolkit_HP26"
 rawset(_G,"TK_SHARE_SERVER_SOURCE",TK_SHARE_SOURCE)
 local init=TK_SHARE_SOURCE
 if TheSim and type(TheSim.ZipAndEncodeString)=="function" then
  local ok,packed=pcall(TheSim.ZipAndEncodeString,TheSim,TK_SHARE_SOURCE)
  if ok and type(packed)=="string" and #packed<#TK_SHARE_SOURCE then
   init="local _tk_ok,_tk_src=pcall(TheSim.DecodeAndUnzipString,TheSim,"..string.format("%q",packed)..");if _tk_ok and type(_tk_src)=='string' then local _tk_f=loadstring(_tk_src);if _tk_f then _tk_f() end end"
  end
 end
 rawset(_G,"TK_SHARE_SERVER_INIT",init)
 p._tkShared=p._tkShared or {};p._tkShareAuto=p._tkShareAuto or {};p._tkShareSuppress=p._tkShareSuppress or {};p._tkHPHandshake=false;p._tkServerReady=false
 rawset(_G,"TK_REQUEST_HP",nil);p._tkRequestGeneration=nil
 local function enabled(key)
  local q=p._mq4 or {};return key=="mobhp" and q.mobhpTask~=nil or key=="boss" and q.boss and q.boss.inst and q.boss.inst:IsValid() and q.anim~=nil
 end
 rawset(_G,"TK_RECEIVE_HP26",function(...)
  if not current() then return end
  local q=p._mq4;local fn=q and q.handlers and q.handlers.hp26
  if fn then pcall(fn,...) end
 end)
 rawset(_G,"TK_RECEIVE_PACKET",function(message)
  if not current() or type(message)~="string" or #message>8192 then return end
  local seq,part,parts,data=message:match("^TK28M:(%d+):(%d+):(%d+):(.*)$")
  if seq then
   seq,part,parts=tonumber(seq),tonumber(part),tonumber(parts)
   if part<1 or parts<1 or part>parts or parts>6 or #data>220 then return end
   local q=p._tk28Assembly
   if not q or q.seq~=seq then
    if q and seq<q.seq and GetTime()-q.at<3.7 then return end
    q={seq=seq,parts=parts,n=0,data={},at=GetTime()};p._tk28Assembly=q
   end
   if q.parts~=parts or q.data[part] then return end
   q.data[part]=data;q.n=q.n+1
   if q.n==parts then
    local payload=table.concat(q.data)
    local f=rawget(_G,"TK_LOCAL_DATA");if f then pcall(f,"M5X:mobhp:"..payload) end
   end
   return
  end
  local direct=message:match("^TK28DIRECT:(%a+)$")
  if direct=="mobhp" or direct=="boss" then p._tk28Ack=p._tk28Ack or {};p._tk28Ack[direct]=true;return end
  if message=="TKREADY:27" then
   p._tk27Ready=true;p._tkServerReady=true
   for k,v in pairs(p._tk28Direct or {}) do if v and not (p._tk28Ack and p._tk28Ack[k]) then direct28(p,k,false);p._tk28Direct[k]=nil end end
   return
  end
  local scan=message:match("^TKSCAN27:(%d+)$");if scan then p._tk27ServerCount=tonumber(scan);return end
  if message=="TKREADY:26" then p._tkServerReady=true;return end
  local ver=message:match("^TKPROTO:(%d+)$");ver=tonumber(ver)
  if ver==25 or ver==26 or ver==27 then
   if ver==26 then p._tkServerReady=true elseif ver==27 then p._tk27Ready=true;p._tkServerReady=true end
   if ver>(p._tkHPProtocol or 23) then p._tkHPProtocol=ver;if p.DoTaskInTime then p:DoTaskInTime(1.2,function() if current() then local f=rawget(_G,"TK_REQUEST_HP");if f then f() end end end) end end
   return
  end
  local key,value=message:match("^TKSHARE:(%a+):([01])$")
  if key=="mobhp" or key=="boss" then
   p._tkHPHandshake=true;local on=value=="1";local old=p._tkShared[key];p._tkShared[key]=on
   if on and not p._tkShareSuppress[key] and not enabled(key) then
    p._tkApplyingShare=true;local ok,e=pcall(apply,key,true);p._tkApplyingShare=nil
    if ok and enabled(key) then p._tkShareAuto[key]=true else if not ok then Networking_SystemMessage("Toolkit HP: "..tostring(e)) end end
   elseif not on then
    local admin=TheWorld.ismastersim; if not admin and TheNet and type(TheNet.GetIsServerAdmin)=="function" then local ok,v=pcall(TheNet.GetIsServerAdmin,TheNet);admin=ok and v end
    -- A host on/off cycle is not a guest's explicit decision to opt in again.
    if admin then p._tkShareSuppress[key]=nil end
    if key=="mobhp" and p._mq4 and p._mq4.handlers and p._mq4.handlers.mobhp and not admin then p._mq4.handlers.mobhp("none");if p._mq4.handlers.hp26Clear then p._mq4.handlers.hp26Clear() end;p._mq4.mobhpDataAt=nil end
    if p._tkShareAuto[key] then p._tkApplyingShare=true;pcall(apply,key,false);p._tkApplyingShare=nil;p._tkShareAuto[key]=nil end
   end
   return
  end
  local route=rawget(_G,"TK_LOCAL_DATA");if route then pcall(route,message) end
 end)
 local native=installHP27Control(p)
 if native and not TheWorld.ismastersim then
  local generation=p._tk27Generation;local function subscribe() if current() and p._tk27Generation==generation and not p._tk27Ready then local f=rawget(_G,"TK27_HP_CONTROL");if f then f("hello") end end end
  rawset(_G,"TK_REQUEST_HP",subscribe)
  p:DoTaskInTime(1,subscribe);p:DoTaskInTime(4,subscribe);p:DoTaskInTime(10,subscribe)
 end
 if type(AddModRPCHandler)~="function" or type(AddClientModRPCHandler)~="function" then
  -- Even an older mobile build without named RPC must stop the legacy
  -- broadcast tasks belonging to this player; never fall back to chat.
  local cleanup=[=[for _,key in ipairs({'_bossTask','_bs','_mq5food','_mq5buff','_mq5fire','_mq5ride','_tk40world','_tkMobHP'}) do if p[key] then p[key]:Cancel();p[key]=nil end end;if p._mq5damage then p:RemoveEventCallback('onhitother',p._mq5damage);p._mq5damage=nil end]=]
  if TheWorld and TheWorld.ismastersim then pcall(function() assert(loadstring(TK_SHARE_SOURCE))();assert(loadstring("local p=ThePlayer;"..cleanup))() end)
  elseif not native and TheNet and type(TheNet.GetIsServerAdmin)=="function" and type(TheNet.SendRemoteExecute)=="function" then
   local ok,allowed=pcall(TheNet.GetIsServerAdmin,TheNet);local uid=p.userid
   if (not uid or uid=="") and type(TheNet.GetUserID)=="function" then local yes,v=pcall(TheNet.GetUserID,TheNet);if yes then uid=v end end
   if ok and allowed and type(uid)=="string" and uid~="" then local x,y,z=p.Transform:GetWorldPosition();pcall(sendRemoteProgram,p,"local uid="..string.format("%q",uid)..";local p;for _,v in ipairs(AllPlayers or {}) do if v.userid==uid then p=v;break end end;if not p then local v=ConsoleCommandPlayer();if v and v.userid==uid then p=v end end;if not p or not p:IsValid() then return end;"..cleanup) end
  end
  return false
 end
 -- Register the new isolated namespace separately; legacy Data remains intact.
 if not (CLIENT_MOD_RPC and CLIENT_MOD_RPC[HPNS] and CLIENT_MOD_RPC[HPNS].Snapshot) then
  AddClientModRPCHandler(HPNS,"Snapshot",function(...) local f=rawget(_G,"TK_RECEIVE_HP26");if f then f(...) end end)
 end
 -- Same registration order and names on both endpoints; actual network sender is supplied by the game.
 if not (MOD_RPC and MOD_RPC[NS] and MOD_RPC[NS].Subscribe) then
  AddModRPCHandler(NS,"Subscribe",function(player,version)local svc=rawget(_G,"TK_SHARE_SERVER");if svc then svc:subscribe(player,version) end end)
 end
 if not (CLIENT_MOD_RPC and CLIENT_MOD_RPC[NS] and CLIENT_MOD_RPC[NS].Data) then
  AddClientModRPCHandler(NS,"Data",function(message)local f=rawget(_G,"TK_RECEIVE_PACKET");if f then f(message) end end)
 end
 local stopOld=[=[local h=rawget(_G,"TK_SHARE_SERVER");if h and h.owner==p then h:setFlag(p,'mobhp',false);h:setFlag(p,'boss',false) end;for _,key in ipairs({'_bossTask','_bs','_mq5food','_mq5buff','_mq5fire','_mq5ride','_tk40world','_tkMobHP'}) do if p[key] then p[key]:Cancel();p[key]=nil end end;if p._mq5damage then p:RemoveEventCallback('onhitother',p._mq5damage);p._mq5damage=nil end]=]
 if TheWorld and TheWorld.ismastersim then
  assert(loadstring(TK_SHARE_SOURCE))()
  assert(loadstring("local p=ThePlayer;"..stopOld))()
 else
  local allowed=false;if TheNet and type(TheNet.GetIsServerAdmin)=="function" then local ok,v=pcall(TheNet.GetIsServerAdmin,TheNet);allowed=ok and v end
  if not native and allowed and TheNet and TheNet.SendRemoteExecute then
   local uid=p.userid
   if (not uid or uid=="") and type(TheNet.GetUserID)=="function" then local ok,v=pcall(TheNet.GetUserID,TheNet);if ok then uid=v end end
   if type(uid)=="string" and uid~="" then
    local x,y,z=p.Transform:GetWorldPosition()
    local code="local uid="..string.format("%q",uid)..";local p;for _,v in ipairs(AllPlayers or {}) do if v.userid==uid then p=v;break end end;if not p then local v=ConsoleCommandPlayer();if v and v.userid==uid then p=v end end;if not p or not p:IsValid() then return end;"..stopOld..";"..init..";local r=CLIENT_MOD_RPC and CLIENT_MOD_RPC.DST_Toolkit_23 and CLIENT_MOD_RPC.DST_Toolkit_23.Data;if r and SendModRPCToClient then pcall(SendModRPCToClient,r,uid,'TKREADY:26') end"
    pcall(sendRemoteProgram,p,code)
   end
  end
  if native then return true end
  -- Standard mod RPC subscription only for a client which has run Toolkit.
  local lastRequest=-100;local subscription={};p._tkRequestGeneration=subscription
  local function subscribe(force)
   if not current() or p._tkRequestGeneration~=subscription or (not force and p._tkHPHandshake) or GetTime()-lastRequest<1 then return end
   local r=MOD_RPC and MOD_RPC[NS] and MOD_RPC[NS].Subscribe
   if r and type(SendModRPCToServer)=="function" then lastRequest=GetTime();pcall(SendModRPCToServer,r,p._tkHPProtocol or 23) end
  end
  rawset(_G,"TK_REQUEST_HP",function() subscribe(true) end)
  p._tkHPProtocol=nil
  if p.DoTaskInTime then
   -- Bounded retries handle an RPC registration race; no repeating messages on unmodded servers.
   p:DoTaskInTime(1,function()subscribe(false)end)
   p:DoTaskInTime(4,function()subscribe(false)end)
   p:DoTaskInTime(12,function()subscribe(false)end)
  else subscribe(false) end
 end
 return true
end
-- Compact iPhone safe-zone HUD. All enabled automation keeps running:
-- only the owned widget's parent is hidden, never its task, HP or radius.
-- Real native HUD focus detection. The mobile crafting panel is a HUD child,
-- not a different FrontEnd screen: checking GetActiveScreen alone missed it.
local function nativeGet(obj,key)
 local t=type(obj);if t~="table" and t~="userdata" then return nil end
 local ok,v=pcall(function()return obj[key] end);if ok then return v end
end
local function nativeModal(p)
 if not p or not p.HUD then return true end
 local fe=rawget(_G,"TheFrontEnd")
 if fe and fe.GetActiveScreen and fe:GetActiveScreen()~=p.HUD then return true end
 if rawget(_G,"MW_BP_SCREEN") then return true end
 local hud=p.HUD;local c=hud.controls
 local function flag(v) return v==true or v==1 end
 local function yes(obj,key)
  local fn=nativeGet(obj,key);if type(fn)=="function" then local ok,v=pcall(fn,obj);return ok and flag(v) end
  return false
 end
 if flag(nativeGet(hud,"serverpaused")) or nativeGet(fe,"textProcessorWidget") then return true end
 if yes(hud,"HasInputFocus") or yes(hud,"IsCraftingOpen") or yes(hud,"IsControllerCraftingOpen") or yes(hud,"IsControllerInventoryOpen") or yes(hud,"IsCommandWheelOpen") or yes(hud,"IsSpellWheelOpen") or yes(hud,"IsUpgradeModuleWidgetInputFocus") or yes(hud,"IsPauseScreenOpen") or yes(hud,"IsMapScreenOpen") or yes(hud,"IsChatInputScreenOpen") or yes(hud,"IsConsoleScreenOpen") or yes(hud,"IsStatusScreenOpen") or yes(hud,"IsItemManagerScreenOpen") or yes(hud,"IsWardrobeScreenOpen") or yes(hud,"IsGroomerScreenOpen") or yes(hud,"IsPlayerInfoPopUpOpen") or yes(hud,"IsPlayerAvatarPopUpOpen") or yes(hud,"IsVoteOpen") or yes(hud,"IsControllerVoteOpen") then return true end
 if c then
  local m=c.craftingmenu or c.crafttabs
  if flag(nativeGet(m,"is_open")) or yes(m,"IsCraftingOpen") then return true end
  if flag(nativeGet(c.inv,"open")) or flag(nativeGet(c.commandwheel,"isopen")) or yes(c.commandwheel,"IsOpen") or yes(c.spellwheel,"IsOpen") then return true end
 end
 return false
end
local function uiModal(p)
 if nativeModal(p) then return true end
 return not not (p._mqkitchen and p._mqkitchen.options or p._mq7 and p._mq7.farmoptions or p._tkQuickCraft and p._tkQuickCraft.open)
end
-- Coordinates are in the real screen basis (origin bottom-left), not an
-- imagined fixed HUD resolution. Suppress rather than move entity HP.
local function hudOccludes(p,sx,sy,sw,sh,halfW,halfH)
 if sw<=0 or sh<=0 then return true end
 local x,y=sx/sw,sy/sh;local u,v=(halfW or 35)/sw,(halfH or 15)/sh
 local function hits(l,b,r,t) return x+u>l and x-u<r and y+v>b and y-v<t end
 local q=p and p._tkPhone
 local native=q and q.nativeBoxes or {{0,0,1,.185},{0,.865,.31,1},{.58,.80,1,1},{0,.185,.235,.56},{.78,.20,1,.78}}
 for _,b in ipairs(native) do if hits(b[1],b[2],b[3],b[4]) then return true end end
 for _,b in ipairs(q and q.boxes or {}) do if hits(b[1],b[2],b[3],b[4]) then return true end end
 return false
end
local function installPhoneLayout(p)
 local S={mode="smart",selected=nil,group=1,old=setmetatable({},{__mode="k"}),badges={},badgesOn=true,hidden={},boxes={},visible={}};p._tkPhone=S
 rawset(_G,"TK43_NATIVE_MODAL",nativeModal);rawset(_G,"TK41_UI_MODAL",uiModal);rawset(_G,"TK42_HUD_OCCLUDES",hudOccludes)
 local W=require("widgets/widget");local B=require("widgets/imagebutton");local T=require("widgets/text");local Screen=require("widgets/screen");local I=require("widgets/image")
 local modeKeys={
 {"speed","_mq4auto_speed","Скорость","cane",1,ANCHOR_RIGHT,ANCHOR_TOP,184,62},
 {"heal","_mq4auto_heal","Автолечение","perogies",1,ANCHOR_RIGHT,ANCHOR_TOP,184,62},
 {"beef","_mq4beef2","Бифало","beef_bell",1,ANCHOR_MIDDLE,ANCHOR_TOP,336,108},
 {"ride","_mq4ride","Время езды","saddle_basic",1,ANCHOR_LEFT,ANCHOR_TOP,84,94},
 {"gather","_mq4localgather","Автосбор","backpack",2,ANCHOR_RIGHT,ANCHOR_TOP,150,100},
 {"fishing","_mq4auto_fishing","Рыбалка","fishingrod",2,ANCHOR_RIGHT,ANCHOR_TOP,310,84},
 {"warehouse","_mq4warehouse","Склад","treasurechest",2,ANCHOR_RIGHT,ANCHOR_TOP,270,178},
 {"ground","_mq4ground","Предметы рядом","flint",2,ANCHOR_LEFT,ANCHOR_TOP,100,100},
 {"quickcraft","_mq4quickcraft","Быстрый крафт","axe",2,ANCHOR_LEFT,ANCHOR_TOP,96,100},
 {"farm","_mq4farmfarm","Посадка и уход","seeds",3,ANCHOR_LEFT,ANCHOR_MIDDLE,285,192},
 {"till","_mq4farmtill","Вспашка","farm_hoe",3,ANCHOR_LEFT,ANCHOR_MIDDLE,290,118},
 {"crop","_mq4farmcrop","Гид огорода","gardeneerhat",3,ANCHOR_LEFT,ANCHOR_TOP,402,140},
 {"buildgrid","_mq4buildgrid","Сетка стройки","hammer",3,ANCHOR_MIDDLE,ANCHOR_TOP,220,70},
 {"blueprint","_mq4blueprint","Фермы и база","farm_plow_item",3,ANCHOR_MIDDLE,ANCHOR_TOP,350,310},
 {"kitchen","_mq4kitchen","Умная кухня","cookpot",4,ANCHOR_LEFT,ANCHOR_TOP,254,144},
 {"localburn","_mq4locallocalburn","Остаток света","minerhat",5,ANCHOR_RIGHT,ANCHOR_TOP,144,54},
 {"day","_mq4localday","Время суток","pocketwatch_recall",5,ANCHOR_RIGHT,ANCHOR_TOP,144,50},
 {"fire","_mq4fire","Горение","torch",5,ANCHOR_LEFT,ANCHOR_TOP,252,94},
 {"buff","_mq4buff","Эффекты","jellybeans",5,ANCHOR_LEFT,ANCHOR_TOP,252,94},
 {"events","_mq4events","События мира","pocketwatch_recall",5,ANCHOR_MIDDLE,ANCHOR_TOP,282,174},
 {"statusplus","_mq4statusplus","Расширенный статус","heatrock",5,ANCHOR_RIGHT,ANCHOR_TOP,326,88},
 {"minimap","_mq4minimap","Миникарта","mapscroll",6,ANCHOR_MIDDLE,ANCHOR_TOP,164,164},
 {"zoom","_mq4zoom","Зум камеры","compass",6,ANCHOR_RIGHT,ANCHOR_BOTTOM,185,82},
 }
 local passiveOrder={"statusplus","beef","ride","localburn","fire","buff","day","events","crop"}
 local passive={minimap=true};for _,key in ipairs(passiveOrder) do passive[key]=true end
 local groupNames={"Бой","Добыча","Огород","Кухня","Инфо","Карта"}
 local byKey,byFeature={},{};for _,r in ipairs(modeKeys) do byKey[r[2]]=r;byFeature[r[1]]=r end
 local menuSpec={"menu","_mq4menu","Toolkit","gears",0,ANCHOR_RIGHT,ANCHOR_TOP,108,70}
 local function valid(w)
  local inst=nativeGet(w,"inst");local f=nativeGet(inst,"IsValid")
  if type(f)~="function" then return false end;local ok,v=pcall(f,inst);return ok and v==true
 end
 local function finite(v)return type(v)=="number" and v==v and math.abs(v)<math.huge end
 local function xy(w,method)
  local f=nativeGet(w,method);if type(f)~="function" then return nil end
  local ok,v,y=pcall(f,w);if not ok then return nil end
  local x;if type(v)=="number" then x=v else x,y=nativeGet(v,"x"),nativeGet(v,"y") end
  if finite(x) and finite(y) then return x,y end
 end
 local function pos(w)local x,y=xy(w,"GetPosition");return x or tonumber(nativeGet(w,"x")) or 0,y or tonumber(nativeGet(w,"y")) or 0 end
 local function remember(w,r)
  if not S.old[w] then local x,y=pos(w);S.old[w]={x=x,y=y,scale=w.MW_mult or 1,h=r[6],v=r[7],root=w.parent,key=r[2]} end
  return S.old[w]
 end
 local fades=setmetatable({},{__mode="k"})
 local function endFade(root)
  if fades[root] then fades[root]=nil;if valid(root) and root.SetFadeAlpha then pcall(root.SetFadeAlpha,root,1)end end
 end
 local function rootvis(root,on)
  if not valid(root) then return end
  root._tkPhoneHidden=not on
  local shown=root.shown;if shown==nil then shown=root.visible end
  if root._tkPhoneVisible~=on or shown~=nil and shown~=on then
   root._tkPhoneVisible=on
   if on then root:Show()
    if S.fadeAvailable and type(root.SetFadeAlpha)=="function" then local ok=pcall(root.SetFadeAlpha,root,.62);if ok then fades[root]=0 end end
   else endFade(root);root:Hide() end
  end
 end
 local function animateFades(dt)
  dt=math.max(0,math.min(.15,tonumber(dt) or .025))
  for root,age in pairs(fades)do
   if not valid(root) or root._tkPhoneHidden then endFade(root) else
    age=age+dt;local f=math.min(1,age/.15);local ok=pcall(root.SetFadeAlpha,root,.62+.38*(1-(1-f)^3))
    if not ok or f>=1 then fades[root]=nil else fades[root]=age end
   end
  end
 end
 local function restore(w,r)
  local o=S.old[w]
  if not o or not valid(w) or not valid(o.root) then return end
  endFade(o.root);o.root:SetHAnchor(o.h);o.root:SetVAnchor(o.v);o.root._tkPhoneHidden=nil;o.root._tkPhoneVisible=nil
  w:SetPosition(o.x,o.y,0);w.MW_mult=o.scale;w:SetScale(o.scale,o.scale,o.scale);S.old[w]=nil
 end
 local function restoreAll()
  for w,o in pairs(S.old) do if valid(w) then restore(w,byKey[o.key] or menuSpec) else S.old[w]=nil end end
 end
 local function geometry()
  local sw,sh=1536,710
  local ok,a,b=pcall(TheSim.GetScreenSize,TheSim);if ok and type(a)=="number" and type(b)=="number" and a>0 and b>0 then sw,sh=a,b end
  local f=math.min(sw/1280,sh/720);return sw,sh,f,sw/f
 end
 local dock=p.HUD:AddChild(W("ToolkitFieldJournalAnchor"));S.dock=dock;S.fadeAvailable=type(dock.StartUpdating)=="function"
 dock:SetHAnchor(ANCHOR_MIDDLE);dock:SetVAnchor(ANCHOR_TOP);dock:SetScaleMode(SCALEMODE_PROPORTIONAL);dock:SetPosition(0,0,0);dock:SetClickable(true)
 local bar=dock:AddChild(W("FieldJournalBar"));bar:SetClickable(true)
 local make=rawget(_G,"TK_MAKE_BUTTON");local bind=rawget(_G,"MQ4_ICON_BIND");local fix=rawget(_G,"TK_FIX_BUTTON");local color=rawget(_G,"TK_BUTTON_COLOUR");local frame=rawget(_G,"TK_DRAW_FRAME")
 local function label(parent,x,y,s,size,col,wid)
  local t=parent:AddChild(T(CHATFONT or NUMBERFONT,size or 24,s));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(unpack(col or {.99,.94,.80,1}))
  if wid and t.SetRegionSize then t:SetRegionSize(wid,(size or 24)+15);t:SetHAlign(ANCHOR_MIDDLE) end
  return t
 end
 local function btn(parent,x,y,ww,hh,s,fn,kind,size)
  local b=make and make(parent,ww,hh,kind or "gold") or parent:AddChild(B("images/global.xml","square.tex","square.tex","square.tex"))
  if fix then fix(b,ww,hh) end;b:SetPosition(x,y,0);b:SetOnClick(fn)
  local t=label(b,0,0,s,size or 25,(kind==nil or kind=="gold") and {.17,.10,.045,1} or {.99,.94,.80,1},ww-8)
  return b,t
 end
 local refresh,openPicker,saveHidden
 local workKeys={kitchen=true,warehouse=true,farm=true,blueprint=true,till=true,quickcraft=true,ground=true,gather=true,speed=true,heal=true,fishing=true,buildgrid=true,zoom=true}
 local core={{"kitchen","Кухня"},{"warehouse","Склад"},{"farm","Огород"},{"blueprint","Планы"},{"gather","Сбор"},{"till","Вспашка"},{"quickcraft","Крафт"},{"ground","Предметы"}}
 local shortNames={};for _,v in ipairs(core)do shortNames[v[1]]=v[2] end
 S.quickSlots={"kitchen","warehouse","farm","blueprint"}
 local function validSlots(list)
  if type(list)~="table" or #list~=4 then return false end
  local seen={};for i=1,4 do local key=list[i];if not shortNames[key] or seen[key] then return false end;seen[key]=true end
  return true
 end
 rawset(_G,"TK_GET_QUICK_SLOTS",function()
  if p._tkPhone~=S then return nil end
  return {S.quickSlots[1],S.quickSlots[2],S.quickSlots[3],S.quickSlots[4]}
 end)
 rawset(_G,"TK_SET_QUICK_SLOTS",function(list)
  if p._tkPhone~=S or ThePlayer~=p or not validSlots(list) then return false end
  S.quickSlots={list[1],list[2],list[3],list[4]};S.quickEdited=true
  TheSim:SetPersistentString("tk_quick_slots_1",table.concat(S.quickSlots,","),false)
  if refresh then refresh() end;return true
 end)
 TheSim:GetPersistentString("tk_quick_slots_1",function(ok,data)
  if p._tkPhone~=S or S.quickEdited or not ok or type(data)~="string" then return end
  local list={};for key in data:gmatch("[^,]+")do list[#list+1]=key end
  if validSlots(list) then S.quickSlots=list;if refresh then refresh() end end
 end)
 local function hidePlan(old)
  local q=p._tkBlueprint
  if old=="_mq4blueprint" and q and q.hidePreview then q.hidePreview() end
 end
 local function dismiss(k)
  if p._tkPhone~=S or ThePlayer~=p or nativeModal(p) or S.selected~=k then return false end
  local r=byKey[k];if not r then return false end
  S.lastWork=r[1];S.selected=nil;hidePlan(k);refresh();return true
 end
 rawset(_G,"TK_CLOSE_TOOL_PANEL",function(key)local r=byFeature[key];return r and dismiss(r[2]) or false end)
 local function select(k)
  if not byKey[k] or not valid(p[k]) then return end
  if rawget(_G,"TK_HUD_HIDDEN") then local h=rawget(_G,"TK_SET_HIDDEN");if h then h(false,true) end end
  if S.hidden[k] then S.hidden[k]=nil;S.hiddenTouched=S.hiddenTouched or {};S.hiddenTouched[k]=true;if saveHidden then saveHidden() end end
  if passive[byKey[k][1]] then S.priority=k else
   if S.selected~=k then hidePlan(S.selected) end
   S.selected=k;if workKeys[byKey[k][1]] then S.lastWork=byKey[k][1] end
  end
  S.group=byKey[k][5];refresh()
 end
 local function menu(group) if not uiModal(p) then local f=rawget(_G,"TK_OPEN_NATIVE");if f then f(group) end end end
 local med=rawget(_G,"TK44_MEDALLION")
 local menuBtn=make and make(bar,70,70,"round") or bar:AddChild(B("images/global.xml","square.tex","square.tex","square.tex"))
 if fix then fix(menuBtn,70,70) else menuBtn.image:ScaleToSize(70,70) end
 menuBtn:SetPosition(0,0,0);menuBtn:SetClickable(true)
 if color then if menuBtn._tkNativeTexture then color(menuBtn,.90,.72,.44,1) else color(menuBtn,.73,.53,.30,1) end end
 if med then med(menuBtn,0,0,64) end
 if bind then bind(menuBtn,"tk:launcher",0,7,42,"ТК") end
 local wordmark=label(menuBtn,0,-15,"TK",22,{1,.96,.78,1},52)
 if wordmark.MoveToFront then wordmark:MoveToFront() end
 menuBtn:SetOnClick(function()menu()end);if menuBtn.MoveToFront then menuBtn:MoveToFront() end
 S.toolbar={menu=menuBtn}
 local workbar=dock:AddChild(W("ToolkitWorkShortcuts"));workbar:SetClickable(true);workbar:Hide()
 S.workbar=workbar;S.workButtons={}
 local function openShortcut(key,expandedOnly)
  if p._tkPhone~=S or ThePlayer~=p or uiModal(p) or not S.workbarShown or expandedOnly and not S.workbarExpanded then return end
  local r=byFeature[key];if not r then return end
  if not valid(p[r[2]]) then local enable=rawget(_G,"TK_ENABLE_WORK");if not enable then return end;local ok=enable(key);if not ok then return end end
  local open=rawget(_G,"TK_OPEN_TOOL_PANEL")
  if open then open(key,true) end
 end
 for i=1,4 do
  local idx=i;local key=S.quickSlots[i];local b,t=btn(workbar,0,0,90,48,shortNames[key],function()openShortcut(S.workButtons[idx].key,true)end,"gold",17)
  local art=bind and bind(b,"tk:"..key,0,10,26);if art then t:SetPosition(0,-12,0) end
  S.workButtons[i]={key=key,b=b,t=t,art=art}
 end
 local recent,recentText=btn(workbar,-22,0,136,48,"Работа",function()if S.lastWork then openShortcut(S.lastWork) end end,"gold",20)
 S.recentButton=recent
 local clearRecent=btn(workbar,69,0,42,48,"X",function()
  if p._tkPhone==S and not uiModal(p) and S.workbarShown and not S.workbarExpanded then
   hidePlan(S.selected);S.selected=nil;S.lastWork=nil;refresh()
  end
 end,"round",24)
 S.clearRecent=clearRecent
 local function clearWorkbar()
  S.workbarShown=false;S.workbarExpanded=false;S.workbarBox=nil;workbar:Hide()
 end
 local pauseDot=wordmark
 local hold,holdText=btn(dock,0,0,105,46,"II Пауза",function()
  if p._tkPhone~=S or ThePlayer~=p or uiModal(p) or not S.holdShown then return end
  p._mqpause=not p._mqpause;refresh()
 end,"gold",20)
 hold:Hide();S.holdButton=hold
 local function autoBusy()
  local k=p._mqkitchen;local w=p._tkWarehouse;local f=p._mq7;local b=p._tkBlueprint;local c=p._mq6;local a=p._mq178r
  return not not (p._mqpause or k and (k.active or k.waiting) or w and (w.active or w.pending) or b and (b.running or b.pending) or f and (f.tilling or (f.farmmode or 0)>0 or f.farmPending) or c and (c.gathermode or 0)>0 or a and a.fishing and a.fishing.active)
 end
 -- Independent per-panel visibility; automation is never stopped by hiding.
 saveHidden=function()
  if not S.hiddenLoaded then return end
  local a={};for k,v in pairs(S.hidden) do if v then a[#a+1]=k end end;table.sort(a);TheSim:SetPersistentString("tk44_hidden_panels",table.concat(a,","),false)
 end
 local function setPanelHidden(k,v)
  S.hidden[k]=v or nil;S.hiddenTouched=S.hiddenTouched or {};S.hiddenTouched[k]=true;saveHidden()
 end
 TheSim:GetPersistentString("tk44_hidden_panels",function(ok,data)
  if p._tkPhone==S then
   S.hiddenLoaded=true
   for k in (ok and data or ""):gmatch("[^,]+") do if byKey[k] and not (S.hiddenTouched and S.hiddenTouched[k]) then S.hidden[k]=true end end
   if S.hiddenTouched then saveHidden() end
  end
 end)
 -- Full readable access screen, not an always-visible tiny second row.
 openPicker=function(group,food)
  if uiModal(p) then return end
  local Cl=Class(Screen,function(self)
   Screen._ctor(self,"FieldJournalPanels");self.group=group or 0;self.page=1;self.food=food;self.cells={};self.tabs={}
   local r=self:AddChild(W("FieldJournalPages"));r:SetHAnchor(ANCHOR_MIDDLE);r:SetVAnchor(ANCHOR_MIDDLE);r:SetScaleMode(SCALEMODE_PROPORTIONAL)
   if frame then frame(r,918,494) else local bg=r:AddChild(I("images/global.xml","square.tex"));bg:ScaleToSize(924,500);bg:SetTint(.34,.25,.16,1);bg:SetClickable(false) end
   label(r,-110,211,"Панели интерфейса",32,{1,.92,.72,1},650)
   btn(r,402,211,76,52,"X",function()self:Close()end,"gold",30)
   self.filterLabel=label(r,0,148,"Все включённые панели",25,{1,.92,.72,1},500)
   self.allButton=btn(r,-350,148,150,44,"Все панели",function()self.group=0;self.page=1;self.food=false;self:Redraw()end,"gold",20)
   self.prev=btn(r,-415,-115,55,43,"<",function()self.page=math.max(1,self.page-1);self:Redraw()end,"round",26)
   self.next=btn(r,415,-115,55,43,">",function()self.page=self.page+1;self:Redraw()end,"round",26)
   self.pageLabel=label(r,0,-115,"",19,{.97,.88,.71,1},160)
   for i=1,6 do
    local ix=i;local col=(i-1)%3;local row=math.floor((i-1)/3)
    local b=btn(r,-292+292*col,72-row*116,278,100,"",function()
     local v=self.cells[ix].v;if not v then return end
     local k=v[2]
     if passive[v[1]] then
      local showing=S.lastVisible and S.lastVisible[k]
      if p[k] and p[k]._mq4present==false and v[1]~="minimap" then
       setPanelHidden(k,false);select(k);self:Redraw();self.tip:SetString("Данных пока нет. Индикатор получит приоритет, когда появятся данные.");return
      end
      if S.hidden[k] or not showing then
       setPanelHidden(k,false);select(k);self:Close();return
      end
      setPanelHidden(k,true);if S.lastVisible then S.lastVisible[k]=nil end
      if S.priority==k then S.priority=nil end;self:Redraw();return
     end
     if v[1]=="kitchen" or v[1]=="warehouse" or v[1]=="blueprint" or v[1]=="ground" or v[1]=="quickcraft" then
      self:Close();local key=v[1]
      p:DoTaskInTime(0,function()if ThePlayer==p and p._tkPhone==S and not nativeModal(p) then local open=rawget(_G,"TK_OPEN_TOOL_PANEL");if open then open(key) end end end)
      return
     end
     if S.selected==k then S.selected=nil;self:Redraw();return end
     select(k);self:Close()
    end,"touch")
    if med then med(b,-86,0,78) end
    local slot=bind and bind(b,nil,-86,0,58)
    local t=label(b,29,17,"",27,{1,.95,.81,1},174)
    if t.SetRegionSize then t:SetRegionSize(174,65);if t.SetWordWrap then t:SetWordWrap(true) end end
    local st=label(b,28,-33,"Открыть",23,{.84,.93,.67,1},176)
    self.cells[i]={b=b,icon=slot,t=t,st=st}
   end
   self.tip=label(r,0,-156,"",23,{.97,.88,.71,1},860)
   btn(r,-303,-210,276,52,"Скрыть рабочую",function()hidePlan(S.selected);S.selected=nil;self:Close()end,"gold",23)
   self.menuButton=btn(r,0,-210,276,52,"Главная",function()self:Close();menu()end,"gold",26)
   btn(r,303,-210,276,52,"В ИГРУ",function()self:Close()end,"gold",26)
   self:Redraw()
  end)
  function Cl:Close() if TheFrontEnd:GetActiveScreen()==self then TheFrontEnd:PopScreen();refresh() end end
  function Cl:OnDestroy() if S.picker==self then S.picker=nil end;if Cl._base.OnDestroy then Cl._base.OnDestroy(self) end end
  function Cl:OnControl(c,down) if Cl._base.OnControl and Cl._base.OnControl(self,c,down) then return true end;if not down and c==rawget(_G,"CONTROL_CANCEL") then self:Close();return true end;return false end
  function Cl:Redraw()
   local rows={}
   for _,v in ipairs(modeKeys) do if valid(p[v[2]]) and (self.food and (v[5]==4 or v[1]=="quickcraft") or not self.food and (self.group==0 or v[5]==self.group)) then rows[#rows+1]=v end end
   local pages=math.max(1,math.ceil(#rows/6));self.page=math.min(pages,self.page or 1)
   if self.group==0 and not self.food then self.allButton:Hide();self.filterLabel:SetString("Все включённые панели") else self.allButton:Show();self.filterLabel:SetString(self.food and "Кухня" or (groupNames[self.group] or "Панели")) end
   if pages>1 then self.prev:Show();self.next:Show();self.pageLabel:Show();self.pageLabel:SetString(self.page.." / "..pages) else self.prev:Hide();self.next:Hide();self.pageLabel:Hide() end
   for j,q in ipairs(self.cells) do local v=rows[(self.page-1)*6+j];q.v=v
    if v then q.b:Show();if q.icon then q.icon("tk:"..v[1]) end;q.t:SetString(v[3]);q.st:SetString(passive[v[1]] and (S.hidden[v[2]] and "Показать" or p[v[2]]._mq4present==false and "Ждёт данных" or S.lastVisible and S.lastVisible[v[2]] and "Скрыть" or "Вывести") or v[1]=="warehouse" and p[v[2]]._mq4present==false and "Каталог" or S.selected==v[2] and "Скрыть" or "Открыть")
    else q.b:Hide() end
   end
   self.tip:SetString(#rows==0 and "Включи нужную команду в МЕНЮ Toolkit." or "Значки можно скрывать; рабочая панель открывается по нажатию.")
  end
  local sc=Cl();S.picker=sc;TheFrontEnd:PushScreen(sc);refresh()
 end
 S.openPicker=openPicker;S.selectPanel=select
 rawset(_G,"TK44_OPEN_PANELS",function()openPicker(0)end)
 -- Real screen dimensions with a bounded non-overlap layout. A read-only
 -- contextual badge and a selected interactive tool have separate lifecycles.
 local function overlap(a,b)
  return a[1]<b[3] and a[3]>b[1] and a[2]<b[4] and a[4]>b[2]
 end
 local nativeBoxes={}
 -- Screen-normalized bounds from the game's actual world-space HUD anchors.
 -- We only inspect native button names in the top band; no game widget is moved.
 local function screenBasis(sw,sh)
  local ax,ay=xy(dock,"GetWorldPosition")
  if ax and ay and ax>sw*.30 and ax<sw*.70 and ay>sh*.75 and ay<sh*1.25 then return 2*ax/sw,ay/sh end
  return 1,1
 end
 local function nativeBounds(w,sw,sh,f,ww,hh,below,minY)
  if not valid(w) or nativeGet(w,"shown")==false or nativeGet(w,"visible")==false then return nil end
  local visible=nativeGet(w,"IsVisible")
  if type(visible)=="function" then local ok,v=pcall(visible,w);if ok and v==false then return nil end end
  local wx,wy=xy(w,"GetWorldPosition");if not wx then return nil end
  local fx,fy=screenBasis(sw,sh);local x,y=wx/(sw*fx),wy/(sh*fy)
  if x<0 or x>1 or y<(minY or .74) or y>1.10 then return nil end
  local kx,ky=xy(w,"GetWorldScale")
  kx=(kx and math.abs(kx)>.10) and math.abs(kx)/fx or f
  ky=(ky and math.abs(ky)>.10) and math.abs(ky)/fy or f
  local getsize=nativeGet(w,"GetSize")
  if type(getsize)=="function" then
   local ok,u,v=pcall(getsize,w)
   if ok and type(u)~="number" then u,v=nativeGet(u,"x"),nativeGet(u,"y") end
   if ok and type(u)=="number" and type(v)=="number" and u>=20 and u<=220 and v>=20 and v<=220 then ww=math.max(ww,u);hh=math.max(hh,v) end
  end
  local hx,hy=ww*kx/sw*.5+.005,hh*ky/sh*.5+.006
  return {x-hx,y-hy-(below or 0)*ky/sh,x+hx,y+hy},x,y
 end
 local function openContainers()
  local i=p.replica and p.replica.inventory;local f=nativeGet(i,"GetOpenContainers")
  if type(f)~="function" then return {} end
  local ok,rows=pcall(f,i);if not ok or type(rows)~="table" then return {} end
  local bag;local b=nativeGet(i,"GetOverflowContainer");if type(b)=="function" then local yes,v=pcall(b,i);if yes then bag=v end end
  local found={}
  for e in pairs(rows) do local rep=nativeGet(e,"replica");local container=nativeGet(rep,"container");if container and container~=bag then found[#found+1]=e end end
  table.sort(found,function(a,b)return tostring(nativeGet(a,"GUID") or a)<tostring(nativeGet(b,"GUID") or b) end)
  return found
 end
 local function measureNative(sw,sh,f)
  local c=p.HUD and p.HUD.controls;local st=c and c.status
  local left,right=.31,.60
  local lo,hi,bottom,top=nil,nil,nil,nil
  local nativeStatus,seenStatus,coreWidths={},{},{}
  local core={stomach=true,brain=true,heart=true}
  local function statusWidget(w,kind)
   if not w or seenStatus[w] then return end;seenStatus[w]=true
   local a,cx,cy=nativeBounds(w,sw,sh,f,78,78,26,.55)
   if not a then return end
   nativeStatus[#nativeStatus+1]=a
   if core[kind] then coreWidths[#coreWidths+1]=math.max(1,(a[3]-a[1]-.010)*sw) end
   if cx>.35 and cy>.81 then lo=math.min(lo or a[1],a[1]);hi=math.max(hi or a[3],a[3]);bottom=math.min(bottom or a[2],a[2]);top=math.max(top or a[4],a[4]) end
  end
  local function statuses(container)
   if not container then return end
   for _,kind in ipairs({"stomach","brain","heart","moisturemeter","wereness","mightybadge","inspirationbadge","pethealthbadge","pethungerbadge","avengingghostbadge","abigailbadge","abigailhealthbadge","pethealth","pethunger"}) do statusWidget(nativeGet(container,kind),kind) end
   local children=nativeGet(container,"children")
   if type(children)=="table" then for k,v in pairs(children) do
    local child=(type(v)=="table" or type(v)=="userdata") and v or k
    local name=tostring(nativeGet(child,"name") or ""):lower()
    if name:find("badge",1,true) or name:find("moisture",1,true) or name:find("abigail",1,true) or name:find("status",1,true) then statusWidget(child) end
   end end
  end
  statuses(st);statuses(nativeGet(c,"secondary_status"))
  S.nativeStatusBoxes=nativeStatus
  table.sort(coreWidths)
  local median=coreWidths[math.floor((#coreWidths+1)/2)] or 76*f
  S.nativeBadgePx=math.max(62*f,math.min(96*f,median))
  if lo then right=math.max(.36,math.min(.82,lo-.005)) end
  local leftFound,pause,pauseX,pauseY=nil,nil,nil,nil
  -- Re-discover the shallow native controls tree only once per second;
  -- re-read cached widget world bounds every layout tick so moving anchors stay current.
  local function discovery()
   local seen,n,list={},0,{}
   local function visit(node,depth)
    if (type(node)~="table" and type(node)~="userdata") or seen[node] or depth>6 or n>=180 then return end
    seen[node]=true;n=n+1
    local name=tostring(nativeGet(node,"name") or ""):lower():gsub("[^a-z]","")
    if name:find("toolkit",1,true) or name:find("fieldjournal",1,true) or name:find("statusplus",1,true) then return end
    if name:find("pause",1,true) and not name:find("server",1,true) and not name:find("screen",1,true) then list[#list+1]={node,true}
    elseif name:find("map",1,true) or name:find("chat",1,true) or name:find("menu",1,true) then list[#list+1]={node,false} end
    local children=nativeGet(node,"children");if type(children)=="table" then for key,child in pairs(children) do
     visit((type(child)=="table" or type(child)=="userdata") and child or key,depth+1)
    end end
   end
   visit(c,0);S.nativeCandidates=list;S.nativeScanOwner=c;S.nativeScanAt=GetTime()+1
  end
  if not S.nativeCandidates or S.nativeScanOwner~=c or GetTime()>=(S.nativeScanAt or 0) then discovery() end
  local known={"pausebutton","pause_button","pausebtn","pause_btn","pause","mapbutton","map_button","chatbutton","chat_button","menubutton","menu_button"}
  for _,node in ipairs({c or {},p.HUD or {}}) do
   for _,key in ipairs(known) do local v=nativeGet(node,key);if v then
    local a,cx,cy=nativeBounds(v,sw,sh,f,70,72,0)
    if a and key:find("pause",1,true) and cx>.77 then pause,pauseX,pauseY=a,cx,cy
    elseif a and cx<.46 and cy>.83 then leftFound=math.max(leftFound or 0,a[3]) end
   end end
  end
  for _,entry in ipairs(S.nativeCandidates or {}) do
   local a,cx,cy=nativeBounds(entry[1],sw,sh,f,76,entry[2] and 62 or 90,0)
   if a and entry[2] and cx>.77 and cy>.80 and (not pauseX or cx>pauseX) then pause,pauseX,pauseY=a,cx,cy
   elseif a and not entry[2] and cx<.46 and cy>.83 then leftFound=math.max(leftFound or 0,a[3]) end
  end
  if leftFound then left=math.max(.16,math.min(.48,leftFound+.006)) end
  nativeBoxes={{0,0,1,.185},{0,.185,.235,.56},{.78,.20,1,.78},{0,.85,left,1}}
  -- Reserve the whole clock/hunger/pause band when no dimensions are exposed.
  if lo then nativeBoxes[#nativeBoxes+1]={right,math.max(.72,bottom),math.min(1,hi+.01),1}
  else nativeBoxes[#nativeBoxes+1]={right,.80,1,1} end
  if lo then
   -- Clock may live outside StatusDisplays; conservatively reserve its gap up to pause.
   local clockEnd=pause and pause[1] or .94
   if clockEnd>hi then nativeBoxes[#nativeBoxes+1]={hi,.80,clockEnd,1} end
  end
  if pause then nativeBoxes[#nativeBoxes+1]=pause end
  for _,b in ipairs(nativeStatus) do nativeBoxes[#nativeBoxes+1]=b end
  -- Native chest/fridge/crockpot slots are not global modal screens. They
  -- nevertheless occupy gameplay space, and the mod must never cover them.
  -- Only reserve pixels; don't change native widget position or visibility.
  local nativeContainers=nativeGet(c,"containers") or {};S.containerBoxes={}
  for _,e in ipairs(openContainers()) do
   local cw=nativeGet(nativeContainers,e);local box
   local function part(w,ww,hh)
    local a=nativeBounds(w,sw,sh,f,ww,hh,0,.18);if a then
     if not box then box=a else box[1]=math.min(box[1],a[1]);box[2]=math.min(box[2],a[2]);box[3]=math.max(box[3],a[3]);box[4]=math.max(box[4],a[4]) end
    end
   end
   local slots=nativeGet(cw,"inv");if type(slots)=="table" then for _,slot in pairs(slots) do part(slot,76,76) end end
   part(nativeGet(cw,"button"),128,60)
   local prefab=nativeGet(e,"prefab");local pot=prefab=="cookpot" or prefab=="portablecookpot" or prefab=="portablecookpot_item" or prefab=="archive_cookpot"
   if not box then part(cw,pot and 150 or 270,pot and 420 or 270) end
   if not box then
    -- Some mobile ports don't expose slot transforms. Use a conservative
    -- central reserve rather than allowing a panel over unmeasured slots.
    box=pot and {.235,.19,.44,.84} or {.38,.40,.65,.82}
   end
   S.containerBoxes[#S.containerBoxes+1]=box;nativeBoxes[#nativeBoxes+1]=box
  end
  S.nativeBoxes=nativeBoxes;S.topGap={left+.006,right-.006}
  return pause,pauseX,pauseY
 end
 -- Pixel-calibrated extra breathing room between independent readable rows.
 local function overlapPanel(a,b)
  local gap=S.gutterY or 0
  return a[1]<b[3] and a[3]>b[1] and a[2]<b[4]+gap and a[4]>b[2]-gap
 end
 local function safe(b)
  if b[1]<.015 or b[2]<.19 or b[3]>.985 or b[4]>.997 then return false end
  for _,n in ipairs(nativeBoxes) do if overlap(b,n) then return false end end
  for _,n in ipairs(S.boxes) do if overlapPanel(b,n) then return false end end
  return true
 end
 local function physicalScale(w,sw,sh,f)
  local fx,fy=screenBasis(sw,sh);local kx,ky=xy(w and w.parent,"GetWorldScale")
  return kx and math.abs(kx)>.10 and math.abs(kx)/fx or f,ky and math.abs(ky)>.10 and math.abs(ky)/fy or f
 end
 local readableSize={statusplus={62,.70,45,57},fire={62,.66,43,54},buff={62,.66,43,54},ride={62,.66,43,54},beef={66,.68,44,56},
  localburn={34,.55,36,45},day={45,.62,41,50},kitchen={47,.60,40,49}}
 local function readable(r,sw,sh,f,factor)
  factor=factor or 1
  local cfg=readableSize[r[1]];local w=p[r[2]]
  if not cfg or not valid(w) then return factor end
  local sx,sy=physicalScale(w,sw,sh,f)
  local target=math.max(cfg[3]*f,math.min(cfg[4]*f,(S.nativeBadgePx or 76*f)*cfg[2]))
  local localScale=math.max(1,math.min(2.2,target/(cfg[1]*math.min(sx,sy))))
  return localScale*factor
 end
 local function dims(r,w,size,sw,sh,f)
  local measured=nativeGet(w,"_tkVisualSize")
  local ww=tonumber(nativeGet(w,"_tkWidth")) or math.max(r[8],tonumber(nativeGet(measured,1)) or 0)
  local hh=tonumber(nativeGet(w,"_tkHeight")) or math.max(r[9],tonumber(nativeGet(measured,2)) or 0)
  if not finite(ww) or ww<=0 then ww=r[8] end;if not finite(hh) or hh<=0 then hh=r[9] end
  -- Nominal widths/heights don't include every text descender or asymmetric
  -- caption: weather's title is below the circle, timers extend below the face.
  local extra={statusplus={12,6},day={12,6},localburn={12,18},fire={12,20},buff={12,20},ride={12,20},beef={12,18},kitchen={12,8}}
  local add=extra[r[1]];if add then ww=ww+add[1];hh=hh+add[2] end
  if workKeys[r[1]] and r[1]~="blueprint" and S.selected==r[2] then hh=hh+88 end
  local sx,sy=physicalScale(w,sw,sh,f)
  -- Some mobile UI transforms multiply a local widget's scale independently
  -- of its parent. Measure the actual current world scale and normalize it
  -- by the widget's recorded multiplier as a conservative second estimate.
  local u,v=xy(w,"GetWorldScale");local fx,fy=screenBasis(sw,sh);local m=tonumber(nativeGet(w,"MW_mult"))
  if u and v and m and m>.10 and m<3 then
   sx=math.max(sx,math.abs(u)/(fx*m));sy=math.max(sy,math.abs(v)/(fy*m))
  end
  return ww*size*sx/sw*.5+.005,hh*size*sy/sh*.5+.008
 end
 local function footprint(r,w,size,x,y,sw,sh,f)
  local hx,hy=dims(r,w,size,sw,sh,f)
  return {x-hx,y-hy,x+hx,y+hy}
 end
 local function place(w,r,sw,sh,f,x,y,size,manual)
  local o=remember(w,r);local root=o.root
  if not valid(root) then return nil end
  local defaultsize=size
  if S.mode=="free" and manual then
   local saved=S.savedpos and S.savedpos[r[2]]
   if not o.positioned and saved and not o.savedApplied then w:SetPosition(saved.x,saved.y,0);o.savedApplied=true end
   local m=S.savedscale and S.savedscale[r[2]];if type(m)=="number" then size=math.max(.60,math.min(2.2,m)) end
  end
  if w.MW_mult~=size then w.MW_mult=size;w:SetScale(size,size,size) end
  local wx,wy=xy(w,"GetWorldPosition");local kx,ky=xy(root,"GetWorldScale")
  local ax,ay=xy(dock,"GetWorldPosition")
  local real=ax and ay and ax>sw*.30 and ax<sw*.70 and ay>sh*.75 and ay<sh*1.25 and wx and kx and math.abs(kx)>.10 and math.abs(ky)>.10
  local fx,fy=real and (2*ax)/sw or 1,real and ay/sh or 1
  if S.mode=="free" and manual and real then
   if not o.positioned then o.manualX,o.manualY=wx/fx/sw,wy/fy/sh end
   if o.manualX and safe(footprint(r,w,size,o.manualX,o.manualY,sw,sh,f)) then x,y=o.manualX,o.manualY end
  end
  local box=footprint(r,w,size,x,y,sw,sh,f)
  if not safe(box) and size~=defaultsize then size=defaultsize;box=footprint(r,w,size,x,y,sw,sh,f);w.MW_mult=size;w:SetScale(size,size,size) end
  if not safe(box) then return nil end
  local tx,ty=x*sw,y*sh
  if real then
   local targetx,targety=tx*fx,ty*fy
   if math.abs(wx-targetx)>3 or math.abs(wy-targety)>3 then
    local px,py=pos(w);local nx,ny=px+(targetx-wx)/kx,py+(targety-wy)/ky
    if math.abs(nx)>=5000 or math.abs(ny)>=5000 then return nil end
    w:SetPosition(nx,ny,0)
    local x2,y2=xy(w,"GetWorldPosition")
    if not x2 or math.abs(x2-targetx)>18 or math.abs(y2-targety)>18 then return nil end
   end
  else
   local lx,ly=(tx-sw/2)/f,(ty-sh)/f;local px,py=pos(w)
   if not o.positioned or math.abs(px-lx)>1 or math.abs(py-ly)>1 then
    root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_TOP);w:SetPosition(lx,ly,0)
   end
  end
  if real then
   local ax2,ay2=xy(w,"GetWorldPosition")
   if not ax2 or not ay2 then return nil end
   local actual=footprint(r,w,size,ax2/(fx*sw),ay2/(fy*sh),sw,sh,f)
   if not safe(actual) then return nil end
   box=actual
  end
  o.positioned=true;return box
 end
 local function addPanel(r,sw,sh,f,x,y,size,manual)
  local w=p[r[2]]
  if not valid(w) or not valid(w.parent) or (w._mq4present==false and r[1]~="minimap") or S.hidden[r[2]] then return false end
  if workKeys[r[1]] and r[1]~="blueprint" and S.selected==r[2] then
   if not valid(w._tkDismiss) then
    local key=r[2];w._tkDismiss=btn(w,0,0,46,40,"X",function()if S.visible[key] and not uiModal(p) then dismiss(key) end end,"round",24)
   end
   local spec=w._tkVisualSize;local ww=tonumber(type(spec)=="table" and spec[1] or w._tkWidth) or r[8];local hh=tonumber(type(spec)=="table" and spec[2] or w._tkHeight) or r[9]
   local cx,cy=ww/2-23,hh/2+22
   if w._tkDismiss._tkX~=cx or w._tkDismiss._tkY~=cy then w._tkDismiss._tkX=cx;w._tkDismiss._tkY=cy;w._tkDismiss:SetPosition(cx,cy,0) end
   w._tkDismiss:Show()
  end
  local box=place(w,r,sw,sh,f,x,y,size,manual)
  if box then S.boxes[#S.boxes+1]=box;S.panelBoxes[r[2]]=box;S.visible[r[2]]=true;return true end
  return false
 end
 -- Candidate positions are corners of the safe envelopes plus edges of
 -- already placed badges, not an expensive pixel-grid search each frame.
 local zones={{.08,.59,.33,.84},{.53,.62,.775,.82},{.314,.68,.598,.997},{.602,.57,.775,.794}}
 local function pack(r,sw,sh,f,size)
  local w=p[r[2]]
  if not valid(w) or (w._mq4present==false and r[1]~="minimap") or S.hidden[r[2]] or S.visible[r[2]] then return false end
  local hx,hy=dims(r,w,size,sw,sh,f)
  for _,z in ipairs(zones) do
   local xs,ys={z[1]+hx},{z[4]-hy}
   for _,b in ipairs(S.boxes) do
    if b[3]>=z[1] and b[3]<z[3] then xs[#xs+1]=b[3]+hx+.002 end
    if b[2]>z[2] and b[2]<=z[4] then ys[#ys+1]=b[2]-hy-(S.gutterY or 0)-.003 end
   end
   table.sort(xs);table.sort(ys,function(a,b)return a>b end)
   for _,y in ipairs(ys) do for _,x in ipairs(xs) do
    if x-hx>=z[1]-.0001 and x+hx<=z[3] and y-hy>=z[2] and y+hy<=z[4]+.0001 and safe(footprint(r,w,size,x,y,sw,sh,f)) then
     if addPanel(r,sw,sh,f,x,y,size,true) then return true end
    end
   end end
  end
  return false
 end
 local function shelf(r,sw,sh,f,size,l,right,top,bottom)
  local w=p[r[2]]
  if not valid(w) or w._mq4present==false or S.hidden[r[2]] or S.visible[r[2]] then return false end
  local hx,hy=dims(r,w,size,sw,sh,f);local y=top-hy
  if y-hy<bottom then return false end
  local xs={l+hx}
  for _,b in ipairs(S.boxes) do if b[2]<top and b[4]>y-hy and b[3]>=l and b[3]<right then xs[#xs+1]=b[3]+hx+.002 end end
  for _,b in ipairs(nativeBoxes) do if b[2]<top and b[4]>y-hy and b[3]>=l and b[3]<right then xs[#xs+1]=b[3]+hx+.002 end end
  table.sort(xs)
  for _,x in ipairs(xs) do
   if x+hx<=right+.0001 and x-hx>=l-.0001 and addPanel(r,sw,sh,f,x,y,size,true) then return true end
  end
  return false
 end
 local function savedPositions()
  local sim=TheSim;if not sim.GetPersistentString then return end
  sim:GetPersistentString("mw_bp_mult",function(ok,data)
   if not ok or p._tkPhone~=S or type(data)~="string" then return end
   S.savedscale={};for l in data:gmatch("[^\n]+") do local k,m=l:match("^([^=]+)=([%d%.]+)$");if (byKey[k] or k=="_mq4menu") and tonumber(m) then S.savedscale[k]=tonumber(m) end end
  end)
  sim:GetPersistentString("mw_bp_pos",function(ok,data)
   if not ok or p._tkPhone~=S or type(data)~="string" then return end
   S.savedpos={};for l in data:gmatch("[^\n]+") do local k,x,y=l:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$");if (byKey[k] or k=="_mq4menu") and tonumber(x) and tonumber(y) then S.savedpos[k]={x=tonumber(x),y=tonumber(y)} end end
  end)
 end
 savedPositions()
 local function badgeAction(kind)
  if uiModal(p) or p._tkPhone~=S then return end
  local function apply(k,on) if not S.apply then return false end;local ok,a=pcall(S.apply,k,on);return ok and a~=false end
  if kind=="brain" then
   local k="_mq4minimap"
   if p._tkMinimap and not S.hidden[k] and not rawget(_G,"TK_HUD_HIDDEN") then
    apply("minimap",false);if S.selected==k then S.selected=nil end;if S.priority==k then S.priority=nil end
   else
    if rawget(_G,"TK_HUD_HIDDEN") then local h=rawget(_G,"TK_SET_HIDDEN");if h then h(false,true) end end
    if not p._tkMinimap then apply("minimap",true) end
    if valid(p[k]) then select(k) end
   end
  elseif kind=="heart" then
   if not p._tkZoom then apply("zoom",true) end
   if p._tkZoom and p._tkZoom.toggleWide then local ok,result=pcall(p._tkZoom.toggleWide);if not ok or result==false then select("_mq4zoom") end end
  elseif kind=="stomach" then menu(9) end
  refresh()
 end
 local function clearBadges()
  for k,o in pairs(S.badges) do if valid(o.button) then o.button:Kill() end;S.badges[k]=nil end
 end
 local function bindBadges(modal)
  local st=p.HUD and p.HUD.controls and p.HUD.controls.status
  if not st or not S.badgesOn then clearBadges();return end
  for _,kind in ipairs({"brain","heart","stomach"}) do
   local target=st[kind];local slot=S.badges[kind]
   if slot and (slot.target~=target or not valid(slot.button)) then if valid(slot.button) then slot.button:Kill() end;S.badges[kind]=nil;slot=nil end
   if valid(target) and not slot and type(nativeGet(target,"AddChild"))=="function" then
    local b
    local ok=pcall(function()
     b=B("images/global.xml","square.tex","square.tex","square.tex");target:AddChild(b)
     if fix then fix(b,54,54) end;b:SetPosition(0,0,0);b:SetClickable(true)
     if color then color(b,1,1,1,.045) else b.image:SetTint(1,1,1,.045) end
     local k=kind;b:SetOnClick(function()badgeAction(k)end)
     if b.MoveToFront then b:MoveToFront() end
    end)
    if ok and valid(b) then slot={target=target,button=b};S.badges[kind]=slot
    elseif valid(b) then pcall(b.Kill,b) end
   end
   if slot then local shown=not modal;if slot.shown~=shown then slot.shown=shown;if shown then slot.button:Show() else slot.button:Hide() end end end
  end
 end
 S.badgeAction=badgeAction
 local function setBadges(on,persist)
  S.badgesOn=not not on;rawset(_G,"TK42_BADGES",S.badgesOn)
  if not on then clearBadges() else bindBadges(uiModal(p)) end
  if persist then S.badgeEdited=true;TheSim:SetPersistentString("tk42_badges",S.badgesOn and "1" or "0",false) end
 end
 rawset(_G,"TK42_SET_BADGES",function(on)setBadges(on,true)end);rawset(_G,"TK42_BADGES",true)
 TheSim:GetPersistentString("tk42_badges",function(ok,v)if p._tkPhone==S and not S.badgeEdited and ok then setBadges(v~="0",false) end end)
 local function showEditor()
  restoreAll()
  for _,r in ipairs(modeKeys) do local w=p[r[2]];if valid(w) then rootvis(w.parent,true) end end
  if valid(p._mq4menu) then rootvis(p._mq4menu.parent,true) end
  dock:Hide()
 end
 local function refreshImpl()
  if ThePlayer~=p or p._tkPhone~=S or not valid(dock) then return end
  local editing=rawget(_G,"MW_BP_SCREEN")~=nil
  if editing then S.editorSeen=true;S.holdShown=false;hold:Hide();clearWorkbar();showEditor();bindBadges(true);S.box=nil;S.boxes={};S.visible={};return end
  if S.editorSeen then S.editorSeen=nil;S.editUntil=nil;S.mode="free";S.changed=true;rawset(_G,"TK_PHONE_LAYOUT","free");TheSim:SetPersistentString("tk_phone_layout44","free",false);savedPositions() end
  local sw,sh,f,width=geometry()
  -- Native crafting is a HUD child. Close our popups immediately rather
  -- than allowing two opaque interactive screens to overlap for a tick.
  local native=nativeModal(p);local external=#openContainers()>0
  if native or external then
   local q=p._tkQuickCraft;if q and q.open and q.close then pcall(q.close) end
   if native then local k=p._mqkitchen;if k and k.options and k.close then pcall(k.close) end end
   local g=p._mq7;if g and g.farmoptions and g.farmplanner and g.farmplanner.close then pcall(g.farmplanner.close) end
  end
  local modal=uiModal(p);local pendingEditor=S.editUntil and GetTime()<S.editUntil and rawget(_G,"MW_BP_OPENING")==true
  -- HUD-child recipe/plan windows stay between the native top badges and
  -- the bottom inventory; all other toolkit roots are suppressed.
  local function fitPopup(w,h,wanted)
   if not valid(w) then return end
   local fit=math.min(wanted,sh/f*.62/h)
   if w._tk42Fit~=fit then w._tk42Fit=fit;w:SetScale(fit,fit,fit);w:SetPosition(0,-8,0) end
  end
  if p._tkQuickCraft and p._tkQuickCraft.open then fitPopup(p._tkQuickCraft.panel,520,1) end
  if p._mq7 and p._mq7.farmoptions then fitPopup(p._mq7.farmoverlay,510,1) end
  local k=p._mqkitchen
  if k and k.options then
   if type(k.layoutBook)=="function" then if k.layoutBook(sw,sh,f,screenBasis(sw,sh))==false and k.close then k.close() end
   else fitPopup(k.panel,455,1) end
  end
  local hide=modal or pendingEditor or rawget(_G,"TK_HUD_HIDDEN")
  -- One native-looking round command icon, after the clock/pause, inside the edge.
  S.width=width
  local pause,px,py=measureNative(sw,sh,f)
  local fx,fy=screenBasis(sw,sh);local dx,dy=xy(dock,"GetWorldPosition");local kx,ky=xy(dock,"GetWorldScale")
  local sx=kx and math.abs(kx)>.10 and math.abs(kx)/fx or f
  local sy=ky and math.abs(ky)>.10 and math.abs(ky)/fy or f
  local targetMenu=math.max(48*f,math.min(64*f,(S.nativeBadgePx or 76*f)*.80))
  local autoMenuScale=math.max(1,math.min(2.2,targetMenu/(70*math.min(sx,sy))))
  local function menuHalf(m)return 35*sx*m/sw+.005,35*sy*m/sh+.008 end
  local hx,hy=menuHalf(autoMenuScale)
  local mx,my=.962,1-hy-.005
  local function menuSafe(x,y,a,b)
   local box={x-a,y-b,x+a,y+b}
   if box[1]<.005 or box[2]<.19 or box[3]>.995 or box[4]>.999 then return false end
   for _,n in ipairs(nativeBoxes) do if overlap(box,n) then return false end end
   return true
  end
  if pause then
   local proposed=pause[3]+hx+.004
   if proposed+hx<=.994 then mx,my=proposed,math.min(1-hy,math.max(.81+hy,py))
   else
    -- A narrower aspect ratio may physically have no space after pause.
    -- Use the measured top gap rather than covering either pause or action.
    mx,my=S.topGap[2]-hx-.004,1-hy-.004
   end
  end
  -- Even when a newly summoned pet or wetness badge expands the native row,
  -- keep the same physical button size where possible and find a free position.
  if not menuSafe(mx,my,hx,hy) then
   local found=false
   local sizes={autoMenuScale,math.max(.85,autoMenuScale*.90)}
   for _,size in ipairs(sizes) do
    local a,b=menuHalf(size);local top=1-b-.004
    local candidates={{S.topGap[2]-a-.004,top},{S.topGap[1]+a+.004,top},{.5,top},{.75,.79-b},{.5,.80-b},{.32,.80-b}}
    for _,v in ipairs(candidates) do if menuSafe(v[1],v[2],a,b) then mx,my,hx,hy,autoMenuScale=v[1],v[2],a,b,size;found=true;break end end
    if not found then
     for _,y in ipairs({top,.84-b,.74-b,.63-b,.52-b}) do
      local x=.98-a
      while x>=.02+a do
       if menuSafe(x,y,a,b) then mx,my,hx,hy,autoMenuScale=x,y,a,b,size;found=true;break end
       x=x-.035
      end
      if found then break end
     end
    end
    if found then break end
   end
  end
  local savedMenu=S.mode=="free" and S.savedpos and S.savedpos._mq4menu
  local mw=p._mq4menu
  local freeScale=S.mode=="free" and S.savedscale and tonumber(S.savedscale._mq4menu)
  local menuScale=freeScale and math.max(.60,math.min(2.2,freeScale)) or autoMenuScale
  if savedMenu and valid(mw) and valid(mw.parent) then
   local ox,oy=xy(mw.parent,"GetWorldPosition");local sx,sy=xy(mw.parent,"GetWorldScale")
   if ox and sx then
    local tx,ty=(ox+savedMenu.x*sx)/(sw*fx),(oy+savedMenu.y*sy)/(sh*fy)
    local mhx,mhy=menuHalf(menuScale);local box={tx-mhx,ty-mhy,tx+mhx,ty+mhy}
    local good=menuSafe(tx,ty,mhx,mhy)
    if good then mx,my=tx,ty;hx,hy=mhx,mhy else menuScale=autoMenuScale end
   else menuScale=autoMenuScale end
  else menuScale=autoMenuScale end
  if S.menuScale~=menuScale then S.menuScale=menuScale;bar:SetScale(menuScale,menuScale,menuScale) end
  local bx,by=(mx*sw-sw/2)/f,(my*sh-sh)/f
  if dx and kx and math.abs(kx)>.10 and math.abs(ky)>.10 then bx,by=(mx*sw*fx-dx)/kx,(my*sh*fy-dy)/ky end
  local oldx,oldy=pos(bar);if math.abs(oldx-bx)>1 or math.abs(oldy-by)>1 or S.menuX~=mx or S.menuY~=my then bar:SetPosition(bx,by,0);S.menuX,S.menuY=mx,my end
  S.menuBox={mx-hx,my-hy,mx+hx,my+hy};nativeBoxes[#nativeBoxes+1]=S.menuBox
  if S.selected and not valid(p[S.selected]) then S.selected=nil end
  local m=p._mq4menu;if valid(m) and valid(m.parent) then rootvis(m.parent,false) end
  rootvis(dock,not modal and not pendingEditor)
  local count=0;S.box=nil;S.boxes={};S.panelBoxes={};S.visible={}
  S.gutterY=10*f/sh
  for _,r in ipairs(modeKeys) do if valid(p[r[2]]) then count=count+1 end end
  if not hide then
   -- Keep the independent large boss healthbar above the player; passive
   -- timers yield the occupied band while a real boss snapshot is fresh.
   local boss=p._mq4 and p._mq4.boss
   if valid(boss) and boss.got and boss.id and GetTime()-(boss.last or 0)<7 then
    local hx,hy=276*1.28*f/sw*.5+.012,56*1.28*f/sh*.5+.012
    local x,y=.47,1-165*f/sh
    S.boxes[#S.boxes+1]={x-hx,y-hy,x+hx,y+hy}
   end
   -- First shelf specifically begins after the three native left controls and
   -- stops before the hunger badge. Status shrinks only if the physical gap
   -- cannot fit it at the preferred size; the second shelf gets beef and timers.
   local status=byFeature.statusplus;local gap=S.topGap
   local top=.995;local firstBottom=.845
   if status then
    local sz=readable(status,sw,sh,f,1)
    if not shelf(status,sw,sh,f,sz,gap[1],gap[2],top,firstBottom) then
     -- Preserve the top row with at most a modest reduction before
     -- relocating; never squeeze the five values into a tiny footprint.
     if not shelf(status,sw,sh,f,sz*.90,gap[1],gap[2],top,.82) then
      if not pack(status,sw,sh,f,sz) then pack(status,sw,sh,f,sz*.90) end
     end
    end
   end
   local mini=byFeature.minimap
   if mini and not addPanel(mini,sw,sh,f,.205,.700,1.08,true) then
    if not addPanel(mini,sw,sh,f,.245,.705,1.04,true) then pack(mini,sw,sh,f,1.0) end
   end
   local statusBox=S.panelBoxes._mq4statusplus
   -- When the status row is enabled, reserve it as one uninterrupted unit;
   -- next timers are below it. If disabled, the first shelf closes the gap.
   if not statusBox then
    for _,key in ipairs({"localburn","day","ride","beef","fire","buff"}) do
     local q=byFeature[key];if q then shelf(q,sw,sh,f,readable(q,sw,sh,f,.98),gap[1],gap[2],top,.82) end
    end
   end
   local rowTop=statusBox and statusBox[4]>.90 and .925 or .859
   for _,b in ipairs(S.boxes) do if b[4]>.90 then rowTop=math.min(rowTop,b[2]-(S.gutterY or 0)-.004) end end
   -- Selected work control retains priority. Mini-map hugs the clear right
   -- corridor; wide farm controls move lower only when the upper band is full.
   local r=S.selected and byKey[S.selected]
   if r and not passive[r[1]] and valid(p[r[2]]) and p[r[2]]._mq4present~=false and not S.hidden[r[2]] then
    local sz=r[1]=="minimap" and 1.08 or r[1]=="kitchen" and readable(r,sw,sh,f,1) or 1.10
    local candidates=r[1]=="minimap" and {{.685,.55},{.67,.51},{.59,.48}} or r[1]=="blueprint" and {{.38,.55},{.51,.49},{.36,.51}} or {{.37,.64},{.40,.53},{.48,.61},{.29,.70}}
    for _,v in ipairs(candidates) do if addPanel(r,sw,sh,f,v[1],v[2],sz,true) then S.box=S.boxes[#S.boxes];break end end
    if not S.visible[r[2]] then
     for _,size in ipairs({sz*.95,sz*.88,math.min(sz*.8,1.0),.86}) do
      for _,y in ipairs({.68,.59,.50,.42,.33}) do
       for _,x in ipairs({.38,.50,.65,.29,.72}) do
        if addPanel(r,sw,sh,f,x,y,size,true) then S.box=S.boxes[#S.boxes];break end
       end
       if S.visible[r[2]] then break end
      end
      if S.visible[r[2]] then break end
     end
    end
   end
   local priority=S.priority and byKey[S.priority]
   if priority and not S.visible[priority[2]] then pack(priority,sw,sh,f,readable(priority,sw,sh,f,1.0)) end
   for _,key in ipairs({"day","localburn","beef","ride","fire","buff","events","crop"}) do
    local q=byFeature[key];if q then shelf(q,sw,sh,f,readable(q,sw,sh,f,.98),math.max(.24,gap[1]-.02),.775,rowTop,.57) end
   end
   for _,key in ipairs(passiveOrder) do
    local q=byFeature[key];if q and not S.visible[q[2]] then
     local sz=readable(q,sw,sh,f,.98)
     if not pack(q,sw,sh,f,sz) and readableSize[key] then pack(q,sw,sh,f,sz*.90) end
    end
   end
  end
  for _,r in ipairs(modeKeys) do
   local w=p[r[2]]
   if valid(w) and valid(w.parent) then rootvis(w.parent,not not S.visible[r[2]]) end
  end
  S.holdShown=false
  if not hide and autoBusy() then
   local a,b=105*sx/sw*.5+.006,46*sy/sh*.5+.009
   local loc
   local candidates={{mx-hx-a-.008,my},{mx+hx+a+.008,my},{.53,.81},{.40,.79},{.68,.74},{.33,.68},{.69,.55},{.31,.53}}
   for i=1,16 do for j=1,13 do candidates[#candidates+1]={.18+i*.038,.94-j*.051} end end
   for _,v in ipairs(candidates) do local x,y=v[1],v[2];local box={x-a,y-b,x+a,y+b};if safe(box) then loc={x,y,box};break end end
   if loc then
    local x,y=loc[1],loc[2];local lx,ly=(x*sw-sw/2)/f,(y*sh-sh)/f
    if dx and kx and math.abs(kx)>.10 and math.abs(ky)>.10 then lx,ly=(x*sw*fx-dx)/kx,(y*sh*fy-dy)/ky end
    local ox,oy=pos(hold);if math.abs(ox-lx)>1 or math.abs(oy-ly)>1 then hold:SetPosition(lx,ly,0) end
    local title=p._mqpause and "Продолж." or "II Пауза"
    if holdText._tkPause~=title then holdText._tkPause=title;holdText:SetString(title);if color then color(hold,p._mqpause and .75 or .94,p._mqpause and .87 or .74,.46,1) end end
    S.holdShown=true;S.holdBox=loc[3];S.boxes[#S.boxes+1]=loc[3];hold:Show()
   end
  end
  if not S.holdShown then S.holdBox=nil;hold:Hide() end
  -- Direct switching is available from the game, only after the user opened a
  -- tool. Expanded while working; otherwise one small resume button. Never
  -- sacrifice a native control or existing HUD element to fit the shortcuts.
  local last=S.lastWork and byFeature[S.lastWork]
  if not hide and last and valid(p[last[2]]) then
   local expanded=S.selected and S.visible[S.selected] and byKey[S.selected] and workKeys[byKey[S.selected][1]]
   local ux,uy=physicalScale(workbar,sw,sh,f)
   local found,columns
   local layouts=expanded and {{366,48,4},{182,100,2},{90,204,1}} or {{182,48,1}}
   for _,shape in ipairs(layouts)do
    local a,b=shape[1]*ux/sw*.5+.006,shape[2]*uy/sh*.5+.009
    local ys={.81-b,.73-b,.61-b,.50-b,.91-b}
    local xs={.5,.45,.36,.64,.27,.73}
    for i=1,20 do xs[#xs+1]=.15+i*.035 end
    for i=1,20 do ys[#ys+1]=.93-i*.033 end
    for _,y in ipairs(ys)do for _,x in ipairs(xs)do
     local box={x-a,y-b,x+a,y+b}
     if safe(box) then found={x,y,box};columns=shape[3];break end
    end;if found then break end end
    if found then break end
   end
   if found then
    local x,y=found[1],found[2];local lx,ly=(x*sw-sw/2)/f,(y*sh-sh)/f
    if dx and kx and math.abs(kx)>.10 and math.abs(ky)>.10 then lx,ly=(x*sw*fx-dx)/kx,(y*sh*fy-dy)/ky end
    local wx,wy=pos(workbar);if math.abs(wx-lx)>1 or math.abs(wy-ly)>1 then workbar:SetPosition(lx,ly,0) end
    for i,v in ipairs(S.workButtons)do
     local key=S.quickSlots[i];if v.key~=key then v.key=key;v.selected=nil;v.t:SetString(shortNames[key]);if v.art then v.art("tk:"..key)end end
     if expanded then
      local c=(i-1)%columns;local row=math.floor((i-1)/columns);local rows=4/columns;v.b:SetPosition((c-(columns-1)/2)*92,((rows-1)/2-row)*52,0);v.b:Show()
      local selected=byFeature[v.key][2]==S.selected
      if v.selected~=selected then v.selected=selected;if color then color(v.b,selected and .69 or .90,selected and .78 or .74,selected and .43 or .43,1) end end
     else v.b:Hide() end
    end
    if expanded then recent:Hide();clearRecent:Hide() else recent:Show();clearRecent:Show();local name=({quickcraft="Крафт",ground="Предметы",gather="Сбор",till="Вспашка",buildgrid="Сетка",zoom="Зум",heal="Лечение",fishing="Рыбалка",speed="Скорость"})[S.lastWork] or last[3];for _,v in ipairs(core)do if v[1]==S.lastWork then name=v[2];break end end;local title=">"..name;if recentText._tkResume~=title then recentText._tkResume=title;recentText:SetString(title) end end
    S.workbarShown=true;S.workbarExpanded=not not expanded;S.workbarBox=found[3];S.boxes[#S.boxes+1]=found[3];workbar:Show()
   else clearWorkbar() end
  else clearWorkbar() end
  for _,r in ipairs(modeKeys)do local w=p[r[2]];if valid(w) and valid(w._tkDismiss) and (S.selected~=r[2] or not S.visible[r[2]]) then w._tkDismiss:Hide() end end
  if not hide then S.lastVisible=S.visible end
  local front=not modal and not pendingEditor
  if front and dock.MoveToFront and (not S.frontShown or S.frontCount~=count) then dock:MoveToFront() end
  S.frontShown=front;S.frontCount=count
  local state=p._mqpause and "II" or "TK";if S.pausetext~=state then S.pausetext=state;pauseDot:SetString(state) end
  bindBadges(modal or pendingEditor)
 end
 refresh=function()
  local ok,e=pcall(refreshImpl)
  if ok then S.layoutError=nil;return true end
  local msg=tostring(e)
  S.layoutError=msg;if S.lastLayoutError~=msg and GetTime()>=(S.layoutErrorNext or 0) then S.lastLayoutError=msg;S.layoutErrorNext=GetTime()+10;print("Toolkit / HUD: "..msg) end
  S.boxes={};S.visible={};S.box=nil
  S.holdShown=false;S.holdBox=nil;pcall(hold.Hide,hold);pcall(clearWorkbar);pcall(rootvis,dock,false)
  pcall(clearBadges)
  for _,r in ipairs(modeKeys) do local w=p[r[2]];if valid(w) then pcall(rootvis,w.parent,false) end end
  local legacy=p._mq4menu;local safe,modal=pcall(nativeModal,p);if valid(legacy) then pcall(rootvis,legacy.parent,safe and not modal) end
  return false
 end
 S.refresh=refresh
 local function setmode(m,persist)
  if m~="smart" and m~="free" then return false end
  restoreAll();hidePlan(S.selected);S.mode=m;S.selected=nil;S.priority=nil;S.box=nil;S.boxes={};rawset(_G,"TK_PHONE_LAYOUT",m)
  if persist then S.changed=true;TheSim:SetPersistentString("tk_phone_layout44",m,false) end
  savedPositions();refresh();return true
 end
 S.destroy=function()
  for rt in pairs(fades)do endFade(rt)end
  clearBadges()
  if S.picker and TheFrontEnd:GetActiveScreen()==S.picker then TheFrontEnd:PopScreen() end
  restoreAll();if S.task then S.task:Cancel() end;if valid(dock) then if dock.StopUpdating then dock:StopUpdating() end;dock:Kill() end;if p._tkPhone==S then p._tkPhone=nil end
 end
 rawset(_G,"TK_LAYOUT_FOCUS",function(key,explicit)if p._tkPhone==S and byFeature[key] and valid(p[byFeature[key][2]]) then if passive[key] and not explicit then local k=byFeature[key][2];if S.hidden[k] then setPanelHidden(k,false) end;refresh() else select(byFeature[key][2]) end end end)
 rawset(_G,"TK_OPEN_TOOL_PANEL",function(key,resume)
  if p._tkPhone~=S or ThePlayer~=p or nativeModal(p) then return false end
  local r=byFeature[key];if not r or not valid(p[r[2]]) then return false end
  select(r[2])
  if key=="kitchen" then local q=p._mqkitchen;local f=q and (q.openContext or q.openCatalog);if f and not (q.active or q.waiting) then return f() end
  elseif key=="warehouse" then local q=p._tkWarehouse;local f=q and (q.openCatalog or q.openCatalogue);if f and not (q.active or q.pending) then if resume and q.nearChest and S.visible[r[2]] then return true end;return f() end
  elseif key=="blueprint" then local q=p._tkBlueprint;if q and q.openCatalog and not (q.running or q.pending) then if q.origin then return q.openCatalog(false) end;return q.openCatalog(true) end
  elseif key=="quickcraft" then local q=p._tkQuickCraft;if q and q.openMenu then return q.openMenu() end
  elseif key=="ground" then local q=p._tkGround;if q and q.open and not q.pending and not q.queued then return q.open() end
  end
  return true
 end)
 rawset(_G,"TK_LAYOUT_EDIT",function() S.editUntil=GetTime()+20;restoreAll();refresh() end)
 rawset(_G,"TK_LAYOUT_EDITOR_READY",showEditor)
 rawset(_G,"TK_SET_LAYOUT",setmode);rawset(_G,"TK_PHONE_LAYOUT","smart")
 TheSim:GetPersistentString("tk_phone_layout44",function(ok,v)if p._tkPhone==S and not S.changed and ok and (v=="smart" or v=="free") then setmode(v,false) end end)
 -- The native HUD is usually unchanged between 150ms polls. Re-run the
 -- expensive collision/packing solver on meaningful geometry or visibility
 -- changes, with a 450ms safety refresh for port-specific unknown medals.
 local function fastSignature()
  local sw,sh=geometry();local a={tostring(sw),tostring(sh),tostring(S.selected),tostring(S.priority),tostring(S.mode),tostring(rawget(_G,"TK_HUD_HIDDEN")),tostring(rawget(_G,"MW_BP_SCREEN")),tostring(p._mqpause)}
  local function add(v)a[#a+1]=tostring(v)end
  local function node(w)
   if not w or not valid(w) then add("nil");return end
   add(w);local shn=nativeGet(w,"shown");if shn==nil then shn=nativeGet(w,"visible")end;add(shn)
   local x,y=xy(w,"GetWorldPosition");if x then add(math.floor(x+.5));add(math.floor(y+.5))end
   local kx,ky=xy(w,"GetWorldScale");if kx then add(math.floor(kx*100+.5));add(math.floor(ky*100+.5))end
  end
  local c=p.HUD and p.HUD.controls;local st=c and c.status
  for _,kind in ipairs({"stomach","brain","heart","moisturemeter","wereness","mightybadge","inspirationbadge","pethealthbadge","pethungerbadge","avengingghostbadge","abigailbadge","abigailhealthbadge","pethealth","pethunger"})do node(nativeGet(st,kind))end
  for _,kind in ipairs({"pausebutton","pause_button","mapbutton","map_button","chatbutton","chat_button","menubutton","menu_button"})do node(nativeGet(c,kind))end
  local containerWidgets=nativeGet(c,"containers") or {}
  for _,e in ipairs(openContainers()) do
   add(nativeGet(e,"GUID") or e);local w=nativeGet(containerWidgets,e);node(w);local slots=nativeGet(w,"inv");if type(slots)=="table" then for _,slot in pairs(slots) do node(slot) end end;node(nativeGet(w,"button"))
  end
  for _,r in ipairs(modeKeys)do local w=p[r[2]];add(w);if valid(w) then add(w._mq4present);add(w.MW_mult);add(w._tkWidth);add(w._tkHeight);local v=w._tkVisualSize;if type(v)=="table" then add(v[1]);add(v[2])end end;add(S.hidden[r[2]])end
  local boss=p._mq4 and p._mq4.boss;add(valid(boss) and boss.got and boss.id and GetTime()-(boss.last or 0)<7 or false)
  add(uiModal(p));add(autoBusy());return table.concat(a,"|")
 end
 S.task=p:DoPeriodicTask(.15,function()
  if p._tkPhone~=S or ThePlayer~=p then return end
  local at=GetTime();local ok,sig=pcall(fastSignature)
  if not ok or sig~=S.fastSignature or at>=(S.nextFullLayout or 0) then
   S.fastSignature=ok and sig or nil;S.nextFullLayout=at+.45;S.fullLayoutCount=(S.fullLayoutCount or 0)+1;refresh()
  end
 end,0)
 if dock.StartUpdating then
  local acc=0;local lastFast=nil
  dock.OnUpdate=function(_,dt)
   if p._tkPhone~=S or ThePlayer~=p then return end
   animateFades(dt)
   -- Cheap native signals hide overlays immediately; the complete modal list
   -- is checked at 40Hz instead of every 120Hz render frame. Every click
   -- still checks the full modal guard before invoking an action.
   local fe=rawget(_G,"TheFrontEnd");local c=p.HUD.controls;local craft=c and (c.craftingmenu or c.crafttabs)
   local quick=(fe and fe:GetActiveScreen()~=p.HUD) or not not nativeGet(fe,"textProcessorWidget") or p.HUD.serverpaused==true or nativeGet(craft,"is_open")==true or rawget(_G,"MW_BP_SCREEN")~=nil
   acc=acc+(finite(dt) and math.max(0,math.min(dt,.1)) or .025)
   if quick==lastFast and acc<.025 then return end;lastFast=quick;acc=0
   local ok,m=pcall(uiModal,p);if not ok then refresh();return end
   local ids={};for _,e in ipairs(openContainers()) do ids[#ids+1]=tostring(nativeGet(e,"GUID") or e) end
   local cs=table.concat(ids,"/")
   if m~=S.lastModal or cs~=S.lastOpenContainers then S.lastModal=m;S.lastOpenContainers=cs;refresh() end
  end
  dock:StartUpdating()
 end
 refresh()
end

local function installCraftReservation()
 local controls={"CONTROL_MOVE_UP","CONTROL_MOVE_DOWN","CONTROL_MOVE_LEFT","CONTROL_MOVE_RIGHT","CONTROL_ATTACK","CONTROL_CONTROLLER_ATTACK","CONTROL_ACTION","CONTROL_CONTROLLER_ACTION","CONTROL_CONTROLLER_ALTACTION","CONTROL_PRIMARY","CONTROL_SECONDARY","CONTROL_FORCE_ATTACK","CONTROL_FORCE_INSPECT"}
 local movement={"CONTROL_MOVE_UP","CONTROL_MOVE_DOWN","CONTROL_MOVE_LEFT","CONTROL_MOVE_RIGHT"}
 local function pressedControl(input,id)
  if not input or type(input.IsControlPressed)~="function" then return false end
  local ok,v=pcall(input.IsControlPressed,input,id)
  return ok and (v==true or type(v)=="number" and v==v and v~=0 and math.abs(v)<math.huge)
 end
 local function motion(p)
  local pc=p and p.components and p.components.playercontroller
  if pc and (pc.directwalking or pc.dragwalking) then return true end
  local input=rawget(_G,"TheInput");if not input then return false end
  for _,n in ipairs(movement)do
   local id=rawget(_G,n)
   if type(id)=="number" then
    if pressedControl(input,id) then return true end
    if type(input.GetAnalogControlValue)=="function" then local ok,v=pcall(input.GetAnalogControlValue,input,id);if ok and type(v)=="number" and v==v and math.abs(v)<math.huge and math.abs(v)>.12 then return true end end
   end
  end
  return false
 end
 local function external(p)
  local i=p and p.replica and p.replica.inventory;if not i or not i.GetOpenContainers then return false end
  local ok,rows=pcall(i.GetOpenContainers,i);if not ok or type(rows)~="table" then return false end
  local bag;if i.GetOverflowContainer then local yes,v=pcall(i.GetOverflowContainer,i);if yes then bag=v end end
  for e in pairs(rows)do local r=e and e.replica;local c=r and r.container;if c and c~=bag then return true end end
  return false
 end
 -- Acknowledgements survive a tool being hidden/disabled and a hot reload.
 -- A retired entry only inhibits automation; it never sends or retries a
 -- command, never clears manual movement, and expires in this world.
 local function alive(p,q,now)
  if type(q)~="table" then return false end
  if q.world and q.world~=TheWorld or q.hud and q.hud~=p.HUD then return false end
  local untiltime=q.deadline or q.untiltime or (type(q.at)=="number" and q.at+18)
  return type(untiltime)=="number" and untiltime==untiltime and now<untiltime and untiltime<now+300
 end
 local function holdAck(p,owner,q,done)
  local now=GetTime();if not p or not alive(p,q,now) then return end
  if done then local ok,v=pcall(done);if ok and v==true then return end end
  local list=p._tkRetiredActions or {};p._tkRetiredActions=list
  for _,r in ipairs(list)do if r.q==q then return end end
  local endpoint=q.deadline or q.untiltime or q.at+18
  list[#list+1]={owner=owner,q=q,world=TheWorld,hud=p.HUD,deadline=math.min(now+18,endpoint),done=done}
 end
 local function retired(p)
  local list=p and p._tkRetiredActions;if not list then return false end
  local now=GetTime()
  for j=#list,1,-1 do
   local r=list[j];local complete=r.world~=TheWorld or r.hud~=p.HUD or now>=r.deadline
   if not complete and r.done then local ok,v=pcall(r.done);complete=ok and v==true end
   if complete then table.remove(list,j) end
  end
  return #list>0
 end
 local function actionLocked(p,owner)
  if not p or retired(p) then return true end
  local now=GetTime();local a=p._mq178r or {};local f=p._mq7 or {};local g=p._mq6 or {};local k=p._mqkitchen or {};local w=p._tkWarehouse or {};local b=p._tkBlueprint or {}
  -- Only discard expired detached state. The live owning worker still
  -- decides its own exact acknowledgement / recovery state.
  if not g.gathertask and g.gatherpending and type(g.gatherpending.deadline)=="number" and now>=g.gatherpending.deadline then g.gatherpending=nil end
  if not f.farmtask and f.farmPending and type(f.farmPending.deadline)=="number" and now>=f.farmPending.deadline then f.farmPending=nil end
  if not f.tilltask and f.tillPending and type(f.tillPending.deadline)=="number" and now>=f.tillPending.deadline then f.tillPending=nil end
  local function has(n,q)return owner~=n and alive(p,q,now)end
  if has("quickcraft",p._tkQuickCraftPendingAck) or has("ground",p._tkGroundPendingAck) or has("gather",g.gatherpending) and g.gatherpending.sent or
   has("farm",f.farmPending) or has("till",f.tillPending) or has("warehouse",w.pending) or
   has("kitchen",k.pending) or has("kitchen",k.stagepending) or has("kitchen",k.sourcepending) or has("blueprint",b.pending) then return true end
  for _,n in ipairs({"heal","fishing","forest"})do local v=a[n];if v and (has(n,v.wait) or has(n,v.equipwait)) then return true end end
  local fish=a.fishing;local ack=fish and fish.fishAck
  if ack then
   if not alive(p,ack,now) then fish.fishAck=nil
   else
    local ok,done=pcall(ack.check);if ok and done then fish.fishAck=nil elseif owner~="fishing" then return true end
   end
  end
  return false
 end
 local function reserveEquip(p,owner,item,slot,seconds)
  if not p or not item or not slot then return end
  local q={deadline=GetTime()+(seconds or 4),world=TheWorld,hud=p.HUD}
  local function done()
   local inv=p.replica and p.replica.inventory
   return inv and inv.GetEquippedItem and inv:GetEquippedItem(slot)==item or item.IsValid and not item:IsValid()
  end
  local ok,yes=pcall(done);if not ok or not yes then holdAck(p,owner,q,done) end
 end
 rawset(_G,"TK_RESERVE_EQUIP",reserveEquip)
 rawset(_G,"TK_MANUAL_MOTION",motion);rawset(_G,"TK_EXTERNAL_CONTAINER_OPEN",external)
 rawset(_G,"TK_HOLD_ACK",holdAck);rawset(_G,"TK_ACTION_LOCKED",actionLocked)
 local function base(p)
  if not p then return true end
  local now=GetTime();local pc=p.components and p.components.playercontroller
  local input=rawget(_G,"TheInput");local pressed=motion(p)
  if not pressed and input and input.IsControlPressed then
   for _,n in ipairs(controls) do local id=rawget(_G,n);if type(id)=="number" and pressedControl(input,id) then pressed=true;break end end
  end
  if p:HasTag("attack") or p.sg and (p.sg:HasStateTag("attack") or p.sg:HasStateTag("abouttoattack")) then pressed=true end
  if pressed then p._tk23ManualUntil=math.max(p._tk23ManualUntil or 0,now+1.25) end
  return pressed or now<(p._tk23ManualUntil or 0)
 end
 local function userbusy(p)
  if not p or nativeModal(p) or p._tkQuickCraft and (p._tkQuickCraft.open or p._tkQuickCraft.pending) or p._tkGround and (p._tkGround.pending or p._tkGround.queued) then return true end
  return base(p)
 end
 local function reserved(p)
  if retired(p) then return true end
  local q=p and p._tkBlueprint
  local farm=p and p._mq7
  if q and (q.active or q.pending) or farm and (farm.farmPending and (farm.farmPending.deadline or math.huge)>=GetTime() and (farm.farmmode or 0)==0 or farm.tillPending and (farm.tillPending.deadline or 0)>=GetTime() and not farm.tilling) then return true end
  local saved=p and p._tkBlueprintSaved
  local pend=saved and saved.pending
  return not not(pend and pend.sent and saved.world==TheWorld and type(pend.at)=="number" and GetTime()-pend.at>=0 and GetTime()-pend.at<=18)
 end
 rawset(_G,"TK41_MANUAL_BASE",base)
 rawset(_G,"TK45_USER_BUSY",userbusy)
 rawset(_G,"TK45_AUTOMATION_RESERVED",reserved)
 rawset(_G,"TK_MANUAL_BUSY",function(p)return reserved(p) or userbusy(p)end)
end
local function launch(newCache)
 local p=ThePlayer
 if not p or not p.HUD then return end
 installCraftReservation()
 local hold=rawget(_G,"TK_HOLD_ACK")
 local sameScope=not p._tkLaunchWorld or p._tkLaunchWorld==TheWorld and p._tkLaunchHUD==p.HUD
 if not sameScope then p._tkRetiredActions=nil;p._tk23ManualUntil=nil end
 if hold and sameScope then
  local k=p._mqkitchen;if k then hold(p,"kitchen",k.pending);hold(p,"kitchen",k.stagepending);hold(p,"kitchen",k.sourcepending) end
  local w=p._tkWarehouse;if w then hold(p,"warehouse",w.pending)end
  local g=p._mq6;if g and g.gatherpending and g.gatherpending.sent then hold(p,"gather",g.gatherpending)end
  local f=p._mq7;if f then hold(p,"farm",f.farmPending);hold(p,"till",f.tillPending)end
  for n,a in pairs(p._mq178r or {})do hold(p,n,a.wait,a.wait and a.wait.check);hold(p,n,a.equipwait);hold(p,n,a.fishAck,a.fishAck and a.fishAck.check) end
 end
 local generation={};p._tkLaunchGeneration=generation;local touched={};p._tkOptionTouched=touched
 local launchHUD,launchWorld=p.HUD,TheWorld;p._tkLaunchHUD,p._tkLaunchWorld=launchHUD,launchWorld
 local function current() return ThePlayer==p and p:IsValid() and p._tkLaunchGeneration==generation and p.HUD==launchHUD and TheWorld==launchWorld end
 -- Old raw settings may survive a server transition without a stored value.
 local hp=tonumber(rawget(_G,"MQ18_HP_STYLE"));if hp==2 then hp=9 elseif hp==5 then hp=10 end
 if hp~=6 and hp~=9 and hp~=10 then hp=6 end;rawset(_G,"MQ18_HP_STYLE",hp)
 rawset(_G,"MQ18_BOSS_HP_STYLE",7)
 if p._tkPending then for key,n in pairs(p._tkPending) do p._tkPending[key]=n+1 end end
 local oldLayout=p._tkPhone;if oldLayout and oldLayout.destroy then pcall(oldLayout.destroy) end
 local cache40=rawget(_G,"TK_MODULE_CACHE")
 for _,v in ipairs({{"_tkBlueprint","tk45_blueprint"},{"_tkZoom","tk41_zoom"},{"_tkMinimap","tk41_minimap"},{"_tkStatusPlus","tk41_statusplus"},{"_tkBuildGrid","tk41_buildgrid"},{"_tkQuickCraft","tk41_quickcraft"}}) do
  if p[v[1]] and cache40 and cache40.loaders and cache40.loaders[v[2]] then
   pcall(function()local m=(cache40.features and cache40.features[v[2]]) or cache40.loaders[v[2]]();if type(m)=="function" then m(false) end end)
  end
 end
 local previous=rawget(_G,"TK_NATIVE_SCREEN")
 if previous and TheFrontEnd:GetActiveScreen()==previous and previous.Close then previous:Close() end
 TheSim:GetPersistentString("mq18_heal_profile",function(ok,value) if not current() or touched["mq18_heal_profile"] then return end; local m=tonumber(value);if ok and m and m>=1 and m<=3 then rawset(_G,"MQ18_HEAL_PROFILE",m) end end)
TheSim:GetPersistentString("mq18_hp_style",function(ok,value) if not current() or touched["mq18_hp_style"] then return end; local m=tonumber(value);if m==2 then m=9 elseif m==5 then m=10 end;if ok and (m==6 or m==9 or m==10) then rawset(_G,"MQ18_HP_STYLE",m) elseif ok then rawset(_G,"MQ18_HP_STYLE",6) end end)
TheSim:GetPersistentString("mq18_boss_hp_style",function(ok,value) if not current() or touched["mq18_boss_hp_style"] then return end;rawset(_G,"MQ18_BOSS_HP_STYLE",7);if ok and tonumber(value)~=7 then pcall(TheSim.SetPersistentString,TheSim,"mq18_boss_hp_style","7",false) end end)
TheSim:GetPersistentString("mq18_hp_visibility",function(ok,value) if not current() or touched["mq18_hp_visibility"] then return end; local m=tonumber(value);if ok then rawset(_G,"MQ18_HP_VISIBILITY",m==2 and 2 or 1) end end)
TheSim:GetPersistentString("mq18_hp_mode",function(ok,value) if not current() or touched["mq18_hp_mode"] then return end; local m=tonumber(value);if ok and m and m>=1 and m<=3 then rawset(_G,"MQ18_HP_MODE",m) end end)
local presentation_ok,presentation_error=pcall(installPresentation,ThePlayer)
if not presentation_ok then Networking_SystemMessage("Toolkit visual setup: "..tostring(presentation_error)) end
 if p._mq18requests then for k,v in pairs(p._mq18requests) do p._mq18requests[k]=v+1 end end
 p._mqkitchenreq=(p._mqkitchenreq or 0)+1
 local kitchen=p._mqkitchen
 if kitchen then kitchen.active=false;kitchen.options=false;if kitchen.cancelScene then pcall(kitchen.cancelScene,true) end;if kitchen.task then kitchen.task:Cancel() end;for _,w in ipairs({kitchen.root,kitchen.panel}) do if w and w.inst and w.inst:IsValid() then w:Kill() end end end
 p._mqkitchen=nil;p._mq4kitchen=nil
 local danger=p._tkDanger;if danger then if danger.task then danger.task:Cancel() end;if danger.root and danger.root.inst:IsValid() then if danger.root.StopUpdating then danger.root:StopUpdating() end;danger.root:Kill() end;p._tkDanger=nil end
 local warehouse=p._tkWarehouse;if warehouse then if warehouse.catalogScreen and TheFrontEnd:GetActiveScreen()==warehouse.catalogScreen then TheFrontEnd:PopScreen() end;if warehouse.stop then pcall(warehouse.stop) end;if warehouse.task then warehouse.task:Cancel() end;if warehouse.workerTask then warehouse.workerTask:Cancel();warehouse.workerTask=nil end;if warehouse.root and warehouse.root.inst and warehouse.root.inst:IsValid() then warehouse.root:Kill() end;p._tkWarehouse=nil;p._mq4warehouse=nil end
 local ground=p._tkGround;if ground then if ground.screen and TheFrontEnd:GetActiveScreen()==ground.screen then TheFrontEnd:PopScreen() end;if ground.task then ground.task:Cancel() end;if ground.requestTask then ground.requestTask:Cancel() end;if ground.root and ground.root.inst and ground.root.inst:IsValid() then ground.root:Kill() end;p._tkGround=nil;p._mq4ground=nil end
 local events=p._tkEvents;if events then if events.task then events.task:Cancel() end;local anchor=events.anchor or events.root;if anchor and anchor.inst and anchor.inst:IsValid() then anchor:Kill() end;p._tkEvents=nil;p._mq4events=nil;p._mq4eventsroot=nil end
 p._tkShared={};p._tkShareAuto={};p._tkShareSuppress={}
 local oldhp=p._mq4
 if p._bossTask then p._bossTask:Cancel();p._bossTask=nil end
 if oldhp then
  for _,key in ipairs({"mobhpTask","anim","bossLocalTask","damageanim","beefvis","buffvis","firevis","ridevis","cooktask","lighttask","fueltask"}) do local task=oldhp[key];if task then task:Cancel();oldhp[key]=nil end end
  for _,key in ipairs({"mobhpRoot","boss","damageroot","beefroot","fireRoot","fire","fireroot","buff","buffroot","ride","rideroot","cookroot","cook"}) do
   local w=oldhp[key];if w and w.inst and w.inst:IsValid() then if w.StopUpdating then w:StopUpdating() end;w:Kill() end;oldhp[key]=nil
  end
  oldhp.mobhpBars=nil;oldhp.mobhpReadActual=nil;oldhp.mobhpBossLink=nil;oldhp.mobhpDataAt=nil;oldhp.beef=nil;oldhp.foodvalues=nil;oldhp.foodtime=nil;oldhp.handlers={};for _,mod in ipairs({"widgets/itemtile","widgets/inventorybar"}) do local ok,w=pcall(require,mod);if ok and w._mq5desc then w.GetDescriptionString=w._mq5desc end end
  p._bHUD=nil;p._mq4beef2=nil;p._mq4fire=nil;p._mq4ride=nil;p._mq4buff=nil;p._mq4cook2=nil;p._mq4cook=nil
 end
 -- Stop old features on explicit reload; restore profile remains an explicit menu action.
 local function clean(q,k,slot)
  if not q then return end
  if q[k.."task"] then q[k.."task"]:Cancel();q[k.."task"]=nil end
  for _,suffix in ipairs({"root","overlay"}) do
   local w=q[k..suffix];if w and w.inst and w.inst:IsValid() then w:Kill() end
   q[k..suffix]=nil
  end
  p[slot]=nil
 end
 if p then
  if p._mq6 then local q=p._mq6.gatherpending;if q and not q.sent and q.buffer and p.GetBufferedAction and p:GetBufferedAction()==q.buffer and p.ClearBufferedAction then pcall(p.ClearBufferedAction,p) end;p._mq6.gatherpending=nil;p._mq6.gathermode=nil end
  for _,k in ipairs({"range","armor","rarity","gather","localburn","day","forest"}) do clean(p._mq6,k,"_mq4local"..k) end
  if p._mq4 then for _,key in ipairs({"lighttask","fueltask"}) do if p._mq4[key] then p._mq4[key]:Cancel();p._mq4[key]=nil end end end
  local q=p._mq6
  if q and q.raritymarks then
   for _,w in pairs(q.raritymarks) do if w and w.inst and w.inst:IsValid() then w:Kill() end end
   q.raritymarks=nil
  end
  clean(p._mq7,"memory","_mq4farmmemory")
  if p._mq7 then if p._mq7.farmCancel then pcall(p._mq7.farmCancel,true) end;if p._mq7.tillCancel then pcall(p._mq7.tillCancel,true) end;p._mq7.farmPending=nil;p._mq7.tillPending=nil end
  -- Replace old running gardening closures only on explicit reload.
  for _,k in ipairs({"till","farm","crop","smartpot","book"}) do clean(p._mq7,k,"_mq4farm"..k) end
  if p._mq7 then
   p._mq7.memoryenabled=false;p._mq7.tilling=false;p._mq7.farmmode=0
   p._mq7.smartplan=nil;p._mq7.preview=nil;p._mq7.farmoptions=false;p._mq7.farm24LastTiles=nil;p._mq7.farm241Guide=nil
  end
 end
 if p and p._mqabi_retreat then
  local v=p._mqabi_retreat;v.active=false
  if v.task then v.task:Cancel() end
  if v.root and v.root.inst and v.root.inst:IsValid() then v.root:Kill() end
  p._mqabi_retreat=nil;p._mq4auto_abigail=nil
 end
 if p and p._mq178r then
  for k,v in pairs(p._mq178r) do
   v.active=false;if v.unhook then v.unhook() end
   if v.task then v.task:Cancel() end
   if v.root and v.root.inst and v.root.inst:IsValid() then v.root:Kill() end
   p["_mq4auto_"..k]=nil
  end
  p._mq178r=nil
 end
 if p and p._mq178_requests then for k,v in pairs(p._mq178_requests) do p._mq178_requests[k]=v+1 end end
 Networking_SystemMessage("DST Toolkit 4.7.8 • стабильность")
 rawset(_G,"TK_MODULE_CACHE",newCache)
 do
  local ok,err=pcall(function()
   if ThePlayer~=p or not p:IsValid() or p._tkLaunchGeneration~=generation then return end
   installMenuButton(p)
   installPhoneLayout(p)
   local apply=f()
   if p._tkPhone then p._tkPhone.apply=apply end
   p._mqpause=false;p._tkErrors={};if p._tkPending then for key,n in pairs(p._tkPending) do p._tkPending[key]=n+1 end end
   installExternal()
   local tok,terr=pcall(installTransport,p,apply);if not tok then Networking_SystemMessage("Toolkit: адресный RPC недоступен: "..tostring(terr)) end
   rawset(_G,"TK_HP_CHECK",function()
    if ThePlayer~=p or not TheWorld then return end
    local x,y,z=p.Transform:GetWorldPosition();local n,actual,identified=0,0,0
    local ok,ents=pcall(TheSim.FindEntities,TheSim,x,y,z,25,nil,{"INLIMBO","FX","wall","structure"})
    if ok then for _,e in ipairs(ents or {}) do
     if e~=p and e:IsValid() then
      n=n+1;local h=e.components and e.components.health
      if h and type(h.currenthealth)=="number" and type(h.maxhealth)=="number" and h.maxhealth>0 then actual=actual+1 end
      if e.Network and type(e.Network.GetNetworkID)=="function" then local yes,id=pcall(e.Network.GetNetworkID,e.Network);if yes and tonumber(id) and tonumber(id)>0 then identified=identified+1 end end
     end
    end end
    local admin=false;if TheNet and type(TheNet.GetIsServerAdmin)=="function" then local yes,v=pcall(TheNet.GetIsServerAdmin,TheNet);admin=yes and not not v end
    local q=p._mq4 or {};local rpc=CLIENT_MOD_RPC and CLIENT_MOD_RPC.DST_Toolkit_HP26 and CLIENT_MOD_RPC.DST_Toolkit_HP26.Snapshot
    local age=q.mobhpDataAt and string.format("%.1fs",GetTime()-q.mobhpDataAt) or "-"
    local uid=p.userid or (TheNet and type(TheNet.GetUserID)=="function" and TheNet:GetUserID())
    Networking_SystemMessage(string.format("TK4.0 LINK: master=%s admin=%s uid=%s popup=%s RPC=%s sent=%s ready=%s",tostring(not not TheWorld.ismastersim),tostring(admin),tostring(type(uid)=="string" and uid~=""),tostring(not not p._tkPopup27),tostring(not not rpc),tostring(not not p._tk27Sent),tostring(not not (p._tk27Ready or p._tkServerReady))).." direct="..tostring(not not (p._tk28Ack and (p._tk28Ack.mobhp or p._tk28Ack.boss))))
    Networking_SystemMessage(string.format("TK4.0 DATA: entities=%d liveHP=%d netID=%d age=%s server=%s matched=%s",n,actual,identified,age,tostring(p._tk27ServerCount or "-"),tostring(q.mobhpRefCount or "-")))
   end)

   rawset(_G,"TK_OPEN_NATIVE",function(group)
    if not current() then return end
    local ok,screen=pcall(apply,"menu");if not ok then Networking_SystemMessage("Toolkit: "..tostring(screen));return end
    if group and screen and screen.UpdateList then screen.group=group;screen.page=1;screen:UpdateList() end
   end)
   rawset(_G,"MW_CSS_OPENING",false);rawset(_G,"TK_NATIVE_SCREEN",nil)
   apply("menu")
  end)
  if not ok then Networking_SystemMessage(tostring(err)) end
 end
 
end
-- Stage every module in memory and compile before changing persistent packs.
local bootplayer=ThePlayer
local boothud,bootworld=bootplayer.HUD,TheWorld
local token={}
rawset(_G,"MQ4_BOOT_TOKEN",token)
local base="https://raw.githubusercontent.com/wellsmoke93-cmd/dst-mobile-qol./"
local modules={
 {"tk45_blueprint","0e4d91c6a6f704f5900346b062a82ba3d30cfa27/dst_toolkit_4_7_2_blueprint.lua"},
 {"tk41_quickcraft","dd11efdc405b1a5ae6893e471512dd033ff8486c/dst_toolkit_4_6_5_quickcraft.lua"},
 {"tk41_zoom","310eef6b5cc4089e28b5ebe8910fa84ba589fce1/dst_toolkit_4_4_zoom.lua"},
 {"tk41_minimap","4ac35a2916ffb40fdfe05edf67db2ead88844155/dst_toolkit_4_5_7_minimap.lua"},
 {"tk41_statusplus","dd11efdc405b1a5ae6893e471512dd033ff8486c/dst_toolkit_4_6_5_statusplus.lua"},
 {"tk41_buildgrid","4ac35a2916ffb40fdfe05edf67db2ead88844155/dst_toolkit_4_5_7_buildgrid.lua"},
 {"tk40_events","310eef6b5cc4089e28b5ebe8910fa84ba589fce1/dst_toolkit_4_4_events.lua"},
 {"tk40_ground","dd11efdc405b1a5ae6893e471512dd033ff8486c/dst_toolkit_4_6_5_ground.lua"},
 {"mq18_client","081d8f82c2c33e0004109aae3df069dd8f9919d4/dst_toolkit_4_6_8_client.lua"},
 {"mq18_warly","75241e8877f271b9886a34dcebddabb02e51837a/dst_toolkit_4_7_8_warly.lua"},
 {"mq18_farm","4bf7d94be414669da42a4a86b1e625c885a7d190/dst_toolkit_4_7_8_farm.lua"},
 {"mq18_kitchen","3e30ab89d1ef1261740b890e326365475d81dbee/dst_toolkit_4_7_8_kitchen.lua"},
 {"tk23_danger","3c57f9c4ba72cd26e6b2ee060211a335bb7518a9/dst_toolkit_4_7_8_danger.lua"},
 {"tk23_warehouse","3e0d8d7be53add781e0b78a89c4a29bcf82f2e4b/dst_toolkit_4_7_4_warehouse.lua"},
}
local function still()
 return rawget(_G,"MQ4_BOOT_TOKEN")==token and ThePlayer==bootplayer and bootplayer and bootplayer:IsValid() and bootplayer.HUD==boothud and TheWorld==bootworld
end
local function abort(msg)
 if still() then rawset(_G,"MQ4_BOOT_TOKEN",nil);Networking_SystemMessage("Toolkit: "..msg) end
end
local staged,compiled,fromCache={},{},{}
local manifest={}
manifest["tk45_blueprint"]={72112,"65cbb974"}
manifest["tk41_quickcraft"]={27127,"a1172442"}
manifest["tk41_zoom"]={11368,"e2378d43"}
manifest["tk41_minimap"]={13950,"9b01adf6"}
manifest["tk41_statusplus"]={10762,"94243e83"}
manifest["tk41_buildgrid"]={15365,"7667bf18"}
manifest["tk40_events"]={16546,"9972cb0b"}
manifest["tk40_ground"]={18715,"6f286949"}
manifest["mq18_client"]={86457,"574f50ae"}
manifest["mq18_warly"]={45318,"58f51188"}
manifest["mq18_farm"]={82114,"5fd18683"}
manifest["mq18_kitchen"]={92305,"b55d5efc"}
manifest["tk23_danger"]={84231,"589d4739"}
manifest["tk23_warehouse"]={76022,"102aa042"}
local function hash(data)
 local h=5381;for i=1,#data do h=(h*33+data:byte(i))%4294967296 end;return string.format("%08x",h)
end
local function validBody(i,a)
 if type(a)~="string" then return nil,"отсутствуют данные" end
 local expected=manifest[modules[i][1]]
 if not expected or #a~=expected[1] or hash(a)~=expected[2] then return nil,"контрольная сумма" end
 local loader,e=loadstring(a);if not loader then return nil,e end
 return loader
end
local timeout=bootplayer:DoTaskInTime(90,function() if still() then abort("Загрузка прервана по тайм-ауту. Попробуй снова.") end end)
local function save(i)
 if not still() then return end
 if i>#modules then
  -- A version-scoped cache is written and verified before the public macro
  -- pointer is changed. Old 4.5.4 files remain intact on a partial failure.
  TheSim:SetPersistentString("mq4_pack",s,false,function()
   if not still() then return end
   TheSim:GetPersistentString("mq4_pack",function(ok,value)
    if not still() then return end
    if not ok or value~=s then abort("Не удалось записать запуск. Повтори команду.");return end
    local cache={release="4.7.8",player=bootplayer,hud=boothud,world=bootworld,loaders={},features={}}
    for j,m in ipairs(modules) do cache.loaders[m[1]]=compiled[j] end
    if timeout and timeout.Cancel then timeout:Cancel() end
    rawset(_G,"MQ4_BOOT_TOKEN",nil);launch(cache)
   end)
  end)
  return
 end
 if fromCache[i] then save(i+1);return end
 local storage="tk478_"..modules[i][1]
 TheSim:SetPersistentString(storage,staged[i],false,function()
  if not still() then return end
  TheSim:GetPersistentString(storage,function(ok,value)
   if not still() then return end
   if not ok or value~=staged[i] then abort("Ошибка записи модуля; старая версия не остановлена.");return end
   save(i+1)
  end)
 end)
end
-- Four concurrent requests reduce slow mobile start. A corrupt partial cache
-- is never executed; downloaded code must match the pinned release manifest.
local nextIndex,inflight,complete=1,0,0
local pumping=false
local pump
local function finished(i,a,loader)
 if not still() then return end
 if staged[i] then return end
 staged[i],compiled[i]=a,loader;inflight=inflight-1;complete=complete+1
 if complete==#modules then save(1) elseif not pumping then pump() end
end
local function get(i)
 local tries=0
 local function network()
  if not still() then return end
  tries=tries+1
  local this=tries
  local responded=false
  local function response(a,b,code)
   if responded or not still() or staged[i] or tries~=this then return end;responded=true
   local m,e;if b and (not code or code==200) then m,e=validBody(i,a) end
   if m then finished(i,a,m);return end
   if tries<2 then bootplayer:DoTaskInTime(.5,function() if not staged[i] and tries==this then network() end end)
   else abort("Не удалось загрузить "..modules[i][1]..": "..tostring(e or code or "нет сети")..". Старая версия не остановлена.") end
  end
  local ok,err=pcall(TheSim.QueryServer,TheSim,base..modules[i][2],response,"GET")
  if not ok then response(nil,false,tostring(err)) end
 end
 local checked=false
 local function missing() if not checked and still() then checked=true;network() end end
 TheSim:GetPersistentString("tk478_"..modules[i][1],function(ok,data)
  if not still() or checked then return end
  local loader=ok and validBody(i,data)
  if loader then checked=true;fromCache[i]=true;finished(i,data,loader)
  else
   TheSim:GetPersistentString("tk477_"..modules[i][1],function(oldok,olddata)
    if not still() or checked then return end
    local oldloader=oldok and validBody(i,olddata)
    if oldloader then checked=true;finished(i,olddata,oldloader)
    else
     TheSim:GetPersistentString("tk476_"..modules[i][1],function(olderok,olderdata)
      if not still() or checked then return end
      local olderloader=olderok and validBody(i,olderdata)
      if olderloader then checked=true;finished(i,olderdata,olderloader) else missing() end
     end)
    end
   end)
  end
 end)
 -- Some ports omit callbacks on a missing persistent file. Never stall here.
 if not checked then bootplayer:DoTaskInTime(1.5,missing) end
end
pump=function()
 if pumping or not still() then return end
 pumping=true
 while still() and inflight<4 and nextIndex<=#modules do local i=nextIndex;nextIndex=i+1;inflight=inflight+1;get(i) end
 pumping=false
end
pump()
