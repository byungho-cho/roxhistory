extends SceneTree
const Veil := preload("res://scripts/saebom_approved/rally_golden_veil.gd")
var checks := 0
var failed := 0
func _initialize() -> void:
	call_deferred("_run")
func ck(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(what)
func _run() -> void:
	var field := Node2D.new()
	root.add_child(field)
	var art := Veil.new()
	field.add_child(art)
	art.configure(0, 598)
	var feet := PackedVector2Array([Vector2(320,470),Vector2(470,320),Vector2(590,476)])
	var heads := PackedVector2Array([Vector2(320,385),Vector2(470,215),Vector2(590,375)])
	var shell := art.get_node("RallyVeil0") as Sprite2D
	var shell1 := art.get_node("RallyVeil1") as Sprite2D
	var other := art.get_node("RallyVeil2") as Sprite2D
	var wave := art.get_node("PartyRallyWave") as Sprite2D
	art.present(.30, feet, heads, PackedFloat32Array([0.0,0.0,0.0]),0)
	ck(not shell.visible and not wave.visible, "no visible effect before application")
	art.launch(feet, feet[1])
	art.present(.30, feet, heads, PackedFloat32Array([4.7,4.7,0.0]),0)
	ck(shell.visible and shell1.visible and not other.visible and wave.visible,"group burst and only living buff recipients")
	var strength := float((shell.material as ShaderMaterial).get_shader_parameter("strength"))
	ck(strength > .60, "the gold material receives the active strength")
	art.present(1.55, feet, heads, PackedFloat32Array([3.15,3.15,0.0]),0)
	ck(not wave.visible and shell.visible and shell1.visible,"one-shot field fades but the personal veil persists")
	var clock := float((shell.material as ShaderMaterial).get_shader_parameter("flow_clock"))
	art.present(0.0, feet, heads, PackedFloat32Array([3.15,3.15,0.0]),0)
	ck(clock == float((shell.material as ShaderMaterial).get_shader_parameter("flow_clock")), "paused simulation does not advance shimmer")
	var previous := shell.position
	feet[0] += Vector2(40,-10)
	heads[0] += Vector2(40,-10)
	art.present(0.0, feet, heads, PackedFloat32Array([3.15,3.15,0.0]),0)
	ck(shell.position.is_equal_approx(previous+Vector2(40,-10)), "veil follows actor position")
	art.present(3.14, feet, heads, PackedFloat32Array([.01,0.0,0.0]),0)
	ck(shell.visible and not shell1.visible,"last positive frame visible; expired or KO ally already hidden")
	art.present(.01, feet, heads, PackedFloat32Array([0.0,0.0,0.0]),0)
	ck(not shell.visible and not wave.visible,"no trailing shield at exact expiry")
	art.launch(feet,feet[1])
	art.present(.20, feet, heads, PackedFloat32Array([4.8,4.8,4.8]),2)
	ck(not wave.visible and not shell.visible,"effects-off setting hides extra visuals")
	art.present(.40, feet, heads, PackedFloat32Array([4.4,4.4,4.4]),1)
	ck(not wave.visible and shell.visible and shell1.visible and other.visible,"low mode retains three readable shells without group overdraw")
	art.clear()
	ck(not wave.visible and not shell.visible and not other.visible,"reset clears visuals")
	print("RALLY VEIL: %d checks, %d failures" % [checks,failed])
	quit(int(failed > 0))
