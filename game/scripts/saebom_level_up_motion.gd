extends Control

const ART := "res://assets/ui/hero-level-up/saebom-approved/"
const IDLE := preload(ART + "idle.ogv")
const SWING := preload(ART + "swing.ogv")
const IDLE_FIRST := preload(ART + "idle-first.png")
const SWING_OPENING := preload(ART + "swing-opening.png")
const PACKED_ALPHA := preload("res://shaders/packed_alpha_cutin.gdshader")
const SOURCE_SIZE := Vector2(448,704)
const FOOT_ANCHOR := Vector2(194,634)
const SOURCE_STATURE := 598.0
const DISPLAY_HEIGHT := 400.0
const FPS := 24.0
const OPENING_FRAMES := 6

var can_animate: Callable
var player: VideoStreamPlayer
var opening: TextureRect
var opening_cell := AtlasTexture.new()
var opening_age := 0.0
var swing_active := false

func _ready() -> void:
	name = "SaebomLevelUpMotion"
	mouse_filter = MOUSE_FILTER_IGNORE
	size = SOURCE_SIZE
	player = VideoStreamPlayer.new()
	player.expand = true
	player.mouse_filter = MOUSE_FILTER_IGNORE
	player.size = SOURCE_SIZE
	var matte := ShaderMaterial.new()
	matte.shader = PACKED_ALPHA
	player.material = matte
	player.finished.connect(begin_idle)
	add_child(player)
	opening = TextureRect.new()
	opening.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	opening.mouse_filter = MOUSE_FILTER_IGNORE
	opening.size = SOURCE_SIZE
	add_child(opening)
	opening_cell.atlas = SWING_OPENING
	opening_cell.filter_clip = true
	begin_idle()

func place_at(footline: Vector2, pixels_per_reference_pixel: float) -> void:
	var factor := pixels_per_reference_pixel * DISPLAY_HEIGHT / SOURCE_STATURE
	position = footline - FOOT_ANCHOR * factor
	scale = Vector2.ONE * factor

func begin_idle() -> void:
	swing_active = false
	opening.texture = IDLE_FIRST
	start_clip(IDLE, true)

func play_swing() -> void:
	swing_active = true
	opening_age = 0.0
	show_opening_frame(0)
	opening.texture = opening_cell
	start_clip(SWING, false)

func start_clip(stream: VideoStream, loop: bool) -> void:
	player.stop()
	if player.stream != stream:
		player.stream = stream
	player.loop = loop
	player.hide()
	opening.show()
	player.play()
	player.paused = not can_animate.call()

func stop() -> void:
	player.stop()
	set_process(false)

func show_opening_frame(frame: int) -> void:
	opening_cell.region = Rect2(Vector2(SOURCE_SIZE.x * frame, 0), SOURCE_SIZE)

func _process(delta: float) -> void:
	player.paused = not can_animate.call()
	if player.paused or not opening.visible: return
	if swing_active:
		opening_age += delta
		show_opening_frame(mini(floori(opening_age * FPS), OPENING_FRAMES - 1))
		if opening_age < OPENING_FRAMES / FPS or player.stream_position < OPENING_FRAMES / FPS:
			return
	elif player.stream_position < 1.0 / FPS:
		return
	player.show()
	opening.hide()
