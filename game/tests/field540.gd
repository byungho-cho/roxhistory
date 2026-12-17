extends SceneTree
const Rules = preload("res://scripts/craft_rules.gd")
var model
var audio
var errors := 0
func check(ok, label):
	if not ok:
		push_error(label)
		errors += 1
func _initialize(): call_deferred("run")
func run():
	audio = DemoSoundscape.new()
	root.add_child(audio)
	audio.configure(true,true,true,false)
	var rev = audio.start_summon()
	for key in ["rare","page","page","ink","rare","elite"]: audio.summon_marker(rev,key)
	check(audio.events.slice(-3)==["summon_page","summon_ink","summon_rare"],"summon sequence")
	audio.stop_summon()
	audio.summon_marker(rev,"page")
	check(not audio.summon_voice.playing,"skip")
	model = GameState.new(SaveStore.new("user://qa540-"+str(Time.get_ticks_usec())))
	model.start_new({}, true)
	for id in ["video","handaxe","chopper"]: Rules.grant(model.state,id)
	var c = preload("res://scripts/craft_screen.gd").new()
	c.app = self
	c.mode = "dismantle"
	for i in 2: c.execute({"handaxe":1,"chopper":1})
	check(audio.events.count("craft_dismantle")==1,"bulk once")
	c.revision=1
	c.mode="refine"
	for qty in [6,1,1]:
		c.locked_until=0
		c.execute({"universal":qty})
	check(audio.events.count("craft_refine")==1,"refine success only")
	c.free()
	var music = audio.scene_music_players["hunt_battle"]
	var original = music.stream
	for ch in [1,2,3,4,1]:
		audio.begin_hunt_vs(ch)
		check((music.stream!=original)==(ch==4),"battle music")
		audio.release_hunt_vs()
	var w = preload("res://scripts/hunt_wildlife_audio.gd").new()
	root.add_child(w)
	w.update(true,false)
	var phases=[]
	w.played.connect(func(_i,_s,_m,p): phases.append(p))
	for ch in [2,3,4]:
		w.begin(5,"adult","skill",ch)
		check(w.tracks[5].lead.stream!=null and w.tracks[5].lead.playing,"warning playback")
		for i in 12: w.advance(5,0.2)
		w.cancel(5)
		check(not w.tracks[5].lead.playing,"warning stopped")
	check(phases==["warning","warning","warning"],"warning once")
	var view = preload("res://scripts/wildlife164/presentation.gd").new()
	root.add_child(view)
	var pivot = Node3D.new()
	root.add_child(pivot)
	view.setup(view,{"pivot":pivot,"skeleton":null},"ForestFox",0)
	for clip in view.clips:
		check(view.player.has_animation(clip) and view.player.get_animation(clip).get_track_count()>0,clip)
	for method in ["idle","walk","attack","skill","brace","settle"]:
		for i in 61: view.forest_pose(method,i/30.,i/30.,.8,1.,Vector2.ZERO,null)
	for node in [view,view.holder,pivot,w,audio]: node.queue_free()
	model=null
	for i in 12: await process_frame
	print("FIELD540 failures ",errors)
	quit(int(errors>0))
