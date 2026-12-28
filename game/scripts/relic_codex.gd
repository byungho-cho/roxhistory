extends Control

const STUDY := preload("res://scripts/haedong_study.gd")
const CHAPTER_RECORD_PLAYBACK := preload("res://scripts/chapter_record_playback.gd")
const ART := "res://assets/ui/s40800-relic-codex/"
const ViewportLayout := preload("res://scripts/runtime_viewport_layout.gd")
const DESIGN := Vector2(1672,941)
const IVORY := Color("f8ead2")
const MUTED := Color("c8b99f")
const GOLD := Color("edd08a")
const BRONZE := Color("705637")
const ACCENT := Color("a17d46")
const INK := Color("261b11")
const MUSEUM := "https://www.museum.go.kr/MUSEUM/contents/M0502000000.do?relicId=31578173&schM=view&searchId=search"
const Forest := preload("res://scripts/forest_record.gd")
const RECORD_PREVIEWS := {
	1: ["숲길", ART + "chapter-02-intro-poster-crop.png"],
	2: ["반구대 물가", "res://assets/ui/forest-selection-preview/Ch03-Bangudae.webp"],
	4: ["강 건너 발자국","res://assets/ui/forest-selection-preview/Ch05.png"],
	3: ["바위산", "res://assets/ui/forest-selection-preview/Ch04-RockyMountain.webp"],
}
const FOREST_ID := "record_ch2_forest"

func _poster() -> String:
	return RECORD_PREVIEWS[chapter][1] if chapter > 0 else "chapter-01-intro-poster-crop.png"

const RECORD_CARD := Rect2(899,230,494,280)
const RECORD_HOLD_MS := 750
var hold_chapter := -1
var hold_start := 0

func _unlocked(index: int) -> bool:
	var overrides: Dictionary = app.get_meta(&"record_preview_locks", {})
	if index==4 and not app.hunt_stage_is_unlocked(141):return false
	if overrides.has(index): return overrides[index]
	if index==4:return app.model.state.get("river_intro_seen",false)
	if index in [1,2,3]:
		var route=HuntChapterOneCatalog.route_id(index*10+1)
		return app.hunt_stage_is_unlocked(route) and preload("res://scripts/forest_film.gd").offered(app.model.state,index+1)
	return false

func _hold_target(at: Vector2) -> int:
	if current_book != 0 or selected >= 0: return -1
	if RECORD_PREVIEWS.has(chapter) and RECORD_CARD.has_point(at): return chapter
	for i in RECORD_PREVIEWS:
		if Rect2(251,230+96*i,496,74).has_point(at): return i
	return -1

func _update_record_hold() -> void:
	if hold_chapter < 0: return
	if animating or app.modal or not app.application_active or pointer_motion.length() > 18.0:
		hold_chapter = -1
		return
	if Time.get_ticks_msec() - hold_start < RECORD_HOLD_MS: return
	var target := hold_chapter
	_cancel_book_pointer()
	var unlocked := not _unlocked(target)
	# QA switch lives on the current app only. Never mark a film watched or award loot.
	var overrides: Dictionary = app.get_meta(&"record_preview_locks", {})
	overrides[target] = unlocked
	app.set_meta(&"record_preview_locks", overrides)
	if chapter == target: _render()
	else: _change_chapter(target)
	app.toast("%d장 · %s" % [target+1, "잠금 해제" if unlocked else "잠금"])


func _can_play() -> bool:
	if current_book != 0: return false
	if chapter == 0: return _record_found(app.model.state)
	return RECORD_PREVIEWS.has(chapter) and _unlocked(chapter)

const RECORD_TITLE = preload("res://scripts/dawn158.gd").TITLES[0]
const CHAPTER_ONE_RECORD_ID := "record_ch1_before_sunset"
const FEATURED_RELIC_ID := "hand_axe"
const PREFS := "codex"
const CHAPTER_ONE_RELICS := [
	["relic-handaxe.png", "주먹도끼", "자르고 찍는 데 쓰던 도구", "뗀석기의 대표 도구", "돌 양쪽을 떼어 내어 날을 만들었어요.\n손에 쥐고 자르거나 찍을 때 쓸 수 있었어요."],
	["relic-chopper.png", "찍개", "날을 만들어 찍는 데 쓰던 도구", "찍는 데 쓰던 돌도구", "돌 가장자리를 떼어서 날을 만들었어요.\n단단한 재료를 찍거나 자르는 데 쓰였어요."],
	["relic-scraper-locked.png", "긁개", "가죽 등을 긁는 데 쓰던 도구", "긁는 데 쓰던 돌도구", "돌조각의 가장자리에 날을 만들었어요.\n가죽 등을 긁고 손질하는 데 쓰였어요."],
]
const CHAPTER_NAMES := ["첫 터전과 사냥", "돌도구와 이동 생활", "토기와 정착", "농경 마을과 청동기","강 건너 발자국"]
const CHAPTER_RELICS := {0: CHAPTER_ONE_RELICS}
const BOOK_BOUNDS := STUDY.BOOK
const STUDY_CLOSE_RECT := Rect2(1495,879,152,47)
const BOOK_PREVIOUS := preload(ART + "book-nav-previous.svg")
const BOOK_NEXT := preload(ART + "book-nav-next.svg")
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
var selected := -1
var chapter := 0
var book_chapters := [0, 0]
var bogam_selected := -1
var pointer := NO_POINTER
var pointer_start := Vector2.ZERO
var pointer_motion := Vector2.ZERO
var pointer_button: DemoButton
var player: VideoStreamPlayer
var chapter_record: CHAPTER_RECORD_PLAYBACK
var replay_pause: DemoButton
var playback_bar: ColorRect
var replay_backdrop: TextureRect
var seek_area: Control
var seek_pointer := NO_POINTER
var seek_fraction := 0.0
var playback_time: Label
var playback_icon: TextureRect
var pause_mark: Label
var regular := FontVariation.new()
var bold := FontVariation.new()
var surface_shader := Shader.new()
var mono_shader := Shader.new()
var text_gradient_shader := Shader.new()

var study: STUDY
var study_shade: ColorRect
var study_controls: Control
var book_navigation: Control
var current_book := -1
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
const REPLAY_BOUNDS := Rect2(208, 53, 1256, 864)
const REPLAY_MARGIN := 46.0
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

func _open_study_book(index: int, direction := 0) -> void:
	if animating or is_instance_valid(player) or index == current_book: return
	_cancel_book_pointer()
	animating = true
	app.audio.cue("folio_shift" if current_book>=0 or app.reduced_ui_motion() else "folio_open")
	var previous := current_book
	var outgoing: Control
	if previous >= 0 and not app.reduced_ui_motion():
		outgoing = canvas
		remove_child(outgoing)
	volume = 0
	current_book = index
	study.set_book_open(index)
	chapter = book_chapters[index] if index < book_chapters.size() else 0
	selected = bogam_selected if index == 1 else -1
	_render()
	if app.reduced_ui_motion():
		study_shade.color.a = .50
	elif outgoing != null:
		await _slide_open_book(outgoing, direction if direction != 0 else (-1 if index < previous else 1))
	else:
		study.open_motion(self,canvas,index,study_shade,_finish_study_open)
		return
	_finish_study_open()

func _finish_study_open() -> void:
	move_child(study_controls, -1)
	_fit()
	animating = false


func _slide_open_book(outgoing: Control, direction: int) -> void:
	var incoming := Control.new()
	incoming.size = DESIGN
	for item in canvas.get_children():
		item.reparent(incoming, false)
	var transition := Control.new()
	transition.name = "HaedongOpenBookSlide"
	transition.size = DESIGN
	transition.clip_contents = true
	transition.mouse_filter = MOUSE_FILTER_STOP
	canvas.add_child(transition)
	# Composite each book once so custom card shaders fade with the entire sheet.
	var old_buffer := _page_buffer(outgoing, transition)
	var new_buffer := _page_buffer(incoming, transition)
	var area := Rect2(Vector2.ZERO, DESIGN)
	var old_art := _cropped(transition, old_buffer.get_texture(), area, area)
	var new_art := _cropped(transition, new_buffer.get_texture(), area, area)
	var travel := 96.0 * direction
	new_art.position.x = travel
	new_art.modulate.a = 0.0
	var slide := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	slide.tween_property(new_art, "position:x", 0.0, .26)
	slide.tween_property(new_art, "modulate:a", 1.0, .20)
	slide.tween_property(old_art, "position:x", -travel, .26)
	slide.tween_property(old_art, "modulate:a", 0.0, .20)
	await slide.finished
	for item in incoming.get_children():
		item.reparent(canvas, false)
	canvas.remove_child(transition)
	transition.queue_free()


func _page_buffer(sheet: Control, stage: Control) -> SubViewport:
	var buffer := SubViewport.new()
	buffer.size = Vector2i(DESIGN)
	buffer.transparent_bg = true
	buffer.disable_3d = true
	buffer.gui_disable_input = true
	buffer.render_target_update_mode = SubViewport.UPDATE_ONCE
	stage.add_child(buffer)
	buffer.add_child(sheet)
	sheet.position = Vector2.ZERO
	sheet.scale = Vector2.ONE
	return buffer

func _show_entry(next_selected: int, backwards := false, next_chapter := -1) -> void:
	if next_chapter < 0: next_chapter = chapter
	if animating or is_instance_valid(player) or not _chapter_available(next_chapter): return
	if selected == next_selected and chapter == next_chapter: return
	app.audio.cue("folio_shift" if app.reduced_ui_motion() else ("leaf_back" if backwards else "leaf_next"))
	chapter = next_chapter
	var detail_change := selected >= 0 or next_selected >= 0
	selected = next_selected
	book_chapters[current_book] = chapter
	if current_book == 1: bogam_selected = selected
	_save_book_position()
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
		var paper := _cropped(stage,STUDY.PAPER,Rect2(region.position-BOOK_BOUNDS.position,region.size),region)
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
	app.audio.cue("study_in")
	mouse_filter = Control.MOUSE_FILTER_STOP
	surface_shader.code = SURFACE_SHADER
	mono_shader.code = MONO
	text_gradient_shader.code = TEXT_GRADIENT
	for index in book_chapters.size():
		var saved_chapter := int(app.settings.get_value(PREFS, "chapter_%d" % index, 0))
		if _chapter_available(saved_chapter, index): book_chapters[index] = saved_chapter
	var relics: Array = CHAPTER_RELICS[book_chapters[1]]
	bogam_selected = clampi(int(app.settings.get_value(PREFS,"relic_page",-1)), -1, relics.size()-1)

	var weight := TextServerManager.get_primary_interface().name_to_tag("wght")
	regular.base_font = FigmaArt.NOTO
	regular.variation_opentype = {weight: 500.0}
	bold.base_font = FigmaArt.NOTO
	bold.variation_opentype = {weight: 700.0}
	var border := _line(self,Rect2(),Color("0c1016"))
	border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	study = STUDY.new()
	study.name = "HaedongStudy"
	add_child(study)
	study.build(self,_open_study_book)
	study_shade = _line(self,Rect2(Vector2.ZERO,DESIGN),Color(0.0,0.0,0.0,0.0))
	study_controls = Control.new()
	study_controls.size = DESIGN
	study_controls.mouse_filter = MOUSE_FILTER_IGNORE
	study_controls.z_index = 20
	add_child(study_controls)
	var back := _hit(study_controls,"HaedongStudyBack","뒤로",Rect2(44,42,74,67),back_from_page)
	study.art(back,STUDY.BACK_ARROW,Rect2(18,14,40,38))
	book_navigation = Control.new()
	book_navigation.size = DESIGN
	book_navigation.mouse_filter = MOUSE_FILTER_IGNORE
	study_controls.add_child(book_navigation)
	var close := QuestRewards.gold_button(app,study_controls,"HaedongStudyClose",STUDY_CLOSE_RECT,_leave_study)
	QuestRewards.caption(app,close,"닫기",Rect2(Vector2.ZERO,STUDY_CLOSE_RECT.size),21,Color("4e321a"))
	var history=QuestRewards.gold_button(app,study_controls,"HistoryAtlas",Rect2(989,879,230,47),app.open_history)
	QuestRewards.caption(app,history,"역사 탐방",Rect2(0,0,230,47),22,Color("4e321a"))
	var shelf=QuestRewards.gold_button(app,study_controls,"Atlas161",Rect2(1244,879,226,47),func():
		if current_book<0 and not animating:app.show_era("book"))
	QuestRewards.caption(app,shelf,"해동여지도",Rect2(0,0,226,47),22,Color("4e321a"))
	resized.connect(_fit)
	_fit()

func _fit() -> void:
	var area := ViewportLayout.content_rect(size)
	var fit := maxf(.01,minf(area.size.x / DESIGN.x,area.size.y / DESIGN.y))
	var origin := area.position + (area.size - DESIGN * fit) * .5
	for layer: Control in [study,study_shade,canvas,study_controls,get_node_or_null("HaedongBookOpening")]:
		if is_instance_valid(layer) and layer.get_parent() == self:
			layer.scale = Vector2.ONE * fit
			layer.position = origin
	if is_instance_valid(player):
		var layout := _replay_layout()
		canvas.scale = Vector2.ONE * layout.x.x
		canvas.position = layout.origin
		_fit_cinema_backdrop(replay_backdrop)


func _replay_layout() -> Transform2D:
	var area := ViewportLayout.startup_controls_rect(size)
	var inset := minf(REPLAY_MARGIN, minf(area.size.x, area.size.y) * .20)
	var available := area.size - Vector2.ONE * inset * 2.0
	var fit := maxf(.01, minf(available.x / REPLAY_BOUNDS.size.x, available.y / REPLAY_BOUNDS.size.y))
	return Transform2D(0.0, Vector2.ONE * fit, 0.0, area.get_center() - REPLAY_BOUNDS.get_center() * fit)


func _fit_cinema_backdrop(backdrop: Control) -> void:
	backdrop.position = -canvas.position / canvas.scale
	backdrop.size = size / canvas.scale


func _render() -> void:
	if is_instance_valid(canvas) and canvas.get_parent() == self:
		remove_child(canvas)
		canvas.queue_free()
	canvas = Control.new()
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.size = DESIGN
	add_child(canvas)
	move_child(study_controls, -1)
	_fit()
	var bounds := STUDY.book_bounds(current_book)
	study.art(canvas,STUDY.PAPER,bounds)
	_neighbor_books()
	if current_book == 3:
		var leaf=preload("res://scripts/yeol203/biographies.gd").new()
		leaf.host=self
		leaf.section=volume
		leaf.hero=hero_id
		canvas.add_child(leaf)
		leaf.build()
		_book_close(Rect2(1371,105,66,66))
	elif current_book >= 2:
		_book_close(Rect2(bounds.end.x-112,bounds.position.y+26,60,60))
		_paper(STUDY.NAMES[current_book],Rect2(bounds.position+Vector2(92,27),Vector2(480,58)),42)
		_paper("준비 중",Rect2(bounds.position,bounds.size),63,Color("713b14"),CENTER)
	elif selected >= 0:
		_header(CHAPTER_RELICS[chapter][selected][1],"")
		_detail()
	else:
		_header("%d장 · %s" % [chapter + 1, _chapter_title(chapter)], "선사 시대 · 구석기 · 연천 전곡리" if chapter == 0 else "선사 시대")
		_chapter_menu()
		if current_book == 0 and chapter == 0: _records()
		elif current_book == 0: _preview_record()
		else: _relics()

const PAPER := Color("332219")
const SUB := Color("684b39")
const RULE := Color("c2aa87")
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const BOOK_FONT := preload("res://assets/ui/s40800-relic-codex/ChosunGs.ttf")

func _close_book() -> void:
	if has_meta("popup_detail"):
		queue_free()
		return
	if animating or current_book < 0: return
	_cancel_book_pointer()
	remove_child(canvas)
	canvas.queue_free()
	canvas = null
	app.audio.cue("folio_close")
	current_book = -1
	study_shade.color.a = 0.0
	study.set_book_open(-1)
	app.clear_children(book_navigation)

func _leave_study() -> void:
	if has_meta("popup_detail"):
		queue_free()
		return
	if not animating:
		app.audio.cue("ui")
		app.show_screen("play")

func _book_close(rect: Rect2) -> void:
	var close := _hit(canvas,"RelicCodexClose","책 닫기",rect,_close_book)
	_glyph(close,"icon-close.svg",Rect2(18,18,24,24))

func _neighbor_books() -> void:
	app.clear_children(book_navigation)
	for direction in [-1, 1]:
		var index := posmod(current_book + direction, STUDY.NAMES.size())
		var hit := Rect2(7 if direction < 0 else 1511,450,130,86)
		var side := "Previous" if direction < 0 else "Next"
		var title: String = STUDY.NAMES[index]
		var button := _hit(book_navigation,"HaedongBook" + side,title + " 열기",hit,_open_study_book.bind(index,direction))
		var arrow := study.art(button,BOOK_PREVIOUS if direction < 0 else BOOK_NEXT,Rect2(51.5,18,27,27))
		arrow.rotation = PI if direction < 0 else 0.0
		arrow.pivot_offset = arrow.size * .5
		_text(button,title,Rect2(0,52,130,30),18,Color("dec7a8"),true,CENTER)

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
		study.art(back,STUDY.BACK_ARROW,Rect2(0,0,60,60))
	_book_close(Rect2(1347,111,60,60))
	_paper("유물 목록" if selected >= 0 else "장 목록",Rect2(251,114,495,54),40,PAPER,CENTER)
	_paper(title,Rect2(900,113,443 if selected >= 0 else 492,55),40,PAPER,CENTER)
	if not subtitle.is_empty():
		_paper(subtitle,Rect2(900,169,492,38),24,SUB,CENTER)
	_rule(251,215,495)
	_rule(900,215,492)

func _chapter_title(index: int) -> String:
	if current_book == 0:
		if index<4:return preload("res://scripts/dawn158.gd").TITLES[index]
		if RECORD_PREVIEWS.has(index): return RECORD_PREVIEWS[index][0]
	return CHAPTER_NAMES[index]


func _adjacent_chapter(direction: int) -> int:
	var target := chapter + direction
	while target >= 0 and target < CHAPTER_NAMES.size() and not _chapter_available(target):
		target += direction
	return target


func _chapter_menu() -> void:
	_paper("제1막 · 선사 시대",Rect2(251,168,496,36),25,SUB,CENTER)
	for direction in [-1, 1]:
		var target := _adjacent_chapter(direction)
		var enabled := _chapter_available(target)
		var x := 253 if direction == -1 else 703
		var frame := Rect2(x,165,42,45)
		var control: Control = _hit(canvas, "CodexChapterArrow%d" % direction, "이전 장" if direction < 0 else "다음 장", frame, _change_chapter.bind(target)) if enabled else _line(canvas, frame, Color.TRANSPARENT)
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
		_paper(_chapter_title(i),Rect2(334,y,345,74),28,PAPER if available else Color("8e7d69"))
		if available and current_book == 0 and RECORD_PREVIEWS.has(i):
			if not _unlocked(i):
				_glyph(canvas,"lock-silver.png",Rect2(688,y+20,36,33))
		if available:
			_hit(canvas, "CodexChapter%d" % (i + 1), _chapter_title(i), Rect2(251,y,496,74), _change_chapter.bind(i))
		else:
			_glyph(canvas,"lock-silver.png",Rect2(696.5,y+21,36,33))


func _chapter_available(index: int, book := -1) -> bool:
	if (current_book if book < 0 else book) == 0:
		if index==4:return app.hunt_stage_is_unlocked(141)
		if RECORD_PREVIEWS.has(index): return true
	return CHAPTER_RELICS.has(index)


func _change_chapter(index: int) -> void:
	if _chapter_available(index):
		_show_entry(-1, index < chapter, index)


func _input(event: InputEvent) -> void:
	if is_instance_valid(app.era_view):return
	if is_instance_valid(player):
		_handle_replay_seek_input(event)
		return
	if current_book < 0 or animating or app.modal:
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
	hold_chapter = -1
	if is_instance_valid(pointer_button): pointer_button.clear()
	pointer_button = null
	pointer = NO_POINTER


func _book_pointer(id: int, screen_at: Vector2, pressed: bool) -> void:
	var at := canvas.get_global_transform_with_canvas().affine_inverse() * screen_at
	if pressed:
		if pointer != NO_POINTER: return
		pointer = id
		pointer_start = at
		hold_chapter = _hold_target(at)
		hold_start = Time.get_ticks_msec()
		pointer_motion = Vector2.ZERO
		pointer_button = null
		for child in canvas.get_children():
			if child is DemoButton and child.get_global_rect().has_point(screen_at):
				pointer_button = child
		return
	if pointer != id: return
	hold_chapter = -1
	pointer = NO_POINTER
	_track_motion(screen_at)
	var offset := at - pointer_start
	if STUDY.book_bounds(current_book).has_point(pointer_start):
		if pointer_motion.length() < 36.0: return
		_cancel_book_pointer()
		get_viewport().set_input_as_handled()
		if absf(offset.x) >= 66.0 and absf(offset.x) > absf(offset.y) * 1.35:
			_swipe_book(1 if offset.x < 0 else -1)
func _swipe_book(direction: int) -> void:
	if current_book==3:
		browse(clampi(volume+direction,0,6))
		return
	if selected >= 0:
		_select_relic(selected + direction, direction < 0)
	elif current_book < 2:
		_change_chapter(_adjacent_chapter(direction))

func _open_related_relics() -> void:
	bogam_selected = -1
	app.settings.set_value(PREFS,"relic_page",bogam_selected)
	app.settings.save(app.prefs_path)
	_open_study_book(1)

func _save_book_position() -> void:
	app.settings.set_value(PREFS, "chapter_%d" % current_book, chapter)
	if current_book == 1: app.settings.set_value(PREFS, "relic_page", bogam_selected)
	app.settings.save(app.prefs_path)

static func history_art(key:String)->Texture2D:
	if key=="handaxe":return preload(ART+"relic-handaxe.png")
	return FigmaArt.texture("pottery")

static func _relic_found(state: Dictionary, chapter_index: int, index: int) -> bool:
	if chapter_index!=0 or index not in [0,1,2]:return false
	if index==0 and state.get(HuntChapterOneCatalog.INTRO_HAND_AXE_KEY,false):return true
	return state.get("craft_discovery",{}).get(["handaxe","chopper","scraper"][index],false)


static func _chapter_one_cleared(state: Dictionary) -> bool:
	var clears: Variant = state.get(HuntChapterOneCatalog.CLEARS_KEY, {})
	var completed := HuntChapterOneCatalog.completion_view(int(state.get("hunt_cleared", 0)), clears if clears is Dictionary else {})
	return HuntChapterOneCatalog.STAGE_KEYS.all(func(k):return completed.get(k,false))


static func _record_found(state: Dictionary) -> bool:
	var seen: Dictionary = state.get(HuntChapterOneCatalog.CODEX_READ_KEY, {})
	return state.get(HuntChapterOneCatalog.INTRO_SEEN_KEY,false) or _chapter_one_cleared(state) or _relic_found(state, 0, 0) or bool(seen.get(CHAPTER_ONE_RECORD_ID, false))


func _relics() -> void:
	var relics: Array = CHAPTER_RELICS[chapter]
	var earned := 0
	for i in relics.size():
		var row: Array = relics[i]
		var found := _relic_found(app.model.state, chapter, i)
		if found:earned+=1
		var required := chapter == 0 and i == 0
		var x := 900 + (i % 2)*250
		var y := 231 + floori(float(i)/2.0)*218
		var card := _hit(canvas,"RelicCard%d" % i,row[1],Rect2(x,y,238,204),_select_relic.bind(i))
		var skin := "card-locked.png" if not found else ("card-required.png" if required else "card-discovered.png")
		_image(card,skin,Rect2(0,0,238,204),TextureRect.STRETCH_SCALE)
		var icon := _image(card,"scraper.png" if found and i==2 else row[0],Rect2(53,25,132,132))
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
	if chapter == 0: _paper("발견 유물  %d / 3" % earned,Rect2(900,753,492,45),23,SUB)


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
	_show_entry(index,backwards)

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
	_relic_pager(CHAPTER_RELICS[chapter].size())

func _relic_pager(count: int) -> void:
	_paper("%d/%d" % [selected + 1, count],Rect2(1100,770,100,57),36,PAPER,CENTER)
	for direction in [-1, 1]:
		var page: int = selected + direction
		var enabled := page >= 0 and page < count
		var rect := Rect2(1037 if direction < 0 else 1209,768,56,61)
		var button := _hit(canvas,"RelicPagePrevious" if direction < 0 else "RelicPageNext",
			"이전 유물" if direction < 0 else "다음 유물",rect,_select_relic.bind(page,direction < 0))
		button.disabled = not enabled
		var arrow := _image(button,"icon-chevron-right.svg",Rect2(13,15,30,30))
		arrow.flip_h = direction < 0
		if not enabled: arrow.modulate.a = .38
	if not app.settings.get_value(PREFS,"page_swipe_hint_seen",false):
		var hint := _paper("좌우로 밀어 페이지 넘기기",Rect2(BOOK_BOUNDS.end.x-352,STUDY_CLOSE_RECT.position.y+8,352,30),21,IVORY,RIGHT)
		hint.modulate.a = .50
		app.settings.set_value(PREFS,"page_swipe_hint_seen",true)
		app.settings.save(app.prefs_path)

func _open_museum() -> void:
	if animating or app.modal: return
	app.story_prompt("museum","외부 사이트를 열까요?", "국립중앙박물관 소장품 페이지를 브라우저에서 엽니다.\nwww.museum.go.kr", [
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

func _preview_record() -> void:
	var ready := _can_play()
	var unlocked := _unlocked(chapter)
	var title := _chapter_title(chapter)
	var id: String = ["RelicReplayForest","RelicReplayLake","RelicReplayMountain","RelicReplayRiver"][chapter-1]
	var card: Control = _hit(canvas,id,title+" 다시보기",RECORD_CARD,_play_record) if ready else _line(canvas,RECORD_CARD,Color.TRANSPARENT)
	if not ready: card.name = "ForestRegistered" if chapter == 1 else "RecordPreview%d" % (chapter+1)
	_surface(card,Rect2(0,0,494,280),"fff2ba","bc7e27",Color.TRANSPARENT,3)
	_image(card,_poster(),Rect2(5,5,484,270),TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	if not unlocked: _line(card,Rect2(5,5,484,270),Color(0,0,0,.35))
	_surface(card,Rect2(5,195,484,80),"201a1700","110d0bdb")
	if ready or not unlocked:
		_glyph(card,"icon-play.svg" if ready else "lock-silver.png",Rect2(220,113,54,54))
	_paper(title,Rect2(25,217,295,38),29,IVORY,HORIZONTAL_ALIGNMENT_LEFT,card)
	var seconds := _record_seconds()
	_paper("%d분 %d초" % [seconds / 60, seconds % 60],Rect2(351,229,118,26),18,IVORY,RIGHT,card)
	if chapter == 1 and Forest.watched(app.model.state) and ready and _is_new(FOREST_ID):
		_image(card,"badge-new.png",Rect2(18,18,46,20),TextureRect.STRETCH_SCALE)
	var hint := "길게 눌러 잠금 해제" if not unlocked else "길게 눌러 잠금"
	_paper(hint,Rect2(900,523,492,45),22,SUB,CENTER)


	var library=preload("res://scripts/bangudae_gate.gd")
	var row:=0
	for dungeon_id in library.ENTRIES:
		var item:Dictionary=library.ENTRIES[dungeon_id]
		if item.chapter!=chapter+1 or not library.seen(app.model.state,dungeon_id):continue
		var button:=_hit(canvas,"DungeonReplay_"+dungeon_id,item.title+" 다시보기",Rect2(917,583+row*64,456,56),_replay_dungeon.bind(dungeon_id))
		_surface(button,Rect2(0,0,456,56),"254444","122d32",Color("b88b4c"),12,2)
		_glyph(button,"icon-play.svg",Rect2(18,12,32,32))
		_paper(item.title,Rect2(66,4,280,48),25,IVORY,HORIZONTAL_ALIGNMENT_LEFT,button)
		_paper("%d초"%int(item.length),Rect2(354,5,80,46),20,Color("f7d895"),RIGHT,button)
		row+=1

func _replay_dungeon(dungeon_id:String)->void:
	if animating or is_instance_valid(player):return
	preload("res://scripts/bangudae_gate.gd").replay(app,dungeon_id)

func _records() -> void:
	var state: Dictionary = app.model.state
	var found := _record_found(state)
	var frame := Rect2(899,230,494,280)
	var play: Control = _hit(canvas,"RelicReplayIntro",RECORD_TITLE,frame,_play_record) if found else _line(canvas,frame,Color.TRANSPARENT)
	_surface(play,Rect2(0,0,494,280),"fff2ba" if found else "665e52","bc7e27" if found else "665e52",Color.TRANSPARENT,3)
	var thumbnail := _image(play,_poster(),Rect2(5,5,484,270),TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	if not found: _grayscale(thumbnail, .30)
	_surface(play,Rect2(5,195,484,80),"201a1700","110d0bdb")
	if found: _glyph(play,"icon-play.svg",Rect2(220,113,54,54))
	if _chapter_one_cleared(state):
		_stamp(play,"CLEAR",Rect2(328,13,160,57),42,20.02,true)
	elif not found:
		_stamp(play,"미발견",Rect2(111,93,273,94),77,-17.0)
	_paper(RECORD_TITLE,Rect2(25,217,295,38),29,IVORY,HORIZONTAL_ALIGNMENT_LEFT,play)
	var seconds := _record_seconds()
	_paper("%d분 %d초" % [seconds / 60, seconds % 60], Rect2(351,229,118,26), 18, IVORY, RIGHT, play)
	if found and _is_new(CHAPTER_ONE_RECORD_ID):
		_image(play,"badge-new.png",Rect2(18,18,46,20),TextureRect.STRETCH_SCALE)
	_paper("한결 일행은 강을 따라 첫 터전을 찾아갑니다.",Rect2(900,523,492,45),23)
	_paper("역사 기록 · 연천 전곡리",Rect2(900,565,492,38),22,Color("8c392d"))
	_rule(900,610,492)
	var related := _hit(canvas,"RelicRelated","관련 유물",Rect2(1200,615,192,48),_open_related_relics)
	_paper("관련 유물  ›",Rect2(0,0,192,48),21,Color("29394d"),RIGHT,related)

var skipped_ahead:=false
func _play_record() -> void:
	if animating or is_instance_valid(player) or not _can_play(): return
	if not app.packs.ready_for(chapter+1):
		app.packs.ask(chapter+1,_play_record)
		return
	var stream := app.packs.video(CHAPTER_RECORD_PLAYBACK.video_path(chapter+1)) as VideoStream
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
	var poster := _image(canvas,_poster(),VIDEO_THUMB,TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	var block := _line(canvas,Rect2(Vector2.ZERO,DESIGN),Color.TRANSPARENT)
	block.mouse_filter = Control.MOUSE_FILTER_STOP
	var frame_view := func(t: float):
		_fit_cinema_backdrop(backdrop)
		var layout := _replay_layout()
		var destination := (layout * VIDEO_FRAME.position - canvas.position) / canvas.scale
		var magnification := VIDEO_FRAME.size * layout.x.x / (VIDEO_THUMB.size * canvas.scale)
		var factor := Vector2.ONE.lerp(magnification,t)
		var corner := VIDEO_THUMB.position.lerp(destination,t)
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
	var cinematic := _image(parent,_poster(),Rect2(Vector2.ZERO,DESIGN),TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	var backdrop_shader := Shader.new()
	backdrop_shader.code = CINEMA_SHADER
	var backdrop_material := ShaderMaterial.new()
	backdrop_material.shader = backdrop_shader
	cinematic.material = backdrop_material
	return cinematic

func _enter_player(stream: VideoStream) -> void:
	study_controls.hide()
	app.clear_children(canvas)
	replay_backdrop = _cinema_backdrop(canvas)
	var close := _hit(canvas,"RelicReplayClose","건너뛰기",Rect2(1279,53,180,64),_request_record_skip)
	_text(close,"건너뛰기",Rect2(0,0,180,64),32,IVORY,true,CENTER)
	_paper(_chapter_title(chapter) if chapter > 0 else RECORD_TITLE,Rect2(212,53,900,64),40,IVORY)
	_surface(canvas,Rect2(208,121,1256,710),"ba975b","604828",Color.TRANSPARENT,4)
	var frame := ColorRect.new()
	frame.color = Color("151612")
	frame.position = VIDEO_FRAME.position
	frame.size = VIDEO_FRAME.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true
	canvas.add_child(frame)
	player = VideoStreamPlayer.new()
	player.name = "RelicIntroVideo"
	player.stream = stream
	player.expand = true
	player.bus = &"SFX"
	player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player.size = CHAPTER_RECORD_PLAYBACK.fitted_picture_size(frame.size, Vector2(16, 9))
	player.position = (frame.size-player.size) * .5
	frame.add_child(player)
	var poster := _image(frame,_poster(),Rect2(Vector2.ZERO,frame.size),TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	player.get_video_texture().changed.connect(func():
		var reveal := poster.create_tween()
		reveal.tween_property(poster,"modulate:a",0.,.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		reveal.tween_callback(poster.hide)
		if chapter == 0: _mark_read(CHAPTER_ONE_RECORD_ID)
		elif chapter == 1 and Forest.watched(app.model.state) and app.forest_entry_unlocked(): _mark_read(FOREST_ID), CONNECT_ONE_SHOT)
	playback_bar = _line(canvas,Rect2(212,850,0,5),GOLD)
	playback_bar.hide()
	seek_area = Control.new()
	seek_area.name = "RelicReplaySeek"
	seek_area.accessibility_name = "재생 위치 이동"
	seek_area.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	seek_area.mouse_filter = Control.MOUSE_FILTER_STOP
	seek_area.position = Vector2(VIDEO_FRAME.position.x, 814)
	seek_area.size = Vector2(1148, 48)
	canvas.add_child(seek_area)
	replay_pause = _hit(canvas,"RelicReplayToggle","일시 정지 또는 재생",Rect2(212,867,43,46),_toggle_playback)
	playback_icon = _image(replay_pause,"player-play.svg",Rect2(5,11,29,29))
	pause_mark = _text(replay_pause,"Ⅱ",Rect2(0,2,43,44),25,GOLD,true,HORIZONTAL_ALIGNMENT_CENTER)
	playback_time = _text(canvas,"0:00 / " + _timestamp(_record_seconds()),Rect2(701,866,270,48),24,MUTED,false,CENTER)
	skipped_ahead=false
	chapter_record = CHAPTER_RECORD_PLAYBACK.new(player, app, chapter+1)
	chapter_record.skip=close
	chapter_record.add_fast_forward(canvas, app, Rect2(1308, 862, 152, 55), 25.0)
	chapter_record.completed.connect(_complete_record)
	_fit()
	player.play()
	sync_record_playback()

func sync_record_playback() -> void:
	if chapter_record == null or not is_instance_valid(player):
		return
	chapter_record.set_suspended(animating or app.modal or not app.application_active)
	if chapter_record.suspended and seek_pointer != NO_POINTER:
		_finish_replay_seek(false)
	playback_icon.visible = chapter_record.user_paused
	pause_mark.visible = not chapter_record.user_paused

func _process(delta: float) -> void:
	if is_instance_valid(study_controls) and study_controls.has_node("Atlas161"):
		study_controls.get_node("Atlas161").visible=current_book<0 and not animating
		study_controls.get_node("HistoryAtlas").visible=current_book<0 and not animating

	if is_instance_valid(yeol_screen):
		_tick_yeol(delta)
		return
	if pending_oath and not animating and not app.modal and app.application_active:
		pending_oath = false
		if current_book == 3 and volume == 2 and oath_available() and not app.model.state.get("suhosamgyeol_seen",false):
			play_yeol(false)
			return
		elif current_book == 3 and volume == 2 and founding_available() and not app.model.state.get("gaegukseoyak_seen",false):
			play_yeol(false,true)
			return
	_update_record_hold()
	if not is_instance_valid(player): return
	sync_record_playback()
	chapter_record.tick(delta, not animating)
	if not is_instance_valid(player): return
	var duration := chapter_record.duration()
	var position := duration * seek_fraction if seek_pointer != NO_POINTER else clampf(player.stream_position, 0.0, duration)
	if chapter_record.held309 and seek_pointer==NO_POINTER:position=duration
	if chapter_record.bar303:chapter_record.bar303.update_time(position/duration,0.)
	playback_bar.size.x = VIDEO_FRAME.size.x * (position / duration)
	playback_time.text = _timestamp(int(position)) + " / " + _timestamp(roundi(duration))

func _handle_replay_seek_input(event: InputEvent) -> void:
	if animating or app.modal or not app.application_active or chapter_record.suspended or chapter_record.ended:
		return
	if event is InputEventScreenTouch:
		_replay_seek_press(event.index, event.position, event.pressed, event.canceled)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_replay_seek_press(-1, event.position, event.pressed)
	elif event is InputEventScreenDrag and event.index == seek_pointer:
		_update_seek_fraction(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and seek_pointer == -1:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_update_seek_fraction(event.position)
			get_viewport().set_input_as_handled()
		else:
			_finish_replay_seek(false)


func _replay_seek_press(id: int, point: Vector2, pressed: bool, canceled := false) -> void:
	if pressed and not canceled and seek_pointer == NO_POINTER and seek_area.get_global_rect().has_point(point):
		seek_pointer = id
		_update_seek_fraction(point)
		chapter_record.set_scrubbing(true)
	elif seek_pointer == id and (canceled or not pressed):
		_update_seek_fraction(point)
		_finish_replay_seek(not canceled)
	else:
		return
	get_viewport().set_input_as_handled()


func _update_seek_fraction(point: Vector2) -> void:
	var local := seek_area.get_global_transform_with_canvas().affine_inverse() * point
	seek_fraction = clampf(local.x / seek_area.size.x, 0.0, 1.0)


func _finish_replay_seek(commit: bool) -> void:
	seek_pointer = NO_POINTER
	if commit:
		var target:=seek_fraction * chapter_record.duration()
		if target>player.stream_position+0.25:skipped_ahead=true
		chapter_record.seek_replay(target)
	chapter_record.set_scrubbing(false)


func _record_seconds() -> int:
	return roundi(float(CHAPTER_RECORD_PLAYBACK.chapter_timeline(chapter + 1).picture_duration))

func _timestamp(seconds: int) -> String:
	return "%d:%02d" % [seconds / 60, seconds % 60]

func _toggle_playback() -> void:
	if chapter_record != null:
		chapter_record.toggle_user_pause()
	sync_record_playback()

func _request_record_skip() -> void:
	if animating or not is_instance_valid(player) or app.modal or not app.application_active:
		return
	app.story_prompt("record","기록을 건너뛸까요?", "서재의 장 기록 화면으로 돌아갑니다.", [
		{"text": "취소", "action": app.close_modal},
		{"text": "확인", "action": _confirm_record_skip, "primary": true},
	], false, true, false, Vector2(510, 270))
	app.overlay.name = "ChapterRecordReplaySkipConfirmation"
	sync_record_playback()

func _confirm_record_skip() -> void:
	_close_record()
	app.close_modal()

func _complete_record()->void:
	var earned:bool=chapter == 0 and not skipped_ahead and chapter_record.ended
	var forest_earned:bool=chapter==1 and not skipped_ahead and chapter_record.ended and app.forest_entry_unlocked() and not Forest.watched(app.model.state) and Forest.complete(app.model)
	_close_record(true)
	if earned and is_inside_tree():app.replay_reward()
	if forest_earned and is_inside_tree():app.show_craft_reward("forest")

func _close_record(under_card := false) -> void:
	if animating or not is_instance_valid(player): return
	animating = true
	sync_record_playback()
	var travel: bool = not under_card and not app.reduced_ui_motion()
	if travel:
		var poster := _image(canvas,_poster(),VIDEO_FRAME,TextureRect.STRETCH_KEEP_ASPECT_COVERED)
		poster.modulate.a = 0.
		var dissolve := create_tween()
		dissolve.tween_property(poster,"modulate:a",1.,.13)
		await dissolve.finished
	player.stop()
	chapter_record = null
	player = null
	study_controls.show()
	_render()
	if travel:
		await _focus_record(false)
	animating = false

func back_from_page() -> void:
	if is_instance_valid(yeol_screen):
		if is_instance_valid(yeol_bar.dialog):yeol_bar.answer(false)
		else:yeol_bar.ask_skip()
		return
	if has_meta("popup_detail"):
		queue_free()
		return
	if animating: return
	if current_book < 0:
		_leave_study()
	elif current_book==3 and volume>0:
		browse(0)
	elif is_instance_valid(player):
		_request_record_skip()
	elif selected >= 0:
		_show_entry(-1,true)
	else:
		_close_book()

func _hit(parent: Control, id: String, caption: String, rect: Rect2, action: Callable) -> DemoButton:
	var custom:=id.begins_with("HaedongBook") or id.begins_with("RelicCard") or id.begins_with("CodexChapter") or id in ["HaedongSillok","HaedongBogam","HaedongDogam","HaedongYeoljeon","HaedongGungnok","RelicCodexClose","RelicCodexBack","RelicPagePrevious","RelicPageNext","RelicRelated","HaedongStudyBack"]
	var item: DemoButton = app.button(parent,"",action,false,"","" if custom else "ui")
	item.name = id
	item.accessibility_name = caption
	item.custom_minimum_size = Vector2.ZERO
	item.position = rect.position
	item.size = rect.size
	for style in ["normal","hover","pressed","focus","disabled"]:
		item.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	return item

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
	var item: TextureRect = app.picture(parent,load(file if file.begins_with("res://") else ART + file),rect)
	item.stretch_mode = stretch
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return item

var volume:=0
var hero_id:=0
func browse(next:int,who:int=-1):
	if animating or current_book!=3 or app.modal:return
	if next==volume and (who<0 or hero_id==who):return
	if who>=0:hero_id=who
	var backwards:=next<volume
	var page_style:=PageStyle.TURN if next==0 or volume==0 or ((next>3)!=(volume>3)) else PageStyle.FADE
	volume=next
	pending_oath = volume == 2
	app.audio.cue("leaf_back" if backwards else "leaf_next")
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
		var region := Rect2(205,98,1247,754)
		var paper := _cropped(stage,STUDY.PAPER,Rect2(region.position-BOOK_BOUNDS.position,region.size),region)
		var outgoing := _cropped(stage,old_view.get_texture(),region,region)
		motion.tween_property(outgoing,"modulate:a",0.,.142).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		motion.tween_property(paper,"modulate:a",0.,.142).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await motion.finished
	for item in next_page.get_children():
		item.reparent(canvas,false)
	stage.hide()
	stage.queue_free()
	animating = false

var pending_oath := false
var current_bond := "suhosamgyeol"

func founding_available() -> bool:
	var state:Dictionary=app.model.state
	for id in ["uram","saebom","dangun"]:
		if not HeroGrowth.owns(state,id):return false
	return true
var yeol_screen: ColorRect
var yeol_film: Node2D
var yeol_audio: AudioStreamPlayer
var yeol_age := 0.0
var yeol_bar
var yeol_tap
func _next_yeol():
	var end:float=8. if is_sejong else yeol_film.END
	yeol_tap.show_play=false
	if yeol_bar.pending_cut<0.:
		var target := preload("res://scripts/story_bar303.gd").next_cut([2.,4.,6.] if is_sejong else [3.,6.,9.],yeol_age)
		yeol_bar.pending_cut=target if target>=0. and target<end else end
		yeol_age=maxf(yeol_age,yeol_bar.pending_cut-.55)
		yeol_audio.stream_paused=true
		yeol_bar.update_time(yeol_age/end,0.)
		if is_sejong:yeol_film.frame(yeol_age)
		else:
			yeol_film.t=yeol_age
			yeol_film.queue_redraw()
		if yeol_bar.pending_cut==end:yeol_bar.skip_button.hide()
		return
	yeol_age=yeol_bar.pending_cut
	yeol_bar.pending_cut=-1.
	if yeol_age>=end:
		_finish_yeol(true)
		return
	yeol_audio.play(yeol_age)

func _pause_yeol(active):
	yeol_audio.stream_paused=active or yeol_bar.pending_cut>=0. or yeol_tap.show_play or not app.application_active or app.modal

var is_sejong := false
var old_music_db := 0.0

func oath_available() -> bool:
	var group := preload("res://scripts/hunt_chapter_one_catalog.gd").replay_opening_party(app.hunt_recruitment_clears())
	return group.has("han") and group.has("uram") and group.has("saebom")

func play_yeol(sejong: bool, founding := false) -> void:
	if animating or app.modal or current_book != 3 or volume != (4 if sejong else 2): return
	if not sejong:
		if not (founding_available() if founding else oath_available()): return
		current_bond = "gaegukseoyak" if founding else "suhosamgyeol"
		if not app.model.state.get(current_bond+"_open",false):
			var next: Dictionary = app.model.state.duplicate(true)
			next[current_bond+"_open"] = true
			if not app.model.commit(next): return
	_cancel_book_pointer()
	is_sejong = sejong
	yeol_age = 0.0
	animating = true
	yeol_screen = ColorRect.new()
	yeol_screen.name = "YeolCinema"
	yeol_screen.color = Color("090f17")
	yeol_screen.z_index = 100
	add_child(yeol_screen)
	yeol_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	yeol_film = preload("res://scripts/yeol203/sequence.gd").new() if sejong else load("res://scripts/yeol203/%s/opening.gd" % ("Oath" if founding else "Trinity")).new()
	yeol_screen.add_child(yeol_film)
	yeol_tap=preload("res://scripts/film_tap.gd").new()
	yeol_screen.add_child(yeol_tap)
	yeol_tap.pressed.connect(func():
		if yeol_bar.pending_cut>=0. and yeol_tap.show_play:_next_yeol()
		else:yeol_tap.show_play=not yeol_tap.show_play)
	yeol_bar=preload("res://scripts/story_bar303.gd").new()
	yeol_bar.setup(yeol_screen,app.reduced_ui_motion(),_next_yeol)
	yeol_bar.add_skip(app,_finish_yeol.bind(true),_pause_yeol,"해동열전에서 다시 볼 수 있습니다.")
	yeol_bar.speed_changed.connect(func(rate):yeol_audio.pitch_scale=rate)
	yeol_audio = AudioStreamPlayer.new()
	yeol_audio.bus = &"SFX"
	yeol_audio.stream = preload("res://assets/yeol203/Sejong-02.wav") if sejong else load("res://assets/links211/{0}/{0}_intro.wav".format(["Oath" if founding else "Trinity"]))
	yeol_screen.add_child(yeol_audio)
	var bus := AudioServer.get_bus_index(&"BGM")
	if bus >= 0:
		old_music_db = AudioServer.get_bus_volume_db(bus)
		AudioServer.set_bus_volume_db(bus,old_music_db-10.)
	_tick_yeol(0.)
	yeol_audio.play()

func _tick_yeol(delta: float) -> void:
	var dims := Vector2(1920,1080) if is_sejong else Vector2(1280,720)
	var fit := minf(size.x/dims.x,size.y/dims.y)
	yeol_film.scale = Vector2.ONE*fit
	yeol_film.position = (size - dims*fit)*.5
	yeol_bar.fit(preload("res://scripts/story_bar303.gd").screen_bounds(size))
	yeol_tap.reserve_footer(yeol_bar)
	if app.application_active and not app.modal and yeol_bar.read_elapsed(delta,yeol_tap):
		_next_yeol()
		return
	_pause_yeol(is_instance_valid(yeol_bar.dialog))
	if yeol_audio.stream_paused: return
	yeol_age += delta*yeol_bar.rate
	yeol_bar.update_time(yeol_age/(8.0 if is_sejong else yeol_film.END),delta)
	if is_sejong:
		yeol_film.frame(yeol_age)
	else:
		yeol_film.t = yeol_age
		yeol_film.queue_redraw()
		yeol_audio.volume_db = linear_to_db(maxf(.0001,1.-smoothstep(yeol_film.END-.22,yeol_film.END,yeol_age)))
	if yeol_age >= (8.0 if is_sejong else yeol_film.END): _finish_yeol(true)

func _finish_yeol(completed: bool) -> void:
	if not is_instance_valid(yeol_screen): return
	yeol_audio.stop()
	var bus := AudioServer.get_bus_index(&"BGM")
	if bus >= 0: AudioServer.set_bus_volume_db(bus,old_music_db)
	yeol_screen.hide()
	yeol_screen.queue_free()
	yeol_screen = null
	animating = false
	if completed and not is_sejong and not app.model.state.get(current_bond+"_seen",false):
		var next: Dictionary = app.model.state.duplicate(true)
		next[current_bond+"_seen"] = true
		pending_oath = current_bond == "suhosamgyeol" and founding_available()
		if app.model.commit(next): _render()

func _exit_tree() -> void:
	_finish_yeol(false)
