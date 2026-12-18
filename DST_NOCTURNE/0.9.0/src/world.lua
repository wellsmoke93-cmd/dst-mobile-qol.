return function(A)
 local p,call=A.p,A.call
 local hud=p.HUD
 local function panel(id,title,icon,desc,rows,tick,stop,extra)
  local m=extra or {}
  m.id=id m.title=title m.icon=icon m.desc=desc m.rows=rows m.tick=tick m.stop=stop m.group="Мир"
  A.add(m)
 end
 local function row(text,value,tap) return {text=text,value=value,tap=tap} end
 local view,old,angle={},nil,22.5
 local function remember(widget)
  if widget and widget.Hide and widget.shown~=false and not view[widget] then
   view[widget]=true widget:Hide()
  end
 end
 local function restore()
  for widget in pairs(view) do call(widget,"Show") end
  view={}
  if old and TheCamera then
   local d=TheCamera.distancetarget
   if d and old.d then call(TheCamera,"ContinuousZoomDelta",old.d-d) end
   if old.h then call(TheCamera,"SetHeadingTarget",old.h) end
  end
  old=nil
 end
 A.cleanup(restore)
 panel("camera","Объектив","goggleshat","Вращение, приближение и чистый кадр",function()
  local function change(dir,zoom)
   local t=TheCamera
   local h=call(t,"GetHeadingTarget")
   if not t or not h then A.note("Нет доступа к камере") return end
   old=old or {d=t.distancetarget,h=h}
   if zoom then call(t,"ContinuousZoomDelta",zoom) else call(t,"SetHeadingTarget",h+dir*angle) end
  end
  return {row("Влево","−"..angle.."°",function() change(-1) end),
   row("Вправо","+"..angle.."°",function() change(1) end),
   row("Шаг вращения",angle.."°",function() angle=angle==22.5 and 45 or angle==45 and 90 or 22.5 end),
   row("Дальше","+ 4",function() change(0,4) end),row("Ближе","− 4",function() change(0,-4) end),
   row("Убрать листву","Скрыть",function() remember(hud.leafcanopy) end),
   row("Эффект рассудка","Скрыть",function()
    for _,k in ipairs({"insanityoverlay","insanity_overlay","vig","mindover"}) do remember(hud[k] or hud.controls and hud.controls[k]) end
   end),
   row("Кадр без управления","На 4 секунды",function()
    if not p.DoTaskInTime then return end
    remember(hud.controls) A.menu(false)
    local task=p:DoTaskInTime(4,function()
     local ctrl=hud.controls
     if ctrl and view[ctrl] then call(ctrl,"Show") view[ctrl]=nil end
    end)
    if A.screenTimer then call(A.screenTimer,"Cancel") end A.screenTimer=task
   end),row("Вернуть вид","Сброс",restore)}
 end)
 A.cleanup(function() call(A.screenTimer,"Cancel") end)
 local mini,owned
 local function clear()
  call(mini,"Kill") mini=nil
  if owned and not call(hud,"IsMapScreenOpen") and call(owned,"IsVisible") then call(owned,"ToggleVisibility") end
  owned=nil
 end
 local ratio=.24
 panel("map","Мини-карта","mapscroll","Карта мира в углу экрана",function()
  return {row("Высота",math.floor(100*ratio).."%",function() ratio=ratio>.33 and .18 or ratio+.06 end),
   row("Вернуть центр","К игроку",function() call(A.world.minimap and A.world.minimap.MiniMap,"ResetOffset") end)}
 end,function()
  local M=A.world.minimap and A.world.minimap.MiniMap
  local layer=hud.controls and hud.controls.topleft_root
  if not layer or not M or not M.GetTextureHandle then return "ошибка","Карта недоступна" end
  if call(hud,"IsMapScreenOpen") or A.menuOpen then call(mini,"Hide") return "ожидает","Закройте меню" end
  if call(M,"IsVisible")==false then call(M,"ToggleVisibility") owned=M end
  if not mini then
   mini=layer:AddChild(require("widgets/image")()) mini:SetClickable(false)
   mini.inst.ImageWidget:SetTextureHandle(M:GetTextureHandle())
   if BLENDMODE then call(mini.inst.ImageWidget,"SetBlendMode",BLENDMODE.Additive) end
   call(mini,"MoveToBack")
  end
  local w,h=TheSim:GetScreenSize()
  local a,b=mini:GetSize()
  local t=layer:GetWorldPosition() local k=layer:GetWorldScale().x
  local s=h*ratio/math.max(1,b>0 and b or h)
  mini:SetScale(s/k) mini:SetPosition((w*.07+(a>0 and a or w)*s/2-t.x)/k,(h*(.93-ratio/2)-t.y)/k)
  mini:Show()
  return "работает","Карта открыта"
 end,clear,{passive=true,interval=.5})
 panel("spell","Круг заклинаний","book_light","Выберите доступную книгу",function()
  local r={}
  if call(hud,"IsSpellWheelOpen") then r[1]=row("Закрыть круг","Закрыть",function() call(hud,"CloseSpellWheel") end) end
  local inv=p.replica and p.replica.inventory
  for _,list in ipairs({A.items(),call(inv,"GetEquips") or {},call(call(inv,"GetOverflowContainer"),"GetItems") or {}}) do
   for _,e in pairs(list) do
    local book=e.components and e.components.spellbook
    if call(book,"CanBeUsedBy",p) then
     r[#r+1]=row(A.name(e),"Открыть",function()
      if call(book,"CanBeUsedBy",p) then A.menu(false) book:OpenSpellBook(p) end
     end)
    end
   end
  end
  if #r==0 then r[1]=row("Нет доступной книги") end return r
 end)
 local glossary={help="помощь",base="база",food="еда",wood="древесина",gold="золото",night="ночь",light="свет",caves="пещеры",winter="зима",spring="весна",summer="лето",autumn="осень",here="здесь",come="иди сюда",run="беги",boss="босс",hounds="гончие",beefalo="бифало",fire="огонь",heal="лечить",thanks="спасибо",revive="воскресить",where="где",need="нужно",meat="мясо",please="пожалуйста",flint="кремень",spider="паук",yes="да",no="нет"}
 local marked,translate={},false
 panel("chat","Разговоры","featherpencil","Нажмите, чтобы закрепить реплику на сессию",function()
  local r={row("Английские слова",translate and "С подсказками" or "Оригинал",function() translate=not translate end)}
  local function line(s,pin)
   local show=translate and s:gsub("%a+",function(t) return glossary[t:lower()] or t end) or s
   r[#r+1]=row(show,pin and "Открепить" or "Закрепить",function()
    if pin then table.remove(marked,pin) else table.insert(marked,1,s) if #marked>8 then table.remove(marked) end end
   end)
  end
  for i,s in ipairs(marked) do line(s,i) end
  local hist=ChatHistory
  local n=hist and hist.history and #hist.history or 0
  for j=n,math.max(1,n-29),-1 do
   local e=call(hist,"GetChatMessageAtIndex",j)
   if e and type(e.message)=="string" then line(e.message) end
  end
  if #r==1 then r[2]=row("Нет доступных сообщений") end return r
 end)
 local confirm=0
 panel("system","Сеанс","gears","Доступ и диагностика",function()
  local r={row("Мир",A.host and "Хост" or "Клиент"),row("Команды",#A.modules),
   row("Мобильная консоль","Открыть",function()
    local ok,screen=pcall(require,"screens/consolescreen_mobile")
    if ok and TheFrontEnd then A.menu(false) TheFrontEnd:PushScreen(screen()) else A.note("Консоль недоступна") end
   end)}
  if A.host and type(c_save)=="function" then r[#r+1]=row("Сохранить мир",confirm>A.now and "Подтвердить" or "Запрос",function()
   if confirm>A.now then confirm=0 c_save() A.note("Сохранение запрошено") else confirm=A.now+5 end
  end) end
  r[#r+1]=row("Выгрузить NOCTURNE","Остановить",function() A.shutdown() end)
  return r
 end)
end
