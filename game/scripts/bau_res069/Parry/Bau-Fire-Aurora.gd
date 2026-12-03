extends Node3D

var veil := MeshInstance3D.new()
var material := ShaderMaterial.new()

func _ready():
 var surface := PlaneMesh.new()
 surface.orientation = PlaneMesh.FACE_Z
 surface.size = Vector2(1.34, 2.06)
 surface.subdivide_width = 20
 surface.subdivide_depth = 25
 var source: String = get_script().resource_path.get_base_dir().path_join("Fire-Aurora.gdshader")
 material.shader = load(source)
 veil.mesh = surface
 veil.material_override = material
 veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(veil)
 hide()

func present(age: float):
 var strength := smoothstep(-.38, -.13, age) * (1. - smoothstep(.25, .65, age))
 visible = strength > .001
 if not visible: return
 var contact := exp(-maxf(0., age) * 10.) * smoothstep(-.025, 0., age)
 var grow := lerpf(.42, 1., smoothstep(-.38, -.09, age)) + .07 * contact
 veil.scale = Vector3.ONE * grow
 material.set_shader_parameter("phase", age)
 material.set_shader_parameter("strength", strength)
