extends MeshInstance2D
# The original atlas stays intact. This mesh reshapes the waist and tail before
# stretching only the blade beyond its guard, in the same coordinate system.
const COLS:=65
const ROWS:=59
const WAIST=[Vector2(280,350),Vector2(336,355),Vector2(212,347),Vector2(258,357),Vector2(280,346),Vector2(343,358),Vector2(243,343),Vector2(277,350)]
const TAIL=[Vector2(216,554),Vector2(283,562),Vector2(145,530),Vector2(217,540),Vector2(209,555),Vector2(298,562),Vector2(177,551),Vector2(233,548)]
const HILT=[Vector2(428,239),Vector2(233,126),Vector2(429,267),Vector2(429,386)]
const TIP=[Vector2(507,8),Vector2(27,25),Vector2(653,211),Vector2(645,496)]
var textures:Array[Texture2D]=[]
var actual_tip:=Vector2.ZERO
var blade_ratio:=1.

var use_atlas := false
func setup(folder:String,reverse_cut:bool,atlas:=false):
	use_atlas=atlas
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var names:=["../guardian.png"]
	if reverse_cut:names.append("backswing.png")
	for name in names:
		if use_atlas:
			textures.append(load(folder.path_join(name)) as Texture2D)
			continue
		var sheet:=(load(folder.path_join(name)) as Texture2D).get_image()
		var cell:=Vector2i(sheet.get_size()/2)
		for j in 4:
			var im:=sheet.get_region(Rect2i(Vector2i(j%2,j/2)*cell,cell))
			im.generate_mipmaps()
			textures.append(ImageTexture.create_from_image(im))
	mesh=shared_grid()

const REVERSE_HILT=[Vector2(413,409),Vector2(186,380),Vector2(468,204),Vector2(462,115)]
const REVERSE_TIP=[Vector2(643,508),Vector2(44,451),Vector2(638,67),Vector2(643,4)]
const ELBOW=[Vector2(313,279),Vector2(333,210),Vector2(294,281),Vector2(317,318),Vector2(343,300),Vector2(296,264),Vector2(321,229),Vector2(315,215)]
static var grid:ArrayMesh

# Retain the original cell diagonals and UVs. Only pose uniforms vary during a cast.
static func shared_grid() -> ArrayMesh:
	if grid!=null:return grid
	var vertices:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var ix:=PackedInt32Array()
	ix.resize(COLS*ROWS*6)
	for y in ROWS+1:
		for x in COLS+1:
			var st:=Vector2(float(x)/COLS,float(y)/ROWS)
			uv.append(st)
			vertices.append(st*Vector2(656.,599.)-Vector2(328.,300.))
			if x<COLS and y<ROWS:
				var i:=y*(COLS+1)+x
				var idx:=(y*COLS+x)*6
				ix[idx]=i
				ix[idx+1]=i+1
				ix[idx+2]=i+COLS+1
				ix[idx+3]=i+1
				ix[idx+4]=i+COLS+2
				ix[idx+5]=i+COLS+1
	var arr:=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=vertices
	arr[Mesh.ARRAY_TEX_UV]=uv
	arr[Mesh.ARRAY_INDEX]=ix
	grid=ArrayMesh.new()
	grid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return grid

func pose(shot:int,back:Vector2,t:float,blade_vector:Vector2=Vector2.ZERO,thickness:float=1.):
	if use_atlas:
		texture=textures[shot/4]
		material.set_shader_parameter("tile",Vector2(shot%2,(shot/2)%2))
	else:
		texture=textures[shot]
	var waist:Vector2=WAIST[shot]
	var tail:Vector2=TAIL[shot]
	var lock:Vector2=get_parent().transform.affine_inverse()*back
	var hilt:Vector2=HILT[shot] if shot<4 else REVERSE_HILT[shot-4]
	var tip:Vector2=TIP[shot] if shot<4 else REVERSE_TIP[shot-4]
	if shot<4:
		if blade_vector==Vector2.ZERO:blade_vector=tip-hilt
		actual_tip=get_parent().transform*(hilt-waist+blade_vector)
		blade_ratio=blade_vector.length()/hilt.distance_to(tip)
	var mat:=material as ShaderMaterial
	mat.set_shader_parameter("waist",waist)
	mat.set_shader_parameter("tail",tail)
	mat.set_shader_parameter("anchor",lock)
	mat.set_shader_parameter("hilt",hilt)
	mat.set_shader_parameter("tip",tip)
	mat.set_shader_parameter("elbow",ELBOW[shot])
	mat.set_shader_parameter("blade",blade_vector if shot<4 else Vector2.ZERO)
	mat.set_shader_parameter("thickness",thickness)
	mat.set_shader_parameter("phase",t)
