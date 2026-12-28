extends CanvasLayer

const Opening303=preload("res://scripts/chapter_record_playback.gd")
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
var card_voice:AudioStreamPlayer
const Bar303=preload("res://scripts/story_bar303.gd")
const CARD_LINES=[preload("res://assets/dawn158/card303_0.ogg"),preload("res://assets/dawn158/card303_1.ogg")]
var bar303
var held303=false
var guard303=0
var total303=0.
var line303=-1
var auto_paused303=false
var rate303=1.
var prompt303=false

func reading303() -> bool:
	return is_instance_valid(bar303) and bar303.pending_cut>=0.

func freeze303(active):
	prompt303=active
	if bar303 and bar303.pending_cut>=0.:return
	if active and not paused:
		pause_movie()
		tap303.show_play=false
	elif not active and paused and not tap303.show_play:pause_movie()

func change_speed303(speed):
	rate303=speed
	if is_instance_valid(film):film.speed_scale=speed
	for audio in [stem,birds,card_voice]:
		if is_instance_valid(audio):audio.pitch_scale=speed

var tap303
func tap_movie():
	if closed or busy or held303 or not app.application_active or auto_paused303:return
	if bar303 and bar303.pointer!=-1:return
	if reading303():
		if prompt303:return
		# Keep the completed caption silent when the user pauses during the reading interval.
		if tap303.show_play:jump303(bar303.pending_cut/total303)
		else:tap303.show_play=true
		return
	pause_movie()


func controls():
	rate303=1.
	prompt303=false
	tap303=preload("res://scripts/film_tap.gd").new()
	film_panel.add_child(tap303)
	tap303.pressed.connect(tap_movie)
	tap303.offset_bottom=-100.

	paused=false
	auto_paused303=false
	held303=false
	line303=-1
	guard303=Time.get_ticks_msec()+240
	if (is_instance_valid(paper) and movie_id!=3) or (not is_instance_valid(paper) and clip in ["gojoseon","origin303","end1","end2","end3","end4"]):
		if is_instance_valid(paper):total303=paper.duration
		elif clip=="origin303":total303=Opening303.chapter_timeline(1).picture_duration
		elif clip=="gojoseon":total303=50.
		else:total303=[21.,40.5,38.,48.75][int(clip.right(1))-1]
		bar303=Bar303.new()
		bar303.setup(film_panel,app.reduced_ui_motion(),advance303,archive and not live and not sequence_mode and not standalone)
		bar303.refit_requested.connect(fit_movie)
		bar303.seek_to.connect(seek303)
		bar303.speed_changed.connect(change_speed303)
		bar303.add_skip(app,finish.bind(false),freeze303,"해동도감에서 다시 볼 수 있습니다." if movie_id==4 else "해동여지도에서 다시 볼 수 있습니다.")
		return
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
var country_pick=false
var country_index=-1
signal country_selected(index:int)
func preview_pick(index):
	if not country_pick or index not in [0,1,2]:return
	country_index=index
	preload("res://scripts/founders162.gd").field(self)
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
	elif mode=="history":
		sequence_mode=true
		play(index)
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
	elif mode in ["cards","gallery"]:
		cards()
	else:
		atlas(index if index>=0 else current)

func layout():
	if root.size.x<96. or root.size.y<96.:return
	if is_instance_valid(film_panel):fit_movie()
	if not is_instance_valid(page):return
	var box=Vector2(1280,720)
	var field=page.get_node_or_null("AtlasBase")
	var safe=preload("res://atlas263/atlas.gd").inset_for(root.size) if field else Vector2(app.safe).min(root.size*.18)
	var scale_factor=minf((root.size.x-2*safe.x)/box.x,(root.size.y-2*safe.y)/box.y)
	page.scale=Vector2.ONE*scale_factor
	page.position=(root.size-box*scale_factor)*.5
	if field:
		field.position=-page.position/scale_factor
		field.fit_view(root.size,scale_factor,safe)
		field.place_buttons(page)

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
		atlas(i),choosing)
	var exit=DemoButton.new()
	exit.name="Back"
	exit.accessibility_name="닫기"
	exit.flat=true
	exit.position=Vector2(page.size.x-app.safe.x-92,maxf(app.safe.y,reel.header-38))
	exit.size=Vector2(76,76)
	page.add_child(exit)
	preload("res://scripts/story_medal.gd").attach(exit,false)
	exit.enable_art_feedback()
	exit.pressed.connect(close)
var founder_cache={}
var focused162=false
var layer162=""
func atlas_selection(index,key):
	var old=page.get_node_or_null("Court165")
	if old:
		old.name="ClosingCourt"
		old.process_mode=Node.PROCESS_MODE_DISABLED
		for control in old.find_children("*","Control",true,false):
			control.mouse_filter=Control.MOUSE_FILTER_IGNORE
		if app.reduced_ui_motion():old.queue_free()
		else:
			var tween=old.create_tween()
			tween.tween_property(old,"modulate:a",0.,.19)
			tween.tween_callback(old.queue_free)
	focused162=false
	country_index=-1
	if key=="" or index!=page.get_node("AtlasBase").external_era:return
	if index==1 and key=="asadal":pick162(0)
	elif index==2 and country_pick and app.test_mode:
		var j=["goguryeo","baekje","silla"].find(key)
		if j>=0:pick162(j+1)

func pick162(j):
	if intent or closed or layer162!="" or busy:return
	if country_pick and j>0:preview_pick(j-1)
	elif choosing and viewed==1 and j==0:
		focused162=true
		preload("res://scripts/founders162.gd").field(self)
func confirm162():
	if layer162!="" or intent or closed:return
	if country_pick and country_index in [0,1,2] and app.test_mode:
		land165(false)
	elif focused162 and viewed==1 and choosing:confirm_country()
func confirm_country():
	if busy or not focused162 or not choosing or intent or closed or viewed!=1 or not app.model.era_ready():return
	if not app.packs.ready_for(app.packs.GOJOSEON):
		app.packs.ask(app.packs.GOJOSEON,confirm_country)
		return
	intent=true
	if not app.model.era_advance("intro"):
		intent=false
		app.toast("개막 기록을 저장하지 못했어요.")
		return
	land165(true)
# Move the map and the anchored landmark together. The outer safe-area layout stays independent.
func land165(start_era:bool):
	if busy or closed:return
	busy=true
	layer162="travel"
	var field=page.get_node("Court165")
	var board=field.court
	var row=board.INFO.sites[board.era][board.selected]
	var shield=rect(page,Rect2(-3000,-3000,7280,6720),Color(0,0,0,0))
	shield.mouse_filter=Control.MOUSE_FILTER_STOP
	var from=board.camera
	var dest=Vector3(board.project_x(row[2]),row[3],2.65)
	var step=func(t):
		var w=smoothstep(.04,.96,t) if not board.reduced_motion else 0.
		board.set_camera(from.lerp(dest,w))
		field.sheet.modulate.a=1.-smoothstep(0.,.28,t)
		shield.color=Color(.02,.05,.08,smoothstep(.79,.995,t))
	step.call(0.)
	await page.create_tween().tween_method(step,0.,1.,.16 if board.reduced_motion else .98).finished
	if closed:return
	field.hide()
	board.hide()
	shield.hide()
	layer162=""
	busy=false
	if start_era:begin_gate(true)
	else:atlas(viewed)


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
	var id="end"+str(n)
	var unlocked=Dawn.seen(app.model,id) or wins.get("ch%d-10"%n,false)
	var label="맺음말"
	var b=button(page,id,label if unlocked else label+"  ·  잠김",Rect2(w*.5-220,y,440,62),revisit.bind(Dawn.endings(n)),unlocked)
	b.disabled=not unlocked

func revisit(ids):
	if ids and ids[0]=="gojoseon" and not app.packs.ready_for(app.packs.GOJOSEON):
		app.packs.ask(app.packs.GOJOSEON,revisit.bind(ids))
		return
	if ids and str(ids[0]).begins_with("end"):
		var number=int(str(ids[0]).right(1))
		if not app.packs.ready_for(number):
			app.packs.ask(number,revisit.bind(ids))
			return
	archive=true
	sequence=ids.duplicate()
	play(4)

func atlas(i):
	book_page=false
	focused162=false
	country_index=-1
	V.show(self,i)
	if not country_pick and not choosing and app.screen=="play" and not return_to_cards:
		button(page,"Cards","시대 목록",Rect2(666,25,165,54),cards,false,22)

var movie_id=-1
func begin_gate(fresh):
	if is_instance_valid(film_panel):return
	sequence=["gojoseon"]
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
	clip=sequence.pop_front()
	var file=Dawn.DIR+clip+".ogv"
	var snd=Dawn.DIR+clip+"_mix.ogg"
	if clip=="origin303":
		file=Opening303.video_path(1)
		snd=Opening303.chapter_mix_path(1)
	if clip=="gojoseon":
		file=app.packs.extra_path(app.packs.GOJOSEON,"gojoseon.ogv")
		snd=app.packs.extra_path(app.packs.GOJOSEON,"gojoseon_mix.ogg")
	if clip.begins_with("end") and clip!="end1":
		var chapter=int(clip.right(1))
		file=Opening303.video_path(chapter,true)
		snd=Opening303.chapter_mix_path(chapter,true)
	stem.stream=app.packs.audio(snd)
	film.stream=app.packs.video(file)
	controls()
	fit_movie()
	paused=false
	loading=0.
	if film.stream:
		if bar303:film.finished.connect(hold303)
		else:film.finished.connect(finish.bind(true))
		film.play()
		if stem.stream:stem.play()
	else:
		failed=true
		finish.call_deferred()

func story(index):
	if index==3:
		begin_gate(false)
		return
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
		card_voice=AudioStreamPlayer.new()
		card_voice.bus=&"SFX"
		card_voice.stream=CARD_LINES[0]
		film_panel.add_child(card_voice)
	else:
		var file=DIR+["01_jeongok","02_dongsam","03_amsa"][index]+"_sfx.ogg"
		if not ResourceLoader.exists(file):
			failed=true
			finish.call_deferred()
			return
		stem.stream=load(file)
	stem.play()

func fit_movie():
	var sz=root.size
	var bounds=Bar303.screen_bounds(sz)
	if is_instance_valid(paper):
		var fac=maxf(.01,minf(bounds.size.x/1280.,bounds.size.y/720.))
		paper.scale=Vector2.ONE*fac
		paper.position=(sz-paper.size*fac)*.5
		var bg=paper.surface if paper.surface!=null else film_panel.get_child(1)
		bg.size=sz
		if paper.surface!=null:bg.material.set_shader_parameter("logical_size",sz/fac)
		else:bg.material.set_shader_parameter("aspect",sz.aspect())
		if bar303:
			bar303.fit(bounds)
			tap303.reserve_footer(bar303)
			paper.title_anchor=(bar303.caption_line-paper.position)/fac
			paper.caption_baseline=(bar303.caption_bottom()-paper.position.y)/fac
			paper.queue_redraw()
		else:Transport.arrange(pause_button,skip_button,Rect2(paper.position,paper.size*fac),false)
		return
	if not is_instance_valid(film):return
	var frame=Bar303.picture_rect(sz,Vector2(1280,720),clip in ["origin303","end1","end2","end3","end4"])
	film.size=frame.size
	film.position=frame.position
	if bar303:
		bar303.fit(bounds)
		tap303.reserve_footer(bar303)
	else:Transport.arrange(pause_button,skip_button,bounds.intersection(Rect2(film.position,film.size)),clip.begins_with("end"))

func sync_card303():
	var i=1 if loading>=9. else 0
	var at=loading-[3.24,9.][i]
	if i!=line303:
		card_voice.stop()
		card_voice.stream=CARD_LINES[i]
		line303=i
	if at<0. or at>=card_voice.stream.get_length():
		card_voice.stop()
	elif not card_voice.playing or absf(card_voice.get_playback_position()-at)>.19:
		card_voice.play(at)

func advance303():
	if not bar303 or prompt303 or not app.application_active:return
	if Time.get_ticks_msec()<guard303 and not reading303():return
	if held303:finish(true);return
	var points=[]
	if is_instance_valid(paper):
		if movie_id==4:points=[3.1,5.4,8.9,11.2,13.7]
		else:
			for cue in INK.CUES[movie_id].slice(1):points.append(cue[0])
	elif clip=="gojoseon":points=[1.,7.125,13.,17.875,24.875,31.292,35.958,41.125,44.792]
	elif clip=="origin303":points=Bar303.OPENINGS[1]
	elif clip.begins_with("end"):points=Bar303.ENDINGS[int(clip.right(1))]
	var pos:float=loading if is_instance_valid(paper) else film.stream_position
	guard303=Time.get_ticks_msec()+200
	if bar303.pending_cut>=0.:
		var next:float=bar303.pending_cut
		if next>=total303:finish(true)
		else:jump303(next/total303)
		return
	var cut=Bar303.next_cut(points,pos)
	bar303.pending_cut=total303 if cut<0. else cut
	var complete:float=-1.
	if is_instance_valid(paper) and movie_id<3:
		for cue in INK.CUES[movie_id]:
			if cue[0]<bar303.pending_cut:
				complete=cue[1]-.22
	paused=true
	tap303.show_play=false
	loading=Bar303.read_frame(pos,bar303.pending_cut,complete)
	for audio in [stem,birds,card_voice]:
		if is_instance_valid(audio):audio.stream_paused=true
	if is_instance_valid(paper):
		paper.t=loading
		paper.queue_redraw()
	else:
		film.paused=true
		film.stream_position=loading
	bar303.update_time(loading/total303,0.)
	if cut<0.:bar303.skip_button.hide()

func hold303():
	if held303 or not bar303:return
	bar303.cancel_hold()
	held303=true
	bar303.skip_button.hide()
	tap303.show_play=false
	guard303=Time.get_ticks_msec()+300
	loading=total303
	stem.stop()
	if is_instance_valid(card_voice):card_voice.stop()
	if is_instance_valid(birds):birds.stop()
	if is_instance_valid(paper):
		paper.t=loading
		paper.queue_redraw()
	elif is_instance_valid(film) and film.is_playing():
		if film.stream_position<total303-.12:film.stream_position=total303-.08
		film.paused=true
	bar303.update_time(1.,0.)

func seek303(value):
	if not bar303 or not archive or live or sequence_mode or standalone or (paused and bar303.pending_cut<0.) or not app.application_active:return
	jump303(value)

func jump303(value):
	if bar303.pending_cut>=0.:
		bar303.pending_cut=-1.
		tap303.show_play=false
		paused=false
		for audio in [stem,birds,card_voice]:
			if is_instance_valid(audio):audio.stream_paused=false
	if value>=1.:
		hold303()
		return
	held303=false
	bar303.skip_button.show()
	loading=value*total303
	if is_instance_valid(paper):
		paper.t=loading
		paper.queue_redraw()
		if is_instance_valid(birds):
			birds.play(loading)
			sync_card303()
	else:
		if not film.is_playing():film.play()
		film.stream_position=loading
		film.paused=false
	if stem.stream:stem.play(loading)
	bar303.update_time(value,0.)
	if paused:
		if is_instance_valid(film):film.paused=true
		for audio in [stem,birds,card_voice]:
			if is_instance_valid(audio):audio.stream_paused=true

func pause_movie():
	paused=not paused
	if is_instance_valid(tap303):tap303.show_play=paused
	if not bar303:
		pause_button.set_paused(paused)
		skip_button.set_paused(paused)
	if bar303:bar303.cancel_hold()
	if is_instance_valid(film):film.paused=paused or held303
	if is_instance_valid(birds):birds.stream_paused=paused
	if is_instance_valid(card_voice):card_voice.stream_paused=paused
	stem.stream_paused=paused

func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(film_panel) and not paused:
		auto_paused303=bar303!=null
		pause_movie()

func _process(delta):
	if closed or not is_instance_valid(film_panel):return
	if not app.application_active and not paused:
		auto_paused303=bar303!=null
		pause_movie()
	elif auto_paused303 and app.application_active:
		auto_paused303=false
		if paused:pause_movie()
	if bar303:
		if paused:
			if app.application_active and not prompt303 and bar303.read_elapsed(delta,tap303):
				jump303(bar303.pending_cut/total303)
			return
		if not held303 and is_instance_valid(film) and film.stream_position>=total303-.042:hold303()
		if bar303.pointer==-1:
			var pos=loading if is_instance_valid(paper) or held303 else film.stream_position
			bar303.update_time(pos/total303,delta)
		if held303:return
	if not paused:
		if is_instance_valid(paper):
			loading+=delta*rate303
			if stem.playing and loading>.45 and absf(stem.get_playback_position()-loading)>.19:stem.seek(loading)
			if movie_id==4:
				sync_card303()
				var gain=smoothstep(0.,.65,loading)*(1.-smoothstep(16.6,18.,loading))
				stem.volume_db=-6.-28.*(1.-gain)
				if is_instance_valid(birds):birds.volume_db=-13.-26.*(1.-gain)
			paper.t=loading
			paper.queue_redraw()
			if loading>=paper.duration:
				if bar303:hold303()
				else:finish(true)
			return
		if stem.playing and loading>.45 and absf(stem.get_playback_position()-film.stream_position)>.18:
			stem.seek(film.stream_position)
		loading+=delta*rate303
		if loading>1.2 and (not film.is_playing() or (loading>4. and film.stream_position<=0.)):
			failed=true
			finish()

func finish(natural=false):
	if closed or busy or not is_instance_valid(film_panel):return
	busy=true
	bar303=null
	stem.stop()
	if is_instance_valid(birds):birds.stop()
	birds=null
	if is_instance_valid(card_voice):card_voice.stop()
	card_voice=null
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
	if sequence_mode:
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
		if not failed and first:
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
	if layer162!="":return
	focused162=false
	if is_instance_valid(film_panel) and bar303:
		if held303 or bar303.pending_cut>=total303:advance303()
		elif prompt303:bar303.answer(false)
		else:bar303.ask_skip()
	elif is_instance_valid(film_panel):finish()
	elif archive and not book_page:library()
	elif book_page:
		if book_only:close()
		else:atlas(viewed)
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
