extends Control

const ViewportLayout := preload("res://scripts/runtime_viewport_layout.gd")
const Automation := preload("res://scripts/hunt_automation.gd")
const AssetPath := "res://assets/ui/hunt-lock/"
const CloseArt := preload("res://assets/ui/d0020/popup-close-charcoal.svg")
const GrainArt := preload("res://assets/ui/resource-bars/corn.png")
const Gold := Color("edc27a")
const White := Color("edf0f2")
const Gray := Color("a8adb5")
const Red := Color("ff7068")
const PanelSize := Vector2(408, 383)
const TrackSize := Vector2(286, 47)
const HandleSize := 37.0
const HandleInset := 5.0
const NoPointer := -2

class LockButton extends DemoButton:
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch and event.canceled:
			clear()
			accept_event()
			return
		super._gui_input(event)

var app
var configuring := false
var locked := false
var selected_mode := Automation.Mode.ADVANCE
var count := 3
var stage_key := ""

var _shade: ColorRect
var _surface: Control
var _settings: Control
var _sleep: Control
var _panels: Array[Panel] = []
var _headings: Array[Label] = []
var _mode_icons: Array[TextureRect] = []
var _detail: Control
var _count_label: Label
var _daily_label: Label
var _grain_label: Label
var _minus: Button
var _plus: Button
var _confirm: Button
var _confirm_plate: Panel
var _minus_icon: TextureRect
var _plus_icon: TextureRect
var _stage_label: Label
var _status_label: Label
var _status_badge: Panel
var _track: TextureRect
var _handle: TextureRect
var _pointer := NoPointer
var _drag_start := 0.0
var _progress := 0.0
var _textures: Dictionary = {}


func _ready() -> void:
	name = "HuntPowerLock"
	mouse_filter = MOUSE_FILTER_STOP
	hide()
	_shade = ColorRect.new()
	_shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_surface = _group(self, Vector2.ZERO)
	_build_settings()
	_build_sleep()
	resized.connect(_layout)
	_layout()


func open_settings(key: String) -> void:
	stage_key = key
	var plans: Dictionary = app.model.state.get("hunt_auto_settings", {})
	var plan: Dictionary = plans.get(key, {})
	selected_mode = int(plan.get("mode", Automation.Mode.ADVANCE))
	count = clampi(int(plan.get("count", 3)), 1, Automation.MAX_RUNS)
	configuring = true
	_shade.color = Color(0.03, 0.035, 0.045, 0.38)
	_settings.show()
	_sleep.hide()
	show()
	_refresh_settings()


func close_settings() -> void:
	configuring = false
	hide()


func show_lock() -> void:
	configuring = false
	locked = true
	_settings.hide()
	_sleep.show()
	_shade.color = Color(0.026, 0.028, 0.036, 0.88)
	cancel_drag()
	show()


func hide_lock() -> void:
	locked = false
	configuring = false
	cancel_drag()
	hide()


func present_status(status: String, stage_text: String) -> void:
	if _stage_label.text != stage_text:
		_stage_label.text = stage_text
	if _status_label.text != status:
		_status_label.text = status
		_status_label.add_theme_color_override("font_color", Red if status == "곡식이 부족합니다." else Color("bec4ca"))
		var badge_width := 150.0 if status.length() <= 14 else 265.0
		_status_badge.position.x = -badge_width * .5
		_status_badge.size.x = badge_width
		_status_label.size.x = badge_width - 6.0


func cancel_drag() -> void:
	_pointer = NoPointer
	_update_handle(0.0)


func _layout() -> void:
	var safe := ViewportLayout.startup_controls_rect(size)
	var fit := maxf(0.1, minf(safe.size.x / 960.0, safe.size.y / 540.0))
	_surface.position = safe.get_center()
	_surface.scale = Vector2.ONE * fit
	if locked: cancel_drag()


func _build_settings() -> void:
	_settings = _group(_surface, -PanelSize * 0.5)
	var font := FontVariation.new()
	font.base_font = preload("res://assets/fonts/NotoSansKR.ttf")
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700.0}
	_settings.theme = Theme.new()
	_settings.theme.default_font = font
	var plate := _gradient_panel(_settings, Rect2(Vector2.ZERO, PanelSize),
		PackedColorArray([Color("24262be0"), Color("111216e6"), Color("060708f2")]),
		PackedFloat32Array([0, .44, 1]), Color("9ea6b2c7"), 18)
	_panel(plate, Rect2(5, 5, 398, 373), Color.TRANSPARENT, Color("8087947d"), 14)
	_label(plate, "자동사냥", Rect2(0, 25.5, 408, 26), 22, Color("f2c987"), true)
	var close := _button(plate, "CloseHuntPowerSettings", Rect2(365, 5, 38, 38), close_settings)
	close.accessibility_name = "닫기"
	var close_picture := _art(close, CloseArt, Rect2(9.75, 6.125, 20, 21.25))
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; void fragment() { COLOR = vec4(vec3(0.68), texture(TEXTURE, UV).a); }"
	var material := ShaderMaterial.new()
	material.shader = shader
	close_picture.material = material
	var names := ["자동 진행(다음 스테이지 이어서하기)", "자동 반복(현재 스테이지 반복하기)"]
	for i in names.size():
		var panel := _panel(plate, Rect2(19, 0, 370, 42), Color.TRANSPARENT, Color.TRANSPARENT, 6)
		var header := _button(panel, ["HuntAutoAdvance", "HuntAutoRepeat"][i], Rect2(0, 0, 370, 42), _select.bind(i))
		header.accessibility_name = names[i]
		_headings.append(_label(header, names[i], Rect2(11.5, 0, 300, 42), 14, Gold))
		_mode_icons.append(_art(header, null, Rect2(327.25, 6.5, 29, 29)))
		_panels.append(panel)
	_detail = _group(plate, Vector2.ZERO)
	var line := ColorRect.new()
	line.color = Color("a3855966")
	line.position = Vector2(11.5, 0)
	line.size = Vector2(347, .5)
	line.mouse_filter = MOUSE_FILTER_IGNORE
	_detail.add_child(line)
	_label(_detail, "사냥 횟수", Rect2(11.5, 9.5, 124, 21.5), 13, White)
	_minus = _button(_detail, "HuntCountMinus", Rect2(235, 2, 43, 39), _change_count.bind(-1))
	_minus.accessibility_name = "사냥 횟수 줄이기"
	_minus_icon = _art(_minus, null, Rect2(11.5, 9, 20.5, 20.5))
	_plus = _button(_detail, "HuntCountPlus", Rect2(321, 2, 43, 39), _change_count.bind(1))
	_plus.accessibility_name = "사냥 횟수 늘리기"
	_plus_icon = _art(_plus, null, Rect2(10, 9, 20.5, 20.5))
	var count_frame := _panel(_detail, Rect2(275.5, 8.5, 47, 25.5), Color.TRANSPARENT, Color("a385596e"), 5)
	_count_label = _label(count_frame, "", Rect2(0, 0, 47, 25.5), 13, White, true)
	_count_label.name = "HuntRequestedCount"
	var meter := _panel(_detail, Rect2(11.5, 40.5, 346, 30), Color("1a1c2175"), Color("c2a17066"), 5)
	_daily_label = _label(meter, "", Rect2(8.5, 5, 146.5, 20), 12, White)
	_daily_label.name = "HuntDailyCount"
	var divider := ColorRect.new()
	divider.color = Color("a3855980")
	divider.mouse_filter = MOUSE_FILTER_IGNORE
	divider.position = Vector2(166, 6)
	divider.size = Vector2(1, 17)
	meter.add_child(divider)
	_art(meter, GrainArt, Rect2(170, 5.5, 18.5, 18.5))
	_grain_label = _label(meter, "", Rect2(196, 5, 141.5, 20), 12, Gold)
	_grain_label.name = "HuntExpectedGrain"
	_confirm = _button(plate, "ConfirmHuntPowerLock", Rect2(19, 322.5, 370, 33), _confirm_settings)
	_confirm.text = "확인"
	_confirm.add_theme_font_size_override("font_size", 16)
	_confirm.add_theme_color_override("font_color", Color("13171e"))
	_confirm.add_theme_color_override("font_hover_color", Color("13171e"))
	_confirm.add_theme_color_override("font_pressed_color", Color("13171e"))
	_confirm.add_theme_color_override("font_disabled_color", Color("bbbfc7"))
	_confirm_plate = _gradient_panel(plate, Rect2(19, 322.5, 370, 33),
		PackedColorArray([Color("e3e5eb"), Color("adb5bf"), Color("757d8c")]),
		PackedFloat32Array([0, .46, 1]), Color("f5f7faa3"), 8)
	plate.move_child(_confirm_plate, _confirm.get_index())



func _build_sleep() -> void:
	_sleep = _group(_surface, Vector2.ZERO)
	_art(_sleep, _texture("lock-screen-seal"), Rect2(-75, -185, 150, 150))
	_label(_sleep, "화면 잠금", Rect2(-165, -36, 330, 30), 24, Color("f4f4f6"), true)
	_status_badge = _panel(_sleep, Rect2(-75, -5, 150, 21), Color("bec4ca22"), Color.TRANSPARENT, 10)
	_status_label = _label(_status_badge, "", Rect2(3, 0, 144, 21), 10, Color("bec4ca"), true)
	_stage_label = _label(_sleep, "", Rect2(-160, 25, 320, 22), 14, Gray, true)
	_track = _art(_sleep, _texture("unlock-track"), Rect2(-143, 67, TrackSize.x, TrackSize.y))
	_track.name = "HuntUnlockTrack"
	_label(_track, "밀어서 잠금 해제  ›", Rect2(40, 0, 236, 47), 15, Color("f4f4f6"), true)
	_handle = _art(_track, _texture("unlock-handle"), Rect2(HandleInset, HandleInset, HandleSize, HandleSize))
	_handle.name = "HuntUnlockHandle"


func _select(mode: int) -> void:
	selected_mode = mode
	_refresh_settings()


func _change_count(change: int) -> void:
	count = clampi(count + change, 1, Automation.MAX_RUNS)
	_refresh_settings()


func _refresh_settings() -> void:
	var y := 101.5
	for i in _panels.size():
		var active: bool = i == selected_mode
		_panels[i].position.y = y
		_panels[i].size.y = 119 if active else 42
		_panels[i].add_theme_stylebox_override("panel", _style(
			Color("36383def") if active else Color("1b1d20e6"),
			Color("a38559a3") if active else Color("595e6994"), 6))
		_headings[i].add_theme_color_override("font_color", Gold if active else Gray)
		var prefix := "advance" if i == Automation.Mode.ADVANCE else "repeat"
		_mode_icons[i].texture = _texture(prefix + ("-active" if active else "-inactive"))
		if active:
			_detail.position = Vector2(19, y + 42.5)
		y += _panels[i].size.y + 10
	_detail.get_parent().move_child(_detail, -1)
	var available := int(app.model.state.get("grain", 0))
	var required := count * Automation.ENTRY_GRAIN
	var shortage := available < required
	var daily := Automation.remaining_today(app.model.state, stage_key)
	_count_label.text = "%d회" % count
	_daily_label.text = "남은 횟수 %d회" % daily
	_grain_label.text = "예상 곡식 %d/%d" % [required, available]
	_grain_label.add_theme_color_override("font_color", Red if shortage else Gold)
	_minus.disabled = count == 1
	_plus.disabled = count >= mini(daily, mini(Automation.MAX_RUNS, available / Automation.ENTRY_GRAIN))
	_minus_icon.texture = _texture("minus-disabled" if _minus.disabled else "minus-active")
	_plus_icon.texture = _texture("plus-disabled" if _plus.disabled else "plus-active")
	_confirm.disabled = shortage or count > daily
	_confirm.modulate.a = .45 if _confirm.disabled else 1.0
	_confirm_plate.modulate.a = _confirm.modulate.a


func _confirm_settings() -> void:
	_refresh_settings()
	if not _confirm.disabled:
		app.begin_hunt_power_lock(selected_mode, count)


func _input(event: InputEvent) -> void:
	if not locked:
		return
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventGesture or event.is_action("ui_cancel") or event.is_action("ui_accept"):
		get_viewport().set_input_as_handled()
	if not app.application_active:
		cancel_drag()
		return
	if event is InputEventScreenTouch:
		_press(event.index, event.position, event.pressed, event.canceled)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_press(-1, event.position, event.pressed, event.canceled)
	elif event is InputEventMouseMotion:
		_drag(-1, event.position)


func _press(pointer: int, at: Vector2, down: bool, cancelled: bool) -> void:
	if down:
		var handle_hit := _handle.get_global_rect().grow(6.0 * _surface.scale.x)
		if _pointer == NoPointer and not cancelled and handle_hit.has_point(at):
			_pointer = pointer
			_drag_start = at.x
		return
	if pointer != _pointer:
		return
	if not cancelled:
		_drag(pointer, at)
	var complete := not cancelled and _progress >= .98
	cancel_drag()
	if complete:
		app.unlock_hunt_power_lock()


func _drag(pointer: int, at: Vector2) -> void:
	if pointer != _pointer:
		return
	var track_hit := _track.get_global_rect().grow(20.0 * _surface.scale.x)
	if at.y < track_hit.position.y or at.y > track_hit.end.y:
		cancel_drag()
		return
	_update_handle((at.x - _drag_start) / (_handle_travel() * _surface.scale.x))


func _handle_travel() -> float:
	return TrackSize.x - 2.0 * HandleInset - HandleSize


func _update_handle(value: float) -> void:
	_progress = clampf(value, 0.0, 1.0)
	_handle.position.x = HandleInset + _handle_travel() * _progress


func _texture(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = load(AssetPath + id + ".png")
	return _textures[id]


func _group(parent: Control, at: Vector2) -> Control:
	var node := Control.new()
	node.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(node)
	node.position = at
	return node


func _art(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.mouse_filter = MOUSE_FILTER_IGNORE
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.texture = texture
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size
	return node


func _label(parent: Control, copy: String, rect: Rect2, font_size: int, color: Color, centered := false) -> Label:
	var node := Label.new()
	node.text = copy
	node.mouse_filter = MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centered:
		node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size
	return node


func _button(parent: Control, id: String, rect: Rect2, action: Callable) -> Button:
	var node := LockButton.new()
	node.name = id
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		node.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size
	node.pressed.connect(action)
	return node


func _style(fill: Color, edge: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style


func _panel(parent: Control, rect: Rect2, fill: Color, edge: Color, radius: int) -> Panel:
	var node := Panel.new()
	node.mouse_filter = MOUSE_FILTER_IGNORE
	node.add_theme_stylebox_override("panel", _style(fill, edge, radius))
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size
	return node

func _gradient_panel(parent: Control, rect: Rect2, colors: PackedColorArray, offsets: PackedFloat32Array, edge: Color, radius: int) -> Panel:
	var wrapper := _panel(parent, rect, Color.TRANSPARENT, Color.TRANSPARENT, radius)
	var mask := _panel(wrapper, Rect2(Vector2.ZERO, rect.size), Color.WHITE, Color.TRANSPARENT, radius)
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var texture := GradientTexture2D.new()
	texture.gradient = Gradient.new()
	texture.gradient.colors = colors
	texture.gradient.offsets = offsets
	texture.fill_from = Vector2(.5, 0)
	texture.fill_to = Vector2(.5, 1)
	var fill := _art(mask, texture, Rect2(Vector2.ZERO, rect.size))
	fill.stretch_mode = TextureRect.STRETCH_SCALE
	_panel(wrapper, Rect2(Vector2.ZERO, rect.size), Color.TRANSPARENT, edge, radius)
	return wrapper
