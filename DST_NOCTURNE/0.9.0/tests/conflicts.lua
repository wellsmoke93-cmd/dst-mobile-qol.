local now=0
function GetTime() return now end
local pc={}
local p={HUD={controls={virtualstick={}}},components={playercontroller=pc},replica={}}
ThePlayer=p TheWorld={}
local A=dofile("src/core.lua")(p,TheWorld)
local count,check=0
local e={prefab="log",IsValid=function() return true end}
A.add{id="gather",title="Сбор",rows=function()return {}end,tick=function()
 count=count+1 check=A.guard(e) A.claim(1) return "работает" end}
A.add{id="kitchen",title="Кухня",priority=75,rows=function()return {}end,tick=function()return "ожидает","Нет казана"end}
A.start("gather") A.start("kitchen") A.step()
assert(count==0 and A.by.gather.reason:find("Кухня"))
A.pause("kitchen") A.step() assert(count==1 and check())
A.pauseAll() assert(not check()) A.pauseAll() assert(not check())
now=1 A.step() assert(check()) A.cfg.pins.log=true assert(not check()) A.cfg.pins.log=nil
pc.directwalking=true assert(not check()) now=2 A.step() assert(count==2)
pc.directwalking=false now=3 A.step() assert(count==3)
A.stop("gather") A.start("gather") assert(not check())
local old=TheWorld TheWorld={} A.step() assert(A.closed and not check())
print("Exclusive kitchen, pause generation, manual movement, pins, stale callback OK")
