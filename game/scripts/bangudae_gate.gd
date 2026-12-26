extends ColorRect

# One entry per dungeon, not per room. Unlock/attempt policy stays with its owner.
const ENTRIES := {
	"bangudae":{"video":"res://assets/video/bangudae/gate.ogv",
	"sound":"res://assets/video/bangudae/gate_mix.ogg",
	"seen":"bangudae_intro306_seen","length":81.375,"chapter":4,"title":"반구대 돌문 개방"}
}
var spec:Dictionary
var replay_only:=false
var destination:Callable
var origin:String
var source_model

static func seen(state:Dictionary,id:String)->bool:
	return ENTRIES.has(id) and state.get(ENTRIES[id].seen,false)==true

static func enter(owner,id:String,official:bool,continuation:Callable,resuming:=false)->void:
	if owner.modal or is_instance_valid(owner.gate) or not owner.application_active:return
	if not official or resuming or not ENTRIES.has(id) or seen(owner.model.state,id):
		continuation.call()
		return
	launch(owner,id,false,continuation)

static func replay(owner,id:String)->void:
	if owner.modal or is_instance_valid(owner.gate) or not owner.application_active:return
	if owner.screen!="relic_codex" or not seen(owner.model.state,id):return
	launch(owner,id,true,Callable())

static func launch(owner,id:String,readonly:bool,continuation:Callable)->void:
	var view=new()
	view.app=owner
	view.source_model=owner.model
	view.origin=owner.screen
	view.spec=ENTRIES[id]
	view.replay_only=readonly
	view.destination=continuation
	owner.gate=view
	if owner.screen=="play":
		owner.gestures.clear()
		if is_instance_valid(owner.joystick):owner.joystick.clear()
		owner.world.player.direction=Vector2.ZERO
		owner.world.player.presentation_paused=true
	owner.modal=true
	owner.sync_audio()
	owner.ui.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

var app
var movie := VideoStreamPlayer.new()
var mix := AudioStreamPlayer.new()
var closing := false
var stalled := 0.
var previous := 0.
const StoryBar=preload("res://scripts/story_bar303.gd")
var bar=StoryBar.new()
var held:=false
var guarded_until:=0

func _ready():
	name="BangudaeGate"
	color=Color("07090d")
	mouse_filter=MOUSE_FILTER_STOP
	z_index=200
	movie.expand=true
	movie.mouse_filter=MOUSE_FILTER_IGNORE
	movie.loop=false
	mix.bus=&"SFX"
	add_child(movie)
	add_child(mix)
	resized.connect(fit)
	bar.setup(self,app.reduced_ui_motion(),skip,replay_only)
	bar.seek_to.connect(seek)
	guarded_until=Time.get_ticks_msec()+300
	fit()
	begin.call_deferred()

func fit():
	var frame:=StoryBar.picture_rect(size)
	movie.size=frame.size
	movie.position=frame.position
	if bar.is_inside_tree():bar.fit(StoryBar.screen_bounds(size))

func begin():
	if closing or not is_inside_tree():return
	if not ResourceLoader.exists(spec.video) or not ResourceLoader.exists(spec.sound):
		finish(false)
		return
	movie.stream=load(spec.video)
	mix.stream=load(spec.sound)
	if not movie.stream or not mix.stream:
		finish(false)
		return
	movie.finished.connect(ended)
	movie.play()
	mix.play()
	mix.stream_paused=true
	if not movie.is_playing():finish(false)

func ended():
	if closing or held:return
	if previous>=spec.length-.5:hold()
	else:finish(false)

func hold():
	held=true
	guarded_until=Time.get_ticks_msec()+350
	mix.stop()
	if movie.is_playing():
		if movie.stream_position<spec.length-.12:movie.stream_position=spec.length-.08
		movie.paused=true
	bar.update_time(1.,0.)

func skip():
	if closing or not movie.stream or Time.get_ticks_msec()<guarded_until:return
	if not app.application_active or is_instance_valid(app.overlay):return
	if held:finish(true)
	else:hold()

func seek(value:float):
	if closing or not replay_only or not movie.stream or not app.application_active or is_instance_valid(app.overlay):return
	if value>=.999:
		hold()
		return
	held=false
	previous=clampf(value,0.,1.)*spec.length
	stalled=0.
	if not movie.is_playing():movie.play()
	movie.paused=false
	movie.stream_position=previous
	mix.play(previous)
	bar.update_time(value,0.)

func _process(dt):
	if closing or held or not movie.stream:return
	var suspended=not app.application_active or is_instance_valid(app.overlay)
	movie.paused=suspended
	mix.stream_paused=suspended or movie.stream_position<=0.
	if suspended:return
	# The renderer can block during first shader creation or a focus change.
	# Keep the separate SFX track on the authored video timeline.
	var pos:=movie.stream_position
	if pos>0. and pos<spec.length-.06:
		if not mix.playing:mix.play(pos)
		elif absf(mix.get_playback_position()-pos)>.085:mix.seek(pos)
	if pos>=spec.length-.042:
		hold()
		return
	bar.update_time(pos/spec.length,dt)
	stalled=stalled+dt if is_equal_approx(previous,movie.stream_position) else 0.
	previous=movie.stream_position
	if stalled>3.:finish(false)

func finish(success):
	if closing:return
	closing=true
	movie.stop()
	mix.stop()
	hide()
	if not is_instance_valid(app) or app.gate!=self:
		queue_free()
		return
	var same:bool=app.model==source_model and app.screen==origin
	if same and success and not replay_only:
		var next=app.model.state.duplicate(true)
		next[spec.seen]=true
		next.bangudae_gate_seen=true
		if not app.model.commit(next):app.toast("영상 기록을 저장하지 못했습니다.")
	elif same and not success:
		app.toast("영상을 재생하지 못했습니다.")
	app.gate=null
	if not is_instance_valid(app.overlay):app.close_modal(false)
	var action=destination
	destination=Callable()
	queue_free()
	if same and not replay_only and not app.modal and action.is_valid():action.call()

func _exit_tree():
	movie.stop()
	mix.stop()
