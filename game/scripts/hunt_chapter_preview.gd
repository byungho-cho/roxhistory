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
var background: Texture2D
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

	_show_chapter(1)

func _show_chapter(index: int) -> void:
	if index == 0:
		dismissed.emit()
		return
	if index < 0 or index >= CHAPTERS.size(): return
	chapter = index
	notice_time = 0.0
	background = load(DIR+BACKGROUNDS[index])
	wolf.clear()
	if index == 1:
		for n in 4: wolf.append(load(DIR+"wolf%d.webp"%n))
	elapsed = 0.0 if index == 1 else LAND
	frame = -1
	set_process(index == 1)
	queue_redraw()

func _process(delta: float) -> void:
	if notice_time > 0:
		notice_time = maxf(0.0,notice_time-delta)
		queue_redraw()
	if chapter != 1:
		set_process(notice_time > 0)
		return
	elapsed += delta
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
	if elapsed < LAND:
		elapsed = LAND
		frame = 54
		queue_redraw()
		return
	var point: Vector2 = (event.position-size*.5)/_scale()+Vector2(0,360)
	var edge := minf(950,size.x*.5/_scale())
	if point.y < 105:
		if point.x < -edge+105:
			dismissed.emit()
		elif absf(point.x+160)<36:
			_show_chapter(chapter-1)
		elif point.x > edge-150:
			rules_requested.emit()
		elif absf(point.x-160)<36:
			_show_chapter(chapter+1)
	elif (point.y > 442 and point.y < 556) or (point.y > 598 and absf(point.x)<230):
		notice_time = .65
		set_process(true)
		queue_redraw()

func _status() -> String:
	if chapter == 1:
		return "2-1 해금 · 전투 준비 중" if forest_unlocked else "1-10 클리어 후 2-1 해금"
	return "전장 미리보기 · 전투 준비 중"

func _text(value: String, x: float, y: float, px: int, color: Color, border := 2) -> void:
	var at := Vector2(x-FONT.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5,y+(FONT.get_ascent(px)-FONT.get_descent(px))*.5)
	if border: draw_string_outline(FONT,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,border,Color("372113"))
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

func _draw() -> void:
	var factor := _scale()
	if factor <= 0 or background == null: return
	var extent := background.get_size()*factor
	draw_rect(Rect2(Vector2.ZERO,size),Color("1c2816"))
	draw_texture_rect(background,Rect2((size-extent)*.5,extent),false)
	draw_set_transform(size*.5-Vector2(0,360)*factor,0,Vector2.ONE*factor)
	var edge := minf(950,size.x*.5/factor)
	if chapter == 1: _forest_air()
	if chapter == 1 and frame >= 0:
		var at := Vector2(352,326)
		if frame < FLIGHT.size():
			at = FLIGHT[frame]
			at.x += 352-(780-minf(edge,780))*pow(maxf(0,17-frame)/17.,2)
		var source := Rect2(frame%8*256, (frame%56>>3)*224,256,224)
		draw_texture_rect_region(wolf[frame/56],Rect2(at-Vector2(128,112),source.size),source)
	var cream := Color("fff0d7")
	draw_texture_rect(preload("res://assets/ui/combat-stone-00119/back.png"),Rect2(-edge+26,30,55,55),false)
	draw_texture_rect(preload("res://assets/ui/hunt-selection-00120/rules_stone_plate.png"),Rect2(edge-134,37,108,38),false)
	_text("규칙",edge-80,56,18,cream)
	_text("제%d장 %s"%[chapter+1,CHAPTERS[chapter]],0,53,32,cream)
	_text("<",-160,53,23,cream)
	if chapter+1 < CHAPTERS.size(): _text(">",160,53,23,cream)
	draw_line(Vector2(-206,87),Vector2(206,87),Color("dbc679"),1)
	var span := minf(954,2*edge-164)
	var lock_top := 467 if edge < 540 else 463
	if chapter == 1:
		draw_texture_rect(INFO,Rect2(-191,lock_top-50-161,382,161),false)
	_text(_status(),0,lock_top-31,16,cream.lerp(Color("ffc342"),sin(PI*notice_time/.65)),4)
	for j in 10:
		var x := span*(j/9.0-.5)
		var boss := j==4 or j==9
		var width := span/954*(96 if boss or j==0 else 82)
		var top := float(lock_top+11 if j==4 else (lock_top+4 if j==9 else (475 if j==0 else 489+j%2*5)))
		var rect := Rect2(x-width*.5,top,width,536-top)
		draw_texture_rect(rocks[j],rect,false,Color(.6,.6,.6) if j==0 and (chapter!=1 or not forest_unlocked) else Color.WHITE)
		if j==0 and chapter==1 and forest_unlocked:
			draw_texture_rect(sparrow,Rect2(x-20,top-24,35,25),false)
		else:
			draw_texture_rect(padlock,Rect2(x-7,top-11,14,19),false)
		_text(str(j+1),x,rect.get_center().y-2,22,Color("352719"),1)
		if boss: _text("중간 보스" if j==4 else "최종 보스",x,525,12,cream)
	draw_texture_rect(preload(UI+"buttons/auto_disabled.png"),Rect2(-214,619,186,66),false)
	draw_texture_rect(preload(UI+"buttons/prep_disabled.png"),Rect2(8,619,205,66),false)
