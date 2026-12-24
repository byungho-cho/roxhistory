class_name ConstructionProgress
extends Control

# Figma 582:83 geometry follows its building, with a minimum readable size.
var app: Node
var fill: TextureRect
var timer: Label
var percent:Label
var hammer: TextureRect
var clock := 0.0
var gathering:=false
var upgrading:=false
var building_key:="chief"
var construction_uid:=""
var cancel_button:DemoButton
var cancel_holder:Control
var cancel_pointer:=-2
var timber_tiles:Array[TextureRect]=[]
var timber_count:=-1
var hammer_age:=1.0
const TIMBER_SLOTS:=10
const TIMBER_PITCH:=15.6

func _init(owner_app: Node, for_gathering:bool=false,for_upgrade:bool=false) -> void:
	app = owner_app;gathering=for_gathering;upgrading=for_upgrade

func _ready() -> void:
	if not gathering:
		ready_build_hud()
		if is_instance_valid(cancel_button) and app.building_workflow.protected_build(construction_uid,upgrading):
			cancel_button.disabled=true
			cancel_holder.hide()
		return
	name="ChiefUpgradeProgress" if upgrading else ("GatheringTimeProgress" if gathering else "ConstructionTimeProgress")
	z_index=24
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(410,72)
	scale = Vector2.ONE*0.65
	var track := Panel.new()
	track.position = Vector2(50 if gathering else 70,8)
	track.size = Vector2(350 if gathering else 330,54)
	var style := StyleBoxFlat.new()
	style.bg_color = PlayChrome.TRACK_COLOR if gathering else Color(0.122,0.161,0.102,0.72)
	style.border_color = PlayChrome.TRACK_RIM if gathering else Color(0.769,0.639,0.38,0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(27 if gathering else 14)
	track.add_theme_stylebox_override("panel",style)
	add_child(track)
	fill = TextureRect.new()
	fill.position = Vector2(53,11) if gathering else Vector2(75,13)
	fill.size = Vector2(160,48 if gathering else 44)
	fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.colors = PackedColorArray([Color(0.698,0.91,0.329,0.92),Color(0.231,0.569,0.129,0.92)])
	if gathering:
		gradient.gradient.offsets=PackedFloat32Array([0,.48,1])
		gradient.gradient.colors=PackedColorArray(PlayChrome.FILL_COLORS)
	gradient.fill_from = Vector2(0,0)
	gradient.fill_to = Vector2(0,1)
	fill.texture = gradient
	var rounded := ShaderMaterial.new()
	rounded.shader = preload("res://shaders/progress_round.gdshader")
	if gathering:rounded.set_shader_parameter("corner_radius",24.0)
	fill.material = rounded
	add_child(fill)
	timer = Label.new()
	timer.position = Vector2(170,13)
	if gathering:
		timer.position=Vector2(120,8)
		timer.size=Vector2(230,52)
		timer.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		timer.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	timer.theme = DemoArt.theme()
	timer.add_theme_font_size_override("font_size",24 if gathering else 30)
	timer.add_theme_color_override("font_color",Color("fffae0"))
	timer.add_theme_color_override("font_outline_color",Color("30251b"))
	timer.add_theme_constant_override("outline_size",3)
	add_child(timer)
	hammer = TextureRect.new()
	hammer.texture = preload("res://assets/effects/construction-hammer.png")
	hammer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hammer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hammer.position = Vector2(17,-5.4)
	hammer.size = Vector2(72,76.8)
	hammer.pivot_offset = Vector2(25,65)
	add_child(hammer)
	for child in get_children(): child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if upgrading or not construction_uid.is_empty():
		cancel_holder=Control.new();cancel_holder.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(cancel_holder)
		cancel_button=HudButtons.create(cancel_holder,false,request_cancel,"CancelConstruction")
		cancel_button.accessibility_name="공사 취소 · 재료 90% 반환"
	visible = false

func _process(delta: float) -> void:
	if not gathering:
		process_build_hud(delta);return
	visible = app.task == ("gather" if gathering else "build") and is_instance_valid(app.world) and (not app.modal or app.camera_modal()) and not app.world_map_open and app.application_active
	if upgrading:visible=app.screen=="play" and not upgrade_job().is_empty() and is_instance_valid(app.world) and (not app.modal or app.camera_modal()) and not app.world_map_open and app.application_active
	if not construction_uid.is_empty():visible=app.screen=="play" and not durable_job().is_empty() and is_instance_valid(app.world) and (not app.modal or app.camera_modal()) and not app.world_map_open and app.application_active
	if gathering:visible=visible and not app.gather_approach and app.world.art_nodes.has(app.task_target)
	if gathering and visible:visible=app.world.art_nodes[app.task_target].visible
	if not visible: clock = 0; cancel_pointer=-2; return
	clock += delta
	var remaining:float=app.task_remaining
	var total:float=app.task_total
	if upgrading or not construction_uid.is_empty():
		var job:=durable_job()
		remaining=maxf(0,float(job.finishes_at)-Time.get_unix_time_from_system())
		total=float(job.get("clock_duration",job.finishes_at-job.started_at))
	var ratio := clampf(1.0-remaining/maxf(0.001,total),0,1)
	fill.size.x = maxf(0.01,(344 if gathering else 320)*ratio)
	fill.material.set_shader_parameter("dimensions",fill.size)
	var seconds := maxi(0,int(ceil(remaining)))
	timer.text = "%02d:%02d:%02d" % [seconds/3600,(seconds/60)%60,seconds%60]
	hammer.rotation = 0 if gathering else deg_to_rad(8+sin(clock*TAU/0.6)*12)
	if gathering:
		for node in app.model.nodes():
			if str(node.id)==app.task_target:hammer.texture=DemoArt.icon(str(node.kind));break
	var point: Vector2 = app.world.get_global_transform_with_canvas()*app.world.site.position
	var world_zoom:float=app.world.get_global_transform_with_canvas().get_scale().x
	scale=Vector2.ONE*HudButtons.world_scale(world_zoom)
	position = point-Vector2(size.x*scale.x*.5,150*world_zoom+size.y*scale.y)
	if not construction_uid.is_empty():
		var job:=durable_job()
		var at:Vector2=app.world.get_global_transform_with_canvas()*DemoConfig.point(job.get("position",[0,0]))
		position=at-Vector2(size.x*scale.x*.5,170*world_zoom+size.y*scale.y)
	if upgrading:
		var chief:Sprite2D=upgrade_sprite()
		if chief==null:hide();return
		var bounds:Rect2=chief.get_global_transform_with_canvas()*chief.get_rect()
		position=Vector2(bounds.get_center().x-size.x*scale.x*.5,bounds.position.y-size.y*scale.y-5)
	if gathering:
		scale*=2.0/3.0
		var image:Sprite2D=app.world.art_nodes[app.task_target].get_child(0)
		var bounds:Rect2=image.get_global_transform_with_canvas()*image.get_rect()
		position=Vector2(bounds.get_center().x-size.x*scale.x*.5,bounds.position.y-size.y*scale.y-5)
	var viewport:=Rect2(0,0,app.w,app.h).grow(4)
	var anchor:=position+Vector2(size.x*scale.x*.5,size.y*scale.y)
	if not viewport.intersects(Rect2(anchor-Vector2(40,12),Vector2(80,175*world_zoom+12))):
		hide()
		return
	var safe_x:=clampf(position.x,app.safe.x,maxf(app.safe.x,app.w-app.safe.x-size.x*scale.x))
	position.x=move_toward(position.x,safe_x,24)
	position.y=move_toward(position.y,maxf(position.y,app.safe.y),24)

	if gathering and is_instance_valid(app.resident_panel):
		# Keep the world timer clear of the fixed top HUD, including the map button.
		for hud in app.resident_panel.fixed_hud_rects():
			if hud.position.y<app.h*.4 and hud.intersects(Rect2(position,size*scale)):
				position.y=hud.end.y+5

	if is_instance_valid(cancel_button):
		cancel_holder.scale=Vector2.ONE/scale
		cancel_holder.position=Vector2(size.x+4/scale.x,36-22/scale.y)

func request_cancel()->void:
	if upgrading:app.building_workflow.request_cancel_upgrade(building_key)
	elif not construction_uid.is_empty():app.building_workflow.request_cancel_construction(construction_uid)

func ready_build_hud()->void:
	name="ChiefUpgradeProgress" if upgrading else "ConstructionTimeProgress";z_index=46;mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(178,57)*ConstructionHudArt.UNIT;scale=Vector2.ONE
	ConstructionHudArt.picture(self,ConstructionHudArt.FINAL+"progress-stone.png",Rect2(0,0,178,57),"IntegratedStone")
	fill=TextureRect.new();fill.name="TimberProgressFill";fill.position=Vector2(11,39.75)*ConstructionHudArt.UNIT;fill.size=Vector2(.01,10.7*ConstructionHudArt.UNIT);fill.mouse_filter=Control.MOUSE_FILTER_IGNORE;fill.clip_contents=true;add_child(fill)
	for i in TIMBER_SLOTS:
		timber_tiles.append(ConstructionHudArt.picture(fill,ConstructionHudArt.FINAL+"progress-timber.png",Rect2(TIMBER_PITCH*i,0,15.75,10.7),"Timber"+str(i)))
	percent=ConstructionHudArt.caption(self,"",Rect2(96,14,42,21),12);percent.name="ConstructionPercent"
	timer=ConstructionHudArt.caption(self,"",Rect2(11,14,85,21),15.5);timer.name="ConstructionCountdown";timer.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	if upgrading or not construction_uid.is_empty():
		cancel_holder=Control.new();cancel_holder.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(cancel_holder)
		cancel_button=ConstructionHudArt.button(cancel_holder,ConstructionHudArt.FINAL+"progress-cancel.png",Rect2(141,6,26,26),"CancelConstruction")
		cancel_button.pressed.connect(request_cancel);cancel_button.accessibility_name="공사 취소 · 기존 반환 규칙 적용"
	hammer=ConstructionHudArt.picture(self,ConstructionHudArt.FINAL+"progress-hammer.png",Rect2(0,27,25.2,31.2),"ConstructionHammer");hammer.pivot_offset=Vector2(12.6,25)*ConstructionHudArt.UNIT;hammer.hide()
	visible=false

# New builds only. Existing jobs, upgrades, tutorials and reduced motion skip this.
var reveal_left:=0.
func reveal_after_placement()->void:
	reveal_left=.33
	hide()
	modulate.a=0.
	cancel_pointer=-2
	cancel_button.disabled=true

func process_build_hud(delta:float)->void:
	if reveal_left>0.:
		reveal_left=maxf(0.,reveal_left-delta)
		modulate.a=1.-smoothstep(0.,.14,reveal_left)
		cancel_button.disabled=reveal_left>0.
		if reveal_left>=.14:
			hide()
			return
	visible=is_instance_valid(app.world) and app.screen=="play" and (not app.modal or app.camera_modal()) and not app.world_map_open and app.application_active
	if visible:
		if upgrading or not construction_uid.is_empty():visible=not durable_job().is_empty()
		else:visible=app.task=="build"
	if not visible:
		assess_site=true
		clock=0;cancel_pointer=-2;timber_count=-1;hammer_age=1.;hammer.hide();return
	clock+=delta
	var remaining:float=app.task_remaining;var total:float=app.task_total
	if upgrading or not construction_uid.is_empty():
		var job:=durable_job();remaining=maxf(0,float(job.finishes_at)-Time.get_unix_time_from_system());total=float(job.get("clock_duration",job.finishes_at-job.started_at))
	var ratio:=clampf(1.0-remaining/maxf(.001,total),0,1)
	if not construction_uid.is_empty() and is_instance_valid(app.tutorial) and ((app.tutorial.active() and durable_job().get("kind","")=="chief") or (app.model.state.get("guided_intro",false) and FirstQuests.current(app.model.state)==3 and durable_job().get("kind","")=="hut" and not app.modal and not (app.build_side.visible or app.first_book.visible))):
		if not cancel_button.has_meta("guide_medal"):
			cancel_button.set_meta("guide_medal",true)
			cancel_button.art_feedback.get_node("Icon").hide()
			cancel_button.art_feedback.size=cancel_button.size
			preload("res://scripts/story_medal.gd").attach(cancel_button.art_feedback,false)
			var icon:Control=cancel_button.art_feedback.get_child(-1)
			icon.scale=Vector2.ONE*.46
			icon.position=cancel_button.size*.27
		for item in get_children():
			if item is CanvasItem and item!=cancel_holder:item.hide()
		var anchor:Vector2=app.world.get_global_transform_with_canvas()*DemoConfig.point(durable_job().position)
		if not get_viewport_rect().grow(6.).has_point(anchor):hide();return
		anchor+=Vector2(0,52)
		anchor.x=clampf(anchor.x,107,app.w-121.)
		if anchor.y>app.h-36.:anchor.y-=192.
		position=anchor+Vector2(72.,0.)-cancel_button.position-cancel_button.size*.5
		return
	if (upgrading or not construction_uid.is_empty()) and not cancel_button.has_meta("guide_medal"):
		show_site128(ratio,remaining)
		return
	update_timber(ratio,delta)
	percent.text="%d%%"%clampi(floori(ratio*100),0,99 if remaining>0 else 100)
	var seconds:=maxi(0,int(ceil(remaining)));timer.text="%02d:%02d:%02d"%[seconds/3600,(seconds/60)%60,seconds%60]
	var zoom:float=app.world.get_global_transform_with_canvas().get_scale().x
	var point:Vector2=app.world.get_global_transform_with_canvas()*app.world.site.position
	var bounds:=Rect2(point-Vector2(0,170*zoom),Vector2(0,170*zoom))
	if upgrading:
		var image:=upgrade_sprite()
		if image==null:hide();return
		bounds=image.get_global_transform_with_canvas()*BuildingVisuals.visible_rect(image)
	elif not construction_uid.is_empty():
		var effect=app.world.get_node_or_null("ConstructionEffects_"+construction_uid.replace(":","_"))
		if effect and is_instance_valid(effect.scaffold):bounds=effect.scaffold.get_global_transform_with_canvas()*effect.scaffold.get_rect()
		else:
			point=app.world.get_global_transform_with_canvas()*DemoConfig.point(durable_job().get("position",[0,0]));bounds.position=point-Vector2(0,170*zoom)
	if not Rect2(Vector2.ZERO,Vector2(app.w,app.h)).intersects(bounds.grow(4)):hide();return
	scale=Vector2.ONE
	var y:=bounds.position.y-size.y+12*ConstructionHudArt.UNIT
	if y<app.safe.y:y=bounds.end.y+8
	position=ConstructionHudArt.place_group(app,Vector2(bounds.get_center().x-size.x*.5,y),size)
func update_timber(ratio:float,delta:float)->void:
	var count:=clampi(floori(ratio*TIMBER_SLOTS),0,TIMBER_SLOTS)
	# First visibility/resume reflects the saved job directly, with no replay
	# of missed strikes. A multi-slot jump produces only the newest strike.
	if timber_count>=0 and count>timber_count and count<TIMBER_SLOTS:
		hammer_age=0.
		hammer.position=Vector2(11+TIMBER_PITCH*(count-1)+15.75*.5-12.6,27)*ConstructionHudArt.UNIT
	elif timber_count<0 or count<timber_count or count==TIMBER_SLOTS:hammer_age=1.
	timber_count=count
	fill.size.x=maxf(.01,((count-1)*TIMBER_PITCH+15.75)*ConstructionHudArt.UNIT) if count>0 else .01
	for i in timber_tiles.size():timber_tiles[i].visible=i<count
	hammer_age+=maxf(0.,delta)
	hammer.visible=count>0 and hammer_age<.26
	if hammer.visible:
		var t:=hammer_age/.26
		hammer.rotation=deg_to_rad(lerpf(-28.,12.,smoothstep(0.,.45,t))-12.*smoothstep(.5,1.,t))
		hammer.modulate.a=smoothstep(0.,.12,t)*(1.-smoothstep(.7,1.,t))
func durable_job()->Dictionary:
	return app.building_workflow.construction_job(construction_uid) if not construction_uid.is_empty() else upgrade_job()
func upgrade_job()->Dictionary:
	if building_key=="chief":return app.model.state.get("chief_upgrade",{})
	return app.model.lookup_building(building_key).get("data",{}).get("upgrade",{})
func upgrade_sprite()->Sprite2D:
	return app.world.building_sprite(building_key)

# Explicit ownership for the detached X hit target: it can lie outside the
# scaled progress Control bounds and behind later full-screen GUI siblings.
func _input(event:InputEvent)->void:
	if reveal_left>0. or not is_instance_valid(cancel_button) or not cancel_button.is_visible_in_tree() or not is_visible_in_tree() or (app.modal and not app.camera_modal()) or not app.application_active:
		cancel_pointer=-2
		return
	var pointer:=-2
	var down:=false
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		pointer=-1;down=event.pressed
	elif event is InputEventScreenTouch:
		pointer=event.index;down=event.pressed
	else:return
	var inside:bool=cancel_button.get_global_rect().has_point(event.position) and not (is_instance_valid(app.resident_panel) and app.resident_panel.fixed_hud_at(event.position))
	if down and inside and cancel_pointer==-2:
		cancel_pointer=pointer
		get_viewport().set_input_as_handled()
	elif not down and cancel_pointer==pointer:
		cancel_pointer=-2
		get_viewport().set_input_as_handled()
		if inside and not (event is InputEventScreenTouch and event.canceled):request_cancel()

var site_style:StyleBoxFlat
var site_progress:=0.
var assess_site:=true
var below_site:=false
func paint_site128()->void:
	draw_style_box(site_style,Rect2(1,2,167,38))
	draw_line(Vector2(33,32),Vector2(124,32),Color("08191b"),4.,true)
	if site_progress>0.:
		var tip:=Vector2(33.+91.*site_progress,32.)
		draw_line(Vector2(33,32),tip,Color("efbf68"),3.,true)
		draw_circle(tip,1.75,Color("fff1ac"),true,-1,true)
	if cancel_holder.visible:draw_line(Vector2(130,10),Vector2(130,32),Color("85978984"),1.,true)
func paint_x128()->void:
	for y in [-1,1]:
		cancel_button.art_feedback.draw_line(Vector2(15,22-7*y),Vector2(29,22+7*y),Color("ffe5b9"),2.6,true)

func show_site128(ratio:float,remaining:float)->void:
	if not site_style:
		get_node("IntegratedStone").hide()
		fill.hide()
		size=Vector2(169 if cancel_holder.visible else 136,42)
		site_style=StyleBoxFlat.new()
		site_style.bg_color=Color("132a2ceF")
		site_style.border_color=Color("deb979")
		site_style.set_border_width_all(1)
		site_style.set_corner_radius_all(13)
		site_style.shadow_size=4
		site_style.shadow_offset=Vector2(0,2)
		site_style.shadow_color=Color("29170760")
		draw.connect(paint_site128)
		cancel_button.position=Vector2(127,-1)
		cancel_button.art_feedback.get_node("Icon").hide()
		cancel_button.art_feedback.draw.connect(paint_x128)
		cancel_button.art_feedback.queue_redraw()
		timer.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		percent.position=Vector2(85,3)
		percent.size=Vector2(40,25)
		percent.add_theme_color_override("font_color",Color("ffda8d"))
		percent.add_theme_font_size_override("font_size",13)
		timer.position=Vector2(29,3)
		timer.size=Vector2(58,25)
		timer.add_theme_font_size_override("font_size",15)
		hammer.position=Vector2(8,8)
		hammer.size=Vector2(21,26)
		hammer.pivot_offset=Vector2(16,21)
		hammer.modulate=Color("ffdfac")
	hammer.show()
	hammer.rotation=0. if app.reduced_ui_motion() else -.36*pow(1.-fposmod(clock*1.6,1.),4.)
	if site_progress!=ratio:
		site_progress=ratio
		fill.size.x=maxf(.01,ratio*320.)
		queue_redraw()
	var seconds:=ceili(remaining)
	timer.text="%02d:%02d"%[seconds/60,seconds%60] if seconds<3600 else "%d:%02d:%02d"%[seconds/3600,(seconds/60)%60,seconds%60]
	timer.add_theme_font_size_override("font_size",12 if seconds>=3600 else 15)
	percent.text="%d%%"%floori(100.*ratio)
	var job:=durable_job()
	var xf:Transform2D=app.world.get_global_transform_with_canvas()
	var mid:Vector2=xf*(app.model.building_position(building_key) if upgrading else DemoConfig.point(job.position))
	var effect=app.world.get_node_or_null("ConstructionEffects_"+construction_uid.replace(":","_"))
	var top:=mid.y-110.*xf.x.length()
	if upgrading:
		var img:=upgrade_sprite()
		if not is_instance_valid(img):hide();return
		var rect:Rect2=img.get_global_transform_with_canvas()*BuildingVisuals.visible_rect(img)
		top=rect.position.y-4.
		if building_key=="chief":top-=24.
	elif effect and is_instance_valid(effect.scaffold):
		var frame:Rect2=effect.scaffold.get_global_transform_with_canvas()*effect.scaffold.get_rect()
		top=frame.position.y
		if is_instance_valid(effect.planned_building):
			var model:Rect2=effect.planned_building.get_global_transform_with_canvas()*effect.planned_building.get_rect()
			top=minf(top,model.position.y)
	if upgrading:effect=app.world.get_node_or_null("ChiefUpgradeEffects" if building_key=="chief" else "OwnedUpgradeEffects_"+building_key.replace(":","_"))
	if effect and is_instance_valid(effect.cover):
		var wrap:Rect2=effect.cover.get_global_transform_with_canvas()*effect.cover.cover_rect
		top=wrap.position.y
	if not get_viewport_rect().grow(4.).has_point(mid):hide();return
	var pos:=Vector2(mid.x-size.x*.5,top-size.y-10.)
	var bottom:=mid.y+VillageLayout.lot_span(str(job.kind))*16.*xf.x.length()+4.
	var avoid:Array[Rect2]=[]
	if is_instance_valid(app.resident_panel):avoid=app.resident_panel.fixed_hud_rects()
	if not is_in_group("job_bars132"):add_to_group("job_bars132")
	# Stable tree order. Only the later bar resolves a conflict.
	for other in get_tree().get_nodes_in_group("job_bars132"):
		if other==self:break
		if other.is_visible_in_tree():
			avoid.append(other.get_global_rect().grow(6.))
	if assess_site or clock<.15:
		bias132=0.
		for actor in app.world.residents:
			var anchor:Vector2=xf*actor.position
			if Rect2(pos,size).grow(30.).intersects(Rect2(anchor-Vector2(31.,110.)*xf.x.length(),Vector2(62.,115.)*xf.x.length())):
				bias132=46.*signf(mid.x-anchor.x)
				break
		# Leave the strip between neighboring sites free for their workers.
		for other in get_tree().get_nodes_in_group("job_bars132"):
			if other==self:break
			if not other.is_visible_in_tree():continue
			var d:Vector2=pos+size*.5-other.get_global_rect().get_center()
			if absf(d.x)<198. and absf(d.y)<118. and absf(d.x)>58.:
				bias132=48.*signf(d.x)
		below_site=ConstructionHudArt.resident_above128(app,Rect2(pos+Vector2(bias132,0),size))
		assess_site=false
		slot132=-1
	var under:=Vector2(pos.x,bottom)
	var picks:=[pos+Vector2(bias132,0.),under,pos+Vector2(74.,0),pos-Vector2(74.,0),under+Vector2(74.,0),under-Vector2(74.,0),pos-Vector2(0,53.),under+Vector2(0,53.)]
	var best:=INF
	var choice:=0
	var placed:=pos
	for i in picks.size():
		var wanted:Vector2=picks[i]
		var pt:=ConstructionHudArt.place_group(app,wanted,size)
		var box:=Rect2(pt,size)
		var score:=pt.distance_to(wanted)*2.+(0. if i%2==int(below_site) else 27.)+(44. if i>=2 else 0.)
		if i==slot132:score-=24.
		for rect in avoid:
			if rect.intersects(box):score+=240.+rect.intersection(box).get_area()
		if score<best:
			best=score
			choice=i
			placed=pt
	if cancel_pointer<0:
		position=placed
		slot132=choice

var slot132:=-1
var bias132:=0.
