extends SceneTree

var app
var passed:=0
var failures:=0

func _initialize() -> void:
	call_deferred("run")

func expect(condition:bool, message:String) -> void:
	print("LAB_QA ", "PASS " if condition else "FAIL ", message)
	if condition: passed += 1
	else: failures += 1

func wait_for(condition:Callable, max_frames:=240) -> bool:
	for _i in max_frames:
		if condition.call(): return true
		await process_frame
	return condition.call()

func click(which:Button) -> bool:
	if not is_instance_valid(which) or not which.is_visible_in_tree() or which.disabled:
		return false
	var at:=which.get_global_rect().get_center()
	var observed:Array[int]=[0]
	which.pressed.connect(func():observed[0]+=1,CONNECT_ONE_SHOT)
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		e.position=at
		e.global_position=at
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(e,true)
		await process_frame
	return observed[0]==1

func run() -> void:
	if not OS.get_cmdline_user_args().has("--test-ui") or not OS.get_user_data_dir().replace("\\","/").to_lower().contains("/duel-roster-qa/"):
		printerr("Refusing to access normal app save: ",OS.get_user_data_dir())
		quit(90)
		return
	app=load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.application_active=true
	if not app.model.start_new({},true):
		quit(91)
		return
	await app.enter_game()
	await process_frame
	if app.modal: app.close_modal()
	if not is_instance_valid(app.world):
		quit(98)
		return
	var world_mode:Node.ProcessMode=app.world.process_mode
	var stage_mode:Node.ProcessMode=app.stage.process_mode
	var entry:=app.find_child("MotionLabEntry",true,false) as Button
	expect(not is_instance_valid(app.find_child("DuelTestEntry",true,false)), "No village 1:1 entry")
	expect(await click(entry),"Village flask: actual pointer click")
	if not await wait_for(func():return is_instance_valid(app.parry_lab) and app.parry_lab.name=="GahuiDuelLab" and app.parry_lab.gahui!=null and app.parry_lab.arena.visible):
		quit(92)
		return
	var gahui:Control=app.parry_lab
	var roster:=gahui.find_children("DuelSelect_*","Button",true,false)
	var gahui_tab:=gahui.find_child("DuelSelect_gahui",true,false) as Button
	var bau_tab:=gahui.find_child("DuelSelect_bau",true,false) as Button
	expect(roster.size()==2 and is_instance_valid(gahui_tab) and gahui_tab.is_visible_in_tree() and not gahui_tab.disabled and is_instance_valid(bau_tab) and bau_tab.is_visible_in_tree() and bau_tab.disabled,"Original roster: Gahui active, Bau locked")
	expect(gahui.test_ally=="gahui" and gahui.rules.enemy_id=="forest","Existing Gahui-vs-deer match")
	expect(not is_instance_valid(gahui.find_child("MotionSelect_bau",true,false)) and not is_instance_valid(gahui.find_child("BauAction",true,false)),"No replacement motion-video screen")
	expect(gahui.gahui.rig_ready and gahui.has_method("_duel_shot_arrived"),"Existing Gahui combat rig and damage path")
	expect(await wait_for(func():return gahui.rules.hp[1]<100,600),"Gahui projectile deals actual enemy HP damage")
	expect(await wait_for(func():return gahui.rules.hp[0]<100,600),"Enemy deals actual Gahui HP damage")
	expect(await click(gahui.find_child("DuelPause",true,false)) and gahui.paused,"Original pause button")
	expect(await click(gahui.find_child("DuelPause",true,false)) and not gahui.paused,"Original resume button")
	expect(await click(gahui.find_child("DuelReset",true,false)) and gahui.rules.hp==[100,100],"Original reset restores both combatants")
	expect(await click(gahui.find_child("DuelClose",true,false)),"Original duel close receives pointer click")
	expect(app.parry_lab==null and not app.modal and app.stage.visible and app.stage.process_mode==stage_mode and app.world.process_mode==world_mode,"Close restores village and world processing")
	expect(await click(entry),"Village flask works again")
	if not await wait_for(func():return is_instance_valid(app.parry_lab) and app.parry_lab.name=="GahuiDuelLab" and app.parry_lab.arena.visible):
		quit(95)
		return
	var cancel:=InputEventAction.new()
	cancel.action="ui_cancel"
	cancel.pressed=true
	root.push_input(cancel,true)
	await process_frame
	expect(app.parry_lab==null and not app.modal,"Back action closes the duel")
	print("LAB_QA ",passed," passed / ",failures," failed")
	quit(0 if failures==0 else 1)
