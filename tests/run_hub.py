import sys
from lupa import lua51
L = lua51.LuaRuntime(unpack_returned_tuples=True)
def run(path, *a):
    f = L.eval("function(src, n) local f, e = loadstring(src, '@'..n); if not f then error(e) end; return f end")(open(path).read(), path)
    return f(*a)
d = sys.argv[1]; ns = L.table()
run(d + "/tests/wowmock.lua")
for f in ["Catalog.lua", "Hub.lua"]: run(d + "/" + f, "FreeHub", ns)
L.globals().NS = ns
run(d + "/tests/test_hub_toc.lua")
