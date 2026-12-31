-- DST Toolkit 3.1 / native module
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
 local sm=e.sg and e.sg.statemem
 local locked=sm and (sm.target or sm.original_target)
 return locked or c and c.target or call(e.replica and e.replica.combat,'GetTarget')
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
  rule({'atk_stab'},{'attk_stab'},'Двойной укол','reach','ALTERGUARDIAN_PHASE3_STAB_HITRANGE',2),
  rule({'atk_beam'},{'attk_beam'},'Лунный луч',nil),
  rule({'atk_summon_pre','atk_summon_loop'},{'attk_stab2_pre','attk_stab2_loop'},'Лунные ловушки',nil)},
 eyeofterror={
  rule({'mouthcharge_loop','charge_loop'},{'charge_loop'},'Рывок','movingcircle','EYEOFTERROR_CHARGE_AOERANGE',1.75),
  rule({'chomp'},{'chomp'},'Укус','circle','EYEOFTERROR_AOERANGE',3),
  rule({'charge_pre'},{'charge_pre'},'Подготовка рывка',nil)},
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
profiles.mutated_deerclops=deer;profiles.deerclops_mutated=deer
profiles.stalker_atrium=profiles.stalker
profiles.stalker_forest=profiles.stalker
profiles.twinofterror1=profiles.eyeofterror
profiles.twinofterror2=profiles.eyeofterror
profiles.toadstool_dark=profiles.toadstool
profiles.mutatedbearger=profiles.bearger
profiles.mutated_bearger=profiles.bearger;profiles.bearger_mutated=profiles.bearger
profiles.mutatedwarg=profiles.warg
profiles.mutated_warg=profiles.warg;profiles.warg_mutated=profiles.warg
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
 [profiles.klaus[1]]={attack_chomp=35},[profiles.klaus[2]]={attack=16,quickattack=1},
 [profiles.alterguardian_phase3[1]]={atk_stab=29},[profiles.eyeofterror[2]]={chomp=25},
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
-- Actual networked Lunar Champion effects. The meteor lands at frame 31
-- with radius 2.25 + target physics radius; groundfx has a separate sleep pulse.
local meteor=rule({}, {},'Падение метеора','circle',nil,2.25);meteor.hazard='meteor'
local moonpulse=rule({}, {},'Лунное усыпление','circle','ALTERGUARDIAN_PHASE3_TRAP_AOERANGE',3);moonpulse.hazard='moonpulse'
local hazardRules={deerclops_icelance_ping_fx=icePing,mushroombomb=mushroom,mushroombomb_dark=mushroom,sporecloud=spores,alterguardian_phase3trapprojectile=meteor,alterguardian_phase3trapgroundfx=moonpulse}
local function hazard(e)
 local r=hazardRules[e.prefab]
 if e.entity and call(e.entity,'IsVisible')==false then return end
 if r==icePing then
  -- fade=2 means KillFX started. The real networked mark uses pre/loop animation.
  local fade=call(e.fade,'value')
  if fade==2 or anim(e,'target_fx_pst') then return end
  if anim(e,'target_fx_pre') or anim(e,'target_fx') or type(fade)=='number' and fade<2 then return r end
 elseif r==mushroom then
  -- First incoming projectile is not the landed bomb. Actual position is stable after land.
  if anim(e,'land') or anim(e,'grow1') or anim(e,'grow2') or anim(e,'grow3') or anim(e,'explode_pre') then return r end
 elseif r==meteor then
  if anim(e,'meteor_pre') then
   local f=call(e.AnimState,'GetCurrentAnimationFrame')
   if type(f)~='number' or f<33 then return r end
  end
 elseif r==moonpulse then
  if anim(e,'meteorground_pre') or anim(e,'meteorground_loop') then return r end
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
 [profiles.klaus[1]]={attack_chomp={35}},[profiles.klaus[2]]={attack_doubleclaw={16}},
 [profiles.alterguardian_phase3[1]]={attk_stab={29}},[profiles.eyeofterror[2]]={chomp={25}},
 [profiles.alterguardian_phase2[3]]={attk_chop={23}},
 [profiles.stalker[1]]={attack={32}},
 [profiles.toadstool[3]]={attack_pound_pre={36},attack_pound_loop={7}},
 [profiles.alterguardian_phase1[2]]={tantrum_pre={0,0,'windup'},tantrum_loop={8}},
 [profiles.alterguardian_phase2[2]]={attk_stab_pre={28}},
 [profiles.daywalker[1]]={atk_slam_pre={0,0,'windup'},atk_slam={26}},
 [profiles.daywalker2[3]]={atk_object={16}},
 [profiles.spiderqueen[1]]={atk={28,30}},[profiles.warg[3]]={atk={11}},
 [profiles.sharkboi[1]]={atk1={16},atk2={4},atk3={12}},
}
local function observed(e,r,knownAnim)
 local map=guestframes[r]
 if not map then return end
 for _,a in ipairs(r.anims) do
  local info=map[a]
  if info and (knownAnim==a or not knownAnim and anim(e,a)) then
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
local multiHost={
 [profiles.klaus[2]]={attack={16,27},quickattack={1,12}},
 [profiles.dragonfly[1]]={pound={2,9,20}},
 [profiles.alterguardian_phase3[1]]={atk_stab={29,45}},
}
local multiGuest={
 [profiles.klaus[2]]={attack_doubleclaw={16,27}},
 [profiles.dragonfly[1]]={taunt={2,9,20}},
 [profiles.alterguardian_phase3[1]]={attk_stab={29,45}},
}
local function nextHit(t,frames,first,guest)
 local step=FRAMES or 1/30
 if type(t)~='number' or t<0 then return end
 if frames then
  local last
  for i,hit in ipairs(frames) do
   if t<hit then
    if last and t-last<2 then return 'Удар','impact' end
    return i>1 and 'Повторный удар' or guest and 'Замах (аним.)' or 'Замах','windup',(hit-t)*step
   end
   last=hit
  end
  return guest and 'Удар (аним.)' or 'Удар','impact'
 end
 if first and first>0 then
  return t<first and (guest and 'Замах (аним.)' or 'Замах') or (guest and 'Удар (аним.)' or 'Удар'),
    t<first and 'windup' or 'impact',t<first and (first-t)*step or nil
 end
end
local function phase(e,r,frame,info,observedAlready)
 if r==icePing then return 'Точка удара','windup'
 elseif r==mushroom then return anim(e,'explode_pre') and 'Скорый взрыв' or 'Бомба на земле','windup'
 elseif r==spores then return 'Действует','impact'
 elseif r==meteor then
  local f=call(e.AnimState,'GetCurrentAnimationFrame');if type(f)~='number' then f=nil end
  return f and f>=31 and 'Падение' or 'Метеор падает',f and f>=31 and 'impact' or 'windup',type(f)=='number' and f<31 and (31-f)*(FRAMES or 1/30) or nil
 elseif r==moonpulse then return anim(e,'meteorground_pre') and 'Подготовка волны' or 'Действует',anim(e,'meteorground_pre') and 'windup' or 'impact'
 elseif r==profiles.eyeofterror[1] then return 'Рывок сейчас','impact'
 elseif r==profiles.eyeofterror[3] then return 'Замах','windup' end
 local s=state(e);local t=timing[r];local f=t and s and t[s]
 local elapsed=f and call(e.sg,'GetTimeInState')
 if type(elapsed)=='number' and elapsed>=0 then
  return nextHit(elapsed/(FRAMES or 1/30),multiHost[r] and multiHost[r][s],f,false)
 end
 if not s then
  if not observedAlready then frame,info=observed(e,r) end
  if info and info[3]=='windup' then return 'Замах (аним.)','windup' end
  if frame and info then
   local list
   if multiGuest[r] then for a,hits in pairs(multiGuest[r]) do if anim(e,a) then list=hits;break end end end
   return nextHit(frame,list,info[1],true)
  end
 end
 return 'Атака','unknown'
end
local generic_anims={'atk','attack','atk_pre','attack_pre','attack1','attack2','atk1','atk2','atk3','bite','chomp','charge_pre','charge_loop','pound','ground_pound','slam','atk_slam_pre','atk_slam','attack_loop','atk_loop'}
local generic=rule({},generic_anims,'Атака',nil)
local function matches(e,r,s)
 for _,v in ipairs(r.states) do if s==v then return true end end
 -- Host state names are definitive. Do not confuse recovery animations.
 if s then return false end
 for _,a in ipairs(r.anims) do if anim(e,a) then return true,a end end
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
  for _,r in ipairs(list) do local matched,animation=matches(e,r,s);if matched then
   local cutoff=endframe[r] and s and endframe[r][s]
   local elapsed=cutoff and call(e.sg,'GetTimeInState')
   if type(elapsed)=='number' and elapsed>=cutoff*(FRAMES or 1/30) then return end
   if not s then local frame,info=observed(e,r,animation);if frame and info and info[2] and info[2]>0 and frame>=info[2] then return end;return r,frame,info,true end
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
 if profiles[e.prefab] or tag(e,'epic') or tag(e,'boss') or tag(e,'shadowthrall') then return true end
 -- Only probe fallback profile tags on entities with a real combat component/replica.
 return ((e.components and e.components.combat) or (e.replica and e.replica.combat) or tag(e,'_combat')) and prof(e)~=nil or false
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
 local q={root=root,hud=p.HUD,zones=false,alerts=false,near={},dots={},path={},scan=0,detect=0,guide=0,active=nil,scanBoss={},scanBossDist={},scanHaz={},scanHazDist={},hazards={},obs={},prev={},samples={},hx={},hz={},hRadius={},offsetF={},offsetB={}}
 for i=1,40 do q.dots[i]=image(root,4,4,red) end
 for i=1,8 do q.path[i]=image(root,5,5,green) end
 q.safe=label(root,18,green);q.safe:SetString('Отход')
 q.zoneLabel=label(root,16,gold);q.zoneLabel:SetString('')
 q.banner=root:AddChild(require('widgets/widget')('CombatWarning'))
 q.banner:SetClickable(false);q.banner:SetPosition(0,176,0)
 q.bg=image(q.banner,280,38,{.10,.075,.05,.80});q.bg:Show()
 q.edge=image(q.banner,280,2,red);q.edge:SetPosition(0,18,0);q.edge:Show()
 q.left=image(q.banner,3,22,red);q.left:SetPosition(-138,0,0);q.left:Show()
 q.right=image(q.banner,3,22,red);q.right:SetPosition(138,0,0);q.right:Show()
 q.under=image(q.banner,90,1,gold);q.under:SetPosition(0,-18,0);q.under:Show()
 q.fxAge=0;q.fxClock=0;q.zoneAlpha=.88;q.arrowAlpha=.93
 q.alert=label(q.banner,17,gold);q.alert:SetPosition(0,7,0);q.alert:Show()
 q.detail=label(q.banner,13,white);q.detail:SetPosition(0,-10,0);q.detail:Show()
 q.promptbg=image(q.banner,224,18,{.10,.075,.05,.79});q.promptbg:SetPosition(0,-29,0)
 q.prompt=label(q.banner,15,white);q.prompt:SetPosition(0,-29,0)
 q.routeThreats={};q.routeCandidates={};q.routeSeen={}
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
local EXCLUDED={'INLIMBO','dead','isdead'}
local function nearest(arr,dist,n0,e,d)
 local i=n0
 if i==8 and d>=dist[8] then return n0 end
 if i<8 then i=i+1;n0=i end
 while i>1 and d<dist[i-1] do arr[i]=arr[i-1];dist[i]=dist[i-1];i=i-1 end
 arr[i]=e;dist[i]=d;return n0
end
local function scan(p,q)
 local x,y,z=pos(p);if not x then return end
 local found=call(TheSim,'FindEntities',x,y,z,32,nil,EXCLUDED) or {}
 -- Keep compatibility with mobile builds whose known boss prefab lacks epic tag.
 -- Only validate candidates, not every tree, item and visual FX in search radius.
 local a,ad,h,hd=q.scanBoss,q.scanBossDist,q.scanHaz,q.scanHazDist
 local na,nh=0,0
 for _,e in ipairs(found) do
  if e and e~=p and e.Transform then
   local ish=hazardRules[e.prefab]~=nil
   local candidate=ish or (not tag(e,'FX') and boss(e))
   if candidate and valid(e) and (ish or not dead(e)) then
    local ex,_,ez=pos(e)
    if ex then local d=(ex-x)^2+(ez-z)^2;if ish then nh=nearest(h,hd,nh,e,d) else na=nearest(a,ad,na,e,d) end end
   end
  end
 end
 local nr=0
 for i=1,nh do q.hazards[i]=h[i];nr=nr+1;q.near[nr]=h[i] end
 for i=nh+1,#q.hazards do q.hazards[i]=nil end
 for i=1,na do nr=nr+1;q.near[nr]=a[i] end
 for i=nr+1,#q.near do q.near[i]=nil end
 for i=na+1,#a do a[i]=nil;ad[i]=nil end
 for i=nh+1,#h do h[i]=nil;hd[i]=nil end
 q.detect=1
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
 local pr=radius(p);local pad=pr+.7
 if r.hazard then return 'circle',x,z,rr+((r==icePing or r==meteor) and pr or 0)+.20,ux,uz,0,0 end
 if r==deer[2] then
  return 'capsule',x+ux*1.25,z+uz*1.25,7.5,ux,uz,0,.7+pr+.2
 end
 if shape=='movingcircle' then
  local forward=3-rr
  return 'circle',x+ux*forward,z+uz*forward,rr+pr+.2,ux,uz,0,0
 end
 -- Deerclops has spikes up to 3 units behind him too; account for the one-unit spike hitbox.
 local rear=1.5+pad
 if shape=='deercone' then
  -- Source spike-centre sector is 35 degrees and rear disk radius 3.
  -- Geometry is dilated by physical spike radius + player radius + small margin.
  return shape,x,z,rr,ux,uz,35*PI/180,1+pr+.15
 end
 if shape=='rect' then
  local half=tuning('SHADOWTHRALL_HORNS_BISHIBASHI_WIDTH')
  if not half then return end
  return shape,x,z,rr+pr+.15,ux,uz,0,half+pr+.15
 end
 if shape=='sector' then
  local st=state(e);local offset=st=='attack' or (not st and anim(e,'atk'))
  offset=offset and 1 or .5
  return shape,x+ux*offset,z+uz*offset,rr+pr+.15,ux,uz,PI/2,0
 elseif shape=='cap' then
  local offset=r==profiles.sharkboi[1] and 2 or 1
  local cut=cos((r.angle or 120)*PI/180)*rr
  return shape,x+ux*offset,z+uz*offset,rr+pr+.15,ux,uz,0,cut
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
 if sh=='capsule' then local along=clamp(f,0,r);local lx,lz=dx-ux*along,dz-uz*along;return lx*lx+lz*lz<=width*width end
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
local function staticGuide(r,sh)
 if not r or not sh then return false end
 if r.hazard then return true end
 if sh=='deercone' or sh=='sector' or sh=='cap' or sh=='rect' then return true end
 if sh~='circle' then return false end
 return r==profiles.bearger[1] or r==profiles.bearger[2]
  or r==profiles.dragonfly[1] or r==profiles.toadstool[3]
  or r==profiles.alterguardian_phase1[2] or r==profiles.daywalker[1] or r==profiles.eyeofterror[2]
end
local function guideable(q,sh)
 if (q.localCount or 0)<1 or q.uncertainRoute then return false end
 if staticGuide(q.rule,sh) then return true end
 -- Single-target reach is only an approximate retreat direction, never green.
 return (q.localCount or 0)==1 and (sh=='reach' and q.targeted==true or sh=='capsule' and q.rule==deer[2])
end
local dirx,dirz={},{}
for i=1,24 do local a=(i-1)*PI/12;dirx[i],dirz[i]=cos(a),sin(a) end
local function guide(p,q,sh,x,z,r,ux,uz,angle,width)
 local previousX,previousZ=q.gx,q.gz
 q.gx,q.gz=nil,nil;q.routeLength=nil
 local px,_,pz=pos(p);if not px then return end
 if not inside(px,pz,sh,x,z,r,ux,uz,angle,width) or not guideable(q,sh) then return end
 if call(p,'GetCurrentPlatform') then return end
 local threats=q.routeThreats;local nr=0
 -- Refresh geometry from actual positions. Unknown nearby attacks suppress the
 -- route. Multiple known, static hazards can be exited together.
 for _,t in ipairs(threats) do
  local a,b,c,d,e,f,g,h=geometry(t.e,t.r,p)
  t.sh,t.x,t.z,t.r0,t.ux,t.uz,t.angle,t.width=a,b,c,d,e,f,g,h
  if not a then return end
  t.start=inside(px,pz,a,b,c,d,e,f,g,h)
  t.bx,_,t.bz=pos(t.e);t.body=t.r.hazard and 0 or radius(t.e)+radius(p)+.1
  t.before=t.bx and (px-t.bx)^2+(pz-t.bz)^2 or math.huge
  nr=nr+1
 end
 if nr==0 then return end
 local function outside(tx,tz)
  for _,t in ipairs(threats) do
   if inside(tx,tz,t.sh,t.x,t.z,t.r0,t.ux,t.uz,t.angle,t.width) then return false end
  end
  return true
 end
 local candidates=q.routeCandidates;local count=0
 -- Find each direction's first fully clear point. The additional margin avoids
 -- stopping on the edge; test the whole path, not only its endpoint.
 for i=1,24 do
  local cx,cz=dirx[i],dirz[i]
  for j=1,34 do
   local d=j*.75
   if outside(px+cx*d,pz+cz*d) and outside(px+cx*(d-.45),pz+cz*(d-.45)) then
    count=count+1;local c=candidates[count] or {};candidates[count]=c
    c.dx,c.dz,c.d,c.i=cx*d,cz*d,d,i
    -- Stable preference: keep a modest bias toward the previous direction,
    -- but only if still checked and nearly as short as alternative paths.
    local bias=0;if previousX then
     local ox,oz=previousX-px,previousZ-pz;local len=sqrt(ox*ox+oz*oz)
     if len>.01 then bias=.45*(cx*ox+cz*oz)/len end
    end
    c.score=d-bias
    break
   end
  end
 end
 for i=count+1,#candidates do candidates[i]=nil end
 table.sort(candidates,function(a,b)return a.score==b.score and a.i<b.i or a.score<b.score end)
 local budget=96
 local exited=q.routeSeen
 local loco=p.components and p.components.locomotor
 local pf=TheWorld and TheWorld.Pathfinder
 local function route(c)
  for i=1,nr do exited[i]=not threats[i].start end
  local steps=math.max(1,math.ceil(c.d/.65))
  for j=1,steps do
   local tx,tz=px+c.dx*j/steps,pz+c.dz*j/steps
   for i,t in ipairs(threats) do
    if t.bx and t.body>0 then local ds=(tx-t.bx)^2+(tz-t.bz)^2;if ds<t.body*t.body and ds<t.before then return false end end
    local within=inside(tx,tz,t.sh,t.x,t.z,t.r0,t.ux,t.uz,t.angle,t.width)
    if within and exited[i] then return false elseif not within then exited[i]=true end
   end
   budget=budget-1;if budget<0 or not pass(tx,tz) then return false end
  end
  -- Native path clear rejects walls/obstacles if pathfinder is available.
  if pf and call(pf,'IsClear',px,0,pz,px+c.dx,0,pz+c.dz,loco and loco.pathcaps)==false then return false end
  return true
 end
 for _,c in ipairs(candidates) do
  if route(c) then q.gx,q.gz=px+c.dx,pz+c.dz;q.routeLength=c.d;return end
  if budget<0 then return end
 end
end
-- Local polygon coordinates are independent of moving camera/boss position.
-- Recompute only when its radius/shape changes; project every UI frame.
local N=40
local function offsets(q,sh,rr,angle,width)
 if q.offsetShape==sh and q.offsetR==rr and q.offsetA==angle and q.offsetW==width then return end
 q.offsetShape,q.offsetR,q.offsetA,q.offsetW=sh,rr,angle,width
 for i=0,N-1 do
  local t=i/N;local f,b
  if sh=='circle' or sh=='reach' then local a=t*2*PI;f,b=rr*cos(a),-rr*sin(a)
  elseif sh=='deercone' then local a=t*2*PI-PI;local rad=deerlimit(a,rr,angle,width);f,b=rad*cos(a),rad*sin(a)
  elseif sh=='capsule' then
   if t<.25 then f=rr*t/.25;b=width
   elseif t<.5 then local a=PI/2-PI*(t-.25)/.25;f=rr+width*cos(a);b=width*sin(a)
   elseif t<.75 then f=rr*(1-(t-.5)/.25);b=-width
   else local a=-PI/2-PI*(t-.75)/.25;f=width*cos(a);b=width*sin(a) end
  elseif sh=='sector' then
   local a,rad
   if t<.18 then a=angle;rad=rr*t/.18
   elseif t<.82 then a=angle-2*angle*(t-.18)/.64;rad=rr
   else a=-angle;rad=rr*(1-t)/.18 end
   f,b=rad*cos(a),rad*sin(a)
  elseif sh=='cap' then
   local a=math.acos(clamp(width/rr,-1,1))
   if t<.80 then local theta=a-2*a*t/.80;f,b=rr*cos(theta),rr*sin(theta)
   else f=width;b=-rr*sin(a)+2*rr*sin(a)*(t-.80)/.20 end
  elseif sh=='cone' then
   local a,rad
   if t<.12 then a=angle;rad=width+(rr-width)*t/.12
   elseif t<.50 then a=angle-2*angle*(t-.12)/.38;rad=rr
   elseif t<.62 then a=-angle;rad=rr-(rr-width)*(t-.50)/.12
   else a=-angle-(2*PI-2*angle)*(t-.62)/.38;rad=width end
   f,b=rad*cos(a),rad*sin(a)
  else
   local t4=t*4;local low=sh=='rect' and 0 or -width
   if t4<1 then f=low+(rr-low)*t4;b=-width elseif t4<2 then f=rr;b=-width+2*width*(t4-1)
   elseif t4<3 then f=rr-(rr-low)*(t4-2);b=width else f=low;b=width-2*width*(t4-3) end
  end
  q.offsetF[i],q.offsetB[i]=f,b
 end
end
local function finite(v) return type(v)=='number' and v==v and abs(v)<math.huge end
local function clip(q,ax,ay,bx,by)
 local lx,hx,ly,hy=q.lx,q.hxSafe,q.ly,q.hy
 if not (finite(ax) and finite(ay) and finite(bx) and finite(by)) or hy<=ly or hx<=lx then return end
 local dx,dy=bx-ax,by-ay;local ta,tb=0,1
 if dx==0 then if ax<lx or ax>hx then return end
 else local u,v=(lx-ax)/dx,(hx-ax)/dx;if u>v then u,v=v,u end;ta=math.max(ta,u);tb=math.min(tb,v) end
 if dy==0 then if ay<ly or ay>hy then return end
 else local u,v=(ly-ay)/dy,(hy-ay)/dy;if u>v then u,v=v,u end;ta=math.max(ta,u);tb=math.min(tb,v) end
 if ta>tb then return end
 return ax+dx*ta,ay+dy*ta,ax+dx*tb,ay+dy*tb
end
local function changed(a,b,epsilon) return a==nil or abs(a-b)>epsilon end
local function line(q,w,ax,ay,bx,by,col)
 -- Avoid clipping arithmetic completely for points already safely on screen.
 if not (finite(ax) and finite(ay) and finite(bx) and finite(by) and
  ax>=q.lx and ax<=q.hxSafe and bx>=q.lx and bx<=q.hxSafe and ay>=q.ly and ay<=q.hy and by>=q.ly and by<=q.hy) then ax,ay,bx,by=clip(q,ax,ay,bx,by) end
 if not ax then if w._tkProjected then w._tkProjected=false;w:Hide() end;return end
 local sc=q.scale
 local dx,dy=(bx-ax)/sc,(by-ay)/sc
 local px,py=((ax+bx)/2-q.sw/2)/sc,((ay+by)/2-q.sh/2)/sc
 if changed(w._tkPX,px,.05) or changed(w._tkPY,py,.05) then w._tkPX,w._tkPY=px,py;w:SetPosition(px,py,0) end
 if type(w.SetRotation)=='function' then
  -- Same shape on a translating camera: native angle/size unchanged; skip atan2/sqrt.
  if changed(w._tkDX,dx,.05) or changed(w._tkDY,dy,.05) or w._tkColor~=col then
   w._tkDX,w._tkDY=dx,dy
   local length=sqrt(dx*dx+dy*dy)+.7
   local a=math.atan2 and math.atan2(dy,dx) or (dx==0 and (dy>=0 and PI/2 or -PI/2) or math.atan(dy/dx)+(dx<0 and PI or 0))
   a=-a*180/PI
   if changed(w._tkAngle,a,.05) then w._tkAngle=a;w:SetRotation(a) end
   local thick=col==1 and 1.7 or (col==3 or col==5) and 4 or 2.8
   if changed(w._tkLength,length,.05) or w._tkThickness~=thick then w._tkLength,w._tkThickness=length,thick;w:SetSize(length,thick) end
  end
 end
 -- Color/opacity-only animation: never scale or displace the true danger line.
 local alpha=col==1 and .50 or (col==3 or col==5) and q.arrowAlpha or q.zoneAlpha
 if w._tkColor~=col or w._tkAlpha~=alpha then
  w._tkColor,w._tkAlpha=col,alpha
  if col==1 then w:SetTint(.95,.68,.32,alpha) elseif col==4 then w:SetTint(.98,.64,.23,alpha)
  elseif col==3 then w:SetTint(.52,.86,.54,alpha) elseif col==5 then w:SetTint(.98,.76,.35,alpha) else w:SetTint(.91,.32,.20,alpha) end
 end
 if not w._tkProjected then w._tkProjected=true;w:Show() end
end
local function projectVertex(q,i,x,z,ux,uz)
 local f,b=q.offsetF[i],q.offsetB[i]
 return call(TheSim,'GetScreenPos',x+ux*f+uz*b,.10,z+uz*f-ux*b)
end
local function draw(p,q,dt)
 local e,r=q.active,q.rule
 if not q.zones or not valid(e) or not r then hideZones(q);return end
 local sh,x,z,rr,ux,uz,angle,width=geometry(e,r,p)
 if not sh then hideZones(q);return end
 local sw,shh=call(TheSim,'GetScreenSize');if not finite(sw) or not finite(shh) then hideZones(q);return end
 local sc=math.min(sw/1280,shh/720);if sc<=0 then hideZones(q);return end
 q.sw,q.sh,q.scale=sw,shh,sc
 q.lx,q.hxSafe,q.ly,q.hy=24*sc,sw-24*sc,112*sc,shh-92*sc
 local lx,hx,ly,hy=q.lx,q.hxSafe,q.ly,q.hy
 q.zoneShown=true
 offsets(q,sh,rr,angle,width)
 -- A circle doesn't rotate with the creature; preserve exact previous vertex ordering.
 local vu,vz=ux,uz;if sh=='circle' or sh=='reach' then vu,vz=1,0 end
 local firstx,firsty=projectVertex(q,0,x,z,vu,vz)
 local prevx,prevy=firstx,firsty
 local col=sh=='reach' and 1 or q.phaseStyle=='windup' and 4 or 2
 for i=1,N do
  local bx,by;if i==N then bx,by=firstx,firsty else bx,by=projectVertex(q,i,x,z,vu,vz) end
  line(q,q.dots[i],prevx,prevy,bx,by,col);prevx,prevy=bx,by
 end
 q.guide=q.guide+dt
 if q.guide>=.12 then q.guide=0;guide(p,q,sh,x,z,rr,ux,uz,angle,width) end
 local px,_,pz=pos(p)
 if q.gx and #q.routeThreats>1 then
  for _,t in ipairs(q.routeThreats) do
   if t.e~=e then
    local ts,tx,tz,tr,tu,tv,ta,tw=geometry(t.e,t.r,p)
    if not ts or inside(q.gx,q.gz,ts,tx,tz,tr,tu,tv,ta,tw) then q.gx,q.gz=nil,nil;q.guide=1;break end
   end
  end
 end
 if q.gx and px and guideable(q,sh) and inside(px,pz,sh,x,z,rr,ux,uz,angle,width) and not inside(q.gx,q.gz,sh,x,z,rr,ux,uz,angle,width) then
  local ax,ay=call(TheSim,'GetScreenPos',px,.15,pz)
  local bx,by=call(TheSim,'GetScreenPos',q.gx,.15,q.gz)
  ax,ay,bx,by=clip(q,ax,ay,bx,by)
  if ax then
   local dx,dy=bx-ax,by-ay;local len=sqrt(dx*dx+dy*dy)
   if len>6*sc then
    local ux,uy=dx/len,dy/len;local head=math.min(18*sc,len*.50);local wing=head*.60;local arrow=(sh=='reach' or sh=='capsule') and 5 or 3
    line(q,q.path[1],ax,ay,bx,by,arrow)
    line(q,q.path[2],bx,by,bx-ux*head-uy*wing,by-uy*head+ux*wing,arrow)
    line(q,q.path[3],bx,by,bx-ux*head+uy*wing,by-uy*head-ux*wing,arrow)
    if q.safeKind~=arrow then q.safeKind=arrow;q.safeAlpha=nil;q.safe:SetString(arrow==5 and 'Отойти' or 'Отход') end
    q.pathShown=true
    local ex,ey=call(TheSim,'GetScreenPos',q.gx,.65,q.gz)
    if finite(ex) and finite(ey) and ex>lx+30*sc and ex<hx-30*sc and ey>ly+10*sc and ey<hy-10*sc then projection(q.safe,q.gx,q.gz,sw,shh,sc,.65)
    else q.safe._tkProjected=false;q.safe:Hide() end
   else ax=nil end
  end
  if not ax and q.pathShown then q.pathShown=false;for _,w in ipairs(q.path) do w._tkProjected=false;w:Hide() end;q.safe._tkProjected=false;q.safe:Hide() end
 elseif q.pathShown then q.pathShown=false;for _,w in ipairs(q.path) do w._tkProjected=false;w:Hide() end;q.safe._tkProjected=false;q.safe:Hide() end
end
-- Lightweight cosmetic clock. Detected phase changes are immediate; the pulse
-- is not a countdown and never invents impact timing. Quantized opacity avoids
-- writing color every frame on every segment (geometry still projects each frame).
local function animateWarning(q,dt)
 if not q.active or not q.rule then q.fxAge=0;return end
 q.fxAge=math.min(100,q.fxAge+dt);q.fxClock=(q.fxClock+dt)%20
 local style=q.phaseStyle
 local hz=style=='windup' and 1.65 or style=='impact' and 2.2 or .85
 local wave=.5+.5*cos(q.fxClock*2*PI*hz)
 local intro=math.max(0,1-q.fxAge/.22);intro=intro*intro
 local beat=math.max(wave,intro)
 q.zoneAlpha=.74+math.floor(beat*5+.5)*.045
 q.arrowAlpha=.84+math.floor((.5+.5*cos(q.fxClock*2*PI*.85))*4+.5)*.035
 if q.alerts and q.bannerShown then
  local a=.80+math.floor(beat*5+.5)*.04
  if q.bannerAlpha~=a or q.bannerStyle~=style then
   q.bannerAlpha,q.bannerStyle=a,style
   local r,g,b=.91,.37,.22;if style=='windup' then r,g,b=.98,.69,.32 end
   q.edge:SetTint(r,g,b,a);q.left:SetTint(r,g,b,a);q.right:SetTint(r,g,b,a)
   q.under:SetTint(r,g,b,.30+(a-.80)*2.5)
   q.bg:SetTint(.10,.075,.05,.80+(a-.80)*.4)
   q.alert:SetColour(style=='windup' and .99 or 1,style=='windup' and .79 or .74,style=='windup' and .44 or .53,1)
  end
 end
 if q.pathShown and q.safeAlpha~=q.arrowAlpha then q.safeAlpha=q.arrowAlpha;if q.safeKind==5 then q.safe:SetColour(.98,.76,.35,q.arrowAlpha) else q.safe:SetColour(.52,.86,.54,q.arrowAlpha) end end
end
local function update(p,q,dt)
 if ThePlayer~=p or not valid(p) or p._tkDanger~=q or p.HUD~=q.hud then
  if not q.closed then q.closed=true;if q.root.StopUpdating then q.root:StopUpdating() end
  if q.task then q.task:Cancel();q.task=nil end
  if p._tkDanger==q then p._tkDanger=nil end
  q.root:Kill() end;return
 end
 dt=math.min(.1,math.max(0,tonumber(dt) or .016))
 q.detect=q.detect+dt
 if q.active and (not valid(q.active) or tag(q.active,'isdead') or q.rule and q.rule.hazard and not hazard(q.active)) then q.detect=1 end
 if q.detect>=.05 then
  q.detect=0
  local e,r,priority,count,localCount=nil,nil,-1,0,0
  local px,_,pz=pos(p)
  local obs,prev,pool=q.obs,q.prev,q.samples
  for k in pairs(obs) do obs[k]=nil end
  local used=0
  for _,v in ipairs(q.near) do if valid(v) and not dead(v) then
   local rr,frame,info,seen=detect(v)
   if rr then
    used=used+1;local o=pool[used];if not o then o={};pool[used]=o end
    o.rule,o.frame,o.info,o.seen=rr,frame,info,seen;o.linkOwner=nil;obs[v]=o
   end
  end end
  local function plausiblePing(v,h)
   local x,_,z=pos(v);local hx,_,hz=pos(h)
   if not x or not hx then return false end
   local a=(call(v.Transform,'GetRotation') or 0)*PI/180
   local dx,dz=hx-x,hz-z;local d=dx*dx+dz*dz
   return d>=20 and d<=256 and dx*cos(a)-dz*sin(a)>0
  end
  -- Map each lock FX to a unique plausible attacker once; don't repeatedly query animations.
  for _,h in ipairs(q.hazards) do if obs[h] and obs[h].rule==icePing then
   local owner,owners=nil,0
   for _,v in ipairs(q.near) do if obs[v] and obs[v].rule==deer[1] and plausiblePing(v,h) then owner=v;owners=owners+1 end end
   if owners==1 then obs[owner].dedup=true;obs[h].linkOwner=owner end
  end end
  local membership=false;local ph,style,remaining;local targeted=false;local inZone=false;local nroute=0;local uncertain,approx=false,false;local threats=q.routeThreats
  for _,v in ipairs(q.near) do local o=obs[v]
   if o and not o.dedup then
    local rr=o.rule
    count=count+1
    local rank=0;local sh,x,z,rad,ux,uz,ang,w=geometry(v,rr,p)
    local vx,_,vz=pos(v);local dist=px and vx and (px-vx)^2+(pz-vz)^2 or math.huge
    if px and sh and inside(px,pz,sh,x,z,rad,ux,uz,ang,w) then rank=4
    elseif target(v)==p then rank=3
    elseif px and sh and (px-x)^2+(pz-z)^2<=(rad+4)^2 then rank=2
    elseif dist<=100 then rank=1 end
    local own=target(v)==p
    if rank>0 then
     localCount=localCount+1
     if staticGuide(rr,sh) or sh=='reach' and own or sh=='capsule' and rr==deer[2] then
      if sh=='reach' or sh=='capsule' then approx=true end;nroute=nroute+1;local t=threats[nroute] or {};threats[nroute]=t;t.e,t.r=v,rr
     else uncertain=true end
     local score=rank+(rr.hazard and .3 or 0)-math.min(dist,1000)*.0001
     if score>priority then e,r,priority=v,rr,score;q.selectedShape=sh;ph,style,remaining=phase(v,rr,o.frame,o.info,o.seen);targeted=own;inZone=rank==4
      if o.linkOwner and obs[o.linkOwner] then local a=obs[o.linkOwner];local _,_,t=phase(o.linkOwner,a.rule,a.frame,a.info,a.seen);remaining=t end
     end
    elseif rr.hazard and sh then nroute=nroute+1;local t=threats[nroute] or {};threats[nroute]=t;t.e,t.r=v,rr end
    if prev[v]~=rr then membership=true end
   end
  end
  for v in pairs(prev) do if not obs[v] or obs[v].dedup then membership=true end;prev[v]=nil end
  for v,o in pairs(obs) do if not o.dedup then prev[v]=o.rule end;o.dedup=nil end
  if membership or count~=q.activeCount or localCount~=q.localCount then q.gx,q.gz=nil,nil;q.guide=1 end
  for i=nroute+1,#threats do threats[i]=nil end
  q.activeCount,q.localCount=count,localCount;q.uncertainRoute=uncertain or localCount>1 and approx
  q.targeted,q.inZone=targeted,inZone;q.remaining=remaining
  if e~=q.active or r~=q.rule then q.gx,q.gz=nil,nil;q.guide=1;q.fxAge=0;q.fxClock=0
  elseif style~=q.phaseStyle then q.fxAge=0;q.fxClock=0 end
  q.active,q.rule=e,r;q.phaseStyle=style
  if q.alerts and e then
   local str=r.label
   if str~=q.lastAlert then q.lastAlert=str;q.alert:SetString(str) end
   local sh=q.selectedShape
   local desc=sh=='reach' and 'Дальность удара' or r.shape=='movingcircle' and 'Текущая зона рывка' or sh=='deercone' and 'Область шипов' or sh and ((r.shape=='target' or r.shape=='corridor') and 'Оценка траектории' or 'Граница зоны') or 'Зона недоступна'
   local msg=(ph or 'Атака')..' / '..(r.hazard and 'Реальная зона' or desc)
   if q.lastStyle~=style then q.lastStyle=style;q.bannerAlpha=nil end
   if msg~=q.lastDetail then q.lastDetail=msg;q.detail:SetString(msg) end
   if not q.bannerShown then q.bannerShown=true;q.bannerAlpha=nil;q.banner:Show() end
  elseif q.bannerShown then q.bannerShown=false;q.banner:Hide() end
 end
 animateWarning(q,dt)
 draw(p,q,dt)
 if q.alerts and q.bannerShown then
  local status
  if q.selectedShape=='reach' then status=q.targeted and (q.inZone and 'ОТОЙДИ' or 'ВНЕ ДАЛЬНОСТИ') or 'ДАЛЬНОСТЬ УДАРА'
  elseif q.inZone then status=q.selectedShape=='capsule' and 'В СТОРОНУ ОТ ЛУЧА' or 'ВЫЙДИ ИЗ ЗОНЫ'
  elseif q.selectedShape then status='ВНЕ КОНТУРА'
  elseif q.targeted then status='ЦЕЛЬ АТАКИ' end
  local time=q.remaining
  if type(time)=='number' and time>0 and time<10 then
   -- observed engine frame, not an extrapolated timer. Guest latency remains unknown.
   local speed=call(p.components and p.components.locomotor,'GetRunSpeed')
   if q.inZone and q.pathShown and q.routeLength and n(speed) and q.routeLength/speed+.15>=time then status='БЕГИ СЕЙЧАС' end
   local t='≈ '..string.format('%.1f',math.max(.1,time))..' с'
   status=status and status..'  •  '..t or 'До удара '..t
  end
  if status then
   if q.promptText~=status then q.promptText=status;q.prompt:SetString(status) end
   local urgent=q.targeted or q.inZone and q.selectedShape~='reach'
   if q.promptUrgent~=urgent then q.promptUrgent=urgent;if urgent then q.prompt:SetColour(1,.70,.42,1) else q.prompt:SetColour(.91,.91,.79,1) end end
   if not q.promptShown then q.promptShown=true;q.promptbg:Show();q.prompt:Show() end
  elseif q.promptShown then q.promptShown=false;q.prompt:Hide();q.promptbg:Hide() end
 elseif q.promptShown then q.promptShown=false;q.prompt:Hide();q.promptbg:Hide()
 end
end
local function stop(p,q)
 if q.closed then return end;q.closed=true
 if q.task then q.task:Cancel();q.task=nil end
 if q.root then if q.root.StopUpdating then q.root:StopUpdating() end;q.root:Kill() end
 if p._tkDanger==q then p._tkDanger=nil end
end
return function(key,on)
 if key~='zones' and key~='alerts' then return false end
 local p=ThePlayer;if not p or not p.HUD then return false end
 local q=p._tkDanger
 local oldZones,oldAlerts=false,false
 if q and (q.closed or q.hud~=p.HUD) then oldZones,oldAlerts=q.zones,q.alerts;stop(p,q);q=nil end
 if not q and not on and not (key=='zones' and oldAlerts or key=='alerts' and oldZones) then return true end
 if not q then
  q=make(p);q.zones,q.alerts=oldZones,oldAlerts;p._tkDanger=q
  scan(p,q)
  q.task=p:DoPeriodicTask(.35,function()if p._tkDanger==q and ThePlayer==p then scan(p,q) else stop(p,q) end end)
  function q.root:OnUpdate(dt) update(p,q,dt) end
  q.root:StartUpdating()
 end
 q[key]=on==true
 if not q.zones then hideZones(q);q.gx,q.gz=nil,nil end
 if not q.alerts then q.bannerShown=false;q.banner:Hide() end
 if not q.zones and not q.alerts then stop(p,q) else q.detect=1;update(p,q,.016) end
 return true
end
