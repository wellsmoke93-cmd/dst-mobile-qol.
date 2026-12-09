-- Combat Lab R2: independent experimental local action driver. No menu or macro changes.
local Lab={}
local profiles={
 spider={group="mobs",recovery=.95,pad=.9,anim={"atk"}},
 hound={group="mobs",recovery=.65,pad=1,anim={"atk_pre","atk"}},
 firehound={group="mobs",recovery=.65,pad=1.3,anim={"atk_pre","atk"}},
 icehound={group="mobs",recovery=.65,pad=1.3,anim={"atk_pre","atk"}},
 deerclops={group="bosses",recovery=1.10,pad=1.7,anim={"atk"},keys={"DEERCLOPS_AOE_RANGE"}},
 bearger={group="bosses",recovery=.70,pad=1.8,anim={"atk","atk1","atk1a","atk2","atk1_pst","atk2_pst","ground_pound"},keys={"BEARGER_MELEE_RANGE"}},
 dragonfly={group="bosses",recovery=.65,pad=2,anim={"atk","taunt_pre","taunt","taunt_pst","transform_fire"},keys={"DRAGONFLY_HIT_RANGE","DRAGONFLY_FIRE_HIT_RANGE"}},
}
local function choose(o)
 if o.hp<=.35 then return "STOP" end
 if o.blocked then return "PAUSE" end
 if o.busy then return "WAIT" end
 if o.hazard or o.multiple or o.danger then
  return o.distance<o.safe and "RETREAT" or "WAIT"
 end
 if o.canattack and (o.recovery>.38 or o.initiate) then return "ATTACK" end
 if o.recovery>.38 and o.distance>o.reach and o.travel+.38<o.recovery then return "APPROACH" end
 if o.distance>o.bait+.25 then return "BAIT" end
 return "WAIT"
end
Lab.decide=choose
local function alive(e)
 return e and e:IsValid() and e.entity and e.entity:IsVisible()
  and not e:HasAnyTag("INLIMBO","player","playerghost","companion","abigail","dead")
  and not (e.replica.health and e.replica.health:IsDead())
end
local function target(e)
 local c=e and e.replica.combat
 return c and c:GetTarget() or nil
end
local function danger(e,pr)
 if e:HasTag("attack") then return true end
 if e.AnimState and e.AnimState.IsCurrentAnimation then
  for _,n in ipairs(pr.anim) do if e.AnimState:IsCurrentAnimation(n) then return true end end
 end
 return false
end
local function unit(x,z)
 local n=math.sqrt(x*x+z*z)
 if n<.01 then return nil end
 return x/n,z/n
end
local function clearpath(x,z,tx,tz)
 local map=TheWorld.Map
 for i=1,5 do
  local t=i/5
  if not map:IsPassableAtPoint(x+(tx-x)*t,0,z+(tz-z)*t) then return false end
 end
 return true
end
local function waypoint(p,e,retreat,length,threats)
 local x,y,z=p.Transform:GetWorldPosition()
 local ex,ey,ez=e.Transform:GetWorldPosition()
 local dx,dz=unit(ex-x,ez-z)
 if not dx then return nil end
 if retreat then dx,dz=-dx,-dz end
 local best,bx,bz
 for _,a in ipairs({0,.45,-.45,.9,-.9,1.35,-1.35}) do
  local ux,uz=dx*math.cos(a)-dz*math.sin(a),dx*math.sin(a)+dz*math.cos(a)
  local tx,tz=x+ux*length,z+uz*length
  if clearpath(x,z,tx,tz) then
   local gain=length*math.cos(a)
   if retreat then
    for _,v in ipairs(threats) do
     local vx,vy,vz=v.Transform:GetWorldPosition()
     if (tx-vx)^2+(tz-vz)^2<(x-vx)^2+(z-vz)^2-.15 then gain=-1;break end
    end
   end
   if gain>0 and (not best or gain>best) then best,bx,bz=gain,tx,tz end
  end
 end
 return bx,bz
end
local function show(s,msg)
 if s.label and s.label.inst and s.label.inst:IsValid() and s.last~=msg then s.label:SetString(msg);s.last=msg end
end
local function walk(p,pc,x,z)
 if pc.ismastersim then
  pc:DoAction(BufferedAction(p,nil,ACTIONS.WALKTO,nil,Vector3(x,0,z)))
 else
  SendRPCToServer(RPC.LeftClick,ACTIONS.WALKTO.code,x,z,nil,true,0,true,ACTIONS.WALKTO.mod_name,nil,false)
 end
end
local function hit(p,pc,e)
 if pc.ismastersim then
  pc:DoAction(BufferedAction(p,e,ACTIONS.ATTACK))
 else
  SendRPCToServer(RPC.ControllerAttackButton,e,true,true)
 end
end
function Lab.stop()
 local s=Lab.session
 if s and s.task then s.task:Cancel() end
 if s and s.root and s.root.inst and s.root.inst:IsValid() then s.root:Kill() end
 Lab.session=nil
end
function Lab.start(mode)
 assert(mode=="mobs" or mode=="bosses","mobs or bosses")
 Lab.stop()
 local p=assert(ThePlayer,"Enter world first")
 local W=require("widgets/widget");local Text=require("widgets/text");local IB=require("widgets/imagebutton")
 local root=p.HUD:AddChild(W("CombatLabR2"));root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_TOP);root:SetPosition(0,0,0)
 local header=root:AddChild(Text(NUMBERFONT,25,"COMBAT LAB R2 | "..string.upper(mode)))
 header:SetPosition(0,-75,0);header:SetClickable(false);header:SetColour(.94,.8,.55,1)
 local label=root:AddChild(Text(NUMBERFONT,21,"Ready"));label:SetPosition(0,-105,0);label:SetClickable(false)
 local button=root:AddChild(IB("images/hud.xml","equip_slot.tex","equip_slot.tex","equip_slot.tex"));button:SetPosition(-235,-90,0)
 local bt=button:AddChild(Text(NUMBERFONT,18,"ON"));bt:SetClickable(false);bt:SetColour(.4,1,.4,1)
 local s={mode=mode,root=root,label=label,enabled=true,next=0,recover=0,hits=0,moves=0}
 Lab.session=s
 local function reset()
  s.target=nil;s.danger=false;s.recover=0;s.next=0;s.pending=nil;s.noack=0;s.manualuntil=0
 end
 reset()
 button:SetOnClick(function()
  s.enabled=not s.enabled;reset();bt:SetString(s.enabled and "ON" or "OFF");bt:SetColour(s.enabled and .4 or 1,s.enabled and 1 or .6,.4,1)
  show(s,s.enabled and "Ready" or "OFF")
 end)
 local function tick()
  if not s.enabled then return end
  if not p:IsValid() or p:HasTag("playerghost") then Lab.stop();return end
  local pc=p.components.playercontroller;local c=p.replica.combat;local h=p.replica.health;local inv=p.replica.inventory
  if not pc or not c or not h or not inv then show(s,"Waiting for player");return end
  local hp=h:GetPercent()
  if type(hp)~="number" or hp<=.35 then s.enabled=false;bt:SetString("OFF");show(s,"STOP | HP <=35% or unavailable");return end
  local now=GetTime()
  if pc.directwalking==true or pc.dragwalking==true then s.manualuntil=now+.8;s.pending=nil;show(s,"PAUSE | manual movement");return end
  if now<s.manualuntil then return end
  if TheFrontEnd:GetActiveScreen()~=p.HUD or not pc:IsEnabled() or rawget(_G,"MW_BP_SCREEN") or pc.placer or pc.deployplacer or inv:GetActiveItem() or inv:IsHeavyLifting() or (p.replica.rider and p.replica.rider:IsRiding()) then show(s,"PAUSE | controls/menu");return end
  local farm=p._mq7
  if farm and (farm.tilling or (farm.farmmode or 0)>0) then show(s,"PAUSE | farming");return end
  local auto=p._mq178r
  if auto and ((auto.speed and auto.speed.active) or (auto.fishing and auto.fishing.active) or (auto.heal and auto.heal.active)) then show(s,"PAUSE | turn off other auto modes");return end
  local held=inv:GetEquippedItem(EQUIPSLOTS.HANDS)
  if not held or not held:HasTag("weapon") or held:HasAnyTag("rangedweapon","projectile","CHOP_tool","MINE_tool","DIG_tool","HAMMER_tool") then show(s,"Equip melee weapon");return end
  local x,y,z=p.Transform:GetWorldPosition()
  local threats={};local nearest,nd
  for _,e in ipairs(TheSim:FindEntities(x,0,z,12,{"_combat"},{"INLIMBO","player","companion","abigail"})) do
   if alive(e) then
    if target(e)==p then threats[#threats+1]=e end
    local pr=profiles[e.prefab]
    if pr and pr.group==mode and c:CanTarget(e) then
     local d=p:GetDistanceSqToInst(e)
     if d<=100 and (not nd or d<nd) then nearest,nd=e,d end
    end
   end
  end
  local e=s.target
  if not alive(e) or p:GetDistanceSqToInst(e)>144 or not c:CanTarget(e) then
   e=target(p)
   if not alive(e) or not profiles[e.prefab] or profiles[e.prefab].group~=mode or not c:CanTarget(e) then e=nearest end
  end
  if not alive(e) then reset();show(s,"No supported target within 10");return end
  local pr=profiles[e.prefab]
  if not pr or pr.group~=mode then reset();show(s,"No supported target");return end
  if s.target~=e then reset();s.target=e;s.engaged=now end
  local incoming=danger(e,pr)
  if s.danger and not incoming then s.recover=now+pr.recovery end
  if incoming then s.recover=0 end
  s.danger=incoming
  local dist=math.sqrt(p:GetDistanceSqToInst(e))
  local reach=math.max(.5,c:GetAttackRangeWithWeapon()+e:GetPhysicsRadius(0)-.5)
  local er=e.replica.combat
  local enemyreach=er and er:GetAttackRangeWithWeapon() or 2
  local safe=enemyreach
  for _,key in ipairs(pr.keys or {}) do if type(TUNING[key])=="number" then safe=math.max(safe,TUNING[key]) end end
  safe=safe+p:GetPhysicsRadius(0)+pr.pad
  local busy=pc:IsBusy() or p:HasTag("attack") or (p.sg and p.sg:HasStateTag("attack"))
  if s.pending then
   if s.pending.kind=="ATTACK" and (p:HasTag("attack") or (p.sg and p.sg:HasStateTag("attack")) or c:InCooldown()) then s.pending=nil;s.noack=0
   elseif s.pending.kind=="MOVE" and (x-s.pending.x)^2+(z-s.pending.z)^2>.08 then s.pending=nil;s.noack=0
   elseif now>=s.pending.deadline then
    s.pending=nil;s.noack=s.noack+1
    if s.noack>=3 then s.enabled=false;bt:SetString("OFF");show(s,"STOP | 3 unconfirmed actions");return end
   elseif not incoming or s.pending.kind=="ATTACK" then return end
  end
  if now<s.next then return end
  local aggro=target(e)==p or target(p)==e
  local canattack=c:CanAttack(e) and c:CanTarget(e)
  local action=choose({hp=hp,blocked=false,busy=busy,hazard=e:HasAnyTag("notarget","noattack","invisible"),multiple=#threats>1,danger=incoming,
   distance=dist,safe=safe,reach=reach,canattack=canattack,recovery=math.max(0,s.recover-now),
   initiate=not aggro and not incoming and now-s.engaged>.25,bait=math.max(.8,math.min(reach-.15,enemyreach-.15)),travel=math.max(0,dist-reach)/4})
  local suffix=" | "..e.prefab.." | "..s.hits.." hits sent / "..s.moves.." moves"
  if action=="ATTACK" then
   hit(p,pc,e);s.hits=s.hits+1;s.pending={kind="ATTACK",deadline=now+1.3};s.next=now+.30;show(s,"ATTACK SENT"..suffix)
  elseif action=="RETREAT" or action=="APPROACH" or action=="BAIT" then
   local away=action=="RETREAT"
   local len=away and math.min(3,math.max(1.3,safe-dist+.6)) or math.min(2,math.max(.65,dist-(action=="APPROACH" and reach-.15 or math.max(.8,math.min(reach-.15,enemyreach-.15)))))
   local tx,tz=waypoint(p,e,away,len,threats)
   if tx then
    walk(p,pc,tx,tz);s.moves=s.moves+1;s.pending={kind="MOVE",x=x,z=z,deadline=now+1.2};s.next=now+.30;show(s,action.." SENT"..suffix)
   else s.next=now+.5;show(s,"WAIT | no clear ground path") end
  else show(s,action..suffix) end
 end
 s.task=p:DoPeriodicTask(.1,function()
  local ok,err=pcall(tick)
  if not ok then s.enabled=false;bt:SetString("OFF");show(s,"ERROR | "..tostring(err));print("[Combat Lab R2] "..tostring(err)) end
 end,0)
end
local old=rawget(_G,"DST_COMBAT_LAB");if old and old.stop then old.stop() end
rawset(_G,"DST_COMBAT_LAB",Lab)
