class_name DemoPlayer
extends CharacterBody2D

# The original four-direction artwork is a subdivided mesh. Arms and legs
# bend independently around their joints; the feet stay on the ground plane.
const PORTRAITS = [Rect2(326,17,299,536),Rect2(801,19,290,533),Rect2(329,566,299,540),Rect2(803,567,294,539)]
const COLS := 16
const ROWS := 32
const HEIGHT := 142.0
const STRIDE := 104.0
const VILLAGE_HAN := preload("res://scripts/village_han_visual.gd")
const DESTINATION_WALK_START := 2.0
const DESTINATION_WALK_END := 1.0
const DESTINATION_RUN_FACTOR := 1.55
const MIN_ZOOM := 0.56 # Previous 0.8 minimum reduced by another 30%.
const MAX_ZOOM := 1.6 # Maximum unchanged during the additional zoom-out review.
const WORLD_SIZE := VillageBounds.WORLD_SIZE
const MIN_OPEN_VIEW_FRACTION := Vector2(.55,.44)
const PAN_REST_INSET_PIXELS := 32.0
const PAN_STRETCH_PIXELS := 52.0
var direction := Vector2.ZERO
var phase := 0.0
var walk_weight := 0.0
var hand_uv := Vector2.ZERO
var idle_time := 0.0
var action_time := 0.0
var external_work_clock := false
var activity := ""
var work_destination:=Vector2.INF
var gait_destination := Vector2.INF
var gait_route_age := 0.0
var gait_run := 0.0
var travel_waypoints := PackedVector2Array()
var facing := 0
var presentation_paused := false
var motion_state := "idle"
var sprite: Polygon2D
var hybrid: VILLAGE_HAN
var use_3d := true
var perf_frames: Array[float] = []
var perf_start := 0
var perf_done := false
var camera: Camera2D
var zoom_factor := 1.0
var guide_tween: Tween
var tutorial_camera_tween: Tween
var guide_generation := 0
var rest_points := PackedVector2Array()
var tool: Node2D
var manual_camera:=false
var camera_center:=Vector2.ZERO
var pan_stretch := Vector2.ZERO
var pan_return: Tween
var idle_elapsed:=0.0
var pending_village_gesture: StringName

func can_pan()->bool:
	var visible_world:=get_viewport_rect().size/camera.zoom
	var bounds:=camera_bounds()
	return visible_world.x<bounds.size.x-1 or visible_world.y<bounds.size.y-1

func camera_bounds()->Rect2:
	var opened: Rect2 = get_parent().playable_rect() if get_parent().has_method("playable_rect") else VillageBounds.WORLD_RECT
	var visible_size:=get_viewport_rect().size/camera.zoom
	# Keep the approved fraction visible per axis, including diagonal pulls.
	var overlap := (visible_size * MIN_OPEN_VIEW_FRACTION).min(opened.size)
	var fringe := visible_size - overlap
	return Rect2(opened.position-fringe,opened.size+fringe*2.0)

func limit_camera_offset(offset: Vector2, center: Vector2) -> Vector2:
	var bounds := camera_bounds()
	var half := get_viewport_rect().size*.5/camera.zoom
	return (center+offset).clamp(bounds.position+half,bounds.end-half)-center


func village_camera_distance() -> float:
	return camera.get_screen_center_position().distance_to(VillageBounds.WORLD_RECT.get_center())


func return_to_village(animated := true) -> void:
	hold_tutorial_camera(VillageBounds.WORLD_RECT.get_center(), animated)
	if animated:
		tutorial_camera_tween.finished.connect(set_camera_focus.bind(VillageBounds.WORLD_RECT.get_center()), CONNECT_ONE_SHOT)


func settle_pan(animated := true) -> void:
	if pan_return and pan_return.is_valid(): pan_return.kill()
	if pan_stretch.is_zero_approx(): return
	if animated:
		pan_return = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		pan_return.tween_method(apply_pan_stretch,pan_stretch,Vector2.ZERO,.25)
	else:
		apply_pan_stretch(Vector2.ZERO)

func apply_pan_stretch(offset: Vector2) -> void:
	pan_stretch = offset
	if not offset.is_zero_approx() and get_parent().has_method("village_art_bounds"):
		var ground: Rect2 = get_parent().village_art_bounds()
		var half := get_viewport_rect().size * .5 / camera.zoom
		var low := (ground.position + half - camera_center).min(Vector2.ZERO)
		var high := (ground.end - half - camera_center).max(Vector2.ZERO)
		pan_stretch = offset.clamp(low,high)
	camera.offset = pan_stretch
	camera.force_update_scroll()

func pan_camera(screen_delta:Vector2, elastic := false)->void:
	if pan_return and pan_return.is_valid(): pan_return.kill()
	cancel_camera_guide()
	if tutorial_camera_tween:
		tutorial_camera_tween.kill()
		tutorial_camera_tween = null
	if not manual_camera:camera_center=camera.get_screen_center_position()
	manual_camera=true
	var half := get_viewport_rect().size*.5/camera.zoom
	var delta := -screen_delta/camera.zoom
	var bounds := camera_bounds()
	var limit := PAN_STRETCH_PIXELS*14.0/(15.0*camera.zoom.x)
	var rest_inset := PAN_REST_INSET_PIXELS/camera.zoom.x
	var reserve := ((bounds.size*.5-half).max(Vector2.ZERO)).min(Vector2.ONE*rest_inset) if elastic else Vector2.ZERO
	var stretch := pan_stretch if elastic else Vector2.ZERO
	# An untouched axis keeps its stretch. Reversal unwinds visible stretch first.
	for axis in 2:
		if stretch[axis]*delta[axis] < 0.0:
			var unwind := signf(delta[axis])*minf(absf(stretch[axis]),absf(delta[axis]))
			stretch[axis] += unwind
			delta[axis] -= unwind
	var requested := camera_center+delta
	camera_center = requested.clamp(bounds.position+half+reserve,bounds.end-half-reserve)
	if elastic:
		stretch = (stretch+(requested-camera_center)*.45).clamp(-Vector2.ONE*limit,Vector2.ONE*limit)
	camera.position = camera_center-global_position
	camera.reset_smoothing()
	apply_pan_stretch(stretch)

func resume_camera()->void:
	settle_pan(false)
	cancel_camera_guide()
	if tutorial_camera_tween:
		tutorial_camera_tween.kill()
		tutorial_camera_tween = null
	manual_camera=false;camera.position=Vector2.ZERO;camera.reset_smoothing()

func hold_tutorial_camera(point:Vector2, animated := true, duration:=.55)->void:
	settle_pan(false)
	cancel_camera_guide()
	if tutorial_camera_tween:tutorial_camera_tween.kill()
	camera_center=camera.get_screen_center_position()
	manual_camera=true
	var half:=get_viewport_rect().size*.5/camera.zoom
	var bounds:=camera_bounds()
	var target:=point.clamp(bounds.position+half,bounds.end-half)
	if not animated:
		set_camera_focus(target)
		return
	tutorial_camera_tween=create_tween()
	tutorial_camera_tween.tween_property(self,"camera_center",target,duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func set_camera_focus(point: Vector2) -> void:
	camera_center = point
	camera.position = camera_center - global_position
	camera.reset_smoothing()
	camera.force_update_scroll()

func release_tutorial_camera()->void:
	if not manual_camera:return
	hold_tutorial_camera(global_position)
	tutorial_camera_tween.finished.connect(resume_camera,CONNECT_ONE_SHOT)

func _ready() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 18
	shape.shape = circle
	add_child(shape)
	sprite = Polygon2D.new()
	sprite.name = "CharacterRig"
	sprite.texture = preload("res://assets/characters/villager.png")
	var cells: Array[PackedInt32Array] = []
	for row in ROWS+1:
		for col in COLS+1:
			rest_points.append(Vector2(float(col)/COLS-0.5,float(row)/ROWS-1.0))
	for row in ROWS:
		for col in COLS:
			var i := row*(COLS+1)+col
			cells.append(PackedInt32Array([i,i+1,i+COLS+2,i+COLS+1]))
	sprite.polygons = cells
	add_child(sprite)
	tool = Node2D.new()
	tool.name = "GatherTool"
	var handle := Line2D.new()
	handle.points = PackedVector2Array([Vector2.ZERO,Vector2(0,-30)])
	handle.width = 4
	handle.default_color = Color("765039")
	handle.antialiased = true
	tool.add_child(handle)
	var head := Polygon2D.new()
	head.polygon = PackedVector2Array([Vector2(-8,-29),Vector2(-3,-36),Vector2(9,-32),Vector2(7,-24)])
	head.color = Color("bab4a1")
	tool.add_child(head)
	tool.visible = false
	add_child(tool)
	camera = Camera2D.new()
	camera.name = "Camera2D"
	camera.zoom = Vector2(0.5,0.5)
	camera.position = Vector2(0,-120)
	camera.limit_left = int(VillageBounds.WORLD_RECT.position.x)
	camera.limit_top = int(VillageBounds.WORLD_RECT.position.y)
	camera.limit_right = int(VillageBounds.WORLD_RECT.end.x)
	camera.limit_bottom = int(VillageBounds.WORLD_RECT.end.y)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(camera)
	get_viewport().size_changed.connect(fit_camera)
	fit_camera()
	update_rig()
	hybrid = VILLAGE_HAN.new()
	# At the village camera this is about 1.2 times the residents' standing height.
	hybrid.scale = Vector2.ONE * 2.0
	add_child(hybrid)
	set_character_3d(true)

func set_character_3d(_value: bool = true) -> void:
	perf_frames.clear()
	perf_start = Time.get_ticks_usec()
	perf_done = false
	use_3d = true
	sprite.visible = false
	hybrid.set_enabled(true)
	tool.visible = false

func _process(_delta: float) -> void:
	if not OS.has_feature("android") or not OS.is_debug_build() or perf_done or presentation_paused: return
	var now := Time.get_ticks_usec()
	if perf_start > 0: perf_frames.append(float(now-perf_start)/1000.0)
	perf_start = now
	var sample_count:=120 if "--test-ui" in OS.get_cmdline_user_args() and "--profile-short" in OS.get_cmdline_user_args() else 600
	if perf_frames.size() == sample_count+60:
		var samples: Array[float] = perf_frames.slice(60)
		samples.sort()
		var total := 0.0
		for value in samples: total += value
		print("HYBRID_PERF "+JSON.stringify({"mode":"3D" if use_3d else "2D","frames":sample_count,"mean_ms":total/float(sample_count),"p95_ms":samples[int(sample_count*.95)],"viewport":str(get_viewport_rect().size),"gpu":RenderingServer.get_video_adapter_name(),"process_ms":Performance.get_monitor(Performance.TIME_PROCESS)*1000.0,"physics_ms":Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0,"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}))
		perf_done = true

func fit_camera() -> void:
	settle_pan(false)
	var viewport_size := get_viewport().get_visible_rect().size
	var reference:=VillageBounds.OVERVIEW_REFERENCE_SIZE
	var fit := maxf(viewport_size.x/reference.x,viewport_size.y/reference.y)
	camera.zoom = Vector2.ONE*fit*zoom_factor
	fit_camera_limits()
	if is_instance_valid(hybrid):hybrid.set_render_zoom(zoom_factor)
	camera.reset_smoothing()

func fit_camera_limits() -> void:
	var bounds:=camera_bounds()
	camera.limit_left=ceili(bounds.position.x);camera.limit_top=ceili(bounds.position.y)
	camera.limit_right=floori(bounds.end.x);camera.limit_bottom=floori(bounds.end.y)
	if manual_camera:
		var half := get_viewport_rect().size*.5/camera.zoom
		camera_center = camera_center.clamp(bounds.position+half,bounds.end-half)
		camera.position = camera_center-global_position
		apply_pan_stretch(pan_stretch)

func zoom_at(midpoint: Vector2, factor: float, world_anchor: Vector2=Vector2.INF) -> void:
	var anchor := get_viewport().get_canvas_transform().affine_inverse()*midpoint if not world_anchor.is_finite() else world_anchor
	settle_pan(false)
	zoom_factor=clampf(factor,MIN_ZOOM,MAX_ZOOM)
	fit_camera()
	var half := get_viewport_rect().size*0.5/camera.zoom
	var center := anchor-(midpoint-get_viewport_rect().size*0.5)/camera.zoom
	var bounds:=camera_bounds()
	center=center.clamp(bounds.position+half,bounds.end-half)
	camera.position=center-global_position
	if manual_camera:camera_center=center
	camera.reset_smoothing();camera.force_update_scroll()

func cancel_camera_guide() -> void:
	guide_generation+=1
	if guide_tween: guide_tween.kill()

func guide_to(point: Vector2) -> void:
	cancel_camera_guide()
	var generation:=guide_generation
	var old:=camera.position
	guide_tween=create_tween()
	guide_tween.tween_property(camera,"position",point-global_position,0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	guide_tween.tween_interval(0.9)
	guide_tween.tween_callback(func():
		if generation==guide_generation:
			guide_tween=create_tween()
			guide_tween.tween_property(camera,"position",old,0.6).set_trans(Tween.TRANS_SINE))

func face_target(target: Vector2) -> void:
	var d := target-position
	if d.length_squared() > 0.01:
		if is_instance_valid(hybrid): hybrid.target_heading = atan2(d.x,d.y)
		facing = (2 if d.x < 0 else 3) if absf(d.x) > absf(d.y) else (1 if d.y < 0 else 0)

func set_activity(value: String) -> void:
	if activity != value:
		if is_instance_valid(hybrid): hybrid.on_village_activity_change(activity,value,action_time)
		action_time = 0.0
	activity = value

func play_village_gesture(gesture: StringName) -> void:
	if _can_play_village_gesture():
		if gesture != &"cheer":
			pending_village_gesture = &""
		elif pending_village_gesture != &"":
			return
		hybrid.play_village_gesture(gesture)
	elif gesture != &"cheer":
		pending_village_gesture = gesture

func _can_play_village_gesture() -> bool:
	return activity.is_empty() and direction.length_squared() < .0001 and not work_destination.is_finite() and not hybrid.gather_finished_hold

func _physics_process(delta: float) -> void:
	var movement := Vector2.ZERO if presentation_paused or activity != "" else direction.limit_length()
	var move_factor := 1.0
	if not presentation_paused and activity=="" and work_destination.is_finite():
		var route_goal := work_destination if travel_waypoints.is_empty() else travel_waypoints[-1]
		if not gait_destination.is_finite() or gait_destination.distance_squared_to(route_goal)>4.0:
			gait_destination=route_goal
			gait_route_age=0.0
			gait_run=0.0
		var remaining := position.distance_to(work_destination)
		for i in range(1,travel_waypoints.size()):
			remaining+=travel_waypoints[i-1].distance_to(travel_waypoints[i])
		var walking_eta:=remaining/maxf(.01,ActorMovement.speed())
		var can_run:=gait_route_age>=DESTINATION_WALK_START and walking_eta>DESTINATION_WALK_END
		gait_run=move_toward(gait_run,1.0 if can_run else 0.0,delta*5.0)
		move_factor=lerpf(1.0,DESTINATION_RUN_FACTOR,gait_run)
		movement=ActorMovement.direction_to(position,work_destination,delta,move_factor)
		gait_route_age+=delta
	elif not presentation_paused:
		gait_destination=Vector2.INF
		gait_run=0.0
	var before := position
	ActorMovement.move(self,movement,move_factor)
	var safe_bounds:Rect2=get_parent().playable_rect().grow(-24) if get_parent().has_method("playable_rect") else VillageBounds.WORLD_RECT.grow(-24)
	position=position.clamp(safe_bounds.position,safe_bounds.end)
	var travelled := position.distance_to(before)
	if manual_camera:camera.position=camera_center-global_position
	if movement.length() > 0.1: face_target(position+movement)
	motion_state = "paused" if presentation_paused else (activity if activity != "" else ("walk" if travelled > 0.05 else "idle"))
	if motion_state == "walk":
		var stride := hybrid.stride_world_length() if use_3d else STRIDE
		phase = fposmod(phase+travelled/stride*TAU,TAU)
	walk_weight = move_toward(walk_weight,1.0 if motion_state == "walk" else 0.0,delta*9.0)
	if not presentation_paused:
		idle_time += delta
		if activity != "" and not external_work_clock: action_time += delta
	if not use_3d: update_rig()
	if use_3d:
		tool.visible = false
		idle_elapsed=idle_elapsed+delta if motion_state=="idle" and not work_destination.is_finite() and not presentation_paused and direction.length()<.01 else 0.0
		hybrid.idle_elapsed=idle_elapsed
		hybrid.run_presentation=gait_run
		if pending_village_gesture != &"" and _can_play_village_gesture():
			play_village_gesture(pending_village_gesture)
		hybrid.animate(delta,movement,phase,motion_state == "walk",activity,action_time,presentation_paused)

func update_rig() -> void:
	var region: Rect2 = PORTRAITS[facing]
	var width := HEIGHT*region.size.x/region.size.y
	var acting := motion_state == "gather" or motion_state == "build"
	var points := PackedVector2Array()
	var coords := PackedVector2Array()
	for rest in rest_points:
		var uv := rest+Vector2(0.5,1.0)
		coords.append(region.position+uv*region.size)
		points.append(deform_point(uv))
	sprite.polygon = points
	sprite.uv = coords
	tool.visible = acting
	if acting:
		hand_uv = Vector2(0.57,0.72) if facing == 2 else (Vector2(0.44,0.72) if facing == 3 else Vector2(0.84,0.72))
		# Share the exact deformation with the painted hand, including breathing.
		tool.position = deform_point(hand_uv)
		var beat := sin(action_time*TAU*1.8)
		# Swing outside the silhouette rather than through the face/chest.
		tool.rotation = (-1.7 if facing == 2 else 1.7)+beat*0.25 if facing >= 2 else 1.2+beat*0.3
		tool.z_index = -1 if facing == 1 else 1
	queue_redraw()

func deform_point(uv: Vector2) -> Vector2:
	var region: Rect2 = PORTRAITS[facing]
	var width := HEIGHT*region.size.x/region.size.y
	var u := uv.x
	var v := uv.y
	var p := Vector2((u-0.5)*width,(v-1.0)*HEIGHT)
	var acting := motion_state == "gather" or motion_state == "build"
	var stride := sin(phase)*walk_weight if not acting and not presentation_paused else 0.0
	var beat := sin(action_time*TAU*1.8) if acting else 0.0
	var breath := sin(idle_time*2.4)*0.6 if not presentation_paused else 0.0
	var leg := smoothstep(0.78,0.93,v)
	# Continuous weights avoid a hard split through the middle mesh column.
	var split := 0.5 if facing < 2 else 0.52
	var step := stride*(smoothstep(split-0.06,split+0.06,u)*2.0-1.0)
	p.x += step*(2.2 if facing < 2 else 7.0)*leg
	p.y -= maxf(0.0,step)*(7.0 if facing < 2 else 4.0)*leg
	var side := -1.0 if u < 0.5 else 1.0
	var arm := smoothstep(0.52,0.69,v)*(1.0-smoothstep(0.75,0.83,v))
	var outer := smoothstep(0.13,0.28,absf(u-0.5))
	if facing >= 2:
		var arm_center := 0.57 if facing == 2 else 0.44
		outer = 1.0-smoothstep(0.08,0.2,absf(u-arm_center))
		side = 1.0 if facing == 2 else -1.0
	var arm_motion := -stride*side*0.23+breath*0.012
	if acting: arm_motion = side*(-0.25+beat*0.35)
	var shoulder := Vector2(side*width*(0.08 if facing >= 2 else 0.23),-HEIGHT*0.47)
	p = p.lerp(shoulder+(p-shoulder).rotated(arm_motion),arm*outer)
	var upper := 1.0-smoothstep(0.67,0.86,v)
	p.y += (breath-absf(stride)*1.5+beat*1.0)*upper
	if acting: p.x += beat*0.8*upper
	return p

func _draw() -> void:
	draw_set_transform(Vector2(0,-2),0,Vector2(1,0.32))
	draw_circle(Vector2.ZERO,25,Color(0.12,0.09,0.04,0.045))
	draw_circle(Vector2.ZERO,21,Color(0.12,0.09,0.04,0.075))
	draw_circle(Vector2.ZERO,16,Color(0.12,0.09,0.04,0.13))
	draw_set_transform(Vector2.ZERO)
