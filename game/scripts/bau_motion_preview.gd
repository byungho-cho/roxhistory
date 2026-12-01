extends Control
## Preview of the existing Bau character footage. Not a combat simulator.
signal exited

const IDLE = preload("res://assets/ui/hero-level-up/valley/bau-levelup-idle.ogv")
const ACTION = preload("res://assets/ui/hero-level-up/valley/bau-action.ogv")
const POST_ACTION = preload("res://assets/ui/hero-level-up/valley/bau-levelup-post-touch-idle.ogv")
const POSTER = preload("res://assets/ui/hero-level-up/valley/bau-start.png")
var app: Node
var video: VideoStreamPlayer
var title: Label
var closing := false

func _ready() -> void:
	name = "BauMotionPreview"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var background := ColorRect.new()
	background.color = Color("141f24")
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + edge, 16)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	margin.add_child(stack)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	stack.add_child(tabs)
	_button(tabs, "MotionSelect_gahui", "가희", _open_gahui)
	_button(tabs, "MotionSelect_bau", "바우", func(): pass).disabled = true
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(spacer)
	_button(tabs, "MotionLabClose", "닫기", _close)
	title = Label.new()
	title.text = "바우 · 기존 캐릭터 영상"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(title)
	var show_area := AspectRatioContainer.new()
	show_area.ratio = float(POSTER.get_width()) / float(POSTER.get_height())
	show_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(show_area)
	var layer := Control.new()
	show_area.add_child(layer)
	var poster := TextureRect.new()
	poster.texture = POSTER
	poster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	poster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	poster.mouse_filter = MOUSE_FILTER_IGNORE
	layer.add_child(poster)
	poster.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	video = VideoStreamPlayer.new()
	video.expand = true
	video.mouse_filter = MOUSE_FILTER_IGNORE
	layer.add_child(video)
	video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	video.finished.connect(_on_finished)
	var choices := HBoxContainer.new()
	choices.alignment = BoxContainer.ALIGNMENT_CENTER
	choices.add_theme_constant_override("separation", 12)
	stack.add_child(choices)
	_button(choices, "BauIdle", "대기", _play.bind(IDLE, true))
	_button(choices, "BauAction", "캐릭터 액션", _play.bind(ACTION, false))
	var note := Label.new()
	note.text = "레벨업 화면 영상 미리보기 · 전투 모션 미연결"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(note)
	_play(IDLE, true)

func _button(parent: Control, id: String, value: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = id
	button.text = value
	button.custom_minimum_size = Vector2(78, 38)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _play(stream: VideoStream, repeat: bool) -> void:
	video.stop()
	video.stream = stream
	video.loop = repeat
	video.play()

func _on_finished() -> void:
	_play(POST_ACTION, true)

func _open_gahui() -> void:
	if is_instance_valid(app):
		app.call_deferred("select_motion_lab_ally", "gahui")

func _close() -> void:
	if closing:
		return
	closing = true
	video.stop()
	exited.emit()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()