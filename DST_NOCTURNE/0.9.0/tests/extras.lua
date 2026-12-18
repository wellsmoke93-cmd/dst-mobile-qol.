local now=100
function GetTime() return now end
local angle,invoked,snow=0,0,1
local p={HUD={},components={playercontroller={},builder={freebuildmode=false}},replica={inventory={GetItems=function() return {} end}}}
ThePlayer=p
TheWorld={ismastersim=true,state={season="summer",snowlevel=1},Map={SetOverlayLerp=function(_,v)snow=v end}}
TheCamera={GetHeadingTarget=function()return angle end,SetHeadingTarget=function(_,a)angle=a end}
local machine={prefab="phonograph",components={machine={IsOn=function()return true end}},GetRecordSong=function()return "test" end,SoundEmitter={PlayingSound=function()return false end,PlaySound=function()invoked=invoked+1 end}}
TheSim={FindEntities=function() return {machine} end}
p.Transform={GetWorldPosition=function()return 0,0,0 end}
local A=dofile("src/core.lua")(p,TheWorld)
for _,n in ipairs({"plans","world","extras"})do dofile("src/"..n..".lua")(A)end
local function tap(k,i) local m=A.by[k] assert(m.rows(m)[i].tap)() end
tap("tints",1) assert(snow==0)
tap("camera",2) assert(angle==22.5)
tap("goals",1) assert(A.cfg.plans.goals.twigs==10)
tap("timers",1) A.step() A.pauseAll() now=200 A.step() A.pauseAll() A.step() assert(A.by.timers.enabled)
A.start("music") A.step() assert(invoked==1)
now=203 tap("sandbox",6) A.start("sandbox") A.step() assert(p.components.builder.freebuildmode)
tap("ledger",1) assert(#A.by.ledger.rows()==2)
A.shutdown() assert(snow==1 and angle==0)
print("Camera, snow, seasonal kit, reminder, music, host sandbox, ledger OK")
