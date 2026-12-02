extends Control

const ART := "res://assets/ui/s40800-relic-codex/"
const ViewportLayout := preload("res://scripts/viewport_layout.gd")
const DESIGN := Vector2(1672,941)
const IVORY := Color("f8ead2")
const MUTED := Color("c8b99f")
const GOLD := Color("edd08a")
const BRONZE := Color("705637")
const ACCENT := Color("a17d46")
const INK := Color("261b11")
const MUSEUM := "https://www.museum.go.kr/MUSEUM/contents/M0502000000.do?relicId=31578173&schM=view&searchId=search"
const RECORD_TITLE := "해 지기 전에"
const CHAPTER_ONE_RECORD_ID := "record_ch1_before_sunset"
const FEATURED_RELIC_ID := "hand_axe"
const CHAPTER_ONE_RELICS := [
	["relic-handaxe.png", "주먹도끼", "자르고 찍는 데 쓰던 도구", "뗀석기의 대표 도구", "돌 양쪽을 떼어 내어 날을 만들었어요.\n손에 쥐고 자르거나 찍을 때 쓸 수 있었어요."],
	["relic-chopper.png", "찍개", "날을 만들어 찍는 데 쓰던 도구", "찍는 데 쓰던 돌도구", "돌 가장자리를 떼어서 날을 만들었어요.\n단단한 재료를 찍거나 자르는 데 쓰였어요."],
	["relic-scraper-locked.png", "긁개", "가죽 등을 긁는 데 쓰던 도구", "긁는 데 쓰던 돌도구", "돌조각의 가장자리에 날을 만들었어요.\n가죽 등을 긁고 손질하는 데 쓰였어요."],
]
const CHAPTER_NAMES := ["첫 터전과 사냥", "돌도구와 이동 생활", "토기와 정착", "농경 마을과 청동기"]
const CHAPTER_RELICS := {0: CHAPTER_ONE_RELICS}
const BOOK_BOUNDS := Rect2(155, 79, 1328, 791)
const RECORD_TAB := Rect2(1447, 394, 150, 82)
const RELIC_TAB := Rect2(1447, 494, 150, 82)
const NO_POINTER := -2
const MONO := """
shader_type canvas_item;
uniform float lift = 0.0;
void fragment() {
	float gray = mix(dot(COLOR.rgb, vec3(.299, .587, .114)), 1.0, lift);
	COLOR.rgb = vec3(gray);
}
"""
const TEXT_GRADIENT := """
shader_type canvas_item;
uniform vec4 upper : source_color;
uniform vec4 middle : source_color;
uniform vec4 lower : source_color;
uniform float extent = 1.0;
varying float y;
void vertex() { y = VERTEX.y; }
void fragment() {
	float t = clamp(y / extent, 0.0, 1.0);
	vec4 tint = mix(mix(upper, middle, smoothstep(0.0, .5, t)), lower, smoothstep(.5, 1.0, t));
	if (COLOR.r > .5) { COLOR = vec4(tint.rgb, tint.a * COLOR.a); }
}
"""
const SURFACE_SHADER := """
shader_type canvas_item;
uniform vec4 upper : source_color;
uniform vec4 lower : source_color;
uniform vec4 edge : source_color;
uniform vec2 extent;
uniform float radius = 0.0;
uniform float stroke = 0.0;
void fragment() {
	vec2 q = abs((UV - .5) * extent) - extent * .5 + radius;
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
	float aa = max(fwidth(d), .5);
	vec4 fill = mix(upper, lower, UV.y);
	vec4 paint = mix(fill, edge, step(.01, stroke) * smoothstep(-stroke-aa, -stroke+aa, d));
	paint.a *= 1.0 - smoothstep(-aa, aa, d);
	COLOR = paint;
}
"""

var app: Node
var canvas: Control
var records := true
var selected := -1
var chapter := 0
var pointer := NO_POINTER
var pointer_start := Vector2.ZERO
var pointer_motion := Vector2.ZERO
var pointer_button: DemoButton
var player: VideoStreamPlayer
var playback_bar: ColorRect
var playback_time: Label
var playback_icon: TextureRect
var pause_mark: Label
var user_paused := false
var regular := FontVariation.new()
var bold := FontVariation.new()
var surface_shader := Shader.new()
var mono_shader := Shader.new()
var text_gradient_shader := Shader.new()

var opening_backdrop: Texture2D
var animating := false
enum PageStyle { TURN, FADE }
@export var page_style := PageStyle.TURN
const PAGE_SECONDS := 0.68
var museum_prompt: Control

class TurningLeaf extends Node2D:
	const SPINE := 833.
	const WIDTH := 608.
	const TOP := 98.
	const HEIGHT := 724.
	const STRIPS := 42
	var before: Texture2D
	var after: Texture2D
	var progress := 0.
	var backwards := false

	func _draw() -> void:
		# Keep the destination side covered until the turning leaf lands.
		var direction := -1. if backwards else 1.
		var resting := Rect2(SPINE if backwards else SPINE-WIDTH,TOP,WIDTH,HEIGHT)
		draw_texture_rect_region(before,resting,resting)
		var theta := PI*progress
		var lift := sin(theta)
		var x := SPINE
		var depth := 0.
		var top := Vector2(x,TOP)
		var bottom := Vector2(x,TOP+HEIGHT)
		var sheet_size := before.get_size()
		var reach := WIDTH*cos(theta)
		var shade_width := 92.*lift
		for band in 12:
			var strength := 1.-float(band)/12.
			var distance_from_spine := maxf(0.,reach)+shade_width*float(band)/12.
			var start := SPINE-distance_from_spine-shade_width/12. if backwards else SPINE+distance_from_spine
			draw_rect(Rect2(start,TOP,shade_width/12.,HEIGHT),Color(.22,.13,.07,.20*lift*strength))
		for i in STRIPS:
			var u0 := float(i)/STRIPS
			var u1 := float(i+1)/STRIPS
			var bend := theta + .48*lift*(1.-u0-u1)
			x += direction*(WIDTH/STRIPS)*cos(bend)
			depth += (WIDTH/STRIPS)*sin(bend)
			var far_top := Vector2(x,TOP-.13*depth)
			var far_bottom := Vector2(x,TOP+HEIGHT+.043*depth)
			var front := cos(bend)>=0.
			var side := direction if front else -direction
			var x0 := SPINE+side*WIDTH*u0
			var x1 := SPINE+side*WIDTH*u1
			var uv := PackedVector2Array([Vector2(x0,TOP)/sheet_size,Vector2(x1,TOP)/sheet_size,Vector2(x1,TOP+HEIGHT)/sheet_size,Vector2(x0,TOP+HEIGHT)/sheet_size])
			var light := 1.-(.18 if front else .24)*sin(bend)
			var tint := Color(light,light,light)
			draw_polygon(PackedVector2Array([top,far_top,far_bottom,bottom]),PackedColorArray([tint]),uv,before if front else after)
			top = far_top
			bottom = far_bottom
		if lift>.02:
			draw_line(top,bottom,Color(.48,.33,.20,.65*lift),1.8,true)

const VIDEO_THUMB := Rect2(904,235,484,270)
const VIDEO_FRAME := Rect2(212,125,1248,702)
const COVER := "codex-cover.png"
const PARCHMENT := "book-and-village-empty.png"
const CINEMA_SHADER := """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE,UV) * .20;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * .785398;
		c += texture(TEXTURE,clamp(UV + vec2(cos(a),sin(a)) * .035,vec2(0.0),vec2(1.0))) * .10;
	}
	float edge = smoothstep(.12,.8,distance(UV,vec2(.5)));
	COLOR = vec4(c.rgb * mix(.36,.16,edge),COLOR.a);
}
"""

func _cropped(parent: Control, tex: Texture2D, region: Rect2, rect: Rect2) -> TextureRect:
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = region
	var item: TextureRect = app.picture(parent,atlas,rect)
	item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item.stretch_mode = TextureRect.STRETCH_SCALE
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return item

func _start_opening() -> void:
	if not is_instance_valid(canvas) or is_instance_valid(player): return
	animating = true
	var stage := Control.new()
	stage.name = "CodexOpening"
	stage.size = DESIGN
	stage.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.add_child(stage)
	_line(stage,Rect2(Vector2.ZERO,DESIGN),Color("29291f"))
	if opening_backdrop != null:
		var scene: TextureRect = app.picture(stage,opening_backdrop,Rect2(Vector2.ZERO,DESIGN))
		scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		scene.modulate = Color(.56,.55,.49)
	opening_backdrop = null
	var opening_paper := load(ART+PARCHMENT) as Texture2D
	var cover_tex := load(ART+COVER) as Texture2D
	var tex_scale := opening_paper.get_size() / DESIGN
	var left := _cropped(stage,opening_paper,Rect2(Vector2(155,79)*tex_scale,Vector2(678,791)*tex_scale),Rect2())
	var right := _cropped(stage,opening_paper,Rect2(Vector2(833,79)*tex_scale,Vector2(650,791)*tex_scale),Rect2())
	var cover := _cropped(stage,cover_tex,Rect2(103,167,819,1218),Rect2())
	left.hide()
	right.hide()
	var move := create_tween()
	move.tween_method(func(t: float):
		var k := ease(t,-2.2)
		cover.size = Vector2(430,639).lerp(Vector2(550,750),k)
		cover.position = Vector2(621,186).lerp(Vector2(561,94),k)
		cover.modulate.a = clampf(t*2.7,0.0,1.0)
	,0.0,1.0,.30)
	move.tween_interval(.11)
	move.tween_method(func(t: float):
		var h := 750.0 + 41.0*t
		var y := 94.0 - 15.0*t
		var pivot := lerpf(561.0,833.0,smoothstep(0.0,1.0,t))
		right.show()
		right.position = Vector2(pivot,y)
		right.size = Vector2(lerpf(550.0,650.0,t),h)
		var angle := PI*t
		if t < .5:
			cover.position = Vector2(pivot,y-36.0*sin(angle))
			cover.size = Vector2(maxf(1.0,cos(angle)*550.0),h+36.0*sin(angle))
		else:
			cover.hide()
			left.show()
			var width := maxf(1.0,-cos(angle)*678.0)
			left.position = Vector2(pivot-width,y-15.0*sin(angle))
			left.size = Vector2(width,h+15.0*sin(angle))
	,0.0,1.0,.84).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	move.tween_property(stage,"modulate:a",0.0,.23)
	await move.finished
	stage.queue_free()
	animating = false

func _page_buffer(sheet: Control, stage: Control) -> SubViewport:
	var buffer := SubViewport.new()
	buffer.size = Vector2i(DESIGN)
	buffer.disable_3d = true
	buffer.gui_disable_input = true
	buffer.render_target_update_mode = SubViewport.UPDATE_ONCE
	stage.add_child(buffer)
	buffer.add_child(sheet)
	sheet.position = Vector2.ZERO
	sheet.scale = Vector2.ONE
	return buffer

func _show_entry(next_records: bool, next_selected: int, backwards := false, next_chapter := -1) -> void:
	if next_chapter < 0: next_chapter = chapter
	if animating or is_instance_valid(player) or not _chapter_available(next_chapter): return
	if records == next_records and selected == next_selected and chapter == next_chapter: return
	chapter = next_chapter
	var detail_change := selected >= 0 or next_selected >= 0
	records = next_records
	selected = next_selected
	if app.reduced_ui_motion():
		_render()
		return
	animating = true
	var old_page := canvas
	remove_child(old_page)
	_render()
	var next_page := Control.new()
	next_page.size = DESIGN
	for item in canvas.get_children():
		item.reparent(next_page,false)
	var stage := Control.new()
	stage.size = DESIGN
	stage.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.add_child(stage)
	var old_view := _page_buffer(old_page,stage)
	var new_view := _page_buffer(next_page,stage)
	_cropped(stage,new_view.get_texture(),Rect2(Vector2.ZERO,DESIGN),Rect2(Vector2.ZERO,DESIGN))
	var motion := create_tween()
	if page_style == PageStyle.TURN:
		var leaf := TurningLeaf.new()
		leaf.backwards = backwards
		leaf.before = old_view.get_texture()
		leaf.after = new_view.get_texture()
		stage.add_child(leaf)
		motion.tween_method(func(t: float):
			leaf.progress = t
			leaf.queue_redraw()
		,0.,1.,PAGE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		# Dissolve through the same bare paper so the two texts never stack.
		var region := Rect2(219,100,1205,709) if detail_change else Rect2(885,220,521,589)
		var parchment := load(ART+PARCHMENT) as Texture2D
		var ratio := parchment.get_size()/DESIGN
		var paper := _cropped(stage,parchment,Rect2(region.position*ratio,region.size*ratio),region)
		var outgoing := _cropped(stage,old_view.get_texture(),region,region)
		motion.tween_property(outgoing,"modulate:a",0.,PAGE_SECONDS*.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		motion.tween_property(paper,"modulate:a",0.,PAGE_SECONDS*.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await motion.finished
	for item in next_page.get_children():
		item.reparent(canvas,false)
	stage.hide()
	stage.queue_free()
	animating = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	surface_shader.code = SURFACE_SHADER
	mono_shader.code = MONO
	text_gradient_shader.code = TEXT_GRADIENT

	var weight := TextServerManager.get_primary_interface().name_to_tag("wght")
	regular.base_font = FigmaArt.NOTO
	regular.variation_opentype = {weight: 500.0}
	bold.base_font = FigmaArt.NOTO
	bold.variation_opentype = {weight: 700.0}
	resized.connect(_fit)
	_render()
	_start_opening.call_deferred()

func _fit() -> void:
	var area := ViewportLayout.content_rect(size)
	var fit := maxf(.01,minf(area.size.x / DESIGN.x,area.size.y / DESIGN.y))
	canvas.scale = Vector2.ONE * fit
	canvas.position = area.position + (area.size - DESIGN * fit) * .5

func _render() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	canvas = Control.new()
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.size = DESIGN
	var background := _surface(self, Rect2(), "30261d", "151612")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	(background.material as ShaderMaterial).set_shader_parameter("extent", DESIGN)
	add_child(canvas)
	_fit()
	_image(canvas,"book-and-village-empty.png",Rect2(Vector2.ZERO,DESIGN),TextureRect.STRETCH_SCALE)
	if selected >= 0:
		_header(CHAPTER_RELICS[chapter][selected][1],"")
		_detail()
	else:
		_header("%d장 · %s" % [chapter + 1, CHAPTER_NAMES[chapter]], "선사 시대 · 구석기 · 연천 전곡리" if chapter == 0 else "선사 시대")
		_chapter_menu()
		if records and chapter == 0: _records()
		elif records: _paper("등록된 장 기록이 없어요.", Rect2(900,235,492,60), 24, SUB, CENTER)
		else: _relics()
	_book_tabs()

const PAPER := Color("332219")
const SUB := Color("684b39")
const RULE := Color("c2aa87")
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const BOOK_FONT := preload("res://assets/ui/s40800-relic-codex/ChosunGs.ttf")

func _close_book() -> void:
	if not animating: app.show_screen("play")

func _glyph(parent: Control, file: String, rect: Rect2, tint := Color.WHITE) -> void:
	_image(parent, file, rect).modulate = tint

func _rule(x: float, y: float, w: float) -> void:
	_line(canvas, Rect2(x,y,w,1.5), RULE)

func _paper(value: String, rect: Rect2, points: int, tint := PAPER, align := HORIZONTAL_ALIGNMENT_LEFT, parent: Control = null) -> Label:
	var label := _text(canvas if parent == null else parent,value,rect,points,tint,false,align)
	label.add_theme_font_override("font",BOOK_FONT)
	return label

func _header(title: String, subtitle: String) -> void:
	if selected >= 0:
		var back := _hit(canvas,"RelicCodexBack","뒤로",Rect2(231,111,60,60),back_from_page)
		_glyph(back,"icon-back.svg",Rect2(20,20,20,20))
	var close := _hit(canvas,"RelicCodexClose","닫기",Rect2(1347,111,60,60),_close_book)
	_glyph(close,"icon-close.svg",Rect2(20,20,20,20))
	_paper("유물 목록" if selected >= 0 else "장 목록",Rect2(251,114,495,54),40,PAPER,CENTER)
	_paper(title,Rect2(900,113,443 if selected >= 0 else 492,55),40,PAPER,CENTER)
	if not subtitle.is_empty():
		_paper(subtitle,Rect2(900,169,492,38),24,SUB,CENTER)
	_rule(251,215,495)
	_rule(900,215,492)

func _chapter_menu() -> void:
	_paper("제1막 · 선사 시대",Rect2(251,168,496,36),25,SUB,CENTER)
	for direction in [-1, 1]:
		var enabled := _chapter_available(chapter + direction)
		var x := 253 if direction == -1 else 703
		var frame := Rect2(x,165,42,45)
		var control: Control = _hit(canvas, "CodexChapterArrow%d" % direction, "이전 장" if direction < 0 else "다음 장", frame, _change_chapter.bind(chapter + direction)) if enabled else _line(canvas, frame, Color.TRANSPARENT)
		var icon := _image(control,"icon-chevron-gold.svg",Rect2(13,17,16,16))
		icon.flip_h = direction < 0
		icon.modulate.a = 1.0 if enabled else 0.45
	for i in CHAPTER_NAMES.size():
		var y := 230 + 96*i
		var active := i == chapter
		var available := _chapter_available(i)
		_surface(canvas,Rect2(251,y,496,74),"e5efe7" if active else "a28a6817","e5efe7" if active else "a28a6817",Color("a7bcaf") if active else Color.TRANSPARENT,8 if active else 3,1 if active else 0)
		if active: _line(canvas,Rect2(257,y+15,3,44),Color("548074"))
		_paper("%02d" % (i+1),Rect2(279,y,48,74),24,Color("386759" if active else "9a8972"))
		_paper(CHAPTER_NAMES[i],Rect2(334,y,345,74),28,PAPER if available else Color("8e7d69"))
		if available:
			_hit(canvas, "CodexChapter%d" % (i + 1), CHAPTER_NAMES[i], Rect2(251,y,496,74), _change_chapter.bind(i))
		else:
			_glyph(canvas,"lock-silver.png",Rect2(696.5,y+21,36,33))


func _chapter_available(index: int) -> bool:
	return CHAPTER_RELICS.has(index)


func _change_chapter(index: int) -> void:
	if _chapter_available(index):
		_show_entry(records, -1, index < chapter, index)


func _input(event: InputEvent) -> void:
	if animating or app.modal or is_instance_valid(player):
		_cancel_book_pointer()
		return
	if event is InputEventScreenDrag and event.index == pointer:
		_track_motion(event.position)
	elif event is InputEventMouseMotion and pointer == -1:
		_track_motion(event.position)
	elif event is InputEventScreenTouch:
		if event.canceled:
			if pointer == event.index: _cancel_book_pointer()
		else:
			_book_pointer(event.index, event.position, event.pressed)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_book_pointer(-1, event.position, event.pressed)


func _track_motion(screen_at: Vector2) -> void:
	var offset := canvas.get_global_transform_with_canvas().affine_inverse() * screen_at - pointer_start
	if offset.length_squared() > pointer_motion.length_squared(): pointer_motion = offset


func _cancel_book_pointer() -> void:
	if is_instance_valid(pointer_button): pointer_button.clear()
	pointer_button = null
	pointer = NO_POINTER


func _book_pointer(id: int, screen_at: Vector2, pressed: bool) -> void:
	var at := canvas.get_global_transform_with_canvas().affine_inverse() * screen_at
	if pressed:
		if pointer != NO_POINTER: return
		pointer = id
		pointer_start = at
		pointer_motion = Vector2.ZERO
		pointer_button = null
		for child in canvas.get_children():
			if child is DemoButton and child.get_global_rect().has_point(screen_at):
				pointer_button = child
		return
	if pointer != id: return
	pointer = NO_POINTER
	_track_motion(screen_at)
	var offset := at - pointer_start
	if BOOK_BOUNDS.has_point(pointer_start):
		if pointer_motion.length() < 36.0: return
		_cancel_book_pointer()
		get_viewport().set_input_as_handled()
		if absf(offset.x) >= 66.0 and absf(offset.x) > absf(offset.y) * 1.35:
			_swipe_book(1 if offset.x < 0 else -1)
	elif not RECORD_TAB.has_point(pointer_start) and not RELIC_TAB.has_point(pointer_start):
		get_viewport().set_input_as_handled()
		if pointer_motion.length() < 36.0 and not BOOK_BOUNDS.has_point(at) and not RECORD_TAB.has_point(at) and not RELIC_TAB.has_point(at):
			_close_book()


func _swipe_book(direction: int) -> void:
	if selected >= 0:
		_select_relic(selected + direction, direction < 0)
	else:
		_show_records(direction < 0)


func _book_tabs() -> void:
	_tab("RelicRecordsTab","장 기록",RECORD_TAB,true)
	_tab("RelicListTab","유물",RELIC_TAB,false)

func _tab(id: String, title: String, at: Rect2, show_records: bool) -> void:
	var active := (records and selected < 0) == show_records
	var button := _hit(canvas,id,title,at,_show_records.bind(show_records))
	var asset := "tab-%s-%s.png" % ["record" if show_records else "relic","active" if active else "idle"]
	_image(button,asset,Rect2(Vector2.ZERO,at.size),TextureRect.STRETCH_SCALE)

func _show_records(value: bool) -> void:
	_show_entry(value,-1,value)

static func _relic_found(state: Dictionary, chapter_index: int, index: int) -> bool:
	return chapter_index == 0 and index == 0 and bool(state.get(HuntChapterOneCatalog.INTRO_HAND_AXE_KEY, false))


static func _chapter_one_cleared(state: Dictionary) -> bool:
	var clears: Variant = state.get(HuntChapterOneCatalog.CLEARS_KEY, {})
	var completed := HuntChapterOneCatalog.completion_view(int(state.get("hunt_cleared", 0)), clears if clears is Dictionary else {})
	return completed.size() == HuntChapterOneCatalog.STAGE_KEYS.size()


static func _record_found(state: Dictionary) -> bool:
	var seen: Dictionary = state.get(HuntChapterOneCatalog.CODEX_READ_KEY, {})
	return _chapter_one_cleared(state) or _relic_found(state, 0, 0) or bool(seen.get(CHAPTER_ONE_RECORD_ID, false))


func _relics() -> void:
	var relics: Array = CHAPTER_RELICS[chapter]
	var earned := int(_relic_found(app.model.state, chapter, 0))
	for i in relics.size():
		var row: Array = relics[i]
		var found := _relic_found(app.model.state, chapter, i)
		var required := chapter == 0 and i == 0
		var x := 900 + (i % 2)*250
		var y := 231 + floori(float(i)/2.0)*218
		var card := _hit(canvas,"RelicCard%d" % i,row[1],Rect2(x,y,238,204),_select_relic.bind(i))
		var skin := "card-locked.png" if not found else ("card-required.png" if required else "card-discovered.png")
		_image(card,skin,Rect2(0,0,238,204),TextureRect.STRETCH_SCALE)
		var icon := _image(card,row[0],Rect2(53,25,132,132))
		if not found: _grayscale(icon)
		_paper(row[1],Rect2(10,160,122,44),23,Color("1d1d1b"),HORIZONTAL_ALIGNMENT_LEFT,card)
		if found: _glyph(card,"icon-chevron-gold.svg" if required else "icon-chevron-right.svg",Rect2(215,174,16,16))
		else:
			_paper("미발견",Rect2(130,160,71,44),18,SUB,RIGHT,card)
			_glyph(card,"lock-silver.png",Rect2(205,170,26,24))
		if required:
			_surface(card,Rect2(175,124,53,27),"8c4831","6c3325",Color("d09a65"),7,1)
			_paper("필수",Rect2(175,124,53,27),17,IVORY,CENTER,card)
			if found and _is_new(FEATURED_RELIC_ID):
				_image(card,"badge-new.png",Rect2(18,18,46,20),TextureRect.STRETCH_SCALE)
	if chapter == 0: _paper("필수 유물  %d / 1" % earned,Rect2(900,753,492,45),23,SUB)


static func has_unread_entries(state: Dictionary) -> bool:
	var seen: Dictionary = state.get(HuntChapterOneCatalog.CODEX_READ_KEY, {})
	return (_relic_found(state, 0, 0) and not seen.get(FEATURED_RELIC_ID, false)) or (_record_found(state) and not seen.get(CHAPTER_ONE_RECORD_ID, false))


func _is_new(id: String) -> bool:
	var seen: Dictionary = app.model.state.get(HuntChapterOneCatalog.CODEX_READ_KEY, {})
	return not seen.get(id, false)


func _mark_read(id: String) -> void:
	if not _is_new(id): return
	var next: Dictionary = app.model.state.duplicate(true)
	var seen: Dictionary = next.get(HuntChapterOneCatalog.CODEX_READ_KEY, {})
	seen[id] = true
	next[HuntChapterOneCatalog.CODEX_READ_KEY] = seen
	app.model.commit(next)

func _select_relic(index: int, backwards := false) -> void:
	if animating or index not in range(CHAPTER_RELICS[chapter].size()): return
	if chapter == 0 and index == 0 and _relic_found(app.model.state, chapter, index): _mark_read(FEATURED_RELIC_ID)
	_show_entry(false,index,backwards)

func _detail() -> void:
	var row: Array = CHAPTER_RELICS[chapter][selected]
	var hand_axe := chapter == 0 and selected == 0
	var found := _relic_found(app.model.state, chapter, selected)
	if not found: _paper("미발견",Rect2(1245,119,92,38),23,Color("624e3e"))
	var photo := _image(canvas,"detail-photo-surface.svg",Rect2(288,239,421,421),TextureRect.STRETCH_SCALE)
	photo.name = "RelicPhotoSurface"
	if hand_axe:
		_image(canvas,"handaxe-sinsu51599-cutout.png",Rect2(337,239,323,421))
		_image(canvas,"detail-badge-required-surface.svg",Rect2(303,254,55,28),TextureRect.STRETCH_SCALE)
		_paper("필수",Rect2(303,254,55,28),16,IVORY,CENTER)
		_paper("전곡리 출토 · 실물 사진",Rect2(288,621,421,28),20,IVORY,CENTER)
		_paper("국립중앙박물관 소장 · 신수51599",Rect2(251,698,495,32),22,SUB,CENTER)
		_paper("사진 출처 · 공공누리 제1유형",Rect2(251,733,495,24),17,SUB,CENTER)
	else:
		_image(canvas,"chopper.png" if selected == 1 else "scraper.png",Rect2(362,296,273,273))
		_paper("재현 이미지",Rect2(288,621,421,28),20,IVORY,CENTER)
	_rule(251,684,495)
	var icon_surface := _image(canvas,"detail-game-icon-surface.svg",Rect2(1284,235,108,108),TextureRect.STRETCH_SCALE)
	var game_icon := _image(canvas,row[0],Rect2(1293,244,90,90))
	if not found:
		_grayscale(icon_surface)
		_grayscale(game_icon)
		var stamp := _stamp(canvas,"미발견",Rect2(1297,274,82,29),25,-17.0)
		stamp.add_theme_color_override("font_outline_color",Color("542e26"))
		stamp.add_theme_constant_override("outline_size",3)
	_paper(row[3],Rect2(901,242,365,34),29)
	_paper("선사 시대 · 구석기",Rect2(921,282,345,28),23,SUB)
	if hand_axe: _paper("연천 전곡리",Rect2(921,312,345,28),23,SUB)
	_rule(900,367,492)
	_paper("어떻게 만들었나요?",Rect2(901,391,485,35),24,Color("8c392d"))
	_paper("돌의 양쪽을 떼어 내어 날을 만들었어요." if hand_axe else row[4].get_slice("\n",0),Rect2(921,441,470,37),23)
	_rule(900,504,492)
	_paper("어디에서 발견됐나요?" if hand_axe else "어떻게 썼나요?",Rect2(901,528,485,35),24,Color("8c392d"))
	_paper("경기도 연천 전곡리에서 발견됐어요." if hand_axe else row[4].get_slice("\n",1),Rect2(921,578,470,37),23)
	_rule(900,684,492)
	if hand_axe:
		_paper("실물 길이 · 23.6cm",Rect2(921,620,470,30),20,SUB)
		var link := _hit(canvas,"RelicMuseumLink","박물관 소장품 보기",Rect2(900,689,492,54),_open_museum)
		_paper("박물관 소장품 보기",Rect2(1,9,435,35),23,Color("29394d"),HORIZONTAL_ALIGNMENT_LEFT,link)
		_glyph(link,"icon-chevron-right.svg",Rect2(473,16,20,20))

func _open_museum() -> void:
	if animating or app.modal: return
	app.show_modal("외부 사이트를 열까요?", "국립중앙박물관 소장품 페이지를 브라우저에서 엽니다.\nwww.museum.go.kr", [
		{"text":"취소","action":app.close_modal},
		{"text":"사이트 열기","action":_confirm_museum,"primary":true},
	],false,true,false,Vector2(560,270))
	museum_prompt = app.overlay
	museum_prompt.name = "RelicMuseumConfirmation"

func _confirm_museum() -> void:
	if not app.modal or not is_instance_valid(museum_prompt) or app.overlay != museum_prompt: return
	app.close_modal()
	if OS.shell_open(MUSEUM) != OK:
		app.toast("박물관 페이지를 열지 못했어요.")

func _records() -> void:
	var state: Dictionary = app.model.state
	var found := _record_found(state)
	var frame := Rect2(899,230,494,280)
	var play: Control = _hit(canvas,"RelicReplayIntro",RECORD_TITLE,frame,_play_record) if found else _line(canvas,frame,Color.TRANSPARENT)
	_surface(play,Rect2(0,0,494,280),"fff2ba" if found else "665e52","bc7e27" if found else "665e52",Color.TRANSPARENT,3)
	var thumbnail := _image(play,"chapter-01-intro-poster-crop.png",Rect2(5,5,484,270),TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	if not found: _grayscale(thumbnail, .30)
	_surface(play,Rect2(5,195,484,80),"201a1700","110d0bdb")
	if found: _glyph(play,"icon-play.svg",Rect2(220,113,54,54))
	if _chapter_one_cleared(state):
		_stamp(play,"CLEAR",Rect2(328,13,160,57),42,20.02,true)
	elif not found:
		_stamp(play,"미발견",Rect2(111,93,273,94),77,-17.0)
	_paper(RECORD_TITLE,Rect2(25,217,295,38),29,IVORY,HORIZONTAL_ALIGNMENT_LEFT,play)
	_paper("1분 45초",Rect2(351,229,118,26),18,IVORY,RIGHT,play)
	if found and _is_new(CHAPTER_ONE_RECORD_ID):
		_image(play,"badge-new.png",Rect2(18,18,46,20),TextureRect.STRETCH_SCALE)
	_paper("한결 일행은 강을 따라 첫 터전을 찾아갑니다.",Rect2(900,523,492,45),23)
	_paper("역사 기록 · 연천 전곡리",Rect2(900,565,492,38),22,Color("8c392d"))
	_rule(900,610,492)
	var related := _hit(canvas,"RelicRelated","관련 유물",Rect2(1200,615,192,48),_show_records.bind(false))
	_paper("관련 유물  ›",Rect2(0,0,192,48),21,Color("29394d"),RIGHT,related)

func _play_record() -> void:
	if animating or is_instance_valid(player) or not _record_found(app.model.state): return
	var stream := load(HuntChapterOneCatalog.INTRO_VIDEO_PATH) as VideoStream
	if stream == null:
		app.toast("인트로를 불러오지 못했어요.")
		return
	animating = true
	if not app.reduced_ui_motion():
		await _focus_record(true)
	_enter_player(stream)
	animating = false

func _focus_record(entering: bool) -> void:
	var book := Control.new()
	book.size = DESIGN
	book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var contents := canvas.get_children()
	canvas.add_child(book)
	for item in contents:
		item.reparent(book,false)
	var backdrop := _cinema_backdrop(canvas)
	var poster := _image(canvas,"chapter-01-intro-poster-crop.png",VIDEO_THUMB,TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	var block := _line(canvas,Rect2(Vector2.ZERO,DESIGN),Color.TRANSPARENT)
	block.mouse_filter = Control.MOUSE_FILTER_STOP
	var magnification := VIDEO_FRAME.size / VIDEO_THUMB.size
	var frame_view := func(t: float):
		var factor := Vector2.ONE.lerp(magnification,t)
		var corner := VIDEO_THUMB.position.lerp(VIDEO_FRAME.position,t)
		book.scale = factor
		book.position = corner - VIDEO_THUMB.position*factor
		poster.position = corner
		poster.size = VIDEO_THUMB.size*factor
		poster.modulate.a = smoothstep(0.,.26,t)
		backdrop.modulate.a = smoothstep(.28,.98,t)
	var start := 0. if entering else 1.
	var finish := 1. - start
	frame_view.call(start)
	var zoom := create_tween()
	zoom.tween_method(frame_view,start,finish,.52 if entering else .37).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await zoom.finished
	if not entering:
		for item in contents:
			item.reparent(canvas,false)
		book.queue_free()
		backdrop.queue_free()
		poster.queue_free()
		block.queue_free()

func _cinema_backdrop(parent: Control) -> TextureRect:
	var cinematic := _image(parent,"chapter-01-intro-poster-crop.png",Rect2(Vector2.ZERO,DESIGN),TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	var backdrop_shader := Shader.new()
	backdrop_shader.code = CINEMA_SHADER
	var backdrop_material := ShaderMaterial.new()
	backdrop_material.shader = backdrop_shader
	cinematic.material = backdrop_material
	return cinematic

func _enter_player(stream: VideoStream) -> void:
	app.clear_children(canvas)
	_cinema_backdrop(canvas)
	var close := _hit(canvas,"RelicReplayClose","재생 닫기",Rect2(1395,53,64,64),_close_record)
	_text(close,"×",Rect2(0,0,64,64),43,IVORY,true,CENTER)
	_paper(RECORD_TITLE,Rect2(212,53,900,64),40,IVORY)
	_surface(canvas,Rect2(208,121,1256,710),"ba975b","604828",Color.TRANSPARENT,4)
	var frame := ColorRect.new()
	frame.color = Color("151612")
	frame.position = VIDEO_FRAME.position
	frame.size = VIDEO_FRAME.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(frame)
	player = VideoStreamPlayer.new()
	player.name = "RelicIntroVideo"
	player.stream = stream
	player.expand = true
	player.bus = &"SFX"
	player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player.size = Vector2(frame.size.y * 16.0 / 9.0,frame.size.y)
	player.position = (frame.size-player.size) * .5
	frame.add_child(player)
	player.finished.connect(_close_record,CONNECT_ONE_SHOT)
	var poster := _image(frame,"chapter-01-intro-poster-crop.png",Rect2(Vector2.ZERO,frame.size),TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	player.get_video_texture().changed.connect(func():
		var reveal := poster.create_tween()
		reveal.tween_property(poster,"modulate:a",0.,.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		reveal.tween_callback(poster.hide)
		_mark_read(CHAPTER_ONE_RECORD_ID), CONNECT_ONE_SHOT)
	_surface(canvas,Rect2(212,850,1248,5),"705637","705637",Color.TRANSPARENT,2)
	playback_bar = _line(canvas,Rect2(212,850,0,5),GOLD)
	var pause := _hit(canvas,"RelicReplayToggle","일시 정지 또는 재생",Rect2(212,867,43,46),_toggle_playback)
	playback_icon = _image(pause,"player-play.svg",Rect2(5,11,29,29))
	pause_mark = _text(pause,"Ⅱ",Rect2(0,2,43,44),25,GOLD,true,HORIZONTAL_ALIGNMENT_CENTER)
	playback_time = _text(canvas,"0:00 / 1:45",Rect2(265,866,270,48),24)
	user_paused = false
	player.play()

func _update_playback_pause() -> void:
	player.paused = user_paused or not app.application_active
	playback_icon.visible = player.paused
	pause_mark.visible = not player.paused

func _process(_delta: float) -> void:
	if not is_instance_valid(player): return
	_update_playback_pause()
	var position := player.stream_position
	var duration := player.get_stream_length()
	if duration > 0.0:
		playback_bar.size.x = 1248.0 * clampf(position / duration,0.0,1.0)
		playback_time.text = _timestamp(int(position)) + " / " + _timestamp(roundi(duration))

func _timestamp(seconds: int) -> String:
	return "%d:%02d" % [seconds / 60, seconds % 60]

func _toggle_playback() -> void:
	user_paused = not user_paused
	_update_playback_pause()

func _close_record() -> void:
	if animating or not is_instance_valid(player): return
	animating = true
	var travel: bool = not app.reduced_ui_motion()
	if travel:
		var poster := _image(canvas,"chapter-01-intro-poster-crop.png",VIDEO_FRAME,TextureRect.STRETCH_KEEP_ASPECT_COVERED)
		poster.modulate.a = 0.
		var dissolve := create_tween()
		dissolve.tween_property(poster,"modulate:a",1.,.13)
		await dissolve.finished
	player.stop()
	player = null
	_render()
	if travel:
		await _focus_record(false)
	animating = false

func back_from_page() -> void:
	if animating: return
	if is_instance_valid(player):
		_close_record()
	elif selected >= 0:
		_show_entry(false,-1,true)
	else:
		_close_book()

func _hit(parent: Control, id: String, caption: String, rect: Rect2, action: Callable) -> DemoButton:
	var item: DemoButton = app.button(parent,"",action)
	item.name = id
	item.accessibility_name = caption
	item.tooltip_text = caption
	item.custom_minimum_size = Vector2.ZERO
	item.position = rect.position
	item.size = rect.size
	for style in ["normal","hover","pressed","focus","disabled"]:
		item.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	return item

func _gold_action(id: String, title: String, rect: Rect2, action: Callable) -> DemoButton:
	var button := _hit(canvas,id,title,rect,action)
	_surface(button,Rect2(Vector2.ZERO,rect.size),"f2d493","b58847",Color("ffe0a0"),12,1.4)
	_text(button,title,Rect2(27,0,rect.size.x-27,rect.size.y),25,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	return button

func _badge(parent: Control, value: String, rect: Rect2, fresh := false) -> void:
	_surface(parent,rect,"952e20" if fresh else "533c20","952e20" if fresh else "533c20",Color("d97854") if fresh else ACCENT,14,1.0)
	_text(parent,value,rect,20,IVORY if fresh else GOLD,true,HORIZONTAL_ALIGNMENT_CENTER)

func _surface(parent: Control, rect: Rect2, top: String, bottom: String, edge := Color.TRANSPARENT, radius := 0.0, stroke := 0.0) -> ColorRect:
	var plate := _line(parent,rect,Color.WHITE)
	var finish := ShaderMaterial.new()
	finish.shader = surface_shader
	finish.set_shader_parameter("upper",Color(top))
	finish.set_shader_parameter("lower",Color(bottom))
	finish.set_shader_parameter("edge",edge)
	finish.set_shader_parameter("extent",rect.size)
	finish.set_shader_parameter("radius",radius)
	finish.set_shader_parameter("stroke",stroke)
	plate.material = finish
	return plate

func _line(parent: Control, rect: Rect2, color := BRONZE) -> ColorRect:
	var line := ColorRect.new()
	line.color = color
	line.position = rect.position
	line.size = rect.size
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)
	return line

func _text(parent: Control, value: String, rect: Rect2, points: int, color := MUTED, strong := false, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var item := Label.new()
	item.position = rect.position
	item.size = rect.size
	item.text = value
	item.horizontal_alignment = align
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_font_override("font",bold if strong else regular)
	item.add_theme_font_size_override("font_size",points)
	item.add_theme_color_override("font_color",color)
	parent.add_child(item)
	return item

func _grayscale(item: TextureRect, lift := 0.0) -> void:
	var material := ShaderMaterial.new()
	material.shader = mono_shader
	material.set_shader_parameter("lift", lift)
	item.material = material


func _stamp(parent: Control, text: String, rect: Rect2, points: int, angle: float, gold := false) -> Label:
	var mark := _text(parent,text,rect,points,Color.WHITE,true,CENTER)
	mark.pivot_offset = mark.size * .5
	mark.rotation_degrees = angle
	var material := ShaderMaterial.new()
	material.shader = text_gradient_shader
	material.set_shader_parameter("upper", Color("fffcd6") if gold else Color(1.0,.98,.94,.78))
	material.set_shader_parameter("middle", Color("ffcc5c") if gold else Color(.98,.87,.85,.57))
	material.set_shader_parameter("lower", Color("d17d21") if gold else Color(.80,.54,.50,.41))
	material.set_shader_parameter("extent", rect.size.y)
	mark.material = material
	return mark


func _image(parent: Control, file: String, rect: Rect2, stretch := TextureRect.STRETCH_KEEP_ASPECT_CENTERED) -> TextureRect:
	var item: TextureRect = app.picture(parent,load(ART + file),rect)
	item.stretch_mode = stretch
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return item
