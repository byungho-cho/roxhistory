extends SceneTree
var app:Node
var checks:=0
var failures:Array[String]=[]
func check(ok:bool,message:String)->void:
	checks+=1
	if not ok:failures.append(message);push_error(message)
func frames(n:int)->void:
	for i in n:await process_frame
func _initialize()->void:call_deferred("run")
func run()->void:
	app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await frames(5)
	app.model=GameState.new(SaveStore.new("user://integrated_%s"%Time.get_ticks_usec()));app.model.start_new()
	app.model.state.chief_level=1
	app.model.state.tutorial_skipped=true
	app.model.state.guided_intro=false
	await app.enter_game()
	await frames(15)
	if app.modal:app.close_modal()
	app.set_process(false)
	app.world.player.set_physics_process(false)
	for dimensions in [Vector2i(1280,720),Vector2i(1280,966)]:
		root.size=dimensions
		await frames(5)
		app.application_active=true
		app._process(0)
		for factor in [DemoPlayer.MIN_ZOOM,DemoPlayer.MAX_ZOOM]:
			app.world.player.zoom_at(Vector2(app.w,app.h)*.5,factor)
			await frames(5)
			var menu:BuildingMenu=app.building_menu
			var sprite:Sprite2D=app.world.building_sprite("chief")
			var offset:Vector2=app.world.player.camera.offset
			var before=app.model.state.duplicate(true)
			check(menu.show_at(sprite.get_global_transform_with_canvas()*Vector2.ZERO),"Select building")
			await frames(5)
			menu.refresh()
			var upgrade=menu.upgrade_button.get_global_rect()
			var demolish=menu.demolish_button.get_global_rect()
			check(menu.visible and not upgrade.intersects(demolish),"Separate action buttons")
			check(upgrade.size.x>=44 and demolish.size.x>=44,"Touch targets")
			menu.close()
			await frames(2)
			check(not menu.visible and app.world.player.camera.offset.is_equal_approx(offset),"Close restores camera")
			check(app.model.state==before,"Selection does not charge or build")
	print(JSON.stringify({"checks":checks,"failures":failures}))
	app.queue_free()
	await frames(10)
	quit(0 if failures.is_empty() else 1)
