extends Control
## Approved Gahui presentation. Battle rules own opponents, damage, healing and SP.
const BASIC_SOUND=preload("res://gahui_trial/combat_retouch/approved_audio/01_basic_approved80.wav")
const GENERAL_FINAL_SOUND=preload("res://gahui_trial/combat_retouch/approved_audio/02_general_final_stem.wav")
const HEAL_SOUND=preload("res://gahui_trial/combat_retouch/approved_audio/03_ultimate_approved6s.wav")
const Rig=preload("res://scripts/gahui_approved/combat_rig.gd")
const Res073=preload("res://scripts/gahui_approved/res073_fx.gd")
const Basic=preload("res://scripts/gahui_approved/res073_basic.gd")
const Camera=preload("res://scripts/battlefield_camera.gd")
const Context=preload("res://scripts/combat_presentation_context.gd")
const FRAME_RATE=30.
const VIEW=Vector2(960,540)
const HEADING=deg_to_rad(126.6)
const BASIC_RELEASE=.50
const BASIC_CONTACT=.60
const BARRAGE_DAMAGE_SHOTS=[0,1,3]
const PREVIEW_DURATIONS={"barrage":3.0,"heal":4.8}
# Exact formerly sampled trunk offset; targeting needs no hidden test boar model.
const APPROVED_AIM_OFFSET=Vector3(.30005097,.43957,-.22283758)
var app:Node
var render_viewport:SubViewport
var view:=Context.new()
var field:=Control.new()
var front:=Node2D.new()
var scene:=Node3D.new()
var camera:=Camera3D.new()
var rig:=Rig.new()
var basic:=Basic.new()
var cast_dim:=ColorRect.new()
var prey:=Node3D.new()
var heal_audio:=AudioStreamPlayer.new()
var cast_audio:Array[AudioStreamPlayer]=[]
var motion_data:Dictionary
var forward:=Vector3.ZERO
var hero_foot:=Vector3.ZERO
var enemy_slot:=Vector3.ZERO
var active:=""
var age:=0.
var clock:=0.
var cast_hits:=0
var water_launches={}
var water_hits={}
var ally_feet:Array[Vector3]=[]
func _aim()->Vector3:return prey.global_position+APPROVED_AIM_OFFSET
func _record_water_hit(_damage:int)->void:cast_hits+=1

func _setup_scene() -> void:
	var viewport := SubViewport.new()
	render_viewport = viewport
	viewport.size = Vector2i(VIEW)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	viewport.add_child(scene)
	var model_layer := _texture(viewport.get_texture(), TextureRect.STRETCH_SCALE)
	model_layer.size = VIEW
	field.add_child(model_layer)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("fffbf6")
	environment.environment.ambient_light_energy = .47
	scene.add_child(environment)
	for spec: Array in [[Vector3(-48,-35,0),.57], [Vector3(-32,135,0),.28]]:
		var directional := DirectionalLight3D.new()
		directional.rotation_degrees = spec[0]
		directional.light_energy = spec[1]
		scene.add_child(directional)
	scene.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	var authored_axis := Basis(Vector3.UP, HEADING) * (Vector3(.38,0,4.2) / 1.45)
	forward = authored_axis.normalized()
	Camera.orbit(camera, Vector3.ZERO, 10.0)
	var metres_per_pixel := authored_axis.dot(camera.global_basis.x) / (142.0 * 960.0 / 681.0)
	camera.size = VIEW.y * metres_per_pixel
	enemy_slot = authored_axis * (160.0 / camera.unproject_position(authored_axis).distance_to(camera.unproject_position(Vector3.ZERO)))
	Camera.orbit(camera, enemy_slot * .48 + Vector3.UP * .55, 10.0)
	scene.add_child(prey)
	scene.add_child(rig)
	rig.rotation.y = HEADING
	rig.grip = motion_data.grip
	rig.cast_grip = motion_data.cast_grip
	rig.initialize(prey)

func _texture(image: Texture2D, stretch: TextureRect.StretchMode) -> TextureRect:
	var result := TextureRect.new()
	result.texture = image
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = stretch
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

func _sample_water() -> void:
	var aim := camera.unproject_position(_aim())
	var tip := camera.unproject_position(rig.staff_tip())
	basic.visible = active == "basic" and rig.visible
	if basic.visible:
		basic.elapsed = age
		basic.tip = tip
		basic.target = aim
		if age >= BASIC_RELEASE and not basic.launch.is_finite():
			basic.launch = tip
			# The original track's first impact is at 1.30s. After release, it
			# has the same .28s flight as the visible water arrow.
			_play_approved_audio(BASIC_SOUND)
		if age >= BASIC_CONTACT and cast_hits == 0:
			basic.contact = aim
			_record_water_hit(7)
		basic.queue_redraw()
	if active == "barrage":
		var head := camera.unproject_position(rig.head())
		for i in Res073.RELEASES.size():
			if age * FRAME_RATE >= Res073.RELEASES[i] and not water_launches.has(i):
				water_launches[i] = Res073.spear_origin(head) if i == 3 else tip
				_play_approved_audio(GENERAL_FINAL_SOUND if i==3 else BASIC_SOUND,0.,i)
			if age * FRAME_RATE >= Res073.CONTACTS[i] and not water_hits.has(i):
				water_hits[i] = aim
				# The extra volley cue does not add a fourth damage event.
				if i in BARRAGE_DAMAGE_SHOTS:
					_record_water_hit(9)
	cast_dim.visible = rig.visible and active in ["barrage", "heal"]
	var dim := 0.0
	if cast_dim.visible:
		var fade := smoothstep(.12, .55, age) * (1.0 - smoothstep(PREVIEW_DURATIONS[active] - .65, PREVIEW_DURATIONS[active], age))
		dim = (.15 if active == "barrage" else .60) * fade
	cast_dim.color = Color(0, 0, 0, dim)
	front.queue_redraw()

func _draw_water() -> void:
	if not rig.visible:
		return
	var head := camera.unproject_position(rig.head())
	if active == "barrage":
		var aim := camera.unproject_position(_aim())
		Res073.draw_barrage(front, age, head, aim, water_launches, water_hits,camera.unproject_position(rig.staff_tip()))
	elif active == "heal":
		var feet := PackedVector2Array([camera.unproject_position(hero_foot)])
		for foot in ally_feet:
			feet.append(camera.unproject_position(foot))
		Res073.draw_heal(front, age, head, feet)

func _play_approved_audio(stream: AudioStream, from_position := 0.0,voice_index:=0) -> void:
	if app!=null and (not app.application_active or not bool(app.settings.get_value("app","sound",true))):return
	var player:=heal_audio if stream==HEAL_SOUND else cast_audio[voice_index]
	player.stream = stream
	player.pitch_scale = 1.0
	player.play(from_position)

func _ready()->void:pass
