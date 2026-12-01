extends RefCounted
## Chapter 1-3 presentation after contact and the authored slide. The ground anchor stays fixed.

const STAND_UP: Animation = preload("res://assets/characters/res050/han-stand-up7.res")
const StoryHan := preload("res://battlefield_reset/han_motion/han_motion_viewer.gd")
var approved_view: StoryHan
var actor
var view: HybridCharacter
var skeleton: Skeleton3D
var tracks: Array[Dictionary] = []
var hips: int
var feet: Array[int]
var idle_hips: Vector3
var idle_floor: float
var ground: Vector2
var down: Vector2
var age := 0.0
var approved_floor := 0.0

func _init(fighter, anchor: Vector2, presentation: StoryHan = null, floor_height := 0.0) -> void:
	actor = fighter
	view = actor.preview
	ground = anchor
	down = view.position
	approved_view = presentation
	approved_floor = floor_height
	if approved_view != null:
		return
	skeleton = view.skeleton
	hips = skeleton.find_bone("hips")
	feet = [skeleton.find_bone("foot.L"), skeleton.find_bone("foot.R")]
	for track in STAND_UP.get_track_count():
		var bone := skeleton.find_bone(STAND_UP.track_get_path(track).get_subname(0))
		if bone >= 0:
			tracks.append({"index": track, "bone": bone, "down": skeleton.get_bone_pose_rotation(bone)})
	actor.resident_sample("idle", .3)
	skeleton.force_update_all_bone_transforms()
	idle_hips = skeleton.get_bone_pose_position(hips)
	idle_floor = _support_height()
	for track in tracks:
		track.idle = skeleton.get_bone_pose_rotation(track.bone)

func _support_height() -> float:
	return minf(skeleton.get_bone_global_pose(feet[0]).origin.y, skeleton.get_bone_global_pose(feet[1]).origin.y)

func sample(delta: float) -> bool:
	age = minf(STAND_UP.length, age + maxf(delta, 0.0))
	if approved_view != null:
		var finish := approved_view.ap.get_animation(StoryHan.FLIGHT_CLIP).length
		var time := lerpf(StoryHan.FLIGHT_LANDING, finish, age / STAND_UP.length)
		approved_view.sample_han_clip(StoryHan.FLIGHT_CLIP, time)
		view.position = ground
		align_approved_floor(approved_view, view, approved_floor, 1.0)
		view.viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		return age >= STAND_UP.length
	actor.resident_sample("idle", .3)
	var enter := smoothstep(0.0, .30, age)
	var exit := smoothstep(STAND_UP.length - .36, STAND_UP.length, age)
	var steady := smoothstep(.08, .42, age) * (1.0 - smoothstep(1.62, 2.02, age))
	for track in tracks:
		var rotation := STAND_UP.rotation_track_interpolate(track.index, age)
		var start: Quaternion = track.down
		var idle: Quaternion = track.idle
		var blended := start.slerp(rotation, enter).slerp(idle, exit)
		var name := skeleton.get_bone_name(track.bone)
		if name in ["neck", "head"]:
			var limit := deg_to_rad(15.0 if name == "neck" else 20.0)
			var distance := idle.angle_to(blended)
			if distance > limit:
				blended = blended.slerp(idle.slerp(blended, limit / distance), steady)
		skeleton.set_bone_pose_rotation(track.bone, blended)
	skeleton.set_bone_pose_position(hips, idle_hips)
	skeleton.force_update_all_bone_transforms()
	var height := clampf(idle_floor - _support_height(), -.50, .50) * enter * (1.0 - exit)
	skeleton.set_bone_pose_position(hips, idle_hips + Vector3.UP * height)
	skeleton.force_update_all_bone_transforms()
	view.position = down.lerp(ground, enter)
	view.viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	return age >= STAND_UP.length

static func lowest_support(m) -> float:
	var low := INF
	for item in [["Hips",.14],["Spine01",.13],["Spine02",.12],["Head",.13],["LeftHand",.043],["RightHand",.043],["LeftLeg",.06],["RightLeg",.06],["LeftFoot",.048],["RightFoot",.048],["LeftToeBase",.028],["RightToeBase",.028]]:
		var height:float = m.bone_world(m.rig.find_bone(item[0])).origin.y
		low = minf(low,height-float(item[1]))
	return low

static func align_approved_floor(model: StoryHan, actor_view: HybridCharacter, floor_height: float, weight: float) -> void:
	var hip := model.bone_world(model.rig.find_bone("Hips")).origin
	var correction := Vector3.UP * (floor_height - lowest_support(model))
	var vertical := actor_view.camera.unproject_position(hip + correction).y - actor_view.camera.unproject_position(hip).y
	actor_view.position.y += vertical * actor_view.display.scale.y * actor_view.scale.y * weight
