extends RefCounted
const V=preload("res://scripts/village_ui.gd")
const W=preload("res://scripts/workshop_skin.gd")
const Serif=preload("res://assets/ui/hunt-prep-02e/NotoSerifKR-Bold.ttf")
const Ink=preload("res://scripts/hunt_guide_ink.gd")
const WHITE=Color("f1f6ff")
const SILVER=Color("adcbe5")
const STEEL=Color("7d9fbe")
const GOLD=Color("ffdb95")
const NAVY=Color("0d1d34fc")
const ICE=Color("a4dfff")
var hunt:=true
var text:=WHITE
var soft:=SILVER
var edge:=STEEL
var bright:=ICE
var tile:=Color("1a304c")
var panel:Control
var app

func _init(game:Node):
	app=game
	hunt=game.screen in ["hunt","hunt_select"]
	if not hunt:
		text=V.IVORY
		edge=V.BRASS
		soft=V.MUTED
		bright=GOLD
		tile=Color("203535")

static func chamfer(obj:Control,r:Rect2,d:float,col:Color,stroke:Color,th:=1.5):
	var a:=r.position
	var b:=r.end
	var pts:=PackedVector2Array([a+Vector2(d,0),Vector2(b.x-d,a.y),Vector2(b.x,a.y+d),b-Vector2(0,d),b-Vector2(d,0),Vector2(a.x+d,b.y),Vector2(a.x,b.y-d),a+Vector2(0,d),a+Vector2(d,0)])
	if col.a>0.:obj.draw_colored_polygon(pts,col)
	obj.draw_polyline(pts,stroke,th,true)

static func metal(parent:Control,r:Rect2,u:=1.,divider:=0.)->Control:
	var p:=Control.new()
	p.position=r.position
	p.size=r.size
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	p.draw.connect(func():
		var bounds:=Rect2(Vector2.ZERO,p.size)
		chamfer(p,Rect2(Vector2(0,4)*u,p.size),14*u,Color("05101d8f"),Color("050e1f35"),5*u)
		chamfer(p,bounds,14*u,NAVY,Color("071222"),4*u)
		chamfer(p,bounds.grow(-1*u),13*u,Color.TRANSPARENT,STEEL,1.35*u)
		chamfer(p,bounds.grow(-6*u),10*u,Color.TRANSPARENT,Color("749cc755"),u)
		var a:=Vector2(9,15)*u
		var b:=Vector2(p.size.x-9*u,minf(p.size.y-14*u,158*u))
		p.draw_polygon(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]),PackedColorArray([Color("79b0f02f"),Color("6299da12"),Color("87bafa00"),Color("87bafa00")]))
		for side in [1,-1]:
			for top in [1,-1]:
				var v:=Vector2(side,top)
				var c:=Vector2(0 if side>0 else p.size.x,0 if top>0 else p.size.y)
				p.draw_polyline(PackedVector2Array([c+v*Vector2(37,6)*u,c+v*Vector2(16,6)*u,c+v*Vector2(6,16)*u,c+v*Vector2(6,37)*u]),SILVER,1.6*u,true)
				p.draw_circle(c+v*14*u,1.75*u,Color("ebca8f"),true,-1,true)
		if divider>0:
			p.draw_line(Vector2(25*u,divider),Vector2(p.size.x-25*u,divider),Color("839ebd99"),u,true)
	)
	return p

static func cross(b:Button,rad:float):
	b.draw.connect(func():
		var c:=b.size*.5
		var r:=rad*(.91 if b.button_pressed else 1.)
		b.draw_circle(c+Vector2(0,2),r+2,Color("071125bb"),true,-1,true)
		b.draw_circle(c,r,Color("294361") if b.is_hovered() else Color("11253d"),true,-1,true)
		b.draw_arc(c,r,0,TAU,80,STEEL,r*.085,true)
		b.draw_arc(c,r,-2.82,-.4,42,Color("e3f3ff"),r*.075,true)
		b.draw_arc(c,r*.84,0,TAU,72,Color("a9cae380"),r*.04,true)
		for d in [Vector2(.315,.315),Vector2(.315,-.315)]:
			b.draw_line(c+d*r,c-d*r,WHITE,r*.12,true)
			for j in [1,-1]:b.draw_circle(c+d*r*j,.06*r,WHITE,true,-1,true))

static func glyph(o:Control,c:Vector2,i:String,t:Color,k:=1.):
	o.draw_set_transform(c,0,Vector2.ONE*k)
	match i:
		"audio","muted":
			o.draw_colored_polygon(PackedVector2Array([Vector2(-13,-5),Vector2(-7,-5),Vector2(0,-11),Vector2(0,11),Vector2(-7,5),Vector2(-13,5)]),t)
			if i=="audio":
				for r in [8.,13.]:o.draw_arc(Vector2(-1,0),r,-.8,.8,24,t,2.,true)
			else:
				for d in [-1,1]:o.draw_line(Vector2(5,4*d),Vector2(13,-4*d),t,2.2,true)
		"music":
			o.draw_polyline(PackedVector2Array([Vector2(-6,7),Vector2(-6,-7),Vector2(9,-11),Vector2(9,4)]),t,2.4,true)
			o.draw_line(Vector2(-6,-4),Vector2(9,-8),t,2.,true)
			for v in [Vector2(-9,7),Vector2(6,4)]:o.draw_circle(v,4.3,t,true,-1,true)
		"wave":
			for j in 5:
				var h:float=[4.,8.,13.,6.,4.][j]
				o.draw_line(Vector2((j-2)*5,-h),Vector2((j-2)*5,h),t,2.8,true)
		"swords":
			for s in [1.,-1.]:
				o.draw_line(Vector2(12*s,-12),Vector2(-11*s,11),t,2.8,true)
				o.draw_line(Vector2(-10*s,2),Vector2(-2*s,10),t,2.8,true)
		"bell":
			o.draw_arc(Vector2(0,-2),8,PI,TAU,24,t,2.1,true)
			o.draw_polyline(PackedVector2Array([Vector2(-8,-2),Vector2(-9,4),Vector2(-11,7),Vector2(11,7),Vector2(9,4),Vector2(8,-2)]),t,2.1,true)
			o.draw_circle(Vector2(0,-10),2,t,true,-1,true)
			o.draw_arc(Vector2(0,8),3,0,PI,12,t,2.,true)
		"book":
			for j in [-1.,1.]:
				o.draw_polyline(PackedVector2Array([Vector2(0,-6),Vector2(5*j,-9),Vector2(12*j,-9),Vector2(12*j,8),Vector2(6*j,8),Vector2(0,11),Vector2(0,-6)]),t,2.,true)
		"back","next":
			var h:=1 if i=="back" else -1
			o.draw_polyline(PackedVector2Array([Vector2(5*h,-9),Vector2(-4*h,0),Vector2(5*h,9)]),t,2.6,true)
		"off":
			o.draw_arc(Vector2.ZERO,11.,0,TAU,48,t,2.,true)
			o.draw_line(Vector2(-8,8),Vector2(8,-8),t,2.,true)
		_:
			var pts:=PackedVector2Array()
			for j in 8:pts.append(Vector2.RIGHT.rotated(j*PI/4.)*(12. if j%2==0 else 3.8))
			o.draw_colored_polygon(pts,t)
			if i=="full":
				for j in 4:
					var d:=Vector2.RIGHT.rotated(PI*.25+PI*.5*j)
					o.draw_line(d*8.,d*15.,t,1.7,true)
	o.draw_set_transform(Vector2.ZERO)

func label(parent:Control,s:String,r:Rect2,px:int,col:Color,center:=false,weight:=650)->Label:
	var line:=W.label(parent,s,r,px,col,center)
	line.add_theme_font_override("font",Ink.typeface(weight))
	return line

func hit(parent:Control,id:String,caption:String,r:Rect2,cb:Callable)->DemoButton:
	var b:=DemoButton.new()
	b.name=id
	b.accessibility_name=caption
	b.set_meta("semantic_text",caption)
	b.focus_mode=Control.FOCUS_NONE
	b.position=r.position
	b.size=r.size
	for st in ["normal","hover","pressed","disabled","focus"]:b.add_theme_stylebox_override(st,StyleBoxEmpty.new())
	parent.add_child(b)
	b.pressed.connect(cb)
	return b

func begin(title:String,height:float,back:Callable=Callable(),id:="ModalClose",back_id:="SettingsBack"):
	var slot:ScrollContainer=app.show_modal(title,"",[],false,true,false,Vector2.ZERO,false,true)
	var old=slot.get_parent().get_parent()
	app.overlay.remove_child(old)
	old.queue_free()
	var dims:=Vector2(720,height)
	var safe:Vector2=app.safe
	var room:Vector2=app.overlay.size-safe*2.-Vector2(58,54)
	var k:=clampf(minf(room.x/dims.x,room.y/dims.y),.1,1.23)
	app.overlay.get_node("ModalBackdrop").color=Color("030c19aa") if hunt else Color("0616159f")
	if hunt:app.overlay.z_index=3100
	panel=Panel.new()
	panel.name="HuntSettings" if hunt else "VillageSettings"
	panel.size=dims
	panel.position=(app.overlay.size-dims*k)*.5
	panel.scale=Vector2.ONE*k
	app.overlay.add_child(panel)
	if hunt:
		panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
		metal(panel,Rect2(Vector2.ZERO,dims),1.,86.)
	else:
		V.frame(panel,0,true)
		W.rule(panel,29,86,662)
	var t:=label(panel,title,Rect2(102,12,516,66),31,text,true)
	t.add_theme_font_override("font",Ink.typeface(790))
	var ornament:=Control.new()
	panel.add_child(ornament)
	ornament.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ornament.size=dims
	for j in [-1,1]:
		var c:=Vector2(360+j*(t.get_combined_minimum_size().x*.5+26),47)
		ornament.draw.connect(func():glyph(ornament,c,"star",edge,.51))
	if back.is_valid():
		app.overlay.set_meta("back_action",back)
		var b:=hit(panel,back_id,"뒤로가기",Rect2(22,17,55,55),back)
		b.draw.connect(func():glyph(b,b.size*.5,"back",bright))
	var w:=maxf(64.,48./k)
	var close:=hit(panel,id,"닫기",Rect2(Vector2(710,10)-Vector2.ONE*w*.5,Vector2.ONE*w),app.close_modal)
	if hunt:cross(close,27.)
	else:V.close(close,27.)
	app.animate_popup(panel)

func primary(title:String,cb:Callable,y:float,key:="SettingsDone",w:=158.):
	var r:=Rect2(688-w,y,w,53)
	W.action(panel,r,title,true,true,19)
	hit(panel,key,title,r,cb)

func channel_icon(ctrl:Control,s:String,center:Vector2):
	ctrl.draw.connect(func():
		ctrl.draw_circle(center,23,Color("0716278a"),true,-1,true)
		ctrl.draw_arc(center,22.,0,TAU,60,Color(edge,.48),1.25,true)
		glyph(ctrl,center,s,bright,.94))
