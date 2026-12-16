extends RefCounted
static func configure(view:HybridCharacter)->void:
	if not is_instance_valid(view) or view.has_meta("approved_00125_density"):return
	view.set_meta("approved_00125_density",true)
	var minimum := int(view.get_meta("combat_crop_height",720))
	view.set_meta("minimum_render_height",minimum)
	view.set_meta("render_canvas_extent",Vector2(view.viewport.size)*view.display.scale)
	view.set_meta("render_viewport_aspect",float(view.viewport.size.x)/view.viewport.size.y)
	var old:=view.viewport.size
	if old.y<minimum:
		var factor:=float(minimum)/old.y
		view.viewport.size=Vector2i(roundi(old.x*factor),minimum)
		view.display.scale/=factor
	view.viewport.msaa_3d=Viewport.MSAA_4X
	finish_resize(view)
static func finish_resize(view:HybridCharacter)->void:
	if not view.has_meta("render_canvas_extent"):return
	view.display.scale=view.get_meta("render_canvas_extent")/Vector2(view.viewport.size)
	view.display.position=-view.camera.unproject_position(Vector3.ZERO)*view.display.scale
	var mat:=view.display.material as ShaderMaterial
	if mat!=null:
		for uniform in mat.shader.get_shader_uniform_list():
			if uniform.name=="foot_origin":mat.set_shader_parameter("foot_origin",-view.display.position/view.display.scale)
