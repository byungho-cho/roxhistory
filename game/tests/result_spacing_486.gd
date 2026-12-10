extends SceneTree
const OUT='D:/workspace/roxhistory/build/qa-levelup486'
const R=preload('res://scripts/hunt_result.gd')
var app
var checks=0
var failures=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	checks+=1;print('RESULT486 ','PASS ' if ok else 'FAIL ',label)
	if not ok:failures+=1
func frames(n:int):
	for i in n:await process_frame;await RenderingServer.frame_post_draw
func run():
	if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
	create_timer(120.).timeout.connect(func():quit(99))
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await frames(1)
	app.application_active=true;app.hunt_background_suppressed=true;app.model.start_new({},true);await app.enter_game();await physics_frame;await physics_frame
	app.model.state['hunt_ch1_completed']={'ch1-01':true,'ch1-02':true,'ch1-03':true,'ch1-04':true}
	app.hunt_stage=1;app.show_screen('hunt');await frames(1)
	var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.canvas.hide()
	var strings=['마을로','다시 준비','전장 선택','이어서 하기','전력을 정비하고 다시 도전하세요.','캐릭터 레벨업','한결 우람 새봄 가희 바우','1-2. 초원','진행 보상 · 다음 전장 해금']
	for text in strings:
		var missing=''
		for c in text:
			if c!=' ' and not R.RESULT_SERIF.has_char(c.unicode_at(0)):missing+=c
		ck(missing=='','single700 font covers '+text+' missing='+missing)
	for dims in [Vector2i(1280,720),Vector2i(1280,966),Vector2i(1445,1089)]:
		root.size=dims;await frames(3)
		for mode in ['win2','win3','loss-first','loss-replay']:
			h.result_shown=true;h.rules.outcome='win'
			var r=R.new();r.app=app;r.won=mode.begins_with('win');r.stars=2 if mode=='win2' else 3;r.reward={'meat':30 if mode=='win2' else 20};r.first_story_attempt=mode=='loss-first';r.progression_advanced=mode=='win2'
			r.participants.assign([{'id':'han','name':'한결','dead':true},{'id':'uram','name':'우람','dead':false},{'id':'saebom','name':'새봄','dead':true}])
			h.add_child(r);r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);await frames(2)
			r.set_process(false);r.elapsed=5.;r.update_reveal();r.result_video.stop();r.finish_actor_motion();await frames(2)
			var label=mode+'-'+str(dims.y)
			ck(r.stage_label.position.y+r.stage_label.size.y<=r.result_title_art.position.y-4.,label+' stage/title safe gap')
			for button in r.result_actions.get_children():ck(button.get_theme_font('font')==R.RESULT_SERIF,label+' CTA has one exact family/weight')
			if r.won:
				var chip:Control=r.reward_group.get_node('RewardChip')
				ck(r.progress_note.get_global_rect().position.y-chip.get_global_rect().end.y>=8.,label+' reward/notice clear gap')
				ck(r.progress_note.get_global_rect().end.y<=r.result_actions.get_global_rect().position.y-8.,label+' notice/buttons do not overlap')
				var bottom=0.
				for star in r.star_labels:bottom=maxf(bottom,star.get_global_rect().end.y)
				ck(chip.get_global_rect().position.y-bottom>=7.,label+' stars/reward safe gap')
			else:
				var message:Label=r.title_group.get_node('DefeatMessage')
				ck(message.get_theme_font('font')==R.RESULT_SERIF,label+' defeat body exact font')
				var row=r.title_group.get_node_or_null('ResultParticipants')
				if row:
					var bottom:float=row.get_global_transform().origin.y+114.*row.get_global_transform().get_scale().y
					ck(bottom<=r.result_actions.get_global_transform().origin.y-7.,label+' participant names/buttons safe gap')
			root.get_texture().get_image().save_png(OUT+'/result-'+label+'.png')
			r.queue_free();await frames(2)
	print('RESULT486 RESULT ',checks,' checks ',failures,' failures')
	if failures==0:
		if not app.save_and_quit_windows():quit(8)
	else:app.queue_free();await process_frame;quit(1)
