extends SceneTree
class DetourTravel extends AutoTravel:
	func plan_route(destination:Vector2,_blocked:Array,_grid:AStarGrid2D=null)->PackedVector2Array:
		if destination.x==5:return PackedVector2Array()
		if destination.x==10:return PackedVector2Array([Vector2.ZERO,Vector2(0,30),destination])
		return PackedVector2Array([Vector2.ZERO,destination])

var app:Node
var failed:Array[String]=[]
var checks:=0
func _initialize()->void:call_deferred("run")
func frames(n:int)->void:
	for i in n:await physics_frame;await process_frame
func check(ok:bool,message:String)->void:
	checks+=1
	if not ok:failed.append(message);push_error(message)
func finger(id:int,pressed:bool,p:Vector2)->void:
	var e:=InputEventScreenTouch.new();e.index=id;e.position=p;e.pressed=pressed;app.gestures._input(e)
func drag(id:int,p:Vector2)->void:
	var e:=InputEventScreenDrag.new();e.index=id;e.position=p;app.gestures._input(e)
func run()->void:
	var planner:=DetourTravel.new(null)
	var best:=planner.best_gather_route(Vector2.ZERO,[[10.,"detour",Vector2(10,0)],[20.,"direct",Vector2(20,0)],[5.,"blocked",Vector2(5,0)]])
	check(best.get("id")=="direct","Prefer a shorter actual walk over a nearer blocked or winding approach")
	planner.free()
	app=load("res://scenes/game.tscn").instantiate();root.add_child(app);app.hunt_background_suppressed=true;await frames(3);seed(123);app.model.start_new({},true);await app.enter_game();app.close_modal();await frames(5)
	check(is_equal_approx(float(DemoConfig.get_data().move_speed),181.5),"Speed is an additional twenty percent over v0.1.26")
	check(HeroMotion.step(PI*1.5,1).y>.16 and HeroMotion.step(PI*1.5,-1).y==0,"Swing foot lifts while opposite foot supports")
	var destination:=Vector2(1320,910)
	var screen:Vector2=app.world.get_global_transform_with_canvas()*destination
	finger(1,true,screen);check(app.navigation.action=="","Press alone never starts movement")
	finger(1,false,screen);check(app.navigation.action=="move","Blank ground release starts route")
	await frames(15)
	var replacement:=Vector2(1220,970);app.world_tap(app.world.get_global_transform_with_canvas()*replacement)
	check(not app.navigation.path.is_empty() and app.navigation.path[-1].distance_to(replacement)<1,"New ground target replaces previous endpoint")
	await frames(180)
	check(app.world.player.position.distance_to(replacement)<5 and app.task=="","Ground arrival does not gather or build")
	check(app.navigation.action=="" and app.navigation.trail.crumbs.is_empty(),"Arrival clears old dots")
	var outside:Vector2=app.world.playable_rect().position-Vector2(64,64)
	check(not app.navigation.start("move","",outside) and app.navigation.action=="","Outside the playable ground is rejected")
	var node:Dictionary=app.model.nodes()[0]
	var image:Sprite2D=app.world.art_nodes[node.id].get_child(0)
	var at:Vector2=image.global_transform*image.get_rect().get_center()
	app.world_tap(app.world.get_global_transform_with_canvas()*at)
	check(app.navigation.action=="gather" or app.task=="gather","Live resource starts gather")
	app.navigation.cancel();app.cancel_task()
	check(app.navigation.trail.crumbs.is_empty(),"Cancel clears previous trail")
	app.world.player.position=Vector2(1150,900)
	check(app.navigation.start("move","",Vector2(1320,910)),"Second ground route")
	var obstacle:=StaticBody2D.new()
	var shape:=CollisionShape2D.new()
	var circle:=CircleShape2D.new()
	circle.radius=9
	shape.shape=circle
	obstacle.add_child(shape)
	obstacle.position=app.world.player.position.lerp(Vector2(1320,910),.5)
	app.world.add_child(obstacle)
	await frames(450)
	check(app.world.player.position.distance_to(Vector2(1320,910))<5 and app.navigation.action=="","Detour around a new obstacle on a direct route")
	obstacle.queue_free()
	await frames(3)
	var target:=Vector2(1150,900)
	check(app.navigation.start("move","",target),"Start return route")
	var wall:=StaticBody2D.new()
	var barrier:=CollisionShape2D.new()
	var box:=RectangleShape2D.new()
	box.size=Vector2(24,5000)
	barrier.shape=box
	wall.add_child(barrier)
	wall.position=Vector2(1235,905)
	app.world.add_child(wall)
	await frames(480)
	check(app.navigation.action=="" and app.navigation.path.is_empty() and not app.world.player.work_destination.is_finite() and app.world.player.position.x>1235,"Unreachable route stops on the near side")
	wall.queue_free()
	await frames(3)
	check(not app.gestures.ui_hit(Vector2(app.w*.5,app.h-140)),"Noninteractive gathering hint does not block resource taps")
	for size in [Vector2i(370,896),Vector2i(896,370),Vector2i(816,616)]:
		root.size=size;await frames(10)
		app.world.player.zoom_at(app.world.player.get_viewport_rect().size*.5,1)
		check(app.world.player.can_pan(),"Cropped world permits minimum-zoom pan: "+str(size))
		var p:=Vector2(app.w*.52,app.h*.60)
		# Locate an actual blank, non-UI area in this viewport.
		for y in range(140,int(app.h)-100,25):
			var candidate:=Vector2(app.w*.53,y)
			if not app.gestures.ui_hit(candidate) and not app.world.interaction_at(candidate):p=candidate;break
		finger(2,true,p);drag(2,p+Vector2(35,0));finger(2,false,p+Vector2(35,0));await frames(2)
		check(app.world.player.manual_camera and app.navigation.action=="","Drag release never becomes destination: "+str(size))
		var center:Vector2=app.world.player.camera.get_screen_center_position();await frames(10)
		check(center.distance_to(app.world.player.camera.get_screen_center_position())<1,"Pan remains latched: "+str(size))
		check(app.action_row.visible,"Visible action menu "+str(size))
		check(app.gather_button.visible and app.gather_button.get_node("ActionVisual/Icon").texture!=null,"Gather shows current art")
		check(app.build_button.visible and app.build_button.get_node("ActionVisual/Icon").texture!=null,"Build shows current art")
		app.world.player.resume_camera()
	check(app.world.animals.filter(func(a):return a.species in ["rabbit","deer"]).size()==7,"Village animals including edge spawns")
	for a in app.world.animals:
		check(not Geometry2D.is_point_in_polygon(a.position,PackedVector2Array(DemoWorld.RIVER_POLYGON)),"Animal remains outside water: "+a.name)
	app.set_process(false);app.world.player.position=Vector2(1150,900);app.world.player.direction=Vector2.RIGHT;await frames(3)
	check(is_equal_approx(app.world.player.velocity.length(),181.5),"Direct movement uses new actual velocity")
	app.world.player.direction=Vector2.ZERO;app.set_process(true)
	var report:Dictionary={"checks":checks,"failed":failed,"runtime":"Native Godot actual physics and synthetic input; no physical device claim"}
	FileAccess.open("user://village-controls-tests.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "));print(JSON.stringify(report));app.show_screen("title");await frames(10);app.queue_free();await frames(3);quit(0 if failed.is_empty() else 1)
