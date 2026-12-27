class_name DemoWorld
extends Node2D

signal startup_completed
signal startup_progress(progress: float)

var spread_startup := false
var model: GameState
var dawn
var simulation_paused:=false
var player: DemoPlayer
var selected:String:
	get:
		var target:=str(model.gather_claims.get("hero",""))
		return str(_nearest_view().get("id","")) if target.is_empty() else target
var art_nodes := {}
var resource_labels := {}
var selected_site:=0
var show_candidates:=false
var site: Node2D
var home: EnvironmentProp
var homes: Array[EnvironmentProp] = []
var water: Polygon2D
var environment_props: Array[EnvironmentProp] = []
var effects_enabled := true
var feedback: WorldFeedback
var objectives: WorldObjectives
var animals: Array[WorldAnimal] = []
var residents:Array[TrialResident]=[]
var visitors:Array[TrialResident]=[]
var resident_social_timer := 5.0
var resident_social_rng := RandomNumberGenerator.new()
var animating_family_join:=false
var resource_tweens:Dictionary={}
var resources_initialized:=false
var reward_pouch:AtlasTexture
var reward_bubble:StyleBoxFlat
var reward_markers:Node2D
var reward_roof_bounds:=Rect2()
var boundary_level:=-1
var boundary_fog:Node2D
var terrain_art: Node2D
var ground_nature
var clay_enabled:=true
var clay_material:ShaderMaterial
var boundary_debug:=false
var boundary_root:Node2D
var boundary_pulse:Tween
var visual_boundary := Rect2()
var boundary_resource_hold := -1
# Water visuals and physics share the shoreline traced on terrain.png.
const SHORE = [Vector2(0,340),Vector2(170,285),Vector2(280,220),Vector2(370,130),Vector2(280,60)]
const RIVER_POLYGON = [Vector2(0,155),Vector2(145,120),Vector2(260,70),Vector2(280,60),Vector2(370,130),Vector2(280,220),Vector2(170,285),Vector2(0,340)]

var regional313
func _init(game: GameState) -> void:
	model = game

func _ready() -> void:
	model.fit_origin313()
	y_sort_enabled = true
	reward_roof_bounds=AssetCatalog.texture("BLD-HUT-L1").get_image().get_used_rect()
	reward_pouch=AtlasTexture.new();reward_pouch.atlas=preload("res://assets/ui/seed-pouch-reference-v001.png");reward_pouch.region=Rect2(796,211,196,177);reward_pouch.filter_clip=true
	reward_bubble=StyleBoxFlat.new();reward_bubble.bg_color=Color(.99,.92,.76,.86);reward_bubble.border_color=Color(.55,.39,.22,.85);reward_bubble.set_border_width_all(2);reward_bubble.set_corner_radius_all(12);reward_bubble.shadow_color=Color(0,0,0,.15);reward_bubble.shadow_size=3;reward_bubble.shadow_offset=Vector2(1,3)
	# Keep the registered original source for the water UVs.
	var terrain: Texture2D = preload("res://assets/village-ground-review-v002/ground-only.png")
	var distant_fog := ColorRect.new()
	distant_fog.name = "DistantVillageFog"
	distant_fog.color = Color(.97,.97,.94)
	distant_fog.position = Vector2(-100000,-100000)
	distant_fog.size = Vector2(200000,200000)
	distant_fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	distant_fog.z_index = -21
	distant_fog.visibility_layer = 2
	add_child(distant_fog)
	terrain_art = preload("res://scripts/village_outer_art.gd").new()
	add_child(terrain_art)
	clay_material=ShaderMaterial.new()
	clay_material.shader=preload("res://shaders/village_clay90.gdshader")
	clay_material.set_shader_parameter("soil",AssetCatalog.texture("GROUND-PAD-L1"))
	ground_nature=preload("res://scripts/scatter99.gd").new()
	add_child(ground_nature)
	terrain_art.material=clay_material
	if "settlement" in terrain_art:terrain_art.get("settlement").hide()

	# Small natural silhouettes entirely outside the expanded movement boundary.
	var mountains:=Node2D.new();mountains.name="NorthernMountains";mountains.z_index=-19;add_child(mountains)
	if spread_startup:await get_tree().process_frame
	for entry in [["mountain-a-green-peak.png",500.0,260.0,Rect2(0,9,1644,932)],["mountain-b-low-ridge.png",1100.0,330.0,Rect2(0,23,1924,786)]]:
		var mountain:=Sprite2D.new();mountain.texture=load("res://assets/village-edge-v001/"+str(entry[0]))
		var used:Rect2=entry[3]
		mountain.centered=false;mountain.offset=-Vector2(used.get_center().x,used.end.y)
		mountain.scale=Vector2.ONE*float(entry[2])/used.size.x;mountain.position=Vector2(float(entry[1]),-420)
		mountains.add_child(mountain)

	water = Polygon2D.new()
	water.name = "LivingWater"
	water.polygon = VillageBounds.shoreline(RIVER_POLYGON)
	water.texture = terrain
	var coordinates := PackedVector2Array()
	var original_scale := Vector2(4800,2700)/terrain.get_size()
	for p in water.polygon: coordinates.append(p/original_scale)
	water.uv = coordinates
	water.z_index = -19
	var water_material := ShaderMaterial.new()
	water_material.shader = preload("res://shaders/water.gdshader")
	water.material = water_material
	add_child(water)
	# Ground-only review has no river art; retain the old reserved shoreline physics.
	# Physics/playable boundaries remain unchanged until terrain review is approved.
	water.hide()
	polygon_body(VillageBounds.shoreline(RIVER_POLYGON))
	boundary_root=Node2D.new();boundary_root.name="UnlockedBoundary";add_child(boundary_root)
	boundary_fog=Node2D.new()
	boundary_fog.name="VillageBoundaryFog"
	boundary_fog.z_index=14
	boundary_fog.visibility_layer=2
	var fog_material:=ShaderMaterial.new()
	fog_material.shader=preload("res://shaders/village_boundary_fog.gdshader")
	var terrain_bounds: Rect2 = terrain_art.world_bounds
	fog_material.set_shader_parameter("terrain_bounds",
		Vector4(terrain_bounds.position.x,terrain_bounds.position.y,terrain_bounds.end.x,terrain_bounds.end.y))
	boundary_fog.material=fog_material
	boundary_fog.draw.connect(draw_boundary_fog)
	add_child(boundary_fog)
	terrain_art.add_decorations(self)
	refresh_boundary()
	add_child(VillageLayout.new(model))
	prop("hut",DemoConfig.CHIEF_POSITION,340,Vector2(220,80),"ExistingHut")
	get_node("ExistingHut").set_hut_style(0)
	get_node("ExistingHut").sprite.position.y+=3.0
	prop("props",Vector2(1035,660),65,Vector2(40,20),"PotteryAndGrindingStone")
	get_node("PotteryAndGrindingStone").hide()
	if spread_startup:
		startup_progress.emit(.38)
		await get_tree().process_frame
	# Clean approved terrain: independent scenery owns both silhouette and footprint.
	# Removed all six legacy canopy masks and five painted-rock collision regions.
	var batch_started := Time.get_ticks_usec()
	for n in model.nodes():
		add_resource_art(n)
		if spread_startup and Time.get_ticks_usec()-batch_started>=24000:
			await get_tree().process_frame
			batch_started = Time.get_ticks_usec()
	site = Node2D.new()
	site.position = DemoConfig.point(DemoConfig.get_data().build_site)
	add_child(site)
	# Free placement can outgrow the preset sites. Only reserve empty slots here.
	var built := model.built_count()
	for i in maxi(DemoConfig.MAX_RESIDENT_HOMES,built):
		var at := model.home_position(i) if i < built else Vector2.ZERO
		var hut := prop("hut",at,230,Vector2.ZERO,"QuestHome"+str(i))
		hut.visible = i < built
		homes.append(hut)
	home=homes[0]
	if spread_startup:
		startup_progress.emit(.55)
		await get_tree().process_frame
	player = DemoPlayer.new()
	var edge_clouds:=VillageEdgeClouds.new();edge_clouds.player=player;add_child(edge_clouds)
	player.position = DemoConfig.point(model.state.position)
	add_child(player)
	if spread_startup:
		startup_progress.emit(.72)
		await get_tree().process_frame
	batch_started = Time.get_ticks_usec()
	# Wildlife stays outside the settlement and clear of the demo resource/build routes.
	for entry in [["deer",470,430,75,-0.8],["rabbit",1680,1040,30,0.6],["rabbit",1790,1080,28,-0.4],["deer",600,450,68,0.9],["deer",-350,400,68,0.9],["rabbit",900,-130,30,0.6],["rabbit",2450,1430,30,0.6]]:
		add_wildlife(entry[0],Vector2(entry[1],entry[2]),entry[3],entry[4])
		if spread_startup and Time.get_ticks_usec()-batch_started>=24000:
			await get_tree().process_frame
			batch_started = Time.get_ticks_usec()
	objectives=WorldObjectives.new(self);add_child(objectives)
	feedback = WorldFeedback.new(self)
	add_child(feedback)
	reward_markers=Node2D.new();reward_markers.name="SeedRewards";reward_markers.z_index=12
	add_child(reward_markers);reward_markers.draw.connect(draw_rewards)
	model.changed.connect(reward_markers.queue_redraw)
	add_child(WorldAmbient.new(self))
	add_child(ResourceRegrowth.new(self))
	if VillageBounds.village_origin>=0:
		regional313=preload("res://scripts/land313.gd").new(VillageBounds.village_origin)
		regional313.paint(self)
	model.changed.connect(refresh.bind(false))
	refresh()
	if not spread_startup:
		resume_staged_startup()
	startup_progress.emit(1.0)
	startup_completed.emit()

func resume_staged_startup() -> void:
	process_mode = Node.PROCESS_MODE_INHERIT
	set_physics_process(true)
	call_deferred("spawn_outer_bears")

func add_wildlife(species:String,at:Vector2,height:float,heading:float)->WorldAnimal:
	var animal:=WorldAnimal.new()
	animal.name="Wildlife_"+species+str(animals.size())
	animal.species=species
	animal.position=at
	animal.world_height=height
	animal.heading=heading
	add_child(animal)
	animals.append(animal)
	return animal

func spawn_outer_bears()->void:
	var bounds:=VillageBounds.WORLD_RECT.grow(-130)
	for anchor in [Vector2(-460,710),Vector2(2850,420)]:
		var bear:=add_wildlife("bear",anchor,78,-.7)
		var chosen:=Vector2.INF
		for radius in [0.0,140.0,280.0,420.0,560.0]:
			for step in (1 if radius==0 else 16):
				var candidate:Vector2=anchor+Vector2.from_angle(step*TAU/16.0)*radius
				if bounds.has_point(candidate) and bear.safe_ground(candidate):
					chosen=candidate
					break
			if chosen.is_finite():break
		if chosen.is_finite():
			bear.position=chosen
			bear.home_position=chosen
			bear.destination=chosen
			bear.scale=Vector2.ONE*SceneStyle.ground_scale(chosen.y)
		else:
			animals.erase(bear)
			remove_child(bear)
			bear.queue_free()

func add_resource_art(n:Dictionary)->void:
	var root := Node2D.new()
	root.name = "Resource_"+str(n.id)
	root.position = DemoConfig.point(n.position)
	add_child(root)
	var icon := Sprite2D.new()
	icon.texture = AssetCatalog.texture("ENV-TREE" if n.kind == "wood" else "ENV-ROCK")
	var scale_class:float={"small":0.72,"medium":0.86,"large":1.0}.get(n.get("size","large"),1.0)
	var width:float=(200.0 if n.kind=="wood" else 125.0)*scale_class
	icon.scale = Vector2.ONE*width/icon.texture.get_width()
	icon.position.y = -icon.texture.get_height()*icon.scale.y*0.5
	if n.kind=="stone":icon.material=EnvironmentProp.stone_surface()
	root.add_child(icon)
	var indicator:=ResourceIndicator.new();indicator.kind=str(n.kind);indicator.z_index=10
	root.add_child(indicator)
	art_nodes[n.id]=root
	resource_labels[n.id]=indicator
	_indicator_zoom=-1.0
	_shown_claims.clear()
	rect_body(Rect2(root.position-Vector2(28,24),Vector2(56,24)))
	var resource_body:=get_child(get_child_count()-1)
	resource_body.name="ResourceCollision";resource_body.reparent(root)

# SceneTree.physics_frame also fires while the village is disabled for a hunt.
# Run once on the world's first active physics tick with an attached player.
func _physics_process(_delta:float)->void:
	if not is_instance_valid(player) or not PhysicsServer2D.body_get_space(player.get_rid()).is_valid():return
	set_physics_process(false)
	restore_clear_position()

func restore_clear_position() -> void:
	# The artwork changed the shoreline. Preserve progress, but never strand an old
	# save on the inaccessible northern bank.
	if not VillageBounds.rect_for_level(model.chief_level()).grow(-24).has_point(player.position):player.position=DemoConfig.point(DemoConfig.get_data().spawn)
	if not player.test_move(player.transform,Vector2.ZERO,null,0.08,true): return
	var original := player.position
	for radius in [48,96,160,240,360]:
		for i in 16:
			var candidate: Vector2 = original+Vector2.from_angle(i*TAU/16)*float(radius)
			if not VillageBounds.rect_for_level(model.chief_level()).grow(-24).has_point(candidate): continue
			var at := player.transform
			at.origin = candidate
			if not player.test_move(at,Vector2.ZERO,null,0.08,true):
				player.position = candidate
				return

func prop(key: String, at: Vector2, width: float, footprint: Vector2, node_name: String) -> EnvironmentProp:
	var p := EnvironmentProp.new()
	p.name = node_name
	p.position = at
	p.configure(key,width,footprint,at.x*0.017+at.y*0.023)
	add_child(p)
	environment_props.append(p)
	return p

func shore_point(t: float) -> Vector2:
	var index := clampi(int(t*(SHORE.size()-1)),0,SHORE.size()-2)
	return SHORE[index].lerp(SHORE[index+1],clampf(t*(SHORE.size()-1)-index,0,1))

func set_environment_effects(enabled: bool) -> void:
	effects_enabled = enabled
	water.material.set_shader_parameter("animated",enabled)
	for p in environment_props: p.set_effects_enabled(enabled)
	for animal in animals: animal.effects_enabled = enabled

func rect_body(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func polygon_body(points: PackedVector2Array) -> void:
	var body := StaticBody2D.new()
	body.name = "RiverBank"
	var collision := CollisionPolygon2D.new()
	collision.polygon = points
	body.add_child(collision)
	add_child(body)

# State changes include deliveries and rewards. Keep explicit refreshes unconditional
# for scene setup and restoration, but do not rebuild all props for an inventory tick.
var _structures:Array=[]
var _depletion:Dictionary={}
var _assignments:Array=[]

func refresh(force:=true) -> void:
	refresh_boundary()
	var state:=model.state
	var layout:=[model.chief_level(),model.building_position("chief"),model.homes(),
		state.get("facilities",[]),state.get("outposts",[]),state.get("construction_jobs",[]),
		state.get("node_positions",{}),model.visual_chief_level()]
	var rebuild:=force or layout!=_structures
	if rebuild:refresh_chief()
	if rebuild or _depletion!=state.depleted:
		refresh_resources()
		_depletion=state.depleted.duplicate(true)
	if not spread_startup or process_mode!=Node.PROCESS_MODE_DISABLED:refresh_residents()
	var assignments:=[state.get("resident_jobs",{}),ResidentAdmission.ids(state)]
	if rebuild:
		_structures=layout.duplicate(true)
		_refresh_structures(layout[2])
	elif assignments!=_assignments:
		for indicator in find_children("UnassignedBuildingIndicator","",true,false):
			indicator.refresh()
	if rebuild or assignments!=_assignments:_assignments=assignments.duplicate(true)
	if not rebuild and not show_candidates and selected_site<0:return
	_refresh_sites()

func _refresh_structures(saved_homes:Array)->void:
	while homes.size()<saved_homes.size():
		var hut:=prop("hut",Vector2.ZERO,230,Vector2.ZERO,"QuestHome"+str(homes.size()))
		homes.append(hut)
	for i in homes.size():
		homes[i].visible=i<saved_homes.size()
		if i>=saved_homes.size():
			var old_body:=get_node_or_null("HomeCollision"+str(i))
			if old_body:remove_child(old_body);old_body.queue_free()
			continue
		homes[i].position=model.home_position(i)
		homes[i].set_hut_style(int(saved_homes[i].style))
		var level:=int(saved_homes[i].get("level",1))
		BuildingVisuals.apply(homes[i].sprite,"home",level,230)
		homes[i].sprite.position.y-=homes[i].depth_visual.position.y
		if not has_node("HomeCollision"+str(i)):
			var body := StaticBody2D.new()
			body.name = "HomeCollision"+str(i)
			body.position = homes[i].position
			var collision := CollisionShape2D.new()
			var shape := ConvexPolygonShape2D.new()
			shape.points = EnvironmentProp.hut_footprint(230)
			collision.shape = shape
			body.add_child(collision)
			add_child(body)
		get_node("HomeCollision"+str(i)).position=homes[i].position
	refresh_outposts()
	refresh_facilities()
	terrain_art.refresh_settlement(model)
	if regional313 and (model.visual_chief_level()<5 or model.era_phase()=="wave" or (is_instance_valid(dawn) and (dawn.waiting or is_instance_valid(dawn.opening)))):regional313.buildings(self)
	if model.visual_chief_level()>=5:
		if not is_instance_valid(dawn):
			dawn=preload("res://scripts/dawn210/village.gd").new()
			add_child(dawn)
		dawn.refresh()
	update_ground_look()

func _refresh_sites()->void:
	if selected_site>=0 and not model.site_free(selected_site):selected_site=-1
	if selected_site>=0:site.position=DemoConfig.BUILD_SITES[selected_site]
	elif model.built_count()<DemoConfig.MAX_RESIDENT_HOMES:
		for id in DemoConfig.BUILD_SITES.size():
			if model.site_free(id):site.position=DemoConfig.BUILD_SITES[id];break
	queue_redraw()

func exhausted(n: Dictionary) -> bool:
	return model.state.depleted.get(n.id,0) >= n.charges

# Positions and tier determine the layout. Depletion and reservations remain live.
var _layout_level := -1
var _layout_positions:Dictionary={}
var _layout_nodes:Array=[]
var _resource_by_id:Dictionary={}
var _shown_claims:Dictionary={}
var _indicator_zoom:=-1.0
func resource_layout_view()->Array:
	var level:=model.chief_level()
	var positions:Dictionary=model.state.get("node_positions",{})
	if level!=_layout_level or positions!=_layout_positions:
		_layout_nodes=model.nodes()
		_resource_by_id.clear()
		for node in _layout_nodes:_resource_by_id[node.id]=node
		_layout_level=level
		_layout_positions=positions.duplicate(true)
	return _layout_nodes

func gather_target(id:String)->Dictionary:
	resource_layout_view()
	return _resource_by_id.get(id,{})

func in_gather_range(node:Dictionary)->bool:
	var radius:=float(DemoConfig.get_data().interact_radius)
	return not node.is_empty() and player.position.distance_squared_to(DemoConfig.point(node.position))<=radius*radius

func nearest() -> Dictionary:
	return _nearest_view().duplicate(true)

func _nearest_view() -> Dictionary:
	var result := {}
	var radius := float(DemoConfig.get_data().interact_radius)
	var distance := radius*radius
	for n in resource_layout_view():
		var d := player.position.distance_squared_to(DemoConfig.point(n.position))
		if d <= distance and model.can_gather_active_node(n,"hero"):
			distance = d
			result = n
	return result

func near_site() -> bool:
	return selected_site>=0 and model.built_count()<DemoConfig.MAX_RESIDENT_HOMES and player.position.distance_to(site.position) < 150 and player.position.y >= site.position.y and model.site_free(selected_site)

func interaction_at(screen_point:Vector2)->bool:
	var at:=get_global_transform_with_canvas().affine_inverse()*screen_point
	if visitor_hit(at):return true
	for n in model.nodes():
		if resource_hit(n,at):return true
	if site_at(at)>=0:return true
	for i in model.built_count():
		if model.reward_pending(i) and reward_hit(i,at):return true
	return false

func visitor_hit(at:Vector2,over_building:bool=false)->bool:
	if not model.family_available():return false
	for visitor in visitors:
		if not visitor.visible:continue
		var bounds:=visitor_bounds(visitor)
		# Keep the generous target on empty ground, but not over a roof.
		if over_building:bounds=bounds.grow_individual(-10,-22,-10,-4)
		if bounds.has_point(at):return true
	return false

func visitor_bounds(visitor:Node2D)->Rect2:
	return Rect2(visitor.position-Vector2(31,124),Vector2(62,128))

func resource_hit(n:Dictionary,at:Vector2)->bool:
	if exhausted(n):return false
	var root:Node2D=art_nodes[n.id]
	var image:Sprite2D=root.get_child(0)
	return image.get_rect().has_point(image.transform.affine_inverse()*(at-root.position))

func reward_marker_rect(index:int)->Rect2:
	var image:Sprite2D=homes[index].sprite
	var roof_local:=reward_roof_bounds.position+Vector2(reward_roof_bounds.size.x*.5,0)-image.texture.get_size()*.5
	var roof:=to_local(image.to_global(roof_local))
	# Tail tip stays three logical world pixels above the visible roof, including scaling.
	return Rect2(roof-Vector2(36,70),Vector2(72,67))

func reward_hit(index:int,at:Vector2)->bool:
	return reward_marker_rect(index).grow(10).has_point(at) or Rect2(homes[index].position-Vector2(150,245),Vector2(300,260)).has_point(at)

func _process(delta: float) -> void:
	if not is_instance_valid(player): return
	for animal in animals: animal.presentation_paused = simulation_paused
	if not simulation_paused:
		resident_social_timer -= delta
		if resident_social_timer <= 0.0:
			resident_social_timer = resident_social_rng.randf_range(6.0, 12.0)
			start_resident_conversation()
	# Indicators inherit the resource parent's visibility. Only zoom and claims change their art.
	var zoom:=player.camera.zoom.x
	if zoom!=_indicator_zoom:
		_indicator_zoom=zoom
		for indicator:ResourceIndicator in resource_labels.values():indicator.update_zoom(zoom)
	if _shown_claims!=model.gather_claims:
		_shown_claims=model.gather_claims.duplicate()
		var reserved_targets:Dictionary={}
		for owner in _shown_claims:
			if model.gather_actor(owner)!="hero":reserved_targets[_shown_claims[owner]]=true
		for key in resource_labels:
			var indicator:ResourceIndicator=resource_labels[key]
			var reserved:=reserved_targets.has(key)
			if indicator.reserved_by_other!=reserved:
				indicator.reserved_by_other=reserved
				art_nodes[key].get_child(0).self_modulate=Color(.86,.88,.94,.86) if reserved else Color.WHITE

func _draw() -> void:
	if not is_instance_valid(player): return
	if show_candidates:
		for id in DemoConfig.BUILD_SITES.size():
			if not model.site_free(id):continue
			draw_site(DemoConfig.BUILD_SITES[id],id==selected_site)

func draw_rewards()->void:
	for i in model.built_count():
		if model.reward_pending(i):
			var rect:=reward_marker_rect(i)
			var body:=Rect2(rect.position,Vector2(rect.size.x,rect.size.y-8))
			reward_markers.draw_style_box(reward_bubble,body)
			var tip:=Vector2(rect.get_center().x,rect.end.y)
			var tail:=PackedVector2Array([tip+Vector2(-7,-9),tip,tip+Vector2(7,-9)])
			reward_markers.draw_colored_polygon(tail,reward_bubble.bg_color)
			reward_markers.draw_polyline(tail,reward_bubble.border_color,2,true)
			reward_markers.draw_texture_rect(AssetCatalog.texture("UI-SEED"),Rect2(body.position+Vector2(10,5),Vector2(52,48)),false)

func site_plot(id:int)->PackedVector2Array:
	if model.fixed_plots():return VillageLayout.corners("hut",DemoConfig.BUILD_SITES[id])
	return VillageLayout.plot_polygon(id)

func draw_site(at:Vector2,chosen:bool)->void:
	var id:=DemoConfig.BUILD_SITES.find(at)
	if id<0:return
	var p:=site_plot(id);var ring:=p.duplicate();ring.append(p[0])
	draw_colored_polygon(p,Color(.83,.66,.30,.15 if chosen else .045))
	draw_polyline(ring,Color(.96,.84,.54,.8 if chosen else .3),2,true)
	for i in 4:
		var post:=p[i];var next:=p[(i+1)%4]
		draw_polyline(PackedVector2Array([post-Vector2(0,16),post.lerp(next,.5)-Vector2(0,9),next-Vector2(0,16)]),Color(.65,.48,.26,.65),2,true)
		draw_line(post,post-Vector2(0,24),Color("88623c"),6,true)
		draw_line(post-Vector2(1,1),post-Vector2(1,24),Color("d6b777"),2,true)

func site_at(at:Vector2)->int:
	for id in DemoConfig.BUILD_SITES.size():
		if model.site_free(id) and Geometry2D.is_point_in_polygon(at,site_plot(id)):return id
	return -1

func site_available(id:int)->bool:
	if not model.site_free(id):return false
	var at:Vector2=DemoConfig.BUILD_SITES[id]
	for animal in animals:
		if Geometry2D.is_point_in_polygon(animal.position,site_plot(id)):return false
	var query:=PhysicsShapeQueryParameters2D.new();var shape:=ConvexPolygonShape2D.new()
	shape.points=site_plot(id);query.shape=shape;query.transform=Transform2D.IDENTITY;query.margin=8
	query.exclude=[player.get_rid()]
	if not get_world_2d().direct_space_state.intersect_shape(query,1).is_empty():return false
	return true

func select_site(id:int)->bool:
	if not site_available(id):return false
	selected_site=id;site.position=DemoConfig.BUILD_SITES[id];queue_redraw();return true

func clear_site()->void:
	selected_site=-1;queue_redraw()

func gather_stand(target: Vector2, resource_kind: String="wood", from_front:=false) -> Vector2:
	# Keep the short contact stance clear of huts and scenery, without teleporting.
	var side: float=-1.0 if player.position.x<=target.x else 1.0
	var reach:=47.0 if resource_kind=="stone" else 53.0
	var offsets:=[side*reach,-side*reach]
	if from_front:
		var distance:=99. if resource_kind=="wood" else 94.
		offsets=[side*distance,-side*distance,side*reach,-side*reach]
	for x in offsets:
		for y in ([16,24,32] if resource_kind=="stone" else ([10,8,0,-8] if from_front else [-8,0,8])):
			var candidate:=target+Vector2(x,y)
			var at:=player.transform;at.origin=candidate
			if not player.test_move(at,Vector2.ZERO,null,0.08,true):return candidate
	return Vector2.INF

func refresh_outposts()->void:
	var wanted:Array[String]=[]
	for entry in model.outposts():
		var node_name:String="Outpost_"+str(entry.uid)
		wanted.append(node_name)
		var texture:=BuildingWorkflow.approved_texture("BLD-OUTPOST-L%d"%int(entry.get("level",1)))
		if texture==null:continue
		var body:=get_node_or_null(node_name) as StaticBody2D
		if body==null:
			body=StaticBody2D.new();body.name=node_name;body.visibility_layer=2
			var image:=Sprite2D.new();image.visibility_layer=2
			image.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;body.add_child(image)
			add_building_collision(body,230)
			add_child(body)
		body.position=model.building_position("outpost:"+str(entry.uid))
		BuildingVisuals.apply(body.get_child(0),"outpost",int(entry.get("level",1)),230)
		refresh_unassigned_indicator(body,body.get_child(0),"outpost:"+str(entry.uid))
	remove_stale_buildings("Outpost_",wanted)

func refresh_facilities()->void:
	var wanted:Array[String]=[]
	for entry in model.facilities():
		var node_name:String="Facility_"+str(entry.uid)
		wanted.append(node_name)
		var kind:=str(entry.kind)
		var level:=int(entry.get("level",1))
		var body:=get_node_or_null(node_name) as StaticBody2D
		# A settled Gojoseon farm already has its final sprite. On relocation or a
		# neighbouring build, don't decode the legacy plot just to replace it again.
		var keep_plot:bool=kind=="farm" and body!=null and model.visual_chief_level()>=5 \
			and is_instance_valid(dawn) and not dawn.waiting and not is_instance_valid(dawn.opening) \
			and body.get_child(0).get_meta("building_visual_level",0)==level
		var texture:Texture2D=body.get_child(0).texture if keep_plot else BuildingVisuals.texture(kind,level)
		if texture==null:continue
		if body==null:
			body=StaticBody2D.new();body.name=node_name;body.visibility_layer=2
			var image:=Sprite2D.new();image.visibility_layer=2
			image.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;body.add_child(image)
			add_building_collision(body,230)
			add_child(body)
		body.position=model.building_position(kind+":"+str(entry.uid))
		var sprite:=body.get_child(0) as Sprite2D
		if not keep_plot:BuildingVisuals.apply(sprite,kind,level,230)
		if kind=="farm" and not body.has_node("TemporaryCropVisual"):body.add_child(FarmPlotVisual.new(model,kind+":"+str(entry.uid)))
		var life:=body.get_node_or_null("BuildingLifeEffects")
		if life==null:
			life=BuildingLifeEffects.new(sprite,kind,level);body.add_child(life)
		life.level=level
		life.visible=not entry.has("upgrade")
		if kind=="hearth":sprite.material=BuildingVisuals.surface97(BuildingVisuals.art_index(kind,level))
		refresh_unassigned_indicator(body,sprite,kind+":"+str(entry.uid))
	remove_stale_buildings("Facility_",wanted)

func refresh_unassigned_indicator(body:Node2D,sprite:Sprite2D,key:String)->void:
	if not ResidentJobs.BUILDING_JOBS.has(key.get_slice(":",0)):return
	var indicator:=body.get_node_or_null("UnassignedBuildingIndicator") as UnassignedBuildingIndicator
	if indicator==null:
		indicator=UnassignedBuildingIndicator.new(model,key,sprite);body.add_child(indicator)
	indicator.refresh()

func add_building_collision(body:StaticBody2D,width:float)->void:
	var collision:=CollisionShape2D.new();var shape:=ConvexPolygonShape2D.new()
	shape.points=EnvironmentProp.hut_footprint(width);collision.shape=shape;body.add_child(collision)

func remove_stale_buildings(prefix:String,wanted:Array[String])->void:
	for child in get_children():
		if str(child.name).begins_with(prefix) and not str(child.name) in wanted:
			remove_child(child);child.queue_free()

func local_buildings()->bool:
	return regional313!=null and regional313.id!=1 and model.visual_chief_level()<5

func site_texture(kind:String,level:int=1)->Texture2D:
	if local_buildings():return regional313.region_texture(kind,level)
	return BuildingVisuals.texture(kind,level,model.visual_chief_level()>=5)

func site_rect(kind:String,level:int=1,width:float=230.)->Rect2:
	if local_buildings():return regional313.region_rect(kind,level,width)
	return BuildingVisuals.display_rect(kind,level,width,model.visual_chief_level()>=5)

func apply_site(sprite:Sprite2D,kind:String,level:int=1)->void:
	BuildingVisuals.apply(sprite,kind,level,340 if kind=="chief" else 230)
	if local_buildings():regional313.local_art(sprite,kind,level)

func building_sprite(key:String)->Sprite2D:
	if key=="chief":return get_node("ExistingHut").sprite if model.chief_level()>0 else null
	var found:=model.lookup_building(key)
	if found.is_empty():return null
	if found.collection=="homes":
		var index:=int(found.index)
		return homes[index].sprite if index>=0 and index<homes.size() else null
	var prefix:="Outpost_" if found.collection=="outposts" else "Facility_"
	var body:=get_node_or_null(prefix+str(found.data.uid))
	return body.get_child(0) as Sprite2D if body!=null else null

func completed_building_positions()->Array:
	var result:Array=[]
	if model.chief_level()>0:result.append(model.building_position("chief"))
	for i in model.built_count():result.append(model.home_position(i))
	for i in model.outposts().size():result.append(model.outpost_position(i))
	for entry in model.state.get("facilities",[]):result.append(model.entry_position(entry))
	return result

func placement_requirement(kind:String,at:Vector2,ignore_key:String="")->String:
	var reason:=model.placement_requirement(kind,at,ignore_key)
	if not reason.is_empty():return reason
	if not at.is_finite():return "마을 안의 위치를 선택해 주세요"
	var width:=340.0 if kind=="chief" else 230.0
	var points:=EnvironmentProp.hut_footprint(width)
	if model.fixed_plots():
		var trail=dawn.trail if is_instance_valid(dawn) and not dawn.waiting else get_node("VillageLayout").road_layer
		if is_instance_valid(trail) and trail.has_method("crosses") and trail.crosses(VillageLayout.corners(kind,at),ignore_key):return "길을 비워 주세요"
	elif is_instance_valid(dawn):
		var rect:=VillageLayout.foundation_rect(8 if kind=="chief" else 4)
		var center:=rect.get_center()
		points=PackedVector2Array([Vector2(0,rect.position.y),Vector2(rect.end.x,center.y),Vector2(0,rect.end.y),Vector2(rect.position.x,center.y)])
	for point in points:
		if not playable_rect().grow(-24).has_point(at+point):return "마을 경계 안에 지어 주세요"
	var query:=PhysicsShapeQueryParameters2D.new();var shape:=ConvexPolygonShape2D.new()
	shape.points=points;query.shape=shape;query.transform=Transform2D(0,at);query.margin=12
	var excluded:Array[RID]=[]
	if not ignore_key.is_empty():
		var found:=model.lookup_building(ignore_key)
		if not found.is_empty():
			var body:CollisionObject2D
			if ignore_key=="chief":body=get_node("ExistingHut/Footprint")
			elif found.collection=="homes":body=get_node_or_null("HomeCollision"+str(found.index))
			else:body=get_node_or_null(("Outpost_" if found.collection=="outposts" else "Facility_")+str(found.data.uid))
			if body!=null:excluded.append(body.get_rid())
	if kind=="chief" and ignore_key.is_empty() and model.chief_level()==0 and Geometry2D.is_point_in_polygon(player.position,VillageLayout.corners(kind,at)):
		excluded.append(player.get_rid())
	for animal in animals:
		if is_instance_valid(animal.footprint_body):excluded.append(animal.footprint_body.get_rid())
	query.exclude=excluded
	if not get_world_2d().direct_space_state.intersect_shape(query,1).is_empty():return "건물·자원·주민과 겹치지 않는 곳을 선택해 주세요"
	return ""

func evacuate_animals(at:Vector2,kind:String)->void:
	var width:=340.0 if kind=="chief" else 230.0
	for animal in animals:
		if ((animal.position-at)/Vector2(width*.65,width*.4)).length()>1.0:continue
		var relocated:=false
		for radius in [width, width*1.5, width*2.0, width*3.0, 1200.0]:
			for i in 32:
				var candidate:Vector2=at+Vector2.from_angle(i*TAU/32.0)*radius
				if animal.safe_ground(candidate):
					animal.position=candidate;animal.home_position=candidate;animal.destination=candidate;animal.resting=1.0
					relocated=true;break
			if relocated:break

func refresh_boundary()->void:
	if boundary_level==model.chief_level() and boundary_debug==model.debug_show_boundary:return
	var from_level := boundary_level
	boundary_level=model.chief_level();boundary_debug=model.debug_show_boundary
	if is_instance_valid(player) and is_instance_valid(player.camera):
		player.fit_camera_limits()
	for child in boundary_root.get_children():
		boundary_root.remove_child(child);child.queue_free()
	var polygon:=VillageBounds.polygon_for_level(boundary_level)
	var bounds:=VillageBounds.rect_for_level(boundary_level)
	if from_level != boundary_level or visual_boundary.size.is_zero_approx():
		animate_boundary(bounds,boundary_level,from_level)
	for i in polygon.size():
		var boundary:=StaticBody2D.new();boundary.name="VillageBoundary"
		var edge:=CollisionShape2D.new();var segment:=SegmentShape2D.new()
		segment.a=polygon[i];segment.b=polygon[(i+1)%polygon.size()]
		edge.shape=segment;boundary.add_child(edge);boundary_root.add_child(boundary)
	var outline:=Line2D.new();outline.name="UnlockedPerimeter";outline.points=polygon;outline.closed=true
	outline.width=3;outline.default_color=Color("ed514b");outline.z_index=-14
	outline.visible=boundary_debug;boundary_root.add_child(outline)

func animate_boundary(bounds: Rect2, level: int, from_level: int) -> void:
	if boundary_pulse and boundary_pulse.is_valid(): boundary_pulse.kill()
	boundary_resource_hold = from_level if from_level >= 1 and level > from_level else -1
	if boundary_resource_hold < 0:
		apply_boundary_visual(bounds,level,-1)
		return
	var start := visual_boundary
	boundary_pulse = create_tween()
	boundary_pulse.tween_method(func(t: float):
		var interpolated := Rect2(start.position.lerp(bounds.position,t),start.size.lerp(bounds.size,t))
		apply_boundary_visual(interpolated,level,from_level,sin(t*PI))
		if t >= .72 and boundary_resource_hold >= 1:
			boundary_resource_hold = -1
			refresh_resources()
	,0.0,1.0,1.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	boundary_pulse.tween_callback(func():
		boundary_resource_hold = -1
		apply_boundary_visual(bounds,level,-1)
		refresh_resources()
	)

func apply_boundary_visual(bounds: Rect2, level: int, from_level: int, reveal_strength := 0.0) -> void:
	visual_boundary = bounds
	var material := boundary_fog.material as ShaderMaterial
	material.set_shader_parameter("boundary",Vector4(bounds.position.x,bounds.position.y,bounds.end.x,bounds.end.y))
	material.set_shader_parameter("reveal_strength",maxf(0.0,reveal_strength))
	terrain_art.update_edge_decorations(level,bounds,from_level)
	boundary_fog.queue_redraw()

func draw_boundary_fog()->void:
	boundary_fog.draw_rect(terrain_art.world_bounds.grow(12000),Color.WHITE)

func playable_rect()->Rect2:
	return VillageBounds.rect_for_level(model.chief_level())

func village_art_bounds() -> Rect2:
	return terrain_art.world_bounds

func refresh_chief()->void:
	var chief:=get_node("ExistingHut") as EnvironmentProp
	var exists:=model.chief_level()>0
	chief.visible=exists
	if exists:
		chief.position=model.building_position("chief")
		BuildingVisuals.apply(chief.sprite,"chief",mini(4,model.chief_level()),340)
		chief.sprite.position.y-=chief.depth_visual.position.y
	var level := model.chief_level()
	var body:=chief.get_node("Footprint") as StaticBody2D
	body.collision_layer=1 if exists else 0
	body.collision_mask=1 if exists else 0
	body.get_child(0).set_deferred("disabled",not exists)

func refresh_resources()->void:
	_refresh_resource_art()
	if regional313:regional313.resources(self)

func _refresh_resource_art()->void:
	var active:Array[String]=[]
	var reveal_index:=0
	for n in model.nodes():
		if boundary_resource_hold >= 1 and int(n.get("edge_level",0)) > boundary_resource_hold: continue
		active.append(str(n.id))
		var created:=not art_nodes.has(n.id)
		if created:add_resource_art(n)
		var node:=art_nodes[n.id] as Node2D
		var was_active:=bool(node.get_meta("resource_active",false))
		var alive:=not exhausted(n)
		node.position=DemoConfig.point(n.position)
		node.set_meta("resource_active",alive)
		# Harvestability and collision change immediately, independent of the fade.
		var body:=node.get_node("ResourceCollision") as StaticBody2D
		body.collision_layer=1 if alive else 0
		body.collision_mask=1 if alive else 0
		body.get_child(0).set_deferred("disabled",not alive)
		if alive and (not was_active or created):
			resource_transition(str(n.id),true,float(reveal_index)*.10 if resources_initialized else 0.0,resources_initialized)
			reveal_index+=1
		elif not alive and was_active:resource_transition(str(n.id),false)
		elif not alive and not was_active and not resource_tweens.has(n.id):node.hide()
		resource_labels[n.id].update_amount(float(n.charges)-float(model.state.depleted.get(n.id,0)),float(n.charges))
	for id in art_nodes:
		if str(id) in active:continue
		var node:=art_nodes[id] as Node2D
		node.hide();node.set_meta("resource_active",false)
		var body:=node.get_node("ResourceCollision") as StaticBody2D
		body.collision_layer=0;body.collision_mask=0
		body.get_child(0).set_deferred("disabled",true)
	resources_initialized=true

func resource_transition(id:String,reveal:bool,delay:float=0.0,animate:bool=true)->void:
	if resource_tweens.has(id):
		var old:=resource_tweens[id] as Tween
		if old!=null:old.kill()
		resource_tweens.erase(id)
	var node:=art_nodes[id] as Node2D
	if not animate:
		node.visible=reveal;node.modulate=Color.WHITE;return
	node.show()
	var tween:=create_tween();resource_tweens[id]=tween
	if reveal:
		node.modulate=Color(1,1,1,0)
		if delay>0:tween.tween_interval(delay)
		tween.tween_property(node,"modulate:a",1.0,.55).set_trans(Tween.TRANS_SINE)
	else:
		tween.tween_property(node,"modulate:a",.22,.12)
		tween.tween_property(node,"modulate:a",.85,.12)
		tween.tween_property(node,"modulate:a",.18,.12)
		tween.tween_property(node,"modulate:a",.7,.12)
		tween.tween_property(node,"modulate:a",0.0,.32)
		tween.tween_callback(node.hide)
	tween.tween_callback(func():resource_tweens.erase(id))

func cheer_idle_residents() -> void:
	for resident in residents:
		resident.play_idle_gesture("cheer")

func start_resident_conversation() -> void:
	var waiting: Array[TrialResident] = []
	for resident in residents:
		if resident.neighbor_cooldown<=0. and resident.gesture.is_empty() and resident.can_idle_gesture():
			waiting.append(resident)
	if waiting.size() < 2:
		return
	var start := resident_social_rng.randi_range(0, waiting.size() - 1)
	for offset in waiting.size():
		var speaker := waiting[(start + offset) % waiting.size()]
		for partner in waiting:
			var distance:=speaker.position.distance_squared_to(partner.position)
			if partner==speaker or distance<44.*44. or distance>150.*150.:continue
			if speaker.test_move(speaker.transform,partner.position-speaker.position):
				continue
			speaker.play_idle_gesture("speak", partner)
			partner.play_idle_gesture("listen", speaker)
			partner.rest_time = maxf(partner.rest_time, speaker.rest_time)
			speaker.rest_time = partner.rest_time
			speaker.reply_pending=true
			return

func refresh_residents()->void:
	var roster:=ResidentAdmission.ids(model.state)
	for actor in residents.duplicate():
		if not actor.resident_id in roster:
			residents.erase(actor);remove_child(actor);actor.queue_free()
	for id in roster:
		var present:=false
		for actor in residents:
			if actor.resident_id==id:present=true;break
		if present:continue
		var index:=int(str(id).trim_prefix("resident-"))
		var resident:=TrialResident.new();resident.variant="female" if index%2==0 else "sturdy_male"
		resident.resident_id=id;resident.name="Resident_%d"%index
		resident.position=resident_spawn_position(index);add_child(resident);residents.append(resident)
	var visiting:=model.family_visitor_count() if model.family_available() else 0
	while visitors.size()>visiting:
		var visitor:TrialResident=visitors.pop_back()
		if animating_family_join:
			var sparkle:=visitor.create_tween()
			for flash in 3:
				sparkle.tween_property(visitor,"modulate",Color(1.65,1.45,1.0,1.0),.18)
				sparkle.tween_property(visitor,"modulate",Color.WHITE,.22)
			sparkle.tween_property(visitor,"modulate:a",0.0,.8)
			sparkle.tween_callback(visitor.queue_free)
		else:
			remove_child(visitor)
			visitor.queue_free()
	while visitors.size()<visiting:
		var index:=visitors.size()
		var visitor:=TrialResident.new();visitor.variant="female" if index%2==0 else "sturdy_male"
		visitor.resident_id="visitor-%d"%index;visitor.name="Visitor_%d"%index
		visitor.position=Vector2(1570+index*40,920-index%2*30);add_child(visitor)
		visitor.collision_layer=0;visitor.collision_mask=0;visitor.set_physics_process(false);visitors.append(visitor)

func resident_spawn_position(index:int,actor:TrialResident=null)->Vector2:
	var center:=model.home_position(index%model.built_count()) if model.built_count()>0 else DemoConfig.point(model.state.position)
	for radius in [100.0,150.0,210.0,280.0]:
		for step in 16:
			var at:Vector2=center+Vector2.from_angle((step+index)*TAU/16.0)*radius
			var body:CharacterBody2D=actor if actor else player
			var pose:=body.transform;pose.origin=at
			if not playable_rect().grow(-32).has_point(at) or not VillageLayout.ground_ok(at) or body.test_move(pose,Vector2.ZERO,null,.08,true):continue
			var occupied:=false
			for other in residents:
				if other!=actor and other.position.distance_to(at)<TrialResident.IDLE_SPACING:
					occupied=true;break
			if not occupied:return at
	return actor.position if actor else DemoConfig.point(model.state.position)

# Lab only. Never mutate plots, elevations, path graph, camera, or save data.
func update_ground_look()->void:
	if not is_instance_valid(ground_nature) or not is_instance_valid(terrain_art):return
	var advanced:=is_instance_valid(dawn) and model.visual_chief_level()>=5
	var settled:bool=advanced and not dawn.waiting and not is_instance_valid(dawn.opening)
	terrain_art.material=clay_material if clay_enabled else null
	if "settlement" in terrain_art:terrain_art.get("settlement").visible=not clay_enabled
	if not advanced or not is_instance_valid(dawn.opening):
		terrain_art.self_modulate=Color.WHITE if clay_enabled or not settled else Color(.56,.81,.95)
	var layout=get_node_or_null("VillageLayout")
	var trail=dawn.trail if advanced else (layout.road_layer if layout else null)
	if is_instance_valid(trail) and trail.has_method("select_ground"):
		trail.select_ground(clay_enabled)
	ground_nature.visible=clay_enabled
	if clay_enabled and is_inside_tree() and is_instance_valid(water):
		# A route worker will refresh both masks and foliage once, in the same frame.
		var pending:bool=dawn.task>=0 if advanced else (layout!=null and layout.bake_id>=0)
		if not pending or not is_instance_valid(trail):
			ground_nature.rebuild(trail,dawn.seats if advanced else [])
