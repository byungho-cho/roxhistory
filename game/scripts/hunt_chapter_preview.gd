extends Control
const Luxe=preload("res://scripts/hunt_jewels.gd")
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
var selected:=1
var progress_slot:=0
var stones: Array[Rect2]=[]
var wins:Dictionary={}
func _choose(slot:int)->void:
	var app=get_parent().app
	var n:=chapter*10+slot
	if n>Catalog.ALL_KEYS.size() or not app.hunt_stage_is_unlocked(Catalog.route_id(n)):
		_locked(slot)
		return
	notice_time=0.
	selected=slot
	app.hunt_stage=Catalog.route_id(n)
	app.hunt_prey_id=app._hunt_lead_species(app.hunt_stage)
	app.warm_hunt_resources(app.hunt_stage)
	_refresh_info()
	queue_redraw()

func _refresh_info()->void:
	panel.present(chapter*10+selected)
var replay := DemoButton.new()
var notice := ""
const NOTICE_SECONDS := 1.95
const Film := preload("res://scripts/forest_film.gd")

func _setup_replay() -> void:
	replay.name = "ChapterStoryReplay"
	replay.text = "이야기 다시보기"
	replay.accessibility_name = "이 장의 이야기 다시보기"
	replay.set_meta("prompt_still",true)
	replay.focus_mode=Control.FOCUS_NONE
	replay.add_theme_font_override("font", FONT)
	replay.add_theme_font_size_override("font_size", 20)
	replay.add_theme_color_override("font_color", Color("fff2cb"))
	replay.add_theme_color_override("font_hover_color", Color("fff5d5"))
	replay.add_theme_color_override("font_pressed_color", Color("ffe196"))
	for state in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(23)
		box.set_border_width_all(2 if state=="focus" else 1)
		box.border_color = Color("cfaf79") if state=="normal" else Color("ffe09b")
		box.bg_color = Color("0b1d30f7") if state=="normal" else Color("183552fa") if state=="hover" else Color("08121dfc")
		box.content_margin_left = 52
		box.content_margin_right = 19
		box.shadow_size = 5 if state!="pressed" else 1
		box.shadow_offset = Vector2(0,2)
		box.shadow_color = Color("040c1680")
		replay.add_theme_stylebox_override(state,box)
	replay.size = Vector2(222,46)
	replay.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	replay.draw.connect(func():
		var center := Vector2(28,23)
		var gold := Color("ffda91")
		replay.draw_circle(center,13.,Color("203a48"),true,-1,true)
		replay.draw_arc(center,11.,0.,TAU,36,gold,1.4,true)
		replay.draw_line(Vector2(47,13),Vector2(47,33),Color("c9a87994"),1.,true)
		replay.draw_line(Vector2(25,3),Vector2(197,3),Color("fff5cf30"),1.,true)
		replay.draw_colored_polygon(PackedVector2Array([center+Vector2(-3,-6),center+Vector2(6,0),center+Vector2(-3,6)]),gold)
	)
	replay.pressed.connect(_play_entry)
	add_child(replay)

func _offer_intro(index: int) -> void:
	if index>5 or not is_inside_tree() or chapter != index or not _can_view_intro():return
	var app=get_parent().app
	if not Film.offered(app.model.state, chapter+1) and not wins.get(Catalog.ALL_KEYS[chapter*10],false):
		_play_entry()
	elif index<=3:app.dawn158.select(index+1)

func _locked(_slot:int) -> void:
	return

signal dismissed
signal rules_requested

const DIR := "res://assets/ui/forest-selection-preview/"
const UI := "res://assets/ui/d0097/"
# Index 0 belongs to the playable meadow. The act list bounds navigation.
const CHAPTERS = preload("res://scripts/dawn158.gd").TITLES
const BACKGROUNDS := ["", "forest.webp", "Ch03-Bangudae.webp", "Ch04-RockyMountain.webp","Ch05.png","Ch06.png"]
var chapter := 1
var forest_unlocked := false
# The selection screen supplies access. Previewing a chapter never unlocks it.
var lakeside_unlocked := false
var mountain_unlocked := false

func _can_view_intro() -> bool:
	if chapter==5:return get_parent().app.hunt_stage_is_unlocked(151)
	if chapter==4:return get_parent().app.hunt_stage_is_unlocked(141)
	return (chapter == 1 and forest_unlocked) or (chapter == 2 and lakeside_unlocked) or (chapter == 3 and mountain_unlocked)

var whale := TextureRect.new()
var landscape := TextureRect.new()
var wind := ShaderMaterial.new()
var hill=preload("res://beasts273/hill_animal.gd").new()
var wildlife:=preload("res://scripts/chapter_selection_audio.gd").new()
var animal=preload("res://beasts272/forest_wolf.gd").new()
const INFO := preload(DIR+"information.webp")
const FONT := preload("res://assets/fonts/DoHyeon-Regular.ttf")

const STONES := ["next_01","locked_02","locked_03","locked_04","boss_mid_05","locked_06","locked_07","locked_08","locked_09","boss_final_10"]

var notice_time := 0.0
var elapsed := 0.0
var frame := -1
var rocks: Array[AtlasTexture] = []
const Meadow := preload("res://scripts/hunt_stage_selection.gd")
var shadow := GradientTexture2D.new()
var panel := preload("res://scripts/meadow_info.gd").new()
var reveal := ShaderMaterial.new()
var info_hidden := false
var opacity := 1.0
var padlock: AtlasTexture
var sparrow: AtlasTexture

func _ink(texture: Texture2D) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(texture.get_image().get_used_rect())
	return atlas

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	for stone in STONES:
		rocks.append(_ink(load(UI+"stages/"+stone+".png")))
	padlock = _ink(preload(UI+"selector/lock_silver.png"))
	sparrow = _ink(preload(UI+"selector/sparrow_source_rgba.png"))

	landscape.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	landscape.show_behind_parent = true
	landscape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wind.shader = preload(DIR+"ambient.gdshader")
	landscape.material = wind
	add_child(landscape)
	add_child(wildlife)
	add_child(animal)
	add_child(hill)
	# Keep the painted rock fixed. Only the transparent carving bends.
	var carving := preload(DIR+"whale.png")
	wind.set_shader_parameter("carving",carving)
	whale.texture = carving
	whale.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	whale.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tail := ShaderMaterial.new()
	tail.shader = preload(DIR+"tail.gdshader")
	whale.material = tail
	landscape.add_child(whale)
	whale.anchor_left = 560./2000.
	whale.anchor_top = 200./720.
	whale.anchor_right = 820./2000.
	whale.anchor_bottom = 300./720.
	shadow.gradient = Gradient.new()
	shadow.gradient.colors = PackedColorArray([Color(.1,.06,.02,.48),Color(.12,.07,.02,0)])
	shadow.width = 192
	shadow.height = 32
	shadow.fill = GradientTexture2D.FILL_RADIAL
	shadow.fill_from = Vector2(.5,.5)
	shadow.fill_to = Vector2(1,.5)
	add_child(panel)
	panel.enable_reveal()
	_setup_replay()
	resized.connect(_layout_panel)
	_show_chapter(maxi(1,floori((get_parent().app.chapter_one_story_number(get_parent().app.hunt_stage)-1)/10.)))

func _layout_panel() -> void:
	if landscape.texture:
		# Keep the artwork covering the full viewport when HUD scaling is width-limited.
		var original:=landscape.texture.get_size()
		var cover:=maxf(size.x/original.x,size.y/original.y)
		landscape.size=original*(cover if chapter>=4 else maxf(cover,_scale()))
		landscape.position = (size-landscape.size)*.5
	var unit := _scale()
	replay.scale=Vector2.ONE*unit
	replay.position=size*.5-Vector2(replay.size.x*.5,252.)*unit
	var extent:=panel.size*.79
	panel.scale=Vector2.ONE*unit*.79
	var shift:=minf(88.,maxf(0.,size.x*.5/maxf(unit,.001)-extent.x*.5-24.))
	if chapter==5:shift=0.
	panel.position = size*.5-Vector2(extent.x*.5+shift,360-_panel_bottom()+extent.y)*unit

func _panel_bottom() -> float:
	return 534.-float(Meadow.STONE_WIDTHS[4])*_stone_unit()*rocks[4].get_height()/rocks[4].get_width()-11.-50.

func _stone_unit() -> float:
	return minf(720./Meadow.DESIGN.y,(size.x/_scale()-92.)/Meadow.DESIGN.x) if _scale()>0 else .7

func _eye(edge:float) -> Rect2:
	return Rect2(edge-212,26,69,60)

func _show_chapter(index: int) -> void:
	if index == 0:
		dismissed.emit()
		return
	if index < 0 or index >= CHAPTERS.size(): return
	if index>=BACKGROUNDS.size() or not ResourceLoader.exists(DIR+BACKGROUNDS[index]):return
	chapter = index
	animal.reset()
	if index>=4:wildlife.stop()
	else:wildlife.configure(index+1)
	landscape.material=null if index>=4 else wind
	whale.visible = chapter == 3
	notice_time = 0.0
	landscape.texture = load(DIR+BACKGROUNDS[index])
	wind.set_shader_parameter("chapter",index)

	hill.clear()
	if index == 1:
		var app=get_parent().app
		var first:bool=not app.has_meta(&"forest_wolf_272")
		animal.reset(first,get_parent().static_motion)
		app.set_meta(&"forest_wolf_272",true)
	elif index<4:
		var app=get_parent().app
		var seen:=StringName("hill_273_%d"%index)
		hill.select(index,not app.has_meta(seen),get_parent().static_motion)
		app.set_meta(seen,true)
	elapsed = 0.0
	frame = -1
	info_hidden = false
	opacity = 1.
	panel.visible = true
	wins=get_parent().app.chapter_one_story_completions()
	progress_slot=0
	for j in 10:
		var n:=chapter*10+j+1
		if n<=Catalog.ALL_KEYS.size() and get_parent().app.hunt_stage_is_unlocked(Catalog.route_id(n)) and not wins.get(Catalog.ALL_KEYS[n-1],false):
			progress_slot=j+1
			break
	var current:int=get_parent().app.chapter_one_story_number(get_parent().app.hunt_stage)
	selected=1
	if current>chapter*10 and current<=chapter*10+10:selected=current-chapter*10
	else:
		while selected<mini(10,Catalog.ALL_KEYS.size()-chapter*10) and wins.get(Catalog.ALL_KEYS[chapter*10+selected-1],false):selected+=1
	replay.visible=chapter<=5 and _can_view_intro()
	if _can_view_intro():get_parent().app.warm_hunt_resources(Catalog.route_id(chapter*10+selected))
	_refresh_info()
	panel.set_reveal(opacity)
	_layout_panel()
	set_process(true)
	queue_redraw()
	_offer_intro.call_deferred(index)

func _process(delta: float) -> void:
	var host=get_parent().app
	var active:bool=host.application_active and is_visible_in_tree() and not host.modal and not has_node("ForestFilm") and not is_instance_valid(host.era_view)
	animal.voice.stream_paused=not active
	hill.pause(not active)
	wildlife.pause(not active)
	if not active:return
	if notice_time > 0:
		notice_time = maxf(0.0,notice_time-delta)
		queue_redraw()
	elapsed += delta
	if chapter<4:wildlife.advance(elapsed)
	panel.modulate.a=1.
	if chapter>=4:
		var tick:=floori(elapsed*30.)
		if frame!=tick:
			frame=tick
			queue_redraw()
		return
	var target := 0. if info_hidden else 1.
	if opacity != target:
		opacity = move_toward(opacity,target,delta/Meadow.INFO_FADE_SECONDS)
		queue_redraw()
		panel.visible = opacity>0.
		panel.set_reveal(opacity)
	if chapter==1:animal.advance(delta)
	else:hill.step(delta)
	var full:bool=(animal.mode=="entry" or animal.impact<.7) if chapter==1 else (hill.mode!="idle" or hill.puff<.7 or hill.down<.7)
	var next:=int(elapsed*60.) if full else int(elapsed*30.)
	if frame!=next:
		frame=next
		queue_redraw()

func _scale() -> float:
	return minf(size.y/720.0,size.x/954.0)

func _input(event:InputEvent)->void:
	if not is_visible_in_tree() or event.device==InputEvent.DEVICE_ID_EMULATION:return
	if not (event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT)):return
	var key:int=event.index if event is InputEventScreenTouch else -1
	if not event.pressed:
		if animal.blocked.erase(key):get_viewport().set_input_as_handled()
		return
	if chapter>=4:return
	if (animal.mode if chapter==1 else hill.mode)!="entry":return
	var app=get_parent().app
	if app.modal or not app.application_active or app.hunt_preparing or is_instance_valid(app.era_view) or has_node("ForestFilm"):return
	animal.blocked[key]=true
	if chapter==1:animal.reset()
	else:hill.settle()
	get_viewport().set_input_as_handled()
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	var mouse: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	if not mouse and not event is InputEventScreenTouch: return
	accept_event()
	if not event.pressed or event.device == InputEvent.DEVICE_ID_EMULATION: return
	if is_instance_valid(get_parent().app.era_view) or has_node("ForestFilm") or get_parent().app.modal or get_parent().app.hunt_preparing:return
	wildlife.activity()
	var point: Vector2 = (event.position-size*.5)/_scale()+Vector2(0,360)
	var edge := minf(950,size.x*.5/_scale())
	if Rect2(-214,589,189,69).has_point(point) and (not _can_view_intro() or not get_parent().app.hunt_auto_available(Catalog.route_id(chapter*10+selected))):return
	if Rect2(-4,589,219,69).has_point(point) and not _can_view_intro():return
	for j in stones.size():
		if stones[j].has_point(point) and (chapter*10+j>=Catalog.ALL_KEYS.size() or not get_parent().app.hunt_stage_is_unlocked(Catalog.route_id(chapter*10+j+1))):return
	if chapter in [1,2,3] and point.y>=105 and point.y<485 and not (panel.visible and panel.get_global_rect().has_point(get_global_mouse_position() if mouse else get_global_transform()*event.position)):
		var on_stone:=false
		for stone in stones:
			if stone.has_point(point):on_stone=true
		if not on_stone and (animal.tap(point) if chapter==1 else hill.tap(point)):
			queue_redraw()
			return
	if _eye(edge).has_point(point):
		info_hidden = not info_hidden
		panel.visible=not info_hidden
		queue_redraw()
	elif point.y < 105:
		if point.x < -edge+105:
			dismissed.emit()
		elif absf(point.x+160)<36:
			_show_chapter(chapter-1)
		elif point.x > edge-142:
			rules_requested.emit()
		elif absf(point.x-160)<36:
			_show_chapter(chapter+1)
	elif _can_view_intro() and Rect2(-4,589,219,69).has_point(point):
		if not get_parent().app.hunt_stage_is_unlocked(Catalog.route_id(chapter*10+selected)):return
		_choose(selected)
		if chapter==5:
			_prepare_six.call_deferred(Catalog.route_id(chapter*10+selected))
		else:get_parent().app.prepare_selected_hunt()
	elif _can_view_intro() and Rect2(-214,589,189,69).has_point(point) and get_parent().app.hunt_auto_available(Catalog.route_id(chapter*10+selected)):
		_choose(selected)
		get_parent().app.open_hunt_power_settings()
	elif point.y>400 and point.y<556:
		for j in stones.size():
			if stones[j].has_point(point):
				_choose(j+1)
				return

func _status() -> String:
	if chapter==5:return get_parent().app.chapter_six_lock()
	if notice_time>0.:return notice
	return "" if _can_view_intro() else "%d-10 승리 후 열려요."%chapter

func _text(value: String, x: float, y: float, px: int, color: Color, border := 2) -> void:
	var at := Vector2(x-FONT.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5,y+(FONT.get_ascent(px)-FONT.get_descent(px))*.5)
	if border:
		draw_string(FONT,at+Vector2(0,2),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(.08,.05,.02,.9*color.a))
		draw_string_outline(FONT,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,border,Color(.12,.075,.04,color.a))
	draw_string(FONT,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _forest_air() -> void:
	# Keep drifting pollen behind the HUD. Only the forest needs continuous redraws.
	for n in 42:
		var x := fposmod(n*223.27,1560.)-780.+10.*sin(elapsed*.54+n)
		var y := fposmod(37.1*n-elapsed*7.2,360.)
		var alpha := .56*pow(sin(elapsed*.75+n),4)*sin(PI*y/360.)
		draw_circle(Vector2(x,y+110),1.1,Color(1,.96,.68,alpha),true,-1,true)
	for n in 5:
		var u := fposmod(elapsed-n*2.6,13.)/6.2
		if u>=1.: continue
		var pos := Vector2([-310,188,-584,322,-229][n]+42*sin(10*u+n)+30*u,94+352*u+7*sin(21*u))
		var v := Vector2.from_angle(n+4*u+sin(17*u))*5.7
		var side := v.orthogonal()*.4*cos(20*u)
		if side.length()<.2: continue
		draw_colored_polygon(PackedVector2Array([pos-v,pos-side,pos+v,pos+side]),Color(.88,.8,.27,.78*sin(PI*u)))

func _hillside() -> void:
	# Sun glints stay inside the water, in background coordinates.
	var lake := chapter == 2
	var center := Vector2(-127,412) if lake else Vector2(-148,468)
	for i in (30 if lake else 12):
		var phase := fposmod(elapsed*(.35+.04*(i%5))+i*.618,1.)
		var pos := center+Vector2(sin(47.*i)*(106. if lake else 33.),cos(23.*i)*(29. if lake else 12.)+phase*4.)
		var half_width := Vector2(1.+(i%8)*sin(PI*phase),0)
		var light := Color("dcfffa") if lake else Color("ffdf93")
		light.a = .7*pow(sin(PI*phase),3)
		draw_line(pos-half_width,pos+half_width,light,1.5,true)
	for i in 32:
		var t := fposmod(elapsed*.12+i*.618,1.)
		var pos := Vector2(fposmod(i*237.,1400.)-700.+54.*t,476.-t*206.+sin(i*2.+t*7.)*12.)
		draw_circle(pos,1.4,Color(1,.91,.54,.65*sin(PI*t)),true,-1,true)
	# A small flock at different depths, away from the chapter title.
	for i in 4:
		var x := fposmod(elapsed*36.+222.,2260.)-680.-i*26.
		var pos := Vector2(x,138.+14.*sin(x*.012)+[0,10,-5,19][i])
		var wing := Vector2(6.,-2.+3.*sin(elapsed*6.+i))
		var ink := Color(.11,.16,.19,.58)
		draw_line(pos,pos+wing,ink,1.65,true)
		draw_line(pos,pos+Vector2(-wing.x,wing.y),ink,1.65,true)

func _shade(at:Vector2,extent:Vector2) -> void:
	draw_texture_rect(shadow,Rect2(at-extent*.5,extent),false)

func _draw() -> void:
	var factor := _scale()
	if factor <= 0 or landscape.texture == null: return
	draw_set_transform(size*.5-Vector2(0,360)*factor,0,Vector2.ONE*factor)
	var edge := minf(950,size.x*.5/factor)
	if chapter==4:
		var x5:=minf(edge-100.,landscape.size.x*.273/factor)
		draw_set_transform(size*.5+Vector2(x5,86)*factor,0,Vector2(factor,factor*.22))
		draw_circle(Vector2.ZERO,74,Color(.15,.07,.03,.32))
		draw_set_transform(size*.5-Vector2(0,360)*factor,0,Vector2.ONE*factor)
		draw_texture_rect(preload("res://assets/ui/river5/Chief.png"),Rect2(x5-143,170,286,286),false)
		var crest:=Vector2(x5,150.)
		var nameplate:=StyleBoxFlat.new()
		nameplate.bg_color=Color("112732e6")
		nameplate.border_color=Color("c9a268")
		nameplate.set_border_width_all(1)
		nameplate.set_corner_radius_all(16)
		draw_style_box(nameplate,Rect2(crest-Vector2(79,17),Vector2(158,34)))
		_text("5-10   ·   부족장",crest.x,crest.y,17,Color("ffe3a6"),0)
	elif chapter == 1: _forest_air()
	elif chapter<4: _hillside()
	if chapter==1:animal.paint(self,minf(2000.,size.x*.5/factor))
	elif chapter in [2,3]:hill.paint(self,size.x*.5/factor)
	var cream := Color("fff0d7")
	draw_texture_rect(preload("res://assets/ui/combat-stone-00119/back.png"),Rect2(-edge+26,30,55,55),false)
	draw_texture_rect(preload("res://assets/ui/hunt-selection-00120/rules_stone_plate.png"),Rect2(edge-134,37,108,38),false)
	_text("규칙",edge-80,56,18,cream)
	_shade(Vector2(0,53),Vector2(495,93))
	var more:=chapter+1<mini(CHAPTERS.size(),BACKGROUNDS.size()) and ResourceLoader.exists(DIR+BACKGROUNDS[chapter+1])
	preload("res://boar271/chapter_header.gd").paint(self,Vector2(0,53),chapter,more)
	stones.clear()
	if chapter >= 1:
		draw_texture_rect(Meadow.EYE_CLOSED if info_hidden else Meadow.EYE_OPEN,_eye(edge).grow_individual(-9,-12,-9,-12),false)
	var unit := _stone_unit()
	var x := -(.5*float(Meadow.STONE_WIDTHS.reduce(func(a,b):return a+b))+4.5*Meadow.STONE_GAP)*unit
	var tint := cream.lerp(Color("ffda88"),smoothstep(0.,.25,notice_time))
	tint.a = smoothstep(0.,.22,notice_time) if notice_time>0. else opacity
	var line := _panel_bottom()+21.
	var message:=_status()
	if not message.is_empty() and tint.a>0.:
		var half:=FONT.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x*.5+18.
		var ink:=Color("0a1930")
		ink.a=.91*tint.a
		draw_colored_polygon(PackedVector2Array([Vector2(-half-8,line),Vector2(-half,line-16),Vector2(half,line-16),Vector2(half+8,line),Vector2(half,line+16),Vector2(-half,line+16)]),ink)
		_text(message,0,line,19,tint,0)
	# Keep future stones outside the catalogue until their battles exist.
	for j in 10:
		var boss := j==4 or j==9
		var width:float = Meadow.STONE_WIDTHS[j]*unit
		var height := (112. if j==9 else 79. if j==4 else 75.)*unit
		var rect := Rect2(x,534.-height,width,height)
		stones.append(rect.grow(4.))
		var cx := rect.get_center().x
		x += width+Meadow.STONE_GAP*unit
		_shade(Vector2(cx,534),Vector2(width*1.32,width*.22))
		var available:bool=chapter*10+j<Catalog.ALL_KEYS.size() and get_parent().app.hunt_stage_is_unlocked(Catalog.route_id(chapter*10+j+1))
		var chosen:bool=j+1==selected and _can_view_intro() and available
		draw_texture_rect(Luxe.rock(j+1,chosen,available),rect,false)
		if j+1==progress_slot and not chosen and available and _can_view_intro():
			draw_texture_rect(Luxe.rock(j+1,false,true,true),rect,false,Color(1,1,1,Luxe.pulse(elapsed,get_parent().static_motion)))
		Luxe.legend(self,rect,j+1,available)
		if chosen:
			draw_texture_rect(sparrow,Rect2(cx-20,rect.position.y-18,35,25),false)
		elif not available:
			draw_texture_rect(Luxe.lock_icon(),Rect2(cx-11,rect.position.y-14,22,22),false)
		preload("res://scripts/stage_marks.gd").paint(self,Vector2(cx,534),get_parent().app.model.state,chapter*10+j+1)
	var centers=[]
	for tile in stones:centers.append(Vector2(tile.get_center().x,534))
	if centers.size()==10:preload("res://scripts/stage_marks.gd").scope(self,centers,get_parent().app.model.state,chapter+1)
	_shade(Vector2(-120,655),Vector2(213,26))
	_shade(Vector2(104,655),Vector2(245,26))
	var auto_ok:bool=_can_view_intro() and get_parent().app.hunt_auto_available(Catalog.route_id(chapter*10+selected))
	Luxe.button(self,Rect2(-214,589,189,69),false,auto_ok)
	Luxe.button(self,Rect2(-4,589,219,69),true,_can_view_intro(),get_parent().app.hunt_retry_visible(Catalog.route_id(chapter*10+selected)))

func _play_entry()->void:
	var app = get_parent().app
	if chapter>5 or not _can_view_intro() or app.modal or app.hunt_preparing or has_node("ForestFilm"):return
	if not app.packs.ready_for(chapter+1):
		app.packs.ask(chapter+1,resume_film.bind(chapter))
		return
	replay.release_focus()
	wildlife.activity()
	var film = Film.new()
	film.name = "ForestFilm"
	film.app = app
	film.chapter_number = chapter + 1
	add_child(film)
	film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func resume_film(index):
	if is_inside_tree() and index==chapter:_play_entry()

func _prepare_six(route:int)->void:
	if not is_inside_tree() or chapter!=5:return
	var owner_app=get_parent().app
	if owner_app.screen=="hunt_select" and owner_app.hunt_stage==route and owner_app.application_active:
		owner_app.prepare_selected_hunt()
