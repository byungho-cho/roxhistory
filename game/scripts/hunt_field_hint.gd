extends "res://scripts/hunt_guide_ink.gd"
const ART=preload("res://scripts/hunt_stage_information.gd")
const MOODS=preload("res://village_story/moods.png")
var heading:=Label.new()
var copy:=Label.new()
var pulse:=0.
var steady:=false
var point:=Vector2.INF
var halo:=0.
var quiet:=false
var highlight:=false
var kind:=""
var focus:=""
var target_box:=Rect2()
var pressed_now:=false
var fraction:=-1.
var foe:Dictionary={}
var fade:=1.

func _init()->void:
	super()
	name="HanHint"
	size=Vector2(324,78)
	for label in [heading,copy]:
		label.mouse_filter=MOUSE_FILTER_IGNORE
		label.hide()
		add_child(label)
	copy.name="CombatInstructions"
	hide()

func present_step(id:String,title:String,body:String,word:String,at:Vector2,button:=Rect2(),pushed:=false,sp:=-1.)->void:
	if kind!=id:
		var cue={"deploy":"combat_deploy","auto":"combat_auto","ready":"combat_skill_ready","cast":"combat_skill_cast","route":"hunt_route"}.get(id,"")
		if cue!="" and not "다시 도전" in body:get_tree().call_group("ayun650","offer",self,cue)
		steady=kind in ["auto","ready"] and id in ["ready","cast"]
		kind=id
		pulse=0.
		heading.text=title
		copy.text=body
		focus=word
		highlight=kind=="ready"
		accessibility_name=title+"  "+body
		if id=="route":foe=ART.cards(1)[0]
		size=Vector2(354,160) if id=="route" else Vector2(324,78)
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
	modulate.a=fade*(1. if quiet or steady else smoothstep(.0,.16,pulse))
	if not quiet:queue_redraw()

func lit_copy(x:float,y:float,limit:float,px:int,accent:Color)->void:
	var parts:=copy.text.trim_prefix("꽃사슴 발견! ").split(focus,true,1)
	var font:=typeface(750)
	while px>14 and font.get_string_size(copy.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>limit:px-=1
	for part in [parts[0],focus,parts[1] if parts.size()>1 else ""]:
		if part=="":continue
		words(Vector2(x,y),part,px,accent if part==focus else PAPER,750)
		x+=font.get_string_size(part,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x

func cue()->void:
	if not point.is_finite():return
	var a:=.4 if quiet else .42-.42*cos(3.85*pulse)*exp(-.5*pulse)
	var col:=ICE if highlight else GOLD
	var axis:=Vector2.RIGHT if highlight else Vector2.DOWN
	var offset:float=halo+5. if highlight else target_box.size.y*.5
	if highlight:
		for j in 5:
			draw_arc(point,halo+1+j*1.45,0,TAU,72,Color(ICE,.23-.04*j),2.5,true)
		draw_arc(point,halo+1,0,TAU,72,Color("ddf8ff"),1.65,true)
		var angle:=-1.85 if quiet else -1.85+1.6*smoothstep(0.,1.25,pulse)
		star(point+Vector2.from_angle(angle)*(halo+1),4.+a*1.2,PAPER)
	else:
		# A small sweep across the top of the existing button follows its pressed state.
		var center:=point-Vector2(0,offset-4)
		for n in 12:
			var length:float=target_box.size.x*(.04+.024*n)
			line(center-Vector2(length,0),center+Vector2(length,0),Color(1.,.89,.53,(.08 if pressed_now else .045)*(1.+a)),1.+n*.54)
	var tip:Vector2=point-axis*(offset+5.+4.*(1.-a))
	var arm:=axis.orthogonal()*(6.2 if highlight else 9.5)
	var q:Vector2=tip-axis*(6.8 if highlight else 8.5)
	var arr:=PackedVector2Array([tip,q+arm,q+axis*3.5,q-arm,tip])
	draw_polyline(arr,Color("0c1526db"),3.,true)
	draw_colored_polygon(arr.slice(0,4),col)
	if not highlight:
		var peak:=tip-axis*8.
		line(peak-arm-axis*6.,peak,PAPER,1.8)
		line(peak+arm-axis*6.,peak,PAPER,1.8)

func _draw()->void:
	var enter:=0. if quiet or steady else 1.-smoothstep(.0,.29,pulse)
	if kind!="route":cue()
	draw_set_transform(Vector2(0,5*enter),0,Vector2.ONE)
	surface(Rect2(Vector2.ZERO,size),1.,highlight)
	if kind=="route":
		var p:=Vector2(60,55)
		draw_circle(p,38,Color("0c1c33"),true,-1,true)
		var uv:=PackedVector2Array()
		var edge:=PackedVector2Array()
		for i in 80:
			var v:=Vector2.from_angle(i*TAU/80.)
			edge.append(p+v*38.)
			uv.append(Vector2(.5,.5)+v*.495)
		draw_polygon(edge,PackedColorArray([Color.WHITE]),uv,ART.PORTRAITS[foe.species])
		draw_arc(p,38.,0,TAU,80,GOLD,1.3,true)
		words(Vector2(118,33),"첫 사냥    /    1-1 초원",15,GOLD,650)
		words(Vector2(117,68),"꽃사슴",26,PAPER,800)
		words(Vector2(206,66),"× %d"%foe.count,17,PALE,600)
		words(Vector2(118,91),"일반   ·   Lv.%d     /     한결 단독 출전"%foe.level,14,PALE,550)
		line(Vector2(20,108),Vector2(334,108),Color("b7cbe64d"))
		star(Vector2(32,133),6,GOLD)
		lit_copy(50,140,289,18,GOLD)
	else:
		var p:=Vector2(40,39)
		draw_circle(p,31,Color("42618a"),true,-1,true)
		draw_arc(p,31.,0,TAU,64,Color("d8bd8c"),1.1,true)
		var slot:int={"deploy":0,"auto":1,"ready":3,"cast":2}.get(kind,1)
		var tile:=MOODS.get_size()*.5
		var lift:=0. if quiet or kind=="cast" else .55*sin(pulse*2.7)-1.2*enter
		draw_texture_rect_region(MOODS,Rect2(6,4+lift,68,68),Rect2(Vector2(slot%2,slot/2)*tile,tile))
		var accent:=ICE if kind in ["ready","cast"] else GOLD
		words(Vector2(87,28),heading.text,15,accent,650)
		lit_copy(87,55,224,18,accent)
		if kind=="auto" and fraction>=0:
			var head:=Vector2(88+214*clampf(fraction/2.,0.,1.),65)
			line(Vector2(88,65),Vector2(302,65),Color("020a16"),3.)
			line(Vector2(88,65),head,ICE,2.)
			star(head,4,PAPER)
	draw_set_transform(Vector2.ZERO)
