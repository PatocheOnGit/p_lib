PLib.fxOrder = PLib.fxOrder or {}
PLib.fxOrder[#PLib.fxOrder + 1] = "fx_child"
PLib.Get("fx_child").sawBase = PLib.Get("fx_base").value
