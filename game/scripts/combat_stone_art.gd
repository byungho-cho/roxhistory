extends Control
## Visual-only skin. The existing DemoButton owns all input and combat callbacks.
const DIR := "res://assets/ui/combat-stone-00119/"
const ICONS := {
	"back": preload(DIR + "back.png"), "auto": preload(DIR + "auto.png"),
	"speed": preload(DIR + "speed_2x.png"), "settings": preload(DIR + "settings.png"),
	"lock": preload(DIR + "lock.png"),
}
const ROUND := preload(DIR + "round_black_base.png")
const FONT := preload("res://assets/fonts/NotoSansKR.ttf")
# A PCK-owned policy works even when the installed APK predates this setting.
const REVIEW_BUILD := true
var kind := "back"
var base: TextureRect
var icon: TextureRect
var label: Label
var legacy: Array[CanvasItem] = []

static func review_allowed(configured: bool, debug_build: bool) -> bool:
	return configured and debug_build

static func review_enabled() -> bool:
	return review_allowed(REVIEW_BUILD and bool(ProjectSettings.get_setting("roxhistory/testing/stone_hud_review_override", true)), OS.is_debug_build())

static func attach(button: DemoButton, role: String):
	var art = button.get_node_or_null("StoneControlsArt")
	if art == null:
		art = new()
		art.name = "StoneControlsArt"
		art.kind = role
		for child in button.get_children():
			if child is CanvasItem: art.legacy.append(child)
		button.add_child(art)
	return art

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(96,96)
	base = picture(ROUND)
	icon = picture(ICONS[kind])
	if kind in ["auto", "speed"]:
		label = Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.position = Vector2(4,58)
		label.size = Vector2(88,32)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var regular := FontVariation.new()
		regular.base_font = FONT
		regular.variation_opentype = {0x77676874:400.0}
		label.add_theme_font_override("font",regular)
		label.add_theme_font_size_override("font_size",25)
		label.add_theme_color_override("font_color",Color("fff0ca"))
		label.add_theme_color_override("font_outline_color",Color.BLACK)
		label.add_theme_constant_override("outline_size",3)
		label.add_theme_color_override("font_shadow_color",Color(0,0,0,.65))
		label.add_theme_constant_override("shadow_offset_y",2)
		add_child(label)
		label.resized.connect(func():label.position.y=58.+(32.-label.size.y)*.5)
		label.position.y=58.+(32.-label.size.y)*.5
	show_variant(2)

func picture(texture: Texture2D) -> TextureRect:
	var view := TextureRect.new()
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.texture = texture
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(view)
	return view

func show_variant(variant: int) -> void:
	for child in legacy:
		if is_instance_valid(child): child.hide()
	show()
	base.visible = variant == 1
	base.position = Vector2.ZERO
	base.size = Vector2(96,96)
	var edge := 63.0 if variant == 1 else 102.0
	icon.size = Vector2.ONE * edge
	icon.position = (Vector2(96,96)-icon.size)*.5 + Vector2(0,-4 if kind in ["auto","speed"] else 0)

func show_state(auto_active: bool, speed: float) -> void:
	if kind == "auto":
		label.text = "AUTO"
		icon.modulate.a = 1.0 if auto_active else .65
	elif kind == "speed":
		label.text = "%d×" % int(speed)

