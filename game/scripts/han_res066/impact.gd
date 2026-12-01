extends ColorRect

const STROKES := preload("impact.gdshader")
const SECONDS := .19

func _init() -> void:
	size = Vector2(180.0, 135.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var strokes := ShaderMaterial.new()
	strokes.shader = STROKES
	material = strokes
	hide()

func sample(age: float, point: Vector2, direction: Vector2) -> void:
	visible = age >= 0.0 and age < SECONDS and point.is_finite() and not direction.is_zero_approx()
	if visible:
		position = point - size * .5
		material.set_shader_parameter("travel", direction)
		material.set_shader_parameter("age", age)
