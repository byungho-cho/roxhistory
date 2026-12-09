extends Control
## Resource readiness gates entry; an indeterminate bar never claims a timed percentage.
const FONT=preload("res://assets/fonts/NotoSansKR.ttf")
const ICON=preload("res://assets/ui/d0020/hourglass-teal-amber-illustrated.png")
var age:=0.
var completed:=false
var card:Panel
var icon:TextureRect
var status_label:Label
var title:Label
var note:Label
var bar:=Rect2()
var ui_scale:=1.
var paint:Control
var track_style:StyleBoxFlat
var fill_style:StyleBoxFlat
func _ready()->void:
	name="HuntResourceWait"
	mouse_filter=MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	card=Panel.new();card.mouse_filter=MOUSE_FILTER_IGNORE;add_child(card)
	card.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var shade:=ColorRect.new();shade.mouse_filter=MOUSE_FILTER_IGNORE
	var shader:=Shader.new()
	shader.code="""shader_type canvas_item;
	uniform vec2 screen_size=vec2(1280.,720.);
	void fragment(){
	 vec2 p=(UV-.5)*screen_size/min(screen_size.x,screen_size.y);
	 float a=.30*(1.-smoothstep(.06,.46,length(p)));
	 COLOR=vec4(0.,0.,0.,a);
	}"""
	shade.material=ShaderMaterial.new();shade.material.shader=shader
	add_child(shade);move_child(shade,0);shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(func():shade.material.set_shader_parameter("screen_size",size))
	shade.material.set_shader_parameter("screen_size",size)
	paint=Control.new();paint.mouse_filter=MOUSE_FILTER_IGNORE;card.add_child(paint);paint.draw.connect(_draw_progress)
	track_style=StyleBoxFlat.new();track_style.bg_color=Color("100f0e");track_style.border_color=Color("685237");track_style.set_border_width_all(1);track_style.set_corner_radius_all(5)
	fill_style=StyleBoxFlat.new();fill_style.bg_color=Color("c49b50");fill_style.set_corner_radius_all(5)
	icon=TextureRect.new();icon.texture=ICON;icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.mouse_filter=MOUSE_FILTER_IGNORE;card.add_child(icon)
	title=_text("사냥터 준비 중",26,Color("fff1d5"))
	note=_text("전장을 준비하고 있어요",16,Color("c7b498"))
	status_label=_text("불러오는 중",16,Color("e9cb8e"));status_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	note.hide();status_label.hide()
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	resized.connect(_layout);_layout()
	set_process(false)
func _text(value:String,px:int,colour:Color)->Label:
	var label:=Label.new();label.text=value
	var font:=FontVariation.new();font.base_font=FONT
	font.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):700. if px>=24 else 500.}
	label.add_theme_font_override("font",font);label.add_theme_font_size_override("font_size",px);label.add_theme_color_override("font_color",colour);label.mouse_filter=MOUSE_FILTER_IGNORE;card.add_child(label);return label
func _layout()->void:
	ui_scale=minf(1.,maxf(.3,(size.x-64.)/468.))
	card.size=Vector2(468,190);card.scale=Vector2.ONE*ui_scale;card.position=(size-card.size*ui_scale)*.5
	icon.position=Vector2(208,12);icon.size=Vector2(52,52);icon.pivot_offset=icon.size*.5
	title.position=Vector2(34,80);title.size=Vector2(400,42)
	note.position=Vector2(104,77);note.size=Vector2(326,30)
	status_label.position=Vector2(294,143);status_label.size=Vector2(138,26)
	paint.size=card.size
	bar=Rect2(104,140,260,8)
	queue_redraw()
func sample(actual:float,delta:float,active:bool)->void:
	if not active:return
	age+=maxf(delta,0.)
	completed=completed or actual>=1.
	# Hold briefly, then visibly turn the hourglass over. Pause uses this same clock.
	var cycle:=age/1.6
	icon.rotation=(floorf(cycle)+smoothstep(.55,.95,fposmod(cycle,1.)))*PI
	icon.modulate.a=.86+.14*(.5+.5*sin(age*3.))
	var message:="준비 완료" if completed else "불러오는 중"
	if status_label.text!=message:status_label.text=message
	paint.queue_redraw()
func _draw()->void:
	# Only the local radial shade dims the scene.
	if not is_instance_valid(card):return
func _draw_progress()->void:
	paint.draw_style_box(track_style,bar)
	# The engine reports no intermediate progress while parsing the large screen
	# dependency graph. Use a looping activity band, never an invented percentage.
	if completed:
		paint.draw_style_box(fill_style,bar)
	else:
		for i in 96:
			var f:=(float(i)+.5)/96.
			var wave:=pow(.5+.5*cos(TAU*(f-age*.65)),7.)
			paint.draw_rect(Rect2(bar.position.x+2.+float(i)*(bar.size.x-4.)/96.,bar.position.y+2.,(bar.size.x-4.)/96.,bar.size.y-4.),Color(1.,.87,.55,.12+.78*wave))

	paint.draw_arc(Vector2(234,38),34.,age*4.2,age*4.2+PI*1.28,64,Color("dec28a",.68),1.4,true)
