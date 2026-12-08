extends Node3D
## RES-060 visual rig. The existing combat skeleton still drives contact queries.

const MODEL := preload("res://assets/characters/res060/uram-combat.glb")
const SHIELD_ACTION_MODEL := preload("res://assets/characters/res060/uram-shield-actions.glb")
const SPIRIT_BASH_MODEL := preload("res://assets/characters/res072/uram-basic.glb")
const SPIRIT_GUARD_MODEL := preload("res://scripts/uram_fist_assets/uram-guard-closed.glb")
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
	preload("res://design_han_v3/uram_style.gd").watch(self)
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
	if not shield.has_meta("review_original_mount"):
		shield.set_meta("review_original_mount",shield.transform)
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
		sample_review_idle(seconds)
		return
	if legacy_clip in ["walk", "run"]:
		sample_review_walk(seconds,legacy_clip=="run")
		return
	if legacy_clip == "stop":
		sample_review_ready(seconds)
		return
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
	if clip=="12_Intercept":shield.transform=shield.get_meta("review_original_mount")
	else:_fit_back_shield()


func sample_spirit_bash(age: float, _camera: Camera3D) -> void:
	_neutral_fists()
	var t := clampf(age*1.15,0.,1.20)
	var forward := (skeleton.global_basis.inverse()*(get_parent() as Node3D).global_basis.z).normalized()
	var up := (skeleton.global_basis.inverse()*Vector3.UP).normalized()
	var axis := up.cross(forward).normalized()
	var r_load := smoothstep(0.,.17,t)*(1.-smoothstep(.18,.31,t))
	var r_drive := smoothstep(.18,.32,t)*(1.-smoothstep(.35,.65,t))
	var l_load := smoothstep(.30,.47,t)*(1.-smoothstep(.48,.61,t))
	var l_drive := smoothstep(.48,.62,t)*(1.-smoothstep(.74,1.17,t))
	var twist := -.58*r_load+.95*r_drive+.55*l_load-1.00*l_drive
	var hips := skeleton.find_bone("Hips")
	var reach := skeleton.get_bone_global_pose(skeleton.find_bone("RightArm")).origin.distance_to(skeleton.get_bone_global_pose(skeleton.find_bone("RightForeArm")).origin)*2.
	var feet: Array[Transform3D] = []
	for side in ["Left","Right"]:feet.append(skeleton.get_bone_global_pose(skeleton.find_bone(side+"Foot")))
	var shift := reach*(forward*(-.12*r_load+.38*r_drive-.08*l_load+.43*l_drive)-up*(.17*r_load+.13*l_load+.045*(r_drive+l_drive)))
	var parent := skeleton.get_bone_parent(hips)
	var local_shift := skeleton.get_bone_global_pose(parent).basis.inverse()*shift if parent>=0 else shift
	skeleton.set_bone_pose_position(hips,skeleton.get_bone_pose_position(hips)+local_shift)
	skeleton.set_bone_pose_rotation(hips,(Quaternion(up,twist*.23)*skeleton.get_bone_pose_rotation(hips)).normalized())
	skeleton.force_update_all_bone_transforms()
	for i in 2:
		var side: String = ["Left","Right"][i]
		var foot := skeleton.find_bone(side+"Foot")
		var goal:=feet[i].origin
		var front:=feet[i].origin.dot(forward)>feet[1-i].origin.dot(forward)
		if front:goal+=forward*reach*(.18*r_drive+.24*l_drive)
		_bash_aim(foot,[skeleton.find_bone(side+"Leg"),skeleton.find_bone(side+"UpLeg")],goal)
		var rotation := skeleton.get_bone_global_pose(foot).basis.orthonormalized().get_rotation_quaternion()
		_rotate_around_bone(foot,feet[i].basis.orthonormalized().get_rotation_quaternion()*rotation.inverse())
	_rotate_around_bone(skeleton.find_bone("Spine"),Quaternion(up,twist*.36))
	_rotate_around_bone(skeleton.find_bone("Spine01"),Quaternion(up,twist*.22))
	_rotate_around_bone(skeleton.find_bone("Spine02"),Quaternion(up,twist*.19))
	_rotate_around_bone(skeleton.find_bone("Spine"),Quaternion(axis,deg_to_rad(18.*(r_drive+l_drive)-6.*(r_load+l_load))))
	_rotate_around_bone(skeleton.find_bone("Head"),Quaternion(up,-twist*.56))
	for i in 2:
		var side: String = ["Right","Left"][i]
		var local_t := t-(.30 if i==1 else 0.)
		if local_t<0.:continue
		var arm := skeleton.find_bone(side+"Arm")
		var fore := skeleton.find_bone(side+"ForeArm")
		var hand := skeleton.find_bone(side+"Hand")
		var shoulder := skeleton.get_bone_global_pose(arm).origin
		var start := skeleton.get_bone_global_pose(hand).origin
		var length := shoulder.distance_to(skeleton.get_bone_global_pose(fore).origin)+skeleton.get_bone_global_pose(fore).origin.distance_to(start)
		var outward := shoulder-skeleton.get_bone_global_pose(skeleton.find_bone("Spine02")).origin
		outward=(outward-up*outward.dot(up)).normalized()
		var chamber := shoulder-forward*length*.28+outward*length*.56-up*length*.20
		var end := shoulder+forward*length*.97-outward*length*.07-up*length*.12
		var strike := smoothstep(.18,.32,local_t)
		var goal := chamber.lerp(end,strike)+outward*length*.07*sin(PI*strike)
		var weight := smoothstep(0.,.16,local_t)*(1.-smoothstep(.40,.82,local_t))
		_two_bone_arm(side,start.lerp(goal,weight),outward*.8-up*.45)
	for i in 2:
		var side:String=["Right","Left"][i]
		var guard_weight:=smoothstep(.44,.65,t)*(1.-smoothstep(1.0,1.20,t)) if i==0 else smoothstep(0.,.10,t)*(1.-smoothstep(.24,.34,t))
		var arm:=skeleton.find_bone(side+"Arm")
		var elbow:=skeleton.find_bone(side+"ForeArm")
		var hand:=skeleton.find_bone(side+"Hand")
		var shoulder:=skeleton.get_bone_global_pose(arm).origin
		var fist:=skeleton.get_bone_global_pose(hand).origin
		var length:=shoulder.distance_to(skeleton.get_bone_global_pose(elbow).origin)+skeleton.get_bone_global_pose(elbow).origin.distance_to(fist)
		var outward:=shoulder-skeleton.get_bone_global_pose(skeleton.find_bone("Spine02")).origin
		outward=(outward-up*outward.dot(up)).normalized()
		var guard:=shoulder+forward*length*.38-up*length*.24-outward*length*.12
		_two_bone_arm(side,fist.lerp(guard,guard_weight),outward-up*.6)
	if attachment!=null:attachment.on_skeleton_update()
	_fit_back_shield()

var review_walk_poses:Dictionary={}
var review_walk_height:=0.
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
	_neutral_fists()
	var tension:=smoothstep(.35,1.88,age)
	var brace:=smoothstep(0.,.42,age)*(1.-smoothstep(1.91,2.14,age))
	var strain:=brace*(sin(age*11.)*.010+sin(age*5.4)*.012)*tension
	var load_weight:=brace*(.82+.18*tension)
	var open_weight:=smoothstep(1.92,2.09,age)*(1.-smoothstep(2.28,2.93,age))
	var forward:Vector3=(skeleton.global_basis.inverse()*(get_parent() as Node3D).global_basis.z).normalized()
	var up:Vector3=(skeleton.global_basis.inverse()*Vector3.UP).normalized()
	var axis:=up.cross(forward).normalized()
	var hips:=skeleton.find_bone("Hips")
	var reach:=skeleton.get_bone_global_pose(skeleton.find_bone("RightArm")).origin.distance_to(skeleton.get_bone_global_pose(skeleton.find_bone("RightForeArm")).origin)*2.
	var feet:Array[Transform3D]=[]
	for side in ["Left","Right"]:feet.append(skeleton.get_bone_global_pose(skeleton.find_bone(side+"Foot")))
	var shift:=reach*(-up*(.36*load_weight+strain)-forward*.07*load_weight+forward*.045*open_weight-up*.045*open_weight)
	var parent:=skeleton.get_bone_parent(hips)
	var local_shift:=skeleton.get_bone_global_pose(parent).basis.inverse()*shift if parent>=0 else shift
	skeleton.set_bone_pose_position(hips,skeleton.get_bone_pose_position(hips)+local_shift)
	skeleton.force_update_all_bone_transforms()
	for i in 2:
		var side:String=["Left","Right"][i]
		var foot:=skeleton.find_bone(side+"Foot")
		_bash_aim(foot,[skeleton.find_bone(side+"Leg"),skeleton.find_bone(side+"UpLeg")],feet[i].origin)
		var rotation:=skeleton.get_bone_global_pose(foot).basis.orthonormalized().get_rotation_quaternion()
		_rotate_around_bone(foot,feet[i].basis.orthonormalized().get_rotation_quaternion()*rotation.inverse())
	var lean:=deg_to_rad(23.*load_weight-10.*open_weight+strain*90.)
	_rotate_around_bone(skeleton.find_bone("Spine"),Quaternion(axis,lean*.50))
	_rotate_around_bone(skeleton.find_bone("Spine02"),Quaternion(axis,lean*.50))
	_rotate_around_bone(skeleton.find_bone("Head"),Quaternion(axis,deg_to_rad(11.)*load_weight-deg_to_rad(3.)*open_weight))
	for side in ["Right","Left"]:
		var arm:=skeleton.find_bone(side+"Arm")
		var elbow:=skeleton.find_bone(side+"ForeArm")
		var hand:=skeleton.find_bone(side+"Hand")
		var shoulder:=skeleton.get_bone_global_pose(arm).origin
		var start:=skeleton.get_bone_global_pose(hand).origin
		var length:=shoulder.distance_to(skeleton.get_bone_global_pose(elbow).origin)+skeleton.get_bone_global_pose(elbow).origin.distance_to(start)
		var outward:=shoulder-skeleton.get_bone_global_pose(skeleton.find_bone("Spine02")).origin
		outward=(outward-up*outward.dot(up)).normalized()
		var chamber:=shoulder+forward*length*.43+outward*length*.06-up*length*.42
		var broad:=shoulder+forward*length*.12+outward*length*.53-up*length*.48
		var goal:=start.lerp(chamber,load_weight).lerp(broad,open_weight)
		_two_bone_arm(side,goal,outward-up*.52)
	if attachment!=null:attachment.on_skeleton_update()
	_fit_back_shield()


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


func sample_review_walk(age:float, running := false)->void:
	var clip: String = CLIPS.run if running else CLIPS.walk
	var span := authored_length(clip)
	sample_authored(clip,fposmod(age,span))
	review_walk_poses.clear()
	for i in skeleton.get_bone_count():review_walk_poses[skeleton.get_bone_name(i)]=skeleton.get_bone_pose(i)
	review_walk_height=travel.position.y
	_neutral_fists()
	for i in skeleton.get_bone_count():
		var name:=skeleton.get_bone_name(i)
		if review_walk_poses.has(name):skeleton.set_bone_pose(i,review_walk_poses[name])
	travel.position.y=review_walk_height
	skeleton.force_update_all_bone_transforms()
	for side in ["Left","Right"]:_align_fist_axis(side)
	if attachment!=null:attachment.on_skeleton_update()
	_fit_back_shield()

func sample_review_ready(age:float)->void:
	_neutral_fists()
	var weight:=smoothstep(0.,.44,age)
	for i in skeleton.get_bone_count():
		var name:=skeleton.get_bone_name(i)
		if review_walk_poses.has(name):
			skeleton.set_bone_pose(i,review_walk_poses[name].interpolate_with(skeleton.get_bone_pose(i),weight))
	travel.position.y=lerpf(review_walk_height,travel.position.y,weight)
	skeleton.force_update_all_bone_transforms()
	for side in ["Left","Right"]:_align_fist_axis(side)
	if attachment!=null:attachment.on_skeleton_update()
	_fit_back_shield()

func sample_review_idle(age:float)->void:
	_neutral_fists()
	var forward := (skeleton.global_basis.inverse()*(get_parent() as Node3D).global_basis.z).normalized()
	var up := (skeleton.global_basis.inverse()*Vector3.UP).normalized()
	var axis:=up.cross(forward).normalized()
	_rotate_around_bone(skeleton.find_bone("Spine02"),Quaternion(axis,deg_to_rad(.65*sin(age*2.2))))
	if attachment!=null:attachment.on_skeleton_update()
	_fit_back_shield()

func _neutral_fists()->void:
	sample_authored("09_RightGuard",.85,_get_spirit_guard())
	var forward := (skeleton.global_basis.inverse()*(get_parent() as Node3D).global_basis.z).normalized()
	var up := (skeleton.global_basis.inverse()*Vector3.UP).normalized()
	for side in ["Right","Left"]:
		var arm:=skeleton.find_bone(side+"Arm")
		var elbow:=skeleton.find_bone(side+"ForeArm")
		var hand:=skeleton.find_bone(side+"Hand")
		var shoulder:=skeleton.get_bone_global_pose(arm).origin
		var length:=shoulder.distance_to(skeleton.get_bone_global_pose(elbow).origin)+skeleton.get_bone_global_pose(elbow).origin.distance_to(skeleton.get_bone_global_pose(hand).origin)
		var outward:=shoulder-skeleton.get_bone_global_pose(skeleton.find_bone("Spine02")).origin
		outward=(outward-up*outward.dot(up)).normalized()
		var goal:=shoulder+forward*length*.30+outward*length*.14-up*length*.40
		_two_bone_arm(side,goal,outward-up*.8)
	if attachment!=null:attachment.on_skeleton_update()
	_fit_back_shield()


var back_shield_scale := Vector3.ZERO
var back_spine_rest := Basis.IDENTITY
var back_initialized := false
func _fit_back_shield() -> void:
	if skeleton==null or shield==null:return
	var joint := skeleton.find_bone("Spine02")
	var current := skeleton.get_bone_global_pose(joint)
	if not back_initialized:
		back_shield_scale=shield.global_basis.get_scale()
		back_spine_rest=skeleton.get_bone_global_rest(joint).basis.orthonormalized()
		back_initialized=true
	var delta := current.basis.orthonormalized()*back_spine_rest.inverse()
	var forward := (skeleton.global_basis.inverse()*(get_parent() as Node3D).global_basis.z).normalized()
	var up := (skeleton.global_basis.inverse()*Vector3.UP).normalized()
	var reach := skeleton.get_bone_global_pose(skeleton.find_bone("RightArm")).origin.distance_to(skeleton.get_bone_global_pose(skeleton.find_bone("RightForeArm")).origin)*2.
	var normal := (skeleton.global_basis*(delta*-forward)).normalized()
	var upright := (skeleton.global_basis*(delta*up)).normalized()
	var across := upright.cross(normal).normalized()
	upright=normal.cross(across).normalized()
	var center := skeleton.to_global(current.origin+delta*(-forward*reach*.60+up*reach*.20))
	var world_reach:float=(skeleton.global_basis*up*reach).length()
	for shoulder_name in ["LeftArm","RightArm","Spine02"]:
		var shoulder_point:=skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(shoulder_name)).origin)
		var gap:float=(shoulder_point-center).dot(normal)+world_reach*.24
		if gap>0.:center+=normal*gap
	shield.global_transform=Transform3D(Basis(across,upright,normal).scaled(back_shield_scale),center)


func _two_bone_arm(side: String, goal: Vector3, pole: Vector3) -> void:
	var arm := skeleton.find_bone(side+"Arm")
	var elbow := skeleton.find_bone(side+"ForeArm")
	var hand := skeleton.find_bone(side+"Hand")
	var a := skeleton.get_bone_global_pose(arm).origin
	var b := skeleton.get_bone_global_pose(elbow).origin
	var c := skeleton.get_bone_global_pose(hand).origin
	var l1 := a.distance_to(b)
	var l2 := b.distance_to(c)
	var ray := goal-a
	var d := clampf(ray.length(),absf(l1-l2)+.01,(l1+l2)*.97)
	var direction := ray.normalized()
	var tangent := (pole-direction*pole.dot(direction)).normalized()
	var x := (l1*l1-l2*l2+d*d)/(2.*d)
	var y := sqrt(maxf(0.,l1*l1-x*x))
	var desired_elbow := a+direction*x+tangent*y
	var old_fore := skeleton.get_bone_global_pose(elbow).basis.orthonormalized().get_rotation_quaternion()
	var old_hand := skeleton.get_bone_global_pose(hand).basis.orthonormalized().get_rotation_quaternion()
	var relative := old_fore.inverse()*old_hand
	_rotate_around_bone(arm,Quaternion((b-a).normalized(),(desired_elbow-a).normalized()))
	b=skeleton.get_bone_global_pose(elbow).origin
	c=skeleton.get_bone_global_pose(hand).origin
	_rotate_around_bone(elbow,Quaternion((c-b).normalized(),(a+direction*d-b).normalized()))
	var fore_rotation := skeleton.get_bone_global_pose(elbow).basis.orthonormalized().get_rotation_quaternion()
	var current_hand := skeleton.get_bone_global_pose(hand).basis.orthonormalized().get_rotation_quaternion()
	_rotate_around_bone(hand,fore_rotation*relative*current_hand.inverse())
	_align_fist_axis(side)

func _align_fist_axis(side:String)->void:
	var elbow:=skeleton.find_bone(side+"ForeArm")
	var hand:=skeleton.find_bone(side+"Hand")
	var forearm:=skeleton.get_bone_global_pose(hand).origin-skeleton.get_bone_global_pose(elbow).origin
	var knuckle:=skeleton.get_bone_global_pose(hand).basis.y
	if forearm.length_squared()<.0001 or knuckle.length_squared()<.0001:return
	# Close the mesh's original guard-pose wrist bend. Only roll remains free.
	_rotate_around_bone(hand,Quaternion(knuckle.normalized(),forearm.normalized()))



func sample_review_parry(age:float,phase:float,successful:bool,anticipating:bool=false,ultimate:bool=false)->void:
	_neutral_fists()
	var guard:=smoothstep(0.,.26,age)
	var variant:="1"
	var stamp_t:=clampf((age-1.48)/(.14 if ultimate else .17),0.,1.)
	var raise_weight:=smoothstep(.28,1.35,age)
	var stamp:=stamp_t*stamp_t
	var pull:=smoothstep(.22,.41,age)
	if ultimate:guard*=1.-smoothstep(2.22,2.91,age)
	elif successful:guard*=1.-smoothstep(1.12,1.68,phase)
	elif not anticipating:guard*=1.-smoothstep(1.10,1.55,age)
	var recoil:=smoothstep(0.,.09,phase)*(1.-smoothstep(.17,.29,phase)) if successful else 0.
	var drive:=smoothstep(.18,.31,phase)*(1.-smoothstep(.43,.92,phase)) if successful else 0.
	var forward:Vector3=(skeleton.global_basis.inverse()*(get_parent() as Node3D).global_basis.z).normalized()
	var up:Vector3=(skeleton.global_basis.inverse()*Vector3.UP).normalized()
	var axis:=up.cross(forward).normalized()
	var hips:=skeleton.find_bone("Hips")
	var hip_base:=skeleton.get_bone_global_pose(hips).origin
	var reach:=skeleton.get_bone_global_pose(skeleton.find_bone("RightArm")).origin.distance_to(skeleton.get_bone_global_pose(skeleton.find_bone("RightForeArm")).origin)*2.
	var world_reach:float=(skeleton.global_basis*up*reach).length()
	var feet:Array[Transform3D]=[]
	for side in ["Left","Right"]:feet.append(skeleton.get_bone_global_pose(skeleton.find_bone(side+"Foot")))
	var ground_y:=minf(skeleton.to_global(feet[0].origin).y,skeleton.to_global(feet[1].origin).y)-world_reach*.09
	var from_shield:=shield.global_transform
	var shield_scale:=shield.global_basis.get_scale()
	# Recover the original hand socket's grip offset, then detach its visual pose
	# from wrist roll so the plate can stay vertical against the ground.
	if shield.has_meta("review_original_mount"):shield.transform=shield.get_meta("review_original_mount")
	if attachment!=null:attachment.on_skeleton_update()
	var right_grip:=shield.to_local(skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone("RightHand")).origin))
	var bounds:=_review_shield_bounds()
	var normal:=skeleton.global_basis*forward
	normal=Vector3(normal.x,0.,normal.z).normalized()
	var across:=Vector3.UP.cross(normal).normalized()
	var basis:=Basis(across,Vector3.UP,normal).scaled(shield_scale)
	var base_center:=skeleton.to_global(hip_base)+normal*world_reach*((.66 if variant=="1" else .91-.46*pull-.055*recoil)+.11*drive)
	var lift:=(.10+(1.10 if ultimate else .90)*raise_weight)*(1.-stamp)
	base_center.y=ground_y+bounds.size.y*shield_scale.y*.5+(.006+lift*guard)*world_reach
	shield.set_meta("review_ground_point",Vector3(base_center.x,ground_y,base_center.z))
	var planted:=Transform3D(basis,base_center-basis*bounds.get_center())
	var plate:=from_shield.interpolate_with(planted,guard)
	plate.origin+=across*world_reach*.32*sin(PI*guard)+Vector3.UP*world_reach*.08*sin(PI*guard)
	var seat:float=(.14-.14*raise_weight*(1.-stamp)+(.42 if ultimate else .36)*stamp)*guard
	var set_back:float=.065*guard if variant=="1" else (-.045+.19*pull)*guard
	var shift:=reach*(-up*(seat+.035*recoil)-forward*(set_back+.060*recoil)+forward*(.13*drive+(.065*stamp*guard if ultimate else 0.)))
	var parent:=skeleton.get_bone_parent(hips)
	var local_shift:=skeleton.get_bone_global_pose(parent).basis.inverse()*shift if parent>=0 else shift
	skeleton.set_bone_pose_position(hips,skeleton.get_bone_pose_position(hips)+local_shift)
	skeleton.force_update_all_bone_transforms()
	for i in 2:
		var side:String=["Left","Right"][i]
		var foot:=skeleton.find_bone(side+"Foot")
		var goal:=feet[i].origin
		if feet[i].origin.dot(forward)>feet[1-i].origin.dot(forward):goal+=forward*reach*(.045*drive+(.10 if ultimate else .070)*guard*(stamp if variant=="1" else pull))
		_bash_aim(foot,[skeleton.find_bone(side+"Leg"),skeleton.find_bone(side+"UpLeg")],goal)
		var rotation:=skeleton.get_bone_global_pose(foot).basis.orthonormalized().get_rotation_quaternion()
		_rotate_around_bone(foot,feet[i].basis.orthonormalized().get_rotation_quaternion()*rotation.inverse())
	var lean:=deg_to_rad((8.-17.*raise_weight*(1.-stamp)+14.*stamp)*guard-4.*recoil+8.*drive)
	_rotate_around_bone(skeleton.find_bone("Spine"),Quaternion(axis,lean*.55))
	_rotate_around_bone(skeleton.find_bone("Spine02"),Quaternion(axis,lean*.45))
	_rotate_around_bone(skeleton.find_bone("Head"),Quaternion(axis,-lean*.66))
	for side in ["Right","Left"]:
		var arm:=skeleton.find_bone(side+"Arm")
		var hand:=skeleton.find_bone(side+"Hand")
		var start:=skeleton.get_bone_global_pose(hand).origin
		var shoulder:=skeleton.get_bone_global_pose(arm).origin
		var outward:=shoulder-skeleton.get_bone_global_pose(skeleton.find_bone("Spine02")).origin
		outward=(outward-up*outward.dot(up)).normalized()
		var world_goal:Vector3=planted*right_grip
		if side=="Left":world_goal=base_center-across*world_reach*.17+Vector3.UP*world_reach*.12-normal*world_reach*.15
		var goal:=skeleton.to_local(world_goal)
		_two_bone_arm(side,start.lerp(goal,guard),outward*.80-up*.45)
	if attachment!=null:attachment.on_skeleton_update()
	shield.global_transform=plate

func _review_shield_bounds()->AABB:
	if shield.has_meta("review_plate_bounds"):return shield.get_meta("review_plate_bounds")
	var box:=AABB()
	var found:=false
	for part in shield.find_children("*","MeshInstance3D",true,false):
		var mesh_box:AABB=part.get_aabb()
		for i in 8:
			var corner:=mesh_box.position+Vector3(mesh_box.size.x if i&1 else 0.,mesh_box.size.y if i&2 else 0.,mesh_box.size.z if i&4 else 0.)
			var point:=shield.to_local(part.global_transform*corner)
			if not found:box=AABB(point,Vector3.ZERO);found=true
			else:box=box.expand(point)
	shield.set_meta("review_plate_bounds",box)
	return box


func sample_review_slam(age:float)->void:
	sample_review_parry(age,-INF,false,true,true)
