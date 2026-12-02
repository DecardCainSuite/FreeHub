-- fake CVars for test_setup.lua: every GENERAL setting at its recommended value except the camera (1.9),
-- and the last one missing from this "client"
CV = {}
local S = FreeHubSetup
for i, r in ipairs(S.GENERAL) do if i < #S.GENERAL then CV[r[1]] = r[2] end end
CV.cameraDistanceMaxZoomFactor = "1.9"
CV.uiScale = "1"; CV.useUiScale = "0"
C_CVar = {
    GetCVar = function(k) return CV[k] end,
    GetCVarInfo = function(k) if CV[k] ~= nil then return CV[k] end end,
    SetCVar = function(k, v) if CV[k] == nil and k ~= "uiScale" and k ~= "useUiScale" then return false end; CV[k] = tostring(v); return true end,
}
GetCVar = C_CVar.GetCVar; SetCVar = C_CVar.SetCVar
