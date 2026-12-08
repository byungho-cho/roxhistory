extends RefCounted
## Reference silhouette at 1280×720, neutral camera and a battle-ready pose.
## Weapon geometry is included. Ground markers, HUD and effects are separate.

const ALLY_WIDTH := 60.0
const ENEMY_WIDTHS := {"forest": 70.0, "stag": 80.0, "juvenile": 90.0, "adult": 120.0}
const REFERENCE_PIXELS_PER_UNIT := 1280.0 / 960.0
# Projected widths in metres, measured on each visual rig at 35° pitch / +25° yaw.
const IDLE_SILHOUETTES := {
	"han": .80,
	"hangyeol": .80,
	"uram": .935,
	"saebom": 1.215,
	"gahui": .98,
	"bau": 1.0,
	"forest": 1.51,
	"stag": 1.78,
	"juvenile": 1.44,
	"adult": 2.086,
}
# The shared combat pose extends the stag's head and antlers farther out.
# Use its laid-out reference, irrespective of stage or enemy slot.
const SQUAD_PREY_IDLE := {"forest": 1.65, "stag": 1.993}
const VisualScale := preload("res://shaders/hunt_actor_visual_scale.gdshader")

static func factor(id: String, camera: Camera3D, projection_scale: float, reference_scale := REFERENCE_PIXELS_PER_UNIT, silhouette := 0.0) -> float:
	if not IDLE_SILHOUETTES.has(id):
		return 1.0
	var origin := camera.unproject_position(Vector3.ZERO)
	var pixels_per_metre := origin.distance_to(camera.unproject_position(camera.global_basis.x))
	var reference_width := silhouette if silhouette > 0.0 else float(IDLE_SILHOUETTES[id])
	var raw_width := reference_width * pixels_per_metre * projection_scale * reference_scale
	return float(ENEMY_WIDTHS.get(id, ALLY_WIDTH)) / maxf(.001, raw_width)

static func apply(actor, id: String, neutral_frame := 1.0, silhouette := 0.0) -> void:
	if not IDLE_SILHOUETTES.has(id):
		return
	var sprite: Sprite2D = actor.display
	var density := absf(sprite.scale.x * actor.scale.x) * neutral_frame
	var visual := sprite.material as ShaderMaterial
	if visual == null or visual.shader != VisualScale:
		visual = ShaderMaterial.new()
		visual.shader = VisualScale
		sprite.material = visual
	var previous: Variant = visual.get_shader_parameter("visual_scale")
	var base := 1.0 if previous == null else float(previous)
	# Bone-to-screen projectors also read this uniform directly; an unset
	# default is returned as null by ShaderMaterial, rather than shader's 1.0.
	if previous == null: visual.set_shader_parameter("visual_scale",1.0)
	visual.set_shader_parameter("foot_origin", -sprite.position / sprite.scale)
	visual.set_shader_parameter("ally_presentation_scale", factor(id, actor.camera, density, REFERENCE_PIXELS_PER_UNIT, silhouette) / base)
