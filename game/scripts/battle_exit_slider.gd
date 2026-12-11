extends Control
signal completed
const ARROW := preload("res://assets/ui/followup-00128/exit-slider-arrow.svg")
const FONT := preload("res://assets/fonts/NotoSansKR.ttf")
var pointer := -2
var finger:int:
	get:return pointer
var origin := 0.0
var progress := 0.0
var moved := false
var return_tween:Tween
var submitted := false
var thumb := Panel.new()
var label := Label.new()
var instruction := Label.new()
var track_art:TextureRect
func _skin(parent:Node,is_handle:bool)->TextureRect:
	var art:=TextureRect.new();art.texture=GradientTexture2D.new()
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.stretch_mode=TextureRect.STRETCH_SCALE
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var mat:=ShaderMaterial.new();mat.shader=preload("res://shaders/exit_slider_00128.gdshader")
	mat.set_shader_parameter("handle",is_handle);art.material=mat
	parent.add_child(art);return art
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	accessibility_name="끝까지 밀고 놓으면 즉시 전투 종료"
	track_art=_skin(self,false)
	var regular:=FontVariation.new();regular.base_font=FONT;regular.variation_opentype={0x77676874:400.}
	label.text="밀어서 전투 종료";label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE;label.add_theme_font_override("font",regular);label.add_theme_font_size_override("font_size",15)
	label.add_theme_color_override("font_color",Color("ffedd1"));add_child(label)
	thumb.add_theme_stylebox_override("panel",StyleBoxEmpty.new());thumb.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(thumb)
	var face:=_skin(thumb,true);face.name="GoldCircle"
	var arrow:=TextureRect.new();arrow.texture=ARROW;arrow.name="BoldArrow";arrow.mouse_filter=Control.MOUSE_FILTER_IGNORE
	arrow.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;arrow.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	thumb.add_child(arrow);arrow.position=Vector2(14,16);arrow.size=Vector2(20,16)
	instruction.text="끝까지 밀고 놓으면 즉시 종료됩니다."
	instruction.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;instruction.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	instruction.mouse_filter=Control.MOUSE_FILTER_IGNORE;instruction.add_theme_font_override("font",regular);instruction.add_theme_font_size_override("font_size",15)
	instruction.add_theme_color_override("font_color",Color.WHITE);add_child(instruction)
	resized.connect(_layout);_layout()
func _layout() -> void:
	if not is_instance_valid(track_art):return
	track_art.size=size;track_art.material.set_shader_parameter("extent",size);track_art.material.set_shader_parameter("progress",progress)
	label.position=Vector2(41.5,0);label.size=Vector2(size.x-83,size.y)
	thumb.size=Vector2.ONE*(size.y+1);thumb.position=Vector2(maxf(0,size.x-thumb.size.x)*progress,-.5)
	var face:=thumb.get_node("GoldCircle") as TextureRect;face.size=thumb.size;face.material.set_shader_parameter("extent",thumb.size)
	var text_width:=label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	label.visible=not Rect2(Vector2((size.x-text_width)*.5,0),Vector2(text_width,size.y)).intersects(thumb.get_rect().grow(2))
	instruction.position=Vector2((size.x-430)*.5,size.y+13.5);instruction.size=Vector2(430,30);instruction.modulate.a=progress

func clear() -> void:
	if is_instance_valid(return_tween):return_tween.kill()
	pointer = -2
	submitted=false
	progress = 0
	moved = false
	_layout()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed: _press(-1,event.position)
		else:
			if pointer == -1:_drag(event.position)
			_release(-1,false)
		accept_event()
	elif event is InputEventMouseMotion and pointer == -1:
		_drag(event.position)
		accept_event()
	elif event is InputEventScreenTouch:
		if event.pressed: _press(event.index,event.position)
		else:
			if pointer == event.index:_drag(event.position)
			_release(event.index,event.canceled)
		accept_event()
	elif event is InputEventScreenDrag and pointer == event.index:
		_drag(event.position)
		accept_event()

func _press(id: int, at: Vector2) -> void:
	if submitted or pointer != -2 or not thumb.get_rect().grow(8).has_point(at): return
	if is_instance_valid(return_tween):return_tween.kill()
	pointer = id
	origin = at.x-progress*maxf(1,size.x-size.y-1.)
	moved = false

func _drag(at: Vector2) -> void:
	moved = moved or absf(at.x-origin)>8
	progress = clampf((at.x-origin)/maxf(1,size.x-size.y-1.),0,1)
	if progress>=.999:progress=1.0
	_layout()

func _release(id: int, canceled: bool) -> void:
	if pointer != id: return
	var accepted := not canceled and moved and progress >= .999
	if accepted:
		pointer=-2;submitted=true;completed.emit()
	else:
		pointer=-2;moved=false
		if is_instance_valid(return_tween):return_tween.kill()
		return_tween=create_tween()
		return_tween.tween_method(_set_progress,progress,0.,.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _set_progress(value:float)->void:
	progress=value
	_layout()
