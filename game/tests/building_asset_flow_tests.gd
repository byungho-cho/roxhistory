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
	var now:=Time.get_unix_time_from_system()
	var flow:BuildingWorkflow=app.building_workflow
	check(flow.approved_texture("NONEXISTENT")==null,"Missing art has no generic fallback")
	check(not model.can_construct("outpost"),"Outpost locked at HQ1")
	for level in range(1,5):
		if level>1:
			check(model.upgrade_chief(now),"Start HQ upgrade")
			check(model.finish_chief_upgrade(now+5),"Finish HQ upgrade")
			flow.refresh_visual()
			await frames()
			now+=10
		var sprite:Sprite2D=app.world.building_sprite("chief")
		var expected:=("chief-retouch/l%d.png" if level<=2 else "d0030/chief-l%d-base.png")%level
		check(sprite.texture!=null and sprite.texture.resource_path.ends_with(expected),"Approved art for HQ%d"%level)
		check(model.outpost_unlocked()==(level>=3),"Outpost gate HQ%d"%level)
	check(not model.can_upgrade_chief(),"HQ4 maximum")
	var at:=free_position("outpost")
	var before:=model.state.duplicate(true)
	app.build_side.select_kind("outpost")
	app.build_preview.select_position(at,"outpost")
	check(app.build_preview.active() and app.build_preview.ghost.sprite.texture!=null,"Outpost preview")
	app.cancel_build_preview()
	check(model.state==before,"Preview cancellation free")
	check(model.begin_construction("outpost",at,now) and model.finish_constructions(now+5),"Complete outpost")
	await frames()
	check(model.state.wood==before.wood-10 and model.state.stone==before.stone-10,"Outpost paid once")
	var key:="outpost:"+str(model.outposts()[0].uid)
	check(is_instance_valid(app.world.building_sprite(key)),"Outpost rendered")
	check(not model.placement_requirement("hut",at).is_empty(),"Outpost blocks overlap")
	var restored:=GameState.new(model.store)
	check(restored.chief_level()==4 and restored.outposts().size()==1,"Reload preserves both")
	print(JSON.stringify({"checks":checks,"failures":failures}))
	app.show_screen("title")
	await frames(6)
	app.queue_free()
	await frames(6)
	quit(0 if failures.is_empty() else 1)
