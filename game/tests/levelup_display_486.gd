extends SceneTree
const OUT='D:/workspace/roxhistory/build/qa-levelup486'
const C=preload('res://scripts/hunt_chapter_one_catalog.gd')
var app
var checks=0
var failures=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	checks+=1;print('LEVEL486 ','PASS ' if ok else 'FAIL ',label)
	if not ok:failures+=1
func frames(n:int):
	for i in n:
		if is_instance_valid(app):app.application_active=true
		await process_frame;await RenderingServer.frame_post_draw
func seconds(s:float):await create_timer(s).timeout;await frames(2)
func shot(label:String):await frames(2);root.get_texture().get_image().save_png(OUT+'/'+label+'.png')
func tap(point:Vector2):
	var e=InputEventScreenTouch.new();e.index=9;e.position=point;e.pressed=true;root.push_input(e,true);await frames(1)
	e=InputEventScreenTouch.new();e.index=9;e.position=point;root.push_input(e,true);await frames(1)
func run():
	if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
	create_timer(180.).timeout.connect(func():quit(99))
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await frames(1)
	app.hunt_background_suppressed=true;app.model.start_new({},true)
	app.model.state[C.CLEARS_KEY]={'ch1-01':true,'ch1-02':true,'ch1-03':true,'ch1-04':true}
	app.model.state['hero_growth']={'han':{'level':1,'xp':0},'uram':{'level':5,'xp':0}};app.model.state.meat=1290
	await app.enter_game();await physics_frame;await physics_frame
	for dims in [Vector2i(1670,941),Vector2i(1280,720),Vector2i(1280,966)]:
		root.size=dims;app.show_screen('hero_level_up');await seconds(.5)
		var v=app.hero_level_up
		for index in [0,1]:
			if index==1:v.choose(1);await seconds(4.)
			app.model.state.meat=1290 if index==0 else 280;v.refresh()
			var label=('han' if index==0 else 'uram')+'-'+str(dims.y)
			ck(absf(v.growth_panel.get_global_rect().position.y-v.roster_frame.get_global_rect().position.y)<.1 and v.growth_panel.size.y==v.roster_frame.size.y,label+' aligned520 panels')
			var recruit=v.board.get_node('RecruitHero')
			ck(absf(v.upgrade.get_global_rect().position.y-recruit.get_global_rect().position.y)<.1 and v.upgrade.size.y==68. and recruit.size.y==68.,label+' common68 CTA baseline')
			ck(recruit.disabled,label+' existing inactive recruitment retained')
			ck(v.upgrade.disabled==(index==1),label+' actual level-up eligibility')
			ck(v.hero_name.get_parent()==v.growth_panel and not v.hero_details.visible,label+' single name and role inside growth panel')
			ck(v.hero_ground.get_parent()==v.active_foreground and v.hero_ground.get_index()<v.hero_video.get_index() and v.hero_ground.mouse_filter==Control.MOUSE_FILTER_IGNORE,label+' ground follows foreground below hero without input capture')
			ck(v.bag_icon.get_global_rect().position.y>root.size.y*.7,label+' bag anchored below panels')
			var ink_end:Vector2=v.bag_icon.get_global_transform()*(v.BAG_VISIBLE_XY+v.BAG_VISIBLE_SIZE)
			var margin:Vector2=Vector2(root.size)-ink_end
			ck(margin.is_equal_approx(Vector2(maxf(48.*v.board.scale.x,app.safe.x),maxf(48.*v.board.scale.y,app.safe.y))),label+' actual bag ink safe right/bottom margin')
			ck(v.skill_art[0].texture==v.HUD_ART.ORDINARY['hangyeol' if index==0 else 'uram'] and v.skill_art[1].texture==v.HUD_ART.LINKED['hangyeol' if index==0 else 'uram'],label+' approved2SP3SP art')
			for i in v.roster.size():ck(v.roster[i].get_node('Portrait').texture==v.ROSTER_PORTRAITS[i],label+' V3 portrait '+str(i))
			if index==1:ck(v.hero_idle_art.is_visible_in_tree() and not v.hero_video.visible and v.hero_video.stream==null,label+' Uram idle uses supplied RGBA without old idle decoder')
			await shot(label)
		if dims.y==720:
			var money=int(app.model.state.meat);await tap(v.upgrade.get_global_rect().get_center());ck(int(app.model.state.meat)==money,'max-level tap cannot charge meat')
			await tap(v.hero_idle_art.get_global_rect().get_center());await seconds(.3)
			ck(v.hero_video.stream==v.LEVEL_UP_CLIPS[1][1] and v.hero_video.visible and not v.hero_idle_art.visible,'Uram touch keeps existing action')
			await shot('uram-existing-action');await seconds(4.)
			ck(v.hero_idle_art.visible and not v.hero_video.visible,'Uram action returns to2D idle')
			v.choose(0);await seconds(1.)
			money=int(app.model.state.meat);var xp=int(HeroGrowth.read(app.model.state,'han').xp)
			await tap(v.upgrade.get_global_rect().get_center());ck(int(app.model.state.meat)==money-1 and int(HeroGrowth.read(app.model.state,'han').xp)==xp+1,'actual Han feed preserves cost/XP')
			v.feed(9);await seconds(.3);ck(HeroGrowth.read(app.model.state,'han').level==2,'existing level-up event retained');await shot('han-after-levelup')
			v.choose(1);await seconds(4.);v.choose(0);await seconds(.8);ck(v.selected==0,'bidirectional carousel retained')
			await tap(v.bag_button.get_global_rect().get_center());ck(bool(app.modal),'bag retains actual summary action');app.close_modal()
			for i in [2,3,4]:v.choose(i);await seconds(1.3);ck(v.selected==i and v.skill_art[0].texture!=null,'all heroes retain preview navigation '+str(i))
			v.choose(0);await seconds(1.3)
			var saved=app.model.state[C.CLEARS_KEY].duplicate();app.model.state[C.CLEARS_KEY]={};v.refresh()
			ck(v.chain_lock.visible and v.chain_lock.texture==v.SILVER_LOCK,'fresh Han3SP retains original locked rule and silver icon')
			for i in v.roster.size():ck(v.locks[i].visible==(not HeroGrowth.owns(app.model.state,HeroGrowth.HEROES[i])),'roster lock visibility retains ownership '+str(i))
			await shot('han-first-locked');app.model.state[C.CLEARS_KEY]=saved;v.refresh();ck(not v.chain_lock.visible,'original3SP unlock follows clear state')
		app.model.state['hero_growth']['han']={'level':1,'xp':0}
	await tap(app.hero_level_up.back_button.get_global_rect().get_center());ck(app.screen=='play','stone back keeps village navigation')
	print('LEVEL486 RESULT ',checks,' checks ',failures,' failures')
	if failures==0 and OS.has_feature('windows'):
		if not app.save_and_quit_windows():quit(8)
	else:app.queue_free();await process_frame;quit(int(failures>0))
