extends Control

const Art := preload("res://scripts/hunt_match_art.gd")
const MASK := preload("res://shaders/motion_lab_portrait.gdshader")
const BOAR := preload("res://assets/ui/motion-lab-02/wild-boar-atlas.png")
const ALL := preload("res://assets/ui/motion-lab-02/all-round.svg")
const FONT := preload("res://assets/fonts/NotoSansKR.ttf")
const GOLD := Color("#e6bc70")
const CYAN := Color("#00c5ef")
const SIZE := 88.4
const PORTRAITS := {
	"hangyeol": ["한결", preload("res://assets/ui/d0071-hud/han.png")],
	"uram": ["우람", preload("res://assets/ui/d0060/uram.png")],
	"saebom": ["새봄", preload("res://assets/ui/d0071-hud/saebom.png")],
	"gahui": ["가희", preload("res://assets/ui/hero-level-up/gahui-portrait-original.png")],
	"bau": ["바우", preload("res://assets/ui/hero-level-up/bau-portrait-original.png")],
}

var _category := {}
var _pick: Callable


static func portrait_name(hero: String) -> String:
	return PORTRAITS[hero][0]


func setup(app: Node, selected: String, allow_focus: bool, pick: Callable) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pick = pick
	if allow_focus:
		_category.ally = _portrait("FocusAlly", "아군", _texture(selected), Vector2(42.2,15.8), 18, true, _focus.bind("ally"))
		var animal := _crop(BOAR, Rect2(.025, .09, .20, .81))
		_category.wild = _portrait("FocusWild", "야생동물", animal, Vector2(146.2,15.8), 18, false, _focus.bind("wild"))
		var separator := ColorRect.new()
		separator.color = Color("#64796c")
		separator.position = Vector2(260.6,31.4)
		separator.size = Vector2(1.3,57.2)
		separator.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(separator)
		var all := _button("FocusAll", "ALL", Vector2(616.1,15.8), _focus.bind("all"))
		Art.picture(all, ALL, Rect2(-3.75,-3.75,95.892,95.892))
		var tag := Label.new()
		tag.text = "ALL"
		tag.size = Vector2.ONE * SIZE
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var face := FontVariation.new()
		face.base_font = FONT
		face.variation_opentype = { TextServerManager.get_primary_interface().name_to_tag("wght"): 700.0 }
		tag.add_theme_font_override("font", face)
		tag.add_theme_font_size_override("font_size", 26)
		tag.add_theme_color_override("font_color", Color("#f4ecdc"))
		all.add_child(tag)
	var x := 288.2 if allow_focus else 42.2
	for hero: String in PORTRAITS:
		var callback := Callable()
		if is_instance_valid(app):
			callback = app.select_motion_lab.bind(hero)
		_portrait("MotionLab_" + hero, portrait_name(hero), _texture(hero), Vector2(x,15.8), 45, hero == selected, callback)
		x += 104


func _focus(mode: String) -> void:
	for key: String in _category:
		_ring(_category[key], 18, key == mode)
	_pick.call(mode)


func _texture(hero: String) -> Texture2D:
	var portrait: Texture2D = PORTRAITS[hero][1]
	if hero == "uram":
		return _crop(portrait, Rect2(.375,.37,.25,.20))
	return portrait


func _crop(texture: Texture2D, region: Rect2) -> AtlasTexture:
	var sprite := AtlasTexture.new()
	sprite.atlas = texture
	var extent := Vector2(texture.get_size())
	sprite.region = Rect2(region.position * extent, region.size * extent)
	return sprite


func _portrait(id: String, accessible_name: String, texture: Texture2D, at: Vector2, radius: int,
		selected: bool, callback: Callable) -> Button:
	var item := _button(id, accessible_name, at, callback)
	var image := Art.picture(item, texture, Rect2(0, 0, SIZE, SIZE))
	var material := ShaderMaterial.new()
	material.shader = MASK
	material.set_shader_parameter("radius", minf(.5, radius / SIZE))
	image.material = material
	var border := Panel.new()
	border.name = "Border"
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.size = item.size
	item.add_child(border)
	_ring(item, radius, selected)
	return item


func _ring(item: Button, radius: int, selected: bool) -> void:
	var backdrop := StyleBoxFlat.new()
	backdrop.bg_color = Color("#30473e")
	backdrop.set_corner_radius_all(radius)
	for state in ["normal", "pressed", "hover"]:
		item.add_theme_stylebox_override(state, backdrop)
	var outline := StyleBoxFlat.new()
	outline.draw_center = false
	outline.border_color = CYAN if selected else GOLD
	outline.set_corner_radius_all(radius)
	outline.set_border_width_all(5 if selected else 3)
	(item.get_node("Border") as Panel).add_theme_stylebox_override("panel", outline)


func _button(id: String, accessible_name: String, at: Vector2, callback: Callable) -> Button:
	var item := DemoButton.new()
	item.name = id
	item.set_meta("semantic_text", accessible_name)
	item.accessibility_name = accessible_name
	item.position = at
	item.size = Vector2.ONE * SIZE
	for state in ["normal", "pressed", "hover"]:
		item.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	if callback.is_valid():
		item.pressed.connect(callback)
	add_child(item)
	return item
