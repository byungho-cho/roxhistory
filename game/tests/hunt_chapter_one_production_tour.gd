extends SceneTree
const Catalog = preload("res://scripts/hunt_chapter_one_catalog.gd")
var count := 0
var failed := 0
func _initialize() -> void: call_deferred("run")
func ck(ok: bool, what: String) -> void:
 count += 1
 if not ok: failed += 1
 print(("PASS " if ok else "FAIL ") + what)
func run() -> void:
 var safe:=OS.get_environment("APPDATA").replace("\\","/").to_lower()
 var expected:=OS.get_environment("ROX_STORY_TEST_PROFILE").replace("\\","/").to_lower()
 if safe != expected or not safe.ends_with("/storytour/appdata") or FileAccess.file_exists("user://save.json"):quit(90);return
 if safe.is_empty() or not OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(safe+"/"):quit(91);return
 var main_scene:=load("res://scenes/game.tscn") as PackedScene
 if main_scene==null:quit(92);return
 var app=main_scene.instantiate()
 if app.get_script()==null:quit(93);return
 root.add_child(app);await process_frame
 ck(not app.forest_entry_unlocked(),"forest battle locked before 1-10")
 ck(app.model.start_new({},true),"actual profile starts in isolated save")
 app.application_active=true
 app.model.state[Catalog.INTRO_SEEN_KEY]=true # This tour starts at preparation, after the intro.
 for n in [1,2,3,4,5,6,7,8,9,10]:
  var route_id:=Catalog.route_id(n)
  app.hunt_stage=route_id
  app.show_screen("hunt_select")
  for i in range(4): await process_frame
  var s:=app.find_child("HuntStage"+str(route_id),true,false) as BaseButton
  ck(s!=null and not s.disabled and app.hunt_stage_is_unlocked(route_id),"map selects unlocked proper 1-"+str(n))
  if n<10:ck(not app.hunt_stage_is_unlocked(Catalog.route_id(n+1)),"next stage not yet available "+str(n))
  app.prepare_selected_hunt()
  var until:=Time.get_ticks_msec()+18000
  while app.screen!="hunt" and Time.get_ticks_msec()<until:await process_frame
  ck(app.screen=="hunt","real preparation loads 1-"+str(n))
  if app.screen!="hunt":quit(94);return
  var h=app.hunt
  if n==1:
   ck(h.chapter_one_solo and h.stage_one_one and h.rules.manual_only and h.rules.first_hunt,"preserve shipped 1-1 all tutorial gates")
   app.record_hunt_win()
  else:
   h.arrival_finished=true;h.settle_age=.25;h.start_combat()
   for i in range(360):
    h._process(1./60.)
    if is_instance_valid(h.chapter_story_battle):break
   var b=h.chapter_story_battle
   ck(is_instance_valid(b) and h.running,"actual post-VS combat 1-"+str(n))
   if not is_instance_valid(b):quit(95);return
   var data:Dictionary=Catalog.encounter(n)
   var active:Array=[]
   for u in b.units:
    if u.hp>0:active.append(u.id)
   ck(active==(["hangyeol"] if n in [2,3] else ["hangyeol","uram"] if n==4 else ["hangyeol","uram","saebom"])+data.prey,"exact armed active roster 1-"+str(n))
   if n==2:
    var enemy:int=b.ally_slots
    var untouched:int=b.units[0].hp
    b._subtract_hp_and_show(enemy,6)
    ck(b.units.size()==enemy+1 and b.units[enemy].id==Catalog.STAG and b.units[enemy].hp==int(b.units[enemy].max_hp)-6 and b.units[0].hp==untouched and not b.huds[1].visible and not b.huds[2].visible,"1-2 stag takes damage independently; only Han HUD")
   if n in [3,4]:
    var slot:int=n-2
    ck(b.story_join_slot==slot and b.units[slot].hp==0 and not b.huds[slot].visible,"pending ally hidden")
    var guide_frames:=0
    var arrival_count:=0
    var demo_seen:=false
    var before_join:=false
    var before_hp: Array=[]
    var before_sp: Array=[]
    for tick in 3000:
     h._process(1./60.)
     if h.story_cutin.visible:
      guide_frames+=1
      if guide_frames==240:
       ck(h.story_cutin.next_hint.visible and b.story_entry_active(),"guide waits for confirmation 1-"+str(n))
       for down in [true,false]:
        var tap:=InputEventScreenTouch.new()
        tap.position=Vector2(420,280);tap.pressed=down
        h._handle_story_cutin_pointer(tap)
      elif b.story_entry_active():
       if before_hp.is_empty():
        before_hp=b.units.map(func(unit):return unit.hp)
        before_sp=b.units.map(func(unit):return unit.sp)
       elif before_hp!=b.units.map(func(unit):return unit.hp) or before_sp!=b.units.map(func(unit):return unit.sp):
        ck(false,"combat resources changed during join guide")
        break
     if b.story_entry_done and not before_join:
      arrival_count+=1
      ck(b.units[slot].hp>0 and not b.units[slot].story_dormant,"reinforcement enters alive")
     before_join=b.story_entry_done
     demo_seen=demo_seen or b.story_demo_active()
     if b.story_demo_active() and b.story_demo.waiting_for_input():
      for down in [true,false]:
       var press:=InputEventScreenTouch.new()
       press.position=b.huds[b.story_demo.target].portrait_button.get_global_rect().get_center()
       press.pressed=down
       h._handle_story_cutin_pointer(press)
     if b.story_entry_done and not b.story_controls_locked():break
    ck(guide_frames==240,"only tap advances introduction")
    var taps: Array=[]
    var casts: Array=[]
    var parries:=0
    for event in b.story_demo.events:
     if event.kind=="tap":taps.append(event.slot)
     if event.kind=="cast":casts.append(event.slot)
     if event.kind=="parry_success":parries+=1
    ck(taps==([1,0] if n==3 else [1,2,0]) and casts==taps,"demonstrated input and casts in order 1-"+str(n))
    ck(parries==(0 if n==3 else 1),"parry tutorial only on 1-4")
    ck(arrival_count==1 and not b.story_controls_locked(),"one automatic arrival and release 1-"+str(n))
    ck(b.story_deer_shove_done if n==3 else not before_hp.is_empty(),"story event 1-"+str(n))
    ck(demo_seen,"skill tutorial 1-"+str(n))
    if n==3:ck(b.units[2].hp==0 and not b.huds[2].visible,"no Saebom in 1-3")
   # Force only result of seeded QA fight to test the public-facing save and CTA.
   for j in range(b.ally_slots,b.units.size()):
    if b.units[j].hp>0:b._damage(0,j,b.units[j].hp,"attack")
   h._process(.0167)
   var battle_time:float=b.elapsed
   var battle_hp:Array=b.units.map(func(unit):return unit.hp)
   var last:int=b.last_defeated_prey
   for step in 180:
    if b.victory_age>=0:break
    h._process(1./60.)
   battle_time=b.elapsed
   battle_hp=b.units.map(func(unit):return unit.hp)
   ck(not h.result_shown and last>=b.ally_slots and b.victory_age==0.0,"last prey starts one victory hold 1-"+str(n))
   for frame in floori(h.VICTORY_RESULT_HOLD*60):h._process(1./60.)
   ck(not h.result_shown and b.elapsed==battle_time and b.units.map(func(unit):return unit.hp)==battle_hp and b.units[last].hp==0,"configured victory hold, final drop and frozen rules 1-"+str(n))
   for step in 90:
    if h.result_shown:break
    h._process(1./60.)
   ck(h.result_shown and h.rules.outcome=="win","real result entered 1-"+str(n))
   if n<10:ck(app.next_hunt_stage_id()==Catalog.route_id(n+1),"next from result maps to "+str(n+1))
  ck(app.chapter_one_story_completions().get(Catalog.STAGE_KEYS[n-1],false)==true,"stable cleared stage 1-"+str(n))
  if n>=6 and n<=9:ck(app.model.state.hunt_cleared==5,"new fights must not overwrite old Ch2 ordinal")
 ck(app.model.state.hunt_cleared==6 and app.forest_entry_unlocked() and not app.hunt_stage_is_unlocked(6),"forest eligible after 1-10 without legacy route")
 var reloaded:=GameState.new(app.model.store,true)
 ck(reloaded.state.get("hunt_cleared",-1)==6 and reloaded.state.get(Catalog.CLEARS_KEY,{}).size()==10,"disk persists ten distinct clears with unchanged legacy schema")
 app.model.state.hunt_cleared=12
 app.model.state.erase(Catalog.CLEARS_KEY)
 ck(app.hunt_stage_is_unlocked(Catalog.route_id(6)) and not app.hunt_stage_is_unlocked(Catalog.route_id(7)) and app.hunt_stage_is_unlocked(Catalog.route_id(10)) and app.forest_entry_unlocked() and not app.hunt_stage_is_unlocked(11),"old save keeps boss clear without reviving legacy routes")
 print("PRODUCTION TOUR ",count," checks, ",failed," failures")
 quit(failed)
