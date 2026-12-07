extends SceneTree
class AppStub extends Node:
 var settings:=ConfigFile.new()
 func toggle_sound():pass
 func open_launch_settings():pass
var checks:=0
var failures:=0
func check(ok:bool,label:String):
 checks+=1
 if not ok:failures+=1;push_error(label)
 print("RECOVERY ","PASS " if ok else "FAIL ",label)
func _initialize():run.call_deferred()
func run():
 var boot=root.get_node("PatchBootstrap/Overlay")
 boot.set_process(false)
 var app=AppStub.new();root.add_child(app)
 boot.phase=boot.Phase.DOWNLOAD_FAILED
 boot.failure_message="연결 상태를 확인해 주세요."
 boot.render_phase()
 boot.configure_launch(app)
 boot.defer_title_update=false
 boot.show_popup()
 await process_frame
 var view=boot.launch_view
 check(view.status.text==boot.failure_message,"restored failure has visible reason")
 check(view.primary.text=="다시 시도" and view.primary.visible,"restored retry is labeled")
 check(view.secondary.text=="현재 버전으로 시작" and view.secondary.visible,"failure has escape to installed game")
 view.secondary_requested.emit()
 check(not boot.popup.visible and not view.visible,"continue action actually closes update gate")
 boot.candidate={"version":"0.379.441"}
 boot.phase=boot.Phase.DOWNLOADING
 boot.downloading=true
 boot.progress_bar.value=47
 boot.progress_text.text="47% · 0.7/1.6 MB"
 boot.render_phase();boot.show_popup()
 check(view.percent.text=="47%","show preserves live percentage")
 check(not view.primary.visible and not view.secondary.visible,"downloading has no empty or cancel buttons")
 check(view.transfer_received.text=="0.7" and view.transfer_total.text=="/1.6 MB","show preserves transferred bytes")
 view.hide();view.show()
 check(view.percent.text=="47%" and not view.complete,"hide/show preserves download")
 boot.phase=boot.Phase.READY
 boot.downloading=false;boot.restart_pending=true;boot.failure_message=""
 boot.render_phase()
 check(view.percent.text=="100%" and view.complete,"verified download shows complete")
 check(view.restart_prompt.visible and view.primary.accessibility_name=="터치하여 게임 재실행하기","restart action is labeled")
 view.hide();view.show()
 check(view.percent.text=="100%" and view.complete,"hide/show preserves verified completion")
 check(view.restart_prompt.visible and view.primary.visible,"reshow preserves restart action")
 check(not view.secondary.visible,"ready cannot bypass required restart")
 # An installed controller may create a replacement view after rendering its state.
 # Do not rely on configure_launch changes for this compatibility case.
 var previous=view
 var replacement=load("res://patch_test/launch_update.gd").new()
 boot.launch_view=replacement;replacement.hide();boot.add_child(replacement)
 replacement.show()
 await process_frame
 check(replacement.status.text=="업데이트 준비 완료" and replacement.complete,"new view independently restores old controller ready state")
 check(replacement.percent.text=="100%" and replacement.restart_prompt.visible,"new view independently restores progress and restart")
 previous.queue_free()
 boot.restart_pending=false;boot.phase=boot.Phase.DOWNLOADING
 boot.progress_bar.value=0;boot.progress_text.text="0% · 0.0/1.6 MB"
 boot.render_phase();replacement.set_progress(0)
 check(not replacement.complete and replacement.percent.text=="0%","new transfer explicitly clears completion")
 check(not replacement.restart_prompt.visible and not replacement.primary.visible,"new transfer removes restart action")
 boot.phase=boot.Phase.DOWNLOAD_FAILED;boot.failure_message="다시 연결해 주세요.";boot.render_phase()
 check(replacement.primary.visible and replacement.secondary.visible,"failure after retry remains recoverable")
 print("RECOVERY checks ",checks," failures ",failures)
 quit(0 if failures==0 else 1)

