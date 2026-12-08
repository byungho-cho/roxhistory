extends SceneTree
## A recording fixture only. Never loaded by game scenes or release exports.
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
const Picker=preload("res://scripts/hunt_party_picker.gd")
const Models=preload("res://scripts/hunt_model_selection.gd")
var app
func _initialize():run.call_deferred()
func run():
	if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
	app=load("res://scenes/game.tscn").instantiate();root.add_child(app)
	await process_frame
	app.application_active=true;app.model.start_new({},true)
	app.model.state[Catalog.INTRO_SEEN_KEY]=true
	await app.enter_game()
	app.model.state[Catalog.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true}
	app.model.state[Picker.SAVE_KEY]=["han"]
	Models.set_legacy(app,false)
	app.hunt_stage=Catalog.route_id(1);app.show_screen("hunt")
	await process_frame;await RenderingServer.frame_post_draw
	var h=app.hunt
	h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3
	h.set_prep_center_orbit(35.,25.);h.update_actors(0.)
	print("HANV3_MOVIE_START_FRAME ",Engine.get_process_frames())
	for frame in 60:await process_frame
	h.start_combat()
	var b=h.chapter_story_battle
	b.set_process(false)
	# Recording-only endurance, so one deer can survive the full move set.
	# Damage, SP, timers and production contact resolvers remain real.
	var enemy:int=b.ally_slots
	b.units[enemy].hp=1000;b.units[enemy].max_hp=1000
	b.units[0].hp=1000;b.units[0].max_hp=1000
	var phase:=0
	var first_cast_at:=0.0
	var after_skill_basics:=0
	var chain_at:=0.0
	for frame in 1200:
		h._process(1./30.)
		var basics:=0
		for hit in b.hits:
			if int(hit.get("from",-1))==0 and hit.get("type","")=="attack" and hit.get("result","")=="hit":basics+=1
		if phase==0 and basics>=3 and b._free_to_cast(0) and b.units[0].sp>=2.:
			b._request("skill",0)
			if b.units[0].move=="skill":phase=1;first_cast_at=b.elapsed;after_skill_basics=basics;print("HANV3_MOVIE_SKILL ",b.elapsed)
		elif phase==1 and basics>after_skill_basics and b.elapsed>first_cast_at+3. and b._free_to_cast(0) and b.units[0].sp>=3.:
			b._request("chain",0)
			if b.units[0].move=="chain":phase=2;chain_at=b.elapsed;print("HANV3_MOVIE_CHAIN ",b.elapsed)
		elif phase==2 and b.elapsed>chain_at+8.:
			break
		await process_frame
	print("HANV3_MOVIE_FINISH phase=",phase," hits=",b.hits," grip=",b.story_han_view.v3_adapter.polish_metrics)
	quit(0 if phase==2 else 1)
