-- R65 headless tests using the real persistence function and native editor.
local clock=0;GetTime=function() return clock end;GetStaticTime=GetTime
local checks=0;local function check(x,msg) checks=checks+1;assert(x,msg) end
local function near(a,b) return math.abs(a-b)<.001 end
local function vec(x,y,z) return {x=x or 0,y=y or 0,z=z or 0} end
ANCHOR_MIDDLE=1;ANCHOR_TOP=2;ANCHOR_RIGHT=3;SCALEMODE_PROPORTIONAL=1
CONTROL_PRIMARY=1;CONTROL_ACCEPT=2;CONTROL_CANCEL=3;CONTROL_MENU_BACK=4;MOUSEBUTTON_LEFT=1000
CHATFONT="chat";UIFONT="ui";HEADERFONT="header"
function Class(base,ctor)
 local c={_base=base,_ctor=ctor};c.__index=c
 return setmetatable(c,{__index=base,__call=function(t,...) local o=setmetatable({},t);ctor(o,...);return o end})
end
local queue={}
local function later(fn) queue[#queue+1]=fn end
local function flush() local count=0;while #queue>0 do count=count+1;assert(count<1000);table.remove(queue,1)() end end
local Widget=Class(nil,function(self,name)
 self.name=name;self.children={};self.shown=true;self.enabled=true;self.pos=vec();self.scale=vec(1,1,1)
 self.inst={valid=true};function self.inst:IsValid() return self.valid end
 function self.inst:DoTaskInTime(_,fn) later(fn);return {Cancel=function() end} end
 function self.inst:DoPeriodicTask(_,fn) return {Cancel=function() end,fn=fn} end
end)
function Widget:AddChild(w) w.parent=self;self.children[w]=w;return w end
function Widget:SetPosition(x,y,z) if type(x)=="table" then x,y,z=x.x,x.y,x.z end;self.pos=vec(x,y,z) end
function Widget:GetPosition() return vec(self.pos.x,self.pos.y,self.pos.z) end
function Widget:SetScale(x,y,z) self.scale=vec(x,y or x,z or x) end
function Widget:GetScale() return vec(self.scale.x,self.scale.y,self.scale.z) end
function Widget:GetWorldScale() local s=self.parent and self.parent:GetWorldScale() or vec(1,1,1);return vec(s.x*self.scale.x,s.y*self.scale.y,s.z*self.scale.z) end
function Widget:GetWorldPosition()
 local p=self.parent and self.parent:GetWorldPosition() or vec()
 local s=self.parent and self.parent:GetWorldScale() or vec(1,1,1)
 local x,y=p.x,p.y
 if self.hanchor==ANCHOR_MIDDLE then x=640;s.x=1.4 elseif self.hanchor==ANCHOR_RIGHT then x=1280 end
 if self.vanchor==ANCHOR_MIDDLE then y=360;s.y=.9 elseif self.vanchor==ANCHOR_TOP then y=720 end
 return vec(x+self.pos.x*s.x,y+self.pos.y*s.y,self.pos.z)
end
function Widget:SetHAnchor(v) self.hanchor=v end
function Widget:SetVAnchor(v) self.vanchor=v end
function Widget:SetScaleMode(v) self.scalemode=v end
function Widget:SetClickable(v) self.clickable=v end
function Widget:SetColour(...) end
function Widget:SetTint(...) end
function Widget:MoveToFront() end
function Widget:Hide() self.shown=false end
function Widget:Show() self.shown=true end
function Widget:Enable() self.enabled=true end
function Widget:Disable() self.enabled=false end
function Widget:StopUpdating() end
function Widget:Kill() self.inst.valid=false;for w in pairs(self.children) do w:Kill() end;if self.parent then self.parent.children[self]=nil end end
function Widget:OnControl(c,down)
 for w in pairs(self.children) do if w.shown and w.enabled and w.focus and w:OnControl(c,down) then return true end end
 return false
end
function Widget:GetDeepestFocus() return self.focusWidget end
local Screen=Class(Widget,function(self,n) Widget._ctor(self,n) end)
function Screen:OnBecomeActive() end;function Screen:OnBecomeInactive() end;function Screen:OnUpdate() return true end
function Screen:OnDestroy() self:Kill() end
local Image=Class(Widget,function(self,a,b) Widget._ctor(self,"image") end)
function Image:ScaleToSize(w,h) self.width=w;self.height=h end
local Text=Class(Widget,function(self,f,n,s) Widget._ctor(self,"text");self.size=n;self.str=s or "" end)
function Text:SetString(s) self.str=tostring(s or "") end
function Text:GetString() return self.str end
function Text:SetSize(s) self.size=s end
function Text:ResetRegionSize() self.region=nil end
function Text:SetRegionSize(w,h) self.region={w,h} end
function Text:GetRegionSize() return self.region and self.region[1] or #self.str*self.size*.5,self.size end
function Text:SetHAlign() end
local Button=Class(Widget,function(self) Widget._ctor(self,"button");self.image=self:AddChild(Image());self.normal_scale={1,1,1};self.focus_scale={1,1,1} end)
function Button:ForceImageSize(w,h) self.image:ScaleToSize(w,h) end
function Button:SetNormalScale(x,y,z) self.normal_scale={x,y,z} end
function Button:SetFocusScale(x,y,z) self.focus_scale={x,y,z} end
function Button:SetImageNormalColour() end;function Button:SetImageFocusColour() end
function Button:SetOnClick(fn) self.onclick=fn end
function Button:OnControl(c,down) if not self.enabled or not self.shown then return false end;if c~=CONTROL_ACCEPT and c~=CONTROL_PRIMARY then return false end;if down then self.down=true elseif self.down then self.down=false;if self.onclick then self.onclick() end end;return true end
local modules={["widgets/widget"]=Widget,["widgets/screen"]=Screen,["widgets/text"]=Text,["widgets/image"]=Image,["widgets/imagebutton"]=Button,json={encode=function() return "{}" end}}
require=function(k) return assert(modules[k],k) end
local storage={mw_macro="Lkeep_external()",mw_macro_off="Ldisabled_external()"}
local failKey=nil
TheSim={
 GetScreenSize=function() return 1280,720 end,
 GetPersistentString=function(_,key,cb) later(function() cb(storage[key]~=nil,storage[key]) end) end,
 SetPersistentString=function(_,key,value,_,cb) later(function() if failKey==key then failKey=nil;if cb then cb(false) end;return end;storage[key]=value;if cb then cb(true) end end) end,
}
local handlers={};local cx,cy=0,0
TheInput={GetScreenPosition=function() return vec(cx,cy) end,IsMouseDown=function() return false end}
for _,k in ipairs({"AddTouchStartHandler","AddTouchMoveHandler","AddTouchEndHandler","AddTouchCancelHandler","AddMouseButtonHandler","AddMoveHandler"}) do
 TheInput[k]=function(_,fn) local h={fn=fn};handlers[k]=handlers[k] or {};handlers[k][h]=true;function h:Remove() handlers[k][self]=nil end;return h end
end
local function emit(k,...) for h in pairs(handlers[k] or {}) do h.fn(...) end end
local hud=Screen("HUD");ThePlayer={HUD=hud,IsValid=function() return true end}
TheFrontEnd={screenstack={hud}}
function TheFrontEnd:GetActiveScreen() return self.screenstack[#self.screenstack] end
function TheFrontEnd:PushScreen(s) local old=self:GetActiveScreen();if old then old:OnBecomeInactive() end;self.screenstack[#self.screenstack+1]=s;s:OnBecomeActive();s:OnUpdate(0) end
function TheFrontEnd:PopScreen(s) s=s or self:GetActiveScreen();assert(s==self:GetActiveScreen());s:OnBecomeInactive();table.remove(self.screenstack);s:OnDestroy();local top=self:GetActiveScreen();if top then top:OnBecomeActive() end end
local msgs={};Networking_SystemMessage=function(s) msgs[#msgs+1]=s end
local live={};MQ4_IS_ON=function(k) return live[k]==true end
MQ4_AVAILABLE=function(k) return true end
MQ4_APPLY_NOW=function(k,on) live[k]=on;return true end
MQ4_ACTIVITY=function(k) return live[k] and "Подключено" or nil end
MQ4_HUD_CACHE_READY=true;MQ45_OPACITY_READY=true
MW_BP_POS={};MW_BP_SCALE={};MW_BP_ALPHA={}
MQ45_OPACITY_APPLY=function(k,w,a) w.MW_alpha=a;return true end
MQ46_LAYOUT_SAVE=function(pos,sc,alpha,done) later(function() done(true) end) end
local store=hud:AddChild(Widget("store"));store:SetPosition(90,100);store.bg=store:AddChild(Image());ThePlayer._mq4store=store
local main=hud:AddChild(Widget("main"));main:SetPosition(100,500);main.bg=main:AddChild(Image());ThePlayer._mq4menu=main
local function press(x,y) cx,cy=x,y end
-- Run the real persistent storage implementation extracted from the packed release.
local function read(path) local f=assert(io.open(path,"rb"));local s=f:read("*a");f:close();return s end
local pack=read(arg[3])
local a=assert(pack:find(" -- R65: one authoritative layout",1,true))
local z=assert(pack:find(" local function snapshot()",a,true))
local install=assert(loadstring("return function(p,S)\n"..pack:sub(a,z-1).."\nend"))()
local function encode(t)
 if type(t)=="number" then return string.format("%.17g",t) end
 if type(t)=="string" then return string.format("%q",t) end
 if type(t)=="table" then local keys={};for k in pairs(t) do keys[#keys+1]=k end;table.sort(keys);local q={};for _,k in ipairs(keys) do q[#q+1]="["..encode(k).."]="..encode(t[k]) end;return "{"..table.concat(q,",").."}" end
 error("unsupported")
end
modules.json.encode=encode
local function restoreDisk()
 local x=assert(loadstring("return "..assert(storage.mw_bp_layout_r46)))()
 MW_BP_POS=x.pos;MW_BP_SCALE=x.scale;MW_BP_ALPHA=x.alpha
end
local sstate={};ThePlayer._mq45opacity=sstate;install(ThePlayer,sstate)
local silent=false;local fail=false;local ignored=false
TheSim.SetPersistentString=function(_,key,value,_,cb)
 later(function()
  if key=="mw_bp_layout_r46" and fail then fail=false;if cb then cb(false) end;return end
  if key=="mw_bp_layout_r46" and ignored then return end
  storage[key]=value
  if cb and not (key=="mw_bp_layout_r46" and silent) then cb(true) end
 end)
end
local function tick(b,n) clock=clock+n;if b and b.inst:IsValid() then b:OnUpdate(n) end;flush() end
local function openEditor()
 assert(loadfile(arg[2]))()
 local b=MW_BP_SCREEN;check(b and b.ready and b:Active(),"editor active");return b
end
local function choose(b,k) for i,e in ipairs(b.items) do if e.key==k then b.index=i;b:Preview();b:Refresh();return end end;error("missing "..k) end
local function dragWindow(b,id,dx,dy)
 local q=b.header:GetWorldPosition();press(q.x,q.y)
 check(b:OnTouchStart(id,cx,cy),"header capture")
 b:OnTouchMove(id,cx+dx,cy+dy);b:OnTouchEnd(id,cx+dx,cy+dy)
end
local b=openEditor();local start=b.root:GetWorldPosition()
 dragWindow(b,7,80,-40);local q=b.root:GetWorldPosition()
 check(near(q.x,start.x+80) and near(q.y,start.y-40),"pixel movement exact")
 check(b.root.shown and b.drag==nil,"window stays visible")
 b:OnControl(CONTROL_CANCEL,false);check(b:Active(),"back cannot close editor")
 tick(b,.8);check(not b.saving and MW_BP_POS._mq65_editor_window,"window autosaved")
 local win=MW_BP_POS._mq65_editor_window
 b:CloseEditor();check(not MW_BP_SCREEN,"close after confirmed save")
 for k,h in pairs(handlers) do check(next(h)==nil,"handlers removed "..k) end
 restoreDisk();b=openEditor();check(near(b.root:GetPosition().x,win.x) and near(b.root:GetPosition().y,win.y),"window persists after disk reload")
 choose(b,"_mq4store");b:ToggleMode();check(b.mode=="item","item mode")
 local x,y=100,100
 check(b:OnTouchStart(9,x,y),"item tap captured")
 b:OnTouchMove(9,150,180)
 b:OnTouchStart(10,300,300);b:OnTouchMove(10,400,400)
 check(near(store:GetWorldPosition().x,150),"other finger cannot move target")
 b:OnMouseButton(MOUSEBUTTON_LEFT,false,150,180);check(b.drag~=nil,"emulated release not native end")
 b:OnTouchEnd(9,150,180)
 check(b.root.shown and b.dirty._mq4store,"item draft survives release")
 b:Adjust("size",.2);b:Adjust("alpha",-.5)
 b:CloseEditor();check(b:Active() and b.saving,"close waits for actual write")
 flush();check(not MW_BP_SCREEN,"close after confirmed write")
 check(MW_BP_POS._mq4store and near(MW_BP_POS._mq4store.x,150) and near(MW_BP_POS._mq4store.y,180),"saved target coordinates")
 check(near(MW_BP_SCALE._mq4store,1.2) and near(MW_BP_ALPHA._mq4store,.5),"saved size and alpha")
 restoreDisk();b=openEditor();choose(b,"_mq4store");check(near(MW_BP_POS._mq4store.x,150),"readback persisted target")
 -- The real readback protocol works even when the game never invokes a write callback.
 silent=true;b:ToggleMode();b:Nudge(20,0);b:CloseEditor()
 check(b:Active() and b.saving,"missing callback does not falsely close before readback")
 flush();if b.inst:IsValid() then tick(b,.6) end
 check(not MW_BP_SCREEN,"readback independently confirms save");silent=false
 restoreDisk();b=openEditor();choose(b,"_mq4store");b:ToggleMode();local saved=MW_BP_POS._mq4store.x
 b:Nudge(20,0);fail=true;b:CloseEditor();flush()
 check(b:Active() and b.failed and b.dirty._mq4store and not b.saving,"failed save keeps editor and draft")
 check(near(MW_BP_POS._mq4store.x,saved),"failed write does not replace confirmed cache")
 b:CloseEditor();flush();check(not MW_BP_SCREEN,"retry saves and closes")
 restoreDisk();check(near(MW_BP_POS._mq4store.x,saved+20),"retry persisted exact position")
 b=openEditor();choose(b,"_mq4store");b:ToggleMode();b:Nudge(20,0);ignored=true;b:CloseEditor();flush()
 tick(b,13);check(b:Active() and b.failed and b.dirty._mq4store and not b.saving and not MQ4_HUD_SAVING,"timeout preserves draft and unlocks")
 ignored=false;b:CloseEditor();flush();check(not MW_BP_SCREEN,"retry after timeout works")
 b=openEditor();choose(b,"_mq4store");b:ToggleMode();b:Nudge(20,0);local pending=b.dirty._mq4store.x
 TheFrontEnd:PopScreen(b);check(MQ65_DRAFT and not MW_BP_SCREEN,"forced removal keeps draft")
 b=openEditor();check(b.dirty._mq4store and near(b.dirty._mq4store.x,pending),"forced-close draft recovered")
 b:CloseEditor();flush();check(not MW_BP_SCREEN and not MQ65_DRAFT,"draft recovered and persisted")
 restoreDisk();check(near(MW_BP_POS._mq4store.x,pending),"disk contains recovered draft")
 -- Native main menu regression checks.
 local factory=assert(loadfile(arg[1]))()
 local editCalled=0;MQ202_EDIT=function() check(TheFrontEnd:GetActiveScreen()==hud,"editor opens from gameplay");editCalled=editCalled+1 end
 check(factory(ThePlayer,function() end),"main menu opens")
 local m=MW_CSS_INSTANCE;flush();check(m.ready,"macro read completed")
 m.group=3;m.page=1;m:Refresh();check(m.rows[1].key=="store","category row")
 local stable=m.rows[1].root;m:Refresh();check(m.rows[1].root==stable,"stable menu rows")
 m:Change("store","toggle");flush();check(live.store and not m.busy,"enable saved")
 m:Change("store","toggle");flush();check(not live.store and not m.busy,"disable saved")
 m:OpenHUD();check(editCalled==1 and not MW_CSS_INSTANCE,"native menu HUD route")
 print("PASS "..checks.." R65 assertions: real save protocol, persistent window and HUD, timeout, retry, forced-close recovery, main menu")
