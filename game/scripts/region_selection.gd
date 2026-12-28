class_name RegionSelection
extends Control

const BASE:=RegionCatalog.BASE
const REGIONS:=RegionCatalog.REGIONS
var app:Node
var atlas_map:Control
var selected:="amsa"
const Atlas=preload("res://atlas263/atlas.gd")
var markers:Atlas
var zoom:float:
	get:return markers.camera.z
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
var panel_visible:=false
var saved:={}
var selection_count:=0
var reopen:DemoButton
var suppress_story:=false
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
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter=Control.MOUSE_FILTER_IGNORE;clip_contents=true
	ui_factor=maxf(.01,minf(size.x/1280.,size.y/720.))
	origin=(size-Atlas.SIZE*ui_factor)*.5
	var bg=ColorRect.new()
	bg.color=Color("051820")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(bg)
	markers=Atlas.new()
	markers.position=origin
	markers.size=Atlas.SIZE
	markers.scale=Vector2.ONE*ui_factor
	add_child(markers)
	markers.reduced_motion=app.reduced_ui_motion()
	markers.external_era=0
	markers.blocked=input_blocked
	var current=int(atlas_map!=null and app.model.era_phase()=="done")
	markers.opened_era=current
	markers.start_at(saved.get("era263",current),current==0)
	if saved.has("camera263"):markers.set_camera(saved.camera263)
	ui_root=Control.new()
	ui_root.name="FixedMapUI"
	ui_root.mouse_filter=MOUSE_FILTER_IGNORE
	ui_root.position=origin
	ui_root.scale=Vector2.ONE*ui_factor
	add_child(ui_root)
	var back=FigmaArt.button(ui_root,"back",Rect2(22,17,72,72),"",atlas_map.regional_flight if atlas_map else app.go_back,app)
	back.name="RegionBack"
	back.accessibility_name="뒤로가기"
	back.enable_art_feedback()
	details=RegionPanel.new(app)
	details.selector=self
	ui_root.add_child(details)
	details.scale=Vector2.ONE*.78
	details.position=Vector2(915,155)
	title_label=details.title_label
	era_label=details.era_label
	intro_label=details.intro_label
	symbol=details.symbol
	start_button=details.start_button
	selected=saved.get("selected",home_key())
	if not REGIONS.has(selected):selected="amsa"
	details.show_region(selected)
	food=details.food
	details.set_shown(false,false)
	reopen=FigmaArt.button(ui_root,"gold",Rect2(957,27,190,54),REGIONS[home_key()].name+" 보기",focus_home,app)
	for t in reopen.find_children("*","Label",true,false):t.add_theme_font_size_override("font_size",23)
	reopen.name="ReopenAmsa"
	reopen.enable_art_feedback()
	reopen.visible=markers.era==0
	markers.browsing_changed.connect(func(index):reopen.visible=index==0)
	if saved.get("panel_visible",false) and markers.era==0:
		markers.select_site(Atlas.INFO.ids[0].find(selected))
		show_card(selected,false)
	markers.selection_changed.connect(on_site)
	markers.repeat_site.connect(func(key):
		if atlas_map and REGIONS.has(key):atlas_map.fly_to(key)
		elif REGIONS.has(key):offer_story(key))
	if atlas_map:
		markers.zoom_in_site.connect(atlas_map.fly_to)
		var history=FigmaArt.button(ui_root,"gold",Rect2(117,31,155,52),"역사 탐방",app.open_history,app)
		history.name="HistoryAtlas"
		for label in history.find_children("*","Label",true,false):label.add_theme_font_size_override("font_size",23)
		history.enable_art_feedback()
		Atlas.shortcut(ui_root,true,func():app.show_era("book"))
		Atlas.shortcut(ui_root,false,func():app.show_era("gallery"))
		markers.repeat_site.connect(func(key):
			if key=="asadal" and app.model.era_phase()=="done":atlas_map.regional_flight())
	else:
		app.audio.region_site=selected
		tour=preload("res://scripts/tour161.gd").new()
		add_child(tour)
		tour.build(self,null)
	if saved.get("arming",false):_guard_start()
	markers.preview_changed.connect(func(a):
		if details.shown:details.modulate.a=a)
	resized.connect(refit)
	refit()

func refit():
	if size.x<96. or size.y<96. or not is_instance_valid(ui_root):return
	var safe=Atlas.inset_for(size)
	ui_factor=minf((size.x-2.*safe.x)/1280.,(size.y-2.*safe.y)/720.)
	origin=(size-Atlas.SIZE*ui_factor)*.5
	markers.position=Vector2.ZERO
	markers.scale=Vector2.ONE*ui_factor
	markers.fit_view(size,ui_factor,safe)
	ui_root.position=origin
	ui_root.scale=Vector2.ONE*ui_factor
	markers.place_buttons(ui_root)


func input_blocked()->bool:
	if app.modal or not app.application_active or is_instance_valid(app.intro_cloud) or is_instance_valid(app.era_view):return true
	if atlas_map:return atlas_map.route_active() or not atlas_map.country_ready() or app.map_transition_active
	return app.screen!="region"

func marker_rect(key:String)->Rect2:return markers.artifact_rect(key)
func map_point(key:String)->Vector2:return marker_rect(key).get_center()

func show_card(key:String,animate:bool):
	selected=key
	if not atlas_map:
		for label in reopen.find_children("*","Label",true,false):label.text=REGIONS[key].name+" 보기"
	details.modulate.a=1.
	panel_visible=true
	reopen.hide()
	details.position.x=100 if markers.panel_x<0 else 915
	details.show_region(key)
	food=details.food
	if not details.shown:details.set_shown(true,animate and not markers.reduced_motion)
	if arm_delay>0:_guard_start()

func offer_story(key:String):
	if not atlas_map and is_instance_valid(tour) and tour.offer(key):
		app.show_era("site",["jeongok","dongsam","amsa"].find(key))

func on_site(index:int,key:String):
	if index!=0:return
	_finish_opening()
	if key=="":
		panel_visible=false
		details.set_shown(false,not markers.reduced_motion)
		reopen.show()
		return
	selection_count+=1
	show_card(key,true)
	if not atlas_map:app.audio.region_site=key
	app.audio.cue("select")
	if not suppress_story:offer_story(key)

func select_region(key:String)->void:
	if not REGIONS.has(key) or markers.era!=0:return
	if markers.selected==Atlas.INFO.ids[0].find(key):return
	suppress_story=true
	markers.select_site(Atlas.INFO.ids[0].find(key))
	suppress_story=false

func collapse_card()->void:
	markers.dismiss()
	app.audio.cue("popup_close")

func home_key()->String:
	return app.model.state.region if atlas_map else selected

func focus_home()->void:
	select_region(home_key())
	_guard_start()
	markers.focus_selected()

func depart()->void:
	_finish_opening()
	cancel_input()
	var row=Atlas.INFO.sites[0][Atlas.INFO.ids[0].find(selected)]
	markers.smooth_to(Vector3(Atlas.project_x(row[2]),row[3],2.65))
	create_tween().tween_property(ui_root,"modulate:a",0.,.29)

func snapshot()->Dictionary:
	return {"arming":arm_delay>0,"selected":selected,"camera263":markers.camera,"era263":markers.era,"panel_visible":panel_visible,"zoom":zoom}

func cancel_input()->void:
	markers.cancel_input()
	details.finish_motion()
	for button in ui_root.find_children("*","Button",true,false):
		if button is DemoButton:button.clear()

func ui_hit(at:Vector2)->bool:
	return details.visible and details.get_global_rect().has_point(at)

func _input(event:InputEvent)->void:
	if atlas_map or app.screen!="region" or is_instance_valid(app.intro_cloud) or is_instance_valid(app.era_view):return
	if is_instance_valid(opening) and (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
		_finish_opening()
