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
const CHAPTER := "1장 · 첫 터전과 사냥"
const RECORD_TITLE := "해 지기 전에"
const CHAPTER_ONE_RECORD_ID := "record_ch1_before_sunset"
const FEATURED_RELIC_ID := "hand_axe"
const RELICS := [
	["hand-axe.png", "주먹도끼", "자르고 찍는 데 쓰던 도구", "뗀석기의 대표 도구", "돌 양쪽을 떼어 내어 날을 만들었어요.\n손에 쥐고 자르거나 찍을 때 쓸 수 있었어요."],
	["chopper.png", "찍개", "날을 만들어 찍는 데 쓰던 도구", "찍는 데 쓰던 돌도구", "돌 가장자리를 떼어서 날을 만들었어요.\n단단한 재료를 찍거나 자르는 데 쓰였어요."],
	["scraper.png", "긁개", "가죽 등을 긁는 데 쓰던 도구", "긁는 데 쓰던 돌도구", "돌조각의 가장자리에 날을 만들었어요.\n가죽 등을 긁고 손질하는 데 쓰였어요."],
]
const CHAPTER_NAMES := ["첫 터전과 사냥", "돌도구와 이동 생활", "토기와 정착", "농경 마을과 청동기"]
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
var records := false
var selected := -1
var player: VideoStreamPlayer
var playback_bar: ColorRect
var playback_time: Label
var playback_icon: TextureRect
var pause_mark: Label
var user_paused := false
var regular := FontVariation.new()
var bold := FontVariation.new()
var surface_shader := Shader.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	surface_shader.code = SURFACE_SHADER
	var weight := TextServerManager.get_primary_interface().name_to_tag("wght")
	regular.base_font = FigmaArt.NOTO
	regular.variation_opentype = {weight: 500.0}
	bold.base_font = FigmaArt.NOTO
	bold.variation_opentype = {weight: 700.0}
	resized.connect(_fit)
	_render()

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
		_header(RELICS[selected][1],"")
		_detail()
	else:
		_header(CHAPTER,"선사 시대 · 구석기 · 연천 전곡리")
		_chapter_menu()
		if records: _records()
		else: _relics()
	_book_tabs()

const PAPER := Color("332219")
const SUB := Color("684b39")
const RULE := Color("c2aa87")
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const BOOK_FONT := preload("res://assets/ui/s40800-relic-codex/NanumMyeongjo-Regular.ttf")

func _close_book() -> void:
	app.show_screen("play")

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
	var previous := _image(canvas,"icon-chevron-gold.svg",Rect2(265,182,16,16))
	previous.flip_h = true
	previous.modulate.a = 0.45
	_glyph(canvas,"icon-chevron-gold.svg",Rect2(717,182,16,16),Color(1,1,1,0.65))
	for i in CHAPTER_NAMES.size():
		var y := 230 + 96*i
		var active := i == 0
		_surface(canvas,Rect2(251,y,496,74),"e5efe7" if active else "a28a6817","e5efe7" if active else "a28a6817",Color("a7bcaf") if active else Color.TRANSPARENT,8 if active else 3,1 if active else 0)
		if active: _line(canvas,Rect2(257,y+15,3,44),Color("548074"))
		_paper("%02d" % (i+1),Rect2(279,y,48,74),24,Color("386759" if active else "9a8972"))
		_paper(CHAPTER_NAMES[i],Rect2(334,y,345,74),28,PAPER if active else Color("8e7d69"))
		if not active: _glyph(canvas,"lock-silver.png",Rect2(696.5,y+21,36,33))

func _book_tabs() -> void:
	_tab("RelicRecordsTab","장 기록",Rect2(1454,430,75,41),true)
	_tab("RelicListTab","유물",Rect2(1454,480,75,41),false)

func _tab(id: String, title: String, at: Rect2, show_records: bool) -> void:
	var active := (records and selected < 0) == show_records
	var button := _hit(canvas,id,title,at,_show_records.bind(show_records))
	var asset := "tab-%s-%s.png" % ["record" if show_records else "relic","active" if active else "idle"]
	_image(button,asset,Rect2(Vector2.ZERO,at.size),TextureRect.STRETCH_SCALE)

func _show_records(value: bool) -> void:
	if records == value and selected < 0: return
	records = value
	selected = -1
	_render()

func _relic_available(index: int) -> bool:
	# The first two are existing readable codex entries, not inventory rewards.
	# No discovery source is wired for this locked preview entry yet.
	return index == 0 or index == 1

func _relics() -> void:
	var earned := int(bool(app.model.state.get(HuntChapterOneCatalog.INTRO_HAND_AXE_KEY,false)))
	var icons := ["relic-handaxe.png","relic-chopper.png","relic-scraper-locked.png"]
	for i in RELICS.size():
		var row: Array = RELICS[i]
		var available := _relic_available(i)
		var x := 900 + (i % 2)*250
		var y := 231 + floori(float(i)/2.0)*218
		var card_rect := Rect2(x,y,238,204)
		var card: Control = _hit(canvas,"RelicCard%d" % i,row[1],card_rect,_select_relic.bind(i)) if available else _line(canvas,card_rect,Color.TRANSPARENT)
		card.name = "RelicCard%d" % i
		var skin := "card-required.png" if i == 0 else ("card-discovered.png" if available else "card-locked.png")
		_image(card,skin,Rect2(0,0,238,204),TextureRect.STRETCH_SCALE)
		_image(card,icons[i],Rect2(53,25,132,132))
		_paper(row[1],Rect2(10,160,122,44),23,Color("1d1d1b"),HORIZONTAL_ALIGNMENT_LEFT,card)
		if available: _glyph(card,"icon-chevron-gold.svg" if i == 0 else "icon-chevron-right.svg",Rect2(215,174,16,16))
		else:
			_paper("미발견",Rect2(130,160,71,44),18,SUB,RIGHT,card)
			_glyph(card,"lock-silver.png",Rect2(205,170,26,24))
		if i == 0:
			_image(card,"badge-required-gold.png",Rect2(184,130,36,22),TextureRect.STRETCH_SCALE)
			if _is_new(FEATURED_RELIC_ID):
				_image(card,"badge-new.png",Rect2(18,18,46,20),TextureRect.STRETCH_SCALE)
	_paper("필수 유물  %d / 1" % earned,Rect2(900,753,492,45),23,SUB)

static func has_unread_entries(state: Dictionary) -> bool:
	var seen: Dictionary = state.get(HuntChapterOneCatalog.CODEX_READ_KEY, {})
	return not seen.get(FEATURED_RELIC_ID, false) or not seen.get(CHAPTER_ONE_RECORD_ID, false)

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

func _select_relic(index: int) -> void:
	if not _relic_available(index): return
	if index == 0: _mark_read(FEATURED_RELIC_ID)
	selected = index
	_render()

func _detail() -> void:
	var row: Array = RELICS[selected]
	var hand_axe := selected == 0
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
		_image(canvas,row[0],Rect2(362,306,273,273))
	_rule(251,684,495)
	_image(canvas,"detail-game-icon-surface.svg",Rect2(1284,235,108,108),TextureRect.STRETCH_SCALE)
	_image(canvas,"relic-handaxe.png" if hand_axe else "relic-chopper.png",Rect2(1293,244,90,90))
	_paper(row[3],Rect2(901,242,365,34),29)
	_paper("선사 시대 · 구석기",Rect2(921,282,345,28),23,SUB)
	if hand_axe: _paper("연천 전곡리",Rect2(921,312,345,28),23,SUB)
	_rule(900,367,492)
	_paper("어떻게 만들었나요?",Rect2(901,391,485,35),24,Color("8c392d"))
	_paper("돌의 양쪽을 떼어 내어 날을 만들었어요." if hand_axe else "돌 가장자리를 떼어서 날을 만들었어요.",Rect2(921,441,470,37),23)
	_rule(900,504,492)
	_paper("어디에서 발견됐나요?" if hand_axe else "어떻게 썼나요?",Rect2(901,528,485,35),24,Color("8c392d"))
	_paper("경기도 연천 전곡리에서 발견됐어요." if hand_axe else "단단한 재료를 찍거나 자르는 데 쓰였어요.",Rect2(921,578,470,37),23)
	_rule(900,684,492)
	if hand_axe:
		_paper("실물 길이 · 23.6cm",Rect2(921,620,470,30),20,SUB)
		var link := _hit(canvas,"RelicMuseumLink","박물관 소장품 보기",Rect2(900,689,492,54),_open_museum)
		_paper("박물관 소장품 보기",Rect2(1,9,435,35),23,Color("29394d"),HORIZONTAL_ALIGNMENT_LEFT,link)
		_glyph(link,"icon-chevron-right.svg",Rect2(473,16,20,20))

func _open_museum() -> void:
	if OS.shell_open(MUSEUM) != OK:
		app.toast("박물관 페이지를 열지 못했어요.")

func _records() -> void:
	var play := _hit(canvas,"RelicReplayIntro",RECORD_TITLE,Rect2(899,230,494,280),_play_record)
	_surface(play,Rect2(0,0,494,280),"fff2ba","bc7e27",Color.TRANSPARENT,3)
	_image(play,"chapter-01-intro-poster-crop.png",Rect2(5,5,484,270),TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	_surface(play,Rect2(5,195,484,80),"201a1700","110d0bdb")
	_glyph(play,"icon-play.svg",Rect2(220,113,54,54))
	_paper(RECORD_TITLE,Rect2(25,217,295,38),29,IVORY,HORIZONTAL_ALIGNMENT_LEFT,play)
	_paper("1분 45초",Rect2(351,229,118,26),18,IVORY,RIGHT,play)
	if _is_new(CHAPTER_ONE_RECORD_ID):
		_image(play,"badge-new.png",Rect2(18,18,46,20),TextureRect.STRETCH_SCALE)
	_paper("한결 일행은 강을 따라 첫 터전을 찾아갑니다.",Rect2(900,523,492,45),23)
	_paper("역사 기록 · 연천 전곡리",Rect2(900,565,492,38),22,Color("8c392d"))
	_rule(900,610,492)
	var related := _hit(canvas,"RelicRelated","관련 유물",Rect2(1200,615,192,48),_show_records.bind(false))
	_paper("관련 유물  ›",Rect2(0,0,192,48),21,Color("29394d"),RIGHT,related)

func _play_record() -> void:
	var stream := load(HuntChapterOneCatalog.INTRO_VIDEO_PATH) as VideoStream
	if stream == null:
		app.toast("인트로를 불러오지 못했어요.")
		return
	app.clear_children(canvas)
	var close := _hit(canvas,"RelicReplayClose","재생 닫기",Rect2(1552,91,64,64),_close_record)
	_glyph(close,"icon-close.svg",Rect2(20,20,24,24),IVORY)
	_text(canvas,RECORD_TITLE,Rect2(48,91,900,64),40,IVORY,true)
	_surface(canvas, Rect2(47,174,1578,638), "151612", "151612")
	var frame := ColorRect.new()
	frame.color = Color("151612")
	frame.position = Vector2(47,174)
	frame.size = Vector2(1578,638)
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
	var poster := _image(canvas,"intro-cover.png",Rect2(47,174,1578,638),TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	player.get_video_texture().changed.connect(func():
		poster.hide()
		_mark_read(CHAPTER_ONE_RECORD_ID), CONNECT_ONE_SHOT)
	_surface(canvas,Rect2(78,198,372,49),"221d16b8","221d16b8",Color.TRANSPARENT,10)
	_text(canvas,"이야기  /  한결의 여정",Rect2(98,199,340,42),23,GOLD,true)
	_surface(canvas,Rect2(48,844,1578,5),"705637","705637",Color.TRANSPARENT,2)
	playback_bar = _line(canvas,Rect2(48,844,0,5),GOLD)
	var pause := _hit(canvas,"RelicReplayToggle","일시 정지 또는 재생",Rect2(48,861,43,46),_toggle_playback)
	playback_icon = _image(pause,"player-play.svg",Rect2(5,11,29,29))
	pause_mark = _text(pause,"Ⅱ",Rect2(0,2,43,44),25,GOLD,true,HORIZONTAL_ALIGNMENT_CENTER)
	playback_time = _text(canvas,"0:00 / 1:45",Rect2(103,856,270,48),24)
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
		playback_bar.size.x = 1578.0 * clampf(position / duration,0.0,1.0)
		playback_time.text = _timestamp(int(position)) + " / " + _timestamp(roundi(duration))

func _timestamp(seconds: int) -> String:
	return "%d:%02d" % [seconds / 60, seconds % 60]

func _toggle_playback() -> void:
	user_paused = not user_paused
	_update_playback_pause()

func _close_record() -> void:
	if is_instance_valid(player): player.stop()
	player = null
	_render()

func back_from_page() -> void:
	if is_instance_valid(player):
		_close_record()
	elif selected >= 0:
		selected = -1
		_render()
	else:
		app.show_screen("play")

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

func _image(parent: Control, file: String, rect: Rect2, stretch := TextureRect.STRETCH_KEEP_ASPECT_CENTERED) -> TextureRect:
	var item: TextureRect = app.picture(parent,load(ART + file),rect)
	item.stretch_mode = stretch
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return item
