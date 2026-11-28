extends SceneTree
## Pass the RES-053 source directory and an existing destination after --.

const FRAME := Vector2i(80, 100)
const FLOOR := Vector2i(40, 89)
const COLUMNS := 8
const SAMPLES := 24
# This one-second stroke begins and ends in matching poses. The axe hits on frame 125.
const FIRST_SOURCE_FRAME := 100
const SOURCE_FRAME_COUNT := 30
const CLIP := &"10_Gather"

func _initialize() -> void:
	call_deferred("bake")

func bake() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		quit(2)
		return
	var viewport := SubViewport.new()
	viewport.size = Vector2i(256, 280)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_2X
	root.add_child(viewport)
	var world := Node3D.new()
	viewport.add_child(world)
	# Match the approved village atlas framing and lighting.
	var ambient := WorldEnvironment.new()
	ambient.environment = Environment.new()
	ambient.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambient.environment.ambient_light_color = Color("fff0d9")
	ambient.environment.ambient_light_energy = .5
	world.add_child(ambient)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -35, 0)
	sun.light_color = Color("fff1d1")
	sun.light_energy = 1.05
	world.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25, 145, 0)
	fill.light_energy = .22
	world.add_child(fill)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.0 * viewport.size.y / (FRAME.y * 2.0)
	world.add_child(camera)
	camera.position = Vector3(0, 3.6, 6)
	camera.look_at(Vector3(0, 1.45, 0))
	var crop := Rect2i(Vector2i(camera.unproject_position(Vector3.ZERO).round()) - FLOOR * 2, FRAME * 2)
	for sex in ["Man", "Woman"]:
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		var error := doc.append_from_file(args[0].path_join("Resident-%s-01-11.glb" % sex), state)
		if error != OK:
			quit(error)
			return
		var actor := doc.generate_scene(state) as Node3D
		world.add_child(actor)
		var travel := actor.get_node("Travel") as Node3D
		var axe := travel.get_node("StoneAxe") as Node3D
		var player := actor.get_node("AnimationPlayer") as AnimationPlayer
		if not player.has_animation(CLIP) or player.get_animation(CLIP).length < (FIRST_SOURCE_FRAME + SOURCE_FRAME_COUNT) / 30.0:
			push_error("Missing RES-053 stone gathering sequence")
			quit(3)
			return
		player.play(CLIP)
		player.advance(0.0)
		player.pause()
		var atlas := Image.create_empty(FRAME.x * COLUMNS, FRAME.y * SAMPLES * 4 / COLUMNS, false, Image.FORMAT_RGBA8)
		for sample in SAMPLES:
			var source_frame := FIRST_SOURCE_FRAME + sample * float(SOURCE_FRAME_COUNT) / SAMPLES
			player.seek(source_frame / 30.0, true)
			travel.position = Vector3.ZERO
			if axe.scale.length_squared() < .1:
				push_error("Missing axe transform at source frame %f" % source_frame)
				quit(4)
				return
			for direction in 4:
				actor.rotation.y = direction * TAU / 4.0
				viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
				await process_frame
				await RenderingServer.frame_post_draw
				var image := viewport.get_texture().get_image().get_region(crop)
				image.convert(Image.FORMAT_RGBA8)
				image.resize(FRAME.x, FRAME.y, Image.INTERPOLATE_LANCZOS)
				var bounds := image.get_used_rect()
				if bounds.position.x < 1 or bounds.position.y < 1 or bounds.end.x >= FRAME.x or bounds.end.y >= FRAME.y or bounds.size.y < 36:
					push_error("Clipped or empty stone pose %s %d %d %s" % [sex, sample, direction, bounds])
					quit(5)
					return
				var tile := sample * 4 + direction
				atlas.blit_rect(image, Rect2i(Vector2i.ZERO, FRAME), Vector2i(tile % COLUMNS, tile / COLUMNS) * FRAME)
		error = atlas.save_png(args[1].path_join("res053-%s-stone.png" % sex.to_lower()))
		if error != OK:
			quit(error)
			return
		print("Stone gathering atlas ", sex, " ", SAMPLES * 4, " frames")
		actor.free()
	quit()
