extends SceneTree
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
func _initialize():
	run.call_deferred()

func run():
	if not "--test-ui" in OS.get_cmdline_user_args() or not "hunt-pause-qa" in OS.get_user_data_dir():
		quit(90)
		return
	var app=load("res://scenes/game.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.application_active=true
	app.hunt_background_suppressed=true
	app.model=GameState.new(SaveStore.new("user://pause-retry-%d"%Time.get_ticks_usec()))
	app.model.start_new({},true)
	app.model.state[Catalog.INTRO_SEEN_KEY]=true
	await app.enter_game()
	await physics_frame
	await physics_frame
	for replay in [false,true]:
		var saved={"ch1-01":true}
		if replay:saved["ch1-02"]=true
		app.model.state[Catalog.CLEARS_KEY]=saved
		app.hunt_stage=Catalog.route_id(2)
		app.show_screen("hunt")
		await process_frame
		var h=app.hunt
		h.set_process(false)
		h.advance_arrival(h.arrival_duration)
		h.settle_age=.3
		h.start_combat()
		for i in 480:
			h._process(1./120.)
			if is_instance_valid(h.chapter_story_battle) and not is_instance_valid(h.stone_opening) and h.running:break
		var b=h.chapter_story_battle
		if not is_instance_valid(b) or b.story_encounter.first_visit==replay:
			push_error("unexpected branch")
			quit(1)
			return
		for i in 90:h._process(1./60.)
		h.pause_battle()
		var t=b.elapsed
		var positions=b.units.map(func(u):return [u.hp,u.sp,u.age,u.feet])
		for i in 120:h._process(1./60.)
		if not is_instance_valid(h.exit_popup) or b.elapsed!=t or b.units.map(func(u):return [u.hp,u.sp,u.age,u.feet])!=positions:
			push_error("pause did not freeze actors")
			quit(2)
			return
		h.resume_battle()
		for i in 20:h._process(1./60.)
		if b.elapsed<=t or b.elapsed>t+.5:
			push_error("resume jumped or stalled")
			quit(3)
			return
		print("PASS 1-2 replay=",replay," pause at ",t," resume ",b.elapsed)
		app.hunt_preloader.finish_pending()
		app.show_screen("play")
		for i in 5:await process_frame
	app.queue_free()
	for i in 8:await process_frame
	print("PAUSE RETRY PASS")
	quit()
