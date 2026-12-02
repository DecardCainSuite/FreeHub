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
