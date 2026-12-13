extends Node2D
## Presentation only: models, attack power, recipient range and buff timers are untouched.

const VEIL_SHADER := preload("res://scripts/saebom_approved/rally_golden_veil.gdshader")
const GROUP_DURATION := 1.55
const MAX_ALLIES := 5

var _blank: Texture2D
var _group: Sprite2D
var _shells: Array[Sprite2D] = []
var _shell_time := PackedFloat32Array()
var _group_age := GROUP_DURATION
var _sim_clock := 0.0
var _group_origin := Vector2.ZERO
var _group_span := Vector2.ZERO
var _requested_group := false
var landed_at := -INF
var recipient_ids: Array = []
var stable_heights:Dictionary={}
var approved_mode:=false
var full_body := false
func begin_cast()->void:
	landed_at=-INF
	for shell in _shells:shell.hide()
func land(now:float)->void:landed_at=now
func cancel_presentation()->void:
	landed_at=-INF
	for shell in _shells:shell.hide()

func configure(ground_z: int, shell_z: int) -> void:
	if _group != null:
		return
	var white := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	white.fill(Color.WHITE)
	_blank = ImageTexture.create_from_image(white)
	_group = _new_surface("PartyRallyWave", true, ground_z, 0.0)
	for i in MAX_ALLIES:
		_shells.append(_new_surface("RallyVeil%d" % i, false, shell_z, float(i) * 1.7))
		_shell_time.append(0.0)

func _new_surface(surface_name: String, is_group: bool, layer: int, seed: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = surface_name
	sprite.texture = _blank
	sprite.z_index = layer
	var mat := ShaderMaterial.new()
	mat.shader = VEIL_SHADER
	mat.set_shader_parameter("group_cast", is_group)
	mat.set_shader_parameter("phase", seed)
	sprite.material = mat
	sprite.hide()
	add_child(sprite)
	return sprite

func launch(feet: PackedVector2Array, origin: Vector2) -> void:
	if _group == null or feet.is_empty() or not origin.is_finite():
		return
	var min_pos := origin
	var max_pos := origin
	for point in feet:
		if point.is_finite():
			min_pos = min_pos.min(point)
			max_pos = max_pos.max(point)
	_group_span = ((max_pos - min_pos) + Vector2(166.0, 115.0)).clamp(Vector2(168.0, 132.0), Vector2(586.0, 372.0))
	_group_origin = (min_pos + max_pos) * 0.5 - Vector2(0, _group_span.y * .08)
	_group_age = 0.0
	_requested_group = not approved_mode # v39 has individual spheres only.

func present(delta: float, feet: PackedVector2Array, heads: PackedVector2Array,
		remaining: PackedFloat32Array, detail: int, game_clock:=0.0, away:=0) -> void:
	if _group == null:
		return
	var step := maxf(0.0, delta)
	_sim_clock = fmod(_sim_clock + step, 360.0)
	_group_age += step
	var group_alpha := smoothstep(0.0, .15, _group_age) * (1.0 - smoothstep(.89, GROUP_DURATION, _group_age))
	_group.visible = _requested_group and group_alpha > .001 and detail == 0
	if _group.visible:
		_group.position = _group_origin
		_group.scale = Vector2(_group_span.x / .85, _group_span.y * 1.43 / .86)
		var group_mat := _group.material as ShaderMaterial
		group_mat.set_shader_parameter("strength", group_alpha * .86)
		group_mat.set_shader_parameter("flow_clock", _sim_clock)
		group_mat.set_shader_parameter("arrival", _group_age / GROUP_DURATION)
	if _group_age >= GROUP_DURATION:
		_requested_group = false
	for i in _shells.size():
		var shell := _shells[i]
		if (away & (1 << i)) == 0 and not stable_heights.has(i) and i < remaining.size() and remaining[i] > 0. and i<feet.size() and i<heads.size() and heads[i].is_finite():
			stable_heights[i]=clampf(feet[i].y-heads[i].y+20.,82.,125.)*1.1
		var active := i < remaining.size() and i < feet.size() and i < heads.size() and remaining[i] > 0.0 and feet[i].is_finite()
		# No separate hold timer: the shell follows the existing buff for its entire duration.
		if not active:
			_shell_time[i] = 0.0
			shell.hide()
			continue
		_shell_time[i] += step
		var fade:float=1.0 if not approved_mode else smoothstep(landed_at+.5,landed_at+1.1,game_clock) if is_finite(landed_at) else 0.0
		shell.visible = (away & (1 << i)) == 0 and detail < 2 and fade>0.0
		if not shell.visible:
			continue
		var height:float=stable_heights.get(i,110.)
		shell.position = feet[i] - Vector2(0.0, height * .5 - 4.0)
		shell.scale = Vector2.ONE*height
		if approved_mode and not full_body and i < recipient_ids.size():
			var offset := float({"hangyeol":.28,"han":.28,"uram":.30,"saebom":.345}.get(recipient_ids[i],.32))
			shell.position = feet[i] - Vector2(0.,height*offset)
			shell.scale *= 1.44
		if not approved_mode:
			height=clampf(feet[i].y-heads[i].y,65.,121.) if heads[i].is_finite() else 89.
			shell.position=feet[i]-Vector2(0,(height+16.)*.5-6.)
			shell.scale=Vector2(clampf(height*.81,69.,106.),height+16.)
		if full_body:
			var top := minf(heads[i].y-18., feet[i].y-80.)
			height = feet[i].y-top+10.
			shell.position = Vector2(feet[i].x, (top+feet[i].y+10.)*.5)
			shell.scale = Vector2(maxf(70.,height*.82),height)
		var mat := shell.material as ShaderMaterial
		mat.set_shader_parameter("flow_clock", _sim_clock)
		mat.set_shader_parameter("strength", (.73 if detail == 0 else .50) * fade)
		if not approved_mode:mat.set_shader_parameter("strength",(.73 if detail==0 else .50)*smoothstep(0.,.23,_shell_time[i]))

func clear() -> void:
	landed_at=-INF;stable_heights.clear()
	_group_age = GROUP_DURATION
	_requested_group = false
	if _group != null:
		_group.hide()
	for i in _shells.size():
		_shells[i].hide()
		_shell_time[i] = 0.0
