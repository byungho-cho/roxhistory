extends SceneTree
var failures := 0
var checks := 0
var app
func _initialize(): call_deferred("run")
func check(ok: bool,label: String):
	checks += 1
	failures += int(not ok)
	print("D0090 ","PASS " if ok else "FAIL ",label)
func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("D0090-QA"): quit(90); return
	app = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.application_active = true
	app.screen = "play"
	app.model.start_new({},true)
	app.start_motion_lab()
	await process_frame
	var state: Dictionary = app.model.state.duplicate(true)
	for hero in ["hangyeol","uram","saebom","gahui","bau"]:
		if "--bau-only" in OS.get_cmdline_user_args() and hero != "bau": continue
		app.select_motion_lab(hero)
		await process_frame
		var lab = app.parry_lab
		check(lab != null,"load "+hero)
		check(lab.view._roster.get_child_count() == 5,"five portraits "+hero)
		check(lab.view._return.get_node("Caption").text == "패링 테스트","parry entry "+hero)
		for key in ([] if "--captures-only" in OS.get_cmdline_user_args() else lab.view._actions.keys()):
			lab.view._select_motion(key)
			for i in ceili(float(lab.view._durations[key])/.2)+2: lab._process(.2)
			check(lab.view._buttons[key].get_node("Caption").get_theme_color("font_color")==Color.BLACK,"motion "+hero+" "+key)
		lab.view._select_motion("Bau_Idle" if hero=="bau" else "idle")
		lab._process(.1)
		check(lab.stage.opponent.preview.position.is_equal_approx(Vector2(522,292)),"common deer foot "+hero)
		check(lab.stage.opponent.preview.scale.is_equal_approx(Vector2.ONE*.82588),"common deer scale "+hero)
		var labels: Array = lab.view._actions.values()
		check(labels.has("일반 피격") and labels.has("큰 피격") and not labels.has("발도"),"authentic common clips without standalone draw "+hero)
		if DisplayServer.get_name() != "headless":
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("E:/RoxHistory/Renders/D0090/"+hero+"-comparison.png")
	check(app.model.state == state,"lab does not change save")
	print("D0090 checks ",checks," failures ",failures)
	quit(1 if failures else 0)
