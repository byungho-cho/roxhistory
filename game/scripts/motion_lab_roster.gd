extends RefCounted

const HuntArt := preload("res://scripts/hunt_match_art.gd")
const BORDER := preload("res://assets/ui/duel-hud/selector-round-gold.svg")
const SELECTED := preload("res://assets/ui/duel-hud/selection-gold.svg")
const CROP := preload("res://shaders/duel_selector_crop.gdshader")
const PORTRAITS := {
	"gahui": [ "가희", preload("res://assets/ui/hero-level-up/gahui-portrait-original.png") ],
	"uram": [ "우람", preload("res://assets/ui/d0071-hud/uram.png") ],
	"bau": [ "바우", preload("res://assets/ui/hero-level-up/bau-portrait-original.png") ],
}


static func add_to(parent: Control, app: Node, selected: String) -> void:
	var x := 324.0
	for character: String in PORTRAITS:
		var entry: Array = PORTRAITS[character]
		var item := DemoButton.new()
		item.name = "MotionLab_" + character
		item.set_meta("semantic_text", entry[0])
		item.position = Vector2(x, 9)
		item.size = Vector2(50, 59)
		item.z_index = 620
		for state in ["normal", "pressed", "hover"]:
			item.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		HuntArt.picture(item, BORDER, Rect2(4, 1, 42, 43))
		var portrait := HuntArt.picture(item, entry[1], Rect2(7, 4, 36, 36))
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var material := ShaderMaterial.new()
		material.shader = CROP
		portrait.material = material
		if character == selected:
			HuntArt.picture(item, SELECTED, Rect2(3, 0, 44, 44))
		var caption := Label.new()
		caption.text = entry[0]
		caption.position = Vector2(0, 42)
		caption.size = Vector2(50, 17)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.add_theme_font_size_override("font_size", 13)
		caption.add_theme_color_override("font_color", Color("ffe096") if character == selected else Color("fff0cd"))
		caption.add_theme_color_override("font_outline_color", Color("24180d"))
		caption.add_theme_constant_override("outline_size", 4)
		item.add_child(caption)
		item.pressed.connect(app.select_motion_lab.bind(character))
		parent.add_child(item)
		x += 55.0
