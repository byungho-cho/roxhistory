extends SceneTree
var app:Node
var checks:=0
var failures:Array[String]=[]
func _initialize()->void:root.unfocusable=true;call_deferred("run")
func frames(n:int=3)->void:
	for i in n:await physics_frame;await process_frame
func check(value:bool,message:String)->void:
	checks+=1
	if not value:failures.append(message);push_error(message)
func run()->void:
	app=load("res://scenes/game.tscn").instantiate();root.add_child(app);app.hunt_background_suppressed=true;await frames()
	seed(123)
	app.model.start_new({},true)
	var initial:Dictionary=app.model.state.duplicate(true)
	initial.wood=900;initial.stone=900;initial.chief_level=1;initial.chief_position=[1098,600]
	initial.debug_unlimited_buildings=false
	check(app.model.commit(initial),"Fund existing HQ1")
	await app.enter_game();await frames(10)
	check(app.model.home_limit()==1 and app.model.debug_unlimited_builders,"HQ1 and development defaults")
	var at:=Vector2(650,800)
	check(app.model.begin_construction("hut",at),"Paid construction")
	var job:Dictionary=app.model.construction_jobs()[0]
	check(app.model.active_builder_jobs()==1 and app.model.can_upgrade_chief(),"Unlimited builders allow concurrent upgrade")
	app.model.debug_unlimited_builders=false
	check(not app.model.can_upgrade_chief(),"Single builder blocks concurrent upgrade")
	check(app.model.cancel_construction(job.uid) and app.model.active_builder_jobs()==0,"Cancel releases builder")
	check(app.model.state.wood==898 and app.model.state.stone==899,"Refund 90% exactly once")
	check(app.model.begin_construction("hut",at),"Restart construction")
	job=app.model.construction_jobs()[0]
	check(app.model.finish_constructions(job.finishes_at),"Build at the stored deadline")
	await frames()
	if app.modal:app.close_modal()
	check(app.model.resident_capacity()==1 and app.model.resident_count()==0,"HUD capacity excludes HQ and hero")
	check(not app.model.can_build(),"HQ1 refuses a second home")
	check(app.building_workflow.upgrade_block_reason(2).is_empty(),"HQ2 can be reached without outpost deadlock")
	app.building_workflow.request_upgrade()
	check(app.modal,"HQ upgrade asks in existing confirmation UI")
	check(app.building_workflow.confirm_upgrade(2),"Confirmed HQ upgrade starts")
	check(app.model.finish_chief_upgrade(float(app.model.state.chief_upgrade.finishes_at)),"HQ upgrade completes durably")
	check(app.model.home_limit()==2 and app.world.boundary_level==2,"HQ completion updates home limit and boundary")
	check(GameState.new(app.model.store).chief_level()==2,"Reload upgraded village")
	check(not GameState.new(app.model.store).debug_unlimited_builders,"Persist single-builder setting")
	check(app.model.resident_capacity()==1,"Chief upgrade does not add residents")
	var result:={"checks":checks,"failures":failures,"environment":"Godot4.5.1 headless; geometry/input/state only; pixels and Android unverified"}
	FileAccess.open("user://village-integration-tests.json",FileAccess.WRITE).store_string(JSON.stringify(result,"  "))
	print(JSON.stringify(result));app.queue_free();await frames();quit(0 if failures.is_empty() else 1)
