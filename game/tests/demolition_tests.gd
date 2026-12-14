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
	var at:=free_position("hut")
	check(model.begin_construction("hut",at,now) and model.finish_constructions(now+5),"Finish a paid home")
	await frames()
	var key:=model.home_key(0)
	var sprite:Sprite2D=app.world.building_sprite(key)
	app.world.player.zoom_at(Vector2(app.w,app.h)*.5,.9,at)
	await frames(10)
	if app.modal:app.close_modal()
	var quote:=model.demolition_quote(key)
	check(quote.wood==18 and quote.stone==10,"Hut cost 20/10 returns 18/10")
	var before:=model.state.duplicate(true)
	model.store.blocked=true
	check(not model.demolish(key) and model.state==before,"Failed save is atomic")
	model.store.blocked=false
	app.show_demolition_confirmation(key)
	check(app.modal and app.demolition_key==key,"Confirm selected home")
	app.close_modal()
	app.confirm_demolition(key)
	check(model.state==before,"Stale confirmation cannot remove home")
	app.show_demolition_confirmation(key)
	app.confirm_demolition(key)
	app.confirm_demolition(key)
	await frames()
	check(model.built_count()==0 and not model.demolish(key),"Remove only once")
	check(model.state.wood==before.wood+18 and model.state.stone==before.stone+10,"Exactly one refund")
	var restored:=GameState.new(model.store)
	check(restored.built_count()==0 and restored.state.wood==model.state.wood and restored.state.stone==model.state.stone,"Removal persists")
	check(model.begin_construction("hut",at,now+10) and model.finish_constructions(now+15),"Can rebuild at cleared position")
	check(model.home_key(0)!=key and not model.demolish(key),"Old key cannot destroy replacement")
	await frames(120)
	print(JSON.stringify({"checks":checks,"failures":failures}))
	app.show_screen("title")
	await frames(6)
	app.queue_free()
	await frames(6)
	quit(0 if failures.is_empty() else 1)
