-- NOCTURNE / огород. Разделяем чтение мира, план и единственный подтверждаемый шаг.
local seasons={autumn='осень',winter='зима',spring='весна',summer='лето'}
local later={autumn='winter',winter='spring',spring='summer',summer='autumn'}
local phases={'семя','росток','малое','среднее','спелое','гигант','гниль','гниль'}
local names={potato='Картофель',tomato='Томат',garlic='Чеснок',pepper='Перец',onion='Лук',
 dragonfruit='Питайя',asparagus='Спаржа',watermelon='Арбуз',carrot='Морковь',pumpkin='Тыква',
 corn='Кукуруза',eggplant='Баклажан',pomegranate='Гранат',durian='Дуриан',seeds='Случайные'}
local function name(n) return names[n] or 'Другой сорт' end
local function dist(x,z,q) return (q.x-x)^2+(q.z-z)^2 end
local function coords(e) local x,_,z=e.Transform:GetWorldPosition();return x,z end
local function ask(e,k,...)
 if e and type(e[k])=='function' then return e[k](e,...) end
end
local function tag(e,k) return ask(e,'HasTag',k) end
local function valid(e) return ask(e,'IsValid') and not tag(e,'INLIMBO') end
local function sorted(t)
 local a={};for k in pairs(t) do a[#a+1]=k end;table.sort(a);return a
end
local function vector(d)
 if not d or not d.nutrient_consumption or not d.nutrient_restoration then return end
 local c,r=d.nutrient_consumption,d.nutrient_restoration
 local sum,count,v=0,0,{}
 for i=1,3 do sum=sum+(c[i] or 0);if r[i] then count=count+1 end end
 for i=1,3 do v[i]=(r[i] and sum/count or 0)-(c[i] or 0) end
 return v
end
local function fits(d,st)
 if not d or not d.good_seasons or not d.good_seasons[st.season] then return false,'Вне сезона' end
 if d.good_seasons[later[st.season]] then return true,'Подходит и дальше' end
 local left,day=tonumber(st.remainingdaysinseason),TUNING and TUNING.TOTAL_DAY_TIME
 local a,b,c=tonumber(st.daysegs),tonumber(st.dusksegs),tonumber(st.nightsegs)
 if not (a and b and c and a+b>0 and left and day and day>0 and d.grow_time) then return true,'Срок неизвестен' end
 local seconds=0
 for _,stage in ipairs({'seed','sprout','small','med'}) do
  local t=d.grow_time[stage];if type(t)~='table' or not tonumber(t[2]) then return true,'Срок неизвестен' end
  seconds=seconds+t[2]
 end
 local days=seconds*.5/day*(a+b+c)/(a+b)
 return days<=left-(tonumber(st.time) or 0),string.format('Рост до ~%.1f д.',days)
end
local shapes={'3×3','Кольцо','3–4–3','2×2','Крест','Своя сетка'}
local function marked(mask,i) return math.floor(mask/(2^(i-1)))%2==1 end
local function grid(t,shape,mask)
 local spacing=math.max(1.25,TUNING and TUNING.FARM_TILL_SPACING or 1.25)+.025
 local out={}
 for j=-1,1 do
  local len=shape==3 and j==0 and 4 or 3
  for i=1,len do
   local h=i-(len+1)/2
   if shape==1 or shape==3 or (shape==6 and marked(mask,5+h+3*j)) or (shape==2 and (j~=0 or h~=0))
    or (shape==4 and j~=0 and h~=0) or (shape==5 and j*h==0) then
    out[#out+1]={x=t.x+h*(shape==4 and .95 or spacing),z=t.z+j*spacing*(shape==3 and .8660254 or 1)}
   end
  end
 end
 return out
end

return function(A)
 local ok,db=pcall(require,'prefabs/farm_plant_defs')
 local defs=ok and type(db)=='table' and db.PLANT_DEFS or {}
 local p,w=A.p,A.world
 local function clean(v)
  v=type(v)=='table' and v or {}
  local function num(k,min,max,base)
   local x=v[k];return type(x)=='number' and x>=min and x<=max and math.floor(x) or base
  end
  return {shape=num('shape',1,#shapes,1),mask=num('mask',0,511,495),mode=num('mode',1,6,1),scope=num('scope',1,3,1),
   reserve=num('reserve',0,3,1),cultivar=v.cultivar~='seeds' and names[v.cultivar] and v.cultivar or 'carrot'}
 end
 local c=clean(A.cfg.garden);A.cfg.garden=c
 local presets={}
 if type(A.cfg.gardenPresets)=='table' then
  for i=1,3 do
   local x=A.cfg.gardenPresets[tostring(i)]
   if type(x)=='table' then presets[tostring(i)]=clean(x) end
  end
 end
 A.cfg.gardenPresets=presets
 local slot=1
 local function stock()
  local s,first,seen={},{},{}
  local function add(e)
   if seen[e] or not ask(e,'IsValid') then return end
   seen[e]=true
   local n=e.prefab=='seeds' and 'seeds' or (e.prefab or ''):match('^(.+)_seeds$')
   if names[n] and not A.protected(e) then s[n]=(s[n] or 0)+A.count(e);first[n]=first[n] or e end
  end
  for _,e in pairs(A.items()) do add(e) end
  local bag=A.call(p.replica and p.replica.inventory,'GetOverflowContainer')
  for _,e in pairs(A.call(bag,'GetItems') or {}) do add(e) end
  return s,first
 end
 local function tiles(scope)
  local map=w.Map;local x,z=coords(p)
  local rx,rz=A.call(map,'GetTileCoordsAtPoint',x,0,z)
  local out,index={},{}
  if not (rx and rz and WORLD_TILES and WORLD_TILES.FARMING_SOIL) then return out end
  for i=rx-1,rx+1 do for j=rz-1,rz+1 do
   local cx,_,cz=A.call(map,'GetTileCenterPoint',i,j)
   if cx and cz and (cx-x)^2+(cz-z)^2<=36 and
     A.call(map,'GetTileAtPoint',cx,0,cz)==WORLD_TILES.FARMING_SOIL then
    local id=i..','..j
    out[#out+1]={i=i,j=j,id=id,x=cx,z=cz,plants={},holes={},weeds=0}
   end
  end end
  table.sort(out,function(u,v)
   local a,b=dist(x,z,u),dist(x,z,v);return a<b or a==b and u.id<v.id
  end)
  while #out>scope do table.remove(out) end
  for _,t in ipairs(out) do index[t.id]=t end
  if #out==0 then return out end
  for _,e in pairs(A.find(9)) do
   if valid(e) and (tag(e,'soil') or tag(e,'farm_plant') or tag(e,'farm_plant_killjoy')) then
    local ex,ez=coords(e)
    local i,j=map:GetTileCoordsAtPoint(ex,0,ez)
    local t=index[i..','..j]
    if t then
     local q={x=ex,z=ez,e=e,tile=t.id}
     if tag(e,'farm_plant_killjoy') then t.weeds=t.weeds+1
     elseif tag(e,'farm_plant') then
      q.n=(e.prefab or ''):match('^farm_plant_(.+)$')
      q.stage=tonumber((A.call(e,'GetResearchStage')))
      q.ripe=q.stage==5 or (not q.stage and tag(e,'readyforharvest'))
      q.tend=tag(e,'tendable_farmplant') and not q.ripe and (not q.stage or q.stage<5)
      t.plants[#t.plants+1]=q
     elseif not tag(e,'NOCLICK') and not tag(e,'NOBLOCK') then t.holes[#t.holes+1]=q end
    end
   end
  end
  return out
 end
 local function signature(t,skip)
  local keys={t.weeds..'!'}
  for _,list in ipairs({t.holes,t.plants}) do for _,q in ipairs(list) do
   if not skip or dist(skip.x,skip.z,q)>.09 then keys[#keys+1]=tostring(q.e.GUID)..'/'..tostring(q.e.prefab) end
  end end
  table.sort(keys);return table.concat(keys,';')
 end
 local function balanced(a,b)
  local x,y=vector(defs[a]),vector(defs[b])
  if not x or not y then return false end
  for i=1,3 do if math.abs(x[i]+y[i])>.001 then return false end end
  return true
 end
 local function prefer(a,b)
  local spices={garlic=true,onion=true,pepper=true}
  return p.prefab=='warly' and ((spices[a] and 1 or 0)+(spices[b] and 1 or 0))*100 or 0
 end
 local function pair(seed,st)
  local best,score
  local keys=sorted(seed)
  for i,a in ipairs(keys) do
   if seed[a]>=4 and fits(defs[a],st) then
    for j=i+1,#keys do
     local b=keys[j]
     if seed[b]>=4 and fits(defs[b],st) and balanced(a,b) then
      local s=prefer(a,b)+math.min(seed[a],seed[b])
      if not score or s>score then best={a,b};score=s end
     end
    end
   end
  end
  return best
 end
 -- Оставляем свободным центр. Проверяем семейные расстояния на фактических лунках.
 local function ring(t,ab)
  local cells={}
  for _,q in ipairs(t.holes) do
   local i,j=math.floor((q.x-t.x)/1.275+.5),math.floor((q.z-t.z)/1.275+.5)
   local k=5+i+j*3
   if math.abs(i)>1 or math.abs(j)>1 or cells[k] or
    dist(t.x+i*1.275,t.z+j*1.275,q)>.16 then return end
   cells[k]=q
  end
  local order={1,2,3,6,9,8,7,4}
  for _,k in ipairs(order) do if not cells[k] then return end end
  for offset=0,3 do
   local list,good={},true
   for i=1,8 do list[i]=cells[order[(i-1+offset)%8+1]] end
   for i,q in ipairs(list) do
    local h=i<=4 and 1 or 2
    local d=defs[ab[h]]
    local r=d.family_check_dist or (TUNING and TUNING.FARM_PLANT_SAME_FAMILY_RADIUS) or 4
    local count=0
    for j=h*4-3,h*4 do if dist(q.x,q.z,list[j])<=r*r then count=count+1 end end
    if count<(d.family_min_count or (TUNING and TUNING.FARM_PLANT_SAME_FAMILY_MIN) or 4) then good=false end
   end
   if good then return list end
  end
 end
 -- Два соседних квадрата, три сквозных ряда одной культуры.
 -- Бюджет на пару грядок проверяется до первого действия.
 local function triples(a,b,seed,st)
  if #a.holes~=9 or #b.holes~=9 or #a.plants+#b.plants+a.weeds+b.weeds>0 then return end
  if math.abs(a.i-b.i)+math.abs(a.j-b.j)~=1 then return end
  local lanes={{},{},{}}
  for _,t in ipairs({a,b}) do
   local seen={}
   for _,q in ipairs(t.holes) do
    local i,j=math.floor((q.x-t.x)/1.275+.5),math.floor((q.z-t.z)/1.275+.5)
    local k=5+i+j*3
    if math.abs(i)>1 or math.abs(j)>1 or seen[k] or dist(t.x+i*1.275,t.z+j*1.275,q)>.16 then return end
    seen[k]=true
    local lane=lanes[2+(a.i==b.i and i or j)]
    lane[#lane+1]=q
   end
  end
  local eligible={}
  for _,n in ipairs(sorted(seed)) do
   if seed[n]>=6 and fits(defs[n],st) and vector(defs[n]) then eligible[#eligible+1]=n end
  end
  local function enough(lane,n)
   local d=defs[n]
   local r=d.family_check_dist or (TUNING and TUNING.FARM_PLANT_SAME_FAMILY_RADIUS) or 4
   for _,q in ipairs(lane) do
    local count=0
    for _,v in ipairs(lane) do if dist(q.x,q.z,v)<=r*r+.0001 then count=count+1 end end
    if count<(d.family_min_count or (TUNING and TUNING.FARM_PLANT_SAME_FAMILY_MIN) or 4) then return false end
   end
   return true
  end
  for i,x in ipairs(eligible) do
   for j=i+1,#eligible do
    for k=j+1,#eligible do
     local y,z=eligible[j],eligible[k]
     local u,v,h=vector(defs[x]),vector(defs[y]),vector(defs[z])
     local good=true
     for l=1,3 do if math.abs(u[l]+v[l]+h[l])>.001 then good=false end end
     if good and enough(lanes[1],x) and enough(lanes[2],y) and enough(lanes[3],z) then
      local map={}
      for l,n in ipairs({x,y,z}) do for _,q in ipairs(lanes[l]) do map[q]=n end end
      return map
     end
    end
   end
  end
 end
 local modes={'Гиганты 4+4','Один сорт','Обычные семена','Уход','Сбор спелых','Дуэт 3+3+3'}
 local sizes={1,2,4}
 local function build(till)
  local list=tiles(sizes[c.scope])
  if not list[1] then return nil,'Встаньте на грядку' end
  local seed=stock()
  for k,v in pairs(seed) do seed[k]=math.max(0,v-c.reserve) end
  local plan={jobs={},used={},stamps={},season=w.state.season,index=1,at=A.now,plots={},till=till}
  local function add(q,t,n)
   q.id=t.id;q.seed=n
   plan.jobs[#plan.jobs+1]=q
   if n then seed[n]=seed[n]-1;plan.used[n]=(plan.used[n] or 0)+1 end
  end
  local why='Нет подходящих целей'
  if not till and c.mode==6 then
   for i,a in ipairs(list) do
    for j=i+1,#list do
     local b=list[j]
     if not plan.stamps[a.id] and not plan.stamps[b.id] then
      local map=triples(a,b,seed,w.state)
      if map then
       for _,t in ipairs({a,b}) do
        for _,q in ipairs(t.holes) do add(q,t,map[q]) end
        plan.stamps[t.id]=signature(t);plan.plots[#plan.plots+1]=t
       end
      end
     end
    end
   end
   if #plan.jobs==0 then return nil,'Нужны две грядки и три сорта по 6' end
   return plan
  end
  for _,t in ipairs(list) do
   local before=#plan.jobs
   if till then
    local count=#t.holes+#t.plants
    if t.weeds==0 then for _,q in ipairs(grid(t,c.shape,c.mask)) do
     if count<10 and A.call(w.Map,'GetTileAtPoint',q.x,0,q.z)==WORLD_TILES.FARMING_SOIL
       and A.call(w.Map,'CanTillSoilAtPoint',q.x,0,q.z) then
      add(q,t);count=count+1
     end
    end end
    why='Нет места для вспашки'
   elseif c.mode>=4 then
    for _,q in ipairs(t.plants) do
     if c.mode==4 and q.tend or c.mode==5 and q.ripe and names[q.n] then add(q,t) end
    end
   elseif t.weeds>0 then why='Уберите сорняки'
   elseif c.mode==1 then
    local ab=pair(seed,w.state)
    local holes=ab and #t.plants==0 and ring(t,ab)
    if holes then for i,q in ipairs(holes) do add(q,t,ab[i<=4 and 1 or 2]) end
    else why=ab and 'Нужно пустое кольцо 3×3' or 'Нет сезонной пары 4+4' end
   else
    local n=c.mode==2 and c.cultivar or 'seeds'
    local allow=true
    for _,q in ipairs(t.plants) do if q.n~=n then allow=false end end
    if not allow then why='Здесь уже другой сорт'
    elseif (seed[n] or 0)<=0 then why='Семян сверх запаса нет'
    else
     table.sort(t.holes,function(a,b) return a.z<b.z or a.z==b.z and a.x<b.x end)
     for i,q in ipairs(t.holes) do
      if seed[n]>0 and i+#t.plants<=9 then add(q,t,n) end
     end
    end
   end
   if #plan.jobs>before then
    plan.stamps[t.id]=signature(t);plan.plots[#plan.plots+1]=t
   end
  end
  if #plan.jobs==0 then return nil,why end
  return plan
 end
 local function send(pc,q,plan,m)
  if not pc or not ACTIONS then return false end
  local inv=p.replica.inventory
  if plan.till then
   local h=EQUIPSLOTS and A.call(inv,'GetEquippedItem',EQUIPSLOTS.HANDS)
   if not h or not (tag(h,'farmtiller') or h.prefab=='farm_hoe' or h.prefab=='golden_farm_hoe') then return false,'Возьмите мотыгу' end
   if A.protected(h) then return false,'Мотыга защищена' end
   if not Vector3 or not A.call(w.Map,'CanTillSoilAtPoint',q.x,0,q.z) then return false,'Точка занята' end
   local _,act=A.call(pc,'GetGroundUseAction',Vector3(q.x,0,q.z))
   if not act or not ACTIONS.TILL or act.action~=ACTIONS.TILL or not pc.DoAction then return false end
   if not pc.ismastersim then
    local rpc=RPC and RPC.ControllerAltActionButtonPoint
    if not rpc or not SendRPCToServer or (act.pos and act.pos.walkable_platform) then return false end
    local function perform()
     if m.enabled and not m.paused and not A.paused and m.plan==plan and plan.jobs[plan.index]==q
       and ThePlayer==p and not tag(p,'playerghost') and not pc.directwalking and not pc.dragwalking
       and A.call(inv,'GetEquippedItem',EQUIPSLOTS.HANDS)==h and not A.protected(h)
       and A.call(w.Map,'CanTillSoilAtPoint',q.x,0,q.z) then
      SendRPCToServer(rpc,act.action.code,q.x,q.z,true,nil,nil,act.action.mod_name,nil,false)
     end
    end
    if not pc.locomotor then
     if act.action.pre_action_cb then act.action.pre_action_cb(act) end
     perform();return true
    end
    if not A.call(pc,'CanLocomote') then return false end
    act.preview_cb=perform
   end
   return pc:DoAction(act)~=false
  end
  local e=q.e
  if not valid(e) or tag(e,'NOCLICK') then return false,'Цель изменилась' end
  if q.seed then
   local seed,first=stock()
   local item=first[q.seed]
   if not item or (seed[q.seed] or 0)<=c.reserve then return false,'Проверьте запас семян' end
   if not tag(e,'soil') or tag(e,'NOBLOCK') or not A.call(item.replica and item.replica.inventoryitem,'IsGrandOwner',p) then return false end
   local action=ACTIONS.PLANTSOIL
   if not action then return false end
   local function match(a) return a and a.action==action and a.target==e end
   local act=A.call(pc,'GetItemUseAction',item,e)
   if not match(act) then
    for _,right in ipairs({true,false}) do
     for _,a in ipairs(A.call(p.components.playeractionpicker,'GetUseItemActions',e,item,right) or {}) do
      if match(a) then act=a;break end
     end
     if match(act) then break end
    end
   end
   if not match(act) then return false,'Нет действия посадки' end
   if pc.ismastersim then
    local host=p.components.inventory
    if host and host.ControllerUseItemOnSceneFromInvTile then
     return host:ControllerUseItemOnSceneFromInvTile(item,e,action.code,action.mod_name)~=false
    end
    return pc.DoAction and pc:DoAction(act)~=false
   end
   if RPC and RPC.ControllerUseItemOnSceneFromInvTile and SendRPCToServer then
    SendRPCToServer(RPC.ControllerUseItemOnSceneFromInvTile,action.code,item,e,action.mod_name);return true
   end
   return false
  end
  local a=A.call(pc,'GetActionButtonAction',e)
  if not a or a.target~=e or not a.action then return false end
  if c.mode==4 then
   if not tag(e,'tendable_farmplant') or a.action~=ACTIONS.INTERACT_WITH then return false,'Уход уже не нужен' end
  else
   local n=A.call(inv,'GetNumSlots')
   local free=0
   if n and inv.GetItemInSlot then for i=1,n do if not inv:GetItemInSlot(i) then free=free+1 end end end
   if free<2 then return false,'Нужно две ячейки' end
   if a.action~=ACTIONS.PICK and a.action~=ACTIONS.HARVEST then return false end
   local stage=A.call(e,'GetResearchStage')
   if (stage and stage~=5) or (not stage and not tag(e,'readyforharvest')) then return false end
  end
  if pc.ismastersim then
   return pc.locomotor and pc.locomotor.PushAction and pc.locomotor:PushAction(a,true)~=false
  end
  if not pc.RemoteActionButton then return false end
  if not pc.locomotor then
   if a.action.pre_action_cb then a.action.pre_action_cb(a) end
   return pc:RemoteActionButton(a,true)~=false
  end
  if A.call(pc,'CanLocomote') and pc.locomotor.PreviewAction then
   a.preview_cb=function()
    if ThePlayer==p and m.enabled and not A.paused and not m.paused and m.plan==plan and plan.jobs[plan.index]==q
     and valid(e) and not pc.directwalking and not pc.dragwalking and not tag(p,'playerghost') then pc:RemoteActionButton(a,true) end
   end
   return pc.locomotor:PreviewAction(a,true)~=false
  end
 end
 local function confirmed(plan,q,t)
  if plan.till then
   for _,h in ipairs(t.holes) do if dist(q.x,q.z,h)<.09 then return true end end
  elseif q.seed then
   for _,v in ipairs(t.plants) do
    if dist(q.x,q.z,v)<.09 and (v.n==q.seed or q.seed=='seeds') then return true end
   end
  elseif c.mode==4 then return valid(q.e) and not tag(q.e,'tendable_farmplant')
  else return not valid(q.e) end
 end
 local function tick(m)
  local pl=m.plan
  if not pl then return 'ошибка','Нажмите «Рассчитать»' end
  if w.state.season~=pl.season then return 'ошибка','Сезон сменился' end
  local q=pl.jobs[pl.index]
  local progress=(pl.index-1)/#pl.jobs
  local x,z=coords(p)
  if dist(x,z,q)>36 then
   if A.now-pl.at>45 then return 'ошибка','План истёк' end
   return 'ожидает','Подойдите к грядке',progress
  end
  local tile
  for _,t in ipairs(tiles(9)) do
   if t.id==q.id then tile=t
   elseif pl.stamps[t.id] and signature(t)~=pl.stamps[t.id] then return 'ошибка','Грядка изменилась' end
  end
  if not tile then return 'ошибка','Грядка недоступна' end
  if pl.untilAt then
   if pl.pendingStamp~=signature(tile,q) then return 'ошибка','Грядка изменилась' end
   if confirmed(pl,q,tile) then
    pl.stamps[q.id]=signature(tile)
    pl.untilAt=nil;pl.index=pl.index+1;pl.at=A.now
    if pl.index>#pl.jobs then return 'завершён','Выполнено '..#pl.jobs,1 end
    return 'работает','Готово '..(pl.index-1)..'/'..#pl.jobs,(pl.index-1)/#pl.jobs
   end
   if A.now>=pl.untilAt then return 'ошибка','Нет подтверждения' end
   A.claim(.7);return 'работает','Проверка результата',progress
  end
  if A.now-pl.at>45 then return 'ошибка','Обновите план' end
  if signature(tile)~=pl.stamps[q.id] then return 'ошибка','Грядка изменилась' end
  local inv=p.replica and p.replica.inventory
  if not inv or A.call(inv,'GetActiveItem') or A.call(p.replica.rider,'IsRiding') then return 'ожидает','Освободите руки',progress end
  pl.pendingStamp=signature(tile,q)
  A.claim(1)
  local sent,why=send(p.components and p.components.playercontroller,q,pl,m)
  if not sent then return 'ошибка',why or 'Действие недоступно' end
  pl.untilAt=A.now+8
  return 'работает','Шаг '..pl.index..'/'..#pl.jobs,progress
 end
 local function lock()
  if A.by.till.enabled or A.by.farm.enabled then A.note('Сначала остановите работу в саду');return true end
  A.by.till.plan=nil;A.by.farm.plan=nil
 end
 local function rows(m)
  local till=m.id=='till'
  local r={}
  local function line(t,v,f,ic) r[#r+1]={text=t,value=v,tap=f,icon=ic} end
  local function cycle(k,n,zero)
   return function()
    if lock() then return end
    c[k]=zero and (c[k]+1)%n or c[k]%n+1
   end
  end
  if till then line('Форма лунок',shapes[c.shape],cycle('shape',#shapes),'farm_plow_item')
  else line('Задача',modes[c.mode],cycle('mode',#modes),'gardeneerhat') end
  line('Ближайшие грядки',tostring(sizes[c.scope]),cycle('scope',3))
  if not m.enabled then
   line('Рассчитать','Без действий',function()
    if lock() then return end
    local why;m.plan,why=build(till)
    A.note(why or 'Сверьте план и запустите')
   end)
  end
  if m.plan then
   local pl=m.plan
   line('Шагов в плане',tostring(#pl.jobs))
   for _,n in ipairs(sorted(pl.used)) do line(name(n),'×'..pl.used[n],nil,n) end
   for _,t in ipairs(pl.plots) do
    local marks={}
    for _,q in ipairs(pl.jobs) do if q.id==t.id then
     local i,j=math.floor((q.x-t.x)/1.275+.5),math.floor((q.z-t.z)/1.275+.5)
     marks[5+i+3*j]=q.seed and name(q.seed):sub(1,2) or '•'
    end end
    line('Грядка '..t.id,till and shapes[c.shape] or modes[c.mode])
    if not till and (c.mode<=3 or c.mode==6) then
     for i=1,7,3 do line('Ряд '..math.floor((i+2)/3),table.concat({marks[i] or '·',marks[i+1] or '·',marks[i+2] or '·'},'    ')) end
    end
   end
  end
  if not till and (c.mode<=3 or c.mode==6) then
   line('Оставить каждого вида',tostring(c.reserve),cycle('reserve',4,true))
   if c.mode==2 then
    line('Выбран сорт',name(c.cultivar),nil,c.cultivar)
    local yes,why=fits(defs[c.cultivar],w.state);line(why,yes and 'Подходит' or 'Есть риск')
   end
   local s=stock()
   for _,n in ipairs(sorted(s)) do
    local crop=n
    line(name(n)..' ×'..s[n],'Выбрать',function()
     if lock() then return end
     c.mode=crop=='seeds' and 3 or 2;if crop~='seeds' then c.cultivar=crop end
    end,crop)
   end
  end
  if till and c.shape==6 then
   for i=1,3 do
    local row=i
    local marks={}
    for j=1,3 do marks[j]=marked(c.mask,(i-1)*3+j) and '•' or '·' end
    line('Ряд '..row,table.concat(marks,'    '),function()
     if lock() then return end
     local base=2^((row-1)*3)
     local n=math.floor(c.mask/base)%8
     c.mask=c.mask+((n+1)%8-n)*base
    end)
   end
  end
  local key=tostring(slot)
  line('Схема',key..' из 3',function() slot=slot%3+1 end)
  line('Сохранить схему',key,function()
   presets[key]=clean(c);A.note('Сохранена схема '..key)
  end)
  local v=presets[key]
  if v then line('Восстановить '..shapes[v.shape],modes[v.mode],function()
   if lock() then return end
   c=clean(v);A.cfg.garden=c;A.note('Загружена схема '..key)
  end) end
  return r
 end
 for _,d in ipairs({{'till','Вспашка','farm_hoe'},{'farm','Огород','seeds'}}) do
  A.add{id=d[1],title=d[2],group='Сад',icon=d[3],desc='Сначала рассчитайте план',priority=54,interval=.5,rows=rows,
   start=function(m)
    if not m.plan then A.note('Сначала нажмите «Рассчитать»') end
   end,stop=function(m) m.plan=nil end,tick=tick}
 end
 local function journal(m)
  local st=w.state
  local r={}
  local function line(t,v,ic,tap) r[#r+1]={text=t,value=v,icon=ic,tap=tap} end
  local count,ready,tend,weed,rot,holes=0,0,0,0,0,0
  local detail={}
  for _,t in ipairs(tiles(4)) do
   weed=weed+t.weeds;holes=holes+#t.holes
   for _,q in ipairs(t.plants) do
    count=count+1
    if q.ripe then ready=ready+1 end
    if q.tend then tend=tend+1 end
    if q.stage and q.stage>=7 then rot=rot+1 end
    local k=name(q.n)..' · '..(phases[q.stage] or 'стадия ?')
    detail[k]=(detail[k] or 0)+1
   end
  end
  line('Созрело из '..count,tostring(ready),'pumpkin')
  line('Уход / лунки',tend..' / '..holes)
  line('Сорняки / гниль',weed..' / '..rot)
  for _,k in ipairs(sorted(detail)) do line(k,'×'..detail[k]) end
  local season=m.future and later[st.season] or st.season
  line('Календарь',seasons[season] or 'Нет данных','gardeneerhat',function() m.future=not m.future end)
  local s=stock()
  for _,n in ipairs(sorted(names)) do
   local d=defs[n]
   if d and d.good_seasons and d.good_seasons[season] then
    local yes,why=fits(d,st)
    local crop=n
    line(name(n)..' ×'..(s[n] or 0),m.future and 'Далее' or yes and why or 'Поздний посев',n,function()
     if lock() then return end
     c.mode=2;c.cultivar=crop;A.note('Для огорода выбран сорт · '..name(crop))
    end)
   end
  end
  return r,ready,count,tend
 end
 A.add{id='crop',title='Дневник грядок',group='Сад',icon='gardeneerhat',desc='Стадии и календарь посевов',
  passive=true,interval=4,rows=journal,tick=function(m)
   local _,ready,count,tend=journal(m)
   if m.prev and ready>m.prev then A.note('Спелых растений · '..ready) end
   m.prev=ready
   return 'готов','Спелых '..ready..' · уход '..tend,count>0 and ready/count or 0
  end,stop=function(m) m.prev=nil end}
end
