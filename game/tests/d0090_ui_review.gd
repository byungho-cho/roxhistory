extends SceneTree
var app
var checks := 0
var failures := 0
func _initialize(): call_deferred("run")
func check(ok:bool,label:String):
	checks += 1
	failures += int(not ok)
	print("D0090_UI ","PASS " if ok else "FAIL ",label)
func used_rect(battle,button,art) -> Rect2:
	var box: Rect2 = battle._combat_art_bounds(art)
	return button.get_global_transform_with_canvas()*box
func capture(name: String):
	if DisplayServer.get_name()=="headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("E:/RoxHistory/Renders/D0090/"+name+".png")
func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("D0090-QA"): quit(90); return
	app = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.application_active = true
	app.model.start_new({},true)
	app.hunt_stage=0
	var battle = load("res://scripts/deer_hunt_screen.gd").new()
	battle.app=app
	app.stage.add_child(battle)
	battle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	battle.combat_layout=true
	battle.running=true
	battle.battle_toggles_unlocked=true
	battle.arrival_finished=true
	battle.transition_elapsed=-1
	battle.preparation.hide()
	battle._fit_hunt_chrome(Rect2(Vector2.ZERO,battle.size))
	battle._update_hunt_power_presentation(0)
	battle.set_process(false)
	var fit: float = battle.canvas.scale.x
	var expected := 24.0*fit
	var back := used_rect(battle,battle.exit_button,battle.combat_back_art)
	var settings := used_rect(battle,battle.battle_settings_button,battle.battle_settings_button.get_child(0))
	var lock := used_rect(battle,battle.power_lock_button,battle.power_lock_button.get_child(0))
	print("D0090_UI GEOMETRY size=",battle.size," inset=",expected," back=",back," settings=",settings," lock=",lock)
	check(absf(back.position.x-expected)<.1,"back visible left 48 design px")
	check(absf(settings.position.y-expected)<.1 and absf(battle.size.x-settings.end.x-expected)<.1,"settings upper right 48 design px")
	check(absf(battle.size.y-lock.end.y-expected)<.1 and absf(battle.size.x-lock.end.x-expected)<.1,"lock lower right 48 design px")
	battle.pause_battle()
	battle._update_hunt_power_presentation(0)
	check(battle.exit_popup != null and battle.power_lock_button.visible,"lock remains visible during pause")
	check(not battle.can_open_hunt_power_settings(),"pause blocks underlying lock input")
	var slider = battle.pause_end
	var fired := [0]
	slider.completed.connect(func(): fired[0]+=1)
	slider._press(-1,Vector2(10,10)); slider._release(-1,false)
	check(fired[0]==0,"exit tap does nothing")
	slider._press(-1,Vector2(10,10)); slider._drag(Vector2(100,10)); slider._release(-1,false)
	check(fired[0]==0 and slider.progress==0,"partial exit drag resets")
	slider._press(-1,Vector2(10,10)); slider._drag(Vector2(286,10)); slider._release(-1,true)
	check(fired[0]==0,"canceled full drag does nothing")
	await capture("battle-pause")
	slider._press(-1,Vector2(10,10)); slider._drag(Vector2(286,10)); slider._release(-1,false)
	check(fired[0]==1 and app.modal,"completed drag opens exit confirmation")
	app.close_modal()
	battle.request_exit()
	check(battle.exit_popup==null,"second back resumes")
	battle.queue_free()
	await process_frame
	app.screen="hunt_select"
	app.hunt_stage=2
	var select = load("res://scripts/hunt_stage_selection.gd").new()
	select.app=app
	select.skip_entrance=true
	app.stage.add_child(select)
	select.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	check(select.enemy_info != null,"stage enemy information")
	var texts := ""
	for label in select.enemy_info.find_children("*","Label",true,false): texts += label.text+"\n"
	check(not texts.contains("패링 가능"),"1-3 does not advertise unsupported parry")
	check(select.auto_hunt_button.get_node("FooterPlate").stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_CENTERED,"auto button original aspect preserved")
	await capture("stage-information")
	select.queue_free()
	await process_frame
	for won in [true,false]:
		var result = load("res://scripts/hunt_result.gd").new()
		result.app=app
		result.won=won
		result.stars=3 if won else 0
		result.size=battle.size if is_instance_valid(battle) else app.stage.size
		app.stage.add_child(result)
		result.elapsed=6
		result.update_reveal()
		check(is_equal_approx(result.header.position.x,24.0-result.plate.position.x/result.plate.scale.x),"result header inset "+str(won))
		check(is_equal_approx(result.result_actions.position.y, (result.size.y-result.plate.position.y)/result.plate.scale.y-69.0),"result footer inset "+str(won))
		await capture("result-win" if won else "result-loss")
		result.queue_free()
		await process_frame
	print("D0090_UI checks ",checks," failures ",failures)
	quit(1 if failures else 0)
