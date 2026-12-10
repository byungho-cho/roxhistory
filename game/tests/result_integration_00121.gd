extends SceneTree
const Result=preload("res://scripts/hunt_result.gd")
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
const OUT="D:/workspace/roxhistory/build/qa-result479"
var app
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	checks+=1;print('RESULT121 ','PASS ' if ok else 'FAIL ',label)
	if not ok:failures+=1
func shot(label:String):
	await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+'/'+label+'.png')
func wait_preparation():
	var deadline:=Time.get_ticks_msec()+15000
	while app.hunt_preparing and Time.get_ticks_msec()<deadline:await process_frame
func run():
	if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
	create_timer(240.).timeout.connect(func():quit(99))
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	for dims in [Vector2i(1280,720),Vector2i(1280,966)]:
		root.size=dims
		app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await process_frame
		app.application_active=true;app.hunt_background_suppressed=true
		ck(app.model.start_new({},true),'fresh isolated QA profile')
		app.model.state[Catalog.INTRO_SEEN_KEY]=true
		var clears:={}
		for key in Catalog.STAGE_KEYS:clears[key]=true
		app.model.state[Catalog.CLEARS_KEY]=clears
		app.model.state['hunt_ch1_recruited']=['gahui','bau']
		await app.enter_game();await physics_frame;await physics_frame
		app.hunt_stage=Catalog.route_id(1);app.show_screen('hunt');await process_frame
		var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.canvas.hide()
		var reference_title:=Rect2();var reference_actions:=Rect2()
		for variant in ['win','loss','loss1','loss2','first','last']:
			app.hunt_stage=Catalog.route_id(10 if variant=='last' else 1)
			h.result_shown=true;h.rules.outcome='win' if variant in ['win','last'] else 'loss'
			var r=Result.new();r.app=app;r.won=variant in ['win','last'];r.stars=3;r.reward={'meat':20}
			r.first_story_attempt=variant=='first'
			r.participants.assign([{'id':'han','name':'한결','dead':true},{'id':'uram','name':'우람','dead':false},{'id':'gahui','name':'가희','dead':true}])
			if variant=='loss1':r.participants.assign([{'id':'saebom','name':'새봄','dead':false}])
			if variant=='loss2':r.participants.assign([{'id':'bau','name':'바우','dead':false},{'id':'han','name':'한결','dead':true}])
			h.add_child(r);h.power_result=r;r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);await process_frame
			r.set_process(false)
			if not r.won:ck(r.result_title.modulate.a==1. and r.title_group.get_node('DefeatMessage').modulate.a==0.,'defeat title visible before delayed body')
			r.elapsed=3.5;r.update_reveal()
			if is_instance_valid(r.result_video):r.result_video.stop();r.finish_actor_motion()
			ck(r.result_title.text==('승리' if r.won else '패배'),'only final result title vocabulary '+variant)
			ck(r.stage_caption()==('1-10. 초원' if variant=='last' else '1-1. 초원'),'real stage number '+variant)
			if variant=='win':reference_title=r.result_title.get_global_rect();reference_actions=r.result_actions.get_global_rect()
			# Victory/defeat glyph widths differ; the approved common contract is their center axis.
			ck(r.result_title.get_global_rect().get_center().is_equal_approx(reference_title.get_center()),'common title center '+variant)
			ck(r.result_actions.get_global_rect().position==reference_actions.position,'common CTA anchor '+variant)
			ck(r.result_actions.get_child(0).size==r.result_actions.get_child(1).size,'equal CTA sizes '+variant)
			ck(r.bonus.z_index==4000 and r.plate.get_index()==0,'fireworks topmost inside existing presentation')
			ck(r.find_child('ResultFailureHint',true,false)==null,'unimplemented recruitment never exposed')
			var rows=r.title_group.get_node_or_null('ResultParticipants')
			if variant in ['loss1','loss2']:ck(rows.get_child_count()==r.participants.size(),'participant count '+variant)
			if variant in ['loss1','loss2']:
				r.open_level_up(str(r.participants[0].id));await process_frame
				ck(r.level_panel.selected==HeroGrowth.HEROES.find(str(r.participants[0].id)),'additional participant level-up target '+variant)
				app.go_back();await process_frame
			if variant=='loss':
				ck(rows!=null and rows.get_child_count()==3,'only supplied participants shown')
				ck(r.smoke.get_index()<r.result_last.get_index(),'approved smoke behind fallback actor')
				ck(r.smoke.frame_index==35 and r.smoke.texture.atlas.get_size()==Vector2(1408,1295),'approved 54-frame atlas sampled once')
				var elapsed:float=r.elapsed;var before=app.model.state.duplicate(true)
				r.open_level_up('gahui');await process_frame
				ck(r.level_panel.selected==3,'actual Gahui level-up target')
				app.go_back();await process_frame
				ck(r.level_panel==null and r.elapsed>=elapsed and r.elapsed<elapsed+.25,'Android Back resumes existing result clock without resetting')
				ck(app.model.state==before,'level-up return never reapplies reward or starts battle')
				for id in ['han','uram']:
					r.open_level_up(id);await process_frame
					ck(r.level_panel.selected==HeroGrowth.HEROES.find(id),'additional participant level-up target '+id)
					app.go_back();await process_frame
			if variant=='first':ck(rows==null,'first story hides result shortcuts')
			if variant=='last':ck(not r.result_actions.get_child(1).visible,'no next stage CTA when none exists')
			await shot(variant+'-'+str(dims.y))
			if not r.won:
				r.reduced_motion=true;r.update_reveal();ck(r.smoke.frame_index==16,'reduced motion uses static approved frame')
				r.reduced_motion=false
				r.skip_presentation();ck(not r.smoke.visible and not r.is_processing(),'skip clears dynamic presentation')
			r.queue_free();h.power_result=null;await process_frame
		# Validate the real result factory snapshots story state before rewards.
		for number in range(1,5):
			app.model.state[Catalog.CLEARS_KEY]={}
			app.hunt_stage=Catalog.route_id(number);app.show_screen('hunt');await process_frame
			h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration)
			h.rules.outcome='loss';h.show_result();await process_frame
			ck(h.power_result.first_story_attempt,'first story factory '+str(number))
			ck(h.power_result.title_group.get_node_or_null('ResultParticipants')==null,'first story actual shortcut lock '+str(number))
		app.model.state[Catalog.CLEARS_KEY]={}
		app.hunt_stage=Catalog.route_id(1);app.show_screen('hunt');await process_frame
		h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration)
		var meat_before:int=app.model.state.get('meat',0)
		h.rules.outcome='win';h.show_result();await process_frame
		var actual=h.power_result
		ck(int(app.model.state.get('meat',0))-meat_before==int(actual.reward.get('meat',0)) and actual.reward.get('meat',0)>0,'first win awards actual existing payout once')
		var rewarded:int=app.model.state.get('meat',0)
		h.show_result();ck(app.model.state.get('meat',0)==rewarded,'duplicate result entry cannot award twice')
		ck(actual.result_actions.get_child(1).visible,'first clear exposes actual next-stage CTA')
		actual.skip_presentation();actual.result_actions.get_child(1).pressed.emit();await wait_preparation();await process_frame
		ck(app.hunt_stage==Catalog.route_id(2) and is_instance_valid(app.hunt) and not app.hunt.running,'next CTA reaches next preparation without auto battle')
		ck(app.model.state.get('meat',0)==rewarded,'next CTA does not award twice')
		app.hunt_stage=Catalog.route_id(1);app.show_screen('hunt');await process_frame
		h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration)
		h.rules.outcome='loss';h.show_result();await process_frame
		ck(not h.power_result.first_story_attempt and h.power_result.title_group.get_node_or_null('ResultParticipants')!=null,'same cleared stage replay is not first story')
		h.power_result.skip_presentation();h.power_result.result_actions.get_child(1).pressed.emit();await wait_preparation();await process_frame
		ck(app.hunt_stage==Catalog.route_id(1) and is_instance_valid(app.hunt) and not app.hunt.running and not app.hunt.result_shown,'retry CTA reaches same preparation')
		ck(app.model.state.get('meat',0)==rewarded,'retry CTA does not create rewards')
		app.queue_free();await process_frame;await process_frame
	print('RESULT121 RESULT ',checks,' checks ',failures,' failures')
	quit(int(failures>0))
