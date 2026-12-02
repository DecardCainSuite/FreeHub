local pass, fail = 0, 0
local function eq(n, g, w) if g == w then pass = pass + 1 else fail = fail + 1; io.write("FAIL " .. n .. ": " .. tostring(g) .. " / " .. tostring(w) .. "\n") end end
local S = FreeHubSetup
eq("same num", S.Same("2.60", "2.6"), true)
eq("same str", S.Same("classic", "classic"), true)
eq("diff", S.Same("1", "0"), false)
eq("nil", S.Same(nil, "0"), false)
local rows = S.Rows(S.GENERAL)
eq("missing cvar left out", #rows, #S.GENERAL - 1)
local r1 = rows[1]
eq("row cur", r1.cur, "1.9"); eq("row same", r1.same, false)
local st = { general = rows, nameplates = {}, chat = {}, scale = "PERFECT", scaleValue = 768 / 1440 }
for _, r in ipairs(rows) do r.pick = not r.same end
local plan = S.Plan(st)
local names = {}
for _, c in ipairs(plan) do names[c[1]] = c[2] end
eq("plan camera", names.cameraDistanceMaxZoomFactor, "2.6")
eq("plan skips same", names.showTutorials, nil)
eq("plan scale", names.uiScale, "0.5333")
FreeHubDB = {}
S.Apply(plan, FreeHubDB)
eq("applied", CV.cameraDistanceMaxZoomFactor, "2.6")
eq("backup", FreeHubDB.cvarBackup.cameraDistanceMaxZoomFactor, "1.9")
S.Apply({ { "cameraDistanceMaxZoomFactor", "3" } }, FreeHubDB)
eq("first backup kept", FreeHubDB.cvarBackup.cameraDistanceMaxZoomFactor, "1.9")
S.Restore(FreeHubDB)
eq("restored", CV.cameraDistanceMaxZoomFactor, "1.9")
eq("perfect", string.format("%.4f", S.PerfectScale(1440)), "0.5333")
eq("pending", S.Pending(), true)
FreeHubDB.setup = { done = true }
eq("not pending", S.Pending(), false)
io.write(pass .. " passed, " .. fail .. " failed\n")
