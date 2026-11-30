extends Control

const ART := "res://assets/ui/hero-level-up/han-res059/"
const SOURCE_SIZE := Vector2(1280, 1008)
const FEET := Vector2(670, 973)
const STATURE := 888.0
const DISPLAY_HEIGHT := 407.0
const FPS := 24.0
const IDLE_FRAMES := 96
const PULSE_FRAMES := 60
const RETURN_DELAY := .17
const TAP_AREA := Rect2(385, 64, 500, 925)
const OPENING_RECT := Rect2(430, 82, 418, 898)
const OPENING_COUNT := 6
const OPENING_ATLAS := preload(ART + "touch-opening.png")
const IDLE_FIRST := preload(ART + "idle-opening.png")
const IDLE := preload(ART + "idle-moving.ogv")
const IDLE_MASK := preload(ART + "han_moving_idle.gdshader")
const BLADE_ATLAS := preload(ART + "moving-blade-96.png")
const TOUCH := preload(ART + "touch-swing.ogv")
const PACKED_ALPHA := preload("res://shaders/packed_alpha_cutin.gdshader")

var can_animate: Callable
var idle_player: VideoStreamPlayer
var idle_opening: TextureRect
var idle_material: ShaderMaterial
var player: VideoStreamPlayer
var opening: TextureRect
var opening_cell := AtlasTexture.new()
var opening_age := 0.0
var swing_active := false
var pulse_age := -1.0
var pulse_in := 0.0

func _ready() -> void:
	name = "HanLevelUpMotion"
	mouse_filter = MOUSE_FILTER_IGNORE
	size = SOURCE_SIZE
	idle_player = make_video(IDLE, IDLE_MASK)
	idle_player.loop = true
	idle_material = idle_player.material as ShaderMaterial
	idle_material.set_shader_parameter("blade_atlas", BLADE_ATLAS)
	idle_opening = make_picture(SOURCE_SIZE)
	idle_opening.texture = IDLE_FIRST
	player = make_video(TOUCH, PACKED_ALPHA)
	player.finished.connect(finish_swing)
	player.hide()
	opening_cell.atlas = OPENING_ATLAS
	opening_cell.filter_clip = true
	opening = make_picture(OPENING_RECT.size)
	opening.position = OPENING_RECT.position
	opening.texture = opening_cell
	opening.hide()
	begin_idle(randf_range(5.0, 10.0))

func make_picture(extent: Vector2) -> TextureRect:
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	picture.size = extent
	add_child(picture)
	return picture

func make_video(stream: VideoStream, shader: Shader) -> VideoStreamPlayer:
	var video := VideoStreamPlayer.new()
	video.expand = true
	video.stream = stream
	video.size = SOURCE_SIZE
	video.mouse_filter = MOUSE_FILTER_IGNORE
	var mask := ShaderMaterial.new()
	mask.shader = shader
	video.material = mask
	add_child(video)
	return video

func place_at(footline: Vector2, pixels_per_reference_pixel: float) -> void:
	var factor := pixels_per_reference_pixel * DISPLAY_HEIGHT / STATURE
	position = footline - FEET * factor
	scale = Vector2.ONE * factor

func begin_idle(pulse_delay: float) -> void:
	pulse_age = -1.0
	pulse_in = pulse_delay
	idle_material.set_shader_parameter("idle_frame", 0)
	idle_material.set_shader_parameter("pulse_amount", 0.0)
	idle_opening.show()
	idle_player.play()
	idle_player.show()

func play_swing() -> void:
	# Show frame zero immediately, even while the previous swing is playing.
	player.stop()
	player.hide()
	swing_active = true
	idle_player.stop()
	idle_player.hide()
	idle_opening.hide()
	opening_age = 0.0
	show_opening_frame(0)
	opening.show()
	player.play()

func finish_swing() -> void:
	swing_active = false
	player.hide()
	opening.hide()
	begin_idle(RETURN_DELAY)

func stop() -> void:
	idle_player.stop()
	player.stop()
	set_process(false)

func show_opening_frame(index: int) -> void:
	opening_cell.region = Rect2(Vector2(OPENING_RECT.size.x * index, 0), OPENING_RECT.size)

func _process(delta: float) -> void:
	var playing: bool = can_animate.call()
	player.paused = not playing
	idle_player.paused = not playing
	if not playing: return
	if swing_active:
		if player.visible: return
		opening_age += delta
		# The opening atlas supplies the same first frames while the decoder starts.
		show_opening_frame(mini(floori(opening_age * FPS), OPENING_COUNT - 1))
		if opening_age >= OPENING_COUNT / FPS and player.stream_position >= OPENING_COUNT / FPS:
			player.show()
			opening.hide()
		return
	if idle_player.stream_position > 0.0:
		idle_opening.hide()
	var idle_frame := posmod(floori(idle_player.stream_position * FPS), IDLE_FRAMES)
	idle_material.set_shader_parameter("idle_frame", idle_frame)
	pulse_in -= delta
	if pulse_age >= 0.0:
		pulse_age += delta
	elif pulse_in <= 0.0 and not idle_opening.visible:
		pulse_in = randf_range(5.0, 10.0)
		pulse_age = 0.0
	var pulse_frame := floori(pulse_age * FPS)
	if pulse_frame >= PULSE_FRAMES:
		pulse_age = -1.0
	var amount := 0.0
	if pulse_age >= 0.0:
		var wave := sin(PI * pulse_frame / (PULSE_FRAMES - 1))
		amount = wave * wave
	idle_material.set_shader_parameter("pulse_amount", amount)
