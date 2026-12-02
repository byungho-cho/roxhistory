extends Control

signal exited

const Rig := preload("combat_rig.gd")
const Water := preload("water_barrage.gd")
const Heal := preload("healing_droplets.gd")
const Guard := preload("water_guard.gd")
const Pressure := preload("charge_pressure.gd")
const Charge := preload("res://scripts/res056/boar_charge_view.gd")
const Camera := preload("res://scripts/battlefield_camera.gd")
const PreyArt := preload("res://scripts/hunt_production_prey_effects.gd")
const RallyCloud := preload("res://scripts/saebom_rally_cloud.gd")
const Layout := preload("res://scripts/viewport_layout.gd")
const Roster := preload("res://scripts/motion_lab_roster.gd")
const Ground := preload("res://assets/ui/hunting-formation/clearing-dirt.png")
const Boar := preload("res://assets/animals/res050/juvenile-boar-latest.glb")
const FRAME_RATE := 30.0
const VIEW := Vector2(960,540)
const HEADING := deg_to_rad(126.6)
const CHARGE_IMPACT := 83.0 / FRAME_RATE
const GUARD_OPEN := 71.0 / FRAME_RATE
const CHARGE_WINDUP := 20.0 / FRAME_RATE
const CHARGE_VISUAL_END := 91.0 / FRAME_RATE
const BASIC_RELEASES := [.67]
const BARRAGE_RELEASES := [1.80, 2.23, 3.51]
const DUEL_DAMAGE := 9
const HEAL_HP := 38
const MAX_HP := 100
const BAR_WIDTH := 43.0
const ACTIONS := {
	"idle": "대기", "walk": "걷기", "run": "달리기", "stop": "정지", "draw": "발도",
	"ready": "전투 대기", "basic": "평타", "barrage": "물화살 2SP", "heal": "아군 치유 3SP", "hit": "일반 피격",
	"charge": "돌진 피격", "parry": "물방패 패링", "fall": "넉다운", "stand": "일어서기", "death": "사망",
}
# Half-open frame ranges from the approved travel sequence in gahui-combat-retouch.json.
const TRAVEL_FRAMES := {
	"walk": Vector2i(49, 115), "run": Vector2i(227, 287),
	"stop": Vector2i(399, 529), "draw": Vector2i(529, 578),
}

var app: Node
var ui := Control.new()
var field := Control.new()
var under := Node2D.new()
var front := Node2D.new()
var bars := Node2D.new()
var scene := Node3D.new()
var camera := Camera3D.new()
var rig := Rig.new()
var water := Water.new()
var guard := Guard.new()
var pressure := Pressure.new()
var charge := Charge.new()
var healing := [Heal.new(), Heal.new()]
var art := PreyArt.new()
var prey := Boar.instantiate() as Node3D
var prey_skeleton: Skeleton3D
var prey_player: AnimationPlayer
var prey_clip := ""
var home_trunk := Vector3.ZERO
var status: Label
var motion_data: Dictionary
var forward := Vector3.ZERO
var hero_foot := Vector3.ZERO
var prey_foot := Vector3.ZERO
var enemy_slot := Vector3.ZERO
var active := ""
var age := 0.0
var clock := 0.0
var hp: Array[int] = [MAX_HP, MAX_HP] # Lab-only state, independent of any campaign save.
var ally_hp: Array[int] = []
var allies: Array[Node3D] = []
var ally_feet: Array[Vector3] = []
var ally_heads: Array[Vector3] = []
var guarded := false
var landed := false
var cast_hits := 0
var prey_hit_at := -INF
var charge_started := false
var charge_complete := true


func _ready() -> void:
	name = "GahuiCombatRetouchLab"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	motion_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/gahui-combat-retouch.json"))
	var background := _texture(Ground, TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.size = VIEW
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	ui.add_child(field)
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.size = VIEW
	field.add_child(under)
	under.draw.connect(_draw_rings)
	healing[0].rear = true
	field.add_child(healing[0])
	_setup_scene()
	field.add_child(front)
	field.add_child(bars)
	bars.draw.connect(_draw_bars)
	field.add_child(healing[1])
	add_child(charge)
	charge.setup(front, under, front, false, art.ring_band)
	_button("닫기", "GahuiRetouchClose", Rect2(18,16,65,41), _exit)
	var title := _label("가희 전투 리터치", Rect2(98,16,280,41), 25)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if is_instance_valid(app):
		Roster.add_to(ui, app, "gahui")
	_button("초기화", "GahuiRetouchReset", Rect2(854,16,88,41), _reset)
	status = _label("검수할 동작을 선택하세요.", Rect2(130,71,700,36), 20)
	var i := 0
	for key: String in ACTIONS:
		var at := Vector2(92 + (i % 5) * 158, 391 + floori(i / 5.0) * 47)
		_button(ACTIONS[key], key, Rect2(at, Vector2(144,40)), _start.bind(key))
		i += 1
	resized.connect(_layout)
	_layout()
	_reset()


func _setup_scene() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(VIEW)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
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
	prey.rotation.y = HEADING + PI
	prey.scale = Vector3.ONE * 1.13
	prey_skeleton = prey.find_children("*", "Skeleton3D", true, false)[0]
	prey_player = _manual_player(prey)
	_sample_prey("req046_idle", 0.0, Vector3.ZERO, false)
	home_trunk = _bone(prey_skeleton, "trunk")
	scene.add_child(rig)
	rig.rotation.y = HEADING
	rig.grip = motion_data.grip
	rig.cast_grip = motion_data.cast_grip
	rig.initialize(prey)
	scene.add_child(water)
	scene.add_child(guard)
	scene.add_child(pressure)


func _manual_player(model: Node3D) -> AnimationPlayer:
	var animator := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	return animator


func _bone(skeleton: Skeleton3D, key: String) -> Vector3:
	var index := skeleton.find_bone(key)
	return skeleton.to_global(skeleton.get_bone_global_pose(index).origin) if index >= 0 else skeleton.global_position


func _ensure_healing_allies() -> void:
	if not allies.is_empty(): return
	# Recipients use the game's current models. The water and cast are the
	# approved four-target take, as opposed to four copies of the caster.
	var resources := [
		"res://battlefield_reset/han_motion/Han-Battle-Ultra-Rigged-12k.glb",
		"res://assets/characters/res060/uram-combat.glb",
		"res://assets/characters/saebom-approved/saebom.glb"
	]
	for i in resources.size():
		var model := (load(resources[i]) as PackedScene).instantiate() as Node3D
		scene.add_child(model)
		var animator := _manual_player(model)
		var pick := ""
		for key: String in animator.get_animation_list():
			if key.to_lower().contains("ready") or key.to_lower().contains("idle"):
				pick = key
				break
		if pick.is_empty(): pick = animator.get_animation_list()[0]
		animator.play(pick)
		animator.pause()
		animator.seek(0.0, true)
		model.scale = Vector3.ONE * .85
		var floor_offset: Vector2 = [Vector2(-166,-45), Vector2(-112,99), Vector2(114,100)][i]
		var foot := _floor_point(camera.unproject_position(Vector3.ZERO) + floor_offset)
		# Keep the imported feet on the same floor as Gahui.
		var lowest := INF
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if mesh.skin == null: continue
			var posed := mesh.bake_mesh_from_current_skeleton_pose()
			if posed == null: continue
			for surface in posed.get_surface_count():
				for vertex: Vector3 in posed.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
					lowest = minf(lowest, mesh.to_global(vertex).y)
		model.position = foot - Vector3.UP * (lowest if is_finite(lowest) else 0.0)
		model.rotation.y = HEADING
		var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		skeleton.force_update_all_bone_transforms()
		var head_bone := "Head" if skeleton.find_bone("Head") >= 0 else "head"
		ally_heads.append(_bone(skeleton, head_bone))
		ally_feet.append(foot)
		model.hide()
		allies.append(model)


func _floor_point(screen: Vector2) -> Vector3:
	var start := camera.project_ray_origin(screen)
	var delta := camera.project_ray_normal(screen)
	return start + delta * (-start.y / delta.y)


func _texture(image: Texture2D, stretch: TextureRect.StretchMode) -> TextureRect:
	var result := TextureRect.new()
	result.texture = image
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = stretch
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


func _layout() -> void:
	var bounds := Layout.content_rect(size)
	var scale_factor := minf(bounds.size.x / VIEW.x, bounds.size.y / VIEW.y)
	ui.scale = Vector2.ONE * scale_factor
	ui.position = bounds.position + (bounds.size - VIEW*scale_factor) * .5


func _button(text: String, key: String, rect: Rect2, callback: Callable) -> Button:
	var button := DemoButton.new()
	button.name = key
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_stylebox_override("normal", DemoArt.button_style(false))
	button.add_theme_stylebox_override("hover", DemoArt.button_style(true))
	button.add_theme_stylebox_override("pressed", DemoArt.button_style(true))
	button.pressed.connect(callback)
	ui.add_child(button)
	return button


func _label(text: String, rect: Rect2, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("fff0cd"))
	label.add_theme_color_override("font_outline_color", Color("24180d"))
	label.add_theme_constant_override("outline_size", 5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(label)
	return label


func _reset() -> void:
	_start("")


func _start(key: String) -> void:
	active = key
	age = 0.0
	hp[0] = 55 if key == "heal" else MAX_HP
	hp[1] = MAX_HP
	ally_hp = [46, 52, 58]
	guarded = false
	landed = false
	cast_hits = 0
	prey_hit_at = -INF
	charge_started = false
	charge_complete = key not in ["charge", "parry"]
	rig.launches.clear()
	water.clear()
	guard.hide()
	pressure.hide()
	charge.clear()
	if key == "heal": _ensure_healing_allies()
	for ally in allies: ally.visible = key == "heal"
	if key == "death": hp[0] = 0
	status.text = ACTIONS.get(key, "검수할 동작을 선택하세요.")
	_present(0.0)


func _process(delta: float) -> void:
	if app != null and not app.application_active: return
	clock += delta
	age += delta
	_present(delta)


func _present(delta: float) -> void:
	hero_foot = Vector3.ZERO
	var clip := "09_CombatReady"
	var t := fposmod(age, rig.duration(clip))
	var belt := false
	var prey_key := "req046_idle"
	var prey_time := fposmod(age, 1.6)
	var retreat := 0.0
	match active:
		"idle":
			clip = "01_Idle"
			t = fposmod(age, rig.duration(clip))
			belt = true
		"walk", "run", "stop", "draw":
			var frames: Array = motion_data.walk
			var span: Vector2i = TRAVEL_FRAMES[active]
			var frame := span.x + floori(age * FRAME_RATE)
			var row: Array = frames[mini(frame, span.y - 1)]
			hero_foot = Basis(Vector3.UP, HEADING) * Vector3(0,0,row[2])
			if frame < span.y:
				clip = row[0]
				t = row[1]
				belt = row[3] or (clip == "09a_Draw" and t < .60)
			elif active != "draw":
				clip = "01_Idle"
				t = fposmod(age - (span.y - span.x) / FRAME_RATE, rig.duration(clip))
				belt = true
		"basic":
			clip = "10_WaterBasic" if age < 1.45 else clip
			if clip == "10_WaterBasic": t = age
		"barrage":
			var frames: Array = motion_data.barrage
			if age * FRAME_RATE < frames.size():
				clip = "11_WaterBarrage2SP"
				t = frames[floori(age * FRAME_RATE)]
		"heal":
			clip = "12_AreaHeal3SP" if age < 74.0/FRAME_RATE else clip
			if clip == "12_AreaHeal3SP": t = age
		"hit":
			if age < .85:
				prey_key = "req046_basic_attack"
				prey_time = age
			if age >= .5 and not landed:
				landed = true
				hp[0] = maxi(0, hp[0]-13)
			if age >= .5 and age < 1.62:
				clip = "13_Hit"
				t = age - .5
		"charge", "parry":
			guarded = active == "parry" and age >= GUARD_OPEN
			var frames: Array = motion_data.guarded if guarded else motion_data.unguarded
			if age * FRAME_RATE < frames.size():
				var row: Array = frames[floori(age * FRAME_RATE)]
				prey_key = row[0]
				prey_time = row[1]
				retreat = 1.22 * smoothstep(0.0,.72,row[3]) if row[2] == "retreat" else 1.22 * (1.0-smoothstep(0.0,1.0,row[3])) if row[2] == "rush" else 0.0
			if age >= CHARGE_IMPACT and not landed:
				landed = true
				if guarded:
					status.text = "패링 성공"
				else:
					hp[0] = maxi(0, hp[0]-27)
					status.text = "돌진 명중 · 큰 피격"
			if guarded and age < GUARD_OPEN + 3.60:
				clip = "19_ParryBrace"
				t = age - GUARD_OPEN
			elif not guarded and age >= CHARGE_IMPACT and age < CHARGE_IMPACT + 3.20:
				clip = "20_SkillHeavyStagger"
				t = age - CHARGE_IMPACT
		"fall":
			clip = "15_Knockdown"
			t = minf(age, 90.0 / FRAME_RATE)
		"stand":
			if age < 102.0 / FRAME_RATE:
				clip = "16_Stand"
				t = age
		"death":
			clip = "17_Death"
			t = minf(age, rig.duration(clip)-.001)
	if clock - prey_hit_at < .8:
		prey_key = "req046_hit"
		prey_time = clock - prey_hit_at
	prey_foot = enemy_slot + forward * retreat
	_sample_prey(prey_key, prey_time, prey_foot, true)
	rig.position = hero_foot
	rig.sample(clip, t, belt, delta, clock)
	_sample_water()
	_sample_charge(clip, t)
	_sample_heal()
	under.queue_redraw()
	bars.queue_redraw()


func _sample_prey(clip: String, t: float, at: Vector3, correct_drift: bool) -> void:
	if clip != prey_clip:
		prey_player.play(clip)
		prey_player.pause()
		prey_clip = clip
	prey.position = at
	prey_player.seek(fposmod(t, prey_player.current_animation_length) if clip == "req046_idle" else t, true)
	prey_skeleton.force_update_all_bone_transforms()
	if correct_drift:
		var drift := _bone(prey_skeleton, "trunk") - at - home_trunk
		prey.position -= Vector3(drift.x, 0.0, drift.z)


func _sample_water() -> void:
	var barrage := active == "barrage"
	if not barrage and active != "basic": return
	var releases := BARRAGE_RELEASES if barrage else BASIC_RELEASES
	for i in releases.size():
		if age >= releases[i] and not rig.launches.has(i):
			rig.launches[i] = rig.staff_tip()
		if i == cast_hits and age >= releases[i] + Rig.FLIGHT_SECONDS:
			cast_hits += 1
			hp[1] = maxi(0, hp[1] - (DUEL_DAMAGE if barrage else RallyCloud.SOLO_BASE))
			prey_hit_at = clock
	water.draw(4 if barrage else 3, age, rig, camera, _bone(prey_skeleton, "head"))


func _sample_charge(clip: String, t: float) -> void:
	var head := Charge.head_anchor(prey_skeleton, camera, false, false)
	var guarded_pose := t if clip == "19_ParryBrace" else -1.0
	guard.sample_guard(guarded_pose, hero_foot, rig.staff_tip(), forward, camera)
	pressure.sample_flow(guarded_pose, head, guard.to_global(guard.CONTACT), -forward)
	if active in ["charge", "parry"] and age >= CHARGE_WINDUP and age < CHARGE_VISUAL_END:
		if not charge_started:
			charge_started = true
			charge.begin_cast(1.6)
		var origin := camera.unproject_position(prey_foot)
		var eye := Charge.head_anchor(prey_skeleton, camera, false, true)
		charge.sample_pose(clock, age-CHARGE_WINDUP, origin, camera.unproject_position(eye), camera.unproject_position(head),
			origin.direction_to(camera.unproject_position(hero_foot)), Charge.camera_heading(camera,-forward), age-CHARGE_IMPACT)
	elif charge_started and not charge_complete:
		charge_complete = true
		charge.end_cast()
	charge.advance_tail(clock)


func _sample_heal() -> void:
	var healing_now := active == "heal"
	for effect in healing:
		effect.visible = healing_now
	if not healing_now: return
	var feet := PackedVector2Array([camera.unproject_position(hero_foot)])
	var heads := PackedVector2Array([camera.unproject_position(rig.head())-Vector2(0,11)])
	for i in ally_feet.size():
		heads.append(camera.unproject_position(ally_heads[i])-Vector2(0,12))
		feet.append(camera.unproject_position(ally_feet[i]))
	if age >= Heal.ARRIVAL and not landed:
		landed = true
		hp[0] = mini(MAX_HP,hp[0]+HEAL_HP)
		for i in ally_hp.size(): ally_hp[i] = mini(MAX_HP, ally_hp[i]+HEAL_HP)
		status.text = "가희와 아군 3명 치유"
	for effect in healing:
		effect.time0 = age
		effect.feet = feet
		effect.heads = heads
		effect.source = camera.unproject_position(rig.staff_tip())
		if age <= Heal.RELEASE: effect.launch_from = effect.source
		effect.queue_redraw()


func _draw_rings() -> void:
	var ring_size := Vector2(81,46)
	art.draw_ground_ring(under,Rect2(camera.unproject_position(hero_foot)-ring_size*.5,ring_size),true)
	art.draw_ground_ring(under,Rect2(camera.unproject_position(prey_foot)-ring_size*.5,ring_size),false)


func _draw_bars() -> void:
	_draw_bar(rig.head(), hp[0], Color("62c5ec"))
	_draw_bar(_bone(prey_skeleton,"head")+Vector3.UP*.34, hp[1], Color("f77e74"))
	if active != "heal": return
	for i in ally_heads.size():
		_draw_bar(ally_heads[i], ally_hp[i], Color("79e5af"))


func _draw_bar(head: Vector3, value: int, tint: Color) -> void:
	var at := camera.unproject_position(head)-Vector2(BAR_WIDTH*.5,19)
	bars.draw_rect(Rect2(at, Vector2(BAR_WIDTH, 5)),Color("273a40"))
	bars.draw_rect(Rect2(at+Vector2.ONE,Vector2((BAR_WIDTH-2.0)*value/MAX_HP,3)),tint)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_exit()
		get_viewport().set_input_as_handled()


func _exit() -> void:
	exited.emit()
