extends Node
## Keep this entry free of game/battle/codex dependencies.
const BACKEND := "res://scenes/game.tscn"
const TITLE_END := 4.8
var movie: VideoStreamPlayer
var poster: TextureRect
var updates
var check_done := false
var check_started := false
var brush_seen := false
var resume_finished := false
var resume_position := 0.0
var backend_requested := false
var failed := false
var handed_off := false
var first_frame_ms := -1
var application_active := true
var video_layer: CanvasLayer

func _ready() -> void:
	get_tree().auto_accept_quit=false
	get_tree().quit_on_go_back=false
	# Keep the decoder in the tree during handoff: reparenting a video resets it.
	video_layer=CanvasLayer.new();video_layer.layer=0
	add_child(video_layer)
	poster=TextureRect.new();video_layer.add_child(poster)
	poster.texture=preload("res://assets/ui/haedongrok-launch/opening-first.png")
	poster.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	poster.stretch_mode=TextureRect.STRETCH_SCALE
	poster.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	movie=VideoStreamPlayer.new();video_layer.add_child(movie)
	movie.expand=true;movie.bus=&"SFX";movie.mouse_filter=Control.MOUSE_FILTER_IGNORE
	movie.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	movie.stream=load("res://assets/ui/haedongrok-launch/opening.ogv")
	# Honor the saved sound choice before the backend owns the audio buses.
	var prefs:=ConfigFile.new()
	prefs.load("user://tests/preferences.cfg" if "--test-ui" in OS.get_cmdline_user_args() else "user://preferences.cfg")
	movie.volume_db=-2.0 if prefs.get_value("app","sound",true) else -80.0
	movie.play()
	_start_loading.call_deferred()

func _start_loading() -> void:
	if DisplayServer.get_name()=="headless": await get_tree().process_frame
	else: await RenderingServer.frame_post_draw
	first_frame_ms=Time.get_ticks_msec()
	load("res://scripts/launch_patch_runtime.gd").install(get_tree())
	updates=get_node("/root/PatchBootstrap/Overlay")
	updates.defer_title_update=true
	resume_finished=updates.consume_launch_update_resume()
	resume_position=updates.resume_opening_position
	if resume_finished or resume_position>=TITLE_END:
		brush_seen=true
		movie.stream_position=TITLE_END
		_hold_title()
		if resume_finished:movie.stop()
	updates.request.request_completed.connect(_manifest_completed)
	updates.manifest_check_failed_to_start.connect(_check_finished)
	check_started=true
	if updates.has_title_update() or "--test-ui" in OS.get_cmdline_user_args() or not ProjectSettings.get_setting("roxhistory/distribution/reset_patch_channel_enabled",false):
		check_done=true
	else:
		updates.title_active=true;updates.checked_title=true
		if not updates.begin_manifest_check(updates.channel_root+"latest.json?check="+str(Time.get_unix_time_from_system())):
			check_done=true
	backend_requested=ResourceLoader.load_threaded_request(BACKEND,"PackedScene")==OK
	if not backend_requested:_fail()

func _manifest_completed(_result:int,_code:int,_headers:PackedStringArray,_body:PackedByteArray)->void:
	if not updates.is_manifest_check_pending():check_done=true
func _check_finished()->void:check_done=true

func _process(_delta:float) -> void:
	if movie.stream_position>=TITLE_END:
		brush_seen=true;_hold_title()
	if failed or not backend_requested or handed_off:return
	var status:=ResourceLoader.load_threaded_get_status(BACKEND)
	if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
	if status!=ResourceLoader.THREAD_LOAD_LOADED:
		_fail();return
	var scene=ResourceLoader.load_threaded_get(BACKEND)
	if scene==null:_fail();return
	handed_off=true
	var app=scene.instantiate()
	app.early_opening=movie
	app.early_video_layer=self
	app.early_launch=true
	app.application_active=application_active
	app.early_resume_finished=resume_finished
	app.early_resume_position=resume_position
	app.opening_brush_seen=brush_seen
	app.title_check_attempted=check_started
	app.title_initial_update_done=check_done
	app.title_update_in_flight=not check_done
	# Main takes control in place; do not replay or seek this decoder.
	name="LaunchEntryFinished";app.name="RoxHistory"
	get_parent().add_child(app)
	get_tree().current_scene=app
	ProjectSettings.set_setting("roxhistory/launch/first_frame_ms",first_frame_ms)
	ProjectSettings.set_setting("roxhistory/launch/backend_ready_ms",Time.get_ticks_msec())
	# Stay as the decoder's owner until Main leaves the title, without processing.
	set_process(false);set_process_input(false)

func _hold_title()->void:
	poster.texture=preload("res://assets/ui/haedongrok-launch/opening-complete.png")
	movie.paused=true;movie.hide()
	if movie.stream_position>TITLE_END:movie.stream_position=TITLE_END

func _input(event:InputEvent)->void:
	if handed_off or failed or not application_active:return
	var pressed:bool=(event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed)
	if pressed and movie.stream_position<4.0:
		movie.stream_position=4.0
		get_viewport().set_input_as_handled()

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and not handed_off:
		if backend_requested:ResourceLoader.load_threaded_get(BACKEND)
		get_tree().quit();return
	if not is_instance_valid(movie) or handed_off:return
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		application_active=false;movie.paused=true
	elif what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN]:
		application_active=true;movie.paused=brush_seen

func _fail()->void:
	failed=true;movie.paused=true
	var message:=Label.new();poster.add_child(message)
	message.text="게임 자료를 불러오지 못했습니다. 앱을 다시 실행해 주세요."
	message.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	message.add_theme_color_override("font_color",Color("49321e"))
