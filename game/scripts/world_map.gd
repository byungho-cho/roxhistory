class_name VillageWorldMap
extends Control
## Finite map camera. Zoom is defined by visible village width, not PNG padding.
var app:Node
var zoom:=1.0
var center:=Vector2.ZERO
var fingers:Dictionary={}
var mouse_down:=false
var middle_down:=false
var last:=Vector2.ZERO
var press_origin:=Vector2.ZERO
var gesture_moved:=false
var home_pinch:=false
var village:Texture2D
var visible_fraction:=0.69
var terrain:Texture2D
var mountain:TextureRect
var ground_review:TextureRect
var outer_fog:TextureRect
var natural_only:=false
func _init(owner_app:Node)->void:app=owner_app
func _ready()->void:
	if not natural_only:
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		size=Vector2(app.w,app.h)
		clip_contents=true
		set_process_input(false)
		hide()
		return
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	village=AssetCatalog.texture("WORLD-VILLAGE")
	visible_fraction=1058.0/1536.0 # Alpha > 0.5 measured from approved WM-001.
	terrain=preload("res://assets/terrain-review-v001/ground-a.png")
	ground_review=TextureRect.new();ground_review.texture=terrain;ground_review.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	ground_review.mouse_filter=Control.MOUSE_FILTER_IGNORE;ground_review.show_behind_parent=true
	var ground_material:=ShaderMaterial.new();ground_material.shader=load("res://shaders/terrain_candidate.gdshader")
	ground_material.set_shader_parameter("dirt_texture",preload("res://assets/terrain-review-v001/ground-b.png"));ground_review.material=ground_material;add_child(ground_review)
	mountain=TextureRect.new();mountain.texture=AssetCatalog.texture("WORLD-MOUNTAIN");mountain.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;mountain.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var mask:=ShaderMaterial.new();mask.shader=preload("res://shaders/mountain_mask.gdshader");mask.set_shader_parameter("mask_texture",load("res://assets/refactor-v035/mountain-mask.svg"));mountain.material=mask;add_child(mountain)
	outer_fog=TextureRect.new();outer_fog.name="WorldOuterFog"
	outer_fog.texture=preload("res://assets/terrain-review-v001/fog-cloud.png");outer_fog.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;outer_fog.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var fog_material:=ShaderMaterial.new();fog_material.shader=preload("res://shaders/world_outer_fog.gdshader");outer_fog.material=fog_material;add_child(outer_fog)
	size=Vector2(app.w,app.h)
	clip_contents=true
	set_process_input(false);hide()
func factor()->float:return app.w/12.0/visible_fraction/village.get_width()*zoom
func _draw()->void:
	if not natural_only:
		draw_region()
		return
	if not terrain:return
	ground_review.size=size
	ground_review.material.set_shader_parameter("viewport_size",size)
	ground_review.material.set_shader_parameter("camera_center",center)
	ground_review.material.set_shader_parameter("map_zoom",zoom)
	ground_review.material.set_shader_parameter("reference_scale",app.w/1672.0)
	outer_fog.size=size
	outer_fog.visible=not natural_only
	outer_fog.material.set_shader_parameter("viewport_size",size)
	outer_fog.material.set_shader_parameter("camera_center",center)
	outer_fog.material.set_shader_parameter("map_zoom",zoom)
	outer_fog.material.set_shader_parameter("reference_scale",app.w/1672.0)
	var extent:=village.get_size()*factor()
	var at:=size*.5-center*zoom
	var base:float=app.w/1672.0
	mountain.size=Vector2(220,170)*base*zoom
	mountain.position=size*.5+(Vector2(-486,-230)*base-center)*zoom-mountain.size*.5
	for object in [["WORLD-RIVER",Vector2(-703,-160),Vector2(525,175)],["WORLD-LAKE",Vector2(315,240),Vector2(122.5,59.76)]]:
		var dimensions:Vector2=object[2]*base*zoom
		var place:Vector2=size*.5+(object[1]*base-center)*zoom
		draw_texture_rect(AssetCatalog.texture(object[0]),Rect2(place-dimensions*.5,dimensions),false)

func zoom_at(at:Vector2,value:float)->void:
	if not natural_only and value>zoom and value>=1.74 and (home_pinch or (fingers.is_empty() and near_home(at))) and app.can_switch_map():
		app.toggle_world_map()
		return
	var anchor:=center+(at-size*.5)/zoom
	zoom=clampf(value,1.0,2.85)
	center=anchor-(at-size*.5)/zoom;clamp_camera();queue_redraw()
func pan(delta:Vector2)->void:
	center-=delta/zoom
	clamp_camera()
	queue_redraw()
func accepts(at:Vector2)->bool:
	return at.y>app.safe.y+110 and not Rect2(Vector2(app.w-app.safe.x-64,app.safe.y+90),Vector2(64,64)).has_point(at)
func _input(event:InputEvent)->void:
	if not app.application_active or app.modal or app.map_transition_active or (not natural_only and app.atlas.blocking() and not app.atlas.selecting()):return
	if event is InputEventMouseButton and not OS.has_feature("android"):
		if event.button_index==MOUSE_BUTTON_MIDDLE:
			middle_down=event.pressed and accepts(event.position);last=event.position;get_viewport().set_input_as_handled();return
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and accepts(event.position):
			zoom_at(event.position,zoom*(1.12 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.12));get_viewport().set_input_as_handled()
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				mouse_down=accepts(event.position);last=event.position;press_origin=event.position;gesture_moved=false
			else:
				if mouse_down and not gesture_moved:enter_village(event.position)
				mouse_down=false
	elif event is InputEventMouseMotion and middle_down:
		pan(event.position-last);last=event.position;get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and mouse_down:
		gesture_moved=gesture_moved or event.position.distance_to(press_origin)>10
		if gesture_moved:pan(event.position-last)
		last=event.position
	elif event is InputEventScreenTouch:
		if event.pressed and not fingers.is_empty():gesture_moved=true
		if event.pressed and accepts(event.position):
			if fingers.is_empty():press_origin=event.position;gesture_moved=false
			fingers[event.index]=event.position
			if fingers.size()>1:
				gesture_moved=true
				home_pinch=fingers.size()==2 and near_home((fingers.values()[0]+fingers.values()[1])*.5)
		elif not event.pressed:
			if fingers.has(event.index) and fingers.size()==1 and not gesture_moved:enter_village(event.position)
			fingers.erase(event.index)
	elif event is InputEventScreenDrag and fingers.has(event.index):
		var before:Array=fingers.values()
		fingers[event.index]=event.position
		var after:Array=fingers.values()
		if after.size()==1:
			gesture_moved=gesture_moved or event.position.distance_to(press_origin)>10
			if gesture_moved:pan(after[0]-before[0])
		elif after.size()==2:
			var old_mid:Vector2=(before[0]+before[1])*.5
			var mid:Vector2=(after[0]+after[1])*.5
			zoom_at(old_mid,zoom*after[0].distance_to(after[1])/maxf(1,before[0].distance_to(before[1])))
			if not app.map_transition_active:pan(mid-old_mid)
		get_viewport().set_input_as_handled()

const LAND = preload("res://scripts/atlas212/land.png")
const PINS = [Vector2(.31,.50),Vector2(.56,.36),Vector2(.48,.68),Vector2(.83,.51)]
const HUTS = [preload("res://assets/chief-retouch/l4.png"),preload("res://assets/chief-retouch/l2.png"),preload("res://assets/chief-retouch/l1.png"),preload("res://assets/chief-retouch/l3.png")]
const FONT = preload("res://assets/fonts/NotoSerifKR-Result-Bold.ttf")
var mist:ColorRect
var label_box:=StyleBoxFlat.new()
func activate(value:bool)->void:
	visible=value
	set_process_input(value)
	clear_input()
	if value:
		if not mist:
			zoom=1.0
			label_box.bg_color=Color("112427eb")
			label_box.set_border_width_all(1)
			label_box.set_corner_radius_all(9)
		size=Vector2(app.w,app.h)
		if not mist:
			mist=ColorRect.new()
			mist.show_behind_parent=true
			texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			mist.mouse_filter=MOUSE_FILTER_IGNORE
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://shaders/river_region.gdshader")
			mat.set_shader_parameter("art",LAND)
			mist.material=mat
			add_child(mist)
		clamp_camera()
	queue_redraw()

func clear_input()->void:
	fingers.clear()
	home_pinch=false
	mouse_down=false
	middle_down=false
	gesture_moved=false

func span()->Vector2:
	var base:=LAND.get_size()
	return base*maxf(size.x/base.x,size.y/base.y)

func clamp_camera()->void:
	var cap:Vector2=(span()-size/zoom).max(Vector2.ZERO)*.5
	center=center.clamp(-cap,cap)

func location(i:int)->Vector2:
	if i==0:
		var saved=app.model.state.get("atlas_home",[])
		if saved is Array and saved.size()==2 and str(saved[0]).is_valid_float() and str(saved[1]).is_valid_float():
			return Vector2(float(saved[0]),float(saved[1])).clamp(Vector2(.07,.10),Vector2(.93,.90))
	if app.model.state.region=="amsa" and i in [0,1]:return PINS[1-i]
	return PINS[i]

func pin(i:int)->Vector2:
	return size*.5+((location(i)-Vector2.ONE*.5)*span()-center)*zoom

func known()->bool:
	return int(app.model.state.get("river_neighbor",0)) in [1,2]

func near_home(at:Vector2)->bool:
	return at.distance_to(pin(0))<minf(105.*zoom,size.y*.17) and at.distance_to(pin(0))<minf(at.distance_to(pin(1)),at.distance_to(pin(2)))

func home_tag()->Rect2:
	return Rect2(pin(0)+Vector2(-76,28*zoom),Vector2(152,40))

func enter_village(at:Vector2)->void:
	if not visible or app.modal or app.map_transition_active:return
	if app.atlas.selecting():
		app.atlas.pick(at)
		return
	if home_tag().has_point(at):
		app.toggle_world_map()
		return
	if known():
		var joined:=int(app.model.state.river_neighbor)
		var pick:=Geometry2D.get_closest_point_to_segment(at,pin(joined),pin(3))
		if at.distance_to(pick)<12. and at.distance_to(pin(joined))>42.:
			app.toast("강나루로 이어지는 길입니다.")
			return
	for i in (4 if known() else 3):
		if at.distance_to(pin(i))>clampf(zoom*68.,45.,126.) and not Rect2(pin(i)+Vector2(-76,28*zoom),Vector2(152,40)).has_point(at):continue
		if i==0:app.toggle_world_map()
		elif i==3:app.toast("새로 발견한 강나루입니다.")
		elif app.atlas.enabled() and not known():app.atlas.inspect(i)
		elif known():app.toast("이웃 마을입니다.")
		else:
			app.story_prompt("neighbor","이웃 마을","이웃과 합류해 강나루까지 길을 열까요?",[
				{"text":"취소","action":app.close_modal},
				{"text":"합류","action":join_neighbor.bind(i),"primary":true}
			],false,true,false,Vector2(510,270))
		return

func join_neighbor(i:int)->void:
	if not visible or known() or i not in [1,2]:return
	app.close_modal()
	var state:Dictionary=app.model.state.duplicate(true)
	state.river_neighbor=i
	if not app.model.commit(state):app.toast("합류를 저장하지 못했습니다.")
	queue_redraw()

func draw_region()->void:
	if not visible or not mist:return
	if is_instance_valid(app.atlas):app.atlas.queue_redraw()
	mist.size=span()*zoom
	mist.position=size*.5-center*zoom-mist.size*.5
	mist.material.set_shader_parameter("open",known())
	var labels:Array=[RegionCatalog.REGIONS[app.model.state.region].name,"강 건너 마을","산들 마을","강나루"]
	if known():
		var start:=pin(app.model.state.river_neighbor)
		draw_dashed_line(start,pin(3),Color("ffdf84"),3.,9.,true,true)
	for i in (4 if known() else 3):
		var at:=pin(i)
		var tint:=Color("ffce65") if i==0 else Color("fff2ca")
		if i==3:
			var dim:=Vector2(86,76)*zoom
			draw_texture_rect(HUTS[i],Rect2(at-dim*.5,dim),false)
		else:
			app.atlas.town(self,at,zoom,i==0)
		var badge:=Rect2(at+Vector2(-76,28*zoom),Vector2(152,40))
		label_box.border_color=tint
		draw_style_box(label_box,badge)
		draw_string(FONT,badge.position+Vector2(0,27),labels[i],HORIZONTAL_ALIGNMENT_CENTER,152,18,Color("fff1d4"))
