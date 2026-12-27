extends Control

signal pressed
var disabled := false
var pointer := -1
var origin := Vector2.ZERO
var dragged := false

func _ready():
	mouse_filter = MOUSE_FILTER_STOP
	accessibility_name = "일시정지"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

# Leave the whole transport strip and a gap above it outside the pause target.
func reserve_footer(bar:Control):
	# Replay bars can be siblings of a scaled, clipped video frame.
	var local := get_parent_control().get_global_transform_with_canvas().affine_inverse() * bar.get_global_transform_with_canvas()
	var limit := (local * Vector2(0,-88)).y
	offset_bottom = clampf(limit - get_parent_control().size.y, -get_parent_control().size.y, 0.)
	pointer = -1

func _gui_input(event:InputEvent):
	var mouse := event is InputEventMouseButton or event is InputEventMouseMotion
	if not mouse and not (event is InputEventScreenTouch or event is InputEventScreenDrag):return
	if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT:return
	accept_event()
	var id:int = -2 if mouse else event.index
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if pointer==id and origin.distance_to(event.position)>14.:dragged=true
	elif event.pressed:
		if pointer==-1 and not disabled:
			pointer=id
			origin=event.position
			dragged=false
	elif pointer==id:
		pointer=-1
		if not disabled and not dragged and not event.canceled and origin.distance_to(event.position)<=14. and Rect2(Vector2.ZERO,size).has_point(event.position):
			pressed.emit()

func _notification(what:int):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_VISIBILITY_CHANGED]:
		pointer=-1

var show_play := false:
	set(value):
		show_play = value
		accessibility_name = "재생" if value else "일시정지"
		queue_redraw()

func _draw() -> void:
	if not show_play:
		return
	var center := size * 0.5
	var radius := clampf(minf(size.x, size.y) * 0.105, 28.0, 78.0)
	draw_circle(center, radius, Color(0.09, 0.06, 0.035, 0.52), true, -1.0, true)
	draw_arc(center, radius - 1.5, 0.0, TAU, 72, Color(1.0, 0.92, 0.75, 0.62), 2.0, true)
	var triangle := PackedVector2Array([Vector2(-0.22, -0.40), Vector2(0.45, 0), Vector2(-0.22, 0.40)])
	for i in triangle.size():
		triangle[i] = center + triangle[i] * radius
	draw_colored_polygon(triangle, Color(1.0, 0.95, 0.83, 0.88))
