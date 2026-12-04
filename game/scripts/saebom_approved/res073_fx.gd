extends RefCounted

const Atlas := preload("res://scripts/res073_atlas.gd")
const Frames := preload("res://assets/characters/res073/saebom/frames.gd")
const RELEASE_FRAME := 68
const GROUND_FRAME := 72
const RELEASE := RELEASE_FRAME / 30.0
const BOLT_FRAMES := [9, 19, 29]
const BOLT_CELLS := [Frames.BOLT_0_FRAMES, Frames.BOLT_1_FRAMES, Frames.BOLT_2_FRAMES]
const BOLT_PAGES := [Frames.BOLT_0_PAGES, Frames.BOLT_1_PAGES, Frames.BOLT_2_PAGES]

static func palm(hip: Vector2, frame: int, scale: float, facing: float) -> Vector2:
	var gather := smoothstep(35.0, 56.0, frame)
	var size := (36.0 + 117.0 * gather) * (1.0 + .015 * sin(frame * .34))
	var throw := smoothstep(62.0, 67.0, frame)
	var angle := deg_to_rad(-5.0 * gather + 13.0 * throw - 3.0 * smoothstep(73.0, 82.0, frame))
	var offset := Vector2(lerpf(.04, .58, throw), lerpf(-.72, -.27, throw)) * size
	return hip + (Vector2(-3.0 * gather, 1.0) + offset.rotated(angle)) * Vector2(facing, 1.0) * scale

static func draw_spirit(layer: Node2D, frame: int, hip: Vector2, scale: float, facing: float) -> void:
	Atlas.draw(layer, Frames.SPIRIT_PAGES, Frames.SPIRIT_FRAMES, frame, hip, scale, facing)

static func draw_blade(layer: Node2D, frame: int, hand: Vector2, target: Vector2, scale: float) -> void:
	if frame < 48 or frame >= GROUND_FRAME:
		return
	var direction := hand.direction_to(target)
	var length := (11.0 + 42.0 * smoothstep(48.0, 67.0, frame) + 50.0 * smoothstep(68.0, 70.0, frame)) * scale
	var tip := hand.lerp(target, clampf((frame - RELEASE_FRAME) / 4.0, 0.0, 1.0))
	tip += direction * length * .62 * (1.0 - clampf((frame - RELEASE_FRAME) / 4.0, 0.0, 1.0))
	Atlas.draw(layer, Frames.BLADE_PAGES, Frames.BLADE_FRAMES, frame - 48, tip, scale, 1.0, direction.angle())

static func draw_bolt(layer: Node2D, index: int, age: float, start: Vector2, target: Vector2, scale: float) -> void:
	var frame := floori(age * 30.0 + .0001)
	var progress := clampf((frame + 1.0) / 5.0, 0.0, 1.0)
	var facing := -1.0 if target.x < start.x else 1.0
	Atlas.draw(layer, BOLT_PAGES[index], BOLT_CELLS[index], frame, start.lerp(target, progress), scale, facing)

static func draw_ground(layer: Node2D, age: float, floor_point: Vector2, scale: float) -> void:
	Atlas.draw(layer, Frames.GROUND_PAGES, Frames.GROUND_FRAMES, floori(age * 30.0 + .0001), floor_point, scale)
