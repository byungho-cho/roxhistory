extends Control

const LIGHT:=preload("res://scripts/first_guide.gdshader")
const LAND:=preload("res://scripts/guide_scenery.gdshader")
const GOLD_KEY:=preload("res://assets/ui/v0158/chapter-start-bg.png")
const ATLAS:=preload("res://assets/figma/3eebe.png")
const HUT:=preload("res://assets/ui/s40000/build-hut-icon-v001.png")
const DEER:=preload("res://assets/ui/hunting-combat/png/common/deer-approved.png")
const GOLD:=Color("ecc279")
const CREAM:=Color("fff2cf")
const STEPS:=["첫 터전 고르기","재료를 모아 마을 짓기","한결과 첫 사냥 나서기"]

class ChoiceKey extends DemoButton:
	func _gui_input(event:InputEvent)->void:
		if event is InputEventScreenTouch and event.canceled:
			if finger==event.index:clear()
			accept_event()
			return
		super._gui_input(event)

static func prepare_audio(sfx:DemoSoundscape)->void:
	for id in ["first_light","first_step","skip_step"]:
		if sfx.streams.has(id): continue
		var path:String="res://tutorial_art/"+id+".wav"
		sfx.streams[id]=load(path) if ResourceLoader.exists(path) and FileAccess.file_exists(path+".import") else AudioStreamWAV.load_from_file(path)

var river:AudioStreamPlayer

var chosen:ChoiceKey
var ripple:Control
var elapsed:=-1.
var app:Node
var portrait:=false
var calm:=false
var age:=0.0
var book:Control
var illustration:TextureRect
var trim:Control
var life:Control
var light:ShaderMaterial
var steps:Array[Control]=[]
var shine:ShaderMaterial
var landscape:TextureRect
var pending_refit:=false
var built_for:=Vector2.ZERO
var cx:float
var heading_y:float
var inset:=Vector2(6,6)
var frame:StyleBoxFlat
var final_scale:=1.

func setup(host:Node)->void:
	app=host
	name="FirstGuide"
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	calm=app.settings.get_value("app","reduce_motion",false)
	river=AudioStreamPlayer.new()
	river.stream=app.audio.river.stream
	river.bus=&"Environment"
	river.volume_db=-60
	add_child(river)
	if app.audio.enabled:river.play()
	tree_exiting.connect(stop_river)
	resized.connect(schedule_refit)
	build()

func stop_river()->void:
	if is_instance_valid(river):river.stop()

func schedule_refit()->void:
	if pending_refit:return
	pending_refit=true
	refit.call_deferred()

func refit()->void:
	pending_refit=false
	if not is_inside_tree() or get_parent()!=app.overlay:return
	if get_viewport_rect().size.is_equal_approx(built_for):return
	for n in get_children():
		if n==river:continue
		remove_child(n)
		n.queue_free()
	steps.clear()

	chosen=null
	elapsed=-1.
	age=0.
	build()

func build()->void:
	var whole:Vector2=get_viewport_rect().size
	built_for=whole
	var room:Vector2=whole-2.*app.safe
	portrait=room.x<room.y*.94
	var area:=Vector2(460,820) if portrait else Vector2(752,410)
	final_scale=minf(1.08,minf((room.x-16.)/area.x,(room.y-16.)/area.y))
	landscape=app.picture(self,ATLAS,Rect2(Vector2.ZERO,whole))
	landscape.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	landscape.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	landscape.material=land_shader(false)
	book=Control.new()
	book.name="Welcome"
	book.size=area
	book.mouse_filter=MOUSE_FILTER_STOP
	book.pivot_offset=area*.5
	book.scale=Vector2.ONE*final_scale
	book.position=((whole-area)*.5).round()
	add_child(book)
	frame=StyleBoxFlat.new()
	frame.bg_color=Color("412917")
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(10)
	frame.border_color=Color("a66b32")
	frame.shadow_color=Color("020810d9")
	frame.shadow_size=26
	frame.shadow_offset=Vector2(0,11)
	book.draw.connect(paint_shadow)
	var inside:=Rect2(inset,area-inset*2)
	var ink:TextureRect=app.picture(book,ATLAS,inside)
	ink.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ink.material=land_shader(true)
	var ill_size:=Vector2(448,410) if portrait else Vector2(326,398)
	illustration=app.picture(book,read_art(),Rect2(inset,ill_size))
	illustration.stretch_mode=TextureRect.STRETCH_SCALE
	light=ShaderMaterial.new()
	light.shader=LIGHT
	light.set_shader_parameter("tall",portrait)
	illustration.material=light
	life=surface(book,"Sunlight",illustration.position,illustration.size)
	life.draw.connect(draw_sunlight)
	light.set_shader_parameter("still",calm)
	cx=230. if portrait else 527.
	heading_y=459. if portrait else 61.
	trim=surface(book,"GiltEdge",Vector2.ZERO,area)
	trim.draw.connect(paint_trim)
	var head:=caption(book,"첫 여정을 함께할까요?",Rect2(cx-208,heading_y-21,416,49),32,FigmaArt.TITLE,CREAM)
	head.add_theme_constant_override("outline_size",3)
	head.add_theme_color_override("font_outline_color",Color("252117c7"))
	for i in 3:
		var row:=surface(book,"Step%d"%(i+1),Vector2(cx-138,heading_y+45+i*65),Vector2(299,59))
		steps.append(row)
		row.draw.connect(paint_token.bind(row,i))
		var icon:Texture2D=[FigmaArt.texture("compass"),HUT,DEER][i]
		var r:Rect2=[Rect2(9,7,40,44),Rect2(6,7,46,46),Rect2(8,6,42,44)][i]
		var emblem:TextureRect=app.picture(row,icon,r.grow(-1.2) if i==0 else r.grow(.6))
		emblem.pivot_offset=emblem.size*.5
		emblem.modulate=[Color(1.,.94,.81),Color(1.12,1.06,1.),Color(1.06,1.04,.99)][i]
		caption(row,STEPS[i],Rect2(76,0,226,58),23,FigmaArt.BODY,Color("ffefd6"),false)
	var from_y:=area.y-93.
	make_choice(true,Rect2(cx-187,from_y+2,145,60))
	make_choice(false,Rect2(cx-31,from_y,219,64))
	if not calm:
		var enter:=book.create_tween().set_parallel(true)
		enter.tween_property(book,"scale",Vector2.ONE*final_scale,.36).from(Vector2.ONE*final_scale*.946).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		enter.tween_property(book,"position:y",book.position.y,.35).from(book.position.y+14.).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		for i in steps.size():
			var wait:=.08+.137*i
			enter.tween_property(steps[i],"modulate:a",1.,.23).from(0.).set_delay(wait)
			enter.tween_property(steps[i],"position:x",steps[i].position.x,.32).from(steps[i].position.x-9.).set_delay(wait).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	ripple=surface(book,"SelectionLight",Vector2.ZERO,area)
	ripple.draw.connect(draw_ripple)

func land_shader(interior:bool)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=LAND
	m.set_shader_parameter("interior",interior)
	return m

func read_art()->Texture2D:
	const path="res://tutorial_art/first-light.png"
	if ResourceLoader.exists(path) and FileAccess.file_exists(path+".import"):
		return load(path)
	var raw:=Image.load_from_file(path)
	raw.generate_mipmaps()
	return ImageTexture.create_from_image(raw)

func surface(parent:Control,id:String,at:Vector2,extent:Vector2)->Control:
	var item:=Control.new()
	item.mouse_filter=MOUSE_FILTER_IGNORE
	item.name=id;item.position=at;item.size=extent
	parent.add_child(item)
	return item

func caption(parent:Control,value:String,rect:Rect2,px:int,font:Font,ink:Color,center:=true)->Label:
	var node:=FigmaArt.text(parent,value,rect,px,font,ink,center)
	node.add_theme_constant_override("shadow_offset_y",2)
	node.add_theme_color_override("font_shadow_color",Color("020c0fbf"))
	return node

func make_choice(skip:bool,rect:Rect2)->void:
	var key:=ChoiceKey.new()
	key.name="SkipTutorial" if skip else "StartTutorial"
	key.accessibility_name="건너뛰기" if skip else "튜토리얼 진행"
	key.focus_mode=Control.FOCUS_NONE
	key.mouse_filter=MOUSE_FILTER_STOP
	key.position=rect.position
	key.size=rect.size
	for state in ["normal","hover","pressed","disabled","focus"]:
		key.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	book.add_child(key)
	var bounds:=Rect2(Vector2.ZERO,key.size)
	if skip:
		var metal:=StyleBoxFlat.new()
		metal.bg_color=Color("20353a")
		metal.set_border_width_all(1)
		metal.border_color=Color("bd9c66")
		metal.set_corner_radius_all(6)
		metal.shadow_size=3
		metal.shadow_color=Color("0413189c")
		metal.shadow_offset=Vector2(0,3)
		key.draw.connect(func():
			key.draw_style_box(metal,bounds.grow(-2))
			key.draw_rect(bounds.grow(-6),Color("e5c9883d"),false,1,true))
		caption(key,key.accessibility_name,bounds,21,FigmaArt.BODY,Color("f1deb6"))
	else:
		var action:TextureRect=app.picture(key,GOLD_KEY,bounds)
		action.stretch_mode=TextureRect.STRETCH_SCALE
		shine=ShaderMaterial.new()
		shine.shader=preload("res://scripts/first_guide_glint.gdshader")
		action.material=shine
		FigmaArt.text(key,key.accessibility_name,bounds,23,FigmaArt.TITLE,Color("4e2306"))

	if calm:key.set_process(false)
	key.pressed.connect(select.bind(skip,key))

func select(skip:bool,key:ChoiceKey)->void:
	if app.overlay!=get_parent() or app.tutorial_choice_made:return
	chosen=key
	elapsed=0.
	if not calm:
		key.pivot_offset=key.size*.5
		key.scale=Vector2.ONE*.956
	key.self_modulate=Color(1.13,1.07,1.)
	app.choose_tutorial(skip)

func draw_ripple()->void:
	if calm or not is_instance_valid(chosen) or elapsed<0. or elapsed>.34:return
	var t:=clampf(elapsed/.34,0.,1.)
	var c:=chosen.position+chosen.size*.5
	var radius:=(1.-pow(1.-t,3.))*chosen.size.x*.59
	var k:=sin(t*PI)*(1.-t)
	ripple.draw_set_transform(c,0.,Vector2(1.,.32))
	for pair in [[19.,.11],[9.,.19],[2.,.78]]:
		ripple.draw_arc(Vector2.ZERO,maxf(radius,1.),0.,TAU,90,Color(1.,.88,.51,k*pair[1]),pair[0],true)
	for i in 11:
		var p:=Vector2.from_angle(TAU*i/11.+.12)*radius*(1.05+.12*sin(i*5.))
		ripple.draw_circle(p,2.,Color(1.,.95,.72,k),true,-1,true)

func _process(delta:float)->void:
	river.stream_paused=not app.application_active or not app.audio.enabled
	if not app.application_active:return
	age+=minf(.09,delta)
	if elapsed>=0.:
		elapsed+=delta
		ripple.queue_redraw()
	var gain:=smoothstep(.0,.65,age)*(1.-smoothstep(.0,.33,elapsed))
	river.volume_db=linear_to_db(maxf(.0001,gain)) - 22.
	if calm:return
	if age<1.65:
		for row in steps:row.queue_redraw()
	light.set_shader_parameter("seconds",age)
	if age<2.2:shine.set_shader_parameter("seconds",age)
	life.queue_redraw()

func paint_shadow()->void:
	book.draw_style_box(frame,Rect2(Vector2.ZERO,book.size))

func lozenge(p:Vector2,d:float,c:Color)->void:
	trim.draw_colored_polygon(PackedVector2Array([p-Vector2(d,0),p-Vector2(0,d*.72),p+Vector2(d,0),p+Vector2(0,d*.72)]),c)

func paint_trim()->void:
	var inner:=Rect2(inset,book.size-inset*2)
	trim.draw_rect(inner,Color("ffdc95"),false,2,true)
	trim.draw_rect(inner.grow(3.),Color("d09147"),false,1,true)
	for j in 4:
		var x:=Vector2(1 if j%2==0 else -1,0)
		var y:=Vector2(0,1 if j<2 else -1)
		var at:=Vector2(inner.position.x if x.x>0 else inner.end.x,inner.position.y if y.y>0 else inner.end.y)
		trim.draw_colored_polygon(PackedVector2Array([at,at+24*x,at+9*(x+y),at+24*y]),Color("ac702c"))
		trim.draw_polyline(PackedVector2Array([at+30*x,at+12*(x+y),at+30*y]),GOLD,2,true)
		trim.draw_polyline(PackedVector2Array([at+21*x,at+8*(x+y),at+21*y]),Color("fff1b8"),2,true)
		trim.draw_circle(at+5*(x+y),2.3,Color("ffdc88"),true,-1,true)
	for j in [-1,1]:
		var o:=Vector2(cx,heading_y+31)
		var u:=Vector2(float(j),0)
		trim.draw_line(o+u*13,o+u*165,Color("d3ac6a89"),1,true)
		trim.draw_line(o+u*14,o+u*63,GOLD,1,true)
		lozenge(o+11*u,2.8,GOLD)
		lozenge(o+167*u,2.5,Color("b8905b"))
	lozenge(Vector2(cx,heading_y+31),7,GOLD)
	lozenge(Vector2(cx,heading_y+31),3,Color("523521"))
	for k in 2:
		var p:=Vector2(cx-109,heading_y+74+65*k)
		trim.draw_line(p+Vector2(0,25),p+Vector2(0,40),Color("dbb56fbb"),1,true)
		lozenge(p+Vector2(0,32.5),3.7,GOLD)
		var q:=Vector2(cx-68,p.y+32.5)
		trim.draw_line(q,q+Vector2(205,0),Color("d3ab6f39"),1,true)

func paint_token(row:Control,i:int)->void:
	var p:=Vector2(29,29)
	var t:=clampf((age-.10-i*.137)/.89,0.,1.)
	var flare:=0. if calm else pow(sin(t*PI),2.)
	for j in 3:
		row.draw_circle(p,31.-j*2.,Color(1.,.69,.18,flare*.095),true,-1,true)
	row.draw_circle(p+Vector2(0,3),26,Color("091518bd"),true,-1,true)
	row.draw_circle(p,25,Color("996239"),true,-1,true)
	row.draw_circle(p,23.5,Color("44311e"),true,-1,true)
	row.draw_circle(p,21.5,Color("12292c"),true,-1,true)
	row.draw_arc(p,24.5,PI*.85,PI*1.89,32,Color("ffdc97"),1.4,true)

	row.draw_arc(p,21.5,PI*.08,PI*.90,32,Color("dfa95885"),.75,true)
	for a in [0.,PI]:
		var ang:float=a+4.*t-.73
		row.draw_arc(p,24.,ang-.76,ang+.76,22,Color(1.,.90,.60,.9*flare),2.,true)
		var b:=p+Vector2.from_angle(ang)*24.
		row.draw_circle(b,2.25,Color(1.,.99,.83,flare),true,-1,true)
		row.draw_line(b-Vector2(4,0),b+Vector2(4,0),Color(1.,.98,.85,flare),1,true)
		row.draw_line(b-Vector2(0,6),b+Vector2(0,6),Color(1.,.98,.85,flare),1,true)

func draw_sunlight()->void:
	if calm:return
	# Small foreground leaves rotate in depth as the breeze carries them past the stream.
	for i in 4:
		var u:=fposmod(age/(5.6+.38*i)+.249*i+.065,1.)
		var phase:=u*TAU+i*2.
		var x:=.72+.135*sin(phase)+.053*cos(phase*2.)
		var y:=u*.91-.025+.015*sin(phase*4.)
		if i%2==0:x=.082+.047*sin(phase*2.1)
		var fade:=smoothstep(.0,.09,u)*(1.-smoothstep(.76,.98,u))
		if i%2==0:fade*=1.-smoothstep(.20,.26,y)
		else:fade*=(1.-smoothstep(.425,.47,y)+smoothstep(.60,.656,y))*smoothstep(.53,.68,x)
		if fade<.01:continue
		var dir:=Vector2.from_angle(phase*1.72+sin(phase*3.))
		var n:=dir.orthogonal()*(.54*sin(phase*3.2))
		var p:=life.size*Vector2(x,y)
		var a:=p-dir*4.
		var b:=p+dir*4.
		life.draw_colored_polygon(PackedVector2Array([a,p+n*3.6,b,p-n*4.3]),Color(.98,.77,.18,.86*fade))
		life.draw_line(a,b,Color(1.,.97,.6,.8*fade),.72,true)
	for i in 14:
		var a:=fposmod(.618*i+age*(.134+.011*(i%4)),1.)
		var x:=.043+fposmod(i*.321,.84)+.024*sin(a*6.+i)
		var y:=.89-a*.84
		if x>.097 and x<.677 and y>.086:continue
		if x>.60 and y>.47 and y<.69:continue
		var pos:=Vector2(x,y)*life.size
		var glow:=sin(a*PI)*(.69+.28*cos(age*3.4+i))
		life.draw_circle(pos,3.1,Color(1.,.756,.25,.16*glow),true,-1,true)
		life.draw_circle(pos,1.25,Color(1.,.916,.51,.91*glow),true,-1,true)
