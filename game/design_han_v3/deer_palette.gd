extends RefCounted
const COAT := preload("res://design_han_v3/deer_chestnut.gdshader")

static func apply(root: Node) -> int:
	if preload("res://scripts/hunt_model_selection.gd").legacy: return 0
	var changed := 0
	for mesh: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		if String(mesh.name) != "forest-deer coat" or mesh.has_meta("chestnut_coat"): continue
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(surface) as StandardMaterial3D
			if source == null: continue
			var material := ShaderMaterial.new()
			material.shader = COAT
			material.set_shader_parameter("coat_texture",source.albedo_texture)
			material.set_shader_parameter("use_map",source.albedo_texture != null)
			material.set_shader_parameter("original_color",source.albedo_color)
			mesh.material_override = null
			mesh.set_surface_override_material(surface,material)
			changed += 1
		mesh.set_meta("chestnut_coat",true)
	return changed
