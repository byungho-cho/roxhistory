extends Control

signal exited

const Model := preload("res://assets/characters/bau-lab/bau-back-carry.glb")
const Camera := preload("res://scripts/battlefield_camera.gd")
const MotionView := preload("res://scripts/motion_lab_view.gd")
const HuntArt := preload("res://scripts/hunt_match_art.gd")
const VIEW := Vector2(960, 540)
# Distances and cycles from the back-carry motion preview.
const MOTIONS := {
	"Bau_Idle": ["대기", 84.0 / 30.0, 0.0],
	"Bau_Walk": ["걷기", 38.0 / 30.0, .435 / .61],
	"Bau_Run": ["달리기", 26.0 / 30.0, .69 / .43],
}

var app: Node
var view := MotionView.new()
var field := Control.new()
var actor := Node3D.new()
var camera := Camera3D.new()
var shadow := Node2D.new()
var animator: AnimationPlayer
var motion := ""
var elapsed := 0.0


func _ready() -> void:
	name = "BauMotionLab"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_setup_actor()
	var actions := {}
	var durations := {}
	for clip: String in MOTIONS:
		if animator.has_animation(clip):
			actions[clip] = MOTIONS[clip][0]
			durations[clip] = MOTIONS[clip][1]
	add_child(view)
	view.setup(app, "bau", field, actions, durations, _play, func(): exited.emit())
	view.select_initial("Bau_Idle")


func _setup_actor() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(VIEW)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	field.add_child(shadow)
	shadow.scale = Vector2(1.0, .4)
	shadow.draw.connect(func(): shadow.draw_circle(Vector2.ZERO, 28.0, Color(.19, .13, .07, .25), true, -1.0, true))
	HuntArt.picture(field, viewport.get_texture(), Rect2(Vector2.ZERO, VIEW))
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("fffaf2")
	environment.environment.ambient_light_energy = .60
	viewport.add_child(environment)
	for spec: Array in [[Vector3(-48, -35, 0), .64], [Vector3(-32, 135, 0), .33]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = spec[0]
		light.light_energy = spec[1]
		viewport.add_child(light)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 6.40
	viewport.add_child(camera)
	Camera.orbit(camera, Vector3.UP * .85, 10.0)
	camera.current = true
	viewport.add_child(actor)
	actor.rotation.y = deg_to_rad(126.6)
	var model := Model.instantiate() as Node3D
	actor.add_child(model)
	model.position.y = .95248
	animator = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL


func _play(clip: String) -> void:
	actor.position = Vector3.ZERO
	shadow.position = camera.unproject_position(actor.position)
	view.update_nameplate(shadow.position)
	_start_clip(clip)


func _start_clip(clip: String) -> void:
	motion = clip
	elapsed = 0.0
	animator.stop()
	animator.play(clip)
	animator.pause()
	animator.seek(0.0, true)


func _process(delta: float) -> void:
	if app != null and not app.application_active:
		return
	elapsed += delta * view.speed
	var spec: Array = MOTIONS[motion]
	var duration := float(spec[1])
	if motion == "Bau_Idle":
		animator.seek(fposmod(elapsed, duration), true)
	else:
		actor.position = Vector3.ZERO if view.fixed_path else actor.basis.z * float(spec[2]) * minf(elapsed / duration, 1.0)
		shadow.position = camera.unproject_position(actor.position)
		view.update_nameplate(shadow.position)
		if elapsed >= duration:
			_start_clip("Bau_Idle")
		else:
			animator.seek(minf(elapsed, animator.current_animation_length), true)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		exited.emit()
		get_viewport().set_input_as_handled()
