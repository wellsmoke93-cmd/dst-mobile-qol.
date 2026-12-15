-- R69 Native Framework. No tasks, RPCs, persistent writes or assets of its own.
local F={version=69}
F.palette={panel={.129,.106,.078,1},inset={.075,.060,.043,1},border={.40,.30,.18,1},accent={.70,.57,.34,1},text={.96,.91,.80,1},secondary={.82,.76,.64,1},
 normal={.38,.31,.22,1},primary={.50,.40,.25,1},active={.24,.39,.25,1},stop={.57,.29,.22,1},muted={.28,.24,.18,1}}
local unpack=unpack or table.unpack
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<1000000 end
function F.fitScale(sw,sh,sx,sy,w,h,fx,fy)
 if not (finite(sw) and finite(sh) and finite(sx) and finite(sy) and finite(w) and finite(h)) or math.min(sw,sh,sx,sy,w,h)<=0 then return 1 end
 return math.min(1,sw*(fx or .90)/(w*sx),sh*(fy or .86)/(h*sy))
end
function F.rect(parent,x,y,w,h,r,g,b,a)
 local I=require("widgets/image");local q=parent:AddChild(I("images/global.xml","square.tex"))
 q:SetPosition(x,y,0);q:ScaleToSize(w,h);q:SetTint(r,g,b,a or 1);q:SetClickable(false);return q
end
function F.frame(parent,w,h,compact,x,y)
 x,y=x or 0,y or 0
 F.rect(parent,x+2,y-2,w+5,h+5,.025,.018,.012,.92)
 F.rect(parent,x,y,w,h,unpack(F.palette.border))
 F.rect(parent,x,y,w-6,h-6,unpack(F.palette.inset))
 local fill=F.rect(parent,x,y,w-10,h-10,unpack(F.palette.panel))
 F.rect(parent,x,y+h/2-3,w-10,2,unpack(F.palette.accent))
 if not compact then F.rect(parent,x,y+h/2-34,w-16,46,.17,.13,.087,1) end
 return fill
end
function F.tone(btn,kind)
 local c=type(kind)=="table" and kind or F.palette[kind] or F.palette.normal
 local r,g,b,a=c[1],c[2],c[3],c[4] or 1
 local focus={math.min(1,r+.07),math.min(1,g+.06),math.min(1,b+.04),a}
 if btn.SetImageNormalColour then btn:SetImageNormalColour(r,g,b,a) end
 if btn.SetImageFocusColour then btn:SetImageFocusColour(unpack(focus)) end
 if btn.SetImageDisabledColour then btn:SetImageDisabledColour(.24,.21,.17,.85) end
 if btn.image then btn.image:SetTint(r,g,b,a) end
end
function F.button(parent,w,h,kind,native)
 local B=require("widgets/imagebutton");local q
 if native~=false then
  local prefix=w/h>4 and "button_carny_xlong" or w/h<1.1 and "button_carny_square" or "button_carny_long"
  local ok,v=pcall(B,"images/global_redux.xml",prefix.."_normal.tex",prefix.."_hover.tex",prefix.."_disabled.tex",prefix.."_down.tex")
  if ok then q=v end
 end
 if not q then q=B("images/global.xml","square.tex","square.tex","square.tex") end
 parent:AddChild(q);q.scale_on_focus=false;q.move_on_click=false
 if q.SetFocusScale then q:SetFocusScale(1,1,1) end
 if q.ForceImageSize then q:ForceImageSize(w,h) else q.size_x=w;q.size_y=h;q.image:ScaleToSize(w,h) end
 F.tone(q,kind)
 return q
end
function F.fitText(t,w,h,size,minimum)
 if not t or not t.GetRegionSize or not t.SetRegionSize then return t end
 if t._mq69Fit then t._mq69Fit.width=w;t._mq69Fit.height=h;t._mq69Fit.size=size;t._mq69Fit.min=minimum or 19;t:SetString(t._mq69Fit.value);return t end
 local raw=t.SetString;local state={width=w,height=h,size=size,min=minimum or 19};t._mq69Fit=state
 function t:SetString(v)
  v=tostring(v or "")
  local width=self._mqFitWidth or state.width;local n=self._mqFitSize or state.size;local height=self._mqFitSize and n+10 or state.height
  if state.value==v and state.lastWidth==width and state.lastSize==n and state.lastHeight==height then return end
  state.value=v;state.lastWidth=width;state.lastSize=n;state.lastHeight=height
  if self.ResetRegionSize then self:ResetRegionSize() end
  self:SetSize(n);raw(self,v)
  local a=self:GetRegionSize()
  while type(a)=="number" and a>width and n>state.min do n=n-1;self:SetSize(n);a=self:GetRegionSize() end
  if type(a)=="number" and a>width then
   local short=v
   for _=1,256 do
    short=short:gsub("[^\128-\191][\128-\191]*$","")
    raw(self,short=="" and "" or short.."…");a=self:GetRegionSize()
    if short=="" or type(a)~="number" or a<=width then break end
   end
  end
  self:SetRegionSize(width,height);self:SetHAlign(ANCHOR_MIDDLE)
 end
 t:SetString(t:GetString());return t
end
function F.text(parent,x,y,size,value,width,font)
 local T=require("widgets/text");local t=parent:AddChild(T(font or CHATFONT or UIFONT or NUMBERFONT,size,tostring(value or "")))
 t:SetPosition(x,y,0);t:SetColour(unpack(F.palette.text));t:SetClickable(false)
 if width then F.fitText(t,width,size+10,size,math.min(20,size)) end
 return t
end
function F.dialog(heading,body,options,guard,report,onclose)
 local Screen=require("widgets/screen");local W=require("widgets/widget");local T=require("widgets/text")
 local modal=Screen("PopupDialogScreen");modal._mq69dialog=true
 local page=modal:AddChild(W("QoLDialog"));page:SetHAnchor(ANCHOR_MIDDLE);page:SetVAnchor(ANCHOR_MIDDLE);page:SetScaleMode(SCALEMODE_PROPORTIONAL)
 local rows={};for _,r in ipairs(options or {}) do rows[#rows+1]=r end;rows[#rows+1]={"Назад",nil}
 local columns=math.min(2,#rows);local lines=math.ceil(#rows/columns)
  local content=tostring(body or "")
 local wrapLines=0
 for line in (content.."\n"):gmatch("(.-)\n") do
  local _,chars=line:gsub("[^\128-\191]","")
  wrapLines=wrapLines+math.max(1,math.ceil(chars/45))
 end
 local bodyHeight=math.max(76,math.min(164,wrapLines*30+12))
 local height=76+bodyHeight+lines*54;local width=620
 local sw,sh=TheSim:GetScreenSize();local sc=page:GetWorldScale();local scale=F.fitScale(sw,sh,sc and sc.x,sc and sc.y,width+8,height+8)
 page:SetScale(scale,scale,scale);F.frame(page,width,height)
 F.text(page,0,height/2-35,31,heading,566)
 local desc=page:AddChild(T(CHATFONT or UIFONT,25,content));desc:SetPosition(0,height/2-64-bodyHeight/2,0);desc:SetColour(unpack(F.palette.secondary));desc:SetClickable(false)
 desc:SetRegionSize(558,bodyHeight);desc:SetHAlign(ANCHOR_MIDDLE);if desc.EnableWordWrap then desc:EnableWordWrap(true) end
 local closing=false
 local function close(fn)
  if closing then return end;closing=true
  if TheFrontEnd:GetActiveScreen()==modal then TheFrontEnd:PopScreen(modal) end
  if onclose then pcall(onclose,modal) end
  if fn and (not guard or guard()) then local ok,e=pcall(fn);if not ok and report then report(e) end end
 end
 for j,row in ipairs(rows) do
  local fn=row[2];local x=columns==1 and 0 or ((j-1)%2==0 and -144 or 144)
  if columns==2 and j==#rows and j%2==1 then x=0 end
  local y=height/2-64-bodyHeight-27-math.floor((j-1)/columns)*54
  local kind=not fn and "muted" or (row[1]=="Удалить" or row[1]=="Исключить") and "stop" or "normal"
  local b=F.button(page,columns==1 and 480 or 276,48,kind);b:SetPosition(x,y,0);F.text(b,0,0,26,row[1],columns==1 and 460 or 256);b:SetOnClick(function() close(fn) end)
 end
 local old=modal.OnControl;modal.OnControl=function(screen,c,down) if c==CONTROL_CANCEL and not down then close(nil);return true end;if old then return old(screen,c,down) end end
 TheFrontEnd:PushScreen(modal);return modal
end
function F.selftest()
 local cases={{1920,1080,1,1,660,402,1},{320,180,1,1,660,402,180*.86/402},{100,100,0,1,10,10,1},{0,100,1,1,10,10,1}}
 local passed=0
 for _,c in ipairs(cases) do local v=F.fitScale(c[1],c[2],c[3],c[4],c[5],c[6]);assert(math.abs(v-c[7])<.00001,"scale");passed=passed+1 end
 return passed
end
return F
