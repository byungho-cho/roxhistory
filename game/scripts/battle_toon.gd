extends RefCounted


static func apply(camera: Camera3D, intensity: float) -> void:
	if not is_instance_valid(camera):
		return
	var scene_root := camera.get_parent()
	var rim := scene_root.get_node_or_null("BattleRim") as DirectionalLight3D
	if rim == null:
		rim = DirectionalLight3D.new()
		rim.name = "BattleRim"
		rim.rotation_degrees = Vector3(-18.0, 154.0, 0.0)
		rim.light_color = Color("ffce79")
		rim.shadow_enabled = false
		scene_root.add_child(rim)
		_watch(scene_root)
	if not is_equal_approx(rim.light_energy, intensity):
		rim.light_energy = intensity


static func _watch(node: Node) -> void:
	if node is MeshInstance3D:
		_shade(node)
	var hook := _watch
	if not node.child_entered_tree.is_connected(hook):
		node.child_entered_tree.connect(hook)
	for child in node.get_children():
		_watch(child)


static func _shade(node: MeshInstance3D) -> void:
	if node.mesh == null:
		return
	if node.material_override != null:
		var shaded := _toon_material(node.material_override)
		if shaded != node.material_override:
			node.material_override = shaded
		return
	for slot in node.mesh.get_surface_count():
		var original := node.get_active_material(slot)
		var shaded := _toon_material(original)
		if shaded != original:
			node.set_surface_override_material(slot, shaded)


# Keep the original materials on spirits and transparent overlays.
static func _toon_material(original: Material) -> Material:
	if not original is StandardMaterial3D:
		return original
	var source := original as StandardMaterial3D
	if source.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or source.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or source.emission_enabled or source.has_meta("battle_toon"):
		return source
	var material := source.duplicate() as StandardMaterial3D
	material.set_meta("battle_toon", true)
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	material.specular_mode = BaseMaterial3D.SPECULAR_TOON
	material.rim_enabled = true
	material.rim = 0.27
	material.rim_tint = 0.38
	return material
