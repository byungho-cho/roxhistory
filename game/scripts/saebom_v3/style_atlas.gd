extends RefCounted
static func apply(root:Node):
 for mesh in root.find_children("*","MeshInstance3D",true,false):
  if mesh.mesh==null:continue
  var original=mesh.get_active_material(0) as StandardMaterial3D
  assert(original!=null and original.albedo_texture!=null)
  var mat=ShaderMaterial.new();mat.shader=load("res://scripts/saebom_v3/atlas.gdshader");mat.set_shader_parameter("color_map",original.albedo_texture);mesh.material_override=mat
