extends SceneTree
var app
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func ck(ok:bool,text:String):
	checks+=1;print("FIELD513 ","PASS " if ok else "FAIL ",text)
	if not ok:failures+=1
func frames(n:int=3):
	for i in n:
		if is_instance_valid(app):app.application_active=true
		await process_frame;await physics_frame;await RenderingServer.frame_post_draw
func tap(at:Vector2):
	for down in [true,false]:
		var event:=InputEventScreenTouch.new();event.position=at;event.index=0;event.pressed=down;root.push_input(event,true)
		await process_frame
func shot(id:String):
	await frames(2);root.get_texture().get_image().save_png("user://" +id+".png")
func run():
	if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
	create_timer(180).timeout.connect(func():quit(99))
	app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await frames()
	app.test_mode=true;app.hunt_background_suppressed=true
	app.quest_preview_enabled=true
	app.model=GameState.new(SaveStore.new("user://village490_%d"%Time.get_ticks_usec()))
	seed(123);app.model.start_new();app.model.changed.connect(app.update_hud)
	app.model.state.tutorial_skipped=true;app.model.state.guided_intro=false;app.model.state.resident_guide_seen=true;app.model.state.pending_family_count=0
	var trial=app.model.state.duplicate(true)
	trial.node_positions={};trial.resource_seed=36
	app.model.prepare_resource_positions(trial)
	ck(app.model.commit(trial),"seeded village")
	await app.enter_game();await frames(10)
	var p=app.world.player
	var m=app.model
	var focus=app.return_village_button
	var lab=app.stage.get_node("LabEntry")
	var log=[]
	focus.pressed.connect(func():log.append("focus"))
	lab.pressed.connect(func():log.append("lab"))
	ck(not focus.get_global_rect().intersects(lab.get_global_rect()),"separate hit areas")
	await tap(focus.get_global_rect().get_center())
	await tap(lab.get_global_rect().get_center())
	ck(log==["focus","lab"],"independent touches")
	var goal=app.world.gather_target("stone_1")
	var spot=DemoConfig.point(goal.position)
	p.position=spot.move_toward(DemoConfig.point(app.world.gather_target("wood_2").position),107)
	await frames(3)
	p.hold_tutorial_camera(p.position,false)
	await frames(3)
	ck(app.world.nearest().id=="wood_2","closer tree")
	await tap(app.world.get_global_transform_with_canvas()*(spot+Vector2(0,-6)))
	await frames(5)
	print("target=",app.task_target," text=",app.toast_label.text," distance=",p.position.distance_to(spot));ck(app.task=="gather" and app.task_target==goal.id,"keeps selected stone")
	await shot("stone")
	var since=Time.get_ticks_msec()
	while app.task=="gather" and Time.get_ticks_msec()-since<9000:await frames(1)
	ck(m.state.stone==110 and m.state.depleted[goal.id]==1,"one harvest and one quest reward")
	await frames(25);await shot("bonus")
	var tree=app.world.gather_target("wood_2")
	ck(app.gather_action(tree.id),"start tree")
	p.position+=Vector2(0,250)
	await frames(4)
	ck(app.task=="" and m.state.wood==0 and not m.owns_gather(tree.id,"hero"),"out of range cancels without payment")
	p.position=spot;await frames(4)
	m.state.wood=ResourceStorage.capacity(m,"wood")
	app.chrome.sync_resource_counts(true)
	ck(not app.gather_action(tree.id),"full storage rejects direct gathering")
	ck(app.toast_label.text.contains("저장 공간"),"storage notice")
	await shot("full")
	app.show_screen("title");await frames(4);app.queue_free();await frames(4)
	print("FIELD513 RESULT ",checks," failures ",failures)
	quit(int(failures>0))
