extends RefCounted

# Caption and narration boundaries in the approved 24 fps Chapter 1 master.
# Each row is [caption starts, whole caption visible, narration/shot hold], in seconds.
const CUES := [
	Vector3(4.83, 5.00, 7.90), Vector3(8.25, 9.50, 11.80),
	Vector3(12.23, 12.50, 16.78), Vector3(16.88, 20.00, 22.22),
	Vector3(22.33, 23.50, 25.79), Vector3(25.88, 27.50, 30.875),
	Vector3(31.33, 33.60, 36.29), Vector3(36.40, 38.00, 41.25),
	Vector3(41.42, 44.00, 46.08), Vector3(46.25, 48.00, 50.79),
	Vector3(50.96, 52.70, 53.41), Vector3(53.50, 54.50, 56.60),
	Vector3(56.88, 60.00, 64.30), Vector3(64.38, 65.50, 69.08),
	Vector3(69.25, 71.00, 74.17), Vector3(76.90, 78.68, 81.25),
	Vector3(81.37, 84.03, 87.23), Vector3(87.31, 88.00, 91.04),
	Vector3(91.16, 91.16, 94.79), Vector3(95.27, 95.27, 98.42),
	Vector3(107.73, 107.73, 113.46), Vector3(113.77, 113.77, 118.93),
	Vector3(119.29, 119.29, 123.16), Vector3(123.28, 123.28, 128.10),
	Vector3(128.23, 128.23, 130.91), Vector3(131.16, 131.16, 136.50),
]
const ENDING_SHOT := 135.04
const DURATION := 3281 / 24.0
const FULL_CAPTION := preload("res://scripts/chapter_record_freeze.gdshader")
const CAPTION_PATH := "res://assets/video/chapter-one/captions/cue-%02d.png"

signal completed
signal failed

var waiting_for_next := false
var video: VideoStreamPlayer
var next_button: Button
var scene_index := 0
var suspended := false
var ended := false
var replay: bool
var frozen_position := -1.0
var frozen_frame: TextureRect


func _init(video_player: VideoStreamPlayer, advance_button: Button, in_replay := false) -> void:
	video = video_player
	next_button = advance_button
	replay = in_replay
	if replay:
		frozen_frame = TextureRect.new()
		frozen_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frozen_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frozen_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		frozen_frame.hide()
		video.add_child(frozen_frame)
	video.finished.connect(_on_video_finished)
	_sync_controls()


func set_suspended(blocked: bool) -> void:
	if suspended == blocked:
		return
	suspended = blocked
	_sync_controls()


func position() -> float:
	return frozen_position if frozen_position >= 0.0 else video.stream_position


func check_gate() -> void:
	if ended or suspended or waiting_for_next or scene_index >= CUES.size():
		return
	if video.stream_position >= CUES[scene_index].z:
		_hold()
	elif replay:
		next_button.disabled = video.stream_position < CUES[scene_index].x


func advance() -> void:
	if ended or suspended or scene_index >= CUES.size():
		return
	if replay:
		_advance_replay()
	elif waiting_for_next:
		waiting_for_next = false
		scene_index += 1
		if scene_index == CUES.size():
			_finish()
		else:
			_sync_controls()


func _advance_replay() -> void:
	var cue: Vector3 = CUES[scene_index]
	if waiting_for_next and not video.is_playing():
		_finish()
		return
	if video.stream_position < cue.x:
		return
	if not waiting_for_next and video.stream_position < cue.y:
		_reveal_caption()
		return
	scene_index += 1
	waiting_for_next = false
	frozen_position = -1.0
	frozen_frame.hide()
	frozen_frame.texture = null
	frozen_frame.material = null
	# The last button advances to the same closing deer shot before returning to the book.
	if scene_index < CUES.size():
		video.stream_position = CUES[scene_index].x
	elif video.stream_position < ENDING_SHOT:
		video.stream_position = ENDING_SHOT
	_sync_controls()


func _reveal_caption() -> void:
	var picture := video.get_video_texture().get_image()
	var caption := load(CAPTION_PATH % scene_index) as Texture2D
	if picture == null or picture.is_empty():
		return
	frozen_position = video.stream_position
	_hold()
	# Keep the tapped frame. Only borrow the authored subtitle area from the
	# full-caption frame of the same shot.
	frozen_frame.texture = ImageTexture.create_from_image(picture)
	var effect := ShaderMaterial.new()
	effect.shader = FULL_CAPTION
	effect.set_shader_parameter("complete_caption", caption)
	effect.set_shader_parameter("center_caption", scene_index in [10, 11])
	frozen_frame.material = effect
	frozen_frame.show()


func _hold() -> void:
	waiting_for_next = true
	_sync_controls()


func _on_video_finished() -> void:
	if ended:
		return
	if scene_index >= CUES.size():
		_finish()
	elif scene_index == CUES.size() - 1:
		_hold()
	else:
		ended = true
		_sync_controls()
		failed.emit()


func _finish() -> void:
	ended = true
	waiting_for_next = false
	_sync_controls()
	completed.emit()


func _sync_controls() -> void:
	video.paused = suspended or waiting_for_next or ended
	var has_caption := scene_index < CUES.size()
	next_button.visible = not ended and has_caption and (replay or waiting_for_next)
	next_button.disabled = suspended or ended or not has_caption
	if replay and has_caption:
		next_button.disabled = next_button.disabled or video.stream_position < CUES[scene_index].x
	elif not replay:
		next_button.disabled = next_button.disabled or not waiting_for_next
