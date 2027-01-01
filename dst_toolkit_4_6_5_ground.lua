-- DST Toolkit 4.5.7 / native module
local function actionLocked(p,owner)
 local f=rawget(_G,"TK_ACTION_LOCKED");return type(f)=="function" and f(p,owner) or false
end
local function holdAck(p,owner,q,done)
 local f=rawget(_G,"TK_HOLD_ACK");if type(f)=="function" then f(p,owner,q,done) end
end
-- Ground Chest-inspired: author project https://github.com/dstmodders/mod-ground-chest
-- Uses only observed nearby ground entities and the game's own pickup action.
local function valid(e) return e and (not e.IsValid or e:IsValid()) end
local function tag(e,n) return e and e.HasTag and e:HasTag(n) end
local function available(e,p)
 if not valid(e) or e==p or not e.prefab or tag(e,"INLIMBO") or tag(e,"NOCLICK") or tag(e,"FX") or tag(e,"irreplaceable") or tag(e,"burning") or tag(e,"heavy") or tag(e,"player") then return false end
 if e.entity and e.entity.IsVisible and not e.entity:IsVisible() then return false end
 local r=e.replica and e.replica.inventoryitem
 if not r then return false end
 if r.GetGrandOwner and r:GetGrandOwner() then return false end
 return true
end
local function name(n)
 local st=rawget(_G,"STRINGS");local names=st and st.NAMES or {}
 return names[n:upper()] or n
end
local function amount(e)
 local s=e.replica and e.replica.stackable
 local n=s and s.StackSize and s:StackSize()
 return type(n)=="number" and n>=1 and math.floor(n) or 1
end
local function nearby(p,radius,filter,ordered)
 local x,y,z=p.Transform:GetWorldPosition();local out,seen={},{}
 for _,e in ipairs(TheSim:FindEntities(x,y,z,radius,{"_inventoryitem"},{"INLIMBO","NOCLICK","DECOR","FX","player","irreplaceable","burning","heavy"}) or {}) do
  if (not filter or e.prefab==filter) and not seen[e] and available(e,p) then seen[e]=true;local d=p:GetDistanceSqToInst(e);if type(d)=="number" and d<=radius*radius then out[#out+1]={e=e,dist=d} end end
 end
 if ordered~=false then table.sort(out,function(a,b)if a.dist~=b.dist then return a.dist<b.dist end;return (a.e.GUID or 0)<(b.e.GUID or 0) end) end
 return out
end
local function collect(p,radius)
 local by={}
 for _,v in ipairs(nearby(p,radius,nil,false)) do
  local e,d=v.e,v.dist;local rec=by[e.prefab] or {n=e.prefab,count=0,dist=math.huge};by[e.prefab]=rec
  rec.count=rec.count+amount(e);if d<rec.dist or d==rec.dist and (e.GUID or 0)<(rec.e and rec.e.GUID or 0) then rec.e=e;rec.dist=d end
 end
 local rows={};for _,row in pairs(by) do rows[#rows+1]=row end
 table.sort(rows,function(a,b)if a.dist==b.dist then return a.n<b.n end;return a.dist<b.dist end);return rows
end
local function packcount(i,n)
 if not i then return nil end
 if i.Has then local ok,_,num=pcall(i.Has,i,n,1,false);if ok and type(num)=="number" then return num end end
 if not i.GetItems then return nil end
 local total=0;local function add(c)if c and c.GetItems then for _,e in pairs(c:GetItems() or {}) do if e.prefab==n then total=total+amount(e) end end end end
 add(i);add(i.GetOverflowContainer and i:GetOverflowContainer());return total
end
local function busy(c)return c and c.classified and c.classified.IsBusy and c.classified:IsBusy() end
local function module(on)
 local p=assert(ThePlayer,"Войди в мир")
 local old=p._tkGround
 if old then
  if old.screen and TheFrontEnd:GetActiveScreen()==old.screen then TheFrontEnd:PopScreen() end
  if old.task then old.task:Cancel() end;if old.requestTask then old.requestTask:Cancel() end
  if old.root and old.root.inst and old.root.inst:IsValid() then old.root:Kill() end
 end
 p._tkGround=nil;p._mq4ground=nil
 if not on then return end
 local S={radius=6,world=TheWorld,hud=p.HUD};p._tkGround=S
 -- If a native request was already sent, retain its bounded ACK reservation
 -- across toggle/reload. An unsent preview never owns the next instance.
 local oldAck=p._tkGroundPendingAck
 if oldAck and oldAck.world==S.world and oldAck.hud==S.hud and oldAck.sent and GetTime()<oldAck.deadline then
  S.pending=oldAck
 else p._tkGroundPendingAck=nil end
 local W=require("widgets/widget");local I=require("widgets/image");local T=require("widgets/text");local B=require("widgets/imagebutton");local Screen=require("widgets/screen")
 local make=rawget(_G,"TK_MAKE_BUTTON");local draw=rawget(_G,"TK_DRAW_IMAGE");local frame=rawget(_G,"TK_DRAW_FRAME");local bind=rawget(_G,"MQ4_ICON_BIND")
 local root=p.HUD:AddChild(W("ToolkitGroundAnchor"));root:SetHAnchor(ANCHOR_LEFT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0);S.root=root
 local w=root:AddChild(W("ToolkitGroundDock"));w:SetPosition(365,-160,0);w.MW_bs=1;w._mq4present=true;p._mq4ground=w
 local mark=rawget(_G,"TK_HUD_MARK");if mark then mark(w) end
 local anchor=rawget(_G,"TK_HUD_ANCHOR");if anchor then anchor(root) end
 local function label(parent,x,y,height,str,width,c)
  local styled=rawget(_G,"TK_HUD_TEXT");if styled then return styled(parent,CHATFONT or NUMBERFONT,height,str or "",x,y,width,c)end
  local t=parent:AddChild(T(CHATFONT or NUMBERFONT,height,str or ""));t:SetPosition(x,y,0);t:SetColour(unpack(c or {.97,.92,.78,1}));t:SetClickable(false)
  if t.SetRegionSize and width then t:SetRegionSize(width,height+9);t:SetHAlign(ANCHOR_MIDDLE) end
  return t
 end
 local function button(parent,x,y,width,height,txt,fn,kind)
  local b=make and make(parent,width,height,kind or "gold") or parent:AddChild(B("images/global.xml","square.tex","square.tex","square.tex"))
  local fix=rawget(_G,"TK_FIX_BUTTON")
  if fix then fix(b,width,height) else b.scale_on_focus=false;b.move_on_click=false;b.image:ScaleToSize(width,height) end
  b:SetPosition(x,y,0);local t=label(b,0,0,22,txt,width-8,kind=="slot" and {.97,.92,.78,1} or {.17,.11,.06,1})
  b:SetOnClick(fn);return b,t
 end
 local function current() return ThePlayer==p and TheWorld==S.world and p.HUD==S.hud and p._tkGround==S end
 local function hud() local m=rawget(_G,"TK43_NATIVE_MODAL");return current() and (not m or not m(p)) and TheFrontEnd:GetActiveScreen()==S.hud and not rawget(_G,"MW_BP_SCREEN") and not tag(p,"playerghost") end
 local function interrupted(pc)
  local motion=rawget(_G,"TK_MANUAL_MOTION");if motion and motion(p) then return true end
  if actionLocked(p,"ground") then return true end
  if not hud() or not pc or pc.directwalking or pc.dragwalking or pc.placer or pc.deployplacer or tag(p,"attack") then return true end
  -- Unlike the normal manual reservation, raw movement/attack controls
  -- cannot mistake this module's own pending reservation for user input.
  local input=rawget(_G,"TheInput")
  if input and input.IsControlPressed then
   for _,name in ipairs({"CONTROL_MOVE_UP","CONTROL_MOVE_DOWN","CONTROL_MOVE_LEFT","CONTROL_MOVE_RIGHT","CONTROL_ATTACK","CONTROL_CONTROLLER_ATTACK","CONTROL_FORCE_ATTACK"}) do
    local id=rawget(_G,name);if type(id)=="number" and input:IsControlPressed(id) then return true end
   end
  end
  return false
 end
 local function clear(q)
  if S.pending==q then S.pending=nil end
  if p._tkGroundPendingAck==q then p._tkGroundPendingAck=nil end
 end
 local function get()
  if not hud() then return false,"Закрой меню" end
  if S.pending or S.queued or actionLocked(p,"ground") then return false,"Жду подтверждение подбора" end
  if p._tkQuickCraft and (p._tkQuickCraft.open or p._tkQuickCraft.pending) then return false,"Закрой быстрый крафт" end
  if p._tkBlueprint and (p._tkBlueprint.active or p._tkBlueprint.pending) or p._tkWarehouse and (p._tkWarehouse.active or p._tkWarehouse.pending) or p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options) or p._mq7 and (p._mq7.farmPending or p._mq7.tilling or p._mq7.farmoptions or (p._mq7.farmmode or 0)>0) then return false,"Останови автоматизацию" end
  local ar=p._mq178r
  if ar and (ar.fishing and ar.fishing.active or ar.forest and ar.forest.active or ar.heal and ar.heal.wait) then return false,"Останови автоматизацию" end
  if p._mq6 and p._mq6.gatherpending and GetTime()<(p._mq6.gatherpending.deadline or math.huge) then return false,"Дождись действия" end
  local pc=p.components and p.components.playercontroller;local inv=p.replica and p.replica.inventory
  if not pc or not inv or not pc:IsEnabled() or pc:IsBusy() or pc:IsDoingOrWorking() or pc.placer or pc.deployplacer or pc.directwalking or pc.dragwalking or tag(p,"moving") or tag(p,"attack") or p:GetBufferedAction() or inv:GetActiveItem() or inv:IsHeavyLifting() then return false,"Закончи действие" end
  if inv.classified and inv.classified.IsBusy and inv.classified:IsBusy() then return false,"Инвентарь занят" end
  if p.replica.rider and p.replica.rider:IsRiding() then return false,"Спешись" end
  return pc,inv
 end
 local function pickup(n)
  local pc,inv=get();if not pc then return false,inv end
  local item,a
  for _,v in ipairs(nearby(p,S.radius,n,true)) do
   if v.e.prefab==n and pc.GetActionButtonAction then
    local candidate=pc:GetActionButtonAction(v.e)
    if candidate and candidate.target==v.e and candidate.action==ACTIONS.PICKUP then item=v.e;a=candidate;break end
   end
  end
  if not item then return false,"Нет доступного предмета" end
  local before=packcount(inv,n)
  local q={item=item,n=n,before=before,amount=amount(item),deadline=GetTime()+8,world=S.world,hud=S.hud,controller=pc}
  S.pending=q
  p._tk23ManualUntil=math.max(p._tk23ManualUntil or 0,GetTime()+1.25)
  local function markSent()
   q.sent=true;p._tkGroundPendingAck=q
  end
  local function once()
   if q.sent or S.pending~=q or interrupted(pc) or GetTime()>=q.deadline then return false end
   if p.components.playercontroller~=pc or not pc:IsEnabled() or not available(item,p) or p:GetDistanceSqToInst(item)>S.radius*S.radius then return false end
   if a.target~=item or a.action~=ACTIONS.PICKUP then return false end
   markSent()
   pc:RemoteActionButton(a,true);return true
  end
  local ok,sent=pcall(function()
   if pc.ismastersim then
    if pc.locomotor then markSent();pc.locomotor:PushAction(a,true) elseif pc.DoAction then markSent();pc:DoAction(a) else return false end
   elseif not pc.locomotor and pc.RemoteActionButton then
    if a.action.pre_action_cb then a.action.pre_action_cb(a) end;return once()
   elseif pc.locomotor and pc.CanLocomote and pc:CanLocomote() and pc.RemoteActionButton then
    a.preview_cb=function()
     -- Preview callbacks may be late or repeated; never send twice or
     -- issue their old action after the player changes world or direction.
     local good,sent=pcall(once);if (not good or not sent) and not q.sent then clear(q) end
    end
    pc.locomotor:PreviewAction(a,true)
   else return false end
   return true
  end)
  -- A thrown native callback might already have dispatched; hold its ACK
  -- reservation instead of immediately permitting a duplicate click.
  if not ok then if not q.sent then clear(q) end;return false,"Подбор не подтверждён" end
  if not sent then clear(q);return false,"Нет действия" end
  return true,"Запрошен подбор"
 end
 S.collect=function()return collect(p,S.radius)end
 S.pickup=pickup
 local function catalogue()
  if not hud() then return end
  local sc=Class(Screen,function(self)
   Screen._ctor(self,"ToolkitGroundCatalogue")
   self.page=1;self.selected=nil;self.cells={}
   local r=self:AddChild(W("GroundCatalogue"));r:SetHAnchor(ANCHOR_MIDDLE);r:SetVAnchor(ANCHOR_MIDDLE);r:SetScaleMode(SCALEMODE_PROPORTIONAL);r:SetPosition(0,0,0);r:SetScale(1.15,1.15,1.15)
   if frame then frame(r,508,380) else local bb=r:AddChild(I("images/global.xml","square.tex"));bb:ScaleToSize(508,380);bb:SetTint(.08,.05,.025,.97);bb:SetClickable(false) end
   label(r,-48,151,28,"Предметы рядом",330)
   button(r,205,151,60,44,"X",function()self:Close()end)
   self.info=label(r,0,113,20,"",472)
   for i=1,8 do
    local ix=i
    local x=-171+((i-1)%4)*114;local y=50-math.floor((i-1)/4)*97
    local b=button(r,x,y,100,88,"",function()
     local row=self.cells[ix].row;if row then self.selected=row.n;self:Redraw(true) end
    end,"slot")
    local ico=bind and bind(b,nil,0,10,49)
    local count=label(b,29,-5,22,"",52,{1,.84,.48,1})
    local nm=label(b,0,-29,19,"",94)
    self.cells[i]={b=b,icon=ico,count=count,name=nm}
   end
   self.prev=button(r,-188,-115,65,41,"‹",function()self.page=self.page-1;self.selected=nil;self:Redraw(true)end)
   self.pagetext=label(r,-96,-115,22,"",108)
   self.next=button(r,-12,-115,65,41,"›",function()self.page=self.page+1;self.selected=nil;self:Redraw(true)end)
   self.take=button(r,132,-115,176,44,"Подобрать",function()
    if not self.selected then return end
    local n=self.selected
    if S.pending or S.queued then return end
    S.queued=true;p._tk23ManualUntil=math.max(p._tk23ManualUntil or 0,GetTime()+1.25)
    self:Close()
    S.requestTask=p:DoTaskInTime(0,function()
     S.requestTask=nil
     if not current() then S.queued=nil;return end
     S.queued=nil
     local ok,why=pickup(n);S.last=why
     if S.caption and S.caption.inst and S.caption.inst:IsValid() then S.caption:SetString(ok and "Беру" or "Не вышло") end
    end)
   end)
   self.detail=label(r,0,-159,19,"Выбери предмет",468)
   self:Redraw()
   self.job=p:DoPeriodicTask(.65,function() if TheFrontEnd:GetActiveScreen()==self then self:Redraw() end end)
  end)
  function sc:Close() if TheFrontEnd:GetActiveScreen()==self then TheFrontEnd:PopScreen() end end
  function sc:OnDestroy() if self.job then self.job:Cancel();self.job=nil end;if S.screen==self then S.screen=nil end;if sc._base.OnDestroy then sc._base.OnDestroy(self) end end
  function sc:OnControl(c,down) if sc._base.OnControl and sc._base.OnControl(self,c,down) then return true end;if not down and c==CONTROL_CANCEL then self:Close();return true end;return false end
  local function write(w,v)if w._tkText~=v then w._tkText=v;w:SetString(v) end end
  local function vis(w,on)if w._tkShown~=on then w._tkShown=on;if on then w:Show() else w:Hide() end end end
  function sc:Redraw(reuse)
   -- Interaction only changes the selection/page of the current list.
   -- Keep periodic live discovery, and pickup itself always rescans the
   -- exact selected prefab after the screen closes.
   local rows=reuse and self.rows or collect(p,S.radius);self.rows=rows
   local pages=math.max(1,math.ceil(#rows/8));self.page=math.max(1,math.min(pages,self.page))
   write(self.pagetext,self.page.." / "..pages)
   write(self.info,#rows==0 and "Рядом нет доступных предметов" or (#rows.." видов • радиус 6 м"))
   local selected
   for j=(self.page-1)*8+1,math.min(self.page*8,#rows) do if rows[j].n==self.selected then selected=rows[j];break end end
   vis(self.prev,self.page>1);vis(self.next,self.page<pages)
   if not selected then self.selected=nil end
   local waiting=not not(S.pending or S.queued)
   write(self.detail,waiting and "Жду подтверждение подбора" or selected and (name(selected.n).." • x"..selected.count.." • "..string.format("%.1f",math.sqrt(selected.dist)).." м") or "Выбери предмет")
   vis(self.take,selected~=nil and not waiting)
   local colour=rawget(_G,"TK_BUTTON_COLOUR")
   for i,cell in ipairs(self.cells) do
    local item=rows[(self.page-1)*8+i];cell.row=item
    if item then
     vis(cell.b,true)
     if cell.old~=item.n then cell.old=item.n;if cell.icon then cell.icon(item.n) end
      if cell.name.SetTruncatedString then cell.name:SetTruncatedString(name(item.n),94,34,true) else cell.name:SetString(name(item.n)) end
     end
     write(cell.count,tostring(item.count))
     if colour then local c=not not(selected and selected.n==item.n);if cell.highlight~=c then cell.highlight=c;colour(cell.b,c and .85 or 1,1,c and .65 or 1,1) end end
    else vis(cell.b,false) end
   end
  end
  local s=sc();S.screen=s;TheFrontEnd:PushScreen(s)
 end
 S.open=catalogue
 local b=button(w,0,0,60,60,"",catalogue,"slot")
 if bind then bind(b,"backpack",0,0,45) end
 local tint=rawget(_G,"TK_HUD_TINT");if tint and b.image then tint(w,b.image,1,.91,.72,.95,"button") end
 S.caption=label(w,0,-43,18,"Рядом",100)
 if TheSim.GetPersistentString then
  TheSim:GetPersistentString("mw_bp_pos",function(ok,data)
   if ok and data and p._tkGround==S and w.inst:IsValid() then for l in data:gmatch("[^\n]+") do local n,x,y=l:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$");if n=="_mq4ground" and tonumber(x) and tonumber(y) then w:SetPosition(tonumber(x),tonumber(y),0);break end end end
  end)
  TheSim:GetPersistentString("mw_bp_mult",function(ok,data)
   if ok and data and p._tkGround==S and w.inst:IsValid() then for l in data:gmatch("[^\n]+") do local n,m=l:match("^([^=]+)=([%d%.]+)$");if n=="_mq4ground" and tonumber(m) then m=math.max(.5,math.min(2,tonumber(m)));w.MW_mult=m;w:SetScale(m,m,m);break end end end
  end)
 end
 S.task=p:DoPeriodicTask(.10,function()
  if not current() then if S.task then S.task:Cancel();S.task=nil end;return end
  if not S.pending then return end
  local ok,err=pcall(function()
  local q=S.pending
  if not q.sent and interrupted(q.controller) then
   clear(q);S.last="Подбор отменён";S.caption:SetString("Рядом");return
  end
  -- Don't walk the player's inventory while a preview hasn't been sent
  -- or its exact ground entity hasn't changed. The same strong two-part
  -- acknowledgement is still required: target change AND inventory gain.
  if q.sent then
   local live=valid(q.item)
   local owner=live and q.item.replica and q.item.replica.inventoryitem and q.item.replica.inventoryitem.GetGrandOwner and q.item.replica.inventoryitem:GetGrandOwner()
   local changed=not live or owner==p or tag(q.item,"INLIMBO") or amount(q.item)<q.amount
   if changed then
    local i=p.replica and p.replica.inventory;local bag=i and i.GetOverflowContainer and i:GetOverflowContainer()
    local n=packcount(i,q.n)
    if type(q.before)=="number" and type(n)=="number" and n>q.before and not busy(i) and not busy(bag) then
     clear(q);S.last="Подобрано: "..(n-q.before);S.caption:SetString("Готово");return
    end
   end
  end
  if GetTime()>=q.deadline then
   clear(q);S.last="Подбор не подтверждён";S.caption:SetString("Проверь")
  else p._tk23ManualUntil=math.max(p._tk23ManualUntil or 0,GetTime()+.65) end
  end)
  if not ok then
   local q=S.pending;if q and GetTime()>=q.deadline then clear(q) end
   S.last="Подбор не подтверждён";S.caption:SetString("Проверь")
   if not S.reported then S.reported=true;local report=rawget(_G,"TK_REPORT");if report then pcall(report,"ground",err) end end
  end
 end,0)
 S.enabled=true
end
return module
