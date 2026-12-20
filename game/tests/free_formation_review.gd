extends SceneTree
const Policy = preload("res://scripts/hunt_formation_policy.gd")
const Catalog = preload("res://scripts/hunt_chapter_one_catalog.gd")
const Picker = preload("res://scripts/hunt_party_picker.gd")
var app
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("FORMATION ","PASS " if ok else "FAIL ",label)

func capture(label: String) -> void:
	if "--capture" not in OS.get_cmdline_user_args(): return
	await process_frame
	await RenderingServer.frame_post_draw
	var folder := "E:/RoxHistory/Renders/Formation449/"
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder+label+".png")

func run() -> void:
	if "--test-ui" not in OS.get_cmdline_user_args(): quit(90); return
	for n in range(1,6):
		check(not Policy.free_selection(n,{}),"first 1-%d remains fixed" % n)
		check(Policy.free_selection(n,{"ch1-%02d"%n:true}),"cleared 1-%d permits free party" % n)
	for n in range(6,11): check(Policy.free_selection(n,{"ch1-05":true}),"first 1-%d opens after 1-5"%n)
	check(not Policy.valid([],Policy.HEROES) and not Policy.valid(["han","han"],Policy.HEROES) and not Policy.valid(["han","uram","saebom","bau"],Policy.HEROES),"invalid counts and duplicates rejected")
	check(Picker.active_party({Picker.SAVE_KEY:["gahui"]},Policy.HEROES)==["gahui"],"Han is never forced into valid solo")
	check(Policy.roster(["han"],{"ch1-04":true},false)==["han"],"production cannot acquire review heroes")
	check(Policy.roster(["han"],{"ch1-04":true},true)==["han","gahui","bau"],"review grant is calculated after 1-4")
	app=load("res://scenes/game.tscn").instantiate()
	root.add_child(app)
	await process_frame
	check(app.model.store.directory=="user://formation-review/session","review uses separate save directory")
	app.application_active=true
	app.model.start_new({},true)
	app.model.state[Catalog.INTRO_SEEN_KEY]=true
	await app.enter_game()
	await physics_frame
	await physics_frame
	var clears := {"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true}
	app.model.state[Catalog.CLEARS_KEY]=clears
	var parties: Array = [["han"],["uram"],["saebom"],["gahui"],["bau"],["uram","gahui","bau"]]
	for party: Array in parties:
		app.model.state[Picker.SAVE_KEY]=party.duplicate()
		app.hunt_stage=Catalog.route_id(1)
		app.show_screen("hunt")
		await process_frame
		var h=app.hunt
		h.set_process(false)
		h.advance_arrival(h.arrival_duration)
		h.settle_age=.3
		var actual: Array=[]
		for i in h.prep_ally_indices: actual.append(h.FORMATION_HERO_IDS[i])
		check(actual==party,"preparation preserves "+str(party))
		await capture(str(party[0])+"-preparation" if party.size()==1 else "no-han-preparation")
		h.start_combat()
		for frame in 400:
			h._process(1./60.)
			if is_instance_valid(h.chapter_story_battle): break
		var b=h.chapter_story_battle
		check(is_instance_valid(b),"actual battle starts "+str(party))
		if not is_instance_valid(b): continue
		actual.clear()
		for i in b.ally_slots:
			if not b.units[i].get("story_dormant",false): actual.append(h.FORMATION_HERO_IDS[i])
		check(actual==party,"live party excludes unselected heroes "+str(party))
		for slot in h.prep_ally_indices:
			check(b.units[slot].home.is_equal_approx(b.story_allied_placement[slot]),"deployed ground anchor preserved "+str(slot))
		for frame in 320:
			h._process(1./60.)
			if frame%60==0: await process_frame
		check(b._local_enemy_target(b.ally_slots) in h.prep_ally_indices,"deer targets an actually selected hero "+str(party))
		if party==["gahui"] or party==["bau"]:
			var slot: int=3 if party==["gahui"] else 4
			b.units[slot].sp=3.
			b._play(b.units[slot],"idle")
			b.huds[slot].requested.emit("skill")
			check(b.units[slot].move=="skill" and is_equal_approx(b.units[slot].sp,1.),"real HUD skill spends two SP "+str(party))
		await capture(str(party[0])+"-battle" if party.size()==1 else "no-han-battle")
		for frame in 3800:
			if b.ended: break
			for slot in h.prep_ally_indices:
				if b.units[slot].sp >= 2.0 and b._free_to_cast(slot): b.huds[slot].requested.emit("skill")
			h._process(1./60.)
			if frame%120==0: await process_frame
		print("FORMATION FINISH ",party," elapsed=",b.battle_elapsed()," ended=",b.ended," outcome=",b.story_outcome," running=",h.running," modal=",app.modal)
		check(b.ended and b.story_outcome in ["win","loss"],"real combat resolves without roster lock "+str(party))
		for frame in 2: await process_frame
	# First 1-6 is a free hunt, including solo parties without Uram.
	app.model.state[Catalog.CLEARS_KEY]["ch1-05"]=true
	app.model.state[Picker.SAVE_KEY]=["gahui"]
	app.hunt_stage=Catalog.route_id(6)
	app.show_screen("hunt")
	await process_frame
	var first_six=app.hunt
	first_six.set_process(false)
	first_six.advance_arrival(first_six.arrival_duration)
	first_six.settle_age=.3
	check(first_six._free_formation() and first_six.chapter_story_encounter.first_visit and first_six.prep_ally_indices==[3],"1-6 first entry opens chosen Gahui solo")
	first_six._open_party_picker()
	check(is_instance_valid(first_six.party_picker) and first_six.party_picker.owned==Policy.HEROES,"all five owned and selectable in review picker")
	if is_instance_valid(first_six.party_picker):
		first_six.party_picker.toggle("gahui")
		check(first_six.party_picker.complete.disabled,"zero selected disables confirm")
		first_six.party_picker.toggle("bau")
		first_six.party_picker.toggle("gahui")
		first_six.party_picker.toggle("uram")
		first_six.party_picker.toggle("han")
		check(first_six.party_picker.pending.size()==3 and "han" not in first_six.party_picker.pending,"picker blocks a fourth selected hero")
		first_six.party_picker.toggle("gahui")
		first_six.party_picker.toggle("uram")
		var saved_bau_cell: int=first_six.assigned_cells[4]
		first_six.party_picker.confirm()
		await process_frame
		var ready_until:=Time.get_ticks_msec()+12000
		while app.hunt_preparing and Time.get_ticks_msec()<ready_until:await process_frame
		first_six=app.hunt
		first_six.set_process(false)
		first_six.advance_arrival(first_six.arrival_duration)
		first_six.settle_age=.3
		check(first_six.prep_ally_indices==[4] and first_six.assigned_cells[4]==saved_bau_cell,"picker confirmation saves Bau solo and keeps deployment cell")
	first_six.start_combat()
	for frame in 400:
		first_six._process(1./60.)
		if is_instance_valid(first_six.chapter_story_battle): break
	var six=first_six.chapter_story_battle
	check(is_instance_valid(six) and not six._story_teaching_first_charge() and six.units[0].hp==0,"1-6 has no missing-Uram tutorial lock or forced Han")
	await process_frame
	await RenderingServer.frame_post_draw
	# Previously selected review heroes never replace a first story party.
	for number in range(1,6):
		app.model.state[Catalog.CLEARS_KEY]={}
		for earlier in range(1,number): app.model.state[Catalog.CLEARS_KEY]["ch1-%02d"%earlier]=true
		app.model.state[Picker.SAVE_KEY]=["gahui","bau"]
		app.hunt_stage=Catalog.route_id(number)
		app.show_screen("hunt")
		await process_frame
		var story=app.hunt
		story.set_process(false)
		var expected: Array=Catalog.encounter(number).get("opening_party",Catalog.encounter(number).party)
		var visible: Array=[]
		for slot in story.prep_ally_indices: visible.append(story.FORMATION_HERO_IDS[slot])
		check(not story._free_formation() and visible==expected,"first story opening preserved 1-%d"%number)
		check(story.chapter_story_encounter.get("story_join",[])==Catalog.encounter(number).get("story_join",[]),"story join unchanged 1-%d"%number)
		if number in [3,4]:
			story.advance_arrival(story.arrival_duration)
			story.settle_age=.3
			story.start_combat()
			for frame in 400:
				story._process(1./60.)
				if is_instance_valid(story.chapter_story_battle): break
			var joined=story.chapter_story_battle
			for frame in 850:
				joined.tick(1./60.,false,1./60.)
				if joined.story_entry_active(): break
			check(joined.story_entry_active(),"first story arrival appears 1-%d"%number)
			if joined.story_entry_active():
				joined.dismiss_story_entry()
				for frame in 60 * 45: # Include the 1-4 slow charge, prompts and all three casts.
					joined.tick(1./60.,false,1./60.)
					if joined.story_demo_active() and joined.story_demo.waiting_for_input(): joined.story_demo.confirm_target(joined.story_demo.target)
					if not joined.story_controls_locked(): break
				check(not joined.story_controls_locked() and joined.units[number-2].hp>0,"first story join resumes user control 1-%d"%number)
	check(not app.model.state.get(Catalog.RECRUITS_KEY,[]).has("gahui") and not app.model.state.get(Catalog.RECRUITS_KEY,[]).has("bau"),"review recruits never enter saved recruitment")
	print("FORMATION RESULT ",checks," checks ",failures," failures")
	app.queue_free()
	await process_frame
	quit(int(failures>0))
