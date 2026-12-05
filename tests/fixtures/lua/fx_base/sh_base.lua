local A = PLib.Get("fx_base")
A.value = 1
PLib.fxOrder = PLib.fxOrder or {}
PLib.fxOrder[#PLib.fxOrder + 1] = "fx_base"
