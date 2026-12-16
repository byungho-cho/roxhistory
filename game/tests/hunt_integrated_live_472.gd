extends SceneTree
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
const Policy=preload("res://scripts/hunt_formation_policy.gd")
var failures:=0
var checks:=0
var app
var output:="D:/workspace/roxhistory/build/qa-integrated472"
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	checks+=1;print("LIVE472 ","PASS " if ok else "FAIL ",label)
	if not ok:failures+=1
func shot(label:String):
	await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output+"/"+label+".png")
func run():
	if "--test-ui" not in OS.get_cmdline_user_args() or not OS.get_environment("APPDATA").contains("Integrated-472"):quit(90);return
	create_timer(180.).timeout.connect(func():quit(99))
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	for dims in [Vector2i(1280,720),Vector2i(1280,966)]:
		root.size=dims
		var cases:=[Vector2i(1,1),Vector2i(2,1),Vector2i(3,8)]
		if "--extra" in OS.get_cmdline_user_args():cases=[Vector2i(2,3),Vector2i(3,1),Vector2i(3,6)]
		for scenario in cases:
			var count:int=scenario.x
			app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await process_frame
			app.application_active=true;app.hunt_background_suppressed=true;app.model.start_new({},true)
			app.model.state[Catalog.INTRO_SEEN_KEY]=true
			var clears:={}
			for key in Catalog.STAGE_KEYS:clears[key]=true
			app.model.state[Catalog.CLEARS_KEY]=clears
			app.model.state[Policy.SAVE_KEY]=["han","uram","saebom"].slice(0,count)
			await app.enter_game();await physics_frame;await physics_frame
			app.hunt_stage=Catalog.route_id(scenario.y)
			app.show_screen("hunt");await process_frame
			var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3
			h.update_camera(0.)
			var cell:Vector2=h.prep_cell_center(h.FRONT_MIDDLE_CELL,true)
			var uv:Vector2=(h.placement_grid.get_global_transform()*cell-h.ground.position)/h.ground.size
			var fixed:Vector2=h.header_left.global_position
			h.pan=Vector2(45,-12)
			for magnification in [1.3,1.0]:
				h.zoom=magnification
				for step in 12:
					h.update_camera(1./60.)
					var ground_point:Vector2=h.ground.position+uv*h.ground.size
					ck(ground_point.distance_to(h.placement_grid.get_global_transform()*cell)<.01,"grid follows terrain during zoom")
				ck(fixed.is_equal_approx(h.header_left.global_position),"zoom keeps UI fixed")
			h.pan=Vector2(45,-12);h.update_camera(0.)
			var prepared:Transform2D=h.battlefield.get_transform()
			h.start_combat()
			var b=h.chapter_story_battle
			ck(is_instance_valid(b),str(dims)+" "+str(count)+" actual chapter backend starts")
			ck(b.opening_ready and b.opening_goals.size()==count+b.story_enemy_placement.size(),"actual placement supplies first-approach goals")
			ck(h.battlefield.position.distance_to(prepared.origin)<.01,"battle starts from current panned camera without jump")
			ck(h.battlefield.scale.is_equal_approx(prepared.get_scale()),"battle start preserves zoom")
			for control in [h.exit_button,h.battle_settings_button,h.power_lock_button,h.auto_button,h.speed_button]:
				if not control.is_visible_in_tree():continue
				var e:=InputEventScreenTouch.new();e.index=17;e.pressed=true;e.position=control.get_global_rect().get_center()
				h._input(e)
				ck(not h.touch_points.has(17),"top control never enters world camera gesture tracking "+str(control.name))
			for f in 60:h._process(1./60.)
			var centered:Vector2=h.battlefield.position
			var before:=[]
			for hud in b.huds:
				if hud.visible:before.append(hud.get_global_rect())
			h.pan+=Vector2(25,8);h._process(1./60.)
			ck(not h.battlefield.position.is_equal_approx(centered),"world camera accepts post-entry pan")
			var panned:Vector2=h.battlefield.position
			for f in 10:h._process(1./60.)
			ck(h.battlefield.position.is_equal_approx(panned),"camera does not pull back after dragging")
			var after:=[]
			for hud in b.huds:
				if hud.visible:after.append(hud.get_global_rect())
			ck(before==after,"HUD remains screen-fixed during world pan")
			ck(b.huds.filter(func(card):return card.visible).size()==count,"exact requested party HUD count")
			if count==3:
				ck(b.huds[1].position.x<b.huds[2].position.x and b.huds[2].position.x<b.huds[0].position.x,"Uram Saebom Han display order leaves actor indices intact")
			var elapsed:float=b.elapsed
			for f in 420:
				h._process(1./60.)
				if f%60==0:await process_frame
			ck(b.opening_goals.is_empty(),"first-approach goals finish without blocking normal AI")
			ck(b.elapsed>elapsed+6.9,"normal battle timer continues through opening movement")
			ck(not b.hits.is_empty(),"real attacks still land after centered approach")
			if count==1:
				var hud=b.huds[0];var unit=b.units[0]
				b._play(unit,"idle");unit.sp=2.;b._sync_skill_huds(0.)
				hud.portrait_button.pressed.emit()
				ck(unit.sp==2.,"backend independently refuses 3SP portrait at 2SP")
				hud.badge_button.pressed.emit()
				ck(unit.sp==0.,"lower 2SP circle reaches actual skill and spends exactly once")
				b._play(unit,"idle");unit.sp=3.;b._sync_skill_huds(0.)
				hud.portrait_button.pressed.emit()
				ck(unit.sp==0.,"portrait reaches actual 3SP ultimate")
			h.pan=Vector2.ZERO;h.update_camera(0.)
			await shot("actual-"+str(dims.y)+"-"+str(count)+"heroes"+("-stage"+str(scenario.y) if "--extra" in OS.get_cmdline_user_args() else ""))
			app.queue_free();await process_frame;await process_frame
	print("LIVE472 RESULT ",checks," checks ",failures," failures")
	quit(int(failures>0))
