extends Control
## Continue the native splash while the existing update check runs. No added wait.

const IMAGE_SIZE := Vector2(1200, 594)
const SOURCE := preload("res://assets/ui/haedongrok-launch/update-title-animation-24fps.png")
var art := TextureRect.new()
var light := ShaderMaterial.new()
var elapsed := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var frame := AtlasTexture.new()
	frame.atlas = SOURCE
	frame.region = Rect2(2800, 990, 400, 198)
	frame.filter_clip = true
	art.texture = frame
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.mouse_filter = MOUSE_FILTER_IGNORE
	light.shader = preload("res://patch_test/title_shine.gdshader")
	art.material = light
	add_child(art)
	resized.connect(fit_logo)
	fit_logo()

func fit_logo() -> void:
	if size.x <= 0.0 or size.y <= 0.0: return
	# The native boot image is sized in physical window pixels, before canvas stretch.
	var pixels := Vector2(get_window().size).max(Vector2.ONE)
	var canvas_ratio := minf(size.x / pixels.x, size.y / pixels.y)
	var desired := IMAGE_SIZE * canvas_ratio
	var fit := minf(1.0, minf(size.x * .92 / desired.x, size.y * .8 / desired.y))
	art.size = desired * fit
	art.position = (size - art.size) * .5

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	elapsed += delta
	light.set_shader_parameter("shine_time", elapsed)
