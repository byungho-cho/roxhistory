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
	if selected >= 0:
		_header(RELICS[selected][1], "유물과 기록   /   1장 첫 터전과 사냥")
		_detail()
	else:
		_header("유물과 기록", "도감   /   장별 이야기와 역사 기록" if records else "도감   /   전곡리에서 시작된 이야기")
		_chapter_menu()
		if records: _records()
		else: _relics()

func _header(title: String, subtitle: String) -> void:
	var back := _hit(canvas, "RelicCodexBack", "뒤로", Rect2(45,47,64,64), back_from_page)
	_image(back, "back-button.png", Rect2(0,0,64,64))
	_image(canvas, "book.png", Rect2(132,42,80,82))
	_text(canvas,title,Rect2(228,36,900,68),44,IVORY,true)
	_text(canvas,subtitle,Rect2(230,94,1100,40),22)
	_text(canvas,"ROXHISTORY   /   01",Rect2(1330,57,294,40),20,GOLD,true,HORIZONTAL_ALIGNMENT_RIGHT)
	_line(canvas,Rect2(46,149,1580,2))

func _chapter_menu() -> void:
	_surface(canvas, Rect2(46,178,365,678),"392c20","251f19",BRONZE,16,1.5)
	_text(canvas,"1막  ·  선사 시대",Rect2(74,200,309,44),28,GOLD,true)
	_text(canvas,"장 선택",Rect2(76,249,303,37),20)
	_surface(canvas, Rect2(66,304,325,96),"634828","352a1d",ACCENT,11,1.5)
	_surface(canvas, Rect2(69,319,4,65),"edd08a","edd08a",Color.TRANSPARENT,2)
	_text(canvas,"01",Rect2(91,313,44,38),23,GOLD,true)
	_text(canvas,CHAPTER_NAMES[0],Rect2(146,307,226,50),26,IVORY,true)
	_text(canvas,"구석기",Rect2(147,351,200,34),20)
	for i in range(1, CHAPTER_NAMES.size()):
		var row := 107 * (i - 1)
		_text(canvas,"%02d" % (i + 1),Rect2(90,430+row,42,36),21,Color("ab9b80"))
		_text(canvas,CHAPTER_NAMES[i],Rect2(146,425+row,192,36),22,MUTED,true)
		_text(canvas,"잠김",Rect2(146,463+row,150,32),18,Color("ab9b80"))
		_image(canvas,"locked.svg",Rect2(345,439+row,22,22))
		_line(canvas,Rect2(77,511+row,304,1))
	_tab("RelicListTab","유물",Rect2(454,178,157,61),false)
	_tab("RelicRecordsTab","장 기록",Rect2(625,178,183,61),true)
	if not records and _is_new(CHAPTER_ONE_RECORD_ID):
		_badge(canvas,"NEW",Rect2(771,172,68,36),true)
	_text(canvas,CHAPTER,Rect2(454,251,900,63),43,IVORY,true)
	_text(canvas,"선사 시대 · 구석기" if records else "선사 시대 · 구석기   /   연천 전곡리",Rect2(458,308,820,42),23)

func _tab(id: String, title: String, at: Rect2, show_records: bool) -> void:
	var active := records == show_records
	var button := _hit(canvas,id,title,at,_show_records.bind(show_records))
	_surface(button,Rect2(Vector2.ZERO,at.size),"f2d493" if active else "3d3024","b58847" if active else "271f18",Color("ffe0a0") if active else BRONZE,12,1.4)
	_text(button,title,Rect2(Vector2.ZERO,at.size),25,INK if active else IVORY,true,HORIZONTAL_ALIGNMENT_CENTER)

func _show_records(value: bool) -> void:
	if records == value: return
	records = value
	_render()

func _relics() -> void:
	var earned := int(bool(app.model.state.get(HuntChapterOneCatalog.INTRO_HAND_AXE_KEY, false)))
	_text(canvas,"필수 유물  %d / 1" % earned,Rect2(1320,260,278,44),25,GOLD,true,HORIZONTAL_ALIGNMENT_RIGHT)
	_surface(canvas,Rect2(1399,315,197,5),"a17d46","a17d46",Color.TRANSPARENT,2)
	for i in RELICS.size():
		var row: Array = RELICS[i]
		var card := _hit(canvas,"RelicCard%d" % i,row[1],Rect2(454+402*i,352,365,452),_select_relic.bind(i))
		_surface(card,Rect2(0,0,365,452),"443326","251f18",ACCENT if i == 0 else BRONZE,17,2.5 if i == 0 else 1.5)
		_surface(card,Rect2(24,59,317,252),"2b2720","554034",BRONZE,12,1.0)
		_image(card,row[0],Rect2(64,67,237,237))
		_line(card,Rect2(24,322,317,1))
		_image(card,"card-arrow.svg",Rect2(305,370,25,25))
		if i == 0:
			_badge(card,"필수",Rect2(23,16,104,36))
			if _is_new(FEATURED_RELIC_ID): _badge(card,"NEW",Rect2(261,17,79,36),true)
		else:
			_text(card,"생활 도구",Rect2(24,11,250,39),20)
		_text(card,row[1],Rect2(24,326,275,58),34,IVORY,true)
		_text(card,row[2],Rect2(26,382,280,42),22)
	_text(canvas,"유물을 선택하면 쓰임새와 관련 자료를 볼 수 있어요.",Rect2(454,826,1145,45),22)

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
	if index == 0: _mark_read(FEATURED_RELIC_ID)
	selected = index
	_render()

func _detail() -> void:
	var row: Array = RELICS[selected]
	var hand_axe := selected == 0
	_surface(canvas,Rect2(46,178,830,678),"453629","251f18",BRONZE,16,1.5)
	_surface(canvas,Rect2(908,178,715,678),"392d22","252019",BRONZE,16,1.5)
	_text(canvas,"실물 사진" if hand_axe else "게임 아이콘",Rect2(85,198,600,43),24,GOLD,true)
	_image(canvas,"hand-axe-photo.png" if hand_axe else row[0],Rect2(127,269,685,472) if hand_axe else Rect2(233,286,450,450))
	if hand_axe:
		_text(canvas,"국립중앙박물관  ·  신수51599  ·  공공누리 제1유형",Rect2(87,788,760,42),20)
		_badge(canvas,"필수 유물",Rect2(951,220,138,36))
		_image(canvas,row[0],Rect2(1405,198,184,184))
		_text(canvas,"게임 아이콘",Rect2(1394,385,204,36),20,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
		_text(canvas,"어디에서 발견됐나요?",Rect2(951,522,635,54),30,GOLD,true)
		_text(canvas,"경기도 연천 전곡리에서 발견됐어요.",Rect2(951,578,630,50),24)
		var link := _gold_action("RelicMuseumLink","박물관 소장품 보기",Rect2(955,711,400,61),_open_museum)
		_image(link,"museum-arrow.svg",Rect2(23,18,24,24))
	else:
		_text(canvas,"생활 도구",Rect2(951,211,594,49),23,GOLD,true)
	_text(canvas,row[3],Rect2(951,270,460 if hand_axe else 600,67),37,IVORY,true)
	_text(canvas,row[4],Rect2(951,352,490 if hand_axe else 635,82),24)

func _open_museum() -> void:
	if OS.shell_open(MUSEUM) != OK:
		app.toast("박물관 페이지를 열지 못했어요.")

func _records() -> void:
	_surface(canvas,Rect2(454,356,1169,454),"463326","282019",ACCENT,18,1.5)
	_image(canvas,"intro-cover.png",Rect2(477,379,564,407),TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	if _is_new(CHAPTER_ONE_RECORD_ID): _badge(canvas,"NEW",Rect2(498,397,87,36),true)
	_text(canvas,"장 인트로  /  1분 45초",Rect2(1082,395,496,49),22,GOLD,true)
	_text(canvas,RECORD_TITLE,Rect2(1080,443,495,83),52,IVORY,true)
	_text(canvas,"한결 일행은 해가 지기 전\n하룻밤을 보낼 터전을 찾아 나섭니다.",Rect2(1084,531,495,92),28)
	var play := _gold_action("RelicReplayIntro","인트로 다시 보기",Rect2(1082,691,410,61),_play_record)
	_image(play,"record-play.svg",Rect2(23,18,24,24))
	_text(canvas,"재생을 닫으면 이 화면으로 돌아옵니다.",Rect2(458,829,1155,43),22)

func _play_record() -> void:
	var stream := load(HuntChapterOneCatalog.INTRO_VIDEO_PATH) as VideoStream
	if stream == null:
		app.toast("인트로를 불러오지 못했어요.")
		return
	app.clear_children(canvas)
	_header(RECORD_TITLE, "장 기록  /  1장 첫 터전과 사냥")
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
