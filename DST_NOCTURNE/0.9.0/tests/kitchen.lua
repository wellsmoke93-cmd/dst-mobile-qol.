-- Run from Sever with texlua tests/kitchen.lua
local now=100
function GetTime() return now end
local function yes() return true end
local function no() return false end
local function item(n,num,f,id)
 local s={prefab=n,GUID=id,IsValid=yes,HasTag=no,n=num,replica={},components={}}
 s.replica.stackable={StackSize=function() return s.n end}
 s.components.perishable={GetPercent=function() return f end}
 return s
end
local function test(host)
 local balls={hunger=62.5,health=3,sanity=5,priority=1,test=function(_,n) return n.monstermeat==1 and n.ice==3 end}
 local other={hunger=20,health=1,sanity=3,priority=0,test=yes}
 local c={ingredients={ice={},monstermeat={},mandrake={}},recipes={cookpot={meatballs=balls,wetgoop=other},portablecookpot={meatballs=balls}}}
 package.loaded.cooking=c
 local opened={}
 local moved={}
 local cooked=0
 local fail=false
 local function pot(id)
  local e={GUID=id,prefab="cookpot",IsValid=yes,HasTag=function(self,k) return self.done and k=="donecooking" end,replica={}}
  local b={slots={},AcceptsStacks=no,IsBusy=no,GetNumSlots=function() return 4 end,CanTakeItemInSlot=yes}
  function b:IsOpenedBy() return opened[e]~=nil end
  function b:IsEmpty() return next(self.slots)==nil end
  function b:GetItemInSlot(i) return self.slots[i] end
  function b:CanBeOpened() return not self.started end
  function b:GetWidget() return {buttoninfo={validfn=yes,fn=function(o,p)
   assert(o==e and p==ThePlayer and #b.slots==4)
   cooked=cooked+1;b.started=true;opened[e]=nil
  end}} end
  e.replica.container=b
  opened[e]=true
  return e,b
 end
 local e,b=pot(10)
 local second=pot(11)
 local inv={slots={item("monstermeat",3,.9,1),item("ice",8,.9,2),item("ice",3,.1,3),item("mandrake",2,.1,4)}}
 function inv:GetItems() return self.slots end
 function inv:GetItemInSlot(i) return self.slots[i] end
 function inv:GetOpenContainers() return opened end
 function inv:MoveItemFromCountOfSlot(slot,target,amount)
  assert(amount==1 and slot~=4)
  moved[#moved+1]=slot
  if fail then return end
  local it=self.slots[slot]
  local dest=target.replica.container.slots
  dest[#dest+1]=item(it.prefab,1,.9)
  it.n=it.n-1
  if it.n==0 then self.slots[slot]=nil end
 end
 ThePlayer={prefab="wilson",HUD={},IsValid=yes,HasTag=no,replica={inventory=inv},components={playercontroller={}},GetDistanceSqToInst=function() return 1 end}
 TheWorld={ismastersim=host}
 local A=dofile("src/core.lua")(ThePlayer,TheWorld)
 dofile("src/kitchen.lua")(A)
 local function step(n)
  for _=1,n do now=now+.5;A.step() end
 end
 local function row(id,label,optional)
  local m=A.by[id]
  local t=m.rows(m)
  for _,r in ipairs(t) do if r.text==label then return r end end
  if not optional then error("нет строки "..label.." • "..id) end
 end
 local function add()
  row("kitchen","Фрикадельки").tap()
  row("kitchen","Добавить в очередь").tap()
 end
 assert(#A.modules==5)
 row("book","Фрикадельки").tap()
 assert(row("book","Лёд ×3").value=="Есть 11")
 row("book","В избранном").tap()
 assert(A.cfg.kitchen.favs.meatballs)
 assert(row("food","Лёд ×3").value=="10%")
 b.slots={item("monstermeat",1,.9)}
 row("smartpot","Фрикадельки").tap()
 assert(row("smartpot","Лёд ×3").value=="Есть 11")
 b.slots={item("ice",1),item("ice",1),item("ice",1),item("monstermeat",1)}
 assert(row("cook","1. Фрикадельки").bar==1)
 c.recipes.cookpot.tie=balls
 assert(row("cook","1. Возможны разные блюда"))
 c.recipes.cookpot.tie=nil
 b.slots={}
 A.cfg.pins.ice=true
 assert(not row("kitchen","Фрикадельки",true))
 A.cfg.pins.ice=nil
 add();add()
 row("kitchen","В очереди • 2").tap()
 assert(row("kitchen","Лёд ×6").value=="Есть 11")
 A.start("kitchen");A.pause("kitchen");step(2);assert(#moved==0)
 A.pause("kitchen");step(12)
 assert(#moved==8 and cooked==2 and moved[1]==3)
 assert(A.by.kitchen.state=="завершён")
 e.done=true;A.start("cook");step(1)
 assert(row("cook","Фрикадельки",true))
 assert(A.logs[1]:find("Пора забрать"))
 pot(12)
 add();A.start("kitchen");fail=true;step(22)
 assert(#moved==9 and cooked==2 and A.by.kitchen.state=="ошибка")
 A.shutdown()
 print("Кухня: 5 команд, очередь, резерв, пауза, 2 казана, отказ переноса • "..(host and "хост" or "гость").." OK")
end
test(true);test(false)
