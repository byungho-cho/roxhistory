class_name RegionSelection
extends Control

const BASE:=RegionCatalog.BASE
const REGIONS:=RegionCatalog.REGIONS
var app:Node
var atlas_map:Control
var selected:="amsa"
var camera:=RegionCamera.new()
var zoom:float:
	get:return camera.zoom
	set(value):camera.zoom=value
var pan:Vector2:
	get:return camera.pan
	set(value):camera.pan=value
var factor:float:
	get:return camera.factor
var ui_factor:=1.0
var origin:=Vector2.ZERO
var ui_root:Control
var details:RegionPanel
var title_label:Label
var era_label:Label
var intro_label:Label
var symbol:TextureRect
var food:TextureRect
var start_button:DemoButton
var markers:RegionMarkers
var map_surface:TextureRect
var panel_visible:=true
var ambience:RegionAmbience
var motion:Tween
var fingers:={}
var moved:=false
var multi:=false
var pinch_distance:=1.0
var pinch_zoom:=1.0
var pinch_anchor:=Vector2.ZERO
var saved:={}
var selection_count:=0
var reopen:DemoButton
var approach:=0.0
var manual_camera:=false
var arm_delay:=0.0
const ARM_TIME:=.48

var opening:Node2D
var tour
var reveal_age:=0.0
var kindle:=1.0
var card_home:Vector2

func first_look() -> void:
	opening=preload("res://scripts/settlement_opening.gd").new()
	opening.view=self
	add_child(opening)
	move_child(opening,ui_root.get_index())
	card_home=details.position
	_advance_opening(0.0)

func _advance_opening(delta:float) -> void:
	reveal_age+=minf(delta,.08)
	opening.time=reveal_age
	opening.queue_redraw()
	kindle=smoothstep(.31,.92,reveal_age)
	markers.modulate.a=smoothstep(.19,.57,reveal_age)
	ui_root.modulate.a=smoothstep(.36,.79,reveal_age)
	var a:=smoothstep(.68,1.15,reveal_age)
	details.modulate.a=a
	details.position=card_home+Vector2(0,23*(1-a))
	if reveal_age>=1.15:_finish_opening()

func _finish_opening() -> void:
	if not is_instance_valid(opening):return
	opening.queue_free();opening=null
	kindle=1.0
	markers.modulate.a=1.0
	ui_root.modulate.a=1.0
	details.modulate.a=1.0
	details.position=card_home

func _process(delta:float) -> void:
	if is_instance_valid(opening) and app.application_active and not app.modal:_advance_opening(delta)
	if arm_delay<=0 or not app.application_active or app.modal:return
	arm_delay=maxf(0,arm_delay-delta)
	if arm_delay<=0:
		start_button.clear()
		start_button.mouse_filter=Control.MOUSE_FILTER_STOP if panel_visible else Control.MOUSE_FILTER_IGNORE
		start_button.focus_mode=Control.FOCUS_ALL
		start_button.modulate=Color.WHITE

func _guard_start() -> void:
	arm_delay=ARM_TIME
	start_button.clear()
	start_button.release_focus()
	start_button.mouse_filter=Control.MOUSE_FILTER_IGNORE
	start_button.focus_mode=Control.FOCUS_NONE
	start_button.modulate=Color(.84,.80,.76,.85)

func _init(owner_app:Node,snapshot_state:Dictionary={}) -> void:
	app=owner_app;saved=snapshot_state;name="RegionSelection"

func _ready() -> void:
	size=Vector2(app.w,app.h);mouse_filter=Control.MOUSE_FILTER_IGNORE;clip_contents=true
	camera.configure(size)
	ui_factor=minf(size.x/BASE.x,size.y/BASE.y);origin=(size-BASE*ui_factor)*.5
	map_surface=FigmaArt.picture(self,"94b86.png",Rect2(camera.pan,BASE*factor))
	# Figma uses cover, retaining the source aspect ratio (1672 x 941).
	map_surface.modulate=Color(.89,.915,.935)
	map_surface.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ambience=RegionAmbience.new(self);add_child(ambience)
	markers=RegionMarkers.new(self);add_child(markers)
	ui_root=Control.new();ui_root.name="FixedMapUI";ui_root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui_root.position=origin;ui_root.scale=Vector2.ONE*ui_factor;add_child(ui_root)
	var back:=FigmaArt.button(ui_root,"back",Rect2(35,29,73,73),"",atlas_map.regional_flight if atlas_map else app.go_back,app);back.name="RegionBack";back.set_meta("semantic_text","뒤로가기")
	var heading:=FigmaArt.text(ui_root,"첫 터전을 찾아서",Rect2(126,31,293,55),37,FigmaArt.TITLE,Color("ffe5ab"),false)
	heading.name="RegionHeading"
	heading.add_theme_color_override("font_outline_color",Color("352114"))
	heading.add_theme_constant_override("outline_size",8)
	var subtitle:=FigmaArt.text(ui_root,"터전을 눌러 둘러보세요",Rect2(126,84,300,35),23,FigmaArt.BODY,Color("fff7dc"),false)
	subtitle.add_theme_color_override("font_outline_color",Color("172b39"))
	subtitle.add_theme_constant_override("outline_size",5)
	var guide:=DemoButton.new()
	guide.name="RegionHelp"
	guide.position=Vector2(1411,29)
	guide.size=Vector2(73,73)
	guide.accessibility_name="게임 안내"
	guide.set_meta("semantic_text","게임 안내")
	for mode in ["normal","hover","pressed","disabled","focus"]:guide.add_theme_stylebox_override(mode,StyleBoxEmpty.new())
	ui_root.add_child(guide)
	preload("res://scripts/story_medal.gd").attach(guide,false,true)
	guide.pressed.connect(app.show_about)
	var compass:=FigmaArt.picture(ui_root,"compass",Rect2(1501,43,55,60))
	compass.name="RegionCompass"
	var north:=FigmaArt.text(ui_root,"N",Rect2(1516.5,28,24,20),17,FigmaArt.NOTO,Color("fcf4d8"))
	details=RegionPanel.new(app);details.selector=self;ui_root.add_child(details);details.position=Vector2(1145,311)
	title_label=details.title_label;era_label=details.era_label;intro_label=details.intro_label;symbol=details.symbol;start_button=details.start_button
	var reset:=FigmaArt.button(ui_root,"reset",Rect2(35,792,73,73),"",restore,app);reset.name="MapReset";reset.set_meta("semantic_text","선택을 유지하고 전체 지도로 복원")
	for old in reset.get_children():old.hide()
	reset.accessibility_name="지도 전체 보기"
	preload("res://scripts/story_medal.gd").attach(reset,true)
	reset.enable_art_feedback()
	for label in [subtitle,north]:
		label.add_theme_color_override("font_shadow_color",Color(0,0,0,.65));label.add_theme_constant_override("shadow_offset_y",2)
	# Design padding already covers ordinary displays. Add only real/custom insets.
	var inset:Vector2=app.safe if app.safe.x>24 or app.safe.y>18 else Vector2.ZERO
	var left_shift:float=(maxf(inset.x,35*ui_factor)-origin.x)/ui_factor-35
	var top_shift:float=(maxf(inset.y,29*ui_factor)-origin.y)/ui_factor-29
	for item in [back,heading,subtitle]:item.position+=Vector2(left_shift,top_shift)
	if size.x/size.y<1.52:
		subtitle.hide()
		heading.add_theme_font_size_override("font_size",34)
		heading.position.y-=5*ui_factor
	var right_shift:float=(size.x-maxf(inset.x,25*ui_factor)-origin.x)/ui_factor-1575
	for item in [guide,compass,north,details]:item.position.x+=right_shift
	for item in [guide,compass,north]:item.position.y+=top_shift
	var bottom_shift:float=(size.y-maxf(inset.y,35*ui_factor)-origin.y)/ui_factor-865
	reset.position+=Vector2(left_shift,bottom_shift)
	details.position.y=(size.y-maxf(inset.y,45*ui_factor)-origin.y)/ui_factor-details.size.y
	if atlas_map:
		heading.text="마을 둘러보기"
		subtitle.text="한 번 더 누르면 마을로 이동합니다"
		subtitle.size.x=430
	reopen=FigmaArt.button(ui_root,"gold",Rect2(details.position+Vector2(102,469),Vector2(328,75)),REGIONS[home_key()].name+" 보기",focus_home,app)
	reopen.name="ReopenAmsa";reopen.enable_art_feedback()
	details.visibility_changed.connect(func():reopen.visible=not panel_visible and not details.visible)
	if not saved.is_empty():
		selected=saved.get("selected","amsa")
		panel_visible=saved.get("panel_visible",true)
		if not REGIONS.has(selected):selected="amsa"
		zoom=clampf(saved.get("zoom",1.0),1,2);pan=bounded(size*.5-saved.get("center",BASE*.5)*factor*zoom,zoom)
		if saved.get("overview",false) and is_equal_approx(zoom,1):pan=camera.overview_pan()
	refresh();details.set_shown(panel_visible,false);reopen.visible=not panel_visible
	manual_camera=saved.get("manual_camera",false)
	if saved.get("arming",false):_guard_start()
	if not atlas_map:app.audio.region_site=selected
	for button in [back,guide,reset]:button.enable_art_feedback()
	if not atlas_map:
		tour=preload("res://scripts/tour161.gd").new()
		add_child(tour)
		tour.build(self,subtitle)
	trace_state("ready")

func update_markers() -> void:
	map_surface.position=pan;map_surface.size=BASE*factor*zoom
	markers.refresh()

func refresh() -> void:
	details.show_region(selected);food=details.food;update_markers()

func map_point(key:String) -> Vector2:
	# Separate nearby artwork at overview scale. The underlying region coordinates stay fixed.
	var offset:Vector2
	var compact:=1.-smoothstep(1.44,1.77,size.aspect())
	match key:
		"jeongok":offset=Vector2(10,68+52*compact)
		"amsa":offset=Vector2(101,108+30*compact)
		"dongsam":offset=Vector2(-35-18*compact,-26)
	# Offset only the map artwork and the controls attached to it.
	return camera.project(REGIONS[key].point)+offset*ui_factor*(1.-smoothstep(1.08,2.,zoom))
func marker_rect(key:String) -> Rect2:return markers.hit_rect(key)
func bounded(value:Vector2,scale_value:float) -> Vector2:return camera.bounded(value,scale_value)
func pose(value:float,position_value:Vector2) -> void:
	camera.pose(value,position_value);update_markers()

func trace_state(reason:String) -> void:
	if not app.test_mode:return
	var markers:Dictionary={}
	for key in REGIONS:
		var rect=marker_rect(key);markers[key]=[rect.position.x,rect.position.y,rect.size.x,rect.size.y]
	var reset=ui_root.get_node("MapReset").get_global_rect();var start=start_button.get_global_rect()
	print("REGION_STATE "+JSON.stringify({"reason":reason,"selected":selected,"zoom":zoom,"pan":[pan.x,pan.y],"size":[size.x,size.y],"markers":markers,"reset":[reset.position.x,reset.position.y,reset.size.x,reset.size.y],"start":[start.position.x,start.position.y,start.size.x,start.size.y],"playable":not start_button.disabled,"panel_visible":panel_visible,"touches":fingers.size(),"ticks_ms":Time.get_ticks_msec()}))

func animate_to(value:float,position_value:Vector2,seconds:float) -> void:
	if motion and motion.is_valid():motion.kill()
	var initial_zoom=zoom;var initial_pan=pan
	motion=create_tween();motion.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_method(func(t:float):pose(lerpf(initial_zoom,value,t),initial_pan.lerp(position_value,t)),0.0,1.0,seconds)
	motion.tween_callback(func():trace_state("animation_end"))

func select_region(key:String) -> void:
	_finish_opening()
	if not REGIONS.has(key):return
	if motion and motion.is_valid():motion.kill()
	reopen.hide()
	selected=key
	selection_count+=1
	panel_visible=true
	markers.trigger_selection()
	refresh()
	details.set_shown(true)
	if arm_delay>0:_guard_start()
	app.audio.region_site=key
	app.audio.cue("select")
	trace_state("selected")

func collapse_card() -> void:
	panel_visible=false;details.set_shown(false)
	app.audio.cue("popup_close")

func inspect_site(key:String) -> void:
	select_region(key)
	if manual_camera:return
	# Keep all three sites accessible. A manual pinch or drag takes precedence.
	var target:=minf(1.09 if size.x/size.y>=1.52 else 1.055,(size.y-64*ui_factor)/(633*factor))
	if target<=1.0:return
	var dest:Vector2=camera.overview_pan()-REGIONS[key].point*factor*(target-1.0)
	# Portrait-like tablets put the header over the northern marker and card by the coast.
	var header_space:=85.0 if size.aspect()<1.52 else 14.0
	# Reserve the heading and subtitle even when the coast is selected.
	var heading_limit:=524*ui_factor-510*factor*target
	if size.aspect()>=1.76:
		dest.x=maxf(dest.x,heading_limit)
	else:
		header_space=159.0-52.0*(1.-smoothstep(1.44,1.77,size.aspect()))
	var low:float=(header_space+112)*ui_factor-138*factor*target
	var right_bound:float=details.get_global_rect().position.x-112*ui_factor-967*factor*target
	dest.x=minf(dest.x,right_bound)
	var high:=size.y-53*ui_factor-633*factor*target
	if low>high:return
	dest.y=clampf(dest.y,low,high)
	animate_to(target,bounded(dest,target),.38)

func home_key()->String:
	return app.model.state.region if atlas_map else "amsa"

func focus_home() -> void:
	manual_camera=false
	select_region(home_key())
	_guard_start()
	if not pan.is_equal_approx(camera.overview_pan()) or zoom!=1:
		animate_to(1.0,camera.overview_pan(),.38)

func depart() -> void:
	_finish_opening()
	cancel_input()
	app.audio.start_settlement_fade()
	var dest:=minf(2,zoom*1.74)
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(self,"approach",1.0,.52)
	animate_to(dest,bounded(size*Vector2(.49,.48)-REGIONS.amsa.point*factor*dest,dest),.52)
	var out:=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	out.tween_property(ui_root,"modulate:a",0.0,.29)

func restore() -> void:
	manual_camera=false;cancel_input();animate_to(1.0,camera.overview_pan(),0.5)

func snapshot() -> Dictionary:return {"manual_camera":manual_camera,"arming":arm_delay>0,"selected":selected,"zoom":zoom,"center":(size*.5-pan)/(factor*zoom),"panel_visible":panel_visible,"overview":is_equal_approx(zoom,1) and pan.is_equal_approx(camera.overview_pan())}

func cancel_input() -> void:
	fingers.clear();moved=false;multi=false
	if is_instance_valid(details):details.finish_motion()
	if is_instance_valid(markers):markers.settle()
	if is_instance_valid(ui_root):
		for button in ui_root.find_children("*","Button",true,false):
			if button is DemoButton:button.clear()
	if motion and motion.is_valid():motion.kill()

func ui_hit(at:Vector2) -> bool:
	if app.modal:return true
	if panel_visible and details.get_global_rect().has_point(at):return true
	for control in ui_root.find_children("*","Button",true,false):
		if not panel_visible and details.is_ancestor_of(control):continue
		if control.is_visible_in_tree() and control.get_global_rect().has_point(at):return true
	return ui_root.get_node("RegionHeading").get_global_rect().grow(12*ui_factor).has_point(at)

func begin_pointer(index:int,at:Vector2) -> void:
	if fingers.is_empty():moved=false;multi=false
	var owned=not ui_hit(at)
	fingers[index]={"at":at,"start":at,"owned":owned,"pan":pan}
	if owned and motion and motion.is_valid():motion.kill()
	if fingers.size()>=2:
		multi=true;moved=true
		var pair=fingers.values()
		if pair.size()==2 and pair[0].owned and pair[1].owned:
			pinch_distance=maxf(1,pair[0].at.distance_to(pair[1].at));pinch_zoom=zoom;pinch_anchor=((pair[0].at+pair[1].at)*.5-pan)/(factor*zoom)

func move_pointer(index:int,at:Vector2) -> void:
	if not fingers.has(index):return
	fingers[index].at=at
	if fingers.size()==2:
		var pair=fingers.values()
		if pair[0].owned and pair[1].owned:
			manual_camera=true
			var next_zoom=clampf(pinch_zoom*pair[0].at.distance_to(pair[1].at)/pinch_distance,1,2)
			pose(next_zoom,(pair[0].at+pair[1].at)*.5-pinch_anchor*factor*next_zoom)
	elif fingers.size()==1 and fingers[index].owned:
		var delta:Vector2=at-fingers[index].start
		if delta.length()>8:moved=true;manual_camera=true
		if moved:pose(zoom,fingers[index].pan+delta)

func end_pointer(index:int,at:Vector2) -> void:
	if not fingers.has(index):return
	var tap:bool=fingers[index].owned and not moved and not multi and at.distance_to(fingers[index].start)<=8
	fingers.erase(index)
	if tap and fingers.is_empty():
		for key in REGIONS:
			if markers.contains(key,at):
				select_region(key)
				if not atlas_map and is_instance_valid(tour) and tour.offer(key):
					app.show_era("site",["jeongok","dongsam","amsa"].find(key))
				break
		# Empty map taps retain the selected card; only its explicit close dismisses it.
	for id in fingers:fingers[id].start=fingers[id].at;fingers[id].pan=pan
	if fingers.size()==2:
		var pair=fingers.values()
		pinch_distance=maxf(1,pair[0].at.distance_to(pair[1].at));pinch_zoom=zoom;pinch_anchor=((pair[0].at+pair[1].at)*.5-pan)/(factor*zoom)
	if fingers.is_empty():trace_state("gesture_end")

func _input(event:InputEvent) -> void:
	if atlas_map or app.screen!="region" or is_instance_valid(app.intro_cloud) or is_instance_valid(app.era_view):return
	if is_instance_valid(opening) and ((event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed):
		var hidden_card:=details.modulate.a<.65 and details.get_global_rect().grow(30*ui_factor).has_point(event.position)
		_finish_opening()
		if hidden_card:
			get_viewport().set_input_as_handled();return
	if event is InputEventMouseButton and event.pressed and event.ctrl_pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and not ui_hit(event.position):
		if motion and motion.is_valid():motion.kill()
		manual_camera=true
		var anchor:Vector2=(event.position-pan)/(factor*zoom)
		var next_zoom:=clampf(zoom*(1.12 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1/1.12),1,2)
		pose(next_zoom,event.position-anchor*factor*next_zoom);get_viewport().set_input_as_handled();trace_state("wheel")
		return
	if event is InputEventScreenTouch:
		if event.pressed:begin_pointer(event.index,event.position)
		else:end_pointer(event.index,event.position)
	elif event is InputEventScreenDrag:move_pointer(event.index,event.position)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.device!=-1:
		if event.pressed:begin_pointer(-10,event.position)
		else:end_pointer(-10,event.position)
	elif event is InputEventMouseMotion and event.device!=-1:move_pointer(-10,event.position)
