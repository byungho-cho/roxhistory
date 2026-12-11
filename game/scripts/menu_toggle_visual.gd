class_name MenuToggleVisual
extends Control
var expanded:=false
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
func _draw()->void:
	draw_texture_rect(VillageHudArt.COLLAPSE if expanded else VillageHudArt.EXPAND,Rect2(Vector2.ZERO,get_parent().size),false)
