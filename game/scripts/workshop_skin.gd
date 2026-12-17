extends RefCounted
const V=preload("res://scripts/village_ui.gd")
const TEXT=Color("fff3d9")
const HONEY=Color("ffda91")
const DIM=Color("bfd0cc")
const LINE=Color("98aaa343")
const INK=Color("112125f5")

static func pane(parent:Control,r:Rect2,base:=INK,line:=Color("c5a16a"),rad:=16,shadow:=8)->Panel:
	var p:=Panel.new()
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel",V.plate(base,line,rad,shadow))
	parent.add_child(p)
	p.position=r.position
	p.size=r.size
	return p

static func frame(parent:Control,r:Rect2)->Panel:
	var p:=pane(parent,r)
	var e:=V.Edge.new()
	e.size=r.size
	e.amber=true
	p.add_child(e)
	return p

static func label(p:Control,s:String,r:Rect2,pt:=19,col:=TEXT,mid:=true)->Label:
	return V.label_on(p,s,r,pt,col,mid)

static func rule(p:Control,x:float,y:float,w:float):
	pane(p,Rect2(x,y,w,1),LINE,Color.TRANSPARENT,0,0)

static func header(p:Control,title:String):
	var a:=Node2D.new()
	p.add_child(a)
	a.draw.connect(func():
		var c:=Vector2(31,31)
		a.draw_circle(c,29,INK,true,-1,true)
		a.draw_arc(c,28,0,TAU,72,HONEY,1.6,true)
		a.draw_arc(c,24,0,TAU,72,Color("b89c6966"),1,true)
		a.draw_polyline(PackedVector2Array([c+Vector2(2,-10),c+Vector2(-9,0),c+Vector2(2,10)]),TEXT,3,true)
		a.draw_line(c+Vector2(-8,0),c+Vector2(12,0),TEXT,3,true)
	)
	var t:=label(p,title,Rect2(77,0,260,60),34,TEXT,false)
	t.add_theme_color_override("font_shadow_color",Color("080b0d"))
	t.add_theme_constant_override("shadow_offset_y",2)
	t.add_theme_color_override("font_outline_color",Color("1918138a"))
	t.add_theme_constant_override("outline_size",4)

static func wash(parent:Control,r:Rect2,top:Color,low:Color):
	var g:=GradientTexture2D.new()
	g.gradient=Gradient.new()
	g.gradient.colors=PackedColorArray([top,low])
	g.fill_to=Vector2.DOWN
	var image:=TextureRect.new()
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.texture=g
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	image.position=r.position
	image.size=r.size
	parent.add_child(image)

static func haze(parent:Control,r:Rect2,col:Color):
	var t:=GradientTexture2D.new()
	t.fill=GradientTexture2D.FILL_RADIAL
	t.fill_from=Vector2(.5,.5)
	t.fill_to=Vector2(1.,.5)
	t.gradient=Gradient.new()
	t.gradient.colors=PackedColorArray([col,Color(col,0.)])
	var a:=TextureRect.new()
	a.texture=t
	a.mouse_filter=Control.MOUSE_FILTER_IGNORE
	a.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	a.position=r.position
	a.size=r.size
	parent.add_child(a)
	return a

static func tile(p:Control,r:Rect2,sel:bool)->Panel:
	var a:=pane(p,r,Color("51432f") if sel else Color("213438"),Color("ffcf79") if sel else Color("455655"),10,0)
	if sel:
		pane(a,Rect2(Vector2.ZERO,r.size).grow(-4),Color.TRANSPARENT,Color("fac67477"),7,0)
		haze(a,Rect2(Vector2.ZERO,r.size),Color("ffc86648"))
	return a

static func action(p:Control,r:Rect2,caption:String,enabled:=true,primary:=true,sz:=22):
	var ink:=Color("38210d") if enabled and primary else TEXT if enabled else Color("a1aaa8")
	var plate:=pane(p,r,Color("be8541") if enabled and primary else Color("2c4244") if enabled else Color("293538"),Color("ffda91") if primary and enabled else Color("677878") if enabled else Color("465556"),10,2)
	if enabled and primary:
		plate.draw.connect(func():
			for i in range(2,int(r.size.y)-2):
				var dx:=maxf(2.,8.-minf(i,r.size.y-i))
				plate.draw_line(Vector2(dx,i),Vector2(r.size.x-dx,i),Color("ffe29c").lerp(Color("dc9c46"),i/r.size.y),1.)
			for x in [19,r.size.x-19]:
				var y:=r.size.y*.5
				plate.draw_polyline(PackedVector2Array([Vector2(x,y-6),Vector2(x+4,y),Vector2(x,y+6),Vector2(x-4,y),Vector2(x,y-6)]),Color("936327"),1.45,true)
		)
	label(p,caption,r,sz,ink)

static func disc(parent:Control,center:Vector2,tint:Color,motion:bool):
	haze(parent,Rect2(center-Vector2(260,108),Vector2(520,260)),Color("100e0bd9"))
	var base:=Node2D.new()
	base.position=center
	base.scale=Vector2(.97,.405)
	parent.add_child(base)
	base.draw.connect(func():
		for i in range(22,-1,-1):
			base.draw_circle(Vector2(0,i),186,Color("302723") if i>13 else Color("ad8351") if i in [12,13] else Color("183033"),true,-1,true)
		for i in 50:
			var alpha:=.012+float(i)*.00038
			base.draw_circle(Vector2(0,-24),142-i*2,Color(tint,alpha))
		for r in [184.,177.,151.,143.,97.,91.]:
			base.draw_arc(Vector2.ZERO,r,0,TAU,160,Color("e5bd78") if r in [184.,151.,91.] else Color("9b8356"),2.4,true)
		for i in 72:
			var d:=Vector2.RIGHT.rotated(TAU*i/72)
			if i%6==0:
				var v:=d.orthogonal()*5
				base.draw_colored_polygon(PackedVector2Array([d*152,d*164+v,d*176,d*164-v]),HONEY)
			else:base.draw_line(d*158,d*169,Color("bda170"),1.7,true)
		for i in 12:
			var d:=Vector2.RIGHT.rotated(TAU*i/12)
			var v:=d.orthogonal()*11
			base.draw_polyline(PackedVector2Array([d*102,d*119-v,d*138,d*119+v,d*102]),Color("d4b57e80"),1.7,true)
	)
	var inner:=Node2D.new()
	base.add_child(inner)
	inner.draw.connect(func():
		for i in range(3):
			var a:=TAU*i/3.
			for j in 22:
				inner.draw_arc(Vector2.ZERO,87.,a+j*.046,a+(j+1)*.046,4,Color(tint,.032*j),3.,true)
			inner.draw_circle(Vector2.RIGHT.rotated(a+1.)*87,4,TEXT,true,-1,true)
	)
	if motion:
		inner.create_tween().set_loops().tween_property(inner,"rotation",TAU,15.).from(0.)
		for i in 14:
			var s:=Node2D.new()
			parent.add_child(s)
			var origin:=center+Vector2(sin(i*2.4)*128,-12+sin(i*1.3)*17)
			s.position=origin
			s.draw.connect(func():
				s.draw_line(Vector2(-2.5,0),Vector2(2.5,0),HONEY,1.4,true)
				s.draw_line(Vector2(0,-3.8),Vector2(0,3.8),TEXT,1.35,true))
			s.modulate.a=0.
			var tw:=s.create_tween().set_loops()
			tw.tween_interval(.07*i)
			tw.tween_property(s,"position",origin+Vector2(cos(i)*19.,-90.-(i%4)*19.),2.15).from(origin)
			tw.parallel().tween_property(s,"modulate:a",.87,.55)
			tw.parallel().tween_property(s,"modulate:a",0.,1.).set_delay(1.1)
	haze(parent,Rect2(center-Vector2(183,91),Vector2(366,180)),Color(tint,.55))
	haze(parent,Rect2(center-Vector2(116,34),Vector2(232,68)),Color("0b1216e9"))
	haze(parent,Rect2(center-Vector2(208,317),Vector2(416,402)),Color("0b2028c0"))
	haze(parent,Rect2(center-Vector2(166,267),Vector2(332,341)),Color(tint,.47))

static func burst(host:Control,c:Vector2):
	for i in 18:
		var f:=Node2D.new()
		host.add_child(f)
		var d:=Vector2.RIGHT.rotated(i*2.4)
		f.position=c+d*50.
		f.draw.connect(func():
			f.draw_line(Vector2(-4,0),Vector2(4,0),HONEY,1.45,true)
			f.draw_line(Vector2(0,-7),Vector2(0,7),TEXT,2,true))
		var t:=f.create_tween().set_parallel()
		t.tween_property(f,"position",c+d*(108.+i%5*14.)+Vector2(0,-36),.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(f,"scale",Vector2.ZERO,.43).set_delay(.14)
		t.chain().tween_callback(f.queue_free)
