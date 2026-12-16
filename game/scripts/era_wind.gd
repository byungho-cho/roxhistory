extends MeshInstance2D
# One indexed surface for five cloth panels. Positions in the painted plate's 1024 x 1536 space.
const WIND=preload("res://scripts/era_wind.gdshader")
const STAFFS=[
	[734.,352.,306.,118.,9.],
	[169.,531.,139.,56.,-4.],
	[911.,511.,118.,44.,4.],
	[811.,174.,94.,27.,2.],
	[254.,375.,60.,17.,-1.],
]
var points:=PackedVector2Array()
var marks:=PackedVector2Array()
var dims:=PackedColorArray()
var order:=PackedInt32Array()
var wind:ShaderMaterial

func build(view:Vector2,wide:bool)->void:
	for i in STAFFS.size():
		var pole:Array=STAFFS[i]
		var cols:=30 if i<2 else 17
		var rows:=8 if i<2 else 5
		var start:=points.size()
		for row in rows+1:
			for col in cols+1:
				var uv:=Vector2(float(col)/cols,float(row)/rows)
				points.append(Vector2(pole[0],pole[1])+uv*Vector2(pole[2],pole[3]))
				marks.append(uv)
				dims.append(Color(pole[2]/320.,pole[3]/128.,(pole[4]+10.)/20.,1.))
				if row<rows and col<cols:
					var a:=start+row*(cols+1)+col
					var b:=a+cols+1
					order.append_array(PackedInt32Array([a,b,a+1,b,b+1,a+1]))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=marks
	arrays[Mesh.ARRAY_COLOR]=dims
	arrays[Mesh.ARRAY_INDEX]=order
	var surface:=ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	surface.custom_aabb=AABB(Vector3(-60,-60,-50),Vector3(1200,1750,100))
	mesh=surface
	wind=ShaderMaterial.new()
	wind.shader=WIND
	wind.set_shader_parameter("card_size",view)
	wind.set_shader_parameter("wide",wide)
	material=wind

func advance(t:float,amount:float)->void:
	wind.set_shader_parameter("clock_s",t)
	wind.set_shader_parameter("inspect",amount)
