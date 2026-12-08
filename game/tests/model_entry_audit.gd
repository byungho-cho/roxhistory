extends SceneTree
var app
var checks:=0
var failures:=0
func check(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1
	print("MODEL452 ","PASS " if ok else "FAIL ",label)
const Out="E:/RoxHistory/Renders/Cleanup452"
const Models=preload("res://scripts/hunt_model_selection.gd")
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
func _initialize():run.call_deferred()
func tap(control):
	var point:Vector2=control.get_global_transform_with_canvas()*(control.size*.5)
	for pressed in [true,false]:
		var event=InputEventScreenTouch.new();event.position=point;event.pressed=pressed;root.push_input(event,true)
func dump(h,label):
	var result=[]
	for i in 3:
		for mesh in h.hunters[i].pivot.find_children("*","MeshInstance3D",true,false):
			if mesh.is_visible_in_tree() and mesh.layers!=0:
				result.append({"hero":i,"path":str(mesh.get_path()),"name":str(mesh.name),"layers":mesh.layers})
	print("MODEL_ENTRY ",label," legacy=",Models.legacy," meshes=",JSON.stringify(result))
	print("MODEL_ENTRY viewer=",h.prep_han_view," adapter=",h.prep_han_view.v3_adapter if h.prep_han_view!=null else null)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(Out+"/"+label+".png")
func run():
	if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
	DirAccess.make_dir_recursive_absolute(Out)
	app=load("res://scenes/game.tscn").instantiate();root.add_child(app)
	await process_frame
	app.application_active=true;app.model.start_new({},true)
	app.model.state[Catalog.INTRO_SEEN_KEY]=true
	app.model.state[Catalog.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true}
	app.model.state["hunt_party_selection"]=["han","uram","saebom"]
	await app.enter_game();await process_frame
	for legacy in [false,true,false]:
		app.hunt_stage=Catalog.route_id(1);app.show_screen("hunt_select");await process_frame
		var selection=app.stage.get_node("HuntStageSelection")
		selection.finish_entry(true)
		if Models.legacy!=legacy:tap(selection.legacy_model_button)
		check(Models.legacy==legacy,"real toggle state "+str(legacy))
		tap(selection.prepare_button)
		for frame in 900:
			await process_frame
			if app.screen=="hunt" and not app.hunt_preparing:break
		if app.screen!="hunt":print("MODEL_ENTRY failed actual entry");quit(1);return
		var h=app.hunt
		for frame in 120:await process_frame
		check((h.prep_han_view.v3_adapter!=null)==not legacy,"preparation actual Han selection "+str(legacy))
		await dump(h,"real-"+str(legacy)+"-"+str(Engine.get_process_frames()))
		h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3;h.start_combat()
		for frame in 400:
			h._process(1./60.)
			if is_instance_valid(h.chapter_story_battle):break
		var battle=h.chapter_story_battle
		check(is_instance_valid(battle),"actual battle starts after real toggle")
		if not is_instance_valid(battle):continue
		check((battle.story_han_view.v3_adapter!=null)==not legacy,"battle actual Han selection "+str(legacy))
		for mesh in battle.units[2].actor.preview.pivot.find_children("*","MeshInstance3D",true,false):
			if mesh.mesh!=null and mesh.is_visible_in_tree() and mesh.layers!=0:
				check("sling" not in String(mesh.name).to_lower() and "large stone" not in String(mesh.name).to_lower(),"Saebom never displays retired sling "+str(mesh.name))
		for frame in 240:
			h._process(1./60.)
			if frame%30==0:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(Out+"/battle-"+str(legacy)+"-"+str(Engine.get_process_frames())+".png")
	print("MODEL452 RESULT ",checks," checks ",failures," failures")
	quit(int(failures>0))
