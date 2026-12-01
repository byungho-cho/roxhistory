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
	if not OS.get_cmdline_user_args().has("--test-ui") or not OS.get_user_data_dir().replace("\\","/").to_lower().contains("/legacy-lab-cleanup-qa/"):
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
	if not await wait_for(func():return is_instance_valid(app.parry_lab) and app.parry_lab.name=="GahuiMotionPreview" and app.parry_lab.gahui!=null and app.parry_lab.arena.visible):
		quit(92)
		return
	var gahui:Control=app.parry_lab
	var idler:Button=gahui.find_child("MotionSelect_gahui",true,false)
	var bau_tab:Button=gahui.find_child("MotionSelect_bau",true,false)
	var tabs:=gahui.find_children("MotionSelect_*","Button",true,false)
	expect(tabs.size()==2 and idler.disabled and not bau_tab.disabled,"Only Gahui and Bau tabs")
	expect(gahui.gahui.rig_ready and gahui.drill_buttons.size()==9,"Existing Gahui rig and eight actions plus full sequence")
	expect(not gahui.has_method("_select_subject") and not gahui.has_method("_duel_shot_arrived"),"No legacy prey selector or playable Gahui 1:1")
	expect(await click(gahui.drill_buttons[5]),"Existing Gahui 3SP button receives pointer click")
	expect(gahui.selected_index==5,"3SP changes Gahui preview selection")
	expect(await click(bau_tab),"Switch to Bau by pointer")
	if not await wait_for(func():return is_instance_valid(app.parry_lab) and app.parry_lab.name=="BauMotionPreview"):
		quit(93)
		return
	var bau:Control=app.parry_lab
	expect(bau.video.is_playing() and bau.video.stream.resource_path.ends_with("bau-levelup-idle.ogv"),"Bau uses real existing idle clip")
	expect(await click(bau.find_child("BauAction",true,false)),"Bau action receives pointer click")
	expect(bau.video.stream.resource_path.ends_with("bau-action.ogv"),"Existing Bau action clip bound")
	expect(await click(bau.find_child("MotionSelect_gahui",true,false)),"Switch back to Gahui by pointer")
	if not await wait_for(func():return is_instance_valid(app.parry_lab) and app.parry_lab.name=="GahuiMotionPreview" and app.parry_lab.arena.visible):
		quit(94)
		return
	var cancel:=InputEventAction.new()
	cancel.action="ui_cancel"
	cancel.pressed=true
	root.push_input(cancel,true)
	await process_frame
	expect(app.parry_lab==null and not app.modal and app.stage.visible and app.stage.process_mode==stage_mode and app.world.process_mode==world_mode,"Back from Gahui restores village and world processing")
	expect(await click(entry),"Village flask still works after closing")
	if not await wait_for(func():return is_instance_valid(app.parry_lab) and app.parry_lab.arena.visible):
		quit(95)
		return
	expect(await click(app.parry_lab.find_child("MotionSelect_bau",true,false)),"Reopen Bau to verify close button")
	if not await wait_for(func():return is_instance_valid(app.parry_lab) and app.parry_lab.name=="BauMotionPreview"):
		quit(96)
		return
	expect(await click(app.parry_lab.find_child("MotionLabClose",true,false)),"Bau close receives pointer click")
	expect(app.parry_lab==null and not app.modal and app.stage.visible and app.world.process_mode==world_mode,"Close from Bau restores village and world processing")
	print("LAB_QA ",passed," passed / ",failures," failed")
	quit(0 if failures==0 else 1)
