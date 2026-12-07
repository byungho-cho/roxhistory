extends SceneTree
func _initialize():run.call_deferred()
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 var receipt=ConfigFile.new()
 receipt.set_value("update","version",ProjectSettings.get_setting("application/config/version"))
 receipt.set_value("update","commit",ProjectSettings.get_setting("roxhistory/update/source_commit",""))
 receipt.set_value("update","expires",Time.get_unix_time_from_system()+600)
 receipt.set_value("update","opening_finished",false)
 receipt.set_value("update","opening_position",4.8)
 receipt.set_value("update","replay_opening",true)
 receipt.save("user://launch-update-resume.cfg")
 var entry=load("res://scenes/main.tscn").instantiate();root.add_child(entry)
 while not entry.handed_off:await process_frame
 var app=root.get_node("RoxHistory");app.set_process(false)
 for frame in 45:
  app.advance_opening(1./60.)
  await process_frame
 print("RESUME438 ",{"position":app.opening.stream_position,"resume":app.early_resume_position,"seen":app.opening_brush_seen})
 quit(0 if app.early_resume_position==0.0 and not app.early_resume_finished and not app.opening_brush_seen and app.opening.stream_position<4.8 else 1)