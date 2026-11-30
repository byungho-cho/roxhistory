extends RefCounted

const SHIELD := preload("res://assets/characters/res060/uram-shield-echo.png")
const BASH_TRAVEL := 8.0 / 30.0
const TAUNT_TRAVEL := 1.025
const TAUNT_ANGLE := deg_to_rad(17.0)

static func draw_bash(layer: Node2D, glow: Texture2D, from: Vector2, contact: Vector2, age: float) -> void:
	if age < -BASH_TRAVEL or age > .25:
		return
	if age < 0.0:
		var t := 1.0 + age / BASH_TRAVEL
		var travel := t * (1.65 - .65 * t)
		var size := lerpf(.9, 1.3, smoothstep(0.0, .25, t)) if t < .25 else lerpf(1.3, .8, smoothstep(.25, 1.0, t))
		var point := from.lerp(contact, travel) - from.direction_to(contact) * (11.0 * travel)
		point.y -= 3.0 * sin(t * PI)
		_echo(layer, point, Vector2(37.0, 65.0) * size, lerpf(.53, .4, t))
	else:
		_burst(layer, glow, contact, age / .25, 28.0)

static func draw_taunt(layer: Node2D, glow: Texture2D, feet: Vector2, forward: Vector2, reach: float, age: float) -> void:
	for lane in range(-3, 4):
		var side := absf(lane) / 3.0
		var travel := (age - absf(lane) * .009) / TAUNT_TRAVEL
		var burst_at := .735 + .026 * absf(lane) + .010 * (lane + 3)
		if travel < 0.0 or travel >= burst_at + .30:
			continue
		var t := minf(travel, burst_at)
		var distance := reach * .70 * (1.0 - .15 * side)
		var point := feet + forward.rotated(lane * TAUNT_ANGLE) * distance * (t + .22 * t * (1.0 - t)) / burst_at
		point.y -= 11.0 + 18.0 * sin(minf(t * 2.35, 1.0) * PI * .5)
		var scale := lerpf(.52, 1.23, smoothstep(0.0, .34, t)) if t < .34 else lerpf(1.23, .81, smoothstep(.34, 1.0, t))
		var opacity := smoothstep(0.0, .095, travel) * (1.0 - smoothstep(burst_at, burst_at + .105, travel))
		_echo(layer, point, Vector2(28, 49) * scale * (1.0 - side * .22), opacity * .76)
		if travel >= burst_at:
			_burst(layer, glow, point, (travel - burst_at) / .30, 24.0 * (1.0 - side * .14))

static func _echo(layer: Node2D, at: Vector2, extent: Vector2, alpha: float) -> void:
	layer.draw_texture_rect(SHIELD, Rect2(at - extent * .5, extent), false, Color(1.0, .88, .66, alpha))

static func _burst(layer: Node2D, glow: Texture2D, at: Vector2, phase: float, radius: float) -> void:
	var power := (1.0 - smoothstep(0.0, 1.0, phase)) * .93
	var extent := Vector2.ONE * radius * (1.0 + phase)
	layer.draw_texture_rect(glow, Rect2(at - extent, extent * 2.0), false, Color(1.0, .48, .095, power))
	for spark in 9:
		var heading := Vector2.from_angle(spark * TAU / 9.0 + .2)
		var point := at + heading * phase * radius * (1.1 + .14 * (spark % 3))
		layer.draw_line(point, point + heading * (3.0 + power * 5.0), Color(1.0, .81, .39, power), 1.35, true)
