-- Headless DST-like widget/input test for the published R64 screens. Run with Lua 5.1.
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
local function openEditor() assert(loadfile(arg[2]))();local b=MW_BP_SCREEN;check(b and b.ready,"editor ready");return b end
local b=openEditor()
check(b.windowMap~=nil,"geometry calculated after attachment")
local header=b.dragHandle:GetWorldPosition();local start=b.root:GetWorldPosition()
press(header.x,header.y);check(b:OnMouseButton(MOUSEBUTTON_LEFT,true,cx,cy),"mouse down captures header")
emit("AddMouseButtonHandler",MOUSEBUTTON_LEFT,true,cx,cy)
clock=clock+.1;press(cx+80,cy-40);emit("AddMoveHandler",cx,cy)
local q=b.root:GetWorldPosition();check(near(q.x,start.x+80) and near(q.y,start.y-40),"pixel movement matches measured transform")
b:OnMouseButton(MOUSEBUTTON_LEFT,false,cx,cy);emit("AddMouseButtonHandler",MOUSEBUTTON_LEFT,false,cx,cy);check(b.dragState==nil,"release clears drag")
header=b.dragHandle:GetWorldPosition();start=b.root:GetWorldPosition();press(header.x,header.y)
check(b:OnTouchStart(7,cx,cy),"native down captures")
emit("AddTouchStartHandler",7,cx,cy)
b:OnMouseButton(MOUSEBUTTON_LEFT,true,cx,cy)
check(b:OnTouchStart(8,cx+20,cy+20),"second touch consumed")
b:OnTouchMove(8,cx+120,cy+120);check(near(b.root:GetWorldPosition().x,start.x),"second touch cannot move")
clock=clock+.1;press(cx-50,cy+30);b:OnTouchMove(7,cx,cy)
b:OnMouseButton(MOUSEBUTTON_LEFT,false,cx,cy);check(b.dragState and b.dragState.id==7,"mouse up not native release")
b:OnTouchEnd(7,cx,cy);check(b.dragState==nil,"native release clears drag")
q=b.root:GetWorldPosition();check(near(q.x,start.x-50) and near(q.y,start.y+30),"native move exact")
b:Rescan();for i,row in ipairs(b.targets) do if row.label=="_mq4store" then b.index=i end end;b:Update()
local original=store:GetPosition();b.moveBtn.onclick();check(b.fingerMode and b.root.shown,"item mode keeps editor visible")
press(100,100);b:OnTouchStart(9,cx,cy);press(140,160);b:OnTouchMove(9,cx,cy);b:OnTouchEnd(9,cx,cy)
check(b.dirty._mq4store~=nil,"item placement recorded")
b:SetSizeMult(1.2);b:SetAlphaMult(.5);b:SavePos();check(b.saving,"save in flight")
flush();check(not b.saving and MW_BP_POS._mq4store and near(MW_BP_SCALE._mq4store,1.2) and near(MW_BP_ALPHA._mq4store,.5),"layout persisted")
check(not MQ64_MACRO_LOCK,"macro mirror unlocks")
TheFrontEnd:PopScreen(b);check(not MW_BP_SCREEN,"editor destroyed")
for k,hs in pairs(handlers) do check(next(hs)==nil,"handler removed: "..k) end
b=openEditor();check(b.root.shown,"reopen works");TheFrontEnd:PopScreen(b)
MQ64_TEST=true;local helper=assert(loadfile(arg[1]))();MQ64_TEST=nil
local canonical=helper.command("store");check(helper.keyline(canonical)=="store","macro grammar")
local altered=helper.edit("Lkeep()\n"..canonical.."\n"..canonical,"store",true)
check(altered=="Lkeep()\n"..canonical,"deduplicated own lines")
check(helper.edit(altered,"store",false)=="Lkeep()","remove preserves external")
check(helper.state(canonical,canonical).store=="on","enabled precedence")
local factory=assert(loadfile(arg[1]))()
local legacyCalled=0;local editCalled=0;MQ202_EDIT=function() check(TheFrontEnd:GetActiveScreen()==hud,"editor opens from gameplay");editCalled=editCalled+1 end
check(factory(ThePlayer,function() legacyCalled=legacyCalled+1 end),"menu opens")
local m=MW_CSS_INSTANCE;flush();check(m.ready,"macro read completed")
m.group=3;m.page=1;m:Refresh();check(m.rows[1].key=="store","category row")
local stable=m.rows[1].root;m:Refresh();check(m.rows[1].root==stable,"refresh retains widgets")
m.rows[1].toggle.onclick();check(m.busy and MQ64_MACRO_LOCK,"transaction lock")
m.rows[1].toggle.onclick();flush();check(not m.busy and not MQ64_MACRO_LOCK and live.store,"enable transaction complete")
check(storage.mw_macro:find("Lkeep_external()",1,true) and storage.mw_macro:find(canonical,1,true),"external macro preserved")
m:Change("store","toggle");flush();check(not live.store and not storage.mw_macro:find(canonical,1,true) and storage.mw_macro_off:find(canonical,1,true),"disable persists")
m:Change("store","remove");check(not m.busy,"remove needs confirmation")
m:Change("store","remove");flush();check(not storage.mw_macro_off:find(canonical,1,true),"remove persists")
failKey="mq64_macro_backup";m:Change("store","toggle");flush();check(not m.busy and not MQ64_MACRO_LOCK and live.store,"failed save unlocks without false rollback")
m:OpenHUD();check(editCalled==1 and not MW_CSS_INSTANCE,"direct editor navigation")
check(factory(ThePlayer,function() legacyCalled=legacyCalled+1 end),"menu reopens");flush();m=MW_CSS_INSTANCE;m:Close();check(not MW_CSS_INSTANCE,"menu closes")
print("PASS "..checks.." headless UI assertions (real release modules)")
