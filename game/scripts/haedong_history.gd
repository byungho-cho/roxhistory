extends CanvasLayer
const Catalog=preload("res://scripts/history_catalog.gd")
const Base=preload("res://atlas263/atlas.gd")
const Terrain=preload("res://atlas263/terrain.png")
const FontFace=preload("res://assets/fonts/DoHyeon-Regular.ttf")
const GOLD=Color("f4cf86")
const PAPER=Color("fff2d5")
const JADE=Color("91e3ce")
const MUTED=Color("b4caca")
const MAP=Rect2(0,80,870,474)
const TRACK=Rect2(34,548,1212,54)
const HOME=Vector2(1030,526)
const YEARS=[-300000,-10000,-4000,-194,-108,1,414,415,427,475,551,553,562,660,668,676,698,918,1392,1897,2020]
var app
var screen=ColorRect.new()
var page=Control.new()
var state:Dictionary
var prior_modal=false
var hits=[]
var pressed_action:Callable
var fingers={}
var start=Vector2.ZERO
var gesture=""
var moved=false
var fade=1.
var panel=""
var notice=""
var book=1
var region_movie
var relic_image:Texture2D
var film
var playback
var speaker
var video

func open(host):
	app=host
	layer=116
	prior_modal=app.modal
	app.modal=true
	app.dawn158.silence()
	state=app.history_state
	if state.is_empty():
		state.merge({"year":-4000,"camera":HOME,"zoom":1.,"filters":[true,true,true],"site":"amsa","chapter":0})
	app.add_child(self)
	screen.color=Color("091b23")
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(page)
	page.size=Vector2(1280,720)
	page.draw.connect(render)
	page.gui_input.connect(input)
	screen.resized.connect(layout)
	layout()
	app.sync_audio()

func layout():
	var safe=preload("res://scripts/runtime_viewport_layout.gd").startup_controls_rect(screen.size)
	var unit=minf(safe.size.x/1280.,safe.size.y/720.)
	page.scale=Vector2.ONE*unit
	page.position=safe.get_center()-page.size*unit*.5
	fingers.clear()
	gesture=""
	if playback:playback.layout_first(screen.size,Vector2(1280,720),speaker)

func back():
	if is_instance_valid(region_movie):
		region_movie.back()
		return
	if panel in ["middle","final"]:
		panel="library"
		relic_image=null
		page.queue_redraw()
		return
	if playback:
		if is_instance_valid(playback.bar303.dialog):cancel_skip()
		else:ask_skip()
	elif panel!="":
		panel=""
		page.queue_redraw()
	else:
		app.modal=prior_modal
		app.history_view=null
		screen.hide()
		queue_free()
		app.sync_audio()

func _process(dt):
	if playback:
		playback.set_suspended(not app.application_active or is_instance_valid(playback.bar303.dialog))
		playback.tick(dt)
	elif fade<1.:
		fade=minf(1.,fade+dt/.55)
		page.queue_redraw()

func choose_year(y):
	if y==0:return
	var f=Catalog.frame(y)
	if f!=Catalog.frame(state.year):
		state.site="" if f.is_empty() else f[5][0]
		state.chapter=0
		panel=""
		notice=""
		fade=1. if f.is_empty() or app.reduced_ui_motion() else 0.
	state.year=y
	page.queue_redraw()

func select_site(key):
	state.site=key
	state.chapter=0
	notice=""
	panel=""
	page.queue_redraw()

func inspect_object(key):
	select_site(key)
	panel="object"

func visit():
	var key=state.site
	if not Catalog.available(app.model,key):return
	var next=app.model.state.duplicate(true)
	if not next.has("atlas_visits"):next.atlas_visits={}
	if next.atlas_visits.get(key,false):return
	next.atlas_visits[key]=true
	if not app.model.commit(next):notice="저장하지 못했어요. 다시 시도해 주세요."
	page.queue_redraw()

func box(r,fill,edge=Color.TRANSPARENT,radius=9):
	var style=StyleBoxFlat.new()
	style.bg_color=fill
	style.set_corner_radius_all(radius)
	style.set_border_width_all(1)
	style.border_color=edge
	page.draw_style_box(style,r)

func text(s,x,y,w,px=22,c=PAPER,center=false):
	var sz=int(px)
	while sz>14 and FontFace.get_string_size(s,0,-1,sz).x>w:sz-=1
	page.draw_string(FontFace,Vector2(x,y+FontFace.get_ascent(sz)),s,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,w,sz,c)

func button(s,r,cb,active=false,px=21):
	var enabled=cb is Callable
	box(r,Color("794421") if active else Color("183b42") if enabled else Color("142931"),GOLD if active else Color("597674") if enabled else Color("304247"))
	text(s,r.position.x+5,r.get_center().y-px*.61,r.size.x-10,px,GOLD if active else PAPER if enabled else MUTED,true)
	if enabled:hits.append([r,cb])

func project(v):
	return MAP.get_center()+(Vector2(Base.project_x(v.x),v.y)-state.camera)*state.zoom

func redraw_map(f):
	# Clip the painted terrain to the map via intersection, retaining the existing 20% projection.
	for i in 3:
		var x=Base.INFO.raw[i]
		var end=Base.INFO.raw[i+1]
		var full=Rect2(project(Vector2(x,0)),project(Vector2(end,941))-project(Vector2(x,0)))
		var r=full.intersection(MAP)
		if not r.has_area():continue
		var k=Vector2(end-x,941)/full.size
		page.draw_texture_rect_region(Terrain,r,Rect2(Vector2(x,0)+(r.position-full.position)*k,r.size*k))
	if f.is_empty():return
	if f[2]>0 and state.filters[2]:
		for area in Catalog.TERRITORIES.get(f[0],[]):
			if not area.coast_verified or not area.license or not Catalog.SOURCES.has(area.source):continue
			var points=PackedVector2Array()
			for v in area.points:points.append(project(v))
			page.draw_colored_polygon(points,Color(area.ink,fade*(.16 if area.estimated else .34)))
			points.append(points[0])
			for i in points.size()-1:
				if area.estimated:page.draw_dashed_line(points[i],points[i+1],area.ink,2,7)
				else:page.draw_line(points[i],points[i+1],area.ink,2)
	if state.filters[0]:
		for key in f[5]:
			var site=Catalog.SITES[key]
			if site[2]==null:continue
			var p=project(site[2])
			if not MAP.grow(-18).has_point(p):continue
			var hot=key==state.site
			var offset=Vector2(-132,-54) if key in ["jeongok","pungnap","gaya","ganghwa"] else Vector2(45,-40)
			if p.x+offset.x<12:offset.x=36
			if p.x+offset.x>755:offset.x=-132
			if p.y+offset.y<150:offset.y=16
			var r=Rect2((p+offset).clamp(Vector2(9,135),Vector2(755,494)),Vector2(100,42))
			var c=Color(GOLD if hot else PAPER,fade)
			page.draw_line(p,r.get_center(),Color("26200f",fade),5,true)
			page.draw_line(p,r.get_center(),c,2,true)
			page.draw_circle(p,12,Color("0c2630",fade))
			page.draw_circle(p,9,c,false,2,true)
			page.draw_circle(p,5,c)
			box(r,Color("743810" if hot else "0b2732",fade),c,16)
			text(site[1],r.position.x,r.position.y+8,100,22,c,true)
			if state.filters[1] and site[5] in ["handaxe","pottery"]:
				# A badge attached to the site, not a fictitious findspot.
				var badge=r.end-Vector2(3,40)
				page.draw_circle(badge,22,Color("142831",fade))
				page.draw_circle(badge,21,c,false,1.5,true)
				page.draw_texture_rect(Catalog.Codex.history_art(site[5]),Rect2(badge-Vector2(17,17),Vector2(34,34)),false,Color(Color.WHITE,fade))
				hits.append([Rect2(badge-Vector2(21,21),Vector2(42,42)),inspect_object.bind(key)])
			hits.append([r,select_site.bind(key)])
			hits.append([Rect2(p-Vector2(21,21),Vector2(42,42)),select_site.bind(key)])
	if state.site in ["amsa","jeongok","dongsam"]:
		button("터전 이야기",Rect2(22,480,165,52),play_site if Catalog.available(app.model,state.site) else null,true)
	if state.filters[2] and f[2]>0:
		box(Rect2(22,147,300,74),Color("092431",.94*fade),Color(GOLD,fade))
		text(f[6],36,157,270,23,Color(GOLD,fade))
		text("사료에 따른 설명  ·  경계 미표시",36,188,270,17,Color(PAPER,fade))

func toggle(i):
	state.filters[i]=not state.filters[i]
	if i==1:panel=""
	page.queue_redraw()

func turn(delta):
	var ids=Catalog.frame(state.year)[5]
	select_site(ids[posmod(ids.find(state.site)+delta,ids.size())])

func cycle(delta):
	state.chapter=posmod(state.chapter+delta,Catalog.SITES[state.site][4].size())
	page.queue_redraw()

func show_detail(value):
	panel="" if panel==value else value
	page.queue_redraw()

func right(f):
	box(Rect2(870,79,410,478),Color("102d34"),Color("887c52"),0)
	if f.is_empty():
		text("자료 미등록",898,123,345,32,GOLD)
		text("아직 탐방 자료가 없어요.",898,186,345)
		text("다른 기준연도를 선택해 보세요.",898,222,345,20,MUTED)
		return
	var key=state.site
	var row=Catalog.SITES[key]
	var available=Catalog.available(app.model,key)
	var done=app.model.state.get("atlas_visits",{}).get(key,false)
	var ids=f[5]
	text("기준  "+Catalog.label(f[0]),894,96,240,19,JADE)
	text("%d / %d"%[ids.find(key)+1,ids.size()],1144,96,109,18,MUTED,true)
	text(f[3],894,125,358,29,GOLD)
	page.draw_line(Vector2(895,168),Vector2(1256,168),Color("626348"))
	button("‹",Rect2(891,183,46,47),turn.bind(-1) if ids.size()>1 else null)
	button("›",Rect2(1210,183,46,47),turn.bind(1) if ids.size()>1 else null)
	text(row[0],944,193,259,25,PAPER,true)
	var lines=row[3].split("\n")
	for j in lines.size():text(lines[j],895,241+j*28,360,21,MUTED)
	var lock="지역 이야기 후" if row[7]==1 else "고조선 개막 후" if row[7]==5 else "%d장 진입 후"%row[7]
	button("기록 완료" if done else "탐방 기록하기" if available else lock,Rect2(894,308,173,49),visit if available and not done else null,available and not done,20)
	var obj=row[5]
	var show=obj!="" and state.filters[1]
	button("유물 · "+Catalog.OBJECTS[obj][0] if show else "관련 유물 없음" if state.filters[1] else "유물 숨김",Rect2(1077,308,179,49),show_detail.bind("object") if show else null,false,19)
	var n=row[4][state.chapter]
	var many=row[4].size()>1
	button("‹",Rect2(894,373,46,45),cycle.bind(-1) if many else null)
	button("›",Rect2(1210,373,46,45),cycle.bind(1) if many else null)
	text("해동실록  ·  제%d장"%n,946,381,258,22,GOLD,true)
	for j in 2:
		var m=Catalog.media(app.model.state,n,j==1)
		button(("오프닝" if j==0 else "클로징")+"  ·  "+m.status,Rect2(894+183*j,430,174,49),play.bind(n,j==1) if m.status in ["재생","다운로드 필요"] else null,false,20)
	button(notice if notice!="" else "자료 출처 및 표기 기준",Rect2(894,493,362,45),show_detail.bind("sources"),false,18)
	if panel!="":
		hits.clear()
		box(Rect2(880,88,389,460),Color("11262f"),GOLD)
		if panel=="object":
			var data=Catalog.OBJECTS[obj]
			text("해동도감   /   관련 유물",904,119,340,21,JADE)
			text(data[0],904,162,245,31,GOLD)
			if obj in ["handaxe","pottery"]:
				page.draw_texture_rect(Catalog.Codex.history_art(obj),Rect2(1154,115,94,94),false)
			for j in 3:
				text(["연대","출토지 · 원위치","소장처"][j],904,220+j*71,335,17,MUTED)
				text(data[j+1],904,243+j*71,335,22)
			var found=app.model.state.get("craft_discovery",{}).get(obj,false) or (obj=="handaxe" and Catalog.Codex._relic_found(app.model.state,0,0))
			text("도감 발견 완료" if found else "도감 미발견" if obj in ["handaxe","pottery"] else "수집 대상 외 자료",904,434,330,19,JADE)
		else:
			text("자료 출처",904,118,330,28,GOLD)
			var sources=[f[4],row[6]]
			for j in 2:
				var url=Catalog.SOURCES[sources[j]]
				var name_="국가유산포털" if "heritage.go.kr" in url else "국립중앙박물관" if "museum.go.kr" in url else "우리역사넷"
				button(("사건  ·  " if j==0 else "장소  ·  ")+name_+" ↗",Rect2(902,175+j*59,343,50),open_ref.bind(url))
			for j in 5:text(["유적 표식은 지역을 가리킵니다.","정밀 출토 좌표는 표시하지 않아요.","영역과 실제 국경은 다를 수 있어요.","영상에는 극적 재현이 포함됩니다.","자료 대조  "+Catalog.REVIEW_DATE][j],903,311+j*30,340,19,MUTED)
		button("돌아가기",Rect2(902,478,343,49),show_detail.bind(""),true)

func open_ref(url):
	OS.shell_open(url)

func render():
	hits.clear()
	var f=Catalog.frame(state.year)
	if panel in ["library","middle","final"]:
		draw_book()
		return
	redraw_map(f)
	box(Rect2(0,0,1280,80),Color("091b23"),Color("75684a"),0)
	button("돌아가기",Rect2(22,15,122,50),back)
	text("해동여지도",170,16,202,37,GOLD)
	text(Catalog.ERAS[f[2]] if f else "미등록",359,29,110,20,MUTED)
	button("영상·유물 자료함",Rect2(478,15,191,50),show_detail.bind("library"))
	text(Catalog.label(state.year),679,21,298,30,PAPER,true)
	for j in 2:button(["−1년","+1년"][j],Rect2(997+131*j,15,122,50),choose_year.bind(Catalog.step(state.year,j*2-1)))
	if f:
		for j in 3:
			var off=j==2 and f[2]==0
			button(["유적","유물","세력권 없음" if off else "세력권"][j],Rect2(22+j*102,91,96,46),null if off else toggle.bind(j),not off and state.filters[j],19)
	for j in 3:button(["+","−","원위치"][j],Rect2(779,95+j*57,74,51),zoom_button.bind(j),false,20 if j==2 else 30)
	box(Rect2(0,554,1280,166),Color("0b222b"),Color("75684a"),0)
	page.draw_line(Vector2(34,577),Vector2(1246,577),Color("778985"),3)
	for j in YEARS.size():
		var x=34+1212.*j/(YEARS.size()-1)
		page.draw_circle(Vector2(x,577),4,GOLD)
		text(str(YEARS[j]) if j>0 else "선사",x-30,591,60,16,MUTED,true)
		if j<YEARS.size()-1 and state.year>=YEARS[j] and state.year<=YEARS[j+1]:
			var cx=x+inverse_lerp(float(YEARS[j]),float(YEARS[j+1]),float(state.year))*1212./(YEARS.size()-1)
			page.draw_circle(Vector2(cx,577),11,GOLD)
			page.draw_circle(Vector2(cx,577),6,Color("9e482a"))
	for j in 8:button(Catalog.ERAS[j],Rect2(23+j*155,633,147,57),choose_year.bind(Catalog.JUMPS[j]),not f.is_empty() and j==f[2])
	right(f)

func reposition(v):
	var half=MAP.size*.5/state.zoom
	state.camera=v.clamp(half,Base.EXTENT-half)
	page.queue_redraw()

func zoom(z,p):
	var prior=state.zoom
	state.zoom=clampf(z,.56,3.8)
	reposition(state.camera+(p-MAP.get_center())*(1./prior-1./state.zoom))

func zoom_button(i):
	if i==2:
		state.zoom=1.
		reposition(HOME)
	else:zoom(state.zoom*(1.3 if i==0 else 1./1.3),MAP.get_center())

func scrub(x):
	var u=clampf((x-34.)/1212.,0.,1.)*(YEARS.size()-1)
	if absf(u-roundf(u))<.16:choose_year(YEARS[roundi(u)])
	else:
		var n=floori(u)
		var y=roundi(lerpf(YEARS[n],YEARS[n+1],u-n))
		choose_year(1 if y==0 else y)

func hit_at(p):
	for i in range(hits.size()-1,-1,-1):
		if hits[i][0].has_point(p):return hits[i][1]
	return Callable()

func input(e):
	if playback or not app.application_active:return
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouseButton or e is InputEventMouseMotion):return
	if e.device==InputEvent.DEVICE_ID_EMULATION:return
	var p=e.position
	var id=e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else -1
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:
		if e.pressed and MAP.has_point(p) and panel=="":zoom(state.zoom*(1.15 if e.button_index==4 else .87),p)
		return
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		if e.pressed:
			if fingers.is_empty():
				moved=false
				start=p
				gesture="track" if panel=="" and TRACK.has_point(p) else "map" if panel=="" and MAP.has_point(p) else "tap"
				pressed_action=hit_at(p)
				if gesture=="track":scrub(p.x)
			elif gesture!="map" or not MAP.has_point(p) or fingers.size()>1:return
			else:moved=true
			fingers[id]=p
		elif fingers.has(id):
			fingers.erase(id)
			if not fingers.is_empty():return
			var tap=not e.canceled and not moved and start.distance_to(p)<10 and gesture!="track"
			gesture=""
			if tap:
				if pressed_action.is_valid() and pressed_action==hit_at(p):pressed_action.call()
				page.queue_redraw()
	elif fingers.has(id):
		var before=fingers[id]
		fingers[id]=p
		moved=moved or p.distance_to(start)>8
		if gesture=="track":scrub(p.x)
		elif gesture=="map" and moved:
			if fingers.size()==2:
				var other=fingers.values()[1 if fingers.keys()[0]==id else 0]
				zoom(state.zoom*p.distance_to(other)/maxf(before.distance_to(other),1.),(p+other)*.5)
			else:reposition(state.camera-(p-before)/state.zoom)

func play(n,ending):
	var m=Catalog.media(app.model.state,n,ending)
	if playback or not is_inside_tree():return
	if panel!="library" and (state.site=="" or not n in Catalog.SITES[state.site][4]):return
	if m.status=="다운로드 필요":
		app.packs.ask(n,play.bind(n,ending))
		return
	if m.status!="재생":return
	film=ColorRect.new()
	film.color=Color.BLACK
	screen.add_child(film)
	film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	video=VideoStreamPlayer.new()
	video.expand=true
	video.mouse_filter=Control.MOUSE_FILTER_IGNORE
	film.add_child(video)
	video.stream=app.packs.video(m.video)
	speaker=app.button(film,"",sound)
	speaker.custom_minimum_size=Vector2.ZERO
	speaker.size=Vector2(56,56)
	app.install_speaker_icon(speaker,true)
	app.update_speaker_icon(speaker,app.settings.get_value("app","sound",true))
	playback=Catalog.Playback.new(video,app,n,ending)
	playback.add_skip_control(film,app,ask_skip,Vector2(176,76))
	playback.add_fast_forward(film,app,Rect2(0,0,152,76),0.,true)
	playback.add_first_view_overlay(film)
	playback.completed.connect(stop)
	var bar=playback.bar303
	bar.host=app
	bar.closing_action=stop
	bar.freeze_action=playback.set_suspended
	bar.message="역사 탐방에서 다시 볼 수 있습니다."
	layout()
	video.play()
	if not video.is_playing():
		notice="영상을 열 수 없어요."
		stop()

func ask_skip():
	if playback:playback.bar303.ask_skip()

func cancel_skip():
	playback.bar303.answer(false)

func sound():
	app.toggle_sound()
	app.update_speaker_icon(speaker,app.settings.get_value("app","sound",true))

func stop():
	if not playback:return
	playback.set_suspended(true)
	video.stop()
	playback=null
	film.hide()
	film.queue_free()
	page.queue_redraw()


func play_site():
	if is_instance_valid(region_movie):return
	var prev=app.era_view
	region_movie=preload("res://scripts/era253.gd").new()
	region_movie.open(app,"history",region_movie.REGIONS.find(state.site))
	region_movie.layer=layer+1
	await region_movie.returned
	app.era_view=prev
	region_movie=null
	app.sync_audio()

func book_turn(n):
	book=clampi(n,1,30)

func inspect_relic(slot):
	var stage="ch%d-%s"%[book,"05" if slot=="middle" else "10"]
	if not app.model.state.get("hunt_ch1_completed",{}).get(stage,false):return
	if not app.packs.ready_for(book):
		app.packs.ask(book,inspect_relic.bind(slot))
		return
	var image=Image.load_from_file(app.packs.path(book,slot+"_reconstruction.png"))
	if image and not image.is_empty():
		relic_image=ImageTexture.create_from_image(image)
		panel=slot
		page.queue_redraw()

func draw_book():
	box(Rect2(0,0,1280,720),Color("0b232c"),GOLD)
	button("돌아가기",Rect2(27,23,154,52),back)
	text("해동실록   /   영상과 유물",232,26,800,32,GOLD,true)
	button("전체 자료 받기",Rect2(1030,23,218,52),app.packs.ask.bind(2,Callable(),true))
	var meta=app.packs.data(book)
	if panel!="library":
		page.draw_texture_rect(relic_image,Rect2(400,105,480,480),false)
		text(meta.relics[panel]+"   ·   재현도",160,605,960,30,GOLD,true)
		return
	for i in 30:
		button("%d장"%(i+1),Rect2(42+(i%10)*120,112+floori(i/10.)*65,112,57),book_turn.bind(i+1),book==i+1,23)
	text("제%d장"%book,54,330,200,36,GOLD)
	var ready=app.packs.ready_for(book)
	var mb="기본 설치" if book==1 else "%.1f MB"%(meta.size/1e6)
	button(("보관 중   " if ready else "자료 받기   ")+mb,Rect2(913,320,311,54),null if ready else app.packs.ask.bind(book))
	for j in 2:
		var m=Catalog.media(app.model.state,book,j==1)
		var x=55+j*590
		button(("오프닝" if j==0 else "클로징")+"   ·   "+m.status,Rect2(x,401,570,80),play.bind(book,j==1) if m.status!="잠김" else null,false,26)
		var slot="middle" if j==0 else "final"
		var id="ch%d-%s"%[book,"05" if j==0 else "10"]
		var won=app.model.state.get("hunt_ch1_completed",{}).get(id,false)
		if meta.relics.has(slot):
			button(meta.relics[slot] if won else "유물   ·   %s 승리 후 공개"%id.substr(2),Rect2(x,500,570,80),inspect_relic.bind(slot) if won else null,false,24)
		elif book<=4:text(Catalog.Dawn.RELICS[book-1] if j==0 else "기존 도감 기록",x,523,570,24,MUTED,true)
	text("자료를 받아도 미개방 이야기와 유물은 열리지 않습니다.",55,629,1170,22,MUTED,true)
