extends SceneTree
const C = preload("res://scripts/hunt_chapter_one_catalog.gd")
var checks := 0
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	checks += 1
	print("VEIL STORY ", "PASS " if ok else "FAIL ", label)
	if not ok: failures += 1
func run() -> void:
	create_timer(180.0).timeout.connect(func():quit(99))
	var app = load("res://scenes/game.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.application_active = true
	app.hunt_background_suppressed = true
	app.model.start_new({},true)
	app.model.state[C.INTRO_SEEN_KEY] = true
	var clears := {}
	for i in 3: clears[C.STAGE_KEYS[i]] = true
	app.model.state[C.CLEARS_KEY] = clears
	await app.enter_game()
	await physics_frame
	await physics_frame
	app.hunt_stage = C.route_id(4)
	app.show_screen("hunt")
	await process_frame
	var h = app.hunt
	h.set_process(false)
	h.advance_arrival(h.arrival_duration)
	h.settle_age=.3
	h._process(0.)
	h.start_combat()
	var applied := false
	var expired := false
	var long_hold := false
	var all_match := true
	var ever_wave := false
	var last_count := 0
	var live_samples := 0
	var wide = null
	var shot_stage := 0
	for index in 950:
		h._process(1.0/30.0)
		var b = h.chapter_story_battle
		if not is_instance_valid(b): continue
		var fx = b.rally_veil
		var count := 0
		var expect := 0
		for k in mini(int(b.ally_slots), b.units.size()):
			var u:Dictionary=b.units[k]
			var live := float(u.rally)>float(b.elapsed) and int(u.hp)>0 and not bool(u.get("story_dormant",false)) and str(b.story_outcome).is_empty()
			var shell = fx.get_node_or_null("RallyVeil%d"%k)
			if live: expect += 1
			if is_instance_valid(shell) and shell.visible: count += 1
		ever_wave = ever_wave or bool(fx.get_node("PartyRallyWave").visible)
		if expect>0:
			applied=true
			live_samples += 1
			if live_samples>61 and count==expect: long_hold=true
		if applied and expect==0 and count==0 and last_count>0:expired=true
		if applied and int(b.effect_level)==0 and abs(count-expect)>0: all_match=false
		last_count=count
		if OS.get_environment("VEIL_STORY_SHOTS") != "":
			var path := OS.get_environment("VEIL_STORY_SHOTS")
			if shot_stage == 0 and bool(fx.get_node("PartyRallyWave").visible) and live_samples > 15:
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(path.path_join("veil-story-on.png"))
				shot_stage = 1
			if shot_stage == 1 and expect > 0 and live_samples > 63:
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(path.path_join("veil-story-held.png"))
				shot_stage = 2
		if expired: break
		if index%3==0: await process_frame
	ck(applied, "real 1-4 story reached buff grant")
	ck(ever_wave, "real grant triggered the shared opening")
	ck(long_hold, "personal shell persists after the opening")
	ck(all_match, "all visible shells match active living recipients")
	ck(expired, "last actual expiry removes the effect")
	app.queue_free()
	await process_frame
	print("VEIL STORY RESULT ",checks," checks ",failures," failures")
	quit(int(failures>0))
