extends Control
signal completed
const ARROW := preload("res://assets/ui/d0090/pause_slide_arrow.svg")
const FONT := preload("res://assets/fonts/NotoSansKR.ttf")
var pointer := -2
var finger:int:
	get:return pointer
var origin := 0.0
var progress := 0.0
var moved := false
var return_tween:Tween
var fill_skin:StyleBoxFlat
var thumb := Panel.new()
var label := Label.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	accessibility_name = "오른쪽 끝까지 밀어서 전투 종료"
	var track := StyleBoxFlat.new()
	track.bg_color = Color("211d17")
	track.border_color = Color("9a7841")
	track.set_border_width_all(1)
	track.set_corner_radius_all(23)
	add_theme_stylebox_override("panel",track)
	label.text = "밀어서 전투 종료"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bold:=FontVariation.new();bold.base_font=FONT;bold.variation_opentype={0x77676874:700.}
	label.add_theme_font_override("font",bold)
	label.add_theme_font_size_override("font_size",17)
	label.add_theme_color_override("font_color",Color("e7d4a3"))
	add_child(label)
	fill_skin=StyleBoxFlat.new();fill_skin.bg_color=Color("BE4E25");fill_skin.set_corner_radius_all(21)
	var skin := track.duplicate() as StyleBoxFlat
	skin.bg_color = Color("9e7a3b")
	thumb.add_theme_stylebox_override("panel",skin)
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(thumb)
	var arrow := TextureRect.new()
	arrow.texture = ARROW
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arrow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	thumb.add_child(arrow)
	arrow.position = Vector2(10,10)
	arrow.size = Vector2(23,23)
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	label.size = size
	thumb.size = Vector2(size.y-4,size.y-4)
	thumb.position = Vector2(2+maxf(0,size.x-size.y)*progress,2)
	queue_redraw()

func _draw() -> void:
	draw_style_box(get_theme_stylebox("panel"),Rect2(Vector2.ZERO,size))
	if progress > 0.0:
		draw_style_box(_fill_skin(),Rect2(Vector2(2,2),Vector2(maxf(0,thumb.position.x+thumb.size.x*.5-2),size.y-4)))

func _fill_skin() -> StyleBoxFlat:
	return fill_skin

func clear() -> void:
	if is_instance_valid(return_tween):return_tween.kill()
	pointer = -2
	progress = 0
	moved = false
	_layout()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed: _press(-1,event.position)
		else: _release(-1,false)
		accept_event()
	elif event is InputEventMouseMotion and pointer == -1:
		_drag(event.position)
		accept_event()
	elif event is InputEventScreenTouch:
		if event.pressed: _press(event.index,event.position)
		else: _release(event.index,event.canceled)
		accept_event()
	elif event is InputEventScreenDrag and pointer == event.index:
		_drag(event.position)
		accept_event()

func _press(id: int, at: Vector2) -> void:
	if pointer != -2 or not thumb.get_rect().grow(8).has_point(at): return
	if is_instance_valid(return_tween):return_tween.kill()
	pointer = id
	origin = at.x-progress*maxf(1,size.x-size.y)
	moved = false

func _drag(at: Vector2) -> void:
	moved = moved or absf(at.x-origin)>8
	progress = clampf((at.x-origin)/maxf(1,size.x-size.y),0,1)
	_layout()

func _release(id: int, canceled: bool) -> void:
	if pointer != id: return
	var accepted := not canceled and moved and progress >= .999
	if accepted:
		clear();completed.emit()
	else:
		pointer=-2;moved=false
		if is_instance_valid(return_tween):return_tween.kill()
		return_tween=create_tween()
		return_tween.tween_method(_set_progress,progress,0.,.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _set_progress(value:float)->void:
	progress=value
	_layout()
