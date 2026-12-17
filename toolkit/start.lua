-- Compass: attach to live QoL or start pinned R72 on a clean client.
local p=rawget(_G,"ThePlayer")
local function msg(s) (rawget(_G,"Networking_SystemMessage") or print)("Компас • "..s) end
if not p or not p.HUD or not TheFrontEnd then msg("Войди в мир и выбери Local");return end
local hud=p.HUD
local function get(k) return rawget(_G,k) end
local function here() return p==ThePlayer and p:IsValid() and p.HUD==hud end
local function busy() return get("MQ4_BOOT_TOKEN") end
local names={"MQ4_IS_ON","MQ4_AVAILABLE","MQ4_APPLY_NOW","MQ196_PENDING","MQ4_OPEN_MENU"}
local function check()
 local missing={}
 for _,k in ipairs(names) do if type(get(k))~="function" then missing[#missing+1]=k end end
 local b=get("MQ192_BRIDGE")
 if b and b.owner and b.owner~=p then return "Другая сессия QoL. Запусти свою версию заново" end
 if #missing==0 then return "ready" end
 if #missing<#names or p._mq4menu or p._mq4 or p._mq7 or p._mq6 or p._mqstore or p._mqkitchen or p._mq178r or p._bHUD or p._mq4mobhp or (hud.controls and hud.controls.hpb) or get("MQ4_MODULE_CACHE") or b then
  return "Найден старый HUD. Не хватает "..table.concat(missing,", ")
 end
 return "empty"
end
if p._stk_start and p._stk_start.hud==hud then msg("Запуск уже идёт");return end
local token={hud=hud}
p._stk_start=token
local function current() return here() and p._stk_start==token end
local function done(s)
 if p._stk_start~=token then return end
 p._stk_start=nil
 if s and here() then msg(s) end
end
local function delay(t,fn)
 local timer=p.DoStaticTaskInTime or p.DoTaskInTime
 timer(p,t,function()
  if not current() then done();return end
  local ok,e=pcall(fn);if not ok then done(tostring(e)) end
 end)
end
local function attach()
-- Compass 1.0 | optional client panel for Mobile QoL. Session only.
local p=rawget(_G,"ThePlayer")
local function say(s) (rawget(_G,"Networking_SystemMessage") or print)("Компас • "..tostring(s)) end
if not p or not p.HUD then say("Войди в мир и выбери Local");return end
local hud=p.HUD
local function get(k) return rawget(_G,k) end
local function alive(w) return w and w.inst and w.inst:IsValid() end
local function kill(w) if alive(w) then w:Kill() end end
local function ready()
 for _,k in ipairs({"MQ4_IS_ON","MQ4_AVAILABLE","MQ4_APPLY_NOW","MQ196_PENDING","MQ4_OPEN_MENU"}) do
  if type(get(k))~="function" then return false end
 end
 local bridge=get("MQ192_BRIDGE")
 return not get("MQ4_BOOT_TOKEN") and (not bridge or not bridge.owner or bridge.owner==p)
end
if not ready() then say("Сначала запусти свою версию QoL и дождись загрузки");return end
local W=require("widgets/widget")
local I=require("widgets/image")
local B=require("widgets/imagebutton")
local T=require("widgets/text")
local Screen=require("widgets/screen")
local fe=TheFrontEnd
local old=p._stk_compass
if old then if not old.stop or not old.stop() then say("Закрой открытое окно");return end end
local st={tab=1}
local now=get("GetStaticTime") or get("GetTime")
local function current() return ThePlayer==p and p.HUD==hud and p:IsValid() and p._stk_compass==st end
local function active() return fe:GetActiveScreen() end
local function rgb(s) return {tonumber(s:sub(1,2),16)/255,tonumber(s:sub(3,4),16)/255,tonumber(s:sub(5,6),16)/255} end
local ink,paper,gold,soft,sea,red,base,row,line,dim=rgb("101719"),rgb("F9EDD1"),rgb("ECC077"),rgb("BDB7A5"),rgb("83D9B6"),rgb("FE977F"),rgb("1B2527"),rgb("243133"),rgb("705736"),rgb("394344")
local function tint(q,c,a) q:SetTint(c[1],c[2],c[3],a or 1) end
local function color(t,c) t:SetColour(c[1],c[2],c[3],1) end
local function box(o,x,y,w,h,c,angle,a)
 local q=o:AddChild(I("images/global.xml","square.tex"))
 q:SetClickable(false);q:SetPosition(x,y,0);q:ScaleToSize(w,h);tint(q,c,a)
 if angle and q.SetRotation then q:SetRotation(angle) end
 return q
end
local function label(o,x,y,n,s,c,width)
 local t=o:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,n,s))
 t:SetClickable(false);t:SetPosition(x,y,0);color(t,c)
 if width and t.SetRegionSize then t:SetRegionSize(width,n+10);t:SetHAlign(ANCHOR_LEFT) end
 return t
end
local function button(o,x,y,w,h,c,fn)
 local b=o:AddChild(B("images/global.xml","square.tex","square.tex","square.tex","square.tex"))
 b:SetPosition(x,y,0);b.scale_on_focus=false;b.move_on_click=false
 if b.SetFocusScale then b:SetFocusScale(1,1,1) end
 if b.ForceImageSize then b:ForceImageSize(w,h) else b.size_x=w;b.size_y=h;b.image:ScaleToSize(w,h) end
 if b.SetImageNormalColour then b:SetImageNormalColour(c[1],c[2],c[3],1) end
 if b.SetImageFocusColour then b:SetImageFocusColour(c[1]+.06,c[2]+.06,c[3]+.06,1) end
 tint(b.image,c)
 b:SetOnClick(function() if current() then local ok,e=pcall(fn);if not ok then say(e) end end end)
 return b
end
-- Local drawing primitives. No file paths outside the native atlas.
local function glyph(o,x,y,key,c,s)
 local function d(a,b,w,h,r,col) box(o,x+a*s,y+b*s,w*s,h*s,col or c,r) end
 local function gem(a,b,n,col) d(a,b,n,n,45,col) end
 local function plus(a,b,n,col) d(a,b,n,4,0,col);d(a,b,4,n,0,col) end
 local function rim(n) gem(0,0,n,c);gem(0,0,n-5,ink) end
 local function star() d(0,0,3,36);d(0,0,30,3);gem(0,0,10,paper);gem(0,0,5,ink) end
 local function pot() d(0,-4,23,14);d(0,4,32,4);d(0,-12,15,3);d(-5,12,3,8,-20,paper);d(5,13,3,9,20,paper) end
 local function book() d(-8,0,13,24,-6);d(8,0,13,24,6);d(0,-1,2,25,0,paper);d(-8,5,8,2,0,ink);d(8,5,8,2,0,ink) end
 local function sprout() d(0,-6,3,19);d(-6,4,14,7,-34);d(6,9,15,7,34);d(0,-14,22,3,0,gold) end
 local function clock() rim(22);d(0,4,3,10,0,paper);d(4,0,10,3,0,paper);d(0,17,7,3) end
 local function chest() d(0,0,30,22);d(0,2,31,3,0,ink);d(-10,0,2,22,0,ink);d(10,0,2,22,0,ink);d(0,0,6,8,0,paper) end
 local function horns() d(-12,7,6,17,-28);d(12,7,6,17,28);gem(0,-1,19);d(0,-8,17,8,0,paper);d(-4,-8,2,3,0,ink);d(4,-8,2,3,0,ink) end
 if key=="compass" then rim(23);star()
 elseif key=="boss" then d(0,-5,26,12);gem(-11,5,9);gem(11,5,9);gem(0,9,11);d(0,-14,25,2,0,paper);gem(0,-4,6,ink)
 elseif key=="mobhp" or key=="heal" then gem(0,-3,18);gem(-7,5,12);gem(7,5,12);if key=="heal" then plus(0,0,14,ink) else d(0,0,17,3,0,ink) end
 elseif key=="damage" then d(-4,7,8,21,32);d(4,-7,8,21,32);d(0,0,17,5,0,paper)
 elseif key=="buff" then star();plus(12,11,8,gold)
 elseif key=="speed" then for _,a in ipairs({-7,5}) do d(a,6,16,5,40);d(a,-6,16,5,-40) end
 elseif key=="light" or key=="localburn" then d(0,0,17,21);d(0,0,10,15,0,ink);d(0,12,23,4);d(0,-12,23,4);gem(0,16,6);gem(0,-1,6,paper);if key=="localburn" then plus(13,-9,9,sea) end
 elseif key=="fuel" then gem(0,-5,16);d(0,4,6,18);gem(-2,-6,5,paper)
 elseif key=="fire" or key=="day" or key=="ride" then clock();if key=="fire" then gem(10,-10,8,red) elseif key=="day" then plus(-12,12,9,gold) else d(10,-11,11,4,30,gold) end
 elseif key=="store" or key=="gather" then chest();if key=="gather" then plus(11,10,14,sea) end
 elseif key=="fishing" then gem(-4,0,17);d(11,0,7,15);d(-8,2,3,3,0,ink);d(-5,14,5,3,0,paper)
 elseif key=="till" then for i=-1,1 do d(i*10,0,4,25,24) end;d(0,-14,30,2,0,gold)
 elseif key=="farm" or key=="crop" then sprout();if key=="crop" then gem(-10,12,7,gold) end
 elseif key=="cook" or key=="kitchen" then pot();if key=="kitchen" then plus(12,-10,11,sea) end
 elseif key=="book" or key=="smartpot" then book();if key=="smartpot" then gem(8,-6,7,ink) end
 elseif key=="food" then gem(0,-3,19);d(4,12,13,5,29,sea);d(-4,1,4,7,23,paper)
 elseif key=="beef" or key=="mountstats" then horns();if key=="mountstats" then plus(12,-10,10,sea) end
 else star() end
end
local tabs={
 {"Здоровье",red,{"boss","HP босса"},{"mobhp","HP существ"},{"damage","Числа урона"},{"buff","Эффекты"},{"heal","Автолечение"}},
 {"Освещение",gold,{"light","Автосвет"},{"fuel","Заправка фонаря"},{"localburn","Запас света"},{"fire","Время горения"},{"day","Смена суток"}},
 {"Ресурсы",sea,{"store","Умный склад"},{"gather","Автосбор"},{"fishing","Рыбалка"},{"farm","Автоогород"},{"crop","Рост растений"}},
 {"Кухня",rgb("FFAC78"),{"kitchen","Умная кухня"},{"cook","Результат казана"},{"smartpot","Подбор рецептов"},{"food","Свойства еды"},{"book","Рецепты Варли"}},
 {"Действия",rgb("A6C7E9"),{"speed","Смена экипировки"},{"beef","Бифало"},{"ride","Время езды"},{"mountstats","Бифало верхом"},{"till","Вспашка"}}
}
local function query(k)
 if not current() or not ready() or st.apply~=get("MQ4_APPLY_NOW") then return nil,"Обнови панель" end
 local ok,on=pcall(get("MQ4_IS_ON"),k)
 if not ok or type(on)~="boolean" then return nil,"Нет данных" end
 local good,pending=pcall(get("MQ196_PENDING"),k)
 if not good or pending then return nil,"Ожидание" end
 if not on then
  local yes,allowed=pcall(get("MQ4_AVAILABLE"),k)
  if not yes or not allowed then return nil,"Нет доступа" end
 end
 return on,on and "Включено" or "Выключено"
end
local function close()
 local s=st.screen
 if not s then return true end
 if alive(s) then
  if active()~=s then return false end
  fe:PopScreen(s)
 end
 st.screen=nil;st.armed=nil;st.rows=nil;st.refresh=nil;st.fitted=nil
 if current() and active()==st.menu and alive(st.menu) and st.changed then pcall(st.menu.Refresh,st.menu) end
 st.changed=nil
 return true
end
function st.stop()
 if not close() then return false end
 if st.watch then st.watch:Cancel();st.watch=nil end
 kill(st.launch);st.launch=nil
 if p._stk_compass==st then p._stk_compass=nil end
 return true
end
local function show()
 if not current() or not ready() or st.screen or active()~=st.menu then return end
 local screen=Screen("STCompass")
 st.screen=screen;st.apply=get("MQ4_APPLY_NOW")
 local ok,err=pcall(function()
 local root=screen:AddChild(W("CompassRoot"))
 root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_MIDDLE);root:SetScaleMode(SCALEMODE_PROPORTIONAL)
 local function fit()
  local sw,sh=TheSim:GetScreenSize()
  if sw==st.sw and sh==st.sh and st.fitted==root then return end
  root:SetScale(1,1,1)
  local sc=root:GetWorldScale()
  if sc.x>0 and sc.y>0 then local m=math.min(1,sw*.96/(1190*sc.x),sh*.94/(670*sc.y));root:SetScale(m,m,m) end
  st.sw,st.sh,st.fitted=sw,sh,root
 end
 fit()
 box(root,0,0,5000,5000,ink,nil,.88)
 box(root,0,0,1180,654,line);box(root,0,0,1176,650,base)
 box(root,0,281,1172,84,ink);box(root,0,238,1172,2,line)
 glyph(root,-534,282,"compass",gold,1.26)
 label(root,-409,284,38,"Компас",paper)
 label(root,63,282,24,"Изменения только на этот сеанс",soft)
 local back=button(root,463,282,190,57,dim,close);label(back,0,0,26,"Назад в QoL",paper)
 local msg=label(root,0,-285,24,"Сохранённые настройки меняются в меню QoL",soft)
 local nav={}
 local page
 local function update()
  if not st.rows then return end
  if st.armed and now()>st.untilTime then st.armed=nil;msg:SetString("Подтверждение отменено") end
  for _,r in ipairs(st.rows) do
   local on,name=query(r.key)
   local armed=st.armed==r.key and on==true
   local caption=armed and "Отключить?" or name
   local c=armed and red or on==true and sea or on==false and soft or gold
   if r.last~=caption then
    r.last=caption;r.status:SetString(caption);color(r.status,c);tint(r.mark,c)
   end
   local detail=""
   if on and type(get("MQ4_ACTIVITY"))=="function" then
    local yes,a=pcall(get("MQ4_ACTIVITY"),r.key)
    if yes and type(a)=="string" then detail=a end
   end
   if r.info~=detail then
    r.info=detail;r.sub:SetString(detail);r.title:SetPosition(-138,detail=="" and 0 or 13,0)
   end
  end
 end
 local function toggle(k)
  if active()~=screen or not alive(st.menu) or get("MW_CSS_INSTANCE")~=st.menu then return end
  local on,why=query(k)
  if on==nil then st.armed=nil;msg:SetString(why.." • проверь раздел в QoL");update();return end
  if on and (st.armed~=k or now()>st.untilTime) then
   st.armed=k;st.untilTime=now()+4;msg:SetString("Нажми ещё раз в течение 4 секунд, чтобы отключить");update();return
  end
  st.armed=nil
  if now()<(st.cool or 0) then update();return end
  st.cool=now()+.32
  local yes,result=pcall(st.apply,k,not on)
  st.changed=true
  local actual=query(k)
  if not yes or result~=true or actual~=(not on) then msg:SetString("Изменение не подтверждено • проверь QoL")
  else msg:SetString(on and "Отключено до конца сеанса" or "Включено на этот сеанс") end
  update()
 end
 local function draw(i)
  st.tab=i;st.armed=nil;st.rows={}
  kill(page);page=root:AddChild(W("CompassPage"))
  local g=tabs[i]
  for j,n in ipairs(nav) do color(n.t,j==i and g[2] or soft);tint(n.bar,j==i and g[2] or dim) end
  for j=1,5 do
   local k,name=g[j+2][1],g[j+2][2]
   local b=button(page,133,178-(j-1)*94,870,86,row,function() toggle(k) end)
   box(b,-384,0,64,64,ink);glyph(b,-384,0,k,g[2],1.28)
   local title=label(b,-138,0,30,name,paper,390)
   local sub=label(b,-138,-19,21,"",soft,390)
   local mark=box(b,177,0,10,10,soft,45)
   local status=label(b,301,0,26,"",paper)
   st.rows[j]={key=k,title=title,sub=sub,mark=mark,status=status}
  end
  msg:SetString("Сохранённые настройки меняются в меню QoL");update()
 end
 for i,g in ipairs(tabs) do
  local idx=i
  local b=button(root,-443,178-(i-1)*94,248,86,ink,function() draw(idx) end)
  nav[i]={bar=box(b,-120,0,5,80,dim),t=label(b,0,0,28,g[1],soft)}
 end
 draw(st.tab)
 local inherited=screen.OnControl
 screen.OnControl=function(self,c,down)
  if c==CONTROL_CANCEL and not down then close();return true end
  if inherited then return inherited(self,c,down) end
 end
 st.refresh=function() fit();update() end
 fe:PushScreen(screen)
 end)
 if not ok then
  if active()==screen then close() else kill(screen);st.screen=nil end
  say(err)
 end
end
local function tick()
 if not current() then st.stop();return end
 if st.screen then
  if not alive(st.screen) then close()
  elseif active()==st.screen then
   if not alive(st.menu) or get("MW_CSS_INSTANCE")~=st.menu then close() else st.refresh() end
  end
  return
 end
 local m=get("MW_CSS_INSTANCE")
 if st.menu and not alive(st.menu) then st.menu=nil;st.launch=nil end
 if not m or m~=active() or not ready() or not alive(m) or not alive(m.root) or not m.BuildQoL or not m.Refresh or not m.tabs or not m.pgt then return end
 if m==st.menu and alive(st.launch) then return end
 kill(st.launch);st.menu=m
 local b=button(m.root,408,301,76,54,ink,show);st.launch=b
 glyph(b,0,0,"compass",gold,1.09)
end
local function watch()
 local ok,e=pcall(tick)
 if not ok then st.stop();say(e) end
end
local timer=hud.inst.DoStaticPeriodicTask or hud.inst.DoPeriodicTask
if not timer then say("Таймер интерфейса недоступен");return end
st.watch=timer(hud.inst,.35,watch)
p._stk_compass=st
watch()
if current() then say("Открой QoL и нажми золотой компас рядом с «Закрыть»") end
end
local function finish()
 local ok,e=pcall(attach)
 if ok then done() else done(tostring(e)) end
end
local tries=0
local function wait()
 if not current() then done();return end
 if busy() then
  tries=tries+1
  if tries>480 then done("QoL ещё загружается. Повтори после появления меню");return end
  delay(.5,wait);return
 end
 local state=check()
 if state=="ready" then finish()
 elseif state=="empty" then done("R72 не запустилась. Проверь сообщение QoL")
 else done(state) end
end
local function start()
 if busy() then msg("Жду завершения загрузки QoL");wait();return end
 local state=check()
 if state=="ready" then finish();return end
 if state~="empty" then done(state);return end
 msg("Загружаю R72. Закрой консоль")
 local url="https://raw.githubusercontent.com/wellsmoke93-cmd/dst-mobile-qol./17f1cc722eba2ee523ede8d15411f8bc6dacd6df/qol_v209_r49_touch_v2_native_r2_farm_r72_focus_review.lua"
 local settled=false
 delay(35,function() if not settled then settled=true;done("Нет ответа от GitHub") end end)
 TheSim:QueryServer(url,function(a,b,c)
  if settled or not current() then return end
  settled=true
  local ok,e=pcall(function()
   if busy() or check()~="empty" then wait();return end
   if not b or type(a)~="string" or #a==0 or (type(c)=="number" and c~=200) then done("Загрузка R72: "..tostring(c));return end
   local f,err=loadstring(a);if not f then done(tostring(err));return end
   f();wait()
  end)
  if not ok then done(tostring(e)) end
 end,"GET")
end
local ok,e=pcall(start)
if not ok then done(tostring(e)) end
