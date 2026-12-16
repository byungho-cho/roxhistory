extends Control
## One spoken line at a time. No hit area, focus, pause, or game state.
const HAN := preload("res://assets/ui/hunt-roster-00110/han_roster.png")
var heading := Label.new()
var copy := Label.new()
var pulse := 0.0
var point := Vector2.INF
var halo := 0.0
var quiet := false
var highlight := false
var face := TextureRect.new()

func _init() -> void:
	name = "HanHint"
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(340,76)
	hide()

func _ready() -> void:
	face.texture = HAN
	face.position = Vector2(10,10)
	face.size = HAN.get_size()
	face.scale = Vector2(56,56)/HAN.get_size()
	face.mouse_filter = MOUSE_FILTER_IGNORE
	var mask := Shader.new()
	mask.code = """shader_type canvas_item;
	void fragment(){
		vec4 color=texture(TEXTURE,UV);
		color.a*=1.0-smoothstep(0.475,0.50,length(UV-vec2(.5)));
		COLOR=color;
	}"""
	var mat := ShaderMaterial.new()
	mat.shader = mask
	face.material = mat
	add_child(face)
	for line in [heading,copy]:
		line.mouse_filter = MOUSE_FILTER_IGNORE
		var font := FontVariation.new()
		font.base_font = FigmaArt.NOTO
		font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):750.0 if line==heading else 580.0}
		line.add_theme_font_override("font",font)
		line.add_theme_font_size_override("font_size",16)
		line.add_theme_color_override("font_color",Color("ffdb89" if line==heading else "fff9ec"))
		line.position = Vector2(77,10 if line==heading else 38)
		line.size = Vector2(252,26)
		line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(line)
	copy.name = "CombatInstructions"

func present(title:String, body:String, pos:Vector2, target:=Vector2.INF, radius:=0.0, ready_now:=false) -> void:
	if title!=heading.text or body!=copy.text:
		pulse = 0.0
		heading.text = title
		copy.text = body
		for line in [heading,copy]:
			var font:Font = line.get_theme_font("font")
			var w:float = font.get_string_size(line.text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
			line.add_theme_font_size_override("font_size",mini(16,floori(16.0*250.0/maxf(1.0,w))))
	var new_pos := pos.round()
	if visible and new_pos == position and point == target-new_pos and heading.text==title and copy.text==body and halo==radius and highlight==ready_now and pulse>0.0:return
	position = new_pos
	point = target-position
	halo = radius
	highlight = ready_now
	show()
	queue_redraw()

func _process(delta:float) -> void:
	if not visible:return
	pulse += delta
	if quiet:return
	face.position.y = 10.0 - 3.0*(1.0-smoothstep(.0,.24,pulse))
	if highlight:queue_redraw()

func _draw() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("162321f5")
	box.border_color = Color("f8cd73" if highlight else "c99e5b")
	box.set_border_width_all(1)
	box.set_corner_radius_all(15)
	box.shadow_color = Color("21180855")
	box.shadow_size = 5
	box.shadow_offset = Vector2(0,3)
	draw_style_box(box,Rect2(Vector2.ZERO,size))
	draw_circle(Vector2(38,38),29.5,Color("f5cb76"),true,-1,true)
	draw_circle(Vector2(38,38),28,Color("385154"),true,-1,true)
	if not point.is_finite():return
	var t := .5 if quiet else .5+.5*sin(pulse*5.)
	if halo>0.0:
		draw_arc(point,halo+3,0,TAU,72,Color("ffe293"),2,true)
		draw_arc(point,halo+6+t*5,0,TAU,72,Color(1,.82,.38,.65-.55*t),2,true)
	var right := point.x > size.x
	var axis := Vector2.RIGHT if right else Vector2.DOWN
	var tip := point-axis*(halo+8+t*4)
	var side := axis.orthogonal()*8
	var tri := PackedVector2Array([tip,tip-axis*12+side,tip-axis*12-side,tip])
	draw_polyline(tri,Color("674025"),4,true)
	draw_colored_polygon(tri.slice(0,3),Color("ffe186"))
