extends Control
## Approved v2: black → appear → smooth 3x enlargement → fade, once per launch.

const DURATION := 4.0
const SOURCE := preload("res://assets/ui/haedongrok-launch/update-title-animation-24fps.png")
var art := TextureRect.new()
var light := ShaderMaterial.new()
var elapsed := 0.0
var finished := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(black)
	black.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var frame := AtlasTexture.new()
	frame.atlas = SOURCE
	frame.region = Rect2(2800, 990, 400, 198)
	frame.filter_clip = true
	art.texture = frame
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.mouse_filter = MOUSE_FILTER_IGNORE
	light.shader = preload("res://patch_test/startup_logo_shine.gdshader")
	art.material = light
	add_child(art)
	resized.connect(fit_logo)
	fit_logo()

func fit_logo() -> void:
	if size.x <= 0.0 or size.y <= 0.0: return
	var ratio := minf(size.x / 1280.0, size.y / 600.0)
	var growth := ease01((elapsed - .5) / 2.4)
	var width := lerpf(200.0, 600.0, growth) * ratio
	art.size = Vector2(width, width * .495)
	art.position = (size - art.size) * .5
	light.set_shader_parameter("logo_opacity", opacity_at(elapsed))
	light.set_shader_parameter("shine_time", elapsed)

static func ease01(value: float) -> float:
	var t := clampf(value, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

static func opacity_at(time: float) -> float:
	return ease01((time - .12) / .6) * (1.0 - ease01((time - 3.05) / .7))

func advance(delta: float, active: bool) -> void:
	if finished or not active: return
	elapsed = minf(DURATION, elapsed + maxf(0.0, delta))
	fit_logo()
	if elapsed >= DURATION:
		finished = true
		hide()
