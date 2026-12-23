extends "res://tests/atlas212.gd"

func run():
	var axis:=Vector2(64,32)
	for sign in [-1,1]:
		for span in [4,6,8]:
			var a:=Vector2(axis.x,axis.y*sign)
			var plots:=[{"at":Vector2.ZERO,"span":span}]
			var edge:Vector2=a*(span/4.0+2.0)
			ck(ResourcePlacement.fits_clearing(edge,plots),"four open tiles fit")
			ck(not ResourcePlacement.fits_clearing(edge-a*.5,plots),"three open tiles fail")
			plots.append({"at":a*22,"span":span})
			ck(ResourcePlacement.fits_clearing(a*11,plots),"distant properties preserve forest")
	var m:=GameState.new(SaveStore.new("user://clearing_%s"%Time.get_ticks_usec()))
	setup_save(m,"amsa")
	var s:=m.state.duplicate(true)
	s.chief_level=4
	s.resource_seed=734
	var center:=m.building_position("chief")
	s.node_positions={"wood_1":[center.x,center.y]}
	s.depleted.wood_1=1
	ck(m.commit(s),"legacy save")
	var again:=GameState.new(m.store,true)
	ck(again.state.depleted.wood_1==1,"remaining charges")
	ck(again.building_position("training:train1")==m.building_position("training:train1") and again.building_position("chief")==center,"building locations")
	var active:=again.nodes()
	var plots:=ResourcePlacement.plots_for(again)
	for node in active:ck(ResourcePlacement.fits_clearing(DemoConfig.point(node.position),plots),"open space "+node.id)
	var reload:=GameState.new(m.store,true)
	for key in again.state.node_positions:
		ck(DemoConfig.point(again.state.node_positions[key])==DemoConfig.point(reload.state.node_positions[key]),"position persists "+key)
	ck(reload.nodes().size()==active.size(),"no lost resources")
	print("CLEARING ",count," checks ",failures," failures")
	quit(1 if failures else 0)
