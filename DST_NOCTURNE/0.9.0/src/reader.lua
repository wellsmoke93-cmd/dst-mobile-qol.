local p=ThePlayer
local token={}
rawset(_G,"NOCTURNE_READ",token)
local function fail() Networking_SystemMessage("NOCTURNE · проверьте установку") end
local function read(k,f)
 TheSim:GetPersistentString("nct"..k,function(o,s)
  if p~=ThePlayer or rawget(_G,"NOCTURNE_READ")~=token then return end
  if o and type(s)=="string" then f(s) else fail() end
 end)
end
read("",function(s)
 local prefix,n,h=s:match("^([ab])(%d+)|(%d+)$")
 n=tonumber(n)
 if not n or n<1 or n>99 then return fail() end
 local t={}
 local function get(i)
  if i<=n then read("_"..prefix..i,function(v) t[i]=v get(i+1) end) return end
  local b=table.concat(t)
  local x,y=1,0
  for j=1,#b do x=(x+b:byte(j))%65521 y=(y+x)%65521 end
  if x+65536*y~=tonumber(h) then return fail() end
  local fn=loadstring(b)
  if not fn or not pcall(fn) then fail() end
 end
 get(1)
end)
