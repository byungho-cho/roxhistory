extends "res://tests/building_hold_v056_tests.gd"

var swaps := 0

func run()->void:
	root.size=Vector2i(1280,720)
	app=load("res://scenes/game.tscn").instantiate()
	root.add_child(app)
	app.hunt_background_suppressed=true
	await frames(3)
	var model:=GameState.new(SaveStore.new("user://tests/refresh_%d"%Time.get_ticks_usec()))
	app.model=model
	model.start_new()
	model.changed.connect(app.update_hud)
	var s:=model.state.duplicate(true)
	s.tutorial_skipped=true
	s.guided_intro=false
	s.chief_level=5
	s.resident_count=15
	s.resident_guide_seen=true
	s.family_next_at=Time.get_unix_time_from_system()+10000
	s.pending_family_count=0
	s.built=true
	s.reward_claimed=true
	s.homes=[]
	for i in 3:
		s.homes.append({"uid":"h%d"%i,"style":1,"claimed":true,"level":4,"position":[700+i*310,550],"cost":{"wood":20,"stone":10}})
	s.facilities=[{"uid":"f","kind":"farm","level":3,"position":[900,950],"cost":{"wood":10,"stone":5}}]
	check(model.commit(s),"Dense village fixture")
	await app.enter_game()
	await frames(20)
	var w:DemoWorld=app.world
	check(w.animals.size()>=7,"Village wildlife is present after staged entry")
	for animal in w.animals:
		var contact:=animal.display.position+animal.camera.unproject_position(Vector3.ZERO)*animal.display.scale
		check(contact.length()<.01,"Ground contact "+animal.name)
	w.player.manual_camera=true
	var center:=Vector2(app.w,app.h)*.5
	var elapsed:Dictionary={}
	w.player.zoom_at(center,1.6,Vector2(2600,1430))
	await frames(6)
	for actor in w.residents:
		if not root.get_visible_rect().grow(120).has_point(actor.get_global_transform_with_canvas().origin):
			elapsed[actor]=actor.duty_clock
	check(not elapsed.is_empty(),"Pan moves residents off screen")
	await frames(10)
	for actor in elapsed:
		check(actor.duty_clock>elapsed[actor],"Simulation continues for "+actor.name)
	w.player.zoom_at(center,.8,w.dawn.focus)
	await frames(6)
	for actor in elapsed:
		check(root.get_visible_rect().grow(120).has_point(actor.get_global_transform_with_canvas().origin),"Resident returns "+actor.name)
	var farm:=w.building_sprite("farm:f")
	farm.texture_changed.connect(func():swaps+=1)
	var jobs:=ResidentJobs.new(model)
	check(w.residents.size()==15 and jobs.available("resident-14") and not jobs.available("resident-15"),"Roster bounds")
	var tag:=farm.get_parent().get_node("UnassignedBuildingIndicator")
	var next:=model.state.duplicate(true)
	next.wood+=1
	check(model.commit(next) and not swaps,"Stock change leaves the farm texture alone")
	check(tag.visible and jobs.assign("resident-0","farmer","farm:f") and not tag.visible,"Assignment hides marker")
	check(jobs.assign("resident-0","idle") and tag.visible,"Unassignment restores marker")
	var resource:Dictionary=model.nodes()[0]
	var body:StaticBody2D=w.art_nodes[resource.id].get_node("ResourceCollision")
	model.state.depleted[resource.id]=resource.charges
	model.changed.emit()
	check(body.collision_layer==0,"Depletion clears collision")
	model.state.depleted.erase(resource.id)
	model.changed.emit()
	check(body.collision_layer==1 and not swaps,"Regrowth restores collision without farm reload")
	model.state.facilities[0].level=4
	model.changed.emit()
	check(w.dawn.actors["farm:f"][2]=="farm","In-place upgrade refreshes era art")
	print(JSON.stringify({"checks":checks,"failures":failures}))
	app.queue_free()
	await frames(6)
	quit(0 if failures.is_empty() else 1)
