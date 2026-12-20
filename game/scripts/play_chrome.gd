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
const CELL_EDGES := [0,129,258,387,521,627]
const ICON_POSITIONS := [Vector2(12,.5),Vector2(145,1),Vector2(274,1),Vector2(403,1),Vector2(543,1)]
const GAUGE_STARTS := [42,171,300,429]
const GAUGE_WIDTHS := [81,81,81,81]
const NUMBER_ENDS := [123.0,252.0,381.0,510.0,610.0]
var resource_capacities:Dictionary={}
var refill_targets:Dictionary={}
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
func _init(owner_app: Node) -> void: app=owner_app
func _ready() -> void:
	quest_fx = Control.new()
	quest_fx.name = "QuestRewardFlights"
	quest_fx.z_as_relative = false
	quest_fx.z_index = 80
	quest_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_fx.draw.connect(draw_quest_flights)
	add_child(quest_fx)
	for key in ["wood","stone","tokens","diamonds"]:
		var target:=DemoButton.new()
		target.name=key.capitalize()+"RefillTarget"
		target.flat=true
		target.focus_mode=Control.FOCUS_NONE
		for style in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
			target.add_theme_stylebox_override(style,StyleBoxEmpty.new())
		target.pressed.connect(refill_resource.bind(key))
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
var guide_only:=false
var hud_reveal:=1.
func reveal_standard_hud(fraction:float)->void:
	hud_reveal=fraction
	queue_redraw()
func resource_rail_rect() -> Rect2:
	var k:=VillageHudArt.factor(app)
	var edge:=VillageHudArt.inset(app)
	return Rect2(Vector2(app.w-edge.x-lerpf(387.,720.,0. if guide_only else hud_reveal)*k,edge.y+4.77*k),Vector2(627,45)*k)

func slot(kind: String) -> Rect2:
	var index := RESOURCE_KEYS.find(kind)
	if index<0: return Rect2()
	var rect := resource_rail_rect()
	var scale_factor := rect.size.x/RESOURCE_RAIL_SIZE.x
	return Rect2(rect.position+Vector2(CELL_EDGES[index]*scale_factor,0),Vector2((CELL_EDGES[index+1]-CELL_EDGES[index])*scale_factor,rect.size.y))

func resource_icon_center(kind: String) -> Vector2:
	var index := RESOURCE_KEYS.find(kind)
	var rail := resource_rail_rect()
	var anchor: Vector2 = Vector2(564,22) if kind=="diamonds" else ICON_POSITIONS[index]+Vector2.ONE*16
	return rail.position+anchor*rail.size.x/RESOURCE_RAIL_SIZE.x

static func compact_amount(value: int) -> String:
	if value<1000: return str(value)
	var tier := 1000000 if value>=1000000 else 1000
	var whole := floori(float(value)/tier)
	var digit := floori(float(value%tier)*10.0/tier)
	var suffix := "M" if tier==1000000 else "K"
	return str(whole)+("."+str(digit) if digit>0 else "")+suffix

func draw_resource_rail(font:Font)->void:
	var rect:=resource_rail_rect()
	draw_set_transform(rect.position,0.0,Vector2.ONE*VillageHudArt.factor(app))
	var rail_end:=lerpf(387.,627.,0. if guide_only else hud_reveal)
	draw_style_box(Skin201.plate(Skin201.TOP,Skin201.BRASS,13,4),Rect2(0,-1,rail_end,48))
	for x in [129,258,387,521]:
		if x+10<rail_end:draw_line(Vector2(x,10),Vector2(x,35),Color("edd29955"),1.0,true)
	for i in RESOURCE_KEYS.size():
		if i>=3 and (guide_only or hud_reveal<.92):break
		var key:String=RESOURCE_KEYS[i]
		var amount:int=app.model.diamonds() if key=="diamonds" else app.model.resident_count() if key=="residents" else displayed_amount(key)
		var quantity:=compact_amount(amount)
		if key!="diamonds":
			var limit:int=app.model.resident_capacity() if key=="residents" else resource_capacities["grain" if key=="tokens" else key]
			if i<3 and amount>limit:
				quantity=compact_amount(limit)+" +"+str(amount-limit)
			else:
				quantity+="/"+compact_amount(limit)
			var track:=Rect2(GAUGE_STARTS[i]+10,30,70,5)
			display_gauge(track,float(amount)/maxi(1,limit),Skin201.GOLD)
		var icon_size:=Vector2(42,39) if i==0 else Vector2(43,42) if i==4 else Vector2(34,38)
		var icon:=VillageHudArt.GEM if i==4 else resource_icon(key)
		var art_rect:=Rect2(ICON_POSITIONS[i],icon_size)
		var flash:=float(pulse.get(key,0.))
		if flash>0. and not app.reduced_ui_motion():
			var bloom:=sin(flash*PI)
			art_rect=art_rect.grow(2.*bloom)
			draw_circle(art_rect.get_center(),17.+5.*bloom,Color(1.,.8,.3,.27*flash),true,-1,true)
			Skin201.gleam(self,art_rect.position+Vector2(4,9),6.*bloom,Color("fff3ae"))
		draw_texture_rect(icon,art_rect,false)
		var room:=70.0 if i<4 else 35.0
		var point:=16
		while point>8 and font.get_string_size(quantity,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>room:point-=1
		var at:=Vector2(NUMBER_ENDS[i]-room-2,23 if i<4 else 28)
		draw_string_outline(font,at,quantity,HORIZONTAL_ALIGNMENT_RIGHT,room,point,3,Color("18151bdf"))
		draw_string(font,at,quantity,HORIZONTAL_ALIGNMENT_RIGHT,room,point,Color("ffdc86") if quantity.contains("+") else Color("fff6dc"))

	draw_set_transform(Vector2.ZERO)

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
	for key in refill_targets:
		var target:DemoButton=refill_targets[key]
		var bounds:=slot(key)
		target.position=bounds.position
		target.size=bounds.size
		target.visible=not guide_only and app.model.debug_resource_refill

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
	quest_flights.clear()
	story_receipts.clear()
	receipt_source=Vector2.INF
	held_quest_grain=0
	quest_fx.queue_redraw()
	sync_resource_counts(true)
func sync_resource_counts(immediate:bool=false)->void:
	layout_refill_targets()
	for kind in ["wood","stone","grain"]:
		resource_capacities[kind]=ResourceStorage.capacity(app.model,kind)
	for key in ["wood","stone","tokens","diamonds"]:
		var target:=float(app.model.state.get("grain",app.model.state.get("tokens",0)) if key=="tokens" else app.model.state.get(key,0))
		if key=="tokens":target=maxf(0.0,target-held_quest_grain)
		if immediate or not resource_counts.has(key):
			resource_counts[key]={"shown":target,"from":target,"target":target,"elapsed":COUNT_DURATION}
		elif resource_counts[key].target!=target:
			var count:Dictionary=resource_counts[key]
			count.from=count.shown;count.target=target;count.elapsed=0.0
	queue_redraw()
func display_gauge(rect:Rect2,amount:float,ink:Color)->void:
	draw_style_box(VillageHudArt.panel(Color("090d14"),4),rect.grow(1))
	draw_style_box(VillageHudArt.panel(Color("3c504d"),3),rect)
	rect.size.x*=clampf(amount,0.,1.)
	if rect.size.x<=0:return
	draw_style_box(VillageHudArt.panel(ink,3),rect)
	if rect.size.x>5:
		draw_line(rect.position+Vector2(2,1.4),Vector2(rect.end.x-2,rect.position.y+1.4),Color(1.,.98,.94,.46),1.,true)
		draw_circle(Vector2(rect.end.x-2.6,rect.get_center().y),1.35,Color(1.,1.,.98,.78),true,-1,true)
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

func quest_reward_effect(origins: PackedVector2Array,total: int,preview: bool) -> void:
	if total <= 0: return
	if origins.is_empty():
		app.audio.cue("reward_grain")
		return
	resource_burst("tokens",origins,false,0 if preview else total,true,true)

func resource_burst(kind: String, origins: PackedVector2Array, world_space: bool, delayed_credit: int, reward := false, reward_sound := false) -> void:
	if origins.is_empty(): return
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
	var needed:=HeroGrowth.needed_at(growth.level) if growth.level<HeroGrowth.cap(state) else 0
	return {"name":str(state.get("player_name",state.get("name","새벽"))),"level":growth.level,
		"xp":clampf(float(growth.xp)/needed,0,1) if needed>0 else 1.0,
		"settlement":clampf(app.model.built_count()/3.0,0,1)}

func _draw()->void:
	if not is_instance_valid(app.world) or app.model.state.is_empty():return
	var font:=VillageHudArt.font()
	var k:=VillageHudArt.factor(app)
	var origin:=VillageHudArt.inset(app)
	if guide_only:
		draw_resource_rail(font)
		return
	var values:=profile_values()
	growth_goal=Vector2(values.xp,values.settlement)
	if shown_growth.x<0 or app.reduced_ui_motion():shown_growth=growth_goal

	draw_set_transform(origin-Vector2(0,(1.-hud_reveal)*88.*k),0,Vector2.ONE*k)
	# Background alpha only. Artwork/text/track fills are never group faded.
	var background:=Skin201.plate(Skin201.TOP,Skin201.BRASS,13,4)
	draw_style_box(background,Rect2(0,3,312,77))
	draw_circle(Vector2(40,41),32,Color("112725"),true,-1,true)
	draw_arc(Vector2(40,41),31,0.,TAU,64,Color("ffd896"),1.4,true)
	draw_texture_rect(portrait,Rect2(4.5,2.75,67,76.18),false)
	draw_arc(Vector2(40,41),33.5,.24,2.90,40,Color("c09357"),1.35,true)
	draw_arc(Vector2(40,41),33.5,3.38,6.04,40,Color("ffdfa4"),1.35,true)
	for sx in [-1.,1.]:Skin201.gleam(self,Vector2(40+sx*33,41),3.6,Color("ffe9aa"))
	draw_line(Vector2(84,34),Vector2(295,34),Color("dac28b55"),1.,true)
	hud_text(font,Vector2(84,28),values.name,146,20)
	draw_style_box(Skin201.plate(Color("49351e"),Color("b9915f"),7),Rect2(239,11,58,21))
	hud_text(font,Vector2(239,26),"Lv. %d"%values.level,58,13,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 2:
		hud_text(font,Vector2(84,49+i*17),"경험치" if i==0 else "정착",54,13)
		var bar:=Rect2(139,41+i*17,158,7)
		display_gauge(bar,shown_growth[i],Color("82c2f9") if i==0 else Color("f0c57a"))
	draw_set_transform(Vector2.ZERO)
	draw_resource_rail(font)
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

func hud_text(font: Font,at: Vector2,value: String,width: int,point: int,align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string_outline(font,at,value,align,width,point,3,Color("253121d0"))
	draw_string(font,at,value,align,width,point,Color("fff1d4"))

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
