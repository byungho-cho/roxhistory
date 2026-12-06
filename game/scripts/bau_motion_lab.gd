extends Control

signal exited

const HuntAudio := preload("res://scripts/hunt_audio.gd")
const CombatModel := preload("res://assets/characters/bau-res069/Bau-Step-Brace-Parry.glb")
const TravelModel := preload("res://assets/characters/bau-res069/Bau-Basic-Stop.glb")
const ListenModel := preload("res://assets/characters/bau-res069/Bau-Basic-Listen.glb")
const CombatEffects := preload("res://scripts/bau_res069/lab_effects.gd")
const Camera := preload("res://scripts/battlefield_camera.gd")
const MotionView := preload("res://scripts/motion_lab_view.gd")
const HuntArt := preload("res://scripts/hunt_match_art.gd")
const VIEW := Vector2(960, 540)
const CAMERA_AIM := Vector3(.53,.48,-.26)
const ACTOR_SCALE := .79
const MOTIONS := {
	"Bau_Idle": ["대기", 84.0 / 30.0, 0.0],
	"Bau_Walk": ["걷기", 0.0, 1.4102*.93*.79],
	"Bau_Run": ["달리기", 0.0, 2.4759*1.39*.79],
	"Bau_08_Stop": ["감속 정지", 0.0, 0.0],
	"Bau_02_Listen": ["듣기", 0.0, 0.0],
	"Bau_09_Ready": ["전투 준비", 6.0, 0.0],
	"Bau_Planted_Idle_loop": ["전투 대기", 0.0, 0.0],
	"Bau_10_Basic_Ember": ["평타 · 불공", 2.74, 0.0],
	"Bau_11_2SP_Crimson_Tiger": ["불호랑이", 3.50, 0.0],
	"Bau_12_3SP_Totem_Quake": ["토템 지진", 6.20, 0.0],
	"Bau_13_Hit": ["피격", 1.23333+.56, 0.0],
	"Bau_14_Heavy": ["강한 피격", 2.60+.69, 0.0],
	"Bau_Totem_Guard": ["방어", 2.10, 0.0],
	"Bau_Totem_Parry": ["불 오로라", 2.50, 0.0],
	"Bau_15_Knockdown": ["넉다운", 0.0, 0.0],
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


func _ready() -> void:
	name = "BauMotionLab"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_setup_actor()
	stop_route = JSON.parse_string(FileAccess.get_file_as_string("res://data/bau-res069-stop.json")).travel
	var actions := {}
	for clip: String in MOTIONS:
		if players.has(clip):
			actions[clip] = MOTIONS[clip][0]
			var duration := float(MOTIONS[clip][1])
			durations[clip] = duration if duration > 0.0 else players[clip].get_animation(clip_names[clip]).length
	add_child(view)
	view.setup(app, "bau", field, actions, durations, _play, func(): exited.emit())
	effects.one_on_one = one_on_one
	effects.configure(actor, camera, field, view.background)
	add_child(preview_audio)
	effects.contact_audio.connect(preview_audio.cue)
	view.select_initial("Bau_Idle")


func _setup_actor() -> void:
	var viewport := SubViewport.new()
	effects = CombatEffects.new()
	viewport.size = Vector2i(VIEW)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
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
	actor.position = Vector3.ZERO
	Camera.orbit(camera,CAMERA_AIM,10.0)
	shadow.position = camera.unproject_position(actor.position)
	view.update_nameplate(shadow.position)
	_start_clip(clip)
	effects.begin(clip, rig)


func _start_clip(clip: String) -> void:
	motion = clip
	elapsed = 0.0
	_set_pose(clip,0.0)


func _set_pose(clip: String, phase: float) -> void:
	var imported: String = clip_names[clip]
	if animator == null or animator.assigned_animation != imported:
		if is_instance_valid(model): model.hide()
		model = models[clip]
		model.show()
		rig = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		animator = players[clip]
		animator.stop()
		rig.reset_bone_poses()
		animator.play(imported)
		animator.pause()
	if clip == "Bau_09_Ready": phase += 3.10
	animator.seek(minf(phase,animator.current_animation_length),true)
	rig.force_update_all_bone_transforms()


func _process(delta: float) -> void:
	preview_audio.update(app != null and app.application_active and bool(app.settings.get_value("app", "sound", true)), false)
	if motion.is_empty() or (app != null and not app.application_active):
		return
	elapsed += delta * view.speed
	var spec: Array = MOTIONS[motion]
	var duration := float(durations[motion])
	var clip := motion
	var phase := minf(elapsed,duration)
	match motion:
		"Bau_Idle", COMBAT_IDLE:
			phase = fposmod(elapsed,duration)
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
	shadow.position = camera.unproject_position(floor_point)
	view.update_nameplate(shadow.position)
	if motion in ["Bau_Idle", COMBAT_IDLE, "Bau_17_Death"]: return
	var end := duration + float(durations["Bau_16_Stand"]) if motion == "Bau_15_Knockdown" else duration
	if elapsed >= end:
		_play("Bau_Idle" if models[motion] == models["Bau_Idle"] or motion == "Bau_02_Listen" else COMBAT_IDLE)


func _position_actor(phase: float, speed: float, duration: float) -> Vector3:
	var direction := actor.basis.z.normalized()
	var distance := 0.0 if view.fixed_path else speed*minf(elapsed,duration)
	var baked := 0.0
	if motion == "Bau_08_Stop":
		var cursor := minf(phase*30.0,stop_route.size()-1)
		baked = lerpf(stop_route[floori(cursor)],stop_route[mini(floori(cursor)+1,stop_route.size()-1)],fposmod(cursor,1.0))*ACTOR_SCALE
		distance = 0.0 if view.fixed_path else baked
	var floor_point := direction*distance
	actor.position = floor_point-direction*baked
	if motion in ["Bau_Walk","Bau_Run","Bau_08_Stop"]:
		Camera.orbit(camera,CAMERA_AIM+floor_point,10.0)
	return floor_point


func stop_preview_audio() -> void:
	preview_audio.update(false,false)
	for player in preview_audio.pool: player.stop()
	preview_audio.han_attack.stop()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		exited.emit()
		get_viewport().set_input_as_handled()
