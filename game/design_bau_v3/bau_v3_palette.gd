extends RefCounted
## Apply to the supplied pre-shaped V3 models once after creation. Does not alter geometry or motion.
const SHADER=preload("res://design_bau_v3/bau_anime.gdshader")
static func apply(root:Node)->int:
 var count=0
 for mesh in root.find_children("*","MeshInstance3D",true,false):
  if mesh.mesh==null:continue
  if not (String(mesh.name).contains("Bau") or String(mesh.name).contains("Cross")):continue
  for i in mesh.mesh.get_surface_count():
   var active=mesh.get_active_material(i)
   if active is ShaderMaterial and active.shader==SHADER:continue
   var source=active as StandardMaterial3D
   if source==null:source=mesh.mesh.surface_get_material(i) as StandardMaterial3D
   if source==null:continue
   var mat=ShaderMaterial.new();mat.shader=SHADER
   mat.set_shader_parameter("base_color",source.albedo_color)
   mat.set_shader_parameter("color_map",source.albedo_texture)
   mat.set_shader_parameter("use_map",source.albedo_texture!=null)
   mat.set_shader_parameter("normal_map",source.normal_texture)
   mat.set_shader_parameter("use_normal",source.normal_enabled and source.normal_texture!=null)
   mesh.set_surface_override_material(i,mat);count+=1
 return count
