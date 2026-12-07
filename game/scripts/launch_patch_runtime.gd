extends RefCounted
## Upgrade the native overlay without loading the game or changing its channel.
static func install(tree: SceneTree) -> void:
	var old := tree.root.get_node("PatchBootstrap/Overlay")
	if old.has_method("advance_restart_countdown"): return
	var script := ResourceLoader.load("res://patch_test/bootstrap.gd","GDScript",ResourceLoader.CACHE_MODE_IGNORE)
	if not script: return
	var updated: Control = script.new(false)
	var properties: Array[String] = []
	for property in old.get_property_list(): properties.append(str(property.name))
	for key in ["windows_channel","channel_base","channel_commit","channel_runtime","channel_root","cache","index"]:
		if key in properties: updated.set(key,old.get(key))
	updated.check_url=updated.channel_root+"latest.json"
	updated.cached=old.cached
	updated.embedded_version=old.embedded_version
	var date: Variant=old.get("embedded_build_date")
	if date is String and not date.is_empty(): updated.embedded_build_date=date
	var layer:=old.get_parent()
	layer.remove_child(old);old.queue_free()
	updated.name="Overlay";layer.add_child(updated)
	updated.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
