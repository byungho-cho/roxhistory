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
	if not await wait_for(func():return is_instance_valid(app.parry_lab) and app.parry_lab.name=="GahuiCombatRetouchLab"):
		quit(92)
		return
	var gahui:Control=app.parry_lab
	var roster := gahui.find_children("MotionLab_*","Button",true,false)
	expect(roster.size()==3 and not is_instance_valid(gahui.find_child("MotionLab_hangyeol",true,false)) and not is_instance_valid(gahui.find_child("MotionLab_saebom",true,false)),"Only Gahui, Uram and Bau in the roster")
	var slow_button := gahui.find_child("Speed0_5",true,false) as Button
	var replay_button := gahui.find_child("ReplayMotion",true,false) as Button
	expect(not slow_button.get_global_rect().intersects(replay_button.get_global_rect()),"The speed and restart controls do not overlap")
	expect(await click(gahui.find_child("Speed0_5",true,false),true) and gahui.view.speed==.5,"The right speed selector changes playback speed")
	expect(await click(gahui.find_child("Speed1_0",true,false)) and gahui.view.speed==1.0,"Normal speed is restored")
	expect(await click(gahui.find_child("Toggle_battlefield",true,false)) and not gahui.view.background.visible,"Battlefield can be hidden")
	expect(await click(gahui.find_child("Toggle_battlefield",true,false)) and gahui.view.background.visible,"Battlefield can be restored")
	expect(await click(gahui.find_child("Toggle_path",true,false)) and gahui.view.fixed_path,"The fixed path switch is interactive")
	expect(await click(gahui.find_child("walk",true,false)) and gahui.hero_foot.is_zero_approx(),"Fixed path plays walking in place")
	expect(await click(gahui.find_child("Toggle_path",true,false)) and not gahui.view.fixed_path,"Walking travel can be restored")
	expect(await click(gahui.find_child("FocusWild",true,false)) and gahui.prey.visible and not gahui.rig.visible,"The opponent focus button isolates the existing boar")
	expect(await click(gahui.find_child("FocusAll",true,false)) and gahui.prey.visible and gahui.rig.visible,"ALL restores both actors")
	expect(await click(gahui.find_child("AllMotions",true,false)) and gahui.active=="idle","The all-motions button starts playback")
	expect(await wait_for(func():return gahui.active=="walk"),"All-motions playback advances automatically")
	expect(await click(gahui.find_child("run",true,false)) and gahui.active=="run","Selecting a motion interrupts the sequence")
	expect(await wait_for(func():return gahui.age>.2,40),"The selected motion has advanced")
	expect(await click(gahui.find_child("ReplayMotion",true,false)) and gahui.active=="run" and gahui.age<.15,"The right restart button replays the selected motion")
	var clips := {
		"idle": "01_Idle", "walk": "06_Walk", "run": "07_Run", "stop": "08_Stop",
		"draw": "09a_Draw", "ready": "09_CombatReady", "basic": "10_WaterBasic",
		"barrage": "11_WaterBarrage2SP", "heal": "12_AreaHeal3SP", "hit": "13_Hit",
		"charge": "20_SkillHeavyStagger", "parry": "19_ParryBrace",
		"fall": "15_Knockdown", "stand": "16_Stand", "death": "17_Death",
	}
	for action: String in clips:
		var pressed := await click(gahui.find_child(action,true,false))
		var played := await wait_for(func():return gahui.rig.clip==clips[action],240)
		expect(pressed and gahui.active==action and played,"Gahui motion button plays " + action)
		match action:
			"basic", "barrage":
				expect(await wait_for(func():return gahui.hp[1]<100,240),"Gahui projectile reduces enemy HP: " + action)
			"heal":
				expect(await wait_for(func():return gahui.ally_hp==[84,90,96],240),"Gahui 3SP heals the three allies")
			"charge":
				expect(gahui.hp[0]<100,"Unblocked charge causes damage")
			"parry":
				expect(await wait_for(func():return gahui.age>=gahui.CHARGE_IMPACT,240) and gahui.hp[0]==100,"Parry blocks the incoming charge")
	expect(await click(gahui.find_child("MotionLab_uram",true,false),true),"Uram portrait receives a touch")
	var uram:Control=app.parry_lab
	expect(uram.name=="UramSquadParryLab" and uram.find_children("MotionLab_*","Button",true,false).size()==3,"Uram portrait opens the existing 3v3 parry lab")
	expect(await click(uram.find_child("ChargeUram",true,false)) and uram.preset==0 and uram.active,"Uram charge scenario starts")
	expect(await wait_for(func():return uram.battle.drill_focus_attacker==4),"Uram and the charging enemy receive focus")
	expect(await wait_for(func():return uram.battle._squad_guard_candidate()==4),"Uram reaches the manual guard window")
	expect(await click(uram.battle.huds[1].chain_button,true),"Uram manual 3SP receives touch")
	expect(await wait_for(func():return uram.view.detail.text.begins_with("패링 성공")),"Uram manual parry succeeds")
	expect(await click(uram.find_child("ChargeAlly",true,false)) and uram.preset==1,"Ally charge scenario starts")
	var focused_on_ally := await wait_for(func():return uram.battle.drill_focus_attacker>=0 or uram.battle.hits.size()>0)
	expect(focused_on_ally and uram.battle.drill_focus_attacker==-1,"Charge targeting an ally does not trigger focus")
	expect(await click(uram.find_child("ChargeBoth",true,false)) and uram.preset==2,"Simultaneous charge scenario starts")
	var first_attacker: int = 4 if float(uram.battle.units[4].contact)<=float(uram.battle.units[5].contact) else 5
	expect(await wait_for(func():return uram.battle.drill_focus_attacker>=0) and uram.battle.drill_focus_attacker==first_attacker,"Simultaneous charge focuses the first contact")
	expect(await click(uram.find_child("MotionLab_bau",true,false)),"Bau portrait receives the pointer click")
	var bau:Control=app.parry_lab
	expect(bau.name=="BauMotionLab" and bau.motion=="Bau_Idle","Bau opens with the GLB idle animation")
	expect(bau.find_children("Bau_*","Button",true,false).size()==3,"Bau has exactly three playable motion buttons")
	for clip in ["Bau_Idle", "Bau_Walk", "Bau_Run"]:
		expect(await click(bau.find_child(clip,true,false),true) and bau.animator.assigned_animation==clip and bau.animator.current_animation_position>0.0,"Bau motion button plays " + clip)
		if clip != "Bau_Idle":
			expect(await wait_for(func():return bau.motion=="Bau_Idle",120) and bau.actor.position.length()>.5,"Bau moves and returns to idle: " + clip)
	expect(await click(bau.find_child("MotionLab_gahui",true,false)) and app.parry_lab.name=="GahuiCombatRetouchLab","Bau switches back to Gahui retouch")
	expect(await click(app.parry_lab.find_child("MotionLabBack",true,false)),"Close receives pointer click")
	expect(app.parry_lab==null and not app.modal and app.stage.visible and app.stage.process_mode==stage_mode and app.world.process_mode==world_mode,"Close restores village and world processing")
	expect(await click(entry),"Village flask works again")
	if not await wait_for(func():return is_instance_valid(app.parry_lab) and app.parry_lab.name=="GahuiCombatRetouchLab"):
		quit(95)
		return
	var cancel:=InputEventAction.new()
	cancel.action="ui_cancel"
	cancel.pressed=true
	root.push_input(cancel,true)
	await process_frame
	expect(app.parry_lab==null and not app.modal,"Back action closes the motion lab")
	print("LAB_QA ",passed," passed / ",failures," failed")
	quit(0 if failures==0 else 1)
