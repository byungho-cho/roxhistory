class_name VillageLayout
extends Node2D
const Yard = preload("res://scripts/village_yard.gd")
# One isometric ground coordinate system for plots, roads and occupancy.
const ORIGIN := Vector2(1130,720)
const AXIS_X := Vector2(32,16)
const AXIS_Y := Vector2(-32,16)
const CHIEF := Vector2(-5,-4)
const PLOTS := [Vector2(2,-4),Vector2(-5,3),Vector2(2,3),Vector2(9,3),Vector2(2,10),Vector2(9,10)]
const PLAYABLE := VillageBounds.PLAYABLE
# Each design square covers two existing ground grid steps per side.
const LOTS := {"chief":4,"hearth":4,"shrine":4,"training":3,"farm":3,"stone_store":3,"wood_store":3,"hut":2,"outpost":2}
static func lot_span(kind:String)->int:
	return 2*int(LOTS[BuildingRules.canonical(kind)])

static func offset_for(kind:String)->Vector2:
	return Vector2(0,12) if kind=="chief" else Vector2.ZERO

static func pad_rect(m:GameState,kind:String,legacy:int)->Rect2:
	if not m.fixed_plots():return foundation_rect(legacy)
	var extent:=Vector2(64,32)*lot_span(kind)
	return Rect2(offset_for(kind)-extent*.5,extent)

static func corners(kind:String,at:Vector2)->PackedVector2Array:
	return polygon(unproject(at+offset_for(kind)),lot_span(kind))

static func overlaps(a:Vector2,kind:String,b:Vector2,other:String)->bool:
	var d:=(a+offset_for(kind)-b-offset_for(other)).abs()
	# One shared gap = two internal grid steps along either isometric axis.
	return d.x+2*d.y<32*(lot_span(kind)+lot_span(other)+4)

static func check_plot(m:GameState,kind:String,at:Vector2,ignore:String)->String:
	var limit:=VillageBounds.rect_for_level(m.chief_level()).grow(-24)
	if not at.is_finite():return "마을 안의 위치를 선택해 주세요"
	var shape:=corners(kind,at)
	for p in shape:
		if not limit.has_point(p) or not ground_ok(p):return "마을 경계 안에 배치해 주세요"
	if not Geometry2D.intersect_polygons(shape,VillageBounds.shoreline(DemoWorld.RIVER_POLYGON)).is_empty():return "물 위에 지을 수 없어요"
	return spacing_error(m,kind,at,ignore)

static func spacing_error(m:GameState,kind:String,at:Vector2,ignore:String)->String:
	var keys:=OwnedBuildingUpgrades.keys(m)
	if m.chief_level()>0:keys.append("chief")
	for key in keys:
		if key==ignore:continue
		var other:=m.lookup_building(key)
		if overlaps(at,kind,other.position,other.kind):return "건물 사이에 한 칸을 비워 주세요"
	for job in m.construction_jobs():
		if str(job.uid)!=ignore and overlaps(at,kind,DemoConfig.point(job.position),str(job.kind)):return "공사 중인 부지와 한 칸을 비워 주세요"
	return ""

var model:GameState
var layout_signature:=""
var move_grid := false
var relocated_road_delay := 0.0
var road_layer: Node2D
var completed_plot_count := 0
static func project(cell:Vector2)->Vector2:return ORIGIN+AXIS_X*cell.x+AXIS_Y*cell.y
static func anchor(cell:Vector2)->Vector2:return project(cell)+Vector2(0,24)
static func unproject(point:Vector2)->Vector2:
	var offset:=point-ORIGIN
	return Vector2(offset.x/64.0+offset.y/32.0,offset.y/32.0-offset.x/64.0)
static func polygon(cell:Vector2,span:int)->PackedVector2Array:
	var h:=span*.5
	return PackedVector2Array([project(cell+Vector2(-h,-h)),project(cell+Vector2(h,-h)),project(cell+Vector2(h,h)),project(cell+Vector2(-h,h))])
static func ground_ok(point:Vector2)->bool:return Geometry2D.is_point_in_polygon(point,PackedVector2Array(PLAYABLE))
static func plot_polygon(id:int)->PackedVector2Array:return polygon(PLOTS[id],4)
func _init(state:GameState)->void:model=state
func _ready()->void:
	name="VillageLayout";z_index=-15;model.changed.connect(rebuild_art);rebuild_art()
	while _grid_rows < 122:
		_build_grid_rows(4)
		if _grid_rows < 122:await get_tree().process_frame

# The playable polygon and projection are shared by all villages.
static var _move_lines := PackedVector2Array()
static var _grid_rows := 0
static func _build_grid_rows(count:int)->void:
	for row in range(_grid_rows,mini(122,_grid_rows+count)):
		var u := row%61-30
		var active := false
		for v in range(-30,31):
			var a := project(Vector2(u,v) if row<61 else Vector2(v,u))
			var b := project(Vector2(u,v+1) if row<61 else Vector2(v+1,u))
			var valid := ground_ok(a) and ground_ok(b)
			if valid!=active:_move_lines.append(a)
			if valid and v==30:_move_lines.append(b)
			active=valid
		_grid_rows+=1

func set_move_grid(value: bool) -> void:
	if move_grid == value: return
	move_grid=value;queue_redraw()
func _draw()->void:
	if not move_grid:return
	if _grid_rows<122:_build_grid_rows(122)
	draw_multiline(_move_lines,Color(.94,.87,.55,.10),1,true)

func rebuild_art()->void:
	if model.visual_chief_level()>=5 and not model.state.get("dawn210_pending",false):return
	var chief:=model.building_position("chief")
	var signature:=str([model.fixed_plots(),model.chief_level(),chief,model.homes(),model.outposts(),model.facilities(),model.construction_jobs() if model.fixed_plots() else [],BrushRoadNetwork.enabled()])
	if signature==layout_signature:return
	layout_signature=signature
	var had_roads := is_instance_valid(road_layer)
	var old_roads := road_segments(road_layer)
	# Keep a usable map (including placement queries) until its replacement is ready.
	var keep_roads := model.fixed_plots() and had_roads and road_layer.has_method("crosses")
	for child in get_children():
		if keep_roads and child==road_layer:continue
		remove_child(child)
		child.queue_free()
	if not keep_roads:road_layer=null
	if model.fixed_plots():
		rebuild_lots(chief)
		return
	var positions:Array=[];var levels:Array=[];var kinds:Array=[]
	for i in model.built_count():kinds.append("hut");positions.append(model.home_position(i));levels.append(int(model.homes()[i].get("level",1)))
	for i in model.outposts().size():kinds.append("outpost");positions.append(model.outpost_position(i));levels.append(int(model.outposts()[i].get("level",1)))
	for entry in model.facilities():
		kinds.append(entry.kind);positions.append(model.building_position(str(entry.kind)+":"+str(entry.uid)));levels.append(int(entry.get("level",1)))
	var added_plot := positions.size() > completed_plot_count
	completed_plot_count = positions.size()
	# Use actual saved building anchors, including free placement and moves.
	if model.chief_level()>0 and chief.is_finite():
		var roads := Node2D.new()
		road_layer=roads
		add_child(roads)
		var start:=unproject(chief-Vector2(0,24))
		var buildings:Array=[{"cell":start,"span":6}]
		for at in positions:buildings.append({"cell":unproject(at-Vector2(0,24)),"span":4})
		var use_tiles:=BrushRoadNetwork.enabled() and BrushRoadNetwork.assets_available()
		var grid_review:bool=OS.get_cmdline_user_args().has("--grid-roads")
		var planned:Dictionary=BrushRoadNetwork.plan(buildings) if use_tiles and grid_review else {"ok":false}
		if use_tiles and not grid_review:
			roads.add_child(OrganicRoadNetwork.new(buildings))
		elif bool(planned.ok):
			roads.add_child(BrushRoadNetwork.new(planned.masks))
		else:
			# Keep the complete legacy network if assets or safe routing are unavailable.
			# A nearest-connection tree avoids the previous parallel grid of spokes.
			var connected:Array[Vector2]=[start];var remaining:Array[Vector2]=[]
			for at in positions:remaining.append(unproject(at-Vector2(0,24)))
			while not remaining.is_empty():
				var best_from:=connected[0];var best_index:=0;var distance:=INF
				for from in connected:
					for i in remaining.size():
						var d:=from.distance_squared_to(remaining[i])
						if d<distance:best_from=from;best_index=i;distance=d
				var target:=remaining[best_index]
				if distance>.01:roads.add_child(NaturalRoad.new(NaturalRoad.organic_path(best_from,target)))
				connected.append(target);remaining.remove_at(best_index)
		if relocated_road_delay > 0.0 or (added_plot and had_roads):
			var new_roads := road_segments(roads)
			for key in new_roads:
				if old_roads.has(key): continue
				var segment: CanvasItem=new_roads[key]
				segment.modulate.a=0.0
				segment.create_tween().tween_property(segment,"modulate:a",1.0,.46).set_delay(relocated_road_delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		foundation(start,6,model.chief_level(),"chief")
	for i in positions.size():
		foundation(unproject(positions[i]-Vector2(0,24)),4,levels[i],kinds[i])
	queue_redraw()
const Paths=preload("res://scripts/dawn210/paths9.gd")
var baking
var bake_id:=-1
var revision:=0
static func reservations(m:GameState)->Array:
	var result:=[]
	for job in m.construction_jobs():
		result.append({"at":DemoConfig.point(job.position)+offset_for(job.kind),"span":lot_span(job.kind)})
	return result

func discard_road_layer()->void:
	if is_instance_valid(road_layer):
		remove_child(road_layer)
		road_layer.queue_free()
	road_layer=null

func rebuild_lots(chief:Vector2)->void:
	revision+=1
	if model.chief_level()<1:
		discard_road_layer()
		return
	var seats:Array=[]
	var keys:=OwnedBuildingUpgrades.keys(model)
	keys.push_front("chief")
	for key in keys:
		var b:=model.lookup_building(key)
		var kind:String=b.kind
		var at:Vector2=b.position
		var level:int=model.chief_level() if key=="chief" else int(b.data.get("level",1))
		foundation(unproject(at-Vector2(0,24)),lot_span(kind),level,kind)
		seats.append({"id":key,"kind":kind,"at":at+offset_for(kind),"span":lot_span(kind),"east":at.x<chief.x})
	completed_plot_count=seats.size()-1
	if seats.size()<2:
		discard_road_layer()
		return
	if bake_id>=0:return
	baking=Paths.new()
	baking.bounds=VillageBounds.rect_for_level(model.chief_level()).grow(-16)
	baking.water=VillageBounds.shoreline(DemoWorld.RIVER_POLYGON)
	baking.reserved=reservations(model)
	if get_parent() is DemoWorld:
		for resource in get_parent().resource_layout_view():
			baking.obstacles.append([DemoConfig.point(resource.position),62.])
	baking.set_meta("revision",revision)
	bake_id=WorkerThreadPool.add_task(baking.bake.bind(seats))
	set_process(true)

func _process(_dt:float)->void:
	if bake_id<0:
		set_process(false)
		return
	if not WorkerThreadPool.is_task_completed(bake_id):return
	WorkerThreadPool.wait_for_task_completion(bake_id)
	bake_id=-1
	var baked=baking
	baking=null
	if baked.get_meta("revision")!=revision:
		baked.free()
		layout_signature=""
		rebuild_art()
		return
	var replacing:=is_instance_valid(road_layer)
	baked.activate()
	discard_road_layer()
	road_layer=baked
	add_child(baked)
	if get_parent() is DemoWorld:get_parent().update_ground_look()
	if not replacing:
		baked.modulate.a=0.
		baked.create_tween().tween_property(baked,"modulate:a",1.,.42).set_delay(relocated_road_delay)

func _exit_tree()->void:
	if bake_id>=0:
		WorkerThreadPool.wait_for_task_completion(bake_id)
		bake_id=-1
		baking.free()

func road_segments(layer: Node2D) -> Dictionary:
	var result := {}
	if not is_instance_valid(layer): return result
	for child in layer.get_children():
		if child is NaturalRoad:
			result[str(child.cells)]=child
		elif child is OrganicRoadNetwork:
			for branch: NaturalRoad in child.get_children():
				result[str(branch.cells)]=branch
		elif child is BrushRoadNetwork:
			for tile: Sprite2D in child.get_children():
				result[[tile.position,tile.texture.resource_path]]=tile
	return result

static func foundation_rect(span: int) -> Rect2:
	var extent:=Vector2(float(span)*64.0,float(span)*64.0*676.0/1088.0*.81)
	return Rect2(Vector2(0,span*6-24)-extent*.5,extent)

static func draw_move_foundation(canvas: CanvasItem, at: Vector2, kind: String, level: int, opacity: float = 1.0, state:GameState=null) -> void:
	var bounds:=pad_rect(state,kind,6 if kind=="chief" else 4) if state else foundation_rect(6 if kind=="chief" else 4)
	bounds.position+=at
	var id:=Yard.pad(kind,level)
	var alpha: Array=AssetCatalog.entry(id).alpha_bounds
	var source:=Rect2(alpha[0],alpha[1],alpha[2],alpha[3])
	canvas.draw_texture_rect_region(AssetCatalog.texture(id),bounds,source,Color(Color(Yard.TINT.get(BuildingRules.canonical(kind),"ffffff")),opacity))
	Yard.details(canvas,BuildingRules.canonical(kind),bounds,opacity)

func foundation_at(at: Vector2) -> Sprite2D:
	var era=get_parent().get("dawn")
	if is_instance_valid(era) and not era.waiting:
		for p in era.seats:
			if p.at.is_equal_approx(at) or (p.id=="chief" and model.building_position("chief").is_equal_approx(at)):return era.pads[p.id]
	var cell := unproject(at - Vector2(0,24))
	for child in get_children():
		if child.has_meta("foundation_cell") and cell.is_equal_approx(child.get_meta("foundation_cell")):
			return child as Sprite2D
	return null

func foundation(cell:Vector2,span:int,level:int=1,kind:String="")->void:
	var id:=Yard.pad(kind,level)
	var entry:=AssetCatalog.entry(id)
	var bounds:Array=entry.alpha_bounds
	var s:=Sprite2D.new();Yard.style(s,kind,level)
	# Preserve the old visible ground extent and centre; source PNG padding stays intact.
	var visible_size:=Vector2(64,32)*span if model.fixed_plots() else foundation_rect(span).size
	s.scale=visible_size/Vector2(bounds[2],bounds[3])
	s.position=project(cell)+Vector2(0,24)+offset_for(kind) if model.fixed_plots() else project(cell)+Vector2(0,span*6)
	s.set_meta("foundation_level",clampi(level,1,4));s.set_meta("foundation_cell",cell);s.set_meta("foundation_span",span)
	s.z_index=1;s.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(s)
func road(a:Vector2,b:Vector2)->void:
	if a!=b:add_child(NaturalRoad.new(NaturalRoad.curved_path(a,b)))
