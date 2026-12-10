-- QoL Comfort R25. Independent local implementations of features inspired by starvedsteve's MIT-licensed clipboard.
return function(key,on)
 local p=ThePlayer;if not p or not p.HUD then return end
 local R=p._mqComfort or {};p._mqComfort=R
 local old=R[key]
 if old then if old.task then old.task:Cancel() end;if old.cleanup then pcall(old.cleanup) end;if old.root and old.root.inst:IsValid() then old.root:Kill() end;R[key]=nil;p["_mq4comfort_"..key]=nil end
 if not on then return end
 local W=require("widgets/widget");local B=require("widgets/imagebutton");local T=require("widgets/text")
 local S={};R[key]=S
 local function msg(m) Networking_SystemMessage("QoL: "..m) end
 local function hud() return ThePlayer==p and TheFrontEnd:GetActiveScreen()==p.HUD and not rawget(_G,"MW_BP_SCREEN") and not p:HasTag("playerghost") end
 local function inventory() return p.replica and p.replica.inventory end
 local function allow()
  if not hud() or p._mqpause then return false end
  local q=p.components and p.components.playercontroller
  local i=inventory()
  if not q or not i or not q:IsEnabled() or q:IsBusy() or q:IsDoingOrWorking() or q.placer or q.deployplacer or i:GetActiveItem() or p:GetBufferedAction() then return false end
  local f=rawget(_G,"MQ4_ENGINE_CLAIM");return not f or f(p,key)
 end
 local function find(fn,includeEquipped)
  local i=inventory();if not i then return end
  local bag=i:GetOverflowContainer()
  for _,items in ipairs({i:GetItems() or {},bag and bag:GetItems() or {},includeEquipped and i:GetEquips() or {}}) do
   local best
   for slot,e in pairs(items) do if e and e:IsValid() and fn(e) and (not best or (type(slot)=="number" and slot>best.slot)) then best={item=e,slot=type(slot)=="number" and slot or 0} end end
   if best then return best.item end
  end
 end
 local function label(w,x,y,n,s)
  local t=w:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,n,s));t:SetPosition(x,y,0);t:SetClickable(false);t:SetColour(.97,.88,.70,1);return t
 end
 local function panel(x,y,width,height)
  local root=p.HUD:AddChild(W("ComfortAnchor_"..key));S.root=root;root:SetHAnchor(ANCHOR_RIGHT);root:SetVAnchor(ANCHOR_BOTTOM);root:SetPosition(0,0,0)
  local w=root:AddChild(W("Comfort_"..key));S.w=w;w:SetPosition(x,y,0);w.MW_bs=.84;w:SetScale(.84,.84,.84);w._mq4present=true
  local slot="_mq4comfort_"..key;p[slot]=w
  local theme=rawget(_G,"MQ4_THEME_CARD");if theme then theme(w,0,0,width,height) end
  local restore=rawget(_G,"MQ4_HUD_RESTORE");if restore then restore(p,slot,w) end
  return w
 end
 local function show(v)
  if not S.w then return end
  S.w._mq4present=not not v
  local f=rawget(_G,"MQ4_HUD_VISIBLE");if f then f(p,S.w,v) elseif v then S.w:Show() else S.w:Hide() end
 end
 local function button(w,x,y,width,s,fn)
  local b=(rawget(_G,"MQ4_NATIVE_BUTTON") and MQ4_NATIVE_BUTTON(w) or w:AddChild(B("images/global.xml","square.tex","square.tex","square.tex")));b:SetPosition(x,y,0);b.image:ScaleToSize(width,48);b.image:SetTint(.53,.35,.17,.48);if b.SetFocusScale then b:SetFocusScale(1,1,1) end
  local t=label(b,0,0,25,s);if t.SetRegionSize then t:SetRegionSize(width-8,34);t:SetHAlign(ANCHOR_MIDDLE) end;b:SetOnClick(function() if hud() then local ok,e=pcall(fn);if not ok then msg(tostring(e)) end end end);return b,t
 end
 local function set(t,s) if S.last~=s then S.last=s;t:SetString(s) end end
 local function tick(dt,fn)
  S.task=p:DoPeriodicTask(dt,function()
   if ThePlayer~=p or R[key]~=S then S.task:Cancel();S.task=nil;return end
   local d=rawget(_G,"MQ4_DIAG_TICK");if d then d(p,key) end
   local ok,e=pcall(fn);if not ok then S.task:Cancel();S.task=nil;local r=rawget(_G,"MQ4_DIAG_ERROR");if r then r(p,key,e) end;msg(key..": "..tostring(e));show(false) end
  end,0)
 end
 if key=="rotate" then
  if p._rt then pcall(p._rt.Cancel,p._rt);p._rt=nil end
  for _,v in ipairs(p._rot or {}) do if v.inst and v.inst:IsValid() then v:Kill() end end;p._rot=nil
  local w=panel(-158,158,218,58)
  button(w,-60,0,96,"‹",function() TheCamera:SetHeadingTarget(TheCamera:GetHeadingTarget()+45) end)
  button(w,60,0,96,"›",function() TheCamera:SetHeadingTarget(TheCamera:GetHeadingTarget()-45) end)
 elseif key=="swap" then
  if p._qb and p._qb.inst and p._qb.inst:IsValid() then p._qb:Kill() end;p._qb=nil
  local w=panel(-158,214,218,58);local _,t=button(w,0,0,208,"Экипировка",function()
   if not allow() then return end
   local e=S.item;if e and e:IsValid() then inventory():UseItemFromInvTile(e) end
  end)
  tick(.65,function()
   local i=inventory();local h=i and i:GetEquippedItem(EQUIPSLOTS.HANDS)
   S.item=find(function(e) local q=e.replica.equippable;return e~=h and q and q:EquipSlot()==EQUIPSLOTS.HANDS and not q:IsRestricted(p) end)
   show(S.item~=nil);if S.item then local n=S.item:GetDisplayName() or S.item.prefab;set(t,n) end
  end)
 elseif key=="season" then
  local w=panel(-166,430,250,66);local t=label(w,0,12,24,"");local u=label(w,0,-15,21,"")
  local names={autumn="Осень",winter="Зима",spring="Весна",summer="Лето"};local moons={new="Новолуние",quarter="Четверть",half="Половина",threequarter="3/4",full="Полнолуние"}
  tick(2,function()
   local q=TheWorld.state;local a=(names[q.season] or tostring(q.season)).." • "..tostring(q.cycles+1).." д."
   local b=(moons[q.moonphase] or "Луна: —").." • "..tostring(q.remainingdaysinseason or "?").." д."
   if S.a~=a then t:SetString(a);S.a=a end;if S.b~=b then u:SetString(b);S.b=b end
  end)
 elseif key=="temperature" then
  local rr=p.HUD.controls and p.HUD.controls.right_root;if rr then if rr.ta then rr.ta:Cancel();rr.ta=nil end;if rr.tt and rr.tt.inst and rr.tt.inst:IsValid() then rr.tt:Kill();rr.tt=nil end end
  local w=panel(-98,490,126,52);local t=label(w,0,0,28,"—°")
  tick(1,function()
   local value
   local ok,v=pcall(function() return p:GetTemperature() end);if ok and type(v)=="number" then value=v end
   if not value then ok,v=pcall(function() local c=p.player_classified.currenttemperature;return type(c)=="number" and c or c:value() end);if ok and type(v)=="number" then value=v end end
   if not value then ok,v=pcall(function() return p.replica.temperature:GetCurrent() end);if ok and type(v)=="number" then value=v end end
   show(value~=nil);if value then local n=math.floor(value+.5);if S.last~=n then S.last=n;t:SetString(n.."°");if n<=0 then t:SetColour(.55,.78,1,1) elseif n>=70 then t:SetColour(1,.48,.42,1) else t:SetColour(.97,.88,.70,1) end end end
  end)
 elseif key=="wildfire" then
  local seen={}
  tick(2,function()
   if not TheWorld.state.issummer or TheWorld:HasTag("cave") then seen={};return end
   local x,y,z=p.Transform:GetWorldPosition();local nextSeen={};local closest,dist,n=nil,nil,0
   for _,e in ipairs(TheSim:FindEntities(x,y,z,60,{"smolder"},{"INLIMBO","burnt"})) do
    if e:IsValid() then nextSeen[e]=true;if not seen[e] then n=n+1;local d=p:GetDistanceSqToInst(e);if not dist or d<dist then closest,dist=e,d end end end
   end
   seen=nextSeen;if closest then msg("Пожар: "..(closest:GetDisplayName() or closest.prefab).." • "..math.floor(math.sqrt(dist)/4).." тайл. ("..n..")") end
  end)
 elseif key=="watchheal" or key=="watchwarp" or key=="spell" then
  local w=panel(-152,key=="watchwarp" and 330 or key=="watchheal" and 276 or 384,202,56)
  local caption=key=="watchwarp" and "Отступление" or key=="watchheal" and "Часы лечения" or "Заклинания"
  local function matches(e)
   if key=="spell" then local c=e.components and e.components.spellbook;return c and c:CanBeUsedBy(p) end
   return p.prefab=="wanda" and e.prefab==(key=="watchheal" and "pocketwatch_heal" or "pocketwatch_warp") and e:HasTag("pocketwatch_inactive")
  end
  button(w,0,0,192,caption,function()
   local e=find(matches,true);if not e or not allow() then return end
   if key=="spell" then
    if p.HUD:IsSpellWheelOpen() then p.HUD:CloseSpellWheel() else e.components.spellbook:OpenSpellBook(p) end
   else inventory():UseItemFromInvTile(e) end
  end)
  tick(.7,function() show(find(matches,true)~=nil) end)
 elseif key=="transfer" then
  local slot=require("widgets/invslot");local orig=slot.OnTouchEnd;local start=slot.OnTouchStart
  if type(orig)~="function" or type(start)~="function" then R[key]=nil;error("InvSlot touch API unavailable") end
  rawset(_G,"MW_MODE",false);if p._mwt then p._mwt:Cancel();p._mwt=nil end;for _,v in ipairs(p._mw or {}) do if v.inst and v.inst:IsValid() then v:Kill() end end;p._mw=nil
  local w=panel(-158,110,220,58);local t;local b;b,t=button(w,0,0,210,"Перенос: выкл",function() S.armed=not S.armed;set(t,S.armed and "Перенос: вкл" or "Перенос: выкл") end)
  -- Button closure is created before t is assigned; use the stored reference.
  local touches=setmetatable({},{__mode="k"})
  local function num(e) local st=e and e.replica and e.replica.stackable;return e and (st and st:StackSize() or 1) or 0 end
  local begin=function(self,id,x,y,...)
   if R[key]==S and S.armed and hud() and type(x)=="number" and type(y)=="number" then touches[self]={id=id,x=x,y=y,t=GetTime()} else touches[self]=nil end
   return start(self,id,x,y,...)
  end
  local function destination(i,c,it)
   local ov=i:GetOverflowContainer();if c~=i and c~=ov then if not i:IsFull() or (it.replica and it.replica.stackable) then return p,false end;return nil end
   local best,score
   for e in pairs(i:GetOpenContainers() or {}) do
    local q=e.replica and e.replica.container
    if e~=p and e~=(ov and ov.inst) and q and not (q.IsReadOnlyContainer and q:IsReadOnlyContainer()) and not q:IsBusy() and q:CanTakeItemInSlot(it) then
     local n=(e.prefab or ""):find("cookpot",1,true) and 4 or 1
     for _,v in pairs(q:GetItems() or {}) do if v.prefab==it.prefab then n=n+1;break end end
     if not score or n>score then best,score=e,n end
    end
   end
   return best,best and (best.prefab or ""):find("cookpot",1,true)~=nil
  end
  local wrap=function(self,id,x,y,...)
   local a=touches[self];touches[self]=nil
   local tap=a and a.id==id and type(x)=="number" and type(y)=="number" and (x-a.x)^2+(y-a.y)^2<=24^2 and GetTime()-a.t<=.45
   if R[key]==S and S.armed and hud() and tap and self.touchID==id and not S.pending and GetTime()>=(S.next or 0) then
    local i=inventory();local c=self.container;local n=self.num
    if i and c and n and self.tile and self.tile.item and not i:GetActiveItem() and not (p._mqkitchen and (p._mqkitchen.active or p._mqkitchen.options)) then
     local it=c:GetItemInSlot(n)
     if it and it:IsValid() then
      local ok,d,one=pcall(destination,i,c,it)
      if ok and d and d~=c.inst and c.MoveItemFromCountOfSlot and allow() then
       local st=it.replica.stackable;local qty=one and 1 or (st and st:StackSize() or 1)
       local before=num(it);local moved,e=pcall(c.MoveItemFromCountOfSlot,c,n,d,qty)
       if moved then self.touchID=nil;S.next=GetTime()+.45;S.pending={c=c,n=n,prefab=it.prefab,before=before,deadline=GetTime()+5};return true else msg(tostring(e)) end
      end
     end
    end
   end
   return orig(self,id,x,y,...)
  end
  slot.OnTouchStart=begin;slot.OnTouchEnd=wrap;S.cleanup=function() if slot.OnTouchStart==begin then slot.OnTouchStart=start end;if slot.OnTouchEnd==wrap then slot.OnTouchEnd=orig end;S.pending=nil end
  tick(.45,function()
   local i=inventory();local open=false;local bag=i and i:GetOverflowContainer()
   if i then for e in pairs(i:GetOpenContainers() or {}) do if e~=p and e~=(bag and bag.inst) and e.replica and e.replica.container then open=true;break end end end
   if not open then S.armed=false end
   if S.pending then local q=S.pending;local ok,v=pcall(q.c.GetItemInSlot,q.c,q.n);if ok and (not v or v.prefab~=q.prefab or num(v)<q.before) then S.pending=nil elseif GetTime()>=q.deadline then S.pending=nil;S.armed=false;msg("Перенос не подтверждён • режим выключен") end end
   show(open);set(t,S.pending and "Перенос…" or S.armed and "Перенос: вкл" or "Перенос: выкл")
  end)
 else error("Unknown comfort feature "..tostring(key)) end
end
