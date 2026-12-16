extends SceneTree

var failures := 0
var profile := OS.get_environment("ROX_PREVIEW_QA")

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1

func tap(point: Vector2) -> void:
	for down in [true,false]:
		var e := InputEventScreenTouch.new()
		e.position=point
		e.pressed=down
		root.push_input(e,true)

func snap(label: String) -> void:
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(profile+"/"+label+".png")

func run() -> void:
	if profile.is_empty() or OS.get_environment("APPDATA")!=profile or FileAccess.file_exists("user://save.json"):
		quit(90)
		return
	var app=load("res://scenes/game.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.model.start_new({},true)
	app.application_active=true
	app.show_screen("hunt_select")
	for i in 5: await process_frame
	var s=app.stage.get_node("HuntStageSelection")
	s.finish_entry(true)
	await process_frame
	var stage_id:int=app.hunt_stage
	for route in range(6,12):
		check(not app.hunt_stage_is_unlocked(route),"retired route blocked: "+str(route))
	for cleared in [false,true]:
		app.model.state.hunt_ch1_completed={"ch1-10":true} if cleared else {"ch1-09":true}
		var before:Dictionary=app.chapter_one_story_completions().duplicate()
		tap(s.find_child("NextChapter",true,false).get_global_rect().get_center())
		await process_frame
		var p=s.get_node_or_null("ChapterPreview")
		check(p!=null,"open chapter 2")
		if p==null: quit(1);return
		check(p.forest_unlocked==cleared,"1-10 gate")
		var center:Vector2=p.size*.5
		var next:=center+Vector2(160,-305)*float(p._scale())
		var prev:=center+Vector2(-160,-305)*float(p._scale())
		tap(next)
		check(p.chapter==1 and p.frame==54,"skip consumes tap")
		await snap("forest"+str(cleared))
		var eye := center+Vector2(minf(950.,p.size.x*.5/p._scale())-178,-304)*float(p._scale())
		tap(eye)
		p._process(.3)
		check(not p.panel.visible and p.chapter==1,"forest view without panel")
		tap(eye)
		p._process(.3)
		check(p.panel.visible and p.opacity==1.,"restore forest panel")
		tap(eye)
		p._process(.3)
		if not cleared:
			p.set_process(false)
			var start_frame:int=p.frame
			p._process(10.)
			check(p.frame>=54 and p.frame==start_frame,"idle cycle loops without replaying leap")
			p._process(5.)
			await snap("howl")
			p.set_process(true)
		tap(center+Vector2(128,290)*float(p._scale()))
		check(app.screen=="hunt_select" and not app.hunt_preparing,"no battle")
		tap(next)
		check(p.chapter==2,"3")
		await snap("water")
		tap(next)
		tap(next)
		check(p.chapter==3,"4 is act boundary")
		await snap("rock")
		# Each new boss consumes one tap before navigation is enabled.
		for expected in [2,1]:
			tap(prev)
			check(p.chapter==expected+1,"boss entry consumed first tap")
			tap(prev)
			check(p.chapter==expected,"previous chapter")
		check(p.chapter==1 and p.panel.visible and not p.info_hidden,"return to forest with panel")
		if cleared: app.go_back()
		else:
			tap(prev)
			tap(prev)
		await process_frame
		check(not s.has_node("ChapterPreview") and app.hunt_stage==stage_id and app.chapter_one_story_completions()==before,"restore chapter 1 untouched")
	app.model.state.hunt_ch1_completed={}
	for number in range(1,11):
		var route:=HuntChapterOneCatalog.route_id(number)
		check(app.hunt_stage_is_unlocked(route) and not app.forest_entry_unlocked(),"progress through 1-"+str(number))
		app.hunt_stage=route
		app.record_hunt_win()
	check(app.forest_entry_unlocked(),"2-1 eligible on final victory")
	app.model.state.hunt_cleared=12
	app.model.state.hunt_ch1_completed={}
	check(app.forest_entry_unlocked() and not app.hunt_stage_is_unlocked(6),"migrated boss clear")
	print("CHECK failures ",failures)
	quit(failures)
