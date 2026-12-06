extends Control

const Art := preload("res://scripts/hunt_match_art.gd")
const Layout := preload("res://scripts/runtime_viewport_layout.gd")
const Roster := preload("res://scripts/motion_lab_roster.gd")
const ROOT := "res://assets/ui/motion-lab-02/"
const GROUND := preload("res://assets/ui/hunting-formation/clearing-dirt.png")
const BRUSH := preload("res://assets/ui/brush/resource-slot-brush@2x.png")
const BACK := preload("res://assets/ui/d0090/lab_parry_entry_plate.svg")
const GOLD := preload("res://assets/ui/d0090/lab_button_gold.svg")
const BLUE := preload("res://assets/ui/d0090/lab_button_selected.svg")
const SILVER := preload("res://assets/ui/d0090/lab_button_gray.svg")
const SILVER_GRAIN := preload(ROOT + "motion-silver-grain.svg")
const SILVER_MASK := preload(ROOT + "motion-silver-mask.svg")
const ROUND_SILVER := preload(ROOT + "speed-silver.svg")
const ROUND_GOLD := preload(ROOT + "speed-gold.svg")
const RESTART := preload(ROOT + "restart-ruby.svg")
const TOGGLE_OFF := preload("res://assets/ui/d0090/lab_toggle_off.svg")
const TOGGLE_ON := preload("res://assets/ui/d0090/lab_toggle_on.svg")
const FONT := preload("res://assets/fonts/NotoSansKR.ttf")
const INK := Color("#162e2a")
const WHITE := Color("#fff9ec")
const MUTED := Color("#b5c3b2")
const PAPER := Color("#f4ecdc")
const MOTION_INK := Color("#352519")
const PLAYBACK_SPEEDS := [3.0, 2.5, 2.0, 1.75, 1.5, 1.0, .5]
const SCENE_SIZE := Vector2(960, 540)
const MOTION_SIZE := Vector2(133,61)
const DESIGN_SIZE := Vector2(1600,1012)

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
var _common_label: Label
var _skills_label: Label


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
	_return = _art_button(_canvas, "MotionLabBack", "패링 테스트", BACK, Vector2(190,56), 22, WHITE, _enter_parry)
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
		_sequence_button = _art_button(_board, "AllMotions", "전체 모션", SILVER, MOTION_SIZE, 22, Color.BLACK, _start_sequence)
	_common_label = _label(_board,"공통 모션",Rect2(),18,PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	_skills_label = _label(_board,"전용 기술",Rect2(),18,PAPER,HORIZONTAL_ALIGNMENT_LEFT)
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
	var action_started := Time.get_ticks_usec()
	current = key
	for id: String in _buttons:
		var selected := id == current
		_skin(_buttons[id], SILVER if _actions[id] in ["일반 피격","큰 피격"] else BLUE if selected else GOLD, Color.BLACK)
	_state_at = _actions.get(key, "대기")
	_play.call(key)
	_refresh_detail()
	if is_instance_valid(_app) and _app.performance_diagnostics.enabled(_app.settings):
		print("LAB_ACTION ",JSON.stringify({"motion":key,"hero":_app.motion_lab_character,"handler_ms":(Time.get_ticks_usec()-action_started)/1000.0}))


func _replay_motion() -> void:
	if _sequence_index >= 0:
		_start_sequence()
	else:
		_select_motion(current)


func _start_sequence() -> void:
	_sequence_index = 0
	_sequence_elapsed = 0.0
	_show_motion(_motion_sequence()[0])


func _process(delta: float) -> void:
	if _sequence_index < 0 or (is_instance_valid(_app) and not _app.application_active):
		return
	_sequence_elapsed += delta * speed
	if _sequence_elapsed < float(_durations[current]):
		return
	_sequence_index += 1
	_sequence_elapsed = 0.0
	var sequence := _motion_sequence()
	if _sequence_index == sequence.size():
		_select_motion(sequence[0])
	else:
		_show_motion(sequence[_sequence_index])

func _motion_sequence() -> Array:
	var keys: Array = []
	for caption in ["대기","걷기","달리기","감속·정지","전투 준비","일반 피격","큰 피격","넉다운(일어서기)","사망","평타","일반스킬","궁극기","날아가기","패링"]:
		for key in _durations:
			if _actions.get(key)==caption: keys.append(key)
	return keys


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
	group.size = Vector2(170,83)
	_board.add_child(group)
	var press := _art_button(group,"Toggle_"+key,"",null,Vector2(170,83),24,PAPER,_toggle.bind(key))
	press.accessibility_name = caption
	var track := Art.picture(press,TOGGLE_ON if enabled else TOGGLE_OFF,Rect2(0,0,170,83))
	_switches[key] = {"group":group,"button":press,"track":track,"enabled":enabled}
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
	entry.track.texture = TOGGLE_ON if entry.enabled else TOGGLE_OFF
	entry.button.accessibility_description = "ON" if entry.enabled else "OFF"

func _layout() -> void:
	var safe := Layout.content_rect(size)
	var fit := minf(safe.size.x/DESIGN_SIZE.x,safe.size.y/DESIGN_SIZE.y)
	if fit <= 0.0: return
	_canvas.scale = Vector2.ONE*fit
	_canvas.position = safe.position+(safe.size-DESIGN_SIZE*fit)*.5
	_canvas.size = DESIGN_SIZE
	_title.position = Vector2(30,25)
	_subtitle.position = Vector2(30,70)
	_return.position = Vector2(1380,30)
	_board.position = Vector2(30,101)
	_board.size = Vector2(1540,886)
	background.size = _board.size
	(background.material as ShaderMaterial).set_shader_parameter("extent",_board.size)
	_top.size = Vector2(1540,115)
	_roster.position = Vector2(0,-9)
	_state_brush.position = Vector2(712,22)
	_state_brush.size = Vector2(330,44)
	_status.position = Vector2(712,22)
	_status.size = Vector2(330,24)
	detail.position = Vector2(712,48)
	detail.size = Vector2(330,24)
	_switches.battlefield.group.position = Vector2(1158,7)
	if _switches.has("path"): _switches.path.group.position = Vector2(1341,7)
	_common_label.position = Vector2(24,609)
	_common_label.size = Vector2(200,26)
	_skills_label.position = Vector2(24,704)
	_skills_label.size = Vector2(200,26)
	var common := ["대기","걷기","달리기","감속·정지","전투 준비","일반 피격","큰 피격","넉다운(일어서기)","사망"]
	var special := ["평타","일반스킬","궁극기","날아가기","패링"]
	for key: String in _buttons:
		var label: String = _actions[key]
		var index := common.find(label)
		if index >= 0:
			_fit_button(_buttons[key],Rect2(24+145*index,644,133,61))
		else:
			index = special.find(label)
			if label == "패링": index = 3
			_fit_button(_buttons[key],Rect2(24+161*maxi(0,index),739,149,61))
		_buttons[key].get_node("Caption").add_theme_font_size_override("font_size",17 if label == "넉다운(일어서기)" else 21)
	if is_instance_valid(_sequence_button): _fit_button(_sequence_button,Rect2(1184,739,133,61))
	field.scale = Vector2.ONE*(1540.0/960.0)
	field.position = Vector2(0,-10)
	update_nameplate(_scene_at)
	_speed_title.position = Vector2(1465,124)
	_speed_title.size = Vector2(50,26)
	for i in _speed_buttons.size():
		_fit_button(_speed_buttons[i],Rect2(1465,164+i*77,50,50))
		_speed_buttons[i].get_node("Caption").add_theme_font_size_override("font_size",20)
	_fit_button(_replay,Rect2(1462,774,54,54))

func _enter_parry() -> void:
	if is_instance_valid(_app) and _app.has_method("open_parry_lab"):
		_app.open_parry_lab()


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
