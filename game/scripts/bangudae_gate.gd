extends ColorRect

# One entry per dungeon, not per room. Unlock/attempt policy stays with its owner.
const ENTRIES := {
	"bangudae":{"video":"gate.ogv",
	"sound":"gate_mix.ogg",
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
	if not owner.packs.ready_for(owner.packs.BANGUDAE):
		var previous=owner.model
		var screen=owner.screen
		owner.packs.ask(owner.packs.BANGUDAE,func():
			if not is_instance_valid(owner) or owner.model!=previous or owner.screen!=screen:return
			if readonly:replay(owner,id)
			elif continuation.is_valid():enter(owner,id,GameState.gate_ready(owner.model.state),continuation,not owner.model.state.get("dungeon_run",{}).is_empty()))
		return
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

var tap=preload("res://scripts/film_tap.gd").new()
func toggle_movie():
	if closing or held or confirming or bar.pointer!=-1 or not app.application_active or is_instance_valid(app.overlay):return
	if bar.pending_cut>=0.:
		if tap.show_play:jump(bar.pending_cut/spec.length)
		else:tap.show_play=true
		return
	bar.cancel_hold()
	tap.show_play=not tap.show_play
	movie.paused=tap.show_play
	mix.stream_paused=tap.show_play or movie.stream_position<=0.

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
	add_child(tap)
	tap.pressed.connect(toggle_movie)
	resized.connect(fit)
	bar.setup(self,app.reduced_ui_motion(),skip,replay_only)
	bar.refit_requested.connect(fit)
	bar.seek_to.connect(seek)
	bar.speed_changed.connect(func(rate):
		movie.speed_scale=rate
		mix.pitch_scale=rate)
	bar.add_skip(app,finish.bind(true),freeze,"해동도감에서 다시 볼 수 있습니다.")
	guarded_until=Time.get_ticks_msec()+300
	fit()
	begin.call_deferred()

func fit():
	var frame:=StoryBar.picture_rect(size)
	movie.size=frame.size
	movie.position=frame.position
	if bar.is_inside_tree():
		bar.fit(StoryBar.screen_bounds(size))
		tap.reserve_footer(bar)

func begin():
	if closing or not is_inside_tree():return
	movie.stream=app.packs.video(app.packs.extra_path(app.packs.BANGUDAE,spec.video))
	mix.stream=app.packs.audio(app.packs.extra_path(app.packs.BANGUDAE,spec.sound))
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
	tap.show_play=false
	bar.cancel_hold()
	held=true
	bar.skip_button.hide()
	guarded_until=Time.get_ticks_msec()+350
	mix.stop()
	if movie.is_playing():
		if movie.stream_position<spec.length-.12:movie.stream_position=spec.length-.08
		movie.paused=true
	bar.update_time(1.,0.)

var confirming=false
func freeze(active):
	confirming=active
	movie.paused=held or active or tap.show_play or bar.pending_cut>=0.
	mix.stream_paused=movie.paused

func skip():
	if closing or not movie.stream or (bar.pending_cut<0. and Time.get_ticks_msec()<guarded_until):return
	if not app.application_active or is_instance_valid(app.overlay):return
	if held:finish(true);return
	guarded_until=Time.get_ticks_msec()+200
	if bar.pending_cut>=0.:
		if bar.pending_cut>=spec.length:finish(true)
		else:jump(bar.pending_cut/spec.length)
		return
	var at=StoryBar.next_cut([9.5,15.25,22.25,31.,38.75,44.5,53.25,59.75,66.25],movie.stream_position)
	bar.pending_cut=spec.length if at<0. else at
	tap.show_play=false
	movie.paused=true
	mix.stream_paused=true
	movie.stream_position=StoryBar.read_frame(movie.stream_position,bar.pending_cut)
	bar.update_time(movie.stream_position/spec.length,0.)
	if at<0.:bar.skip_button.hide()

func seek(value:float):
	if closing or not replay_only or not movie.stream or not app.application_active or is_instance_valid(app.overlay):return
	jump(value)

func jump(value):
	if bar.pending_cut>=0.:tap.show_play=false
	bar.pending_cut=-1.
	if value>=.999:
		hold()
		return
	held=false
	bar.skip_button.show()
	previous=clampf(value,0.,1.)*spec.length
	stalled=0.
	if not movie.is_playing():movie.play()
	movie.paused=tap.show_play
	movie.stream_position=previous
	mix.play(previous)
	mix.stream_paused=tap.show_play
	bar.update_time(value,0.)

func _process(dt):
	if closing or held or not movie.stream:return
	if not confirming and app.application_active and not is_instance_valid(app.overlay) and bar.read_elapsed(dt,tap):
		jump(bar.pending_cut/spec.length)
		return
	var suspended=confirming or bar.pending_cut>=0. or tap.show_play or not app.application_active or is_instance_valid(app.overlay)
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
