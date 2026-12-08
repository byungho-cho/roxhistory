extends Node2D

const Han := preload("res://battlefield_reset/han_motion/han_motion_viewer.gd")
const Quickdraw := preload("res://scripts/field_quickdraw/quickdraw.gd")
const HuntQuickdraw := preload("res://scripts/han_hunt_motion/quickdraw.gd")
const UltimateAvatar := preload("ultimate/summon.gd")
const Rain := preload("ultimate/rain.gd")
const SKILL_HIT := Quickdraw.CONTACT / 30.0
const SKILL_END := 3.0
const ULTIMATE_HIT := 1.30
const ULTIMATE_END := 2.93
const BASIC_SOUND := "res070_han_basic"
const SKILL_SOUND := "res070_han_skill"
const ULTIMATE_SOUND := "res070_han_chain"

const Tempo := preload("res://scripts/combat_action_tempo.gd")
var tempo:=1.0
var active := false
var ultimate: bool
var approved_hunt_motion := false
var effect_level := 0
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
var summon_anchor := Vector2.ZERO

func begin(chain: bool, started_at: float, ready_clock: float, source: Han, lens: Camera3D, projection: Callable, goal: Vector2, front_depth: int) -> void:
	ultimate = chain
	tempo=Tempo.rate("hangyeol","chain" if chain else "skill")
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
		# Presentation anchor is captured once. Moving targets still drive the
		# actual rain contact, never the guardian's screen-space staging.
		summon_anchor = Vector2(field.position.x + field.size.x * .65, goal.y)
		avatar = UltimateAvatar.new()
		impact = Rain.new()
		add_child(avatar)
		avatar.setup("res://scripts/han_res070/ultimate",field,unit)
		avatar.smoke.z_index = -1
		add_child(impact)
		impact.z_index = front_depth-2
		impact.setup(field,goal)
		avatar.fade_start = impact.fall_starts_at()
	else:
		avatar = HuntQuickdraw.new() if approved_hunt_motion else Quickdraw.new()
		add_child(avatar)
		avatar.setup(model,camera,project,goal,ready_at,front_depth)
	model.show_battle_ready(ready_at)
	for side in ["Left","Right"]:
		feet.append(model.bone_world(model.rig.find_bone(side+"Foot")))

func set_caster_depth(depth: int) -> void:
	if ultimate and is_instance_valid(avatar): avatar.z_index = depth - 1

func follow_target(goal: Vector2) -> void:
	if not active or contact_at >= 0.0 or not goal.is_finite(): return
	target = goal
	if ultimate:
		impact.target = goal
		impact.shafts[-1].at = goal
	else:
		avatar.goal = goal

func hit(clock: float) -> void:
	if not active or contact_at >= 0.0: return
	contact_at = clock
	if ultimate: impact.main_contact = _ultimate_time((clock-started)*tempo)

func _ultimate_time(age: float) -> float:
	if age <= ULTIMATE_HIT: return age*2.466666667/ULTIMATE_HIT
	return lerpf(2.466666667,5.66,(age-ULTIMATE_HIT)/(ULTIMATE_END-ULTIMATE_HIT))

func action_age(clock:float)->float:
	return maxf(0.0,clock-started)*tempo

func sample(clock: float, pose_actor := true) -> void:
	if not active: return
	var age := maxf(0.0,clock-started)*tempo
	if age >= (ULTIMATE_END if ultimate else SKILL_END):
		cancel()
		return
	if not is_instance_valid(model) or not is_instance_valid(camera):
		cancel()
		return
	var time := _ultimate_time(age) if ultimate else age
	if pose_actor: model.show_battle_ready(ready_at+(maxf(0.0,time-4.18) if ultimate else age))
	var grip := model.bone_world(model.hand_index).affine_inverse()*model.approved_weapon.global_transform
	if ultimate:
		var absorb := smoothstep(.15,.87,time)*(1.0-smoothstep(2.92,4.18,time))
		if pose_actor and absorb > .0001:
			_brace(absorb*(1.0-.15*smoothstep(.86,1.32,time)))
			model.approved_weapon.global_transform = model.bone_world(model.hand_index)*grip
		avatar.set("show_spirit", effect_level == 0)
		avatar.sample(time,summon_anchor,summon_anchor,0.0,1.70)
		avatar.visible = effect_level < 2
		impact.sample(time)
		impact.visible = effect_level < 2
	else:
		avatar.set("show_spirit", effect_level == 0)
		if approved_hunt_motion:
			avatar.set("show_effects", effect_level < 2)
			avatar.sample_pose(age, pose_actor)
		else:
			avatar.visible = effect_level < 2
			avatar.sample_pose(age)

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
