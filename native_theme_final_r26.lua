-- R26 Native visual kit. Uses only atlases already installed with DST.
return function(p)
 local W=require("widgets/widget")
 local I=require("widgets/image")
 local B=require("widgets/imagebutton")
 local T=require("widgets/text")
 local function alive(w) return w and w.inst and w.inst:IsValid() end
 local atlas="images/global_redux.xml"
 local art={"button_carny_long_normal.tex","button_carny_long_hover.tex","button_carny_long_disabled.tex","button_carny_long_down.tex"}
 local function has(a,t)
  if not TheSim.AtlasContains then return false end
  local ok,v=pcall(TheSim.AtlasContains,TheSim,a,t)
  if ok and v then return true end
  if type(resolvefilepath)=="function" then local yes,path=pcall(resolvefilepath,a);if yes and path then local good,r=pcall(TheSim.AtlasContains,TheSim,path,t);return good and r or false end end
  return false
 end
 local native=true;for _,t in ipairs(art) do if not has(atlas,t) then native=false;break end end
 local paper=has("images/fepanel_fills.xml","panel_fill_tiny.tex")
 local function box(parent,x,y,w,h,r,g,b,a)
  local q=parent:AddChild(I("images/global.xml","square.tex"));q:SetPosition(x,y,0);q:ScaleToSize(w,h);q:SetTint(r,g,b,a);q:SetClickable(false);return q
 end
 local function nativeButton(parent)
  local b
  if native then local ok,v=pcall(function() return B(atlas,art[1],art[2],art[3],art[4]) end);if ok then b=v end end
  if not b then b=B("images/global.xml","square.tex","square.tex","square.tex") end
  return parent:AddChild(b)
 end
 local function card(parent,x,y,w,h,opaque)
  local root=parent:AddChild(W("DSTFrame"));root:SetPosition(x,y,0);root:SetClickable(false)
  local a=opaque and .98 or .19
  box(root,0,0,w,h,.10,.065,.037,a)
  if opaque and paper then
   local ok,q=pcall(function() return root:AddChild(I("images/fepanel_fills.xml","panel_fill_tiny.tex")) end)
   if ok and q then q:ScaleToSize(w-8,h-8);q:SetTint(.38,.29,.19,.95);q:SetClickable(false) end
  end
  local t=opaque and .72 or .40
  box(root,0,h/2-1,w,2,.75,.56,.31,t);box(root,0,-h/2+1,w,2,.45,.30,.15,t)
  if opaque then box(root,-w/2+1,0,2,h,.61,.43,.24,t);box(root,w/2-1,0,2,h,.61,.43,.24,t) end
  return root
 end
 rawset(_G,"MQ4_NATIVE_BUTTON",nativeButton)
 rawset(_G,"MQ4_NATIVE_FRAME",card)
 rawset(_G,"MQ4_THEME_CARD",function(parent,x,y,w,h) return card(parent,x,y,w,h,false) end)
 local old=p._mq26hp;if old and old.dispose then pcall(old.dispose,old) end
 local cfg={mode="native",numbers=true,mobs=false,rev=0,limit=12}
 p._mq26hp=cfg
 local styles={classic=true,native=true,epic=true}
 local function save()
  cfg.rev=cfg.rev+1;cfg.pending=cfg.mode.."|"..(cfg.numbers and "1" or "0").."|"..(cfg.mobs and "1" or "0")
  if cfg.saving then return end
  local function flush()
   if p._mq26hp~=cfg then cfg.saving=false;return end
   local data=cfg.pending;if not data then cfg.saving=false;return end
   cfg.pending=nil;cfg.saving=true
   TheSim:SetPersistentString("mq4_hp_style_r26",data,false,function(ok)
    if ok==false then Networking_SystemMessage("QoL: не удалось сохранить оформление HP") end
    flush()
   end)
  end
  flush()
 end
 function cfg:set(mode,numbers,mobs)
  if styles[mode] then self.mode=mode end
  if type(numbers)=="boolean" then self.numbers=numbers end
  if type(mobs)=="boolean" then self.mobs=mobs;if self.sync then self:sync() end end
  save()
  if p._mq25refresh then pcall(p._mq25refresh) end
 end
 TheSim:GetPersistentString("mq4_hp_style_r26",function(ok,data)
  if ThePlayer~=p or p._mq26hp~=cfg or cfg.rev~=0 then return end
  if ok and data then local m,n,b=data:match("^(%a+)|([01])|([01])$");if not m then m,n=data:match("^(%a+)|([01])$") end;if styles[m] then cfg.mode=m;cfg.numbers=n=="1";cfg.mobs=b=="1";if cfg.sync then cfg:sync() end end end
  if p._mq25refresh then pcall(p._mq25refresh) end
 end)
 local function setrect(w,x,y,sx,sy)
  sx=math.max(.1,sx);sy=math.max(.1,sy)
  if w._nx~=x or w._ny~=y then w:SetPosition(x,y,0);w._nx=x;w._ny=y end
  if w._nw~=sx or w._nh~=sy then w:ScaleToSize(sx,sy);w._nw=sx;w._nh=sy end
 end
 local function tint(w,r,g,b,a)
  if w._nr~=r or w._ng~=g or w._nb~=b or w._na~=a then w:SetTint(r,g,b,a);w._nr=r;w._ng=g;w._nb=b;w._na=a end
 end
 local function vis(w,on)
  if on then if w.shown==false then w:Show() end elseif w.shown~=false then w:Hide() end
 end
 local function txt(parent,size)
  local q=parent:AddChild(T(CHATFONT or NUMBERFONT,size,""));q:SetColour(.98,.89,.73,1);q:SetClickable(false);return q
 end
 -- One renderer for actual health bars and menu previews. No timer inside a bar.
 local function make(parent,large)
  local root=parent:AddChild(W("NativeHealthBar"));root:SetClickable(false)
  local a={root=root,large=large,edge=box(root,0,0,1,1,.08,.04,.025,.9),bg=box(root,0,0,1,1,.22,.12,.07,.95),tail=box(root,0,0,1,1,.84,.57,.25,.85),fill=box(root,0,0,1,1,.61,.15,.095,1),rim=box(root,0,0,1,1,.86,.64,.34,.7),cap1=box(root,0,0,1,1,.69,.49,.25,1),cap2=box(root,0,0,1,1,.69,.49,.25,1),title=txt(root,large and 27 or 17),text=txt(root,large and 24 or 16)}
  function a:draw(cur,max,name,mode,numbers,dt,kind)
   if not alive(root) then return end
   mode=styles[mode] and mode or cfg.mode;local goal=math.max(0,math.min(1,(tonumber(cur) or 0)/math.max(1,tonumber(max) or 1)))
   local now=GetTime();dt=math.min(.15,math.max(0,tonumber(dt) or .08))
   if self.goal==nil or self.entityName~=name then self.hp=goal;self.trail=goal;self.goal=goal;self.entityName=name end
   if goal<self.goal then self.trail=math.max(self.trail,self.hp,self.goal);self.hold=now+.25 elseif goal>self.goal then self.trail=goal end
   self.goal=goal
   if mode=="classic" then self.hp=goal;self.trail=goal else
    self.hp=self.hp+(goal-self.hp)*math.min(1,dt*14)
    if now>=(self.hold or 0) then self.trail=self.trail+(goal-self.trail)*math.min(1,dt*5) end
    if math.abs(self.hp-goal)<.001 then self.hp=goal end
    if math.abs(self.trail-goal)<.001 then self.trail=goal end
   end
   self.trail=math.max(self.hp,self.trail)
   local big=self.large;local epic=mode=="epic" and big
   local width=big and (mode=="classic" and 290 or mode=="native" and 390 or 490) or (mode=="classic" and 84 or mode=="native" and 110 or 120)
   local h=big and (mode=="classic" and 8 or mode=="native" and 13 or 19) or (mode=="classic" and 6 or mode=="native" and 9 or 10)
   local y=big and -9 or 0
   setrect(self.edge,0,y,width+(mode=="classic" and 2 or 6),h+(mode=="classic" and 2 or 6))
   setrect(self.bg,0,y,width,h)
   setrect(self.tail,-width/2+width*self.trail/2,y,width*self.trail,h)
   setrect(self.fill,-width/2+width*self.hp/2,y,width*self.hp,h)
   local r,g,b=.66,.17,.10
   if mode=="classic" then r,g,b=.78-.43*goal,.20+.48*goal,.15
   elseif kind==1 then r,g,b=.29,.49,.68 elseif kind==2 then r,g,b=.37,.58,.29 elseif kind==3 then r,g,b=.59,.53,.42 elseif goal<.25 then r,g,b=.85,.12,.08 end
   tint(self.fill,r,g,b,1)
   tint(self.edge,mode=="classic" and .06 or .23,mode=="classic" and .04 or .13,.055,.94)
   setrect(self.rim,0,y+h/2-1,width,1.5)
   setrect(self.cap1,-width/2-2,y,epic and 8 or 4,h+10);setrect(self.cap2,width/2+2,y,epic and 8 or 4,h+10)
   vis(self.rim,mode~="classic");vis(self.cap1,mode~="classic");vis(self.cap2,mode~="classic");vis(self.tail,mode~="classic" and self.trail>self.hp+.001);vis(self.fill,self.hp>0)
   local title=big and tostring(name or "") or "";if self.lastTitle~=title then self.title:SetString(title);self.lastTitle=title end
   local label=numbers and (math.floor(cur+.5).." / "..math.floor(max+.5)) or "";if self.lastText~=label then self.text:SetString(label);self.lastText=label end
   if self.layout~=mode then
    self.layout=mode;self.title:SetPosition(0,epic and 25 or 18,0);self.text:SetPosition(0,big and -32 or h/2+11,0)
   end
   vis(self.title,big and title~="");vis(self.text,numbers)
  end
  return a
 end
 rawset(_G,"MQ4_HP_RENDER",make)
 -- Optional host-side display only. Reads local entity health; no remote code,
 -- no gameplay changes, no extra task when disabled.
 local root,task,bars,targets,nextscan
 local function clear()
  if task then task:Cancel();task=nil end
  if alive(root) then root:Kill() end
  root=nil;bars={};targets={};nextscan=0
 end
 function cfg:dispose() clear() end
 function cfg:sync()
  if not self.mobs or not TheWorld or not TheWorld.ismastersim then clear();return end
  if task then return end
  local c=p.HUD and p.HUD.controls;if not c then return end
  root=c:AddChild(W("QoLLocalHealth"));root:SetClickable(false);bars={};targets={};nextscan=0
  local function render()
   if ThePlayer~=p or p._mq26hp~=cfg or not p:IsValid() or not alive(root) then clear();return end
   local legacy=c.hpb
   if (alive(legacy) and type(legacy.OnUpdate)=="function" and p._hd) or TheFrontEnd:GetActiveScreen()~=p.HUD or p:HasTag("playerghost") then if root.shown~=false then root:Hide() end;return end
   if root.shown==false then root:Show() end
   local now=GetTime()
   if now>=nextscan then
    nextscan=now+.65;local x,y,z=p.Transform:GetWorldPosition();local rows={}
    for _,e in ipairs(TheSim:FindEntities(x,y,z,18,{"_combat"},{"INLIMBO","NOCLICK","player"})) do
     local h=e.components and e.components.health
     if e:IsValid() and h and not h:IsDead() and h.maxhealth>0 then rows[#rows+1]={e=e,d=p:GetDistanceSqToInst(e)} end
    end
    table.sort(rows,function(a,b) return a.d<b.d end);targets={}
    for j=1,math.min(cfg.limit,#rows) do targets[j]=rows[j].e end
   end
   local pos=root:GetWorldPosition();local sc=root:GetWorldScale().x
   if not sc or math.abs(sc)<.001 then return end
   local sw,sh=TheSim:GetScreenSize()
   for j=1,cfg.limit do
    local e=targets[j];local b=bars[j];local h=e and e:IsValid() and e.components and e.components.health
    local show=h and not h:IsDead() and h.maxhealth>0
    if show and cfg.mode=="epic" and e:HasTag("epic") and p._mq4 and p._mq4.boss and p._mq4.boss.id==tostring(e.GUID) then show=false end
    if show then
     local x,y,z=e.Transform:GetWorldPosition();local lift=3
     if e:HasTag("epic") and e.GetPhysicsRadius then local ok,v=pcall(e.GetPhysicsRadius,e,0);if ok and type(v)=="number" then lift=math.max(3,math.min(5.5,2.1+v)) end end
     local sx,sy=TheSim:GetScreenPos(x,y+lift,z);show=sx and sy and sx>=0 and sy>=0 and sx<=sw and sy<=sh
     if show then
      if not b then b=make(root,false);bars[j]=b end
      if b.entity~=e then b.entity=e;b.goal=nil end
      b.root:SetPosition((sx-pos.x)/sc,(sy-pos.y)/sc,0)
      b:draw(h.currenthealth,h.maxhealth,e.prefab,cfg.mode,cfg.numbers,.12,4);vis(b.root,true)
     end
    end
    if not show and b then vis(b.root,false) end
   end
  end
  task=p:DoPeriodicTask(.12,function() local ok,e=pcall(render);if not ok then clear();local d=rawget(_G,"MQ4_DIAG_ERROR");if d then d(p,"hpvisual",e) end;Networking_SystemMessage("QoL HP: "..tostring(e)) end end,0)
 end
 if cfg.mobs then cfg:sync() end
 return cfg
end
