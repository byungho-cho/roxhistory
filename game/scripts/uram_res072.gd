extends RefCounted
## Timings and layers from RES-072, registered on the live battle actors.

const Art := preload("res://assets/characters/res072/frames.gd")
const NOTICE := preload("res://assets/characters/res072/notice.png")
const BADGE := preload("res://assets/characters/res072/taunt-badge.png")
const WAVE_SHADER := preload("res://scripts/uram_res072_wave.gdshader")
const WAVE_CENTER := Vector2(880.0, 420.0)
const BULL_HEAD := preload("res://assets/characters/res072/jingak-head.res")
const BASIC_END := 49.0 / 30.0
const BASIC_RELEASE := 18.0 / 30.0
const BASIC_CONTACT := 24.0 / 30.0
const TAUNT_CONTACT := 66.0 / 30.0
const TAUNT_SETTLE := 21.0 / 30.0
const TAUNT_SECONDS := 20.0
const TAUNT_END := 87.0 / 30.0
const PARRY_HINT := 0.5
const PARRY_SHOVE := 0.3

var basic := {}
var taunt := {}
var parry := {}
var wave: ColorRect


func install(parent: Node2D) -> void:
	wave = ColorRect.new()
	wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave.size = WAVE_CENTER * 2.0
	wave.z_index = parent.z_index - 1
	var shader_material := ShaderMaterial.new()
	shader_material.shader = WAVE_SHADER
	wave.material = shader_material
	wave.hide()
	parent.get_parent().add_child(wave)


func clear() -> void:
	basic.clear()
	taunt.clear()
	parry.clear()
	if is_instance_valid(wave):
		wave.hide()


func sync_wave(now: float) -> void:
	var age := now - float(parry.get("hit_at", INF)) - PARRY_SHOVE
	var frame := _frame(age)
	wave.visible = frame >= 0 and frame < Art.SHOCK_DUST_FRAMES.size()
	if not wave.visible:
		return
	var visual_scale: float = parry.scale
	wave.position = Vector2(parry.wave_origin) - WAVE_CENTER * visual_scale
	wave.scale = Vector2.ONE * visual_scale
	var shader_material := wave.material as ShaderMaterial
	shader_material.set_shader_parameter("age", frame / 30.0)
	shader_material.set_shader_parameter("facing", float(parry.sign_x))


func draw(canvas: CanvasItem, now: float, shield: Vector2, waist: Vector2, foot: Vector2) -> void:
	if not basic.is_empty():
		var visual_scale: float = basic.scale
		var frame := _frame(now - float(basic.at))
		var sign_x: float = basic.sign_x
		var origin: Vector2 = basic.get("origin", shield + Vector2(0, 5 * visual_scale))
		var endpoint: Vector2 = basic.point
		_draw_frame(canvas, Art.BASIC_SHIELD_TEXTURES, Art.BASIC_SHIELD_FRAMES, frame - 12, shield, visual_scale, sign_x)
		_draw_bull_head(canvas, (now-float(basic.at)-BASIC_RELEASE)*30., origin, endpoint, visual_scale, sign_x, float(basic.get("range_px",0.)))
		if basic.has("hit_at"):
			_draw_frame(canvas, Art.BASIC_HIT_TEXTURES, Art.BASIC_HIT_FRAMES, _frame(now - float(basic.hit_at)), endpoint, visual_scale, sign_x)
	if not taunt.is_empty():
		var visual_scale: float = taunt.scale
		var frame := _frame(now - float(taunt.at))
		var sign_x: float = taunt.sign_x
		var reference_end := Vector2(10.0 * sign_x, -109.692) * visual_scale
		var path: Vector2 = taunt.point - waist - reference_end
		_draw_frame(canvas, Art.TAUNT_SPIRIT_TEXTURES, Art.TAUNT_SPIRIT_FRAMES, frame - 11, waist, visual_scale, sign_x, path)
		if taunt.has("hit_at"):
			_draw_frame(canvas, Art.TAUNT_HIT_TEXTURES, Art.TAUNT_HIT_FRAMES, _frame(now - float(taunt.hit_at)), taunt.point, visual_scale, sign_x)
	if not parry.is_empty():
		var visual_scale: float = parry.scale
		var contact: float = parry.get("hit_at", parry.expected_contact)
		var phase := now - contact
		var sign_x: float = parry.sign_x
		var success: bool = parry.has("hit_at")
		var ghost_frame := _frame(phase + PARRY_HINT)
		var dims: Array = Art.PARRY_SUCCESS_FRAMES if success else Art.PARRY_MISS_FRAMES
		var texture: Array = Art.PARRY_SUCCESS_TEXTURES if success else Art.PARRY_MISS_TEXTURES
		if success:
			_draw_frame(canvas, Art.PARRY_GLINT_TEXTURES, Art.PARRY_GLINT_FRAMES, _frame(phase), parry.contact_point, visual_scale, sign_x)
			_draw_frame(canvas, Art.SHOCK_DUST_TEXTURES, Art.SHOCK_DUST_FRAMES, _frame(phase - PARRY_SHOVE), parry.wave_origin, visual_scale, sign_x)
		_draw_frame(canvas, texture, dims, ghost_frame, foot, visual_scale, sign_x)


func _draw_bull_head(canvas: CanvasItem, flight: float, launch: Vector2, target: Vector2, scale_factor: float, facing: float, range_px: float) -> void:
	if flight < 0. or flight >= 18.:
		return
	var ray := target-launch
	var reach := ray.length()
	if reach < 1. or range_px <= reach: return
	var direction := ray/reach
	var u := clampf(flight/6.,0.,1.)
	var exit_u := clampf((flight-6.)/12.,0.,1.)
	var distance_px := reach * u*(.82+.18*u)
	# Carry the release velocity through impact and ease off toward the exit.
	var tangent := minf(reach*2.*1.18,1.85*(range_px-reach))
	distance_px += exit_u*(tangent+(range_px-reach-tangent)*exit_u)
	var progress := clampf(distance_px/range_px,0.,1.)
	var size_curve := progress*(1.46-.46*progress)
	var width := scale_factor*lerpf(25.6,276.,size_curve)
	var size := Vector2(width,width*301./384.)
	var muzzle := Vector2(.80,.84)
	var aim_angle := atan2(direction.y,absf(direction.x))-.57
	var tip := launch+direction*distance_px
	canvas.draw_set_transform(tip,aim_angle*facing,Vector2(facing,1.))
	var wake := smoothstep(0.,3.8,flight)*(1.-smoothstep(.51,.97,progress))
	for lane in 3:
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for j in 12:
			var t := j/11.
			var curl := sin(4.4*t+.22*flight+lane)*.052*t
			var behind := minf(distance_px*.68,width*.68)*t
			points.append(Vector2(-width*.44-behind,size.y*(-.41+.13*lane+curl)-behind*.34))
			colors.append(Color(1.,.57+.075*lane,.24,.42*wake*sin(PI*t)*(1.-.35*t)))
		canvas.draw_polyline_colors(points,colors,maxf(.8,width*.021),true)
	_draw_jingak_surface(canvas,size,muzzle,flight,progress)
	canvas.draw_set_transform(Vector2.ZERO)

# Warp and dissolve the rear of the mane first. Keep the face and horns legible.
func _draw_jingak_surface(canvas: CanvasItem, size: Vector2, muzzle: Vector2, flight: float, progress: float) -> void:
	const NX := 18
	const NY := 11
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var dissolve := smoothstep(.52,1.,progress)
	var appear := .38+.62*smoothstep(0.,1.6,flight)
	for y in NY+1:
		for x in NX+1:
			var uv := Vector2(float(x)/NX,float(y)/NY)
			var mane := (1.-smoothstep(.06,.57,uv.x))*sin(PI*uv.y)
			var ripple := sin(7.*uv.x-8.*uv.y+.34*flight)
			var pos := (uv-muzzle)*size
			pos.y += mane*size.y*(.03+.034*dissolve)*ripple
			pos.x -= mane*size.x*(.035+.095*dissolve)
			var edge := 1.50*dissolve-.26
			var filament := uv.x+.075*sin(uv.y*17.+progress*4.)+.03*ripple
			var opacity := smoothstep(edge-.22,edge+.12,filament)
			var amber := (1.-opacity)*.48
			colors.append(Color(1.+.18*amber,1.-.28*amber,1.-.39*amber,appear*opacity))
			vertices.append(pos)
			uvs.append(uv)
			if x<NX and y<NY:
				var i := y*(NX+1)+x
				indices.append_array(PackedInt32Array([i,i+1,i+NX+1,i+1,i+NX+2,i+NX+1]))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,vertices,colors,uvs,PackedInt32Array(),PackedFloat32Array(),BULL_HEAD.get_rid())

func draw_taunt_mark(canvas: CanvasItem, now: float, contact: float, activate: float, expires: float, head: Vector2, visual_scale: float) -> void:
	var t := now - contact
	if t < .5:
		var width := 41.0 + 17.0 * smoothstep(0.0, .1, t) - 10.0 * smoothstep(4.0 / 30.0, .4, t)
		var rise := 25.0 + 7.0 * smoothstep(0.0, 10.0 / 30.0, t)
		_draw_marker(canvas, NOTICE, head - Vector2(0, rise * visual_scale), width * visual_scale, 1.0 - smoothstep(.3, .5, t))
	elif now >= activate and now < expires:
		var age := now - activate
		var warning := expires - 2.0
		var blink := .40 + .60 * (.5 + .5 * cos(TAU * age / 1.5))
		if now >= warning:
			blink = .16 + .84 * (.5 + .5 * cos(TAU * (now - warning) / .4))
		var finish := smoothstep(expires - 11.0 / 30.0, expires - 1.0 / 30.0, now)
		var width := (38.0 + 3.0 * (1.0 - smoothstep(0.0, 7.0 / 30.0, age))) * (1.0 - .24 * finish)
		_draw_marker(canvas, BADGE, head - Vector2(0, 24.0 * visual_scale), width * visual_scale, (.55 + .45 * smoothstep(0.0, 5.0 / 30.0, age)) * blink * (1.0 - finish))


static func _draw_marker(canvas: CanvasItem, texture: Texture2D, bottom: Vector2, width: float, opacity: float) -> void:
	var size := Vector2(width, width * float(texture.get_height()) / float(texture.get_width()))
	canvas.draw_texture_rect(texture, Rect2(bottom - Vector2(size.x * .5, size.y), size), false, Color(1, 1, 1, opacity))


static func _frame(age: float) -> int:
	return floori(age * 30.0 + .0001) if is_finite(age) else -1


static func _draw_frame(canvas: CanvasItem, textures: Array, frames: Array, index: int, origin: Vector2, visual_scale: float, sign_x: float, path := Vector2.ZERO) -> void:
	if index < 0 or index >= frames.size():
		return
	var frame: Array = frames[index]
	if frame.is_empty():
		return
	var size := Vector2(frame[3], frame[4])
	var offset := Vector2(frame[5], frame[6])
	canvas.draw_set_transform(origin + path * float(frame[7]), 0.0, Vector2(sign_x, 1.0) * visual_scale)
	canvas.draw_texture_rect_region(textures[frame[0]], Rect2(offset, size), Rect2(Vector2(frame[1], frame[2]), size))
	canvas.draw_set_transform(Vector2.ZERO)
