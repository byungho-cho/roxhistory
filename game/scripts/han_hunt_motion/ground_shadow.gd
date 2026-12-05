extends Polygon2D

const HanHuntCastMotion := preload("res://scripts/han_hunt_motion/cast_motion.gd")

const MAP_SIZE := 192
var owner_screen
var subject: Node2D
var is_han: bool
var shadow_view := SubViewport.new()
var light_camera := Camera3D.new()

func bind(screen, actor: Node2D, hero: bool) -> void:
	owner_screen = screen
	subject = actor
	is_han = hero
	shadow_view.size = Vector2i(MAP_SIZE, MAP_SIZE)
	shadow_view.transparent_bg = true
	shadow_view.world_3d = actor.viewport.find_world_3d()
	shadow_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	shadow_view.gui_disable_input = true
	add_child(shadow_view)
	shadow_view.add_child(light_camera)
	light_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	light_camera.size = 4.8
	light_camera.cull_mask = actor.camera.cull_mask
	var look := Vector3(0, .75, 0)
	light_camera.position = look + Vector3(3.5, 6.7, -1.5)
	light_camera.look_at(look, Vector3.UP)
	texture = shadow_view.get_texture()
	uv = PackedVector2Array([Vector2.ZERO,Vector2(MAP_SIZE,0),Vector2(MAP_SIZE,MAP_SIZE),Vector2(0,MAP_SIZE)])
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var ink := Shader.new()
	ink.code = """shader_type canvas_item;
	render_mode unshaded;
	void fragment(){
		vec2 e=TEXTURE_PIXEL_SIZE*1.35;
		float a=.36*texture(TEXTURE,UV).a;
		a+=.16*(texture(TEXTURE,UV+e).a+texture(TEXTURE,UV-e).a);
		e.x=-e.x;
		a+=.16*(texture(TEXTURE,UV+e).a+texture(TEXTURE,UV-e).a);
		COLOR=vec4(.105,.083,.093,.33*a);
	}"""
	var tint := ShaderMaterial.new()
	tint.shader = ink
	material = tint
	process_priority = 10

func _process(_delta: float) -> void:
	visible = is_instance_valid(subject) and subject.is_visible_in_tree() and owner_screen.running and not owner_screen.result_shown
	if not visible: return
	var points := PackedVector2Array()
	for corner in uv:
		var hit = Plane(Vector3.UP, 0.0).intersects_ray(light_camera.project_ray_origin(corner),light_camera.project_ray_normal(corner))
		if hit == null: return
		var floor_at: Vector2 = owner_screen._project_first_hunt_han(hit) if is_han else owner_screen._project_first_hunt_actor(subject,hit)
		if not is_han:
			floor_at = subject.position + (floor_at - subject.position) * owner_screen.ally_display_correction(subject.display)
		if is_han and owner_screen._han_hunt_skill_pose_active(): floor_at.y += HanHuntCastMotion.dash_lift(owner_screen._han_hunt_dash_age())
		points.append(floor_at)
	polygon = points
