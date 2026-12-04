extends RefCounted

const DURATION := 3281 / 24.0
const HOLD_SECONDS := .35
const FIRST_FOOTER_HEIGHT := 60.0
# Whole-caption time, narration boundary, and displayed character count.
# Only longer captions can add reading time to the approved master.
const LONG_CAPTIONS := [
	Vector3(12.50, 16.78, 34), Vector3(20.00, 22.22, 39),
	Vector3(27.50, 30.875, 33), Vector3(33.60, 36.29, 40),
	Vector3(38.00, 41.25, 37), Vector3(44.00, 46.08, 39),
	Vector3(48.00, 50.79, 35), Vector3(60.00, 64.30, 55),
	Vector3(65.50, 69.08, 34), Vector3(78.68, 81.25, 33),
	Vector3(84.03, 87.23, 46), Vector3(107.73, 113.46, 46),
	Vector3(113.77, 118.93, 32), Vector3(119.29, 123.16, 30),
	Vector3(123.28, 128.10, 35),
]

signal completed

var video: VideoStreamPlayer
var skip: DemoButton
var fast: HoldArea
var hint: Label
var hint_claim: Callable
var hint_time := 0.0
var motion_enabled: bool
var visual_age := 0.0
var caption_index := 0
var reading_left := 0.0
var pressed_time := 0.0
var suspended := false
var ended := false


class HoldArea extends Control:
	signal released
	const NONE := -2
	const MOUSE := -1
	var pointer := NONE
	var enabled := false
	var arrows: Control

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if enabled and event.pressed and not event.canceled and pointer == NONE:
				pointer = event.index
			accept_event()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if enabled and event.pressed and pointer == NONE:
				pointer = MOUSE
			accept_event()

	func _input(event: InputEvent) -> void:
		if pointer == NONE:
			return
		if event is InputEventScreenTouch and event.index == pointer and (event.canceled or not event.pressed):
			clear_hold()
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and pointer == MOUSE and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			clear_hold()
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenDrag and event.index == pointer:
			var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * (event as InputEventScreenDrag).position
			if not Rect2(Vector2.ZERO, size).has_point(local):
				clear_hold()
		elif event is InputEventMouseMotion and pointer == MOUSE and event.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:
			clear_hold()

	func _notification(what: int) -> void:
		if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
			clear_hold()

	func clear_hold() -> void:
		var was_pressed := pointer != NONE
		pointer = NONE
		if was_pressed:
			released.emit()


func _init(video_player: VideoStreamPlayer, app: Node) -> void:
	video = video_player
	motion_enabled = not app.reduced_ui_motion()
	hint_claim = app.claim_chapter_record_hold_hint
	video.finished.connect(_on_video_finished)


func add_controls(parent: Control, app: Node, skip_action: Callable, left: Rect2, right: Rect2,
		forward_icon: Texture2D = null) -> void:
	skip = app.button(parent, "건너뛰기", skip_action)
	skip.name = "ChapterRecordSkip"
	skip.custom_minimum_size = Vector2.ZERO
	skip.position = left.position
	skip.size = left.size
	skip.set_process(false)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		skip.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		skip.add_theme_color_override(state, Color(1.0, 1.0, 1.0, .78))
	skip.add_theme_font_size_override("font_size", 23)
	fast = HoldArea.new()
	fast.name = "ChapterRecordFastForward"
	fast.tooltip_text = "길게 눌러 2배속"
	fast.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(fast)
	fast.position = right.position
	fast.size = right.size
	if forward_icon != null:
		fast.arrows = Control.new()
		fast.arrows.name = "FastForwardIcon"
		fast.arrows.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fast.add_child(fast.arrows)
		var icon_size := forward_icon.get_size()
		var step := icon_size.x * .62
		var origin := (right.size - Vector2(icon_size.x + step, icon_size.y)) * .5
		for i in 2:
			app.picture(fast.arrows, forward_icon, Rect2(origin + Vector2(step * i, 0), icon_size))
	else:
		var label: Label = app.label(fast, ">>", 35, Color("ecd09b"))
		label.size = right.size
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		fast.arrows = label
	fast.arrows.modulate.a = .76
	fast.released.connect(_release_fast)
	hint = app.label(parent, "길게 눌러 2배속", 16, Color("ecd09b"))
	hint.position = right.position - Vector2(194, 0)
	hint.size = Vector2(194, right.size.y)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.hide()


func layout_first(parent: Control, safe: Vector2) -> void:
	var footer := parent.size.y - safe.y - FIRST_FOOTER_HEIGHT
	skip.position = Vector2(safe.x, footer)
	fast.position = Vector2(parent.size.x - safe.x - fast.size.x, footer)
	hint.position = fast.position - Vector2(hint.size.x, 0)


func set_suspended(blocked: bool) -> void:
	if suspended == blocked:
		return
	suspended = blocked
	if blocked:
		fast.clear_hold()
	fast.enabled = not suspended and not ended and video.is_playing()
	_sync_player()


func tick(delta: float, presentable := true) -> void:
	fast.enabled = presentable and not suspended and not ended and video.is_playing()
	if not fast.enabled:
		return
	if hint_claim.is_valid():
		if hint_claim.call():
			hint_time = 3.5
		hint_claim = Callable()
	hint_time = maxf(0.0, hint_time - delta)
	hint.visible = hint_time > 0.0
	if fast.pointer != HoldArea.NONE:
		pressed_time += delta
		if pressed_time >= HOLD_SECONDS and video.speed_scale == 1.0:
			reading_left = 0.0
			video.speed_scale = 2.0
			_sync_player()
	visual_age += delta
	fast.arrows.position.y = sin(TAU * visual_age / 1.25) * 2.5 if motion_enabled else 0.0
	fast.arrows.modulate.a = 1.0 if video.speed_scale == 2.0 else .76
	if reading_left > 0.0:
		reading_left = maxf(0.0, reading_left - delta)
		_sync_player()
		return
	while caption_index < LONG_CAPTIONS.size() and video.stream_position >= LONG_CAPTIONS[caption_index].y:
		var cue: Vector3 = LONG_CAPTIONS[caption_index]
		caption_index += 1
		if video.speed_scale == 1.0 and video.stream_position < cue.y + .16:
			var available := cue.y - cue.x
			reading_left = clampf(.4 + cue.z / 14.0 - available, 0.0, 1.15)
			if reading_left > 0.0:
				_sync_player()
				return


func _release_fast() -> void:
	pressed_time = 0.0
	video.speed_scale = 1.0


func _sync_player() -> void:
	video.paused = suspended or ended or reading_left > 0.0


func _on_video_finished() -> void:
	if ended:
		return
	ended = true
	fast.clear_hold()
	fast.enabled = false
	_sync_player()
	completed.emit()
