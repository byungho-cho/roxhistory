extends Node3D
## RES-060 visual rig. The existing combat skeleton still drives contact queries.

const MODEL := preload("res://assets/characters/res060/uram-combat.glb")
const SHIELD_ACTION_MODEL := preload("res://assets/characters/res060/uram-shield-actions.glb")
const SPIRIT_BASH_MODEL := preload("res://assets/characters/res072/uram-basic.glb")
const SPIRIT_GUARD_MODEL := preload("res://assets/characters/res072/uram-guard.glb")
const BASH_JOINT_NAMES := ["RightForeArm", "RightArm", "RightShoulder", "Spine", "Spine01", "Spine02"]
const BASH_JOINT_WEIGHTS := [.60, .50, .25, .08, .06, .045]
# Top and bottom of the rolled hide rim in the approved shield's local units.
const SHIELD_RIM := .508
const BASH_IMPACT := 24.0 / 30.0
const TAUNT_IMPACT := 47.0 / 30.0
const PARRY_IMPACT := 38.0 / 30.0
const CLIPS := {
	"idle": "01_Approach",
	"walk": "06_Approach",
	"run": "07_Approach",
	"stop": "08_Approach",
	"req045_shield_guard": "09_EquipGuard",
	"club_attack": "10_SingleBash",
	"req047_club_slam": "11_GroundPress",
	"parry": "12_Intercept",
	"req045_shield_counter": "12_Intercept",
	"hit_reaction": "13_Hit",
	"heavy_hit": "14_HeavyHit",
	"knockdown": "15_Knockdown",
	"stand": "16_Stand",
	"req045_death": "17_Death",
}

var standard_rig: Node3D
var action_rig: Node3D
var spirit_bash_rig: Node3D
var spirit_guard_rig: Node3D
var current_rig: Node3D
var animation: AnimationPlayer
var skeleton: Skeleton3D
var travel: Node3D
var shield: Node3D
var active_clip := ""
var attachment: BoneAttachment3D
var front_guard := true

func _ready() -> void:
	standard_rig = MODEL.instantiate() as Node3D
	add_child(standard_rig)
	_use_rig(standard_rig)

func _use_rig(equipped: Node3D) -> void:
	if current_rig == equipped:
		return
	if current_rig != null:
		current_rig.hide()
	current_rig = equipped
	current_rig.show()
	animation = equipped.find_child("AnimationPlayer", true, false) as AnimationPlayer
	skeleton = equipped.find_child("Skeleton3D", true, false) as Skeleton3D
	travel = equipped.find_child("ReviewTravel", true, false) as Node3D
	shield = equipped.find_child("Uram_Large_Shield", true, false) as Node3D
	attachment = null
	var parent := shield.get_parent()
	while parent != equipped:
		if parent is BoneAttachment3D:
			attachment = parent
			break
		parent = parent.get_parent()
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

func _rig_for_clip(clip: String) -> Node3D:
	if not clip in ["10_SingleBash", "11_GroundPress", "12_Intercept"]:
		return standard_rig
	if action_rig == null:
		# The handoff mounts these three clips to the hand, while the movement
		# and common poses use the separate forearm socket from their own GLB.
		action_rig = SHIELD_ACTION_MODEL.instantiate() as Node3D
		add_child(action_rig)
		action_rig.hide()
	return action_rig

func authored_length(clip: String) -> float:
	var animator := _rig_for_clip(clip).find_child("AnimationPlayer", true, false) as AnimationPlayer
	return animator.get_animation(clip).length

func sample(legacy_clip: String, seconds: float) -> void:
	var clip: String = CLIPS.get(legacy_clip, CLIPS.idle)
	if legacy_clip == "idle" and front_guard:
		sample_authored(CLIPS.req045_shield_guard, authored_length(CLIPS.req045_shield_guard))
		return
	if legacy_clip in ["walk", "run"]:
		seconds = fposmod(seconds, authored_length(clip))
	sample_authored(clip, seconds)

func sample_authored(clip: String, time: float, source: Node3D = null) -> void:
	var rig := source if source != null else _rig_for_clip(clip)
	if clip != active_clip or rig != current_rig:
		_use_rig(rig)
		active_clip = clip
		skeleton.reset_bone_poses()
		animation.play(clip, 0.0)
		animation.advance(0.0)
	animation.seek(clampf(time, 0.0, animation.get_animation(clip).length), true)
	# The footage moves ReviewTravel for its staging. World positions already
	# come from the battle, including displacement through hits and dodges.
	travel.position = Vector3(0.0, travel.position.y, 0.0)
	var driver := get_parent() as Node3D
	position = driver.basis.inverse() * -driver.position
	skeleton.force_update_all_bone_transforms()
	if attachment != null:
		attachment.on_skeleton_update()


func sample_spirit_bash(age: float, _camera: Camera3D) -> void:
	# Start and finish on the actual guard pose, including its forearm socket.
	sample("idle", 0.)
	var t := age * 30.
	var load_weight := smoothstep(0., 11., t) * (1. - smoothstep(13., 18., t))
	var drive := smoothstep(13., 19., t) * (1. - smoothstep(21., 36., t))
	var forward := (skeleton.global_basis.inverse() * (get_parent() as Node3D).global_basis.z).normalized()
	var up := (skeleton.global_basis.inverse() * Vector3.UP).normalized()
	var axis := up.cross(forward).normalized()
	var hips := skeleton.find_bone("Hips")
	var chest := skeleton.find_bone("Spine02")
	var arm := skeleton.find_bone("RightArm")
	var elbow := skeleton.find_bone("RightForeArm")
	var hand := skeleton.find_bone("RightHand")
	var reach := skeleton.get_bone_global_pose(arm).origin.distance_to(skeleton.get_bone_global_pose(elbow).origin)
	var feet: Array[Transform3D] = []
	for side in ["Left","Right"]:
		feet.append(skeleton.get_bone_global_pose(skeleton.find_bone(side+"Foot")))
	var wrist := skeleton.get_bone_global_pose(hand).origin
	var forearm_rot := skeleton.get_bone_global_pose(elbow).basis.orthonormalized().get_rotation_quaternion()
	var shift := (forward * (.29*drive - .18*load_weight) - up * (.15*load_weight + .05*drive)) * reach
	var parent := skeleton.get_bone_parent(hips)
	var hip_offset := skeleton.get_bone_global_pose(parent).basis.inverse()*shift if parent >= 0 else shift
	skeleton.set_bone_pose_position(hips, skeleton.get_bone_pose_position(hips) + hip_offset)
	skeleton.force_update_all_bone_transforms()
	for i in 2:
		var side: String = ["Left","Right"][i]
		var foot := skeleton.find_bone(side+"Foot")
		_bash_aim(foot, [skeleton.find_bone(side+"Leg"),skeleton.find_bone(side+"UpLeg")], feet[i].origin)
		var foot_rotation := skeleton.get_bone_global_pose(foot).basis.orthonormalized().get_rotation_quaternion()
		_rotate_around_bone(foot, feet[i].basis.orthonormalized().get_rotation_quaternion()*foot_rotation.inverse())
	var lean := deg_to_rad(14.*drive - 7.*load_weight)
	_rotate_around_bone(skeleton.find_bone("Spine"), Quaternion(axis,lean*.68))
	_rotate_around_bone(chest, Quaternion(axis,lean*.32))
	_rotate_around_bone(skeleton.find_bone("Head"), Quaternion(axis,-lean*.55))
	var target := wrist + reach * (forward*(.99*drive-.21*load_weight) - up*.13*load_weight)
	_bash_aim(hand,[elbow,arm,skeleton.find_bone("RightShoulder")],target)
	# Let the shield follow the arm while restraining roll at full extension.
	var current := skeleton.get_bone_global_pose(elbow).basis.orthonormalized().get_rotation_quaternion()
	_rotate_around_bone(elbow,Quaternion.IDENTITY.slerp(forearm_rot*current.inverse(),.62))
	if attachment != null:
		attachment.on_skeleton_update()

func _bash_aim(tip: int, joints: Array, goal: Vector3) -> void:
	for iteration in 9:
		for joint: int in joints:
			var center := skeleton.get_bone_global_pose(joint).origin
			var from := skeleton.get_bone_global_pose(tip).origin-center
			var towards := goal-center
			if from.length_squared() > .000001 and towards.length_squared() > .000001:
				_rotate_around_bone(joint,Quaternion.IDENTITY.slerp(Quaternion(from.normalized(),towards.normalized()),.65))

func projected_shield_height(camera: Camera3D) -> float:
	var top := camera.unproject_position(shield.to_global(Vector3(0, SHIELD_RIM, 0)))
	var bottom := camera.unproject_position(shield.to_global(Vector3(0, -SHIELD_RIM, 0)))
	return absf(bottom.y - top.y)


func sample_spirit_taunt(age: float) -> void:
	sample_authored("09_RightGuard", .85 + .09 * sin(age * 2.5), _get_spirit_guard())


func sample_spirit_parry(from_frame: float, to_frame: float, blend: float) -> void:
	var rig := _get_spirit_guard()
	sample_authored("12_Intercept", from_frame / 30.0, rig)
	if blend <= 0.0:
		return
	var from_poses: Array[Transform3D] = []
	for i in skeleton.get_bone_count():
		from_poses.append(skeleton.get_bone_pose(i))
	sample_authored("12_Intercept", to_frame / 30.0, rig)
	if blend < 1.0:
		for i in from_poses.size():
			skeleton.set_bone_pose(i, from_poses[i].interpolate_with(skeleton.get_bone_pose(i), blend))
		skeleton.force_update_all_bone_transforms()
		if attachment != null:
			attachment.on_skeleton_update()


func _get_spirit_guard() -> Node3D:
	if spirit_guard_rig == null:
		spirit_guard_rig = SPIRIT_GUARD_MODEL.instantiate() as Node3D
		add_child(spirit_guard_rig)
	return spirit_guard_rig


func _rotate_around_bone(joint: int, delta: Quaternion) -> void:
	var parent_pose := skeleton.get_bone_global_pose(skeleton.get_bone_parent(joint))
	var parent_rotation := parent_pose.basis.orthonormalized().get_rotation_quaternion()
	var pose := skeleton.get_bone_pose_rotation(joint)
	skeleton.set_bone_pose_rotation(joint, (parent_rotation.inverse() * delta * parent_rotation * pose).normalized())
	skeleton.force_update_all_bone_transforms()
