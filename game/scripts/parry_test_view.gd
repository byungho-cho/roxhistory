extends Control
const Layout=preload("res://scripts/runtime_viewport_layout.gd")
const Art=preload("res://scripts/hunt_match_art.gd")
const BACK=preload("res://assets/ui/d0090/lab_parry_entry_plate.svg")
const WHITE=Color("fff9ec")
const FONT=preload("res://assets/fonts/NotoSansKR.ttf")
var _canvas:=Control.new()
var _board:=Control.new()
var background:TextureRect
var field:Control
func setup(_app:Node,scene:Control,close:Callable)->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_canvas);_canvas.add_child(_board)
	_board.clip_contents=true
	background=Art.picture(_board,preload("res://assets/ui/hunting-formation/clearing-meadow-wide.png"),Rect2())
	background.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	field=scene;field.mouse_filter=Control.MOUSE_FILTER_IGNORE;_board.add_child(field)
	_label("1-5 패링 테스트",Vector2(30,25),34)
	_label("한결 · 우람 · 새봄 vs 어린 수퇘지",Vector2(30,70),18)
	var back=_art_button(_canvas,"ParryLabClose","닫기",BACK,Vector2(190,56),22,WHITE,close)
	back.position=Vector2(1380,30)
	resized.connect(_layout);_layout()
func _label(text:String,at:Vector2,point:int)->void:
	var label=Label.new();label.text=text;label.position=at
	label.add_theme_font_override("font",FONT);label.add_theme_font_size_override("font_size",point)
	_canvas.add_child(label)
func _art_button(parent:Control,id:String,text:String,texture:Texture2D,extent:Vector2,point:int,color:Color,action:Callable)->Button:
	var button=Button.new();button.name=id;button.text=text;button.size=extent
	button.add_theme_font_override("font",FONT);button.add_theme_font_size_override("font_size",point)
	button.add_theme_color_override("font_color",color)
	var skin=StyleBoxTexture.new();skin.texture=texture
	for state in ["normal","hover","pressed"]:button.add_theme_stylebox_override(state,skin)
	button.pressed.connect(action);parent.add_child(button);return button
func _layout()->void:
	var safe=Layout.content_rect(size)
	var fit=minf(safe.size.x/1600.,safe.size.y/1012.)
	_canvas.scale=Vector2.ONE*fit;_canvas.position=safe.position+(safe.size-Vector2(1600,1012)*fit)*.5
	_board.position=Vector2(30,101);_board.size=Vector2(1540,886);background.size=_board.size
	field.size=Vector2(960,540);field.scale=Vector2.ONE*(1540./960.);field.position=Vector2(0,-10)
