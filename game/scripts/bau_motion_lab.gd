extends Control

signal exited

const Stage := preload("res://scripts/motion_lab_stage.gd")
var stage: Stage
const HuntAudio := preload("res://scripts/hunt_audio.gd")
const CombatModel := preload("res://assets/characters/bau-res069/Bau-Step-Brace-Parry.glb")
const TravelModel := preload("res://assets/characters/bau-res069/Bau-Basic-Stop.glb")
const ListenModel := preload("res://assets/characters/bau-res069/Bau-Basic-Listen.glb")
const CombatEffects := preload("res://scripts/bau_res069/lab_effects.gd")
const Tempo := preload("res://scripts/combat_action_tempo.gd")
const ApprovedV38 := preload("res://design_bau_v38/presentation.gd")
var approved: ApprovedV38
var legacy_stop := false
const Camera := preload("res://scripts/battlefield_camera.gd")
const MotionView := preload("res://scripts/motion_lab_view.gd")
const HuntArt := preload("res://scripts/hunt_match_art.gd")
const VIEW := Vector2(960, 540)
const CAMERA_AIM := Vector3(.53,.48,-.26)
const ACTOR_SCALE := .79
const STOP_START := 90.0/30.0 # First deceleration frame; preceding 3s is filming-only running.
const MOTIONS := {
	"Bau_Idle": ["대기", 84.0 / 30.0, 0.0],
	"Bau_Walk": ["걷기", 0.0, 1.4102*.93*.79],
	"Bau_Run": ["달리기", 0.0, 2.4759*1.39*.79],
	"Bau_08_Stop": ["감속·정지", 0.0, 0.0],
	"Bau_02_Listen": ["듣기", 0.0, 0.0],
	"Bau_09_Ready": ["전투 준비", 6.0, 0.0],
	"Bau_Planted_Idle_loop": ["전투 대기", 0.0, 0.0],
	"Bau_10_Basic_Ember": ["평타", 2.74, 0.0],
	"Bau_11_2SP_Crimson_Tiger": ["일반스킬", 3.50, 0.0],
	"Bau_12_3SP_Totem_Quake": ["궁극기", 6.20, 0.0],
	"Bau_13_Hit": ["일반 피격", 1.23333+.56, 0.0],
	"Bau_14_Heavy": ["큰 피격", 2.60+.69, 0.0],
	"Bau_Totem_Guard": ["방어", 2.10, 0.0],
	"Bau_Totem_Parry": ["불 오로라", 2.50, 0.0],
	"Bau_15_Knockdown": ["넉다운(일어서기)", 0.0, 0.0],
	"Bau_16_Stand": ["기상", 0.0, 0.0],
	"Bau_17_Death": ["사망", 0.0, 0.0],
}
const COMBAT_IDLE := "Bau_Planted_Idle_loop"

var one_on_one := false
var app: Node
var view := MotionView.new()
var field := Control.new()
var actor := Node3D.new()
var camera := Camera3D.new()
var render_viewport: SubViewport
var shadow := Node2D.new()
var animator: AnimationPlayer
var rig: Skeleton3D
var models := {}
var players := {}
var clip_names := {}
var model: Node3D
var effects: CombatEffects
var preview_audio := HuntAudio.new()
var durations := {}
var stop_route: Array
var motion := ""
var elapsed := 0.0
var ready_lead := 0.0
var ready_origin := Vector3.ZERO
var stance_origin := Vector3.ZERO


func _ready() -> void:
	name = "BauMotionLab"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_setup_actor()
	stop_route = JSON.parse_string(FileAccess.get_file_as_string("res://data/bau-res069-stop.json")).travel
	var actions := {}
	for clip: String in MOTIONS:
		if players.has(clip) and clip not in ["Bau_02_Listen",COMBAT_IDLE,"Bau_Totem_Guard","Bau_Totem_Parry","Bau_16_Stand"]:
			actions[clip] = MOTIONS[clip][0]
			var duration := float(MOTIONS[clip][1])
			durations[clip] = duration if duration > 0.0 else players[clip].get_animation(clip_names[clip]).length
	var sequence := durations.duplicate()
	for clip in players:
		if not durations.has(clip): durations[clip] = players[clip].get_animation(clip_names[clip]).length
	durations["Bau_08_Stop"] = maxf(.01,float(durations["Bau_08_Stop"])-STOP_START)
	sequence["Bau_08_Stop"] = durations["Bau_08_Stop"]
	add_child(view)
	view.setup(app, "bau", field, actions, sequence, _play, func(): exited.emit())
	effects.one_on_one = one_on_one
	effects.configure(actor, camera, field, view.background)
	add_child(preview_audio)
	effects.contact_audio.connect(preview_audio.cue)
	if one_on_one:
		Stage.align_camera(camera)
		effects.common_stage = true
		stage = Stage.new()
		stage.setup(field)
		for prey in effects.targets: Stage.hide_meshes(prey)
	view.select_initial("Bau_Idle")
	approved = ApprovedV38.new()
	field.add_child(approved)
	approved.configure(self)
	approved.begin(motion,"",approved.gait.snapshot(),actor.position)
	durations["Bau_Walk"] = 1.8
	durations["Bau_10_Basic_Ember"] = 1.8
	durations["Bau_11_2SP_Crimson_Tiger"] = 3.0
	view._durations["Bau_Walk"] = 1.8
	view._durations["Bau_10_Basic_Ember"] = 1.8
	view._durations["Bau_11_2SP_Crimson_Tiger"] = 3.0
	durations[ApprovedV38.ULTIMATE]=3.0
	for clip in [ApprovedV38.BASIC,ApprovedV38.SKILL,ApprovedV38.ULTIMATE]:
		var key:String={ApprovedV38.BASIC:"attack",ApprovedV38.SKILL:"skill",ApprovedV38.ULTIMATE:"chain"}[clip]
		view._durations[clip]=(1.8 if clip==ApprovedV38.BASIC else 3.0)/Tempo.rate("bau",key)


func _setup_actor() -> void:
	var viewport := SubViewport.new()
	render_viewport = viewport
	effects = CombatEffects.new()
	viewport.size = Vector2i(VIEW)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	field.add_child(shadow)
	field.add_child(effects.under)
	shadow.scale = Vector2(1.0, .4)
	shadow.draw.connect(func(): shadow.draw_circle(Vector2.ZERO, 28.0, Color(.19, .13, .07, .25), true, -1.0, true))
	HuntArt.picture(field, viewport.get_texture(), Rect2(Vector2.ZERO, VIEW))
	field.add_child(effects)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("fffaf2")
	environment.environment.ambient_light_energy = .60
	viewport.add_child(environment)
	for spec: Array in [[Vector3(-48, -35, 0), .64], [Vector3(-32, 135, 0), .33]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = spec[0]
		light.light_energy = spec[1]
		viewport.add_child(light)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = 9.5
	viewport.add_child(camera)
	Camera.orbit(camera,CAMERA_AIM,10.0)
	camera.current = true
	viewport.add_child(actor)
	actor.rotation.y = deg_to_rad(126.6)
	actor.scale = Vector3.ONE * ACTOR_SCALE
	for scene: PackedScene in [CombatModel, ListenModel, TravelModel]:
		var source := scene.instantiate() as Node3D
		actor.add_child(source)
		source.position.y = .95248
		source.hide()
		var player := source.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for imported in player.get_animation_list():
			var clip := COMBAT_IDLE if imported == "Bau_Planted_Idle" else String(imported)
			models[clip] = source
			players[clip] = player
			clip_names[clip] = imported


func _play(clip: String) -> void:
	var previous_motion := motion
	legacy_stop = clip == "Bau_08_Stop" and previous_motion in ["Bau_Run","Bau_09_Ready"]
	var use_approved := approved != null and approved.handles(clip) and not legacy_stop
	var at := actor.position
	var before := approved.gait.snapshot() if approved != null else {}
	var natural_finish := clip in [COMBAT_IDLE,"Bau_Idle"] and ((previous_motion==ApprovedV38.BASIC and elapsed>=1.8) or (previous_motion in [ApprovedV38.SKILL,ApprovedV38.ULTIMATE] and elapsed>=3.0))
	if approved != null and not use_approved: approved.cancel()
	if use_approved:
		for player in preview_audio.pool: player.stop()
		preview_audio.han_attack.stop()
	ready_lead = float(durations.get("Bau_08_Stop",0.0)) if clip=="Bau_09_Ready" and motion in ["Bau_Walk","Bau_Run"] else 0.0
	ready_origin = actor.position if clip=="Bau_09_Ready" else Vector3.ZERO
	stance_origin = Vector3.ZERO
	actor.position = ready_origin
	if use_approved:
		actor.position = at
		stance_origin = at
	if not use_approved or one_on_one:
		(Stage.align_camera(camera) if one_on_one else Camera.orbit(camera,CAMERA_AIM,10.0))
	shadow.position = camera.unproject_position(actor.position)
	view.update_nameplate(shadow.position)
	_start_clip(clip)
	if use_approved:
		effects.clear()
		approved.begin(clip, previous_motion, before, actor.position,natural_finish)
	else: effects.begin(clip, rig)


func _start_clip(clip: String) -> void:
	motion = clip
	elapsed = 0.0
	_set_pose(clip,0.0)


func _set_pose(clip: String, phase: float) -> void:
	var visual_clip := "Bau_Idle" if clip in [COMBAT_IDLE,"Bau_10_Basic_Ember","Bau_11_2SP_Crimson_Tiger"] else clip
	var imported: String = clip_names[visual_clip]
	if animator == null or animator.assigned_animation != imported:
		if is_instance_valid(model): model.hide()
		model = models[visual_clip]
		model.show()
		rig = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		animator = players[visual_clip]
		animator.stop()
		rig.reset_bone_poses()
		animator.play(imported)
		animator.pause()
	if clip == "Bau_09_Ready": phase += 3.10
	if clip == "Bau_08_Stop": phase += STOP_START
	# Reset unkeyed translation as well as keyed rotations before every correction.
	if clip in ["Bau_Walk","Bau_Idle",COMBAT_IDLE,"Bau_10_Basic_Ember","Bau_11_2SP_Crimson_Tiger"]:
		rig.reset_bone_poses()
	var length := animator.get_animation(imported).length
	if clip in ["Bau_Walk","Bau_Idle",COMBAT_IDLE,"Bau_10_Basic_Ember","Bau_11_2SP_Crimson_Tiger"]:
		phase = fposmod(maxf(phase,0.0),length)
	animator.seek(minf(phase,length),true)
	rig.force_update_all_bone_transforms()
	if clip in ["Bau_Idle",COMBAT_IDLE,"Bau_10_Basic_Ember","Bau_11_2SP_Crimson_Tiger"]:
		var chest := rig.find_bone("Chest")
		var totem := rig.find_bone("Totem")
		rig.set_bone_global_pose(totem,rig.get_bone_global_pose(chest)*rig.get_bone_global_rest(chest).affine_inverse()*rig.get_bone_global_rest(totem))
		rig.force_update_all_bone_transforms()


func _process(delta: float) -> void:
	preview_audio.update(app != null and app.application_active and bool(app.settings.get_value("app", "sound", true)), false)
	if motion.is_empty() or (app != null and not app.application_active):
		if approved != null: approved._sync_sound()
		render_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if approved != null and approved.handles(motion) and not legacy_stop:
		_sample_approved(delta)
		return
	render_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	elapsed += delta * view.speed
	var spec: Array = MOTIONS[motion]
	var duration := float(durations[motion])
	var clip := motion
	var phase := minf(elapsed,duration)
	match motion:
		"Bau_Idle", COMBAT_IDLE:
			phase = fposmod(elapsed,duration)
		"Bau_09_Ready":
			if elapsed < ready_lead: clip = "Bau_08_Stop"; phase = elapsed
			else: phase = elapsed-ready_lead
		"Bau_10_Basic_Ember":
			if elapsed >= 1.40: clip = COMBAT_IDLE; phase = elapsed-1.40
		"Bau_11_2SP_Crimson_Tiger":
			phase = lerpf(0.0,1.20,minf(elapsed/2.35,1.0))
			if elapsed >= 2.35: phase = 1.20+(elapsed-2.35)*1.46
			if phase >= 2.50: clip = COMBAT_IDLE; phase -= 2.50
		"Bau_12_3SP_Totem_Quake":
			if elapsed >= 4.20: clip = COMBAT_IDLE; phase = elapsed-4.20
		"Bau_13_Hit", "Bau_14_Heavy":
			var lead := .56 if motion == "Bau_13_Hit" else .69
			if elapsed < lead: clip = COMBAT_IDLE; phase = fposmod(4.0+elapsed-lead,4.0)
			else: phase = elapsed-lead
		"Bau_15_Knockdown":
			if elapsed >= duration: clip = "Bau_16_Stand"; phase = elapsed-duration
	_set_pose(clip,phase)
	var floor_point := _position_actor(phase, float(spec[2]),duration)
	effects.sample(motion,elapsed)
	if stage != null:
		var head_index := rig.find_bone("Head")
		var head := camera.unproject_position(rig.to_global(rig.get_bone_global_pose(head_index).origin)) if head_index >= 0 else Stage.ALLY-Vector2(0,70)
		stage.sample(elapsed,head,camera.unproject_position(floor_point))
	shadow.position = camera.unproject_position(floor_point)
	view.update_nameplate(shadow.position)
	if motion in ["Bau_Idle", COMBAT_IDLE, "Bau_17_Death"]: return
	var end: float = duration + players["Bau_16_Stand"].get_animation(clip_names["Bau_16_Stand"]).length if motion == "Bau_15_Knockdown" else duration
	if elapsed >= end:
		if one_on_one and motion in ["Bau_09_Ready","Bau_08_Stop"]:
			stance_origin = floor_point
			actor.position = floor_point
			_play(COMBAT_IDLE)
		else:
			_play("Bau_Idle" if models[motion] == models["Bau_Idle"] or motion == "Bau_02_Listen" else COMBAT_IDLE)


func _position_actor(phase: float, speed: float, duration: float) -> Vector3:
	var direction := actor.basis.z.normalized()
	var distance := 0.0 if view.fixed_path else speed*minf(elapsed,duration)
	var baked := 0.0
	if motion == "Bau_08_Stop":
		var cursor := minf((phase+STOP_START)*30.0,stop_route.size()-1)
		baked = lerpf(stop_route[floori(cursor)],stop_route[mini(floori(cursor)+1,stop_route.size()-1)],fposmod(cursor,1.0))*ACTOR_SCALE
		distance = 0.0 if view.fixed_path else baked-float(stop_route[90])*ACTOR_SCALE
	var floor_point := direction*distance
	if motion == COMBAT_IDLE: floor_point += stance_origin
	if motion == "Bau_09_Ready":
		if ready_lead > 0:
			var cursor := minf((minf(elapsed,ready_lead)+STOP_START)*30.0,stop_route.size()-1)
			var root_travel: float = lerpf(stop_route[floori(cursor)],stop_route[mini(floori(cursor)+1,stop_route.size()-1)],fposmod(cursor,1.0))*ACTOR_SCALE
			floor_point = direction*(0.0 if view.fixed_path else root_travel-float(stop_route[90])*ACTOR_SCALE)
			baked = root_travel if elapsed < ready_lead else 0.0
		floor_point += ready_origin
	actor.position = floor_point-direction*baked
	if not one_on_one and motion in ["Bau_Walk","Bau_Run","Bau_08_Stop"]:
		Camera.orbit(camera,CAMERA_AIM+floor_point,10.0)
	return floor_point


func stop_preview_audio() -> void:
	if approved != null: approved.cancel()
	preview_audio.update(false,false)
	for player in preview_audio.pool: player.stop()
	preview_audio.han_attack.stop()


func _sample_approved(delta: float) -> void:
	render_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var action_rate:=Tempo.rate("bau",{"Bau_10_Basic_Ember":"attack","Bau_11_2SP_Crimson_Tiger":"skill","Bau_12_3SP_Totem_Quake":"chain"}.get(motion,""))
	elapsed += delta * view.speed * action_rate
	approved.sample(elapsed)
	var foot := camera.unproject_position(actor.position)
	if not one_on_one and motion in ["Bau_Walk","Bau_08_Stop"]:
		Camera.orbit(camera,CAMERA_AIM+actor.position,10.0)
	if stage != null:
		var head := rig.find_bone("Head")
		stage.sample(elapsed,camera.unproject_position(rig.to_global(rig.get_bone_global_pose(head).origin)),foot)
	shadow.position = foot
	view.update_nameplate(foot)
	var dim := (.60 if motion==ApprovedV38.ULTIMATE else .15) * smoothstep(0.0,.12,elapsed) * (1.0-smoothstep(2.5,2.9,elapsed)) if motion in [ApprovedV38.SKILL,ApprovedV38.ULTIMATE] else 0.0
	view.background.self_modulate = Color.WHITE.lerp(Color.BLACK,dim)
	var end := 1.8 if motion == ApprovedV38.BASIC else 3.0 if motion in [ApprovedV38.SKILL,ApprovedV38.ULTIMATE] else .63 if motion == "Bau_08_Stop" else INF
	if elapsed >= end: _play(COMBAT_IDLE)

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		exited.emit()
		get_viewport().set_input_as_handled()
