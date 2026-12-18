-- NOCTURNE • вся геометрия в координатах центра HUD, а не в экранных пикселях.
return function(A)
 local W,I,B,T=require("widgets/widget"),require("widgets/image"),require("widgets/imagebutton"),require("widgets/text")
 local min,max,floor=math.min,math.max,math.floor
 local function clamp(n,a,b,d)
  n=tonumber(n)
  return n and n==n and min(b,max(a,n)) or d
 end
 local function map(t) return type(t)=="table" and t or {} end
 local u=map(A.cfg.ui);A.cfg.ui=u
 u.fav=map(u.fav);u.profiles=map(u.profiles);u.slot=floor(clamp(u.slot,1,3,1))
 local root=A.p.HUD:AddChild(W("Nocturne"))
 root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_MIDDLE);root:SetPosition(0,0,0)
 local handlers,dead,drag,task={},false
 local function release()
  drag=nil
  for _,h in ipairs(handlers) do A.call(h,"Remove") end
  handlers={}
 end
 A.cleanup(function()
  dead=true;release();A.call(task,"Cancel");A.call(root,"Kill")
 end)
 local ink={.045,.077,.102};local ocean={.075,.128,.156};local teal={.09,.24,.25}
 local frost={.46,.86,.75};local gold={.97,.75,.41};local ivory={1,.95,.83}
 local gray={.66,.77,.78};local iron={.14,.21,.24};local rust={.47,.19,.15};local rose={1,.55,.44}
 local colors={frost,gold,rose,{.72,.69,1}}
 local atlas="images/global.xml";local tex="square.tex"
 local function pos(q,x,y)
  if q._sx~=x or q._sy~=y then q:SetPosition(x,y,0);q._sx=x;q._sy=y end
 end
 local function scale(q,k) if q._sk~=k then q:SetScale(k,k,k);q._sk=k end end
 local function pane(key) return root:AddChild(W("Nocturne_"..key)) end
 local dock={pane("key"),pane("watch"),pane("notice"),pane("pin")}
 local menu=pane("menu");local editor=pane("editor");local zoom=pane("zoom")
 local big=false
 local sw,sh,z,X,Y,sx,sy
 local function measure()
  local w,h=A.call(TheSim,"GetScreenSize")
  local s=A.call(root,"GetWorldScale") or {}
  w,h=clamp(w,100,30000,1280),clamp(h,100,30000,720)
  local ax,ay=clamp(s.x,.001,100,1),clamp(s.y,.001,100,1)
  if w==sw and h==sh and ax==sx and ay==sy then return false end
  sw,sh,sx,sy=w,h,ax,ay;drag=nil
  z=min(w*.865/(1120*ax),h*.88/(620*ay))
  X,Y=w*.433/ax/z,h*.44/ay/z
  scale(menu,z);scale(editor,z)
  scale(zoom,min(w*.865/(900*ax),h*.88/(432*ay)))
  return true
 end
 measure()
 -- Retain a bounded set of slots. Repeated state refreshes never rebuild the page.
 local pool,epoch={},0
 local function slot(parent,k,make)
  local t=pool[parent]
  if not t then t={};pool[parent]=t end
  local q=t[k]
  if not q then q=parent:AddChild(make());t[k]=q;q._menuChild=parent==menu or parent._menuChild
  elseif q._hidden then q:Show();q._hidden=nil end
  q._epoch=epoch
  return q
 end
 local function rect(p,k,x,y,w,h,c,alpha,angle)
  local q=slot(p,k,function() return I(atlas,tex) end)
  pos(q,x,y)
  if q._w~=w or q._h~=h then q:ScaleToSize(w,h);q._w=w;q._h=h;q:SetClickable(false) end
  if q._t~=c or q._a~=alpha then q:SetTint(c[1],c[2],c[3],alpha or 1);q._t=c;q._a=alpha end
  if angle and q.SetRotation and q._rot~=angle then q:SetRotation(angle);q._rot=angle end
  return q
 end
 local function label(p,k,x,y,w,n,v,c,left)
  local q=slot(p,k,function() return T(CHATFONT or UIFONT or NUMBERFONT,n,"") end)
  v=tostring(v or ""):gsub("[\r\n]+"," ")
  if q._txt~=v or q._width~=w or q._size~=n then
   q._txt=v;q._width=w;q._size=n
   local function len(t) local _,n=t:gsub("[^\128-\191]","");return n end
   local function write(t,size)
    if q.SetSize then q:SetSize(size) end
    q:SetString(t)
    local a=A.call(q,"GetRegionSize")
    return type(a)=="number" and a>0 and a or len(t)*size*.54
   end
   local a=write(v,n)
   if a>w then
    n=max(18,floor(n*w/a));a=write(v,n)
    if a>w then
     local endAt=max(1,floor(len(v)*w/a)-2)
     local i=0
     for index in v:gmatch("()[^\128-\191]") do i=i+1;if i>endAt then v=v:sub(1,index-1);break end end
     a=write(v.."…",n)
     while #v>0 and a>w do v=v:gsub("[^\128-\191][\128-\191]*$","");a=write(v.."…",n) end
    end
   end
   q._real=a;q:SetClickable(false)
  end
  if q._t~=c then q:SetColour(c[1],c[2],c[3],1);q._t=c end
  pos(q,left and x+q._real/2 or x,y)
  return q
 end
 local function button(p,k,x,y,w,h,c,fn,v,fc,alpha)
  local b=slot(p,k,function()
   local q=B(atlas,tex,tex,tex,tex)
   q.scale_on_focus=false;q.move_on_click=false
   if q.SetFocusScale then q:SetFocusScale(1,1,1) end
   local control=q.OnControl
   if control and CONTROL_ACCEPT then
    q.OnControl=function(self,key,down)
     if key==CONTROL_ACCEPT and down then self._pressed=self._action end
     return control(self,key,down)
    end
   end
   q:SetOnClick(function()
    if dead or q._hidden or not q._fn or q._menuChild and (not A.menuOpen or not menu._nocturneActive) then return end
    local prev=q._pressed;q._pressed=nil
    if prev and prev~=q._action then return end
    A.tap(q._fn)
   end)
   return q
  end)
  b._fn=fn;b._action=tostring(v or k)
  pos(b,x,y)
  if b._w~=w or b._h~=h then
   if b.ForceImageSize then b:ForceImageSize(w,h) else b.size_x=w;b.size_y=h;b.image:ScaleToSize(w,h) end
   b._w=w;b._h=h
  end
  if b._t~=c or b._a~=alpha then
   local r,g,l,a=c[1],c[2],c[3],alpha or 1
   if b.SetImageNormalColour then b:SetImageNormalColour(r,g,l,a) end
   if b.SetImageFocusColour then b:SetImageFocusColour(min(1,r+.1),min(1,g+.1),min(1,l+.1),a) end
   b.image:SetTint(r,g,l,a);b._t=c;b._a=alpha
  end
  if v then label(b,"caption",0,0,w-14,24,v,fc or ivory) end
  return b
 end
 local function compass(p,x,y,k,c)
  rect(p,"halo",x,y,34*k,34*k,c,1,45)
  rect(p,"well",x,y,30*k,30*k,ink,1,45)
  rect(p,"east",x,y,54*k,3*k,c)
  rect(p,"north",x,y,3*k,60*k,gold)
  rect(p,"star",x,y,13*k,13*k,c,1,45)
  rect(p,"star2",x,y,7*k,7*k,ink,1,45)
  rect(p,"tip",x,y+27*k,7*k,7*k,gold,1,45)
 end
 local cache={}
 local function icon(p,name,x,y,size,index)
  local path=cache[name]
  local t=tostring(name)..".tex"
  if path==nil and name then
   if type(GetInventoryItemAtlas)=="function" then
    local ok,a=pcall(GetInventoryItemAtlas,t,true)
    if ok and a and (not TheSim.AtlasContains or A.call(TheSim,"AtlasContains",a,t)) then path=a end
   end
   if not path and TheSim.AtlasContains then
    for i=0,5 do
     local a="images/inventoryimages"..(i==0 and "" or i)..".xml"
     if A.call(TheSim,"AtlasContains",a,t) then path=a;break end
    end
   end
   cache[name]=path or false
  end
  if path then
   local ok=pcall(function()
    local q=slot(p,"icon",function() return I(path,t) end)
    if q._tex~=t or q._sz~=size then q:SetTexture(path,t);q:ScaleToSize(size,size);q:SetClickable(false);q._tex=t;q._sz=size end
    pos(q,x,y)
   end)
   if ok then return end
   cache[name]=false
   if pool[p] and pool[p].icon then pool[p].icon._epoch=-1 end
  end
  -- Inventory atlas unavailable: a distinct four-bit constellation with chapter number.
  local id=index or 1
  rect(p,"sigil",x,y,size*.64,size*.64,iron,1,45)
  label(p,"serial",x,y,size*.72,21,string.format("%02d",id),gold)
  for i=0,3 do
   local a=i*math.pi/2
   rect(p,"bit"..i,x+math.cos(a)*size*.43,y+math.sin(a)*size*.43,5,5,floor(id/2^i)%2==1 and frost or gray,1,45)
  end
 end
 local group,page,detail,selected="Путь",1,1,nil
 local groups={"Путь","Кухня","Склад","Сад","Обзор","Планы","Герои","Мир"}
 local names={"Компас","Процессы","Подсказки","Закладка"}
 local sizes={{84,84},{320,76},{462,66},{340,78}}
 local defaults={{-.88,.64},{0,.8},{0,-.76},{.66,.58}}
 local function profile()
  local k=tostring(u.slot);local d=map(u.profiles[k]);u.profiles[k]=d
  return d
 end
 local function item(i)
  local a=profile();local e=map(a[tostring(i)]);a[tostring(i)]=e
  e.x=clamp(e.x,-1,1,defaults[i][1]);e.y=clamp(e.y,-1,1,defaults[i][2])
  e.s=clamp(e.s,.7,1.5,1);e.a=clamp(e.a,.35,1,.95);e.c=floor(clamp(e.c,1,4,1))
  return e
 end
 local function bounds(i)
  local k=item(i).s
  return X-sizes[i][1]*k/2,Y-sizes[i][2]*k/2
 end
 local function locate(i)
  local e=item(i);local x,y=bounds(i)
  scale(dock[i],e.s*z);pos(dock[i],x*e.x*z,y*e.y*z)
 end
 local edit,which,undo,notice,expires=false,1,nil,"",0
 local function mark()
  local b={}
  for k,v in pairs(item(which)) do b[k]=v end
  undo={slot=u.slot,i=which,v=b}
 end
 local function move(x,y)
  local e=item(which);local a,b=bounds(which)
  if u.grid~=false then x=floor(x/24+.5)*24;y=floor(y/24+.5)*24 end
  e.x=clamp(x/a,-1,1,0);e.y=clamp(y/b,-1,1,0)
  locate(which)
 end
 local function touches()
  if not TheInput then return end
  local function add(name,fn)
   local h=A.call(TheInput,name,fn)
   if h then handlers[#handlers+1]=h end
  end
  add("AddTouchStartHandler",function(id,x,y)
   if dead or not edit or drag or not id or type(x)~="number" or type(y)~="number" then return end
   local mx,my=(x-sw/2)/sx/z,(y-sh/2)/sy/z
   if math.abs(mx)<=560 and math.abs(my-(editor._upper and 234 or -234))<76 then return end
   local e=item(which);local a,b=bounds(which)
   if math.abs(mx-e.x*a)<=sizes[which][1]*e.s/2 and math.abs(my-e.y*b)<=sizes[which][2]*e.s/2 then
    drag={id=id,x=x,y=y,a=e.x*a,b=e.y*b}
   end
  end)
  add("AddTouchMoveHandler",function(id,x,y)
   if not drag or id~=drag.id or type(x)~="number" or type(y)~="number" then return end
   if not drag.changed then mark();drag.changed=true end
   move(drag.a+(x-drag.x)/sx/z,drag.b+(y-drag.y)/sy/z)
  end)
  add("AddTouchEndHandler",function(id)
   if drag and id==drag.id then drag=nil;A.save();A.refresh() end
  end)
  if #handlers~=3 then release() end
 end
 local motions={}
 local function animate(key,fn)
  motions[key]=nil
  if u.still or not A.p.DoPeriodicTask then fn(1);return end
  motions[key]={f=fn,t=GetTime()}
  if task then return end
  task=A.call(A.p,"DoPeriodicTask",1/30,function()
   if dead then return end
   local now=GetTime()
   for k,m in pairs(motions) do
    local f=clamp((now-m.t)/.14,0,1,1)
    if f>=1 or not pcall(m.f,1-(1-f)^3) then motions[k]=nil;pcall(m.f,1) end
   end
   if not next(motions) then A.call(task,"Cancel");task=nil end
  end)
  if not task then motions[key]=nil;fn(1) end
 end
 local function bar(p,x,y,w,f,c,key)
  if type(f)~="number" then return end
  f=clamp(f,0,1,0)
  rect(p,"track",x+w/2,y,w,4,iron)
  local q=rect(p,"flow",x+.5,y,1,4,c)
  local function paint(val)
   local length=max(.2,val*w)
   q._last=val;q:ScaleToSize(length,4);pos(q,x+length/2,y)
  end
  if q._key~=key or q._goal~=f then
   local start=q._key==key and q._last or 0
   q._key=key;q._goal=f
   animate(q,function(t) paint(start+(f-start)*t) end)
  end
  paint(q._last or 0)
 end
 local open=true;A.menuOpen=true
 local function change(g,id,n)
  group=g;page=n or 1;selected=id;detail=1;big=false
  animate("slide",function(t) pos(menu,12*(1-t),0) end)
  A.refresh()
 end
 local function setEdit(on)
  release();edit=on;undo=nil
  if on then touches() end
  A.refresh()
 end
 function A.menu(show)
  if dead then return end
  if edit then setEdit(false) end
  open=show~=false;A.menuOpen=open
  motions.slide=nil;pos(menu,0,0)
  if open then menu:Show() end
  animate("menu",function(f)
   local t=open and f or 1-f
   scale(menu,z*(.94+.06*t))
   if not open and f>=1 then menu:Hide();A.refresh() end
  end)
  A.refresh()
 end
 function A.firstPage() detail=1;A.refresh() end
 function A.select(id)
  local m=A.by[id];if not m then return end
  local index=0
  for _,v in ipairs(A.modules) do
   if v.group==m.group then index=index+1 end
   if v==m then break end
  end
  change(m.group,id,math.ceil(index/5));A.menu(true)
 end
 function A.toast(s)
  notice=tostring(s);expires=A.now+3
  if not open then animate("notice",function(t) scale(dock[3],z*item(3).s*(.92+.08*t)) end) end
  A.refresh()
 end
 local function parameters()
  return {
   {text="Переходы и шкалы",value=u.still and "Без анимации" or "Плавные",tap=function() u.still=not u.still end},
   {text="Панель процессов",value=u.always and "Всегда" or "При работе",tap=function() u.always=not u.always end},
   {text="Профиль интерфейса",value=tostring(u.slot).." из 3",tap=function() u.slot=u.slot%3+1 end},
   {text="Редактор экрана",value="Открыть",tap=function() setEdit(true) end},
   {text="Показывать уведомления",value=item(3).hide and "Нет" or "Да",tap=function() item(3).hide=not item(3).hide end}
  }
 end
 local journal={
  {id="_log",title="События",desc="Последние сообщения. Новые записи сверху.",icon="papyrus",rows=function()
   local out={}
   for _,s in ipairs(A.logs) do out[#out+1]={text=s} end
   if #out==0 then out[1]={text="Здесь появятся сообщения помощника"} end
   return out
  end},
  {id="_options",title="Интерфейс",desc="Выберите профиль и поведение панелей.",icon="compass",rows=parameters},
  {id="_guide",title="Справка",desc="Коротко о том, как работать с NOCTURNE.",icon="book_birds",rows=function()
   return {
    {text="Выберите раздел слева, затем команду."},
    {text="Плюс у названия открывает крупный режим."},
    {text="Строки с углом справа реагируют на касание."},
    {text="Кнопка «В избранное» собирает быстрый список."},
    {text="«В HUD» выводит сводку поверх игры."},
    {text="После сворачивания нажмите компас для входа."},
    {text="Общая пауза сохраняет выбранные режимы."},
    {text="Приоритет и доступ зависят от состояния игры."},
    {text="Если нет перетаскивания, используйте стрелки."}
   }
  end}
 }
 local function status(m)
  if not m.tick then return "панель",gray end
  if m.state=="ошибка" then return m.state,rose end
  if m.state=="ожидает" or m.paused or (m.enabled and A.paused) then return m.state,gold end
  return m.state,m.enabled and frost or gray
 end
 local function stepper(p,prefix,x,y,n,pages,fn)
  if pages<=1 then return end
  button(p,prefix.."L",x-67,y,62,56,iron,function() fn((n-2)%pages+1) end,"‹",gold)
  label(p,prefix.."N",x,y,68,22,n.."/"..pages,ivory)
  button(p,prefix.."R",x+67,y,62,56,iron,function() fn(n%pages+1) end,"›",gold)
 end
 local function drawRows(p,m,num)
  local rows=A.rows(m);local count=max(1,math.ceil(#rows/num))
  detail=min(detail,count)
  for i=1,num do
   local n=(detail-1)*num+i;local r=rows[n]
   if r then
    local y=(big and 37 or 36)-(i-1)*(big and 70 or 60)
    local b=button(p,"line"..i,big and -132 or 260,y,560,big and 65 or 56,r.tap and teal or ocean,r.tap)
    b._action=m.id.."/"..n.."/"..tostring(r.text).."/"..tostring(r.value)
    if r.icon then icon(b,r.icon,-250,0,44,n) end
    local x=r.icon and -220 or -265
    local w=r.value~=nil and 48 or r.tap and 244 or 266
    label(b,"key",x,0,w-x,23,r.text,r.tap and ivory or gray,true)
    if r.value~=nil then label(b,"val",151,0,193,23,r.value,r.tap and frost or ivory) end
    if r.tap then
     rect(b,"up",261,4,12,3,frost,1,42)
     rect(b,"down",261,-4,12,3,frost,1,-42)
    end
    bar(b,-266,-24,532,r.bar,frost,m.id..n)
   end
  end
  return count
 end
 local function enlarge(m)
  big=m;detail=1+floor((detail-1)*5/3)
  A.refresh()
 end
 local function drawLarge(m)
  local p=zoom
  button(p,"bg",0,0,900,432,ink,nil)
  rect(p,"spine",180,0,2,422,iron)
  rect(p,"ribbon",0,214,898,3,gold)
  icon(p,m.icon,-387,167,61,m.order)
  label(p,"name",-343,181,505,32,m.title,ivory,true)
  local st,c=status(m)
  label(p,"state",-343,151,505,23,st,c,true)
  label(p,"desc",-415,118,574,22,m.desc,gray,true)
  label(p,"reason",-415,88,574,22,expires>A.now and notice or m.reason,expires>A.now and gold or c,true)
  bar(p,-415,74,560,m.progress,c,m.id)
  local count=drawRows(p,m,3)
  stepper(p,"step",-131,-177,detail,count,function(i) detail=i end)
  button(p,"back",314,168,228,64,teal,function()
   big=false;detail=1+floor((detail-1)*3/5)
  end,"‹  К разделам")
  button(p,"all",314,88,228,64,A.paused and gold or iron,A.pauseAll,A.paused and "Продолжить всё" or "Пауза всех",A.paused and ink or gold)
  if m.tick then
   local on=m.enabled
   button(p,"toggle",314,8,228,64,on and rust or frost,function()
    if on then A.stop(m.id) else A.start(m.id) end
   end,on and "Остановить" or "Запустить",on and ivory or ink)
   if on then button(p,"hold",314,-72,228,64,iron,function() A.pause(m.id) end,m.paused and "Продолжить" or "Пауза") end
  end
  button(p,"mini",314,-167,228,64,teal,function() big=false;detail=1;A.menu(false) end,"Свернуть")
 end
 local function drawDetails(p,m,num)
  local special=group=="Журнал"
  local fav=u.fav[m.id]==true
  icon(p,m.icon,8,178,70,m.order or num)
  label(p,"headline",53,190,special and 460 or 230,34,m.title,ivory,true)
  local st,c=status(m)
  label(p,"state",53,158,230,22,st,c,true)
  if not special then
   local lens=button(p,"lens",327,177,73,61,iron,function() enlarge(m) end)
   rect(lens,"x",0,0,28,4,frost)
   rect(lens,"y",0,0,4,28,frost)
   button(p,"fav",456,177,167,61,fav and teal or iron,function() u.fav[m.id]=not fav end,fav and "В избранном" or "В избранное",fav and frost or gold)
  end
  label(p,"desc",-17,120,556,22,m.desc,gray,true)
  local msg=expires>A.now and notice or m.reason
  label(p,"why",-17,89,554,23,msg,expires>A.now and gold or c,true)
  bar(p,-16,71,552,m.progress,c,m.id)
  local count=drawRows(p,m,5)
  if m.tick then
   local on=m.enabled
   button(p,"toggle",45,-266,132,58,on and rust or frost,function()
    if on then A.stop(m.id) else A.start(m.id) end
   end,on and "Стоп" or "Запуск",on and ivory or ink)
   if on then button(p,"hold",171,-266,108,58,iron,function() A.pause(m.id) end,m.paused and "Далее" or "Пауза") end
  end
  if not special then
   local pinned=u.pin==m.id
   button(p,"pin",275,-266,96,58,pinned and teal or iron,function()
    if pinned then u.pin=nil else u.pin=m.id;item(4).hide=false end
    A.note(pinned and "Закладка снята" or "Сводка появится после сворачивания")
   end,pinned and "Снять" or "В HUD",pinned and frost or gold)
  end
  stepper(p,"detail",441,-266,detail,count,function(i) detail=i end)
 end
 local function drawMenu(active)
  local p=menu
  -- Ink bookbinding with a brass spine, corner rivets and a compass rose.
  button(p,"block",0,0,1120,620,ink,nil)
  rect(p,"binding",-467,0,182,616,ocean)
  rect(p,"top",0,268,1116,78,ocean)
  rect(p,"spine",0,227,1116,2,gold,.75)
  rect(p,"left",-375,-40,2,528,iron)
  rect(p,"right",-36,-40,2,528,iron)
  rect(p,"foot",0,-308,1116,3,iron)
  for i=-1,1,2 do rect(p,"rivet"..i,i*549,227,10,10,gold,1,45) end
  compass(p,-510,269,.92,frost)
  label(p,"brand",-427,269,116,20,"NOCTURNE",ivory)
  local tabs={{"Избранное", -284,163},{"В работе", -106,173},{"Журнал",51,127}}
  for i,t in ipairs(tabs) do
   local k=t[1]
   button(p,"tab"..i,t[2],269,t[3],57,group==k and teal or ocean,function() change(k) end,i==2 and k.." · "..active or k,group==k and frost or ivory)
  end
  button(p,"pause",213,269,181,57,A.paused and gold or iron,A.pauseAll,A.paused and "Продолжить" or "Пауза всех",A.paused and ink or gold)
  button(p,"edit",374,269,123,57,iron,function() setEdit(true) end,"Экран")
  local close=button(p,"close",496,269,103,57,teal,function() A.menu(false) end)
  rect(close,"mini",0,0,31,4,frost)
  local list={}
  for i,g in ipairs(groups) do
   local on=g==group
   local b=button(p,"nav"..i,-466,192-(i-1)*66,176,62,on and teal or ocean,function() change(g) end)
   label(b,"index",-62,0,34,19,"0"..i,on and gold or gray)
   label(b,"name",-34,0,114,26,g,on and ivory or gray,true)
   if on then rect(b,"spike",-87,0,5,50,gold) end
  end
  if group=="Журнал" then list=journal else
   for _,m in ipairs(A.modules) do
    if group==m.group or group=="Избранное" and u.fav[m.id] or group=="В работе" and m.enabled then list[#list+1]=m end
   end
  end
  local pages=max(1,math.ceil(#list/5));page=min(pages,page)
  local offset=(page-1)*5
  local current=list[offset+1]
  for i=1,5 do
   local m=list[offset+i]
   if m and m.id==selected then current=m end
  end
  if current and current.id~=selected then selected=current.id;detail=1 end
  for i=1,5 do
   local n=offset+i;local m=list[n]
   if m then
    local on=current==m;local s,c=status(m)
    local b=button(p,"list"..i,-206,177-(i-1)*91,319,85,on and teal or ink,function() change(group,m.id,page) end)
    b._action=m.id
    icon(b,m.icon,-119,0,60,m.order or n)
    label(b,"name",-76,13,220,25,m.title,ivory,true)
    rect(b,"dot",-70,-17,8,8,c,1,45)
    label(b,"state",-56,-17,196,21,s,c,true)
    rect(b,"rule",0,-42,300,1,on and frost or iron)
    if on then rect(b,"selected",157,0,5,64,frost) end
   end
  end
  if pages>1 then stepper(p,"cmd",-206,-266,page,pages,function(n) change(group,nil,n) end)
  else label(p,"count",-205,-263,286,21,group.."   /   "..#list,gray) end
  if current then drawDetails(p,current,offset+1)
  else
   label(p,"empty",236,33,570,31,group=="В работе" and "Нет активных команд" or "Список пока пуст",ivory)
   label(p,"hint",236,-13,570,24,group=="Избранное" and "Выберите команду и нажмите «В избранное»" or "Выберите другой раздел слева",gray)
  end
 end
 local function drawDock(active,first)
  local function panel(i,shown,fn)
   local e=item(i)
   if not edit and (not shown or e.hide and i~=1) then return end
   local p=dock[i]
   locate(i)
   local w,h=sizes[i][1],sizes[i][2]
   local b=button(p,"face",0,0,w,h,ink,not edit and fn,nil,nil,e.a)
   local c=colors[e.c]
   rect(b,"edge",0,h/2-2,w,4,c,e.a)
   if edit then
    rect(b,"edge2",0,2-h/2,w,4,i==which and gold or gray,e.a)
    if i==which then
     for j=-1,1,2 do rect(b,"border"..j,j*(w/2-2),0,4,h,gold) end
    end
   end
   return b,c
  end
  local b,c=panel(1,true,function() A.menu(true) end)
  if b then compass(b,0,0,1.08,c) end
  b,c=panel(2,active>0 or u.always,function() change("В работе");A.menu(true) end)
  if b then
   label(b,"heading",0,15,304,23,A.paused and "Пауза" or "В работе · "..active,c)
   label(b,"line",0,-13,304,22,first and first.title.." · "..first.state or "Нет активных команд",ivory)
   if first then bar(b,-152,-34,304,first.progress,c,first.id) end
  end
  b,c=panel(3,expires>A.now,function() change("Журнал");A.menu(true) end)
  if b then label(b,"notice",0,0,441,24,edit and "Здесь появится подсказка" or notice,c) end
  local m=A.by[u.pin]
  b,c=panel(4,m~=nil,function() if m then A.select(m.id) end end)
  if b then
   local s=m and m.reason or "";local progress=m and m.progress
   if m and s=="" and not edit then
    local r=A.rows(m)[1]
    if r then s=tostring(r.text or "").." "..tostring(r.value or "");progress=r.bar end
   end
   label(b,"title",0,15,320,24,m and m.title or "Закладка",c)
   label(b,"summary",0,-13,320,21,edit and "Сводка выбранной команды" or s,ivory)
   bar(b,-160,-35,320,progress,c,u.pin)
  end
 end
 local function drawEditor()
  local p=editor
  local e=item(which)
  local y=editor._upper and 234 or -234
  rect(p,"guideX",0,0,2,2*Y,frost,.3)
  rect(p,"guideY",0,0,2*X,2,frost,.3)
  if u.grid~=false then
   for i=-10,10 do rect(p,"markX"..i,i*48,0,2,14,frost,.6) end
   for i=-6,6 do rect(p,"markY"..i,0,i*48,14,2,frost,.6) end
  end
  button(p,"bg",0,y,1118,150,ink,nil)
  local function key(k,x,row,w,title,f,c)
   button(p,k,x,y+row*34,w,60,c or iron,f,title,ivory)
  end
  local function editKey(k,x,w,title,fn)
   key(k,x,1,w,title,function() mark();fn() end)
  end
  key("which",-450,1,194,names[which].." ›",function() which=which%4+1;drag=nil end,teal)
  editKey("size",-267,156,"Размер "..floor(e.s*100+.5).."%",function() e.s=e.s>=1.49 and .7 or e.s+.1 end)
  editKey("alpha",-113,138,"Фон "..floor(e.a*100+.5).."%",function() e.a=e.a<=.36 and 1 or max(.35,e.a-.15) end)
  editKey("color",16,106,"Цвет",function() e.c=e.c%4+1 end)
  if which~=1 then
   editKey("hide",144,134,e.hide and "Показать" or "Скрыть",function() e.hide=not e.hide end)
  else
   label(p,"drag",144,y+34,137,19,#handlers==3 and "Перетащите" or "Сдвиг ниже",gray)
  end
  key("profile",297,1,156,"Профиль "..u.slot,function() u.slot=u.slot%3+1;undo=nil;drag=nil end)
  key("done",467,1,160,"Готово",function() setEdit(false) end,teal)
  local function shift(dx,dy)
   return function()
    mark();local a,b=bounds(which)
    move(e.x*a+dx*24,e.y*b+dy*24)
   end
  end
  key("left",-513,-1,65,"‹",shift(-1,0));key("right",-441,-1,65,"›",shift(1,0))
  key("up",-351,-1,102,"Вверх",shift(0,1));key("down",-242,-1,102,"Вниз",shift(0,-1))
  key("snap",-119,-1,128,"Сетка",function() u.grid=u.grid==false end,u.grid~=false and teal or iron)
  key("align",15,-1,122,"В центр",function() mark();move(0,0) end)
  key("reset",148,-1,124,"Сброс",function() mark();profile()[tostring(which)]=nil end)
  if undo then key("undo",292,-1,145,"Отменить",function()
   u.slot=undo.slot;which=undo.i;profile()[tostring(which)]=undo.v;undo=nil
  end) else label(p,"tip",292,y-34,142,19,"Шаг 24",gray) end
  key("move",463,-1,168,editor._upper and "Панель вниз" or "Панель вверх",function() editor._upper=not editor._upper end)
 end
 local last=-math.huge
 function A.draw()
  if dead then return end
  epoch=epoch+1;last=A.now
  local active,first=0
  for _,m in ipairs(A.modules) do
   if m.enabled then
    active=active+1
    if not first or first.state~="работает" and m.state=="работает" then first=m end
   end
  end
  menu._nocturneActive=open and not edit and not big
  if open and big then menu:Hide();drawLarge(big)
  elseif open and not edit then
   menu:Show();drawMenu(active)
  elseif not motions.menu then menu:Hide() end
  if not open or edit then drawDock(active,first) end
  if edit then drawEditor() end
  for _,t in pairs(pool) do
   for _,q in pairs(t) do
    if q._epoch~=epoch and not q._hidden and not (motions.menu and not open and (t==pool[menu] or q._menuChild)) then
     q:Hide();q._hidden=true;q._fn=nil;motions[q]=nil
    end
   end
  end
 end
 function A.frame()
  if measure() then A.refresh() end
  if expires>0 and A.now>=expires then expires=0;A.refresh() end
  if (open and not edit or not open and u.pin) and A.now-last>=1 then A.refresh() end
 end
end
