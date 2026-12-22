extends HybridCharacter

const V3Adapter := preload("res://scripts/village_han_v3/adapter.gd")
const ANGRY := preload("res://assets/characters/village_han_v3/Han-Village-Angry-Existing.res")
const GATHER_PREPARE_SECONDS := .52
const GATHER_DRAW_SECONDS := .46
const GATHER_STOW_SECONDS := .8
var v3_adapter: Node
var v3_post_age := INF
const MODEL := "res://assets/characters/village_han/village_han_12k.glb"
const APPROVED_GATHER := preload("res://assets/characters/village_han/han-village-approved-gather.scn")
const MOTIONS := preload("res://assets/characters/village_han/village_han_core.res")
const QUIET_IDLE := preload("res://assets/characters/village_han/village_han_idle09.res")
const VILLAGE_GESTURES := preload("res://assets/characters/village_han/village_han_event_gestures.res")
const GESTURE_BLEND := .20
const QUIET_LOOP_BLEND := .12
const GATHER_CLIP := &"Village_Gather_3x"
# The donor clip holds its start pose for one second before the axe moves.
const GATHER_SOURCE_START := 2.0
const GATHER_SOURCE_END := 5.0
const GATHER_SECONDS := GATHER_SOURCE_END - GATHER_SOURCE_START
const GATHER_FINISH_HOLD := .5
const GATHER_CONTACTS := [2.60 - GATHER_SOURCE_START, 3.60 - GATHER_SOURCE_START, 4.60 - GATHER_SOURCE_START]
const EDGE := Vector3(0,.5565,.236)
const FIRST_AMBIENT_IDLE := 5.25
const AMBIENT_IDLE_INTERVAL := 7.5
const AMBIENT_IDLE_BLEND := .36
var village_model: Node3D
var axe_visual: Node3D
var tracks: Dictionary = {}
var stride_phase := 0.0
var move_weight := 0.0
var run_weight := 0.0
var run_presentation := 0.0
var approved_gather: Node3D
var gather_player: AnimationPlayer
var gather_head: MeshInstance3D
var gather_generation := 0
var gather_running := false
var gather_finished_hold := false
var regular_camera_position := Vector3.ZERO
var regular_camera_size := 0.0
var village_gesture: StringName
var gesture_age := 0.0
var gesture_entry_pose: Array[Transform3D] = []

func build_villager() -> void:
	village_model = (load(MODEL) as PackedScene).instantiate() as Node3D
	pivot.add_child(village_model)
	rig = village_model.find_children("*","Skeleton3D",true,false)[0]
	for player: AnimationPlayer in village_model.find_children("*","AnimationPlayer",true,false):
		player.active = false
	var clips := MOTIONS.get_animation_list()
	clips.append("quiet_idle")
	clips.append("angry")
	clips.append_array(VILLAGE_GESTURES.get_animation_list())
	for key: StringName in clips:
		var clip := _core_clip(key)
		var by_bone: Dictionary = {}
		for index in clip.get_track_count():
			var bone := rig.find_bone(clip.track_get_path(index).get_subname(0))
			var channel := clip.track_get_type(index)-Animation.TYPE_POSITION_3D
			if bone < 0 or channel < 0 or channel > 2:
				continue
			if not by_bone.has(bone):by_bone[bone]=[-1,-1,-1]
			by_bone[bone][channel]=index
		tracks[key] = by_bone
	approved_gather = APPROVED_GATHER.instantiate() as Node3D
	pivot.add_child(approved_gather)
	gather_player = approved_gather.get_node("AnimationPlayer")
	axe_visual = approved_gather.get_node("GroundAnchor/StoneAxe")
	gather_head = approved_gather.find_children("*stone axe head*","MeshInstance3D",true,false)[0]
	gather_player.play(GATHER_CLIP)
	gather_player.pause()
	approved_gather.hide()
	_apply_core_pose(&"idle",0.0,0.0)
	rig.force_update_all_bone_transforms()
	var foot_l := rig.get_bone_global_pose(rig.find_bone("LeftFoot")).origin
	var foot_r := rig.get_bone_global_pose(rig.find_bone("RightFoot")).origin
	village_model.position.y -= minf(rig.to_global(foot_l).y,rig.to_global(foot_r).y)-.075

func _core_clip(key: StringName) -> Animation:
	if key == &"angry": return ANGRY
	if VILLAGE_GESTURES.has_animation(key):
		return VILLAGE_GESTURES.get_animation(key)
	return QUIET_IDLE if key == &"quiet_idle" else MOTIONS.get_animation(key)

func _sample(key: StringName,index: int,age: float) -> Transform3D:
	var rest := rig.get_bone_pose(index) if key == village_gesture else rig.get_bone_rest(index)
	var clip := _core_clip(key)
	var ids: Array = tracks[key].get(index,[-1,-1,-1])
	var time := clampf(age,0.0,clip.length-.0001)
	var p := clip.position_track_interpolate(ids[0],time) if ids[0]>=0 else rest.origin
	var q := clip.rotation_track_interpolate(ids[1],time) if ids[1]>=0 else rest.basis.orthonormalized().get_rotation_quaternion()
	var s := clip.scale_track_interpolate(ids[2],time) if ids[2]>=0 else rest.basis.get_scale()
	return Transform3D(Basis(q).scaled_local(s),p)

func _apply_core_pose(key: StringName,age: float,weight: float) -> void:
	if key==&"idle":age=fposmod(age,MOTIONS.get_animation(key).length)
	var walk_time := fposmod(stride_phase,1.0)*maxf(.001,MOTIONS.get_animation(&"walk").length-.034)+.033
	var run_time := fposmod(stride_phase+.07,1.0)*maxf(.001,MOTIONS.get_animation(&"run").length-.034)+.033
	for index in rig.get_bone_count():
		var pose := _sample(key,index,age)
		if key==&"idle" and weight>0.0:
			pose=pose.interpolate_with(_sample(&"walk",index,walk_time),weight)
			if run_weight>.001:pose=pose.interpolate_with(_sample(&"run",index,run_time),run_weight)
		rig.set_bone_pose(index,pose)

func ambient_idle_phase(time: float) -> float:
	var phase := fposmod(time - FIRST_AMBIENT_IDLE, AMBIENT_IDLE_INTERVAL)
	return phase if time >= FIRST_AMBIENT_IDLE and phase < MOTIONS.get_animation(&"idle").length else -1.0

func _apply_ambient_idle(time: float) -> void:
	var phase := ambient_idle_phase(time)
	var length := MOTIONS.get_animation(&"idle").length
	var blend := 0.0
	if phase >= 0.0:
		blend = smoothstep(0.0, AMBIENT_IDLE_BLEND, phase) * (1.0 - smoothstep(length - AMBIENT_IDLE_BLEND, length, phase))
	if blend >= .999:
		_apply_core_pose(&"idle", phase, 0.0)
		return
	var cycle := QUIET_IDLE.length - .001 - QUIET_LOOP_BLEND
	var quiet_time := fposmod(time, cycle)
	var loop_blend := smoothstep(0.0, QUIET_LOOP_BLEND, quiet_time)
	for joint in rig.get_bone_count():
		var pose := _sample(&"quiet_idle", joint, quiet_time)
		if time >= cycle and quiet_time < QUIET_LOOP_BLEND:
			pose = _sample(&"quiet_idle", joint, cycle + quiet_time).interpolate_with(pose, loop_blend)
		if blend > 0.0:
			pose = pose.interpolate_with(_sample(&"idle", joint, phase), blend)
		rig.set_bone_pose(joint, pose)

func play_village_gesture(gesture: StringName) -> void:
	village_gesture = gesture
	gesture_age = 0.0
	gesture_entry_pose.clear()
	for joint in rig.get_bone_count():
		gesture_entry_pose.append(rig.get_bone_pose(joint))

func _apply_village_gesture(delta: float) -> void:
	gesture_age += delta
	var duration := _core_clip(village_gesture).length
	if gesture_age >= duration:
		village_gesture = &""
		return
	var enter := smoothstep(0.0, GESTURE_BLEND, gesture_age)
	var leave := smoothstep(duration - GESTURE_BLEND, duration, gesture_age)
	for joint in rig.get_bone_count():
		var ambient := rig.get_bone_pose(joint)
		var gesture := _sample(village_gesture, joint, gesture_age)
		gesture.origin.x = ambient.origin.x
		gesture.origin.z = ambient.origin.z
		var pose := gesture_entry_pose[joint].interpolate_with(gesture, enter)
		rig.set_bone_pose(joint, pose.interpolate_with(ambient, leave))

func _donor_activity_change(previous: String, next: String, previous_age:float) -> void:
	if previous!="gather" and next!="gather":return
	gather_generation+=1
	if next=="gather":
		gather_running=true
		gather_finished_hold=false
		_show_gather(0.0)
	elif previous_age>=GATHER_SECONDS-.06 and gather_running:
		gather_running=false
		gather_finished_hold=true
		_show_gather(GATHER_SECONDS)
		if v3_adapter != null:return # V3 post stages use the same pause-aware animation clock.
		var generation := gather_generation
		get_tree().create_timer(GATHER_FINISH_HOLD).timeout.connect(func():
			if generation==gather_generation:
				if v3_adapter == null: gather_finished_hold=false
				_end_gather_display()
		, CONNECT_ONE_SHOT)
	else:
		gather_running=false
		gather_finished_hold=false
		_end_gather_display()

func _show_gather(action_age: float) -> void:
	if not approved_gather.visible:
		regular_camera_position=camera.position
		regular_camera_size=camera.size
		# The edited scene is already scaled by two. Normalize only its isolated
		# actor viewport, not the village camera or the animated scene transform.
		if v3_adapter == null:
			camera.position*=2.0
			camera.size*=2.0
	approved_gather.show()
	village_model.hide()
	gather_player.seek(GATHER_SOURCE_START+clampf(action_age,0.0,GATHER_SECONDS),true,true)

func _end_gather_display() -> void:
	if approved_gather.visible:
		camera.position=regular_camera_position
		camera.size=regular_camera_size
	approved_gather.hide()
	village_model.show()

func _animate_donor(delta: float,movement: Vector2,_phase: float,walking: bool,action: String,action_time: float,paused: bool) -> void:
	if not enabled or (paused and village_gesture == &""):return
	if movement.length_squared()>.01:target_heading=atan2(movement.x,movement.y)
	heading=lerp_angle(heading,target_heading,clampf(delta*14.0,0.0,1.0))
	pivot.rotation.y=heading
	var gathering := action=="gather"
	var working := gathering or action=="build"
	if walking or not action.is_empty() or movement.length_squared() >= .0001:
		village_gesture = &""
	if gathering:
		_show_gather(action_time)
		work_block.hide()
		return
	if walking and gather_finished_hold:
		gather_generation+=1
		gather_finished_hold=false
		_end_gather_display()
	move_weight=move_toward(move_weight,1.0 if walking and not working else 0.0,delta*5.0)
	run_weight=move_toward(run_weight,run_presentation if walking else 0.0,delta*5.0)
	if walking:stride_phase=_phase/TAU
	if working:
		# Synchronize the unchanged donor joint path to the existing resource contact cadence.
		var beat := fposmod(action_time,HeroMotion.CYCLE)/HeroMotion.CYCLE
		var age := lerpf(0.0,.58235,beat*2.0) if beat<.5 else lerpf(.58235,1.0,(beat-.5)*2.0)
		_apply_core_pose(&"gather",age,0.0)
	elif village_gesture != &"":
		_apply_ambient_idle(idle_elapsed)
		_apply_village_gesture(delta)
	elif not walking and idle_elapsed > 0.0 and move_weight <= .001:
		_apply_ambient_idle(idle_elapsed)
	else:
		_apply_core_pose(&"idle",0.0,move_weight)
	rig.force_update_all_bone_transforms()
	work_block.visible=action=="build"

func tool_contact_world() -> Vector2:
	var point: Vector3 = v3_adapter.tool_head.to_global(EDGE) if v3_adapter != null else gather_head.to_global(EDGE)
	return display.to_global(camera.unproject_position(point))

func _ready() -> void:
	super._ready()
	v3_adapter = V3Adapter.new()
	v3_adapter.view = self
	add_child(v3_adapter)
	v3_adapter.create()
	v3_adapter.sample(0.0)
	_fit_v3_render_size(1152)

func _fit_v3_render_size(width: int) -> void:
	viewport.size = Vector2i(width, roundi(width*960.0/1152.0))
	viewport.msaa_3d = Viewport.MSAA_4X
	display.scale = Vector2.ONE*(.46/1.5)*(480.0/viewport.size.y)
	display.position = -camera.unproject_position(Vector3.ZERO)*display.scale

func set_render_zoom(factor: float) -> void:
	if viewport == null or display == null:return
	var width := viewport.size.x
	if factor>=1.5:width=1536
	elif factor<=1.25:width=1152
	if viewport.size.x!=width:_fit_v3_render_size(width)

func on_village_activity_change(previous: String, next: String, previous_age:float) -> void:
	if next=="gather_prepare":
		gather_generation+=1
		gather_running=false;gather_finished_hold=false;v3_post_age=INF
		_end_gather_display()
		village_gesture=&""
		if v3_adapter!=null:
			v3_adapter.draw_from_current=v3_adapter.tool.visible
			v3_adapter.draw_right_weight=v3_adapter.right_grip_weight
			v3_adapter.draw_left_weight=v3_adapter.left_grip_weight
			v3_adapter.draw_origin=v3_adapter.tool.global_transform
			v3_adapter.draw_origin.basis*=Basis(Vector3.UP,PI)
		return
	_donor_activity_change(previous,next,previous_age)
	if next=="build":
		gather_generation+=1;gather_running=false;gather_finished_hold=false
		_end_gather_display()
	if next in ["gather","build"]:
		v3_post_age=INF
	elif previous in ["gather","gather_prepare","build"]:
		v3_post_age=0.0 if previous=="gather" and previous_age>=GATHER_SECONDS-.06 else GATHER_FINISH_HOLD
		gather_finished_hold=true
		if v3_adapter!=null:
			v3_adapter.stow_from_current=previous in ["gather_prepare","build"] or previous_age<GATHER_SECONDS-.06
			v3_adapter.stow_right_weight=v3_adapter.right_grip_weight
			v3_adapter.stow_left_weight=v3_adapter.left_grip_weight
			v3_adapter.stow_origin=v3_adapter.tool.global_transform
			v3_adapter.stow_origin.basis*=Basis(Vector3.UP,PI)

func animate(delta: float,movement: Vector2,phase: float,walking: bool,action: String,action_time: float,paused: bool) -> void:
	if not enabled or (paused and village_gesture==&""):return
	if is_finite(v3_post_age) and v3_post_age+delta>=GATHER_FINISH_HOLD and approved_gather.visible:
		_end_gather_display()
	_animate_donor(delta,movement,phase,walking,action,action_time,paused)
	if v3_adapter==null:return
	v3_adapter.walking=walking
	v3_adapter.gesturing=village_gesture!=&""
	if action=="gather_prepare":
		v3_adapter.mode="draw" if action_time<GATHER_DRAW_SECONDS else "ready"
		v3_adapter.mode_age=action_time if action_time<GATHER_DRAW_SECONDS else action_time-GATHER_DRAW_SECONDS
		v3_adapter.mode_duration=GATHER_DRAW_SECONDS if action_time<GATHER_DRAW_SECONDS else GATHER_PREPARE_SECONDS-GATHER_DRAW_SECONDS
	elif action=="gather":
		v3_adapter.mode="chop";v3_adapter.mode_age=action_time;v3_adapter.mode_duration=GATHER_SECONDS
	elif action=="build":
		# Construction already reuses the native gather pose: keep the axe in the hands.
		# Only the presentation curve is mapped; the existing build cadence stays authoritative.
		var beat:=fposmod(action_time,HeroMotion.CYCLE)
		var contact:=float(HeroMotion.CONTACT)
		v3_adapter.mode="chop"
		v3_adapter.mode_age=.6*beat/contact if beat<=contact else .6+.4*(beat-contact)/(HeroMotion.CYCLE-contact)
		v3_adapter.mode_duration=HeroMotion.CYCLE
	elif v3_post_age<GATHER_FINISH_HOLD+GATHER_STOW_SECONDS:
		v3_post_age+=maxf(0.0,delta)
		v3_adapter.mode="recover" if v3_post_age<GATHER_FINISH_HOLD else "stow"
		v3_adapter.mode_age=v3_post_age if v3_post_age<GATHER_FINISH_HOLD else v3_post_age-GATHER_FINISH_HOLD
		v3_adapter.mode_duration=GATHER_FINISH_HOLD if v3_post_age<GATHER_FINISH_HOLD else GATHER_STOW_SECONDS
		gather_finished_hold=not walking
	else:
		v3_adapter.mode="carry";v3_adapter.mode_age=0.0;v3_adapter.mode_duration=1.0
		gather_finished_hold=false
	v3_adapter.sample(delta)
	# Native donor sampling may temporarily normalize its old camera: the V3 uses one camera throughout.
	display.position=-camera.unproject_position(Vector3.ZERO)*display.scale
func stride_world_length() -> float:
	# Distance per approved native walk/run cycle at the existing 181.5 world-unit speed.
	# Player phase advances from actual displacement, including collision/arrival slowing.
	return lerpf(189.0625,180.33653846,clampf(run_presentation,0.0,1.0))

func set_enabled(value: bool) -> void:
	super.set_enabled(value)
	if viewport != null and value:
		viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
