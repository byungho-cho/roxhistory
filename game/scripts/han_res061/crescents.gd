extends Node2D

const Han := preload("res://battlefield_reset/han_motion/han_motion_viewer.gd")
const BasicWave := preload("basic_crescent.gd")
const SkillWave := preload("skill_crescent.gd")
const SkillTrail := preload("skill_trail.gd")
const BasicPose := preload("res://scripts/han_res066/basic_pose.gd")
const SingleCut := preload("single_cut.gd")
const BASIC_POSE_FOLLOW_START := 3./30.
const BASIC_RELEASE := .12
const BASIC_FLIGHT_SECONDS := 7./30. - BASIC_RELEASE
const BASIC_IMPACT := BASIC_RELEASE + BASIC_FLIGHT_SECONDS
const SKILL_RELEASE := 14.0 / 30.0
const APPROVED_FRAME_ZOOM := .72

var projection: Callable
var basic: BasicWave
var skill: SkillWave
var trail: SkillTrail
var cut: SingleCut
var basic_pose: BasicPose
var action := ""
var launched := false
var basic_burst_at := -1.0
var skill_burst_at := -1.0
var scale_factor := 1.0
var planted_pose: Dictionary[int, Transform3D] = {}
var planted_hips := Transform3D.IDENTITY

func configure(project: Callable, frame_zoom: float, wave_z: int, trail_z: int, res066 := false, approved_hunt := false) -> void:
	projection = project
	scale_factor = APPROVED_FRAME_ZOOM / frame_zoom
	basic = BasicWave.new()
	basic.scale = Vector2.ONE * scale_factor
	basic.z_index = wave_z
	add_child(basic)
	basic.show_approved_projectile = approved_hunt
	if not approved_hunt:
		basic.add_child(preload("res://scripts/han_res070/basic/spirit_face.gd").new())
	skill = SkillWave.new()
	skill.scale = Vector2.ONE * scale_factor
	skill.z_index = wave_z
	add_child(skill)
	trail = SkillTrail.new()
	trail.projection = projection
	trail.z_index = trail_z
	add_child(trail)
	cut = SingleCut.new()
	if res066:
		cut.apply_res066_timing()
		basic_pose = BasicPose.new()

func begin_basic(model: Han, ready_time: float) -> void:
	finish_pose()
	basic_burst_at = -1.0
	basic.impact = -1.0
	basic.queue_redraw()
	action = "basic"
	if basic_pose != null:
		basic_pose.fist_pose.clear()
	model.show_battle_ready(ready_time)
	var rig := model.rig
	planted_hips = model.bone_world(rig.find_bone("Hips"))
	planted_pose.clear()
	for name in ["Hips","LeftUpLeg","LeftLeg","LeftFoot","LeftToeBase",
			"RightUpLeg","RightLeg","RightFoot","RightToeBase"]:
		var bone := rig.find_bone(name)
		if bone >= 0: planted_pose[bone] = rig.get_bone_pose(bone)

func sample_basic(model: Han, age: float, target: Vector2, camera: Camera3D = null) -> void:
	if action != "basic": return
	var rig := model.rig
	var grip := model.bone_world(model.hand_index).affine_inverse() * model.approved_weapon.global_transform
	for bone in planted_pose: rig.set_bone_pose(bone, planted_pose[bone])
	rig.set_bone_global_pose(rig.find_bone("Hips"), rig.global_transform.affine_inverse() * planted_hips)
	rig.force_update_all_bone_transforms()
	model.approved_weapon.global_transform = model.bone_world(model.hand_index) * grip
	if basic_pose != null and camera != null and age >= BASIC_POSE_FOLLOW_START:
		basic_pose.follow(model, camera, age - BASIC_POSE_FOLLOW_START)
	if not target.is_finite() or age >= BASIC_IMPACT: return
	var tip: Vector2 = projection.call(model.approved_weapon.to_global(Han.APPROVED_BLADE_TIP))
	tip /= scale_factor
	target /= scale_factor
	if age < BASIC_RELEASE: return
	var phase := clampf((age - BASIC_RELEASE) / BASIC_FLIGHT_SECONDS, 0.0, 1.0) if launched else 0.0
	if not launched:
		launched = true
		basic.born = tip
		basic.normal = tip.direction_to(target)
		basic.impact = -1.0
		basic_burst_at = -1.0
	basic.target = target
	basic.travel = phase
	basic.pos = basic.born.lerp(target, phase) + Vector2.UP * (4.0 * sin(PI * phase))
	basic.queue_redraw()

func begin_skill() -> void:
	finish_pose()
	action = "skill"

func sample_skill(model: Han, camera: Camera3D, ready_time: float, clock: float, age: float, target: Vector2) -> void:
	var frame := age * 30.0
	cut.sample(model, camera, ready_time, frame)
	var blade := model.approved_weapon
	var tip := blade.to_global(Han.APPROVED_BLADE_TIP)
	var edge := blade.to_global(Han.APPROVED_BLADE_EDGE)
	var lit := frame >= 14.8 and frame <= 23.1
	var strip := PackedVector3Array([edge.lerp(tip, -.70), tip]) if lit else PackedVector3Array()
	trail.record(clock, 1 if lit else 0, strip, .82)
	if not target.is_finite() or age < SKILL_RELEASE - .00001 or age >= Han.DUEL_COMBO_IMPACT: return
	var point: Vector2 = projection.call(tip)
	target /= scale_factor
	if not launched:
		launched = true
		skill.born = point / scale_factor
		skill.impact = -1.0
		skill_burst_at = -1.0
	var phase := clampf(inverse_lerp(SKILL_RELEASE, Han.DUEL_COMBO_IMPACT, age), 0.0, 1.0)
	skill.normal = skill.born.direction_to(target)
	skill.travel = phase
	skill.pos = skill.born.lerp(target, phase) + Vector2.UP * (sin(PI * phase) * 7.0)
	skill.queue_redraw()

func hit(clock: float, point: Vector2) -> void:
	if action == "skill" and skill_burst_at < 0.0:
		skill_burst_at = clock
		skill.target = point / scale_factor
		skill.travel = -1.0
	elif action == "basic" and basic_burst_at < 0.0:
		basic_burst_at = clock
		basic.target = point / scale_factor
		basic.travel = -1.0
	advance(clock)

func finish_pose() -> void:
	if action == "basic" and basic.travel >= 0.0:
		basic.travel = -1.0
		basic.queue_redraw()
	elif action == "skill":
		if skill.travel >= 0.0:
			skill.travel = -1.0
			skill.queue_redraw()
		trail.clear_history()
	action = ""
	launched = false

func clear_cast_effects() -> void:
	finish_pose()
	basic_burst_at = -1.0
	skill_burst_at = -1.0
	for wave in [basic, skill]:
		wave.travel = -1.0
		wave.impact = -1.0
		wave.queue_redraw()
	trail.clear_history()

func advance(clock: float) -> void:
	if basic_burst_at >= 0.0 and basic.impact <= .40:
		basic.impact = maxf(0.0, clock - basic_burst_at)
		basic.queue_redraw()
	if skill_burst_at >= 0.0 and skill.impact < .48:
		skill.impact = maxf(0.0, clock - skill_burst_at)
		skill.queue_redraw()
