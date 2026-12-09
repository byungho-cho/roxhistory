extends SceneTree
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
const Policy=preload("res://scripts/hunt_formation_policy.gd")
class Reject extends SaveStore:
 func save_game(_state:Dictionary,_reset:=false)->bool:
  message="synthetic write failure";return false
var app
var checks:=0
var failures:=0
var timing={}
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
 checks+=1;print("RESUME471 ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func settle():
 var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3
 return h
func wait_prepared():
 var deadline=Time.get_ticks_msec()+18000
 while app.hunt_preparing and Time.get_ticks_msec()<deadline:
  app.application_active=true;await process_frame
 ck(not app.hunt_preparing and app.screen=="hunt","preparation succeeds")
func run():
 if "--test-ui" not in OS.get_cmdline_user_args() or not OS.get_environment("APPDATA").contains("Hunt-Resume-471"):quit(90);return
 create_timer(120.).timeout.connect(func():quit(99))
 app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await process_frame
 app.application_active=true;app.hunt_background_suppressed=true;app.model.start_new({},true)
 ck(app.saved_hunt_stage()==Catalog.route_id(1),"old saves without last stage retain safe first stage")
 app.model.state[Catalog.INTRO_SEEN_KEY]=true
 var clears={}
 for key in Catalog.STAGE_KEYS:clears[key]=true
 app.model.state[Catalog.CLEARS_KEY]=clears
 app.model.state[Policy.SAVE_KEY]=["uram","saebom"]
 await app.enter_game();await physics_frame;await physics_frame
 var target=Catalog.route_id(8)
 app.hunt_stage=target;app.show_screen("hunt");await process_frame
 var h=settle();h.selected_hunter=1
 var cell=0
 while cell in h.assigned_cells:cell+=1
 h.move_hunter(cell)
 ck(h.formation_changed,"real placement edit is pending before starting combat")
 var expected=h.assigned_cells.duplicate()
 app.close_hunt();await process_frame
 ck(app.screen=="hunt_select" and app.model.state[app.HUNT_LAST_STAGE_KEY]==target,"leaving preparation saves the exact stable stage route id")
 ck(int(app.model.state["hunt_formation_cells"].uram)==cell,"leaving without starting combat saves placement")
 app.go_back();await process_frame
 ck(app.screen=="play","return to village succeeds")
 var directory=app.model.store.directory
 app.queue_free();await process_frame;await process_frame
 # A new Main and a fresh SaveStore read the actual on-disk profile.
 app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await process_frame
 app.application_active=true;app.hunt_background_suppressed=true
 ck(app.model.store.directory==directory and app.model.state[Policy.SAVE_KEY]==["uram","saebom"],"fresh app reload retains a party without Han")
 await app.enter_game();await physics_frame;await physics_frame
 ck(app.hunt_stage==target,"village entry restores stage 1-8, not 1-1")
 for raw in [-1,6,999,1.5,"14",{},[]]:
  app.model.state[app.HUNT_LAST_STAGE_KEY]=raw
  ck(app.saved_hunt_stage()==Catalog.route_id(1),"invalid or locked route safely falls back: "+str(raw))
 app.model.state[app.HUNT_LAST_STAGE_KEY]=float(target)
 ck(app.saved_hunt_stage()==target,"JSON integer-valued float is accepted")
 app.hunt_background_suppressed=false;app.hunt_background_age=app.HUNT_BACKGROUND_DELAY
 app.hunt_preloader.set_paths(PackedStringArray());app._tick_background_hunt_warm(0.)
 var expected_paths=app.hunt_preparation_paths(target)
 ck(app.hunt_preloader.wanted.size()==expected_paths.size() and Array(expected_paths).all(func(path):return app.hunt_preloader.wanted.has(path)),"village prefetch targets the restored encounter and party")
 var start=Time.get_ticks_usec();var deadline=Time.get_ticks_msec()+18000
 while not app.hunt_preloader.in_flight.is_empty() and Time.get_ticks_msec()<deadline:
  app.hunt_preloader.pump();await process_frame
 timing.prefetch_ms=(Time.get_ticks_usec()-start)/1000.
 ck(app.hunt_preloader.failed.is_empty() and app.hunt_preloader.in_flight.is_empty(),"saved encounter resources finish in village")
 app.open_hunt();await process_frame
 var selector=app.stage.find_child("HuntStageSelection",true,false)
 ck(app.screen=="hunt_select" and app.hunt_stage==target and selector.chapter==0,"hunting opens the saved chapter and exact stage")
 selector.finish_entry(true)
 start=Time.get_ticks_usec();app.prepare_selected_hunt();await wait_prepared()
 timing.warm_click_ms=(Time.get_ticks_usec()-start)/1000.
 ck(app.hunt_loading==null,"already ready entry has no resource loading overlay")
 h=settle()
 ck(h.prep_ally_indices==[1,2] and h.assigned_cells[1]==expected[1],"actual preparation restores saved party and moved cell")
 # A replay may temporarily use stage 1-1 but cannot change real navigation.
 h.chapter_record_entry=true;var saved=app.model.state[app.HUNT_LAST_STAGE_KEY]
 app.hunt_stage=0;app.remember_hunt_setup()
 ck(app.model.state[app.HUNT_LAST_STAGE_KEY]==saved,"codex replay does not overwrite the saved destination")
 h.chapter_record_entry=false;app.hunt_stage=target
 h.start_combat()
 for i in 300:
  h._process(1./60.)
  if is_instance_valid(h.chapter_story_battle):break
 ck(is_instance_valid(h.chapter_story_battle),"actual saved stage starts a new battle")
 var b=h.chapter_story_battle
 b.units[1].hp=1;b.units[1].sp=2.75;b.elapsed=9.
 app.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 ck(app.model.state[app.HUNT_LAST_STAGE_KEY]==target,"backgrounding an unfinished battle retains only its setup")
 var stored=GameState.new(SaveStore.new(directory),true)
 ck(not stored.state.has("battle_elapsed") and not stored.state.has("battle_units"),"no transient combat snapshot is persisted")
 app.queue_free();await process_frame;await process_frame
 app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await process_frame
 app.application_active=true;app.hunt_background_suppressed=true
 await app.enter_game();await physics_frame;await physics_frame
 app.open_hunt();await process_frame
 ck(app.screen=="hunt_select" and app.hunt_stage==target and app.hunt==null,"restart returns to selection, never resumes interrupted combat")
 app.stage.find_child("HuntStageSelection",true,false).finish_entry(true);app.prepare_selected_hunt();await wait_prepared();h=settle()
 h.start_combat()
 for i in 300:
  h._process(1./60.)
  if is_instance_valid(h.chapter_story_battle):break
 b=h.chapter_story_battle
 ck(b.units[1].hp>1 and b.units[1].sp<2.75 and b.elapsed<1.,"restarted battle has fresh HP, SP and elapsed time")
 app.close_hunt();await process_frame
 app.stage.find_child("HuntStageSelection",true,false).finish_entry(true)
 app.confirm_hunt_progress_reset(Callable())
 app._reset_hunt_progress(Callable())
 ck(not app.model.state.has(app.HUNT_LAST_STAGE_KEY) and app.saved_hunt_stage()==0,"hunting reset cannot resurrect the prior stage")
 # Save failure must keep the current screen and old committed navigation.
 app.model.state[Catalog.CLEARS_KEY]=clears;app.hunt_stage=target;app.show_screen("hunt");await process_frame;h=settle()
 h.selected_hunter=1;h.move_hunter((h.assigned_cells[1]+1)%h.ALLY_CELLS.size())
 var old_state=app.model.state.duplicate(true);var original_store=app.model.store
 app.model.store=Reject.new(directory);app.close_hunt()
 ck(app.screen=="hunt" and app.hunt==h and app.model.state==old_state,"failed save preserves current setup and old committed data")
 app.model.store=original_store
 await process_frame;await process_frame
 if app.modal:app.close_modal()
 app.queue_free();await process_frame;await process_frame
 print("RESUME471 TIMING ",JSON.stringify(timing))
 print("RESUME471 RESULT ",checks," checks ",failures," failures")
 FileAccess.open("D:/workspace/roxhistory/build/qa-resume471/resume-result.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures,"timing":timing},"  "))
 quit(int(failures>0))
