extends RefCounted

# Coordinates are in the same field canvas as the actor's feet and blade tip.
var texture: Texture2D
var bloom: GradientTexture2D

func _init() -> void:
	var image := Image.create_empty(96, 128, false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		var v := (float(y) + 0.5) / image.get_height()
		var taper := pow(maxf(0.0, sin(PI * v)), 0.62)
		for x in image.get_width():
			var u := (2.0 * (float(x) + 0.5) / image.get_width() - 1.0) / maxf(taper, 0.025)
			var haze := exp(-3.7 * u * u)
			var body := exp(-14.0 * u * u)
			var ridge := exp(-48.0 * pow(u - 0.10 * sin(TAU * v), 2))
			var crest := ridge * exp(-13.0 * pow(v - 0.71, 2))
			var ink := Color("#267add").lerp(Color("#48c9f5"), 0.77 * body)
			ink = ink.lerp(Color("#c9f7ff"), 0.82 * crest)
			ink.a = taper * (0.24 * haze + 0.52 * body + 0.24 * crest) * (1.0 - smoothstep(0.86, 1.0, absf(u)))
			image.set_pixel(x, y, ink)
	texture = ImageTexture.create_from_image(image)
	bloom = GradientTexture2D.new()
	bloom.width = 64
	bloom.height = 64
	bloom.fill = GradientTexture2D.FILL_RADIAL
	bloom.fill_from = Vector2(0.5, 0.5)
	bloom.fill_to = Vector2(1.0, 0.5)
	var glow := Gradient.new()
	glow.offsets = PackedFloat32Array([0.0, 0.18, 0.48, 0.76, 1.0])
	glow.colors = PackedColorArray([Color("#d8faff"), Color("#9be9ffdb"), Color("#48caff88"), Color("#378efa27"), Color("#378efa00")])
	bloom.gradient = glow

func draw(layer: CanvasItem, foot: Vector2, tip: Vector2, phase: float) -> void:
	var envelope := smoothstep(0.07, 0.19, phase) * (1.0 - smoothstep(0.43, 0.54, phase))
	if envelope < 0.001:
		return
	for i in 11:
		var angle := TAU * i / 11.0 + 0.21
		var orbit := Vector2.from_angle(angle)
		var start := foot + orbit * Vector2(76.0 + i % 3 * 11.0, 31.0 + i % 3 * 10.0) - Vector2(0, 11.0 * (i % 4))
		var t := clampf((phase - 0.03 - 0.036 * (i % 4)) / 0.38, 0, 1)
		var fade := sin(PI * t) * envelope * (0.78 + 0.22 * cos(i * 2.4))
		if fade < 0.003:
			continue
		var dir := start.direction_to(tip)
		var across := dir.orthogonal()
		var flip := 1.0 if i % 2 == 0 else -1.0
		var drift := orbit * (7.0 * sin(PI * t)) + across * flip * sin(PI * t) * 2.4
		var head := start.lerp(tip, smoothstep(0.0, 1.0, t)) + drift
		var tail := start.lerp(tip, smoothstep(0.0, 1.0, maxf(0.0, t - 0.12)))
		var length_px := clampf(head.distance_to(tail), 5.0, 31.0)
		var width := (8.2 + 1.1 * (i % 3)) * (0.8 + 0.2 * fade)
		var fog_center := head - dir * length_px * 0.43
		layer.draw_set_transform(fog_center, dir.angle())
		var fog := Vector2(length_px + 17.0, width * 2.9)
		layer.draw_texture_rect(bloom, Rect2(-fog * 0.5, fog), false, Color(1,1,1,fade * 0.58))
		layer.draw_set_transform(Vector2.ZERO)
		var left := Vector2.ZERO
		var right := Vector2.ZERO
		for n in 13:
			var v := n / 12.0
			var bend := flip * width * (0.31 * sin(TAU * v + 2.8 * t + i * 0.43) + 0.36 * sin(PI * v))
			var center := head - dir * ((1.0 - v) * length_px) + across * bend
			var next_left := center - across * width
			var next_right := center + across * width
			if n > 0:
				var previous_v := (n - 1) / 12.0
				var uv := PackedVector2Array([Vector2(0, previous_v), Vector2(1, previous_v), Vector2(1, v), Vector2(0, v)])
				layer.draw_primitive(PackedVector2Array([left, right, next_right, next_left]), PackedColorArray([Color(1,1,1,fade)]), uv, texture)
			left = next_left
			right = next_right
