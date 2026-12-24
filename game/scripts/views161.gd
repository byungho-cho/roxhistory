extends RefCounted
const INK=preload("res://scripts/ink161.gd")
const NAMES=["선사시대","고조선","삼국과 가야","남북국","고려","조선","근현대"]
const FOCUS=[
 [["전곡리",607,380],["암사동",610,442],["동삼동",773,565]],
 [["고조선",523,279]],
 [["고구려",633,239],["백제",630,473],["신라",765,483],["가야",693,583]],
 [["발해",726,149],["신라",650,462]],
 [["고려",630,427]],[["조선",626,381]],[["근현대",645,475]]]
static func show(a,i):
	a.app.dawn158.silence()
	a.gallery=false
	a.archive=false
	a.viewed=i
	a.clear_page()
	var e=a.page
	var scene=INK.backdrop(e,i,0,e.size)
	scene.name="AtlasBase"
	scene.position=Vector2(-640,-360)
	scene.size=Vector2(2560,1440)
	scene.material.set_shader_parameter("scene_mode",2)
	var map=INK.new()
	map.mouse_filter=Control.MOUSE_FILTER_IGNORE
	map.size=e.size
	map.mode=2
	map.period=i
	e.add_child(map)

	var selectable=a.choosing and i==1
	map.visible=false
	if selectable or (i==2 and a.country_pick):
		preload("res://scripts/founders162.gd").field(a)
		return
	var royal=preload("res://scripts/royal_map.gd")
	royal.back(a,e)
	if i>0:
		royal.put(a,e,i)
		return
	if i==0 and a.app.screen!="chapter":
		a.text_at(e,"선사시대",Rect2(452,29,376,62),49,a.IVORY,true)
	for j in FOCUS[i].size():
		var key=FOCUS[i][j]
		var p=Vector2(key[1],key[2])
		if i==0 and a.app.screen!="chapter":
			a.button(e,"Pin"+str(j),key[0],Rect2(p.x-61,p.y-24,122,46),a.play.bind(j),false,21)
		else:
			var label=a.text_at(e,key[0],Rect2(p.x-137,p.y-43,274,83),39 if key[0]=="가야" else (52 if FOCUS[i].size()>1 else 65),a.IVORY,true)
			label.add_theme_color_override("font_outline_color",Color("172423cc"))
			label.add_theme_constant_override("outline_size",7)
	if i==0 and a.app.screen!="chapter":
		a.button(e,"Records","해동여지도",Rect2(1015,38,209,56),a.library)
	if a.review:
		a.review=false
		var sub=a.text_at(e,"",Rect2(95,610,1090,72),25)
		a.app.dawn158.review(sub)
	if map.visible:
		var tween=map.create_tween().set_loops()
		tween.tween_method(func(v):map.t=v;map.queue_redraw(),0.,TAU/3.,2.1)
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
	a.button(e,"Humans","인류의 등장",Rect2(x+338,631,302,52),a.revisit.bind(["prelude","humans"]),false,20)
	if bronze:a.button(e,"BronzeReplay","고조선의 여명",Rect2(x+676,631,302,52),a.story.bind(3),false,20)
