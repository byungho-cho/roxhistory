extends Control
## Procedural port of the approved SVG rim; no raster video and no input capture.
const ROTATION_SPEED:=4.19
var radius:=30.0
var age:=0.0
var burst_age:=INF
var tint:=Color("54d0ff")
var head_tint:=Color("a7ecff")
var peak_tint:=Color("d7faff")
var kind:=0
var strength:=1.0
const RIM_SHADER=preload("res://scripts/ready_circle_rim.gdshader")
static var vertices:=PackedVector2Array()
static var uv:=PackedVector2Array()
static var indices:=PackedInt32Array()
var rim:=ShaderMaterial.new()
var palette:=PackedColorArray()

static func _build_strips()->void:
	if not indices.is_empty():return
	# Base ring plus two tails, each with haze, ribbon, core, thread and two glints.
	for lane in 13:
		var steps:=72 if lane==0 else 44
		if lane>0 and (lane-1)%6==3:steps=29
		if lane>0 and (lane-1)%6>=4:steps=7
		var start:=vertices.size()
		for j in steps+1:
			var f:=float(j)/steps
			for edge in 4:
				# Conservative bounds for culling. The vertex shader positions the strips.
				vertices.append(Vector2.from_angle(f*TAU)*(128.+edge))
				uv.append(Vector2(f,lane*4+edge))
				if j<steps and edge<3:
					var i:=start+j*4+edge
					indices.append_array(PackedInt32Array([i,i+1,i+4,i+1,i+5,i+4]))

func _ready()->void:
	mouse_filter=MOUSE_FILTER_IGNORE
	_build_strips()
	rim.shader=RIM_SHADER
	material=rim

func update_ready(active:bool,seconds:float,flash_seconds:=INF)->void:
	visible=active
	age=seconds
	burst_age=flash_seconds
	if not active:return
	rotation=age*ROTATION_SPEED
	var key:=PackedColorArray([tint,head_tint,peak_tint])
	if palette!=key:
		palette=key
		rim.set_shader_parameter("tint",tint)
		rim.set_shader_parameter("head",head_tint)
		rim.set_shader_parameter("peak",peak_tint)
	var ref_r:float=[105.,49.9,76.3][kind]
	var offset:=3.6 if kind==0 else 2.8
	var pulse:=exp(-pow(burst_age-.12,2.)/.035) if is_finite(burst_age) else 0.
	var power:float=[.78,.88,1.][kind]*strength*(.92+.08*sin(age*6.+kind))
	rim.set_shader_parameter("radius",radius)
	rim.set_shader_parameter("unit",radius/(ref_r+offset))
	rim.set_shader_parameter("kind",float(kind))
	rim.set_shader_parameter("age",age)
	rim.set_shader_parameter("pulse",pulse)
	rim.set_shader_parameter("power",power)

func _draw()->void:
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,vertices,PackedColorArray([Color.WHITE]),uv)
