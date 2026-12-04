extends Control

const AXE := preload("res://assets/ui/s40800-relic-codex/relic-handaxe.png")
const GOLD := Color(1.0, 0.83, 0.43)
const HALO := Color(1.0, 0.74, 0.27)
const AXE_SIZE := Vector2(104.0, 104.0)
const DURATION := 1.58

var bag: Control
var icon: TextureRect
var time := 0.0

func play(target: Control) -> void:
	bag = target
	name = "IntroHandAxeReward"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 30
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon = TextureRect.new()
	icon.texture = AXE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size = AXE_SIZE
	icon.pivot_offset = AXE_SIZE * 0.5
	add_child(icon)
	_update_effect(0.0)
	var sequence := create_tween()
	sequence.tween_method(_update_effect, 0.0, 1.0, DURATION)
	sequence.tween_callback(queue_free)

func _focus() -> Vector2:
	return size * Vector2(0.5, 0.39)

func _bag_center() -> Vector2:
	var viewport_point := bag.get_global_transform_with_canvas() * (bag.size * 0.5)
	return get_global_transform_with_canvas().affine_inverse() * viewport_point

func _path(progress: float) -> Vector2:
	var start := _focus()
	var end := _bag_center()
	var bend := start.lerp(end, 0.42) + Vector2(86.0, -54.0)
	return start.bezier_interpolate(bend, end + Vector2(78.0, -42.0), end, progress)

func _update_effect(progress: float) -> void:
	if not is_instance_valid(bag) or not bag.is_visible_in_tree():
		hide()
		queue_free()
		return
	time = progress
	var flight := smoothstep(0.34, 0.77, time)
	var reveal := smoothstep(0.0, 0.15, time)
	icon.position = _path(flight) - AXE_SIZE * 0.5
	icon.scale = Vector2.ONE * lerpf(lerpf(0.76, 1.0, reveal), 0.19, flight)
	icon.modulate.a = reveal * (1.0 - smoothstep(0.71, 0.78, time))
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(bag): return
	var reveal := smoothstep(0.0, 0.13, time)
	var hold := reveal * (1.0 - smoothstep(0.32, 0.49, time))
	if hold > 0.0:
		var center := _focus()
		for layer in range(12, 0, -1):
			draw_circle(center, float(layer) * 5.0, Color(HALO, hold * 0.03))
		draw_arc(center, lerpf(43.0, 60.0, reveal), 0.0, TAU, 64, Color(GOLD, hold * 0.8), 1.5, true)
		for i in 6:
			var ray := Vector2.from_angle(TAU * float(i) / 6.0 + 0.26)
			_spark(center + ray * (49.0 + 12.0 * reveal), 4.0 + float(i % 3), hold)
	if time > 0.34 and time < 0.77:
		var trail := smoothstep(0.34, 0.42, time) * (1.0 - smoothstep(0.70, 0.77, time))
		var flight := smoothstep(0.34, 0.77, time)
		for i in range(1, 7):
			_spark(_path(maxf(0.0, flight - float(i) * 0.028)), 5.0 - float(i) * 0.48, trail * (1.0 - float(i) / 8.0))
	if time >= 0.73:
		var burst := smoothstep(0.73, 1.0, time)
		var alpha := smoothstep(0.73, 0.79, time) * (1.0 - burst)
		var center := _bag_center()
		draw_circle(center, lerpf(18.0, 31.0, burst), Color(HALO, alpha * 0.22))
		draw_arc(center, lerpf(17.0, 34.0, burst), 0.0, TAU, 40, Color(GOLD, alpha), 1.7, true)
		for i in 6:
			var ray := Vector2.from_angle(TAU * float(i) / 6.0 + 0.26)
			_spark(center + ray * lerpf(17.0, 37.0, burst), 5.5, alpha)

func _spark(center: Vector2, radius: float, alpha: float) -> void:
	var horizontal := Vector2(radius * 0.6, 0.0)
	var vertical := Vector2(0.0, radius)
	draw_colored_polygon(PackedVector2Array([center - vertical, center + horizontal, center + vertical, center - horizontal]), Color(GOLD, alpha))
