extends SceneTree
const OUT="D:/workspace/roxhistory/build/qa-han497/construction"
var app
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	checks+=1;print("CONSTRUCTION497 ","PASS " if ok else "FAIL ",label)
	if not ok:failures+=1
func frames(n:int=3):
	for i in n:
		if is_instance_valid(app):app.application_active=true
		await process_frame;await physics_frame;await RenderingServer.frame_post_draw
func seconds(value:float):
	var end=Time.get_ticks_msec()+int(value*1000)
	while Time.get_ticks_msec()<end:await frames(1)
func tap(at:Vector2):
	for pressed in [true,false]:
		var e:=InputEventScreenTouch.new();e.index=5;e.position=at;e.pressed=pressed;root.push_input(e,true);await frames(1)
func shot(id:String):await frames(2);root.get_texture().get_image().save_png(OUT+"/"+id+".png")
func free_at(kind:String)->Vector2:
	for y in range(600,1350,90):
		for x in range(800,1850,100):
			var at:=Vector2(x,y)
			if app.model.placement_requirement(kind,at).is_empty() and app.world.placement_requirement(kind,at).is_empty():return at
	return Vector2.INF
func preview(at:Vector2):
	app.build_kind="chief";app.choosing_plot=true;app.build_preview.select_position(at,"chief")
	app.world.player.zoom_at(Vector2(app.w,app.h)*.5,1.,at);await frames(5)
func run():
	if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
	create_timer(180).timeout.connect(func():quit(99))
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,720)
	app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await frames()
	app.test_mode=true;app.hunt_background_suppressed=true
	app.model=GameState.new(SaveStore.new("user://construction497_%d"%Time.get_ticks_usec()));app.model.start_new();app.model.changed.connect(app.update_hud)
	app.model.state.tutorial_skipped=true;app.model.state.guided_intro=false;app.model.state.resident_guide_seen=true;app.model.state.pending_family_count=0
	app.model.state.wood=2000;app.model.state.stone=2000
	await app.enter_game();await frames(10);app.world.player.set_physics_process(false)
	var at:=free_at("chief");ck(at.is_finite(),"valid building position available");await preview(at)
	var cost=app.build_preview.cost_display
	var quote:Dictionary=app.model.building_cost("chief",1)
	ck(cost.amounts[0].text==str(quote.wood) and cost.amounts[1].text==str(quote.stone),"actual model costs, no hardcoded example")
	ck(cost.visible and cost.scale==Vector2.ONE,"confirmation screen-space root")
	ck(cost.cancel_button.art_feedback.get_node("Icon").texture.resource_path.ends_with("confirm-cancel.png"),"final supplied cancel PNG")
	ck(cost.confirm_button.art_feedback.get_node("Icon").texture.resource_path.ends_with("confirm-ok.png"),"final supplied confirm PNG")
	ck(cost.icons[0].position.y>cost.icons[1].position.y and cost.confirm_button.position.y>cost.cancel_button.position.y,"gentle curved row")
	ck(not cost.cancel_button.get_global_rect().intersects(cost.confirm_button.get_global_rect()),"separate X/check hit targets")
	var icon_size:Vector2=cost.icons[0].get_global_rect().size;var hit_size:Vector2=cost.confirm_button.get_global_rect().size
	for dimensions in [Vector2i(1280,720),Vector2i(1280,966),Vector2i(1600,720)]:
		root.size=dimensions;await frames(5)
		await preview(at);cost=app.build_preview.cost_display
		for zoom in [.65,1.,1.5]:
			app.world.player.zoom_at(Vector2(app.w,app.h)*.5,zoom,at);await frames(5)
			ck(cost.visible and cost.icons[0].get_global_rect().size.is_equal_approx(icon_size),"cost icon fixed at "+str(dimensions)+" zoom"+str(zoom))
			ck(cost.confirm_button.get_global_rect().size.is_equal_approx(hit_size),"confirmation target fixed")
			ck(Rect2(Vector2.ZERO,Vector2(dimensions)).encloses(Rect2(cost.position,cost.screen_extent)),"confirmation group inside viewport")
		await shot("confirm-"+str(dimensions.x)+"-"+str(dimensions.y))
	root.size=Vector2i(1280,720);await frames(5);await preview(at);cost=app.build_preview.cost_display
	app.world.player.zoom_at(Vector2(640,150),1.,at);await frames(5)
	ck(cost.visible and Rect2(app.safe,Vector2(app.w,app.h)-app.safe*2).encloses(Rect2(cost.position,cost.screen_extent)),"top edge confirmation group stays safe")
	await shot("confirm-top-edge");await preview(at)
	var normal_point:int=cost.amounts[0].get_theme_font_size("font_size")
	var state:Dictionary=app.model.state.duplicate(true);state.wood=int(quote.wood)-3;app.model.commit(state);await frames()
	var before:Dictionary=app.model.state.duplicate(true);await tap(cost.confirm_button.get_global_rect().get_center());await frames()
	ck(app.model.construction_jobs().is_empty() and app.model.state.wood==before.wood,"shortage does not spend or start")
	ck("나무" in app.toast_label.text and "바위" not in app.toast_label.text,"Only missing wood gets gathering guidance")
	ck(cost.resource_groups.size()==2 and cost.amounts[0].text=="%d/%d"%[int(quote.wood)-3,int(quote.wood)] and cost.flashed,"owned/required without badge; grouped confirmation feedback")
	ck(cost.find_children("*","Panel",true,false).is_empty(),"no shortage badges or red rings")
	var wood_group=cost.resource_groups[0];var stone_group=cost.resource_groups[1]
	cost.flash_shortage();var held_confirm=cost.confirm_button.global_position
	cost.shake_tweens[0].pause();cost.shake_tweens[0].custom_step(.035)
	ck(absf(wood_group.position.x)>.1 and stone_group.position==Vector2.ZERO,"only deficient resource group moves")
	ck(cost.icons[0].get_parent()==wood_group and cost.amounts[0].get_parent()==wood_group and wood_group.get_node("amount-dim").get_parent()==wood_group,"icon count and count dim share shake")
	ck(cost.confirm_button.global_position==held_confirm,"check target never shakes")
	cost.stop_shakes();ck(cost.amounts[0].get_theme_font_size("font_size")==normal_point,"shortage preserves normal font size")
	ck(is_equal_approx(cost.amounts[0].get_global_rect().get_center().x,cost.icons[0].get_global_rect().get_center().x),"amount centered on supplied resource disc")
	await shot("shortage")
	state=app.model.state.duplicate(true);state.stone=int(quote.stone)-2;app.model.commit(state);await frames()
	await tap(cost.confirm_button.get_global_rect().get_center());cost.flash_shortage()
	for motion in cost.shake_tweens:motion.pause();motion.custom_step(.035)
	ck(absf(cost.resource_groups[0].position.x)>.1 and absf(cost.resource_groups[1].position.x)>.1,"both deficient groups shake together")
	ck("나무" in app.toast_label.text and "바위" in app.toast_label.text,"Both missing resources get guidance")
	ck(app.model.construction_jobs().is_empty() and app.model.state.wood==int(quote.wood)-3 and app.model.state.stone==int(quote.stone)-2,"multiple shortages cannot spend or start")
	cost.stop_shakes();await shot("multiple-shortage")
	await tap(cost.cancel_button.get_global_rect().get_center());ck(not app.build_preview.active() and app.model.state.wood==before.wood,"pre-build cancellation spends nothing")
	state=app.model.state.duplicate(true);state.wood=2000;state.stone=2000;app.model.commit(state);await preview(at)
	app.build_preview.select_position(Vector2(-100,-100),"chief");await frames()
	ck(app.build_preview.confirm_button.disabled and not app.build_preview.block_reason().is_empty(),"invalid terrain retains separate reason")
	app.confirm_build_preview();ck(app.model.construction_jobs().is_empty() and app.model.state.wood==2000,"invalid terrain cannot consume")
	await preview(at);await tap(cost.confirm_button.get_global_rect().get_center());await frames(5)
	ck(app.model.construction_jobs().size()==1 and app.model.state.wood==2000-int(quote.wood),"valid tap starts once with actual cost")
	var job:Dictionary=app.model.construction_jobs()[0];var uid:=str(job.uid);var flow=app.building_workflow;flow.update_constructions();await frames()
	var progress=flow.construction_progress[uid]
	ck(progress.visible and progress.cancel_button.get_global_rect().size.is_equal_approx(Vector2(44,44)),"progress fixed44px cancel")
	ck(progress.fill.position.y>progress.timer.position.y+progress.timer.size.y and progress.fill.size.y>8.,"timber groove below left-aligned count")
	ck(progress.timer.horizontal_alignment==HORIZONTAL_ALIGNMENT_LEFT and is_equal_approx(progress.timer.position.x,progress.fill.position.x),"count and first timber share left edge")
	ck(progress.timber_tiles.size()==10 and progress.get_node("IntegratedStone").texture.resource_path.ends_with("construction-hud-final-00130/progress-stone.png"),"final integrated stone and ten timber units")
	progress.update_timber(.2,0.);progress.hammer_age=1.;progress.update_timber(.3,0.)
	ck(progress.hammer.visible and progress.timber_count==3,"only new timber starts a hammer strike")
	var strike_x:float=progress.hammer.position.x
	progress.update_timber(.7,0.);ck(progress.hammer.position.x>strike_x and progress.timber_count==7,"multi-slot jump strikes latest tile only")
	progress.update_timber(.7,.3);ck(not progress.hammer.visible,"hammer finishes without idle looping")
	progress.timber_count=-1;progress.update_timber(.8,0.);ck(not progress.hammer.visible and progress.timber_count==8,"resume restores current fill without backlog")
	progress.update_timber(1.,0.);ck(not progress.hammer.visible,"completion never waits for hammer")
	progress.timber_count=-1;progress.process_build_hud(0.)
	app.application_active=false;progress.process_build_hud(0.)
	ck(not progress.visible and progress.timber_count==-1 and not progress.hammer.visible,"app background clears strike without changing job")
	app.application_active=true;progress.process_build_hud(0.)
	ck(progress.visible and not progress.hammer.visible and not flow.construction_job(uid).is_empty(),"app return resumes saved construction without old strikes")
	await shot("progress-resume")
	var time_text:String=progress.timer.text;var fill_width:float=progress.fill.size.x;await seconds(1.1)
	ck(progress.timer.text!=time_text and progress.fill.size.x>fill_width,"real countdown and live progress")
	var timer_size:Vector2=progress.timer.get_global_rect().size
	for zoom in [.65,1.,1.5]:
		app.world.player.zoom_at(Vector2(app.w,app.h)*.5,zoom,at);await frames(5)
		ck(progress.timer.get_global_rect().size.is_equal_approx(timer_size) and progress.cancel_button.get_global_rect().size.is_equal_approx(Vector2(44,44)),"timer/bar/cancel do not scale with zoom")
	await shot("progress")
	await tap(progress.cancel_button.get_global_rect().get_center());ck(app.modal,"in-progress X opens existing confirmation")
	app.close_modal();ck(not flow.construction_job(uid).is_empty(),"cancel dialog dismissal keeps job")
	flow.request_cancel_construction(uid);ck(flow.confirm_cancel(uid,false),"confirmed in-progress cancellation")
	var refund:=BuildingRules.cancellation_refund(job.cost)
	ck(app.model.state.wood==2000-int(quote.wood)+int(refund.wood),"existing90-percent refund")
	ck(not flow.confirm_cancel(uid,false),"no duplicate refund");await frames()
	ck(not flow.construction_progress.has(uid),"cancelled progress removed")
	await shot("cancelled")
	ck(app.model.begin_construction("chief",at),"completion fixture begins")
	app.model.finish_constructions(Time.get_unix_time_from_system()+100);await frames(6)
	ck(app.model.chief_level()==1 and app.model.construction_jobs().is_empty(),"completion transitions to real building")
	await shot("completed")
	app.building_workflow.pending_growth_notice=""
	if app.modal:app.close_modal()
	var menu=app.building_menu;var sprite=app.world.building_sprite("chief")
	ck(menu.show_at(sprite.get_global_transform_with_canvas()*Vector2.ZERO),"upgrade/demolition open at actual building")
	var upgrade_rect:Rect2=menu.upgrade_button.get_global_rect();var demolish_rect:Rect2=menu.demolish_button.get_global_rect()
	var clip:=DirAccess.make_dir_recursive_absolute(OUT+"/entrance");ck(clip==OK,"motion capture folder")
	var timeline:Array=[]
	menu.play_entrance()
	menu.entrance.pause() # Capture the real tween at60Hz, excluding PNG write time.
	for frame in 25:
		if menu.entrance.is_valid():menu.entrance.custom_step(1./60.)
		await frames(1);timeline.append(frame/60.);root.get_texture().get_image().save_png(OUT+"/entrance/%03d.png"%frame)
	var clip_file:=FileAccess.open(OUT+"/entrance/timestamps.json",FileAccess.WRITE);clip_file.store_string(JSON.stringify(timeline));clip_file.close()
	await seconds(.30)
	ck(menu.upgrade_button.get_global_rect().is_equal_approx(upgrade_rect) and menu.demolish_button.get_global_rect().is_equal_approx(demolish_rect),"entrance never moves/resizes touch targets")
	ck(not menu.upgrade_button.art_feedback.has_node("ObsidianLayers"),"superseded nameplate not duplicated behind integrated art")
	ck(menu.upgrade_button.art_feedback.get_node("ActionIcon").modulate.a==1. and menu.upgrade_button.art_feedback.get_node("LabelLayers").modulate.a==1.,"layer sequence completed within0.25 seconds")
	ck(menu.demolish_button.disabled and not menu.demolish_button.hint_text.is_empty(),"chief demolition remains blocked")
	for zoom in [.65,1.,1.5]:
		app.world.player.zoom_at(Vector2(app.w,app.h)*.5,zoom,at);await frames(5)
		ck(menu.upgrade_button.get_global_rect().size.is_equal_approx(upgrade_rect.size),"action icon/hit target fixed")
		ck(Rect2(Vector2.ZERO,Vector2(app.w,app.h)).encloses(Rect2(menu.position,menu.size)),"action layers kept in safe viewport")
	ck(menu.z_index>app.toast_panel.z_index,"actions above toast layer")
	ck(menu.get_index()==menu.get_parent().get_child_count()-1,"actions front GUI sibling order")
	ck(menu.upgrade_button.art_feedback.get_node("ActionIcon").texture.resource_path.ends_with("upgrade-on.png"),"gold ON asset")
	ck(menu.demolish_button.art_feedback.get_node("ActionIcon").texture.resource_path.ends_with("demolish-off.png") and is_equal_approx(menu.demolish_button.modulate.a,.8),"obsidian OFF alpha applied exactly once")
	ck(menu.demolish_button.art_feedback.modulate==Color.WHITE,"no secondary disabled tint")
	var original_disabled=menu.upgrade_button.disabled
	menu.upgrade_button.disabled=true;ConstructionHudArt.refresh_action(menu.upgrade_button);await frames()
	ck(menu.upgrade_button.art_feedback.get_node("ActionIcon").texture.resource_path.ends_with("upgrade-off.png") and is_equal_approx(menu.upgrade_button.modulate.a,.8),"upgrade OFF uses supplied asset without baked fade")
	menu.upgrade_button.disabled=original_disabled;ConstructionHudArt.refresh_action(menu.upgrade_button)
	for combo in [[false,false],[true,true],[false,true],[true,false]]:
		menu.upgrade_button.disabled=combo[0];menu.demolish_button.disabled=combo[1]
		ConstructionHudArt.refresh_action(menu.upgrade_button);ConstructionHudArt.refresh_action(menu.demolish_button)
		await frames(2)
		for control in [menu.upgrade_button,menu.demolish_button]:
			var kind:String=control.get_meta("action_kind")
			ck(control.art_feedback.get_node("LabelLayers").z_index>control.art_feedback.get_node("ActionIcon").z_index,"editable label above integrated nameplate")
			ck(control.art_feedback.get_node("ActionIcon").texture.resource_path.ends_with("construction-hud-final-00130/"+kind+("-off.png" if control.disabled else "-on.png")),"matrix uses independently supplied state")
			if control.disabled:
				await tap(control.get_global_rect().get_center());ck(not app.modal,"OFF input cannot execute action")
		await shot("actions-"+str(int(combo[0]))+str(int(combo[1])))
	menu.state_dirty=true;menu.refresh_actions()
	var overlap={"tapped":0}
	var bubble=app.button(app.resident_panel,"resident",func():overlap.tapped+=1)
	bubble.position=app.resident_panel.get_global_transform_with_canvas().affine_inverse()*menu.upgrade_button.get_global_rect().position
	bubble.size=menu.upgrade_button.get_global_rect().size
	await frames();await tap(menu.upgrade_button.get_global_rect().get_center())
	ck(app.modal and overlap.tapped==0,"overlapping resident-panel button cannot intercept action")
	app.close_modal();bubble.queue_free();await frames()
	await shot("actions")
	var count:int=menu.get_child_count();menu.close()
	for i in 3:
		menu.show_at(sprite.get_global_transform_with_canvas()*Vector2.ZERO);await frames(1);menu.close()
	ck(menu.get_child_count()==count,"rapid reselect does not duplicate buttons")
	state=app.model.state.duplicate(true);state.chief_level=2;app.model.commit(state);await frames(4)
	flow.pending_growth_notice=""
	if app.modal:app.close_modal()
	var hut_at:=free_at("hut");ck(hut_at.is_finite() and app.model.begin_construction("hut",hut_at),"second building starts normally")
	flow.update_constructions();await frames(3)
	ck(flow.construction_progress.size()==1,"new job has one independent progress HUD")
	var first_uid:String=app.model.construction_jobs()[0].uid
	var other_at:=free_at("hut");ck(other_at.is_finite() and app.model.begin_construction("hut",other_at),"parallel building job starts")
	flow.update_constructions();await frames(3)
	ck(flow.construction_progress.size()==2,"parallel jobs retain separate HUDs")
	var other_uid:String=app.model.construction_jobs()[1].uid
	app.world.player.zoom_at(Vector2(640,360),1.,other_at);await frames(3)
	flow.pending_growth_notice=""
	if app.modal:app.close_modal()
	await frames(2)
	await tap(flow.construction_progress[other_uid].cancel_button.get_global_rect().get_center())
	ck(app.modal and flow.cancellation_confirmation==flow.cancellation_token(other_uid,false) and flow.construction_job(first_uid).size()>0,"neighbor X targets its own job")
	ck(flow.confirm_cancel(other_uid,false) and not flow.construction_job(first_uid).is_empty(),"cancel one job leaves neighbor intact")
	app.model.finish_constructions(Time.get_unix_time_from_system()+100);await frames(6)
	if app.modal:app.close_modal()
	var key:String=app.model.home_key(0);var hut=app.world.building_sprite(key)
	app.world.player.zoom_at(Vector2(640,360),1.,hut_at);await frames(3)
	ck(menu.show_at(hut.get_global_transform_with_canvas()*Vector2.ZERO),"hut action menu opens")
	await seconds(.25);ck(not menu.demolish_button.disabled,"eligible hut demolish active")
	ck(menu.demolish_button.art_feedback.get_node("ActionIcon").texture.resource_path.ends_with("demolish-on.png") and is_equal_approx(menu.demolish_button.modulate.a,1.),"eligible demolition ruby ON full opacity")
	await tap(menu.demolish_button.get_global_rect().get_center());ck(app.modal and app.demolition_key==key,"native demolish tap opens existing dialog")
	var old_resources:Dictionary=app.model.state.duplicate(true);app.close_modal();ck(app.model.state.wood==old_resources.wood and app.model.built_count()==1,"dismiss demolition retains building/resources")
	menu.show_at(hut.get_global_transform_with_canvas()*Vector2.ZERO);await seconds(.25)
	await tap(menu.upgrade_button.get_global_rect().get_center());ck(app.modal,"native upgrade tap opens existing flow")
	app.close_modal();menu.close()
	menu.close();await frames();app.construction_menu();await frames()
	ck(app.build_side.visible,"existing lower construction menu retained")
	if app.modal:app.close_modal()
	flow.show_upgrade_confirmation("chief",app.model.building_cost("chief",app.model.chief_level()+1),func()->bool:return false)
	await frames(6)
	var panel=flow.confirmation_overlay.find_children("*","PanelContainer",true,false)[0]
	ck(panel.shared_shell is AtlasTexture,"upgrade-only cropped parchment")
	ck(panel.shared_shell.region.position.x>0 and panel.shared_shell.region.position.y>0,"external double gold border excluded")
	await shot("upgrade-no-gold")
	app.close_modal();app.show_modal("unrelated", "",[]);await frames()
	panel=app.overlay.find_children("*","PanelContainer",true,false)[0]
	ck(not panel.shared_shell is AtlasTexture,"unrelated popup shell unchanged")
	app.close_modal()
	print("CONSTRUCTION497 RESULT ",checks," checks ",failures," failures")
	app.show_screen("title");await frames(40);app.queue_free();await frames(20);quit(int(failures>0))

