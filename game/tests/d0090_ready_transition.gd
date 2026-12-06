extends SceneTree
var app
func _initialize(): call_deferred("run")
func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("D0090-QA"): quit(90); return
	app = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.application_active=true
	app.screen="play"
	app.model.start_new({},true)
	app.start_motion_lab()
	await process_frame
	for hero in ["hangyeol","uram","saebom","gahui","bau"]:
		if "--bau-only" in OS.get_cmdline_user_args() and hero!="bau": continue
		app.select_motion_lab(hero)
		await process_frame
		var lab=app.parry_lab
		lab.set_process(false)
		lab.view._select_motion("Bau_Walk" if hero=="bau" else "walk")
		lab._process(.8)
		var before: Vector2=lab.view._scene_at
		lab.view._select_motion("Bau_09_Ready" if hero=="bau" else "ready")
		lab._process(.001)
		var after: Vector2=lab.view._scene_at
		if before.distance_to(after)>2.0:
			push_error("Ready resets moving position "+hero+str(before)+str(after)); quit(1); return
		for i in 50: lab._process(.2)
		print("D0090_READY PASS ",hero," before=",before," after=",after," end=",lab.view._scene_at)
	quit(0)
