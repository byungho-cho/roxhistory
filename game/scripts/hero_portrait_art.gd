extends RefCounted
## Approved hero identity art. Normal busts and face crops share the same five heroes.
## Keep roster crops separate from combat KO states and character animation media.
const KEYS := ["hangyeol", "uram", "saebom", "gahui", "bau"]
const DIR := "res://assets/ui/hunt-integrated-00117/"
const NORMAL := {
	"hangyeol": preload(DIR + "han_normal_v3_chest.png"),
	"uram": preload(DIR + "uram_normal_v3_chest.png"),
	"saebom": preload(DIR + "saebom_normal_v3_chest.png"),
	"gahui": preload(DIR + "gahui_normal_v3_chest.png"),
	"bau": preload(DIR + "bau_normal_v3_chest.png"),
}
const ROSTER_PATHS := [
	"res://assets/ui/hunt-roster-00110/han_roster.png",
	"res://assets/ui/hunt-roster-00110/uram_roster.png",
	"res://assets/ui/hunt-roster-00110/saebom_roster.png",
	"res://assets/ui/hunt-roster-00110/gahui_roster.png",
	"res://assets/ui/hunt-roster-00110/bau_roster.png",
]

static func normal_for(index: int) -> Texture2D:
	return NORMAL[KEYS[clampi(index, 0, KEYS.size() - 1)]]

static func roster_for(index: int) -> Texture2D:
	return load(ROSTER_PATHS[clampi(index, 0, ROSTER_PATHS.size() - 1)])
