-- Free Hub - setup wizard for the whole Free suite: interface scale, the game's settings (CVars), chat windows.
--
-- Ideas common to UI installers (steps in a sidebar, recommended / optional steps, the list of settings)
-- and EllesmereUI's setup wizard (nothing is written before Finish). Our own additions:
--   * every setting is shown with its current and its recommended value, and can be unticked;
--   * a setting this client does not have is left out (C_CVar.GetCVarInfo answers nil);
--   * the value of every changed setting is saved first, so "Restore my settings" undoes the wizard in one click.
-- While the wizard is still to do, Free Chat does not ask its own question about chat windows (S.Pending()).
-- Opens by itself once (after 4 s, out of combat) until finished or put off; /free setup opens it again.

local ADDON = ...
local WHITE = "Interface\\Buttons\\WHITE8x8"
local FONT = "Fonts\\ARIALN.TTF"
local C = {
    bg = { 0.070, 0.074, 0.085, 0.97 }, panel = { 0.098, 0.104, 0.118, 1 }, control = { 0.145, 0.151, 0.170, 1 },
    hover = { 0.190, 0.197, 0.222, 1 }, text = { 0.930, 0.937, 0.955, 1 }, dim = { 0.700, 0.712, 0.750, 1 },
    muted = { 0.500, 0.515, 0.560, 1 }, accent = { 1.000, 0.540, 0.240, 1 }, accentHi = { 1.000, 0.640, 0.380, 1 },
    onAccent = { 0.100, 0.050, 0.020, 1 }, good = { 0.450, 0.850, 0.500, 1 },
}

FreeHubSetup = FreeHubSetup or {}
local S = FreeHubSetup

-- ------------------------------------------------------------ the settings (data, pure)
-- { cvar, recommended value, label, why }
S.GENERAL = {
    { "cameraDistanceMaxZoomFactor", "2.6", "Camera: zoom out further", "The farthest the game allows." },
    { "showTutorials", "0", "No tutorial pop-ups", nil },
    { "showNPETutorials", "0", "No new-player tips", nil },
    { "UberTooltips", "1", "Full spell tooltips", "Shows ranks, costs and effects in action button tooltips." },
    { "threatWarning", "3", "Threat warning: always", nil },
    { "countdownForCooldowns", "1", "Cooldown numbers on buttons", "The game's own numbers." },
    { "autoLootDefault", "1", "Auto loot", "Shift-click to loot by hand." },
    { "AutoPushSpellToActionBar", "0", "Do not add new spells to the bars", "Keeps your bars as you set them." },
    { "screenshotQuality", "10", "Best screenshot quality", nil },
}
S.NAMEPLATES = {
    { "nameplateShowEnemies", "1", "Show enemy nameplates", nil },
    { "nameplateMaxDistance", "41", "Nameplates up to 41 yards", "The longest distance this kind of client allows." },
    { "nameplateOverlapH", "1.1", "Less horizontal overlap", "Plates spread out more in a pack." },
    { "nameplateOverlapV", "1.7", "Less vertical overlap", nil },
    { "nameplateMinAlpha", "1", "Distant plates stay solid", nil },
    { "nameplateMinScale", "1", "Distant plates keep their size", nil },
    { "nameplateSelectedScale", "1", "Target plate same size", "Size changes make plates jump around." },
    { "nameplateOccludedAlphaMult", "1", "Plates behind walls stay visible", nil },
    { "nameplateShowOnlyNameForFriendlyPlayerUnits", "1", "Friendly players: name only", nil },
    { "nameplateUseClassColorForFriendlyPlayerUnitNames", "1", "Friendly names in class colour", nil },
}
S.CHAT = {
    { "colorChatNamesByClass", "1", "Names in class colour in chat", nil },
    { "chatClassColorOverride", "0", "Class colours in every channel", nil },
    { "chatMouseScroll", "1", "Mouse wheel scrolls the chat", nil },
    { "chatStyle", "classic", "Classic chat (no IM style)", nil },
    { "whisperMode", "inline", "Whispers in the chat, not in new windows", "Needed by Free Chat's Whispers tab." },
    { "showTimestamps", "%H:%M ", "Time before each line (14:05)", nil },
    { "wholeChatWindowClickable", "0", "Only links are clickable", "Clicking the chat background does nothing." },
}

-- current value of a setting, or nil when this client does not have it
function S.Current(cvar)
    if C_CVar and C_CVar.GetCVarInfo then
        local ok, value = pcall(C_CVar.GetCVarInfo, cvar)
        if ok then return value end
        return nil
    end
    if GetCVar then local ok, v = pcall(GetCVar, cvar); if ok then return v end end
end
-- same value? numbers compared as numbers ("2.6" = "2.60")
function S.Same(a, b)
    if a == nil or b == nil then return false end
    local na, nb = tonumber(a), tonumber(b)
    if na and nb then return math.abs(na - nb) < 1e-4 end
    return tostring(a) == tostring(b)
end
-- the rows of a list that exist on this client: { cvar, rec, label, why, cur, same }
function S.Rows(list)
    local out = {}
    for _, e in ipairs(list) do
        local cur = S.Current(e[1])
        if cur ~= nil then out[#out + 1] = { cvar = e[1], rec = e[2], label = e[3], why = e[4], cur = cur, same = S.Same(cur, e[2]) } end
    end
    return out
end

-- interface scale: pixel perfect = 768 / physical screen height
-- physH must be a finite positive number: math.huge > 0 would give a scale of 0
function S.PerfectScale(physH) return physH and physH > 0 and physH < math.huge and (768 / physH) or nil end

-- "1920x1080" / "5120 x 1440" -> 1920, 1080 (pure)
function S.ParseSize(v)
    if type(v) ~= "string" then return nil end
    local w, h = v:match("(%d+)%s*[xX]%s*(%d+)")
    w, h = tonumber(w), tonumber(h)
    if w and h and w > 0 and h > 0 then return w, h end
end

-- The screen's size in pixels, from the first source this client answers. Each call is protected:
-- GetPhysicalScreenSize gave nothing on WoW Forever, and a maximized window leaves the resolution CVars empty.
function S.ScreenSize()
    local function try(f) local ok, a, b = pcall(f); if ok and tonumber(a) and tonumber(b) and a > 0 and b > 0 then return a, b end end
    local w, h = try(function() return GetPhysicalScreenSize() end)
    if w then return w, h, "screen" end
    w, h = try(function() local v = C_VideoOptions.GetCurrentGameWindowSize(); return v.x, v.y end)
    if w then return w, h, "window" end
    for _, cv in ipairs({ "gxFullscreenResolution", "gxWindowedResolution" }) do
        w, h = S.ParseSize(S.Current(cv))
        if w then return w, h, cv end
    end
    w, h = try(function() local list = { GetScreenResolutions() }; return S.ParseSize(list[GetCurrentResolution()]) end)
    if w then return w, h, "resolution" end
    return nil
end

S.HEIGHTS = { 1080, 1200, 1440, 1600, 2160 }

-- the changes to make, from the picks: list of { cvar, value }
function S.Plan(state)
    local out = {}
    for _, list in ipairs({ state.general or {}, state.nameplates or {}, state.chat or {} }) do
        for _, r in ipairs(list) do
            if r.pick and not r.same then out[#out + 1] = { r.cvar, r.rec } end
        end
    end
    if state.scale and state.scale ~= "KEEP" then
        out[#out + 1] = { "useUiScale", "1" }
        out[#out + 1] = { "uiScale", string.format("%.4f", state.scaleValue) }
    end
    return out
end

-- writes the plan; the first old value of each setting is kept for Restore
function S.Apply(plan, db)
    db.cvarBackup = db.cvarBackup or {}
    local done, failed = 0, 0
    for _, c in ipairs(plan) do
        local old = S.Current(c[1])
        if old ~= nil and db.cvarBackup[c[1]] == nil then db.cvarBackup[c[1]] = old end
        local ok = pcall(SetCVar, c[1], c[2])
        if ok then done = done + 1 else failed = failed + 1 end
    end
    return done, failed
end
function S.Restore(db)
    local n = 0
    for cvar, value in pairs(db.cvarBackup or {}) do
        if pcall(SetCVar, cvar, value) then n = n + 1 end
    end
    db.cvarBackup = {}
    return n
end

-- ------------------------------------------------------------ small widgets (graphite + ember)
local function Text(parent, size, color)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    if not fs:SetFont(FONT, size, "") then fs:SetFont(STANDARD_TEXT_FONT, size, "") end
    fs:SetTextColor(unpack(color or C.text)); fs:SetJustifyH("LEFT")
    return fs
end
local function Fill(parent, color, layer)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND"); t:SetTexture(WHITE); t:SetVertexColor(unpack(color)); return t
end
local function Button(parent, label, w, primary, onClick)
    local b = CreateFrame("Button", nil, parent); b:SetSize(w, 28)
    b.bg = Fill(b, primary and C.accent or C.control); b.bg:SetAllPoints()
    b.t = Text(b, 13, primary and C.onAccent or C.text); b.t:SetPoint("CENTER"); b.t:SetText(label)
    b:SetScript("OnEnter", function(s) s.bg:SetVertexColor(unpack(primary and C.accentHi or C.hover)) end)
    b:SetScript("OnLeave", function(s) s.bg:SetVertexColor(unpack(primary and C.accent or C.control)) end)
    b:SetScript("OnClick", onClick)
    return b
end
local function Check(parent, size)
    local b = CreateFrame("Button", nil, parent); b:SetSize(size or 16, size or 16)
    b.bg = Fill(b, C.control); b.bg:SetAllPoints()
    b.mark = Fill(b, C.accent, "ARTWORK"); b.mark:SetPoint("TOPLEFT", 3, -3); b.mark:SetPoint("BOTTOMRIGHT", -3, 3)
    function b:Set(on, dimmed) self.mark:SetShown(on); self.mark:SetVertexColor(unpack(dimmed and C.muted or C.accent)) end
    return b
end

-- ------------------------------------------------------------ the window
local W, state, steps, cur
local STEP_W, STEP_H = 560, 400

local function DB() FreeHubDB = FreeHubDB or {}; FreeHubDB.setup = FreeHubDB.setup or {}; return FreeHubDB end

local function NewState()
    local st = { general = S.Rows(S.GENERAL), nameplates = S.Rows(S.NAMEPLATES), chat = S.Rows(S.CHAT) }
    for _, list in ipairs({ st.general, st.nameplates, st.chat }) do for _, r in ipairs(list) do r.pick = not r.same end end
    -- local _, physH = GetPhysicalScreenSize and GetPhysicalScreenSize()   -- answers nothing on this client
    local physW, physH, from = S.ScreenSize()
    st.physW, st.physH, st.sizeFrom = physW, physH, from
    st.perfect = S.PerfectScale(physH)
    st.scale = "KEEP"
    st.chatLayout = "KEEP"
    return st
end

-- a scrolling list of setting rows inside a step
local function SettingList(host, list, intro)
    local f = CreateFrame("Frame", nil, host); f:SetAllPoints()
    local hint = Text(f, 12, C.muted); hint:SetPoint("TOPLEFT", 0, 0); hint:SetWidth(STEP_W); hint:SetText(intro)
    local head = Text(f, 11, C.accent); head:SetPoint("TOPLEFT", 26, -40); head:SetText("SETTING")
    local h2 = Text(f, 11, C.accent); h2:SetPoint("TOPLEFT", 330, -40); h2:SetText("NOW  →  RECOMMENDED")
    local rows = {}
    local function Paint()
        for i, r in ipairs(rows) do r.check:Set(r.data.pick or r.data.same, r.data.same) end
    end
    local y = -60
    for i, d in ipairs(list) do
        local row = CreateFrame("Frame", nil, f); row:SetSize(STEP_W, d.why and 34 or 22); row:SetPoint("TOPLEFT", 0, y)
        row.data = d
        row.check = Check(row); row.check:SetPoint("TOPLEFT", 0, -2)
        local l = Text(row, 13, d.same and C.muted or C.text); l:SetPoint("TOPLEFT", 26, -2); l:SetText(d.label)
        local v = Text(row, 12, d.same and C.muted or C.dim); v:SetPoint("TOPLEFT", 330, -3)
        v:SetText(d.same and ("already " .. tostring(d.cur)) or (tostring(d.cur) .. "  →  |cffff8a3d" .. d.rec .. "|r"))
        if d.why then local w = Text(row, 11, C.muted); w:SetPoint("TOPLEFT", 26, -18); w:SetText(d.why) end
        row.check:SetScript("OnClick", function() if not d.same then d.pick = not d.pick; Paint() end end)
        rows[#rows + 1] = row
        y = y - (d.why and 36 or 24)
    end
    if #list == 0 then local e = Text(f, 13, C.muted); e:SetPoint("TOPLEFT", 0, -60); e:SetText("None of these settings exists on this client.") end
    Paint()
    return f
end

-- an option card (scale, chat layout)
local function Cards(host, y, items, get, set)
    local cards = {}
    local function Paint()
        for _, c in ipairs(cards) do
            local on = get() == c.key
            c.bg:SetVertexColor(unpack(on and C.control or C.panel)); c.mark:SetShown(on)
        end
    end
    local w = math.floor((STEP_W - (#items - 1) * 8) / #items)
    for i, it in ipairs(items) do
        local c = CreateFrame("Button", nil, host); c:SetSize(w, 92); c:SetPoint("TOPLEFT", (i - 1) * (w + 8), y)
        c.key = it.key
        c.bg = Fill(c, C.panel); c.bg:SetAllPoints()
        c.mark = Fill(c, C.accent, "ARTWORK"); c.mark:SetHeight(2); c.mark:SetPoint("BOTTOMLEFT"); c.mark:SetPoint("BOTTOMRIGHT")
        local t = Text(c, 14, C.accent); t:SetPoint("TOPLEFT", 10, -10); t:SetText(it.title)
        local d = Text(c, 12, C.dim); d:SetPoint("TOPLEFT", 10, -32); d:SetWidth(w - 20); d:SetText(it.text)
        c:SetScript("OnClick", function() set(it.key); Paint() end)
        cards[#cards + 1] = c
    end
    Paint()
end

local function FreeChatLoaded() return FreeChatAPI and FreeChatAPI.BuildWindows and true or false end

local function BuildSteps()
    steps = {}
    -- 1. welcome
    steps[#steps + 1] = { title = "Welcome", build = function(host)
        local f = CreateFrame("Frame", nil, host); f:SetAllPoints()
        local t = Text(f, 13, C.text); t:SetPoint("TOPLEFT"); t:SetWidth(STEP_W)
        t:SetText("This wizard sets up the game for the Free suite: the interface scale, the game's settings and the chat windows.\n\nNothing changes until you press Apply on the last step. Every setting can be unticked. The old values are kept: \"Restore my settings\" puts them back.\n\n|cff8a8f9aFor the complete layout (unit frames, bars, chat and meters placed for your screen), install Free UI: this button then opens its setup instead.|r")
        local list = Text(f, 12, C.dim); list:SetPoint("TOPLEFT", 0, -150); list:SetWidth(STEP_W)
        local names = {}
        for _, a in ipairs({ "FreeUnitFrames", "FreeBars", "FreeSwing", "FreeMinimap", "FreeGuild", "FreeLFG", "FreeAuras", "FreeChat" }) do
            local loaded = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(a)
            names[#names + 1] = loaded and ("|cff73d97f" .. a .. "|r") or ("|cff80838f" .. a .. " (not loaded)|r")
        end
        list:SetText("Free addons loaded:\n" .. table.concat(names, "    "))
        if next(DB().cvarBackup or {}) then
            local n = 0; for _ in pairs(DB().cvarBackup) do n = n + 1 end
            local r = Button(f, "Restore my settings (" .. n .. ")", 220, false, function(self)
                local done = S.Restore(DB())
                print("|cffff8a3dFree Hub|r: " .. done .. " settings put back as they were before the wizard.")
                self:Hide()
            end)
            r:SetPoint("TOPLEFT", 0, -230)
        end
        return f
    end }
    -- 2. scale
    steps[#steps + 1] = { title = "Interface scale", build = function(host)
        local f = CreateFrame("Frame", nil, host); f:SetAllPoints()
        local t = Text(f, 13, C.text); t:SetPoint("TOPLEFT"); t:SetWidth(STEP_W)
        local curScale = S.Current("uiScale") or "?"
        local function Say()
            local size = state.physH and ((state.physW and (state.physW .. " x ") or "") .. state.physH .. " pixels") or "not given by the game"
            t:SetText(string.format("Your screen: %s. Current scale: %s%s.", size, tostring(curScale),
                S.Current("useUiScale") == "1" and "" or " (the game picks it)"))
        end
        Say()
        -- the game did not give the size: the player picks the height (only the height matters for the scale)
        if not state.physH or state.sizeFrom == "manual" then
            local hint = Text(f, 11, C.muted); hint:SetPoint("TOPLEFT", 0, -196); hint:SetWidth(STEP_W)
            hint:SetText("Your screen height in pixels (1440 for 2560 x 1440, 3440 x 1440 or 5120 x 1440):")
            for i, hh in ipairs(S.HEIGHTS) do
                local b = Button(f, tostring(hh), 70, false, function()
                    state.physH, state.physW, state.sizeFrom = hh, nil, "manual"
                    state.perfect = S.PerfectScale(hh)
                    if state.scale == "PERFECT" then state.scaleValue = state.perfect end
                    S.Redraw()
                end)
                b:SetPoint("TOPLEFT", (i - 1) * 78, -216)
                if state.physH == hh then b.bg:SetVertexColor(unpack(C.accent)); b.t:SetTextColor(unpack(C.onAccent)) end
            end
        end
        local items = { { key = "KEEP", title = "Keep mine", text = "Change nothing." } }
        if state.perfect then items[#items + 1] = { key = "PERFECT", title = string.format("Sharp: %.4f", state.perfect), text = "One interface pixel = one screen pixel. Thin borders stay crisp." } end
        items[#items + 1] = { key = "1080", title = "1080p look: 0.7111", text = "Everything a bit bigger on large screens." }
        Cards(f, -40, items, function() return state.scale end, function(k)
            state.scale = k
            state.scaleValue = (k == "PERFECT" and state.perfect) or (k == "1080" and 768 / 1080) or nil
        end)
        local h = Text(f, 11, C.muted); h:SetPoint("TOPLEFT", 0, -150); h:SetWidth(STEP_W)
        h:SetText("The Free addons place their frames from the centre of the screen, so they stay on screen at any scale.")
        return f
    end }
    steps[#steps + 1] = { title = "Game settings", build = function(host)
        return SettingList(host, state.general, "Settings most players change. Ticked = will be set; grey = already as recommended.")
    end }
    steps[#steps + 1] = { title = "Nameplates", optional = true, build = function(host)
        return SettingList(host, state.nameplates, "The game's own nameplates: easier to read in a pack.")
    end }
    steps[#steps + 1] = { title = "Chat", build = function(host)
        local f = CreateFrame("Frame", nil, host); f:SetAllPoints()
        local y = 0
        if FreeChatLoaded() then
            local t = Text(f, 13, C.text); t:SetPoint("TOPLEFT"); t:SetWidth(STEP_W)
            t:SetText("Free Chat can set up five kinds of chat: Chat, Combat, Guild, Gains (loot, XP, reputation) and Whispers.")
            Cards(f, -28, {
                { key = "KEEP", title = "Keep my windows", text = "Change nothing." },
                { key = "ALL", title = "One window", text = "One tab per kind. Best on small screens." },
                { key = "SPLIT", title = "Separate windows", text = "Placed for your screen size. Best on wide screens." },
            }, function() return state.chatLayout end, function(k) state.chatLayout = k end)
            y = -130
        end
        local box = CreateFrame("Frame", nil, f)
        box:SetPoint("TOPLEFT", 0, y); box:SetSize(STEP_W, STEP_H + y)
        SettingList(box, state.chat, "Chat settings:")
        return f
    end }
    steps[#steps + 1] = { title = "Apply", build = function(host)
        local f = CreateFrame("Frame", nil, host); f:SetAllPoints()
        local t = Text(f, 13, C.text); t:SetPoint("TOPLEFT"); t:SetWidth(STEP_W)
        local sum = Text(f, 12, C.dim); sum:SetPoint("TOPLEFT", 0, -30); sum:SetWidth(STEP_W)
        f:SetScript("OnShow", function()
            local plan = S.Plan(state)
            local lines = {}
            for _, c in ipairs(plan) do lines[#lines + 1] = c[1] .. " = " .. c[2] end
            if state.chatLayout ~= "KEEP" then lines[#lines + 1] = "chat windows: " .. (state.chatLayout == "ALL" and "one window" or "separate windows") end
            t:SetText(#lines == 0 and "Nothing to change." or (#lines .. " change" .. (#lines > 1 and "s" or "") .. ". Apply sets them and reloads the interface."))
            sum:SetText(table.concat(lines, "\n"))
        end)
        return f
    end }
end

local Show
local function Go(i)
    for j, s in ipairs(steps) do
        if s.frame then s.frame:SetShown(j == i) end
        local b = W.side[j]
        b.t:SetTextColor(unpack(j == i and C.text or (j < i and C.dim or C.muted)))
        b.mark:SetShown(j == i)
        b.done:SetShown(j < i)
    end
    if not steps[i].frame then steps[i].frame = steps[i].build(W.body); steps[i].frame:Show() end
    cur = i
    W.back:SetShown(i > 1)
    W.next.t:SetText(i == #steps and (W.apply and "Apply & reload" or "Apply") or "Next")
    if W.apply and not InCombatLockdown() then W.apply:SetShown(i == #steps) end
end

-- rebuilds the current step (after the screen height was picked by hand)
function S.Redraw()
    if not cur or not steps[cur] then return end
    if steps[cur].frame then steps[cur].frame:Hide(); steps[cur].frame = nil end
    Go(cur)
end

local function Finish(fromSecure)
    if InCombatLockdown() then print("|cffff8a3dFree Hub|r: after this fight, please.") return end
    local db = DB()
    local done, failed = S.Apply(S.Plan(state), db)
    if FreeChatLoaded() then
        if state.chatLayout ~= "KEEP" then pcall(FreeChatAPI.BuildWindows, state.chatLayout)
        elseif FreeChatAPI.SetLayout then pcall(FreeChatAPI.SetLayout, "KEEP") end
    end
    db.setup.done = true
    db.setup.pending = nil
    print(string.format("|cffff8a3dFree Hub|r: %d settings set%s.", done, failed > 0 and (", " .. failed .. " refused by the game") or ""))
    if not fromSecure then
        W:Hide()
        print("|cffff8a3dFree Hub|r: type /reload to finish.")
    end
    -- ReloadUI()   -- protected on this client: the secure "Apply & reload" button runs /reload after this
end

local function Build()
    W = CreateFrame("Frame", "FreeHubSetupWizard", UIParent); do local L = LibStub and LibStub("LibFreeUI-1.0", true); if L and L.CombatGuard then L:CombatGuard(W) end end
    W:SetSize(820, 520); W:SetPoint("CENTER")
    W:SetFrameStrata("DIALOG"); W:SetToplevel(true); W:EnableMouse(true); W:SetMovable(true); W:SetClampedToScreen(true)
    W:RegisterForDrag("LeftButton"); W:SetScript("OnDragStart", W.StartMoving); W:SetScript("OnDragStop", W.StopMovingOrSizing)
    tinsert(UISpecialFrames, "FreeHubSetupWizard")
    Fill(W, C.bg):SetAllPoints()
    local top = Fill(W, C.accent, "BORDER"); top:SetHeight(2); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT")
    local icon = W:CreateTexture(nil, "ARTWORK"); icon:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\icon"); icon:SetSize(32, 32); icon:SetPoint("TOPLEFT", 18, -12)
    local title = Text(W, 17); title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 10, -1); title:SetText("Free suite setup")
    local sub = Text(W, 11, C.muted); sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3); sub:SetText("Scale · game settings · chat")
    -- sidebar
    local side = CreateFrame("Frame", nil, W); side:SetPoint("TOPLEFT", 0, -58); side:SetPoint("BOTTOMLEFT", 0, 56); side:SetWidth(200)
    Fill(side, C.panel):SetAllPoints()
    W.side = {}
    for i, s in ipairs(steps) do
        local b = CreateFrame("Button", nil, side); b:SetSize(200, 34); b:SetPoint("TOPLEFT", 0, -10 - (i - 1) * 36)
        b.mark = Fill(b, C.accent, "ARTWORK"); b.mark:SetWidth(3); b.mark:SetPoint("TOPLEFT"); b.mark:SetPoint("BOTTOMLEFT")
        b.t = Text(b, 14); b.t:SetPoint("LEFT", 18, 0); b.t:SetText(i .. ".  " .. s.title)
        b.done = Text(b, 11, C.good); b.done:SetPoint("RIGHT", -14, 0); b.done:SetText("done")
        if s.optional then local o = Text(b, 10, C.muted); o:SetPoint("LEFT", b.t, "RIGHT", 6, 0); o:SetText("optional") end
        b:SetScript("OnClick", function() Go(i) end)
        W.side[i] = b
    end
    W.body = CreateFrame("Frame", nil, W); W.body:SetPoint("TOPLEFT", 222, -74); W.body:SetSize(STEP_W, STEP_H)
    -- footer
    local foot = CreateFrame("Frame", nil, W); foot:SetPoint("BOTTOMLEFT"); foot:SetPoint("BOTTOMRIGHT"); foot:SetHeight(56)
    Fill(foot, C.panel):SetAllPoints()
    local later = Button(foot, "Later", 90, false, function()
        DB().setup.later = true; W:Hide()
        print("|cffff8a3dFree Hub|r: the setup is in Free Hub (Setup button) or /free setup.")
    end)
    later:SetPoint("LEFT", 18, 0)
    W.next = Button(foot, "Next", 150, true, function() if cur < #steps then Go(cur + 1) else Finish() end end)
    W.next:SetPoint("RIGHT", -18, 0)
    W.back = Button(foot, "Back", 90, false, function() if cur > 1 then Go(cur - 1) end end)
    W.back:SetPoint("RIGHT", W.next, "LEFT", -8, 0)
    -- last step: a secure button over "Next" applies (PreClick) then runs /reload
    W.apply = FreeHub and FreeHub.ReloadOverlay and FreeHub:ReloadOverlay(W.next, function() Finish(true) end)
end

-- true while the wizard has not been finished or put off (other Free addons wait for it)
function S.Pending()
    local db = FreeHubDB
    return not (db and db.setup and (db.setup.done or db.setup.later))
end

function S.Show()
    if InCombatLockdown() then print("|cffff8a3dFree Hub|r: the setup opens after this fight."); S.afterCombat = true; return end
    -- 1.7.2: with Free UI, its window is the one setup (modules, the layout for this screen, the same game settings):
    -- both buttons used to set different things
    if FreeUIAPI and FreeUIAPI.Open then
        if W then W:Hide() end
        FreeUIAPI.Open()
        return
    end
    -- a fresh state each time: the current values may have changed
    if W then W:Hide(); W:SetParent(nil); W = nil end
    state = NewState()
    BuildSteps()
    Build()
    W:Show()
    Go(1)
end
Show = S.Show

-- what Defaults.lua ships: the saved database replaces it on an account that already has one (this file loads after it)
local SHIPPED = {}
for k, v in pairs(FreeHubDB or {}) do SHIPPED[k] = v end
-- written by the addon on its own (every login, or after a request), not chosen by the player
local NOT_SETTINGS = { charName = true, applyAsked = true, applyFailed = true }

-- an account saved before the wizard existed holds settings the shipped defaults do not: it keeps them, without the wizard
local function OlderSettings(db)
    for k, v in pairs(db) do
        if not NOT_SETTINGS[k] and k ~= "w" and k ~= "h" then   -- the window size is saved on any open, so it tells nothing
            if k == "minimap" then
                if type(v) ~= "table" or v.hide ~= false or v.minimapPos ~= nil or v.lock then return true end
            elseif SHIPPED[k] ~= v then
                return true
            end
        end
    end
    return false
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" then
        if S.afterCombat then S.afterCombat = nil; S.Show() end
        return
    end
    -- before DB() creates the setup entry: an older account is marked as set up, so the wizard stays closed for it
    if FreeHubDB and not FreeHubDB.setup and OlderSettings(FreeHubDB) then FreeHubDB.setup = { done = true } end
    local db = DB()
    -- with Free UI, its own window (modules, layout, game settings) comes instead of this wizard
    local freeUI = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("FreeUI")
    if not freeUI and not db.setup.done and not db.setup.later then
        C_Timer.After(4, function() if not (db.setup.done or db.setup.later) then S.Show() end end)
    end
end)
