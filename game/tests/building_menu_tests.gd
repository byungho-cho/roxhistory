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
	var menu:BuildingMenu=app.building_menu
	var before:=model.state.duplicate(true)
	var offset:Vector2=app.world.player.camera.offset
	check(menu.show_at(sprite.get_global_transform_with_canvas()*Vector2.ZERO),"Tap completed house")
	await frames(20)
	check(menu.selected_key==key and menu.visible,"Stable home identity")
	var focus:=menu.focus_visual
	var plot:Rect2=focus.stones.get_global_transform_with_canvas()*VillageLayout.foundation_rect(4)
	var facade:Rect2=sprite.get_global_transform_with_canvas()*BuildingVisuals.visible_rect(sprite)
	var light:Vector2=focus.material.get_shader_parameter("focus")
	check((focus.get_global_transform_with_canvas()*light).distance_to(plot.merge(facade).get_center())<1.,"Spot follows projected building and foundation")
	check(not menu.info.get_global_rect().intersects(facade) and menu.pointer.visible,"Tooltip clears the selected house")
	check(menu.upgrade_button.get_global_rect().position.y>=plot.end.y,"Menu leaves the foundation visible")
	check(menu.tip_level.text == "Lv. 1" and not menu.heading.text.is_empty() and not menu.upgrade_button.hint_text.is_empty() and menu.tip_note.text == menu.upgrade_button.hint_text,"Level and upgrade restriction are visible")
	check(menu.info.mouse_filter==Control.MOUSE_FILTER_IGNORE and not menu.info.get_global_rect().intersects(menu.upgrade_button.get_global_rect()),"Info leaves controls accessible")
	check(menu.upgrade_button.disabled and not menu.demolish_button.disabled,"HQ1 limits upgrades, not demolition")
	check(not menu.upgrade_button.get_global_rect().intersects(menu.demolish_button.get_global_rect()),"Separate action areas")
	menu.demolish()
	check(app.modal and app.demolition_key==key,"Correct demolition prompt")
	app.close_modal()
	check(model.state==before,"Dismissal preserves resources and buildings")
	menu.close()
	check(not menu.framing_active and app.world.player.camera.offset.is_equal_approx(offset),"Restore camera on normal close")
	check(menu.show_at(sprite.get_global_transform_with_canvas()*Vector2.ZERO),"Reopen menu")
	await frames(20)
	await process_frame
	var drift:=0.
	for direction in [Vector2.UP,Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN]:
		for i in 18:
			app.world.player.pan_camera(direction*14.,true)
			await process_frame
			if not menu.visible:break
			plot=focus.stones.get_global_transform_with_canvas()*VillageLayout.foundation_rect(4)
			facade=sprite.get_global_transform_with_canvas()*BuildingVisuals.visible_rect(sprite)
			light=focus.material.get_shader_parameter("focus")
			drift=maxf(drift,(focus.get_global_transform_with_canvas()*light).distance_to(plot.merge(facade).get_center()))
	print("Building focus max drift ",drift)
	check(menu.visible and drift<1.,"Highlight tracks final camera framing while dragging")
	app.toggle_craft_menu()
	await frames(3)
	check(not menu.visible and not focus.visible and is_instance_valid(app.craft_menu),"Craft replaces building actions and spotlight")
	var start_at:Vector2=app.world.player.position
	for down in [true,false]:
		var click:=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=down
		click.position=Vector2(app.w*.43,app.h*.45)
		root.push_input(click,true)
		await process_frame
	await frames(8)
	check(not is_instance_valid(app.craft_menu) and not menu.visible and app.world.player.position.distance_to(start_at)<.1,"Mouse dismissal only closes craft")
	check(menu.show_at(sprite.get_global_transform_with_canvas()*Vector2.ZERO),"Reopen after craft")
	app.switch_map_scene()
	await frames(4)
	check(not menu.visible and app.world_map_open,"Map closes menu")
	app.switch_map_scene()
	await frames(4)
	check(model.demolition_quote("chief").is_empty(),"Chief is protected")
	print(JSON.stringify({"checks":checks,"failures":failures}))
	app.show_screen("title")
	await frames(6)
	app.queue_free()
	await frames(6)
	quit(0 if failures.is_empty() else 1)
