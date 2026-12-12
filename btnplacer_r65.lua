-- R65: standalone HUD editor. No chat stack surgery, no macro injection, no full-screen drag layer.
local Screen=require("widgets/screen")
local Widget=require("widgets/widget")
local Text=require("widgets/text")
local Image=require("widgets/image")
local Button=require("widgets/imagebutton")
local WINDOW="_mq65_editor_window"
local names={
 {"_mq4menu","Меню QoL"},{"_mq4store","Умный склад"},{"_mq4kitchen","Умная кухня"},{"_mq4kitchenpanel","Кухня: меню"},{"_mq4recipeguide","Книга рецептов"},
 {"_mq4farmfarm","Автоогород"},{"_mq4farmtill","Вспашка"},{"_mq4farmcrop","План посадки"},{"_mq4farmsmartpot","Подбор блюд"},{"_mq4farmbook","Рецепты Варли"},
 {"_mq4auto_speed","Скорость"},{"_mq4auto_fishing","Рыбалка"},{"_mq4auto_heal","Лечение"},{"_mq4localgather","Автосбор"},{"_mq4localday","Сутки"},{"_mq4locallocalburn","Таймер света"},
 {"_mq4beef2","Бифало"},{"_mq4mountstats","Бифало верхом"},{"_mq4ride","Езда"},{"_mq4cook2","Казан"},{"_mq4fire","Горение"},{"_mq4buff","Эффекты"},{"_bHUD","Босс HP"},
 {"_qb","Быстрая смена"},{"_ar","Автобег"},{"_rot[1]","Камера влево"},{"_rot[2]","Камера вправо"},{"_mw[1]","Перенос в сундук"},{"_mw[2]","Перенос в казан"},{"_mb","Здоровье скакуна"},{"_aq","Очередь удобрения"},{"_tbm","Карта телезонта"},{"_al[1]","Выравнивание слева"},{"_al[2]","Выравнивание справа"},{"_al[3]","Подпись выравнивания"},
 {"C.MW_cb","Консоль"},{"C.ab","Книга / способность"},{"C.ab1","Ванда: лечение"},{"C.ab2","Ванда: перемещение"},{"C.bl","Телепортация"},{"C.bm","Метка телепортации"},{"C.hpb","Полосы здоровья"},{"C.right_root.tt","Температура"},{"C.mm","Мини-карта"}
}
local function get(k) return rawget(_G,k) end
local function now() return GetStaticTime and GetStaticTime() or GetTime() end
local function finite(v) return type(v)=="number" and v==v and math.abs(v)<1000000 end
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
local function valid(w) return type(w)=="table" and w.inst and w.inst.IsValid and w.inst:IsValid() end
local function point(w,world)
 if not valid(w) then return nil end
 local ok,q=pcall(world and w.GetWorldPosition or w.GetPosition,w)
 if ok and q and finite(q.x) and finite(q.y) then return q end
end
local function resolve(p,k)
 local c=p.HUD and p.HUD.controls
 if k=="C.right_root.tt" then return c and c.right_root and c.right_root.tt end
 if k:sub(1,2)=="C." then return c and c[k:sub(3)] end
 local a,b=k:match("^(_[%w_]+)%[(%d+)%]$")
 if a then return type(p[a])=="table" and p[a][tonumber(b)] or nil end
 return p[k]
end
local function copy(t)
 local o={};for k,v in pairs(t or {}) do if type(v)=="table" then o[k]={x=v.x,y=v.y} else o[k]=v end end;return o
end
local function base(w)
 if finite(w.MW_bs) and w.MW_bs>0 then return w.MW_bs end
 local s=w:GetScale();local b=type(w.normal_scale)=="table" and w.normal_scale[1] or s and s.x
 w.MW_bs=finite(b) and b>0 and b or 1;return w.MW_bs
end
local function setsize(w,m)
 m=clamp(m,.35,math.max(.35,math.min(2.5,tonumber(w.MW_maxMult) or 2.5)))
 local v=base(w)*m
 if type(w.normal_scale)=="table" then
  local fr=type(w.focus_scale)=="table" and w.normal_scale[1]~=0 and w.focus_scale[1]/w.normal_scale[1] or 1
  w.normal_scale={v,v,v};if type(w.focus_scale)=="table" then w.focus_scale={v*fr,v*fr,v*fr} end
 end
 w:SetScale(v,v,v);w.MW_mult=m;return m
end
local function setalpha(k,w,a)
 local f=get("MQ45_OPACITY_APPLY");a=clamp(a,.15,1)
 if f then f(k,w,a) elseif w.SetFadeAlpha then w:SetFadeAlpha(a) end
 w.MW_alpha=a
end
local function geometry(w)
 local p,q=point(w),point(w,true);if not p or not q then return nil end
 local ok,a=pcall(function() w:SetPosition(p.x+16,p.y+16,p.z or 0);return w:GetWorldPosition() end)
 local restored=pcall(w.SetPosition,w,p.x,p.y,p.z or 0)
 if not ok or not restored or not a then return nil end
 local x,y=(a.x-q.x)/16,(a.y-q.y)/16
 if not finite(x) or not finite(y) or math.abs(x)<.001 or math.abs(y)<.001 then return nil end
 return {dx=x,dy=y,cx=q.x-p.x*x,cy=q.y-p.y*y}
end
local function bounds(m,x,y,hx,hy,W,H)
 hx=clamp(hx,0,W/2);hy=clamp(hy,0,H/2)
 return (clamp(m.cx+x*m.dx,hx,W-hx)-m.cx)/m.dx,(clamp(m.cy+y*m.dy,hy,H-hy)-m.cy)/m.dy
end
local function coords(x,y)
 if finite(x) and finite(y) then return x,y end
 if type(x)=="table" or type(x)=="userdata" then local ok,a,b=pcall(function() return x.x,x.y end);if ok and finite(a) and finite(b) then return a,b end end
end
local function cursor()
 local ok,p=pcall(TheInput.GetScreenPosition,TheInput);if ok then return coords(p) end
end
local function text(root,x,y,w,h,n,s)
 local t=root:AddChild(Text(CHATFONT or UIFONT,n,""));t:SetPosition(x,y);t:SetClickable(false);t:SetColour(.95,.94,.88,1)
 t.write=function(v)
  v=tostring(v or "");if t.last==v then return end;t.last=v
  local f=get("MQ57_FIT");if f and f(t,v,w,h,n,15,true) then return end
  if t.ResetRegionSize then t:ResetRegionSize() end;t:SetSize(n);t:SetString(v)
  local a=t:GetRegionSize();if type(a)=="number" and a>w then t:SetSize(math.max(14,math.floor(n*w/a))) end;t:SetRegionSize(w,h)
 end
 t.write(s);return t
end
local function button(root,x,y,w,h,s,fn)
 local b=root:AddChild(Button("images/global.xml","square.tex","square.tex","square.tex"))
 b:SetPosition(x,y);b.scale_on_focus=false;b.move_on_click=false
 if b.ForceImageSize then b:ForceImageSize(w,h) else b.image:ScaleToSize(w,h) end
 if b.SetNormalScale then b:SetNormalScale(1,1,1) end;if b.SetFocusScale then b:SetFocusScale(1,1,1) end
 b.image:SetTint(.22,.29,.28,1)
 local t=text(b,0,0,w-8,h-4,23,s);b.write=t.write;b.action=fn
 b:SetOnClick(fn);return b
end
local function bg(root,w,h)
 local b=root:AddChild(Image("images/global.xml","square.tex"));b:ScaleToSize(w,h);b:SetClickable(false);return b
end
local function notify(s)
 local f=get("MQ193_LOG");if f then pcall(f,"HUD",s) end
 if Networking_SystemMessage then Networking_SystemMessage(s) end
end
local Editor=Class(Screen,function(self,p)
 Screen._ctor(self,"QoLHUD65")
 self.owner=p;self.dirty={};self.items={};self.index=1;self.handlers65={};self.lastEdit=now();self.mode="window";self.ready=get("MQ4_HUD_CACHE_READY")==true
 self.root=self:AddChild(Widget("QoLHUDPanel"))
 local r=self.root;r:SetHAnchor(ANCHOR_MIDDLE);r:SetVAnchor(ANCHOR_MIDDLE);r:SetScaleMode(SCALEMODE_PROPORTIONAL)
 self.panel=bg(r,500,326)
 local pos=(get("MW_BP_POS") or {})[WINDOW];local a=(get("MW_BP_ALPHA") or {})[WINDOW]
 self.windowAlpha=clamp(tonumber(a) or .15,.15,.65);self.panel:SetTint(.06,.08,.08,self.windowAlpha)
 self.windowSize=clamp(tonumber((get("MW_BP_SCALE") or {})[WINDOW]) or 1,.75,1.25)
 r:SetPosition(pos and pos.x or 0,pos and pos.y or 0)
 local function b(x,y,w,h,s,fn)
  return button(r,x,y,w,h,s,function()
   if not self:Active() or self.drag then return end
   local last=self.release;local x,y=cursor()
   if last and last.moved and not self.newPress and now()-last.at<.18 and x and math.abs(x-last.x)+math.abs(y-last.y)<40 then return end
   local ok,e=pcall(fn);if not ok then self:Message("Ошибка: "..tostring(e));notify(tostring(e)) end
  end)
 end
 self.header=b(-70,134,340,46,"Переместить окно",function() end)
 self.dock=b(175,134,138,46,"В центр",function() self:Center() end)
 self.prev=b(-216,82,60,44,"‹",function() self:Select(-1) end)
 self.title=text(r,0,82,350,42,23,"Загрузка...")
 self.next=b(216,82,60,44,"›",function() self:Select(1) end)
 self.modeBtn=b(-160,32,158,46,"Двигать HUD",function() self:ToggleMode() end)
 self.reset=b(0,32,150,46,"Стандарт",function() self:Default() end)
 self.rescan=b(160,32,150,46,"Обновить",function() self:Scan() end)
 self.sizeDown=b(-210,-18,60,40,"−",function() self:Adjust("size",-.05) end)
 self.sizeText=text(r,-125,-18,110,38,21,"Размер")
 self.sizeUp=b(-40,-18,60,40,"+",function() self:Adjust("size",.05) end)
 self.alphaDown=b(40,-18,60,40,"−",function() self:Adjust("alpha",-.05) end)
 self.alphaText=text(r,125,-18,110,38,21,"Фон")
 self.alphaUp=b(210,-18,60,40,"+",function() self:Adjust("alpha",.05) end)
 b(-210,-63,60,42,"←",function() self:Nudge(-20,0) end)
 b(-140,-63,60,42,"→",function() self:Nudge(20,0) end)
 b(-70,-63,60,42,"↑",function() self:Nudge(0,20) end)
 b(0,-63,60,42,"↓",function() self:Nudge(0,-20) end)
 b(135,-63,190,42,"Вернуть",function() self:ResetCurrent() end)
 self.hint=text(r,0,-103,480,38,20,"")
 self.save=b(-120,-139,224,42,"Сохранить",function() self:SavePos(true) end)
 self.close=b(120,-139,224,42,"Закрыть",function() self:CloseEditor() end)
 self.mark=self:AddChild(Image("images/global.xml","square.tex"));self.mark:SetHAnchor(ANCHOR_MIDDLE);self.mark:SetVAnchor(ANCHOR_MIDDLE);self.mark:SetScaleMode(SCALEMODE_PROPORTIONAL);self.mark:ScaleToSize(12,12);self.mark:SetTint(.95,.65,.15,.95);self.mark:SetClickable(false);self.mark:Hide()
 r:MoveToFront()
 self:Scan()
 self:Bind()
end)
function Editor:Alive() return valid(self) and not self.dead and ThePlayer==self.owner and self.owner:IsValid() end
function Editor:Active() return self:Alive() and TheFrontEnd:GetActiveScreen()==self end
function Editor:Message(s) if self.hint then self.hint.write(s) end end
function Editor:Current() local e=self.items[self.index];if e and valid(e.widget) and resolve(self.owner,e.key)==e.widget then return e end end
function Editor:Scan()
 if self.saving then return end
 local key=self.requested or (self.items[self.index] and self.items[self.index].key) or get("MQ202_EDIT_TARGET")
 self.requested=nil;rawset(_G,"MQ202_EDIT_TARGET",nil)
 self:RestorePreview();self.items={};local seen={}
 for _,v in ipairs(names) do local w=resolve(self.owner,v[1])
  if valid(w) and w.parent and not seen[w] and point(w) then
   seen[w]=true;local q=point(w);if not w.MW_defaultpos then w.MW_defaultpos={x=q.x,y=q.y} end;base(w)
   self.items[#self.items+1]={key=v[1],name=v[2],widget=w}
   local d=self.dirty[v[1]];if d then d.w=w;self:Apply(v[1],w,d) end
  end
 end
 self.index=1;for i,e in ipairs(self.items) do if e.key==key then self.index=i;break end end
 self:Preview();self:Refresh()
end
function Editor:RestorePreview()
 local q=self.preview;self.preview=nil
 if q and valid(q.w) and q.hidden then pcall(q.w.Hide,q.w) end
end
function Editor:Preview()
 self:RestorePreview()
 local e=self:Current();rawset(_G,"MQ52_EDIT_TARGET",e and e.key or nil)
 if e then local w=e.widget;self.preview={w=w,hidden=w.shown==false};if w.shown==false then w:Show() end end
end
function Editor:Select(n)
 if self.saving or #self.items==0 then return end
 self.index=(self.index-1+n)%#self.items+1;self:Preview();self:Refresh()
end
function Editor:Refresh()
 local e=self:Current()
 self.title.write(e and (self.index.."/"..#self.items.."  "..e.name) or "Нет элементов HUD")
 self.modeBtn.write(self.mode=="item" and "Режим: HUD" or "Режим: окно")
 if self.mode=="item" and e then
  local d=self.dirty[e.key];local m=d and d.m or e.widget.MW_mult or (get("MW_BP_SCALE") or {})[e.key] or 1
  local a=d and d.a or e.widget.MW_alpha or (get("MW_BP_ALPHA") or {})[e.key] or 1
  self.sizeText.write("Размер "..math.floor(m*100+.5).."%");self.alphaText.write("HUD "..math.floor(a*100+.5).."%")
 else self.sizeText.write("Окно "..math.floor(self.windowSize*100+.5).."%");self.alphaText.write("Фон "..math.floor(self.windowAlpha*100+.5).."%") end
 self.save.write(self.saving and "Сохранение..." or "Сохранить")
end
function Editor:Fit()
 local W,H=TheSim:GetScreenSize();if not finite(W) or not finite(H) or W<=0 or H<=0 then return end
 local r=self.root;local p=point(r);if not p then return end
 r:SetScale(1,1,1);local sc=r:GetWorldScale()
 if not sc or math.abs(sc.x)<.001 or math.abs(sc.y)<.001 then return end
 local f=math.min(.9*self.windowSize,W*.94/(500*math.abs(sc.x)),H*.94/(326*math.abs(sc.y)))
 r:SetScale(f,f,f);local m=geometry(r);local q=r:GetWorldScale()
 if not m or not q then return end
 self.map=m;self.hx=250*math.abs(q.x);self.hy=163*math.abs(q.y);self.W,self.H=W,H
 local x,y=bounds(m,p.x,p.y,self.hx,self.hy,W,H);r:SetPosition(x,y,0);r:Show();r:MoveToFront()
end
function Editor:WindowChanged()
 local q=point(self.root);if not q then return end
 self.dirty[WINDOW]={x=q.x,y=q.y,m=self.windowSize,a=self.windowAlpha};self:Changed()
end
function Editor:MoveWindow(x,y)
 if self.saving or not self.map or not finite(x) or not finite(y) then return end
 x,y=bounds(self.map,x,y,self.hx,self.hy,self.W,self.H);self.root:SetPosition(x,y,0);self:WindowChanged()
end
function Editor:Center()
 if self.saving then return end
 if not self.map then self:Fit() end
 if self.map then self:MoveWindow((self.W/2-self.map.cx)/self.map.dx,(self.H/2-self.map.cy)/self.map.dy) end
end
function Editor:Changed()
 self.lastEdit=now();self.failed=nil
 self:Message("Изменения • автосохранение")
end
function Editor:Record(e,x,y)
 local w=e.widget;local old=self.dirty[e.key]
 local q=point(w);if not q then return end
 self.dirty[e.key]={x=x or q.x,y=y or q.y,m=old and old.m or w.MW_mult or (get("MW_BP_SCALE") or {})[e.key] or 1,a=old and old.a or w.MW_alpha or (get("MW_BP_ALPHA") or {})[e.key] or 1,w=w}
 self:Changed()
end
function Editor:Apply(k,w,d)
 if not valid(w) then return end
 local q=point(w)
 if finite(d.x) and finite(d.y) and (not q or math.abs(q.x-d.x)+math.abs(q.y-d.y)>.01) then w:SetPosition(d.x,d.y,0) end
 if finite(d.m) and (not finite(w.MW_mult) or math.abs(w.MW_mult-d.m)>.001) then setsize(w,d.m) end
 if finite(d.a) and (not finite(w.MW_alpha) or math.abs(w.MW_alpha-d.a)>.001) then setalpha(k,w,d.a) end
end
function Editor:MoveItem(e,map,x,y)
 if not e or not map or not valid(e.widget) or resolve(self.owner,e.key)~=e.widget then return false end
 local W,H=TheSim:GetScreenSize();if not finite(W) or not finite(H) or W<40 or H<40 then return false end
 x,y=clamp(x,20,W-20),clamp(y,20,H-20)
 local px,py=(x-map.cx)/map.dx,(y-map.cy)/map.dy
 if not finite(px) or not finite(py) then return false end
 e.widget:SetPosition(px,py,0);self:Record(e,px,py);return true
end
function Editor:Nudge(dx,dy)
 if self.saving then return end
 if self.mode=="window" then local q=point(self.root);if q and self.map then self:MoveWindow(q.x+dx/self.map.dx,q.y+dy/self.map.dy) end
 else local e=self:Current();local q=e and point(e.widget,true);local m=e and geometry(e.widget);if q and m then self:MoveItem(e,m,q.x+dx,q.y+dy) end end
end
function Editor:Adjust(kind,delta)
 if self.saving then return end
 if self.mode=="window" then
  if kind=="size" then self.windowSize=clamp(self.windowSize+delta,.75,1.25);self:Fit()
  else self.windowAlpha=clamp(self.windowAlpha+delta,.15,.65);self.panel:SetTint(.06,.08,.08,self.windowAlpha) end
  self:WindowChanged()
 else
  local e=self:Current();if not e then return end
  self:Record(e);local d=self.dirty[e.key]
  if kind=="size" then d.m=setsize(e.widget,clamp(d.m+delta,.35,2.5))
  else d.a=clamp(d.a+delta,.15,1);setalpha(e.key,e.widget,d.a) end
 end
 self:Refresh()
end
function Editor:Default()
 if self.saving then return end
 if self.mode=="window" then self.windowAlpha=.15;self.windowSize=1;self.panel:SetTint(.06,.08,.08,.15);self:Fit();self:Center()
 else local e=self:Current();if not e then return end
  local q=e.widget.MW_defaultpos;if not q then return end
  self.dirty[e.key]={x=q.x,y=q.y,m=1,a=1,w=e.widget,defaults=true};self:Apply(e.key,e.widget,self.dirty[e.key]);self:Changed()
 end
 self:Refresh()
end
function Editor:ResetCurrent()
 if self.saving then return end
 local k=self.mode=="window" and WINDOW or (self:Current() and self:Current().key)
 if not k then return end
 self.dirty[k]=nil
 local p=(get("MW_BP_POS") or {})[k];local m=(get("MW_BP_SCALE") or {})[k] or 1;local a=(get("MW_BP_ALPHA") or {})[k] or (k==WINDOW and .15 or 1)
 if k==WINDOW then self.windowSize=m;self.windowAlpha=a;self.panel:SetTint(.06,.08,.08,a);self.root:SetPosition(p and p.x or 0,p and p.y or 0);self:Fit()
 else local e=self:Current();local q=p or e.widget.MW_defaultpos;if q then self:Apply(k,e.widget,{x=q.x,y=q.y,m=m,a=a}) end end
 self.failed=nil;self:Refresh();self:Message("Возвращено сохранённое")
end
function Editor:ToggleMode()
 if self.saving then return end
 self.mode=self.mode=="window" and "item" or "window";self:Refresh()
 self:Message(self.mode=="item" and "Коснись места вне панели" or "Перетащи заголовок")
end
function Editor:InPanel(x,y)
 local q=point(self.root,true);return q and self.hx and math.abs(x-q.x)<=self.hx and math.abs(y-q.y)<=self.hy
end
function Editor:InHeader(x,y)
 local q=point(self.header,true);local sc=self.header:GetWorldScale()
 return q and sc and math.abs(x-q.x)<=170*math.abs(sc.x) and math.abs(y-q.y)<=23*math.abs(sc.y)
end
function Editor:Begin(id,x,y)
 x,y=coords(x,y);if not self:Active() or not x or self.saving then return false end
 local d=self.drag
 if d then
  if id==d.id then return true end
  if d.id=="mouse" and id~="mouse" and math.abs(x-d.lastX)+math.abs(y-d.lastY)<50 then d.id=id;d.native=true end
  return true
 end
 local last=self.release
 if id=="mouse" and last and last.native and now()-last.at<.15 and math.abs(x-last.x)+math.abs(y-last.y)<40 then return true end
 self.newPress=true
 if self:InHeader(x,y) and self.map then
  local q=point(self.root);self.drag={id=id,native=id~="mouse",kind="window",x=x,y=y,px=q.x,py=q.y,map=self.map,lastX=x,lastY=y,at=now()}
 elseif self.mode=="item" and not self:InPanel(x,y) then
  local e=self:Current();local m=e and geometry(e.widget)
  if not m then return false end
  self.drag={id=id,native=id~="mouse",kind="item",e=e,map=m,lastX=x,lastY=y,at=now()}
  self:MoveItem(e,m,x,y)
 else return false end
 return true
end
function Editor:Move(id,x,y)
 local d=self.drag;x,y=coords(x,y);if not d or not self:Active() or not x then return false end
 if id~=d.id then
  if id~="mouse" or not d.native or d.nativeMoved then return true end
 else if d.native then d.nativeMoved=true end end
 if math.abs(x-d.lastX)+math.abs(y-d.lastY)>2 then d.moved=true end
 d.at=now();d.lastX,d.lastY=x,y
 if d.kind=="window" then self:MoveWindow(d.px+(x-d.x)/d.map.dx,d.py+(y-d.y)/d.map.dy)
 else self:MoveItem(d.e,d.map,x,y) end
 return true
end
function Editor:End(id,x,y)
 local d=self.drag;if not d then return false end
 if d.id~=id then if id=="mouse" and d.native then d.mouseUp=now() end;return true end
 if coords(x,y) then self:Move(id,x,y) end
 self.release={native=d.native,x=d.lastX,y=d.lastY,at=now(),moved=d.moved or d.kind=="item"};self.newPress=nil;self.drag=nil;self.lastEdit=now();return true
end
function Editor:Bind()
 local function attach(k,fn)
  if type(TheInput[k])~="function" then return end
  local ok,h=pcall(TheInput[k],TheInput,function(...) if self:Active() then local yes,e=pcall(fn,...);if not yes then self.drag=nil;self:Message("Ошибка ввода: "..tostring(e)) end end end)
  if ok and h then self.handlers65[#self.handlers65+1]=h end
 end
 attach("AddMouseButtonHandler",function(b,down,x,y) if b==(MOUSEBUTTON_LEFT or 1000) then self:Mouse(down,x,y) end end)
 attach("AddMoveHandler",function(x,y) self:Move("mouse",x,y) end)
 attach("AddTouchStartHandler",function(id,x,y) self:Begin(id,x,y) end)
 attach("AddTouchMoveHandler",function(id,x,y) self:Move(id,x,y) end)
 attach("AddTouchEndHandler",function(id,x,y) self:End(id,x,y) end)
 attach("AddTouchCancelHandler",function(id) if self.drag and (id==nil or id==self.drag.id) then self:End(self.drag.id) end end)
end
function Editor:Mouse(down,x,y)
 x,y=coords(x,y);if not x then x,y=cursor() end
 if down then return self:Begin("mouse",x,y) else return self:End("mouse",x,y) end
end
function Editor:OnMouseButton(b,down,x,y)
 if b==(MOUSEBUTTON_LEFT or 1000) and self:Mouse(down,x,y) then return true end
 if Editor._base.OnMouseButton then return Editor._base.OnMouseButton(self,b,down,x,y) end
end
function Editor:OnTouchStart(id,x,y) return self:Begin(id,x,y) end
function Editor:OnTouchMove(id,x,y) return self:Move(id,x,y) end
function Editor:OnTouchEnd(id,x,y) return self:End(id,x,y) end
function Editor:OnTouchCancel(id) if self.drag and (id==nil or id==self.drag.id) then self:End(self.drag.id);return true end end
function Editor:OnControl(c,down)
 -- Back never destroys the editor. Only the explicit Close button can do that.
 if c==CONTROL_CANCEL or c==CONTROL_MENU_BACK then if not down and self.drag then self:End(self.drag.id) end;return true end
 if c==CONTROL_PRIMARY or c==CONTROL_ACCEPT then
  if down then
   if self.drag then self.controlDrag=true;return true end
   local focus=self.GetDeepestFocus and self:GetDeepestFocus()
   local w=focus;local onHeader=false
   while w and w~=self do
    if w==self.header then onHeader=true end
    if w==self.root and not onHeader then self.newPress=true;return Editor._base.OnControl(self,c,down) end
    w=w.parent
   end
   local x,y=cursor();self.controlDrag=self:Begin("mouse",x,y);if self.controlDrag then return true end
  elseif self.controlDrag or self.drag then self.controlDrag=nil;self:End("mouse");return true end
 end
 return Editor._base.OnControl(self,c,down)
end
function Editor:OnBecomeActive()
 Editor._base.OnBecomeActive(self);self:Show();self:Fit()
end
function Editor:OnBecomeInactive()
 if self.drag then self:End(self.drag.id) end;self.drag=nil;self.controlDrag=nil;Editor._base.OnBecomeInactive(self)
end
function Editor:SavePos(manual)
 if self.saving or self.drag then return end
 if not next(self.dirty) then self:Message("Сохранено");if self.closing then self:FinishClose() end;return end
 if not self.ready then self.closing=nil;self:Message("Настройки ещё загружаются.");return end
 local f=get("MQ46_LAYOUT_SAVE");if not f then self:Message("Хранилище HUD недоступно");return end
 local p,s,a=copy(get("MW_BP_POS")),copy(get("MW_BP_SCALE")),copy(get("MW_BP_ALPHA"))
 local batch=self.dirty
 for k,d in pairs(batch) do
  if d.defaults then p[k]=nil;s[k]=nil;a[k]=nil
  else p[k]={x=d.x,y=d.y};s[k]=d.m;a[k]=d.a and d.a<1 and d.a or nil end
 end
 local token={owner=self.owner};self.saving=token;rawset(_G,"MQ4_HUD_SAVING",token);self:Refresh();self:Message("Сохранение...")
 local settled=false
 local function done(ok,why)
  if settled then return end;settled=true
  if get("MQ4_HUD_SAVING")==token then rawset(_G,"MQ4_HUD_SAVING",nil) end
  self.saving=nil
  if ok and ThePlayer==self.owner then
   rawset(_G,"MW_BP_POS",p);rawset(_G,"MW_BP_SCALE",s);rawset(_G,"MW_BP_ALPHA",a)
   if self.dirty==batch then self.dirty={} end
   rawset(_G,"MQ65_DRAFT",nil)
  end
  if not self:Alive() then return end
  if ok then self.failed=nil;self:Message(why or "Сохранено");self:Refresh();if self.closing then self:FinishClose() end
  else self.failed=true;self.closing=nil;self:Message(why or "Ошибка записи • повтори сохранение");self:Refresh() end
 end
 local ok,e=pcall(f,p,s,a,done);if not ok then done(false,tostring(e)) end
end
function Editor:FinishClose()
 if self:Active() and not self.saving and not next(self.dirty) then TheFrontEnd:PopScreen(self) end
end
function Editor:CloseEditor()
 if self.drag then self:End(self.drag.id) end
 self.closing=true;if not self.saving then self:SavePos(true) end
end
function Editor:OnUpdate(dt)
 Editor._base.OnUpdate(self,dt)
 if not self:Active() then return true end
 local t=now()
 local poll=get("MQ65_LAYOUT_POLL");if self.saving and poll then poll() end
 if not self:Active() then return true end
 if not self.ready and get("MQ4_HUD_CACHE_READY") then self.ready=true;self:Scan() end
 if self.drag then
  local d=self.drag
  if d.mouseUp and t-d.mouseUp>.35 then self:End(d.id)
  elseif t-d.at>8 then self:End(d.id)
  elseif d.id=="mouse" then
   local ok,down=pcall(function() return TheInput:IsMouseDown(MOUSEBUTTON_LEFT or 1000) end)
   if ok and down then d.observed=true;local x,y=cursor();if x then self:Move("mouse",x,y) end
   elseif ok and not down and d.observed then self:End("mouse") end
  end
 end
 if not self.nextUI or t>=self.nextUI then
  self.nextUI=t+.15;self.root:Show()
  local W,H=TheSim:GetScreenSize();if W~=self.W or H~=self.H then self.drag=nil;self:Fit() end
  local e=self:Current()
  if not e and not self.saving and (not self.nextScan or t>=self.nextScan) then self.nextScan=t+1;self:Scan();e=self:Current() end
  if e then
   local d=self.dirty[e.key]
   if d and not self.drag then self:Apply(e.key,e.widget,d) end
   if e.widget.shown==false then e.widget:Show() end
   local q=point(e.widget,true);if q and self.mode=="item" then
    local m=geometry(self.mark);if m then self.mark:SetPosition((q.x-m.cx)/m.dx,(q.y-m.cy)/m.dy,0);self.mark:Show() end
   else self.mark:Hide() end
  else self.mark:Hide() end
  if self.ready and not self.saving and not self.drag and not self.failed and next(self.dirty) and t-self.lastEdit>=.6 then self:SavePos(false) end
 end
 return true
end
function Editor:OnDestroy()
 if self.dead then return end;self.dead=true;self.drag=nil
 self:RestorePreview()
 if next(self.dirty) then rawset(_G,"MQ65_DRAFT",{owner=self.owner,rows=self.dirty}) end
 for _,h in ipairs(self.handlers65) do pcall(h.Remove,h) end
 if get("MW_BP_SCREEN")==self then rawset(_G,"MW_BP_SCREEN",nil);rawset(_G,"MQ52_EDIT_TARGET",nil);rawset(_G,"MQ202_EDIT_TARGET",nil) end
 Editor._base.OnDestroy(self)
end
local p=ThePlayer
if not p or not p.HUD or TheFrontEnd:GetActiveScreen()~=p.HUD or valid(get("MW_BP_SCREEN")) or get("MQ4_HUD_SAVING") then return end
local e
local ok,why=pcall(function()
 e=Editor(p);rawset(_G,"MW_BP_SCREEN",e)
 local draft=get("MQ65_DRAFT");if draft and draft.owner==p then
  e.dirty=draft.rows;local w=e.dirty[WINDOW];if w then e.root:SetPosition(w.x,w.y);e.windowSize=w.m;e.windowAlpha=w.a;e.panel:SetTint(.06,.08,.08,w.a) end;e:Scan();e:Changed()
 end
 TheFrontEnd:PushScreen(e)
end)
if not ok then
 if valid(e) then if TheFrontEnd:GetActiveScreen()==e then pcall(TheFrontEnd.PopScreen,TheFrontEnd,e) else pcall(e.OnDestroy,e) end end
 if get("MW_BP_SCREEN")==e then rawset(_G,"MW_BP_SCREEN",nil) end
 error(why)
end
