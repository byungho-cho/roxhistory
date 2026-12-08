extends SceneTree
const Models=preload("res://scripts/hunt_model_selection.gd")
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
const Arc=preload("res://scripts/saebom_approved/arc_review.gd")
var app
var failures:=0
var checks:=0
var traces=[]
func _initialize():run.call_deferred()
func check(ok,label):
 checks+=1
 print("SAEBOM454 ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func capture(label):
 var folder=""
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--capture-dir="):folder=arg.trim_prefix("--capture-dir=")
 if folder.is_empty():return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder.path_join(label+".png"))
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 for legacy in [false,true]:
  app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await process_frame
  Models.set_legacy(app,legacy);app.application_active=true;app.model.start_new({},true)
  app.model.state[Catalog.INTRO_SEEN_KEY]=true;app.model.state[Catalog.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true};app.model.state["hunt_party_selection"]=["saebom"]
  await app.enter_game();await physics_frame;await physics_frame
  app.hunt_stage=Catalog.route_id(1);app.show_screen("hunt");await process_frame
  var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3
  var prep=h.prep_saebom_view
  check(prep.uses_v3()==not legacy,"preparation selects approved new/previous model")
  var prep_height=h.projected_body_height(h.hunters[2],prep.rig)
  if not legacy:
   check(prep.v3_adapter.missing.is_empty(),"all 24 retarget bones resolve")
   check(prep.v3_adapter.rig.get_bone_count()==24,"approved 24-bone body")
   print("SAEBOM454 prepared scale=",prep.v3_adapter.model_scale," height=",prep_height," view=",h.hunters[2].scale)
  await capture("preparation-"+str(legacy))
  h.start_combat()
  for frame in 400:
   h._process(1./60.)
   if is_instance_valid(h.chapter_story_battle):break
  var b=h.chapter_story_battle
  check(is_instance_valid(b) and b.units[2].hp>0 and b.units[0].hp==0 and b.units[1].hp==0,"actual Saebom solo vs one flower deer")
  check(b.campaign_saebom.uses_v3()==not legacy,"battle keeps same model selection")
  var actor=b.units[2].actor.preview
  var field=b.campaign_saebom
  var height=h.projected_body_height(actor,field.rig)
  check(absf(prep_height-height)<.1,"preparation to battle preserves visible height")
  var skill_at:=-1.;var chain_at:=-1.;var skill_done:=false;var skill_hp:=0;var skill_changes=[];var skill_frames={}
  var last_hp:int=b.units[b.ally_slots].hp
  var log=[]
  for frame in 2100:
   var basics:int=b.hits.filter(func(e):return e.get("from",-1)==2 and e.get("type","")=="attack" and e.get("result","")=="hit").size()
   var u=b.units[2]
   if skill_at<0. and basics>=3 and u.sp>=2. and b._free_to_cast(2):
    skill_hp=b.units[b.ally_slots].hp;b.huds[2].requested.emit("skill");skill_at=b.elapsed;check(u.move=="skill","real HUD starts approved 2SP warp")
   if skill_at>=0. and u.move!="skill" and b.elapsed>skill_at+.2:skill_done=true
   if skill_done and chain_at<0. and basics>=6 and u.sp>=3. and b._free_to_cast(2):
    b.huds[2].requested.emit("chain");chain_at=b.elapsed;check(u.move=="chain","real HUD starts approved support ultimate")
   h._process(1./60.)
   var hp:int=b.units[b.ally_slots].hp
   if hp!=last_hp:log.append({"t":b.elapsed,"loss":last_hp-hp,"move":u.move});last_hp=hp
   if u.move=="skill":
    var f:float=u.age*Arc.ACTION_FPS
    var section:=int(f/3.)
    if not skill_frames.has(section):
     skill_frames[section]=true
     check(actor.display.visible==Arc.present(f),"warp hide/arrival schedule at frame "+str(int(f)))
     if not legacy:
      check(is_equal_approx(actor.display.self_modulate.a,1.),"V3 body replaces old hybrid sprite without fading away")
      check(field.v3_adapter.donor_meshes.all(func(m):return not m.visible),"old body and original dagger stay hidden")
     if int(f) in [12,21,30,39,48,60,72]:await capture("skill-"+str(legacy)+"-"+str(int(f)))
   if not legacy and frame%60==0:
    check(field.v3_adapter.bad_transforms==0,"retarget remains finite")
   if frame%3==0:await process_frame
   if chain_at>=0. and b.elapsed-chain_at>4.5:break
   if b.ended:break
  var skill_hits=b.hits.filter(func(e):return e.get("from",-1)==2 and e.get("type","")=="skill" and e.get("result","")=="hit")
  check(skill_hits.size()==1,"warp commits existing total damage once on final contact")
  check(chain_at>=0.,"natural SP reaches and executes 3SP ultimate")
  if not legacy:check(field.v3_adapter.bad_transforms==0 and field.v3_adapter.missing.is_empty(),"retarget has no missing/nonfinite transforms through full set")
  print("SAEBOM454 case ",legacy," log=",JSON.stringify(log)," hits=",JSON.stringify(b.hits))
  traces.append({"legacy":legacy,"damage":log,"hits":b.hits.duplicate(true),"skill_at":skill_at,"chain_at":chain_at})
  await capture("battle-"+str(legacy))
  app.queue_free();await process_frame;await process_frame
 check(traces[0].damage==traces[1].damage,"new body preserves real damage and every contact timestamp")
 check(traces[0].hits==traces[1].hits,"new body preserves the complete combat hit ledger")
 check(traces[0].skill_at==traces[1].skill_at and traces[0].chain_at==traces[1].chain_at,"new body preserves skill availability and duration")
 print("SAEBOM454 RESULT ",checks," checks ",failures," failures")
 quit(int(failures>0))

