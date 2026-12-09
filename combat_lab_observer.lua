-- DST Combat Lab: independent read-only observer, HUD output.
-- This does not install macros, change the QoL menu, or execute combat actions.
local Lab={}
local profiles={
 spider={group='mobs',period=3,recovery=.95,buffer=.9,windup={'atk'}},
 hound={group='mobs',period=2,recovery=.65,buffer=1,windup={'atk_pre','atk'}},
 firehound={group='mobs',period=2,recovery=.65,buffer=1.3,windup={'atk_pre','atk'}},
 icehound={group='mobs',period=2,recovery=.65,buffer=1.3,windup={'atk_pre','atk'}},
 deerclops={group='bosses',period=4,recovery=1.10,buffer=1.7,windup={'atk'},hitkeys={'DEERCLOPS_AOE_RANGE'}},
 bearger={group='bosses',period=3,recovery=.70,buffer=1.8,windup={'atk','atk1','atk1a','atk2','atk1_pst','atk2_pst','ground_pound'},hitkeys={'BEARGER_MELEE_RANGE'}},
 dragonfly={group='bosses',period=4,recovery=.65,buffer=2,windup={'atk','taunt_pre','taunt','taunt_pst','transform_fire'},hitkeys={'DRAGONFLY_HIT_RANGE','DRAGONFLY_FIRE_HIT_RANGE'}},
}
function Lab.decide(o)
 if not o.enabled or not o.valid then return 'STOP','invalid or lost target' end
 if o.manual then return 'PAUSE','manual control' end
 if not o.hp or o.hp<=.35 then return 'STOP','low or unknown health' end
 if not o.profile or o.profile.group~=o.mode then return 'PAUSE','unknown or wrong mode' end
 if o.blocked then return 'PAUSE','controls unavailable' end
 if o.hazard or o.threats>1 then return o.escape and 'RETREAT' or 'PAUSE','extra hazard / multiple opponents' end
 if o.danger then
  if o.distance<o.safe then return o.escape and 'RETREAT' or 'PAUSE','incoming attack' end
  return 'WAIT','outside estimated danger range'
 end
 if o.busy then return 'WAIT','own action not finished' end
 if o.recovery>o.commitment then
  if o.canattack and o.distance<=o.reach then return 'ATTACK','observed recovery' end
  if o.distance>o.reach and o.approach and o.recovery>o.commitment+o.travel then return 'APPROACH','recovery permits approach' end
 end
 if o.distance>o.safe and o.approach and o.recovery<=0 then return 'BAIT','approach to provoke attack' end
 return 'WAIT','no verified strike window'
end
function Lab.selftest()
 local count=0
 local function run(expect,overrides)
  local o={enabled=true,valid=true,manual=false,hp=.9,profile=profiles.spider,mode='mobs',blocked=false,
   hazard=false,threats=1,danger=false,distance=1.5,safe=4,escape=true,busy=false,
   recovery=1,commitment=.55,canattack=true,reach=2,approach=true,travel=.2}
  for k,v in pairs(overrides or {}) do o[k]=v end
  local a=Lab.decide(o);assert(a==expect,'case '..(count+1)..': expected '..expect..', got '..a);count=count+1
 end
 run('ATTACK');run('STOP',{hp=.35});run('STOP',{valid=false});run('PAUSE',{manual=true})
 run('PAUSE',{mode='bosses'});run('PAUSE',{profile=false});run('PAUSE',{blocked=true})
 run('RETREAT',{danger=true});run('PAUSE',{danger=true,escape=false});run('WAIT',{danger=true,distance=5})
 run('RETREAT',{threats=2});run('PAUSE',{hazard=true,escape=false});run('WAIT',{busy=true})
 run('WAIT',{recovery=.3});run('WAIT',{canattack=false});run('APPROACH',{distance=2.5,canattack=false})
 run('WAIT',{distance=2.5,canattack=false,travel=.7});run('BAIT',{distance=5,recovery=0,canattack=false})
 run('WAIT',{distance=5,recovery=0,approach=false});run('ATTACK',{profile=profiles.deerclops,mode='bosses'})
 run('RETREAT',{profile=profiles.dragonfly,mode='bosses',danger=true});run('STOP',{enabled=false})
 return count
end
local function valid(e)
 return e and e:IsValid() and e.entity and e.entity:IsVisible()
  and not e:HasAnyTag('INLIMBO','player','playerghost','companion','abigail','dead')
  and not (e.replica.health and e.replica.health:IsDead())
end
local function target(e)
 local c=e and e.replica.combat;return c and c:GetTarget() or nil
end
local function danger(e,pr)
 if e:HasTag('attack') then return true end
 if e.AnimState and e.AnimState.IsCurrentAnimation then
  for _,n in ipairs(pr.windup) do if e.AnimState:IsCurrentAnimation(n) then return true end end
 end
 return false
end
local function norm(x,z)
 local d=math.sqrt(x*x+z*z);if d<.01 then return nil end;return x/d,z/d
end
local function passable(x,z)
 local map=TheWorld.Map
 if not map or not map.IsPassableAtPoint or not map:IsPassableAtPoint(x,0,z) then return false end
 if map.IsGroundTargetBlocked and map:IsGroundTargetBlocked(Vector3(x,0,z)) then return false end
 return true
end
local function pathclear(x,z,tx,tz)
 for i=1,5 do local t=i/5;if not passable(x+(tx-x)*t,z+(tz-z)*t) then return false end end
 return true
end
local function escapeexists(p,e,threats)
 local x,y,z=p.Transform:GetWorldPosition();local bx,by,bz=e.Transform:GetWorldPosition()
 local dx,dz=norm(x-bx,z-bz);if not dx then return false end
 for _,a in ipairs({0,.55,-.55,1.1,-1.1}) do
  local ux,uz=dx*math.cos(a)-dz*math.sin(a),dx*math.sin(a)+dz*math.cos(a)
  local tx,tz=x+ux*2.5,z+uz*2.5
  local good=pathclear(x,z,tx,tz)
  if good then
   for _,th in ipairs(threats) do
    local ex,ey,ez=th.Transform:GetWorldPosition()
    if (tx-ex)^2+(tz-ez)^2<(x-ex)^2+(z-ez)^2-.2 then good=false;break end
   end
  end
  if good then return true end
 end
 return false
end
local function report(s,msg)
 if s.last~=msg then
  s.last=msg
  if s.label and s.label.inst and s.label.inst:IsValid() then s.label:SetString(msg) end
  print('[Combat Lab] '..msg)
 end
end
function Lab.stop()
 local s=Lab.session
 if s and s.task then s.task:Cancel() end
 if s and s.root and s.root.inst and s.root.inst:IsValid() then s.root:Kill() end
 Lab.session=nil
end
function Lab.start(mode)
 assert(mode=='mobs' or mode=='bosses','use mobs or bosses')
 Lab.stop()
 local p=assert(ThePlayer,'Enter world first')
 local W=require('widgets/widget');local Text=require('widgets/text')
 local root=p.HUD:AddChild(W('DSTCombatLab'))
 root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0);root:SetClickable(false)
 local heading=root:AddChild(Text(NUMBERFONT,25,'COMBAT LAB | '..string.upper(mode)))
 heading:SetPosition(0,-75,0);heading:SetColour(.94,.8,.55,1);heading:SetClickable(false)
 local label=root:AddChild(Text(NUMBERFONT,23,'No target'))
 label:SetPosition(0,-105,0);label:SetColour(1,1,1,1);label:SetClickable(false)
 local s={mode=mode,target=nil,last=nil,danger=false,recoveryuntil=0,root=root,label=label}
 Lab.session=s
 local function tick()
  if not p:IsValid() or p:HasTag('playerghost') then Lab.stop();return end
  local pc=p.components.playercontroller;local c=p.replica.combat;local h=p.replica.health
  if not pc or not c or not h then report(s,'Waiting for replica');return end
  local x,y,z=p.Transform:GetWorldPosition()
  local threats={}
  for _,e in ipairs(TheSim:FindEntities(x,0,z,12,{'_combat'},{'INLIMBO','player','companion','abigail'})) do
   if valid(e) and target(e)==p then threats[#threats+1]=e end
  end
  local e=s.target
  if not valid(e) or p:GetDistanceSqToInst(e)>144 then
   e=target(p)
   if not valid(e) then e=nil;local best
    for _,v in ipairs(threats) do
     local pr=profiles[v.prefab];local d=p:GetDistanceSqToInst(v)
     if pr and pr.group==mode and (not best or d<best) then e,best=v,d end
    end
   end
  end
  if not valid(e) then s.target=nil;s.danger=false;s.recoveryuntil=0;report(s,'No target');return end
  if s.target~=e then s.target=e;s.danger=false;s.recoveryuntil=0 end
  local pr=profiles[e.prefab]
  if not pr or pr.group~=mode then report(s,'PAUSE | unsupported: '..e.prefab);return end
  local now=GetTime();local incoming=danger(e,pr)
  if s.danger and not incoming then s.recoveryuntil=now+pr.recovery end
  if incoming then s.recoveryuntil=0 end;s.danger=incoming
  local er=e.replica.combat;local reach=c:GetAttackRangeWithWeapon()+e:GetPhysicsRadius(0)-.5
  local safe=er and er:GetAttackRangeWithWeapon() or 0
  for _,key in ipairs(pr.hitkeys or {}) do if type(TUNING[key])=='number' then safe=math.max(safe,TUNING[key]) end end
  safe=safe+p:GetPhysicsRadius(0)+pr.buffer
  local d=math.sqrt(p:GetDistanceSqToInst(e));local ex,ey,ez=e.Transform:GetWorldPosition()
  local ux,uz=norm(ex-x,ez-z)
  local approach=ux and pathclear(x,z,x+ux*math.min(1.5,d),z+uz*math.min(1.5,d)) or false
  local inv=p.replica.inventory;local item=inv and inv:GetEquippedItem(EQUIPSLOTS.HANDS)
  local blocked=not inv or inv:GetActiveItem()~=nil or inv:IsHeavyLifting() or pc.placer~=nil or pc.deployplacer~=nil
   or not pc:IsEnabled() or TheFrontEnd:GetActiveScreen()~=p.HUD or rawget(_G,'MW_BP_SCREEN')~=nil
   or (p.replica.rider and p.replica.rider:IsRiding())
  local o={enabled=true,valid=true,manual=pc.directwalking==true or pc.dragwalking==true,
   hp=h:GetPercent(),profile=pr,mode=mode,blocked=blocked,
   hazard=e:HasAnyTag('notarget','noattack','invisible'),threats=math.max(1,#threats),
   danger=incoming,distance=d,safe=safe,escape=escapeexists(p,e,threats),
   busy=pc:IsBusy() or pc:IsDoingOrWorking() or p:HasTag('attack'),
   recovery=math.max(0,s.recoveryuntil-now),commitment=.55,
   canattack=item~=nil and item:HasTag('weapon') and not item:HasAnyTag('rangedweapon','projectile') and c:CanTarget(e) and c:CanAttack(e),
   reach=math.max(0,reach),approach=approach,travel=math.max(0,d-reach)/4}
  local a,reason=Lab.decide(o)
  report(s,a..' | '..e.prefab..' | '..reason)
 end
 s.task=p:DoPeriodicTask(.1,function()
  local ok,err=pcall(tick)
  if not ok then
   report(s,'ERROR | '..tostring(err));if s.task then s.task:Cancel();s.task=nil end
  end
 end,0)
end
if rawget(_G,'ThePlayer') then
 local old=rawget(_G,'DST_COMBAT_LAB');if old and old.stop then old.stop() end
 rawset(_G,'DST_COMBAT_LAB',Lab)
else
 print('Decision tests passed: '..Lab.selftest())
end
