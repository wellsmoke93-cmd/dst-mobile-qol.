-- DST Toolkit 2.8 / native module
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
 rule({'attack'},{'atk'},'Ледяной удар','deercone','DEERCLOPS_ATTACK_RANGE',8,35)}
local profiles={
 deerclops=deer,mutateddeerclops=deer,
 bearger={
  rule({'yawn'},{'yawn'},'Усыпляющий рёв','circle','BEARGER_YAWN_RANGE',25),
  rule({'pound'},{'ground_pound'},'Удар по земле','pound',nil,6.5),
  rule({'attack','attack_combo1','attack_combo2','attack_combo1a'},{'atk','atk1','atk2','atk1a'},'Взмах лапой','sector','BEARGER_MELEE_RANGE',6,90)},
 dragonfly={
  rule({'pound_pre','pound'},{'taunt_pre','taunt'},'Огненная волна','pound',nil,5.5),
  rule({'attack'},{'atk'},'Удар','reach','DRAGONFLY_HIT_RANGE',5)},
 moose={rule({'disarm'},{'honk'},'Разоружающий крик',nil),rule({'attack'},{'atk'},'Удар','reach','MOOSE_ATTACK_RANGE',5.5)},
 beequeen={rule({'attack'},{'atk'},'Удар','reach','BEEQUEEN_HIT_RANGE',6)},
 klaus={rule({'attack_chomp'},{'attack_chomp'},'Рывок и укус','corridor','KLAUS_CHOMP_RANGE',7,3.5),rule({'attack','quickattack'},{'attack_doubleclaw'},'Двойной удар','reach','KLAUS_HIT_RANGE',4)},
 toadstool={
  rule({'mushroombomb'},{'attack_basic'},'Грибная бомба',nil),
  rule({'sporebomb'},{'attack_infection'},'Облако спор',nil),
  rule({'pound_pre','pound'},{'attack_pound_pre','attack_pound_loop'},'Удары по земле','pound',nil,7.5)},
 stalker={rule({'attack'},{'attack'},'Удар','reach','STALKER_HIT_RANGE',3.8),
  rule({'snare'},{'attack1'},'Ловушка','target','STALKER_AOE_RANGE',2),
  rule({'spikes'},{'spike'},'Шипы',nil)},
 alterguardian_phase1={
  rule({'roll_start','roll'},{'roll_pre','roll_loop'},'Перекат','corridor','ALTERGUARDIAN_PHASE1_AOERANGE',4,2.25),
  rule({'tantrum_pre','tantrum'},{'tantrum_pre','tantrum_loop'},'Удар по земле','circle','ALTERGUARDIAN_PHASE1_AOERANGE',4)},
 alterguardian_phase2={
  rule({'spin_pre','spin_loop'},{'attk_spin_pre','attk_spin_loop'},'Вращение',nil),
  rule({'atk_spike','antiboat_attack'},{'attk_stab_pre'},'Лунные шипы',nil),
  rule({'atk_chop'},{'attk_chop'},'Рубящий удар','reach','ALTERGUARDIAN_PHASE2_CHOP_RANGE',4.5)},
 alterguardian_phase3={
  rule({'atk_stab'},{'attk_stab'},'Укол','circle','ALTERGUARDIAN_PHASE3_STAB_RANGE',3.5),
  rule({'atk_beam'},{'attk_beam'},'Лунный луч',nil),
  rule({'atk_summon_pre','atk_summon_loop'},{'attk_stab2_pre','attk_stab2_loop'},'Лунные ловушки',nil)},
 eyeofterror={
  rule({'mouthcharge_loop','charge_pre','charge_loop'},{'charge_pre','charge_loop'},'Рывок','corridor',nil,nil,1.75),
  rule({'chomp'},{'chomp'},'Укус','circle','EYEOFTERROR_AOERANGE',3)},
 daywalker={
  rule({'attack_slam_pre','attack_slam'},{'atk_slam_pre','atk_slam'},'Удар по земле','circle','DAYWALKER_SLAM_SINKHOLERADIUS',3),
  rule({'attack_pounce_pre','attack_pounce'},{'atk3'},'Прыжок','corridor','DAYWALKER_ATTACK_RANGE',6,3)},
 daywalker2={
  rule({'tackle_pre','tackle_loop'},{'tackle_pre','tackle'},'Таран','corridor','DAYWALKER2_TACKLE_RANGE',8,3),
  rule({'cannon_pre','cannon'},{'laser_pre','laser_pst'},'Выстрел',nil),
  rule({'attack_swing'},{'atk_object'},'Взмах','cap',nil,4.5,120)},
 crabking={rule({'cast_pre','cast_loop'},{'cast_blue_pre','cast_blue_loop'},'Магическая атака',nil)},
 antlion={rule({'sinkhole_pre','sinkhole_loop'},{'cast_pre','cast_loop_active'},'Провалы и шипы',nil)},
 malbatross={rule({'wavesplash'},{'atk'},'Удар волной','circle','MALBATROSS_ATTACK_RANGE',4.5)},
 shadowthrall_horns={
  rule({'jump'},{'jump'},'Прыжок','target','SHADOWTHRALL_HORNS_FACEPLANT_RADIUS',2.8),
  rule({'slap'},{'slap'},'Серия ударов','rect','SHADOWTHRALL_HORNS_BISHIBASHI_RANGE',5.75),
  rule({'spit'},{'spit'},'Плевок',nil)},
 shadowthrall_wings={rule({'cast'},{'cast'},'Магическая атака',nil)},
 shadowthrall_hands={rule({'run_start','run'},{},'Рывок',nil)},
 leif={rule({'attack'},{'atk'},'Удар','reach','LEIF_ATTACK_RANGE')},
 lordfruitfly={rule({'plant_attack','plant_attack_minion'},{'plant_attack_pre'},'Вызов растений',nil)},
 minotaur={
  rule({'stomp','leap_attack_pre','leap_attack'},{'jump_atk_pre','jump_atk_loop'},'Прыжок и топот','pound',nil,4.65),
  rule({'runningattack'},{'gore'},'Таран',nil),
  rule({'attack','bite'},{'bite'},'Укус','reach',nil,4.6)},
 spiderqueen={rule({'attack'},{'atk'},'Укус','reach','SPIDERQUEEN_ATTACKRANGE')},
 shadow_knight={
  rule({'attack','attack_short','attack_long'},{'atk_pre','atk','atk_plus'},'Теневой удар',nil)},
 shadow_rook={rule({'attack','attack_teleport'},{'teleport_pre','teleport_atk'},'Теневой таран',nil)},
 shadow_bishop={rule({'attack','attack_loop'},{'atk_side_pre','atk_side_loop_pre','atk_side_loop'},'Теневой залп',nil)},
 sharkboi={
  rule({'attack1','attack2','attack2_delay','attack3'},{'atk1','atk2','atk2_delay','atk3'},'Взмах','cap',nil,3.5,120),
  rule({'torpedo_pre','torpedo_jump','torpedo'},{'torpedo_pre','torpedo_jump','torpedo_loop'},'Торпеда',nil),
  rule({'standing_dive_jump_pre','dive_jump_pre','dive_jump'},{'icedive_standing_jump_pre','icedive_jump_pre','icedive_jump'},'Ледяной прыжок',nil)},
 warg={
  rule({'attack_icing'},{'attack_icing'},'Ледяное дыхание',nil),
  rule({'flamethrower_pre','flamethrower_loop'},{'atk_breath_pre','atk_breath_loop'},'Огненное дыхание',nil),
  rule({'attack'},{'atk'},'Укус','reach')},
 waterplant={rule({'attack'},{},'Огненный залп',nil)},
 grassgator={rule({'attack'},{'atk_pre'},'Укус',nil)},
}
profiles.mutated_deerclops=deer
profiles.stalker_atrium=profiles.stalker
profiles.stalker_forest=profiles.stalker
profiles.twinofterror1=profiles.eyeofterror
profiles.twinofterror2=profiles.eyeofterror
profiles.toadstool_dark=profiles.toadstool
profiles.mutatedbearger=profiles.bearger
profiles.mutated_bearger=profiles.bearger
profiles.mutatedwarg=profiles.warg
profiles.mutated_warg=profiles.warg
profiles.leif_sparse=profiles.leif
profiles.ancientguardian=profiles.minotaur
profiles.alterguardian_phase3[#profiles.alterguardian_phase3+1]=rule({'atk_traps'},{'attk_skybeam'},'Лунные ловушки',nil)
profiles.alterguardian_phase3[#profiles.alterguardian_phase3+1]=rule({'atk_sweep'},{'attk_swipe'},'Лунный взмах',nil)
profiles.bearger[#profiles.bearger+1]=rule({'butt_pre','running_butt_pre','butt'},{'butt'},'Прыжок и удар',nil)
profiles.beequeen[#profiles.beequeen+1]=rule({'screech'},{'screech'},'Боевой крик',nil)
profiles.daywalker2[#profiles.daywalker2+1]=rule({'throw_pre','throw_loop','throw'},{'throw_pre','throw_loop','throw'},'Бросок',nil)
-- Some mobile builds use different prefab names; the deerclops tag is assigned before SetPristine.
local knownTags={'deerclops','bearger','minotaur','spiderqueen','beequeen','moose','stalker','warg','crabking'}
local function prof(e)
 local p=profiles[e.prefab]
 if p then return p end
 for _,k in ipairs(knownTags) do if tag(e,k) then return profiles[k] end end
end
-- Explicit host stategraph frame events only, not client estimates.
local timing={
 [deer[3]]={attack=31},[deer[2]]={laserbeam=19},[deer[1]]={icelance=60},
 [profiles.bearger[1]]={yawn=50},[profiles.bearger[2]]={pound=20},
 [profiles.bearger[3]]={attack=32,attack_combo1=32,attack_combo2=28,attack_combo1a=28},
 [profiles.dragonfly[1]]={pound=2},[profiles.dragonfly[2]]={attack=15},
 [profiles.moose[1]]={disarm=15},[profiles.beequeen[1]]={attack=14},
 [profiles.klaus[1]]={attack_chomp=35},[profiles.klaus[2]]={attack=16,quickattack=12},
 [profiles.stalker[1]]={attack=32},
 [profiles.toadstool[3]]={pound_pre=36,pound=7},
 [profiles.alterguardian_phase1[2]]={tantrum=8},
 [profiles.alterguardian_phase2[3]]={atk_chop=23},
 [profiles.daywalker[1]]={attack_slam=26},
 [profiles.daywalker2[3]]={attack_swing=16},
 [profiles.minotaur[1]]={stomp=58,leap_attack=14},[profiles.minotaur[3]]={bite=16,attack=16},
 [profiles.spiderqueen[1]]={attack=28},[profiles.warg[3]]={attack=11},
}
-- Networked game hazards, independent from any boss's current animation.
local icePing=rule({}, {},'Ледяное копьё','circle',nil,5.5);icePing.hazard='ping'
local mushroom=rule({}, {},'Грибная бомба','circle','TOADSTOOL_MUSHROOMBOMB_RADIUS',3.5);mushroom.hazard='bomb'
local spores=rule({}, {},'Облако спор','circle','TOADSTOOL_SPORECLOUD_RADIUS',3.5);spores.hazard='cloud'
local hazardRules={deerclops_icelance_ping_fx=icePing,mushroombomb=mushroom,mushroombomb_dark=mushroom,sporecloud=spores}
local function hazard(e)
 local r=hazardRules[e.prefab]
 if r==icePing then
  -- fade=2 means KillFX started. The real networked mark uses pre/loop animation.
  local fade=call(e.fade,'value')
  if fade==2 or anim(e,'target_fx_pst') then return end
  if anim(e,'target_fx_pre') or anim(e,'target_fx') or type(fade)=='number' and fade<2 then return r end
 elseif r==mushroom then
  -- First incoming projectile is not the landed bomb. Actual position is stable after land.
  if anim(e,'explode') then return end
  return r
 elseif r==spores then
  if call(e._state,'value')==2 or anim(e,'sporecloud_pst') then return end
  return r
 end
end
-- Explicit animation-to-impact mappings from Klei SG, not guessed local clocks.
-- Only map animations whose state timeline starts aligned with the animation.
local guestframes={
 [deer[3]]={atk={31,42}},[deer[2]]={atk2={19}},[deer[1]]={throw={60,63},throw_2={60,63}},
 [profiles.dragonfly[1]]={taunt_pre={0,0,'windup'},taunt={2,23}},
 [profiles.dragonfly[2]]={atk={15,17}},
 [profiles.bearger[1]]={yawn={50,51}},[profiles.bearger[2]]={ground_pound={20}},
 [profiles.bearger[3]]={atk={32},atk1={32},atk2={28},atk1a={28}},
 [profiles.moose[1]]={honk={15,17}},[profiles.beequeen[1]]={atk={14,16}},
 [profiles.klaus[1]]={attack_chomp={35}},
 [profiles.stalker[1]]={attack={32}},
 [profiles.toadstool[3]]={attack_pound_pre={36},attack_pound_loop={7}},
 [profiles.alterguardian_phase1[2]]={tantrum_pre={0,0,'windup'},tantrum_loop={8}},
 [profiles.alterguardian_phase2[2]]={attk_stab_pre={28}},
 [profiles.daywalker[1]]={atk_slam_pre={0,0,'windup'},atk_slam={26}},
 [profiles.daywalker2[3]]={atk_object={16}},
 [profiles.spiderqueen[1]]={atk={28,30}},[profiles.warg[3]]={atk={11}},
 [profiles.sharkboi[1]]={atk1={16},atk2={4},atk3={12}},
}
local function observed(e,r)
 local map=guestframes[r]
 if not map then return end
 for _,a in ipairs(r.anims) do
  local info=map[a]
  if info and anim(e,a) then
   if info[3]=='windup' then return nil,info end
   local frame=call(e.AnimState,'GetCurrentAnimationFrame')
   if type(frame)=='number' and frame==frame and frame>=0 and frame<1000 then return frame,info end
   -- Port may expose seconds only. No fallback to first-observed wall time.
   local t=call(e.AnimState,'GetCurrentAnimationTime')
   if type(t)=='number' and t==t and t>=0 and t<30 then return t/(FRAMES or 1/30),info end
   return nil,info
  end
 end
end
local function phase(e,r)
 if r==icePing then return 'Точка удара','windup'
 elseif r==mushroom then return anim(e,'explode_pre') and 'Скорый взрыв' or 'Бомба на земле','windup'
 elseif r==spores then return 'Действует','impact' end
 local s=state(e);local t=timing[r];local f=t and s and t[s]
 local elapsed=f and call(e.sg,'GetTimeInState')
 if type(elapsed)=='number' and elapsed>=0 then
  return elapsed < f*(FRAMES or 1/30) and 'Замах' or 'Удар',elapsed < f*(FRAMES or 1/30) and 'windup' or 'impact'
 end
 if not s then
  local frame,info=observed(e,r)
  if info and info[3]=='windup' then return 'Замах (аним.)','windup' end
  if frame and info then return frame<info[1] and 'Замах (аним.)' or 'Удар (аним.)',frame<info[1] and 'windup' or 'impact' end
 end
 return 'Атака','unknown'
end
local generic_anims={'atk','attack','atk_pre','attack_pre','attack1','attack2','atk1','atk2','atk3','bite','chomp','charge_pre','charge_loop','pound','ground_pound','slam','atk_slam_pre','atk_slam','attack_loop','atk_loop'}
local generic=rule({},generic_anims,'Атака',nil)
local function matches(e,r,s)
 for _,v in ipairs(r.states) do if s==v then return true end end
 -- Host state names are definitive. Do not confuse recovery animations.
 if s then return false end
 for _,a in ipairs(r.anims) do if anim(e,a) then return true end end
 return false
end
local endframe={
 [deer[3]]={attack=42},[deer[1]]={icelance=63},
 [profiles.bearger[1]]={yawn=51},[profiles.dragonfly[2]]={attack=17},
 [profiles.beequeen[1]]={attack=16},[profiles.moose[1]]={disarm=17},
 [profiles.spiderqueen[1]]={attack=30},
}
local function detect(e)
 if hazardRules[e.prefab] then return hazard(e) end
 local s=state(e)
 local list=prof(e)
 if list then
  for _,r in ipairs(list) do if matches(e,r,s) then
   local cutoff=endframe[r] and s and endframe[r][s]
   local elapsed=cutoff and call(e.sg,'GetTimeInState')
   if type(elapsed)=='number' and elapsed>=cutoff*(FRAMES or 1/30) then return end
   if not s then local frame,info=observed(e,r);if frame and info and info[2] and info[2]>0 and frame>=info[2] then return end end
   return r
  end end
  -- Known boss animation no longer matches attack: don't resurrect stale guest attack tags.
  if not s then return matches(e,generic,nil) and generic or nil end
 end
 -- Recovery state tags can linger until animation completion.
 if s and (s:find('_pst',1,true) or s:find('_post',1,true) or s:find('recover',1,true)) then return end
 if call(e.sg,'HasStateTag','attack') or tag(e,'attack') or
   (s and not s:find('_pst',1,true) and not s:find('_post',1,true) and
    (s=='attack' or s:find('^attack_') or s:find('^atk_'))) or
    (not s and matches(e,generic,nil)) then return generic end
end
local function boss(e)
 return tag(e,'epic') or tag(e,'boss') or tag(e,'shadowthrall') or prof(e)~=nil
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
 for i=1,40 do q.dots[i]=image(root,4,4,red) end
 for i=1,8 do q.path[i]=image(root,5,5,green) end
 q.safe=label(root,18,green);q.safe:SetString('Отход')
 q.zoneLabel=label(root,16,gold);q.zoneLabel:SetString('')
 q.banner=root:AddChild(require('widgets/widget')('CombatWarning'))
 q.banner:SetClickable(false);q.banner:SetPosition(0,176,0)
 q.bg=image(q.banner,280,38,{.10,.075,.05,.80});q.bg:Show()
 q.edge=image(q.banner,280,2,red);q.edge:SetPosition(0,18,0);q.edge:Show()
 q.alert=label(q.banner,17,gold);q.alert:SetPosition(0,7,0);q.alert:Show()
 q.detail=label(q.banner,13,white);q.detail:SetPosition(0,-10,0);q.detail:Show()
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
 local found=call(TheSim,'FindEntities',x,y,z,32,nil,{'INLIMBO','dead','isdead'}) or {}
 local a,h={},{}
 for _,e in ipairs(found) do
  if e~=p and valid(e) then
   local list=hazardRules[e.prefab] and h or (not tag(e,'FX') and boss(e) and not dead(e) and a)
   if list then local ex,_,ez=pos(e);if ex then list[#list+1]={e=e,d=(ex-x)^2+(ez-z)^2} end end
  end
 end
 table.sort(a,function(v,w)return v.d<w.d end)
 table.sort(h,function(v,w)return v.d<w.d end)
 q.near={};q.hazards={};for i=1,math.min(8,#h) do q.hazards[i]=h[i].e;q.near[#q.near+1]=h[i].e end
 for i=1,math.min(8,#a) do q.near[#q.near+1]=a[i].e end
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
 if shape=='reach' and not rr then rr=range(e) end
 if not rr then return end
 local pad=radius(p)+.7
 if r.hazard then return 'circle',x,z,rr+(r==icePing and radius(p) or 0)+.20,ux,uz,0,0 end
 -- Deerclops has spikes up to 3 units behind him too; account for the one-unit spike hitbox.
 local rear=1.5+pad
 if shape=='deercone' then
  -- Source spike-centre sector is 35 degrees and rear disk radius 3.
  -- Geometry is dilated by physical spike radius + player radius + small margin.
  return shape,x,z,rr,ux,uz,35*PI/180,1+radius(p)+.15
 end
 if shape=='rect' then
  local half=tuning('SHADOWTHRALL_HORNS_BISHIBASHI_WIDTH')
  if not half then return end
  return shape,x,z,rr+radius(p)+.15,ux,uz,0,half+radius(p)+.15
 end
 if shape=='sector' then
  local st=state(e);local offset=st=='attack' or (not st and anim(e,'atk'))
  offset=offset and 1 or .5
  return shape,x+ux*offset,z+uz*offset,rr+radius(p)+.15,ux,uz,PI/2,0
 elseif shape=='cap' then
  local offset=r==profiles.sharkboi[1] and 2 or 1
  local cut=cos((r.angle or 120)*PI/180)*rr
  return shape,x+ux*offset,z+uz*offset,rr+radius(p)+.15,ux,uz,0,cut
 end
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
   local elapsed=call(e.sg,'GetTimeInState')
   if not (sm and v and type(elapsed)=='number' and elapsed>=30*(FRAMES or 1/30)) then
    local d=clamp((tx-x)*ux+(tz-z)*uz,tr.min or 6,tr.max or 14)
    tx,tz=x+ux*d,z+uz*d
   end
  end
  x,z=tx,tz;shape='circle'
 end
 return shape,x,z,rr,ux,uz,(r.angle or 90)*PI/180,shape=='cone' and rear or (r.angle or 2)+pad
end
local function deerlimit(theta,r,a,pad)
 local delta=math.max(0,abs(theta)-a)
 local rear=3+pad
 if delta<1e-6 then return math.max(rear,r+pad) end
 if delta>=PI/2 then return rear end
 local c,s=cos(delta),sin(delta)
 local cross=pad/s
 if cross*c<=r then return math.max(rear,cross) end
 local d=pad*pad-r*r*s*s
 return math.max(rear,d>=0 and r*c+sqrt(d) or rear)
end
local function inside(x,z,sh,cx,cz,r,ux,uz,angle,width)
 local dx,dz=x-cx,z-cz;local d=dx*dx+dz*dz
 if sh=='circle' or sh=='reach' then return d<=r*r end
 if sh=='deercone' then
  if d<1e-8 then return true end
  local theta=math.acos(clamp((dx*ux+dz*uz)/sqrt(d),-1,1))
  local limit=deerlimit(theta,r,angle,width);return d<=limit*limit
 end
 local f=dx*ux+dz*uz
 if sh=='sector' then return d<=r*r and f>=0 end
 if sh=='cap' then return d<=r*r and f>=width end
 if sh=='rect' then return f>=0 and f<=r and abs(-dx*uz+dz*ux)<=width end
 if sh=='cone' then return d<=r*r and (d<=width*width or f>=sqrt(d)*cos(angle)) end
 return f>=-width and f<=r and abs(-dx*uz+dz*ux)<=width
end
local function pass(x,z)
 local m=TheWorld and TheWorld.Map
 return call(m,'IsPassableAtPoint',x,0,z)==true and not call(m,'IsPointNearHole',Vector3 and Vector3(x,0,z) or nil)
end
local function guideable(q,sh)
 local r=q.rule
 if (q.localCount or q.activeCount or 0)~=1 then return false end
 if r and r.hazard then return true end
 if sh=='deercone' or sh=='sector' or sh=='cap' or sh=='rect' then return true end
 if sh~='circle' then return false end
 return r==profiles.bearger[1] or r==profiles.bearger[2]
  or r==profiles.dragonfly[1] or r==profiles.toadstool[3]
  or r==profiles.alterguardian_phase1[2] or r==profiles.daywalker[1]
end
local function guide(p,q,sh,x,z,r,ux,uz,angle,width)
 q.gx,q.gz=nil,nil
 local px,_,pz=pos(p);if not px then return end
 if not inside(px,pz,sh,x,z,r,ux,uz,angle,width) then return end
 -- A generic guessed radius or multiple simultaneous attacks is not a reliable exit hint.
 if not guideable(q,sh) then return end
 local bx,_,bz=pos(q.active)
 local body=radius(q.active)+radius(p)+.1
 local before=bx and (px-bx)^2+(pz-bz)^2 or math.huge
 local function route(dx,dz,d)
  local steps=math.max(1,math.ceil(d))
  for j=1,steps do
   local tx,tz=px+dx*j/steps,pz+dz*j/steps
   if not pass(tx,tz) then return false end
   for _,hz in ipairs(q.hazards or {}) do if hz~=q.active and valid(hz) then local hr=hazard(hz)
    if hr then local hs,hx,hzpos,rad,hu,hv,ha,hw=geometry(hz,hr,p)
     if hs and inside(tx,tz,hs,hx,hzpos,rad,hu,hv,ha,hw) then return false end
    end
   end end
   if bx then local ds=(tx-bx)^2+(tz-bz)^2;if ds<body*body and ds<before then return false end end
  end
  return true
 end
 for j=1,12 do
  local d=j*.75
  for i=0,23 do
   local a=i*PI/12;local dx,dz=cos(a)*d,sin(a)*d
   local tx,tz=px+dx,pz+dz
   if not inside(tx,tz,sh,x,z,r,ux,uz,angle,width)
     and not inside(tx-cos(a)*.35,tz-sin(a)*.35,sh,x,z,r,ux,uz,angle,width)
     and route(dx,dz,d) then q.gx,q.gz=tx,tz;return end
  end
 end
end
local function draw(p,q,dt)
 local e,r=q.active,q.rule
 if not q.zones or not valid(e) or dead(e) or not r then hideZones(q);return end
 local sh,x,z,rr,ux,uz,angle,width=geometry(e,r,p)
 if not sh then hideZones(q);return end
 local sw,shh=call(TheSim,'GetScreenSize');if not sw or not shh then hideZones(q);return end
 local sc=math.min(sw/1280,shh/720);if sc<=0 then return end
 q.zoneShown=true
 local count=#q.dots
 local prevx,prevy,firstx,firsty
 local function vertex(i)
  local t=i/count;local tx,tz
  if sh=='circle' or sh=='reach' then local a=t*2*PI;tx=x+rr*cos(a);tz=z+rr*sin(a)
  elseif sh=='deercone' then local a=t*2*PI-PI;local rad=deerlimit(a,rr,angle,width);tx=x+rad*(ux*cos(a)+uz*sin(a));tz=z+rad*(uz*cos(a)-ux*sin(a))
  elseif sh=='sector' then
   local a,rad
   if t<.18 then a=angle;rad=rr*t/.18
   elseif t<.82 then a=angle-2*angle*(t-.18)/.64;rad=rr
   else a=-angle;rad=rr*(1-t)/.18 end
   tx=x+rad*(ux*cos(a)+uz*sin(a));tz=z+rad*(uz*cos(a)-ux*sin(a))
  elseif sh=='cap' then
   local a=math.acos(clamp(width/rr,-1,1))
   local f,b
   if t<.80 then local theta=a-2*a*t/.80;f,b=rr*cos(theta),rr*sin(theta)
   else f=width;b=-rr*sin(a)+2*rr*sin(a)*(t-.80)/.20 end
   tx=x+ux*f+uz*b;tz=z+uz*f-ux*b
  elseif sh=='cone' then
   local a,rad
   if t<.12 then a=angle;rad=width+(rr-width)*t/.12
   elseif t<.50 then a=angle-2*angle*(t-.12)/.38;rad=rr
   elseif t<.62 then a=-angle;rad=rr-(rr-width)*(t-.50)/.12
   else a=-angle-(2*PI-2*angle)*(t-.62)/.38;rad=width end
   tx=x+rad*(ux*cos(a)+uz*sin(a));tz=z+rad*(uz*cos(a)-ux*sin(a))
  else
   local f=t*4;local l,b;local low=sh=='rect' and 0 or -width
   if f<1 then l=low+(rr-low)*f;b=width elseif f<2 then l=rr;b=width-2*width*(f-1)
   elseif f<3 then l=rr-(rr-low)*(f-2);b=-width else l=low;b=-width+2*width*(f-3) end
   tx=x+ux*l-uz*b;tz=z+uz*l+ux*b
  end
  local sx,sy=call(TheSim,'GetScreenPos',tx,.10,tz)
  return sx,sy
 end
 -- Native HUD space is y-up; positive UITransform rotation is clockwise.
 -- Clip segments to the safe gameplay rectangle, excluding status and inventory.
 local lx,hx,ly,hy=24*sc,sw-24*sc,112*sc,shh-92*sc
 local function finite(v) return type(v)=='number' and v==v and abs(v)<math.huge end
 local function clip(ax,ay,bx,by)
  if not (finite(ax) and finite(ay) and finite(bx) and finite(by)) or hy<=ly or hx<=lx then return end
  local dx,dy=bx-ax,by-ay;local ta,tb=0,1
  if dx==0 then if ax<lx or ax>hx then return end
  else local u,v=(lx-ax)/dx,(hx-ax)/dx;if u>v then u,v=v,u end;ta=math.max(ta,u);tb=math.min(tb,v) end
  if dy==0 then if ay<ly or ay>hy then return end
  else local u,v=(ly-ay)/dy,(hy-ay)/dy;if u>v then u,v=v,u end;ta=math.max(ta,u);tb=math.min(tb,v) end
  if ta>tb then return end
  return ax+dx*ta,ay+dy*ta,ax+dx*tb,ay+dy*tb
 end
 local function line(w,ax,ay,bx,by,col)
  ax,ay,bx,by=clip(ax,ay,bx,by)
  if not ax then if w._tkProjected then w._tkProjected=false;w:Hide() end;return end
  local dx,dy=(bx-ax)/sc,(by-ay)/sc
  local px,py=((ax+bx)/2-sw/2)/sc,((ay+by)/2-shh/2)/sc
  if w._tkPX~=px or w._tkPY~=py then w._tkPX,w._tkPY=px,py;w:SetPosition(px,py,0) end
  local length=sqrt(dx*dx+dy*dy)+.7
  if type(w.SetRotation)=='function' then
   local a=math.atan2 and math.atan2(dy,dx) or (dx==0 and (dy>=0 and PI/2 or -PI/2) or math.atan(dy/dx)+(dx<0 and PI or 0))
   a=-a*180/PI
   if w._tkAngle~=a then w._tkAngle=a;w:SetRotation(a) end
   local thick=col==1 and 1.7 or col==3 and 3.2 or 2.8
   if w._tkLength~=length or w._tkThickness~=thick then w._tkLength,w._tkThickness=length,thick;w:SetSize(length,thick) end
  end
  if w._tkColor~=col then w._tkColor=col;if col==1 then w:SetTint(.95,.68,.32,.50) elseif col==4 then w:SetTint(.98,.64,.23,.88) elseif col==3 then w:SetTint(.52,.86,.54,.93) else w:SetTint(.91,.32,.20,.88) end end
  if not w._tkProjected then w._tkProjected=true;w:Show() end
 end
 firstx,firsty=vertex(0);prevx,prevy=firstx,firsty
 for i,w in ipairs(q.dots) do
  local bx,by;if i==count then bx,by=firstx,firsty else bx,by=vertex(i) end
  line(w,prevx,prevy,bx,by,sh=='reach' and 1 or q.phaseStyle=='windup' and 4 or 2);prevx,prevy=bx,by
 end
 q.guide=q.guide+dt
 if q.guide>=.18 then q.guide=0;guide(p,q,sh,x,z,rr,ux,uz,angle,width) end
 local px,_,pz=pos(p)
 if q.gx and px and guideable(q,sh) and inside(px,pz,sh,x,z,rr,ux,uz,angle,width) and not inside(q.gx,q.gz,sh,x,z,rr,ux,uz,angle,width) then
  local ax,ay=call(TheSim,'GetScreenPos',px,.15,pz)
  local bx,by=call(TheSim,'GetScreenPos',q.gx,.15,q.gz)
  ax,ay,bx,by=clip(ax,ay,bx,by)
  if ax then
   local dx,dy=bx-ax,by-ay;local len=sqrt(dx*dx+dy*dy)
   if len>6*sc then
    local ux,uy=dx/len,dy/len;local head=math.min(13*sc,len*.45);local wing=head*.54
    line(q.path[1],ax,ay,bx,by,3)
    line(q.path[2],bx,by,bx-ux*head-uy*wing,by-uy*head+ux*wing,3)
    line(q.path[3],bx,by,bx-ux*head+uy*wing,by-uy*head-ux*wing,3)
    q.pathShown=true
    local ex,ey=call(TheSim,'GetScreenPos',q.gx,.65,q.gz)
    if finite(ex) and finite(ey) and ex>lx+30*sc and ex<hx-30*sc and ey>ly+10*sc and ey<hy-10*sc then projection(q.safe,q.gx,q.gz,sw,shh,sc,.65)
    else q.safe._tkProjected=false;q.safe:Hide() end
   else ax=nil end
  end
  if not ax and q.pathShown then q.pathShown=false;for _,w in ipairs(q.path) do w._tkProjected=false;w:Hide() end;q.safe._tkProjected=false;q.safe:Hide() end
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
 if q.detect>=.05 then
  q.detect=0
  local e,r,priority,count,localCount=nil,nil,-1,0,0
  local px,_,pz=pos(p)
  local function plausiblePing(v,h)
   local x,_,z=pos(v);local hx,_,hz=pos(h)
   if not x or not hx then return false end
   local a=(call(v.Transform,'GetRotation') or 0)*PI/180
   local dx,dz=hx-x,hz-z;local d=dx*dx+dz*dz
   return d>=20 and d<=256 and dx*cos(a)-dz*sin(a)>0
  end
  local function lockedPing(v)
   for _,h in ipairs(q.hazards or {}) do if valid(h) and hazard(h)==icePing and plausiblePing(v,h) then
    -- Do not associate a shared FX with the wrong boss if two lances overlap.
    local owners=0
    for _,other in ipairs(q.near) do if valid(other) and detect(other)==deer[1] and plausiblePing(other,h) then owners=owners+1 end end
    if owners==1 then return true end
   end end
   return false
  end
  for _,v in ipairs(q.near) do
   if valid(v) and not dead(v) then local rr=detect(v)
    if rr and not (rr==deer[1] and lockedPing(v)) then
     count=count+1
     local rank=0;local sh,x,z,rad,ux,uz,ang,w=geometry(v,rr,p)
     local vx,_,vz=pos(v);local dist=px and vx and (px-vx)^2+(pz-vz)^2 or math.huge
     if px and sh and inside(px,pz,sh,x,z,rad,ux,uz,ang,w) then rank=4
     elseif target(v)==p then rank=3
     elseif px and sh and (px-x)^2+(pz-z)^2<=(rad+4)^2 then rank=2
     elseif dist<=100 then rank=1 end
     if rank>0 then localCount=localCount+1 end
     if rr.hazard then rank=rank+.3 end
     if rank>priority then e,r,priority=v,rr,rank end
    end
   end
  end
  if count~=q.activeCount or localCount~=q.localCount then q.gx,q.gz=nil,nil;q.guide=1 end
  q.activeCount,q.localCount=count,localCount
  if e~=q.active or r~=q.rule then q.gx,q.gz=nil,nil;q.guide=1 end
  q.active,q.rule=e,r
  local ph,style
  if e then ph,style=phase(e,r) end
  q.phaseStyle=style
  if q.alerts and e then
   local name=call(e,'GetDisplayName') or e.prefab or 'Босс'
   local str=r.label
   if str~=q.lastAlert then q.lastAlert=str;q.alert:SetString(str) end
   local sh=geometry(e,r,p)
   local desc=sh=='reach' and 'Дальность удара' or sh=='deercone' and 'Область шипов' or sh and ((r.shape=='target' or r.shape=='corridor') and 'Оценка траектории' or 'Граница зоны') or 'Зона недоступна'
   local msg=(ph or 'Атака')..' / '..(r.hazard and 'Реальная зона' or desc)
   if q.lastStyle~=style then q.lastStyle=style;if style=='windup' then q.edge:SetTint(.97,.68,.26,.92) else q.edge:SetTint(.91,.37,.22,.85) end end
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
