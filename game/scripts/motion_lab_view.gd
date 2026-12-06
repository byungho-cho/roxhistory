extends Control

const Art := preload("res://scripts/hunt_match_art.gd")
const Layout := preload("res://scripts/viewport_layout.gd")
const Roster := preload("res://scripts/motion_lab_roster.gd")
const ROOT := "res://assets/ui/motion-lab-02/"
const GROUND := preload("res://assets/ui/hunting-formation/clearing-dirt.png")
const BRUSH := preload("res://assets/ui/brush/resource-slot-brush@2x.png")
const BACK := preload(ROOT + "back-gold.svg")
const GOLD := preload(ROOT + "motion-gold.svg")
const BLUE := preload(ROOT + "motion-selected.svg")
const SILVER := preload(ROOT + "motion-silver.svg")
const SILVER_GRAIN := preload(ROOT + "motion-silver-grain.svg")
const SILVER_MASK := preload(ROOT + "motion-silver-mask.svg")
const ROUND_SILVER := preload(ROOT + "speed-silver.svg")
const ROUND_GOLD := preload(ROOT + "speed-gold.svg")
const RESTART := preload(ROOT + "restart-ruby.svg")
const TOGGLE_OFF := preload(ROOT + "toggle-off.svg")
const TOGGLE_ON := preload(ROOT + "toggle-on.svg")
const FONT := preload("res://assets/fonts/NotoSansKR.ttf")
const INK := Color("#162e2a")
const WHITE := Color("#fff9ec")
const MUTED := Color("#b5c3b2")
const PAPER := Color("#f4ecdc")
const MOTION_INK := Color("#352519")
const PLAYBACK_SPEEDS := [3.0, 2.5, 2.0, 1.75, 1.5, 1.0, .5]
const SCENE_SIZE := Vector2(960, 540)
const MOTION_SIZE := Vector2(132.6, 72.8)
const DESIGN_SIZE := Vector2(1600, 1204)

var speed := 1.0
var fixed_path := false
var detail: Label
var background: TextureRect
var field: Control
var current := ""
var preview_focus := "auto"

var _app: Node
var _canvas := Control.new()
var _board := Panel.new()
var _top := Panel.new()
var _title: Label
var _subtitle: Label
var _speed_title: Label
var _status: Label
var _state_brush: TextureRect
var _nameplate: Panel
var _speed_buttons: Array[Button] = []
var _actions := {}
var _durations := {}
var _buttons := {}
var _play: Callable
var _return: Button
var _sequence_button: Button
var _sequence_grain: TextureRect
var _replay: Button
var _roster: Control
var _switches := {}
var _sequence_index := -1
var _sequence_elapsed := 0.0
var _scene_at := SCENE_SIZE * .5
var _squad := false
var _hero_name := ""
var _state_at := ""
var _bold_font := FontVariation.new()


func setup(app: Node, hero: String, scene: Control, actions: Dictionary, durations: Dictionary,
		play: Callable, close: Callable, focus_on_enemy := false) -> void:
	_app = app
	_hero_name = Roster.portrait_name(hero)
	_squad = hero == "uram" and actions.has("ChargeUram")
	_actions = actions
	_durations = durations
	_play = play
	field = scene
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := ColorRect.new()
	frame.color = INK
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_bold_font.base_font = FONT
	_bold_font.variation_opentype = { TextServerManager.get_primary_interface().name_to_tag("wght"): 700.0 }
	_title = _label(_canvas, "모델 테스트", Rect2(30, 30, 450, 41), 34, WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	_subtitle = _label(_canvas, "캐릭터의 움직임을 한눈에", Rect2(30, 76, 480, 22), 18, MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	_return = _art_button(_canvas, "MotionLabBack", "실험실로", BACK, Vector2(190,56), 22, MOTION_INK, close)
	_board.add_theme_stylebox_override("panel", _panel_style(INK, 18))
	_board.clip_contents = true
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_board)
	background = Art.picture(_board, GROUND, Rect2())
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var matte := ShaderMaterial.new()
	matte.shader = preload("res://shaders/motion_lab_stage_mask.gdshader")
	background.material = matte
	field.size = SCENE_SIZE
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(field)
	_nameplate = Panel.new()
	_nameplate.add_theme_stylebox_override("panel", _panel_style(INK, 8))
	_nameplate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nameplate.size = Vector2(82,42)
	_nameplate.visible = not _squad
	_board.add_child(_nameplate)
	_label(_nameplate, _hero_name, Rect2(Vector2.ZERO, _nameplate.size), 22, PAPER)
	var bar := _panel_style(Color(0,0,0,.5), 0)
	bar.corner_radius_top_left = 18
	bar.corner_radius_top_right = 18
	_top.add_theme_stylebox_override("panel", bar)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_top)
	_roster = Roster.new()
	_board.add_child(_roster)
	_roster.setup(app, hero, focus_on_enemy, _select_focus)
	_state_brush = Art.picture(_board, BRUSH, Rect2())
	_state_brush.modulate.a = .25
	_state_brush.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_status = _label(_board, _hero_name + (" · 3대3 패링" if _squad else " · 실전 배치"), Rect2(), 20, WHITE)
	detail = _label(_board, "", Rect2(), 18, MUTED)
	_switch("battlefield", "전장뷰", true)
	if not _squad:
		_switch("path", "고정 경로", false)
	_speed_title = _label(_board, "배속", Rect2(), 20, PAPER)
	for rate: float in PLAYBACK_SPEEDS:
		var caption := "%.2f" % rate if rate == 1.75 else "%.1f" % rate
		var button := _art_button(_board, "Speed" + caption.replace(".","_"), caption, ROUND_SILVER,
			Vector2(96,96), 28, PAPER, _select_speed.bind(rate))
		_speed_buttons.append(button)
	for key: String in _actions:
		_buttons[key] = _art_button(_board, key, _actions[key], GOLD, MOTION_SIZE, 22, MOTION_INK, _select_motion.bind(key))
	if not _durations.is_empty():
		_sequence_button = _art_button(_board, "AllMotions", "전체 모션", SILVER, MOTION_SIZE, 22, Color("#20251f"), _start_sequence)
		_sequence_grain = Art.picture(_sequence_button, SILVER_GRAIN, Rect2(1.9,5.87,128.8,63.26))
		var material := ShaderMaterial.new()
		material.shader = preload("res://shaders/motion_lab_silver_mask.gdshader")
		material.set_shader_parameter("mask_tex", SILVER_MASK)
		_sequence_grain.material = material
		_sequence_button.move_child(_sequence_grain, 0)
	_replay = _art_button(_board, "ReplayMotion", "↻", RESTART, Vector2(96,96), 50, PAPER, _replay_motion)
	_replay.modulate.a = .8
	for control in _board.get_children():
		if control != field and control != background: control.z_index = 1000
	_select_speed(1.0)
	resized.connect(_layout)
	_layout()


func select_initial(key: String) -> void:
	_select_motion(key)


func update_nameplate(local_foot: Vector2) -> void:
	_scene_at = local_foot
	_nameplate.position = field.position + local_foot * field.scale + Vector2(-41, 20)


func set_action_status(message: String) -> void:
	_state_at = message
	_refresh_detail()


func _select_focus(mode: String) -> void:
	preview_focus = mode
	_nameplate.visible = mode != "wild"


func _select_motion(key: String) -> void:
	_sequence_index = -1
	_show_motion(key)


func _show_motion(key: String) -> void:
	current = key
	for id: String in _buttons:
		var selected := id == current
		_skin(_buttons[id], BLUE if selected else GOLD, WHITE if selected else MOTION_INK)
	_state_at = _actions.get(key, "대기")
	_play.call(key)
	_refresh_detail()


func _replay_motion() -> void:
	if _sequence_index >= 0:
		_start_sequence()
	else:
		_select_motion(current)


func _start_sequence() -> void:
	_sequence_index = 0
	_sequence_elapsed = 0.0
	_show_motion(_durations.keys()[0])


func _process(delta: float) -> void:
	if _sequence_index < 0 or (is_instance_valid(_app) and not _app.application_active):
		return
	_sequence_elapsed += delta * speed
	if _sequence_elapsed < float(_durations[current]):
		return
	_sequence_index += 1
	_sequence_elapsed = 0.0
	var sequence := _durations.keys()
	if _sequence_index == sequence.size():
		_select_motion(sequence[0])
	else:
		_show_motion(sequence[_sequence_index])


func _select_speed(rate: float) -> void:
	speed = rate
	for i in _speed_buttons.size():
		var selected := is_equal_approx(rate, PLAYBACK_SPEEDS[i])
		_skin(_speed_buttons[i], ROUND_GOLD if selected else ROUND_SILVER, PAPER)
		_speed_buttons[i].modulate.a = .8
	_refresh_detail()


func _refresh_detail() -> void:
	var caption := "%.2f" % speed if speed == 1.75 else "%.1f" % speed
	detail.text = "%s · %s배속" % [_state_at, caption]


func _switch(key: String, caption: String, enabled: bool) -> void:
	var group := Control.new()
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.size = Vector2(170,80)
	_board.add_child(group)
	var wash := Art.picture(group, BRUSH, Rect2(43, -3, 84, 30))
	wash.modulate.a = .1
	wash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_label(group, caption, Rect2(0, 0, 170,24), 20, PAPER)
	var press := _art_button(group, "Toggle_" + key, "", null, Vector2(170,50), 24, PAPER, _toggle.bind(key))
	press.position.y = 30
	var track := Art.picture(press, null, Rect2(Vector2.ZERO, press.size))
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://shaders/motion_lab_toggle_track.gdshader")
	track.material = finish
	press.move_child(track, 0)
	var thumb := Art.picture(press, TOGGLE_OFF, Rect2(9, 4.5, 40, 40))
	_switches[key] = {"group":group, "button":press, "track":track, "thumb":thumb, "enabled":enabled}
	_draw_switch(key)


func _toggle(key: String) -> void:
	_switches[key].enabled = not _switches[key].enabled
	var enabled: bool = _switches[key].enabled
	if key == "battlefield":
		background.visible = enabled
	else:
		fixed_path = enabled
	_draw_switch(key)


func _draw_switch(key: String) -> void:
	var entry: Dictionary = _switches[key]
	var enabled: bool = entry.enabled
	var border := Color("#217047") if enabled else Color("#6b7580")
	var track: TextureRect = entry.track
	var gradient := Gradient.new()
	if enabled:
		gradient.offsets = PackedFloat32Array([0,.5,1])
		gradient.colors = PackedColorArray([Color("#51cf7f"),Color("#228d4f"),Color("#0e5331")])
	else:
		gradient.offsets = PackedFloat32Array([0,.07,.17,.30,.46,.62,.76,.88,.93,.98,1])
		gradient.colors = PackedColorArray([Color("#8f969c"),Color("#969ca2"),Color("#93999e"),Color("#8f959b"),Color("#899198"),Color("#828b93"),Color("#79838c"),Color("#737d88"),Color("#606c77"),Color("#525f6c"),Color("#475461")])
	var finish := GradientTexture2D.new()
	finish.width = 170
	finish.height = 50
	finish.fill_to = Vector2.DOWN
	finish.gradient = gradient
	track.texture = finish
	(track.material as ShaderMaterial).set_shader_parameter("edge_color", border)
	var thumb: TextureRect = entry.thumb
	thumb.texture = TOGGLE_ON if enabled else TOGGLE_OFF
	thumb.position.x = 118 if enabled else 9
	var caption: Label = entry.button.get_node("Caption")
	caption.text = "ON" if enabled else "OFF"
	caption.position.x = -28 if enabled else 26
	caption.add_theme_color_override("font_color", WHITE if enabled else Color("#1f2a34"))
	(entry.button as Button).set_meta("semantic_text", caption.text)


func _layout() -> void:
	var safe := Layout.content_rect(size)
	var scale_factor := safe.size.x / DESIGN_SIZE.x
	if scale_factor <= 0.0:
		return
	_canvas.scale = Vector2.ONE * scale_factor
	_canvas.position = safe.position
	_canvas.size = safe.size / scale_factor
	var ratio := _canvas.size.y / DESIGN_SIZE.y
	var header_y := maxf(100, 120.0 * ratio)
	_title.position.y = 30.0 * ratio
	_subtitle.position.y = maxf(76.0 * ratio, _title.position.y + _title.size.y)
	_return.position = Vector2(1380, 36 * ratio)
	_board.position = Vector2(30, header_y)
	_board.size = Vector2(1540, _canvas.size.y - header_y - 30.0 * ratio)
	background.size = _board.size
	(background.material as ShaderMaterial).set_shader_parameter("extent", _board.size)
	var bar_height := maxf(98.0, 120 * ratio)
	_top.size = Vector2(1540, bar_height)
	var top_offset := (bar_height - 120.0) * .5
	_roster.position.y = top_offset
	_state_brush.position = Vector2(742, 37 + top_offset)
	_state_brush.size = Vector2(330,44)
	_status.position = Vector2(760, 35 + top_offset)
	_status.size = Vector2(330,24)
	detail.position = Vector2(760, 61 + top_offset)
	detail.size = Vector2(330,24)
	_switches.battlefield.group.position = Vector2(1162 if not _squad else 1342, 20 + top_offset)
	if not _squad: _switches.path.group.position = Vector2(1342, 20 + top_offset)
	var motion_count := _buttons.size() + (1 if is_instance_valid(_sequence_button) else 0)
	var row_count := ceili(motion_count / 8.0)
	var motion_height := minf(MOTION_SIZE.y, 72.8 * ratio + 8)
	var motion_y := _board.size.y - 24 - row_count * motion_height - (row_count - 1) * 8
	var index := 0
	for key: String in _buttons:
		if index == 7 and is_instance_valid(_sequence_button):
			_layout_motion(_sequence_button, index, motion_y, motion_height)
			index += 1
		_layout_motion(_buttons[key], index, motion_y, motion_height)
		index += 1
	if index <= 7 and is_instance_valid(_sequence_button):
		_layout_motion(_sequence_button, index, motion_y, motion_height)
	var stage_top := bar_height if _squad else 0.0
	var stage_bottom := motion_y - 16 if _squad else _board.size.y
	var play_size := Vector2(1540, stage_bottom - stage_top)
	var play_scale := minf(play_size.x / SCENE_SIZE.x, play_size.y / SCENE_SIZE.y)
	field.scale = Vector2.ONE * play_scale
	field.position = (play_size - SCENE_SIZE * play_scale) * .5 + Vector2(0,stage_top)
	update_nameplate(_scene_at)
	var speed_y := bar_height + 16
	var restart_y := _board.size.y - 22
	var rail_top := speed_y + 36.0
	var spacing := 7.0
	var spare := 14.0
	var count := _speed_buttons.size()
	var diameter := minf(96, (restart_y - rail_top - (count - 1) * spacing - spare) / (count + 1))
	_speed_title.position = Vector2(1414, speed_y)
	_speed_title.size = Vector2(96,26)
	for i in count:
		var button := _speed_buttons[i]
		_fit_button(button, Rect2(1462 - diameter * .5, rail_top + i * (diameter + spacing), diameter, diameter))
		button.get_node("Caption").add_theme_font_size_override("font_size", mini(28, roundi(diameter * .36)))
	_fit_button(_replay, Rect2(1462 - diameter * .5, restart_y - diameter, diameter, diameter))


func _layout_motion(button: Button, index: int, top: float, height: float) -> void:
	_fit_button(button, Rect2(24 + (index % 8) * 144.6, top + floori(index / 8.0) * (height + 8), MOTION_SIZE.x, height))
	if button == _sequence_button:
		_sequence_grain.position.y = height * .08
		_sequence_grain.size.y = height * .869


func _fit_button(button: Button, rect: Rect2) -> void:
	button.position = rect.position
	button.size = rect.size
	button.get_node("Caption").size = rect.size


func _art_button(parent: Control, id: String, caption: String, texture: Texture2D, extent: Vector2,
		font_size: int, color: Color, callback: Callable) -> Button:
	var button := DemoButton.new()
	button.name = id
	button.size = extent
	button.set_meta("semantic_text", caption)
	var label := _label(button, caption, Rect2(Vector2.ZERO,extent), font_size, color)
	label.name = "Caption"
	button.pressed.connect(callback)
	parent.add_child(button)
	_skin(button, texture, color)
	return button


func _skin(button: Button, texture: Texture2D, color: Color) -> void:
	var plate: StyleBox
	if texture:
		var image := StyleBoxTexture.new()
		image.texture = texture
		plate = image
	else:
		plate = StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, plate)
	var caption: Label = button.get_node("Caption")
	caption.add_theme_color_override("font_color", color)


func _label(parent: Control, caption: String, rect: Rect2, font_size: int, color: Color,
		align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.text = caption
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", _bold_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _panel_style(fill: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	return style
