-- Сборщик вставляет сюда локальные фабрики модулей.
local F={}
-- @MODULES@
local p,w=ThePlayer,TheWorld
local function report(t)
 if Networking_SystemMessage then Networking_SystemMessage("NOCTURNE · "..t) else print(t) end
end
if not (p and p.HUD and w and p.DoPeriodicTask and GetTime) then report("Войдите в мир") return end
local token={}
rawset(_G,"NOCTURNE_BOOT",token)
local timeout
local function boot(ok,body)
 if rawget(_G,"NOCTURNE_BOOT")~=token then return end
 rawset(_G,"NOCTURNE_BOOT",nil)
 if timeout then timeout:Cancel() end
 if ThePlayer~=p or TheWorld~=w or not p.HUD or (p.IsValid and not p:IsValid()) then return end
 local cfg={}
 if ok and type(body)=="string" and #body<=120000 then
  local good,data=pcall(function() return require("json").decode(body) end)
  if good and type(data)=="table" then cfg=data else report("Настройки повреждены, загружены стандартные") end
 end
 local previous=rawget(_G,"NOCTURNE")
 if previous and previous.shutdown then
  if previous.p==p and previous.world==w then cfg=previous.cfg end
  previous.shutdown()
 end
 local function create(settings)
  local A=F.core(p,w,settings)
  local good,why=pcall(function()
   for _,k in ipairs(F.order) do F[k](A) end
   A.run()
  end)
  if not good then A.shutdown() print(why) return nil,why end
  rawset(_G,"NOCTURNE",A)
  return A
 end
 local instance,why=create(cfg)
 if not instance and next(cfg) then instance,why=create({}) end
 if not instance then report("Ошибка запуска · "..tostring(why)) return end
 if rawget(_G,"MQ4_APPLY_NOW") then report("В этой сессии загружен старый QoL. Отключите его автоматизацию.") end
end
if p.DoTaskInTime then timeout=p:DoTaskInTime(5,function() if rawget(_G,"NOCTURNE_BOOT")==token then report("Не дождались настроек") boot(false) end end) end
if not (TheSim and TheSim.GetPersistentString and pcall(TheSim.GetPersistentString,TheSim,"nocturne1_cfg",boot)) then boot(false) end
