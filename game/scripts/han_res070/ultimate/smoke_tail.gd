extends MeshInstance2D

const SEGMENTS := 25
const LATERAL := [-1.0, -.72, -.43, -.15, .13, .40, .70, 1.0]
const EDGE := Color(.13, .37, .85)
const CORE := Color(.42, .82, 1.0)

var indices := PackedInt32Array()

func _ready() -> void:
	z_as_relative = false
	z_index = 99
	var stride := LATERAL.size()
	for row in SEGMENTS:
		for column in stride - 1:
			var i := row * stride + column
			indices.append_array(PackedInt32Array([i,i+1,i+stride,i+1,i+stride+1,i+stride]))

func sample(origin: Vector2, crown: Vector2, unit: float, rise: float, grow: float, fade: float, time: float) -> void:
	visible = rise * fade > .002
	if not visible:
		return
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	for row in SEGMENTS + 1:
		var height := float(row) / SEGMENTS
		var center := origin.lerp(crown,height)
		var bend := sin(PI * height) * sin(time * 4.5 - height * 5.6)
		center.x += bend * 8.0 * unit * rise
		var radius := (2.5 + 23.0 * pow(height,1.8) * (.42+.58*grow)) * unit
		var plume := .77 + .23 * sin(time * 8.0 - height * 9.0)
		var density := smoothstep(0.0,.13,height) * (1.0-smoothstep(.79,1.0,height))
		for across: float in LATERAL:
			var core := 1.0 - smoothstep(.02,.83,absf(across - .15*bend))
			var tint := EDGE.lerp(CORE,core)
			var edge_fade := 1.0 - smoothstep(.31,1.0,absf(across))
			tint.a = (.26+.41*core) * edge_fade * density * plume * rise * fade
			points.append(Vector3(center.x + across * radius,center.y,0.0))
			colors.append(tint)
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_COLOR] = colors
	surface[Mesh.ARRAY_INDEX] = indices
	var plume_mesh := ArrayMesh.new()
	plume_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
	mesh = plume_mesh
