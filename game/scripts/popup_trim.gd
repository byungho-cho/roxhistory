extends Control
## Shared decoration and state feedback for RoxHistory dialogs.
const INK=preload("res://scripts/hunt_guide_ink.gd")
const CROSS=preload("res://assets/ui/building-menu-integrated-v004/close-normal.png")
const GOLD=Color("ffdc92")
const IVORY=Color("fff2d3")
const MUTE=Color("bdd5d1")
const SKY=Color("92dff7")
const REWARD_ART=preload("res://assets/ui/forest-selection-preview/forest.webp")
const CLIFF=preload("res://assets/ui/forest-selection-preview/Ch03-Bangudae.webp")
const VILLAGE=preload("res://era_art/pre.png")
var kind:String
var mode:String
var source:Button
var animated:=false
var elapsed:=0.0

static func layer(p:Node,r:Rect2,k:String,m:=""):
	var part=new()
	part.kind=k
	part.mode=m
	part.position=r.position
	part.size=r.size
	part.mouse_filter=MOUSE_FILTER_IGNORE
	p.add_child(part)
	part.set_process(false)
	return part

static func label(p:Control,s:String,r:Rect2,pt:int,col:=IVORY,weight:=750,align:=HORIZONTAL_ALIGNMENT_CENTER)->Label:
	var t:=Label.new()
	t.text=s
	t.position=r.position
	t.size=r.size
	t.horizontal_alignment=align
	t.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	t.add_theme_font_override("font",INK.typeface(weight))
	t.add_theme_font_size_override("font_size",pt)
	t.add_theme_color_override("font_color",col)
	t.add_theme_color_override("font_shadow_color",Color("00090ba6"))
	t.add_theme_constant_override("shadow_offset_y",2 if pt>=23 else 1)
	p.add_child(t)
	return t

static func paint_button(b:Button,m:String,pt:=19):
	for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
		b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var skin=layer(b,Rect2(Vector2.ZERO,b.size),"button",m)
	skin.source=b
	skin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for sig in [b.button_down,b.button_up,b.mouse_entered,b.mouse_exited,b.focus_entered,b.focus_exited,b.resized]:
		sig.connect(skin.queue_redraw)
	var t=label(skin,b.text,Rect2(),pt,Color("4a230a") if m=="gold" else IVORY,820)
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.add_theme_color_override("font_shadow_color",Color("fff3b699") if m=="gold" else Color("180d08aa"))
	b.accessibility_name=b.text
	b.set_meta("semantic_text",b.text)
	for state in ["font_color","font_hover_color","font_pressed_color","font_disabled_color","font_focus_color","font_hover_pressed_color","font_outline_color","font_shadow_color"]:b.add_theme_color_override(state,Color.TRANSPARENT)
	b.add_theme_font_size_override("font_size",pt)
	b.add_theme_constant_override("outline_size",0)
	b.button_down.connect(func():t.position.y=1.5)
	b.button_up.connect(func():t.position.y=0.)

static func cross(b:Button,radius:=0.):
	if b.has_meta("seal_close"):return
	b.set_meta("seal_close",true)
	for child in b.get_children():
		if child is TextureRect:child.hide()
	b.self_modulate=Color.TRANSPARENT
	b.accessibility_name="닫기"
	var art=layer(b,Rect2(Vector2.ZERO,b.size),"cross")
	art.source=b
	art.radius_hint=radius
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for sig in [b.button_down,b.button_up,b.mouse_entered,b.mouse_exited,b.resized]:sig.connect(art.queue_redraw)

func sparkle():
	animated=true
	set_process(true)

func _process(delta):
	elapsed+=delta
	if elapsed>=1.05:
		animated=false
		set_process(false)
	queue_redraw()

func poly(points:Array,fill:Color):
	draw_colored_polygon(PackedVector2Array(points),fill)

func line(points:Array,col:Color,w:=1.0):
	draw_polyline(PackedVector2Array(points),col,w,true)

func flat(r:Rect2,rad:int,fill:Color,edge:=Color.TRANSPARENT,w:=0,shadow:=0):
	var box:=StyleBoxFlat.new()
	box.bg_color=fill
	box.set_corner_radius_all(rad)
	box.border_color=edge
	box.set_border_width_all(w)
	if shadow:
		box.shadow_size=shadow
		box.shadow_color=Color("030a0fd1")
		box.shadow_offset=Vector2(0,4)
	draw_style_box(box,r)

func wash(r:Rect2,a:Color,b:Color,horizontal:=false):
	var c=r.position
	var d=r.end
	var pts=PackedVector2Array([c,Vector2(d.x,c.y),d,Vector2(c.x,d.y)])
	draw_polygon(pts,PackedColorArray([a,b,b,a] if horizontal else [a,a,b,b]))

func diamond(v:Vector2,r:float,c:Color):
	poly([v+Vector2(-r,0),v+Vector2(0,-r),v+Vector2(r,0),v+Vector2(0,r)],c)

func gem(v:Vector2,r:float):
	diamond(v,r+1.6,Color("38230e"))
	diamond(v,r,Color("c58a43"))
	diamond(v+Vector2(0,-.65),r*.73,Color("ffe6a1"))
	diamond(v,r*.36,Color("995326"))

func rule(x:float,y:float,w:float):
	for j in [-1,1]:
		draw_set_transform(Vector2(x+w*.5,y),0,Vector2(j,1))
		wash(Rect2(11,0,w*.5-11,1.3),Color("ffc572"),Color("ffcf791a"),true)
		line([Vector2(7,0),Vector2(14,-3),Vector2(35,0)],Color("d39d55"),1)
	draw_set_transform(Vector2.ZERO)
	gem(Vector2(x+w*.5,y),5.)

func radial(c:Vector2,r:Vector2,tint:Color):
	# Use individual wedges so the brightest point stays at the center.
	for i in 42:
		var a=Vector2.RIGHT.rotated(i*TAU/42)*r
		var b=Vector2.RIGHT.rotated((i+1)*TAU/42)*r
		draw_polygon(PackedVector2Array([c,c+a,c+b]),PackedColorArray([tint,Color(tint,0),Color(tint,0)]))

func scene(tex:Texture2D,r:Rect2,alpha:float):
	var bounds=Vector2(tex.get_size())
	var extent:Vector2=r.size/maxf(r.size.x/bounds.x,r.size.y/bounds.y)
	draw_texture_rect_region(tex,r,Rect2((bounds-extent)*.5,extent),Color(1,1,1,alpha))

func corners():
	for left in [true,false]:
		for top in [true,false]:
			draw_set_transform(Vector2(0 if left else size.x,0 if top else size.y),0,Vector2(1 if left else -1,1 if top else -1))
			var p=[Vector2(10,58),Vector2(10,25),Vector2(25,10),Vector2(68,10)]
			line(p,Color("563719"),5.)
			line(p,Color("e4b86d"),1.6)
			line([Vector2(16,46),Vector2(16,32),Vector2(32,16),Vector2(47,16)],Color("b78547"),1.6)
			line([Vector2(11,42),Vector2(16,37),Vector2(21,42),Vector2(16,47),Vector2(11,42)],Color("ebbe73"),1.3)
			line([Vector2(42,11),Vector2(37,16),Vector2(42,21),Vector2(47,16),Vector2(42,11)],Color("ebbe73"),1.3)
			gem(Vector2(23,23),4)
	draw_set_transform(Vector2.ZERO)

func panel():
	var r=Rect2(Vector2.ZERO,size)
	var w=size.x
	var h=size.y
	var bg=Color("101f33") if mode=="battle" else Color("102425")
	flat(r.grow(2),20,Color("271c11"),Color("2e1c0b"),2,14)
	flat(r,18,Color("86582b"),Color("ddac5f"),2)
	flat(r.grow(-3),16,Color("42331f"),Color("ffe3a2"),1)
	flat(r.grow(-5),14,bg,Color("161714"),1)
	flat(r.grow(-9),11,bg,Color("9b7848"),1)
	var inner=r.grow(-11)
	wash(Rect2(11,11,w-22,h*.55),Color("243f61") if mode=="battle" else Color("28504d"),Color(bg,0))
	if mode=="leave":
		var land=Rect2(170,11,w-181,h-22)
		draw_rect(inner,bg)
		scene(VILLAGE,land,.89)
		wash(land,bg,Color(bg,0),true)
		wash(Rect2(170,11,145,h-22),bg,Color(bg,0),true)
		wash(Rect2(11,h*.48,w-22,h*.52-11),Color(bg,0),bg)
		wash(Rect2(32,99,176,1.6),Color("f3bd67"),Color("ffc26836"),true)
		gem(Vector2(32,99),3.8)
		gem(Vector2(210,99),3.5)
	elif mode in ["relic","video"]:
		var relic=mode=="relic"
		var field=Color("132b35") if relic else Color("21263a")
		draw_rect(inner,field)
		scene(CLIFF if relic else REWARD_ART,inner,.29 if relic else .18)
		wash(inner,Color(field,.15),field)
		wash(Rect2(11,11,w-22,152),Color("0c2029ee"),Color(field,0.))
		radial(Vector2(w*.5,196),Vector2(318,180),Color("74918b4f") if relic else Color("8572c488"))
		rule(55,105,w-110)
	elif mode=="cancel":
		rule(38,82,w-76)
		flat(Rect2(34,146,w-68,128),10,Color("0a1d20"),Color("726145"),1)
		wash(Rect2(36,148,w-72,32),Color("3557557a"),Color("25434499"))
		draw_line(Vector2(36,180),Vector2(w-36,180),Color("cfaa6266"))
		draw_line(Vector2(52,226),Vector2(w-52,226),Color("abcab026"))
		for y in [203,249]:
			line([Vector2(359,y-4),Vector2(364,y),Vector2(359,y+4)],Color("ddbb7b"),2)
			line([Vector2(369,y-4),Vector2(374,y),Vector2(369,y+4)],Color("ddbb7b99"),2)
		wash(Rect2(w-180,181,141,90),Color("ffcf6800"),Color("ffcf6815"),true)
	elif mode=="settings":
		rule(40,86,w-80)
	wash(Rect2(65,1,w*.5-65,2),Color("ffeda811"),Color("ffefba"),true)
	wash(Rect2(w*.5,1,w*.5-65,2),Color("ffefba"),Color("ffeda811"),true)
	corners()
	for y in [4,h-4]:
		var c=Vector2(w*.5,y)
		for sg in [-1,1]:
			draw_set_transform(c,0,Vector2(sg,1))
			poly([Vector2(0,-4),Vector2(56,0),Vector2(14,2),Vector2(0,5)],Color("c28946"))
			line([Vector2(3,-3),Vector2(50,0)],Color("fff0b7"))
		draw_set_transform(Vector2.ZERO)
		gem(c,6.4)

func plate():
	var down=source.button_pressed
	var hover=source.is_hovered()
	var r=Rect2(Vector2(0,2 if down else 0),size-Vector2(0,3))
	if size.x<12 or size.y<12:return
	var pal={
	"gold":["5d340d","ffdc86","ffe99b","efad41","dc8c25","ffc954","fff3be","9f5514"],
	"red":["471910","d89864","c76d48","a4412b","8d3022","ae4930","fda571","602314"],
	"teal":["0a1417","b7905c","406362","2c4c4d","203c41","2b484a","9bb1a0","11272c"]}[mode]
	var v=[]
	for i in pal:v.append(Color(i).lightened(.07) if hover and not down else Color(i))
	flat(r.grow(1),10,v[0],Color("18120a"),1,3)
	flat(r,9,v[3],v[1],2)
	var mid=Rect2(r.position+Vector2(3,4),r.size-Vector2(6,8))
	wash(Rect2(mid.position,Vector2(mid.size.x,mid.size.y*.48)),v[2],v[3])
	wash(Rect2(mid.position+Vector2(0,mid.size.y*.48),Vector2(mid.size.x,mid.size.y*.52)),v[4],v[5])
	flat(r.grow(-4),6,Color.TRANSPARENT,Color(v[7],.58),1)
	draw_line(Vector2(8,r.position.y+3),Vector2(size.x-8,r.position.y+3),v[6],1.4)
	if r.size.x>=145:
		for x in [16,r.size.x-16]:
			var c=Vector2(x,r.get_center().y)
			diamond(c+Vector2.DOWN,5.1,Color(v[6],.56))
			diamond(c,5.1,v[7])
			diamond(c,2.65,v[3])
	if down:flat(r,9,Color("140e0b35"))

func halo():
	var c=size*.5
	var tint=Color("89deff") if mode=="relic" else Color("ffb379") if mode=="chopper" else GOLD
	var t=elapsed if animated else 1.05
	radial(c,Vector2(210,127),Color(tint,.30))
	for i in 32:
		var dir=Vector2.RIGHT.rotated(i*TAU/32+.17*t)
		var d=114+23*sin(i*23.4)
		draw_polygon(PackedVector2Array([c,c+dir.rotated(-.044)*d,c+dir.rotated(.044)*d]),PackedColorArray([Color(tint,.17),Color(tint,0),Color(tint,0)]))
	for radius in [87,93]:
		draw_arc(c,radius,0.,TAU,96,Color(tint,.47 if radius==87 else .18),1.5,true)
	for j in 4:
		draw_arc(c,93,j*PI*.5+.18,j*PI*.5+1.39,30,Color(tint,.8),1.5,true)
		gem(c+Vector2.RIGHT.rotated(j*PI*.5)*93,4.8)
	for i in 18:
		var pos=c+Vector2.RIGHT.rotated(i*2.39996)*Vector2(1.65,.71)*(88+42*(.5+sin(i*47.)*.5))
		pos.y+=(1.-t)*11
		var r=(2.7 if i%3==0 else 1.1)*(1+.29*sin(t*9+i))
		draw_line(pos-Vector2(r,0),pos+Vector2(r,0),Color(tint,.9),1.25,true)
		draw_line(pos-Vector2(0,r*1.6),pos+Vector2(0,r*1.6),Color(tint,.9),1.25,true)
		draw_circle(pos,r*.61,Color("fff9d6"),true,-1,true)

func _draw():
	match kind:
		"rim":inlay()
		"frame":panel()
		"button":plate()
		"halo":halo()
		"cross":
			var span=(radius_hint*2.1 if radius_hint>0. else minf(59.,minf(size.x,size.y)))*(1.05 if source.button_pressed else 1.16)
			draw_texture_rect(CROSS,Rect2((size-Vector2.ONE*span)*.5,Vector2.ONE*span),false)
		"row":
			var r=Rect2(Vector2.ZERO,size)
			flat(r,10,Color("203c3d"),Color("b39159a8"),1)
			wash(r.grow(-3),Color("68938522"),Color("10232245"))
			var c=Vector2(42,size.y*.5)
			draw_circle(c+Vector2(0,2),28,Color("040b1096"),true,-1,true)
			draw_circle(c,27,Color("102326"),true,-1,true)
			radial(c+Vector2(0,-7),Vector2(22,18),Color("41737292"))
			draw_arc(c,22,0,TAU,52,Color("f0bf725e"),1.,true)
			draw_arc(c,26,0.,TAU,60,Color("9e7940"),1.75,true)
			draw_arc(c,26,PI,TAU,30,Color("ffdf94"),1.45,true)
			draw_line(Vector2(81,13),Vector2(81,size.y-13),Color("d3b97c57"))
			if source.is_hovered():flat(r,10,Color("ffdb8010"),GOLD,1)
			if source.button_pressed:flat(r,10,Color("030f1466"))


# A Node2D keeps the non-interactive rim out of the container's sizing pass.
var radius_hint:=0.
static func rim(host:Control,variant:="jade",u:=1.0):
	if host.has_meta("trim_rim"):return
	host.set_meta("trim_rim",true)
	var surround:=Node2D.new()
	surround.name="Inlay"
	host.add_child(surround)
	var linework=layer(surround,Rect2(Vector2.ZERO,host.size/u),"rim",variant)
	linework.scale=Vector2.ONE*u
	host.resized.connect(func():
		linework.size=host.size/u
		linework.queue_redraw())

func inlay():
	var r:=Rect2(Vector2.ZERO,size)
	if size.x<98 or size.y<60:return
	var cool=mode=="steel"
	var small=mode in ["small","clip","story","midnight"]
	var edge=Color("8eaecb") if cool else Color("c58f48")
	var light=Color("e5f1ff") if cool else Color("ffe2a0")
	var dark=Color("172436") if cool else Color("42280f")
	var rad=12 if small or cool else 16
	var w=size.x
	var h=size.y
	flat(r.grow(.8),rad+1,Color.TRANSPARENT,dark,2)
	flat(r,rad,Color.TRANSPARENT,edge,2)
	flat(r.grow(-2),rad-2,Color.TRANSPARENT,Color(light,.86),1)
	flat(r.grow(-5),rad-4,Color.TRANSPARENT,Color(edge,.66),1)
	for sx in [-1,1]:
		for sy in [-1,1]:
			if sx==-1 and sy==1 and mode in ["story","midnight"]:continue
			var at=Vector2(0 if sx==1 else w,0 if sy==1 else h)
			draw_set_transform(at,0,Vector2(sx,sy)*(.64 if small else .89))
			line([Vector2(10,59),Vector2(10,23),Vector2(23,10),Vector2(64,10)],dark,4.)
			line([Vector2(10,59),Vector2(10,23),Vector2(23,10),Vector2(64,10)],light,1.8)
			line([Vector2(15,37),Vector2(15,30),Vector2(30,15),Vector2(37,15)],edge,1.3)
			gem(Vector2(21,21),3.9)
			for v in [Vector2(16,42),Vector2(42,16)]:
				diamond(v,5.2,edge)
				diamond(v,2.8,dark)
				diamond(v,1.3,light)
	draw_set_transform(Vector2.ZERO)
	for y in [3.,h-3.]:
		if mode=="clip" and y>h*.5:continue
		for sn in [1,-1]:
			draw_set_transform(Vector2(w*.5,y),0,Vector2(sn,1))
			poly([Vector2(4,-1.8),Vector2(42,0),Vector2(4,1.8)],light)
		draw_set_transform(Vector2.ZERO)
		gem(Vector2(w*.5,y),4.4 if small else 5.7)

# Keep native button text, optional icon children and mutable disabled state.
static func face(b:Button,tone:String,studs:=true):
	if b.has_meta("foil"):return
	b.set_meta("foil",tone)
	var gold=tone=="gold"
	for st in ["normal","hover","pressed","focus","hover_pressed","disabled"]:
		b.add_theme_stylebox_override(st,StyleBoxEmpty.new())
		b.add_theme_color_override("font_color" if st=="normal" else "font_"+st+"_color",Color("a8b7b5") if st=="disabled" else Color("492409") if gold else IVORY)
	var fill:=StyleBoxFlat.new()
	fill.set_corner_radius_all(9)
	fill.set_border_width_all(2)
	fill.shadow_size=3
	fill.shadow_offset=Vector2(0,2)
	fill.shadow_color=Color("050c1388")
	var inset:=StyleBoxFlat.new()
	inset.set_corner_radius_all(6)
	inset.set_border_width_all(1)
	inset.draw_center=false
	var palette={
		"gold":["ffdd88","ffe496","edab43","dd8b24","ffc55a","8e4a14"],
		"red":["e7ab6e","c66a4a","a2412a","892e20","b14a31","5a2215"],
		"teal":["ae8e5e","406462","2e4f50","203b40","2b4849","102528"],
		"blue":["9ebdda","3b5976","244465","172f50","284568","0d213b"],
		"ink":["c19c63","5f493b","493729","34261f","463125","211612"],
		"off":["576667","354442","343f40","2a3434","263132","1a2424"]}
	b.draw.connect(func():
		if b.size.x<18 or b.size.y<18:return
		var muted=b.disabled or b.get_meta("lacks_material",false)
		var press=b.button_pressed and not muted
		var p=palette["off" if muted else tone]
		var r:=Rect2(0,2 if press else 0,b.size.x,b.size.y-2)
		fill.bg_color=Color(p[2])
		fill.border_color=Color("ffe4b4") if b.is_hovered() and not muted else Color(p[0])
		b.draw_style_box(fill,r)
		var top:=r.grow(-3)
		top.size.y*=.5
		for i in [1,3]:
			var a:=top.position
			var d:=top.end
			b.draw_polygon(PackedVector2Array([a,Vector2(d.x,a.y),d,Vector2(a.x,d.y)]),PackedColorArray([Color(p[i]),Color(p[i]),Color(p[i+1]),Color(p[i+1])]))
			top.position.y+=top.size.y
		inset.border_color=Color(Color(p[5]),.7)
		b.draw_style_box(inset,r.grow(-4))
		if studs and b.size.x>142. and b.get_theme_font("font").get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x < b.size.x-52:
			for x in [16.,b.size.x-16.]:
				var c:=Vector2(x,r.get_center().y)
				b.draw_polyline(PackedVector2Array([c+Vector2.LEFT*4,c+Vector2.UP*4,c+Vector2.RIGHT*4,c+Vector2.DOWN*4,c+Vector2.LEFT*4]),Color(p[5]),1.55,true)
		if press:b.draw_rect(r.grow(-3),Color("080f122e"))
		if b.has_focus():b.draw_rect(r.grow(-5),Color("fff4cd85"),false,1.,true)
		if not b.text.is_empty():
			var font:=b.get_theme_font("font")
			var pt:=b.get_theme_font_size("font_size")
			while pt>12 and font.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x > b.size.x-16:pt-=1
			var origin:=Vector2(3,roundf(r.get_center().y+(font.get_ascent(pt)-font.get_descent(pt))*.5))
			b.draw_string(font,origin,b.text,HORIZONTAL_ALIGNMENT_CENTER,b.size.x-6,pt,Color("bdcac7") if muted else Color("492409") if gold else IVORY)
	)
