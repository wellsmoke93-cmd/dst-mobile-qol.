-- R64 native QoL menu. Persistent widgets, one screen, one transaction at a time.
local Screen=require("widgets/screen")
local Widget=require("widgets/widget")
local Text=require("widgets/text")
local Image=require("widgets/image")
local ImageButton=require("widgets/imagebutton")
local groups={
 {"Бой",{{"speed","Оружие и скорость"},{"heal","Автолечение"},{"boss","Здоровье босса"},{"mobhp","Здоровье существ"},{"damage","Числа урона"},{"buff","Таймеры эффектов"}}},
 {"Свет",{{"light","Автосвет"},{"fuel","Заправка фонаря"},{"localburn","Таймер света"},{"fire","Время горения"},{"day","Смена времени суток"}}},
 {"Ресурсы",{{"store","Умный склад"},{"gather","Автосбор"},{"fishing","Авторыбалка"}}},
 {"Огород",{{"till","Вспашка грядок"},{"farm","Автоогород"},{"crop","План посадки"}}},
 {"Кухня",{{"kitchen","Умная кухня"},{"cook","Казан: результат"},{"smartpot","Подбор рецептов"},{"food","Свойства еды"},{"book","Рецепты Варли"}}},
 {"Бифало",{{"beef","Показатели бифало"},{"ride","Таймер езды"},{"mountstats","Бифало верхом"}}},
}
local function now() return GetStaticTime and GetStaticTime() or GetTime() end
local function valid(w) return w and w.inst and w.inst:IsValid() end
local function get(k) return rawget(_G,k) end
local function call(k,...) local f=get(k);if type(f)~="function" then return nil end;return f(...) end
local function notify(s) if Networking_SystemMessage then Networking_SystemMessage(tostring(s)) end end
local function keyline(line)
 if type(line)~="string" or not line:find('LTheSim:GetPersistentString("mq4_pack"',1,true) then return nil end
 return line:match('assert%(loadstring%(s%)%)%(%)%("([%w_]+)",true%)')
end
local function lines(s)
 local a={};for l in (s or ""):gmatch("[^\r\n]+") do a[#a+1]=l end;return a
end
local function command(k)
 return 'LTheSim:GetPersistentString("mq4_pack",function(o,s) local a,e=pcall(function() assert(o and s,"Install QoL first");assert(loadstring(s))()('..string.format("%q",k)..',true) end);if not a then Networking_SystemMessage(tostring(e)) end end) --M'
end
local function edit(a,k,add)
 local out={};for _,l in ipairs(lines(a)) do if keyline(l)~=k then out[#out+1]=l end end
 if add then out[#out+1]=command(k) end;return table.concat(out,"\n")
end
local function state(a,b)
 local out={};for _,l in ipairs(lines(b)) do local k=keyline(l);if k then out[k]="off" end end
 for _,l in ipairs(lines(a)) do local k=keyline(l);if k then out[k]="on" end end;return out
end
-- Pure helpers are available to the repository test harness without creating a screen.
if get("MQ64_TEST") then return {keyline=keyline,command=command,edit=edit,state=state} end
local function fittext(t,s,w,h,size)
 s=tostring(s or "");local f=get("MQ57_FIT")
 if f and f(t,s,w,h,size,math.min(18,size),true) then return end
 if t.ResetRegionSize then t:ResetRegionSize() end;t:SetSize(size);t:SetString(s)
 local width=t:GetRegionSize();if type(width)=="number" and width>w then t:SetSize(math.max(14,math.floor(size*w/width))) end
 t:SetRegionSize(w,h)
end
local function label(root,x,y,w,h,size,s)
 local t=root:AddChild(Text(CHATFONT or UIFONT,size,""));t:SetPosition(x,y);t:SetClickable(false);t:SetColour(.94,.94,.88,1)
 t._mqText=function(v) if t._mqLast~=v then t._mqLast=v;fittext(t,v,w,h,size) end end;t._mqText(s);return t
end
local function box(root,x,y,w,h)
 local f=get("MQ50_FRAME");if f then return f(root,x,y,w,h) end
 local im=root:AddChild(Image("images/global.xml","square.tex"));im:SetPosition(x,y);im:ScaleToSize(w,h);im:SetTint(.12,.09,.06,.96);im:SetClickable(false)
end
local function button(root,x,y,w,h,s,fn)
 local b=root:AddChild(ImageButton("images/global.xml","square.tex","square.tex","square.tex"))
 b:SetPosition(x,y);b.scale_on_focus=false;b.move_on_click=false
 if b.ForceImageSize then b:ForceImageSize(w,h) else b.size_x=w;b.size_y=h;b.image:ScaleToSize(w,h) end
 if b.SetNormalScale then b:SetNormalScale(1,1,1) end;if b.SetFocusScale then b:SetFocusScale(1,1,1) end
 local skin=get("MQ50_BUTTON");if skin then skin(b,w,h) else b.image:SetTint(.25,.32,.30,1) end
 local t=label(b,0,0,w-10,h-6,26,s);if b.MQ51_nativeButton then t:SetColour(.18,.105,.05,1) end
 b._mqText=t._mqText
 b:SetOnClick(function() local ok,e=pcall(fn);if not ok then notify("QoL меню: "..tostring(e)) end end)
 return b
end
local function enabled(b,on) if b._mqEnabled==on then return end;b._mqEnabled=on;if on then b:Enable() else b:Disable() end end
local function read(k,cb)
 local done=false
 local function finish(v) if done then return end;done=true;cb(v) end
 local ok=pcall(TheSim.GetPersistentString,TheSim,k,function(yes,s) finish(yes and type(s)=="string" and s or "") end)
 if not ok then finish(nil) end
end
local function write(k,s,cb)
 local done=false
 local function finish(ok) if done then return end;done=true;cb(ok~=false) end
 local ok=pcall(TheSim.SetPersistentString,TheSim,k,s,false,finish);if not ok then finish(false) end
end
local Menu=Class(Screen,function(self,owner,legacy)
 Screen._ctor(self,"QoLNativeMenu")
 self.owner,self.legacy=owner,legacy;self.group=math.max(1,math.min(#groups,tonumber(get("MQ4_LAST_GROUP")) or 1));self.page=1;self.saved={};self.ready=false;self.readAt=now();self.rows={};self.tabs={}
 self.root=self:AddChild(Widget("QoLMenuRoot"));local r=self.root
 r:SetHAnchor(ANCHOR_MIDDLE);r:SetVAnchor(ANCHOR_MIDDLE);r:SetScaleMode(SCALEMODE_PROPORTIONAL)
 box(r,0,0,1000,556)
 label(r,-397,238,160,50,32,"QoL R64")
 self.lang=button(r,-240,238,128,50,"RU / EN",function()
  local f=get("MQ57_LANGUAGE");if f then local l=f();f(l=="en" and "ru" or "en");self:Refresh() end
 end)
 self.pause=button(r,-76,238,184,50,"Пауза",function() owner._mqpause=not owner._mqpause;self:Refresh() end)
 button(r,108,238,164,50,"HUD / Вид",function() self:OpenHUD() end)
 button(r,285,238,164,50,"Настройки",function() self:Tools() end)
 button(r,430,238,104,50,"×",function() self:Close() end)
 self.subtitle=label(r,88,181,760,40,27,"")
 for i,g in ipairs(groups) do local idx=i;self.tabs[i]=button(r,-395,166-(i-1)*60,174,52,g[1],function() self.group=idx;self.page=1;rawset(_G,"MQ4_LAST_GROUP",idx);self:Refresh() end) end
 for i=1,4 do
  local row={};self.rows[i]=row;row.root=r:AddChild(Widget("QoLRow"));row.root:SetPosition(90,119-(i-1)*82)
  row.title=label(row.root,-180,16,370,34,27,"")
  row.status=label(row.root,-180,-17,370,30,21,"")
  row.toggle=button(row.root,108,0,176,56,"Включить",function() if row.key then self:Change(row.key,"toggle") end end)
  row.remove=button(row.root,287,0,152,56,"Удалить",function() if row.key then self:Change(row.key,"remove") end end)
 end
 self.msg=label(r,80,-218,800,37,22,"Загрузка настроек...")
 button(r,-395,-260,174,36,"Другие команды",function() self:OpenLegacy() end)
 self.prev=button(r,-130,-260,98,36,"‹",function() self.page=math.max(1,self.page-1);self:Refresh() end)
 self.pgt=label(r,0,-260,130,38,22,"1 / 1")
 self.next=button(r,130,-260,98,36,"›",function() self.page=self.page+1;self:Refresh() end)
 self:Refresh()
end)
function Menu:Alive() return valid(self) and not self.dead and ThePlayer==self.owner and self.owner:IsValid() end
function Menu:Msg(s) if self:Alive() then self.msg._mqText(s) end end
function Menu:Fit()
 local w,h=TheSim:GetScreenSize();if not w or not h or w<=0 or h<=0 or (w==self.w and h==self.h) then return end
 self.root:SetScale(1,1,1);local sc=self.root:GetWorldScale()
 if sc and math.abs(sc.x)>.001 and math.abs(sc.y)>.001 then local f=math.min(1,w*.96/(1000*math.abs(sc.x)),h*.96/(570*math.abs(sc.y)));self.root:SetScale(f,f,f);self.w,self.h=w,h end
end
function Menu:OnBecomeActive()
 Menu._base.OnBecomeActive(self);self.w,self.h=nil,nil;self:Fit();self:Refresh()
end
function Menu:OnUpdate(dt)
 Menu._base.OnUpdate(self,dt)
 if not self:Alive() then return true end
 local t=now();if not self.nextUI or t>=self.nextUI then self.nextUI=t+.25;self:Fit();self:Refresh()
  if self.busy and t-self.busy.at>12 then self:Msg("Нет подтверждения записи. Можно закрыть меню; повторная запись заблокирована.")
  elseif not self.ready and t-self.readAt>12 then self:Msg("Нет ответа при чтении макросов. Закрой и открой меню.") end
 end
 return true
end
function Menu:Refresh()
 if not self:Alive() or not self.pgt then return end
 local g=groups[self.group];local n=#g[2];local pages=math.max(1,math.ceil(n/4));self.page=math.max(1,math.min(pages,self.page))
 self.subtitle._mqText(g[1].." • "..n)
 self.pgt._mqText(self.page.." / "..pages);enabled(self.prev,self.page>1);enabled(self.next,self.page<pages)
 self.pause._mqText(self.owner._mqpause and "Продолжить" or "Пауза")
 local lang=call("MQ57_LANGUAGE");self.lang._mqText(lang=="en" and "EN → RU" or "RU → EN")
 for i,b in ipairs(self.tabs) do local tint=get("MQ50_TINT");if tint and b._mqSelected~=(i==self.group) then b._mqSelected=i==self.group;tint(b,unpack(i==self.group and {.7,1,.6,1} or {1,1,1,1})) end end
 for i,row in ipairs(self.rows) do local info=g[2][(self.page-1)*4+i]
  if not info then row.key=nil;row.root:Hide() else
   local k=info[1];row.key=k;row.root:Show();row.title._mqText(info[2])
   local live=call("MQ4_IS_ON",k)==true;local available=call("MQ4_AVAILABLE",k)~=false;local saved=self.saved[k]
   local status=live and (call("MQ4_ACTIVITY",k) or "Подключено") or not available and "Нет приватной связи" or saved=="on" and "Сохранено, не запущено" or saved=="off" and "Остановлено" or "Не установлено"
   row.status._mqText(status);row.toggle._mqText(live and "Выключить" or available and "Включить" or "Проверить связь")
   local unlocked=self.ready and not self.busy and not get("MQ64_MACRO_LOCK") and not get("MQ4_BOOT_TOKEN")
   enabled(row.toggle,unlocked);enabled(row.remove,unlocked and (live or saved~=nil))
  end
 end
end
function Menu:Load()
 local owner=self.owner;local stamp={};self.readStamp=stamp;self.readAt=now();self.ready=false
 read("mw_macro",function(a)
  if not self:Alive() or self.readStamp~=stamp then return end
  read("mw_macro_off",function(b)
   if not self:Alive() or self.readStamp~=stamp then return end
   if a==nil or b==nil then self:Msg("Ошибка чтения макросов");return end
   self.saved=state(a,b);self.ready=true;self:Msg("Выбери раздел и команду");self:Refresh()
  end)
 end)
end
function Menu:Change(k,mode)
 if not self:Alive() or self.busy or not self.ready or get("MQ64_MACRO_LOCK") or get("MQ4_HUD_SAVING") or get("MQ4_BOOT_TOKEN") then return end
 local live=call("MQ4_IS_ON",k)==true;local on=mode~="remove" and not live
 if on and call("MQ4_AVAILABLE",k)==false then call("MQ192_PROBE");self:Msg("Проверяется связь");return end
 if mode=="remove" then
  if self.armed~=k or now()>(self.armUntil or 0) then self.armed=k;self.armUntil=now()+4;self:Msg("Подтверди удаление повторным нажатием");return end
 end
 self.armed=nil;local token={at=now(),owner=self.owner};self.busy=token;rawset(_G,"MQ64_MACRO_LOCK",token);self:Refresh()
 local function finish(ok,s)
  if get("MQ64_MACRO_LOCK")==token then rawset(_G,"MQ64_MACRO_LOCK",nil) end
  self.busy=nil
  if self:Alive() then self:Msg(s);self:Refresh() end
 end
 read("mw_macro",function(a) read("mw_macro_off",function(b)
  if a==nil or b==nil or ThePlayer~=self.owner or not self.owner:IsValid() then finish(false,"Не удалось прочитать макросы");return end
  local ok,res=pcall(call,"MQ4_APPLY_NOW",k,on)
  if not ok or res~=true or (call("MQ4_IS_ON",k)==true)~=on then finish(false,"Не подтверждено: "..tostring(res));return end
  local aa,bb=edit(a,k,on),edit(b,k,not on and mode~="remove")
  local first,second
  if on then first={"mw_macro_off",bb};second={"mw_macro",aa} else first={"mw_macro",aa};second={"mw_macro_off",bb} end
  local encoded,backup=pcall(function() return require("json").encode({macro=a,off=b}) end)
  if not encoded or type(backup)~="string" then finish(false,"Не удалось сформировать резервную копию");return end
  local function put(k,v,cb)
   if get("MQ64_MACRO_LOCK")~=token or ThePlayer~=token.owner then finish(false,"Сменился игрок; запись остановлена");return end
   token.inflight=true
   write(k,v,function(saved) token.inflight=false;cb(saved) end)
  end
  put("mq64_macro_backup",backup,function(saved)
   if not saved then finish(false,"Действие применено; резервная запись не подтверждена");return end
   put(first[1],first[2],function(x)
    if not x then finish(false,"Действие применено; запись не подтверждена");return end
    put(second[1],second[2],function(y)
     if y then self.saved=state(aa,bb);finish(true,on and "Модуль включён" or mode=="remove" and "Модуль удалён" or "Модуль остановлен")
     else finish(false,"Действие применено; макрос записан частично");if self:Alive() then self:Load() end end
    end)
   end)
  end)
 end) end)
end
function Menu:Close() if TheFrontEnd:GetActiveScreen()==self then TheFrontEnd:PopScreen(self) end end
function Menu:OpenHUD()
 if self.busy or get("MQ64_MACRO_LOCK") or get("MQ4_HUD_SAVING") then self:Msg("Дождись сохранения");return end
 local f=get("MQ202_EDIT");if not f then self:Msg("Редактор недоступен");return end;self:Close();f()
end
function Menu:OpenLegacy()
 if self.busy or get("MQ64_MACRO_LOCK") or get("MQ4_HUD_SAVING") then self:Msg("Дождись сохранения");return end
 local f=self.legacy;if not f then self:Msg("Недоступно");return end;self:Close();f()
end
function Menu:Tools()
 if self.busy or get("MQ64_MACRO_LOCK") then self:Msg("Дождись сохранения");return end
 local function modal(title,rows)
  local m=Screen("QoLNativeOptions");local r=m:AddChild(Widget("QoLModalRoot"))
  r:SetHAnchor(ANCHOR_MIDDLE);r:SetVAnchor(ANCHOR_MIDDLE);r:SetScaleMode(SCALEMODE_PROPORTIONAL)
  local h=math.max(280,100+#rows*59)
  box(r,0,0,590,h);label(r,0,h/2-29,550,48,30,title)
  local function close() if TheFrontEnd:GetActiveScreen()==m then TheFrontEnd:PopScreen(m) end end
  for i,q in ipairs(rows) do local fn=q[2];button(r,0,h/2-82-(i-1)*59,536,49,q[1],function() close();if self:Alive() then fn() end end) end
  local base=m.OnBecomeActive;m.OnBecomeActive=function(screen)
   if base then base(screen) end
   r:SetScale(1,1,1);local sw,sh=TheSim:GetScreenSize();local sc=r:GetWorldScale()
   if sc and sw and sh and math.abs(sc.x)>.001 and math.abs(sc.y)>.001 then local f=math.min(1,sw*.92/(590*math.abs(sc.x)),sh*.92/(h*math.abs(sc.y)));r:SetScale(f,f,f) end
  end
  local old=m.OnControl;m.OnControl=function(screen,c,down) if c==CONTROL_CANCEL or c==CONTROL_MENU_BACK then if not down then close() end;return true end;return old(screen,c,down) end
  TheFrontEnd:PushScreen(m)
 end
 local function profiles()
  local rows={}
  for _,q in ipairs({{"minimal","Minimal"},{"smart","Smart"},{"advanced","Advanced"},{"custom","Custom"}}) do local k=q[1];rows[#rows+1]={q[2],function() local ok,msg=call("MQ47_PROFILE",k);self:Msg(msg or k) end} end
  rows[#rows+1]={"Назад",function() end};modal("Профиль HUD",rows)
 end
 modal("Настройки",{
  {"Профиль HUD",profiles},
  {"Бой: авто-скрытие",function() local on=call("MQ47_COMBAT");local ok,msg=call("MQ47_COMBAT",not on);self:Msg(msg or "Режим боя изменён") end},
  {"Диагностика",function() call("MQ193_DIAG") end},
  {"Совместная игра",function() call("MQ197_COOP") end},
  {"Все команды / Макросы",function() self:OpenLegacy() end},
  {"Назад",function() end}
 })
end
function Menu:OnControl(c,down)
 if c==CONTROL_CANCEL or c==CONTROL_MENU_BACK then if not down then self:Close() end;return true end
 return Menu._base.OnControl(self,c,down)
end
function Menu:OnDestroy()
 self.dead=true;self.readStamp=nil;if get("MW_CSS_INSTANCE")==self then rawset(_G,"MW_CSS_INSTANCE",nil) end
 Menu._base.OnDestroy(self)
end
return function(owner,legacy)
 if not owner or not owner:IsValid() or not owner.HUD or TheFrontEnd:GetActiveScreen()~=owner.HUD then return false end
 local lock=get("MQ64_MACRO_LOCK");if type(lock)=="table" and lock.owner and lock.owner~=owner and not lock.inflight then rawset(_G,"MQ64_MACRO_LOCK",nil);lock=nil end
 if valid(get("MW_CSS_INSTANCE")) or valid(get("MW_BP_SCREEN")) or get("MQ4_BOOT_TOKEN") or lock then return false end
 local m
 local ok,e=pcall(function() m=Menu(owner,legacy);rawset(_G,"MW_CSS_INSTANCE",m);TheFrontEnd:PushScreen(m);m:Load() end)
 if not ok then
  if valid(m) then if TheFrontEnd:GetActiveScreen()==m then pcall(TheFrontEnd.PopScreen,TheFrontEnd,m) else pcall(m.Kill,m) end end
  if get("MW_CSS_INSTANCE")==m then rawset(_G,"MW_CSS_INSTANCE",nil) end
  error(e)
 end
 return true
end
