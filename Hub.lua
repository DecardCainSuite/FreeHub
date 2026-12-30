-- Free Hub - one window for every "Free" addon: a sidebar on the left, and on the right
-- either the addon's own options (embedded) or a product page (description + gallery).
-- Same look as Free Swing Timer / Free Unit Frames. Own frames only.

local ADDON, ns = ...

local MEDIA  = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local WHITE  = "Interface\\Buttons\\WHITE8x8"
local FONT   = "Fonts\\ARIALN.TTF"

local C = {
    bg       = { 0.070, 0.074, 0.085, 0.97 },
    side     = { 0.058, 0.061, 0.071, 1 },
    panel    = { 0.098, 0.104, 0.118, 1 },
    control  = { 0.145, 0.151, 0.170, 1 },
    hover    = { 0.190, 0.197, 0.222, 1 },
    text     = { 0.930, 0.937, 0.955, 1 },
    dim      = { 0.700, 0.712, 0.750, 1 },
    muted    = { 0.500, 0.515, 0.560, 1 },
    accent   = { 1.000, 0.540, 0.240, 1 },
    accentHi = { 1.000, 0.640, 0.380, 1 },
    onAccent = { 0.100, 0.050, 0.020, 1 },
    good     = { 0.450, 0.800, 0.450, 1 },
}

local SIDE_W = 210
local PAGE_W, PAGE_H = 720, 620
local PAGE_MIN = 520        -- a product page is readable down to this width
local VIEW_MIN = 320        -- the narrowest right part: what does not fit scrolls sideways
local WIN_MIN_H = 400       -- 1.13: the lowest window; what does not fit scrolls
local BAR_H = 12            -- room of a scroll bar of the right part, when there is one
local SHORT = 560           -- under this height the settings of the sidebar fold behind one line

local GetAddOnInfo = C_AddOns and C_AddOns.GetAddOnInfo or GetAddOnInfo
local IsAddOnLoaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
local GetAddOnMetadata = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
local EnableAddOn = C_AddOns and C_AddOns.EnableAddOn or EnableAddOn

-- ------------------------------------------------------------ public API
-- An addon calls FreeHub:Register(id, info) when it loads. info fields (all optional):
--   embed(parent)  -> puts its options frame inside parent and returns it
--   unembed()      -> takes its options frame back
--   minimap(show)  -> shows / hides its own minimap button (without changing its saved choice)
local registry = {}
FreeHub = FreeHub or {}

-- ReloadUI() is protected on this client ("[Blocked] ... Reload()"). A secure macro button that runs /reload
-- on a real click is allowed: it is laid over a normal button; pre() runs first (PreClick), once per click.
function FreeHub:ReloadOverlay(over, pre)
    if InCombatLockdown() then return nil end
    local b = CreateFrame("Button", nil, over, "SecureActionButtonTemplate")
    b:SetAllPoints(over)
    b:SetFrameLevel(over:GetFrameLevel() + 5)
    b:SetAttribute("type", "macro")
    b:SetAttribute("macrotext", "/reload")
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:SetScript("PreClick", function(self)
        if self.ran or not pre then return end
        self.ran = true
        pre()
    end)
    b:HookScript("PostClick", function(self) C_Timer.After(1, function() self.ran = nil end) end)
    b:SetScript("OnEnter", function() local f = over:GetScript("OnEnter"); if f then f(over) end end)
    b:SetScript("OnLeave", function() local f = over:GetScript("OnLeave"); if f then f(over) end end)
    b:Hide()
    return b
end
FreeHub.version = 1

function FreeHub:Register(id, info)
    registry[id] = info or {}
    if info and info.minimap and self:ManagesMinimap() then info.minimap(false) end
end
function FreeHub:IsRegistered(id) return registry[id] ~= nil end
function FreeHub:ManagesMinimap() return FreeHubDB == nil or FreeHubDB.hideChildButtons ~= false end

-- ------------------------------------------------------------ helpers
local function SetFont(obj, size, flags)
    obj:SetFont(FONT, size, flags or "")
    if not obj:GetFont() then obj:SetFont(STANDARD_TEXT_FONT, size, flags or "") end
end
local function Text(parent, size, color, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    SetFont(fs, size)
    fs:SetTextColor(unpack(color))
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(true)
    return fs
end
local function Fill(parent, color, layer, sub)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub or 0)
    t:SetTexture(WHITE)
    t:SetVertexColor(unpack(color))
    return t
end
local function Border(f, alpha, layer)
    f.edges = {}
    for i, p in ipairs({ { "TOPLEFT", "TOPRIGHT", "h" }, { "BOTTOMLEFT", "BOTTOMRIGHT", "h" },
                         { "TOPLEFT", "BOTTOMLEFT", "v" }, { "TOPRIGHT", "BOTTOMRIGHT", "v" } }) do
        local e = f:CreateTexture(nil, layer or "BORDER")
        e:SetTexture(WHITE)
        e:SetVertexColor(1, 1, 1, alpha or 0.07)
        e:SetPoint(p[1]); e:SetPoint(p[2])
        if p[3] == "h" then e:SetHeight(1) else e:SetWidth(1) end
        f.edges[i] = e
    end
end
local function BorderColor(f, r, g, b, a) for _, e in ipairs(f.edges) do e:SetVertexColor(r, g, b, a) end end
local function Button(parent, label, width, primary, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, 28)
    b.bg = Fill(b, primary and C.accent or C.control)
    b.bg:SetAllPoints()
    if not primary then Border(b, 0.08) end
    b.label = Text(b, 13, primary and C.onAccent or C.text)
    b.label:SetPoint("CENTER")
    b.label:SetText(label)
    b:SetScript("OnEnter", function(self) self.bg:SetVertexColor(unpack(primary and C.accentHi or C.hover)) end)
    b:SetScript("OnLeave", function(self) self.bg:SetVertexColor(unpack(primary and C.accent or C.control)) end)
    b:SetScript("OnClick", onClick)
    return b
end

-- installed / loaded / enabled state of an addon folder
local CharName, CharEnabled   -- below: this character's full name ("First Last") and its own enable state
local function State(id)
    local name, _, _, loadable, reason = GetAddOnInfo(id)
    if not name or reason == "MISSING" then return "missing" end
    if IsAddOnLoaded(id) then return "loaded" end
    -- not loaded after the last reload = off for this character, even when GetAddOnInfo says "enabled": it answers
    -- for all characters, and a per-character "off" (the game's AddOns list) is not visible to it (03/12)
    -- if reason == "DISABLED" or not loadable then return "disabled" end
    local mine = CharEnabled(id)   -- this character's own state: on for the next reload, not loaded yet
    if mine ~= nil then return mine and "installed" or "disabled" end
    local lod = (C_AddOns and C_AddOns.IsAddOnLoadOnDemand) or IsAddOnLoadOnDemand
    if lod and lod(id) and reason ~= "DISABLED" then return "installed" end
    return "disabled"
end
local function Version(id)
    local v = GetAddOnMetadata and GetAddOnMetadata(id, "Version")
    return v and v ~= "" and ("v" .. v) or nil
end
-- An installed Free addon missing from Catalog.lua still gets a sidebar entry and a page, read from its .toc:
-- Title, Notes (or X-Free-Summary), X-Free-Category, X-Website, Media\icon. So a new addon of the suite
-- needs no new Free Hub version. Test tools say "## X-Free-Hidden: 1" in their .toc.
local GetNumAddOns = C_AddOns and C_AddOns.GetNumAddOns or GetNumAddOns
local function Meta(id, key) local ok, v = pcall(GetAddOnMetadata, id, key); if ok and v and v ~= "" then return v end end
function ns.EntryFromToc(id, meta)   -- meta(id, key) -> value; pure apart from meta
    if type(id) ~= "string" or not id:match("^Free") or id == ADDON then return nil end
    if (meta(id, "Author") or "") ~= "DecardCain" or meta(id, "X-Free-Hidden") then return nil end
    local title = (meta(id, "Title") or id):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local notes = (meta(id, "X-Free-Summary") or meta(id, "Notes") or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local tags = {}
    for t in (meta(id, "X-Free-Category") or ""):gmatch("[^,]+") do tags[#tags + 1] = t:match("^%s*(.-)%s*$") end
    return { id = id, title = title, icon = "Interface\\AddOns\\" .. id .. "\\Media\\icon", author = "DecardCain",
             summary = notes, tags = tags, url = meta(id, "X-Website") or ("https://github.com/DecardCainSuite/" .. id),
             description = { { p = notes } }, gallery = {}, fromToc = true }
end
local function Discover()
    if ns.discovered or not GetNumAddOns then return end
    ns.discovered = true
    local known = {}
    for _, e in ipairs(ns.CATALOG) do known[e.id] = true end
    local hubEntry
    for i = #ns.CATALOG, 1, -1 do if ns.CATALOG[i].id == ADDON then hubEntry = table.remove(ns.CATALOG, i) end end
    for i = 1, GetNumAddOns() do
        local id = GetAddOnInfo(i)
        if id and not known[id] then
            local e = ns.EntryFromToc(id, Meta)
            if e then ns.CATALOG[#ns.CATALOG + 1] = e; known[id] = true end
        end
    end
    if hubEntry then ns.CATALOG[#ns.CATALOG + 1] = hubEntry end
end

local STATE_LABEL = { loaded = "Loaded", disabled = "Disabled", installed = "Not loaded", missing = "Not installed" }

-- ------------------------------------------------------------ window
local frame, side, content, current, embedded
local view, hbar, vbar      -- the visible right part (clips content when content is larger), its scroll bars
local sideW = SIDE_W        -- width of the sidebar as it is now (folded or not)
local entries = {}
local Select -- forward

-- Size, scale and place. 1.13: the window goes down to WIN_MIN_H whatever the addons (their options scroll), has
-- its own scale, and never gets larger than the screen. FreeHubDB.w / h: the size the player chose, in the hub's own
-- units; left / top: the corner in UIParent's units. A smaller screen only changes what is shown, not what is saved.
local DEFAULT_W, DEFAULT_H = SIDE_W + 640, 720
local SCALES = { 0.6, 0.7, 0.8, 0.9, 1, 1.1, 1.2, 1.3 }
local sizing = false
-- pure: the scale of a first opening, the largest that leaves some room around the default window
function ns.AutoScale(uiW, uiH)
    for _, s in ipairs({ 1, 0.9, 0.8, 0.7 }) do
        if DEFAULT_W * s <= uiW * 0.9 and DEFAULT_H * s <= uiH * 0.88 then return s end
    end
    return 0.6
end
-- pure: wanted size, smallest size, room of the screen -> shown size (the screen wins over the smallest size)
function ns.FitSize(w, h, minW, minH, roomW, roomH)
    return math.min(roomW, math.max(minW, w)), math.min(roomH, math.max(minH, h))
end
-- pure: the top-left corner that keeps a w x h window inside the screen
function ns.FitCorner(l, t, w, h, roomW, roomH)
    return math.max(0, math.min(l, roomW - w)), math.max(h, math.min(t, roomH))
end
local function MinSize() return sideW + VIEW_MIN, WIN_MIN_H end
-- the screen in the hub's units. Real scales: Free UI can set UIParent below the smallest scale of the game's setting
local function Room()
    local k = UIParent:GetEffectiveScale() / frame:GetEffectiveScale()
    return (UIParent:GetWidth() or 0) * k, (UIParent:GetHeight() or 0) * k
end
local function Locked() return InCombatLockdown() and frame:IsProtected() end      -- holds secure /reload buttons
local function SavePlace(withSize)
    if not frame or not FreeHubDB then return end
    local s = frame:GetScale() or 1
    local l, t = frame:GetLeft(), frame:GetTop()
    if l and t then FreeHubDB.left, FreeHubDB.top = l * s, t * s end
    if withSize then
        local w, h = frame:GetSize()
        if w and h then FreeHubDB.w, FreeHubDB.h = w, h end
    end
end
-- shows the wanted size at the saved place, or with its corner at l, t (hub units), inside the screen
local function FitWindow(l, t)
    if not frame or sizing or Locked() then return end
    local rw, rh = Room()
    if rw < 100 or rh < 100 then return end          -- the screen is not measured yet
    local mw, mh = MinSize()
    local w, h = ns.FitSize(FreeHubDB.w or DEFAULT_W, FreeHubDB.h or DEFAULT_H, mw, mh, rw, rh)
    if frame.SetResizeBounds then frame:SetResizeBounds(math.min(mw, rw), math.min(mh, rh), rw, rh)
    elseif frame.SetMinResize then frame:SetMinResize(math.min(mw, rw), math.min(mh, rh)); frame:SetMaxResize(rw, rh) end
    if not (l and t) and FreeHubDB.left and FreeHubDB.top then
        local s = frame:GetScale() or 1
        l, t = FreeHubDB.left / s, FreeHubDB.top / s
    end
    frame:SetSize(w, h)
    frame:ClearAllPoints()
    if l and t then
        l, t = ns.FitCorner(l, t, w, h, rw, rh)
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
    else
        frame:SetPoint("CENTER")
    end
end

-- thin lines: under one pixel of the screen, a 1-unit line can disappear. Lines of this window are kept at one pixel;
-- an addon's options get theirs back when they leave it.
local hair = setmetatable({}, { __mode = "k" })      -- [texture] = the thickness given here
local function HairWidth()
    local _, ph = 0, 0
    if GetPhysicalScreenSize then _, ph = GetPhysicalScreenSize() end
    if not ph or ph <= 0 then return 1 end
    return math.max(1, 768 / ph / frame:GetEffectiveScale())
end
local function HairLines(f, v)
    for _, r in ipairs({ f:GetRegions() }) do
        if r.GetObjectType and r:GetObjectType() == "Texture" then
            local was = hair[r] or 1
            if was ~= v then
                local w, h = r:GetSize()
                if h and math.abs(h - was) < 0.01 then r:SetHeight(v); hair[r] = v
                elseif w and math.abs(w - was) < 0.01 then r:SetWidth(v); hair[r] = v end
            end
        end
    end
    for _, c in ipairs({ f:GetChildren() }) do HairLines(c, v) end
end
local function PaintHair()
    if not frame or Locked() then return end
    local v = HairWidth()
    pcall(HairLines, side, v); pcall(HairLines, content, v)
end

local embeddedFrame, WalkFonts

-- scroll of the right part ----------------------------------------------
-- content is as large as the window lets it, and never smaller than what is shown asks for: in width
-- (child.fhNeedW(), LibFreeUI 8; child.fhNaturalW for the older ones) and, since 1.13, in height. Free Hub moves it
-- behind view.
local scrollX, scrollY, layingOut = 0, 0, false
local page = {}             -- the product page (below)
local function ContentNeed()
    if embeddedFrame then
        local ok, w = false, nil
        if embeddedFrame.fhNeedW then ok, w = pcall(embeddedFrame.fhNeedW) end
        return ok and tonumber(w) or embeddedFrame.fhNaturalW or PAGE_W
    end
    return PAGE_MIN
end
-- the scrolling page on screen of a LibFreeUI window with a side list (its content carries navKey), or nil
local function NavPage(f, depth)
    for _, c in ipairs({ f:GetChildren() }) do
        if c:IsShown() then
            if c:GetObjectType() == "ScrollFrame" then
                local ch = c:GetScrollChild()
                if ch and ch.navKey then return c end
            elseif depth > 0 and c.fhPage then
                local sf = NavPage(c, depth - 1)
                if sf then return sf end
            end
        end
    end
end
-- Such a window can be lower than it was drawn: its pages scroll. It needs its side list, its footer and some lines.
local PAGE_ROOM = 170
local function NavNeed(f)
    local sf = NavPage(f, 2)
    if not sf then return nil end
    local ft, fb, st, sb, sl = f:GetTop(), f:GetBottom(), sf:GetTop(), sf:GetBottom(), sf:GetLeft()
    if not (ft and fb and st and sb and sl) or st - sb < 1 then return nil end
    local low = ft - st + PAGE_ROOM
    for _, c in ipairs({ sf:GetParent():GetChildren() }) do
        if c:IsShown() and c:GetObjectType() == "Frame" and (c:GetRight() or math.huge) <= sl + 1 then
            for _, b in ipairs({ c:GetChildren() }) do
                if b:IsShown() and b:GetObjectType() == "Button" and b:GetBottom() then low = math.max(low, ft - b:GetBottom() + 8) end
            end
        end
    end
    return low + (sb - fb)
end
local function ContentNeedH(w)
    if embeddedFrame then
        local natural = embeddedFrame.fhNaturalH or (registry[embedded] and registry[embedded].minH) or PAGE_H
        local ok, need = pcall(NavNeed, embeddedFrame)
        return ok and need and math.min(need, natural) or natural
    end
    return page.NeedH and page.NeedH(w) or WIN_MIN_H
end

-- open drop-down lists: hidden when what is under them moves, and kept inside what is visible (FitList)
local listSeen = setmetatable({}, { __mode = "k" })
local function CloseLists()
    for l in pairs(listSeen) do if l:GetFrameStrata() == "FULLSCREEN_DIALOG" and l:IsShown() then l:Hide() end end
end
local function Inside(f, top)
    local n = 0
    while f and n < 40 do
        if f == top then return true end
        f = f.GetParent and f:GetParent() or nil
        n = n + 1
    end
    return false
end
-- LibFreeUI and Free Unit Frames put a list under its button, or above it. In a low window, or at the bottom of a
-- small screen, neither may have the room: the list then slides over its button, so that every row can be reached.
local function FitList(list)
    if not frame or list:GetFrameStrata() ~= "FULLSCREEN_DIALOG" or not Inside(list, frame) then return end
    local _, b = list:GetPoint(1)
    if type(b) ~= "table" or not b.GetBottom then return end
    local es = list:GetEffectiveScale()
    local lo, hi = 0, UIParent:GetHeight() * UIParent:GetEffectiveScale() / es
    if view.clipped and Inside(list, view) then
        local k = view:GetEffectiveScale() / es
        lo = math.max(lo, ((view:GetBottom() or 0) + (hbar:IsShown() and BAR_H or 0)) * k)
        hi = math.min(hi, (view:GetTop() or hi) * k)
    end
    local top, bottom, h = list:GetTop(), list:GetBottom(), list:GetHeight()
    if not (top and bottom) or (bottom >= lo - 0.5 and top <= hi + 0.5) then return end
    local k = b:GetEffectiveScale() / es
    local bt, bb = (b:GetTop() or 0) * k, (b:GetBottom() or 0) * k
    list:ClearAllPoints()
    if bb - 2 - h >= lo then list:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -2)
    elseif bt + 2 + h <= hi then list:SetPoint("BOTTOMLEFT", b, "TOPLEFT", 0, 2)
    else list:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, math.min(hi, math.max(lo + h, bb - 2)) - bb) end
end
local function WatchLists(f)
    for _, c in ipairs({ f:GetChildren() }) do
        if not listSeen[c] and c:GetObjectType() == "Frame" then
            listSeen[c] = true
            c:HookScript("OnShow", FitList)       -- its strata tells a list from a page, once it is open
        end
    end
end

local function PlaceBar(bar, over, vertical, seen, all, scroll)
    bar:SetShown(over)
    if not over then return end
    local len = vertical and bar:GetHeight() or bar:GetWidth()
    if not len or len < 1 then len = seen end
    local th = math.min(len, math.max(40, len * seen / all))
    local at = (len - th) * scroll / math.max(1, all - seen)
    bar.thumb:ClearAllPoints()
    if vertical then bar.thumb:SetHeight(th); bar.thumb:SetPoint("TOP", bar, "TOP", 0, -at)
    else bar.thumb:SetWidth(th); bar.thumb:SetPoint("LEFT", bar, "LEFT", at, 0) end
    bar.perPixel = (all - seen) / math.max(1, len - th)
end
local function LayoutPass()
    local fw, fh = view:GetWidth() or 0, view:GetHeight() or 0
    local vw, vh = fw, fh
    local needW, needH = ContentNeed(), ContentNeedH(fw)
    local overW = needW > vw + 0.5
    if overW then vh = fh - BAR_H end
    local overH = needH > vh + (overW and BAR_H or 0) + 0.5      -- the width bar alone does not call for a height bar
    if overH then
        vw = fw - BAR_H
        if not overW and needW > vw + 0.5 then overW = true; vh = fh - BAR_H end
    end
    local w, h = math.max(needW, vw), overH and math.max(needH, vh) or vh
    scrollX = math.max(0, math.min(scrollX, w - vw))
    scrollY = math.max(0, math.min(scrollY, h - vh))
    view.clipped = overW or overH
    view:SetClipsChildren(view.clipped)      -- only then: an addon's own pop-ups may stick out of the window
    content:ClearAllPoints()
    content:SetPoint("TOPLEFT", view, "TOPLEFT", -scrollX, scrollY)
    content:SetSize(math.max(1, w), math.max(1, h))
    content:EnableMouseWheel(overH)
    PlaceBar(hbar, overW, false, vw, w, scrollX)
    PlaceBar(vbar, overH, true, vh, h, scrollY)
    return needH
end
local function LayoutView()
    if not view or layingOut then return end
    if InCombatLockdown() and content:IsProtected() then return end      -- holds secure /reload buttons
    layingOut = true
    local need = LayoutPass()
    -- the height is measured on the page itself: once more when its new size changed the answer
    if math.abs(ContentNeedH(view:GetWidth() or 0) - need) > 0.5 then LayoutPass() end
    if embeddedFrame then WatchLists(embeddedFrame) end
    for _, c in ipairs({ frame:GetChildren() }) do if c ~= side and c ~= view then WatchLists(c) end end   -- a preview beside the window
    layingOut = false
end
local function ScrollTo(x, y)
    CloseLists()
    scrollX, scrollY = x or scrollX, y or scrollY
    LayoutView()
end
-- an embedded addon shows another page: it may need another width
function FreeHub:Relayout() if frame and frame:IsShown() then LayoutView() end end

-- a window opened from the options shows in front of the hub, not behind it; it takes its own place back once closed
local raised = setmetatable({}, { __mode = "k" })
function FreeHub:BringToFront(f)
    if not f or not frame or not frame:IsShown() or InCombatLockdown() then return end
    if raised[f] == nil then
        f:HookScript("OnHide", function(s)
            if raised[s] and not InCombatLockdown() then s:SetFrameStrata(raised[s]); raised[s] = false end
        end)
    end
    if not raised[f] then raised[f] = f:GetFrameStrata() end
    f:SetFrameStrata(frame:GetFrameStrata())
    f:Raise()
end
local function Unembed()
    -- the options go back to their addon: give them their own font back (it only changes inside the hub)
    if embeddedFrame then pcall(WalkFonts, embeddedFrame, nil, 0); pcall(HairLines, embeddedFrame, 1)
        if embeddedFrame.fhClamped then embeddedFrame:SetClampedToScreen(true); embeddedFrame.fhClamped = nil end
        embeddedFrame = nil; scrollX, scrollY = 0, 0
    end
    if embedded and registry[embedded] and registry[embedded].unembed then
        pcall(registry[embedded].unembed)
    end
    embedded = nil
end

-- menu font ------------------------------------------------------------
-- The player can show every text of this window (sidebar, product pages and the options of the
-- addons embedded in it) in another font. Only texts in the suite's menu font (Arial Narrow) change:
-- font previews and pictures keep theirs. Nothing outside this window is touched, and an addon's
-- options opened on their own keep Arial Narrow. Each text keeps its own size (+ the size offset) and outline.
local LFM = LibStub and LibStub("LibFreeMedia-1.0", true)
local fontOrig  = setmetatable({}, { __mode = "k" })  -- [text] = { path, size, flags } set by its addon
local fontDone  = setmetatable({}, { __mode = "k" })  -- [text] = what we applied (and what GetFont answered)
local fontLists = setmetatable({}, { __mode = "k" })  -- drop-down lists seen inside the window (refreshed often)
local menuPath, menuDelta = nil, 0                    -- nil = Arial Narrow, unchanged

local function NormPath(p) return string.lower((string.gsub(tostring(p or ""), "/", "\\"))) end
local function IsMenuFont(p) return NormPath(p):find("arialn%.ttf$") ~= nil end

local function MenuFontTarget()
    local key = FreeHubDB and FreeHubDB.menuFont
    local delta = FreeHubDB and tonumber(FreeHubDB.menuFontSize) or 0
    local path
    if key and LFM then path = LFM:FontPath(key, FONT) end
    if path and IsMenuFont(path) then path = nil end
    if not path and delta == 0 then return nil, 0 end
    return path or FONT, delta
end

local fontHooked = setmetatable({}, { __mode = "k" })
local fontBusy = false
local TouchFont

-- 1.7.3: an addon that repaints its texts in Arial Narrow (LibFreeUI refresh, a page rebuilt) made them flash
-- between that font and the menu font until the next pass (up to a second: texts flickering with Expressway).
-- Once a text has the menu font, its own SetFont is followed at once, in the same frame, by ours.
local function InHub(obj)
    local f, n = obj, 0
    while f and n < 40 do
        if f == frame or fontLists[f] then return true end
        f = f.GetParent and f:GetParent() or nil
        n = n + 1
    end
    return false
end

local function HookFont(obj)
    if fontHooked[obj] or not obj.SetFont then return end
    fontHooked[obj] = true
    hooksecurefunc(obj, "SetFont", function(self)
        if fontBusy or not menuPath or not InHub(self) then return end
        fontBusy = true
        pcall(TouchFont, self, menuPath, menuDelta)
        fontBusy = false
    end)
end

function TouchFont(obj, path, delta)
    local ok, p, s, fl = pcall(obj.GetFont, obj)
    if not ok or not p or not s then return end
    local d = fontDone[obj]
    if not d or d.got ~= p or math.abs(d.gotSize - s) > 0.05 then
        -- first time seen, or its addon set a font since our last pass: that font is the reference
        fontOrig[obj] = { p, s, fl }
        fontDone[obj], d = nil, nil
    end
    local o = fontOrig[obj]
    if not IsMenuFont(o[1]) then return end
    if path then
        local size = math.max(6, o[2] + delta)
        if d and d.path == path and d.size == size then return end
        local was = fontBusy
        fontBusy = true
        local okSet, res = pcall(obj.SetFont, obj, path, size, o[3] or "")
        local _, gp, gs = pcall(obj.GetFont, obj)
        if okSet and res ~= false and gp then
            fontDone[obj] = { path = path, size = size, got = gp, gotSize = gs or size }
        else
            -- the font did not load (an addon's font file can fail the first time): back to the original, retried later
            pcall(obj.SetFont, obj, o[1], o[2], o[3] or "")
            fontDone[obj] = nil
        end
        fontBusy = was
        if fontDone[obj] then HookFont(obj) end
    elseif d then
        local was = fontBusy
        fontBusy = true
        pcall(obj.SetFont, obj, o[1], o[2], o[3] or "")
        fontBusy = was
        fontDone[obj] = nil
    end
end

function WalkFonts(f, path, delta)
    if f.fhNoFont then return end
    if f.GetFrameStrata and f:GetFrameStrata() == "FULLSCREEN_DIALOG" then fontLists[f] = true end
    if f.GetObjectType and f:GetObjectType() == "EditBox" then TouchFont(f, path, delta) end
    for _, r in ipairs({ f:GetRegions() }) do
        if r.GetObjectType and r:GetObjectType() == "FontString" then TouchFont(r, path, delta) end
    end
    for _, c in ipairs({ f:GetChildren() }) do WalkFonts(c, path, delta) end
end

-- full = the whole window; otherwise only the open drop-down lists (they repaint their rows while scrolling)
local function FontPass(full)
    if not frame then return end
    if full then
        WalkFonts(frame, menuPath, menuDelta)
    elseif menuPath then
        for l in pairs(fontLists) do if l:IsShown() then WalkFonts(l, menuPath, menuDelta) end end
    end
end

local function ApplyMenuFont()
    menuPath, menuDelta = MenuFontTarget()
    FontPass(true)   -- with no font chosen, this puts Arial Narrow back
    if side and side.fontPick then side.fontPick.paint() end
end

-- product page -------------------------------------------------------
local function BuildPage()
    local p = CreateFrame("Frame", nil, content)
    p:SetAllPoints()
    page.frame = p

    local icon = p:CreateTexture(nil, "ARTWORK"); icon:SetSize(64, 64); icon:SetPoint("TOPLEFT", 24, -24)
    local iconBorder = CreateFrame("Frame", nil, p); iconBorder:SetAllPoints(icon); Border(iconBorder, 0.10)
    local title = Text(p, 22, C.text); title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 16, -2)
    local by = Text(p, 12, C.muted); by:SetPoint("LEFT", title, "RIGHT", 10, -2)
    local summary = Text(p, 13, C.dim); summary:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8); summary:SetWidth(PAGE_W - 280); summary:SetWordWrap(true)
    local tagHolder = CreateFrame("Frame", nil, p); tagHolder:SetSize(400, 22); tagHolder:SetPoint("TOPLEFT", icon, "BOTTOMRIGHT", 16, 18)
    page.icon, page.title, page.by, page.summary, page.tagHolder, page.tags = icon, title, by, summary, tagHolder, {}

    -- status + action (top right)
    local status = Text(p, 12, C.muted); status:SetPoint("TOPRIGHT", -48, -28); status:SetJustifyH("RIGHT")
    local action = Button(p, "", 150, true, function() if page.onAction then page.onAction() end end)
    action:SetPoint("TOPRIGHT", -24, -50)
    page.status, page.action = status, action
    -- "Enable and reload": the reload part needs a secure click (see FreeHub:ReloadOverlay)
    page.reload = FreeHub:ReloadOverlay(action, function() if page.enableId then FreeHub:SetAddOn(page.enableId, true) end end)

    -- tabs
    local tabY = -116
    local line = Fill(p, { 1, 1, 1, 0.07 }, "BORDER"); line:SetHeight(1)
    line:SetPoint("TOPLEFT", 24, tabY - 30); line:SetPoint("TOPRIGHT", -24, tabY - 30)
    page.tabs = {}
    local tx = 24
    for _, t in ipairs({ { "overview", "Overview" }, { "gallery", "Gallery" } }) do
        local b = CreateFrame("Button", nil, p)
        b.label = Text(b, 15, C.dim); b.label:SetPoint("LEFT"); b.label:SetText(t[2])
        b:SetSize(b.label:GetStringWidth() + 4, 30)
        b:SetPoint("TOPLEFT", tx, tabY)
        b.under = Fill(b, C.accent, "ARTWORK"); b.under:SetHeight(2); b.under:SetPoint("BOTTOMLEFT", 0, -1); b.under:SetPoint("BOTTOMRIGHT", 0, -1)
        b:SetScript("OnClick", function() page.tab = t[1]; page.Refresh(); LayoutView() end)
        page.tabs[t[1]] = b
        tx = tx + b:GetWidth() + 26
    end

    -- overview: the CurseForge description (headings, paragraphs, bullets), scrolls with the mouse wheel
    local ov = CreateFrame("ScrollFrame", nil, p); ov:SetPoint("TOPLEFT", 24, tabY - 46); ov:SetPoint("BOTTOMRIGHT", -30, 66)
    local ovc = CreateFrame("Frame", nil, ov); ovc:SetSize(PAGE_W - 54, 10); ov:SetScrollChild(ovc)
    ov:EnableMouseWheel(true)
    ov:SetScript("OnMouseWheel", function(self, d)
        local max = math.max(0, (ovc:GetHeight() or 0) - (self:GetHeight() or 0))
        self:SetVerticalScroll(math.max(0, math.min(max, (self:GetVerticalScroll() or 0) - d * 40)))
        if page.UpdateScrollBar then page.UpdateScrollBar() end
    end)
    local track = Fill(p, { 1, 1, 1, 0.06 }, "ARTWORK"); track:SetWidth(4)
    track:SetPoint("TOPRIGHT", -22, tabY - 46); track:SetPoint("BOTTOMRIGHT", -22, 66)
    local thumbBar = Fill(p, C.accent, "ARTWORK", 2); thumbBar:SetWidth(4)
    function page.UpdateScrollBar()
        local vh, ch = ov:GetHeight() or 1, ovc:GetHeight() or 1
        local shown = ov:IsShown() and ch > vh + 2
        track:SetShown(shown); thumbBar:SetShown(shown)
        if not shown then return end
        local th = math.max(20, vh * vh / ch)
        local off = (ov:GetVerticalScroll() or 0) / (ch - vh)
        thumbBar:SetHeight(th); thumbBar:ClearAllPoints()
        thumbBar:SetPoint("TOPRIGHT", track, "TOPRIGHT", 0, -(vh - th) * off)
    end
    page.overview, page.ovChild, page.blocks, page.bullets = ov, ovc, {}, {}
    local function block(i)
        local fs = page.blocks[i]
        if not fs then
            fs = Text(ovc, 13, C.dim); fs:SetJustifyH("LEFT"); fs:SetSpacing(2)
            page.blocks[i] = fs
            local dot = ovc:CreateTexture(nil, "ARTWORK"); dot:SetTexture(WHITE); dot:SetSize(5, 5)
            dot:SetVertexColor(unpack(C.accent)); dot:SetPoint("TOPRIGHT", fs, "TOPLEFT", -9, -5)
            page.bullets[i] = dot
        end
        return fs, page.bullets[i]
    end
    page.Block = block

    -- gallery: thumbnails 3 per row, click to enlarge
    local gal = CreateFrame("Frame", nil, p); gal:SetPoint("TOPLEFT", 24, tabY - 46); gal:SetPoint("BOTTOMRIGHT", -24, 70)
    page.gallery, page.thumbs = gal, {}
    local TW, TH = 214, 107
    local function PlaceThumbs(w)      -- as many per row as fit
        local per = math.max(1, math.min(3, math.floor((w - 48 + 9) / (TW + 9))))
        for i, b in ipairs(page.thumbs) do
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", ((i - 1) % per) * (TW + 9), -math.floor((i - 1) / per) * (TH + 9))
        end
    end
    for i = 1, 6 do
        local b = CreateFrame("Button", nil, gal)
        b:SetSize(TW, TH)
        b.bg = Fill(b, C.panel); b.bg:SetAllPoints()
        b.tex = b:CreateTexture(nil, "ARTWORK"); b.tex:SetAllPoints()
        Border(b, 0.08, "OVERLAY")
        b:SetScript("OnEnter", function(self) BorderColor(self, C.accent[1], C.accent[2], C.accent[3], 1) end)
        b:SetScript("OnLeave", function(self) BorderColor(self, 1, 1, 1, 0.08) end)
        b:SetScript("OnClick", function(self) page.ShowImage(self.index) end)
        page.thumbs[i] = b
    end
    PlaceThumbs(PAGE_W)
    -- the height this page needs at a width: the whole gallery, or some lines of the text (it scrolls by itself)
    function page.NeedH(w)
        if page.tab ~= "gallery" then return 46 - tabY + 150 + 66 end
        local n = page.entry and page.entry.gallery and math.min(6, #page.entry.gallery) or 0
        local per = math.max(1, math.min(3, math.floor((w - 48 + 9) / (TW + 9))))
        return 46 - tabY + math.max(1, math.ceil(n / per)) * (TH + 9) + 70
    end
    local noImg = Text(gal, 13, C.muted); noImg:SetPoint("TOPLEFT"); noImg:SetText("No pictures yet.")
    page.noImg = noImg

    -- lightbox
    local lb = CreateFrame("Button", nil, p)
    lb:SetAllPoints(view)
    lb:SetFrameLevel(p:GetFrameLevel() + 20)
    local lbbg = Fill(lb, { 0, 0, 0, 0.88 }); lbbg:SetAllPoints()
    local img = lb:CreateTexture(nil, "ARTWORK"); img:SetSize(PAGE_W - 80, (PAGE_W - 80) / 2); img:SetPoint("CENTER", 0, 10)
    local count = Text(lb, 12, C.dim); count:SetPoint("TOP", img, "BOTTOM", 0, -10)
    local function arrow(label, side, dir)
        local a = Button(lb, label, 36, false, function() page.ShowImage((page.imgIndex or 1) + dir) end)
        a:SetPoint(side, side == "LEFT" and 16 or -16, 10)
        return a
    end
    arrow("<", "LEFT", -1)
    arrow(">", "RIGHT", 1)
    local lbHint = Text(lb, 11, C.muted); lbHint:SetPoint("BOTTOM", 0, 16); lbHint:SetText("Click anywhere to close")
    lb:SetScript("OnClick", function(self) self:Hide() end)
    lb:Hide()
    page.lightbox, page.lbImage, page.lbCount = lb, img, count

    -- footer: link
    local foot = CreateFrame("Frame", nil, p); foot:SetPoint("BOTTOMLEFT"); foot:SetPoint("BOTTOMRIGHT"); foot:SetHeight(56)
    local fbg = Fill(foot, C.panel, "BACKGROUND", -5); fbg:SetAllPoints()
    local fl = Fill(foot, { 1, 1, 1, 0.06 }, "BORDER"); fl:SetHeight(1); fl:SetPoint("TOPLEFT"); fl:SetPoint("TOPRIGHT")
    local linkLabel = Text(foot, 12, C.muted); linkLabel:SetPoint("LEFT", 24, 0)
    local link = CreateFrame("EditBox", nil, foot)
    link:SetHeight(26); link:SetPoint("LEFT", 150, 0); link:SetPoint("RIGHT", -80, 0)
    link:SetAutoFocus(false); link:SetTextInsets(8, 8, 0, 0)
    SetFont(link, 12); link:SetTextColor(unpack(C.text))
    local lbg2 = Fill(link, C.control); lbg2:SetAllPoints(); Border(link, 0.08)
    link:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    link:SetScript("OnTextChanged", function(self, user) if user then self:SetText(page.url or ""); self:HighlightText() end end)
    link:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    local copyHint = Text(foot, 11, C.muted); copyHint:SetPoint("LEFT", link, "RIGHT", 10, 0); copyHint:SetText("Ctrl+C")
    page.linkLabel, page.link, page.copyHint = linkLabel, link, copyHint

    -- the tabs and what is under them, below a head of any height
    function page.PlaceHead(y)
        if y == tabY then return end
        tabY = y
        line:ClearAllPoints(); line:SetPoint("TOPLEFT", 24, y - 30); line:SetPoint("TOPRIGHT", -24, y - 30)
        ov:ClearAllPoints(); ov:SetPoint("TOPLEFT", 24, y - 46); ov:SetPoint("BOTTOMRIGHT", -30, 66)
        gal:ClearAllPoints(); gal:SetPoint("TOPLEFT", 24, y - 46); gal:SetPoint("BOTTOMRIGHT", -24, 70)
        track:ClearAllPoints(); track:SetPoint("TOPRIGHT", -22, y - 46); track:SetPoint("BOTTOMRIGHT", -22, 66)
    end

    -- follow the window size
    local function fitImage()
        local iw = math.max(100, math.min((view:GetWidth() or PAGE_W) - 120, 2 * ((view:GetHeight() or PAGE_H) - 120)))
        img:SetSize(iw, iw / 2)
        count:SetWidth(iw)
    end
    count:SetJustifyH("CENTER")
    lb:SetScript("OnSizeChanged", fitImage); lb:SetScript("OnShow", fitImage)
    p:SetScript("OnSizeChanged", function(_, w, h)
        w = w or PAGE_W
        summary:SetWidth(math.max(200, w - 280))
        PlaceThumbs(w)
        if page.ovChild then page.ovChild:SetWidth(math.max(200, w - 54)) end
        if page.entry and page.Refresh then page.Refresh() end
    end)

    function page.ShowImage(i)
        local list = page.entry and page.entry.gallery or {}
        if #list == 0 then return end
        i = tonumber(i) or 1
        if i < 1 then i = #list elseif i > #list then i = 1 end
        page.imgIndex = i
        local g = list[i]
        page.lbImage:SetTexture(type(g) == "table" and g.path or g)
        local cap = (type(g) == "table" and g.title) and ("|cffedeff3" .. g.title .. "|r" .. (g.text and ("  —  " .. g.text) or "") .. "     ") or ""
        page.lbCount:SetText(cap .. "|cff808590" .. i .. " / " .. #list .. "|r")
        page.lightbox:Show()
    end

    function page.Refresh()
        local e = page.entry
        if not e then return end
        local st = State(e.id)
        icon:SetTexture(e.icon)
        title:SetText(e.title)
        by:SetText("by " .. (e.author or "?"))
        summary:SetText(e.summary or "")
        -- tags: under the summary, which takes two or three lines in a narrow window
        local sumH = math.max(14, summary:GetStringHeight() or 14)
        tagHolder:ClearAllPoints(); tagHolder:SetPoint("TOPLEFT", icon, "TOPRIGHT", 16, -math.max(46, 34 + sumH + 4))
        page.PlaceHead(-math.max(116, 24 + math.max(46, 34 + sumH + 4) + 22 + 20))
        for _, t in ipairs(page.tags) do t:Hide() end
        local x = 0
        for i, tag in ipairs(e.tags or {}) do
            local t = page.tags[i]
            if not t then
                t = CreateFrame("Frame", nil, tagHolder); t:SetHeight(20)
                t.bg = Fill(t, C.control); t.bg:SetAllPoints(); Border(t, 0.10)
                t.label = Text(t, 11, C.dim); t.label:SetPoint("CENTER")
                page.tags[i] = t
            end
            t.label:SetText(tag)
            t:SetWidth(t.label:GetStringWidth() + 16)
            t:ClearAllPoints(); t:SetPoint("LEFT", tagHolder, "LEFT", x, 0)
            x = x + t:GetWidth() + 6
            t:Show()
        end
        -- status and action
        local v = Version(e.id)
        status:SetText((STATE_LABEL[st] or "") .. (v and st ~= "missing" and ("  ·  " .. v) or ""))
        status:SetTextColor(unpack(st == "loaded" and C.good or C.muted))
        page.onAction = nil
        page.enableId = nil
        if page.reload and not InCombatLockdown() then page.reload:Hide() end
        if st == "disabled" or st == "installed" then
            action.label:SetText("Enable and reload")
            page.enableId = e.id
            -- page.onAction = function() EnableAddOn(e.id, UnitName("player")); ReloadUI() end   -- ReloadUI is protected here
            page.onAction = function()   -- only reached when the secure overlay could not be made (combat)
                FreeHub:SetAddOn(e.id, true)
                print("|cffff8a3dFree Hub|r: enabled. Type /reload to load it.")
            end
            if page.reload and not InCombatLockdown() then page.reload:Show() end
            action:Show()
        elseif st == "loaded" and registry[e.id] and registry[e.id].embed then
            action.label:SetText("Open options")
            page.onAction = function() Select(e.id, true) end
            action:Show()
        else
            action:Hide()
        end
        -- link
        page.url = e.url
        if e.url then
            linkLabel:SetText(st == "missing" and "Get it on CurseForge" or "CurseForge page")
            link:SetText(e.url); link:Show(); copyHint:Show()
        else
            linkLabel:SetText("Not published yet")
            link:Hide(); copyHint:Hide()
        end
        -- tabs
        page.tab = page.tab or "overview"
        for k, b in pairs(page.tabs) do
            local on = (k == page.tab)
            b.under:SetShown(on)
            b.label:SetTextColor(unpack(on and C.text or C.dim))
        end
        -- tab widths are measured again here: a tab measured while the window was still hidden can read zero
        local tabX = 24
        for _, k in ipairs({ "overview", "gallery" }) do
            local b = page.tabs[k]
            b:SetSize(b.label:GetStringWidth() + 4, 30)
            b:ClearAllPoints(); b:SetPoint("TOPLEFT", tabX, tabY)
            tabX = tabX + b:GetWidth() + 26
        end
        ov:SetShown(page.tab == "overview")
        gal:SetShown(page.tab == "gallery")
        -- overview blocks
        local W = math.max(200, (ov:GetWidth() or (PAGE_W - 54)))
        ovc:SetWidth(W)
        -- places the blocks and returns the total height; GetStringHeight can be stale on the first pass
        local function placeBlocks()
            local y, n = 0, 0
            for i, blk in ipairs(e.description or {}) do
                n = i
                local fs, dot = page.Block(i)
                fs:ClearAllPoints(); dot:Hide()
                if blk.h then
                    SetFont(fs, 16); fs:SetTextColor(unpack(C.text)); fs:SetText(blk.h)
                    y = y - (i > 1 and 12 or 0)
                    fs:SetWidth(W); fs:SetPoint("TOPLEFT", ovc, "TOPLEFT", 0, y)
                    y = y - (fs:GetStringHeight() or 16) - 8
                elseif blk.li then
                    SetFont(fs, 13); fs:SetTextColor(unpack(C.dim)); fs:SetText(blk.li)
                    fs:SetWidth(W - 18); fs:SetPoint("TOPLEFT", ovc, "TOPLEFT", 18, y); dot:Show()
                    y = y - (fs:GetStringHeight() or 14) - 5
                else
                    SetFont(fs, 13); fs:SetTextColor(unpack(C.dim)); fs:SetText(blk.p or "")
                    fs:SetWidth(W); fs:SetPoint("TOPLEFT", ovc, "TOPLEFT", 0, y)
                    y = y - (fs:GetStringHeight() or 14) - 10
                end
                fs:Show()
            end
            for i = n + 1, #page.blocks do page.blocks[i]:Hide(); page.bullets[i]:Hide() end
            return y
        end
        ovc:SetHeight(math.max(10, -placeBlocks()))
        if page.lastEntry ~= e then ov:SetVerticalScroll(0); page.lastEntry = e end
        page.UpdateScrollBar()
        -- measure again on the next frame, once the text has laid out, so the last lines are not clipped
        C_Timer.After(0, function()
            if page.lastEntry ~= e or page.tab ~= "overview" then return end
            ovc:SetHeight(math.max(10, -placeBlocks()))
            page.UpdateScrollBar()
        end)
        -- gallery
        local list = e.gallery or {}
        for i, b in ipairs(page.thumbs) do
            local g = list[i]
            if g then b.tex:SetTexture(type(g) == "table" and g.path or g); b.index = i; b:Show() else b:Hide() end
        end
        page.noImg:SetShown(#list == 0)
    end
end

local function ShowPage(e)
    if not page.frame then BuildPage() end
    page.entry = e
    page.tab = "overview"
    page.lightbox:Hide()
    page.Refresh()
    page.frame:Show()
end

-- sidebar ----------------------------------------------------------------
-- 1.7: a compact tree that fits without scrolling: groups (click to fold), one 24-px row per addon with a small
-- icon, the name without "Free", its state ("loaded") and a switch to turn it on or off. Switch changes wait
-- until "Apply and reload" (a secure /reload button, ReloadUI() being protected on Forever).
ns.GROUPS = {
    { key = "ui",     label = "INTERFACE",     ids = { "FreeUnitFrames", "FreeBars", "FreeNameplates", "FreeChat", "FreeMinimap",
                                                       "FreeBags", "FreeTooltip", "FreeDataBars" } },
    { key = "combat", label = "COMBAT",        ids = { "FreeSwing", "FreeThreat", "FreeAuras" } },
    { key = "group",  label = "GROUP & GUILD", ids = { "FreeLFG", "FreeGuild" } },
    { key = "tools",  label = "TOOLS",         ids = { "FreeQoL", "FreeUI" } },
}
-- pure: entries -> groups { {key, label, list}... }; addons in no group go to the last one; empty groups dropped
function ns.GroupEntries(catalog, groups, skip)
    local where, out, byKey = {}, {}, {}
    for gi, g in ipairs(groups) do
        for oi, id in ipairs(g.ids) do where[id] = { gi, oi } end
        out[gi] = { key = g.key, label = g.label, list = {} }
    end
    for _, e in ipairs(catalog) do
        if e.id ~= skip then
            local w = where[e.id] or { #groups, 1000 }
            local l = out[w[1]].list
            l[#l + 1] = { e = e, order = w[2] }
        end
    end
    local res = {}
    for _, g in ipairs(out) do
        table.sort(g.list, function(x, y) if x.order ~= y.order then return x.order < y.order end return x.e.id < y.e.id end)
        if #g.list > 0 then
            local l = {}
            for i, it in ipairs(g.list) do l[i] = it.e end
            res[#res + 1] = { key = g.key, label = g.label, list = l }
        end
    end
    return res
end
-- pure: "Free Unit Frames" -> "Unit Frames", "FreeSwing" -> "Swing"
function ns.ShortTitle(t)
    t = t or ""
    local s = t:gsub("^Free%s+", ""):gsub("^Free(%u)", "%1")
    return s ~= "" and s or t
end

local pending = {}   -- [id] = true/false: wanted state, applied with the reload
local function Enabled(st) return st == "loaded" or st == "installed" end
local function PendingCount()
    local n = 0
    for id, v in pairs(pending) do if v ~= Enabled(State(id)) then n = n + 1 end end
    return n
end
-- names to try for "this character": on this server names have a space and UnitName("player") gives the first
-- name only, which the game does not know as a character; each change is checked with GetAddOnInfo's reason
local function CharNames()
    local out, seen = {}, {}
    local function add(n) if type(n) == "string" and n ~= "" and not seen[n] then seen[n] = true; out[#out + 1] = n end end
    add(UnitName("player"))
    if UnitFullName then add((UnitFullName("player"))) end
    if GetUnitName then add(GetUnitName("player", false)) end
    if UnitPVPName then add(UnitPVPName("player")) end
    return out
end
-- This character's name as the game keys its addon list (WTF\...\<First-Last>\AddOns.txt): "First Last".
-- UnitName gives the first name only; one of the other calls gives both (seen 03/12: "Retyert Ezr").
-- Never nil (= all characters): changing other characters is not wanted.
function CharName()
    local names = CharNames()
    for _, n in ipairs(names) do if n:find(" ") then return n end end
    for _, n in ipairs(names) do if n:find("-") then return (n:gsub("%-[^%-]*$", "")) end end   -- "Name-Realm"
    return nil
end
-- true / false: this character's own state; nil when the client cannot say
function CharEnabled(id)
    local who = CharName()
    if not who then return nil end
    local CA = C_AddOns or {}
    local ok, v
    if CA.GetAddOnEnableState then ok, v = pcall(CA.GetAddOnEnableState, id, who)
    elseif GetAddOnEnableState then ok, v = pcall(GetAddOnEnableState, who, id) end
    if ok and type(v) == "number" then return v > 0 end
    if ok and type(v) == "boolean" then return v end
    return nil
end
-- One way to switch an addon on or off, shared by the sidebar, the product pages and Free UI (03/12):
-- for this character only, under its full name. Checked with the character's own state when the client gives it.
local function SetAddOn(id, v)
    local CA = C_AddOns or {}
    local f = v and (CA.EnableAddOn or EnableAddOn) or (CA.DisableAddOn or DisableAddOn)
    local who = CharName()
    if not (f and who) then return false end
    -- for _, who in ipairs(CharNames()) do pcall(f, id, who) end   -- the first name alone is a character that does not exist
    -- return (pcall(f, id))   -- nil = all characters: not wanted
    if not pcall(f, id, who) then return false end
    local now = CharEnabled(id)
    return now == nil or now == v
end
local function SaveStates()
    local CA = C_AddOns or {}
    local save = CA.SaveAddOns or SaveAddOns
    if save then pcall(save) end
end
local function ApplyPending()
    local asked, failed = {}, {}
    for id, v in pairs(pending) do
        if v ~= Enabled(State(id)) then
            asked[id] = v
            if not SetAddOn(id, v) then failed[#failed + 1] = id end
        end
    end
    SaveStates()
    FreeHubDB.applyAsked = next(asked) and asked or nil   -- checked at the next login
    FreeHubDB.applyFailed = #failed > 0 and failed or nil
end
-- public: Free UI's "Modules" step uses the same wanted states as the sidebar, so both windows always agree
function FreeHub:AddOnState(id) return State(id) end
function FreeHub:WantAddOn(id)
    local v = pending[id]; if v == nil then v = Enabled(State(id)) end
    return v
end
function FreeHub:SetWantAddOn(id, v)
    pending[id] = v and true or false
    if pending[id] == Enabled(State(id)) then pending[id] = nil end
    if ns.RefreshSidebar then ns.RefreshSidebar() end
end
function FreeHub:ApplyAddOnChanges() ApplyPending() end
function FreeHub:SetAddOn(id, v) local ok = SetAddOn(id, v); SaveStates(); return ok end

-- options search -----------------------------------------------------------
-- Each time an addon's options are shown in the hub (Select), their texts are read once into an index:
-- searchIndex[id] = { { text, folded, fs, shown, root }... }. Typing only filters that index; it never reads
-- the frames again. Texts on tabs that are not shown are indexed too (shown = false): a click opens the addon
-- and highlights the text only when it is on screen. Addons that are not loaded are not indexed.
local ACCENTS = {   -- UTF-8 two-byte letters -> plain letter (both cases; the text is lowercased first)
    ["\195\169"] = "e", ["\195\137"] = "e", ["\195\168"] = "e", ["\195\136"] = "e",
    ["\195\170"] = "e", ["\195\138"] = "e", ["\195\171"] = "e", ["\195\139"] = "e",
    ["\195\160"] = "a", ["\195\128"] = "a", ["\195\162"] = "a", ["\195\130"] = "a",
    ["\195\164"] = "a", ["\195\132"] = "a",
    ["\195\174"] = "i", ["\195\142"] = "i", ["\195\175"] = "i", ["\195\143"] = "i",
    ["\195\180"] = "o", ["\195\148"] = "o", ["\195\182"] = "o", ["\195\150"] = "o",
    ["\195\185"] = "u", ["\195\153"] = "u", ["\195\187"] = "u", ["\195\155"] = "u",
    ["\195\188"] = "u", ["\195\156"] = "u",
    ["\195\167"] = "c", ["\195\135"] = "c",
}
local SEARCH_MAX_NODES, SEARCH_MAX_HITS = 4000, 300
local searchIndex = {}

-- accents first, then lowercase: string.lower on raw UTF-8 bytes can change a lead byte (C3 -> E3 in a Latin-1 locale)
local function Fold(s)
    s = string.gsub(tostring(s or ""), "\195[\128-\191]", function(c) return ACCENTS[c] or c end)
    return (string.lower(s))
end

local function EntryTitle(id)
    for _, e in ipairs(ns.CATALOG or {}) do if e.id == id then return ns.ShortTitle(e.title) end end
    return id
end

local function IsShownChain(fs, top)
    local f = fs
    while f and f ~= top do
        if f.IsShown and not f:IsShown() then return false end
        f = f.GetParent and f:GetParent() or nil
    end
    return true
end

local function IndexOptions(id, root)
    local list, byKey, count = {}, {}, 0
    local function add(fs)
        local ok, t = pcall(fs.GetText, fs)
        if not ok or type(t) ~= "string" or t == "" or not string.find(t, "%a") then return end
        local folded = Fold(t)
        local shown = IsShownChain(fs, root)
        local at = byKey[folded]
        if at then
            -- same text on several tabs: keep the one that is on screen
            if shown and not list[at].shown then list[at].fs, list[at].shown = fs, true end
            return
        end
        list[#list + 1] = { text = t, folded = folded, fs = fs, shown = shown, root = root }
        byKey[folded] = #list
    end
    local function walk(f)
        count = count + 1
        if count > SEARCH_MAX_NODES then return end
        for _, r in ipairs({ f:GetRegions() }) do
            if r.GetObjectType and r:GetObjectType() == "FontString" then add(r) end
        end
        for _, c in ipairs({ f:GetChildren() }) do walk(c) end
    end
    pcall(walk, root)
    searchIndex[id] = list
end

-- query is already folded; returns { { id, item }... } sorted by addon name, then by text order
local function SearchOptions(query)
    local ids = {}
    for id in pairs(searchIndex) do ids[#ids + 1] = id end
    table.sort(ids, function(a, b) return EntryTitle(a) < EntryTitle(b) end)
    local hits = {}
    for _, id in ipairs(ids) do
        for _, it in ipairs(searchIndex[id]) do
            if string.find(it.folded, query, 1, true) then
                hits[#hits + 1] = { id = id, item = it }
                if #hits >= SEARCH_MAX_HITS then return hits end
            end
        end
    end
    return hits
end

-- scroll the options' scroll frame (best effort) and flash the text for a moment
local function RevealText(it)
    local fs = it.fs
    if not fs or not it.shown then return end
    pcall(function()
        local f = fs:GetParent()
        while f and f ~= it.root do
            if f.GetObjectType and f:GetObjectType() == "ScrollFrame" then
                local sc = f:GetScrollChild()
                if sc and sc.GetTop and fs.GetTop and sc:GetTop() and fs:GetTop() then
                    local want = sc:GetTop() - fs:GetTop() - 30
                    f:SetVerticalScroll(math.max(0, math.min(want, f:GetVerticalScrollRange() or 0)))
                end
                break
            end
            f = f.GetParent and f:GetParent() or nil
        end
        if vbar:IsShown() and content:GetTop() and fs:GetTop() then ScrollTo(nil, content:GetTop() - fs:GetTop() - 60) end
    end)
    local r, g, b, a = fs:GetTextColor()
    fs:SetTextColor(unpack(C.accent))
    C_Timer.After(2.5, function() if fs.SetTextColor then fs:SetTextColor(r, g, b, a) end end)
end

-- 1.12: the sidebar folds to the end of the longest addon name: no switches, no states, no settings block
local FOLD_TEXT = 43        -- where a name starts in its row
local function FoldedWidth()
    local w = 0
    for _, b in pairs(entries) do
        b.name:ClearAllPoints(); b.name:SetPoint("LEFT", b.icon, "RIGHT", 7, 0)      -- unbounded: its real width
        w = math.max(w, b.name:GetStringWidth() or 0)
    end
    for _, cap in pairs(side.caps or {}) do w = math.max(w, (cap.text:GetStringWidth() or 0) + 20 - FOLD_TEXT) end
    return math.max(112, math.min(SIDE_W, math.ceil(8 + FOLD_TEXT + w + 14)))
end
local SHORT_STATE = { loaded = "loaded", disabled = "off", installed = "on reload", missing = "get it" }
local function RefreshSidebar()
    local mini = FreeHubDB.sideFolded and true or false
    FreeHubDB.folded = FreeHubDB.folded or {}
    -- a search replaces the groups by its results (the groups come back when the box is empty)
    local query = string.gsub(string.gsub(Fold(side.query), "^%s+", ""), "%s+$", "")
    local searching = query ~= ""
    local groups = searching and {} or ns.GroupEntries(ns.CATALOG, ns.GROUPS, ADDON)
    local TOP = -94   -- below the search box (top -62, 24 px)
    -- the list stops above the footer (settings block), whatever its height: no overlap, all rows reachable
    local footH = side.footer and side.footer:GetHeight() or 190
    local bottom = -((side:GetHeight() or 600) - footH - 8)
    -- row height: as tall as fits (20 to 26 px); the wheel still scrolls if even 20 px is too much
    local rows, caps = 0, #groups
    for _, g in ipairs(groups) do if not FreeHubDB.folded[g.key] then rows = rows + #g.list end end
    local room = TOP - bottom - caps * 22 - 4
    local ROW = math.max(20, math.min(26, math.floor(room / math.max(rows, 1))))
    local y = TOP + (side.scroll or 0)
    local function visible(top, h) return top <= TOP + 8 and top - h >= bottom end
    side.caps = side.caps or {}
    for _, c in pairs(side.caps) do c:Hide() end
    for _, b in pairs(entries) do b:Hide() end
    for gi, g in ipairs(groups) do
        local cap = side.caps[g.key]
        if not cap then
            cap = CreateFrame("Button", nil, side)
            cap.arrow = Text(cap, 10, C.muted); cap.arrow:SetPoint("LEFT", 6, 0)
            cap.text = Text(cap, 11, C.accent); cap.text:SetPoint("LEFT", 20, 0)
            cap.count = Text(cap, 10, C.muted); cap.count:SetPoint("RIGHT", -6, 0)
            cap:SetScript("OnClick", function() FreeHubDB.folded[g.key] = not FreeHubDB.folded[g.key] or nil; side.scroll = 0; RefreshSidebar() end)
            side.caps[g.key] = cap
        end
        local folded = FreeHubDB.folded[g.key]
        cap:ClearAllPoints(); cap:SetPoint("TOPLEFT", side, "TOPLEFT", 8, y)
        cap.arrow:SetText(folded and ">" or "v"); cap.text:SetText(g.label)
        local on = 0
        for _, e in ipairs(g.list) do if State(e.id) == "loaded" then on = on + 1 end end
        cap.count:SetText(on .. "/" .. #g.list)
        cap:SetSize(sideW - 16, 20); cap.count:SetShown(not mini)
        cap:SetShown(visible(y, 18)); y = y - 22
        if not folded then
            for _, e in ipairs(g.list) do
                local b = entries[e.id]
                if b then
                    b:SetSize(sideW - 16, ROW - 2)
                    b:ClearAllPoints(); b:SetPoint("TOPLEFT", side, "TOPLEFT", 8, y)
                    local st = State(e.id)
                    local want = pending[e.id]
                    if want == nil then want = Enabled(st) end
                    b.icon:SetTexture(e.icon)
                    local isz = math.min(18, ROW - 6); b.icon:SetSize(isz, isz)
                    b.name:SetText(ns.ShortTitle(e.title))
                    local changed = st ~= "missing" and want ~= Enabled(st)
                    b.state:SetText(changed and (want and "on reload" or "off on reload") or SHORT_STATE[st])
                    b.state:SetTextColor(unpack(changed and C.accent or (st == "loaded" and C.good or C.muted)))
                    b.icon:SetDesaturated(st == "missing" or not want)
                    b.icon:SetAlpha(st == "missing" and 0.5 or 1)
                    b.name:SetTextColor(unpack((st == "missing" or not want) and C.muted or C.text))
                    b.sw:SetShown(st ~= "missing" and not mini)
                    b.state:SetShown(not mini)
                    b.name:ClearAllPoints(); b.name:SetPoint("LEFT", b.icon, "RIGHT", 7, 0)
                    if mini then b.name:SetPoint("RIGHT", -2, 0) else b.name:SetPoint("RIGHT", b.state, "LEFT", -4, 0) end
                    b.sw.paint(want)
                    local sel = (current == e.id)
                    b.bg:SetVertexColor(unpack(sel and C.control or C.side))
                    b.mark:SetShown(sel)
                    b:SetShown(visible(y, ROW - 2))
                    y = y - ROW
                end
            end
        end
        y = y - 2
    end
    -- search results: "Addon › text", one row each; a click opens the addon on that text
    side.hitRows = side.hitRows or {}
    local hits = searching and SearchOptions(query) or {}
    side.hits = hits
    for i, hit in ipairs(hits) do
        local b = side.hitRows[i]
        if not b then
            b = CreateFrame("Button", nil, side)
            b.bg = Fill(b, C.side); b.bg:SetAllPoints()
            b.text = Text(b, 12, C.text); b.text:SetPoint("LEFT", 8, 0); b.text:SetPoint("RIGHT", -6, 0); b.text:SetWordWrap(false)
            b:SetScript("OnEnter", function(self) self.bg:SetVertexColor(unpack(C.panel)) end)
            b:SetScript("OnLeave", function(self) self.bg:SetVertexColor(unpack(C.side)) end)
            b:SetScript("OnClick", function(self) if self.hit then ns.OpenHit(self.hit) end end)
            side.hitRows[i] = b
        end
        b.hit = hit
        b:SetSize(sideW - 16, 22)
        b:ClearAllPoints(); b:SetPoint("TOPLEFT", side, "TOPLEFT", 8, y)
        -- "|" in an option's text would start a colour code: double it
        local label = string.gsub(hit.item.text, "|", "||")
        b.text:SetText("|cffff8a3d" .. EntryTitle(hit.id) .. "|r  \226\128\186  " .. label)
        b:SetShown(visible(y, 22))
        y = y - 22
    end
    for i = #hits + 1, #side.hitRows do side.hitRows[i]:Hide() end
    if searching and #hits == 0 then
        side.noHit = side.noHit or Text(side, 12, C.muted)
        side.noHit:ClearAllPoints(); side.noHit:SetPoint("TOPLEFT", side, "TOPLEFT", 12, y - 4)
        side.noHit:SetText("No option matches. Only the addons whose options you opened are searched.")
        side.noHit:SetWidth(sideW - 24)
        side.noHit:Show()
        y = y - 40
    elseif side.noHit then
        side.noHit:Hide()
    end
    -- apply bar: shown while switches differ from the game's state
    local n = PendingCount()
    if side.apply then
        side.apply:SetShown(n > 0); side.apply.label:SetText(mini and "Apply (" .. n .. ")" or "Apply " .. n .. " change" .. (n > 1 and "s" or "") .. " and reload")
        if side.applySecure and not InCombatLockdown() then side.applySecure:SetShown(n > 0) end
        if side.setupBtn then side.setupBtn:SetShown(n == 0); side.scalePick:SetShown(n == 0) end
        -- folded: the block keeps "Unlock all", and the apply button while it is needed
        if side.footPending ~= (n > 0) then side.footPending = n > 0; side.FitFooter(); return RefreshSidebar() end
    end
    local total = (TOP + (side.scroll or 0)) - y
    side.maxScroll = math.max(0, total - (TOP - bottom) + 8)
    if (side.scroll or 0) > side.maxScroll then side.scroll = side.maxScroll; return RefreshSidebar() end
    -- a slim bar when the list is longer than its room (mouse wheel)
    side.bar:SetShown(side.maxScroll > 8)
    if side.maxScroll > 8 then
        local len, all = TOP - bottom, TOP - bottom + side.maxScroll
        local h = math.max(20, len * len / all)
        side.bar:SetHeight(h); side.bar:ClearAllPoints()
        side.bar:SetPoint("TOPRIGHT", side, "TOPRIGHT", -2, TOP - (len - h) * (side.scroll or 0) / side.maxScroll)
    end
end
-- folds or unfolds the sidebar; the right part keeps its width, so the window follows
-- atLogin: the saved width of the window and of the folded sidebar are used as they are
local function FoldSidebar(on, atLogin)
    FreeHubDB.sideFolded = on or nil
    local was = sideW
    sideW = on and (atLogin and FreeHubDB.foldW or FoldedWidth()) or SIDE_W
    if on then FreeHubDB.foldW = sideW end
    side:SetWidth(sideW)
    view:SetPoint("TOPLEFT", sideW, 0)
    side.FitFooter()
    if was ~= sideW and not atLogin then
        local l, t = frame:GetLeft(), frame:GetTop()
        FreeHubDB.w = (FreeHubDB.w or DEFAULT_W) + sideW - was
        FreeHubDB.h = FreeHubDB.h or DEFAULT_H
        FitWindow(l, t)
        SavePlace()
    end
    RefreshSidebar()
    LayoutView()
end
ns.RefreshSidebar = function() if side then RefreshSidebar() end end

function Select(id, forceOptions)
    current = id
    Unembed()
    if page.frame then page.frame:Hide() end
    local e
    for _, it in ipairs(ns.CATALOG) do if it.id == id then e = it end end
    local reg = registry[id]
    -- loaded addons that support the hub show their own options; others get the product page
    if reg and reg.embed and State(id) == "loaded" and (forceOptions or not FreeHubDB.pageFirst) then
        local ok, child = pcall(reg.embed, content)
        if ok and child then
            embedded, embeddedFrame = id, child
            -- wider than the window, it may reach past the screen: the game must not push it back (its left part was cut)
            if not child.IsClampedToScreen or child:IsClampedToScreen() then child.fhClamped = true; child:SetClampedToScreen(false) end
            scrollX, scrollY = 0, 0
            IndexOptions(id, child)
            LayoutView()
            PaintHair()
            RefreshSidebar()
            if menuPath then FontPass(true) end
            return
        end
        -- the addon failed halfway: take back what it already put here (it would show over the product page), and report it
        if reg.unembed then pcall(reg.unembed) end
        if not ok and geterrorhandler then geterrorhandler()(child) end
    end
    scrollX, scrollY = 0, 0
    LayoutView()
    if e then ShowPage(e); LayoutView(); PaintHair() end
    RefreshSidebar()
    if menuPath then FontPass(true) end
end

-- a search result was clicked: open the addon's options (even with "product page first"), then show the text
function ns.OpenHit(hit)
    if not frame or not side then return end
    local id, folded = hit.id, hit.item.folded
    current = id
    side.query = ""
    side.scroll = 0
    if side.search then side.search:SetText(""); side.search.hint:Show() end
    if not frame:IsShown() then frame:Show() end   -- OnShow selects the current addon first; the next line overrides it
    Select(id, true)
    -- the options were read again by Select: find the same text in the new index
    local list = searchIndex[id] or {}
    for _, it in ipairs(list) do
        if it.folded == folded then RevealText(it); break end
    end
    RefreshSidebar()
end

local function Build()
    frame = CreateFrame("Frame", "FreeHubFrame", UIParent); do local L = LibStub and LibStub("LibFreeUI-1.0", true); if L and L.CombatGuard then L:CombatGuard(frame) end end   -- closed in a fight, reopened after
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:SetResizable(true)
    frame:EnableMouse(true)
    -- 1.13: a first opening picks a scale that suits the screen; a window from before keeps its look
    FreeHubDB.scale = tonumber(FreeHubDB.scale) or (FreeHubDB.w and 1) or ns.AutoScale(UIParent:GetWidth(), UIParent:GetHeight())
    frame:SetScale(FreeHubDB.scale)
    frame:SetSize(FreeHubDB.w or DEFAULT_W, FreeHubDB.h or DEFAULT_H)
    frame:SetPoint("CENTER")
    if frame.SetDontSavePosition then frame:SetDontSavePosition(true) end
    tinsert(UISpecialFrames, "FreeHubFrame")
    local shadow = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    shadow:SetTexture(MEDIA .. "shadow"); shadow:SetVertexColor(0, 0, 0, 0.8)
    shadow:SetPoint("TOPLEFT", -36, 36); shadow:SetPoint("BOTTOMRIGHT", 36, -36)
    local bg = Fill(frame, C.bg, "BACKGROUND", -6); bg:SetAllPoints()
    Border(frame, 0.09)

    -- sidebar
    side = CreateFrame("Frame", nil, frame)
    side:SetPoint("TOPLEFT"); side:SetPoint("BOTTOMLEFT"); side:SetWidth(SIDE_W)
    local sbg = Fill(side, C.side, "BACKGROUND", -5); sbg:SetAllPoints()
    local sline = Fill(side, { 1, 1, 1, 0.06 }, "BORDER"); sline:SetWidth(1); sline:SetPoint("TOPRIGHT"); sline:SetPoint("BOTTOMRIGHT")
    local top = Fill(side, C.accent, "BORDER", 2); top:SetHeight(2); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT")
    local head = CreateFrame("Frame", nil, side); head:SetPoint("TOPLEFT"); head:SetPoint("TOPRIGHT"); head:SetHeight(56)
    head:EnableMouse(true); head:RegisterForDrag("LeftButton")
    head:SetScript("OnDragStart", function() frame:StartMoving() end)
    head:SetScript("OnDragStop", function() frame:StopMovingOrSizing(); SavePlace() end)
    local hicon = head:CreateTexture(nil, "ARTWORK"); hicon:SetTexture(MEDIA .. "icon"); hicon:SetSize(30, 30); hicon:SetPoint("LEFT", 14, -2)
    local htitle = Text(head, 16, C.text); htitle:SetPoint("LEFT", hicon, "RIGHT", 10, 6); htitle:SetText("Free Hub")
    local hsub = Text(head, 11, C.muted); hsub:SetPoint("TOPLEFT", htitle, "BOTTOMLEFT", 0, -3); hsub:SetText("by DecardCain")
    side.capInstalled = Text(side, 11, C.accent)
    side.capMissing = Text(side, 11, C.accent)
    side.none = Text(side, 12, C.muted); side.none:SetText("No Free addon found.")
    -- click the Free Hub title: its own product page (description, gallery, CurseForge link)
    local about = CreateFrame("Button", nil, head); about:SetPoint("TOPLEFT", 8, -6); about:SetPoint("BOTTOMRIGHT", -30, 6)
    about:RegisterForDrag("LeftButton")
    about:SetScript("OnDragStart", function() frame:StartMoving() end)
    about:SetScript("OnDragStop", function() frame:StopMovingOrSizing(); SavePlace() end)
    about:SetScript("OnEnter", function() htitle:SetTextColor(unpack(C.accent)) end)
    about:SetScript("OnLeave", function() htitle:SetTextColor(unpack(C.text)) end)
    about:SetScript("OnClick", function() Select(ADDON); RefreshSidebar() end)

    -- fold / unfold the sidebar: two strokes make the arrow
    local fold = CreateFrame("Button", nil, head); fold:SetSize(22, 26); fold:SetPoint("RIGHT", -5, 0)
    local fa, fb = Fill(fold, C.dim, "ARTWORK"), Fill(fold, C.dim, "ARTWORK")
    fa:SetSize(9, 2); fb:SetSize(9, 2); fa:SetPoint("CENTER", 0, 3); fb:SetPoint("CENTER", 0, -3)
    function fold.paint()
        local on = FreeHubDB.sideFolded
        fa:SetRotation(math.rad(on and -45 or 45)); fb:SetRotation(math.rad(on and 45 or -45))
        hicon:SetShown(not on); hsub:SetShown(not on)
        htitle:ClearAllPoints()
        if on then htitle:SetPoint("LEFT", 12, -2) else htitle:SetPoint("LEFT", hicon, "RIGHT", 10, 6) end
        side.search:SetWidth(sideW - 16)
        side.search.hint:SetText(on and "Search" or "Search options")
    end
    fold:SetScript("OnEnter", function(self)
        fa:SetVertexColor(unpack(C.accent)); fb:SetVertexColor(unpack(C.accent))
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(FreeHubDB.sideFolded and "Show the switches and the settings" or "Reduce this list to the names", 1, 1, 1)
        GameTooltip:Show()
    end)
    fold:SetScript("OnLeave", function() fa:SetVertexColor(unpack(C.dim)); fb:SetVertexColor(unpack(C.dim)); GameTooltip:Hide() end)
    fold:SetScript("OnClick", function() side.scroll = 0; side.fontList:Hide(); side.scaleList:Hide(); FoldSidebar(not FreeHubDB.sideFolded); GameTooltip:Hide() end)
    side.fold = fold

    -- search box: looks in the options of the addons shown so far (see IndexOptions)
    local sbox = CreateFrame("EditBox", nil, side)
    sbox:SetSize(SIDE_W - 16, 24); sbox:SetPoint("TOPLEFT", side, "TOPLEFT", 8, -62)
    sbox:SetAutoFocus(false); sbox:SetMaxLetters(60)
    sbox:SetFont(FONT, 12, ""); sbox:SetTextColor(unpack(C.text))
    sbox:SetTextInsets(8, 24, 0, 0)
    local sboxBg = Fill(sbox, C.control); sboxBg:SetAllPoints(); Border(sbox, 0.08)
    local hint = Text(sbox, 12, C.muted); hint:SetPoint("LEFT", 8, 0); hint:SetText("Search options")
    sbox.hint = hint
    local function clearSearch()
        side.query = ""; side.scroll = 0
        sbox:SetText(""); hint:Show()
        RefreshSidebar()
    end
    local clr = CreateFrame("Button", nil, sbox); clr:SetSize(18, 18); clr:SetPoint("RIGHT", -3, 0)
    local clrX = Text(clr, 12, C.muted); clrX:SetPoint("CENTER"); clrX:SetText("x")
    clr:SetScript("OnEnter", function() clrX:SetTextColor(unpack(C.accent)) end)
    clr:SetScript("OnLeave", function() clrX:SetTextColor(unpack(C.muted)) end)
    clr:SetScript("OnClick", clearSearch)
    sbox:SetScript("OnTextChanged", function(self, userInput)
        hint:SetShown(self:GetText() == "")
        if not userInput then return end   -- SetText from the code does not start a search
        side.query = self:GetText(); side.scroll = 0
        RefreshSidebar()
    end)
    sbox:SetScript("OnEnterPressed", function(self)
        local first = side.hits and side.hits[1]
        self:ClearFocus()
        if first then ns.OpenHit(first) end
    end)
    sbox:SetScript("OnEscapePressed", function(self) self:ClearFocus(); clearSearch() end)
    side.search = sbox
    Discover()
    side:EnableMouseWheel(true)
    side:SetScript("OnMouseWheel", function(_, d)
        side.scroll = math.max(0, math.min(side.maxScroll or 0, (side.scroll or 0) - d * 50))
        RefreshSidebar()
    end)
    side:HookScript("OnSizeChanged", function() if side.apply and frame:IsShown() then side.FitFooter(); RefreshSidebar() end end)
    side.bar = Fill(side, C.accent, "OVERLAY"); side.bar:SetWidth(3); side.bar:Hide()
    for _, e in ipairs(ns.CATALOG) do if e.id ~= ADDON then   -- Free Hub itself: the title above opens its page
        local b = CreateFrame("Button", nil, side)
        b:SetSize(SIDE_W - 16, 24)
        b.bg = Fill(b, C.side); b.bg:SetAllPoints()
        b.mark = Fill(b, C.accent, "ARTWORK"); b.mark:SetWidth(2); b.mark:SetPoint("TOPLEFT"); b.mark:SetPoint("BOTTOMLEFT")
        b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(18, 18); b.icon:SetPoint("LEFT", 18, 0)
        -- switch (on / off with the next reload)
        local sw = CreateFrame("Button", nil, b); sw:SetSize(24, 12); sw:SetPoint("RIGHT", -6, 0)
        local track = Fill(sw, C.control); track:SetAllPoints()
        local knob = Fill(sw, C.dim, "OVERLAY"); knob:SetSize(10, 10)
        function sw.paint(on)
            track:SetVertexColor(unpack(on and C.accent or C.control))
            knob:ClearAllPoints()
            if on then knob:SetPoint("RIGHT", -1, 0); knob:SetVertexColor(unpack(C.onAccent))
            else knob:SetPoint("LEFT", 1, 0); knob:SetVertexColor(unpack(C.dim)) end
        end
        sw:SetScript("OnClick", function()
            FreeHub:SetWantAddOn(e.id, not FreeHub:WantAddOn(e.id))
        end)
        b.sw = sw
        b.state = Text(b, 10, C.muted); b.state:SetPoint("RIGHT", sw, "LEFT", -6, 0); b.state:SetJustifyH("RIGHT")
        b.name = Text(b, 12, C.text); b.name:SetPoint("LEFT", b.icon, "RIGHT", 7, 0); b.name:SetPoint("RIGHT", b.state, "LEFT", -4, 0)
        b.name:SetJustifyH("LEFT"); b.name:SetWordWrap(false)
        b:SetScript("OnEnter", function(self) if current ~= e.id then self.bg:SetVertexColor(unpack(C.panel)) end end)
        b:SetScript("OnLeave", function(self) if current ~= e.id then self.bg:SetVertexColor(unpack(C.side)) end end)
        b:SetScript("OnClick", function() Select(e.id) end)
        entries[e.id] = b
    end end

    -- sidebar footer: settings
    local sf = CreateFrame("Frame", nil, side); sf:SetPoint("BOTTOMLEFT", 0, 0); sf:SetPoint("BOTTOMRIGHT", -1, 0); sf:SetHeight(190)
    -- 1.13: in a low window the settings fold behind one line ("Settings"), to leave the room to the addon list
    local set = CreateFrame("Frame", nil, sf); set:SetHeight(148)
    local more = CreateFrame("Button", nil, sf); more:SetSize(SIDE_W - 24, 20); more:SetPoint("TOPLEFT", 12, -6)
    local mtext = Text(more, 11, C.dim); mtext:SetPoint("LEFT"); mtext:SetText("Settings")
    local marrow = Text(more, 10, C.muted); marrow:SetPoint("RIGHT", -4, 0)
    more:SetScript("OnEnter", function() mtext:SetTextColor(unpack(C.accent)) end)
    more:SetScript("OnLeave", function() mtext:SetTextColor(unpack(C.dim)) end)
    more:SetScript("OnClick", function()
        side.setOpen = not side.setOpen
        side.fontList:Hide(); side.scaleList:Hide()
        side.FitFooter(); RefreshSidebar()
    end)
    function side.FitFooter()
        local mini = FreeHubDB.sideFolded and true or false
        local short = not mini and (side:GetHeight() or DEFAULT_H) < SHORT
        local shut = mini or (short and not side.setOpen)
        local n = PendingCount()
        more:SetShown(short); marrow:SetText(side.setOpen and "v" or ">")
        set:SetShown(not shut)
        set:ClearAllPoints(); set:SetPoint("TOPLEFT", 0, short and -22 or 0); set:SetPoint("TOPRIGHT", 0, short and -22 or 0)
        local y = mini and -10 or shut and -30 or short and -140 or -118      -- the apply button
        sf:SetHeight(mini and (n > 0 and 78 or 44) or shut and (n > 0 and 98 or 64) or short and 212 or 190)
        side.apply:ClearAllPoints()
        side.apply:SetPoint("TOPLEFT", 12, y); side.apply:SetPoint("RIGHT", -11, 0)
        side.unlockAll.paint()
        side.fold.paint()
    end
    side.footer = sf   -- RefreshSidebar keeps the addon list above this block
    local sfl = Fill(sf, { 1, 1, 1, 0.06 }, "BORDER"); sfl:SetHeight(1); sfl:SetPoint("TOPLEFT"); sfl:SetPoint("TOPRIGHT")
    local function toggleRow(y, label, get, put)
        local r = CreateFrame("Button", nil, set); r:SetSize(SIDE_W - 24, 22); r:SetPoint("TOPLEFT", 12, y)
        local box = r:CreateTexture(nil, "ARTWORK"); box:SetSize(12, 12); box:SetPoint("LEFT"); box:SetTexture(WHITE)
        local l = Text(r, 11, C.dim); l:SetPoint("LEFT", box, "RIGHT", 8, 0); l:SetPoint("RIGHT"); l:SetWordWrap(false); l:SetText(label)
        local function paint() box:SetVertexColor(unpack(get() and C.accent or C.control)) end
        r:SetScript("OnClick", function() put(not get()); paint() end)
        r.paint = paint
        return r
    end
    side.optMinimap = toggleRow(-12, "One minimap button (hide own)",
        function() return FreeHubDB.hideChildButtons ~= false end,
        function(v)
            FreeHubDB.hideChildButtons = v
            for _, info in pairs(registry) do if info.minimap then pcall(info.minimap, not v) end end
        end)
    side.optPage = toggleRow(-38, "Open product page first",
        function() return FreeHubDB.pageFirst end,
        function(v) FreeHubDB.pageFirst = v end)

    -- 1.8.0: one switch for every Free addon's move mode (each addon keeps its own unlock as well)
    local ub = CreateFrame("Button", nil, sf); ub:SetHeight(24)
    ub:SetPoint("BOTTOMLEFT", 12, 10); ub:SetPoint("BOTTOMRIGHT", -12, 10)
    local ubg = Fill(ub, C.control); ubg:SetAllPoints(); Border(ub, 0.08)
    local ul = Text(ub, 12, C.text); ul:SetPoint("CENTER")
    local function LFL() return LibStub and LibStub("LibFreeLayout-1.0", true) end
    local function upaint()
        local L = LFL()
        local on = L and L.AnyUnlocked and L:AnyUnlocked()
        local all = FreeHubDB.sideFolded and " all" or " all frames"
        ul:SetText((on and "Lock" or "Unlock") .. all)
        ubg:SetVertexColor(unpack(on and C.accent or C.control))
        ul:SetTextColor(unpack(on and C.onAccent or C.text))
    end
    ub:SetScript("OnClick", function()
        local L = LFL()
        if not (L and L.ToggleAll) then print("|cffff8a3dFree Hub|r: no Free addon with movable frames is loaded.") return end
        L:ToggleAll(); upaint()
    end)
    ub:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Every Free addon's move mode at once", 1, 0.54, 0.24)
        GameTooltip:AddLine("Each addon keeps its own unlock too (/fuf, /fb, /swing...). /free unlock, /free lock.", 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    ub:SetScript("OnLeave", function() GameTooltip:Hide() end)
    ub:SetScript("OnShow", upaint)
    side.unlockAll = { paint = upaint }

    -- menu font: a drop-down (each font shown in itself, opens upwards) and the size offset
    local fcap = Text(set, 11, C.dim); fcap:SetPoint("TOPLEFT", 12, -66); fcap:SetText("Menu font")
    local fsize = Text(set, 11, C.muted); fsize:SetPoint("TOPRIGHT", -12, -66); fsize:SetJustifyH("RIGHT")
    local pick = CreateFrame("Button", nil, set); pick:SetHeight(24)
    pick:SetPoint("TOPLEFT", 12, -84); pick:SetPoint("TOPRIGHT", -68, -84)
    local pbg = Fill(pick, C.control); pbg:SetAllPoints(); Border(pick, 0.08)
    local pval = Text(pick, 12, C.text); pval:SetPoint("LEFT", 8, 0); pval:SetPoint("RIGHT", -20, 0); pval:SetWordWrap(false)
    local parrow = Text(pick, 11, C.dim); parrow:SetPoint("RIGHT", -7, 0); parrow:SetText("^")
    pick:SetScript("OnEnter", function() pbg:SetVertexColor(unpack(C.hover)) end)
    pick:SetScript("OnLeave", function() pbg:SetVertexColor(unpack(C.control)) end)
    local function sizeButton(label, x, dir)
        local b = Button(set, label, 26, false, function()
            local v = math.max(-3, math.min(3, (tonumber(FreeHubDB.menuFontSize) or 0) + dir))
            FreeHubDB.menuFontSize = (v ~= 0) and v or nil
            ApplyMenuFont()
        end)
        b:SetHeight(24); b:SetPoint("TOPRIGHT", x, -84)
        return b
    end
    local minus, plus = sizeButton("-", -40, -1), sizeButton("+", -12, 1)
    -- setup wizard (Setup.lua): scale, game settings, chat windows
    local setupBtn = Button(set, "Setup wizard", 98, false, function()
        frame:Hide()
        if FreeHubSetup and FreeHubSetup.Show then FreeHubSetup.Show() end
    end)
    setupBtn:SetHeight(24); setupBtn:SetPoint("TOPLEFT", 12, -118)
    side.setupBtn = setupBtn
    -- 1.13: the scale of this window only. A list, so that nothing moves under the mouse while choosing
    local sp = CreateFrame("Button", nil, set); sp:SetHeight(24)
    sp:SetPoint("TOPLEFT", 116, -118); sp:SetPoint("RIGHT", -12, 0)
    local spbg = Fill(sp, C.control); spbg:SetAllPoints(); Border(sp, 0.08)
    local spt = Text(sp, 12, C.text); spt:SetPoint("LEFT", 8, 0); spt:SetWordWrap(false)
    local spa = Text(sp, 11, C.dim); spa:SetPoint("RIGHT", -7, 0); spa:SetText("^")
    sp:SetScript("OnEnter", function(self)
        spbg:SetVertexColor(unpack(C.hover))
        if side.scaleList:IsShown() then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Scale of the Free Hub window", 1, 0.54, 0.24)
        GameTooltip:AddLine("Only this window. Drag its bottom-right corner to change its width and height.", 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    sp:SetScript("OnLeave", function() spbg:SetVertexColor(unpack(C.control)); GameTooltip:Hide() end)
    function sp.paint() spt:SetText(string.format("Scale %d%%", math.floor((FreeHubDB.scale or 1) * 100 + 0.5))) end
    side.scalePick = sp
    local apply = Button(sf, "Apply and reload", SIDE_W - 24, true, function() end)
    apply:SetHeight(24); apply:SetPoint("TOPLEFT", 12, -118); apply:Hide()
    side.apply = apply
    side.applySecure = FreeHub:ReloadOverlay(apply, ApplyPending)

    local slist = CreateFrame("Frame", nil, frame)
    slist:SetFrameStrata("FULLSCREEN_DIALOG"); slist:EnableMouse(true); slist:Hide()
    slist:SetSize(130, (#SCALES + 1) * 22 + 2)
    local slbg = Fill(slist, { 0.11, 0.115, 0.13, 1 }); slbg:SetAllPoints(); Border(slist, 0.12)
    local srows = {}
    for i = 1, #SCALES + 1 do
        local v = SCALES[#SCALES + 1 - i]        -- the largest on top; the last row has none: back to the default
        local r = CreateFrame("Button", nil, slist); r:SetHeight(22)
        r:SetPoint("TOPLEFT", 1, -1 - (i - 1) * 22); r:SetPoint("TOPRIGHT", -1, -1 - (i - 1) * 22)
        r.hl = Fill(r, { 1, 1, 1, 0.08 }, "ARTWORK"); r.hl:SetAllPoints(); r.hl:Hide()
        r.text = Text(r, 12, C.text); r.text:SetPoint("LEFT", 8, 0); r.text:SetPoint("RIGHT", -4, 0); r.text:SetWordWrap(false)
        r.text:SetText(v and string.format("%d%%", v * 100 + 0.5) or "Default size")
        r.value = v
        r:SetScript("OnEnter", function(self) self.hl:Show() end)
        r:SetScript("OnLeave", function(self) self.hl:Hide() end)
        r:SetScript("OnClick", function() slist:Hide(); if v then FreeHub:SetWindowScale(v) else FreeHub:ResetWindow() end end)
        srows[i] = r
    end
    do local L = LibStub and LibStub("LibFreeUI-1.0", true); if L and L.ListMouse then L.ListMouse(slist, srows) end end
    sp:SetScript("OnClick", function()
        if slist:IsShown() then slist:Hide(); return end
        GameTooltip:Hide(); side.fontList:Hide()
        slist:SetFrameStrata("FULLSCREEN_DIALOG")
        slist:SetFrameLevel(frame:GetFrameLevel() + 100)
        for _, r in ipairs(srows) do
            r:SetFrameLevel(slist:GetFrameLevel() + 2)     -- above the list, or it takes their clicks
            r.text:SetTextColor(unpack(r.value and math.abs(r.value - (FreeHubDB.scale or 1)) < 0.01 and C.accent or C.text))
        end
        slist:ClearAllPoints(); slist:SetPoint("BOTTOMLEFT", sp, "TOPLEFT", 0, 2)
        slist:Show()
    end)
    side.scaleList = slist

    local function FontItems()
        local out = { { key = false, label = "Default (Arial Narrow)", path = FONT } }
        if LFM then
            for _, it in ipairs(LFM:ListFonts() or {}) do
                if it.key ~= "ARIALN" then out[#out + 1] = { key = it.key, label = it.label, path = it.path } end
            end
        end
        return out
    end
    local list = CreateFrame("Frame", nil, frame)
    list.fhNoFont = true   -- the rows show each font in itself
    list:SetFrameStrata("FULLSCREEN_DIALOG")
    list:SetPoint("BOTTOMLEFT", pick, "TOPLEFT", 0, 2)
    list:SetWidth(230)
    list:EnableMouse(true); list:EnableMouseWheel(true)
    list:Hide()
    local lbg = Fill(list, { 0.11, 0.115, 0.13, 1 }); lbg:SetAllPoints(); Border(list, 0.12)
    local ROWS, RH, offset, rows = 12, 22, 0, {}
    local track = Fill(list, { 1, 1, 1, 0.06 }, "OVERLAY"); track:SetWidth(4); track:SetPoint("TOPRIGHT", -2, -2); track:SetPoint("BOTTOMRIGHT", -2, 2)
    local thumb = Fill(list, C.accent, "OVERLAY", 2); thumb:SetWidth(4)
    local function render()
        local items = FontItems()
        offset = math.max(0, math.min(offset, #items - ROWS))
        list:SetHeight(math.min(ROWS, #items) * RH + 2)
        if #items > ROWS then
            local h = ROWS * RH - 2
            local th = math.max(16, h * ROWS / #items)
            thumb:SetHeight(th); thumb:ClearAllPoints()
            thumb:SetPoint("TOPRIGHT", list, "TOPRIGHT", -2, -2 - (h - th) * offset / (#items - ROWS))
            track:Show(); thumb:Show()
        else
            track:Hide(); thumb:Hide()
        end
        local cur = FreeHubDB.menuFont or false
        for i = 1, ROWS do
            local it, r = items[i + offset], rows[i]
            if it then
                r.key = it.key
                local ok, res = pcall(r.text.SetFont, r.text, it.path or FONT, 13, "")
                if not ok or res == false then SetFont(r.text, 13) end
                r.text:SetText(it.label or "")
                r.text:SetTextColor(unpack(it.key == cur and C.accent or C.text))
                r:Show()
            else
                r:Hide()
            end
        end
    end
    for i = 1, ROWS do
        local r = CreateFrame("Button", nil, list)
        r:SetHeight(RH)
        r:SetPoint("TOPLEFT", 1, -1 - (i - 1) * RH); r:SetPoint("TOPRIGHT", -8, -1 - (i - 1) * RH)
        r.hl = Fill(r, { 1, 1, 1, 0.08 }, "ARTWORK"); r.hl:SetAllPoints(); r.hl:Hide()
        r.text = Text(r, 13, C.text); r.text:SetPoint("LEFT", 8, 0); r.text:SetPoint("RIGHT", -4, 0); r.text:SetWordWrap(false)
        r:SetScript("OnEnter", function(s) s.hl:Show() end)
        r:SetScript("OnLeave", function(s) s.hl:Hide() end)
        r:SetScript("OnClick", function(s)
            list:Hide()
            FreeHubDB.menuFont = s.key or nil
            ApplyMenuFont()
        end)
        rows[i] = r
    end
    list:SetScript("OnMouseWheel", function(_, d) offset = offset - d * 3; render() end)
    pick:SetScript("OnClick", function()
        if list:IsShown() then list:Hide(); return end
        side.scaleList:Hide()
        list:ClearAllPoints(); list:SetPoint("BOTTOMLEFT", pick, "TOPLEFT", 0, 2)
        offset = 0
        for i, it in ipairs(FontItems()) do if it.key == (FreeHubDB.menuFont or false) then offset = math.max(0, i - 6) end end
        list:SetFrameLevel(frame:GetFrameLevel() + 100)
        for _, r in ipairs(rows) do r:SetFrameLevel(list:GetFrameLevel() + 2) end     -- above the list, or it takes their clicks
        render(); list:Show()
    end)
    do local L = LibStub and LibStub("LibFreeUI-1.0", true); if L and L.ListMouse then L.ListMouse(list, rows) end end
    side.fontPick = pick
    side.fontList = list
    function pick.paint()
        local label = "Default (Arial Narrow)"
        if FreeHubDB.menuFont then
            label = FreeHubDB.menuFont
            for _, it in ipairs(FontItems()) do if it.key == FreeHubDB.menuFont then label = it.label end end
        end
        pval:SetText(label)
        local d = tonumber(FreeHubDB.menuFontSize) or 0
        fsize:SetText("Size " .. (d > 0 and ("+" .. d) or tostring(d)))
        if list:IsShown() then render() end
    end

    -- content
    view = CreateFrame("Frame", nil, frame)
    view:SetPoint("TOPLEFT", SIDE_W, 0); view:SetPoint("BOTTOMRIGHT")
    content = CreateFrame("Frame", nil, view)
    -- the scroll bars: drag them, click beside the thumb, or use the mouse wheel over them
    local function Bar(vertical)
        local bar = CreateFrame("Button", nil, frame)
        bar:SetFrameLevel(frame:GetFrameLevel() + 50)
        local track = Fill(bar, { 1, 1, 1, 0.06 }, "ARTWORK")
        local thumb = CreateFrame("Button", nil, bar)
        local tfill = Fill(thumb, C.accent, "ARTWORK")
        if vertical then
            bar:SetPoint("TOPRIGHT", view, "TOPRIGHT", 0, -46); bar:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", 0, 26); bar:SetWidth(BAR_H)
            track:SetWidth(4); track:SetPoint("TOP"); track:SetPoint("BOTTOM"); thumb:SetWidth(BAR_H)
            tfill:SetWidth(4); tfill:SetPoint("TOP"); tfill:SetPoint("BOTTOM")
        else
            bar:SetPoint("BOTTOMLEFT", view, "BOTTOMLEFT", 8, 0); bar:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", -26, 0); bar:SetHeight(BAR_H)
            track:SetHeight(4); track:SetPoint("LEFT"); track:SetPoint("RIGHT"); thumb:SetHeight(BAR_H)
            tfill:SetHeight(4); tfill:SetPoint("LEFT"); tfill:SetPoint("RIGHT")
        end
        bar.thumb = thumb
        -- the way along the bar, in its own units, whatever the scale of the window
        local function Cursor()
            local x, y = GetCursorPosition()
            return (vertical and -y or x) / bar:GetEffectiveScale()
        end
        local function Move(v) if vertical then ScrollTo(nil, v) else ScrollTo(v) end end
        local function At() return vertical and scrollY or scrollX end
        local function Release(self) self:SetScript("OnUpdate", nil); tfill:SetVertexColor(unpack(C.accent)) end
        thumb:SetScript("OnMouseDown", function(self)
            local c0, s0 = Cursor(), At()
            tfill:SetVertexColor(unpack(C.accentHi))
            self:SetScript("OnUpdate", function()
                if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then Release(self); return end
                Move(s0 + (Cursor() - c0) * (bar.perPixel or 1))
            end)
        end)
        thumb:SetScript("OnMouseUp", Release)
        thumb:SetScript("OnHide", Release)
        bar:SetScript("OnClick", function()
            local start = vertical and -(thumb:GetTop() or 0) or (thumb:GetLeft() or 0)
            Move(At() + (Cursor() < start and -1 or 1) * ((vertical and view:GetHeight() or view:GetWidth()) or 0) * 0.8)
        end)
        bar:EnableMouseWheel(true)
        bar:SetScript("OnMouseWheel", function(_, d) Move(At() - d * 60) end)
        bar:Hide()
        return bar
    end
    hbar, vbar = Bar(false), Bar(true)
    content:SetScript("OnMouseWheel", function(_, d) ScrollTo(nil, scrollY - d * 60) end)      -- on only when the height scrolls
    view:SetScript("OnSizeChanged", LayoutView)

    local close = CreateFrame("Button", nil, frame); close:SetSize(26, 26); close:SetPoint("TOPRIGHT", -10, -12)
    close:SetFrameLevel(frame:GetFrameLevel() + 40)
    local x1 = Fill(close, C.dim, "ARTWORK"); x1:SetSize(14, 2); x1:SetPoint("CENTER"); x1:SetRotation(math.rad(45))
    local x2 = Fill(close, C.dim, "ARTWORK"); x2:SetSize(14, 2); x2:SetPoint("CENTER"); x2:SetRotation(math.rad(-45))
    close:SetScript("OnEnter", function() x1:SetVertexColor(unpack(C.accent)); x2:SetVertexColor(unpack(C.accent)) end)
    close:SetScript("OnLeave", function() x1:SetVertexColor(unpack(C.dim)); x2:SetVertexColor(unpack(C.dim)) end)
    close:SetScript("OnClick", function() frame:Hide() end)

    frame:SetScript("OnShow", function()
        FitWindow()                              -- the resolution or the interface scale may have changed
        side.FitFooter(); side.scalePick.paint()
        side.optMinimap.paint(); side.optPage.paint(); if side.unlockAll then side.unlockAll.paint() end
        menuPath, menuDelta = MenuFontTarget()   -- fonts of other addons may have been registered since
        side.fontPick.paint()
        Select(current or (ns.CATALOG[1] and ns.CATALOG[1].id))
    end)
    -- menu font: texts created later (a tab opened for the first time, a page rebuilt) get it at the next
    -- mouse release or within a second; open drop-down lists are checked ten times a second.
    local fontClock, listClock, wasDown, pending = 0, 0, false, nil
    frame:SetScript("OnUpdate", function(_, elapsed)
        if not menuPath then return end
        fontClock, listClock = fontClock + elapsed, listClock + elapsed
        local down = IsMouseButtonDown and (IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")) or false
        if wasDown and not down then pending = 0.05 end
        wasDown = down
        if pending then
            pending = pending - elapsed
            if pending <= 0 then pending = nil; fontClock = 0; FontPass(true) end
        end
        if fontClock >= 1 then fontClock = 0; FontPass(true) end
        if listClock >= 0.1 then listClock = 0; FontPass(false) end
    end)
    -- resize grip (bottom-right corner)
    local grip = CreateFrame("Button", nil, frame)
    grip:SetSize(18, 18); grip:SetPoint("BOTTOMRIGHT", -2, 2)
    grip:SetFrameLevel(frame:GetFrameLevel() + 60)
    for i = 1, 3 do
        local d = Fill(grip, C.muted, "OVERLAY"); d:SetSize(2 + 4 * i, 2)
        d:SetPoint("BOTTOMRIGHT", -2, 2 + 4 * (i - 1)); d:SetRotation(math.rad(-45))
        grip["d" .. i] = d
    end
    local function gripColor(c) for i = 1, 3 do grip["d" .. i]:SetVertexColor(unpack(c)) end end
    grip:SetScript("OnEnter", function(self)
        gripColor(C.accent)
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
        GameTooltip:AddLine("Drag: width and height", 1, 1, 1)
        GameTooltip:AddLine("Right-click: default size", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    grip:SetScript("OnLeave", function() gripColor(C.muted); GameTooltip:Hide() end)
    local function EndSizing()
        if not sizing then return end
        frame:StopMovingOrSizing()
        sizing = false
        SavePlace(true)
    end
    grip:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" or Locked() then return end
        GameTooltip:Hide(); CloseLists(); side.fontList:Hide(); side.scaleList:Hide()
        sizing = true
        frame:StartSizing("BOTTOMRIGHT")
    end)
    grip:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" and not sizing then FreeHub:ResetWindow() else EndSizing() end
    end)

    -- an embedded addon moves the hub from its own header: remember where it went
    if hooksecurefunc then hooksecurefunc(frame, "StopMovingOrSizing", function() SavePlace() end) end
    frame:SetScript("OnHide", function() EndSizing(); SavePlace(); side.fontList:Hide(); side.scaleList:Hide(); Unembed() end)
    if FreeHubDB.sideFolded then FoldSidebar(true, true) else side.FitFooter() end
    FitWindow()
    -- the resolution or the interface scale changes while the window is open
    local screen = CreateFrame("Frame", nil, UIParent); screen:SetAllPoints(UIParent)
    screen:SetScript("OnSizeChanged", function()
        C_Timer.After(0, function() if frame:IsShown() then FitWindow(); LayoutView(); PaintHair() end end)
    end)
    frame:Hide()
end

-- the scale of this window (1 = 100 %). The scale button stays under the mouse, unless the screen has no room for that.
function FreeHub:SetWindowScale(v)
    if not frame then Build() end
    if Locked() then print("|cffff8a3dFree Hub|r: the scale can change after this fight.") return end
    local old = frame:GetScale() or 1
    local px, py = side.scalePick:GetCenter()
    local l, b = frame:GetLeft(), frame:GetBottom()
    FreeHubDB.scale = v
    frame:SetScale(v)
    if px and py and l and b then
        local rw, rh = Room()
        local mw, mh = MinSize()
        local _, h = ns.FitSize(FreeHubDB.w or DEFAULT_W, FreeHubDB.h or DEFAULT_H, mw, mh, rw, rh)
        FitWindow(px * old / v - (px - l), py * old / v - (py - b) + h)
    else
        FitWindow()
    end
    SavePlace()
    LayoutView(); PaintHair()
    side.scalePick.paint()
end
-- the size, scale and place of a first opening
function FreeHub:ResetWindow()
    if not frame then Build() end
    if Locked() then print("|cffff8a3dFree Hub|r: the size can change after this fight.") return end
    FreeHubDB.w, FreeHubDB.h, FreeHubDB.left, FreeHubDB.top = nil, nil, nil, nil
    if FreeHubDB.sideFolded then FreeHubDB.w = DEFAULT_W + sideW - SIDE_W end
    FreeHubDB.scale = ns.AutoScale(UIParent:GetWidth(), UIParent:GetHeight())
    frame:SetScale(FreeHubDB.scale)
    FitWindow()
    LayoutView(); PaintHair()
    side.scalePick.paint()
end

function FreeHub:Open(id)
    if not frame then Build() end
    if id then current = id end
    if frame:IsShown() then Select(current) else frame:Show() end
end
function FreeHub:Toggle(id)
    if not frame then Build() end
    if frame:IsShown() and (not id or id == current) then frame:Hide() else self:Open(id) end
end
function FreeHub:Hide() if frame then frame:Hide() end end
-- the hub window, so an embedded addon can move it from its own header
function FreeHub:GetFrame() if not frame then Build() end return frame end

-- ------------------------------------------------------------ boot, minimap, slash
local boot = CreateFrame("Frame")
boot:RegisterEvent("ADDON_LOADED")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" and name == ADDON then
        FreeHubDB = FreeHubDB or {}
        if FreeHubDB.hideChildButtons == nil then FreeHubDB.hideChildButtons = true end
        FreeHubDB.minimap = FreeHubDB.minimap or { hide = false }
    elseif event == "PLAYER_LOGIN" then
        local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
        local Icon = LibStub and LibStub("LibDBIcon-1.0", true)
        if LDB and Icon then
            local obj = LDB:NewDataObject("FreeHub", {
                type = "launcher", text = "Free Hub", icon = MEDIA .. "icon",
                OnClick = function() FreeHub:Toggle() end,
                OnTooltipShow = function(tt)
                    tt:AddLine("Free Hub")
                    tt:AddLine("|cffffffffClick|r  open the Free addons", 0.8, 0.8, 0.8)
                end,
            })
            if obj then Icon:Register("FreeHub", obj, FreeHubDB.minimap) end
        end
        FreeHubDB.applyFailed = nil
        FreeHubDB.charName = CharName()
        if FreeHubDB.applyAsked then
            local bad = {}
            for id, v in pairs(FreeHubDB.applyAsked) do if (IsAddOnLoaded(id) and true or false) ~= v then bad[#bad + 1] = id end end
            if #bad > 0 then
                table.sort(bad)
                print("|cffff8a3dFree Hub|r: the game did not take the change for " .. (CharName() or "this character") .. ": "
                    .. table.concat(bad, ", ") .. ". Use the game's AddOns list for these, and type /free debug.")
            end
            FreeHubDB.applyAsked = nil
        end
        -- the addons registered before PLAYER_LOGIN: apply the minimap choice now
        for _, info in pairs(registry) do if info.minimap then pcall(info.minimap, not FreeHub:ManagesMinimap()) end end
    end
end)

SLASH_FREEHUB1 = "/free"
SLASH_FREEHUB2 = "/freehub"
SlashCmdList.FREEHUB = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "setup" and FreeHubSetup and FreeHubSetup.Show then FreeHubSetup.Show() return end
    if msg == "reset" then FreeHub:ResetWindow(); FreeHub:Open() return end
    if msg == "unlock" or msg == "lock" then
        local L = LibStub and LibStub("LibFreeLayout-1.0", true)
        if L and L.SetAllUnlocked then L:SetAllUnlocked(msg == "unlock") else print("|cffff8a3dFree Hub|r: no Free addon with movable frames is loaded.") end
        if side and side.unlockAll then side.unlockAll.paint() end
        return
    end
    if msg == "debug" then   -- the character name used for the addon switches, and each Free addon's state
        local P = function(t) print("|cffff8a3dFree Hub|r: " .. t) end
        local names = {}
        for _, n in ipairs(CharNames()) do names[#names + 1] = "\"" .. n .. "\"" end
        P("names: " .. table.concat(names, ", ") .. "  ->  character: " .. tostring(CharName()))
        for _, e in ipairs(ns.CATALOG) do
            local mine = CharEnabled(e.id)
            P(e.id .. ": " .. State(e.id) .. ", this character: " .. (mine == nil and "?" or (mine and "on" or "off")))
        end
        return
    end
    FreeHub:Toggle()
end

-- /rl = /reload, as ElvUI and Ace3 do (Thibault, 03/12). Only when no other addon already gives /rl (ElvUI, Ace3...).
-- If the game ever refuses ReloadUI() from an addon here, it says so in the chat (ADDON_ACTION_BLOCKED) and the
-- secure "Apply and reload" buttons stay the way round it.
do
    local taken = false
    for key in pairs(SlashCmdList) do
        for i = 1, 9 do
            local v = _G["SLASH_" .. key .. i]
            if not v then break end
            if type(v) == "string" and v:lower() == "/rl" then taken = true end
        end
    end
    if not taken then
        SLASH_FREEHUBRELOAD1 = "/rl"
        SlashCmdList.FREEHUBRELOAD = function()
            -- ReloadUI is refused in combat: say so instead of failing silently
            if InCombatLockdown() then print("|cffff8a3dFree Hub|r: no reload in combat, type /reload after the fight.") return end
            ReloadUI()
        end
    end
    local warn = CreateFrame("Frame")
    warn:RegisterEvent("ADDON_ACTION_BLOCKED")
    warn:SetScript("OnEvent", function(_, _, addon, fn)
        if addon == "FreeHub" and type(fn) == "string" and fn:find("ReloadUI") then
            print("|cffff8a3dFree Hub|r: the game refused /rl from an addon: type /reload.")
        end
    end)
end
