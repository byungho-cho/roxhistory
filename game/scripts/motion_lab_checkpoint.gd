extends RefCounted
## A disposable laboratory rewind. Keeps scene/model/resource identities intact;
## restores the freshly prepared fixture and removes only per-cast effect nodes.
var root: Node
var nodes := {}
var scripts: Array[Dictionary] = []
var visuals: Array[Dictionary] = []
var shaders: Array[Dictionary] = []
var empty_meshes: Array[ImmediateMesh] = []
var visited := {}

func capture(owner: Node) -> void:
	root = owner
	_visit(owner)

static func _copy(value: Variant) -> Variant:
	return value.duplicate(true) if value is Array or value is Dictionary else value

func _visit_value(value: Variant) -> void:
	if value is Object:
		_visit(value)
	elif value is Array:
		for entry in value: _visit_value(entry)
	elif value is Dictionary:
		for key in value:
			_visit_value(key)
			_visit_value(value[key])

func _visit(object: Variant) -> void:
	if not object is Object: return
	if not is_instance_valid(object) or visited.has(object.get_instance_id()): return
	if object is Node and object != root and not root.is_ancestor_of(object): return
	visited[object.get_instance_id()] = true
	if object is ImmediateMesh:
		if object.get_surface_count() == 0: empty_meshes.append(object)
		return
	if object is ShaderMaterial:
		var values := {}
		if object.shader != null:
			for uniform in object.shader.get_shader_uniform_list():
				values[uniform.name] = object.get_shader_parameter(uniform.name)
		shaders.append({"object":object,"values":values})
		return
	if object is Resource: return
	if object.get_script() != null:
		var values := {}
		for property in object.get_property_list():
			if not (int(property.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE): continue
			var value: Variant = object.get(property.name)
			values[property.name] = _copy(value)
			_visit_value(value)
		scripts.append({"object":object,"values":values})
	if not object is Node: return
	var node := object as Node
	nodes[node.get_instance_id()] = true
	var values := {}
	var metadata := {}
	for key in node.get_meta_list(): metadata[key] = _copy(node.get_meta(key))
	if node is CanvasItem:
		for key in ["visible","modulate","self_modulate","z_index","material"]: values[key]=node.get(key)
		_visit(node.get("material"))
	if node is Node2D: values.transform=node.transform
	if node is Control:
		for key in ["position","size","rotation","scale","pivot_offset"]: values[key]=node.get(key)
	if node is Node3D:
		values.transform=node.transform
		values.visible=node.visible
	if node is MeshInstance3D:
		values.material_override=node.material_override
		_visit(node.material_override)
		var overrides := []
		for surface in node.get_surface_override_material_count():
			overrides.append(node.get_surface_override_material(surface))
			_visit(overrides[-1])
		var blends := []
		if node.mesh != null:
			_visit(node.mesh)
			if node.mesh is ArrayMesh:
				for index in node.mesh.get_blend_shape_count(): blends.append(node.get_blend_shape_value(index))
		values["@overrides"]=overrides
		values["@blends"]=blends
	if node is Skeleton3D:
		var poses: Array[Transform3D] = []
		for bone in node.get_bone_count(): poses.append(node.get_bone_pose(bone))
		values["@bones"]=poses
	if node is Light3D:
		values.light_energy=node.light_energy
		values.light_color=node.light_color
	if node is SubViewport: values.render_target_update_mode=node.render_target_update_mode
	if node is Sprite2D:
		for key in ["texture","frame","region_enabled","region_rect","flip_h","flip_v"]: values[key]=node.get(key)
	if node is ColorRect: values.color=node.color
	if node is AnimationPlayer:
		values["@animation"]={"name":node.assigned_animation,"time":node.current_animation_position if not node.current_animation.is_empty() else 0.0,"playing":node.is_playing(),"active":node.active}
	visuals.append({"object":node,"values":values,"metadata":metadata})
	for child in node.get_children(): _visit(child)

func _discard_cast_nodes(parent: Node) -> void:
	for child in parent.get_children():
		if not nodes.has(child.get_instance_id()):
			parent.remove_child(child)
			child.free()
		else: _discard_cast_nodes(child)

func restore() -> void:
	# Stop every voice before resetting clocks; old contacts cannot sound later.
	for entry in visuals:
		var node: Node = entry.object
		if node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D: node.stop()
		if node is AnimationPlayer: node.stop(true)
	_discard_cast_nodes(root)
	for entry in scripts:
		var object: Object = entry.object
		for key in entry.values:
			var current: Variant = object.get(key)
			if typeof(current) == TYPE_OBJECT and is_instance_valid(current) and current is Tween and current != entry.values[key] and current.is_valid(): current.kill()
			object.set(key,_copy(entry.values[key]))
	for mesh in empty_meshes: mesh.clear_surfaces()
	for entry in shaders:
		for key in entry.values:
			if entry.object.get_shader_parameter(key) != entry.values[key]: entry.object.set_shader_parameter(key,entry.values[key])
	for entry in visuals:
		var node: Node = entry.object
		for key in node.get_meta_list():
			if not entry.metadata.has(key): node.remove_meta(key)
		for key in entry.metadata: node.set_meta(key,_copy(entry.metadata[key]))
		for key: String in entry.values:
			if not key.begins_with("@") and node.get(key) != entry.values[key]: node.set(key,entry.values[key])
		if node is MeshInstance3D:
			for surface in entry.values["@overrides"].size(): node.set_surface_override_material(surface,entry.values["@overrides"][surface])
			for index in entry.values["@blends"].size(): node.set_blend_shape_value(index,entry.values["@blends"][index])
		if node is AnimationPlayer:
			var animation: Dictionary = entry.values["@animation"]
			node.active=animation.active
			if not String(animation.name).is_empty() and node.has_animation(animation.name):
				node.play(animation.name,0.0)
				node.seek(animation.time,true)
				if not animation.playing: node.pause()
		if node is Skeleton3D:
			for bone in entry.values["@bones"].size(): node.set_bone_pose(bone,entry.values["@bones"][bone])
			node.force_update_all_bone_transforms()
		if node is CanvasItem: node.queue_redraw()

