extends RefCounted
# Layer local details over the grass-edged foundation. Sprite draw commands
# are cached by CanvasItem; no additional per-frame processing or textures.
const SURFACES := {
	"chief":[1,2,3,4], "shrine":[2,3,4,4], "hearth":[2,2,3,3],
	"training":[1,1,2,2], "stone_store":[2,3,3,4], "wood_store":[1,1,2,3],
	"farm":[1,1,1,1], "outpost":[1,2,2,3], "hut":[1,1,2,2]
}
const TINT := {
	"chief":"fff6e6","shrine":"cddde6","hearth":"ffdfc3","training":"e2c29f",
	"stone_store":"ced8e1","wood_store":"e5c393","farm":"d3d59e","outpost":"dbcdab","hut":"f8deb4"
}
static func pad(kind:String,level:int)->String:
	var grades:Array = SURFACES.get(BuildingRules.canonical(kind),[1,2,3,4])
	return "GROUND-PAD-L%d"%grades[clampi(level,1,4)-1]

static var pad_materials:Dictionary={}
static func grade_ground(sprite:Sprite2D,id:String,bounds:Array)->void:
	if not pad_materials.has(id):
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://shaders/yard138.gdshader")
		mat.set_shader_parameter("half_pad",Vector2(bounds[2],bounds[3])*.5)
		mat.set_shader_parameter("fade",.55 if id=="GROUND-PAD-L4" else .89)
		pad_materials[id]=mat
	sprite.material=pad_materials[id]

static func style(sprite:Sprite2D,kind:String,level:int)->void:
	var k:=BuildingRules.canonical(kind)
	var id:=pad(k,level)
	var a:Array=AssetCatalog.entry(id).alpha_bounds
	sprite.texture=AssetCatalog.texture(id)
	grade_ground(sprite,id,a)
	sprite.offset=sprite.texture.get_size()*.5-Vector2(a[0]+a[2]*.5,a[1]+a[3]*.5)
	sprite.self_modulate=Color(TINT.get(k,"ffffff"))
	if k not in ["farm","training","hearth"]:return
	# A fixed yard has one of a few local shapes. Reuse its geometry at every zoom.
	var mesh_key:=k+"/"+id
	if not overlays.has(mesh_key):
		var ink:=YardInk.new()
		var extent:=Vector2(a[2],a[3])
		details(ink,k,Rect2(-extent*.5,extent),1.)
		overlays[mesh_key]=ink.bake()
	sprite.draw.connect(sprite.draw_mesh.bind(overlays[mesh_key],null))

static var overlays:Dictionary={}
class YardInk:
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()

	func draw_colored_polygon(p:PackedVector2Array,ink:Color)->void:
		var offset:=points.size()
		for i in Geometry2D.triangulate_polygon(p):indices.append(offset+i)
		points.append_array(p)
		for _v in p:colors.append(ink)

	func draw_line(a:Vector2,b:Vector2,ink:Color,width:float)->void:
		var n:=(b-a).orthogonal().normalized()*(width*.5)
		draw_colored_polygon(PackedVector2Array([a-n,a+n,b+n,b-n]),ink)

	func bake()->ArrayMesh:
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=points
		data[Mesh.ARRAY_COLOR]=colors
		data[Mesh.ARRAY_INDEX]=indices
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		return mesh

# Placement previews still draw at their supplied origin and opacity.
static func details(c,k:String,rect:Rect2,opacity:float)->void:
	var center:=rect.get_center()
	var half:=rect.size*.5
	# Local axes run from the centre towards the near right and near left edges.
	var x:=half*.5
	var y:=Vector2(-x.x,x.y)
	match k:
		"farm","training":
			for side in [-1,1]:
				for i in 3:
					var p:=center+y*(float(side)*(.62+i*.086))
					var color:=Color("674128") if k=="farm" else Color("c59862")
					slab(c,p,x*.58,y*.03,color,opacity*.67)
		"hearth":
			for i in 26:
				var a:=TAU*i/26
				var r:=Vector2(cos(a),sin(a))*(1.+.027*sin(i*4.1))
				slab(c,center+r*half*.53,r*half*.049,r.orthogonal()*half*.053,Color("998678"),opacity)
static func slab(c,p:Vector2,u:Vector2,v:Vector2,col:Color,alpha:float)->void:
	var tone:=sin(p.x*.024+p.y*.015)
	col=col.lightened(tone*.14)
	var shape:=PackedVector2Array([p-u-v*.74,p-u*.81-v,p+u*.79-v,p+u-v*.75,p+u+v*.7,p+u*.72+v,p-u*.84+v,p-u+v*.68])
	var d:=Vector2(0,(absf(u.y)+absf(v.y))*.28)
	var edge:=shape.duplicate()
	for i in edge.size():edge[i]+=d
	c.draw_colored_polygon(edge,Color("493426",alpha*.64))
	c.draw_colored_polygon(shape,Color(col,alpha*.72))
	c.draw_line(shape[1],shape[2],Color("fff2c9",alpha*.48),d.y*.56)
	c.draw_line(shape[0],shape[1],Color("fff2c9",alpha*.32),d.y*.44)
	c.draw_line(p-u*.45+v*.24,p+u*.35+v*.31,Color("674728",alpha*.21),d.y*.45)
