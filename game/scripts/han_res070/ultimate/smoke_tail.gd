extends Node2D

const SEGMENTS := 25
const LATERAL := [-1.0, -.72, -.43, -.15, .13, .40, .70, 1.0]
const EDGE := Color(.13, .37, .85)
const CORE := Color(.42, .82, 1.0)

# Shared topology. Keep the exact per-vertex animation in 2D canvas space.
var indices := PackedInt32Array()
var points := PackedVector2Array()
var colors := PackedColorArray()
var cross_fade := PackedFloat32Array()
var profiles := PackedVector4Array()

func _ready() -> void:
	z_as_relative = true
	z_index = -1
	var stride := LATERAL.size()
	points.resize((SEGMENTS + 1)*stride)
	colors.resize(points.size())
	for across:float in LATERAL:
		cross_fade.append(1.0 - smoothstep(.31,1.0,absf(across)))
	for row in SEGMENTS+1:
		var h:=float(row)/SEGMENTS
		profiles.append(Vector4(h,sin(PI*h),23.0*pow(h,1.8),smoothstep(0.,.13,h)*(1.-smoothstep(.79,1.,h))))
	for row in SEGMENTS:
		for column in stride - 1:
			var i := row * stride + column
			indices.append_array(PackedInt32Array([i,i+1,i+stride,i+1,i+stride+1,i+stride]))

func sample(origin: Vector2, crown: Vector2, unit: float, rise: float, grow: float, fade: float, time: float) -> void:
	visible = rise * fade > .002
	if not visible:
		return
	var index:=0
	for row in profiles:
		var h:=row.x
		var center:=origin.lerp(crown,h)
		var bend:=row.y*sin(time*4.5-h*5.6)
		center.x+=bend*8.0*unit*rise
		var radius:=(2.5+row.z*(.42+.58*grow))*unit
		var opacity:=row.w*(.77+.23*sin(time*8.0-h*9.0))*rise*fade
		for col in LATERAL.size():
			var across:float=LATERAL[col]
			var core:=1.-smoothstep(.02,.83,absf(across-.15*bend))
			var tint:=EDGE.lerp(CORE,core)
			tint.a=(.26+.41*core)*cross_fade[col]*opacity
			points[index]=Vector2(center.x+across*radius,center.y)
			colors[index]=tint
			index+=1
	queue_redraw()

func _draw()->void:
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,points,colors)
