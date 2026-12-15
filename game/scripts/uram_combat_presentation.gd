extends Node3D
## The gameplay driver owns timing and targeting. All poses use one V10 skin.
const MODEL := "res://scripts/uram146/uram.scn"
const SHIELD_RIM := .508
const BASH_IMPACT := 24.0/30.0
const TAUNT_IMPACT := 47.0/30.0
const PARRY_IMPACT := 38.0/30.0
const READY := 56.0/30.0
const CLIPS := {
	"hit_reaction":"13_Hit", "heavy_hit":"14_HeavyHit", "knockdown":"15_Knockdown",
	"stand":"16_Stand", "req045_death":"17_Death", "stop":"08_Stop",
	"club_attack":"10_UramDouble", "req047_club_slam":"11_Taunt",
	"10_SingleBash":"10_UramDouble", "11_GroundPress":"11_Taunt"
}
var skeleton: Skeleton3D
var shield: Node3D
var animation: AnimationPlayer
var body: MeshInstance3D
var back: Transform3D
var spine: int
var right: int
var left: int

var guard_curve=preload("res://scripts/retouch170/guard.json").data
func _ready() -> void:
	var model := (load(MODEL) as PackedScene).instantiate()
	add_child(model)
	model.scale = Vector3.ONE*.935
	skeleton = model.find_children("*","Skeleton3D",true,false)[0]
	animation = model.find_children("*","AnimationPlayer",true,false)[0]
	preload("res://scripts/retouch170/clips.gd").bind(animation,skeleton,preload("res://scripts/retouch170/uram.res"),true)
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	body = model.find_child("Mesh_0",true,false)
	shield = model.find_child("Uram_Large_Shield",true,false)
	spine = skeleton.find_bone("Spine")
	right = skeleton.find_bone("RightHand")
	left = skeleton.find_bone("LeftHand")
	back = skeleton.get_bone_global_rest(spine).affine_inverse()*Transform3D(Basis(Vector3.UP,PI),Vector3(0,1.05,-.311))
	sample_review_ready(0.)

func _pose(clip:String, age:float, loop:=false) -> void:
	if animation.assigned_animation != clip:
		skeleton.reset_bone_poses()
		animation.play(clip,0.)
		animation.advance(0.)
	var length := animation.current_animation_length
	animation.seek(fposmod(age,length) if loop else clampf(age,0.,length),true)
	skeleton.force_update_all_bone_transforms()
	body.set_blend_shape_value(0,0. if clip in ["01_Idle","13_Hit","14_HeavyHit","17_Death"] else 1.)
	shield.global_transform = skeleton.global_transform*skeleton.get_bone_global_pose(spine)*back

func authored_length(clip:String) -> float:
	if clip=="12_Intercept":return 2.95
	return animation.get_animation(CLIPS.get(clip,clip)).length

func sample(clip:String, seconds:float) -> void:
	match clip:
		"walk","run":sample_review_walk(seconds,clip=="run")
		"parry","req045_shield_counter","req045_shield_guard":sample_review_parry(seconds,-INF,false,true)
		"idle":sample_review_idle(seconds)
		_:sample_authored(clip,seconds)

func sample_authored(clip:String,seconds:float) -> void:
	if clip=="12_Intercept":
		sample_review_parry(seconds,seconds-PARRY_IMPACT,seconds>=PARRY_IMPACT,true)
	elif CLIPS.has(clip) or animation.has_animation(clip):
		_pose(CLIPS.get(clip,clip),seconds)
	else:sample_review_ready(0.)

func sample_review_walk(age:float,running:=false) -> void:
	_pose("07_Run" if running else "06_Walk",age,true)

func sample_review_ready(_age:float) -> void:
	_pose("09_Ready",READY)

func sample_review_idle(age:float) -> void:
	sample_review_ready(age)

func sample_spirit_bash(age:float,clip:String) -> void:
	_pose(clip,age*1.15)

func sample_spirit_taunt(age:float) -> void:
	_pose("11_Taunt",age)

func sample_review_slam(age:float) -> void:
	_pose("12_Slam",age)
	var amount:=smoothstep(0.,.31,age)*(1.-smoothstep(2.21,2.93,age))
	var hands:=(skeleton.get_bone_global_pose(right).origin+skeleton.get_bone_global_pose(left).origin)*.5
	var front:=Transform3D(Basis.IDENTITY,hands+Vector3(0,-.068,.135))
	var socket:=skeleton.get_bone_global_pose(spine)
	var local:=socket*back.interpolate_with(socket.affine_inverse()*front,amount)
	local.origin+=Vector3(-.69,.14,0)*sin(amount*PI)
	shield.global_transform=skeleton.global_transform*local
	if age>=1.62 and age<2.21:
		shield.set_meta("review_ground_point",skeleton.to_global(Vector3(local.origin.x,0.,local.origin.z)))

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


func _rotate_around_bone(joint: int, delta: Quaternion) -> void:
	var parent_pose := skeleton.get_bone_global_pose(skeleton.get_bone_parent(joint))
	var parent_rotation := parent_pose.basis.orthonormalized().get_rotation_quaternion()
	var pose := skeleton.get_bone_pose_rotation(joint)
	skeleton.set_bone_pose_rotation(joint, (parent_rotation.inverse() * delta * parent_rotation * pose).normalized())
	skeleton.force_update_all_bone_transforms()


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
	sample_review_ready(age)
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
	if successful and phase>=0. and phase<1.2:
		var t:=phase*60.
		var f:=floori(t)
		recoil=lerpf(guard_curve[f][0],guard_curve[f+1][0],t-f)
		drive=lerpf(guard_curve[f][1],guard_curve[f+1][1],t-f)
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
	# V10 carries the shield on the spine. Use a grip on each side of the plate.
	var right_grip:=Vector3(.16,.06,-.10)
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
	_rotate_around_bone(skeleton.find_bone("Spine"),Quaternion(axis,lean))
	_rotate_around_bone(skeleton.find_bone("Head"),Quaternion(axis,-lean*.66))
	for side in ["Right","Left"]:
		var arm:=skeleton.find_bone(side+"Arm")
		var hand:=skeleton.find_bone(side+"Hand")
		var start:=skeleton.get_bone_global_pose(hand).origin
		var shoulder:=skeleton.get_bone_global_pose(arm).origin
		var outward:=shoulder-skeleton.get_bone_global_pose(skeleton.find_bone("Spine")).origin
		outward=(outward-up*outward.dot(up)).normalized()
		var world_goal:Vector3=planted*right_grip
		if side=="Left":world_goal=base_center-across*world_reach*.17+Vector3.UP*world_reach*.12-normal*world_reach*.15
		var goal:=skeleton.to_local(world_goal)
		_two_bone_arm(side,start.lerp(goal,guard),outward*.80-up*.45)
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
