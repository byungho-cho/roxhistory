extends SceneTree
const Catalog = preload("res://scripts/hunt_chapter_one_catalog.gd")
var app
var failures := 0
var checks := 0
func _initialize(): call_deferred("run")
func check(ok: bool, label: String):
 checks += 1
 failures += int(not ok)
 print("D0089 ","PASS " if ok else "FAIL ",label)
func run():
 if not OS.get_user_data_dir().replace("\\","/").contains("D0089-QA"):
  quit(90); return
 app = load("res://scenes/game.tscn").instantiate()
 root.add_child(app)
 await process_frame
 app.application_active = true
 app.screen = "play"
 app.model.start_new({},true)
 var state: Dictionary = app.model.state.duplicate(true)
 state.grain = 100
 state.hunt_story_completed = {}
 # Use the actual canonical completion dictionary field.
 var completions: Dictionary = app.chapter_one_story_completions()
 print("COMPLETIONS ",completions)
 app.start_motion_lab()
 await process_frame
 check(app.motion_lab_character == "hangyeol","village flask starts latest Han")
 for hero in ["hangyeol","uram","saebom","gahui","bau"]:
  if hero != app.motion_lab_character:
   var control = app.parry_lab.find_child("MotionLab_"+hero,true,false)
   var point = control.get_global_rect().get_center()
   for down in [true,false]:
    var event := InputEventScreenTouch.new()
    event.position = point
    event.pressed = down
    event.index = 0
    root.push_input(event,true)
    await process_frame
  await process_frame
  var lab = app.parry_lab
  check(lab != null and app.motion_lab_character == hero,"select " + hero)
  check(lab.find_children("MotionLab_*","Button",true,false).size() == 5,"five-character roster " + hero)
  if hero in ["hangyeol","uram","saebom"]:
   var living := 0
   for u in lab.battle.units: living += int(u.hp > 0)
   check(living == 2 and lab.battle.units[3].id == "forest","one hero one flower deer " + hero)
   for key in ["attack","skill","chain"]:
    lab.view._select_motion(key)
    for j in 180: lab._process(1.0/30.0)
    check(lab.battle.units[3].hp > 0,"replay production action " + hero + " " + key)
    if hero == "uram" and key == "skill":
     check(float(lab.battle.units[3].get("uram_taunted_until",0)) > lab.battle.elapsed,"Uram production taunt mark active")
     for j in 630: lab._process(1.0/30.0)
     check(float(lab.battle.units[3].get("uram_taunted_until",0)) <= lab.battle.elapsed,"Uram taunt mark expires after production duration")
    if hero == "uram" and key == "chain":
     var parried := false
     for hit in lab.battle.hits: parried = parried or hit.get("result") == "parried"
     check(parried,"Uram parry uses actual successful combat resolution")
   if hero == "uram":
    lab.view._select_motion("parry_fail")
    for j in 100: lab._process(1.0/30.0)
    var parried := false
    for hit in lab.battle.hits: parried = parried or hit.get("result") == "parried"
    check(not parried,"Uram early parry preserves failure branch")
   lab.view._replay_motion()
   if hero == "saebom":
    check(lab.battle.campaign_saebom != null,"Saebom v9 approved rig")
  elif hero == "gahui":
   check(lab.one_on_one and lab.prey.scene_file_path.ends_with("forest-deer-latest.glb"),"Gahui flower deer")
   for key in ["basic","barrage","heal","parry"]:
    lab.view._select_motion(key)
    for j in 180: lab._process(1.0/30.0)
   check(lab.allies.is_empty() and lab.hp[0] > 55,"Gahui self heal without added allies")
  else:
   check(lab.effects.targets.size() == 1,"Bau single target")
   check(lab.effects.targets[0].scene_file_path.ends_with("forest-deer-latest.glb"),"Bau flower deer")
   for key in ["Bau_10_Basic_Ember","Bau_11_2SP_Crimson_Tiger","Bau_12_3SP_Totem_Quake","Bau_Totem_Parry"]:
    lab.view._select_motion(key)
    for j in 210: lab._process(1.0/30.0)
   check(lab.effects.targets.size() == 1,"Bau quake does not add targets")
 app.exit_parry_lab()
 await process_frame
 check(not app.modal and not is_instance_valid(app.parry_lab),"exit resets lab state")
 app.start_motion_lab()
 await process_frame
 check(app.motion_lab_character == "hangyeol","reentry starts clean")
 app.exit_parry_lab()
 print("D0089 CHECKS ",checks," FAILURES ",failures)
 quit(1 if failures else 0)
