extends SceneTree
const C=preload("res://scripts/hunt_chapter_one_catalog.gd")
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
func run():
	if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
	create_timer(85.).timeout.connect(func():quit(99))
	root.size=Vector2i(1280,720)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var app=load("res://scenes/game.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.application_active=true
	app.hunt_background_suppressed=true
	app.model=GameState.new(SaveStore.new("user://regression_uram"))
	app.model.start_new({},true)
	app.model.state[C.INTRO_SEEN_KEY]=true
	var flags={}
	for j in range(1,11):flags["ch1-%02d"%j]=true
	app.model.state[C.CLEARS_KEY]=flags
	app.model.state["hunt_party_selection"]=["han","uram","saebom"]
	app.model.state["first_combat_controls_learned"]=true
	await app.enter_game()
	if app.modal:app.close_modal()
	var button=app.stage.find_child("LabEntry",true,false)
	ck(is_instance_valid(button),"village flask missing")
	if is_instance_valid(button):
		for i in 2:
			button.pressed.emit()
			await process_frame
			ck(app.screen=="play" and not app.modal and app.toast_label.text=="실험실은 준비 중입니다.","notice only")
	app.hunt_stage=C.route_id(5)
	app.show_screen("hunt_select")
	await process_frame
	var selection=app.stage.get_node("HuntStageSelection")
	selection.finish_entry(true)
	selection._process(.8)
	await create_timer(.3).timeout
	app.prepare_selected_hunt()
	var until=Time.get_ticks_msec()+20000
	while app.hunt_preparing and Time.get_ticks_msec()<until:
		app.application_active=true
		await process_frame
	if not is_instance_valid(app.hunt):quit(91);return
	var h=app.hunt
	h.set_process(false)
	h.advance_arrival(h.arrival_duration)
	h.settle_age=.3
	h.update_actors(0.)
	await process_frame
	h.start_combat()
	for frame in 600:
		h._process(1./30.)
		await process_frame
		if is_instance_valid(h.chapter_story_battle) and h.chapter_story_battle.elapsed>0.:break
	var b=h.chapter_story_battle
	if not is_instance_valid(b):quit(92);return
	b.auto_skills=false
	ck(b.story_encounter.number==5 and b.units[b.ally_slots].id=="juvenile","1-5 juvenile")
	ck(b.units.filter(func(u):return u.hp>0).map(func(u):return u.id)==["hangyeol","uram","saebom","juvenile"],"actual party")
	for speed in [1.,2.]:
		h.battle_speed=speed
		var start=b.elapsed
		for i in 12:h._process(1./60.)
		ck(absf(b.elapsed-start-.2*speed)<.02,"battle clock "+str(speed))
	var tank=b.units[1]
	b._play(tank,"idle")
	tank.sp=2.5
	b.huds[1].requested.emit("chain")
	ck(tank.sp==2.5,"insufficient SP blocks ultimate")
	b.huds[1].requested.emit("skill")
	ck(tank.sp==.5 and tank.move=="skill","normal skill keeps fractional SP")
	for mode in ["ordinary","other","early","late","miss","guard"]:
		exercise(b,mode)
	var han=b.story_han_view.v3_adapter
	ck(b.story_han_view.hunt137 and is_instance_valid(han.blade),"live campaign blade")
	for pattern in [0,1]:
		han.pose("attack",.016,0.,pattern)
		var initial=han.blade_transform()
		han.pose("attack",.016,.35,pattern)
		var strike=han.blade_transform()
		ck(initial.is_finite() and strike.is_finite() and not initial.is_equal_approx(strike),"blade follows attack "+str(pattern))
	print("PRODUCTION checks ",checks," failures ",failures)
	app.queue_free()
	for i in 4:await process_frame
	quit(int(failures>0))

func exercise(b,mode:String):
	var j=b.ally_slots
	var tank=b.units[1]
	var enemy=b.units[j]
	b.uram_res072.parry.clear()
	b.uram_res072.slam.clear()
	for u in b.units:
		if u.hp<=0:continue
		u.hp=u.max_hp
		u.sp=3.
		u.age=0.
		u.guarded=false
		u.uram_ultimate_active=false
		u.erase("uram_splash_stun_until")
		u.erase("uram_taunt_guard_until")
		b._play(u,"idle")
	var victim=0 if mode=="other" else 1
	var delay=.04 if mode=="late" else .85 if mode=="early" else .3
	if mode!="ordinary":
		b._begin(j,"skill",victim)
		enemy.contact=delay
	var hp=b.units[victim].hp
	# Ordinary Uram mitigation leaves 70% of the hit. This fixture has no active taunt.
	if mode!="miss":
		b.huds[1].requested.emit("chain")
		ck(tank.sp==0. and tank.move=="chain",mode+" pay 3SP")
		ck(not b.has_node("SquadTransientCastNotices") and is_instance_valid(b.protection_layer),mode+" status only, no cast layer")
	if mode in ["ordinary","other"]:
		ck(not b.uram_res072.slam.is_empty(),mode+" standalone slam")
	if mode!="ordinary":
		b.elapsed+=delay
		tank.age=delay
		b._damage(j,victim,20,"skill")
		ck(bool(tank.guarded)==(mode=="guard"),mode+" guard")
		ck((hp==b.units[victim].hp) if mode=="guard" else hp-b.units[victim].hp==(14 if victim==1 else 20),mode+" incoming damage")
	if mode in ["ordinary","guard"]:
		var before=enemy.hp
		b.elapsed+=2.
		var advance=b._advance_uram_slam if mode=="ordinary" else b._advance_uram_spirit_parry
		advance.call()
		var after=enemy.hp
		advance.call()
		ck(before-after==int(b._campaign_ally_stats(1).skill) and enemy.hp==after and enemy.get("uram_splash_stun_until",0.)>b.elapsed,mode+" one impact plus stun")
	if mode=="guard":
		ck(is_finite(b.followup.last_parry),"contact opens followup")
		for i in [2,0]:
			b.huds[i].requested.emit("chain")
			ck(b.units[i].sp==0. and b.units[i].move=="chain","followup "+str(i))
