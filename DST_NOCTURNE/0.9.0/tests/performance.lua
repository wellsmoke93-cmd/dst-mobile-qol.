local now,scans=0,0
function GetTime() return now end
local p={HUD={},components={},Transform={GetWorldPosition=function() return 0,0,0 end}}
ThePlayer=p TheWorld={}
TheSim={FindEntities=function()scans=scans+1 return {} end}
local A=dofile("src/core.lua")(p,TheWorld)
for i=1,16 do
 local k="p"..i
 A.add{id=k,rows=function()return {}end,passive=true,interval=.25,tick=function() A.find(12) return "готов" end}
 A.start(k)
end
collectgarbage("collect")
local mem=collectgarbage("count")
local t=os.clock()
for i=1,10000 do now=i*.25 A.step() end
local elapsed=os.clock()-t
collectgarbage("collect")
local delta=collectgarbage("count")-mem
assert(scans==10000)
A.pauseAll()
for i=1,100 do now=now+.25 A.step() end
assert(scans==10000)
print(string.format("Core synthetic | 160000 requests -> %d scans | %.3f CPU s | %.1f KiB after GC | paused scans 0",scans,elapsed,delta))
