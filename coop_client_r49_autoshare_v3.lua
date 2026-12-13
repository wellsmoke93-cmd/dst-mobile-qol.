-- R49 Touch V2 auto-share: automatically starts the fixed server service for the host.
return function(owner,B,source)
 local ns="dst_mobile_qol_r37_coop"
 local version="r49_autoshare_v3"
 local keys={"boss","mobhp","damage","beef","mountstats","buff","fire","ride","food"}
 local names={boss="Боссы",mobhp="Здоровье существ",damage="Числа урона",beef="Бифало",mountstats="Бифало верхом",buff="Эффекты",fire="Горение",ride="Езда",food="Свойства еды"}
 local legacyProbe,legacyReady,legacyClose,legacySend=B.probe,B.ready,B.close,B.send
 local uid=owner.userid
 if type(uid)~="string" or uid=="" then if TheNet.GetUserID then local ok,v=pcall(TheNet.GetUserID,TheNet);if ok then uid=v end end end
 local serial=(tonumber(rawget(_G,"MQ197_NONCE_SERIAL")) or 0)+1;rawset(_G,"MQ197_NONCE_SERIAL",serial)
 local nonce=tostring(owner.GUID).."_"..tostring(math.floor(GetTime()*1000)).."_"..tostring(serial)
 local adminnonce=nonce.."_a"
 local guest={state="idle",parts={},last=0,mask={},lastHello=-100,suspended={}}
 B.coop=guest
 local function valid() return ThePlayer==owner and owner:IsValid() and rawget(_G,"MQ192_BRIDGE")==B end
 local function log(s) local l=rawget(_G,"MQ193_LOG");if l then l("Совместная игра",s) else print(s) end end
 local function refresh()
  local s=rawget(_G,"MW_CSS_INSTANCE");if s and s.inst and s.inst:IsValid() and s.Refresh then pcall(s.Refresh,s) end
 end
 local function popup(title,body,buttons)
  local ok,P=pcall(require,"screens/redux/popupdialog");if not ok then log(body);return end
  local list={}
  for _,v in ipairs(buttons or {}) do
   local fn=v.fn;list[#list+1]={text=v.text,cb=function() TheFrontEnd:PopScreen();if fn then fn() end end}
  end
  list[#list+1]={text="Закрыть",cb=function() TheFrontEnd:PopScreen() end}
  local shown,e=pcall(function() TheFrontEnd:PushScreen(P(title,body,list)) end);if not shown then log(tostring(e)) end
 end
 local registered=false
 if AddModRPCHandler and AddClientModRPCHandler and GetModRPC and GetClientModRPC and SendModRPCToServer then
  local ok,e=pcall(function()
   if not rawget(_G,"MQ197_SERVER_REGISTERED") then
    AddModRPCHandler(ns,"request",function(p,...) local service=rawget(_G,"MQ197_SERVICE");if service then local ok,e=pcall(service.receive,p,...);if not ok then print("QoL server: "..tostring(e)) end end end)
    rawset(_G,"MQ197_SERVER_REGISTERED",true)
   end
   if not rawget(_G,"MQ197_CLIENT_REGISTERED") then
    AddClientModRPCHandler(ns,"data",function(...) local cb=rawget(_G,"MQ197_RECEIVE");if cb then cb(...) end end)
    rawset(_G,"MQ197_CLIENT_REGISTERED",true)
   end
   assert(GetModRPC(ns,"request") and GetClientModRPC(ns,"data"))
  end);registered=ok;if not ok then log(tostring(e)) end
 end
 local function request(op,key,on)
  if not valid() or not registered then return false end
  local ok,e=pcall(SendModRPCToServer,GetModRPC(ns,"request"),op,nonce,key or "",on==true)
  if not ok then log(tostring(e)) end;return ok
 end
 local function parseMask(s)
  local m={};for k in s:gmatch("[%w_]+") do if names[k] then m[k]=true end end;return m
 end
 local function stopRevoked(old,new)
  local live=rawget(_G,"MQ4_IS_ON");local apply=rawget(_G,"MQ4_APPLY_NOW")
  if not live or not apply then return end
  for _,k in ipairs(keys) do
   if old[k] and not new[k] and live(k) then
    if k=="food" then local q=owner._mq4;if q then q.foodvalues={} end
    else pcall(apply,k,false);guest.suspended[k]=true end
   end
  end
 end
 local function guestLost(reason)
  if B.mode=="guest" then
   local old=guest.mask;guest.state=reason;B.state=reason
   if reason=="denied" then guest.mask={};stopRevoked(old,{}) end;refresh()
  else guest.state=reason;if not (legacyReady and legacyReady()) then B.state=reason;refresh() end end
 end
 local function process(n,msg)
  if n==adminnonce then
   local body=msg:match("^ADMIN|(.*)$");if not body then return end
   local mode,mask,tail=body:match("^([^|]+)|([^|]*)|(.*)$")
   if not mode then mode,mask=body:match("^([^|]+)|([^|]*)$");tail="" end
   if not mode then return end
   local info={mode=mode,mask=parseMask(mask or ""),players={}}
   for row in (tail or ""):gmatch("[^|]+") do local u,name,a,c=row:match("^([^;]+);([^;]*);([01]);([01])$");if u then info.players[#info.players+1]={uid=u,name=name,allowed=a=="1",connected=c=="1"} end end
   local before=B.admin;B.admin=info;B.adminPending=nil;B.lastAdmin=GetTime();if not before or before.mode~=mode then log("Доступ: "..mode) end;refresh();return
  end
  if msg=="DENIED" then guestLost("denied");return end
  local m=msg:match("^ACK:(.*)$")
  if m then
   if B.mode~="guest" and legacyReady and legacyReady() then return end
   local old=guest.mask;local first=B.mode~="guest" or guest.state~="ready"
   if B.mode~="guest" then
    if legacyClose then pcall(legacyClose) end
    B.mode="guest"
   end
   guest.mask=parseMask(m);guest.state="ready";B.state="ready";guest.last=GetTime()
   local changed=false;for _,k in ipairs(keys) do if old[k]~=guest.mask[k] then changed=true;break end end
   stopRevoked(old,guest.mask)
   if first and B.onready then pcall(B.onready)
   elseif changed and B.onpermissions then pcall(B.onpermissions,old,guest.mask) end
   if first or changed then refresh() end
   -- Idempotent refresh restores subscriptions if the server lost a session.
   local live=rawget(_G,"MQ4_IS_ON");local apply=rawget(_G,"MQ4_APPLY_NOW")
   if live and apply then for _,k in ipairs(keys) do if guest.mask[k] and guest.suspended[k] then guest.suspended[k]=nil;if not live(k) then local ok,e=pcall(apply,k,true);if not ok then log(k..": "..tostring(e)) end end end end end
   if live then for _,k in ipairs(keys) do if guest.mask[k] then request("sub",k,live(k)==true) end end end
   return
  end
  if B.mode=="guest" and guest.state=="ready" then
   local key=msg:match("^M5X:([^:]+):") or (msg:sub(1,4)=="M4F:" and "beef")
   if key and guest.mask[key] and B.deliver then local ok,e=pcall(B.deliver,msg);if not ok then log(tostring(e)) end end
  end
 end
 local function incoming(n,seq,index,count,part)
  if not valid() or (n~=nonce and n~=adminnonce) or type(seq)~="number" or type(index)~="number" or type(count)~="number" or index%1~=0 or count%1~=0 or count<1 or count>24 or index<1 or index>count or type(part)~="string" or #part>180 then return end
  if n==nonce then guest.last=GetTime() end
  if count==1 then process(n,part);return end
  local id=n..":"..seq;local p=guest.parts[id]
  if not p or p.count~=count then p={count=count,n=0,parts={},t=GetTime()};guest.parts[id]=p end
  if not p.parts[index] then p.parts[index]=part;p.n=p.n+1 end
  if p.n==count then guest.parts[id]=nil;process(n,table.concat(p.parts)) end
 end
 rawset(_G,"MQ197_RECEIVE",incoming)
 B.ready=function() if B.mode=="guest" then return valid() and guest.state=="ready" end;return legacyReady and legacyReady() end
 B.can=function(k) if B.mode=="guest" then return B.ready() and guest.mask[k]==true end;return B.ready() end
 B.send=function(code) if B.mode=="guest" then return false end;return legacySend and legacySend(code) or false end
 B.subscribe=function(k,on)
  if B.mode~="guest" then return false end
  if not on then guest.suspended[k]=nil;if guest.state=="ready" then request("sub",k,false) end;return true end
  return guest.mask[k] and guest.state=="ready" and request("sub",k,true) or false
 end
 B.probe=function()
  if not valid() or B.ready() then return end
  local admin=false;if TheNet.GetIsServerAdmin then local ok,v=pcall(TheNet.GetIsServerAdmin,TheNet);admin=ok and v==true end
  if B.mode~="guest" and admin and legacyProbe then B.lastLegacyProbe=GetTime();legacyProbe();return end
  if B.mode=="guest" or registered then
   if guest.state=="checking" and GetTime()-guest.lastHello<4 then return end
   guest.state="checking";guest.lastHello=GetTime();B.state="checking";request("hello");refresh()
  elseif admin and legacyProbe then legacyProbe() end
 end
 local function remote(code)
  if not valid() or type(uid)~="string" or uid=="" then return false end
  if TheWorld.ismastersim then local f,e=loadstring(code);if not f then log(e);return false end;local ok,v=pcall(f);if not ok then log(tostring(v)) end;return ok end
  if not TheNet.SendRemoteExecute then return false end
  local x,y,z=owner.Transform:GetWorldPosition();local ok,e=pcall(TheNet.SendRemoteExecute,TheNet,code,x,z);if not ok then log(tostring(e)) end;return ok
 end
 local function quoted(v) return string.format("%q",v or "") end
 local function isadmin() if not TheNet.GetIsServerAdmin then return false end;local ok,v=pcall(TheNet.GetIsServerAdmin,TheNet);return ok and v==true end
 local function hostable() return TheWorld.ismastersim or (isadmin() and B.mode~="guest" and legacyReady and legacyReady()) end
 local function command(mode,id,key,on)
  if not hostable() then log("Настройки доступны только хосту с подтверждённой связью");return false end
  if not registered then log("Mod RPC отсутствует");return false end
  local allowed={all=true,off=true,selected=true,allow=true,revoke=true,feature=true,status=true}
  if not allowed[mode] or (mode=="feature" and not names[key]) then return false end
  if (mode=="allow" or mode=="revoke") and (type(id)~="string" or #id>96 or id=="") then return false end
  if B.adminPending then log("Предыдущий запрос ещё не подтверждён");return false end
  B.adminPending=GetTime();B.stageCounter=(B.stageCounter or 0)+1;local args=quoted(uid)..","..quoted(mode)..","..quoted(id)..","..quoted(key)..","..tostring(on==true)..","..quoted(adminnonce)
  if B.admin then
   if not remote("local s=rawget(_G,'MQ197_SERVICE');if s then s.configure("..args..") end") then B.adminPending=nil;return false end;return true
  end
  -- Only host sends this fixed, pinned module; no guest request accepts source code.
  if TheWorld.ismastersim then
   local ok,e=pcall(function() local s=rawget(_G,"MQ197_SERVICE");if s and s.host~=uid then error("Сервис уже принадлежит другому хосту") end;if not s or s.version~=version then s=assert(loadstring(source))()(uid) end;s.configure(uid,mode,id,key,on,adminnonce) end)
   if not ok then log(tostring(e));B.adminPending=nil end;return ok
  end
  local stage=nonce.."_stage"..B.stageCounter;local chunks={};for i=1,#source,1400 do chunks[#chunks+1]=source:sub(i,i+1399) end
  local head="local h;for _,p in ipairs(AllPlayers or {}) do if p.userid=="..quoted(uid).." then h=p;break end end;if not h then return end;"
  local function sendpart(i)
   if not valid() or not B.adminPending or stage~=nonce.."_stage"..B.stageCounter then return end
   local code
   if i<=#chunks then
    code=head.."local t=h._mq197stage;if not t or t.id~="..quoted(stage).." then t={id="..quoted(stage)..",parts={}};h._mq197stage=t end;t.parts["..i.."]="..quoted(chunks[i])
   else
    code=head.."local t=h._mq197stage;h._mq197stage=nil;local s=rawget(_G,'MQ197_SERVICE');if s and s.host~="..quoted(uid).." then return end;if not s or s.version~="..quoted(version).." then if not t or t.id~="..quoted(stage).." then return end;for i=1,"..#chunks.." do if not t.parts[i] then return end end;local f=assert(loadstring(table.concat(t.parts)));s=f()("..quoted(uid)..") end;s.configure("..args..")"
   end
   if not remote(code) then B.adminPending=nil;return end
   if i<=#chunks then owner:DoTaskInTime(.12,function() sendpart(i+1) end) end
  end
  sendpart(1);return true
 end
 local function features(page)
  page=page or 1;local a=B.admin;if not a then command("status");popup("Совместная игра","Запрошены настройки сервера. Открой раздел снова после подтверждения.");return end
  local k=keys[page];popup("Доступ к функциям",names[k]..": "..(a.mask[k] and "разрешено" or "запрещено"),{
   {text=a.mask[k] and "Запретить" or "Разрешить",fn=function() command("feature",nil,k,not a.mask[k]) end},
   {text="Следующая",fn=function() features(page%#keys+1) end}})
 end
 local function players(page)
  local a=B.admin;page=page or 1
  if not a or #a.players==0 then command("status");popup("Игроки","Нет подтверждённого списка игроков.");return end
  page=(page-1)%#a.players+1;local v=a.players[page];popup("Игроки",v.name.."\nQoL: "..(v.connected and "подключён" or "не подключён").."\nСписок доступа: "..(v.allowed and "да" or "нет"),{
   {text=v.allowed and "Отозвать" or "Разрешить",fn=function() command(v.allowed and "revoke" or "allow",v.uid) end},
   {text="Следующий",fn=function() players(page%#a.players+1) end}})
 end
 local function access()
  popup("Режим доступа","Выбери, кому разрешены серверные показатели.",{
   {text="Всем",fn=function() command("all") end},{text="Выбранным",fn=function() command("selected") end},{text="Выключить",fn=function() command("off") end}})
 end
 local function settings()
  popup("Настройки доступа","Изменения вступают в силу после ответа сервера.",{{text="Игроки",fn=function() players() end},{text="Функции",fn=function() features() end}})
 end
 B.open=function()
  if not hostable() then
   popup("Совместная игра",B.mode=="guest" and B.ready() and "Сервер разрешил персональные показатели. Включай их в обычном меню." or "Ожидается автоматическое подключение к QoL хоста. Хост может отключить общий доступ.",{{text="Подключиться",fn=B.probe}});return
  end
  local a=B.admin;local labels={all="Все игроки",selected="Выбранные игроки",off="Выключено"}
  popup("Совместная игра",a and ("Доступ: "..(labels[a.mode] or a.mode).."\nПодключено QoL: "..(function() local n=0;for _,v in ipairs(a.players) do if v.connected then n=n+1 end end;return n end)()) or "Автоматический запуск общего доступа ко всем показателям. Ожидается ответ сервера.",{
   {text="Режим",fn=access},{text="Настройки",fn=settings},{text="Обновить",fn=function() command("status") end}})
 end
 rawset(_G,"MQ197_SHARE",command)
 rawset(_G,"MQ197_COOP",B.open)
 rawset(_G,"MQ197_STATUS",function() if hostable() then command("status") else B.probe() end end)
 B.coopTask=owner:DoPeriodicTask(1,function()
  if not valid() then if B.coopTask then B.coopTask:Cancel() end;return end
  local now=GetTime();for id,p in pairs(guest.parts) do if now-p.t>4 then guest.parts[id]=nil end end
   if registered and hostable() and not B.adminPending and now-(B.autoShareAttempt or -100)>=15 and (not B.admin or now-(B.lastAdmin or 0)>=30) then
    B.autoShareAttempt=now;command("status")
   elseif not TheWorld.ismastersim and B.mode~="guest" and isadmin() and not B.ready() and now-(B.lastLegacyProbe or -100)>=10 then
    B.probe()
   end
  if B.adminPending and now-B.adminPending>15 then B.adminPending=nil;B.admin=nil;log("Нет подтверждения настройки сервера; повтори запрос") end
  if guest.state=="checking" and now-guest.lastHello>=4 then
   guest.state="failed"
   if B.mode=="guest" then guestLost("failed")
   elseif legacyProbe and not B.ready() and not guest.legacyTried and isadmin() then guest.legacyTried=true;B.state="idle";legacyProbe()
   elseif not B.ready() then B.state="failed";refresh() end
  elseif B.mode=="guest" and guest.state=="ready" then
   if now-guest.last>15 then guestLost("failed")
   elseif now-guest.lastHello>=5 then guest.lastHello=now;request("hello") end
  elseif registered and not B.ready() and (guest.state=="failed" or guest.state=="denied") and now-guest.lastHello>=6 and B.state~="checking" then
   B.probe()
  end
 end)
 B.close=function()
  if B.mode=="guest" then request("bye") elseif legacyClose then pcall(legacyClose) end
  if B.coopTask then B.coopTask:Cancel();B.coopTask=nil end
  if rawget(_G,"MQ197_RECEIVE")==incoming then rawset(_G,"MQ197_RECEIVE",nil) end
 end
 return B
end
