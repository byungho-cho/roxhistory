extends CanvasLayer

const DIR="res://assets/era253/"
const TITLES=["선사시대","고조선","삼국과 가야"]
const SPANS=["1~4장","5~8장","9~16장"]
const REGIONS=["jeongok","dongsam","amsa"]
const NAMES=["전곡리","동삼동","암사동"]
const BRUSH=preload("res://assets/fonts/NanumBrushScript-Regular.ttf")
const GOLD=Color("ffda87")
const IVORY=Color("fff1cc")
var app
var root:Control
var page:Control
var current=0
var viewed=0
var choosing=false
var standalone=false
var gallery=false
var film:VideoStreamPlayer
var stem:AudioStreamPlayer
var film_panel:Control
var pause_button:Button
var live=false
var paused=false
var site=""
var loading=0.
var closed=false
var busy=false
var resume=false
var portrait=false

func open(owner,mode:String,index:int):
	app=owner
	layer=110
	name="Era253"
	app.era_view=self
	app.modal=true
	app.sync_audio()
	app.add_child(self)
	root=Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.resized.connect(layout)
	current=int(app.screen=="play" and app.model.era_phase()=="done")
	choosing=mode in ["cards","intro"]
	standalone=mode=="site"
	resume=mode=="intro"
	if standalone:
		play(index)
	elif resume:
		play(3,true)
	elif mode=="cards":
		cards()
	else:
		atlas(index if index>=0 else current)

func layout():
	if is_instance_valid(film_panel):fit_movie()
	if not is_instance_valid(page):return
	var box=Vector2(720,1120) if portrait else Vector2(1280,720)
	var safe=Vector2(app.safe)
	var scale_factor=minf((root.size.x-2*safe.x)/box.x,(root.size.y-2*safe.y)/box.y)
	page.scale=Vector2.ONE*scale_factor
	page.position=(root.size-box*scale_factor)*.5

func rect(parent,area:Rect2,c:Color):
	var p=ColorRect.new()
	p.position=area.position
	p.size=area.size
	p.color=c
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

func image(parent,file,area):
	var t=TextureRect.new()
	t.texture=load(DIR+file)
	t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.position=area.position
	t.size=area.size
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t

func text_at(parent,value,area,px,ink=IVORY,brush=false,left=false):
	var l=Label.new()
	l.text=value
	l.add_theme_font_override("font",BRUSH if brush else FigmaArt.BODY)
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",ink)
	l.add_theme_constant_override("outline_size",4)
	l.add_theme_color_override("font_outline_color",Color("071c25c9"))
	l.position=area.position
	l.size=area.size
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func button(parent,id,caption,area,action,gold=false,px=24):
	var b=Button.new()
	b.name=id
	b.accessibility_name=caption
	b.position=area.position
	b.size=area.size
	b.focus_mode=Control.FOCUS_ALL
	b.text=caption
	b.add_theme_font_override("font",FigmaArt.BODY)
	b.add_theme_font_size_override("font_size",px)
	for state in ["normal","hover","pressed","disabled"]:
		var style=StyleBoxFlat.new()
		style.set_corner_radius_all(14)
		style.set_border_width_all(2)
		style.border_color=GOLD if gold else Color("bc9c63")
		style.bg_color=Color("e9ac4e") if gold else Color("0b2732f5")
		if state=="pressed":style.bg_color=style.bg_color.darkened(.2)
		if state=="hover":style.bg_color=style.bg_color.lightened(.12)
		b.add_theme_stylebox_override(state,style)
		b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Color("3d2008") if gold else IVORY)
	b.pressed.connect(func():
		if not closed and not busy and b.is_visible_in_tree():
			app.audio.cue("ui")
			action.call())
	parent.add_child(b)
	return b

func clear_page():
	if is_instance_valid(page):
		page.hide()
		page.queue_free()
	portrait=root.size.x<root.size.y
	page=Control.new()
	root.add_child(page)
	page.size=Vector2(720,1120) if portrait else Vector2(1280,720)
	layout()
	rect(page,Rect2(-4000,-4000,9000,9000),Color("051820"))

func cards():
	gallery=true
	clear_page()
	var w=page.size.x
	image(page,"base.webp",Rect2(Vector2.ZERO,page.size))
	rect(page,Rect2(Vector2.ZERO,page.size),Color("051421ca"))
	text_at(page,"역사의 길을 따라",Rect2(0,21,w,75),62,IVORY,true)
	text_at(page,"4장 완료   ·   촌장집 Lv.5 완공" if choosing else "현생   ·   "+TITLES[current],Rect2(0,98,w,36),24,GOLD)
	button(page,"Back","닫기",Rect2(w-124,26,102,56),close)
	for i in 3:
		var active=i==(1 if choosing else current)
		var pos=Vector2(40,158+i*308) if portrait else Vector2(105+i*365,160 if active else 192)
		var sz=Vector2(640,280) if portrait else Vector2(340,510 if active else 450)
		var c=button(page,"Era"+str(i),"",Rect2(pos,sz),choose.bind(i),active)
		var caption="고조선 개막" if choosing and i==1 else ("현재 전도 보기" if active else ("지난 이야기" if i==0 else "미리보기"))
		c.accessibility_name=TITLES[i]+" "+SPANS[i]+" "+caption
		var area=Rect2(6,6,255,268) if portrait else Rect2(6,6,328,sz.y-12)
		var art=image(c,["pre.webp","bronze.webp","citadel.webp"][i],area)
		art.modulate=Color.WHITE if active else Color(.78,.8,.84)
		var x=265 if portrait else 6
		var width=369 if portrait else 328
		rect(c,Rect2(x,6 if portrait else sz.y-205,width,268 if portrait else 199),Color("071922ed"))
		var label=["여정 완료","새 시대","미래  ·  잠금"][i] if choosing else ("현생" if active else ("전생" if i<current else "미래  ·  잠금"))
		rect(c,Rect2(x+65,24,width-130,42),Color("954622ed") if active else Color("0b1f2cee"))
		text_at(c,label+"  "+SPANS[i],Rect2(x,23,width,44),20,GOLD)
		text_at(c,TITLES[i],Rect2(x,sz.y-202,width,76),54,IVORY,true)
		text_at(c,["한강 가에 피어난 첫 불씨","마을을 넘어, 나라의 시대로","세 갈래의 길, 새로운 인연"][i],Rect2(x,sz.y-130,width,36),21)
		rect(c,Rect2(x+20,sz.y-80,width-40,56),GOLD if active else Color("24414a"))
		var cta=text_at(c,caption,Rect2(x,sz.y-80,width,56),25,Color("402109") if active else IVORY)
		cta.add_theme_constant_override("outline_size",0)
		if active and not app.reduced_ui_motion():
			var tween=c.create_tween().set_loops()
			tween.tween_property(art,"modulate",Color(1.11,1.07,1.),1.5)
			tween.tween_property(art,"modulate",Color.WHITE,1.5)

func choose(i):
	if closed or is_instance_valid(film_panel):return
	if choosing and i==1:
		if not app.model.era_advance("intro"):
			text_at(page,"저장하지 못했어요. 다시 선택해 주세요.",Rect2(0,page.size.y-44,page.size.x,40),20)
			return
		play(3,true)
	else:atlas(i)

func atlas(i):
	gallery=false
	viewed=i
	clear_page()
	var w=page.size.x
	var y=page.size.y-117
	var map=Control.new()
	page.add_child(map)
	map.size=Vector2(1280,720)
	if portrait:
		map.position=Vector2(-368,66)
		map.scale=Vector2.ONE*.88
	image(map,"field.webp",Rect2(0,0,1280,720))
	if i==1:image(map,"influence.png",Rect2(0,0,1280,720)).modulate.a=.64
	if not portrait:
		for n in 60:
			rect(map,Rect2(n*10,0,10,720),Color(.015,.07,.10,.97*(1.-smoothstep(245.,600.,n*10.))))
	rect(page,Rect2(0,y,w,117),Color("061d28f5"))
	text_at(page,"海   해동여지도",Rect2(38,24,248,58),30,GOLD,false,true)
	button(page,"List","시대 목록",Rect2(w-316,24,168,56),cards)
	button(page,"Back","닫기",Rect2(w-136,24,106,56),back)
	text_at(page,"현재 시대  ·  "+TITLES[current],Rect2(w-295,88,278,40),22)
	var base=701 if portrait else 141
	text_at(page,period(i)+"   /   "+SPANS[i],Rect2(44,base,355,34),23,GOLD,false,true)
	text_at(page,TITLES[i],Rect2(42,base+37,381,93),68,IVORY,true,true)
	text_at(page,["강가와 바닷가에 남은\n첫 터전의 기억을 펼쳐 보세요.","마을과 마을이 하나로 모여\n한 나라의 역사를 엽니다.","삼국의 건국 이야기와\n가야의 발자취를 만납니다."][i],Rect2(44,base+136,368,92),24,IVORY,false,true)
	var actions=Vector2(374,base+36) if portrait else Vector2(44,base+240)
	if i==0:
		for j in 3:
			button(page,"Site"+str(j),NAMES[j]+"    이야기 보기",Rect2(actions+Vector2(0,j*65),Vector2(294,54)),play.bind(j))
			var spot=[Vector2(786,403),Vector2(881,574),Vector2(790,438)][j]
			rect(map,Rect2(spot-Vector2(6,6),Vector2(12,12)),GOLD)
			var at=spot+Vector2(18,-48 if j==0 else (-36 if j==1 else 0))
			button(map,"Pin"+str(j),NAMES[j],Rect2(at,Vector2(128,48)),play.bind(j),false,22)
	elif i==1:
		text_at(map,"고조선",Rect2(580,212,172,80),52,IVORY,true)
		text_at(page,"세력 범위는 이해를 돕기 위한 개략도입니다.",Rect2(w-485,y-46,466,35),18)
		if current==1:button(page,"Replay","개막 이야기 다시보기",Rect2(actions,Vector2(298,62)),play.bind(3),true)
		else:button(page,"ToCards","시대 목록으로",Rect2(actions,Vector2(298,62)),cards,true)
	else:
		for item in [["고구려",678,260],["백제",768,502],["신라",896,475],["가야",845,554]]:
			text_at(map,item[0],Rect2(item[1]-78,item[2]-33,156,66),45,IVORY,true)
		button(page,"Now","현생으로 돌아가기" if not choosing else "시대 목록으로",Rect2(actions,Vector2(298,62)),cards if choosing else atlas.bind(current),true)
	for j in 3:
		button(page,"Time"+str(j),period(j)+"\n"+TITLES[j],Rect2(15+w*j/3.,y+17,w/3.-30,82),atlas.bind(j),i==j,22)

func period(i):
	if choosing:return ["여정 완료","개막 대기","미래"][i]
	return "현생" if i==current else ("전생" if i<current else "미래")

var movie_id=-1
func play(index,fresh=false):
	if closed or is_instance_valid(film_panel) or index<0 or index>3:return
	live=fresh
	movie_id=index
	if is_instance_valid(page):
		page.hide()
		page.process_mode=Node.PROCESS_MODE_DISABLED
	film_panel=ColorRect.new()
	film_panel.color=Color.BLACK
	root.add_child(film_panel)
	film_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	film=VideoStreamPlayer.new()
	film.expand=true
	film_panel.add_child(film)
	stem=AudioStreamPlayer.new()
	stem.bus=&"SFX"
	film_panel.add_child(stem)
	var file=DIR+["01_jeongok","02_dongsam","03_amsa","gate"][index]
	var snd=file+(".ogg" if index==3 else "_sfx.ogg")
	if ResourceLoader.exists(snd):stem.stream=load(snd)
	if ResourceLoader.exists(file+".ogv"):film.stream=load(file+".ogv")
	pause_button=button(film_panel,"Pause","일시정지",Rect2(32,24,147,58),pause_movie)
	button(film_panel,"Skip","건너뛰기",Rect2(0,24,156,58),finish)
	fit_movie()
	paused=false
	loading=0.
	if film.stream:
		film.finished.connect(finish)
		film.play()
		if stem.stream:stem.play()
	else:finish()

func fit_movie():
	var sz=root.size
	film.size=Vector2(16,9)*minf(sz.x/16.,sz.y/9.)
	film.position=(sz-film.size)*.5
	film_panel.get_node("Skip").position.x=sz.x-190-app.safe.x
	pause_button.position.x=32+app.safe.x

func pause_movie():
	paused=not paused
	pause_button.text="계속 보기" if paused else "일시정지"
	film.paused=paused
	stem.stream_paused=paused

func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(film_panel) and not paused:
		pause_movie()

func _process(delta):
	if closed or not is_instance_valid(film_panel):return
	if not app.application_active and not paused:pause_movie()
	if not paused:
		loading+=delta
		if loading>1.2 and (not film.is_playing() or (loading>4. and film.stream_position<=0.)):finish()

func finish():
	if closed or busy or not is_instance_valid(film_panel):return
	busy=true
	stem.stop()
	film.stop()
	film_panel.hide()
	film_panel.queue_free()
	film_panel=null
	if live:
		app.era_wave_requested=true
		if app.model.era_advance("wave"):
			app.world.refresh()
		else:
			app.era_wave_requested=false
			app.era_offered=true
			app.toast("저장하지 못했어요. 마을에서 다시 시도해 주세요.")
		close()
	elif standalone:
		app.settings.set_value("era253",REGIONS[movie_id],true)
		app.settings.save(app.prefs_path)
		close()
	else:
		page.process_mode=Node.PROCESS_MODE_INHERIT
		page.show()
	busy=false

func back():
	if is_instance_valid(film_panel):finish()
	elif choosing and not gallery:cards()
	elif not gallery and viewed!=current:atlas(current)
	else:close()

func close():
	if closed:return
	closed=true
	app.era_view=null
	app.modal=false
	app.sync_audio()
	queue_free()
