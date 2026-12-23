class_name TrialResident
extends CharacterBody2D
# Existing approved residents, with persistent single-load hauling jobs.
var resident_id:=""
var jobs:ResidentJobs
var job_phase:="idle"
var job_target:=""
var gather_visual_target:=Vector2.ZERO
var job_kind:="idle"
var job_timer:=0.0
var job_route:=PackedVector2Array()
var job_stuck:=0.0
var job_depot:=Vector2.INF
var depot_home:=Vector2.INF
var station_key:=""
var farm_origin:=Vector2.INF
var farm_stand:=Vector2.INF
const RESIDENT_LAYER:=2
const FARM_STANDS:=[Vector2(171,72),Vector2(-171,72),Vector2(0,220)]
var variant:="female"
var visual:HybridCharacter
const RESIDENT_SPRITE:=preload("res://scripts/resident_sprite.gd")
var resident_sprite:RESIDENT_SPRITE
var carried_load: ResidentLoadVisual
var origin:=Vector2.ZERO
var destination:=Vector2.ZERO
var phase:=0.0
var rest_time:=2.0
var rng:=RandomNumberGenerator.new()
var gesture := ""
var gesture_age := 0.0
var reply_pending:=false
var greet_delay:=-1.
var greet_at:=Vector2.ZERO
var conversation_partner: TrialResident
var conversation_facing := Vector2.ZERO
var idle_time:=0.0
var visual_elapsed:=0.0
const WORK_WALK_FACTOR:=.5
const GATHER_MULTIPLIER:=10.0
func gather_seconds()->float:return float(DemoConfig.get_data().gather_seconds)*GATHER_MULTIPLIER
var duty_clock:=0.0
var patrol_step:=-1
func _ready()->void:
	if resident_id.is_empty():resident_id="resident-0" if variant=="female" else "resident-1"
	# Other residents are pass-through; terrain, buildings and wildlife remain solid.
	collision_layer=RESIDENT_LAYER
	collision_mask=1
	jobs=ResidentJobs.new(get_parent().model)
	origin=position;destination=position;rng.seed=abs(resident_id.hash())+122;rest_time=rng.randf_range(1.4,5.8)
	var shape:=CollisionShape2D.new();var circle:=CircleShape2D.new();circle.radius=12;shape.shape=circle;add_child(shape)
	if variant in ["female", "sturdy_male"]:
		resident_sprite=RESIDENT_SPRITE.new()
		resident_sprite.variant=variant
		add_child(resident_sprite)
	else:
		visual=HybridCharacter.new();visual.model_path="res://assets/characters/residents/"+variant+".glb";visual.render_size_factor=.5;add_child(visual);visual.scale=Vector2.ONE*(1.08 if variant=="female" else 1.16);visual.set_enabled(true)
		carried_load=ResidentLoadVisual.new()
		carried_load.bone_name="spine"
		visual.rig.add_child(carried_load)
		carried_load.update_load(jobs.entry(resident_id).cargo)
		visual.ambient_offset=float(abs(resident_id.hash())%2600)/100.0
	queue_redraw()
var had_progress := false
var had_speech := false

func _draw()->void:
	had_progress = job_phase == "harvest"
	had_speech = gesture == "speak"
	var size_factor := RESIDENT_SPRITE.DISPLAY_SIZE_MULTIPLIER if resident_sprite else 1.0
	draw_set_transform(Vector2(4,-2)*size_factor,0,Vector2(1,.28))
	draw_circle(Vector2.ZERO,20*size_factor,SceneStyle.CONTACT_COLOR)
	draw_set_transform(Vector2.ZERO)
	if job_phase=="harvest":
		var bar_top := -66.0 * size_factor
		draw_rect(Rect2(-20,bar_top,40,5),Color(0,0,0,.65))
		draw_rect(Rect2(-19,bar_top+1,38*clampf(1-job_timer/(1.2 if job_kind=="farmer" else gather_seconds()),0,1),3),Color("bfd274"))
	if gesture == "speak":
		var font := ThemeDB.fallback_font
		var mark:String = ["·","··","···"][mini(2,int(gesture_age*4.))]
		var at := Vector2(-font.get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x * .5, -86 * size_factor)
		draw_string_outline(font, at, mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, 4, Color("49311f"))
		draw_string(font, at, mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color("fff5d9"))

func can_idle_gesture() -> bool:
	if not resident_sprite or not jobs.available(resident_id) or rest_time <= 0.0 or velocity.length_squared() > .01:
		return false
	var item := jobs.entry(resident_id)
	return item.job == "idle" and item.cargo.is_empty()

func play_idle_gesture(motion: String, partner: TrialResident = null) -> bool:
	if not can_idle_gesture():
		return false
	reply_pending=false
	gesture = motion
	gesture_age = 0.0
	conversation_partner = partner
	conversation_facing = (partner.position - position).normalized() if partner else Vector2.ZERO
	rest_time = maxf(rest_time, RESIDENT_SPRITE.gesture_duration(motion) + .03)
	queue_redraw()
	return true

func _update_gesture(delta: float, travelled: float) -> void:
	if greet_delay>=0.:
		greet_delay-=delta
		if not gesture.is_empty() or travelled>.01 or not can_idle_gesture():
			greet_delay=-1.
		elif greet_delay<0. and play_idle_gesture("cheer"):
			conversation_facing=(greet_at-position).normalized()
	if gesture.is_empty():
		return
	gesture_age += delta
	var social := gesture in ["speak", "listen"]
	var interrupted := travelled > .01 or not can_idle_gesture()
	if social:
		interrupted = interrupted or not is_instance_valid(conversation_partner) or not conversation_partner.can_idle_gesture()
		interrupted = interrupted or conversation_partner.gesture == "cheer"
	if not interrupted and reply_pending and gesture=="speak" and gesture_age>=2.38:
		reply_pending=false
		var partner:=conversation_partner
		if is_instance_valid(partner) and partner.gesture=="listen" and partner.conversation_partner==self:
			partner.play_idle_gesture("speak",self)
			play_idle_gesture("listen",partner)
			partner.gesture_age=1.84
			partner.rest_time=rest_time
			return
	if interrupted or gesture_age >= RESIDENT_SPRITE.gesture_duration(gesture):
		gesture = ""
		conversation_partner = null
		conversation_facing = Vector2.ZERO
		idle_time = 0.0
const IDLE_SPACING:=54.
var stroll_speed:=.6
var stretch_cooldown:=0.
var strolling:=false
var spawn_checked:=false

func _clear_stroll(world:DemoWorld,point:Vector2)->bool:
	# Do not block working residents with physical collisions. Reserve only idle walks.
	for other in world.residents:
		if other==self:continue
		if point.distance_squared_to(other.position)<IDLE_SPACING*IDLE_SPACING:return false
		var nearest:=Geometry2D.get_closest_point_to_segment(other.position,position,point)
		if nearest.distance_squared_to(other.position)<minf(38.*38.,position.distance_squared_to(other.position))-.01:return false
		if other.strolling:
			if point.distance_to(other.destination)<IDLE_SPACING:return false
			if Geometry2D.segment_intersects_segment(position,point,other.position,other.destination)!=null:return false
	return true

func _begin_stroll(world:DemoWorld)->bool:
	# A released worker may be far from home. Wander locally rather than
	# walking straight across the village through an obstructed work route.
	if position.distance_to(origin)>190.:origin=position
	for i in 12:
		var point:=origin+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(45.,122.)
		if position.distance_to(point)<46. or not world.playable_rect().grow(-24).has_point(point):continue
		if not VillageLayout.ground_ok(point) or not _clear_stroll(world,point):continue
		var pose:=transform;pose.origin=point
		if test_move(pose,Vector2.ZERO,null,.08,true) or test_move(transform,point-position):continue
		destination=point;stroll_speed=rng.randf_range(.52,.72);strolling=true
		return true
	return false

func _idle_tick(world:DemoWorld,delta:float,before:Vector2)->void:
	stretch_cooldown=maxf(0.,stretch_cooldown-delta)
	if not strolling:
		velocity=Vector2.ZERO
		rest_time-=delta
		if rest_time<=0 and not _begin_stroll(world):rest_time=rng.randf_range(1.5,3.)
		return
	ActorMovement.move(self,ActorMovement.direction_to(position,destination,delta,stroll_speed),stroll_speed)
	if position.distance_to(destination)>3. and position.distance_to(before)>=.01:return
	strolling=false;velocity=Vector2.ZERO
	rest_time=rng.randf_range(3.,6.5)
	if stretch_cooldown<=0 and rng.randf()<.22 and play_idle_gesture("stretch"):
		stretch_cooldown=18.
	if visual:visual.ambient_offset=fposmod(visual.ambient_offset+9.7,26.0)

func _physics_process(delta:float)->void:
	var world:DemoWorld=get_parent()
	if world.simulation_paused:
		if visual:visual.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	# Building colliders may not be registered yet when the world is created.
	if not spawn_checked:
		spawn_checked=true
		if test_move(transform,Vector2.ZERO,null,.08,true):
			position=world.resident_spawn_position(int(resident_id.trim_prefix("resident-")),self)
			origin=position;destination=position
	duty_clock+=delta
	var before:=position
	if _job_tick(delta):
		if strolling:
			strolling=false;rest_time=rng.randf_range(1.,2.)
	else:
		_idle_tick(world,delta,before)
	# The contact shadow follows the node transform. Only the bar and speech change.
	if job_phase == "harvest" or had_progress or had_speech != (gesture == "speak"):
		queue_redraw()
	var travelled:=position.distance_to(before)
	var stride:=visual.stride_world_length()*visual.scale.x if visual else DemoPlayer.STRIDE*(1.08 if variant=="female" else 1.16)
	if travelled>.01:phase=fposmod(phase+travelled/stride*TAU,TAU);idle_time=0
	else:idle_time+=delta
	if resident_sprite and travelled > .01:
		resident_sprite.advance_walk(travelled)
	_update_gesture(delta, travelled)
	visual_elapsed+=delta
	var screen_point:=get_global_transform_with_canvas().origin
	if not Rect2(Vector2(-120,-120),get_viewport_rect().size+Vector2(240,240)).has_point(screen_point):
		if visual:visual.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		visual_elapsed=0
		return
	if visual_elapsed>=1.0/30.0:
		var cargo:Dictionary=jobs.entry(resident_id).cargo
		if visual:
			visual.idle_elapsed=idle_time
			visual.ambient_allowed=job_kind=="idle" and cargo.is_empty()
		var action:=job_kind if job_phase=="harvest" else "farm_care" if job_kind=="farmer" and job_phase=="farm_wait" else "guard" if job_kind=="guard" else ""
		var facing:Vector2=(farm_origin-position).normalized() if action=="farm_care" or (job_kind=="farmer" and job_phase=="harvest") else velocity.normalized()
		var action_time:=duty_clock if action in ["farm_care","guard"] else maxf(0,(1.2 if job_kind=="farmer" else gather_seconds())-job_timer)
		if resident_sprite:
			if action in ["wood", "stone"]:
				facing = (gather_visual_target-position).normalized()
			if action == "farmer":
				action = "grain"
			if not gesture.is_empty() and not conversation_facing.is_zero_approx():
				facing = conversation_facing
			resident_sprite.pose(facing, travelled > .01, action, action_time, idle_time + float(abs(resident_id.hash())%31)*.113, cargo, gesture, gesture_age)
		else:
			carried_load.update_load(cargo)
			visual.set_render_zoom(world.player.zoom_factor)
			visual.work_kind=job_kind
			visual.animate(visual_elapsed,facing,phase,travelled>.01,action,action_time,false)
			visual.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
		visual_elapsed=0

# Read-only status used by the resident assignment panel. No rewards occur here.
func work_status()->String:
	if not jobs.available(resident_id):return "방문 중"
	if jobs.model.chief_level()<=0:return "촌장집 필요"
	var item:=jobs.entry(resident_id)
	if not item.cargo.is_empty():
		var kind:=str(item.cargo.kind)
		if ResourceStorage.room(jobs.model,kind)<=0:return "창고 가득"
		if job_phase=="wait":return "전달 대기"
		return ResourceStorage.delivery_name(jobs.model,kind)+" 운반 중"
	if item.job in ["wood","stone"] and ResourceStorage.room(jobs.model,item.job)<=0:return "창고 가득"
	if item.job=="idle":return "미배정"
	if item.job=="guard":return "초소 근무 중" if job_phase=="guard" else "초소로 이동 중"
	if item.job=="farmer":
		var cycle:=FarmProduction.entry(jobs.model,str(item.get("building","")))
		return "수확 중" if job_phase=="harvest" else {"prepare":"재배 준비","grow":"농장 관리 중","ready":"수확 준비","harvest":"수확 준비"}.get(cycle.phase,"농장으로 이동 중")
	return {"travel":"자원으로 이동 중","harvest":"채집 중","wait":"자원·경로 대기"}.get(job_phase,"작업 준비 중")

# A stopped/reassigned worker first delivers the existing load, never discards it.
var waiting_for_space:=false
func _job_tick(delta:float)->bool:
	var item:=jobs.entry(resident_id)
	if not jobs.available(resident_id):jobs.model.release_gather(resident_id);return false
	if item.job!=job_kind:
		jobs.model.release_gather(resident_id)
		job_kind=item.job;job_route.clear();job_phase="idle";job_timer=0;farm_stand=Vector2.INF
	var delivery_kind:=str(item.cargo.get("kind",job_kind))
	if delivery_kind in ["wood","stone","grain"] and ResourceStorage.room(jobs.model,delivery_kind)<=0:
		if not waiting_for_space or job_phase!="wait":_job_wait()
		waiting_for_space=true
		return true
	if waiting_for_space:
		waiting_for_space=false
		job_timer=0.;job_phase="idle"
	if job_kind in ["wood","stone"] and job_phase in ["travel","harvest"] and not jobs.model.owns_gather(job_target,resident_id):
		job_route.clear();job_phase="idle";job_timer=0
	if jobs.model.chief_level()<=0:
		jobs.model.release_gather(resident_id)
		# Keep paid cargo and assigned intent intact until a depot exists again.
		velocity=Vector2.ZERO;job_route.clear();job_phase="wait";job_timer=2.0;job_depot=Vector2.INF
		return true
	if item.cargo.is_empty() and job_kind=="idle":return false
	velocity=Vector2.ZERO
	if job_timer>0 and job_phase=="wait":
		job_timer-=delta;return true
	if not item.cargo.is_empty():
		jobs.model.release_gather(resident_id)
		if not depot_home.is_finite() or not ResourceStorage.destination_exists(jobs.model,str(item.cargo.kind),depot_home):
			depot_home=ResourceStorage.destination(jobs.model,str(item.cargo.kind),position);job_depot=Vector2.INF;job_route.clear()
		if not depot_home.is_finite():_job_wait();return true
		if not job_depot.is_finite():
			for offset in [Vector2(0,90),Vector2(90,50),Vector2(-90,50),Vector2(0,-90)]:
				if _plan_job_route(depot_home+offset):job_depot=depot_home+offset;break
		if not job_depot.is_finite():_job_wait();return true
		var depot:=job_depot
		if position.distance_to(depot)<=5:
			if not jobs.deposit(resident_id):_job_wait();return true
			job_phase="idle";job_timer=0;job_route.clear();job_depot=Vector2.INF;depot_home=Vector2.INF;return true
		if job_route.is_empty():
			if not _plan_job_route(depot):_job_wait();return true
		job_phase="return"
	elif job_kind in ["farmer","guard"]:
		_station_tick(delta,item);return true
	elif job_phase=="harvest":
		var previous_work := gather_seconds() - job_timer
		job_timer -= delta
		if job_kind in ["wood", "stone"]:
			var work_time := gather_seconds() - job_timer
			var contact := RESIDENT_SPRITE.work_contact_crossed(job_kind, previous_work, work_time) if resident_sprite else floori((work_time + .45) / 1.2) > floori((previous_work + .45) / 1.2)
			if contact:
				var world: DemoWorld = get_parent()
				if world.art_nodes.has(job_target):
					var art: Node2D = world.art_nodes[job_target]
					var at := art.position + Vector2(0,-28 if job_kind=="wood" else -13)
					world.feedback.burst(at, Color("d4bd92") if job_kind=="wood" else Color("b6b7a4"), 4, .24, job_kind)
		if job_timer<=0:
			var harvested:=false
			for node in jobs.model.nodes():
				if node.id==job_target and position.distance_to(DemoConfig.point(node.position))<=float(DemoConfig.get_data().interact_radius):
					harvested=jobs.harvest(resident_id,job_target);break
			job_route.clear()
			if harvested:job_phase="idle";job_timer=0
			else:_job_wait()
		return true
	elif job_route.is_empty():
		if not _choose_gather_route():_job_wait();return true
	if job_route.is_empty():return true
	var offset:=job_route[0]-position
	if offset.length()<=3:
		job_route.remove_at(0)
		if job_route.is_empty() and job_phase=="travel":job_phase="harvest";job_timer=gather_seconds()
		return true
	var before:=position
	ActorMovement.move(self,ActorMovement.direction_to(position,job_route[0],delta,job_walk_factor()),job_walk_factor())
	job_stuck=job_stuck+delta if position.distance_to(before)<.01 else 0.0
	if job_stuck>1.5:job_route.clear();_job_wait()
	return true

func _choose_gather_route()->bool:
	var choices:Array=[]
	for node in jobs.model.nodes():
		if node.kind!=job_kind or not jobs.model.can_gather_active_node(node,resident_id):continue
		var center:=DemoConfig.point(node.position)
		for side in [Vector2(0,65),Vector2(65,0),Vector2(-65,0),Vector2(0,-65)]:
			var stand:Vector2=center+side
			choices.append([position.distance_to(stand),node.id,center,stand])
	choices.sort_custom(func(a,b):return a[0]<b[0])
	var best:=INF
	var winner:=[]
	var route:=PackedVector2Array()
	for choice in choices:
		if choice[0]>=best:break
		if not _plan_job_route(choice[3]):continue
		var distance:=AutoTravel.travel_distance(position,job_route)
		if distance<best:
			best=distance;winner=choice;route=job_route
	job_route=PackedVector2Array()
	if winner.is_empty() or not jobs.model.claim_gather(winner[1],resident_id):return false
	job_target=winner[1];gather_visual_target=winner[2];job_route=route;job_phase="travel"
	return true

func _job_wait()->void:
	job_route.clear()
	velocity=Vector2.ZERO
	jobs.model.release_gather(resident_id)
	job_phase="wait";job_timer=2.0;job_stuck=0

func _plan_job_route(target:Vector2)->bool:
	var target_pose:=transform;target_pose.origin=target
	if not VillageBounds.rect_for_level(jobs.model.chief_level()).grow(-24).has_point(target) or not VillageLayout.ground_ok(target) or test_move(target_pose,Vector2.ZERO,null,.08,true):return false
	if not test_move(transform,target-position):job_route=PackedVector2Array([target]);return true
	var full:=Rect2i(Vector2i.ZERO,VillageBounds.navigation_cells())
	var start:=Vector2i(((position-VillageBounds.WORLD_RECT.position)/VillageBounds.NAV_CELL).floor())
	var finish:=Vector2i(((target-VillageBounds.WORLD_RECT.position)/VillageBounds.NAV_CELL).floor())
	if not full.has_point(start) or not full.has_point(finish):return false
	# Start with a local corridor. A path leaving it must travel both the
	# endpoint separation and two extra margins on at least one axis.
	var margin:=8
	var span:=(finish-start).abs()
	var region:=Rect2i(start.min(finish),span+Vector2i.ONE).grow(margin).intersection(full)
	var result:=_route_in_region(region,start,finish)
	if region!=full:
		var length:=0.0
		for i in range(1,result.size()):length+=result[i-1].distance_to(result[i])
		var detour:=2.0*(margin+1)
		var shortest_exit:=Vector2(mini(span.x,span.y) + detour,maxi(span.x,span.y)).length()
		if result.is_empty() or length>=shortest_exit*VillageBounds.NAV_CELL-.01:
			result=_route_in_region(full,start,finish)
	if result.is_empty():return false
	var pose:=transform;pose.origin=result[-1]
	if test_move(pose,target-result[-1]):return false
	result.remove_at(0);result.append(target);job_route=result;return true

func _route_in_region(region:Rect2i,start:Vector2i,finish:Vector2i)->PackedVector2Array:
	var grid:=AStarGrid2D.new()
	grid.region=region
	grid.cell_size=Vector2.ONE*VillageBounds.NAV_CELL
	grid.offset=VillageBounds.WORLD_RECT.position+grid.cell_size*.5
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var bounds:=VillageBounds.rect_for_level(jobs.model.chief_level()).grow(-24)
	var pose:=transform
	for y in range(region.position.y,region.end.y):
		for x in range(region.position.x,region.end.x):
			var cell:=Vector2i(x,y)
			pose.origin=grid.get_point_position(cell)
			if not bounds.has_point(pose.origin) or not VillageLayout.ground_ok(pose.origin) or test_move(pose,Vector2.ZERO,null,.08,true):
				grid.set_point_solid(cell)
	if grid.is_point_solid(finish):return PackedVector2Array()
	grid.set_point_solid(start,false)
	return grid.get_point_path(start,finish)

func _home_exists(at:Vector2)->bool:
	for i in jobs.model.built_count():
		if jobs.model.home_position(i)==at:return true
	return false

func _station_tick(delta:float,item:Dictionary)->void:
	var key:=str(item.get("building",""))
	var found:=jobs.model.lookup_building(key)
	if found.is_empty():_job_wait();return
	if station_key!=key:
		station_key=key;job_phase="idle";job_route.clear();job_timer=0;farm_stand=Vector2.INF
	var at:Vector2=found.position+Vector2(0,90)
	if job_kind=="farmer":
		if farm_origin!=found.position:
			farm_origin=found.position;farm_stand=Vector2.INF;job_route.clear()
		if not farm_stand.is_finite() or (job_route.is_empty() and position.distance_to(farm_stand)>5):
			farm_stand=Vector2.INF
			for offset in FARM_STANDS:
				var candidate:Vector2=found.position+offset
				if _plan_job_route(candidate):
					farm_stand=candidate
					break
			if not farm_stand.is_finite():_job_wait();return
		at=farm_stand
	if job_kind=="guard":
		var step:=int(duty_clock/8.0)%3
		if step!=patrol_step:patrol_step=step;job_route.clear()
		at=found.position+[Vector2(-65,90),Vector2(0,115),Vector2(65,90)][step]
	if position.distance_to(at)>5:
		if job_route.is_empty() and not _plan_job_route(at):_job_wait();return
		if not job_route.is_empty():
			if position.distance_to(job_route[0])<=3:job_route.remove_at(0)
			elif not job_route.is_empty():
				var before:=position
				ActorMovement.move(self,ActorMovement.direction_to(position,job_route[0],delta,job_walk_factor()),job_walk_factor())
				job_stuck=job_stuck+delta if position.distance_to(before)<.01 else 0.0
				if job_stuck>1.5:job_route.clear();_job_wait();return
		job_phase="station_travel";return
	job_route.clear()
	if job_kind=="guard":job_phase="guard";return
	if found.data.has("upgrade"):job_phase="wait";return
	var cycle:=FarmProduction.entry(jobs.model,key)
	if cycle.phase not in ["ready","harvest"] or ResourceStorage.room(jobs.model,"grain")<=0:job_phase="farm_wait";return
	if job_phase!="harvest":job_phase="harvest";job_timer=1.2
	job_timer-=delta
	if job_timer<=0:
		FarmProduction.harvest(jobs.model,resident_id,key);job_phase="farm_wait"

func job_walk_factor()->float:
	if job_kind in ["wood","stone"] or jobs.entry(resident_id).cargo.get("kind","") in ["wood","stone"]:
		return .3 if not jobs.entry(resident_id).cargo.is_empty() else .5
	return WORK_WALK_FACTOR if job_kind=="farmer" or not jobs.entry(resident_id).cargo.is_empty() else 1.0

func _exit_tree()->void:
	if jobs:jobs.model.release_gather(resident_id)
