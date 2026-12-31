-- DST Toolkit 4.1 / native module
-- Compact Combined Status-inspired extension. Original Workshop 376333686
-- reads owner:GetTemperature(), world.state.temperature, season and
-- remainingdaysinseason, moonphase. No native status widget is overwritten.
local SEASONS={autumn={"Осень","acorn",{1,.72,.44,1}},winter={"Зима","ice",{.62,.82,1,1}},spring={"Весна","petals",{.68,.92,.55,1}},summer={"Лето","cutgrass",{1,.85,.43,1}}}
local MOONS={new="Новолуние",quarter="Четверть",half="Половина",threequarter="3/4",full="Полнолуние"}
local function finite(n) return type(n)=="number" and n==n and n~=math.huge and n~=-math.huge end
local function read(p,w)
 local state=w and w.state or {}
 local temp=nil
 if p and not (p.HasTag and p:HasTag("playerghost")) then
  if type(p.GetTemperature)=="function" then local ok,v=pcall(p.GetTemperature,p);if ok and finite(v) then temp=v end end
  -- A real authoritative host value, never a guess on a guest.
  if temp==nil and w and w.ismastersim then
   local c=p.components and p.components.temperature
   if c then
    if type(c.GetCurrent)=="function" then local ok,v=pcall(c.GetCurrent,c);if ok and finite(v) then temp=v end end
    if temp==nil and finite(c.current) then temp=c.current end
   end
  end
 end
 local cave=w and w.HasTag and w:HasTag("cave")
 return {player=temp,world=finite(state.temperature) and state.temperature or nil,season=SEASONS[state.season] and state.season or nil,days=finite(state.remainingdaysinseason) and state.remainingdaysinseason>=0 and state.remainingdaysinseason or nil,moon=not cave and MOONS[state.moonphase] and state.moonphase or nil}
end
local function deg(n)
 if not finite(n) then return "—" end
 local i=n>=0 and math.floor(n+.5) or math.ceil(n-.5)
 return (i>0 and "+" or "")..i.."°"
end
local function tempcolor(n)
 if not finite(n) then return {.82,.77,.69,1} end
 -- Informational color buckets, not promises about character-specific freeze thresholds.
 return n<5 and {.63,.82,1,1} or n>45 and {1,.67,.40,1} or {1,.94,.79,1}
end
local function module(on)
 local p=assert(ThePlayer,"Войди в мир")
 local old=p._tkStatusPlus
 if old then if old.task then old.task:Cancel() end;if old.root and old.root.inst and old.root.inst:IsValid() then old.root:Kill() end end
 p._tkStatusPlus=nil;p._mq4statusplus=nil
 if not on then return true end
 local W=require("widgets/widget");local I=require("widgets/image");local T=require("widgets/text")
 local root=p.HUD:AddChild(W("StatusPlusAnchor"))
 root:SetHAnchor(ANCHOR_RIGHT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0)
 local w=root:AddChild(W("StatusPlus"));w:SetPosition(-154,-152,0);w.MW_bs=1;w._tkHud=true;w._mq4present=true
 local S={root=root,widget=w,hud=p.HUD};p._tkStatusPlus=S;p._mq4statusplus=w
 local mark=rawget(_G,"TK_HUD_MARK");if mark then mark(w) end
 local anchor=rawget(_G,"TK_HUD_ANCHOR");if anchor then anchor(root) end
 local function box(x,y,ww,hh,r,g,b,a)
  local im=w:AddChild(I("images/global.xml","square.tex"));im:SetPosition(x,y,0);im:ScaleToSize(ww,hh);im:SetClickable(false)
  local tint=rawget(_G,"TK_HUD_TINT");if tint then tint(w,im,r,g,b,a,"panel") else im:SetTint(r,g,b,a) end
  return im
 end
 local function label(x,y,s,size,width,color)
  local t=w:AddChild(T(CHATFONT or NUMBERFONT or UIFONT,size,s));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(unpack(color or {1,.94,.79,1}))
  if t.SetRegionSize then t:SetRegionSize(width,size+6);t:SetHAlign(ANCHOR_MIDDLE) end
  return t
 end
 -- Four tiny badges, high contrast and only one background layer, no native HP duplication.
 box(0,0,282,94,.065,.044,.026,.98)
 box(0,45,272,2,.80,.62,.34,.90)
 box(0,0,262,1,.62,.47,.29,.70)
 box(0,0,1,78,.62,.47,.29,.70)
 local function tile(cx,cy,name,prefab,tag)
  local bind=rawget(_G,"MQ4_ICON_BIND")
  local icon=bind and bind(w,prefab,cx-47,cy,32,tag)
  return {title=label(cx+15,cy+11,name,16,105,{.90,.82,.67,1}),value=label(cx+15,cy-10,"—",20,105),icon=icon}
 end
 local a=tile(-70,23,"Персонаж","heatrock","ТЕЛ")
 local b=tile(70,23,"Мир","thermal_measurer","МИР")
 local c=tile(-70,-23,"Сезон",nil,"СЕЗ")
 local d=tile(70,-23,"Луна","moonrocknugget","ЛУН")
 -- No tooltip-only information on a touchscreen; show duration and exact named moon phase.
 local function write(t,key,v,color)
  if t[key]~=v then t[key]=v;t.value:SetString(v) end
  local code=table.concat(color,",")
  if t.col~=code then t.col=code;t.value:SetColour(unpack(color)) end
 end
 local function tick()
  if ThePlayer~=p or p._tkStatusPlus~=S or p.HUD~=S.hud or not w.inst:IsValid() then
   if S.task then S.task:Cancel() end
   if root.inst and root.inst:IsValid() then root:Kill() end
   if p._tkStatusPlus==S then p._tkStatusPlus=nil;p._mq4statusplus=nil end
   return
  end
  if not TheWorld then S.data=nil;return end
  local q=read(p,TheWorld);S.data=q
  write(a,"v",deg(q.player),tempcolor(q.player));write(b,"v",deg(q.world),tempcolor(q.world))
  local sea=SEASONS[q.season]
  local title=sea and sea[1] or "Сезон"
  if c.name~=title then c.name=title;c.title:SetString(title);if c.icon then c.icon(sea and sea[2] or nil) end end
  local days=q.days
  if days~=nil and not sea then days=nil end
  local remain=days==10000 and "∞" or days and tostring(math.floor(days+.5)).." дн." or "—"
  write(c,"v",remain,sea and sea[3] or {.82,.77,.69,1})
  write(d,"v",MOONS[q.moon] or "—",{.78,.85,1,1})
 end
 S.tick=tick
 if TheSim.GetPersistentString then
  TheSim:GetPersistentString("mw_bp_pos",function(ok,data)
   if ok and data and p._tkStatusPlus==S and w.inst:IsValid() then for l in data:gmatch("[^\n]+") do local n,x,y=l:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$");if n=="_mq4statusplus" and tonumber(x) and tonumber(y) then w:SetPosition(tonumber(x),tonumber(y),0);break end end end
  end)
  TheSim:GetPersistentString("mw_bp_mult",function(ok,data)
   if ok and data and p._tkStatusPlus==S and w.inst:IsValid() then for l in data:gmatch("[^\n]+") do local n,v=l:match("^([^=]+)=([%d%.]+)$");if n=="_mq4statusplus" and tonumber(v) then local m=math.max(.4,math.min(2.5,tonumber(v)));w.MW_mult=m;w:SetScale(m,m,m);break end end end
  end)
 end
 tick()
 S.task=p:DoPeriodicTask(.5,function()
  local ok,e=pcall(tick)
  if not ok and not S.reported then S.reported=true;print("Toolkit statusplus: "..tostring(e)) end
 end,.5)
 return true
end
return module
