extends ColorRect
signal return_to_result
const Playback = preload("res://scripts/chapter_record_playback.gd")
const VISUAL := "res://assets/video/chapter-five/closing_visual.ogv"
const MIX := "res://assets/video/chapter-five/closing_mix.ogg"
var app
var video := VideoStreamPlayer.new()
var playback: Playback
var speaker: DemoButton
var creation_note:Label
var done := false
var last_position := -1.
var stalled := 0.

func _ready() -> void:
	color = Color.BLACK
	z_index = 100
	app.sync_audio()
	add_child(video)
	video.expand = true
	video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	start.call_deferred()

func start() -> void:
	if done or not is_inside_tree():return
	if not ResourceLoader.exists(VISUAL) or not ResourceLoader.exists(MIX):
		finish(false)
		return
	video.stream = load(VISUAL)
	if video.stream == null or load(MIX) == null:
		finish(false)
		return
	speaker = app.button(self,"",toggle)
	speaker.custom_minimum_size = Vector2.ZERO
	speaker.size = Vector2(56,56)
	app.install_speaker_icon(speaker,true)
	app.update_speaker_icon(speaker,app.settings.get_value("app","sound",true))
	for state in ["normal","hover","pressed","focus"]:speaker.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	playback = Playback.new(video,app,5,true)
	playback.add_skip_control(self,app,request_skip,Vector2(176,76))
	playback.add_fast_forward(self,app,Rect2(0,0,152,76),0.,true)
	playback.add_first_view_overlay(self)
	creation_note=app.label(self,"곰 부족과 사슴 부족의 전투와 통합은 게임을 위해 창작한 이야기입니다.",24,Color("fff3d6"))
	creation_note.add_theme_color_override("font_outline_color",Color("191511"))
	creation_note.add_theme_constant_override("outline_size",6)
	creation_note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	creation_note.hide()
	playback.completed.connect(finish.bind(true))
	resized.connect(layout)
	layout()
	video.play()
	if not video.is_playing():finish(false)

func layout() -> void:
	playback.layout_first(size,Vector2(1280,720),speaker)
	creation_note.scale=Vector2.ONE*(video.size.x/1280.)
	creation_note.size=Vector2(1280,44)
	creation_note.position=Vector2(video.position.x,playback.bar303.caption_bottom()-creation_note.size.y*creation_note.scale.y)

func toggle() -> void:
	app.toggle_sound()
	app.update_speaker_icon(speaker,app.settings.get_value("app","sound",true))

func _process(delta: float) -> void:
	if done or not playback:return
	playback.set_suspended(app.modal or not app.application_active)
	playback.tick(delta)
	if not done:creation_note.visible=playback.held309
	if done or playback.suspended or playback.user_paused or playback.held309 or playback.bar303.pending_cut>=0.:return
	stalled = stalled + delta if last_position == video.stream_position else 0.
	last_position = video.stream_position
	if not video.is_playing() or stalled > 3.:finish(false)

func request_skip() -> void:
	if done or app.modal:return
	playback.set_suspended(true)
	app.story_prompt("cinema","영상을 건너뛸까요?","해동도감에서 다시 볼 수 있습니다.",[
		{"text":"계속 보기","action":app.close_modal},
		{"text":"건너뛰기","action":confirm_skip,"primary":true}
	],false,true,false,Vector2(510,270))

func confirm_skip() -> void:
	app.close_modal()
	finish(false)

func finish(completed: bool) -> void:
	if done:return
	done = true
	if playback:
		playback.set_suspended(true)
		playback._stop_audio()
	video.stop()
	hide()
	return_to_result.emit()
	queue_free()
