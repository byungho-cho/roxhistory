extends SceneTree

var app
var checks:=0
var failures:=0

func _initialize():run.call_deferred()
func check(ok:bool,message:String):
	checks+=1
	if not ok:failures+=1;push_error(message)
	print("SETTINGS_TITLE ","PASS " if ok else "FAIL ",message)
func frames(count:int):
	for frame in count:
		if is_instance_valid(app) and app.screen=="title":app.advance_opening(1./60.)
		await process_frame
func home_button():
	var buttons=app.overlay.find_children("*","Button",true,false).filter(func(button):return button.text=="시작 화면")
	return buttons[0] if buttons.size()==1 else null
func run():
	if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
	app=load("res://scenes/game.tscn").instantiate();root.add_child(app);app.set_process(false)
	await process_frame
	app.application_active=true;app.finish_opening();app.title_initial_update_done=true;app.title_update_in_flight=false
	app.model.start_new({},true);await app.enter_game(false);app.finish_village_entry()
	await frames(4)
	for route in ["settings","exit","settings"]:
		app.model.save_position(app.world.player.position)
		var before=app.model.state.duplicate(true)
		if route=="settings":app.pause_game()
		else:app.go_back()
		await frames(3)
		var home=home_button()
		check(home!=null,"actual "+route+" popup has one Start-screen action")
		if home==null:quit(1);return
		check(home.tooltip_text.is_empty(),"no hover tooltip on "+route+" action")
		home.pressed.emit()
		await frames(240)
		check(app.screen=="title" and app.title_wait_for_start,route+" stays at title after four seconds")
		check(not app.modal and app.stage.has_node("StartGame"),route+" offers explicit Start without the settings popup")
		check(app.model.state==before,route+" retains saved village state")
		if route=="settings" and "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("E:/RoxHistory/Renders/Settings-Title-439/Settings-Return.png")
		if app.stage.has_node("StartGame"):app.stage.get_node("StartGame").pressed.emit()
		await frames(120)
		check(app.screen=="play",route+" resumes village only after pressing Start")
	app.queue_free();await process_frame
	app=load("res://scenes/game.tscn").instantiate();root.add_child(app);app.set_process(false)
	await process_frame
	app.application_active=true
	app.open_launch_settings();await frames(3)
	var home=home_button()
	check(home!=null,"initial-title settings expose the same action")
	if home!=null:home.pressed.emit()
	await frames(5)
	check(app.screen=="title" and not app.title_wait_for_start,"closing initial-title settings preserves automatic launch")
	check(not app.modal and not app.launch_settings_open and not app.opening.paused,"initial-title video resumes after settings close")
	print("SETTINGS_TITLE checks ",checks," failures ",failures)
	app.queue_free();await process_frame
	quit(0 if failures==0 else 1)
