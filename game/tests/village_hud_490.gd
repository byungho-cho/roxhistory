extends SceneTree
const OUT="D:/workspace/roxhistory/build/qa-village490"
var app
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func ck(ok:bool,text:String):
	checks+=1;print("VILLAGE490 ","PASS " if ok else "FAIL ",text)
	if not ok:failures+=1
func frames(n:int=3):
	for i in n:
		if is_instance_valid(app):app.application_active=true
		await process_frame;await physics_frame;await RenderingServer.frame_post_draw
func tap(at:Vector2):
	for down in [true,false]:
		var event:=InputEventScreenTouch.new();event.position=at;event.index=0;event.pressed=down;root.push_input(event,true)
		await process_frame
func shot(id:String):
	await frames(2);root.get_texture().get_image().save_png(OUT+"/"+id+".png")
func run():
	if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
	create_timer(180).timeout.connect(func():quit(99))
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await frames()
	app.test_mode=true;app.hunt_background_suppressed=true
	app.quest_preview_enabled=true
	app.model=GameState.new(SaveStore.new("user://village490_%d"%Time.get_ticks_usec()))
	app.model.start_new();app.model.changed.connect(app.update_hud)
	app.model.state.tutorial_skipped=true;app.model.state.guided_intro=false;app.model.state.resident_guide_seen=true;app.model.state.pending_family_count=0
	await app.enter_game();await frames(10)
	for dims in [Vector2i(1280,720),Vector2i(1280,966),Vector2i(1600,720)]:
		root.size=dims;await frames(8)
		if app.screen!="play":app.show_screen("play");await frames(8)
		var k:=VillageHudArt.factor(app)
		var q=app.quest_hud
		ck(app.chrome.portrait==VillageHudArt.PORTRAIT,"B profile uses approved transparent portrait")
		app.model.state.hero_growth={}
		ck(app.chrome.profile_values().xp==0.,"fresh XP is actual zero, not example ratio")
		app.model.state.hero_growth={"han":{"level":2,"xp":10}}
		ck(app.chrome.profile_values().level==2 and is_equal_approx(app.chrome.profile_values().xp,.5),"profile reflects Han level and XP")
		app.model.state.hero_growth={}
		ck(q.emblem.texture==DemoArt.play_icon("scroll"),"quest uses unframed scroll")
		ck(q.position.y>VillageHudArt.inset(app).y+76*k,"profile/quest gap")
		ck(app.chrome.resource_rail_rect().end.x<app.chrome.settings_rect().position.x,"resource rail avoids gear")
		ck(app.chrome.minimap_hit_rect().end.x<=app.w-VillageHudArt.inset(app).x+.1,"GPS right edge uses shared inset")
		ck(app.map_toggle.icon==VillageHudArt.MAP and app.stage.get_node("SettingsButton").icon==VillageHudArt.SETTINGS,"new map and stone gear keep buttons")
		ck(app.chrome.location_marker_texture==VillageHudArt.POINTER,"live pointer uses approved art")
		ck(app.VILLAGE_ACTIONS.map(func(item):return item[0])==["도감","사냥","제작","영웅","가방","건설"],"craft replaces gather between hunt and heroes")
		await tap(app.craft_button.get_global_rect().get_center());await frames(3)
		ck(is_instance_valid(app.craft_menu),"craft tap opens submenu")
		if is_instance_valid(app.craft_menu):
			ck(is_equal_approx(app.craft_menu.scale.x,k*1.3*.8),"compact craft menu")
			ck(is_equal_approx(app.craft_menu.get_global_rect().get_center().x,app.craft_button.get_global_rect().get_center().x),"submenu centered on craft")
			for key in ["Dismantle","Refine","EquipmentEnhancement"]:
				var entry=app.craft_menu.get_node(key)
				var caption=entry.get_node("Caption")
				ck(absf(caption.get_rect().get_center().y-77.)<1. and entry.size.y>=caption.get_rect().end.y,"caption centered on dark face and inside hit area "+key)
			await create_timer(.3).timeout
			await shot("craft-"+str(dims.x)+"-"+str(dims.y))
			await tap(app.craft_button.get_global_rect().get_center());await frames(3)
			ck(not is_instance_valid(app.craft_menu),"second craft tap closes submenu")
			await tap(app.craft_button.get_global_rect().get_center());await frames(2)
			var shade=app.craft_menu.get_node("CraftShade")
			ck(shade.get_global_rect().has_point(Vector2(app.w,app.h)*.5) and shade.mouse_filter==Control.MOUSE_FILTER_IGNORE,"craft shade covers village without blocking buttons")
			var hero_at=app.world.player.position
			await tap(Vector2(app.w*.45,app.h*.45));await frames(4)
			ck(app.world.player.position.distance_to(hero_at)<.1 and not app.building_menu.visible,"dismissal does not move Han or select a building")
			ck(not is_instance_valid(app.craft_menu),"outside tap closes craft menu")
			await tap(app.craft_button.get_global_rect().get_center());await frames(2)
			await tap(app.action_row.get_node("InventoryButton").get_global_rect().get_center());await frames(3)
			ck(not is_instance_valid(app.craft_menu) and app.modal and app.overlay.has_node("BagPanel"),"one tap opens bag and closes craft menu")
			app.close_modal();await frames(3)
		for i in app.VILLAGE_ACTIONS.size():
			var b=app.action_row.get_child(i)
			if i>0:
				var prior=app.action_row.get_child(i-1)
				ck(is_equal_approx(b.position.x-prior.position.x,83.*k*1.3),"compact right menu pitch "+str(i))
			ck(b.get_node("ActionVisual").pedestal.texture==VillageHudArt.PLINTH,"shared main plinth "+str(i))
			ck(b.get_global_rect().end.x<=app.menu_toggle.get_global_rect().position.x+.1,"menu hit avoids toggle "+str(i))
		ck(app.stage.get_node("JournalButton/EntryIcon").texture==VillageHudArt.MISSION,"mission single document")
		ck(app.stage.get_node("QuestRewardEntry/EntryIcon").texture==VillageHudArt.REWARD,"reward pouch")
		ck(is_equal_approx(app.menu_toggle.size.y,78*k*1.3),"scaled toggle height")
		ck(app.menu_toggle.size.is_equal_approx(Vector2(48,78)*k*1.3),"stone target scales in both axes")
		ck(app.menu_toggle.get_global_rect().end.x<=app.w-VillageHudArt.inset(app).x+.1,"stone right edge honors shared inset")
		await shot("base-"+str(dims.x)+"-"+str(dims.y))
		app.toggle_menu();await create_timer(.4).timeout;await frames()
		ck(not app.menu_expanded and not app.action_row.get_child(0).visible,"collapse finishes and disables hidden menu")
		await shot("collapsed-"+str(dims.y))
		for i in 7:
			app.toggle_menu();await create_timer(.025).timeout
		await create_timer(.4).timeout;await frames()
		ck(app.menu_expanded and not app.menu_animating and app.action_row.get_child(0).visible,"rapid retarget settles expanded")
		ck(app.menu_toggle.get_node("ToggleVisual").expanded==app.menu_expanded,"arrow follows state")
		q.sample_ids.assign([3,4,5]);q.reward_sample=true;app.quest_expanded=true;q.refresh(true)
		ck(q.badge.visible and q.badge.get_node("Count").text=="모두받기(3)","actual pending count")
		ck(q.rows.size()==3,"three pending rows")
		await shot("rewards3-"+str(dims.y))
		var grain:int=app.model.state.grain
		await tap(q.rows[3].get_node("Award").get_global_rect().get_center());await create_timer(.35).timeout
		ck(q.pending().size()==2 and app.model.state.grain==grain,"single preview claim uses existing safe preview")
		await tap(q.badge.get_global_rect().get_center());await create_timer(.35).timeout
		ck(q.pending().is_empty() and not q.badge.visible,"all claim clears3to0 badge")
		q.hide_sample()
		q.sample_ids.assign([3,4,5,6,7]);q.reward_sample=true;q.refresh(true)
		QuestRewards.open(app);await frames(3)
		var five=app.overlay.get_node("QuestRewardPanel")
		ck(five.get_node("QuestRewardList").size.y==385,"five reward rows fit final viewport")
		ck(five.get_node("ClaimAllQuestRewards/ClaimAllCaption").text=="모두받기(5)","separate five reward example uses actual count")
		await shot("popup-five-"+str(dims.y));app.close_modal();await frames(3);q.hide_sample()
		# Real save-backed3 rewards are paid exactly once through the same popup.
		app.model.state.quests_done=FirstQuests.IDS.slice(0,6);app.model.state.quests_claimed=FirstQuests.IDS.slice(0,3)
		app.update_hud();QuestRewards.open(app);await frames(3)
		var popup=app.overlay.get_node("QuestRewardPanel")
		var all=popup.get_node("ClaimAllQuestRewards")
		ck(all.get_node("ClaimAllCaption").text=="모두받기(3)","popup live3 count")
		await shot("popup-"+str(dims.y))
		grain=app.model.state.grain;await tap(all.get_global_rect().get_center());await frames(3)
		ck(app.model.state.grain==grain+150 and FirstQuests.pending(app.model.state).is_empty(),"real all claim credits exactly150")
		all.pressed.emit();ck(app.model.state.grain==grain+150,"repeat cannot double pay")
		app.close_modal();await frames(3)
		var journal=app.stage.get_node("JournalButton")
		await tap(journal.global_position+Vector2(37.5,64)*k);await frames(3)
		ck(app.modal,"mission name taps existing journal")
		app.close_modal();await frames(3)
		var reward=app.stage.get_node("QuestRewardEntry")
		await tap(reward.global_position+Vector2(37.5,64)*k);await frames(3)
		ck(app.modal and app.overlay.has_node("QuestRewardPanel"),"reward name taps existing popup")
		app.close_modal();await frames(3)
		await tap(Vector2((journal.get_global_rect().end.x+reward.global_position.x)*.5,journal.get_global_rect().get_center().y));await frames(2)
		ck(not app.modal,"adjacent shortcut gap does not trigger either button")
		app.model.state.chief_level=1;app.model.state.hq_can_be_absent=false
		app.construction_menu();await create_timer(.4).timeout;await frames()
		ck(app.build_side.visible and not app.menu_toggle.visible and not app.action_row.get_child(0).visible,"construction retains dedicated controls")
		await shot("construction-"+str(dims.y))
		app.build_side.hide();app.apply_menu_state();await frames()
		ck(app.menu_toggle.visible and app.action_row.get_child(0).visible,"construction exit restores main menu")
	# Exercise the real touch path, not just pressed.emit() or mouse clicks.
	for route in [["Dismantle","dismantle"],["Refine","refine"],["EquipmentEnhancement","forge"]]:
		await tap(app.craft_button.get_global_rect().get_center());await frames(3)
		var entry=app.craft_menu.get_node(route[0])
		await tap(entry.get_node("Caption").get_global_rect().get_center());await frames(3)
		ck(app.screen==route[1],"touch opens "+route[1])
		if app.screen!=route[1]:break
		app.go_back();await frames(8)
		ck(app.screen=="play","back from "+route[1])
	print("VILLAGE490 RESULT ",checks," checks ",failures," failures")
	app.show_screen("title");await frames(3);app.queue_free();await frames(3);quit(1 if failures else 0)
