-- QoL Studio 2.0: native, offline command menu. No dynamic upstream execution.
local groups={
 {"Избранное",{}},
 {"Бой",{{"speed","Оружие и скорость","Автовыбор трости и оружия"},{"heal","Автолечение","Еда при низком здоровье"},{"boss","Здоровье босса","Точные HP • хост"},{"damage","Числа урона","Точные данные • хост"},{"buff","Таймеры эффектов","Длительность • хост"}}},
 {"Выживание",{{"light","Автосвет","Свет в темноте"},{"fuel","Заправка фонаря","Автопополнение топлива"},{"localburn","Таймер света","Остаток света"},{"fire","Время горения","Точное время • хост"},{"day","Смена суток","До следующей фазы"},{"season","Сезон и луна","Текущий день и сезон"},{"temperature","Температура","Доступные данные игрока"},{"wildfire","Пожар","Локальное предупреждение"}}},
 {"Огород",{{"till","Вспашка","Разметка и лунки"},{"farm","Автоогород","Посадка, уход, полив, сбор"},{"crop","План посадки","Совместимые культуры"},{"gather","Автосбор","Растения и предметы"}}},
 {"Кухня",{{"kitchen","Умная кухня","До 10 казанов • до 100 порций"},{"cook","Результат казана","Будущее блюдо"},{"smartpot","Подбор рецептов","Подходящие ингредиенты"},{"food","Свойства еды","HP, сытость, рассудок"},{"book","Рецепты Варли","Книга рецептов"}}},
 {"Мир",{{"nav","Навигация","Маршрут по суше"},{"follow","Следование","Игрок или животное"},{"build","Строительство","Сетка и привязка"},{"inspect","Осмотр","Свежесть и прочность"},{"fishing","Рыбалка","Ловля в пруду"},{"beef","Бифало","Приручение • хост"},{"ride","Таймер езды","Время верхом • хост"}}},
 {"Удобство",{{"rotate","Поворот камеры","Две кнопки, без таймера"},{"swap","Быстрая экипировка","Предмет в руках"},{"transfer","Быстрый перенос","Ручной режим для контейнеров"},{"spell","Заклинания","Нативное колесо"},{"watchheal","Часы лечения","Ванда"},{"watchwarp","Отступление","Ванда"}}},
 {"Система",{}},{"Каталог",{}},{"Здоровье",{}}
}
local catalog={
 {"0","Управление макросами","Заменено","Локальное меню и сохранение настроек"},
 {"1","Сортировка экипировки","Отдельно","Глобальная замена серверного метода инвентаря"},
 {"2","Поворот камеры","Добавлено","rotate — ручной поворот без фоновых задач"},
 {"3","Быстрая экипировка","Добавлено","swap — только ручной выбор предмета в руках"},
 {"4","Предупреждения об атаках","Отдельно","Перехват глобального Talker; нужен отдельный тест событий"},
 {"5","Осмотр свёртков","Отдельно","Меняет stategraph и отправляет удалённый код"},
 {"6","Снег на земле","Отдельно","Подмена общего метода карты, нет безопасного отката в оригинале"},
 {"7","Быстрый перенос","Добавлено","transfer — явный режим, только открытые контейнеры"},
 {"8","Автобег","Аналог","nav / follow; без подмены виртуального стика"},
 {"9","Здоровье бифало","Частично","beef — показатели бифало; отдельная шкала здоровья не перенесена"},
 {"9B","Приручение и езда","Аналог","beef / ride"},
 {"10","Сезон и луна","Добавлено","season — фактические данные мира, без спорного прогноза"},
 {"11","Повторная готовка","Аналог","kitchen — до 10 казанов, подтверждение переноса"},
 {"12","Очередь действий","Частично","gather / farm; прямоугольное выделение и удобрение не перенесены"},
 {"13","Колесо заклинаний","Добавлено","spell — только доступное нативное колесо; без перехвата стика"},
 {"14","Перевод чата","Отдельно","Отправляет сообщения внешнему сервису; без автопередачи"},
 {"15","Вспашка","Аналог","till / farm"},
 {"16","Предупреждение пожара","Добавлено","wildfire — локальное предупреждение"},
 {"17","HP всех существ","Частично","boss — HP боссов; массовые бары не включены"},
 {"18","Телепорт Виноны","Отдельно","Удалённый код и глобальные touch handlers"},
 {"19","Фиксация цели","Отдельно","Перехват touch и штатного выбора цели"},
 {"20","Миникарта","Отдельно","Конфликт жестов и управления, нужен отдельный тест"},
 {"21","Привязать бифало","Отдельно","Удалённые периодические задачи и перехват стика"},
 {"22","Радиус яркоцвета","Отдельно","Отдельная разметка мира; требуется проверка игровых радиусов"},
 {"23","Выравнивание построек","Частично","build — сетка; переключатель штатного шага не перенесён"},
 {"24","Группировка предметов","Отдельно","Меняет серверные стеки и глобальный drop hook"},
 {"25","Защита бифало","Отдельно","Подмена глобального ACTIONS.ATTACK"},
 {"26","Расширенный чат","Отдельно","Перехватывает закрытие чата и touch"},
 {"27","Разметка инжира","Отдельно","Покадровая отрисовка; нужна отдельная оптимизация"},
 {"28","Эффекты безумия","Отдельно","Меняет глобальный аудиомикшер и методы HUD"},
 {"29","Оттенок очков","Отдельно","Постпроцесс каждый кадр; меняет методы зрения"},
 {"30","Часы лечения Ванды","Добавлено","watchheal — нативное использование предмета"},
 {"31","Часы отступления Ванды","Добавлено","watchwarp — нативное использование предмета"},
 {"32","Бесконечный граммофон","Отдельно","Изменяет серверную механику мира"},
 {"33","Быстрый телепорт","Отдельно","Удалённое выполнение и глобальный touch hook"},
 {"34","Защита Абигейл","Отдельно","Глобальная подмена ATTACK"},
 {"35","Уведомления дронов WX","Отдельно","Скан Ents и ручная правка истории чата"},
 {"36","Корпуса WX","Отдельно","Изменяет владельца серверных сущностей"},
 {"37","Молчащие мермы","Отдельно","Изменение серверных последователей"},
 {"M1","Вернуть мермов домой","Отдельно","Телепортация серверных сущностей"},
 {"M2","Защита WINbot","Отдельно","Перехват контроллера и локомотора"},
 {"M4","Открытие консоли","Добавлено","Системное меню → Консоль, без невидимой кнопки"},
 {"M5","Скрытие интерфейса","Частично","Профили QoL; штатный HUD не скрывается"},
 {"M6","Отдаление камеры","Отдельно","Глобальные параметры камеры и листва"},
 {"M7","Температура","Добавлено","temperature — локальные данные, без догадок"},
 {"M8","Сохранить мир","Отдельно","Административная команда, не запускается автоматически"},
 {"M9","Макросы в браузере","Исключено","Загружает сохранённые команды на внешний paste-сервис"},
 {"M10","Очистка истории","Исключено","Удаляет историю консоли"},
 {"T1","Бессмертие и крафт","Исключено","Административный тест, изменяет игровой мир"},
 {"T2","Тест бифало","Исключено","Создаёт сущности и меняет приручение"},
 {"T3","Очиститель глазоцвет","Исключено","Удаляет предметы мира"},
 {"T4","Смена персонажа","Исключено","Удаляет портал, создаёт сущности"},
 {"T5","Отладка в браузере","Исключено","Отправляет текст наружу и перехватывает чат"},
}
local known={};local order={}
for _,g in ipairs(groups) do for _,r in ipairs(g[2]) do known[r[1]]=r;order[#order+1]=r[1] end end
local function alive(w) return w and w.inst and w.inst:IsValid() end
local function say(m) Networking_SystemMessage("QoL: "..m) end
return function(p,apply,read,action)
 if ThePlayer~=p or not p.HUD then return end
 local P=p._mq25prefs
 if not P then P={on={},fav={boss=true,kitchen=true,farm=true,heal=true,gather=true,nav=true},ready=false,rev=0};p._mq25prefs=P end
 local function save()
  P.rev=P.rev+1
  local a={};for _,k in ipairs(order) do if P.on[k] then a[#a+1]="on:"..k end;if P.fav[k] then a[#a+1]="fav:"..k end end
  P.pending="QOL25\n"..table.concat(a,"\n")
  if P.saving then return end
  local function flush()
   if p._mq25prefs~=P then P.saving=false;return end
   local data=P.pending;if not data then P.saving=false;return end
   P.pending=nil;P.saving=true
   TheSim:SetPersistentString("mq4_config_v25",data,false,function(ok) if ok==false then say("Не удалось сохранить настройки") end;flush() end)
  end
  flush()
 end
 local function installed(k) local s=p._mq25state and p._mq25state[k];return s=="on" end
 local function restore()
  for _,k in ipairs(order) do
   if k=="boss" then P.on[k]=p._mq26hp and p._mq26hp.boss or false
   elseif P.on[k] and not installed(k) and not (p._mq25state and p._mq25state[k]=="pending") then apply(k,true,(k=="speed" or k=="heal" or k=="fishing"))
   elseif not P.on[k] and P.loadedConfig and (installed(k) or (p._mq25state and p._mq25state[k]=="pending")) then apply(k,false) end
  end
 end
 local function load(done)
  if P.ready then done();return end
  P.callbacks=P.callbacks or {};P.callbacks[#P.callbacks+1]=done
  if P.loading then return end;P.loading=true
  local function finish()
   if ThePlayer~=p or p._mq25prefs~=P then return end
   P.ready=true;P.loading=false;local callbacks=P.callbacks or {};P.callbacks={}
   for _,cb in ipairs(callbacks) do local ok,e=pcall(cb);if not ok then say(tostring(e)) end end
  end
  TheSim:GetPersistentString("mq4_config_v25",function(ok,data)
   if ThePlayer~=p or p._mq25prefs~=P then return end
   if ok and data and data:sub(1,5)=="QOL25" then
    P.loadedConfig=true;P.on={};P.fav={}
    for l in data:gmatch("[^\n]+") do local t,k=l:match("^(%a+):([%w_]+)$");if known[k] then if t=="on" then P.on[k]=true elseif t=="fav" then P.fav[k]=true end end end
    finish();return
   end
   TheSim:GetPersistentString("mw_macro",function(ok2,old)
    if ThePlayer~=p or p._mq25prefs~=P then return end
    if ok2 and old then for l in old:gmatch("[^\n]+") do
     if l:find('TheSim:GetPersistentString("mq4_pack"',1,true) then local k=l:match('assert%(loadstring%(s%)%)%(%)%("([%w_]+)",true%)');if known[k] then P.on[k]=true end end
    end end
    for k,v in pairs(p._mq25state or {}) do if known[k] and (v=="on" or v=="pending") then P.on[k]=true end end
    finish()
   end)
  end)
 end
 if action=="restore" then load(restore);return end
 if action~="menu" then return end
 if P.opening then return end;P.opening=true
 load(function()
  P.opening=false
  if ThePlayer~=p or TheFrontEnd:GetActiveScreen()~=p.HUD or rawget(_G,"MW_BP_SCREEN") then return end
  if alive(rawget(_G,"MW_CSS_INSTANCE")) then return end
  local Screen=require("widgets/screen");local W=require("widgets/widget");local I=require("widgets/image");local T=require("widgets/text");local B=require("widgets/imagebutton")
  local palette={bg={.16,.10,.055,1},card={.25,.17,.09,1},quiet={.74,.56,.34,1},accent={.61,.80,.43,1},text={1,.95,.82,1},muted={.91,.80,.62,1},danger={.83,.38,.28,1}}
  local function rect(parent,x,y,w,h,c)
   local q=parent:AddChild(I("images/global.xml","square.tex"));q:SetPosition(x,y,0);q:ScaleToSize(w,h);q:SetTint(unpack(c));q:SetClickable(false);return q
  end
  local function txt(parent,x,y,n,s,width,c,left)
   local t=parent:AddChild(T(CHATFONT or UIFONT,n,s));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(unpack(c or palette.text))
   if width and t.SetRegionSize then t:SetRegionSize(width,n+9);t:SetHAlign(left and ANCHOR_LEFT or ANCHOR_MIDDLE) end;return t
  end
  local function btn(parent,x,y,w,h,s,fn,c,n)
   local make=rawget(_G,"MQ4_NATIVE_BUTTON");local b=make and make(parent) or parent:AddChild(B("images/global.xml","square.tex","square.tex","square.tex"));b:SetPosition(x,y,0);b.image:ScaleToSize(w,h);b.image:SetTint(unpack(c or palette.quiet));if b.SetFocusScale then b:SetFocusScale(1,1,1) end
   local t=txt(b,0,0,n or 27,s,w-12);b:SetOnClick(function() local ok,e=pcall(fn);if not ok then say(tostring(e)) end end);return b,t
  end
  local CS
  CS=Class(Screen,function(self)
   Screen._ctor(self,"QoLStudio");rawset(_G,"MW_CSS_INSTANCE",self)
   self.group=math.max(1,math.min(#groups,p._mq25group or 10));self.page=1;self.filter=false;self.rows={}
   local shade=self:AddChild(I("images/global.xml","square.tex"));shade:SetHAnchor(ANCHOR_MIDDLE);shade:SetVAnchor(ANCHOR_MIDDLE);shade:ScaleToSize(4500,2600);shade:SetTint(.03,.04,.045,.84);shade:SetClickable(false)
   local r=self:AddChild(W("StudioRoot"));self.root=r;r:SetHAnchor(ANCHOR_MIDDLE);r:SetVAnchor(ANCHOR_MIDDLE);r:SetScaleMode(SCALEMODE_PROPORTIONAL)
   local frame=rawget(_G,"MQ4_NATIVE_FRAME");if frame then frame(r,0,0,1218,674,true) else rect(r,0,0,1218,674,palette.bg) end
   txt(r,-482,291,37,"QoL",180,palette.text);txt(r,-304,291,23,"SURVIVOR 2.1.1",190,palette.muted)
   local _,filter=btn(r,-64,291,184,54,"Все",function() self.filter=not self.filter;self.filterText:SetString(self.filter and "Подключённые" or "Все");self.page=1;self:Refresh() end);self.filterText=filter
   local _,pause=btn(r,174,291,260,54,p._mqpause and "Продолжить" or "Пауза автоматизаций",function() p._mqpause=not p._mqpause;self.pauseText:SetString(p._mqpause and "Продолжить" or "Пауза автоматизаций");self:Refresh() end,palette.accent,24);self.pauseText=pause
   btn(r,507,291,174,54,"Закрыть",function() self:Close() end,palette.quiet)
   rect(r,-500,-6,196,514,{.15,.095,.05,1})
   self.tabs={}
   local tabicons={"goldnugget","spear","lantern","seeds","meatballs","compass","backpack","gears","cookbook","healingsalve"}
   for j,g in ipairs(groups) do local index=j;local b,t=btn(r,-500,222-(j-1)*49,180,45,g[1],function() self.group=index;p._mq25group=index;self.page=1;self:Refresh() end,nil,24);self.tabs[j]=b
    local bind=rawget(_G,"MQ4_ICON_BIND");if bind then t:SetPosition(13,0,0);if t.SetRegionSize then t:SetRegionSize(135,33) end;pcall(bind,b,tabicons[j],-68,0,27) end
   end
   self.head=txt(r,103,230,30,"",910,palette.text,true)
   self.info=txt(r,100,-234,23,"",940,palette.muted)
   btn(r,-500,-293,180,54,"Настройка HUD",function() self:Editor() end,palette.quiet,23)
   btn(r,-244,-293,104,54,"‹",function() self.page=math.max(1,self.page-1);self:Refresh() end)
   self.pg=txt(r,-110,-293,28,"1 / 1",148)
   btn(r,24,-293,104,54,"›",function() self.page=self.page+1;self:Refresh() end)
   btn(r,333,-293,424,54,"Применить сохранённое",function() restore();self:Msg("Настройки применены");self:Refresh() end,palette.accent,24)
   p._mq25refresh=function() if not alive(self) or TheFrontEnd:GetActiveScreen()~=self or self.refreshPending then return end;self.refreshPending=true;self.inst:DoTaskInTime(0,function() self.refreshPending=false;if alive(self) and TheFrontEnd:GetActiveScreen()==self then self:Refresh() end end) end
   self:Refresh()
  end)
  function CS:Msg(m) if alive(self) then self.info:SetString(tostring(m)) end end
  function CS:Close() if TheFrontEnd:GetActiveScreen()==self then TheFrontEnd:PopScreen() end end
  function CS:OnDestroy()
   if rawget(_G,"MW_CSS_INSTANCE")==self then rawset(_G,"MW_CSS_INSTANCE",nil);p._mq25refresh=nil end
   if CS._base.OnDestroy then CS._base.OnDestroy(self) end
  end
  function CS:OnControl(c,d)
   if CS._base.OnControl and CS._base.OnControl(self,c,d) then return true end
   if not d and c==CONTROL_CANCEL then self:Close();return true end
   return false
  end
  function CS:OnBecomeActive() if CS._base.OnBecomeActive then CS._base.OnBecomeActive(self) end;if self.head and self.info and self.pg then self:Refresh() end end
  function CS:Editor()
   if self.edopening or rawget(_G,"MW_BP_SCREEN") then return end;self.edopening=true
   read("mq4_mover",function(ok,data)
    self.edopening=false;if not alive(self) or TheFrontEnd:GetActiveScreen()~=self then return end
    if not ok or not data then self:Msg("Редактор не установлен");return end
    local f,e=loadstring(data);if not f then self:Msg(tostring(e));return end
    rawset(_G,"MW_BP_RETURN_SCREEN",self);rawset(_G,"MW_BP_HIDDEN_SCREENS",{});self:Hide()
    local yes,err=pcall(f);if not yes then rawset(_G,"MW_BP_RETURN_SCREEN",nil);rawset(_G,"MW_BP_SCREEN",nil);self:Show();self:Msg(tostring(err)) end
   end)
  end
  function CS:System()
   local E=p._mqSystem;local r=self.body
   self.head:SetString("Профили и диагностика");self.pg:SetString("—")
   if not E then txt(r,100,0,29,"Система недоступна",850);return end
   local items={{"auto","Авто"},{"all","Все"},{"minimal","Минимум"},{"combat","Бой"},{"build","Стройка"},{"farm","Огород"},{"explore","Мир"},{"kitchen","Кухня"},{"fish","Рыбалка"}}
   txt(r,100,181,27,"HUD: "..E:label().."   •   "..E:contextlabel(),900,palette.text)
   for i,x in ipairs(items) do local mode=x[1];btn(r,-257+(i-1)%5*180,126-math.floor((i-1)/5)*58,174,50,x[2],function() E:setmode(mode);self:Refresh() end,E.mode==mode and palette.accent or palette.quiet,25) end
   btn(r,-130,7,440,54,E.coord and "SMART ENGINE: ВКЛ" or "SMART ENGINE: ВЫКЛ",function() E:toggle();self:Refresh() end,E.coord and palette.accent or palette.danger,26)
   btn(r,333,7,440,54,"Обновить диагностику",function() self:Refresh() end)
   local why,n,hz,rows,blocked,last=E:summary()
   txt(r,102,-49,24,"Приоритет: "..why.."  •  "..string.format("%.1f",hz).." выз/с",900)
   txt(r,102,-85,22,E:cut(rows,100),900,palette.muted)
   txt(r,102,-121,22,"Ожидание: "..(blocked~="" and E:cut(blocked,85) or "нет"),900,palette.muted)
   txt(r,102,-157,22,E:cut(last,100),900,palette.muted)
   btn(r,-200,-204,300,46,"Диагностика в чат",function() apply("system_diag");self:Msg("Выведено в чат") end,nil,23)
   btn(r,103,-204,272,46,"Очистить ошибки",function() E.errors={};self:Refresh() end,nil,23)
   btn(r,409,-204,300,46,"Консоль",function() local ok,C=pcall(require,"screens/consolescreen_mobile");if not ok then self:Msg("Консоль недоступна");return end;self:Close();TheFrontEnd:PushScreen(C()) end,nil,23)
  end
  function CS:Health()
   local r=self.body;local cfg=p._mq26hp;local render=rawget(_G,"MQ4_HP_RENDER")
   self.head:SetString("Здоровье существ и боссов");self.pg:SetString("—")
   if not cfg or not render then txt(r,100,0,27,"Модуль HP недоступен",900);return end
   cfg:inspect()
   local modes={{"classic","Classic"},{"native","DST Native"},{"epic","Epic"}}
   for j,v in ipairs(modes) do
    local mode=v[1];local x=-208+(j-1)*310
    rect(r,x,117,302,176,palette.card)
    txt(r,x,177,27,v[2],290)
    local sample=r:AddChild(W("HealthPreview"));sample:SetPosition(x,122,0);sample:SetScale(.51,.51,.51);sample:SetClickable(false)
    local a=render(sample,true);a:draw(1850,3000,"Пример",mode,true,.12,4)
    btn(r,x,62,264,48,cfg.mode==mode and "ВЫБРАН" or "Выбрать",function() cfg:set(mode);self:Refresh() end,cfg.mode==mode and palette.accent or palette.quiet,24)
   end
   btn(r,-136,-18,445,62,cfg.mobs and "Мобы: ВКЛ" or "Мобы: ВЫКЛ",function() cfg:set(nil,nil,not cfg.mobs);self:Refresh() end,cfg.mobs and palette.accent or palette.danger,27)
   btn(r,333,-18,445,62,cfg.boss and "Боссы: ВКЛ" or "Боссы: ВЫКЛ",function() cfg:set(nil,nil,nil,not cfg.boss);P.on.boss=cfg.boss;save();self:Refresh() end,cfg.boss and palette.accent or palette.danger,27)
   btn(r,-136,-87,445,54,cfg.numbers and "Цифры: ВКЛ" or "Цифры: ВЫКЛ",function() cfg:set(nil,not cfg.numbers);self:Refresh() end,cfg.numbers and palette.accent or palette.quiet,25)
   local host=TheWorld and TheWorld.ismastersim
   btn(r,333,-87,445,54,host and "Проверить HP" or (cfg:connected() and "Отключить сервер HP" or "Подключить сервер HP"),function()
    if host then cfg:retry();cfg:diagnose() else cfg:connect() end;self:Refresh()
   end,palette.quiet,24)
   txt(r,101,-142,24,"Источник: "..cfg.source.."  |  Целей: "..cfg.count,900,palette.text)
   txt(r,101,-177,22,cfg.status,900,palette.muted)
   btn(r,101,-220,700,45,"В игру • проверить на мобе",function() self:Close() end,palette.accent,24)
   self:Msg(host and "HP читаются напрямую из мира" or "Сервер HP — только для своего сервера / администратора")
  end
  function CS:Refresh()
   if not alive(self) then return end
   if self.body and alive(self.body) then self.body:Kill() end
   self.body=self.root:AddChild(W("Content"));local r=self.body
   for i,b in ipairs(self.tabs) do b.image:SetTint(unpack(i==self.group and palette.accent or palette.quiet)) end
   if self.group==8 then self:System();return end
   if self.group==10 then self:Health();return end
   local entries={}
   if self.group==9 then for _,x in ipairs(catalog) do entries[#entries+1]=x end
   elseif self.group==1 then for _,k in ipairs(order) do if P.fav[k] and (not self.filter or P.on[k]) then entries[#entries+1]=known[k] end end
   else for _,x in ipairs(groups[self.group][2]) do if not self.filter or P.on[x[1]] then entries[#entries+1]=x end end end
   local pages=math.max(1,math.ceil(#entries/4));self.page=math.min(pages,math.max(1,self.page));self.pg:SetString(self.page.." / "..pages)
   self.head:SetString(groups[self.group][1].."  •  "..#entries)
   for j=1,4 do local row=entries[(self.page-1)*4+j]
    if row then
     local cy=157-(j-1)*101
     rect(r,101,cy,940,93,palette.card)
     if self.group==9 then
      txt(r,-55,cy+18,28,row[1].." · "..row[2],590,palette.text,true)
      txt(r,94,cy-19,23,row[4],900,palette.muted,true)
      txt(r,465,cy+18,24,row[3],190,row[3]=="Добавлено" and {.65,.88,.74,1} or palette.muted)
     else
      local k=row[1];local st=p._mq25state and p._mq25state[k];local enabled=st=="on";local cfg=p._mq26hp;if k=="boss" and cfg then enabled=cfg.boss;st=enabled and "on" or "off" end
      local color=enabled and palette.accent or palette.quiet
      rect(r,-366,cy,4,91,color)
      txt(r,-110,cy+19,30,row[2],490,palette.text,true);txt(r,-110,cy-18,23,row[3],490,palette.muted,true)
      btn(r,213,cy,70,62,P.fav[k] and "★" or "☆",function() P.fav[k]=not P.fav[k];save();self:Refresh() end,palette.quiet,27)
      local auto=k=="speed" or k=="heal" or k=="fishing"
      local S=auto and p._mq178r and p._mq178r[k]
      local openable=k=="kitchen" or k=="farm"
      local function afterOpen()
       self:Close()
       local tries=0
       local function launch()
        if ThePlayer~=p or not p:IsValid() then return end
        local state=p._mq25state and p._mq25state[k]
        if state=="pending" and tries<20 then tries=tries+1;p:DoTaskInTime(.1,launch);return end
        if TheFrontEnd:GetActiveScreen()~=p.HUD or state~="on" then return end
        if k=="kitchen" and p._mqkitchen and p._mqkitchen.open then local q=p._mqkitchen;if q.active then q.stop("Остановлено") elseif not q.options then q.open() end
        elseif k=="farm" and p._mq7 then local q=p._mq7;if (q.farmmode or 0)>0 and q.stopFarm then q.stopFarm() elseif q.openFarm then q.openFarm() end end
       end
       p:DoTaskInTime(.15,launch)
      end
      if k=="boss" then
       btn(r,407,cy,292,62,enabled and "HP: ВКЛ" or "HP: ВЫКЛ",function() self.group=10;p._mq25group=10;self:Refresh() end,enabled and palette.accent or palette.danger,25)
      elseif st=="pending" then
       btn(r,407,cy,292,62,"Загрузка…",function() end,palette.quiet,25)
      elseif auto and enabled and S and not S.active then
       btn(r,328,cy,144,62,"ПУСК",function() P.on[k]=true;save();apply(k,true,false);self:Refresh() end,palette.accent,25)
       btn(r,481,cy,144,62,"Убрать",function() P.on[k]=false;save();apply(k,false);self:Refresh() end,palette.danger,24)
      elseif openable and enabled then
       local active=k=="kitchen" and p._mqkitchen and p._mqkitchen.active or k=="farm" and p._mq7 and (p._mq7.farmmode or 0)>0
       btn(r,328,cy,144,62,active and "СТОП" or "Открыть",afterOpen,palette.accent,24)
       btn(r,481,cy,144,62,"ВЫКЛ",function() P.on[k]=false;save();apply(k,false);self:Refresh() end,palette.danger,24)
      else
       local caption=st=="error" and "Повторить" or enabled and "ВКЛ • выключить" or "ВЫКЛ • включить"
       btn(r,407,cy,292,62,caption,function()
        local want=not enabled;P.on[k]=want;save();apply(k,want,false)
        if want and openable then afterOpen() else self:Refresh() end
       end,enabled and palette.accent or palette.danger,24)
      end
     end
    end
   end
   if #entries==0 then txt(r,101,0,28,"Нет команд в этом разделе",920,palette.muted) end
   self:Msg(self.group==9 and "Каталог разработчика • справка" or "Зелёный: включено  •  красный: выключено  •  ★ избранное")
  end
  TheFrontEnd:PushScreen(CS())
 end)
end
