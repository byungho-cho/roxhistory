extends SceneTree
# Accelerated lifecycle regression. LOOP logs visit, stage, prep/start ms, objects, nodes,
# orphan nodes, resources, static memory (bytes), and battle screen released.
func _initialize():run.call_deferred()
func run():
 if "--test-ui" not in OS.get_cmdline_user_args() or not OS.get_environment("APPDATA").to_lower().contains("hunt-preload-qa"):
  quit(90)
  return
 var app=load("res://scenes/game.tscn").instantiate()
 root.add_child(app)
 await process_frame
 app.hunt_background_suppressed=true
 app.model=GameState.new(SaveStore.new("user://ch1_repeat_%d"%Time.get_ticks_usec()))
 app.model.start_new({},true)
 var c=app.HUNT_CHAPTER_ONE
 app.model.state[c.INTRO_SEEN_KEY]=true
 app.model.state[c.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true,"ch1-05":true,"ch1-06":true,"ch1-07":true,"ch1-08":true,"ch1-09":true,"ch1-10":true}
 app.model.state["hunt_party_selection"]=["uram"]
 app.model.state["first_combat_controls_learned"]=true
 await app.enter_game()
 for i in 4:await process_frame
 app.application_active=true
 if app.modal:app.close_modal()
 for i in 20:
  var stage=[1,2,5,6,10][i%5]
  app.hunt_stage=c.route_id(stage)
  app.show_screen("hunt_select")
  for j in 3:await process_frame
  var ms=Time.get_ticks_msec()
  app.prepare_selected_hunt()
  while app.hunt_preparing and Time.get_ticks_msec()-ms<15000:
   OS.delay_usec(2000)
   await process_frame
  if app.screen!="hunt":push_error("entry "+app.screen);quit(2);return
  var prep=Time.get_ticks_msec()-ms
  var h=app.hunt
  h.set_process(false)
  h.advance_arrival(h.arrival_duration)
  h.settle_age=.3
  await process_frame
  var old=weakref(h)
  ms=Time.get_ticks_msec()
  h.start_combat()
  var enter=-1
  for frame in 240:
   app.application_active=true
   h._process(1./30.)
   var b=h.chapter_story_battle
   if is_instance_valid(b) and b.elapsed>0.:
    if enter<0:enter=Time.get_ticks_msec()-ms
    if b.elapsed>=3.0:break
   if frame%6==0:await process_frame
  if enter<0:push_error("no battle");quit(3);return
  app.show_screen("play")
  for j in 8:await process_frame
  var count=app.world.get_children().filter(func(child):return child is BuildPreview).size()
  if old.get_ref()!=null or count!=1 or not is_instance_valid(app.build_preview.cost_display):
   push_error("hunt or construction preview still retained after visit %d" % (i+1))
   quit(4)
   return
  print("LOOP ",i+1," ",stage," ",prep," ",enter," ",Performance.get_monitor(Performance.OBJECT_COUNT)," ",Performance.get_monitor(Performance.OBJECT_NODE_COUNT)," ",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)," ",Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)," ",OS.get_static_memory_usage()," ",old.get_ref()==null)
 app.queue_free()
 for i in 18:await process_frame
 print("END ",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
 quit()