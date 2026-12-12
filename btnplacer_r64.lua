-- QoL R64: measured coordinate mapping, native screen lifecycle and isolated pointer ownership.
-- btnplacer.lua : nudge tool for custom HUD buttons on ThePlayer / HUD.controls.
-- Save → mw_bp_pos + inject apply snippet into mw_macro.
-- Refresh → reset CURRENT button to its last saved position (tracers stay).

local prev=rawget(_G,"MW_BP_SCREEN");if prev and prev.inst and prev.inst:IsValid() then return end;rawset(_G,"MW_BP_SCREEN",nil)

local Screen = require "widgets/screen"
local Widget = require "widgets/widget"
local Text = require "widgets/text"
local Image = require "widgets/image"
local ImageButton = require "widgets/imagebutton"

local function _pc(f, ...)
    local ok, res = pcall(f, ...)
    return ok and res or nil
end
local TEMPLATES = _pc(function() return require "widgets/redux/templates" end)
local UICOLOURS = rawget(_G, "UICOLOURS") or {
    GOLD = {1, .8, .2, 1},
    GOLD_SELECTED = {1, .84, .3, 1},
    GOLD_UNIMPORTANT = {.8, .7, .5, 1},
    WHITE = {1, 1, 1, 1},
}
local HEADERFONT = rawget(_G, "HEADERFONT") or UIFONT
local CHATFONT = rawget(_G, "CHATFONT") or UIFONT

local STEPS = { 1, 5, 10, 25, 50 }
local POS_KEY = "mw_bp_pos"
local SCALE_KEY = "mw_bp_mult" -- per-button size MULTIPLIERS (label=mult of the button's own scale), apart from positions
local NL = string.char(10)
local ORANGE = { 1, .55, .12, 1 }
local APPLY_MARK = "MW_BP_APPLY_V" -- present in the one-line apply snippet; also how an existing copy is recognised
-- Anything that belongs to the apply snippet, including the broken fragments older versions left behind
local APPLY_OLD = { "mw_bp_apply", "MW_BP_APPLY_V", "MW_BP_CHATHOOK" }
local APPLY_OLD_HEAD = 'LTheSim:GetPersistentString("mw_bp_pos",function(ok,s)if rawget(_G,"MW_BP_SCREEN") or rawget(_G,"MQ4_HUD_SAVING") then return end local t={}if ok and s then'

local APPLY_SNIPPET = 'Lrawset(_G,"MW_BP_APPLY_V",9) TheSim:GetPersistentString("mw_bp_mult",function(o0,s0)if rawget(_G,"MW_BP_SCREEN") or rawget(_G,"MQ4_HUD_SAVING") then return end local t0={}if o0 and s0 then for l in s0:gmatch("[^\\n]+") do local k,v=l:match("^([^=]+)=([%d%.]+)$") if k then t0[k]=tonumber(v) end end end TheSim:GetPersistentString("mw_bp_pos",function(ok,s)if rawget(_G,"MW_BP_SCREEN") or rawget(_G,"MQ4_HUD_SAVING") then return end rawset(_G,"MW_BP_SCALE",t0) local t={}if ok and s then for line in s:gmatch("[^\\n]+") do local k,x,y=line:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$") if k then t[k]={x=tonumber(x),y=tonumber(y)} end end end rawset(_G,"MW_BP_POS",t) local function isW(v) if type(v)~="table" and type(v)~="userdata" then return false end local ok,yes=pcall(function() return type(v.SetPosition)=="function" and type(v.GetPosition)=="function" and v.parent~=nil and (not v.inst or not v.inst.IsValid or v.inst:IsValid()) end) return ok and yes end local function try(label,w) local o=(rawget(_G,"MW_BP_POS") or t)[label] local sc=(rawget(_G,"MW_BP_SCALE") or {})[label] if (o or sc) and isW(w) then if sc then pcall(function() local b=w.MW_bs if not b then b=(type(w.normal_scale)=="table" and w.normal_scale[1]) or w:GetScale().x w.MW_bs=b end local v=b*sc w.MW_mult=sc if type(w.normal_scale)=="table" then local fr=1 if type(w.focus_scale)=="table" and w.normal_scale[1]~=0 then fr=w.focus_scale[1]/w.normal_scale[1] end w.normal_scale={v,v,v} if type(w.focus_scale)=="table" then w.focus_scale={v*fr,v*fr,v*fr} end end w:SetScale(v,v,v) end) end if o then pcall(function() w:SetPosition(o.x,o.y) end) end return true end end local owner=ThePlayer local function applyHUD() if ThePlayer~=owner or rawget(_G,"MW_BP_SCREEN") or rawget(_G,"MQ4_HUD_SAVING") then return 0 end local P,n=ThePlayer,0 if not P then return 0 end for k,v in pairs(P) do if type(k)=="string" and k:sub(1,1)=="_" then if try(k,v) then n=n+1 end if type(v)=="table" and not isW(v) then for i,c in pairs(v) do if try(k.."["..tostring(i).."]",c) then n=n+1 end end end end end local C=P.HUD and P.HUD.controls if C then for _,k in ipairs{"MW_cb","hpb","ab","ab1","ab2","bl","bm","mm"} do if try("C."..k,C[k]) then n=n+1 end end if C.mm and try("C.mm",C.mm) then n=n+1 end local rr=C.right_root if rr and try("C.right_root.tt",rr.tt) then n=n+1 end end return n end applyHUD() local P=ThePlayer if P then P:DoTaskInTime(.4,applyHUD) P:DoTaskInTime(1.2,applyHUD) end local function applyChat(s) if not s or not s.inst or not s.inst:IsValid() then return end local function txt(n) local a if n.GetText then pcall(function() a=n:GetText() end) end if a and a~="" then return tostring(a) end local cnt,t=0,"" if n.children then for c in pairs(n.children) do cnt=cnt+1 local b if c.GetString then pcall(function() b=c:GetString() end) end if not b and c.GetText then pcall(function() b=c:GetText() end) end if b and b~="" and t=="" then t=tostring(b) end end end if cnt<=2 then return t end return "" end local PR={[s]=true} for _,k in ipairs({"root","screen_root","chat_queue_root","networkchatqueue","chat_edit"}) do if s[k] then PR[s[k]]=true end end local function place(label,w) if not PR[w] then try(label,w) end end if s.MW_bb then place("Chat.Fig",s.MW_bb) end for k,v in pairs(s) do if type(k)=="string" and k:sub(1,2)=="MW" and k~="MW_O" and k~="MW_BP_O" then place("Chat."..k,v) end end local function walk(n,d) if not n or d>14 then return end if isW(n) then local tx=txt(n) if tx:match("^Day%s*$") then place("Chat.Day",n) end if tx:lower():match("^close%s*$") then place("Chat.Close",n) end end if n.children then for c in pairs(n.children) do walk(c,d+1) end end end walk(s.root or s,0) end if rawget(_G,"MW_BP_CHATHOOK")~=9 then local ok,CS=pcall(function() return require("screens/chatinputscreen") end) if ok and CS then rawset(_G,"MW_BP_CHATHOOK",9) CS.MW_BP_O=CS.MW_BP_O or CS._ctor CS._ctor=function(s,...) CS.MW_BP_O(s,...) local f=function() TheSim:GetPersistentString("mw_bp_pos",function(ok2,s2) if not s.inst or not s.inst:IsValid() or rawget(_G,"MW_BP_SCREEN") or rawget(_G,"MQ4_HUD_SAVING") then return end if ok2 and s2 then local t2={} for line in s2:gmatch("[^\\n]+") do local k,x,y=line:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$") if k then t2[k]={x=tonumber(x),y=tonumber(y)} end end rawset(_G,"MW_BP_POS",t2) end applyChat(s) end) end if s.inst then s.inst:DoTaskInTime(0,f) s.inst:DoTaskInTime(.2,f) s.inst:DoTaskInTime(.6,f) s.inst:DoTaskInTime(1.5,f) end end end end end) end) --M'


-- Human labels (command-ish names) while still showing the real key.
local PRETTY = {
["_mq4menu"]="Меню QoL",
["_mq4kitchen"]="Умная кухня",["_mq4store"]="Умный склад",["_mq4mountstats"]="Бифало верхом",["_mq4kitchenpanel"]="Кухня: меню",["_mq4recipeguide"]="Книга рецептов",
["_mq4beef2"]="Бифало",
["_mq4cook2"]="Казан",
["_mq4fire"]="Горение",
["_mq4buff"]="Эффекты",
["_mq4ride"]="Езда",
["_mq4locallocalburn"]="Таймер света",
["_mq4localday"]="Сутки",
["_mq4localgather"]="Автосбор",
["_mq4farmtill"]="Вспашка",
["_mq4farmfarm"]="Автоогород",
["_mq4farmcrop"]="План посадки",
["_mq4farmsmartpot"]="Подбор блюд",
["_mq4farmbook"]="Рецепты Варли",
["_mq4auto_speed"]="Скорость",
["_mq4auto_fishing"]="Рыбалка",
["_mq4auto_heal"]="Лечение",
["_bHUD"]="Босс HP",
    ["_qb"] = "Быстрая смена",
    ["_ar"] = "Автобег",
    ["_rot[1]"] = "Камера влево",
    ["_rot[2]"] = "Камера вправо",
    ["_mw[1]"] = "Перенос в сундук",
    ["_mw[2]"] = "Перенос в казан",
    ["_mb"] = "Здоровье скакуна",
    ["_aq"] = "Очередь удобрения",
    ["_tbm"] = "Карта телезонта",
    ["_al[1]"] = "Выравнивание слева",
    ["_al[2]"] = "Выравнивание справа",
    ["_al[3]"] = "Подпись выравнивания",
    ["C.MW_cb"] = "Консоль",
    ["C.ab"] = "Книга / способность",
    ["C.ab1"] = "Ванда: лечение",
    ["C.ab2"] = "Ванда: перемещение",
    ["C.bl"] = "Телепортация",
    ["C.bm"] = "Метка телепортации",
    ["C.hpb"] = "Полосы здоровья",
    ["C.right_root.tt"] = "Температура",
    ["C.mm"] = "Мини-карта",
}

-- Keys that are intentionally near-invisible in normal play
local ALWAYS_INVIS = {
    ["C.MW_cb"] = true,
}

-- Buttons whose normal look is fully opaque (the placer assumes 50% alpha otherwise)
local ORIG_TINT = {
    ["_al[1]"] = { 1, 1, 1, 1 }, ["_al[2]"] = { 1, 1, 1, 1 }, ["_al[3]"] = { 1, 1, 1, 1 },
}

-- Only these roots are considered "HUD buttons worth moving"
local ALLOW_PREFIX = {
_mq4menu=true,
_mq4kitchen=true,_mq4store=true,_mq4mountstats=true,_mq4kitchenpanel=true,_mq4recipeguide=true,
_mq4beef2=true,
_mq4cook2=true,
_mq4fire=true,
_mq4buff=true,
_mq4ride=true,
_mq4locallocalburn=true,
_mq4localday=true,
_mq4localgather=true,
_mq4farmtill=true,
_mq4farmfarm=true,
_mq4farmcrop=true,
_mq4farmsmartpot=true,
_mq4farmbook=true,
_mq4auto_speed=true,
_mq4auto_fishing=true,
_mq4auto_heal=true,
_bHUD=true,
    _qb = true, _ar = true, _rot = true, _mw = true, _mb = true, _aq = true, _tbm = true, _al = true,
}
local ALLOW_C = {
    MW_cb = true, ab = true, ab1 = true, ab2 = true, bl = true, bm = true,
    hpb = true, mm = true,
}

local function safe(f, ...)
    local ok, a, b, c = pcall(f, ...)
    if ok then return a, b, c end
end

local function prettyName(label)
    local p = PRETTY[label]
    if p then return p end
    -- _rot[1] style already covered; try base key
    local base = label:match("^(_[%w_]+)")
    if base and PRETTY[base] then return PRETTY[base] .. "  ·  " .. label end
    return label
end

---------------------------------------------------------------- positions
local function parsePos(s)
    local t = {}
    if type(s) ~= "string" or s == "" then return t end
    for line in s:gmatch("[^\n]+") do
        local k, x, y = line:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$")
        if k then t[k] = { x = tonumber(x), y = tonumber(y) } end
    end
    return t
end

local function loadPos(onDone)
    TheSim:GetPersistentString(POS_KEY, function(ok, s)
        local t = (ok and s) and parsePos(s) or {}
        rawset(_G, "MW_BP_POS", t)
        if onDone then onDone(t) end
    end)
    if not rawget(_G, "MW_BP_POS") then rawset(_G, "MW_BP_POS", {}) end
end

local function savePos(t,done)
    local lines = {}
    for k, v in pairs(t) do
        if v and v.x and v.y then
            lines[#lines + 1] = string.format("%s=%.3f,%.3f", k, v.x, v.y)
        end
    end
    table.sort(lines)
    TheSim:SetPersistentString(POS_KEY, table.concat(lines, "\n"), false, done)
end

rawset(_G, "MW_Pos", function(key, dx, dy)
    local o = rawget(_G, "MW_BP_POS")
    o = o and o[key]
    if o and o.x and o.y then return o.x, o.y end
    return dx, dy
end)

---------------------------------------------------------------- sizes (scale overrides)
local function parseScale(s)
    local t = {}
    if type(s) ~= "string" or s == "" then return t end
    for line in s:gmatch("[^\n]+") do
        local k, v = line:match("^([^=]+)=([%d%.]+)$")
        if k and tonumber(v) then t[k] = tonumber(v) end
    end
    return t
end

local function saveScale(t,done)
    local lines = {}
    for k, v in pairs(t) do
        if type(v) == "number" and v > 0 then lines[#lines + 1] = string.format("%s=%.3f", k, v) end
    end
    table.sort(lines)
    TheSim:SetPersistentString(SCALE_KEY, table.concat(lines, "\n"), false, done)
end

local function loadScale(onDone)
    TheSim:GetPersistentString(SCALE_KEY, function(ok, s)
        local t = (ok and s) and parseScale(s) or {}
        rawset(_G, "MW_BP_SCALE", t)
        if onDone then onDone(t) end
    end)
    if not rawget(_G, "MW_BP_SCALE") then rawset(_G, "MW_BP_SCALE", {}) end
end

local function alphaOf(key,w)
 local t=rawget(_G,"MW_BP_ALPHA") or {};return math.max(.15,math.min(1,tonumber(w and w.MW_alpha or t[key]) or 1))
end
local function applyAlpha(key,w,a)
 local f=rawget(_G,"MQ45_OPACITY_APPLY");a=math.max(.15,math.min(1,tonumber(a) or 1))
 if f then return f(key,w,a) end
 if w and w.SetFadeAlpha then local ok=pcall(w.SetFadeAlpha,w,a);if ok then w.MW_alpha=a end;return ok end
 return false
end
local function saveAlpha(t,done)
 local lines={};for k,v in pairs(t) do if type(v)=="number" and v<1 then lines[#lines+1]=string.format("%s=%.3f",k,v) end end;table.sort(lines)
 TheSim:SetPersistentString("mw_bp_alpha",table.concat(lines,"\n"),false,done)
end
local function scaleOf(w)
    local sc = safe(function() return w:GetScale() end)
    return sc and sc.x or nil
end

-- The button's own size, recorded ONCE PER WIDGET (a rebuilt widget gets a fresh one). ImageButtons grow on
-- focus, so their real base is normal_scale, not the live scale (that was the "bigger on every save" bug).
local function baseOf(label, w)
    if not w.MW_bs then
        local ns = type(w.normal_scale) == "table" and w.normal_scale[1] or nil
        w.MW_bs = ns or scaleOf(w) or 1
    end
    return w.MW_bs
end

-- SetScale that also survives the button's focus/unfocus scale reset
local function setScaleOn(w, v)
    if type(w.normal_scale) == "table" then
        local fr = 1
        if type(w.focus_scale) == "table" and w.normal_scale[1] ~= 0 then fr = w.focus_scale[1] / w.normal_scale[1] end
        w.normal_scale = { v, v, v }
        if type(w.focus_scale) == "table" then w.focus_scale = { v * fr, v * fr, v * fr } end
    end
    w:SetScale(v, v, v)
end

local function applyScaleTo(label, w)
    local t = rawget(_G, "MW_BP_SCALE")
    local m = t and t[label]
    if m then m=math.max(.35,math.min(2.5,tonumber(w and w.MW_maxMult) or 2.5,m)) end
    if m and w and w.SetScale then
        local base = baseOf(label, w)
        w.MW_mult = m
        return pcall(function() setScaleOn(w, base * m) end)
    end
    return false
end

---------------------------------------------------------------- widget filters
local function isWidget(v)
    if v == nil then return false end
    local ok, set, get, parent = pcall(function()
        return v.SetPosition, v.GetPosition, v.parent
    end)
    if not ok or type(set) ~= "function" or type(get) ~= "function" or parent == nil then
        return false
    end
    if v.inst and v.inst.IsValid and not v.inst:IsValid() then return false end
    local p = safe(function() return v:GetPosition() end)
    return p ~= nil and p.x ~= nil and p.y ~= nil
end

-- Looks like something the player can see/tap (not a bare data table or empty root)
local function isButtonLike(w)
    if not isWidget(w) then return false end
    -- ImageButton or anything with a tintable image
    if w.image and w.image.SetTint then return true end
    if w.bg and w.bg.SetTint then return true end
    -- text readout
    if w.SetString or (w.GetString and w.SetColour) then return true end
    -- badge-style
    if w.num or w.anim then return true end
    -- has visible children with images
    local kids = w.children
    if type(kids) == "table" then
        for c in pairs(kids) do
            if c and c.image and c.image.SetTint then return true end
            if c and c.SetTint then return true end
        end
    end
    return false
end

local function underChatOrConsole(w)
    local guard, p = 0, w
    while p and guard < 24 do
        guard = guard + 1
        local n = tostring(p.name or ""):lower()
        if n:find("chat", 1, true) or n:find("console", 1, true) then return true end
        if n == "mwbuttonplacer" then return true end
        p = p.parent
    end
    return false
end

local function allowedLabel(label)
    if label:sub(1, 5) == "Chat." or label:sub(1, 4) == "Chat" then return true end
    if label:sub(1, 2) == "C." then
        local rest = label:sub(3)
        if ALLOW_C[rest] then return true end
        if rest == "mm" then return true end
        -- temperature only — not the farm 9x9 grid
        if rest == "right_root.tt" then return true end
        return false
    end
    local base = label:match("^(_[%w_]+)") or label
    return ALLOW_PREFIX[base] == true
end

local function collect(opts)
    opts = opts or {}
    local includeChat = opts.includeChat
    local P = rawget(_G, "ThePlayer")
    local out, seen = {}, {}

    local function add(label, v, force)
        if seen[v] or not isWidget(v) then return end
        if not force then
            if not allowedLabel(label) then return end
            if underChatOrConsole(v) then return end
            if not isButtonLike(v) and not ALWAYS_INVIS[label] and not ALLOW_PREFIX[label] then return end
        end
        seen[v] = true
        if not v.MW_defaultpos then local q=v:GetPosition();v.MW_defaultpos={x=q.x,y=q.y} end
        out[#out + 1] = { label = label, widget = v }
    end

    ------------------------------------------------------------------ chat-only mode
    if includeChat then
        local fe = TheFrontEnd
        local stack = fe and fe.screenstack
        if type(stack) == "table" then
            for si = 1, #stack do
                local s = stack[si]
                local sn = tostring(s and s.name or ""):lower()
                if s and sn:find("chat", 1, true) then
                -- Fig toggle stored on the screen instance
                if s.MW_bb and isWidget(s.MW_bb) then
                    PRETTY["Chat.Fig"] = "Инжирное дерево"
                    add("Chat.Fig", s.MW_bb, true)
                end
                -- Any MW_* widget fields on the chat screen
                for k, v in pairs(s) do
                    if type(k) == "string" and k:sub(1, 2) == "MW" and k ~= "MW_O" and isWidget(v) then
                        local lab = "Chat." .. k
                        PRETTY[lab] = PRETTY[lab] or ("Chat " .. k)
                        add(lab, v, true)
                    end
                end

                local function widgetText(node)
                    -- A button's own text counts. A container only counts when it is a tiny wrapper
                    -- (<= 2 children) around one text widget; never a big container such as the chat
                    -- root, whose "first child text" depends on random table order.
                    local text
                    safe(function()
                        if node.GetText then text = node:GetText() end
                    end)
                    if text and tostring(text) ~= "" then return tostring(text) end
                    local cnt, first = 0, ""
                    if node.children then
                        for c in pairs(node.children) do
                            cnt = cnt + 1
                            local t2
                            safe(function()
                                if c.GetString then t2 = c:GetString() end
                                if not t2 and c.GetText then t2 = c:GetText() end
                            end)
                            if t2 and tostring(t2) ~= "" and first == "" then first = tostring(t2) end
                        end
                    end
                    if cnt <= 2 then return first end
                    return ""
                end

                local function walk(node, depth)
                    if not node or depth > 14 or seen[node] then return end
                    if isWidget(node) then
                        local text = widgetText(node)
                        if text == "Day" or text:match("^Day%s*$") then
                            PRETTY["Chat.Day"] = "День / сезон / луна"
                            add("Chat.Day", node, true)
                        end
                        local tl = text:lower()
                        if tl == "close" or text == "Закрыть" then
                            PRETTY["Chat.Close"] = "Закрыть чат"
                            add("Chat.Close", node, true)
                        end
                        local nm = tostring(node.name or "")
                        if nm == "MW_bb" then
                            PRETTY["Chat.Fig"] = "Инжирное дерево"
                            add("Chat.Fig", node, true)
                        end
                    end
                    if node.children then
                        for c in pairs(node.children) do
                            walk(c, depth + 1)
                        end
                    end
                    if type(node) == "table" then
                        for i = 1, 30 do
                            local c = node[i]
                            if c and c ~= node then walk(c, depth + 1) end
                        end
                    end
                end
                walk(s.root or s, 0)
                end
            end
        end
        table.sort(out, function(a, b) return a.label < b.label end)
        return out
    end

    ------------------------------------------------------------------ normal HUD mode (no chat widgets)
    if not P then return out end
add("_mq4menu",P._mq4menu,true)
add("_mq4kitchen",P._mq4kitchen,true)
add("_mq4store",P._mq4store,true)
add("_mq4mountstats",P._mq4mountstats,true)
add("_mq4kitchenpanel",P._mq4kitchenpanel,true)
add("_mq4recipeguide",P._mq4recipeguide,true)
add("_mq4beef2",P._mq4beef2,true)
add("_mq4cook2",P._mq4cook2,true)
add("_mq4fire",P._mq4fire,true)
add("_mq4buff",P._mq4buff,true)
add("_mq4ride",P._mq4ride,true)
add("_mq4locallocalburn",P._mq4locallocalburn,true)
add("_mq4localday",P._mq4localday,true)
add("_mq4localgather",P._mq4localgather,true)
add("_mq4farmtill",P._mq4farmtill,true)
add("_mq4farmfarm",P._mq4farmfarm,true)
add("_mq4farmcrop",P._mq4farmcrop,true)
add("_mq4farmsmartpot",P._mq4farmsmartpot,true)
add("_mq4farmbook",P._mq4farmbook,true)
add("_mq4auto_speed",P._mq4auto_speed,true)
add("_mq4auto_fishing",P._mq4auto_fishing,true)
add("_mq4auto_heal",P._mq4auto_heal,true)
add("_bHUD",P._bHUD,true)

    for key, value in pairs(P) do
        if type(key) == "string" and key:sub(1, 1) == "_" then
            add(key, value)
            if not isWidget(value) and type(value) == "table" then
                for i, child in pairs(value) do
                    add(key .. "[" .. tostring(i) .. "]", child)
                end
            end
        end
    end

    local C = P.HUD and P.HUD.controls
    if C then
        for key in pairs(ALLOW_C) do
            if key ~= "mm" then
                add("C." .. key, C[key])
            end
        end
        if C.mm and isWidget(C.mm) then
            add("C.mm", C.mm, true)
        end
        local rr = C.right_root
        if rr then
            add("C.right_root.tt", rr.tt)
        end
    end

    table.sort(out, function(a, b) return a.label < b.label end)
    return out
end

rawset(_G, "MW_ApplyPos", function(opts)
    local t = rawget(_G, "MW_BP_POS") or {}
    local n = 0
    local applied={}
    for _, item in ipairs(collect(opts)) do
        applied[item.widget]=true
        local o = t[item.label]
        local hit = false
        if o and o.x and o.y then
            if pcall(function() item.widget:SetPosition(o.x, o.y) end) then hit = true end
        end
        if applyScaleTo(item.label, item.widget) then hit = true end
        local a=(rawget(_G,"MW_BP_ALPHA") or {})[item.label];if a then applyAlpha(item.label,item.widget,a) end
        if hit then n = n + 1 end
    end
    -- Also try direct known HUD paths (works even if collect filters change)
    local P = rawget(_G, "ThePlayer")
    if P then
        local function try(label, w)
            if not isWidget(w) or applied[w] or not allowedLabel(label) then return end
            applied[w]=true
            local o = t[label]
            local hit = false
            if o and w and w.SetPosition then
                if pcall(function() w:SetPosition(o.x, o.y) end) then hit = true end
            end
            if isWidget(w) and applyScaleTo(label, w) then hit = true end
            local a=(rawget(_G,"MW_BP_ALPHA") or {})[label];if a then applyAlpha(label,w,a) end
            if hit then n = n + 1 end
        end
        for k, v in pairs(P) do
            if type(k) == "string" and k:sub(1, 1) == "_" then
                try(k, v)
                if type(v) == "table" and not (v.SetPosition) then
                    for i, c in pairs(v) do try(k .. "[" .. tostring(i) .. "]", c) end
                end
            end
        end
        local C = P.HUD and P.HUD.controls
        if C then
            for _, k in ipairs({ "MW_cb", "hpb", "ab", "ab1", "ab2", "bl", "bm", "mm" }) do
                try("C." .. k, C[k])
            end
            if C.mm then try("C.mm", C.mm) end
            if C.right_root then try("C.right_root.tt", C.right_root.tt) end
        end
    end
    return n
end)

-- Both stores are loaded once, sequentially.

---------------------------------------------------------------- UI helpers
local function mkText(parent, x, y, size, str, width, colour, font)
    local t = parent:AddChild(Text(font or CHATFONT or UIFONT, math.max(22,size), ""))
    t:SetPosition(x, y)
    if width then
        local raw=t.SetString;local last
        function t:SetString(v)
            v=tostring(v or "");local loc=rawget(_G,"MQ57_FIT");if loc and loc(self,v,width,math.max(22,size)+12,math.max(22,size),18,false) then return end
            if v==last then return end;last=v
            if self.ResetRegionSize then self:ResetRegionSize() end
            local n=math.max(22,size);self:SetSize(n);raw(self,v)
            local a=self:GetRegionSize()
            while type(a)=="number" and a>width and n>18 do n=n-1;self:SetSize(n);a=self:GetRegionSize() end
            self:SetRegionSize(width,math.max(22,size)+12)
        end
    end
    if colour then safe(function() t:SetColour(colour[1], colour[2], colour[3], colour[4] or 1) end) else t:SetColour(1,.96,.91,1) end
    t:SetString(str or "");t:SetClickable(false)
    return t
end

local function mkBox(parent, x, y, w, h, alpha)
    local b = parent:AddChild(Image("images/global.xml", "square.tex"))
    b:SetPosition(x, y)
    b:ScaleToSize(w, h)
    b:SetTint(.20,.135,.085,alpha or .92);b:SetClickable(false)
    return b
end

-- Gold DST buttons when StandardButton exists; warm parchment fallback otherwise.
local function mkBtn(parent, x, y, w, h, label, fn, tint)
    if false then
        local b = parent:AddChild(TEMPLATES.StandardButton(fn, label, {w, h}))
        b:SetPosition(x, y)
        return b
    end
    local b = parent:AddChild(ImageButton("images/global.xml", "square.tex", "square.tex", "square.tex"))
    b:SetPosition(x, y)
    b.scale_on_focus=false;b.move_on_click=false;if b.SetFocusScale then b:SetFocusScale(1,1,1) end
    if b.image then
        if b.ForceImageSize then b:ForceImageSize(w,h) else b.size_x=w;b.size_y=h;b.image:ScaleToSize(w,h) end
        local r, g, bl = .18, .24, .26
        if tint then r, g, bl = tint[1], tint[2], tint[3] end
        b.image:SetTint(r, g, bl, 1)
    end
    local t = b:AddChild(Text(CHATFONT or UIFONT, w<=60 and 18 or 23, ""))
    t:SetString(label);t:SetClickable(false)
    if t.GetRegionSize and t.SetSize then local n=w<=60 and 18 or 23;local tw=t:GetRegionSize();while type(tw)=="number" and tw>w-6 and n>15 do n=n-1;t:SetSize(n);tw=t:GetRegionSize() end end
    local skin=rawget(_G,"MQ50_BUTTON");if skin then skin(b,w,h) end
    safe(function() if b.MQ51_nativeButton then t:SetColour(.18,.105,.05,1) else t:SetColour(.94,.93,.87,1) end end)
    b:SetOnClick(fn)
    return b
end

-- Hold-to-repeat (first step immediately, then every `rate` seconds while held)
local function mkHoldBtn(parent, x, y, w, h, label, fn, tint, rate)
    rate = rate or 0.07
    local b
    if false then
        b = parent:AddChild(TEMPLATES.StandardButton(function() end, label, {w, h}))
        b:SetPosition(x, y)
    else
        b = parent:AddChild(ImageButton("images/global.xml", "square.tex", "square.tex", "square.tex"))
        b:SetPosition(x, y)
        b.scale_on_focus=false;b.move_on_click=false;if b.SetFocusScale then b:SetFocusScale(1,1,1) end
        if b.image then
            if b.ForceImageSize then b:ForceImageSize(w,h) else b.size_x=w;b.size_y=h;b.image:ScaleToSize(w,h) end
            local r, g, bl = .18, .24, .26
            if tint then r, g, bl = tint[1], tint[2], tint[3] end
            b.image:SetTint(r, g, bl, 1)
        end
        local tx = b:AddChild(Text(CHATFONT or UIFONT, 24, ""))
        tx:SetString(label);tx:SetClickable(false)
        safe(function() tx:SetColour(.18,.105,.05,1) end)
    end
    local skin=rawget(_G,"MQ50_BUTTON");if skin then skin(b,w,h) end
    local function stop()
        if b._holdTask then
            safe(function() b._holdTask:Cancel() end)
            b._holdTask = nil
        end
    end
    local function start()
        stop()
        safe(fn)
        if b.inst then
            b._holdTask = b.inst:DoPeriodicTask(rate, function()
                if not b.focus or TheFrontEnd:GetActiveScreen()~=rawget(_G,"MW_BP_SCREEN") then stop();return end
                safe(fn)
            end)
        end
    end
    -- Prefer control events so mobile touch hold works
    local old = b.OnControl
    b.OnControl = function(s, control, down)
        if control == CONTROL_ACCEPT or control == CONTROL_PRIMARY then
            if down then if not b._holdTask then start() end else stop() end
            return true
        end
        if old then return old(s, control, down) end
    end
    -- Also stop if the widget loses focus mid-hold
    local og = b.OnLoseFocus
    b.OnLoseFocus = function(s, ...)
        stop()
        if og then return og(s, ...) end
    end
    -- Click still fires one step (StandardButton path)
    if b.SetOnClick then
        b:SetOnClick(function() safe(fn) end)
    end
    return b
end

local function localPos(w)
    return safe(function() return w:GetPosition() end)
end

local function screenOf(w)
    local p=localPos(w)
    if not p then return nil end
    local ww=safe(function() return w:GetWorldPosition() end)
    local sc=safe(function() return w.parent:GetWorldScale() end)
    local k=sc and math.abs(sc.x)>.0001 and sc.x or 1
    if ww and type(ww.x)=="number" and type(ww.y)=="number" then return ww.x,ww.y,p.x,p.y,k end
    local wp=safe(function() return w.parent:GetWorldPosition() end)
    if wp then return wp.x+p.x*k,wp.y+p.y*(sc and sc.y or k),p.x,p.y,k end
end

local function fracHints(sx, sy)
    local W, H = TheSim:GetScreenSize()
    if not H or H < 1 then return "?", "?" end
    local fromRight = (W - sx) / H
    local xExpr = sx > W * 0.55 and string.format("W-%.4f*H", fromRight) or string.format("%.4f*H", sx / H)
    return xExpr, string.format("%.4f*H", sy / H)
end

---------------------------------------------------------------- highlight
local function tintTargetOf(w)
    if w.image and w.image.SetTint then return w.image end
    if w.SetTint then return w end
    if w.bg and w.bg.SetTint then return w.bg end
    return nil
end

local function restoreInvis(label, w, h)
    if not w then return end
    if ALWAYS_INVIS[label] or (h and h.forceInvis) then
        -- One-tap console and similar: force near-invisible + can stay "shown" for hits
        local tt = tintTargetOf(w)
        if tt then safe(function() tt:SetTint(1, 1, 1, 0.02) end) end
        -- Keep widget in tree but invisible; original code uses very low alpha, not Hide
        return
    end
    if h and h.wasHidden then
        safe(function() w:Hide() end)
    end
end

local function clearHighlight(self)
    local h = self.hl
    if not h then return end
    if h.hLine then safe(function() h.hLine:Kill() end) end
    if h.vLine then safe(function() h.vLine:Kill() end) end
    local w, label = h.widget, h.label
    if w then
        if h.tintTarget and h.origTint and not (ALWAYS_INVIS[label] or h.forceInvis) then
            local ot = h.origTint
            safe(function() h.tintTarget:SetTint(ot[1], ot[2], ot[3], ot[4] or 1) end)
        end
        restoreInvis(label, w, h)
    end
    self.hl = nil
end

local function applyHighlight(self, item)
    clearHighlight(self)
    if not item or not item.widget then return end
    local w, label = item.widget, item.label
    if not isWidget(w) then return end

    local h = { widget = w, label = label, wasHidden = false, forceInvis = ALWAYS_INVIS[label] == true }

    local wasShown = true
    safe(function()
        if w.shown == false then wasShown = false end
    end)
    if not wasShown then
        h.wasHidden = true
        safe(function() w:Show() end)
    end
    safe(function() if w.MoveToFront then w:MoveToFront() end end)

    local tt = nil -- crosshair only: never replace HUD tint
    if tt then
        h.tintTarget = tt
        -- Remember prior tint roughly
        if ALWAYS_INVIS[label] then
            h.origTint = { 1, 1, 1, 0.02 }
        else
            h.origTint = ORIG_TINT[label] or { 1, 1, 1, 0.5 }
        end
        safe(function() tt:SetTint(ORANGE[1], ORANGE[2], ORANGE[3], 1) end)
    end

    -- Crosshair in the button's parent (same local space → stays centered while nudging)
    local parent = w.parent
    local p = localPos(w)
    if parent and p then
        local W, H = TheSim:GetScreenSize()
        local sc = safe(function() return parent:GetScale() end)
        local k = (sc and sc.x and math.abs(sc.x) > .0001) and math.abs(sc.x) or 1
        local long = 160 / k
        local thick = 2 / k

        local hLine = parent:AddChild(Image("images/global.xml", "square.tex"))
        hLine:SetTint(ORANGE[1], ORANGE[2], ORANGE[3], 0.9)
        hLine:ScaleToSize(long, thick)
        hLine:SetPosition(p.x, p.y)
        hLine:SetClickable(false)
        safe(function() if hLine.MoveToFront then hLine:MoveToFront() end end)

        local vLine = parent:AddChild(Image("images/global.xml", "square.tex"))
        vLine:SetTint(ORANGE[1], ORANGE[2], ORANGE[3], 0.9)
        vLine:ScaleToSize(thick, long)
        vLine:SetPosition(p.x, p.y)
        vLine:SetClickable(false)
        safe(function() if vLine.MoveToFront then vLine:MoveToFront() end end)

        safe(function() if w.MoveToFront then w:MoveToFront() end end)
        h.hLine, h.vLine = hLine, vLine
    end

    self.hl = h
end

local function updateTracers(self)
    local h = self.hl
    if not h or not h.widget then return end
    local p = localPos(h.widget)
    if not p then return end
    if h.hLine then safe(function() h.hLine:SetPosition(p.x, p.y) end) end
    if h.vLine then safe(function() h.vLine:SetPosition(p.x, p.y) end) end
end

---------------------------------------------------------------- mw_macro inject
-- The coordinates live ONLY in mw_bp_pos. mw_macro gets exactly one single-line apply snippet that
-- reads that file at run time. This function never adds a second copy: it recognises the existing
-- one, replaces it in place if it is an older version, and sweeps up broken leftovers.
local function isApplyLine(line)
    if line:sub(1, #APPLY_OLD_HEAD) == APPLY_OLD_HEAD then return true end
    for _, m in ipairs(APPLY_OLD) do
        if line:find(m, 1, true) then return true end
    end
    return false
end

local function ensureApplyInMacro(cb)
    if rawget(_G,"MQ64_MACRO_LOCK") then if cb then cb("error","запись макросов занята") end;return end
    local token={owner=ThePlayer,at=GetStaticTime and GetStaticTime() or GetTime()}
    rawset(_G,"MQ64_MACRO_LOCK",token)
    local callback=cb;local done=false
    cb=function(state,msg)
        if done then return end;done=true
        if rawget(_G,"MQ64_MACRO_LOCK")==token then rawset(_G,"MQ64_MACRO_LOCK",nil) end
        if callback then callback(state,msg) end
    end
    if type(APPLY_SNIPPET) ~= "string" or #APPLY_SNIPPET < 20 then
        if cb then cb("error", "snippet empty") end
        return
    end
    if APPLY_SNIPPET:find(NL, 1, true) or APPLY_SNIPPET:find(string.char(13), 1, true) then
        -- a line break inside the snippet would split it into broken macro lines
        if cb then cb("error", "snippet contains a line break") end
        return
    end
    local readOK,readErr=pcall(TheSim.GetPersistentString,TheSim,"mw_macro", function(ok, s)
        if ThePlayer~=token.owner then cb("error","сменился игрок");return end
        s = (ok and s) or ""
        local lines, found, pos = {}, {}, nil
        for line in s:gmatch("[^" .. NL .. "\r]+") do
            if isApplyLine(line) then
                found[#found + 1] = line
                pos = pos or (#lines + 1) -- first copy marks where it lives
            else
                lines[#lines + 1] = line
            end
        end
        if #found == 1 and found[1] == APPLY_SNIPPET then
            if cb then cb("present", "already in mw_macro") end
            return
        end
        table.insert(lines, pos or (#lines + 1), APPLY_SNIPPET)
        local function put(k,v,fn)
            if rawget(_G,"MQ64_MACRO_LOCK")~=token or ThePlayer~=token.owner then cb("error","сменился игрок");return end
            token.inflight=true
            local settled=false
            local function finish(ok)
                if settled then return end;settled=true;token.inflight=false;fn(ok)
            end
            local ok=pcall(TheSim.SetPersistentString,TheSim,k,v,false,finish)
            if not ok then finish(false) end
        end
        local function write()
            put("mw_macro", table.concat(lines, NL), function(written)
                if cb then
                    if written==false then cb("error","запись макроса не подтверждена")
                    else cb(#found == 0 and "added" or "updated","макрос сохранён") end
                end
            end)
        end
        if s ~= "" then
            put("mw_macro_sv",s,function(saved)
                if saved==false then if cb then cb("error","не удалось сохранить резервную копию") end;return end
                write()
            end)
        else write() end
    end)
    if not readOK then cb("error",tostring(readErr)) end
end

---------------------------------------------------------------- screen
local function finiteCoord(v)
    return type(v)=="number" and v==v and math.abs(v)<1000000
end
local function windowBounds(sw,sh,bx,by,fit)
    if not (finiteCoord(sw) and finiteCoord(sh) and finiteCoord(bx) and finiteCoord(by) and finiteCoord(fit)) or sw<=0 or sh<=0 or bx<=.001 or by<=.001 or fit<=0 then return nil end
    return math.max(0,sw/(2*bx)-250*fit),math.max(0,sh/(2*by)-169*fit)
end
local function clampWindow(x,y,mx,my)
    if not finiteCoord(x) then x=0 end
    if not finiteCoord(y) then y=0 end
    return math.max(-mx,math.min(mx,x)),math.max(-my,math.min(my,y))
end
-- UITransform world scale measures widget size, not necessarily translation.
-- Measure translation on the attached widget and restore it before the next frame.
local function measure(w)
    local p=w:GetPosition();local q=w:GetWorldPosition()
    if not p or not q then return nil end
    local ok,a=pcall(function()
        w:SetPosition(p.x+16,p.y+16,p.z or 0)
        return w:GetWorldPosition()
    end)
    local restored=pcall(w.SetPosition,w,p.x,p.y,p.z or 0)
    if not ok or not restored or not a then return nil end
    local dx,dy=(a.x-q.x)/16,(a.y-q.y)/16
    if not finiteCoord(dx) or not finiteCoord(dy) or math.abs(dx)<=.001 or math.abs(dy)<=.001 then return nil end
    return {dx=dx,dy=dy,cx=q.x-p.x*dx,cy=q.y-p.y*dy}
end
local function axisClamp(v,center,step,half,extent)
    if not finiteCoord(v) then v=0 end
    if not finiteCoord(center) or not finiteCoord(step) or math.abs(step)<=.001 or not finiteCoord(half) or not finiteCoord(extent) or extent<=0 then return v end
    half=math.max(0,math.min(extent/2,half))
    local pixel=math.max(half,math.min(extent-half,center+v*step))
    return (pixel-center)/step
end
local function mapWindow(m,x,y,sw,sh)
    return axisClamp(x,m.cx,m.dx,m.hx,sw),axisClamp(y,m.cy,m.dy,m.hy,sh)
end
local BP = Class(Screen, function(self)
    Screen._ctor(self, "MWButtonPlacer")
    rawset(_G, "MW_BP_SCREEN", self)
    self.chatOn = false
    self.chatScreen = nil
    self.targets = collect({ includeChat = false })
    self.index = 1
    self.ready = false
    self.dirty = {}
    self.stepIndex = 4
    self.root = self:AddChild(Widget("root"))
    self.root:SetVAnchor(ANCHOR_MIDDLE)
    self.root:SetHAnchor(ANCHOR_MIDDLE)
    self.root:SetScaleMode(SCALEMODE_PROPORTIONAL)
    local function uiNow() return GetStaticTime and GetStaticTime() or GetTime() end
    local ticks={}
    local function periodic(dt,fn)
        ticks[#ticks+1]={dt=dt,fn=fn,next=0}
    end
    local oldUpdate=self.OnUpdate
    self.OnUpdate=function(screen,dt)
        local result
        if oldUpdate then result=oldUpdate(screen,dt) end
        if not screen.inst or not screen.inst:IsValid() then return result end
        local now=uiNow()
        for _,t in ipairs(ticks) do
            if now>=t.next then t.next=now+t.dt;t.fn() end
        end
        return result
    end
    self.uiNow=uiNow
    local function fitScreen()
        if not self.inst or not self.inst:IsValid() then return end
        local sw,sh=TheSim:GetScreenSize()
        if not finiteCoord(sw) or not finiteCoord(sh) or sw<=0 or sh<=0 or (self.sw==sw and self.sh==sh) then return end
        self.root:SetScale(1,1,1)
        local ws=self.root.GetWorldScale and self.root:GetWorldScale()
        local fit=.92
        local bx=ws and math.abs(ws.x) or math.min(sw/1280,sh/720)
        local by=ws and math.abs(ws.y) or bx
        if not finiteCoord(bx) or not finiteCoord(by) or bx<=.001 or by<=.001 then return end
        fit=math.min(fit,sw*.78/(500*bx),sh*.78/(338*by))
        self.root:SetScale(fit,fit,fit);self.uiFit,self.sw,self.sh=fit,sw,sh
        local p=self.root:GetPosition();local scale=self.root:GetWorldScale()
        local map=measure(self.root)
        if not map then
            local q=self.root:GetWorldPosition()
            map={dx=bx,dy=by,cx=q.x-p.x*bx,cy=q.y-p.y*by}
        end
        map.hx=250*(scale and math.abs(scale.x) or bx*fit);map.hy=169*(scale and math.abs(scale.y) or by*fit)
        self.windowMap=map;self.baseX,self.baseY=map.dx,map.dy
        local x,y=mapWindow(map,p.x,p.y,sw,sh);self.root:SetPosition(x,y,0)
        if self.clearDrag then self.clearDrag() end
        if self.rememberWindow then self.rememberWindow() end
    end
    local savedWindow=rawget(_G,"MQ53_EDITOR_WINDOW") or {}
    self.root:SetPosition(finiteCoord(savedWindow.x) and savedWindow.x or 0,finiteCoord(savedWindow.y) and savedWindow.y or 0,0)
    -- Screen is attached to screenroot only during PushScreen. Refit after activation.
    local oldActive=self.OnBecomeActive
    self.OnBecomeActive=function(screen)
        if oldActive then oldActive(screen) end
        self.sw,self.sh,self.padW,self.padH=nil,nil,nil,nil
        fitScreen()
    end
    periodic(.5,fitScreen)

    self.backdrops={}
    self.windowAlpha=math.max(0,math.min(.65,tonumber(savedWindow.alpha) or .15))
    local function shade(x,y,w,h,r,g,b,m)
        local v=mkBox(self.root,x,y,w,h,self.windowAlpha*m);v:SetTint(r,g,b,self.windowAlpha*m)
        self.backdrops[#self.backdrops+1]={v,r,g,b,m};return v
    end
    shade(0,0,500,338,.08,.05,.025,1)
    shade(0,139,494,54,.16,.10,.045,1.5)
    self.dragHandle=mkBtn(self.root,-83,139,320,48,"Переместить окно",function() end)
    local alphaButton
    alphaButton=mkBtn(self.root,122,139,76,48,"Фон "..math.floor(self.windowAlpha*100+.5).."%",function()
        local vals={0,.15,.35,.65};local i=1;for j,v in ipairs(vals) do if math.abs(self.windowAlpha-v)<.02 then i=j;break end end
        self.windowAlpha=vals[i%#vals+1]
        for _,q in ipairs(self.backdrops) do q[1]:SetTint(q[2],q[3],q[4],math.min(1,self.windowAlpha*q[5])) end
        for child in pairs(alphaButton.children or {}) do if child.SetString then child:SetString("Фон "..math.floor(self.windowAlpha*100+.5).."%") end end
        if self.rememberWindow then self.rememberWindow() end
    end)
    mkBtn(self.root,204,139,76,48,"↔",function() if self.dockWindow then self.dockWindow() end end)
    mkBtn(self.root,-216,82,60,48,"‹",function() self:Select(-1) end)
    self.name=mkText(self.root,-35,82,23,"Загрузка...",290,{.94,.96,1,1})
    mkBtn(self.root,140,82,100,48,"Список",function() self:PickTarget(1) end)
    mkBtn(self.root,216,82,48,48,"›",function() self:Select(1) end)
    self.moveBtn=mkBtn(self.root,-163,29,150,46,"Пальцем",function() if self.toggleFinger then self.toggleFinger(not self.fingerMode) end end,{.29,.43,.33,1})
    mkBtn(self.root,0,29,150,46,"Видимость",function() self:ToggleVisibility() end)
    mkBtn(self.root,163,29,150,46,"Обновить",function() self:Rescan() end)
    mkText(self.root,-125,-10,22,"Размер",230,{.88,.93,.87,1})
    mkText(self.root,125,-10,22,"Непрозрачность",230,{.88,.93,.87,1})
    mkBtn(self.root,-214,-48,66,46,"−",function() self:SetSizeMult((self:SizeMult() or 1)-.05) end)
    self.slVal=mkText(self.root,-125,-48,26,"100%",100,{.89,.94,.86,1})
    mkBtn(self.root,-36,-48,66,46,"+",function() self:SetSizeMult((self:SizeMult() or 1)+.05) end)
    mkBtn(self.root,36,-48,66,46,"−",function() self:SetAlphaMult((self:AlphaMult() or 1)-.05) end)
    self.alphaVal=mkText(self.root,125,-48,26,"100%",100,{.89,.94,.86,1})
    mkBtn(self.root,214,-48,66,46,"+",function() self:SetAlphaMult((self:AlphaMult() or 1)+.05) end)
    self.stepText=mkText(self.root,0,0,22,"",100);self.stepText:Hide()
    self.posText=mkText(self.root,0,-85,22,"",480,{.82,.88,.94,1})
    self.hintText=mkText(self.root,0,-107,22,"",480,{.7,.78,.88,1})
    mkBtn(self.root,-195,-143,102,46,"Сброс",function() self:ResetCurrent() end)
    mkBtn(self.root,-87,-143,106,46,"Стандарт",function() self:DefaultCurrent() end)
    mkBtn(self.root,32,-143,124,46,"Сохранить",function() self:SavePos() end,{.29,.43,.33,1})
    mkBtn(self.root,171,-143,146,46,"Закрыть",function() if not self.saving then self:DismissChat();TheFrontEnd:PopScreen(self) end end,{.36,.24,.25,1})
    self.chatBtn=mkBtn(self.root,0,0,100,44,"Чат: выкл",function() self:ToggleChat() end);self.chatBtn:Hide()
    self.dragState=nil
    self.clearDrag=function() self.dragState=nil end
    self.rememberWindow=function()
        local q=self.root:GetPosition()
        rawset(_G,"MQ53_EDITOR_WINDOW",{x=q.x,y=q.y,alpha=self.windowAlpha})
    end
    local function moveWindow(x,y)
        local sw,sh=TheSim:GetScreenSize();local m=self.windowMap
        if not m or not finiteCoord(sw) or not finiteCoord(sh) or sw<=0 or sh<=0 then return end
        x,y=mapWindow(m,x,y,sw,sh);self.root:SetPosition(x,y,0)
        self.rememberWindow()
    end
    self.moveWindow=moveWindow
    local dock=0
    self.dockWindow=function()
        self.clearDrag();dock=dock%5+1
        local sw,sh=TheSim:GetScreenSize();local m=self.windowMap
        if not m or not finiteCoord(sw) or not finiteCoord(sh) then return end
        local corners={{m.hx,sh-m.hy},{sw-m.hx,sh-m.hy},{sw-m.hx,m.hy},{m.hx,m.hy},{sw/2,sh/2}}
        local c=corners[dock];moveWindow((c[1]-m.cx)/m.dx,(c[2]-m.cy)/m.dy)
    end
    -- Capture empty screen space only in item-placement mode, behind the panel.
    self.fingerPad=self:AddChild(ImageButton("images/global.xml","square.tex","square.tex","square.tex"))
    self.fingerPad:SetHAnchor(ANCHOR_MIDDLE);self.fingerPad:SetVAnchor(ANCHOR_MIDDLE)
    self.fingerPad:SetScaleMode(SCALEMODE_PROPORTIONAL);self.fingerPad:SetPosition(0,0,0)
    self.fingerPad.scale_on_focus=false;self.fingerPad.move_on_click=false
    if self.fingerPad.SetFocusScale then self.fingerPad:SetFocusScale(1,1,1) end
    self.fingerPad.image:SetTint(0,0,0,.015)
    if self.fingerPad.SetImageNormalColour then self.fingerPad:SetImageNormalColour(0,0,0,.015) end
    if self.fingerPad.SetImageFocusColour then self.fingerPad:SetImageFocusColour(0,0,0,.015) end
    self.fingerPad:Hide()
    local coord=finiteCoord
    local function coords(x,y)
        if coord(x) and coord(y) then return x,y end
        if type(x)=="table" or type(x)=="userdata" then
            local ok,a,b=pcall(function() return x.x,x.y end)
            if ok and coord(a) and coord(b) then return a,b end
        end
    end
    local function cursor()
        local ok,p=pcall(TheInput.GetScreenPosition,TheInput)
        if ok then return coords(p) end
    end
    local function inside(w,x,y,hw,hh)
        if not w or w.shown==false or not coord(x) or not coord(y) then return false end
        local p=w:GetWorldPosition();local sc=w:GetWorldScale()
        return p and sc and math.abs(x-p.x)<=hw*math.abs(sc.x) and math.abs(y-p.y)<=hh*math.abs(sc.y)
    end
    local function fitPad()
        local W,H=TheSim:GetScreenSize();local sc=self.fingerPad:GetWorldScale()
        if not W or not H or not sc or math.abs(sc.x)<.001 or math.abs(sc.y)<.001 then return end
        local ww,hh=W/math.abs(sc.x),H/math.abs(sc.y)
        if self.padW==ww and self.padH==hh then return end;self.padW,self.padH=ww,hh
        if self.fingerPad.ForceImageSize then self.fingerPad:ForceImageSize(ww,hh) else self.fingerPad.size_x=ww;self.fingerPad.size_y=hh;self.fingerPad.image:ScaleToSize(ww,hh) end
    end
    self.toggleFinger=function(on)
        if on and (self.saving or not self.ready or not self:Current()) then return end
        self.clearDrag();self.fingerMode=not not on
        if on then fitPad();self.fingerPad:Show();self.root:MoveToFront()
        else self.fingerPad:Hide() end
        for child in pairs(self.moveBtn.children or {}) do if child.SetString then child:SetString(on and "Готово" or "Пальцем") end end
        self:Update()
    end
    local function active()
        return self.inst and self.inst:IsValid() and TheFrontEnd:GetActiveScreen()==self
    end
    local function moveItem(d,x,y)
        local item=self:Current()
        if not item or item.widget~=d.widget or not isWidget(d.widget) or d.widget.parent~=d.parent then return false end
        local sc=d.map or measure(d.widget)
        if not sc or math.abs(sc.dx)<.001 or math.abs(sc.dy)<.001 then return false end
        local W,H=TheSim:GetScreenSize()
        if not W or not H or W<36 or H<36 then return false end
        local worldX=math.max(18,math.min(W-18,x+d.ox))
        local worldY=math.max(18,math.min(H-18,y+d.oy))
        local q=d.widget:GetWorldPosition();local lp=localPos(d.widget)
        if not q or not lp then return false end
        local ok=pcall(d.widget.SetPosition,d.widget,lp.x+(worldX-q.x)/sc.dx,lp.y+(worldY-q.y)/sc.dy,lp.z or 0)
        if ok then self:MarkDirty(item);updateTracers(self);self.hintText:SetString("Есть изменения • Сохранить") end
        return ok
    end
    local function beginDrag(id,x,y)
        x,y=coords(x,y)
        if id==nil or not active() or not x then return false end
        local now=uiNow();local d=self.dragState
        if d then
            if id==d.id then return true end
            if id~="mouse" and d.id=="mouse" and math.abs(x-d.lastX)<=36 and math.abs(y-d.lastY)<=36 then
                d.id=id;d.native=true;d.nativeAt=now;d.mouse=true;return true
            end
            if id=="mouse" and d.native and math.abs(x-d.lastX)<=36 and math.abs(y-d.lastY)<=36 then d.mouse=true;return true end
            return false
        end
        -- New down is a new transaction, even immediately after a release.
        self.lastRelease=nil
        local q=self.root:GetWorldPosition();local pos=self.root:GetPosition()
        local sc=self.root:GetWorldScale()
        if q and pos and sc and math.abs(sc.x)>.001 and math.abs(sc.y)>.001 and inside(self.dragHandle,x,y,160,24) then
            d={kind="window",rx=pos.x,ry=pos.y,bx=self.baseX or 1,by=self.baseY or 1}
        elseif self.fingerMode and not self.saving and self.ready and not inside(self.root,x,y,250,169) then
            local item=self:Current();local w=item and item.widget
            if not w or not w.parent or not isWidget(w) then return false end
            local wp=w:GetWorldPosition();if not wp then return false end
            local near=math.abs(x-wp.x)<=75 and math.abs(y-wp.y)<=75
            local map=measure(w)
            if not map then local sc=w.parent:GetWorldScale();if not sc or math.abs(sc.x)<.001 or math.abs(sc.y)<.001 then return false end;map={dx=sc.x,dy=sc.y} end
            d={kind="item",widget=w,parent=w.parent,map=map,ox=near and wp.x-x or 0,oy=near and wp.y-y or 0,place=not near}
        else return false end
        d.id=id;d.native=id~="mouse";d.mouse=id=="mouse";d.x=x;d.y=y;d.lastX=x;d.lastY=y;d.at=now;d.nativeAt=d.native and now or nil
        self.dragState=d
        if d.place and not moveItem(d,x,y) then self.clearDrag() end
        return true
    end
    local function drag(id,x,y)
        x,y=coords(x,y)
        local d=self.dragState
        if not d or not active() or not x or (self.saving and d.kind~="window") then return false end
        if id~=d.id then
            if id~="mouse" or not d.mouse then return false end
            if d.nativeMoved or d.mouseUp or uiNow()-(d.nativeAt or d.at)<.12 then return true end
        elseif d.native then
            d.nativeAt=uiNow()
            if x~=d.lastX or y~=d.lastY then d.nativeMoved=true;d.mouseUp=nil end
        end
        d.at=uiNow()
        if x==d.lastX and y==d.lastY then return true end
        d.lastX,d.lastY=x,y
        if math.abs(x-d.x)+math.abs(y-d.y)>5 then d.moved=true end
        if d.kind=="window" then
            if d.moved then moveWindow(d.rx+(x-d.x)/d.bx,d.ry+(y-d.y)/d.by) end
        elseif (d.moved or d.place) and not moveItem(d,x,y) then self.clearDrag() end
        return true
    end
    local function endDrag(id,x,y)
        local d=self.dragState
        if not active() or not d then return false end
        if id=="mouse" and d.native then
            if d.mouse then d.mouseUp=d.mouseUp or uiNow() end
            return true
        end
        if id~=d.id then return false end
        drag(id,x,y)
        self.clearDrag();if active() and not self.saving and d.kind=="item" then self:Update() end
        return true
    end
    local function mouse(button,down,x,y)
        if button~=(MOUSEBUTTON_LEFT or 1000) then return false end
        x,y=coords(x,y);if not x then x,y=cursor() end
        if down then return beginDrag("mouse",x,y) end
        return endDrag("mouse",x,y)
    end
    local previousMouse=self.OnMouseButton
    self.OnMouseButton=function(screen,button,down,x,y)
        if button==(MOUSEBUTTON_LEFT or 1000) then self.screenMouse={down=down,at=uiNow()} end
        if mouse(button,down,x,y) then return true end
        if previousMouse then return previousMouse(screen,button,down,x,y) end
    end
    self.fingerControl=function(c,down)
        if c~=CONTROL_PRIMARY and c~=CONTROL_ACCEPT then return false end
        local x,y=cursor()
        if down then
            -- Do not steal normal button focus when a mobile port keeps stale cursor coordinates.
            local focus=self.GetDeepestFocus and self:GetDeepestFocus()
            local w=focus;local onHandle,onPad=false,false
            while w and w~=self do
                if w==self.dragHandle then onHandle=true end
                if w==self.fingerPad then onPad=true end
                if w==self.root and not onHandle then
                    if not self.dragState then self.controlCaptured=false;return false end
                    break
                end
                w=w.parent
            end
            if onHandle and not x then local q=self.dragHandle:GetWorldPosition();if q then x,y=q.x,q.y end end
            local captured=self.dragState~=nil or beginDrag("mouse",x,y)
            self.controlCaptured=captured
            return captured
        end
        local captured=self.controlCaptured
        self.controlCaptured=nil
        if self.dragState then return endDrag("mouse",x,y) or captured==true end
        return captured==true
    end
    local oldPadControl=self.fingerPad.OnControl
    self.fingerPad.OnControl=function(widget,c,down)
        if self.fingerMode and self.fingerControl(c,down) then return true end
        if oldPadControl then return oldPadControl(widget,c,down) end
    end
    self.fingerPad:SetOnClick(function() end)
    periodic(.5,function() if self.fingerMode then fitPad() end end)
    self.touchHandlers={}
    local function listen(method,fn)
        if type(TheInput[method])~="function" then return end
        local ok,h=pcall(TheInput[method],TheInput,fn)
        if ok and h then self.touchHandlers[#self.touchHandlers+1]=h end
    end
    local function cancel(id)
        local d=self.dragState
        if d and (id==nil or id==d.id) then
            self.clearDrag()
        end
    end
    listen("AddTouchStartHandler",beginDrag)
    listen("AddTouchMoveHandler",drag)
    listen("AddTouchEndHandler",endDrag)
    listen("AddTouchCancelHandler",cancel)
    -- Desktop sends the screen event first; mobile ports may only emit the global event.
    listen("AddMouseButtonHandler",function(button,down,x,y)
        if button~=(MOUSEBUTTON_LEFT or 1000) then return end
        local last=self.screenMouse
        if last and last.down==down and uiNow()-last.at<.05 then self.screenMouse=nil;return end
        mouse(button,down,x,y)
    end)
    listen("AddMoveHandler",function(x,y) drag("mouse",x,y) end)
    local oldStart,oldMove,oldEnd,oldCancel=self.OnTouchStart,self.OnTouchMove,self.OnTouchEnd,self.OnTouchCancel
    self.OnTouchStart=function(screen,id,x,y) if beginDrag(id,x,y) or self.dragState then return true end;if oldStart then return oldStart(screen,id,x,y) end end
    self.OnTouchMove=function(screen,id,x,y) if drag(id,x,y) or self.dragState then return true end;if oldMove then return oldMove(screen,id,x,y) end end
    self.OnTouchEnd=function(screen,id,x,y) if endDrag(id,x,y) or self.dragState then return true end;if oldEnd then return oldEnd(screen,id,x,y) end end
    self.OnTouchCancel=function(screen,id) cancel(id);if oldCancel then return oldCancel(screen,id) end end
    local oldInactive=self.OnBecomeInactive
    self.OnBecomeInactive=function(screen)
        self.controlCaptured=nil;self.screenMouse=nil
        self.clearDrag()
        if oldInactive then return oldInactive(screen) end
    end
    local handle=self.dragHandle;local oldControl=handle.OnControl
    handle.OnControl=function(widget,c,down)
        if (c==CONTROL_PRIMARY or c==CONTROL_ACCEPT) and self.fingerControl(c,down) then return true end
        if oldControl then return oldControl(widget,c,down) end
    end
    -- UI static clock keeps moving when the simulation is paused.
    periodic(.033,function()
        local d=self.dragState;if not d then return end
        if not active() then self.clearDrag();return end
        local now=uiNow()
        if d.native then
            if d.mouseUp and now-math.max(d.mouseUp,d.nativeAt or 0)>.8 then endDrag(d.id);return end
            if now-d.at>30 then cancel(d.id);return end
            if d.mouse and not d.nativeMoved and not d.mouseUp then local x,y=cursor();if x then drag("mouse",x,y) end end
            return
        end
        local ok,down=pcall(function() return TheInput:IsMouseDown(MOUSEBUTTON_LEFT or 1000) end)
        if ok and down then d.mouseObserved=true
        elseif ok and not down and d.mouseObserved then endDrag("mouse");return end
        if now-d.at>15 and not (ok and down) then cancel("mouse");return end
        local x,y=cursor();if x then drag("mouse",x,y) end
    end)

    local readyStart=uiNow()
    local waitingReady=false
    local function ready()
            if not self.inst or not self.inst:IsValid() then return end
            if rawget(_G,"MQ45_OPACITY_APPLY") and not rawget(_G,"MQ45_OPACITY_READY") then
                if uiNow()-readyStart<8 then waitingReady=true else waitingReady=false;self.name:SetString("Настройки не загрузились");self.hintText:SetString("Закрой и открой редактор снова") end;return
            end
            waitingReady=false;self.ready=true
            MW_ApplyPos()
            self:Rescan()
    end
    periodic(.2,function()
        if waitingReady then ready() end
        if self.rescanRetry and uiNow()>=self.rescanRetry then self.rescanRetry=false;self:Rescan() end
        if self.ready and not self.saving and not self.dragState and #self.targets>0 and not self:Current() then self:Rescan() end
    end)
    if rawget(_G,"MQ4_HUD_CACHE_READY") then ready() else loadPos(function()
        loadScale(function()
            if not self.inst or not self.inst:IsValid() then return end
            rawset(_G,"MQ4_HUD_CACHE_READY",true);ready()
        end)
    end) end
    self:Update()
end)

function BP:PickTarget(page)
 if not self.ready or self.saving then return end
 local pages=math.max(1,math.ceil(#self.targets/4));page=math.max(1,math.min(pages,page or 1))
 if self.clearDrag then self.clearDrag() end
 local picker=Screen("QoLHUDPicker")
 local root=picker:AddChild(Widget("root"));root:SetHAnchor(ANCHOR_MIDDLE);root:SetVAnchor(ANCHOR_MIDDLE);root:SetScaleMode(SCALEMODE_PROPORTIONAL)
 local sw,sh=TheSim:GetScreenSize();local ws=root.GetWorldScale and root:GetWorldScale()
 if ws and ws.x>0 and ws.y>0 then local f=math.min(1,sw*.92/(580*ws.x),sh*.92/(430*ws.y));root:SetScale(f,f,f) end
 local frame=rawget(_G,"MQ50_FRAME");if frame then frame(root,0,0,576,418) else mkBox(root,0,0,576,418,.99) end
 mkText(root,0,164,28,"Выбор элемента HUD",550,{.94,.96,1,1})
 local function close() if TheFrontEnd:GetActiveScreen()==picker then TheFrontEnd:PopScreen(picker) end end
 for i=(page-1)*4+1,math.min(page*4,#self.targets) do
  local idx=i;local item=self.targets[i]
  mkBtn(root,0,109-(i-(page-1)*4-1)*55,526,48,prettyName(item.label),function()
   close();if self.inst and self.inst:IsValid() then self.index=idx;self:Update() end
  end)
 end
 mkBtn(root,-190,-154,80,48,"‹",function() close();if self.inst and self.inst:IsValid() then self:PickTarget(math.max(1,page-1)) end end)
 mkText(root,-70,-154,23,page.." / "..pages,116,{.94,.96,1,1})
 mkBtn(root,44,-154,80,48,"›",function() close();if self.inst and self.inst:IsValid() then self:PickTarget(math.min(pages,page+1)) end end)
 mkBtn(root,186,-154,166,48,"Назад",close)
 mkBtn(root,0,-103,210,42,self.chatOn and "HUD" or "Чат",function() close();if self.inst and self.inst:IsValid() then self:ToggleChat() end end)
 local base=picker.OnControl
 picker.OnControl=function(screen,c,down) if base and base(screen,c,down) then return true end;if c==CONTROL_CANCEL and not down then close();return true end end
 TheFrontEnd:PushScreen(picker)
end
function BP:ToggleVisibility()
 if not self.ready or self.saving then return end
 local item=self:Current();if not item then return end
 local f=rawget(_G,"MQ47_CUSTOM_TOGGLE")
 if not f then self.hintText:SetString("Профили HUD недоступны");return end
 local ok,msg=f(item.label)
 self.hintText:SetString(msg or (ok and "Настройка записана" or "Элемент не поддерживается"))
end
function BP:Current()
    local item=self.targets[self.index];if item and isWidget(item.widget) then return item end
end

-- Reset current button to its saved position; keep highlight + tracers
function BP:DefaultCurrent()
    if not self.ready or self.saving then return end
    local item=self:Current();if not item then return end
    local w=item.widget;local q=w.MW_defaultpos
    if not q then self.hintText:SetString("Исходное положение недоступно");return end
    local ok=pcall(function() w:SetPosition(q.x,q.y,0);setScaleOn(w,baseOf(item.label,w));w.MW_mult=1 end)
    if not ok then self.hintText:SetString("Не удалось восстановить исходный вид");return end
    applyAlpha(item.label,w,1);self:MarkDirty(item)
    if self.dirty[item.label] then self.dirty[item.label].defaults=true end
    updateTracers(self);self:Update();self.hintText:SetString("Стандартный вид • нажми Сохранить")
end
function BP:ResetCurrent()
    if not self.ready or self.saving then return end
    local item = self:Current()
    if not item then
        self.posText:SetString("Nothing selected.")
        return
    end
    local t = rawget(_G, "MW_BP_POS") or {}
    local o = t[item.label] or item.widget.MW_defaultpos
    -- size goes back to the saved size (or the button's own size if none is saved)
    local st = rawget(_G, "MW_BP_SCALE") or {}
    local mult = st[item.label] or 1
    applyAlpha(item.label,item.widget,(rawget(_G,"MW_BP_ALPHA") or {})[item.label] or 1)
    item.widget.MW_mult = mult
    pcall(function() setScaleOn(item.widget, baseOf(item.label, item.widget) * mult) end)
    if not o then
        self:MarkDirty(item)
        updateTracers(self)
        self:Update()
        self.posText:SetString("No saved position for " .. item.label .. " (size reset).")
        return
    end
    local ok = pcall(function() item.widget:SetPosition(o.x, o.y) end)
    if not ok then
        self.posText:SetString("Could not reset this widget.")
        return
    end
    self.dirty[item.label]=nil
    updateTracers(self)
    self:Update()
    self.posText:SetString("Восстановлены сохранённые настройки")
end

-- Full rescan of widget list (does not move anything)
function BP:Rescan()
    if self.saving then return end
    if self.clearDrag then self.clearDrag() end
    local requested=rawget(_G,"MQ202_EDIT_TARGET")
    rawset(_G,"MQ202_EDIT_TARGET",nil)
    local previous=self.targets and self.targets[self.index]
    local oldLabel = requested or (previous and previous.label)
    local keep = self:Current() and self:Current().widget
    self.targets = collect({ includeChat = self.chatOn })
    for _,v in ipairs(self.targets) do local d=self.dirty[v.label];if d and d.w~=v.widget then d.w=v.widget;safe(function() v.widget:SetPosition(d.x,d.y);if d.m then setScaleOn(v.widget,baseOf(v.label,v.widget)*d.m);v.widget.MW_mult=d.m end;applyAlpha(v.label,v.widget,d.a) end) end end
    self.index = 1
    if oldLabel then
        for i, v in ipairs(self.targets) do
            if v.label == oldLabel or (not requested and v.widget == keep) then self.index = i break end
        end
    end
    -- Retry only once through the frontend's clock, never a gameplay task while paused.
    if #self.targets==0 and self.rescanRetry==nil then self.rescanRetry=(self.uiNow and self.uiNow() or GetTime())+.2
    elseif #self.targets>0 then self.rescanRetry=nil end
    self:Update()
    self.posText:SetString("Найдено элементов: "..#self.targets..(self.chatOn and " • чат" or ""))
end

function BP:SetChatBtnLabel(on)
    local label = on and "Чат: вкл" or "Чат: выкл"
    safe(function()
        for c in pairs(self.chatBtn.children or {}) do
            if c.SetString then c:SetString(label) end
        end
    end)
end

-- Insert a screen into the stack UNDER the placer so we stay active and draw on top.
function BP:InsertChatUnderSelf(screen)
    local fe = TheFrontEnd
    local stack = fe and fe.screenstack
    if type(stack) ~= "table" then
        safe(function() fe:PushScreen(screen) end)
        return
    end
    local idx
    for i, s in ipairs(stack) do
        if s == self then idx = i break end
    end
    if not idx then
        safe(function() fe:PushScreen(screen) end)
        return
    end
    -- Properly open the screen without making it active
    safe(function()
        if screen.OnBecomeActive then
            -- skip OnBecomeActive so it does not steal focus
        end
        screen:Show()
    end)
    table.insert(stack, idx, screen)
    self.chatScreen = screen
    self.chatInserted = true
end

function BP:DismissChat()
    if not self.chatScreen and not self.chatOn then return end
    local fe = TheFrontEnd
    local stack = fe and fe.screenstack
    local chat = self.chatScreen
    local inserted=self.chatInserted
    self.chatOn = false
    self.chatScreen = nil
    self:SetChatBtnLabel(false)

    if not chat or not inserted then self.chatInserted=false;return end

    -- Remove from stack without relying on it being active
    if type(stack) == "table" then
        for i = #stack, 1, -1 do
            if stack[i] == chat then
                table.remove(stack, i)
                break
            end
        end
    end
    -- If it somehow became active, pop it
    safe(function()
        if fe:GetActiveScreen() == chat then
            fe:PopScreen()
        end
    end)
    safe(function() chat:StopUpdating() end)
    safe(function()
        if chat.OnDestroy then chat:OnDestroy() end
    end)
    safe(function() chat:Kill() end)
    self.chatInserted = false
end

function BP:ToggleChat()
    if not self.ready or self.saving then return end
    if self.chatOn then
        self:DismissChat()
        self:Rescan()
        self.posText:SetString("Chat closed — back to HUD buttons.")
        return
    end

    self.chatOn = true
    self:SetChatBtnLabel(true)

    -- Already have a chat screen on the stack?
    local existing = nil
    local fe = TheFrontEnd
    if fe and fe.screenstack then
        for i = 1, #fe.screenstack do
            local s = fe.screenstack[i]
            local n = tostring(s and s.name or ""):lower()
            if s and s ~= self and n:find("chat", 1, true) then
                existing = s
                break
            end
        end
    end

    if existing then
        self.chatScreen = existing
        self.chatInserted = false
        safe(function() existing:Show() end)
        -- Ensure we (placer) remain the active / top screen
        if fe:GetActiveScreen() ~= self then
            -- move self to top if possible
            local stack = fe.screenstack
            for i = #stack, 1, -1 do
                if stack[i] == self then
                    table.remove(stack, i)
                    break
                end
            end
            stack[#stack + 1] = self
        end
        self:Rescan()
        safe(function()
            local tpos = rawget(_G, "MW_BP_POS") or {}
            for _, item in ipairs(self.targets) do
                local o = tpos[item.label]
                local d=self.dirty[item.label]
                if d then pcall(function() item.widget:SetPosition(d.x,d.y);if d.m then setScaleOn(item.widget,baseOf(item.label,item.widget)*d.m);item.widget.MW_mult=d.m end end);d.w=item.widget
                else if o then pcall(function() item.widget:SetPosition(o.x,o.y) end) end;applyScaleTo(item.label,item.widget) end
            end
        end)
        self.posText:SetString("Chat shown under placer. Only chat buttons listed.")
        return
    end

    local ok, CS = pcall(function() return require "screens/chatinputscreen" end)
    if not ok or not CS then
        self.chatOn = false
        self:SetChatBtnLabel(false)
        self.posText:SetString("Could not load chatinputscreen.")
        return
    end

    local screen
    local ok2, err = pcall(function() screen = CS() end)
    if not ok2 or not screen then
        self.chatOn = false
        self:SetChatBtnLabel(false)
        self.posText:SetString("Chat screen create failed: " .. tostring(err))
        return
    end

    -- ChatInputScreen:DoInit() calls SetAutopaused(true) and EnableDebugToggle(false); only its own
    -- Close() undoes that, and we never call Close() (we pull it off the stack by hand). Remember to undo it.
    self.chatMade = (self.chatMade or 0) + 1
    self:InsertChatUnderSelf(screen)

    -- Let _ctor hooks finish (Day / Fig buttons)
    if self.inst then
        self.inst:DoTaskInTime(0.1, function()
            if not self.inst or not self.inst:IsValid() or not self.chatOn or self.chatScreen~=screen then return end
            self:Rescan()
            -- Re-apply any saved Chat.* positions now that widgets exist
            safe(function()
                local tpos = rawget(_G, "MW_BP_POS") or {}
                for _, item in ipairs(self.targets) do
                    local o = tpos[item.label]
                    local d=self.dirty[item.label]
                if d then pcall(function() item.widget:SetPosition(d.x,d.y);if d.m then setScaleOn(item.widget,baseOf(item.label,item.widget)*d.m);item.widget.MW_mult=d.m end end);d.w=item.widget
                else if o then pcall(function() item.widget:SetPosition(o.x,o.y) end) end;applyScaleTo(item.label,item.widget) end
                end
            end)
            local n = #self.targets
            self.posText:SetString("Chat under placer — " .. n .. " chat button(s).")
        end)
    else
        self:Rescan()
    end
end

function BP:Select(delta)
    if self.saving or not self.ready then return end
    -- drop any in-progress slider/panel drag so size does not jump on the newly selected button
    if self.clearDrag then self.clearDrag() end
    local n = #self.targets
    if n > 0 then self.index = ((self.index - 1 + delta) % n) + 1 end
    self:Update()
end

function BP:ChangeStep(delta)
    self.stepIndex = math.max(1, math.min(#STEPS, self.stepIndex + delta))
    self:Update()
end

local SIZE_MIN, SIZE_MAX = .35, 2.5
local function maxSize(item) return math.max(.35,math.min(SIZE_MAX,tonumber(item and item.widget.MW_maxMult) or SIZE_MAX)) end

-- current size as a multiple of the button's own scale (1 = untouched)
function BP:SizeMult()
    local item = self:Current()
    if not item then return nil end
    if item.widget.MW_mult then return item.widget.MW_mult end
    local base = baseOf(item.label, item.widget)
    local cur = scaleOf(item.widget)
    if not cur or not base or base <= 0 then return nil end
    return cur / base
end

function BP:SetSizeMult(m)
    if not self.ready or self.saving then return end
    local item = self:Current()
    if not item then return end
    m = math.min(maxSize(item),math.floor(math.max(SIZE_MIN,math.min(maxSize(item),m))*100+.5)/100)
    local base = baseOf(item.label, item.widget)
    local ok = pcall(function()
        setScaleOn(item.widget, base * m)
        item.widget.MW_mult = m
    end)
    if not ok then
        self.posText:SetString("Размер не изменён.")
        return
    end
    self:MarkDirty(item)
    updateTracers(self)
    self:UpdateSlider();self.hintText:SetString("Есть изменения • Сохранить")
end

function BP:SetSizeT(t)
    t = math.max(0, math.min(1, t))
    self:SetSizeMult(SIZE_MIN * (SIZE_MAX / SIZE_MIN) ^ t)
end

function BP:AlphaMult()
 local item=self:Current();return item and alphaOf(item.label,item.widget) or nil
end
function BP:SetAlphaMult(a)
 if not self.ready or self.saving then return end
 local item=self:Current();if not item then return end
 a=math.floor(math.max(.15,math.min(1,a))*100+.5)/100
 if applyAlpha(item.label,item.widget,a) then self:MarkDirty(item);self:UpdateSlider();self.hintText:SetString("Есть изменения • Сохранить") else self.posText:SetString("Прозрачность недоступна") end
end
function BP:UpdateSlider()
    if not self.slVal then return end
    local a=self:AlphaMult();if self.alphaVal then self.alphaVal:SetString(a and string.format("%d%%",math.floor(a*100+.5)) or "—") end
    local m=self:SizeMult()
    self.slVal:SetString(m and string.format("%d%%",math.floor(m*100+.5)) or "—")
end

function BP:Nudge(dx, dy)
    if not self.ready or self.saving then return end
    local item = self:Current()
    if not item then self:Update(); return end
    local w = item.widget
    local p = localPos(w)
    if not p then
        self.posText:SetString("Widget gone — tap Rescan.")
        return
    end
    local scale = 1
    safe(function()
        local parent=w.parent
        local s=parent.GetWorldScale and parent:GetWorldScale() or parent:GetScale()
        if s and s.x and math.abs(s.x) > .0001 then scale = math.abs(s.x) end
    end)
    local step = STEPS[self.stepIndex]
    local ok = pcall(function() w:SetPosition(p.x + dx * step / scale, p.y + dy * step / scale) end)
    if not ok then
        self.posText:SetString("Could not move this widget.")
        return
    end
    self:MarkDirty(item)
    self:Update()
end

function BP:MarkDirty(item)
    local q=localPos(item.widget)
    if q then self.dirty[item.label]={x=q.x,y=q.y,m=item.widget.MW_mult,a=alphaOf(item.label,item.widget),w=item.widget} end
end

function BP:SavePos()
    if not self.ready or self.saving then return end
    if rawget(_G,"MQ64_MACRO_LOCK") then self.hintText:SetString("Дождись сохранения макросов");return end
    if self.toggleFinger and self.fingerMode then self.toggleFinger(false) elseif self.clearDrag then self.clearDrag() end
    local owner=ThePlayer
    local token={}
    self.saving=true
    rawset(_G,"MQ4_HUD_SAVING",token)
    local pos,sc,alpha={},{},{}
    for k,v in pairs(rawget(_G,"MW_BP_ALPHA") or {}) do alpha[k]=v end
    for k,v in pairs(rawget(_G,"MW_BP_POS") or {}) do pos[k]=v end
    for k,v in pairs(rawget(_G,"MW_BP_SCALE") or {}) do sc[k]=v end
    local n=0
    for key,v in pairs(self.dirty) do
        if v.defaults then pos[key]=nil;sc[key]=nil;alpha[key]=nil
        else pos[key]={x=v.x,y=v.y};if v.m then sc[key]=v.m end;if v.a then alpha[key]=v.a<1 and v.a or nil end end
        n=n+1
    end
    local function active() return ThePlayer==owner and not self.destroying and self.inst and self.inst:IsValid() end
    local settled=false
    local function finish(ok,why)
        if settled then return end;settled=true
        if rawget(_G,"MQ4_HUD_SAVING")==token then rawset(_G,"MQ4_HUD_SAVING",nil) end
        self.saving=false
        if ThePlayer~=owner then return end
        if ok then
            rawset(_G,"MW_BP_POS",pos);rawset(_G,"MW_BP_SCALE",sc);rawset(_G,"MW_BP_ALPHA",alpha)
            self.dirty={}
        end
        if active() then
            self.posText:SetString(ok and ("Сохранено: "..n) or "Не удалось записать настройки")
            self.hintText:SetString(why or "")
        end
    end
    if n==0 then finish(true,"Нет изменений");return end
    self.posText:SetString("Сохранение...")
    local atomic=rawget(_G,"MQ46_LAYOUT_SAVE")
    if atomic then
        local ok,err=pcall(atomic,pos,sc,alpha,function(saved,why)
            if not saved then finish(false,why or "Повтори сохранение");return end
            finish(true,why or "Положение, размер и прозрачность сохранены")
            ensureApplyInMacro(function(state,msg) if state=="error" and active() then self.hintText:SetString("HUD сохранён; макрос: "..tostring(msg)) end end)
        end)
        if not ok then finish(false,tostring(err)) end;return
    end
    savePos(pos,function(ok)
        if ok==false then finish(false,"Повтори сохранение");return end
        saveScale(sc,function(ok2)
            if ok2==false then finish(false,"Повтори сохранение размера");return end
            -- Both disk writes completed. Do not retain references to dead widgets in the cache.
            saveAlpha(alpha,function(ok3)
                if ok3==false then finish(false,"Повтори сохранение прозрачности");return end
                finish(true,"Положение, размер и прозрачность сохранены")
                ensureApplyInMacro(function(state,why)
                    if state=="error" and active() then self.hintText:SetString("HUD сохранён; макрос: "..tostring(why)) end
                end)
            end)
        end)
    end)
end

function BP:Update()
    local item = self:Current()
    rawset(_G,"MQ52_EDIT_TARGET",item and item.label or nil)
    self.stepText:SetString("Шаг: " .. tostring(STEPS[self.stepIndex]) .. " px")

    if not item then
        if self.fingerMode and self.fingerPad then
            self.fingerMode=false;self.fingerPad:Hide()
            for child in pairs(self.moveBtn.children or {}) do if child.SetString then child:SetString("Пальцем") end end
        end
        safe(function() self:UpdateSlider() end)
        clearHighlight(self)
        self.name:SetString("Нет кнопок HUD")
        self.posText:SetString("Включи команды и обнови список.")
        self.hintText:SetString("")
        return
    end

    if not self.ready then self.name:SetString("Загрузка настроек...");return end
    if not self.hl or self.hl.widget ~= item.widget then
        applyHighlight(self, item)
    else
        updateTracers(self)
    end

    safe(function() self:UpdateSlider() end)
    local n = #self.targets
    self.name:SetString(string.format("%s  (%d/%d)", prettyName(item.label), self.index, n))

    local sx, sy, lx, ly = screenOf(item.widget)
    if lx then
        local saved = (rawget(_G, "MW_BP_POS") or {})[item.label]
        self.posText:SetString(string.format("Позиция: %.1f, %.1f%s", lx, ly, saved and not self.dirty[item.label] and "  [сохранено]" or ""))
        if sx then
            local xExpr, yExpr = fracHints(sx, sy)
            local f=rawget(_G,"MQ47_CUSTOM_HIDDEN");local hidden=f and f(item.label)
            self.hintText:SetString(self.dirty[item.label] and "Есть изменения • Сохранить" or hidden and "Скрыт в профиле Custom" or "Изменения видны сразу")
        else
            self.hintText:SetString("")
        end
    else
        self.posText:SetString("Элемент недоступен. Нажми «Обновить».")
        self.hintText:SetString("")
    end
end

function BP:OnControl(control, down)
    if control==CONTROL_CANCEL then
        if not down and not self.saving then
            if self.dragState then self.clearDrag()
            elseif self.fingerMode and self.toggleFinger then self.toggleFinger(false)
            else self:DismissChat();TheFrontEnd:PopScreen(self) end
        end
        return true
    end
    if self.fingerControl and self.fingerControl(control,down) then return true end
    return BP._base.OnControl(self, control, down)
end

function BP:DiscardEdits()
    if not self.saving then
        for key,v in pairs(self.dirty or {}) do
            local w=v.w
            if isWidget(w) then
                local q=(rawget(_G,"MW_BP_POS") or {})[key] or w.MW_defaultpos
                local m=(rawget(_G,"MW_BP_SCALE") or {})[key] or 1
                if q then safe(function() w:SetPosition(q.x,q.y) end) end
                safe(function() setScaleOn(w,baseOf(key,w)*m);w.MW_mult=m end)
                applyAlpha(key,w,(rawget(_G,"MW_BP_ALPHA") or {})[key] or 1)
            end
        end
    end
    if not self.saving then self.dirty={} end
end

function BP:OnDestroy()
    if self.destroying then return end;self.destroying=true
    safe(function() clearHighlight(self) end)
    safe(function() self:DiscardEdits() end)
    -- Must remove chat from the stack first so command screen becomes active and tappable
    safe(function() self:DismissChat() end)
    -- Undo what ChatInputScreen:Close() would have undone (once per chat screen we built).
    local made = self.chatMade or 0
    self.chatMade = 0
    if made > 0 then
        safe(function()
            local sap = rawget(_G, "SetAutopaused")
            if sap then
                for _ = 1, made do sap(false) end
            end
            if TheInput and TheInput.EnableDebugToggle then TheInput:EnableDebugToggle(true) end
        end)
    end
    if self.clearDrag then self.clearDrag() end
    if self.rememberWindow then safe(self.rememberWindow) end
    for _, h in ipairs(self.touchHandlers or {}) do safe(function() h:Remove() end) end
    if rawget(_G, "MW_BP_SCREEN") == self then rawset(_G, "MW_BP_SCREEN", nil);rawset(_G,"MQ52_EDIT_TARGET",nil);rawset(_G,"MQ202_EDIT_TARGET",nil) end
    local hidden = rawget(_G, "MW_BP_HIDDEN_SCREENS")
    rawset(_G, "MW_BP_HIDDEN_SCREENS", nil)
    if hidden then
        for _, s in ipairs(hidden) do safe(function() s:Show() end) end
    end
    local back = rawget(_G, "MW_BP_RETURN_SCREEN")
    rawset(_G, "MW_BP_RETURN_SCREEN", nil)
    if back then safe(function() back:Show() end) end
    local P=ThePlayer
    if P then for _,key in ipairs({"_mq4menu","_mq4kitchen","_mq4store","_mq4mountstats","_mq4kitchenpanel","_mq4recipeguide","_mq4beef2","_mq4cook2","_mq4fire","_mq4buff","_mq4ride","_mq4locallocalburn","_mq4localday","_mq4localgather","_mq4farmtill","_mq4farmfarm","_mq4farmcrop","_mq4farmsmartpot","_mq4farmbook","_mq4auto_speed","_mq4auto_fishing","_mq4auto_heal","_bHUD"}) do local w=P[key];if isWidget(w) and w._mq4present==false then w:Hide() end end end
    if BP._base.OnDestroy then BP._base.OnDestroy(self) end
end

local ok,err=pcall(function() TheFrontEnd:PushScreen(BP()) end)
if not ok then
    local broken=rawget(_G,"MW_BP_SCREEN")
    if broken then
        for _,h in ipairs(broken.touchHandlers or {}) do safe(function() h:Remove() end) end
        safe(function() clearHighlight(broken) end)
        safe(function() if TheFrontEnd:GetActiveScreen()==broken then TheFrontEnd:PopScreen() else broken:Kill() end end)
    end
    rawset(_G,"MW_BP_SCREEN",nil);rawset(_G,"MQ52_EDIT_TARGET",nil)
    error(err)
end
