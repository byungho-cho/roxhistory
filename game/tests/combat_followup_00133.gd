extends SceneTree
const C=preload("res://scripts/hunt_chapter_one_catalog.gd")
const P=preload("res://scripts/hunt_party_picker.gd")
const F=preload("res://scripts/hunt_followup_00133.gd")
const OUT="D:/workspace/roxhistory/build/qa-followup00133"
var app
var checks=0
var failures=0
var traces=[]
func _initialize():run.call_deferred()
func ck(ok,label):
 checks+=1;print("D133 ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func frames(n:=2):
 for i in n:
  if is_instance_valid(app):app.application_active=true
  await process_frame;await RenderingServer.frame_post_draw
func shot(label):
 await frames(1);root.get_texture().get_image().save_png(OUT+"/"+label+".png")
func step(h,seconds):
 for i in roundi(seconds*60.):
  h._process(1./60.)
  if i%12==0:await frames(1)
func battle(stage,party):
 app.model.state[P.SAVE_KEY]=party;app.hunt_stage=C.route_id(stage);app.show_screen("hunt");await frames()
 var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3;h._process(0.);h.start_combat()
 for i in 600:
  h._process(1./60.)
  if is_instance_valid(h.chapter_story_battle) and not h.chapter_story_battle.story_controls_locked():break
  if i%6==0:await frames(1)
 await frames()
 return h
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 create_timer(240.).timeout.connect(func():quit(99))
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,720)
 app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await frames()
 app.hunt_background_suppressed=true;app.model.start_new({},true)
 app.model.state[C.INTRO_SEEN_KEY]=true
 app.model.state[C.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true}
 await app.enter_game();await physics_frame;await physics_frame;await frames()
 # Same actual picker at both aspect ratios, actual bundled font axis and touch rectangles.
 for dims in [Vector2i(1280,720),Vector2i(1280,966)]:
  root.size=dims;await frames()
  var picker=P.new();picker.app=app;picker.pending.assign(["han","uram","saebom"]);picker.owned.assign(HeroGrowth.HEROES);picker.eligible.assign(HeroGrowth.HEROES);picker.chapter_title="사냥 준비 - 01. 초원"
  app.stage.add_child(picker);picker.z_index=1500;picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);await frames()
  var title=picker.content.get_node("HuntPartyTitle");var cancel=picker.content.get_node("HuntPartyCancel");var confirm=picker.content.get_node("HuntPartyConfirm")
  ck(absf(cancel.get_global_rect().position.y-confirm.get_global_rect().position.y)<.1,"buttons share baseline "+str(dims))
  var labels=[]
  for button in [cancel,confirm]:
   var label=button.find_children("*","Label",false,false)[0];labels.append(label)
   ck(label.get_theme_font_size("font_size")==20 and label.size.y==61 and label.vertical_alignment==VERTICAL_ALIGNMENT_CENTER,"20px centered 61px text box")
   ck(label.get_theme_font("font").variation_opentype.get(0x77676874,0)==700.,"bundled NotoSansKR 700 weight")
  if dims.y>800:
   ck(title.get_global_rect().position.y<60.,"unfolded header at safe top")
   ck(dims.y-confirm.get_global_rect().end.y<90.,"unfolded footer at safe bottom")
  ck(picker.content.get_node("HuntPartyBack").get_child(0).texture.resource_path.ends_with("combat-stone-00119/back.png"),"common stone back")
  await shot("picker-"+str(dims.y));picker.queue_free();await frames()
 root.size=Vector2i(1280,720);await frames()
 for speed in [1.,2.]:
  var h=await battle(1,["han","uram","saebom"]);var b=h.chapter_story_battle;h.battle_speed=speed;b.auto_skills=false
  for u in b.units:
   if u.hp>0:u.hp=100000;u.max_hp=100000
  await step(h,5.)
  var sae=b.units[2]
  ck(sae.has("first_range_at") and sae.has("first_attack_at"),"range and first attack logged "+str(speed))
  if sae.has("first_attack_at"):ck(float(sae.first_attack_at)-float(sae.first_range_at)<=1./30.,"first attack within one simulation frame")
  traces.append({"speed":speed,"events":b.followup.events.duplicate(true)})
  b._play(sae,"idle");sae.sp=3.;b._request("skill",2)
  ck(sae.move=="skill" and is_equal_approx(sae.sp,1.),"real HUD request retains 2SP cost")
  await step(h,3./speed)
  ck(b.units.all(func(u):return float(u.get("protected_until",0.))<=b.elapsed),"2SP never grants protection")
  var before_skill=b.units[0].hp
  b._subtract_hp_and_show(0,7)
  ck(before_skill-b.units[0].hp==7,"2SP leaves incoming damage unchanged")
  b._play(sae,"idle");sae.sp=3.;b._request("chain",2)
  ck(sae.move=="chain" and sae.sp==0.,"3SP cost unchanged")
  await step(h,4./speed)
  var protections=b.followup.events.filter(func(e):return e.event=="protection")
  ck(protections.size()==1,"one shield per ultimate")
  for index in [0,1,2]:
   ck(is_equal_approx(float(b.units[index].get("protected_until",0.))-protections[0].at,20.),"twenty seconds per recipient "+str(index))
  ck(b.units.all(func(u):return float(u.rally)<=b.elapsed),"ordinary cast grants no enhancement")
  for pair in [[3,3],[4,3],[7,5],[10,7],[100,70]]:
   var before=b.units[0].hp;b._subtract_hp_and_show(0,pair[0]);ck(before-b.units[0].hp==pair[1],"floor reduction "+str(pair))
  # Approved500 policy: preserve Uram mitigation, then reduce its remainder.
  var tank_before=b.units[1].hp
  b._play(b.units[1],"idle");b.units[1].uram_taunt_guard_until=0.
  b._damage(b.ally_slots,1,100,"attack")
  ck(tank_before-b.units[1].hp==49,"Uram70 then protection70 gives49")
  tank_before=b.units[1].hp;b.units[1].uram_taunt_guard_start=b.elapsed-.1;b.units[1].uram_taunt_guard_until=b.elapsed+1.
  b._damage(b.ally_slots,1,100,"attack")
  ck(tank_before-b.units[1].hp==35,"Uram50 then protection70 gives35")
  b.units[1].uram_taunt_guard_until=0.
  var old_until=float(sae.protected_until)
  b._play(sae,"idle");sae.sp=2.;b._request("skill",2)
  ck(sae.move=="skill","warp while protected")
  await step(h,3./speed)
  ck(sae.protected_until==old_until and b.rally_veil.get_node("RallyVeil2").visible,"warp returns to existing shield without refreshing it")
  b._play(sae,"idle");sae.sp=3.;b._request("chain",2)
  for frame in 300:
   h._process(1./60.)
   if sae.protected_until>old_until:break
  ck(b.followup.events.filter(func(e):return e.event=="protection").size()==2,"second ultimate refreshes once")
  ck(absf(float(sae.protected_until)-b.elapsed-20.)<speed/60.+.001 and sae.protected_until>old_until,"recast refreshes 20s without percentage stack")
  var before_recast=b.units[0].hp;b._subtract_hp_and_show(0,100)
  ck(before_recast-b.units[0].hp==70,"recast still30percent")
  b._draw_pose(0.);await shot("protection-"+str(int(speed)))
  ck(b.followup.showing_protection,"protection status remains visible after removing cast indicators")
  var deadline=float(sae.protected_until);b.elapsed=deadline-1.4;b._draw_pose(0.);await shot("protection-warning-"+str(int(speed)))
  b.elapsed=deadline;b._draw_pose(0.)
  ck(not b.followup.showing_protection,"no protection status redraw after expiry")
  ck(b.rally_veil.get_node("RallyVeil2").visible==false,"shield removed at actual expiry")
  # Normal ultimate keeps its attack but no longer grants enhancement.
  b._play(sae,"idle");sae.sp=3.;b._request("chain",2)
  ck(sae.move=="chain","normal Saebom ultimate still starts")
  await step(h,4./speed)
  ck(b.units.all(func(u):return float(u.rally)<=b.elapsed),"3SP without parry grants no bonus")
  # Real parry conditional: committed incoming skill and current existing guard window.
  b._play(sae,"idle");b._begin(1,"chain",b.ally_slots);var tank=b.units[1]
  tank.age=.3;tank.guard_source=b.ally_slots;tank.guarded=false;tank.uram_ultimate_active=false
  ck(b.units.all(func(u):return float(u.rally)<=b.elapsed),"parry attempt alone grants nothing")
  b._damage(b.ally_slots,1,7,"skill")
  ck(b.hits.any(func(e):return e.get("result")=="parried"),"existing successful parry condition")
  ck(is_equal_approx(float(sae.rally)-b.elapsed,5.),"parry grants existing five-second enhancement")
  var bonuses=b.followup.events.filter(func(e):return e.event=="parry_bonus").size()
  b.followup.parry_success(b.elapsed-.3)
  ck(b.followup.events.filter(func(e):return e.event=="parry_bonus").size()==bonuses,"same success cannot grant twice")
  b._draw_pose(0.);await shot("parry-bonus-"+str(int(speed)))
  var survivors=[]
  for u in b.units:survivors.append(u.feet)
  for i in range(b.ally_slots,b.units.size()):b._subtract_hp_and_show(i,1000000)
  b._check_battle_end();b.present_victory(0.)
  ck(b.followup.finished and b.missiles.is_empty() and not b.has_node("SquadTransientCastNotices"),"outcome clears combat events")
  ck(b.rally_veil.get_node("PartyRallyWave").visible==false,"end clears bonus veil")
  ck(b.units[0].move=="idle" and b.units[2].move=="idle","living allies return ready")
  for i in b.units.size():ck(Vector2(b.units[i].feet).is_equal_approx(survivors[i]),"end keeps feet "+str(i))
  var result_at=-1.
  for i in 180:
   h._process(1./60.)
   if h.result_shown:result_at=i/60.;break
   if i%6==0:await frames(1)
  ck(result_at>=.86/speed and result_at<1.1/speed,"result after complete monster death, no 2.5s empty hold "+str(result_at))
  traces.append({"speed":speed,"result_after_ko_real_seconds":result_at})
  app.show_screen("play");await frames()
 # Protection is shared by all five hero types, not just the original trio.
 preload("res://scripts/hunt_formation_policy.gd").test_recruits.assign(["gahui","bau"])
 var guest_h=await battle(1,["saebom","gahui","bau"]);var guest_b=guest_h.chapter_story_battle
 for u in guest_b.units:
  if u.hp>0:u.hp=100000;u.max_hp=100000
 guest_b._play(guest_b.units[2],"idle");guest_b.units[2].sp=3.;guest_b._request("chain",2)
 await step(guest_h,4.)
 for index in [2,3,4]:
  ck(not guest_b.units[index].get("story_dormant",true),"actual guest party includes "+str(index))
  ck(float(guest_b.units[index].get("protected_until",0.))>guest_b.elapsed,"guest receives protection "+str(index))
  var before=int(guest_b.units[index].hp);guest_b._subtract_hp_and_show(index,7)
  ck(before-int(guest_b.units[index].hp)==5,"guest shared damage reduction "+str(index))
 guest_b._draw_pose(0.);await shot("protection-guests")
 preload("res://scripts/hunt_formation_policy.gd").test_recruits.clear()
 app.show_screen("play");await frames()
 # Loss: a genuine allied death must never be sampled back into idle.
 var h=await battle(1,["han","uram","saebom"]);var b=h.chapter_story_battle
 for u in b.units:
  if u.hp>0:u.hp=100000;u.max_hp=100000
 b._damage(b.ally_slots,0,1000000,"attack")
 ck(b.units[0].move=="death","real damage starts allied death")
 var dead_age=float(b.units[0].age);var feet=[]
 for u in b.units:feet.append(u.feet)
 b.elapsed=float(b.story_encounter.seconds)+.1;b._check_battle_end()
 b.present_victory(0.)
 ck(b.story_outcome=="loss" and b.units[0].move=="death","loss cleanup preserves death state")
 ck(b.units[1].move=="idle" and b.units[b.ally_slots].move=="idle","both surviving factions ready on loss")
 for i in b.units.size():ck(Vector2(b.units[i].feet).is_equal_approx(feet[i]),"loss preserves feet "+str(i))
 ck(not b.tick_ally_death_outro(.01),"result waits for incomplete allied death")
 ck(b.units[0].age>dead_age,"dead animation continues")
 b.tick_ally_death_outro(10.)
 ck(b.units[0].move=="death","dead never returns idle after outro")
 await shot("loss-survivors")
 var out=FileAccess.open(OUT+"/trace.json",FileAccess.WRITE);out.store_string(JSON.stringify(traces,"  "));out.close()
 print("D133 RESULT ",checks," checks ",failures," failures")
 app.queue_free();await frames();quit(int(failures>0))
