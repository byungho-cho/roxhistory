extends RefCounted
const INK=preload("res://scripts/ink161.gd")
static func show(a,i):
	a.app.dawn158.silence()
	a.gallery=false
	a.archive=false
	a.viewed=i
	a.clear_page()
	var e=a.page
	var map=preload("res://atlas263/atlas.gd").new()
	map.name="AtlasBase"
	e.add_child(map)
	map.size=map.SIZE
	map.reduced_motion=a.app.reduced_ui_motion()
	map.blocked=func():return a.closed or a.busy or a.layer162!="" or is_instance_valid(a.film_panel)
	map.external_era=2 if a.country_pick else (1 if a.choosing and i==1 else -1)
	map.browsing_changed.connect(func(index):a.viewed=index)
	map.selection_changed.connect(a.atlas_selection)
	map.opened_era=2 if a.country_pick else (1 if a.choosing else a.current)
	map.start_at(i,i==0)
	var back=FigmaArt.button(e,"back",Rect2(22,17,72,72),"",a.back,a.app)
	back.name="Return"
	back.accessibility_name="돌아가기"
	back.enable_art_feedback()
	if not a.country_pick:
		map.shortcut(e,true,a.library)
		if not a.choosing:a.button(e,"HistoryAtlas","역사 탐방",Rect2(117,31,155,52),a.app.open_history,true,22)
	map.preview_changed.connect(func(opacity):
		var court=e.get_node_or_null("Court165")
		if court:court.modulate.a=opacity)
	a.layout()
	if a.review:
		a.review=false
		a.app.dawn158.review(a.text_at(e,"",Rect2(95,542,1090,62),25))
static func archive(a):
	a.archive=true
	a.gallery=false
	a.clear_page()
	var e=a.page
	INK.backdrop(e,0,0,e.size)
	a.rect(e,Rect2(Vector2.ZERO,e.size),Color("041823d6"))
	preload("res://scripts/royal_map.gd").back(a,e)
	a.text_at(e,"해동여지도",Rect2(337,19,606,93),62,a.GOLD,true)
	a.text_at(e,"선사시대   ·   첫 터전의 기록",Rect2(275,110,730,40),22)
	var tex=INK.art("sites.png")
	for j in 3:
		var x=67+j*391
		var area=Rect2(x,185,365,259)
		var b=a.button(e,"Site"+str(j),"",area,a.play.bind(j))
		var t=TextureRect.new()
		var at=AtlasTexture.new()
		at.atlas=tex
		at.region=Rect2(1,1+j*540,969,534)
		t.texture=at
		t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		t.position=Vector2(5,5)
		t.size=Vector2(355,195)
		t.mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.add_child(t)
		var recorded=a.app.model.state.get("dawn158",{}).get(a.REGIONS[j],false)
		a.text_at(b,a.NAMES[j],Rect2(17,202,158,54),31,a.IVORY,true,true)
		a.text_at(b,"다시보기   ▷" if recorded else "이야기 보기   ▷",Rect2(203,208,149,42),18,a.GOLD)
	a.text_at(e,"문명의 새벽",Rect2(371,473,538,53),35,a.GOLD,true)
	for n in 4:
		a.button(e,"History"+str(n+1),"%d장  %s"%[n+1,a.Dawn.TITLES[n]],Rect2(69+290*n,543,272,59),a.read_chapter.bind(n+1),false,19)
	var bronze=a.app.model.era_phase()=="done" or a.Dawn.seen(a.app.model,"bronze_intro161")
	var x=151 if bronze else 318
	a.button(e,"Origin","첫 터를 찾아서",Rect2(x,631,302,52),a.revisit.bind(["first_home"]),false,20)
	a.button(e,"Humans","인류의 등장",Rect2(x+338,631,302,52),a.revisit.bind(["origin303"]),false,20)
	if bronze:a.button(e,"BronzeReplay","고조선의 여명",Rect2(x+676,631,302,52),a.revisit.bind(["gojoseon"]),false,20)
