extends Node3D

# Local centres are measured on the crown and the pale round stone.
const HEAD_LANDMARKS := [
	Vector3(-0.025,0.184,0.0), Vector3(-0.045,0.254,0.0),
	Vector3(-0.005,0.305,0.001), Vector3(0.0664,0.2813,0.0171)
]
var patches: Array[ShaderMaterial] = []

func _ready() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float bead = 0.0;
uniform float power = 1.0;
void vertex() {
	float scale_x = length(MODEL_MATRIX[0].xyz);
	float scale_y = length(MODEL_MATRIX[1].xyz);
	vec3 anchor = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz;
	POSITION = PROJECTION_MATRIX * vec4(anchor + vec3(VERTEX.x*scale_x,VERTEX.y*scale_y,0.032),1.0);
}
void fragment() {
	vec2 p = UV*2.0 - 1.0;
	float d = length(p);
	float mist = exp(-3.4*d*d)*(1.0-smoothstep(0.66,1.0,d));
	float core = exp(-51.0*d*d);
	float star = pow(max(0.0,1.0-abs(p.x)*17.0),3.0)*exp(-abs(p.y)*5.5)
	           + pow(max(0.0,1.0-abs(p.y)*17.0),3.0)*exp(-abs(p.x)*6.5);
	ALBEDO = mix(vec3(0.045,0.74,0.98),vec3(0.90,1.0,1.0),clamp(core+star*0.6*bead,0.0,1.0));
	ALPHA = clamp((mist*mix(0.29,0.72,bead)+core*0.38+star*bead*0.24)*power,0.,1.);
}
"""
	for i in HEAD_LANDMARKS.size():
		var gem := i==3
		var plane := QuadMesh.new()
		plane.size = Vector2.ONE*(0.52 if gem else 0.27)
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.render_priority = 3 if gem else 2
		mat.set_shader_parameter("bead",1.0 if gem else 0.0)
		var halo := MeshInstance3D.new()
		halo.mesh = plane
		halo.material_override = mat
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.position = HEAD_LANDMARKS[i]
		add_child(halo)
		patches.append(mat)

func sample_at(seconds: float) -> void:
	for i in patches.size():
		patches[i].set_shader_parameter("power", 0.92+0.12*sin(seconds*3.1-i*0.59))
