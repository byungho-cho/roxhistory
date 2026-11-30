extends Node2D

const TauntEcho := preload("taunt_echo.gd")
const Dust := preload("ground_fan.gdshader")
const BASH_TRAVEL := 8.0 / 30.0
const MARGIN := Vector2(160, 140)
const EXTENT := Vector2i(1280, 820)

var viewport := SubViewport.new()
var stage := Node3D.new()
var camera := Camera3D.new()
var texture := Sprite2D.new()
var dust := ColorRect.new()
var dust_material := ShaderMaterial.new()
var bash: TauntEcho
var waves: Array[TauntEcho] = []
var launch := Transform3D.IDENTITY
var rim_tip := Vector3.ZERO
var taunt_origin := Vector3.ZERO
var taunt_target := Vector3.ZERO
var taunt_scale := Vector3.ONE
var taunt_feet := Vector2.ZERO
var taunt_cast := -INF

func _ready() -> void:
	position = -MARGIN
	viewport.size = EXTENT
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	viewport.add_child(stage)
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.make_current()
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#fffbf6")
	world.environment.ambient_light_energy = .47
	stage.add_child(world)
	for setup in [[Vector3(-48,-35,0), .57], [Vector3(-32,135,0), .28]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = setup[0]
		lamp.light_energy = setup[1]
		stage.add_child(lamp)
	dust.size = Vector2(EXTENT)
	dust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dust_material.shader = Dust
	dust_material.set_shader_parameter("extent", dust.size)
	dust.material = dust_material
	add_child(dust)
	texture.centered = false
	texture.texture = viewport.get_texture()
	add_child(texture)
	hide()

func _align(view: HybridCharacter) -> void:
	var source := view.camera
	var pixels_per_meter := float(view.viewport.size.y) / source.size * view.display.scale.y * view.scale.y
	camera.size = EXTENT.y / pixels_per_meter
	var axes := source.global_basis.orthonormalized()
	var ground := view.position + MARGIN
	var shift := (Vector2(EXTENT) * .5 - ground) / pixels_per_meter
	camera.global_transform = Transform3D(axes, axes.x * shift.x - axes.y * shift.y + axes.z * 12.0)

func _at_height(point: Vector2, height: float) -> Vector3:
	var ray_origin := camera.project_ray_origin(point + MARGIN)
	var ray := camera.project_ray_normal(Vector2.ZERO)
	return ray_origin + ray * ((height - ray_origin.y) / ray.y)

func present(view: HybridCharacter, shield: Node3D, bash_age: float, muzzle: Vector2, taunt_age: float, target: Vector2, cast: float) -> void:
	var draw_bash := muzzle.is_finite() and bash_age >= -BASH_TRAVEL and bash_age <= 0.0
	var draw_taunt := target.is_finite() and taunt_age >= 0.0 and taunt_age < 1.5
	visible = draw_bash or draw_taunt
	if not visible:
		clear()
		return
	_align(view)
	var new_bash := bash == null or not bash.echo.visible
	if draw_bash:
		if bash == null:
			bash = TauntEcho.new()
			bash.attach(shield, stage)
		_sample_bash(shield, bash_age, muzzle, new_bash)
	elif bash != null:
		bash.echo.hide()
	dust.visible = draw_taunt
	if draw_taunt:
		_sample_taunt(shield, target, taunt_age, cast, view.position)
	else:
		for wave in waves:
			wave.echo.hide()
			wave.burst.hide()
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func clear() -> void:
	hide()
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if bash != null:
		bash.echo.hide()

func _sample_bash(shield: Node3D, age: float, muzzle: Vector2, new_bash: bool) -> void:
	if new_bash:
		launch = shield.global_transform
		launch.basis = camera.global_basis.orthonormalized() * Basis(Vector3.UP, deg_to_rad(53.0)) * Basis.from_scale(launch.basis.get_scale().abs())
		var rim := bash.echo.find_child("01_Hide_and_rolled_rim", true, false) as MeshInstance3D
		var to_echo := bash.echo.global_transform.affine_inverse() * rim.global_transform
		var furthest := -INF
		for vertex: Vector3 in rim.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var point := to_echo * vertex
			var toward_camera_right := camera.global_basis.x.dot(launch.basis * point)
			if toward_camera_right > furthest:
				furthest = toward_camera_right
				rim_tip = point
	var t := clampf(1.0 + age / BASH_TRAVEL, 0.0, 1.0)
	var contact := _at_height(muzzle, launch.origin.y)
	var end := contact - launch.basis * (rim_tip * .8)
	var progress := t * (1.65 - .65 * t)
	var crest := .25 * (1.65 - .65 * .25)
	var ratio := lerpf(.9, 1.3, smoothstep(0.0, crest, progress)) if progress <= crest else lerpf(1.3, .8, smoothstep(crest, 1.0, progress))
	var center := launch.origin.lerp(end, progress) + launch.origin.direction_to(end) * .012 * (1.0 - t) + Vector3.UP * .018 * sin(t * PI)
	bash.echo.global_transform = Transform3D(launch.basis.scaled(Vector3.ONE * ratio), center)
	bash.echo.show()
	var seconds := t * BASH_TRAVEL
	var pulse := smoothstep(.05, .145, seconds) * (1.0 - smoothstep(.173, BASH_TRAVEL - .05, seconds))
	bash.core_material.set_shader_parameter("flash", pulse)
	bash.core_material.set_shader_parameter("power", lerpf(.43, .29, t) * (1.0 - .28 * smoothstep(.68, 1.0, t)) + .48 * pulse)
	var opacity := lerpf(.53, .43, t) - .10 * smoothstep(.76, 1.0, t) + .14 * pulse
	for i in bash.echo_materials.size():
		var material := bash.echo_materials[i]
		material.albedo_color = Color(material.albedo_color, bash.opacity_base[i] * opacity)

func _sample_taunt(shield: Node3D, target: Vector2, age: float, cast: float, feet: Vector2) -> void:
	if waves.is_empty():
		for lane in 7:
			var wave := TauntEcho.new()
			wave.attach(shield, stage)
			waves.append(wave)
	if cast != taunt_cast:
		taunt_cast = cast
		taunt_origin = shield.global_position * Vector3(1, 0, 1)
		taunt_target = _at_height(target, 0.0)
		taunt_scale = shield.global_basis.get_scale().abs()
		taunt_feet = feet
	var shift := _at_height(taunt_feet, 0.0)
	var base := taunt_origin + shift
	var destination := taunt_target + shift
	var forward := base.direction_to(destination)
	if forward.is_zero_approx():
		return
	var origin := camera.unproject_position(base)
	dust_material.set_shader_parameter("center", origin)
	dust_material.set_shader_parameter("along", camera.unproject_position(base + forward) - origin)
	dust_material.set_shader_parameter("across", camera.unproject_position(base + forward.rotated(Vector3.UP, PI * .5)) - origin)
	dust_material.set_shader_parameter("reach", 5.0 * (.91 * taunt_origin.distance_to(taunt_target) - .09))
	dust_material.set_shader_parameter("age", age)
	for i in waves.size():
		waves[i].sample(i - 3, age, base, destination, camera, taunt_scale)
