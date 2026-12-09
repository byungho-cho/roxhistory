extends Control
## Approved Bau battle presentation. No laboratory opponents, controls or duplicate legacy set.
const Camera=preload("res://scripts/battlefield_camera.gd")
const HuntArt=preload("res://scripts/hunt_match_art.gd")
const Context=preload("res://scripts/combat_presentation_context.gd")
const Targets=preload("res://scripts/combat_effect_targets.gd")
const V3_PALETTE=preload("res://design_bau_v3/bau_v3_palette.gd")
const ApprovedV38=preload("res://design_bau_v38/presentation.gd")
const MODELS=[preload("res://assets/runtime/combat470/bau-action.res"),preload("res://assets/runtime/combat470/bau-travel.res")]
const VIEW=Vector2(960,540)
const CAMERA_AIM=Vector3(.53,.48,-.26)
const ACTOR_SCALE=.79
const STOP_START=90./30.
const COMBAT_IDLE="Bau_Planted_Idle_loop"
var app:Node
var view:=Context.new()
var field:=Control.new()
var actor:=Node3D.new()
var camera:=Camera3D.new()
var render_viewport:SubViewport
var shadow:=Node2D.new()
var animator:AnimationPlayer
var rig:Skeleton3D
var models={}
var players={}
var clip_names={}
var model:Node3D
var effects:Targets
var approved:ApprovedV38
var motion:=""
var uses_v3:=true

func _setup_actor() -> void:
	var viewport := SubViewport.new()
	render_viewport = viewport
	effects = Targets.new()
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
	for scene:PackedScene in MODELS:
		var source := scene.instantiate() as Node3D
		actor.add_child(source)
		source.position.y = .95248
		source.hide()
		# Apply after entering the tree: any shared toon watcher has run by then.
		# Shader materials are preserved by subsequent common styling.
		V3_PALETTE.apply(source)
		var player := source.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for imported in player.get_animation_list():
			var clip := COMBAT_IDLE if imported == "Bau_Planted_Idle" else String(imported)
			models[clip] = source
			players[clip] = player
			clip_names[clip] = imported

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

func _ready()->void:pass
