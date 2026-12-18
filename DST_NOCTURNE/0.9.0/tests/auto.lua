-- Simulated DST inventory/controller. Run from Sever.
local time=100
function GetTime() return time end
EQUIPSLOTS={HANDS=1,HEAD=2}
TUNING={HEALING_MED=20,LANTERN_LIGHTTIME=480,TORCH_FUEL=75}
ACTIONS={PICKUP={},PICK={},EAT={},ADDFUEL={code=3},FISH={code=5},REEL={code=6},ATTACK={},WALKTO={}}
local slots,h,room,target,hook,caught,hp,lit,world,entities,log,busy
local id=0
local function obj(k,n)
    id=id+1
    local e={prefab=k,GUID=id,replica={},components={},tags={},entity={IsVisible=function() return true end},Transform={GetWorldPosition=function() return 0,0,0 end},n=n or 1}
    function e:IsValid() return self.n>0 end
    function e:HasTag(t) return self.tags[t]==true end
    function e:GetDistanceSqToInst() return 1 end
    e.replica.inventoryitem={IsGrandOwner=function() return true end,IsWeapon=function() return k=="spear" end,
        classified={percentused={value=function() return e.pct end}}}
    e.replica.stackable={StackSize=function() return e.n end}
    e.replica.equippable={EquipSlot=function() return 1 end,IsRestricted=function() return false end}
    return e
end
local function change(e)
    log[#log+1]=e.prefab
    for i,v in pairs(slots) do if v==e then slots[i]=h;h=e;return end end
    error("unowned")
end
local function push(a)
    local e=a.target
    log[#log+1]=e.prefab
    slots[#slots+1]=obj(e.prefab,e.n);e.n=0
end
local p,pc,inv
local function init(host)
    time=time+10
    p=obj("wilson");ThePlayer=p;p.HUD={}
    world={state={isday=true},ismastersim=host};TheWorld=world
    slots,h,room,target,hook,caught,hp,lit,entities,log,busy={},nil,true,nil,false,false,20,true,{},{},false
    TheSim={FindEntities=function() return entities end}
    p.LightWatcher={IsInLight=function() return lit end}
    inv={GetItems=function() return slots end,GetEquippedItem=function(_,s) if s==1 then return h end end,
        IsFull=function() return not room end,EquipActionItem=function(_,e) change(e) end,
        UseItemFromInvTile=function(_,e) log[#log+1]=e.prefab;e.n=e.n-1;hp=hp+20 end,
        ControllerUseItemOnItemFromInvTile=function(_,lamp,e) lamp.pct=70;e.n=e.n-1;log[#log+1]=e.prefab end}
    p.replica.inventory=inv;p.components.inventory=inv
    p.replica.health={GetCurrent=function() return hp end, MaxWithPenalty=function() return 100 end}
    pc={GetActionButtonAction=function(_,e) return {target=e,action=ACTIONS.PICKUP} end,
        RemoteActionButton=function(_,a) push(a) end,
        GetSceneItemControllerAction=function(_,e) return {target=e,action=ACTIONS.FISH} end,
        IsBusy=function() return busy end, IsEnabled=function() return not busy end,
        GetItemUseAction=function(_,e,lamp) return {target=lamp,action=ACTIONS.ADDFUEL} end,
        DoAction=function(_,a) target=a.target end}
    if host then pc.locomotor={PushAction=function(_,a) push(a) end} end
    p.components.playercontroller=pc
    p.components.playeractionpicker={GetInventoryActions=function() return {{action=ACTIONS.EAT}} end}
    RPC={EquipActionItem=1,ControllerUseItemOnItemFromInvTile=2,ControllerActionButton=3}
    local function reel()
        if not hook then hook=true else caught=true end
    end
    BufferedAction=function() return {Do=reel} end
    SendRPCToServer=function(r,k,e,f)
        if r==1 then change(k)
        elseif r==2 then inv:ControllerUseItemOnItemFromInvTile(e,f)
        elseif r==3 and k==5 then target=e
        elseif r==3 and k==6 then reel()
        else error("bad RPC") end
    end
    local A=dofile("src/core.lua")(p,world)
    dofile("src/auto.lua")(A)
    for _,m in ipairs(A.modules) do assert(#m.rows(m)>0,m.id) end
    return A
end
local function step(a,dt)
    time=time+(dt or 1);a.step()
    for _,m in ipairs(a.modules) do assert(m.state~="ошибка",m.id.." "..m.reason) end
end
for _,host in ipairs({true,false}) do
    local a=init(host)
    local food=obj("potato_cooked",3);food.tags.fresh=true;slots={food}
    a.start("heal");a.cfg.pins.potato_cooked=true;step(a);assert(hp==20)
    a.cfg.pins.potato_cooked=nil;food.tags.stale=true;step(a);assert(hp==20)
    food.tags.stale=nil;step(a);assert(hp==40);step(a);step(a);step(a);step(a);assert(hp==60 and food.n==1)
    a=init(host);lit=false;world.state.isday=false;h=obj("axe");slots={obj("lantern")};slots[1].pct=25
    a.cfg.way_light.swap=1;a.start("light");step(a);assert(h.prefab=="lantern");step(a)
    a.start("localburn");step(a);assert(a.by.localburn.progress==.25)
    h.components.fueled={currentfuel=60,rate=2,consuming=true};a.start("fire");step(a);assert(a.by.fire.reason:find("0:30"))
    world.state.isday=true;lit=true;step(a);assert(h.prefab=="axe")
    a=init(host);h=obj("lantern");h.pct=10;slots={obj("lightbulb",2)};a.start("fuel");step(a);step(a)
    assert(h.pct==70 and slots[1].n==1 and a.by.fuel.n==1)
    a=init(host);h=obj("spear");slots={obj("cane")};pc.directwalking=true;a.start("speed");step(a);assert(h.prefab=="cane")
    step(a);p.tags.attack=true;pc.directwalking=false;step(a);assert(h.prefab=="spear")
    a=init(host);a.cfg.way_swap.pick="axe";slots={obj("axe")};a.start("swap");step(a);step(a);assert(h.prefab=="axe" and not a.by.swap.enabled)
    a=init(host);entities={obj("twigs",11),obj("flint",2)};a.start("gather");room=false;step(a);assert(#log==0)
    room=true;pc.directwalking=true;step(a);assert(#log==0);pc.directwalking=false;step(a);step(a)
    assert(log[1]=="flint" and a.by.gather.n==1)
    a=init(host);h=obj("fishingrod");h.pct=100;h.replica.fishingrod={GetTarget=function() return target end,
        HasHookedFish=function() return hook end,HasCaughtFish=function() return caught end,FishIsBiting=function() return true end}
    h.components.fishingrod=h.replica.fishingrod
    local pond=obj("pond");pond.tags.fishable=true;entities={pond}
    a.cfg.way_fishing.goal=1;a.start("fishing");step(a);assert(target==pond)
    busy=true;p.tags.nibble=true;step(a,.25);assert(hook);step(a,.25);assert(caught)
    step(a,.25);busy=false;target=nil;entities[2]=obj("fish");step(a);step(a)
    assert(a.by.fishing.n==1 and not a.by.fishing.enabled)
end
print("auto: 9 commands x host/guest OK")
