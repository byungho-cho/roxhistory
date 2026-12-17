extends ColorRect

const FILM = "res://assets/video/bangudae/gate_open.ogv"
const SOUND = "res://assets/video/bangudae/gate_open_sfx.ogg"
var app
var movie := VideoStreamPlayer.new()
var mix := AudioStreamPlayer.new()
var closing := false
var stalled := 0.
var previous := 0.
var elapsed := 0.

func _ready():
	name="BangudaeGate"
	color=Color("07090d")
	mouse_filter=MOUSE_FILTER_STOP
	z_index=90
	movie.expand=true
	movie.mouse_filter=MOUSE_FILTER_IGNORE
	movie.loop=false
	mix.bus=&"SFX"
	add_child(movie)
	add_child(mix)
	resized.connect(fit)
	var button:=QuestRewards.art_button(app,self,"GateSkip",Rect2(0,0,145,54),skip,"")
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.position=size-Vector2(173,74)
	button.text="건너뛰기"
	button.add_theme_font_override("font",FigmaArt.BODY)
	button.add_theme_font_size_override("font_size",21)
	for state in ["normal","hover","pressed","focus"]:
		button.add_theme_stylebox_override(state,VillageHudArt.panel(Color("171411bb"),12))
	fit()
	begin.call_deferred()

func fit():
	var extent:=Vector2(16,9)*minf(size.x/16.,size.y/9.)
	movie.size=extent
	movie.position=(size-extent)*.5
	if has_node("GateSkip"):$GateSkip.position=size-Vector2(173,74)

func begin():
	if closing or not is_inside_tree():return
	if not ResourceLoader.exists(FILM) or not ResourceLoader.exists(SOUND):
		finish(false)
		return
	movie.stream=load(FILM)
	mix.stream=load(SOUND)
	if not movie.stream or not mix.stream:
		finish(false)
		return
	movie.finished.connect(ended)
	movie.play()
	mix.play()
	mix.stream_paused=true
	if not movie.is_playing():finish(false)

func ended():
	finish(previous>7.5 or elapsed>7.75)

func skip():
	if app.application_active and not is_instance_valid(app.overlay):finish(true)

func _process(dt):
	if closing or not movie.stream:return
	var suspended=not app.application_active or is_instance_valid(app.overlay)
	movie.paused=suspended
	mix.stream_paused=suspended or movie.stream_position<=0.
	if suspended:return
	# The renderer can block during first shader creation or a focus change.
	# Keep the separate SFX track on the authored video timeline.
	var pos:=movie.stream_position
	if pos>0. and pos<7.94:
		if not mix.playing:mix.play(pos)
		elif absf(mix.get_playback_position()-pos)>.085:mix.seek(pos)
	elapsed+=dt
	stalled=stalled+dt if is_equal_approx(previous,movie.stream_position) else 0.
	previous=movie.stream_position
	if stalled>2. or elapsed>10.:finish(false)

func finish(success):
	if closing:return
	closing=true
	movie.stop()
	mix.stop()
	if success:
		var next=app.model.state.duplicate(true)
		next.bangudae_gate_seen=true
		if not app.model.commit(next):app.toast("돌문 영상 기록을 저장하지 못했습니다.")
	else:
		app.toast("돌문 영상을 재생하지 못했습니다.")
	if not is_instance_valid(app.overlay):app.close_modal(false)
	hide()
	queue_free()

func _exit_tree():
	movie.stop()
	mix.stop()
