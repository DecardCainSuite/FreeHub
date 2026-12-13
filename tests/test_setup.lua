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
eq("perfect inf", tostring(S.PerfectScale(math.huge)), "nil")
eq("pending", S.Pending(), true)
FreeHubDB.setup = { done = true }
eq("not pending", S.Pending(), false)
-- screen size: parsing and fallbacks (GetPhysicalScreenSize answers nothing on WoW Forever)
local pw, ph = S.ParseSize("5120x1440"); eq("parse w", pw, 5120); eq("parse h", ph, 1440)
eq("parse spaced", select(2, S.ParseSize("1920 x 1080")), 1080)
eq("parse junk", S.ParseSize("auto"), nil)
GetPhysicalScreenSize = function() return nil end
C_VideoOptions = nil
CV.gxWindowedResolution = "3440x1440"
local sw, sh, from = S.ScreenSize()
eq("fallback cvar h", sh, 1440); eq("fallback from", from, "gxWindowedResolution")
CV.gxWindowedResolution = nil
GetPhysicalScreenSize = function() error("no") end
eq("nothing -> nil", S.ScreenSize(), nil)
GetPhysicalScreenSize = function() return 2560, 1440 end
eq("physical first", select(2, S.ScreenSize()), 1440)
io.write(pass .. " passed, " .. fail .. " failed\n")

-- 1.7.2: with Free UI loaded, the wizard opens Free UI's window instead
do
    local opened = false
    FreeUIAPI = { Open = function() opened = true end }
    FreeHubSetup.Show()
    io.write(opened and "1.7.2: 1 passed, 0 failed\n" or "1.7.2: 0 passed, 1 failed (Free UI not opened)\n")
    FreeUIAPI = nil
end
