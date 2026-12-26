extends SceneTree
## Real Main and GUI paths, with a bounded one-resource fake for repeatable faults only.
const Preloader := preload("res://scripts/hunt_resource_preload.gd")
const Model := preload("res://scripts/combat_motion_profile.gd")
const FOREST: String = Model.ANIMAL_MODELS["forest"]
const STAG: String = Model.ANIMAL_MODELS["stag"]
const JUVENILE: String = Model.ANIMAL_MODELS["juvenile"]
const ADULT: String = Model.ANIMAL_MODELS["adult"]
class Controlled extends "res://scripts/hunt_resource_preload.gd":
	var target := ""
	var mode := "hold"
	var requests := 0
	var collected_failures := 0
	func _cached(path: String) -> Resource:
		return null if path == target else super._cached(path)
	func _request(path: String) -> Error:
		if path != target:return super._request(path)
		requests += 1
		return OK
	func _status(path: String) -> int:
		if path != target:return super._status(path)
		if mode == "hold":return ResourceLoader.THREAD_LOAD_IN_PROGRESS
		if mode == "fail":return ResourceLoader.THREAD_LOAD_FAILED
		return ResourceLoader.THREAD_LOAD_LOADED
	func _collect(path: String) -> Resource:
		if path != target:return super._collect(path)
		if mode == "fail":
			collected_failures += 1
			return null
		return ResourceLoader.load(path)

var app
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("run")

func ck(ok: bool, desc: String) -> void:
	checks += 1
	if not ok:failures += 1
	print(("PASS " if ok else "FAIL ")+desc)

func frames(n: int) -> void:
	for i in n: await process_frame

func touch(at: Vector2, down: bool, finger := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = at
	e.pressed = down
	root.push_input(e,true)

func press(at: Vector2, finger := 0) -> void:
	touch(at,true,finger)
	touch(at,false,finger)

func button_pos(name: String) -> Vector2:
	var b := app.stage.find_child(name,true,false) as Control
	return b.get_global_rect().get_center() if b else Vector2.INF

func selector() -> Node:
	return app.stage.find_child("HuntStageSelection",true,false)

func open_selector(initial: int) -> Node:
	app.hunt_stage = initial
	app.show_screen("hunt_select")
	await frames(2)
	return selector()

func finish_intro(current: Node) -> void:
	if not current.entry_finished:
		press(root.get_visible_rect().get_center())
		await frames(1)

func wait_for_prep() -> Node:
	var until := Time.get_ticks_msec()+12000
	while app.hunt_preparing and Time.get_ticks_msec()<until:
		await process_frame
		OS.delay_usec(900)
	return app.hunt if app.screen=="hunt" else null

func includes_all(list: PackedStringArray, paths: Array) -> bool:
	return paths.all(func(path): return list.has(path))

func unique(list: PackedStringArray) -> bool:
	var seen := {}
	for path in list:
		if seen.has(path):return false
		seen[path] = true
	return true

func pending_any(list: PackedStringArray) -> bool:
	for path in list:
		if app.hunt_preloader.state(path)==Preloader.State.PENDING:return true
	return false

class FrameQueue extends "res://scripts/hunt_resource_preload.gd":
	var requests := 0
	var drains := 0
	var released := false
	func _cached(_path:String) -> Resource:return null
	func _exists(_path:String) -> bool:return true
	func _request(_path:String) -> Error:
		requests+=1
		return OK
	func _status(_path:String) -> int:
		return ResourceLoader.THREAD_LOAD_LOADED if released else ResourceLoader.THREAD_LOAD_IN_PROGRESS
	func _collect(_path:String) -> Resource:
		drains+=1
		return Resource.new()

func check_dispatch() -> void:
	var cache := FrameQueue.new()
	var paths := PackedStringArray(["a.gd","b.gd","one","two","three"])
	cache.set_paths(paths,PackedStringArray(["effect"]),true)
	ck(cache.requests==2 and cache.in_flight.has("one"),"idle dispatch skips busy scripts and starts two loads")
	ck(cache.state("b.gd")==Preloader.State.PENDING,"deferred script gates preparation")
	cache.set_paths(paths)
	ck(cache.requests==4 and not cache.in_flight.has("b.gd"),"foreground dispatch promotes assets without overlapping script imports")
	cache.released=true
	cache.pump()
	ck(cache.requests==5 and cache.in_flight.has("b.gd") and cache.drains==4,"second script starts after first collection")
	cache.set_paths(PackedStringArray(["c.gd"]))
	cache.set_paths(PackedStringArray())
	cache.finish_pending()
	ck(cache.drains==5 and cache.requests==5 and cache.state("c.gd")==Preloader.State.MISSING and cache.held.is_empty(),"exit drains stale imports and cancels deferred work")

func check_shutdown() -> void:
	var cache := FrameQueue.new()
	cache.set_paths(PackedStringArray(["one","two","three"]),PackedStringArray(["later"]),true)
	cache.begin_shutdown()
	cache.prioritize_results(false)
	cache.set_paths(PackedStringArray(["unexpected"]))
	cache.pump()
	ck(cache.requests==2 and cache.drains==0 and cache.queue.is_empty() and cache.deferred.is_empty() and not cache.request("unexpected"),"shutdown defers unfinished workers and rejects new work")
	cache.released=true
	await frames(2)
	cache.pump()
	await process_frame
	cache.pump()
	ck(cache.in_flight.is_empty() and cache.drains==2,"shutdown collects each completed worker once")

func check_optional_frames() -> void:
	var cache := FrameQueue.new()
	var effects := PackedStringArray()
	for i in 20:effects.append("effect%d"%i)
	cache.set_paths(PackedStringArray(),effects)
	cache.pump()
	await process_frame
	cache.pump()
	ck(cache.requests==8 and cache.in_flight.size()==8,"slow optional frames stay within the eight-request budget")
	cache.set_paths(PackedStringArray(),effects)
	cache.released=true
	await process_frame
	cache.pump()
	ck(cache.requests==16 and cache.drains==8 and cache.held.size()==8,"reselecting retains work without duplicate loads")
	cache.set_paths(PackedStringArray())
	await process_frame
	cache.pump()
	ck(cache.requests==16 and cache.drains==16 and cache.held.is_empty() and cache.in_flight.is_empty(),"cancellation drops queued frames and drains outstanding requests")

func run() -> void:
	var safe := OS.get_environment("APPDATA").replace("\\","/").to_lower()
	if not safe.contains("hunt-preload-qa") or not OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(safe+"/"):
		quit(90)
		return
	check_dispatch()
	await check_shutdown()
	await check_optional_frames()
	app = load("res://scenes/game.tscn").instantiate()
	root.add_child(app)
	await process_frame
	if not app.model.start_new({},true):quit(91);return
	# Resource navigation is tested here; the current first-view cinematic has its own suite.
	app.model.state[app.HUNT_CHAPTER_ONE.INTRO_SEEN_KEY]=true
	await app.enter_game()
	await frames(30)
	# Earliest real 1-1 entry in a fresh process, while threaded assets may still be cold.
	var old_preview: WeakRef = weakref(app.build_preview)
	var start_ms := Time.get_ticks_msec()
	var s := await open_selector(0)
	ck(old_preview.get_ref()==null,"leaving the village releases its world-space construction preview")
	var prep_paths:PackedStringArray = app.hunt_preparation_paths(0)
	ck(not s.entry_finished and app.hunt_preloader.wanted.has(FOREST),"selector constructor queued actual resources while entry animation is still running")
	ck(includes_all(prep_paths,app.HUNT_PREP_MODELS.han) and not prep_paths.has(app.HUNT_PREP_MODELS.uram[0]) and not prep_paths.has(app.HUNT_PREP_MODELS.saebom[0]) and prep_paths.has(FOREST) and not prep_paths.has(ADULT) and not prep_paths.has(JUVENILE),"cold 1-1 queues only Han and only its actual prey")
	var result_media := Preloader.result_assets(app.reduced_ui_motion())
	ck(app.hunt_preloader.optional.size()==71+result_media.size() and Array(result_media).all(func(path):return app.hunt_preloader.optional.has(path)) and Array(app.hunt_effect_paths.han).all(func(path):return app.hunt_preloader.optional.has(path)),"first 1-1 warms Han's 71 frames and optional results")
	ck(unique(prep_paths) and Array(prep_paths).all(func(path):return not path.contains("success") and not path.contains("failure") and not path.contains("meshy6k")),"first-open manifest deduplicates and excludes result media or generic models")
	await finish_intro(s)
	var possible_wait := pending_any(prep_paths)
	var tap_ms := Time.get_ticks_msec()
	press(button_pos("PrepareHunt"))
	var actual := await wait_for_prep()
	ck(is_instance_valid(actual) and actual.preparation.visible and not actual.running,"cold animation skip then immediate real touch opens the correct preparation, not VS")
	ck(app.hunt_loading==null,"cold transition leaves no obsolete loading layer")
	print("MEASURE cold_selector_to_prep_ms=",Time.get_ticks_msec()-start_ms," cold_click_to_prep_ms=",Time.get_ticks_msec()-tap_ms," pending_before_click=",possible_wait)

	# Real normal animation, warm repeat (no simulated loader). First tap transitions synchronously.
	s = await open_selector(0)
	var warm_deadline := Time.get_ticks_msec()+12000
	while not s.entry_finished and Time.get_ticks_msec()<warm_deadline:
		await process_frame
		OS.delay_usec(1000)
	ck(s.entry_finished,"normal entry animation can finish without being touched")
	ck(not pending_any(prep_paths),"normal repeat uses retained finished handles")
	tap_ms = Time.get_ticks_msec()
	press(button_pos("PrepareHunt"))
	ck(app.screen=="hunt" and app.hunt_loading==null and not app.hunt_preparing,"already-ready click enters the scene immediately without a loading frame")
	print("MEASURE warm_click_return_ms=",Time.get_ticks_msec()-tap_ms)

	# Select an actual different, unlocked roster; dedup duplicated stag/forest.
	app.model.state.hunt_cleared=2
	s = await open_selector(0)
	await finish_intro(s)
	press(button_pos("HuntStage2"))
	ck(app.hunt_stage==2 and app.hunt_preloader.wanted.has(STAG) and app.hunt_preloader.wanted.has(FOREST) and not app.hunt_preloader.wanted.has(JUVENILE),"touching unlocked 1-3 warms only that catalog prey pair")
	ck(app.hunt_preloader.optional.size()==130+result_media.size() and Array(result_media).all(func(path):return app.hunt_preloader.optional.has(path)) and Array(app.hunt_effect_paths.uram).all(func(path):return app.hunt_preloader.optional.has(path)),"first 1-3 adds Uram's 59 frames before his arrival")
	prep_paths = app.hunt_preparation_paths(3) # Current 1-4 roster contains the duplicate flower deer.
	ck(app.hunt_preparation_paths(2).count(STAG)==1 and prep_paths.count(FOREST)==1,"repeated prey appearances still request each actual resource once")
	press(button_pos("PrepareHunt"))
	actual = await wait_for_prep()
	ck(is_instance_valid(actual) and actual.chapter_story_number==3 and actual.chapter_prep_foes.size()==2 and actual.chapter_prep_foes[0].native_species=="stag" and actual.chapter_prep_foes[1].native_species=="forest","selected stage builds its exact native roster")

	# Repeatably slow resource: intro skip and repeated press must await one request and not double-enter.
	var fake := Controlled.new()
	fake.target = FOREST
	app.hunt_preloader.finish_pending()
	app.hunt_preloader = fake
	s = await open_selector(0)
	ck(fake.requests==1,"one request queued for actual prey before the opening animation ends")
	await finish_intro(s)
	var prepare_at := button_pos("PrepareHunt")
	press(prepare_at)
	press(prepare_at,1)
	ck(app.screen=="hunt_select" and app.hunt_preparing and is_instance_valid(app.hunt_preparation_input) and not is_instance_valid(app.hunt_loading) and fake.requests==1,"fast double touch is blocked immediately without flashing the loading overlay")
	# The indicator has an intentional delay; keep the slow resource blocked.
	# The overlay measures wall time. A fixed-FPS test can run faster than real time.
	var overlay_deadline := Time.get_ticks_msec() + ceili((app.HUNT_LOADING_SHOW_DELAY + .1) * 1000.)
	while not is_instance_valid(app.hunt_loading) and Time.get_ticks_msec() < overlay_deadline:
		await process_frame
		OS.delay_usec(900)
	await process_frame
	ck(app.screen=="hunt_select" and app.hunt_preparing and is_instance_valid(app.hunt_loading) and fake.requests==1,"slow preparation shows the delayed overlay with one request")
	fake.mode = "ready"
	actual = await wait_for_prep()
	ck(is_instance_valid(actual) and actual.stage_one_one and fake.requests==1 and app.hunt_loading==null,"one cold request completes and enters once")

	# Old selection invalidated mid-wait; no stale navigation or pinned off-stage pack after completion.
	fake = Controlled.new()
	fake.target = STAG
	app.hunt_preloader.finish_pending()
	app.hunt_preloader = fake
	s = await open_selector(2)
	await finish_intro(s)
	press(button_pos("PrepareHunt"))
	ck(app.hunt_preparing,"stage-change check begins with a real pending request")
	s.choose(0) # A selection update from another input path while the earlier request is still in flight.
	await frames(3)
	ck(app.screen=="hunt_select" and app.hunt_stage==0 and not app.hunt_preparing and app.hunt_loading==null,"superseded request cannot enter the old stage")
	fake.mode = "ready"
	await frames(3)
	ck(not fake.held.has(STAG) and not fake.in_flight.has(STAG),"obsolete stage task is drained without holding its resource")
	press(button_pos("PrepareHunt"))
	actual = await wait_for_prep()
	ck(is_instance_valid(actual) and actual.stage_one_one,"new choice prepares correctly after stale request is rejected")

	# Terminal resource failure has one retry, then a friendly same-screen error and usable Back.
	fake = Controlled.new()
	fake.target = FOREST
	app.hunt_preloader.finish_pending()
	app.hunt_preloader = fake
	s = await open_selector(0)
	await finish_intro(s)
	press(button_pos("PrepareHunt"))
	fake.mode = "fail"
	await frames(8)
	ck(fake.requests==2 and fake.collected_failures==2 and not app.hunt_preparing,"failed resource is drained and retried only once this attempt")
	ck(app.screen=="hunt_select" and app.hunt_loading==null and app.toast_time>0.0,"hard failure keeps the selector usable with a friendly retry message")
	fake.mode = "ready"
	press(button_pos("PrepareHunt"))
	actual = await wait_for_prep()
	ck(is_instance_valid(actual) and actual.stage_one_one and fake.requests==3,"a later explicit retry can finish successfully")
	# An engine lifecycle pause is separate from dismissing the selector animation.
	fake = Controlled.new()
	fake.target = FOREST
	app.hunt_preloader.finish_pending()
	app.hunt_preloader = fake
	s = await open_selector(0)
	await finish_intro(s)
	press(button_pos("PrepareHunt"))
	app.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	fake.mode = "ready"
	await frames(8)
	ck(app.screen=="hunt_select" and app.hunt_preparing and not app.application_active,"background completion never navigates while the app is inactive")
	app.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	actual = await wait_for_prep()
	ck(is_instance_valid(actual) and app.application_active and app.hunt_loading==null,"same still-current preparation opens only after application resumes")

	# Physical Back while pending must cancel navigation, not block the next attempt.
	fake = Controlled.new()
	fake.target = FOREST
	app.hunt_preloader.finish_pending()
	app.hunt_preloader = fake
	s = await open_selector(0)
	await finish_intro(s)
	press(button_pos("PrepareHunt"))
	app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	fake.mode = "ready"
	await frames(8)
	ck(not app.hunt_preparing and app.screen=="hunt_select" and app.hunt_loading==null,"Back cancels a pending preparation without exiting or re-opening")

	if "--watchdog" in OS.get_cmdline_user_args():
		fake = Controlled.new()
		fake.target = FOREST
		app.hunt_preloader.finish_pending()
		app.hunt_preloader = fake
		s = await open_selector(0)
		await finish_intro(s)
		press(button_pos("PrepareHunt"))
		var watchdog_start:=Time.get_ticks_msec()
		actual = await wait_for_prep()
		var timed_out_ms:=Time.get_ticks_msec()-watchdog_start
		ck(actual==null and app.screen=="hunt_select" and not app.hunt_preparing and app.hunt_loading==null and timed_out_ms>=9500 and timed_out_ms<12000,"stalled worker is bounded by the current-screen watchdog")
		fake.mode = "ready"
		await frames(8)

	app.show_screen("play")
	await frames(4)
	var previews: Array = app.world.get_children().filter(func(child):return child is BuildPreview)
	ck(previews.size()==1 and previews[0]==app.build_preview and is_instance_valid(app.build_preview.cost_display),"one functional construction preview after returning to village")
	app.queue_free()
	await frames(7)
	print("RESULT ",checks-failures,"/",checks)
	quit(failures)
