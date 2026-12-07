extends SceneTree
## Interrupted casts must rewind state without replacing the expensive fixture.
var app
var failures := 0
var checks := 0
func _initialize(): call_deferred("run")
func check(ok: bool, label: String):
	checks += 1
	if not ok: failures += 1; push_error("PERSIST FAIL "+label)
func advance(lab, seconds: float):
	for frame in ceili(seconds/.02): lab._process(.02)
func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("D0090-QA"): quit(90); return
	app=load("res://scenes/game.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.application_active=true
	app.screen="play"
	app.model.start_new({},true)
	var saved=app.model.state.duplicate(true)
	app.start_motion_lab()
	await process_frame
	for hero in ["hangyeol","uram","saebom"]:
		app.select_motion_lab(hero)
		await process_frame
		var lab=app.parry_lab
		lab.set_process(false)
		var fixture=lab.battle
		var actors=fixture.units.map(func(unit): return unit.actor.preview.get_instance_id())
		var viewports=fixture.find_children("*","SubViewport",true,false).map(func(node): return node.get_instance_id())
		var sound=lab.sound
		var base_nodes=fixture.find_children("*","Node",true,false).size()
		var max_us:=0
		for cycle in 3:
			for key in ["skill","chain","death","attack","down","ready","walk","hit","heavy","idle"]:
				var before:=Time.get_ticks_usec()
				lab.view._select_motion(key)
				max_us=maxi(max_us,Time.get_ticks_usec()-before)
				advance(lab,.42 if cycle==0 else 1.6 if cycle==1 else 3.4)
				# Interrupt the cast, including lazy Han VFX and Uram taunt/guard.
				lab.view._select_motion("idle")
				check(lab.fixture_builds==1 and lab.battle==fixture,hero+" fixture identity "+key)
				check(lab.sound==sound,hero+" audio identity "+key)
				check(fixture.units.map(func(unit): return unit.actor.preview.get_instance_id())==actors,hero+" model identities "+key)
				check(fixture.find_children("*","SubViewport",true,false).map(func(node): return node.get_instance_id())==viewports,hero+" viewport identities "+key)
				check(fixture.units[3].hp==10000 and fixture.units[lab.slot].hp==fixture.units[lab.slot].max_hp,hero+" health rewind "+key)
				check(fixture.hits.is_empty() and fixture.missiles.is_empty() and fixture.authored_events.is_empty(),hero+" pending contacts cleared "+key)
				check(fixture.campaign_cast_dim()==0.0,hero+" dim cleared "+key)
				check(float(fixture.units[3].get("uram_taunted_until",0.0))<=fixture.elapsed,hero+" taunt cleared "+key)
				check(float(fixture.units[lab.slot].rally)<=fixture.elapsed,hero+" buff cleared "+key)
				advance(lab,2.0)
				check(fixture.units[3].hp==10000 and fixture.hits.is_empty(),hero+" no delayed damage "+key)
				check(fixture.find_children("*","Node",true,false).size()==base_nodes,hero+" no retained cast nodes "+key)
				await process_frame
		print("PERSIST ",hero," builds=",lab.fixture_builds," max_handler_ms=",max_us/1000.0," nodes=",base_nodes)
	check(app.model.state==saved,"save unchanged")
	app.exit_parry_lab()
	await process_frame
	await process_frame
	check(app.find_children("*","SubViewport",true,false).is_empty(),"viewports released on exit")
	print("PERSIST checks ",checks," failures ",failures)
	quit(1 if failures else 0)
