extends Control
## Visual review only. No stage selection, unlocks, rewards or save writes.
signal dismissed
signal rules_requested

const DIR := "res://assets/ui/forest-selection-preview/"
const UI := "res://assets/ui/d0097/"
# Index 0 belongs to the playable meadow. The act list bounds navigation.
const CHAPTERS := ["초원", "숲길", "반구대 물가", "바위산"]
const BACKGROUNDS := ["", "forest.webp", "Ch03-Bangudae.webp", "Ch04-RockyMountain.webp"]
var chapter := 1
var forest_unlocked := false
var whale := TextureRect.new()
var landscape := TextureRect.new()
var wind := ShaderMaterial.new()
var boss: Control
const BOSS_LAND := 63./30.
var wolf: Array[Texture2D] = []
const INFO := preload(DIR+"information.webp")
const FONT := preload("res://assets/ui/hunt-selection-01-final/NotoSerifKR-Black.ttf")
# Center of each airborne sprite relative to the hill, sampled from the Blender camera.
const FLIGHT := [Vector2(601,202),Vector2(549,192),Vector2(499,185),Vector2(452,179),Vector2(407,174),Vector2(366,171),Vector2(324,170),Vector2(287,172),Vector2(253,173),Vector2(220,178),Vector2(191,184),Vector2(165,190),Vector2(141,200),Vector2(122,210),Vector2(107,224),Vector2(90,240),Vector2(75,259),Vector2(62,286),Vector2(51,310),Vector2(38,326)]
const STONES := ["next_01","locked_02","locked_03","locked_04","boss_mid_05","locked_06","locked_07","locked_08","locked_09","boss_final_10"]
const LAND := 71.0/30.0
var notice_time := 0.0
var elapsed := 0.0
var frame := -1
var rocks: Array[AtlasTexture] = []
const Meadow := preload("res://scripts/hunt_stage_selection.gd")
var shadow := GradientTexture2D.new()
var panel := TextureRect.new()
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
	panel.texture = INFO
	panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reveal.shader = preload("res://assets/ui/ch01-hill/info-reveal.gdshader")
	reveal.set_shader_parameter("straight_alpha",true)
	panel.material = reveal
	add_child(panel)
	resized.connect(_layout_panel)
	_show_chapter(1)

func _layout_panel() -> void:
	if landscape.texture:
		landscape.size = landscape.texture.get_size()*_scale()
		landscape.position = (size-landscape.size)*.5
	var unit := _scale()
	panel.size = Vector2(382,161)*unit
	panel.position = size*.5-Vector2(191,360-_panel_bottom()+161)*unit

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
	chapter = index
	whale.visible = chapter == 3
	notice_time = 0.0
	landscape.texture = load(DIR+BACKGROUNDS[index])
	wind.set_shader_parameter("chapter",index)
	wolf.clear()
	if boss:
		remove_child(boss)
		boss.queue_free()
		boss=null
	if index == 1:
		for n in 4: wolf.append(load(DIR+"wolf%d.webp"%n))
	else:
		boss=preload("res://scripts/chapter_boss_arrival.gd").new()
		boss.configure(index==3)
		add_child(boss)
		boss.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	elapsed = 0.0
	frame = -1
	info_hidden = false
	opacity = 1.
	panel.visible = chapter == 1
	reveal.set_shader_parameter("reveal",opacity)
	_layout_panel()
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	if notice_time > 0:
		notice_time = maxf(0.0,notice_time-delta)
		queue_redraw()
	elapsed += delta
	if chapter != 1:
		var tick := floori(elapsed*30.)
		if frame != tick and boss:
			boss.clock=tick
			boss.queue_redraw()
		if frame != tick:
			frame = tick
			queue_redraw()
		return
	var target := 0. if info_hidden else 1.
	if opacity != target:
		opacity = move_toward(opacity,target,delta/Meadow.INFO_FADE_SECONDS)
		queue_redraw()
		panel.visible = opacity>0.
		reveal.set_shader_parameter("reveal",opacity)
	var next := int(elapsed*30.0)-17 if elapsed < LAND else 54+floori((elapsed-LAND)*15.0+0.000001)%150
	if next != frame:
		frame = next
		queue_redraw()

func _scale() -> float:
	return minf(size.y/720.0,size.x/954.0)

func _gui_input(event: InputEvent) -> void:
	var mouse: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	if not mouse and not event is InputEventScreenTouch: return
	accept_event()
	if not event.pressed or event.device == InputEvent.DEVICE_ID_EMULATION: return
	if boss and elapsed < BOSS_LAND:
		elapsed=BOSS_LAND
		boss.clock=63
		boss.queue_redraw()
		return
	if not boss and elapsed < LAND:
		elapsed = LAND
		frame = 54
		queue_redraw()
		return
	var point: Vector2 = (event.position-size*.5)/_scale()+Vector2(0,360)
	var edge := minf(950,size.x*.5/_scale())
	if chapter == 1 and _eye(edge).has_point(point):
		info_hidden = not info_hidden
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
	elif (point.y > 442 and point.y < 556) or (point.y > 580 and absf(point.x)<230):
		notice_time = .65
		set_process(true)
		queue_redraw()

func _status() -> String:
	if chapter == 1:
		return "2-1 해금 · 전투 준비 중" if forest_unlocked else "1-10 클리어 후 2-1 해금"
	return "전장 미리보기 · 전투 준비 중"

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
	if chapter == 1: _forest_air()
	else: _hillside()
	if chapter == 1 and frame >= 0:
		var at := Vector2(352,326)
		if frame < FLIGHT.size():
			at = FLIGHT[frame]
			at.x += 352-(780-minf(edge,780))*pow(maxf(0,17-frame)/17.,2)
		var impact := (elapsed-1.2)/.52
		if impact>0. and impact<1.:
			for i in 11:
				var dust := Vector2(342.+(i-5)*(7.+impact*13.),406.-impact*(7.+(i%4)*5.))
				draw_circle(dust,(3.+i%3)*(1.+impact),Color(.96,.84,.54,.34*sin(PI*impact)),true,-1,true)
		var source := Rect2(frame%8*256, (frame%56>>3)*224,256,224)
		draw_texture_rect_region(wolf[frame/56],Rect2(at-Vector2(128,112),source.size),source)
	var cream := Color("fff0d7")
	draw_texture_rect(preload("res://assets/ui/combat-stone-00119/back.png"),Rect2(-edge+26,30,55,55),false)
	draw_texture_rect(preload("res://assets/ui/hunt-selection-00120/rules_stone_plate.png"),Rect2(edge-134,37,108,38),false)
	_text("규칙",edge-80,56,18,cream)
	_shade(Vector2(0,56),Vector2(546,116))
	_text("제%d장 %s"%[chapter+1,CHAPTERS[chapter]],0,53,32,cream)
	_text("<",-160,53,23,cream)
	if chapter+1 < CHAPTERS.size(): _text(">",160,53,23,cream)
	draw_line(Vector2(-206,87),Vector2(206,87),Color("dbc679"),1)
	if chapter == 1:
		draw_texture_rect(Meadow.EYE_CLOSED if info_hidden else Meadow.EYE_OPEN,_eye(edge).grow_individual(-9,-12,-9,-12),false)
	var unit := _stone_unit()
	var x := -(.5*float(Meadow.STONE_WIDTHS.reduce(func(a,b):return a+b))+4.5*Meadow.STONE_GAP)*unit
	var tint := cream.lerp(Color("ffc342"),sin(PI*notice_time/.65))
	tint.a = maxf(opacity,clampf(notice_time*6.,0.,1.))
	var line := _panel_bottom()+21.
	draw_texture_rect(shadow,Rect2(-196,line-23,392,46),false,Color(1,1,1,tint.a))
	_text(_status(),0,line,18,tint,4)
	for j in 10:
		var boss := j==4 or j==9
		var width:float = Meadow.STONE_WIDTHS[j]*unit
		var height := width*rocks[j].get_height()/rocks[j].get_width()
		var rect := Rect2(x,534.-height,width,height)
		var cx := rect.get_center().x
		x += width+Meadow.STONE_GAP*unit
		_shade(Vector2(cx,534),Vector2(width*1.32,width*.22))
		draw_texture_rect(rocks[j],rect,false,Color(.6,.6,.6) if j==0 and (chapter!=1 or not forest_unlocked) else Color.WHITE)
		if j==0 and chapter==1 and forest_unlocked:
			draw_texture_rect(sparrow,Rect2(cx-20,rect.position.y-24,35,25),false)
		else:
			draw_texture_rect(padlock,Rect2(cx-7,rect.position.y-11,14,19),false)
		_text(str(j+1),cx,rect.get_center().y-2,roundi((29 if boss else 37)*unit),Color("dfc8a9") if boss else Color("241e19"),3 if boss else 0)
		if boss: _text("중간 보스" if j==4 else "최종 보스",cx,525,12,cream)
	_shade(Vector2(-120,655),Vector2(213,26))
	_shade(Vector2(104,655),Vector2(245,26))
	draw_texture_rect(preload(UI+"buttons/auto_disabled.png"),Rect2(-214,589,189,69),false)
	draw_texture_rect(preload(UI+"buttons/prep_disabled.png"),Rect2(-4,589,219,69),false)
