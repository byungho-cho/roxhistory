extends RefCounted
## A local presentation preference, independent of recruitment/progression.
const SECTION := "development"
const KEY := "legacy_approved_models_452"
# Preserve these existing assets; later retouches are added as new overrides,
# never written over the legacy resources.
const LEGACY_MODELS := {
 "han":"res://battlefield_reset/han_motion/Han-Battle-Ultra-Rigged-12k.glb",
 "uram":"res://scripts/uram_fist_assets/uram-guard-closed.glb",
 "saebom":"res://scripts/saebom_approved/sandals.glb",
 "gahui":"res://gahui_trial/combat_retouch/gahui-combat.glb",
 "bau":"res://assets/characters/bau-res069/Bau-Step-Brace-Parry.glb",
 "forest":"res://assets/animals/res050/forest-deer-latest.glb",
 "stag":"res://assets/animals/res050/mountain-stag-latest.glb",
 "juvenile":"res://assets/animals/res050/juvenile-boar-latest.glb",
 "adult":"res://assets/animals/res050/adult-boar-latest.glb",
}
const NEW_MODELS := {"bau":"res://design_bau_v3/models/Bau-Step-Brace-Parry.glb","han":"res://design_han_v3/Han-V3-LOD-10000.glb","saebom":"res://scripts/saebom_v3/Saebom-V3-Volume-Color-12000.glb"}
static var legacy := false

static func model_path(id: String) -> String:
	return LEGACY_MODELS.get(id,"") if legacy else NEW_MODELS.get(id,LEGACY_MODELS.get(id,""))

static func configure(settings: ConfigFile) -> void:
	legacy = bool(settings.get_value(SECTION,KEY,false))

static func set_legacy(app: Node, enabled: bool) -> bool:
	var previous := legacy
	app.settings.set_value(SECTION,KEY,enabled)
	if app.settings.save(app.prefs_path) != OK:
		app.settings.set_value(SECTION,KEY,previous)
		return false
	legacy = enabled
	return true
