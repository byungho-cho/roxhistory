class_name WorldGestures
extends Node
# Touch ownership is fixed at press time. A UI finger never becomes a pinch.
var app: Node
var touches := {}
var pinching := false
var blocked := false
var start_distance := 1.0
var start_zoom := 1.0
var anchor_world:=Vector2.ZERO
var trace_events:=0
var mouse_start:=Vector2.INF
var mouse_last:=Vector2.ZERO
var middle_dragging:=false
var mouse_dragging:=false
var mouse_can_pan:=false
var panning:=false
const NEW_PLOT:="@new_plot"
var moving_key:=""
var drag_pointer:=-1
var move_offset:=Vector2.ZERO
var plot_velocity:=Vector2.ZERO
var lift_progress:=0.0
const LIFT_TIME:=.14
var last_move_point := Vector2.INF
var mouse_move_candidate := ""
func _init(owner_app: Node) -> void: app=owner_app
func clear() -> void:
	plot_velocity=Vector2.ZERO
	lift_progress=0.
	if is_instance_valid(app.tutorial):app.tutorial.pointer=-2
	if is_instance_valid(app.first_book):app.first_book.cancel_pointer()
	if is_instance_valid(app.build_side):app.build_side.cancel_pointer()
	if is_instance_valid(app.build_preview):
		if moving_key==NEW_PLOT:app.build_preview.drag_new=false
		elif not app.build_preview.moving_key.is_empty():app.cancel_build_preview()
	moving_key=""
	mouse_move_candidate=""
	mouse_start=Vector2.INF
	middle_dragging=false;mouse_dragging=false;panning=false
	touches.clear();pinching=false;blocked=false
	if is_instance_valid(app.joystick): app.joystick.clear()
	if is_instance_valid(app.stage):
		for b in app.stage.find_children("*","Button",true,false):
			if b is DemoButton: b.clear()
	if is_instance_valid(app.world):
		app.world.player.camera.position_smoothing_enabled=true
		app.world.player.cancel_camera_guide()
		app.world.player.settle_pan(false)
func ui_hit(at: Vector2) -> bool:
	if is_instance_valid(app.build_side) and app.build_side.contains_point(at):return true
	if app.choosing_plot and is_instance_valid(app.build_preview) and app.build_preview.cost_display.is_visible_in_tree():
		for icon in app.build_preview.cost_display.icons:
			if icon.get_global_rect().has_point(at):return true
	if app.modal and not app.camera_modal(): return true
	if app.camera_modal():
		var hud:UpgradeConfirmation=app.overlay.get_node_or_null("UpgradeConfirmation")
		if hud and Rect2(hud.global_position,hud.cost_display.screen_extent).has_point(at):return true
	if at.y < app.safe.y+(112 if app.w<app.h else 76): return true
	for c in [app.joystick,app.build_button,app.objective.get_parent()]:
		if is_instance_valid(c) and c.is_visible_in_tree() and c.get_global_rect().has_point(at): return true
	for button in app.stage.find_children("*","Button",true,false):
		if button.is_visible_in_tree() and button.mouse_filter!=Control.MOUSE_FILTER_IGNORE and button.get_global_rect().has_point(at):return true
	# Collapsed action slots are empty world space, not invisible input blockers.
	return false
func _input(event: InputEvent) -> void:
	if app.map_transition_active:
		app.atlas.bridge_input(event)
		return
	if app.screen=="play" and is_instance_valid(app.craft_menu) and (event is InputEventScreenTouch or event is InputEventMouseButton):
		if event.pressed and (event is InputEventScreenTouch or event.button_index==MOUSE_BUTTON_LEFT) and not app.craft_menu.get_global_rect().has_point(event.position) and not app.craft_button.get_global_rect().has_point(event.position):
			app.close_craft_menu()
			# Let other UI buttons receive this press, but never start a world gesture.
			if not ui_hit(event.position):
				get_viewport().set_input_as_handled()
				return
	if is_instance_valid(app.intro_cloud):return
	if app.village_entry_active():
		if event.is_action_pressed("ui_cancel"):app.finish_village_entry()
		get_viewport().set_input_as_handled()
		return
	if app.overlay is CharacterGuide:
		if app.application_active and app.overlay.handle_pointer(event):get_viewport().set_input_as_handled()
		return
	if not app.modal and app.application_active and is_instance_valid(app.tutorial) and app.tutorial.active():
		if app.tutorial.handle_pointer(event):get_viewport().set_input_as_handled()
		return
	if not app.modal and is_instance_valid(app.first_book) and app.first_book.handle_input(event):
		get_viewport().set_input_as_handled();return
	if not app.modal and is_instance_valid(app.build_side) and app.build_side.handle_input(event):
		get_viewport().set_input_as_handled();return
	if app.map_transition_active:return
	if OS.has_feature("android") and app.test_mode and trace_events<30 and (event is InputEventScreenTouch or event is InputEventScreenDrag):
		trace_events+=1;print("PLAY_TOUCH ",event.as_text()," active=",app.application_active," screen=",app.screen)
	if app.map_transition_active or app.world_map_open or app.screen!="play" or not is_instance_valid(app.world) or not app.application_active: return
	if not moving_key.is_empty() and handle_building_drag(event):return
	if event is InputEventMouseButton and not OS.has_feature("android"):
		if event.button_index==MOUSE_BUTTON_MIDDLE:
			if not event.pressed and middle_dragging: app.world.player.settle_pan()
			middle_dragging=event.pressed and not ui_hit(event.position)
			mouse_last=event.position
			get_viewport().set_input_as_handled();return
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and not ui_hit(event.position):
			if event.button_index==MOUSE_BUTTON_WHEEL_DOWN and app.world.player.zoom_factor<=DemoPlayer.MIN_ZOOM+.001 and not app.tutorial.active() and not app.modal and not app.choosing_plot:
				app.toggle_world_map({},1.,true)
				get_viewport().set_input_as_handled()
				return
			app.world.player.zoom_at(event.position,app.world.player.zoom_factor*(1.12 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.12));get_viewport().set_input_as_handled()
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				mouse_start=event.position if not ui_hit(event.position) else Vector2.INF
				mouse_last=event.position;mouse_can_pan=mouse_start.is_finite() and not app.modal and not app.choosing_plot
				mouse_move_candidate=move_candidate(event.position) if mouse_start.is_finite() else ""
			else:
				if not mouse_dragging and mouse_start.is_finite() and mouse_start.distance_to(event.position)<12:app.world_tap(event.position)
				if mouse_dragging:
					app.world.player.settle_pan()
					blocked=false
				mouse_dragging=false
				mouse_start=Vector2.INF
	if event is InputEventMouseMotion and middle_dragging:
		if (event.button_mask & MOUSE_BUTTON_MASK_MIDDLE) == 0:
			middle_dragging=false
			app.world.player.settle_pan()
			return
		app.world.player.pan_camera(event.position-mouse_last,true);mouse_last=event.position
		get_viewport().set_input_as_handled();return
	if event is InputEventMouseMotion and mouse_start.is_finite() and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
		if mouse_dragging: app.world.player.settle_pan()
		mouse_dragging=false
		blocked=false
		mouse_start=Vector2.INF
		mouse_move_candidate=""
		return
	if event is InputEventMouseMotion and mouse_start.is_finite() and mouse_start.distance_to(event.position)>12 and not mouse_dragging and not mouse_move_candidate.is_empty():
		if begin_drag(mouse_move_candidate,mouse_start,-1):
			handle_building_drag(event)
			return
		mouse_move_candidate=""
	if event is InputEventMouseMotion and mouse_start.is_finite() and mouse_can_pan and app.world.player.can_pan():
		if mouse_start.distance_to(event.position)>12 or mouse_dragging:
			if not mouse_dragging:mouse_last=mouse_start
			mouse_dragging=true;blocked=true
			app.world.player.pan_camera(event.position-mouse_last,true);get_viewport().set_input_as_handled()
		mouse_last=event.position
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index]={"at":event.position,"start":event.position,"ui":ui_hit(event.position),"moved":false,"pan":not app.modal and not app.choosing_plot,"move_key":move_candidate(event.position)}
			var world_fingers: Array=[]
			var has_ui:=false
			for key in touches:
				if touches[key].ui: has_ui=true
				else: world_fingers.append(key)
			if not has_ui and world_fingers.size()==2 and (not blocked or panning):
				app.world.player.settle_pan(false)
				panning=false
				pinching=true;blocked=true
				start_distance=maxf(20,touches[world_fingers[0]].at.distance_to(touches[world_fingers[1]].at))
				start_zoom=app.world.player.zoom_factor
				if OS.has_feature("android") and app.test_mode: print("PLAY_PINCH_BEGIN ",start_zoom)
				var midpoint: Vector2=(touches[world_fingers[0]].at+touches[world_fingers[1]].at)*0.5
				anchor_world=get_viewport().get_canvas_transform().affine_inverse()*midpoint
				app.joystick.clear();app.world.player.direction=Vector2.ZERO
				app.world.player.cancel_camera_guide()
				app.world.player.camera.position_smoothing_enabled=false
			if touches.size()>2 and pinching:
				pinching=false;app.world.player.camera.position_smoothing_enabled=true
		else:
			if touches.has(event.index) and not blocked:
				var finger:Dictionary=touches[event.index]
				if not finger.ui and not finger.moved and finger.start.distance_to(event.position)<12:app.world_tap(event.position)
			touches.erase(event.index)
			if panning and touches.is_empty(): app.world.player.settle_pan()
			if pinching and touches.size()<2:
				pinching=false;app.world.player.camera.position_smoothing_enabled=true
				if OS.has_feature("android") and app.test_mode: print("PLAY_PINCH_END ",app.world.player.zoom_factor)
		if blocked:
			get_viewport().set_input_as_handled()
			if touches.is_empty(): blocked=false;panning=false
	elif event is InputEventScreenDrag and touches.has(event.index):
		var last:Vector2=touches[event.index].at
		var was_moved:bool=touches[event.index].moved
		if touches[event.index].start.distance_to(event.position)>12:touches[event.index].moved=true
		touches[event.index].at=event.position
		if not pinching and not panning and not blocked and touches.size()==1 and not touches[event.index].ui and touches[event.index].moved:
			var candidate: String = touches[event.index].move_key
			if not candidate.is_empty() and begin_drag(candidate,touches[event.index].start,event.index):
				handle_building_drag(event)
				return
		if not pinching and (not blocked or panning) and touches.size()==1 and not touches[event.index].ui and touches[event.index].pan and touches[event.index].moved and app.world.player.can_pan():
			if not was_moved:last=touches[event.index].start
			blocked=true;panning=true;app.world.player.pan_camera(event.position-last,true)
		if pinching and touches.size()==2:
			var pair:=touches.values()
			var midpoint: Vector2=(pair[0].at+pair[1].at)*0.5
			var ratio: float=pair[0].at.distance_to(pair[1].at)/start_distance
			var edge:=maxf(DemoPlayer.MIN_ZOOM,2.18/3.64)
			if ratio<.98 and start_zoom*ratio<=edge and app.can_switch_map():
				var points:={}
				for id in touches:points[id]=touches[id].at
				var bound:=start_distance*minf(1.,edge/start_zoom)
				if start_zoom>edge:app.world.player.zoom_at(midpoint,edge,anchor_world)
				app.world.player.camera.position_smoothing_enabled=true
				app.toggle_world_map(points,bound)
				get_viewport().set_input_as_handled()
				return
			app.world.player.zoom_at(midpoint,start_zoom*ratio,anchor_world)
		if blocked: get_viewport().set_input_as_handled()

func move_candidate(screen_point: Vector2) -> String:
	if app.modal: return ""
	var at: Vector2 = app.world.get_global_transform_with_canvas().affine_inverse()*screen_point
	var preview: BuildPreview = app.build_preview
	if app.choosing_plot:
		if not preview.active():return NEW_PLOT
		if preview.cost_display.visible:
			for icon in preview.cost_display.icons:
				if icon.get_global_rect().has_point(screen_point):return ""
		var local:=at-preview.position
		var over_art:=preview.ghost.sprite.get_rect().has_point(preview.ghost.sprite.to_local(at))
		return NEW_PLOT if over_art or Geometry2D.is_point_in_polygon(local,preview.move_outline()) else ""
	if preview.move_marker_hit(at): return preview.moving_key
	var key: String = app.building_menu.selected_key
	if app.building_menu.visible and not key.is_empty() and app.building_menu.hit_key(at) == key: return key
	return ""

func begin_drag(key: String, point: Vector2, pointer: int) -> bool:
	var at: Vector2 = app.world.get_global_transform_with_canvas().affine_inverse()*point
	var preview: BuildPreview = app.build_preview
	plot_velocity=Vector2.ZERO
	lift_progress=0.
	if key==NEW_PLOT:
		if not app.choosing_plot:return false
		if not preview.active():preview.select_position(at,app.build_kind)
		move_offset=preview.placement_position-at
		moving_key=key
		drag_pointer=pointer
		last_move_point=point
		blocked=true
		preview.drag_new=true
		preview.cost_display.hide()
		return true
	var origin: Vector2 = preview.placement_position if preview.move_marker_hit(at) else app.model.building_position(key)
	if not app.start_building_move(key): return false
	move_offset = origin-app.world.get_global_transform_with_canvas().affine_inverse()*point
	last_move_point=Vector2.INF
	moving_key=key
	drag_pointer=pointer
	blocked=true
	return true

func handle_building_drag(event:InputEvent)->bool:
	if app.modal or not app.build_preview.active():
		if moving_key==NEW_PLOT:clear()
		else:moving_key=""
		return false
	# A second finger transfers ownership to pinch, never to a placement tap.
	if event is InputEventScreenTouch and event.pressed and event.index!=drag_pointer:
		plot_velocity=Vector2.ZERO
		if moving_key==NEW_PLOT:
			app.build_preview.drag_new=false
			if touches.has(drag_pointer):
				touches[drag_pointer].at=last_move_point
				touches[drag_pointer].moved=true
		else:app.cancel_build_preview()
		moving_key="";blocked=false;mouse_start=Vector2.INF
		return false
	var release:=false
	var point:=Vector2.INF
	if event is InputEventMouseMotion and drag_pointer==-1:point=event.position
	elif event is InputEventScreenDrag and event.index==drag_pointer:point=event.position
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed and drag_pointer==-1:
		point=event.position;release=true
	elif event is InputEventScreenTouch and not event.pressed and event.index==drag_pointer:
		point=event.position;release=true
	if moving_key==NEW_PLOT:
		if not point.is_finite():
			if event is InputEventMouseButton or event is InputEventScreenTouch:
				get_viewport().set_input_as_handled()
				return true
			return false
		if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT)==0:release=true
		var cancelled:bool=event is InputEventScreenTouch and event.canceled
		if not cancelled:
			last_move_point=point
			update_new_position()
		if release:
			plot_velocity=Vector2.ZERO
			app.build_preview.drag_new=false
			touches.erase(drag_pointer)
			moving_key="";mouse_start=Vector2.INF;mouse_move_candidate=""
			blocked=not touches.is_empty()
		get_viewport().set_input_as_handled()
		return true
	if not point.is_finite():return false
	if not release or not point.is_equal_approx(last_move_point):
		last_move_point=point
		update_new_position()
	if release:
		plot_velocity=Vector2.ZERO
		if event is InputEventScreenTouch and event.canceled: app.cancel_build_preview()
		else: app.finish_building_move()
		touches.erase(drag_pointer);moving_key="";mouse_start=Vector2.INF
		blocked=not touches.is_empty()
	get_viewport().set_input_as_handled();return true

func touch_lift()->float:
	if drag_pointer<0 or app.tutorial.active():return 0.
	var clearance:=clampf(float(app.h)*.064,32.,54.)
	# Gradually yield near the top, so the player can still reach the map boundary.
	return smoothstep(0.,1.,lift_progress)*clearance*smoothstep(36.,160.,last_move_point.y)

func update_new_position()->void:
	var pointer:=last_move_point-Vector2(0,touch_lift())
	var at:Vector2=app.world.get_global_transform_with_canvas().affine_inverse()*pointer+move_offset
	if moving_key!=NEW_PLOT:
		app.build_preview.select_position(at,app.build_preview.kind,moving_key)
		return
	if not app.tutorial.active():
		at=preload("res://scripts/verge116.gd").aim(app.world,app.build_preview.kind,at)
	app.build_preview.follow_pointer(at)

func scroll_plot(delta:float)->void:
	if moving_key.is_empty() or not last_move_point.is_finite():return
	var size:=Vector2(app.w,app.h)
	var margin:=clampf(size.y*.085,40.,76.)
	var dir:=Vector2.ZERO
	for axis in 2:
		var p:=last_move_point[axis]
		dir[axis]=smoothstep(0.,margin,margin-p)-smoothstep(0.,margin,p-size[axis]+margin)
	var dt:=minf(delta,.05)
	var rising:=drag_pointer>=0 and lift_progress<1.
	if rising:lift_progress=minf(1.,lift_progress+dt/LIFT_TIME)
	var speed:=dir.limit_length()*330.
	plot_velocity=plot_velocity.move_toward(speed,(1650. if speed.length_squared()>plot_velocity.length_squared() else 3000.)*dt)
	var scrolling:=not plot_velocity.is_zero_approx()
	if scrolling:
		app.world.player.pan_camera(plot_velocity*dt)
		app.world.player.camera.force_update_scroll()
	if scrolling or rising:update_new_position()
