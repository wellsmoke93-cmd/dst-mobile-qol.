-- DST Toolkit 4.2 / native module
-- Local mobile zoom, inspired by Zoom++ (Conrad, Workshop 2837642411).
-- Uses the current native FollowCamera instance only. No class/global hooks,
-- camera update replacements, resolution/FOV, shadows, clouds or networking.
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<10000 end
local function near(a,b) return finite(a) and finite(b) and math.abs(a-b)<.001 end
local function clamp(n,a,b) return math.max(a,math.min(b,n)) end
local function valid(w) return w and w.inst and w.inst:IsValid() end
local function api(c)
    return c and type(c.GetDistance)=="function" and type(c.SetDistance)=="function" and
      type(c.SetMinDistance)=="function" and type(c.SetMaxDistance)=="function" and
      type(c.ZoomIn)=="function" and type(c.ZoomOut)=="function" and type(c.CanControl)=="function"
end
local function snapshot(c)
    if not api(c) then return nil end
    local ok,dist=pcall(c.GetDistance,c)
    if not ok or not finite(dist) or not finite(c.mindist) or not finite(c.maxdist) then return nil end
    local extra=finite(c.extramaxdist) and c.extramaxdist or 0
    local max
    if type(c.GetRawMaxDistance)=="function" then
        local good,value=pcall(c.GetRawMaxDistance,c)
        if good and finite(value) then max=value else return nil end
    elseif near(extra,0) then
        -- Older vanilla FollowCamera has no extra-max mechanism.
        max=c.maxdist
    else return nil end
    if not finite(max) or max+extra<=c.mindist+1 or c.mindist<2 or max+extra>500 then return nil end
    return {min=c.mindist,max=max,extra=extra,dist=dist,effective=c.maxdist}
end
local function gameplayCamera(p,c)
    if not api(c) or ThePlayer~=p or not TheWorld or not p.HUD then return false end
    if c.paused or c.cutscene or c.lockdistance or p:HasTag("playerghost") then return false end
    local ok,control=pcall(c.CanControl,c)
    if not ok or not control then return false end
    local target=c.target
    if target==p then return true end
    -- In current DST the ordinary player camera follows a local focal point
    -- parented to the player. A temporary focus or drone must not inherit zoom.
    local fp=rawget(_G,"TheFocalPoint")
    if target==nil or target~=fp or not fp or not fp.entity or type(fp.entity.GetParent)~="function" then return false end
    local f=fp.components and fp.components.focalpoint
    if not f or f.current_focus~=nil then return false end
    local good,parent=pcall(fp.entity.GetParent,fp.entity)
    return good and (parent==p or parent==p.entity)
end
local function hud(p)
    return ThePlayer==p and p.HUD and TheFrontEnd and TheFrontEnd:GetActiveScreen()==p.HUD and not rawget(_G,"MW_BP_SCREEN")
end
local function makeButton(parent,B,w,h,kind)
    local f=rawget(_G,"TK_MAKE_BUTTON")
    if f then return f(parent,w,h,kind) end
    local b=parent:AddChild(B("images/global.xml","square.tex","square.tex","square.tex"))
    local fix=rawget(_G,"TK_FIX_BUTTON")
    if fix then return fix(b,w,h) end
    b.scale_on_focus=false;b.move_on_click=false
    if b.ForceImageSize then b:ForceImageSize(w,h) else b.image:ScaleToSize(w,h) end
    return b
end
local function tint(parent,im,r,g,b,a,k)
    local f=rawget(_G,"TK_HUD_TINT")
    if f then f(parent,im,r,g,b,a,k) else im:SetTint(r,g,b,a) end
end
return function(on)
    local p=ThePlayer
    if not p then return end
    local old=p._tkZoom
    if old and old.cleanup then old.cleanup(true) end
    if not on then return end
    if not p.HUD then return end
    local W=require("widgets/widget");local I=require("widgets/image")
    local T=require("widgets/text");local B=require("widgets/imagebutton")
    local S={world=TheWorld,available=false,lease=nil};p._tkZoom=S
    local root=p.HUD:AddChild(W("ToolkitZoomAnchor"));S.root=root
    root:SetHAnchor(ANCHOR_RIGHT);root:SetVAnchor(ANCHOR_BOTTOM);root:SetPosition(0,0,0)
    local w=root:AddChild(W("ToolkitZoom"));S.widget=w;p._mq4zoom=w
    w:SetPosition(-355,118,0);w.MW_bs=1;w._mq4present=true
    local mark=rawget(_G,"TK_HUD_MARK");if mark then mark(w) else w._tkHud=true end
    local anchor=rawget(_G,"TK_HUD_ANCHOR");if anchor then anchor(root) end
    local style=rawget(_G,"MQ4_THEME_CARD")
    if style then pcall(style,w,0,0,184,81) else
        local q=w:AddChild(I("images/global.xml","square.tex"));q:SetPosition(0,0,0);q:ScaleToSize(184,81);q:SetClickable(false);tint(w,q,.09,.067,.041,.88,"panel")
    end
    local label=w:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,19,"Камера"))
    label:SetPosition(0,25,0);label:SetClickable(false)
    if label.SetRegionSize then label:SetRegionSize(176,24);label:SetHAlign(ANCHOR_MIDDLE) end
    S.label=label
    local function status(s,ok)
        if S.lastlabel~=s then label:SetString(s);S.lastlabel=s end
        label:SetColour(ok and .91 or 1,ok and .86 or .68,ok and .65 or .42,1)
    end
    -- Native API bounds are leased only after a deliberate touch. Restore
    -- only fields that still equal this module's changes, not another mod's
    -- or the engine's new camera mode. Never change current/instant distance.
    local function release(exact)
        local l=S.lease;S.lease=nil;S.wide=false
        if not l then return end
        local c=l.cam;local now=snapshot(c)
        if not now then return end
        local mn=near(now.min,l.appliedMin);local mx=near(now.max,l.appliedMax)
        local active=TheCamera==c and TheWorld==l.world and c.target==l.target and gameplayCamera(p,c)
        if mn and l.orig.min<now.effective-1 then pcall(c.SetMinDistance,c,l.orig.min) end
        if mx and l.orig.max+now.extra>(mn and l.orig.min or now.min)+1 then pcall(c.SetMaxDistance,c,l.orig.max) end
        local after=snapshot(c)
        if active and after and exact and mn and mx and near(after.min,l.orig.min) and near(after.max,l.orig.max) then
            pcall(c.SetDistance,c,clamp(l.orig.dist,after.min,after.effective))
        elseif active and after and mn and mx and (after.dist<after.min or after.dist>after.effective) then
            pcall(c.SetDistance,c,clamp(after.dist,after.min,after.effective))
        end
    end
    local function check()
        local c=rawget(_G,"TheCamera")
        local snap=snapshot(c)
        local good=snap~=nil and gameplayCamera(p,c)
        local l=S.lease
        -- If native camera settings were reset/replaced, relinquish them.
        if l and (not good or c~=l.cam or TheWorld~=l.world or c.target~=l.target or
            not near(snap.min,l.appliedMin) or not near(snap.max,l.appliedMax) or not near(snap.extra,l.orig.extra)) then
            release(false);snap=snapshot(c);good=snap~=nil and gameplayCamera(p,c)
        end
        S.available=snap~=nil
        S.canZoom=good
        if not snap then status("Нет API камеры",false)
        elseif not good then status("Камера занята",false)
        else status("Камера "..math.floor(snap.dist+.5),true) end
        return c,snap,good
    end
    local function acquire(c,snap)
        if S.lease then return true end
        local cave=TheWorld and TheWorld.HasTag and TheWorld:HasTag("cave")
        -- Conservative extension for a mobile client: preserve a custom
        -- lower/higher original limit and native extra-max distance.
        -- Surface 15..50 becomes 11..75; caves 15..35 becomes 11..52.
        local min=math.min(snap.min,math.max(10,math.floor(snap.min*.75)))
        local limit=cave and 55 or 80
        local max=math.max(snap.max,math.min(limit,math.floor(snap.max*1.5)))
        if min>=max+snap.extra-1 then return false end
        local l={cam=c,world=TheWorld,target=c.target,orig=snap,appliedMin=snap.min,appliedMax=snap.max}
        S.lease=l
        local ok=pcall(c.SetMaxDistance,c,max)
        local now=snapshot(c)
        if now then l.appliedMax=now.max end
        if not ok or not now or not near(now.max,max) then release(false);return false end
        ok=pcall(c.SetMinDistance,c,min)
        now=snapshot(c)
        if now then l.appliedMin=now.min end
        if not ok or not now or not near(now.min,min) then release(false);return false end
        return true
    end
    local function tap(dir)
        if not hud(p) then return end
        local c,snap,good=check()
        if not good then return end
        if dir==0 then release(true);check();return end
        if not acquire(c,snap) then status("Зум недоступен",false);return end
        local n=finite(c.zoomstep) and clamp(c.zoomstep,2,6) or 4
        local ok=pcall(dir>0 and c.ZoomIn or c.ZoomOut,c,n)
        if not ok then release(false);status("Зум недоступен",false);return end
        check()
    end
    -- Native heart badge shortcut: a single deliberate tap toggles normal / wide.
    S.toggleWide=function()
        if not hud(p) then return false end
        local c,snap,good=check();if not good then return false end
        if S.wide and S.lease then release(true);check();return true end
        if not acquire(c,snap) then status("Зум недоступен",false);return false end
        local now=snapshot(c);if not now then release(false);return false end
        local ok=pcall(c.ZoomOut,c,math.max(1,now.effective-now.dist+1))
        if not ok then release(false);return false end
        S.wide=true;check();return true
    end
    S.buttons={}
    for i,def in ipairs({{"minus","−",-1},{"plus","+",1},{"reset","R",0}}) do
        local b=makeButton(w,B,54,42,i==3 and "gold" or "row");b:SetPosition(-59+(i-1)*59,-12,0)
        local t=b:AddChild(T(CHATFONT or UIFONT or NUMBERFONT,i==3 and 22 or 30,def[2]));t:SetClickable(false);t:SetColour(.98,.92,.72,1)
        local dir=def[3];b:SetOnClick(function() tap(dir) end)
        S.buttons[def[1]]=b
    end
    S.reset=function() release(true);check() end
    S.cleanup=function(exact)
        if S.task then S.task:Cancel();S.task=nil end
        release(exact~=false)
        if valid(root) then root:Kill() end
        if p._tkZoom==S then p._tkZoom=nil end
        if p._mq4zoom==w then p._mq4zoom=nil end
    end
    local function loadpos(ok,data)
        if not ok or not data or p._tkZoom~=S or not valid(w) then return end
        for line in data:gmatch("[^\n]+") do
            local name,x,y=line:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$")
            if name=="_mq4zoom" and finite(tonumber(x)) and finite(tonumber(y)) then w:SetPosition(tonumber(x),tonumber(y),0);break end
        end
    end
    local function loadscale(ok,data)
        if not ok or not data or p._tkZoom~=S or not valid(w) then return end
        for line in data:gmatch("[^\n]+") do
            local name,v=line:match("^([^=]+)=([%d%.]+)$")
            if name=="_mq4zoom" and finite(tonumber(v)) then
                local m=clamp(tonumber(v),.5,2.0);w.MW_mult=m;w:SetScale(m,m,m);break
            end
        end
    end
    if TheSim and TheSim.GetPersistentString then
        TheSim:GetPersistentString("mw_bp_pos",loadpos)
        TheSim:GetPersistentString("mw_bp_mult",loadscale)
    end
    check()
    S.task=p:DoPeriodicTask(.25,function()
        if ThePlayer~=p or TheWorld~=S.world or p._tkZoom~=S or not valid(w) then S.cleanup(false);return end
        local ok,err=pcall(check)
        if not ok then status("Нет API камеры",false);S.available=false;S.canZoom=false;release(false) end
    end,.25)
end
