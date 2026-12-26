extends SceneTree
class Immediate extends "res://scripts/hunt_resource_preload.gd":
	var lookups:=0
	func _cached(_path:String)->Resource:
		lookups+=1;return Resource.new()
	func _is_usable(_path:String,value:Resource)->bool:return value!=null
var failures:=0
var checks:=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	checks+=1;print("WARM466 ","PASS " if ok else "FAIL ",label)
	if not ok:failures+=1
func run():
	if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
	var app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await process_frame
	app.hunt_background_suppressed=true;app.application_active=true;app.model.start_new({},true)
	await app.enter_game()
	await physics_frame;await physics_frame;await process_frame
	app.set_process(false)
	var cache=Immediate.new();app.hunt_preloader=cache
	app.hunt_background_suppressed=false;app.hunt_background_age=0.
	app.application_active=false;app._tick_background_hunt_warm(30.)
	ck(cache.wanted.is_empty(),"no new background work while app inactive")
	app.application_active=true;app.modal=true;app._tick_background_hunt_warm(30.)
	ck(cache.wanted.is_empty(),"modal interaction does not start background preparation")
	app.modal=false;app._tick_background_hunt_warm(.39)
	ck(cache.wanted.is_empty(),"first village frame does not force hunt resources into startup")
	app._tick_background_hunt_warm(.02)
	ck(cache.wanted.has(app.HUNT_SCREEN_PATH) and cache.lookups==2,"idle village schedules the manifest and starts only two assets")
	for i in cache.wanted.size():
		if cache.held.has(app.HUNT_SCREEN_PATH):break
		await process_frame
		cache.pump()
	ck(cache.held.has(app.HUNT_SCREEN_PATH),"idle frames eventually warm the preparation screen")
	ck(not cache.wanted.has(app.HAN_DRIVER) and not cache.wanted.has("res://design_han_v14/Han-v14-Masked-HoldRight.res") and cache.optional.is_empty(),"idle village skips donor textures and effect frames")
	var calls=cache.lookups;app._tick_background_hunt_warm(100.)
	ck(cache.lookups==calls,"idle frames never duplicate an already requested warm-up")
	app.hunt_stage=0;app.show_screen("hunt_select");await process_frame
	await app.show_screen("play");await process_frame
	ck(cache.held.has(app.HUNT_SCREEN_PATH),"returning from selection to village retains the reusable resource cache")
	app._tick_background_hunt_warm(app.HUNT_RETURN_GRACE-.1)
	ck(cache.wanted.has(app.HAN_DRIVER) and not cache.wanted.has("res://design_han_v14/Han-v14-Masked-HoldRight.res") and not cache.optional.is_empty(),"quick return keeps the full preparation")
	app._tick_background_hunt_warm(.2)
	ck(not cache.wanted.has(app.HAN_DRIVER) and not cache.wanted.has("res://design_han_v14/Han-v14-Masked-HoldRight.res") and cache.held.has(app.HUNT_SCREEN_PATH) and cache.optional.is_empty(),"long village stay releases heavy resources only")
	app.warm_hunt_resources()
	ck(cache.wanted.has(app.HAN_DRIVER) and not cache.wanted.has("res://design_han_v14/Han-v14-Masked-HoldRight.res") and not cache.optional.is_empty(),"reopening restores combat and effect requests")
	app.notification(Node.NOTIFICATION_OS_MEMORY_WARNING)
	ck(cache.held.is_empty() and cache.wanted.is_empty() and app.hunt_background_suppressed,"OS memory pressure releases optional idle cache")
	app._tick_background_hunt_warm(100.)
	ck(cache.wanted.is_empty(),"memory pressure does not immediately trigger the same work again")
	cache.set_paths(PackedStringArray([app.HUNT_SCREEN_PATH]))
	ck(cache.held.has(app.HUNT_SCREEN_PATH),"explicit preparation still works after optional warm-up is suppressed")
	app.show_screen("title");await process_frame
	ck(cache.held.is_empty() and cache.wanted.is_empty(),"leaving the gameplay session releases the hunt pins")
	# Finish outstanding title callbacks before tearing down their scene.
	await create_timer(0.02).timeout
	for frame in 50:
		if process_frame.get_connections().is_empty():break
		await create_timer(0.02).timeout
	ck(process_frame.get_connections().is_empty(),"pending frame callbacks have drained before teardown")
	app.queue_free();await process_frame;await process_frame
	print("WARM466 RESULT ",checks," checks ",failures," failures")
	quit(int(failures>0))
