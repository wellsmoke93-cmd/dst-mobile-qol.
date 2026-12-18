TheSim:GetPersistentString("nct_run",function(o,s) if o and s then assert(loadstring(s))() else Networking_SystemMessage("Установите NOCTURNE") end end)
