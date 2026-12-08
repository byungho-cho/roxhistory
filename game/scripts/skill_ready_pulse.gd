extends Control
## Two thin, transient boundary waves. This visual never receives input.
var radius := 30.0
var age := INF
var blue := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func sample(seconds: float) -> void:
	age = seconds
	visible = is_finite(age) and age < .260
	if visible: queue_redraw()

func _draw() -> void:
	var tint := Color("b7edff") if blue else Color("ffe5a7")
	for delay in [0.0, .080]:
		var phase: float = (age - float(delay)) / .180
		if phase < 0.0 or phase > 1.0: continue
		draw_arc(Vector2.ZERO, radius * (1.0 + .08 * phase), 0.0, TAU, 96, Color(tint, .38 * (1.0 - phase)), 1.1, true)
