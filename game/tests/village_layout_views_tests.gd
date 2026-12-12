extends SceneTree
# Exercise the read-only village views without a rendered scene or a real player save.
var failures := 0

func check(ok:bool, label:String)->void:
	if not ok:
		failures += 1
		push_error(label)

func _initialize()->void:
	var model:=GameState.new(SaveStore.new("user://tests/layout_%d"%Time.get_ticks_usec()))
	model.start_new()
	var world:=DemoWorld.new(model)
	world.player=DemoPlayer.new()
	model.state.wood=0
	model.state.stone=0
	model.state.depleted={}
	model.state.node_positions={}
	for level in [1,2,3,4,1]:
		model.state.chief_level=level
		check(world.resource_layout_view()==model.nodes(),"HQ layout")
		check(is_same(world.resource_layout_view(),world.resource_layout_view()),"reuse unchanged layout")
	var node:Dictionary=model.nodes()[0]
	var key:String=node.id
	model.state.node_positions[key]=[6000,6000]
	world.player.position=Vector2(6000,6000)
	var near:=world.nearest()
	check(near.get("id")==key,"moved resource")
	near.clear()
	check(world.nearest().get("id")==key,"detached result")
	model.gather_claims["resident-0"]=key
	check(world.nearest().is_empty(),"worker reservation")
	model.gather_claims.clear()
	model.state.depleted[key]=node.charges
	check(world.nearest().is_empty(),"last charge")
	model.state.depleted.clear()
	model.state[node.kind]=5000
	check(world.nearest().is_empty(),"full store")
	model.state[node.kind]=0
	check(world.nearest().get("id")==key,"room restored")
	model.state.node_positions[key][0]=7000
	check(world.nearest().is_empty(),"in-place position change")
	model.state.homes=[{"uid":"h1","position":[700,800]}]
	model.state.facilities=[{"kind":"farm","uid":"f1","position":[300,400]}]
	model.state.outposts=[{"uid":"p1","position":[500,600]}]
	for id in ["h1","farm:f1","outpost:p1"]:
		var found:=model.lookup_building(id)
		check(not found.is_empty(),"building "+id)
		if found.is_empty():continue
		found.data.position[0]=0
		check(model.building_position(id).x>0,"isolated lookup "+id)
	model.homes().clear()
	check(model.built_count()==1,"isolated home edit")
	world.player.free()
	world.free()
	print("Village layout failures ",failures)
	quit(1 if failures else 0)
