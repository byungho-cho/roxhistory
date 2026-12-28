extends Control
## A non-interactive guide. All coordinates are local to the screen that owns the button.
const ART=preload("res://scripts/hunt_stage_information.gd")
const MOODS=preload("res://village_story/moods.png")
const GOLD=Color("ffda8b")
const TEAL=Color("8ef6ef")
const IVORY=Color("fff6dc")
const TITLE=FigmaArt.TITLE
const BODY=FigmaArt.BODY
var heading:=Label.new()
var copy:=Label.new()
var pulse:=0.
var point:=Vector2.INF
var halo:=0.
var quiet:=false
var highlight:=false
var kind:=""
var focus:=""
var target_box:=Rect2()
var pressed_now:=false
var fraction:=-1.
var styles:Dictionary={}
var index:=0
var foe:Dictionary={}
var fade:=1.
var motion:=0.

func _init()->void:
	name="HanHint"
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter=MOUSE_FILTER_IGNORE
	size=Vector2(354,84)
	for line in [heading,copy]:
		line.mouse_filter=MOUSE_FILTER_IGNORE
		line.hide()
		add_child(line)
	copy.name="CombatInstructions"
	hide()

func present_step(id:String,title:String,body:String,word:String,at:Vector2,button:=Rect2(),pushed:=false,sp:=-1.)->void:
	if kind!=id:
		if id=="village":get_tree().call_group("ayun650","offer",self,"first_hunt_invite")
		kind=id
		pulse=0.
		heading.text=title
		copy.text=body
		focus=word
		highlight=kind=="ready"
		accessibility_name=title+"  "+body
		index={"village":0,"route":1,"deploy":2,"auto":3,"ready":3,"cast":3}.get(id,0)
		if id=="route":foe=ART.cards(1)[0]
		size=Vector2(354,180 if id=="route" else 84)
	position=at.round()
	point=button.get_center()-position if button.has_area() else Vector2.INF
	halo=button.size.x*.5 if highlight else 0.
	target_box=Rect2(button.position-position,button.size)
	pressed_now=pushed
	fraction=sp
	show()
	queue_redraw()

func _process(dt:float)->void:
	if not is_visible_in_tree():return
	pulse+=dt
	motion=0. if quiet else .5-.5*cos(pulse*4.4)
	modulate.a=fade*(1. if quiet else smoothstep(.0,.17,pulse))
	if not quiet:queue_redraw()

func panel(r:Rect2,c:Color,border:Color,rad:int,shadow:=0,width:=1)->void:
	var key:=str([c,border,rad,shadow,width])
	if not styles.has(key):
		var box:=StyleBoxFlat.new()
		box.bg_color=c
		box.set_corner_radius_all(rad)
		box.set_border_width_all(width)
		box.border_color=border
		box.shadow_color=Color("0a0907a8")
		box.shadow_size=shadow
		box.shadow_offset=Vector2(0,3)
		styles[key]=box
	draw_style_box(styles[key],r)

func diamond(p:Vector2,r:float,c:Color)->void:
	draw_colored_polygon(PackedVector2Array([p-Vector2(0,r),p+Vector2(r,0),p+Vector2(0,r),p-Vector2(r,0)]),c)
func sparkle(p:Vector2,r:float,c:Color)->void:
	var a:=PackedVector2Array()
	for i in 8:a.append(p+Vector2.from_angle(i*PI/4.)*r*(.24 if i%2 else 1.))
	draw_colored_polygon(a,c)

func text_at(font:Font,at:Vector2,txt:String,sz:int,ink:Color)->void:
	draw_string(font,at+Vector2(0,1.45),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color("00141a"))
	draw_string(font,at,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,ink)
func copy_line()->void:
	var parts:=copy.text.split(focus,true,1) if focus!="" else PackedStringArray([copy.text])
	var x:=94.
	var fs:=19
	while TITLE.get_string_size(copy.text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>245 and fs>13:fs-=1
	for txt in [parts[0],focus,parts[1] if parts.size()>1 else ""]:
		if txt=="":continue
		text_at(TITLE,Vector2(x,59),txt,fs,(TEAL if kind in ["auto","ready","cast"] else GOLD) if txt==focus else IVORY)
		x+=TITLE.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x

func focus_button()->void:
	if not point.is_finite():return
	var hot:=TEAL if highlight else GOLD
	var amp:=.36 if quiet else motion
	var rr:=halo+2.0
	if highlight:
		for j in 4:draw_arc(point,rr+float(j)*1.8,0,TAU,80,Color(hot,.34-.07*j),3.,true)
		draw_arc(point,rr,0,TAU,80,Color("f1fff7"),1.65,true)
		if not quiet:
			var k:=fmod(pulse,1.28)/1.28
			draw_arc(point,rr+2.+9.*k,0,TAU,80,Color(hot,(1.-k)*.76),1.6,true)
			sparkle(point+Vector2.from_angle(-1.9+.42*sin(pulse*3))*rr,4.+amp*4,IVORY)
	else:
		var border:=target_box.grow(-1.0 if pressed_now else 1.5+amp*1.8)
		var radius:=minf(border.size.y*.45,17.)
		for side in [-1,1]:
			var xx:float=border.get_center().x+(border.size.x*.5-radius)*side
			for v in [-1,1]:
				var yy:float=border.get_center().y+(border.size.y*.5-radius)*v
				var angle:=Vector2(side,v).angle()
				var center:=Vector2(xx,yy)
				draw_arc(center,radius,angle-.81,angle+.81,18,Color("593809be"),4,true)
				draw_arc(center,radius,angle-.82,angle+.82,18,Color(1,.87,.47,.77+.22*amp),2,true)
				if side==v:sparkle(center+Vector2.from_angle(angle)*radius,3.+amp*3.,IVORY)
	var axis:=Vector2.RIGHT if highlight else Vector2.DOWN
	var tip:=point-axis*((halo+5. if highlight else target_box.size.y*.5)+4.+(1.-amp)*4.)
	for i in 2:
		var p:=tip-axis*((7 if highlight else 9)*i)
		var q:=p-axis*(4.7 if highlight else 6.)
		var arm:=axis.orthogonal()*7.
		var path:=PackedVector2Array([q+arm,p,q-arm])
		draw_polyline(path,Color("311e12c0"),5.2,true)
		draw_polyline(path,IVORY if i==0 else hot,2.8,true)

func _draw()->void:
	var accent:=TEAL if kind in ["ready","cast"] else GOLD
	focus_button()
	var enter:=0. if quiet else 1.-smoothstep(0.,.28,pulse)
	draw_set_transform(Vector2(0.,6.*enter),0.,Vector2.ONE)
	var r:=Rect2(Vector2.ZERO,size)
	panel(r,Color("071b21"),Color("78421a"),17,8,2)
	panel(r.grow(-2),Color("09242b"),Color("dbb06d"),15)
	panel(r.grow(-6),Color("0e3033") if not highlight else Color("0c3744"),Color("436158"),12)
	for y in [3.,size.y-3.]:
		draw_line(Vector2(26,y),Vector2(79,y),Color("ffe4a78c"),1.,true)
	var p:=Vector2(46,42)
	for i in 11:draw_circle(p,38-i*2,Color("ffad411a"),true,-1,true)
	draw_arc(p,34,0,TAU,72,Color("b58b54"),1.35,true)
	draw_arc(p,31,0,TAU,72,Color("ffdf8a9e"),1.,true)
	var slot:int={"village":3,"route":1,"deploy":0,"auto":1,"ready":3,"cast":2}.get(kind,1)
	var tile:=MOODS.get_size()*.5
	var lift:=0. if quiet else 1.25*sin(pulse*2.65)-2.8*enter
	var face:=Rect2(Vector2(9,4+lift),Vector2(74,74))
	draw_texture_rect_region(MOODS,face,Rect2(Vector2(slot%2,slot/2)*tile,tile))
	text_at(BODY,Vector2(94,30),heading.text,15,accent)
	var line_x:=103.+BODY.get_string_size(heading.text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	if line_x<248:draw_line(Vector2(line_x,24),Vector2(257,24),Color("937f52"),1.,true)
	for i in 4:
		var center:=Vector2(270+19*i,24)
		if i==index:diamond(center,6.3,Color(accent,.23))
		diamond(center,3.8 if i==index else 2.75,accent if i<=index else Color("547270"))
	copy_line()
	if kind=="auto" and fraction>=0:
		draw_line(Vector2(95,70),Vector2(333,70),Color("031a22"),4,true)
		var head:=Vector2(95+238*clampf(fraction/2.,0.,1.),70)
		draw_line(Vector2(95,70),head,Color("62cbd6"),2.3,true)
		diamond(head,3.5,IVORY)
	if kind=="route":
		panel(Rect2(14,86,326,80),Color("081e23"),Color("536054"),10)
		var pos:=Vector2(55,126)
		draw_circle(pos,31,Color("bd9659"),true,-1,true)
		draw_circle(pos,29.5,Color("204449"),true,-1,true)
		draw_texture_rect(ART.PORTRAITS[foe.species],Rect2(27,98,56,56),false)
		text_at(TITLE,Vector2(99,121),"꽃사슴  ×%d"%foe.count,19,IVORY)
		text_at(BODY,Vector2(99,146),"일반   ·   Lv.%d"%foe.level,15,Color("bed4cc"))
		draw_line(Vector2(217,103),Vector2(217,148),Color("44625b"),1.)
		text_at(BODY,Vector2(239,121),"출전 영웅",15,Color("bed4cc"))
		text_at(TITLE,Vector2(239,146),"한결  1인",17,GOLD)
	draw_set_transform(Vector2.ZERO)
