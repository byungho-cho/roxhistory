extends "res://gahui_trial/gahui_rig.gd"

const Body := preload("res://gahui_trial/combat_retouch/gahui-combat.glb")
const Wand := preload("res://gahui_trial/combat_retouch/water-wand.glb")
const WandLight := preload("res://gahui_trial/combat_retouch/wand_light.gd")
const TIP := Vector3(.062, .29, .025)
const HAND_WRAP := Vector3(-.023, -.097, 0.0)
const BLEND_SECONDS := .20

var grip: Dictionary
var cast_grip: Dictionary
var sk: Skeleton3D
var player: AnimationPlayer
var wand: Node3D
var wand_player: AnimationPlayer
var light := WandLight.new()
var travel: Node3D
var clip := ""
var local_time := 0.0
var old_pose: Array[Transform3D] = []
var blend_age := BLEND_SECONDS


func initialize(deer: Node3D):
	target_body = deer
	var body := Body.instantiate() as Node3D
	add_child(body)
	models.append(body)
	sk = body.find_children("*", "Skeleton3D", true, false)[0]
	skeletons.append(sk)
	player = body.find_children("*", "AnimationPlayer", true, false)[0]
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	travel = body.find_child("ReviewTravel", true, false) as Node3D
	if travel == null: travel = body
	wand = Wand.instantiate() as Node3D
	add_child(wand)
	wand.add_child(light)
	wand_player = wand.find_children("*", "AnimationPlayer", true, false)[0]
	wand_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	wand_player.play(wand_player.get_animation_list()[0])
	wand_player.pause()
	rig_ready = true


func duration(key: String) -> float:
	return player.get_animation(key).length


func sample(key: String, t: float, belt: bool, delta: float, total: float) -> void:
	if key != clip or t < local_time - .5:
		old_pose.clear()
		if not clip.is_empty() and key != "09a_Draw" and clip != "09a_Draw":
			old_pose = _preview_pose()
		blend_age = 0.0
		player.stop()
		sk.reset_bone_poses()
		player.play(key, 0.0)
		player.pause()
		clip = key
	local_time = t
	player.seek(t, true)
	if blend_age < BLEND_SECONDS and not old_pose.is_empty():
		blend_age += delta
		_preview_blend(old_pose, smoothstep(0.0, BLEND_SECONDS, blend_age))
	_cast_pose(key, t)
	sk.force_update_all_bone_transforms()
	# The lab owns ground travel. Remove the animated scene root's X/Z offset
	# so an authored step can never move hit/foot markers independently.
	travel.position = Vector3(0.0, travel.position.y, 0.0)
	var use_cast_grip := key in ["10_WaterBasic", "11_WaterBarrage2SP", "12_AreaHeal3SP"]
	var anchors := cast_grip if use_cast_grip else grip
	var mount := "hip" if belt else "hand"
	var bone := sk.find_bone("Hips" if belt else "RightHand")
	var bone_pose := sk.global_transform * sk.get_bone_global_pose(bone)
	var at := _vector(anchors[mount])
	var rotation: Array = anchors[mount + "q"]
	var anchor := Basis(Quaternion(rotation[0], rotation[1], rotation[2], rotation[3]))
	var basis := (bone_pose.basis.orthonormalized() * anchor).scaled(Vector3.ONE * .78)
	var hand_center := _vector(anchors.wrap) if use_cast_grip else HAND_WRAP
	wand.global_transform = Transform3D(basis, bone_pose * at - basis * hand_center)
	wand_player.seek(fposmod(total, wand_player.current_animation_length), true)
	light.sample_at(total)


func _vector(items: Array) -> Vector3:
	return Vector3(items[0], items[1], items[2])


func staff_tip() -> Vector3:
	return wand.to_global(TIP) if is_instance_valid(wand) else global_position


func head() -> Vector3:
	return sk.to_global(sk.get_bone_global_pose(sk.find_bone("Head")).origin)


func _pulse(at: float, peak: float, rise: float, fall: float) -> float:
	return smoothstep(peak-rise, peak, at) * (1.0-smoothstep(peak, peak+fall, at))


func _rotate_joint(bone: String, axis: Vector3, degrees: float) -> void:
	var index := sk.find_bone(bone)
	if index < 0 or absf(degrees) < .001: return
	sk.force_update_all_bone_transforms()
	var pose := sk.get_bone_pose_rotation(index)
	var whole := (sk.global_transform.basis * sk.get_bone_global_pose(index).basis).orthonormalized()
	var local_axis := whole.inverse() * (global_basis.orthonormalized() * axis)
	sk.set_bone_pose_rotation(index, (pose * Quaternion(local_axis.normalized(), deg_to_rad(degrees))).normalized())


func _cast_pose(key: String, t: float) -> void:
	if key in ["10_WaterBasic", "11_WaterBarrage2SP"]:
		var recoil := 0.0
		var thrust := 0.0
		var beats := [.67] if key == "10_WaterBasic" else [1.8,2.23,2.71]
		for beat: float in beats:
			var strength := 1.28 if beat == 2.71 else 1.0
			recoil += strength * _pulse(t, beat-.15, .28, .15)
			thrust += strength * _pulse(t, beat, .115, .22)
		_rotate_joint("Spine",Vector3.RIGHT,5.0*thrust-3.7*recoil)
		_rotate_joint("RightArm",Vector3.UP,8.0*recoil-5.0*thrust)
		_rotate_joint("RightForeArm",Vector3.RIGHT,10.0*thrust-9.0*recoil)
	elif key == "12_AreaHeal3SP":
		var lift := _pulse(t,.95,.75,.83)
		var settle := _pulse(t,1.38,.36,.62)
		_rotate_joint("Spine",Vector3.RIGHT,-4.2*lift+2.0*settle)
		_rotate_joint("RightArm",Vector3.FORWARD,11.0*lift)
		_rotate_joint("LeftArm",Vector3.FORWARD,-12.0*lift)
