-- DST Toolkit 2.5.1 / native module
-- Local combat telegraphs. No RPC, chat, input injection, or server changes.
-- Profiles use the mirrored DST stategraphs and TUNING, not guessed cooldowns.
local PI=math.pi
local sin,cos,sqrt,abs=math.sin,math.cos,math.sqrt,math.abs
local function call(o,k,...)
 if o and type(o[k])=='function' then local ok,a,b,c=pcall(o[k],o,...);if ok then return a,b,c end end
end
local function n(v,d) return type(v)=='number' and v==v and v>0 and v<math.huge and v or d end
local function tuning(k,d) return n(TUNING and TUNING[k],d) end
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
local function pos(e) return call(e and e.Transform,'GetWorldPosition') end
local function valid(e) return e and call(e,'IsValid')~=false and e.Transform and not call(e,'HasTag','INLIMBO') end
local function radius(e) return clamp(n(call(e,'GetPhysicsRadius',0),.5),.1,3) end
local function tag(e,t) return call(e,'HasTag',t)==true end
local function state(e) return e.sg and e.sg.currentstate and e.sg.currentstate.name end
local function anim(e,a) return call(e.AnimState,'IsCurrentAnimation',a)==true end
local function target(e)
 local c=e.components and e.components.combat
 return c and c.target or call(e.replica and e.replica.combat,'GetTarget')
end
local function range(e)
 local c=e.components and e.components.combat
 local r=c and (n(c.hitrange) or n(c.attackrange)) or n(call(e.replica and e.replica.combat,'GetAttackRangeWithWeapon'))
 return r and clamp(r,.5,30)
end
-- Profile: names, client animations, label, shape, tuning key, fallback, angle/width.
local function rule(states,anims,label,shape,key,default,angle)
 return {states=states,anims=anims,label=label,shape=shape,key=key,default=default,angle=angle}
end
local deer={
 rule({'icelance'},{'throw','throw_2'},'Ледяное копьё','target',nil,5.5),
 rule({'laserbeam'},{'atk2'},'Ледяной луч','corridor',nil,8.75,.7),
 rule({'attack'},{'atk'},'Ледяной удар','cone','DEERCLOPS_ATTACK_RANGE',8,50)}
local profiles={
 deerclops=deer,mutateddeerclops=deer,
 bearger={
  rule({'yawn'},{'yawn'},'Усыпляющий рёв','circle',nil,25),
  rule({'pound'},{'ground_pound'},'Удар по земле','pound',nil,6.5),
  rule({'attack','attack_combo1','attack_combo2','attack_combo1a'},{'atk','atk1','atk2','atk1a'},'Взмах лапой','cone','BEARGER_MELEE_RANGE',6,100)},
 dragonfly={
  rule({'pound_pre','pound'},{'taunt_pre','taunt'},'Огненная волна','pound',nil,5.5),
  rule({'attack'},{'atk'},'Удар','circle','DRAGONFLY_HIT_RANGE',5)},
 moose={rule({'disarm'},{'honk'},'Разоружающий крик',nil),rule({'attack'},{'atk'},'Удар','circle','MOOSE_ATTACK_RANGE',5.5)},
 beequeen={rule({'attack'},{'atk'},'Удар','circle','BEEQUEEN_HIT_RANGE',6)},
 klaus={rule({'attack_chomp'},{'attack_chomp'},'Рывок и укус','corridor','KLAUS_CHOMP_RANGE',7,3.5),rule({'attack','quickattack'},{'attack_doubleclaw'},'Двойной удар','cone','KLAUS_HIT_RANGE',4,100)},
 toadstool={
  rule({'mushroombomb'},{'attack_basic'},'Грибная бомба','target','TOADSTOOL_MUSHROOMBOMB_RADIUS',3.5),
  rule({'sporebomb'},{'attack_infection'},'Облако спор','target','TOADSTOOL_SPORECLOUD_RADIUS',3.5),
  rule({'pound_pre','pound'},{'attack_pound_pre','attack_pound_loop'},'Удары по земле','circle','TOADSTOOL_ATTACK_RANGE',7)},
 stalker={rule({'attack'},{'attack'},'Удар','circle','STALKER_HIT_RANGE',3.8),
  rule({'snare'},{'attack1'},'Ловушка','target','STALKER_AOE_RANGE',2),
  rule({'spikes'},{'spike'},'Шипы',nil)},
 alterguardian_phase1={
  rule({'roll_start','roll'},{'roll_pre','roll_loop'},'Перекат','corridor','ALTERGUARDIAN_PHASE1_AOERANGE',4,2.25),
  rule({'tantrum_pre','tantrum'},{'tantrum_pre','tantrum_loop'},'Удар по земле','circle','ALTERGUARDIAN_PHASE1_AOERANGE',4)},
 alterguardian_phase2={
  rule({'spin_pre','spin_loop'},{'attk_spin_pre','attk_spin_loop'},'Вращение','circle','ALTERGUARDIAN_PHASE2_SPIN_RANGE',18),
  rule({'atk_spike','antiboat_attack'},{'attk_stab_pre'},'Лунные шипы',nil),
  rule({'atk_chop'},{'attk_chop'},'Рубящий удар','cone','ALTERGUARDIAN_PHASE2_CHOP_RANGE',4.5,100)},
 alterguardian_phase3={
  rule({'atk_stab'},{'attk_stab'},'Укол','circle','ALTERGUARDIAN_PHASE3_STAB_RANGE',3.5),
  rule({'atk_beam'},{'attk_beam'},'Лунный луч','corridor','ALTERGUARDIAN_PHASE3_ATTACK_RANGE',14,3),
  rule({'atk_summon_pre','atk_summon_loop'},{'attk_stab2_pre','attk_stab2_loop'},'Лунные ловушки',nil)},
 eyeofterror={
  rule({'mouthcharge_loop','charge_pre','charge_loop'},{'charge_pre','charge_loop'},'Рывок','corridor',nil,nil,1.75),
  rule({'chomp'},{'chomp'},'Укус','circle','EYEOFTERROR_AOERANGE',3)},
 daywalker={
  rule({'attack_slam_pre','attack_slam'},{'atk_slam_pre','atk_slam'},'Удар по земле','circle','DAYWALKER_SLAM_SINKHOLERADIUS',3),
  rule({'attack_pounce_pre','attack_pounce'},{'atk3'},'Прыжок','corridor','DAYWALKER_ATTACK_RANGE',6,3)},
 daywalker2={
  rule({'tackle_pre','tackle_loop'},{'tackle_pre','tackle'},'Таран','corridor','DAYWALKER2_TACKLE_RANGE',8,3),
  rule({'cannon_pre','cannon'},{'laser_pre','laser_pst'},'Выстрел','corridor','DAYWALKER2_CANNON_ATTACK_RANGE',5,2),
  rule({'attack_swing'},{'atk_object'},'Взмах','circle','DAYWALKER2_ATTACK_RANGE',3)},
 crabking={rule({'cast_pre','cast_loop'},{'cast_blue_pre','cast_blue_loop'},'Магическая атака',nil)},
 antlion={rule({'sinkhole_pre','sinkhole_loop'},{'cast_pre','cast_loop_active'},'Провалы и шипы',nil)},
 malbatross={rule({'wavesplash'},{'atk'},'Удар волной','circle','MALBATROSS_ATTACK_RANGE',4.5)},
 shadowthrall_horns={
  rule({'jump'},{'jump'},'Прыжок','target','SHADOWTHRALL_HORNS_FACEPLANT_RADIUS',2.8),
  rule({'spit','slap'},{'spit','slap'},'Удар','circle','SHADOWTHRALL_HORNS_ATTACK_RANGE',6)},
 shadowthrall_wings={rule({'cast'},{'cast'},'Магическая атака',nil)},
}
profiles.mutated_deerclops=deer
profiles.stalker_atrium=profiles.stalker
profiles.stalker_forest=profiles.stalker
profiles.twinofterror1=profiles.eyeofterror
profiles.twinofterror2=profiles.eyeofterror
profiles.toadstool_dark=profiles.toadstool
profiles.mutatedbearger=profiles.bearger
profiles.mutated_bearger=profiles.bearger
local generic_anims={'atk','attack','atk_pre','attack_pre','attack1','attack2','atk1','atk2','atk3','bite','chomp','charge_pre','charge_loop','pound','ground_pound','slam','atk_slam_pre','atk_slam','attack_loop','atk_loop'}
local generic=rule({},generic_anims,'Атака','circle')
local function matches(e,r,s)
 for _,v in ipairs(r.states) do if s==v then return true end end
 -- Host state names are definitive. Do not confuse recovery animations.
 if s then return false end
 for _,a in ipairs(r.anims) do if anim(e,a) then return true end end
 return false
end
local function detect(e)
 local s=state(e)
 local list=profiles[e.prefab]
 if list then for _,r in ipairs(list) do if matches(e,r,s) then return r end end end
 -- Recovery state tags can linger until animation completion.
 if s and (s:find('_pst',1,true) or s:find('_post',1,true) or s:find('recover',1,true)) then return end
 if call(e.sg,'HasStateTag','attack') or tag(e,'attack') or
   (s and not s:find('_pst',1,true) and not s:find('_post',1,true) and
    (s=='attack' or s:find('^attack_') or s:find('^atk_'))) or
    (not s and matches(e,generic,nil)) then return generic end
end
local function boss(e)
 return tag(e,'epic') or profiles[e.prefab]~=nil
end
local function dead(e)
 return tag(e,'dead') or tag(e,'isdead') or call(e.components and e.components.health,'IsDead') or call(e.replica and e.replica.health,'IsDead')
end
local function image(root,w,h,col)
 local i=root:AddChild(require('widgets/image')('images/global.xml','square.tex'))
 i:SetSize(w,h);i:SetTint(unpack(col));i:SetClickable(false);i:Hide();return i
end
local function label(root,size,col)
 local t=root:AddChild(require('widgets/text')(HEADERFONT or CHATFONT or NUMBERFONT,size,''))
 t:SetColour(unpack(col));t:SetClickable(false);t:Hide();return t
end
local red={.91,.37,.22,.85}
local gold={.98,.69,.32,.96}
local green={.52,.86,.54,.88}
local white={1,.95,.81,1}
local function setvis(w,v) if v then w:Show() else w:Hide() end end
local function make(p)
 local root=p.HUD:AddChild(require('widgets/widget')('ToolkitCombatDanger'))
 root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_MIDDLE);root:SetScaleMode(SCALEMODE_PROPORTIONAL);root:SetPosition(0,0,0);root:SetClickable(false)
 local q={root=root,zones=false,alerts=false,near={},dots={},path={},scan=0,detect=0,guide=0,active=nil}
 for i=1,28 do q.dots[i]=image(root,5,5,red) end
 for i=1,8 do q.path[i]=image(root,5,5,green) end
 q.safe=label(root,18,green);q.safe:SetString('Выход (оценка)')
 q.zoneLabel=label(root,16,gold);q.zoneLabel:SetString('Зона (оценка)')
 q.banner=root:AddChild(require('widgets/widget')('CombatWarning'))
 q.banner:SetClickable(false);q.banner:SetPosition(0,232,0)
 q.bg=image(q.banner,420,58,{.10,.075,.05,.80});q.bg:Show()
 q.edge=image(q.banner,420,2,red);q.edge:SetPosition(0,28,0);q.edge:Show()
 q.alert=label(q.banner,23,gold);q.alert:SetPosition(0,11,0);q.alert:Show()
 q.detail=label(q.banner,15,white);q.detail:SetPosition(0,-14,0);q.detail:Show()
 q.banner:Hide()
 return q
end
local function hideZones(q)
 if not q.zoneShown then return end
 q.zoneShown=false;q.pathShown=false
 for _,w in ipairs(q.dots) do w._tkProjected=false;w:Hide() end
 for _,w in ipairs(q.path) do w._tkProjected=false;w:Hide() end
 q.safe._tkProjected=false;q.zoneLabel._tkProjected=false;q.safe:Hide();q.zoneLabel:Hide()
end
local function projection(w,x,z,sw,sh,scale,y)
 local sx,sy=call(TheSim,'GetScreenPos',x,y or .1,z)
 if type(sx)~='number' or type(sy)~='number' or sx~=sx or sy~=sy or sx<0 or sy<0 or sx>sw or sy>sh then
  if w._tkProjected then w._tkProjected=false;w:Hide() end;return false
 end
 local px,py=(sx-sw/2)/scale,(sy-sh/2)/scale
 if w._tkPX~=px or w._tkPY~=py then w._tkPX,w._tkPY=px,py;w:SetPosition(px,py,0) end
 if not w._tkProjected then w._tkProjected=true;w:Show() end;return true
end
local function scan(p,q)
 local x,y,z=pos(p);if not x then return end
 local found=call(TheSim,'FindEntities',x,y,z,32,{'epic'},{'INLIMBO','FX','NOCLICK','dead','isdead'}) or {}
 local a={}
 for _,e in ipairs(found) do
  if e~=p and valid(e) and boss(e) and not dead(e) then
   local ex,_,ez=pos(e)
   if ex then a[#a+1]={e=e,d=(ex-x)^2+(ez-z)^2} end
  end
 end
 table.sort(a,function(v,w)return v.d<w.d end)
 q.near={};for i=1,math.min(10,#a) do q.near[i]=a[i].e end
end
local function geometry(e,r,p)
 local x,_,z=pos(e);if not x then return end
 local shape=r.shape;if not shape then return end
 local a=(call(e.Transform,'GetRotation') or 0)*PI/180
 local ux,uz=cos(a),-sin(a)
 local rr=r.key and tuning(r.key,r.default) or r.default
 if shape=='pound' then
  -- actual groundpound component; absent on remote clients, do not fake a radius
  local c=e.components and e.components.groundpounder
  if c then rr=(n(c.initialRadius,1)+n(c.radiusStepDistance,4)*math.max(0,n(c.damageRings,1)-1)+n(c.ringWidth,3)) end
  shape='circle'
 end
 if r==profiles.dragonfly[2] then
  -- Enraged Dragonfly has a larger hit radius. Guests have no server-only enraged flag.
  local c=e.components and e.components.combat
  rr=c and n(c.hitrange) or math.max(rr or 0,tuning('DRAGONFLY_FIRE_HIT_RANGE',6))
 end
 if not rr and r==generic then rr=range(e) end
 if not rr then return end
 local pad=radius(p)+.7
 -- Deerclops has spikes up to 3 units behind him too; account for the one-unit spike hitbox.
 local rear=r==deer[3] and 4+pad or 1.5+pad
 if r==deer[3] then rr=rr+1 end
 rr=clamp(rr+pad,.5,32)
 if shape=='target' then
  local sm=e.sg and e.sg.statemem
  local v=sm and (sm.targetpos or sm.target_position)
  local tx,tz=v and v.x,v and v.z
  if type(tx)~='number' or type(tz)~='number' then local t=target(e);if valid(t) then local ty;tx,ty,tz=pos(t) end end
  if not tx or not tz then return end
  if r==deer[1] then
   local tr=TUNING and TUNING.MUTATED_DEERCLOPS_ICELANCE_RANGE
   if type(tr)~='table' then tr={} end
   local d=clamp((tx-x)*ux+(tz-z)*uz,tr.min or 6,tr.max or 14)
   tx,tz=x+ux*d,z+uz*d
  end
  x,z=tx,tz;shape='circle'
 end
 return shape,x,z,rr,ux,uz,(r.angle or 90)*PI/180,shape=='cone' and rear or (r.angle or 2)+pad
end
local function inside(x,z,sh,cx,cz,r,ux,uz,angle,width)
 local dx,dz=x-cx,z-cz;local d=dx*dx+dz*dz
 if sh=='circle' then return d<=r*r end
 local f=dx*ux+dz*uz
 if sh=='cone' then return d<=r*r and (d<=width*width or f>=sqrt(d)*cos(angle)) end
 return f>=-width and f<=r and abs(-dx*uz+dz*ux)<=width
end
local function pass(x,z)
 local m=TheWorld and TheWorld.Map
 return call(m,'IsPassableAtPoint',x,0,z)==true and not call(m,'IsPointNearHole',Vector3 and Vector3(x,0,z) or nil)
end
local function guide(p,q,sh,x,z,r,ux,uz,angle,width)
 q.gx,q.gz=nil,nil
 local px,_,pz=pos(p);if not px then return end
 if not inside(px,pz,sh,x,z,r,ux,uz,angle,width) then return end
 -- A generic guessed radius or multiple simultaneous attacks is not a reliable exit hint.
 if q.rule==generic or (q.activeCount or 0)>1 then return end
 local best=1e9
 -- nearest short passable exit; no automation, no claim other hazards are absent.
 for j=1,3 do
  local d=j*3
  for i=0,15 do
   local a=i*PI/8;local dx,dz=cos(a)*d,sin(a)*d
   local tx,tz=px+dx,pz+dz
   if d<best and not inside(tx,tz,sh,x,z,r,ux,uz,angle,width)
    and pass(px+dx/3,pz+dz/3) and pass(px+2*dx/3,pz+2*dz/3) and pass(tx,tz) then
    best=d;q.gx,q.gz=tx,tz
   end
  end
  if q.gx then break end
 end
end
local function draw(p,q,dt)
 local e,r=q.active,q.rule
 if not q.zones or not valid(e) or not r then hideZones(q);return end
 local sh,x,z,rr,ux,uz,angle,width=geometry(e,r,p)
 if not sh then hideZones(q);return end
 local sw,shh=call(TheSim,'GetScreenSize');if not sw or not shh then hideZones(q);return end
 local sc=math.min(sw/1280,shh/720);if sc<=0 then return end
 q.zoneShown=true
 local count=#q.dots
 for i,w in ipairs(q.dots) do
  local t=(i-1)/count
  local tx,tz
  if sh=='circle' then local a=t*2*PI;tx=x+rr*cos(a);tz=z+rr*sin(a)
  elseif sh=='cone' then
   local a,rad
   if t<.12 then a=angle;rad=width+(rr-width)*t/.12
   elseif t<.50 then a=angle-2*angle*(t-.12)/.38;rad=rr
   elseif t<.62 then a=-angle;rad=rr-(rr-width)*(t-.50)/.12
   else a=-angle-(2*PI-2*angle)*(t-.62)/.38;rad=width end
   tx=x+rad*(ux*cos(a)+uz*sin(a));tz=z+rad*(uz*cos(a)-ux*sin(a))
  else
   local f=t*4;local l,b
   if f<1 then l=-width+(rr+width)*f;b=width elseif f<2 then l=rr;b=width-2*width*(f-1)
   elseif f<3 then l=rr-(rr+width)*(f-2);b=-width else l=-width;b=-width+2*width*(f-3) end
   tx=x+ux*l-uz*b;tz=z+uz*l+ux*b
  end
  projection(w,tx,tz,sw,shh,sc)
 end
 projection(q.zoneLabel,x,z,sw,shh,sc,.4)
 q.guide=q.guide+dt
 if q.guide>=.25 then q.guide=0;guide(p,q,sh,x,z,rr,ux,uz,angle,width) end
 local px,_,pz=pos(p)
 if q.gx and px and (q.activeCount or 0)==1 and inside(px,pz,sh,x,z,rr,ux,uz,angle,width) and not inside(q.gx,q.gz,sh,x,z,rr,ux,uz,angle,width) then
  for i,w in ipairs(q.path) do local t=i/(#q.path+1);projection(w,px+(q.gx-px)*t,pz+(q.gz-pz)*t,sw,shh,sc,.15) end
  q.pathShown=true;projection(q.safe,q.gx,q.gz,sw,shh,sc,.6)
 elseif q.pathShown then q.pathShown=false;for _,w in ipairs(q.path) do w._tkProjected=false;w:Hide() end;q.safe._tkProjected=false;q.safe:Hide() end
end
local function update(p,q,dt)
 if ThePlayer~=p or not valid(p) or p._tkDanger~=q then
  if q.root.StopUpdating then q.root:StopUpdating() end
  if q.task then q.task:Cancel();q.task=nil end
  if p._tkDanger==q then p._tkDanger=nil end
  q.root:Kill();return
 end
 dt=math.min(.1,math.max(0,tonumber(dt) or .016))
 q.detect=q.detect+dt
 if q.detect>=.08 then
  q.detect=0
  local e,r,priority,count=nil,nil,-1,0
  local px,_,pz=pos(p)
  for _,v in ipairs(q.near) do
   if valid(v) and not dead(v) then local rr=detect(v)
    if rr then
     count=count+1
     local rank=0;local sh,x,z,rad,ux,uz,ang,w=geometry(v,rr,p)
     if px and sh and inside(px,pz,sh,x,z,rad,ux,uz,ang,w) then rank=2
     elseif target(v)==p then rank=1 end
     if rank>priority then e,r,priority=v,rr,rank end
    end
   end
  end
  if count~=q.activeCount then q.gx,q.gz=nil,nil;q.guide=1 end;q.activeCount=count
  if e~=q.active or r~=q.rule then q.gx,q.gz=nil,nil;q.guide=1 end
  q.active,q.rule=e,r
  if q.alerts and e then
   local name=call(e,'GetDisplayName') or e.prefab or 'Босс'
   local str=name..' / '..r.label
   if str~=q.lastAlert then q.lastAlert=str;q.alert:SetString(str) end
   local known=geometry(e,r,p)~=nil
   local msg=known and 'Зона приблизительная' or 'Радиус неизвестен'
   if msg~=q.lastDetail then q.lastDetail=msg;q.detail:SetString(msg) end
   if not q.bannerShown then q.bannerShown=true;q.banner:Show() end
  elseif q.bannerShown then q.bannerShown=false;q.banner:Hide() end
 end
 draw(p,q,dt)
end
local function stop(p,q)
 if q.task then q.task:Cancel();q.task=nil end
 if q.root then if q.root.StopUpdating then q.root:StopUpdating() end;q.root:Kill() end
 if p._tkDanger==q then p._tkDanger=nil end
end
return function(key,on)
 if key~='zones' and key~='alerts' then return false end
 local p=ThePlayer;if not p or not p.HUD then return false end
 local q=p._tkDanger
 if not q and not on then return true end
 if not q then
  q=make(p);p._tkDanger=q
  scan(p,q)
  q.task=p:DoPeriodicTask(.35,function()if p._tkDanger==q and ThePlayer==p then scan(p,q) else stop(p,q) end end)
  function q.root:OnUpdate(dt) update(p,q,dt) end
  q.root:StartUpdating()
 end
 q[key]=on==true
 if not q.zones then hideZones(q) end
 if not q.alerts then q.bannerShown=false;q.banner:Hide() end
 if not q.zones and not q.alerts then stop(p,q) else q.detect=1;update(p,q,.016) end
 return true
end
