extends SceneTree
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
var failures:=0
var checks:=0
func _initialize():run.call_deferred()
func check(ok,label):
 checks+=1;print("D0109_FLOW ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 var app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await process_frame
 app.application_active=true;app.model.start_new({},true);app.model.state[Catalog.INTRO_SEEN_KEY]=true
 await app.enter_game()
 for warm in 4:await physics_frame;await process_frame
 var saved=JSON.stringify(app.model.state)
 app.start_parry_lab();await process_frame
 var lab=app.parry_lab;lab.set_process(false);var b=lab.battle
 check(b.units.size()==4 and b.units[3].id=="juvenile","actual lab remains three allies versus one juvenile boar")
 check(is_inf(b.story_encounter.seconds),"actual lab has no time limit")
 check(lab.battle_speed==1. and lab.speed_button.text=="1X","actual lab begins at 1X")
 for u in b.units:u.next=INF
 var start=b.elapsed
 for f in 60:lab._process(1./60.)
 check(absf(b.elapsed-start-1.)<.02,"actual lab 1X advances one game second per wall second")
 var sp=b.units[1].sp
 lab.speed_button.pressed.emit()
 check(lab.battle_speed==2. and lab.speed_button.text=="2X" and b.units[1].sp==sp,"actual speed control changes display without spending or advancing SP")
 start=b.elapsed
 for f in 60:lab._process(1./60.)
 check(absf(b.elapsed-start-2.)<.02,"actual lab 2X advances two game seconds per wall second")
 lab.restart_battle();b=lab.battle
 check(lab.battle_speed==2. and b.counter_records.is_empty() and b.input_records.is_empty(),"restart resets only fixture and preserves selected speed")
 lab._process(0.)
 check(b.huds[1].last_charge_rate==2. and not b.huds[1].normal_countdown.visible and not b.huds[1].ultimate_countdown.visible,"lab HUD reflects 2X charge rate with current aperture UI")
 app.application_active=false;start=b.elapsed;lab._process(1./30.)
 check(b.elapsed==start,"inactive app does not advance laboratory combat")
 app.application_active=true
 check(JSON.stringify(app.model.state)==saved,"entry speed change and restart preserve campaign save")
 app.exit_parry_lab();await process_frame
 print("D0109_FLOW RESULT ",checks," checks ",failures," failures")
 quit(int(failures>0))
