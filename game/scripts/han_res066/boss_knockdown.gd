extends RefCounted

const IK := preload("res://scripts/hunt_deer_approved_pose.gd")
const StoryStandUp := preload("res://scripts/hunt_han_story_stand_up.gd")
const SLIDE_DISTANCE := 60.0
const SLIDE_SECONDS := .84
const RISE := 2.06
const RISE_SECONDS := 1.69
const DURATION := RISE + RISE_SECONDS
const HANDLE := Vector3(.81198784, -.00269781, .00090869)

var model
var rig: Skeleton3D
var rest: Array[Transform3D] = []
var floor_y: float
var last_down_height: float
var support: Vector3

func _init(presentation) -> void:
	model = presentation
	rig = model.rig
	model.show_battle_ready(.43)
	for joint_index in rig.get_bone_count():
		rest.append(rig.get_bone_pose(joint_index))
	floor_y = StoryStandUp.lowest_support(model)
	# Capture the authored down pose once so rising is independent of frame rate.
	model.sample_han_clip(&"retouch_knockdown", RISE)
	ground_pose(false, RISE)
	last_down_height = joint("Hips").origin.y
	support = joint("LeftHand").origin
	support.y = floor_y + .045

static func slide_progress(age: float) -> float:
	var phase := clampf(age / SLIDE_SECONDS, 0.0, 1.0)
	return (1.0 - pow(1.0 - phase, 2.3)) * smoothstep(0.0, .11, age)

func sample(age: float) -> void:
	if age < RISE:
		model.sample_han_clip(&"retouch_knockdown", age, rest, smoothstep(0.0, .10, age))
		ground_pose(false, age)
	else:
		var recovery := minf(age - RISE, RISE_SECONDS)
		model.sample_han_clip(&"retouch_stand", recovery)
		ground_pose(true, recovery)

func joint(name: String) -> Transform3D:
	return model.bone_world(rig.find_bone(name))

func ground_pose(rising:bool,clock:float):
	var wrist:Transform3D=joint("RightHand")
	var grip:Transform3D=model.duel_skill_grip
	var held:Transform3D=wrist.affine_inverse()*model.approved_weapon.global_transform
	var transition:=smoothstep(1.02,1.69,clock) if rising else 0.
	var hip:=joint("Hips")
	var down_roll:=1.-smoothstep(0.,.70,clock) if rising else smoothstep(.35,.95,clock)
	var facing:Vector3=(joint("RightUpLeg").origin-joint("LeftUpLeg").origin).cross(Vector3.UP).normalized()
	hip.basis=Basis(facing,.12*down_roll)*hip.basis
	rig.set_bone_global_pose(rig.find_bone("Hips"),rig.global_transform.affine_inverse()*hip)
	rig.force_update_all_bone_transforms()
	if rising:
		var low := StoryStandUp.lowest_support(model)
		var adjust:=lerpf(last_down_height-hip.origin.y, floor_y-low,smoothstep(0.,.24,clock))
		hip.origin.y+=adjust
		rig.set_bone_global_pose(rig.find_bone("Hips"),rig.global_transform.affine_inverse()*hip)
		rig.force_update_all_bone_transforms()
		var left:=rig.find_bone("LeftHand")
		var fore:=rig.get_bone_parent(left)
		var pole:=rig.get_bone_global_pose(fore).origin-rig.get_bone_global_pose(rig.get_bone_parent(fore)).origin
		var plant:=1.-smoothstep(.22,.58,clock)
		if plant>.001:
			IK._solve_hoof(rig,left,rig.to_local(joint("LeftHand").origin.lerp(support,plant)),pole)
		for i in rig.get_bone_count():rig.set_bone_pose(i,rig.get_bone_pose(i).interpolate_with(rest[i],transition))
		rig.force_update_all_bone_transforms()
	held=held.interpolate_with(grip,transition)
	held.origin=grip*HANDLE-held.basis*HANDLE
	model.approved_weapon.global_transform=joint("RightHand")*held
