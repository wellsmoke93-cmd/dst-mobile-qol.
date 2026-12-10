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
 local cfg={version=27,mode="native",numbers=true,mobs=true,boss=true,rev=0,limit=12,status="Ожидание данных",source="—",count=0}
 p._mq26hp=cfg
 local styles={classic=true,native=true,epic=true}
 local function save()
  cfg.rev=cfg.rev+1;cfg.pending=cfg.mode.."|"..(cfg.numbers and "1" or "0").."|"..(cfg.mobs and "1" or "0").."|"..(cfg.boss and "1" or "0")
  if cfg.saving then return end
  local function flush()
   if p._mq26hp~=cfg then cfg.saving=false;return end
   local data=cfg.pending;if not data then cfg.saving=false;return end
   cfg.pending=nil;cfg.saving=true
   TheSim:SetPersistentString("mq4_hp_style_r27",data,false,function(ok)
    if ok==false then Networking_SystemMessage("QoL: не удалось сохранить оформление HP") end
    flush()
   end)
  end
  flush()
 end
 function cfg:set(mode,numbers,mobs,boss)
  if styles[mode] then self.mode=mode end
  if type(numbers)=="boolean" then self.numbers=numbers end
  if type(mobs)=="boolean" then self.mobs=mobs end
  if type(boss)=="boolean" then self.boss=boss end
  if self.sync then self:sync() end
  save()
  if p._mq25refresh then pcall(p._mq25refresh) end
 end
 local function setrect(w,x,y,sx,sy)
  sx=math.max(.1,sx);sy=math.max(.1,sy)
  if w._nx~=x or w._ny~=y then w:SetPosition(x,y,0);w._nx=x;w._ny=y end
  if w._nw~=sx or w._nh~=sy then if w.SetSize then w:SetSize(sx,sy) else w:ScaleToSize(sx,sy) end;w._nw=sx;w._nh=sy end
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
   cur,max=tonumber(cur),tonumber(max);if not cur or not max or max<=0 then root:Hide();return end
   if root.shown==false then root:Show() end
   mode=styles[mode] and mode or cfg.mode;local goal=math.max(0,math.min(1,(tonumber(cur) or 0)/math.max(1,tonumber(max) or 1)))
   local now=GetTime();dt=math.min(.15,math.max(0,tonumber(dt) or .08))
   if self.goal==nil or self.entityName~=name then self.hp=goal;self.trail=goal;self.goal=goal;self.entityName=name;self.hold=nil end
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
 -- One bounded data source for both boss and overhead bars.
 local root,task,bossWidget,bossBar,legacy,legacyWasShown
 local bars,rows,netdata={}, {}, {}
 local lastscan,lastpacket,lastRequest=0,-999,-999
 local remoteEnabled=false
 local tag="Q27:"..tostring(p.GUID or 0)..":"..tostring(math.floor(GetTime()*1000)%1000000)..":"
 local H=ChatHistory
 local hook,oldAdd
 local mini={warg=true,spat=true,leif=true,leif_sparse=true,spiderqueen=true,lordfruitfly=true}
 local function isboss(e) return e:HasTag("epic") or mini[e.prefab]==true end
 local function valid(e) return e and e.IsValid and e:IsValid() end
 local function netid(e)
  local ok,v=pcall(function() return e.Network:GetNetworkID() end)
  return ok and tonumber(v) or nil
 end
 local function restoreLegacy()
  if alive(legacy) and legacyWasShown then legacy:Show() end
  legacy=nil;legacyWasShown=nil
 end
 local function hideBoss()
  if alive(bossWidget) then bossWidget._mq4present=false;if not rawget(_G,"MW_BP_SCREEN") then vis(bossWidget,false) end end
 end
 local function hideAll()
  if alive(root) then vis(root,false) end;hideBoss()
 end
 local function disposeWidgets()
  if task then task:Cancel();task=nil end
  if alive(root) then root:Kill() end
  if alive(bossWidget) then bossWidget:Kill() end
  if p._bHUD==bossWidget then p._bHUD=nil end
  if p._mq4 and p._mq4.boss==bossWidget then p._mq4.boss=nil end
  root=nil;bossWidget=nil;bossBar=nil;bars={};rows={};restoreLegacy()
 end
 local function send(code)
  if not TheNet or not TheNet.SendRemoteExecute then return false end
  local x,y,z=p.Transform:GetWorldPosition()
  return pcall(TheNet.SendRemoteExecute,TheNet,code,x,z)
 end
 local function stopRemote()
  if remoteEnabled then send("local p=ConsoleCommandPlayer();if p and p._mq27HPToken=="..string.format("%q",tag).." then if p._mq27HPTask then p._mq27HPTask:Cancel();p._mq27HPTask=nil end;p._mq27HPToken=nil end") end
  remoteEnabled=false;netdata={};lastpacket=-999
  if H and H.AddToHistory==hook then H.AddToHistory=oldAdd end
  hook=nil;oldAdd=nil
 end
 -- Only explicit opt-in on a private/admin server. No data invented from prefabs.
 function cfg:connect()
  if TheWorld.ismastersim then return end
  if remoteEnabled then stopRemote();self.status="Сервер HP отключён";return end
  local ok,admin=pcall(function() return TheNet:GetIsServerAdmin() end)
  if ok and not admin then self.status="Нужны права администратора";Networking_SystemMessage("QoL HP: "..self.status);return end
  if not H or type(H.AddToHistory)~="function" then self.status="Нет API чата";return end
  oldAdd=H.AddToHistory;local previous=oldAdd
  hook=function(h,t,u,n,nm,msg,...)
   if p._mq26hp==cfg and remoteEnabled and type(msg)=="string" and msg:sub(1,#tag)==tag then
    local now=GetTime();lastpacket=now
    for id,a,b in msg:sub(#tag+1):gmatch("(%d+),(%d+),(%d+)") do netdata[tonumber(id)]={tonumber(a),tonumber(b),now} end
    return
   end
   return previous(h,t,u,n,nm,msg,...)
  end
  H.AddToHistory=hook;remoteEnabled=true;lastRequest=-999;self.status="Запрос данных сервера"
  if not self.mobs and not self.boss then self:set(nil,nil,true,true) else self:sync() end
 end
 local function requestRemote()
  local code=string.format([=[
local p=ConsoleCommandPlayer()
if not p then return end
local token=%q
p._mq27HPUntil=GetTime()+45
if p._mq27HPToken==token and p._mq27HPTask then return end
if p._mq27HPTask then p._mq27HPTask:Cancel() end
p._mq27HPToken=token
local prev,last={},-999
local function run()
 if not p:IsValid() or GetTime()>p._mq27HPUntil then if p._mq27HPTask then p._mq27HPTask:Cancel();p._mq27HPTask=nil end;return end
 local x,y,z=p.Transform:GetWorldPosition()
 local list={}
 for _,e in ipairs(TheSim:FindEntities(x,y,z,30,{"_health"},{"INLIMBO","playerghost","wall","structure","player"})) do
  local h=e.components and e.components.health
  if h and not h:IsDead() and h.maxhealth>0 then list[#list+1]={e=e,h=h,d=p:GetDistanceSqToInst(e)} end
 end
 table.sort(list,function(a,b) return a.d<b.d end)
 local current={};local chunk="";local now=GetTime();local refresh=now-last>=4
 local function emit(s)
  if #chunk+#s>95 then c_announce(token..chunk);chunk="" end
  chunk=chunk..s
 end
 for j=1,math.min(12,#list) do local q=list[j];local id=q.e.Network and q.e.Network:GetNetworkID()
  if id then local v=math.floor(q.h.currenthealth+.5)..","..math.floor(q.h.maxhealth+.5);current[id]=v;if refresh or prev[id]~=v then emit(id..","..v..";") end end
 end
 for id in pairs(prev) do if not current[id] then emit(id..",0,0;") end end
 if chunk~="" or refresh then c_announce(token..chunk) end
 if refresh then last=now end;prev=current
end
p._mq27HPTask=p:DoPeriodicTask(.65,function() local ok=pcall(run);if not ok and p._mq27HPTask then p._mq27HPTask:Cancel();p._mq27HPTask=nil end end,0)
]=],tag)
  local ok=send(code);lastRequest=GetTime();if not ok then cfg.status="Запрос сервера не отправлен" end
 end
 local function health(e,now)
  local h=e.components and e.components.health
  if h and type(h.currenthealth)=="number" and type(h.maxhealth)=="number" and h.maxhealth>0 then
   if h:IsDead() then return end;return h.currenthealth,h.maxhealth,"Локально"
  end
  local id=netid(e)
  local d=id and netdata[id]
  if d and now-d[3]<7 then if d[2]>0 and d[1]>0 then return d[1],d[2],"Сервер" end;return end
  local old=id and p._hd and p._hd[id]
  if old and old[1] and old[1]>0 and old[2] and old[3] and old[3]>0 and old[4] and now-old[4]<7 then return old[2],old[3],"HPB" end
 end
 local function scale(w)
  local ok,v=pcall(function() return w:GetWorldScale().x end)
  if ok and type(v)=="number" and math.abs(v)>.001 then return v end
  local v=w:GetScale();return v and v.x or 1
 end
 local function makeBoss()
  if alive(bossWidget) then return end
  bossWidget=p.HUD:AddChild(W("QoLBossHP"));bossWidget:SetHAnchor(ANCHOR_MIDDLE);bossWidget:SetVAnchor(ANCHOR_BOTTOM);bossWidget:SetPosition(0,200,0);bossWidget:SetClickable(false);bossWidget.MW_bs=.84;bossWidget:SetScale(.84,.84,.84)
  p._bHUD=bossWidget;p._mq4=p._mq4 or {};p._mq4.boss=bossWidget;bossWidget._mq4present=false
  bossBar=make(bossWidget,true);bossWidget:Hide()
  local restore=rawget(_G,"MQ4_HUD_RESTORE");if restore then pcall(restore,p,"_bHUD",bossWidget) end
 end
 local function scan(now)
  for id,d in pairs(netdata) do if now-d[3]>=7 then netdata[id]=nil end end
  local x,y,z=p.Transform:GetWorldPosition();local list={};local best,score;local visibleCount=0;local source
  for _,e in ipairs(TheSim:FindEntities(x,y,z,30,{"_health"},{"INLIMBO","playerghost","wall","structure","player"})) do
   if valid(e) and e~=p then
    local a,b,src=health(e,now)
    if a and a>0 and b and b>0 then
     local d=p:GetDistanceSqToInst(e);local q={e=e,a=a,b=b,d=d,src=src,boss=isboss(e)}
     source=source or src;visibleCount=visibleCount+1
     if d<=18*18 then list[#list+1]=q end
     if q.boss then
      local pri=d;local c=p.replica and p.replica.combat
      if c and c.GetTarget then local ok,t=pcall(c.GetTarget,c);if ok and t==e then pri=pri-1000 end end
      if not score or pri<score then score=pri;best=q end
     end
    end
   end
  end
  table.sort(list,function(a,b) return a.d<b.d end);rows=list;cfg.best=best;cfg.count=visibleCount;cfg.source=source or (TheWorld.ismastersim and "Локально" or remoteEnabled and "Сервер" or "—")
  cfg.status=visibleCount>0 and ("HP получены: "..visibleCount) or TheWorld.ismastersim and "Нет существ с HP рядом" or remoteEnabled and (now-lastpacket<7 and "Сервер подключён • нет целей" or "Нет ответа сервера HP") or "Нет данных • подключи сервер HP"
 end
 local function render()
  if ThePlayer~=p or p._mq26hp~=cfg or not p:IsValid() then cfg:dispose();return end
  if not p.HUD or not p.HUD.controls then hideAll();return end
  local edit=rawget(_G,"MW_BP_SCREEN")
  if TheFrontEnd:GetActiveScreen()~=p.HUD or p:HasTag("playerghost") then if alive(root) then root:Hide() end;if not edit then hideBoss() end;return end
  local now=GetTime()
  if remoteEnabled and now-lastRequest>25 then requestRemote() end
  if now-lastscan>=.45 then lastscan=now;scan(now) end
  local c=p.HUD.controls
  if alive(c.hpb) and c.hpb~=legacy then restoreLegacy();legacy=c.hpb;legacyWasShown=legacy.shown~=false end
  if alive(legacy) and legacy.shown~=false and cfg.count>0 then legacy:Hide() end
  local best=cfg.best
  if cfg.boss and best and valid(best.e) then
   local a,b=health(best.e,now)
   if a and a>0 and b then
    makeBoss()
    if bossBar.entity~=best.e then bossBar.entity=best.e;bossBar.goal=nil end
    bossWidget.id=tostring(best.e.GUID);bossWidget._mq4present=true
    local n=best.e:GetDisplayName() or best.e.prefab
    bossBar:draw(a,b,n,cfg.mode,cfg.numbers,.12,4);vis(bossWidget,true)
   else hideBoss() end
  else hideBoss() end
  if not cfg.mobs then if alive(root) then root:Hide() end;return end
  if not alive(root) then root=c:AddChild(W("QoLOverheadHP"));root:SetClickable(false);bars={} end
  vis(root,true)
  local pos=root:GetWorldPosition();local sc=scale(root);local sw,sh=TheSim:GetScreenSize();local slot=0
  if math.abs(sc)<.001 then return end
  for _,q in ipairs(rows) do
   local e=q.e
   if slot>=cfg.limit then break end
   if valid(e) and not (cfg.boss and cfg.mode=="epic" and best and best.e==e and alive(bossWidget) and bossWidget.shown~=false) then
    local a,b=health(e,now)
    if a and a>0 and b then
     local x,y,z=e.Transform:GetWorldPosition();local lift=q.boss and 4 or 2.8
     local sx,sy=TheSim:GetScreenPos(x,y+lift,z)
     if sx and sy and sx>=0 and sy>=0 and sx<=sw and sy<=sh then
      slot=slot+1;local bar=bars[slot];if not bar then bar=make(root,false);bars[slot]=bar end
      if bar.entity~=e then bar.entity=e;bar.goal=nil end
      bar.root:SetPosition((sx-pos.x)/sc,(sy-pos.y)/sc,0)
      bar:draw(a,b,e.prefab,cfg.mode,cfg.numbers,.12,e:HasTag("hostile") and 4 or 3);vis(bar.root,true)
     end
    end
   end
  end
  for j=slot+1,#bars do vis(bars[j].root,false) end
 end
 function cfg:dispose() stopRemote();disposeWidgets() end
 function cfg:sync()
  if not self.mobs and not self.boss then self:dispose();self.status="HP выключены";self.count=0;return end
  if not self.boss then if alive(bossWidget) then bossWidget:Kill() end;if p._bHUD==bossWidget then p._bHUD=nil end;if p._mq4 and p._mq4.boss==bossWidget then p._mq4.boss=nil end;bossWidget=nil;bossBar=nil end
  if self.boss then makeBoss() end
  lastscan=-999
  if task then return end
  task=p:DoPeriodicTask(.12,function()
   local ok,e=pcall(render)
   if not ok then cfg.status="Ошибка HP: "..tostring(e);cfg:dispose();local d=rawget(_G,"MQ4_DIAG_ERROR");if d then d(p,"hpvisual",e) end;Networking_SystemMessage("QoL: "..cfg.status) end
  end,0)
 end
 function cfg:connected() return remoteEnabled end
 function cfg:inspect()
  if not self.mobs and not self.boss then self.status="HP выключены";self.count=0;return end
  if remoteEnabled and GetTime()-lastRequest>25 then requestRemote() end
  local ok,e=pcall(scan,GetTime());if not ok then self.status="Ошибка источника: "..tostring(e) end
 end
 function cfg:retry() self:sync();self:inspect() end
 function cfg:setBoss(on) self:set(nil,nil,nil,on==true) end
 function cfg:diagnose() self:inspect();Networking_SystemMessage("QoL HP: "..self.status.." | "..self.source.." | целей "..self.count.." | master="..tostring(TheWorld.ismastersim).." | remote="..tostring(remoteEnabled)) end
 TheSim:GetPersistentString("mq4_hp_style_r27",function(ok,data)
  if ThePlayer~=p or p._mq26hp~=cfg or cfg.rev~=0 then return end
  if ok and data then local m,n,a,b=data:match("^(%a+)|([01])|([01])|([01])$");if styles[m] then cfg.mode=m;cfg.numbers=n=="1";cfg.mobs=a=="1";cfg.boss=b=="1" end end
  cfg:sync();if p._mq25refresh then pcall(p._mq25refresh) end
 end)
 cfg:sync()
 return cfg
end
