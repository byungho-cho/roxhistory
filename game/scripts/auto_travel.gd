class_name AutoTravel
extends Node
# Rebuild against physics on each request: newly built homes are obstacles too.
var app: Node
var path := PackedVector2Array()
var action := ""
var target := ""
var stuck := 0.0
var previous := Vector2.INF
var trail: TravelTrail
var retry_count := 0
var blocked_cells: Array[Vector2i] = []
func _init(owner_app:Node) -> void:app=owner_app
func cancel() -> void:
	if app.model:app.model.release_gather("hero")
	path.clear();action="";target="";stuck=0;retry_count=0;blocked_cells.clear()
	if is_instance_valid(trail):trail.clear()
	
	if is_instance_valid(app.world):
		app.world.player.work_destination=Vector2.INF
		app.world.player.travel_waypoints.clear()
func start(kind:String,id:String,destination:Vector2,retry:int=0,blocked:Array=[],quiet:bool=false,route:=PackedVector2Array()) -> bool:
	if not is_instance_valid(trail):
		trail=TravelTrail.new(self);app.world.add_child(trail)
	if not destination.is_finite():return false
	if kind=="gather" and not app.model.gather_available(id,"hero"):
		if not quiet:app.toast(ResourceStorage.gather_reason(app.model,id))
		return false
	var player:DemoPlayer=app.world.player
	if kind=="move":
		var pose:=player.transform;pose.origin=destination
		if not app.world.playable_rect().grow(-24).has_point(destination) or not VillageLayout.ground_ok(destination):
			if not quiet: app.show_danger_move_hint()
			return false
		if player.test_move(pose,Vector2.ZERO,null,.08,true):
			if not quiet: app.toast("이곳으로 이동할 수 없어요")
			return false
	var planned:=plan_route(destination,blocked) if route.is_empty() else route.duplicate()
	if planned.is_empty():
		if not quiet:app.toast("이곳으로 가는 길이 막혀 있어요")
		return false
	if not app.task.is_empty():
		planned.append(destination)
		app.reserve_action({"kind":kind,"id":id,"at":destination,"path":planned})
		return true
	# Only an accepted route is a movement command. Rejected clicks preserve work.
	app.cancel_task(true,retry>0)
	if kind=="gather" and not app.model.claim_gather(id,"hero"):return false
	retry_count=retry;blocked_cells.assign(blocked)
	if not app.tutorial.active():player.resume_camera()
	path=planned;path.remove_at(0)
	if path.is_empty() or path[-1].distance_to(destination)>.01:path.append(destination)
	action=kind;target=id;previous=player.position
	player.work_destination=path[0]
	player.travel_waypoints=path.duplicate()
	return true
func _physics_process(delta:float) -> void:
	if app.world_map_open or app.map_transition_active:return
	if action=="" or not is_instance_valid(app.world):return
	var player:DemoPlayer=app.world.player
	if app.modal:return # Informational UI pauses the queued route, just like active work.
	if not app.application_active:cancel();return
	if player.position.distance_to(previous)<.05:stuck+=delta
	else:stuck=0
	previous=player.position
	if stuck>1.5:
		# Moving wildlife or a clipped grid corner can invalidate a previously safe route.
		# Retry a bounded number of times, excluding the blocked waypoint this request.
		if retry_count<2 and not path.is_empty():
			var kind:=action;var id:=target;var destination:=path[-1]
			var blocked:=blocked_cells.duplicate()
			# A direct route stores only its destination. Exclude the obstruction
			# immediately ahead, never the destination cell itself.
			var step:=player.position.move_toward(path[0],VillageBounds.NAV_CELL) if path.size()==1 else path[0]
			var cell:=Vector2i(((step-VillageBounds.WORLD_RECT.position)/VillageBounds.NAV_CELL).floor())
			var goal:=Vector2i(((destination-VillageBounds.WORLD_RECT.position)/VillageBounds.NAV_CELL).floor())
			if cell!=goal and not blocked.has(cell):blocked.append(cell)
			if not start(kind,id,destination,retry_count+1,blocked):
				cancel();app.toast("이동이 막혔어요. 다른 위치를 선택해 주세요")
		else:
			cancel();app.toast("이동이 막혔어요. 다른 위치를 선택해 주세요")
		return
	if player.position.distance_to(path[0])>3:return
	path.remove_at(0)
	if not path.is_empty():
		player.work_destination=path[0]
		player.travel_waypoints=path.duplicate()
		return
	var next:=action;var id:=target;cancel()
	if next=="move":return
	elif next=="family":app.family.begin();return
	elif next=="build":
		if str(app.world.selected_site)==id:app.build_action()
		else:app.toast("건설 부지 선택이 바뀌었어요")
	elif app.world.in_gather_range(app.world.gather_target(id)):app.gather_action(id)
	else:app.toast("채집 대상이 바뀌었어요. 다시 선택해 주세요")

# Score the waypoints actually walked (the first grid point is discarded).
static func travel_distance(origin:Vector2,route:PackedVector2Array)->float:
	var distance:=0.
	for point in route:
		distance+=origin.distance_to(point)
		origin=point
	return distance

func start_best_gather(candidates:Array)->bool:
	var origin:Vector2=app.world.player.position
	var choices:Array=[]
	for node in candidates:
		var stand:Vector2=app.world.gather_stand(DemoConfig.point(node.position),node.kind)
		if stand.is_finite():choices.append([origin.distance_to(stand),node.id,stand])
	var best:=best_gather_route(origin,choices)
	return not best.is_empty() and start("gather",best.id,best.stand,0,[],true,best.route)

func best_gather_route(origin:Vector2,choices:Array)->Dictionary:
	choices.sort_custom(func(a,b):return a[0]<b[0])
	var best:=INF
	var winner:=[]
	var route:=PackedVector2Array()
	# Same world snapshot for this click only. Avoid rebuilding a grid for every tree.
	var grid:=AStarGrid2D.new()
	for choice in choices:
		if choice[0]>=best:break
		var planned:=plan_route(choice[2],[],grid)
		if planned.is_empty():continue
		var distance:=travel_distance(origin,planned.slice(1))+planned[-1].distance_to(choice[2])
		if planned.size()==1:distance=choice[0]
		if distance<best:
			best=distance;winner=choice;route=planned
	return {} if winner.is_empty() else {"id":winner[1],"stand":winner[2],"route":route}

func plan_route(destination:Vector2,blocked:Array,shared_grid:AStarGrid2D=null)->PackedVector2Array:
	var player:DemoPlayer=app.world.player
	# A precise short/open route must not fail merely because its grid-cell
	# center touches scenery. Swept body collision still protects obstacles.
	if blocked.is_empty() and segment_ground_ok(player.position,destination) and not player.test_move(player.global_transform,destination-player.global_position):
		return PackedVector2Array([player.position,destination])
	var cells:=VillageBounds.navigation_cells()
	var full:=Rect2i(Vector2i.ZERO,cells)
	var from:=Vector2i(((player.position-VillageBounds.WORLD_RECT.position)/VillageBounds.NAV_CELL).floor())
	var to:=Vector2i(((destination-VillageBounds.WORLD_RECT.position)/VillageBounds.NAV_CELL).floor())
	if not full.has_point(from):return PackedVector2Array()
	# Reuse the full snapshot for multi-target scoring. For one tap first
	# search the corridor around the endpoints, then widen for long detours.
	if shared_grid==null and full.has_point(to):
		var local:=Rect2i(from,Vector2i.ONE).expand(to).grow(6).intersection(full)
		if local.get_area()<full.get_area()*.7:
			var route:=_grid_path(destination,blocked,AStarGrid2D.new(),local,from,to)
			if not route.is_empty():return route
	return _grid_path(destination,blocked,shared_grid if shared_grid!=null else AStarGrid2D.new(),full,from,to)

func _grid_path(destination:Vector2,blocked:Array,grid:AStarGrid2D,area:Rect2i,from:Vector2i,to:Vector2i)->PackedVector2Array:
	var player:DemoPlayer=app.world.player
	if grid.region.size==Vector2i.ZERO:
		grid.region=area;grid.cell_size=Vector2.ONE*VillageBounds.NAV_CELL;grid.offset=VillageBounds.WORLD_RECT.position+grid.cell_size*.5;grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES;grid.update()
		var playable:Rect2=app.world.playable_rect().grow(-24)
		for y in range(area.position.y,area.end.y):
			for x in range(area.position.x,area.end.x):
				var point:=grid.get_point_position(Vector2i(x,y))
				var pose:=player.global_transform;pose.origin=point
				grid.set_point_solid(Vector2i(x,y),not playable.has_point(point) or not VillageLayout.ground_ok(point) or player.test_move(pose,Vector2.ZERO,null,.08,true))
		for cell in blocked:
			if grid.is_in_boundsv(cell):grid.set_point_solid(cell,true)
	grid.set_point_solid(from,false)
	var candidates:Array[Vector2i]=[]
	for y in range(maxi(area.position.y,to.y-2),mini(area.end.y,to.y+3)):
		for x in range(maxi(area.position.x,to.x-2),mini(area.end.x,to.x+3)):
			var cell:=Vector2i(x,y);var point:=grid.get_point_position(cell)
			var pose:=player.global_transform;pose.origin=point
			if not grid.is_point_solid(cell) and not player.test_move(pose,destination-point):candidates.append(cell)
	candidates.sort_custom(func(a,b):return grid.get_point_position(a).distance_squared_to(destination)<grid.get_point_position(b).distance_squared_to(destination))
	# The closest free cell may be across a wall. Try other reachable contacts.
	for cell in candidates:
		var planned:=grid.get_point_path(from,cell)
		if not planned.is_empty():return planned
	return PackedVector2Array()

func segment_ground_ok(from:Vector2,to:Vector2)->bool:
	var steps:=maxi(1,int(ceil(from.distance_to(to)/24.0)))
	for i in range(steps+1):
		if not VillageLayout.ground_ok(from.lerp(to,float(i)/steps)):return false
	return true

func _exit_tree()->void:
	if is_instance_valid(app) and app.model:
		app.model.release_gather("hero");app.model.release_gather("hero-pending")
