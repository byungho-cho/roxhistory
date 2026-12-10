extends SceneTree

const OUT := "D:/workspace/roxhistory/build/qa-han-levelup483"
var app
var checks := 0
var failures := 0
var recording := false
var movie_frame := 0
var movie_times: Array[int] = []

func _initialize(): run.call_deferred()
func ck(ok: bool, message: String):
	checks += 1
	print("HAN483 ", "PASS " if ok else "FAIL ", message)
	if not ok: failures += 1
func frames(count: int):
	for i in count:
		await process_frame
		await RenderingServer.frame_post_draw
		if recording:
			root.get_texture().get_image().save_png(OUT + "/movie/%04d.png" % movie_frame)
			movie_times.append(Time.get_ticks_msec())
			movie_frame += 1
func seconds(duration: float):
	var until := Time.get_ticks_msec() + int(duration * 1000.0)
	while Time.get_ticks_msec() < until: await frames(1)
func shot(name: String):
	await frames(1)
	root.get_texture().get_image().save_png(OUT + "/" + name + ".png")
func touch(point: Vector2, down: bool, canceled := false):
	var event := InputEventScreenTouch.new()
	event.index = 3; event.position = point; event.pressed = down; event.canceled = canceled
	root.push_input(event, true)
func drag(point: Vector2):
	var event := InputEventScreenDrag.new()
	event.index = 3; event.position = point
	root.push_input(event, true)
func run():
	if '--test-ui' not in OS.get_cmdline_user_args(): quit(90); return
	create_timer(180.0).timeout.connect(func(): quit(99))
	Engine.max_fps = 24
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	DirAccess.make_dir_recursive_absolute(OUT + "/movie")
	app = load('res://scenes/game.tscn').instantiate(); root.add_child(app)
	await frames(1)
	app.application_active = true; app.hunt_background_suppressed = true
	app.model.start_new({}, true)
	for dims in [Vector2i(1280,720), Vector2i(1280,966)]:
		root.size = dims; app.show_screen('hero_level_up'); await frames(4)
		var view = app.hero_level_up
		var clips = view.LEVEL_UP_CLIPS[0]
		ck(view.selected == 0 and view.hero_video.loop and view.hero_video.stream == clips[0], 'Han enters idle, never automatic action')
		ck(view.hero_video.get_parent() == view.active_foreground, 'clip remains in existing moving foreground')
		ck(view.hero_video.material.shader == view.VALLEY_PACKED_SHADER, 'existing packed-alpha shader')
		var unit: float = view.valley_viewport.size.y / 720.0
		var foot: Vector2 = view.hero_video.position + Vector2(360,680) * (407.0 / 600.0) * unit
		ck(foot.is_equal_approx(view.hero_footline(view.valley_viewport)), 'existing footline preserved')
		ck(is_equal_approx(view.hero_video.size.y * 600.0 / 720.0,407.0 * unit), 'existing body height407 preserved')
		var old_touch := Rect2(view.hero_footline(view.valley_viewport) + (Vector2(385,64) - Vector2(670,973)) * (407.0/888.0) * unit,Vector2(500,925)*(407.0/888.0)*unit)
		var new_touch := Rect2(view.hero_video.position + view.HAN_TAP_AREA.position * (407.0/600.0)*unit,view.HAN_TAP_AREA.size*(407.0/600.0)*unit)
		ck(old_touch.is_equal_approx(new_touch), 'old extra Han touch rectangle preserved exactly')
		var at: Vector2 = view.board.get_global_transform() * Vector2(850,350)
		# Per-frame PNG capture is opt-in: disk stalls distort real-time decoder
		# timing. The review movie uses Godot's fixed-FPS movie writer separately.
		if dims.y == 720 and '--record-frames' in OS.get_cmdline_user_args(): recording = true
		await seconds(4.2)
		ck(view.hero_video.loop and view.hero_video.stream == clips[0], 'two idle loops do not auto-trigger action')
		await shot('idle-' + str(dims.y))
		touch(at,true); touch(at,false)
		await seconds(0.15)
		ck(not view.hero_video.loop and view.hero_video.stream == clips[1], 'actual touch starts action')
		ck(view.touch_voice.stream == view.TOUCH_VOICES[0], 'existing touch voice retained')
		await seconds(0.95)
		await shot('action-' + str(dims.y))
		await seconds(1.1)
		ck(view.hero_video.stream == clips[1] and not view.hero_video.loop, 'action still running after two seconds')
		await seconds(1.2)
		ck(view.hero_video.loop and view.hero_video.stream == clips[0], 'real completion returns to idle after three seconds')
		await shot('returned-' + str(dims.y)); recording = false
		touch(at,true); touch(at,false); await frames(4)
		var generation: int = view.motion_generation
		touch(at,true); touch(at,false); await frames(2)
		ck(view.motion_generation == generation+1 and view.hero_video.stream == clips[1], 'repeat action touch keeps existing restart rule')
		view.play_hero_motion(false); await frames(3)
		var background: Vector2 = view.valley_terrain.position
		var actor: Vector2 = view.active_foreground.position
		touch(at,true); drag(at + Vector2(-65,0))
		ck(view.active_foreground.position.x < actor.x and view.valley_terrain.position.x != background.x, 'drag still moves foreground and panorama separately')
		ck(absf(view.active_foreground.position.x-actor.x) > absf(view.valley_terrain.position.x-background.x), 'existing foreground faster-than-background parallax')
		touch(at + Vector2(-65,0),false,true); await frames(8)
		ck(view.selected == 0 and absf(view.active_foreground.position.x)<0.1 and absf(view.valley_camera)<0.01, 'canceled touch restores panorama and actor without switching')
		touch(at,true); drag(at+Vector2(-230,0)); touch(at+Vector2(-230,0),false); await frames(22)
		ck(view.selected == 1 and view.hero_video.stream.resource_path.contains('/valley/uram-'), 'committed swipe still selects Uram and keeps its clip')
		for index in [2,3,4,0]:
			view.choose(index); await frames(24)
			ck(view.selected == index and view.hero_video.stream == view.LEVEL_UP_CLIPS[index][0 if index==0 else 1], 'roster transition/entrance unchanged except Han idle '+str(index))
		ck(view.hero_video.loop, 'returning to Han restarts approved idle')
		await shot('reentered-' + str(dims.y))
		app.show_screen('title'); await frames(3)
		app.show_screen('hero_level_up'); await frames(4)
		ck(app.hero_level_up.selected == 0 and app.hero_level_up.hero_video.loop, 'screen reentry has no stale action')
	print('HAN483 RESULT ',checks,' checks ',failures,' failures')
	FileAccess.open(OUT+'/result.json',FileAccess.WRITE).store_string(JSON.stringify({'checks':checks,'failures':failures,'movie_frames':movie_frame,'movie_times_ms':movie_times}))
	app.queue_free(); await frames(4)
	quit(int(failures>0))
