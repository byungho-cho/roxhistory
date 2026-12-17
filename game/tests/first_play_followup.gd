extends SceneTree
const C=preload("res://scripts/hunt_chapter_one_catalog.gd")
var app
var checks:=0
var failures:=0
var folder:String
var realtime:=false
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1;push_error("FIRSTPLAY "+label)
	print("FIRSTPLAY ","PASS " if ok else "FAIL ",label)
func frames(n:=4):
	for i in n:await process_frame
func tap(at:Vector2):
	for down in [true,false]:
		var e:=InputEventScreenTouch.new();e.index=8;e.position=at;e.pressed=down;root.push_input(e,true)
func dismiss_guides():
	for i in 16:
		if app.overlay is CharacterGuide:
			app.overlay.finish_reveal();app.overlay.advance()
		elif app.modal:app.close_modal()
		await frames(2)
func wait_for_neighbor(condition:Callable, seconds:float, label:String)->bool:
	var timeout:=create_timer(seconds)
	while not condition.call() and timeout.time_left>0.:
		await process_frame
	var ok:bool=condition.call()
	check(ok,label)
	return ok

func screenshot(name:String):
	if DisplayServer.get_name()=="headless":return
	await frames(33)
	await RenderingServer.frame_post_draw
	var directory:="user://tests/first-play-433/captures/" if OS.has_feature("android") else "user://tests/first-play-433/captures/"
	DirAccess.make_dir_recursive_absolute(directory)
	root.get_texture().get_image().save_png(directory+name+".png")
func run():
	if OS.has_feature("android"):
		if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
	elif not OS.get_user_data_dir().replace("\\","/").contains("First-Play-433"):quit(90);return
	app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await frames()
	realtime=DisplayServer.get_name()!="headless"
	app.application_active=true
	folder="user://tests/first-play-433/fresh_"+str(Time.get_ticks_usec())
	app.model=GameState.new(SaveStore.new(folder))
	app.model.changed.connect(app.update_hud)
	app.model.failed.connect(app.show_error)
	app.show_screen("title");app.opening_finished=false
	app.show_tutorial_choice();await frames()
	var buttons=app.overlay.find_children("*","Button",true,false)
	var primary:Button
	var secondary:Button
	for b in buttons:
		if b.accessibility_name=="튜토리얼 진행":primary=b
		if b.accessibility_name=="건너뛰기":secondary=b
	check(primary!=null and secondary!=null,"both tutorial routes visible")
	if primary==null or secondary==null:quit(1);return
	await screenshot("01-tutorial-choice")
	primary.pressed.emit()
	check(app.tutorial_choice_made and not app.skip_tutorial,"gold primary selects tutorial")
	app.tutorial_choice_made=false;app.show_tutorial_choice();await frames()
	for b in app.overlay.find_children("*","Button",true,false):
		if b.accessibility_name=="건너뛰기":b.pressed.emit();break
	check(app.tutorial_choice_made and app.skip_tutorial,"secondary selects skip")
	app.skip_tutorial=false
	check(app.model.start_new({},false),"fresh tutorial save")
	app.enter_game();await frames(8);await dismiss_guides()
	for pair in [["wood",0],["stone",1]]:
		var node_id:=""
		for item in app.model.nodes():
			if item.kind==pair[0]:node_id=item.id;break
		check(app.model.gather(node_id),"manual gathering "+pair[0])
		check(app.model.claim_quest_reward(pair[1]) and int(app.model.state[pair[0]])==110,"10 gathering + 100 reward = 110 "+pair[0])
	await dismiss_guides()
	app.show_character_guide("촌장집을 지어주세요","모은 목재와 석재로\n마을의 첫 촌장집을 지어주세요.")
	await frames(8)
	var guide=app.overlay
	guide.finish_reveal();guide.update_layout();await frames()
	check(guide.text_labels.all(func(t):return t.horizontal_alignment==HORIZONTAL_ALIGNMENT_CENTER),"guide title/body horizontally centered")
	check(absf(guide.text_scroll.position.y+guide.text_scroll.size.y*.5-guide.content.get_center().y)<1.0,"wrapped guide block vertically centered")
	check(guide.text_scroll.position.x+guide.text_scroll.size.x<guide.next_hint.position.x,"guide text avoids next arrow")
	await screenshot("02-centered-guide");await dismiss_guides()
	var now:=Time.get_unix_time_from_system()
	check(app.model.begin_construction("chief",DemoConfig.CHIEF_POSITION,now) and app.model.finish_constructions(now+60),"normal chief build completes at its deadline")
	check(app.model.claim_quest_reward(2),"chief tutorial reward")
	check(app.model.begin_construction("hut",Vector2(900,900),now) and app.model.finish_constructions(now+60),"normal first home build completes")
	check(app.model.ensure_family_visit(),"first resident arrives")
	await dismiss_guides()
	if not await wait_for_neighbor(func():return app.model.state.get("resident_guide_seen",false),6.,"arrival guide opened"):
		quit(1);return
	await dismiss_guides()
	if not await wait_for_neighbor(func():return app.family.bubble.is_visible_in_tree() and not app.modal,4.,"invitation visible"):
		quit(1);return
	await create_timer(1.15).timeout
	check(app.family.bubble.visible and app.family.bubble.get_global_rect().end.y<app.action_row.get_global_rect().position.y,"resident entire bubble clears bottom toolbar")
	var visible_party:=true
	for visitor in app.world.visitors:
		var rect:Rect2=app.world.get_global_transform_with_canvas()*app.world.visitor_bounds(visitor)
		visible_party=visible_party and rect.position.y>=0.0 and rect.end.y<app.action_row.get_global_rect().position.y
	check(visible_party and not app.world.visitors.is_empty(),"resident body visible above toolbar after arrival guide")
	await screenshot("03-resident-visible")
	tap(app.family.bubble.get_global_rect().get_center());await frames()
	if not await wait_for_neighbor(func():return app.family.phase=="ask" and app.family.accept.is_visible_in_tree(),2.,"bubble opens welcome panel"):
		quit(1);return
	check(app.model.resident_count()==0,"no admission before confirmation")
	await create_timer(.45).timeout
	await screenshot("03b-confirm-neighbor")
	tap(app.family.accept.get_global_rect().get_center())
	if not await wait_for_neighbor(func():return app.model.resident_count()==1,15.,"resident arrives after confirmation"):
		quit(1);return
	check("first_resident" in app.model.state.quests_done,"admission completes quest")
	var joined=GameState.new(SaveStore.new(folder))
	check(joined.resident_count()==1 and not joined.family_available(),"first resident persisted exactly once")
	await dismiss_guides()
	app.open_hunt();await frames()
	var selection=app.stage.get_node("HuntStageSelection")
	check(not selection.hint.visible or selection.entry_finished,"hint waits for entrance")
	selection.finish_entry(true);await frames(10)
	check(selection.hint.visible and selection.hint.copy.text.contains("꽃사슴"),"first lesson names actual opponent")
	await frames(40)
	check(selection.enemy_info!=null and selection.information_stage==app.hunt_stage,"default selection automatically displays matching information")
	var panel=selection.enemy_info.content
	var card=panel.get_node("EnemyCard0")
	var labels=panel.find_children("*","Label",true,false)
	check(card.get_meta("entry").count==1 and labels.any(func(l):return l.text=="꽃사슴") and labels.any(func(l):return l.text=="적 1마리") and not labels.any(func(l):return l.text.contains("×1")),"first stage shows one flower deer without a redundant quantity chip")
	await screenshot("04-default-enemy")
	for cycle in 2:
		selection.open_rules();await frames(10)
		var rule=app.overlay.find_child("HuntRule3",true,false)
		check(rule!=null and rule.get_parsed_text().contains("1-10") and rule.get_parsed_text().contains("최종 보스") and rule.get_content_height()<=rule.size.y+1.0,"rules final sentence fits on open "+str(cycle))
		await screenshot("05-complete-rules");app.close_modal();await frames()
	app.prepare_selected_hunt()
	var deadline:=Time.get_ticks_msec()+60000
	while Time.get_ticks_msec()<deadline and not (app.screen=="hunt" and app.hunt.arrival_finished):
		await process_frame
		if app.screen=="intro" and app.hunt_intro_pending and not app.intro_leaving:
			app.request_hunt_intro_skip();app.confirm_hunt_intro_skip()
	if app.screen!="hunt":check(false,"first hunt preparation opens");quit(1);return
	var h=app.hunt;h.set_process(false)
	h._process(.25)
	h.start_combat()
	var e:=InputEventScreenTouch.new();e.index=1;e.position=Vector2(430,230);e.pressed=true;h.handle_vs_skip(e);e.pressed=false;h.handle_vs_skip(e)
	var hint=h.get_node("FirstCombatGuide")
	check(h.prep_ally_count==1 and h.rules.first_hunt,"actual first fight is Han 1v1")
	var used:=false
	var tried_before_ready:=false
	var cast_times:Array[float]=[]
	var basic_start := -1.0
	var clips := {}
	var synced := false
	for frame in 3500:
		h._process(1.0/60.0);hint._process(1.0/60.0)
		if h.running and h._solo_r7() and is_finite(h.han_hunt_basic_at) and basic_start!=h.han_hunt_basic_at:
			if basic_start<0.:
				check(h.han_hunt_basic_at-h.han_entry_draw_at<=.2,"first melee attack has no legacy draw wait")
			elif clips.size()==1:
				var cues=h.solo_blade.edge.stats
				synced=cues.first==1 and cues.second==1
			basic_start=h.han_hunt_basic_at
			clips[h.battle_han_view.v3_adapter.player.assigned_animation]=true
		if h.running and is_instance_valid(hint.watched) and hint.watched.badge_button.disabled and not tried_before_ready:
			tap(hint.watched.badge_button.get_global_rect().get_center())
			check(not app.model.state.get("first_combat_controls_learned",false) and hint.visible and hint.copy.text.contains("자동"),"early touch cannot consume the lesson before a real skill")
			tried_before_ready=true
		if h.running and is_instance_valid(hint.watched) and not hint.watched.badge_button.disabled:
			if not used:
				check(hint.visible and hint.copy.text.contains("파란 스킬") and hint.panel.highlight and hint.panel.heading.text.contains("일섬"),"live first fight highlights the actual blue 2SP skill button")
				await screenshot("06-first-combat-guide")
			var before_sp:float=hint.charge()
			tap(hint.watched.badge_button.get_global_rect().get_center())
			if hint.charge()<before_sp-1.99:cast_times.append(h.manual_combat_clock)
			if not used:
				used=bool(app.model.state.get("first_combat_controls_learned",false))
				check(used,"real lower-circle touch spends SP and saves learned receipt")
		if h.result_shown:break
		if realtime or frame%30==0:await process_frame
	check(synced and clips.has("HanBasicA") and clips.has("HanBasicB"),"first hunt uses both campaign attacks and both sword cues")
	print("FIRSTPLAY fight running=",h.running," result=",h.result_shown," outcome=",h.rules.outcome," HP=",h.rules.hunter_hp,"/",h.rules.deer_hp," clock=",h.manual_combat_clock)
	print("FIRSTPLAY 1-1 actual skill clocks ",cast_times)
	check(h.result_shown and h.rules.outcome=="win" and used,"Lv1 first hunt wins with real skill; no stat edits")
	check(bool(app.chapter_one_story_completions().get(C.STAGE_KEYS[0],false)) and app.hunt_stage_is_unlocked(C.route_id(2)),"victory unlocks stage 2")
	check(int(app.model.state.get("meat",0))>0,"victory reward received")
	await screenshot("07-victory")
	var before:Dictionary=app.model.state.duplicate(true)
	var reloaded=GameState.new(SaveStore.new(folder))
	print("FIRSTPLAY reload homes=",reloaded.state.homes," before=",before.homes," residents=",reloaded.resident_count()," meat=",reloaded.state.get("meat",0)," beforeMeat=",before.get("meat",0)," clears=",reloaded.state.get(C.CLEARS_KEY,{})," beforeClears=",before.get(C.CLEARS_KEY,{}))
	check(reloaded.state.homes==JSON.parse_string(JSON.stringify(before.homes)) and reloaded.resident_count()==1 and reloaded.state.get("meat",0)==before.get("meat",0) and reloaded.state.get(C.CLEARS_KEY,{})==before.get(C.CLEARS_KEY,{}),"restart reload retains buildings, resident, reward and unlock")
	check(reloaded.state.get("first_combat_controls_learned",false),"restart retains successful skill lesson")
	var report={"checks":checks,"failures":failures,"folder":folder,"meat":before.get("meat",0),"casts":cast_times,"clear_seconds":h.manual_combat_clock,"ally_hp":h.rules.hunter_hp,"homes":JSON.parse_string(JSON.stringify(before.homes)),"clears":before.get(C.CLEARS_KEY,{}),"device":OS.get_name(),"viewport":str(root.size),"construction_clock_advanced_in_test":true}
	var output:=FileAccess.open("user://tests/first-play-433/result.json",FileAccess.WRITE)
	output.store_string(JSON.stringify(report));output.close()
	print("FIRSTPLAY checks ",checks," failures ",failures," save ",ProjectSettings.globalize_path(folder))
	app.queue_free();await frames();quit(0 if failures==0 else 1)
