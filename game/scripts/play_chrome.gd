class_name PlayChrome
extends Control
const Skin201=preload("res://scripts/village_ui.gd")
var app: Node
var shown_growth:=Vector2(-1,-1)
var growth_goal:=Vector2.ZERO
var pulse := {"wood":0.0,"stone":0.0,"tokens":0.0}
var portrait: Texture2D
const RESIDENT_ICON=preload("res://assets/ui/resource-bars/resident.png")
const CORN_ICON=preload("res://assets/ui/resource-bars/corn.png")
# Shared building/farm palette is still consumed outside the village HUD.
const TRACK_COLOR:=Color("523621")
const TRACK_RIM:=Color("874f0d")
const FILL_COLORS:=[Color("ffdb45"),Color("f2b00a"),Color("d48005")]
const DIAMOND_RIM:=Color("a9dfff")
const DIAMOND_FILL:=[Color("74dfff"),Color("4299c9"),Color("276994")]
const PIECE_SPACING := .043
const PIECE_PAUSE := .16
const REWARD_DEPARTURE := .48
const PIECE_FLIGHT := .49
const RESOURCE_RAIL_SIZE := Vector2(627,45)
const RESOURCE_KEYS := ["tokens","wood","stone","residents","diamonds"]
# Resource IDs stay stable for pickups. Visual order is gems, people, grain, wood, stone.
const UTILITY_WIDTH:=235.
const GEM_WIDTH:=106.
const GROUP_GAP:=10.
const RAIL_RIGHT:=627.
const ICON_SIZES := [Vector2(30,28),Vector2(25,28),Vector2(25,28),Vector2(25,28),Vector2(30,29)]
const SURPLUS := Color("ffdc78")
const OVER_ONE := Color("ffda68")
const OVER_TWO := Color("e74246")
const STOCK := Color("fff2d8")
const LIMIT := Color("b4c8c6")
const BASE_BAR := Color("73d4a0")
const ICON_INSETS := [24,21,21,22,23]
var gauge_skins:Dictionary={}
const Glass=preload("res://scripts/village_hud_glass.gd")
var rail_group:=Node2D.new()
var rail_content:=Node2D.new()
var supplies:=Glass.new(true)
var supply_blur:=Glass.new(false,true)
var utility_blur:=Glass.new(false,true)
const PEEK_SECONDS:=3.
const MAX_PEEK_SECONDS:=6.
var resource_toggle:=DemoButton.new()
const MANUAL_SECONDS:=10.
var manual_left:=0.
var pinned:bool:
	get:return manual_left>0.
	set(value):manual_left=MANUAL_SECONDS if value else 0.
var peek:=0.
var burst_age:=0.
var quiet:=0.
var progress:=0.

var utility:=Glass.new(true)
var profile:=Glass.new(true)
var profile_blur:=Glass.new(false,true)
var profile_group:=CanvasGroup.new()
var profile_content:=Node2D.new()
var resource_capacities:Dictionary={}
var refill_targets:Dictionary={}
const REFILL_DELAY:=0.75
const REFILL_INTERVAL:=0.5
var refill_key:=""
var refill_pointer:=-1
var refill_origin:=Vector2.ZERO
var refill_wait:=0.
var refill_started:=false
# Original portrait pixels, clipped to the hair/shoulders instead of its baked gold ring.
const COUNT_DURATION:=0.35
var resource_counts:Dictionary={}
var quest_flights: Array[Dictionary] = []
const Pickup=preload("res://scripts/story_pickup.gd")
var story_receipts:Array[Pickup]=[]
var receipt_source:=Vector2.INF
var quest_fx: Control
var held_quest_grain := 0
var last_map_position := Vector2.INF
var minimap:LiveMinimap
# Optional future marker artwork; keep its placement independent of map projection.
var location_marker_texture:Texture2D=VillageHudArt.POINTER

func fixed_resources()->bool:
	return guide_only or hud_reveal<1.

func detail_amount()->float:
	return 1. if fixed_resources() else smoothstep(0.,1.,progress)

func peek_resources()->void:
	if pinned or fixed_resources():return
	# A long stream of passive income should not keep expanding the HUD.
	if quiet<=0.:burst_age=0.
	quiet=PEEK_SECONDS
	if burst_age<MAX_PEEK_SECONDS:peek=minf(PEEK_SECONDS,MAX_PEEK_SECONDS-burst_age)

func toggle_resources()->void:
	if fixed_resources() or app.modal or app.map_transition_active or not app.application_active:return
	pinned=not (pinned or peek>0.)
	peek=0.
	burst_age=0. if pinned else MAX_PEEK_SECONDS
	quiet=0. if pinned else PEEK_SECONDS
	update_resources(0.)

func update_resources(delta:float)->void:
	if fixed_resources():
		peek=0.
		quiet=0.
		progress=1.
		return
	if not app.modal and app.application_active:
		if pinned:
			manual_left=maxf(0.,manual_left-delta)
			if not pinned:
				burst_age=MAX_PEEK_SECONDS
				quiet=PEEK_SECONDS
		quiet=maxf(0.,quiet-delta)
		if peek>0.:
			burst_age+=delta
			peek=maxf(0.,peek-delta)
	var goal:=1. if pinned or peek>0. else 0.
	if progress==goal:return
	progress=goal if app.reduced_ui_motion() else move_toward(progress,goal,delta/.20)
	layout_refill_targets()
	queue_redraw()

func supply_start()->float:
	return RAIL_RIGHT-lerpf(270.,382.,detail_amount())

func utility_width()->float:
	return lerpf(164.,UTILITY_WIDTH,detail_amount())

func utility_start()->float:
	return supply_start()-GROUP_GAP-utility_width()

func utility_drop()->float:
	var k:=VillageHudArt.factor(app)
	var t:=0. if guide_only else smoothstep(.68,1.,hud_reveal)
	return -(resource_rail_rect().position.y/k+46.)*(1.-t)

func cell_edge(i:int)->float:
	if i>=3:return utility_start()+(lerpf(82.,GEM_WIDTH,detail_amount()) if i==3 else 0.)
	var span:=382./3. if fixed_resources() else lerpf(82.,120.,detail_amount())
	return supply_start()+i*span

func cell_end(i:int)->float:
	if i==4:return cell_edge(3)
	if i==3:return supply_start()-GROUP_GAP
	if i==2:return RAIL_RIGHT if fixed_resources() else RAIL_RIGHT-lerpf(24.,22.,detail_amount())
	return cell_edge(i+1)

func _init(owner_app: Node) -> void: app=owner_app
func _ready() -> void:
	for layer in [supply_blur,utility_blur,profile_blur,profile_group]:add_child(layer)
	profile_group.self_modulate.a=.90
	profile_group.add_child(profile_content)
	profile_content.add_child(profile)
	profile_content.draw.connect(draw_profile)
	add_child(rail_group)
	rail_group.add_child(rail_content)
	rail_content.add_child(supplies)
	rail_content.add_child(utility)
	rail_content.draw.connect(draw_resource_rail)
	rail_content.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	quest_fx = Control.new()
	quest_fx.name = "QuestRewardFlights"
	quest_fx.z_as_relative = false
	quest_fx.z_index = 80
	quest_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_fx.draw.connect(draw_quest_flights)
	add_child(quest_fx)
	resource_toggle.name="ResourceDetails"
	resource_toggle.focus_mode=Control.FOCUS_NONE
	resource_toggle.flat=true
	resource_toggle.custom_minimum_size=Vector2.ZERO
	resource_toggle.set_meta("prompt_still",true)
	for style in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
		resource_toggle.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	resource_toggle.pressed.connect(toggle_resources)
	add_child(resource_toggle)
	for key in ["wood","stone","tokens","diamonds"]:
		var target:=Control.new()
		target.name=key.capitalize()+"RefillTarget"
		target.mouse_filter=Control.MOUSE_FILTER_STOP
		target.gui_input.connect(refill_input.bind(key))
		add_child(target)
		refill_targets[key]=target
	sync_resource_counts(true)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	app.model.changed.connect(sync_resource_counts)
	resized.connect(queue_redraw)
	resized.connect(layout_refill_targets)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	portrait=VillageHudArt.PORTRAIT
	call_deferred("create_minimap")
func create_minimap()->void:
	minimap=LiveMinimap.new(app);add_child(minimap)
var guide_only:=false:
	set(value):
		guide_only=value
		if value:progress=1.
		if is_node_ready():
			layout_refill_targets()
			queue_redraw()
var hud_reveal:=1.
func reveal_standard_hud(fraction:float)->void:
	hud_reveal=clampf(fraction,0.,1.)
	if hud_reveal<1.:progress=1.
	layout_refill_targets()
	queue_redraw()
func resource_rail_rect() -> Rect2:
	var k:=VillageHudArt.factor(app)
	var edge:=VillageHudArt.inset(app)
	# Reserve the settings slot even during guided gathering.
	return Rect2(Vector2(app.w-edge.x-720.*k,edge.y+4.77*k),RESOURCE_RAIL_SIZE*k)

func slot(kind: String) -> Rect2:
	var index := RESOURCE_KEYS.find(kind)
	if index<0: return Rect2()
	var rect := resource_rail_rect()
	var scale_factor := rect.size.x/RESOURCE_RAIL_SIZE.x
	return Rect2(rect.position+Vector2(cell_edge(index),utility_drop() if index>=3 else 0.)*scale_factor,Vector2((cell_end(index)-cell_edge(index))*scale_factor,rect.size.y))

func rail_anchor(index:int)->Vector2:
	var inset:float=ICON_INSETS[index]
	if index>=3:inset=lerpf(18. if index==4 else 15.,inset,detail_amount())
	elif not fixed_resources():inset=lerpf(18. if index==0 else 15.,21. if index==0 else 17.,detail_amount())
	return Vector2(cell_edge(index)+inset,22.5)

func resource_icon_center(kind: String) -> Vector2:
	var index := RESOURCE_KEYS.find("tokens" if kind=="grain" else kind)
	var rail := resource_rail_rect()
	if index<0:return rail.get_center()
	return rail.position+(rail_anchor(index)+Vector2(0.,utility_drop() if index>=3 else 0.))*rail.size.x/RESOURCE_RAIL_SIZE.x

static func compact_amount(value: int) -> String:
	if value<1000: return str(value)
	var tier := 1000000 if value>=1000000 else 1000
	var whole := floori(float(value)/tier)
	var digit := floori(float(value%tier)*10.0/tier)
	var suffix := "M" if tier==1000000 else "K"
	return str(whole)+("."+str(digit) if digit>0 else "")+suffix

func draw_amount(font:Font,i:int,amount:int,limit:int)->void:
	var t:=detail_amount()
	var left:=rail_anchor(i).x+lerpf(14.,17. if i<3 else 18.,t)
	var room:=cell_end(i)-left-10.
	var over:=i<3 and amount>limit
	var stock:=compact_amount(amount)
	var cap:=compact_amount(limit)
	# A small surplus must not read as an exact full store (e.g. 1001/1000).
	if i<3 and maxi(amount,limit)<10000:
		cap=str(limit)
		stock=str(amount)
	elif over and stock==cap:
		stock=str(amount)
	var hint:="" if i==4 else "/"+cap
	if t<=0.:
		hint=""
		if amount>=10000:stock=compact_amount(amount)
	var pt:=18
	var gap:=2. if i<4 else 0.
	var stock_width:=0.
	var width:=0.
	# Reserve the entire suffix before fading it in. Both states share the same right edge.
	var suffix_space:=smoothstep(.04,.64,t)
	while true:
		stock_width=font.get_string_size(stock,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
		width=stock_width+(gap+font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,maxi(pt-3,10)).x)*suffix_space
		if width<=room or pt<=10:break
		pt-=1
	var pos:=Vector2(roundf(left+room-width),lerpf(29.,24.,t))
	var colour:=STOCK
	if over:colour=Color("ff8576") if amount>2*limit else SURPLUS
	if detail_amount()<1.:
		rail_content.draw_string_outline(font,pos,stock,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,3,Color(.025,.045,.065,.82*(1.-detail_amount())))
	rail_content.draw_string(font,pos,stock,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,colour)
	if t<=.06:return
	if i==4:
		# Decorative only. The gem inventory has no capacity or charge level.
		rail_content.draw_texture_rect(VillageHudArt.silver(),Rect2(left,30.,room,4.),false,Color("65beea62")*Color(1,1,1,t))
		rail_content.draw_texture_rect(VillageHudArt.silver(),Rect2(left,31.,room,2.),false,Color("ade8ffed")*Color(1,1,1,t))
		return
	pos.x+=stock_width+gap
	var reveal:=smoothstep(.64,1.,t)
	if reveal>0.:
		rail_content.draw_string(font,pos,hint,HORIZONTAL_ALIGNMENT_LEFT,-1,maxi(pt-3,10),Color(LIMIT,reveal))
	var track:=Rect2(left,34.-4.*t,room,4.*t)
	var capacity:=maxi(1,limit)
	if not over:
		display_gauge(rail_content,track,float(amount)/capacity,BASE_BAR)
		return
	# Paint another colour into the same track, starting at the left.
	var upper:=amount>2*capacity
	var extra:=amount-(2 if upper else 1)*capacity
	display_gauge(rail_content,track,float(extra)/capacity,OVER_TWO if upper else OVER_ONE,OVER_ONE if upper else BASE_BAR)

func draw_dividers(dividers:Array)->void:
	for dx in dividers:
		rail_content.draw_rect(Rect2(dx,12,1,21),Color("d3c19c4d"))

func draw_resource_rail()->void:
	if not is_instance_valid(app.world) or app.model.state.is_empty():return
	var font:=VillageHudArt.font()
	var rect:=resource_rail_rect()
	var k:=VillageHudArt.factor(app)
	rail_content.draw_set_transform(rect.position,0.,Vector2.ONE*k)
	var reveal:=0. if guide_only else hud_reveal
	var start:=cell_edge(0)
	var opacity:=lerpf(.50,.90,detail_amount())
	# Blend each resource layer directly, independent of CanvasGroup backbuffer composition.
	rail_group.modulate.a=opacity
	supply_blur.self_modulate.a=.25
	utility_blur.self_modulate.a=.25
	for layer in [supplies,supply_blur]:layer.place(rect.position+Vector2(start,1)*k,Vector2(RAIL_RIGHT-start,43),k)
	if not fixed_resources():
		var v:=3.*(1.-2.*detail_amount())
		rail_content.draw_polyline(PackedVector2Array([Vector2(606,22.-v*.5),Vector2(611,22.+v*.5),Vector2(616,22.-v*.5)]),Color("f3cf90"),1.6,true)
	if reveal<=.68:
		utility.hide()
		utility_blur.hide()
	draw_dividers([cell_edge(1),cell_edge(2)])
	for i in RESOURCE_KEYS.size():
		if i==3:
			if reveal<=.68:break
			var pos:=rect.position+Vector2(0.,utility_drop()*k)
			rail_content.draw_set_transform(pos,0.,Vector2.ONE*k)
			for layer in [utility,utility_blur]:layer.place(pos+Vector2(utility_start(),1)*k,Vector2(utility_width(),43),k)
			draw_dividers([cell_edge(3)])
		var key:String=RESOURCE_KEYS[i]
		var amount:int=app.model.diamonds() if key=="diamonds" else app.model.resident_count() if key=="residents" else displayed_amount(key)
		var limit:=0
		if i<4:
			limit=app.model.resident_capacity() if key=="residents" else resource_capacities["grain" if key=="tokens" else key]
		var icon_size:Vector2=ICON_SIZES[i]
		var icon:=VillageHudArt.GEM if i==4 else resource_icon(key)
		icon_size*=lerpf(.82,1.,detail_amount())
		var art_rect:=Rect2(rail_anchor(i)-icon_size*.5,icon_size)
		var flash:=float(pulse.get(key,0.))
		if flash>0. and not app.reduced_ui_motion():
			var bloom:=sin(flash*PI)
			art_rect=art_rect.grow(2.*bloom)
			rail_content.draw_circle(art_rect.get_center(),17.+5.*bloom,Color(1.,.8,.3,.27*flash),true,-1,true)
			Skin201.gleam(rail_content,art_rect.position+Vector2(4,9),6.*bloom,Color("fff3ae"))
		if detail_amount()<1.:
			rail_content.draw_texture_rect(icon,Rect2(art_rect.position+Vector2(0.,1.5),art_rect.size),false,Color(0.,0.,0.,.6*(1.-detail_amount())))
		rail_content.draw_texture_rect(icon,art_rect,false)
		draw_amount(font,i,amount,limit)
	rail_content.draw_set_transform(Vector2.ZERO)

func minimap_center()->Vector2:
	var k:=VillageHudArt.factor(app)
	return Vector2(app.w-VillageHudArt.inset(app).x-77.25*k,VillageHudArt.inset(app).y+138.58*k)
func settings_rect()->Rect2:
	var k:=VillageHudArt.factor(app)
	return Rect2(Vector2(app.w-VillageHudArt.inset(app).x-60.23*k,VillageHudArt.inset(app).y-5.99*k),Vector2.ONE*60.23*k)
func minimap_hit_rect()->Rect2:
	var k:=VillageHudArt.factor(app)
	return Rect2(minimap_center()-Vector2.ONE*77.25*k,Vector2.ONE*154.5*k)
func gps_rect()->Rect2:
	var k:=VillageHudArt.factor(app)
	var previous:=Rect2(minimap_center()+Vector2(-25.7,55)*k,Vector2.ONE*51.4*k)
	# Five percent uses the original button height, not the screen height.
	return Rect2(previous.get_center()-Vector2(0,previous.size.y*.05)-previous.size*.55,previous.size*1.1)

func layout_refill_targets()->void:
	var rail:=resource_rail_rect()
	var start:=cell_edge(0)
	var k:=VillageHudArt.factor(app)
	resource_toggle.visible=not fixed_resources()
	resource_toggle.position=rail.position+Vector2(start*k,0)
	resource_toggle.size=Vector2(RAIL_RIGHT-start,45)*k
	# Keep the resident shortcut attached during folding and the tutorial reveal.
	if is_instance_valid(app.resident_panel) and is_instance_valid(app.resident_panel.counter_button):
		var resident:=slot("residents")
		app.resident_panel.counter_button.position=resident.position
		app.resident_panel.counter_button.size=resident.size
	resource_toggle.set_meta("semantic_text","자원 접기" if pinned or peek>0. else "자원 자세히 보기")
	for key in refill_targets:
		var target:Control=refill_targets[key]
		var bounds:=slot(key)
		target.position=bounds.position
		target.size=bounds.size
		target.visible=not fixed_resources() and app.model.debug_resource_refill

func can_refill()->bool:
	return app.model.debug_resource_refill and not fixed_resources() and is_visible_in_tree() and app.application_active and app.screen=="play" and not (app.modal or app.world_map_open or app.map_transition_active)

func cancel_refill()->void:
	refill_key=""

func refill_input(event:InputEvent,key:String)->void:
	var touch:=event is InputEventScreenTouch or event is InputEventScreenDrag
	if not touch and not (event is InputEventMouseButton or event is InputEventMouseMotion):return
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT:return
	var pointer:int=event.index if touch else -1
	var target:Control=refill_targets[key]
	# The rail slides when stock changes. Track the finger in viewport coordinates.
	var point:Vector2=target.get_global_transform_with_canvas()*event.position
	var contact:=event is InputEventScreenTouch or event is InputEventMouseButton
	if contact and event.pressed:
		if refill_key!="" or not can_refill():return
		refill_key=key
		refill_pointer=pointer
		refill_origin=point
		refill_wait=REFILL_DELAY
		refill_started=false
		return
	if refill_key!=key or pointer!=refill_pointer:return
	if point.distance_to(refill_origin)>12. or not can_refill() or (contact and event.canceled):
		cancel_refill()
	elif contact:
		cancel_refill()
		if not refill_started:toggle_resources()

func advance_refill(delta:float)->void:
	if refill_key=="":return
	if not can_refill() or not refill_targets[refill_key].visible:
		cancel_refill()
		return
	refill_wait-=delta
	if refill_wait>0.00001:return
	refill_started=true
	refill_wait=REFILL_INTERVAL
	refill_resource(refill_key)

func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_EXIT_TREE]:
		cancel_refill()

func refill_resource(key:String)->void:
	if app.modal or app.world_map_open or app.map_transition_active or not app.application_active:return
	if key == "diamonds":
		if app.model.debug_fill_resource(key): queue_redraw()
		return
	if app.model.debug_fill_resource("grain" if key=="tokens" else key):
		var count:Dictionary=resource_counts[key]
		count.shown=count.target
		count.elapsed=COUNT_DURATION
		queue_redraw()

func clear_effects() -> void:
	cancel_refill()
	peek=0.
	quiet=0.
	pinned=false
	quest_flights.clear()
	story_receipts.clear()
	receipt_source=Vector2.INF
	held_quest_grain=0
	quest_fx.queue_redraw()
	sync_resource_counts(true)
func sync_resource_counts(immediate:bool=false)->void:
	layout_refill_targets()
	for kind in ["wood","stone","grain"]:
		var cap:int=ResourceStorage.capacity(app.model,kind)
		if not immediate and resource_capacities.get(kind,cap)!=cap:peek_resources()
		resource_capacities[kind]=cap
	for key in ["wood","stone","tokens","diamonds"]:
		var target:=float(app.model.state.get("grain",app.model.state.get("tokens",0)) if key=="tokens" else app.model.state.get(key,0))
		if key=="tokens":target=maxf(0.0,target-held_quest_grain)
		if not immediate and key!="diamonds" and resource_counts.has(key) and resource_counts[key].target!=target:
			peek_resources()
		if immediate or not resource_counts.has(key):
			resource_counts[key]={"shown":target,"from":target,"target":target,"elapsed":COUNT_DURATION}
		elif resource_counts[key].target!=target:
			var count:Dictionary=resource_counts[key]
			count.from=count.shown;count.target=target;count.elapsed=0.0
	queue_redraw()
func strip(canvas:CanvasItem,rect:Rect2,ink:Color)->void:
	if not gauge_skins.has(ink):
		gauge_skins[ink]=VillageHudArt.panel(ink,2)
	canvas.draw_style_box(gauge_skins[ink],rect)

func display_gauge(canvas:CanvasItem,rect:Rect2,amount:float,ink:Color,base:=Color("40515a"))->void:
	strip(canvas,rect,base)
	if amount<=0.:return
	rect.size.x=clampf(rect.size.x*amount,2.,rect.size.x)
	strip(canvas,rect,ink)
	if rect.size.x>=5. and rect.size.y>=2.:
		canvas.draw_texture_rect(VillageHudArt.silver(),Rect2(rect.position,Vector2(rect.size.x,1.)),false,Color("fff6dd62"))
func advance_resource_counts(delta:float)->bool:
	var changed:=false
	for k in resource_counts:
		var count:Dictionary=resource_counts[k]
		var pending:=false
		for item in story_receipts:
			if item.key==k and item.time<Pickup.ARRIVAL:pending=true
		if pending:continue
		if count.elapsed>=COUNT_DURATION:continue
		count.elapsed=minf(COUNT_DURATION,count.elapsed+delta)
		var t:float=count.elapsed/COUNT_DURATION
		count.shown=lerpf(count.from,count.target,t*t*(3.0-2.0*t))
		if count.elapsed>=COUNT_DURATION:count.shown=count.target
		changed=true
	return changed
func _process(delta: float) -> void:
	if not is_instance_valid(app.model):return
	advance_refill(delta)
	update_resources(delta)
	var quest_active := advance_quest_flights(delta)
	if not story_receipts.is_empty():
		quest_active=true
		for item in story_receipts:
			var last:=item.time
			item.time+=delta
			if last<Pickup.ARRIVAL and item.time>=Pickup.ARRIVAL:
				pulse[item.key]=1.
				app.audio.story_cue("arrive")
		story_receipts=story_receipts.filter(func(receipt):return receipt.time<Pickup.END)
		quest_fx.queue_redraw()
	var counting:=advance_resource_counts(delta)
	var moving_map := false
	if is_instance_valid(app.world):
		var p: Vector2=app.world.player.position
		moving_map=p!=last_map_position
		last_map_position=p
	var filling:=not shown_growth.is_equal_approx(growth_goal) and shown_growth.x>=0.
	if filling:
		shown_growth=shown_growth.lerp(growth_goal,1.-exp(-delta*15.))
		if shown_growth.distance_to(growth_goal)<.002:shown_growth=growth_goal
	var active := moving_map or counting or quest_active or filling
	for key in pulse: active=active or pulse[key]>0
	if not active:return
	for key in pulse: pulse[key]=maxf(0,pulse[key]-delta*2.5)
	queue_redraw()

func displayed_amount(key: String) -> int:
	return roundi(resource_counts[key].shown)

func gained(kind: String, at: Vector2, gathered := false) -> void:
	resource_burst(kind,PackedVector2Array([at]),true,0,false,gathered and kind in ["wood","stone"])

func tutorial_reward_effect(kind: String, at: Vector2) -> void:
	if receipt_source.is_finite():
		var key:="tokens" if kind=="grain" else kind
		if app.reduced_ui_motion():
			pulse[key]=1.
			app.audio.story_cue("arrive")
		else:
			story_receipts.append(Pickup.new(key,receipt_source,FirstQuests.INTRO_AMOUNT,false))
			app.audio.story_cue("lift")
		receipt_source=Vector2.INF
		quest_fx.queue_redraw()
		return
	if kind != "grain": app.audio.cue("reward_confirm")
	resource_burst("tokens" if kind == "grain" else kind,PackedVector2Array([at]),true,0,true,true)

func quest_reward_effect(origins: PackedVector2Array,amounts: Array,preview: bool) -> void:
	if origins.is_empty():
		app.audio.cue("reward_grain")
		return
	var sounded:=false
	for i in 3:
		if amounts[i]<=0:continue
		var kind:String=["wood","stone","tokens"][i]
		resource_burst(kind,origins.slice(0,3),false,amounts[i] if kind=="tokens" and not preview else 0,true,not sounded)
		sounded=true

func resource_burst(kind: String, origins: PackedVector2Array, world_space: bool, delayed_credit: int, reward := false, reward_sound := false) -> void:
	if origins.is_empty(): return
	if kind in ["tokens","wood","stone"]:peek_resources()
	if app.reduced_ui_motion():
		if reward_sound:app.audio.cue("reward_"+("grain" if kind=="tokens" else kind))
		if reward and not world_space and kind=="tokens":app.audio.cue("quest_arrive")
		pulse[kind]=1.0
		queue_redraw()
		return
	if delayed_credit > 0:
		held_quest_grain+=delayed_credit
		sync_resource_counts()
	quest_flights.append({"kind":kind,"origins":origins,"world_space":world_space,"total":delayed_credit,"age":0.0,"reward":reward,"reward_sound":reward_sound})
	quest_fx.queue_redraw()

func burst_departure(batch: Dictionary) -> float:
	return REWARD_DEPARTURE if batch.reward else PIECE_PAUSE

func burst_stagger(batch: Dictionary) -> float:
	return minf(.10,.6/maxi(1,batch.origins.size()-1))

func burst_lifetime(batch: Dictionary) -> float:
	if batch.reward: return 2.0
	return (batch.origins.size()-1)*burst_stagger(batch) + 7*PIECE_SPACING + PIECE_PAUSE + PIECE_FLIGHT

func advance_quest_flights(delta: float) -> bool:
	if quest_flights.is_empty(): return false
	for batch in quest_flights:
		var previous: float = batch.age
		batch.age+=delta
		var departure := burst_departure(batch)
		if batch.reward_sound and previous < departure and batch.age >= departure:
			var kind: String = "grain" if batch.kind == "tokens" else batch.kind
			app.audio.cue("reward_"+kind)
		var end := burst_lifetime(batch)
		if previous<end and batch.age>=end:
			if batch.reward and not batch.world_space and batch.kind=="tokens" and app.audio.in_world:
				app.audio.cue("quest_arrive")
			pulse[batch.kind]=1.0
			if int(batch.total)>0:
				held_quest_grain-=int(batch.total)
				sync_resource_counts()
	quest_flights=quest_flights.filter(func(batch):return batch.age<burst_lifetime(batch))
	quest_fx.queue_redraw()
	return true

func draw_quest_flights() -> void:
	for item in story_receipts:
		item.display(quest_fx,resource_icon_center(item.key),resource_icon(item.key))
	for batch in quest_flights:
		var texture := resource_icon(batch.kind)
		var goal := resource_icon_center(batch.kind)
		var stagger := burst_stagger(batch)
		var departure := burst_departure(batch)
		var flight: float = burst_lifetime(batch)-(batch.origins.size()-1)*stagger-7*PIECE_SPACING-departure
		for index in batch.origins.size():
			var start: Vector2 = batch.origins[index]
			if batch.world_space:
				start = app.world.get_global_transform_with_canvas()*start
			for piece in 8:
				var age: float = batch.age-index*stagger-piece*PIECE_SPACING
				if age < 0.0 or age >= departure+flight: continue
				var kick := smoothstep(0.0,.11,age)
				var angle := float(piece)*2.39996
				var spread := Vector2(cos(angle)*(13.0+piece*1.9),sin(angle)*14.0-9.0)
				var from := start+spread*kick
				var arrival := clampf((age-departure)/flight,0.0,1.0)
				var q := arrival*arrival
				var arc := -sin(q*PI)*(19.0+piece*3.0)
				var at := from.lerp(goal,q)+Vector2(0,arc)
				var extent := lerpf(17.0+piece%3*2.0,5.0,q)
				if batch.reward and not batch.world_space and arrival>.04:
					var tail:=maxf(q-.036,0.)
					var prev:=from.lerp(goal,tail)+Vector2(0,-sin(tail*PI)*(19.+piece*3.))
					var light:=sin(arrival*PI)
					quest_fx.draw_line(prev,at,Color(1.,.66,.12,.18*light),4.,true)
					quest_fx.draw_line(prev,at,Color(1.,.91,.55,.75*light),1.3,true)
					if piece%2==0:Skin201.gleam(quest_fx,prev,4.*light,Color("fff3be"))
				quest_fx.draw_set_transform(at,angle*.24*(1.0-q)+age*2.0)
				quest_fx.draw_texture_rect(texture,Rect2(Vector2.ONE*(-extent*.5),Vector2.ONE*extent),false,Color(1,1,1,lerpf(kick,1.0,.4)))
	quest_fx.draw_set_transform(Vector2.ZERO)

func profile_values()->Dictionary:
	var state:Dictionary=app.model.state
	var growth:=HeroGrowth.read(state,"han")
	var needed:=HeroGrowth.needed_at(growth.level) if growth.level<HeroGrowth.cap(state,"han") else 0
	return {"name":str(state.get("player_name",state.get("name","새벽"))),"level":growth.level,
		"xp":clampf(float(growth.xp)/needed,0,1) if needed>0 else 1.0,
		"settlement":clampf(app.model.built_count()/3.0,0,1)}

func draw_profile()->void:
	if not is_instance_valid(app.world) or app.model.state.is_empty():return
	var font:=VillageHudArt.font()
	var k:=VillageHudArt.factor(app)
	var amount:=detail_amount()
	var at:=VillageHudArt.inset(app)-Vector2(0,(1.-hud_reveal)*88.*k)
	var height:=lerpf(45.,76.,amount)
	for layer in [profile,profile_blur]:layer.place(at+Vector2(0,3)*k,Vector2(312,height),k)
	var values:=profile_values()
	growth_goal=Vector2(values.xp,values.settlement)
	if shown_growth.x<0 or app.reduced_ui_motion():shown_growth=growth_goal
	var canvas:=profile_content
	var center:=Vector2(lerpf(25.,40.,amount),3.+height*.5)
	var zoom:=lerpf(.58,1.,amount)
	canvas.draw_set_transform(at+k*(center-Vector2(40,41)*zoom),0,Vector2.ONE*k*zoom)
	canvas.draw_circle(Vector2(40,41),29.5,Color("0c191f"),true,-1,true)
	canvas.draw_texture_rect(portrait,Rect2(7.8,6.35,60.5,69),false)
	canvas.draw_arc(Vector2(40,41),30.,0.,TAU,64,Color("e3bf81"),1.2,true)
	canvas.draw_arc(Vector2(40,41),32.5,3.85,5.5,32,Color("ffe1a384"),1.,true)
	canvas.draw_set_transform(at,0,Vector2.ONE*k)
	var label:=Vector2(lerpf(52.,83.,amount),lerpf(33.,29.,amount))
	canvas.draw_string_outline(font,label,values.name,HORIZONTAL_ALIGNMENT_LEFT,148,20,3,Color("253121d0"))
	canvas.draw_string(font,label,values.name,HORIZONTAL_ALIGNMENT_LEFT,148,20,Color("fff1d4"))
	canvas.draw_string(font,Vector2(235,label.y-1),"Lv. %d"%values.level,HORIZONTAL_ALIGNMENT_RIGHT,59,14,Color("f4ce88"))
	if amount>0.:
		canvas.draw_set_transform(at+Vector2(0,30.*(1.-amount))*k,0,Vector2(1.,amount)*k)
		for i in 2:
			canvas.draw_string(font,Vector2(83,49+i*17),"경험치" if i==0 else "정착",HORIZONTAL_ALIGNMENT_LEFT,54,13,Color("d5dfdb"))
			display_gauge(canvas,Rect2(137,43+i*17,157,4),shown_growth[i],Color("87c9eb") if i==0 else BASE_BAR)
	canvas.draw_set_transform(Vector2.ZERO)

func _draw()->void:
	if not is_instance_valid(app.world) or app.model.state.is_empty():
		for layer in [supply_blur,utility_blur,profile_blur,profile_group,rail_group]:layer.hide()
		return
	var font:=VillageHudArt.font()
	var k:=VillageHudArt.factor(app)
	rail_group.show()
	if guide_only:
		profile_group.hide()
		profile_blur.hide()
		rail_content.queue_redraw()
		return
	profile_group.show()
	profile_content.queue_redraw()
	rail_content.queue_redraw()
	var center:=minimap_center()+Vector2(155.*k*(1.-hud_reveal),0)
	var points:=PackedVector2Array();var uv:=PackedVector2Array()
	for i in 64:
		var d:=Vector2.from_angle(TAU*i/64.0)
		points.append(center+d*60.35*k);uv.append(Vector2(.5,.5)+d*.5)
	if is_instance_valid(minimap):draw_colored_polygon(points,Color.WHITE,uv,minimap.current_texture())
	draw_texture_rect(VillageHudArt.GPS,Rect2(center-Vector2.ONE*77.25*k,Vector2.ONE*154.5*k),false)
	draw_arc(center,68.5*k,-PI*.45,PI*1.45,120,Color("dea964"),2.1*k,true)
	draw_arc(center,67.4*k,3.40,4.53,48,Color("ffe4ae"),1.4*k,true)
	draw_arc(center,61.*k,-PI*.44,PI*1.44,112,Color("b38958"),1.2*k,true)
	for mark in 32:
		if mark in [7,8,9,24]:continue
		var direction:=Vector2.from_angle(mark*TAU/32.)
		var major:=mark%4==0
		draw_line(center+direction*62.*k,center+direction*(66.7 if major else 64.5)*k,Color("ffdf98") if major else Color("eeb76b88"),(2. if major else 1.)*k,true)
	if not app.world_map_open and (not is_instance_valid(app.atlas) or not app.atlas.enabled()):
		var anchor:=gps_rect().get_center()+Vector2(155.*k*(1.-hud_reveal),0)
		for i in 5:draw_circle(anchor+Vector2(0,2.*k),(26+i)*k,Color("21141b23"),true,-1,true)
		draw_circle(anchor,28.5*k,Color("35221c"),true,-1,true)
		draw_arc(anchor,28.*k,0.,TAU,80,Color("ffe2a1"),1.15*k,true)
	var normalized:=Vector2.ZERO
	if is_instance_valid(minimap):normalized=minimap.normalized_point(Vector2.ZERO if app.world_map_open else app.world.player.position)
	var dot:=center+(normalized*120.7*k).limit_length(55*k)
	draw_location_marker(dot,(dot-center).angle()-PI*.5 if dot.distance_to(center)>43*k else 0.0)
	draw_set_transform(Vector2.ZERO)

func draw_location_marker(at:Vector2,angle:float=0.0)->void:
	# Twice the former 7.2 x 6 size. Tip stays exactly on projected player position.
	draw_set_transform(at,angle)
	draw_texture_rect(location_marker_texture,Rect2(Vector2(-8.85,-8.85)*VillageHudArt.factor(app),Vector2.ONE*17.7*VillageHudArt.factor(app)),false)
	draw_set_transform(Vector2.ZERO)

static func resource_icon(key:String)->Texture2D:
	if key=="tokens" or key=="grain":return VillageHudArt.CORN
	if key=="diamonds":return VillageHudArt.GEM
	if key=="residents":return RESIDENT_ICON
	return DemoArt.icon(key)
