-- ns.EntryFromToc: an installed Free addon missing from Catalog.lua gets an entry from its .toc
local pass, fail = 0, 0
local function eq(n, g, w) if g == w then pass = pass + 1 else fail = fail + 1; io.write("FAIL " .. n .. ": " .. tostring(g) .. " / " .. tostring(w) .. "\n") end end
local ns = NS
local TOC = {
    FreeNew = { Author = "DecardCain", Title = "|cffff8a3dFree|r New", Notes = "Does new things. /fnew", ["X-Free-Category"] = "Combat, Miscellaneous" },
    FreeDiag = { Author = "DecardCain", Title = "Free Diag", ["X-Free-Hidden"] = "1" },
    FreeOther = { Author = "Someone", Title = "Free Other" },
}
local function meta(id, k) return TOC[id] and TOC[id][k] end
local e = ns.EntryFromToc("FreeNew", meta)
eq("title without colours", e and e.title, "Free New")
eq("summary from notes", e and e.summary, "Does new things. /fnew")
eq("tags", e and #e.tags, 2); eq("tag 2", e and e.tags[2], "Miscellaneous")
eq("icon", e and e.icon, "Interface\\AddOns\\FreeNew\\Media\\icon")
eq("hidden tool left out", ns.EntryFromToc("FreeDiag", meta), nil)
eq("other author left out", ns.EntryFromToc("FreeOther", meta), nil)
eq("not Free", ns.EntryFromToc("Questie", meta), nil)
eq("hub itself", ns.EntryFromToc("FreeHub", meta), nil)
local ids = {}
for _, c in ipairs(ns.CATALOG) do ids[c.id] = true end
for _, id in ipairs({ "FreeChat", "FreeDataBars", "FreeBags", "FreeTooltip", "FreeNameplates", "FreeThreat", "FreeQoL", "FreeAuras" }) do eq("catalogue has " .. id, ids[id], true) end
io.write(pass .. " passed, " .. fail .. " failed\n")
-- 1.7 sidebar tree
pass, fail = 0, 0
eq("short 1", ns.ShortTitle("Free Unit Frames"), "Unit Frames")
eq("short 2", ns.ShortTitle("FreeSwing"), "Swing")
eq("short 3", ns.ShortTitle("Free Hub"), "Hub")
local cat = { { id = "FreeHub" }, { id = "FreeBars" }, { id = "FreeUnitFrames" }, { id = "FreeNew" }, { id = "FreeGuild" } }
local g = ns.GroupEntries(cat, ns.GROUPS, "FreeHub")
eq("groups", #g, 3)
eq("ui order", g[1].list[1].id .. "," .. g[1].list[2].id, "FreeUnitFrames,FreeBars")
eq("unknown -> tools", g[3].key .. ":" .. g[3].list[1].id, "tools:FreeNew")
eq("hub skipped", g[2].list[1].id, "FreeGuild")
io.write(string.format("1.7 tree: %d passed, %d failed\n", pass, fail))
