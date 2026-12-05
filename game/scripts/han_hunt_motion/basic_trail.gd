extends Node2D

const Han := preload("res://battlefield_reset/han_motion/han_motion_viewer.gd")

const AUTHORED_SPAN := 1.56
const CONTACT := .51
const SOUND := .29
const TRACE_BEGIN := .245
const TRACE_END := .50
const TRACE_FINISH := .99

var samples := PackedVector2Array()
var origin := Vector2.ZERO
var last_frame := -1
var ribbons: Array[Line2D] = []


func _ready() -> void:
	var taper := Curve.new()
	taper.add_point(Vector2(0., .12))
	taper.add_point(Vector2(.42, .70))
	taper.add_point(Vector2(.78, 1.))
	taper.add_point(Vector2(1., .49))
	for tint in [Color(.22, .65, 1.), Color(.28, .84, 1.), Color(.67, .95, 1.), Color.WHITE]:
		var ribbon := Line2D.new()
		ribbon.joint_mode = Line2D.LINE_JOINT_ROUND
		ribbon.begin_cap_mode = Line2D.LINE_CAP_ROUND
		ribbon.end_cap_mode = Line2D.LINE_CAP_ROUND
		ribbon.antialiased = true
		ribbon.width_curve = taper
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0., .25, .72, 1.])
		fade.colors = PackedColorArray([Color(tint, .01), Color(tint, .48), tint, Color(tint, .92)])
		ribbon.gradient = fade
		add_child(ribbon)
		ribbons.append(ribbon)


static func span(attack_period: float) -> float:
	return minf(AUTHORED_SPAN, attack_period - .11)


static func phase(age: float, duration: float) -> float:
	return age * AUTHORED_SPAN / maxf(.001, duration)


func sample_weapon(age: float, model: Han, project: Callable) -> void:
	var weapon_tip := model.approved_weapon.to_global(Han.APPROVED_BLADE_TIP)
	var spine := model.bone_world(model.rig.find_bone("Spine")).origin
	sample(age, project.call(weapon_tip), project.call(spine))


func sample(age: float, tip: Vector2, torso: Vector2) -> void:
	var frame := Engine.get_process_frames()
	if age < TRACE_BEGIN or age >= TRACE_FINISH:
		clear()
		return
	if age < TRACE_END and last_frame != frame:
		last_frame = frame
		if samples.is_empty():
			origin = torso
		var reach := lerpf(1., 1.5, smoothstep(TRACE_BEGIN, .33, age))
		var extended := origin + (tip - origin) * reach
		if samples.is_empty() or extended.distance_squared_to(samples[-1]) > 1.:
			samples.append(extended)
			var path := _rounded_tip_path()
			for ribbon in ribbons:
				ribbon.points = path
	var flash := smoothstep(.29, .39, age) * (1. - smoothstep(.47, .60, age))
	var decay := 1. - smoothstep(.54, TRACE_FINISH, age)
	var width := lerpf(4.1, 6.3, smoothstep(.32, .54, age))
	ribbons[0].width = width * (2.6 + .9 * flash)
	ribbons[0].modulate.a = decay * (.07 + .13 * flash)
	ribbons[1].width = width * (1.55 + .28 * flash)
	ribbons[1].modulate.a = decay * (.22 + .34 * flash)
	ribbons[2].width = width
	ribbons[2].modulate.a = decay * (.82 + .18 * flash)
	ribbons[3].width = width * (.19 + .29 * flash)
	ribbons[3].modulate.a = decay * (.15 + .85 * flash)


func clear() -> void:
	if samples.is_empty():
		return
	samples.clear()
	last_frame = -1
	for ribbon in ribbons:
		ribbon.clear_points()


func _rounded_tip_path() -> PackedVector2Array:
	if samples.size() < 3:
		return samples
	var path := PackedVector2Array([samples[0]])
	var start := samples[0]
	for i in range(1, samples.size() - 1):
		var corner := samples[i]
		var finish := corner.lerp(samples[i + 1], .5) if i < samples.size() - 2 else samples[i + 1]
		for step in range(1, 9):
			var u := float(step) / 8.
			path.append(start.lerp(corner, u).lerp(corner.lerp(finish, u), u))
		start = finish
	return path
