extends SceneTree
const HUD=preload("res://scripts/duel_skill_hud.gd")
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
const Policy=preload("res://scripts/hunt_formation_policy.gd")
const OUT="D:/workspace/roxhistory/build/qa-final478"
var checks:=0
var failures:=0
var app
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	checks+=1;print("FINAL477 ","PASS " if ok else "FAIL ",label)
	if not ok:failures+=1
func shot(label:String):
	await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+"/"+label+".png")
func tap(at:Vector2):
	var down:=InputEventScreenTouch.new();down.index=7;down.position=at;down.pressed=true
	root.push_input(down,true);await process_frame
	var up:=InputEventScreenTouch.new();up.index=7;up.position=at;up.pressed=false
	root.push_input(up,true);await process_frame
func run():
	if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
	create_timer(150.).timeout.connect(func():quit(99))
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	for id in ['hangyeol','uram','saebom','gahui','bau']:
		var hud=HUD.new();root.add_child(hud);hud.position=Vector2(200,150);hud.reset(id);hud.enable_portrait_damage_feedback()
		var expected:String="han-cast-ring.svg" if id in ['hangyeol','gahui'] else "saebom-cast-ring.svg" if id=='saebom' else "cast-ring.svg"
		ck(hud.ultimate_badge.ring.texture.resource_path.ends_with(expected) and hud.ultimate_badge.gradient.texture==HUD.GRADIENTS[id],id+' approved cast palette and existing background')
		hud.sync(1.,100,100,true,true,0.,true,{"ultimate_unlocked":true})
		ck(hud.ultimate_badge.disc.scale.is_equal_approx(Vector2.ONE*.5),id+' starts with 33px badge')
		ck(hud.badge.scale.is_equal_approx(Vector2.ONE*(109./99.)),id+' 2SP visual enlarged with unchanged hit slot')
		var target=hud.portrait_button.get_rect()
		hud.sync(2.999,100,100,true,true,.01,true)
		ck(hud.portrait_button.disabled,id+' almost full cannot cast')
		hud.sync(3.,100,100,true,true,.01,true)
		hud.sync(3.,100,100,true,true,.32,true)
		ck(is_equal_approx(hud.ultimate_badge.disc.modulate.a,.8),id+' lands at 80 percent alpha')
		ck(absf(hud.ultimate_badge.disc.position.y+33.-87.)<.1,id+' landing centered on face')
		hud.sync(3.,100,100,true,true,.054,true)
		ck(hud.ultimate_badge.disc.scale.x<.65,id+' holds after landing before expansion')
		hud.sync(3.,100,100,true,true,.25,true)
		ck(is_equal_approx(hud.ultimate_badge.disc.scale.x,144./66.) and not hud.frame.visible,id+' one 144px ultimate covers face')
		ck(hud.portrait_button.get_rect()==target and not hud.portrait_button.disabled and not hud.chain_button.visible,id+' fixed portrait target stays immediately available')
		ck(hud.name_strip.visible and hud.name_strip.get_index()>hud.ultimate_badge.get_index(),id+' name remains above overlay')
		var actions:=[0,0]
		hud.requested.connect(func(action):actions[0 if action=='skill' else 1]+=1)
		await tap(hud.portrait_button.get_global_rect().get_center())
		ck(actions==[0,1],id+' full-size overlay passes touch to portrait')
		await tap(hud.badge_button.get_global_rect().get_center())
		ck(actions==[1,1],id+' independent lower 2SP touch')
		var gap:=Vector2(55.14,133.5)+(Vector2(176,87)-Vector2(55.14,133.5)).normalized()*53.5
		await tap(hud.get_global_transform()*gap)
		ck(actions==[1,1],id+' circle gap has no accidental action')
		ck(hud.ultimate_badge.cast_count==0,id+' readiness never pretends to cast')
		hud.sync(1.,100,100,true,true,.01,true)
		ck(hud.ultimate_badge.cast_count==0 and hud.frame.visible,id+' 2SP/sp reduction does not cast ultimate')
		hud.notify_skill_started('skill')
		ck(hud.ultimate_badge.cast_count==0,id+' normal skill never emits ultimate burst')
		hud.notify_skill_started('chain');hud.sync(0.,100,100,true,false,.07,false)
		ck(hud.ultimate_badge.cast_count==1 and hud.ultimate_badge.burst.visible and hud.frame.visible,id+' confirmed cast emits one burst and restores face')
		hud.sync(3.,90,100,true,true,.1,true);hud.sync(3.,0,100,false,false,.01,false)
		ck(not hud.ultimate_badge.visible and hud.frame.visible and hud.portrait_feedback_dead,id+' KO overrides hit/charge/cast')
		hud.sync(1.,100,100,true,true,.5,true);hud.sync(1.,90,100,true,true,.01,true)
		ck(hud.portrait_feedback_age==0. and hud.hit_overlay==null,id+' hit leaves normal portrait unchanged')
		hud.sync(1.,90,100,true,true,.25,true)
		ck(hud.portrait_feedback_age==0. and hud.portrait.size==Vector2.ONE*136.,id+' hit recovers without zoom or translation')
		hud.queue_free();await process_frame
	for dims in [Vector2i(1280,720),Vector2i(1280,966),Vector2i(1600,720)]:
		root.size=dims
		app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await process_frame
		app.application_active=true;app.hunt_background_suppressed=true;app.model.start_new({},true)
		app.model.state[Catalog.INTRO_SEEN_KEY]=true
		var clears:={}
		for key in Catalog.STAGE_KEYS:clears[key]=true
		app.model.state[Catalog.CLEARS_KEY]=clears
		app.model.state[Policy.SAVE_KEY]=['uram','saebom','han']
		await app.enter_game();await physics_frame;await physics_frame
		app.hunt_stage=Catalog.route_id(8);app.show_screen('hunt');await process_frame
		var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3
		h.start_combat()
		for frame in 132:h._process(1./60.)
		var b=h.chapter_story_battle
		ck(is_instance_valid(b),'live 3-person replay enters '+str(dims))
		ck(h.find_child('CombatStoneVariantReview',true,false)==null and h.find_child('CombatStoneVariantReviewPanel',true,false)==null,'comparison controls removed entirely')
		for button in [h.exit_button,h.auto_button,h.speed_button,h.battle_settings_button,h.power_lock_button]:
			var art=button.get_node('StoneControlsArt')
			ck(art.base.visible==(art.kind=='lock'),'only lock owns circular background '+art.kind)
		var timer=h.battle_countdown.get_global_rect();var vs=h.battle_vs_art.get_global_rect()
		ck(timer.get_center().distance_to(vs.get_center())<1.,'countdown and VS geometric centers coincide')
		for text in ['00:10','00:09']:
			h.battle_countdown.text=text
			ck(h.battle_countdown.get_global_rect()==timer,'countdown fixed rect '+text)
		h.toggle_auto();h.toggle_auto();h.toggle_speed();h.toggle_speed();h._fit_stone_controls(h.canvas.scale.x)
		ck(h.auto_button.get_node('StoneControlsArt').label.text=='AUTO' and h.speed_button.get_node('StoneControlsArt').label.text=='1×','live text survives state round trips')
		await shot('battle-'+str(dims.y)+'-'+str(dims.x))
		h.pause_battle();var before=b.elapsed
		ck(is_instance_valid(h.exit_popup) and not app.modal,'existing pause opens without separate confirmation')
		for at in [.01,1.01,2.01]:
			h._request_battle_end();var pending=h.pause_exit_countdown
			pending.last_tick_usec-=int(at*1000000.)
			h._process(at)
			ck(is_instance_valid(pending) and pending.active and b.elapsed==before,'pause-only countdown at '+str(at))
			pending.cancel_button.pressed.emit()
			ck(h.pause_exit_countdown==null and is_instance_valid(h.exit_popup) and not app.modal,'cancel keeps pause without popup')
			h._process(.01)
		h._request_battle_end();h._process(.2);h.pause_for_background()
		ck(h.pause_exit_countdown==null,'background clears pending exit')
		h._request_battle_end();h._process(.2);h.resume_battle()
		ck(h.pause_exit_countdown==null and h.exit_popup==null,'resume clears pending exit')
		h.pause_battle();h._request_battle_end();h.pause_exit_countdown.last_tick_usec-=1100000;h._process(0.)
		await shot('pause-countdown-'+str(dims.y)+'-'+str(dims.x))
		h._cancel_battle_end();h.resume_battle()
		for u in b.units:u.sp=3.
		b._sync_skill_huds(.01);b._sync_skill_huds(.65)
		await shot('ready-'+str(dims.y)+'-'+str(dims.x))
		for i in b.ally_slots:
			if not b.huds[i].visible:continue
			b.units[i].move='idle';b.units[i].hp=b.units[i].max_hp;b.units[i].sp=3.
			var count:int=b.huds[i].ultimate_badge.cast_count
			b._request('chain',i)
			ck(b.huds[i].ultimate_badge.cast_count==count+1 and b.units[i].sp==0.,'actual '+str(b.units[i].id)+' starts ultimate once with existing cost')
			b._request('chain',i)
			ck(b.huds[i].ultimate_badge.cast_count==count+1,'repeat input cannot duplicate cast')
		h.pause_battle();h._request_battle_end();h.pause_exit_countdown.last_tick_usec-=3100000
		h._process(0.)
		ck(app.screen=='hunt_select' and app.hunt==null,'expiry uses existing exit route exactly once')
		await process_frame
		var selector=app.stage.get_node('HuntStageSelection')
		selector.finish_entry(true);selector._process(.8)
		var rules=selector.find_child('HuntSelectionRules',true,false)
		ck(rules.get_children().filter(func(child):return child is TextureRect).size()==1,'rules has one stone plate without book icon')
		ck((rules.get_child(0) as TextureRect).texture.resource_path.ends_with('rules_stone_plate.png'),'approved rules stone asset')
		var back=selector.find_child('HuntSelectionBack',true,false)
		ck((back.get_child(0) as TextureRect).texture.resource_path.ends_with('combat-stone-00119/back.png'),'selection reuses combat stone back arrow')
		await shot('selection-'+str(dims.y)+'-'+str(dims.x))
		app.queue_free();await process_frame;await process_frame
	var slider=load('res://scripts/battle_exit_slider.gd').new();root.add_child(slider);slider.size=Vector2(286,47)
	var slides=[0];slider.completed.connect(func():slides[0]+=1)
	slider._press(3,Vector2(20,20));slider._drag(Vector2(120,20));slider._release(3,false)
	await create_timer(.20).timeout
	ck(slides[0]==0 and slider.progress==0.,'incomplete slide returns without ending')
	slider._press(3,Vector2(20,20));slider._drag(Vector2(286,20));slider._release(3,true)
	await create_timer(.20).timeout
	ck(slides[0]==0,'canceled full slide never schedules exit')
	slider._press(3,Vector2(20,20));slider._drag(Vector2(286,20));slider._release(3,false);slider._release(3,false)
	ck(slides[0]==1,'full slide release completes exactly once')
	slider.queue_free()
	var countdown=load('res://scripts/battle_exit_countdown.gd').new();root.add_child(countdown)
	var endings=[0];countdown.finished.connect(func():endings[0]+=1)
	countdown.advance(2.999);ck(endings[0]==0,'no premature end')
	countdown.advance(.0011);countdown.advance(3.)
	ck(endings[0]==1,'real-time expiry emits exactly once')
	countdown.queue_free()
	print('FINAL477_SUMMARY ',checks,' checks ',failures,' failures')
	quit(0 if failures==0 else 1)
