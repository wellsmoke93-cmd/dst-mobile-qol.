-- texlua tests/farm.lua (из каталога Sever). Только симуляция.
local seconds=0
function GetTime() return seconds end
local field,items={},{}
local nextId=0
local function ent(n,x,z,tags)
 nextId=nextId+1
 local e={prefab=n,GUID=nextId,tags=tags or {},Transform={GetWorldPosition=function() return x,0,z end},
  IsValid=function(self) return not self.gone end,HasTag=function(self,k) return self.tags[k] end}
 return e
end
WORLD_TILES={FARMING_SOIL=1}
ACTIONS={TILL={},PLANTSOIL={code=3},INTERACT_WITH={},PICK={}}
EQUIPSLOTS={HANDS=1}
Vector3=function(x,y,z) return {x=x,z=z} end
TheSim={FindEntities=function() return field end}
local function tile(x) return math.floor(x/4+.5) end
TheWorld={state={season='spring'},Map={
 GetTileAtPoint=function(_,x,y,z) if tile(x)==0 and tile(z)==0 then return 1 end end,
 GetTileCoordsAtPoint=function(_,x,y,z) return tile(x),tile(z) end,
 GetTileCenterPoint=function(_,x,z) return x*4,0,z*4 end,
 CanTillSoilAtPoint=function(_,x,y,z)
  for _,e in ipairs(field) do if e:IsValid() then local a,_,b=e.Transform:GetWorldPosition()
   if (x-a)^2+(z-b)^2<1.25^2 then return false end end end
  return true
 end}}
local d={};package.loaded['prefabs/farm_plant_defs']={PLANT_DEFS=d}
d.carrot={good_seasons={spring=true},nutrient_consumption={1,0,0},nutrient_restoration={[2]=true}}
d.tomato={good_seasons={spring=true},nutrient_consumption={0,1,0},nutrient_restoration={[1]=true}}
local hoe=ent('farm_hoe')
local inv={GetItems=function() return items end,GetEquippedItem=function() return hoe end,
 GetItemInSlot=function(_,i) return items[i] end,GetNumSlots=function() return 15 end}
local pc={ismastersim=true,
 GetGroundUseAction=function(_,pt) return nil,{action=ACTIONS.TILL,pos=pt} end,
 GetItemUseAction=function(_,s,e) return {action=ACTIONS.PLANTSOIL,target=e,invobject=s} end,
 GetActionButtonAction=function(_,e) return {action=e.stage==5 and ACTIONS.PICK or ACTIONS.INTERACT_WITH,target=e} end,
 locomotor={PushAction=function(_,a)
  if a.action==ACTIONS.PICK then a.target.gone=true else a.target.tags.tendable_farmplant=nil end
 end},
 DoAction=function(_,a)
  if a.action==ACTIONS.TILL then field[#field+1]=ent('soil',a.pos.x,a.pos.z,{soil=true})
  else
   local x,_,z=a.target.Transform:GetWorldPosition()
   a.target.gone=true
   local n=a.invobject.prefab:match('(.+)_seeds')
   a.invobject.n=a.invobject.n-1
   local e=ent('farm_plant_'..n,x,z,{farm_plant=true,tendable_farmplant=true})
   e.stage=2;e.GetResearchStage=function(self) return self.stage end
   field[#field+1]=e
  end
 end}
ThePlayer=ent('player',0,0);ThePlayer.HUD={};ThePlayer.components={playercontroller=pc};ThePlayer.replica={inventory=inv}
for _,n in ipairs({'carrot','tomato'}) do
 local e=ent(n..'_seeds');e.n=5
 e.replica={inventoryitem={IsGrandOwner=function() return true end},stackable={StackSize=function() return e.n end}}
 items[#items+1]=e
end
local A=dofile('src/core.lua')(ThePlayer,TheWorld,{garden={shape='bad'}})
dofile('src/farm.lua')(A)
local F,T,C=A.by.farm,A.by.till,A.by.crop
local function calc(m)
 for _,r in ipairs(m.rows(m)) do if r.text=='Рассчитать' then r.tap();return end end
 error('no button')
end
local function advance(n) for _=1,n do seconds=seconds+.5;A.step() end end
local function go(m)
 calc(m);assert(m.plan,A.logs[1]);A.start(m.id);advance(30)
 assert(m.state=='завершён',m.reason)
end
for i,k in ipairs({9,8,10,4,5}) do A.cfg.garden.shape=i;calc(T);assert(#T.plan.jobs==k) end
A.cfg.garden.shape=2;go(T)
assert(#field==8)
A.cfg.pins.carrot_seeds=true;calc(F);assert(not F.plan)
A.cfg.pins.carrot_seeds=nil;calc(F);assert(#F.plan.jobs==8)
A.start('farm');TheWorld.state.season='winter';advance(1);assert(F.state=='ошибка')
TheWorld.state.season='spring';go(F);assert(items[1].n==1 and items[2].n==1)
A.cfg.garden.mode=4;go(F)
for _,e in ipairs(field) do if e:IsValid() then assert(not e.tags.tendable_farmplant);e.stage=5 end end
A.start('crop');advance(1);assert(C.progress==1,C.reason)
A.cfg.garden.mode=5;go(F);advance(10);assert(C.progress==0)
pc.ismastersim=false
RPC={ControllerAltActionButtonPoint=5}
local sent=0
SendRPCToServer=function() sent=sent+1 end
pc.locomotor=nil
calc(T);A.start('till');advance(25);assert(sent==1 and T.state=='ошибка',T.reason)
print('farm: host till 5 layouts, season rejection, pins, 4+4 reserve, tend, journal, harvest, guest timeout OK')
A.cfg.garden.shape=6
calc(T);assert(#T.plan.jobs==8)
for _,r in ipairs(T.rows(T)) do if r.text=='Сохранить схему' then r.tap() end end
A.cfg.garden.mask=32;calc(T);assert(#T.plan.jobs==1)
for _,r in ipairs(T.rows(T)) do if r.text:find('Восстановить') then r.tap() end end
assert(A.cfg.garden.mask==495)
TheWorld.Map.GetTileAtPoint=function(_,x,y,z) if tile(x)>=0 and tile(x)<=1 and tile(z)==0 then return 1 end end
for i=0,1 do for j=-1,1 do for h=-1,1 do field[#field+1]=ent('soil',4*i+1.275*j,1.275*h,{soil=true}) end end end
items[3]=ent('garlic_seeds')
items[3].replica=items[1].replica
for _,e in ipairs(items) do e.n=7 end
d.garlic={good_seasons={spring=true},nutrient_consumption={0,0,1},nutrient_restoration={[1]=true}}
d.tomato.nutrient_restoration={[3]=true}
A.cfg.garden.mode=6;A.cfg.garden.scope=2
advance(3);calc(F);assert(F.plan and #F.plan.jobs==18)
field[#field].gone=true;A.start('farm');advance(1);assert(F.reason=='Грядка изменилась')
print('farm: custom masks, preset round trip, 3+3+3 pair, stale plan rejection OK')
