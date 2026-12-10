extends SceneTree
const C=preload('res://scripts/hunt_chapter_one_catalog.gd')
const OUT='D:/workspace/roxhistory/build/qa-victory484'
var app
var checks:=0
var failures:=0
var geometry:={}
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	checks+=1;print('VICTORY484 ','PASS ' if ok else 'FAIL ',label)
	if not ok:failures+=1
func frames(n:int):
	for i in n:await process_frame;await RenderingServer.frame_post_draw
func shot(label:String)->Image:
	await frames(2)
	var image:=root.get_texture().get_image()
	image.save_png(OUT+'/'+label+'.png')
	return image
func tap(at:Vector2):
	var event:=InputEventScreenTouch.new();event.index=9;event.position=at;event.pressed=true;root.push_input(event,true);await frames(1)
	event=InputEventScreenTouch.new();event.index=9;event.position=at;root.push_input(event,true);await frames(1)
func preparation():
	var until:=Time.get_ticks_msec()+20000
	while app.hunt_preparing and Time.get_ticks_msec()<until:await frames(1)
	await frames(2)
func settle_result(r):
	r.set_process(false);r.elapsed=5.;r.update_reveal()
	if is_instance_valid(r.result_video):r.result_video.stop();r.finish_actor_motion()
func check_victory(r,label:String):
	var axis:float=r.stage_label.get_global_rect().get_center().x
	var chip:Control=r.reward_group.get_node('RewardChip')
	ck(absf(axis-root.size.x*.6556)<.1,label+' right content axis')
	ck(absf(chip.get_global_rect().get_center().x-axis)<.1,label+' reward shares content axis')
	var star_bottom:=0.
	for star in r.star_labels:star_bottom=maxf(star_bottom,star.get_global_rect().end.y)
	ck(chip.get_global_rect().position.y-star_bottom>=10.,label+' star/reward boxes have positive spacing')
	ck(r.coin_count.text=='+%d'%int(r.reward.meat),label+' actual reward amount only')
	ck(r.reward_group.find_children('*','Label',true,false).size()==1,label+' no meat word label')
	ck(r.coin_count.get_theme_font('font') is FontVariation,label+' native Figma variable amount font')
	ck(r.bonus.z_index==4000 and not r.bonus.z_as_relative,label+' existing fireworks stay topmost')
	ck(r.result_title_art.texture.resource_path.ends_with('victory-title.svg') and r.title_brush.texture.resource_path.ends_with('victory-brush.svg'),label+' supplied SVGs, no substituted font')
	ck(r.title_brush.get_index()<r.result_title_art.get_index(),label+' SVG title above SVG brush')
	ck(is_equal_approx(r.result_title_art.size.x/r.result_title_art.size.y,310./174.),label+' SVG title aspect unchanged')
	for i in 2:
		var button:Control=r.result_actions.get_child(i)
		ck(button.size==r.VICTORY_CTA_SIZE,label+' CTA size '+str(i))
		ck(button.get_theme_font_size('font_size')==22,label+' CTA text size '+str(i))
	ck(is_equal_approx(r.actor_rect.size.x/r.actor_rect.size.y,960./540.),label+' actor aspect preserved')
	geometry[label]={'actor':str(r.actor_rect),'stage':str(r.stage_label.get_global_rect()),'reward':str(chip.get_global_rect()),'star_bottom':star_bottom,'actions':str(r.result_actions.get_child(0).get_global_rect())}
func check_information(selector,label:String):
	selector._process(.8);await create_timer(.3).timeout;await frames(2)
	var panel:Control=selector.enemy_info
	ck(is_instance_valid(panel) and panel.visible,label+' info visible after existing entry delay')
	if not is_instance_valid(panel):return
	var centre:=panel.get_global_rect().get_center()
	ck(absf(centre.x-root.size.x*.5)<.5,label+' horizontal viewport centre')
	var stone:TextureRect=selector.information_stone
	var ink:=stone.texture.get_image().get_used_rect()
	var top:Vector2=stone.get_global_transform()*Vector2(0,ink.position.y*stone.size.y/stone.texture.get_height())
	ck(absf(top.y-panel.get_global_rect().end.y-80.*selector.page.scale.y)<.5,label+' 80 design pixels above visible stone5')
	ck(panel.size.is_equal_approx(Vector2(625,264)),label+' existing panel dimensions '+str(panel.size))
	ck(panel.mouse_filter==Control.MOUSE_FILTER_IGNORE,label+' panel never captures touches')
	await shot('selection-'+label)
func run():
	if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
	create_timer(240.).timeout.connect(func():quit(99))
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1445,1089)
	app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await frames(1)
	app.application_active=true;app.hunt_background_suppressed=true;app.model.start_new({},true);app.model.state[C.INTRO_SEEN_KEY]=true
	await app.enter_game();await frames(2)
	for label in ['first','replay']:
		app.hunt_stage=C.route_id(1);app.show_screen('hunt');await frames(1)
		var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration)
		var before:int=app.model.state.get('meat',0)
		h.rules.outcome='win';h.show_result();await frames(2)
		var r=h.power_result;settle_result(r)
		ck(r.first_story_attempt==(label=='first'),label+' actual result factory story flag')
		ck(r.progression_advanced==(label=='first'),label+' actual first clear progression')
		ck(int(app.model.state.get('meat',0))-before==int(r.reward.meat),label+' existing payout once')
		ck(r.progress_note.text==('진행 보상 · 다음 전장 해금' if label=='first' else '이미 완료한 전장입니다.'),label+' correct progression message')
		check_victory(r,label)
		await shot('game-'+label)
		var total:int=app.model.state.get('meat',0)
		h.show_result();ck(app.model.state.get('meat',0)==total,label+' duplicate result cannot re-award')
		if label=='first':
			await tap(r.result_actions.get_child(1).get_global_rect().get_center());await preparation()
			ck(app.hunt_stage==C.route_id(2) and not app.hunt.running,'actual next button reaches next preparation')
		else:
			await tap(r.result_actions.get_child(0).get_global_rect().get_center());await frames(2)
			ck(app.screen=='hunt_select','actual select button reaches stage selection')
		ck(app.model.state.get('meat',0)==total,label+' button navigation never awards again')
	# Panel motion/content are unchanged; only its viewport anchor moves.
	var clears:={}
	for key in C.STAGE_KEYS:clears[key]=true
	app.model.state[C.CLEARS_KEY]=clears
	app.show_screen('hunt_select');await frames(2)
	var selector=app.stage.get_node('HuntStageSelection');selector.finish_entry(true)
	await check_information(selector,'1445x1089-stage1')
	var first_rect:Rect2=selector.enemy_info.get_global_rect()
	selector.choose(C.route_id(8));selector.choose(C.route_id(10));await frames(2)
	ck(selector.enemy_info.shown_number==10,'rapid selection keeps final content')
	ck(selector.enemy_info.get_global_rect()==first_rect,'stage replacement keeps panel fixed')
	await shot('selection-1445x1089-stage10')
	root.size=Vector2i(1280,720);await frames(4)
	selector=app.stage.get_node('HuntStageSelection');selector.draw_page()
	await check_information(selector,'1280x720-stage10')
	selector.choose(C.route_id(1));await frames(8);await shot('selection-1280x720-stage1')
	# Latest request explicitly replaces the old "defeat unchanged" criterion.
	for dims in [Vector2i(1280,720),Vector2i(1445,1089)]:
		root.size=dims;await frames(3)
		app.model.state[C.CLEARS_KEY]=clears
		app.hunt_stage=C.route_id(1);app.show_screen('hunt');await frames(2)
		var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.rules.outcome='loss';h.show_result();await frames(2)
		var r=h.power_result;settle_result(r)
		ck(r.result_title_art.texture.resource_path.ends_with('defeat-title.svg') and r.title_brush.texture.resource_path.ends_with('defeat-brush.svg'),'defeat supplied SVGs '+str(dims))
		ck(r.title_brush.get_index()<r.result_title_art.get_index(),'defeat title above brush')
		ck(r.result_actions.get_child(0).size==r.VICTORY_CTA_SIZE and r.result_actions.get_child(1).size==r.VICTORY_CTA_SIZE,'common victory/defeat button size')
		ck(r.smoke.get_index()<r.result_last.get_index() and r.smoke.atlas.atlas.resource_path.ends_with('/result-00121/defeat-aura-10fps.png'),'reuse smoke behind existing actor')
		ck(r.title_group.get_node_or_null('ResultParticipants')!=null,'replay level-up panel retained')
		r.elapsed=.5;r.update_reveal();ck(r.title_ash.visible and r.title_ash.points.size()>0,'brief edge ash after initial stamp')
		r.elapsed=1.3;r.update_reveal();ck(not r.title_ash.visible,'edge ash ends without fading the whole glyph')
		r.reduced_motion=true;r.elapsed=.5;r.update_reveal();ck(not r.title_ash.visible and float(r.result_title_art.material.get_shader_parameter('age'))==2.,'reduced motion keeps a static opaque title')
		r.reduced_motion=false;settle_result(r);await shot('game-defeat-'+str(dims.y));r.elapsed=1.5;r.presentation_skipped=false;r.update_reveal();await shot('game-defeat-smoke-'+str(dims.y))
	for number in range(1,5):
		app.model.state[C.CLEARS_KEY]={};app.model.state["hunt_cleared"]=0
		app.hunt_stage=C.route_id(number);app.show_screen('hunt');await frames(2)
		var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.rules.outcome='loss';h.show_result();await frames(2)
		var r=h.power_result
		ck(r.first_story_attempt and r.title_group.get_node_or_null('ResultParticipants')==null,'first story defeat shortcuts hidden '+str(number))
		ck(r.find_child('*Gacha*',true,false)==null,'no undefined gacha shortcut '+str(number))
	FileAccess.open(OUT+'/geometry.json',FileAccess.WRITE).store_string(JSON.stringify(geometry))
	print('VICTORY484 RESULT ',checks,' checks ',failures,' failures')
	app.queue_free();await frames(3);quit(int(failures>0))
