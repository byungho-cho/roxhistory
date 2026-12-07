extends SceneTree

class RestartApp extends "res://scripts/main.gd":
	var restart_calls := 0
	var restart_succeeds := true
	func _restart_application_for_update() -> bool:
		restart_calls += 1
		return restart_succeeds

var checks := 0
var failures := 0
func _initialize(): run.call_deferred()
func check(ok: bool, label: String):
	checks += 1
	if not ok: failures += 1; push_error(label)
	print("RESTART444 ","PASS " if ok else "FAIL ",label)
func run():
	if "--test-ui" not in OS.get_cmdline_user_args(): quit(90); return
	var app := RestartApp.new()
	root.add_child(app)
	await process_frame
	app.set_process(false)
	app.application_active = true
	app.model.start_new({},true)
	await app.enter_game(false)
	app.finish_village_entry()
	app.world.player.position = Vector2(812,704)
	app.show_game_settings()
	app.return_to_start_settings()
	check(app.restart_calls == 1 and app.title_restart_requested,"settings start requests a fresh app launch")
	check(not app.modal and app.screen == "play","request closes settings without old in-process title route")
	check(app.model.state.position == [812.0,704.0],"player position saved before restart")
	app._go_to_title_from_village()
	check(app.restart_calls == 1,"repeated tap cannot launch a second restart")
	app.title_restart_requested = false
	app.restart_succeeds = false
	app.go_back()
	check(app.modal,"back from village opens exit confirmation")
	var start_button
	for node in app.overlay.find_children("*","Button",true,false):
		if node.text == "시작 화면": start_button = node
	check(start_button != null,"exit confirmation retains start-screen action")
	if start_button != null: start_button.pressed.emit()
	check(app.restart_calls == 2 and not app.title_restart_requested,"failed restart releases guard and remains retryable")
	check(app.modal and app.screen == "play","failed restart keeps village and shows retry notice")
	app.restart_succeeds = true
	app._go_to_title_from_village()
	check(app.restart_calls == 3 and app.title_restart_requested,"retry requests a new launch successfully")
	print("RESTART444 checks ",checks," failures ",failures)
	quit(int(failures > 0))
