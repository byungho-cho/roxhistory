extends HybridCharacter
## Campaign adapter for the existing approved Gahui/Bau presentations.
## No laboratory UI, opponent, HP rules, recruitment or playback clock is run.
# Heavy character sources are loaded only for a selected, non-dormant actor.
const SOURCE_PATHS := {"gahui":"res://scripts/hunt_guest_gahui_source.gd", "bau":"res://scripts/hunt_guest_bau_source.gd"}
const GAHUI_ADAPTER_PATH := "res://scripts/gahui_v3/adapter.gd"
static func preparation_paths(party:Array) -> PackedStringArray:
	var paths:=PackedStringArray()
	for id in party:
		if SOURCE_PATHS.has(id):paths.append(SOURCE_PATHS[id])
		if id=="gahui":paths.append(GAHUI_ADAPTER_PATH)
	return paths

const GAHUI_WALK_START := .30
const GAHUI_WALK_SPAN := 1.60
const GAHUI_WALK_PERIOD := 1.05
var gahui_v3
var gahui_motion_hook: Callable
var gahui_walk_phase := 0.0
var gahui_walk_last_position := Vector2.ZERO
var gahui_walk_stride := 1.0
var gahui_last_sample_frame := -1
var gahui_last_sample_age := -INF
var gahui_last_sample_key := ""
var character := "gahui"
var dormant := false
var source
var skeleton: Skeleton3D
var root_bone := 0
var action := "idle"
var authored_age := 0.0
var silhouette := 0.0
var overlay := Node2D.new()
var target := Vector2.INF
var allies: Array[Vector2] = []
const Orbit = preload("res://scripts/battlefield_camera.gd")
const GA_KEYS = {"idle":"ready","walk":"walk","run":"run","attack":"basic","skill":"barrage","chain":"heal","hit":"heavy","death":"death"}
const BA_KEYS = {"idle":"Bau_Planted_Idle_loop","walk":"Bau_Walk","run":"Bau_Walk","attack":"Bau_10_Basic_Ember","skill":"Bau_11_2SP_Crimson_Tiger","chain":"Bau_12_3SP_Totem_Quake","hit":"Bau_14_Heavy","death":"Bau_17_Death"}

func _ready() -> void:
	if dormant:
		viewport = SubViewport.new()
		viewport.size = Vector2i(32,32)
		viewport.transparent_bg = true
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(viewport)
		pivot = Node3D.new()
		viewport.add_child(pivot)
		camera = Camera3D.new()
		camera.position = Vector3(0,5,6)
		viewport.add_child(camera)
		display = Sprite2D.new()
		display.texture = viewport.get_texture()
		add_child(display)
		hide()
		return
	source = load(SOURCE_PATHS[character]).new()
	source.set_process(false)
	source.set_process_input(false)
	source.set_process_unhandled_key_input(false)
	add_child(source)
	source.set_process(false)
	source.set_process_unhandled_key_input(false)
	add_child(overlay)
	overlay.add_child(source.field)
	source.add_child(source.view)
	source.view.set_process(false)
	source.view.hide()
	source.view.fixed_path = true
	source.view.background = TextureRect.new()
	source.add_child(source.view.background)
	source.view.background.texture = preload("res://assets/ui/hunting-formation/clearing-meadow-wide.png")
	source.view.background.size = Vector2(960,720)
	source.view.background.hide()
	if character == "gahui":
		source.motion_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/gahui-combat-retouch.json"))
		for i in 4:
			var voice := AudioStreamPlayer.new()
			voice.bus = &"Combat"
			source.add_child(voice)
			source.cast_audio.append(voice)
		source.add_child(source.heal_audio)
		source.heal_audio.bus = &"Combat"
		source._setup_scene()
		source.prey.hide()
		source.field.add_child(source.cast_dim)
		source.field.add_child(source.prey_ring)
		source.field.add_child(source.front)
		source.front.add_child(source.basic)
		source.front.draw.connect(source._draw_water)
		pivot = source.rig
		skeleton = source.rig.sk
	else:
		source._setup_actor()
		pivot = source.actor
		source._set_pose("Bau_Planted_Idle_loop",0.0)
		skeleton = source.rig
		var anchor := Node3D.new()
		source.actor.get_parent().add_child(anchor)
		source.effects.targets.append(anchor)
		source.approved = source.ApprovedV38.new()
		source.field.add_child(source.approved)
		source.approved.configure(source)
		source.approved.ultimate_fx.dim.hide()
		# The approved presentation already emits its own effects and sound.
		source.shadow.hide()
	viewport = source.render_viewport
	camera = source.camera
	rig = skeleton
	viewport.size = Vector2i(960,720)
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = 7.0
	Orbit.orbit(camera, Vector3(0,1.45,0), 8.0)
	if character == "gahui":
		gahui_v3 = load(GAHUI_ADAPTER_PATH).new()
		gahui_v3.view = self
		add_child(gahui_v3)
		gahui_v3.create()
		pivot.set_meta("gahui_visible_rig", gahui_v3.rig)
		gahui_motion_hook = gahui_v3.sample
		_measure_gahui_stride()
	display = Sprite2D.new()
	display.texture = viewport.get_texture()
	display.centered = false
	display.scale = Vector2.ONE * .23
	display.position = -camera.unproject_position(Vector3.ZERO) * display.scale
	add_child(display)
	move_child(display,overlay.get_index())
	for child in source.field.get_children():
		if child is TextureRect: child.hide() # The sprite above owns the 3D image.
	if character == "bau": silhouette = _native_silhouette()
	_cleanup_unused_nodes()
	start_action("idle")
	if character == "gahui": sample_action("idle", 0.0)

func clip_duration(key: String) -> float:
	if character == "gahui" and key in ["walk", "run"]: return GAHUI_WALK_PERIOD
	if character == "gahui": return {"attack":1.6,"skill":3.0,"chain":4.8,"death":3.6,"hit":3.2}.get(key,1.6)
	return {"attack":1.8,"skill":3.0,"chain":3.0,"death":3.0,"hit":2.0}.get(key,1.8)

func start_action(key: String) -> void:
	if source == null: return
	var completed := authored_age >= clip_duration(action)-.001
	action = key
	authored_age = 0.0
	if character == "gahui":
		gahui_last_sample_frame = -1
		if key in ["walk", "run"]:
			gahui_walk_phase = 0.0
			gahui_walk_last_position = position
		if not completed or key == "death":
			for voice in source.cast_audio: voice.stop()
		if key == "death": source.heal_audio.stop()
		source.active = GA_KEYS.get(key,"ready")
		source.basic.launch = Vector2.INF
		source.basic.contact = Vector2.INF
		source.cast_hits = 0
		source.water_launches.clear()
		source.water_hits.clear()
		if key == "chain": source._play_approved_audio(source.HEAL_SOUND)
	else:
		var next: String = BA_KEYS.get(key,"Bau_Planted_Idle_loop")
		var previous: String = source.motion
		source.motion = next
		if source.approved.handles(next): source.approved.begin(next,previous,source.approved.gait.snapshot(),Vector3.ZERO,completed and key == "idle")
		else: source.approved.cancel()

func sample_action(key: String, age: float) -> void:
	if source == null: return
	if action != key or age < authored_age-.1: start_action(key)
	var delta := maxf(0.,age-authored_age)
	authored_age = age
	clock += delta
	var point := camera.unproject_position(Vector3.ZERO)+Vector2(170,0)
	if target.is_finite():
		point = ((target-position)/scale/visual_correction()-display.position)/display.scale
	var world := _floor_point(camera,point)
	if character == "gahui":
		source.age = age
		source.clock = clock
		source.hero_foot = Vector3.ZERO
		source.rig.position = Vector3.ZERO
		var clip: String = {"idle":"09_CombatReady","walk":"06_Walk","run":"06_Walk","attack":"10_WaterBasic","skill":"11_WaterBarrage2SP","chain":"12_AreaHeal3SP","hit":"14_HeavyHit","death":"17_Death"}.get(key,"09_CombatReady")
		if not source.rig.player.has_animation(clip): clip = "09_CombatReady"
		var t := age
		if key in ["walk", "run"]:
			var travelled := position.distance_to(gahui_walk_last_position)
			gahui_walk_last_position = position
			var forward := pivot.global_basis.z.normalized() * gahui_walk_stride
			var stride_pixels := camera.unproject_position(forward).distance_to(camera.unproject_position(Vector3.ZERO))
			stride_pixels *= absf(display.scale.x * scale.x) * visual_correction()
			gahui_walk_phase += travelled / maxf(.001, stride_pixels)
			t = GAHUI_WALK_START + fposmod(gahui_walk_phase, 1.0) * GAHUI_WALK_SPAN
			# Looping must not be mistaken for a backwards seek and restart the blend.
			source.rig.local_time = t
		var frame := Engine.get_process_frames()
		if frame != gahui_last_sample_frame or key != gahui_last_sample_key or not is_equal_approx(t, gahui_last_sample_age):
			source.rig.sample(clip,t,false,delta,clock)
			if gahui_motion_hook.is_valid(): gahui_motion_hook.call(key,t,delta)
			gahui_last_sample_frame = frame
			gahui_last_sample_key = key
			gahui_last_sample_age = t
		source.prey.position = world
		source.prey.hide()
		source.ally_feet.clear()
		for foot in allies:
			if foot.distance_to(position) < .1: continue
			var px := ((foot-position)/scale/visual_correction()-display.position)/display.scale
			source.ally_feet.append(_floor_point(camera,px))
		source._sample_water()
	else:
		source.effects.targets[0].position = world
		if source.approved.handles(source.motion): source.approved.sample(age)
		else: source._set_pose(source.motion,age)
		skeleton = source.rig
		rig = skeleton
	overlay.position = display.position*visual_correction()
	overlay.scale = display.scale*visual_correction()
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func animate(delta: float, movement: Vector2, _phase: float, walking: bool, _action: String, _time: float, paused: bool) -> void:
	if not enabled or paused: return
	if not movement.is_zero_approx(): pivot.rotation.y = heading
	sample_action("walk" if walking else "idle",authored_age+delta)

func _exit_tree() -> void:
	gahui_motion_hook = Callable()
	if source == null: return
	if character == "gahui":
		for voice in source.cast_audio:
			if is_instance_valid(voice): voice.stop()
		if is_instance_valid(source.heal_audio): source.heal_audio.stop()
	elif source.approved != null: source.approved.dispose()

func _measure_gahui_stride() -> void:
	# Measure the approved loop in world units instead of copying capture speed.
	var low := INF
	var high := -INF
	var forward: Vector3 = source.rig.global_basis.z.normalized()
	for step in 25:
		var t := GAHUI_WALK_START + GAHUI_WALK_SPAN * float(step) / 24.0
		source.rig.local_time = t
		source.rig.sample("06_Walk", t, false, 0.0, 0.0)
		var foot := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone("LeftFoot")).origin)
		var hips := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone("Hips")).origin)
		var reach := (foot - hips).dot(forward)
		low = minf(low, reach)
		high = maxf(high, reach)
	gahui_walk_stride = maxf(.1, 2.0 * (high - low) * .75)
	source.rig.sample("09_CombatReady", 0.0, false, .20, 0.0)

func campaign_bone_point(label: String) -> Vector2:
	if skeleton == null: return position
	var native: String = {"head":"Head","chest":"Chest" if character == "bau" else "Spine","spine":"Chest" if character == "bau" else "Spine","root":"Hips"}.get(label,label)
	var index := skeleton.find_bone(native)
	if index < 0: index = 0
	var world := skeleton.to_global(skeleton.get_bone_global_pose(index).origin)
	return position + (display.position+camera.unproject_position(world)*display.scale)*scale*visual_correction()

func _cleanup_unused_nodes() -> void:
	# Source scripts allocate optional UI/drill helpers as members. They are not
	# part of campaign presentation and must not survive a screen replacement.
	var unused: Array[Node] = []
	for entry in source.get_property_list():
		if not (int(entry.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE): continue
		var value: Variant = source.get(entry.name)
		if value is Node and value.get_parent() == null and value != source and value != source.view: unused.append(value)
	for value in unused:
		if is_instance_valid(value): _free_unused_tree(value)
	_free_view_helpers(source.view)

func _free_unused_tree(node: Node) -> void:
	_free_view_helpers(node)
	node.free()

func _free_view_helpers(node: Node) -> void:
	var unused: Array[Node] = []
	for entry in node.get_property_list():
		if not (int(entry.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE): continue
		var value: Variant = node.get(entry.name)
		if value is Node and value != node and value.get_parent() == null: unused.append(value)
	for value in unused:
		if is_instance_valid(value): _free_unused_tree(value)

func visual_correction() -> float:
	var material := display.material as ShaderMaterial
	if material == null: return 1.0
	var factor := 1.0
	for key in ["visual_scale","ally_presentation_scale","focus_scale"]:
		var value: Variant = material.get_shader_parameter(key)
		if value != null: factor *= float(value)
	return factor

func _native_silhouette() -> float:
	var left := INF
	var right := -INF
	for mesh: MeshInstance3D in source.model.find_children("*","MeshInstance3D",true,false):
		var bounds := mesh.get_aabb()
		for corner in 8:
			var screen := camera.unproject_position(mesh.to_global(bounds.get_endpoint(corner)))
			left = minf(left,screen.x)
			right = maxf(right,screen.x)
	var ppm := camera.unproject_position(Vector3.ZERO).distance_to(camera.unproject_position(camera.global_basis.x))
	return maxf(.01,(right-left)/ppm)

static func _floor_point(view_camera:Camera3D, pixel:Vector2) -> Vector3:
	var origin:=view_camera.project_ray_origin(pixel)
	var ray:=view_camera.project_ray_normal(pixel)
	return origin+ray*(-origin.y/ray.y)
