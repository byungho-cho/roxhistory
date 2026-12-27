extends RefCounted

const StoryBar := preload("res://scripts/story_bar303.gd")
const Caption := preload("res://scripts/chapter_record_caption.gd")
const FOLDERS := ["chapter-one", "chapter-two", "chapter-three", "chapter-four", "chapter-five"]
static func video_path(chapter: int, closing:=false) -> String:
	if chapter < 1 or chapter > 8:return ""
	if chapter >= 6:return "res://intro168/chapter%d%s_visual.ogv" % [chapter, "_closing" if closing else ""]
	if chapter == 5 and closing:return "res://assets/video/chapter-five/closing_visual.ogv"
	if chapter == 1: return HuntChapterOneCatalog.INTRO_VIDEO_PATH
	return "res://assets/video/%s/chapter%d_visual.ogv" % [FOLDERS[chapter - 1], chapter]


static func chapter_mix_path(chapter: int, closing:=false) -> String:
	if chapter < 1 or chapter > 8:return ""
	if chapter >= 6:return "res://intro168/chapter%d%s_mix.ogg" % [chapter, "_closing" if closing else ""]
	if chapter == 5 and closing:return "res://assets/video/chapter-five/closing_mix.ogg"
	return "res://assets/video/%s/chapter%d_%s.ogg" % [FOLDERS[chapter - 1], chapter, "mix" if chapter==5 else "voice"]

# Opening and closing durations in seconds, from the 24 fps masters.
const INTRO168_TIMES := {
	6: [80.75, 42.5],
	7: [1519.0 / 24, 1015.0 / 24],
	8: [1252.0 / 24, 1171.0 / 24],
}
const DURATION := 134.0
const HOLD_SECONDS := .35
const AUDIO_CHECK_INTERVAL := .70
const AUDIO_DRIFT_LIMIT := .13
const FIRST_FOOTER_HEIGHT := 76.0
const FIRST_SKIP_WIDTH := 176.0
const FIRST_FAST_WIDTH := 152.0
const FIRST_CONTROL_MARGIN := StoryBar.SKIP_MARGIN
const SPEAKER_LEFT := 48.0
const FIRST_MAX_CROP_PER_EDGE := .06
const FIRST_CONTROL_SHADE := """
shader_type canvas_item;
void fragment() {
	COLOR = vec4(0.0, 0.0, 0.0, 0.54 * smoothstep(0.0, 1.0, UV.y));
}
"""
const GUIDE_FORWARD := preload("res://assets/ui/village-guidance/guide-next.svg")

signal completed

var video: VideoStreamPlayer
var skip: DemoButton
var fast: HoldArea
var pause_target: PauseTarget
var first_control_shade: ColorRect
var hint: Label
var hint_claim: Callable
var hint_time := 0.0
var motion_enabled: bool
var hold_at_end:=false
var held309:=false
var next_after:=0
var bar303:StoryBar
var visual_age := 0.0
var pressed_time := 0.0
var suspended := false
var scrubbing := false
var user_paused := false
var ended := false
var cues: Array = []
var title_full_reveal := 0.0
var title_ends := 0.0
var caption_index := -1
var revealed_caption := -1
var reveal_frames := PackedInt32Array()
var last_audio_check := -1.0
var settle_audio_at := INF
var caption: Caption
var stems: Array[AudioStreamPlayer] = []
var brush_progress := 0.0


const PauseTarget = preload("res://scripts/film_tap.gd")

const HoldArea = StoryBar.HoldArea

var sections:Array
var picture_duration := DURATION

func _init(video_player: VideoStreamPlayer, app: Node, chapter := 1, finale := false) -> void:
	video = video_player
	hold_at_end=chapter>=5
	sections=StoryBar.ENDINGS[chapter] if finale else StoryBar.OPENINGS[chapter]
	next_after=Time.get_ticks_msec()+240
	motion_enabled = not app.reduced_ui_motion()
	hint_claim = app.claim_chapter_record_hold_hint
	assert(chapter in [1,2,3,4,5] or INTRO168_TIMES.has(chapter))
	var timeline := chapter_timeline(chapter, finale)
	if finale:timeline["title_ends"]=0.
	cues = timeline.cues
	picture_duration = float(timeline.picture_duration)
	title_full_reveal = float(timeline.get("title_full_reveal", 4.166667))
	title_ends = float(timeline.get("title_ends", 7.0))
	caption = Caption.new()
	video.add_child(caption)
	# The approved scene mix already contains speech, effects and music.
	var stem := AudioStreamPlayer.new()
	stem.name = "ChapterRecordVoice"
	var mix:=chapter_mix_path(chapter,finale)
	if ResourceLoader.exists(mix):stem.stream=load(mix)
	elif FileAccess.file_exists(mix):stem.stream=AudioStreamOggVorbis.load_from_file(mix)
	stem.bus = &"SFX"
	video.add_child(stem)
	if stem.stream:stems.append(stem)
	video.finished.connect(_natural_end)
	pause_target = PauseTarget.new()
	pause_target.name = "ChapterRecordVideoToggle"
	pause_target.accessibility_name = "일시정지"
	pause_target.focus_mode = Control.FOCUS_NONE
	pause_target.disabled = true
	pause_target.pressed.connect(toggle_user_pause)
	video.add_child(pause_target)
	pause_target.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_target.set_process(false)
	pause_target.resized.connect(pause_target.queue_redraw)


func add_skip_control(parent: Control, app: Node, skip_action: Callable, button_size: Vector2) -> void:
	skip = app.button(parent, "건너뛰기", skip_action)
	skip.name = "ChapterRecordSkip"
	skip.text="건너뛰기"
	skip.custom_minimum_size = Vector2.ZERO
	skip.size = button_size.max(Vector2(194,100))
	skip.set_process(false)
	skip.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var style := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		skip.add_theme_stylebox_override(state, style)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		skip.add_theme_color_override(state, Color(1.0, 1.0, 1.0, .78))
	skip.add_theme_font_override("font",FigmaArt.BODY)
	skip.add_theme_font_size_override("font_size", 23)


func add_fast_forward(parent: Control, app: Node, right: Rect2, edge_inset := -1.0, align_bottom := false) -> void:
	fast = HoldArea.new()
	fast.name = "ChapterRecordFastForward"
	fast.accessibility_name = "다음 구간, 길게 눌러 2배속"
	fast.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(fast)
	fast.position = right.position
	fast.size = right.size
	fast.arrows = Control.new()
	fast.arrows.name = "FastForwardIcon"
	fast.arrows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fast.add_child(fast.arrows)
	var icon_size := Vector2.ONE * minf(40.0, roundf(right.size.y * .62))
	var icon_position := (right.size - icon_size) * .5
	if edge_inset >= 0.0:
		# The last stroke in the original SVG ends at 29.5 of 32 units.
		icon_position.x = right.size.x - icon_size.x * (29.5 / 32.0) - edge_inset
	if align_bottom:
		icon_position.y = right.size.y - icon_size.y
	app.picture(fast.arrows, GUIDE_FORWARD, Rect2(icon_position, icon_size))
	bar303=StoryBar.new()
	bar303.setup(parent,not motion_enabled)
	fast.arrows.get_child(0).hide()
	if edge_inset>=0.:
		bar303.position=Vector2(212,820)
		bar303.size=Vector2(1148,60)
		fast.position=Vector2(1362,800)
		fast.size=Vector2(112,100)
		pause_target.reserve_footer(bar303)
	fast.arrows.modulate.a = .76
	fast.released.connect(_release_fast)
	hint = app.label(parent, "길게 눌러 2배속", 16, Color("ecd09b"))
	hint.position = right.position - Vector2(194, 0)
	hint.size = Vector2(194, right.size.y)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.hide()


func add_first_view_overlay(parent: Control) -> void:
	first_control_shade = ColorRect.new()
	first_control_shade.name = "ChapterRecordControlsShade"
	first_control_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = FIRST_CONTROL_SHADE
	var shade_material := ShaderMaterial.new()
	shade_material.shader = shader
	first_control_shade.material = shade_material
	parent.add_child(first_control_shade)
	parent.move_child(first_control_shade, video.get_index() + 1)
	caption.move_to_screen(parent)
	parent.move_child(caption, first_control_shade.get_index() + 1)
	skip.add_theme_constant_override("outline_size", 3)
	skip.add_theme_color_override("font_outline_color", Color("21170c"))


static func texture_ink_bounds(icon:TextureRect)->Rect2:
	var image:=icon.texture.get_image()
	if image.is_compressed():image.decompress()
	var ink:=Rect2(image.get_used_rect())
	var factor:=icon.size/Vector2(image.get_size())
	return Rect2(icon.position+ink.position*factor,ink.size*factor)

static func button_text_ink_bounds(button:Button,font:Font,px:int)->Rect2:
	return StoryBar.button_text_ink_bounds(button,font,px)

func _refit_first(source_size:Vector2,speaker:Control):
	if is_instance_valid(speaker):layout_first(bar303.get_parent_control().size,source_size,speaker)

func layout_first(view_size: Vector2, source_size: Vector2, speaker: Control) -> void:
	if view_size.x <= 0.0 or view_size.y <= 0.0:
		return
	var screen_safe := StoryBar.screen_bounds(view_size)
	var picture := StoryBar.picture_rect(view_size,source_size,true)
	video.size=picture.size
	video.position=picture.position
	var design_scale:=minf(screen_safe.size.x/1280.0,screen_safe.size.y/720.0)
	if hold_at_end:first_control_shade.hide()
	var controls := screen_safe.grow(-FIRST_CONTROL_MARGIN*design_scale)
	var speaker_icon := speaker.get_meta("speaker_icon") as TextureRect
	# Align the stone to the full screen, keeping the top aligned with Skip.
	speaker.position = Vector2(SPEAKER_LEFT * design_scale, controls.position.y) - texture_ink_bounds(speaker_icon).position
	var font:=skip.get_theme_font("font")
	var font_size:=skip.get_theme_font_size("font_size")
	var ink:=button_text_ink_bounds(skip,font,font_size)
	skip.position = Vector2(controls.end.x-ink.end.x,controls.position.y-ink.position.y)
	fast.position = controls.end - texture_ink_bounds(fast.arrows.get_child(0)).end
	if bar303:
		if not bar303.refit_requested.has_connections():
			bar303.refit_requested.connect(_refit_first.bind(source_size,speaker))
		bar303.fit(screen_safe)
		pause_target.reserve_footer(bar303)
		bar303.fit_next(fast)
	hint.position = Vector2(controls.end.x - hint.size.x, fast.position.y - hint.size.y * .35)
	var caption_bounds := picture.intersection(screen_safe)
	if not caption_bounds.has_area():
		caption_bounds = picture
	var shade_height := minf(picture.size.y, FIRST_FOOTER_HEIGHT + 60.0)
	first_control_shade.position = Vector2(picture.position.x, picture.end.y - shade_height)
	first_control_shade.size = Vector2(picture.size.x, shade_height)
	caption.layout_on_screen(caption_bounds, bar303.caption_bottom() if bar303 else caption_bounds.end.y - FIRST_CONTROL_MARGIN, 0.0)


static func fitted_picture_size(bounds: Vector2, source: Vector2) -> Vector2:
	var fit := minf(bounds.x / source.x, bounds.y / source.y)
	var fill := maxf(bounds.x / source.x, bounds.y / source.y)
	var crop_per_edge := (1.0 - fit / fill) * .5
	return source * (fill if crop_per_edge <= FIRST_MAX_CROP_PER_EDGE else fit)


func set_suspended(blocked: bool) -> void:
	if suspended == blocked:
		return
	suspended = blocked
	if blocked:
		fast.clear_hold()
	_sync_player()


func set_scrubbing(active: bool) -> void:
	if scrubbing == active:
		return
	scrubbing = active
	if active:
		fast.clear_hold()
	_sync_player()


func seek_replay(seconds: float) -> void:
	if bar303:bar303.pending_cut=-1.
	if hold_at_end and not suspended and not ended and not is_instance_valid(first_control_shade):
		held309=false
		if not video.is_playing():video.play()
	if ended or suspended or not video.is_playing():
		return
	# Theora only accepts positions before the end of the stream.
	var target := clampf(seconds, 0.0, maxf(0.0, duration() - .05))
	if is_instance_valid(skip):skip.show()
	video.stream_position = target
	caption_index = cues.size() - 1
	while caption_index >= 0 and float(cues[caption_index].reveal_start) > target:
		caption_index -= 1
	if caption_index >= 0:
		var cue: Dictionary = cues[caption_index]
		_show_cue(cue)
	else:
		revealed_caption = -1
		brush_progress = 0.0
	_update_caption(target)
	_stop_audio()
	_sync_audio(target, true)
	_sync_player()


func toggle_user_pause() -> void:
	if (fast and fast.pointer != HoldArea.NONE) or suspended or scrubbing or ended or pause_target.disabled or not video.is_playing():
		return
	if user_paused and bar303 and bar303.pending_cut>=0.:
		_resume_read()
		return
	user_paused = not user_paused
	pause_target.show_play = user_paused
	if user_paused:
		fast.clear_hold()
	_sync_player()


static func chapter_timeline(number: int, closing: bool = false) -> Dictionary:
	if INTRO168_TIMES.has(number):return {"cues":[],"picture_duration":INTRO168_TIMES[number][int(closing)],"title_ends":0.,"title_full_reveal":0.}
	if number == 5:
		return {"cues": [], "picture_duration": 32.25 if closing else 109.5, "title_ends": 0., "title_full_reveal": 0.}
	return {"cues":[],"picture_duration":[146.666667,111.875,126.166667,96.75][number-1],"title_ends":0.,"title_full_reveal":0.}

func duration() -> float:
	var stream_duration := video.get_stream_length()
	return stream_duration if stream_duration > 0.0 else picture_duration




func tick(delta: float, presentable := true) -> void:
	if presentable and not suspended and not ended and not scrubbing and not user_paused and fast and fast.pointer==HoldArea.NONE and bar303.read_elapsed(delta,pause_target):
		_resume_read()
		return
	if hold_at_end and not ended and not suspended and not scrubbing and bar303.pending_cut<0. and video.is_playing() and video.stream_position>=picture_duration-.042:
		_hold309()
	if held309:
		fast.enabled=presentable and not suspended and not scrubbing and not ended
		pause_target.disabled=true
		bar303.update_time(1.,delta if fast.enabled else 0.)
		return
	if bar303:bar303.update_time(video.stream_position/duration(),delta if not suspended else 0.)
	var available := not suspended and not scrubbing and not ended and video.is_playing()
	pause_target.disabled = not (presentable and available)
	var playing := available and not user_paused and bar303.pending_cut<0.
	fast.enabled = presentable and available
	if presentable and available:
		_update_caption(maxf(0.0, video.stream_position))
	_update_first_forward()
	if not playing:
		if fast.enabled and fast.pointer != HoldArea.NONE:
			pressed_time += delta
		return
	var seconds := maxf(0.0, video.stream_position)
	if fast.enabled:
		_animate_controls(delta)
	_sync_audio(seconds)


func _animate_controls(delta: float) -> void:
	if hint_claim.is_valid():
		if hint_claim.call():
			hint_time = 3.5
		hint_claim = Callable()
	hint_time = maxf(0.0, hint_time - delta)
	hint.visible = hint_time > 0.0 and fast.arrows.visible
	if fast.pointer != HoldArea.NONE:
		pressed_time += delta
		if pressed_time >= HOLD_SECONDS and video.speed_scale == 1.0:
			_set_speed(2.0)
	visual_age += delta
	var sway := CharacterGuide.advance_hint_offset(visual_age) if motion_enabled else 0.0
	fast.arrows.position.x = -absf(sway) if motion_enabled and is_instance_valid(first_control_shade) else sway
	fast.arrows.modulate.a = 1.0 if video.speed_scale == 2.0 else .76


func _update_caption(seconds: float) -> void:
	var next := caption_index + 1
	while next < cues.size() and seconds >= float(cues[next].reveal_start):
		caption_index = next
		_show_cue(cues[next])
		next += 1
	if caption_index < 0:
		caption.hide()
		return
	var cue: Dictionary = cues[caption_index]
	var start: float = cue.reveal_start
	if seconds > float(cue.hold_until) or (seconds < start and revealed_caption != caption_index):
		caption.hide()
		return
	caption.modulate.a = 1.0
	if cue.has("opacity_exit_start"):
		caption.modulate.a -= smoothstep(cue.opacity_exit_start, cue.hold_until, seconds)
	# The delivered SFX contains the brush. Draw on the film clock without stopping sound.
	var ink := float(cue.get("brush_audio_already_baked_at", cue.get("underline_start", INF)))
	brush_progress = 0.0
	if cue.has("highlight_cues"):
		for stroke in cue.highlight_cues:
			brush_progress += smoothstep(stroke.underline_start, stroke.underline_start + stroke.underline_duration, seconds)
	elif is_finite(ink):
		brush_progress = smoothstep(ink, ink + float(cue.get("underline_duration", .38)), seconds) * caption.highlight_words.size()
	var finish := _caption_reveal_end(cue)
	var reveal := inverse_lerp(start, finish, seconds) if finish > start else 1.0
	# The review film reveals by syllable, including holds before highlighted words.
	# Absolute frame numbers keep seeks, pause and fast-forward on the video clock.
	if cue.has("reveal_interval_seconds"):
		# Spaces appear with the next glyph and take no extra beat.
		var beats := 1 + floori((seconds - start + .00001) / float(cue.reveal_interval_seconds))
		var shown := 0
		for glyph in cue.text:
			if glyph != " ":
				if beats <= 0: break
				beats -= 1
			shown += 1
		reveal = (shown + .01) / caption.text_length
	elif not reveal_frames.is_empty():
		var count := reveal_frames.bsearch(floori(seconds * 24.0 + .0001), false)
		reveal = (count + .01) / reveal_frames.size()
	if revealed_caption == caption_index:
		reveal = 1.0
	caption.set_reveal(reveal, brush_progress)


func _caption_reveal_end(cue: Dictionary) -> float:
	if cue.has("reveal_frames_24fps"): return float(cue.reveal_frames_24fps[-1]) / 24.0
	if cue.full_reveal > cue.reveal_start: return cue.full_reveal
	# Some delivered cues are authored as instant. Reveal them with their narration
	# so the first short press is available in every spoken section.
	return maxf(float(cue.full_reveal), minf(float(cue.voice_end), float(cue.hold_until)))


func _show_cue(cue: Dictionary) -> void:
	reveal_frames = PackedInt32Array(cue.get("reveal_frames_24fps", []))
	revealed_caption = -1
	brush_progress = 0.0
	caption.show_cue(cue)


func _release_fast(tap: bool) -> void:
	var was_held := pressed_time >= HOLD_SECONDS or video.speed_scale == 2.0
	pressed_time = 0.0
	_set_speed(1.0)
	if tap and not was_held and fast.enabled and not suspended and not ended:
		_tap_forward()


func _tap_forward() -> void:
	if ended or suspended or (bar303.pending_cut<0. and Time.get_ticks_msec()<next_after):return
	next_after=Time.get_ticks_msec()+200
	if held309:
		_on_video_finished()
		return
	user_paused=false
	pause_target.show_play=false
	if bar303.pending_cut<0.:
		var at:=video.stream_position
		var cut:=StoryBar.next_cut(sections,at)
		bar303.pending_cut=cut if cut>=0. else picture_duration
		_stop_audio()
		_sync_player()
		video.stream_position=StoryBar.read_frame(at,bar303.pending_cut)
		if caption_index>=0:_reveal_current_caption()
		if cut<0. and is_instance_valid(skip):skip.hide()
		return
	_resume_read(true)

func _resume_read(explicit_next:=false) -> void:
	user_paused=false
	pause_target.show_play=false
	var target:float=bar303.pending_cut
	bar303.pending_cut=-1.
	if target>=picture_duration:
		held309=explicit_next
		_on_video_finished()
	else:
		seek_replay(target)

func _reveal_current_caption() -> void:
	revealed_caption = caption_index
	caption.set_reveal(1.0, brush_progress)


func _update_first_forward() -> void:
	if not is_instance_valid(first_control_shade):
		return
	# Keep the input shield in place so a tap on a hidden arrow cannot pause the picture.
	var available := caption_index < 0 or revealed_caption != caption_index
	fast.arrows.visible = available
	fast.enabled = fast.enabled and available
	if not available:
		hint.hide()


func _set_speed(rate: float) -> void:
	if video.speed_scale == rate:
		return
	video.speed_scale = rate
	for stem in stems:
		stem.pitch_scale = rate
	# Wait for the mixer to drain samples queued at the previous speed.
	last_audio_check = video.stream_position
	settle_audio_at = last_audio_check + maxf(.16, AudioServer.get_output_latency() * 2.) * rate


func _sync_player() -> void:
	var externally_paused := suspended or scrubbing or user_paused or ended or held309 or (bar303!=null and bar303.pending_cut>=0.)
	video.paused = externally_paused
	if (suspended or scrubbing or ended) and is_instance_valid(fast):
		fast.enabled = false
	for i in stems.size():
		stems[i].stream_paused = externally_paused
	if not video.paused:
		last_audio_check = -1.0


func _sync_audio(seconds: float, force := false) -> void:
	var settling := seconds >= settle_audio_at
	var check := settling or last_audio_check < 0.0 or seconds - last_audio_check >= AUDIO_CHECK_INTERVAL
	var tolerance := .075 if settling else AUDIO_DRIFT_LIMIT
	if settling or force:
		settle_audio_at = INF
	for i in stems.size():
		var stem := stems[i]
		var playhead := seconds
		if playhead >= stem.stream.get_length():
			if stem.playing:
				stem.stop()
			continue
		var latency := AudioServer.get_output_latency() * video.speed_scale
		if not stem.playing or force:
			stem.play(playhead)
		elif check:
			var current := stem.get_playback_position() + AudioServer.get_time_since_last_mix() * video.speed_scale - latency
			if absf(current - playhead) > tolerance:
				stem.seek(minf(playhead + latency, stem.stream.get_length() - .001))
	if check:
		last_audio_check = seconds


func _stop_audio() -> void:
	for stem in stems:
		stem.stop()
	last_audio_check = -1.0


func _natural_end()->void:
	if hold_at_end:_hold309()
	else:_on_video_finished()

func _hold309() -> void:
	if held309 or ended:return
	fast.clear_hold()
	held309=true
	if is_instance_valid(skip):skip.hide()
	hint.hide()
	next_after=Time.get_ticks_msec()+300
	if video.is_playing() and video.stream_position<picture_duration-.08:
		video.stream_position=picture_duration-.06
	_stop_audio()
	_sync_player()
	if bar303:bar303.update_time(1.,0.)

func _on_video_finished() -> void:
	if hold_at_end and not held309:
		_hold309()
		return
	if ended:
		return
	ended = true
	if is_instance_valid(skip):skip.hide()
	fast.clear_hold()
	fast.enabled = false
	_stop_audio()
	_sync_player()
	completed.emit()
