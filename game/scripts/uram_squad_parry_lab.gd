extends Control

signal exited

const Squad := preload("res://scripts/hunt_duel_local_squad.gd")
const HuntAudio := preload("res://scripts/hunt_audio.gd")
const PreyArt := preload("res://scripts/hunt_production_prey_effects.gd")
const Ground := preload("res://assets/ui/hunting-formation/clearing-dirt.png")
const ViewportLayout := preload("res://scripts/viewport_layout.gd")
const Roster := preload("res://scripts/motion_lab_roster.gd")
const CANVAS := Vector2(960, 540)
const SEATS := [Vector2(405, 205), Vector2(450, 279), Vector2(402, 346),
	Vector2(497, 270), Vector2(503, 302), Vector2(494, 252)]

var app: Node
var field := Control.new()
var ground := TextureRect.new()
var status: Label
var battle: Squad
var active := false
var attack_at := INF
var pending_hits := 0
var preset := -1


func _ready() -> void:
	name = "UramSquadParryLab"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	ground.texture = Ground
	ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ground.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ground)
	field.size = CANVAS
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(field)
	_button("닫기", "UramLabClose", Rect2(18, 16, 66, 42), _exit)
	_button("우람에게 돌진", "ChargeUram", Rect2(502, 16, 140, 42), _reset.bind(0))
	_button("다른 아군에게 돌진", "ChargeAlly", Rect2(650, 16, 160, 42), _reset.bind(1))
	_button("동시 돌진", "ChargeBoth", Rect2(818, 16, 124, 42), _reset.bind(2))
	var title := _label("우람 3대3 패링", Rect2(100, 16, 280, 42), 23)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if is_instance_valid(app):
		Roster.add_to(field, app, "uram")
	status = _label("", Rect2(170, 75, 620, 36), 20)
	resized.connect(_layout)
	_layout()
	_reset(-1)


func _button(caption: String, key: String, bounds: Rect2, action: Callable) -> void:
	var button := DemoButton.new()
	button.name = key
	button.text = caption
	button.position = bounds.position
	button.size = bounds.size
	button.z_index = 620
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_stylebox_override("normal", DemoArt.button_style(false))
	button.add_theme_stylebox_override("hover", DemoArt.button_style(true))
	button.add_theme_stylebox_override("pressed", DemoArt.button_style(true))
	button.pressed.connect(action)
	field.add_child(button)


func _label(caption: String, bounds: Rect2, font_size: int) -> Label:
	var label := Label.new()
	label.text = caption
	label.position = bounds.position
	label.size = bounds.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("fff0cd"))
	label.add_theme_color_override("font_outline_color", Color("24180d"))
	label.add_theme_constant_override("outline_size", 5)
	label.z_index = 620
	field.add_child(label)
	return label


func _layout() -> void:
	var bounds := ViewportLayout.content_rect(size)
	var fit := minf(bounds.size.x / CANVAS.x, bounds.size.y / CANVAS.y)
	field.scale = Vector2.ONE * fit
	field.position = bounds.position + (bounds.size - CANVAS * fit) * .5


func _reset(selection: int) -> void:
	if is_instance_valid(battle):
		battle.hide()
		field.remove_child(battle)
		battle.queue_free()
	battle = Squad.new()
	battle.parry_drill = true
	var audio := HuntAudio.new()
	battle.add_child(audio)
	battle.wildlife_audio = audio.wildlife
	battle.story_contact_audio.connect(audio.cue)
	field.add_child(battle)
	battle.setup(Callable(), Callable(), Callable(), Callable(), Callable(), Callable(), Callable(),
		Callable(), Callable(), 1.15, Callable(), Callable(), Callable(), Callable(), Callable(), true)
	battle.setup_chapter_charge_fx(PreyArt.new().ring_band)
	for i in SEATS.size():
		battle.units[i].feet = SEATS[i]
		battle.units[i].next = INF
	battle.units[1].sp = 3.0
	active = selection >= 0
	preset = selection
	pending_hits = 0
	attack_at = INF
	ground.modulate = Color.WHITE
	status.text = "돌진 상황을 선택하세요."
	if active:
		var audible := bool(app.settings.get_value("app", "sound", true)) if is_instance_valid(app) else true
		audio.update(audible, false)
		if preset == 1:
			battle.units[4].feet = SEATS[0] + Vector2(49, 3)
		battle._begin(4, "skill", 0 if preset == 1 else 1)
		if preset == 2:
			battle._begin(5, "skill", 1)
		var first_contact := float(battle.units[4].contact)
		if preset == 2:
			first_contact = minf(first_contact, float(battle.units[5].contact))
		attack_at = maxf(0.0, first_contact - .78)
		status.text = "우람의 3SP 버튼을 눌러 패링하세요." if preset != 1 else "돌진 목표는 한결입니다."
	battle._draw_pose(0.0)


func _process(delta: float) -> void:
	if not active:
		return
	battle.tick(delta, false)
	if battle.elapsed >= attack_at:
		attack_at = INF
		battle._begin(1, "attack", 3)
		for unit in battle.units:
			unit.next = INF
	ground.modulate = Color.WHITE.lerp(Color.BLACK, Squad.DRILL_DIM if battle.drill_focus_attacker >= 0 else 0.0)
	while pending_hits < battle.hits.size():
		var hit := battle.hits[pending_hits]
		pending_hits += 1
		if hit["result"] == "parried":
			status.text = "패링 성공"


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_exit()
		get_viewport().set_input_as_handled()


func _exit() -> void:
	exited.emit()
