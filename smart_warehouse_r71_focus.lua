-- R70 Warehouse: native container eligibility before pickup and transfer. R68 capacity-driven destination batches, multi-source loading, slim dark frame. R65 data schema and R49 network unchanged.
local roles={"wood","stone","plants","monster","craft","magic","gear","decor","other"}
local labels={wood="Дерево и топливо",stone="Камень и руда",plants="Растительные ресурсы",monster="Добыча с существ",craft="Компоненты крафта",magic="Магия и редкости",gear="Инструменты и экипировка",decor="Декор и строительство",other="Прочее",cold="Еда и семена",raw="Сырые продукты",meal="Готовая еда",seed="Семена",auto="Общий / запасной"}
local function set(s) local t={};for n in s:gmatch("%S+") do t[n]=true end;return t end
local groups={
 wood=set("log charcoal boards driftwood_log cutreeds"),
 stone=set("rocks flint goldnugget nitre marble moonrocknugget thulecite thulecite_pieces cutstone redgem bluegem purplegem orangegem yellowgem greengem opalpreciousgem"),
 plants=set("cutgrass twigs petals petals_evil reeds pinecone acorn twiggy_nut dug_grass dug_sapling dug_berrybush dug_berrybush2 dug_berrybush_juicy dug_marsh_bush livinglog"),
 monster=set("silk spidergland houndstooth stinger tentaclespots pigskin manrabbit_tail beefalowool beardhair feathers_robin feathers_robin_winter feathers_crow feathers_canary coontail slurtle_shellpieces slurtleslime mosquitosack chester_eyebone boneshard"),
 craft=set("rope papyrus waxpaper transistor gears nightmarefuel rope silkboards cookiecuttershell barnacle_shell shell_cluster rope bridge_item"),
 magic=set("nightmarefuel purebrilliance dreadstone lunarplant_husk voidcloth horrorfuel alterguardianhatshard dragon_scales deerclops_eyeball minotaurhorn shroom_skin royal_jelly shadowheart atrium_key malbatross_beak"),
 decor=set("turf_forest turf_grass turf_savanna turf_rocky turf_road turf_carpetfloor turf_woodfloor turf_checkerfloor wall_hay_item wall_wood_item wall_stone_item wall_moonrock_item fence_item fence_gate_item")
}
local reserve={log=10,cutgrass=10,twigs=10,flint=5,rocks=5,torch=1,lantern=1,lightbulb=4,healingsalve=4,bandage=4,spidergland=3,cutreeds=0}
local essential=set("chester_eyebone hutch_fishbowl beef_bell pocketwatch_recall pocketwatch_warp pocketwatch_heal pocketwatch_revive pocketwatch_portal bookstation book_birds book_tentacles book_gardening book_sleep book_brimstone book_fish book_fire book_web book_temperature book_light book_moon book_rain book_research_station book_horticulture book_horticulture_upgraded book_silviculture cookbook waxwelljournal abigail_flower lucy lighter balloonparty balloonvest balloonhat balloon_speed balloon_map portablecookpot_item portableblender_item portablespicer_item wobybig woby")
local types={treasurechest="box",dragonflychest="box",icebox="cold",saltbox="salt"}
local cooking
local ok,v=pcall(require,"cooking");if ok then cooking=v end
local function tag(e,t) return e.HasTag and e:HasTag(t) end
local function category(e)
 local n=e.prefab or ""
 if n=="seeds" or n:match("_seeds$") then return "seed" end
 if n=="spoiled_food" or n=="rottenegg" then return "craft" end
 if n=="lightbulb" then return tag(e,"icebox_valid") and "raw" or "wood" end
 if n=="fireflies" then return "wood" end
 if n=="healingsalve" or n=="bandage" then return "craft" end
 if essential[n] then return "gear" end
 for _,k in ipairs({"magic","wood","stone","plants","monster","craft","decor"}) do if groups[k][n] then return k end end
 if n:match("^turf_") or n:match("^wall_.*_item$") or n:match("^fence_") then return "decor" end
 if cooking and cooking.recipes then for _,r in pairs(cooking.recipes) do if type(r)=="table" and r[n] then return "meal" end end end
 if cooking and cooking.ingredients and cooking.ingredients[n] then return "raw" end
 if tag(e,"edible_MEAT") or tag(e,"edible_VEGGIE") or tag(e,"edible_INSECT") or tag(e,"edible_SEEDS") or tag(e,"edible_GENERIC") or tag(e,"edible_GOODIES") or tag(e,"edible_RAW") then return "raw" end
 if tag(e,"weapon") or tag(e,"tool") or tag(e,"armor") or (e.replica and e.replica.equippable) then return "gear" end
 return "other"
end
local function protected(e)
 local ii=e.replica and e.replica.inventoryitem
 if ii and ii.IsLockedInSlot and ii:IsLockedInSlot() then return true end
 return essential[e.prefab] or e.prefab=="mandrake" or tag(e,"irreplaceable") or tag(e,"heavy") or tag(e,"smallcreature") or tag(e,"bundle") or tag(e,"backpack") or tag(e,"bundle_container") or (ii and ii.CanGoInContainer and not ii:CanGoInContainer()) or (ii and ii.CanOnlyGoInPocket and ii:CanOnlyGoInPocket()) or (e.replica and e.replica.container) or false
end
-- Match the native DST icebox and saltbox itemtestfn rules before planning a move.
local function storagePolicy(e)
 local perish=tag(e,"fresh") or tag(e,"stale") or tag(e,"spoiled")
 local creature=tag(e,"smallcreature")
 local edible=false
 for _,food in pairs(rawget(_G,"FOODTYPE") or {}) do
  if type(food)=="string" and tag(e,"edible_"..food) then edible=true;break end
 end
 if not edible then
  for _,food in ipairs({"MEAT","VEGGIE","INSECT","SEEDS","GENERIC","GOODIES","RAW","BURNT","ROUGHAGE","MONSTER","WOOD","ELEMENTAL","GEARS","HORRIBLE"}) do
   if tag(e,"edible_"..food) then edible=true;break end
  end
 end
 return {cold=not not (tag(e,"icebox_valid") or tag(e,"inventoryitemtemperature") or (perish and not creature and edible)),
  salt=not not (tag(e,"saltbox_valid") or (perish and tag(e,"cookable") and not tag(e,"deployable") and not creature and not (e.replica and e.replica.health)))}
end
local function matches(role,cat,kind,policy)
 local food=cat=="raw" or cat=="meal" or cat=="seed"
 if kind=="salt" then return cat=="raw" and policy and policy.salt==true end
 if kind=="cold" then return food and policy and policy.cold==true and (role=="cold" or role==cat) end
 if food then
  -- Non-refrigerable cooking ingredients go into ordinary storage, not a fridge.
  return policy and not policy.cold and not (cat=="raw" and policy.salt) and (role=="auto" or role=="other")
 end
 return role==cat or role=="auto"
end
local function assign(records)
 local claimed={};local cold={}
 for _,r in ipairs(records) do
  if r.kind=="box" and r.role and r.role~="auto" then claimed[r.role]=true end
  if r.kind=="cold" then cold[#cold+1]=r end
 end
 local coldroles={"raw","meal","seed"};local used={}
 for _,r in ipairs(cold) do if r.role~="cold" and r.role then used[r.role]=true end end
 if #cold>=3 then
  for _,r in ipairs(cold) do if not r.locked and (r.role=="cold" or not r.role) then
   local best,score
   for _,k in ipairs(coldroles) do if not used[k] then local n=(r.counts and r.counts[k]) or 0;if not score or n>score then best,score=k,n end end end
   if best then r.role=best;used[best]=true end
  end end
 elseif #cold==2 then
  local first=cold[1];local second=cold[2]
  if first.role=="cold" and second.role=="cold" and not first.locked and not second.locked then
   local a=(first.counts and first.counts.seed) or 0;local b=(second.counts and second.counts.seed) or 0
   if a>=b then first.role="seed" else second.role="seed" end
  end
 end
 for _,r in ipairs(records) do
  if r.kind=="salt" then r.role="raw"
  elseif r.kind=="cold" then r.role=r.role or "cold"
  elseif not r.role or r.role=="auto" then
   local best,score
   for _,k in ipairs(roles) do
    local n=(r.counts and r.counts[k]) or 0
    local weight=n*100+(claimed[k] and 0 or 10000)
    if n>0 and (not score or weight>score) then best,score=k,weight end
   end
   r.role=best or "auto";if best then claimed[best]=true end
  end
 end
 local covered,spare={},false
 for _,r in ipairs(records) do if r.kind=="box" then if r.role=="auto" then spare=true else covered[r.role]=true end end end
 local missing=false;for _,k in ipairs(roles) do if not covered[k] then missing=true;break end end
 if missing and not spare then
  local best,score
  for _,r in ipairs(records) do if r.kind=="box" and not r.locked and r.scanned then
   local n=(r.counts and r.counts[r.role]) or 0
   if not best or n<score or (n==score and r.id<best.id) then best,score=r,n end
  end end
  if best then best.role="auto" end
 end
end
local function stack(e)
 local s=e and e.replica and e.replica.stackable
 return s and s:StackSize() or 1
end
local function maxstack(e)
 local s=e and e.replica and e.replica.stackable
 local n=s and s.OriginalMaxSize and s:OriginalMaxSize() or s and s.MaxSize and s:MaxSize() or 1
 if type(n)~="number" or n~=n or n==math.huge or n<1 then return math.max(1,stack(e)) end
 return n
end
local function valid(e) return e and e.IsValid and e:IsValid() end
local function acceptsItem(c,e)
 if not c or not e or not c.CanTakeItemInSlot then return false end
 if c.IsReadOnlyContainer and c:IsReadOnlyContainer() then return false end
 local ok,yes=pcall(c.CanTakeItemInSlot,c,e);return ok and yes==true
end
local function capacity(c,e,emptyonly)
 if not c or not c.GetNumSlots or not c.CanTakeItemInSlot or not c.GetItemInSlot then return 0 end
 if not acceptsItem(c,e) then return 0 end
 local accepts=not c.AcceptsStacks or c:AcceptsStacks()
 local room=0
 for slot=1,c:GetNumSlots() do
  if c:CanTakeItemInSlot(e,slot) then
   local x=c:GetItemInSlot(slot)
   if not x then room=room+(accepts and math.max(1,maxstack(e)) or 1)
   elseif accepts and not emptyonly and x.prefab==e.prefab then
    local st=x.replica and x.replica.stackable
    if st and st.CanStackWith and st:CanStackWith(e) then room=room+math.max(0,st:MaxSize()-st:StackSize()) end
   end
  end
 end
 return room
end
local function allowance(e,total,keep,custom)
 if protected(e) then return 0 end
 local cat=category(e);if cat=="gear" or (cat=="other" and keep and not (custom and custom[e.prefab]~=nil)) then return 0 end
 local n=reserve[e.prefab] or (cat=="meal" and 3 or 0)
 if not keep then n=0 end
 if custom and custom[e.prefab]~=nil then n=custom[e.prefab];if n<0 then return 0 end end
 return math.max(0,math.min(stack(e),total-n))
end
return function(on)
 if on=="test" then return {category=category,matches=matches,assign=assign,allowance=allowance,capacity=capacity,storagePolicy=storagePolicy,acceptsItem=acceptsItem,labels=labels} end
 local p=assert(ThePlayer,"Войди в мир")
 local old=p._mqstore
 if old and old.close then old.close() end
 p._mqstore=nil;p._mq4store=nil
 if not on then return end
 local W=require("widgets/widget");local B=require("widgets/imagebutton");local T=require("widgets/text");local I=require("widgets/image")
 local UI=rawget(_G,"MQ69_UI")
 local S={records={},bases={},keep=true,auto=false,active=false,loaded=false,away=false,done=0,skipped=0,serial=0}
 p._mqstore=S
 local function live() return ThePlayer==p and valid(p) and p._mqstore==S end
 local function hud() return live() and not p:HasTag("playerghost") and TheFrontEnd:GetActiveScreen()==p.HUD and not rawget(_G,"MW_BP_SCREEN") end
 local function log(m) local f=rawget(_G,"MQ193_LOG");if f then f("Склад",m) else print("Склад: "..m) end end
 local function pos() local x,y,z=p.Transform:GetWorldPosition();return x,z end
 local function inventory() return p.replica and p.replica.inventory end
 local function invrows()
  local out={};local inv=inventory()
  local function add(c)
   if not c then return end
   for slot,e in pairs(c:GetItems() or {}) do if type(slot)=="number" and valid(e) then out[#out+1]={c=c,slot=slot,e=e} end end
  end
  if inv then add(inv);add(inv:GetOverflowContainer()) end
  table.sort(out,function(a,b) if a.c==b.c then return a.slot<b.slot end;return a.c==inv end)
  return out
 end
 local function total(n)
  local count=0;for _,r in ipairs(invrows()) do if r.e.prefab==n then count=count+stack(r.e) end end;return count
 end
 local function personalSnapshot(n)
  local result={}
  for _,row in ipairs(invrows()) do if row.e.prefab==n then
   result[row.c]=result[row.c] or {}
   result[row.c][row.slot]={e=row.e,num=stack(row.e)}
  end end
  return result
 end
 local function stageRows(stage)
  local out={}
  for _,row in ipairs(invrows()) do if row.e.prefab==stage.n and not protected(row.e) then
   local prior=stage.baseline[row.c] and stage.baseline[row.c][row.slot]
   local base=prior and prior.e==row.e and prior.num or 0
   if not prior or prior.e==row.e then
    local added=stack(row.e)-base
    if added>0 then row.added=added;out[#out+1]=row end
   end
  end end
  return out
 end
 local function name(n) return STRINGS and STRINGS.NAMES and STRINGS.NAMES[n:upper()] or n end
 local function key(e)
  local x,y,z=e.Transform:GetWorldPosition()
  return e.prefab..":"..string.format("%.2f:%.2f",x,z)
 end
 local function busy(c)
  return c and ((c.IsBusy and c:IsBusy()) or (c.classified and c.classified.IsBusy and c.classified:IsBusy()))
 end
 local function usable(e)
  return valid(e) and types[e.prefab] and e.replica and e.replica.container and not e:HasTag("burnt") and not e:HasTag("burning") and not e:HasTag("INLIMBO")
 end
 local function opened(e)
  return usable(e) and e.replica.container:IsOpenedBy(p)
 end
 local function other(e)
  local c=e.components and e.components.container
  return c and c.IsOpenedByOthers and c:IsOpenedByOthers(p)
 end
 local function nearby(x,z,radius)
  local t={}
  for _,e in ipairs(TheSim:FindEntities(x,0,z,radius,nil,{"INLIMBO","burnt","burning","NOCLICK"})) do
   if usable(e) then t[#t+1]={e=e,id=key(e),kind=types[e.prefab]} end
  end
  table.sort(t,function(a,b) local da,db=p:GetDistanceSqToInst(a.e),p:GetDistanceSqToInst(b.e);if da==db then return a.id<b.id end;return da<db end)
  return t
 end
 local function findRecords()
  local out={};if not S.ax then return out end
  local found={}
  for _,r in ipairs(nearby(S.ax,S.az,12)) do found[r.id]=r.e end
  for _,r in ipairs(S.records) do r.e=found[r.id];if usable(r.e) then out[#out+1]=r end end
  return out
 end
 local function syncBase()
  local b=S.base
  if b then b.keep=S.keep;b.auto=S.auto;b.away=S.away;b.lastResult=S.lastResult end
 end
 local function selectBase(b)
  if S.active or S.base==b then return end
  syncBase();S.base=b;S.records=b and b.records or {}
  S.ax=b and b.ax;S.az=b and b.az;S.keep=not b or b.keep;S.auto=b and b.auto or false
  S.away=b and b.away or false;S.lastResult=b and b.lastResult;S.last=nil;S.autoWait=nil;S.contextNear=false;S.clearLabels=true
 end
 local function chooseBase(x,z,radius)
  local wanted={}
  for _,b in ipairs(S.bases) do
   if (x-b.ax)^2+(z-b.az)^2<=21^2 then
    for _,r in ipairs(b.records) do
     local a,c=r.id:match("^[^:]+:([%-%.%d]+):([%-%.%d]+)$");a,c=tonumber(a),tonumber(c)
     if a and c and (x-a)^2+(z-c)^2<=radius^2 then wanted[r.id]=b end
    end
   end
  end
  if not next(wanted) then return nil end
  for _,r in ipairs(nearby(x,z,radius)) do if wanted[r.id] then return wanted[r.id] end end
 end
 local function ownerOf(id)
  for _,b in ipairs(S.bases) do for _,r in ipairs(b.records) do if r.id==id then return b end end end
 end
 local function contextNear(x,z,radius)
  if not S.loaded then return false end
  if S.base then return chooseBase(x,z,radius)==S.base end
  if #S.bases==0 then return #nearby(x,z,radius)>0 end
  local inv=inventory()
  for k,v in pairs(inv and inv:GetOpenContainers() or {}) do
   local e=type(k)=="number" and v or k
   if usable(e) and opened(e) and not ownerOf(key(e)) and p:GetDistanceSqToInst(e)<=radius^2 then return true end
  end
  return false
 end
 local legacykey,storekey
 if TheNet.GetSessionIdentifier then
  local yes,id=pcall(TheNet.GetSessionIdentifier,TheNet)
  if yes and type(id)=="string" and #id>0 then
   legacykey="mq200_store_"..id:gsub("[^%w_]","_")..(TheWorld:HasTag("cave") and "_cave" or "_surface")
   storekey=legacykey.."_r65_profiles"
  end
 end
 local saving,saveAgain=false,false
 local function save()
  syncBase()
  if saving then saveAgain=true;return end
  if not storekey or not S.loaded or S.persistBlocked then return end
  local out={"R65|"..tostring(S.serial)}
  for _,b in ipairs(S.bases) do
   out[#out+1]=string.format("B|%d|%.3f|%.3f|%s|%s|%s|%s",b.id,b.ax,b.az,b.keep and "1" or "0",b.auto and "1" or "0",b.ready and "1" or "0",b.name)
   for _,r in ipairs(b.records) do out[#out+1]="C|"..r.id.."|"..r.kind.."|"..(r.role or "auto").."|"..(r.locked and "1" or "0")
    if r.cache then
     if r.cacheSlots then out[#out+1]="K|"..r.cacheSlots.."|"..(r.cacheUsed or 0) end
     for _,v in ipairs(r.cache) do out[#out+1]=string.format("I|%s|%d",v.n,v.nstack) end
    end
   end
   for n,count in pairs(b.reserve or {}) do out[#out+1]="P|"..n.."|"..tostring(count) end
  end
   saving=true
  local function finished(ok)
   saving=false;if not live() then return end
   if ok==false then
    S.saveError=true;S.saveRetryAt=GetTime()+10;saveAgain=false;log("Не удалось сохранить схему • повтор через 10 сек")
   else
    S.saveError=nil;S.saveRetryAt=nil
    if saveAgain then saveAgain=false;save() end
   end
  end
  local called,err=pcall(TheSim.SetPersistentString,TheSim,storekey,table.concat(out,"\n"),false,finished)
  if not called then log(tostring(err));finished(false) end
 end
 local function addRecord(b,id,kind,role,locked,seen)
  if b and id and id:match("^[%w_]+:[%-%.%d]+:[%-%.%d]+$") and (kind=="box" or kind=="cold" or kind=="salt") and labels[role] and not seen[id] and #b.records<24 then
   local r={id=id,kind=kind,role=role,locked=locked=="1"}
   seen[id]=true;b.records[#b.records+1]=r;return r
  end
 end
 local function loadLegacy(ok,data)
  if not live() then return end
  if ok and type(data)=="string" then
   local x,z,keep,auto=data:match("^([%-%d%.]+)|([%-%d%.]+)|([01])|([01])")
   if tonumber(x) and tonumber(z) then
    local b={id=1,name="Основная база",ax=tonumber(x),az=tonumber(z),keep=keep=="1",auto=auto=="1",ready=true,records={},reserve={}}
    local seen={}
    for row in data:gmatch("[^\n]+") do
     local id,kind,role,locked=row:match("^([^|]+)|([%w]+)|([%w]+)|([01])$")
     if not id then id,kind,role=row:match("^([^|]+)|([%w]+)|([%w]+)$") end
     addRecord(b,id,kind,role,locked,seen)
    end
    if #b.records>0 then S.bases[1]=b;S.serial=1 end
   end
  end
  S.loaded=true;save()
 end
 if storekey then
  TheSim:GetPersistentString(storekey,function(ok,data)
   if not live() then return end
   if not ok or type(data)~="string" or data=="" then TheSim:GetPersistentString(legacykey,loadLegacy);return end
   if not data:match("^R65|%d+") then S.loaded=true;S.persistBlocked=true;S.saveError=true;log("Неизвестный формат склада • сохранение не перезаписано");return end
   S.serial=tonumber(data:match("^R65|(%d+)")) or 0
   local b,r;local seen,ids={},{}
   for row in data:gmatch("[^\n]+") do
    local id,x,z,keep,auto,ready,n=row:match("^B|(%d+)|([%-%d%.]+)|([%-%d%.]+)|([01])|([01])|([01])|([^|]+)$")
    if id then
     id=tonumber(id);r=nil;b=nil
     if #S.bases<12 and tonumber(x) and tonumber(z) and not ids[id] then
      b={id=id,name=n,ax=tonumber(x),az=tonumber(z),keep=keep=="1",auto=auto=="1",ready=ready=="1",records={},reserve={}}
      ids[id]=true;S.bases[#S.bases+1]=b;S.serial=math.max(S.serial,id)
     end
    elseif b then
     local cid,kind,role,locked=row:match("^C|([^|]+)|([%w]+)|([%w]+)|([01])$")
     if cid then r=addRecord(b,cid,kind,role,locked,seen)
     else
      local slots,used=row:match("^K|(%d+)|(%d+)$");if slots and r then r.cacheSlots=tonumber(slots);r.cacheUsed=tonumber(used);r.cache=r.cache or {} end
      local item,num=row:match("^I|([%w_]+)|(%d+)$")
      if item and r then r.cache=r.cache or {};if #r.cache<80 then r.cache[#r.cache+1]={n=item,nstack=tonumber(num)} end
      else
       local prefab,count=row:match("^P|([%w_]+)|(%-?%d+)$")
       if prefab then b.reserve[prefab]=math.max(-1,math.min(999,tonumber(count))) end
      end
     end
    end
   end
   S.loaded=true
  end)
 else S.loaded=true end
 local function rect(parent,x,y,a,b,r,g,bl,alpha)
  if UI then return UI.rect(parent,x,y,a,b,r,g,bl,alpha) end
  local im=parent:AddChild(I("images/global.xml","square.tex"))
  im:ScaleToSize(a,b);im:SetPosition(x,y,0);im:SetTint(r,g,bl,alpha or 1);im:SetClickable(false);return im
 end
 local function nativeFrame(parent,a,b,compact)
  if UI then return UI.frame(parent,a,b,compact) end
  -- Mobile NineSlice side pieces are oversized. Build a controlled slim border
  -- from native square textures; retain native Carny buttons and item artwork.
  rect(parent,2,-3,a+8,b+8,.025,.018,.012,1)
  rect(parent,0,0,a+2,b+2,.16,.105,.055,1)
  rect(parent,0,0,a-2,b-2,.46,.32,.17,1)
  rect(parent,0,0,a-8,b-8,.055,.041,.028,1)
  local fill=rect(parent,0,0,a-12,b-12,.105,.077,.052,1)
  rect(parent,0,b/2-5,a-12,2,.64,.48,.28,1)
  rect(parent,0,-b/2+5,a-12,2,.33,.23,.12,1)
  if not compact then rect(parent,0,b/2-36,a-24,48,.15,.105,.068,1) end
  return fill
 end
 local function buttonTone(v,kind)
  if UI then UI.tone(v,kind);return end
  local colors={
   primary={{.50,.40,.25,1},{.53,.43,.27,1}},
   normal={{.38,.31,.22,1},{.48,.39,.27,1}},
   stop={{.57,.29,.22,1},{.66,.35,.26,1}},
   muted={{.30,.26,.20,1},{.46,.38,.27,1}}
  }
  local c=colors[kind] or colors.normal
  if v.SetImageNormalColour then
   v:SetImageNormalColour(unpack(c[1]));if v.SetImageFocusColour then v:SetImageFocusColour(unpack(c[2])) end
   if v.SetImageDisabledColour then v:SetImageDisabledColour(.30,.27,.22,1) end
  end
  if v.image then v.image:SetTint(unpack(c[1])) end
 end
 local function nativeButton(parent,a,b,kind)
  if UI then return UI.button(parent,a,b,kind) end
  local prefix=a/b>4 and "button_carny_xlong" or a/b<1.1 and "button_carny_square" or "button_carny_long"
  local ok,v=pcall(function() return B("images/global_redux.xml",prefix.."_normal.tex",prefix.."_hover.tex",prefix.."_disabled.tex",prefix.."_down.tex") end)
  if not ok or not v then v=B("images/ui.xml","button_small.tex","button_small_over.tex","button_small_disabled.tex") end
  parent:AddChild(v);v.scale_on_focus=false;v.move_on_click=false
  if v.ForceImageSize then v:ForceImageSize(a,b) else v.image:ScaleToSize(a,b);v.size_x=a;v.size_y=b end
  if v.SetFocusScale then v:SetFocusScale(1,1,1) end
  buttonTone(v,kind);return v
 end
 local function icon(parent,prefab,x,y,size)
  local bind=rawget(_G,"MQ4_ICON_BIND")
  if bind and prefab then pcall(bind,parent,prefab,x,y,size) end
 end
 local root=p.HUD:AddChild(W("WarehouseAnchor"));S.root=root
 root:SetHAnchor(ANCHOR_LEFT);root:SetVAnchor(ANCHOR_BOTTOM);root:SetPosition(0,0,0)
 local w=root:AddChild(W("Warehouse"));w:SetPosition(435,250,0);w.MW_bs=.84;w:SetScale(.84,.84,.84);w.MW_min_alpha=.88;p._mq4store=w
 nativeFrame(w,252,104,true)
 icon(w,"treasurechest",-101,30,34)
 local function txt(parent,x,y,n,s,width,font)
  if UI then return UI.text(parent,x,y,n,s,width,font) end
  local t=parent:AddChild(T(font or CHATFONT or UIFONT,n,s));t:SetPosition(x,y,0);t:SetColour(1,.96,.91,1);t:SetClickable(false)
  if width then
   local raw=t.SetString;local last
   function t:SetString(v)
    v=tostring(v or "");if v==last then return end;last=v
    if self.ResetRegionSize then self:ResetRegionSize() end;self:SetSize(n);raw(self,v)
    local a=self:GetRegionSize();local size=n
    while type(a)=="number" and a>width and size>20 do size=size-1;self:SetSize(size);a=self:GetRegionSize() end
    self:SetRegionSize(width,n+9);self:SetHAlign(ANCHOR_MIDDLE)
   end;t:SetString(s)
  end
  return t
 end
 local marks={};local markroot;local untilMarks=0;local markedId
 local shortlabels={wood="Дерево",stone="Камень / руда",plants="Растения",monster="Добыча",craft="Крафт",magic="Магия",gear="Экипировка",decor="Строительство",other="Прочее",cold="Еда / семена",raw="Сырые продукты",meal="Готовая еда",seed="Семена",auto="Свободно"}
 local function clearMarks()
  for id,m in pairs(marks) do if m and m.inst and m.inst:IsValid() then m:Kill() end;marks[id]=nil end
 end
 local function showMarks(id)
  if S.clearLabels then S.clearLabels=false;clearMarks() end
  if not p.HUD.controls then log("Метки недоступны");return end
  markedId=id;untilMarks=GetTime()+12
 end
 local function updateMarks(now)
  local profile=rawget(_G,"MQ47_HUD_STATUS");local _,fight;if profile then _,fight=profile() end
  local focus=rawget(_G,"MQ71_NATIVE_MENU")
  if now>=untilMarks or not hud() or S.active or fight or (focus and focus(p)) then if next(marks) then clearMarks() end;return end
  local controls=p.HUD.controls
  if not controls or not controls.GetWorldPosition or not controls.GetScale or not TheSim.GetScreenPos or not TheSim.GetScreenSize then return end
  local origin=controls:GetWorldPosition();local scale=controls:GetScale();local sw,sh=TheSim:GetScreenSize()
  if not origin or not scale or not scale.x or not scale.y or scale.x==0 or scale.y==0 then return end
  if not markroot then markroot=controls:AddChild(W("WarehouseLabels"));markroot:SetPosition(0,0,0);markroot:SetClickable(false) end
  local shown,placed={},{}
  for _,r in ipairs(findRecords()) do
   if (not markedId or markedId==r.id) and p:GetDistanceSqToInst(r.e)<=144 then
    local x,y,z=r.e.Transform:GetWorldPosition();local sx,sy=TheSim:GetScreenPos(x,y+2,z)
    local clear=true
    if type(sx)=="number" and type(sy)=="number" then for _,q in ipairs(placed) do if math.abs(sx-q.x)<128 and math.abs(sy-q.y)<28 then clear=false;break end end end
    if clear and type(sx)=="number" and type(sy)=="number" and sx>60 and sy>30 and sx<sw-60 and sy<sh-35 then
     placed[#placed+1]={x=sx,y=sy};local m=marks[r.id]
     if not m then
      m=markroot:AddChild(W("StorageLabel"));m:SetClickable(false)
      local bg=m:AddChild(I("images/global.xml","square.tex"));bg:ScaleToSize(170,32);bg:SetTint(.10,.075,.05,.97);bg:SetClickable(false)
      m.label=txt(m,0,0,23,"",162);marks[r.id]=m
     end
     m.label:SetString(shortlabels[r.role] or r.role);m:SetPosition((sx-origin.x)/scale.x,(sy-origin.y)/scale.y,0);m:Show();shown[r.id]=true
    end
   end
  end
  for id,m in pairs(marks) do if not shown[id] then m:Hide() end end
 end
 local status=txt(w,0,-35,21,"",232)
 status:SetColour(.94,.87,.72,1);status:Hide()
 local title=txt(w,14,30,27,"Склад",196);title:SetColour(1,.94,.78,1)
 local track=rect(w,0,-48,226,4,.25,.19,.12,1);track:Hide()
 local bar=rect(w,-112,-48,1,4,.72,.57,.30,1);bar:Hide()
 local function progress(f)
  if not f then track:Hide();bar:Hide();return end
  f=math.max(0,math.min(1,f));track:Show()
  local n=226*f
  if n>0 then bar:ScaleToSize(n,4);bar:SetPosition(-113+n/2,-48,0);bar:Show() else bar:Hide() end
 end
 local function notice(m) status:SetString(m);S.last=m;S.statusUntil=GetTime()+5;status:Show() end
 local stop,start,menu,setup,requestStop
 local function button(x,y,width,label,fn,kind)
  local b=nativeButton(w,width,40,kind);b:SetPosition(x,y,0)
  local t=txt(b,0,0,25,label,width-10);t:SetColour(1,.97,.86,1)
  b:SetOnClick(function() if hud() then local ok,e=pcall(fn);if not ok then log(tostring(e));if stop then stop("Ошибка • журнал") end end end end)
  return t,b
 end
 local run,runButton=button(-41,-5,154,"Создать",function() if S.active then requestStop() elseif #S.records==0 then setup() else start("deposit") end end,"primary")
 local menuText,menuButton=button(80,-5,82,"Меню",function() if not S.active then menu() end end,"normal")
 local function workLook(active)
  buttonTone(runButton,active and "stop" or "primary")
  if active then runButton:SetPosition(0,-5,0);menuButton:Hide()
  else runButton:SetPosition(-41,-5,0);menuButton:Show();progress(nil) end
 end
 local restore=rawget(_G,"MQ4_HUD_RESTORE");if restore then pcall(restore,p,"_mq4store",w) end
 local function popup(heading,body,options)
  if not hud() or S.active then return end
  if UI then S.modal=UI.dialog(heading,body,options,function() return hud() and not S.active end,function(e) log(tostring(e));notice("Ошибка меню • журнал") end,function(m) if S.modal==m then S.modal=nil end end);return end
  local Screen=require("widgets/screen");local modal=Screen("QoLWarehouseConfirm")
  local page=modal:AddChild(W("WarehouseConfirm"));page:SetHAnchor(ANCHOR_MIDDLE);page:SetVAnchor(ANCHOR_MIDDLE);page:SetScaleMode(SCALEMODE_PROPORTIONAL)
  local sw,sh=TheSim:GetScreenSize();local sc=page.GetWorldScale and page:GetWorldScale()
  if type(sw)=="number" and type(sh)=="number" and sc and sc.x>0 and sc.y>0 then local scale=math.min(1,sw*.82/(572*sc.x),sh*.78/(300*sc.y));page:SetScale(scale,scale,scale) end
  nativeFrame(page,550,278)
  icon(page,"treasurechest",-234,97,42)
  local h=txt(page,8,98,32,heading,416,CHATFONT);h:SetColour(1,.92,.75,1)
  local t=page:AddChild(T(CHATFONT or UIFONT,25,body));t:SetPosition(0,5,0);t:SetColour(.98,.92,.80,1);t:SetClickable(false);t:SetRegionSize(494,122);t:SetHAlign(ANCHOR_MIDDLE)
  if t.EnableWordWrap then t:EnableWordWrap(true) end
  local closing=false
  local function call(fn)
   if closing then return end;closing=true
   if TheFrontEnd:GetActiveScreen()==modal then TheFrontEnd:PopScreen(modal) end
   if S.modal==modal then S.modal=nil end
   if fn and hud() then local ok,e=pcall(fn);if not ok then log(tostring(e));notice("Ошибка меню • журнал") end end
  end
  local rows={};for _,r in ipairs(options or {}) do rows[#rows+1]=r end;rows[#rows+1]={"Отмена",nil}
  local bw=math.min(222,math.floor((500-10*(#rows-1))/#rows))
  for j,r in ipairs(rows) do
   local fn=r[2];local x=(j-(#rows+1)/2)*(bw+10)
   local b=nativeButton(page,bw,52,fn and ((r[1]=="Удалить" or r[1]=="Исключить") and "stop" or "primary") or "muted")
   b:SetPosition(x,-99,0);txt(b,0,0,27,r[1],bw-12);b:SetOnClick(function() call(fn) end)
  end
  local old=modal.OnControl
  modal.OnControl=function(screen,c,down) if c==CONTROL_CANCEL and not down then call(nil);return true end;if old then return old(screen,c,down) end end
  S.modal=modal;TheFrontEnd:PushScreen(modal)
 end
 local function conflict()
  local gate=rawget(_G,"MQ44_ALLOW");if gate then return not gate(p,"store",false) end
  local k=p._mqkitchen;local f=p._mq7;local a=p._mq178r
  local h=a and a.heal
  local hp=p.replica and p.replica.health
  local urgent=h and h.active and hp and hp.GetPercent and hp:GetPercent()<=.35
  return urgent or (h and h.active and (h.healing or h.wait)) or p._mqpause or (k and (k.active or k.options or k.guideOpen)) or (f and (f.tilling or f.farmoptions or ((f.farmmode or 0)>0 and not f.smartidle))) or (a and a.fishing and a.fishing.active)
 end
 local function danger()
  local c=p.replica and p.replica.combat
  if c and c.GetTarget and c:GetTarget() then return true end
  local x,z=pos()
  for _,e in ipairs(TheSim:FindEntities(x,0,z,9,{"_combat"},{"INLIMBO","player","isdead"})) do
   local co=e.replica and e.replica.combat
   if co and co.GetTarget and co:GetTarget()==p then return true end
  end
  return false
 end
 local function idle(pc)
  local gate=rawget(_G,"MQ44_ALLOW");if gate and not gate(p,"store",true) then return false end
  local i=inventory()
  return pc and pc:IsEnabled() and not pc:IsBusy() and not pc:IsDoingOrWorking() and not pc.directwalking and not pc.dragwalking and not pc.placer and not pc.deployplacer and not p:GetBufferedAction() and not p:HasTag("moving") and i and not i:GetActiveItem() and not i:IsHeavyLifting() and not busy(i) and not (p.replica.rider and p.replica.rider:IsRiding())
 end
 local function scene(pc,e)
  if not pc.GetSceneItemControllerAction then return false end
  local a,b=pc:GetSceneItemControllerAction(e);local right=false
  if not a or a.action~=ACTIONS.RUMMAGE or a.target~=e then a=b;right=true end
  if not a or a.action~=ACTIONS.RUMMAGE or a.target~=e then return false end
  if pc.ismastersim then pc:DoAction(a)
  elseif right and RPC.ControllerAltActionButton then SendRPCToServer(RPC.ControllerAltActionButton,ACTIONS.RUMMAGE.code,e,true,true,ACTIONS.RUMMAGE.mod_name)
  elseif not right and RPC.ControllerActionButton then SendRPCToServer(RPC.ControllerActionButton,ACTIONS.RUMMAGE.code,e,true,true,ACTIONS.RUMMAGE.mod_name)
  else return false end;return true
 end
 stop=function(m)
  local carried=false
  for _,v in ipairs(S.batch and S.batch.stages or {}) do if v.left>0 then carried=true end end
  if S.pending and S.pending.kind=="take" then carried=true end
  local rows=invrows();local totals,eligible={},{}
  for _,row in ipairs(rows) do local n=row.e.prefab;totals[n]=(totals[n] or 0)+stack(row.e) end
  for _,row in ipairs(rows) do local n=row.e.prefab;local c=allowance(row.e,totals[n],S.keep,S.base and S.base.reserve);eligible[n]=(eligible[n] or 0)+c;totals[n]=math.max(0,totals[n]-c) end
  local left=0;for _,n in pairs(eligible) do left=left+n end
  S.lastResult={done=S.done or 0,moves=S.moves or 0,skipped=S.skipped or 0,left=left,text=m};if S.base then S.base.lastResult=S.lastResult end
  if left>0 and m and (m:find("Разгружено:",1,true) or m:find("Разобрано:",1,true)) then m=m.." • в сумке "..left end
  S.active=false;S.pending=nil;S.phase=nil;S.stage=nil;S.batch=nil;S.work=nil;S.index=nil;S.route=nil;S.opened=nil;S.autoWait=nil;S.stopRequested=nil
  if carried then m=(m or "Остановлено").." • остаток в сумке" end
  run:SetString(#S.records==0 and "Создать" or "Разгрузить");workLook(false);notice(m or "Остановлено");log(m or "Остановлено");if S.cacheDirty then S.cacheDirty=false;save() end
 end
 requestStop=function()
  if not S.active then return end
  if S.pending and S.pending.kind~="open" then S.stopRequested=true;run:SetString("Стоп…");notice("Завершаю перенос")
  else stop("Остановлено") end
 end
 S.close=function()
  if S.task then S.task:Cancel();S.task=nil end
  S.active=false;S.pending=nil;clearMarks()
  if S.modal and TheFrontEnd:GetActiveScreen()==S.modal then TheFrontEnd:PopScreen(S.modal) end;S.modal=nil
  if markroot and markroot.inst and markroot.inst:IsValid() then markroot:Kill() end
  if root and root.inst and root.inst:IsValid() then root:Kill() end
 end
 local function snapshot(r)
  local c=r.e.replica.container;local items={};local count={};local slots=0
  for slot,e in pairs(c:GetItems() or {}) do if type(slot)=="number" and valid(e) then
   local cat=category(e);count[cat]=(count[cat] or 0)+1;slots=slots+1
   items[#items+1]={n=e.prefab,cat=cat,nstack=stack(e),max=maxstack(e),slot=slot,policy=storagePolicy(e),protected=protected(e) and true or false}
  end end
  table.sort(items,function(a,b) return a.slot<b.slot end)
   r.items=items;r.counts=count;r.free=math.max(0,c:GetNumSlots()-slots);r.scanned=true
  local cache,sig={},{}
  for _,v in ipairs(items) do cache[#cache+1]={n=v.n,nstack=v.nstack};sig[#sig+1]=v.n..":"..v.nstack end
  local fingerprint=table.concat(sig,";")
  if r.cacheSignature~=fingerprint or r.cacheSlots~=c:GetNumSlots() then S.cacheDirty=true end
  r.cache=cache;r.cacheSignature=fingerprint;r.cacheSlots=c:GetNumSlots();r.cacheUsed=slots
 end
 local function estimate(r,n,maximum)
  local merge=0
  for _,v in ipairs(r.items or {}) do if v.n==n then merge=merge+math.max(0,v.max-v.nstack) end end
  local free=r.scanned and (r.free or 0) or 1
  return merge+free*math.max(1,maximum or 1),merge,free
 end
 local function pathKey(source,target,n) return source.id..">"..target.id..":"..n end
 local function route(cat,n,source,mergeOnly,exactOnly,maximum,policy,item)
  local best,score
  for _,r in ipairs(S.work or {}) do
   if r~=source and usable(r.e) and not S.badOpen[r.id] and not S.bad[r.id..":"..n] and (not source or not S.blocked[pathKey(source,r,n)]) and matches(r.role,cat,r.kind,policy) and (not item or acceptsItem(r.e.replica.container,item)) and (r.scanned or S.phase=="deposit") and (not exactOnly or r.role==cat) then
    local room,merge=estimate(r,n,maximum)
    local same=false;for _,v in ipairs(r.items or {}) do if v.n==n then same=true;break end end
    local v=(r.role==cat and 180 or r.role=="auto" and 0 or 85)+(same and 35 or 0)+(merge>0 and 30 or 0)
    if not source then v=v+(opened(r.e) and 24 or 0)-math.sqrt(p:GetDistanceSqToInst(r.e)) end
    if (not r.scanned or room>0) and (not mergeOnly or (source and r.role==source.role and r.id<source.id and merge>0)) and (not best or v>score or (v==score and r.id<best.id)) then best,score=r,v end
   end
  end
  return best
 end
 local function requestOpen(r,now)
  if not usable(r.e) or other(r.e) then return false end
  local c=r.e.replica.container
  if opened(r.e) and not busy(c) and not (c.IsReadOnlyContainer and c:IsReadOnlyContainer()) then return true end
  if opened(r.e) then if c.IsReadOnlyContainer and c:IsReadOnlyContainer() then return false end;return nil end
  if not c:CanBeOpened() then return false end
  local pc=p.components.playercontroller
  if not idle(pc) then return nil end
  if not scene(pc,r.e) then return false end
  S.lastWork=now;S.pending={kind="open",r=r,deadline=now+math.max(12,math.min(26,8+math.sqrt(p:GetDistanceSqToInst(r.e))))}
  return nil
 end
 local function countIn(c,n)
  local sum=0;for _,v in pairs(c:GetItems() or {}) do if valid(v) and v.prefab==n then sum=sum+stack(v) end end;return sum
 end
 local function moved(src,slot,e,dest,count,kind,r,now,source,stage)
  local target=dest==p and inventory() or valid(dest) and dest.replica and dest.replica.container
  if not target or busy(src) or busy(target) or src:GetItemInSlot(slot)~=e or not valid(e) or protected(e) or count<1 or (src.IsReadOnlyContainer and src:IsReadOnlyContainer()) or (target.IsReadOnlyContainer and target:IsReadOnlyContainer()) then return false end
  if dest~=p and (not r or not matches(r.role,category(e),r.kind,storagePolicy(e)) or not acceptsItem(target,e) or capacity(target,e)<count) then return false end
  local maximum=maxstack(e)
  count=math.floor(math.min(count,stack(e),math.max(1,maximum)))
  local all=count==stack(e) and src.MoveItemFromAllOfSlot
  if not all and not src.MoveItemFromCountOfSlot then return false end
  local n=e.prefab;local before=total(n)
  S.pending={kind=kind,r=r,source=source,stage=stage,n=n,count=count,before=before,dc=dest==p and before or countIn(target,n),sc=countIn(src,n),deadline=now+6,at=now+.40,src=src,slot=slot,dest=dest}
  S.lastWork=now
  local sent,err
  if all then sent,err=pcall(src.MoveItemFromAllOfSlot,src,slot,dest) else sent,err=pcall(src.MoveItemFromCountOfSlot,src,slot,dest,count) end
  if not sent then log("Ошибка переноса: "..tostring(err));stop("Ошибка переноса • проверь вещи");return true end
  return true
 end
 local function pending(now)
  local q=S.pending;if not q then return false end
  if q.kind=="open" then
   if not usable(q.r.e) or other(q.r.e) or (opened(q.r.e) and q.r.e.replica.container.IsReadOnlyContainer and q.r.e.replica.container:IsReadOnlyContainer()) then
    S.badOpen[q.r.id]=true;S.pending=nil;S.route=nil;S.skipped=S.skipped+1;return true
   end
   if opened(q.r.e) and not busy(q.r.e.replica.container) then S.pending=nil;S.opened=q.r.e;S.lastWork=now;return true end
   if now>=q.deadline then S.badOpen[q.r.id]=true;S.pending=nil;S.route=nil;S.skipped=S.skipped+1 end
   return true
  end
  if now<q.at then return true end
  local c=q.dest==p and inventory() or usable(q.dest) and q.dest.replica.container
  if not c or (q.dest~=p and not opened(q.dest)) or (q.source and not opened(q.source.e)) or (q.kind=="take" and not opened(q.r.e)) then
   if now>=q.deadline then stop("Перенос прерван • проверь вещи") end
   return true
  end
  if not busy(q.src) and not busy(c) then
   local after=total(q.n);local sourceDiff=q.sc-countIn(q.src,q.n)
   local destDiff=q.dest==p and after-q.before or countIn(c,q.n)-q.dc
   local personalOK=q.kind=="take" and after-q.before==destDiff or q.kind=="direct" and after==q.before or q.kind=="put" and q.before-after==destDiff
   if sourceDiff>0 and sourceDiff<=q.count and sourceDiff==destDiff and personalOK then
    local diff=sourceDiff;S.pending=nil;S.lastWork=now;S.moves=(S.moves or 0)+1
    if q.kind=="take" then
     local st=q.stage;st.left=st.left+diff;snapshot(q.r)
     for key in pairs(S.bad) do if key:sub(1,#q.r.id+1)==q.r.id..":" then S.bad[key]=nil end end
     local found=0;for _,row in ipairs(stageRows(st)) do found=found+row.added end
     if found~=st.left then stop("Стопки изменились • остаток в сумке");return true end
    else
     S.done=S.done+diff;snapshot(q.r)
     if q.kind=="direct" then snapshot(q.source);for key in pairs(S.bad) do if key:sub(1,#q.source.id+1)==q.source.id..":" then S.bad[key]=nil end end end
     if q.stage then q.stage.left=q.stage.left-diff end
    end
    if q.kind=="take" then local carried=0;for _,st in ipairs(S.batch and S.batch.stages or {}) do carried=carried+st.left end;notice("Партия в сумке: "..carried)
    else notice((S.phase=="sort" and "Разобрано: " or "Перенесено: ")..S.done) end;return true
   end
   if now>=q.deadline and sourceDiff==0 and destDiff==0 and after==q.before then
    S.pending=nil;S.lastWork=now;S.skipped=S.skipped+1
    local r=q.kind=="take" and S.batch and S.batch.target or q.r
    if q.kind=="direct" and S.batch then
     S.batch.takes=math.max(0,S.batch.takes-1);S.batch.noDirect=true;S.noDirect[pathKey(S.batch.source,S.batch.target,"*")]=true
    else
     if q.kind=="take" and S.batch then S.blocked[pathKey(q.source or S.batch.source,S.batch.target,q.n)]=true
     elseif r then S.bad[r.id..":"..q.n]=true end
    end
    S.route=nil;notice("Нет места / отказ • пропуск");return true
   end
  end
  if now>=q.deadline then stop("Нет подтверждения • вещи проверь");return true end
  return true
 end
 local function depositChoice()
  local rows=invrows();local totals={}
  for _,v in ipairs(rows) do local n=v.e.prefab;totals[n]=(totals[n] or 0)+stack(v.e) end
  local grouped={}
  for _,v in ipairs(rows) do
   local n=v.e.prefab;local k=category(v.e);local count=allowance(v.e,totals[n],S.keep,S.base and S.base.reserve)
   if count>0 then
    local hit=route(k,n,nil,false,false,maxstack(v.e),storagePolicy(v.e),v.e)
    if hit then
     local g=grouped[hit.id] or {r=hit,rows={},units=0};grouped[hit.id]=g
     g.rows[#g.rows+1]={row=v,cat=k,count=count};g.units=g.units+count
    end
   end
  end
  local best,score
  for _,g in pairs(grouped) do
   local n=(S.route==g.r and 10000 or 0)+(opened(g.r.e) and 5000 or 0)+#g.rows*100+math.min(g.units,99)-math.sqrt(p:GetDistanceSqToInst(g.r.e))
   if not best or n>score or (n==score and g.r.id<best.r.id) then best,score=g,n end
  end
  if best then local v=best.rows[1];return v.row,v.cat,v.count,best.r end
 end
 local function actualRoom(c,e,mergeOnly)
  if not mergeOnly then return capacity(c,e) end
  if not acceptsItem(c,e) or (c.AcceptsStacks and not c:AcceptsStacks()) then return 0 end
  local n=0
  for slot,v in pairs(c:GetItems() or {}) do
   local st=v.replica and v.replica.stackable
   if type(slot)=="number" and c:CanTakeItemInSlot(e,slot) and v.prefab==e.prefab and st and st.CanStackWith and st:CanStackWith(e) then n=n+math.max(0,st:MaxSize()-st:StackSize()) end
  end
  return n
 end
 local function deposit(now)
  local row,cat,count,r=depositChoice()
  if not row or not r then
   S.route=nil
   if S.initial then S.phase="sort";S.index=1;S.pass=1;S.passStart=S.done;return end
   stop((S.fullSort and "Разобрано: " or "Разгружено: ")..S.done.." • пропусков "..S.skipped);return
  end
  local yes=requestOpen(r,now)
  if yes==false then S.badOpen[r.id]=true;S.skipped=S.skipped+1;S.route=nil;return elseif not yes then S.route=r;return end
  local c=r.e.replica.container
  if not opened(r.e) or other(r.e) or (c.IsReadOnlyContainer and c:IsReadOnlyContainer()) then S.badOpen[r.id]=true;S.route=nil;return end
  snapshot(r)
  if not matches(r.role,cat,r.kind,storagePolicy(row.e)) or not acceptsItem(c,row.e) then S.bad[r.id..":"..row.e.prefab]=true;S.route=nil;return end
  count=math.min(count,capacity(c,row.e),stack(row.e))
  if count<=0 then S.bad[r.id..":"..row.e.prefab]=true;S.skipped=S.skipped+1;S.route=nil;return end
  if not idle(p.components.playercontroller) then return end
  S.route=r
  if not moved(row.c,row.slot,row.e,r.e,count,"put",r,now) then S.bad[r.id..":"..row.e.prefab]=true;S.skipped=S.skipped+1;S.route=nil end
 end
 local function remaining(batch)
  local n=0;for _,v in ipairs(batch.stages) do n=n+v.left end;return n
 end
 local function sortingTarget(r,q)
  if not matches(r.role,q.cat,r.kind,q.policy) then return route(q.cat,q.n,r,false,false,q.max,q.policy),false end
  if r.role=="auto" or r.role=="cold" then local exact=route(q.cat,q.n,r,false,true,q.max,q.policy);if exact then return exact,false end end
  return route(q.cat,q.n,r,true,false,q.max,q.policy),true
 end
 local function batchRoom(batch,q,mergeOnly)
  local target=batch.target;local _,merge,free=estimate(target,q.n,q.max)
  local used=0;local same=0
  for _,st in ipairs(batch.stages) do
   local _,m=estimate(target,st.n,st.maximum)
   used=used+math.ceil(math.max(0,st.left-m)/math.max(1,st.maximum))
   if st.n==q.n then same=st.left end
  end
  if mergeOnly then return math.max(0,merge-same) end
  local reservedSlots=math.ceil(math.max(0,same-merge)/math.max(1,q.max))
  return math.max(0,merge+math.max(0,free-used+reservedSlots)*math.max(1,q.max)-same)
 end
 local function deliverBatch(now,batch)
  local stage
  for _,v in ipairs(batch.stages) do if v.left>0 then stage=v;break end end
  if not stage then S.batch=nil;S.stage=nil;S.route=nil;return end
  S.stage=stage
  local rows=stageRows(stage);local row=rows[1];local sum=0
  for _,v in ipairs(rows) do sum=sum+v.added end
  if not row or sum~=stage.left then stop("Стопки изменились • остаток в сумке");return end
  local r=stage.destination or batch.target
  local policy=storagePolicy(row.e)
  if not usable(r.e) or S.badOpen[r.id] or S.bad[r.id..":"..stage.n] or not matches(r.role,stage.cat,r.kind,policy) or not acceptsItem(r.e.replica.container,row.e) then r=route(stage.cat,stage.n,stage.source,stage.mergeOnly,false,stage.maximum,policy,row.e) end
  if not r then stop("Нет места • остаток в сумке");return end
  stage.destination=r
  local yes=requestOpen(r,now)
  if yes==false then S.badOpen[r.id]=true;S.skipped=S.skipped+1;return elseif not yes then return end
  local c=r.e.replica.container
  if not opened(r.e) or other(r.e) or (c.IsReadOnlyContainer and c:IsReadOnlyContainer()) then S.badOpen[r.id]=true;return end
  snapshot(r)
  local count=math.min(stage.left,row.added,actualRoom(c,row.e,stage.mergeOnly))
  if count<=0 then S.bad[r.id..":"..stage.n]=true;stage.destination=nil;S.skipped=S.skipped+1;return end
  if not idle(p.components.playercontroller) then return end
  if not moved(row.c,row.slot,row.e,r.e,count,"put",r,now,nil,stage) then S.bad[r.id..":"..stage.n]=true;S.skipped=S.skipped+1 end
 end
 local function targetEligible(r,q,target)
  if not target or r==target or q.protected or not usable(target.e) or S.badOpen[target.id] or S.bad[target.id..":"..q.n] or S.blocked[pathKey(r,target,q.n)] then return false end
  if not matches(target.role,q.cat,target.kind,q.policy) then return false end
  if not matches(r.role,q.cat,r.kind,q.policy) then return true,false end
  if (r.role=="auto" or r.role=="cold") and target.role==q.cat then return true,false end
  if r.role==target.role and target.id<r.id then
   local _,merge=estimate(target,q.n,q.max);if merge>0 then return true,true end
  end
  return false
 end
 local function freeSlots(c)
  if not c or not c.GetNumSlots or not c.GetItemInSlot then return 0 end
  local n=0;for slot=1,c:GetNumSlots() do if not c:GetItemInSlot(slot) then n=n+1 end end;return n
 end
 local function nextBatchSource(batch)
  -- Look for more resources for the SAME destination before walking there.
  -- Each source is visited at most once per load.
  local target=batch.target;local best,score
  local i=inventory();local free=freeSlots(i)+freeSlots(i and i:GetOverflowContainer())
  local partial={};for _,row in ipairs(invrows()) do if not protected(row.e) then local n=row.e.prefab;partial[n]=(partial[n] or 0)+math.max(0,maxstack(row.e)-stack(row.e)) end end
  if free<=0 and not next(partial) then return nil end
  for _,r in ipairs(S.work or {}) do
   if r~=target and not batch.visited[r.id] and r.scanned and usable(r.e) and not S.badOpen[r.id] then
    local n,units=0,0
    for _,q in ipairs(r.items or {}) do
     local eligible,mergeOnly=targetEligible(r,q,target)
     if eligible then local room=math.min(batchRoom(batch,q,mergeOnly),free*math.max(1,q.max)+(partial[q.n] or 0));if room>0 then n=n+1;units=units+math.min(room,q.nstack) end end
    end
    if n>0 then
     local v=n*100+math.min(units,99)-math.sqrt(p:GetDistanceSqToInst(r.e))
     if not best or v>score or (v==score and r.id<best.id) then best,score=r,v end
    end
   end
  end
  return best
 end
 local function gatherBatch(now,batch)
  local r=batch.source;local target=batch.target
  if batch.deliver or not usable(target.e) or S.badOpen[target.id] then batch.deliver=true;deliverBatch(now,batch);return end
  if usable(r.e) and not S.badOpen[r.id] then
   local yes=requestOpen(r,now)
   if yes==false then S.badOpen[r.id]=true
   elseif not yes then return
   else
    snapshot(r);local c=r.e.replica.container
    for _,q in ipairs(r.items) do
     local e=c:GetItemInSlot(q.slot)
     if valid(e) and e.prefab==q.n and not protected(e) then
      local eligible,mergeOnly=targetEligible(r,q,target)
      if eligible and not acceptsItem(target.e.replica.container,e) then S.bad[target.id..":"..q.n]=true;S.skipped=S.skipped+1;eligible=false end
      if eligible then
       local i=inventory();local room=capacity(i,e)+capacity(i and i:GetOverflowContainer(),e)
       local count=math.min(stack(e),room,batchRoom(batch,q,mergeOnly))
       if count>0 then
        if not idle(p.components.playercontroller) then return end
        local st
        for _,v in ipairs(batch.stages) do if v.n==q.n then st=v;break end end
        if not st then
         st={n=q.n,cat=q.cat,source=r,left=0,mergeOnly=mergeOnly,maximum=q.max,baseline=personalSnapshot(q.n)}
         batch.stages[#batch.stages+1]=st
        elseif not mergeOnly then st.mergeOnly=false end
        S.stage=st
        if moved(c,q.slot,e,p,count,"take",r,now,r,st) then batch.takes=batch.takes+1;return end
        S.blocked[pathKey(r,target,q.n)]=true;S.skipped=S.skipped+1
       elseif remaining(batch)==0 then
        -- If the inventory is completely full, direct native transfer is a
        -- fallback only, never the default loading strategy.
        if room<=0 and opened(target.e) and not other(target.e) and not S.noDirect[pathKey(r,target,"*")] then
         local tc=target.e.replica.container
         if busy(tc) then return end
         local direct=math.min(stack(e),actualRoom(tc,e,mergeOnly))
         if direct>0 and idle(p.components.playercontroller) then
          if moved(c,q.slot,e,target.e,direct,"direct",target,now,r) then batch.takes=batch.takes+1;return end
          S.noDirect[pathKey(r,target,"*")]=true
         end
        end
        S.blocked[pathKey(r,target,q.n)]=true;S.skipped=S.skipped+1
       end
      end
     end
    end
   end
  end
  batch.visited[r.id]=true
  if remaining(batch)>0 then
   local nextSource=nextBatchSource(batch)
   if nextSource then batch.source=nextSource;notice("Собираю партию • "..remaining(batch));return end
   batch.deliver=true;deliverBatch(now,batch);return
  end
  S.batch=nil;S.stage=nil;S.route=nil
 end
 local function sort(now)
  if S.batch then if S.batch.deliver then deliverBatch(now,S.batch) else gatherBatch(now,S.batch) end;return end
  local r=S.work[S.index]
  if not r then
   if (S.pass or 1)<3 and S.done>(S.passStart or 0) then S.pass=(S.pass or 1)+1;S.passStart=S.done;S.index=1;S.bad={};S.blocked={};return end
   save();S.initial=false;S.phase="deposit";S.route=nil;S.bad={};return
  end
  if not r.scanned or S.badOpen[r.id] then S.index=S.index+1;S.lastWork=now;return end
  local candidate=false;for _,q in ipairs(r.items or {}) do if not q.protected and sortingTarget(r,q) then candidate=true;break end end
  if not candidate then S.index=S.index+1;S.lastWork=now;return end
  local yes=requestOpen(r,now)
  if yes==false then S.badOpen[r.id]=true;S.skipped=S.skipped+1;S.index=S.index+1;return elseif not yes then return end
  snapshot(r)
  local c=r.e.replica.container
  if c.IsReadOnlyContainer and c:IsReadOnlyContainer() then S.badOpen[r.id]=true;S.index=S.index+1;S.skipped=S.skipped+1;return end
  local groups={}
  for _,q in ipairs(r.items) do
   if not q.protected then
    local target=sortingTarget(r,q)
    if target then
     local g=groups[target.id] or {target=target,count=0,units=0};groups[target.id]=g;g.count=g.count+1;g.units=g.units+q.nstack
    elseif not matches(r.role,q.cat,r.kind,q.policy) then S.skipped=S.skipped+1 end
   end
  end
  local best,score
  for _,g in pairs(groups) do
   local v=(opened(g.target.e) and 10000 or 0)+g.count*100+math.min(g.units,99)-math.sqrt(p:GetDistanceSqToInst(g.target.e))
   if not best or v>score or (v==score and g.target.id<best.target.id) then best,score=g,v end
  end
  if best then S.batch={source=r,target=best.target,stages={},takes=0,deliver=false,visited={}};notice("Партия → "..(shortlabels[best.target.role] or best.target.role));return end
  S.index=S.index+1;S.lastWork=now
 end
  local function planEmpty(known)
  local need,covered,empty={}, {},{}
  for _,row in ipairs(invrows()) do
   local c=category(row.e);if c~="gear" and not protected(row.e) then need[c]=(need[c] or 0)+1 end
  end
  for _,r in ipairs(known) do
   if r.kind=="box" then
    if r.role~="auto" then covered[r.role]=true
    elseif not r.locked and #r.items==0 then empty[#empty+1]=r end
    for _,v in ipairs(r.items or {}) do need[v.cat]=(need[v.cat] or 0)+1 end
   end
  end
  local missing={}
  for _,k in ipairs(roles) do if not covered[k] and (need[k] or 0)>0 then missing[#missing+1]=k end end
  table.sort(missing,function(a,b) if need[a]~=need[b] then return need[a]>need[b] end;return a<b end)
  local spare=false
  for _,r in ipairs(known) do if r.kind=="box" and r.role=="auto" and #r.items>0 then spare=true end end
  local limit=math.max(0,#empty-(spare and 0 or 1))
  for i=1,math.min(limit,#missing) do empty[i].role=missing[i] end
 end
 local function scan(now)
  local r=S.work[S.index]
  if not r then
   if not S.indexOnly then local known={};for _,r in ipairs(S.work) do if r.scanned then known[#known+1]=r end end;assign(known);planEmpty(known);S.base.ready=#known==#S.work and #known>0 end;save()
   if S.indexOnly then stop("Каталог обновлён");return end
   S.phase="deposit";S.index=1;notice("Схема готова • разгрузка");return
  end
  if S.badOpen[r.id] then S.index=S.index+1;return end
  local yes=requestOpen(r,now)
  if yes==false then S.badOpen[r.id]=true;S.skipped=S.skipped+1;S.index=S.index+1;return elseif not yes then return end
  snapshot(r);S.lastWork=now;S.index=S.index+1;notice("Обследование: "..(S.index-1).."/"..#S.work)
 end
 start=function(mode,expected)
  if not S.loaded then notice("Загрузка настроек");return end
  if S.persistBlocked then notice("Ошибка формата сохранения");return end
  if not hud() or S.active then return end
  if conflict() or danger() then notice("Останови другие действия");return end
  if not idle(p.components.playercontroller) then notice("Освободи руки и остановись");return end
  local x,z=pos();local nearest=chooseBase(x,z,9)
  if expected and nearest~=expected then notice("Подойди к выбранному складу");return end
  selectBase(nearest)
  if not S.base or not S.ax or #S.records==0 then if mode=="index" or expected then notice("Подойди к складу") else setup() end;return end
  if (x-S.ax)^2+(z-S.az)^2>15^2 then notice("Подойди к выбранному складу");return end
  local work=findRecords()
  if #work==0 then notice("Сундуки не найдены");return end
  S.work=work;S.active=true;S.initial=mode=="sort";S.fullSort=S.initial;S.indexOnly=mode=="index";S.pass=1;S.passStart=0;S.phase=(S.initial or S.indexOnly or not S.base.ready) and "scan" or "deposit";S.index=1;S.done=0;S.moves=0;S.skipped=0;S.bad={};S.badOpen={};S.blocked={};S.noDirect={};S.stage=nil;S.batch=nil;S.stopRequested=nil;S.route=nil;S.pending=nil;S.lastWork=GetTime()
  for _,r in ipairs(work) do r.scanned=false;r.items=nil;r.free=nil;r.counts=nil end
  run:SetString("Стоп");workLook(true);notice(S.initial and "Обследование склада" or "Разгрузка")
 end
 setup=function()
  if not S.loaded then notice("Загрузка настроек");return end
  if S.persistBlocked then notice("Ошибка формата сохранения");return end
  if S.active then return end
  local x,z=pos();local list={}
  for _,r in ipairs(nearby(x,z,12)) do if not ownerOf(r.id) then list[#list+1]=r end end
  local n=math.min(#list,24)
  if #S.bases>=12 then notice("Лимит: 12 баз");return end
  if n==0 then notice("Нет свободных сундуков рядом");return end
  popup("Новый склад","Найдено "..n.." незарегистрированных контейнеров.\nПодтверди, что это твои или общие разрешённые сундуки.\nПривязка не перемещает вещи.",{
   {"Создать",function()
    if S.active or #S.bases>=12 then return end
    local cx,cz=pos();if (cx-x)^2+(cz-z)^2>16 then notice("Вернись к месту привязки");return end
    S.serial=S.serial+1
    local b={id=S.serial,name=#S.bases==0 and "Основная база" or "База "..S.serial,ax=x,az=z,keep=true,auto=false,ready=false,records={},reserve={}}
    for i=1,n do local r=list[i];if usable(r.e) and not ownerOf(r.id) then b.records[#b.records+1]={id=r.id,kind=r.kind,role=r.kind=="box" and "auto" or r.kind=="salt" and "raw" or "cold"} end end
    if #b.records==0 then notice("Сундуки недоступны");return end
    S.bases[#S.bases+1]=b;selectBase(b);save();notice("Склад создан • разгрузи или разбери");run:SetString("Разгрузить")
   end}})
 end
 local function addOpened()
  if not S.base then notice("Сначала создай склад");return end
  if #S.records>=24 then notice("Лимит: 24 сундука");return end
  local inv=inventory()
  for k,v in pairs(inv and inv:GetOpenContainers() or {}) do
   local e=type(k)=="number" and v or k
   if usable(e) and opened(e) then
    local x,y,z=e.Transform:GetWorldPosition()
    if (x-S.ax)^2+(z-S.az)^2<=144 and not ownerOf(key(e)) then
     local kind=types[e.prefab];local r={id=key(e),kind=kind,role=kind=="box" and "auto" or kind=="salt" and "raw" or "cold",e=e}
     S.records[#S.records+1]=r;if not busy(e.replica.container) then snapshot(r) end
     S.base.ready=false;save();notice("Добавлен: "..name(e.prefab));return
    end
   end
  end
  notice("Открой новый сундук этой базы")
 end
 local function extendBase(b)
  local x,z=pos();if not b or (x-b.ax)^2+(z-b.az)^2>144 then notice("Подойди к этой базе");return end
  local found={}
  for _,r in ipairs(nearby(b.ax,b.az,12)) do if not ownerOf(r.id) then found[#found+1]=r end end
  local n=math.min(#found,24-#b.records)
  if n<=0 then notice("Нет новых сундуков / лимит");return end
  popup("Расширить склад","Добавить "..n.." незарегистрированных сундуков?\nТолько свои или разрешённые. Вещи не перемещаются.",{{"Добавить",function()
   local x,z=pos();if (x-b.ax)^2+(z-b.az)^2>144 then notice("Подойди к этой базе");return end
   for j=1,n do local r=found[j];if usable(r.e) and not ownerOf(r.id) then b.records[#b.records+1]={id=r.id,kind=r.kind,role=r.kind=="box" and "auto" or r.kind=="salt" and "raw" or "cold"} end end
   b.ready=false;save();notice("Список расширен")
  end}})
 end
 local art={wood="log",stone="goldnugget",plants="cutgrass",monster="silk",craft="gears",magic="nightmarefuel",gear="spear",decor="wall_stone_item",other="trinket_1",cold="icebox",raw="meat",meal="meatballs",seed="seeds",auto="treasurechest"}
 local catalog,findItems,foundIn,bases,baseDetail,rolePage,recordDetail,settings,reservePage,reserveDetail,renamePage,searchPage
 local function baseTitle(b) return b and b.name.." · "..#b.records.." сундуков" or "Нет склада рядом" end
 local function showPage(heading,subheading,rows,foot,back,extra,nav,entry)
  if not hud() or S.active then return end
  local Screen=require("widgets/screen");local modal=Screen("QoLWarehouseR66")
  local page=modal:AddChild(W("WarehousePage"));page:SetHAnchor(ANCHOR_MIDDLE);page:SetVAnchor(ANCHOR_MIDDLE);page:SetScaleMode(SCALEMODE_PROPORTIONAL)
  local sw,sh=TheSim:GetScreenSize();local sc=page.GetWorldScale and page:GetWorldScale()
  if type(sw)=="number" and type(sh)=="number" and sc and sc.x>0 and sc.y>0 then local scale=math.min(1,sw*.84/(680*sc.x),sh*.80/(422*sc.y));page:SetScale(scale,scale,scale) end
  nativeFrame(page,660,402)
  icon(page,"treasurechest",-287,157,48)
  local h=txt(page,-8,160,36,heading,492,HEADERFONT or CHATFONT);h:SetColour(1,.90,.70,1)
  local sub=txt(page,0,125,24,subheading or "",608);sub:SetColour(.92,.85,.70,1)
  rect(page,0,105,606,2,.49,.35,.21,1)
  rect(page,0,-133,606,2,.49,.35,.21,1)
  local field,closing
  local function close()
   if field then field.OnTextEntered=nil end
   if TheFrontEnd:GetActiveScreen()==modal then TheFrontEnd:PopScreen(modal) end
   if S.modal==modal then S.modal=nil end
  end
  local function call(fn)
   if closing then return end;closing=true
   local value=field and field.GetString and field:GetString() or nil
   close()
   if fn and hud() then local ok,e=pcall(fn,value);if not ok then log(tostring(e));notice("Ошибка меню • журнал") end end
  end
  local main=back==nil and not entry and not nav
  local function tile(x,y,a,b,row,kind)
   local btn=nativeButton(page,a,b,kind);btn:SetPosition(x,y,0)
   local hasIcon=row[3]~=nil
   local offset=hasIcon and 25 or 0
   if hasIcon then
    icon(btn,row[3],-a/2+32,0,44)
   end
   local detail=row[2] and not main
   local t=txt(btn,offset,detail and 11 or 0,29,row[1],a-(hasIcon and 78 or 16));t:SetColour(1,.97,.86,1)
   if detail then local d=txt(btn,offset,-15,20,row[2],a-(hasIcon and 78 or 16));d:SetColour(.96,.88,.72,1) end
   btn:SetOnClick(function() call(row[4]) end)
  end
  tile(289,160,48,43,{"×",nil,nil,nil},"muted")
  for j,row in ipairs(rows) do if j<=6 then
   local x=(j%2==1) and -153 or 153;local y=68-math.floor((j-1)/2)*70
   local kind=main and j==1 and "primary" or (row[1]=="Удалить" or row[1]=="Исключить") and "stop" or "normal"
   tile(x,y,294,63,row,kind)
  end end
  if entry then
   local ok,input=pcall(function()
    local Template=require("widgets/redux/templates")
    return Template.StandardSingleLineTextEntry(entry.initial or "",540,58,CHATFONT,34,entry.prompt or "Название")
   end)
   if ok and input and input.textbox then
    page:AddChild(input);input:SetPosition(0,45,0);field=input.textbox
    if field.SetTextLengthLimit then field:SetTextLengthLimit(48) end
    field.OnTextEntered=function() call(extra and extra[4]) end
    txt(page,0,-30,24,"Можно вернуться к каталогу без клавиатуры",598)
   else txt(page,0,25,26,"Ввод недоступен · используй список",598) end
  end
  if foot then local t=txt(page,0,-116,22,foot,604);t:SetColour(.92,.83,.66,1) end
  if nav then
   tile(-235,-163,126,49,{"Назад",nil,nil,back},"muted")
   tile(-111,-163,96,49,{"‹",nil,nil,nav.prev or back},"normal")
   tile(-9,-163,96,49,{"›",nil,nil,nav.next or back},"normal")
   tile(164,-163,228,49,extra or {"Закрыть",nil,nil,nil},"normal")
  elseif main then
   tile(0,-163,244,49,extra or {"Закрыть",nil,nil,nil},"muted")
  else
   tile(-152,-163,250,49,{"Назад",nil,nil,back},"muted")
   tile(152,-163,250,49,extra or {"Закрыть",nil,nil,nil},"normal")
  end
  local old=modal.OnControl
  modal.OnControl=function(screen,c,down) if c==CONTROL_CANCEL and not down and not (field and field.editing) then call(back);return true end;if old then return old(screen,c,down) end end
  S.modal=modal;TheFrontEnd:PushScreen(modal)
 end
 local function paged(title,subtitle,entries,page,back,extra)
  local pages=math.max(1,math.ceil(#entries/6));page=math.max(1,math.min(pages,page or 1))
  local rows={};for i=(page-1)*6+1,math.min(page*6,#entries) do rows[#rows+1]=entries[i] end
  local nav
  if pages>1 then nav={prev=function() paged(title,subtitle,entries,(page-2)%pages+1,back,extra) end,next=function() paged(title,subtitle,entries,page%pages+1,back,extra) end} end
  showPage(title,subtitle,rows,#entries==0 and "Пока нет данных" or "Страница "..page.." / "..pages.." · "..#entries.." записей",back,extra,nav)
 end
 local function deleteBase(b)
  popup("Удалить привязку?",b.name.."\nБудут удалены только настройки этого склада. Сундуки и вещи останутся.",{{"Удалить",function()
   if S.active then return end
   if S.base==b then selectBase(nil) end
   for i,v in ipairs(S.bases) do if v==b then table.remove(S.bases,i);break end end
   save();notice("Привязка удалена")
  end}})
 end
 renamePage=function(b)
  local rows={};for _,n in ipairs({"Основная база","Зимняя база","Ферма","Кухня","Мастерская","База "..b.id}) do
   local value=n;rows[#rows+1]={value,nil,"treasurechest",function() b.name=value;save();baseDetail(b) end}
  end
  showPage("Название",b.name,rows,"Названия можно менять без перепривязки",function() baseDetail(b) end,{"Своё название",nil,nil,function()
   showPage("Название базы",b.name,{},"Название не меняет привязку",function() renamePage(b) end,{"Сохранить",nil,nil,function(value)
    local n=tostring(value or ""):gsub("[|\r\n]"," "):match("^%s*(.-)%s*$");if #n>0 and #n<=96 then b.name=n;save();baseDetail(b) else renamePage(b) end
   end},nil,{initial=b.name,prompt="Название"})
  end})
 end
 baseDetail=function(b)
  local rows={
   {"Сундуки",#b.records.." зарегистрировано","treasurechest",function() catalog(b,1) end},
   {"Название",b.name,"boards",function() renamePage(b) end},
   {"Авторазгрузка",b.auto and "Включена" or "Выключена","backpack",function() b.auto=not b.auto;b.away=false;if S.base==b then S.auto=b.auto;S.away=false;S.autoWait=nil end;save();baseDetail(b) end},
   {"Личный запас",b.keep and "Сохраняется" or "Без резерва","log",function() b.keep=not b.keep;if S.base==b then S.keep=b.keep end;save();baseDetail(b) end},
   {"Расширить","Добавить новые сундуки","hammer",function() extendBase(b) end},
   {"Удалить","Только привязку","axe",function() deleteBase(b) end}
  }
  showPage("Управление базой",baseTitle(b),rows,S.base==b and "Ты у этой базы" or "Удалённая база · данные сохранены",function() bases(1) end)
 end
 bases=function(page)
  local rows={}
  for _,b in ipairs(S.bases) do local v=b;local x,z=pos();local d=math.floor(math.sqrt((x-v.ax)^2+(z-v.az)^2)/4+.5)
   rows[#rows+1]={v.name,#v.records.." сундуков · "..d.." тайл.","treasurechest",function() baseDetail(v) end}
  end
  rows[#rows+1]={"Новая база","Привязать свободные сундуки","hammer",setup}
  paged("Мои базы","Поверхность и пещеры сохраняются отдельно",rows,page,menu)
 end
 rolePage=function(b,r,page)
  local entries={}
  local roleset=r.kind=="cold" and {"cold","seed","raw","meal"} or r.kind=="salt" and {"raw"} or {"auto","wood","stone","plants","monster","craft","magic","gear","decor","other"}
  for _,k in ipairs(roleset) do local v=k;entries[#entries+1]={labels[v],r.role==v and "Текущее назначение" or "Назначить",art[v],function() r.role=v;r.locked=v~="auto";save();recordDetail(b,r) end} end
  paged("Назначение",baseTitle(b),entries,page,function() recordDetail(b,r) end)
 end
 recordDetail=function(b,r)
  local rows={
   {"Назначение",labels[r.role] or r.role,art[r.role],function() rolePage(b,r,1) end},
   {"Показать","Метка над сундуком","boards",function() if S.base==b then showMarks(r.id) else notice("Подойди к этой базе") end end},
   {"Содержимое","Последнее наблюдение","backpack",function()
    local entries={};local sums={}
    for _,v in ipairs(r.cache or {}) do sums[v.n]=(sums[v.n] or 0)+v.nstack end
    for n,count in pairs(sums) do entries[#entries+1]={name(n),"× "..count,n,function() recordDetail(b,r) end} end
    table.sort(entries,function(a,c) return a[1]<c[1] end)
    paged("Содержимое",labels[r.role].." · данные могут устареть",entries,1,function() recordDetail(b,r) end)
   end},
   {"Исключить","Не трогать этот сундук","axe",function()
    popup("Исключить сундук?","Содержимое останется на месте.",{{"Исключить",function()
     for i,v in ipairs(b.records) do if v==r then table.remove(b.records,i);break end end
     b.ready=false;save();notice("Сундук исключён")
    end}})
   end}
  }
  showPage("Сундук",labels[r.role].." · "..(r.cacheSlots and (r.cacheUsed.."/"..r.cacheSlots.." слотов") or "Нет данных"),rows,"Данные последнего открытия",function() catalog(b,1) end)
 end
 catalog=function(b,page)
  if not b then menu();return end
  local entries={}
  for i,r in ipairs(b.records) do local v=r;local slots=v.cacheSlots and ((v.cacheUsed or 0).."/"..v.cacheSlots.." слотов") or "Не обследован"
   entries[#entries+1]={i..". "..(shortlabels[v.role] or v.role),slots..(v.locked and " · ручной" or ""),art[v.role],function() recordDetail(b,v) end}
  end
  paged("Каталог сундуков",baseTitle(b),entries,page,function() baseDetail(b) end,{"Обследовать",nil,nil,function() start("index",b) end})
 end
 foundIn=function(b,n)
  local entries={}
  for i,r in ipairs(b.records) do local v=r;local count=0;for _,it in ipairs(v.cache or {}) do if it.n==n then count=count+it.nstack end end
   if count>0 then entries[#entries+1]={i..". "..(shortlabels[v.role] or v.role),"× "..count,n,function() if S.base==b then showMarks(v.id) else notice("Подойди к этой базе") end end} end
  end
  paged(name(n),"Нажми на сундук, чтобы показать метку",entries,1,function() findItems(b,1) end)
 end
 local function fold(s)
  s=tostring(s or ""):lower()
  local upper="АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ"
  local lower="абвгдеёжзийклмнопрстуфхцчшщъыьэюя"
  for i=1,#upper,2 do s=s:gsub(upper:sub(i,i+1),lower:sub(i,i+1)) end
  return s
 end
 searchPage=function(b)
  showPage("Поиск предмета",baseTitle(b),{},"Поиск по русскому названию или prefab",function() findItems(b,1) end,{"Найти",nil,nil,function(value) findItems(b,1,value) end},nil,{prompt="Например: шестерёнки"})
 end
 findItems=function(b,page,query)
  if not b then notice("Подойди к складу");return end
  local sums={};for _,r in ipairs(b.records) do for _,v in ipairs(r.cache or {}) do sums[v.n]=(sums[v.n] or 0)+v.nstack end end
  local entries={};local q=fold(query)
  for n,count in pairs(sums) do local v=n;local title=name(v)
   if q=="" or fold(title):find(q,1,true) or fold(v):find(q,1,true) then entries[#entries+1]={title,"Всего: "..count,v,function() foundIn(b,v) end} end
  end
  table.sort(entries,function(a,c) return a[1]<c[1] end)
  local extra=next(sums) and {"Поиск",nil,nil,function() searchPage(b) end} or {"Обследовать",nil,nil,function() start("index",b) end}
  paged("Найти предмет",baseTitle(b).." · "..(q~="" and ("поиск: "..query) or "последние данные"),entries,page,menu,extra)
 end
 reserveDetail=function(b,n)
  local function set(v) b.reserve[n]=v;save();reserveDetail(b,n) end
  local current=b.reserve[n];local fallback=b.keep and (reserve[n] or 0) or 0
  if b.keep and reserve[n]==nil then for _,row in ipairs(invrows()) do if row.e.prefab==n and category(row.e)=="meal" then fallback=3;break end end end
  local amount=current==nil and fallback or current
  showPage(name(n),current==-1 and "Не выгружать" or current==nil and "Стандартный резерв" or ("Оставлять: "..amount),{
   {"− 5",nil,n,function() set(math.max(0,amount-5)) end},
   {"+ 5",nil,n,function() set(math.min(999,math.max(0,amount)+5)) end},
   {"Не трогать","Исключить из разгрузки",n,function() set(-1) end},
   {"Сбросить","По стандартным правилам",n,function() set(nil) end}
  },"Резерв действует на эту базу",function() reservePage(b,1) end)
 end
 reservePage=function(b,page)
  local names={};for _,row in ipairs(invrows()) do if not protected(row.e) then names[row.e.prefab]=true end end
  for n in pairs(b.reserve) do names[n]=true end
  for n in pairs(reserve) do names[n]=true end
  local entries={};for n in pairs(names) do local v=n;local a=b.reserve[v]
   entries[#entries+1]={name(v),a==-1 and "Не трогать" or a~=nil and ("Оставлять "..a) or "По умолчанию",v,function() reserveDetail(b,v) end}
  end
  table.sort(entries,function(a,c) return a[1]<c[1] end)
  paged("Личный запас",baseTitle(b),entries,page,settings)
 end
 settings=function()
  local b=S.base
  if not b then bases(1);return end
  showPage("Настройки",baseTitle(b),{
   {"Авторазгрузка",S.auto and "Включена" or "Выключена","backpack",function() S.auto=not S.auto;S.away=false;S.autoWait=nil;save();settings() end},
   {"Личный запас",S.keep and "Сохраняется" or "Без резерва","log",function() S.keep=not S.keep;save();settings() end},
   {"Исключения","Настроить количество","healingsalve",function() reservePage(b,1) end},
   {"Добавить","Открытый сундук","treasurechest",addOpened},
   {"Обследовать","Обновить каталог","boards",function() start("index",b) end},
   {"Управление","Привязка и название","hammer",function() baseDetail(b) end}
  },"Экипировка и уникальные вещи защищены",menu)
 end
 menu=function()
  if not hud() or S.active then return end
  if not S.loaded then notice("Загрузка настроек");return end
  if S.persistBlocked then notice("Ошибка формата сохранения");return end
  local x,z=pos();selectBase(chooseBase(x,z,9));local b=S.base
  showPage("Умный склад",baseTitle(b),{
   {b and "Разгрузить" or "Создать",b and "Инвентарь и рюкзак" or "Привязать сундуки","backpack",function() if b then start("deposit",b) else setup() end end},
   {"Разобрать","Весь склад","treasurechest",function() if b then start("sort",b) else setup() end end},
   {"Найти вещь","Каталог ресурсов","goldnugget",function() findItems(b,1) end},
   {"Мои базы",#S.bases.." сохранено","hammer",function() bases(1) end},
   {"Сундуки","Роли и вместимость","boards",function() if b then catalog(b,1) else bases(1) end end},
   {"Настройки",S.auto and "Авто включено" or "Авто выключено","gears",settings}
  },S.saveError and "Настройки не сохранены · повтор записи" or not storekey and "Сохранение в этом мире недоступно" or S.lastResult and ("Перенесено "..S.lastResult.done.." · остаток "..S.lastResult.left) or (S.auto and "Авторазгрузка включена" or "Авторазгрузка выключена"),nil,{"Метки",nil,"boards",function() if b then showMarks(nil) else notice("Подойди к базе") end end})
 end
 rawset(_G,"MQ200_STORE",function() if live() then if S.active then requestStop() else menu() end end end)
 rawset(_G,"MQ202_STORE_SETUP",function() if hud() and not S.active then setup() end end)
 rawset(_G,"MQ202_STORE_RUN",function() if hud() then if S.active then requestStop() elseif #S.records==0 then setup() else start("deposit") end end end)
 local nextctx=0;local lastMove=0
 S.task=p:DoPeriodicTask(.12,function()
  if not live() then S.close();return end
  local ok,e=pcall(function()
   local now=GetTime();local x,z=pos()
   updateMarks(now)
   local distance=S.ax and (x-S.ax)^2+(z-S.az)^2 or math.huge
   if now>=nextctx then
    nextctx=now+.65
    if S.loaded and not S.active and hud() then
     for _,b in ipairs(S.bases) do if (x-b.ax)^2+(z-b.az)^2>22^2 then b.away=true;if b==S.base then S.away=true end end end
     selectBase(chooseBase(x,z,S.contextNear and 9 or 7))
     distance=S.ax and (x-S.ax)^2+(z-S.az)^2 or math.huge
     if S.clearLabels then S.clearLabels=false;untilMarks=0;clearMarks();S.statusUntil=nil;status:Hide() end
     run:SetString(S.base and "Разгрузить" or "Создать")
    end
    local near=S.base and (S.active or S.contextNear or hud()) or contextNear(x,z,S.contextNear and 9 or 7)
    S.contextNear=near
     local k,f=p._mqkitchen,p._mq7;local competing=(k and (k.active or k.options or k.guideOpen)) or (f and (f.tilling or (f.farmmode or 0)>0))
     local profile=rawget(_G,"MQ47_HUD_STATUS");local _,fight;if profile then _,fight=profile() end
     w._mq4present=hud() and (S.active or (near and not competing and not fight)) or false
    local visible=w._mq4present or rawget(_G,"MW_BP_SCREEN");if visible then if w.shown==false then w:Show() end elseif w.shown~=false then w:Hide() end
    if not S.active then title:SetString(S.base and (S.base.name.." · "..#S.records) or "Новый склад");progress(nil) else
      if S.phase=="scan" then local n=math.min(math.max(0,(S.index or 1)-1),#S.work);title:SetString("Обзор "..n.."/"..#S.work);progress(n/math.max(1,#S.work))
      elseif S.phase=="sort" then local n=math.min(math.max(0,(S.index or 1)-1),#S.work);title:SetString("Разбор "..n.."/"..#S.work);progress(n/math.max(1,#S.work))
      else title:SetString("Разгрузка · "..(S.done or 0));progress(nil) end
     end
     if not S.active and S.saveError then status:SetString(S.persistBlocked and "Ошибка сохранения" or "Повтор сохранения…");status:Show()
     elseif S.active or (S.statusUntil and now<S.statusUntil) then status:Show() else status:Hide() end
     if near and not S.active and not S.last then S.last="Склад рядом";if not S.base then notice("Привяжи свои сундуки") end end
    if S.auto and S.loaded and S.ax and not S.active and hud() then
     if distance>22^2 then S.away=true;S.autoWait=nil
     elseif S.away and distance<=8^2 and near and hud() and not conflict() and not danger() and idle(p.components.playercontroller) then
      S.autoWait=S.autoWait or now
      if now-S.autoWait>=2 then S.autoWait=nil;start("deposit");if S.active then S.away=false;if S.base then S.base.away=false end end end
     else S.autoWait=nil end
    end
   end
   if not S.active then
     if S.saveRetryAt and now>=S.saveRetryAt and not saving then S.saveRetryAt=nil;save() end
     if S.cacheDirty and not S.saveRetryAt and now>=(S.cacheSaveAt or 0) then S.cacheSaveAt=now+8;S.cacheDirty=false;save() end
     if S.base and hud() and now>=(S.observeAt or 0) then S.observeAt=now+1;for _,r in ipairs(findRecords()) do if opened(r.e) and not busy(r.e.replica.container) then snapshot(r) end end end
     return
    end
    if S.stopRequested then if S.pending then pending(now) end;if S.active and not S.pending then stop("Остановлено") end;return end
   local pc=p.components.playercontroller
   if not hud() or conflict() or danger() or distance>15^2 or (pc and (pc.directwalking or pc.dragwalking)) or (inventory() and inventory():GetActiveItem()) then
    -- Observe an already-issued transfer before stopping; never issue a new one here.
    if S.pending and S.pending.kind~="open" and hud() then pending(now);if S.pending then return end end
    if S.active then stop("Остановлено • управление игроком") end;return
   end
   if S.pending then pending(now);return end
   if not inventory() then stop("Инвентарь недоступен");return end
   if now-S.lastWork>45 then stop("Нет действий • остановлено");return end
   if not idle(pc) then return end
   if S.phase=="scan" then scan(now) elseif S.phase=="sort" then sort(now) else deposit(now) end
  end)
  if not ok then
   log(tostring(e));if S.active then local stopped=pcall(stop,"Ошибка • журнал");if not stopped then S.active=false;S.pending=nil;S.batch=nil;S.work=nil;pcall(workLook,false);pcall(notice,"Ошибка • журнал") end
   elseif not S.uiError then S.uiError=true;pcall(notice,"Ошибка интерфейса • журнал") end end
 end,0)
 w._mq4present=false;w:Hide()
end
