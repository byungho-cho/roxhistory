extends RefCounted
## Plays the signed-off GLB directly. The simulation retains its own feet and target.

const MODEL := preload("res://assets/characters/saebom-approved/saebom.glb")
const CLIPS := {"rest":"01_Idle","walk":"Walk","run":"Run","stop":"08_Stop","draw":"09a_DrawFromHip","idle":"09_CombatReady","attack":"10a_RangedBasic","skill":"11a_Ranged2SP","chain":"12_Support3SP","hit":"13_Hit","heavy":"14_HeavyHit","death":"17_Death"}
var projection:Callable
var view: HybridCharacter
var model: Node3D
var rig: Skeleton3D
var player: AnimationPlayer
var grip: Node3D
var travel: Node3D
var mount := Node3D.new()

func _init(actor: HybridCharacter, multiplier := 1.0) -> void:
	view = actor
	for mesh: MeshInstance3D in view.pivot.find_children("*","MeshInstance3D",true,false):
		mesh.layers = 0
	view.pivot.add_child(mount)
	model = MODEL.instantiate()
	mount.add_child(model)
	player = model.find_children("*","AnimationPlayer",true,false)[0]
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	rig = model.find_children("*","Skeleton3D",true,false)[0]
	grip = model.find_child("GoldDaggerGrip",true,false)
	travel = model.find_child("ReviewTravel",true,false)
	var scale_factor := _height(view.skeleton,"head","foot.L") / _height(rig,"Head","LeftFoot")
	mount.scale = Vector3.ONE * scale_factor * multiplier
	sync("rest",0.0)

func _height(skeleton:Skeleton3D,head:String,foot:String)->float:
	var delta := skeleton.get_bone_global_rest(skeleton.find_bone(head)).origin - skeleton.get_bone_global_rest(skeleton.find_bone(foot)).origin
	return absf((skeleton.global_basis * delta).y)

func span(move:String)->float:
	return player.get_animation(CLIPS[move]).length

func sync(move:String,age:float)->void:
	var clip:StringName = CLIPS.get(move,"09_CombatReady")
	if player.assigned_animation != clip:
		player.play(clip,0.0)
		player.pause()
	var duration := player.get_animation(clip).length
	var t := fposmod(age,duration) if move in ["rest","idle","walk","run"] else clampf(age,0.,duration)
	player.seek(t,true)
	rig.force_update_all_bone_transforms()
	var offset := Vector3.ZERO
	if move in ["walk","run","stop"]:
		offset = mount.to_local(rig.to_global(rig.get_bone_global_pose(rig.find_bone("Hips")).origin)) - model.position
	elif travel and travel!=model:
		offset = travel.position
	model.position = Vector3(-offset.x,.0354 if move=="idle" else .0161 if move=="rest" else 0.,-offset.z)
	var attachment:=grip.get_parent() as BoneAttachment3D
	if attachment: attachment.on_skeleton_update()
	view.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func point(bone:String)->Vector2:
	return _project(rig.to_global(rig.get_bone_global_pose(rig.find_bone(bone)).origin))

func palm()->Vector2:
	return _project(grip.global_position)

func _project(pos:Vector3)->Vector2:
	if projection.is_valid():return projection.call(view,pos)
	return view.position+(view.display.position+view.camera.unproject_position(pos)*view.display.scale)*view.scale
