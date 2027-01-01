-- DST Toolkit 4.5.8 / native module
-- Compact Combined Status-inspired extension. Original Workshop 376333686
-- reads owner:GetTemperature(), world.state.temperature, season and
-- remainingdaysinseason, moonphase. No native status widget is overwritten.
local SEASONS={autumn={"Осень","acorn",{1,.72,.44,1}},winter={"Зима","ice",{.62,.82,1,1}},spring={"Весна","petals",{.68,.92,.55,1}},summer={"Лето","cutgrass",{1,.85,.43,1}}}
local MOONS={new="Новая",quarter="1/4",half="1/2",threequarter="3/4",full="Полная"}
local WEATHER={snow={"Снег","ice",{.68,.87,1,1}},rain={"Дождь","umbrella",{.67,.85,1,1}},drip={"Капли","umbrella",{.67,.85,1,1}},precip={"Осадки","umbrella",{.67,.85,1,1}},dry={"Сухо","cutgrass",{1,.90,.70,1}}}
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
 -- Phase flags and current rate only; never forecast weather from the season.
 local weather
 if state.issnowing==true then weather="snow"
 elseif state.israining==true then weather=cave and "drip" or "rain"
 elseif finite(state.precipitationrate) and state.precipitationrate>0 then weather="precip"
 elseif state.israining==false and (state.issnowing==false or state.precipitationrate==0) then weather="dry" end
 return {player=temp,world=finite(state.temperature) and state.temperature or nil,season=SEASONS[state.season] and state.season or nil,days=finite(state.remainingdaysinseason) and state.remainingdaysinseason>=0 and state.remainingdaysinseason or nil,moon=not cave and MOONS[state.moonphase] and state.moonphase or nil,weather=weather}
end
-- Klei clock OnSave exposes the exact primary-shard moon-cycle index only
-- on the host. Native phase/waning flags alone do not identify a multi-day slot.
local function moonETA(w,phase)
 if not w or not w.ismastersim or w.ismastershard==false or not phase or (w.HasTag and w:HasTag("cave")) then return nil end
 local clock=(w.net and w.net.components and w.net.components.clock) or (w.components and w.components.clock)
 if not clock or type(clock.OnSave)~="function" then return nil end
 local ok,q=pcall(clock.OnSave,clock);local n=ok and type(q)=="table" and q.mooomphasecycle
 if not finite(n) or n%1~=0 or n<1 or n>20 then return nil end
 -- Cross-check the authoritative slot against native phase, not world-day modulo.
 local expected=n==1 and "new" or n==11 and "full" or (n<=4 or n>=18) and "quarter" or (n<=7 or n>=15) and "half" or "threequarter"
 if expected~=phase then return nil end
 local waxing=w.state and w.state.iswaxingmoon
 if type(waxing)=="boolean" and waxing~=(n<=10) then return nil end
 -- Locked moon phase deliberately stops cycle advancement. When native debug
 -- inspection is available read the flag without altering the clock.
 local d=rawget(_G,"debug")
 if d and type(d.getupvalue)=="function" and type(clock.OnUpdate)=="function" then
  for i=1,64 do
   local yes,k,v=pcall(d.getupvalue,clock.OnUpdate,i)
   if not yes or k==nil then break end
   if k=="_moonphaselocked" and v==true then return nil end
  end
 end
 if n<=10 then return 11-n,"full" end
 return 21-n,"new"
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
 local w=root:AddChild(W("StatusPlus"));w:SetPosition(-174,-152,0);w.MW_bs=1;w._tkHud=true;w._mq4present=true
 w._tkWidth=326;w._tkHeight=68
 local S={root=root,widget=w,hud=p.HUD,width=326,height=68,badges={}};p._tkStatusPlus=S;p._mq4statusplus=w
 local mark=rawget(_G,"TK_HUD_MARK");if mark then mark(w) end
 local anchor=rawget(_G,"TK_HUD_ANCHOR");if anchor then anchor(root) end
 -- Native DST statusdisplays creates round native badges from status_meter;
 -- Combined Status's SeasonClock uses these exact native clock textures.
 -- Independent images with fixed dimensions avoid resizing or replacing the
 -- player's existing statusdisplays heart, hunger, brain or moisture nodes.
 local function atlasimage(parent,tex,size,r,g,b,alpha,kind)
  local atlas="images/hud.xml"
  local has=rawget(_G,"TK_HAS_ASSET")
  if has then local ok,v=pcall(has,atlas,tex);if not ok or not v then return nil end
  elseif TheSim.AtlasContains then local ok,v=pcall(TheSim.AtlasContains,TheSim,atlas,tex);if not ok or not v then return nil end end
  local ok,im=pcall(I,atlas,tex);if not ok or not im then return nil end
  parent:AddChild(im);im:SetPosition(0,0,0);im:ScaleToSize(size,size);im:SetClickable(false)
  local tint=rawget(_G,"TK_HUD_TINT");if tint then tint(w,im,r,g,b,alpha,kind) else im:SetTint(r,g,b,alpha) end
  return im
 end
 local function label(parent,x,y,s,size,width,color)
  local styled=rawget(_G,"TK_HUD_TEXT");if styled then return styled(parent,CHATFONT or NUMBERFONT or UIFONT,size,s,x,y,width,color)end
  local t=parent:AddChild(T(CHATFONT or NUMBERFONT or UIFONT,size,s));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(unpack(color or {1,.94,.79,1}))
  if t.SetRegionSize then t:SetRegionSize(width,size+4);t:SetHAlign(ANCHOR_MIDDLE) end
  return t
 end
 -- All captions and values are inside the native round frame; no item
 -- illustration or tooltip-only label protrudes into the row below.
 local function badge(cx,name,tag,size,titleSize)
  local cell=w:AddChild(W("StatusBadge"..tag));cell:SetPosition(cx,0,0);cell:SetClickable(false)
  local face=atlasimage(cell,"clock_NIGHT.tex",60,.46,.35,.21,1,"panel")
  if not face then
   local draw=rawget(_G,"TK_DRAW_IMAGE")
   if draw then face=draw(cell,"images/button_icons.xml","circle.tex",0,0,60,60,{.55,.49,.40,.95}) end
   local tint=rawget(_G,"TK_HUD_TINT");if tint and face then tint(w,face,.55,.49,.40,.95,"panel") end
  end
  local rim=atlasimage(cell,"clock_rim.tex",62,1,.86,.61,1,"icon")
  local q={root=cell,face=face,rim=rim,title=label(cell,0,13,name,titleSize or 17,57,{1,.96,.83,1}),value=label(cell,0,-10,"—",size or 22,58)}
  S.badges[#S.badges+1]=q
  return q
 end
 local a=badge(-132,"Герой","ТЕЛ")
 local b=badge(-66,"Мир","МИР")
 local c=badge(0,"Сезон","СЕЗ")
 local e=badge(66,"Погода","ОС",18,16)
 local d=badge(132,"Луна","ЛУН",22,15)
 -- No tooltip-only information on a touchscreen; short value and separate label.
 local function write(t,key,v,color)
  if t[key]~=v then t[key]=v;t.value:SetString(v) end
  local code=table.concat(color,",")
  if t.col~=code then
   t.col=code;t.value:SetColour(unpack(color))
   -- Same native circular footprint, muted value-colour accent on rim only.
   if t.rim then local tint=rawget(_G,"TK_HUD_TINT");local r,g,b=.58+.42*color[1],.46+.43*color[2],.32+.45*color[3]
    if tint then tint(w,t.rim,r,g,b,1,"icon")else t.rim:SetTint(r,g,b,1)end
   end
  end
 end
 local function tick()
  if ThePlayer~=p or p._tkStatusPlus~=S or p.HUD~=S.hud or not w.inst:IsValid() then
   if S.task then S.task:Cancel() end
   if root.inst and root.inst:IsValid() then root:Kill() end
   if p._tkStatusPlus==S then p._tkStatusPlus=nil;p._mq4statusplus=nil end
   return
  end
  if not TheWorld then S.data=nil;for _,badge in ipairs(S.badges) do write(badge,"v","—",{.82,.77,.69,1}) end;return end
  local q=read(p,TheWorld);S.data=q
  write(a,"v",deg(q.player),tempcolor(q.player));write(b,"v",deg(q.world),tempcolor(q.world))
  local sea=SEASONS[q.season]
  local title=sea and sea[1] or "Сезон"
  if c.name~=title then c.name=title;c.title:SetString(title) end
  local days=q.days
  if days~=nil and not sea then days=nil end
  local remain=days==10000 and "∞" or days and tostring(math.floor(days+.5)).."д" or "—"
  write(c,"v",remain,sea and sea[3] or {.82,.77,.69,1})
  local weather=WEATHER[q.weather]
  
  write(e,"v",weather and weather[1] or "—",weather and weather[3] or {.82,.77,.69,1})
  local phase=MOONS[q.moon] or "Луна"
  if q.moon and q.moon~="new" and q.moon~="full" and type(TheWorld.state.iswaxingmoon)=="boolean" then phase=phase..(TheWorld.state.iswaxingmoon and "↑" or "↓") end
  local days,target=moonETA(TheWorld,q.moon);q.moonDays=days;q.moonTarget=target
  local heading=days and (target=="full" and "До полн." or "До нов.") or phase
  if d.name~=heading then d.name=heading;d.title:SetString(heading)end
  local countdown=days and tostring(days).."д" or "—"
  write(d,"v",countdown,{.83,.91,1,1})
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
