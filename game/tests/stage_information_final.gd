extends SceneTree

const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
var app
var checks:=0
var failures:=0

func _initialize():run.call_deferred()
func check(ok:bool,message:String):
	checks+=1
	if not ok:failures+=1;push_error(message)
	print("STAGE_FINAL ","PASS " if ok else "FAIL ",message)
func frames(count:int):
	for frame in count:await process_frame
func selection(skipped:=false):
	app.show_screen("hunt_select")
	await frames(2)
	var view=app.stage.get_node("HuntStageSelection")
	view.set_process(false)
	if skipped:view.finish_entry(true)
	return view
func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("Stage-Information-438"):quit(90);return
	app=load("res://scenes/game.tscn").instantiate();root.add_child(app);app.set_process(false)
	await frames(2)
	app.model.start_new({},true)
	var state=app.model.state.duplicate(true)
	state[Catalog.CLEARS_KEY]={};state[Catalog.INTRO_SEEN_KEY]=true
	for key in Catalog.STAGE_KEYS:state[Catalog.CLEARS_KEY][key]=true
	app.model.commit(state);app.hunt_stage=Catalog.route_id(1)
	var original_clears=app.chapter_one_story_completions().duplicate(true)
	var view=await selection()
	check(view.enemy_info.visible and view.footer.visible and view.top_group.visible,"UI precedes entrance")
	view.finish_entry()
	check(view.enemy_info.shown_number==1,"default stage visible")
	var panel=view.enemy_info
	check(absf(panel.get_global_rect().get_center().x-view.size.x*.5)<1.,"panel centered")
	var origin=panel.position;var shell=panel.shell;var background=view.backdrop.texture
	for number in [2,3,4,8,10,1,8]:
		view.choose(Catalog.route_id(number))
		check(view.enemy_info==panel and panel.position==origin and panel.shell==shell,"selection keeps common box fixed "+str(number))
		check(view.stage_appearances[app.hunt_stage].selection==1.,"stone selection immediate "+str(number))
	await frames(20)
	check(panel.shown_number==8 and panel.content.has_node("Count_normal") and not panel.content.has_node("Count_strong"),"last rapid selection uses actual stage8 normal3")
	check(panel.content.find_children("EnemyCard*","Panel",true,false).all(func(card):return card.modulate.a==1.),"latest cards finish without stale fading content")
	check(panel.modulate.a==1. and view.backdrop.texture==background,"no panel or background fade")
	view.info_button.pressed.emit()
	view._process(.125)
	check(panel.visible and panel.modulate.a==1. and is_equal_approx(panel.reveal_material.get_shader_parameter("reveal"),.5),"transition masks the composite without fading individual children")
	view.info_button.pressed.emit()
	view._process(.125)
	check(panel.visible and panel.reveal_material.get_shader_parameter("reveal")==1.,"fast reverse cancels hide")
	view.info_button.pressed.emit()
	view._process(.25)
	check(not panel.visible and view.eye_icon.texture==view.EYE_CLOSED and view.footer.visible,"closed eye hides only information")
	view.choose(Catalog.route_id(8))
	check(not panel.visible,"same stage keeps hidden state")
	view.set_information_loading(true)
	view.set_information_loading(false)
	check(not panel.visible,"cancelled loading preserves hidden state")
	view.draw_page()
	check(not view.enemy_info.visible and view.eye_icon.texture==view.EYE_CLOSED,"resize preserves hidden state")
	view.choose(Catalog.route_id(7))
	view._process(.25)
	check(view.enemy_info.visible and view.enemy_info.shown_number==7 and view.eye_icon.texture==view.EYE_OPEN,"another stage reveals its information")
	view.choose(Catalog.route_id(8))
	view.info_button.pressed.emit()
	view._process(.25)
	view=await selection(true)
	check(view.enemy_info.visible and not view.info_hidden,"new entry restores panel")
	view=await selection(true)
	check(view.enemy_info!=null and view.enemy_info.shown_number==8,"skip automatically reveals current stage")
	view=await selection(true)
	view.choose(Catalog.route_id(10));await frames(18)
	check(view.enemy_info.shown_number==10,"selection after skip replaces default")
	view=await selection(true)
	app.show_screen("title");await frames(40)
	check(not is_instance_valid(view),"leaving frees the selection screen")
	check(app.chapter_one_story_completions()==original_clears,"UI changes do not mutate encounter completion data")
	print("STAGE_FINAL checks ",checks," failures ",failures)
	app.hunt_preloader.finish_pending()
	quit(0 if failures==0 else 1)
