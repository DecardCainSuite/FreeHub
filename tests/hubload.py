"""Loads Free Hub and the real options of the other Free addons in the fake client of tests/hub_ui.lua."""
import os
from lupa.lua51 import LuaRuntime

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SUITE = ["FreeSwing", "FreeBars", "FreeNameplates", "FreeQoL", "FreeTooltip", "FreeChat", "FreeLFG", "FreeGuild", "FreeMinimap", "FreeThreat", "FreeDataBars", "FreeBags", "FreeUnitFrames", "FreeBugs", "FreeAuction", "FreeAuras", "FreeBiS", "FreeRank", "FreeUI"]


def load(measure=None, repos=os.path.dirname(ROOT), only=None, before=None, saved=None, verbose=False):
    """saved: Lua table of FreeHubDB, as the game would load it after the files; None = a first installation"""
    rt = LuaRuntime(unpack_returned_tuples=True)
    g = rt.globals()
    rt.execute(open(os.path.join(HERE, "hub_ui.lua"), encoding="utf-8").read())
    if measure:
        g.FAKEUI.Measure = measure
    if before:
        rt.execute(before)
    run = rt.eval("function(src, name, id, ns) local f, e = loadstring(src, '@' .. name); if not f then return e end; local ok, e = pcall(f, id, ns); if not ok then return e end end")
    problems = {}

    def addon(id, folder):
        ns = rt.table()
        if id == "FreeUnitFrames":
            ns.oUF = g.OUF
        g.LOADED[id] = True
        for line in open(os.path.join(folder, id + ".toc"), encoding="utf-8-sig").read().splitlines():
            line = line.strip().replace("\\", "/")
            if not line.endswith(".lua") or "oUF" in line or "LibDispel" in line:
                continue
            e = run(open(os.path.join(folder, line), encoding="utf-8-sig").read(), id + "/" + line, id, ns)
            if e:
                problems.setdefault(id, []).append(str(e))
        if id == "FreeHub":
            rt.execute("FreeHubDB = %s; FreeHubDB = FreeHubDB or {}; FreeHubDB.setup = { done = true }" % (saved or "FreeHubDB"))
        g.Fire("ADDON_LOADED", id)
        return ns
    hub = addon("FreeHub", ROOT)
    for id in SUITE:
        if only is None or id in only:
            addon(id, os.path.join(repos, id))
    g.Fire("PLAYER_LOGIN")
    if verbose:
        for k, v in problems.items():
            print(k, v)
        for e in list(g.ERRORS.values())[:40]:
            print("  event", e)
    return rt, g, hub
