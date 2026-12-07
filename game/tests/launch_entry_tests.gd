extends SceneTree
var entry
var early_movie_id:=0
var checks:=0
var failures:=0
func check(ok:bool,label:String):
 checks+=1
 if not ok:failures+=1;push_error(label)
 print("LAUNCH438 ","PASS " if ok else "FAIL ",label)
func _initialize():run.call_deferred()
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 var started=Time.get_ticks_usec()
 var packed=load("res://scenes/main.tscn")
 print("ENTRY_LOAD_MS ",(Time.get_ticks_usec()-started)/1000.)
 check(not ResourceLoader.has_cached("res://scripts/deer_hunt_screen.gd"),"entry does not load battle scene")
 entry=packed.instantiate();root.add_child(entry)
 early_movie_id=entry.movie.get_instance_id()
 check(entry.movie.is_playing(),"video plays before backend request")
 var timeout=Time.get_ticks_msec()+30000
 while not entry.handed_off and Time.get_ticks_msec()<timeout:await process_frame
 check(entry.handed_off,"backend handoff completes")
 var app=root.get_node_or_null("RoxHistory")
 check(app!=null and app.early_launch,"backend receives early launch")
 check(app.opening.get_instance_id()==early_movie_id,"same video decoder survives handoff")
 check(not ResourceLoader.has_cached(app.HUNT_SCREEN_PATH),"battle dependencies remain deferred")
 print("LAUNCH_TIMING ",{"first_frame_ms":ProjectSettings.get_setting("roxhistory/launch/first_frame_ms"),"backend_ms":ProjectSettings.get_setting("roxhistory/launch/backend_ready_ms"),"position":app.opening.stream_position})
 # Manual start-screen actions now restart the process; covered by title_restart_444.gd.
 print("LAUNCH438 checks ",checks," failures ",failures)
 quit(0 if failures==0 else 1)
