-- Run from project directory. Lua simulation of widget geometry, native handlers and scheduler.
local now,w,h=0,1920,1080
local listeners,jobs,widgets={}, {}, 0
local function run()
 now=now+.2
 for j,fn in pairs(jobs) do fn() end
end
GetTime=function() return now end
TheInput={}
for _,name in ipairs({"AddTouchStartHandler","AddTouchMoveHandler","AddTouchEndHandler"}) do
 TheInput[name]=function(_,fn)
  assert(not listeners[name]);listeners[name]=fn
  return {Remove=function() listeners[name]=nil end}
 end
end
TheSim={GetScreenSize=function() return w,h end}
local function none() end
local api={SetHAnchor=none,SetVAnchor=none,SetRotation=none,SetColour=none,SetClickable=none,SetTint=none,SetTexture=none,
 SetString=function(q,v) q.text=v end,SetSize=function(q,n) q.n=n end,
 AddChild=function(q,child) q.children[#q.children+1]=child;child.parent=q;return child end,
 Show=function(q) q.visible=true end,Hide=function(q) q.visible=false end,
 GetWorldScale=function() return {x=1,y=1} end,
 SetPosition=function(q,x,y) q.x=x;q.y=y end,
 SetScale=function(q,s) q.scale=s end,SetOnClick=function(q,fn) q.click=fn end,
 ScaleToSize=function(q,a,b) q.w=a;q.h=b end,
 Kill=function(q) q.killed=true end}
api.ForceImageSize=api.ScaleToSize
local function create(name,n,v)
 widgets=widgets+1
 return setmetatable({name=name,n=n,text=v,children={},visible=true},{__index=api})
end
for _,k in ipairs({"widget","image","text","imagebutton"}) do
 package.preload["widgets/"..k]=function() return k=="imagebutton" and function() local q=create("B");q.image=create("image");return q end or create end
end
local p={HUD=create("HUD"),DoPeriodicTask=function(_,delay,fn)
 local job={Cancel=function(q) jobs[q]=nil end};jobs[job]=fn;return job
end}
ThePlayer=p;TheWorld={}
local A=dofile("src/core.lua")(p,TheWorld,{ui={profiles={["1"]={["1"]={x=700,y=-200,a={},s=0}}}}})
A.save=none
local taps=0
for i=1,7 do
 A.add{id="t"..i,title="Режим "..i,group="Путь",icon="seeds",desc="Проверка",tick=function() return "готов" end,
  rows=function()
   local rows={}
   for j=1,12 do rows[j]={text="Строка "..j,tap=function() taps=j end,bar=j/12} end
   return rows
  end}
end
dofile("src/ui.lua")(A)
local root=p.HUD.children[1]
local function find(q,x,y)
 if q.visible then
  if q.click and q.x==x and q.y==y then return q end
  for _,c in ipairs(q.children) do local r=find(c,x,y);if r then return r end end
 end
end
local function click(x,y)
 local q=assert(find(root,x,y),"no button at "..x.." "..y)
 q.click();run();A.now=now;A.draw()
end
A.draw()
local menu=root.children[5]
for _,screen in ipairs({{1920,1080},{1280,720},{1024,768},{2436,1125},{1136,640},{720,1600},{640,320}}) do
 w,h=screen[1],screen[2];A.frame();A.draw()
 assert(menu.scale*1120<=w*.866 and menu.scale*620<=h*.881)
end
w,h=1920,1080;A.frame();A.draw()
click(-139,-266);click(45,-266);assert(A.by.t6.enabled)
click(171,-266);assert(A.by.t6.paused)
click(508,-266);click(260,36);assert(taps==6)
A.firstPage();A.draw();click(260,36);assert(taps==1)
click(327,177);click(508-572,-177);click(-132,37);assert(taps==4);click(314,168)
click(456,177);assert(A.cfg.ui.fav.t6)
click(275,-266);assert(A.cfg.ui.pin=="t6")
click(213,269);assert(A.paused)
click(496,269);assert(not A.menuOpen and not menu.visible)
click(0,0);assert(A.menuOpen and menu.visible)
click(374,269)
assert(listeners.AddTouchStartHandler and not menu.visible)
local key=root.children[1]
local function move()
 listeners.AddTouchStartHandler(1,w/2+key.x,h/2+key.y)
 listeners.AddTouchMoveHandler(1,-5000,9000)
 listeners.AddTouchEndHandler(1)
end
click(15,-268);move()
assert(key.x<0 and key.y>0)
assert(math.abs(key.x)+42*key.scale<=w*.434 and math.abs(key.y)+42*key.scale<=h*.441)
click(292,-268);assert(key.x==0 and key.y==0)
click(297,-200);assert(A.cfg.ui.slot==2)
click(467,-200);assert(not next(listeners))
local n=widgets
for i=1,1000 do A.draw() end
assert(widgets==n and not next(jobs))
A.shutdown();assert(root.killed)
print("ui: PASS | 7 screen sizes, 1000 redraws (0 new widgets), touch drag, bounds, undo, profiles, lifecycle")
