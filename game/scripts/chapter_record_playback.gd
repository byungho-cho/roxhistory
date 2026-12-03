extends RefCounted

# Frame boundaries in the approved 24 fps Chapter 1 master. The title runs
# through to the first scene. Each hold is between spoken passages.
const SOURCE_FPS := 24.0
const HOLD_FRAMES := [741, 1106, 1658, 1780, 2579, 2855, 3276]
const DURATION := 3281 / SOURCE_FPS

signal completed
signal failed

var waiting_for_next := false
var video: VideoStreamPlayer
var next_button: Button
var scene_index := 0
var suspended := false
var ended := false


func _init(video_player: VideoStreamPlayer, advance_button: Button) -> void:
	video = video_player
	next_button = advance_button
	video.finished.connect(_on_video_finished)
	_sync_controls()


func set_suspended(blocked: bool) -> void:
	if suspended == blocked:
		return
	suspended = blocked
	_sync_controls()


func check_gate() -> void:
	if ended or suspended or waiting_for_next:
		return
	if video.stream_position >= HOLD_FRAMES[scene_index] / SOURCE_FPS:
		_hold()


func advance() -> void:
	if ended or suspended or not waiting_for_next:
		return
	waiting_for_next = false
	scene_index += 1
	ended = scene_index == HOLD_FRAMES.size()
	_sync_controls()
	if ended:
		completed.emit()


func _hold() -> void:
	waiting_for_next = true
	_sync_controls()


func _on_video_finished() -> void:
	if ended or waiting_for_next:
		return
	if scene_index == HOLD_FRAMES.size() - 1:
		_hold()
	else:
		ended = true
		_sync_controls()
		failed.emit()


func _sync_controls() -> void:
	video.paused = suspended or waiting_for_next or ended
	next_button.visible = waiting_for_next
	next_button.disabled = suspended or not waiting_for_next
