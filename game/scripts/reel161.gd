extends Control
const CARD=preload("res://scripts/era_card.gd")
var cards:Array[Button]=[]
var app
var header=0.
var unit=0.
var left=0.
var pos=0.
var goal=0.
var maxpos=0.
var start=Vector2.ZERO
var origin=0.
var pointer=-9
var dragged=false
var chosen:Callable
var prev
var next
var margin=0.
var callback
func build(owner_app,box,active,initial,action,opening=false):
	app=owner_app
	size=box
	chosen=action
	mouse_filter=MOUSE_FILTER_IGNORE
	var safe=Vector2(app.safe)
	var room=box-safe*2.
	var visible_count=3 if room.x/room.y>1.12 else (2 if room.x/room.y>.78 else 1)
	var gap=clampf(room.x*.019,13,27)
	var h=minf(room.y-121,(room.x-105.-gap*(visible_count-1))/visible_count*1.6)
	var tile=Vector2(floor(h/1.6),floor(h))
	unit=tile.x+gap
	left=round((size.x-visible_count*unit+gap)*.5)
	var y=round((box.y-tile.y+39.)*.5)
	header=round((safe.y+y)*.5)
	var title=FigmaArt.text(self,"역사의 길을 따라",Rect2(0,header-26,box.x,52),34,FigmaArt.TITLE,Color("ffefc9"))
	title.add_theme_color_override("font_shadow_color",Color("140f0a"))
	title.add_theme_constant_override("shadow_offset_y",3)
	var mask=Control.new()
	mask.position=Vector2(left-10,y-13)
	mask.size=Vector2(box.x-2*left+20,tile.y+32)
	mask.clip_contents=true
	mask.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(mask)
	maxpos=CARD.NAMES.size()-visible_count
	pos=clampf(initial,0,maxpos)
	goal=pos
	var cover=preload("res://scripts/ink161.gd").art("cards.png")
	for i in CARD.NAMES.size():
		var c=CARD.new()
		c.name="Chapter%d"%(i+1)
		mask.add_child(c)
		c.size=tile
		c.position.y=13
		c.cover161=cover
		if i<=active:
			c.action161="첫 마을 선택" if app.screen=="chapter" else ("고조선 개막" if i==1 and opening else ("현재 전도" if i==active else "지난 이야기"))
		c.setup(app,i,false)
		c.mouse_filter=Control.MOUSE_FILTER_IGNORE
		c.pressed.connect(pick.bind(i))
		cards.append(c)
	prev=arrow(-1)
	next=arrow(1)
	arrange()
func arrow(direction):
	var b=DemoButton.new()
	b.name="Previous" if direction<0 else "Next"
	add_child(b)
	b.size=Vector2(48,92)
	var dx=maxf(24.,left-30.)
	b.position=Vector2((dx if direction<0 else size.x-dx)-24.,size.y*.5-27.)
	b.flat=true
	b.focus_mode=FOCUS_NONE
	b.accessibility_name="이전 시대" if direction<0 else "다음 시대"
	b.draw.connect(func():
		for k in 2:
			var p=Vector2(24+direction*(k*8-4),46)
			b.draw_polyline(PackedVector2Array([p+Vector2(-direction*9,-13),p+Vector2(2*direction,0),p+Vector2(-direction*9,13)]),Color("ffdf9d",1.-k*.57),3.,true))
	b.pressed.connect(func():go(goal+direction))
	return b
func go(target):
	goal=clampf(round(target),0.,maxpos)
	app.audio.cue("folio_shift")
func pick(i):
	if app.era_view and app.screen=="chapter":return
	chosen.call(i)
func arrange():
	for i in cards.size():
		var c=cards[i]
		c.position.x=10+round((i-pos)*unit)
		c.visible=c.position.x+c.size.x>0 and c.position.x<c.get_parent().size.x
	prev.visible=goal>.01
	next.visible=goal<maxpos-.01
	queue_redraw()
func _draw():
	for i in int(maxpos)+1:
		var p=Vector2(size.x*.5+(i-maxpos*.5)*17.,cards[0].get_parent().position.y+cards[0].size.y+31)
		draw_circle(p,3.8 if i==int(goal) else 2.5,Color("ffe1a3") if i==int(goal) else Color("b7baab88"),true,-1,true)
func _process(dt):
	if not app.application_active and pointer!=-9:
		pointer=-9
		goal=round(pos)
	if pointer==-9 and abs(pos-goal)>.0001:
		pos=lerpf(pos,goal,1.-exp(-18*dt))
		if abs(pos-goal)<.002:pos=goal
		arrange()
func _input(e):
	if not is_visible_in_tree() or not app.application_active or (app.screen=="chapter" and (app.modal or is_instance_valid(app.intro_cloud))):return
	if not (e is InputEventMouseButton or e is InputEventScreenTouch or e is InputEventMouseMotion or e is InputEventScreenDrag):return
	var id=e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else -1
	var p=get_global_transform_with_canvas().affine_inverse()*e.position
	var row=cards[0].get_parent().get_rect()
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:
		if row.has_point(p) and e.pressed and e.button_index in [4,5]:
			go(goal+(1 if e.button_index==5 else -1))
			get_viewport().set_input_as_handled()
		return
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		if e.pressed:
			if pointer!=-9 or not row.has_point(p):return
			start=p;origin=pos;pointer=id;dragged=false
		elif id==pointer:
			pointer=-9
			if e is InputEventScreenTouch and e.canceled:
				goal=round(pos)
				return
			if dragged or p.distance_to(start)>10:
				go(origin+sign(start.x-p.x) if abs(start.x-p.x)>unit*.16 and abs(pos-origin)<.5 else pos)
			else:
				var i=int(floor((p.x-left)/unit+pos))
				if i>=0 and i<cards.size() and cards[i].get_rect().has_point(p-row.position):
					get_viewport().set_input_as_handled()
					pick(i)
					return
		else:return
	elif id==pointer:
		if abs(p.x-start.x)>8:dragged=true
		if dragged:
			pos=clampf(origin+(start.x-p.x)/unit,0,maxpos)
			arrange()
	else:return
	get_viewport().set_input_as_handled()
