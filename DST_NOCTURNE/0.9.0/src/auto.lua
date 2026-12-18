-- Автоматика. Все изменения мира проходят через обычные действия игрока.
local function read(o,key,...)
    if o and type(o[key])=="function" then
        local ok,v=pcall(o[key],o,...)
        if ok then return v end
    end
end
local function tag(e,k) return read(e,"HasTag",k)==true end
local function valid(e) return read(e,"IsValid")==true end
local function visible(e)
    return valid(e) and read(e.entity,"IsVisible")==true and not
      (tag(e,"INLIMBO") or tag(e,"burning") or tag(e,"smolder") or tag(e,"irreplaceable") or tag(e,"NOCLICK"))
end
local function rep(e,k) return e and e.replica and e.replica[k] end
local function comp(e,k) return e and e.components and e.components[k] end
local function classified(e,k)
    local i=rep(e,"inventoryitem")
    return read(i and i.classified and i.classified[k],"value")
end
local function percent(e)
    local v=read(comp(e,"fueled"),"GetPercent")
    if type(v)=="number" and v>=0 and v<=1 then return v*100 end
    v=classified(e,"percentused")
    if type(v)=="number" and v>=0 and v<=100 then return v end
end
local function fresh(e)
    if tag(e,"spoiled") or tag(e,"stale") then return end
    local v=read(comp(e,"perishable"),"GetPercent")
    if type(v)=="number" and v>=0 and v<=1 then return v end
    v=classified(e,"perish")
    if v==63 then return 1 end
    if type(v)=="number" and v>=0 and v<=62 then return v/62 end
    if tag(e,"fresh") then return .53 end
end
local function clock(t)
    t=math.max(0,math.ceil(t))
    return string.format("%d:%02d", math.floor(t/60), t%60)
end
local function stack(e) return read(rep(e,"stackable"),"StackSize") or 1 end
local function hasRoom(i)
    return read(i,"IsFull")==false or read(read(i,"GetOverflowContainer"),"IsFull")==false
end
local function matches(a,e,k)
    return a and a.target==e and ACTIONS and ACTIONS[k] and a.action==ACTIONS[k]
end
return function(A)
    local p=A.p
    local W,R,E,D="ожидает","работает","ошибка","завершён"
    local function settings(id)
        local k="way_"..id
        if type(A.cfg[k])~="table" then A.cfg[k]={} end
        return A.cfg[k]
    end
    local function opt(c,k,values)
        for i,v in ipairs(values) do if c[k]==v then return v,i end end
        return values[1],1
    end
    local function choice(c,k,text,values,labels,icon)
        local v,i=opt(c,k,values)
        return {text=text,value=labels and labels[i] or tostring(v),icon=icon,
            tap=function() c[k]=values[i%#values+1] end}
    end
    local yn={"Нет","Да"}
    local function inv() return rep(p,"inventory") end
    local function controller() return comp(p,"playercontroller") end
    local function hand() return EQUIPSLOTS and read(inv(),"GetEquippedItem",EQUIPSLOTS.HANDS) end
    local function items()
        local list={}
        for _,e in ipairs(A.items()) do if valid(e) then list[#list+1]=e end end
        for _,e in pairs(read(read(inv(),"GetOverflowContainer"),"GetItems") or {}) do
            if valid(e) then list[#list+1]=e end
        end
        return list
    end
    local function counts()
        local n={}
        for _,e in ipairs(items()) do n[e.prefab]=(n[e.prefab] or 0)+stack(e) end
        return n
    end
    local function count(k) return counts()[k] or 0 end
    local function alert()
        local e=read(rep(p,"combat"),"GetTarget")
        return tag(p,"attack") or (valid(e) and read(rep(e,"combat"),"GetTarget")==p
            and (read(p,"GetDistanceSqToInst",e) or 0)<36)
    end
    local function line() return read(rep(hand(),"fishingrod"),"GetTarget") end
    local function available(e)
        return valid(e) and not A.protected(e) and read(rep(e,"inventoryitem"),"IsGrandOwner",p)==true
    end
    local function fits(e)
        local q=rep(e,"equippable")
        return EQUIPSLOTS and EQUIPSLOTS.HANDS and available(e) and read(q,"EquipSlot")==EQUIPSLOTS.HANDS
            and (not q.IsRestricted or read(q,"IsRestricted",p)==false)
    end
    local function rpc(k,...)
        if RPC and RPC[k] and type(SendRPCToServer)=="function" then
            return SendRPCToServer(RPC[k],...)~=false
        end
        return false
    end
    local function equip(m,e,msg)
        local h=hand()
        if not fits(e) then return E,"Предмет недоступен" end
        if h and (A.protected(h) or tag(h,"irreplaceable")) then return W,"Предмет в руке защищён" end
        if line() then return W,"Леска в воде" end
        A.claim(1)
        if A.host then
            local i=comp(p,"inventory")
            if not i or not i.EquipActionItem or i:EquipActionItem(e)==false then return E,"Нельзя взять предмет" end
        elseif not rpc("EquipActionItem",e) then return E,"Смена недоступна" end
        m.equip={e=e,by=A.now+3,msg=msg}
        return R,msg
    end
    local function checkEquip(m)
        local q=m.equip
        if hand()==q.e then
            m.equip=nil
            return R,"В руке · "..A.name(q.e)
        end
        if A.now>=q.by then return E,"Смена не подтверждена" end
        A.claim(.55)
        return W,q.msg
    end
    local function action(a)
        local pc=controller()
        A.claim(.8)
        if A.host then
            if pc.locomotor and pc.locomotor.PushAction then return pc.locomotor:PushAction(a,true)~=false end
        elseif pc.RemoteActionButton then
            if not pc.locomotor then
                if a.action.pre_action_cb then a.action.pre_action_cb(a) end
                return pc:RemoteActionButton(a,true)~=false
            elseif read(pc,"CanLocomote") and pc.locomotor.PreviewAction then
                local valid=A.guard(a.target)
                a.preview_cb=function() if valid() then pc:RemoteActionButton(a,true) end end
                return pc.locomotor:PreviewAction(a,true)~=false
            end
        end
        return false
    end

    local lights={lantern=1,torch=2,lighter=3,minerhat=4,nightstick=5,pumpkin_lantern=6}
    local speed=settings("speed")
    local sticks={cane=true,orangestaff=true}
    local function weapon(e)
        return e and not sticks[e.prefab] and not lights[e.prefab] and read(rep(e,"inventoryitem"),"IsWeapon")
            and not (tag(e,"CHOP_tool") or tag(e,"MINE_tool") or tag(e,"DIG_tool") or tag(e,"HAMMER_tool") or tag(e,"rangedweapon"))
    end
    A.add{id="speed",group="Путь",title="Походный шаг",icon="cane",priority=32,interval=.25,allowWalk=true,allowBusy=true,
        desc="Трость на ходу, прежнее оружие при атаке. Инструменты останутся в руке.",
        rows=function(m) return {
            choice(speed,"first","Первый выбор",{"cane","orangestaff"},{"Трость","Посох"}),
            choice(speed,"rest","Вернуть при остановке",{0,1},yn),
            {text="Запомнено",value=valid(m.last) and A.name(m.last) or "Нет"}
        } end,
        start=function(m) m.last=nil;m.equip=nil;m.rest=nil end,
        tick=function(m)
            if m.equip then return checkEquip(m) end
            local pc,h=controller(),hand()
            if not pc or line() then return W,"Руки заняты" end
            if weapon(h) then m.last=h end
            local act=read(p,"GetBufferedAction")
            local attack=tag(p,"attack") or read(p.sg,"HasStateTag","abouttoattack") or (act and ACTIONS and act.action==ACTIONS.ATTACK)
            if act and (not ACTIONS or (not attack and act.action~=ACTIONS.WALKTO)) then return W,"Другое действие" end
            if h and not weapon(h) and not sticks[h.prefab] then return W,"Сохраняю экипировку" end
            local moving=pc.directwalking or pc.dragwalking
            if not moving then m.rest=m.rest or A.now else m.rest=nil end
            if attack or (speed.rest==1 and m.rest and A.now-m.rest>1) then
                if h and sticks[h.prefab] and fits(m.last) then return equip(m,m.last,"Возвращаю оружие") end
                return W,"Нет смены" 
            end
            if not moving or read(pc,"IsBusy") or read(pc,"IsDoingOrWorking") then return W,"Жду движения" end
            if h and sticks[h.prefab] then return R,A.name(h) end
            local best
            for _,e in ipairs(items()) do
                if sticks[e.prefab] and fits(e) then
                    best=e
                    if e.prefab==(speed.first or "cane") then break end
                end
            end
            if not best then return W,"Нет трости или посоха" end
            if not h then m.last=nil end
            return equip(m,best,"Беру "..A.name(best))
        end}

    local swap=settings("swap")
    local function candidates()
        local t={}
        for _,e in ipairs(items()) do if fits(e) then t[#t+1]=e end end
        table.sort(t,function(a,b)
            if a.prefab==b.prefab then return (a.GUID or 0)<(b.GUID or 0) end
            return a.prefab<b.prefab
        end)
        return t
    end
    A.add{id="swap",group="Путь",title="Быстрая смена",icon="axe",priority=82,interval=.25,
        desc="Выберите предмет для руки. Запуск даёт пять секунд на смену.",
        rows=function()
            local t={{text="Выбрано",value=type(swap.pick)=="string" and A.name(swap.pick) or "Нет"}}
            for _,e in ipairs(candidates()) do
                local k=e.prefab
                t[#t+1]={text=A.name(e),icon=k,value="Выбрать",tap=function() swap.pick=k end}
            end
            return t
        end,
        start=function(m) m.equip=nil;m.by=A.now+5;m.pick=swap.pick end,
        tick=function(m)
            if m.equip then
                if hand()==m.equip.e then return D,A.name(hand()) end
                return checkEquip(m)
            end
            if A.now>m.by then return D,"Срок смены истёк" end
            if not m.pick then return D,"Сначала выберите предмет" end
            if hand() and hand().prefab==m.pick then return D,"Уже в руке" end
            for _,e in ipairs(candidates()) do if e.prefab==m.pick then return equip(m,e,"Смена") end end
            return D,"Предмет недоступен"
        end}

    -- Only known recipes with no expected sanity cost enter the shortlist.
    local hc=settings("heal")
    local foods={"potato_cooked","tomato_cooked","trailmix","perogies","fishsticks","dragonpie","waffles","mashedpotatoes","honeyham","honeynuggets","butterflymuffin","fruitmedley","asparagussoup","fishtacos","frogglebunwich"}
    local food={}
    local ok,cook=pcall(require,"cooking")
    local recipes=ok and type(cook)=="table" and cook.recipes or {}
    for i,k in ipairs(foods) do
        local r=(recipes.cookpot or {})[k]
        local hp=r and r.health or (i<=2 and TUNING and TUNING.HEALING_MED)
        if type(hp)=="number" and hp>0 and (not r or (type(r.sanity)=="number" and r.sanity>=0)) then food[k]=hp end
        if hc[k]==nil then hc[k]=i<=3 end
    end
    local low={35,25,45,55}
    local high={70,60,80,90}
    local function plan(cur,max)
        local totals=counts()
        local best,score
        for _,e in ipairs(items()) do
            local k=e.prefab
            if (totals[k] or 0)>opt(hc,"reserve",{1,0,2,3}) and food[k] and hc[k]==true and available(e) then
                local freshness=fresh(e)
                local ed=comp(e,"edible")
                local hp=ed and read(ed,"GetHealth",p) or food[k]
                local san=read(ed,"GetSanity",p)
                local actions=read(comp(p,"playeractionpicker"),"GetInventoryActions",e)
                local a=actions and actions[1]
                local tile=a and ACTIONS and ACTIONS.EAT and a.action==ACTIONS.EAT
                local b=read(controller(),"GetItemSelfAction",e)
                if hp>0 and hp<=max-cur+1 and freshness and freshness>.52 and (not san or san>=0)
                    and (tile or (b and ACTIONS and ACTIONS.EAT and b.action==ACTIONS.EAT)) then
                    local s=math.abs(cur+hp-max*opt(hc,"high",high)/100)+freshness*10
                    if not score or s<score then best={e=e,hp=hp,tile=tile};score=s end
                end
            end
        end
        return best
    end
    A.add{id="heal",group="Путь",title="Бережное лечение",icon="perogies",priority=92,interval=.5,
        desc="Только отмеченная свежая еда без заметной потери лечения. Закреплённое не расходуется.",
        rows=function(m)
            local t={choice(hc,"low","Начинать при %",low),choice(hc,"high","Цель, %",high),
                choice(hc,"reserve","Оставлять каждого вида",{1,0,2,3}),{text="Съедено за сеанс",value=tostring(m.used or 0)}}
            for _,k in ipairs(foods) do
                local n=k
                if food[n] then t[#t+1]={text=A.name(n),icon=n,value=hc[n] and ("+"..math.floor(food[n])) or "Беречь",
                    tap=function() hc[n]=not hc[n] end} end
            end
            return t
        end,
        start=function(m) m.used=0;m.meal=nil;m.cure=false end,
        tick=function(m)
            if p.prefab=="wormwood" or p.prefab=="warly" or p.prefab=="wanda" then return D,"Нужна особая диета" end
            local h=rep(p,"health")
            local cur,max=read(h,"GetCurrent"),read(h,"MaxWithPenalty")
            if not max or max<=0 or not cur or cur<=0 then return W,"Нет показаний здоровья" end
            local frac=cur/max
            if m.meal then
                local q=m.meal
                if count(q.k)<q.before and cur>q.cur then
                    m.meal=nil;m.used=m.used+1
                    return R,"Здоровье +"..math.floor(cur-q.cur),frac
                end
                if A.now>=q.by then return E,"Лечение не подтверждено" end
                A.claim(.7)
                return W,A.name(q.k).." · жду эффекта",frac
            end
            if frac*100<=opt(hc,"low",low) then m.cure=true elseif frac*100>=opt(hc,"high",high) then m.cure=false end
            if not m.cure or line() or alert() then return W,"Здоровье "..math.floor(frac*100).."%",frac end
            local q=plan(cur,max)
            if not q then return W,"Нет подходящей еды",frac end
            local k=q.e.prefab
            local i=inv()
            local use=i and (q.tile and i.UseItemFromInvTile or i.ControllerUseItemOnSelfFromInvTile)
            if not use or (q.tile and not i.UseItemFromInvTile) then return E,"Приём пищи недоступен" end
            local n=count(k)
            if n<=opt(hc,"reserve",{1,0,2,3}) then return W,"Оставляю запас",frac end
            A.claim(1)
            if use(i,q.e)==false then return E,"Еда недоступна" end
            m.meal={k=k,before=n,by=A.now+6,cur=cur}
            return R,A.name(k).." · к цели +"..math.floor(q.hp),frac
        end}

    local lc=settings("light")
    local function inDark()
        local st=A.world.state or {}
        local cave=tag(A.world,"cave")
        local lit=read(p.LightWatcher,"IsInLight")
        if lit==nil then lit=read(p,"IsInLight") end
        if lit~=nil then return not lit end
        return st.isnight and not st.isfullmoon or cave
    end
    local function litItem(e) return e and lights[e.prefab] and not tag(e,"fueldepleted") and percent(e)~=0 end
    local function head() return EQUIPSLOTS and read(inv(),"GetEquippedItem",EQUIPSLOTS.HEAD) end
    A.add{id="light",group="Путь",title="Сумеречный дозор",icon="torch",priority=96,interval=.5,
        desc="В темноте берёт свет. На рассвете возвращает прежний предмет, если рука не менялась.",
        rows=function() return {
            choice(lc,"first","Первый выбор",{"lantern","torch","lighter"},{"Фонарь","Факел","Зажигалка"}),
            choice(lc,"swap","Разрешить замену",{0,1},yn),
            choice(lc,"warn","Напомнить в сумерках",{1,0},{"Да","Нет"}),
            {text="Освещение",value=inDark() and "Темно" or "Светло"}
        } end,
        start=function(m) m.equip=nil;m.mine=nil;m.previous=nil;m.warn=nil end,
        tick=function(m)
            if m.equip then return checkEquip(m) end
            local h,st=hand(),A.world.state or {}
            if st.isdusk and not m.warn and lc.warn~=0 then A.note("Сумерки · проверьте запас света");m.warn=true end
            if not st.isdusk then m.warn=nil end
            if m.mine and h~=m.mine then
                m.mine=nil;m.previous=nil
                if h then return D,"Ручная смена" end
            end
            if line() or alert() then return W,"Руки заняты" end
            if m.mine and st.isday and not tag(A.world,"cave") and fits(m.previous) then
                local e=m.previous;m.mine=nil;m.previous=nil
                return equip(m,e,"Возвращаю предмет")
            end
            if litItem(h) or litItem(head()) then return R,"Свет надет" end
            if not inDark() then return W,"Достаточно света" end
            if h and lc.swap~=1 then return W,"Освободите руку" end
            local best,score
            for _,e in ipairs(items()) do
                if litItem(e) and lights[e.prefab]<=3 and fits(e) then
                    local s=(e.prefab==(lc.first or "lantern") and 0 or lights[e.prefab])*110-(percent(e) or 1)
                    if not score or s<score then best=e;score=s end
                end
            end
            if not best then return W,"Нужен свет" end
            local state,msg=equip(m,best,"Беру "..A.name(best))
            if state==R then m.previous=m.previous or h;m.mine=best end
            return state,msg
        end}

    local fc=settings("fuel")
    local thresholds={20,10,30,40}
    A.add{id="fuel",group="Путь",title="Заправка фонаря",icon="lightbulb",priority=70,interval=.75,
        desc="Одна порция за раз. Без подтверждения роста заряда заправка остановится.",
        rows=function(m) return {
            choice(fc,"low","Заправлять при %",thresholds),
            choice(fc,"keep","Запас лампочек",{1,0,2,4,8}),
            choice(fc,"bugs","Тратить светлячков",{0,1},yn),
            {text="Заправок",value=tostring(m.n or 0)}
        } end,
        start=function(m) m.n=0;m.q=nil end,
        tick=function(m)
            local h=hand()
            local v=percent(h)
            if m.q then
                local q=m.q
                if h~=q.h then return D,"Фонарь снят" end
                if v and v>q.v then
                    m.q=nil;m.n=m.n+1
                    return R,"Заряд "..math.floor(v).."%",v/100
                end
                if A.now>q.by then return E,"Заправка не подтверждена" end
                return W,"Проверяю заряд"
            end
            if not h or h.prefab~="lantern" or not v then return W,"Нужен фонарь в руке" end
            if v>opt(fc,"low",thresholds) then return W,"Заряд "..math.floor(v).."%",v/100 end
            local bulbs=count("lightbulb")
            local best,a
            for _,e in ipairs(items()) do
                local bulb=e.prefab=="lightbulb" and bulbs>opt(fc,"keep",{1,0,2,4,8})
                if (bulb or (fc.bugs==1 and e.prefab=="fireflies")) and available(e) then
                    local b=read(controller(),"GetItemUseAction",e,h)
                    if matches(b,h,"ADDFUEL") or matches(b,h,"ADDWETFUEL") then
                        best=e;a=b.action
                        if bulb then break end
                    end
                end
            end
            if not best then return W,"Нужно доступное топливо",v/100 end
            A.claim(1)
            if A.host then
                local i=comp(p,"inventory")
                if not i or not i.ControllerUseItemOnItemFromInvTile or
                    i:ControllerUseItemOnItemFromInvTile(h,best,a.code,a.mod_name)==false then return E,"Заправка недоступна" end
            elseif not rpc("ControllerUseItemOnItemFromInvTile",a.code,h,best,a.mod_name) then return E,"Заправка недоступна" end
            m.q={v=v,h=h,by=A.now+5}
            return R,A.name(best),v/100
        end}

    local base={lantern="LANTERN_LIGHTTIME",torch="TORCH_FUEL",minerhat="MINERHAT_LIGHTTIME"}
    local localCfg=settings("localburn")
    local function carried()
        local result={}
        local function add(e)
            if not e then return end
            local k=base[e.prefab]
            local time=k and TUNING and TUNING[k]
            local v=percent(e)
            if v and time then result[#result+1]={text=A.name(e),value="~ "..clock(time*v/100),icon=e.prefab,bar=v/100} end
        end
        add(hand());add(head())
        for _,e in ipairs(items()) do add(e) end
        return result
    end
    A.add{id="localburn",group="Путь",title="Запас света",icon="lantern",passive=true,interval=1,
        desc="Номинальное время для каждого фонаря, факела и каски. Заряд предметов не суммируется.",
        rows=function()
            local t=carried()
            table.insert(t,1,choice(localCfg,"warn","Предупреждать при %",{15,5,10,20,25}))
            return t
        end,
        tick=function(m)
            local lst=carried()
            local active=base[hand() and hand().prefab] and hand() or head()
            if not active or not lst[1] or lst[1].icon~=active.prefab or percent(active)==nil then return W,"Нет активного света" end
            local q=lst[1]
            if q.bar*100<=opt(localCfg,"warn",{15,5,10,20,25}) then
                if m.warn~=active then m.warn=active;A.note("Свет на исходе · "..q.value) end
            else m.warn=nil end
            return R,q.text.." "..q.value,q.bar
        end}

    local fires={campfire=true,firepit=true,coldfire=true,coldfirepit=true,lantern=true,pumpkin_lantern=true}
    local fire=settings("fire")
    local function burning()
        local t={}
        local function add(e)
            local f=comp(e,"fueled")
            if not f or not f.currentfuel then return end
            local rate=(f.rate or 1)*(read(f.rate_modifiers,"Get") or 1)
            local value=(rate>0 and f.consuming) and clock(f.currentfuel/rate) or "Не горит"
            t[#t+1]={text=A.name(e),value=value,icon=lights[e.prefab] and e.prefab or "log",burn=f.consuming and rate>0 and f.currentfuel/rate or nil}
        end
        for _,e in pairs({hand(),head()}) do if lights[e.prefab] then add(e) end end
        for _,e in ipairs(A.find(opt(fire,"radius",{8,4,12}))) do
            if fires[e.prefab] and visible(e) then add(e) end
        end
        table.sort(t,function(a,b) return (a.burn or math.huge)<(b.burn or math.huge) end)
        return t
    end
    A.add{id="fire",group="Путь",title="До угасания",icon="log",passive=true,interval=1,
        desc="От первого угасающего источника. Нужен доступ к расходу топлива на сервере.",
        rows=function()
            local t=burning()
            table.insert(t,1,choice(fire,"radius","Радиус",{8,4,12}))
            return t
        end,
        tick=function()
            local t=burning()
            if not t[1] then return W,A.host and "Нет источников" or "Нет данных · см. запас света" end
            return R,t[1].text.." · "..t[1].value
        end}

    -- One fixed origin for the entire sortie. No unbounded pursuit chain.
    local gc=settings("gather")
    local goods={"cutgrass","twigs","flint","rocks","log","goldnugget","berries","carrot","seeds","lightbulb","ice","pinecone"}
    local plants={grass="cutgrass",sapling="twigs",berrybush="berries",berrybush2="berries",carrot_planted="carrot",flower_cave="lightbulb"}
    local limits={10,20,40,0,1,5}
    local function goal(k) return opt(gc,k,limits) end
    local function mode() return opt(gc,"mode",{1,2,3}) end
    local function radius() return opt(gc,"range",{4,2,6,8}) end
    local function origin(m)
        local x,_,z=A.call(p.Transform,"GetWorldPosition")
        m.x,m.z=x,z;m.ban={};m.pending=nil;m.n=0
    end
    A.add{id="gather",group="Путь",title="Сбор по списку",icon="cutgrass",interval=.5,priority=15,
        desc="От места запуска. Число у ресурса задаёт цель в сумке. Ноль исключает его.",
        rows=function(m)
            local t={choice(gc,"mode","Источники",{1,2,3},{"Предметы","Растения","Оба"}),
                choice(gc,"range","Радиус от старта",{4,2,6,8}),
                {text="Подтверждено",value=tostring(m.n or 0)}}
            local n=counts()
            for _,k in ipairs(goods) do
                local r=choice(gc,k,A.name(k),limits,nil,k)
                r.value=(n[k] or 0).." / "..r.value
                t[#t+1]=r
            end
            return t
        end,
        start=origin,stop=function(m) m.pending=nil;m.ban=nil end,
        tick=function(m)
            if not m.x or not m.z then return E,"Нет координат" end
            local n=counts()
            if m.pending then
                local q=m.pending
                if (n[q.k] or 0)>q.before then
                    m.n=m.n+1;m.pending=nil
                    return R,"Собрано · "..A.name(q.k)
                elseif A.now>=q.by then
                    m.ban[q.id]=A.now+10;m.pending=nil
                    return W,"Пропускаю цель"
                end
                A.claim(.7)
                return W,"В пути · "..A.name(q.k)
            end
            if alert() or line() then return W,"Сначала закончите действие" end
            local x,_,z=A.call(p.Transform,"GetWorldPosition")
            local r=radius()
            if not x or (x-m.x)^2+(z-m.z)^2>r*r then return D,"Вышли за пределы зоны" end
            for id,expiry in pairs(m.ban) do if expiry<=A.now then m.ban[id]=nil end end
            local allowed,room={},hasRoom(inv())
            for _,k in ipairs(goods) do
                if (n[k] or 0)<goal(k) and not A.protected(k) then allowed[k]=true end
            end
            if not next(allowed) then return D,"Список выполнен" end
            if not room then
                local stackable={}
                for _,e in ipairs(items()) do
                    if allowed[e.prefab] and read(rep(e,"stackable"),"IsFull")==false then stackable[e.prefab]=true end
                end
                allowed=stackable
                if not next(allowed) then return W,"Нет места" end
            end
            local best,score
            for _,e in ipairs(A.find(r)) do
                local plant=plants[e.prefab]
                local k=plant or e.prefab
                if allowed[k] and e.GUID and not m.ban[e.GUID] and ((plant and room and mode()~=1 and tag(e,"pickable")) or (not plant and mode()~=2))
                    and visible(e) and not A.protected(e) and (plant or stack(e)+(n[k] or 0)<=goal(k)) then
                    local a,_,b=A.call(e.Transform,"GetWorldPosition")
                    if a and (a-m.x)^2+(b-m.z)^2<=r*r then
                        local d=(x-a)^2+(z-b)^2
                        local s=d/(r*r)+(n[k] or 0)/goal(k)
                        if not score or s<score then best={e=e,id=e.GUID,k=k,plant=plant,before=n[k] or 0,by=A.now+6};score=s end
                    end
                end
            end
            if not best then return W,"Нет подходящих целей" end
            local a=read(controller(),"GetActionButtonAction",best.e)
            if not matches(a,best.e,best.plant and "PICK" or "PICKUP") or not action(a) then
                m.ban[best.id]=A.now+5
                return W,"Цель недоступна"
            end
            m.pending=best
            return R,"Собираю · "..A.name(best.k)
        end}

    local fish=settings("fishing")
    local ponds={pond=true,pond_mos=true,pond_cave=true}
    local catch={fish=true,pondfish=true,eel=true,pondeel=true}
    local function catchTotal()
        local n=counts()
        return (n.fish or 0)+(n.pondfish or 0)+(n.eel or 0)+(n.pondeel or 0)
    end
    local function cast(pond)
        local pc=controller()
        local left,right=A.call(pc,"GetSceneItemControllerAction",pond)
        local a,alt
        if matches(left,pond,"FISH") then a=left
        elseif matches(right,pond,"FISH") then a=right;alt=true end
        if not a then return false end
        A.claim(1)
        if A.host then return pc.DoAction and pc:DoAction(a)~=false end
        return rpc(alt and "ControllerAltActionButton" or "ControllerActionButton",a.action.code,pond,true,
            a.action.canforce and true or nil,a.action.mod_name)
    end
    local function reel(h,e)
        if not ACTIONS or not ACTIONS.REEL or line()~=e or not visible(e) then return false end
        if A.host then
            local rod=comp(h,"fishingrod")
            if not BufferedAction or not (read(rod,"HasHookedFish") or read(rod,"FishIsBiting")) then return false end
            return BufferedAction(p,e,ACTIONS.REEL,h):Do()~=false
        end
        return rpc("ControllerActionButton",ACTIONS.REEL.code,e,true,nil,ACTIONS.REEL.mod_name)
    end
    local function nearest(radius,allow)
        local target,dist
        for _,e in ipairs(A.find(radius)) do
            if allow(e) and visible(e) then
                local d=read(p,"GetDistanceSqToInst",e)
                if d and (not dist or d<dist) then target=e;dist=d end
            end
        end
        return target
    end
    local function anglers(m)
        local h=hand()
        local rod=rep(h,"fishingrod")
        local target=line()
        local pc=controller()
        local frac=m.n/m.goal
        if m.equip then return checkEquip(m) end
        if alert() then return D,"Прервано в бою",frac end
        if target then
            if target~=m.pond or h~=m.rod or not visible(target) or A.protected(h) then return D,"Ручной заброс",frac end
            if A.now>m.by then return E,"Проверьте леску",frac end
            A.claim(.8)
            m.line=true
            if read(rod,"HasCaughtFish") then
                m.landed=true
                return R,"Улов на крючке",frac
            end
            if read(rod,"HasHookedFish") then
                if not m.reel then
                    if not reel(h,target) then return E,"Подтягивание недоступно",frac end
                    m.reel=true
                end
                return R,"Вытягиваю",frac
            end
            local bite=tag(p,"nibble") or read(p.sg,"HasStateTag","nibble") or
                read(p.AnimState,"IsCurrentAnimation","bite_light_pre") or read(p.AnimState,"IsCurrentAnimation","bite_light_loop")
            if bite and not m.hook and not m.reel then
                if not reel(h,target) then return E,"Подсечка недоступна",frac end
                m.hook=true;m.bites=m.bites+1
                return R,"Подсекаю",frac
            end
            if not bite and not m.reel then m.hook=nil end
            return W,"Жду поклёвку",frac
        end
        if m.line then
            m.line=nil
            if not (m.reel or m.landed) then return D,"Заброс прерван",frac end
            m.collect=A.now+8
        end
        if m.collect then
            if catchTotal()>m.before then
                m.n=m.n+1;m.collect=nil;m.pick=nil;m.pond=nil;m.rod=nil
                if m.n>=m.goal then return D,"Улов · "..m.n,1 end
                return R,"Поймано · "..m.n,m.n/m.goal
            end
            if A.now>m.collect then return E,"Проверьте улов на берегу",frac end
        elseif m.pond then
            if A.now>m.sent+7 then return E,"Заброс не подтверждён",frac end
            A.claim(.7)
            return W,"Проверяю заброс",frac
        end
        if read(pc,"IsBusy") or read(pc,"IsDoingOrWorking") or read(p,"GetBufferedAction") or tag(p,"busy") then return W,"Занято",frac end
        if not hasRoom(inv()) then return D,"Освободите место",frac end
        if m.collect then
            A.claim(.7)
            if not m.pick then
                local e=nearest(4,function(v) return catch[v.prefab] and v.GUID and not m.existing[v.GUID] and not A.protected(v) end)
                local a=e and read(pc,"GetActionButtonAction",e)
                if matches(a,e,"PICKUP") and action(a) then m.pick=true end
            end
            return W,"Проверяю улов",frac
        end
        if inDark() then return W,"Темно",frac end
        local pond=nearest(5,function(e) return ponds[e.prefab] and tag(e,"fishable") end)
        if not pond then return W,"Подойдите к пруду",frac end
        if not rod then
            if litItem(h) then return W,"Сначала уберите свет",frac end
            for _,e in ipairs(items()) do if e.prefab=="fishingrod" and fits(e) then return equip(m,e,"Беру удочку") end end
            return D,"Нужна прудовая удочка",frac
        end
        if A.protected(h) then return D,"Удочка защищена",frac end
        local v=percent(h)
        local reserve=opt(fish,"reserve",{10,0,20,30})
        if reserve>0 and (not v or v<=reserve) then return D,v and "Оставляю запас удочки" or "Износ неизвестен",frac end
        m.existing={}
        for _,e in ipairs(A.find(9)) do if catch[e.prefab] and e.GUID then m.existing[e.GUID]=true end end
        m.before=catchTotal()
        if not cast(pond) then return E,"Нет действия заброса",frac end
        m.pond=pond;m.rod=h;m.by=A.now+80;m.sent=A.now;m.reel=nil;m.hook=nil;m.landed=nil
        return R,"Заброс",frac
    end
    A.add{id="fishing",group="Путь",title="Тихий пруд",icon="fishingrod",priority=75,interval=.25,allowBusy=true,
        desc="Встаньте у пруда. Считает прирост рыбы в сумке. Цель фиксируется при запуске.",
        rows=function(m)
            local v=percent(hand())
            return {choice(fish,"goal","Улов за сеанс",{3,5,10,1,2}),
                choice(fish,"reserve","Беречь удочку, %",{10,0,20,30}),
                {text="Поклёвок",value=tostring(m.bites or 0)},
                {text="Поймано",value=tostring(m.n or 0)},
                {text="Ресурс удочки",value=rep(hand(),"fishingrod") and v and (math.floor(v).."%") or "Нет данных"}}
        end,
        start=function(m)
            m.goal=opt(fish,"goal",{3,5,10,1,2});m.n=0;m.bites=0
        end,
        stop=function(m)
            m.pond=nil;m.equip=nil;m.rod=nil;m.line=nil;m.collect=nil;m.pick=nil;m.existing=nil
        end,tick=anglers}
end
