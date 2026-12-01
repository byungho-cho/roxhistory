extends RefCounted

const Pose := preload("res://scripts/hunt_deer_approved_pose.gd")
const FlowerWalk := preload("./flower_walk.gd")
const FlowerRun := preload("./flower_run.gd")
const StagClips := preload("res://assets/animals/res067/stag-approved-motions.res")
const WALK_SECONDS := .8
const RUN_SECONDS := 32.0 / 60.0
const FLOWER_RUN_STRIDE_GAIN := FlowerRun.STRIDE_GAIN
const RETREAT_SECONDS := 1.2
const STAG_ATTACK_CONTACT := 27.0 / 60.0
const STAG_CHARGE_CONTACT := 152.0 / 60.0

static func gait(rig: Skeleton3D, species: String, moving: String, age: float) -> void:
	var period := RUN_SECONDS if moving == "run" else WALK_SECONDS
	if species == "stag":
		_sample_stag(rig, "review_" + moving, fposmod(age, period))
	elif moving == "run":
		FlowerRun.sample(rig, fposmod(age / period, 1.0))
	else:
		FlowerWalk.sample(rig, fposmod(age / period, 1.0))


static func flower_basic(rig: Skeleton3D, age: float, contact: float) -> void:
	var hooves: Array[Transform3D] = []
	for name: String in Pose.FEET:
		hooves.append(rig.get_bone_global_pose(rig.find_bone(name)))
	var gather := smoothstep(0.0, .38 * contact, age) * (1.0 - smoothstep(.53 * contact, .93 * contact, age))
	var drive := smoothstep(.52 * contact, contact, age) * (1.0 - smoothstep(contact, contact + .20, age))
	Pose._pitch(rig, "trunk", -.045 * gather + .062 * drive, Vector3(0.0, -.072 * gather - .066 * drive, -.040 * gather + .046 * drive))
	Pose._pitch(rig, "neck", -.115 * gather - .035 * drive)
	Pose._pitch(rig, "head", -.035 * gather + .032 * drive)
	for i in hooves.size():
		Pose._set_hoof(rig, rig.find_bone(Pose.FEET[i]), hooves[i], hooves[i].origin)
	rig.force_update_all_bone_transforms()


static func stag_basic(rig: Skeleton3D, age: float, contact: float) -> void:
	_sample_stag(rig, "review_pearl_bite", _strike_time(age, contact, STAG_ATTACK_CONTACT))


static func charge(rig: Skeleton3D, species: String, age: float, contact: float) -> void:
	if species == "stag":
		_sample_stag(rig, "review_hoofprint_charge", _strike_time(age, contact, STAG_CHARGE_CONTACT))
	elif age < RETREAT_SECONDS:
		var step_age := age / RETREAT_SECONDS
		var weight := smoothstep(0.0, .08, step_age) * (1.0 - smoothstep(.9, 1.0, step_age))
		Pose.forest_walk(rig, step_age * 2.0, true, weight)
	elif age < contact - .14:
		rig.reset_bone_poses()
		Pose.apply(rig, "hunt_idle", age)
	else:
		Pose.ram_landing(rig, age - contact + .14)


static func _strike_time(age: float, contact: float, authored_contact: float) -> float:
	# Preserve the resolver's contact tick. Sample the authored strike at that tick.
	return age * authored_contact / maxf(.01, contact) if age < contact else authored_contact + age - contact


static func _sample_stag(rig: Skeleton3D, name: String, seconds: float) -> void:
	var clip := StagClips.get_animation(name)
	var time := clampf(seconds, 0.0, clip.length)
	rig.reset_bone_poses()
	for track in clip.get_track_count():
		var bone := rig.find_bone(clip.track_get_path(track).get_subname(0))
		match clip.track_get_type(track):
			Animation.TYPE_POSITION_3D:
				rig.set_bone_pose_position(bone, clip.position_track_interpolate(track, time))
			Animation.TYPE_ROTATION_3D:
				rig.set_bone_pose_rotation(bone, clip.rotation_track_interpolate(track, time))
	rig.force_update_all_bone_transforms()
