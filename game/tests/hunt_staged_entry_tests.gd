extends SceneTree
func _initialize():run.call_deferred()
func run():
 var base=OS.get_environment("APPDATA").replace("\\","/").to_lower()
 if "--test-ui" not in OS.get_cmdline_user_args() or not base.contains("hunt-preload-qa") or not OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(base+"/"):
  quit(90)
  return
 create_timer(90.).timeout.connect(func():quit(99))
 var app=load("res://scenes/game.tscn").instantiate()
 root.add_child(app)
 await process_frame
 app.application_active=true
 app.hunt_background_suppressed=true
 app.model.start_new({},true)
 var c=app.HUNT_CHAPTER_ONE
 app.model.state[c.INTRO_SEEN_KEY]=true
 app.model.state[c.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true}
 await app.enter_game()
 if app.modal:app.close_modal()
 for count in [8,0,4,18,62]:
  app.application_active=true
  app.model.state["hunt_party_selection"]=["han","uram","saebom"]
  app.hunt_stage=c.route_id(1)
  app.show_screen("hunt")
  var h=app.hunt
  h.set_process(false)
  h.advance_arrival(h.arrival_duration)
  h.settle_age=.35
  for f in count:
   h._process(.016)
   await process_frame
  if h.running or is_instance_valid(h.chapter_story_battle):quit(2);return
  if count!=8:
   h.start_combat()
   h._process(1.03)
   var b=h.chapter_story_battle
   if not is_instance_valid(b) or b.huds.size()!=5 or b.units.size()!=6 or is_instance_valid(h.staged_squad):quit(3);return
   if b.units[0].hp<=0 or b.units[1].hp<=0 or b.units[2].hp<=0:quit(4);return
   if b.huds.filter(func(hud):return hud.visible).size()!=3:quit(6);return
   print("OK immediate/partial/full ",count)
  var prev=weakref(h)
  app.show_screen("hunt_select")
  for frame in 4:await process_frame
  if prev.get_ref()!=null:quit(5);return
  print("OK teardown ",count)
 app.queue_free()
 for frame in 5:await process_frame
 print("SMOKE PASS")
 quit()
