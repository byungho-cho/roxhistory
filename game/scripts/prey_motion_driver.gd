extends HybridCharacter

const REFERENCE := preload("res://scripts/combat_pose_driver.gd")
const Profile:=preload("res://scripts/combat_motion_profile.gd")
const DeerPose := preload("res://scripts/hunt_deer_approved_pose.gd")
var profile_key:=""
const DeerMotion := preload("res://scripts/res067/motion.gd")
var retouch_forest_motions := false
var retouch_deer_gaits := false
var animation:AnimationPlayer
var skeleton:Skeleton3D
var root_index:=-1
var source_root:=Vector3.ZERO
var cycle_stride:=Vector3.ZERO
var clip:="idle"

func _ready()->void:
	super._ready()
	var density:=display.scale
	viewport.size=Vector2i(1536,720)
	camera.size=7.0
	display.scale=density
	display.position=-camera.unproject_position(Vector3.ZERO)*display.scale

func build_villager()->void:
	var model=(load(model_path) as PackedScene).instantiate()
	pivot.add_child(model)
	if profile_key in ["forest", "stag"] or model_path.ends_with("forest-deer-latest.glb") or model_path.ends_with("mountain-stag-latest.glb"):
		preload("res://design_han_v3/deer_palette.gd").apply(model)
	model.scale=Vector3.ONE*1.24
	model.position.y=-.12
	pivot.rotation.y=REFERENCE.MOTION_HEADING
	camera.position=REFERENCE.GAME_CAMERA
	camera.look_at(REFERENCE.GAME_AIM)
	animation=model.find_children("*","AnimationPlayer",true,false)[0]
	if profile_key in ["juvenile","adult"]:
		preload("res://scripts/wildlife/boar_look.gd").apply(model,animation,profile_key)
	if not profile_key.is_empty():Profile.install(animation,profile_key)
	animation.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	skeleton=model.find_children("*","Skeleton3D",true,false)[0]
	root_index=skeleton.find_bone("root")
	start("idle")

func length(key:String)->float:
	return native_length(key)/motion_rate(key)

func native_length(key:String)->float:
	return animation.get_animation(key).length if animation.has_animation(key) else 0.0

func motion_rate(key:String)->float:
	return Profile.animal_rate(profile_key,key) if not profile_key.is_empty() else 1.0

func presentation_length(key:String)->float:
	return length(key)+(Profile.DEATH_HOLD+Profile.DEATH_FADE if key=="req046_common_death" else 0.0)

func action_length(action: String) -> float:
	if retouch_deer_gaits and action in ["walk", "run"]:
		return DeerMotion.RUN_SECONDS if action == "run" else DeerMotion.WALK_SECONDS
	if action == "skill":
		return length("req046_skill_anticipation") + length("req046_skill_execute")
	return presentation_length(Profile.animal_clip(profile_key, action))

func sample_action(action: String, at: float, route: bool, restart := false) -> void:
	var next := Profile.animal_clip(profile_key, action)
	if action == "skill":
		var preparation := length("req046_skill_anticipation")
		next = "req046_skill_anticipation" if at < preparation else "req046_skill_execute"
		if next == "req046_skill_execute":
			at -= preparation
	if restart or clip != next:
		start(next)
	if retouch_deer_gaits and action in ["walk", "run"]:
		var period := action_length(action)
		DeerMotion.gait(skeleton, profile_key, action, at)
		var path := Vector3(cycle_stride.x, 0.0, cycle_stride.z)
		if profile_key == "forest":
			if action == "walk":
				path = Vector3.BACK * DeerPose.FOREST_WALK_STRIDE
			else:
				path *= DeerMotion.FLOWER_RUN_STRIDE_GAIN
		# The motion is sampled in place. Apply the native travel only here.
		pivot.position = skeleton.global_basis * path * clampf(at / period, 0.0, 2.0) if route else Vector3.ZERO
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	if retouch_forest_motions:
		if action in ["walk", "backstep"]:
			_sample_forest_walk(at, route, action == "backstep")
			return
		if action == "attack":
			DeerPose.forest_headbutt(skeleton, clampf(at / length(clip), 0.0, 1.0))
			pivot.position = Vector3.ZERO
			viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
			return
	sample(at, route, action == "backstep")

func _sample_forest_walk(at: float, route: bool, backward: bool) -> void:
	var period := length("walk")
	var cycles := minf(2.0, at / period) if route else at / period
	var phase := fposmod(cycles, 1.0)
	var weight := smoothstep(0.0, .16, cycles)
	if route:
		weight *= 1.0 - smoothstep(1.77, 2.0, cycles)
	DeerPose.forest_walk(skeleton, phase, backward, weight)
	var path := Vector3(0.0, 0.0, DeerPose.forest_stride(backward) * cycles)
	pivot.position = skeleton.global_basis * path if route else Vector3.ZERO
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func root_position()->Vector3:
	return skeleton.get_bone_pose_position(root_index) if root_index>=0 else Vector3.ZERO

func planar_stride() -> Vector3:
	if retouch_forest_motions:
		return skeleton.global_basis * Vector3(0.0, 0.0, DeerPose.FOREST_WALK_STRIDE)
	return skeleton.global_basis * Vector3(cycle_stride.x, 0.0, cycle_stride.z)

func start(key:String)->void:
	clip=key if animation.has_animation(key) else "idle"
	pivot.position=Vector3.ZERO
	modulate.a=1.0
	if not profile_key.is_empty():skeleton.reset_bone_poses()
	animation.play(clip,0.0)
	animation.seek(0,true)
	source_root=root_position()
	animation.seek(native_length(clip),true)
	cycle_stride=root_position()-source_root
	animation.seek(0,true)
	if viewport:viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func sample(local_time:float,route:bool,reverse := false)->void:
	var span:=length(clip)
	var looping:=clip in ["walk","run","idle","req046_run","req046_idle"]
	var moving:=clip in ["walk","run","req046_run"]
	var cycle:=0
	var at:=minf(local_time,span)
	if looping:
		cycle=floori(local_time/span)
		at=fposmod(local_time,span)
		if route and moving and cycle>=2:
			cycle=1
			at=span
	if reverse:
		at = span - at
	animation.seek(at*motion_rate(clip),true)
	modulate.a=1.0-smoothstep(span+Profile.DEATH_HOLD,span+Profile.DEATH_HOLD+Profile.DEATH_FADE,local_time) if clip=="req046_common_death" else 1.0
	pivot.position=Vector3.ZERO
	if moving:
		if route:
			var completed := -cycle - 1 if reverse else cycle
			pivot.position = planar_stride() * completed
		else:
			var delta:=root_position()-source_root
			pivot.position=-(skeleton.global_basis*Vector3(delta.x,0,delta.z))
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
