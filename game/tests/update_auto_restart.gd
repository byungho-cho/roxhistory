extends SceneTree
const Bootstrap=preload("res://patch_test/bootstrap.gd")
class FakeBoot extends Bootstrap:
 var requests:=0
 var succeeds:=true
 func _request_native_restart()->bool:
  requests+=1
  return succeeds
class App extends Node:
 var application_active:=true
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok,label):
 checks+=1
 print("AUTO_RESTART ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1;push_error(label)
func arm(b):
 b.candidate={"version":str(ProjectSettings.get_setting("application/config/version")),"commit":"c447f1babad1eeb5198808cc70b5a4d9790de9ee"}
 b.phase=b.Phase.READY;b.restart_pending=true;b.restart_remaining=5.;b.restart_dispatched=false;b.restart_display_second=-1;b.failure_message=""
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 var app=App.new();root.add_child(app)
 var b=FakeBoot.new(false);root.add_child(b);b.set_process(false);b.launch_app=app
 ProjectSettings.set_setting("roxhistory/update/source_commit","c447f1babad1eeb5198808cc70b5a4d9790de9ee")
 arm(b);b.advance_restart_countdown(4.99)
 check(b.requests==0 and b.restart_remaining>0.,"no restart before five seconds")
 b.advance_restart_countdown(.02)
 check(b.requests==1,"five seconds automatically requests native restart")
 b.primary_action();b.advance_restart_countdown(10.)
 check(b.requests==1,"touch and timer cannot restart twice")
 var receipt=ConfigFile.new();receipt.load(b.LAUNCH_RESUME)
 check(receipt.get_value("update","replay_opening",false) and not receipt.get_value("update","opening_finished",true) and receipt.get_value("update","opening_position",-1.)==0.,"restart receipt requests logo and intro from beginning")
 check(not b.consume_launch_update_resume() and b.resume_opening_position==0.,"new launch does not skip logo or intro")
 check(not FileAccess.file_exists(b.LAUNCH_RESUME),"restart receipt consumed once")
 arm(b);b.advance_restart_countdown(1.);app.application_active=false;b.advance_restart_countdown(20.)
 check(is_equal_approx(b.restart_remaining,4.) and b.requests==1,"background pauses countdown")
 app.application_active=true;b.primary_action()
 check(b.requests==2,"touch starts immediately before deadline")
 arm(b);b.succeeds=false;b.advance_restart_countdown(5.)
 check(b.requests==3 and not b.restart_dispatched and b.restart_remaining<0. and not b.failure_message.is_empty() and not b.update_button.disabled,"native restart failure leaves visible manual retry")
 b.advance_restart_countdown(60.)
 check(b.requests==3,"failed restart does not loop automatically")
 b.succeeds=true;b.primary_action();check(b.requests==4 and b.restart_dispatched,"retry requests native restart once")
 arm(b);b.phase=b.Phase.APK_READY;b.advance_restart_countdown(10.)
 check(b.requests==4,"APK installer flow is not auto-restarted")
 arm(b);b.phase=b.Phase.VERIFYING;b.advance_restart_countdown(10.)
 check(b.requests==4,"verification cannot start countdown")
 var view=load("res://patch_test/launch_update.gd").new();b.add_child(view)
 view.present("업데이트 완료","","게임 재실행","",true,true);view.set_restart_countdown(5.)
 check(view.restart_prompt.text=="업데이트 완료 · 5초 후 게임을 시작합니다" and view.primary.tooltip_text.is_empty(),"five-second text action has no tooltip")
 view.set_restart_countdown(3.1);check("4초" in view.restart_prompt.text,"countdown displays whole seconds")
 view.set_restart_countdown(-1.,true);check(view.restart_prompt.text=="터치하여 다시 시작하기","restart failure retry text")
 b.discard(b.LAUNCH_RESUME)
 view.queue_free();b.queue_free();app.queue_free();await process_frame
 print("AUTO_RESTART checks ",checks," failures ",failures)
 quit(int(failures>0))
