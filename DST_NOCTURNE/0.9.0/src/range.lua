-- NOCTURNE / проекции. Экранные метки не принимают касания.
return function(A)
 local p=A.p
 local cfg=type(A.cfg.range)=='table' and A.cfg.range or {}
 A.cfg.range=cfg
 local sea={oceantreenut=true,underwater_salvageable=true,oceantree=true,oceantree_pillar=true,winch=true}
 local style={fig={1,.52,.52},bright={.49,.96,.72},lock={.99,.65,.25},near={.35,.93,.87}}
 local function controller() return p.components and p.components.playercontroller end
 local function visible(m)
  local screen=A.call(TheFrontEnd,'GetActiveScreen')
  return not A.closed and ThePlayer==p and m.enabled and not m.paused and not A.paused
    and m.state~='приостановлен' and not A.call(p,'HasTag','playerghost') and (not screen or screen==p.HUD)
 end
 local function dispose(m)
  if m.root then A.call(m.root,'Kill') end
  m.root=nil;m.dots=nil;m.points=nil;m.update=nil;m.used=nil;m.total=nil
  for _,h in ipairs(m.hooks or {}) do A.call(h,'Remove') end
  m.hooks=nil;m.select=nil;m.pending=nil
 end
 local layers={}
 A.rangeFrame=function()
  for _,m in ipairs(layers) do
   if m.root and not visible(m) then m.root:Hide() end
  end
 end
 local function project(m,points)
  local controls=p.HUD and p.HUD.controls
  local origin=A.call(controls,'GetWorldPosition')
  local scale=A.call(controls,'GetWorldScale') or A.call(controls,'GetScale')
  local sw,sh=A.call(TheSim,'GetScreenSize')
  if not (origin and origin.x and origin.y and scale and scale.x and scale.x>0 and sw and sh and TheSim.GetScreenPos) then
   if m.root then m.root:Hide() end
   return false
  end
  if not m.root then
   m.root=controls:AddChild(require('widgets/widget')('Nocturne_'..m.id))
   A.call(m.root,'MoveToBack')
   m.root:SetClickable(false);m.dots={};m.used=0
  end
  local xscale,yscale=scale.x,scale.y or scale.x
  if yscale==0 then m.root:Hide();return false end
  local size=math.max(3,math.min(8,sh/180))/xscale
  local used=0
  for _,q in ipairs(points) do
   local x,y=A.call(TheSim,'GetScreenPos',q[1],q[2],q[3])
   if x and y and x>0 and y>0 and x<sw and y<sh then
    used=used+1
    local dot=m.dots[used]
    if not dot then
     dot=m.root:AddChild(require('widgets/image')('images/global.xml','square.tex'))
     dot:SetClickable(false);m.dots[used]=dot
    end
    local tint=style[q[4] or m.id]
    if dot._color~=tint then dot:SetTint(tint[1],tint[2],tint[3],.86);dot._color=tint end
    if dot._diameter~=size then dot:ScaleToSize(size,size);dot._diameter=size end
    dot:SetPosition((x-origin.x)/xscale,(y-origin.y)/yscale,0)
    if used>m.used then dot:Show() end
   end
  end
  for i=used+1,m.used do m.dots[i]:Hide() end
  m.used=used;m.root:Show()
  return true
 end
 local function circles(m)
  local moon=m.id=='bright'
  local x,_,z=p.Transform:GetWorldPosition()
  local centers={}
  for _,e in ipairs(A.find(moon and 60 or 35)) do
   if (moon and A.call(e,'HasTag','lunarthrall_plant') or not moon and sea[e.prefab]) and A.call(e,'IsValid') then
    local ex,_,ez=e.Transform:GetWorldPosition()
    centers[#centers+1]={x=ex,z=ez,d=(ex-x)^2+(ez-z)^2}
   end
  end
  table.sort(centers,function(a,b) return a.d<b.d end)
  local pts={}
  local groups=math.min(4,#centers)
  local n=groups>0 and math.floor((cfg.sparse and 36 or 72)/groups) or 0
  local r=moon and 30 or 2
  for i=1,groups do
   local e=centers[i]
   for j=0,n-1 do
    local angle=j*math.pi*2/n
    local u,v=e.x+r*math.cos(angle),e.z+r*math.sin(angle)
    local inside=false
    if moon then
     for k=1,math.min(16,#centers) do
      local other=centers[k]
      if k~=i and (u-other.x)^2+(v-other.z)^2<r*r-.001 then inside=true;break end
     end
    end
    if not inside then pts[#pts+1]={u,0,v} end
   end
  end
  m.points=pts;m.total=#centers;m.update=A.now+(cfg.sparse and 2 or 1)
 end
 local function boundary(m)
  local pc=controller()
  if not visible(m) or not cfg[m.id] and not (pc and (pc.placer or pc.deployplacer)) then
   if m.root then m.root:Hide() end
   m.update=nil;return 'ожидает','При размещении'
  end
  if not m.update or A.now>=m.update then circles(m) end
  if m.total==0 then
   if m.root then m.root:Hide() end
   return 'ожидает','Нет объектов рядом'
  end
  if not project(m,m.points) then return 'ожидает','Нет проекции экрана' end
  return 'готов','Контуры '..math.min(m.total,4)..' из '..m.total
 end
 for _,d in ipairs({{'bright','Лунная граница','lunarplant_husk','30 ед.','Лунные растения'},
                    {'fig','Морской сад','fig','2 ед.','Деревья, орехи, лебёдки'}}) do
  local radius,targets=d[4],d[5]
  local m={id=d[1],title=d[2],icon=d[3],desc='Ориентир для размещения',group='Обзор',passive=true,
   interval=.25,tick=boundary,stop=dispose,rows=function(m)
    return {
     {text='Видимость',value=cfg[m.id] and 'Всегда' or 'При установке',tap=function() cfg[m.id]=not cfg[m.id];m.update=nil end},
     {text='Радиус контура',value=radius},
     {text=targets,value='До 4 рядом'},
     {text='Оба контура',value=cfg.sparse and 'Экономно' or 'Подробно',tap=function() cfg.sparse=not cfg.sparse;m.update=nil end},
     {text='Допустимость проверит игра'}
    }
   end}
  layers[#layers+1]=m;A.add(m)
 end

 -- Только короткий одиночный тап в мире при штатной фиксации цели.
 local function bind(m)
  local input=TheInput
  if not (input and input.GetHUDEntityAtPoint and input.AddTouchStartHandler and input.AddTouchEndHandler
   and TheSim and TheSim.ProjectScreenPos) then A.note('Выбор касанием недоступен');return end
  local down
  local function clear(x,y)
   local ok,hit=pcall(input.GetHUDEntityAtPoint,input,x,y)
   return ok and not hit
  end
  local a=A.call(input,'AddTouchStartHandler',function(id,x,y)
   if not m.select or not visible(m) or not x or not y then return end
   if down and A.now-down.at<1 then down=nil;return end
   down=clear(x,y) and {id=id,x=x,y=y,t=GetTime(),at=A.now} or nil
  end)
  local b=A.call(input,'AddTouchEndHandler',function(id,x,y)
   local d=down;down=nil
   if not d or id~=d.id or not x or not y or not m.select or not visible(m) then return end
   local now=GetTime()
   local _,h=A.call(TheSim,'GetScreenSize')
   if now-d.t>.35 or (x-d.x)^2+(y-d.y)^2>((h or 900)*.022)^2 or not clear(x,y) then return end
   local wx,_,wz=A.call(TheSim,'ProjectScreenPos',x,y)
   if wx and wz then m.pending={x=wx,z=wz,at=now} end
  end)
  if not (a and b and a.Remove and b.Remove) then
   A.call(a,'Remove');A.call(b,'Remove');A.note('Обработчики недоступны');return
  end
  m.hooks={a,b};m.select=true
 end
 local function pointer(m)
  local pc=controller()
  local tap=m.pending;m.pending=nil
  if not visible(m) or not A.call(pc,'IsControllerTargetLocked') then
   if m.root then m.root:Hide() end
   return 'ожидает','Зафиксируйте цель'
  end
  local combat=p.replica and p.replica.combat
  if tap and m.select and A.now-tap.at<.5 and not pc.directwalking and not pc.dragwalking and not pc.placer
    and not pc.deployplacer and not A.call(pc,'IsBusy') and not A.call(p.replica and p.replica.inventory,'GetActiveItem') then
   local best,dist=nil,9
   for _,e in ipairs(A.call(TheSim,'FindEntities',tap.x,0,tap.z,3,{'_combat'},{'INLIMBO','player','NOCLICK'}) or {}) do
    if e~=p and A.call(e,'IsValid') and not A.call(e,'HasTag','player') and A.call(combat,'CanTarget',e) then
     local x,_,z=e.Transform:GetWorldPosition()
     local d=(tap.x-x)^2+(tap.z-z)^2
     if d<dist then best,dist=e,d end
    end
   end
   if best then pc.controller_attack_target=best end
  end
  local target=A.call(pc,'GetControllerAttackTarget')
  if not A.call(target,'IsValid') then
   if m.root then m.root:Hide() end
   return 'ожидает','Нет цели'
  end
  local x,y,z=p.Transform:GetWorldPosition()
  local a,_,b=target.Transform:GetWorldPosition()
  local dx,dz=a-x,b-z
  local d=math.sqrt(dx*dx+dz*dz)
  local r=A.call(combat,'GetAttackRangeWithWeapon')
  local reach=r and r+(A.call(target,'GetPhysicsRadius',0) or 0)
  local tint=reach and d<=reach and 'near' or 'lock'
  local points={}
  for j=1,12 do points[j]={x+dx*j/13,y,z+dz*j/13,tint} end
  if d>.001 and r and not cfg.noArc then
   for j=-3,3 do
    local f,g=math.cos(j*.12)*r/d,math.sin(j*.12)*r/d
    points[#points+1]={x+dx*f-dz*g,y,z+dz*f+dx*g,tint}
   end
  end
  if not project(m,points) then return 'ожидает','Нет проекции экрана' end
  return 'готов',string.format('Дистанция %.1f',d)
 end
 local lock={id='lock',title='Линия цели',icon='compass',desc='Для штатной фиксации',group='Обзор',
  interval=.25,passive=true,tick=pointer,stop=dispose,rows=function(m)
   return {
    {text='Дуга дистанции',value=cfg.noArc and 'Нет' or 'Да',tap=function() cfg.noArc=not cfg.noArc end},
    {text='Смена цели касанием',value=m.select and 'Да' or 'Нет',tap=function()
      if not m.enabled then A.note('Сначала включите линию');return end
      if m.select then
       m.select=nil;m.pending=nil
       for _,h in ipairs(m.hooks) do A.call(h,'Remove') end
       m.hooks=nil
      else bind(m) end
    end},
    {text='Короткое касание мимо меню'},
    {text='Бирюза',value='В пределах'},
    {text='Золото',value='Вне / нет данных'}
   }
  end}
 layers[#layers+1]=lock;A.add(lock)

 -- Предоставляем только значения, объявленные в профиле мобильной игры.
 local function axis()
  local choices=AXISALIGNMENT_VALUES
  if type(choices)~="table" or not Profile or not Profile.GetAxisAlignedPlacementIntervals
    or not Profile.SetAxisAlignedPlacementIntervals or not TUNING then return end
  local index=A.call(Profile,"GetAxisAlignedPlacementIntervals")
  for i,t in ipairs(choices) do
   if type(t)=="table" and t.data~=nil and t.data==index then return choices,i end
  end
 end
 local function apply(v)
  local list=axis()
  if not list then return end
  for _,o in ipairs(list) do
   if o.data==v then
    Profile:SetAxisAlignedPlacementIntervals(v)
    if A.call(Profile,"GetAxisAlignedPlacementIntervals")==v then
     TUNING.AXISALIGNEDPLACEMENTINTERVALS=v
     A.call(p,"PushEvent","refreshaxisalignedplacementintervals")
     return true
    end
   end
  end
 end
 local initial,last
 local function restore()
  local list,i=axis()
  if list and initial~=nil and list[i].data==last then apply(initial) end
  initial=nil;last=nil
 end
 A.cleanup(restore)
 A.add{id="axis",group="Обзор",icon="pitchfork",title="Шаг размещения",
  desc="Выберите шаг до начала строительства",rows=function()
   local list,i=axis()
   if not list then return {{text="Игра не выдала варианты"}} end
   local r={}
   for n,t in ipairs(list) do
    local v=t.data
    if v~=nil then
     r[#r+1]={text=type(v)=="number" and "Шаг "..tostring(v) or "Вариант "..n,
      value=n==i and "Выбран" or "Применить",
      tap=function()
       local a,b=axis()
       if not a then return end
       if last==nil or a[b].data~=last then initial=a[b].data end
       if apply(v) then last=v else A.note("Настройка недоступна") end
      end}
    end
   end
   if initial~=nil then r[#r+1]={text="Исходный шаг",value="Вернуть",tap=restore} end
   return r
  end}
end
