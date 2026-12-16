extends CanvasLayer
## Independent of the film clock. The destination must be drawn under the opaque card.
signal read_finished
signal dismissed
const Layout := preload("res://scripts/runtime_viewport_layout.gd")
const READ_SECONDS := 5.0
const FADE_SECONDS := .70
var app
var back := TextureRect.new()
var front := TextureRect.new()
var matte := Control.new()
var elapsed := 0.0
var paused := false
var waiting := false
var fading := false

func open(owner_app: Node, chapter: int) -> void:
	app = owner_app
	layer = 120
	name = "RecordCredits"
	var prefix := "res://assets/video/credits/ch%02d_credits_" % chapter
	back.texture = load(prefix + "background.png")
	front.texture = load(prefix + "foreground.png")
	app.add_child(self)
	matte.draw.connect(_draw_margins)
	add_child(matte)
	matte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for image in [back, front]:
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(image)
	matte.resized.connect(_fit)
	_fit()

func _fit() -> void:
	var bounds := Layout.startup_controls_rect(matte.size)
	var size := Vector2(1280,720) * minf(bounds.size.x/1280.,bounds.size.y/720.)
	for image in [back,front]:
		image.size = size
		image.position = bounds.get_center() - size*.5

	matte.queue_redraw()

func _draw_margins() -> void:
	# Only pad outside the 16:9 picture. Overlapping two fades leaves a dark box.
	var a := back.position
	var b := a + back.size
	var edge := matte.size
	var ink := Color("16191d")
	matte.draw_rect(Rect2(0,0,edge.x,a.y),ink)
	matte.draw_rect(Rect2(0,b.y,edge.x,edge.y-b.y),ink)
	matte.draw_rect(Rect2(0,a.y,a.x,back.size.y),ink)
	matte.draw_rect(Rect2(b.x,a.y,edge.x-b.x,back.size.y),ink)

func reveal_destination() -> void:
	await get_tree().process_frame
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
	back.modulate.a = 1. - smoothstep(.06,FADE_SECONDS,elapsed)
	matte.modulate.a = back.modulate.a
	if elapsed >= FADE_SECONDS:
		set_process(false)
		hide()
		dismissed.emit()
		queue_free()
