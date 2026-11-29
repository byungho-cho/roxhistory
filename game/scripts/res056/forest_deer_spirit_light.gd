extends RefCounted
## The existing forest-deer cast supplies its own timing and projected positions.
const JADE := Color("#30c8a5")
const MINT := Color("#a0ffdc")
const PEARL := Color("#fff4ce")
const WAKE_SECONDS := 0.53
const WAKE_WIDTH_SCALE := 1.30
const StrokeWidth := preload("./trail_stroke_width.gd")
const Contact := preload("./contact_gradient.gd")

var soft := Contact.make_contact_glow()
var silk: Texture2D

func _init() -> void:
	# Paint a continuous cross section. The transparent skirts and slightly
	# wandering inner strands follow the actual trail when it is projected.
	var image := Image.create_empty(256, 96, false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		var v := 2.0 * (y + 0.5) / image.get_height() - 1.0
		for x in image.get_width():
			var u := (x + 0.5) / image.get_width()
			var center := 0.18*sin(TAU*(u*0.89-0.13)) + 0.04*sin(TAU*(u*1.82+0.08))
			var second := center - 0.42*pow(sin(PI*u), 0.8) + 0.10*sin(TAU*u)
			var mist := exp(-4.4 * pow(v - center, 2.0))
			var body := exp(-22.0 * pow(v - center, 2.0))
			var core := exp(-133.0 * pow(v - center, 2.0))
			var strand := exp(-84.0 * pow(v - second, 2.0)) * pow(sin(PI * u),0.66)
			var shore := 1.0 - smoothstep(0.73, 0.99, absf(v))
			var alpha := (0.20*mist + 0.26*body + 0.53*core + 0.32*strand) * shore
			var tint := JADE.lerp(MINT, clampf(0.71*body + 0.67*strand,0.0,1.0))
			tint = tint.lerp(PEARL, core * (0.44 + 0.50*u))
			image.set_pixel(x, y, Color(tint, clampf(alpha, 0.0, 1.0)))
	image.generate_mipmaps()
	silk = ImageTexture.create_from_image(image)

func glow(layer: Node2D, center: Vector2, size: Vector2, tint: Color, alpha: float) -> void:
	if alpha > 0.002:
		layer.draw_texture_rect(soft, Rect2(center-size*0.5, size), false, Color(tint, alpha))

func draw_cast(layer: Node2D, hoof: Vector2, tip: Vector2, progress: float, armed: bool,
		wake: Array, clock: float, parry_clock: float, ring: Texture2D) -> void:
	var release := 1.0-smoothstep(0.02, 0.33, parry_clock) if parry_clock >= 0.0 else 1.0
	if wake.size() >= 2 and release > 0.0:
		draw_wake(layer, wake, clock, release)
	if progress < 0.0:
		return
	if progress >= 1.0:
		if armed:
			glow(layer, tip, Vector2(39, 29), JADE, 0.67)
			glow(layer, tip, Vector2(15, 10), PEARL, 0.82)
		return

	# Retain the native floor warning, contraction and final hold.
	var power := smoothstep(0.01, 0.20, progress)
	var contraction := lerpf(1.0, 0.04, smoothstep(0.07, 0.65, progress))
	var ring_fade := power * (1.0-smoothstep(0.59, 0.68, progress))
	var extent := Vector2(68, 26) * contraction
	glow(layer, hoof, extent*1.47, JADE, ring_fade*0.45)
	layer.draw_texture_rect(ring, Rect2(hoof-extent*0.5,extent), false, Color(MINT, ring_fade*0.73))
	for i in 7:
		var angle := i*2.39996 + progress*1.12
		var pos := hoof + Vector2(cos(angle), sin(angle)*0.32)*contraction*(36.0+float(i%3)*8.0)
		glow(layer, pos, Vector2(11, 7), MINT, ring_fade*(0.32+0.18*sin(i*1.7+progress*7.0)))
	var focus := smoothstep(0.56, 0.66, progress)
	var crest := 1.0 + 0.28*smoothstep(0.94, 1.0, progress)
	glow(layer, hoof, Vector2(44, 29)*crest, JADE, focus*0.62)
	glow(layer, hoof, Vector2(24, 14)*crest, MINT, focus*0.81)
	glow(layer, hoof, Vector2(10, 7)*crest, PEARL, focus*0.83)

func draw_wake(layer: Node2D, wake: Array, clock: float, release: float, compact := false) -> void:
	if wake.size() < 2 or release <= 0.0:
		return
	var points := PackedVector2Array()
	var stamps := PackedFloat64Array()
	var lengths := PackedFloat32Array()
	var total := 0.0
	for i in wake.size()-1:
		var a: Vector2 = wake[i].tip
		var b: Vector2 = wake[i+1].tip
		var prev: Vector2 = wake[maxi(0,i-1)].tip
		var next: Vector2 = wake[mini(wake.size()-1,i+2)].tip
		var steps := clampi(ceili(a.distance_to(b)/2.4), 1, 14)
		for k in range(0 if i == 0 else 1, steps+1):
			var f := float(k)/steps
			var pos := a.cubic_interpolate(b, prev, next, f)
			if not points.is_empty():
				var step_distance := pos.distance_to(points[-1])
				if step_distance < 0.015:
					continue
				total += step_distance
			points.append(pos)
			stamps.append(lerpf(float(wake[i].at), float(wake[i+1].at), f))
			lengths.append(total)
	if total < 1.0:
		return

	var prior_low := Vector2.ZERO
	var prior_high := Vector2.ZERO
	var prior_u := 0.0
	var prior_color := Color.TRANSPARENT
	var first_distance := float(wake[0].distance)
	var distance_span := float(wake[-1].distance) - first_distance
	var duration := float(wake[-1].at)-float(wake[-1].stroke_start)
	var ended := clock-float(wake[-1].at)>0.12
	for i in points.size():
		var u := lengths[i]/total
		var age := clock-stamps[i]
		var fade := 1.0-smoothstep(0.02, WAKE_SECONDS, age)
		var axis := points[mini(i+1,points.size()-1)] - points[maxi(i-1,0)]
		var normal := axis.normalized().orthogonal()
		var tail := smoothstep(0.0, 0.32, u)
		if compact:
			tail = smoothstep(0.0, 0.21, u)
		var cap := smoothstep(0.0, minf(0.22, 7.0/total), 1.0-u)
		var width := lerpf(2.5, 15.6, pow(tail,0.62)) * lerpf(0.48,1.0,cap) * WAKE_WIDTH_SCALE
		width *= StrokeWidth.multiplier(first_distance + u*distance_span, float(wake[-1].distance), duration, ended)
		if compact:
			width = minf(width, 1.7 + total*.24)
		var drift := (1.0-fade)*tail*sin(PI*u)*1.8
		var center := points[i] + normal*drift
		var low := center-normal*width
		var high := center+normal*width
		var alpha := release*fade*lerpf(0.0,1.0,tail)*lerpf(0.12,1.0,cap)*smoothstep(1.0, 8.0, total)
		var color := Color(1.0,1.0,1.0,alpha)
		if i > 0:
			layer.draw_primitive(PackedVector2Array([prior_low,low,high,prior_high]),
				PackedColorArray([prior_color,color,color,prior_color]),
				PackedVector2Array([Vector2(prior_u,0),Vector2(u,0),Vector2(u,1),Vector2(prior_u,1)]),silk)
		prior_low = low
		prior_high = high
		prior_color = color
		prior_u = u
	# The crest belongs to the moving antlers. Leave the older light to dissolve on its own.
	var head_fade := (1.0-smoothstep(0.016,0.12,clock-stamps[-1])) * release * smoothstep(3.0,16.0,total)
	if compact:
		layer.draw_set_transform(points[-1],(points[-1]-points[-2]).angle(),Vector2.ONE)
		glow(layer, Vector2(-2,0), Vector2(17,9), MINT, head_fade*.62)
		glow(layer, Vector2.ZERO, Vector2(8,4.5), PEARL, head_fade*.82)
		layer.draw_set_transform(Vector2.ZERO)
		return
	glow(layer, points[-1], Vector2(29,22), MINT, head_fade*0.47)
	glow(layer, points[-1], Vector2(10,7), PEARL, head_fade*0.74)
