"""Checks of the window of Free Hub (size, scale, place, scrolling, drop-down lists) with the real options of the suite.
Usage (from the repository folder):  python tests/run_window.py [addons folder]        Needs: pip install lupa"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hubload  # noqa: E402

REPOS = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(hubload.ROOT)
ok = bad = 0


def check(name, cond, more=""):
    global ok, bad
    if cond:
        ok += 1
    else:
        bad += 1
        print("FAIL", name, more)


def start(screen, scale, saved=None, only=("FreeChat", "FreeLFG", "FreeUnitFrames")):
    rt, g, _ = hubload.load(None, REPOS, before="SetScreen(%d, %d, %f)" % (*screen, scale), saved=saved, only=only)
    rt.execute("""
    function Where() Settle(); local r, e = FAKEUI.Rect(FreeHub:GetFrame()), FAKEUI.Eff(FreeHub:GetFrame())
        return r.l, r.b, r.r, r.t, SCREEN_W, SCREEN_H, (r.r - r.l) / e, (r.t - r.b) / e, FreeHub:GetFrame():GetScale() end
    function OpenPage(id) FreeHub:Open(id); Settle() end
    function Lists()
        local bad, n, hub = {}, 0, FreeHub:GetFrame()
        for _, it in ipairs(PageLists()) do
            it.button:Click(); Settle()
            if it.list.shown then
                n = n + 1
                local r, b = FAKEUI.Rect(it.list), FAKEUI.Rect(it.button)
                local c = { l = 0, b = 0, r = SCREEN_W, t = SCREEN_H }
                local up = it.list.parent
                while up do if up.clips or up.kind == "ScrollFrame" then local q = FAKEUI.Rect(up); c.b, c.t = math.max(c.b, q.b), math.min(c.t, q.t) end up = up.parent end
                if r.b < c.b - .6 or r.t > c.t + .6 then bad[#bad + 1] = ("cut %d..%d in %d..%d"):format(r.b, r.t, c.b, c.t) end
                if math.abs(r.l - b.l) > 1 then bad[#bad + 1] = "not at its button" end
                if math.abs((r.r - r.l) - (b.r - b.l)) > 60 then bad[#bad + 1] = "width " .. (r.r - r.l) .. " / " .. (b.r - b.l) end
                if it.list.strata ~= "FULLSCREEN_DIALOG" then bad[#bad + 1] = "strata " .. it.list.strata end
                it.button:Click(); if it.list.shown then it.list:Hide() end
            end
        end
        return n, table.concat(bad, "; ")
    end""")
    return rt, g


def inside(g, name):
    l, b, r, t, W, H, w, h, s = g.Where()
    check(name + ": inside the screen", l > -.6 and b > -.6 and r < W + .6 and t < H + .6, (l, b, r, t, W, H))
    return w, h, s


SCREENS = [((1366, 768), 1.0), ((1366, 768), 0.64), ((1280, 720), 1.0), ((1920, 1080), 768 / 1080), ((1920, 1080), 1.0), ((5120, 1440), 768 / 1440), ((5120, 1440), 0.64)]
for screen, ui in SCREENS:
    name = "%dx%d ui %.2f" % (*screen, ui)
    rt, g = start(screen, ui)
    g.OpenPage("FreeChat")
    w, h, s = inside(g, name)
    l, b, r, t, W, H = g.Where()[:6]
    check(name + ": first opening leaves room", t - b <= H * .9 or s == .6, (t - b, H, s))
    check(name + ": default size", abs(w - 850) < 1 and abs(h - 720) < 1, (w, h))
    for scale in (0.6, 0.8, 1, 1.3):
        g.FreeHub.SetWindowScale(g.FreeHub, scale)
        inside(g, "%s scale %.1f" % (name, scale))
        for page in ("FreeChat", "FreeLFG", "FreeUnitFrames"):
            g.OpenPage(page)
            inside(g, "%s scale %.1f %s" % (name, scale, page))
            n, wrong = g.Lists()
            check("%s scale %.1f %s: lists" % (name, scale, page), not wrong, wrong)
            if page != "FreeChat":
                check("%s scale %.1f %s: some list was opened" % (name, scale, page), n > 0)
    check(name + ": no error", not len(g.ERRORS), list(g.ERRORS.values())[:3])

# a low window
for scale in (0.8, 1):
    rt, g = start((1920, 1080), 768 / 1080, "{ w = 760, h = 420, scale = %s }" % scale)
    for page in ("FreeChat", "FreeLFG", "FreeUnitFrames"):
        g.OpenPage(page)
        w, h, s = inside(g, "low " + page)
        check("low window keeps its size", abs(w - 760) < 1 and abs(h - 420) < 1 and s == scale, (w, h, s))
        n, wrong = g.Lists()
        check("low window %s scale %.1f: lists" % (page, scale), not wrong, wrong)

# a long list in a low window: neither side of its button has the room
rt, g = start((1920, 1080), 768 / 1080, "{ w = 760, h = 400, scale = 0.8 }", only=("FreeBars", "FreeUnitFrames"))
rt.execute("""
function ClickText(text) for i = 1, #FRAMES do local f = FRAMES[i]; if f.kind == "Button" and FAKEUI.Visible(f) then for _, r in ipairs(f.regions) do
    if r.kind == "FontString" and r.text == text then f:Click(); Settle(); return true end end end end end
""")
for page, tab in (("FreeBars", "Font"), ("FreeUnitFrames", "General")):
    g.OpenPage(page)
    check(page + ": page found", g.ClickText(tab))
    n, wrong = g.Lists()
    check(page + ": long lists in a low window", n > 0 and not wrong, (n, wrong))
# the whole page can be reached with the mouse wheel: its bottom ends on the bottom of the window
g.OpenPage("FreeUnitFrames")
rt.execute("""
local hub = FreeHub:GetFrame()
for i = 1, #FRAMES do local f = FRAMES[i]; if f.wheel and f.kind == "Frame" and f.parent and f.parent.clips and f.parent.parent == hub then CONTENT = f end end
for _ = 1, 40 do CONTENT.scripts.OnMouseWheel(CONTENT, -1) end
Settle()
""")
c, v = g.FAKEUI.Rect(g.CONTENT), g.FAKEUI.Rect(g.CONTENT.parent)
check("bottom of the page reached", c.b >= v.b - .6 and c.b < v.b + 14, (c.b, v.b))
# the corner: what is dragged is kept
rt.execute("""
local hub = FreeHub:GetFrame()
for i = 1, #FRAMES do local f = FRAMES[i]; if f.kind == "Button" and f.scripts.OnMouseDown and f.scripts.OnMouseUp and f._pts[1] and f._pts[1].point == "BOTTOMRIGHT" and FAKEUI.Visible(f) then GRIP = f end end
GRIP.scripts.OnMouseDown(GRIP, "LeftButton"); SIZED = hub.sizing
hub:SetSize(900, 530); Settle()
GRIP.scripts.OnMouseUp(GRIP, "LeftButton"); Settle()
""")
check("corner drag", g.SIZED and abs(g.FreeHubDB.w - 900) < 1 and abs(g.FreeHubDB.h - 530) < 1 and g.FreeHubDB.scale == 0.8, (g.FreeHubDB.w, g.FreeHubDB.h))
check("no error", not len(g.ERRORS), list(g.ERRORS.values())[:3])

# settings of 1.12: size and place kept, scale 1
rt, g = start((1920, 1080), 768 / 1080, "{ w = 1000, h = 800, left = 100, top = 900 }")
g.OpenPage("FreeChat")
l, b, r, t, W, H, w, h, s = g.Where()
k = 768 / 1080
check("1.12 settings", abs(w - 1000) < 1 and abs(h - 800) < 1 and s == 1 and abs(l - 100 * k) < 1 and abs(t - 900 * k) < 1, (w, h, s, l / k, t / k))
# the screen gets smaller, then back: nothing saved changes
rt.execute("SetScreen(1280, 720, 1); Settle()")
w, h, s = inside(g, "smaller screen")
check("saved size untouched", g.FreeHubDB.w == 1000 and g.FreeHubDB.h == 800, (g.FreeHubDB.w, g.FreeHubDB.h))
rt.execute("SetScreen(1920, 1080, 768 / 1080); Settle(); FreeHub:GetFrame():Hide(); FreeHub:GetFrame():Show()")
l, b, r, t, W, H, w, h, s = g.Where()
check("back on the large screen", abs(w - 1000) < 1 and abs(h - 800) < 1 and abs(l - 100 * k) < 1, (w, h, l / k))
# the scale button stays under the mouse when there is room
rt.execute("""
function Pick() for i = 1, #FRAMES do local f = FRAMES[i]; for _, r in ipairs(f.regions) do if r.kind == "FontString" and tostring(r.text):match("^Scale %d") and f.kind == "Button" then local q = FAKEUI.Rect(f) return (q.l + q.r) / 2, (q.t + q.b) / 2 end end end end
""")
g.FreeHubDB.w, g.FreeHubDB.h, g.FreeHubDB.left, g.FreeHubDB.top = 850, 600, 500, 900
rt.execute("FreeHub:GetFrame():Hide(); FreeHub:GetFrame():Show(); Settle()")
x, y = g.Pick()
for scale in (0.9, 0.8, 1.1):
    g.FreeHub.SetWindowScale(g.FreeHub, scale)
    g.Settle()
    x2, y2 = g.Pick()
    check("scale %.1f: button under the mouse" % scale, abs(x - x2) < 1.5 and abs(y - y2) < 1.5, (x, y, x2, y2))
saved = g.FreeHubDB
g.FreeHub.ResetWindow(g.FreeHub)
w, h, s = inside(g, "reset")
check("reset", abs(w - 850) < 1 and abs(h - 720) < 1 and s == 1, (w, h, s))
# folded side bar, very small window
g.FreeHub.SetWindowScale(g.FreeHub, 1)
rt.execute("FreeHubDB.sideFolded = true; FreeHubDB.w = 300; FreeHubDB.h = 100; FreeHub:GetFrame():Hide(); FreeHub:GetFrame():Show()")
w, h, s = inside(g, "folded")
check("smallest size", h >= 399 and w >= 400, (w, h))
check("no error", not len(g.ERRORS), list(g.ERRORS.values())[:3])
print("%d ok, %d failed" % (ok, bad))
sys.exit(bad > 0)
