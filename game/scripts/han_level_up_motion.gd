extends Control

const ART := "res://assets/ui/hero-level-up/han-res058/"
const SOURCE_SIZE := Vector2(1280, 1008)
# Both authored rest frames share the same heel line and canvas.
const FEET := Vector2(670, 973)
const STATURE := 888.0
const DISPLAY_HEIGHT := 407.0
const FPS := 24.0
const CELL := Vector2i(128, 232)
const COLUMNS := 10
const TAP_AREA := Rect2(385, 64, 500, 925)
const OPENING_RECT := Rect2(432, 84, 414, 894)
const OPENING_COUNT := 6
const OPENING_ATLAS := preload(ART + "touch-opening.png")
const POSES := [
	[preload(ART + "idle.png"), preload(ART + "idle-body.png"), preload(ART + "idle-blade-atlas.png"), Vector2(404, 104), 60],
	[preload(ART + "return.png"), preload(ART + "return-body.png"), preload(ART + "return-blade-atlas.png"), Vector2(404, 104), 60],
]
const TOUCH := preload(ART + "touch.ogv")
const PACKED_ALPHA := preload("res://shaders/packed_alpha_cutin.gdshader")

var can_animate: Callable
var still: TextureRect
var blade: TextureRect
var player: VideoStreamPlayer
var blade_cell := AtlasTexture.new()
var opening: TextureRect
var opening_cell := AtlasTexture.new()
var opening_age := 0.0
var pose := 0
var swing_active := false
var pulse_age := -1.0
var pulse_in := 0.0

func _ready() -> void:
	name = "HanLevelUpMotion"
	mouse_filter = MOUSE_FILTER_IGNORE
	size = SOURCE_SIZE
	still = make_picture(SOURCE_SIZE)
	still.texture = POSES[0][0]
	blade_cell.filter_clip = true
	blade = make_picture(Vector2(CELL))
	blade.texture = blade_cell
	blade.hide()
	opening_cell.atlas = OPENING_ATLAS
	opening_cell.filter_clip = true
	opening = make_picture(OPENING_RECT.size)
	opening.position = OPENING_RECT.position
	opening.texture = opening_cell
	opening.hide()
	player = VideoStreamPlayer.new()
	player.expand = true
	player.stream = TOUCH
	player.size = SOURCE_SIZE
	player.mouse_filter = MOUSE_FILTER_IGNORE
	var alpha := ShaderMaterial.new()
	alpha.shader = PACKED_ALPHA
	player.material = alpha
	player.finished.connect(finish_swing)
	add_child(player)
	player.hide()
	pulse_in = randf_range(5.0, 10.0)

func make_picture(extent: Vector2) -> TextureRect:
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	picture.size = extent
	add_child(picture)
	return picture

func place_at(footline: Vector2, pixels_per_reference_pixel: float) -> void:
	var factor := pixels_per_reference_pixel * DISPLAY_HEIGHT / STATURE
	position = footline - FEET * factor
	scale = Vector2.ONE * factor

func play_swing() -> void:
	swing_active = true
	pulse_age = -1.0
	blade.hide()
	still.hide()
	player.hide()
	player.stop()
	opening_age = 0.0
	show_opening_frame(0)
	opening.show()
	player.play()

func finish_swing() -> void:
	swing_active = false
	pose = 1
	player.hide()
	opening.hide()
	still.show()
	start_pulse()

func show_opening_frame(index: int) -> void:
	opening_cell.region = Rect2(Vector2(OPENING_RECT.size.x * index, 0), OPENING_RECT.size)

func start_pulse() -> void:
	var current: Array = POSES[pose]
	pulse_age = 0.0
	pulse_in = randf_range(5.0, 10.0)
	still.texture = current[1]
	blade.position = current[3]
	blade_cell.atlas = current[2]
	set_blade_frame(0)
	blade.show()

func set_blade_frame(index: int) -> void:
	var tile := Vector2i(index % COLUMNS, floori(float(index) / COLUMNS))
	blade_cell.region = Rect2(Vector2(tile * CELL), Vector2(CELL))

func _process(delta: float) -> void:
	var playing: bool = can_animate.call()
	player.paused = not playing
	if not playing: return
	if swing_active:
		if player.visible: return
		opening_age += delta
		# Show authored frames immediately while the video decoder catches up.
		show_opening_frame(mini(floori(opening_age * FPS), OPENING_COUNT - 1))
		if opening_age >= OPENING_COUNT / FPS and player.stream_position >= OPENING_COUNT / FPS:
			var texture := player.get_video_texture()
			if texture != null and texture.get_width() > 0:
				player.show()
				opening.hide()
		return
	pulse_in -= delta
	if pulse_age >= 0.0:
		pulse_age += delta
		var index := floori(pulse_age * FPS)
		if index >= int(POSES[pose][4]):
			pulse_age = -1.0
			still.texture = POSES[pose][0]
			blade.hide()
		else:
			set_blade_frame(index)
	elif pulse_in <= 0.0:
		start_pulse()
