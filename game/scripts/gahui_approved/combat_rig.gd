extends Node3D
## Approved motion donor and staff rig; no inherited preview or test combat.
var models:Array[Node3D]=[]
var skeletons:Array[Skeleton3D]=[]
var target_body:Node3D
var rig_ready:=false

const Body := preload("res://assets/runtime/combat470/gahui-motion.res")
const Wand := preload("res://gahui_trial/combat_retouch/water-wand.glb")
const WandLight := preload("res://scripts/gahui_approved/wand_light.gd")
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
		player.play("09_CombatReady" if key in ["10_WaterBasic","11_WaterBarrage2SP","12_AreaHeal3SP"] else key, 0.0)
		player.pause()
		clip = key
	local_time = t
	player.seek(.32 if key in ["09_CombatReady","10_WaterBasic","11_WaterBarrage2SP","12_AreaHeal3SP"] else t, true)
	if blend_age < BLEND_SECONDS and not old_pose.is_empty():
		blend_age += delta
		_preview_blend(old_pose, smoothstep(0.0, BLEND_SECONDS, blend_age))
	_cast_pose(key, t)
	sk.force_update_all_bone_transforms()
	# The lab owns ground travel. Remove the animated scene root's X/Z offset
	# so an authored step can never move hit/foot markers independently.
	travel.position = Vector3(0.0, travel.position.y, 0.0)
	var use_cast_grip := false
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
	if key=="10_WaterBasic":
		# One stable forward-facing ready pose: no reverse/turn segment of old basic.
		var gather:=smoothstep(0.,.22,t)*(1.-smoothstep(.50,.59,t))
		var push:=smoothstep(.46,.53,t)*(1.-smoothstep(.57,.73,t))
		var recoil:=smoothstep(.54,.62,t)*(1.-smoothstep(.64,.88,t))
		_rotate_joint("Spine",Vector3.RIGHT,-1.6*gather+3.2*push-1.4*recoil)
		_rotate_joint("RightArm",Vector3.UP,2.0*gather-5.5*push+1.5*recoil)
		_rotate_joint("RightForeArm",Vector3.RIGHT,-3.0*gather+9.0*push-2.0*recoil)
		_rotate_joint("LeftArm",Vector3.FORWARD,1.5*push)
	elif key=="11_WaterBarrage2SP":
		# Keep the staff ornament forward throughout each shot and charge.
		var push:=0.
		var settle:=0.
		for beat:float in [.60,1.0,1.40,74./30.]:
			var strength:=1.28 if beat>2. else .85
			push+=strength*smoothstep(beat-.075,beat+.015,t)*(1.-smoothstep(beat+.04,beat+.18,t))
			settle+=strength*smoothstep(beat+.035,beat+.10,t)*(1.-smoothstep(beat+.14,beat+.29,t))
		var gather:=smoothstep(1.52,1.85,t)*(1.-smoothstep(2.40,2.49,t))
		_rotate_joint("Spine",Vector3.RIGHT,2.7*push-.8*settle-1.1*gather)
		_rotate_joint("RightArm",Vector3.UP,-4.6*push+1.0*settle+1.2*gather)
		_rotate_joint("RightForeArm",Vector3.RIGHT,8.0*push-1.8*settle-2.2*gather)
		_rotate_joint("LeftArm",Vector3.FORWARD,1.5*push)
	elif key == "12_AreaHeal3SP":
		var gather:=smoothstep(0.,.38,t)*(1.-smoothstep(.52,.88,t))
		var rise:=smoothstep(.52,.86,t)
		var open_t:=clampf((t-.86)/.20,0.,1.)
		var open:=1.-pow(1.-open_t,3.)
		var release:=smoothstep(2.08,2.86,t)
		var sky:=open*(1.-release)
		_rotate_joint("Spine",Vector3.RIGHT,7.5*gather-7.0*sky)
		_rotate_joint("Spine01",Vector3.RIGHT,3.0*gather-4.0*sky)
		_rotate_joint("Neck",Vector3.RIGHT,4.0*gather-15.0*sky)
		_rotate_joint("Head",Vector3.RIGHT,3.0*gather-7.0*sky)
		sk.force_update_all_bone_transforms()
		var hips:=sk.get_bone_global_pose(sk.find_bone("Hips")).origin
		for side:String in ["Left","Right"]:
			var sign_x:=1. if side=="Left" else -1.
			var shoulder:=sk.get_bone_global_pose(sk.find_bone(side+"Arm")).origin
			var elbow:=sk.get_bone_global_pose(sk.find_bone(side+"ForeArm")).origin
			var hand:=sk.get_bone_global_pose(sk.find_bone(side+"Hand")).origin
			var reach:=shoulder.distance_to(elbow)+elbow.distance_to(hand)
			var prayer:=hips+Vector3(sign_x*4.0,23.,25.)
			var lifted:=shoulder+Vector3(sign_x*reach*.14,reach*.55,reach*.55)
			var high:=shoulder+Vector3(sign_x*reach*.43,reach*.86,reach*.12)
			var weight:=smoothstep(0.,.25,t)*(1.-release)
			var goal:=hand.lerp(prayer,weight)
			goal=goal.lerp(lifted,rise*(1.-release))
			goal=goal.lerp(high,sky)
			var pole:=shoulder+Vector3(sign_x*reach*.85,-reach*.12,reach*.80)
			_prayer_arm(side,goal,pole)

func _prayer_turn(bone:String,child:String,goal:Vector3)->void:
	var index:=sk.find_bone(bone)
	var child_index:=sk.find_bone(child)
	sk.force_update_all_bone_transforms()
	var origin:=sk.to_global(sk.get_bone_global_pose(index).origin)
	var from:=(sk.to_global(sk.get_bone_global_pose(child_index).origin)-origin).normalized()
	var to:=(sk.to_global(goal)-origin).normalized()
	var axis:=from.cross(to)
	if axis.length()<.00001:return
	var angle:=acos(clampf(from.dot(to),-1.,1.))
	var whole:Basis=(sk.global_transform.basis*sk.get_bone_global_pose(index).basis).orthonormalized()
	var local_axis:=whole.inverse()*axis.normalized()
	sk.set_bone_pose_rotation(index,(sk.get_bone_pose_rotation(index)*Quaternion(local_axis,angle)).normalized())

func _prayer_arm(side:String,goal:Vector3,pole:Vector3)->void:
	sk.force_update_all_bone_transforms()
	var a:=sk.get_bone_global_pose(sk.find_bone(side+"Arm")).origin
	var b:=sk.get_bone_global_pose(sk.find_bone(side+"ForeArm")).origin
	var c:=sk.get_bone_global_pose(sk.find_bone(side+"Hand")).origin
	var upper:=a.distance_to(b)
	var lower:=b.distance_to(c)
	var direction:=(goal-a).normalized()
	var distance:=clampf(a.distance_to(goal),absf(upper-lower)+.1,(upper+lower)*.97)
	var along:=(upper*upper-lower*lower+distance*distance)/(2.*distance)
	var outward:=pole-a-direction*direction.dot(pole-a)
	var elbow:=a+direction*along+outward.normalized()*sqrt(maxf(0.,upper*upper-along*along))
	_prayer_turn(side+"Arm",side+"ForeArm",elbow)
	_prayer_turn(side+"ForeArm",side+"Hand",a+direction*distance)

func _preview_pose()->Array[Transform3D]:
	var pose:Array[Transform3D]=[]
	var sk:=skeletons[0]
	for i in sk.get_bone_count():pose.append(sk.get_bone_pose(i))
	return pose

func _preview_blend(from:Array[Transform3D],weight:float)->void:
	var sk:=skeletons[0]
	for i in from.size():
		sk.set_bone_pose(i,from[i].interpolate_with(sk.get_bone_pose(i),weight))
