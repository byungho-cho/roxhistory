extends RefCounted
## Transparent effect plates from RES-071 at their authored 30 fps.

const FPS := 30.0
const RALLY_MOTION_START := 11.0 / FPS
const RALLY_CONTACT := 71.0 / FPS
const SKILL_SECONDS := 90.0 / FPS
const SKILL_RELEASE := 66.0 / FPS
const SKILL_GROUND_FRAME := 72
const ASSETS := "res://assets/characters/saebom-approved/res071/"
const SKILL_SPIRIT := [
	preload(ASSETS + "skill-spirit-0.png"), preload(ASSETS + "skill-spirit-1.png"), preload(ASSETS + "skill-spirit-2.png"),
]
const SKILL_BLADE := [preload(ASSETS + "skill-blade-0.png")]
const SKILL_GROUND := [preload(ASSETS + "skill-ground-0.png")]
const RALLY_SPIRIT := [
	preload(ASSETS + "rally-spirit-0.png"), preload(ASSETS + "rally-spirit-1.png"),
	preload(ASSETS + "rally-spirit-2.png"), preload(ASSETS + "rally-spirit-3.png"),
]
const RALLY_GUST := [
	preload(ASSETS + "rally-gust-0.png"), preload(ASSETS + "rally-gust-1.png"), preload(ASSETS + "rally-gust-2.png"),
]

static func frame_at(age: float) -> int:
	return floori(age * FPS + .0001)

static func dim(skill_age: float, rally_age: float) -> float:
	var skill := skill_age * FPS
	var rally := rally_age * FPS
	var skill_dim := .21 * smoothstep(0.0, 7.0, skill) * (1.0 - smoothstep(77.0, 89.0, skill))
	var rally_dim := (.29 - .12 * smoothstep(71.0, 91.0, rally)) * smoothstep(20.0, 40.0, rally) * (1.0 - smoothstep(112.0, 124.0, rally))
	return maxf(skill_dim, rally_dim)

static func spirit_palm(head: Vector2, frame: float, scale: float, facing: float) -> Vector2:
	var poised := smoothstep(47.0, 59.0, frame) * (1.0 - smoothstep(65.0, 72.0, frame))
	var height := 1.30 * (114.0 + 14.0 * poised)
	var angle := deg_to_rad(6.0 * sin(frame * .19) - 12.0 * poised)
	var offset := Vector2(.59, -.25).rotated(angle) * height + Vector2(0, 53)
	return head + offset * Vector2(facing, 1.0) * scale

static func draw_skill(layer: Node2D, age: float, head: Vector2, scale: float, facing: float) -> void:
	var frame := frame_at(age)
	if frame < 0 or frame >= 90: return
	_atlas(layer, SKILL_SPIRIT, frame, Vector2i(320, 224), Vector2i(6, 7),
		head, Vector2(160, 139), scale, facing)

static func draw_knife(layer: Node2D, frame: int, from: Vector2, target: Vector2, scale: float) -> void:
	if frame < 62 or frame > SKILL_GROUND_FRAME: return
	var phase := clampf((frame - 65.0) / 7.0, 0.0, 1.0)
	var tip := from.lerp(target, phase) - Vector2(0, 10.0 * sin(PI * phase) * scale)
	var length := (35.0 + 105.0 * smoothstep(0.0, 1.0, phase * 1.7)) * smoothstep(61.0, 65.0, frame) * scale
	var size := Vector2(length, length * .38)
	var cell := Vector2((frame - 62) % 4 * 384, floori((frame - 62) / 4.0) * 128)
	layer.draw_set_transform(tip, (target - from).angle())
	layer.draw_texture_rect_region(SKILL_BLADE[0], Rect2(Vector2(-size.x, -size.y * .5), size), Rect2(cell, Vector2(384, 128)))
	layer.draw_set_transform_matrix(Transform2D.IDENTITY)

static func draw_ground_hit(layer: Node2D, age: float, floor_point: Vector2, scale: float) -> void:
	var frame := frame_at(age)
	if frame < 0 or frame >= 18: return
	_atlas(layer, SKILL_GROUND, frame, Vector2i(240, 160), Vector2i(6, 3),
		floor_point, Vector2(120, 104), scale)

static func draw_rally(layer: Node2D, age: float, feet: Vector2, scale: float, facing: float) -> void:
	var frame := frame_at(age)
	if frame >= 62 and frame < 89:
		_atlas(layer, RALLY_GUST, frame - 62, Vector2i(1344, 672), Vector2i(3, 3),
			feet, Vector2(672, 336), scale)
	if frame >= 20 and frame < 124:
		_atlas(layer, RALLY_SPIRIT, frame - 20, Vector2i(424, 240), Vector2i(4, 8),
			feet, Vector2(266, 261), scale, facing)

static func _atlas(layer: Node2D, pages: Array, frame: int, cell: Vector2i, grid: Vector2i,
		anchor: Vector2, origin: Vector2, scale: float, facing := 1.0) -> void:
	var per_page := grid.x * grid.y
	var slot := frame % per_page
	var source := Vector2(slot % grid.x, floori(float(slot) / grid.x)) * Vector2(cell)
	layer.draw_set_transform(anchor, 0.0, Vector2(facing, 1.0) * scale)
	layer.draw_texture_rect_region(pages[floori(float(frame) / per_page)],
		Rect2(-origin, Vector2(cell)), Rect2(source, Vector2(cell)))
	layer.draw_set_transform_matrix(Transform2D.IDENTITY)
