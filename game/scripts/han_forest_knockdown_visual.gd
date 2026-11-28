extends RefCounted
## Call begin() on a confirmed forest-deer charge hit on a living Han.
## Present after the normal pose has been sampled. The owner controls get-up or death.
const CLIP := &"retouch_knockdown"
const RATE := 1.5
const BLEND_SECONDS := 0.13
const GROUND_SOUND_AT := 26.0 / 30.0 / RATE
const GROUNDED_SOURCE_TIME := 82.0 / 30.0
const GET_UP := &"retouch_stand"
const GET_UP_RATE := 2.0
const GROUNDED_HOLD := .18
var impact_pose:Array[Transform3D] = []
var impact_mount := Transform3D.IDENTITY

func begin(model) -> void:
	impact_pose.clear()
	for joint in model.rig.get_bone_count():
		impact_pose.append(model.rig.get_bone_pose(joint))
	impact_mount=model.bone_world(model.hand_index).affine_inverse()*model.approved_weapon.global_transform

func present(model, elapsed:float) -> void:
	if impact_pose.is_empty():return
	var span:float=model.ap.get_animation(CLIP).length
	var at:=minf(maxf(0.0,elapsed)*RATE,minf(span-.0001,GROUNDED_SOURCE_TIME))
	model.sample_han_clip(CLIP,at)
	var weight:=smoothstep(0.0,BLEND_SECONDS,elapsed)
	if weight>=1.0:return
	var grip:Transform3D=model.bone_world(model.hand_index).affine_inverse()*model.approved_weapon.global_transform
	for joint in impact_pose.size():
		var animated:Transform3D=model.rig.get_bone_pose(joint)
		model.rig.set_bone_pose(joint,impact_pose[joint].interpolate_with(animated,weight))
	model.rig.force_update_all_bone_transforms()
	model.approved_weapon.global_transform=model.bone_world(model.hand_index)*impact_mount.interpolate_with(grip,weight)

func present_until_ready(model, elapsed: float, ready_time: float) -> bool:
	var get_up_age := elapsed - GROUNDED_SOURCE_TIME / RATE - GROUNDED_HOLD
	if get_up_age <= 0.0:
		present(model, elapsed)
		return true
	var stand_seconds: float = model.ap.get_animation(GET_UP).length / GET_UP_RATE
	if get_up_age >= stand_seconds:
		model.show_battle_ready(ready_time)
		return false
	var edge_pose: Array[Transform3D] = []
	var edge_grip := Transform3D.IDENTITY
	var blend := 1.0
	if get_up_age < BLEND_SECONDS:
		present(model, GROUNDED_SOURCE_TIME / RATE)
		blend = smoothstep(0.0, BLEND_SECONDS, get_up_age)
	elif get_up_age > stand_seconds - BLEND_SECONDS:
		model.show_battle_ready(ready_time)
		blend = 1.0 - smoothstep(stand_seconds - BLEND_SECONDS, stand_seconds, get_up_age)
	if blend < 1.0:
		for joint in model.rig.get_bone_count():
			edge_pose.append(model.rig.get_bone_pose(joint))
		edge_grip = model.bone_world(model.hand_index).affine_inverse() * model.approved_weapon.global_transform
	model.sample_han_clip(GET_UP, get_up_age * GET_UP_RATE, edge_pose, blend)
	if blend < 1.0:
		var hand: Transform3D = model.bone_world(model.hand_index)
		model.approved_weapon.global_transform = hand * edge_grip.interpolate_with(hand.affine_inverse() * model.approved_weapon.global_transform, blend)
	return true
