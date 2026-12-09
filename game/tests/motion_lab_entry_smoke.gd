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

func click(which:Button, touch := false) -> bool:
	if not is_instance_valid(which) or not which.is_visible_in_tree() or which.disabled:
		return false
	var at:=which.get_global_rect().get_center()
	var observed:Array[int]=[0]
	which.pressed.connect(func():observed[0]+=1,CONNECT_ONE_SHOT)
	for down in [true,false]:
		if touch:
			var e := InputEventScreenTouch.new()
			e.pressed = down
			e.position = at
			root.push_input(e, true)
		else:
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
	app=load("res://scenes/game.tscn").instantiate()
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
	var entry:=app.find_child("ParryLabEntry",true,false) as Button
	expect(not is_instance_valid(app.find_child("DuelTestEntry",true,false)), "No village 1:1 entry")
	expect(await click(entry),"Village flask: actual pointer click")
	if not await wait_for(func():return is_instance_valid(app.parry_lab) and app.parry_lab.name=="D0090ParryLab"):
		quit(92)
		return
	var lab=app.parry_lab
	expect(lab.battle.units.size()==4 and lab.battle.units[3].id=="juvenile","Only the approved 1-5 parry fixture opens")
	expect(lab.find_children("MotionLab_*","Button",true,false).is_empty(),"Retired character roster and motion controls are absent")
	expect(await click(lab.speed_button) and lab.battle_speed==2.,"Pointer changes the actual parry fixture to 2X")
	expect(await click(lab.find_child("RestartParryLab",true,false)),"Parry restart receives pointer input")
	expect(lab.battle_speed==2. and lab.battle.input_records.is_empty(),"Restart preserves speed and resets only the fixture")
	expect(await click(lab.find_child("ParryLabClose",true,false)),"Parry close receives pointer input")
	expect(app.parry_lab==null and not app.modal and app.stage.visible and app.stage.process_mode==stage_mode and app.world.process_mode==world_mode,"Close restores village and world processing")
	expect(await click(entry),"Village parry entry works again")
	if not await wait_for(func():return is_instance_valid(app.parry_lab)):
		quit(95)
		return
	var cancel:=InputEventAction.new();cancel.action="ui_cancel";cancel.pressed=true;root.push_input(cancel,true)
	await process_frame
	expect(app.parry_lab==null and not app.modal,"Back closes parry laboratory")
	app.queue_free();await process_frame
	print("PARRY_ENTRY RESULT ",passed," passed / ",failures," failed")
	quit(0 if failures==0 else 1)
