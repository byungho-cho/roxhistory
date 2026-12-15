extends Node3D
const Body = preload("res://assets/characters/gahui28/Gahui-Combat19.glb")
const Cloth = preload("res://assets/characters/gahui28/cloth.gdshader")
const Wand = preload("res://gahui_trial/combat_retouch/water-wand.glb")
const Light = preload("res://scripts/gahui_approved/wand_light.gd")
const CLIPS = {
	"idle":"01_Idle","walk":"06_Walk","run":"07_Run","stop":"08_Stop","ready":"09_Ready",
	"attack":"10_WaterBasic","skill":"11_WaterBarrage2SP","chain":"12_AreaHeal3SP",
	"hit":"13_Hit","heavy":"14_HeavyHit","knockdown":"15_Knockdown","stand":"16_Stand","death":"17_Death"
}
var sk: Skeleton3D
var player: AnimationPlayer
var wand: Node3D
var wand_player: AnimationPlayer
var light := Light.new()
var socket: Transform3D
var hand: int
var wide:=false
var combat := false
var stopping := false

func initialize() -> void:
	var body := Body.instantiate() as Node3D
	add_child(body)
	# Reference V3 height calibration, applied once to the visible body.
	body.scale = Vector3.ONE * .884465 * .96
	for mesh: MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
		if mesh.name.begins_with("Carved") or mesh.name.begins_with("Jade") or mesh.name.begins_with("Rawhide") or mesh.name.begins_with("Pale"):
			mesh.hide()
			continue
		var mat := mesh.mesh.surface_get_material(0) as StandardMaterial3D
		if mat.albedo_texture == null:
			var color := mat.duplicate() as StandardMaterial3D
			color.vertex_color_use_as_albedo = true
			color.cull_mode = BaseMaterial3D.CULL_DISABLED
			color.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mesh.material_override = color
		else:
			var ink := ShaderMaterial.new()
			ink.shader = Cloth
			ink.set_shader_parameter("cloth",mat.albedo_texture)
			mesh.material_override = ink
	sk = body.find_children("*","Skeleton3D",true,false)[0]
	player = body.find_children("*","AnimationPlayer",true,false)[0]
	preload("res://scripts/retouch170/clips.gd").bind(player,sk,preload("res://scripts/retouch170/gahui.res"),false)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	wand = Wand.instantiate()
	add_child(wand)
	wand.add_child(light)
	wand_player = wand.find_children("*","AnimationPlayer",true,false)[0]
	wand_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	wand_player.play(wand_player.get_animation_list()[0])
	var rows = JSON.parse_string(FileAccess.get_file_as_string("res://data/gahui28-socket14.json"))
	var columns: Array[Vector3] = []
	for i in 4: columns.append(Vector3(rows[0][i],rows[1][i],rows[2][i]))
	hand = sk.find_bone("RightHand")
	socket = sk.get_bone_global_rest(hand).affine_inverse() * Transform3D(Basis(columns[0],columns[1],columns[2]),columns[3])

func sample(key:String, t:float, single:bool, clock:float) -> void:
	if key == "idle" and combat:
		if stopping and t < player.get_animation("08_Stop").length: key = "stop"
		else: key = "ready"
	var clip:String = CLIPS.get(key,"09_Ready")
	if key == "attack" and single:
		clip = "10_SingleLarge"
		t += maxf(0.,t-.60)/27.
	if key=="attack" and not single and wide:clip="10_WidePair"
	if player.current_animation != clip:
		player.play(clip,0.)
		player.advance(0.)
	var length := player.current_animation_length
	player.seek(fposmod(t,length) if key in ["idle","walk","run","ready"] else minf(t,length),true)
	sk.force_update_all_bone_transforms()
	wand.global_transform = sk.global_transform * sk.get_bone_global_pose(hand) * socket
	wand_player.seek(fposmod(clock,wand_player.current_animation_length),true)
	light.sample_at(clock)

func staff_tip() -> Vector3:
	return wand.to_global(Vector3(.062,.29,.025))

func head() -> Vector3:
	return sk.to_global(sk.get_bone_global_pose(sk.find_bone("Head")).origin)
