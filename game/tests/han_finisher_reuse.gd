extends SceneTree
# Run with --headless --script res://tests/han_finisher_reuse.gd -- --test-ui
const Catalog = preload("res://scripts/hunt_chapter_one_catalog.gd")
var failures := 0

func _initialize():
	run.call_deferred()

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		push_error(label)

func run():
	if "--test-ui" not in OS.get_cmdline_user_args():
		quit(90)
		return
	var app = load("res://scenes/game.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.application_active = true
	app.hunt_background_suppressed = true
	app.model = GameState.new(SaveStore.new("user://qa_han_finisher"))
	app.model.start_new({}, true)
	app.model.state[Catalog.INTRO_SEEN_KEY] = true
	var clears := {}
	for key in Catalog.STAGE_KEYS:
		clears[key] = true
	app.model.state[Catalog.CLEARS_KEY] = clears
	app.model.state["first_combat_controls_learned"] = true
	await app.enter_game()
	if app.modal: app.close_modal()
	for party in [["uram","saebom"],["han","uram","saebom"]]:
		app.model.state["hunt_party_selection"] = party
		app.hunt_stage = Catalog.route_id(10)
		app.show_screen("hunt")
		await process_frame
		var h = app.hunt
		h.set_process(false)
		h.advance_arrival(h.arrival_duration)
		h.settle_age = .3
		h.update_actors(0.)
		h._stage_combat_frame()
		var fx = h.staged_squad.prepared_han_finish
		check(is_instance_valid(fx) == party.has("han"), "preparation follows party")
		if fx != null: check(not fx.visible, "hidden before VS")
		h.start_combat()
		for i in 600:
			if is_instance_valid(h.chapter_story_battle) and h.chapter_story_battle.elapsed > 0.: break
			h._process(1./30.)
			if i % 15 == 0: await process_frame
		var b = h.chapter_story_battle
		check(b.prepared_han_finish == fx and b.han_finish == null, "VS preserves idle instance")
		if party.has("han") and is_instance_valid(fx):
			var mesh = fx.spirit.drawing
			var count = fx.find_children("*","",true,false).size()
			for n in 3:
				var target = b.ally_slots
				b.units[target].feet += Vector2(6,4)
				b._begin(0,"chain",target)
				check(b.han_finish == fx and fx.spirit.drawing == mesh, "reuse on cast")
				check(fx.spirit.cuts[0].is_empty() and fx.spirit.cuts[1].is_empty(), "clear both old cuts")
				check(fx.goal == b.units[target].feet and fx.home == b.units[0].feet,"anchors")
				for j in fx.ice.size():
					check(fx.ice[j][0] == fx.goal + fx.ice_offsets[j],"ice placement")
				for frame in [0,60,75,97,110,211,240,320]:
					fx.animate(frame,fx.home,fx.home+Vector2(12,-40))
					check(fx.plane.visible == (frame >= 204 and frame <= 311),"split timing")
					if n == 0 and frame == 211: break
				b._end_han_finish()
				await process_frame
				check(not fx.visible and not fx.is_queued_for_deletion(), "hidden between casts")
				check(fx.find_children("*","",true,false).size() == count, "stable effect tree")
		app.hunt_preloader.finish_pending()
		app.show_screen("hunt_select")
		await process_frame
		await process_frame
		check(not is_instance_valid(fx), "released with battle")
	app.hunt_preloader.finish_pending()
	app.queue_free()
	for i in 8: await process_frame
	print("HAN_REUSE failures ", failures)
	quit(int(failures > 0))
