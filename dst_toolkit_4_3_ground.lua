-- DST Toolkit 4.3 / native module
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
local function collect(p,radius)
 local x,y,z=p.Transform:GetWorldPosition()
 local by={}
 for _,e in ipairs(TheSim:FindEntities(x,y,z,radius,{"_inventoryitem"},{"INLIMBO","NOCLICK","DECOR","FX","player","irreplaceable","burning","heavy"}) or {}) do
  if available(e,p) then
   local d=p:GetDistanceSqToInst(e)
   if type(d)=="number" and d<=radius*radius then
    local rec=by[e.prefab] or {n=e.prefab,count=0,dist=math.huge};by[e.prefab]=rec
    rec.count=rec.count+amount(e)
    if d<rec.dist then rec.e=e;rec.dist=d end
   end
  end
 end
 local rows={}
 for _,row in pairs(by) do rows[#rows+1]=row end
 table.sort(rows,function(a,b) if a.dist==b.dist then return a.n<b.n end;return a.dist<b.dist end)
 return rows
end
local function module(on)
 local p=assert(ThePlayer,"Войди в мир")
 local old=p._tkGround
 if old then
  if old.screen and TheFrontEnd:GetActiveScreen()==old.screen then TheFrontEnd:PopScreen() end
  if old.task then old.task:Cancel() end
  if old.root and old.root.inst and old.root.inst:IsValid() then old.root:Kill() end
 end
 p._tkGround=nil;p._mq4ground=nil
 if not on then return end
 local S={radius=6};p._tkGround=S
 local W=require("widgets/widget");local I=require("widgets/image");local T=require("widgets/text");local B=require("widgets/imagebutton");local Screen=require("widgets/screen")
 local make=rawget(_G,"TK_MAKE_BUTTON");local draw=rawget(_G,"TK_DRAW_IMAGE");local frame=rawget(_G,"TK_DRAW_FRAME");local bind=rawget(_G,"MQ4_ICON_BIND")
 local root=p.HUD:AddChild(W("ToolkitGroundAnchor"));root:SetHAnchor(ANCHOR_LEFT);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0);S.root=root
 local w=root:AddChild(W("ToolkitGroundDock"));w:SetPosition(365,-160,0);w.MW_bs=1;w._mq4present=true;p._mq4ground=w
 local mark=rawget(_G,"TK_HUD_MARK");if mark then mark(w) end
 local anchor=rawget(_G,"TK_HUD_ANCHOR");if anchor then anchor(root) end
 local function label(parent,x,y,height,str,width,c)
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
 local function hud() local m=rawget(_G,"TK43_NATIVE_MODAL");return (not m or not m(p)) and ThePlayer==p and p._tkGround==S and TheFrontEnd:GetActiveScreen()==p.HUD and not rawget(_G,"MW_BP_SCREEN") and not tag(p,"playerghost") end
 local function get()
  if not hud() then return false,"Закрой меню" end
  if p._tkWarehouse and (p._tkWarehouse.active or p._tkWarehouse.pending) or p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options) or p._mq7 and (p._mq7.tilling or p._mq7.farmoptions or (p._mq7.farmmode or 0)>0) then return false,"Останови автоматизацию" end
  local ar=p._mq178r
  if ar and (ar.fishing and ar.fishing.active or ar.forest and ar.forest.active) then return false,"Останови автоматизацию" end
  if p._mq6 and p._mq6.gatherpending then return false,"Дождись действия" end
  local pc=p.components and p.components.playercontroller;local inv=p.replica and p.replica.inventory
  if not pc or not inv or not pc:IsEnabled() or pc:IsBusy() or pc:IsDoingOrWorking() or pc.placer or pc.deployplacer or pc.directwalking or pc.dragwalking or tag(p,"moving") or tag(p,"attack") or p:GetBufferedAction() or inv:GetActiveItem() or inv:IsHeavyLifting() then return false,"Закончи действие" end
  if inv.classified and inv.classified.IsBusy and inv.classified:IsBusy() then return false,"Инвентарь занят" end
  if p.replica.rider and p.replica.rider:IsRiding() then return false,"Спешись" end
  return pc,inv
 end
 local function pickup(n)
  local pc,inv=get();if not pc then return false,inv end
  local item
  for _,row in ipairs(collect(p,6)) do if row.n==n then item=row.e;break end end
  if not available(item,p) then return false,"Предмет уже не рядом" end
  local a=pc.GetActionButtonAction and pc:GetActionButtonAction(item)
  if not a or a.target~=item or a.action~=ACTIONS.PICKUP then return false,"Нет штатного действия" end
  if pc.ismastersim then
   if pc.locomotor then pc.locomotor:PushAction(a,true) elseif pc.DoAction then pc:DoAction(a) else return false,"Нет действия" end
  elseif not pc.locomotor and pc.RemoteActionButton then
   if a.action.pre_action_cb then a.action.pre_action_cb(a) end;pc:RemoteActionButton(a,true)
  elseif pc.locomotor and pc.CanLocomote and pc:CanLocomote() and pc.RemoteActionButton then
   a.preview_cb=function() pc:RemoteActionButton(a,true) end;pc.locomotor:PreviewAction(a,true)
  else return false,"Нет действия" end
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
     local row=self.cells[ix].row;if row then self.selected=row.n;self:Redraw() end
    end,"row")
    if draw then draw(b,"images/hud.xml","equip_slot.tex",0,10,57,57,{1,1,1,.95}) end
    local ico=bind and bind(b,nil,0,10,49)
    local count=label(b,29,-5,22,"",52,{1,.84,.48,1})
    local nm=label(b,0,-29,19,"",94)
    self.cells[i]={b=b,icon=ico,count=count,name=nm}
   end
   self.prev=button(r,-188,-115,65,41,"‹",function()self.page=self.page-1;self:Redraw()end)
   self.pagetext=label(r,-96,-115,22,"",108)
   self.next=button(r,-12,-115,65,41,"›",function()self.page=self.page+1;self:Redraw()end)
   self.take=button(r,132,-115,176,44,"Подобрать",function()
    if not self.selected then return end
    local n=self.selected;self:Close()
    p:DoTaskInTime(0,function()
     local ok,why=pickup(n);S.last=why
     if S.caption and S.caption.inst and S.caption.inst:IsValid() then S.caption:SetString(ok and "Беру" or why) end
    end)
   end)
   self.detail=label(r,0,-159,19,"Выбери предмет",468)
   self:Redraw()
   self.job=p:DoPeriodicTask(.65,function() if TheFrontEnd:GetActiveScreen()==self then self:Redraw() end end)
  end)
  function sc:Close() if TheFrontEnd:GetActiveScreen()==self then TheFrontEnd:PopScreen() end end
  function sc:OnDestroy() if self.job then self.job:Cancel();self.job=nil end;if S.screen==self then S.screen=nil end;if sc._base.OnDestroy then sc._base.OnDestroy(self) end end
  function sc:OnControl(c,down) if sc._base.OnControl and sc._base.OnControl(self,c,down) then return true end;if not down and c==CONTROL_CANCEL then self:Close();return true end;return false end
  function sc:Redraw()
   local rows=collect(p,S.radius);local pages=math.max(1,math.ceil(#rows/8));self.page=math.max(1,math.min(pages,self.page))
   self.pagetext:SetString(self.page.." / "..pages)
   self.info:SetString(#rows==0 and "Рядом нет доступных предметов" or (#rows.." видов • радиус 6 м"))
   local selected
   for _,row in ipairs(rows) do if row.n==self.selected then selected=row end end
   if not selected then self.selected=nil end
   self.detail:SetString(selected and (name(selected.n).." • x"..selected.count.." • "..string.format("%.1f",math.sqrt(selected.dist)).." м") or "Выбери предмет")
   if selected then self.take:Show() else self.take:Hide() end
   local colour=rawget(_G,"TK_BUTTON_COLOUR")
   for i,cell in ipairs(self.cells) do
    local item=rows[(self.page-1)*8+i];cell.row=item
    if item then
     cell.b:Show()
     if cell.old~=item.n then cell.old=item.n;if cell.icon then cell.icon(item.n) end
      if cell.name.SetTruncatedString then cell.name:SetTruncatedString(name(item.n),94,34,true) else cell.name:SetString(name(item.n)) end
     end
     cell.count:SetString(tostring(item.count))
     if colour then local c=selected and selected.n==item.n;colour(cell.b,c and .85 or 1,c and 1 or 1,c and .65 or 1,1) end
    else cell.b:Hide() end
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
 S.enabled=true
end
return module
