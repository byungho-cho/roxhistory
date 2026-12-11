extends RefCounted
static func apply(root:Node):
 var rigs=root.find_children("*","Skeleton3D",true,false)
 for mesh in root.find_children("*","MeshInstance3D",true,false):
  if mesh.mesh==null:continue
  var original=mesh.get_active_material(0) as StandardMaterial3D
  assert(original!=null and original.albedo_texture!=null)
  if not rigs.is_empty():preload("res://scripts/combat_retouch_00125/masks.gd").mark_body(mesh,rigs[0])
  var mat=ShaderMaterial.new();mat.shader=load("res://scripts/combat_retouch_00125/saebom.gdshader");mat.set_shader_parameter("color_map",preload("res://scripts/combat_retouch_00125/saebom-albedo.png"));mesh.material_override=mat
