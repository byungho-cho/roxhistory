extends RefCounted
## Village panels share one brass edge, layered ink surface and tactile controls.
const INK:=Color("122322fc")
const TOP:=Color("192c2bf8")
const TILE:=Color("213635")
const LINE:=Color("506562")
const MUTED:=Color("c2d2ca")
const BRASS:=Color("d9b371")
const GOLD:=Color("ebc37c")
const IVORY:=Color("fff2cd")
const EDGE:=Color("b78e54")
static func plate(fill:Color, rim:Color, r:int, shade:=0)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=fill
	s.set_corner_radius_all(r)
	s.border_color=rim
	s.set_border_width_all(1 if rim.a>0 else 0)
	s.shadow_color=Color("120c08a0")
	s.shadow_size=shade
	s.shadow_offset=Vector2(0,shade*.5)
	s.set_content_margin_all(0)
	return s

static func label_on(parent:Control, value:String, rect:Rect2, pt:int, col:Color, centered:=false)->Label:
	var t:=Label.new()
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	t.text=value
	t.add_theme_font_override("font",VillageHudArt.font())
	t.add_theme_font_size_override("font_size",pt)
	t.add_theme_color_override("font_color",col)
	t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	t.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	t.position=rect.position
	t.size=rect.size
	parent.add_child(t)
	return t

class Edge extends Node2D:
	var size:=Vector2.ZERO
	var amber:=false
	func _draw():
		var area:=Rect2(Vector2.ZERO,size)
		var inner:=StyleBoxFlat.new()
		inner.draw_center=false
		inner.border_color=Color("af885483")
		inner.set_border_width_all(1)
		inner.set_corner_radius_all(13)
		draw_style_box(inner,area.grow(-5))
		# The head of the panel catches the light. Keep the text area quiet.
		var top:=Color("fed59022") if amber else Color("a7dcc426")
		var low:=Color(top,0.)
		var right:=size.x-8.
		draw_polygon(PackedVector2Array([Vector2(8,16),Vector2(16,8),Vector2(right-8,8),Vector2(right,16),Vector2(right,100),Vector2(8,100)]), PackedColorArray([top,top,top,top,low,low]))
		var c:=size.x*.5
		for y in [5.,size.y-5.]:
			for signum in [-1.,1.]:
				draw_line(Vector2(c+9*signum,y),Vector2(c+35*signum,y),Color("e4bd79"),1.2,true)
			draw_colored_polygon(PackedVector2Array([Vector2(c-6,y),Vector2(c,y-3.8),Vector2(c+6,y),Vector2(c,y+3.8)]),Color("ffda87"))
		for sx in [-1.,1.]:
			for sy in [-1.,1.]:
				var a:=Vector2(16 if sx>0 else size.x-16,16 if sy>0 else size.y-16)
				var arc:=PackedVector2Array()
				for n in 17:
					var u:=n/16.*PI*.5
					arc.append(a+Vector2(sx*(1.-cos(u)),sy*(1.-sin(u)))*14.)
				draw_polyline(arc,Color("e9bc74aa"),1.15,true)
				for d in [Vector2(sx,0),Vector2(0,sy)]:
					draw_line(a+d*14.,a+d*32.,Color("e9bc7470"),1.,true)
				draw_circle(a,1.65,Color("ebc17d"),true,-1,true)

static func frame(p:Control, inset:=0, warm:=false)->void:
	if p is FigmaPanelContainer:
		p.shared_shell=null
		p.paper=null
		p.material=null
	var style:=plate(INK,BRASS,17,10)
	style.set_content_margin_all(inset)
	p.add_theme_stylebox_override("panel",style)
	var line:=Edge.new()
	line.amber=warm
	p.add_child(line)
	line.size=p.size
	p.resized.connect(func():
		line.size=p.size
		line.queue_redraw())
	p.queue_redraw()

static func close(b:Button, radius:=26.0)->void:
	for child in b.get_children():
		if child is CanvasItem:child.hide()
	b.accessibility_name="닫기"
	b.draw.connect(func():
		var center:=b.size*.5
		var r:=radius*(.92 if b.button_pressed else 1.)
		b.draw_circle(center+Vector2(0,2),r+3,Color("080c0dac"),true,-1,true)
		b.draw_circle(center,r+1,Color("1f1d17"),true,-1,true)
		b.draw_circle(center,r,Color("394846") if b.is_hovered() else Color("18292a"),true,-1,true)
		b.draw_arc(center,r,0.,TAU,80,Color("bc8a50"),2.4,true)
		b.draw_arc(center,r,-2.9,-.3,40,Color("fce1a0"),2.,true)
		b.draw_arc(center,r-4,0.,TAU,80,Color("caa4688a"),1.,true)
		for d in [Vector2(.32,.32),Vector2(-.32,.32)]:
			b.draw_line(center-r*d,center+r*d,IVORY,3.,true)
			for j in [-1,1]:b.draw_circle(center+r*d*j,1.5,IVORY,true,-1,true))

static func corner(panel:Control,b:Button)->void:
	var old:=b.get_parent()
	var anchor:=Node2D.new()
	anchor.name="CornerControls"
	panel.add_child(anchor)
	if old is HBoxContainer:
		var bal:=Control.new()
		var idx:=b.get_index()
		bal.custom_minimum_size=b.custom_minimum_size
		bal.mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.reparent(anchor,false)
		old.add_child(bal)
		bal.name=b.name
		old.move_child(bal,idx)
	else:b.reparent(anchor,false)
	b.custom_minimum_size=Vector2.ONE*maxf(64.,48./maxf(.1,panel.scale.x))
	b.size=b.custom_minimum_size
	b.position=-b.size*.5
	b.pivot_offset=b.size*.5
	var place:=func():
		var k:=maxf(.1,panel.scale.x)
		var available:=(panel.get_viewport_rect().size-panel.size*k)*.5/k
		anchor.position=Vector2(panel.size.x-maxf(10.,33.-available.x),maxf(10.,33.-available.y))
	place.call()
	panel.resized.connect(place)
	close(b,clampf(22./maxf(.1,panel.scale.x),26.,32.))

static func header_skin(header:HBoxContainer,t:Label)->void:
	header_text(t)
	corner(header.get_parent().get_parent(),header.get_node("ModalClose"))

static func header_text(t:Label)->void:
	t.add_theme_font_override("font",VillageHudArt.font())
	t.add_theme_color_override("font_color",IVORY)
	t.add_theme_font_size_override("font_size",26)
	t.set_meta("village_center",true)
	SharedPopupArt.update_header_title(t)

static func action(b:Button, alternative:=false)->void:
	var fill:=Color("314555") if alternative else Color("e7a547")
	var ink:=IVORY if alternative else Color("37200f")
	for state in ["normal","hover","pressed","focus","disabled"]:
		var base:=fill.lightened(.09) if state=="hover" else fill.darkened(.14) if state=="pressed" else fill
		var s:=plate(Color("293736") if state=="disabled" else base, Color("536360") if state=="disabled" else Color("859ca7") if alternative else Color("ffdc88"),9,2)
		s.border_width_top=2
		b.add_theme_stylebox_override(state,s)
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:b.add_theme_color_override(key,ink)
	b.add_theme_color_override("font_disabled_color",Color("b9c6bd"))
	b.add_theme_font_override("font",VillageHudArt.font())
	b.add_theme_font_size_override("font_size",15)
	b.draw.connect(func():
		if b.disabled or b.get_meta("lacks_material",false):return
		var bounds:=Rect2(Vector2.ZERO,b.size).grow(-4)
		for i in 12:
			var frac:=i/12.
			var tone:=Color(1.,.94,.67,(1.-frac)*.27) if not alternative else Color(.64,.94,1.,(1.-frac)*.13)
			var w:=7.-minf(4.,i)
			b.draw_rect(Rect2(w,2.+frac*(b.size.y-4.)*.65,b.size.x-w*2.,(b.size.y-4.)*.65/12.),tone)
		b.draw_style_box(plate(Color.TRANSPARENT,Color("d5efef30") if alternative else Color("90461366"),6),bounds)
		b.draw_line(Vector2(10,3),Vector2(b.size.x-10,3),Color("fff6c57c"),1.0,true)
		b.draw_line(Vector2(9,b.size.y-2),b.size-Vector2(9,2),Color("35180455"),2.,true))


static func map_material()->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""shader_type canvas_item;
	void fragment() {
		float d = length(UV - vec2(0.5));
		float aa = max(fwidth(d), 0.002);
		COLOR.a *= 1.0 - smoothstep(0.48-aa*0.5,0.48+aa*0.5,d);
		float l = dot(normalize(UV-vec2(.5)+vec2(.0001)), vec2(-.53,-.8));
		vec3 bronze = mix(vec3(.51,.28,.10),vec3(1.,.87,.54),.57+.41*l);
		bronze += .23*pow(abs(l),9.);
		COLOR.rgb = mix(COLOR.rgb * vec3(1.06,.94,.9),bronze,smoothstep(.422-aa,.422+aa,d));
		COLOR.rgb = mix(COLOR.rgb,vec3(.99,.8,.47),smoothstep(.466-aa,.466+aa,d));
	}"""
	return m

static func gleam(canvas:CanvasItem, center:Vector2, r:float, tone:Color)->void:
	if r < .5: return
	var shape:=PackedVector2Array()
	for i in 8:
		shape.append(center+Vector2.from_angle(i*PI*.25)*r*(1. if i%2==0 else .27))
	canvas.draw_colored_polygon(shape,tone)

static func role_medallion(identity:Control,tint:Color)->void:
	identity.draw.connect(func():
		var center:=Vector2(26,36)
		identity.draw_circle(center,26.,Color("11211f"),true,-1,true)
		identity.draw_circle(center,24.,Color(tint,.14),true,-1,true)
		identity.draw_arc(center,25.,0.,TAU,64,Color(tint,.56),1.1,true)
		identity.draw_arc(center,25.,3.5,5.3,24,tint,1.55,true))

static func rise(item:Control,wait:float)->void:
	item.modulate.a=0.
	var anim:=item.create_tween()
	anim.tween_property(item,"modulate:a",1.,.16).set_delay(wait).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

static func seat(item:TextureRect)->void:
	item.pivot_offset=item.size*.5
	item.scale=Vector2(.72,.72)
	var anim:=item.create_tween()
	anim.tween_property(item,"scale",Vector2(1.055,1.055),.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	anim.tween_property(item,"scale",Vector2.ONE,.09)
