extends RefCounted
## Reuse approved PNGs without importing combat HUD controllers or VFX.
const DIR="res://assets/ui/hunt-integrated-00117/"
const PORTRAITS={"hangyeol":preload(DIR+"han_normal_v3_chest.png"),"uram":preload(DIR+"uram_normal_v3_chest.png"),"saebom":preload(DIR+"saebom_normal_v3_chest.png"),"gahui":preload(DIR+"gahui_normal_v3_chest.png"),"bau":preload(DIR+"bau_normal_v3_chest.png")}
const ORDINARY={"hangyeol":preload(DIR+"han-general.png"),"uram":preload(DIR+"uram-general.png"),"saebom":preload(DIR+"saebom-general.png"),"gahui":preload(DIR+"gahui-general.png"),"bau":preload(DIR+"bau-general.png")}
const LINKED={"hangyeol":preload(DIR+"han-ultimate.png"),"uram":preload(DIR+"uram-ultimate.png"),"saebom":preload(DIR+"saebom-ultimate.png"),"gahui":preload(DIR+"gahui-ultimate.png"),"bau":preload(DIR+"bau-ultimate.png")}
