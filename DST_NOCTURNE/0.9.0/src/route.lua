-- DST NOCTURNE. Маршруты и спутники. Только собственный игрок.
return function(A)
    local p=A.p
    local call=A.call
    local R,W,D,E="работает","ожидает","завершён","ошибка"
    if type(A.cfg.path)~="table" then A.cfg.path={} end
    local cfg=A.cfg.path
    local function get(k,values)
        for i,v in ipairs(values) do if v==cfg[k] then return v,i end end
        return values[1],1
    end
    local function choice(k,label,values,labels,change)
        local v,i=get(k,values)
        return {text=label,value=labels and labels[i] or tostring(v),tap=function()
            cfg[k]=values[i%#values+1]
            if change then change() end
        end}
    end
    local function valid(e) return call(e,"IsValid")==true end
    local function tag(e,k) return call(e,"HasTag",k)==true end
    local function visible(e)
        return valid(e) and call(e.entity,"IsVisible")==true and not (tag(e,"INLIMBO") or tag(e,"burning") or tag(e,"smolder") or tag(e,"NOCLICK"))
    end
    local function controller() return p.components and p.components.playercontroller end
    local function inv() return p.replica and p.replica.inventory end
    local function distance(e) return call(p,"GetDistanceSqToInst",e) or math.huge end
    local function fighting()
        return tag(p,"attack") or call(p.sg,"HasStateTag","attack") or call(p.sg,"HasStateTag","abouttoattack")
    end
    local function hook(m,obj,key,build)
        if type(obj)~="table" or type(obj[key])~="function" then return false end
        local old,orig=rawget(obj,key),obj[key]
        local w=build(orig)
        obj[key]=w
        m.hooks[#m.hooks+1]=function()
            if obj[key]==w then obj[key]=old end
        end
        return true
    end
    local function unhook(m)
        for _,undo in ipairs(m.hooks or {}) do undo() end
        m.hooks={}
    end
    local function stick() return p.HUD and p.HUD.controls and p.HUD.controls.virtualstick end
    local function zero(m)
        local s=m.stick
        if s and s.touchID==nil and m.sent and s.dirX==m.x and s.dirY==m.y then s.dirX,s.dirY,s.length=0,0,0 end
        m.sent=nil
    end
    local function abort(m,reason)
        zero(m)
        m.endReason=reason
        m.lease=0
        m.x=nil;m.y=nil
    end
    local function sample(m,s)
        if not m.enabled or m.endReason or not m.lease then return end
        local now=GetTime()
        if A.closed or A.paused or m.paused or A.menuOpen or s~=stick() or ThePlayer~=p or now>m.lease
          or tag(p,"playerghost") or tag(p,"dead") or fighting() or call(p,"GetBufferedAction")
          or call(controller(),"IsBusy") or call(controller(),"IsEnabled")==false or call(inv(),"GetActiveItem")
          or (TheFrontEnd and call(TheFrontEnd,"GetActiveScreen")~=p.HUD) then
            abort(m,"Управление возвращено");return
        end
        if s.touchID~=nil then
            if m.sent then abort(m,"Ручное управление");return end
            if type(s.dirX)=="number" and type(s.dirY)=="number" and (s.length or 0)>.3 then
                local len=math.sqrt(s.dirX^2+s.dirY^2)
                if len>.01 then m.x,m.y=s.dirX/len,s.dirY/len end
            else m.x,m.y=nil,nil end
        elseif m.x then
            m.deadline=m.deadline or (now+m.duration)
            if now>=m.deadline then abort(m,"Отрезок пройден");return end
            s.dirX,s.dirY,s.length=m.x,m.y,1
            m.sent=true
        end
    end
    local lengths={5,10,15,3}
    A.add{id="autorun",oneshot=true,title="Короткий пробег",group="Путь",icon="walking_stick",priority=85,interval=.25,
        allowWalk=true,allowRide=true,
        desc="Закройте меню. Направьте стик и отпустите. Для остановки коснитесь его снова. Обхода опасностей нет.",
        rows=function() return {choice("span","Секунд на отрезок",lengths),
            {text="Виртуальный стик",value=stick() and "Есть" or "Недоступен"}} end,
        start=function(m)
            m.stick=stick();m.duration=get("span",lengths);m.hooks={}
            m.lease=nil;m.deadline=nil;m.endReason=nil;m.wait=A.now+25
            m.ready=hook(m,m.stick,"OnUpdate",function(orig)
                return function(self,...)
                    orig(self,...)
                    if m.stick==self then
                        local ok=pcall(sample,m,self)
                        if not ok then abort(m,"Сбой стика") end
                    end
                end
            end)
        end,
        stop=function(m)
            abort(m,"Остановка");unhook(m);m.stick=nil
        end,
        tick=function(m)
            if not m.ready or stick()~=m.stick then return E,"Стик недоступен" end
            if m.endReason then return D,m.endReason end
            if not m.deadline and A.now>m.wait then return D,"Время выбора истекло" end
            if A.menuOpen then return W,"Закройте меню" end
            if fighting() then return D,"Начался бой" end
            m.lease=A.now+.6
            if not m.x then return W,"Задайте направление" end
            A.claim(.55)
            if not m.deadline then return W,"Отпустите стик" end
            return R,"Осталось "..math.max(0,math.ceil(m.deadline-A.now)).." с",math.min(1,math.max(0,1-(m.deadline-A.now)/m.duration))
        end}

    -- Use only actions returned by the native picker, never execute a remote string.
    local function scene(e,id)
        if not (ACTIONS and ACTIONS[id]) then return end
        local l,r=call(controller(),"GetSceneItemControllerAction",e)
        if l and l.target==e and l.action==ACTIONS[id] then return l,false end
        if r and r.target==e and r.action==ACTIONS[id] then return r,true end
        local a=call(controller(),"GetActionButtonAction",e)
        if a and a.target==e and a.action==ACTIONS[id] then return a,false,true end
    end
    local function dispatch(a,alt,button)
        local pc=controller()
        if not pc or not a or A.protected(a.target) or (a.invobject and A.protected(a.invobject)) then return false end
        A.claim(.85)
        if A.host then
            if pc.DoAction then return pc:DoAction(a)~=false end
        elseif button then
            if not pc.RemoteActionButton then return false end
            if not pc.locomotor then
                if a.action.pre_action_cb then a.action.pre_action_cb(a) end
                return pc:RemoteActionButton(a,true)~=false
            elseif A.guard and call(pc,"CanLocomote") and pc.locomotor.PreviewAction then
                local current=A.guard(a.target)
                local sent=false
                a.preview_cb=function()
                    if sent or not current() or not valid(a.target) or A.protected(a.target)
                      or (a.invobject and A.protected(a.invobject)) then return end
                    sent=true
                    pc:RemoteActionButton(a,true)
                end
                return pc.locomotor:PreviewAction(a,true)~=false
            end
        elseif RPC and SendRPCToServer then
            local method=RPC[alt and "ControllerAltActionButton" or "ControllerActionButton"]
            if method then return SendRPCToServer(method,a.action.code,a.target,true,a.action.canforce and true or nil,a.action.mod_name)~=false end
        end
        return false
    end
    local function nutrient(e)
        if not A.host or not ACTIONS or not ACTIONS.FERTILIZE then return end
        for _,item in ipairs(A.items()) do
            if item.prefab=="poop" and not A.protected(item) then
                local a=call(controller(),"GetItemUseAction",item,e)
                if a and a.target==e and a.action==ACTIONS.FERTILIZE and a.invobject==item then return a end
            end
        end
    end
    local function candidate(e,k)
        if not visible(e) or A.protected(e) or tag(e,"heavy") or tag(e,"irreplaceable") or tag(e,"player") then return end
        if k=="FERTILIZE" then return nutrient(e) end
        if k=="PICK" and e.prefab=="rock_avocado_bush" and
           not (call(e.AnimState,"IsCurrentAnimation","idle3") or call(e.AnimState,"IsCurrentAnimation","grow2")) then return end
        return scene(e,k)
    end
    local modes={"PICKUP","PICK","FERTILIZE"}
    local ranges={5,3,7,10}
    local limits={6,3,10,15}
    local function clear(m)
        m.plan={};m.pending=nil;m.ok=0;m.skip=0;m.step=1
    end
    local function snapshot(m)
        clear(m)
        m.k=get("activity",modes)
        m.radius=get("area",ranges)
        if m.k=="FERTILIZE" and not A.host then A.note("Для удобрения нужен хост");return end
        local list={}
        for _,e in ipairs(A.find(m.radius)) do
            if visible(e) and e~=p then list[#list+1]=e end
        end
        table.sort(list,function(a,b) return distance(a)<distance(b) end)
        for i=1,math.min(64,#list) do
            local e=list[i]
            if candidate(e,m.k) then
                m.plan[#m.plan+1]={e=e,name=A.name(e),take=true}
                if #m.plan>=get("batch",limits) then break end
            end
        end
        m.expiry=A.now+60
        if #m.plan==0 then A.note("В зоне нет доступных действий") end
    end
    local function quantity(k)
        local n=0
        for _,e in ipairs(A.items()) do if e.prefab==k then n=n+A.count(e) end end
        return n
    end
    A.add{id="queue",oneshot=true,title="Очередь дел",group="Путь",icon="poop",interval=.5,priority=48,
        desc="Создайте список, исключите лишнее и запустите. Для удобрения нужен навоз у хоста.",
        rows=function(m)
            local function change() clear(m) end
            local t={{text="Результат · пропущено",value=(m.ok or 0).." · "..(m.skip or 0)}}
            if not m.enabled then
                t[#t+1]=choice("activity","Действие",modes,{"Поднять","Собрать","Удобрить"},change)
                t[#t+1]=choice("area","Радиус",ranges,nil,change)
                t[#t+1]=choice("batch","До целей",limits,nil,change)
                t[#t+1]={text="Составить список",value="На минуту",tap=function() if not m.enabled then snapshot(m) end end}
            end
            for i,v in ipairs(m.plan or {}) do
                local q=v
                t[#t+1]={text=i..". "..q.name,value=q.take and "Включено" or "Пропуск",
                    tap=not m.enabled and function() if not m.enabled then q.take=not q.take end end or nil}
            end
            return t
        end,
        stop=function(m) m.plan={};m.pending=nil end,
        tick=function(m)
            if not m.plan or #m.plan==0 then return D,"Сначала составьте список" end
            if A.now>m.expiry or fighting() then return D,"План прерван" end
            local ratio=(m.step-1)/#m.plan
            local q=m.plan[m.step]
            if not q then return D,"Выполнено "..m.ok.." · пропуск "..m.skip,1 end
            local e=q.e
            if m.pending then
                local result=false
                if m.k=="FERTILIZE" then result=quantity("poop")<m.before
                elseif m.k=="PICKUP" then result=quantity(q.key)>m.before
                else result=valid(e) and not tag(e,"pickable") and m.pickable end
                if result then m.ok=m.ok+1
                elseif A.now>m.pending then return E,"Проверьте · "..q.name,ratio
                else A.claim(.7);return W,"Проверяю · "..q.name,ratio end
                m.pending=nil;m.step=m.step+1
                return R,"Готово · "..q.name,m.step/#m.plan>1 and 1 or (m.step-1)/#m.plan
            end
            if m.k~="FERTILIZE" and call(inv(),"IsFull")~=false then return D,"Проверьте место" end
            if q.take and valid(e) and distance(e)<=m.radius^2 then
                local a,b,c=candidate(e,m.k)
                if a then
                    q.key=e.prefab
                    m.before=quantity(m.k=="FERTILIZE" and "poop" or q.key)
                    m.pickable=tag(e,"pickable")
                    if dispatch(a,b,c) then
                        m.pending=A.now+7
                        return R,q.name,ratio
                    end
                end
            end
            m.step=m.step+1;m.skip=m.skip+1
            return W,"Пропуск · "..q.name,ratio
        end}

    local function bonded(b)
        if not b or b.prefab~="beefalo" then return false end
        local I=p.components and p.components.inventory
        if call(I,"FindItem",function(i) return call(i,"GetBeefalo")==b end) then return true end
        for _,it in ipairs(A.items()) do if call(it,"GetBeefalo")==b then return true end end
        return false
    end
    -- Перехват только метода локального экземпляра. Серверная таблица ACTIONS не изменяется.
    A.add{id="guard",title="Своих не трогать",group="Путь",icon="beef_bell",passive=true,
        desc="Защита при действии через контроллер. Не перехватывает прямые сетевые команды.",
        rows=function(m)
            return {
                choice("protectBeef","Связанный бифало",{true,false},{"Беречь","Пропускать"}),
                choice("protectAbby","Абигейл у Венди",{true,false},{"Беречь","Пропускать"}),
                {text="Остановлено",value=m.blocked or 0},
                {text="Бифало требует видимой связи"}
            }
        end,
        start=function(m)
            local pc=controller()
            m.hooks={};m.pc=pc;m.blocked=0
            m.ready=hook(m,pc,"DoAction",function(orig)
                return function(self,a,...)
                    if self==pc and ThePlayer==p and m.enabled and not m.paused and not A.paused
                      and not A.closed and ACTIONS and ACTIONS.ATTACK and type(a)=="table" and a.action==ACTIONS.ATTACK
                      and (not a.doer or a.doer==p) and a.target then
                        local e=a.target
                        if (cfg.protectAbby~=false and p.prefab=="wendy" and e.prefab=="abigail")
                          or (cfg.protectBeef~=false and bonded(e)) then
                            m.blocked=m.blocked+1
                            if not m.last or A.now-m.last>1 then A.note("Защита · "..A.name(e));m.last=A.now end
                            return false
                        end
                    end
                    return orig(self,a,...)
                end
            end)
        end,
        stop=function(m) unhook(m);m.pc=nil end,
        tick=function(m)
            if not m.ready or controller()~=m.pc or not (ACTIONS and ACTIONS.ATTACK) then return E,"Контроллер недоступен" end
            return R,"Остановлено · "..m.blocked
        end}

    local function mount()
        return call(p.components and p.components.rider,"GetMount") or call(p.replica and p.replica.rider,"GetMount")
    end
    local function clearPost(m)
        m.riding=nil;m.beef=nil;m.post=nil;m.timeout=nil;m.expires=nil
    end
    local function nearest(m)
        local best,dist
        for _,h in ipairs(A.find(6)) do
            if tag(h,"hitcher") and visible(h) and h.components and h.components.hitcher then
                local d=distance(h)
                if d<=36 and (not dist or d<dist) and scene(h,"HITCHUP") then best=h;dist=d end
            end
        end
        return best
    end
    A.add{id="hitch",group="Путь",title="Коновязь",icon="saddle_basic",interval=.5,priority=51,allowRide=true,
        desc="После спешивания привязать своего бифало. Без кормления и автопосадки.",
        rows=function(m)
            local b=mount() or m.beef
            return {{text="Режим",value=A.host and "Хост" or "Нужен хост"},
                {text="Связь с колокольчиком",value=b and (bonded(b) and "Есть" or "Не видна") or "Нет бифало"},
                {text="До столба",value="До 6 ед."},
                {text="После спешивания",value="Одна попытка"}}
        end,
        start=clearPost,stop=clearPost,
        tick=function(m)
            if not A.host then return E,"Нужен локальный хост" end
            if fighting() then clearPost(m);return W,"Идёт бой" end
            local b=mount()
            if b then
                clearPost(m)
                if not bonded(b) then return W,"Нет связи с колокольчиком" end
                m.riding=b;m.stamp=A.now
                return R,"Верхом"
            end
            if m.riding then
                if A.now-m.stamp>3 then clearPost(m);return W,"Спешивание пропущено" end
                m.beef=m.riding;m.riding=nil;m.expires=A.now+4
            end
            b=m.beef
            if not b then return W,"Ожидание поездки" end
            local link=b.components and b.components.hitchable
            if not valid(b) or not bonded(b) or not link or not link.GetHitch then
                clearPost(m);return W,"Не удалось проверить связь"
            end
            if call(link,"GetHitch") then clearPost(m);return D,"Бифало привязан",1 end
            if m.timeout then
                if A.now>m.timeout then return E,"Привязь не подтверждена" end
                A.claim(.55);return W,"Проверяю привязь"
            end
            if A.now>m.expires or distance(b)>64 then return D,"Столб недоступен" end
            local post=nearest(m)
            if not post then return W,"Нет доступного столба" end
            local a,r,c=scene(post,"HITCHUP")
            if not a or not dispatch(a,r,c) then return E,"Игра отклонила действие" end
            m.timeout=A.now+5
            return R,"Запрос отправлен"
        end}
end
