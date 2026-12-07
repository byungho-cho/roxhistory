extends RefCounted
const MASK_PATH="res://design_han_v14/Han-v14-Masked-HoldRight.res"
var shader:Shader=preload("res://design_han_v14/clean_toon.gdshader")
var outline:=ShaderMaterial.new()
var material_count:=0
var materials:Array=[]
func _init():outline.shader=preload("res://design_han_v14/outline.gdshader")
func recolor(node:Node):
 if node is MeshInstance3D and node.mesh!=null:
  for i in node.mesh.get_surface_count():
   if str(node.name) in ["hangyeol body","char1"] and not node.has_meta("paint_mask"):
    apply_mask(node)
   var source=node.get_active_material(i)
   if not source is StandardMaterial3D:continue
   if source.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or source.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED or source.emission_enabled:continue
   materials.append({"mesh":str(node.name),"material":source.resource_name,"tex":source.albedo_texture.resource_path if source.albedo_texture else "", "color":str(source.albedo_color)})
   var m=ShaderMaterial.new();m.shader=shader
   m.set_shader_parameter("color_map",source.albedo_texture)
   m.set_shader_parameter("use_map",source.albedo_texture!=null)
   m.set_shader_parameter("base_color",source.albedo_color)
   m.next_pass=outline
   if str(node.name) in ["hangyeol body","char1"]:
    m.set_shader_parameter("hero_palette",true)
    m.set_shader_parameter("mesh_bottom",node.mesh.get_aabb().position.y)
    m.set_shader_parameter("mesh_height",node.mesh.get_aabb().size.y)
   if node.material_override!=null:node.material_override=m
   else:node.set_surface_override_material(i,m)
   material_count+=1
 for child in node.get_children():recolor(child)

static func mesh_fingerprint(mesh:ArrayMesh)->String:
 var hash=HashingContext.new();hash.start(HashingContext.HASH_SHA256)
 for si in mesh.get_surface_count():
  var arr=mesh.surface_get_arrays(si)
  for index in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_INDEX,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
   if arr[index]!=null:hash.update(var_to_bytes(arr[index]))
  for blend in mesh.surface_get_blend_shape_arrays(si):
   if blend[Mesh.ARRAY_VERTEX]!=null:hash.update(var_to_bytes(blend[Mesh.ARRAY_VERTEX]))
 for bi in mesh.get_blend_shape_count():hash.update(String(mesh.get_blend_shape_name(bi)).to_utf8_buffer())
 return hash.finish().hex_encode()
func apply_mask(node:MeshInstance3D)->bool:
 if String(node.name)!="char1":return false
 var original=node.mesh as ArrayMesh
 var baked=load(MASK_PATH) as ArrayMesh
 if original==null or baked==null:return false
 if mesh_fingerprint(original)!=mesh_fingerprint(baked):
  push_error("Han v14 mesh/skin differs from approved model; do not substitute another model or drop HoldRight.")
  return false
 var values=[]
 for bi in original.get_blend_shape_count():values.append(node.get_blend_shape_value(bi))
 node.mesh=baked;node.set_meta("paint_mask",true)
 for bi in values.size():node.set_blend_shape_value(bi,values[bi])
 return true
