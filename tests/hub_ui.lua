-- A fake of the widget layer for the window of Free Hub with the real options of the other Free addons in it: anchors,
-- sizes, scales, clipping and OnSizeChanged. Built on the one of Free Auction (tests/fake_ui.lua); unknown methods do
-- nothing here, so that whole addons load. Used by tests/run_window.py (checks) and tests/render.py (pictures).
SCREEN_W, SCREEN_H = 1366, 768        -- UIParent's units at scale 1; UIParent:SetScale divides them
PHYS_W, PHYS_H = 1366, 768
unpack = unpack or table.unpack
strmatch, strfind, strsub, strlower, strupper, strlen, strrep, format, gsub, strtrim = string.match, string.find, string.sub, string.lower, string.upper, string.len, string.rep, string.format, string.gsub, function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
tinsert, tremove, floor, max, min, abs, ceil = table.insert, table.remove, math.floor, math.max, math.min, math.abs, math.ceil
wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
sort, tconcat = table.sort, table.concat
strsplit = function(sep, s) local o = {} for p in (s .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do o[#o + 1] = p end return unpack(o) end
CopyTable = function(t) local o = {} for k, v in pairs(t) do o[k] = type(v) == "table" and CopyTable(v) or v end return o end
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
UISpecialFrames, SlashCmdList, PRINTED, ERRORS = {}, {}, {}, {}
print = function(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end PRINTED[#PRINTED + 1] = table.concat(t, " ") end
geterrorhandler = function() return function(e) ERRORS[#ERRORS + 1] = tostring(e) end end
hooksecurefunc = function(a, b, c)
    if type(a) == "string" then a, b, c = _G, a, b end
    local o = a[b]
    a[b] = function(...) local r = { (o or function() end)(...) }; c(...); return unpack(r) end
end
LOADED = {}
TIMERS = {}
C_Timer = { After = function(_, f) TIMERS[#TIMERS + 1] = f end, NewTicker = function() return { Cancel = function() end } end, NewTimer = function() return { Cancel = function() end } end }
function RunTimers() local n = 0 while #TIMERS > 0 and n < 200 do n = n + 1; local f = table.remove(TIMERS, 1); f() end end
GetTime = function() return 1000 end; time = os.time; date = os.date; GetServerTime = os.time
GetLocale = function() return "enUS" end
GetBuildInfo = function() return "1.60.1", "1", "", 16001 end
WOW_PROJECT_ID, WOW_PROJECT_MAINLINE, WOW_PROJECT_CAMELOT = 2, 1, 2
UnitName = function() return "Decard" end; UnitClass = function() return "Mage", "MAGE", 8 end; UnitLevel = function() return 40 end
GetRealmName = function() return "Realm" end; UnitGUID = function() return "Player-1-1" end
UnitRace = function() return "Human", "Human", 1 end; UnitFactionGroup = function() return "Alliance", "Alliance" end
GetPhysicalScreenSize = function() return PHYS_W, PHYS_H end
InCombatLockdown = function() return false end
CURSOR = { 0, 0 }; GetCursorPosition = function() return CURSOR[1], CURSOR[2] end
MOUSE = false; IsMouseButtonDown = function() return MOUSE end
IsShiftKeyDown = function() return false end; IsControlKeyDown = IsShiftKeyDown; IsAltKeyDown = IsShiftKeyDown
C_AddOns = { IsAddOnLoaded = function(id) return LOADED[id] end, GetAddOnInfo = function(id) if LOADED[id] then return id, id, "", true end return nil end,
    GetAddOnMetadata = function(id, k) return k == "Version" and "1.0.0" or nil end, GetAddOnEnableState = function(id) return LOADED[id] and 2 or 0 end }
GetNumAddOns = function() return 0 end; C_AddOns.GetNumAddOns = GetNumAddOns
Mixin = function(o, ...) for i = 1, select("#", ...) do for k, v in pairs((select(i, ...))) do o[k] = v end end return o end
CreateFromMixins = function(...) return Mixin({}, ...) end
securecallfunction = function(f, ...) return f(...) end; securecall = securecallfunction; xpcall = function(f) return pcall(f) end
AuraUtil = { ForEachAura = function() end }
ColorMixin = { GetRGB = function(c) return c.r, c.g, c.b end, GetRGBA = function(c) return c.r, c.g, c.b, c.a end, SetRGBA = function(c, r, g, b, a) c.r, c.g, c.b, c.a = r, g, b, a end, SetRGB = function(c, r, g, b) c.r, c.g, c.b = r, g, b end }
CreateColor = function(r, g, b, a) return Mixin({ r = r, g = g, b = b, a = a or 1, [1] = r, [2] = g, [3] = b }, ColorMixin) end
RAID_CLASS_COLORS = {}
CLASS_LIST = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
for _, c in ipairs(CLASS_LIST) do RAID_CLASS_COLORS[c] = { r = .6, g = .7, b = .9, colorStr = "ff99aadd", GetRGB = function() return .6, .7, .9 end } end
CUSTOM_CLASS_COLORS, CLASS_ICON_TCOORDS, LOCALIZED_CLASS_NAMES_MALE = nil, {}, {}
Enum = setmetatable({}, { __index = function(t, k) local v = setmetatable({}, { __index = function() return 1 end }); rawset(t, k, v) return v end })
local quiet = function() end
setmetatable(_G, { __index = function(_, k)
    if type(k) ~= "string" then return nil end
    if k:match("^C_") then local t = setmetatable({}, { __index = function() return quiet end }); rawset(_G, k, t) return t end
    if k:match("^Get%u") or k:match("^Is%u") or k:match("^Unit%u") or k:match("^Set%u") or k:match("^Can%u") or k:match("^Has%u") or k:match("^Num%u") or k:match("^Register%u") then return quiet end
end })

FAKEUI = {}
function FAKEUI.Measure(text, size) return #text * size * 0.42 end
local ANCHOR = { TOPLEFT = { 0, 1 }, TOP = { .5, 1 }, TOPRIGHT = { 1, 1 }, LEFT = { 0, .5 }, CENTER = { .5, .5 }, RIGHT = { 1, .5 }, BOTTOMLEFT = { 0, 0 }, BOTTOM = { .5, 0 }, BOTTOMRIGHT = { 1, 0 } }
local M, GEN, WATCH = {}, 0, {}
local QUIET_ONE = { Raise = true, Lower = true, Play = true, Stop = true, Clear = true, Click = true, Enable = true, Disable = true }
local mt = { __index = function(o, k)
    local f = M[k]
    if f then return f end
    if type(k) == "string" and k:match("^%u%l+%u") or QUIET_ONE[k] then return quiet end
end }
local function Plain(l) return (l:gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function Eff(f) local s = 1 while f do s = s * (f.scale or 1); f = f.parent end return s end
local Rect
local function TextSize(fs, w)       -- in its own units
    local size, most, n = fs.font and fs.font[2] or 12, 0, 0
    for l in ((fs.text or "") .. "\n"):gmatch("(.-)\n") do
        local x = FAKEUI.Measure(Plain(l), size)
        most = math.max(most, x); n = n + (fs.wrap ~= false and w and w > 0 and math.max(1, math.ceil(x / w)) or 1)
    end
    return most, n * size * 1.2
end
local busy = {}
function Rect(f)                    -- in pixels of a screen 768 "effective" units high, like the game
    if f.gen == GEN then return f.rect end
    if f.isUI then return { l = 0, b = 0, r = SCREEN_W, t = SCREEN_H } end
    if busy[f] then error("anchor loop") end
    busy[f] = true
    local pr = f.parent and Rect(f.parent) or { l = 0, b = 0, r = SCREEN_W, t = SCREEN_H }
    local e = Eff(f)
    if f.scrollOwner then pr = Rect(f.scrollOwner) end
    local l, r, t, b, cx, cy
    if f.scrollOwner then l, t = pr.l - (f.scrollOwner.hs or 0) * e, pr.t + (f.scrollOwner.vs or 0) * e
    else
        for _, p in ipairs(f._pts) do
            local q = p.rel and Rect(p.rel) or pr
            local a, o = ANCHOR[p.relPoint], ANCHOR[p.point]
            local x, y = q.l + (q.r - q.l) * a[1] + p.x * e, q.b + (q.t - q.b) * a[2] + p.y * e
            if o[1] == 0 then l = x elseif o[1] == 1 then r = x else cx = x end
            if o[2] == 0 then b = y elseif o[2] == 1 then t = y else cy = y end
        end
    end
    local w, h = f.w and f.w * e, f.h and f.h * e
    if f.kind == "FontString" then
        local tw = TextSize(f)
        w = w or tw * e
        local ww = l and r and r - l or w
        local _, th = TextSize(f, (f.w or l and r) and ww / e or nil)
        h = h or th * e
    end
    w, h = w or 0, h or 0
    if not l and not r then if cx then l = cx - w / 2 else l = pr.l end end
    if not t and not b then if cy then b = cy - h / 2 else t = pr.t end end
    if not l then l = cx and 2 * cx - r or r - w end; if not r then r = cx and #f._pts > 1 and 2 * cx - l or l + w end
    if not b then b = t - h end; if not t then t = b + h end
    if f.clamped then
        local dx = math.max(0, -l) - math.max(0, r - SCREEN_W); l, r = l + dx, r + dx
        local dy = math.max(0, -b) - math.max(0, t - SCREEN_H); b, t = b + dy, t + dy
    end
    busy[f] = nil
    f.rect, f.gen = { l = l, r = r, t = t, b = b }, GEN
    return f.rect
end
FAKEUI.Rect, FAKEUI.Eff = Rect, Eff
local function call(f, n, ...) local s = f.scripts and f.scripts[n]; if s then return s(f, ...) end end
local function Visible(f) while f do if f.isUI then return true end if not f.shown then return false end f = f.parent end return false end
FAKEUI.Visible = Visible
-- the game tells every frame whose size changed; done after each batch of calls
function Settle()
    for _ = 1, 12 do
        local again = false
        for i = 1, #WATCH do
            local f = WATCH[i]
            local r, e = Rect(f), Eff(f)
            local w, h = (r.r - r.l) / e, (r.t - r.b) / e
            if not f.sw or math.abs(f.sw - w) > .01 or math.abs(f.sh - h) > .01 then f.sw, f.sh = w, h; again = true; call(f, "OnSizeChanged", w, h) end
        end
        RunTimers()
        if not again then return end
    end
    error("sizes never settle")
end
local function dirty() GEN = GEN + 1 end
function M:SetPoint(p, a, b, c, d)
    dirty()
    local q = { point = p, relPoint = p, x = 0, y = 0 }
    if type(a) == "string" then a = _G[a] end
    if type(a) == "table" or type(b) == "string" then
        q.rel = a
        if type(b) == "string" then q.relPoint, q.x, q.y = b, c or 0, d or 0 else q.x, q.y = b or 0, c or 0 end
    else q.x, q.y = a or 0, b or 0 end
    for i, o in ipairs(self._pts) do if o.point == p then self._pts[i] = q return end end
    self._pts[#self._pts + 1] = q
end
function M:GetPoint(i) local p = self._pts[i or 1]; if p then return p.point, p.rel or self.parent, p.relPoint, p.x, p.y end end
function M:GetNumPoints() return #self._pts end
function M:ClearAllPoints() dirty(); self._pts = {} end
function M:SetAllPoints(r) self:ClearAllPoints(); self:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0); self:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, 0) end
function M:SetSize(w, h) dirty(); self.w, self.h = w, h end
function M:SetWidth(w) dirty(); self.w = w end
function M:SetHeight(h) dirty(); self.h = h end
function M:GetWidth() local r = Rect(self) return (r.r - r.l) / Eff(self) end
function M:GetHeight() local r = Rect(self) return (r.t - r.b) / Eff(self) end
function M:GetSize() return self:GetWidth(), self:GetHeight() end
function M:GetLeft() return Rect(self).l / Eff(self) end
function M:GetRight() return Rect(self).r / Eff(self) end
function M:GetTop() return Rect(self).t / Eff(self) end
function M:GetBottom() return Rect(self).b / Eff(self) end
function M:GetCenter() local r, e = Rect(self), Eff(self) return (r.l + r.r) / 2 / e, (r.t + r.b) / 2 / e end
function M:SetScale(s) dirty(); self.scale = s end
function M:GetScale() return self.scale or 1 end
function M:GetEffectiveScale() return Eff(self) end
function M:SetClampedToScreen(v) dirty(); self.clamped = v end
function M:IsClampedToScreen() return self.clamped and true or false end
function M:Show()
    if self.shown then return end
    self.shown = true
    if self.kind ~= "Texture" and self.kind ~= "FontString" and Visible(self) then
        local function go(f) call(f, "OnShow"); for _, c in ipairs(f.children) do if c.shown then go(c) end end end
        go(self)
    end
end
function M:Hide()
    if not self.shown then return end
    local vis = Visible(self)
    self.shown = false
    if vis and self.children then local function go(f) call(f, "OnHide"); for _, c in ipairs(f.children) do if c.shown then go(c) end end end go(self) end
end
function M:SetShown(v) if v then self:Show() else self:Hide() end end
function M:IsShown() return self.shown end
function M:IsVisible() return Visible(self) end
function M:SetAlpha(a) self.alpha = a end
function M:GetAlpha() return self.alpha or 1 end
function M:GetParent() return self.parent end
function M:SetParent(p)
    dirty()
    if self.parent and self.parent.children then for i, c in ipairs(self.parent.children) do if c == self then table.remove(self.parent.children, i) break end end end
    self.parent = p
    if p then p.children[#p.children + 1] = self end
end
function M:SetFrameStrata(s) self.strata = s; for _, c in ipairs(self.children) do c:SetFrameStrata(s) end end   -- as in the game
function M:GetFrameStrata() return self.strata or "MEDIUM" end
function M:SetFrameLevel(l) if type(self.lvl) ~= "number" then self.lvl = 0 end; local d = l - self.lvl; self.lvl = l; for _, c in ipairs(self.children) do c:SetFrameLevel(c.lvl + d) end end
function M:GetFrameLevel() return self.lvl end
function M:SetClipsChildren(v) self.clips = v and true or false end
function M:DoesClipChildren() return self.clips end
function M:EnableMouseWheel(v) self.wheel = v end
function M:SetScript(n, f) if not self.scripts then self.scripts = {} end
    if n == "OnSizeChanged" and not self.watched then self.watched = true; WATCH[#WATCH + 1] = self end
    self.scripts[n] = f end
function M:GetScript(n) return self.scripts and self.scripts[n] end
function M:HookScript(n, f) local o = self:GetScript(n); self:SetScript(n, o and function(...) o(...); f(...) end or f) end
function M:HasScript() return true end
function M:RegisterEvent(e) self.events[e] = true end
function M:SetText(t) dirty(); self.text = t and tostring(t) or ""; if self.kind == "EditBox" then call(self, "OnTextChanged", false) end end
function M:SetFormattedText(f, ...) self:SetText(string.format(f, ...)) end
function M:GetText() return self.text or "" end
function M:SetFont(p, s, f) dirty(); self.font = { p, s, f }; return true end
function M:GetFont() local f = self.font or {} return f[1] or STANDARD_TEXT_FONT, f[2] or 12, f[3] or "" end
function M:SetWordWrap(v) dirty(); self.wrap = v end
function M:SetJustifyH(v) self.justifyH = v end
function M:SetJustifyV(v) self.justifyV = v end
function M:GetStringWidth() return (TextSize(self)) end
function M:GetUnboundedStringWidth() return (TextSize(self)) end
function M:GetStringHeight() local _, h = TextSize(self, (self.w or #self._pts > 1) and self:GetWidth() or nil) return h end
function M:SetTextColor(...) self.color = { ... } end
function M:GetTextColor() local c = self.color or { 1, 1, 1, 1 } return c[1], c[2], c[3], c[4] or 1 end
function M:SetVertexColor(...) self.vcolor = { ... } end
function M:GetVertexColor() return unpack(self.vcolor or { 1, 1, 1, 1 }) end
function M:SetTexture(t) self.texture = t; return true end
function M:GetTexture() return self.texture end
function M:SetAtlas(a) self.texture = "atlas:" .. tostring(a) end
function M:SetColorTexture(...) self.texture = "WHITE8x8"; self.vcolor = { ... } end
function M:SetTexCoord(...) self.texcoord = { ... } end
function M:SetRotation(r) self.rotation = r end
function M:SetTextInsets(...) self.insets = { ... } end
function M:SetEnabled(v) self.enabled = v and true or false end
function M:Enable() self.enabled = true end
function M:Disable() self.enabled = false end
function M:IsEnabled() return self.enabled ~= false end
function M:HasFocus() return self.focus == true end
function M:SetMinMaxValues(a, b) self.lo, self.hi = a, b end
function M:GetMinMaxValues() return self.lo or 0, self.hi or 1 end
function M:SetValue(v) v = tonumber(v) or 0; if self.value ~= v then self.value = v; call(self, "OnValueChanged", v) end end
function M:GetValue() return self.value or 0 end
function M:SetScrollChild(c) dirty(); self.child = c; c.scrollOwner = self end
function M:GetScrollChild() return self.child end
function M:SetVerticalScroll(v) dirty(); self.vs = v end
function M:GetVerticalScroll() return self.vs or 0 end
function M:GetVerticalScrollRange() return self.child and math.max(0, self.child:GetHeight() - self:GetHeight()) or 0 end
function M:GetHorizontalScroll() return self.hs or 0 end
function M:GetRegions() return unpack(self.regions) end
function M:GetChildren() return unpack(self.children) end
function M:GetNumChildren() return #self.children end
function M:GetName() return self.name end
function M:GetObjectType() return self.kind end
function M:IsObjectType(k) return self.kind == k end
function M:IsProtected() return false end
function M:IsMouseOver() return false end
function M:GetAttribute(k) return self.attrs and self.attrs[k] end
function M:SetAttribute(k, v) self.attrs = self.attrs or {}; self.attrs[k] = v end
function M:SetResizeBounds(a, b, c, d) self.bounds = { a, b, c, d } end
function M:StartSizing() self.sizing = true end
function M:StopMovingOrSizing() self.sizing = nil end
function M:Click(b) call(self, "OnClick", b or "LeftButton") end
local order = 0
local function region(kind, self, layer, sub)
    order = order + 1
    local t = setmetatable({ kind = kind, parent = self, _pts = {}, shown = true, layer = layer or "ARTWORK", sub = sub or 0, order = order }, mt)
    self.regions[#self.regions + 1] = t
    return t
end
function M:CreateTexture(_, layer, _, sub) return region("Texture", self, layer, sub) end
function M:CreateMaskTexture() return setmetatable({ kind = "Mask", _pts = {}, shown = true }, mt) end
function M:CreateFontString(_, layer) return region("FontString", self, layer) end
function M:SetThumbTexture(t) self.thumb = self:CreateTexture(); self.thumb.texture = t; self.thumb.isThumb = true end
function M:GetThumbTexture() return self.thumb end
function M:SetStatusBarTexture(t) self.sb = self.sb or self:CreateTexture(); self.sb.texture = t; self.sb:SetAllPoints() end
function M:GetStatusBarTexture() self:SetStatusBarTexture(self.sb and self.sb.texture) return self.sb end
function M:SetNormalTexture() end
function M:GetNormalTexture() return self:CreateTexture() end
local group = { Play = quiet, Stop = quiet, SetLooping = quiet, SetScript = quiet, IsPlaying = quiet }
for _, k in ipairs({ "SetToFinalAlpha", "HookScript", "Restart", "Pause", "Finish" }) do group[k] = quiet end
function group:CreateAnimation() return setmetatable({}, { __index = function() return quiet end }) end
function M:CreateAnimationGroup() return group end
FRAMES = {}
CreateFrame = function(kind, name, parent)
    order = order + 1
    local f = setmetatable({ kind = kind, name = name, parent = parent, _pts = {}, shown = true, children = {}, regions = {}, scripts = {}, events = {}, order = order,
        lvl = parent and parent.lvl + 1 or 0, strata = parent and parent.strata or "MEDIUM" }, mt)
    if parent and parent.children then parent.children[#parent.children + 1] = f end
    if name then _G[name] = f end
    FRAMES[#FRAMES + 1] = f
    return f
end
UIParent = CreateFrame("Frame", "UIParent"); UIParent.isUI = true
WorldFrame = CreateFrame("Frame", "WorldFrame")
Minimap = CreateFrame("Frame", "Minimap", UIParent); MinimapCluster = CreateFrame("Frame", "MinimapCluster", UIParent)
GameTooltip = CreateFrame("Frame", "GameTooltip", UIParent); GameTooltip.shown = false
DEFAULT_CHAT_FRAME = CreateFrame("Frame", "ChatFrame1", UIParent)
function Fire(ev, ...) for i = 1, #FRAMES do local f = FRAMES[i]; if f.events[ev] and f.scripts.OnEvent then
    local a = { ... }; local ok, e = pcall(f.scripts.OnEvent, f, ev, unpack(a)); if not ok then ERRORS[#ERRORS + 1] = ev .. ": " .. tostring(e) end end end end
-- the screen: height in pixels and UIParent's real scale (768 / height = one unit per pixel)
function SetScreen(w, h, scale)
    PHYS_W, PHYS_H = w, h
    SCREEN_W, SCREEN_H = 768 * w / h, 768
    UIParent.scale = scale; dirty()
end
-- what is drawn, back to front: rectangles in pixels of the 768-high screen, cut by the frames that clip
local STRATA = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
local LAYER = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4, HIGHLIGHT = 5 }
function Dump(root)
    local out = {}
    local function cutBy(c, r) if not c then return r end return { l = math.max(c.l, r.l), r = math.min(c.r, r.r), t = math.min(c.t, r.t), b = math.max(c.b, r.b) } end
    local function walk(f, clip, alpha)
        if not f.shown then return end
        alpha = alpha * (f.alpha or 1)
        if f.kind == "ScrollFrame" or f.clips then clip = cutBy(clip, Rect(f)) end
        local e = Eff(f)
        local function put(r, kind)
            local q = Rect(r)
            out[#out + 1] = { kind = kind, l = q.l, r = q.r, t = q.t, b = q.b, e = e, clip = clip, text = r.text, size = r.font and r.font[2] or 12, font = r.font and r.font[1],
                color = r.color, vcolor = r.vcolor, texture = r.texture, texcoord = r.texcoord, rotation = r.rotation, alpha = alpha * (r.alpha or 1),
                limited = (r.w or #r._pts > 1) and true or false, wrap = r.wrap ~= false, justify = r.justifyH, insets = r.insets, obj = r,
                key = (STRATA[f.strata or "MEDIUM"] or 3) * 1e9 + f.lvl * 1e6 + (kind == "EditBox" and 6 or LAYER[r.layer] or 3) * 1e5 + (r.sub or 0) * 1e3, order = r.order }
        end
        for _, r in ipairs(f.regions) do if r.shown and r.layer ~= "HIGHLIGHT" and (#r._pts > 0 or r.isThumb) then
            if r.isThumb then
                local s, w = Rect(f), (r.w or 6) * e
                local at = s.l + ((f.value or 0) - (f.lo or 0)) / math.max(.001, (f.hi or 1) - (f.lo or 0)) * (s.r - s.l - w)
                r.rect, r.gen = { l = at, r = at + w, t = (s.t + s.b) / 2 + (r.h or 16) * e / 2, b = (s.t + s.b) / 2 - (r.h or 16) * e / 2 }, GEN
            end
            put(r, r.kind)
        end end
        if f.kind == "EditBox" and f.text then put(f, "EditBox") end
        for _, c in ipairs(f.children) do walk(c, clip, alpha) end
    end
    walk(root, nil, 1)
    table.sort(out, function(a, b) if a.key ~= b.key then return a.key < b.key end return a.order < b.order end)
    return out
end

-- a stand-in for oUF, enough for the options of Free Unit Frames
local soft; soft = setmetatable({}, { __index = function() return quiet end })
OUF = { colors = { class = {}, reaction = {}, power = {}, health = CreateColor(.4, .4, .4), tapped = CreateColor(.6, .6, .6), disconnected = CreateColor(.6, .6, .6), debuff = {}, dispel = {} },
    Tags = { Methods = {}, Events = {}, SharedEvents = {} }, CreateColor = function(_, r, g, b) if type(r) == "table" then r, g, b = r.r, r.g, r.b end return CreateColor(r, g, b) end,
    NotSecretValue = function() return true end, IsSecretValue = function() return false end, isModern = true, objects = {}, Enum = { SelectionType = {}, DispelType = {} } }
for _, c in ipairs(CLASS_LIST) do OUF.colors.class[c] = CreateColor(.4, .6, .9) end
for i = 1, 8 do OUF.colors.reaction[i] = CreateColor(.8, .3, .2) end
for _, k in ipairs({ "MANA", "RAGE", "ENERGY", "FOCUS", "COMBO_POINTS", "HAPPINESS" }) do OUF.colors.power[k] = CreateColor(.2, .4, .9) end
setmetatable(OUF, { __index = function() return quiet end })

-- the drop-down lists of the page on screen, whose button can be clicked: { button, list }, from the bottom up
function PageLists()
    local hub, all, H = FreeHub:GetFrame(), {}, FAKEUI.Rect(FreeHub:GetFrame())
    for i = 1, #FRAMES do
        local f = FRAMES[i]; local p = f._pts[1]; local b = p and p.rel
        if f.kind == "Frame" and not f.shown and b and b.kind == "Button" and (p.point == "TOPLEFT" or p.point == "BOTTOMLEFT") and FAKEUI.Visible(b) then
            local up, r = b, FAKEUI.Rect(b)
            while up and up ~= hub do
                if (up.clips or up.kind == "ScrollFrame") and r then local c = FAKEUI.Rect(up); if r.b < c.b or r.t > c.t or r.l < c.l or r.l > c.r - 20 then r = nil end end
                up = up.parent
            end
            if up and r and r.l > H.l + (H.r - H.l) * .15 then all[#all + 1] = { button = b, list = f, y = r.b } end
        end
    end
    table.sort(all, function(a, b) return a.y < b.y end)
    return all
end
