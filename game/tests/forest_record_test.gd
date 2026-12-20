extends SceneTree

var failures := 0
var profile := OS.get_environment("ROX_PREVIEW_QA")

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1

func tap(point: Vector2) -> void:
	for down in [true,false]:
		var e := InputEventScreenTouch.new()
		e.position=point
		e.pressed=down
		root.push_input(e,true)

func hold_card(c) -> void:
	var point: Vector2 = c.canvas.get_global_transform_with_canvas() * c.RECORD_CARD.get_center()
	for down in [true,false]:
		var e := InputEventScreenTouch.new()
		e.position=point
		e.pressed=down
		root.push_input(e,true)
		if down:
			var until: int = Time.get_ticks_msec() + c.RECORD_HOLD_MS + 150
			while Time.get_ticks_msec() < until: await process_frame
		await process_frame

func snap(label: String) -> void:
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(profile+"/"+label+".png")

func run() -> void:
	if profile.is_empty() or OS.get_environment("APPDATA")!=profile or DirAccess.dir_exists_absolute("user://progress-main-reset-v339"):
		quit(90)
		return
	var app=load("res://scenes/game.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.model.start_new({},true)
	app.application_active=true
	app.settings.set_value("app","reduce_motion",true)
	app.show_screen("relic_codex")
	var c=app.relic_codex
	c._open_study_book(0)
	check(c._chapter_available(1) and not c._unlocked(1),"2 preview only")
	var before: Dictionary = app.model.state.duplicate(true)
	for index in [1,2,3]:
		c._swipe_book(1)
		check(c.chapter==index and not c._can_play(),"preview "+str(index+1))
		c._play_record()
		check(not c.player and not c._chapter_available(index,1),"no playback or relic unlock")
		await snap("chapter"+str(index+1))
		await hold_card(c)
		check(c._unlocked(index) and not c.player,"unlock without play")
		c._play_record()
		check(c.player!=null and c.chapter_record.cues[0].id.begins_with("ch%d-"%(index+1)),"correct preview video")
		await create_timer(.25).timeout
		c._close_record()
		await process_frame
		await hold_card(c)
		check(not c._unlocked(index) and not c.player,"relock without play")
	app.remove_meta(&"record_preview_locks")
	c._swipe_book(1)
	check(c.chapter==3,"act boundary")
	c._swipe_book(-1)
	c._swipe_book(-1)
	c._swipe_book(-1)
	check(c.chapter==0 and before==app.model.state,"preview returns without progress")
	app.model.state.hunt_cleared=6
	check(app.forest_entry_unlocked(),"legacy clear")
	app.model.state.hunt_cleared=0
	app.model.state.hunt_ch1_completed={"ch1-10":true}
	app.model.state.hunt_ch1_intro_seen=true
	check(app.model.commit(app.model.state.duplicate(true)),"prior save")
	c._change_chapter(1)
	check(c.chapter==1 and c.find_child("ForestRegistered",true,false)!=null,"registered")
	c._play_record()
	await snap("registered")
	check(not c.player,"no early replay")
	app.show_screen("hunt_select")
	for i in 5: await process_frame
	var s=app.stage.get_node("HuntStageSelection")
	s.finish_entry(true)
	s.open_chapter_preview()
	var p=s.get_node("ChapterPreview")
	await process_frame
	p._process(5.)
	await process_frame
	var point:Vector2=p.replay.get_global_rect().get_center()
	for full in [false,true,true]:
		if full:tap(point)
		await process_frame
		var f=p.get_node_or_null("ForestFilm")
		check(f!=null,"first automatic viewing or replay button")
		if f==null: quit(1); return
		for i in 6: await process_frame
		var r=f.playback
		check(r.stems.size()==3 and r.cues.size()==27,"audio & subtitles")
		r.toggle_user_pause()
		check(f.video.paused,"pause")
		r.toggle_user_pause()
		if not full:
			app.go_back()
			check(app.modal,"close dialog")
			await create_timer(.2).timeout
			await snap("skip")
			f.finish(false)
			check(not app.model.state.has("forest_record_completed"),"skip")
		else:
			if not app.model.state.get("forest_record_completed",false) and "--full-film" in OS.get_cmdline_user_args():
				var seen := {}
				while is_instance_valid(f) and not f.closing:
					seen[r.caption_index]=true
					await process_frame
				check(seen.size()==r.cues.size()+1,"full playback")
				check(is_instance_valid(app.record_credits),"historical credits before reward")
				await create_timer(6.8).timeout
				check(app.modal,"first reward popup")
				if app.modal: app.close_modal()
				await process_frame
				continue
			r.seek_replay(11.)
			await snap("view")
			r.seek_replay(r.cues[-1].voice_start + .5)
			await process_frame
			check(r.caption_index==r.cues.size()-1 and r.cues[-1].id=="ch2-08","Han")
			r.seek_replay(r.duration() - .35)
			await create_timer(6.8).timeout
			if "--full-film" in OS.get_cmdline_user_args(): check(not app.modal,"no duplicate popup")
			check(app.model.state.get("forest_record_completed",false),"end")
			check(app.model.state.get("ores",{}).get("universal",0)==20,"reward")
			if app.modal: app.close_modal()
		await process_frame
		check(app.screen=="hunt_select" and p.chapter==1 and not p.has_node("ForestFilm"),"return")
	app.model.state=app.model.store.load_game()
	app.show_screen("relic_codex")
	c=app.relic_codex
	c._open_study_book(0)
	c._change_chapter(1)
	check(c.find_child("RelicReplayForest",true,false)!=null,"replay after reload")
	await snap("watched")
	c._play_record()
	for i in 6: await process_frame
	check(c.player!=null and c.chapter_record.cues[-1].id=="ch2-08","correct replay")
	c._close_record()
	c._change_chapter(0)
	c._play_record()
	check(c.player!=null and c.chapter_record.cues[-1].id=="ch1-26","original")
	c._close_record()
	c._change_chapter(3)
	c._play_record()
	check(not c.player and c.chapter==3,"no chapter one fallback after unlock")
	app.queue_free()
	for i in 10: await process_frame
	print("DONE failures ",failures)
	quit(1 if failures else 0)
