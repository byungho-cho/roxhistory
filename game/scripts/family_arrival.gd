class_name FamilyArrival
extends Node
# Only the committed joined flag is persistent. Interrupted conversations restart.
var app:Node
var bubble:Button
var headline:Label
var background:TextureRect
var portrait:TextureRect
var invitation:Control
const PORTRAIT_REGION:=Rect2(143,52,961,1165)
const BUBBLE_FRONT:=11.0
const ORIGINAL_HEIGHT:=44.0
const BUBBLE_HEIGHT:=ORIGINAL_HEIGHT*1.2
const BUBBLE_FONT_SIZE := 14
const BUBBLE_TEXT_PADDING := 10.0
const BUBBLE_TEXT_LEFT := 40.0 + BUBBLE_TEXT_PADDING
# The paper body spans y=12 to y=76 in the 105px crop, excluding the tail.
const BUBBLE_BODY_TOP := BUBBLE_HEIGHT * 12.0 / 105.0
const BUBBLE_BODY_HEIGHT := BUBBLE_HEIGHT * 64.0 / 105.0
var progress:ProgressBar
var talking:=false
var elapsed:=0.0
var arrival_wait:=0.
var visit_check_elapsed:=0.0
const MEETING := Vector2(1540,975)
func _init(owner_app:Node)->void:app=owner_app
func _ready()->void:
	app.model.resident_party_arrived.connect(_on_resident_party_arrived)
	bubble=DemoButton.new();bubble.name="FamilyConversation";bubble.z_index=22;bubble.text="";bubble.custom_minimum_size=Vector2(0,44);bubble.focus_mode=Control.FOCUS_NONE
	bubble.add_theme_font_size_override("font_size",BUBBLE_FONT_SIZE)
	# The shared button theme has pale hover text for dark buttons, unlike this bubble.
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color","font_disabled_color"]:
		bubble.add_theme_color_override(state,Color("49321e"))
	for state in ["normal","hover","pressed","focus"]:bubble.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	bubble.pressed.connect(request);app.stage.add_child(bubble)
	bubble.z_index=32
	background=make_paper(bubble)
	var icon:=AtlasTexture.new();icon.atlas=PlayChrome.RESIDENT_ICON;icon.region=PORTRAIT_REGION;icon.filter_clip=true
	portrait=app.picture(bubble,icon,Rect2(-4,-20,44,60));portrait.name="ResidentPortrait"
	headline=make_headline(bubble)
	invitation=Control.new()
	invitation.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bubble.add_child(invitation)
	invitation.hide()
	invitation.draw.connect(draw_invitation)
	progress=ProgressBar.new();progress.show_percentage=false;progress.size=Vector2(250,3);progress.mouse_filter=Control.MOUSE_FILTER_IGNORE;bubble.add_child(progress);progress.position=Vector2(10,BUBBLE_HEIGHT-4);progress.hide()
static func make_paper(parent: Control) -> TextureRect:
	var atlas := AtlasTexture.new()
	atlas.atlas = preload("res://assets/ui/v0158/resident-bubble-bg.png")
	atlas.region = Rect2(211, 11, 345, 105)
	atlas.filter_clip = true
	var paper := TextureRect.new()
	paper.texture = atlas
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(paper)
	return paper


static func make_headline(parent: Control) -> Label:
	var text := Label.new()
	text.theme = DemoArt.theme()
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size", BUBBLE_FONT_SIZE)
	text.add_theme_color_override("font_color", Color("49321e"))
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(text)
	return text


static func text_padding(text: Label) -> Vector2:
	return Vector2(BUBBLE_TEXT_PADDING, maxf(0.0, (BUBBLE_BODY_HEIGHT - text.get_minimum_size().y) * .5))


func busy_placing133()->bool:
	return app.choosing_plot or (is_instance_valid(app.build_preview) and app.build_preview.active())

func request()->void:
	if busy_placing133() or talking or app.modal or app.world_map_open or not app.application_active or not app.model.family_available():return
	var needed:int=app.model.family_visitor_count()
	if app.model.resident_capacity()-app.model.resident_count()<needed:
		show_capacity_needed();return
	if first_neighbor():ask();return
	finish()
func begin()->void:
	if not app.model.family_available():return
	if app.model.resident_capacity()-app.model.resident_count()<app.model.family_visitor_count():show_capacity_needed();return
	talking=true;elapsed=0;app.task="family";app.task_remaining=1.5;app.task_total=1.5
	app.world.player.face_target(Vector2(1590,900));progress.show()
func finish()->void:
	talking=false;progress.hide()
	var party:int=app.model.family_visitor_count()
	var first:bool=first_neighbor()
	app.world.animating_family_join=not first
	var joined:bool=app.model.join_family()
	app.world.animating_family_join=false
	if joined:
		app.world.player.play_village_gesture(&"talk")
		if first:
			app.tutorial.move_view(app.model.home_position(0)-Vector2(0,43.),1.19,1.08)
			app.show_character_guide("첫 주민이 합류했어요!", "이제 함께 마을을 가꿔요.",show_home,true,4)
		else:app.show_character_guide("주민 %d명이 합류했어요"%party,"새 주민이 마을에 자리를 잡았어요.")
	elif app.model.family_available() and app.model.resident_capacity()-app.model.resident_count()<party:show_capacity_needed()

func _on_resident_party_arrived()->void:
	if is_instance_valid(app.world) and app.screen=="play" and not app.world_map_open and app.application_active:
		app.world.player.play_village_gesture(&"listen")
func show_capacity_needed()->void:
	var free:int=maxi(0,app.model.resident_capacity()-app.model.resident_count())
	app.show_character_guide("주민 %d명이 기다리고 있어요"%app.model.family_visitor_count(),"빈자리 %d명 · 주민 움집을 짓거나 업그레이드해 주세요."%free)

func first_neighbor()->bool:
	return app.model.state.get("guided_intro",false) and not app.model.state.get("tutorial_skipped",false) and FirstQuests.current(app.model.state)==4 and app.model.built_count()>0

func show_home()->void:
	if not is_instance_valid(app.world) or app.screen!="play" or app.model.built_count()==0:return
	var home:Vector2=app.model.home_position(0)
	var chief:Vector2=app.model.building_position("chief")
	app.tutorial.move_view(home.lerp(chief,.77)-Vector2(0,52.),1.,1.05)
	app.tutorial.invite_chief()
func _process(delta:float)->void:
	if not is_instance_valid(app.world):return
	tick_neighbor(delta)
	if app.model.family_available() and not app.model.state.get("resident_guide_seen",false) and not app.modal and not busy_placing133() and not app.world_map_open and app.application_active:
		if first_neighbor() and not app.reduced_ui_motion() and arrival_wait<1.32:
			arrival_wait+=delta
			bubble.hide()
			return
		var next:Dictionary=app.model.state.duplicate(true);next.resident_guide_seen=true
		if app.model.commit(next):
			if first_neighbor():app.show_character_guide("첫 손님이 찾아왔어요!", "첫 주민을 만나 볼까요?",focus_visitors,true,3)
			else:app.show_character_guide("새 주민이 찾아왔어요","함께 머물 곳을 찾고 있어요.\n주민이나 말풍선을 눌러 마을로 맞이해 주세요.",focus_visitors)
	if app.application_active and app.screen=="play":
		visit_check_elapsed+=delta
		if visit_check_elapsed>=1.0:
			visit_check_elapsed=0.0;app.model.ensure_family_visit()
	bubble.visible=app.model.family_available() and not app.modal and not app.world_map_open and not busy_placing133()
	if bubble.visible and is_instance_valid(app.tutorial) and app.tutorial.farm_guided() and app.tutorial.farm_mode in ["menu","check","site","work","person","ready","built","done"] and app.tutorial.beat_time<8.6:
		bubble.hide()
	if bubble.visible and is_instance_valid(app.tutorial) and (app.tutorial.crop_note.visible or app.tutorial.first_delivery.visible or app.tutorial.hunt_invite.visible):bubble.hide()
	if not bubble.visible:return
	var first:=first_neighbor()
	if not first and is_instance_valid(app.building_menu) and app.building_menu.visible:
		bubble.hide()
		return
	background.visible=not first
	headline.visible=not first
	portrait.visible=not first
	invitation.visible=first
	headline.text="함께 마을을 가꾸어요…" if talking else ("눌러서 주민 맞이하기" if first_neighbor() else "함께 머물 곳을 찾고 있어요")
	var padding := BUBBLE_TEXT_LEFT + BUBBLE_TEXT_PADDING
	var width:float=headline.get_theme_font("font").get_string_size(headline.text,HORIZONTAL_ALIGNMENT_LEFT,-1,BUBBLE_FONT_SIZE).x+padding
	bubble.size=Vector2(minf(width,app.w-app.safe.x*2),BUBBLE_HEIGHT);background.position.x=BUBBLE_FRONT;background.size=Vector2(bubble.size.x-background.position.x,bubble.size.y)
	var inset := text_padding(headline)
	headline.position = Vector2(BUBBLE_TEXT_LEFT, BUBBLE_BODY_TOP + inset.y)
	headline.size = Vector2(bubble.size.x-padding, headline.get_minimum_size().y)
	progress.size.x=bubble.size.x-20
	var viewport:=Rect2(0,0,app.w,app.h).grow(4)
	var party_bounds:=Rect2()
	var transform_to_screen:Transform2D=app.world.get_global_transform_with_canvas()
	for resident in app.world.visitors:
		var bounds:Rect2=transform_to_screen*app.world.visitor_bounds(resident)
		if not viewport.intersects(bounds):continue
		party_bounds=party_bounds.merge(bounds) if party_bounds.has_area() else bounds
	var anchor:=Vector2(party_bounds.get_center().x,party_bounds.position.y)
	bubble.position=anchor-Vector2(bubble.size.x*.5,(54 if first else ORIGINAL_HEIGHT+5))
	# Keep the whole portrait and paper above the toolbar, even after a pan.
	var bottom:float = app.h-46.0
	if is_instance_valid(app.action_row) and app.action_row.visible:
		bottom = minf(bottom,app.action_row.get_global_rect().position.y-12.0)
	bubble.position.x=clampf(bubble.position.x,app.safe.x+8.0,maxf(app.safe.x+8.0,app.w-app.safe.x-bubble.size.x-8.0))
	bubble.position.y=minf(bubble.position.y,bottom-bubble.size.y)
	bubble.visible=party_bounds.has_area() and viewport.intersects(bubble.get_global_rect())
	if talking and app.task!="family":talking=false;progress.hide()
	bubble.set_meta("semantic_text",headline.text)
	if first:
		var tail=roundf(clampf(anchor.x-bubble.position.x,37,bubble.size.x-37))
		if tail!=invitation.get_meta("tail",0.):
			invitation.set_meta("tail",tail)
			invitation.queue_redraw()
	if first and invitation.size!=bubble.size:
		invitation.size=bubble.size
		invitation.queue_redraw()
	progress.value=100*(1-app.task_remaining/1.5) if talking else 0
func focus_visitors()->void:
	if app.screen!="play" or app.world_map_open:return
	if not app.model.family_available() or not is_instance_valid(app.world) or app.world.visitors.is_empty():return
	var bounds:=Rect2()
	for resident in app.world.visitors:
		var rect:Rect2=app.world.visitor_bounds(resident)
		bounds=bounds.merge(rect) if bounds.has_area() else rect
	if bounds.has_area():
		if first_neighbor():
			wave_age=0.
			app.tutorial.move_view(bounds.get_center()-Vector2(0,8),1.61,1.02)
		else:app.world.player.hold_tutorial_camera(bounds.get_center())

func _exit_tree()->void:
	if is_instance_valid(bubble):bubble.queue_free()

func draw_invitation()->void:
	var c:=invitation
	var frame=StyleBoxFlat.new()
	frame.set_corner_radius_all(19)
	frame.set_border_width_all(1)
	frame.bg_color=Color("102d30")
	frame.border_color=Color("f3c677")
	frame.shadow_size=3
	frame.shadow_color=Color("29160877")
	var w=minf(167.,c.size.x)
	var left=(c.size.x-w)*.5
	c.draw_style_box(frame,Rect2(left,0,w,40))
	for i in 15:
		var inset=19.-sqrt(361.-pow(17.-i,2.))
		c.draw_line(Vector2(left+inset,i+2),Vector2(left+w-inset,i+2),Color(.48,.81,.72,.22*(1.-i/15.)),1.)
	var x=clampf(c.get_meta("tail",c.size.x*.5),left+23,left+w-23)
	var tri=PackedVector2Array([Vector2(x-9,39),Vector2(x,48),Vector2(x+9,39)])
	c.draw_colored_polygon(tri,frame.bg_color)
	c.draw_line(Vector2(x-8,39),Vector2(x+8,39),frame.bg_color,2.)
	c.draw_polyline(tri,frame.border_color,1.4,true)
	c.draw_string(FigmaArt.TITLE,Vector2(0,27),"주민 맞이하기",HORIZONTAL_ALIGNMENT_CENTER,c.size.x,18,Color("fff0cd"))

var wave_age:=-1.
var performance:Texture2D
var welcome:Control
var accept:DemoButton
var phase:=""
var clock:=0.
var visitor:TrialResident
var destination:=Vector2.ZERO
var journey:=0.
var start:=Vector2.ZERO
var home:=Vector2.ZERO
var panel:Control
var motes:Control
var walk_time:=0.
var last_facing:=Vector2.ZERO

func welcome_pose(actor:TrialResident,n:int)->void:
	var sprite:=actor.resident_sprite
	if not performance:
		performance=preload("res://story_finish/neighbor.png")
	sprite.texture=performance
	sprite.scale=Vector2.ONE*(sprite.display_scale(true)*sprite.APPROVED_SIZE_ADJUSTMENT*.5)
	sprite.position=-Vector2(80.,178.)*sprite.scale
	sprite.region_rect=Rect2((n%8)*160,floorf(n/8.)*200,160,200)

func ask()->void:
	if app.world.visitors.is_empty() or not phase.is_empty():return
	visitor=app.world.visitors[0]
	wave_age=-1.
	visitor.resident_sprite.direction_index=0
	visitor.resident_sprite._pose_approved("idle",0.)
	home=app.model.home_position(0)
	start=visitor.position
	phase="ask"
	clock=0.
	app.gestures.clear()
	app.modal=true
	app.world.player.presentation_paused=true
	app.sync_audio()
	bubble.hide()
	welcome=Control.new()
	welcome.size=Vector2(app.w,app.h)
	welcome.name="FirstNeighbor"
	welcome.z_index=50
	app.overlay=welcome
	app.ui.add_child(welcome)
	welcome.set_meta("back_action",cancel_ask)
	var backdrop:=ColorRect.new()
	backdrop.size=welcome.size
	backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
	backdrop.name="NeighborFocus"
	var soft:=ShaderMaterial.new()
	soft.shader=preload("res://scripts/story_focus.gdshader")
	soft.set_shader_parameter("screen",welcome.size)
	soft.set_shader_parameter("at",welcome.size*.5-Vector2(0,34))
	backdrop.material=soft
	welcome.add_child(backdrop)
	if not app.reduced_ui_motion():
		backdrop.create_tween().tween_property(backdrop,"modulate:a",1.,.35).from(0.)
	motes=Control.new()
	motes.size=welcome.size
	motes.mouse_filter=Control.MOUSE_FILTER_IGNORE
	welcome.add_child(motes)
	motes.draw.connect(draw_motes)
	panel=Control.new()
	panel.size=Vector2(774,130)
	var k:=minf((app.w-2.*app.safe.x-42.)/774.,(app.h-2.*app.safe.y)/530.)
	panel.scale=Vector2.ONE*k
	panel.position=Vector2((app.w-panel.size.x*k)*.5,app.h-app.safe.y-154.*k)
	welcome.add_child(panel)
	panel.draw.connect(draw_words)
	var ink:TextureRect=app.picture(panel,RegionMarkers.miniature("amsa"),Rect2(23,19,126,92))
	ink.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ink.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ink.mouse_filter=Control.MOUSE_FILTER_IGNORE
	FigmaArt.text(panel,"첫 손님",Rect2(158,19,100,35),19,FigmaArt.TITLE,Color("f7d89c"))
	FigmaArt.text(panel,"저도 이 마을에서 함께 살아도 될까요?",Rect2(162,54,366,54),22,FigmaArt.TITLE,Color("fff1d3"),false)
	accept=FigmaArt.button(panel,"gold",Rect2(524,52,182,61),"",accept_guest,app)
	accept.name="JoinVillage"
	accept.accessibility_name="함께하기"
	FigmaArt.text(accept,"함께하기",Rect2(0,0,182,61),23,FigmaArt.TITLE,Color("492209"))
	accept.enable_art_feedback()
	var later:=DemoButton.new()
	later.name="DeferWelcome"
	later.position=Vector2(710,10)
	later.size=Vector2(52,52)
	later.accessibility_name="나중에 맞이하기"
	for state in ["normal","pressed","focus","hover"]:later.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	panel.add_child(later)
	preload("res://scripts/story_medal.gd").attach(later,false)
	later.get_child(0).scale=Vector2.ONE*.63
	later.get_child(0).position=Vector2.ONE*9.62
	later.enable_art_feedback()
	later.pressed.connect(cancel_ask)
	if not app.reduced_ui_motion():
		panel.modulate.a=0.
		var open:=panel.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		open.tween_property(panel,"modulate:a",1.,.29)
		open.tween_property(panel,"position:y",panel.position.y,.32).from(panel.position.y+14.)
	app.tutorial.move_view(start-Vector2(0,16),1.88,.84)
	app.audio.cue("guide_open")

func draw_words()->void:
	for i in 3:
		var shape:=StyleBoxFlat.new()
		shape.set_corner_radius_all(19-i*3)
		shape.set_border_width_all(2 if i<2 else 1)
		shape.bg_color=[Color("4a311e"),Color("173d40"),Color("0b2d32")][i]
		shape.border_color=[Color("331c10"),Color("f6d18c"),Color("aa8248")][i]
		if i==0:
			shape.shadow_color=Color("150b04b3")
			shape.shadow_size=12
		panel.draw_style_box(shape,Rect2(0,0,774,130).grow(-[0,3,8][i]))
	for i in 6:
		panel.draw_arc(Vector2(641,170),123+i*7,3.49,5.49,64,Color("9aceba12"),1.4,true)
	panel.draw_line(Vector2(265,36),Vector2(690,36),Color("956935"),1.2,true)
	for q in [Vector2(156,36),Vector2(265,36),Vector2(690,36)]:
		panel.draw_colored_polygon(PackedVector2Array([q-Vector2(5,0),q-Vector2(0,5),q+Vector2(5,0),q+Vector2(0,5)]),Color("f8d792"))

func draw_motes()->void:
	var c:=motes
	if not is_instance_valid(visitor):return
	var at:Vector2=app.world.get_global_transform_with_canvas()*visitor.position
	var quiet:bool=app.reduced_ui_motion()
	var dim:=.045 if phase=="ask" else .025
	c.draw_rect(Rect2(Vector2.ZERO,c.size),Color(.025,.067,.068,dim*(1. if quiet else smoothstep(0.,.23,clock) if phase=="ask" else 1.-smoothstep(0.,.5,clock))))
	if phase=="ask" or phase=="arrive":
		var done:=phase=="arrive"
		var u:=.5 if quiet else smoothstep(0.,.72,clock)
		c.draw_set_transform(at,0,Vector2(1,.36))
		for i in 9:c.draw_circle(Vector2.ZERO,(55.+u*13.)-i*5.,Color(1.,.78,.24,.044),true,-1,true)
		c.draw_arc(Vector2.ZERO,42.+u*14.,0.,TAU,64,Color(1.,.85,.42,.84),1.8,true)
		c.draw_set_transform(Vector2.ZERO)
		if quiet:return
		for j in (32 if done else 14):
			var a:=j*2.4
			var t:=clampf((clock-.012*j)*1.22,0.,1.) if done else fposmod(.57*clock+.27*j,1.)
			var pt:=at+Vector2((45.+j%5*6.+(27.*t if done else 0.))*cos(a),sin(a)*18.-t*(42.+j%7*16.))
			var r:=sin(PI*t)*(4.4 if done else 2.7)
			if r<=.1:continue
			c.draw_circle(pt,r*1.6,Color(1.,.67,.15,.18),true,-1,true)
			c.draw_set_transform(pt,0.,Vector2(r*.58,r))
			c.draw_colored_polygon(PackedVector2Array([Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]),Color("fff5b9"))
			c.draw_set_transform(Vector2.ZERO)

func cancel_ask()->void:
	if phase!="ask":return
	phase=""
	wave_age=-1.
	if is_instance_valid(visitor):visitor.resident_sprite._pose_approved("idle",0.)
	if app.overlay==welcome:app.close_modal()
	focus_visitors()

func accept_guest()->void:
	if phase!="ask" or app.overlay!=welcome or not is_instance_valid(visitor):return
	if not first_neighbor() or not app.model.family_available() or app.model.resident_count()>=app.model.resident_capacity():
		cancel_ask()
		return
	if app.reduced_ui_motion():
		panel.hide()
		welcome.get_node("NeighborFocus").hide()
	else:
		var close:=panel.create_tween().set_parallel()
		close.tween_property(panel,"modulate:a",0.,.2)
		close.tween_property(welcome.get_node("NeighborFocus"),"modulate:a",0.,.36)
		close.tween_property(panel,"position:y",panel.position.y+12.,.21)
		accept.disabled=true
	phase="bow"
	clock=0.
	welcome.set_meta("back_action",func():pass)
	visitor.collision_mask=1
	destination=app.world.resident_spawn_position(0)
	var valid:=visitor._plan_job_route(destination)
	visitor.collision_mask=0
	if not valid or app.reduced_ui_motion():
		phase="skip"
		return
	journey=0.
	var p:=start
	for pt in visitor.job_route:
		journey+=p.distance_to(pt)
		p=pt
	walk_time=clampf(journey/99.,1.3,10.)
	print("NEIGHBOR route ",start," to ",destination," length ",journey," span ",walk_time)
	app.audio.cue("select")

func tick_neighbor(dt:float)->void:
	if not app.application_active or app.screen!="play" or app.world_map_open:return
	if phase=="":
		if wave_age>=0. and not app.modal and not app.world.visitors.is_empty() and not app.reduced_ui_motion():
			wave_age+=dt
			if wave_age>.45:welcome_pose(app.world.visitors[0],clampi(int((wave_age-.45)*30),0,53))
			if wave_age>2.26:wave_age=-1.
		return
	if not is_instance_valid(visitor) or not is_instance_valid(welcome) or app.overlay!=welcome:
		if is_instance_valid(visitor):
			visitor.position=start
			visitor.resident_sprite.pose(Vector2.DOWN,false,"",0.,0.,{},"",0.)
		if is_instance_valid(welcome) and app.overlay==welcome:app.close_modal(false)
		phase=""
		return
	clock+=dt
	motes.queue_redraw()
	var sprite:=visitor.resident_sprite
	match phase:
		"ask":
			if not app.reduced_ui_motion():sprite.pose(Vector2.DOWN,false,"",0.,clock,{},"",0.)
		"bow":
			welcome_pose(visitor,clampi(55+int(clock*30.),55,87))
			if clock>=1.1:
				phase="walk"
				clock=0.
				app.tutorial.move_view(destination.lerp(home,.53)-Vector2(0,43),1.54,walk_time+.27)
		"walk":
			var u:=clampf(clock/walk_time,0.,1.)
			var last:=clampf((clock-dt)/walk_time,0.,1.)
			var d:=journey*((u-last)*.72+(smoothstep(0.,1.,u)-smoothstep(0.,1.,last))*.28)
			if u>=1.:d=journey+1.
			while d>0. and not visitor.job_route.is_empty():
				var target:=visitor.job_route[0]
				var before:=visitor.position
				visitor.position=before.move_toward(target,d)
				var amount:=before.distance_to(visitor.position)
				d-=amount
				if amount>.001:last_facing=before.direction_to(target)
				sprite.advance_walk(amount)
				if visitor.position.is_equal_approx(target):visitor.job_route.remove_at(0)
				elif amount<.001:break
			sprite.pose(last_facing,true,"",0.,0.,{},"",0.)
			if visitor.job_route.is_empty():
				sprite.pose(Vector2.DOWN,false,"",0.,0.,{},"",0.)
				phase="arrive"
				clock=0.
				app.audio.cue("select")
		"arrive","skip":
			if phase=="skip" or clock>.89:
				phase=""
				app.close_modal(false)
				finish()
