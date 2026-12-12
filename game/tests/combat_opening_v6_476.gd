extends SceneTree
const Opening := preload("res://scripts/combat_opening_00119/controller.gd")
const Catalog := preload("res://scripts/hunt_chapter_one_catalog.gd")
const Policy := preload("res://scripts/hunt_formation_policy.gd")
const OUT := "D:/workspace/roxhistory/build/qa-stone476"
var app
var checks := 0
var failures := 0

func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	checks+=1;print('OPENING476 ','PASS ' if ok else 'FAIL ',label)
	if not ok:failures+=1
func shot(file:String):
	await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+'/'+file+'.png')
func step_to(h, age:float):
	while is_instance_valid(h.stone_opening) and h.stone_opening.age<age-.000001:
		h._process(minf(1./120.,age-h.stone_opening.age))
func run():
	if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
	create_timer(180.).timeout.connect(func():quit(99))
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	for dims in [Vector2i(1280,720),Vector2i(1280,966)]:
		root.size=dims
		for first in [true,false]:
			app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await process_frame
			app.application_active=true;app.hunt_background_suppressed=true;app.model.start_new({},true)
			app.model.state[Catalog.INTRO_SEEN_KEY]=true
			var clears:={}
			if not first:
				for key in Catalog.STAGE_KEYS:clears[key]=true
			app.model.state[Catalog.CLEARS_KEY]=clears
			app.model.state[Policy.SAVE_KEY]=['han'] if first else ['han','uram','saebom']
			await app.enter_game();await physics_frame;await physics_frame
			app.hunt_stage=Catalog.route_id(1 if first else 8);app.show_screen('hunt');await process_frame
			var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3
			h.pan=Vector2.ZERO if first else Vector2(45,-12);h.update_camera(0.)
			var muted: bool = first and dims.y==966
			if muted:app.settings.set_value('app','sound',false)
			var transform:Transform2D=h.battlefield.get_transform()
			var placements=h.assigned_cells.duplicate()
			var feet=h.hunters.map(func(actor):return actor.position)
			h.start_combat()
			var opening=h.stone_opening
			ck(is_instance_valid(opening) and opening.age==0. and opening.boxes.age==0. and opening.vfx.age==0.,'VS and domino share exact start '+str(dims)+' first='+str(first))
			ck(opening.boxes.rows.size()==12 and not h.placement_grid.visible,'twelve animated cells replace native grid')
			ck(h.branch_video.title_pages.is_empty(),'retired fire-title atlases are not loaded')
			var original=opening.get_instance_id();h.start_combat();h.start_combat()
			ck(h.stone_opening.get_instance_id()==original,'repeated start cannot create a second opening')
			if '--cancel' in OS.get_cmdline_user_args():
				await step_to(h,.20)
				var refs=[weakref(opening),weakref(opening.boxes)]
				for voice in opening.voices:refs.append(weakref(voice))
				app.queue_free();app=null;h=null;opening=null
				for frame in 8:await process_frame
				for ref in refs:ck(ref.get_ref()==null,'cancel before impact releases node and pending SFX owner')
				continue
			await step_to(h,.20)
			ck(h.battle_recenter_age>0. and h.zoom==1.,'camera return advances during dismissal')
			ck(h.hunters.map(func(actor):return actor.position)==feet,'placement animation never moves actors')
			var box_snapshot=opening.boxes.snapshot()
			ck(box_snapshot.cells.any(func(cell):return cell.alpha<1.) and box_snapshot.cells.any(func(cell):return cell.alpha==1.),'front-to-back domino has staggered opacity')
			ck(opening.boxes.selected_cell==placements[h.selected_hunter],'selected fill follows the same captured cell')
			ck(opening.impact_count==0 and not h.running,'no impact or battle before authored event')
			if not first:await shot('opening-020-'+str(dims.y))
			await step_to(h,.43)
			ck(opening.impact_count==1 and opening.audible_impacts==(0 if muted else 1),'impact at .42 respects master sound preference')
			ck(opening.voices[0].volume_db==-6. and opening.voices[0].pitch_scale==1. and opening.voices[1].volume_db==-13. and opening.voices[1].pitch_scale==.75,'approved weight/contact mix and pitch retained')
			if not first:await shot('opening-043-'+str(dims.y))
			var paused_age:float=opening.age
			app.application_active=false;h._process(3.)
			ck(opening.age==paused_age and opening.voices.all(func(voice):return not voice.playing or voice.stream_paused),'app suspension freezes clock and pauses any unfinished sounds')
			app.application_active=true
			app.settings.set_value('app','sound',true)
			await step_to(h,.99)
			ck(not h.running and not is_instance_valid(h.chapter_story_battle),'backend is not started before 1 second')
			ck(h.battle_recenter_age>=h.VS_RECENTER_SECONDS and h.battlefield.scale.is_equal_approx(h.prepared_neutral_scale),'default combat zoom restored before commit')
			var primed=h.staged_squad
			if not first:
				ck(is_instance_valid(primed) and not primed.visible and primed.process_mode==Node.PROCESS_MODE_DISABLED and not primed.units.is_empty() and primed.elapsed==0.,'hidden actors ready without gameplay before handoff')
			var recentered:Transform2D=h.battlefield.get_transform()
			await step_to(h,1.01)
			if not first:
				ck(primed==h.chapter_story_battle and primed.visible and primed.units.size()==primed.ally_slots+primed.story_encounter.prey.size(),'handoff uses one staged squad and one roster')
			ck(h.running and opening.committed and not h.preparation.visible and not opening.boxes.visible,'one-second callback dismisses UI and initializes native battle')
			ck(h.assigned_cells==placements,'chosen deployment is not overwritten')
			ck(h.manual_combat_clock==0. and (not is_instance_valid(h.chapter_story_battle) or h.chapter_story_battle.elapsed==0.),'simulation time does not include the opening')
			ck(h.battlefield.get_transform().is_equal_approx(recentered),'battle commit preserves recentered camera transform')
			await step_to(h,1.5)
			ck(h.manual_combat_clock==0. and (not is_instance_valid(h.chapter_story_battle) or h.chapter_story_battle.elapsed==0.),'timer and movement remain held while large VS exits')
			ck(opening.impact_count==1 and opening.audible_impacts==(0 if muted else 1),'impact cannot replay after suspension or unmute')
			await step_to(h,1.92)
			ck(h.manual_combat_clock<.00001 and (not is_instance_valid(h.chapter_story_battle) or h.chapter_story_battle.elapsed<.00001),'no retroactive battle time at resume boundary')
			await step_to(h,2.119)
			ck(opening.impact_count==1 and not h.battle_vs_art.visible,'opening owns VS until final handoff')
			var probe=weakref(opening);var boxes_probe=weakref(opening.boxes);opening=null
			h._process(.01);await process_frame;await process_frame
			ck(probe.get_ref()==null and boxes_probe.get_ref()==null and not is_instance_valid(h.stone_opening),'opening visual/audio and world-space domino nodes released after handoff')
			ck(h.battle_vs_art.visible and h.battle_vs_art.modulate.a==1.,'actual header VS restored at full opacity')
			var timer=h.battle_countdown
			ck(timer.get_theme_font('font') is FontVariation and timer.get_theme_font('font').variation_opentype.get(0x77676874)==900.,'countdown explicitly uses Black 900')
			ck(timer.get_theme_constant('outline_size')==1 and timer.modulate.a==1.,'countdown has 1px outline and full opacity')
			ck(h.battle_vs_art.texture==Opening.FINAL_VS,'live header uses approved final stone crop')
			var others=[h.power_header.modulate,h.battle_countdown.modulate,h.auto_button.modulate,h.battle_settings_button.modulate]
			h.stone_vs_fade_age=5.;h._step_stone_opening(0.)
			ck(is_equal_approx(h.battle_vs_art.modulate.a,.875),'VS is 87.5 percent after 5 seconds')
			h.stone_vs_fade_age=10.;h._step_stone_opening(0.)
			ck(is_equal_approx(h.battle_vs_art.modulate.a,.75),'VS settles at 75 percent')
			h.stone_vs_fade_age=30.;h._step_stone_opening(0.)
			ck(is_equal_approx(h.battle_vs_art.modulate.a,.75),'VS remains at 75 percent')
			ck(others==[h.power_header.modulate,h.battle_countdown.modulate,h.auto_button.modulate,h.battle_settings_button.modulate],'VS fade does not propagate to other HUD')
			var label_rect=timer.get_global_rect()
			for text in ['00:50','00:40','00:09']:
				timer.text=text
				ck(timer.get_global_rect()==label_rect,'fixed centered countdown rectangle '+text)
			if not first:await shot('opening-finished-'+str(dims.y))
			app.queue_free();app=null
			for frame in 8:await process_frame
	print('OPENING476 RESULT ',checks,' checks ',failures,' failures')
	quit(int(failures>0))
