from pathlib import Path
import zlib, hashlib
root=Path(__file__).resolve().parent
src=root/'src'
names=['core','plans','world','extras','route','range','heroes','auto','info','store','kitchen','farm','ui']
chunks=['F.order={'+','.join('"'+k+'"' for k in names[1:])+'}']
for k in names:
    chunks.append('F.'+k+'=(function()\n'+(src/(k+'.lua')).read_text()+'\nend)()')
code=(src/'boot.lua').read_text().replace('-- @MODULES@','\n'.join(chunks))
(root/'Nocturne.lua').write_text(code)
# Two slots. Switch only after all chunks round-trip.
installer="""local body=[====[CODE]====]
local p=ThePlayer
local function say(s) Networking_SystemMessage("NOCTURNE · "..s) end
if not(p and p.HUD) then say("Войдите в мир") return end
local fn,err=loadstring(body)
if not fn then say(tostring(err)) return end
local ticket={}
rawset(_G,"NOCTURNE_INSTALL",ticket)
local function valid() return rawget(_G,"NOCTURNE_INSTALL")==ticket and p==ThePlayer and p.HUD end
local function fail() if valid() then rawset(_G,"NOCTURNE_INSTALL",nil) say("Ошибка записи") end end
TheSim:GetPersistentString("nct",function(ok,prev)
 if not valid() then return end
 local prefix=ok and type(prev)=="string" and prev:sub(1,1)=="a" and "b" or "a"
 local size=12000
 local pieces={}
 local first=1
 while first<=#body do
  local last=math.min(#body,first+size-1)
  while last<#body and body:byte(last+1)>=128 and body:byte(last+1)<192 do last=last-1 end
  pieces[#pieces+1]=body:sub(first,last)
  first=last+1
 end
 local count=#pieces
 local function write(i)
  if not valid() then return end
  if i>count then
   TheSim:SetPersistentString("nct",prefix..count.."|CHECK",false,function(done)
    if not valid() then return end
    if done==false then fail() return end
    rawset(_G,"NOCTURNE_INSTALL",nil)
    local yes,e=pcall(fn) if not yes then say(tostring(e)) end
   end)
   return
  end
  local key="nct_"..prefix..i
  local part=pieces[i]
  TheSim:SetPersistentString(key,part,false,function(done)
   if not valid() then return end
   if done==false then fail() return end
   TheSim:GetPersistentString(key,function(good,s)
    if not good or s~=part then fail() else write(i+1) end
   end)
  end)
 end
 local reader=[==[READER]==]
 TheSim:SetPersistentString("nct_run",reader,false,function(o)
  if o==false then fail() elseif valid() then TheSim:GetPersistentString("nct_run",function(g,s) if g and s==reader then write(1) else fail() end end) end
 end)
end)
"""
assert ']====]' not in code
(root/'Install.lua').write_text(installer.replace("READER",(src/"reader.lua").read_text()).replace("CHECK",str(zlib.adler32(code.encode()))).replace("CODE",code))
(root/'Local.txt').write_text(' '.join((root/'src'/'local.lua').read_text().split())+'\n')
print(len(code.encode()),hashlib.sha256(code.encode()).hexdigest())
