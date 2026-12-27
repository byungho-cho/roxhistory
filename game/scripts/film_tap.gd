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

# Map both protected strips from the transport canvas into the video.
# The two canvases have different origins on letterboxed and replay layouts.
const EDGE_PIXELS:=120.
var footer:Control
var resume_center:=Vector2.ZERO

func reserve_footer(bar:Control):
	footer=bar
	var parent:=get_parent_control()
	var into_parent:=parent.get_global_transform_with_canvas().affine_inverse()
	var view:=get_viewport_rect()
	var px:=maxf(.001,get_viewport().get_screen_transform().y.length())
	var pad:=EDGE_PIXELS/px
	var bar_xf:=bar.get_global_transform_with_canvas()
	var top:=view.position.y+pad
	var bottom:=minf(view.end.y-pad,(bar_xf*Vector2(0,-132)).y)
	var skip:Control=bar.skip_button
	if not is_instance_valid(skip):skip=bar.get_parent_control().get_node_or_null("ChapterRecordSkip")
	if is_instance_valid(skip):
		top=maxf(top,(skip.get_global_transform_with_canvas()*skip.size).y+12.)
	var start:=clampf((into_parent*Vector2(0,top)).y,0.,parent.size.y)
	var stop:=clampf((into_parent*Vector2(0,bottom)).y,start,parent.size.y)
	if not is_equal_approx(offset_top,start) or not is_equal_approx(offset_bottom,stop-parent.size.y):pointer=-1
	offset_top=start
	offset_bottom=stop-parent.size.y
	resume_center=get_global_transform_with_canvas().affine_inverse()*view.get_center()
	queue_redraw()

func _can_toggle(at:Vector2)->bool:
	if not Rect2(Vector2.ZERO,size).has_point(at):return false
	if not is_instance_valid(footer):return true
	if footer.pointer!=-1:return false
	if is_instance_valid(footer.next_button) and footer.next_button.pointer!=footer.next_button.NONE:return false
	return true

func _gui_input(event:InputEvent):
	var mouse := event is InputEventMouseButton or event is InputEventMouseMotion
	if not mouse and not (event is InputEventScreenTouch or event is InputEventScreenDrag):return
	if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT:return
	accept_event()
	var id:int = -2 if mouse else event.index
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if pointer==id and origin.distance_to(event.position)>14.:dragged=true
	elif event.pressed:
		if pointer==-1 and not disabled and _can_toggle(event.position):
			pointer=id
			origin=event.position
			dragged=false
	elif pointer==id:
		pointer=-1
		if not disabled and not dragged and not event.canceled and origin.distance_to(event.position)<=14. and _can_toggle(event.position):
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
	var center := resume_center if is_instance_valid(footer) else size * 0.5
	var radius := clampf(minf(size.x, size.y) * 0.105, 28.0, 78.0)
	draw_circle(center, radius, Color(0.09, 0.06, 0.035, 0.52), true, -1.0, true)
	draw_arc(center, radius - 1.5, 0.0, TAU, 72, Color(1.0, 0.92, 0.75, 0.62), 2.0, true)
	var triangle := PackedVector2Array([Vector2(-0.22, -0.40), Vector2(0.45, 0), Vector2(-0.22, 0.40)])
	for i in triangle.size():
		triangle[i] = center + triangle[i] * radius
	draw_colored_polygon(triangle, Color(1.0, 0.95, 0.83, 0.88))
