extends ColorRect

const Record := preload("res://scripts/forest_record.gd")
const Playback := preload("res://scripts/chapter_record_playback.gd")
var app
var chapter_number := 2
var video := VideoStreamPlayer.new()
var playback: Playback
var speaker: DemoButton
static func intro_key(number:int) -> String:
	return "river_intro_seen" if number==5 else "hunt_intro_seen_%d"%number

static func offered(state:Dictionary,number:int) -> bool:
	return state.get(intro_key(number),false)==true or (number==2 and Record.watched(state))
var closing := false

func _ready() -> void:
	color = Color.BLACK
	z_index = 10
	var source:=Playback.video_path(chapter_number)
	if chapter_number!=6 or ResourceLoader.exists(source):
		video.stream=load(source)
	elif FileAccess.file_exists(source):
		var movie:=VideoStreamTheora.new()
		movie.file=source
		video.stream=movie
	if not video.stream:
		app.toast("영상을 열지 못했어요.")
		queue_free()
		return
	get_parent().set_process(false)
	get_parent().wildlife.pause(true)
	app.sync_audio()
	video.expand = true
	video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(video)
	speaker = app.button(self,"",toggle)
	speaker.custom_minimum_size = Vector2.ZERO
	speaker.size = Vector2(56,56)
	app.install_speaker_icon(speaker, true)
	app.update_speaker_icon(speaker,app.settings.get_value("app","sound",true))
	for key in ["normal","hover","pressed","focus"]: speaker.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	playback = Playback.new(video, app, chapter_number)
	playback.add_skip_control(self,app,request_skip,Vector2(176,76))
	playback.add_fast_forward(self,app,Rect2(0,0,152,76),0.,true)
	playback.add_first_view_overlay(self)
	playback.completed.connect(finish.bind(true))
	resized.connect(layout)
	layout()
	video.play()

func toggle() -> void:
	app.toggle_sound()
	app.update_speaker_icon(speaker,app.settings.get_value("app","sound",true))

func layout() -> void:
	playback.layout_first(size,Vector2(1280,720),speaker)
	if chapter_number==6:
		speaker.position.x=maxf(0.,playback.skip.position.x+playback.skip.size.x-speaker.size.x-24.)
		speaker.position.y=playback.skip.position.y+playback.skip.size.y+4.

func _process(delta: float) -> void:
	if closing or not playback: return
	playback.set_suspended(app.modal or not app.application_active)
	playback.tick(delta)

func request_skip() -> void:
	if closing or app.modal: return
	playback.set_suspended(true)
	app.story_prompt("film","%s 시청을 종료할까요?" % preload("res://scripts/dawn158.gd").TITLES[chapter_number-1], "사냥터의 ‘이야기 다시보기’에서 다시 볼 수 있어요.", [
		{"text":"취소","action":app.close_modal},
		{"text":"확인","action":finish.bind(false),"primary":true}
	],false,true,false,Vector2(510,270))

func finish(completed: bool) -> void:
	if closing: return
	closing = true
	var awarded: bool = completed and chapter_number == 2 and app.forest_entry_unlocked() and not Record.watched(app.model.state) and Record.complete(app.model)
	if not offered(app.model.state,chapter_number):
		var next:Dictionary=app.model.state.duplicate(true)
		next[intro_key(chapter_number)]=true
		if not app.model.commit(next):app.toast("시청 기록을 저장하지 못했어요.")
	var show_card:=completed and chapter_number not in [2,6] # Chapter 2 includes the credits.
	var card = app.show_record_credits(chapter_number) if show_card else null
	if show_card: await card.read_finished
	if app.modal: app.close_modal()
	video.stop()
	var preview := get_parent()
	preview.set_process(true)
	preview.wildlife.pause(false)
	hide()
	name = "ForestFilmClosing"
	app.sync_audio()
	if show_card:
		card.reveal_destination()
		await card.dismissed
	if completed and chapter_number==2:
		if awarded: app.show_craft_reward("forest")
		elif chapter_number == 2 and app.forest_entry_unlocked() and not Record.watched(app.model.state):
			app.show_error("시청 기록과 보상을 저장하지 못했습니다.")
	if chapter_number<=4:app.dawn158.select(chapter_number)
	queue_free()
