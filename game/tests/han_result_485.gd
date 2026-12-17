extends SceneTree
const OUT='D:/workspace/roxhistory/build/qa-han-result485'
const Result=preload('res://scripts/hunt_result.gd')
const C=preload('res://scripts/hunt_chapter_one_catalog.gd')
var app
var checks=0
var failures=0
var finished_at=-1.
var captures=[]
var geometry={}
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	checks+=1;print('HAN485 ','PASS ' if ok else 'FAIL ',label)
	if not ok:failures+=1
func frames(n:int):
	for i in n:
		if is_instance_valid(app):app.application_active=true
		await process_frame;await RenderingServer.frame_post_draw
func shot(label:String):
	await frames(1);root.get_texture().get_image().save_png(OUT+'/'+label+'.png')
func at(r,seconds:float):
	while r.elapsed<seconds:await frames(1)
func make_result(won:bool,reduced=false):
	app.settings.set_value('app','reduce_motion',reduced)
	var r=Result.new();r.app=app;r.won=won;r.stars=3;r.reward={'meat':20};r.first_story_attempt=true
	app.hunt.add_child(r);r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return r
func remove_result(r):r.queue_free();await frames(2)
func tap(point:Vector2):
	var e=InputEventScreenTouch.new();e.index=6;e.position=point;e.pressed=true;root.push_input(e,true);await frames(1)
	e=InputEventScreenTouch.new();e.index=6;e.position=point;root.push_input(e,true);await frames(1)
func run():
	if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
	create_timer(90.).timeout.connect(func():quit(99))
	Engine.max_fps=24;root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,720)
	var args=OS.get_cmdline_user_args();var success=args[args.find('--case')+1]=='success'
	var label='success' if success else 'failure'
	app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await frames(1)
	app.application_active=true;app.hunt_background_suppressed=true;app.model.start_new({},true);app.model.state[C.INTRO_SEEN_KEY]=true
	await app.enter_game();await frames(2)
	app.hunt_stage=C.route_id(1);app.show_screen('hunt');await frames(1)
	var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.rules.outcome='win' if success else 'loss'
	var meat_before=int(app.model.state.get('meat',0));h.show_result()
	var r=h.power_result
	var movie_start=Engine.get_frames_drawn()
	r.result_video.finished.connect(func():finished_at=r.elapsed)
	var rect=r.actor_rect;var foot=r.plate.get_global_transform()*(rect.position+Vector2(480,418)*rect.size.y/540.)
	ck(absf(foot.x-root.size.x*.31)<.5 and absf(foot.y-root.size.y*.83)<.5,'unchanged actor foot anchor and shared placement')
	ck(is_equal_approx(rect.size.x/rect.size.y,960./540.),'logical16:9 despite physical1920x540 packed video')
	ck(r.result_first.material==null and r.result_last.material==null,'RGBA stills have no blue-key material')
	ck(r.result_first.texture.resource_path.ends_with(label+'-start.png') and r.result_last.texture.resource_path.ends_with(label+'-end.png'),'new start/end references')
	ck(r.result_video.material.shader==load("res://scripts/result191/result.gdshader") and not r.result_video.loop,'191 packed alpha shader; play once')
	ck(r.result_video.stream.resource_path.ends_with('han-result-'+label+'.ogv'),'approved action stream')
	geometry={'rect':str(rect),'foot':str(foot),'body_height':300.*r.plate.scale.y*rect.size.y/540.,'movie_start_frame':movie_start}
	await shot(label+'-start')
	for t in [.75,1.5,2.2,3.2,4.4,6.3,8.3]:
		await at(r,t);await shot(label+'-'+str(t))
		captures.append({'time':r.elapsed,'stream_position':r.result_video.stream_position,'video_visible':r.result_video.visible,'end_visible':r.result_last.visible})
		if t==3.2:ck(r.result_video.is_playing() and r.result_video.visible,'new action not cut off by old three-second limit')
		if t>=4.4:ck(r.result_last.visible and not r.result_video.visible and not r.result_first.visible,'new end held with no legacy glint at '+str(t))
	ck(finished_at>=3.9 and finished_at<4.4,'real stream completion near97/24 seconds: '+str(finished_at))
	ck(int(app.model.state.get('meat',0))-meat_before==(20 if success else 0),'real result reward unchanged')
	ck(r.first_story_attempt and (success or r.title_group.get_node_or_null('ResultParticipants')==null),'first-story shortcut policy unchanged')
	geometry['movie_end_frame']=Engine.get_frames_drawn();geometry['finished_at']=finished_at;geometry['captures']=captures
	await remove_result(r)
	# Same placement under a different aspect ratio and actual darker/lighter field.
	root.size=Vector2i(1280,966);await frames(2)
	r=make_result(success,true);await frames(2)
	ck(r.result_video==null and r.result_last.visible,'reduced motion immediately uses approved end')
	ck(r.result_last.material==null,'reduced-motion jewel uses native PNG alpha')
	ck(r.result_last.texture.resource_path.ends_with(label+'-end.png'),'reduced-motion has no stale original still')
	await shot(label+'-reduced-966');await remove_result(r)
	root.size=Vector2i(1280,720);await frames(2)
	r=make_result(success);await frames(2);await tap(Vector2(900,60))
	ck(r.presentation_skipped and r.result_last.visible and not r.result_video.visible,'real touch skip holds new end')
	ck(r.result_last.texture.resource_path.ends_with(label+'-end.png'),'skip never restores the old model')
	await remove_result(r)
	r=make_result(success);await at(r,.8)
	app.application_active=false;r._process(0.)
	var paused_position:float=r.result_video.stream_position;var paused_age:float=r.elapsed
	# Keep the existing application pause path active while the scene receives frames.
	for i in 7:await process_frame
	ck(r.result_video.paused and absf(r.result_video.stream_position-paused_position)<.01 and r.elapsed==paused_age,'background pause freezes decoder and presentation')
	app.application_active=true;await frames(4)
	ck(not r.result_video.paused and r.result_video.stream_position>=paused_position,'foreground resumes same approved stream')
	ck(r.result_video.stream.resource_path.ends_with('han-result-'+label+'.ogv'),'resume has no old motion fallback')
	await remove_result(r)
	r=make_result(success);await frames(2)
	ck(not r.presentation_skipped and r.result_first.texture.resource_path.ends_with(label+'-start.png'),'screen reentry starts the new set again')
	ck(r.result_title_art.texture.resource_path.ends_with('victory-title.svg' if success else 'defeat-title.svg'),'existing result SVG retained')
	ck(r.result_actions.get_child(0).size==r.VICTORY_CTA_SIZE,'existing CTA size retained')
	if not success:ck(r.smoke.get_index()<r.result_last.get_index(),'existing smoke remains behind the new actor')
	FileAccess.open(OUT+'/'+label+'-checks.json',FileAccess.WRITE).store_string(JSON.stringify({'checks':checks,'failures':failures,'geometry':geometry}))
	print('HAN485 RESULT ',label,' ',checks,' checks ',failures,' failures')
	app.queue_free();await frames(3);quit(int(failures>0))
