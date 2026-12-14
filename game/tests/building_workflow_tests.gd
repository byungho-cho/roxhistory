extends "res://tests/windows_v052_tests.gd"

func run()->void:
	if "--test-ui" not in OS.get_cmdline_user_args():
		quit(90)
		return
	seed(123)
	app=load("res://scenes/game.tscn").instantiate()
	root.add_child(app)
	app.hunt_background_suppressed=true
	await frames()
	var model:=GameState.new(SaveStore.new("user://village-test-%d"%Time.get_ticks_usec()))
	app.model=model
	model.start_new({},true)
	model.changed.connect(app.update_hud)
	var state:=model.state.duplicate(true)
	state.chief_level=1;state.chief_position=[1098,600]
	state.wood=2000;state.stone=2000
	state.resident_guide_seen=true;state.family_next_at=Time.get_unix_time_from_system()+10000
	check(model.commit(state),"Create funded village")
	await app.enter_game()
	await frames(10)
	var flow:BuildingWorkflow=app.building_workflow
	var before:=model.state.duplicate(true)
	flow.request_upgrade();check(app.modal and flow.confirmation_target==2,"Approved HQ2 opens existing confirmation")
	app.close_modal();check(not flow.confirm_upgrade(2) and app.model.state==before,"Cancel invalidates callback without charge")
	flow.request_upgrade()
	state=app.model.state.duplicate(true);state.wood=0;app.model.commit(state)
	check(not flow.confirm_upgrade(2) and not app.model.state.has("chief_upgrade"),"Confirmation rechecks resources")
	state=app.model.state.duplicate(true);state.wood=2000;app.model.commit(state)
	flow.request_upgrade();before=app.model.state.duplicate(true)
	check(flow.confirm_upgrade(2),"Confirmation starts persisted job")
	check(not flow.confirm_upgrade(2) and app.model.state.wood==before.wood-50,"Duplicate callback cannot charge again")
	check(is_instance_valid(flow.scaffold) and flow.scaffold.visibility_layer==2,"Existing construction scaffold excluded from GPS")
	app.cancel_task();check(app.model.state.has("chief_upgrade"),"Ordinary work cancellation preserves durable upgrade")
	app.switch_map_scene();await frames(2)
	check(not flow.scaffold.visible and app.model.state.has("chief_upgrade"),"Map switch hides scaffold without canceling job")
	state=app.model.state.duplicate(true);state.chief_upgrade.started_at=Time.get_unix_time_from_system()-5;state.chief_upgrade.finishes_at=Time.get_unix_time_from_system()-1;app.model.commit(state)
	flow._process(.2)
	check(app.model.chief_level()==2 and not app.model.state.has("chief_upgrade"),"Completion runs while world map is open")
	var paid:int=app.model.state.wood;flow._process(.2)
	check(app.model.chief_level()==2 and app.model.state.wood==paid,"Repeated frame cannot repeat completion/payment")
	app.switch_map_scene();await frames(2)
	flow._process(.4)
	check(not flow.scaffold.visible,"Completed scaffold hidden after brief finish fade")
	print(JSON.stringify({"checks":checks,"failures":failures}))
	app.show_screen("title")
	await frames(6)
	app.queue_free()
	await frames(6)
	quit(0 if failures.is_empty() else 1)
