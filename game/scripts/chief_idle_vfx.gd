extends Node2D

# Mask the original skull directly from the existing Lv.4 art. The horn tips
# and both eye emitters share one local frame, even while dragging or zooming.
const BASE := preload("res://assets/ui/d0030/chief-l4-base.png")
const ATLAS := preload("res://assets/ui/d0030/chief-vfx-atlas.png")
const SOCKETS := [Vector2(194,225),Vector2(278,217)]
const FLAME_START := 0.15
const FLAME_DURATION := 2.9
const SMOKE_START := FLAME_START + FLAME_DURATION + 1.0
const SMOKE_DURATION := 1.2
const CYCLE := SMOKE_START + SMOKE_DURATION + 4.983
const EYE_PUFFS := 3
var clock := 0.0
var smoke_material := ShaderMaterial.new()
var flame_material := ShaderMaterial.new()
var puffs: Array[Sprite2D] = []
var puff_index := 0

static func attach(sprite:Sprite2D, stage:int) -> void:
	var crest := sprite.get_node_or_null("OxCrest") as Node2D
	if stage not in [3,4]:
		if crest:
			crest.hide()
			crest.set_process(false)
		return
	if not crest:
		crest = new()
		crest.name = "OxCrest"
		crest.visibility_layer = sprite.visibility_layer
		sprite.add_child(crest)
	crest.show()
	crest.set_process(true)
	var ratio := .267 if stage == 3 else .285
	crest.scale = Vector2.ONE * ratio
	crest.position = Vector2(286,338) - Vector2(256,424) - Vector2(236,221)*ratio

func _ready() -> void:
	var skull := Polygon2D.new()
	skull.polygon = PackedVector2Array([Vector2(68,6),Vector2(47,2),Vector2(19,25),Vector2(3,55),Vector2(1,116),Vector2(18,153),Vector2(58,182),Vector2(107,203),Vector2(139,209),Vector2(157,245),Vector2(173,258),Vector2(195,261),Vector2(217,302),Vector2(233,324),Vector2(269,320),Vector2(280,297),Vector2(277,262),Vector2(296,239),Vector2(289,194),Vector2(325,180),Vector2(367,145),Vector2(389,99),Vector2(389,60),Vector2(372,22),Vector2(347,1),Vector2(318,1),Vector2(332,46),Vector2(326,83),Vector2(295,108),Vector2(252,125),Vector2(211,124),Vector2(167,137),Vector2(111,129),Vector2(68,116),Vector2(49,92),Vector2(46,44)])
	var uv := skull.polygon
	for i in uv.size():uv[i] += Vector2(550,240)
	skull.uv = uv
	skull.texture = BASE
	skull.visibility_layer = visibility_layer
	add_child(skull)
	smoke_material.shader = preload("res://shaders/chief_smoke.gdshader")
	flame_material.shader = preload("res://shaders/chief_eye_flame.gdshader")
	for index in 8:
		var particle := Sprite2D.new()
		particle.visibility_layer = visibility_layer
		particle.texture = ATLAS
		particle.region_enabled = true
		particle.region_filter_clip_enabled = true
		particle.hide()
		add_child(particle)
		puffs.append(particle)

func _process(delta:float) -> void:
	if not is_visible_in_tree():return
	clock = fposmod(clock+delta,CYCLE)
	var beat := clock
	if puff_index == 0 and not (beat >= FLAME_START and beat < FLAME_START+FLAME_DURATION or beat >= SMOKE_START and beat < SMOKE_START+SMOKE_DURATION):return
	puff_index = 0
	flame_material.set_shader_parameter("clock", beat)
	for index in 2:
		var eye: Vector2 = SOCKETS[index]
		var lean := -0.09 if index == 0 else 0.09
		if beat >= FLAME_START and beat < FLAME_START + FLAME_DURATION:
			var elapsed := beat - FLAME_START
			var strength := smoothstep(0.0, 0.22, elapsed) * (1.0 - smoothstep(0.9, FLAME_DURATION, elapsed))
			var flicker := 0.5 + 0.5 * sin(elapsed * 15.0 + index * 1.8)
			var outward := deg_to_rad(-10.0 if index == 0 else 10.0)
			var angle := lean + outward + 0.12 + sin(elapsed * 5.0) * 0.055
			draw_puff(3, eye, Vector2(124,109), strength * 0.60)
			var flare := smoothstep(0.0, 0.32, elapsed) * (1.0 - smoothstep(0.65, 2.3, elapsed))
			var height := 260.0 * strength * lerpf(0.77, 1.0, flicker)
			for tongue in 3:
				var branch := float(tongue - 1)
				var ripple := 0.5 + 0.5 * sin(elapsed * 12.0 + branch * 2.4 + index)
				var tongue_angle := angle + branch * (0.15 + flare * 0.20) + (ripple - 0.5) * 0.08
				tongue_angle = minf(tongue_angle, 0.035) if index == 0 else maxf(tongue_angle, -0.035)
				var tongue_height := height * (1.0 if tongue == 1 else lerpf(0.43, 0.72, ripple))
				var base := eye + Vector2(branch * 16.0 * flare, 0.0)
				var center := base + Vector2(sin(tongue_angle), -cos(tongue_angle)) * tongue_height * 0.46
				var width := (147.0 if tongue == 1 else 115.0) * strength * (1.0 + flare * 0.33)
				draw_puff(2, center, Vector2(width, tongue_height), strength * (1.0 if tongue == 1 else 0.79), tongue_angle)
		elif beat >= SMOKE_START and beat < SMOKE_START + SMOKE_DURATION:
			for puff in EYE_PUFFS:
				var delay := puff * 0.17 + index * 0.055
				var age := (beat - SMOKE_START - delay) / (SMOKE_DURATION - delay)
				if age <= 0.0:
					continue
				var alpha := smoothstep(0.0, 0.13, age) * (1.0 - smoothstep(0.57, 1.0, age))
				var drift := Vector2((lean + 0.12) * 150, -159) * age
				draw_puff(1, eye + drift, Vector2.ONE * lerpf(56.0, 138.0, age), alpha * 0.85, lean * age)
	for index in range(puff_index, puffs.size()):
		puffs[index].hide()

func draw_puff(tile: int, at: Vector2, size: Vector2, alpha: float, rotation_angle := 0.0) -> void:
	var particle := puffs[puff_index]
	puff_index += 1
	particle.region_rect = Rect2(tile * 128, 0, 128, 128)
	particle.material = smoke_material if tile == 1 else null
	if tile == 2:
		particle.material = flame_material
	particle.position = at
	particle.rotation = rotation_angle
	particle.scale = size / 128.0
	particle.modulate.a = alpha
	particle.show()
