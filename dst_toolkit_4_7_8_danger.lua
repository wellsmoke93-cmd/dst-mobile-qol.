-- DST Toolkit 4.7.5 / reaction-aware attack contours
-- Active attack contours and checked exit direction; no alerts, timer, counter, RPC, chat or input actions.
-- Profiles use the mirrored DST stategraphs and TUNING, not guessed cooldowns.
local PI=math.pi
local sin,cos,sqrt,abs=math.sin,math.cos,math.sqrt,math.abs
local function call(o,k,...)
 if o and type(o[k])=='function' then local ok,a,b,c=pcall(o[k],o,...);if ok then return a,b,c end end
end
local function n(v,d) return type(v)=='number' and v==v and v>0 and v<math.huge and v or d end
local function tuning(k,d) return n(TUNING and TUNING[k],d) end
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
local function pos(e)
 local x,y,z=call(e and e.Transform,'GetWorldPosition')
 if type(x)=='number' and type(y)=='number' and type(z)=='number' and x==x and y==y and z==z and abs(x)<math.huge and abs(y)<math.huge and abs(z)<math.huge then return x,y,z end
end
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
profiles.alterguardian_phase1[1].key='ALTERGUARDIAN_PHASE1_ROLLRANGE';profiles.alterguardian_phase1[1].default=2.25
profiles.alterguardian_phase1[1].projected=true
profiles.eyeofterror[1].projected=true;profiles.eyeofterror[3].shape='movingcircle';profiles.eyeofterror[3].key='EYEOFTERROR_CHARGE_AOERANGE';profiles.eyeofterror[3].default=1.75;profiles.eyeofterror[3].projected=true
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
 [profiles.bearger[3]]={atk={32,34},atk1={32,34},atk2={28,30},atk1a={28,30}},[butt]={butt={8}},[buttPost]={butt_pst={0,12}},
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
local function bearNext(e)
 local sm=e.sg and e.sg.statemem
 local st=state(e)
 if st~='bi' or not sm then return end
 local nextst=sm.endstate
 if nextst=='attack' then return e.cancombo and 'attack_combo1' or 'attack' end
 if nextst=='attack_combo1' or nextst=='attack_combo2' or nextst=='attack_combo1a' then return nextst end
end
local function bearTracking(e)
 if bearNext(e) then return true end
 local sm=e.sg and e.sg.statemem
 if sm and type(sm.tracking)=='boolean' then return sm.tracking end
 local elapsed=call(e.sg,'GetTimeInState')
 local f=type(elapsed)=='number' and elapsed>=0 and elapsed/(FRAMES or 1/30) or animFrame(e)
 return not f or f<10
end
local function phase(e,r,frame,info,observedAlready)
 if r==bear[3] and bearNext(e) then
  local left=animLeft(e);local st=bearNext(e)
  return 'Готовит удар','windup',left and left+(timing[r][st] or 28)*(FRAMES or 1/30) or nil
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
 elseif r==profiles.eyeofterror[3] then return 'Замах','windup',animLeft(e)
 elseif r==profiles.alterguardian_phase1[1] then
  local pre=state(e)=='roll_start' or not state(e) and anim(e,'roll_pre')
  return pre and 'Готовит перекат' or 'Перекат',pre and 'windup' or 'impact',pre and animLeft(e) or nil end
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
 [profiles.bearger[1]]={yawn=51},[bear[2]]={pound=34},[bear[3]]={attack=34,attack_combo1=34,attack_combo2=30,attack_combo1a=30},[buttPost]={butt_pst=12},[profiles.dragonfly[2]]={attack=17},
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
 if list==bear and bearNext(e) then return bear[3] end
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
-- Ink-edged ember contour: the inner stroke and the dark outer stroke
-- share the very same projected geometry. Small runic marks are decorative
-- and never change the area. A separate pair of luminous exit chevrons is
-- shown only inside a currently visible attack with a checked route.
local function make(p)
 local root=p.HUD:AddChild(require('widgets/widget')('ToolkitEmberRadius'))
 root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_MIDDLE);root:SetScaleMode(SCALEMODE_PROPORTIONAL);root:SetPosition(0,0,0);root:SetClickable(false)
 local q={root=root,world=TheWorld,hud=p.HUD,zones=true,near={},dots={},rim={},marks={},path={},pathBack={},detect=1,active=nil,scanBoss={},scanBossDist={},scanHaz={},scanHazDist={},hazards={},obs={},samples={},offsetF={},offsetB={},routeThreats={},routeCandidates={},routeSeen={},prev={},guide=1,fxAge=1}
 -- All under-strokes before all face-strokes, so edges join without seams.
 for i=1,40 do q.rim[i]=image(root,4,4,{.095,.035,.025,.88}) end
 for i=1,40 do q.dots[i]=image(root,4,4,{1,.46,.20,.75}) end
 for i=1,10 do q.marks[i]=image(root,4,4,{1,.72,.36,.95}) end
 for i=1,5 do q.pathBack[i]=image(root,5,5,{.035,.035,.025,.96}) end
 for i=1,5 do q.path[i]=image(root,5,5,{.76,1,.65,1}) end
 return q
end
local function hideParts(arr)
 for _,w in ipairs(arr) do if w._tkProjected then w._tkProjected=false;w:Hide() end end
end
local function hideArrow(q)
 if not q.pathShown then return end
 q.pathShown=false;hideParts(q.path);hideParts(q.pathBack)
end
local function hideZones(q)
 if q.zoneShown then
  q.zoneShown=false;hideParts(q.dots);hideParts(q.rim);hideParts(q.marks)
 end
 hideArrow(q);if q.secondaryParts then hideParts(q.secondaryParts) end;q.gx,q.gz,q.routeLength=nil,nil,nil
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
 local na,nh,totalHaz,totalBoss=0,0,0,0
 for _,e in ipairs(found) do
  if e and e~=p and e.Transform then
   local ish=hazardRules[e.prefab]~=nil
   local candidate=ish or (not tag(e,'FX') and boss(e))
   if candidate and valid(e) and (ish or not dead(e)) then
    local ex,_,ez=pos(e)
    if ex then local d=(ex-x)^2+(ez-z)^2;if ish then totalHaz=totalHaz+1;nh=nearest(h,hd,nh,e,d) else totalBoss=totalBoss+1;na=nearest(a,ad,na,e,d) end end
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
 -- A capped scan cannot prove the path clear when relevant threats were omitted.
 q.scanOverflow=totalHaz>nh or totalBoss>na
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
 if (shape=='reach' or r.shadowrook) and not rr then rr=range(e) end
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
 if r.projected then
  -- Source: rolling Champion collision uses ROLLRANGE (not slam AOERANGE),
  -- centered .5 ahead; Eye/Twins use 3-CHARGE_AOERANGE. Preview only
  -- the short forward trajectory, not the whole hypothetical future charge.
  local v,offset
  if r==profiles.alterguardian_phase1[1] then v=10;offset=.5
  else
   local st=state(e);local data=e._chargedata
   local twin=e.prefab=='twinofterror1' and 1 or e.prefab=='twinofterror2' and 2 or nil
   local normal=twin and tuning('TWIN'..twin..'_CHARGESPEED',twin==1 and 20 or 23) or tuning('EYEOFTERROR_CHARGESPEED',15)
   local mouth=twin and tuning('TWIN'..twin..'_MOUTH_CHARGESPEED',twin==1 and 22 or 25) or normal*1.25
   v=st=='charge_loop' and (data and n(data.eyechargespeed) or normal) or st=='mouthcharge_loop' and (data and n(data.mouthchargespeed) or mouth) or math.max(normal,mouth)
   offset=3-rr
  end
  -- Actual physical velocity is useful if available, but a zero replicated
  -- speed during windup is not an estimate of the upcoming dash.
  local vx,_,vz=call(e.Physics,'GetVelocity')
  if not (r==profiles.eyeofterror[3] or state(e)=='roll_start' or anim(e,'roll_pre')) and type(vx)=='number' and type(vz)=='number' then
   local forward=vx*ux+vz*uz;if forward>1 and forward<40 then v=forward end
  end
  local net=p._tkDanger and p._tkDanger.netDelay or .22
  local horizon=.42+clamp(net,.035,.28)
  return 'capsule',x+ux*offset,z+uz*offset,clamp(v*horizon,2.5,16),ux,uz,0,rr+pr+.18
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
  local upcoming=bearNext(e);local st=upcoming or state(e);local combo=st and st~='attack' or not st and (anim(e,'atk1') or anim(e,'atk2') or anim(e,'atk1a'))
  if combo then
   local f=not upcoming and st and call(e.sg,'GetTimeInState') or nil
   f=upcoming and 0 or type(f)=='number' and f/(FRAMES or 1/30) or animFrame(e)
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
  local st=bearNext(e) or state(e);local offset=st=='attack' or (not st and anim(e,'atk'))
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
 if not r or not sh then return false end
 if r.projected then return true end
 if r.moving then return false end
 if r.guide then return true end
 if r.hazard then return true end
 if r==buttPre or r==butt or r==buttPost then return sh=='capsule' end
 if sh=='sweptsector' then return true end
 if sh=='deercone' or sh=='sector' or sh=='cap' or sh=='rect' then return true end
 if sh~='circle' then return false end
 return r==profiles.bearger[1] or r==profiles.bearger[2]
  or r==profiles.dragonfly[1] or r==profiles.toadstool[3]
  or r==profiles.alterguardian_phase1[2] or r==profiles.daywalker[1] or r==profiles.eyeofterror[2]
end
local function guideable(q,sh)
 if (q.localCount or 0)<1 or q.uncertainRoute or q.scanOverflow then return false end
 if staticGuide(q.rule,sh) then return true end
 -- Single-target reach is only an approximate retreat direction, never green.
 return (q.localCount or 0)==1 and (sh=='reach' and q.targeted==true or sh=='capsule' and q.rule==deer[2])
end
-- Local time needed to begin and complete a dodge. Guest animation frames
-- lag the host, so budget a full estimated RTT plus render/prediction time.
-- Never treat unknown network or nominal character speed as a proven safe exit.
local function motion(p,q,dt)
 q.netAge=(q.netAge or 1)+dt
 local host=TheWorld and TheWorld.ismastersim==true
 if q.netAge>=.8 or q.netHost~=host then
  q.netAge=0;q.netHost=host;q.netKnown=host;q.netDelay=host and .035 or .22
  if not host then
   local id=p.userid or call(TheNet,'GetUserID')
   local clients=id and call(TheNet,'GetClientTable')
   if type(clients)=='table' then for _,c in pairs(clients) do
    if type(c)=='table' and c.userid==id and type(c.ping)=='number' and c.ping>=0 and c.ping<math.huge then
     q.netDelay=clamp(c.ping/1000,.025,3);q.netKnown=c.ping<=3000;break
    end
   end end
  end
 end
 local loco=p.components and p.components.locomotor
 local speed=n(call(loco,'GetRunSpeed'))
 q.speedKnown=speed~=nil and speed<=40
 if q.speedKnown then
  q.speed=clamp(speed,.1,40)
  -- A measured sustained slowdown takes precedence over nominal walk speed.
  if q.measured and (q.motionAge or 9)<.25 then q.speed=math.min(q.speed,math.max(.25,q.measured*1.10)) end
 else q.speed=math.max(.25,math.min(6,q.measured or 4)) end
 local sg=p.sg
 q.immobile=tag(p,'frozen') or tag(p,'sleeping') or tag(p,'knockback') or
  call(sg,'HasStateTag','frozen')==true or call(sg,'HasStateTag','sleeping')==true or call(sg,'HasStateTag','knockback')==true
 q.busy=call(sg,'HasStateTag','busy')==true
end
local function reaction(q,dx,dz,d)
 local dot=q.moveX and d>.01 and (q.moveX*dx+q.moveZ*dz)/d or 0
 -- Only reduce the reaction reserve when already moving the same way.
 local already=q.measured and (q.motionAge or 9)<.22 and q.measured>=q.speed*.55 and dot>.75
 local react=already and .18 or dot<-.35 and .46 or .38
 return react+.09+(q.netDelay or .22)+(q.netHost and .04 or .09)+(q.busy and .15 or 0)
end
local function routeConfidence(q,t)
 return not (t.r.estimate or t.r.tracking or t.sh=='reach' or t.sh=='capsule' or
   t.r==bear[3] and bearTracking(t.e) or t.r==bear[3] and t.sh=='sweptsector')
end
local dirx,dirz={},{}
for i=1,24 do local a=(i-1)*PI/12;dirx[i],dirz[i]=cos(a),sin(a) end
-- Geometry-only pass: each intersected hazard has its OWN deadline. The
-- relevant time is when we leave that hazard, not the end of the entire route.
-- Reject going through a second safe-at-start zone or re-entering any zone.
local function assess(q,threats,px,pz,c)
 local steps=math.max(1,math.ceil(c.d/.30));local slack=math.huge
 local known,uncertain=false,false;local delay=reaction(q,c.dx,c.dz,c.d)
 for _,t in ipairs(threats) do
  if t.r.projected then
   local ex,ez=px+c.dx-t.x,pz+c.dz-t.z
   -- Running forward along a moving attack's corridor is not a real dodge.
   if ex*t.ux+ez*t.uz>0 and abs(-ex*t.uz+ez*t.ux)<t.width+.25 then return false end
  end
  local start=inside(px,pz,t.sh,t.x,t.z,t.r0,t.ux,t.uz,t.angle,t.width)
  local left=not start;local exitDist
  for j=1,steps do
   local tx,tz=px+c.dx*j/steps,pz+c.dz*j/steps
   local within=inside(tx,tz,t.sh,t.x,t.z,t.r0,t.ux,t.uz,t.angle,t.width)
   if within and left then return false end
   if not within and not left then exitDist=c.d*j/steps;left=true end
  end
  if not left then return false end
  if start then
   if not routeConfidence(q,t) then uncertain=true end
   if type(t.remaining)=='number' and t.remaining>=0 then
    known=true
    -- Use a clearance step, not the edge where rounding and interpolation bite.
    local travel=(math.min(c.d,(exitDist or c.d)+.32))/(q.speed or 4)
    slack=math.min(slack,t.remaining-delay-travel-(q.detect or 0))
   else uncertain=true end
  end
 end
 c.slack,c.known,c.uncertain=slack,known,uncertain
 return true
end
local function guide(p,q,sh,x,z,r,ux,uz,angle,width)
 local previousX,previousZ=q.gx,q.gz
 q.gx,q.gz=nil,nil;q.routeLength=nil;q.routeSlack=nil;q.routeStatus=nil
 local px,_,pz=pos(p);if not px then return end
 if not inside(px,pz,sh,x,z,r,ux,uz,angle,width) or not guideable(q,sh) then return end
 if call(p,'GetCurrentPlatform') or q.immobile then return end
 local threats=q.routeThreats;local nr=0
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
 local budget=96
 local loco=p.components and p.components.locomotor
 local pf=TheWorld and TheWorld.Pathfinder
 local function route(c)
  local steps=math.max(1,math.ceil(c.d/.60))
  for j=1,steps do
   local tx,tz=px+c.dx*j/steps,pz+c.dz*j/steps
   for _,t in ipairs(threats) do
    if t.bx and t.body>0 then local ds=(tx-t.bx)^2+(tz-t.bz)^2;if ds<t.body*t.body and ds<t.before then return false end end
   end
   budget=budget-1;if budget<0 or not pass(tx,tz) then return false end
  end
  local clear=call(pf,'IsClear',px,0,pz,px+c.dx,0,pz+c.dz,loco and loco.pathcaps)
  if clear==false then return false end;c.pathKnown=clear==true
  return true
 end
 local function commit(c)
  q.gx,q.gz,q.routeLength=px+c.dx,pz+c.dz,c.d
  q.routeSlack=c.known and c.slack or nil
  q.routeSpeed,q.routeNet,q.routeBusy=q.speed,q.netDelay,q.busy
  q.routeStatus=c.known and c.slack<0 and 'late' or (not c.known or c.uncertain or not q.speedKnown or not q.netKnown or not c.pathKnown) and 'estimate' or 'clear'
 end
 -- Reuse geometry only on stationary frames with the same threats AND
 -- unchanged speed/latency/urgency. Re-check old route against current timers.
 local snapshot=q.routeSnapshot or {};q.routeSnapshot=snapshot
 local same=snapshot.px==px and snapshot.pz==pz and snapshot.nr==nr and
  snapshot.mx==q.moveX and snapshot.mz==q.moveZ and snapshot.speed==q.speed and snapshot.net==q.netDelay
 snapshot.px,snapshot.pz,snapshot.nr,snapshot.mx,snapshot.mz=px,pz,nr,q.moveX,q.moveZ
 snapshot.speed,snapshot.net=q.speed,q.netDelay
 for i,t in ipairs(threats) do
  local o=snapshot[i] or {};snapshot[i]=o
  if o.e~=t.e or o.rule~=t.r or o.sh~=t.sh or o.x~=t.x or o.z~=t.z or o.r~=t.r0 or o.ux~=t.ux or o.uz~=t.uz or o.angle~=t.angle or o.width~=t.width or o.bx~=t.bx or o.bz~=t.bz or o.body~=t.body then same=false end
  o.e,o.rule,o.sh,o.x,o.z,o.r,o.ux,o.uz,o.angle,o.width,o.bx,o.bz,o.body=t.e,t.r,t.sh,t.x,t.z,t.r0,t.ux,t.uz,t.angle,t.width,t.bx,t.bz,t.body
 end
 for i=nr+1,#snapshot do snapshot[i]=nil end
 local old
 if previousX then
  local dx,dz=previousX-px,previousZ-pz;local d=sqrt(dx*dx+dz*dz)
  if d>.15 and outside(previousX,previousZ) then
   old={dx=dx,dz=dz,d=d}
   if not assess(q,threats,px,pz,old) then old=nil end
  end
 end
 if same and old and (q.routeReuse or 0)<3 and (not old.known or old.slack>.14) and route(old) then
  q.routeReuse=(q.routeReuse or 0)+1;commit(old);return
 end
 q.routeReuse=0
 local candidates=q.routeCandidates;local count=0
 local trackX,_,trackZ=pos(q.active);local tracking=q.rule==bear[3] and bearTracking(q.active)
 for i=1,24 do
  local cx,cz=dirx[i],dirz[i]
  for j=1,56 do
   local d=j*.46
   if outside(px+cx*d,pz+cz*d) and outside(px+cx*(math.max(0,d-.45)),pz+cz*(math.max(0,d-.45))) then
    local c=candidates[count+1] or {}
    c.dx,c.dz,c.d,c.i=cx*d,cz*d,d,i
    if assess(q,threats,px,pz,c) then
     count=count+1;candidates[count]=c
     local bias=0;if previousX then
      local ox,oz=previousX-px,previousZ-pz;local len=sqrt(ox*ox+oz*oz)
      if len>.01 then bias=.55*(cx*ox+cz*oz)/len end
     end
     if q.moveX then bias=bias+.30*(cx*q.moveX+cz*q.moveZ) end
     if tracking and trackX then
      local from=(px-trackX)^2+(pz-trackZ)^2;local to=(px+c.dx-trackX)^2+(pz+c.dz-trackZ)^2
      if to<from then bias=bias-2.0 end
     end
     c.score=d-bias
     -- Do not let visual hysteresis or a shorter final path override a
     -- feasible early exit from the attack that actually lands first.
     break
    end
    -- Re-entry cannot be fixed by extending the same ray.
    break
   end
  end
 end
 for i=count+1,#candidates do candidates[i]=nil end
 table.sort(candidates,function(a,b)
  local al=a.known and a.slack<0;local bl=b.known and b.slack<0
  if al~=bl then return not al end
  if a.known and b.known then local x,y=math.floor(a.slack/.075),math.floor(b.slack/.075);if x~=y then return x>y end end
  return a.score==b.score and a.i<b.i or a.score<b.score
 end)
 if old and count>0 then
  local best=candidates[1]
  local close=not best.known or old.known and old.slack>=best.slack-.07 and (best.slack<0 or old.slack>=0)
  if close and old.d<=best.d*1.18+.46 and route(old) then commit(old);return end
 end
 for _,c in ipairs(candidates) do
  if route(c) then commit(c);return end
  if budget<0 then return end
 end
end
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
-- A dark rim and bright face share clipping, position, angle and length.
-- Preserve separate images/layers, but calculate each geometry once.
local function hideLine(w)
 if w and w._tkProjected then w._tkProjected=false;w:Hide() end
end
local function applyLine(q,w,px,py,dx,dy,length,a,col,alpha)
 if changed(w._tkPX,px,.05) or changed(w._tkPY,py,.05) then w._tkPX,w._tkPY=px,py;w:SetPosition(px,py,0) end
 if length and type(w.SetRotation)=='function' then
  w._tkDX,w._tkDY=dx,dy
  if changed(w._tkAngle,a,.05) then w._tkAngle=a;w:SetRotation(a) end
  local thick=col==8 and 7.3 or col==9 and 2.8 or col==10 and 13 or (col==11 or col==12 or col==14) and 7.3 or col==13 and 4 or (col==15 or col==16) and 2.7 or 3.7
  if changed(w._tkLength,length,.05) or w._tkThickness~=thick then w._tkLength,w._tkThickness=length,thick;w:SetSize(length,thick) end
 end
 if w._tkColor~=col or w._tkAlpha~=alpha then
  w._tkColor,w._tkAlpha=col,alpha
  if col==8 then w:SetTint(.08,.028,.018,alpha)
  elseif col==9 then w:SetTint(1,.79,.43,alpha)
  elseif col==10 then w:SetTint(.035,.045,.025,alpha)
  elseif col==11 then w:SetTint(.78,1,.66,alpha)
  elseif col==12 then w:SetTint(1,.87,.48,alpha)
  elseif col==13 then w:SetTint(.94,1,.84,alpha)
  elseif col==14 then w:SetTint(1,.46,.29,alpha)
  elseif col==15 then w:SetTint(1,.73,.38,alpha)
  elseif col==16 then w:SetTint(1,.32,.20,alpha)
  elseif col==2 then w:SetTint(1,.24,.14,alpha)
  else w:SetTint(1,.47,.20,alpha) end
 end
 if not w._tkProjected then w._tkProjected=true;w:Show() end
end
local function lineAlpha(q,col)
 return col==8 and .84 or col==9 and .86 or col==10 and .96 or col==11 and .99 or col==12 and .98 or (col==13 or col==14) and .98 or (col==15 or col==16) and .72 or q.zoneAlpha or .85
end
local function line(q,w,ax,ay,bx,by,col,w2,col2)
 local alpha=lineAlpha(q,col);local alpha2=w2 and lineAlpha(q,col2)
 -- Camera projection remains frame-synchronous. On an identical projected
 -- segment, skip all redundant arithmetic/native widget writes.
 local same=w._tkView==q.viewRevision and w._tkAX==ax and w._tkAY==ay and w._tkBX==bx and w._tkBY==by
 if same and w._tkProjected and w._tkColor==col and w._tkAlpha==alpha and
  (not w2 or w2._tkProjected and w2._tkColor==col2 and w2._tkAlpha==alpha2) then return end
 w._tkView,w._tkAX,w._tkAY,w._tkBX,w._tkBY=q.viewRevision,ax,ay,bx,by
 if not (finite(ax) and finite(ay) and finite(bx) and finite(by) and
  ax>=q.lx and ax<=q.hxSafe and bx>=q.lx and bx<=q.hxSafe and ay>=q.ly and ay<=q.hy and by>=q.ly and by<=q.hy) then ax,ay,bx,by=clip(q,ax,ay,bx,by) end
 if not ax then hideLine(w);hideLine(w2);return end
 local sc=q.scale
 local dx,dy=(bx-ax)/sc,(by-ay)/sc
 local px,py=((ax+bx)/2-q.sw/2)/sc,((ay+by)/2-q.sh/2)/sc
 local length,a
 local rotate=type(w.SetRotation)=='function'
 local rotate2=w2 and type(w2.SetRotation)=='function'
 if rotate and (changed(w._tkDX,dx,.05) or changed(w._tkDY,dy,.05) or w._tkColor~=col)
  or rotate2 and (changed(w2._tkDX,dx,.05) or changed(w2._tkDY,dy,.05) or w2._tkColor~=col2) then
  length=sqrt(dx*dx+dy*dy)+.7
  a=math.atan2 and math.atan2(dy,dx) or (dx==0 and (dy>=0 and PI/2 or -PI/2) or math.atan(dy/dx)+(dx<0 and PI or 0))
  a=-a*180/PI
 end
 applyLine(q,w,px,py,dx,dy,length,a,col,alpha)
 if w2 then applyLine(q,w2,px,py,dx,dy,length,a,col2,alpha2) end
end
local function projectVertex(q,i,x,z,ux,uz)
 local f,b=q.offsetF[i],q.offsetB[i]
 return call(TheSim,'GetScreenPos',x+ux*f+uz*b,.10,z+uz*f-ux*b)
end
-- Verify old endpoint against EVERY currently relevant shape on every frame.
-- Native obstacle/path checks run in the bounded planner, not on every sprite.
local function updateRoute(p,q,sh,x,z,rr,ux,uz,a,w,dt)
 local px,_,pz=pos(p)
 q.inZone=px and inside(px,pz,sh,x,z,rr,ux,uz,a,w) or false
 if not q.inZone or not guideable(q,sh) or q.immobile then
  q.gx,q.gz,q.routeLength=nil,nil,nil;q.guide=1;return
 end
 if q.gx then
  for _,t in ipairs(q.routeThreats) do
   local ts,tx,tz,tr,tu,tv,ta,tw
   if t.e==q.active and t.r==q.rule then ts,tx,tz,tr,tu,tv,ta,tw=sh,x,z,rr,ux,uz,a,w
   else ts,tx,tz,tr,tu,tv,ta,tw=geometry(t.e,t.r,p) end
   if not ts or inside(q.gx,q.gz,ts,tx,tz,tr,tu,tv,ta,tw) then q.gx,q.gz,q.routeLength=nil,nil,nil;q.guide=1;break end
  end
 end
 q.guide=q.guide+dt
 if q.guide>=(q.gx and .075 or .09) then q.guide=0;guide(p,q,sh,x,z,rr,ux,uz,a,w) end
end
local function arrow(p,q,sh)
 local px,_,pz=pos(p)
 if not q.gx or not px or not q.inZone or not guideable(q,sh) then hideArrow(q);return end
 local ax,ay=call(TheSim,'GetScreenPos',px,.14,pz)
 local bx,by=call(TheSim,'GetScreenPos',q.gx,.14,q.gz)
 ax,ay,bx,by=clip(q,ax,ay,bx,by)
 if not ax then hideArrow(q);return end
 local dx,dy=bx-ax,by-ay;local length=sqrt(dx*dx+dy*dy);local sc=q.scale
 if length<6*sc then hideArrow(q);return end
 local ux,uy=dx/length,dy/length
 -- Fixed visual glyph, not a map ruler. Same verified world direction.
 local l=math.min(math.max(length,85*sc),108*sc)
 if ux>0 then l=math.min(l,(q.hxSafe-ax)/ux) elseif ux<0 then l=math.min(l,(q.lx-ax)/ux) end
 if uy>0 then l=math.min(l,(q.hy-ay)/uy) elseif uy<0 then l=math.min(l,(q.ly-ay)/uy) end
 if l<43*sc then hideArrow(q);return end
 local head=math.min(28*sc,l*.34);local wing=head*.72
 local tipx,tipy=ax+ux*l,ay+uy*l
 local midx,midy=tipx-ux*head*.98,tipy-uy*head*.98
 local small=head*.68;local sw=wing*.70
 local sx,sy=ax+ux*math.min(14*sc,l*.20),ay+uy*math.min(14*sc,l*.20)
 -- Green only with reliable speed, latency and source timing; gold for
 -- estimates, red-orange when the modeled reaction/travel budget is exhausted.
 local col=q.routeStatus=='clear' and 11 or q.routeStatus=='late' and 14 or 12
 -- Timers may advance between planner cycles. Don't keep displaying green.
 if q.phaseStyle=='impact' then col=14
 elseif col==11 and (not q.speedKnown or not q.netKnown or q.speed<(q.routeSpeed or q.speed)*.95 or q.netDelay>(q.routeNet or 0)+.03 or q.busy and not q.routeBusy) then col=12
 elseif col==11 and q.routeSlack and q.routeSlack<=q.guide+.04 then col=14 end
 local segments=q.arrowSegments
 if not segments then segments={{},{},{},{},{}};q.arrowSegments=segments end
 local function set(i,a,b,c,d) local t=segments[i];t[1],t[2],t[3],t[4]=a,b,c,d end
 -- Broad double chevron + short guiding spine: readable without text.
 set(1,sx,sy,tipx,tipy)
 set(2,tipx,tipy,tipx-ux*head-uy*wing,tipy-uy*head+ux*wing)
 set(3,tipx,tipy,tipx-ux*head+uy*wing,tipy-uy*head-ux*wing)
 set(4,midx,midy,midx-ux*small-uy*sw,midy-uy*small+ux*sw)
 set(5,midx,midy,midx-ux*small+uy*sw,midy-uy*small-ux*sw)
 for i,t in ipairs(segments) do line(q,q.pathBack[i],t[1],t[2],t[3],t[4],10,q.path[i],i==1 and col==11 and 13 or col) end
 q.pathShown=true
end
local function drawSecondary(p,q)
 local t=q.secondary
 local function hide()if q.secondaryParts then hideParts(q.secondaryParts) end end
 if not t or not valid(t.e) or dead(t.e) then hide();return end
 local sh,x,z,rr,ux,uz,a,w=geometry(t.e,t.r,p)
 local px,_,pz=pos(p)
 if not sh or not px or not inside(px,pz,sh,x,z,rr,ux,uz,a,w) then hide();return end
 if not q.secondaryParts then
  q.secondaryParts={};q.secondaryOffsets={offsetF={},offsetB={}}
  for i=1,N/2 do q.secondaryParts[i]=image(q.root,4,4,{1,.73,.38,.72}) end
 end
 local o=q.secondaryOffsets;offsets(o,sh,rr,a,w)
 if sh=='circle' or sh=='reach' then ux,uz=1,0 end
 local color=t.style=='impact' and 16 or 15
 for i=1,N/2 do
  local ax,ay=projectVertex(o,(i-1)*2,x,z,ux,uz)
  local bx,by=projectVertex(o,(i-1)*2+1,x,z,ux,uz)
  line(q,q.secondaryParts[i],ax,ay,bx,by,color)
 end
end
local function draw(p,q,dt)
 local e,r=q.active,q.rule
 if not q.zones or not valid(e) or not r then hideZones(q);return end
 local sh,x,z,rr,ux,uz,angle,width=geometry(e,r,p)
 if not sh then hideZones(q);return end
 local sw,shh=call(TheSim,'GetScreenSize')
 if not finite(sw) or not finite(shh) then hideZones(q);return end
 local sc=math.min(sw/1280,shh/720);if sc<=0 then hideZones(q);return end
 if q.sw~=sw or q.sh~=shh then q.viewRevision=(q.viewRevision or 0)+1 end
 q.sw,q.sh,q.scale=sw,shh,sc
 -- Keep lines clear of the mobile inventory and top buttons.
 q.lx,q.hxSafe,q.ly,q.hy=24*sc,sw-24*sc,112*sc,shh-92*sc
 q.zoneShown=true
 updateRoute(p,q,sh,x,z,rr,ux,uz,angle,width,dt)
 -- Only one pulse when phase changes; steady outline otherwise.
 q.fxAge=math.min(1,q.fxAge+dt)
 local a0=(q.inZone and .92 or .79)+math.max(0,1-q.fxAge/.22)*.07
 q.zoneAlpha=math.floor(math.min(.99,a0)*20+.5)/20
 offsets(q,sh,rr,angle,width)
 local vu,vz=ux,uz;if sh=='circle' or sh=='reach' then vu,vz=1,0 end
 local firstx,firsty=projectVertex(q,0,x,z,vu,vz)
 local prevx,prevy=firstx,firsty
 local col=q.phaseStyle=='impact' and 2 or 4
 -- One projection per vertex. Dark ink under-stroke, then bright face.
 for i=1,N do
  local bx,by;if i==N then bx,by=firstx,firsty else bx,by=projectVertex(q,i,x,z,vu,vz) end
  if r.projected and i%2==0 then hideLine(q.rim[i]);hideLine(q.dots[i])
  else line(q,q.rim[i],prevx,prevy,bx,by,8,q.dots[i],col) end
  if i%4==0 and not r.projected then
   local mark=q.marks[i/4]
   if finite(prevx) and finite(prevy) and finite(bx) and finite(by) then
    local dx,dy=bx-prevx,by-prevy;local len=sqrt(dx*dx+dy*dy)
    -- Engraved short cap aligned to the outline, not another fake region.
    if len>=6*sc then
     local mx,my=(prevx+bx)/2,(prevy+by)/2;local mxu,myu=dx/len,dy/len
     local mlen=math.min(8*sc,len*.44)
     line(q,mark,mx-mxu*mlen,my-myu*mlen,mx+mxu*mlen,my+myu*mlen,9)
    elseif mark._tkProjected then mark._tkProjected=false;mark:Hide() end
   elseif mark._tkProjected then mark._tkProjected=false;mark:Hide() end
  elseif i%4==0 then hideLine(q.marks[i/4]) end
  prevx,prevy=bx,by
 end
 drawSecondary(p,q);arrow(p,q,sh)
end
local function stop(p,q)
 if q.closed then return end;q.closed=true
 if q.task then q.task:Cancel();q.task=nil end
 if q.root then if q.root.StopUpdating then q.root:StopUpdating() end;q.root:Kill() end
 if p._tkDanger==q then p._tkDanger=nil end
end
local function update(p,q,dt)
 if ThePlayer~=p or not valid(p) or p._tkDanger~=q or p.HUD~=q.hud or TheWorld~=q.world then stop(p,q);return end
 local modal=rawget(_G,"TK41_UI_MODAL");if modal and modal(p) then hideZones(q);q.detect=1;q.sampleX,q.sampleZ,q.movePX,q.movePZ,q.measured,q.moveX,q.moveZ=nil,nil,nil,nil,nil,nil,nil;q.motionAge=9;return end
 dt=math.min(.1,math.max(0,tonumber(dt) or .016));q.detect=q.detect+dt
 if tag(p,'playerghost') or tag(p,'isdead') then hideZones(q);q.active,q.rule=nil,nil;q.detect=1;q.moveX,q.moveZ,q.movePX,q.movePZ=nil,nil,nil,nil;return end
 q.moveAge=(q.moveAge or 1)+dt
 local mx,_,mz=pos(p)
 if mx and q.movePX then
  local dx,dz=mx-q.movePX,mz-q.movePZ;local len=sqrt(dx*dx+dz*dz)
  if len>.025 then q.moveX,q.moveZ=dx/len,dz/len;q.moveAge=0 elseif q.moveAge>.22 then q.moveX,q.moveZ=nil,nil end
 end
 q.movePX,q.movePZ=mx,mz
 q.motionAge=(q.motionAge or 9)+dt
 q.sampleTime=(q.sampleTime or 0)+dt
 if not q.sampleX then q.sampleX,q.sampleZ=mx,mz;q.sampleTime=0 end
 if mx and q.sampleX and q.sampleTime>=.12 then
  local dx,dz=mx-q.sampleX,mz-q.sampleZ
  local speed=sqrt(dx*dx+dz*dz)/math.max(q.sampleTime,.001)
  if speed>=.6 and speed<=35 then
   q.measured=q.measured and .45*q.measured+.55*speed or speed;q.motionAge=0
  elseif q.motionAge>.25 or speed>35 then q.measured=nil end
  q.sampleX,q.sampleZ,q.sampleTime=mx,mz,0
 end
 if #q.near>0 then motion(p,q,dt) else q.netAge=1 end
 if q.active and (not valid(q.active) or dead(q.active) or q.rule and q.rule.hazard and not hazard(q.active)) then q.detect=1 end
 if q.detect>=.032 then
  q.detect=0
  local e,r,priority,style,shape,remaining,targeted=nil,nil,-1,nil,nil,nil,false
  local secondE,secondR,secondStyle,secondScore=nil,nil,nil,-1
  local chosenRank=0
  local px,_,pz=pos(p)
  local obs,pool=q.obs,q.samples
  for k in pairs(obs) do obs[k]=nil end
  local used=0
  for _,v in ipairs(q.near) do if valid(v) and not dead(v) then
   local rr,frame,info,seen=detect(v)
   if rr then
    used=used+1;local o=pool[used];if not o then o={};pool[used]=o end
    o.rule,o.frame,o.info,o.seen,o.dedup=rr,frame,info,seen,nil;obs[v]=o
   end
  end end
  -- A real replicated lock FX is preferred to an approximate target point.
  local function plausiblePing(v,h)
   local x,_,z=pos(v);local hx,_,hz=pos(h)
   if not x or not hx then return false end
   local a=(call(v.Transform,'GetRotation') or 0)*PI/180
   local dx,dz=hx-x,hz-z;local d=dx*dx+dz*dz
   return d>=20 and d<=256 and dx*cos(a)-dz*sin(a)>0
  end
  for _,h in ipairs(q.hazards) do if obs[h] and obs[h].rule==icePing then
   local owner,owners=nil,0
   for _,v in ipairs(q.near) do if obs[v] and obs[v].rule==deer[1] and plausiblePing(v,h) then owner=v;owners=owners+1 end end
   if owners==1 then obs[owner].dedup=true end
  end end
  local count,localCount,nroute=0,0,0;local uncertain,approx,membership=false,false,false;local prev=q.prev;local threats=q.routeThreats
  for _,v in ipairs(q.near) do local o=obs[v]
   if o and not o.dedup then
    count=count+1
    local rr=o.rule
    local sh,x,z,rad,ux,uz,ang,w=geometry(v,rr,p)
    -- Unknown nearby threats don't suppress a known visible contour,
    -- but do suppress claiming an exit direction when uncertainty overlaps.
    local vx,_,vz=pos(v);local dist=px and vx and (px-vx)^2+(pz-vz)^2 or math.huge
    local own=target(v)==p
    local _,st,rem=phase(v,rr,o.frame,o.info,o.seen)
    local rank=0
    if sh and px then
     if inside(px,pz,sh,x,z,rad,ux,uz,ang,w) then rank=4
     elseif own then rank=3
     elseif (px-x)^2+(pz-z)^2<=(rad+4)^2 then rank=2
     elseif dist<=100 then rank=1 end
    elseif own or dist<=100 then rank=1 end
    if rank>0 then
     localCount=localCount+1
     if staticGuide(rr,sh) or sh=='reach' and own or sh=='capsule' and rr==deer[2] then
      if sh=='reach' or sh=='capsule' or rr.estimate or rr.tracking then approx=true end
      nroute=nroute+1;local t=threats[nroute] or {};threats[nroute]=t;t.e,t.r,t.remaining,t.style=v,rr,rem,st
     else uncertain=true end
     local urgent=rank==4 and (st=='impact' and .20 or type(rem)=='number' and .18*(1-clamp(rem,0,1.5)/1.5) or 0) or 0
     local score=rank+(rr.hazard and .3 or 0)+urgent-math.min(dist,1000)*.0001
     if sh and score>priority then
      if e and chosenRank==4 then secondE,secondR,secondStyle,secondScore=e,r,style,priority end
      e,r,priority,shape,targeted=v,rr,score,sh,own;chosenRank=rank
      style,remaining=st,rem
     elseif sh and rank==4 and score>secondScore then secondE,secondR,secondStyle,secondScore=v,rr,st,score end
    elseif rr.hazard and sh then
     nroute=nroute+1;local t=threats[nroute] or {};threats[nroute]=t;t.e,t.r,t.remaining,t.style=v,rr,rem,st
    end
    if prev[v]~=rr then membership=true end
   end
  end
  for v in pairs(prev) do if not obs[v] or obs[v].dedup then membership=true end;prev[v]=nil end
  for v,o in pairs(obs) do if not o.dedup then prev[v]=o.rule end;o.dedup=nil end
  for i=nroute+1,#threats do threats[i]=nil end
  if membership or e~=q.active or r~=q.rule or localCount~=q.localCount then q.gx,q.gz,q.routeLength=nil,nil,nil;q.guide=1;q.fxAge=0
  elseif style~=q.phaseStyle then q.fxAge=0 end
  q.activeCount,q.localCount,q.active,q.rule,q.phaseStyle,q.selectedShape=count,localCount,e,r,style,shape
  q.remaining,q.targeted,q.uncertainRoute=remaining,targeted,uncertain or localCount>1 and approx
  if secondE and chosenRank==4 then
   local second=q.secondary or {};second.e,second.r,second.style=secondE,secondR,secondStyle;q.secondary=second
  else q.secondary=nil end
 end
 draw(p,q,dt)
end
return function(key,on)
 if key~='zones' then return false end
 local p=ThePlayer;if not p or not p.HUD then return false end
 local q=p._tkDanger
 if q and (q.closed or q.hud~=p.HUD or q.world~=TheWorld) then stop(p,q);q=nil end
 if not on then if q then stop(p,q) end;return true end
 if not q then
  q=make(p);p._tkDanger=q;scan(p,q)
  q.task=p:DoPeriodicTask(.18,function()if p._tkDanger==q and ThePlayer==p and p.HUD==q.hud and TheWorld==q.world then scan(p,q) else stop(p,q) end end)
  function q.root:OnUpdate(dt) update(p,q,dt) end
  q.root:StartUpdating()
 end
 q.zones=true;q.detect=1;update(p,q,.016);return true
end
