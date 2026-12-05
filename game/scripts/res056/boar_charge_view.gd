extends Node
## One instance per boar. The controller owns time, animation and hits.
const Spirit := preload("boar_charge_spirit.gd")
var fx := Spirit.new()
var history: Array = []
var _ground: Node2D
var _glow: Node2D
var _ring: Texture2D
var _boss := false
var _live := false
var _clock := 0.0
var _age := 0.0
var _windup := 1.0
var _since_hit := -1.0
var _release := 1.0
var _foot := Vector2.ZERO
var _eye := Vector2.ZERO
var _tusk := Vector2.ZERO
var _forward := Vector2.LEFT

func setup(field: CanvasItem, ground: Node2D, glow: Node2D, boss: bool, ring: Texture2D) -> void:
	_ground=ground
	_glow=glow
	_boss=boss
	_ring=ring
	fx.install(field)
	ground.draw.connect(_draw_ground)
	glow.draw.connect(_draw_glow)

func clear() -> void:
	_live=false
	history.clear()
	fx.reset()
	_ground.queue_redraw()
	_glow.queue_redraw()

func begin_cast(windup_seconds: float) -> void:
	clear()
	_windup=maxf(.001,windup_seconds)
	_live=true

## Inputs share the field's local coordinate system. since_hit is -1 until contact.
## Call once per simulation tick, after sampling the visible pose.
func sample_pose(clock: float, age: float, foot: Vector2, eye: Vector2, tusk: Vector2,
		forward: Vector2, heading_in_camera: Vector3, since_hit: float, release := 1.0) -> void:
	_clock=clock
	_age=age
	_foot=foot
	_eye=eye
	_tusk=tusk
	_forward=forward.normalized()
	_since_hit=since_hit
	_release=clampf(release,0.,1.)
	_trim()
	if _live:
		fx.sample(history,foot,tusk,_forward,age,_windup,clock,since_hit)
		fx.update_eye(eye,_forward,_boss,age,clock,since_hit,_release)
		if _boss: fx.update_shell(true,tusk,heading_in_camera.normalized(),clock,since_hit,_release)
	_ground.queue_redraw()
	_glow.queue_redraw()

## End a normal cast. Continue sample_pose (or advance_tail) on the combat clock
## during recovery; the trail fades at its recorded world positions.
func end_cast() -> void:
	_live=false
	fx.eye_fire.hide()
	fx.shell.hide()
	_ground.queue_redraw()
	_glow.queue_redraw()

func advance_tail(clock: float) -> void:
	_clock=clock
	_trim()
	_glow.queue_redraw()

func set_effect_level(level: int) -> void:
	_ground.visible = level < 2
	_glow.visible = level < 2
	fx.eye_fire.visible = fx.eye_fire.visible and level < 2
	fx.shell.visible = fx.shell.visible and level == 0

func _trim() -> void:
	while not history.is_empty() and _clock-float(history.front().at)>.59:
		history.pop_front()

func _draw_ground() -> void:
	if _live:
		fx.draw_ground(_ground,_foot,_age,_windup,_clock,_boss,_ring,_release)

func _draw_glow() -> void:
	fx.light.draw_wake(_glow,history,_clock,_release,true)
	if _live:
		fx.draw_head(_glow,_eye,_tusk,_forward,_age,_windup,_clock,_boss,_since_hit,_release)

func _exit_tree() -> void:
	if is_instance_valid(_ground):
		_ground.draw.disconnect(_draw_ground)
		_ground.queue_redraw()
	if is_instance_valid(_glow):
		_glow.draw.disconnect(_draw_glow)
		_glow.queue_redraw()
	for sprite in [fx.eye_fire,fx.shell]:
		if is_instance_valid(sprite) and not sprite.is_queued_for_deletion(): sprite.queue_free()

static func head_anchor(rig: Skeleton3D, camera: Camera3D, boss: bool, eye: bool) -> Vector3:
	var local_tip:=Vector3(.196,.454,-.013) if boss else Vector3(.119,.315,-.057)
	if eye: local_tip=Vector3(.17,.22,-.155) if boss else Vector3(.12,.14,-.11)
	if rig.global_basis.x.dot(camera.global_basis.z)<0.: local_tip.x=-local_tip.x
	return rig.to_global(rig.get_bone_global_pose(rig.find_bone("head"))*local_tip)

static func camera_heading(camera: Camera3D, world_forward: Vector3) -> Vector3:
	var axes:=camera.global_basis.orthonormalized()
	var f:=world_forward.slide(Vector3.UP).normalized()
	return Vector3(f.dot(axes.x),-f.dot(axes.y),f.dot(axes.z))
