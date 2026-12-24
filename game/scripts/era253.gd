extends CanvasLayer

const DIR="res://assets/era253/"
const TITLES=["선사시대","고조선","삼국과 가야"]
const SPANS=["1~4장","5~8장","9~16장"]
const REGIONS=["jeongok","dongsam","amsa"]
const NAMES=["전곡리","동삼동","암사동"]
const BRUSH=preload("res://assets/fonts/NanumBrushScript-Regular.ttf")
const GOLD=Color("ffda87")
const IVORY=Color("fff1cc")
const Dawn=preload("res://scripts/dawn158.gd")
signal returned
var previous_modal=false
var sequence=[]
var sequence_mode=false
var clip=""
var clipped=false
var review=false
var archive=false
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
const Transport=preload("res://scripts/atlas_transport.gd")
var pause_button
var skip_button
var birds:AudioStreamPlayer
func controls():
	paused=false
	pause_button=Transport.new()
	skip_button=Transport.new()
	film_panel.add_child(pause_button)
	film_panel.add_child(skip_button)
	pause_button.configure("Pause",func():
		if not closed and not busy and is_instance_valid(film_panel):pause_movie())
	skip_button.configure("Skip",func():
		if not closed and not busy and is_instance_valid(film_panel):finish())
var live=false
var paused=false
var site=""
var loading=0.
var closed=false
var busy=false
const V=preload("res://scripts/views161.gd")
const INK=preload("res://scripts/ink161.gd")
var paper
var reel_pos=-1.
var book_only=false
var book_page=false
var return_to_cards=false
var failed=false
var intent=false
var opening_bronze=false
var country_pick=false
var country_index=-1
signal country_selected(index:int)
func preview_pick(index):
	if not country_pick or index not in [0,1,2]:return
	country_index=index
	atlas(2)
	country_selected.emit(index)
var resume=false
var portrait=false

func open(owner,mode:String,index:int):
	app=owner
	layer=110
	name="Era253"
	previous_modal=app.modal
	app.era_view=self
	app.dawn158.silence()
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
	if mode=="country_test161" and app.test_mode:
		country_pick=true
		atlas(2)
	elif mode=="sequence":
		sequence_mode=true
		play(4)
	elif mode=="book":
		book_only=true
		library()
	elif mode=="review":
		review=true
		atlas(0)
	elif standalone:
		play(index)
	elif resume:
		begin_gate(true)
	elif mode=="cards":
		cards()
	else:
		atlas(index if index>=0 else current)

func layout():
	if is_instance_valid(film_panel):fit_movie()
	if not is_instance_valid(page):return
	var box=Vector2(1280,720)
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
	var b=DemoButton.new()
	b.set_meta("prompt_still",true)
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
	portrait=false
	page=Control.new()
	root.add_child(page)
	page.size=Vector2(720,1120) if portrait else Vector2(1280,720)
	layout()
	rect(page,Rect2(-4000,-4000,9000,9000),Color("051820"))

func cards():
	app.dawn158.silence()
	if app.screen=="play" and app.model.era_phase()=="cards" and app.model.era_ready() and not review:
		choosing=true
	gallery=true
	clear_page()
	archive=false
	book_page=false
	image(page,"base.webp",Rect2(Vector2.ZERO,page.size))
	rect(page,Rect2(Vector2.ZERO,page.size),Color("051421ba"))
	var reel=preload("res://scripts/reel161.gd").new()
	page.add_child(reel)
	var active=1 if choosing else current
	reel.build(app,page.size,active,reel_pos if reel_pos>=0 else max(0,active-1),func(i):
		reel_pos=reel.goal
		return_to_cards=true
		if i==1 and choosing and not Dawn.seen(app.model,"bronze_intro161"):
			opening_bronze=true
			story(3)
		else:atlas(i),choosing)
	text_at(page,"역사의 길을 따라",Rect2(313,reel.header-30,654,58),37)
	button(page,"Back","닫기",Rect2(1131,29,110,50),close)
const Founders=preload("res://scripts/founders162.gd")
var founder_cache={}
var focused162=false
var layer162=""
func pick162(j):
	if intent or closed or layer162!="" or busy:return
	if country_pick and j>0:preview_pick(j-1)
	elif choosing and viewed==1 and j==0:
		focused162=true
		atlas(1)
func preview162():
	if country_pick and country_index in [0,1,2] and layer162=="" and not intent and not closed:
		layer162="trio"
		Founders.overlay(self,layer162,country_index+1)
		return
	if not focused162 or layer162!="" or intent or viewed!=1:return
	layer162="cut"
	Founders.overlay(self,layer162,0)
func dismiss162():
	if layer162 not in ["trio","cut","demo"]:return
	layer162=""
	atlas(viewed)
func confirm162():
	if layer162!="" or intent or closed:return
	if country_pick and country_index in [0,1,2] and app.test_mode:
		land165("demo",country_index+1)
	elif focused162 and viewed==1 and choosing:confirm_country()
func proceed162():
	if layer162=="demo":dismiss162()
	elif layer162=="joined":
		layer162=""
		begin_gate(true)
func confirm_country():
	if busy or not focused162 or not choosing or intent or closed or viewed!=1 or not app.model.era_ready():return
	var already_owned:=HeroGrowth.owns(app.model.state,"dangun")
	intent=true
	if not app.model.era_advance("intro"):
		intent=false
		app.toast("개막 기록을 저장하지 못했어요.")
		return
	land165("existing" if already_owned else "joined",0)
# Move the map and the anchored landmark together. The outer safe-area layout stays independent.
func land165(next:String,index:int):
	if busy or closed:return
	busy=true
	layer162="travel"
	var field=page.get_node("Court165")
	var board=field.court
	var source=board.pins[board.active]
	var center=source[1]-Vector2(0,source[0][6]*board.PALACE_SCALE*.45)
	var base=page.get_node("AtlasBase")
	var shield=rect(page,Rect2(-3000,-3000,7280,6720),Color(0,0,0,0))
	shield.mouse_filter=Control.MOUSE_FILTER_STOP
	field.get_node("Return").hide()
	field.sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
	field.sheet.process_mode=Node.PROCESS_MODE_DISABLED
	var veil=TextureRect.new()
	veil.texture=board.bloom
	veil.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.add_child(veil)
	var step=func(t):
		var w=smoothstep(.04,.96,t) if not board.low else 0.
		var scale165=1.+1.37*w
		var aim=center.lerp(Vector2(640,360),w)
		var delta165=aim-center*scale165
		board.position=delta165
		board.scale=Vector2.ONE*scale165
		base.position=delta165-Vector2(640,360)*scale165
		base.scale=board.scale
		field.sheet.modulate.a=1.-smoothstep(0.,.28,t)
		board.depart=smoothstep(.04,.32,t)
		board.queue_redraw()
		var r=50.+w*w*545.
		veil.position=aim-Vector2.ONE*r
		veil.size=Vector2.ONE*r*2.
		veil.modulate=Color(1.,.68,.22,0. if board.low else .30*pow(maxf(0.,sin(PI*t)),3.))
		shield.color=Color(.02,.05,.08,smoothstep(.79,.995,t))
	step.call(0.)
	await page.create_tween().tween_method(step,0.,1.,.16 if board.low else .98).finished
	if closed:return
	field.hide()
	base.hide()
	veil.hide()
	shield.hide()
	layer162=next
	busy=false
	if next=="existing":
		layer162=""
		begin_gate(true)
		return
	Founders.overlay(self,next,index)


func library():
	book_page=true
	V.archive(self)
func read_chapter(n:int):
	archive=true
	book_page=false
	app.dawn158.silence()
	clear_page()
	var w=page.size.x
	var y=page.size.y*.5
	image(page,"base.webp",Rect2(Vector2.ZERO,page.size))
	rect(page,Rect2(Vector2.ZERO,page.size),Color("041821dc"))
	button(page,"Return","목록으로",Rect2(w-163,36,132,58),library)
	text_at(page,"제1막 문명의 새벽   ·   제%d장"%n,Rect2(0,y-254,w,46),26,GOLD)
	text_at(page,Dawn.TITLES[n-1],Rect2(0,y-196,w,85),64,IVORY,true)
	text_at(page,Dawn.LOCATIONS[n-1]+"   /   관련 유물   "+Dawn.RELICS[n-1],Rect2(0,y-100,w,50),24)
	var wins=app.model.state.get("hunt_ch1_completed",{})
	for k in 3:
		var id=["mid","boss","end"][k]+str(n)
		var unlocked=Dawn.seen(app.model,id) or wins.get("ch%d-%02d"%[n,5 if k==0 else 10],false)
		var label=["중간 보스 예고","최종 보스 예고","맺음말"][k]
		var b=button(page,id,label if unlocked else label+"  ·  잠김",Rect2(w*.5-220,y+k*76,440,62),revisit.bind(Dawn.endings(n) if k==2 else [id]),unlocked)
		b.disabled=not unlocked

func revisit(ids):
	sequence=ids.duplicate()
	play(4)

func atlas(i):
	book_page=false
	V.show(self,i)
	if not country_pick and not choosing and app.screen=="play" and not return_to_cards:
		button(page,"Cards","시대 목록",Rect2(1037,616,190,57),cards,false,22)

var movie_id=-1
func begin_gate(fresh):
	if is_instance_valid(film_panel):return
	sequence=["title_gate"] if Dawn.seen(app.model,"bronze_intro161") else ["gojoseon","title_gate"]
	play(4,fresh)

func play(index,fresh=false):
	if index==3:
		begin_gate(fresh)
		return
	if closed or is_instance_valid(film_panel) or index<0 or index>4:return
	failed=false
	if index<3:
		story(index)
		return
	live=fresh
	if index==4 and not sequence.is_empty() and sequence.front()=="first_home":
		sequence.pop_front()
		story(4)
		return
	movie_id=index
	app.dawn158.silence()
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
	clip=sequence.pop_front() if index==4 else ""
	var file=Dawn.DIR+clip if index==4 else DIR+["01_jeongok","02_dongsam","03_amsa"][index]
	var snd=file+("_mix.ogg" if index==4 else "_sfx.ogg")
	if clip=="title_gate":
		file=DIR+"gate"
		snd=file+".ogg"
	if ResourceLoader.exists(snd):stem.stream=load(snd)
	if ResourceLoader.exists(file+".ogv"):film.stream=load(file+".ogv")
	controls()
	fit_movie()
	paused=false
	loading=0.
	if film.stream:
		film.finished.connect(finish.bind(true))
		film.play()
		if stem.stream:stem.play()
	else:
		failed=true
		finish.call_deferred()

func story(index):
	failed=false
	movie_id=index
	app.dawn158.silence()
	if is_instance_valid(page):
		page.hide()
		page.process_mode=Node.PROCESS_MODE_DISABLED
	film_panel=ColorRect.new()
	film_panel.color=Color("041822")
	root.add_child(film_panel)
	film_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper=INK.new()
	stem=AudioStreamPlayer.new()
	stem.bus=&"SFX"
	film_panel.add_child(stem)
	if index==3:
		INK.backdrop(film_panel,1,3,root.size)
		paper.build(film_panel,index)
	elif not paper.create_spread(film_panel,index,app.reduced_ui_motion()):
		paper.free()
		paper=null
		failed=true
		finish.call_deferred()
		return
	controls()
	loading=0.
	fit_movie()
	if index==4:
		stem.stream=preload("res://assets/audio/d0004-approved/river-flow.wav")
		stem.bus=&"Environment"
		stem.volume_db=-24.
		birds=AudioStreamPlayer.new()
		birds.stream=preload("res://assets/audio/d0004-approved/bird-calls.wav")
		birds.bus=&"Environment"
		birds.volume_db=-15.
		film_panel.add_child(birds)
		birds.play()
	else:
		var file=Dawn.DIR+"gojoseon_mix.ogg" if index==3 else DIR+["01_jeongok","02_dongsam","03_amsa"][index]+"_sfx.ogg"
		if not ResourceLoader.exists(file):
			failed=true
			finish.call_deferred()
			return
		stem.stream=load(file)
	stem.play()

func fit_movie():
	var sz=root.size
	var safe=Vector2(app.safe)
	var bounds=Rect2(safe,sz-2.*safe)
	if is_instance_valid(paper):
		var fac=maxf(.01,minf(bounds.size.x/1280.,bounds.size.y/720.))
		paper.scale=Vector2.ONE*fac
		paper.position=(sz-paper.size*fac)*.5
		var bg=paper.surface if paper.surface!=null else film_panel.get_child(1)
		bg.size=sz
		if paper.surface!=null:bg.material.set_shader_parameter("logical_size",sz/fac)
		else:bg.material.set_shader_parameter("aspect",sz.aspect())
		Transport.arrange(pause_button,skip_button,Rect2(paper.position,paper.size*fac),false)
		return
	if not is_instance_valid(film):return
	film.size=Vector2(16,9)*minf(sz.x/16.,sz.y/9.)
	film.position=(sz-film.size)*.5
	Transport.arrange(pause_button,skip_button,bounds.intersection(Rect2(film.position,film.size)),clip.begins_with("end"))

func pause_movie():
	paused=not paused
	pause_button.set_paused(paused)
	skip_button.set_paused(paused)
	if is_instance_valid(film):film.paused=paused
	if is_instance_valid(birds):birds.stream_paused=paused
	stem.stream_paused=paused

func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(film_panel) and not paused:
		pause_movie()

func _process(delta):
	if closed or not is_instance_valid(film_panel):return
	if not app.application_active and not paused:pause_movie()
	if not paused:
		if is_instance_valid(paper):
			loading+=delta
			if stem.playing and loading>.45 and absf(stem.get_playback_position()-loading)>.19:stem.seek(loading)
			if movie_id==4:
				var gain=smoothstep(0.,.65,loading)*(1.-smoothstep(7.35,8.4,loading))
				stem.volume_db=-6.-28.*(1.-gain)
				if is_instance_valid(birds):birds.volume_db=-13.-26.*(1.-gain)
			paper.t=loading
			paper.queue_redraw()
			if loading>=paper.duration:finish(true)
			return
		if stem.playing and loading>.45 and absf(stem.get_playback_position()-film.stream_position)>.18:
			stem.seek(film.stream_position)
		loading+=delta
		if loading>1.2 and (not film.is_playing() or (loading>4. and film.stream_position<=0.)):
			failed=true
			finish()

func finish(natural=false):
	if closed or busy or not is_instance_valid(film_panel):return
	busy=true
	stem.stop()
	if is_instance_valid(birds):birds.stop()
	birds=null
	if is_instance_valid(film):film.stop()
	film=null
	paper=null
	film_panel.hide()
	film_panel.queue_free()
	film_panel=null
	if not natural:
		clipped=true
		sequence.clear()
	if not sequence.is_empty():
		busy=false
		play(4,live)
		return
	if opening_bronze:
		opening_bronze=false
		if not failed and not Dawn.mark(app.model,"bronze_intro161"):app.toast("소개 시청 기록을 저장하지 못했어요.")
		atlas(1)
	elif sequence_mode:
		close()
	elif live:
		app.era_wave_requested=true
		if app.model.era_advance("wave"):
			app.world.refresh()
		else:
			app.era_wave_requested=false
			app.era_offered=true
			app.toast("저장하지 못했어요. 마을에서 다시 시도해 주세요.")
		close()
	elif standalone:
		var key=REGIONS[movie_id]
		var first=not app.settings.get_value("era253",key,false)
		if not failed:
			app.settings.set_value("era253",key,true)
			if app.settings.save(app.prefs_path)!=OK:
				app.settings.set_value("era253",key,false)
				first=false
			if first and is_instance_valid(app.region_selection):app.region_selection.tour.record(key)
		close()
	else:
		if movie_id<3 and not failed and app.screen=="relic_codex" and not Dawn.seen(app.model,REGIONS[movie_id]):
			if Dawn.mark(app.model,REGIONS[movie_id]) and book_page:library()
		page.process_mode=Node.PROCESS_MODE_INHERIT
		page.show()
	busy=false

func back():
	if layer162=="joined":proceed162();return
	if layer162!="":dismiss162();return
	focused162=false
	if is_instance_valid(film_panel):finish()
	elif archive and not book_page:library()
	elif book_page:
		if book_only:close()
		else:atlas(0)
	elif gallery:close()
	elif return_to_cards:cards()
	elif app.screen=="chapter":close()
	else:close()

func close():
	if closed:return
	closed=true
	if choosing and app.model.era_phase()=="cards" and not app.model.state.get("era_deferred158",false):
		var hold=app.model.state.duplicate(true)
		hold.era_deferred158=true
		if not app.model.commit(hold):app.toast("개막 대기를 저장하지 못했어요.")
	app.era_view=null
	app.modal=previous_modal
	app.dawn158.silence()
	app.sync_audio()
	queue_free()
	returned.emit()
