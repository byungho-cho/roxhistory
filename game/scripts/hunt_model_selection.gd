extends RefCounted
## Current approved assets only. Retired comparison-mode preferences are ignored.
const legacy := false
const CURRENT_MODELS := {
 "han":"res://design_han_v3/Han-V3-LOD-10000.glb",
 "uram":"res://assets/runtime/combat470/uram-combat.res",
 "saebom":"res://scripts/saebom_v3/Saebom-V3-Volume-Color-12000.glb",
 "gahui":"res://assets/characters/gahui_v3/Gahui-V3-Full-Motion-12000.glb",
 "bau":"res://assets/runtime/combat470/bau-action.res",
 "forest":"res://assets/animals/res050/forest-deer-latest.glb",
 "stag":"res://assets/animals/res050/mountain-stag-latest.glb",
 "juvenile":"res://assets/animals/res050/juvenile-boar-latest.glb",
 "adult":"res://assets/animals/res050/adult-boar-latest.glb",
}
static func model_path(id:String)->String:return CURRENT_MODELS.get(id,"")
static func configure(_settings:ConfigFile)->void:pass
