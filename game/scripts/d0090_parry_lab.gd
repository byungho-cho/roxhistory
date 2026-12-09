extends Control
signal exited
const Battle := preload("res://scripts/d0090_parry_battle.gd")
const Catalog := preload("res://scripts/hunt_chapter_one_catalog.gd")
const Growth := preload("res://scripts/hero_growth.gd")
const View := preload("res://scripts/parry_test_view.gd")
const Audio := preload("res://scripts/d0108_parry_lab_audio.gd")
const PreyArt := preload("res://scripts/hunt_production_prey_effects.gd")
var app: Node
var battle: Battle
var view := View.new()
var field := Control.new()
var audio: Audio
var production_layout := {}
var battle_speed := 1.0
var speed_button: Button

func _ready() -> void:
	var entry_started := Time.get_ticks_usec()
	name = "D0090ParryLab"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(view)
	view.setup(app,field,func(): exited.emit())
	view.background.texture = preload("res://assets/ui/hunting-formation/clearing-meadow-wide.png")
	var restart := view._art_button(view._canvas,"RestartParryLab","다시 시작",View.BACK,Vector2(190,56),22,View.WHITE,restart_battle)
	restart.position = Vector2(1170,30)
	speed_button=view._art_button(view._canvas,"ParryLabSpeed","1X",View.BACK,Vector2(100,56),22,View.WHITE,_toggle_speed)
	speed_button.position=Vector2(1040,30)
	production_layout = _capture_production_layout()
	var layout_done := Time.get_ticks_usec()
	restart_battle()
	print("LAB_ENTRY ",JSON.stringify({"layout_ms":(layout_done-entry_started)/1000.0,"total_ms":(Time.get_ticks_usec()-entry_started)/1000.0}))

func stop_preview_audio() -> void:
	if audio == null: return
	audio.update(false,false)
	for player in audio.pool: player.stop()
	audio.han_attack.stop()
	audio.stop_lab_sounds()

func restart_battle() -> void:
	stop_preview_audio()
	if is_instance_valid(battle):
		field.remove_child(battle)
		battle.free()
	battle = Battle.new()
	battle.set_meta("laboratory_reuse_grip",true)
	var row := Catalog.encounter(5)
	row.first_visit = false
	row.opening_party = row.party.duplicate()
	row.story_join = []
	# This disposable fixture has no deadline. The catalog/campaign stays at 60s.
	row.seconds = INF
	battle.configure_story_encounter(row)
	battle.battlefield_angles = production_layout.angles
	battle.story_team_forward = production_layout.forward
	battle.story_allied_placement = PackedVector2Array(production_layout.allies)
	battle.story_enemy_placement = PackedVector2Array(production_layout.enemies)
	battle.pc_prepared_actor_scales = PackedFloat32Array(production_layout.scales)
	battle.pc_prepared_body_heights = PackedFloat32Array(production_layout.heights)
	battle.neutral_actor_frame = production_layout.frame
	battle.campaign_walk_speed = production_layout.walk_speed
	for i in 3:
		var level: int = Growth.read(app.model.state,Growth.HEROES[i]).level
		battle.story_party_stats.append(Growth.stats_at(Growth.HEROES[i],level))
		battle.story_allied_growth[i] = Growth.secondary_effect_multiplier(level)
	field.add_child(battle)
	battle.setup(Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),1.15,Callable(),Callable(),Callable(),Callable(),Callable(),true)
	battle.setup_chapter_charge_fx(PreyArt.new().ring_band)
	battle.install_lab_rules()
	audio = Audio.new()
	battle.add_child(audio)
	battle.wildlife_audio = audio.wildlife
	battle.story_contact_audio.connect(audio.cue)

func _process(delta: float) -> void:
	if battle == null: return
	var active := is_instance_valid(app) and bool(app.application_active)
	audio.update(active and bool(app.settings.get_value("app","sound",true)),false)
	if not active: return
	battle.hud_sound_enabled=audio.enabled and not audio.paused
	battle.hud_charge_rate=battle_speed*Engine.time_scale
	if not battle.ended: battle.tick(delta*battle_speed,false)

func _toggle_speed()->void:
	battle_speed=2.0 if battle_speed==1.0 else 1.0
	speed_button.text="2X" if battle_speed==2.0 else "1X"
	if is_instance_valid(battle):
		battle.hud_charge_rate=battle_speed*Engine.time_scale
		battle._sync_skill_huds(0.)

func _capture_production_layout() -> Dictionary:
	if not OS.has_feature("windows"):
		return preload("res://scripts/d0090_mobile_layout.gd").capture(app.model.state)
	# Read the actual preparation camera/placement without starting a battle or
	# persisting a formation. Cache this read-only snapshot for laboratory restarts.
	var previous_stage: int = app.hunt_stage
	var previous_prey: String = app.hunt_prey_id
	app.hunt_stage = Catalog.route_id(5)
	app.hunt_prey_id = "juvenile"
	# A layout probe must never construct the user's selected Gahui/Bau party.
	# The parry fixture always uses Han/Uram/Saebom. This read-only temporary view
	# is synchronous and does not commit or alter saved recruitment/formation.
	var party_key:=preload("res://scripts/hunt_formation_policy.gd").SAVE_KEY
	var had_party:bool=app.model.state.has(party_key)
	var previous_party:Variant=app.model.state.get(party_key)
	app.model.state[party_key]=["han","uram","saebom"]
	var screen = load("res://scripts/deer_hunt_screen.gd").new()
	screen.app = app
	screen.size = Vector2(960,540)
	screen.hide()
	add_child(screen)
	if had_party:app.model.state[party_key]=previous_party
	else:app.model.state.erase(party_key)
	screen.set_process(false)
	app.hunt_stage = previous_stage
	app.hunt_prey_id = previous_prey
	var result := {"allies":[],"enemies":[],"scales":[],"heights":[],"angles":screen.battlefield_angles,"forward":Vector2.ZERO,"frame":1.0,"walk_speed":0.0}
	# Exactly the same scale/height hand-off used by start_combat().
	if screen.pc_hunt_frame_locked:
		for i in screen.hunters.size():
			result.scales.append(screen.hunters[i].scale.x)
			var rig: Skeleton3D = screen.prep_saebom_view.rig if i==2 and screen.prep_saebom_view!=null else null
			var height: float = screen.projected_body_height(screen.hunters[i],rig)
			result.heights.append(height)
		for foe in screen.chapter_prep_foes:
			result.scales.append(foe.scale.x)
			result.heights.append(screen.projected_body_height(foe))
	result.forward = screen.prep_global_projection.basis_xform(screen.PREP_ALLY_FORWARD)
	screen.combat_layout = true
	screen.running = true
	screen.update_camera(0.0)
	var to_canvas: Transform2D = screen.canvas.get_global_transform().affine_inverse()*screen.battlefield.get_global_transform()
	for actor in screen.hunters: result.allies.append(to_canvas*actor.position)
	for foe in screen.chapter_prep_foes: result.enemies.append(to_canvas*foe.position)
	result.frame = screen._resting_battlefield_zoom() if screen.pc_hunt_frame_locked else 1.0
	var zoom: float = screen.PREP_VIEW_ZOOM*(screen.PREP_PC_FRAME_ZOOM if screen.pc_hunt_frame_locked else 1.0)
	result.walk_speed = screen.FIRST_HUNT_WALK_SPEED*zoom/result.frame
	view.background.texture = screen.ground.texture
	if screen.ground.material != null: view.background.material = screen.ground.material.duplicate()
	remove_child(screen)
	screen.free()
	return result

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		stop_preview_audio()
		exited.emit()
		get_viewport().set_input_as_handled()
