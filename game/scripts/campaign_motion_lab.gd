extends Control
## Lab-only adapter around the production combat implementation; no campaign tuning.
signal exited
const Squad := preload("res://scripts/hunt_duel_local_squad.gd")
const Catalog := preload("res://scripts/hunt_chapter_one_catalog.gd")
const MotionView := preload("res://scripts/motion_lab_view.gd")
const HuntAudio := preload("res://scripts/hunt_audio.gd")
const PreyArt := preload("res://scripts/hunt_production_prey_effects.gd")
# A single-target lab has no second ally to peel for. Select its declared
# training target while retaining the production taunt timing/mark/damage resolver.
class SoloPreview extends Squad:
	func _taunt_target_for_uram() -> int:
		return 3 if units.size() > 3 and units[3].hp > 0 else -1

const ACTIONS := {"idle":"대기", "walk":"걷기", "run":"달리기", "attack":"기본 공격", "hit":"피격", "skill":"일반 스킬", "chain":"궁극기", "death":"사망"}
var app: Node
var hero := "hangyeol"
var view := MotionView.new()
var field := Control.new()
var battle: Squad
var sound: HuntAudio
var slot := 0
var motion := "idle"
var age := 0.0
var parry_at := INF
var durations := {}

func _ready() -> void:
	name = "CampaignMotionLab"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	slot = Squad.HEROES.find(hero)
	var actions := ACTIONS.duplicate()
	if hero == "uram":
		actions.chain = "패링 성공"
		actions.parry_fail = "패링 실패"
	for key in actions: durations[key] = 3.0 if key not in ["skill","chain"] else (21.0 if hero == "uram" and key == "skill" else 7.0)
	add_child(view)
	view.setup(app, hero, field, actions, durations, _play, _exit)
	view.select_initial("idle")

func stop_preview_audio() -> void:
	if is_instance_valid(sound):
		sound.update(false, false)
		for player in sound.pool: player.stop()
		sound.han_attack.stop()

func _reset() -> void:
	stop_preview_audio()
	if is_instance_valid(battle):
		field.remove_child(battle)
		battle.free()
	battle = SoloPreview.new()
	var row := Catalog.encounter(10)
	row.party = ["han","uram","saebom"]
	row.opening_party = row.party.duplicate()
	row.story_join = []
	row.prey = ["forest"]
	row.first_visit = false
	row.free_replay = true
	battle.configure_story_encounter(row)
	field.add_child(battle)
	sound = HuntAudio.new()
	battle.add_child(sound)
	sound.update(not is_instance_valid(app) or bool(app.settings.get_value("app","sound",true)),false)
	battle.wildlife_audio = sound.wildlife
	battle.story_contact_audio.connect(sound.cue)
	battle.setup(Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),1.15,Callable(),Callable(),Callable(),Callable(),Callable(),true)
	battle.setup_chapter_charge_fx(PreyArt.new().ring_band)
	battle.story_entry_done = true
	battle.story_first_charge_resolved = true
	battle.han_entry_draw_at = INF
	battle.hud_parent.hide()
	for i in battle.units.size():
		var unit: Dictionary = battle.units[i]
		unit.next = INF
		unit.hp = int(unit.max_hp) if i in [slot,3] else 0
		unit.story_dormant = i not in [slot,3]
		unit.actor.preview.visible = i in [slot,3]
		unit.ring.visible = i in [slot,3]
	battle.units[slot].feet = Vector2(392,310)
	battle.units[slot].approved_drawn = true
	battle.units[3].feet = Vector2(392 + battle._gap(slot),292)
	# Disposable target survives the demonstration; damage still uses production rules.
	battle.units[3].hp = 10000
	battle.units[3].max_hp = 10000
	battle._draw_pose(0.0)

func _play(key: String) -> void:
	_reset()
	motion = key
	age = 0.0
	parry_at = INF
	var caster: Dictionary = battle.units[slot]
	caster.sp = 3.0
	if hero == "uram" and key == "chain":
		battle._begin(3,"attack",slot)
		parry_at = maxf(0.0, float(battle.units[3].contact) - .20)
	elif hero == "uram" and key == "parry_fail":
		battle._request("chain",slot)
	elif key in ["skill","chain"]:
		battle._request(key,slot)
	elif key == "heavy":
		if hero == "saebom":
			caster.charge_recoil_at = battle.elapsed
		battle._play(caster,"hit")
	elif key == "death":
		caster.hp = 0
		battle._play(caster,"death")
	else:
		if key == "attack": battle._begin(slot,key,3)
		else: battle._play(caster,key)
	battle._draw_pose(0.0)
	view.update_nameplate(caster.feet)

func _process(delta: float) -> void:
	if not is_instance_valid(battle): return
	var running: bool = not is_instance_valid(app) or app.application_active
	var audible: bool = not is_instance_valid(app) or bool(app.settings.get_value("app","sound",true))
	sound.update(running and audible,false)
	if not running: return
	var held: Vector2 = battle.units[slot].feet
	var dt := delta * view.speed
	age += dt
	if motion == "death":
		battle.elapsed += dt
		battle.units[slot].age += dt
		battle._draw_pose(dt)
	else:
		battle.tick(dt,false)
	if age >= parry_at:
		parry_at = INF
		battle._request("chain",slot)
	if view.fixed_path and motion in ["walk","run"]:
		battle.units[slot].feet = held
		battle._draw_pose(0.0)
	for unit in battle.units: unit.next = INF
	battle.hud_parent.hide()
	var caster: Dictionary = battle.units[slot]
	view.update_nameplate(caster.feet)
	if hero == "saebom" and motion == "chain":
		view.set_action_status("아군 강화 · 자신 포함 · 5초" if float(caster.rally) > battle.elapsed else "강화 종료")
	elif hero == "uram" and motion == "skill":
		var left := maxf(0.0,float(battle.units[3].get("uram_taunted_until",0.0))-battle.elapsed)
		view.set_action_status("도발 · %.1f초" % left if left > 0.0 else "도발 대기/종료")
	elif hero == "uram" and motion in ["chain","parry_fail"]:
		for hit in battle.hits:
			if hit.get("result") == "parried": view.set_action_status("패링 성공")
	view.background.self_modulate = Color.WHITE.lerp(Color.BLACK,battle.campaign_cast_dim())

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_exit()
		get_viewport().set_input_as_handled()

func _exit() -> void:
	stop_preview_audio()
	exited.emit()
