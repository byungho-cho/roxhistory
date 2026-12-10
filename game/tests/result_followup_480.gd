extends SceneTree
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
const Result=preload("res://scripts/hunt_result.gd")
const OUT="D:/workspace/roxhistory/build/qa-followup480"
var app
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	checks+=1;print('FOLLOW480 ','PASS ' if ok else 'FAIL ',label)
	if not ok:failures+=1
func shot(file:String):
	await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+'/'+file+'.png')
func check_header(group:Control,battle:bool):
	var names=['HuntBattleAllyPortrait','HuntBattleEnemyPortrait','HuntBattleAllyPowerPlate','HuntBattleEnemyPowerPlate'] if battle else ['HuntAllyReadinessPortrait','HuntEnemyReadinessPortrait','HuntAllyPowerPlate','HuntEnemyPowerPlate']
	for i in 2:
		var face:TextureRect=group.get_node(names[i]);var bar:TextureRect=group.get_node(names[i+2])
		ck(absf(face.get_global_rect().end.y-bar.get_global_rect().end.y)<.1,'portrait and lacquer lower edge '+names[i])
		ck(face.position.x<bar.position.x and face.position.x+face.size.x>bar.position.x if i==0 else face.position.x<bar.position.x+bar.size.x and face.position.x+face.size.x>bar.position.x+bar.size.x,'portrait overlaps outer edge '+names[i])
		ck(bar.texture.resource_path.ends_with('power-ally.svg' if i==0 else 'power-enemy.svg'),'approved lacquer source '+names[i])
		ck(bar.flip_h==(i==1),'approved enemy mirrored direction '+names[i])
		ck(face.z_index>bar.z_index,'portrait in front of outside plate '+names[i])
	var sky=group.get_node('PowerSkyBackdrop')
	ck(not sky.z_as_relative and sky.z_index==-1 and sky.mouse_filter==Control.MOUSE_FILTER_IGNORE,'atmosphere explicitly behind all UI and ignores input')
func run():
	if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
	create_timer(240.).timeout.connect(func():quit(99))
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	for dims in [Vector2i(1280,720),Vector2i(1280,966)]:
		root.size=dims
		app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await process_frame
		app.application_active=true;app.hunt_background_suppressed=true;app.model.start_new({},true)
		app.model.state[Catalog.INTRO_SEEN_KEY]=true
		var clears:={}
		for key in Catalog.STAGE_KEYS:clears[key]=true
		app.model.state[Catalog.CLEARS_KEY]=clears
		await app.enter_game();await physics_frame;await physics_frame
		app.hunt_stage=Catalog.route_id(1);app.show_screen('hunt');await process_frame
		var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3
		check_header(h.preparation_power,false)
		if h.chapter_story_number>0:
			check_header(h.power_header,true)
			ck(h.power_header.get_global_rect().position.y<1.,'actual surviving preparation header starts at approved top')
		ck(not h.battle_countdown.visible,'preparation has no battle timer')
		for row in [[h.exit_button,'back.png',Rect2(45,21.5,77,77)],[h.prep_camera_button,'camera-stone.png',Rect2(1442,19,77,77)],[h.prep_sound_button,'settings.png',Rect2(1535,19,77,77)]]:
			var button:Control=row[0];var image:TextureRect=button.get_child(0)
			ck(image.texture.resource_path.ends_with(row[1]),'independent stone preparation '+row[1])
			ck(button.position.is_equal_approx(h.prep_rect(row[2]).position) and button.size.is_equal_approx(h.prep_rect(row[2]).size),'preparation input rectangle unchanged '+row[1])
			ck(button.z_index==h.CHROME_Z and image.mouse_filter==Control.MOUSE_FILTER_IGNORE,'stone image preserves underlying input '+row[1])
		await shot('preparation-'+str(dims.y))
		h.start_combat()
		while is_instance_valid(h.stone_opening):h._process(1./120.)
		h.fit_layout();h._process(.1);h.set_process(false)
		check_header(h.power_header,true)
		ck(h.battle_countdown.visible and h.power_header.get_node('BattleCountdownShadow').z_index<h.battle_countdown.z_index,'combat timer above approved irregular dim')
		var lock=h.power_lock_button.get_node('StoneControlsArt')
		ck(lock.base.visible,'only lock retains round base')
		await shot('combat-'+str(dims.y))
		h.canvas.hide();h.header.hide();h.power_header.hide();h.battle_countdown.hide();h.battle_settings_button.hide();h.power_lock_button.hide()
		var anchor:=Vector2.ZERO;var cta_rects:Array[Rect2]=[]
		for won in [true,false]:
			h.result_shown=true;h.rules.outcome='win' if won else 'loss'
			var res=Result.new();res.app=app;res.won=won;res.stars=3;res.reward={'meat':20};res.first_story_attempt=false
			res.participants.assign([{'id':'han','name':'한결','dead':true},{'id':'uram','name':'우람','dead':false},{'id':'saebom','name':'새봄','dead':true}])
			h.add_child(res);res.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);await process_frame;res.set_process(false)
			res.elapsed=4.;res.update_reveal()
			if is_instance_valid(res.result_video):res.result_video.stop();res.finish_actor_motion()
			var axis:float=res.stage_label.get_global_rect().get_center().x
			ck(absf(res.result_title.get_global_rect().get_center().x-axis)<.1,'title shares stage caption axis')
			ck(absf(res.title_brush.get_global_rect().get_center().x-axis)<.1,'separate black brush shares title axis')
			ck(res.title_brush.texture is AtlasTexture and res.title_brush.mouse_filter==Control.MOUSE_FILTER_IGNORE,'existing transparent brush asset, no full reference screenshot')
			var a=res.result_actions.get_child(0);var b=res.result_actions.get_child(1)
			ck(absf((a.get_global_rect().position.x+b.get_global_rect().end.x)*.5-axis)<.1,'both CTAs centered on content axis')
			ck(a.size==b.size and a.size==Vector2(res.CTA_WIDTH,40),'common CTA dimensions')
			if won:
				anchor=Vector2(axis,res.result_actions.get_global_rect().position.y)
				cta_rects.assign([a.get_global_rect(),b.get_global_rect()])
				ck(absf(res.progress_note.get_global_rect().get_center().x-axis)<.1,'replay notice shares axis')
				ck(absf(res.reward_group.get_node('RewardChip').get_global_rect().get_center().x-axis)<.1,'translucent reward chip shares axis')
				ck(res.bonus.z_index==4000,'existing fireworks above every result UI')
			else:
				ck(Vector2(axis,res.result_actions.get_global_rect().position.y).is_equal_approx(anchor),'victory defeat common anchor')
				ck(a.get_global_rect()==cta_rects[0] and b.get_global_rect()==cta_rects[1],'victory defeat CTA exact same rectangles')
				ck(res.smoke.get_index()<res.result_last.get_index(),'smoke behind actor, not above UI')
				ck(res.participants[0].dead and not res.participants[1].dead,'actual mixed participant states preserved')
			await shot(('victory-' if won else 'defeat-')+str(dims.y))
			res.queue_free();await process_frame
		app.queue_free();await process_frame;await process_frame
	print('FOLLOW480 RESULT ',checks,' checks ',failures,' failures')
	quit(int(failures>0))
