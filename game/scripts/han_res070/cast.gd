extends Node2D

const Han := preload("res://battlefield_reset/han_motion/han_motion_viewer.gd")
const SkillAvatar := preload("skill/summon.gd")
const Blast := preload("skill/impact.gd")
const UltimateAvatar := preload("ultimate/summon.gd")
const Rain := preload("ultimate/rain.gd")
const SKILL_HIT := 1.70
const SKILL_END := 2.87
const ULTIMATE_HIT := 1.30
const ULTIMATE_END := 2.93
const BASIC_SOUND := "res070_han_basic"
const SKILL_SOUND := "res070_han_skill"
const ULTIMATE_SOUND := "res070_han_chain"

var active := false
var ultimate: bool
var started: float
var contact_at := -1.0
var target: Vector2
var model: Han
var camera: Camera3D
var project: Callable
var avatar: Node2D
var impact: Node2D
var feet: Array[Transform3D] = []
var ready_at: float

func begin(chain: bool, started_at: float, ready_clock: float, source: Han, lens: Camera3D, projection: Callable, goal: Vector2, front_depth: int) -> void:
	ultimate = chain
	started = started_at
	ready_at = ready_clock
	model = source
	camera = lens
	project = projection
	target = goal
	active = true
	var field := get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
	var unit := field.size.x / 1333.0
	if chain:
		avatar = UltimateAvatar.new()
		impact = Rain.new()
		add_child(avatar)
		avatar.setup("res://scripts/han_res070/ultimate",field,unit)
		avatar.smoke.z_index = front_depth-1
		avatar.body.z_index = front_depth
		add_child(impact)
		impact.z_index = front_depth-2
		impact.setup(field,goal)
	else:
		avatar = SkillAvatar.new()
		impact = Blast.new()
		add_child(avatar)
		avatar.setup("res://scripts/han_res070/skill",field,unit)
		avatar.body.z_index = front_depth
		avatar.floor_target = goal
		add_child(impact)
		impact.position = goal
		impact.setup("res://scripts/han_res070/skill",field.size.x)
	model.show_battle_ready(ready_at)
	for side in ["Left","Right"]:
		feet.append(model.bone_world(model.rig.find_bone(side+"Foot")))

func follow_target(goal: Vector2) -> void:
	if not active or contact_at >= 0.0 or not goal.is_finite(): return
	target = goal
	if ultimate:
		impact.target = goal
		impact.shafts[-1].at = goal
	else:
		avatar.floor_target = goal
		impact.position = goal

func hit(clock: float) -> void:
	if not active or contact_at >= 0.0: return
	contact_at = clock
	if ultimate: impact.main_contact = _ultimate_time(clock-started)

func _ultimate_time(age: float) -> float:
	if age <= ULTIMATE_HIT: return age*2.466666667/ULTIMATE_HIT
	return lerpf(2.466666667,5.66,(age-ULTIMATE_HIT)/(ULTIMATE_END-ULTIMATE_HIT))

func sample(clock: float, pose_actor := true) -> void:
	if not active: return
	var age := maxf(0.0,clock-started)
	if age >= (ULTIMATE_END if ultimate else SKILL_END):
		cancel()
		return
	if not is_instance_valid(model) or not is_instance_valid(camera):
		cancel()
		return
	var time := _ultimate_time(age) if ultimate else age * 2.233333333 / SKILL_HIT
	if pose_actor: model.show_battle_ready(ready_at+(maxf(0.0,time-4.18) if ultimate else age))
	var grip := model.bone_world(model.hand_index).affine_inverse()*model.approved_weapon.global_transform
	if ultimate:
		var absorb := smoothstep(.15,.87,time)*(1.0-smoothstep(2.92,4.18,time))
		if pose_actor and absorb > .0001:
			_brace(absorb*(1.0-.15*smoothstep(.86,1.32,time)))
			model.approved_weapon.global_transform = model.bone_world(model.hand_index)*grip
		var hip: Vector2 = project.call(model.bone_world(model.rig.find_bone("Hips")).origin)
		var screen := get_global_transform_with_canvas()
		var lowered := screen.affine_inverse()*(screen*hip+Vector2.DOWN*50.0*get_viewport_rect().size.y/720.0)
		avatar.sample(time,lowered,lowered,0.0,1.70)
		impact.sample(time)
	else:
		var weight := smoothstep(.04,.48,time)*(1.0-smoothstep(.65,1.15,time))
		if pose_actor and weight > .0001:
			var axis := camera.global_basis.z
			_rotate_bone("Spine",axis,deg_to_rad(-3.)*weight)
			_rotate_bone("RightForeArm",axis,deg_to_rad(9.)*weight)
			_rotate_bone("LeftForeArm",axis,deg_to_rad(5.)*weight)
			model.approved_weapon.global_transform = model.bone_world(model.hand_index)*grip
		var spine: Vector2 = project.call(model.bone_world(model.rig.find_bone("Spine")).origin)
		var tip: Vector2 = project.call(model.approved_weapon.to_global(Han.APPROVED_BLADE_TIP))
		avatar.sample(time,spine,tip,weight,1.70)
		impact.sample((clock-contact_at)*1.50/(SKILL_END-SKILL_HIT) if contact_at >= 0.0 else -1.0)

func cancel() -> void:
	active = false
	hide()
	queue_free()

func _rotate_bone(joint: String, axis: Vector3, angle: float) -> void:
	var bone := model.rig.find_bone(joint)
	if bone < 0: return
	var pose := model.bone_world(bone)
	pose.basis = Basis(axis.normalized(),angle)*pose.basis
	model.rig.set_bone_global_pose(bone,model.rig.global_transform.affine_inverse()*pose)
	model.rig.force_update_all_bone_transforms()

func _brace(amount: float) -> void:
	var rig := model.rig
	var hip := rig.find_bone("Hips")
	var pelvis := model.bone_world(hip)
	var leg := pelvis.origin.distance_to(feet[0].origin)
	var side := camera.global_basis.x.normalized()
	side.y = 0.0
	pelvis.origin += (Vector3.DOWN*.135-side.normalized()*.044)*leg*amount
	rig.set_bone_global_pose(hip,rig.global_transform.affine_inverse()*pelvis)
	rig.force_update_all_bone_transforms()
	model._plant_duel_boot("Left",feet[0])
	model._plant_duel_boot("Right",feet[1])
	_rotate_bone("Spine",camera.global_basis.z,-.095*amount)
