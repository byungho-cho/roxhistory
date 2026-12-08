extends SceneTree
const Models=preload("res://scripts/hunt_model_selection.gd")
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
const Policy=preload("res://scripts/hunt_formation_policy.gd")
const Palette=preload("res://design_bau_v3/bau_v3_palette.gd")
var app
var checks:=0
var failures:=0
var traces=[]
func _initialize():run.call_deferred()
func check(ok,label):
 checks+=1
 print("BAUV3 ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func capture(label):
 if "--capture" not in OS.get_cmdline_user_args():return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("E:/RoxHistory/Renders/BauV3-Held/"+label+".png")
func check_models(source,legacy):
 check(source.uses_v3==not legacy,"all action sources use selected new/previous mode")
 var roots=[]
 for model in source.models.values():
  if model not in roots:roots.append(model)
 check(roots.size()==3,"combat, listening and travel models are all present")
 for model in roots:
  var skeleton=model.find_children("*","Skeleton3D",true,false)[0]
  check(skeleton.get_bone_count()==21,"approved 21-bone rig retained")
  var body_count=0;var totem_count=0
  for mesh in model.find_children("*","MeshInstance3D",true,false):
   for slot in mesh.mesh.get_surface_count():
    var mat=mesh.get_active_material(slot)
    var styled=mat is ShaderMaterial and mat.shader==Palette.SHADER
    if String(mesh.name).begins_with("Totem"):
     totem_count+=1;check(not styled,"totem and its ties keep original materials")
    elif String(mesh.name).contains("Bau") or String(mesh.name).contains("Cross"):
     body_count+=1;check(styled==not legacy,"new body and body strap use approved palette only in new mode")
  check(body_count>0 and totem_count>0,"body and protected equipment both validated")
  if not legacy:check(Palette.apply(model)==0,"palette application is idempotent")
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 Policy.test_recruits.clear();Policy.recruit_for_test("bau")
 for legacy in [false,true]:
  app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await process_frame
  Models.set_legacy(app,legacy);app.application_active=true;app.model.start_new({},true)
  app.model.state[Catalog.INTRO_SEEN_KEY]=true;app.model.state[Catalog.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true};app.model.state["hunt_party_selection"]=["bau"]
  await app.enter_game();await physics_frame;await physics_frame
  app.hunt_stage=Catalog.route_id(1);app.show_screen("hunt");await process_frame
  var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3
  var prep=h.hunters[4]
  check_models(prep.source,legacy)
  var height=h.projected_body_height(prep,prep.skeleton)
  await capture("bau-preparation-"+str(legacy))
  h.start_combat()
  for frame in 400:
   h._process(1./60.)
   if is_instance_valid(h.chapter_story_battle):break
  var b=h.chapter_story_battle;var source=b.units[4].actor.preview.source
  check(b.units[4].hp>0 and b.units[0].hp==0 and b.units[1].hp==0 and b.units[2].hp==0,"actual Bau solo vs one flower deer")
  check_models(source,legacy)
  check(absf(height-h.projected_body_height(b.units[4].actor.preview,source.rig))<.1,"preparation and battle keep projected bone height")
  var skill_at=-1.;var chain_at=-1.;var log=[];var hp=b.units[b.ally_slots].hp;var skill_done=false
  for frame in 2400:
   var u=b.units[4]
   var basics=b.hits.filter(func(e):return e.get("from",-1)==4 and e.get("type","")=="attack" and e.get("result","")=="hit").size()
   if skill_at<0. and basics>=6 and u.sp>=2. and b._free_to_cast(4):
    b.huds[4].requested.emit("skill");skill_at=b.elapsed;check(u.move=="skill","actual HUD starts existing 2SP totem skill")
   if skill_at>=0. and u.move!="skill" and b.elapsed>skill_at+.2:skill_done=true
   if skill_done and chain_at<0. and u.sp>=3. and b._free_to_cast(4):
    b.huds[4].requested.emit("chain");chain_at=b.elapsed;check(u.move=="chain","actual HUD starts approved ultimate option one")
   h._process(1./60.)
   var next=b.units[b.ally_slots].hp
   if next!=hp:log.append({"t":b.elapsed,"loss":hp-next,"move":u.move});hp=next
   if frame%120==0:
    check(source.rig.get_bone_global_pose(0).is_finite(),"pose remains finite across movement and attacks")
   if frame%3==0:await process_frame
   if u.move=="skill" and u.age>.5 and u.age<.54:await capture("bau-skill-"+str(legacy))
   if chain_at>=0. and b.elapsed-chain_at>4.:break
   if b.ended:break
  check(skill_at>=0. and chain_at>=0.,"real SP reaches both skills without filming overrides")
  traces.append({"damage":log,"hits":b.hits.duplicate(true),"skill_at":skill_at,"chain_at":chain_at})
  await capture("bau-battle-"+str(legacy))
  app.queue_free();await process_frame;await process_frame
 check(traces[0]==traces[1],"new and previous body produce identical damage, hit ledger and all event timestamps")
 Policy.test_recruits.clear()
 print("BAUV3 RESULT ",checks," checks ",failures," failures")
 quit(int(failures>0))
