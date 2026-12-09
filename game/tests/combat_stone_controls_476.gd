extends SceneTree
const Art := preload("res://scripts/combat_stone_art.gd")
const Catalog := preload("res://scripts/hunt_chapter_one_catalog.gd")
const Policy := preload("res://scripts/hunt_formation_policy.gd")
const OUT := "D:/workspace/roxhistory/build/qa-stone476"
var app
var checks := 0
var failures := 0
var counts := {}

func _initialize(): run.call_deferred()
func ck(ok: bool, text: String):
	checks += 1
	print('STONE476 ', 'PASS ' if ok else 'FAIL ', text)
	if not ok: failures += 1

func tap(button: Control, at := Vector2.INF):
	await process_frame
	if not at.is_finite(): at=button.get_global_rect().get_center()
	for down in [true,false]:
		var event := InputEventScreenTouch.new();event.index=8;event.position=at;event.pressed=down
		root.push_input(event,true)
	await process_frame

func shot(file: String):
	await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+'/'+file+'.png')

func snapshot(h, b):
	var units := []
	for u in b.units: units.append([u.hp,u.sp,u.feet])
	return [b.get_instance_id(),b.elapsed,units,h.battle_speed,h.rules.auto_enabled,h.pan,h.zoom,Engine.time_scale,app.hunt_auto.locked,app.modal]

func run():
	if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
	create_timer(160.).timeout.connect(func():quit(99))
	ck(not Art.review_allowed(true,false),'release runtime excludes comparison button')
	ck(not Art.review_allowed(false,true),'review configuration off excludes comparison button')
	ck(Art.review_allowed(true,true),'review configuration and debug runtime permit comparison')
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	for dims in [Vector2i(1280,720),Vector2i(1280,966),Vector2i(1600,720)]:
		root.size=dims
		app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await process_frame
		app.application_active=true;app.hunt_background_suppressed=true;app.model.start_new({},true)
		app.model.state[Catalog.INTRO_SEEN_KEY]=true
		var clears := {}
		for key in Catalog.STAGE_KEYS:clears[key]=true
		app.model.state[Catalog.CLEARS_KEY]=clears
		app.model.state[Policy.SAVE_KEY]=['han','uram','saebom']
		await app.enter_game();await physics_frame;await physics_frame
		app.hunt_stage=Catalog.route_id(8);app.show_screen('hunt');await process_frame
		var h=app.hunt
		h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3
		ck(not h.stone_compare_button.is_visible_in_tree() and h.exit_button.get_node_or_null('StoneControlsArt')==null,'preparation art and controls untouched '+str(dims))
		h.start_combat()
		for frame in 130:h._process(1./60.)
		var b=h.chapter_story_battle
		ck(is_instance_valid(b) and h.stone_hud_variant==2,'new encounter starts with variant 2 '+str(dims))
		var strip:Rect2=b.huds[0].get_global_rect()
		for card in b.huds:
			if card.visible:
				strip=strip.merge(card.get_global_rect())
				ck(not card.get_global_rect().intersects(h.power_lock_button.get_global_rect()),'bottom-right lock never overlaps a live skill card')
		ck(absf(strip.get_center().x-float(dims.x)*.5)<.1,'V6 skill strip remains centered without changing its inputs')
		ck(h.stone_compare_button.is_visible_in_tree(),'review compare switch appears in combat')
		var fit=minf(float(dims.x)/960.,float(dims.y)/540.)
		var buttons=[h.exit_button,h.auto_button,h.speed_button,h.battle_settings_button,h.power_lock_button]
		var roles=['back','auto','speed','settings','lock']
		var expected=[Vector2(24,24)*fit,Vector2(dims.x-192*fit,24*fit),Vector2(dims.x-132*fit,24*fit),Vector2(dims.x-72*fit,24*fit),Vector2(dims.x-72*fit,dims.y-72*fit)]
		for i in buttons.size():
			var button=buttons[i];var art=button.get_node('StoneControlsArt')
			ck(button.get_global_rect().position.distance_to(expected[i])<.1 and button.get_global_rect().size.distance_to(Vector2(48,48)*fit)<.1,roles[i]+' stable 96px reference hit rectangle '+str(dims))
			ck(art.icon.texture==Art.ICONS[roles[i]] and art.icon.size==Vector2(102,102) and not art.base.visible,roles[i]+' exact standalone PNG full frame')
			ck(art.mouse_filter==Control.MOUSE_FILTER_IGNORE and art.icon.mouse_filter==Control.MOUSE_FILTER_IGNORE,roles[i]+' artwork cannot swallow input')
			if roles[i] in ['auto','speed']:
				ck(art.label.get_rect().get_center().distance_to(Vector2(48,74))<.1 and art.label.get_theme_font('font').variation_opentype.get(0x77676874)==400. and art.label.get_theme_constant('outline_size')==3,roles[i]+' centered Regular400 label with 3px outline')
			counts[roles[i]]=0
			button.pressed.connect(func():counts[roles[i]]+=1)
		var before=snapshot(h,b)
		var rects=buttons.map(func(button):return button.get_global_rect())
		# A held, unrelated skill pointer must not be cleared by the art switch.
		var skill=b.huds[0].badge_button
		skill.finger=13
		await tap(h.stone_compare_button)
		ck(h.stone_hud_variant==1 and snapshot(h,b)==before,'variant 2 to 1 preserves battle, camera, speed, SP and HP')
		ck(skill.finger==13,'comparison does not clear an existing skill pointer')
		for i in buttons.size():
			var art=buttons[i].get_node('StoneControlsArt')
			ck(art.base.visible and art.base.texture==Art.ROUND and art.icon.size==Vector2(63,63),'variant 1 approved circle and icon '+roles[i])
			ck(buttons[i].get_global_rect()==rects[i],'variant-independent hit geometry '+roles[i])
		ck(h.touch_points.is_empty() and h.pan_pointer==-2,'comparison touch never reaches battlefield pan')
		await shot('variant1-'+str(dims.x)+'x'+str(dims.y))
		await tap(h.stone_compare_button)
		ck(h.stone_hud_variant==2 and snapshot(h,b)==before,'variant 1 to 2 preserves complete battle state')
		b.huds[0].cancel_touch()
		await shot('variant2-'+str(dims.x)+'x'+str(dims.y))
		await tap(h.auto_button)
		ck(h.rules.auto_enabled and counts.auto==1,'AUTO icon invokes existing toggle once')
		var auto_art=h.auto_button.get_node('StoneControlsArt')
		await tap(h.auto_button,auto_art.label.get_global_rect().get_center())
		ck(not h.rules.auto_enabled and counts.auto==2,'AUTO label invokes the same button once')
		await tap(h.speed_button)
		ck(h.battle_speed==2. and counts.speed==1,'speed icon invokes existing 2X once')
		var speed_art=h.speed_button.get_node('StoneControlsArt')
		await tap(h.speed_button,speed_art.label.get_global_rect().get_center())
		ck(h.battle_speed==1. and speed_art.label.text=='1×' and counts.speed==2,'speed label restores 1X once')
		var elapsed=b.elapsed
		for i in 60:h._process(1./60.)
		ck(b.elapsed>elapsed+.99,'combat clock still advances after comparisons')
		await tap(h.battle_settings_button)
		ck(app.modal and counts.settings==1,'stone settings uses existing modal once')
		var modal_before=snapshot(h,b);h._toggle_stone_variant()
		ck(app.modal and snapshot(h,b)==modal_before,'art switch cannot dismiss or reset settings')
		app.close_modal();h._toggle_stone_variant()
		await tap(h.exit_button)
		ck(is_instance_valid(h.exit_popup) and counts.back==1,'stone back uses existing pause once')
		ck(h.pause_back.has_node('StoneControlsArt') and h.pause_settings_button.has_node('StoneControlsArt'),'pause copies share current stone artwork')
		h.resume_battle()
		await tap(h.power_lock_button)
		ck(app.hunt_auto.locked and counts.lock==1,'bottom-right stone lock invokes existing lock once')
		var locked_before=snapshot(h,b);h._toggle_stone_variant()
		ck(app.hunt_auto.locked and snapshot(h,b)==locked_before,'art switch cannot change lock state')
		app.unlock_hunt_power_lock()
		ProjectSettings.set_setting('roxhistory/testing/stone_hud_review_override',false)
		h._refresh_stone_compare_visibility()
		ck(not h.stone_compare_button.is_visible_in_tree(),'release configuration hides existing review control')
		var variant=h.stone_hud_variant;h._toggle_stone_variant()
		ck(h.stone_hud_variant==variant,'hidden production comparison callback is gated')
		ProjectSettings.set_setting('roxhistory/testing/stone_hud_review_override',true)
		app.queue_free();app=null
		for i in 8:await process_frame
	print('STONE476 RESULT ',checks,' checks ',failures,' failures')
	quit(int(failures>0))
