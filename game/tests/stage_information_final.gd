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
	check(view.enemy_info==null,"entrance starts without information")
	view.elapsed=view.FOOTER_ENTRY+.01;view.update_groups()
	check(view.footer.visible and is_equal_approx(view.information_wait,.5),"schedule starts when footer first appears")
	view.advance_information(.30);view.finish_entry()
	check(is_equal_approx(view.information_wait,.20),"finishing entrance does not restart the half-second delay")
	view.advance_information(.19)
	check(view.enemy_info==null,"information does not arrive before deadline")
	view.advance_information(.02);await frames(18)
	check(view.enemy_info!=null and view.enemy_info.shown_number==1,"default stage arrives without an extra click")
	var panel=view.enemy_info
	var rules=view.top_group.get_node("HuntSelectionRules")
	check(is_equal_approx(panel.position.x+panel.size.x,rules.position.x+rules.size.x),"fixed panel right edge matches Rules")
	var origin=panel.position;var shell=panel.shell;var background=view.backdrop.texture
	for number in [2,3,4,8,10,1,8]:
		view.choose(Catalog.route_id(number))
		check(view.enemy_info==panel and panel.position==origin and panel.shell==shell,"selection keeps common box fixed "+str(number))
		check(view.stage_appearances[app.hunt_stage].selection==1.,"stone selection immediate "+str(number))
	await frames(20)
	check(panel.shown_number==8 and panel.content.has_node("Count_normal") and not panel.content.has_node("Count_strong"),"last rapid selection uses actual stage8 normal3")
	check(panel.content.find_children("EnemyCard*","Panel",true,false).all(func(card):return card.modulate.a==1.),"latest cards finish without stale fading content")
	check(panel.modulate.a==1. and view.backdrop.texture==background,"no panel or background fade")
	view=await selection(true)
	check(view.enemy_info==null,"skip starts the same delay")
	view.advance_information(.49);check(view.enemy_info==null,"skip still waits half a second")
	view.advance_information(.02);await frames(18)
	check(view.enemy_info!=null and view.enemy_info.shown_number==8,"skip automatically reveals current stage")
	view=await selection(true)
	view.choose(Catalog.route_id(10));view.advance_information(.51);await frames(18)
	check(view.enemy_info.shown_number==10,"selection during entry delay replaces pending default")
	view=await selection(true)
	app.show_screen("title");await frames(40)
	check(not is_instance_valid(view),"leaving cancels pending entry with its screen")
	check(app.chapter_one_story_completions()==original_clears,"UI changes do not mutate encounter completion data")
	print("STAGE_FINAL checks ",checks," failures ",failures)
	app.hunt_preloader.finish_pending()
	quit(0 if failures==0 else 1)
