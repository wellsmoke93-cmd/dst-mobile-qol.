-- DST Toolkit 3.6 / native module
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
local bear=profiles.bearger
local buttPre=rule({'butt_pre','running_butt_pre'},{'butt_pre_L','butt_pre_R'},'Обратный прыжок','buttprep',nil,6.5)
local butt=rule({'butt'},{'butt'},'Удар прыжком','buttspin',nil,6.5)
local buttPost=rule({'butt_pst'},{'butt_pst'},'Волна приземления','buttpost',nil,6.5)
bear[#bear+1]=buttPre;bear[#bear+1]=butt;bear[#bear+1]=buttPost
-- This is an advisory envelope, NOT a committed attack or a guessed cooldown.
local prepBear=rule({}, {},'Барсук: готовься','prep',nil,7.0)
local prepOther=rule({}, {},'Босс: готовься','prep')
prepBear.prep=true;prepOther.prep=true
-- Build 768999 (2026-12-22), source snapshot CN-DST-DEVELOPER/scripts.
-- Extension rules are kept separate so the stable 3.2 profile indices remain intact.
local extensions,extraRules={},{}
local function ext(names,states,anims,label,shape,rr,opts)
 local r=rule(states,anims,label,shape,nil,rr)
 for k,v in pairs(opts or {}) do r[k]=v end
 extraRules[#extraRules+1]=r
 for name in names:gmatch('%S+') do
  local a=extensions[name] or {};extensions[name]=a;a[#a+1]=r
  if not profiles[name] then profiles[name]={} end
 end
 return r
end
local function h(st,frame,finish) return {[st]={frame,finish}} end
local function g(anim,frame,finish) return {[anim]={frame,finish}} end
-- All giant entries in the latest scrapbook, plus phases, combat subentities and minibosses.
profiles.alterguardian_phase1_lunarrift=profiles.alterguardian_phase1
local scion='alterguardian_phase4_lunarrift'
ext(scion,{'slam'},{'slam'},'Двойной лунный удар','twinlobes',5,{offset=3,arc=45,phys=true,tracking=true,guide=true,ht=h('slam',43,78),gt=g('slam',43,78),mh={slam={43,76}},mg={slam={43,76}},recovery={slam={78,117}}})
ext(scion,{'dash_pre'},{'dash_pre'},'Лунный рывок',nil,nil,{pre=true})
ext(scion,{'dash_loop'},{'dash_loop'},'Лунный рывок','movingcircle',3.6,{phys=true,moving=true})
ext(scion,{'supernova','supernova_charging','supernova_burst_pre'},{'atk_burst_pre','atk_burst_charge_loop','atk_burst_charge_to_shoot'},'Готовит сверхновую',nil,nil,{pre=true,shelter=true})
ext(scion,{'supernova_burst_loop'},{'atk_burst_shoot_loop'},'Сверхновая',nil,nil,{impact=true,shelter=true})
local war='wagboss_robot'
ext(war,{'stomp'},{'atk_squish'},'Робот: топот','circle',3.3,{phys=true,guide=true,ht=h('stomp',27,31),gt=g('atk_squish',27,31),recovery={atk_squish={31,75}}})
ext(war,{'tantrum_pre'},{'taunt2_pre'},'Готовит серию топотов','circle',3.3,{phys=true,guide=true,pre=true})
ext(war,{'tantrum_loop'},{'taunt2_loop'},'Серия топотов','circle',3.3,{phys=true,guide=true,ht=h('tantrum_loop',24),gt=g('taunt2_loop',24)})
ext(war,{'leap_pre','leap'},{'atk_leap_pre','atk_leap'},'Прыжок робота',nil,nil,{pre=true})
ext(war,{'leap_pst'},{'atk_leap_pst'},'Приземление робота','circle',3.3,{phys=true,guide=true,ht=h('leap_pst',4,8),gt=g('atk_leap_pst',4,8)})
ext(war,{'missiles_pre','missiles_pre2','missiles','missiles_idle','missiles_hit'},{'atk_missile_pre1','atk_missile_pre2','atk_missile','atk_missile_idle','atk_missile_hit'},'Ракеты: смотри точки',nil,nil,{pre=true})
local guardian='vault_pillar_guard'
ext(guardian,{'attack1'},{'atk_1'},'Страж: удар','sector',4,{offset=1,phys=true,guide=true,tracking=true,ht=h('attack1',29,32),gt=g('atk_1',29,32)})
ext(guardian,{'attack2'},{'atk_2'},'Страж: второй удар','sector',4,{offset=1,phys=true,guide=true,tracking=true,ht=h('attack2',26,29),gt=g('atk_2',26,29)})
ext(guardian,{'attack3'},{'atk_3_pre_a','atk_3_pre_b'},'Страж: прыжок и удар','circle',4,{phys=true,guide=true,estimate=true,ht=h('attack3',45,48),gt={atk_3_pre_a={45,48},atk_3_pre_b={45,48}}})
ext(guardian,{'spin_pre'},{'spin_pre'},'Готовит вращение','circle',5.6,{phys=true,pre=true,guide=true})
ext(guardian,{'spin_loop'},{'spin_loop'},'Страж: вращение','circle',5.6,{phys=true,moving=true,impact=true})
local queen='charlie_boss'
ext(queen,{'attack'},{'castlift'},'Королева: три призыва',nil,nil,{ht=h('attack',33,41),gt=g('castlift',33,41),mh={attack={33,37,40}},mg={castlift={33,37,40}},recovery={castlift={41,59}}})
ext(queen,{'vine_counterattack'},{'aoe'},'Королева: ответный удар','circle',6,{phys=true,guide=true,ht=h('vine_counterattack',19,39),gt=g('aoe',19,39),recovery={aoe={39,40}}})
local umbral='shrouden'
ext(umbral,{'attack'},{'punch_pre'},'Бездна: портал','cliprect',math.sqrt(6.7^2+3.5^2),{width=3.5,phys=true,guide=true,tracking=true,pre=true,nextFrame=0})
ext(umbral,{'attack_loop'},{'punch_loop'},'Бездна: удар портала','cliprect',math.sqrt(6.7^2+3.5^2),{width=3.5,phys=true,guide=true,impact=true})
ext(umbral,{'teleport_pre','teleport_loop'},{'teleport_pre','teleport_loop'},'Телепортация',nil,nil,{pre=true})
ext(umbral,{'teleport_pst'},{'teleport_pst'},'Выход из портала','circle',2.4,{phys=true,guide=true,ht=h('teleport_pst',6,27),gt=g('teleport_pst',6,27)})
ext(umbral,{'optic_blast_pre','optic_blast_appear','optic_blast_loop'},{'optic_blast_pre1','optic_blast_pre2','optic_blast_loop','optic_blast_pre3'},'Оптический луч: уходи',nil,nil,{pre=true})
ext(umbral,{'optic_blast_pst'},{'optic_blast_pst'},'Двойная волна луча','circle',3.6,{phys=true,guide=true,ht=h('optic_blast_pst',17,21),gt=g('optic_blast_pst',17,21),mh={optic_blast_pst={17,18}},mg={optic_blast_pst={17,18}}})
local bats='bat_boss bat_boss_shadow'
ext(bats,{'attack'},{'atk'},'Летучая мышь: укус','reach',1.4,{estimate=true,ht=h('attack',10,14),gt=g('atk',10,14),recovery={atk={14,15}}})
ext(bats,{'chomp_attack'},{'hair_attack'},'Прыжок на голову','capsule',4,{width=1.0,estimate=true,guide=true,pre=true})
local rocky='rocky_boss rocky_boss_shadow'
ext(rocky,{'attack'},{'atk'},'Каменный мастер: укус','reach',4.2,{estimate=true,ht=h('attack',25,27),gt=g('atk',25,27)})
ext(rocky,{'snip_attack'},{'atk_snip'},'Каменный мастер: клешня','rocksnip',1.4,{phys=true,guide=true,ht=h('snip_attack',15,17),gt=g('atk_snip',15,17)})
ext(rocky,{'dash_attack'},{'atk_dash'},'Рывок и клешня','rocksnip',1.4,{phys=true,guide=true,estimate=true,ht=h('dash_attack',17,20),gt=g('atk_dash',17,20)})
local worm='worm_boss worm_boss_shadow worm_boss_head worm_boss_shadow_head'
ext(worm,{'emerge'},{'emerge_eat','emerge_full','head_idle_pre'},'Червь: выход из земли','circle',2,{phys=true,guide=true,estimate=true,pre=true})
ext(worm,{'eat','swallow'},{'chew_small','chew_big','swallow'},'Червь: проглатывание',nil,nil,{impact=true})
ext(worm,{'spit'},{'head_spit'},'Червь: выплёвывает',nil,nil,{pre=true})
ext('worm_boss_tail worm_boss_shadow_tail',{'spit'},{'tail_spit'},'Червь: выброс из хвоста',nil,nil,{pre=true})
-- Actual networked moving/damage subentities and lesser bosses.
ext('antlion',{'summonspikes'},{'cast_pre'},'Анти-лев: провал или шипы',nil,nil,{pre=true})
ext('antlion',{'summonwall'},{'cast_sandcastle'},'Анти-лев: стена',nil,nil,{pre=true})
ext('shadow_knight',{'attack_short'},{'atk'},'Теневой рыцарь: удар','reach',nil,{ht=h('attack_short',3,5),gt=g('atk',3,5),recovery={atk={5,13}}})
ext('shadow_knight',{'attack_long'},{'atk_plus'},'Теневой рыцарь: длинный удар','reach',nil,{ht=h('attack_long',5,7),gt=g('atk_plus',5,7),recovery={atk_plus={7,17}}})
ext('shadow_knight',{'attack'},{'atk_pre'},'Теневой рыцарь: замах','reach',nil,{pre=true})
ext('shadow_rook',{'attack_teleport'},{'teleport_atk'},'Теневая ладья: таран','circle',nil,{guide=true,ht=h('attack_teleport',17,19),gt=g('teleport_atk',17,19),recovery={teleport_atk={19,34}},shadowrook=true})
ext('shadow_rook',{'attack'},{'teleport_pre'},'Теневая ладья: телепорт',nil,nil,{pre=true})
ext('shadow_bishop',{'attack','attack_loop','attack_loop_pst','attack_pst'},{'atk_side_pre','atk_side_loop_pre','atk_side_loop','atk_side_loop_pst','atk_side_pst'},'Теневой слон: залп',nil,nil,{pre=true})
ext('spat',{'attack'},{'strike'},'Слизь: удар','reach',.5,{ht=h('attack',5,7),gt=g('strike',5,7)})
ext('spat',{'launchprojectile'},{'snot_pre'},'Слизь: плевок',nil,nil,{ht=h('launchprojectile',27),gt=g('snot_pre',27)})
ext('crabking_claw',{'attack'},{'atk'},'Клешня короля: взмах','sector',4,{phys=true,guide=true,tracking=true,ht=h('attack',21,25),gt=g('atk',21,25)})
ext('crabking_mob crabking_mob_knight',{'attack'},{'atk1'},'Краб: удар','reach',3,{ht=h('attack',18,20),gt=g('atk1',18,20)})
ext('crabking_mob crabking_mob_knight',{'spin_attack','spin_attack_loop'},{'atk_pre','atk_loop'},'Краб: вращение','movingcircle',3,{moving=true,estimate=true})
ext('crabking_cannontower',{'shoot'},{'shoot'},'Пушка краба: выстрел',nil,nil,{pre=true})
ext('shadowthrall_mouth',{'stealth_bite'},{'stalk_bite'},'Пасть: внезапный укус','circle',1.5,{phys=true,guide=true,ht=h('stealth_bite',22,24),gt=g('stalk_bite',22,24)})
ext('shadowthrall_mouth',{'bite_pre'},{'bite_pre'},'Пасть: замах','circle',1,{offset=.75,phys=true,guide=true,pre=true,nextFrame=6})
ext('shadowthrall_mouth',{'bite_loop','bite_final','shrouden_bite_loop','shrouden_bite_final'},{'bite_loop','bite_final','shrouden_disappear'},'Пасть: серия укусов','circle',1,{offset=.75,phys=true,guide=true,ht={bite_loop={6},bite_final={6},shrouden_bite_loop={6},shrouden_bite_final={6}},gt={bite_loop={6},bite_final={6},shrouden_disappear={6}}})
ext('shadowthrall_mouth',{'shrouden_bite'},{'portal_appear'},'Пасть из портала','circle',1,{offset=.75,phys=true,guide=true,ht=h('shrouden_bite',8),gt=g('portal_appear',8)})
ext('shadowthrall_mouth',{'leap_pre','leap'},{'leap_pre','leap'},'Пасть: прыжок',nil,nil,{pre=true})
ext('shadowthrall_mouth',{'land'},{'land'},'Пасть: приземление','circle',1.2,{phys=true,impact=true,guide=true})
ext('shadowthrall_hands',{'run','shrouden_run'},{'run_loop'},'Руки: удар в рывке','circle',2.0,{offset=.8,phys=true,guide=true,tracking=true,estimate=true,ht={run={11,14},shrouden_run={11,14}},gt=g('run_loop',11,14)})
ext('shadowthrall_hands',{'run_start'},{'run_pre'},'Руки: рывок',nil,nil,{pre=true})
ext('shadowthrall_horns',{'shrouden_jump'},{'shrouden_jump'},'Рога: прыжок из портала','circle',2.8,{phys=true,estimate=true,guide=true,ht=h('shrouden_jump',11,14),gt=g('shrouden_jump',11,14)})
ext('shadowthrall_wings',{'shrouden_flyby'},{'portal_loop'},'Крылья: пролёт',nil,nil,{pre=true})
ext('shadowthrall_parasite',{'attach','jump','attack'},{'jump','attack'},'Паразит: сближение',nil,nil,{pre=true})
ext('mossling',{'spin_pre'},{'spin_pre'},'Гусёнок: вращение',nil,nil,{pre=true})
ext('mossling',{'spin_loop'},{'spin_loop'},'Гусёнок: вихрь','reach',nil,{moving=true,ht=h('spin_loop',0),gt=g('spin_loop',0),impact=true})
ext('pigelitefighter pigelite1 pigelite2 pigelite3 pigelite4 pigelite',{'attack'},{'atk_combo'},'Страж свиней: серия','reach',nil,{ht=h('attack',12,32),gt=g('atk_combo',12,32),mh={attack={12,18,31}},mg={atk_combo={12,18,31}}})
ext('lunarthrall_plant',{'attack'},{'atk_small','atk_med','atk_big','atk_large'},'Лунное растение: удар',nil,nil,{ht=h('attack',4,7)})
ext('werepig',{'attack'},{'were_atk_pre','were_atk'},'Оборотень: удар','reach',nil,{ht=h('attack',16,18),gt=g('were_atk_pre',16,18)})
ext('tentacle bigshadowtentacle',{'attack'},{'attack','atk'},'Щупальце: взмах','reach',nil,{pre=true})
ext('sharkboi',{'dive_jump'},{'icedive_jump'},'Ледяное приземление','circle',2,{estimate=true,ht=h('dive_jump',20),gt=g('icedive_jump',20)})
ext('sharkboi_water',{'run_start','run'},{'run_pre','run_loop'},'Пират движется в воде',nil,nil,{pre=true})
-- Actual targeted melee / timing corrections to older profiles.
profiles.malbatross[1].shape='reach';profiles.malbatross[1].ht=h('wavesplash',29,31);profiles.malbatross[1].gt=g('atk',29,31)
profiles.alterguardian_phase1[1].shape='movingcircle';profiles.alterguardian_phase1[1].moving=true
ext('alterguardian_phase1 alterguardian_phase1_lunarrift',{'roll_stop'},{'roll_pst'},'Лунный удар после переката','circle',4,{phys=true,guide=true,ht=h('roll_stop',18,20),gt=g('roll_pst',18,20)})
ext('alterguardian_phase2',{'spin_pre'},{'attk_spin_pre'},'Лунное вращение',nil,nil,{pre=true})
ext('alterguardian_phase2',{'spin_loop'},{'attk_spin_loop'},'Лунное вращение',nil,nil,{impact=true})
ext('alterguardian_phase2',{'atk_summon'},{'attk_chop'},'Рубящий удар и призыв','reach',4.5,{ht=h('atk_summon',23,25),gt=g('attk_chop',23,25)})
ext('alterguardian_phase3',{'atk_beam'},{'attk_beam'},'Лунный луч',nil,nil,{ht=h('atk_beam',35),gt=g('attk_beam',35)})
-- Dynamic attacks not represented as a fictitious destination.
ext('daywalker daywalker2',{'attack_pounce_pre'},{'run_pre'},'Прыжок оборотня',nil,nil,{pre=true})
ext('daywalker daywalker2',{'attack_pounce'},{'atk3'},'Прыжок и удар','circle',3,{offset=3,phys=true,guide=true,estimate=true,ht=h('attack_pounce',12),gt=g('atk3',12)})
ext('daywalker2',{'tackle_lift'},{'tackle_lift'},'Таран: подброс','circle',2,{offset=1,phys=true,guide=true,ht=h('tackle_lift',5,7),gt=g('tackle_lift',5,7)})
ext('daywalker2',{'cannon'},{'laser_pst'},'Лазерный залп',nil,nil,{ht=h('cannon',5),gt=g('laser_pst',5),mh={cannon={5,6,7,8}},mg={laser_pst={5,6,7,8}}})
ext('minotaur ancientguardian',{'runningattack'},{'gore'},'Страж: таран','reach',nil,{moving=true,ht=h('runningattack',1),gt=g('gore',1)})
ext('minotaur ancientguardian',{'stomp'},{'jump_atk_pre'},'Страж: топот','circle',4.65,{phys=true,guide=true,ht=h('stomp',58),gt=g('jump_atk_pre',58)})
ext('minotaur ancientguardian',{'leap_attack_pre'},{},'Страж: подготовка прыжка',nil,nil,{pre=true})
ext('leif leif_sparse',{'attack'},{'atk'},'Древень: удар','reach',3,{ht=h('attack',25,27),gt=g('atk',25,27)})
ext('waterplant',{'attack'},{},'Морской залп',nil,nil,{ht=h('attack',10)})
ext('grassgator',{'attack'},{'atk_pre'},'Крокодил: укус','reach',nil,{ht=h('attack',15,17),gt=g('atk_pre',15,17)})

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
 [profiles.bearger[3]]={attack=32,attack_combo1=32,attack_combo2=28,attack_combo1a=28},[butt]={butt=8},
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
local sandspike=rule({}, {},'Песчаный шип','circle',nil,1.1);sandspike.hazard='sand'
local fossil=rule({}, {},'Костяной шип','circle',nil,.7);fossil.hazard='fossil'
local missile=rule({}, {},'Цель ракеты','circle',nil,1.2);missile.hazard='missile';missile.estimate=true
local optic=rule({}, {},'Оптический луч','circle',nil,5);optic.hazard='optic';optic.moving=true
local arenaSpike=rule({}, {},'Шип арены','circle',nil,1);arenaSpike.hazard='arenaspike'
local lunarSlam=rule({}, {},'Лунный удар','circle',nil,5);lunarSlam.hazard='lunarslam'
local minion=rule({}, {},'Теневой бросок','circle',nil,2.4);minion.hazard='queenminion';minion.moving=true
local vines=rule({}, {},'Теневые лозы','circle',nil,1.7);vines.hazard='queenvines';vines.moving=true
local orb=rule({}, {},'Теневой снаряд','circle',nil,1.2);orb.hazard='queenorb';orb.moving=true
local quickbomb=rule({}, {},'Взрыв теневой бомбы','circle',nil,3);quickbomb.hazard='quickbomb'
local wormCrack=rule({}, {},'Червь: трещина','circle',nil,2);wormCrack.hazard='wormcrack';wormCrack.estimate=true
local hazardRules={worm_boss_dirt_ground_fx=wormCrack,charlie_boss_minion1=minion,charlie_boss_minion2=minion,charlie_boss_vines=vines,charlie_boss_projectile=orb,fused_shadeling_quickfuse_bomb=quickbomb,deerclops_icelance_ping_fx=icePing,mushroombomb=mushroom,mushroombomb_dark=mushroom,sporecloud=spores,alterguardian_phase3trapprojectile=meteor,alterguardian_phase3trapgroundfx=moonpulse,
 sandspike=sandspike,sandspike_short=sandspike,sandspike_med=sandspike,sandspike_tall=sandspike,
 fossilspike_base=fossil,fossilspike2=fossil,wagboss_missile_target_fx=missile,shrouden_optic_blast=optic,charliearena_spike=arenaSpike}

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
 elseif r==minion then
  if anim(e,'charlie_atk') then local f=call(e.AnimState,'GetCurrentAnimationFrame');local cutoff=e.prefab=='charlie_boss_minion1' and 20 or 16;if type(f)~='number' or f<cutoff then return r end end
 elseif r==vines then if call(e._emerged,'value')~=false then return r end
 elseif r==orb then return r
 elseif r==quickbomb then if anim(e,'ball_grow') then return r end
 elseif r==wormCrack then return r
 elseif r==sandspike then
  if anim(e,'short_pre') or anim(e,'med_pre') or anim(e,'tall_pre') then return r end
 elseif r==fossil then
  if anim(e,'base_pre1') or anim(e,'base_pre2') or anim(e,'base_pre3') or anim(e,'appear') then return r end
 elseif r==missile then return r
 elseif r==optic then
  if anim(e,'beam_pre') or anim(e,'beam_basic_loop') or anim(e,'beam_wide_pre') or anim(e,'beam_wide_loop') then return r end
 elseif r==arenaSpike then
  if anim(e,'spike1_pre') or anim(e,'spike2_pre') or anim(e,'spike3_pre') or anim(e,'spike4_pre') then return r end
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
 [profiles.bearger[1]]={yawn={50,51}},[profiles.bearger[2]]={ground_pound={20,34}},
 [profiles.bearger[3]]={atk={32,34},atk1={32},atk2={28},atk1a={28}},[butt]={butt={8}},[buttPost]={butt_pst={0,12}},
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
for _,r in ipairs(extraRules) do
 if r.ht then timing[r]={};for st,v in pairs(r.ht) do timing[r][st]=v[1] end end
 if r.gt then guestframes[r]=r.gt end
end
for _,sets in pairs(profiles) do for _,r in ipairs(sets) do
 if r.ht then timing[r]={};for st,v in pairs(r.ht) do timing[r][st]=v[1] end end
 if r.gt then guestframes[r]=r.gt end
end end
local function animFrame(e)
 local f=call(e.AnimState,'GetCurrentAnimationFrame')
 if type(f)=='number' and f==f and f>=0 and f<1000 then return f end
 local t=call(e.AnimState,'GetCurrentAnimationTime')
 if type(t)=='number' and t==t and t>=0 and t<30 then return t/(FRAMES or 1/30) end
end
local function animLeft(e)
 local len=call(e.AnimState,'GetCurrentAnimationLength')
 local frame=animFrame(e)
 if type(len)=='number' and len>0 and len<10 and frame and frame*(FRAMES or 1/30)<=len+.07 then
  return math.max(0,len-frame*(FRAMES or 1/30))
 end
end
local function observed(e,r,knownAnim)
 local map=guestframes[r]
 if not map then return end
 for _,a in ipairs(r.anims) do
  local info=map[a]
  if info and (knownAnim==a or not knownAnim and anim(e,a)) then
   if info[3]=='windup' then return nil,info end
   return animFrame(e),info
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
for _,r in ipairs(extraRules) do if r.mh then multiHost[r]=r.mh end;if r.mg then multiGuest[r]=r.mg end end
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
 if r.prep then
  local sm=e.sg and e.sg.statemem
  local pending=state(e)=='bi' and sm and sm.endstate
  local hit=pending=='pound' and 20 or pending=='attack' and 28 or pending=='attack_combo1' and 32 or pending=='yawn' and 50
  local left=hit and animLeft(e)
  return pending=='pound' and 'Подъём: удар по земле' or pending=='attack' and 'Подъём: взмах' or 'До замаха','prepared',left and left+hit*(FRAMES or 1/30) or nil
 elseif r==buttPre then
  local left=animLeft(e);return 'Прыжок назад','windup',left and left+8*(FRAMES or 1/30) or nil
 elseif r==buttPost then return 'Волна','impact'
 elseif r==icePing then return 'Точка удара','windup'
 elseif r==mushroom then return anim(e,'explode_pre') and 'Скорый взрыв' or 'Бомба на земле','windup'
 elseif r==spores then return 'Действует','impact'
 elseif r==meteor then
  local f=call(e.AnimState,'GetCurrentAnimationFrame');if type(f)~='number' then f=nil end
  return f and f>=31 and 'Падение' or 'Метеор падает',f and f>=31 and 'impact' or 'windup',type(f)=='number' and f<31 and (31-f)*(FRAMES or 1/30) or nil
 elseif r==minion or r==vines or r==orb then return 'Движущаяся угроза','impact'
 elseif r==wormCrack then return 'Возможный выход червя','windup'
 elseif r==quickbomb then local f=animFrame(e);return 'Скорый взрыв','windup',f and f<35 and (35-f)*(FRAMES or 1/30) or nil
 elseif r==sandspike then return 'Шип поднимается','windup',animLeft(e)
 elseif r==fossil then return 'Шип появляется','windup'
 elseif r==missile then return 'Точка ракеты','windup'
 elseif r==optic then
  local active=anim(e,'beam_basic_loop') or anim(e,'beam_wide_loop')
  return active and 'Луч действует' or 'Лучи готовятся',active and 'impact' or 'windup',not active and animLeft(e) or nil
 elseif r==arenaSpike then local f=animFrame(e);return 'Шип арены','windup',f and f<29 and (29-f)*(FRAMES or 1/30) or nil
 elseif r==moonpulse then return anim(e,'meteorground_pre') and 'Подготовка волны' or 'Действует',anim(e,'meteorground_pre') and 'windup' or 'impact'
 elseif r==profiles.eyeofterror[1] then return 'Рывок сейчас','impact'
 elseif r==profiles.eyeofterror[3] then return 'Замах','windup' end
 local s=state(e);local t=timing[r];local f=t and s and t[s]
 local elapsed=f and call(e.sg,'GetTimeInState')
 if type(elapsed)=='number' and elapsed>=0 then
  if f==0 then return 'Действует','impact' end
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
 if r.pre then local left=r.nextFrame and animLeft(e);return 'Замах','windup',left and left+r.nextFrame*(FRAMES or 1/30) or nil end
 if r.impact or r.moving then return 'Действует','impact' end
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
 [profiles.bearger[1]]={yawn=51},[bear[2]]={pound=34},[bear[3]]={attack=34},[buttPost]={butt_pst=12},[profiles.dragonfly[2]]={attack=17},
 [profiles.beequeen[1]]={attack=16},[profiles.moose[1]]={disarm=17},
 [profiles.spiderqueen[1]]={attack=30},
}
local function detect(e)
 if hazardRules[e.prefab] then return hazard(e) end
 local s=state(e)
 local ex=extensions[e.prefab]
 if ex then
  for _,r in ipairs(ex) do
   local matched,animation=matches(e,r,s)
   if matched then
    local h=s and r.ht and r.ht[s];local elapsed=h and call(e.sg,'GetTimeInState')
    if h and h[2] and type(elapsed)=='number' and elapsed>=h[2]*(FRAMES or 1/30) then return end
    if not s then local frame,info=observed(e,r,animation);if frame and info and info[2] and frame>=info[2] then return end;return r,frame,info,true,animation end
    return r
   end
  end
 end
 local list=prof(e)
 if list then
  for _,r in ipairs(list) do local matched,animation=matches(e,r,s);if matched then
   local cutoff=endframe[r] and s and endframe[r][s]
   local elapsed=cutoff and call(e.sg,'GetTimeInState')
   if type(elapsed)=='number' and elapsed>=cutoff*(FRAMES or 1/30) then return end
   if not s then local frame,info=observed(e,r,animation);if frame and info and info[2] and info[2]>0 and frame>=info[2] then return end;return r,frame,info,true,animation end
   return r
  end end
  -- Bearger uses charge_pre/loop while simply walking or running in combat.
  -- These are valuable pre-attack signals, not committed generic hits.
  if list==bear and not s and (anim(e,'charge_pre') or anim(e,'charge_loop') or anim(e,'charge_roar_loop') or anim(e,'taunt_pre') or anim(e,'to_bi')) then return end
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
local function bearger(e) return prof(e)==bear end
local function mutatedBear(e)
 return e.prefab=='mutatedbearger' or e.prefab=='mutated_bearger' or e.prefab=='bearger_mutated' or e.cancombo==true
end
local function earlyRule(e,p)
 local isBear=bearger(e);local t=target(e);local st=state(e)
 local sm=e.sg and e.sg.statemem;if isBear and st=='bi' and sm and sm.params==p then t=p end
 if tag(e,'sleeping') or tag(e,'frozen') or tag(e,'stunned') or st and (st:find('stagger',1,true) or st:find('sleep',1,true) or st=='death' or st=='frozen') then return end
 local engaging=target(p)==e
 if t==p or isBear and engaging then
  if isBear then return prepBear end
  -- For other bosses, only early-warn on actual combat-ready data or observed charge.
  local c=e.components and e.components.combat
  local cd=call(c,'GetCooldown')
  if range(e) then return prepOther end
 elseif isBear then
  -- Nearby Bearger can splash the player even while attacking another target.
  -- In ports without target replication these specific animations also encode
  -- aggression in SGbearger. Do not equate calm idle with an attack.
  if anim(e,'standing_idle') or anim(e,'standing_idle_nofaced') or anim(e,'charge_pre') or anim(e,'charge_loop') or anim(e,'charge_roar_loop') or anim(e,'taunt_pre') then
   local x,_,z=pos(e);local px,_,pz=pos(p)
   if x and px and (px-x)^2+(pz-z)^2<=100 then return prepBear end
  end
 end
end
local function boss(e)
 if profiles[e.prefab] or tag(e,'epic') or tag(e,'boss') or tag(e,'shadowthrall') then return true end
 -- Only probe fallback profile tags on entities with a real combat component/replica.
 return ((e.components and e.components.combat) or (e.replica and e.replica.combat) or tag(e,'_combat')) and prof(e)~=nil or false
end
local function dead(e)
 return tag(e,'dead') or tag(e,'isdead') or call(e.components and e.components.health,'IsDead') or call(e.replica and e.replica.health,'IsDead')
end
-- Only source-observed completed hit windows. Each row describes
-- animation/state, last possible hit frame, earliest known interruption,
-- optional conservative ordinary attack period, and retreat envelope.
-- If no verified window, show 0 instead of inventing a kiting count.
local counterSpecs={}
local function cw(names,st,animations,last,stop,period,retreat)
 local row={st=st,anims=animations,last=last,stop=stop,period=period,retreat=retreat}
 for n in names:gmatch('%S+') do local a=counterSpecs[n] or {};counterSpecs[n]=a;a[#a+1]=row end
end
cw('deerclops','attack',{'atk'},42,51,4,7)
cw('deerclops','laserbeam',{'atk2'},30,48,4,8)
cw('mutateddeerclops mutated_deerclops deerclops_mutated','attack',{'atk'},42,51,nil,6)
cw('mutateddeerclops mutated_deerclops deerclops_mutated','icelance',{'throw','throw_2'},63,72,nil,6)
cw('bearger','attack',{'atk'},34,47,3,7)
cw('bearger','pound',{'ground_pound'},34,34,nil,6.5)
cw('mutatedbearger mutated_bearger bearger_mutated','attack_combo1',{'atk1'},34,41,nil,8)
cw('mutatedbearger mutated_bearger bearger_mutated','attack_combo2',{'atk2'},30,37,nil,8)
cw('mutatedbearger mutated_bearger bearger_mutated','attack_combo1a',{'atk1a'},30,37,nil,8)
cw('dragonfly','attack',{'atk'},17,18,3,6)
cw('beequeen','attack',{'atk'},16,23,2,6)
cw('klaus','attack',{'attack_doubleclaw'},28,40,3,4)
cw('klaus','quickattack',{},13,25,nil,4)
cw('klaus','attack_chomp',{'attack_chomp'},36,49,nil,7)
cw('moose','disarm',{'honk'},17,29,nil,5.5)
cw('minotaur ancientguardian','bite',{'bite'},17,17,2,4.6)
cw('leif leif_sparse','attack',{'atk'},26,26,3,3)
cw('spiderqueen','attack',{'atk'},30,30,3,4)
cw('warg','attack',{'atk'},12,20,3,4)
cw('mutatedwarg mutated_warg warg_mutated','attack',{'atk'},12,20,nil,4)
cw('stalker stalker_atrium stalker_forest','attack',{'attack'},33,63,nil,4)
cw('stalker stalker_atrium stalker_forest','snare',{'attack1'},27,39,nil,4)
cw('stalker stalker_atrium stalker_forest','spikes',{'spike'},52,61,nil,5)
cw('eyeofterror twinofterror1 twinofterror2','chomp',{'chomp'},26,61,nil,3)
cw('daywalker','attack_slam',{'atk_slam'},28,61,nil,3)
cw('shadow_knight','attack_short',{'atk'},5,13,2,4.5)
cw('shadow_knight','attack_long',{'atk_plus'},7,17,2,4.5)
cw('shadow_rook','attack_teleport',{'teleport_atk'},19,34,5,5.36)
cw('charlie_boss','attack',{'castlift'},41,59,nil,6)
cw('charlie_boss','vine_counterattack',{'aoe'},39,40,nil,6)
cw('shrouden','teleport_pst',{'teleport_pst'},27,34,nil,3.6)
cw('shrouden','optic_blast_pst',{'optic_blast_pst'},20,24,nil,3.6)
cw('alterguardian_phase4_lunarrift','slam',{'slam'},78,117,nil,8)
cw('wagboss_robot','stomp',{'atk_squish'},31,75,nil,3.3)
cw('wagboss_robot','leap_pst',{'atk_leap_pst'},8,12,nil,3.3)
cw('vault_pillar_guard','attack1',{'atk_1'},30,30,nil,5)
cw('vault_pillar_guard','attack2',{'atk_2'},27,27,nil,5)
cw('vault_pillar_guard','attack3',{'atk_3_pre_a','atk_3_pre_b'},48,48,nil,4)
cw('bat_boss bat_boss_shadow','attack',{'atk'},14,15,2,2.1)
cw('rocky_boss rocky_boss_shadow','attack',{'atk'},26,38,nil,4.2)
cw('rocky_boss rocky_boss_shadow','snip_attack',{'atk_snip'},16,28,nil,6)
cw('rocky_boss rocky_boss_shadow','dash_attack',{'atk_dash'},18,38,nil,6)
cw('alterguardian_phase1 alterguardian_phase1_lunarrift','roll_stop',{'roll_pst'},20,nil,nil,4)
cw('alterguardian_phase2','atk_chop',{'attk_chop'},24,nil,6,4.5)
cw('alterguardian_phase3','atk_stab',{'attk_stab'},46,nil,5,3.5)
cw('toadstool toadstool_dark','pound_pst',{'attack_pound_pst'},1,nil,nil,7.5)
cw('malbatross','wavesplash',{'atk'},30,nil,nil,4.5)
cw('sharkboi','attack3',{'atk3'},13,19,nil,3.5)
cw('daywalker2','attack_swing',{'atk_object'},17,nil,nil,4.5)
cw('crabking_claw','attack',{'atk'},25,nil,nil,4)
cw('crabking_mob crabking_mob_knight','attack',{'atk1'},19,nil,nil,3)
cw('shadowthrall_mouth','stealth_bite',{'stalk_bite'},23,nil,nil,2.5)
cw('shadowthrall_horns','jump',{'jump'},31,nil,nil,3)
cw('shadowthrall_hands','run_stop',{'run_pst'},1,nil,nil,3)
cw('antlion','summonspikes',{'cast_pre'},35,nil,nil,4)
cw('spat','attack',{'strike'},6,nil,nil,2)
cw('lordfruitfly','plant_attack_pst',{'plant_attack_pst'},1,nil,nil,3)
cw('crabking','cast_pst',{'cast_blue_pst','cast_purple_pst'},1,nil,nil,5)
cw('shadow_bishop','taunt',{'taunt'},1,nil,nil,4)
cw('worm_boss worm_boss_shadow worm_boss_head worm_boss_shadow_head','taunt',{'taunt'},1,nil,nil,2.5)
cw('worm_boss worm_boss_shadow worm_boss_head worm_boss_shadow_head','stun_idle',{'stun_loop'},1,nil,nil,2.5)
-- Unknown, chain, summoned and moving hazards intentionally receive no
-- positive counter window. The chip still explicitly shows 0 for each boss.
local function currentCounter(e)
 if tag(e,'noattack') or call(e.components and e.components.health,'IsInvincible')==true then return end
 local spec=counterSpecs[e.prefab]
 if not spec then return end
 local st=state(e);local f=animFrame(e)
 for _,r in ipairs(spec) do
  local match=st and st==r.st
  if not st then for _,a in ipairs(r.anims) do if anim(e,a) then match=true;break end end end
  if match then
   -- stategraph time wins when available, including headless host.
   local t=st and call(e.sg,'GetTimeInState')
   local frame=type(t)=='number' and t/(FRAMES or 1/30) or f
   if frame and frame>=r.last then
    local left=r.stop and math.max(0,(r.stop-frame)*(FRAMES or 1/30)) or math.max(0,(animLeft(e) or 0)-.12)
    local actual=call(e.components and e.components.combat,'GetCooldown')
    -- Only known ordinary cooldowns, no special attack or multi-stage extrapolation.
    if r.period then
     local ordinary=type(actual)=='number' and actual or math.max(0,r.period-frame*(FRAMES or 1/30))
     left=math.max(left,math.min(ordinary,r.period))
     -- Ordinary Bearger swipe starts the combat cooldown; next attack first
     -- hits at >=20 frames (pound), or >=32 (swipe). A client-only
     -- ordinary period stays an estimate, limited to a single hit below.
     if e.prefab=='bearger' and not mutatedBear(e) and r.st=='attack' and ordinary>0 then
      left=math.max(left,math.min(ordinary,r.period)+20*(FRAMES or 1/30))
     elseif e.prefab=='deerclops' and not e.hasicelance and not e.hasfrenzy and ordinary>0 then
      -- Seasonal form can fire a beam at 19f; ordinary ice begins at 31f.
      left=math.max(left,math.min(ordinary,r.period)+19*(FRAMES or 1/30))
     end
    end
    if left>0 then return left,r.retreat,r.st,frame end
   end
   return
  end
 end
end
local function equipped(p,slot)
 local inv=p.replica and p.replica.inventory or p.components and p.components.inventory
 return call(inv,'GetEquippedItem',EQUIPSLOTS and EQUIPSLOTS[slot] or slot:lower())
end
local weaponNames={spear=true,spear_wathgrithr=true,spear_wathgrithr_lightning=true,nightstick=true, hambat=true,batbat=true,tentaclespike=true,nightsword=true,ruins_bat=true,glasscutter=true,voidcloth_scythe=true,shadow_battleaxe=true}
local function weapon(w)
 return w and (tag(w,'weapon') or w.components and w.components.weapon or weaponNames[w.prefab])
end
local armorNames={armorgrass=true,armorwood=true,armormarble=true,armorruins=true,armordragonfly=true,footballhat=true,wathgrithrhat=true,wathgrithr_improvedhat=true,ruinshat=true,slurtlehat=true,armorsnurtleshell=true,armor_lunarplant=true,lunarplanthat=true,armor_voidcloth=true,voidclothhat=true,armordreadstone=true,dreadstonehat=true,armorwagpunk=true,wagpunkhat=true,scraphat=true,cookiecutterhat=true,armor_bramble=true}
local function armor(a)
 return a and (tag(a,'armor') or a.components and a.components.armor or armorNames[a.prefab])
end
local function durability(a)
 local c=a.components and a.components.armor
 local v=call(c,'GetPercent')
 if type(v)=='number' and v>=0 and v<=1 then return v end
 if c and type(c.condition)=='number' and n(c.maxcondition) then return clamp(c.condition/c.maxcondition,0,1) end
 local net=a.replica and a.replica.inventoryitem and a.replica.inventoryitem.classified
 local pct=net and call(net.percentused,'value')
 if type(pct)=='number' and pct>=0 and pct<=100 then return pct/100 end
end
local function playerHealth(p)
 local c=p.components and p.components.health
 local hp=c and c.currenthealth;local max=c and c.maxhealth
 if type(hp)~='number' or not n(max) then
  local net=p.player_classified or p.replica and p.replica.health and p.replica.health.classified
  hp=net and call(net.currenthealth,'value');max=net and call(net.maxhealth,'value')
 end
 if type(hp)=='number' and hp>=0 and n(max) then return hp,max end
end
local function equipmentCue(p,q)
 if q.clock<(q.gearDue or 0) then return end
 q.gearDue=q.clock+.16
 local h=equipped(p,'HANDS');local a,b=equipped(p,'HEAD'),equipped(p,'BODY')
 local armed=not not weapon(h)
 if armed then q.hadWeapon=true elseif q.wasArmed then q.weaponLost=q.clock+7 end
 q.wasArmed=armed
 local protected=armor(a) or armor(b)
 if protected then q.hadArmor=true end
 local low=1
 if armor(a) then low=math.min(low,durability(a) or 1) end
 if armor(b) then low=math.min(low,durability(b) or 1) end
 local hp,max=playerHealth(p)
 q.gearWarning=nil;q.gearCritical=false
 if hp and hp/max<=.25 then q.gearWarning='HP '..math.floor(hp)..' / '..math.floor(max);q.gearCritical=true
 elseif not armed and q.weaponLost and q.clock<q.weaponLost then q.gearWarning='НЕТ ОРУЖИЯ';q.gearCritical=true
 elseif not protected and q.hadArmor then q.gearWarning='НЕТ БРОНИ';q.gearCritical=true
 elseif low<=.15 then q.gearWarning='БРОНЯ '..math.floor(low*100)..'%'
 elseif hp and hp/max<=.4 then q.gearWarning='HP '..math.floor(hp)..' / '..math.floor(max) end
end
local function playerAttackCycle(p)
 local c=p.components and p.components.combat
 local period=c and n(c.min_attack_period) or n(call(p.replica and p.replica.combat,'MinAttackPeriod'))
 if not period then return end
 local weapon=equipped(p,'HANDS')
 -- Source SGwilson(_client): typical attack timeout floor 13 frames;
 -- book 19, whip 17, jab 21, mounted 16, pocketwatch 15.
 local floor=13
 if weapon then
  if tag(weapon,'book') then floor=19
  elseif tag(weapon,'whip') then floor=17
  elseif tag(weapon,'jab') or tag(weapon,'lancejab') then floor=21
  elseif tag(weapon,'pocketwatch') then floor=15
  elseif tag(weapon,'rangedweapon') then floor=16 end
 end
 if call(p.replica and p.replica.rider,'IsRiding') then floor=math.max(floor,16) end
 return math.max(period,floor*(FRAMES or 1/30))+.12
end
local function countCounter(p,q)
 local chosen,dist,window,retreat,windowState,windowFrame=nil,math.huge,nil,nil,nil,nil
 local px,_,pz=pos(p);if not px then return end
 local playerTarget=target(p)
 for _,v in ipairs(q.near) do if valid(v) and not dead(v) and not hazardRules[v.prefab] and boss(v) then
  local x,_,z=pos(v)
  if x then
   local d=(px-x)^2+(pz-z)^2
   local my=playerTarget==v or target(v)==p
   if d<=144 or my and d<=400 then
    local score=d-(playerTarget==v and 1000 or target(v)==p and 400 or 0)
    if score<dist then
     chosen,dist=v,score;window,retreat,windowState,windowFrame=currentCounter(v)
    end
   end
  end
 end end
 if not chosen then return end
 if chosen.prefab=='worm_boss' or chosen.prefab=='worm_boss_shadow' then
  local what=chosen.prefab=='worm_boss' and 'worm_boss_head' or 'worm_boss_shadow_head'
  local head,cnt=nil,0
  for _,v in ipairs(q.near) do if v.prefab==what and valid(v) then head=v;cnt=cnt+1 end end
  if cnt==1 then chosen=head;window,retreat,windowState,windowFrame=currentCounter(chosen) end
 end
 local hits=0;local x,_,z=pos(chosen);local d=x and sqrt((px-x)^2+(pz-z)^2) or 100
 -- A different live threat or any continuing hit phase cancels the window.
 local danger=(q.localCount or 0)>1 or q.remaining and q.remaining>0 or q.active and not q.rule.prep and (q.active~=chosen or not window or q.phaseStyle=='windup' or q.rule.moving or q.rule.hazard or q.rule.shelter)
 if q.rule and q.rule.prep and q.inZone and not q.gx then danger=true end
 local h=q.history[chosen]
 if not window and h and h.counterUntil and h.counterUntil>q.clock and not danger then
  -- Carry only an ordinary observed cooldown into idle. New committed attacks clear it.
  window=h.counterUntil-q.clock;retreat=h.counterRetreat
 end
 if window and h and not danger then
  -- Replicated animation can stall; an unchanged recovery must not renew
  -- the opportunity. Only a genuinely new observed strike may reset it.
  if windowState and h.counterState==windowState and h.counterUntil and windowFrame and h.counterFrame and windowFrame>=h.counterFrame-.5 then
   window=math.min(window,math.max(0,h.counterUntil-q.clock))
  end
  if windowState then h.counterState,h.counterFrame=windowState,windowFrame end
  h.counterUntil=q.clock+math.max(0,window);h.counterRetreat=retreat
 end
 if danger and h then h.counterUntil=nil;h.counterState=nil;h.counterFrame=nil end
 local speed=n(call(p.components and p.components.locomotor,'GetRunSpeed'))
 local cycle=playerAttackCycle(p)
 local myrange=range(p)
 local common=chosen.prefab=='bearger' and not mutatedBear(chosen) or chosen.prefab=='deerclops' and not chosen.hasicelance and not chosen.hasfrenzy
 local inferred=not (speed and cycle and myrange and q.pingKnown) or chosen.prefab=='bearger' and type((call(chosen.components and chosen.components.combat,'GetCooldown')))~='number'
 -- Some mobile replicas hide speed/period/ping. An estimated single hit
 -- is only permitted for a confirmed recovery, a real held melee weapon,
 -- and a verified exit geometry. Never infer a waiting timer from this.
 local fallback=inferred and weapon(equipped(p,'HANDS')) and common and q.gx and q.routeLength and q.rule and q.rule.prep
 if fallback then speed=speed or 4.5;cycle=cycle or .82;myrange=myrange or 1.5 end
 if window and not danger and weapon(equipped(p,'HANDS')) and speed and cycle and myrange and (not inferred or fallback) and not q.gearCritical and not q.estimated and (TheWorld and TheWorld.ismastersim or (q.rtt or .35)<=.60) then
  local rtt=q.rtt or .35;if TheWorld and TheWorld.ismastersim then rtt=0 end
  local reach=math.max(.5,myrange+radius(chosen)-.25)
  local move=speed*.87
  local approach=math.max(0,d-reach)/move
  local escape=math.max(.75,(retreat or 4)+radius(p)+.25-reach)/move
  local margin=.43+rtt+.11+(tag(p,'attack') and cycle*.5 or 0)+(inferred and .10 or 0)
  hits=clamp(math.floor(math.max(0,window-approach-escape-margin)/cycle),0,inferred and 1 or 6)
 end
 return chosen,hits,window
end

local function image(root,w,h,col)
 local i=root:AddChild(require('widgets/image')('images/global.xml','square.tex'))
 i:SetSize(w,h);i:SetTint(unpack(col));i:SetClickable(false);i:Hide();return i
end
local function label(root,size,col,font)
 local t=root:AddChild(require('widgets/text')(font or HEADERFONT or CHATFONT or NUMBERFONT,size,''))
 t:SetColour(unpack(col));t:SetClickable(false);t:Hide();return t
end
local red={.91,.37,.22,.85}
local gold={.98,.69,.32,.96}
local green={.52,.86,.54,.88}
local white={1,.95,.81,1}
local function setvis(w,v) if v then w:Show() else w:Hide() end end
local function viewstate()
 local o={visible=false}
 function o:Show()self.visible=true end
 function o:Hide()self.visible=false end
 function o:SetString(v)self.string=v end
 function o:SetColour(...)end
 function o:SetTint(...)end
 function o:SetPosition(x,y)self.x,self.y=x,y end
 return o
end
local function make(p)
 local root=p.HUD:AddChild(require('widgets/widget')('ToolkitCombatDanger'))
 root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_MIDDLE);root:SetScaleMode(SCALEMODE_PROPORTIONAL);root:SetPosition(0,0,0);root:SetClickable(false)
 local q={root=root,hud=p.HUD,zones=false,alerts=false,near={},dots={},path={},scan=0,detect=0,guide=0,active=nil,scanBoss={},scanBossDist={},scanHaz={},scanHazDist={},hazards={},obs={},prev={},samples={},hx={},hz={},hRadius={},offsetF={},offsetB={}}
 for i=1,40 do q.dots[i]=image(root,4,4,red) end
 q.pathBack={};for i=1,5 do q.pathBack[i]=image(root,5,5,{.07,.04,.02,.90}) end
 for i=1,5 do q.path[i]=image(root,5,5,green) end
 for i=6,8 do q.path[i]=viewstate() end
 q.safe=viewstate();q.zoneLabel=viewstate()
 -- One click-through action seal beneath the player. No top card, no neutral
 -- circle, no pile of labels. All physical pieces use the verified native atlas.
 q.banner=root:AddChild(require('widgets/widget')('FocusCombatCue'))
 q.banner:SetClickable(false);q.banner:SetPosition(0,-120,0);q.banner:Hide()
 q.cardShadow=image(q.banner,216,70,{.035,.023,.014,.85});q.cardShadow:SetPosition(0,-2,0);q.cardShadow:Show()
 q.cardBG=image(q.banner,208,64,{.14,.085,.045,.97});q.cardBG:Show()
 q.cardInner=image(q.banner,198,54,{.065,.043,.027,.88});q.cardInner:Show()
 q.cardTrim=image(q.banner,192,2,{.77,.57,.30,.96});q.cardTrim:SetPosition(0,29,0);q.cardTrim:Show()
 q.cardBottom=image(q.banner,192,2,{.77,.57,.30,.96});q.cardBottom:SetPosition(0,-29,0);q.cardBottom:Show()
 q.cardAccent=image(q.banner,8,8,{.98,.69,.32,1});q.cardAccent:SetPosition(-101,0,0);q.cardAccent:Show()
 q.cardAccent2=image(q.banner,8,8,{.98,.69,.32,1});q.cardAccent2:SetPosition(101,0,0);q.cardAccent2:Show()
 if q.cardAccent.SetRotation then q.cardAccent:SetRotation(45);q.cardAccent2:SetRotation(45) end
 q.cardTitle=label(q.banner,38,white,UIFONT or HEADERFONT);q.cardTitle:SetPosition(0,1,0);q.cardTitle:Show()
 q.cardDetail=label(q.banner,18,white,CHATFONT or UIFONT or HEADERFONT);q.cardDetail:SetPosition(0,-17,0)
 q.cardTrack=image(q.banner,150,4,{.26,.17,.10,.95});q.cardTrack:SetPosition(0,-23,0)
 q.cardProgress=image(q.banner,150,4,{.98,.69,.32,1});q.cardProgress:SetPosition(0,-23,0)
 q.bg,q.edge,q.left,q.right,q.under=viewstate(),viewstate(),viewstate(),viewstate(),viewstate()
 q.alert,q.detail,q.promptbg,q.prompt,q.timerbg,q.timertext=viewstate(),viewstate(),viewstate(),viewstate(),viewstate(),viewstate()
 q.counterRoot,q.counterBG,q.counterLabel=viewstate(),viewstate(),viewstate()
 q.fxAge=0;q.fxClock=0;q.zoneAlpha=.88;q.arrowAlpha=.93
 q.clock=0;q.history=setmetatable({},{__mode='k'});q.netDue=0;q.rtt=.35;q.pingKnown=false
 q.routeThreats={};q.routeCandidates={};q.routeSeen={}
 q.counterDue=0;q.layoutDue=0
 return q
end
local function hideZones(q)
 if not q.zoneShown then return end
 q.zoneShown=false;q.pathShown=false;q.contourShown=false
 for _,w in ipairs(q.dots) do w._tkProjected=false;w:Hide() end
 for _,w in ipairs(q.path) do w._tkProjected=false;w:Hide() end
 for _,w in ipairs(q.pathBack) do w._tkProjected=false;w:Hide() end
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
 if (shape=='reach' or r==prepOther or r.shadowrook) and not rr then rr=range(e) end
 if r.shadowrook then
  local c=e.components and e.components.combat
  local tr=TUNING and TUNING.SHADOW_ROOK
  -- Replica publishes attack reach; derive the same scale used by prefab
  -- only when both tuning constants are available.
  local ar=call(e.replica and e.replica.combat,'GetAttackRangeWithWeapon')
  rr=c and n(c.hitrange) or type(tr)=='table' and n(tr.ATTACK_RANGE) and n(tr.HIT_RANGE) and n(ar) and ar/tr.ATTACK_RANGE*tr.HIT_RANGE or nil
 end
 if not rr then return end
 local pr=radius(p);local pad=pr+.7
 if r.prep then
  if r==prepBear then
   local rr0=mutatedBear(e) and 9 or math.max(7,tuning('BEARGER_MELEE_RANGE',6)+1)
   if mutatedBear(e) and (anim(e,'charge_roar_loop') or state(e)=='run') then rr0=13.5 end
   if tag(e,'hibernation') and e.components and e.components.timer and call(e.components.timer,'TimerExists','Yawn')==false then rr0=tuning('BEARGER_YAWN_RANGE',25) end
   return 'circle',x,z,rr0+pr+.25,ux,uz,0,0
  elseif range(e) then return 'reach',x,z,range(e)+pad,ux,uz,0,0 end
  return
 end
 if r==buttPre or r==butt or r==buttPost then
  local c=e.components and e.components.groundpounder
  local rad=c and n(c.initialRadius,1)+n(c.radiusStepDistance,2)*math.max(0,n(c.damageRings,3)-1)+n(c.ringWidth,1.5) or 6.5
  -- Jump moves backwards up to 6 world units; a conservative swept landing
  -- capsule around actual facing. No exact destination is invented on guests.
  local length=r==buttPost and .5 or 6
  return 'capsule',x-ux,z-uz,length,-ux,-uz,0,math.max(4+pr,rad)+.3
 end
 if r==bear[3] then
  local st=state(e);local combo=st and st~='attack' or not st and (anim(e,'atk1') or anim(e,'atk2') or anim(e,'atk1a'))
  if combo then
   local f=st and call(e.sg,'GetTimeInState') or nil
   f=type(f)=='number' and f/(FRAMES or 1/30) or animFrame(e)
   local first=(st=='attack_combo1' or not st and anim(e,'atk1')) and 27 or 23
   local last=first+6
   local advance=2.2
   if type(f)=='number' then advance=(6*math.max(0,first+1-math.max(first,f))+12*math.max(0,last-math.max(first+1,f)))*(FRAMES or 1/30) end
   advance=math.max(0,advance)+.25
   return 'sweptsector',x+ux*.5,z+uz*.5,rr+pr+.20,ux,uz,PI/2,advance
  end
 end
 if r.hazard then
  if r==sandspike then rr=anim(e,'short_pre') and .7 or anim(e,'med_pre') and .9 or 1.1
  elseif r==optic then rr=anim(e,'beam_wide_pre') or anim(e,'beam_wide_loop') or call(e.wide,'value')==true
   rr=rr and 5 or 2
  end
  return 'circle',x,z,rr+((r==icePing or r==meteor or r==missile or r==optic or r==arenaSpike or r==minion or r==orb or r==wormCrack) and pr or 0)+.20,ux,uz,0,0
 end
 if r.offset and shape~='twinlobes' then x=x+ux*r.offset;z=z+uz*r.offset end
 if shape=='twinlobes' then return shape,x,z,rr+pr+.15,ux,uz,(r.arc or 45)*PI/180,r.offset or 3 end
 if shape=='cliprect' then local margin=pr+.15;return shape,x-ux*margin,z-uz*margin,rr+2*margin,ux,uz,0,(r.width or 3.5)+margin end
 if shape=='rocksnip' then return shape,x,z,rr,ux,uz,pr+.15,r.estimate and 1 or 0 end
 if shape=='capsule' and r.width then return shape,x,z,rr,ux,uz,0,r.width+pr+.15 end
 if shape=='movingcircle' and r~=profiles.eyeofterror[1] then return 'circle',x,z,rr+pr+.20,ux,uz,0,0 end
 if r.phys and shape=='circle' then return shape,x,z,rr+pr+.15,ux,uz,0,0 end
 if r.phys and shape=='sector' then return shape,x,z,rr+pr+.15,ux,uz,PI/2,0 end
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
local function lobelimit(theta,r,a,d)
 local function one(delta)
  local dot=d*cos(delta);local d2=r*r-d*d*sin(delta)^2
  return d2>=0 and dot+sqrt(d2) or 0
 end
 return math.max(one(theta-a),one(theta+a))
end
local function rockWidth(f,scale,pad,dash)
 local dist,half=2.8*scale,7*scale
 local left,right=dist-half-pad,dist+half+pad
 if f<left or f>right then return -1 end
 local base=.3*scale*math.max(0,1-abs(clamp(f,dist-half,dist+half)-dist)/half)+pad
 local function c(at,r)
  local q=(r+pad)^2-(f-at)^2;return q>=0 and sqrt(q) or 0
 end
 if dash==1 then return math.max(base,c(.5,1.2*scale),c(1.9*scale,1.2*scale),c(2.9*scale,.8*scale)) end
 return math.max(base,c(1.1*scale,1.2*scale),c(2.1*scale,.8*scale))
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
 if sh=='twinlobes' then
  local b=-dx*uz+dz*ux
  local a=width*cos(angle);local side=width*sin(angle)
  return (f-a)^2+(b-side)^2<=r*r or (f-a)^2+(b+side)^2<=r*r
 end
 if sh=='cliprect' then return f>=0 and d<=r*r and abs(-dx*uz+dz*ux)<=width end
 if sh=='rocksnip' then return abs(-dx*uz+dz*ux)<=rockWidth(f,r,angle,width) end
 if sh=='capsule' then local along=clamp(f,0,r);local lx,lz=dx-ux*along,dz-uz*along;return lx*lx+lz*lz<=width*width end
 if sh=='sweptsector' then local b=-dx*uz+dz*ux;if f<0 then return false elseif f<=width then return abs(b)<=r end;return (f-width)^2+b*b<=r*r end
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
 if not r or not sh or r.moving then return false end
 if r.guide then return true end
 if r.hazard then return true end
 if r.prep then return sh=='circle' or sh=='reach' end
 if r==buttPre or r==butt or r==buttPost then return sh=='capsule' end
 if sh=='sweptsector' then return true end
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
 local trackX,_,trackZ=pos(q.active);local tracking=q.rule==bear[3] and (not q.remaining or q.remaining>18*(FRAMES or 1/30))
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
     if len>.01 then bias=1.05*(cx*ox+cz*oz)/len end
    end
    if q.moveX then bias=bias+.45*(cx*q.moveX+cz*q.moveZ) end
    if tracking or q.rule.prep then
     local bx,bz=trackX,trackZ
     if bx then local from=(px-bx)^2+(pz-bz)^2;local to=(px+c.dx-bx)^2+(pz+c.dz-bz)^2
      -- A short cut toward the tracking boss is less useful than lateral/outward movement.
      if to<from then bias=bias-2.0 end
     end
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
 -- Hysteresis: reuse a still-clear endpoint when close to best route cost.
 if previousX and count>0 then
  local dx,dz=previousX-px,previousZ-pz;local d=sqrt(dx*dx+dz*dz)
  if d>.15 and d<=candidates[1].d*1.25+.6 and outside(previousX,previousZ) and outside(px+dx*(1-math.min(.45/d,.5)),pz+dz*(1-math.min(.45/d,.5))) then
   if route({dx=dx,dz=dz,d=d}) then q.gx,q.gz,q.routeLength=previousX,previousZ,d;return end
  end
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
  elseif sh=='twinlobes' then local a=t*2*PI;local d=lobelimit(a,rr,angle,width);f,b=d*cos(a),d*sin(a)
  elseif sh=='cliprect' then
   local w=math.min(width,rr);local fmax=sqrt(math.max(0,rr*rr-w*w));local a=math.asin(clamp(w/rr,-1,1))
   if t<.25 then f=fmax*t/.25;b=w
   elseif t<.5 then local theta=a-2*a*(t-.25)/.25;f,b=rr*cos(theta),rr*sin(theta)
   elseif t<.75 then f=fmax*(1-(t-.5)/.25);b=-w
   else f=0;b=-w+2*w*(t-.75)/.25 end
  elseif sh=='rocksnip' then
   local lo,hi=(2.8-7)*rr-angle,(2.8+7)*rr+angle
   if t<.5 then f=lo+(hi-lo)*t*2;b=rockWidth(f,rr,angle,width)
   else f=hi-(hi-lo)*(t-.5)*2;b=-rockWidth(f,rr,angle,width) end
  elseif sh=='capsule' then
   if t<.25 then f=rr*t/.25;b=width
   elseif t<.5 then local a=PI/2-PI*(t-.25)/.25;f=rr+width*cos(a);b=width*sin(a)
   elseif t<.75 then f=rr*(1-(t-.5)/.25);b=-width
   else local a=-PI/2-PI*(t-.75)/.25;f=width*cos(a);b=width*sin(a) end
  elseif sh=='sweptsector' then
   if t<.15 then f=width*t/.15;b=rr
   elseif t<.65 then local a=PI/2-PI*(t-.15)/.50;f=width+rr*cos(a);b=rr*sin(a)
   elseif t<.80 then f=width*(1-(t-.65)/.15);b=-rr
   else f=0;b=-rr+2*rr*(t-.80)/.20 end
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
   local thick=col==6 and 12 or col==1 and 2.5 or (col==3 or col==5) and 7.5 or col==7 and 5 or 3.2
   if changed(w._tkLength,length,.05) or w._tkThickness~=thick then w._tkLength,w._tkThickness=length,thick;w:SetSize(length,thick) end
  end
 end
 -- Color/opacity-only animation: never scale or displace the true danger line.
 local alpha=col==6 and .95 or col==1 and .72 or (col==3 or col==5) and q.arrowAlpha or col==7 and .75 or q.zoneAlpha
 if w._tkColor~=col or w._tkAlpha~=alpha then
  w._tkColor,w._tkAlpha=col,alpha
  if col==6 then w:SetTint(.045,.03,.018,alpha) elseif col==1 then w:SetTint(.98,.77,.40,alpha) elseif col==4 then w:SetTint(1,.46,.20,alpha)
  elseif col==3 then w:SetTint(.80,1,.67,alpha) elseif col==5 then w:SetTint(1,.91,.59,alpha) elseif col==7 then w:SetTint(1,.66,.28,alpha) else w:SetTint(1,.24,.14,alpha) end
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
 local sh,x,z,rr,ux,uz,angle,width=q.frameShape,q.frameX,q.frameZ,q.frameR,q.frameUX,q.frameUZ,q.frameAngle,q.frameWidth
 if not sh then hideZones(q);return end
 local sw,shh=call(TheSim,'GetScreenSize');if not finite(sw) or not finite(shh) then hideZones(q);return end
 local sc=math.min(sw/1280,shh/720);if sc<=0 then hideZones(q);return end
 q.sw,q.sh,q.scale=sw,shh,sc
 q.lx,q.hxSafe,q.ly,q.hy=24*sc,sw-24*sc,112*sc,shh-92*sc
 local lx,hx,ly,hy=q.lx,q.hxSafe,q.ly,q.hy
 q.zoneShown=true
 -- The advisory envelope remains in calculations, but is NEVER drawn.
 -- Only committed, observable attack contours and real hazards appear.
 -- Unknown reach estimates are represented by a directional hint, not a circle.
 local committed=not r.prep and sh~='reach'
 if committed then
  offsets(q,sh,rr,angle,width)
  local vu,vz=ux,uz;if sh=='circle' then vu,vz=1,0 end
  local firstx,firsty=projectVertex(q,0,x,z,vu,vz)
  local prevx,prevy=firstx,firsty
  local col=q.phaseStyle=='impact' and 2 or 4
  for i=1,N do
   local bx,by;if i==N then bx,by=firstx,firsty else bx,by=projectVertex(q,i,x,z,vu,vz) end
   line(q,q.dots[i],prevx,prevy,bx,by,col);prevx,prevy=bx,by
  end
 elseif q.contourShown then
  for _,w in ipairs(q.dots) do w._tkProjected=false;w:Hide() end
 end
 q.contourShown=committed
 local px,_,pz=pos(p)
 if q.focusMode~='counter' and q.focusMode~='quiet' and q.gx and px and guideable(q,sh) and inside(px,pz,sh,x,z,rr,ux,uz,angle,width) and not inside(q.gx,q.gz,sh,x,z,rr,ux,uz,angle,width) then
  local ax,ay=call(TheSim,'GetScreenPos',px,.15,pz)
  local bx,by=call(TheSim,'GetScreenPos',q.gx,.15,q.gz)
  ax,ay,bx,by=clip(q,ax,ay,bx,by)
  if ax then
   local dx,dy=bx-ax,by-ay;local len=sqrt(dx*dx+dy*dy)
   if len>6*sc then
    local ux,uy=dx/len,dy/len
    local maxlen=math.min(math.max(len,78*sc),94*sc)
    if ux>0 then maxlen=math.min(maxlen,(hx-ax)/ux) elseif ux<0 then maxlen=math.min(maxlen,(lx-ax)/ux) end
    if uy>0 then maxlen=math.min(maxlen,(hy-ay)/uy) elseif uy<0 then maxlen=math.min(maxlen,(ly-ay)/uy) end
    bx,by=ax+ux*maxlen,ay+uy*maxlen
    local head=math.min(24*sc,maxlen*.45);local wing=head*.72;local arrow=(sh=='reach' or sh=='capsule' or sh=='sweptsector' or r.estimate or r.tracking or r.prep or r==bear[3] and (not q.remaining or q.remaining>(18*(FRAMES or 1/30)))) and 5 or 3
    local sx0,sy0=ax+ux*math.min(10*sc,maxlen*.22),ay+uy*math.min(10*sc,maxlen*.22)
    line(q,q.pathBack[1],sx0,sy0,bx,by,6)
    line(q,q.pathBack[2],bx,by,bx-ux*head-uy*wing,by-uy*head+ux*wing,6)
    line(q,q.pathBack[3],bx,by,bx-ux*head+uy*wing,by-uy*head-ux*wing,6)
    line(q,q.path[1],sx0,sy0,bx,by,arrow)
    line(q,q.path[2],bx,by,bx-ux*head-uy*wing,by-uy*head+ux*wing,arrow)
    line(q,q.path[3],bx,by,bx-ux*head+uy*wing,by-uy*head-ux*wing,arrow)
    -- An extra pair of short motion chevrons only on the RUN signal.
    if q.focusMode=='run' and maxlen>=60*sc then
     local tipx,tipy=bx-ux*head*.95,by-uy*head*.95
     local hh,ww=head*.61,wing*.62
     line(q,q.pathBack[4],tipx,tipy,tipx-ux*hh-uy*ww,tipy-uy*hh+ux*ww,6)
     line(q,q.pathBack[5],tipx,tipy,tipx-ux*hh+uy*ww,tipy-uy*hh-ux*ww,6)
     line(q,q.path[4],tipx,tipy,tipx-ux*hh-uy*ww,tipy-uy*hh+ux*ww,7)
     line(q,q.path[5],tipx,tipy,tipx-ux*hh+uy*ww,tipy-uy*hh-ux*ww,7)
    else
     for i=4,5 do q.path[i]._tkProjected=false;q.path[i]:Hide();q.pathBack[i]._tkProjected=false;q.pathBack[i]:Hide() end
    end
    if q.safeKind~=arrow then q.safeKind=arrow;q.safeAlpha=nil end
    local hint=r.prep and 'Заранее' or q.departure and q.departure<=.12 and 'БЕГИ' or arrow==5 and 'Отойти' or 'Отход'
    if q.safeText~=hint then q.safeText=hint;q.safe:SetString(hint) end
    q.pathShown=true
    -- Arrow alone is enough. Never draw words over the boss/player.
    q.safe:Show()
   else ax=nil end
  end
  if not ax and q.pathShown then q.pathShown=false;for _,w in ipairs(q.path) do w._tkProjected=false;w:Hide() end;for _,w in ipairs(q.pathBack) do w._tkProjected=false;w:Hide() end;q.safe._tkProjected=false;q.safe:Hide() end
 elseif q.pathShown then q.pathShown=false;for _,w in ipairs(q.path) do w._tkProjected=false;w:Hide() end;for _,w in ipairs(q.pathBack) do w._tkProjected=false;w:Hide() end;q.safe._tkProjected=false;q.safe:Hide() end
end
-- Lightweight cosmetic clock. Detected phase changes are immediate; the pulse
-- is not a countdown and never invents impact timing. Quantized opacity avoids
-- writing color every frame on every segment (geometry still projects each frame).
local function animateWarning(q,dt)
 if not q.active or not q.rule then q.fxAge=0;return end
 q.fxAge=math.min(100,q.fxAge+dt);q.fxClock=(q.fxClock+dt)%20
 local style=q.phaseStyle
 local hz=(style=='windup' or style=='prepared') and 1.65 or style=='impact' and 2.2 or .85
 local wave=.5+.5*cos(q.fxClock*2*PI*hz)
 local intro=math.max(0,1-q.fxAge/.22);intro=intro*intro
 local beat=math.max(wave,intro)
 q.zoneAlpha=.60+math.floor(beat*3+.5)*.035
 q.arrowAlpha=.96+math.floor((.5+.5*cos(q.fxClock*2*PI*.65))*2+.5)*.02
 if q.alerts and q.bannerShown then
  local a=.80+math.floor(beat*5+.5)*.04
  if q.bannerAlpha~=a or q.bannerStyle~=style then
   q.bannerAlpha,q.bannerStyle=a,style
   local r,g,b=.91,.37,.22;if style=='windup' or style=='prepared' then r,g,b=.98,.69,.32 end
   q.edge:SetTint(r,g,b,a);q.left:SetTint(r,g,b,a);q.right:SetTint(r,g,b,a)
   q.under:SetTint(r,g,b,.30+(a-.80)*2.5)
   q.bg:SetTint(.10,.075,.05,.80+(a-.80)*.4)
   q.alert:SetColour(style=='windup' and .99 or 1,style=='windup' and .79 or .74,style=='windup' and .44 or .53,1)
  end
 end
 if q.pathShown and q.safeAlpha~=q.arrowAlpha then q.safeAlpha=q.arrowAlpha;if q.safeKind==5 then q.safe:SetColour(.98,.76,.35,q.arrowAlpha) else q.safe:SetColour(.52,.86,.54,q.arrowAlpha) end end
end
local function netDelay(p,q)
 if TheWorld and TheWorld.ismastersim then q.pingKnown=true;return 0 end
 if q.clock>=q.netDue then
  q.netDue=q.clock+1
  local clients=call(TheNet,'GetClientTable')
  if type(clients)=='table' and p.userid then
   for _,v in pairs(clients) do if type(v)=='table' and v.userid==p.userid then
    local ping=tonumber(v.ping)
    if ping and ping==ping and ping>0 and ping<=3000 then q.rtt=clamp(ping/1000,.04,2.5);q.pingKnown=true;q.pingAt=q.clock end
    break
   end end
  end
 end
 if not q.pingAt or q.clock-q.pingAt>3 then q.pingKnown=false;return math.max(.35,q.rtt) end
 return q.rtt
end
local function calculateDeparture(p,q,dt)
 q.departure=nil;q.impactETA=nil;q.travel=nil;q.margin=nil;q.trackingRisk=false
 if not q.active or not q.rule then q.gx,q.gz,q.routeLength=nil,nil,nil;q.frameShape=nil;return end
 local sh,x,z,rr,ux,uz,angle,width=geometry(q.active,q.rule,p)
 q.frameShape,q.frameX,q.frameZ,q.frameR,q.frameUX,q.frameUZ,q.frameAngle,q.frameWidth=sh,x,z,rr,ux,uz,angle,width
 local px,_,pz=pos(p)
 if sh and px then
  q.inZone=inside(px,pz,sh,x,z,rr,ux,uz,angle,width)
  if q.inZone and guideable(q,sh) then
   if q.gx and inside(q.gx,q.gz,sh,x,z,rr,ux,uz,angle,width) then q.guide=1 end
   q.guide=q.guide+dt
   if q.guide>=(q.gx and .085 or .12) then q.guide=0;guide(p,q,sh,x,z,rr,ux,uz,angle,width) end
  else q.gx,q.gz,q.routeLength=nil,nil,nil;q.guide=1 end
 else q.gx,q.gz,q.routeLength=nil,nil,nil end
 if q.gx and #q.routeThreats>1 then
  for _,t in ipairs(q.routeThreats) do
   if t.e~=q.active then
    local ts,tx,tz,tr,tu,tv,ta,tw=geometry(t.e,t.r,p)
    if not ts or inside(q.gx,q.gz,ts,tx,tz,tr,tu,tv,ta,tw) then q.gx,q.gz=nil,nil;q.guide=1;break end
   end
  end
 end
 local raw=q.remaining
 if sh and px and q.rule==bear[3] and not q.inZone and (not raw or raw>18*(FRAMES or 1/30)) then
  local dx,dz=px-x,pz-z;local envelope=rr+(sh=='sweptsector' and width or 0)+1.2
  q.trackingRisk=dx*dx+dz*dz<=envelope*envelope
 end
 local lag=netDelay(p,q)
 if type(raw)=='number' and raw>0 then q.impactETA=math.max(0,raw-lag*.55-.035) end
 -- Do not grant a 'wait' instruction without an actual checked route AND a
 -- live impact observation. On an uncertain path always leave early.
 if q.trackingRisk then q.departure=0;return end
 if not q.inZone or q.selectedShape=='reach' and not q.targeted then return end
 q.departure=0
 if q.rule.prep or not raw or raw<=0 or not q.gx or not px or not q.routeLength then return end
 local loco=p.components and p.components.locomotor
 local speed=n(call(loco,'GetRunSpeed'))
 -- No optimistic 'wait' if actual movement speed or latency is unavailable.
 if not speed or not q.pingKnown or lag>.60 or q.estimated then return end
 speed=clamp(speed,.5,20)*.87
 local dx,dz=q.gx-px,q.gz-pz;local length=sqrt(dx*dx+dz*dz)
 -- Do not use stale short path if our destination moved inside the current
 -- zone. Remaining distance includes a small finishing buffer.
 if not sh or inside(q.gx,q.gz,sh,x,z,rr,ux,uz,angle,width) then q.gx,q.gz=nil,nil;q.guide=1;return end
 local travel=(length+.22)/speed
 local busy=tag(p,'attack') or tag(p,'busy') or call(p.sg,'HasStateTag','attack')
 local margin=.43+lag+.11+.16+(busy and .18 or 0)+(bearger(q.active) and .20 or 0)
 q.travel,q.margin=travel,margin;q.departure=math.max(0,raw-travel-margin)
end
-- One decision, shared by arrows and badge. Never display a green attack cue
-- during a committed strike or an unverified unknown window.
local function focusDecision(p,q)
 local r=q.rule;local e=q.active
 local hits=q.counterHits or 0
 if r and e then
  if r.shelter then return 'shelter','УКРОЙСЯ',nil end
  if not r.prep then
   if q.trackingRisk or q.inZone and (q.selectedShape~='reach' or q.targeted) or not q.selectedShape and q.targeted then
    -- Novice reaction margin already included; do not make a late timer a test.
    if not q.departure or q.departure<=.20 or q.phaseStyle=='impact' then return 'run','БЕГИ!',q.impactETA end
    return 'ready','ОТХОД',q.impactETA
   end
   if not q.selectedShape and (q.localCount or 0)>0 then return 'ready','ОТХОД',q.impactETA end
   -- Outside a real hit region don't show a perpetual safe badge.
  elseif q.remaining and q.remaining>0 and q.inZone then return 'run','БЕГИ!',q.impactETA end
 end
 if hits>0 and q.counterEntity and not q.gearCritical and (not r or r.prep or q.phaseStyle~='windup' and q.active==q.counterEntity and not r.hazard and not r.moving) then
  local word=hits==1 and ' УДАР' or hits<=4 and ' УДАРА' or ' УДАРОВ'
  return 'counter',tostring(hits)..word,nil
 end
 -- Prepared geometry is an advisory only. If an observed recovery still
 -- leaves a verified departure window, there is nothing to alert about yet.
 if r and r.prep and q.inZone then
  local speed=n(call(p.components and p.components.locomotor,'GetRunSpeed'))
  local left=q.counterWindow
  local enough=speed and q.pingKnown and q.routeLength and left and left>(q.routeLength+.30)/(speed*.87)+.85+(q.rtt or .35)
  if not enough then
   if q.gearCritical and q.gearWarning then return 'gear',q.gearWarning,nil end
   return 'retreat','ОТОЙДИ',nil
  end
 end
 if (e or q.counterEntity) and q.gearWarning then return 'gear',q.gearWarning,nil end
 return 'quiet',nil,nil
end
local function focusCue(p,q)
 if not q.alerts or q.focusMode=='quiet' then
  if q.cardShown then q.cardShown=false;q.banner:Hide() end
  return
 end
 local mode,title,eta=q.focusMode,q.focusText,q.focusETA
 if not title then if q.cardShown then q.cardShown=false;q.banner:Hide() end;return end
 local detail
 if mode=='gear' then
  if title=='НЕТ ОРУЖИЯ' then title,detail='ОРУЖИЕ!','нет в руках'
  elseif title=='НЕТ БРОНИ' then title,detail='БРОНЯ!','нет защиты'
  elseif title:find('HP',1,true) then detail=title;title='МАЛО HP'
  else detail=title;title='БРОНЯ!' end
 elseif mode=='shelter' then detail='За преграду'
 elseif mode=='run' and q.rule and (q.rule==bear[3] or q.rule==profiles.moose[1]) and eta==nil then detail='Выбивает оружие'
 end
 -- Timer stays readable but never required: only genuine observed time,
 -- alongside a shrinking bar, with no second timer to decode.
 local timer=type(eta)=='number' and q.remaining and q.remaining>0 and not q.estimated
 if timer then
  detail=string.format('%.1f с',math.max(0,math.floor(eta*10)/10))
  local phase=q.rule
  if q.timerRule~=phase or q.timerActor~=q.active or not q.timerETA or eta>q.timerETA+.12 then q.timerInitial=math.max(.15,eta);q.timerRule=phase;q.timerActor=q.active end
  q.timerETA=eta
  local w=math.max(1,math.floor(150*clamp(eta/(q.timerInitial or .15),0,1)+.5))
  if q.timerWidth~=w then q.timerWidth=w;q.cardProgress:SetSize(w,4);q.cardProgress:SetPosition(-75+w/2,-25,0) end
  if not q.progressShown then q.progressShown=true;q.cardTrack:SetPosition(0,-25,0);q.cardTrack:Show();q.cardProgress:Show() end
 else
  q.timerETA=nil;q.timerRule=nil;if q.progressShown then q.progressShown=false;q.cardTrack:Hide();q.cardProgress:Hide() end
 end
 local sw,sh=call(TheSim,'GetScreenSize')
 local px,_,pz=pos(p)
 if finite(sw) and finite(sh) and sw>0 and sh>0 then
  local sc=math.min(sw/1280,sh/720)
  local sx,sy;if px then sx,sy=call(TheSim,'GetScreenPos',px,.12,pz) end
  local lw,lh=sw/sc,sh/sc
  local x,y=0,-120
  if finite(sx) and finite(sy) then
   local cx,cy=(sx-sw/2)/sc,(sy-sh/2)/sc
   x,y=cx,cy-124
   -- Below player, away from HP above and the direction chevrons. Keep clear
   -- of inventory and lateral controls; if near bottom, select safer side.
   local bottom=-lh/2+175
   if y<bottom then
    local bsx
    local bx,_,bz=pos(q.active)
    if bx then bsx=call(TheSim,'GetScreenPos',bx,.12,bz) end
    local side=finite(bsx) and (sx>=bsx and 1 or -1) or (cx>0 and -1 or 1)
    if cx+side*145>lw*.25 or cx+side*145<-lw*.25 then side=-side end
    x=cx+side*145;y=math.max(bottom,cy-19)
   end
   x=clamp(x,-lw*.27,lw*.27);y=clamp(y,bottom,lh/2-145)
  end
  if q.cardX~=x or q.cardY~=y then q.cardX,q.cardY=x,y;q.banner:SetPosition(x,y,0) end
 end
 if q.cardText~=title then q.cardText=title;q.cardTitle:SetString(title) end
 if q.cardSub~=detail then q.cardSub=detail;q.cardDetail:SetString(detail or '') end
 local hasDetail=detail~=nil
 if q.hasDetail~=hasDetail then q.hasDetail=hasDetail;if hasDetail then q.cardTitle:SetPosition(0,8,0);q.cardDetail:Show() else q.cardTitle:SetPosition(0,0,0);q.cardDetail:Hide() end end
 if q.cardColor~=mode then
  q.cardColor=mode
  local r,g,b,br,bg,bb=1,.77,.39,.20,.12,.045
  if mode=='run' or mode=='shelter' then r,g,b,br,bg,bb=1,.70,.46,.39,.075,.035
  elseif mode=='counter' then r,g,b,br,bg,bb=.69,1,.62,.12,.24,.11
  elseif mode=='gear' then r,g,b,br,bg,bb=1,.76,.44,.28,.13,.05 end
  q.cardTitle:SetColour(1,.97,.85,1);q.cardDetail:SetColour(r,g,b,1)
  q.cardBG:SetTint(br,bg,bb,.97);q.cardInner:SetTint(br*.43,bg*.43,bb*.43,.97)
  q.cardAccent:SetTint(r,g,b,1);q.cardAccent2:SetTint(r,g,b,1)
  q.cardTrim:SetTint(r,g,b,.98);q.cardBottom:SetTint(r,g,b,.98)
  q.cardProgress:SetTint(r,g,b,1)
 end
 if not q.cardShown then q.banner:Show();q.cardShown=true end
end
local function update(p,q,dt)
 if ThePlayer~=p or not valid(p) or p._tkDanger~=q or p.HUD~=q.hud then
  if not q.closed then q.closed=true;if q.root.StopUpdating then q.root:StopUpdating() end
  if q.task then q.task:Cancel();q.task=nil end
  if p._tkDanger==q then p._tkDanger=nil end
  q.root:Kill() end;return
 end
 dt=math.min(.1,math.max(0,tonumber(dt) or .016))
 q.clock=q.clock+dt;q.detect=q.detect+dt
 if tag(p,'playerghost') or tag(p,'isdead') then
  hideZones(q);q.banner:Hide();q.cardShown=false;q.bannerShown=false;q.focusMode='quiet';q.timerETA=nil;q.active=nil;q.rule=nil;q.counterHits=0;q.counterEntity=nil;q.counterShown=false;q.gx,q.gz=nil,nil;q.history=setmetatable({},{__mode='k'});q.detect=1;q.wasArmed=nil;q.weaponLost=nil;q.hadArmor=nil
  return
 end
 equipmentCue(p,q)
 local px,_,pz=pos(p)
 if px and q.movePX then
  local dx,dz=px-q.movePX,pz-q.movePZ;local len=sqrt(dx*dx+dz*dz)
  if len>.025 then q.moveX,q.moveZ=dx/len,dz/len;q.moveAt=q.clock elseif q.moveAt and q.clock-q.moveAt>.22 then q.moveX,q.moveZ=nil,nil end
 end
 q.movePX,q.movePZ=px,pz
 if q.active and (not valid(q.active) or tag(q.active,'isdead') or q.rule and q.rule.hazard and not hazard(q.active)) then q.detect=1 end
 if q.detect>=.032 then
  q.detect=0
  local e,r,priority,count,localCount=nil,nil,-1,0,0
  local px,_,pz=pos(p)
  local obs,prev,pool=q.obs,q.prev,q.samples
  for k in pairs(obs) do obs[k]=nil end
  local used=0
  local prep,prepDist=nil,math.huge
  local observedNow=type(GetTime)=='function' and GetTime() or q.clock
  if type(observedNow)~='number' then observedNow=q.clock end
  for _,v in ipairs(q.near) do if valid(v) and not dead(v) then
   local rr,frame,info,seen,animation=detect(v);local estimated=false
   local h=q.history[v];if not h then h={};q.history[v]=h end
   if rr and animation and info and info[1]>0 and not frame and rr~=profiles.klaus[2] then
    if h.at and observedNow-h.at<=.10 and observedNow>=h.at and (h.rule~=rr or h.animation~=animation) then h.start=observedNow end
    if h.start and h.rule==rr and h.animation==animation or h.start and observedNow-h.start<.001 then
     frame=math.max(0,observedNow-h.start)/(FRAMES or 1/30);estimated=true
     -- We know only the receipt time, never grant extra reaction time from it.
     if frame>info[1] then frame=nil end
    end
   else h.start=nil end
   h.at,h.rule,h.animation=observedNow,rr,animation
   if rr then
    used=used+1;local o=pool[used];if not o then o={};pool[used]=o end
    o.rule,o.frame,o.info,o.seen,o.estimated=rr,frame,info,seen,estimated;o.linkOwner=nil;obs[v]=o
   elseif not hazardRules[v.prefab] and px then
    local pr=earlyRule(v,p)
    if pr then
     local sh,x,z,rad=geometry(v,pr,p)
     if sh then local d=(px-x)^2+(pz-z)^2
      if d<=(rad+2.5)^2 and d<prepDist then prep,prepDist={e=v,r=pr},d end
     end
    end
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
  local membership=false;local ph,style,remaining;local selectedEstimated=false;local targeted=false;local inZone=false;local nroute=0;local uncertain,approx=false,false;local threats=q.routeThreats
  for _,v in ipairs(q.near) do local o=obs[v]
   if o and not o.dedup then
    local rr=o.rule
    count=count+1
    local rank=0;local sh,x,z,rad,ux,uz,ang,w=geometry(v,rr,p)
    local vx,_,vz=pos(v);local dist=px and vx and (px-vx)^2+(pz-vz)^2 or math.huge
    if px and sh and inside(px,pz,sh,x,z,rad,ux,uz,ang,w) then rank=4
    elseif target(v)==p then rank=3
    elseif px and sh and (px-x)^2+(pz-z)^2<=(rad+4)^2 then rank=2
    elseif rr.shelter and (dist<=900 or call(TheWorld and TheWorld.Map,'IsPointInWagPunkArenaAndBarrierIsUp',px,0,pz)==true) then rank=3
    elseif dist<=100 then rank=1 end
    local own=target(v)==p
    if rank>0 then
     localCount=localCount+1
     if staticGuide(rr,sh) or sh=='reach' and own or sh=='capsule' and rr==deer[2] then
      if sh=='reach' or sh=='capsule' or rr.estimate or rr.tracking then approx=true end;nroute=nroute+1;local t=threats[nroute] or {};threats[nroute]=t;t.e,t.r=v,rr
     else uncertain=true end
     local score=rank+(rr.hazard and .3 or 0)-math.min(dist,1000)*.0001
     if score>priority then e,r,priority=v,rr,score;q.selectedShape=sh;ph,style,remaining=phase(v,rr,o.frame,o.info,o.seen);targeted=own;inZone=rank==4;selectedEstimated=o.estimated
      if o.linkOwner and obs[o.linkOwner] then local a=obs[o.linkOwner];local _,_,t=phase(o.linkOwner,a.rule,a.frame,a.info,a.seen);remaining=t;selectedEstimated=a.estimated end
     end
    elseif rr.hazard and sh then nroute=nroute+1;local t=threats[nroute] or {};threats[nroute]=t;t.e,t.r=v,rr end
    if prev[v]~=rr then membership=true end
   end
  end
  if not e and prep then
   e,r=prep.e,prep.r;local sh,x,z,rad,ux,uz,ang,w=geometry(e,r,p)
   q.selectedShape=sh;ph,style,remaining=phase(e,r);targeted=target(e)==p
   inZone=inside(px,pz,sh,x,z,rad,ux,uz,ang,w)
   localCount=1;nroute=nroute+1;local t=threats[nroute] or {};threats[nroute]=t;t.e,t.r=e,r
   uncertain=false;approx=true
   if count==0 then count=1 end
  end
  for v in pairs(prev) do if not obs[v] or obs[v].dedup then membership=true end;prev[v]=nil end
  for v,o in pairs(obs) do if not o.dedup then prev[v]=o.rule end;o.dedup=nil end
  if membership or count~=q.activeCount or localCount~=q.localCount then q.gx,q.gz=nil,nil;q.guide=1 end
  for i=nroute+1,#threats do threats[i]=nil end
  q.activeCount,q.localCount=count,localCount;q.uncertainRoute=uncertain or localCount>1 and approx
  q.targeted,q.inZone=targeted,inZone;q.remaining=remaining;q.estimated=selectedEstimated
  if e~=q.active or r~=q.rule then q.gx,q.gz=nil,nil;q.guide=1;q.fxAge=0;q.fxClock=0
  elseif style~=q.phaseStyle then q.fxAge=0;q.fxClock=0 end
  q.active,q.rule=e,r;q.phaseStyle=style
  if q.alerts and e then
   local str=r.label
   if str~=q.lastAlert then q.lastAlert=str;q.alert:SetString(str) end
   local sh=q.selectedShape
   local desc=r.prep and 'Возможная дальность' or sh=='reach' and 'Дальность удара' or r.shape=='movingcircle' and 'Текущая зона рывка' or sh=='deercone' and 'Область шипов' or sh and ((r.shape=='target' or r.shape=='corridor') and 'Оценка траектории' or 'Граница зоны') or 'Зона недоступна'
   local msg=(ph or 'Атака')..' / '..(r.hazard and 'Реальная зона' or desc)
   if q.lastStyle~=style then q.lastStyle=style;q.bannerAlpha=nil end
   if msg~=q.lastDetail then q.lastDetail=msg;q.detail:SetString(msg) end
   if not q.bannerShown then q.bannerShown=true;q.bannerAlpha=nil end
  elseif q.bannerShown then q.bannerShown=false end
 end
 calculateDeparture(p,q,dt)
 if (q.alerts or q.zones) and (q.clock>=q.counterDue or q.counterHits and q.counterHits>0 and q.active and not q.rule.prep and (q.phaseStyle=='windup' or q.active~=q.counterEntity or q.rule.hazard or (q.localCount or 0)>1)) then
  q.counterDue=q.clock+.06;netDelay(p,q)
  local e,hits,window=countCounter(p,q)
  q.counterEntity,q.counterHits,q.counterWindow=e,hits,window
  if e then
   local text=hits>0 and ('Удары ≈ '..hits..'  •  затем отход') or 'Удары: 0  •  нет окна'
   if q.counterText~=text then
    q.counterText=text;q.counterLabel:SetString(text)
    if hits>0 then q.counterLabel:SetColour(.65,.94,.65,1) else q.counterLabel:SetColour(.98,.75,.48,1) end
   end
   if q.alerts and not q.counterShown then q.counterShown=true;q.counterRoot:Show() elseif not q.alerts then q.counterShown=false;q.counterRoot:Hide() end
  elseif q.counterShown then q.counterShown=false;q.counterRoot:Hide() end
 elseif not q.alerts and q.counterShown then q.counterShown=false;q.counterRoot:Hide() end
 animateWarning(q,dt)
 if q.alerts and q.bannerShown then
  local status,urgent
  if q.rule.shelter then status='УКРОЙСЯ ЗА ПРЕГРАДОЙ';urgent=true
  elseif q.rule.prep then
   local f=animFrame(q.active);local isNormal=q.rule==prepBear and not mutatedBear(q.active)
   local recovery=isNormal and f and ((anim(q.active,'atk') and f>=34 and f<47) or (anim(q.active,'ground_pound') and f>=34 and f<41))
   status=recovery and 'УДАР ПРОШЁЛ' or q.inZone and 'ОТОЙДИ ДО ЗАМАХА' or 'ГОТОВЬСЯ К ОТХОДУ';urgent=not recovery and q.inZone
  elseif q.trackingRisk then status='БЕГИ ДО ПОВОРОТА';urgent=true
  elseif q.inZone and (q.selectedShape~='reach' or q.targeted) then
   urgent=not q.departure or q.departure<=.12
   status=urgent and 'БЕГИ СЕЙЧАС' or 'ГОТОВЬСЯ К ОТХОДУ'
  elseif q.selectedShape=='reach' then status=q.targeted and 'ВНЕ ДАЛЬНОСТИ' or 'ДАЛЬНОСТЬ УДАРА'
  elseif q.selectedShape then status='ВНЕ КОНТУРА'
  elseif q.targeted then status='ОТХОДИ СЕЙЧАС';urgent=true end
  if status then
   if q.promptText~=status then q.promptText=status;q.prompt:SetString(status) end
   if q.promptUrgent~=urgent then q.promptUrgent=urgent;if urgent then q.prompt:SetColour(1,.54,.32,1);q.promptbg:SetTint(.22,.067,.04,.90) else q.prompt:SetColour(.98,.89,.68,1);q.promptbg:SetTint(.10,.075,.05,.79) end end
   if not q.promptShown then q.promptShown=true;q.promptbg:Show();q.prompt:Show() end
  elseif q.promptShown then q.promptShown=false;q.prompt:Hide();q.promptbg:Hide() end
  local timer
  if q.impactETA and q.remaining then
   local hit=math.floor(q.impactETA*10)/10
   local left=q.departure and math.floor(q.departure*10)/10
   timer=hit<=0 and 'Удар СЕЙЧАС' or 'Удар ≈ '..string.format('%.1f',hit)..' с'
   if q.trackingRisk or q.inZone and (q.selectedShape~='reach' or q.targeted) then timer=timer..'  •  Старт '..(left and left>.1 and ('≈ '..string.format('%.1f',left)..' с') or 'СЕЙЧАС') end
  elseif q.rule.prep then
   local cd=call(q.active.components and q.active.components.combat,'GetCooldown')
   if type(cd)=='number' and cd>0 and cd<10 then timer='КД обычного удара ≈ '..string.format('%.1f',math.max(0,cd))..' с'
   else timer='Удар: возможен   •   Отход заранее' end
  elseif q.inZone and (q.selectedShape~='reach' or q.targeted) then timer='Удар: '..(q.phaseStyle=='impact' and 'СЕЙЧАС' or 'момент неизвестен')..'  •  Старт сейчас' end
  if timer then
   if q.timerLabel~=timer then q.timerLabel=timer;q.timertext:SetString(timer) end
   if not q.timerShown then q.timerShown=true;q.timerbg:Show();q.timertext:Show() end
  elseif q.timerShown then q.timerShown=false;q.timerbg:Hide();q.timertext:Hide() end
 else
  if q.promptShown then q.promptShown=false;q.prompt:Hide();q.promptbg:Hide() end
  if q.timerShown then q.timerShown=false;q.timerbg:Hide();q.timertext:Hide() end
 end
 q.focusMode,q.focusText,q.focusETA=focusDecision(p,q)
 draw(p,q,dt)
 focusCue(p,q)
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
  q.task=p:DoPeriodicTask(.25,function()if p._tkDanger==q and ThePlayer==p then scan(p,q) else stop(p,q) end end)
  function q.root:OnUpdate(dt) update(p,q,dt) end
  q.root:StartUpdating()
 end
 q[key]=on==true;q.counterDue=0
 if not q.zones then hideZones(q);q.gx,q.gz=nil,nil end
 if not q.alerts then q.bannerShown=false;q.cardShown=false;q.banner:Hide() end
 if not q.zones and not q.alerts then stop(p,q) else q.detect=1;update(p,q,.016) end
 return true
end
