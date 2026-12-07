extends Control

var render_viewport: SubViewport

signal exited

const Tempo := preload("res://scripts/combat_action_tempo.gd")
const HuntAudio := preload("res://scripts/hunt_audio.gd")
const BASIC_SOUND := preload("res://gahui_trial/combat_retouch/approved_audio/01_basic_approved80.wav")
const GENERAL_FINAL_SOUND := preload("res://gahui_trial/combat_retouch/approved_audio/02_general_final_stem.wav")
const HEAL_SOUND := preload("res://gahui_trial/combat_retouch/approved_audio/03_ultimate_approved6s.wav")
const Stage := preload("res://scripts/motion_lab_stage.gd")
var stage: Stage
var ready_lead := 0.0
var ready_origin := Vector3.ZERO
const Rig := preload("combat_rig.gd")
const Res073 := preload("res073_fx.gd")
const Basic := preload("res073_basic.gd")
const Guard := preload("water_guard.gd")
const Pressure := preload("charge_pressure.gd")
const Charge := preload("res://scripts/res056/boar_charge_view.gd")
const Camera := preload("res://scripts/battlefield_camera.gd")
const PreyArt := preload("res://scripts/hunt_production_prey_effects.gd")
const RallyCloud := preload("res://scripts/saebom_rally_cloud.gd")
const MotionView := preload("res://scripts/motion_lab_view.gd")
const Boar := preload("res://assets/animals/res050/juvenile-boar-latest.glb")
const FRAME_RATE := 30.0
const VIEW := Vector2(960,540)
const HEADING := deg_to_rad(126.6)
const CHARGE_IMPACT := 83.0 / FRAME_RATE
const GUARD_OPEN := 71.0 / FRAME_RATE
const CHARGE_WINDUP := 20.0 / FRAME_RATE
const CHARGE_VISUAL_END := 91.0 / FRAME_RATE
const BASIC_RELEASE := .50
const BASIC_CONTACT := .60
const BARRAGE_DAMAGE_SHOTS := [0, 1, 3]
const DUEL_DAMAGE := 9
const HEAL_HP := 38
const MAX_HP := 100
const BAR_WIDTH := 43.0
const ACTIONS := {"idle":"대기","walk":"걷기","run":"달리기","stop":"감속·정지","ready":"전투 준비","hit":"일반 피격","heavy":"큰 피격","fall":"넉다운(일어서기)","death":"사망","basic":"평타","barrage":"일반스킬","heal":"궁극기"}
const PREVIEW_DURATIONS := {"idle":2.0,"walk":2.2,"run":2.0,"stop":4.4,"ready":3.35,"hit":1.7,"heavy":3.2,"fall":6.5,"death":3.6,"basic":1.6,"barrage":3.0,"heal":4.8}
const ENCOUNTER_PREVIEWS := ["basic", "barrage", "heal", "hit", "charge", "parry"]
# Half-open frame ranges from the approved travel sequence in gahui-combat-retouch.json.
const TRAVEL_FRAMES := {
	"walk": Vector2i(49, 115), "run": Vector2i(227, 287),
	"stop": Vector2i(422, 529), "draw": Vector2i(529, 578),
}

var one_on_one := false
var app: Node
var view := MotionView.new()
var preview_audio := HuntAudio.new()
var approved_audio := AudioStreamPlayer.new()
var heal_audio := AudioStreamPlayer.new()
var cast_audio:Array[AudioStreamPlayer]=[]
var field := Control.new()
var under := Node2D.new()
var prey_ring := Node2D.new()
var prey_dim := StandardMaterial3D.new()
var prey_meshes: Array[Node] = []
var front := Node2D.new()
var bars := Node2D.new()
var scene := Node3D.new()
var camera := Camera3D.new()
var rig := Rig.new()
var basic := Basic.new()
var cast_dim := ColorRect.new()
var guard := Guard.new()
var pressure := Pressure.new()
var charge := Charge.new()
var art := PreyArt.new()
var prey := Boar.instantiate() as Node3D
var prey_skeleton: Skeleton3D
var prey_player: AnimationPlayer
var prey_clip := ""
var home_trunk := Vector3.ZERO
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
var water_launches := {}
var water_hits := {}
var prey_hit_at := -INF
var charge_started := false
var charge_complete := true


func _ready() -> void:
	if one_on_one:
		prey.free()
		prey = preload("res://assets/animals/res050/forest-deer-latest.glb").instantiate()
	name = "GahuiCombatRetouchLab"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	motion_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/gahui-combat-retouch.json"))
	add_child(preview_audio)
	approved_audio.bus = &"Combat"
	add_child(approved_audio)
	cast_audio.append(approved_audio)
	for i in 3:
		var voice:=AudioStreamPlayer.new();voice.bus=&"Combat";add_child(voice);cast_audio.append(voice)
	heal_audio.bus=&"Combat"
	heal_audio.pitch_scale=1.0
	add_child(heal_audio)
	add_child(view)
	var durations:=PREVIEW_DURATIONS.duplicate()
	for key in ["basic","barrage","heal"]:durations[key]/=Tempo.rate("gahui",key)
	durations.basic=1.2/Tempo.rate("gahui","basic")+.4
	view.setup(app, "gahui", field, ACTIONS, durations, _start, _exit, not one_on_one)
	cast_dim.size = VIEW
	cast_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cast_dim.hide()
	field.add_child(cast_dim)
	field.add_child(under)
	field.add_child(prey_ring)
	under.draw.connect(_draw_rings)
	prey_ring.draw.connect(_draw_prey_ring)
	_setup_scene()
	field.add_child(front)
	front.add_child(basic)
	front.draw.connect(_draw_water)
	field.add_child(bars)
	bars.draw.connect(_draw_bars)
	add_child(charge)
	charge.setup(front, under, front, false, art.ring_band)
	if one_on_one:
		Stage.align_camera(camera)
		enemy_slot = Stage.floor_point(camera,Stage.ENEMY)
		Stage.hide_meshes(prey)
		under.hide()
		prey_ring.hide()
		bars.hide()
		stage = Stage.new()
		stage.setup(field)
	view.select_initial("idle")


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
	prey_meshes = prey.find_children("*", "MeshInstance3D", true, false)
	prey_dim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	prey_dim.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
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


func _start(key: String) -> void:
	ready_lead = 107.0/FRAME_RATE if key=="ready" and active in ["walk","run"] else 0.0
	ready_origin = hero_foot if key=="ready" else Vector3.ZERO
	var natural_finish:bool=(active=="basic" and age>=1.2) or (active=="barrage" and age>=3.) or (active=="heal" and age>=4.8)
	if not natural_finish or key=="death":
		for voice in cast_audio:voice.stop()
	if key=="death":heal_audio.stop()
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
	basic.contact = Vector2.INF
	basic.launch = Vector2.INF
	water_launches.clear()
	water_hits.clear()
	guard.hide()
	pressure.hide()
	charge.clear()
	if key == "heal":_play_approved_audio(HEAL_SOUND)
	if key == "heal" and not one_on_one: _ensure_healing_allies()
	for ally in allies: ally.visible = key == "heal"
	if key == "death": hp[0] = 0
	_present(0.0)


func _process(delta: float) -> void:
	var enabled: bool = app != null and app.application_active and bool(app.settings.get_value("app", "sound", true))
	preview_audio.update(enabled, false)
	if not enabled:
		for voice in cast_audio:voice.stop()
	if app!=null:
		heal_audio.stream_paused=not app.application_active
		if not bool(app.settings.get_value("app","sound",true)):heal_audio.stop()
	if app != null and not app.application_active:
		render_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	render_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	delta *= view.speed
	clock += delta
	age += delta*Tempo.rate("gahui",active)
	_present(delta)


func _present(delta: float) -> void:
	hero_foot = ready_origin if active=="ready" else Vector3.ZERO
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
			if not view.fixed_path:
				hero_foot = Basis(Vector3.UP, HEADING) * Vector3(0,0,float(row[2])-(float(frames[422][2]) if active=="stop" else 0.0))
			if frame < span.y:
				clip = row[0]
				t = row[1]
				belt = row[3] or (clip == "09a_Draw" and t < .60)
			elif active != "draw":
				clip = "01_Idle"
				t = fposmod(age - (span.y - span.x) / FRAME_RATE, rig.duration(clip))
				belt = true
		"ready":
			if age < ready_lead:
				var frames: Array = motion_data.walk
				var row: Array = frames[mini(422+floori(age*FRAME_RATE),528)]
				if not view.fixed_path: hero_foot += Basis(Vector3.UP,HEADING)*Vector3(0,0,float(row[2])-float(frames[422][2]))
				clip = row[0]
				t = row[1]
				belt = row[3]
			else:
				if ready_lead > 0 and not view.fixed_path:
					var frames: Array = motion_data.walk
					hero_foot += Basis(Vector3.UP,HEADING)*Vector3(0,0,float(frames[528][2])-float(frames[422][2]))
				clip = "09a_Draw" if age-ready_lead < rig.duration("09a_Draw") else "09_CombatReady"
				t = age-ready_lead if clip == "09a_Draw" else age-ready_lead-rig.duration("09a_Draw")
		"heavy":
			clip = "14_HeavyHit"
			t = minf(age,rig.duration(clip))
		"basic":
			clip = "10_WaterBasic" if age < 1.20 else clip
			if clip == "10_WaterBasic": t = age
		"barrage":
			var frames: Array = motion_data.barrage
			if age < PREVIEW_DURATIONS.barrage:
				clip = "11_WaterBarrage2SP"
				t = Res073.source_pose(age * FRAME_RATE, frames)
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
					view.set_action_status("패링 성공")
				else:
					hp[0] = maxi(0, hp[0]-27)
					view.set_action_status("돌진 명중 · 큰 피격")
			if guarded and age < GUARD_OPEN + 3.60:
				clip = "19_ParryBrace"
				t = age - GUARD_OPEN
			elif not guarded and age >= CHARGE_IMPACT and age < CHARGE_IMPACT + 3.20:
				clip = "20_SkillHeavyStagger"
				t = age - CHARGE_IMPACT
		"fall":
			clip = "15_Knockdown"
			t = minf(age,90.0/FRAME_RATE)
			if age >= 90.0/FRAME_RATE:
				clip = "16_Stand"
				t = minf(age-90.0/FRAME_RATE,rig.duration(clip))
		"stand":
			if age < 102.0 / FRAME_RATE:
				clip = "16_Stand"
				t = age
		"death":
			clip = "17_Death"
			t = minf(age, rig.duration(clip)-.001)
	if active!="basic" and clock - prey_hit_at < .8:
		prey_key = "req046_hit"
		prey_time = clock - prey_hit_at
	prey_foot = enemy_slot + forward * retreat
	_sample_prey(prey_key, prey_time, prey_foot, true)
	prey.visible = one_on_one or view.preview_focus in ["all", "wild"] or (view.preview_focus == "auto" and active in ENCOUNTER_PREVIEWS)
	rig.visible = view.preview_focus != "wild"
	rig.position = hero_foot
	rig.sample(clip, t, belt, delta*Tempo.rate("gahui",active), clock)
	view.update_nameplate(camera.unproject_position(hero_foot))
	_sample_water()
	_sample_charge(clip, t)
	_sample_heal()
	under.queue_redraw()
	bars.queue_redraw()
	if stage != null:
		stage.sample(clock,camera.unproject_position(_bone(rig.sk,"Head")),camera.unproject_position(hero_foot),float(hp[0])/MAX_HP,float(hp[1])/MAX_HP)


func _sample_prey(clip: String, t: float, at: Vector3, correct_drift: bool) -> void:
	if one_on_one and clip == "req046_hit": clip = "req046_idle"
	if not prey_player.has_animation(clip):
		clip = "req046_idle"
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
	var aim := camera.unproject_position(_bone(prey_skeleton, "trunk"))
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
			_record_water_hit(RallyCloud.SOLO_BASE)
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
					_record_water_hit(DUEL_DAMAGE)
	cast_dim.visible = rig.visible and active in ["barrage", "heal"]
	var dim := 0.0
	if cast_dim.visible:
		var fade := smoothstep(.12, .55, age) * (1.0 - smoothstep(PREVIEW_DURATIONS[active] - .65, PREVIEW_DURATIONS[active], age))
		dim = (.15 if active == "barrage" else .60) * fade
	cast_dim.color = Color(0, 0, 0, dim)
	var prey_opacity := dim if active == "heal" else 0.0
	prey_dim.albedo_color = Color(0, 0, 0, prey_opacity)
	for mesh: MeshInstance3D in prey_meshes:
		mesh.material_overlay = prey_dim if prey_opacity > 0.0 else null
	prey_ring.modulate = Color.WHITE.lerp(Color.BLACK, prey_opacity)
	prey_ring.queue_redraw()
	front.queue_redraw()


func _record_water_hit(damage: int) -> void:
	cast_hits += 1
	hp[1] = maxi(0, hp[1] - damage)
	prey_hit_at = clock


func _draw_water() -> void:
	if not rig.visible:
		return
	var head := camera.unproject_position(rig.head())
	if active == "barrage":
		var aim := camera.unproject_position(_bone(prey_skeleton, "trunk"))
		Res073.draw_barrage(front, age, head, aim, water_launches, water_hits,camera.unproject_position(rig.staff_tip()))
	elif active == "heal":
		var feet := PackedVector2Array([camera.unproject_position(hero_foot)])
		for foot in ally_feet:
			feet.append(camera.unproject_position(foot))
		Res073.draw_heal(front, age, head, feet)


func _sample_charge(clip: String, t: float) -> void:
	var head := Charge.head_anchor(prey_skeleton, camera, false, false)
	var guarded_pose := t if clip == "19_ParryBrace" else -1.0
	guard.sample_guard(guarded_pose, hero_foot, rig.staff_tip(), forward, camera)
	pressure.sample_flow(guarded_pose, head, guard.to_global(guard.CONTACT), -forward)
	if one_on_one: return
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
	if active == "heal" and age >= Res073.HEAL_CONTACT and not landed:
		landed = true
		hp[0] = mini(MAX_HP,hp[0]+HEAL_HP)
		if one_on_one: view.set_action_status("자신 회복 · %d/%d" % [hp[0], MAX_HP])
		for i in ally_hp.size(): ally_hp[i] = mini(MAX_HP, ally_hp[i]+HEAL_HP)
		view.set_action_status("가희와 아군 3명 치유")


func _play_approved_audio(stream: AudioStream, from_position := 0.0,voice_index:=0) -> void:
	if app!=null and (not app.application_active or not bool(app.settings.get_value("app","sound",true))):return
	var player:=heal_audio if stream==HEAL_SOUND else cast_audio[voice_index]
	player.stream = stream
	player.pitch_scale = 1.0
	player.play(from_position)


func _draw_rings() -> void:
	if _solo_preview(): return
	var ring_size := Vector2(81,46)
	if rig.visible:
		art.draw_ground_ring(under,Rect2(camera.unproject_position(hero_foot)-ring_size*.5,ring_size),true)
func _draw_prey_ring() -> void:
	if _solo_preview() or not prey.visible: return
	var ring_size := Vector2(81,46)
	art.draw_ground_ring(prey_ring,Rect2(camera.unproject_position(prey_foot)-ring_size*.5,ring_size),false)


func _draw_bars() -> void:
	if _solo_preview(): return
	if rig.visible: _draw_bar(rig.head(), hp[0], Color("62c5ec"))
	if prey.visible: _draw_bar(_bone(prey_skeleton,"head")+Vector3.UP*.34, hp[1], Color("f77e74"))
	if active != "heal": return
	for i in ally_heads.size():
		_draw_bar(ally_heads[i], ally_hp[i], Color("79e5af"))


func _solo_preview() -> bool:
	return view.preview_focus == "ally" or (view.preview_focus == "auto" and active not in ENCOUNTER_PREVIEWS)


func _draw_bar(head: Vector3, value: int, tint: Color) -> void:
	var at := camera.unproject_position(head)-Vector2(BAR_WIDTH*.5,19)
	bars.draw_rect(Rect2(at, Vector2(BAR_WIDTH, 5)),Color("273a40"))
	bars.draw_rect(Rect2(at+Vector2.ONE,Vector2((BAR_WIDTH-2.0)*value/MAX_HP,3)),tint)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_exit()
		get_viewport().set_input_as_handled()


func stop_preview_audio() -> void:
	for voice in cast_audio:voice.stop()
	heal_audio.stop()
	preview_audio.update(false, false)
	for player in preview_audio.pool: player.stop()
	preview_audio.han_attack.stop()


func _exit() -> void:
	stop_preview_audio()
	exited.emit()
