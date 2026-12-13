extends RefCounted
const COAT := preload("res://scripts/wildlife/coat.gdshader")

static func apply(root: Node) -> int:
	if preload("res://scripts/hunt_model_selection.gd").legacy: return 0
	var changed := 0
	var rigs=root.find_children("*","Skeleton3D",true,false)
	for mesh: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		var stag := String(mesh.name) == "mountain-stag coat"
		if (not stag and String(mesh.name) != "forest-deer coat") or mesh.has_meta("chestnut_coat"): continue
		if stag: _tag_stag(mesh)
		elif not rigs.is_empty():preload("res://scripts/combat_retouch_00125/masks.gd").tag_deer(mesh,rigs[0])
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(surface) as StandardMaterial3D
			if source == null: continue
			var material := ShaderMaterial.new()
			material.shader = preload("res://scripts/wildlife/stagcoat.gdshader") if stag else COAT
			material.set_shader_parameter("coat_texture",source.albedo_texture)
			material.set_shader_parameter("use_map",source.albedo_texture != null)
			material.set_shader_parameter("original_color",source.albedo_color)
			mesh.material_override = null
			mesh.set_surface_override_material(surface,material)
			changed += 1
		mesh.set_meta("chestnut_coat",true)
	return changed

static func _tag_stag(m: MeshInstance3D) -> void:
	var old=m.mesh
	var a=old.surface_get_arrays(0)
	var verts=a[Mesh.ARRAY_VERTEX]
	var channels=PackedFloat32Array()
	var box=old.get_aabb()
	for p in verts:
		var ht=(p.y-box.position.y)/box.size.y
		channels.append_array(PackedFloat32Array([1.-smoothstep(.52,.66,ht),ht,p.z,smoothstep(.753,.797,ht)]))
	a[Mesh.ARRAY_CUSTOM0]=channels
	var mesh=ArrayMesh.new()
	var flags=Mesh.ARRAY_FORMAT_CUSTOM0 | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},flags)
	mesh.surface_set_material(0,old.surface_get_material(0))
	m.mesh=mesh
