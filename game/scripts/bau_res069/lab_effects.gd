extends Node2D

signal contact_audio(cue: String, priority: int)

const Boar := preload("res://assets/characters/bau-res069/Juvenile-Boar-No-Death.glb")
const Charger := preload("res://assets/characters/bau-res069/charge.glb")
const Orb := preload("res://scripts/bau_res069/Basic/Bau-Orb-Impact-FX.gd")
const Tiger := preload("res://scripts/bau_res069/Tiger/Crimson-Qi.gd")
const Quake := preload("res://scripts/bau_res069/Quake/Fire-Quake.gd")
const Burn := preload("res://scripts/bau_res069/Quake/Enemy-Brand-Hit.gd")
const Guard := preload("res://scripts/bau_res069/Guard/Bau-Totem-Contact-FX.gd")
const Parry := preload("res://scripts/bau_res069/Parry/Bau-Fire-Aurora.gd")
const PREY_ACTIONS := [
	"Bau_10_Basic_Ember", "Bau_11_2SP_Crimson_Tiger", "Bau_12_3SP_Totem_Quake",
	"Bau_Totem_Guard", "Bau_Totem_Parry", "Bau_13_Hit", "Bau_14_Heavy",
	"Bau_15_Knockdown", "Bau_16_Stand", "Bau_17_Death",
]
const PREY_TRAIL := "res://data/bau-res069-charge.json"
const RINGS := preload("res://scripts/hunt_production_prey_effects.gd")

var one_on_one := false
var common_stage := false
var under := Node2D.new()
var actor: Node3D
var camera: Camera3D
var rig: Skeleton3D
var background: TextureRect
var ground_image := TextureRect.new()
var targets: Array[Node3D] = []
var charge: Node3D
var route: Array
var orb: Orb
var tiger: Tiger
var quake: Quake
var guard: Guard
var parry: Parry
var burns: Array[Burn] = []
var shot_origin := Vector2.ZERO
var shot_end := Vector2.ZERO
var shot_locked := false
var previous_age := -1.0
var rings := RINGS.new()

func configure(source: Node3D, lens: Camera3D, field: Control, terrain: TextureRect) -> void:
	actor = source
	camera = lens
	background = terrain
	add_child(ground_image)
	ground_image.hide()
	ground_image.texture = terrain.texture
	ground_image.size = field.size
	route = JSON.parse_string(FileAccess.get_file_as_string(PREY_TRAIL))
	for i in (1 if one_on_one else 3): targets.append(_prey(preload("res://assets/animals/res050/forest-deer-latest.glb") if one_on_one else Boar))
	charge = _prey(preload("res://assets/animals/res050/forest-deer-latest.glb") if one_on_one else Charger)
	under.draw.connect(_draw_rings)

func _prey(scene: PackedScene) -> Node3D:
	var unit := scene.instantiate() as Node3D
	actor.get_parent().add_child(unit)
	unit.scale = Vector3.ONE * .79 * 1.13
	unit.rotation.y = actor.rotation.y + PI
	unit.hide()
	_player(unit).callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	return unit

func _player(unit: Node3D) -> AnimationPlayer:
	return unit.find_children("*","AnimationPlayer",true,false)[0]

func _pose(unit: Node3D, clip: String, clock: float) -> void:
	var player := _player(unit)
	if one_on_one:
		if clip == "req046_hit": clip = "req046_idle"
		if clip == "FourStepCharge": clip = "req046_skill_execute"
	if not player.has_animation(clip): clip = "req046_idle"
	if player.assigned_animation != clip:
		player.play(clip,0.0)
		player.pause()
	player.seek(clampf(clock,0.0,player.current_animation_length),true)

func begin(action: String, skeleton: Skeleton3D) -> void:
	clear()
	rig = skeleton
	if action not in PREY_ACTIONS and not one_on_one: return
	_place_targets()
	targets.front().show()
	match action:
		"Bau_10_Basic_Ember":
			orb = Orb.new()
			add_child(orb)
			orb.bind_target(targets[0])
		"Bau_11_2SP_Crimson_Tiger":
			tiger = Tiger.new()
			add_child(tiger)
			tiger.bind_totem(actor,rig)
			tiger.bind_depth(under)
		"Bau_12_3SP_Totem_Quake":
			quake = Quake.new()
			under.add_child(quake)
			var center := _quake_center()
			quake.configure(center,Vector2(camera.get_viewport().size),ground_image)
			for unit in targets:
				unit.show()
				quake.add_target(camera.unproject_position(unit.position)-center)
				var burn := Burn.new()
				unit.get_parent().add_child(burn)
				burn.bind(unit,burns.size()*8.31+.19)
				burns.append(burn)
		"Bau_Totem_Guard", "Bau_Totem_Parry":
			targets[0].hide()
			charge.show()
			if action == "Bau_Totem_Parry":
				parry = Parry.new()
				actor.add_child(parry)
				parry.rotation.y = deg_to_rad(-57.0)
			else:
				guard = Guard.new()
				add_child(guard)

func clear() -> void:
	for effect in [orb,tiger,quake,guard,parry] + burns:
		if is_instance_valid(effect):
			effect.hide()
			effect.queue_free()
	orb = null
	tiger = null
	quake = null
	guard = null
	parry = null
	burns.clear()
	shot_locked = false
	previous_age = -1.0
	if is_instance_valid(background): background.self_modulate = Color.WHITE
	for unit in targets: unit.hide()
	if is_instance_valid(charge): charge.hide()
	under.queue_redraw()

func _place_targets() -> void:
	var direction := actor.basis.z.normalized()
	var pixels := camera.unproject_position(direction).distance_to(camera.unproject_position(Vector3.ZERO))
	targets[0].position = preload("res://scripts/motion_lab_stage.gd").floor_point(camera,Vector2(522,292)) if common_stage else direction * (160.0/pixels)
	var right := camera.global_basis.x
	var forward := Vector3(-right.z,0.0,right.x)
	for i in targets.size() - 1:
		var offset: Vector2 = [Vector2(-125.0,43.0),Vector2(93.0,-70.0)][i]
		var position := right*(offset.x*9.5/960.0) + forward*(offset.y*9.5/(960.0*sin(deg_to_rad(35.0))))
		targets[i+1].position = position
		targets[i+1].rotation.y = atan2(-position.x,-position.z)

func _target_hit(unit: Node3D, age: float, hit_age: float) -> void:
	var reacting := hit_age >= 0.0 and hit_age < .8
	_pose(unit,"req046_hit" if reacting else "req046_idle",hit_age if reacting else fposmod(age,1.6))

func _gem() -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(rig.find_bone("Totem")).origin)

func _aim_shot() -> void:
	if shot_locked: return
	var skeleton := targets[0].find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	skeleton.force_update_all_bone_transforms()
	var head := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone("head")).origin)
	shot_origin = camera.unproject_position(_gem()+actor.global_basis*Vector3(-.12,-.16,.115))
	shot_end = camera.unproject_position(head)+Vector2(-6.0,2.0)

func sample(action: String, age: float) -> void:
	if action not in PREY_ACTIONS:
		if one_on_one:
			_place_targets()
			targets[0].show()
			_pose(targets[0],"req046_idle",fposmod(age,1.6))
		return
	var unit := targets[0]
	if orb != null:
		var hit_age := age-.60-Orb.CHARGE-Orb.FLIGHT
		_place_targets()
		unit.position += actor.basis.z.normalized()*.075*smoothstep(0.0,.10,hit_age)*(1.0-smoothstep(.15,.57,hit_age))
		_target_hit(unit,age,hit_age)
		_aim_shot()
		shot_locked = age >= .60+Orb.CHARGE
		orb.present(shot_origin,shot_end,age-.60)
		if previous_age < .60 + Orb.CHARGE + Orb.FLIGHT and hit_age >= 0.0:
			contact_audio.emit("S16", 2)
	elif tiger != null:
		var hit_age := age-Tiger.IMPACT_AT
		var shove := smoothstep(0.0,.10,hit_age)*(1.0-smoothstep(.15,.57,hit_age))
		_place_targets()
		unit.position += actor.basis.z.normalized()*.13*shove
		_target_hit(unit,age,hit_age)
		_aim_shot()
		shot_locked = age >= 8.0/60.0
		tiger.present(shot_origin,shot_end,age,camera.unproject_position(unit.position),camera.unproject_position(actor.position))
		if previous_age < Tiger.IMPACT_AT and hit_age >= 0.0:
			contact_audio.emit("S18", 3)
		_dim_background(.15, age, 3.50)
	elif quake != null:
		var impact := age-2.36
		var center := _quake_center()
		quake.present(center,impact)
		for i in targets.size():
			var hit_age := impact-quake.delay(camera.unproject_position(targets[i].position)-center)
			_target_hit(targets[i],age,hit_age)
			burns[i].present(hit_age)
		if previous_age < 2.36 and impact >= 0.0:
			contact_audio.emit("S18", 3)
		_dim_background(.60, age, 6.20)
	elif guard != null or parry != null:
		_guard_sample(age,parry != null)
	elif action in ["Bau_13_Hit","Bau_14_Heavy"]:
		var lead := .56 if action == "Bau_13_Hit" else .69
		var close := smoothstep(.05,lead,age)*(1.0-smoothstep(lead,lead+.40,age))
		_place_targets()
		var axis := actor.basis.z.normalized()
		var pixels := camera.unproject_position(axis).distance_to(camera.unproject_position(Vector3.ZERO))
		unit.position -= axis*(28.0/pixels)*close
		_pose(unit,"req046_basic_attack" if age < .85 else "req046_idle",age if age < .85 else fposmod(age,1.6))
	else:
		_pose(unit,"req046_idle",fposmod(age,1.6))
	previous_age = age
	under.queue_redraw()


func _dim_background(strength: float, age: float, duration: float) -> void:
	var opacity := strength * smoothstep(0.0, .30, age) * (1.0 - smoothstep(duration - .45, duration, age))
	background.self_modulate = Color.WHITE.lerp(Color.BLACK, opacity)


func _quake_center() -> Vector2:
	return camera.unproject_position(actor.to_global(Vector3(-.043,0.0,.411)))

func _guard_sample(age: float, counter: bool) -> void:
	var clock := age+(2.20 if counter else 2.60)
	var frame := minf(clock*30.0,route.size()-1)
	var row: Array = route[floori(frame)]
	var next: Array = route[mini(floori(frame)+1,route.size()-1)]
	var loc := Vector3(row[0],row[1],row[2]).lerp(Vector3(next[0],next[1],next[2]),fposmod(frame,1.0))
	var hit_age := clock-3.20
	loc.z += (.26 if counter else .13)*smoothstep(2.82,3.20,clock)*(1.0-smoothstep(3.30,3.95,clock))
	if counter:
		loc.z += .19*smoothstep(-.36,-.03,hit_age)*(1.0-smoothstep(.35,.68,hit_age))
		loc.z += .61*smoothstep(.065,.23,hit_age)*(1.0-smoothstep(.27,.78,hit_age))
		charge.rotation.y = actor.rotation.y+PI+.13*sin(PI*clampf(hit_age/.44,0.0,1.0))
		var planted := smoothstep(-.72,-.18,hit_age)*(1.0-smoothstep(.65,1.36,hit_age))
		var recoil := smoothstep(-.03,.09,hit_age)*(1.0-smoothstep(.10,.25,hit_age))
		var push := smoothstep(.10,.245,hit_age)*(1.0-smoothstep(.31,.64,hit_age))
		parry.position = Vector3(-.06+.04*planted,1.02-.06*planted-.045*recoil,.83+.185*planted-.085*recoil+.148*push)
		parry.present(hit_age)
	else:
		charge.rotation.y = actor.rotation.y+PI
		var center := camera.unproject_position(_gem())
		var heading := (camera.unproject_position(_gem()+actor.basis.z)-center).normalized()
		guard.present(center+heading*4.0+Vector2.DOWN*2.0,heading,hit_age,false)
	charge.position = actor.to_global(loc)
	_pose(charge,"FourStepCharge",frame/30.0)

func _draw_rings() -> void:
	if common_stage: return
	var size := Vector2(81,46)
	var ally := camera.unproject_position(actor.position)
	rings.draw_ground_ring(under,Rect2(ally-size*.5,size),true)
	for unit in targets + [charge]:
		if unit.visible:
			var at := camera.unproject_position(unit.position)
			rings.draw_ground_ring(under,Rect2(at-size*.5,size),false)
