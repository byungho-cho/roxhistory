extends RefCounted
## Timings and layers from RES-072, registered on the live battle actors.

const Art := preload("res://assets/characters/res072/frames.gd")
const NOTICE := preload("res://assets/characters/res072/notice.png")
const BADGE := preload("res://assets/characters/res072/taunt-badge.png")
const WAVE_SHADER := preload("res://scripts/uram_res072_wave.gdshader")
const WAVE_CENTER := Vector2(880.0, 420.0)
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
		_draw_frame(canvas, Art.BASIC_SPIRIT_TEXTURES, Art.BASIC_SPIRIT_FRAMES, frame - 18, origin, visual_scale, sign_x, endpoint - origin)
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
