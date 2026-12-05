extends RefCounted

const Crest := preload("crest.gd")
const ImpactGround := preload("impact_ground.gd")
const HanModel := preload("res://battlefield_reset/han_motion/han_motion_viewer.gd")
const RawMotion := preload("res://assets/characters/han-meshy-motion/3sp.res")
const RisingAura := preload("res://scripts/han_rising_aura.gd")
const APPROVED_FRAME_ZOOM := .72
const IMPACT_POSE_TIME := .57
const ATTACK_DURATION := .96

var crest: Crest
var earth: ImpactGround
var wall := -1.0
var landed := -1.0
var target_floor := Vector2.ZERO
var size_factor := 1.0
var aura_layer: Node2D
var aura: RisingAura
var aura_foot := Vector2.ZERO
var aura_tip := Vector2.ZERO
var aura_phase := -1.0
var show_effects := true
var sprite: Sprite2D
var last_offset := Vector2.ZERO

func install(parent: CanvasItem, under: Node2D, crest_depth: int, squad_frame := 0.0) -> void:
	crest = Crest.new()
	if squad_frame > 0.0:
		# Keep the authored screen dimensions despite the squad camera's
		# different base zoom. The cinematic zoom multiplier is shared.
		size_factor = APPROVED_FRAME_ZOOM / squad_frame
		aura = RisingAura.new()
		aura_layer = Node2D.new()
		aura_layer.z_index = crest_depth - 1
		aura_layer.scale = Vector2.ONE * size_factor
		aura_layer.draw.connect(_draw_aura)
		parent.add_child(aura_layer)
	crest.scale = Vector2.ONE * size_factor
	crest.z_index = crest_depth
	parent.add_child(crest)
	earth = ImpactGround.new()
	earth.scale = Vector2.ONE * size_factor
	parent.add_child(earth)
	parent.move_child(earth, under.get_index() + 1)
	earth.setup()
	crest.hide()
	earth.hide()

func active() -> bool:
	return wall >= 0.0

func begin() -> void:
	wall = 0.0
	landed = -1.0
	crest.since = -1.0
	crest.power = 0.0
	crest.dive = 0.0
	crest.show()

func pose_at(t: float) -> float:
	# Variant 2 from the approved design package.
	if t < .64: return lerpf(0., .235, smoothstep(0., .64, t))
	if t < 1.02: return lerpf(.235, .292, smoothstep(.64, 1.02, t))
	if t < 1.54: return lerpf(.292, .324, (t - 1.02) / .52)
	if t < 1.85: return lerpf(.324, IMPACT_POSE_TIME, pow((t - 1.54) / .31, 1.52))
	if t < 2.25: return lerpf(IMPACT_POSE_TIME, .81, 1. - pow(1. - (t - 1.85) / .4, 1.65))
	return .81 + t - 2.25

func step(delta: float) -> float:
	var old := wall
	wall += delta
	return maxf(.000001, pose_at(wall) - pose_at(old))

func zoom_factor() -> float:
	var envelope := smoothstep(.29, 1.1, wall) * (1. - smoothstep(1.9, 2.77, wall))
	return 1. + .085 * envelope

func foreground_tint() -> Color:
	if not show_effects:
		return Color.WHITE
	var dim := .60 * smoothstep(.16, 1.04, wall) * (1. - smoothstep(1.88, 2.77, wall))
	return Color.WHITE.lerp(Color.BLACK, dim)

func hit(floor_at: Vector2) -> void:
	if landed >= 0.0: return
	landed = wall
	target_floor = floor_at
	aura_phase = -1.0

func sample_aura(foot: Vector2, tip: Vector2, phase: float) -> void:
	aura_foot = foot / size_factor
	aura_tip = tip / size_factor
	aura_phase = phase

func _draw_aura() -> void:
	if show_effects and aura_phase >= 0.0:
		aura.draw(aura_layer, aura_foot, aura_tip, aura_phase)

func clear_offset() -> void:
	if not last_offset.is_zero_approx() and is_instance_valid(sprite):
		sprite.position -= last_offset
	last_offset = Vector2.ZERO

func offset_body(display: Sprite2D, arena: CanvasItem) -> void:
	sprite = display
	var lift := 20. * smoothstep(.44, 1.02, wall) * (1. - smoothstep(1.55, 1.85, wall))
	var parent := display.get_parent() as Node2D
	var transform := parent.get_global_transform().affine_inverse() * arena.get_global_transform()
	last_offset = transform.basis_xform(Vector2.UP * (lift * size_factor))
	display.position += last_offset

func present(tip: Vector2) -> void:
	crest.dive = smoothstep(1.54, 1.69, wall) * (1. - smoothstep(1.83, 1.90, wall))
	crest.since = wall - landed if landed >= 0. else -1.
	crest.floor_at = target_floor / size_factor
	crest.power = smoothstep(.44, 1.03, wall) * (1. - smoothstep(1.55, 1.82, wall))
	crest.phase = wall
	if tip.is_finite(): crest.tip = tip / size_factor
	crest.queue_redraw()
	if aura_layer != null: aura_layer.queue_redraw()
	earth.sample(target_floor, crest.since)
	crest.visible = show_effects
	earth.visible = earth.visible and show_effects
	if wall >= maxf(3.36, HanModel.cinematic_duration(RawMotion.length) + .12):
		finish()

func finish() -> void:
	clear_offset()
	wall = -1.0
	aura_phase = -1.0
	if aura_layer != null: aura_layer.queue_redraw()
	crest.hide()
	earth.hide()
