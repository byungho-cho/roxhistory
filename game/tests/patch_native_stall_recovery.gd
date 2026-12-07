extends SceneTree
class NativeStub extends "res://patch_test/android_patch_download.gd":
	var state := Vector2i(RUNNING,4_800_000)
	var removed: Array[int] = []
	func snapshot(_job: int) -> Vector2i: return state
	func remove(job: int) -> void: removed.append(job)
class Probe extends "res://patch_test/bootstrap.gd":
	var direct := 0
	var completed := 0
	func _download_direct_patch() -> void: direct += 1
	func _finish_patch_download() -> void: completed += 1
class AppStub extends Node:
	var application_active := true
var checks := 0
var failures := 0
func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("STALL450 ","PASS " if ok else "FAIL ",label)
func run() -> void:
	var b := Probe.new(false)
	b.cache="user://tests/native-stall/"
	b.index=b.cache+"current.json"
	DirAccess.make_dir_recursive_absolute(b.cache)
	root.add_child(b)
	b.set_process(false)
	var app := AppStub.new()
	root.add_child(app)
	b.launch_app=app
	var native := NativeStub.new()
	b.system_patch=native
	b.candidate={"version":"0.442.450","file":"signed-patch.pck","sha256":"a".repeat(64),"size":7_300_000}
	b.phase=b.Phase.DOWNLOADING
	b.downloading=true
	b.system_patch_job=41
	b.system_patch_hash=b.candidate.sha256
	b.patch_received=4_800_000
	b.patch_last_progress_ms=Time.get_ticks_msec()-31_000
	b._poll_system_patch(0.0)
	check(b.direct==1 and b.system_patch_job==-1,"66 percent native stall switches to direct download")
	check(native.removed==[41],"old platform job is removed")
	check(b.downloading and b.phase==b.Phase.DOWNLOADING and b.patch_received==0,"fallback remains active and resets transfer progress")
	check(b.candidate.sha256=="a".repeat(64),"fallback preserves signed expected hash")
	b.system_patch_job=42
	b.patch_received=4_000_000
	b.patch_last_progress_ms=Time.get_ticks_msec()-31_000
	b.system_patch_poll=0.
	b._poll_system_patch(0.)
	check(b.direct==1 and b.patch_received==4_800_000,"new bytes reset idle deadline")
	app.application_active=false
	b.patch_last_progress_ms=Time.get_ticks_msec()-31_000
	b.system_patch_poll=0.
	native.state=Vector2i(native.PAUSED,4_800_000)
	b._poll_system_patch(0.)
	check(b.direct==1 and b.system_patch_job==42,"background paused job is preserved")
	app.application_active=true
	b.patch_last_progress_ms=Time.get_ticks_msec()-31_000
	b._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(Time.get_ticks_msec()-b.patch_last_progress_ms<1000,"foreground return starts a fresh idle window")
	b.patch_last_progress_ms=Time.get_ticks_msec()-31_000
	b.system_patch_poll=0.
	b._poll_system_patch(0.)
	check(b.direct==2 and b.system_patch_job==-1,"paused foreground stall also recovers")
	b.system_patch_job=43
	b.patch_received=4_800_000
	b.patch_last_progress_ms=Time.get_ticks_msec()-31_000
	b.system_patch_poll=0.
	native.state=Vector2i(native.SUCCESSFUL,7_300_000)
	b._poll_system_patch(0.)
	check(b.completed==1 and b.direct==2,"completed jobs enter existing verification instead of retrying")
	check(b.patch_received==7_300_000,"completed byte count is retained")
	print("STALL450 checks ",checks," failures ",failures)
	b.downloading=false
	b.system_patch_job=-1
	b.queue_free()
	app.queue_free()
	await process_frame
	quit(int(failures>0))
