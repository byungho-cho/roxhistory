extends RefCounted
static func apply(root:Node):
 var shader=load("res://scripts/combat_retouch_00125/han.gdshader")
 for mesh in root.find_children("*","MeshInstance3D",true,false):
  preload("res://scripts/combat_retouch_00125/masks.gd").tag_rest_height(mesh)
  var textures={}
  for si in mesh.mesh.get_surface_count():
   var m=mesh.mesh.surface_get_material(si)
   if m is StandardMaterial3D:
    var n=m.resource_name
    var key="front_map" if "01_Front" in n else "back_map" if "03_Back" in n else "left_map" if "02_Profile" in n else "right_map"
    textures[key]=m.albedo_texture
  var material=ShaderMaterial.new();material.shader=shader
  for key in textures:material.set_shader_parameter(key,textures[key])
  mesh.material_override=material
