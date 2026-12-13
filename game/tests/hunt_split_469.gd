extends SceneTree
const Guest=preload("res://scripts/hunt_guest_actor.gd")
const Policy=preload("res://scripts/hunt_formation_policy.gd")
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
class Blocked extends "res://scripts/hunt_resource_preload.gd":
 var target:=Guest.SOURCE_PATHS.gahui
 var mode:="hold"
 func _cached(path:String)->Resource:return null if path==target else super._cached(path)
 func _request(path:String)->Error:return OK if path==target else super._request(path)
 func _status(path:String)->int:
  if path!=target:return super._status(path)
  return ResourceLoader.THREAD_LOAD_IN_PROGRESS if mode=="hold" else ResourceLoader.THREAD_LOAD_FAILED
 func _collect(path:String)->Resource:return null if path==target else super._collect(path)
var app
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
 checks+=1;print("SPLIT469 ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func wait_ready():
 var until:=Time.get_ticks_msec()+16000
 while app.hunt_preparing and Time.get_ticks_msec()<until:
  app.application_active=true;await process_frame
 ck(not app.hunt_preparing,"bounded preparation completed")
func settle():
 var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3
 return h
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 Policy.test_recruits.clear()
 ck(not ResourceLoader.has_cached(Guest.SOURCE_PATHS.gahui) and not ResourceLoader.has_cached(Guest.SOURCE_PATHS.bau),"guest adapter has no eager source imports")
 app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await process_frame
 app.application_active=true;app.hunt_background_suppressed=true;app.model.start_new({},true);app.model.state[Catalog.INTRO_SEEN_KEY]=true
 await app.enter_game();await physics_frame;await physics_frame
 app.hunt_stage=Catalog.route_id(1);app.show_screen("hunt_select");await process_frame
 var selector=app.stage.find_child("HuntStageSelection",true,false)
 ck(app.hunt_preloader.wanted.has(app.HUNT_SCREEN_PATH) and not selector.entry_finished,"entry animation already warms resources before skip or selection")
 selector.finish_entry(true);app.prepare_selected_hunt();await wait_ready()
 var h=settle()
 ck(h.prep_ally_indices==[0] and h.rules.first_hunt and h.rules.manual_only,"first 1-1 remains Han-only with manual guide")
 ck(not ResourceLoader.has_cached(Guest.SOURCE_PATHS.gahui) and not ResourceLoader.has_cached(Guest.SOURCE_PATHS.bau),"first hunting entry does not parse either guest source")
 app.model.state[Catalog.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true}
 Policy.recruit_for_test("gahui");Policy.recruit_for_test("bau")
 app.model.state["hunt_party_selection"]=["han"]
 var before=app.model.state["hunt_party_selection"].duplicate()
 app.hunt_preloader.finish_pending()
 var fake=Blocked.new();app.hunt_preloader=fake
 var change={"party":["gahui"],"cells":h.assigned_cells.duplicate(),"drag":h.formation_changed,"zoom":h.zoom,"pan":h.pan}
 app._prepare_hunt_stage(app.hunt_stage,false,change);await process_frame
 ck(app.hunt_preparing and app.model.state["hunt_party_selection"]==before,"pending character preparation never commits a new party")
 app.go_back();await wait_ready()
 ck(app.hunt==h and app.model.state["hunt_party_selection"]==before and app.hunt_loading==null,"Back cancels guest loading and preserves current screen and save")
 fake.mode="fail";fake.finish_pending()
 app._prepare_hunt_stage(app.hunt_stage,false,change);await wait_ready()
 ck(app.hunt==h and app.model.state["hunt_party_selection"]==before and app.hunt_loading==null,"failed guest retry preserves current party without replacing the screen")
 app.hunt_preloader.finish_pending()
 app.hunt_preloader=load("res://scripts/hunt_resource_preload.gd").new()
 # Enter a free replay before exercising the actual picker confirmation path.
 app._prepare_hunt_stage(app.hunt_stage);await wait_ready();h=settle()
 var parties:Array=[["gahui"],["bau"],["uram","gahui","bau"],["han"]]
 for party:Array in parties:
  var paths=app.hunt_preparation_paths(app.hunt_stage,party)
  ck(paths.has(Guest.SOURCE_PATHS.gahui)==("gahui" in party) and paths.has(Guest.SOURCE_PATHS.bau)==("bau" in party),"manifest includes only selected guest sources "+str(party))
  var old_cells=h.assigned_cells.duplicate();var old_zoom=h.zoom;var old_pan=h.pan
  h._open_party_picker();await process_frame
  var chosen:Array[String]=[];chosen.assign(party)
  h.party_picker.confirmed.emit(chosen);await wait_ready();h=settle()
  var actual:Array=[]
  for i in h.prep_ally_indices:actual.append(h.FORMATION_HERO_IDS[i])
  ck(actual==party and app.model.state["hunt_party_selection"]==party,"confirmed party survives async preparation "+str(party))
  ck(h.assigned_cells==old_cells and is_equal_approx(h.zoom,old_zoom) and h.pan==old_pan,"placement and camera survive character loading "+str(party))
  for id in party:
   if id in Guest.SOURCE_PATHS:
    var slot=Policy.HEROES.find(id)
    ck(h.hunters[slot].source.get_script().resource_path==Guest.SOURCE_PATHS[id] and app.hunt_preloader.state(Guest.SOURCE_PATHS[id])==app.HUNT_PRELOADER.State.READY,"selected source is fully ready before scene creation "+id)
  h.start_combat()
  for frame in 400:
   h._process(1./60.)
   if is_instance_valid(h.chapter_story_battle):break
  var b=h.chapter_story_battle
  ck(is_instance_valid(b),"real battle starts "+str(party))
  if not is_instance_valid(b):continue
  var live:Array=[]
  for i in b.ally_slots:
   if not b.units[i].get("story_dormant",false):live.append(Policy.HEROES[i])
  ck(live==party,"battle preserves selected actors only "+str(party))
  if party.size()==1 and party[0] in ["gahui","bau"]:
   var slot=Policy.HEROES.find(party[0])
   b.units[slot].sp=3.;b._play(b.units[slot],"idle");b.huds[slot].requested.emit("skill")
   ck(b.units[slot].move=="skill" and is_equal_approx(b.units[slot].sp,1.),"existing normal skill still spends 2SP "+party[0])
   for frame in 220:
    h._process(1./60.)
    if frame%60==0:await process_frame
   b.units[slot].sp=3.;b._play(b.units[slot],"idle");b.huds[slot].requested.emit("chain")
   ck(b.units[slot].move=="chain" and is_zero_approx(b.units[slot].sp),"existing ultimate still spends 3SP "+party[0])
   for frame in 300:
    h._process(1./60.)
    if frame%60==0:await process_frame
   ck(h.hunters[slot].skeleton.get_bone_global_pose(0).is_finite(),"approved rig samples both skills without invalid poses "+party[0])
  app.show_screen("hunt_select");await process_frame
  app.stage.find_child("HuntStageSelection",true,false).finish_entry(true)
  app.prepare_selected_hunt();await wait_ready();h=settle()
 Policy.test_recruits.clear()
 app.queue_free();await process_frame;await process_frame
 print("SPLIT469 RESULT ",checks," checks ",failures," failures")
 quit(int(failures>0))
