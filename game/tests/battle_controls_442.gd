extends SceneTree
const C=preload("res://scripts/hunt_chapter_one_catalog.gd")
const Quick=preload("res://scripts/hunt_quick_deploy.gd")
var app
var checks:=0
var failures:=0
var casts:Array=[]
func _initialize():
 run.call_deferred()
func check(ok:bool,label:String):
 checks+=1
 if not ok:failures+=1;push_error(label)
 print("CONTROLS442 ","PASS " if ok else "FAIL ",label)
func tap(control:Control):
 await process_frame
 var at:=control.get_global_transform_with_canvas()*(control.size*.5)
 for down in [true,false]:
  var e:=InputEventScreenTouch.new();e.index=8;e.position=at;e.pressed=down;root.push_input(e,true)
func capture(label:String):
 if DisplayServer.get_name()=="headless" or "--capture" not in OS.get_cmdline_user_args():return
 await process_frame
 await RenderingServer.frame_post_draw
 var dir:="E:/RoxHistory/Renders/Battle-Controls-442/"+str(root.size.y)+"/"
 DirAccess.make_dir_recursive_absolute(dir)
 root.get_texture().get_image().save_png(dir+label+".png")
func quick_checks():
 var three:Array=["han","uram","saebom"]
 var manual={"han":4,"uram":1,"saebom":7}
 check(not Quick.plan(three,three,manual,9).enabled,"three fully placed disables quick deployment")
 var missing=manual.duplicate();missing.saebom=-1
 var filled=Quick.plan(three,three,missing,9)
 check(filled.enabled and filled.cells.saebom>=0,"selected reserve enables and fills quick deployment")
 check(filled.cells.han==4 and filled.cells.uram==1,"manual placements remain unchanged")
 var five:Array=["han","uram","saebom","gahui","bau"]
 var full=Quick.plan(three,five,missing,9)
 check(full.enabled and full.party.size()==3,"five candidates respect current three-seat capacity")
 check(full.cells.saebom==0 and not full.cells.has("gahui") and not full.cells.has("bau"),"selected reserve fills without adding a fourth hero")
 check(not Quick.plan(full.party,five,full.cells,9).enabled,"three deployed disables quick deployment even with five candidates")
 var limited=Quick.plan(three,five,missing,9,3)
 check(limited.party.size()==3 and limited.cells.saebom>=0,"stage-specific three-seat limit respected")
 check(not Quick.plan(["han"],["han"],{"han":4},9).enabled,"first-stage solo has no extra recruit")
 check(not Quick.plan(["han","locked"],["han"],{"han":4,"locked":-1},9).enabled,"unavailable candidate cannot activate quick deployment")
func open_hunt(replay:bool):
 app.hunt_stage=C.route_id(1)
 var clears={}
 if replay:
  for n in 4:clears[C.STAGE_KEYS[n]]=true
 app.model.state[C.CLEARS_KEY]=clears
 app.model.state[C.INTRO_SEEN_KEY]=true
 app.show_screen("hunt")
 await process_frame
 var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3
 h.update_actors(0)
 return h
func start(h):
 h.start_combat()
 await capture("First-Transition" if h.rules.first_hunt else "Replay-Transition")
 check(h.prep_tags.all(func(t):return not t.visible) and h.chapter_prep_foe_tags.all(func(t):return not t.visible),"deployment level tags hide before battle bars are created")
 var tags_hidden:=true
 for frame in 600:
  h._process(1./60.)
  tags_hidden=tags_hidden and h.prep_tags.all(func(t):return not t.visible) and h.chapter_prep_foe_tags.all(func(t):return not t.visible)
  if h.running and (h.rules.first_hunt or (is_instance_valid(h.chapter_story_battle) and h.chapter_story_battle.battle_elapsed()>0.)):break
 check(h.running,"preparation transitions into running combat")
 check(tags_hidden,"deployment labels never reappear through transition and first HUD")
 await capture("First-Battle" if h.rules.first_hunt else "Replay-Battle")
func tick(h,frames:int):
 for frame in frames:
  h._process(1./60.)
  if frame%60==0:await process_frame
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 quick_checks()
 app=load("res://scenes/game.tscn").instantiate();root.add_child(app);app.set_process(false)
 await process_frame
 app.model=GameState.new(SaveStore.new("user://qa_controls442"))
 app.application_active=true;app.model.start_new({},false)
 var first=await open_hunt(false)
 check(first.prep_ally_indices==[0] and first.rules.manual_only,"first 1-1 remains solo with manual lesson")
 await capture("First-Preparation")
 check(first.quick_deploy_button.disabled,"first 1-1 quick deployment disabled")
 await start(first)
 first.toggle_auto();first.toggle_speed()
 check(not first.rules.auto_enabled and first.battle_speed==1.0,"first tutorial cannot be automated or accelerated")
 check(first.has_node("FirstCombatGuide"),"first encounter retains manual control guide")
 var manual_used:=false
 for frame in 3600:
  first._process(1./60.)
  if first._can_hunt_2sp(0) and first._can_take_hunt_input():
   var before:float=first.rules.charges[0]
   first._on_party_skill_requested("skill",0)
   manual_used=manual_used or first.rules.charges[0]<before-1.99
  if first.result_shown:break
  if frame%60==0:await process_frame
 check(manual_used,"first fight uses real manual skill and spends 2SP")
 check(first.result_shown and first.rules.outcome=="win","first solo hunt reaches victory result without balance edits")
 await capture("First-Result")
 var h=await open_hunt(true)
 await capture("Replay-Preparation")
 check(h.prep_ally_indices==[0,1,2],"after 1-4 replay begins with Han Uram Saebom")
 check(h.quick_deploy_button.disabled and h.quick_deploy_button.modulate.a < 1.0,"three deployed disables and dims actual quick button")
 var original=h.assigned_cells.duplicate();h.assigned_cells[2]=-1;h._refresh_quick_deploy()
 check(not h.quick_deploy_button.disabled and h.quick_deploy_button.modulate.a==1.0,"actual button activates and brightens with one unplaced selected hero")
 var replay_flags=h.chapter_story_encounter.duplicate(true)
 h.chapter_story_encounter.free_replay=false
 check(h._quick_deploy_plan().enabled,"authored selected recruits remain deployable while party picker is locked")
 h.chapter_story_encounter=replay_flags
 await tap(h.quick_deploy_button)
 check(h.assigned_cells[0]==original[0] and h.assigned_cells[1]==original[1] and h.assigned_cells[2]>=0,"actual quick action preserves two manual positions and fills reserve")
 check(h.quick_deploy_button.disabled and not h.running,"quick action ends disabled and waits for Start")
 await start(h)
 var b=h.chapter_story_battle
 check(is_instance_valid(b),"replay uses live three-hero combat backend")
 b.skill_started.connect(func(hero,move,cost):casts.append({"hero":hero,"move":move,"cost":cost,"time":b.battle_elapsed(),"sp_after":b.units[0 if hero=="hangyeol" else 1 if hero=="uram" else 2].sp}))
 var begin:float=b.battle_elapsed();await tick(h,300)
 var normal:float=b.battle_elapsed()-begin
 await tap(h.speed_button)
 check(h.battle_speed==2. and not h.rules.auto_enabled,"2X can be enabled independently of AUTO")
 begin=b.battle_elapsed();await tick(h,150)
 var double:float=b.battle_elapsed()-begin
 check(absf(normal-5.)<.08 and absf(double-5.)<.08,"five game seconds use five normal or 2.5 double wall seconds")
 check(casts.is_empty(),"AUTO off does not issue automatic skill requests")
 await tap(h.auto_button)
 check(h.rules.auto_enabled and h.battle_speed==2.,"AUTO and 2X can be enabled together")
 for frame in 400:
  h._process(1./60.)
  if casts.size()>=2:break
 check(casts.all(func(c):return c.sp_after>=0 and c.sp_after<1.01),"automatic casts deduct 2 or 3 actual SP exactly once")
 var count:=casts.size()
 check(count>=2 and casts.all(func(c):return c.cost in [2,3]),"AUTO requests real skills with standard costs")
 await tap(h.auto_button)
 check(not h.rules.auto_enabled and h.battle_speed==2.,"AUTO off leaves speed unchanged")
 var before_count:=casts.size();await tick(h,30)
 check(casts.size()==before_count,"AUTO off stops new automatic requests")
 await tap(h.speed_button)
 check(h.battle_speed==1.,"2X button toggles back to normal")
 for frame in 2400:
  h._process(1./60.)
  if not h.result_shown:
   for i in range(3):
    if b.units[i].sp>=2 and b._free_to_cast(i):b.huds[i].requested.emit("skill")
  if h.result_shown:break
  if frame%60==0:await process_frame
 check(casts.size()>before_count,"AUTO off manual HUD request still casts")
 check(h.result_shown and b.story_outcome=="win","three-hero replay reaches victory result with real damage")
 await capture("Replay-Result")
 var automatic=await open_hunt(true)
 await start(automatic)
 var auto_battle=automatic.chapter_story_battle
 var auto_heroes:Array=[]
 auto_battle.skill_started.connect(func(hero,_move,_cost):
  if hero not in auto_heroes:auto_heroes.append(hero))
 if not automatic.rules.auto_enabled:await tap(automatic.auto_button)
 check(automatic.rules.auto_enabled,"AUTO enabled at combat start")
 for frame in 3600:
  automatic._process(1./60.)
  if automatic.result_shown:break
  if frame%60==0:await process_frame
 check(automatic.result_shown and auto_battle.story_outcome=="win","AUTO from initial charge wins with no further input")
 print("AUTO heroes ",auto_heroes)
 check(auto_heroes.size()==3,"AUTO uses skills for all three living deployed heroes")
 var timed:Array=[]
 for rate in [1,2]:
  seed(442)
  var timed_h=await open_hunt(true)
  await start(timed_h)
  if timed_h.battle_speed!=rate:await tap(timed_h.speed_button)
  var timed_b=timed_h.chapter_story_battle
  seed(442)
  var at:float=timed_b.battle_elapsed()
  await tick(timed_h,600/rate)
  var game_elapsed:float=timed_b.battle_elapsed()-at
  check(absf(game_elapsed-10.)<.08,"10 game seconds at %dX in %d wall seconds"%[rate,10/rate])
  var snapshot:Array=[]
  for u in timed_b.units:snapshot.append({"hp":u.hp,"sp":u.sp,"feet":u.feet})
  timed.append(snapshot)
 check(timed[0].size()==timed[1].size() and timed[0]==timed[1],"movement attacks HP and SP agree at equal game time across speeds")
 print("CONTROLS442 timing normal=",normal," double=",double," casts=",casts)
 print("CONTROLS442 checks ",checks," failures ",failures)
 app.queue_free();await process_frame;quit(int(failures>0))
