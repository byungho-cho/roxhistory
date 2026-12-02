extends Control

signal exited

const Squad := preload("res://scripts/hunt_duel_local_squad.gd")
const HuntAudio := preload("res://scripts/hunt_audio.gd")
const PreyArt := preload("res://scripts/hunt_production_prey_effects.gd")
const MotionView := preload("res://scripts/motion_lab_view.gd")
const SCENARIOS := {"ChargeUram": "우람 돌진", "ChargeAlly": "다른 아군 돌진", "ChargeBoth": "동시 돌진"}
const SEATS := [Vector2(405, 205), Vector2(450, 279), Vector2(402, 346),
	Vector2(497, 270), Vector2(503, 302), Vector2(494, 252)]

var app: Node
var view := MotionView.new()
var field := Control.new()
var battle: Squad
var active := false
var attack_at := INF
var pending_hits := 0
var preset := -1


func _ready() -> void:
	name = "UramSquadParryLab"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(view)
	view.setup(app, "uram", field, SCENARIOS, {}, _select_scenario, _exit)
	view.select_initial("")


func _select_scenario(key: String) -> void:
	_reset(SCENARIOS.keys().find(key))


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
	view.background.modulate = Color.WHITE
	view.set_action_status("돌진 상황 선택")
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
		view.set_action_status("3SP 버튼으로 패링" if preset != 1 else "돌진 목표는 한결")
	battle._draw_pose(0.0)
	view.update_nameplate(battle.units[1].feet)


func _process(delta: float) -> void:
	if not active or (is_instance_valid(app) and not app.application_active):
		return
	battle.tick(delta * view.speed, false)
	if battle.elapsed >= attack_at:
		attack_at = INF
		battle._begin(1, "attack", 3)
		for unit in battle.units:
			unit.next = INF
	view.background.modulate = Color.WHITE.lerp(Color.BLACK, Squad.DRILL_DIM if battle.drill_focus_attacker >= 0 else 0.0)
	view.update_nameplate(battle.units[1].feet)
	while pending_hits < battle.hits.size():
		var hit := battle.hits[pending_hits]
		pending_hits += 1
		if hit["result"] == "parried":
			view.set_action_status("패링 성공")


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_exit()
		get_viewport().set_input_as_handled()


func _exit() -> void:
	exited.emit()
