extends MeshInstance2D
## The two ends of the luminous stone edge in world space, after the visible pose is sampled.
## Store the sweep, not the actor transform, so old light stays where the blade passed.
const FADE_SECONDS := 0.155
const SKILL_FADE_SECONDS := 0.12
const WIDTH_SCALE := 1.30
const StrokeWidth := preload("res://scripts/trail_stroke_width.gd")
const SKILL_LIGHT_FLOOR := 0.06
const STROKE_OPEN := 0.055
const STROKE_CLOSE := 0.278

const GLOW_SHADER := """
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform vec4 mist : source_color = vec4(0.11, 0.53, 1.0, 1.0);
uniform vec4 stone : source_color = vec4(0.22, 0.79, 1.0, 1.0);
uniform vec4 glint : source_color = vec4(0.77, 0.98, 1.0, 1.0);
void fragment() {
	float fresh = clamp(UV.y, 0.0, 1.0);
	float edge = UV.x;
	float soft = exp(-10.5 * (edge - 0.53) * (edge - 0.53));
	float body = exp(-38.0 * (edge - 0.59) * (edge - 0.59));
	float ridge = exp(-230.0 * (edge - 0.72) * (edge - 0.72));
	float edge_fade = smoothstep(0.0, 0.18, edge) * (1.0 - smoothstep(0.82, 1.0, edge));
	vec3 light = mix(mist.rgb, stone.rgb, body * (0.52 + 0.48 * fresh));
	light = mix(light, glint.rgb, ridge * (0.35 + 0.6 * fresh));
	float fade = edge_fade * smoothstep(0.0, 0.96, fresh) * COLOR.a;
	float cover = (0.09 * soft + 0.52 * body + 0.28 * ridge) * fade;
	float radiance = (0.20 * soft + 0.62 * body + 0.34 * ridge) * fade;
	COLOR = vec4(light * radiance, cover);
}
"""

var readable_basic := false
var times: Array[float] = []
var edges: Array[Vector3] = []
var tips: Array[Vector3] = []
var energy: Array[float] = []
var stroke_starts: Array[float] = []
var distances: Array[float] = []
var emitting := false
var ribbon := ImmediateMesh.new()
var projection: Callable
var clock := 0.0
var dirty := false
var action := -1
var skill := false
var previous_tip := Vector3.INF

static var glow_program: Shader

static func _glow_material() -> ShaderMaterial:
	if glow_program == null:
		glow_program = Shader.new()
		glow_program.code = GLOW_SHADER
	var result := ShaderMaterial.new()
	result.shader = glow_program
	return result

# A ColorRect compiles a different GLES variant. Submit the same vertex
# format as the live sweep in the existing offscreen preparation pass.
static func prime(target: SubViewport) -> void:
	var strip := ImmediateMesh.new()
	strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for uv in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
		strip.surface_set_color(Color.WHITE)
		strip.surface_set_uv(uv)
		strip.surface_add_vertex_2d(uv * Vector2(target.size))
	strip.surface_end()
	var probe := MeshInstance2D.new()
	probe.mesh = strip
	probe.material = _glow_material()
	target.add_child(probe)

func _ready() -> void:
	material = _glow_material()
	mesh = ribbon
	hide()

func clear_history() -> void:
	times.clear()
	edges.clear()
	tips.clear()
	energy.clear()
	stroke_starts.clear()
	distances.clear()
	emitting = false
	previous_tip = Vector3.INF
	ribbon.clear_surfaces()
	hide()

func sample(now: float, action_id: int, phase: float, blade: PackedVector3Array, is_skill: bool, from_impact: float, sweep_age := -1.0) -> void:
	if now < clock or action_id != action or is_skill != skill:
		clear_history()
	var elapsed := now - clock
	skill = is_skill
	action = action_id
	clock = now
	var lifetime := SKILL_FADE_SECONDS if skill else (.17 if readable_basic else FADE_SECONDS)
	while not times.is_empty() and now - times[0] > lifetime:
		times.pop_front()
		edges.pop_front()
		tips.pop_front()
		energy.pop_front()
		stroke_starts.pop_front()
		distances.pop_front()
	if blade.size() == 2 and elapsed > 0.00001:
		var strength := -1.0
		if skill:
			# Use the speed of the luminous stone edge, in its own lengths per second.
			# Keep the lift, the slow recovery and the return to guard free of ribbons.
			if previous_tip.is_finite() and from_impact > -0.34 and from_impact < 1.32:
				var edge_length := maxf(blade[1].distance_to(blade[0]), 0.001)
				var speed := previous_tip.distance_to(blade[1]) / (elapsed * edge_length)
				var gate := smoothstep(-0.34,-0.16,from_impact) * (1.0-smoothstep(1.15,1.32,from_impact))
				strength = gate * smoothstep(41.0,132.0,speed)
		elif sweep_age >= 0.0:
			if sweep_age >= .157 and sweep_age <= .38:
				strength = smoothstep(.157,.193,sweep_age)*(1.0-smoothstep(.327,.38,sweep_age))
		elif readable_basic and phase >= .025 and phase <= .47:
			strength = smoothstep(.025, .13, phase) * (1.0 - .12*smoothstep(.38, .47, phase))
		elif phase >= STROKE_OPEN and phase <= STROKE_CLOSE:
			strength = smoothstep(STROKE_OPEN, 0.14, phase)
		previous_tip = blade[1]
		# A lull between combo sweeps may be almost transparent rather than
		# exactly zero. Each returning visible stroke starts a separate strip.
		var lit := strength > SKILL_LIGHT_FLOOR if skill else strength >= 0.0
		if lit:
			var continuing := emitting and not times.is_empty() and now-times[-1] <= lifetime
			stroke_starts.append(stroke_starts[-1] if continuing else now)
			distances.append(distances[-1]+tips[-1].distance_to(blade[1]) if continuing else 0.0)
			times.append(now)
			edges.append(blade[0])
			tips.append(blade[1])
			energy.append(strength)
			emitting = true
		else:
			emitting = false
	elif blade.size() != 2:
		emitting = false
	if (not times.is_empty() or visible) and not dirty:
		dirty = true
		_rebuild.call_deferred()

func _rebuild() -> void:
	dirty = false
	if not is_inside_tree():
		return
	ribbon.clear_surfaces()
	visible = times.size() > 1
	if not visible:
		return
	var lifetime := SKILL_FADE_SECONDS if skill else (.17 if readable_basic else FADE_SECONDS)
	var first := 0
	while first < times.size():
		var last := first
		while last + 1 < times.size() and stroke_starts[last+1] == stroke_starts[first]:
			last += 1
		if first < last:
			_draw_stroke(first, last, lifetime)
		first = last + 1

func _draw_stroke(first: int, last: int, lifetime: float) -> void:
	var duration := times[last] - stroke_starts[last]
	var ended := last < times.size()-1 or not emitting
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(first,last):
		var prev := maxi(first, i - 1)
		var following := mini(last, i + 2)
		for step in (4 if i == last - 1 else 3):
			var t := step / 3.0
			var root := edges[i].cubic_interpolate(edges[i+1], edges[prev], edges[following], t)
			var point := tips[i].cubic_interpolate(tips[i+1], tips[prev], tips[following], t)
			var fresh := clampf(1.0 - (clock - lerpf(times[i], times[i+1], t)) / lifetime, 0.0, 1.0)
			var opacity := lerpf(energy[i], energy[i+1], t)
			var width := point - root
			var center := root + 0.66 * width
			if readable_basic and not skill:
				center += width * .38
				width *= 1.63
			var distance := lerpf(distances[i], distances[i+1], t)
			var spread := StrokeWidth.multiplier(distance, distances[last], duration, ended)
			var half_width := width * lerpf(0.45, 0.92, fresh) * WIDTH_SCALE * spread
			ribbon.surface_set_color(Color(1,1,1,opacity))
			ribbon.surface_set_uv(Vector2(0.0,fresh))
			var low: Vector2 = projection.call(center-half_width)
			ribbon.surface_add_vertex_2d(low)
			ribbon.surface_set_color(Color(1,1,1,opacity))
			ribbon.surface_set_uv(Vector2(1.0,fresh))
			var high: Vector2 = projection.call(center+half_width)
			ribbon.surface_add_vertex_2d(high)
	ribbon.surface_end()
