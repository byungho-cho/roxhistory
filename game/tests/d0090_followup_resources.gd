extends SceneTree
const Layout := preload("res://scripts/d0090_mobile_layout.gd")
const Hunt := preload("res://scripts/deer_hunt_screen.gd")
var app
var failures := 0
var checks := 0
func _initialize(): call_deferred("run")
func check(ok: bool, label: String):
	checks += 1
	failures += int(not ok)
	print("FOLLOWUP ","PASS " if ok else "FAIL ",label)
func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("D0090-QA"): quit(90); return
	app=load("res://scenes/game.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.application_active=true
	app.screen="play"
	app.model.start_new({},true)
	var hunt = Hunt.new()
	hunt.app=app
	hunt.size=Vector2(960,540)
	app.stage.add_child(hunt)
	hunt.set_process(false)
	var mobile_config := ConfigFile.new()
	mobile_config.load("user://hunt-prep-camera-mobile.cfg")
	for saved in [{},{"han":2,"uram":2,"saebom":5},{"han":4.0,"uram":-1,"saebom":2.5},{"han":5,"uram":3,"saebom":0}]:
		app.model.state[Hunt.FORMATION_SAVE_KEY]=saved
		hunt.prep_ally_indices.assign([0,1,2])
		hunt._restore_hunt_formation()
		var before := Time.get_ticks_usec()
		var snapshot := Layout.capture(app.model.state)
		print("FOLLOWUP MOBILE_LAYOUT_US ",Time.get_ticks_usec()-before)
		hunt.pc_hunt_frame_locked=false
		hunt.battlefield_angles=snapshot.angles
		hunt.prep_global_projection=hunt._prep_projection_for_angles(snapshot.angles.x,snapshot.angles.y)
		for hero in 3:
			check(snapshot.allies[hero].is_equal_approx(hunt.prep_cell_center(hunt.assigned_cells[hero],true)),"renderless mobile placement matches production "+str(saved)+" hero "+str(hero))
		check(snapshot.enemies[0].is_equal_approx(hunt.prep_cell_center(Hunt.ENEMY_FRONT_FILL[0],false)),"mobile enemy placement matches production")
		check(snapshot.forward.is_equal_approx(hunt.prep_global_projection.basis_xform(Hunt.PREP_ALLY_FORWARD)),"mobile camera forward matches production")
	hunt.queue_free()
	await process_frame
	var count_after_exit := []
	var objects_after_exit := []
	for cycle in 3:
		app.start_motion_lab()
		await process_frame
		var lab = app.parry_lab
		if cycle == 0:
			var viewer = lab.battle.story_han_view
			var reference = load("res://battlefield_reset/han_motion/Han-Battle-Ultra-Rigged-12k.glb").instantiate()
			root.add_child(reference)
			var original = load("res://battlefield_reset/han_motion/han_motion_viewer.gd").new()
			original.rig = original.skeleton(reference)
			check(original.install_grip_shape(reference),"uncached reference grip generated")
			check(original.grip_mesh.mesh.surface_get_arrays(0)==viewer.grip_mesh.mesh.surface_get_arrays(0),"cached grip base geometry matches uncached reference exactly")
			check(original.grip_mesh.mesh.surface_get_blend_shape_arrays(0)==viewer.grip_mesh.mesh.surface_get_blend_shape_arrays(0),"cached grip deformation matches uncached reference exactly")
			original.free()
			reference.free()
		lab._process(.016)
		check(lab.stage.hidden_opponent.preview.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"duplicate hidden deer render disabled "+str(cycle))
		for hero in ["gahui","bau"]:
			app.select_motion_lab(hero)
			await process_frame
			lab=app.parry_lab
			app.application_active=false
			lab._process(.016)
			check(lab.render_viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"inactive 3D render disabled "+hero)
			app.application_active=true
			lab._process(.016)
			check(lab.render_viewport.render_target_update_mode==SubViewport.UPDATE_ONCE,"active pose requests one render "+hero)
		app.open_parry_lab()
		await process_frame
		app.parry_lab.restart_battle()
		await process_frame
		app.exit_parry_lab()
		await process_frame
		await process_frame
		check(app.find_children("*","SubViewport",true,false).is_empty(),"all lab viewports freed after cycle "+str(cycle))
		count_after_exit.append(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		objects_after_exit.append(Performance.get_monitor(Performance.OBJECT_COUNT))
	print("FOLLOWUP POST_EXIT_NODES ",count_after_exit)
	print("FOLLOWUP POST_EXIT_OBJECTS ",objects_after_exit)
	check(count_after_exit[2]==count_after_exit[1],"scene node count stable after repeated transition/restart/exit")
	print("FOLLOWUP checks ",checks," failures ",failures)
	quit(1 if failures else 0)
