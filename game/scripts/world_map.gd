class_name VillageWorldMap
extends Control
## Finite map camera. Zoom is defined by visible village width, not PNG padding.
var app:Node
var zoom:=1.0
var bridge:=1.0
var center:=Vector2.ZERO
var regional_origin:=Vector2.ZERO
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
	if not natural_only and is_instance_valid(app.atlas):app.atlas.road_focus=false
	if not natural_only:
		snap_elapsed=-1.
		if zoom>=1. or is_equal_approx(zoom,FAR):from_country=zoom<1.
		wheel_wait=.14 if fingers.is_empty() else 0.
	var enter:=false
	var distance:=1.0
	if not natural_only and pinch_site=="" and value>zoom and value>=1.74 and (home_pinch or (fingers.is_empty() and near_home(at))) and app.can_switch_map():
		enter=true
		if fingers.size()==2:
			distance=fingers.values()[0].distance_to(fingers.values()[1])*maxf(1.74,zoom)/value
			value=maxf(1.74,zoom)
	if pinch_site==app.model.state.region:value=minf(value,1.)
	var from_far:=zoom<1.
	if not from_far:value=maxf(value,1.)
	var anchor:=center+(at-size*.5)/zoom
	zoom=clampf(value,1.0 if natural_only or app.atlas.selecting() else FAR,2.85)
	center=regional_origin if from_far and zoom>=1. else anchor-(at-size*.5)/zoom
	clamp_camera()
	queue_redraw()
	if enter:app.toggle_world_map(fingers.duplicate(),distance,fingers.is_empty())
func pan(delta:Vector2)->void:
	if not natural_only and is_instance_valid(app.atlas):app.atlas.road_focus=false
	center-=delta/zoom
	clamp_camera()
	queue_redraw()
func accepts(at:Vector2)->bool:
	if is_instance_valid(overview) and overview.visible:return not country_ready() or not overview.ui_hit(at)
	return at.y>app.safe.y+110 and not Rect2(Vector2(app.w-app.safe.x-64,app.safe.y+90),Vector2(64,64)).has_point(at)
func _input(event:InputEvent)->void:
	if app.map_transition_active and not natural_only:
		app.atlas.bridge_input(event)
		return
	if not app.application_active or app.modal or app.map_transition_active or (not natural_only and app.atlas.blocking() and not app.atlas.selecting()):return
	if route_active() or (country_ready() and fingers.is_empty() and not mouse_down and not middle_down):return
	if visiting!="" and event is InputEventMouseButton:
		if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN:settle_visit(false)
		return
	if event is InputEventMouseButton and not OS.has_feature("android"):
		if event.button_index==MOUSE_BUTTON_MIDDLE:
			middle_down=event.pressed and accepts(event.position);last=event.position;get_viewport().set_input_as_handled();return
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and accepts(event.position):
			var site:=site_at(event.position)
			if site!="" and event.button_index==MOUSE_BUTTON_WHEEL_UP:
				fly_to(site)
				get_viewport().set_input_as_handled()
				return
			zoom_at(event.position,zoom*(1.12 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.12));get_viewport().set_input_as_handled()
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				neighbor_hold=0.;mouse_down=accepts(event.position);last=event.position;press_origin=event.position;gesture_moved=false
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
			if fingers.is_empty():neighbor_hold=0.;press_origin=event.position;gesture_moved=false
			fingers[event.index]=event.position
			if fingers.size()>1:
				gesture_moved=true
				if fingers.size()==2:
					snap_elapsed=-1.
					wheel_wait=0.
					var pair:=fingers.values()
					gap=maxf(1.,pair[0].distance_to(pair[1]))
					initial_depth=visit_depth
					initial_zoom=zoom
					pinch_origin=center+((pair[0]+pair[1])*.5-size*.5)/zoom
					pinch_site=visiting if visiting!="" else site_at((pair[0]+pair[1])*.5)
				home_pinch=fingers.size()==2 and near_home((fingers.values()[0]+fingers.values()[1])*.5)
		elif not event.pressed:
			if fingers.has(event.index) and fingers.size()==2 and pinch_site!="":
				if visiting!="":settle_visit(visit_depth>=.45)
				elif zoom>initial_zoom*1.08:fly_to(pinch_site)
				pinch_site=""
				gesture_moved=true
			if fingers.has(event.index) and fingers.size()==1 and not gesture_moved:enter_village(event.position)
			fingers.erase(event.index)
	elif event is InputEventScreenDrag and fingers.has(event.index):
		var before:Array=fingers.values()
		fingers[event.index]=event.position
		var after:Array=fingers.values()
		if after.size()==1:
			gesture_moved=gesture_moved or event.position.distance_to(press_origin)>10
			if gesture_moved and visiting=="":pan(after[0]-before[0])
		elif after.size()==2:
			if pinch_site!="" and pinch_site!=app.model.state.region:
				var change:=log(maxf(1.,after[0].distance_to(after[1]))/gap)/log(2.5)
				if change>0. or visiting!="":
					visiting=pinch_site
					if change>0.:change*=VISIT_OUT_TIME/VISIT_IN_TIME
					set_depth(clampf(initial_depth+change,0.,1.))
					get_viewport().set_input_as_handled()
					return
			var old_mid:Vector2=(before[0]+before[1])*.5
			var mid:Vector2=(after[0]+after[1])*.5
			zoom_at(old_mid,zoom*after[0].distance_to(after[1])/maxf(1,before[0].distance_to(before[1])))
			if not app.map_transition_active:pan(mid-old_mid)
		get_viewport().set_input_as_handled()

const FAR:=.09
const COUNTRY_EDGE:=.137
var wheel_wait:=0.
var from_country:=false
var snap_elapsed:=-1.
var snap_start:=0.
var snap_target:=1.
var snap_duration:=0.

# Only the pinch hand-off between the two maps snaps. Regional pan/zoom,
# site visits and scripted flights retain their own cameras.
var neighbor_hold:=0.0
func _process(delta:float)->void:
	# RegionSelection owns the overview, including era browsing.
	if natural_only or not visible:return
	if is_instance_valid(app.era_view):return
	if neighbor_hold>0. and (not app.application_active or app.modal):clear_input()
	if known() and (mouse_down or fingers.size()==1) and not gesture_moved and not middle_down and zoom>=.76 and not route_active() and not app.modal and app.application_active and not app.map_transition_active and not app.atlas.blocking():
		var joined:=int(app.model.state.river_neighbor)
		if tag_rect(joined).has_point(press_origin) or press_origin.distance_to(pin(joined))<=clampf(zoom*68.,45.,126.):
			neighbor_hold+=delta
			if neighbor_hold>=.75:
				clear_input()
				offer_chapter_six()
				return
	else:neighbor_hold=0.
	if not between_maps() or app.map_transition_active or route_active():
		snap_elapsed=-1.
		wheel_wait=0.
		return
	if not app.application_active or app.modal:
		clear_input()
	elif fingers.size()>=2:return
	wheel_wait=maxf(0.,wheel_wait-delta)
	if wheel_wait>0.:return
	if snap_elapsed<0.:
		# A small reversal falls back to the view where the gesture started.
		snap_target=FAR if zoom<=(.145 if from_country else .63) else 1.
		snap_start=log(zoom)
		snap_duration=.12+.21*absf(log(snap_target)-snap_start)/absf(log(FAR))
		snap_elapsed=0.
	snap_elapsed+=delta
	if snap_elapsed>=snap_duration or app.reduced_ui_motion() or not app.application_active or app.modal:
		set_atlas_log_zoom(log(snap_target))
		snap_elapsed=-1.
		return
	var u:=snap_elapsed/snap_duration
	set_atlas_log_zoom(lerpf(snap_start,log(snap_target),smoothstep(0.,1.,u)))

const RELIEF=preload("res://assets/figma-latest/94b86.png")
var overview:RegionSelection
var framing:=RegionCamera.new()
var vignette:Node2D
var visiting:=""
var visit_depth:=0.
const VISIT_IN_TIME:=.70
const VISIT_OUT_TIME:=.82
var route:Tween
var pinch_site:=""
var gap:=0.
var initial_depth:=0.
var initial_zoom:=1.
var pinch_origin:=Vector2.ZERO

var saved_local=Vector3(0.,0.,1.)
func show_country()->void:
	if route_active() or app.atlas.blocking() or zoom<1.:return
	saved_local=Vector3(center.x,center.y,zoom)
	clear_input()
	route=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	route.tween_method(set_atlas_log_zoom,log(zoom),log(FAR),.76 if not app.reduced_ui_motion() else .01)

func record_site(i:int)->void:
	app.atlas.landmark=i
	app.atlas.open_page("landmark")

func regional_flight()->void:
	if route_active() or app.atlas.blocking():return
	clear_input()
	regional_origin=Vector2(saved_local.x,saved_local.y)
	route=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	route.tween_method(restore_regional,log(zoom),log(saved_local.z),.54 if not app.reduced_ui_motion() else .01)
func restore_regional(v:float):
	regional_origin=Vector2(saved_local.x,saved_local.y)
	if v<0.:set_atlas_log_zoom(v)
	else:
		zoom=exp(v)
		center=regional_origin
		clamp_camera()
		queue_redraw()

func locality()->Vector2:
	return RegionCatalog.REGIONS[app.model.state.region].point

func update_overview()->void:
	if visible and zoom<.6 and not is_instance_valid(overview):
		overview=RegionSelection.new(app,{"selected":app.model.state.region,"overview":true})
		overview.atlas_map=self
		overview.z_index=46
		app.stage.add_child(overview)
		overview.mouse_filter=MOUSE_FILTER_STOP
	if not is_instance_valid(overview):return
	var opacity:float=(1.-smoothstep(FAR,COUNTRY_EDGE,zoom))*(1.-smoothstep(0.,.14,visit_depth))
	overview.visible=visible and opacity>0. and not app.map_transition_active
	# The map surface occludes the regional HUD, even during a held pinch.
	overview.modulate.a=opacity
	overview.process_mode=Node.PROCESS_MODE_INHERIT if country_ready() else Node.PROCESS_MODE_DISABLED

func site_point(key:String)->Vector2:
	return site_box(key).get_center() if country_ready() else pin(0)

func site_box(key:String)->Rect2:
	return overview.marker_rect(key)

func between_maps()->bool:
	return zoom>FAR and zoom<1. and visiting==""

func country_ready()->bool:
	return is_instance_valid(overview) and overview.visible and zoom<=FAR and visiting==""

func site_at(at:Vector2)->String:
	if not country_ready():return ""
	for key in RegionCatalog.REGIONS:
		if site_box(key).has_point(at):return key
	return ""

func route_active()->bool:
	return route!=null and route.is_running()

func set_depth(v:float)->void:
	visit_depth=v
	if not vignette and visit_opacity()>0.001:
		vignette=preload("res://scripts/visit_life.gd").new()
		add_child(vignette)
	if vignette:vignette.sync()
	update_overview()
	queue_redraw()

func settle_visit(enter:bool)->void:
	if route_active():route.kill()
	clear_input()
	route=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var target:=1. if enter else 0.
	var duration:=lerpf(.18,VISIT_IN_TIME if enter else VISIT_OUT_TIME,absf(visit_depth-target))
	route.tween_method(set_depth,visit_depth,target,duration)
	if not enter:route.tween_callback(func():visiting="";update_overview();queue_redraw())

func set_atlas_log_zoom(v:float)->void:
	if zoom>=1. and v<0.:regional_origin=center
	zoom=FAR if is_equal_approx(v,log(FAR)) else exp(v)
	if zoom>=1.:center=regional_origin if snap_elapsed>=0. else Vector2.ZERO
	clamp_camera()
	queue_redraw()

func fly_to(key:String)->void:
	if not natural_only and is_instance_valid(app.atlas):app.atlas.road_focus=false
	if route_active() or app.atlas.blocking():return
	if key!="" and key!=app.model.state.region:
		visiting=key
		settle_visit(true)
		return
	clear_input()
	route=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	route.tween_method(set_atlas_log_zoom,log(zoom),0.,.28+.32*absf(log(zoom)))
	if key!="":route.tween_callback(func():
		if visible and app.world_map_open and app.can_switch_map():app.toggle_world_map())

func regional_view()->void:
	set_atlas_log_zoom(0.)

const PINE=preload("res://assets/village-outer-d0035/tree-02-wind-pine.png")
const LOGS=preload("res://assets/environment/fallen-logs.png")
const GROVE=preload("res://assets/environment/tree-v018.png")
const STONES=preload("res://assets/environment/rock-v018.png")
const LODGE=preload("res://assets/environment/hut-covered.png")
const ROUND=preload("res://assets/environment/hut-round.png")
const OVAL=preload("res://assets/environment/hut-oval.png")

func visit_prop(tex:Texture2D,pos:Vector2,width:float,alpha:float)->void:
	var dim:=tex.get_size()*width/tex.get_width()
	draw_set_transform(pos-Vector2(0,dim.y*.12),0.,Vector2(1.,.32))
	for j in 5:
		draw_circle(Vector2.ZERO,width*(.52-.055*j),Color(.14,.09,.018,.10*alpha),true,-1,true)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(tex,Rect2(pos-Vector2(dim.x*.5,dim.y*.97),dim),false,Color(1.,1.,1.,alpha))

# The map camera settles before the illustration fades in. Reverse the same
# phases when pinching back out, including when held at an intermediate scale.
func visit_opacity()->float:
	return smoothstep(.58,1.,visit_depth)

func draw_visit()->void:
	var alpha:=visit_opacity()
	if alpha<=0.:return

	var pos:=size*.5
	var k:=minf(size.x/960.,size.y/540.)
	var coastal:=visiting=="dongsam"
	if coastal:
		visit_prop(GROVE,pos+Vector2(-292,-65)*k,92*k,alpha)
		visit_prop(OVAL,pos+Vector2(-214,-32)*k,105*k,alpha)
		visit_prop(GROVE,pos+Vector2(181,-94)*k,54*k,alpha)
		visit_prop(ROUND,pos+Vector2(235,-68)*k,94*k,alpha)
		visit_prop(STONES,pos+Vector2(230,-20)*k,76*k,alpha)
	else:
		visit_prop(GROVE,pos+Vector2(223,-69)*k,83*k,alpha)
		visit_prop(STONES,pos+Vector2(166,-63)*k,95*k,alpha)
		visit_prop(STONES,pos+Vector2(225,-51)*k,60*k,alpha)
		visit_prop(PINE,pos+Vector2(-294,-33)*k,121*k,alpha)
		visit_prop(LODGE,pos+Vector2(-203,2)*k,102*k,alpha)
		visit_prop(OVAL,pos+Vector2(205,34)*k,114*k,alpha)
	visit_prop(STONES,pos+Vector2(-184,77)*k,54*k,alpha)
	visit_prop(ROUND if coastal else LODGE,pos+Vector2(-257,90 if coastal else 117)*k,126*k,alpha)
	visit_prop(GROVE,pos+Vector2(-358,103 if coastal else 154)*k,128*k,alpha)
	if not coastal:
		visit_prop(PINE,pos+Vector2(311,96)*k,107*k,alpha)
		visit_prop(STONES,pos+Vector2(304,103)*k,66*k,alpha)
		visit_prop(LOGS,pos+Vector2(-131,119)*k,54*k,alpha)


const LAND = preload("res://scripts/atlas212/land.png")
const PINS = [Vector2(.31,.50),Vector2(.56,.36),Vector2(.48,.68),Vector2(.83,.51)]
const HUTS = [preload("res://assets/chief-retouch/l4.png"),preload("res://assets/chief-retouch/l2.png"),preload("res://assets/chief-retouch/l1.png"),preload("res://assets/chief-retouch/l3.png")]
const FONT = preload("res://assets/fonts/NotoSerifKR-Result-Bold.ttf")
var mist:ColorRect
var label_box:=StyleBoxFlat.new()
func activate(value:bool)->void:
	if route_active():route.kill()
	visiting=""
	visit_depth=0.
	if vignette:vignette.sync()
	visible=value
	if is_instance_valid(overview):
		overview.hide()
		overview.process_mode=Node.PROCESS_MODE_DISABLED
		if not value:
			overview.queue_free()
			overview=null
	set_process_input(value)
	clear_input()
	if value:
		if not mist:
			zoom=1.0
			label_box.bg_color=Color("112427eb")
			label_box.set_border_width_all(1)
			label_box.set_corner_radius_all(9)
		size=Vector2(app.w,app.h)
		framing.configure(size)
		if not mist:
			mist=ColorRect.new()
			mist.show_behind_parent=true
			texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			mist.mouse_filter=MOUSE_FILTER_IGNORE
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://shaders/river_region.gdshader")
			mat.set_shader_parameter("art",LAND)
			mat.set_shader_parameter("relief",RELIEF)
			mat.set_shader_parameter("grass",app.world.terrain_art.GROUND)
			mist.material=mat
			add_child(mist)
		clamp_camera()
	queue_redraw()

func clear_input()->void:
	neighbor_hold=0.
	snap_elapsed=-1.
	wheel_wait=0.
	fingers.clear()
	pinch_site=""
	home_pinch=false
	mouse_down=false
	middle_down=false
	gesture_moved=false

func span()->Vector2:
	var base:=LAND.get_size()
	return base*maxf(size.x/base.x,size.y/base.y)

func clamp_camera()->void:
	update_overview()
	if zoom<1.:
		# Pull the home marker to its geographic location as the local map recedes.
		var home:=(location(0)-Vector2.ONE*.5)*span()
		var focus:=framing.project(locality())-size*.5
		var t:=smoothstep(0.,1.,log(zoom)/log(FAR))
		center=regional_origin.lerp(home-focus/zoom,t)
		if t>=1.:regional_origin=Vector2.ZERO
		return
	var cap:Vector2=(span()-size/zoom).max(Vector2.ZERO)*.5
	if not natural_only:cap=cap.max(size*.075)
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

func scouting(i:int)->bool:
	return i in [1,2] and is_instance_valid(app.atlas) and app.atlas.selecting()

func ferry_route(amount:float)->PackedVector2Array:
	var a:=pin(int(app.model.state.river_neighbor))
	var b:=pin(3)
	var track:=PackedVector2Array()
	for k in 33:
		var f:=amount*k/32.
		var bend:=-sin(f*PI)*.045+sin(f*TAU)*.026
		track.append(a.lerp(b,f)+a.direction_to(b).orthogonal()*a.distance_to(b)*bend)
	return track

func tag_rect(i:int)->Rect2:
	var w:=118. if i==0 else (142. if i==1 else 118.)
	if scouting(i):w+=60.
	var pos:=pin(i)+Vector2(-w*.5,24.*zoom)
	if i==2 and scouting(i) and pos.y+33.>size.y-app.safe.y-app.atlas.scale.y*128.:
		pos=pin(i)+Vector2(66.*zoom,-12.)
		if pos.x+w>size.x-app.safe.x-20.:pos.x=pin(i).x-w-66.*zoom
	if i==3 and zoom<=1.01:
		pos.x=minf(pos.x,size.x-w-app.safe.x-14.)
	return Rect2(pos,Vector2(w,33))

func home_tag()->Rect2:
	return tag_rect(0)

var tags:Array[StyleBoxFlat]=[]
func draw_tag(i:int,title:String,rise:float)->void:
	if tags.is_empty():
		for is_home in [true,false]:
			var border:=StyleBoxFlat.new()
			border.bg_color=Color("102b38f5" if is_home else "292219e8")
			border.border_color=Color("ffdb83" if is_home else "d2b380")
			border.set_border_width_all(1)
			border.set_corner_radius_all(6)
			border.corner_detail=6
			border.shadow_size=3
			border.shadow_offset=Vector2(0,2)
			border.shadow_color=Color("110e0a6b")
			tags.append(border)
	var main:bool=i==0 or ((i!=app.atlas.supply_site or app.atlas.pact_time()>.68) and ((known() and i==int(app.model.state.river_neighbor)) or (i==3 and app.atlas.orders.integrated())))
	var box:=tag_rect(i)
	box.position.y+=6.*(1.-rise)
	var a:=Color(1,1,1,rise)
	var skin:=tags[0 if main else 1]
	skin.bg_color=Color("102b38f5" if main else "292219e8")*a
	skin.border_color=Color("ffdb83" if main else "d2b380")*a
	skin.shadow_color=Color("110e0a6b")*a
	draw_style_box(skin,box)
	draw_line(box.position+Vector2(6,2),box.position+Vector2(box.size.x-6,2),Color("ffe7a033")*a,1.,true)
	var color:=Color("ffe8aa" if main else "fff1d9")*a
	for side in [-1,1]:
		var q:=box.get_center()+Vector2(side*(box.size.x*.5-10.),0.)
		draw_colored_polygon(PackedVector2Array([q+Vector2(-2.6,0),q+Vector2(0,-3.4),q+Vector2(2.6,0),q+Vector2(0,3.4)]),skin.border_color)
	var font:Font=app.atlas.bold
	var font_size:=17 if main else 16
	if scouting(i):
		var divider:=box.end.x-80.
		draw_line(Vector2(divider,box.position.y+7),Vector2(divider,box.end.y-7),Color("b0875d")*a)
		var troop_count:=int(app.atlas.orders.rules.defenders[i-1])
		draw_string(font,box.position+Vector2(0,22.5),title,HORIZONTAL_ALIGNMENT_CENTER,box.size.x-70,16,color)
		draw_string(font,Vector2(divider+1,box.position.y+22.5),"수비 %d"%troop_count,HORIZONTAL_ALIGNMENT_CENTER,66,16,Color("ffbc86")*a)
		return
	draw_string(font,box.position+Vector2(0,22.5),title,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,font_size,color)


func enter_village(at:Vector2)->void:
	if not visible or app.modal or app.map_transition_active:return
	if visiting!="" or snap_elapsed>=0. or (zoom<1. and not country_ready()):return
	if zoom<.76:
		var key:=site_at(at)
		if key!="":
			if overview.selected==key and overview.panel_visible:fly_to(key)
			else:overview.select_region(key)
		elif zoom>.113 and at.distance_to(pin(0))<80.:fly_to("")
		return
	if app.atlas.selecting():
		app.atlas.pick(at)
		return
	if not natural_only and app.atlas.touch_party(at):return
	if home_tag().has_point(at):
		app.toggle_world_map()
		return
	if known():
		var joined:=int(app.model.state.river_neighbor)
		if at.distance_to(pin(3))<48. or tag_rect(3).has_point(at):
			record_site(3)
			return
		if at.distance_to(pin(joined))>65. and not tag_rect(joined).has_point(at):
			var track:=ferry_route(1.)
			for j in range(1,track.size()):
				if at.distance_to(Geometry2D.get_closest_point_to_segment(at,track[j-1],track[j]))<12.:
					record_site(3)
					return
	for i in (4 if known() else 3):
		if at.distance_to(pin(i))>clampf(zoom*68.,45.,126.) and not tag_rect(i).has_point(at):continue
		if i==0:app.toggle_world_map()
		elif i==3:record_site(3)
		elif app.atlas.enabled() and not known():app.atlas.inspect(i)
		elif known():record_site(i)
		else:
			app.story_prompt("neighbor","이웃 마을","이웃과 합류해 강나루까지 길을 열까요?",[
				{"text":"취소","action":app.close_modal},
				{"text":"합류","action":join_neighbor.bind(i),"primary":true}
			],false,true,false,Vector2(510,270))
		return

func integrate_river(serial:int)->void:
	if not visible:return
	app.close_modal()
	var stock:Dictionary=app.model.state
	if not app.atlas.orders.integrate_river(serial):
		if not app.atlas.orders.integrated():app.toast("강나루 통합을 저장하지 못했습니다.")
		return
	union_celebration(3,stock)

func union_celebration(site:int,previous:Dictionary)->void:
	app.audio.cue("field_oath")
	app.atlas.celebrate(site,previous)
	queue_redraw()

func join_neighbor(i:int,serial:=-1)->void:
	if not visible or known() or i not in [1,2]:return
	app.close_modal()
	var stock:Dictionary=app.model.state
	if app.atlas.enabled():
		if not app.atlas.orders.ally(i,serial):
			app.toast("합류 기록을 확인해 주세요.")
			return
		union_celebration(i,stock)
		return
	# Preserve early exploration. There is no expedition reward in this path.
	var state:Dictionary=stock.duplicate(true)
	state.river_neighbor=i
	if not app.model.commit(state):
		app.toast("합류를 저장하지 못했습니다.")
		return
	app.atlas.joining=2.6
	app.audio.cue("field_oath")
	offer_chapter_six.call_deferred()
	queue_redraw()

func offer_chapter_six()->void:
	if not visible or not known() or app.modal or not app.world_map_open:return
	if not app.atlas.enabled():
		app.toast(app.chapter_six_lock())
		return
	if app.atlas.orders.phase()!="idle" and not app.atlas.orders.integrated():return
	app.atlas.open_page("chapter")

func accept_chapter_six()->bool:
	if not known() or not visible or app.modal or app.atlas.page!="chapter" or app.chapter_six_lock(true)!="":return false
	return true

# The frontier, roads and effects are behind map props. The tag remains the input target.
func land_claims():
	var hud=app.atlas
	var base:int=hud.orders.base_index()
	var closed:bool=hud.orders.integrated()
	var sea:bool=hud.supply_site==3
	var t:float=hud.pact_time()
	var growth:float=smoothstep(.7,2.24,t)
	var on:float=smoothstep(.73,.99,zoom)*smoothstep(.79,.99,bridge)
	if visiting!="" or not hud.enabled():on=0.
	if hud.orders.phase() in ["fight","ready","won"]:on*=.32
	var m:ShaderMaterial=mist.material
	m.set_shader_parameter("border_strength",on)
	if on<=0.:return
	m.set_shader_parameter("hold_a",location(1))
	m.set_shader_parameter("hold_b",location(2))
	m.set_shader_parameter("hold_c",location(3))
	m.set_shader_parameter("reach",Vector2(1. if sea else growth,growth if closed else 0.))
	var side:float=1. if sea else smoothstep(.47,.78,t)
	m.set_shader_parameter("pact",Vector2(side if base==1 else 0.,side if base==2 else 0.))
	m.set_shader_parameter("river_enemy",1.-smoothstep(.47,.78,t) if closed else smoothstep(1.65,2.08,t))
	m.set_shader_parameter("conquest_glint",smoothstep(.73,1.,t)*(1.-smoothstep(1.2,2.5,t)))

func trade_line(path:PackedVector2Array,share:float,ours:bool,packet:float):
	if share<.002 or path.size()<2:return
	var coords:=PackedVector2Array()
	var last:=share*(path.size()-1)
	for i in range(1+floori(last)):coords.append(path[i])
	if last<path.size()-1 and fposmod(last,1.)>.0001:coords.append(path[floori(last)].lerp(path[ceili(last)],fposmod(last,1.)))
	if coords.size()<2:return
	var ink:=Color("17333ba9") if ours else Color("663417a9")
	var rim:=Color("9ae4e0") if ours else Color("ffda8b")
	var k:=clampf(zoom,.7,1.6)
	draw_polyline(coords,ink,5.6*k,true)
	if ours:draw_polyline(coords,rim,2.35*k,true)
	else:
		for i in range(1,coords.size(),2):draw_line(coords[i-1],coords[i],rim,2.6*k,true)
	for i in range(4,coords.size()-2,6):
		draw_circle(coords[i],2.5*k,ink,true,-1,true)
		draw_circle(coords[i],1.6*k,Color("ffecb8"),true,-1,true)
	if packet>=0. and packet<1.:
		var q:=packet*(path.size()-1)
		var tip:=path[floori(q)].lerp(path[ceili(q)],fposmod(q,1.))
		for i in range(7,0,-1):
			draw_circle(tip,(float(i)*1.72+1.)*k,Color(1.,.79,.29,.07),true,-1,true)
		draw_circle(tip,3.7*k,Color("fff8d3"),true,-1,true)

func routes53():
	var hud=app.atlas
	var t:float=hud.pact_time()
	var final:bool=hud.orders.integrated()
	var first:float=1. if final else smoothstep(.9,1.96,t)
	var second:float=1. if final else smoothstep(1.84,2.86,t)
	var home:=pin(0)
	var ally:=pin(hud.orders.base_index())
	var path:=PackedVector2Array()
	for i in 33:
		var f:=float(i)/32.
		path.append(home.lerp(ally,f)+home.direction_to(ally).orthogonal()*sin(f*PI)*24.*zoom)
	var send:=smoothstep(2.06 if final else 1.87,3.02 if final else 2.85,t)
	var next:=smoothstep(.89,2.06,t)
	trade_line(path,first,true,first if first<1. else (1.-send if send>0. and send<1. else -1.))
	trade_line(ferry_route(1.),second,final and t>.7,second if second<1. else (1.-next if final and next>0. and next<1. else -1.))

func claim_halo(at:Vector2,site:int):
	var t:float=app.atlas.pact_time()
	if site!=app.atlas.supply_site or t<.58 or t>=2.32:return
	var u:=smoothstep(.58,2.32,t)
	var k:=zoom
	var opacity:=smoothstep(.58,.78,t)*(1.-u)
	var hit:=at+Vector2(0.,9.)*k
	for sign_i in 3:
		var rad:float=(31.+u*81.-float(sign_i)*5.)*k
		draw_arc(hit,rad,.0,TAU,68,Color(1.,.86,.45,opacity*[.82,.31,.14][sign_i]),k*[1.8,3.,8.][sign_i],true)
	for j in 21:
		var dir:=Vector2.from_angle(j*2.39996)
		var p:=hit+dir*(32.+(46.+float(j%6)*6.)*u)*k
		var s:=k*(1.4+float(j%3))*(1.-u)
		draw_line(p-Vector2(0,s),p+Vector2(0,s),Color(1,.95,.64,opacity),1.6,true)
		draw_line(p-Vector2(s*.75,0),p+Vector2(s*.75,0),Color(1,.85,.43,opacity),1.1,true)


func draw_region()->void:
	if not visible or not mist:return
	if is_instance_valid(app.atlas) and not app.map_transition_active:app.atlas.queue_redraw()
	mist.size=size
	mist.position=Vector2.ZERO
	mist.material.set_shader_parameter("land_scale",size/(span()*zoom))
	mist.material.set_shader_parameter("land_center",Vector2.ONE*.5+center/span())
	mist.material.set_shader_parameter("bridge",bridge)
	mist.material.set_shader_parameter("home",pin(0)/size)
	land_claims()
	mist.material.set_shader_parameter("view",size)
	mist.material.set_shader_parameter("origin",app.model.building_position("chief"))
	mist.material.set_shader_parameter("unit",.085*zoom)
	mist.material.set_shader_parameter("open",known())
	mist.material.set_shader_parameter("locality",locality())
	mist.material.set_shader_parameter("ratio",zoom/FAR*framing.factor)
	mist.material.set_shader_parameter("regional",smoothstep(.19,.95,zoom))
	mist.material.set_shader_parameter("focus",smoothstep(.04,.58,visit_depth))
	mist.material.set_shader_parameter("coastal",visiting=="dongsam")
	mist.material.set_shader_parameter("destination",RegionCatalog.REGIONS[visiting].point if visiting!="" else locality())
	if visiting!="":
		draw_visit()
		return

	if zoom<=COUNTRY_EDGE:return
	var labels:Array=[RegionCatalog.REGIONS[app.model.state.region].name,"강 건너 마을","산들 마을","강나루"]
	if zoom<.76:
		var far:=(1.-smoothstep(.35,.76,zoom))*smoothstep(COUNTRY_EDGE,.171,zoom)
		var pos:=pin(0)
		draw_circle(pos,10.*far,Color("402f21"))
		draw_circle(pos,7.*far,Color("ffd470"))
		draw_circle(pos,15.*far,Color("ffeab7"),false,2.,true)
		var label:=Rect2(pos+Vector2(-175.,-20.),Vector2(146,40))
		label_box.bg_color=Color("112427eb")*Color(1.,1.,1.,far)
		label_box.border_color=Color("ffce65")*Color(1.,1.,1.,far)
		draw_style_box(label_box,label)
		draw_string(FONT,label.position+Vector2(0,27),labels[0],HORIZONTAL_ALIGNMENT_CENTER,146,18,Color("fff1d4")*Color(1.,1.,1.,far))
		if zoom<=.34:return
	if known() and bridge>.86 and zoom>=.76:routes53()
	var detail:=smoothstep(.34,.79,zoom)
	for i in (4 if known() else 3):
		var at:=pin(i)
		if i!=0 and app.atlas.orders.phase() in ["ready","won","fight"] and i!=app.atlas.orders.record().target:
			var field:Vector2=app.atlas.field_anchor(app.atlas.to_local(pin(int(app.atlas.orders.record().target))))
			var delta:Vector2=app.atlas.to_local(at)-field
			if absf(delta.x)<213. and delta.y>-200. and delta.y<100.:continue
		if i==3 and not app.atlas.orders.integrated() and app.atlas.pact_time()<2.61:continue
		if zoom>=.76 and known() and (i==app.atlas.orders.base_index() or (i==3 and app.atlas.orders.integrated())):
			claim_halo(at,i)
		if i==0:
			app.atlas.village(self,at,zoom,detail)
		elif bridge<.48:continue
		elif i==3:
			var reveal:float=1. if app.atlas.orders.integrated() else smoothstep(2.61,2.9,app.atlas.pact_time())
			if reveal<.02:continue
			var dim:=Vector2(86,76)*zoom*detail*reveal
			draw_texture_rect(HUTS[2],Rect2(at-dim*.5,dim),false)
			if known():
				draw_set_transform(at,0.,Vector2.ONE*zoom*detail*.34*reveal)
				app.atlas.standard(self,Vector2(-57,-135),app.atlas.orders.integrated(),3)
				draw_set_transform(Vector2.ZERO)
		else:
			var ally:=known() and i==int(app.model.state.river_neighbor)
			app.atlas.town(self,at,zoom*detail*smoothstep(.48,.84,bridge),false,ally,i)
		if bridge<.84 or zoom<.76:continue
		if not Rect2(Vector2.ZERO,size).encloses(tag_rect(i)):continue
		if app.atlas.pending_six and (app.atlas.pact_time()<2.72 or tag_rect(i).end.y>size.y-122.*app.atlas.scale.y-app.safe.y):continue
		var rise:=smoothstep(.84,1.,bridge)*smoothstep(.76,.98,zoom)
		if app.atlas.orders.phase() in ["fight","ready","won"]:continue
		# The march timer identifies the route. Keep both endpoints clear of labels.
		if app.atlas.orders.phase() in ["out","back"]:continue
		draw_tag(i,labels[i],rise)
