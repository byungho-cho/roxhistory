extends CanvasLayer
## Independent of the film clock. The destination must be drawn under the opaque card.
signal read_finished
signal dismissed
const Layout := preload("res://scripts/runtime_viewport_layout.gd")
const READ_SECONDS := 5.0
const FADE_SECONDS := .70
const AI_NOTICE := "일부 내레이션과 캐릭터 대사에 AI 합성 음성을 사용했습니다."
var notice_font := FontVariation.new()
var app
var back: Texture2D
var front := TextureRect.new()
var matte := Control.new()
var elapsed := 0.0
var paused := false
var waiting := false
var fading := false

var closing_art: Texture2D

func open(owner_app: Node, chapter: int, finale := false) -> void:
	app = owner_app
	layer = 120
	name = "RecordCredits"
	var prefix := "res://assets/video/credits/ch%02d_credits_" % chapter
	back = load("res://assets/video/credits/ch04_credits_background.png") if chapter == 5 else load(prefix + "background.png")
	if finale:
		closing_art = load(prefix + "foreground.png")
	else:
		front.texture = load(prefix + "foreground.png")
	app.add_child(self)
	matte.draw.connect(_draw_margins)
	add_child(matte)
	matte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	front.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice_font.base_font = preload("res://assets/fonts/NotoSansKR.ttf")
	notice_font.variation_opentype = {0x77676874: 500.0}
	front.draw.connect(_draw_notice)
	add_child(front)
	matte.resized.connect(_fit)
	_fit()

func _fit() -> void:
	var bounds := Layout.startup_controls_rect(matte.size)
	var size := Vector2(1280,720) * minf(bounds.size.x/1280.,bounds.size.y/720.)
	front.size = size.round()
	front.position = (bounds.get_center() - front.size*.5).round()

	front.queue_redraw()
	matte.queue_redraw()

func _draw_notice() -> void:
	# Keep the notice in the foreground artwork's lower margin and fade with it.
	var scale_factor := front.size / Vector2(1280, 720)
	if scale_factor.x <= 0 or scale_factor.y <= 0: return
	if closing_art:
		_draw_closing_sources(scale_factor)
	var font_px := 26
	var width := notice_font.get_string_size(AI_NOTICE, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).x
	var k := minf(1., 1110. / width)
	front.draw_set_transform(Vector2(front.size.x * .5, 655. * scale_factor.y), 0., scale_factor * k)
	front.draw_string(notice_font, Vector2(-width * .5, 0.), AI_NOTICE, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, Color("e6ece6"))
	front.draw_set_transform(Vector2.ZERO)

func _draw_margins() -> void:
	# Only pad outside the 16:9 picture. Overlapping two fades leaves a dark box.
	var a := front.position
	var b := a + front.size
	var edge := matte.size
	matte.draw_texture_rect(back, Rect2(a,front.size), false)
	var ink := Color("16191d")
	matte.draw_rect(Rect2(0,0,edge.x,a.y),ink)
	matte.draw_rect(Rect2(0,b.y,edge.x,edge.y-b.y),ink)
	matte.draw_rect(Rect2(0,a.y,a.x,front.size.y),ink)
	matte.draw_rect(Rect2(b.x,a.y,edge.x-b.x,front.size.y),ink)

func reveal_destination() -> void:
	await get_tree().process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
	waiting = false
	fading = true
	elapsed = 0.

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey:
		if event.is_pressed() and not event.is_echo() and not waiting:
			if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT) or event.is_action_pressed("ui_accept"):
				paused = not paused
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if waiting or paused or not app.application_active or app.modal: return
	elapsed += delta
	if not fading:
		if elapsed >= READ_SECONDS:
			waiting = true
			read_finished.emit()
		return
	front.modulate.a = 1. - smoothstep(0.,.20,elapsed)
	matte.modulate.a = 1. - smoothstep(.06,FADE_SECONDS,elapsed)
	if elapsed >= FADE_SECONDS:
		set_process(false)
		hide()
		dismissed.emit()
		queue_free()

func _draw_closing_sources(factor: Vector2) -> void:
	# Keep the original frame and brush title, without the opening's artifact captions.
	front.draw_set_transform(Vector2.ZERO, 0., factor)
	for region in [Rect2(0,0,1280,255),Rect2(0,255,75,410),Rect2(1205,255,75,410),Rect2(0,665,1280,55)]:
		front.draw_texture_rect_region(closing_art,region,region)
	var title_font := preload("res://assets/fonts/NotoSerifKR-Result-Bold.ttf")
	for row in [[325,"단군왕검과 고조선의 건국 설화"],[465,"단군 설화 해설"]]:
		front.draw_string(title_font,Vector2(80,row[0]),row[1],HORIZONTAL_ALIGNMENT_CENTER,1120,42,Color("fff1d2"))
	for row in [[377,"일연, 『삼국유사』 권1 기이 제1 「고조선」"],[518,"한국학중앙연구원, 『한국민족문화대백과사전』 「단군」"]]:
		front.draw_string(notice_font,Vector2(80,row[0]),row[1],HORIZONTAL_ALIGNMENT_CENTER,1120,31,Color("decdb1"))
	front.draw_line(Vector2(415,553),Vector2(865,553),Color("977f4a"),1.5)
	front.draw_string(notice_font,Vector2(60,610),"곰 부족과 사슴 부족의 전투와 통합은 게임을 위해 창작한 이야기입니다.",HORIZONTAL_ALIGNMENT_CENTER,1160,31,Color("8ce4d7"))
	front.draw_set_transform(Vector2.ZERO)
