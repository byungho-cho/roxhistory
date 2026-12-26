class_name BuildingUpgradeSigns
extends Control

const ART:=preload("res://assets/ui/village-guidance/RoxHistory_Upgrade_Wooden_Sign_v1.png")
const WORLD_ART:=preload("res://scripts/world_hud_art.gd")
const HIT_SIZE:=Vector2(44,44)
var app:Node
var signs:Dictionary={}
var dirty:=true
# Keep world anchors only until the next model change. Projection and HUD
# obstruction checks still follow pan, zoom and screen insets on every frame.
var anchors:Dictionary={}
var targets:Dictionary={}
var suppressed:=""
var fades:Dictionary={}

# A continuous fade on the village side of the world-map threshold.
static func detail_amount(zoom:float)->float:
	return smoothstep(.64,.78,zoom)

func suppress(key:String)->void:
	if suppressed==key:return
	var previous:=suppressed;suppressed=key;dirty=true
	if signs.has(key):
		var marker:Control=signs[key]
		marker.hide();marker.set_meta("restoring",false)
		if fades.has(key) and fades[key].is_valid():fades[key].kill()
	if signs.has(previous) and previous!=key:
		var marker:Control=signs[previous]
		marker.modulate.a=0.;marker.set_meta("restoring",true)
		var tween:=marker.create_tween();fades[previous]=tween
		tween.tween_property(marker,"modulate:a",1.,.4)
		tween.tween_callback(marker.set_meta.bind("restoring",false))

func _init(owner:Node)->void:
	app=owner
	name="BuildingUpgradeSigns"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	z_index=19

func _ready()->void:
	app.model.changed.connect(func():dirty=true)

func refresh()->void:
	dirty=false
	anchors.clear()
	targets.clear()
	var keys:=OwnedBuildingUpgrades.keys(app.model)
	if app.model.chief_level()>0:keys.append("chief")
	var eligible: Array[String] = []
	var guided:bool=FirstQuests.on_path(app.model.state) and not app.review_all_menus
	var step:=FirstQuests.current(app.model.state) if guided else -1
	for key in keys:
		if guided and (step!=5 or key!="chief"):continue
		var reason: String = app.building_workflow.upgrade_block_reason(app.model.chief_level()+1) if key=="chief" else app.building_workflow.owned_upgrade_reason(key)
		if reason.is_empty():eligible.append(key)
	for key in signs.keys():
		if key not in eligible:
			if fades.has(key):
				if fades[key].is_valid():fades[key].kill()
				fades.erase(key)
			signs[key].hide()
			signs[key].queue_free()
			signs.erase(key)
	for key in eligible:
		var record:Dictionary=app.model.lookup_building(key)
		anchors[key]=lot_anchor(record.position,record.kind)
		targets[key]=app.world.building_sprite(key)
		if signs.has(key):continue
		var marker := Control.new()
		marker.set_meta("kind",record.kind)
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(marker)
		var world_art := WORLD_ART.new()
		world_art.bind(marker,app.world)
		app.picture(world_art,ART,Rect2(2,2,40,40))
		marker.set_meta("world_art",world_art)
		signs[key] = marker

func hit_key(screen_point: Vector2) -> String:
	if not is_visible_in_tree() or app.choosing_plot:return ""
	var result := ""
	var frontmost := -INF
	for key in signs:
		var marker: Control = signs[key]
		var bounds := marker.get_global_rect()
		if key==suppressed or (marker.get_meta("world_art") as Node2D).modulate.a<.3 or marker.get_meta("restoring",false) or not marker.is_visible_in_tree() or not bounds.has_point(screen_point):continue
		if app.resident_panel.hud_occludes(bounds):continue
		var world_art: Node2D = marker.get_meta("world_art")
		if world_art.position.y > frontmost:
			result = key
			frontmost = world_art.position.y
	return result

# Roster and upgrade art must use the same frame's camera, even during a pan.
func lot_anchor(at:Vector2,kind:String)->Vector2:
	var span:=VillageLayout.lot_span(kind) if app.model.fixed_plots() else (6 if kind=="chief" else 4)
	return at+VillageLayout.offset_for(kind)+Vector2(0,16*span-14)

func ground_anchor(key:String,kind:String)->Vector2:
	var at:Vector2=anchors[key] if not dirty and anchors.has(key) else lot_anchor(app.model.building_position(key),kind)
	return app.world.get_global_transform_with_canvas()*at

func art_rect(key:String,kind:String,zoom:float)->Rect2:
	var side:=40.*clampf(zoom,.78,1.6)
	var half_hit:=.5*maxf(HIT_SIZE.x,side+4.)
	var mid:=ground_anchor(key,kind)-Vector2(0,.86*half_hit)
	return Rect2(mid-Vector2.ONE*(side*.5),Vector2.ONE*side)

func _process(_delta:float)->void:
	visible=app.application_active and not app.choosing_plot and not app.world_map_open and not app.map_transition_active and not app.tutorial.active()
	if not visible:return
	if dirty:refresh()
	var screen:=Rect2(Vector2.ZERO,Vector2(app.w,app.h))
	var zoom:float=app.world.player.zoom_factor
	var density:=detail_amount(zoom)
	if density<.08:
		visible=false
		return
	var clarity:=smoothstep(.78,1.24,zoom)
	var obstacles:Array[Rect2]=app.resident_panel.protected_hud_rects()
	var visual_extent:=40.0*clampf(zoom,.78,1.6)
	var hit_extent:=maxf(HIT_SIZE.x,visual_extent+4.0)
	var celebrating:=get_tree().get_nodes_in_group(&"local_finish116")
	for key in signs:
		var marker:Control=signs[key]
		var resting:=false
		for effect in celebrating:
			if effect.get_parent()==app.world and effect.position.distance_squared_to(app.model.building_position(key))<1.:
				resting=true
				break
		if resting or key==suppressed:marker.hide();continue
		var sprite:Sprite2D
		if is_instance_valid(targets.get(key)) and targets[key].is_inside_tree():
			sprite=targets[key]
		else:
			sprite=app.world.building_sprite(key)
			targets[key]=sprite
		if not is_instance_valid(sprite) or not sprite.is_visible_in_tree():
			marker.hide()
			continue
		var kind:String=marker.get_meta("kind")
		var south:=ground_anchor(key,kind)
		if not screen.grow(hit_extent).has_point(south):
			marker.hide()
			continue
		var bounds:=sprite.get_global_transform_with_canvas()*BuildingVisuals.visible_rect(sprite)
		var world_art:Node2D=marker.get_meta("world_art")
		var art:TextureRect=world_art.get_child(0)
		art.size=Vector2.ONE*visual_extent
		art.position=Vector2.ONE*(hit_extent-visual_extent)*.5
		marker.size=Vector2.ONE*hit_extent
		marker.position=south-Vector2(hit_extent*.5,hit_extent*.93)
		var hit_bounds := marker.get_global_rect()
		marker.visible = screen.intersects(bounds) and screen.intersects(hit_bounds) and not app.resident_panel.covered(hit_bounds,obstacles)
		if not marker.visible:continue
		# Art lives under the world, while its controller owns the touch rect.
		var returning:bool=marker.get_meta("restoring",false)
		var tone:=Color(.91,.89,.83,.78).lerp(Color(1.,.99,.95,.97),clarity)
		if returning:tone=tone.lerp(Color(1.19,1.11,1.03,1.),sin(marker.modulate.a*PI))
		tone.a*=density*marker.modulate.a
		world_art.modulate=tone
		# Sort at the ground anchor so the building cannot cover its own sign.
		var sort_anchor := Vector2(marker.position.x,south.y)
		art.position.y += marker.position.y-sort_anchor.y
		world_art.place(app.world,sort_anchor,Vector2.ONE)
