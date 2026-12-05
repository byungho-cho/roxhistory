extends RefCounted

const Han := preload("res://battlefield_reset/han_motion/han_motion_viewer.gd")
const Grip := preload("res://scripts/han_hunt_motion/hip_blade_draw.gd")
const Crescents := preload("res://scripts/han_res061/crescents.gd")
const Blade := preload("res://scripts/han_blade_afterglow.gd")
const Quickdraw := preload("res://scripts/han_hunt_motion/quickdraw.gd")

const SKILL_FRACTIONS := [0.0, .08, .24, .52, 1.0]
const ULTIMATE_FRACTIONS := [0.0, .20, .50, 1.0]
const ULTIMATE_RELEASE_FRAMES := [22.0, 46.0, 75.0]
const DASH_START := .86
const DASH_END := 2.34
const ULTIMATE_POSE_END := 1.85

var wave := -1
var action_id := 0
var played_wave_sound := false


static func dash_position(home: Vector2, target: Vector2, age: float) -> Vector2:
	var pass_weight := smoothstep(.174, .430, age)
	var drift := .087 * smoothstep(.36, .80, age)
	var recoil := .027 * smoothstep(.02, .16, age) * (1.0 - smoothstep(.17, .24, age))
	var offset := (1.54 * pass_weight + drift) * (1.0 - smoothstep(.87, .92, age)) - recoil
	return home.lerp(target, offset) - Vector2(0, dash_lift(age))


static func dash_lift(age: float) -> float:
	return sin(PI * smoothstep(.19, .48, age)) * 6.0 + 14.0 * smoothstep(.87, .92, age) * (1.0 - smoothstep(.925, 1.065, age))


static func dash_alpha(age: float) -> float:
	return 1.0 - smoothstep(.824, .866, age) * (1.0 - smoothstep(.925, .974, age))


static func hit_time(ultimate: bool, index: int) -> float:
	return (ULTIMATE_RELEASE_FRAMES[index] + 4.0) / 60.0 if ultimate else float(Quickdraw.CUTS[index]) / 30.0


static func hit_damage(total: int, fractions: Array, index: int) -> int:
	return roundi(total * float(fractions[index + 1])) - roundi(total * float(fractions[index]))


func reset() -> void:
	wave = -1


func sample_ultimate(model: Han, grip: Grip, blade_trail: Blade, effects: Crescents, clock: float, age: float, target: Vector2) -> bool:
	var swing_age := maxf(0.0, age) * 2.0
	var frame := swing_age * 30.0
	var cycle := 2 if frame >= 61.0 else 1 if frame >= 35.0 else 0
	var release: float = ULTIMATE_RELEASE_FRAMES[cycle]
	if cycle != wave:
		wave = cycle
		action_id += 1
		played_wave_sound = false
		effects.begin_basic(model, clock)
	var draw := smoothstep(1.0, 16.0, frame) * (1.0 - smoothstep(82.0, 105.0, frame))
	grip.sample(2.0, clock, draw, swing_age)
	var weapon := model.approved_weapon
	var ends := PackedVector3Array([weapon.to_global(Han.APPROVED_BLADE_EDGE), weapon.to_global(Han.APPROVED_BLADE_TIP)])
	var stroke := .157 + clampf((frame - release + 4.0) / 9.0, -1.0, 2.0) * .223
	blade_trail.sample(clock, action_id, 0.0, ends, false, 0.0, maxf(.001, stroke))
	var emit_sound := frame >= release - 2.5 and not played_wave_sound
	played_wave_sound = played_wave_sound or emit_sound
	if frame >= release and frame < release + 4.0 and target.is_finite():
		var point := target / effects.scale_factor
		if not effects.launched:
			effects.launched = true
			effects.basic.born = effects.projection.call(ends[1]) / effects.scale_factor
			effects.basic.normal = effects.basic.born.direction_to(point)
		effects.basic.target = point
		effects.basic.travel = clampf((frame - release) / 4.0, 0.0, 1.0)
		effects.basic.pos = effects.basic.born.lerp(point, effects.basic.travel)
		effects.basic.queue_redraw()
	elif frame >= release + 4.0 and effects.basic_burst_at < 0.0 and effects.launched and target.is_finite():
		effects.hit(clock, target)
	return emit_sound
