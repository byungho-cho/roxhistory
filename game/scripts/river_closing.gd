extends ColorRect
signal return_to_result
const Playback = preload("res://scripts/chapter_record_playback.gd")
const VISUAL := "res://assets/video/chapter-five/closing_visual.ogv"
const MIX := "res://assets/video/chapter-five/closing_mix.ogg"
var app
var video := VideoStreamPlayer.new()
var playback: Playback
var speaker: DemoButton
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
	playback.add_skip_control(self,app,finish.bind(false),Vector2(176,76))
	playback.add_fast_forward(self,app,Rect2(0,0,152,76),0.,true)
	playback.add_first_view_overlay(self)
	playback.completed.connect(finish.bind(true))
	resized.connect(layout)
	layout()
	video.play()
	if not video.is_playing():finish(false)

func layout() -> void:
	playback.layout_first(size,Vector2(1280,720),speaker)
	# The authored title and disclaimer occupy the upper corners.
	video.size = Vector2(1280,720)*minf(size.x/1280.,size.y/720.)
	video.position = (size-video.size)*.5
	if speaker.position.y+speaker.size.y > video.position.y:
		speaker.position.y = maxf(speaker.position.y,video.position.y+video.size.y*.105)
	if playback.skip.position.y+playback.skip.size.y > video.position.y:
		playback.skip.position.x = minf(playback.skip.position.x,video.position.x+video.size.x*.70-playback.skip.size.x)
	playback.first_control_shade.hide()

func toggle() -> void:
	app.toggle_sound()
	app.update_speaker_icon(speaker,app.settings.get_value("app","sound",true))

func _process(delta: float) -> void:
	if done or not playback:return
	playback.set_suspended(app.modal or not app.application_active)
	playback.tick(delta)
	if playback.suspended or playback.user_paused or done:return
	stalled = stalled + delta if last_position == video.stream_position else 0.
	last_position = video.stream_position
	if not video.is_playing() or stalled > 3.:finish(false)

func finish(completed: bool) -> void:
	if done:return
	done = true
	if playback:
		playback.set_suspended(true)
		playback._stop_audio()
	video.stop()
	if completed:
		var card = app.show_record_credits(5,true)
		await card.read_finished
		card.reveal_destination()

	hide()
	return_to_result.emit()
	queue_free()
