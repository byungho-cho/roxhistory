class_name IntroTutorial
extends Control

const HAND := preload("res://assets/ui/tutorial/RoxHistory_Tutorial_Hand_Diagonal_v2.png")
const HAND_TIP := Vector2(280,1118)/1254.0

var app: Node
var target_id := ""
var plot := Vector2.INF
var stage_index := -1
var rejected: Array[String] = []
var started_travel := false
var retry_in := 0.0
var press_at := Vector2.INF
var pointer := -2
var age := 0.0
var reminder := 0.0
var construction_focus := Vector2.INF

func _init(owner: Node) -> void:
	app = owner
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 45

# Leaving the village before its first tick skips attachment of the guide controls.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for guide in [crop_note, first_delivery, hunt_invite]:
			if is_instance_valid(guide) and guide.get_parent() == null:
				guide.free()

func active() -> bool:
	return not app.review_all_menus and app.screen == "play" and not app.village_entry_active() and app.model.state.get("guided_intro", false) and FirstQuests.current(app.model.state) in [0, 1, 2]

# Keep tutorial controls local to this HUD. Never change the player's saved menu state.
var focused:=false
var build_only:=false
var restore_controls:Array[Control]=[]
var normal_quest_y:=0.

func sync_controls()->void:
	if app.screen!="play" or not is_instance_valid(app.chrome) or app.world_map_open:return
	var guided:bool=not app.review_all_menus and app.model.state.get("guided_intro",false) and not app.model.state.get("tutorial_skipped",false)
	if not guided and not focused:return
	var idx:int=FirstQuests.current(app.model.state)
	var receiving:bool=not app.chrome.story_receipts.is_empty()
	var focus:bool=guided and (idx in [0,1,2] or (focused and receiving))
	var build:bool=focus and idx==2 and not app.modal and not app.choosing_plot and app.model.pending_construction_count("chief")==0 and app.model.chief_level()==0
	if build and receiving and app.chrome.story_receipts.back().time<.74:build=false
	if focus:
		# Other HUD owners can restore their entries after this tutorial starts.
		for entry in [app.stage.get_node_or_null("JournalButton"),app.stage.get_node_or_null("FolioEntry"),app.stage.get_node_or_null("RecenterCamera"),app.map_toggle]:
			if is_instance_valid(entry) and entry.visible:
				if not restore_controls.has(entry):restore_controls.append(entry)
				entry.hide()
	if focus==focused and build==build_only:return
	var was_focused:=focused
	if was_focused and not focus and guided:app.menu_expanded=true
	focused=focus
	build_only=build
	if focused and not was_focused:
		normal_quest_y=app.quest_hud.position.y
		app.quest_hud.position.y=VillageHudArt.inset(app).y+3.
		app.chrome.guide_only=true
		app.chrome.queue_redraw()
		for c in [app.stage.get_node_or_null("LabEntry"),app.debug_shortcut]:
			if is_instance_valid(c) and c.visible:
				restore_controls.append(c)
				c.hide()
		for c in app.chrome.refill_targets.values():c.hide()
	app.apply_menu_state(false)
	app.action_row.show()
	app.build_button.modulate.a=.54 if focused and not build_only else 1.
	app.build_button.mouse_filter=Control.MOUSE_FILTER_IGNORE if focused and not build_only else Control.MOUSE_FILTER_STOP
	if focused:
		if build_only and not app.reduced_ui_motion():
			app.build_button.modulate.a=0.
			app.build_button.create_tween().tween_property(app.build_button,"modulate:a",1.,.18)
		return
	app.chrome.guide_only=false
	app.chrome.layout_refill_targets()
	app.chrome.queue_redraw()
	var motion:bool=not app.reduced_ui_motion()
	var reveal:Tween
	if motion:
		reveal=create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		reveal.tween_property(app.quest_hud,"position:y",normal_quest_y,.28)
		reveal.tween_method(app.chrome.reveal_standard_hud,0.,1.,.48)
	else:app.quest_hud.position.y=normal_quest_y
	if not FirstQuests.pending(app.model.state).is_empty() or app.review_all_menus:restore_controls.append(app.stage.get_node("QuestRewardEntry"))
	restore_controls.append(app.action_row)
	for c in restore_controls:
		if not is_instance_valid(c):continue
		c.show()
		if motion:
			c.modulate.a=0.
			reveal.tween_property(c,"modulate:a",1.,.28).set_delay(.12 if c!=app.action_row else .0)
	restore_controls.clear()
	app.update_debug_shortcut()
	begin_village()

# One visual beat per live unlock. Re-entering a village only establishes a baseline.
var last_unlock:=-1
var pending_unlock:=""
var reveal_delay:=0.
var reveal_age:=-1.
var reveal_button:Control

func tick_menu_reveal(dt:float)->void:
	if app.screen!="play" or not app.application_active or not is_instance_valid(app.action_row):return
	if app.review_all_menus or not FirstQuests.on_path(app.model.state):
		last_unlock=-1
		pending_unlock=""
		reveal_age=-1.
		return
	var stage:int=app.last_menu_stage
	if last_unlock>0 and stage==last_unlock+1 and stage in [2,3]:
		pending_unlock="가방" if stage==2 else "사냥"
		reveal_delay=0.
	last_unlock=stage
	if reveal_age>=0.:
		reveal_age+=dt
		if reveal_age>=1.14:reveal_age=-1.
	if pending_unlock.is_empty() or focused or app.modal or app.world_map_open or app.menu_animating or not app.menu_expanded or app.first_book.visible or app.choosing_plot:return
	for button in app.action_row.get_children():
		if button.get_meta("chapter_menu","")!=pending_unlock or not button.is_visible_in_tree():continue
		reveal_delay+=dt
		if reveal_delay<(.86 if stage==2 else .62):return
		reveal_button=button
		reveal_age=0.
		pending_unlock=""
		app.audio.cue("unlock_once")
		if not app.reduced_ui_motion():
			var art:Control=button.get_node("ActionVisual")
			var rest:=art.position.y
			var pop:=art.create_tween().set_trans(Tween.TRANS_SINE)
			pop.tween_property(art,"position:y",rest-6.,.21).set_ease(Tween.EASE_OUT)
			pop.tween_property(art,"position:y",rest,.31).set_ease(Tween.EASE_IN_OUT)
		break

func draw_menu_reveal()->void:
	if reveal_age<0. or app.screen!="play" or app.modal or app.world_map_open or not is_instance_valid(reveal_button) or not reveal_button.is_visible_in_tree():return
	var rect:=reveal_button.get_global_rect()
	var center:=rect.get_center()-Vector2(0,rect.size.y*.12)
	var quiet:bool=app.reduced_ui_motion()
	var fade:=smoothstep(0.,.14,reveal_age)*(1.-smoothstep(.55,1.14,reveal_age))
	var r:=rect.size.x*.50
	if quiet:
		ripple(center,r,fade*.62,1.)
		return
	var phase:=smoothstep(0.,.86,reveal_age)
	ripple(center,r*(.83+.39*phase),fade*.80,1.)
	for i in 8:
		var angle:=i*TAU/8.+.25
		var p:=center+Vector2.from_angle(angle)*r*(.82+.48*phase)
		glint(p,fade*(3.+i%3),.94*fade)

func _process(delta: float) -> void:
	if app.model.state.get("tutorial_choice_pending",false):return
	tick_menu_reveal(delta)
	tick_field(delta)
	if not crop_note.is_inside_tree():add_child(crop_note)
	crop_note.follow(self,app,delta)
	if not first_delivery.is_inside_tree():
		add_child(first_delivery)
		first_delivery.bind_app(app)
	first_delivery.update_run(delta)
	first_hunt_invitation(delta)
	if first_delivery.visible and first_delivery.step!="cut":crop_note.hide()
	tick_tracking(delta)
	tick_chief_step(delta)
	sync_controls()
	if is_instance_valid(app.world) and is_instance_valid(app.world.feedback):
		app.world.feedback.story_details=focused and not reduced
	track_fx(delta)
	tick_village(delta)
	sync_hint_depth()
	follow_trip(delta)
	home_path(delta)
	update_dawn()
	age += delta
	reminder = maxf(0, reminder-delta)
	if not active() or app.modal or not app.task.is_empty() or not app.navigation.action.is_empty():reminder = 0
	queue_redraw()
	if not active() or not app.application_active: return
	var current := FirstQuests.current(app.model.state)
	if is_instance_valid(app.quest_hud) and (not app.modal or FirstQuests.intro_reward_ready(app.model.state,current)):
		var line: String
		if FirstQuests.intro_reward_ready(app.model.state,current):line = "완료! 길잡이에게 보상을 받으세요."
		elif current < 2:
			var what := "나무" if current == 0 else "바위"
			if not app.task.is_empty():line = "채집 중이에요. 잠시 기다려 주세요."
			elif not app.navigation.action.is_empty():line = "%s까지 자동으로 이동해요." % what
			elif target_id.is_empty():line = "가까운 %s를 찾고 있어요." % what
			else:line = "손이 가리키는 %s를 눌러 주세요." % what
		elif app.model.pending_construction_count("chief") > 0:line = "촌장집을 짓고 있어요."
		elif not app.choosing_plot:line = "아래 ‘건설’을 눌러 주세요."
		elif app.build_preview.active():line = "파란 체크를 누르면 공사를 시작해요."
		else:line = "표시된 땅을 눌러 자리를 정하세요."
		app.quest_hud.explain_step(current,line)
	if current==2:
		var site:=Vector2.INF
		if app.model.chief_level()>0:
			site=app.model.building_position("chief")
		else:
			for job in app.model.construction_jobs():
				if job.kind=="chief":
					site=DemoConfig.point(job.position)
					break
		if site.is_finite():focus_construction(site)
		return
	if app.modal and not (current==0 and app.overlay is CharacterGuide and app.overlay.has_meta("preview_tree")):return
	if stage_index != current:
		stage_index = current
		target_id = ""
		started_travel = false
		retry_in = 0
		rejected.clear()
	if current >= 2 or FirstQuests.intro_reward_ready(app.model.state, current): return
	if started_travel and app.navigation.action.is_empty() and app.task.is_empty():
		reject_target()
	if not target_id.is_empty() and not app.model.gather_available(target_id, "hero"):
		reject_target()
	if not target_id.is_empty(): return
	retry_in -= delta
	if retry_in > 0: return
	retry_in = 1.0
	var kind: String = FirstQuests.INTRO_KINDS[current]
	var choices: Array[Dictionary] = []
	for node in app.model.nodes():
		if node.kind == kind and node.id not in rejected and app.model.gather_available(node.id, "hero"):
			choices.append(node)
	var player: Vector2 = app.world.player.position
	choices.sort_custom(func(a, b):return player.distance_squared_to(DemoConfig.point(a.position)) < player.distance_squared_to(DemoConfig.point(b.position)))
	for node in choices:
		var at := DemoConfig.point(node.position)
		if player.distance_to(at) <= float(DemoConfig.get_data().interact_radius) or not app.navigation.plan_route(app.world.gather_stand(at, kind,true), []).is_empty():
			target_id = node.id
			frame_site(at-Vector2(0,66 if current==0 else 32))
			return
	rejected.clear()

func reject_target() -> void:
	reminder = 0
	if not target_id.is_empty(): rejected.append(target_id)
	target_id = ""
	started_travel = false
	retry_in = 0

func handle_pointer(event: InputEvent) -> bool:
	var id := -2
	if event is InputEventScreenDrag and pointer==event.index and press_at.distance_to(event.position)>=14:
		press_at=Vector2.INF
	if event is InputEventMouseMotion and pointer==-1 and press_at.distance_to(event.position)>=14:
		press_at=Vector2.INF
	if event is InputEventScreenTouch: id = event.index
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not OS.has_feature("android"): id = -1
	if id == -2: return event is InputEventMouse or event is InputEventScreenDrag or event is InputEventGesture
	if event.pressed:
		if pointer == -2:
			pointer = id
			press_at = event.position
	elif pointer == id:
		pointer = -2
		if not (event is InputEventScreenTouch and event.canceled) and press_at.distance_to(event.position) < 14:
			tap(event.position)
	return true

func tap(at: Vector2) -> void:
	if not app.task.is_empty() or not app.navigation.action.is_empty(): return
	var current := FirstQuests.current(app.model.state)
	if FirstQuests.intro_reward_ready(app.model.state,current):return
	var world_at: Vector2 = app.world.get_global_transform_with_canvas().affine_inverse()*at
	if current < 2:
		for node in app.model.nodes():
			if node.id != target_id or not app.world.resource_hit(node,world_at): continue
			var point := DemoConfig.point(node.position)
			reminder = 0
			press_mark(at)
			if app.world.player.position.distance_to(point)<=float(DemoConfig.get_data().interact_radius):
				var stand:Vector2=app.world.gather_stand(point,node.kind,true)
				if stand.is_finite() and app.world.player.position.distance_to(stand)>14:
					started_travel=app.navigation.start("gather",node.id,stand,0,[],true)
					if started_travel:return
			if app.world.player.position.distance_to(point) <= float(DemoConfig.get_data().interact_radius):
				app.gather_action(node.id)
			else:
				started_travel = app.navigation.start("gather",node.id,app.world.gather_stand(point,node.kind,true))
				if not started_travel: reject_target()
			return
		reminder = .7
		return
	if app.model.pending_construction_count("chief") > 0: return
	reminder = 0
	if not app.choosing_plot:
		if build_only and app.build_button.get_global_rect().has_point(at):
			press_mark(at)
			app.construction_menu()
		else:reminder = .7
	elif app.build_preview.active():
		if app.build_preview.cost_display.confirm_button.get_global_rect().has_point(at):
			press_mark(at)
			app.confirm_build_preview()
		else:reminder = .7
	elif plot.is_finite() and world_at.distance_to(plot) < 65:
		if app.world.placement_requirement("chief",plot).is_empty():
			press_mark(at)
			app.build_preview.select_position(plot,"chief")
		else:choose_plot()
	else:reminder = .7

func choose_plot() -> bool:
	var center := DemoConfig.CHIEF_POSITION
	for radius in range(0, 601, 75):
		for i in (1 if radius == 0 else 16):
			var candidate := center + Vector2.from_angle(TAU*i/16.0)*radius
			if not app.world.placement_requirement("chief",candidate).is_empty(): continue
			plot = candidate
			focus_construction(plot)
			return true
	return false

func focus_construction(site:Vector2)->void:
	if construction_focus==site and app.world.player.manual_camera:return
	construction_focus=site
	frame_site(site-Vector2(0,56))

# Focus effects live in the same logical coordinate system as tutorial hit testing.
var shade:ColorRect
var focus_time:=0.
var focus_key:=""
var last_focus:=Vector2.INF
var last_press:=Vector2.INF
var since_press:=8.
var resolved:=-1
var closure:=0.
var last_work:=Vector2.INF
var last_progress:=0.
var job_time:=0.
var lens:Tween
var saved_zoom:=-1.
var reduced:=false
var jewel:=StyleBoxFlat.new()
var under:=StyleBoxFlat.new()
var gild:=StyleBoxFlat.new()

var guide_hand=Node2D.new()
var ground_hint:Node2D
func _ready()->void:
	guide_hand.name="ConfirmPointer"
	guide_hand.z_index=3
	add_child(guide_hand)
	guide_hand.draw.connect(draw_front_hand)
	prompt_box.set_border_width_all(1)
	prompt_box.set_corner_radius_all(12)
	prompt_box.shadow_size=4
	shade=ColorRect.new()
	shade.show_behind_parent=true
	shade.z_as_relative=false
	shade.z_index=29
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.material=ShaderMaterial.new()
	shade.material.shader=preload("res://scripts/guide_focus.gdshader")
	add_child(shade)
	shade.hide()
	for panel in [jewel,under,gild]:
		panel.set_corner_radius_all(5)
		panel.anti_aliasing=true
	jewel.set_corner_radius_all(12)
	jewel.set_border_width_all(1)
	jewel.border_color=Color("e7b862")
	jewel.bg_color=Color("09282af5")
	jewel.shadow_color=Color("10100bd0")
	jewel.shadow_size=5
	jewel.shadow_offset=Vector2(0,2)
	under.bg_color=Color("021419")
	gild.bg_color=Color("f6b945")

# One clock for focus and zoom prevents opposing camera and zoom motion.
var follow_point:=Vector2.INF
var approach_age:=0.
var lens_settled:=false
var arrive_age:=0.
var route_zoom:=1.
var work_zoom:=1.
var arrival_center:=Vector2.ZERO
var arrival_zoom:=1.
func frame_site(at:Vector2)->void:
	var hero:DemoPlayer=app.world.player
	if saved_zoom<0:saved_zoom=hero.zoom_factor
	var harvest:=FirstQuests.current(app.model.state)<2
	follow_point=at if harvest else Vector2.INF
	approach_age=0.
	arrive_age=0.
	lens_settled=false
	work_zoom=clampf(saved_zoom*1.60,1.38,DemoPlayer.MAX_ZOOM)
	var focus:=at
	route_zoom=minf(work_zoom,maxf(saved_zoom,1.38))
	if harvest and not app.reduced_ui_motion():
		var actor:=hero.global_position-Vector2(0,53)
		var d:=actor-at
		var fit:=hero.camera.zoom.x/hero.zoom_factor
		var lim:=minf(app.w*.53/maxf(absf(d.x),1.),app.h*.48/maxf(absf(d.y),1.))
		route_zoom=clampf(lim/fit,DemoPlayer.MIN_ZOOM,route_zoom)
		focus+=d*.38
	move_view(focus,route_zoom,clampf(.78+hero.camera.get_screen_center_position().distance_to(focus)*.00035,.8,1.18))

func move_view(point:Vector2,level:float,seconds:float)->void:
	var hero:DemoPlayer=app.world.player
	if lens:lens.kill()
	if app.reduced_ui_motion():
		hero.hold_tutorial_camera(point,false)
		return
	var start:=hero.camera.get_screen_center_position()
	hero.hold_tutorial_camera(start,false)
	# Allow more travel time on long pans and avoid a second zoom on tiny reframes.
	var travel:=start.distance_to(point)*hero.camera.zoom.x
	if travel<9. and absf(hero.zoom_factor-level)<.025:return
	lens=create_tween()
	var duration:=maxf(seconds,minf(1.48,.58+travel*.0012))
	lens.tween_method(blend_view.bind(start,point,hero.zoom_factor,level),0.,1.,duration)

func blend_view(k:float,a:Vector2,b:Vector2,z:float,dest:float)->void:
	if app.screen!="play" or not is_instance_valid(app.world) or not app.world.player.manual_camera:
		if lens:lens.kill()
		return
	var u:=k*k*k*(10.+k*(6.*k-15.))
	set_view(a.lerp(b,u),lerpf(z,dest,u))

func set_view(at:Vector2,z:float)->void:
	var hero:DemoPlayer=app.world.player
	hero.camera_center=at
	if absf(hero.zoom_factor-z)>.00008:
		hero.zoom_factor=z
		hero.fit_camera()
	else:hero.fit_camera_limits()
	hero.set_camera_focus(hero.camera_center)

func follow_trip(dt:float)->void:
	if not follow_point.is_finite() or not active() or app.modal or reduced or not app.application_active:return
	if lens and lens.is_running():return
	var hero:DemoPlayer=app.world.player
	if not hero.manual_camera or lens_settled:return
	if app.task=="gather":
		if arrive_age==0.:
			arrival_center=hero.camera_center
			arrival_zoom=hero.zoom_factor
		arrive_age+=dt
		var aim:=follow_point.lerp(hero.global_position-Vector2(0,55),.42)
		blend_view(minf(1.,arrive_age/1.14),arrival_center,aim,arrival_zoom,work_zoom)
		if arrive_age>=1.14:lens_settled=true
	elif not app.navigation.action.is_empty():
		approach_age+=dt
		var d:=hero.global_position-Vector2(0,53)-follow_point
		var approach:=1.-smoothstep(82.,405.,d.length())
		var desired:=follow_point+d*.40
		var weight:=(1.-exp(-6.7*dt))*smoothstep(0.,.27,approach_age)
		set_view(hero.camera_center.lerp(desired,weight),lerpf(hero.zoom_factor,lerpf(route_zoom,work_zoom,.54*approach),weight))

func next_hint(index:int)->Dictionary:
	if index<2:
		var target:Node2D=app.world.art_nodes.get(target_id)
		if not is_instance_valid(target):return {}
		var sprite:Sprite2D=target.get_child(0)
		var box:Rect2=sprite.get_global_transform_with_canvas()*BuildingVisuals.visible_rect(sprite)
		return {"key":target_id,"p":box.get_center(),"foot":target.get_global_transform_with_canvas().origin,"radius":maxf(29.,box.size.x*.56)}
	if not app.choosing_plot:
		if not build_only:return {}
		return {"key":"build","p":app.build_button.get_global_rect().get_center(),"radius":43.}
	if app.build_preview.active():
		if not app.build_preview.cost_display.visible:return {}
		return {"key":"confirm","p":app.build_preview.cost_display.confirm_button.get_global_rect().get_center(),"radius":34.}
	if plot.is_finite():
		var pos:Vector2=app.world.get_global_transform_with_canvas()*plot
		return {"key":"plot","p":pos,"foot":pos,"radius":66.}
	return {}

func work_center(step:int)->Vector2:
	var xf:Transform2D=app.world.get_global_transform_with_canvas()
	if step==2:
		if app.model.chief_level()>0:return xf*app.model.building_position("chief")
		for job in app.model.construction_jobs():
			if job.kind=="chief":return xf*DemoConfig.point(job.position)
	elif not app.task_target.is_empty():
		var target:Node2D=app.world.art_nodes.get(app.task_target)
		if is_instance_valid(target):return target.get_global_transform_with_canvas().origin
	return last_work

# The real task and job clocks own progress. Wait only for the completion accent.
func show_result(step:int)->bool:
	if not focused or not active() or app.reduced_ui_motion():return false
	if resolved!=step:
		resolved=step
		closure=0.
		if step==2:
			last_work=work_center(step)
			move_view(app.model.building_position("chief")-Vector2(0,59),work_zoom,.83)
	return closure < (1.28 if step==2 else .78) and last_work.is_finite()

func press_mark(at:Vector2)->void:
	last_press=at
	since_press=0.

func track_fx(dt:float)->void:
	shade.hide()
	if not app.application_active:return
	since_press+=dt
	if resolved>=0:
		closure+=dt
		if resolved==2 and active():last_work=work_center(2)
	if not active() or app.modal:
		focus_key=""
		focus_time=0.
		return
	reduced=app.reduced_ui_motion()
	var step:=FirstQuests.current(app.model.state)
	if FirstQuests.intro_reward_ready(app.model.state,step):return
	var busy:bool=not app.task.is_empty() or not app.navigation.action.is_empty() or app.model.pending_construction_count("chief")>0
	if busy:
		focus_key=""
		focus_time=0.
		if app.task=="gather" or step==2:
			last_work=work_center(step)
			job_time+=dt
			if step<2:
				last_progress=clampf(1.-app.task_remaining/maxf(.01,app.task_total),0.,1.)
				var label:ResourceIndicator=app.world.resource_labels.get(app.task_target)
				if is_instance_valid(label):label.hide_action()
			else:
				for job in app.model.construction_jobs():
					if job.kind=="chief":last_progress=BuildingRules.progress(job)
		return
	job_time=0.
	last_work=Vector2.INF
	if not app.chrome.story_receipts.is_empty() and app.chrome.story_receipts.back().time<.74:return
	var hint:=next_hint(step)
	if hint.is_empty():return
	if hint.key!=focus_key:
		focus_key=hint.key
		focus_time=0.
	if not reduced and (step<2 or focus_key=="plot") and lens and lens.is_running():
		focus_time=0.
		return
	focus_time+=dt
	last_focus=hint.p
	var delay:=.36 if focus_key=="plot" else .04
	var power:=1. if reduced else smoothstep(delay,delay+.35,focus_time)
	var radius:float=hint.radius
	var size_xy:=Vector2(radius*1.45,radius*1.35)
	if step==0:size_xy.y*=1.3
	if focus_key=="confirm":size_xy*=1.42
	shade.size=get_viewport_rect().size
	shade.material.set_shader_parameter("dimensions",shade.size)
	shade.material.set_shader_parameter("focus",last_focus)
	shade.material.set_shader_parameter("spread",size_xy)
	shade.material.set_shader_parameter("clock",0. if reduced else age)
	shade.material.set_shader_parameter("intensity",power)
	shade.visible=power>.001

func glint(p:Vector2,r:float,a:float)->void:
	if a<=.005 or r<.85:return
	draw_circle(p,r*1.6,Color(1.,.65,.08,.14*a),true,-1,true)
	var shape:=PackedVector2Array()
	for j in 8:
		shape.append(p+Vector2.from_angle(j*TAU/8.)*Vector2(.81,1.15)*r*(1. if j%2==0 else .28))
	draw_colored_polygon(shape,Color(1.,.94,.65,a))

func ripple(p:Vector2,r:float,alpha:float,oval:float)->void:
	if alpha<=.005:return
	draw_set_transform(p,0.,Vector2(1.,oval))
	for j in 3:
		draw_arc(Vector2.ZERO,r,0,TAU,80,Color(1.,.68,.1,alpha*(.06+j*.05)),14.-4.*j,true)
	draw_arc(Vector2.ZERO,r,0,TAU,80,Color(1.,.95,.61,.95*alpha),1.8,true)
	draw_set_transform(Vector2.ZERO)

func finish_fx(p:Vector2,k:float,r:float)->void:
	var out:=1.-pow(1.-k,3.)
	ripple(p,r*(.35+.83*out),1.-smoothstep(.16,.88,k),.42)
	for i in 18:
		var t:=clampf((k-.04*(i%5))/.8,0.,1.)
		var angle:=i*2.4
		var q:=p+Vector2(cos(angle)*r*(.52+.54*t),sin(angle)*r*.36-(38.+float(i%4)*24.)*t)
		glint(q,2.+float(i%4)*1.35,sin(t*PI))

func guiding()->bool:
	return active() and not app.modal and app.application_active and app.task!="gather" and app.navigation.action.is_empty() and shade.visible and not FirstQuests.intro_reward_ready(app.model.state,FirstQuests.current(app.model.state)) and app.model.pending_construction_count("chief")==0

func sync_hint_depth():
	guide_hand.visible=(focus_key=="confirm" and guiding()) or not hut_target().is_empty()
	if guide_hand.visible:guide_hand.queue_redraw()
	if focus_key=="" and not is_instance_valid(ground_hint):return
	var target=app.world.art_nodes.get(target_id) if guiding() and focus_key==target_id and not target_id.is_empty() else null
	if is_instance_valid(ground_hint) and (not is_instance_valid(target) or ground_hint.get_parent()!=target.get_child(0)):
		ground_hint.hide()
		ground_hint.queue_free()
		ground_hint=null
	if not is_instance_valid(target):return
	if not is_instance_valid(ground_hint):
		ground_hint=Node2D.new()
		ground_hint.name="GatherGroundRing"
		ground_hint.show_behind_parent=true
		target.get_child(0).add_child(ground_hint)
		ground_hint.draw.connect(draw_ground_hint)
	ground_hint.queue_redraw()

func draw_ground_hint():
	if not guiding() or not is_instance_valid(ground_hint):return
	var info=next_hint(FirstQuests.current(app.model.state))
	if not info.has("foot") or info.key!=target_id:return
	var t=maxf(0.,focus_time-.04)
	var a=1. if reduced else smoothstep(0.,.27,t)
	var u=fposmod(t,1.64)/1.64
	var xf=Transform2D(0.,Vector2(1.,.43),0.,info.foot)
	ground_hint.draw_set_transform_matrix(ground_hint.get_global_transform_with_canvas().affine_inverse()*xf)
	for i in (1 if reduced else 2):
		var r=info.radius*(1.+i*.46*smoothstep(.2,.94,u))
		var k=a*(.94 if i==0 else .66*sin(PI*u))
		for width in [13.,7.,3.]:
			ground_hint.draw_arc(Vector2.ZERO,r,0,TAU,80,Color(1.,.69,.11,.17*k),width,true)
		ground_hint.draw_arc(Vector2.ZERO,r,0,TAU,80,Color(1.,.94,.59,k),2.,true)

func draw_front_hand():
	var tip_info:=hut_target()
	if not tip_info.is_empty():
		var area:Rect2=tip_info.box
		var quiet:bool=app.reduced_ui_motion()
		var side_h:=1. if area.end.x<app.w-78 else -1.
		var bob:=0. if quiet else 3.*sin(4.*age)
		var p:=area.get_center()+Vector2(side_h*(area.size.x*.35+bob),-area.size.y*.31-bob)
		var width:=minf(66.,p.y-6.)
		if width>24.:
			guide_hand.draw_set_transform(p,0.,Vector2(side_h,1.))
			guide_hand.draw_texture_rect(HAND,Rect2(-HAND_TIP*width,Vector2.ONE*width),false)
		return
	if focus_key!="confirm" or not guiding():return
	var info=next_hint(FirstQuests.current(app.model.state))
	if info.get("key","")!="confirm":return
	var b=app.build_preview.cost_display.confirm_button
	var rect=b.get_global_rect()
	var side=1. if rect.end.x<app.w-76 else -1.
	var k=0. if reduced else 3.*(1.+sin(focus_time*3.6))
	var tip=rect.get_center()+Vector2(side,-1.)*(rect.size.x*.28+k)
	var length=minf(85.,tip.y-3.)
	guide_hand.draw_set_transform(tip,0.,Vector2(side,1.))
	guide_hand.draw_texture_rect(HAND,Rect2(-HAND_TIP*length,Vector2.ONE*length),false,Color(1,1,1,1. if reduced else smoothstep(.04,.27,focus_time)))

func draw_prompt(step:int)->void:
	var hint:=next_hint(step)
	if hint.is_empty() or hint.key!=focus_key:return
	var p:Vector2=hint.p
	if not get_viewport_rect().has_point(p):return
	var r:float=hint.radius
	var ground:=hint.has("foot")
	var base:Vector2=hint.get("foot",p)
	var t:=maxf(0.,focus_time-(.36 if focus_key=="plot" else .04))
	var show:=1. if reduced else smoothstep(0.,.27,t)
	if show<=.001:return
	var wave:=.45 if reduced else fposmod(t,1.64)/1.64
	var repeat:=0. if reduced else smoothstep(3.,3.5,t)
	var cue:=maxf(reminder/.7,repeat)
	var drop:=1.-smoothstep(.12,.32,wave)+smoothstep(.38,.73,wave)
	if reduced:drop=.25
	var pulse:=smoothstep(.22,.33,wave)*(1.-smoothstep(.33,.96,wave))
	var oval:=.43 if ground else 1.
	var behind=step<2 and ground
	if not behind:ripple(base,r,show*(.72+.22*pulse),oval)
	if not reduced:
		if not behind:ripple(base,r*(1.+.52*smoothstep(.25,.93,wave)),show*pulse*(.72+.28*cue),oval)
		for j in 7:
			var f:=fposmod(t*.64+j*.37,1.)
			var rot:=j*2.4+.26*t
			glint(base+Vector2(cos(rot)*r,sin(rot)*r*oval-32.*f),2.5+2.*float(j%2),show*sin(PI*f))
		if cue>0 and not behind:ripple(base,r*(1.05+.42*wave),show*cue*(1.-wave),oval)
	if focus_key=="confirm":return
	var side:=1. if p.x<app.w-100. else -1.
	var tip:=p+Vector2(side*(4.+drop*9.),-3.-(13.+cue*6.)*drop)
	if not reduced:tip+=Vector2(side*27.,-26.)*pow(1.-show,2.)
	var extent:=minf(88.,(tip.y-4.)/HAND_TIP.y)*(1.-.08*pulse)
	if extent<10.:return
	var hand_rect:=Rect2(-HAND_TIP*extent,Vector2.ONE*extent)
	draw_set_transform(tip,0. if reduced else side*(drop-.5)*.077,Vector2(side,1.))
	draw_texture_rect(HAND,Rect2(hand_rect.position+Vector2(1,4),hand_rect.size),false,Color(.09,.045,.02,.30*show))
	draw_texture_rect(HAND,hand_rect,false,Color(1,1,1,show))
	draw_set_transform(Vector2.ZERO)

func draw_meter(step:int,done:bool)->void:
	if not last_work.is_finite():return
	draw_progress(step,done,last_work,1. if done else last_progress,closure,job_time,reduced)

func draw_progress(step:int,done:bool,site:Vector2,progress:float,age_done:float,work_age:float,quiet:bool)->void:
	var p:=site+Vector2(0,52 if step>=2 else 44)
	p.x=clampf(p.x,107,app.w-121.)
	if p.y>app.h-36.:p.y=site.y-140.
	var k:=clampf(age_done/(1.28 if step>=2 else .78),0.,1.) if done else 0.
	if not quiet and done:
		if step>=2:home_light(site,k)
		else:finish_fx(site,k,59.)
	var alpha:=1. if quiet else smoothstep(0.,.19,work_age)*(1.-smoothstep(.76,1.,k))
	if alpha<.01:return
	var w:=188. if step>=2 and not done else 158.
	if step==2:
		var hero:Vector2=app.world.get_global_transform_with_canvas()*app.world.player.position
		if absf(hero.x-p.x)<w*.5+24. and hero.y>p.y-26. and hero.y<p.y+116.:
			p.y=maxf(app.safe.y+44.,site.y-142.)
	var loc:=p-Vector2(w*.5,21)
	draw_set_transform(loc,0.,Vector2.ONE)
	jewel.bg_color=Color(.036,.14,.16,.96*alpha)
	jewel.border_color=Color(1.,.8,.35,.93*alpha)
	jewel.shadow_color=Color(.02,.04,.06,.56*alpha)
	draw_style_box(jewel,Rect2(0,0,w,42))
	var font:=VillageHudArt.font()
	var icon:Texture2D=DemoArt.icon("wood" if step==0 else "stone") if step<2 else ConstructionHudArt.texture(ConstructionHudArt.FINAL+"progress-hammer.png")
	draw_texture_rect(icon,Rect2(10,8,25,25),false,Color(1,1,1,alpha))
	var label:String=["목재 채집","석재 채집","촌장집 건설","움집 건설"][step]
	if step==3 and not done:label="터 다지기" if progress<.21 else ("기둥 세우기" if progress<.52 else "지붕 얹기")
	draw_string(font,Vector2(41,20),label,HORIZONTAL_ALIGNMENT_LEFT,84,13,Color(1,.96,.84,alpha))
	var digits:="완료" if done else ("준비" if step<2 and app.world.player.activity=="gather_prepare" else "%d%%"%mini(99,floori(100.*progress)))
	draw_string(font,Vector2(101,20),digits,HORIZONTAL_ALIGNMENT_RIGHT,45,13,Color(1,.83,.4,alpha))
	under.bg_color=Color(.01,.04,.05,.95*alpha)
	gild.bg_color=Color(1.,.72,.18,alpha)
	draw_style_box(under,Rect2(40,26,107,7))
	if progress>.01:
		draw_style_box(gild,Rect2(41,27,105*progress,5))
		draw_line(Vector2(42,28),Vector2(41+105*progress,28),Color(1,.91,.58,.78*alpha),1.)
		glint(Vector2(41+105*progress,29.5),4.,alpha)
	draw_set_transform(Vector2.ZERO)

var tracked_point:=Vector2.INF
var tracked_control:Control
var track_left:=0.
var tracked_site:=""

func track_control(button:Control)->void:
	tracked_point=Vector2.INF
	tracked_control=button
	tracked_site=""
	track_left=5.

func track_point(point:Vector2)->void:
	track_control(null)
	if lens:lens.kill()
	tracked_point=point
	app.world.player.hold_tutorial_camera(point,not app.reduced_ui_motion())

func track_site(key:String)->void:
	if app.model.lookup_building(key).is_empty():return
	track_point(app.model.building_position(key)-Vector2(0,42))
	tracked_site=key

func tick_tracking(delta:float)->void:
	if track_left<=0.:return
	if app.screen!="play" or app.modal or app.world_map_open or app.choosing_plot or app.first_book.visible or not app.task.is_empty():
		track_left=0.
		return
	if not tracked_site.is_empty() and (app.gestures.pinching or app.gestures.mouse_dragging or not app.gestures.touches.is_empty()):
		track_left=0.
		return
	track_left-=delta
	if tracked_site=="" or track_left>4.42:return
	var key:=tracked_site
	tracked_site=""
	if not app.world.player.manual_camera or app.building_menu.visible or app.model.lookup_building(key).is_empty():
		track_left=0.
		return
	if app.building_menu.show_key(key):
		track_control(app.building_menu.upgrade_button)

func draw_tracking()->void:
	if track_left<=0. or app.screen!="play" or app.modal or not app.application_active:return
	var a:=minf(1.,track_left*3.)*(.85 if app.reduced_ui_motion() else .73+.25*sin(track_left*5.))
	if is_instance_valid(tracked_control) and tracked_control.is_visible_in_tree():
		mark_target(tracked_control.get_global_rect().grow(-3),a)
	elif tracked_point.is_finite():
		var at:Vector2=app.world.get_global_transform_with_canvas()*tracked_point
		ripple(at,38.,a,1.)

func _draw()->void:
	draw_tracking()
	draw_menu_reveal()
	draw_chief_step()
	draw_farm_step()
	if exit_clock>=0.:draw_village()
	draw_arrival()
	if not active() or app.modal or not app.application_active:return
	var step:=FirstQuests.current(app.model.state)
	var ready:=FirstQuests.intro_reward_ready(app.model.state,step)
	if ready or app.task=="gather" or app.model.pending_construction_count("chief")>0:
		draw_meter(step,ready)
	elif app.navigation.action.is_empty() and shade.visible:
		draw_prompt(step)
	if since_press<.48 and not reduced and last_press.is_finite():
		var f:=since_press/.48
		ripple(last_press,8.+37.*(1.-pow(1.-f,3.)),1.-f,1.)
		for j in 10:
			glint(last_press+Vector2.from_angle(j*2.4)*(14.+(26.+j*2.)*(1.-pow(1.-f,2.))),3.+j%3,sin(PI*f))

# Handover remains optional. It never owns input, quest state or rewards.
var exit_clock:=-1.
var exit_badge:=StyleBoxFlat.new()
var prompt_box:=StyleBoxFlat.new()
var next_ready:=false
var ribbon:GradientTexture2D

# Keep the first building and free plots in view; the usual player controls take over on movement.
func frame_settlement()->void:
	var hero:DemoPlayer=app.world.player
	var site:Vector2=app.model.building_position("chief")
	var delta_site:=hero.global_position-site
	var fit:float=hero.camera.zoom.x/hero.zoom_factor
	var safe_zoom:=minf((app.w*.50)/maxf(1.,absf(delta_site.x)),(app.h*.39)/maxf(1.,absf(delta_site.y)))
	var natural:float=saved_zoom if saved_zoom>0 else hero.zoom_factor
	var z:=clampf(safe_zoom/fit,hero.MIN_ZOOM,natural)
	var offset:=delta_site*.5
	offset.y-=16./(fit*z)
	move_view(site+offset,z,1.18)
	saved_zoom=-1.

func begin_village()->void:
	if not guiding_hut():return
	exit_clock=0.
	var chief:Vector2=app.world.get_global_transform_with_canvas()*app.model.building_position("chief")
	if app.reduced_ui_motion():
		chief=Vector2(app.w,app.h)*.5+(app.model.building_position("chief")-app.world.player.camera_center)*app.world.player.camera.zoom
	var actor:Vector2=app.world.get_global_transform_with_canvas()*app.world.player.position
	place_crest(chief,actor)
	app.audio.story_cue("settled")
	if not app.reduced_ui_motion():village_dawn()
	next_ready=app.building_workflow.build_block_reason("hut").is_empty()
	prompt_box.set_corner_radius_all(13)
	prompt_box.set_border_width_all(1)
	prompt_box.shadow_size=5
	prompt_box.shadow_offset=Vector2(0,2)
	exit_badge.set_border_width_all(2)
	exit_badge.set_corner_radius_all(12)
	var grad:=Gradient.new()
	grad.offsets=PackedFloat32Array([0.,.12,.32,.5,.68,.88,1.])
	grad.colors=PackedColorArray([Color("06242800"),Color("05232ce0"),Color("083337fc"),Color("103e3aff"),Color("083337fc"),Color("05232ce0"),Color("06242800")])
	ribbon=GradientTexture2D.new()
	ribbon.gradient=grad
	ribbon.width=384
	ribbon.height=2
	if app.reduced_ui_motion():return
	# Only slide the artwork, leaving button layout and the player's saved fold state alone.
	for i in app.VILLAGE_ACTIONS.size():
		var control:Control=app.action_row.get_child(i)
		var art:Control=control.get_node("ActionVisual")
		if not control.visible:continue
		var y:=art.position.y
		art.position.y+=15.
		art.modulate.a=.16
		var tween:=art.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		var delay:float=.08+i*.034
		tween.tween_property(art,"position:y",y,.44).set_trans(Tween.TRANS_BACK).set_delay(delay)
		tween.tween_property(art,"modulate:a",1.,.25).set_delay(delay)

# A hint only. The menu, free placement, construction and reward handlers keep input.
func guiding_hut()->bool:
	return app.screen=="play" and not app.review_all_menus and FirstQuests.on_path(app.model.state) and FirstQuests.current(app.model.state)==3 and not focused and app.model.chief_level()>0 and app.model.pending_construction_count("hut")==0

func hut_target()->Dictionary:
	if exit_clock<2.36 or not next_ready or not guiding_hut() or app.modal or app.world_map_open or not app.application_active or app.village_entry_active() or app.menu_animating or not app.task.is_empty() or not app.navigation.action.is_empty():return {}
	var button:Control
	var step:String
	if app.first_book.visible:
		var book=app.first_book
		if not book.entries.hut.visible:
			button=book.filters[""]
			step="all"
		elif book.selected!="hut":
			button=book.entries.hut
			step="hut"
		else:
			button=book.action
			step="site"
	elif app.choosing_plot:
		if app.build_kind!="hut" or not app.build_preview.active() or not app.build_preview.cost_display.visible:return {}
		button=app.build_preview.cost_display.confirm_button
		step="confirm"
	elif app.build_side.visible:return {}
	else:
		button=app.build_button if app.menu_expanded else app.menu_toggle
		step="build" if app.menu_expanded else "expand"
	if not is_instance_valid(button) or not button.is_visible_in_tree() or (button is BaseButton and button.disabled):return {}
	return {"step":step,"box":button.get_global_rect()}

func tick_village(dt:float)->void:
	if not guiding_hut():
		exit_clock=-1.
		next_ready=false
		return
	if not app.application_active or app.modal or app.world_map_open or app.village_entry_active():return
	# Restore the next action after re-entry without replaying the settlement reward.
	if exit_clock<0.:exit_clock=3.
	exit_clock+=dt
	var cost:Dictionary=app.model.building_cost("hut",1)
	next_ready=app.model.builder_available() and app.model.state.wood>=cost.wood and app.model.state.stone>=cost.stone
	if app.choosing_plot or app.build_side.visible or app.first_book.visible:exit_clock=maxf(exit_clock,3.)

func draw_village()->void:
	if exit_clock<0. or not app.application_active or app.modal or app.screen!="play" or app.world_map_open:return
	var quiet:bool=app.reduced_ui_motion()
	var t:=exit_clock
	if (app.build_side.visible or app.first_book.visible):return
	if t<2.75:crest(t,quiet)
	var step:String=hut_target().get("step","")
	if step in ["build","expand"]:
		var box:Rect2=app.build_button.get_global_rect() if step=="build" else app.menu_toggle.get_global_rect()
		var a:=smoothstep(2.36,2.70,t)
		var pos:=box.get_center()-Vector2(4.,0.)
		if not quiet:ripple(pos+Vector2(0,-3),box.size.x*.54,a*(.67+.24*sin(4.*t)),1.)
		whisper(Vector2(pos.x,box.position.y-23.),"움집 짓기" if step=="build" else "메뉴 펼치기",a,quiet)

func whisper(at:Vector2,message:String,a:float,quiet:bool)->void:
	if a<=.005:return
	var w:=FigmaArt.BODY.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+34.
	var x:=clampf(at.x,app.safe.x+12.+w*.5,app.w-app.safe.x-12.-w*.5)
	var y:=at.y if quiet else at.y+2.*sin(4.5*exit_clock)
	prompt_box.bg_color=Color(.028,.14,.15,.97*a)
	prompt_box.border_color=Color(1.,.8,.31,a)
	prompt_box.shadow_color=Color(0,.03,.04,.56*a)
	draw_style_box(prompt_box,Rect2(x-w*.5,y-17,w,34))
	draw_colored_polygon(PackedVector2Array([Vector2(at.x-7,y+16),Vector2(at.x+7,y+16),Vector2(at.x,y+24)]),Color(1.,.8,.31,a))
	draw_string(FigmaArt.BODY,Vector2(x-w*.5,y+6),message,HORIZONTAL_ALIGNMENT_CENTER,w,17,Color(1.,.92,.66,a))

var sunrise:ColorRect
var banner_anchor:=Vector2.ZERO
var banner_scale:=1.
func village_dawn()->void:
	if is_instance_valid(sunrise):sunrise.queue_free()
	sunrise=ColorRect.new()
	sunrise.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sunrise.z_index=100
	sunrise.material=ShaderMaterial.new()
	sunrise.material.shader=preload("res://scripts/settled_glow.gdshader")
	sunrise.hide()
	app.world.add_child(sunrise)
	tree_exiting.connect(sunrise.queue_free,CONNECT_ONE_SHOT)

func update_dawn()->void:
	if not is_instance_valid(sunrise):return
	if exit_clock<0. or exit_clock>2.94 or app.screen!="play" or app.world_map_open or app.modal or (app.build_side.visible or app.first_book.visible) or app.choosing_plot or app.reduced_ui_motion():
		sunrise.queue_free()
		sunrise=null
		return
	var xf:Transform2D=app.world.get_global_transform_with_canvas()
	var inv:=xf.affine_inverse()
	var bounds:=get_viewport_rect().size
	sunrise.position=inv*Vector2.ZERO
	sunrise.size=inv.basis_xform(bounds)
	var roof:Vector2=xf*(app.model.building_position("chief")-Vector2(0,82))
	sunrise.material.set_shader_parameter("origin",roof/bounds)
	sunrise.material.set_shader_parameter("aspect",Vector2(bounds.x/bounds.y,1.))
	sunrise.material.set_shader_parameter("energy",smoothstep(0.,.46,exit_clock)*(1.-smoothstep(.95,2.9,exit_clock)))
	sunrise.show()

func place_crest(chief:Vector2,actor:Vector2)->void:
	var inset:=Vector2(app.safe)
	banner_scale=clampf((app.w-2.*inset.x-535.)/415.,.77,1.)
	var top:=Vector2(app.w*.5,125.+inset.y)
	var low:=Vector2(app.w*.5,app.h-161.-inset.y)
	var spare:=Vector2(inset.x+177.,app.h*.54)
	var best:=INF
	for p:Vector2 in [top,low,spare]:
		var span:=.79 if p==spare else banner_scale
		var rect:=Rect2(p-Vector2(198,50)*span,Vector2(396,100)*span)
		var cost:=0. if p==top else (55. if p==low else 175.)
		for area:Rect2 in [Rect2(chief-Vector2(61,105),Vector2(122,150)),Rect2(actor-Vector2(35,90),Vector2(70,114)),Rect2(inset,Vector2(253,173)),Rect2(Vector2(app.w-inset.x-142,58),Vector2(142,130))]:
			cost+=area.intersection(rect).get_area()
		if cost<best:
			best=cost
			banner_anchor=p
	if banner_anchor==spare:banner_scale=.79

func leaf(p:Vector2,q:Vector2,r:float,tint:Color)->void:
	var v:=(p-q).orthogonal().normalized()*r
	var mid:=p.lerp(q,.43)
	draw_colored_polygon(PackedVector2Array([p,mid+v,q,mid-v]),tint)
	draw_line(p,q,Color(1.,.97,.72,.42*tint.a),.72,true)

func crest(t:float,quiet:bool)->void:
	var a:=smoothstep(.02,.34,t)*(1.-smoothstep(2.13,2.75,t))
	if a<.01:return
	var k:=1. if quiet else smoothstep(0.,.53,t)
	var pos:=banner_anchor+Vector2(0,7.*(1.-k))
	var span:=banner_scale*(.962+.038*k)
	draw_set_transform(pos,0,Vector2.ONE*span)
	var bg:=Color(.019,.093,.112,.95*a)
	var gold:=Color(1.,.78,.32,a)
	var rim:=Color(1.,.92,.61,.94*a)
	var amber:=Color(.74,.39,.12,.95*a)
	var length:=153.+k*11.
	# Pair of folded, tapering silk ends with a warm lit hem.
	for d:float in [-1.,1.]:
		var end:=length+29.
		var tail:=PackedVector2Array([Vector2(d*134,-23),Vector2(d*end,-33),Vector2(d*(end-12),-2),Vector2(d*(end+4),28),Vector2(d*132,25)])
		draw_colored_polygon(tail,Color(.036,.205,.23,a))
		draw_polyline(tail,amber,1.8,true)
		draw_colored_polygon(PackedVector2Array([Vector2(d*133,26),Vector2(d*153,36),Vector2(d*164,13)]),bg)
		draw_line(Vector2(d*(end-4),-29),Vector2(d*(end-15),-2),gold,1.,true)
		draw_line(Vector2(d*(end-15),-2),Vector2(d*(end-1),25),gold,1.,true)
	var body:=PackedVector2Array([Vector2(-length,-24),Vector2(-length+11,-38),Vector2(-37,-38),Vector2(0,-44),Vector2(37,-38),Vector2(length-11,-38),Vector2(length,-24),Vector2(length,22),Vector2(length-11,37),Vector2(37,37),Vector2(0,42),Vector2(-37,37),Vector2(-length+11,37),Vector2(-length,22),Vector2(-length,-24)])
	var fill:=body.slice(0,body.size()-1)
	draw_colored_polygon(Transform2D(0.,Vector2(0,4))*fill,Color(.12,.075,.017,.36*a))
	draw_colored_polygon(fill,bg)
	draw_texture_rect(ribbon,Rect2(-length,-36,length*2.,72.),false,Color(1,1,1,a*.84))
	draw_polyline(body,amber,3.,true)
	draw_polyline(body,rim,1.25,true)
	draw_polyline(Transform2D(0.,Vector2(.976,.895),0.,Vector2.ZERO)*body,Color(.86,.65,.29,.74*a),1.,true)
	for d:float in [-1.,1.]:
		var stem:=PackedVector2Array()
		for j in 8:
			var b:=.185*j
			var root:=Vector2(d*(96.+40.*sin(b)),23.-43.*(1.-cos(b)))
			stem.append(root)
			var f:=a*(1. if quiet else smoothstep(.02+.04*j,.30+.04*j,t))
			leaf(root,root+Vector2(d*3.,-11.).rotated(-d*b*.83),2.8,Color(1.,.73+j*.024,.34,f))
			leaf(root,root+Vector2(d*12.,2.).rotated(-d*b*.8),2.25,Color(.98,.59+j*.037,.18,f))
		draw_polyline(stem,gold,1.15,true)
		glint(Vector2(d*150,0),4.,a)
		draw_line(Vector2(d*53,-16),Vector2(d*88,-16),Color(.99,.79,.49,.63*a),1.,true)
		glint(Vector2(d*51,-16),3.,a)
		if not quiet:
			var x:=clampf((t-.28)/.68,0.,1.)
			glint(Vector2(d*(32.+117.*x),-37.),7.,a*sin(PI*x))
	draw_string(FigmaArt.BODY,Vector2(-88,-11),"마을 길잡이",HORIZONTAL_ALIGNMENT_CENTER,176,15,Color(1.,.83,.50,a))
	draw_string(FigmaArt.TITLE,Vector2(-105,23),"첫 정착 완료",HORIZONTAL_ALIGNMENT_CENTER,210,32,Color(.01,.055,.06,a))
	draw_string(FigmaArt.TITLE,Vector2(-105,21),"첫 정착 완료",HORIZONTAL_ALIGNMENT_CENTER,210,32,Color(1.,.95,.77,a))
	for y:float in [-41.,40.]:
		leaf(Vector2(-9,y),Vector2(9,y),6.7,amber)
		leaf(Vector2(-6,y),Vector2(6,y),4.7,rim)
	if not quiet:
		for j in 21:
			var f:=clampf((t-.031*j)/1.54,0.,1.)
			var p:=Vector2((1. if j%2==0 else -1.)*(118.+j%5*13.+32.*f),36.-f*(65.+j%4*15.))
			haze(p,9.,Color(1.,.72,.12,a*.42*sin(PI*f)))
			glint(p,2.3+j%3,a*sin(PI*f))
	draw_set_transform(Vector2.ZERO)

func home_light(p:Vector2,k:float)->void:
	var fade:=1.-smoothstep(.50,1.,k)
	var site_scale:=clampf(app.world.player.camera.zoom.x/.68,.66,1.34)

	var base:=p+Vector2(0,3)

	for j in 22:
		var a:=j*2.40
		var f:=smoothstep(.012*(j%6),.84,k)
		var q:=base+Vector2(cos(a)*(72.+58.*f),sin(a)*(24.+19.*f)-13.*f)*site_scale
		var tint:=Color(1.,.84,.55,fade*(.42+.14*sin(a))*sin(PI*pow(f,.52)))
		haze(q,(14.+28.*f)*site_scale,tint)
	var roof:=base-Vector2(0,83)*site_scale
	haze(roof,122.*site_scale,Color(1.,.80,.30,.30*fade))
	for j in 31:
		var f:=clampf((k-.011*j)/.65,0.,1.)
		var a:=j*2.4
		var pos:=base+Vector2(cos(a)*(72.+28.*f)+sin(4.*f+a)*10.,sin(a)*25.-(92.+j%4*28.)*f)*site_scale
		var alpha:=sin(PI*f)
		haze(pos,11.,Color(1.,.71,.09,alpha*.76))
		glint(pos,(2.7+j%4)*alpha,alpha)
	if k<.66:
		var spark:=sin(PI*k/.66)
		glint(roof+Vector2(-34,-9),11.*spark,spark)
var soft:GradientTexture2D
func haze(at:Vector2,radius:float,tint:Color)->void:
	if soft==null:
		soft=GradientTexture2D.new()
		soft.width=96
		soft.height=96
		soft.fill=GradientTexture2D.FILL_RADIAL
		soft.fill_from=Vector2(.5,.5)
		soft.fill_to=Vector2(1.,.5)
		soft.gradient=Gradient.new()
		soft.gradient.offsets=PackedFloat32Array([0.,.35,.68,1.])
		soft.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.71),Color(1,1,1,.21),Color(1,1,1,0)])
	draw_texture_rect(soft,Rect2(at-Vector2.ONE*radius,Vector2.ONE*radius*2.),false,tint)


# A suggestion only. All land continues to use normal cost, collision and placement rules.
var home_hint:=Vector2.INF
var home_clock:=0.
var home_focus:=Vector2.INF
var home_glow:=-1.
var home_job:={}
var last_job_age:=0.
var guest_clock:=0.
func suggest_home()->void:
	home_hint=Vector2.INF
	home_clock=0.
	var chief:Vector2=app.model.building_position("chief")
	for radius:float in [338.,395.,473.,550.,655.]:
		for j:int in [1,7,-1,9,2,6,0,8,3,5,10,14,4,12,11,13,15]:
			var q:=chief+Vector2.from_angle(TAU*j/16.)*radius
			if not app.world.placement_requirement("hut",q).is_empty():continue
			home_hint=q
			var at:=q.lerp(chief,.37)-Vector2(0,47.)
			move_view(at,1.17,.86)
			return

func home_path(dt:float)->void:
	if app.screen!="play" or not app.application_active or app.world_map_open or app.modal or not is_instance_valid(app.world) or not app.model.state.get("guided_intro",false):return
	if home_job.is_empty() and FirstQuests.current(app.model.state)==3 and app.model.pending_construction_count("hut")>0:
		for job in app.model.construction_jobs():
			if job.kind=="hut":
				home_job=job
				home_focus=DemoConfig.point(job.position)
				last_job_age=0.
				break
	if not home_job.is_empty():
		if app.model.pending_construction_count("hut")==0:home_job={}
		else:
			last_job_age+=dt
			var current_job:Dictionary=app.building_workflow.construction_job(str(home_job.uid))
			if not current_job.is_empty():home_job=current_job
	if home_hint.is_finite():
		if not app.choosing_plot or app.build_kind!="hut" or app.build_preview.active() or not guiding_hut():home_hint=Vector2.INF
		else:home_clock+=dt
	if home_glow>=0.:
		home_glow+=dt
		if home_glow>1.25:home_glow=-1.
	if FirstQuests.current(app.model.state)==4 and app.model.family_available():guest_clock+=dt
	else:guest_clock=0.

func house_started(at:Vector2)->void:
	home_focus=at
	move_view(at-Vector2(0,51.),1.37,.91)
func house_done(at:Vector2)->void:
	home_focus=at
	home_glow=0.

func draw_arrival()->void:
	if app.screen!="play" or app.modal or not app.application_active or app.world_map_open or not is_instance_valid(app.world) or not app.model.state.get("guided_intro",false) or (app.build_side.visible or app.first_book.visible):return
	var tf:Transform2D=app.world.get_global_transform_with_canvas()
	var quiet:bool=app.reduced_ui_motion()
	if home_hint.is_finite() and app.choosing_plot and not app.build_preview.active() and guiding_hut():
		var q:=tf*home_hint
		var a:=1. if quiet else smoothstep(.83,1.16,home_clock)
		if a<=.01 or q.y<124. or q.y>app.h-109. or q.x<85. or q.x>app.w-85.:return
		var phase:=.42 if quiet else fposmod(home_clock*.69,1.)
		var c:=Color(1.,.81,.22,.14*a)
		draw_set_transform(q,0.,Vector2(1.,.48))
		draw_circle(Vector2.ZERO,70.,c,true,-1,true)
		draw_set_transform(Vector2.ZERO)
		ripple(q,65.,a,.48)
		if not quiet:ripple(q,65.+29.*phase,a*(1.-phase),.48)
		var shadow_rect:Rect2=app.world.site_rect("hut")
		draw_texture_rect(app.world.site_texture("hut"),tf*Rect2(home_hint+shadow_rect.position,shadow_rect.size),false,Color(1.1,1.12,.98,.5*a))
		whisper(q-Vector2(0,110),"추천 터",a,true)
		var tip:=q+Vector2(0,-2.-6.*sin(phase*PI))
		draw_texture_rect(HAND,Rect2(tip-HAND_TIP*70.,Vector2.ONE*70.),false,Color(1,1,1,a))
	elif not home_job.is_empty() or (home_glow>=0. and home_focus.is_finite()):
		var point:Vector2=tf*home_focus
		if not get_viewport_rect().grow(6.).has_point(point):return
		var done:=home_glow>=0.
		var ratio:=1. if done else BuildingRules.progress(home_job)
		if not quiet and not done:
			for j in 16:
				var f:=fposmod(last_job_age*1.18+j*.367,1.)
				var p:=point+Vector2(cos(2.4*j)*(49.+23.*f),16*sin(2.4*j)-f*24.)
				haze(p,10.+13.*f,Color(1.,.81,.48,.32*sin(f*PI)*smoothstep(0.,.12,ratio)))
		draw_progress(3,done,point,ratio,home_glow,last_job_age,quiet)
	elif guest_clock>0. and app.family.bubble.is_visible_in_tree() and not app.world.visitors.is_empty():
		var q:Vector2=tf*app.world.visitors[0].position
		if not quiet and lens and lens.is_running():return
		var f:=.55 if quiet else fposmod(guest_clock*.58,1.)
		ripple(q,36.,.89,.44)
		if not quiet:ripple(q,36.+20.*f,.8*(1.-f),.44)
		var pt:Vector2=app.family.bubble.get_global_rect().get_center()+Vector2(76 if app.family.invitation.visible else 92,-5)
		draw_texture_rect(HAND,Rect2(pt-HAND_TIP*55.+Vector2(0,0. if quiet else -5.*sin(PI*f)),Vector2.ONE*55.),false)

# A quiet invitation after the welcome. No state change or input capture.
var chief_time:=-1.
var chief_menu_seen:=false
func invite_chief()->void:
	if FirstQuests.current(app.model.state)!=5 or app.model.chief_level()!=1 or app.model.state.has("chief_upgrade"):return
	if not app.model.state.get("guided_intro",false) or app.model.state.get("tutorial_skipped",false):return
	prompt_box.set_border_width_all(1)
	prompt_box.set_corner_radius_all(12)
	prompt_box.shadow_size=5
	prompt_box.shadow_offset=Vector2(0,2)
	chief_menu_seen=false
	chief_time=0.

func tick_chief_step(delta:float)->void:
	if chief_time<0. or not app.application_active:return
	if app.screen!="play" or not is_instance_valid(app.world) or app.modal or app.world_map_open or app.choosing_plot or app.build_side.visible or app.first_book.visible or not app.task.is_empty() or app.model.state.has("chief_upgrade") or FirstQuests.current(app.model.state)!=5:
		chief_time=-1.
		return
	if app.building_menu.visible:
		if app.building_menu.selected_key!="chief":
			chief_time=-1.
			return
		if not chief_menu_seen:
			chief_menu_seen=true
			chief_time=.34
	elif chief_menu_seen:
		chief_time=-1.
		return
	chief_time+=delta
	if chief_time>6.2:chief_time=-1.

func draw_chief_step()->void:
	if chief_time<0. or app.modal or app.screen!="play" or not app.application_active:return
	var a:=smoothstep(.66,1.03,chief_time)*(1.-smoothstep(5.72,6.15,chief_time))
	if a<=.001:return
	var quiet:bool=app.reduced_ui_motion()
	var ready:bool=app.model.can_upgrade_chief()
	if chief_menu_seen:
		var target:Control=app.building_menu.upgrade_button
		if target.is_visible_in_tree() and ready and not quiet:
			var rect:=target.get_global_rect()
			var focus:=rect.get_center()-Vector2(0,rect.size.y*.12)
			ripple(focus,rect.size.x*.42,a*(.64+.23*sin(4.*chief_time)),1.)
		return
	var xf:Transform2D=app.world.get_global_transform_with_canvas()
	var roof:Vector2=xf*(app.model.building_position("chief")-Vector2(0,82))
	var at:Vector2=roof-Vector2(0,37)
	if not Rect2(Vector2(102,app.safe.y+80),Vector2(app.w-204,app.h-191-app.safe.y)).has_point(at):return
	if app.quest_hud.get_global_rect().grow(12).intersects(Rect2(at-Vector2(94,18),Vector2(188,42))):return
	if not quiet:at.y+=1.5*sin(3.8*chief_time)
	whisper(at,"촌장집 · 2단계로" if ready else "촌장집 · 재료 확인",a,true)
	if not quiet:glint(at+Vector2(0,29),4.,a*(.7+.3*sin(chief_time*5.)))

# First farm. All guidance is painted on the passive tutorial layer.
var field_site:=Vector2.INF
var field_key:=""
var farm_mode:=""
var beat_time:=0.
var just_planted:=false
var just_assigned:=false
var first_delivery:=preload("res://scripts/first_delivery.gd").new()
var crop_note:=preload("res://scripts/first_sowing.gd").new()

var farm_step:=-1
var farm_quiet:=false
var farm_wait:=0.
func invite_farm()->void:
	phase_farm("offer")

func farm_guided()->bool:
	return app.screen=="play" and is_instance_valid(app.world) and not app.review_all_menus and app.model.state.get("guided_intro",false) and not app.model.state.get("tutorial_skipped",false)

func pick_field()->Vector2:
	var h:Vector2=app.model.building_position("chief")
	var obstructed:Array[Rect2]=[]
	for obj in app.world.art_nodes.values():
		if not is_instance_valid(obj) or not obj.is_visible_in_tree():continue
		var image:=obj.get_child(0) as Sprite2D
		if image and image.visible:
			obstructed.append(image.global_transform*image.get_rect())
	var view:Rect2=app.world.player.camera_bounds()
	var half:Vector2=get_viewport_rect().size*.5/(app.world.player.camera.zoom*1.19/app.world.player.zoom_factor)
	var best:=Vector2.INF
	var best_weight:=INF
	for rad:float in [355.,425.,505.,585.,665.]:
		for offset in range(24):
			var q:=h+Vector2.from_angle(TAU*offset/24.)*rad
			var pad:=Rect2(q-Vector2(128,98),Vector2(256,196))
			if app.model.fixed_plots():
				var lot:=VillageLayout.pad_rect(app.model,"farm",4)
				lot.position+=q
				pad=pad.merge(lot)
			var hidden:=false
			for obj in obstructed:
				if obj.intersects(pad):
					hidden=true
					break
			if hidden:continue
			var focus:=q-Vector2(0,43)
			var fit:=focus.clamp(view.position+half,view.end-half)
			var weight:=rad*.39+focus.distance_to(fit)*2.1+absf(q.y-h.y-299.)*.25+absf(q.x-h.x-80.)*.09
			if pad.grow(45.).has_point(app.world.player.position):weight+=230.
			if weight>=best_weight:continue
			if not app.world.placement_requirement("farm",q).is_empty():continue
			best=q
			best_weight=weight
	return best

func phase_farm(tag:String)->void:
	if tag==farm_mode:return
	farm_mode=tag
	beat_time=0.

func tick_field(dt:float)->void:
	if not is_instance_valid(app.world) or not app.application_active:return
	if not farm_guided():
		phase_farm("")
		return
	var task_index:=FirstQuests.current(app.model.state)
	if task_index!=farm_step:
		if task_index==7 and farm_step==6 and just_planted:
			farm_wait=1.25
		farm_step=task_index
		phase_farm("")
	if farm_step not in [6,7] and not just_assigned:
		phase_farm("")
		return
	if app.modal or app.first_book.visible or app.world_map_open or app.village_entry_active() or not app.task.is_empty():
		phase_farm("")
		return
	beat_time+=dt
	farm_quiet=app.reduced_ui_motion()
	if just_assigned:
		if app.building_menu.visible or app.choosing_plot or app.build_side.visible or beat_time>3.4:
			just_assigned=false
			phase_farm("")
		else:phase_farm("done")
		return
	if farm_step==6:
		field_key=""
		if app.model.pending_construction_count("farm")>0:
			just_planted=true
			field_site=Vector2.INF
			phase_farm("work")
		elif app.build_side.visible:
			field_site=Vector2.INF
			phase_farm("menu")
		elif app.choosing_plot and app.build_kind=="farm":
			if farm_mode!="site" and farm_mode!="check":
				field_site=pick_field()
				if field_site.is_finite():
					if is_instance_valid(app.toast_label) and app.toast_label.text=="농장을 지을 위치를 눌러 주세요":app.toast_time=0.
					move_view(field_site-Vector2(0,45),1.19,.79)
			phase_farm("check" if app.build_preview.active() else "site")
		elif app.choosing_plot or app.building_menu.visible:phase_farm("")
		else:
			just_planted=false
			field_site=Vector2.INF
			phase_farm("offer")
		return
	if app.choosing_plot or app.build_side.visible:
		phase_farm("")
		return
	if field_key.is_empty() or app.model.lookup_building(field_key).is_empty():
		field_key=""
		for farm in app.model.facilities():
			if farm.kind=="farm":
				field_key="farm:"+str(farm.uid)
				break
		if field_key.is_empty():
			phase_farm("")
			return
	if app.building_menu.visible:
		farm_wait=0.
		phase_farm("person" if app.building_menu.selected_key==field_key else "")
	elif farm_wait>0.:
		farm_wait=maxf(0.,farm_wait-dt)
		phase_farm("ready")
	else:phase_farm("built")

func clear_field_label(at:Vector2)->bool:
	var rect:=Rect2(at-Vector2(71,19),Vector2(142,45))
	if rect.position.x<app.safe.x+5 or rect.position.y<app.safe.y+66 or rect.end.x>app.w-app.safe.x-5 or rect.end.y>app.h-app.safe.y-18:return false
	if app.quest_hud.is_visible_in_tree() and app.quest_hud.get_global_rect().grow(5).intersects(rect):return false
	return true

func mark_target(box:Rect2,a:float)->void:
	var r:=box.grow(3.)
	var tint:=Color(1.,.81,.34,a)
	for corner:Vector2 in [r.position,r.end,Vector2(r.position.x,r.end.y),Vector2(r.end.x,r.position.y)]:
		var d:=(r.get_center()-corner).sign()
		for layer in [0,1]:
			var col:=Color(.22,.105,.018,.76*a) if layer==0 else tint
			var w:=4.6 if layer==0 else 2.25
			draw_polyline(PackedVector2Array([corner+Vector2(0,14*d.y),corner,corner+Vector2(14*d.x,0)]),col,w,true)
		if not farm_quiet:glint(corner,3.8,a*.93)

func draw_farm_step()->void:
	if farm_mode in ["","check","work"] or app.modal or app.screen!="play" or app.world_map_open or not app.application_active:return
	var t:=beat_time
	var a:=1. if farm_quiet else (smoothstep(.78,1.12,t) if farm_mode=="site" else smoothstep(.28,.66,t))
	if farm_mode not in ["done","site"]:a*=1.-smoothstep(8.,8.6,t)
	if a<.001:return
	var wave:=.45 if farm_quiet else .5+.5*sin(t*4.)
	var tf:Transform2D=app.world.get_global_transform_with_canvas()
	match farm_mode:
		"offer":
			if not app.building_workflow.build_block_reason("farm").is_empty():return
			if not app.build_button.is_visible_in_tree() or app.build_button.disabled:return
			var box:Rect2=app.build_button.get_global_rect()
			whisper(Vector2(box.get_center().x,box.position.y-24.),"농장 짓기",a,true)
		"menu":
			var side:Control=app.build_side
			if not side.visible or side.reveal<.98 or not side.visible_kinds.has("farm"):return
			var box:Rect2=side.entries.farm.get_global_rect()
			if not side.clip.get_global_rect().grow(3.).encloses(box):return
			mark_target(box.grow(-10),a*(.77+.23*wave))
			whisper(Vector2(box.get_center().x,box.position.y-29.),"농장 선택",a,true)
		"site":
			if not field_site.is_finite() or not app.choosing_plot or app.build_preview.active():return
			var q:=tf*field_site
			var at:=q-Vector2(0,92.)
			if q.x<72. or q.x>app.w-72. or q.y>app.h-94. or q.y<124.:return
			var k:=a*(1. if farm_quiet else smoothstep(.48,.84,t))
			ripple(q,62.+4.*wave,k,.46)
			var slot:Rect2=app.world.site_rect("farm")
			draw_texture_rect(app.world.site_texture("farm"),tf*Rect2(field_site+slot.position,slot.size),false,Color(1.,1.,.95,.62*k))
			if clear_field_label(at):whisper(at,"추천 터",k,true)
			draw_texture_rect(HAND,Rect2(q-HAND_TIP*68.-Vector2(0,6.*wave),Vector2.ONE*68.),false,Color(1,1,1,k))
		"ready","built","person","done":
			if field_key.is_empty() or not app.resident_panel.bubbles.has(field_key):return
			var b:Control=app.resident_panel.bubbles[field_key]
			var center:Vector2=tf*app.model.building_position(field_key)
			var at:=center-Vector2(0,100)
			if farm_mode=="person":
				if not b.is_visible_in_tree():return
				var box:=b.get_global_rect()
				mark_target(box,a)
				if not farm_quiet:glint(box.position-Vector2(5,4),5.+wave*2.,a)
				return
			if farm_mode=="ready":
				if not farm_quiet:
					ripple(center,54.+26.*t,1.-smoothstep(.6,1.25,t),.5)
					for i in 12:
						glint(center+Vector2(cos(i*2.4)*56.,-20.-fposmod(i*11.,34.)-24.*t),3.+i%3,a*(1.-smoothstep(.51,1.18,t)))
				return
			if farm_mode=="built":
				if clear_field_label(at):whisper(at,"농장 선택",a,true)
				ripple(center,62.+wave*3.,a*.76,.49)
				return
			a*=1.-smoothstep(2.96,3.39,t)
			var near:float=app.quest_hud.get_global_rect().end.x+125.
			if at.x<near and app.quest_hud.is_visible_in_tree():at.x=minf(near,app.w-132.)
			if clear_field_label(at):harvest_badge(at,a,t)
			if not farm_quiet:
				for i in 14:
					var life:=clampf((t-fposmod(i*.1,.45))/1.8,0.,1.)
					glint(center+Vector2(cos(i*2.4)*(48.+32.*life),sin(i*2.4)*19.-87.*life),3.+i%3,sin(PI*life)*a)


func harvest_badge(p:Vector2,a:float,t:float)->void:
	var k:=1. if farm_quiet else .95+.05*smoothstep(0.,.46,t)+.046*sin(clampf((t-.22)*5.,0.,PI))
	draw_set_transform(p,0.,Vector2(k,k))
	var shadow:=Color(.03,.11,.10,.98*a)
	var light:=Color(1.,.84,.54,a)
	var points:=PackedVector2Array([Vector2(-109,0),Vector2(-96,-21),Vector2(96,-21),Vector2(109,0),Vector2(96,21),Vector2(-96,21)])
	draw_colored_polygon(points,shadow)
	points.append(points[0])
	draw_polyline(points,Color(.37,.19,.06,a),4.,true)
	draw_polyline(points,light,1.5,true)
	draw_texture_rect(preload("res://assets/ui/resource-bars/corn.png"),Rect2(-87,-15,33,30),false,Color(1,1,1,a))
	draw_string(FigmaArt.TITLE,Vector2(-51,7),"농부 배정 완료",HORIZONTAL_ALIGNMENT_CENTER,140,18,Color(1.,.95,.79,a))
	draw_set_transform(Vector2.ZERO)

# Guided first assignment only. Leave the general job picker and replacement logic intact.
var farmer_grade:=1
var panel:Control
var farmer_key:=""
var farmer_id:=""
var candidate:Control
var accepting:=false
func offer_farmer(key:String)->bool:
	if not farm_guided() or FirstQuests.current(app.model.state)!=7 or not key.begins_with("farm:") or app.modal:return false
	var jobs:=ResidentJobs.new(app.model)
	var idle:Array=app.resident_panel.waiting(jobs)
	if idle.size()!=1 or not app.resident_panel.available_slots("farmer",jobs,key).has(key):return false
	farmer_key=key
	farmer_grade=int(app.model.lookup_building(key).data.get("level",1))
	farmer_id=idle.front()
	accepting=false
	app.gestures.clear()
	app.modal=true
	app.world.player.presentation_paused=true
	app.sync_audio()
	app.audio.cue("popup_open")
	panel=Control.new()
	panel.size=Vector2(app.w,app.h)
	panel.name="FirstFarmer"
	panel.z_index=50
	app.overlay=panel
	app.ui.add_child(panel)
	panel.set_meta("back_action",defer_farmer)
	var backdrop:=ColorRect.new()
	backdrop.size=panel.size
	backdrop.color=Color("02151aa8")
	backdrop.mouse_filter=MOUSE_FILTER_IGNORE
	panel.add_child(backdrop)
	candidate=Control.new()
	candidate.size=Vector2(674,300)
	var k:=minf((app.w-2.*app.safe.x-48.)/674.,(app.h-2.*app.safe.y)/494.)
	candidate.scale=Vector2.ONE*k
	candidate.position=(panel.size-candidate.size*k)*.5
	candidate.mouse_filter=MOUSE_FILTER_IGNORE
	panel.add_child(candidate)
	candidate.draw.connect(farmer_card)
	app.ayun.offer(candidate,"first_farmer_offer")
	var close:=DemoButton.new()
	close.name="Later"
	close.size=Vector2(50,50)
	close.position=Vector2(611,10)
	close.accessibility_name="나중에 배정하기"
	for state in ["normal","pressed","focus","hover"]:close.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	candidate.add_child(close)
	preload("res://scripts/story_medal.gd").attach(close,false)
	close.get_child(0).scale=Vector2.ONE*.68
	close.get_child(0).position=Vector2.ONE*7.4
	close.enable_art_feedback()
	close.pressed.connect(defer_farmer)
	var button:DemoButton=FigmaArt.button(candidate,"gold",Rect2(273,206,335,64),"",confirm_farmer,app)
	button.name="AssignFarmer"
	button.accessibility_name="농부로 배정하기"
	FigmaArt.text(button,"농부로 배정하기",Rect2(0,0,335,64),23,FigmaArt.TITLE,Color("472005"))
	button.enable_art_feedback()
	if not app.reduced_ui_motion():
		var open:=panel.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		open.tween_property(panel,"modulate:a",1.,.22).from(0.)
		open.tween_property(candidate,"position:y",candidate.position.y,.34).from(candidate.position.y+19.)
	return true

func farmer_card()->void:
	var c:=candidate
	var art:Control=app.first_book
	var gold:=Color("f5d18c")
	var cream:=Color("fff1d1")
	art.panel(c,Rect2(0,0,674,300),Color("061c23"),Color("75421a"),24,3,16)
	art.panel(c,Rect2(4,4,666,292),Color("0a2a30"),gold,21,2)
	art.panel(c,Rect2(9,9,656,282),Color("08252b"),Color("a27540"),17)
	art.panel(c,Rect2(21,21,213,258),Color("1e4843"),Color("d3ab64"),15,2)
	for j in 7:
		c.draw_circle(Vector2(128,139),96.-j*10.,Color("ffcc5a0e"),true,-1,true)
	for j in 22:
		var p:=Vector2(128,139)+Vector2.from_angle(j*TAU/22.)*91.
		art.diamond(c,p,2.2 if j%2==0 else 1.1,Color("edd198a8"))
	c.draw_texture_rect(app.resident_panel.portrait_for(farmer_id),Rect2(23,42,209,209),false)
	art.panel(c,Rect2(37,222,181,42),Color("102528"),Color("f1cb84"),10,2,3)
	art.words(c,app.resident_panel.display_name(farmer_id),Vector2(39,250),177.,20,cream,FigmaArt.TITLE)
	art.diamond(c,Vector2(279,46),5.,gold)
	c.draw_string(FigmaArt.BODY,Vector2(295,52),"첫 농장",HORIZONTAL_ALIGNMENT_LEFT,104,18,gold)
	art.line(c,Vector2(367,46),Vector2(440,46),Color("bb8d4c"))
	art.diamond(c,Vector2(451,46),4.,gold)
	art.diamond(c,Vector2(463,46),4.,gold)
	c.draw_string(FigmaArt.BODY,Vector2(482,52),"첫 수확   2 / 4",HORIZONTAL_ALIGNMENT_LEFT,126,16,gold)
	c.draw_string(FigmaArt.TITLE,Vector2(272,98),"농부를 배정할까요?",HORIZONTAL_ALIGNMENT_LEFT,360,29,cream)
	art.panel(c,Rect2(273,118,335,72),Color("123939"),Color("42625a"),12)
	art.fit(c,preload("res://assets/ui/construction-side-v006/menu-farm.png"),Rect2(279,120,86,65))
	c.draw_string(FigmaArt.BODY,Vector2(375,147),"농장  ·  %d단계"%farmer_grade,HORIZONTAL_ALIGNMENT_LEFT,225,17,gold)
	c.draw_string(FigmaArt.BODY,Vector2(375,172),"밭을 갈고 곡식을 키워요.",HORIZONTAL_ALIGNMENT_LEFT,225,17,cream)

func defer_farmer()->void:
	if accepting or app.overlay!=panel:return
	app.close_modal()
	app.audio.cue("popup_close")

func confirm_farmer()->void:
	if accepting or app.overlay!=panel:return
	accepting=true
	var jobs:=ResidentJobs.new(app.model)
	var free:bool=app.resident_panel.waiting(jobs).has(farmer_id) and app.resident_panel.available_slots("farmer",jobs,farmer_key).has(farmer_key)
	if not free or not jobs.assign(farmer_id,"farmer",farmer_key):
		app.close_modal()
		app.toast("일할 수 있는 주민과 농장을 다시 확인해 주세요.")
		return
	app.close_modal()
	app.building_menu.close()
	app.audio.story_cue("settled")
	field_key=farmer_key
	just_assigned=true
	phase_farm("done")
	app.ayun.offer(self,"first_farmer_done")
	move_view(app.model.building_position(farmer_key)-Vector2(0,81),1.55,1.18)

# After the first delivery the invitation is optional. Never move the menu or seize input.
var hunt_invite:=preload("res://scripts/han_first_hint.gd").new()
var hunt_invite_clock:=0.
var hunt_invite_done:=false
var hunt_invite_delay:=0.
var hunt_entry:Control

func first_hunt_invitation(dt:float)->void:
	if not hunt_invite.is_inside_tree():
		add_child(hunt_invite)
		hunt_invite.name="HuntInvitation"
		hunt_invite.hide()
	if hunt_invite_done:return
	hunt_invite.hide()
	if not farm_guided() or not app.application_active or not FirstQuests.on_path(app.model.state):return
	if not FirstQuests.hunt_ready(app.model.state) or not first_delivery.unobstructed() or first_delivery.step!="" or crop_note.visible or not app.chrome.story_receipts.is_empty() or app.menu_animating or not app.menu_expanded:return
	if not is_instance_valid(hunt_entry):hunt_entry=app.action_row.get_node_or_null("HuntButton")
	if not is_instance_valid(hunt_entry) or not hunt_entry.is_visible_in_tree() or hunt_entry.disabled:return
	hunt_invite_delay+=dt
	if hunt_invite_delay<.45:return
	var target:Rect2=get_global_transform().affine_inverse()*hunt_entry.get_global_rect()
	var anchor:=Vector2(clampf(target.get_center().x-177.,app.safe.x+12.,app.w-366.-app.safe.x),target.position.y-113.)
	if not Rect2(Vector2.ZERO,Vector2(app.w,app.h)).has_point(target.get_center()):return
	hunt_invite_clock+=dt
	if hunt_invite_clock>10.:
		hunt_invite_done=true
		return
	hunt_invite.quiet=app.reduced_ui_motion()
	hunt_invite.fade=1. if hunt_invite.quiet else 1.-smoothstep(9.5,10.,hunt_invite_clock)
	hunt_invite.present_step("village","길잡이   ·   첫 사냥","사냥을 눌러 초원으로 가요","사냥",anchor,target,hunt_entry.is_pressed())
