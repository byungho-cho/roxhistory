extends DemoButton

const SCENERY:=preload("res://scripts/era_art.gdshader")
const CTA:=preload("res://assets/ui/v0158/chapter-start-bg.png")
const NAMES:=["선사시대","고조선","삼국과 가야","남북국","고려","조선","근현대"]
const BLURBS:=["한강 가에 피어난 첫 불씨","청동에 새긴 나라의 시작","세 나라가 열어 갈 새로운 길","북녘의 발해와 남녘의 신라","청자에 비친 천 년의 빛","한양에서 펼친 새 세상","오늘로 이어지는 발자취"]
const FILES:=["pre","bronze","citadel"]
var cover161:Texture2D
var action161:=""
var wind:MeshInstance2D
var life:Control
var era:int
var wide:bool
var clock_s:=0.0
var response:=10.0
var shader_params:ShaderMaterial
var legend:Label
var trim:Control
var lockline:Control
var frame:StyleBoxFlat
var cta_box:Rect2
var gleam:=0.0
var info:=0.0
var enabled_era:bool
var emblem:Color
var panel:Control
var art_rect:Rect2

func artwork()->Texture2D:
	if era>=3:return cover161
	var path:String="res://era_art/"+FILES[era]+".png"
	if ResourceLoader.exists(path) and FileAccess.file_exists(path+".import"):
		return load(path)
	var img:=Image.load_from_file(path)
	if img==null:return preload("res://assets/ui/v0158/chapter-scene-prehistory.png")
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func setup(app:Node,index:int,horizontal:bool)->void:
	era=index
	wide=horizontal
	enabled_era=action161!=""
	disabled=false
	focus_mode=Control.FOCUS_NONE
	hint_text=NAMES[index]+" 이야기 미리보기."
	accessibility_name="%d막 %s %s, "%[index+1,NAMES[index],""]+(action161 if enabled_era else "잠김, 미리보기")
	for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	panel=Control.new()
	panel.mouse_filter=MOUSE_FILTER_IGNORE
	panel.size=size
	add_child(panel)
	panel.draw.connect(draw_frame)
	panel.modulate.a=.0
	panel.position.y=18
	var intro:=panel.create_tween()
	intro.tween_interval(.06*(era%3))
	intro.tween_property(panel,"position:y",0.,.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	intro.parallel().tween_property(panel,"modulate:a",1.,.32)
	frame=StyleBoxFlat.new()
	frame.set_corner_radius_all(7)
	frame.set_border_width_all(2)
	frame.bg_color=Color("432915")
	frame.shadow_color=Color("000000ba")
	frame.shadow_offset=Vector2(0,6)
	frame.shadow_size=11
	art_rect=Rect2(Vector2.ZERO,size).grow(-5)
	var scene:TextureRect=app.picture(panel,artwork(),art_rect)
	scene.stretch_mode=TextureRect.STRETCH_SCALE
	shader_params=ShaderMaterial.new()
	shader_params.shader=SCENERY
	shader_params.set_shader_parameter("era",era)
	shader_params.set_shader_parameter("wide",wide)
	shader_params.set_shader_parameter("card_size",art_rect.size)
	scene.material=shader_params
	if era==2:
		scene.clip_contents=true
		wind=preload("res://scripts/era_wind.gd").new()
		scene.add_child(wind)
		wind.build(art_rect.size,wide)
	life=preload("res://scripts/era_life.gd").new()
	life.size=art_rect.size
	life.position=art_rect.position
	life.mouse_filter=MOUSE_FILTER_IGNORE
	life.era=era
	life.wide=wide
	panel.add_child(life)
	trim=Control.new()
	trim.size=size
	trim.mouse_filter=MOUSE_FILTER_IGNORE
	panel.add_child(trim)
	trim.draw.connect(paint)
	emblem=[Color("993509"),Color("1a4740"),Color("673138"),Color("864925"),Color("235658"),Color("67202b"),Color("363465")][era]
	var band:=size.x*.58 if wide else size.x
	var margin:=size.x-band
	var center:=margin+band*.5
	var inset:=maxf(13,band*.067)
	var height:=minf(54,band*.195)
	if wide:height=minf(48,size.y*.25)
	cta_box=Rect2(margin+inset,size.y-height-16,band-2*inset,height)
	var title_y:=cta_box.position.y-72
	if wide:title_y=maxf(8,title_y-14)
	var head_px:=mini(30,int(band*.116))
	var note_px:=mini(17,int(band*.061))
	if wide and size.y<170:
		head_px=23
		note_px=14
		title_y=13
	stamp("%d막"%(index+1),Rect2(badge_x()-35,6,70,32),19,FigmaArt.BODY,Color("fff1c2"))
	var title:=stamp(NAMES[index],Rect2(margin,title_y,band,41),head_px,FigmaArt.TITLE,Color("ffe7ad") if enabled_era else Color("f1ede3"))
	title.add_theme_constant_override("outline_size",4)
	title.add_theme_color_override("font_outline_color",Color("130e0ab4"))
	legend=stamp(BLURBS[era],Rect2(margin,title_y+36,band,23),note_px,FigmaArt.BODY,Color("ffe7bc") if enabled_era else Color("d8d8d1"))
	if enabled_era:
		app.picture(panel,CTA,cta_box).stretch_mode=TextureRect.STRETCH_SCALE
		stamp(action161,cta_box,mini(23,int(band*.085)),FigmaArt.TITLE,Color("4e2205"),false)
	else:
		lockline=Control.new()
		lockline.mouse_filter=MOUSE_FILTER_IGNORE
		panel.add_child(lockline)
		lockline.position=Vector2(center-32,cta_box.get_center().y-13)
		lockline.size=Vector2(76,26)
		lockline.pivot_offset=Vector2(32,13)
		var clasp:=app.picture(lockline,lock_art(),Rect2(-5,-5,35,35)) as TextureRect
		clasp.name="BronzeSeal"
		clasp.self_modulate=Color("ebecf2")
		FigmaArt.text(lockline,"잠김",Rect2(29,0,47,26),18,FigmaArt.BODY,Color("e1d6bb"))
	panel.queue_redraw()

func badge_x()->float:return 52. if wide else size.x*.5

func stamp(value:String,rect:Rect2,px:int,font:Font,colour:Color,shadow:=true)->Label:
	var label:=FigmaArt.text(panel,value,rect,px,font,colour)
	if shadow:
		label.add_theme_color_override("font_shadow_color",Color("130c09cc"))
		label.add_theme_constant_override("shadow_offset_y",1)
	return label

func reveal(show:bool)->void:
	if enabled_era:return
	response=0.0 if show else 10.0
	legend.text=NAMES[era]+" 이야기 미리보기" if show else BLURBS[era]
	legend.add_theme_color_override("font_color",Color("ffdf94") if show else Color("d8d8d1"))
	if show:
		var t=legend.create_tween()
		t.tween_property(legend,"modulate:a",1.,.22).from(.42)

func _process(delta:float)->void:
	if not visible:return
	super._process(delta)
	clock_s+=delta
	response+=delta
	if not enabled_era:
		if response>=2.0 and response-delta<2.0:reveal(false)
		info=smoothstep(0,.22,response)*(1.-smoothstep(1.58,2.,response))
		lockline.rotation=.17*sin(response*32)*exp(-6*response)
		lockline.scale=Vector2.ONE*(1.+.17*sin(PI*minf(1.,response/.33)))
	shader_params.set_shader_parameter("clock_s",clock_s)
	shader_params.set_shader_parameter("inspect",info)
	if wind:
		wind.advance(clock_s,info)
		wind.wind.set_shader_parameter("intro",panel.modulate.a)
	life.advance(clock_s,info)
	gleam=.5+.5*sin(2.85*clock_s)
	if enabled_era or response<2.2 or info>0:
		panel.queue_redraw()
		trim.queue_redraw()

func draw_frame()->void:
	frame.border_color=Color("ffdc82") if enabled_era else Color("927b59").lerp(Color("e7c37e"),info)
	if enabled_era:
		frame.shadow_color=Color(1.,.59,.07,.18+gleam*.24)
		frame.shadow_offset=Vector2.ZERO
		frame.shadow_size=17
	panel.draw_style_box(frame,Rect2(Vector2.ZERO,size))

static var seal:Texture2D
static func lock_art()->Texture2D:
	if seal==null:
		const path:="res://era_art/era-lock.png"
		if ResourceLoader.exists(path) and FileAccess.file_exists(path+".import"):
			seal=load(path)
		else:
			var source:=Image.load_from_file(path)
			source.generate_mipmaps()
			seal=ImageTexture.create_from_image(source)
	return seal

func paint()->void:
	var ink:=Color("ffe18f") if enabled_era else Color("c6a979").lerp(Color("ffe197"),info)
	var rim:=Rect2(Vector2.ZERO,size).grow(-5)
	trim.draw_rect(rim,ink,false,1,true)
	for i in 4:
		var sx:=1 if i%2==0 else -1
		var sy:=1 if i<2 else -1
		var corner:=Vector2(5 if sx>0 else size.x-5,5 if sy>0 else size.y-5)
		var x:=Vector2(sx,0)
		var y:=Vector2(0,sy)
		trim.draw_colored_polygon(PackedVector2Array([corner,corner+x*17,corner+x*6+y*6,corner+y*17]),ink)
		trim.draw_polyline(PackedVector2Array([corner+x*22,corner+x*9+y*9,corner+y*22]),ink,1,true)
		trim.draw_circle(corner+(x+y)*4,1.45,Color("794419"),true,-1,true)
	var p:=Vector2(badge_x(),3)
	var badge:=PackedVector2Array([p+Vector2(-34,0),p+Vector2(34,0),p+Vector2(34,32),p+Vector2(0,43),p+Vector2(-34,32),p+Vector2(-34,0)])
	trim.draw_colored_polygon(badge,emblem)
	trim.draw_polyline(badge,ink,1.8,true)
	trim.draw_polyline(PackedVector2Array([p+Vector2(-30,2),p+Vector2(-30,29),p+Vector2(0,39),p+Vector2(30,29),p+Vector2(30,2)]),Color(ink,.64),.8,true)
	if not enabled_era:
		var c:=cta_box.get_center()
		for side in [-1,1]:
			var d:=Vector2(float(side),0)
			trim.draw_line(c+45*d,c+cta_box.size.x*.43*d,Color(ink,.6),.85,true)
			trim.draw_circle(c+45*d,1.8,ink,true,-1,true)
	else:
		var flame:=hearth()
		for n in (10 if era==0 else 0):
			var phase:=fposmod(n*.618+clock_s*(.78+.092*(n%4)),1.)
			var ember:=flame+Vector2(5*sin(6.*n+phase*7.)+11*sin(n*26.)*phase,-phase*(37.+n*2.4))
			if rim.grow(-3).has_point(ember):
				trim.draw_circle(ember,.92-.47*phase,Color(1,.83,.41,.9*sin(PI*phase)),true,-1,true)
		var sparkle:=Vector2(7+fposmod(clock_s*.24+.18,1.)*(size.x-14),5)
		var light:=Color(1,1,.76,gleam*.9)
		trim.draw_line(sparkle-Vector2(11,0),sparkle+Vector2(11,0),light,2,true)
		trim.draw_circle(sparkle,3.,light,true,-1,true)

func hearth()->Vector2:
	var ratio:=art_rect.size/Vector2(2.,3.)
	var visible_part:=ratio/maxf(ratio.x,ratio.y)
	var focus:=Vector2(.495,.385) if wide else Vector2(.5,.28)
	if wide:visible_part*=minf(1.86,.55/visible_part.y)
	return art_rect.position+art_rect.size*((Vector2(.493,.478)-focus)/visible_part+(Vector2(.228,.47) if wide else focus))
