extends RefCounted
const SHADER=preload("res://design_han_v3/uram_anime.gdshader")
const Selection=preload("res://scripts/hunt_model_selection.gd")
static var mesh_cache:Dictionary={}
static var material_cache:Dictionary={}
static func watch(node:Node)->void:
	if Selection.legacy:return
	if node is MeshInstance3D:apply(node)
	if not node.child_entered_tree.is_connected(watch):node.child_entered_tree.connect(watch)
	for child in node.get_children():watch(child)
static func apply(node:MeshInstance3D)->void:
	if node.mesh==null or node.has_meta("uram_approved_style"):return
	var original=node.mesh
	var skinned:=false
	for i in original.get_surface_count():
		var arrays=original.surface_get_arrays(i)
		if arrays[Mesh.ARRAY_BONES]!=null and not arrays[Mesh.ARRAY_BONES].is_empty():skinned=true
	if skinned:
		var key=original.get_instance_id()
		if not mesh_cache.has(key):
			var painted=ArrayMesh.new();painted.blend_shape_mode=original.blend_shape_mode
			for bi in original.get_blend_shape_count():painted.add_blend_shape(original.get_blend_shape_name(bi))
			var bottom=original.get_aabb().position.y;var height=maxf(.001,original.get_aabb().size.y)
			for surface in original.get_surface_count():
				var arrays=original.surface_get_arrays(surface)
				var vertices=arrays[Mesh.ARRAY_VERTEX];var colors=PackedColorArray();colors.resize(vertices.size())
				for vi in vertices.size():colors[vi]=Color((vertices[vi].y-bottom)/height,0.,0.,1.)
				arrays[Mesh.ARRAY_COLOR]=colors
				painted.add_surface_from_arrays(original.surface_get_primitive_type(surface),arrays,original.surface_get_blend_shape_arrays(surface),{},original.surface_get_format(surface)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
				painted.surface_set_material(surface,original.surface_get_material(surface))
			mesh_cache[key]=painted
		node.mesh=mesh_cache[key]
	for surface in node.mesh.get_surface_count():
		var source=node.get_active_material(surface) as StandardMaterial3D
		if source==null or source.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED or source.emission_enabled or source.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:continue
		var key=str(source.get_instance_id())+":"+str(skinned)
		if not material_cache.has(key):
			var material=ShaderMaterial.new();material.shader=SHADER
			material.set_shader_parameter("color_map",source.albedo_texture)
			material.set_shader_parameter("use_map",source.albedo_texture!=null)
			material.set_shader_parameter("base_color",source.albedo_color)
			material.set_shader_parameter("body_mask",skinned)
			material_cache[key]=material
		node.set_surface_override_material(surface,material_cache[key])
	node.set_meta("uram_approved_style",true)
