extends Node
## The launch view is loaded after mounting a PCK; its older native bootstrap
## instance cannot be replaced by that pack. Supply the same bounded recovery
## for installed controllers that do not yet have the native watchdog.
const IDLE_MS := 30_000
var controller: Node
var job := -1
var received := 0
var last_progress := 0
var direct := false

func _init(owner_controller: Node) -> void: controller = owner_controller

func _ready() -> void:
	if controller.has_method("_fallback_system_patch"):
		set_process(false)
		return
	var fields := {}
	for entry in controller.get_property_list(): fields[entry.name] = true
	for required in ["system_patch_job","system_patch","request","candidate","delta","channel_root","cache","launch_app","patch_received","patch_last_progress_ms","downloading","apk_selected","phase"]:
		if not fields.has(required): set_process(false); return

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]: last_progress = Time.get_ticks_msec()

func _process(_delta: float) -> void: sample(Time.get_ticks_msec())

func sample(now: int) -> void:
	if not is_instance_valid(controller) or not controller.downloading or controller.apk_selected or controller.phase != controller.Phase.DOWNLOADING:
		job=-1; direct=false; received=0; last_progress=now; return
	var foreground: bool = not is_instance_valid(controller.launch_app) or bool(controller.launch_app.application_active)
	if controller.system_patch_job < 0:
		if not direct: return
		var count: int = controller.request.get_downloaded_bytes()
		if count > received: received=count; last_progress=now
		if not foreground: last_progress=now
		if foreground and now-last_progress >= IDLE_MS:
			controller.request.cancel_request()
			direct=false
			controller.show_failure("30초 동안 게임 파일을 받지 못했습니다. 다시 시도해 주세요.")
		return
	if job != controller.system_patch_job:
		job=controller.system_patch_job; received=0; last_progress=now; direct=false
	var info: Vector2i = controller.system_patch.snapshot(job)
	if info.y > received: received=info.y; last_progress=now
	if not foreground: last_progress=now; return
	if info.x == 8: return # Existing controller owns complete-file verification.
	if info.x in [1,2,4] and now-last_progress < IDLE_MS: return
	controller._clear_system_patch()
	controller.request.cancel_request()
	controller.patch_received=0
	controller.patch_last_progress_ms=now
	controller.request.timeout=0.0
	controller.request.download_file=controller.cache+"incoming.part"
	controller.request.body_size_limit=controller.transfer_size()
	controller.update_download_progress(0,controller.transfer_size())
	controller.check_status="다운로드 연결을 다시 시도하고 있습니다."
	var item: Dictionary = controller.candidate if controller.delta.is_empty() else controller.delta
	var error: int = controller.request.request(controller.channel_root+str(item.file))
	job=-1; direct=true; received=0; last_progress=now
	if error != OK: direct=false; controller.show_failure()
