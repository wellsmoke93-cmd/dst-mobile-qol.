-- QoL R22: navigation, follow, build and inspect. No server writes, teleports or permanent per-frame work.
return function(key,on)
 local p=ThePlayer
 if not p or not p.HUD or not p:IsValid() then return end
 local W=require("widgets/widget")
 local B=require("widgets/imagebutton")
 local T=require("widgets/text")
 local I=require("widgets/image")
 local S=p._mq22 or {};p._mq22=S
 local function valid(e) return e and e.IsValid and e:IsValid() end
 local function wvalid(w) return w and valid(w.inst) end
 local function say(m) Networking_SystemMessage("QoL: "..m) end
 local function pc() return p.components and p.components.playercontroller end
 local function playing() return ThePlayer==p and valid(p) and TheFrontEnd:GetActiveScreen()==p.HUD and not rawget(_G,"MW_BP_SCREEN") and not p:HasTag("playerghost") end
 local function title(e) return tostring(e and (e.GetDisplayName and e:GetDisplayName() or STRINGS.NAMES[(e.prefab or ""):upper()] or e.prefab) or "—") end
 local function text(w,s,x,y,n)
  local t=w:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,n or 24,s));t:SetPosition(x,y,0);t:SetColour(.97,.88,.70,1);t:SetClickable(false);return t
 end
 local function button(w,s,x,y,a,b,fn)
  local q=(rawget(_G,"MQ4_NATIVE_BUTTON") and MQ4_NATIVE_BUTTON(w) or w:AddChild(B("images/global.xml","square.tex","square.tex","square.tex")))
  q:SetPosition(x,y,0);q.image:ScaleToSize(a,b);q.image:SetTint(.53,.35,.17,.58)
  if q.SetFocusScale then q:SetFocusScale(1,1,1) end
  local t=text(q,s,0,0,23);q:SetOnClick(fn);return t,q
 end
 local function panel(k,y,art,label,fn)
  local slot="_mq4extra_"..k
  local root=p.HUD:AddChild(W("MQ22_"..k.."Anchor"));root:SetHAnchor(ANCHOR_RIGHT);root:SetVAnchor(ANCHOR_BOTTOM);root:SetPosition(0,0,0)
  local w=root:AddChild(W("MQ22_"..k));w:SetPosition(-165,y,0);w.MW_bs=.84;w:SetScale(.84,.84,.84);w._mq4present=true;p[slot]=w
  local theme=rawget(_G,"MQ4_THEME_CARD");if theme then pcall(theme,w,0,0,266,72) end
  local line=text(w,label,15,13,24);local sub=text(w,"",15,-14,20)
  if sub.SetRegionSize then sub:SetRegionSize(215,29) end
  local _,q=button(w,"",-105,0,44,54,function() if playing() then fn() end end)
  local bind=rawget(_G,"MQ4_ICON_BIND");if bind then pcall(bind,q,art,0,0,35) else text(q,"•",0,0,28) end
  local restore=rawget(_G,"MQ4_HUD_RESTORE");if restore then restore(p,slot,w) end
  local o={root=root,w=w,line=line,sub=sub,slot=slot}
  function o:status(msg) if self.last~=msg and wvalid(self.sub) then self.last=msg;self.sub:SetString(msg) end end
  return o
 end
 local function distance(e,x,z)
  local a,_,b=e.Transform:GetWorldPosition();return math.sqrt((a-x)^2+(b-z)^2)
 end
 local function land(x,z)
  local map=TheWorld and TheWorld.Map
  if not map or not map.IsPassableAtPoint then return false end
  local ok,v=pcall(map.IsPassableAtPoint,map,x,0,z)
  if not ok or not v then return false end
  if map.IsOceanAtPoint and map:IsOceanAtPoint(x,0,z) then return false end
  return true
 end
 local function userinput(c)
  for _,control in pairs({CONTROL_MOVE_UP,CONTROL_MOVE_DOWN,CONTROL_MOVE_LEFT,CONTROL_MOVE_RIGHT,CONTROL_ATTACK,CONTROL_ACTION,CONTROL_CONTROLLER_ATTACK,CONTROL_CONTROLLER_ACTION,CONTROL_CANCEL}) do
   if TheInput:IsControlPressed(control) then return true end
   if TheInput.GetAnalogControlValue and (control==CONTROL_MOVE_UP or control==CONTROL_MOVE_DOWN or control==CONTROL_MOVE_LEFT or control==CONTROL_MOVE_RIGHT) then
    local v=TheInput:GetAnalogControlValue(control);if type(v)=="number" and math.abs(v)>.25 then return true end
   end
  end
  if CONTROL_PRIMARY and TheInput:IsControlPressed(CONTROL_PRIMARY) and TheInput.GetHUDEntityUnderMouse and not TheInput:GetHUDEntityUnderMouse() then return true end
  return c.directwalking or c.dragwalking or c.draggingonground
 end
 local function motionconflict()
  local f=p._mq7;local k=p._mqkitchen;local a=p._mq178r
  return p._mqpause or (f and (f.tilling or (f.farmmode or 0)>0 or f.farmoptions)) or (k and (k.active or k.options)) or (a and a.fishing and a.fishing.active and (a.fishing.engaged or a.fishing.line or a.fishing.collect or a.fishing.castdeadline or a.fishing.equipwait or a.fishing.wait))
 end
 local function owned(m,c)
  local act=p:GetBufferedAction()
  return m.act and (act==m.act or (c.locomotor and c.locomotor.bufferedaction==m.act))
 end
 local function stopmotion(msg,manual)
  local m=S.motion;if not m then return end
  S.motion=nil;p._mq22moving=nil
  if m.task then m.task:Cancel();m.task=nil end
  if m.attacked then p:RemoveEventCallback("attacked",m.attacked);m.attacked=nil end
  local c=pc()
  if not manual and c and c.locomotor and owned(m,c) then
   if c.locomotor.Clear then c.locomotor:Clear() end
   if c.locomotor.Stop then c.locomotor:Stop() end
   if p:GetBufferedAction()==m.act then p:ClearBufferedAction() end
  end
  local o=S[m.mode];if o then o:status(msg or "Остановлено");if wvalid(o.line) then o.line:SetColour(.97,.88,.70,1) end end
 end
 S.stopmotion=stopmotion
 local function walk(m,c,x,z)
  if not land(x,z) then return false end
  local act=BufferedAction(p,nil,ACTIONS.WALKTO,nil,Vector3(x,0,z))
  m.act=act;m.wx=x;m.wz=z;m.lastsend=GetTime()
  c:DoAction(act)
  return true
 end
 local function stepgoal(x,z,tx,tz)
  local dx,dz=tx-x,tz-z;local d=math.sqrt(dx*dx+dz*dz)
  if d<.01 then return tx,tz end
  local len=math.min(24,d)
  -- A bounded segment; the native locomotor handles local pathfinding.
  local nx,nz=x+dx/d*len,z+dz/d*len
  if land(nx,nz) then return nx,nz end
  for _,a in ipairs({.45,-.45,.85,-.85}) do
   local cs,sn=math.cos(a),math.sin(a);local u,v=dx/d,dz/d
   nx,nz=x+(u*cs-v*sn)*math.min(12,len),z+(u*sn+v*cs)*math.min(12,len)
   if land(nx,nz) then return nx,nz end
  end
 end
 local function motiontick(m)
  if S.motion~=m then return end
  local c=pc()
  if not playing() or not c or not c.locomotor then stopmotion("Остановлено: меню");return end
  if userinput(c) then stopmotion("Ручное управление",true);return end
  local gate=rawget(_G,"MQ4_ENGINE_ALLOW");if (gate and not gate(p,m.mode)) or motionconflict() or c.placer or c.deployplacer or p:HasTag("attack") then stopmotion("Другое действие");return end
  local combat=p.replica and p.replica.combat
  if combat and combat.GetTarget and combat:GetTarget() then stopmotion("Бой");return end
  if p.GetCurrentPlatform and p:GetCurrentPlatform() then stopmotion("На платформе");return end
  local act=p:GetBufferedAction()
  if act and act~=m.act then stopmotion("Другое действие",true);return end
  local now=GetTime()
  local x,_,z=p.Transform:GetWorldPosition()
  local tx,tz=m.x,m.z
  if m.mode=="follow" then
   local e=m.target
   if not valid(e) or e:HasTag("playerghost") or e:HasTag("INLIMBO") then stopmotion("Цель потеряна");return end
   tx,_,tz=e.Transform:GetWorldPosition()
   if (tx-x)^2+(tz-z)^2>45^2 then stopmotion("Цель слишком далеко");return end
  end
  local d=math.sqrt((tx-x)^2+(tz-z)^2)
  local o=S[m.mode]
  if m.mode=="nav" and d<=1.5 then stopmotion("Прибытие");return end
  if m.mode=="follow" and d<=3.5 then
   if owned(m,c) then c.locomotor:Clear();c.locomotor:Stop();if p:GetBufferedAction()==m.act then p:ClearBufferedAction() end end
   m.act=nil;m.wx=nil;m.wz=nil;m.progress=now;m.px=x;m.pz=z
   o:status("Рядом: "..title(m.target));return
  end
  if not m.px or (x-m.px)^2+(z-m.pz)^2>.7^2 then m.px=x;m.pz=z;m.progress=now end
  if now-(m.progress or now)>5 then stopmotion("Путь перекрыт");return end
  if not c:IsEnabled() or c:IsBusy() or c:IsDoingOrWorking() then return end
  if m.mode=="follow" then local gap=math.max(0,d-3);tx=x+(tx-x)/d*gap;tz=z+(tz-z)/d*gap end
  local reached=m.wx and ((m.wx-x)^2+(m.wz-z)^2<2.1^2)
  local shifted=m.mode=="follow" and m.wx and ((m.wx-tx)^2+(m.wz-tz)^2>4^2)
  if not m.wx or reached or (shifted and now-(m.lastsend or 0)>1.2) or (not owned(m,c) and now-(m.lastsend or 0)>1.2 and not p:HasTag("moving")) then
   local nx,nz=stepgoal(x,z,tx,tz)
   if not nx or not walk(m,c,nx,nz) then stopmotion("Нет сухопутного пути");return end
  end
  o:status((m.mode=="nav" and "Путь: " or "Следую: ")..math.floor(d+.5).." м")
 end
 local function startmotion(mode,x,z,target)
  if not playing() then say("Закрой меню");return end
  local c=pc()
  if not c or not c.locomotor or not c.DoAction or not c.CanLocomote or not c:CanLocomote() or not ACTIONS.WALKTO then say("Нужна локомоция / предсказание движения");return end
  if motionconflict() or c.placer or c.deployplacer or c:IsBusy() or p:GetBufferedAction() then say("Сначала заверши текущее действие");return end
  if p.GetCurrentPlatform and p:GetCurrentPlatform() then say("Навигация только по суше");return end
  if mode=="nav" and not land(x,z) then say("Точка недоступна на суше");return end
  stopmotion("Переключено")
  local m={mode=mode,x=x,z=z,target=target,progress=GetTime()}
  S.motion=m;p._mq22moving=true
  m.attacked=function() if S.motion==m then stopmotion("Получен урон") end end;p:ListenForEvent("attacked",m.attacked)
  S[mode].line:SetColour(.68,.94,.75,1)
  m.task=p:DoPeriodicTask(.25,function()
   local d=rawget(_G,"MQ4_DIAG_TICK");if d then d(p,m.mode) end
   local ok,err=pcall(motiontick,m)
   if not ok then local report=rawget(_G,"MQ4_DIAG_ERROR");if report then report(p,m.mode,err) end;stopmotion("Ошибка");say(tostring(err)) end
  end,.1)
 end
 local function killfeature(k)
  local o=S[k];if not o then return end
  if S.motion and S.motion.mode==k then stopmotion("Выключено") end
  if o.cleanup then pcall(o.cleanup) end
  if o.task then o.task:Cancel() end
  if wvalid(o.root) then o.root:Kill() end
  if p[o.slot]==o.w then p[o.slot]=nil end
  S[k]=nil
 end
 S.killfeature=killfeature
 killfeature(key)
 if not on then return end
 if key=="nav" then
  local ok,Map=pcall(require,"screens/mapscreen")
  if not ok or not Map or not Map.OnBecomeActive then say("Экран карты не поддерживается");return end
  local o
  local function openmap()
   if S.motion and S.motion.mode=="nav" then stopmotion("Остановлено");return end
   local c=pc()
   if not c or not c.locomotor or not c.CanLocomote or not c:CanLocomote() then say("Нужна локомоция / предсказание движения");return end
   if c.placer or c.deployplacer or motionconflict() then say("Заверши текущую работу");return end
   local controls=p.HUD.controls
   if not controls or not controls.ToggleMap then say("Карта недоступна");return end
   o.armed=true;controls:ToggleMap();if TheFrontEnd:GetActiveScreen()==p.HUD then o.armed=false;say("Не удалось открыть карту") end
  end
  o=panel(key,260,"compass","Навигация",openmap);S[key]=o;o:status("Открыть карту")
  local original=Map.OnBecomeActive
  local function hook(map,...)
   local ret=original(map,...)
   if ThePlayer~=p or S.nav~=o or not o.armed or (map.owner and map.owner~=p) then return ret end
   o.armed=false
   if not map.minimap or not map.minimap.MapPosToWorldPos then say("Карта этой версии не поддерживается");return ret end
   if wvalid(o.maproot) then o.maproot:Kill() end;if wvalid(o.mapbottom) then o.mapbottom:Kill() end
   if wvalid(map._mq22navroot) then map._mq22navroot:Kill() end
   local root=map:AddChild(W("MQ22MapTarget"));map._mq22navroot=root
   root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_MIDDLE);root:SetScaleMode(SCALEMODE_PROPORTIONAL);root:SetClickable(false)
   local cross=text(root,"+",0,0,36);cross:SetColour(.99,.82,.39,1)
   local bottom=map:AddChild(W("MQ22MapAction"));o.mapbottom=bottom;bottom:SetHAnchor(ANCHOR_MIDDLE);bottom:SetVAnchor(ANCHOR_BOTTOM);bottom:SetScaleMode(SCALEMODE_PROPORTIONAL);bottom:SetPosition(0,95,0)
   text(bottom,"Совмести центр карты с целью",0,36,23)
   button(bottom,"ИДТИ СЮДА",-88,0,166,48,function()
    if TheFrontEnd:GetActiveScreen()~=map or S.nav~=o then return end
    local a,b=map.minimap:MapPosToWorldPos(0,0,0)
    if type(a)~="number" or type(b)~="number" then say("Не удалось прочитать карту");return end
    if not land(a,b) then say("Выбери точку на суше");return end
    TheFrontEnd:PopScreen()
    p:DoTaskInTime(.2,function() if S.nav==o and ThePlayer==p then startmotion("nav",a,b) end end)
   end)
   button(bottom,"ОТМЕНА",88,0,150,48,function() if TheFrontEnd:GetActiveScreen()==map then TheFrontEnd:PopScreen() end end)
   o.maproot=root
   return ret
  end
  Map.OnBecomeActive=hook
  o.cleanup=function() if Map.OnBecomeActive==hook then Map.OnBecomeActive=original end;if wvalid(o.maproot) then o.maproot:Kill() end;if wvalid(o.mapbottom) then o.mapbottom:Kill() end end
 elseif key=="follow" then
  local o
  local function refresh()
   local x,y,z=p.Transform:GetWorldPosition();local rows={}
   for _,e in ipairs(TheSim:FindEntities(x,y,z,24,nil,{"INLIMBO","playerghost","FX","DECOR","NOCLICK","wall","structure"})) do
    if e~=p and valid(e) and (e:HasTag("player") or (e:HasTag("locomotor") and not e:HasTag("hostile") and not e:HasTag("monster") and not e:HasTag("projectile"))) then rows[#rows+1]=e end
   end
   table.sort(rows,function(a,b) local ap,bp=a:HasTag("player"),b:HasTag("player");if ap~=bp then return ap end;return distance(a,x,z)<distance(b,x,z) end)
   o.rows=rows;o.idx=0
   if #rows==0 then o.target=nil;o:status("Нет целей рядом") else o.idx=1;o.target=rows[1];o:status(title(o.target)) end
  end
  o=panel(key,340,"beef_bell","Следование",function()
   if S.motion and S.motion.mode=="follow" then stopmotion("Остановлено");return end
   if not valid(o.target) then refresh();return end
   startmotion("follow",nil,nil,o.target)
  end);S[key]=o;o:status("Выбери цель")
  local _,nextbtn=button(o.w,"›",105,0,34,52,function()
   if not playing() or (S.motion and S.motion.mode=="follow") then return end
   if not o.rows or #o.rows==0 or o.idx>=#o.rows then refresh();return end
   repeat o.idx=o.idx+1 until o.idx>#o.rows or valid(o.rows[o.idx])
   if o.idx>#o.rows then refresh();return end
   o.target=o.rows[o.idx];o:status(title(o.target))
  end)
 elseif key=="build" then
  -- Native alignment when available; older mouse/touch placers get a scoped selected_pos snap.
  local prof=rawget(_G,"Profile")
  local ok,Placer=pcall(require,"components/placer")
  if not ok or not Placer or not Placer.OnUpdate then say("SMART BUILD: placer недоступен");return end
  local native=Placer.GetAxisAlignedPlacementTransform and prof and prof.GetAxisAlignedPlacement and prof.SetAxisAlignedPlacement and prof.GetAxisAlignedPlacementIntervals and prof.SetAxisAlignedPlacementIntervals
  if not native and TheInput:ControllerAttached() then say("SMART BUILD: сетка этой версии контроллера не поддерживается");return end
  local old,oldinterval
  if native then old=prof:GetAxisAlignedPlacement();oldinterval=prof:GetAxisAlignedPlacementIntervals() end
  local o;local steps={1,2,4};local idx=1;local enabled=native and old or false
  local original,wrapper
  local function apply(v)
   enabled=v
   if native then
    prof:SetAxisAlignedPlacement(v)
    if v then prof:SetAxisAlignedPlacementIntervals(steps[idx]) end
    local c=pc()
    if c then for _,e in pairs({c.placer,c.deployplacer}) do local q=valid(e) and e.components and e.components.placer;if q and q.axisalignedplacementallowedbyitem then q.axisalignedplacement=v;if v and not q.axisalignedhelpers and q.InitializeAxisAlignedHelpers then q:InitializeAxisAlignedHelpers() end end end end
   end
   if o then o:status(v and ("Шаг: "..tostring(1/steps[idx]).." м") or "Выключено") end
  end
  o=panel(key,420,"wall_stone_item","Стройка",function() apply(not enabled) end);S[key]=o
  button(o.w,"›",105,0,34,52,function() if not playing() then return end;idx=idx%#steps+1;apply(true) end)
  if native then
   for i,n in ipairs(steps) do if n==oldinterval then idx=i end end
   o:status(enabled and ("Шаг: "..tostring(1/steps[idx]).." м") or "Включить сетку")
  else
   original=Placer.OnUpdate
   wrapper=function(self,dt,...)
    -- Only touch ordinary ground placement. Keep vanilla walls/boats/turf/special placement unchanged.
    if ThePlayer~=p or S.build~=o or not enabled or TheInput:ControllerAttached() or self.builder~=p or self.selected_pos or self.snap_to_tile or self.snap_to_meters or self.snaptogrid or self.snap_to_boat_edge or self.snap_to_half_tile or self.rotate_from_boat_center or self.override_build_point_fn or self.override_testfn then
     return original(self,dt,...)
    end
    local pt=TheInput:GetWorldPosition()
    if not pt or not land(pt.x,pt.z) then return original(self,dt,...) end
    local step=1/steps[idx]
    local x,z=math.floor(pt.x/step+.5)*step,math.floor(pt.z/step+.5)*step
    if not land(x,z) then return original(self,dt,...) end
    local snap=Vector3(x,pt.y or 0,z);self.selected_pos=snap
    local ok,res=pcall(original,self,dt,...)
    if self.selected_pos==snap then self.selected_pos=nil end
    if not ok then enabled=false;o:status("Сетка отключена");say(tostring(res));return end
    return res
   end
   Placer.OnUpdate=wrapper;o:status("Включить привязку")
  end
  o.cleanup=function()
   if native then apply(old);prof:SetAxisAlignedPlacementIntervals(oldinterval)
   elseif Placer.OnUpdate==wrapper then Placer.OnUpdate=original end
  end
 elseif key=="inspect" then
  local o
  local function duration(sec)
   if type(sec)~="number" or sec~=sec then return "—" end
   sec=math.max(0,math.ceil(sec));return string.format("%d:%02d",math.floor(sec/60),sec%60)
  end
  local function get(e,c,m,...)
   local q=e.components and e.components[c];if not q or type(q[m])~="function" then return nil end
   local ok,v=pcall(q[m],q,...);if ok then return v end
  end
  local function perishrate(e,per)
   local owner=e.components.inventoryitem and e.components.inventoryitem.owner or nil
   if not owner and e.components.occupier and e.components.occupier.GetOwner then owner=e.components.occupier:GetOwner() end
   local pos=(owner or e):GetPosition()
   local function has(v,tag) return v and v:HasTag(tag) end
   local temp
   if has(owner,"pocketdimension_container") then temp=TheWorld.state.temperature
   elseif GetTemperatureAtXZ then temp=GetTemperatureAtXZ(pos.x,pos.z) end
   if type(temp)~="number" or type(per.localPerishMultiplyer)~="number" then return nil end
   local m=1
   if owner then
    local preserver=owner.components and owner.components.preserver
    if preserver and preserver.GetPerishRateMultiplier then m=preserver:GetPerishRateMultiplier(e) or 1
    elseif has(owner,"fridge") then m=has(e,"frozen") and not has(owner,"nocool") and not has(owner,"lowcool") and TUNING.PERISH_COLD_FROZEN_MULT or TUNING.PERISH_FRIDGE_MULT
    elseif has(owner,"foodpreserver") then m=TUNING.PERISH_FOOD_PRESERVER_MULT
    elseif has(owner,"cage") and has(e,"small_livestock") then m=TUNING.PERISH_CAGE_MULT end
    if has(owner,"spoiler") then m=m*TUNING.PERISH_GROUND_MULT end
   else
    if TheWorld.state.isacidraining then return nil end
    m=TUNING.PERISH_GROUND_MULT
   end
   if e:GetIsWet() and not per.ignorewentness then m=m*TUNING.PERISH_WET_MULT end
   if temp<0 then m=m*(has(e,"frozen") and not per.frozenfiremult and TUNING.PERISH_COLD_FROZEN_MULT or TUNING.PERISH_WINTER_MULT) end
   if per.frozenfiremult then m=m*TUNING.PERISH_FROZEN_FIRE_MULT end
   if temp>TUNING.OVERHEAT_TEMP then m=m*TUNING.PERISH_SUMMER_MULT end
   return m*per.localPerishMultiplyer*TUNING.PERISH_GLOBAL_MULT
  end
  local function describe(e)
   if not valid(e) then return {} end
   local out={};local c=e.components or {};local ii=e.replica and e.replica.inventoryitem;local cl=ii and ii.classified
   local per=c.perishable
   if per and type(per.perishremainingtime)=="number" then
    local pct=get(e,"perishable","GetPercent")
    if type(pct)=="number" then out[#out+1]="Свежесть: "..math.floor(pct*100+.5).."%" end
    if per.IsPerishing and not per:IsPerishing() then out[#out+1]="Порча приостановлена"
    else
     -- Remaining base spoilage units are exact, wall time depends on conditions.
     local ok,rate=pcall(perishrate,e,per)
     if ok and type(rate)=="number" and rate>0 then out[#out+1]="До порчи: ≈"..duration(per.perishremainingtime/rate)
     elseif ok and rate==0 then out[#out+1]="Порча не идёт"
     else out[#out+1]="Запас свежести: "..duration(per.perishremainingtime).." (баз.)" end
    end
   elseif cl and cl.perish then
    local v=cl.perish:value()
    if type(v)=="number" and v>=0 and v<=62 then out[#out+1]="Свежесть: ≈"..math.floor(v*100/62+.5).."%" end
   end
   local finite=c.finiteuses
   if finite and type(finite.current)=="number" and type(finite.total)=="number" then out[#out+1]="Использ.: "..math.floor(finite.current).." / "..math.floor(finite.total)
   elseif cl and cl.percentused then local v=cl.percentused:value();if type(v)=="number" and v>=0 and v<=100 then out[#out+1]="Прочность: "..v.."%" end end
   if c.armor and type(c.armor.condition)=="number" then out[#out+1]="Броня: "..math.floor(c.armor.condition)..(type(c.armor.maxcondition)=="number" and ("/"..math.floor(c.armor.maxcondition)) or "") end
   if c.weapon and type(c.weapon.damage)=="number" then out[#out+1]="Баз. урон: "..c.weapon.damage end
   if c.planardamage and type(c.planardamage.basedamage)=="number" then out[#out+1]="Планарный: "..c.planardamage.basedamage end
   local pick=c.pickable
   if pick then
    if pick.canbepicked then out[#out+1]="Готово к сбору"
    elseif pick.paused then out[#out+1]="Рост приостановлен"
    elseif type(pick.targettime)=="number" then out[#out+1]="Рост: "..duration(pick.targettime-GetTime())
    elseif pick.useexternaltimer and type(pick.getregentimertime)=="function" then local ok,v=pcall(pick.getregentimertime,pick.inst);if ok and type(v)=="number" then out[#out+1]="Рост: "..duration(v) end
    elseif e:HasTag("barren") then out[#out+1]="Нужно удобрение" end
   end
   if c.timer and c.timer.timers and c.timer.GetTimeLeft then
    local names={};for n in pairs(c.timer.timers) do names[#names+1]=n end;table.sort(names)
    for _,n in ipairs(names) do if #out>=6 then break end;local v=get(e,"timer","GetTimeLeft",n);if type(v)=="number" then out[#out+1]=n..": "..duration(v) end end
   end
   if #out==0 then
    if e:HasTag("pickable") then out[#out+1]="Готово к сбору"
    elseif e:HasTag("barren") then out[#out+1]="Нужно удобрение" end
   end
   return out
  end
  local function choose()
   local c=pc();local inv=p.replica and p.replica.inventory
   local e=inv and inv:GetActiveItem()
   if not valid(e) and c and p.HUD.controls and p.HUD.controls.inv and p.HUD.controls.inv.GetCursorItem then
    local ok,v=pcall(p.HUD.controls.inv.GetCursorItem,p.HUD.controls.inv);if ok then e=v end
   end
   if not valid(e) then e=TheInput:GetWorldEntityUnderMouse() end
   if not valid(e) or e==p then
    local x,y,z=p.Transform:GetWorldPosition();local best,d
    for _,v in ipairs(TheSim:FindEntities(x,y,z,5,nil,{"INLIMBO","FX","DECOR","NOCLICK","player"})) do
     if valid(v) and #describe(v)>0 then local n=distance(v,x,z);if not d or n<d then best,d=v,n end end
    end
    e=best
   end
   return e
  end
  o=panel(key,500,"magnifying_glass","Осмотр",function()
   if o.task then o.task:Cancel();o.task=nil;o.details:Hide();o:status("Осмотр цели");return end
   local e=choose();if not valid(e) then o:status("Нет цели рядом");return end
   o.target=e;o.details:Show()
   local function update()
    if not playing() or not valid(e) then if o.task then o.task:Cancel();o.task=nil end;o.details:Hide();o:status("Осмотр цели");return end
    local a=describe(e);local v=title(e).."\n"..(#a>0 and table.concat(a,"\n") or "Нет доступных данных")
    if o.lastdetail~=v then o.lastdetail=v;o.detailtext:SetString(v) end
   end
   local function guarded() local d=rawget(_G,"MQ4_DIAG_TICK");if d then d(p,"inspect") end;local ok,err=pcall(update);if not ok then local report=rawget(_G,"MQ4_DIAG_ERROR");if report then report(p,"inspect",err) end; if o.task then o.task:Cancel();o.task=nil end;o.details:Hide();o:status("Ошибка осмотра");say(tostring(err)) end end
   guarded();if playing() and valid(e) and o.details.shown~=false then o.task=p:DoPeriodicTask(1,guarded) end
  end);S[key]=o;o:status("Осмотр цели")
  local d=o.w:AddChild(W("MQ22Details"));o.details=d;d:SetPosition(-70,132,0)
  local bg=d:AddChild(I("images/global.xml","square.tex"));bg:ScaleToSize(382,196);bg:SetTint(.18,.10,.055,.82);bg:SetClickable(false)
  o.detailtext=text(d,"",0,0,22);if o.detailtext.SetRegionSize then o.detailtext:SetRegionSize(365,190) end;d:Hide()
  -- Food tooltips remain compatible: wrap and restore only our own functions.
  local it=require("widgets/itemtile");local ib=require("widgets/inventorybar")
  local cache=setmetatable({},{__mode="k"})
  local function suffix(e)
   if not valid(e) then return "" end
   local now=GetTime();local c=cache[e]
   if c and now-c.t<.5 then return c.s end
   local ok,a=pcall(describe,e);local str=ok and #a>0 and ("\n"..table.concat(a,"\n")) or ""
   cache[e]={t=now,s=str};return str
  end
  local base1,base2,wrap1,wrap2
  local function unhook()
   if it.GetDescriptionString==wrap1 then it.GetDescriptionString=base1 end
   if ib.GetDescriptionString==wrap2 then ib.GetDescriptionString=base2 end
  end
  local function hook()
   unhook()
   base1,base2=it.GetDescriptionString,ib.GetDescriptionString
   local prev1,prev2=base1,base2
   if type(prev1)=="function" then wrap1=function(self,...) local v=prev1(self,...);if ThePlayer==p and S.inspect==o then return (v or "")..suffix(self.item) end;return v end;it.GetDescriptionString=wrap1 end
   if type(prev2)=="function" then wrap2=function(self,e,...) local v=prev2(self,e,...);if ThePlayer==p and S.inspect==o then return (v or "")..suffix(e) end;return v end;ib.GetDescriptionString=wrap2 end
  end
  o.unhook=unhook;o.hook=hook;o.cleanup=unhook;hook()
 end
end
