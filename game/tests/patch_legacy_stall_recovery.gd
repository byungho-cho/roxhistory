extends SceneTree
const Recovery = preload("res://patch_test/native_download_recovery.gd")
class RequestStub extends Node:
	var timeout := 0.0
	var download_file := ""
	var body_size_limit := 0
	var url := ""
	var bytes := 0
	func cancel_request() -> void: pass
	func get_downloaded_bytes() -> int: return bytes
	func request(value: String) -> int: url=value; return OK
class NativeStub extends RefCounted:
	var state := Vector2i(2,4_800_000)
	var removed: Array[int]=[]
	func snapshot(_id: int) -> Vector2i: return state
	func remove(id: int) -> void: removed.append(id)
class OldStub extends Node:
	enum Phase { DOWNLOADING, DOWNLOAD_FAILED }
	var phase := Phase.DOWNLOADING
	var downloading := true
	var apk_selected := false
	var system_patch_job := 7
	var system_patch := NativeStub.new()
	var request := RequestStub.new()
	var candidate := {"size":7_300_000,"file":"signed.pck","sha256":"b".repeat(64)}
	var delta := {}
	var channel_root := "https://github.com/byungho-cho/roxhistory/releases/download/android-patches-0.379.436/"
	var cache := "user://tests/legacy-stall/"
	var launch_app: Node
	var patch_received := 0
	var patch_last_progress_ms := 0
	var check_status := ""
	var failures := 0
	func _clear_system_patch() -> void:
		system_patch.remove(system_patch_job)
		system_patch_job=-1
	func transfer_size() -> int: return candidate.size
	func update_download_progress(_bytes: int,_total: int) -> void: pass
	func show_failure(_message := "") -> void:
		failures+=1; downloading=false; phase=Phase.DOWNLOAD_FAILED
var checks := 0
var failures := 0
func _initialize() -> void: run.call_deferred()
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok: failures+=1
	print("LEGACYSTALL ","PASS " if ok else "FAIL ",label)
func run() -> void:
	var old := OldStub.new()
	root.add_child(old)
	old.add_child(old.request)
	var recovery := Recovery.new(old)
	old.add_child(recovery)
	recovery.set_process(false)
	recovery.sample(0)
	recovery.sample(31_000)
	check(old.system_patch_job==-1 and old.system_patch.removed==[7],"patchable view cancels stalled old native job")
	check(old.request.url.ends_with("/signed.pck") and old.request.body_size_limit==7_300_000,"legacy fallback requests the same signed artifact")
	check(old.candidate.sha256=="b".repeat(64) and old.downloading,"signature expectations and active transfer are retained")
	recovery.sample(62_000)
	check(old.failures==1 and old.phase==old.Phase.DOWNLOAD_FAILED,"legacy direct fallback also has a bounded idle wait")
	old.downloading=true; old.phase=old.Phase.DOWNLOADING; old.system_patch_job=8
	old.system_patch.state=Vector2i(8,7_300_000)
	recovery.sample(100_000)
	check(old.system_patch_job==8 and old.system_patch.removed==[7],"legacy completed job remains with original verification")
	print("LEGACYSTALL checks ",checks," failures ",failures)
	old.queue_free()
	await process_frame
	quit(int(failures>0))
