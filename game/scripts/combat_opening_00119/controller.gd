extends Control
## A single, non-looping clock owns placement dismissal and the approved stone VS.
signal commit_requested
signal completed
const VFX := preload("res://scripts/combat_opening_00119/opening_vfx.gd")
const Domino := preload("res://scripts/combat_opening_00119/placement_domino.gd")
const FINAL_VS := preload("res://assets/ui/combat-opening-00119/vs-new.png")
const IMPACT := .42
const COMMIT := 1.0
const RESUME := 1.92
const END := 2.12
var hunt
var age := 0.0
var committed := false
var impact_count := 0
var audible_impacts := 0
var done := false
var vfx
var boxes
var voices: Array[AudioStreamPlayer] = []

static func versus_alpha(after_opening: float) -> float:
	return 1.0-.25*smoothstep(0.,10.,maxf(0.,after_opening))

func _ready() -> void:
	name = "ApprovedStoneBattleOpening"
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_as_relative = false
	z_index = 1000
	size = hunt.size
	boxes = Domino.new();boxes.hunt=hunt
	hunt.battlefield.add_child(boxes)
	boxes.z_index=-1 # Ground layer, below both actor groups.
	var unit := maxf(.1,minf(size.x/960.,size.y/540.))
	vfx=VFX.new()
	vfx.viewport_size=size/unit
	vfx.center=vfx.viewport_size*.5-Vector2(0,25)
	vfx.scale=Vector2.ONE*unit
	add_child(vfx)
	# These existing approved WAVs are byte-identical to the supplied VS files.
	for row in [[preload("res://assets/audio/uram-2sp-weight/uram-ground-thump.wav"),-6.,1.], [preload("res://assets/audio/uram-parry-lab/v1/Uram-Parry-Contact-Chang-v1.wav"),-13.,.75]]:
		var voice := AudioStreamPlayer.new();voice.stream=row[0];voice.volume_db=row[1];voice.pitch_scale=row[2];voice.bus=&"Combat"
		add_child(voice);voices.append(voice)
	hunt.placement_grid.hide()
	hunt.battle_vs_art.hide()
	var old_vs=hunt.preparation_power.get_node_or_null("HuntPreparationStoneVS")
	if old_vs:old_vs.hide()
	present()

func present() -> void:
	if done:return
	size=hunt.size
	var unit:float=maxf(.1,minf(size.x/960.,size.y/540.))
	vfx.scale=Vector2.ONE*unit
	vfx.viewport_size=size/unit
	vfx.center=vfx.viewport_size*.5-Vector2(0,25)
	vfx.dim.size=vfx.viewport_size
	vfx.burst.size=vfx.viewport_size
	vfx.burst.material.set_shader_parameter("viewport_size",vfx.viewport_size)
	vfx.burst.material.set_shader_parameter("origin",vfx.center)
	# Resolve the destination from the actual live header, including Fold layout.
	var rect:Rect2=hunt.battle_vs_art.get_global_rect()
	vfx.endpoint=(hunt.get_global_transform_with_canvas().affine_inverse()*rect.get_center())/unit
	vfx.end_size=rect.size/unit
	vfx.set_age(age)
	if is_instance_valid(boxes):
		boxes.set_age(minf(age,1.))
		hunt.preparation.modulate.a=boxes.footer_alpha()
	var hud_alpha:float=boxes.value(boxes.keyframes["5596:2386"].OPACITY,age)
	for control in [hunt.combat_controls,hunt.auto_button,hunt.speed_indicator,hunt.power_lock_button]:
		control.modulate.a=hud_alpha
	hunt.battle_vs_art.hide()

func set_paused(paused: bool) -> void:
	for voice in voices:
		voice.stream_paused=paused

func advance(delta: float) -> float:
	if done:return delta
	var previous := age
	age += maxf(0.,delta)
	if previous<IMPACT and age>=IMPACT:
		impact_count+=1
		if hunt.hunt_audio.enabled and not hunt.hunt_audio.paused:
			audible_impacts+=1
			for voice in voices:voice.play()
	if not committed and age>=COMMIT:
		committed=true
		commit_requested.emit()
		hunt.preparation.hide()
		boxes.hide()
	if age>=RESUME:mouse_filter=Control.MOUSE_FILTER_IGNORE
	hunt.app.audio.present_hunt_vs_music(maxf(0.,END-age))
	present()
	var available:=maxf(0.,age-maxf(previous,RESUME))
	if age>=END:
		done=true
		hunt.battle_vs_art.show()
		for control in [hunt.combat_controls,hunt.auto_button,hunt.speed_indicator,hunt.power_lock_button]:control.modulate.a=1.
		hunt.app.audio.release_hunt_vs()
		completed.emit()
		queue_free()
	return minf(delta,available)

func _exit_tree() -> void:
	if is_instance_valid(boxes):boxes.queue_free()
	for voice in voices:voice.stop()
	if is_instance_valid(hunt) and is_instance_valid(hunt.app) and is_instance_valid(hunt.app.audio):hunt.app.audio.release_hunt_vs()
