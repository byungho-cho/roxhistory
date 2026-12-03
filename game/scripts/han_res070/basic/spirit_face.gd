extends Node2D

var face := Sprite2D.new()
var shading := ShaderMaterial.new()
var wave: Node2D

func _ready():
	process_priority = 1210
	wave = get_parent()
	var image := preload("dokkaebi.png").get_image()
	image.resize(512, roundi(image.get_height() * 512.0 / image.get_width()), Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	face.texture = ImageTexture.create_from_image(image)
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.centered = false
	# The snout is the leading edge that meets the target.
	face.offset = -face.texture.get_size() * Vector2(.86, .60)
	shading.shader = preload("spirit.gdshader")
	shading.set_shader_parameter("form", 1.)
	face.material = shading
	add_child(face)
	hide()

func _process(_delta):
	var flying: bool = wave.travel >= 0. and wave.impact < 0.
	visible = flying
	if not flying:
		return
	var phase: float = wave.travel
	var flight: Vector2 = wave.pos - wave.born
	# Punch off the blade quickly and arrive at the same endpoint and time.
	position = wave.born + flight * (1. + .49 * (1. - phase))
	rotation = wave.normal.angle()
	var width := 3.0 * lerpf(27., 39., smoothstep(0., .56, phase))
	face.scale = Vector2.ONE * width / face.texture.get_width()
	shading.set_shader_parameter("phase", phase * .30)
	shading.set_shader_parameter("bite", smoothstep(.30, .94, phase))
