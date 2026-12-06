extends Node2D
## Shared presentation for the five disposable 1:1 laboratories.
const Actor := preload("res://scripts/model_test_actor.gd")
const Orbit := preload("res://scripts/battlefield_camera.gd")
const ALLY := Vector2(392,310)
const ENEMY := Vector2(522,292)
const CAMERA_HEIGHT := 10.0
var opponent: Actor
var hidden_opponent: Actor
var ally_foot := ALLY
var ally_head := ALLY - Vector2(0,70)
var ally_hp := 1.0
var enemy_hp := 1.0

func setup(parent: Node, existing: Actor = null) -> void:
	parent.add_child(self)
	z_index = 602
	hidden_opponent = existing
	if opponent == null:
		opponent = Actor.new()
		opponent.create(parent,"forest")
		opponent.configure(true)
		opponent.preview.position = ENEMY
		opponent.play("idle")
		opponent.sample(0.0,false)
	opponent.preview.scale = Vector2.ONE * .82588

static func floor_point(camera: Camera3D, pixel: Vector2) -> Vector3:
	var origin := camera.project_ray_origin(pixel)
	var ray := camera.project_ray_normal(pixel)
	return origin + ray * (-origin.y / ray.y)

static func align_camera(camera: Camera3D) -> void:
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = CAMERA_HEIGHT
	Orbit.orbit(camera,Vector3.ZERO,10.0)
	var delta := floor_point(camera,Vector2(480,270)) - floor_point(camera,ALLY)
	Orbit.orbit(camera,delta,10.0)

static func hide_meshes(model: Node3D) -> void:
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false): mesh.layers = 0

func sample(age: float, head := Vector2.INF, foot := ALLY, health := 1.0, prey_health := 1.0, prey_motion := "idle", prey_age := -1.0) -> void:
	ally_foot = foot
	ally_head = head if head.is_finite() else foot-Vector2(0,70)
	ally_hp = clampf(health,0,1)
	enemy_hp = clampf(prey_health,0,1)
	opponent.preview.position = ENEMY
	opponent.preview.visible = true
	if hidden_opponent != null:
		hidden_opponent.preview.hide()
		# The production pose is retained for event anchors; only the shared deer
		# is visible. Do not render a second, hidden 3D deer every sampled frame.
		hidden_opponent.preview.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var next := prey_motion if prey_motion in ["attack","skill","walk","run"] else "idle"
	if opponent.motion != next: opponent.play(next)
	opponent.sample(age if prey_age < 0 else prey_age,false)
	queue_redraw()

func _draw() -> void:
	for spec in [[ally_foot,Color("61c9ff")],[ENEMY,Color("ff8078")]]:
		draw_set_transform(spec[0],0,Vector2(1,.30))
		draw_circle(Vector2.ZERO,24,Color(spec[1],.10))
		draw_arc(Vector2.ZERO,24,0,TAU,64,Color(spec[1],.8),1.5,true)
	draw_set_transform(Vector2.ZERO)
	for spec in [[ally_foot-Vector2(38.75,100),ally_hp,Color("68c8ff")],[ENEMY-Vector2(38.75,94),enemy_hp,Color("ff8176")]]:
		draw_rect(Rect2(spec[0],Vector2(77.5,6.875)),Color("211f23"))
		draw_rect(Rect2(spec[0]+Vector2.ONE,Vector2(75.5*float(spec[1]),4.875)),spec[2])
