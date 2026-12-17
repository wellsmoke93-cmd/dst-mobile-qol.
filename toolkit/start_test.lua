-- Invoke from repository root with texlua toolkit/start_test.lua
loadstring=loadstring or load
local path="toolkit/start.lua"
local queue,requests={},0
local function reset()
 MQ4_IS_ON=nil;MQ4_AVAILABLE=nil;MQ4_APPLY_NOW=nil;MQ196_PENDING=nil;MQ4_OPEN_MENU=nil
 MQ4_BOOT_TOKEN=nil;MQ192_BRIDGE=nil
 ThePlayer={HUD={inst={DoPeriodicTask=function()return {Cancel=function()end} end}},IsValid=function()return true end,DoTaskInTime=function(_,t,f)queue[t]=f end}
 TheFrontEnd={GetActiveScreen=function()return ThePlayer.HUD end}
 TheSim={QueryServer=function(_,url,cb) assert(url:find("17f1cc72"));requests=requests+1;queue.download=cb end}
 queue={};requests=0
end
for _,k in ipairs({"widget","image","imagebutton","text","screen"}) do package.loaded["widgets/"..k]={} end
function ready()
 local f=function()end
 MQ4_IS_ON=f;MQ4_AVAILABLE=f;MQ4_APPLY_NOW=f;MQ196_PENDING=f;MQ4_OPEN_MENU=f;MQ4_BOOT_TOKEN=nil
end
reset();dofile(path);dofile(path);assert(requests==1);queue.download("MQ4_BOOT_TOKEN={}",true,200);assert(queue[.5]);ready();queue[.5]();assert(ThePlayer._stk_compass and not ThePlayer._stk_start)
reset();MQ4_BOOT_TOKEN={};dofile(path);ready();queue[.5]();assert(requests==0 and ThePlayer._stk_compass)
reset();ThePlayer._mq4={anim={}};dofile(path);assert(requests==0 and not ThePlayer._stk_start)
reset();dofile(path);ready();queue.download("error('must not run')",true,200);assert(ThePlayer._stk_compass)
reset();dofile(path);queue[35]();queue.download("ready()",true,200);assert(not ThePlayer._stk_start and not MQ4_IS_ON)
reset();dofile(path);queue.download(nil,false,404);assert(not ThePlayer._stk_start)
reset();dofile(path);ThePlayer.HUD={};queue.download("ready()",true,200);assert(not MQ4_IS_ON)
print("PASS: cold start, deduplication, wait, legacy guard, race, timeout, failure, HUD change")
