extends Control

const BASE_VERSION := "0.379.436"
const BASE_COMMIT := "25e06e955cc0c29dbc2fbfa8c259a8e32e0cdc98"
const RUNTIME := "godot-4.5.1-android-436"
const RELEASE_ROOT := "https://github.com/byungho-cho/roxhistory/releases/download/android-patches-0.379.436/"
const WINDOWS_BASE_VERSION := "0.442.444"
const WINDOWS_BASE_COMMIT := "2c3e1adafedee1ab5e02893a2feea11be23f577f"
const WINDOWS_RUNTIME := "godot-4.5.1-windows-444"
const WINDOWS_RELEASE_ROOT := "https://github.com/byungho-cho/roxhistory/releases/download/windows-patches-0.442.444/"

var windows_channel := OS.has_feature("rox_windows_patch")
var channel_base := WINDOWS_BASE_VERSION if windows_channel else BASE_VERSION
var channel_commit := WINDOWS_BASE_COMMIT if windows_channel else BASE_COMMIT
var channel_runtime := WINDOWS_RUNTIME if windows_channel else RUNTIME
var channel_root := WINDOWS_RELEASE_ROOT if windows_channel else RELEASE_ROOT
signal check_status_changed(value: String)
signal manifest_check_failed_to_start
var check_status := "":
	set(value):
		check_status = value
		check_status_changed.emit(value)
var checked_title := false
var title_active := false
var defer_title_update := false
var resume_opening_position := 0.0
var restart_pending := false
const AUTO_RESTART_SECONDS := 5.0
var restart_remaining := -1.0
var restart_dispatched := false
var restart_display_second := -1
const LAUNCH_RESUME := "user://launch-update-resume.cfg"
const TRUST := preload("res://patch_test/patch_key.gd")

var cache := ("user://rox-windows-patches-" if windows_channel else "user://rox-patches-") + channel_base + "/"
var index := cache + "current.json"
var shade:ColorRect
var popup:CenterContainer
enum Phase { IDLE, CHECKING, AVAILABLE, CURRENT, DOWNLOADING, VERIFYING, READY, CHECK_FAILED, DOWNLOAD_FAILED,
	APK_READY, APK_PERMISSION, APK_INSTALLING, APK_INSTALL_FAILED }
const APK_CHANNEL := "https://github.com/byungho-cho/roxhistory/releases/download/android-apk-channel-0.379.436/apk-latest.json"
var apk_bridge: Object
var android_activity: Object
var installed_apk := {}
var checking_apk := false
var apk_selected := false
var apk_candidate := {}
var phase := Phase.IDLE
var dialog: Control
var verification_generation := 0
var failure_message := ""
var check_url := channel_root + "latest.json"
var request: HTTPRequest
var status: Label
var update_button: Button
var close_button: Button
var progress_bar: ProgressBar
var progress_text: Label
var downloading := false
var previous_mouse_emulation := false
var embedded_version := str(ProjectSettings.get_setting("application/config/version",channel_base))
var embedded_build_date := str(ProjectSettings.get_setting("application/config/build_date", ""))
var launch_app: Node
var launch_view: Control
var cached := {}
var candidate := {}
var envelope := PackedByteArray()
var delta := {}
var delta_fallback := false
const PATCH_IDLE_TIMEOUT_MS := 30000
var patch_received := 0
var patch_last_progress_ms := 0

const DELTA := preload("res://patch_test/pack_delta.gd")
const ANDROID_PATCH := preload("res://patch_test/android_patch_download.gd")
var system_patch: ANDROID_PATCH
var system_patch_job := -1
var system_patch_poll := 0.0
var system_patch_hash := ""
func _init(mount_on_start := true) -> void:
	if OS.has_feature("formation_review"):
		ProjectSettings.set_setting("roxhistory/distribution/reset_patch_channel_enabled",false)
		return
	if not mount_on_start or not bool(ProjectSettings.get_setting("roxhistory/distribution/reset_patch_channel_enabled",false)): return
	# Autoload _ready runs after the main scene is loaded. Mount before that load.
	DirAccess.make_dir_recursive_absolute(cache)
	discard(cache + "incoming.part")
	discard(cache + "incoming.full")
	discard(index + ".part")
	cached = verified_manifest(FileAccess.get_file_as_bytes(index)) if FileAccess.file_exists(index) else {}
	if not cached.is_empty() and (version_number(cached.version)<=version_number(embedded_version) or not valid_pack(pack_path(cached),cached)):cached = {}
	ProjectSettings.set_setting("roxhistory/update/source_commit",channel_commit)
	mount_cached()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade = ColorRect.new()
	shade.color = Color(0.08, 0.06, 0.03, 0.64)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup = CenterContainer.new()
	add_child(popup)
	popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog = load("res://patch_test/patch_dialog.gd").new()
	popup.add_child(dialog)
	status = dialog.heading
	progress_bar = dialog.progress_bar
	progress_text = dialog.progress_text
	update_button = dialog.update_button
	close_button = dialog.close_button
	update_button.pressed.connect(primary_action)
	close_button.pressed.connect(close_popup)
	render_phase()
	request = HTTPRequest.new()
	request.timeout = 30.0
	request.body_size_limit = 8192
	add_child(request)
	request.request_completed.connect(request_completed)
	setup_apk_bridge()
	if OS.has_feature("android"):
		system_patch = ANDROID_PATCH.new()
		_restore_system_patch()
	ProjectSettings.set_setting("roxhistory/native/diagnostic_zip",true)
	shade.hide()
	popup.hide()

func title_ready() -> void:
	title_active = true
	if not is_inside_tree():return
	if not checked_title and not OS.get_cmdline_user_args().has("--test-ui"):
		checked_title = true
		check_for_patch()

func configure_launch(app: Node) -> bool:
	launch_app = app
	# Load after mounting an update so an older bootstrap can adopt this view.
	launch_view = load("res://patch_test/launch_update.gd").new()
	launch_view.name = "LaunchUpdate"
	launch_view.hide()
	add_child(launch_view)
	launch_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	launch_view.present_version(str(ProjectSettings.get_setting("application/config/version", embedded_version)), embedded_build_date)
	launch_view.sound_requested.connect(app.toggle_sound)
	launch_view.settings_requested.connect(app.open_launch_settings)
	launch_view.primary_requested.connect(primary_action)
	launch_view.secondary_requested.connect(close_popup)
	launch_view.notes_requested.connect(show_installed_version_notes)
	sync_launch_sound()
	render_phase()
	launch_view.set_progress(progress_bar.value / 100.0)
	if system_patch_job >= 0:
		show_popup.call_deferred()

	return consume_launch_update_resume()


func consume_launch_update_resume() -> bool:
	resume_opening_position = 0.0
	var receipt := ConfigFile.new()
	if receipt.load(LAUNCH_RESUME) != OK: return false
	discard(LAUNCH_RESUME)
	if receipt.get_value("update", "expires", 0) < Time.get_unix_time_from_system(): return false
	if receipt.get_value("update", "version", "") != ProjectSettings.get_setting("application/config/version"): return false
	if receipt.get_value("update", "commit", "") != ProjectSettings.get_setting("roxhistory/update/source_commit", ""): return false
	# Old updaters wrote a resume position. Every completed patch now starts
	# the same logo -> intro path, including that first upgrade into this build.
	return false


func show_installed_version_notes() -> void:
	if is_instance_valid(dialog.notes_panel): return
	var emulation := Input.emulate_mouse_from_touch
	var version := str(ProjectSettings.get_setting("application/config/version", embedded_version))
	dialog.show_notes(version)
	if is_instance_valid(dialog.notes_panel):
		# History buttons use emulated mouse input on Android.
		Input.emulate_mouse_from_touch = true
		dialog.notes_panel.tree_exited.connect(func():
			Input.emulate_mouse_from_touch = emulation, CONNECT_ONE_SHOT)


func remember_launch_update() -> void:
	var receipt := ConfigFile.new()
	receipt.set_value("update", "version", candidate.version)
	receipt.set_value("update", "commit", candidate.commit)
	receipt.set_value("update", "opening_finished", false)
	receipt.set_value("update", "opening_position", 0.0)
	receipt.set_value("update", "replay_opening", true)
	receipt.set_value("update", "expires", Time.get_unix_time_from_system() + 600)
	if receipt.save(LAUNCH_RESUME) != OK:
		push_warning("Unable to write launch update resume receipt.")


func sync_launch_sound() -> void:
	if is_instance_valid(launch_view):
		launch_view.set_sound(bool(launch_app.settings.get_value("app", "sound", true)))


func show_popup() -> void:
	if defer_title_update: return
	if not popup.visible:previous_mouse_emulation = Input.emulate_mouse_from_touch
	if is_instance_valid(launch_view):
		dialog.hide()
		launch_view.show()
	else:
		Input.emulate_mouse_from_touch = true
		shade.show()
	popup.show()

func leave_title() -> void:
	defer_title_update = false
	title_active = false
	close_popup()

func close_popup()->void:
	if restart_pending:return
	if apk_selected and downloading:apk_bridge.cancel()
	_clear_system_patch()
	verification_generation += 1
	if popup.visible:
		request.cancel_request()
		discard(cache + "incoming.part")
	downloading=false
	checking_apk = false
	phase = Phase.IDLE
	progress_bar.hide()
	if popup.visible:Input.emulate_mouse_from_touch = previous_mouse_emulation
	popup.hide()
	shade.hide()
	if is_instance_valid(launch_view): launch_view.hide()

func _process(elapsed: float) -> void:
	advance_restart_countdown(elapsed)
	if apk_bridge and apk_selected:
		poll_apk()
	if phase==Phase.DOWNLOADING and not apk_selected:
		if system_patch_job >= 0:
			_poll_system_patch(elapsed)
			return
		var received:=request.get_downloaded_bytes()
		update_download_progress(received, transfer_size())
		if patch_download_stalled(received,Time.get_ticks_msec()):
			request.cancel_request()
			show_failure("30초 동안 게임 파일을 받지 못했습니다. 다시 시도해 주세요.")

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED] and downloading:
		# Android may suspend this process while DownloadManager keeps running.
		# Give it a fresh foreground idle window rather than timing background time.
		patch_last_progress_ms = Time.get_ticks_msec()

func advance_restart_countdown(seconds: float) -> void:
	if phase != Phase.READY or not restart_pending or apk_selected or restart_dispatched or restart_remaining < 0.0:return
	if is_instance_valid(launch_app) and not launch_app.application_active:return
	restart_remaining = maxf(0.0, restart_remaining - maxf(0.0, seconds))
	var shown := ceili(restart_remaining)
	if shown != restart_display_second:
		restart_display_second = shown
		render_phase()
	if restart_remaining <= 0.0:_restart_after_update()

func patch_download_stalled(received:int,now:int)->bool:
	# Response headers/elapsed wall time are not progress. Only new body bytes
	# restart the idle window; metadata and native APK transfers keep their policy.
	if received>patch_received:
		patch_received=received
		patch_last_progress_ms=now
	return now-patch_last_progress_ms>=PATCH_IDLE_TIMEOUT_MS

func update_download_progress(received: int, total: int) -> void:
	if total <= 0: return
	var downloaded := clampi(received, 0, total)
	progress_bar.value = minf(99.0, 100.0 * downloaded / float(total))
	progress_text.text = "%d%%  ·  %.1f / %.1f MB" % [
		floori(progress_bar.value), downloaded / 1000000.0, total / 1000000.0
	]
	if is_instance_valid(launch_view):
		launch_view.set_progress(progress_bar.value / 100.0)

func render_phase() -> void:
	update_button.disabled = false
	close_button.disabled = false
	match phase:
		Phase.CHECKING:
			dialog.render("업데이트 확인 중…","새 버전이 있는지 확인하고 있습니다.","","","",false,"닫기","")
		Phase.AVAILABLE:
			dialog.render("앱 업데이트" if apk_selected else "게임 업데이트","새 버전이 준비되었습니다.\n게임 파일을 다운로드할까요?",
				"다운로드 용량 %.1f MB"%(int(apk_candidate.size)/1000000.0) if apk_selected else transfer_summary(),
				str(installed_apk.version if apk_selected else ProjectSettings.get_setting("application/config/version",embedded_version))+"   →",apk_candidate.version if apk_selected else candidate.version,false,"나중에","다운로드" if apk_selected else "업데이트 받기")
		Phase.CURRENT:
			dialog.render("이미 최신 버전입니다","현재 버전으로 게임을 시작할 수 있습니다.","","","",false,"닫기","")
		Phase.DOWNLOADING:
			dialog.render("업데이트 다운로드 중","새 게임 파일을 받고 있습니다.\n잠시만 기다려 주세요.",transfer_summary() if not apk_selected else "","","",true,"","")
		Phase.VERIFYING:
			dialog.render("파일 확인 중…","내려받은 게임 파일을 확인하고 있습니다.","","","",true,"","")
		Phase.READY:
			dialog.render("업데이트 완료","새 버전을 적용한 뒤 로고와 인트로를 거쳐 게임을 시작합니다.",
				"%d초 후 자동으로 시작합니다. 터치하면 바로 시작합니다." % ceili(maxf(0.0,restart_remaining)) if failure_message.is_empty() else failure_message,
				"새 버전",candidate.version,false,"","게임 재실행",220.0)
		Phase.APK_READY:
			dialog.render("설치 준비 완료","Android 설치 화면에서 확인해 주세요.","설치 후 게임을 다시 열어 주세요.","새 앱 버전",apk_candidate.version,false,"나중에","설치하기")
		Phase.APK_PERMISSION:
			dialog.render("이 앱의 설치 허용이 필요합니다","설정에서 RoxHistory의 앱 설치를 허용해 주세요.","허용한 뒤 돌아와 설치할 수 있습니다.","","",false,"나중에","설정 열기")
		Phase.APK_INSTALLING:
			dialog.render("설치 확인 대기","Android 설치 화면에서 확인해 주세요.","설치 후 게임을 다시 열어 주세요.","","",false,"닫기","")
		Phase.APK_INSTALL_FAILED:
			dialog.render("앱을 설치하지 못했습니다",failure_message,"기존 앱에서 계속하거나 다시 시도할 수 있습니다.","","",false,"나중에","다시 시도")
		Phase.CHECK_FAILED, Phase.DOWNLOAD_FAILED:
			dialog.render("업데이트를 진행하지 못했습니다",failure_message,"연결 상태를 확인한 뒤 다시 시도해 주세요.","","",false,"닫기","다시 시도")
		_:
			dialog.render("게임 업데이트","","","","",false,"닫기","")

	if phase in [Phase.READY, Phase.APK_READY]:
		progress_bar.value = 100.0
		progress_text.text = "100%"
		if is_instance_valid(launch_view): launch_view.mark_verified()
	if is_instance_valid(launch_view):
		var secondary: String = close_button.get_node("Caption").text if apk_selected and close_button.visible else ""
		var message := status.text
		if not failure_message.is_empty(): message = failure_message
		launch_view.present(message, dialog.body.text,
			update_button.get_node("Caption").text if update_button.visible else "", secondary,
			true, not update_button.disabled)
		if phase == Phase.READY and launch_view.has_method("set_restart_countdown") and (restart_remaining >= 0.0 or not failure_message.is_empty()):
			launch_view.set_restart_countdown(restart_remaining,not failure_message.is_empty())


func check_for_patch() -> void:
	begin_manifest_check(channel_root+"latest.json")

func begin_manifest_check(url: String) -> bool:
	if not bool(ProjectSettings.get_setting("roxhistory/distribution/reset_patch_channel_enabled",false)): return false
	if downloading or restart_pending or phase==Phase.CHECKING:return false
	check_url = url
	candidate.clear()
	delta.clear()
	delta_fallback = false
	apk_selected = false
	failure_message = ""
	phase = Phase.CHECKING
	render_phase()
	check_status = "업데이트 확인 중…"
	request.cancel_request()
	request.download_file = ""
	request.body_size_limit = 8192
	checking_apk = false
	if checking_apk:
		request.timeout = 2.0
		if request.request(APK_CHANNEL)==OK:return true
		checking_apk = false
	return begin_pck_check()

func begin_pck_check() -> bool:
	if phase!=Phase.CHECKING:return false
	request.timeout = 4.0
	if request.request(check_url)==OK:return true
	show_failure()
	manifest_check_failed_to_start.emit()
	return false

func request_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if phase not in [Phase.CHECKING,Phase.DOWNLOADING] or (downloading and apk_selected):return
	if checking_apk:
		checking_apk = false
		apk_candidate = verified_apk_catalog(body) if result==HTTPRequest.RESULT_SUCCESS and code==200 else {}
		if apk_candidate.is_empty():
			# Reuse the request only after the current signal has unwound.
			call_deferred("begin_pck_check")
		else:
			apk_selected = true
			phase = Phase.AVAILABLE
			check_status = ""
			render_phase()
			if title_active:show_popup()
		return
	request.timeout = 30.0
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		show_failure()
		return
	if phase==Phase.CHECKING:
		var remote := verify_payload(body)
		if compatible(remote) and remote.get("version")==channel_base and remote.get("patch_available")==false:
			phase = Phase.CURRENT
		else:
			candidate = verified_manifest(body)
			if candidate.is_empty():
				show_failure("업데이트 정보의 서명 또는 호환성을 확인하지 못했습니다.")
				return
			phase = Phase.AVAILABLE if version_number(candidate.version)>version_number(cached.get("version",embedded_version)) else Phase.CURRENT
		check_status = ""
		if phase==Phase.AVAILABLE:
			delta = select_delta(candidate)
			envelope = body
			if title_active and not defer_title_update:
				show_popup()
				call_deferred("primary_action")
			elif not title_active:checked_title = false
		render_phase()
		return
	_finish_patch_download()


func release_title_update() -> void:
	defer_title_update = false
	if phase == Phase.AVAILABLE:
		show_popup()
		call_deferred("primary_action")
	elif phase in [Phase.DOWNLOADING, Phase.VERIFYING, Phase.READY, Phase.DOWNLOAD_FAILED,
		Phase.APK_READY, Phase.APK_PERMISSION, Phase.APK_INSTALLING, Phase.APK_INSTALL_FAILED]:
		show_popup()


func has_title_update() -> bool:
	return phase in [Phase.AVAILABLE, Phase.DOWNLOADING, Phase.VERIFYING, Phase.READY,
		Phase.DOWNLOAD_FAILED, Phase.APK_READY, Phase.APK_PERMISSION, Phase.APK_INSTALLING, Phase.APK_INSTALL_FAILED]


func _finish_patch_download() -> void:
	phase = Phase.VERIFYING
	update_download_progress(transfer_size(),transfer_size())
	render_phase()
	var generation := verification_generation
	# Allow a rendered frame before the synchronous file hash.
	await get_tree().process_frame
	await get_tree().process_frame
	if generation!=verification_generation or phase!=Phase.VERIFYING:return
	var incoming := cache + "incoming.part"
	if system_patch_job >= 0:
		var external := system_patch.path_for(system_patch_hash)
		if not delta.is_empty():
			incoming = external
		elif DirAccess.copy_absolute(external, incoming) != OK:
			show_failure("내려받은 업데이트를 게임 저장공간으로 옮기지 못했습니다.")
			return
	if not delta.is_empty():
		var reconstructed := cache+"incoming.full"
		if not valid_pack(incoming,delta) or not DELTA.reconstruct(incoming,pack_path(cached),reconstructed,int(candidate.size)):
			show_failure("차이 패치를 적용하지 못했습니다.")
			return
		if system_patch_job < 0: discard(incoming)
		incoming = reconstructed
	if not valid_pack(incoming,candidate):
		show_failure("다운로드한 파일의 크기 또는 해시가 일치하지 않습니다.")
		return
	_clear_system_patch()
	if DirAccess.rename_absolute(incoming,pack_path(candidate))!=OK or not save_index():
		show_failure("업데이트 파일을 저장하지 못했습니다.")
		return
	downloading = false
	restart_pending = true
	restart_remaining = AUTO_RESTART_SECONDS
	restart_display_second = -1
	restart_dispatched = false
	failure_message = ""
	check_status = ""
	phase = Phase.READY
	render_phase()

func primary_action() -> void:
	if phase==Phase.CHECK_FAILED:
		begin_manifest_check(check_url)
	elif apk_selected:
		match phase:
			Phase.AVAILABLE, Phase.DOWNLOAD_FAILED: start_apk_download()
			Phase.APK_READY, Phase.APK_INSTALL_FAILED:
				if not apk_bridge.allowed(android_activity):
					phase = Phase.APK_PERMISSION
				elif apk_bridge.install(android_activity):
					phase = Phase.APK_INSTALLING
				else:
					phase = Phase.DOWNLOAD_FAILED
					failure_message = "설치 파일을 다시 받아 주세요."
				render_phase()
			Phase.APK_PERMISSION: apk_bridge.openPermission(android_activity)
	elif phase in [Phase.AVAILABLE,Phase.DOWNLOAD_FAILED,Phase.READY]:
		download_patch()

func _restart_after_update() -> void:
	if restart_dispatched:return
	restart_dispatched = true
	restart_remaining = -1.0
	update_button.disabled = true
	if is_instance_valid(launch_view): launch_view.primary.disabled = true
	remember_launch_update()
	if not _request_native_restart():
		restart_dispatched = false
		failure_message = "게임을 다시 열지 못했습니다. 터치하여 다시 시도해 주세요."
		render_phase()

func _request_native_restart() -> bool:
	if OS.has_feature("android"):return OS.create_instance(PackedStringArray()) >= 0
	OS.set_restart_on_exit(true,OS.get_cmdline_args())
	get_tree().quit()
	return true


func download_patch() -> void:
	if restart_pending:
		_restart_after_update()
		return
	if downloading or candidate.is_empty() or phase not in [Phase.AVAILABLE,Phase.DOWNLOAD_FAILED]:return
	downloading = true
	phase = Phase.DOWNLOADING
	failure_message = ""
	check_status = ""
	update_download_progress(0,transfer_size())
	render_phase()
	request.timeout = 0.0
	patch_received=0
	patch_last_progress_ms=Time.get_ticks_msec()
	var item := candidate if delta.is_empty() else delta
	var url := channel_root + str(item.file)
	if _start_system_patch(url, str(item.sha256)):
		return
	_download_direct_patch()

func _download_direct_patch() -> void:
	var item := candidate if delta.is_empty() else delta
	var url := channel_root + str(item.file)
	request.download_file = cache+"incoming.part"
	request.body_size_limit = transfer_size()
	if request.request(url)!=OK:show_failure()


func _start_system_patch(url: String, file_hash: String) -> bool:
	if system_patch == null:
		return false
	var job := system_patch.enqueue(url, file_hash)
	if job < 0:
		return false
	system_patch_job = job
	system_patch_hash = file_hash
	system_patch_poll = 0.0
	var ticket := ConfigFile.new()
	ticket.set_value("download", "job", job)
	ticket.set_value("download", "sha256", file_hash)
	ticket.set_value("download", "manifest", envelope)
	if ticket.save(cache + "system-download.cfg") != OK:
		_clear_system_patch()
		return false
	return true


func _restore_system_patch() -> void:
	var ticket := ConfigFile.new()
	if ticket.load(cache + "system-download.cfg") != OK:
		return
	system_patch_job = int(ticket.get_value("download", "job", -1))
	system_patch_hash = str(ticket.get_value("download", "sha256", ""))
	var saved_envelope: Variant = ticket.get_value("download", "manifest", PackedByteArray())
	if not saved_envelope is PackedByteArray:
		_clear_system_patch()
		return
	var saved := verified_manifest(saved_envelope)
	if system_patch_job < 0 or saved.is_empty() or version_number(saved.version) <= version_number(cached.get("version", embedded_version)):
		_clear_system_patch()
		return
	var saved_delta := select_delta(saved)
	if system_patch_hash != saved.sha256 and system_patch_hash != saved_delta.get("sha256", ""):
		_clear_system_patch()
		return
	candidate = saved
	delta = saved_delta if system_patch_hash == saved_delta.get("sha256", "") else {}
	envelope = saved_envelope
	downloading = true
	phase = Phase.DOWNLOADING
	patch_received = 0
	patch_last_progress_ms = Time.get_ticks_msec()
	_poll_system_patch(0.0)
	render_phase()


func _poll_system_patch(elapsed: float) -> void:
	system_patch_poll -= elapsed
	if system_patch_poll > 0.0:
		return
	system_patch_poll = .25
	var info := system_patch.snapshot(system_patch_job)
	var stalled := patch_download_stalled(maxi(0,info.y),Time.get_ticks_msec())
	update_download_progress(patch_received, transfer_size())
	var foreground := not is_instance_valid(launch_app) or bool(launch_app.application_active)
	if not foreground: patch_last_progress_ms = Time.get_ticks_msec()
	match info.x:
		ANDROID_PATCH.SUCCESSFUL:
			_finish_patch_download()
		ANDROID_PATCH.PENDING, ANDROID_PATCH.RUNNING, ANDROID_PATCH.PAUSED:
			if stalled and foreground: _fallback_system_patch()
		_:
			if foreground: _fallback_system_patch()

func _fallback_system_patch() -> void:
	if system_patch_job < 0 or not downloading or phase != Phase.DOWNLOADING: return
	# Keep the same signed manifest/hash. A failed native job must never leave
	# the launch screen waiting forever; the existing HTTP timeout/failure and
	# delta-to-cumulative recovery policies still bound this fallback.
	_clear_system_patch()
	request.cancel_request()
	discard(cache+"incoming.part")
	patch_received = 0
	patch_last_progress_ms = Time.get_ticks_msec()
	request.timeout = 0.0
	update_download_progress(0,transfer_size())
	check_status = "다운로드 연결을 다시 시도하고 있습니다."
	_download_direct_patch()


func _clear_system_patch() -> void:
	if system_patch_job >= 0:
		system_patch.remove(system_patch_job)
		system_patch_job = -1
		system_patch_hash = ""
	discard(cache + "system-download.cfg")


func setup_apk_bridge() -> void:
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):return
	apk_bridge = Engine.get_singleton("JavaClassWrapper").wrap("com.roxhistory.notifications.GameApkUpdate")
	if not apk_bridge:return
	android_activity = Engine.get_singleton("AndroidRuntime").getActivity()
	if not android_activity:
		apk_bridge = null
		return
	var data: Variant = JSON.parse_string(apk_bridge.installed(android_activity))
	if data is Dictionary:installed_apk = data
	if str(apk_bridge.snapshot()).begins_with("installed:"):
		check_status = "앱 업데이트가 완료되었습니다."
	elif str(apk_bridge.snapshot()).begins_with("install_interrupted:"):
		check_status = "앱 설치를 완료하지 못했습니다."

func is_manifest_check_pending() -> bool:
	return phase==Phase.CHECKING

func verified_apk_catalog(body: PackedByteArray) -> Dictionary:
	var data := verify_payload(body)
	if data.get("schema")!=1 or data.get("kind")!="apk" or data.get("package")!=installed_apk.get("package"):
		return {}
	var syntax := RegEx.new()
	syntax.compile("^[0-9]{1,4}[.][0-9]{1,4}[.][0-9]{1,4}$")
	if not data.get("version") is String or syntax.search(data.version)==null:return {}
	syntax.compile("^[0-9a-f]{64}$")
	if not data.get("sha256") is String or syntax.search(data.sha256)==null:return {}
	syntax.compile("^[0-9a-f]{40}$")
	if not data.get("commit") is String or syntax.search(data.commit)==null:return {}
	for key in ["code","size","min_sdk"]:
		if not data.get(key) is float or data[key]!=floorf(data[key]) or data[key]<=0:return {}
	if data.code<=installed_apk.get("code",0) or data.size>800000000 or data.min_sdk>installed_apk.get("sdk",0):return {}
	if data.get("file")!="Roxhistory_%s.apk"%data.version or data.get("tag")!="v"+data.version:return {}
	if not data.get("signer") is String or data.signer.is_empty() or data.signer!=installed_apk.get("signer"):return {}
	if not data.get("abis") is Array or not data.abis.any(func(abi):return abi in installed_apk.get("abis",[])):return {}
	if apk_bridge and not apk_bridge.acceptCode(android_activity,int(data.code)):return {}
	return data

func start_apk_download() -> void:
	if downloading or apk_candidate.is_empty():return
	if not apk_bridge.download(android_activity,apk_candidate.version,int(apk_candidate.code),int(apk_candidate.size),apk_candidate.sha256):
		phase = Phase.DOWNLOAD_FAILED
		failure_message = "설치 파일을 받을 수 없습니다. 저장공간을 확인해 주세요."
	else:
		downloading = true
		phase = Phase.DOWNLOADING
		update_download_progress(0,int(apk_candidate.size))
	render_phase()

func poll_apk() -> void:
	var snapshot := str(apk_bridge.snapshot()).split(":")
	if snapshot.size()!=2:return
	if downloading:
		update_download_progress(int(snapshot[1]),int(apk_candidate.size))
		match snapshot[0]:
			"verifying":
				if phase!=Phase.VERIFYING:
					phase = Phase.VERIFYING
					render_phase()
			"ready":
				downloading = false
				phase = Phase.APK_READY
				render_phase()
			"download_failed","cancelled":
				show_failure("앱 파일을 내려받거나 검증하지 못했습니다.")
	elif phase==Phase.APK_PERMISSION:
		if apk_bridge.allowed(android_activity):
			phase = Phase.APK_READY
			render_phase()
		elif snapshot[0]=="permission_failed":
			phase = Phase.APK_INSTALL_FAILED
			failure_message = "설치 허용 설정을 열지 못했습니다."
			render_phase()
	elif phase==Phase.APK_INSTALLING and snapshot[0] in ["install_failed","install_cancelled"]:
		phase = Phase.APK_INSTALL_FAILED
		failure_message = "설치를 취소했습니다." if snapshot[0]=="install_cancelled" else "Android가 앱을 설치하지 못했습니다."
		render_phase()


func verify_payload(bytes:PackedByteArray) -> Dictionary:
	if bytes.is_empty():return {}
	var wrapper:Variant = JSON.parse_string(bytes.get_string_from_utf8())
	if not wrapper is Dictionary:return {}
	if not wrapper.get("payload") is String or not wrapper.get("signature") is String:return {}
	var payload := Marshalls.base64_to_raw(wrapper.payload)
	var signature := Marshalls.base64_to_raw(wrapper.signature)
	var key := CryptoKey.new()
	if key.load_from_string(TRUST.PATCH_PUBLIC_KEY,true) != OK:return {}
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(payload)
	if not Crypto.new().verify(HashingContext.HASH_SHA256,hash.finish(),signature,key):return {}
	var data:Variant = JSON.parse_string(payload.get_string_from_utf8())
	return data if data is Dictionary else {}

func compatible(data: Dictionary) -> bool:
	return data.get("base")==channel_base and data.get("base_commit")==channel_commit and data.get("runtime")==channel_runtime

func verified_manifest(bytes:PackedByteArray) -> Dictionary:
	var data:=verify_payload(bytes)
	if not compatible(data):return {}
	if not data.get("version") is String or not data.get("sha256") is String or not data.get("size") is float:return {}
	var regex := RegEx.new()
	regex.compile("^[0-9]{1,4}\\.[0-9]{1,4}\\.[0-9]{1,4}$")
	if regex.search(data.version)==null or version_number(data.version)<=version_number(channel_base):return {}
	regex.compile("^[0-9a-f]{64}$")
	if not data.get("commit") is String or data.commit.length()!=40:return {}
	if regex.search(data.sha256)==null or data.size<=0 or data.size>600000000 or data.size!=floorf(data.size):return {}
	if data.get("file") != "Roxhistory_%s_to_%s.pck"%[channel_base,data.version]:return {}
	return data

func select_delta(target: Dictionary) -> Dictionary:
	if cached.is_empty(): return {}
	if ProjectSettings.get_setting("application/config/version") != cached.version or ProjectSettings.get_setting("roxhistory/update/source_commit") != cached.commit:
		return {}
	var from_parts: PackedStringArray = cached.version.split(".")
	var to_parts: PackedStringArray = target.version.split(".")
	var distance := int(to_parts[2])-int(from_parts[2])
	if from_parts[0] != to_parts[0] or from_parts[1] != to_parts[1] or distance not in [1,2,3]: return {}
	var entries: Variant = target.get("deltas",[])
	if not entries is Array or entries.size()>3: entries = []
	var options: Array = entries.duplicate()
	options.append(target.get("delta"))
	var pattern := RegEx.create_from_string("^[0-9a-f]{64}$")
	for item: Variant in options:
		if not item is Dictionary: continue
		if item.get("from_version") != cached.version or item.get("from_commit") != cached.commit or item.get("from_sha256") != cached.sha256:
			continue
		if item.get("file") != "Roxhistory_%s_%s_to_%s.rdx"%[channel_base,cached.version,target.version]: continue
		if not item.get("sha256") is String or not pattern.search(item.sha256): continue
		if not item.get("size") is float or item.size != floorf(item.size) or item.size < 12 or item.size > target.size*.8: continue
		return item.duplicate()
	return {}

func transfer_size() -> int:
	return int(candidate.get("size",0) if delta.is_empty() else delta.size)

func transfer_summary() -> String:
	var kind := "현재 버전용 차이 패치" if not delta.is_empty() else ("Windows 기준 누적 패치" if windows_channel else "APK 기준 누적 패치")
	return "%s · %.2f MB"%[kind,transfer_size()/1000000.0]

func version_number(version:String) -> int:
	var parts:=version.split(".")
	return int(parts[0])*100000000+int(parts[1])*10000+int(parts[2])

func pack_path(manifest:Dictionary) -> String:
	return cache + manifest.sha256 + ".pck"

func valid_pack(path:String,manifest:Dictionary) -> bool:
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null:return false
	var length:=file.get_length()
	file.close()
	return length==int(manifest.size) and FileAccess.get_sha256(path)==manifest.sha256

func save_index() -> bool:
	var file:=FileAccess.open(index + ".part",FileAccess.WRITE)
	if file==null:return false
	file.store_buffer(envelope)
	var ok:=file.get_error()==OK
	file.close()
	return ok and DirAccess.rename_absolute(index + ".part",index)==OK

func mount_cached() -> bool:
	if cached.is_empty() or not ProjectSettings.load_resource_pack(pack_path(cached),true):return false
	ProjectSettings.set_setting("application/config/version",cached.version)
	ProjectSettings.set_setting("roxhistory/update/source_commit",cached.commit)
	return true

func show_failure(message := "") -> void:
	_clear_system_patch()
	discard(cache+"incoming.full")
	if downloading and not delta.is_empty() and not delta_fallback:
		delta_fallback = true
		delta.clear()
		discard(cache+"incoming.part")
		downloading = false
		phase = Phase.AVAILABLE
		render_phase()
		call_deferred("retry_cumulative")
		return
	var download_failed := downloading
	phase = Phase.DOWNLOAD_FAILED if download_failed else Phase.CHECK_FAILED
	downloading = false
	request.timeout = 30.0
	discard(cache+"incoming.part")
	failure_message = message
	if failure_message.is_empty():
		failure_message = "게임 파일을 내려받지 못했습니다." if download_failed else "새 버전 정보를 가져오지 못했습니다."
	check_status = failure_message
	render_phase()


func retry_cumulative() -> void:
	if phase == Phase.AVAILABLE and delta_fallback: download_patch()

func discard(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
