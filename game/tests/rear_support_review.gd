extends SceneTree
const C=preload("res://scripts/hunt_chapter_one_catalog.gd")
const P=preload("res://scripts/hunt_party_picker.gd")
const OUT="D:/workspace/roxhistory/build/qa-rear-support-review"
var app
var checks=0
var failures=0
var trace=[]
func _initialize():run.call_deferred()
func ck(ok,label):
 checks+=1;print("REAR ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func frames(n:=2):
 for i in n:
  if is_instance_valid(app):app.application_active=true
  await process_frame;await RenderingServer.frame_post_draw
func shot(id):await frames(1);root.get_texture().get_image().save_png(OUT+"/captures/"+id+".png")
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 create_timer(240.).timeout.connect(func():quit(99))
 app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await frames()
 app.hunt_background_suppressed=true
 app.model=GameState.new(SaveStore.new("user://rear_review_%d"%Time.get_ticks_usec()));app.model.start_new({},true)
 app.model.state[C.INTRO_SEEN_KEY]=true
 app.model.state[C.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true}
 await app.enter_game();await frames()
 var cases=[{"id":"two-han","party":["han","saebom"],"stage":1,"cells":{"han":4,"saebom":0}}, {"id":"two-uram","party":["uram","saebom"],"stage":1,"cells":{"uram":4,"saebom":0}}, {"id":"three-two","party":["uram","saebom","han"],"stage":3,"cells":{"uram":3,"han":5,"saebom":0}}]
 for row in cases:
  app.model.state[P.SAVE_KEY]=row.party;app.model.state["hunt_formation_cells"]=row.cells;app.hunt_stage=C.route_id(row.stage)
  app.show_screen("hunt");await frames()
  var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3;h._process(0.)
  for i in h.hunters.size():
   var glyph=h.prep_tags[i].find_child("HuntCombatType",true,false)
   var expected=preload("res://scripts/hero_level_up_screen.gd").DATA[i][3]
   ck(glyph.get_meta("combat_role")==expected and glyph.texture.resource_path.ends_with("role-"+expected+".png"),"five-role preparation icon "+str(i))
  await shot(row.id+"-preparation")
  h.start_combat()
  for i in 500:
   h._process(1./60.)
   if is_instance_valid(h.chapter_story_battle) and not h.chapter_story_battle.story_controls_locked():break
   if i%10==0:await frames(1)
  h.battle_speed=2. if "--2x" in OS.get_cmdline_user_args() else 1.
  var b=h.chapter_story_battle;var u=b.units[2];var support=b.rear_support
  ck(support.enabled(),"rear policy active "+row.id)
  # Endurance fixture only: ordinary damage/SP/event rules remain real.
  for unit in b.units:
   if unit.hp>0:unit.hp=10000;unit.max_hp=10000
  b.auto_skills=false
  var started=-1.;var origin=Vector2.ZERO;var restored=false;var cast_count=0;var paused=false
  var minimum_gap=INF;var max_behind=-INF;var min_lateral=INF;var min_line=INF
  for frame in 1800:
   var basics=b.hits.filter(func(e):return int(e.get("from",-1))==2 and e.get("type","")=="attack" and e.get("result","")=="hit").size()
   if started<0 and basics>=2 and u.sp>=2 and u.move=="idle":
    origin=u.feet;var sp=float(u.sp);b.huds[2].requested.emit("skill")
    if u.move=="skill":started=b.elapsed;cast_count+=1;ck(is_equal_approx(sp-u.sp,2.),"existing 2SP cost")
   h._process(1./60.)
   if started>=0 and not restored and b.elapsed-started>2.65:
    restored=true;ck(Vector2(u.feet).distance_to(origin)<.1,"skill returns to saved rear feet "+row.id)
    ck(b.campaign_saebom.uses_v3(),"approved V3 retained")
    await shot(row.id+"-returned")
   if b.elapsed>8. and u.move!="skill":
    var target=b._target(2);var tank=support.guard(target)
    var behind=(Vector2(u.feet)-Vector2(b.units[tank].feet)).dot(support.axis())
    var lateral=absf((Vector2(u.feet)-Vector2(b.units[tank].feet)).dot(support.side()))
    max_behind=maxf(max_behind,behind);min_lateral=minf(min_lateral,lateral)
    minimum_gap=minf(minimum_gap,Vector2(u.feet).distance_to(b.units[target].feet))
    if u.move=="attack":
     var launch=b.campaign_saebom.palm();var end=Vector2(b.units[target].feet)-Vector2(0,25)
     for front in support.frontline():
      var center=Vector2(b.units[front].feet)-Vector2(0,35)
      min_line=minf(min_line,center.distance_to(Geometry2D.get_closest_point_to_segment(center,launch,end)))
   if frame%60==0:
    trace.append({"case":row.id,"t":b.elapsed,"units":b.units.map(func(v):return {"id":v.id,"feet":str(v.feet),"move":v.move,"target":v.victim,"hp":v.hp})})
   if frame in [480,720]:await shot(row.id+"-fight-"+str(frame))
   if frame%10==0:await frames(1)
  var attacks=b.hits.filter(func(e):return int(e.get("from",-1))==2 and e.get("type","")=="attack" and e.get("result","")=="hit")
  var incoming=b.hits.filter(func(e):return int(e.get("from",-1))>=b.ally_slots and e.get("result","")=="hit")
  var skill=b.hits.filter(func(e):return int(e.get("from",-1))==2 and e.get("type","")=="skill" and e.get("result","")=="hit")
  ck(attacks.size()>=3,"ranged basics land repeatedly "+row.id)
  ck(not incoming.is_empty() and incoming.all(func(e):return int(e.target) in [0,1]),"frontline owns incoming aggro "+row.id)
  ck(started>=0 and restored and cast_count==1 and skill.size()==1,"one general skill/one final hit "+row.id)
  ck(max_behind< -support.depth()*.6 and min_lateral>support.flank()*.6,"stable diagonal rear position "+row.id+" metrics="+str([max_behind,min_lateral,minimum_gap]))
  ck(min_line>20.,"ranged launch path clears frontline body centers "+str(min_line))
  var foe=b.ally_slots;var original_guard=support.guard(foe)
  if b.units[1].hp>0 and b.units[0].hp>0:
   var previous=float(b.units[foe].get("uram_taunted_until",0.))
   b.units[foe].uram_taunted_until=b.elapsed+2.;b.units[foe].uram_spirit_taunt_start=b.elapsed
   ck(b._target(foe)==1,"existing active Uram taunt overrides prepared tank")
   b.units[foe].uram_taunted_until=previous
  b.units[original_guard].hp=0
  ck(support.guard(foe)!=original_guard,"dead tank cannot retain aggro")
  for front in [0,1]:b.units[front].hp=0
  ck(not support.enabled() and is_equal_approx(b._gap(2),b._campaign_standoff()),"solo fallback retains existing 1v1 gap")
  print("REAR METRIC ",row.id," axis=",support.axis()," depth=",support.depth()," flank=",support.flank()," attacks=",attacks.size()," incoming_count=",incoming.size()," front_targets=",incoming.map(func(e):return e.target))
  app.show_screen("play");await frames()
 var f=FileAccess.open(OUT+"/trace.json",FileAccess.WRITE);f.store_string(JSON.stringify(trace));f.close()
 print("REAR RESULT ",checks," checks ",failures," failures")
 app.queue_free();await frames();quit(int(failures>0))
