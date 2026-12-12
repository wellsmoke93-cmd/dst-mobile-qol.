-- R58 Smart Warehouse: separate registration, inventory deposit, and container sorting. Ordinary container actions only; no server execute, spawning or dropping.
local roles={"wood","stone","gold","gems","mineral","plants","monster","craft","magic","gear","decor","pantry","other"}
local labels={wood="Дерево и топливо",stone="Минералы • общий",gold="Золото",gems="Самоцветы",mineral="Камень и минералы",pantry="Долгое хранение",plants="Растительные ресурсы",monster="Добыча с существ",craft="Компоненты крафта",magic="Магия и редкости",gear="Инструменты и экипировка",decor="Декор и строительство",other="Прочее",cold="Еда и семена",raw="Сырые продукты",meal="Готовая еда",seed="Семена",auto="Свободный сундук"}
local function set(s) local t={};for n in s:gmatch("%S+") do t[n]=true end;return t end
local groups={
 wood=set("log charcoal boards driftwood_log cutreeds"),
 gold=set("goldnugget"),
 gems=set("redgem bluegem purplegem orangegem yellowgem greengem opalpreciousgem"),
 mineral=set("rocks flint nitre marble moonrocknugget thulecite thulecite_pieces cutstone saltrock moonglass fossil_piece"),
 pantry=set("mandrake tallbirdegg"),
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
 for _,k in ipairs({"magic","gold","gems","mineral","pantry","wood","plants","monster","craft","decor"}) do if groups[k][n] then return k end end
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
 return essential[e.prefab] or tag(e,"irreplaceable") or tag(e,"heavy") or tag(e,"smallcreature") or tag(e,"bundle") or tag(e,"backpack") or tag(e,"bundle_container") or (ii and ii.CanGoInContainer and not ii:CanGoInContainer()) or (ii and ii.CanOnlyGoInPocket and ii:CanOnlyGoInPocket()) or (ii and ii.CanOnlyGoInPocketOrPocketContainers and ii:CanOnlyGoInPocketOrPocketContainers()) or (e.replica and e.replica.container) or false
end
local function perish(e)
 return tag(e,"fresh") or tag(e,"stale") or tag(e,"spoiled")
end
local function coldAllowed(e,kind)
 if not e then return false end
 if kind=="box" then return true end
 if kind=="cold" then
  if tag(e,"icebox_valid") or tag(e,"inventoryitemtemperature") then return true end
  if not perish(e) or tag(e,"smallcreature") then return false end
  for _,v in pairs(FOODTYPE or {"MEAT","VEGGIE","INSECT","SEEDS","GENERIC","GOODIES","RAW","BURNT","ROUGHAGE","MONSTER"}) do if tag(e,"edible_"..v) then return true end end
  return false
 end
 if kind=="salt" then
  return tag(e,"saltbox_valid") or (perish(e) and tag(e,"cookable") and not tag(e,"deployable") and not tag(e,"smallcreature") and e.replica and not e.replica.health) or false
 end
 return false
end
local function storageCategory(e)
 local cat=category(e)
 if cat=="seed" and not coldAllowed(e,"cold") then return "seed" end
 if (cat=="raw" or cat=="meal") and not coldAllowed(e,"cold") and not coldAllowed(e,"salt") then return "pantry" end
 return cat
end
local function isMineral(cat) return cat=="gold" or cat=="gems" or cat=="mineral" end
local function matches(role,cat,kind)
 if kind=="salt" then return cat=="raw" end
 if kind=="cold" then return (cat=="raw" or cat=="meal" or cat=="seed") and (role=="cold" or role==cat) end
 if cat=="raw" or cat=="meal" then return role=="pantry" or role=="auto" end
 return role==cat or role=="auto" or (role=="stone" and isMineral(cat)) or (role=="pantry" and cat=="seed")
end
local function rank(role,cat,kind)
 if not matches(role,cat,kind) then return -1 end
 if kind=="salt" then return 160 end
 if kind=="cold" then return role==cat and 150 or 140 end
 if role==cat then return 120 end
 if role=="stone" then return 80 end
 if role=="pantry" then return (cat=="raw" or cat=="meal") and 15 or 70 end
 if role=="auto" and (cat=="raw" or cat=="meal") then return 10 end
 return 20
end
-- Keep user locks and existing useful assignments. Split minerals only where there is
-- enough demand (>= 2 occupied stack slots) and an unlocked spare chest.
local function assign(records,extra)
 local claimed,cold,free,totals,boxes={},{},{},{},{}
 for _,r in ipairs(records) do
  if r.kind=="box" then
   boxes[#boxes+1]=r
   -- Only recycle verified empty, unlocked boxes. Unknown or occupied boxes keep their roles.
   if not r.locked and r.scanned and r.free and r.counts and next(r.counts)==nil and r.role~="stone" then r.role="auto" end
   if r.role and r.role~="auto" then claimed[r.role]=true end
   if not r.locked and (not r.role or r.role=="auto") then free[#free+1]=r end
  elseif r.kind=="cold" then cold[#cold+1]=r
  elseif r.kind=="salt" then r.role="raw" end
  for k,n in pairs(r.counts or {}) do totals[k]=(totals[k] or 0)+n end
 end
 for k,n in pairs(extra or {}) do totals[k]=(totals[k] or 0)+n end
 local coldroles={"raw","meal","seed"};local used={}
 for _,r in ipairs(cold) do if r.role~="cold" and r.role then used[r.role]=true end end
 if #cold>=3 then
  for _,r in ipairs(cold) do if not r.locked and (r.role=="cold" or not r.role) then
   local best,score
   for _,k in ipairs(coldroles) do if not used[k] and (totals[k] or 0)>0 then local n=(r.counts and r.counts[k]) or 0;if not score or n>score then best,score=k,n end end end
   if best then r.role=best;used[best]=true end
  end end
 elseif #cold==2 then
  local first,second=cold[1],cold[2]
  if first.role=="cold" and second.role=="cold" and not first.locked and not second.locked then
   local a=(first.counts and first.counts.seed) or 0;local b=(second.counts and second.counts.seed) or 0
   if (totals.seed or 0)>0 then if a>=b then first.role="seed" else second.role="seed" end end
  end
 end
 for _,r in ipairs(cold) do r.role=r.role or "cold" end
 local function takeFree(k)
  local best,score
  for i,r in ipairs(free) do
   local own=r.counts and r.counts[k] or 0;if k=="stone" then own=0;for _,v in ipairs({"gold","gems","mineral"}) do own=own+(r.counts and r.counts[v] or 0) end end;local occupied=0
   for _,n in pairs(r.counts or {}) do occupied=occupied+n end
   local v=own*20-occupied
   if not score or v>score then best,score=i,v end
  end
  if not best then return false end
  local r=table.remove(free,best);r.role=k;claimed[k]=true;return true
 end
 -- First preserve a common mineral chest if there isn't one already.
 local mineralCount=(totals.gold or 0)+(totals.gems or 0)+(totals.mineral or 0)
 if mineralCount>0 and not claimed.stone and #free>1 then takeFree("stone") end
 local demanded={}
 for _,k in ipairs({"gold","gems","mineral"}) do
  if (totals[k] or 0)>=2 and not claimed[k] then demanded[#demanded+1]=k end
 end
 table.sort(demanded,function(a,b) if a==b then return false end;if claimed.stone and (a=="mineral" or b=="mineral") then return b=="mineral" end;if totals[a]==totals[b] then return a<b end;return totals[a]>totals[b] end)
 -- The common mineral chest is the fallback for overflow. Preserve general storage
 -- when there is any other observed demand; otherwise the spare can specialize.
 local otherDemand=false;for k,n in pairs(totals) do if n>0 and not isMineral(k) and k~="raw" and k~="meal" and k~="seed" and not claimed[k] then otherDemand=true end end
 for _,k in ipairs(demanded) do if #free>(otherDemand and 1 or 0) then takeFree(k) end end
 -- Allocate remaining categories by observed volume, not arbitrary name order.
 local rest={}
 for _,k in ipairs(roles) do
  if not isMineral(k) and k~="stone" and (totals[k] or 0)>0 and not claimed[k] then rest[#rest+1]=k end
 end
 table.sort(rest,function(a,b) if totals[a]==totals[b] then return a<b end;return totals[a]>totals[b] end)
 for _,k in ipairs(rest) do if #free>1 then takeFree(k) end end
 for _,r in ipairs(free) do r.role="auto" end
end
local function stack(e)
 local s=e and e.replica and e.replica.stackable
 return s and s:StackSize() or 1
end
local function maxstack(e)
 local s=e and e.replica and e.replica.stackable
 if not s then return 1 end
 local n=s.MaxSize and s:MaxSize()
 if type(n)=="number" and n>=1 and n<math.huge then return n end
 local original=s.OriginalMaxSize and s:OriginalMaxSize()
 return type(original)=="number" and original>=1 and original or math.max(1,stack(e))
end
local function transferCount(e,room,wanted)
 return math.max(0,math.floor(math.min(stack(e),room,wanted or stack(e))))
end
local function valid(e) return e and e.IsValid and e:IsValid() end
local function capacity(c,e,emptyonly)
 if not valid(e) or not c or not c.GetNumSlots or not c.CanTakeItemInSlot or not c.GetItemInSlot then return 0 end
 if c.IsReadOnlyContainer and c:IsReadOnlyContainer() then return 0 end
 local accepts=not c.AcceptsStacks or c:AcceptsStacks()
 local okInfinite,infinite=pcall(function() return c.IsInfiniteStackSize and c:IsInfiniteStackSize() end)
 infinite=okInfinite and infinite==true
 local room=0
 for slot=1,c:GetNumSlots() do
  local ok,accept=pcall(c.CanTakeItemInSlot,c,e,slot)
  if ok and accept then
   local x=c:GetItemInSlot(slot)
   if not x then room=room+(accepts and (infinite and math.max(stack(e),maxstack(e)) or math.max(1,maxstack(e))) or 1)
   elseif accepts and not emptyonly and valid(x) and x.prefab==e.prefab then
    local st=x.replica and x.replica.stackable
    if st and st.CanStackWith and st:CanStackWith(e) then room=room+(infinite and stack(e) or math.max(0,st:MaxSize()-st:StackSize())) end
   end
  end
 end
 return room
end
local function mergeRoom(c,e)
 if not c or not valid(e) or not c.GetItems then return 0 end
 if c.IsReadOnlyContainer and c:IsReadOnlyContainer() then return 0 end
 if c.AcceptsStacks and not c:AcceptsStacks() then return 0 end
 local inf=c.IsInfiniteStackSize and c:IsInfiniteStackSize()
 local n=0
 for slot,v in pairs(c:GetItems() or {}) do
  if type(slot)=="number" and valid(v) and v.prefab==e.prefab then
   local st=v.replica and v.replica.stackable
   local ok,accept=pcall(c.CanTakeItemInSlot,c,e,slot)
   if ok and accept and st and st.CanStackWith and st:CanStackWith(e) then
    n=n+(inf and stack(e) or math.max(0,st:MaxSize()-st:StackSize()))
   end
  end
 end
 return n
end
local function allowance(e,total,keep)
 if protected(e) then return 0 end
 local cat=storageCategory(e);if cat=="gear" or (cat=="other" and keep) then return 0 end
 local n=reserve[e.prefab] or (category(e)=="meal" and 3 or 0)
 if not keep then n=0 end
 return math.max(0,math.min(stack(e),total-n))
end
return function(on)
 if on=="test" then return {category=storageCategory,matches=matches,rank=rank,coldAllowed=coldAllowed,assign=assign,allowance=allowance,capacity=capacity,mergeRoom=mergeRoom,transferCount=transferCount,labels=labels} end
 local p=assert(ThePlayer,"Войди в мир")
 local old=p._mqstore
 if old and old.close then old.close() end
 p._mqstore=nil;p._mq4store=nil
 if not on then return end
 local W=require("widgets/widget");local B=require("widgets/imagebutton");local T=require("widgets/text");local I=require("widgets/image")
 local S={records={},keep=true,auto=false,active=false,loaded=false,away=false,done=0,skipped=0}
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
  local out={};if not stage or type(stage.baseline)~="table" then return out end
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
  if not valid(e) then return true end
  local c=e.components and e.components.container
  if c and c.IsOpenedByOthers then return c:IsOpenedByOthers(p) end
  local rc=e.replica and e.replica.container
  if rc and rc.IsOpenedByOthers then local ok,v=pcall(rc.IsOpenedByOthers,rc,p);return ok and v==true end
  return false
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
 local function contextNear(x,z,radius)
  if not S.loaded then return false end
  local candidates=nearby(x,z,radius)
  if #S.records==0 then return #candidates>0 end
  local registered={};for _,r in ipairs(S.records) do registered[r.id]=true end
  for _,r in ipairs(candidates) do if registered[r.id] then return true end end
  return false
 end
 local storekey
 if TheNet.GetSessionIdentifier then
  local yes,id=pcall(TheNet.GetSessionIdentifier,TheNet)
  if yes and type(id)=="string" and #id>0 then storekey="mq200_store_"..id:gsub("[^%w_]","_")..(TheWorld:HasTag("cave") and "_cave" or "_surface") end
 end
 local saving,saveAgain=false,false
 local function save()
  if saving then saveAgain=true;return end
  if not S.loaded or not S.ax then return end
  if not storekey then S.saveError=true;log("Нет идентификатора мира: схема только на текущий сеанс");return end
  local out={string.format("%.3f|%.3f|%s|%s",S.ax,S.az,S.keep and "1" or "0",S.auto and "1" or "0")}
  for _,r in ipairs(S.records) do out[#out+1]=r.id.."|"..r.kind.."|"..(r.role or "auto").."|"..(r.locked and "1" or "0") end
  saving=true;S.saving=true
  local function finished(ok)
   saving=false;S.saving=false;if not live() then return end
   if ok==false then S.saveError=true;log("Не удалось сохранить схему") else S.saveError=nil end
   if saveAgain then saveAgain=false;save() end
  end
  local ok=pcall(TheSim.SetPersistentString,TheSim,storekey,table.concat(out,"\n"),false,finished)
  if not ok then finished(false) end
 end
 if storekey then
  TheSim:GetPersistentString(storekey,function(ok,data)
   if not live() then return end
   if ok and type(data)=="string" then
    local x,z,keep,auto=data:match("^([%-%d%.]+)|([%-%d%.]+)|([01])|([01])")
    if tonumber(x) and tonumber(z) then
     S.ax,S.az=tonumber(x),tonumber(z);S.keep=keep=="1";S.auto=auto=="1"
     local seen={}
     for row in data:gmatch("[^\n]+") do local id,kind,role,locked=row:match("^([^|]+)|([%w]+)|([%w]+)|([01])$")
      if not id then id,kind,role=row:match("^([^|]+)|([%w]+)|([%w]+)$") end
      if id and (kind=="box" or kind=="cold" or kind=="salt") and labels[role] and not seen[id] and #S.records<24 then
       seen[id]=true;S.records[#S.records+1]={id=id,kind=kind,role=role,locked=locked=="1"}
      end
     end
    end
   end
   S.loaded=true
  end)
 else S.loaded=true end
 local root=p.HUD:AddChild(W("WarehouseAnchor"));S.root=root
 root:SetHAnchor(ANCHOR_LEFT);root:SetVAnchor(ANCHOR_BOTTOM);root:SetPosition(0,0,0)
 local w=root:AddChild(W("Warehouse"));w:SetPosition(435,250,0);w.MW_bs=.84;w:SetScale(.84,.84,.84);p._mq4store=w
 
 local function txt(parent,x,y,n,s,width)
  local t=parent:AddChild(T(CHATFONT or UIFONT,n,s));t:SetPosition(x,y,0);t:SetColour(1,.96,.91,1);t:SetClickable(false)
  if width then
   local raw=t.SetString;local last
   function t:SetString(v)
    v=tostring(v or "");if v==last then return end;last=v
    if self.ResetRegionSize then self:ResetRegionSize() end;self:SetSize(n);raw(self,v)
    local a=self:GetRegionSize();local size=n
    while type(a)=="number" and a>width and size>18 do size=size-1;self:SetSize(size);a=self:GetRegionSize() end
    self:SetRegionSize(width,n+9);self:SetHAlign(ANCHOR_MIDDLE)
   end;t:SetString(s)
  end
  return t
 end
 local marks={};local markroot;local untilMarks=0;local markedId
 local shortlabels={wood="Дерево",stone="Минералы",gold="Золото",gems="Самоцветы",mineral="Камень / руда",pantry="Долгое хранение",plants="Растения",monster="Добыча",craft="Крафт",magic="Магия",gear="Экипировка",decor="Строительство",other="Прочее",cold="Еда / семена",raw="Сырые продукты",meal="Готовая еда",seed="Семена",auto="Свободно"}
 local function clearMarks()
  for id,m in pairs(marks) do if m and m.inst and m.inst:IsValid() then m:Kill() end;marks[id]=nil end
 end
 local function showMarks(id)
  if not p.HUD.controls then log("Метки недоступны");return end
  markedId=id;untilMarks=GetTime()+12
 end
 local function updateMarks(now)
  if now>=untilMarks or not hud() or S.active then if next(marks) then clearMarks() end;return end
  local controls=p.HUD.controls
  if not controls or not controls.GetWorldPosition or not controls.GetScale or not TheSim.GetScreenPos or not TheSim.GetScreenSize then return end
  local origin=controls:GetWorldPosition();local scale=controls:GetScale();local sw,sh=TheSim:GetScreenSize()
  if not origin or not scale or not scale.x or not scale.y or scale.x==0 or scale.y==0 then return end
  if not markroot then markroot=controls:AddChild(W("WarehouseLabels"));markroot:SetPosition(0,0,0);markroot:SetClickable(false) end
  local shown={}
  for _,r in ipairs(findRecords()) do
   if (not markedId or markedId==r.id) and p:GetDistanceSqToInst(r.e)<=144 then
    local x,y,z=r.e.Transform:GetWorldPosition();local sx,sy=TheSim:GetScreenPos(x,y+2,z)
    if type(sx)=="number" and type(sy)=="number" and sx>60 and sy>30 and sx<sw-60 and sy<sh-35 then
     local m=marks[r.id]
     if not m then
      m=markroot:AddChild(W("StorageLabel"));m:SetClickable(false)
      local bg=m:AddChild(I("images/global.xml","square.tex"));bg:ScaleToSize(170,32);bg:SetTint(.06,.09,.10,.9);bg:SetClickable(false)
      m.label=txt(m,0,0,23,"",162);marks[r.id]=m
     end
     m.label:SetString(shortlabels[r.role] or r.role);m:SetPosition((sx-origin.x)/scale.x,(sy-origin.y)/scale.y,0);m:Show();shown[r.id]=true
    end
   end
  end
  for id,m in pairs(marks) do if not shown[id] then m:Hide() end end
 end
 local status=txt(w,0,-39,23,"Склад",200)
 local function updateStatus()
  local text=not S.loaded and "Загрузка…" or S.active and (S.stopRequested and "Остановка…" or S.phase=="scan" and ("Поиск "..math.min(S.index or 1,#(S.work or {})).."/"..#(S.work or {})) or ("Стоп · "..S.done)) or #S.records==0 and "Настрой склад" or (S.last and GetTime()<(S.noticeUntil or 0)) and (S.last:find("Ошибка",1,true) and "Ошибка" or S.last:find("останов",1,true) and "Остановлено" or S.last:find("Перенесено",1,true) and "Готово" or S.last) or ("Склад · "..#S.records)
  status:SetString(text)
 end
 local function notice(m) S.last=m;S.noticeUntil=GetTime()+8;updateStatus() end
 local stop,start,menu,setup,requestStop
 local b=w:AddChild(B("images/hud.xml","equip_slot.tex","equip_slot.tex","equip_slot.tex"))
 b:SetPosition(0,0,0);b.scale_on_focus=false;b.move_on_click=false
 if b.ForceImageSize then b:ForceImageSize(60,60) else b.size_x=60;b.size_y=60;b.image:ScaleToSize(60,60) end
 if b.SetFocusScale then b:SetFocusScale(1,1,1) end
 local bind=rawget(_G,"MQ4_ICON_BIND");if bind then bind(b,"treasurechest",0,0,46) end
 local run={SetString=function(_,v)
  updateStatus()
  local tint=rawget(_G,"MQ50_SLOT_STATE");if tint then tint(b,S.active) end
 end}
 b:SetOnClick(function() if hud() then local ok,e=pcall(function() if S.active then requestStop() else menu() end end);if not ok then log(tostring(e));if stop then stop("Ошибка • журнал") end end end end)
 local restore=rawget(_G,"MQ4_HUD_RESTORE");if restore then pcall(restore,p,"_mq4store",w) end
 local function popup(title,body,options)
  local native=rawget(_G,"MQ50_OPTIONS");if native then return native(title,body,options,hud) end
  local P=require("screens/redux/popupdialog");local buttons={}
  for _,r in ipairs(options) do local fn=r[2];buttons[#buttons+1]={text=r[1],cb=function() TheFrontEnd:PopScreen();if hud() then local ok,e=pcall(fn);if not ok then log(tostring(e));stop("Ошибка • журнал") end end end} end
  buttons[#buttons+1]={text="Назад",cb=function() TheFrontEnd:PopScreen() end}
  TheFrontEnd:PushScreen(P(title,body,buttons,230,"bigger","dark_wide"))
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
  local carried=S.stage and ((S.stage.left or 0)>0 or (S.pending and S.pending.kind=="take"))
  if S.pending and S.pending.kind~="open" then S.uncertainUntil=GetTime()+8 end
  S.active=false;S.stopRequested=nil;S.pending=nil;S.mode=nil;S.phase=nil;S.stage=nil;S.work=nil;S.index=nil;S.route=nil;S.opened=nil;S.autoWait=nil
  if carried then m=(m or "Остановлено").." • остаток в сумке" end
  run:SetString(#S.records==0 and "Настроить" or "Разгрузить");notice(m or "Остановлено");log(m or "Остановлено")
 end
 requestStop=function()
  if not S.active then return end
  if S.pending and S.pending.kind~="open" then S.stopRequested=true;notice("Ожидаю завершение переноса") else stop("Остановлено") end
 end
 S.close=function()
  if S.task then S.task:Cancel();S.task=nil end
  S.active=false;S.pending=nil;clearMarks()
  if markroot and markroot.inst and markroot.inst:IsValid() then markroot:Kill() end
  if root and root.inst and root.inst:IsValid() then root:Kill() end
 end
 local function snapshot(r)
  if not usable(r.e) or not opened(r.e) then return false end
  local c=r.e.replica.container;local items={};local count={};local slots=0
  for slot,e in pairs(c:GetItems() or {}) do if type(slot)=="number" and valid(e) then
   local cat=storageCategory(e);count[cat]=(count[cat] or 0)+1;slots=slots+1
   items[#items+1]={n=e.prefab,cat=cat,nstack=stack(e),max=maxstack(e),slot=slot,protected=protected(e) and true or false}
  end end
  table.sort(items,function(a,b) if a.nstack~=b.nstack then return a.nstack>b.nstack end;return a.slot<b.slot end)
  local ok,inf=pcall(function() return c.IsInfiniteStackSize and c:IsInfiniteStackSize() end)
  r.infinite=ok and inf==true;r.items=items;r.counts=count;r.free=math.max(0,c:GetNumSlots()-slots);r.scanned=true;return true
 end
 local function allowed(r,e)
  if not usable(r.e) or not valid(e) or other(r.e) or not coldAllowed(e,r.kind) then return false end
  local c=r.e.replica.container
  if c.IsReadOnlyContainer and c:IsReadOnlyContainer() then return false end
  -- The replica's itemtestfn works even before opening the container.
  if not c.CanTakeItemInSlot then return false end
  local yes,ok=pcall(c.CanTakeItemInSlot,c,e)
  if yes and ok then return true end
  -- A few client ports require a slot argument even for the general item test.
  for slot=1,c:GetNumSlots() do local validSlot,accept=pcall(c.CanTakeItemInSlot,c,e,slot);if validSlot and accept then return true end end
  return false
 end
 local function route(cat,e,source,mergeOnly)
  if not valid(e) then return nil end
  local n=e.prefab;local candidates={}
  local sourceRank=source and rank(source.role,cat,source.kind) or -1
  for _,r in ipairs(S.work or {}) do
   local key=r.id..":"..n;local priority=rank(r.role,cat,r.kind)
   if r~=source and usable(r.e) and opened(r.e) and not other(r.e) and not busy(r.e.replica.container) and r.routeScan~=S.routeScan then snapshot(r);r.routeScan=S.routeScan end
   if r~=source and priority>=0 and not S.badOpen[r.id] and not S.bad[key] and not S.reject[key] and allowed(r,e) and (r.scanned or S.phase=="deposit") then
    local same,room,stackroom=0,r.free or 0,0
    for _,v in ipairs(r.items or {}) do if v.n==n then same=same+1;stackroom=stackroom+(r.infinite and math.max(1,stack(e)) or math.max(0,v.max-v.nstack)) end end
    room=room+stackroom
    local isopen=opened(r.e)
    if isopen and not busy(r.e.replica.container) then room=capacity(r.e.replica.container,e,false) end
    local score=priority*10+(same>0 and 30 or 0)+(room>0 and 10 or 0)+(isopen and 45 or 0)+(S.route==r and 35 or 0)
    local improves=not source or sourceRank<0 or priority>sourceRank
    local merge=mergeOnly and source and priority>=sourceRank and r.id<source.id and stackroom>0
    if ((not r.scanned and not isopen) or room>0) and ((not mergeOnly and improves) or merge) then candidates[#candidates+1]={r=r,score=score} end
   end
  end
  table.sort(candidates,function(a,b) if a.score~=b.score then return a.score>b.score end;return a.r.id<b.r.id end)
  return candidates[1] and candidates[1].r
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
 local function moved(src,slot,e,dest,count,kind,r,now,from)
  local target=dest==p and inventory() or usable(dest) and dest.replica.container
  if (kind=="take" and (not opened(r.e) or other(r.e))) or ((kind=="put" or kind=="direct") and (not opened(dest) or other(dest))) or (kind=="direct" and (not from or not opened(from.e) or other(from.e))) then return false end
  if not target or (not src.MoveItemFromCountOfSlot and not src.MoveItemFromAllOfSlot) or busy(src) or busy(target) or src:GetItemInSlot(slot)~=e or not valid(e) or protected(e) or count<1 or (src.IsReadOnlyContainer and src:IsReadOnlyContainer()) or (target.IsReadOnlyContainer and target:IsReadOnlyContainer()) then return false end
  local before=total(e.prefab);local sc=0
  if kind=="take" then
   if not S.stage then return false end
   if not S.stage.baseline then S.stage.baseline=personalSnapshot(e.prefab) end
  end
  if kind=="take" or kind=="direct" then for _,v in pairs(src:GetItems() or {}) do if valid(v) and v.prefab==e.prefab then sc=sc+stack(v) end end end
  local dc=dest==p and before or 0
  if dest~=p then for _,v in pairs(target:GetItems() or {}) do if valid(v) and v.prefab==e.prefab then dc=dc+stack(v) end end end
  -- Prefer the actual whole-slot RPC. Oversized stacks can be clamped by the game;
  -- confirmation below accepts a partial move and plans the remainder.
  local whole=count>=stack(e) and type(src.MoveItemFromAllOfSlot)=="function"
  if not whole and type(src.MoveItemFromCountOfSlot)~="function" then return false end
  S.pending={kind=kind,r=r,from=from,n=e.prefab,count=count,before=before,dc=dc,sc=sc,deadline=now+8,at=now+.10,src=src,slot=slot,dest=dest}
  S.lastWork=now
  local sent,err
  if whole then sent,err=pcall(src.MoveItemFromAllOfSlot,src,slot,dest)
  else sent,err=pcall(src.MoveItemFromCountOfSlot,src,slot,dest,count) end
  if not sent then log("Ошибка переноса: "..tostring(err)) end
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
  if not c or (q.dest~=p and not opened(q.dest)) or (q.kind=="take" and not opened(q.r.e)) or (q.kind=="direct" and (not q.from or not opened(q.from.e))) then
   if now>=q.deadline then stop("Перенос прерван • проверь вещи") end
   return true
  end
  local inv=inventory();local overflow=inv and inv.GetOverflowContainer and inv:GetOverflowContainer()
  if inv and not busy(inv) and not busy(overflow) and not busy(q.src) and not busy(c) then
   local after=total(q.n);local diff=q.kind=="take" and after-q.before or q.before-after
   local destCount=0
   if q.dest~=p then for _,v in pairs(c:GetItems() or {}) do if valid(v) and v.prefab==q.n then destCount=destCount+stack(v) end end end
   local sourceCount=0
   if q.kind=="take" or q.kind=="direct" then for _,v in pairs(q.src:GetItems() or {}) do if valid(v) and v.prefab==q.n then sourceCount=sourceCount+stack(v) end end end
   if q.kind=="direct" then diff=q.sc-sourceCount end
   if diff>0 and diff<=q.count and ((q.kind=="take" and q.sc-sourceCount==diff) or (q.kind=="put" and destCount-q.dc==diff) or (q.kind=="direct" and after==q.before and destCount-q.dc==diff)) then
    S.pending=nil;S.lastWork=now
    if q.kind=="put" then S.noRoom={} end
    if q.kind=="take" then
     if not S.stage then stop("Перенос подтверждён • проверь сумку");return true end
     S.stage.left=(S.stage.left or 0)+diff;S.stage.takes=(S.stage.takes or 0)+1;snapshot(q.r)
     for key in pairs(S.bad) do if key:sub(1,#q.r.id+1)==q.r.id..":" then S.bad[key]=nil end end
     local found=0;for _,row in ipairs(stageRows(S.stage)) do found=found+row.added end
     if found~=S.stage.left then stop("Стопки изменились • остаток в сумке");return true end
    elseif q.kind=="direct" then
     S.done=S.done+diff;S.transfers=S.transfers+1;snapshot(q.r);snapshot(q.from)
     for key in pairs(S.bad) do if key:sub(1,#q.from.id+1)==q.from.id..":" then S.bad[key]=nil end end
    else
     local returning=S.stage and S.stage.returning
     if not returning then S.done=S.done+diff;S.transfers=S.transfers+1 end;snapshot(q.r)
     -- Flexible boxes remain flexible; only the scan planner assigns roles.
     if S.stage then S.stage.left=S.stage.left-diff;if S.stage.left<=0 then if returning then S.skipped=S.skipped+1 end;S.stage=nil;S.route=nil end end
    end
    notice("Перенесено: "..S.done.." · стопок: "..S.transfers);return true
   end
  end
  if now>=q.deadline then
   -- Skip only if both inventory and container counts are demonstrably unchanged.
   if other(q.r.e) or (q.from and other(q.from.e)) then stop("Контейнер занят • проверь вещи");return true end
   if inv and not busy(inv) and not busy(overflow) and not busy(q.src) and not busy(c) then
    local after=total(q.n);local observed=0;local side=q.kind=="take" and q.src or c
    for _,v in pairs(side:GetItems() or {}) do if valid(v) and v.prefab==q.n then observed=observed+stack(v) end end
    local unchanged=true
    if q.kind=="direct" then local n=0;for _,v in pairs(q.src:GetItems() or {}) do if valid(v) and v.prefab==q.n then n=n+stack(v) end end;unchanged=n==q.sc end
    if unchanged and after==q.before and observed==(q.kind=="take" and q.sc or q.dc) then
     local key=q.r.id..(q.kind=="take" and ":take:" or ":")..q.n
     if q.kind=="direct" then S.directReject[q.from.id..">"..q.r.id..":"..q.n]=true else S.reject[key]=true end
     S.pending=nil;S.route=nil;S.skipped=S.skipped+1;S.lastWork=now
     if q.kind=="take" then if S.stage and S.stage.left>0 then S.stage.collecting=false else S.stage=nil end end
     notice("Пропуск: "..name(q.n));return true
    end
   end
   stop("Нет подтверждения • вещи проверь");return true
  end
  return true
 end
 local function deposit(now)
  local stage=S.stage
  local row,cat,count,r
  if not inventory() then stop("Инвентарь недоступен");return end
  if stage then
   local added=stageRows(stage);row=added[1];cat=stage.cat
   local sum=0;for _,v in ipairs(added) do sum=sum+v.added end
   if not row or sum~=stage.left then stop("Стопки изменились • проверь сумку");return end
   count=math.min(stage.left,row.added)
   r=S.route
   if r and (S.badOpen[r.id] or S.bad[r.id..":"..stage.n] or S.reject[r.id..":"..stage.n] or not allowed(r,row.e)) then r=nil;S.route=nil end
   r=r or (not stage.returning and route(cat,row.e,stage.source,stage.mergeOnly))
   if not r then
    local source=stage.source;local key=source.id..":"..stage.n
    if not S.badOpen[source.id] and not S.bad[key] and not S.reject[key] and allowed(source,row.e) then
     stage.returning=true;S.reject[source.id..":take:"..stage.n]=true;r=source;S.route=source
    end
   end
  else
   local rows=invrows();local totals={}
   for _,v in ipairs(rows) do local n=v.e.prefab;totals[n]=(totals[n] or 0)+stack(v.e) end
   local plans,groups={},{}
   for _,v in ipairs(rows) do
    local n=allowance(v.e,totals[v.e.prefab],S.keep);local k=storageCategory(v.e)
    if n>0 then
     local hit=route(k,v.e)
     if hit then
      local q={row=v,cat=k,count=n,r=hit};plans[#plans+1]=q
      groups[hit]=(groups[hit] or 0)+n
     end
    end
   end
   local best,score
   for _,q in ipairs(plans) do
    local v=math.min(10000,groups[q.r])*2+(opened(q.r.e) and 30000 or 0)+(S.route==q.r and 20000 or 0)+math.min(1000,q.count)
    if not score or v>score then best,score=q,v end
   end
   if best then row,cat,count,r=best.row,best.cat,best.count,best.r end
  end
  if not row or not r then
   if stage then stop("Нет места • остаток в сумке");return end
   if S.initial then S.phase="sort";S.index=1;return end
   local left,totals=0,{};local rows=invrows()
   for _,v in ipairs(rows) do local n=v.e.prefab;totals[n]=(totals[n] or 0)+stack(v.e) end
   for _,v in ipairs(rows) do if allowance(v.e,totals[v.e.prefab],S.keep)>0 then left=left+1 end end
   stop((S.mode=="all" and "Полный порядок: " or "Разгрузка: ")..S.done..(left>0 and (" • осталось стопок: "..left) or " • готово"));return
  end
  if S.badOpen[r.id] then S.bad[r.id..":"..row.e.prefab]=true;S.route=nil;return end
  local yes=requestOpen(r,now)
  if yes==false then S.badOpen[r.id]=true;S.bad[r.id..":"..row.e.prefab]=true;S.route=nil;return elseif not yes then return end
  local c=r.e.replica.container
  if not opened(r.e) or other(r.e) or (c.IsReadOnlyContainer and c:IsReadOnlyContainer()) then S.bad[r.id..":"..row.e.prefab]=true;S.route=nil;return end
  if (not (stage and stage.returning and r==stage.source) and not matches(r.role,cat,r.kind)) or not allowed(r,row.e) then S.reject[r.id..":"..row.e.prefab]=true;S.route=nil;S.skipped=S.skipped+1;return end
  local room=capacity(c,row.e);count=transferCount(row.e,room,count)
  if stage and stage.mergeOnly and not stage.returning then
   count=math.min(count,mergeRoom(c,row.e))
  end
  if count<=0 then S.bad[r.id..":"..row.e.prefab]=true;S.route=nil;S.skipped=S.skipped+1;snapshot(r);return end
  if not idle(p.components.playercontroller) then return end
  S.depositCat=cat;S.route=r
  if not moved(row.c,row.slot,row.e,r.e,count,"put",r,now) and not busy(row.c) and not busy(c) then S.bad[r.id..":"..row.e.prefab]=true;S.route=nil;S.skipped=S.skipped+1 end
 end
 local function sort(now)
  if S.stage then
   local st=S.stage;local source=st.source;local target=S.route
   if st.collecting and not st.returning and (st.takes or 0)<6 and target and usable(target.e) and not other(target.e) and not S.badOpen[target.id] and not S.reject[target.id..":"..st.n] and not opened(target.e) and opened(source.e) and not other(source.e) and not busy(source.e.replica.container) then
    local inv=inventory();local overflow=inv and inv.GetOverflowContainer and inv:GetOverflowContainer()
    if not inv or busy(inv) or busy(overflow) then return end
    local c=source.e.replica.container
    local expected=0
    for _,v in ipairs(target.items or {}) do if v.n==st.n then expected=expected+(target.infinite and 1000000 or math.max(0,v.max-v.nstack)) end end
    if not st.mergeOnly then expected=expected+(target.free or 0)*(target.infinite and 1000000 or math.max(1,st.max or 1)) end
    expected=expected-st.left
    if expected>0 then
     local slots={};for slot,e in pairs(c:GetItems() or {}) do if type(slot)=="number" and valid(e) and e.prefab==st.n and not protected(e) then slots[#slots+1]={slot=slot,e=e} end end
     table.sort(slots,function(a,b) return stack(a.e)>stack(b.e) end)
     for _,q in ipairs(slots) do
      local room=capacity(inv,q.e,false)+(overflow and capacity(overflow,q.e,false) or 0)
      local count=transferCount(q.e,room,expected)
      if count>0 then
       if not idle(p.components.playercontroller) then return end
       if moved(c,q.slot,q.e,p,count,"take",source,now) then return end
       break
      end
     end
    end
   end
   st.collecting=false;deposit(now);return
  end
  local r=S.work[S.index]
  if not r then
   if S.pass<3 and S.done>S.passStart then S.pass=S.pass+1;S.passStart=S.done;S.index=1;S.lastWork=now;S.bad={};S.noRoom={};return end
   save()
   if S.mode=="all" then S.phase="deposit";S.initial=false;S.route=nil;S.bad={};S.lastWork=now;notice("Сундуки готовы • разгрузка сумки");return end
   stop("Сортировка: "..S.done.." • переносов "..S.transfers.." • пропусков "..S.skipped);return
  end
  if not r.scanned or S.badOpen[r.id] then S.index=S.index+1;S.lastWork=now;return end
  local yes=requestOpen(r,now)
  if yes==false then S.badOpen[r.id]=true;S.skipped=S.skipped+1;S.index=S.index+1;return elseif not yes then return end
  local c=r.e.replica.container
  if not opened(r.e) or other(r.e) or (c.IsReadOnlyContainer and c:IsReadOnlyContainer()) then S.badOpen[r.id]=true;S.index=S.index+1;S.skipped=S.skipped+1;S.lastWork=now;return end
  if not snapshot(r) then S.badOpen[r.id]=true;S.index=S.index+1;S.skipped=S.skipped+1;return end
  for _,q in ipairs(r.items) do
   if not q.protected then
    local e=c:GetItemInSlot(q.slot)
    local wrong=not matches(r.role,q.cat,r.kind)
    local takeKey=r.id..":take:"..q.n
    local target=valid(e) and not S.reject[takeKey] and not S.noRoom[takeKey] and route(q.cat,e,r,false) or nil
    local mergeOnly=false
    if not target and not wrong and valid(e) and not S.reject[takeKey] and not S.noRoom[takeKey] then target=route(q.cat,e,r,true);mergeOnly=target~=nil end
    if target and valid(e) and e.prefab==q.n and not protected(e) then
     local i=inventory()
     if not i then stop("Инвентарь недоступен");return end
     -- If both boxes are open, use the normal container-to-container action.
     if not S.directReject[r.id..">"..target.id..":"..q.n] and opened(target.e) and not other(target.e) and not busy(target.e.replica.container) then
      local tc=target.e.replica.container;local room=capacity(tc,e,false)
      if mergeOnly then room=math.min(room,mergeRoom(tc,e)) end
      local count=transferCount(e,room)
      if count>0 then
       if not idle(p.components.playercontroller) then return end
       if moved(c,q.slot,e,target.e,count,"direct",target,now,r) then S.route=target;return end
       S.directReject[r.id..">"..target.id..":"..q.n]=true
      elseif count<=0 then S.bad[target.id..":"..q.n]=true;return end
     end
     local room=capacity(i,e,false)
     local overflow=i and i.GetOverflowContainer and i:GetOverflowContainer()
     if overflow and overflow~=i and not busy(overflow) then room=room+capacity(overflow,e,false) end
     if room<=0 then S.noRoom[takeKey]=true;S.skipped=S.skipped+1;return end
     if not idle(p.components.playercontroller) or busy(overflow) then return end
     local expected=(target.free or 0)*(target.infinite and 1000000 or math.max(1,maxstack(e)))
     for _,v in ipairs(target.items or {}) do if v.n==q.n then expected=expected+(target.infinite and 1000000 or math.max(0,v.max-v.nstack)) end end
     local count=transferCount(e,room,expected)
     if mergeOnly then
      local merge=0;for _,v in ipairs(target.items or {}) do if v.n==q.n then merge=merge+(target.infinite and 1000000 or math.max(0,v.max-v.nstack)) end end
      count=math.min(count,merge)
     end
     if count<=0 then S.bad[target.id..":"..q.n]=true;return end
     S.stage={n=q.n,cat=q.cat,source=r,left=0,takes=0,collecting=true,max=maxstack(e),mergeOnly=mergeOnly};S.route=target
     if not moved(c,q.slot,e,p,count,"take",r,now) then S.stage=nil;S.route=nil;if not busy(c) and not busy(i) and not busy(overflow) then S.reject[r.id..":take:"..q.n]=true;S.skipped=S.skipped+1 end end
     return
    elseif wrong then S.skipped=S.skipped+1 end
   end
  end
  S.index=S.index+1;S.lastWork=now
 end
 local function scan(now)
  local r=S.work[S.index]
  if not r then
   local extra,totals={},{};local rows=invrows()
   for _,v in ipairs(rows) do local n=v.e.prefab;totals[n]=(totals[n] or 0)+stack(v.e) end
   for _,v in ipairs(rows) do if allowance(v.e,totals[v.e.prefab],S.keep)>0 then local cat=storageCategory(v.e);extra[cat]=(extra[cat] or 0)+1 end end
   local scanned={};for _,v in ipairs(S.work) do if v.scanned and not S.badOpen[v.id] then scanned[#scanned+1]=v end end
   assign(scanned,extra);save();S.phase="sort";S.index=1;S.initial=true;notice("Категории готовы • сортировка");return
  end
  if S.badOpen[r.id] then S.index=S.index+1;return end
  local yes=requestOpen(r,now)
  if yes==false then S.badOpen[r.id]=true;S.skipped=S.skipped+1;S.index=S.index+1;return elseif not yes then return end
  if other(r.e) or not snapshot(r) then S.badOpen[r.id]=true;S.skipped=S.skipped+1 end
  S.lastWork=now;S.index=S.index+1;notice("Обследование: "..(S.index-1).."/"..#S.work)
 end
 start=function(mode)
  if not S.loaded then notice("Загрузка настроек");return end
  if not hud() or S.active then return end
  if S.uncertainUntil and GetTime()<S.uncertainUntil then notice("Проверь инвентарь • ожидаю синхронизацию");return end
  if conflict() or danger() then notice("Останови другие действия");return end
  if not idle(p.components.playercontroller) then notice("Освободи руки и остановись");return end
  if not S.ax or #S.records==0 then notice("Сначала привяжи сундуки");setup();return end
  local x,z=pos();if (x-S.ax)^2+(z-S.az)^2>12^2 then notice("Подойди к складу");return end
  local work=findRecords()
  if #work==0 then notice("Сундуки не найдены");return end
  S.work=work;S.active=true;S.mode=mode;S.initial=mode=="sort" or mode=="all";S.phase=S.initial and "scan" or "deposit";S.index=1;S.done=0;S.skipped=0;S.pass=1;S.passStart=0;S.transfers=0;S.bad={};S.reject={};S.noRoom={};S.directReject={};S.badOpen={};S.stage=nil;S.route=nil;S.pending=nil;S.lastWork=GetTime()
  for _,r in ipairs(work) do r.scanned=false;r.items=nil;r.free=nil;r.counts=nil;r.infinite=nil;r.routeScan=nil end
  run:SetString("Стоп");notice(S.initial and "Обследование склада" or "Разгрузка")
 end
 setup=function()
  if not S.loaded then notice("Загрузка настроек");return end
  local x,z=pos();local list=nearby(x,z,12);local n=math.min(#list,24)
  if n==0 then popup("Сундуки не найдены","Встань в центре своей базы. Поддерживаются сундуки, холодильники и соляные ящики в радиусе 3 тайлов.",{{"Повторить поиск",setup}});return end
  local same=S.ax and (x-S.ax)^2+(z-S.az)^2<=4
  local detail=same and "Существующие назначения сохранятся для найденных контейнеров." or #S.records>0 and "Список обновится. Назначения найденных контейнеров сохранятся; авторазгрузка выключится." or "После привязки можно назначить категории или запустить автоматическую сортировку."
  popup("Найдено: "..n.." контейнеров",detail.."\nВключай только свои или разрешённые общие сундуки. Вещи пока не перемещаются.",{
   {"Привязать найденные",function()
    local px,pz=pos();if (px-x)^2+(pz-z)^2>4 then notice("Позиция изменилась • повтори поиск");return end
    local old={};for _,r in ipairs(S.records) do old[r.id]=r end
    local records={}
    for i=1,n do local r=list[i];if usable(r.e) and key(r.e)==r.id then
     local prev=old[r.id];records[#records+1]={id=r.id,kind=r.kind,role=prev and prev.role or (r.kind=="box" and "auto" or r.kind=="salt" and "raw" or "cold"),locked=prev and prev.locked or false}
    end end
    if #records==0 then notice("Контейнеры больше недоступны");return end
    S.ax,S.az=x,z;S.records=records;S.auto=false;S.away=false;S.autoWait=nil
    save();notice("Привязано: "..#records)
    popup("Склад привязан","Сундуки сохранены. Можно сразу назначить категории и навести порядок, или вернуться в меню. Инвентарь не изменится.",{
     {"Распределить сундуки",function() start("sort") end},{"В меню склада",function() menu() end}})
   end}})
 end
 local function pickRole(r,page,index)
  local list=r.kind=="cold" and {"cold","seed","raw","meal"} or r.kind=="salt" and {"raw"} or {"auto","wood","stone","gold","gems","mineral","plants","monster","craft","magic","gear","decor","pantry","other"}
  local pages=math.ceil(#list/3);page=math.max(1,math.min(pages,page or 1))
  local options={}
  for j=(page-1)*3+1,math.min(#list,page*3) do local k=list[j];options[#options+1]={labels[k],function() r.role=k;r.locked=k~="auto";save();notice(labels[k]);menu() end} end
  if pages>1 then options[#options+1]={"Далее "..page.."/"..pages,function() pickRole(r,page%pages+1,index) end} end
  popup("Назначение сундука",labels[r.role] or r.role,options)
 end
 local function addOpened()
  if not S.ax then notice("Сначала настрой склад");return end
  if #S.records>=24 then notice("Лимит: 24 сундука");return end
  local inv=inventory()
  for k,v in pairs(inv and inv:GetOpenContainers() or {}) do
   local e=type(k)=="number" and v or k
   if usable(e) and opened(e) then
    local x,y,z=e.Transform:GetWorldPosition()
    if (x-S.ax)^2+(z-S.az)^2<=144 then
     local id=key(e);local exists=false;for _,r in ipairs(S.records) do if r.id==id then exists=true end end
     if not exists then
      local kind=types[e.prefab];local r={id=id,kind=kind,role=kind=="box" and "auto" or kind=="salt" and "raw" or "cold",e=e}
      if not busy(e.replica.container) then snapshot(r);assign({r}) end
      S.records[#S.records+1]=r;save();notice("Добавлен: "..name(e.prefab));return
     end
    end
   end
  end
  notice("Открой новый сундук склада")
 end
 local function listRoles(index)
  index=index or 1;local r=S.records[index]
  if not r then popup("Сундуки","Склад пока не настроен.",{});return end
  local available=false;for _,v in ipairs(findRecords()) do if v.id==r.id then available=true;break end end
  local kind=r.kind=="cold" and "Холодильник" or r.kind=="salt" and "Соляной ящик" or "Сундук"
  popup(kind.." "..index.."/"..#S.records,(labels[r.role] or r.role).."\n"..(available and "Контейнер доступен" or "Сейчас недоступен").." · "..(r.locked and "Категория закреплена" or "Автовыбор"),{
   {"Следующий контейнер",function() listRoles(index%#S.records+1) end},
   {"Показать в мире",function() showMarks(r.id) end},
   {"Изменить категорию",function() pickRole(r,1,index) end},{"Исключить из склада",function() popup("Исключить контейнер?","Вещи в нём останутся на месте.",{{"Исключить",function() table.remove(S.records,index);if #S.records==0 then S.auto=false end;save();notice("Сундук исключён");menu() end}}) end}})
 end
 local function containers()
  popup("Сундуки и категории","Привязано: "..#S.records.."\nВыбирай категории только если хочешь изменить автоматическое распределение.",{
   {"Список сундуков",function() listRoles(1) end},
   {"Показать метки",function() showMarks(nil) end},
   {"Добавить открытый",addOpened},
   {"Обновить список",setup}})
 end
 local function settings()
  if not S.loaded then notice("Загрузка настроек");return end
  popup("Настройки склада","Авторазгрузка при возвращении: "..(S.auto and "вкл." or "выкл.").."\nЛичный запас: "..(S.keep and "сохранять" or "разгружать").."\nЭкипировка и защищённые предметы не перемещаются.",{
   {S.auto and "Авторазгрузка: ВКЛ" or "Авторазгрузка: ВЫКЛ",function()
    if #S.records==0 then setup();return end
    S.auto=not S.auto;S.away=false;S.autoWait=nil;save();settings()
   end},
   {S.keep and "Личный запас: ВКЛ" or "Личный запас: ВЫКЛ",function() S.keep=not S.keep;save();settings() end},
   {"Сундуки и категории",containers},
   {"Главное меню склада",function() menu() end}})
 end
 menu=function()
  if S.active then requestStop();return end
  if not S.loaded then popup("Умный склад","Настройки ещё загружаются.",{});return end
  local x,z=pos();local nearbyCount=#nearby(x,z,12)
  if #S.records==0 then
   popup("Умный склад","Рядом контейнеров: "..nearbyCount.."\nПривяжи свои сундуки. Предметы не будут перемещены без отдельного запуска.",{{"Привязать сундуки",setup}});return
  end
  local present=#findRecords()
  popup("Склад · "..present.."/"..#S.records,"Авторазгрузка: "..(S.auto and "вкл." or "выкл.").."\n"..(S.saveError and "Схема не записана" or S.last or "Готов к работе"),{
   {"Разгрузить сумку",function() start("deposit") end},
   {"Упорядочить сундуки",function() popup("Сортировка сундуков","Перераспределит вещи между привязанными сундуками. Личные вещи не разгружаются.",{{"Начать",function() start("sort") end}}) end},
   {"Полный порядок",function() popup("Полный порядок","Сначала упорядочит сундуки, затем разгрузит сумку. Сохраняет личный запас по правилам склада.",{{"Начать",function() start("all") end}}) end},
   {"Настройки",settings}})
 end
 rawset(_G,"MQ200_STORE",function() if live() then menu() end end)
 rawset(_G,"MQ202_STORE_SETUP",function() if hud() and not S.active then setup() end end)
 rawset(_G,"MQ202_STORE_RUN",function() if hud() then if S.active then requestStop() elseif #S.records==0 then setup() else start("deposit") end end end)
 local nextctx=0;local lastMove=0
 S.task=p:DoPeriodicTask(.10,function()
  if not live() then S.close();return end
  local ok,e=pcall(function()
   local now=GetTime();local x,z=pos()
   updateMarks(now)
   local distance=S.ax and (x-S.ax)^2+(z-S.az)^2 or math.huge
   if now>=nextctx then
    nextctx=now+(S.active and .65 or 1.15);if not S.active then updateStatus() end;local near=contextNear(x,z,7)
    S.contextNear=near;w._mq4present=hud() and (near or S.active) or false
    if w._mq4present or rawget(_G,"MW_BP_SCREEN") then w:Show() else w:Hide() end
    if near and not S.active and (S.last=="Сундуки не найдены" or S.last=="Нет сундуков рядом" or not S.last) then notice(#S.records==0 and "Найден контейнер • настрой склад" or "Склад рядом") end
    if S.auto and S.loaded and S.ax and #S.records>0 and not S.active then
     if distance>22^2 then S.away=true;S.autoWait=nil
     elseif S.away and distance<=8^2 and near and hud() and not conflict() and not danger() and idle(p.components.playercontroller) then
      S.autoWait=S.autoWait or now
      if now-S.autoWait>=2 then S.autoWait=nil;start("deposit");if S.active then S.away=false end end
     else S.autoWait=nil end
    end
   end
   if not S.active then return end
   if S.stopRequested then
    if S.pending and S.pending.kind~="open" then pending(now);if S.pending then return end end
    if S.active then stop("Остановлено") end;return
   end
   local pc=p.components.playercontroller
   if not hud() or conflict() or danger() or distance>15^2 or (pc and (pc.directwalking or pc.dragwalking)) or (inventory() and inventory():GetActiveItem()) then
    -- Observe an already-issued transfer before stopping; never issue a new one here.
    if S.pending and S.pending.kind~="open" then pending(now);if S.pending then return end end
    if S.active then stop("Остановлено • управление игроком") end;return
   end
   if S.pending then pending(now);return end
   if not inventory() then stop("Инвентарь недоступен");return end
   if now-S.lastWork>45 then stop("Нет действий • остановлено");return end
   if not idle(pc) then return end
   S.routeScan=(S.routeScan or 0)+1
   if S.phase=="scan" then scan(now) elseif S.phase=="sort" then sort(now) else deposit(now) end
  end)
  if not ok then log(tostring(e));if S.active then stop("Ошибка • журнал") else S.last="Ошибка • журнал";S.noticeUntil=GetTime()+8;nextctx=GetTime()+3 end end
 end,0)
 w._mq4present=false;w:Hide()
end
