extends SceneTree
const Policy = preload("res://scripts/hunt_formation_policy.gd")
const Catalog = preload("res://scripts/hunt_chapter_one_catalog.gd")
const Picker = preload("res://scripts/hunt_party_picker.gd")
var app
var checks := 0
var failures := 0

func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("RELEASE450 ","PASS " if ok else "FAIL ",label)

func run() -> void:
	if "--test-ui" not in OS.get_cmdline_user_args(): quit(90); return
	check(not Policy.review_enabled(),"production excludes temporary recruitment")
	app=load("res://scenes/game.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.application_active=true
	app.model.start_new({},true)
	app.model.state[Catalog.INTRO_SEEN_KEY]=true
	await app.enter_game()
	await physics_frame
	await physics_frame
	check(app.model.store.directory=="user://tests/session","production test does not use review saves")
	app.model.state[Catalog.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true}
	check(not HeroGrowth.owns(app.model.state,"gahui") and not HeroGrowth.owns(app.model.state,"bau"),"stage four clear never recruits Gahui/Bau in production")
	for party: Array in [["uram"],["saebom"],["uram","saebom"]]:
		app.model.state[Picker.SAVE_KEY]=party.duplicate()
		app.hunt_stage=Catalog.route_id(1)
		app.show_screen("hunt")
		await process_frame
		var h=app.hunt
		h.set_process(false)
		h.advance_arrival(h.arrival_duration)
		h.settle_age=.3
		check(h._eligible_hunt_party()==["han","uram","saebom"],"only actual recruits eligible "+str(party))
		var selected: Array=[]
		for i in h.prep_ally_indices: selected.append(h.FORMATION_HERO_IDS[i])
		check(selected==party,"Han-less production preparation "+str(party))
		h.start_combat()
		for frame in 600:
			h._process(1./60.)
			if h.running: break
		var b=h.chapter_story_battle
		check(is_instance_valid(b) and h.running,"actual production battle starts "+str(party))
		selected.clear()
		for slot in b.ally_slots:
			if not b.units[slot].story_dormant: selected.append(h.FORMATION_HERO_IDS[slot])
		check(selected==party and b.units[0].hp==0,"production battle never reinserts Han "+str(party))
		for frame in 120:
			h._process(1./60.)
			if frame%60==0: await process_frame
		check(b._target(b.ally_slots) in h.prep_ally_indices,"actual enemy targets selected hero "+str(party))
	# A stale review selection must not unlock unowned heroes in a real profile.
	app.model.state[Picker.SAVE_KEY]=["gahui","bau"]
	app.hunt_stage=Catalog.route_id(5)
	app.show_screen("hunt")
	await process_frame
	var first=app.hunt
	first.set_process(false)
	check(not first._free_formation() and first.chapter_story_encounter.first_visit and first.prep_ally_indices==[0,1,2],"first 1-5 keeps all three story heroes")
	first.advance_arrival(first.arrival_duration)
	first.settle_age=.3
	first._open_party_picker()
	check(not is_instance_valid(first.party_picker),"story 1-5 blocks party picker")
	check(3 not in first.prep_ally_indices and 4 not in first.prep_ally_indices,"unowned stale review selection is rejected")
	check(not Policy.valid(["gahui"],first._eligible_hunt_party()),"unowned Gahui cannot be confirmed")
	app.model.state[Catalog.RECRUITS_KEY]=["gahui","bau"]
	check(HeroGrowth.owns(app.model.state,"gahui") and HeroGrowth.owns(app.model.state,"bau"),"real recruitment records remain supported")
	app.model.state[Picker.SAVE_KEY]=["han","saebom"]
	for n in [5,6,5]:
		app.hunt_stage=Catalog.route_id(n)
		app.show_screen("hunt")
		await process_frame
		var h=app.hunt
		h.set_process(false)
		var fixed:bool=not app.model.state[Catalog.CLEARS_KEY].has("ch1-05")
		check(h._free_formation()!=fixed and h.prep_ally_indices==([0,1,2] if fixed else [0,2]),"retry, 1-6 first and 1-5 replay use correct party "+str(n))
		check(app.model.state[Picker.SAVE_KEY]==["han","saebom"],"saved party kept")
		app.model.state[Catalog.CLEARS_KEY]["ch1-05"]=true
	print("RELEASE450 checks ",checks," failures ",failures)
	app.queue_free()
	await process_frame
	quit(int(failures>0))
